import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const vanishingLineGrain = OMeshGrain(
  amount: 0.056,
  scatter: 0,
  shadows: 0.41,
  midtones: 0.39,
  highlights: 0,
);

/// One line of light across the picture: its height at the left edge, in the
/// middle and at the right edge, and its colors from left to right.
class _Line {
  const _Line(this.left, this.middle, this.right, this.colors);

  final double left;
  final double middle;
  final double right;
  final List<Color> colors;

  /// The height at [x], on the curve through the three heights.
  double y(double x) =>
      left * (1 - x) * (1 - 2 * x) +
      middle * 4 * x * (1 - x) +
      right * x * (2 * x - 1);

  /// The color at [x], between the two nearest colors.
  Color color(double x) {
    if (x <= _xs.first) return colors.first;
    for (var i = 1; i < _xs.length; i++) {
      if (x <= _xs[i]) {
        final t = (x - _xs[i - 1]) / (_xs[i] - _xs[i - 1]);
        return mix(colors[i - 1], colors[i], t);
      }
    }
    return colors.last;
  }
}

/// The line in the middle of the crisp lower edge of the light.
const _edge = 12;

/// The lines around the edge that stay in place when it sharpens: the
/// middle of the light, and the darkest line under it.
const _core = 8;
const _dark = 16;

/// Where the sheet starts and ends, a little outside the picture on every
/// side.
const _start = -0.02;
const _end = 1.02;

/// Where the knobs rest.
const _edgeRest = 0.35;
const _taperRest = 0.35;
const _reflectionRest = 0.5;

/// How far the colors under the edge slide for a full turn of the knob, in
/// widths of the picture: to the right, and to the left before the fade.
const _reachRight = 0.6;
const _reachLeft = 1.3;

/// Where the colors of a line sit.
const List<double> _xs = [_start, 0.14, 0.28, 0.41, 0.555, 0.7, 0.87, _end];

/// The lines, top to bottom.
const _lines = [
  _Line(-0.02, -0.02, -0.02, [
    C(0xff040a03),
    C(0xff040904),
    C(0xff040903),
    C(0xff050a06),
    C(0xff050b0a),
    C(0xff040c0e),
    C(0xff050e17),
    C(0xff050f19),
  ]),
  _Line(0.17, 0.13, 0.05, [
    C(0xff070904),
    C(0xff090a06),
    C(0xff060b0a),
    C(0xff090b10),
    C(0xff070f19),
    C(0xff08121e),
    C(0xff051320),
    C(0xff041121),
  ]),
  _Line(0.25, 0.21, 0.135, [
    C(0xff0f0b08),
    C(0xff110d0a),
    C(0xff130e15),
    C(0xff121322),
    C(0xff0f1635),
    C(0xff0c1b43),
    C(0xff0a1d49),
    C(0xff091b44),
  ]),
  _Line(0.305, 0.283, 0.215, [
    C(0xff1b0f0d),
    C(0xff231210),
    C(0xff271621),
    C(0xff291e38),
    C(0xff26275a),
    C(0xff1d2f77),
    C(0xff183282),
    C(0xff14327d),
  ]),
  _Line(0.35, 0.337, 0.297, [
    C(0xff2e130c),
    C(0xff471616),
    C(0xff4f1f2c),
    C(0xff502d4f),
    C(0xff4c3d81),
    C(0xff4149a9),
    C(0xff3954bb),
    C(0xff3357be),
  ]),
  _Line(0.396, 0.387, 0.365, [
    C(0xff5a1610),
    C(0xff7f211e),
    C(0xff902e37),
    C(0xff933d5e),
    C(0xff89559f),
    C(0xff746ecf),
    C(0xff6683dc),
    C(0xff5989e2),
  ]),
  _Line(0.438, 0.427, 0.42, [
    C(0xff8d1f17),
    C(0xffba2e28),
    C(0xffd13b3d),
    C(0xffd94e68),
    C(0xffcb6eb3),
    C(0xffab92da),
    C(0xff97a8e5),
    C(0xff86b0e7),
  ]),
  _Line(0.475, 0.463, 0.462, [
    C(0xffbf2c20),
    C(0xffe64135),
    C(0xfffa5a51),
    C(0xfff87578),
    C(0xffeb93be),
    C(0xffd8b1e3),
    C(0xffc1c4e9),
    C(0xffafc7ea),
  ]),
  // The middle of the light.
  _Line(0.507, 0.497, 0.498, [
    C(0xffdd3b29),
    C(0xfffc5b41),
    C(0xfffb866d),
    C(0xfff9a194),
    C(0xfff7b6c5),
    C(0xfff0c8e2),
    C(0xffe0d3ea),
    C(0xffd2d3ed),
  ]),
  _Line(0.537, 0.525, 0.514, [
    C(0xffda3929),
    C(0xfffc6040),
    C(0xfffc9065),
    C(0xfffbad8f),
    C(0xfff9bab6),
    C(0xfff8cadb),
    C(0xffe9cfe9),
    C(0xffd4d5ea),
  ]),
  _Line(0.56, 0.542, 0.529, [
    C(0xffc83222),
    C(0xfff75238),
    C(0xfffb794f),
    C(0xfffc9771),
    C(0xfffaa496),
    C(0xfff8aac3),
    C(0xffe7bde2),
    C(0xffcac9e7),
  ]),
  _Line(0.58, 0.557, 0.541, [
    C(0xffab2a1d),
    C(0xffdd3e2b),
    C(0xfffb5d3d),
    C(0xfffb7152),
    C(0xfff87c71),
    C(0xfff483a2),
    C(0xffd7a0d5),
    C(0xffb2b4e3),
  ]),
  // The crisp edge.
  _Line(0.6, 0.571, 0.552, [
    C(0xff8a2115),
    C(0xffbd3122),
    C(0xffdf432f),
    C(0xffed5140),
    C(0xffe55553),
    C(0xffd65d7f),
    C(0xffb480c9),
    C(0xff969bdd),
  ]),
  _Line(0.622, 0.588, 0.564, [
    C(0xff621810),
    C(0xff8f2318),
    C(0xffae3022),
    C(0xffb6372d),
    C(0xffa73c3e),
    C(0xff954261),
    C(0xff8161b1),
    C(0xff777dd0),
  ]),
  _Line(0.65, 0.61, 0.578, [
    C(0xff3a120b),
    C(0xff5b1811),
    C(0xff701f17),
    C(0xff6d241e),
    C(0xff612833),
    C(0xff563250),
    C(0xff534c98),
    C(0xff5b68c2),
  ]),
  _Line(0.69, 0.64, 0.593, [
    C(0xff201007),
    C(0xff2a110a),
    C(0xff331511),
    C(0xff31181d),
    C(0xff332032),
    C(0xff332c51),
    C(0xff3a438d),
    C(0xff435ab7),
  ]),
  // The darkest line.
  _Line(0.735, 0.678, 0.618, [
    C(0xff150d07),
    C(0xff190d0a),
    C(0xff1a1012),
    C(0xff1b1622),
    C(0xff1e1e42),
    C(0xff202b6a),
    C(0xff3144a1),
    C(0xff395bbe),
  ]),
  _Line(0.8, 0.756, 0.688, [
    C(0xff0b0c07),
    C(0xff0b0e0c),
    C(0xff0d111f),
    C(0xff0e193c),
    C(0xff112b73),
    C(0xff2343a5),
    C(0xff4d76dc),
    C(0xff689be8),
  ]),
  _Line(0.85, 0.812, 0.73, [
    C(0xff080d08),
    C(0xff090e11),
    C(0xff091227),
    C(0xff0a1d51),
    C(0xff113185),
    C(0xff3154bb),
    C(0xff5587df),
    C(0xff6d9fec),
  ]),
  _Line(0.885, 0.86, 0.78, [
    C(0xff070b09),
    C(0xff080d13),
    C(0xff06152c),
    C(0xff092059),
    C(0xff16358d),
    C(0xff3155bf),
    C(0xff5080df),
    C(0xff6a9bea),
  ]),
  _Line(0.935, 0.92, 0.86, [
    C(0xff070d0c),
    C(0xff050e17),
    C(0xff07142f),
    C(0xff071e5a),
    C(0xff0f3088),
    C(0xff2345ae),
    C(0xff305cc4),
    C(0xff3b66cb),
  ]),
  _Line(1.02, 1.02, 1.02, [
    C(0xff060812),
    C(0xff060e17),
    C(0xff05122d),
    C(0xff061c4e),
    C(0xff0a2366),
    C(0xff0b2c7a),
    C(0xff173797),
    C(0xff1a3898),
  ]),
];

