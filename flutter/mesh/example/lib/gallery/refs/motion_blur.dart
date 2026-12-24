import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

final GalleryEntry motionBlurEntry = stillLayers(
  'Passing',
  'Rows bowed along one gentle curve, in four layers: a haze, the streaks, '
      'a faint glow and broken hairlines. Each streak has columns of its own '
      'where its light starts, peaks and is gone, so every fade spans one long '
      'patch; the middle ones are lit several times over and run through a '
      'film curve, so they burn to white.',
  _build,
  aspect: _aspect,
  knobs: const [Knob('Glare', 0.8), Knob('Smear', 0.6)],
);

/// A streak: [p] across the picture (negative towards the top right), lit in
/// [color] around [mid] along it over a stretch [half] long, turning to [to]
/// towards its far end; [mid] and [half] are in [_window]s. On a see-through
/// layer the alpha of [color] is how strong the streak is. A null [color] is
/// a gap between streaks.
class _Streak {
  const _Streak(this.p, this.color, this.mid, this.half, [this.to]);
  const _Streak.gap(this.p)
      : color = null,
        mid = 0,
        half = 0,
        to = null;

  final double p;
  final Color? color;
  final double mid;
  final double half;
  final Color? to;
}

/// A hairline, placed like a [_Streak] but running [half] either way of
/// [mid]. It is lit to [levels] of the alpha of [color] at three points
/// along it and is clear at both ends, so it swells, fades and breaks.
class _Line {
  const _Line(this.p, this.color, this.mid, this.half, this.levels);

  final double p;
  final Color color;
  final double mid;
  final double half;
  final List<double> levels;
}

// The haze under everything: broad rows, each one soft smear.
const _haze = [
  _Streak.gap(-0.9),
  _Streak(-0.5, C(0xff0c1222), 0.4, 0.8),
  _Streak(-0.4, C(0xff182036), 0.3, 1),
  _Streak(-0.31, C(0xff161c30), 0.2, 0.9, C(0xff262e48)),
  _Streak(-0.22, C(0xff262c46), -0.2, 1.2),
  _Streak(-0.13, C(0xff3c4068), 0.2, 1.3),
  _Streak(-0.04, C(0xff8a86c4), 0.35, 1.6),
  _Streak(0.04, C(0xff4a3c60), -0.6, 1.2, C(0xff5e4a7e)),
  _Streak(0.105, C(0xff6a2820), -0.8, 1.1, C(0xff3a2448)),
  _Streak(0.17, C(0xff1e2c5e), -0.5, 1.2, C(0xff2c3652)),
  _Streak(0.25, C(0xff121c40), 0.2, 1.2, C(0xff2a3246)),
  _Streak(0.34, C(0xff0c1430), 0.5, 1, C(0xff1e2638)),
  _Streak(0.46, C(0xff060a16), 0, 0.8),
  _Streak.gap(0.9),
];

// The streaks, in two meshes that meet on a gap: a mesh takes at most 40
// rows.
const _upper = [
  _Streak.gap(-0.58),
  _Streak(-0.5, C(0x6026304a), -0.2, 0.7),
  _Streak(-0.44, C(0x70303a56), 0.3, 0.6),
  _Streak.gap(-0.4),
  _Streak(-0.35, C(0x9046526e), -0.1, 0.9, C(0x903e4a66)),
  _Streak(-0.3, C(0x702e3854), 0.6, 0.6),
  _Streak.gap(-0.268),
  _Streak(-0.245, C(0xb04a5476), -0.5, 0.7),
  _Streak(-0.215, C(0xb05a6688), 0.2, 0.8, C(0xb0687498)),
  _Streak.gap(-0.19),
  _Streak(-0.172, C(0xb05a6490), -0.8, 0.8),
  _Streak(-0.148, C(0xd07a80b4), 0.3, 0.7),
  _Streak.gap(-0.125),
  _Streak(-0.105, C(0xe08a86c4), 0.15, 1.1),
  _Streak(-0.088, C(0xe09a94d6), 0.45, 0.9),
  _Streak.gap(-0.079),
  _Streak(-0.072, C(0xffa8a2e6), 0.2, 1.15),
  _Streak(-0.058, C(0xffb4aef0), 0.5, 0.95),
  _Streak(-0.046, C(0xffaca4ec), 0.2, 1.2),
  _Streak(-0.036, C(0xffbcb4f4), -0.1, 1.35),
  _Streak(-0.022, C(0xffc4bcf6), 0.2, 1.2),
  _Streak(-0.008, C(0xffb0a6ea), 0.5, 1),
  _Streak.gap(-0.003),
  _Streak(0.004, C(0xffa89ce4), 0.25, 1.05),
  _Streak(0.016, C(0xf0a090d8), 0.55, 0.85),
  _Streak.gap(0.026),
];

