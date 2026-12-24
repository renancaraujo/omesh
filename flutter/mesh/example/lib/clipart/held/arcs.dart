import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// A smooth curve in picture units (x runs 0.._aspect, so that normals are
/// true right angles on screen), traced from how sharply it turns along its
/// length.
class _Path {
  _Path(Offset start, double heading, this.length, this.bend) {
    final h = length / _steps;
    var p = start;
    var a = heading;
    _p.add(p);
    _a.add(a);
    for (var i = 0; i < _steps; i++) {
      final k = bend((i + 0.5) * h);
      final mid = a + k * h / 2;
      p += _dir(mid) * h;
      a += k * h;
      _p.add(p);
      _a.add(a);
    }
  }

  static const _steps = 240;

  final double length;

  /// How sharply the curve turns at each length along it; positive turns
  /// towards [normal].
  final double Function(double s) bend;

  final _p = <Offset>[];
  final _a = <double>[];

  static Offset _dir(double a) => Offset(math.cos(a), math.sin(a));

  /// The point a fraction [t] of the way along, straight on past the ends.
  Offset at(double t) {
    if (t <= 0) return _p.first + _dir(_a.first) * (t * length);
    if (t >= 1) return _p.last + _dir(_a.last) * ((t - 1) * length);
    final x = t * _steps;
    final i = math.min(x.floor(), _steps - 1);
    final f = x - i;
    final h = length / _steps;
    final f2 = f * f;
    final f3 = f2 * f;
    // Hermite between the traced points, with their headings as tangents.
    return _p[i] * (2 * f3 - 3 * f2 + 1) +
        _dir(_a[i]) * (h * (f3 - 2 * f2 + f)) +
        _p[i + 1] * (3 * f2 - 2 * f3) +
        _dir(_a[i + 1]) * (h * (f3 - f2));
  }

  /// The unit normal at [t], to the right of the way the curve runs.
  Offset normal(double t) {
    final x = t.clamp(0.0, 1.0) * _steps;
    final i = math.min(x.floor(), _steps - 1);
    final a = lerpD(_a[i], _a[i + 1], x - i);
    return Offset(-math.sin(a), math.cos(a));
  }

  /// Signed curvature at [t].
  double curl(double t) => bend(t.clamp(0.0, 1.0) * length);
}

/// Where the row [d] to the right of [b] meets [a], as fractions along [b]
/// and [a], polished from [guess] by Newton's method.
(double, double) _meet(_Path a, _Path b, double d, (double, double) guess) {
  Offset row(double t) => b.at(t) + b.normal(t) * d;
  var (t, s) = guess;
  const e = 1e-4;
  for (var i = 0; i < 6; i++) {
    final f = row(t) - a.at(s);
    final ft = (row(t + e) - row(t)) / e;
    final fs = (a.at(s) - a.at(s + e)) / e;
    final det = ft.dx * fs.dy - ft.dy * fs.dx;
    t += (fs.dx * f.dy - f.dx * fs.dy) / det;
    s += (f.dx * ft.dy - ft.dx * f.dy) / det;
  }
  return (t, s);
}

/// A first guess at where [a] and [b] cross.
(double, double) _cross(_Path a, _Path b) {
  var best = (double.infinity, 0.5, 0.5);
  for (var i = 0; i <= 24; i++) {
    for (var j = 0; j <= 24; j++) {
      final d = (a.at(i / 24) - b.at(j / 24)).distanceSquared;
      if (d < best.$1) best = (d, j / 24, i / 24);
    }
  }
  return _meet(a, b, 0, (best.$2, best.$3));
}

/// The light on the lit side of a line, by distance from it before the
/// glow knob widens it: white at the line, then a warm bloom that falls
/// off over a tenth of the picture's width.
const _bloom = [
  (0.0, C(0xfffffaf0)),
  (0.0012, C(0xf5ffecb8)),
  (0.003, C(0xebffd474)),
  (0.006, C(0xdbffc050)),
  (0.011, C(0xbfffb034)),
  (0.018, C(0xabffa424)),
  (0.028, C(0x75ffa020)),
  (0.042, C(0x3dffa020)),
  (0.062, C(0x12ffa020)),
  (0.09, C(0x03ffa020)),
  (0.13, C(0x00ffa020)),
];

/// Distances of the rows of a lit edge, one per step of [_bloom].
final List<double> _falloff = [for (final (x, _) in _bloom) x];

