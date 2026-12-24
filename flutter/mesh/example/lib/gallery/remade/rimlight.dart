import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const rimlightGrain = OMeshGrain(
  amount: 0.075,
  scatter: 0.6,
  shadows: 0.46,
  midtones: 0.66,
  highlights: 0,
  seed: 7,
);

/// Where the columns of the sky stand.
const _skyXs = [0.000, 0.220, 0.410, 0.504, 0.587, 0.684, 0.844, 1.000];

/// The rows of the sky, top to bottom: the height of each at the left edge,
/// at one third, at two thirds and at the right edge, then its color at each
/// column. They start level and lean further down to the right until they
/// run along the bright ridge, then level out again below it.
const _skyRows = <(List<double>, List<int>)>[
  (
    [0.000, 0.000, 0.000, 0.000],
    [
      0x171509,
      0x19170b,
      0x171509,
      0x181609,
      0x1a160a,
      0x19160a,
      0x181609,
      0x171508,
    ]
  ),
  (
    [0.199, 0.189, 0.241, 0.268],
    [
      0x1b190e,
      0x1c190f,
      0x1b1a10,
      0x1c1b12,
      0x1d1c14,
      0x1d1d16,
      0x1d1e19,
      0x1c1e17,
    ]
  ),
  (
    [0.267, 0.315, 0.423, 0.520],
    [
      0x1f1e1a,
      0x212220,
      0x22272b,
      0x242b33,
      0x2b323c,
      0x2c353f,
      0x2e3c4e,
      0x2e4159,
    ]
  ),
  (
    [0.383, 0.439, 0.525, 0.577],
    [
      0x32261c,
      0x372c24,
      0x41332c,
      0x45352e,
      0x503b33,
      0x5a4039,
      0x53474e,
      0x4b4a5b,
    ]
  ),
  (
    [0.487, 0.516, 0.619, 0.668],
    [
      0x5f341f,
      0x5f3925,
      0x73402a,
      0x7f472e,
      0x9e5235,
      0xa75a38,
      0x9c5d44,
      0x865e58,
    ]
  ),
  (
    [0.561, 0.603, 0.687, 0.750],
    [
      0x7c391e,
      0x9e4826,
      0xbf552e,
      0xdd5e33,
      0xf87740,
      0xf2753e,
      0xec7643,
      0xdc764d,
    ]
  ),
  (
    [0.567, 0.636, 0.729, 0.818],
    [
      0x7d391e,
      0xae4827,
      0xe45e33,
      0xfb7840,
      0xfb9c5c,
      0xfb9354,
      0xfc8d51,
      0xf7844b,
    ]
  ),
  (
    [0.572, 0.661, 0.757, 0.838],
    [
      0x7c371c,
      0xb34829,
      0xf66132,
      0xff8143,
      0xf98f54,
      0xfea163,
      0xfe9a5c,
      0xfd9b59,
    ]
  ),
  (
    [0.654, 0.695, 0.776, 0.853],
    [
      0x582a15,
      0x923a1e,
      0xce4d2a,
      0xf96133,
      0xfc6a38,
      0xfd723d,
      0xfc8146,
      0xfb8b4d,
    ]
  ),
  (
    [0.662, 0.734, 0.803, 0.869],
    [
      0x552814,
      0x6d3118,
      0x963c1e,
      0xb54224,
      0xc54726,
      0xe04f2a,
      0xf76233,
      0xf66432,
    ]
  ),
  (
    [0.712, 0.766, 0.828, 0.882],
    [
      0x472411,
      0x5d2c15,
      0x7c341b,
      0x8b371c,
      0x9e3d1f,
      0xad4122,
      0xb24322,
      0xb34523,
    ]
  ),
  (
    [0.739, 0.833, 0.859, 0.895],
    [
      0x3d1f10,
      0x4b2512,
      0x622a15,
      0x742f17,
      0x89341a,
      0x8c351b,
      0x86371b,
      0x6f3118,
    ]
  ),
  (
    [0.876, 0.906, 0.914, 0.915],
    [
      0x21170b,
      0x26190c,
      0x2d1c0d,
      0x331c0e,
      0x3b1f0f,
      0x432111,
      0x4c2512,
      0x532815,
    ]
  ),
  (
    [1.000, 1.000, 1.000, 1.000],
    [
      0x181509,
      0x191309,
      0x191509,
      0x1d160b,
      0x1f170b,
      0x1e160a,
      0x20160a,
      0x21170b,
    ]
  ),
];