const _lower = [
  _Streak.gap(0.026),
  _Streak(0.036, C(0xd0b8a0dc), 0.5, 0.8, C(0xffff70a0)),
  _Streak(0.05, C(0xb07a5a8a), 0, 0.9, C(0xb0a07ab0)),
  _Streak(0.064, C(0xc08e3a40), -0.5, 0.8, C(0xa06a4a7a)),
  _Streak(0.078, C(0xe0b0403a), -0.75, 0.8, C(0xb08a3a44)),
  _Streak(0.092, C(0xf0c04a3e), -0.85, 0.75, C(0xa07a3440)),
  _Streak(0.106, C(0xe0a03a32), -0.6, 0.85, C(0xa05a3046)),
  _Streak(0.12, C(0xd0802e2e), -0.9, 0.8, C(0xa03a3460)),
  _Streak(0.134, C(0xa05a2a3a), -0.5, 0.9, C(0xa02c3c7a)),
  _Streak.gap(0.148),
  _Streak(0.162, C(0xe05078c0), -0.7, 0.6),
  _Streak(0.178, C(0xa02a4486), -0.1, 0.7, C(0xa03e5480)),
  _Streak.gap(0.194),
  _Streak(0.215, C(0x902a3e74), 0.7, 0.6, C(0x9056627c)),
  _Streak(0.245, C(0x801c2e66), -0.5, 0.6),
  _Streak(0.275, C(0x804a5670), 0.8, 0.7, C(0x805e687e)),
  _Streak.gap(0.3),
  _Streak(0.33, C(0x603e4860), 0.4, 0.9),
  _Streak(0.37, C(0x502a3448), 0, 0.7),
  _Streak.gap(0.42),
];

// The hairlines: few, and each one broken along its length.
const _lines = [
  _Line(-0.37, C(0x30b0b8e0), 0.3, 0.6, [0, 1, 0.2]),
  _Line(-0.27, C(0x40a8b0d8), -0.4, 0.7, [1, 0, 0.6]),
  _Line(-0.19, C(0x4cd8d4fa), 0.1, 0.9, [0.3, 1, 0]),
  _Line(-0.125, C(0x66ffffff), 0.5, 0.7, [1, 0.2, 0.8]),
  _Line(-0.062, C(0x4c2a2860), 0.2, 0.9, [0.5, 1, 0.6]),
  _Line(-0.02, C(0x59ffffff), 0.7, 0.18, [0.7, 1, 0.5]),
  _Line(0.023, C(0x66ff9cc4), 0.8, 0.5, [0.5, 1, 0.4]),
  _Line(0.088, C(0x40e8908a), -0.6, 0.8, [1, 0, 0.6]),
  _Line(0.16, C(0x408aa0e8), -0.4, 0.8, [0.7, 1, 0]),
  _Line(0.24, C(0x389aa4c8), 0.6, 0.6, [0, 1, 0.3]),
  _Line(0.31, C(0x388090b8), 0.3, 0.14, [0.8, 1, 0.5]),
];

// How thick a hairline is to either side, and how far apart two lines must
// be to share a mesh.
const _hair = 0.0026;
const _clearance = 0.03;

// The row the white patch is centred on.
const _core = -0.025;

// The glow that spills off the white patch: how strong it is at each row,
// across the picture.
const _glowColor = C(0xffe8e2ff);
const _glow = [
  (-0.25, 0.0),
  (-0.15, 0.09),
  (-0.09, 0.22),
  (-0.025, 0.3),
  (0.03, 0.16),
  (0.13, 0.0),
];

// The dark of the haze where nothing is lit, from the top right to the
// bottom left.
const _gaps = [
  C(0xff020409),
  C(0xff060a14),
  C(0xff0c1222),
  C(0xff10162c),
  C(0xff121830),
  C(0xff0e1530),
  C(0xff0a1024),
  C(0xff050812),
  C(0xff020409),
];

