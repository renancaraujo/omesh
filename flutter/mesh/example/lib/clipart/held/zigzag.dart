import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// The teeth a row follows: how deep, as a share of the full depth, and how
/// far along the bands they are moved.
class _Teeth {
  const _Teeth(this.amp, this.phase);
  final double amp;
  final double phase;
}

/// One row of the weave: where it sits across the bands, and its colour.
class _Row {
  const _Row(this.d, this.color, this.teeth);
  final double d;
  final Color color;
  final _Teeth teeth;
}

/// The picture is laid out in band space: `s` runs along the bands, `d`
/// across them, both in units of the picture height. The cuts run at an
/// angle to the bands; `q` measures across them and `t` along them.
class _Weave {
  _Weave(double depth, {required double beta, required double delta})
      : _cosB = math.cos(beta),
        _sinB = math.sin(beta),
        _cosD = math.cos(delta),
        _sinD = math.sin(delta),
        // The climb stays shallower than the cuts, so that every row
        // crosses every line parallel to them exactly once.
        height = math.min(depth, math.tan(delta) * 0.85 * _climb);

  final double _cosB;
  final double _sinB;
  final double _cosD;
  final double _sinD;
  final double height;

  static const period = 0.2;
  static const _fall = 0.06;
  static const double _climb = period - _fall;
  static const _first = -3;
  static const _last = 2;
  static const _far = 0.66;

  double get slope => height / _climb;

  /// One tooth, from the start of its climb: a straight climb, then a
  /// rounded fall that leaves and arrives at the climb's slope, so a row of
  /// teeth has no corners.
  (double, double) _tooth(double x) {
    final f = x - (x / period).floorToDouble() * period;
    final h = height / 2;
    if (f < _climb) return (-h + slope * f, slope);
    final t = (f - _climb) / _fall;
    final m = slope * _fall;
    final t2 = t * t;
    final t3 = t2 * t;
    final h00 = 2 * t3 - 3 * t2 + 1;
    final h10 = t3 - 2 * t2 + t;
    final h01 = -2 * t3 + 3 * t2;
    final h11 = t3 - t2;
    final y = h00 * h + h10 * m - h01 * h + h11 * m;
    final dy = (6 * t2 - 6 * t) * h +
        (3 * t2 - 4 * t + 1) * m -
        (6 * t - 6 * t2) * h +
        (3 * t2 - 2 * t) * m;
    return (y, dy / _fall);
  }

  /// The middle of the climb of tooth [i], where a row of teeth crosses its
  /// own centre line.
  double _mid(double phase, int i) => phase + i * period + _climb / 2;

  /// How far a row is pushed across the bands at [s], and how fast that
  /// changes. Past the last teeth the row carries on as a straight line.
  (double, double) offset(double s, _Teeth teeth) {
    final lo = _mid(teeth.phase, _first);
    final hi = _mid(teeth.phase, _last);
    final (y, dy) = s < lo
        ? (slope * (s - lo), slope)
        : s > hi
            ? (slope * (s - hi), slope)
            : _tooth(s - teeth.phase);
    return (teeth.amp * y, teeth.amp * dy);
  }

  /// The corners of the teeth, between the far ends of the row. Every row
  /// has as many, whatever its phase.
  List<double> joints(_Teeth teeth) {
    final p = teeth.phase;
    return [
      -_far,
      _mid(p, _first),
      for (var i = _first; i < _last; i++) ...[
        p + i * period + _climb,
        p + (i + 1) * period,
      ],
      _mid(p, _last),
      _far,
    ];
  }

  double q(double s, double d) => -s * _sinD + d * _cosD;

