import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const funnelGrain = OMeshGrain(
  amount: 0.012,
  scatter: 1,
  shadows: 0.3,
);

/// The dark the picture fades into.
const _dark = C(0xff0c0503);

/// The lines the mesh hangs on, one point a column, from the top down: the
/// top of the picture, the edge of the dark, the ridge of the funnel, the
/// hollow under it, the horizon, and the dark below.
const _lines = [
  [
    Offset(-0.006, 0.2),
    Offset(0.1, 0.235),
    Offset(0.2, 0.25),
    Offset(0.275, 0.235),
    Offset(0.325, 0.2),
    Offset(0.365, 0.155),
    Offset(0.395, 0.11),
    Offset(0.425, 0.055),
    Offset(0.47, -0.015),
    Offset(0.53, -0.08),
    Offset(0.61, -0.15),
    Offset(0.73, -0.18),
    Offset(0.86, -0.18),
    Offset(1.006, -0.18),
  ],
  [
    Offset(-0.006, 0.31),
    Offset(0.1, 0.35),
    Offset(0.2, 0.365),
    Offset(0.27, 0.35),
    Offset(0.32, 0.318),
    Offset(0.36, 0.281),
    Offset(0.392, 0.243),
    Offset(0.427, 0.202),
    Offset(0.47, 0.15),
    Offset(0.53, 0.08),
    Offset(0.61, 0.02),
    Offset(0.73, -0.02),
    Offset(0.86, -0.05),
    Offset(1.006, -0.07),
  ],
  [
    Offset(-0.006, 0.52),
    Offset(0.1, 0.57),
    Offset(0.205, 0.62),
    Offset(0.298, 0.667),
    Offset(0.366, 0.68),
    Offset(0.422, 0.685),
    Offset(0.458, 0.65),
    Offset(0.493, 0.598),
    Offset(0.533, 0.541),
    Offset(0.588, 0.48),
    Offset(0.66, 0.426),
    Offset(0.765, 0.378),
    Offset(0.875, 0.342),
    Offset(1.006, 0.318),
  ],
  [
    Offset(-0.006, 0.575),
    Offset(0.1, 0.63),
    Offset(0.207, 0.69),
    Offset(0.303, 0.732),
    Offset(0.373, 0.755),
    Offset(0.43, 0.785),
    Offset(0.47, 0.79),
    Offset(0.515, 0.79),
    Offset(0.565, 0.79),
    Offset(0.63, 0.77),
    Offset(0.7, 0.74),
    Offset(0.785, 0.69),
    Offset(0.88, 0.65),
    Offset(1.006, 0.62),
  ],
  [
    Offset(-0.006, 0.63),
    Offset(0.1, 0.685),
    Offset(0.21, 0.744),
    Offset(0.308, 0.789),
    Offset(0.376, 0.81),
    Offset(0.432, 0.829),
    Offset(0.472, 0.8465),
    Offset(0.515, 0.8675),
    Offset(0.568, 0.888),
    Offset(0.628, 0.906),
    Offset(0.7, 0.92),
    Offset(0.78, 0.9285),
    Offset(0.88, 0.923),
    Offset(1.006, 0.9),
  ],
  [
    Offset(-0.006, 0.85),
    Offset(0.1, 0.91),
    Offset(0.21, 0.955),
    Offset(0.308, 0.985),
    Offset(0.376, 1),
    Offset(0.432, 1.03),
    Offset(0.472, 1.04),
    Offset(0.515, 1.03),
    Offset(0.565, 1.05),
    Offset(0.62, 1.05),
    Offset(0.69, 1.05),
    Offset(0.78, 1.05),
    Offset(0.88, 1.05),
    Offset(1.006, 1.05),
  ],
];

/// Where each row lies: the line it starts from, and how far on it is towards
/// the next one.
const _stations = <(int, double)>[
  (0, 0),
  (0, 1),
  (1, 0.22),
  (1, 0.42),
  (1, 0.61),
  (1, 0.8),
  (2, 0),
  (2, 0.33),
  (2, 0.67),
  (3, 0),
  (3, 0.32),
  (3, 0.6),
  (3, 0.8),
  (3, 0.92),
  (4, 0),
  (4, 0.08),
  (4, 0.19),
  (4, 0.36),
  (4, 0.62),
  (4, 1),
];