// How far the rows run either way from the middle of the picture.
const _reach = 0.75;

double _lin(double c) => math.pow(c, 2.2).toDouble();

// Film turns light into colour along 1 - e^-x. These two go from a colour
// channel back to the light that would have made it and forth again, so a
// streak can be lit several times over and burn to white with a soft
// shoulder instead of clipping flat. The 0.97 keeps the log finite.
double _toLight(double c) => -math.log(1 - math.min(_lin(c), 0.97));
double _toColor(double v) => math.pow(1 - math.exp(-v), 1 / 2.2).toDouble();

Color _develop(List<double> v, [double alpha = 1]) => Color.from(
      alpha: alpha,
      red: _toColor(v[0]),
      green: _toColor(v[1]),
      blue: _toColor(v[2]),
    );

List<double> _light(Color c) => [_toLight(c.r), _toLight(c.g), _toLight(c.b)];

// About how far a row runs inside the picture either side of its middle,
// which sits roughly at half its [_Streak.p] along: positions and lengths
// along the streaks are given in this, so -1 is about the left edge and 1
// the right.
const _window = 0.36;

/// Along the row at [p]: where a streak starts to show, where it is at full
/// strength from and to, and where it is gone. Each fade takes about a third
/// of the picture or more.
List<double> _span(double p, double mid, double half, double blur) {
  final centre = p / 2 + mid * _window;
  final len = half * blur * _window;
  // Rows side by side fade over similar lengths, so the end of a smear
  // stays soft instead of combing out into teeth.
  final tail = 0.12 + 0.12 * blur + 0.4 * len;
  final fadeIn = tail * (0.75 + 0.5 * noise(p * 14, 1));
  final fadeOut = tail * (0.75 + 0.5 * noise(p * 14, 2));
  const lo = -_reach + 0.02;
  const hi = _reach - 0.02;
  final a = math.max(lo, centre - len / 2 - fadeIn);
  final b = math.max(a + 0.04, centre - len / 2);
  final e = math.min(hi, centre + len / 2 + fadeOut);
  final c = math.max(b + 0.02, math.min(e - 0.04, centre + len / 2));
  return [a, b, c, e];
}

/// How much light falls on a streak at [p] across and [s] along: a little
/// less towards the edges of the picture, and far more in the middle rows a
/// little right of centre, which burn to white at full strength and show
/// their own colour only where they fade. [glare] spreads that white patch
/// over more rows and further along them.
double _lightAt(double p, double s, double glare) {
  final w = (s - p / 2) / _window;
  // The glare spreads far to the right and little to the left.
  final hot = bell(p - _core, 0.035 + 0.03 * glare) *
      bell(w - 0.4, w < 0.4 ? 0.4 + 0.15 * glare : 0.5 + 0.5 * glare);
  return (0.45 + 0.55 * bell(p, 0.3)) *
      (0.6 + 0.4 * bell(w, 1)) *
      (1 + (5 + 6 * glare) * hot);
}

typedef _Row = (double p, List<double> s, List<Color> colors);

