import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// The vanishing point, where every trail ends.
const _vx = 0.8;
const _vy = 0.53;
const _v = Offset(_vx, _vy);

/// The lane of the bright core; Spread opens and closes the fan around it.
const _core = 10.5;

/// How hard the family from the bottom edge swoops, against one for the
/// rest: it leaves the edge nearly upright and hooks over into the point.
const _rise = 1.5;

/// Where the columns sit along a trail: the edge it enters from, the stretch
/// where it starts to heat up, and the point.
const _us = [0.0, 0.62, 1.0];

/// The colour of a line at each column: it heats up as it nears the point.
const _red = [C(0xfff01c2c), C(0xffff502e), C(0xffffd0b8)];
const _orange = [C(0xffff4a1c), C(0xffffa040), C(0xfffff2dc)];
const _amber = [C(0xffffb84c), C(0xfffff0c0), C(0xfffffcf4)];
const _white = [C(0xffffe8d8), C(0xffffffff), C(0xffffffff)];
const _cyan = [C(0xff28dcff), C(0xffa0f6ff), C(0xfff0fdff)];

/// One line of light: its hue, how brightly it burns and whether it only
/// fades in partway along.
typedef _Line = ({List<Color> hue, double lit, bool late});

/// The same line in another hue, for the halo around it.
_Line _tint(_Line line, List<Color> hue) =>
    (hue: hue, lit: line.lit, late: line.late);

/// Lines side by side, following one trail. The lane is the angle in
/// degrees, above level, of the straight way from the point back to where
/// the trail enters; the gap is the spacing of its lines where it enters;
/// the halo is how far a dim glow reaches beside them (zero for bare
/// hairlines).
typedef _Strand = ({
  double lane,
  double gap,
  double swoop,
  double halo,
  List<Color>? haloHue,
  List<_Line> lines,
});

/// Bundles of strands: the centre lane, half the span in degrees, how many
/// strands, the most lines one strand carries, how far apart its lines are,
/// how bright they burn, how hard they swoop and the hues they draw from.
const List<
    ({
      double c,
      double gap,
      List<List<Color>> hues,
      double lit,
      int most,
      int n,
      double swoop,
      double w
    })> _bundles = [
  // A few faint strays from the top left, so the top right stays black.
  (
    c: 47.0,
    w: 11.0,
    n: 4,
    most: 1,
    gap: 0.0028,
    lit: 0.5,
    swoop: 1.1,
    hues: [_orange, _red, _orange],
  ),
  (
    c: 30.0,
    w: 4.0,
    n: 3,
    most: 3,
    gap: 0.006,
    lit: 0.7,
    swoop: 1.0,
    hues: [_red, _orange],
  ),
  (
    c: 19.5,
    w: 3.0,
    n: 3,
    most: 3,
    gap: 0.007,
    lit: 0.9,
    swoop: 1.0,
    hues: [_red, _orange, _orange],
  ),
  // The bright core, just above the point.
  (
    c: _core,
    w: 3.0,
    n: 4,
    most: 6,
    gap: 0.0075,
    lit: 1.0,
    swoop: 1.0,
    hues: [_amber, _amber, _orange, _amber, _red],
  ),
  (
    c: 3.0,
    w: 1.8,
    n: 2,
    most: 4,
    gap: 0.007,
    lit: 0.85,
    swoop: 1.0,
    hues: [_orange, _amber, _red],
  ),
  // The family that rises from the bottom edge and hooks into the point.
  (
    c: -34.0,
    w: 6.0,
    n: 3,
    most: 3,
    gap: 0.006,
    lit: 0.7,
    swoop: _rise,
    hues: [_red],
  ),
  (
    c: -60.0,
    w: 7.0,
    n: 5,
    most: 3,
    gap: 0.0075,
    lit: 0.95,
    swoop: _rise,
    hues: [_red, _orange, _red],
  ),
  (
    c: -71.0,
    w: 3.0,
    n: 3,
    most: 2,
    gap: 0.005,
    lit: 0.6,
    swoop: _rise,
    hues: [_red],
  ),
  (
    c: -79.0,
    w: 2.5,
    n: 2,
    most: 2,
    gap: 0.0035,
    lit: 0.55,
    swoop: _rise * 1.1,
    hues: [_red, _orange],
  ),
  // One lone stray along the edge of the black.
  (
    c: 64.0,
    w: 0.0,
    n: 1,
    most: 1,
    gap: 0.0025,
    lit: 0.5,
    swoop: 1.2,
    hues: [_orange],
  ),
];

