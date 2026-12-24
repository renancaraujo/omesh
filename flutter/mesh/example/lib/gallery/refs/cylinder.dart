import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry cylinderEntry = stillLayers(
  'Lumen',
  'Nested U-shaped rows, three to each hairline (dark, bright, dark): each '
      'runs straight down, then turns along a flattened half ellipse, so the '
      'lines curl into the glowing arc at the base. A wider U of the same '
      'shape is the floor edge, with a streaked reflection below.',
  (k) {
    final squash = 0.04 + k[0] * 0.1;
    return [_floor(squash), _column(squash, k[1])];
  },
  aspect: 3 / 4,
  knobs: const [Knob('Tilt', 0.4), Knob('Reach', 0.75)],
);

const _sky = C(0xff020309);
const _deep = C(0xff04050e);
const _platform = C(0xff030409);
const _rim = C(0xff5a6288);
const _hot = C(0xfff6f8ff);
const _gold = C(0xffffc98a);
const _pool = C(0xff34508c);
const _haloBlue = C(0xff9ab4f0);

/// The left wall; the right one mirrors it about the middle.
const _wall = 0.085;

/// The bottom of the base arc, in the middle.
const _base = 0.77;
const _floorA = 0.6;
const _floorB = 0.805;

/// (4/3) tan(pi/16): the handle of an eighth of an ellipse.
const _kappa = 0.2652;

/// How long a line coming down from the top takes to fade out.
const _endLen = 0.14;

/// A hairline of light.
class _Line {
  const _Line(
    this.x,
    this.color,
    this.peak, {
    this.tip,
    this.end,
    this.heat = 0,
  });

  final double x;
  final Color color;

  /// How bright it gets, 0 to 1.
  final double peak;

  /// Rises from the base and fades out at this height at full Reach.
  final double? tip;

  /// Comes down from the top and fades out at this height.
  final double? end;

  /// How close to white its core burns, and how wide it blooms.
  final double heat;
}

const _blue = C(0xff8a98ff);
const _ice = C(0xffb8dcff);
const _violet = C(0xff9a8af4);
const _dimGold = C(0xffc89050);

const _leftLines = [
  _Line(0.085, _dimGold, 0.9),
  _Line(0.104, _gold, 1, heat: 0.6),
  _Line(0.157, _blue, 0.9),
  _Line(0.1615, C(0xffa4b4ff), 0.6, tip: 0.08),
  _Line(0.205, _ice, 1, heat: 1),
  _Line(0.247, C(0xff6d7ae8), 0.55, end: 0.55),
  _Line(0.29, _violet, 0.9, tip: 0.34),
  _Line(0.348, C(0xff7d9cff), 0.6),
  _Line(0.352, C(0xffc0d8ff), 0.85, heat: 0.3),
  _Line(0.357, C(0xff7d9cff), 0.55, tip: 0.2),
  _Line(0.405, C(0xff94c8ff), 0.9, tip: 0.14),
];

const _rightLines = [
  _Line(0.915, _dimGold, 0.9),
  _Line(0.896, _gold, 1, heat: 0.6),
  _Line(0.872, C(0xfff0e8ff), 1, heat: 1),
  _Line(0.84, C(0xffa898ff), 0.6, tip: 0.26),
  _Line(0.80, C(0xff8c8cf8), 0.9, end: 0.5),
  _Line(0.805, C(0xff8c8cf8), 0.55, end: 0.42),
  _Line(0.70, C(0xff6d7ae8), 0.6, tip: 0.4),
  _Line(0.62, C(0xffc8f2ff), 1, heat: 1),
  _Line(0.6125, C(0xff7fa8ff), 0.6, tip: 0.24),
  _Line(0.575, C(0xff8a9cff), 0.9, tip: 0.18),
  _Line(0.54, C(0xff9a88f0), 0.55, tip: 0.36),
];

