import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// One row across a bundle: where it crosses the probe, and its color.
typedef _Stop = (double t, Color c);

const _ultra = C(0xff2333ff);
const _blue = C(0xff1f66ff);
const _azure = C(0xff2fa8ff);
const _cyan = C(0xff7adcff);
const _violet = C(0xff6a2cff);
const _purple = C(0xffa13dff);
const _pink = C(0xffff3fae);
const _amber = C(0xffffa02e);
const _ember = C(0xffff4a1c);
const _crimson = C(0xffb8104e);

// The picture is 9 wide and 16 high; lengths are measured in heights.
const double _aspect = 9 / 16;

// A camera one unit above flat ground: a point z units ahead lands 1/z below
// the horizon, and its offset to the side shrinks by 1/z as well.
const _horizon = 0.345;

// Every trail is a ring on the ground, stretched like a lane of a racetrack
// seen from one end: a ring of radius r reaches r units ahead of and behind
// its centre, but only r times this to either side (in picture widths, one
// unit away).
const _narrow = 0.25;

// Bigger rings sit further ahead and further left: the centre of a ring of
// radius r is _ahead + _back r units ahead and _lean r to the side. So the
// far sides of the rings fan apart a little instead of piling onto the
// horizon.
const _ahead = 6.3;
const _back = 0.87;
const _lean = -0.24;

// Where the trails end, well past the edges of the picture: they all head
// for the bottom left corner, so there they end close together whichever
// edge they leave by, and no patch cuts across the corner.
const _left = -0.25;
const _bottom = 1.3;

// How far a lens smears a line, in heights: a pixel of the 768 high render,
// two or three on a phone.
const _lens = 0.0011;

// The thinnest a whole bundle may get, so that far away it stays a line.
const _thin = 0.005;

double _span(Offset a, Offset b) =>
    math.sqrt(math.pow((b.dx - a.dx) * _aspect, 2) + math.pow(b.dy - a.dy, 2));

/// Where the camera stands: [vanish] is where straight ahead meets the
/// horizon, and [aside] how far to the left of the camera the track runs.
class _Ground {
  const _Ground(this.vanish, this.aside);

  final double vanish;
  final double aside;

  /// The ring whose near side passes through [p].
  ///
  /// The point is x across and z ahead; it lies on the ring of radius r
  /// when (x - lean r)² + (z - ahead - back r)² = r², a quadratic in r.
  _Ring through(Offset p) {
    final z = 1 / (p.dy - _horizon);
    final x = ((p.dx - vanish) * z - aside) / _narrow;
    final dz = z - _ahead;
    const a = 1 - _lean * _lean - _back * _back;
    final b = _lean * x + _back * dz;
    final r = (math.sqrt(b * b + a * (x * x + dz * dz)) - b) / a;
    return _Ring(this, r, math.atan2(x - _lean * r, dz - _back * r));
  }
}

/// One ring, walked by its angle: 0 is its far end, pi its near end.
class _Ring {
  _Ring(this.ground, this.r, this.start)
      : _ahead0 = _ahead + _back * r,
        _side = _narrow * r,
        _shift = _narrow * _lean * r + ground.aside;

  final _Ground ground;
  final double r;

  /// The angle at which the ring passes the point it was made through.
  final double start;

  final double _ahead0;
  final double _side;
  final double _shift;

  double depth(double phi) => _ahead0 + r * math.cos(phi);

  Offset at(double phi) {
    final w = 1 / depth(phi);
    return Offset(
      ground.vanish + (_side * math.sin(phi) + _shift) * w,
      _horizon + w,
    );
  }

  /// Positive while the ring moves right in the picture as phi grows; zero
  /// at the turn. It is the top of d/dphi of the picture's x.
  double drift(double phi) =>
      _side * _ahead0 * math.cos(phi) + _shift * r * math.sin(phi) + _side * r;

  /// The angle on the near side where the ring is [w] below the horizon.
  double near(double w) => math.acos(((1 / w - _ahead0) / r).clamp(-1.0, 1.0));

  /// The angle of the turn, where the ring is furthest right.
  double get tip => _march(start, -0.02, (phi) => drift(phi) >= 0);

