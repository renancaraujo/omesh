import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const polarDawnGrain = OMeshGrain(
  amount: 0.012,
  scatter: 0,
  shadows: 0.35,
  midtones: 1,
  highlights: 0.4,
);

final GalleryEntry polarDawnEntry = stillLayers(
  'Polar Dawn',
  'An arched sky behind four stacked dunes, each with thin rows of light '
      'along its crest.',
  (k) {
    final reach = lerpD(0.72, 1.28, k[0]);
    final swell = k[1];
    final flare = k[2];
    return [
      _sky(reach),
      _spot(
        const Offset(0.7, 0.512),
        0.085,
        const [C(0xfffdf2fc), C(0x60faf1fe), C(0x00f8f3ff)],
      ),
      _spot(
        Offset(0.107, 0.54 - 0.132 * reach),
        0.055,
        const [C(0x3cc8a0fa), C(0x00c8a0fa)],
        squash: 0.7,
      ),
      _rightDune(swell),
      _midDune(swell),
      _leftDune(swell),
      _frontDune(swell),
      _flare(swell, flare),
    ];
  },
  knobs: const [
    Knob('Daylight', 0.5),
    Knob('Swell', 1, min: 0.75, max: 1.55),
    Knob('Flare', 0.5),
  ],
  aspect: 1344 / 896,
);

typedef _Curve = double Function(double x);

/// A smooth curve through [points], left to right: each has an x, a y and
/// the slope the curve has there.
_Curve _through(List<(double, double, double)> points) => (x) {
      final (firstX, firstY, firstSlope) = points.first;
      final (lastX, lastY, lastSlope) = points.last;
      if (x <= firstX) return firstY + firstSlope * (x - firstX);
      if (x >= lastX) return lastY + lastSlope * (x - lastX);
      var i = 0;
      while (points[i + 1].$1 < x) {
        i++;
      }
      final (x0, y0, slope0) = points[i];
      final (x1, y1, slope1) = points[i + 1];
      final h = x1 - x0;
      final t = (x - x0) / h;
      return lerpD(y0, y1, smooth(t)) +
          t * (1 - t) * h * ((1 - t) * slope0 - t * slope1);
    };

/// [curve] with its hills [swell] times as high, measured from [_level].
_Curve _swollen(_Curve curve, double swell) =>
    (x) => _level + (curve(x) - _level) * swell;

/// The x of every point: the columns of the mesh the points shape.
List<double> _across(List<(double, double, double)> points) =>
    [for (final p in points) p.$1];

/// The height the dunes rise and sink from.
const _level = 0.6;

/// The dark dune's crest.
const _frontCrestPoints = [
  (0.0, 0.69, -0.4),
  (0.1, 0.6485, -0.36),
  (0.15, 0.635, -0.23),
  (0.2, 0.625, -0.2),
  (0.3, 0.6112, 0.0),
  (0.37, 0.624, 0.36),
  (0.41, 0.638, 0.39),
  (0.45, 0.654, 0.38),
  (0.55, 0.684, 0.215),
  (0.75, 0.7125, 0.25),
  (0.85, 0.7465, 0.41),
  (0.93, 0.783, 0.45),
  (1.02, 0.817, 0.25),
];

/// The pale light that lies on the dark dune's crest and lifts off it where
/// the flare is.
const _frontLightPoints = [
  (0.0, 0.68, -0.4),
  (0.1, 0.644, -0.26),
  (0.15, 0.6317, -0.2),
  (0.2, 0.6225, -0.2),
  (0.3, 0.607, -0.03),
  (0.37, 0.613, 0.13),
  (0.41, 0.623, 0.36),
  (0.45, 0.639, 0.42),
  (0.55, 0.6755, 0.25),
  (0.75, 0.7053, 0.24),
  (0.85, 0.739, 0.42),
  (0.93, 0.767, 0.4),
  (1.02, 0.8, 0.3),
];

/// The glassy dune's crest.
const _midCrestPoints = [
  (0.12, 0.549, -0.5),
  (0.18, 0.5183, -0.41),
  (0.235, 0.499, -0.33),
  (0.28, 0.4849, -0.28),
  (0.325, 0.4737, -0.19),
  (0.35, 0.47, -0.07),
  (0.39, 0.4712, 0.19),
  (0.45, 0.4918, 0.5),
  (0.55, 0.549, 0.635),
  (0.64, 0.6015, 0.45),
  (0.705, 0.622, 0.21),
];