/// Single bright lines with a halo. White light glows warm, not grey.
const List<
    ({
      List<Color> halo,
      List<Color> hue,
      double lane,
      double lit,
      double swoop
    })> _leaders = [
  (lane: 12.2, hue: _white, halo: _orange, lit: 1.0, swoop: 1.0),
  (lane: 8.4, hue: _cyan, halo: _cyan, lit: 0.95, swoop: 1.0),
  (lane: -5.0, hue: _amber, halo: _orange, lit: 0.9, swoop: 1.0),
  (lane: -62.0, hue: _cyan, halo: _cyan, lit: 0.9, swoop: _rise),
];

List<_Strand> _makeStrands() {
  final strands = <_Strand>[];
  var i = 0;
  for (final b in _bundles) {
    for (var j = 0; j < b.n; j++, i++) {
      // Strands crowd towards the middle of a bundle.
      final r = (j + 0.5 + (hash(3, i) - 0.5) * 0.7) / b.n * 2 - 1;
      final lane = b.c + b.w * r.sign * math.pow(r.abs(), 1.3);
      final strength =
          b.lit * lerpD(0.55, 1, 1 - r.abs()) * lerpD(0.75, 1, hash(17, i));
      final count = 1 + (hash(5, i) * b.most).floor();
      strands.add(
        (
          lane: lane,
          gap: b.gap * lerpD(0.7, 1.4, hash(7, i)) * lerpD(0.7, 1.4, strength),
          // No two strands swoop quite alike, so they cross now and then.
          swoop: b.swoop * lerpD(0.85, 1.15, hash(29, i)),
          halo: 0,
          haloHue: null,
          lines: [
            for (var l = 0; l < count; l++)
              (
                hue: b.hues[(hash(11 + l, i) * b.hues.length).floor()],
                lit: strength *
                    (l == count ~/ 2 ? 1 : lerpD(0.5, 0.95, hash(40 + l, i))),
                late: hash(21 + l, i) < 0.2,
              ),
          ],
        ),
      );
    }
  }
  return strands..sort((a, b) => a.lane.compareTo(b.lane));
}

/// A row of a mesh: the trail it follows, how far to the side of it it sits
/// where the trail enters, and its colour at each column.
typedef _Row = ({
  double lane,
  double swoop,
  double offset,
  List<Color> colors,
});

/// A strand as rows: clear rows at its edges, its lines, and faint rows
/// between the lines. A strand with a halo has a dim row on either side too.
List<_Row> _rowsOf(_Strand s, int seed) {
  final n = s.lines.length;
  final at = [
    for (var l = 0; l < n; l++)
      (l - (n - 1) / 2 + (hash(seed, l) - 0.5) * 0.6) * s.gap,
  ];
  List<Color> paint(_Line line, double share) => [
        for (var c = 0; c < _us.length; c++)
          fade(line.hue[c], share * line.lit * (c == 0 && line.late ? 0 : 1)),
      ];
  final rows = <_Row>[];
  void add(double offset, List<Color> colors) => rows.add(
        (lane: s.lane, swoop: s.swoop, offset: offset, colors: colors),
      );

  final first = _tint(s.lines.first, s.haloHue ?? s.lines.first.hue);
  final last = _tint(s.lines.last, s.haloHue ?? s.lines.last.hue);
  if (s.halo > 0) {
    add(at.first - s.halo, paint(first, 0));
    add(at.first - s.halo * 0.3, paint(first, 0.25));
  } else {
    add(at.first - s.gap * 0.8, paint(first, 0));
  }
  for (var l = 0; l < n; l++) {
    if (l > 0) {
      // Between two lines, a dimmer red one, so a bundle reads as many.
      final lit = math.min(s.lines[l - 1].lit, s.lines[l].lit);
      add(
        (at[l - 1] + at[l]) / 2,
        paint(
          (hue: _red, lit: lit, late: s.lines[l].late),
          lerpD(0.25, 0.6, hash(seed + 7, l)),
        ),
      );
    }
    add(at[l], paint(s.lines[l], 1));
  }
  if (s.halo > 0) {
    add(at.last + s.halo * 0.3, paint(last, 0.25));
    add(at.last + s.halo, paint(last, 0));
  } else {
    add(at.last + s.gap * 0.8, paint(last, 0));
  }
  return rows;
}

