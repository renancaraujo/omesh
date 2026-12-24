import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const crosswindGrain = OMeshGrain(
  amount: 0.011,
  scatter: 0,
  highlights: 0.6,
);

final GalleryEntry crosswindEntry = animatedLayers(
  'Crosswind',
  'A mesh whose rows follow the light, under a mesh of see-through lines; '
      'light runs along both to where the streaks meet, and the dark lens '
      'drifts.',
  (t, k) {
    final flow = _Flow(t - 3, lerpD(-0.05, 0.15, k[0]), lerpD(0.4, 1.6, k[1]));
    return [_draw(flow), _spin(flow, k[2])];
  },
  knobs: const [
    Knob('Bank', 0.25),
    Knob('Surge', 0.5),
    Knob('Threads', 0.6),
  ],
  tessellation: 5,
  aspect: 1232 / 928,
);

/// The black of the empty top and bottom.
const _night = C(0xff060505);

/// Where the streaks meet. It holds still.
const _meet = Offset(0.66, 0.755);

/// The flow at one moment. [t] counts seconds from the moment the picture is
/// composed for, [slope] tips the flow around the point where the streaks
/// meet, and [surge] scales how far the light and the streaks move.
class _Flow {
  _Flow(this.t, this.slope, this.surge)
      : _lens = _sway(t, 13, 31, 0.3) - _lensRest,
        _dome = _sway(t, 17, 37, 1.9) - _domeRest;

  final double t;
  final double slope;
  final double surge;

  /// How far the dark lens and the swirl have drifted.
  final double _lens;
  final double _dome;

  static final double _lensRest = _sway(0, 13, 31, 0.3);
  static final double _domeRest = _sway(0, 17, 37, 1.9);

  static double _sway(double t, double a, double b, double phase) =>
      0.6 * math.sin(tau * t / a + phase) +
      0.4 * math.sin(tau * t / b + phase * 2.3);

  /// Moves a point of the picture to where it is now.
  Offset call(double x, double y) {
    // Nothing slides at the sides of the picture, so they stay covered.
    final inside = smooth(x / 0.15) * smooth((1 - x) / 0.15);
    final lens = bell(x - 0.76, 0.13) * bell(y - 0.59, 0.06);
    final dome = bell(x - 0.32, 0.17) * bell(y - 0.6, 0.09);
    final reach = 1 - bell(x - _meet.dx, 0.17);
    final swell = 0.6 * math.sin(tau * (x * 0.8 - t / 13)) +
        0.4 * math.sin(tau * (x * 1.3 - t / 21) + 2);
    return Offset(
      x + surge * inside * (0.045 * _lens * lens + 0.036 * _dome * dome),
      y + surge * 0.006 * reach * swell - slope * (x - _meet.dx),
    );
  }

  /// A stretch of light at [x], 0 to 1, that runs to the right at [pace]
  /// widths a second and is at [start] when the picture is composed.
  double glint(double x, double pace, double start) {
    final far = x - start;
    final wave = 0.35 * math.cos(tau * 0.75 * (far - t * pace)) +
        0.15 * math.cos(tau * 1.2 * (far - t * pace * 0.39));
    return (0.5 + wave) * (0.5 + wave);
  }
}

/// [color] with its light scaled by [gain]. Its weaker channels follow more
/// than its strongest, so it dims to a deeper color and brightens to a paler
/// one.
Color _lit(Color color, double gain) {
  final top = math.max(color.r, math.max(color.g, color.b));
  final low = math.min(color.r, math.min(color.g, color.b));
  final log = math.log(gain);
  double channel(double c) {
    final follow = c == top ? 0.3 : 1.5 - 0.55 * (c + low) / top;
    return math.min(1, c * math.exp(log * follow));
  }

  return Color.from(
    alpha: color.a,
    red: channel(color.r),
    green: channel(color.g),
    blue: channel(color.b),
  );
}

/// A smooth curve through the points ([xs], [ys]), which goes on straight
/// past its ends.
class _Curve {
  _Curve(this.xs, this.ys)
      : slopes = [
          for (var j = 0; j < xs.length; j++)
            () {
              final a = math.max(j - 1, 0);
              final b = math.min(j + 1, xs.length - 1);
              return (ys[b] - ys[a]) / (xs[b] - xs[a]);
            }(),
        ];

  final List<double> xs;
  final List<double> ys;
  final List<double> slopes;

  /// The height at [x].
  double call(double x) {
    if (x < xs.first) return ys.first + (x - xs.first) * slopes.first;
    if (x > xs.last) return ys.last + (x - xs.last) * slopes.last;
    var i = 0;
    while (i < xs.length - 2 && x > xs[i + 1]) {
      i++;
    }
    final w = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / w;
    final s = 1 - t;
    return ys[i] * s * s * (1 + 2 * t) +
        ys[i + 1] * t * t * (3 - 2 * t) +
        w * t * s * (slopes[i] * s - slopes[i + 1] * t);
  }
}