  /// From [from], steps by [step] until [gone], and returns the angle where
  /// it first was, to well under a pixel.
  static double _march(double from, double step, bool Function(double) gone) {
    var a = from;
    var b = from + step;
    for (var i = 0; i < 400 && !gone(b); i++) {
      a = b;
      b += step;
    }
    for (var i = 0; i < 30; i++) {
      final m = (a + b) / 2;
      if (gone(m)) {
        b = m;
      } else {
        a = m;
      }
    }
    return (a + b) / 2;
  }
}

/// The part of a ring that is in the picture: in from the left edge along
/// the far side, round the turn, and out at the left or the bottom.
class _Trail {
  _Trail(this.ring) {
    turn = ring.tip;
    first = _Ring._march(turn, -0.02, (phi) => ring.at(phi).dx < _left);
    last = _Ring._march(ring.start, 0.02, (phi) {
      final p = ring.at(phi);
      return ring.depth(phi) < 0.05 || p.dx < _left || p.dy > _bottom;
    });

    // Its length, measured evenly by angle round the far side and evenly
    // down the picture on the near side, where it comes at the viewer.
    final w0 = 1 / ring.depth(turn);
    final w1 = 1 / ring.depth(last);
    _phis = [
      for (var i = 0; i < 90; i++) lerpD(first, turn, i / 90),
      turn,
      for (var i = 1; i < 70; i++) ring.near(lerpD(w0, w1, i / 70)),
      last,
    ];
    _lengths = [0];
    for (var i = 1; i < _phis.length; i++) {
      final step = _span(ring.at(_phis[i - 1]), ring.at(_phis[i]));
      _lengths.add(_lengths.last + math.max(step, 1e-9));
    }
  }

  final _Ring ring;

  /// The angles of the start, of the turn and of the end.
  late final double first;
  late final double turn;
  late final double last;

  late final List<double> _phis;
  late final List<double> _lengths;

  /// The angle [f] of the way along the trail from [from] to [to].
  double part(double from, double to, double f) =>
      angle(lerpD(along(from), along(to), f));

  /// The angle on the far side where the trail heads [h] below the
  /// horizontal, on its way down into the turn; or where it comes into the
  /// picture, if it is steeper there already. The trails are nested rings,
  /// so these places line up across them.
  double steep(double h) {
    var a = first;
    var b = turn;
    if (heading(a) >= h) return a;
    for (var i = 0; i < 40; i++) {
      final m = (a + b) / 2;
      if (heading(m) < h) {
        a = m;
      } else {
        b = m;
      }
    }
    return (a + b) / 2;
  }

  /// The way the trail heads at [phi], one unit long, in heights.
  Offset toward(double phi) {
    final a = ring.at(phi - 1e-5);
    final b = ring.at(phi + 1e-5);
    final d = Offset((b.dx - a.dx) * _aspect, b.dy - a.dy);
    return d / d.distance;
  }

  /// The same as an angle: 0 is to the right, pi/2 straight down (at the
  /// turn), pi to the left.
  double heading(double phi) => toward(phi).direction;

  /// How far along the trail the angle [phi] is.
  double along(double phi) {
    final i = _search(_phis, phi);
    final f = (phi - _phis[i]) / (_phis[i + 1] - _phis[i]);
    return lerpD(_lengths[i], _lengths[i + 1], f);
  }

  /// The angle [s] along the trail.
  double angle(double s) {
    final i = _search(_lengths, s);
    final f = (s - _lengths[i]) / (_lengths[i + 1] - _lengths[i]);
    return lerpD(_phis[i], _phis[i + 1], f);
  }