/// The rows of a layer of [streaks]. An [opaque] layer is dark where nothing
/// is lit and runs the whole way along; a see-through one is clear there and
/// stops where its streaks do.
///
/// Every lit row gets columns at the very places its light starts, peaks,
/// dips, peaks again and ends. A change of colour then spans exactly one
/// patch, and every vertex is a top, a bottom or flat, so the smoothstep
/// between vertices never leaves a step along a streak.
List<_Row> _rows(
  List<_Streak> streaks,
  double blur,
  double glare,
  int seed, {
  required bool opaque,
}) {
  final own = [
    for (final st in streaks)
      if (st.color == null) null else _span(st.p, st.mid, st.half, blur),
  ];
  // A gap sits between the columns of the rows on either side.
  List<double> between(int i) {
    List<double>? find(int step) {
      for (var j = i + step; j >= 0 && j < own.length; j += step) {
        if (own[j] case final s?) return s;
      }
      return null;
    }

    final above = find(-1);
    final below = find(1);
    if (above == null) return below!;
    if (below == null) return above;
    return [for (var c = 0; c < 4; c++) (above[c] + below[c]) / 2];
  }

  final spans = [
    for (final (i, s) in own.indexed) s ?? between(i),
  ];

  Color dark(double p) => ramp(_gaps, (p + 0.6) / 1.2);

  // The colours of a lit row where it peaks, dips and peaks again.
  List<Color>? litOf(int i) {
    final st = streaks[i];
    final color = st.color;
    if (color == null) return null;
    final [_, b, c, _] = spans[i];
    final to = st.to ?? color;
    // A long streak is brighter where the light is and dips between its two
    // peaks; a short one is even all along.
    final spread = smooth((c - b - 0.06) / 0.2);
    final even = _lightAt(st.p, (b + c) / 2, glare);
    final lb = lerpD(even, _lightAt(st.p, b, glare), spread);
    final lc = lerpD(even, _lightAt(st.p, c, glare), spread);
    final wb = 1 - 0.3 * hash(seed + i, 3) * spread;
    final wc = 1 - 0.3 * hash(seed + i, 4) * spread;
    final flick = 1 -
        (0.2 + 0.3 * hash(seed + i, 5)) * spread * (st.to == null ? 1 : 1.5);
    final vb = [for (final v in _light(color)) v * lb];
    final vc = [for (final v in _light(to)) v * lc];
    if (opaque) {
      final g = _light(dark(st.p));
      final pb = [for (var n = 0; n < 3; n++) lerpD(g[n], vb[n], wb)];
      final pc = [for (var n = 0; n < 3; n++) lerpD(g[n], vc[n], wc)];
      final pm = [
        for (var n = 0; n < 3; n++)
          math.max(g[n], math.min(pb[n], pc[n]) * flick),
      ];
      return [_develop(pb), _develop(pm), _develop(pc)];
    }
    final pm = [for (var n = 0; n < 3; n++) math.min(vb[n], vc[n]) * flick];
    return [
      _develop(vb, color.a * wb),
      _develop(pm, math.min(color.a * wb, to.a * wc) * flick),
      _develop(vc, to.a * wc),
    ];
  }

  final lit = [for (var i = 0; i < streaks.length; i++) litOf(i)];

  _Row rowAt(int i) {
    final p = streaks[i].p;
    final [a, b, c, e] = spans[i];
    final l = lit[i];
    if (opaque) {
      final d = dark(p);
      return (
        p,
        [-_reach, a, b, (b + c) / 2, c, e, _reach],
        l == null ? List.filled(7, d) : [d, d, ...l, d, d],
      );
    }
    final cols = [a, b, (b + c) / 2, c, e];
    if (l != null) return (p, cols, [fade(l[0], 0), ...l, fade(l[2], 0)]);
    // A clear gap takes its colour from the streaks beside it.
    final near = [
      for (final j in [i - 1, i + 1])
        if (j >= 0 && j < lit.length && lit[j] != null) lit[j]![1],
    ];
    final hue = switch (near) {
      [] => _gaps.first,
      [final one] => one,
      [final x, final y, ...] => mix(x, y, 0.5),
    };
    return (p, cols, List.filled(5, fade(hue, 0)));
  }

  return [for (var i = 0; i < streaks.length; i++) rowAt(i)];
}

/// The rows of the glow, which follows the white patch of the streaks and
/// spreads wider and stronger with [glare].
List<_Row> _glowRows(double blur, double glare) {
  final len = blur * _window;
  final wide = 0.75 + 0.5 * glare;
  final strong = 0.5 + glare;
  _Row row(double at, double alpha) {
    final p = _core + (at - _core) * wide;
    return (
      p,
      [
        for (final s in [-1.3, -0.5, 0.35, 0.9, 1.6]) p / 2 + s * len,
      ],
      [
        for (final f in [0.0, 0.3, 1.0, 0.8, 0.0])
          fade(_glowColor, alpha * f * strong),
      ],
    );
  }

  return [for (final (at, alpha) in _glow) row(at, alpha)];
}