/// Where the glassy dune ends, just inside the dark one.
const _midFootPoints = [
  (0.12, 0.64, -0.23),
  (0.18, 0.63, -0.2),
  (0.235, 0.6195, -0.2),
  (0.28, 0.6135, -0.09),
  (0.325, 0.6125, 0.0),
  (0.35, 0.6135, 0.1),
  (0.39, 0.6215, 0.33),
  (0.45, 0.645, 0.42),
  (0.55, 0.677, 0.223),
  (0.64, 0.6911, 0.137),
  (0.705, 0.6985, 0.119),
];

/// The blue dune's crest.
const _leftCrestPoints = [
  (0.0, 0.5508, -0.06),
  (0.06, 0.5486, 0.0),
  (0.12, 0.5501, 0.1),
  (0.2, 0.5653, 0.24),
  (0.28, 0.5813, 0.2),
  (0.325, 0.5903, 0.2),
];

/// The far dune's crest.
const _rightCrestPoints = [
  (0.63, 0.566, 0.0),
  (0.72, 0.5602, -0.16),
  (0.8, 0.5445, -0.13),
  (0.87, 0.5385, 0.0),
  (0.93, 0.5415, 0.1),
  (1.0, 0.5535, 0.2),
];

/// A mesh whose rows are [rows] and whose columns stand at [xs]. A color
/// comes from [table], at the strength [alpha] gives it; the first [skip]
/// rows take the colors of the row below them.
OMeshRect _sheet(
  List<double> xs,
  List<_Curve> rows,
  List<List<int>> table, {
  double Function(int row, int col)? alpha,
  int skip = 0,
  bool smoothColors = false,
  Color? bg,
}) {
  final from = xs.first;
  final width = xs.last - from;
  return surface(
    cols: xs.length,
    rows: rows.length,
    us: [for (final x in xs) (x - from) / width],
    bg: bg,
    smoothColors: smoothColors,
    space: OMeshColorSpace.linear,
    at: (row, u) => Offset(from + width * u, rows[row](from + width * u)),
    color: (row, col, _) => fade(
      C(0xff000000 | table[math.max(0, row - skip)][col]),
      alpha?.call(row, col) ?? 1,
    ),
  );
}

/// A dune: a see-through row just above the crest, a row of light on it, one
/// [lip] under it, and the face from that row down to [foot] at [steps]. The
/// columns in [clear] are see-through.
OMeshRect _dune(
  List<double> xs,
  _Curve crest,
  _Curve foot,
  List<double> steps,
  List<List<int>> table, {
  double lip = 0.0035,
  Set<int> clear = const {},
  bool smoothColors = false,
}) =>
    _sheet(
      xs,
      [
        (x) => crest(x) - 0.0015,
        crest,
        (x) => crest(x) + lip,
        for (final f in steps) (x) => lerpD(crest(x) + lip, foot(x), f),
      ],
      table,
      skip: 1,
      smoothColors: smoothColors,
      alpha: (row, col) => row == 0 || clear.contains(col) ? 0 : 1,
    );

/// The sky: each row sits at a height in the middle and sags by an amount at
/// both sides, with black above the first. [reach] spreads the light up from
/// the horizon.
OMeshRect _sky(double reach) {
  const rows = [
    (0.08, 0.1),
    (0.125, 0.1),
    (0.165, 0.1),
    (0.2, 0.1),
    (0.27, 0.09),
    (0.33, 0.08),
    (0.37, 0.07),
    (0.41, 0.06),
    (0.47, 0.03),
    (0.54, 0.0),
    (0.9, 0.0),
  ];
  double bow(double x) => math.pow((2 * x - 1).abs(), 2.4).toDouble();
  return _sheet(
    const [0, 0.12, 0.3, 0.5, 0.7, 0.88, 1],
    [
      for (final (y, sag) in rows)
        (x) {
          final at = y + sag * bow(x);
          return 0.54 + (at - 0.54) * (at < 0.54 ? reach : 1);
        },
    ],
    _skyColors,
    bg: black,
  );
}

OMeshRect _midDune(double swell) => _dune(
      _across(_midCrestPoints),
      _swollen(_through(_midCrestPoints), swell),
      _swollen(_through(_midFootPoints), swell),
      const [0.2, 0.4, 0.6, 0.8, 1],
      _midColors,
      clear: const {10},
    );

OMeshRect _leftDune(double swell) => _dune(
      _across(_leftCrestPoints),
      _swollen(_through(_leftCrestPoints), swell),
      _swollen(_through(_frontLightPoints), swell),
      const [0.2, 0.42, 0.72, 1],
      _leftColors,
      lip: 0.0022,
    );