  /// The lengths, in heights, of the two handles that make one bezier
  /// follow the trail from [from] to [to] most closely (the least squares
  /// step of Schneider's curve fitting).
  (double, double) fit(double from, double to) {
    Offset h(Offset p) => Offset(p.dx * _aspect, p.dy);
    double dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;
    final p0 = h(ring.at(from));
    final p3 = h(ring.at(to));
    final t0 = toward(from);
    final t3 = toward(to);
    final s0 = along(from);
    final s1 = along(to);
    var c11 = 0.0;
    var c12 = 0.0;
    var c22 = 0.0;
    var x1 = 0.0;
    var x2 = 0.0;
    for (var k = 1; k < 12; k++) {
      final t = k / 12;
      final m = 1 - t;
      final a1 = t0 * (3 * m * m * t);
      final a2 = t3 * (-3 * m * t * t);
      final rest = h(ring.at(angle(lerpD(s0, s1, t)))) -
          p0 * (m * m * m + 3 * m * m * t) -
          p3 * (3 * m * t * t + t * t * t);
      c11 += dot(a1, a1);
      c12 += dot(a1, a2);
      c22 += dot(a2, a2);
      x1 += dot(a1, rest);
      x2 += dot(a2, rest);
    }
    final third = (s1 - s0) / 3;
    final det = c11 * c22 - c12 * c12;
    if (det.abs() < 1e-24) return (third, third);
    final a = (x1 * c22 - x2 * c12) / det;
    final b = (c11 * x2 - c12 * x1) / det;
    final fair = a > third * 0.2 && b > third * 0.2;
    return fair && a < third * 3 && b < third * 3 ? (a, b) : (third, third);
  }

  static int _search(List<double> xs, double x) {
    var lo = 0;
    var hi = xs.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (xs[mid] <= x) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo;
  }
}

/// A light burnt out towards white at its core.
Color _hot(Color c, double f) => mix(c, white, f);

/// Hairlines in a bunch, almost touching. Each line is how far it is from
/// the one before (the first from [t]) and the color of its core; between
/// the lines and a line's width beyond them the bunch is clear.
List<_Stop> _bunch(double t, List<(double, Color)> lines) {
  var at = t;
  final stops = <_Stop>[];
  for (final (i, (gap, core)) in lines.indexed) {
    stops.add((i == 0 ? at : at + gap / 2, fade(core, 0)));
    at += gap;
    stops.add((at, core));
  }
  final (gap, core) = lines.last;
  return stops..add((at + gap, fade(core, 0)));
}

// The river, from the innermost trail out, in four meshes (a mesh has at
// most 40 rows). Bunches of two to four hairlines, almost touching, with
// wider gaps between; most are dim, three burn out to white in the middle.
// The one warm pair rides in the middle of the river. The innermost trails
// loop round in plain sight, and go all the way round on their own.
final _loop = <_Stop>[
  ..._bunch(0, [
    (0.006, _hot(_pink, 0.25)),
    (0.006, fade(_purple, 0.8)),
    (0.005, fade(_violet, 0.6)),
  ]),
  ..._bunch(0.040, [
    (0.008, fade(_azure, 0.6)),
    (0.006, _hot(_cyan, 0.3)),
    (0.005, white),
    (0.006, _azure),
  ]),
];

final _inner = <_Stop>[
  ..._bunch(0.100, [
    (0.008, fade(_cyan, 0.45)),
    (0.007, fade(_purple, 0.6)),
  ]),
  ..._bunch(0.128, [
    (0.008, fade(_purple, 0.7)),
    (0.006, fade(_azure, 0.9)),
    (0.006, fade(_violet, 0.55)),
    (0.007, fade(_cyan, 0.5)),
  ]),
  ..._bunch(0.215, [
    (0.008, _hot(_amber, 0.25)),
    (0.007, fade(_ember, 0.85)),
  ]),
  ..._bunch(0.245, [
    (0.008, fade(_azure, 0.6)),
    (0.006, white),
    (0.007, fade(_cyan, 0.6)),
  ]),
];

final _middle = <_Stop>[
  ..._bunch(0.360, [
    (0.007, fade(_violet, 0.6)),
    (0.005, fade(_azure, 0.45)),
    (0.006, fade(_purple, 0.55)),
  ]),
  ..._bunch(0.395, [
    (0.007, fade(_cyan, 0.45)),
    (0.006, fade(_blue, 0.6)),
  ]),
  ..._bunch(0.465, [
    (0.008, fade(_azure, 0.8)),
    (0.005, white),
    (0.005, fade(_cyan, 0.7)),
  ]),
  ..._bunch(0.500, [
    (0.008, fade(_violet, 0.6)),
    (0.006, fade(_azure, 0.5)),
  ]),
];

