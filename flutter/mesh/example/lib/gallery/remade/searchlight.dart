import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Fine film grain, strongest in the midtones, with a light scatter.
const searchlightGrain = OMeshGrain(
  amount: 0.052,
  scatter: 2.5,
  shadows: 0.35,
  highlights: 0.1,
);

final GalleryEntry searchlightEntry = animated(
  'Searchlight',
  'One mesh whose rows run along the beam: they swing around its narrow end '
      'and open and close, while the columns carry the orange along it.',
  (t, k) {
    final spread = k[0];
    final sway = _loop(t, 18, 43, 61);
    final breath = _loop(t, 21, 53, 37);
    final swing = 0.1 * (k[2] - 0.5) - 0.115 * sway.dy;
    final travel = 0.14 * (k[1] - 0.5) - 0.13 * sway.dx;
    final stretch = 0.2 * _loop(t, 31, 17, 47).dy;
    final above = 0.2 * breath.dy;
    final below = -0.24 * breath.dx;
    final glow = 0.07 * _rise(t, 13) + 0.04 * _rise(t, 31);

    // Keeps the top row clear of the rows below it when they open wide.
    final lift = 0.45 * math.max(0.0, spread - 1);

    return surface(
      cols: _xs.length,
      rows: _rows.length,
      us: _xs,
      space: OMeshColorSpace.linear,
      at: (row, u) {
        // Moves the inner columns along the beam, and apart or together
        // around the heat, and leaves both ends in place.
        final inner = math.sin(math.pi * u.clamp(0.0, 1.0));
        final x = u + _carried[row] * inner * (travel + stretch * (u - _heat));

        // Opens and closes the rows around the ridge, each side of it at its
        // own pace, then turns them around the narrow end.
        final ridge = _along(_rows[_ridge], x);
        final turned = ridge + swing * _swung[row] * x;
        if (row == _ridge) return Offset(x, turned);
        final wide = (row < _ridge ? above : below) * (0.35 + 0.65 * x);
        final open = lerpD(1, spread * (1 + wide), _loose[row]);
        return Offset(
          x,
          turned +
              (_along(_rows[row], x) - ridge) * open -
              (row == 0 ? lift : 0),
        );
      },
      // Brightens the heat and lets it settle again.
      color: (row, col, _) => _lit(
        _colors[row][col],
        1 + glow * _hotRows[row] * _hotCols[col],
      ),
    );
  },
  knobs: const [
    Knob('Spread', 1, min: 0.65, max: 1.3),
    Knob('Reach', 0.5),
    Knob('Tilt', 0.5),
  ],
  aspect: 1232 / 928,
);

/// A slow wander along a loop, from zero at three seconds: three turns with
/// the periods [a], [b] and [c] in seconds.
///
/// Its two parts are a quarter turn apart, so one is on its way while the
/// other turns back.
Offset _loop(double t, double a, double b, double c) {
  final s = tau * (t - 3);
  return Offset.fromDirection(s / a, 0.6) -
      Offset.fromDirection(s / b, 0.25) -
      Offset.fromDirection(s / c, 0.15) -
      const Offset(0.2, 0);
}

/// A swell from 0 to 1 and back every [period] seconds, zero at three
/// seconds.
double _rise(double t, double period) =>
    0.5 - 0.5 * math.cos(tau * (t - 3) / period);

/// [color] with its light multiplied by [gain].
Color _lit(Color color, double gain) => gain == 1
    ? color
    : Color.from(
        alpha: color.a,
        red: math.min(1, color.r * gain),
        green: math.min(1, color.g * gain),
        blue: math.min(1, color.b * gain),
      );

/// Where along the beam the heat sits.
const _heat = 0.47;

/// How far each row goes along with the columns.
const _carried = [0.0, 0.5, 0.85, 1.0, 1.0, 1.0, 1.0, 1.0, 0.85, 0.5, 0.0];

/// How far each row opens and closes.
const _loose = [0.0, 0.95, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.75, 0.0];

/// How far each row swings.
const _swung = [0.0, 0.95, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.8, 0.5];

/// How much of the glow each row and each column takes.
const _hotRows = [0.0, 0.0, 0.0, 0.3, 0.7, 1.0, 1.0, 1.0, 0.5, 0.0, 0.0];
const _hotCols = [
  0.0,
  0.3,
  0.7,
  1.0,
  1.0,
  1.0,
  0.8,
  0.5,
  0.2,
  0.0,
  0.0,
  0.0,
];

/// The height of a row at [x], on a smooth curve through its [keys], which
/// stand a quarter of the width apart. Past the sides it runs on straight.
double _along(List<double> keys, double x) {
  final n = keys.length - 1;
  if (x < 0) return keys[0] + (keys[1] - keys[0]) * n * x;
  if (x > 1) return keys[n] + (keys[n] - keys[n - 1]) * n * (x - 1);
  final i = math.min((x * n).floor(), n - 1);
  final f = x * n - i;
  final p0 = keys[math.max(i - 1, 0)];
  final p1 = keys[i];
  final p2 = keys[i + 1];
  final p3 = keys[math.min(i + 2, n)];
  return p1 +
      0.5 * f * (p2 - p0) +
      f * f * (p0 - 2.5 * p1 + 2 * p2 - 0.5 * p3) +
      0.5 * f * f * f * (3 * p1 - p0 - 3 * p2 + p3);
}