/// The rows of the hairlines. Each line is three rows on the same columns,
/// clear, lit and clear, so none of its patches is sheared. A line goes in
/// the first mesh whose last line is at least [_clearance] away and that
/// has room for it: a mesh takes at most 40 rows.
List<List<_Row>> _hairlines(double blur) {
  final meshes = <List<_Row>>[];
  final ends = <double>[];
  for (final (i, l) in _lines.indexed) {
    final centre = l.p / 2 + l.mid * _window;
    final len = l.half * blur * _window;
    final a = math.max(-_reach, centre - len);
    final e = math.min(_reach, centre + len);
    // The three lit points sit unevenly between the ends.
    final cols = [
      a,
      for (var n = 0; n < 3; n++)
        lerpD(a, e, (n + 0.6 + 0.8 * hash(i, n + 7)) / 4),
      e,
    ];
    final clear = fade(l.color, 0);
    final lit = [clear, for (final v in l.levels) fade(l.color, v), clear];
    final rows = [
      (l.p - _hair, cols, List.filled(5, clear)),
      (l.p, cols, lit),
      (l.p + _hair, cols, List.filled(5, clear)),
    ];
    var m = 0;
    while (m < meshes.length &&
        (ends[m] + _clearance > l.p - _hair || meshes[m].length + 3 > 40)) {
      m++;
    }
    if (m == meshes.length) {
      meshes.add([]);
      ends.add(0);
    }
    meshes[m].addAll(rows);
    ends[m] = l.p + _hair;
  }
  return meshes;
}

/// A mesh of rows that each place their columns where they like: [place]
/// turns a row's `p` and a column's `s` into a point, and every handle is
/// set, along the row from the curve and between rows straight at the
/// neighbor.
OMeshRect _mesh(
  List<_Row> rows,
  Offset Function(double p, double s) place, {
  Color? bg,
  bool smoothColors = true,
}) {
  final points = [
    for (final (p, ss, _) in rows) [for (final s in ss) place(p, s)],
  ];
  final vertices = <OVertex>[];
  final colors = <Color?>[];
  for (var i = 0; i < rows.length; i++) {
    final (p, ss, cs) = rows[i];
    for (var j = 0; j < ss.length; j++) {
      final here = points[i][j];
      final tangent =
          (place(p, ss[j] + 0.0005) - place(p, ss[j] - 0.0005)) / 0.001;
      OVertex along(double ds) => OVertex.offset(here + tangent * (ds / 3));
      OVertex toward(Offset to) => OVertex.offset(here + (to - here) / 3);
      vertices.add(
        BezierOVertex(
          here.dx,
          here.dy,
          north: i > 0 ? toward(points[i - 1][j]) : null,
          south: i < rows.length - 1 ? toward(points[i + 1][j]) : null,
          east: j < ss.length - 1 ? along(ss[j + 1] - ss[j]) : null,
          west: j > 0 ? along(ss[j - 1] - ss[j]) : null,
        ),
      );
      colors.add(cs[j]);
    }
  }
  return OMeshRect(
    width: rows.first.$2.length,
    height: rows.length,
    backgroundColor: bg,
    smoothColors: smoothColors,
    vertices: vertices,
    colors: colors,
  );
}

List<OMeshRect> _build(List<double> k) {
  // The rows fall at 37 degrees through the middle of the picture.
  const t0 = 37 * math.pi / 180;
  final glare = k[0];
  final blur = 0.9 + k[1] * 0.5;
  const bend = 0.12;

  // The rows are arcs: their direction turns by [bend] for every unit along,
  // so they bow, steeper at the top left and flatter at the bottom right.
  // The row at [p] sits that far off the middle one, a little less towards
  // the bottom right, so they fan in slightly.
  Offset place(double p, double s) {
    final t = t0 - bend * s;
    final q = p * (1 - s * 0.3);
    final x =
        _aspect / 2 + (math.sin(t0) - math.sin(t)) / bend - math.sin(t) * q;
    final y = 0.5 + (math.cos(t) - math.cos(t0)) / bend + math.cos(t) * q;
    return Offset(x / _aspect, y);
  }

  return [
    _mesh(_rows(_haze, blur, glare, 0, opaque: true), place, bg: _gaps.first),
    _mesh(_rows(_upper, blur, glare, 20, opaque: false), place),
    _mesh(_rows(_lower, blur, glare, 60, opaque: false), place),
    // The glow blends straight from row to row, so it falls off without
    // flat steps.
    _mesh(_glowRows(blur, glare), place, smoothColors: false),
    for (final rows in _hairlines(blur)) _mesh(rows, place),
  ];
}
