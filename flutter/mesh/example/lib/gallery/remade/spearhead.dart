import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const spearheadGrain = OMeshGrain(
  amount: 0.011,
  scatter: 0.4,
  shadows: 0.2,
  midtones: 1,
  highlights: 0.9,
);

final GalleryEntry spearheadEntry = stillLayers(
  'Spearhead',
  'A red wedge whose rows all start at one point, over a pale blue band.',
  (k) {
    final tip = lerpD(0.29, 0.02, k[0]);
    return [_band(tip, k[2]), _wedge(tip, k[1])];
  },
  aspect: 1232 / 928,
  knobs: const [
    Knob('Reach', 0.637),
    Knob('Haze', 0.516),
    Knob('Depth', 0.25),
  ],
);

/// One row of a mesh: its height and its color at each column.
typedef _Row = (List<double> ys, List<int> colors);

/// A smooth curve through the points ([xs], [ys]), read at [x]. It is level at
/// every high and low point, so it never swings past one.
double _curve(List<double> xs, List<double> ys, double x) {
  final last = xs.length - 1;
  double secant(int i) => (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]);
  double slope(int i) {
    if (i == 0) return secant(0);
    if (i == last) return secant(last - 1);
    if (secant(i - 1) * secant(i) <= 0) return 0;
    final before = xs[i] - xs[i - 1];
    final after = xs[i + 1] - xs[i];
    return (secant(i - 1) * after + secant(i) * before) / (before + after);
  }

  if (x <= xs.first) return ys.first + (x - xs.first) * slope(0);
  if (x >= xs.last) return ys.last + (x - xs.last) * slope(last);
  var i = 0;
  while (xs[i + 1] < x) {
    i++;
  }
  final h = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / h;
  final s = 1 - t;
  return s * s * (1 + 2 * t) * ys[i] +
      s * s * t * h * slope(i) +
      t * t * (3 - 2 * t) * ys[i + 1] -
      t * t * s * h * slope(i + 1);
}

/// A mesh with a column at each of [xs] whose rows are smooth curves.
OMeshRect _sheet(
  List<double> xs,
  List<_Row> rows, {
  OMeshColorSpace? space,
}) {
  final from = xs.first;
  final to = xs.last;
  return surface(
    cols: xs.length,
    rows: rows.length,
    us: [for (final x in xs) (x - from) / (to - from)],
    space: space,
    smoothColors: false,
    at: (row, u) {
      final x = lerpD(from, to, u);
      return Offset(x, _curve(xs, rows[row].$1, x));
    },
    color: (row, col, _) => C(rows[row].$2[col]),
  );
}

const _bandXs = [-0.02, 0.13, 0.28, 0.45, 0.65, 1.02];