C _rgb(int hex) => C(0xff000000 | hex);

/// The cubic through [y] at 0, one third, two thirds and 1.
double _through(List<double> y, double x) {
  final a = x * 3;
  final b = a - 1;
  final c = a - 2;
  final d = a - 3;
  return -y[0] * b * c * d / 6 +
      y[1] * a * c * d / 2 -
      y[2] * a * b * d / 2 +
      y[3] * a * b * c / 6;
}

OMeshRect _sky() => surface(
      cols: _skyXs.length,
      rows: _skyRows.length,
      us: _skyXs,
      at: (row, u) => Offset(u, _through(_skyRows[row].$1, u)),
      color: (row, col, _) => _rgb(_skyRows[row].$2[col]),
    );

const _center = Offset(0.4797, 0.5036);
const _radius = 0.2394;

/// Where the columns of the sphere stand, in degrees clockwise from 3
/// o'clock.
const _sphereAngles = [
  -160.0, -142.0, -116.0, -79.0, -51.0, -34.0, //
  -18.0, 4.0, 40.0, 67.0, 82.0,
];

/// The rings of the sphere, inside out: how far each is from the rim and its
/// color at each column.
const _sphereRings = <(double, List<int>)>[
  (
    -0.1794,
    [
      0x4c382d, 0x42342c, 0x3b312d, 0x37312e, 0x3a3431, 0x403432, //
      0x463932, 0x443833, 0x4a342b, 0x54362b, 0x81472f,
    ],
  ),
  (
    -0.1054,
    [
      0x433228, 0x362e2a, 0x2a2c2d, 0x252c33, 0x2b2f38, 0x30333a, //
      0x3b3838, 0x523d34, 0x924e33, 0xbf5731, 0xd15d31,
    ],
  ),
  (
    -0.062,
    [
      0x3f3027, 0x2e2a27, 0x222729, 0x232a30, 0x2a313c, 0x31353e, //
      0x3f3b3e, 0x5d4139, 0xbe5d33, 0xf27039, 0xfa753d,
    ],
  ),
  (
    -0.035,
    [
      0x3c2f26, 0x282826, 0x23272a, 0x242c36, 0x33363f, 0x4a3e40, //
      0x5e413d, 0x934d33, 0xe56c39, 0xfd884a, 0xfb8849,
    ],
  ),
  (
    -0.0173,
    [
      0x392e27, 0x27292a, 0x22282d, 0x2a384c, 0x3c4152, 0x70493d, //
      0x99533b, 0xcc6239, 0xf88246, 0xfb9a57, 0xfa8a4c,
    ],
  ),
  (
    -0.0061,
    [
      0x382e25, 0x262a2b, 0x232b30, 0x3a5a89, 0x516391, 0xba6750, //
      0xf07d48, 0xfb854a, 0xfa9a59, 0xfbb173, 0xfc6a30,
    ],
  ),
  (
    -0.0006,
    [
      0x352d25, 0x282a2d, 0x242b33, 0x5887c3, 0x819bd2, 0xcf998f, //
      0xf8af80, 0xfbb57b, 0xfcb981, 0xfdb67c, 0xfa672e,
    ],
  ),
];

double _rad(double degrees) => degrees * math.pi / 180;