/// The color of every vertex, row by row. The rows that lie on one of [_lines]
/// carry its name.
const _colors = [
  // The top of the picture.
  [
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0b0503,
    0x0a0603,
    0x0a0603,
    0x0a0603,
    0x090804,
    0x080a06,
  ],
  // The edge of the dark.
  [
    0x080804,
    0x080905,
    0x080a05,
    0x060904,
    0x090a05,
    0x080904,
    0x080904,
    0x080804,
    0x080703,
    0x090703,
    0x090703,
    0x060b06,
    0x050e0b,
    0x050f0f,
  ],
  [
    0x070b07,
    0x060e0a,
    0x04100b,
    0x04110c,
    0x041310,
    0x031412,
    0x041412,
    0x041311,
    0x05120e,
    0x060e08,
    0x070e08,
    0x05120f,
    0x051516,
    0x05151a,
  ],
  [
    0x04120e,
    0x031515,
    0x031517,
    0x04171f,
    0x071c2f,
    0x062146,
    0x042146,
    0x052040,
    0x061e34,
    0x061b29,
    0x061b27,
    0x051d31,
    0x061f3b,
    0x061e3b,
  ],
  [
    0x04171c,
    0x051a28,
    0x061d33,
    0x05204c,
    0x09286b,
    0x143997,
    0x153f9c,
    0x123b94,
    0x0f388a,
    0x0b3175,
    0x092c6c,
    0x0b2e72,
    0x0d2e75,
    0x0c2a6b,
  ],
  [
    0x071c31,
    0x06224f,
    0x082662,
    0x0e2f80,
    0x1d43ad,
    0x377edd,
    0x3988df,
    0x3382db,
    0x2b74cf,
    0x2263c4,
    0x1d59ba,
    0x1c52b3,
    0x1a49a9,
    0x163a93,
  ],
  // The ridge.
  [
    0x072457,
    0x0b2f79,
    0x153a99,
    0x2950c0,
    0x4980e9,
    0x6fbff1,
    0x66bcf2,
    0x55afe9,
    0x46a1e4,
    0x3b93dd,
    0x3082d6,
    0x286fcb,
    0x215bbe,
    0x1c48a7,
  ],
  [
    0x092763,
    0x113791,
    0x1d4cb3,
    0x3863d3,
    0x5f95f0,
    0x84cdf7,
    0x6ec3f3,
    0x50a5e9,
    0x3b8ade,
    0x2d73d0,
    0x2665c6,
    0x2057b9,
    0x1c4cac,
    0x173b93,
  ],
  [
    0x0a2c72,
    0x1641a2,
    0x2661c9,
    0x4c7de1,
    0x79a6f2,
    0x9ad6f8,
    0x73c3f3,
    0x428ce2,
    0x2557be,
    0x1b3e98,
    0x153380,
    0x133178,
    0x0f2d70,
    0x0e2863,
  ],
  // The hollow.
  [
    0x0e327e,
    0x1c4db2,
    0x3078d5,
    0x6298e8,
    0x9db2f0,
    0xbad4f7,
    0x7fc8f2,
    0x3874d7,
    0x203fa1,
    0x1b2d76,
    0x1e255b,
    0x17214c,
    0x121d47,
    0x0f1c3d,
  ],
  [
    0x0f3387,
    0x1e58bb,
    0x368bdc,
    0x70abea,
    0xb7bbf2,
    0xcdd3f7,
    0x94ccf4,
    0x417be0,
    0x223fa7,
    0x25307e,
    0x352c59,
    0x3c263b,
    0x3a2230,
    0x31202e,
  ],
  [
    0x10368b,
    0x1f5dc0,
    0x3c94de,
    0x71b9e9,
    0xc0c2eb,
    0xe0d0f2,
    0xb8d0f5,
    0x598feb,
    0x2949b9,
    0x373b95,
    0x673b70,
    0x973f4e,
    0xab413e,
    0x9b3c33,
  ],
  [
    0x10368b,
    0x1f5ec1,
    0x3e96de,
    0x69bceb,
    0xaec4ef,
    0xdfccec,
    0xd7ceee,
    0x95aff0,
    0x4d63da,
    0x7157bb,
    0xc05d90,
    0xee6e6d,
    0xfa7b5a,
    0xf1694b,
  ],
  [
    0x0f358a,
    0x205dc0,
    0x3e96de,
    0x63b7e8,
    0x98c3eb,
    0xd3c8ea,
    0xe0c9e9,
    0xd4bce7,
    0xba96de,
    0xd98bca,
    0xf99aa2,
    0xfaae87,
    0xfab07d,
    0xf89267,
  ],
  // The horizon.
  [
    0x0f3489,
    0x215dbf,
    0x3c92dd,
    0x58afe4,
    0x88c0ec,
    0xc5c5e9,
    0xd4c2e6,
    0xccb2dc,
    0xe0a9c6,
    0xf4aeb4,
    0xf8bbae,
    0xf7c9a5,
    0xf6c2a0,
    0xf4a189,
  ],
  [
    0x0e347b,
    0x1d52b2,
    0x3178cf,
    0x3781cf,
    0x458cd9,
    0x4178cb,
    0x3f70c1,
    0x3a61ad,
    0x5273b3,
    0xa19ec6,
    0xcebbc3,
    0xe0c8bd,
    0xebc3b5,
    0xe9a49d,
  ],
  [
    0x0a2c62,
    0x133d88,
    0x1a4c97,
    0x133f72,
    0x123b6d,
    0x0b2c4e,
    0x0a2846,
    0x0c2d4c,
    0x133a56,
    0x2b5da7,
    0x5d8fd4,
    0x88acd7,
    0xbbb9ce,
    0xc7a0b7,
  ],
  [
    0x051f2d,
    0x06212d,
    0x071e25,
    0x061a19,
    0x061a1a,
    0x041715,
    0x041718,
    0x061c23,
    0x072632,
    0x123c59,
    0x2b5aab,
    0x4c80d6,
    0x6b99d8,
    0x7c8eca,
  ],
  [
    0x060c06,
    0x080b05,
    0x080804,
    0x090804,
    0x080a05,
    0x070c06,
    0x06100a,
    0x041614,
    0x071d23,
    0x0a2c40,
    0x1d4c7e,
    0x3c6ec6,
    0x5286d9,
    0x4f7cd1,
  ],
  // The dark below.
  [
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x0c0503,
    0x080904,
    0x070d07,
    0x051511,
    0x071d23,
    0x092b3d,
    0x1a4878,
    0x3b6cc3,
    0x4f83d6,
    0x4d7acf,
  ],
];