/// A lone trail: a crisp core with a faint glow of its own.
List<_Stop> _lone(double t, Color c) => [
      (t - 0.03, fade(c, 0)),
      (t - 0.003, fade(c, 0.18)),
      (t, c),
      (t + 0.003, fade(c, 0.18)),
      (t + 0.03, fade(c, 0)),
    ];

// The near edge of the river, and two lone trails far outside it.
final _outer = <_Stop>[
  ..._bunch(0.575, [
    (0.008, fade(_azure, 0.6)),
    (0.006, fade(_purple, 0.65)),
    (0.006, fade(_violet, 0.45)),
  ]),
  ..._bunch(0.625, [
    (0.008, fade(_cyan, 0.5)),
    (0.007, fade(_blue, 0.55)),
  ]),
  ..._bunch(0.720, [
    (0.009, fade(_purple, 0.8)),
    (0.007, fade(_violet, 0.5)),
  ]),
  ..._lone(1, _purple),
  ..._lone(1.100, _azure),
];

// Far away the rest of the river is a few pixels high, too thin for its
// hairlines: a mesh of its own carries three of them, over a haze, along
// the far side.
final _far = <_Stop>[
  (0.100, fade(_cyan, 0)),
  (0.142, fade(_cyan, 0.8)),
  (0.200, fade(_violet, 0.3)),
  (0.259, _hot(_azure, 0.5)),
  (0.370, fade(_blue, 0.3)),
  (0.478, _hot(_violet, 0.45)),
  (0.600, fade(_violet, 0)),
];

// Under the lines, a haze that lights the whole river, in soft wide
// streaks: bright under the dense bunches, crimson under the warm pair,
// darker in the wide gaps, fading out past the inner and outer trails in
// its own color.
final _haze = <_Stop>[
  (0.070, fade(_violet, 0)),
  (0.105, fade(_violet, 0.45)),
  (0.150, fade(_blue, 0.6)),
  (0.226, fade(_crimson, 0.5)),
  (0.340, fade(_ultra, 0.4)),
  (0.480, fade(mix(_blue, _azure, 0.4), 0.65)),
  (0.570, fade(_blue, 0.55)),
  (0.680, fade(_violet, 0.4)),
  (0.830, fade(_ultra, 0)),
];

/// How much of its trails a bundle draws: from the left edge along the far
/// side, handing over a little before the turn ([far]); from there round
/// the turn and out ([near]); or all of it ([around]).
enum _Run { far, near, around }