/// The lit side of the sphere: see-through in the middle, brighter toward
/// the rim, and past the rim a faint halo that fades out. [reach] scales how
/// far in the light goes.
OMeshRect _sphere(double reach) {
  final rim = _sphereRings.last.$2;
  final from = _rad(_sphereAngles.first);
  final sweep = _rad(_sphereAngles.last) - from;
  return polar(
    segments: _sphereAngles.length - 1,
    rings: _sphereRings.length + 2,
    start: from,
    sweep: sweep,
    us: [for (final a in _sphereAngles) (_rad(a) - from) / sweep],
    smoothColors: false,
    center: (_) => _center,
    radius: (ring, a) {
      // The innermost ring stays put, the next one moves half as much, and
      // toward the lower end, where the ridge crosses, none of them move.
      final here = lerpD(reach, 1, smooth((a - _rad(8)) / _rad(50)));
      final scale = switch (ring) {
        0 => 1.0,
        1 => (1 + here) / 2,
        _ => here,
      };
      return _radius +
          switch (ring - _sphereRings.length) {
            0 => 0.0018,
            1 => 0.009,
            _ => _sphereRings[ring].$1 * scale,
          };
    },
    color: (ring, col, _) {
      // The middle and both ends of the lit side dissolve into the sky.
      final solid = switch (col) {
        _ when ring == 0 => 0.0,
        0 => 0.0,
        _ when col == _sphereAngles.length - 1 => 0.0,
        1 => 0.75,
        // The sky carries the light of the lower right.
        _ when ring == 1 && _sphereAngles[col] > 0 => 0.42,
        _ when ring == 1 => 0.7,
        _ => 1.0,
      };
      return switch (ring - _sphereRings.length) {
        0 => fade(_rgb(rim[col]), 0.11 * solid),
        1 => fade(_rgb(rim[col]), 0),
        _ => fade(_rgb(_sphereRings[ring].$2[col]), solid),
      };
    },
  );
}

/// The color of the sphere at [degrees] on the ring that is [back] rings
/// inside the rim.
Color _edge(double degrees, int back) {
  final colors = _sphereRings[_sphereRings.length - 1 - back].$2;
  var i = 0;
  while (i < _sphereAngles.length - 2 && _sphereAngles[i + 1] < degrees) {
    i++;
  }
  final a = _sphereAngles[i];
  final t = (degrees - a) / (_sphereAngles[i + 1] - a);
  return mix(_rgb(colors[i]), _rgb(colors[i + 1]), t);
}

/// The dark between the ribs.
const _gap = C(0xff26282d);

/// The line a rib follows across the sphere.
typedef _Rib = ({Offset rim, Offset leave, Offset arrive, Offset end});

/// A rib that runs [depth] into the sphere from the rim, at [s] from the
/// middle: downward near the top, or to the left on the right side when
/// [side] is on. At the rim it bends over and runs along it.
_Rib _rib(double s, {required bool side, required double depth}) {
  const r = _radius - 0.007;
  // The bend is long where the rib meets the rim at a slant.
  final hook = side ? 0.021 * smooth((0.01 - s) / 0.15) : 0.016;
  final along = s - hook;
  final across = math.sqrt(r * r - along * along);
  final rim = side ? Offset(across, along) : Offset(along, -across);
  // Clockwise along the rim.
  final tangent = Offset(-rim.dy, rim.dx) / r;
  // On the right side the ribs tilt downward on their way in, the more so the
  // lower they are.
  final lean = side ? 0.45 * depth * smooth((s + 0.09) / 0.2) : 0.0;
  final inner = math.sqrt(r * r - s * s) - depth;
  final end = side ? Offset(inner, s - lean) : Offset(s, -inner);
  final back = side ? Offset(depth, lean) : Offset(0, -depth);
  return (
    rim: _center + rim,
    leave: _center + rim + tangent * hook * 0.95,
    arrive: _center + end + back * 0.7,
    end: _center + end,
  );
}

