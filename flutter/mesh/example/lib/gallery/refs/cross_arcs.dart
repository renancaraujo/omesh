import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry crossArcsEntry = stillLayers(
  'Kiln',
  'Two curves on orange, each a pale row with its glow on one side only. '
      'The wedge where they meet is a lighter sheet, lit along both edges.',
  _build,
  knobs: const [Knob('Glow', 0.5), Knob('Curl', 1, min: 0.6, max: 1.25)],
  aspect: 9 / 16,
);

/// The width of the picture, in heights. Curves are drawn in heights, so a
/// hairline is as thin across as it is along.
const double _w = 9 / 16;

/// From heights to the 0..1 square the mesh lives in.
Offset _p(Offset q) => Offset(q.dx / _w, q.dy);

/// Where the long curve ends in its hook.
const _tip = 0.992;

/// Where the short curve leaves the long one.
const _meetY = 0.5744;

/// A curve drawn by steering: [turn] is its heading at each length along it,
/// from straight down, positive to the right.
class _Curve {
  _Curve(Offset start, this.turn, double from, double to) {
    final back = (-from / _h).ceil();
    final ahead = (to / _h).ceil();
    _first = -back * _h;
    final behind = <Offset>[start];
    var p = start;
    for (var i = 0; i < back; i++) {
      p -= dir(-i * _h - _h / 2) * _h;
      behind.add(p);
    }
    _pts.addAll(behind.reversed);
    p = start;
    for (var i = 0; i < ahead; i++) {
      p += dir(i * _h + _h / 2) * _h;
      _pts.add(p);
    }
  }

  static const _h = 0.0015;
  final double Function(double s) turn;
  final _pts = <Offset>[];
  late final double _first;

  Offset dir(double s) => Offset(math.sin(turn(s)), math.cos(turn(s)));

  /// The side the light falls on: right of the heading.
  Offset side(double s) => Offset(math.cos(turn(s)), -math.sin(turn(s)));

  Offset at(double s) {
    final f = ((s - _first) / _h).clamp(0.0, _pts.length - 1.0001);
    final i = f.floor();
    final t = f - i;
    final s0 = _first + i * _h;
    final t2 = t * t;
    final t3 = t2 * t;
    return _pts[i] * (2 * t3 - 3 * t2 + 1) +
        dir(s0) * (_h * (t3 - 2 * t2 + t)) +
        _pts[i + 1] * (3 * t2 - 2 * t3) +
        dir(s0 + _h) * (_h * (t3 - t2));
  }