/// Moves [y] towards [center] when [power] is above 1 and away from it when
/// it is below, and leaves [center], [top] and [bottom] where they are.
double _gather(
  double y,
  double center,
  double top,
  double bottom,
  double power,
) {
  final reach = y < center ? top - center : bottom - center;
  final t = (y - center) / reach;
  if (t <= 0 || t >= 1) return y;
  return center + reach * math.pow(t, power);
}

final GalleryEntry vanishingLineEntry = still(
  'Vanishing Line',
  'One sheet of 22 rows, each a line of light with its own colors: they '
      'crowd together under the bright band, where its edge is crisp, and '
      'fan out to the left and into the blue below.',
  (k) {
    // Below zero the edge spreads, above zero its lines crowd together.
    final crisp = k[0] - _edgeRest;
    // Below 1 the whole sheet spreads, above 1 it closes in on the edge, more
    // and more from the left to the right.
    final taper = math.pow(3.4, k[1] - _taperRest).toDouble();
    // How far the colors under the edge slide: below zero to the right, above
    // zero to the left.
    final slide = k[2] - _reflectionRest;

    double height(int row, double x) {
      var y = _lines[row].y(x);
      final center = _lines[_edge].y(x);
      if (row > _core && row < _dark) {
        // The left end moves less than the right, so it stays softer.
        final power = math.pow(3.5, crisp * lerpD(0.4, 1, smooth(x)));
        y = _gather(
          y,
          center,
          _lines[_core].y(x),
          _lines[_dark].y(x),
          power.toDouble(),
        );
      }
      return _gather(y, center, _start, _end, lerpD(1, taper, smooth(x)));
    }

    return surface(
      cols: _xs.length,
      rows: _lines.length,
      us: [for (final x in _xs) (x - _start) / (_end - _start)],
      smoothColors: false,
      space: OMeshColorSpace.oklab,
      at: (row, u) {
        final x = lerpD(_start, _end, u);
        return Offset(x, height(row, x));
      },
      color: (row, col, _) {
        final low = smooth((row - _edge) / (_dark + 1 - _edge));
        final x = _xs[col];
        // To the left, the slide fades out towards both ends: the brightest
        // blue stays at the right and the left stays dark.
        final by = slide < 0
            ? _reachRight * slide
            : _reachLeft * slide * (x - _start) * (_end - x);
        return _lines[row].color(x + by * low);
      },
    );
  },
  knobs: const [
    Knob('Edge', _edgeRest),
    Knob('Taper', _taperRest),
    Knob('Reflection', _reflectionRest),
  ],
  aspect: 1232 / 928,
);
