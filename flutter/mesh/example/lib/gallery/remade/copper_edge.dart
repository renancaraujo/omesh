import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const copperEdgeGrain = OMeshGrain(
  amount: 0.026,
  scatter: 1.6,
  shadows: 0.25,
  midtones: 1,
  highlights: 0,
);

final GalleryEntry copperEdgeEntry = stillLayers(
  'Copper Edge',
  'A dark ground, one mesh whose rows follow the wave from blue through '
      'white to copper, and two hair-thin meshes for the lines',
  (k) {
    final bend = _Bend(k[0], k[1], k[2]);
    return [_night(), _band(bend), _echo(bend), _line(bend)];
  },
  knobs: const [Knob('Haze', 0.5), Knob('Copper', 0.5), Knob('Swell', 0.5)],
  aspect: 1232 / 928,
);

/// Where the columns of the band stand.
const _xs = [
  -0.02, 0.12, 0.24, 0.36, 0.47, 0.57, 0.64, 0.71, 0.79, 0.89, 1.02, //
];

/// A row of the band: its height and its color at each of [_xs]. A single
/// color runs along the whole row.
class _Row {
  const _Row(this.ys, this.colors);

  final List<double> ys;
  final List<C> colors;

  C colorAt(int col) => colors.length == 1 ? colors.first : colors[col];
}

/// The heart of the band. The rows above it are the haze, the rows below it
/// the edge.
const _heart = _Row(
  [
    0.768, 0.769, 0.756, 0.732, 0.687, 0.639, //
    0.6, 0.55, 0.506, 0.462, 0.444,
  ],
  [
    C(0xff899fec),
    C(0xff9cabf6),
    C(0xffc6c1f5),
    C(0xffe1dafa),
    C(0xfff0ebfd),
    C(0xfff3eefe),
    C(0xffeeebfd),
    C(0xffdce1fd),
    C(0xffc9cefc),
    C(0xffb2c3fb),
    C(0xffabbbfb),
  ],
);

/// The haze, from its outer rim down to the heart.
const _haze = [
  _Row(
    [
      0.4, 0.41, 0.41, 0.39, 0.34, 0.28, //
      0.22, 0.15, 0.08, 0.02, 0,
    ],
    [C(0xff0a0a08)],
  ),
  _Row(
    [
      0.533, 0.523, 0.517, 0.494, 0.453, 0.402, //
      0.35, 0.292, 0.237, 0.182, 0.15,
    ],
    [C(0xff13151c)],
  ),
  _Row(
    [
      0.572, 0.571, 0.555, 0.526, 0.483, 0.432, //
      0.385, 0.336, 0.287, 0.24, 0.206,
    ],
    [C(0xff1f233c)],
  ),
  _Row(
    [
      0.612, 0.603, 0.585, 0.554, 0.511, 0.459, //
      0.416, 0.371, 0.324, 0.283, 0.251,
    ],
    [C(0xff2f3763)],
  ),
  _Row(
    [
      0.649, 0.633, 0.612, 0.577, 0.531, 0.483, //
      0.441, 0.396, 0.352, 0.318, 0.293,
    ],
    [
      C(0xff495599),
      C(0xff48559a),
      C(0xff47549a),
      C(0xff47549a),
      C(0xff465399),
      C(0xff465399),
      C(0xff465399),
      C(0xff465399),
      C(0xff47539b),
      C(0xff48549c),
      C(0xff48549c),
    ],
  ),
  _Row(
    [
      0.718, 0.7, 0.658, 0.612, 0.562, 0.514, //
      0.475, 0.432, 0.391, 0.365, 0.35,
    ],
    [
      C(0xff7488d7),
      C(0xff7d91e2),
      C(0xff7d92e4),
      C(0xff8092e2),
      C(0xff8093e2),
      C(0xff7d93e4),
      C(0xff7c92e5),
      C(0xff7a92e5),
      C(0xff778ee9),
      C(0xff758dea),
      C(0xff748dea),
    ],
  ),
  _Row(
    [
      0.733, 0.722, 0.689, 0.629, 0.577, 0.528, //
      0.49, 0.452, 0.415, 0.394, 0.386,
    ],
    [
      C(0xff7c92de),
      C(0xff89a0ef),
      C(0xff97adf9),
      C(0xff9caef9),
      C(0xff9caef9),
      C(0xff99affa),
      C(0xff97affa),
      C(0xff97affb),
      C(0xff96aefc),
      C(0xff94acfb),
      C(0xff93adfb),
    ],
  ),
  _Row(
    [
      0.757, 0.755, 0.738, 0.695, 0.612, 0.572, //
      0.545, 0.52, 0.478, 0.442, 0.425,
    ],
    [
      C(0xff849ce8),
      C(0xff98abf7),
      C(0xffb6bcf9),
      C(0xffcfcffc),
      C(0xffd2d3fc),
      C(0xffd1d7fc),
      C(0xffcfd5fc),
      C(0xffcbd3fd),
      C(0xffc1ccfd),
      C(0xffaebffb),
      C(0xffa5b8fb),
    ],
  ),
];