/// The rows of every strand, dealt into meshes. The library caps a mesh at
/// forty rows, so there are enough meshes for about thirty each; each strand
/// goes to the emptiest one, so neighbouring strands land in different
/// meshes and every mesh stays in lane order. The leaders go last, in a mesh
/// of their own, so nothing covers them.
final List<List<_Row>> _meshes = () {
  final strands = _makeStrands();
  final rows = [
    for (var i = 0; i < strands.length; i++) _rowsOf(strands[i], 60 + i),
  ];
  final total = rows.fold(0, (sum, r) => sum + r.length);
  final meshes = [for (var m = 0; m < (total / 30).ceil(); m++) <_Row>[]];
  for (final r in rows) {
    var best = 0;
    for (var m = 1; m < meshes.length; m++) {
      if (meshes[m].length < meshes[best].length) best = m;
    }
    meshes[best].addAll(r);
  }
  meshes.add([
    for (final l in _leaders)
      ..._rowsOf(
        (
          lane: l.lane,
          gap: 0.004,
          swoop: l.swoop,
          halo: 0.022,
          haloHue: l.halo,
          lines: [(hue: l.hue, lit: l.lit, late: false)],
        ),
        0,
      ),
  ]);
  assert(meshes.every((m) => m.length <= 40), 'a mesh has over 40 rows');
  return meshes;
}();

/// Where the trail in [lane] enters: straight back from the point in that
/// direction, just outside the frame. In height units, so angles are true.
Offset _entry(double lane) {
  final a = lane * math.pi / 180;
  final back = Offset(math.cos(a), math.sin(a));
  final toSide = (_vx + 0.06) * _aspect / back.dx;
  final toEdge = back.dy.abs() < 1e-6
      ? double.infinity
      : (back.dy > 0 ? _vy + 0.06 : 1.06 - _vy) / back.dy.abs();
  return const Offset(_vx * _aspect, _vy) - back * math.min(toSide, toEdge);
}

/// The direction, in radians below level, in which the trail in [lane]
/// arrives at the point.
double _arrival(double lane, double bend) =>
    lane * math.pi / 180 * (1 - 0.8 * bend);

/// The trail in [lane]: a cubic from where it enters into the point. It
/// leaves the edge steeper than the straight way and arrives flatter, the
/// more so the larger [bend] times [swoop].
List<Offset> _curve(double lane, double bend, double swoop) {
  final p0 = _entry(lane);
  const p3 = Offset(_vx * _aspect, _vy);
  final length = (p3 - p0).distance;
  final a = lane * math.pi / 180;
  final leave = (a * (1 + 0.5 * bend * swoop)).clamp(-1.75, 1.75);
  final arrive = _arrival(lane, bend);
  return [
    p0,
    p0 + Offset(math.cos(leave), math.sin(leave)) * (length * 0.38),
    p3 - Offset(math.cos(arrive), math.sin(arrive)) * (length * 0.42),
    p3,
  ];
}