/// From the dark above, through the pale band, to the dark below.
const List<_Row> _bandRows = [
  // The dark above.
  (
    [-0.02, -0.02, -0.02, -0.02, -0.02, -0.02],
    [0xff04121c, 0xff03111b, 0xff02101a, 0xff031017, 0xff030f11, 0xff061011],
  ),
  (
    [0.1, 0.1, 0.1, 0.1, 0.1, 0.1],
    [0xff031429, 0xff031629, 0xff021323, 0xff04121d, 0xff060f16, 0xff0a0f10],
  ),
  // The blue of the sky, coming up.
  (
    [0.2, 0.2, 0.2, 0.2, 0.2, 0.2],
    [0xff041e5a, 0xff021d53, 0xff011a48, 0xff05152e, 0xff070e19, 0xff080d10],
  ),
  (
    [0.28, 0.28, 0.295, 0.28, 0.28, 0.28],
    [0xff0d3393, 0xff0a2e89, 0xff062983, 0xff091a4c, 0xff090c17, 0xff080d10],
  ),
  (
    [0.34, 0.335, 0.35, 0.39, 0.42, 0.47],
    [0xff284eb7, 0xff1d44ac, 0xff143197, 0xff0d1a58, 0xff110f26, 0xff0c1230],
  ),
  (
    [0.41, 0.41, 0.45, 0.525, 0.59, 0.64],
    [0xff5874dc, 0xff546dd8, 0xff616ed8, 0xffbb66a9, 0xffd26b93, 0xffd57ebe],
  ),
  // The pale crest.
  (
    [0.475, 0.475, 0.488, 0.545, 0.61, 0.665],
    [0xff7f9ff1, 0xff799af0, 0xff798ce9, 0xff9475d4, 0xffb267b9, 0xff9669c7],
  ),
  (
    [0.512, 0.512, 0.518, 0.56, 0.625, 0.685],
    [0xff93b0f6, 0xff8dacf6, 0xff809df1, 0xff827de0, 0xff8b62c6, 0xff625ec9],
  ),
  (
    [0.54, 0.54, 0.542, 0.575, 0.64, 0.7],
    [0xff95b4f5, 0xff93b0f5, 0xff82a1f3, 0xff7780e3, 0xff6760cb, 0xff4958c8],
  ),
  // The falloff.
  (
    [0.568, 0.568, 0.57, 0.592, 0.655, 0.718],
    [0xff8dabf3, 0xff8aa6f2, 0xff7d9aef, 0xff6c7de1, 0xff4d5bca, 0xff304fc1],
  ),
  (
    [0.597, 0.597, 0.6, 0.613, 0.67, 0.738],
    [0xff778fe9, 0xff758ee9, 0xff6b86e5, 0xff5e72db, 0xff3a52c3, 0xff2244b0],
  ),
  (
    [0.648, 0.648, 0.648, 0.652, 0.692, 0.765],
    [0xff4755b6, 0xff4455c0, 0xff3a56c5, 0xff3454c4, 0xff2244af, 0xff13359b],
  ),
  // The dark below.
  (
    [0.69, 0.69, 0.69, 0.688, 0.722, 0.8],
    [0xff34326a, 0xff29307f, 0xff19308f, 0xff16389f, 0xff103093, 0xff0a277f],
  ),
  (
    [0.748, 0.748, 0.748, 0.742, 0.768, 0.845],
    [0xff2a192a, 0xff1f1a3b, 0xff10194c, 0xff071f63, 0xff042163, 0xff041f5b],
  ),
  (
    [0.8, 0.8, 0.8, 0.795, 0.82, 0.9],
    [0xff1b1318, 0xff141521, 0xff091629, 0xff041638, 0xff041640, 0xff041741],
  ),
  (
    [0.88, 0.88, 0.88, 0.88, 0.895, 0.965],
    [0xff0c0e1a, 0xff07101a, 0xff07111c, 0xff03121f, 0xff031423, 0xff021428],
  ),
  (
    [1.01, 1.01, 1.01, 1.01, 1.02, 1.06],
    [0xff020f17, 0xff031018, 0xff031018, 0xff041119, 0xff03111a, 0xff021422],
  ),
];

/// The row of [_bandRows] the light falls off from.
const _crest = 8;

/// Moves [x] with the point of the wedge when that sits at [tip]. The right
/// edge stays where it is.
double _slide(double x, double tip) {
  final from = _wedgeXs.first;
  final to = _wedgeXs.last;
  return lerpD(tip, to, (x - from) / (to - from));
}

/// The blue ground. Its columns move with the point of the wedge at [tip],
/// all but the first, and [depth] sets how far the light reaches below the
/// crest before it is dark. The last row stays below the frame.
OMeshRect _band(double tip, double depth) {
  final reach = lerpD(0.8, 1.6, depth);
  final crest = _bandRows[_crest].$1;
  return _sheet([
    _bandXs.first,
    for (final x in _bandXs.skip(1)) _slide(x, tip),
  ], [
    for (final (row, (ys, colors)) in _bandRows.indexed)
      (
        [
          for (final (col, y) in ys.indexed)
            if (row <= _crest)
              y
            else if (row == _bandRows.length - 1)
              math.max(y, crest[col] + (y - crest[col]) * reach)
            else
              crest[col] + (y - crest[col]) * reach,
        ],
        colors,
      ),
  ]);
}