  int _below(double y) {
    var lo = 0;
    var hi = _pts.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (_pts[mid].dy <= y) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  /// The curve's x where it crosses the level [y].
  double xAt(double y) {
    final i = _below(y);
    final a = _pts[i];
    final b = _pts[i + 1];
    final dy = b.dy - a.dy;
    final t = (y - a.dy) / dy;
    final m0 = math.tan(turn(_first + i * _h)) * dy;
    final m1 = math.tan(turn(_first + (i + 1) * _h)) * dy;
    final t2 = t * t;
    final t3 = t2 * t;
    return a.dx * (2 * t3 - 3 * t2 + 1) +
        m0 * (t3 - 2 * t2 + t) +
        b.dx * (3 * t2 - 2 * t3) +
        m1 * (t3 - t2);
  }

  /// How much longer a level step across the curve is than a square one.
  double stretchAt(double y) {
    final i = _below(y);
    final m = math.tan(turn(_first + i * _h));
    return math.sqrt(1 + m * m);
  }

  /// The length along the curve where it crosses the level [y].
  double sAt(double y) {
    final i = _below(y);
    final a = _pts[i].dy;
    final b = _pts[i + 1].dy;
    return _first + (i + (y - a) / (b - a)) * _h;
  }
}

List<OMeshRect> _build(List<double> k) {
  final glow = 0.5 + k[0];
  final curl = k[1];

  double turnA(double s) {
    final c = math.min(s, _tip);
    final h = math.max<double>(0, c - 0.909);
    return 0.017 +
        1.077 * c -
        0.141 * c * c -
        curl * (184.7 * h * h - 121.3 * h * h * h);
  }

  final a = _Curve(const Offset(0.0062, 0), turnA, -0.12, 1.4);
  final sMeet = a.sAt(_meetY);
  final b = _Curve(
    a.at(sMeet),
    (s) => -(0.801 - 1.876 * s + 1.4035 * s * s),
    -0.06,
    0.7,
  );
  final wedge = _Wedge(a, b, glow);

  return [
    _field(),
    wedge.mesh(),
    _left(a, b, sMeet),
    _seam(b, wedge),
    _edge(a, sMeet, glow),
    _spark(a),
  ];
}

/// The orange behind everything: deep at the top, bright low down.
OMeshRect _field() {
  Edge level(double y, Color c) => Edge.flat(y, c);
  return bands(
    [
      level(-0.05, const C(0xffb42c00)),
      level(0.3, const C(0xffd23b02)),
      level(0.6, const C(0xffef4905)),
      level(0.82, const C(0xfffd5607)),
      level(0.92, const C(0xfff74f05)),
      level(1.05, const C(0xffea4602)),
    ],
    cols: 3,
    smoothColors: false,
    space: OMeshColorSpace.linear,
  );
}

/// The colour of the left side, far from the curves and right at them.
Color _leftFar(double y) => ramp(
      const [
        C(0xfffe6c08),
        C(0xfffe6607),
        C(0xfffd5e07),
        C(0xfffa5205),
        C(0xfff14804),
        C(0xffde3f02),
        C(0xffce3702),
        C(0xffc63401),
        C(0xffc23101),
      ],
      (y + 0.05) / 1.15,
    );

/// A wide, faint brightening of the left side towards the curves.
Color _leftNear(double y) {
  final t = y - _meetY;
  return mix(const C(0xfffe5a07), _leftFar(y), smooth(t / 0.12));
}

Color _leftEdge(double y) {
  final t = y - _meetY;
  if (t < 0.03) {
    return mix(const C(0xffff860c), const C(0xfffa600a), smooth(t / 0.03));
  }
  return ramp(
    const [C(0xfffa600a), C(0xfff24a04), C(0xffd63d04), C(0xffcc3602)],
    (t - 0.03) / 0.45,
  );
}

/// The lighter sheet between the two curves, lit along both of its edges and
/// brightest where they meet.
class _Wedge {
  _Wedge(this.a, this.b, this.glow);

  final _Curve a;
  final _Curve b;
  final double glow;

  static const _ys = [
    0.0, 0.008, 0.024, 0.05, 0.09, 0.14, 0.19, 0.225, 0.248, 0.264, //
    0.278, 0.29, 0.31, 0.36, 0.44, 0.53,
  ];
  static const _fromB = [0.003, 0.009, 0.022, 0.05];
  static const _fromA = [0.09, 0.045, 0.02, 0.007];

  int get rows => 5 + _fromB.length + _fromA.length;

  double _share(double d) => 0.5 * (1 - math.exp(-2 * d));

  double xOf(int row, double y) {
    final xb = b.xAt(y);
    final xa = a.xAt(y);
    final width = math.max(xa - xb, 1e-4);
    final open = smooth(width / 0.02);
    final kb = b.stretchAt(y);
    final ka = a.stretchAt(y);
    if (row == 0) return xb - 0.004 * kb * open;
    if (row == 1) return xb;
    if (row == rows - 1) return xa + 0.002 * ka * open;
    if (row == rows - 2) return xa;
    final i = row - 2;
    if (i < _fromB.length) return xb + width * _share(_fromB[i] * kb / width);
    if (i == _fromB.length) return xb + width * 0.5;
    final j = i - _fromB.length - 1;
    return xa - width * _share(_fromA[j] * ka / width);
  }

  /// The sheet's colour at a distance [db] from the short curve and [da]
  /// from the long one, [t] below the point where they meet.
  Color tone(double db, double da, double t) {
    final sideB = (0.3 + 0.7 * math.exp(-t / 0.25)) *
        (0.2 * math.exp(-db / (0.004 * glow)) +
            0.8 * math.exp(-db / (0.02 * glow)));
    final sideA = 0.85 *
        (1 - smooth((t - 0.25) / 0.05)) *
        (0.2 * math.exp(-da / (0.006 * glow)) +
            0.8 * math.exp(-da / (0.036 * glow)));
    final sheet =
        0.45 * math.exp(-t / 0.04) + 0.17 * (1 - smooth((t - 0.12) / 0.16));
    final i = 1 - (1 - sideB) * (1 - sideA) * (1 - sheet);
    final c = ramp(
      const [
        C(0xffff6a06),
        C(0xffff840a),
        C(0xffffa420),
        C(0xffffc44c),
        C(0xffffe082),
      ],
      i,
    );
    return fade(c, smooth(i / 0.3));
  }