/// The edge, from just under the bright line down to its outer rim.
const _edge = [
  _Row(
    [
      0.792, 0.79, 0.775, 0.7455, 0.711, 0.66, //
      0.624, 0.588, 0.546, 0.514, 0.488,
    ],
    [
      C(0xff97a5ef),
      C(0xffb2b0ec),
      C(0xffd9bedd),
      C(0xfff4d4de),
      C(0xfff9e5ea),
      C(0xfffcf1f8),
      C(0xffeaddf3),
      C(0xffc9cbf8),
      C(0xffb7c4fc),
      C(0xffaabbfc),
      C(0xffa1b6fb),
    ],
  ),
  _Row(
    [
      0.808, 0.81, 0.795, 0.769, 0.727, 0.672, //
      0.632, 0.598, 0.562, 0.531, 0.512,
    ],
    [
      C(0xff9aa4e6),
      C(0xffaea6db),
      C(0xffd1a7bd),
      C(0xffeea7a5),
      C(0xffefa59c),
      C(0xffe9a5a2),
      C(0xffcaaec8),
      C(0xff9aa3e0),
      C(0xff93abf8),
      C(0xff90aafb),
      C(0xff89a3fa),
    ],
  ),
  _Row(
    [
      0.832, 0.827, 0.806, 0.776, 0.734, 0.677, //
      0.635, 0.6045, 0.5715, 0.545, 0.539,
    ],
    [
      C(0xff7f8acb),
      C(0xff8d89be),
      C(0xffb5889a),
      C(0xffdb7f74),
      C(0xffd67f73),
      C(0xffcd827b),
      C(0xffa692b1),
      C(0xff7685c4),
      C(0xff6e83dd),
      C(0xff6c80e6),
      C(0xff6778e7),
    ],
  ),
  _Row(
    [
      0.875, 0.858, 0.829, 0.791, 0.7485, 0.692, //
      0.645, 0.616, 0.589, 0.5745, 0.584,
    ],
    [
      C(0xff434c72),
      C(0xff4b4c68),
      C(0xff604d55),
      C(0xff764a44),
      C(0xff714b45),
      C(0xff6d4c47),
      C(0xff565569),
      C(0xff424f75),
      C(0xff3f4b7f),
      C(0xff374184),
      C(0xff343d88),
    ],
  ),
  _Row(
    [
      0.896, 0.875, 0.841, 0.8025, 0.759, 0.7045, //
      0.656, 0.6255, 0.604, 0.595, 0.61,
    ],
    [
      C(0xff2e3245),
      C(0xff333341),
      C(0xff3f3338),
      C(0xff44312b),
      C(0xff45342f),
      C(0xff43332f),
      C(0xff363542),
      C(0xff2c3346),
      C(0xff262e4d),
      C(0xff252b56),
      C(0xff232953),
    ],
  ),
  _Row(
    [
      0.916, 0.897, 0.858, 0.815, 0.771, 0.714, //
      0.668, 0.639, 0.623, 0.623, 0.647,
    ],
    [
      C(0xff20222d),
      C(0xff201f27),
      C(0xff251f21),
      C(0xff231e1b),
      C(0xff27211e),
      C(0xff28221f),
      C(0xff28262d),
      C(0xff202330),
      C(0xff1b1e2e),
      C(0xff191c33),
      C(0xff191d34),
    ],
  ),
  _Row(
    [
      0.945, 0.925, 0.884, 0.838, 0.785, 0.731, //
      0.688, 0.662, 0.65, 0.662, 0.7,
    ],
    [
      C(0xff151517),
      C(0xff131313),
      C(0xff151311),
      C(0xff14120f),
      C(0xff171410),
      C(0xff181512),
      C(0xff1a191a),
      C(0xff14161a),
      C(0xff12131b),
      C(0xff11121c),
      C(0xff101119),
    ],
  ),
  _Row(
    [
      1, 0.975, 0.95, 0.9, 0.85, 0.81, //
      0.79, 0.77, 0.78, 0.82, 0.89,
    ],
    [
      C(0xff0d0d0c),
      C(0xff0d0d0b),
      C(0xff0d0c09),
      C(0xff0d0c08),
      C(0xff0d0c08),
      C(0xff0d0c08),
      C(0xff0c0c0a),
      C(0xff0c0c0b),
      C(0xff0c0c0c),
      C(0xff0c0c0c),
      C(0xff0c0c0c),
    ],
  ),
];