OMeshRect _rightDune(double swell) => _dune(
      _across(_rightCrestPoints),
      _swollen(_through(_rightCrestPoints), swell),
      _swollen(_through(_frontLightPoints), swell),
      const [0.12, 0.25, 0.42, 0.6, 0.75, 0.88, 1],
      _rightColors,
      clear: const {0},
      smoothColors: true,
    );

/// The dark dune. The light over its crest and the crest itself are rows of
/// their own. The rows of the face crowd up to the crest in the middle, where
/// the glow is a tight band. At the right the crest fades in softly and they
/// spread wider, where the light reaches further down the face.
OMeshRect _frontDune(double swell) {
  final crest = _swollen(_through(_frontCrestPoints), swell);
  final light = _swollen(_through(_frontLightPoints), swell);
  double spread(double x) =>
      1 + 0.6 * smooth((x - 0.75) / 0.27) - 0.13 * bell(x - 0.47, 0.1);
  return _sheet(
    _across(_frontCrestPoints),
    [
      (x) => light(x) - 0.003 - 0.02 * smooth((x - 0.83) / 0.19),
      light,
      (x) => lerpD(light(x), crest(x), 0.5),
      for (final d in const [
        0.0,
        0.0025,
        0.011,
        0.021,
        0.038,
        0.065,
        0.11,
      ])
        (x) => crest(x) + d * spread(x),
      (x) => math.max(1.02, crest(x) + 0.11 * spread(x) + 0.02),
    ],
    _frontColors,
    skip: 1,
    alpha: (row, _) => row == 0 ? 0 : 1,
  );
}