/// Wide soft lanes of light inside the glass.
const List<({double amount, Color color, double width, double x})> _lanes = [
  (x: 0.16, width: 0.028, amount: 0.75, color: C(0xff545890)),
  (x: 0.285, width: 0.02, amount: 0.45, color: C(0xff4c4c88)),
  (x: 0.40, width: 0.03, amount: 0.6, color: C(0xff34486e)),
  (x: 0.5, width: 0.02, amount: 0.3, color: C(0xff2c3c64)),
  (x: 0.60, width: 0.022, amount: 0.8, color: C(0xff46688e)),
  (x: 0.70, width: 0.02, amount: 0.5, color: C(0xff4a4a78)),
  (x: 0.84, width: 0.028, amount: 0.9, color: C(0xff9488cc)),
  (x: 0.864, width: 0.013, amount: 0.85, color: C(0xffece2fa)),
];

Color _haze(double x, double y) {
  final low = ((y - 0.5) / 0.27).clamp(0.0, 1.0);
  final rise = 0.55 + 0.45 * smooth((y + 0.05) / 0.8) + 0.5 * low;
  var c = _deep;
  for (final lane in _lanes) {
    c = mix(c, lane.color, bell(x - lane.x, lane.width) * lane.amount * rise);
  }
  return mix(c, _pool, low * 0.15);
}

/// The glow that hugs the base arc: blue-white, and brighter under the
/// hottest lines.
Color _band(double x, double y) {
  var bloom = 0.0;
  for (final line in [..._leftLines, ..._rightLines]) {
    bloom += bell(x - line.x, 0.015) * line.heat * 0.35;
  }
  return mix(_haze(x, y), _haloBlue, 0.4 + bloom);
}

/// The height at [x] of the lower half of an ellipse around the middle of
/// the picture, [a] wide to each side, with its bottom at [bottom].
double _ellipse(double x, double a, double bottom, double squash) {
  final d = ((x - 0.5) / a).abs().clamp(0.0, 1.0);
  return bottom - a * squash * (1 - math.sqrt(1 - d * d));
}

/// Where a rising line starts to show, and how long it takes to light up.
/// At no Reach the lines are short stubs above the base, and every fade
/// is over by 0.68, above the lowest corner a row can have.
(double, double) _rise(double tip, double reach) {
  final t = lerpD(0.56, tip, reach);
  return (t, math.min(0.15, 0.68 - t));
}

double _lit(_Line line, double y, double reach) {
  final along = 0.7 + 0.3 * smooth((y - 0.1) / 0.6);
  var fade = 1.0;
  final tip = line.tip;
  final end = line.end;
  if (tip != null) {
    final (t, len) = _rise(tip, reach);
    fade = ((y - t) / len).clamp(0.0, 1.0);
  } else if (end != null) {
    fade = ((end - y) / _endLen).clamp(0.0, 1.0);
  }
  return line.peak * along * fade;
}

/// The two heights where a line's light changes, which the columns of its
/// rows follow, so each line fades out exactly where it should.
List<double> _keys(_Line? line, double x, double reach) {
  final tip = line?.tip;
  final end = line?.end;
  if (tip != null) {
    final (t, len) = _rise(tip, reach);
    return [t, t + len];
  }
  if (end != null) return [end - _endLen, end];
  // Lines that run the full height only brighten gently downwards; their
  // columns are staggered so no two rows bend at the same height.
  final j = (hash(3, (x * 1000).round()) - 0.5) * 0.08;
  return [0.28 + j, 0.56 - j];
}

typedef _Rib = ({
  double x,
  double peak,
  List<double> keys,
  Color Function(double y) paint,
});