/// A smooth curve through the points ([xs], [ys]).
double Function(double x) _through(List<double> xs, List<double> ys) {
  final last = xs.length - 1;
  double slope(int i) {
    double chord(int j) => (ys[j + 1] - ys[j]) / (xs[j + 1] - xs[j]);
    if (i == 0) return chord(0);
    if (i == last) return chord(last - 1);
    final before = xs[i] - xs[i - 1];
    final after = xs[i + 1] - xs[i];
    return (chord(i - 1) * after + chord(i) * before) / (before + after);
  }

  final slopes = [for (var i = 0; i <= last; i++) slope(i)];
  return (x) {
    var i = 0;
    while (i < last - 1 && x > xs[i + 1]) {
      i++;
    }
    final w = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / w;
    final s = 1 - t;
    return ys[i] * (1 + 2 * t) * s * s +
        slopes[i] * w * t * s * s +
        ys[i + 1] * (1 + 2 * s) * t * t -
        slopes[i + 1] * w * s * t * t;
  };
}

/// The knobs, each neutral at a half, and what they do to a height.
class _Bend {
  const _Bend(this.haze, this.copper, this.swell);

  final double haze;
  final double copper;
  final double swell;

  /// How far the haze reaches up from the heart, as a share of its
  /// natural reach.
  double get reach => 0.4 + 1.2 * haze;

  /// How far the edge falls off below the line at [x], as a share of its
  /// natural depth. Past the natural depth it only spreads on the left, under
  /// the copper.
  double depth(double x) {
    final d = 0.4 + 1.2 * copper;
    return d < 1 ? d : lerpD(d, 1, smooth((x - 0.2) / 0.45));
  }

  /// Lifts one end of the picture and lowers the other by as much.
  double lift(double x) => 0.4 * (swell - 0.5) * (0.5 - smooth(x));
}

/// The dark behind it all, a little warmer on the left.
OMeshRect _night() => grid(
      2,
      2,
      straight: true,
      at: (c, r) => (c * 1.0, r * 1.0),
      color: (c, r) => const [
        C(0xff0a0603), C(0xff0b0b09), //
        C(0xff0a0a08), C(0xff090906),
      ][r * 2 + c],
    );

/// A mesh of [rows] curves that run across the picture, with a column at
/// each of [xs]. [y] is the height of a row at any x.
OMeshRect _ribbon(
  _Bend bend, {
  required List<double> xs,
  required int rows,
  required double Function(int row, double x) y,
  required C Function(int row, int col) color,
  OMeshColorSpace? space,
  bool smoothColors = true,
}) {
  final from = xs.first;
  final to = xs.last;
  return surface(
    cols: xs.length,
    rows: rows,
    us: [for (final x in xs) (x - from) / (to - from)],
    space: space,
    smoothColors: smoothColors,
    at: (row, u) {
      final x = lerpD(from, to, u);
      return Offset(x, y(row, x) + bend.lift(x));
    },
    color: (row, col, _) => color(row, col),
  );
}