  Color toneAt(double x, double y) => tone(
        math.max(0, (x - b.xAt(y)) / b.stretchAt(y)),
        math.max(0, (a.xAt(y) - x) / a.stretchAt(y)),
        y - _meetY,
      );

  OMeshRect mesh() {
    return surface(
      cols: _ys.length,
      rows: rows,
      us: [for (final y in _ys) y / _ys.last],
      at: (row, u) {
        final y = _meetY + u * _ys.last;
        return _p(Offset(xOf(row, y), y));
      },
      color: (row, _, u) {
        final y = _meetY + u * _ys.last;
        final c = toneAt(xOf(row.clamp(1, rows - 2), y), y);
        // The last row, just past the long curve, lets the sheet thin out
        // over a pixel instead of stopping on a jagged edge.
        return row == rows - 1 ? c.withValues(alpha: 0) : c;
      },
      smoothColors: false,
      space: OMeshColorSpace.linear,
    );
  }
}

/// Everything left of the two curves, a little brighter close to them.
OMeshRect _left(_Curve a, _Curve b, double sMeet) {
  const fromA = -0.06;
  const toB = 0.62;
  final length = sMeet - fromA + toB;
  final uMeet = (sMeet - fromA) / length;
  final sa = [-0.06, 0.1, 0.26, 0.42, 0.55];
  final sb = [0.06, 0.16, 0.3, 0.45, 0.62];
  final us = [
    for (final s in sa) (s - fromA) / length,
    uMeet,
    for (final s in sb) uMeet + s / length,
  ];
  final kMeet = sa.length;

  Offset edge(double u) =>
      u <= uMeet ? a.at(fromA + u * length) : b.at((u - uMeet) * length);
  const shifts = [0.0, 0.22, 0.1, 0.035, 0.01, 0.0];
  const wide = [0.0, 0.0, 0.45, 0.75, 0.9, 1.0];
  const lifts = [0.0, 0.0, 0.0, 0.2, 0.55, 1.0];

  final mesh = surface(
    cols: us.length,
    rows: shifts.length,
    us: us,
    at: (row, u) {
      final e = edge(u);
      if (row == 0) return _p(Offset(-0.32, e.dy));
      return _p(Offset(e.dx - shifts[row], e.dy));
    },
    color: (row, _, u) {
      final y = edge(u).dy;
      final base = mix(_leftFar(y), _leftNear(y), wide[row]);
      return mix(base, _leftEdge(y), lifts[row]);
    },
    smoothColors: false,
    space: OMeshColorSpace.linear,
  );

  // The two curves meet at a point: give that corner its own two headings.
  final vertices = [...mesh.vertices];
  final into = a.dir(sMeet) * length;
  final out = b.dir(0) * length;
  final prev = us[kMeet] - us[kMeet - 1];
  final next = us[kMeet + 1] - us[kMeet];
  for (var row = 1; row < shifts.length; row++) {
    final v = vertices[row * us.length + kMeet] as BezierOVertex;
    vertices[row * us.length + kMeet] = BezierOVertex(
      v.x,
      v.y,
      north: v.north,
      south: v.south,
      west: OVertex(v.x - into.dx / _w * prev / 3, v.y - into.dy * prev / 3),
      east: OVertex(v.x + out.dx / _w * next / 3, v.y + out.dy * next / 3),
    );
  }
  return mesh.copyWith(vertices: vertices);
}

/// A thin cover along the short curve, so the cut between the left side and
/// the sheet is a soft one-pixel step instead of a jagged edge.
OMeshRect _seam(_Curve b, _Wedge wedge) {
  const ss = [0.0, 0.03, 0.08, 0.15, 0.24, 0.34, 0.45, 0.56, 0.66];
  const ds = [-0.0025, -0.0006, 0.0006, 0.0025];
  return surface(
    cols: ss.length,
    rows: ds.length,
    us: [for (final s in ss) s / ss.last],
    at: (row, u) {
      final s = u * ss.last;
      // Right of the heading is the sheet; left is the left side.
      return _p(b.at(s) + b.side(s) * ds[row]);
    },
    color: (row, _, u) {
      final s = u * ss.last;
      final p = b.at(s) + b.side(s) * ds[row];
      if (row < 2) return fade(_leftEdge(p.dy), row.toDouble());
      final c = wedge.toneAt(p.dx, p.dy);
      return fade(c.withValues(alpha: 1), row == 2 ? 1 : 0);
    },
    smoothColors: false,
    space: OMeshColorSpace.linear,
  );
}

/// The long curve: a pale hairline with its glow on the right only, fading
/// out at the end of the hook.
OMeshRect _edge(_Curve a, double sMeet, double glow) {
  const from = -0.06;
  const to = _tip + 0.08;
  const ss = [
    -0.06, 0.1, 0.26, 0.42, 0.56, 0.68, 0.78, 0.86, 0.91, 0.94, //
    0.96, 0.975, 0.985, _tip, 1.01, 1.035, to,
  ];
  const ds = [
    -0.0012, 0.0, 0.0016, 0.005, 0.01, 0.018, 0.03, 0.05, 0.085, //
    0.14, 0.22, 0.32, 0.48,
  ];
  const tints = [
    C(0xfffff2c0),
    C(0xfffff2c0),
    C(0xffffe4a0),
    C(0xffffc054),
    C(0xffffa020),
    C(0xffff8a0e),
    C(0xffff6e08),
    C(0xffff6206),
    C(0xffff5d07),
    C(0xffff5806),
    C(0xffff5806),
    C(0xffff5806),
    C(0xffff5806),
  ];
  const alphas = [
    0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.95, 0.88, 0.75, 0.6, 0.42, 0.22, //
    0.0,
  ];

  return surface(
    cols: ss.length,
    rows: ds.length,
    us: [for (final s in ss) (s - from) / (to - from)],
    at: (row, u) {
      final s = lerpD(from, to, u);
      // The hairline thins a little as it curls into the hook.
      final thin = row == 2 ? 1 - 0.4 * smooth((s - 0.86) / 0.1) : 1.0;
      final d = row < 3 ? ds[row] * thin : ds[row] * glow;
      return _p(a.at(s) + a.side(s) * d);
    },
    color: (row, _, u) {
      final s = lerpD(from, to, u);
      final d = ds[row].abs();
      // Wide rows reach a little past the tip, and fade over a longer way.
      final end = smooth(
        (_tip + math.min(0.2 * d, 0.015) - s) / (0.024 + 0.5 * d),
      );
      // Near the top the light has not spread as far.
      final top = 1 - 0.4 * (1 - smooth(s / 0.3)) * smooth(d / 0.12);
      var tint = tints[row];
      // The hairline is palest around the point where the curves meet.
      if (row < 2) {
        tint = mix(const C(0xffffe49c), tint, bell(s - sMeet, 0.2));
      } else if (row == 2) {
        tint = mix(const C(0xffffd274), tint, bell(s - sMeet, 0.2));
      }
      return fade(tint, alphas[row] * end * top);
    },
    smoothColors: false,
    space: OMeshColorSpace.linear,
  );
}

/// A small round glow where the long curve runs out.
OMeshRect _spark(_Curve a) {
  final c = _p(a.at(_tip) + a.dir(_tip) * 0.008);
  const r = 0.09;
  const rings = [0.0, 0.18, 0.4, 0.68, 1.0];
  const tints = [
    C(0xffffb444),
    C(0xffffa232),
    C(0xffff9224),
    C(0xffff861a),
    C(0xffff861a),
  ];
  const alphas = [0.45, 0.32, 0.15, 0.045, 0.0];
  return polar(
    segments: 8,
    rings: rings.length,
    squash: _w * 1.25,
    center: (_) => c,
    radius: (ring, _) => r / _w * rings[ring],
    color: (ring, _, __) => fade(tints[ring], alphas[ring]),
    smoothColors: false,
    space: OMeshColorSpace.linear,
  );
}
