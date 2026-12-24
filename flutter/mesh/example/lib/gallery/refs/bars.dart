import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

const double _aspect = 1 / math.sqrt2;
const _paper = C(0xffeae7e2);

/// Landmarks along the gradient, as fractions of the way from black (0) to
/// the end (1): a maroon (the outer bars start there), the hottest red, the
/// end of the red-orange glow, and the point where coral has become pink.
const _maroon = 0.1;
const _hot = 0.42;
const _glow = 0.58;
const _pink = 0.79;

/// The gradient every bar holds: black, a climb into one hot red, a
/// red-orange glow that cools slowly, a short run of coral into lilac pink,
/// and last a pale tint a touch warmer than the paper. The stops are spaced
/// so the colour eases out of black, almost rests at the hot red, quickens
/// through the coral and eases into the tint, with no jump on the way.
const _stops = <(double, C)>[
  (0, C(0xff000000)),
  (_maroon, C(0xff2a0c03)),
  (0.17, C(0xff541108)),
  (0.24, C(0xff88190c)),
  (0.31, C(0xffbd250b)),
  (0.37, C(0xffe0310a)),
  (_hot, C(0xfff03a0e)),
  (0.48, C(0xfff74419)),
  (0.54, C(0xfffa5129)),
  (_glow, C(0xfffc5a37)),
  (0.63, C(0xfffd674f)),
  (0.68, C(0xffff7671)),
  (0.73, C(0xffff8795)),
  (_pink, C(0xfffe9bb8)),
  (0.86, C(0xfffcb1d2)),
  (0.93, C(0xfff9cee0)),
  (1, C(0xfff4e7e6)),
];

/// A smooth curve through [points] that never overshoots them: between two
/// points it only ever moves from one towards the other.
double _through(List<(double, double)> points, double x) {
  if (x <= points.first.$1) return points.first.$2;
  if (x >= points.last.$1) return points.last.$2;
  var i = 0;
  while (x > points[i + 1].$1) {
    i++;
  }
  double slope(int j) =>
      (points[j + 1].$2 - points[j].$2) / (points[j + 1].$1 - points[j].$1);
  // At each point, the harmonic mean of the slopes either side of it, or
  // flat where one side rises and the other falls.
  double tangent(int j) {
    if (j == 0) return slope(0);
    if (j == points.length - 1) return slope(j - 1);
    final (a, b) = (slope(j - 1), slope(j));
    return a * b <= 0 ? 0 : 2 * a * b / (a + b);
  }

  final (x0, y0) = points[i];
  final (x1, y1) = points[i + 1];
  final h = x1 - x0;
  final t = (x - x0) / h;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * y0 +
      (t3 - 2 * t2 + t) * h * tangent(i) +
      (3 * t2 - 2 * t3) * y1 +
      (t3 - t2) * h * tangent(i + 1);
}

/// The stops split into red, green and blue, each a curve of its own.
final List<List<(double, double)>> _channels = [
  for (final of in [(C c) => c.r, (C c) => c.g, (C c) => c.b])
    [for (final (at, c) in _stops) (at, of(c))],
];

/// The colour of the gradient at [s].
C _shade(double s) {
  final [r, g, b] = [for (final c in _channels) _through(c, s)];
  return C.from(alpha: 1, red: r, green: g, blue: b);
}

final GalleryEntry barsEntry = still(
  'Nightfall',
  'A row of bars that share their edges but not their rows. Every bar '
      'holds the same gradient, black through red and pink to a pale tint, '
      'started lower and tighter the nearer it sits to the middle.',
  (k) {
    // Odd, so there is a middle bar.
    final count = 2 * ((k[1] - 1) / 2).round() + 1;
    final middle = (count - 1) / 2;
    // The paper margin: the same on three sides, a little more at the foot.
    const mx = 0.025;
    const my = mx * _aspect;
    const foot = 0.03;
    // Rows per bar, evenly spaced along the gradient.
    const rows = 20;

    double edge(int j) => mx + (1 - 2 * mx) * j / count;

    // The rows of bar i, top to bottom. `out` is 0 for the middle bar and
    // 1 for the outer ones. The black ends at `top`, on a straight V; the
    // outer bars start at the top of the block, in maroon. The hottest red
    // sits 0.11 below the black in the middle bar and 0.31 below the top
    // in the outer ones. Every bar reaches its tint above the foot, the
    // middle one last. In between, the glow ends about a fifth of the way
    // from the hot red to the tint, and the pink starts a little past half
    // way in the middle bar and a little short of it in the outer ones.
    List<(double, C)> rowsOf(int i) {
      final out = (i - middle).abs() / middle;
      final top = lerpD(k[0], my, out);
      final start = i == 0 || i == count - 1 ? _maroon : 0.0;
      final hot = top + lerpD(0.11, 0.31, out);
      final tint = lerpD(0.955, 0.92, out);
      final glow = lerpD(hot, tint, lerpD(0.22, 0.17, out));
      final pink = lerpD(hot, tint, lerpD(0.54, 0.44, out));
      final points = [
        (start, top),
        (_hot, hot),
        (_glow, glow),
        (_pink, pink),
        (1.0, tint),
      ];
      (double, C) row(double s) => (_through(points, s), _shade(s));
      return [
        // The top of the block. For the outer bars it is also where their
        // gradient starts, so the first patch has no height.
        (my, _shade(start)),
        for (var r = 0; r < rows; r++) row(lerpD(start, 1, r / (rows - 1))),
        // The tint holds down to the foot, so the block keeps its corners.
        (1 - foot, _shade(1)),
      ];
    }

    final bars = [for (var i = 0; i < count; i++) rowsOf(i)];

    // Two columns per bar, both on the bar's own rows. Colours blend in
    // straight lines between rows, not in smoothsteps, so no row shows.
    return grid(
      count * 2,
      rows + 2,
      straight: true,
      smoothColors: false,
      bg: _paper,
      at: (c, r) {
        final i = c ~/ 2;
        // Neighbouring bars share an edge but not their rows.
        return (edge(c.isEven ? i : i + 1), bars[i][r].$1);
      },
      color: (c, r) => bars[c ~/ 2][r].$2,
    );
  },
  knobs: const [
    Knob('Depth', 0.5, min: 0.38, max: 0.64),
    Knob('Bars', 11, min: 7, max: 13),
  ],
  aspect: _aspect,
);