/// The picture without its lines, over black. One stretch of light runs
/// through the swirl and another, faster, down the pale river; each leans
/// along the streaks and fades out over the rows around it.
OMeshRect _draw(_Flow flow) => surface(
      cols: _columns.length,
      rows: _flow.length,
      us: _columns,
      bg: _night,
      space: OMeshColorSpace.linear,
      at: (row, u) {
        final line = _flow[row];
        final x = u +
            line.lean * bell(u - 0.15, 0.08) +
            line.reach * bell(u - 0.56, 0.1);
        return flow(x, line.height(x));
      },
      color: (row, col, x) {
        final line = _flow[row];
        final swirl = flow.glint(x + 0.05 * (row - 4.6), 0.13, 0.3) - 0.55;
        final river = flow.glint(x + 0.05 * (row - 8), 0.2, 0.2) - 0.7;
        final light = 0.36 * line.swirl * swirl + 0.27 * line.river * river;
        return _lit(line.colors[col], 1 + flow.surge * light);
      },
    );

/// The lines. [strength] sets how much of each strand shows.
OMeshRect _spin(_Flow flow, double strength) => surface(
      cols: _even.length,
      rows: _lines.length,
      us: _even,
      space: OMeshColorSpace.linear,
      at: (row, u) {
        final line = _lines[row];
        final p = flow(line.across(u), line.height(u));
        final slide = flow.surge *
            line.slide *
            bell(p.dx - 0.5, 0.1) *
            (0.6 * math.sin(tau * (p.dx * 0.7 - flow.t / 9)) +
                0.4 * math.sin(tau * (p.dx * 1.1 - flow.t / 14.6)));
        return Offset(p.dx, p.dy + slide);
      },
      color: (row, col, u) {
        final line = _lines[row];
        final color = line.colors[col];
        if (line.pace == 0) return color;
        final glint = flow.surge * flow.glint(u, line.pace, line.start);
        final cover = lerpD(line.least, 1.35, strength) * (0.8 + 0.35 * glint);
        return mix(color, line.peak, lerpD(0.15, 0.55, strength) * glint)
            .withValues(alpha: math.min(1, color.a * cover));
      },
    );

/// What the strands and the coral light around them brighten to.
const _cream = C(0xfffff0e0);
const _coral = C(0xffff9c88);

/// One row of the picture: its height, its color at each column, and how far
/// its colors shift to the right at the left end of the swirl ([lean]) and at
/// its right end ([reach]), which rounds both ends.
class _Row {
  _Row(
    int row,
    List<double> xs,
    List<double> ys,
    this.colors, {
    this.lean = 0,
    this.reach = 0,
  })  : height = _Curve(xs, ys),
        swirl = bell(row - 4.6, 1.3),
        river = bell(row - 8, 1.2);

  final _Curve height;
  final List<Color> colors;
  final double lean;
  final double reach;

  /// How much of the light in the swirl and in the river this row takes.
  final double swirl;
  final double river;
}

/// One line, or the light between two: where it passes and its color, at each
/// point of [_even]. Light runs along it at [pace] from [start] and turns it
/// towards [peak]; with no pace it keeps its color. [least] is how much of it
/// shows at the low end of the strands, and [slide] how far it slips up and
/// down.
class _Line {
  _Line(
    List<double> xs,
    List<double> ys,
    this.colors, {
    this.peak = _coral,
    this.least = 0.8,
    this.pace = 0,
    this.start = 0,
    this.slide = 0,
  })  : across = _Curve(_even, xs),
        height = _Curve(_even, ys);

  final _Curve across;
  final _Curve height;
  final List<Color> colors;
  final Color peak;
  final double least;
  final double pace;
  final double start;
  final double slide;
}

/// Where the points of a line sit along it.
const _even = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0];

/// Where the columns cross every row, left to right.
const _columns = [-0.01, 0.09, 0.19, 0.32, 0.47, 0.64, 0.82, 1.01];

