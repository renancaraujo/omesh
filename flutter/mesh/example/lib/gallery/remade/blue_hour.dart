import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 1232 / 928;

/// Where the columns stand.
const List<double> _xs = [
  -0.01,
  0.21,
  0.42,
  0.565,
  0.66,
  0.735,
  0.805,
  0.89,
  1.01,
];

/// The height of each row at each column, top to bottom. The rows follow the
/// bands of color: 0 to 5 are the sky, 6 is its brightest line, 7 to 9 are the
/// edge of the hill, 10 is the dark of it, and 11 to 14 are the embers.
const List<List<double>> _rows = [
  [
    -0.02,
    -0.02,
    -0.02,
    -0.02,
    -0.02,
    -0.02,
    -0.02,
    -0.02,
    -0.02,
  ],
  [
    0.24,
    0.162,
    0.122,
    0.11,
    0.099,
    0.09,
    0.09,
    0.079,
    0.075,
  ],
  [
    0.33,
    0.265,
    0.223,
    0.205,
    0.199,
    0.195,
    0.19,
    0.184,
    0.17,
  ],
  [
    0.42,
    0.355,
    0.313,
    0.295,
    0.289,
    0.285,
    0.28,
    0.279,
    0.27,
  ],
  [
    0.5,
    0.422,
    0.374,
    0.355,
    0.35,
    0.35,
    0.35,
    0.349,
    0.34,
  ],
  [
    0.57,
    0.489,
    0.429,
    0.41,
    0.411,
    0.421,
    0.441,
    0.46,
    0.45,
  ],
  [
    0.645,
    0.58,
    0.5,
    0.46,
    0.476,
    0.508,
    0.547,
    0.555,
    0.545,
  ],
  [
    0.675,
    0.606,
    0.527,
    0.495,
    0.514,
    0.558,
    0.607,
    0.625,
    0.61,
  ],
  [
    0.7,
    0.63,
    0.556,
    0.525,
    0.544,
    0.594,
    0.648,
    0.67,
    0.655,
  ],
  [
    0.735,
    0.665,
    0.591,
    0.56,
    0.584,
    0.628,
    0.683,
    0.711,
    0.7,
  ],
  [
    0.79,
    0.709,
    0.643,
    0.615,
    0.633,
    0.668,
    0.718,
    0.752,
    0.76,
  ],
  [
    0.888,
    0.804,
    0.735,
    0.703,
    0.698,
    0.719,
    0.756,
    0.803,
    0.82,
  ],
  [
    0.987,
    0.936,
    0.865,
    0.85,
    0.842,
    0.848,
    0.866,
    0.903,
    0.927,
  ],
  [
    0.997,
    0.968,
    0.935,
    0.93,
    0.93,
    0.936,
    0.946,
    0.961,
    0.97,
  ],
  [
    1.005,
    1.005,
    1.005,
    1.005,
    1.005,
    1.005,
    1.005,
    1.005,
    1.005,
  ],
];

/// The color of each row at each column.
const List<List<Color>> _colors = [
  [
    C(0xff070803),
    C(0xff070803),
    C(0xff060807),
    C(0xff040809),
    C(0xff04080b),
    C(0xff05090c),
    C(0xff05090c),
    C(0xff020a0c),
    C(0xff020a0d),
  ],
  [
    C(0xff020c18),
    C(0xff020c16),
    C(0xff020c18),
    C(0xff000c1a),
    C(0xff020e1e),
    C(0xff040d1c),
    C(0xff020e1e),
    C(0xff010d1b),
    C(0xff010d1b),
  ],
  [
    C(0xff071635),
    C(0xff051336),
    C(0xff061439),
    C(0xff071641),
    C(0xff081742),
    C(0xff071844),
    C(0xff071844),
    C(0xff051641),
    C(0xff05173b),
  ],
  [
    C(0xff102775),
    C(0xff0d2676),
    C(0xff112981),
    C(0xff132c88),
    C(0xff132c86),
    C(0xff122b85),
    C(0xff122a84),
    C(0xff132c86),
    C(0xff132d82),
  ],
  [
    C(0xff2447bd),
    C(0xff2242b9),
    C(0xff2346be),
    C(0xff2747c0),
    C(0xff2644bc),
    C(0xff2745bd),
    C(0xff2747be),
    C(0xff2846be),
    C(0xff2849bd),
  ],
  [
    C(0xff4c72df),
    C(0xff426adc),
    C(0xff4069dd),
    C(0xff3e65da),
    C(0xff4363da),
    C(0xff4a67dd),
    C(0xff5872e0),
    C(0xff677ce7),
    C(0xff677ee8),
  ],
  [
    C(0xff7496ed),
    C(0xff6593e9),
    C(0xff5c92ec),
    C(0xff567de6),
    C(0xff667de7),
    C(0xff8389e7),
    C(0xffa395ea),
    C(0xffac9beb),
    C(0xffb19feb),
  ],
  [
    C(0xff5e7ee4),
    C(0xff446bdd),
    C(0xff456fe2),
    C(0xff496fe3),
    C(0xff6a76e4),
    C(0xff9e87e5),
    C(0xffd495dc),
    C(0xffe3a4d9),
    C(0xffe9a8dc),
  ],
  [
    C(0xff2545b9),
    C(0xff1835a1),
    C(0xff1836a1),
    C(0xff2747c3),
    C(0xff5756ce),
    C(0xffa96cd0),
    C(0xffe872a0),
    C(0xffeb8fa3),
    C(0xfff298af),
  ],
  [
    C(0xff0c215a),
    C(0xff071945),
    C(0xff071944),
    C(0xff112674),
    C(0xff303498),
    C(0xff85469d),
    C(0xffc34462),
    C(0xffe85758),
    C(0xfff16c68),
  ],
  [
    C(0xff0b1222),
    C(0xff041020),
    C(0xff04101e),
    C(0xff081535),
    C(0xff222055),
    C(0xff5c2d63),
    C(0xff9e2d44),
    C(0xffcb3535),
    C(0xffe94036),
  ],
  [
    C(0xff3b1a1c),
    C(0xff281327),
    C(0xff1f1127),
    C(0xff27152e),
    C(0xff481c38),
    C(0xff782138),
    C(0xffa5252d),
    C(0xffcb2d25),
    C(0xffe4382b),
  ],
  [
    C(0xffd4342b),
    C(0xffdd3339),
    C(0xffdd3740),
    C(0xffc72b2a),
    C(0xffc42622),
    C(0xffcd2923),
    C(0xffda2e24),
    C(0xffe73427),
    C(0xfff3422f),
  ],
  [
    C(0xffde372c),
    C(0xfff0463e),
    C(0xfff7674e),
    C(0xffec3b2e),
    C(0xffe83328),
    C(0xffeb3528),
    C(0xffef3929),
    C(0xfff33e2b),
    C(0xfff54b32),
  ],
  [
    C(0xffdf372c),
    C(0xfff55d48),
    C(0xfff99b58),
    C(0xfff64c35),
    C(0xfff33f2e),
    C(0xfff3402c),
    C(0xfff2422c),
    C(0xfff4472f),
    C(0xfff65135),
  ],
];