/// The ribs of one side, from the wall in: three for each line (dark,
/// bright, dark), and two more around the hottest ones for their bloom.
List<_Rib> _ribs(List<_Line> lines, double reach) {
  final ribs = <_Rib>[];
  for (final line in lines) {
    final keys = _keys(line, line.x, reach);
    double lit(double y) => _lit(line, y, reach);

    _Rib glow(double dx, double strength) {
      final x = line.x + dx;
      return (
        x: x,
        peak: line.peak * strength,
        keys: keys,
        paint: (y) => mix(
              mix(_haze(x, y), black, 0.25),
              line.color,
              lit(y) * strength,
            ),
      );
    }

    Color core(double y) {
      final l = lit(y);
      final burn = line.heat * l * (0.35 + 0.65 * smooth((y - 0.2) / 0.5));
      return mix(mix(_haze(line.x, y), line.color, l), white, burn);
    }

    // A hot line is a little wider, and its dark ribs catch its light.
    final w = 0.0025 + 0.0012 * line.heat;
    final flank = 0.18 + 0.4 * line.heat;
    ribs.addAll([
      glow(-w, flank),
      (x: line.x, peak: line.peak, keys: keys, paint: core),
      glow(w, flank),
      if (line.heat > 0.6) ...[glow(-0.013, 0.15), glow(0.013, 0.15)],
    ]);
  }
  ribs.sort((a, b) => (b.x - 0.5).abs().compareTo((a.x - 0.5).abs()));

  // Ribs of neighbouring lines that nearly touch become one, so no patch is
  // thinner than a pixel.
  final merged = <_Rib>[];
  for (final rib in ribs) {
    if (merged.isNotEmpty && (rib.x - merged.last.x).abs() < 0.0015) {
      final last = merged.removeLast();
      merged.add(
        (
          x: (last.x + rib.x) / 2,
          peak: math.max(last.peak, rib.peak),
          keys: last.peak > rib.peak ? last.keys : rib.keys,
          paint: (y) => mix(last.paint(y), rib.paint(y), 0.5),
        ),
      );
    } else {
      merged.add(rib);
    }
  }
  return merged;
}

/// Adds plain haze ribs in the widest gaps until there are [n], since the
/// two sides of a U have to have as many ribs as each other.
List<_Rib> _fill(List<_Rib> ribs, int n, double reach) {
  final out = [...ribs];
  while (out.length < n) {
    var widest = 0;
    var gap = 0.0;
    for (var i = 0; i < out.length; i++) {
      final next = i + 1 < out.length ? out[i + 1].x : 0.5;
      final g = (next - out[i].x).abs();
      if (g > gap) {
        gap = g;
        widest = i;
      }
    }
    final next = widest + 1 < out.length ? out[widest + 1].x : 0.5;
    final x = (out[widest].x + next) / 2;
    out.insert(widest + 1, _hazeRib(x, reach));
  }
  return out;
}

_Rib _hazeRib(double x, double reach) => (
      x: x,
      peak: 0,
      keys: _keys(null, x, reach),
      paint: (y) => _haze(x, y),
    );

typedef _Row = ({
  double xl,
  double xr,
  double bottom,
  _Rib left,
  _Rib right,

  /// The color of a vertex at (x, y): own is its rib's color there (at the
  /// corner, for vertices on the curl), s how far round the curl it is
  /// (null on the sides, 0 at the corners, 1 in the middle), and depth how
  /// far in from the wall.
  Color Function(double x, double y, Color own, double? s, double depth) shade,
});

_Rib _plain(Color color) => (
      x: 0,
      peak: 0,
      keys: const [0.25, 0.5],
      paint: (_) => color,
    );