/// The rows of [stops], each following the ring through `probe(t)`.
OMeshRect _bundle(
  _Ground ground,
  List<_Stop> stops,
  Offset Function(double t) probe, {
  required Offset knot,
  required double glow,
  _Run run = _Run.near,
  double strength = 1,
}) {
  final rows = stops.length;
  final trails = [
    for (final stop in stops) _Trail(ground.through(probe(stop.$1))),
  ];

  // Where the columns cross the trails. Each column crosses every trail at
  // the same kind of place, so no patch is twisted: the left edge, halfway
  // to the bend, where they head 6 and then 23 degrees down into the turn,
  // the turn itself, a little after it, and where they end. Far and near
  // bundles overlap where one hands over to the other.
  final phis = [
    for (final t in trails)
      [
        if (run != _Run.near) ...[
          t.first,
          t.part(t.first, t.steep(0.1), 0.5),
        ],
        if (run != _Run.around) t.steep(0.1),
        t.steep(0.4),
        if (run != _Run.far) ...[
          t.turn,
          t.part(t.turn, t.last, 0.18),
          t.last,
        ],
      ],
  ];
  final far = run != _Run.near;
  final cols = phis.first.length;
  final points = [
    for (var r = 0; r < rows; r++)
      [for (final p in phis[r]) trails[r].ring.at(p)],
  ];
  final heads = [
    for (var r = 0; r < rows; r++)
      [for (final p in phis[r]) trails[r].toward(p)],
  ];

  // How far the vertex in [row] is from [o] across the trails at [col].
  double across(int row, int col, Offset o, Offset head) =>
      (points[row][col].dx - o.dx) * _aspect * -head.dy +
      (points[row][col].dy - o.dy) * head.dx;

  // Far away a bundle is squeezed into less than a pixel, where it would
  // break up into dots. There it is spread about its middle row to the
  // thinnest line that can still be drawn, every row in proportion, so
  // that none of them cross.
  final mid = rows ~/ 2;
  for (var c = 0; far && c < cols; c++) {
    final o = points[mid][c];
    final head = heads[mid][c];
    final thick = math.max(
      (across(rows - 2, c, o, head) - across(1, c, o, head)).abs(),
      1e-6,
    );
    final grow = math.pow(1 + math.pow(_thin / thick, 4), 0.25) - 1;
    final pushes = [
      for (var r = 0; r < rows; r++) across(r, c, o, head) * grow,
    ];
    for (var r = 0; r < rows; r++) {
      points[r][c] +=
          Offset(-head.dy * pushes[r] / _aspect, head.dx * pushes[r]);
    }
  }
  final handles = [
    for (var r = 0; r < rows; r++)
      [
        for (var c = 0; c < cols - 1; c++)
          trails[r].fit(phis[r][c], phis[r][c + 1]),
      ],
  ];

  // What a lens would see: every row smeared over about a pixel, so trails
  // that bunch up far away run together instead of breaking into dots.
  Color seen(int row, int col) {
    final here = points[row][col];
    final head = heads[row][col];
    final off = [for (var j = 0; j < rows; j++) across(j, col, here, head)];
    const window = 3.5 * _lens;
    var a = 0.0;
    var r = 0.0;
    var g = 0.0;
    var b = 0.0;
    for (var j = 0; j < rows - 1; j++) {
      // Only the part of a patch that is within the window counts.
      final lo = math.min(off[j], off[j + 1]).clamp(-window, window);
      final hi = math.max(off[j], off[j + 1]).clamp(-window, window);
      if (hi - lo < 1e-9) continue;
      final c0 = stops[j].$2;
      final c1 = stops[j + 1].$2;
      for (var i = 0; i < 4; i++) {
        final x = lerpD(lo, hi, (i + 0.5) / 4);
        final f = smooth((x - off[j]) / (off[j + 1] - off[j]));
        final w = (hi - lo) / 4 * bell(x, _lens);
        final w0 = w * (1 - f) * c0.a;
        final w1 = w * f * c1.a;
        a += w0 + w1;
        r += w0 * c0.r + w1 * c1.r;
        g += w0 * c0.g + w1 * c1.g;
        b += w0 * c0.b + w1 * c1.b;
      }
    }
    if (a < 1e-9) return fade(stops[row].$2, 0);
    return Color.from(
      alpha: math.min(1, a / (_lens * 2.5)),
      red: r / a,
      green: g / a,
      blue: b / a,
    );
  }

  Color color(int row, int col) {
    final p = points[row][col];
    final c = seen(row, col);

    // Where the trails bunch up in the turn, the lights burn out.
    final hot = smooth(1 - _span(p, knot) / lerpD(0.05, 0.3, glow)) * 0.45;
    var out = Color.lerp(c, _hot(c, 0.7).withValues(alpha: c.a), hot)!;
    out = out.withValues(alpha: math.min(1, out.a * strength));
    // Round the far side the trails dim towards the left; there one bundle
    // hands over to the others.
    final dim = switch (run) {
      _Run.far => const <double>[0.6, 0.85, 1, 0],
      _Run.near => const <double>[0, 1, 1, 1, 1],
      _Run.around => const <double>[0.6, 0.9, 1, 1, 1, 1],
    }[col];
    out = fade(out, dim);
    // Nothing ends in a cut: not the inner side, not the outer.
    return row == 0 || row == rows - 1 ? fade(out, 0) : out;
  }

  // Every handle is set. Along a row they follow the trail. Between rows
  // they leave square to it, a third of the way to the neighbor, but never
  // further than the narrowest gap in the columns to either side: the
  // library slides each of these handles along the patch, and one sized for
  // the wide end would overshoot at the narrow end and fold it over.
  OVertex reachOut(Offset p, Offset head, double length) =>
      OVertex(p.dx + head.dx * length / _aspect, p.dy + head.dy * length);

  OVertex square(int r, int c, int to) {
    final n = Offset(-heads[r][c].dy, heads[r][c].dx);
    var g = across(to, c, points[r][c], heads[r][c]);
    for (final d in [c - 1, c + 1]) {
      if (d < 0 || d >= cols) continue;
      final h = across(to, d, points[r][d], heads[r][d]);
      if (h.abs() < g.abs()) g = h.abs() * g.sign;
    }
    return reachOut(points[r][c], n, g / 3);
  }

  return OMeshRect(
    width: cols,
    height: rows,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++)
          BezierOVertex(
            points[r][c].dx,
            points[r][c].dy,
            north: r > 0 ? square(r, c, r - 1) : null,
            south: r < rows - 1 ? square(r, c, r + 1) : null,
            east: reachOut(
              points[r][c],
              heads[r][c],
              c < cols - 1 ? handles[r][c].$1 : 0,
            ),
            west: reachOut(
              points[r][c],
              heads[r][c],
              c > 0 ? -handles[r][c - 1].$2 : 0,
            ),
          ),
    ],
    colors: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++) color(r, c),
    ],
  );
}