/// The light at distance [x] on the lit side of a line.
Color _lit(double x) {
  for (var i = 1; i < _bloom.length; i++) {
    final (x1, c1) = _bloom[i];
    if (x <= x1) {
      final (x0, c0) = _bloom[i - 1];
      return Color.lerp(c0, c1, (x - x0) / (x1 - x0))!;
    }
  }
  return _bloom.last.$2;
}

/// The same row on the side that stays dark: only the line's own edge.
Color _unlit(double x) => fade(_lit(x), math.exp(-x / 0.0011));

/// Rows this close to a line are the line itself, which stays a hairline.
const _line = 0.003;

/// How far out the row at nominal distance [x] sits when the glow is
/// widened by [s]. Rows past [_line] move out in proportion, so no row can
/// pass another whatever [s] is.
double _out(double x, double s) => x <= _line ? x : _line + (x - _line) * s;

/// [top] laid over [under], as one color.
Color _over(Color top, Color under) {
  final a = top.a + under.a * (1 - top.a);
  if (a <= 0) return top;
  final u = under.a * (1 - top.a);
  return Color.from(
    alpha: a,
    red: (top.r * top.a + under.r * u) / a,
    green: (top.g * top.a + under.g * u) / a,
    blue: (top.b * top.a + under.b * u) / a,
  );
}

/// Column positions along [0, 1], denser where [density] is higher.
List<double> _spread(int n, double Function(double u) density) {
  const steps = 200;
  final acc = [0.0];
  for (var i = 0; i < steps; i++) {
    acc.add(acc.last + density((i + 0.5) / steps));
  }
  final us = <double>[];
  var j = 0;
  for (var c = 0; c < n; c++) {
    final target = acc.last * c / (n - 1);
    while (j < steps - 1 && acc[j + 1] < target) {
      j++;
    }
    final f = ((target - acc[j]) / (acc[j + 1] - acc[j])).clamp(0.0, 1.0);
    us.add((j + f) / steps);
  }
  return us;
}

/// The long edge, lit on its left up to [ua] and on its right after it.
OMeshRect _long(_Path a, double ua, double glow) {
  final xs = [
    for (final x in _falloff.reversed) -x,
    for (final x in _falloff.skip(1)) x,
  ];
  // The light changes sides where the other edge arrives.
  double left(double u) =>
      (0.45 + 0.55 * smooth(u / ua)) * (1 - smooth((u - ua) / 0.055));
  double right(double u) => smooth((u - ua + 0.015) / 0.07);
  // Rows on the inside of a turn are kept shallower than the turn, and
  // start drawing in a little before it, so they never cut its corner.
  double widen(double u, double side) {
    final k = math.max(a.curl(u) * side, a.curl(u + 0.04) * side);
    return k <= 0 ? glow : math.min(glow, 0.7 / (k * _falloff.last));
  }

  return surface(
    cols: 16,
    rows: xs.length,
    us: _spread(
      16,
      (u) => 1 + 3 * bell(u - ua, 0.05) + 5 * smooth((u - 0.78) / 0.18),
    ),
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (r, u) {
      final x = xs[r];
      final side = x < 0 ? -1.0 : 1.0;
      // The line narrows to a point at the tip.
      final narrow = x.abs() <= _line ? 1 - 0.8 * smooth((u - 0.94) / 0.06) : 1;
      final d = _out(x.abs(), widen(u, side)) * narrow;
      final p = a.at(u) + a.normal(u) * (side * d);
      return Offset(p.dx / _aspect, p.dy);
    },
    color: (r, _, u) {
      final x = xs[r].abs();
      final side = xs[r] < 0 ? -1.0 : 1.0;
      final w = side < 0 ? left(u) : right(u);
      final c = Color.lerp(_unlit(x), _lit(x), w)!;
      if (x <= _line) return c;
      // Glow squeezed into a tight turn dims instead of bunching up, and
      // only the line itself reaches the tip.
      final room = math.pow(widen(u, side) / glow, 1.5);
      return fade(c, room * (1 - smooth((u - 0.93) / 0.07)));
    },
  );
}