const _wedgeXs = [
  0.118, 0.1305, 0.16, 0.28, 0.41, 0.5, 0.59, 0.75, 0.88, 1.02, //
];

/// From the top of the red haze, through the flame, to the violet rim. The
/// first column is nearly clear, so the point melts into the ground.
const List<_Row> _wedgeRows = [
  // The clear top edge.
  (
    [0.3695, 0.3571, 0.35, 0.31, 0.275, 0.205, 0.15, 0.1, 0.055, 0.025],
    [
      0x004860c4, 0x00304eb9, 0x002849b2, 0x000b2c87, 0x00061c54, 0x0005152a,
      0x000b0f1b, 0x000e0f13, 0x000a0d14, 0x000a0d14, //
    ],
  ),
  // The haze, from near black to deep red.
  (
    [0.3695, 0.3611, 0.362, 0.354, 0.343, 0.29, 0.243, 0.166, 0.13, 0.098],
    [
      0x244860c4, 0xff3750bc, 0xff314ab5, 0xff162f90, 0xff171d64, 0xff13163d,
      0xff191522, 0xff180f13, 0xff161012, 0xff161011, //
    ],
  ),
  (
    [0.3695, 0.3641, 0.3675, 0.384, 0.394, 0.383, 0.353, 0.29, 0.24, 0.205],
    [
      0x244860c4, 0xff4a52bd, 0xff3948b1, 0xff282f80, 0xff382553, 0xff3e1e38,
      0xff421825, 0xff451515, 0xff451413, 0xff471512, //
    ],
  ),
  (
    [0.3695, 0.3659, 0.371, 0.402, 0.426, 0.431, 0.413, 0.349, 0.291, 0.246],
    [
      0x249a60c4, 0xff6155bf, 0xff5349b2, 0xff563776, 0xff602b47, 0xff69252f,
      0xff682125, 0xff691b17, 0xff691a14, 0xff641911, //
    ],
  ),
  // The flame: red, then coral.
  (
    [0.3695, 0.3678, 0.374, 0.4125, 0.448, 0.462, 0.458, 0.402, 0.348, 0.305],
    [
      0x249a60c4, 0xff855cc1, 0xff8153b1, 0xff924575, 0xff993848, 0xff9b3135,
      0xff9a2d2c, 0xff9d281f, 0xff9d271a, 0xff9a251a, //
    ],
  ),
  (
    [0.3695, 0.3698, 0.3775, 0.4205, 0.463, 0.488, 0.505, 0.462, 0.41, 0.372],
    [
      0x249a60c4, 0xffa766c3, 0xffaf61ae, 0xffb44f76, 0xffbf484f, 0xffc54441,
      0xffd14740, 0xffd64434, 0xffd9452f, 0xffd9462c, //
    ],
  ),
  (
    [0.3695, 0.3711, 0.3805, 0.4265, 0.473, 0.5, 0.522, 0.495, 0.46, 0.435],
    [
      0x249a60c4, 0xffb469c3, 0xffc568ad, 0xffbf5780, 0xffcb525b, 0xffd24d4c,
      0xffdd534a, 0xffe85a48, 0xffef6849, 0xfff3724a, //
    ],
  ),
  (
    [0.3695, 0.3723, 0.383, 0.432, 0.482, 0.512, 0.54, 0.53, 0.51, 0.495],
    [
      0x249a60c4, 0xffb869c3, 0xffc968ad, 0xffbf5887, 0xffcf5869, 0xffd6555c,
      0xffe25d5a, 0xfff16d5c, 0xfff78466, 0xfff9956a, //
    ],
  ),
  // The pink edge and the violet rim.
  (
    [0.3695, 0.3736, 0.3855, 0.4365, 0.49, 0.523, 0.557, 0.56, 0.55, 0.54],
    [
      0x249a60c4, 0xffb567c4, 0xffc267b4, 0xffba5b92, 0xffcd5c7a, 0xffd55c6e,
      0xffdf636c, 0xfff27872, 0xfffa8e81, 0xfffaa387, //
    ],
  ),
  (
    [0.3695, 0.3749, 0.388, 0.441, 0.4975, 0.533, 0.572, 0.584, 0.581, 0.578],
    [
      0x249a60c4, 0xffa763c5, 0xffa963bd, 0xffb35fa3, 0xffc7608f, 0xffcd6184,
      0xffd46687, 0xffeb7986, 0xfff69099, 0xfff9a4a0, //
    ],
  ),
  (
    [0.3695, 0.3763, 0.3903, 0.4455, 0.505, 0.544, 0.582, 0.605, 0.61, 0.612],
    [
      0x249a60c4, 0xff8f5fc6, 0xff9363c4, 0xffa960b2, 0xffbe65a6, 0xffc266a1,
      0xffc7669e, 0xffda769f, 0xffe885aa, 0xfff098ae, //
    ],
  ),
  (
    [0.3695, 0.3779, 0.393, 0.451, 0.515, 0.557, 0.594, 0.626, 0.64, 0.643],
    [
      0x249a60c4, 0xff7a5cc7, 0xff7e63c8, 0xff9d65c0, 0xffac6cc0, 0xffaf6abd,
      0xffb167b7, 0xffba6aba, 0xffc473be, 0xffd37fc0, //
    ],
  ),
  (
    [0.3695, 0.3798, 0.3965, 0.459, 0.53, 0.575, 0.607, 0.6455, 0.661, 0.668],
    [
      0x244860c4, 0xff635bc9, 0xff6a62cc, 0xff876fd0, 0xff9577d8, 0xff9171d2,
      0xff9667c7, 0xff8963c7, 0xff8f66c8, 0xff9a6bca, //
    ],
  ),
  // The rim fades out over the band.
  (
    [0.3695, 0.3821, 0.4, 0.468, 0.541, 0.592, 0.625, 0.665, 0.681, 0.6895],
    [
      0x244860c4, 0x60545ccb, 0x605d65d0, 0x607d7adc, 0x608a7fe2, 0x607972d9,
      0x606f65ce, 0x605c5cca, 0x605e5dc9, 0x606661cc, //
    ],
  ),
  (
    [0.3695, 0.3846, 0.404, 0.486, 0.562, 0.614, 0.652, 0.693, 0.71, 0.725],
    [
      0x004860c4, 0x004b5dcc, 0x005767d3, 0x00788be8, 0x007b87e6, 0x00606fd7,
      0x00465acb, 0x002f4cbd, 0x002f4bbc, 0x00304fc0, //
    ],
  ),
];

/// The row of [_wedgeRows] the haze climbs from.
const _core = 5;

/// The red wedge, with its point at [tip]. [haze] sets how high the glow
/// climbs above the core, less and less towards the point.
OMeshRect _wedge(double tip, double haze) {
  final climb = lerpD(0.68, 1.3, haze);
  final core = _wedgeRows[_core].$1;
  double height(int row, int col, double y) {
    if (row >= _core) return y;
    final share = smooth((_wedgeXs[col] - 0.2) / 0.4);
    return core[col] + (y - core[col]) * lerpD(1, climb, share);
  }

  return _sheet(
    [for (final x in _wedgeXs) _slide(x, tip)],
    [
      for (final (row, (ys, colors)) in _wedgeRows.indexed)
        (
          [for (final (col, y) in ys.indexed) height(row, col, y)],
          colors,
        ),
    ],
    space: OMeshColorSpace.linear,
  );
}