/// How far each row leans its middle columns to the right.
const List<double> _lean = [
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0.035,
  0.095,
  0.095,
  0.095,
];

/// How much of the rise of the crest each row follows.
const List<double> _lift = [
  0,
  0.06,
  0.18,
  0.36,
  0.6,
  0.85,
  1,
  1,
  1,
  1,
  0.88,
  0.7,
  0.18,
  0.05,
  0,
];

/// How much of the spread of the edge the rows around it follow: those above
/// it follow row 6, those below it row 9. Rows 7 and 8 are placed by [_dusk]
/// itself.
const List<double> _spread = [
  0,
  0,
  0.12,
  0.3,
  0.55,
  0.8,
  1,
  0,
  0,
  1,
  1,
  0.85,
  0.1,
  0,
  0,
];

/// How much of the climb of the embers each row follows, going up.
const List<double> _climb = [
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0.35,
  0.65,
  0.9,
  0.5,
  0,
];

/// How much of the climb of the embers each row follows, going down. The last
/// rows leave the frame together; going up, the last one stays on the bottom
/// edge, so the frame is covered.
const List<double> _sink = [
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0,
  0.35,
  0.65,
  1,
  1,
  1,
];

/// A smooth curve through [ys], one for each of [_xs].
double _through(List<double> ys, double x) {
  var i = 0;
  while (i < _xs.length - 2 && x > _xs[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = j == 0 ? 0 : j - 1;
    final b = j == _xs.length - 1 ? j : j + 1;
    return (ys[b] - ys[a]) / (_xs[b] - _xs[a]);
  }

  final w = _xs[i + 1] - _xs[i];
  final t = (x - _xs[i]) / w;
  final t2 = t * t;
  final t3 = t2 * t;
  return ys[i] * (2 * t3 - 3 * t2 + 1) +
      slope(i) * w * (t3 - 2 * t2 + t) +
      ys[i + 1] * (3 * t2 - 2 * t3) +
      slope(i + 1) * w * (t3 - t2);
}

/// The whole picture: rows that lie along the bands of color, bunched up
/// where the sky meets the hill.
///
/// [crest] raises or lowers the hill, [blur] is the width of its edge as a
/// share of the one in [_rows], and [climb] moves the embers up or down, less
/// at the right, where they meet the sky.
OMeshRect _dusk(double crest, double blur, double climb) {
  double y(int row, double x) {
    final edge = _through(_rows[7], x);
    final base = _through(_rows[row], x);
    final spread = switch (row) {
      7 => 0.0,
      8 => base - edge,
      _ => (_through(_rows[row < 7 ? 6 : 9], x) - edge) * _spread[row],
    };
    final ember = climb * (climb > 0 ? _climb : _sink)[row];
    return base +
        spread * (blur - 1) -
        crest * _lift[row] * bell(x - 0.56, 0.2) -
        ember * (1 - 0.7 * smooth((x - 0.55) / 0.35));
  }

  final from = _xs.first;
  final width = _xs.last - from;
  return surface(
    cols: _xs.length,
    rows: _rows.length,
    us: [for (final x in _xs) (x - from) / width],
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final column = from + width * u;
      final x = column + _lean[row] * bell(column - 0.6, 0.13);
      return Offset(x, y(row, x));
    },
    color: (row, col, _) => _colors[row][col],
  );
}

/// The grain every mesh of the example is drawn with.
const blueHourGrain = OMeshGrain(
  amount: 0.018,
  scatter: 1,
  shadows: 0.8,
  highlights: 0.8,
);

final GalleryEntry blueHourEntry = still(
  'Blue Hour',
  'One mesh whose rows lie along the bands of color, bunched up where the '
      'blue sky meets the dark hill.',
  (k) => _dusk(
    lerpD(-0.1, 0.1, k[0]),
    lerpD(0.35, 1.65, k[1]),
    lerpD(-0.08, 0.08, k[2]),
  ),
  knobs: const [
    Knob('Crest', 0.5),
    Knob('Edge blur', 0.5),
    Knob('Embers', 0.5),
  ],
  aspect: _aspect,
);