/// A smooth curve through [keys], spaced evenly as [u] goes from 0 to 1.
Offset _spline(List<Offset> keys, double u) {
  final n = keys.length - 1;
  final x = u * n;
  final i = x.floor().clamp(0, n - 1);
  final f = x - i;
  final b = keys[i];
  final c = keys[i + 1];
  final a = i > 0 ? keys[i - 1] : b * 2 - c;
  final d = i < n - 1 ? keys[i + 2] : c * 2 - b;
  return b +
      (c - a) * (0.5 * f) +
      (a * 2 - b * 5 + c * 4 - d) * (0.5 * f * f) +
      (b * 3 - a - c * 3 + d) * (0.5 * f * f * f);
}

final GalleryEntry funnelEntry = still(
  'Funnel',
  'One mesh whose rows follow six curves and crowd together at the horizon, '
      'which keeps the pink line thin.',
  (k) {
    final lift = lerpD(0.08, -0.12, k[0]);
    final width = lerpD(0.7, 1.3, k[1]);
    final ember = lerpD(0.6, 1.4, k[2]);

    // The wing on the left keeps its place; the funnel moves more and more
    // towards the right.
    double hold(double u) => smooth((u - 0.4) / 0.6);
    double spread(double u) => lerpD(1, width, hold(u));

    List<Offset> column(double u) {
      final [top, dark, ridge, hollow, horizon, below] = [
        for (final line in _lines) _spline(line, u),
      ];
      final h = hold(u);
      final r = ridge + Offset(0, lift * h);
      final o = r + (dark - ridge) * spread(u);
      final d = hollow + Offset(0, lift * h / 2);
      return [
        top + Offset(0, math.min(0, o.dy - dark.dy)),
        o,
        r,
        Offset.lerp(horizon, d, lerpD(1, ember, h))!,
        horizon,
        below,
      ];
    }

    return surface(
      cols: _lines.first.length,
      rows: _stations.length,
      flow: true,
      bg: _dark,
      space: OMeshColorSpace.linear,
      at: (row, u) {
        final (line, f) = _stations[row];
        final points = column(u);
        // Under the ridge the rows spread with the funnel, while the hollow
        // and the glow below it keep their place.
        final on = line == 2 ? math.pow(f, 1 / spread(u)).toDouble() : f;
        return Offset.lerp(points[line], points[line + 1], on)!;
      },
      color: (row, col, _) => C(0xff000000 | _colors[row][col]),
    );
  },
  knobs: const [Knob('Lift', 0.4), Knob('Width', 0.5), Knob('Ember', 0.5)],
  aspect: 1232 / 928,
);