OMeshRect _column(double squash, double reach) {
  final l = _ribs(_leftLines, reach);
  final r = _ribs(_rightLines, reach);
  final n = math.max(l.length, r.length);
  final left = _fill(l, n, reach);
  final right = _fill(r, n, reach);

  // The wall lines gather at the corners and turn into the white-hot arc;
  // every other line fades into the glow that hugs the arc, by how far
  // above it it is. Only colors that neighbouring rows share reach the
  // curl, where the rows run too close together to tell apart.
  Color strand(double x, double y, Color own, double? s, double depth) {
    final above = _ellipse(x, 0.5 - _wall, _base, squash) - y;
    final near = 1 - smooth(above / 0.045);
    final glowed = mix(own, _band(x, y), near);
    final wall = switch (s) {
      null => own,
      0 => mix(own, _gold, 0.6),
      _ => mix(_gold, _hot, s),
    };
    return mix(wall, glowed, smooth((depth - 0.012) / 0.03));
  }

  // The rows bunch up at the bottom so the arc stays one thin line: those
  // near the wall into the bright arc, the rest just above it, each a hair
  // above the one outside it so that no curl folds over its neighbour.
  final strands = <_Row>[
    for (var i = 0; i < n; i++)
      () {
        final d = (left[i].x - _wall + 1 - _wall - right[i].x) / 2;
        return (
          xl: left[i].x,
          xr: right[i].x,
          bottom: _base -
              0.005 * smooth(d / 0.06) -
              0.006 * smooth(d / 0.4) -
              0.0001 * i,
          left: left[i],
          right: right[i],
          shade: strand,
        );
      }(),
  ];

  final none = _plain(fade(_sky, 0));
  final rows = <_Row>[
    // The floor edge, outside in: fading out, lit, and the platform. Each
    // fades out towards the sides of the picture: to 0.3 at the eighths,
    // to nothing at the corners, which lie outside it.
    for (final (dx, c) in [
      (0.003, fade(_rim, 0)),
      (0.0, _rim),
      (-0.003, _platform),
    ])
      (
        xl: 0.5 - _floorA - dx,
        xr: 0.5 + _floorA + dx,
        bottom: _floorB + dx,
        left: none,
        right: none,
        shade: (_, __, own, s, ___) =>
            s == null || s == 0 ? own : fade(c, s == 1 ? 1 : 0.3),
      ),
    // The platform just outside the base arc, lit by it.
    (
      xl: _wall - 0.0035,
      xr: 1 - _wall + 0.0035,
      bottom: _base + 0.0035,
      left: _plain(_sky),
      right: _plain(_sky),
      shade: (_, __, own, s, ___) => s == null || s == 0
          ? own
          : mix(_platform, _haloBlue, s == 1 ? 0.4 : 0.15),
    ),
    ...strands,
    // The middle has no width; it closes the innermost U, from just above
    // that U's corners so the patches between them fan out without folding.
    (
      xl: 0.5,
      xr: 0.5,
      bottom: strands.last.bottom -
          math.max(0.5 - left.last.x, right.last.x - 0.5) * squash -
          0.002,
      left: _hazeRib(0.5, reach),
      right: _hazeRib(0.5, reach),
      shade: strand,
    ),
  ];
  return _mesh(rows, squash);
}

/// The side columns of a row: the top of the picture, the two [keys], and
/// a foot just above the corner, where the line still has all its light.
List<double> _heights(List<double> keys, double foot) {
  final k2 = math.min(math.max(keys[1], -0.02), foot - 0.015);
  final k1 = math.min(math.max(keys[0], -0.035), k2 - 0.015);
  return [-0.05, k1, k2, foot];
}