/// How far the first row of the edge sits below the bright line.
const _lineGap = 0.013;

/// The band of light: rows that follow the wave, bunched where the light
/// changes fast and see-through at both rims.
OMeshRect _band(_Bend bend) {
  final rows = [..._haze, _heart, ..._edge];
  final curves = [for (final row in rows) _through(_xs, row.ys)];
  final heart = curves[_haze.length];
  final brink = curves[_haze.length + 1];
  return _ribbon(
    bend,
    xs: _xs,
    rows: rows.length,
    smoothColors: false,
    y: (row, x) {
      final y = curves[row](x);
      if (row < _haze.length) return lerpD(heart(x), y, bend.reach);
      if (row == _haze.length) return y;
      return lerpD(brink(x) - _lineGap, y, bend.depth(x));
    },
    color: (row, col) {
      final rim = row == 0 || row == rows.length - 1;
      return fade(rows[row].colorAt(col), rim ? 0 : 1);
    },
  );
}

/// Where the columns of the bright line stand, and where it runs.
const _lineXs = [
  -0.02, 0.08, 0.18, 0.28, 0.38, 0.48, 0.58, 0.64, 0.7, 0.76, 0.83, //
];
final double Function(double x) _lineY = _through(
  _lineXs,
  const [
    0.7765, 0.7805, 0.7745, 0.7595, 0.734, //
    0.6975, 0.6495, 0.6105, 0.567, 0.513, 0.442,
  ],
);

/// How far the bright line glows up and down, at each of [_lineXs].
final double Function(double x) _lineRise = _through(
  _lineXs,
  const [
    0.007, 0.0065, 0.006, 0.006, 0.006, //
    0.0065, 0.0075, 0.01, 0.013, 0.014, 0.018,
  ],
);
final double Function(double x) _lineGlow = _through(
  _lineXs,
  const [
    0.009, 0.009, 0.0085, 0.0085, 0.009, //
    0.01, 0.012, 0.016, 0.022, 0.03, 0.04,
  ],
);
const _lineColors = [
  C(0xffc2c8fd), C(0xf0d2d0fc), C(0xeae2d8fb), C(0xf0f0e4fa), //
  C(0xfffbf0fb), C(0xfffffafd), C(0xfffef8fd), C(0xe0f8effc),
  C(0x80f4ebfd), C(0x58e8defe), C(0x00d4d0fe),
];

/// Three rows a hair apart along the wave: clear, bright, clear.
OMeshRect _line(_Bend bend) => _ribbon(
      bend,
      xs: _lineXs,
      rows: 3,
      space: OMeshColorSpace.linear,
      y: (row, x) => _lineY(x) + [-_lineRise(x), 0.0, _lineGlow(x)][row],
      color: (row, col) => fade(_lineColors[col], row == 1 ? 1 : 0),
    );

/// Where the columns of the second line stand, and where it runs.
const _echoXs = [-0.02, 0.08, 0.16, 0.25, 0.36];
final double Function(double x) _echoY =
    _through(_echoXs, const [0.8055, 0.808, 0.8025, 0.785, 0.755]);
const _echoColors = [
  C(0x30c0bcf4), C(0x3ac8bcf2), C(0x3cdcc0ea), C(0x34ecc8de), //
  C(0x00f4d0dc),
];

/// A faint second line just below the first, on the left. It dims as the
/// edge spreads.
OMeshRect _echo(_Bend bend) => _ribbon(
      bend,
      xs: _echoXs,
      rows: 3,
      space: OMeshColorSpace.linear,
      y: (row, x) =>
          lerpD(_lineY(x), _echoY(x), bend.depth(x)) + 0.008 * (row - 1),
      color: (row, col) {
        final spread = math.max(0, bend.depth(_echoXs[col]) - 1);
        return fade(_echoColors[col], row == 1 ? 1 - 1.6 * spread : 0);
      },
    );