/// Which of [_rows] runs along the brightest part of the beam.
const _ridge = 6;

/// The heights of the rows from the top of the picture to the bottom.
const _rows = [
  [-0.06, -0.06, -0.06, -0.06, -0.06],
  [0.07, 0.09, 0.16, 0.28, 0.4],
  [0.15, 0.19, 0.31, 0.41, 0.485],
  [0.22, 0.28, 0.42, 0.51, 0.58],
  [0.29, 0.36, 0.5, 0.6, 0.69],
  [0.36, 0.425, 0.565, 0.675, 0.79],
  [0.43, 0.49, 0.625, 0.745, 0.88],
  [0.5, 0.55, 0.68, 0.8, 0.96],
  [0.6, 0.645, 0.76, 0.885, 1.04],
  [0.74, 0.76, 0.87, 0.98, 1.12],
  [1.06, 1.06, 1.06, 1.2, 1.38],
];

/// Where the columns cross the picture.
const _xs = [
  -0.05,
  0.125,
  0.25,
  0.32,
  0.385,
  0.45,
  0.52,
  0.59,
  0.655,
  0.735,
  0.86,
  1.09,
];

/// The colors of the vertices, one list a row.
const _colors = [
  [
    C(0xff4f93df),
    C(0xff1b54b4),
    C(0xff052d68),
    C(0xff032041),
    C(0xff041625),
    C(0xff021015),
    C(0xff010c0a),
    C(0xff010907),
    C(0xff010a08),
    C(0xff010a08),
    C(0xff01080a),
    C(0xff020d12),
  ],
  [
    C(0xff396cc9),
    C(0xff1d3f9a),
    C(0xff052a5f),
    C(0xff042045),
    C(0xff041a32),
    C(0xff031624),
    C(0xff03111a),
    C(0xff020f15),
    C(0xff020d11),
    C(0xff010e14),
    C(0xff021118),
    C(0xff04162c),
  ],
  [
    C(0xff2d55b8),
    C(0xff21327e),
    C(0xff0e2559),
    C(0xff08234e),
    C(0xff042149),
    C(0xff042149),
    C(0xff032048),
    C(0xff031f44),
    C(0xff041e41),
    C(0xff041e3f),
    C(0xff032048),
    C(0xff032759),
  ],
  [
    C(0xff2244a4),
    C(0xff232861),
    C(0xff1f224b),
    C(0xff1f244a),
    C(0xff1c2657),
    C(0xff1b3275),
    C(0xff163c8f),
    C(0xff10439e),
    C(0xff0c44a3),
    C(0xff0944a2),
    C(0xff0843a1),
    C(0xff0c4bac),
  ],
  [
    C(0xff1e378e),
    C(0xff252250),
    C(0xff35233b),
    C(0xff44283e),
    C(0xff5d354d),
    C(0xff724e7a),
    C(0xff6269b9),
    C(0xff4c78cf),
    C(0xff3e7fd9),
    C(0xff3285e1),
    C(0xff318ae4),
    C(0xff3692e7),
  ],
  [
    C(0xff16327e),
    C(0xff252147),
    C(0xff442537),
    C(0xff6a3138),
    C(0xffa84741),
    C(0xffd46f5b),
    C(0xffcd9fa1),
    C(0xffb5b4dc),
    C(0xff8dbdeb),
    C(0xff6ec6f8),
    C(0xff5acafa),
    C(0xff65d0fa),
  ],
  [
    C(0xff0e2a6a),
    C(0xff211f41),
    C(0xff4b2a35),
    C(0xff863637),
    C(0xffd9503e),
    C(0xfff47a49),
    C(0xffeea270),
    C(0xffe6c3bf),
    C(0xffdacde9),
    C(0xffa0d2f5),
    C(0xff6ad4fc),
    C(0xffabe8fa),
  ],
  [
    C(0xff07275a),
    C(0xff18203b),
    C(0xff3b2330),
    C(0xff6a2f33),
    C(0xffab3e39),
    C(0xffd85140),
    C(0xffe5705f),
    C(0xffd48aa1),
    C(0xffb49dd5),
    C(0xff7cb3ec),
    C(0xff5dc7f9),
    C(0xffdef6fc),
  ],
  [
    C(0xff062149),
    C(0xff0a1a2b),
    C(0xff141b23),
    C(0xff231e24),
    C(0xff2e232b),
    C(0xff342939),
    C(0xff30325f),
    C(0xff2a3f94),
    C(0xff2750b8),
    C(0xff3171d5),
    C(0xff4fb0f4),
    C(0xffeffffd),
  ],
  [
    C(0xff05192a),
    C(0xff02131c),
    C(0xff02131a),
    C(0xff02151c),
    C(0xff021927),
    C(0xff021e36),
    C(0xff012a56),
    C(0xff04367d),
    C(0xff0944a0),
    C(0xff1d60cb),
    C(0xff50aff3),
    C(0xffeffffe),
  ],
  [
    C(0xff011018),
    C(0xff000c0e),
    C(0xff000c0d),
    C(0xff020e16),
    C(0xff03121f),
    C(0xff021a30),
    C(0xff04244b),
    C(0xff00326b),
    C(0xff0c4194),
    C(0xff1d60b1),
    C(0xff50aff3),
    C(0xffeffffe),
  ],
];