/// Builds the U-shaped rows, outside in, with every handle set. Each U is
/// two quarter ellipses around the middle of the picture, so the inner ones
/// always nest inside the outer ones.
OMeshRect _mesh(List<_Row> rows, double squash) {
  const sides = 4;
  const cols = sides * 2 + 5;
  final points = <List<Offset>>[];
  final along = <List<(Offset?, Offset?)>>[];
  final colors = <Color>[];

  for (final row in rows) {
    final al = 0.5 - row.xl;
    final ar = row.xr - 0.5;
    final bl = al * squash;
    final br = ar * squash;
    final hl = _heights(row.left.keys, row.bottom - bl - 0.007);
    final hr = _heights(row.right.keys, row.bottom - br - 0.007);
    Offset onLeft(double phi) => Offset(
          0.5 - al * math.cos(phi),
          row.bottom - bl + bl * math.sin(phi),
        );
    Offset onRight(double phi) => Offset(
          0.5 + ar * math.cos(phi),
          row.bottom - br + br * math.sin(phi),
        );
    // Handles along the row, left to right.
    Offset towardL(double phi) =>
        Offset(al * math.sin(phi), bl * math.cos(phi)) * _kappa;
    Offset towardR(double phi) =>
        Offset(ar * math.sin(phi), -br * math.cos(phi)) * _kappa;

    const q = math.pi / 4;
    const h = math.pi / 2;
    final p = [
      for (final y in hl) Offset(row.xl, y),
      onLeft(0),
      onLeft(q),
      onLeft(h),
      onRight(q),
      onRight(0),
      for (final y in hr.reversed) Offset(row.xr, y),
    ];
    Offset third(int c, int to) => p[c] + (p[to] - p[c]) / 3;
    // The handles to either side of each vertex; none past the ends.
    final handles = <(Offset?, Offset?)>[
      for (var c = 0; c < sides; c++)
        (c > 0 ? third(c, c - 1) : null, third(c, c + 1)),
      (third(sides, sides - 1), p[sides] + towardL(0)),
      (p[sides + 1] - towardL(q), p[sides + 1] + towardL(q)),
      (p[sides + 2] - towardL(h), p[sides + 2] + towardR(h)),
      (p[sides + 3] - towardR(q), p[sides + 3] + towardR(q)),
      (p[sides + 4] - towardR(0), third(sides + 4, sides + 5)),
      for (var c = sides + 5; c < cols; c++)
        (third(c, c - 1), c < cols - 1 ? third(c, c + 1) : null),
    ];
    points.add(p);
    along.add(handles);

    final dl = row.xl - _wall;
    final dr = 1 - _wall - row.xr;
    final ownL = row.left.paint(p[sides].dy);
    final ownR = row.right.paint(p[sides + 4].dy);
    final eighth = math.sin(q);
    Color at(int c, Color own, double? s, double depth) =>
        row.shade(p[c].dx, p[c].dy, own, s, depth);
    colors.addAll([
      for (var c = 0; c < sides; c++) at(c, row.left.paint(hl[c]), null, dl),
      at(sides, ownL, 0, dl),
      at(sides + 1, ownL, eighth, dl),
      at(sides + 2, mix(ownL, ownR, 0.5), 1, (dl + dr) / 2),
      at(sides + 3, ownR, eighth, dr),
      at(sides + 4, ownR, 0, dr),
      for (var c = sides + 5; c < cols; c++)
        at(c, row.right.paint(hr[cols - 1 - c]), null, dr),
    ]);
  }

  OVertex? v(Offset? o) => o == null ? null : OVertex(o.dx, o.dy);
  return OMeshRect(
    width: cols,
    height: rows.length,
    colors: colors,
    smoothColors: false,
    vertices: [
      for (var i = 0; i < rows.length; i++)
        for (var c = 0; c < cols; c++)
          BezierOVertex(
            points[i][c].dx,
            points[i][c].dy,
            north: i > 0
                ? v(points[i][c] + (points[i - 1][c] - points[i][c]) / 3)
                : null,
            south: i < rows.length - 1
                ? v(points[i][c] + (points[i + 1][c] - points[i][c]) / 3)
                : null,
            west: v(along[i][c].$1),
            east: v(along[i][c].$2),
          ),
    ],
  );
}

/// The brightest lines, mirrored faintly in the floor.
const List<({double amount, Color color, double x})> _streaks = [
  (x: 0.104, color: _gold, amount: 0.25),
  (x: 0.205, color: _ice, amount: 0.35),
  (x: 0.62, color: C(0xffc8f2ff), amount: 0.35),
  (x: 0.872, color: C(0xffd8ccff), amount: 0.3),
  (x: 0.896, color: _gold, amount: 0.25),
];

Color _reflect(double x) {
  final under = smooth((x - 0.02) / 0.2) * smooth((0.98 - x) / 0.2);
  final tint = x < 0.5
      ? mix(const C(0xff7a6050), const C(0xff34468e), smooth((x - 0.1) / 0.2))
      : mix(
          const C(0xff34468e),
          const C(0xff8a74d0),
          smooth((x - 0.6) / 0.25),
        );
  var c = mix(_sky, tint, under * 0.65);
  for (final s in _streaks) {
    c = mix(c, s.color, bell(x - s.x, 0.002) * s.amount);
  }
  return c;
}

/// The reflection, from just under the floor edge: brightest a little
/// below it, gone a tenth of the picture further down.
OMeshRect _floor(double squash) {
  double edge(double x) => _ellipse(x, _floorA, _floorB, squash);
  return bands(
    [
      Edge((x) => edge(x) + 0.005, (_) => _sky),
      Edge((x) => edge(x) + 0.03, _reflect),
      Edge((x) => edge(x) + 0.13, (_) => _sky),
    ],
    xs: [
      -0.05,
      0.05,
      for (final s in _streaks) ...[s.x - 0.01, s.x, s.x + 0.01],
      0.3,
      0.42,
      0.5,
      0.75,
      0.95,
      1.05,
    ]..sort(),
    bg: _sky,
    smoothColors: false,
  );
}