/// The rows of the picture, top to bottom.
final _flow = <_Row>[
  // Black, like the empty top.
  _Row(
    0,
    _columns,
    [0.48, 0.43, 0.375, 0.315, 0.25, 0.19, 0.14, 0.095],
    const [
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
    ],
  ),
  // The first dark blue of the veil.
  _Row(
    1,
    _columns,
    [0.56, 0.515, 0.455, 0.395, 0.345, 0.3, 0.255, 0.215],
    const [
      C(0xff0f111c),
      C(0xff0e111d),
      C(0xff0c0f19),
      C(0xff0c1019),
      C(0xff0b0e19),
      C(0xff0a0d18),
      C(0xff090c18),
      C(0xff090c17),
    ],
  ),
  // Its violet layer.
  _Row(
    2,
    _columns,
    [0.62, 0.575, 0.52, 0.455, 0.42, 0.4, 0.385, 0.37],
    const [
      C(0xff1c2340),
      C(0xff1e2342),
      C(0xff1c213e),
      C(0xff171c34),
      C(0xff171d36),
      C(0xff1b2040),
      C(0xff181e38),
      C(0xff12172b),
    ],
    reach: 0.02,
  ),
  // The cobalt rim of the swirl.
  _Row(
    3,
    _columns,
    [0.665, 0.62, 0.562, 0.51, 0.48, 0.462, 0.455, 0.44],
    const [
      C(0xff333c6c),
      C(0xff374581),
      C(0xff384a92),
      C(0xff374993),
      C(0xff313971),
      C(0xff29325d),
      C(0xff222c4d),
      C(0xff191e36),
    ],
    lean: 0.025,
    reach: 0.04,
  ),
  // The blue shoulder, and the top of the dark lens.
  _Row(
    4,
    _columns,
    [0.7, 0.655, 0.6, 0.553, 0.548, 0.545, 0.525, 0.5],
    const [
      C(0xff40508b),
      C(0xff4f64bb),
      C(0xff5d77da),
      C(0xff556ccf),
      C(0xff485db6),
      C(0xff45569a),
      C(0xff323b69),
      C(0xff232e4c),
    ],
    lean: 0.012,
    reach: 0.05,
  ),
  // The pale heart of the swirl, and the dark lens.
  _Row(
    5,
    _columns,
    [0.74, 0.7, 0.65, 0.635, 0.617, 0.63, 0.595, 0.555],
    const [
      C(0xff455495),
      C(0xff6176d2),
      C(0xff879de8),
      C(0xff94a3e9),
      C(0xff788ae0),
      C(0xff2b3250),
      C(0xff282d48),
      C(0xff313b62),
    ],
    lean: -0.015,
    reach: 0.02,
  ),
  // The lilac over the stream, and the lilac wedge.
  _Row(
    6,
    _columns,
    [0.785, 0.757, 0.74, 0.725, 0.703, 0.69, 0.69, 0.645],
    const [
      C(0xff42528e),
      C(0xff5e70c2),
      C(0xff92a3e7),
      C(0xffaea9e1),
      C(0xffa193cb),
      C(0xff614f6e),
      C(0xff9d85bd),
      C(0xff8f8ace),
    ],
    lean: -0.02,
    reach: -0.03,
  ),
  // The top of the pale river.
  _Row(
    7,
    _columns,
    [0.83, 0.815, 0.79, 0.788, 0.78, 0.752, 0.722, 0.693],
    const [
      C(0xff5568af),
      C(0xff7e94df),
      C(0xffaab2ef),
      C(0xffc2c6f9),
      C(0xffdcbfed),
      C(0xfff2d2f8),
      C(0xffbe9ccd),
      C(0xffc6c7f2),
    ],
    reach: 0.02,
  ),
  // The middle of the river, and the bright line.
  _Row(
    8,
    _columns,
    [0.9, 0.875, 0.85, 0.862, 0.813, 0.767, 0.7525, 0.741],
    const [
      C(0xffb6c6f4),
      C(0xffcadafc),
      C(0xffcfd8fb),
      C(0xffe1defe),
      C(0xffa1a7e0),
      C(0xffae8cc2),
      C(0xfffea895),
      C(0xfffff6fd),
    ],
    lean: 0.01,
  ),
  // The top of the orange edge.
  _Row(
    9,
    _columns,
    [0.955, 0.945, 0.925, 0.897, 0.841, 0.778, 0.7605, 0.767],
    const [
      C(0xffb9bfe9),
      C(0xffd3cdee),
      C(0xffe7d7f1),
      C(0xfffdccc6),
      C(0xff95749f),
      C(0xff4c4c7b),
      C(0xfff58269),
      C(0xffff9f81),
    ],
    reach: -0.015,
  ),
  // Its hot side.
  _Row(
    10,
    _columns,
    [1.008, 0.985, 0.968, 0.922, 0.858, 0.796, 0.789, 0.804],
    const [
      C(0xfff59f85),
      C(0xfffba689),
      C(0xfff98d6b),
      C(0xfff7795d),
      C(0xff6d393b),
      C(0xff2b2330),
      C(0xff3a2425),
      C(0xff402628),
    ],
  ),
  // Black, like the empty bottom.
  _Row(
    11,
    _columns,
    [1.075, 1.045, 1.02, 0.968, 0.903, 0.87, 0.865, 0.88],
    const [
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
    ],
  ),
];