  /// Where [row] crosses the line `q = qc`.
  double cross(_Row row, double qc) {
    var lo = -2.0;
    var hi = 2.0;
    for (var i = 0; i < 40; i++) {
      final mid = (lo + hi) / 2;
      final d = row.d + offset(mid, row.teeth).$1;
      if (q(mid, d) > qc) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return (lo + hi) / 2;
  }

  Offset _dir(double ds, double dd) =>
      Offset((ds * _cosB - dd * _sinB) / _aspect, ds * _sinB + dd * _cosB);

  Offset _xy(double s, double d) => const Offset(0.5, 0.5) + _dir(s, d);

  /// The direction of the cuts.
  Offset get along => _dir(_cosD, _sinD);

  /// A point given across and along the cuts.
  Offset at(double q, double t) =>
      _xy(-q * _sinD + t * _cosD, q * _cosD + t * _sinD);

  /// How far along the line `q` it meets the straight band line `d`.
  double meet(double q, double d) => (d - q * _cosD) / _sinD;

  /// The rows through the points [nodes] (one list of `s` per row, in
  /// order), coloured by [color]. [slide] moves each point along the cuts
  /// by an amount that depends on which side of the middle it is.
  OMeshRect weave(
    List<_Row> rows,
    List<List<double>> nodes,
    Color Function(int r, int c) color, {
    double Function(double q)? slide,
    Color? bg,
  }) {
    final width = nodes.first.length;
    final points = <List<Offset>>[];
    final tangents = <List<Offset>>[];
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r];
      assert(nodes[r].length == width, 'every row has as many points');
      final p = <Offset>[];
      final v = <Offset>[];
      for (final s in nodes[r]) {
        final (o, dO) = offset(s, row.teeth);
        final shift = slide?.call(q(s, row.d + o)) ?? 0;
        p.add(_xy(s, row.d + o) + along * shift);
        v.add(_dir(1, dO));
      }
      points.add(p);
      tangents.add(v);
    }

    OVertex vx(Offset p) => OVertex(p.dx, p.dy);
    final vertices = <OVertex>[];
    final colors = <Color?>[];
    for (var r = 0; r < rows.length; r++) {
      final s = nodes[r];
      for (var c = 0; c < width; c++) {
        final p = points[r][c];
        final v = tangents[r][c];
        final next = c < width - 1 ? s[c + 1] - s[c] : 0.0;
        final prev = c > 0 ? s[c] - s[c - 1] : 0.0;
        assert(next >= 0 && prev >= 0, 'points run along the row');
        // Along the row the handles follow the teeth exactly; between rows
        // they point straight at the neighbour.
        vertices.add(
          BezierOVertex(
            p.dx,
            p.dy,
            north: r > 0 ? vx(p + (points[r - 1][c] - p) / 3) : null,
            east: vx(p + v * (next / 3)),
            south:
                r < rows.length - 1 ? vx(p + (points[r + 1][c] - p) / 3) : null,
            west: vx(p - v * (prev / 3)),
          ),
        );
        colors.add(color(r, c));
      }
    }
    return OMeshRect(
      width: width,
      height: rows.length,
      backgroundColor: bg,
      colorSpace: OMeshColorSpace.linear,
      vertices: vertices,
      colors: colors,
    );
  }

  /// Straight rows parallel to the cuts, at [qs] across them, with points
  /// at [ts] along them.
  OMeshRect streak(
    List<double> qs,
    List<double> ts,
    Color Function(int r, int c) color,
  ) {
    final span = ts.last - ts.first;
    return surface(
      space: OMeshColorSpace.linear,
      cols: ts.length,
      rows: qs.length,
      us: [for (final t in ts) (t - ts.first) / span],
      at: (r, u) => at(qs[r], ts.first + u * span),
      color: (r, c, _) => color(r, c),
    );
  }
}