/// The white flare on the shoulder of the dark dune: a hot core that leaves
/// the crest towards the right, under a wide, faint bloom. [strength] makes
/// both longer, thicker and brighter.
OMeshRect _flare(double swell, double strength) {
  final light = _swollen(_through(_frontLightPoints), swell);
  final from = lerpD(0.375, 0.32, strength);
  final to = 0.44 + 0.04 * strength + 0.28 * strength * strength;
  final size = 0.2 + 1.6 * strength;
  const heat = [
    [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
    [0.0, 0.12, 0.3, 0.32, 0.3, 0.18, 0.0],
    [0.0, 0.35, 1.0, 1.0, 0.65, 0.3, 0.0],
    [0.0, 0.35, 1.0, 1.0, 0.65, 0.3, 0.0],
    [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  ];
  double core(double x) => light(x) - 0.02 * smooth((x - 0.32) / 0.2);

  return surface(
    cols: 7,
    rows: heat.length,
    us: const [0, 0.15, 0.35, 0.5, 0.68, 0.84, 1],
    at: (row, u) {
      final x = lerpD(from, to, u);
      return Offset(
        x,
        core(x) + const [-0.05, -0.02, -0.003, 0.003, 0.01][row] * size,
      );
    },
    color: (row, col, _) =>
        fade(white, heat[row][col] * math.min(1, 1.9 * strength)),
  );
}

/// A faint spot of color in the sky; [stops] run from its middle out.
OMeshRect _spot(
  Offset center,
  double radius,
  List<Color> stops, {
  double squash = 0.45,
}) =>
    disc(
      center,
      radius,
      stops,
      segments: 6,
      squash: squash,
    );

/// The sky, a row a line, from the top down.
const _skyColors = [
  [
    0x020204,
    0x000000,
    0x010103,
    0x010103,
    0x010103,
    0x000000,
    0x020204,
  ],
  [
    0x040510,
    0x02030b,
    0x050610,
    0x050711,
    0x040510,
    0x02030c,
    0x050610,
  ],
  [
    0x0a0f29,
    0x070c1e,
    0x080f26,
    0x0c102f,
    0x0a0c24,
    0x080b1c,
    0x0c0d29,
  ],
  [
    0x15194c,
    0x131541,
    0x191c51,
    0x191e5c,
    0x161a4e,
    0x141740,
    0x15194c,
  ],
  [
    0x3a46ba,
    0x3745bf,
    0x3e4fc8,
    0x3f4ec4,
    0x3745ba,
    0x3543bb,
    0x3c44b8,
  ],
  [
    0x6d85f2,
    0x728cf8,
    0x7497fc,
    0x7093fb,
    0x6786f5,
    0x6d89f8,
    0x677df1,
  ],
  [
    0x8ca9ff,
    0xa3bcff,
    0xa0c6ff,
    0x9bbfff,
    0x8fb6ff,
    0x93b7ff,
    0x7f9afd,
  ],
  [
    0xa7c0fe,
    0xc8d8fe,
    0xbad5fe,
    0xbddbfe,
    0xb6d8fe,
    0xb6d3ff,
    0x9bb5fe,
  ],
  [
    0xb0c7ff,
    0xd3e1ff,
    0xc2d6fe,
    0xdcebfe,
    0xdfebfe,
    0xcee0fe,
    0xaec7ff,
  ],
  [
    0x8ea7fc,
    0xccd6ff,
    0xc6d7fe,
    0xecf2ff,
    0xeef3ff,
    0xcfddfe,
    0xb4c8fd,
  ],
  [
    0x8ea7fc,
    0xccd6ff,
    0xc6d7fe,
    0xf6f5ff,
    0xf4f4ff,
    0xc5d0fe,
    0xb4b0fa,
  ],
];

/// The glassy dune: its crest line, then its face down to its foot.
const _midColors = [
  [
    0xc0cdff,
    0xcadbfd,
    0xbcd3fd,
    0xb9cffd,
    0xbacffe,
    0xc3d2fc,
    0xd1d2ff,
    0xfffaff,
    0xf3f4ff,
    0xfcfeff,
    0xe8f3ff,
  ],
  [
    0xc0cdff,
    0xa9c3fa,
    0x92affa,
    0x90a4f6,
    0x8c9cf9,
    0x98a0fc,
    0xb3b2fa,
    0xe4defd,
    0xf1f3ff,
    0xf5fcff,
    0xebf3ff,
  ],
  [
    0xc0cdff,
    0x97b1fc,
    0x7a8cf9,
    0x7683eb,
    0x798fef,
    0x7e99f3,
    0x8fb2f6,
    0xc5d5fe,
    0xebeffe,
    0xebf5ff,
    0xe9f3ff,
  ],
  [
    0xc0cdff,
    0x9bb1fe,
    0x707cf7,
    0x7375e1,
    0x7887e4,
    0x7c96eb,
    0x8eb2f3,
    0xc2d3fc,
    0xe9effe,
    0xe6f2ff,
    0xe4f0ff,
  ],
  [
    0xc0cdff,
    0x9bb1fe,
    0x7986fb,
    0x7772e7,
    0x8686e4,
    0x909bea,
    0xb2bff6,
    0xdce6fd,
    0xedefff,
    0xe0ebfd,
    0xdfeaff,
  ],
  [
    0xc0cdff,
    0x9bb1fe,
    0x7986fb,
    0x8684fb,
    0xb39cfa,
    0xc9b3fa,
    0xe5e1fd,
    0xf0f2fe,
    0xeaecff,
    0xdae6ff,
    0xd8e3ff,
  ],
  [
    0xc0cdff,
    0x9bb1fe,
    0x7986fb,
    0x8684fb,
    0xd099ee,
    0xe8b8fa,
    0xf6f0fe,
    0xe8ecfe,
    0xe6eaff,
    0xd3dffd,
    0xcbd7fd,
  ],
];

/// The blue dune at the left: its crest line, then its face.
const _leftColors = [
  [
    0x7d95f8,
    0x9eb5fb,
    0xbbc7ff,
    0x93a9ff,
    0x8a87fd,
    0xb19ff8,
  ],
  [
    0x5868e6,
    0x6476ec,
    0x7082f5,
    0x6a7af3,
    0x807bf0,
    0xb494f2,
  ],
  [
    0x2a2d74,
    0x34378e,
    0x4149b0,
    0x484ed2,
    0x7a74e2,
    0xb697f4,
  ],
  [
    0x17193a,
    0x201f4c,
    0x2c2d74,
    0x3b3db2,
    0x7469d6,
    0xc096f3,
  ],
  [
    0x0e0f26,
    0x131336,
    0x1c1c54,
    0x32349a,
    0x6562cc,
    0xcc99ee,
  ],
  [
    0x0a0c2a,
    0x0f1040,
    0x1c1c69,
    0x32379c,
    0x6364ce,
    0xd099ee,
  ],
];

/// The far dune at the right: its crest line, then its face.
const _rightColors = [
  [
    0xfdfaff,
    0xfcfbff,
    0xe1edfd,
    0xcbe0fe,
    0xbdd3fe,
    0xb2c9fd,
  ],
  [
    0xf4f7fe,
    0xeff2fd,
    0xdae9fe,
    0xc1d4fe,
    0xadc2fb,
    0x9cb6fd,
  ],
  [
    0xf4f7fe,
    0xebf2fd,
    0xd6edfd,
    0xadd6fe,
    0x94c0ff,
    0x83b0fe,
  ],
  [
    0xf6fcfd,
    0xebf2fd,
    0xd7eefe,
    0xb0e0fe,
    0x92cefb,
    0x80c8f6,
  ],
  [
    0xeaf2fd,
    0xebf3fe,
    0xdaedfd,
    0xbce3fc,
    0xa6d2f2,
    0xa0c6ec,
  ],
  [
    0xe3effd,
    0xe5f1fe,
    0xd8e9ff,
    0xc0d1fe,
    0xb0b6fa,
    0xafb0f4,
  ],
  [
    0xe0ebfc,
    0xe0ebfe,
    0xcfddfe,
    0xbcc3ff,
    0xafaaff,
    0xb1b5f9,
  ],
  [
    0xdce6ff,
    0xd8e4fe,
    0xcbd9fd,
    0xc1c6ff,
    0xbdbcff,
    0xaabff8,
  ],
  [
    0xd4ddfe,
    0xcfdbfd,
    0xc3cefc,
    0xbdbef6,
    0xb1b3ee,
    0x90a5ea,
  ],
];

/// The dark dune: the light over its crest, then its face.
const _frontColors = [
  [
    0x0b0c29,
    0x1a1860,
    0x3743a5,
    0x3b48b1,
    0x8181e0,
    0xf4eaff,
    0xf2effe,
    0xdfe5fb,
    0xdfe6fc,
    0xcfdafe,
    0xc2c2fc,
    0xb4ade8,
    0x859ae0,
  ],
  [
    0x0a0b28,
    0x1a1860,
    0x3c48a9,
    0x4552b7,
    0x8187e7,
    0xc6b6ea,
    0xd6d6fb,
    0xced0fc,
    0xb6bff4,
    0xa2b1e8,
    0xaaade2,
    0xa5a5dc,
    0x7d92d7,
  ],
  [
    0x0a0a22,
    0x131555,
    0x2e3999,
    0x263088,
    0x7278da,
    0xbc7cba,
    0xcf9dca,
    0xc098cb,
    0xa9a7e9,
    0x97a3dd,
    0x989fd8,
    0x9096cc,
    0x7387ca,
  ],
  [
    0x080820,
    0x0e114b,
    0x1d1e66,
    0x262871,
    0x4a4cad,
    0x94609f,
    0x9f74b2,
    0x9577bd,
    0x8381da,
    0x858fd1,
    0x7f89c8,
    0x8389c0,
    0x6e80bf,
  ],
  [
    0x090919,
    0x0b0d2d,
    0x13153a,
    0x1e1f46,
    0x36366c,
    0x675782,
    0x706490,
    0x696297,
    0x5560b2,
    0x5a68c3,
    0x636aba,
    0x686aab,
    0x6068aa,
  ],
  [
    0x070a18,
    0x0a0b1f,
    0x0f1029,
    0x131432,
    0x29274d,
    0x4b4065,
    0x544a6e,
    0x4d4870,
    0x434388,
    0x454eae,
    0x494ea1,
    0x514c91,
    0x515498,
  ],
  [
    0x07080f,
    0x080813,
    0x090a1a,
    0x0f0d22,
    0x1b192f,
    0x2b2640,
    0x2f2944,
    0x2c2843,
    0x262547,
    0x312f69,
    0x313065,
    0x342d56,
    0x362f59,
  ],
  [
    0x06050a,
    0x06060c,
    0x070712,
    0x080814,
    0x121019,
    0x15131f,
    0x161420,
    0x161422,
    0x151427,
    0x1a1b36,
    0x1e1b32,
    0x1b182b,
    0x1d182d,
  ],
  [
    0x060407,
    0x050307,
    0x05050b,
    0x060509,
    0x08070c,
    0x08070d,
    0x08070e,
    0x08070d,
    0x08070e,
    0x0d0c18,
    0x0f0d1b,
    0x110f1c,
    0x110f1a,
  ],
  [
    0x050306,
    0x050306,
    0x050306,
    0x050306,
    0x050306,
    0x050306,
    0x050306,
    0x050306,
    0x060407,
    0x08070b,
    0x09080d,
    0x0b0912,
    0x0e0c14,
  ],
];