/// The lines, top to bottom.
final _lines = <_Line>[
  // Clear over the lines.
  _Line(
    [0.25, 0.4, 0.55, 0.7, 0.85, 1.02],
    [0.718, 0.72, 0.686, 0.654, 0.618, 0.558],
    const [
      C(0x00ff8078),
      C(0x00ff8078),
      C(0x00d85c5c),
      C(0x00a05868),
      C(0x008078b0),
      C(0x007a78c0),
    ],
  ),
  // A red haze, and the lilac edge of the arm.
  _Line(
    [0.25, 0.4, 0.55, 0.7, 0.85, 1.02],
    [0.725, 0.731, 0.707, 0.683, 0.647, 0.592],
    const [
      C(0x00ff8078),
      C(0x40f08890),
      C(0x66c0606c),
      C(0x66905068),
      C(0x8c8a6490),
      C(0x997e78c0),
    ],
  ),
  // The coral body, and the arm it leaves in.
  _Line(
    [0.27, 0.42, 0.56, 0.706, 0.852, 1.02],
    [0.732, 0.7405, 0.7265, 0.706, 0.666, 0.611],
    const [
      C(0x00ff9c98),
      C(0x8cff847c),
      C(0xd9fa7a74),
      C(0xccec7470),
      C(0xb3b8585c),
      C(0xa69c5c78),
    ],
    pace: 0.14,
    start: 0.6,
  ),
  // The brightest strand.
  _Line(
    [0.28, 0.425, 0.565, 0.708, 0.852, 1.02],
    [0.739, 0.7475, 0.736, 0.7155, 0.6765, 0.624],
    const [
      C(0x00ffd8d0),
      C(0xa6ff9c8c),
      C(0xf2ffd2ac),
      C(0xc0ffae98),
      C(0x99c05e66),
      C(0x66a86478),
    ],
    peak: _cream,
    least: 0.5,
    pace: 0.18,
    start: 0.52,
    slide: 0.0022,
  ),
  // The coral gap under it.
  _Line(
    [0.28, 0.419, 0.561, 0.705, 0.851, 1.02],
    [0.744, 0.7525, 0.7425, 0.7185, 0.683, 0.634],
    const [
      C(0x00ffb0a8),
      C(0xa6ff9484),
      C(0xe6ff9c78),
      C(0xccff9c88),
      C(0x00d08cb0),
      C(0x00a48cd0),
    ],
    pace: 0.14,
    start: 0.6,
  ),
  // A fainter strand that closes in on the first.
  _Line(
    [0.27, 0.41, 0.56, 0.708, 0.852, 1.02],
    [0.749, 0.758, 0.75, 0.7245, 0.694, 0.645],
    const [
      C(0x00ffd8c8),
      C(0xb3ffa094),
      C(0xf2ffdcb8),
      C(0xb3ffccc4),
      C(0x00c8a0d0),
      C(0x00a898dc),
    ],
    peak: _cream,
    least: 0,
    pace: 0.12,
    start: 0.66,
    slide: -0.0022,
  ),
  // Pink light under the strands.
  _Line(
    [0.26, 0.4, 0.55, 0.7, 0.85, 1.02],
    [0.754, 0.765, 0.7615, 0.739, 0.7395, 0.73],
    const [
      C(0x00ffd8f0),
      C(0x80ff9c94),
      C(0xe6ffc0b0),
      C(0x66f0bce4),
      C(0x00e08090),
      C(0x00f0a0b0),
    ],
  ),
  // A pink line, and the bright line at the right.
  _Line(
    [0.23, 0.387, 0.543, 0.68, 0.84, 1.02],
    [0.76, 0.7725, 0.7715, 0.7575, 0.7495, 0.7405],
    const [
      C(0x00e8e4ff),
      C(0x66f4c0e4),
      C(0xccffc0dc),
      C(0xc0ffa494),
      C(0xb3ffc4b4),
      C(0xf2fff8fc),
    ],
    peak: const C(0xffffe0dc),
    least: 0.4,
    pace: 0.155,
    start: 0.45,
  ),
  // Clear under the lines.
  _Line(
    [0.25, 0.4, 0.55, 0.69, 0.85, 1.02],
    [0.768, 0.782, 0.783, 0.764, 0.7565, 0.75],
    const [
      C(0x00e8e4ff),
      C(0x00e0c8f8),
      C(0x00d0a0e0),
      C(0x00ff7c64),
      C(0x00ff8c70),
      C(0x00ffa890),
    ],
  ),
];