final GalleryEntry zigzagEntry = stillLayers(
  'Ikat',
  'Slanted rows bent into soft sawteeth that lean the same way as two '
      'straight cuts. Outside the cuts the rows slide out of step, one way '
      'above and the other below, and the step hides under the strip, whose '
      'upper edge is a lit hairline.',
  aspect: _aspect,
  (k) {
    const deep = C(0xff02262d);
    const bright = C(0xff0a8c87);
    const peach = C(0xfff5a456);
    const hot = C(0xfff54400);
    const blaze = C(0xffff8a2c);
    const flare = C(0xffffc283);
    const pale = C(0xffffead2);

    // Each border between two colours has teeth of its own. Their depth
    // changes on the crest of a colour, between two rows of it; and every
    // row sits a little further along the bands than the one above it,
    // which softens the steps between teeth.
    const glow = 0.5;
    const ikat = 1.0;
    const core = 0.55;
    const rows = [
      _Row(-0.41, black, _Teeth(glow, -0.085)),
      _Row(-0.335, deep, _Teeth(glow, -0.065)),
      _Row(-0.25, bright, _Teeth(glow, -0.045)),
      _Row(-0.22, bright, _Teeth(ikat, -0.04)),
      _Row(-0.155, peach, _Teeth(ikat, -0.015)),
      _Row(-0.12, peach, _Teeth(core, -0.005)),
      _Row(-0.06, hot, _Teeth(core, 0.015)),
      _Row(0.06, hot, _Teeth(core, 0.035)),
      _Row(0.12, peach, _Teeth(core, 0.055)),
      _Row(0.155, peach, _Teeth(ikat, 0.065)),
      _Row(0.22, bright, _Teeth(ikat, 0.09)),
      _Row(0.25, bright, _Teeth(glow, 0.095)),
      _Row(0.335, deep, _Teeth(glow, 0.115)),
      _Row(0.41, black, _Teeth(glow, 0.135)),
    ];

    final weave = _Weave(
      0.015 + k[0] * 0.065,
      beta: 12 * math.pi / 180,
      delta: 38 * math.pi / 180,
    );
    final half = 0.13 + k[1] * 0.07;
    final shift = 0.03 + k[2] * 0.21;
    const hair = 0.0035;

    // Each side of the strip slides the other way. The rows make the jump
    // under the strip, out of sight.
    final back = weave.weave(
      rows,
      [for (final row in rows) weave.joints(row.teeth)],
      (r, _) => mix(rows[r].color, black, 0.12),
      slide: (q) => q < 0 ? shift : -shift,
      bg: black,
    );

    // The strip reaches past the picture at both ends.
    const ends = [
      _Row(-0.62, black, _Teeth(glow, -0.085)),
      ...rows,
      _Row(0.62, black, _Teeth(glow, 0.135)),
    ];
    // Its lower edge is a bare cut; the upper one catches the light where
    // the band under it has colour.
    final nodes = [
      for (final row in ends)
        () {
          final a = weave.cross(row, half);
          final b = weave.cross(row, -half + 0.003);
          final inner = weave.joints(row.teeth);
          return [
            a,
            for (final s in inner.sublist(1, inner.length - 1)) s.clamp(a, b),
            b,
            weave.cross(row, -half),
            weave.cross(row, -half - hair),
          ];
        }(),
    ];
    final width = nodes.first.length;
    Color lit(Color c) =>
        c == black ? black : mix(c, pale, c == deep ? 0.55 : 0.9);
    final strip = weave.weave(
      ends,
      nodes,
      (r, c) {
        final band = ends[r].color;
        if (c < width - 2) return band;
        return c == width - 2 ? lit(band) : fade(lit(band), 0);
      },
    );

    // Light spills from the lit cut onto both sides of it, where the band
    // under it has colour, and most where it crosses the core.
    final bloom = weave.streak(
      [-half - 0.05, -half - 0.01, -half, -half + 0.025, -half + 0.09],
      [
        for (final d in [-0.36, -0.2, 0.0, 0.2, 0.36]) weave.meet(-half, d),
      ],
      (r, c) => fade(
        pale,
        const [0.0, 0.3, 0.7, 0.25, 0.0][r] *
            const [0.0, 0.5, 1.0, 0.6, 0.0][c],
      ),
    );

    // Inside the strip the core is overexposed along its length, with
    // fainter trails of light beside it, all centred on the core.
    final qs = -half * 0.3;
    final tc = weave.meet(qs, 0);
    const trails = [
      // Across, opacity, colour, shift along, length.
      (-0.10, 0.0, blaze, 0.0, 1.0),
      (-0.085, 0.3, blaze, -0.03, 0.1),
      (-0.065, 0.0, blaze, 0.0, 1.0),
      (-0.035, 0.45, blaze, 0.02, 0.13),
      (-0.015, 0.55, blaze, 0.0, 0.15),
      (0.0, 0.65, flare, 0.0, 0.14),
      (0.035, 0.0, blaze, 0.0, 1.0),
      (0.05, 0.3, blaze, 0.04, 0.09),
      (0.065, 0.0, blaze, 0.0, 1.0),
    ];
    const along = [-0.5, -0.25, -0.1, 0.0, 0.1, 0.25, 0.5];
    final spine = weave.streak(
      [for (final x in trails) qs + x.$1],
      [for (final t in along) tc + t],
      (r, c) {
        final (dq, alpha, color, dt, length) = trails[r];
        final mid = weave.meet(qs + dq, 0) + dt;
        return fade(color, alpha * bell(tc + along[c] - mid, length));
      },
    );

    return [back, strip, bloom, spine];
  },
  knobs: const [
    Knob('Teeth', 0.7),
    Knob('Width', 0.45),
    Knob('Shift', 0.5),
  ],
);