/// Fine ribs over the lit side, from [from] to [to]: every other column
/// carries the light of the rim inward and fades out, the ones between carry
/// a dark gap, [gaps] as strong. [lit] is the strength along the strip. On
/// the right side the gaps take some of the light's color.
OMeshRect _ribs(
  double from,
  double to, {
  required int count,
  required bool side,
  required double depth,
  required double gaps,
  required double Function(double t) lit,
}) {
  final cols = count * 2 + 1;
  // The ribs run in to uneven depths.
  final ribs = [
    for (var c = 0; c < cols; c++)
      _rib(
        lerpD(from, to, c / (cols - 1)),
        side: side,
        depth: depth * lerpD(0.8, 1.15, noise(c * 0.4, cols)),
      ),
  ];
  OVertex vertex(int c, Offset Function(_Rib) at, {Offset? n, Offset? s}) {
    final p = at(ribs[c]);
    OVertex? toward(int other) {
      if (other < 0 || other >= cols) return null;
      return (p + (at(ribs[other]) - p) / 3).toOVertex();
    }

    return BezierOVertex(
      p.dx,
      p.dy,
      north: n?.toOVertex(),
      south: s?.toOVertex(),
      west: toward(c - 1),
      east: toward(c + 1),
    );
  }

  Color color(int c) {
    final d = ribs[c].rim - _center;
    return _edge(math.atan2(d.dy, d.dx) * 180 / math.pi, side ? 1 : 0);
  }

  // No two ribs are quite as strong.
  double strength(int c) =>
      lit(c / (cols - 1)) *
      lerpD(side ? 0.7 : 0.5, 1, hash(cols, c)) *
      (c.isOdd ? 1 : gaps);

  return OMeshRect(
    width: cols,
    height: 2,
    vertices: [
      for (var c = 0; c < cols; c++) vertex(c, (r) => r.rim, s: ribs[c].leave),
      for (var c = 0; c < cols; c++) vertex(c, (r) => r.end, n: ribs[c].arrive),
    ],
    colors: [
      for (var c = 0; c < cols; c++)
        fade(
          c.isOdd
              ? color(c)
              : side
                  ? mix(color(c), _gap, 0.7)
                  : _gap,
          strength(c),
        ),
      for (var c = 0; c < cols; c++) fade(c.isOdd ? color(c) : _gap, 0),
    ],
  );
}

/// Dark hairlines that run beside the rim and cut the ribs into dots. They
/// spread out on their way into the sphere and fade toward both sides and
/// both ends.
OMeshRect _cuts(double strength, double reach) {
  const lines = 8;
  const rings = lines * 2 + 1;
  final from = _rad(-60);
  final sweep = _rad(18) - from;
  return polar(
    segments: 2,
    rings: rings,
    start: from,
    sweep: sweep,
    us: [0, (_rad(-24) - from) / sweep, 1],
    center: (_) => _center,
    radius: (ring, a) {
      final t = 1 - ring / (rings - 1);
      return _radius - reach * (0.026 + 0.034 * t + 0.022 * t * t);
    },
    color: (ring, col, _) => fade(
      _gap,
      ring.isOdd && col == 1
          ? strength * bell(ring / (rings - 1) - 0.6, 0.3)
          : 0,
    ),
  );
}

final GalleryEntry rimlightEntry = stillLayers(
  'Rimlight',
  'A sky of slanted rows bunched into a bright ridge, a sphere of rings with '
      'a hairline rim, and fine hooked ribs over its lit side.',
  (k) {
    final ribs = k[0];
    final reach = 0.5 + k[1];
    return [
      _sky(),
      _sphere(reach),
      // Across the top, from the left.
      _ribs(
        -0.072,
        0.043,
        count: 16,
        side: false,
        depth: 0.045 * reach,
        gaps: 0.6,
        lit: (t) => ribs * smooth(t / 0.3) * lerpD(1, 0.7, smooth(t)),
      ),
      // Down to the upper right.
      _ribs(
        0.043,
        0.136,
        count: 17,
        side: false,
        depth: 0.07 * reach,
        gaps: 0.6,
        lit: (t) => 0.85 * ribs * smooth((1 - t) / 0.7),
      ),
      // The right side, from the top.
      _ribs(
        -0.182,
        -0.088,
        count: 19,
        side: true,
        depth: 0.105 * reach,
        gaps: 0.4,
        lit: (t) => 0.8 * ribs * smooth(t / 0.6),
      ),
      // The middle of the right side.
      _ribs(
        -0.088,
        0.006,
        count: 19,
        side: true,
        depth: 0.13 * reach,
        gaps: 0.4,
        lit: (t) => 0.8 * ribs * lerpD(1, 0.8, smooth(t)),
      ),
      // The right side, down to where the weave ends.
      _ribs(
        0.006,
        0.074,
        count: 12,
        side: true,
        depth: 0.13 * reach,
        gaps: 0.4,
        lit: (t) => 0.6 * ribs * smooth(1 - t),
      ),
      _cuts(math.min(1, ribs / 0.3) * lerpD(0.22, 0.32, ribs), reach),
    ];
  },
  knobs: const [Knob('Ribs', 0.6), Knob('Reach', 0.5)],
);