/// The short edge [b], which rises from below and stops on [a] where
/// [meet] says (as fractions along [b] and [a]). Its far side is a warm
/// sheet whose every row ends exactly on the long edge.
OMeshRect _short(_Path a, _Path b, (double, double) meet, double glow) {
  final xs = [
    -_line,
    -_falloff[1],
    for (final x in _falloff) x,
    0.19,
    0.26,
  ];
  final (tb, ta) = meet;
  final apex = a.at(ta);
  // Every row must end on the long edge before it starts to curl, so the
  // sheet is never deeper than the distance from there to this edge.
  var bend = ta;
  while (bend < 1 && a.curl(bend) < 0) {
    bend += 0.01;
  }
  final corner = a.at(bend);
  var foot = 0.0;
  for (var i = 0; i <= 40; i++) {
    final t = tb * i / 40;
    if ((b.at(t) - corner).distance < (b.at(foot) - corner).distance) {
      foot = t;
    }
  }
  final gap = corner - b.at(foot);
  final room = gap.dx * b.normal(foot).dx + gap.dy * b.normal(foot).dy;
  final s = math.min(glow, (0.9 * room - _line) / (xs.last - _line));
  double depth(double x) => x < 0 ? x : _out(x, s);

  final ends = <(double, double)>[];
  var guess = (tb, ta);
  for (final x in xs) {
    guess = _meet(a, b, depth(x), guess);
    ends.add(guess);
  }
  const fs = [0.0, 0.3, 0.52, 0.68, 0.8, 0.88, 0.94, 0.975, 1.0];
  return surface(
    cols: fs.length,
    rows: xs.length,
    flow: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (r, f) {
      final x = xs[r];
      final t = f * ends[r].$1;
      final p = b.at(t) + b.normal(t) * depth(x);
      return Offset(p.dx / _aspect, p.dy);
    },
    color: (r, _, f) {
      final x = xs[r];
      final t = f * ends[r].$1;
      final edge =
          x < 0 ? _unlit(-x) : fade(_lit(x), 0.6 + 0.4 * math.pow(t / tb, 2));
      // The sheet is lit most where the two edges meet.
      final p = b.at(t) + b.normal(t) * depth(x);
      final hit = math.exp(-(p - apex).distance / 0.17);
      final body = fade(
        mix(const C(0xffff8c0c), const C(0xffffc450), hit * hit * hit),
        x <= 0 ? 0 : (0.2 + 0.8 * hit) * (1 - smooth(x / xs.last)),
      );
      return _over(edge, body);
    },
  );
}

/// A soft round glow where the long edge ends.
OMeshRect _tip(Offset c, double glow) {
  const stops = [
    (0.0, C(0xe0fff6e0)),
    (0.002, C(0xa6ffe4a0)),
    (0.006, C(0x60ffc458)),
    (0.014, C(0x32ffa828)),
    (0.026, C(0x12ffa020)),
    (0.045, C(0x00ffa020)),
  ];
  return polar(
    segments: 8,
    rings: stops.length,
    squash: _aspect,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    center: (_) => Offset(c.dx / _aspect, c.dy),
    radius: (r, _) => _out(stops[r].$1, glow) / _aspect,
    color: (r, _, __) => stops[r].$2,
  );
}

/// The orange behind everything: deepest at the top right, brightest at
/// the top left.
OMeshRect _ground() {
  Edge row(double y, Color left, Color right) =>
      Edge((_) => y, (x) => mix(left, right, (x + 0.05) / 1.1));
  return bands(
    [
      row(-0.05, const C(0xffff6a08), const C(0xffb42c00)),
      row(0.5, const C(0xfff04c04), const C(0xffec4804)),
      row(1.05, const C(0xffe84604), const C(0xfff65006)),
    ],
    cols: 2,
    smoothColors: false,
  );
}

final GalleryEntry arcsEntry = stillLayers(
  'Kiln',
  'Two sheets on orange. Each edge is one white row, then rows that fade '
      'out on one side only; the short edge stops on the long one, which '
      'ends in a curl.',
  (k) {
    // A wide arc whose turn tightens sharply over its last stretch.
    final a = _Path(
      const Offset(0.035, -0.1),
      88 * math.pi / 180,
      0.95,
      (s) => -1.15 + (k[1] / 0.05) * math.exp((s - 0.95) / 0.05),
    );
    final b = _Path(
      const Offset(-0.03, 1.07),
      (-79 + (k[2] - 0.5) * 12) * math.pi / 180,
      0.95,
      (_) => 0.42,
    );
    final meet = _cross(a, b);
    return [
      _ground(),
      _short(a, b, meet, k[0]),
      _long(a, meet.$2, k[0]),
      _tip(a.at(1), k[0]),
    ];
  },
  knobs: const [
    Knob('Glow', 1.2, min: 0.6, max: 1.6),
    Knob('Curl', 1.8, min: 1, max: 2.3),
    Knob('Tilt', 0.5),
  ],
  aspect: _aspect,
);