/// The point [x] across the picture where the turn of the ring through [p]
/// lands, given where straight ahead is.
_Ground _aim(Offset p, double aside, double x) {
  var lo = 0.2;
  var hi = 1.2;
  for (var i = 0; i < 30; i++) {
    final mid = (lo + hi) / 2;
    final ring = _Ground(mid, aside).through(p);
    if (ring.at(ring.tip).dx > x) {
      hi = mid;
    } else {
      lo = mid;
    }
  }
  return _Ground((lo + hi) / 2, aside);
}

final GalleryEntry orbitEntry = stillLayers(
  'Hairpin',
  'Light trails round a bend, seen from low down: every row is a ring on the '
      'ground, so the hairlines bunch up and thin out with distance on their '
      'own, over a wide haze that lights the gaps between them.',
  (k) {
    final spread = k[1];
    final glow = k[2];
    const start = Offset(0.06, 0.452);
    final reach = const Offset(0.72, 0.56) * spread;
    Offset probe(double t) => start + reach * math.pow(t, 1.3).toDouble();

    // The turn of the river stays inside the frame, whatever the knobs do.
    final ground = _aim(probe(0.25), lerpD(-13, -7, k[0]), 0.86);
    final spine = ground.through(probe(0.25));
    final knot = spine.at(spine.tip);

    final back = bands(
      [
        Edge.flat(-0.05, const C(0xff01030f)),
        Edge.flat(0.16, const C(0xff030924)),
        Edge.flat(_horizon, const C(0xff071650)),
        Edge.flat(0.5, const C(0xff040c33)),
        Edge.flat(1.05, const C(0xff020416)),
      ],
      cols: 2,
    );
    final bloom = disc(
      Offset(knot.dx - 0.1, _horizon + 0.01),
      lerpD(0.6, 1.2, glow),
      [
        fade(_azure, lerpD(0.3, 0.7, glow)),
        fade(_blue, lerpD(0.2, 0.45, glow)),
        fade(_blue, lerpD(0.08, 0.2, glow)),
        fade(_blue, 0),
      ],
      squash: lerpD(0.26, 0.16, glow),
      segments: 4,
    );
    final core = disc(
      knot,
      0.2,
      [
        fade(white, lerpD(0.1, 0.85, glow)),
        fade(_cyan, lerpD(0.04, 0.25, glow)),
        fade(_azure, 0),
      ],
      squash: 0.4,
      segments: 4,
    );

    return [
      back,
      bloom,
      _bundle(
        ground,
        _haze,
        probe,
        knot: knot,
        glow: glow,
        strength: lerpD(0.35, 1.4, glow),
      ),
      _bundle(ground, _far, probe, knot: knot, glow: glow, run: _Run.far),
      _bundle(ground, _loop, probe, knot: knot, glow: glow, run: _Run.around),
      _bundle(ground, _inner, probe, knot: knot, glow: glow),
      _bundle(ground, _middle, probe, knot: knot, glow: glow),
      _bundle(ground, _outer, probe, knot: knot, glow: glow),
      core,
    ];
  },
  knobs: const [
    Knob('Loop', 0.8),
    Knob('Spread', 1, min: 0.7, max: 1.2),
    Knob('Glow', 0.6),
  ],
  aspect: _aspect,
  tessellation: 10,
);