/// A point [offset] to the side of [curve] at [u], back in picture units.
/// The offset closes in on the point, as spacing does in perspective.
Offset _point(List<Offset> curve, double u, double offset) {
  final m = 1 - u;
  final p = curve[0] * (m * m * m) +
      curve[1] * (3 * m * m * u) +
      curve[2] * (3 * m * u * u) +
      curve[3] * (u * u * u);
  final t = (curve[1] - curve[0]) * (3 * m * m) +
      (curve[2] - curve[1]) * (6 * m * u) +
      (curve[3] - curve[2]) * (3 * u * u);
  final shrink = math.max(0, 1 - u * u);
  final side = Offset(-t.dy, t.dx) / t.distance * (offset * shrink);
  return Offset((p.dx + side.dx) / _aspect, p.dy + side.dy);
}

final GalleryEntry vanishEntry = stillLayers(
  'Convergence',
  'Strands of thin lines swoop in from the left and the bottom and meet in '
      'one point. A strand is lit rows with faint rows between them and '
      'clear rows at its edges; warm glows run under the busiest bundles, and '
      'every row whitens into a small glow at the point.',
  (k) {
    final bend = k[0];
    // Spread opens and closes the fan around the core; kept short of
    // upright, so every trail enters left of the point.
    double lane(double l) => (_core + (l - _core) * k[1]).clamp(-85.0, 85.0);

    OMeshRect strands(List<_Row> rows) {
      final curves = [
        for (final r in rows) _curve(lane(r.lane), bend, r.swoop),
      ];
      return surface(
        cols: _us.length,
        rows: rows.length,
        us: _us,
        at: (row, u) => _point(curves[row], u, rows[row].offset),
        color: (row, col, _) => rows[row].colors[col],
      );
    }

    // Warm glows under the bundles, with dark lanes between them, heating
    // up as they narrow into the point.
    const glows = [
      (lane: -71.0, glow: 0.0),
      (lane: -60.0, glow: 0.42),
      (lane: -47.0, glow: 0.0),
      (lane: -1.0, glow: 0.0),
      (lane: 3.0, glow: 0.5),
      (lane: 6.5, glow: 0.4),
      (lane: _core, glow: 1.0),
      (lane: 15.0, glow: 0.4),
      (lane: 19.5, glow: 0.7),
      (lane: 27.0, glow: 0.3),
      (lane: 35.0, glow: 0.0),
    ];
    const glowAt = [C(0xffa00c1c), C(0xffe8501e), C(0xffffeccc)];
    const glowAlpha = [0.7, 0.8, 1.0];
    final glow = surface(
      cols: _us.length,
      rows: glows.length,
      us: _us,
      at: (row, u) {
        final l = glows[row].lane;
        return _point(_curve(lane(l), bend, l < 0 ? _rise : 1), u, 0);
      },
      color: (row, col, _) =>
          fade(glowAt[col], glowAlpha[col] * glows[row].glow),
    );

    // The point itself, overexposed: a small glow that trails back along
    // the core, the way the core arrives, and barely reaches past the point.
    final arrive = _arrival(lane(_core), bend);
    final tip = polar(
      segments: 6,
      rings: 3,
      squash: _aspect * 0.4,
      tilt: math.atan(math.tan(arrive) * _aspect),
      center: (_) => _v,
      radius: (ring, a) {
        final back = (1 - math.cos(a)) / 2;
        return const [0.0, 0.008, 0.04][ring] * (1 + 3 * back * back);
      },
      color: (ring, _, __) => switch (ring) {
        0 => white,
        1 => fade(const C(0xffeef6ff), 0.75),
        _ => fade(const C(0xffcfe4ff), 0),
      },
    );

    return [glow, for (final m in _meshes) strands(m), tip];
  },
  knobs: const [
    Knob('Bend', 0.9, min: 0.35),
    Knob('Spread', 1, min: 0.7, max: 1.1),
  ],
  aspect: _aspect,
);
