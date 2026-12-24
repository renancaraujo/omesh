import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry neonFloorEntry = stillLayers(
  'Lightfall',
  'Each column hangs from the top, turns through one round bend where the '
      'wall meets the floor and runs out as a ray from a point just behind '
      'the core; the further out it hangs, the wider it turns. Hairlines '
      'come in bunches, and the columns between them carry a dim glow.',
  _build,
  knobs: const [
    Knob('Fan', 0.5),
    Knob('Bend', 0.5),
    Knob('Open', 0.6),
  ],
  aspect: 2 / 3,
);

/// A bunch of hairlines side by side over a dim glow, as it looks on the
/// wall and on the floor.
class _Bunch {
  const _Bunch(
    this.d,
    this.spread,
    this.lines,
    this.wall,
    this.floor,
    this.heat,
    this.glow,
    this.floorHeat,
    this.floorGlow,
  );

  /// How far out from the core it starts, and how wide it is, on the wall.
  final double d;
  final double spread;
  final int lines;

  final Color wall;
  final Color floor;

  /// How bright its lines and its glow are on the wall, and on the floor.
  final double heat;
  final double glow;
  final double floorHeat;
  final double floorGlow;

  double get middle => d + spread / 2;
}

const _heart = C(0xffffdca0);
const _ember = C(0xffffb030);
const _flame = C(0xffff5a14);
const _orange = C(0xffff7014);
const _scarlet = C(0xffff3210);
const _peach = C(0xffffa050);
const _pink = C(0xffff2050);
const _lilac = C(0xffa070ff);
const _rose = C(0xffff2a8a);
const _magenta = C(0xffff1a5a);
const _red = C(0xffff1428);
const _crimson = C(0xffc0103c);
const _wine = C(0xffa00a3c);

const _ice = C(0xffb0f0ff);
const _sky = C(0xff2a7aff);
const _cyan = C(0xff30d0ff);
const _azure = C(0xff1ea0ff);
const _blue = C(0xff2a5aff);
const _cobalt = C(0xff2a8cff);
const _periwinkle = C(0xff6a46ff);
const _purple = C(0xffc030ff);
const _violet = C(0xffa028ff);
const _indigo = C(0xff4632e6);
const _plum = C(0xff7828c8);
const _orchid = C(0xffb428c8);
const _deepWarm = C(0xffd0102a);
const _deepCool = C(0xff3020c0);

// The bunches of each side, from the core outwards: where each starts, how
// wide it is, how many lines, its colour on the wall and on the floor, and
// how bright its lines and its glow are on the wall and then on the floor.
// The first few are packed into the core, where the wall burns white: they
// are the ones the floor fans out right across the picture. The others hang
// across the curtain and run out to the sides of the floor.
const _warm = [
  // The core's own light, run out along the floor.
  _Bunch(0.003, 0.006, 2, _ember, _ember, 0, 0, 6, 1),
  _Bunch(0.013, 0.01, 3, _flame, _orange, 0.6, 0, 2, 1.2),
  _Bunch(0.028, 0.011, 3, _flame, _scarlet, 0.8, 0, 1.6, 1),
  _Bunch(0.045, 0.013, 3, _peach, _pink, 2.5, 0.8, 1.4, 0.9),
  _Bunch(0.066, 0.02, 3, _lilac, _rose, 1.8, 1.5, 1.2, 0.8),
  _Bunch(0.1, 0.045, 5, _magenta, _rose, 1.8, 1.4, 1, 0.7),
  _Bunch(0.155, 0.04, 4, _red, _pink, 1.2, 1, 0.8, 0.5),
  _Bunch(0.215, 0.04, 3, _crimson, _crimson, 0.7, 0.45, 0.5, 0.25),
  _Bunch(0.28, 0.008, 1, _wine, _wine, 0.6, 0, 0.3, 0),
  _Bunch(0.33, 0.008, 1, _wine, _wine, 0.45, 0, 0.25, 0),
];

const _cool = [
  _Bunch(0.014, 0.009, 4, _ice, _cobalt, 0, 0, 2.2, 1.2),
  _Bunch(0.03, 0.012, 3, _ice, _periwinkle, 0.8, 0, 1.5, 0.9),
  _Bunch(0.048, 0.022, 4, _cyan, _purple, 2.6, 1.6, 1.3, 0.8),
  _Bunch(0.078, 0.025, 4, _azure, _magenta, 2, 1.3, 1.2, 0.7),
  _Bunch(0.115, 0.035, 4, _blue, _violet, 1.5, 1, 0.8, 0.5),
  _Bunch(0.17, 0.035, 3, _indigo, _indigo, 0.9, 0.6, 0.5, 0.3),
  _Bunch(0.225, 0.04, 3, _plum, _plum, 0.6, 0.3, 0.35, 0.15),
  _Bunch(0.29, 0.008, 1, _orchid, _orchid, 0.45, 0, 0.25, 0),
  _Bunch(0.34, 0.008, 1, _orchid, _orchid, 0.35, 0, 0.2, 0),
];

/// Light of one hue and some strength.
typedef _Light = (Color hue, double heat);

/// Lights added up and exposed: the brighter, the whiter they burn.
Color _burn(Iterable<_Light> lights) {
  var r = 0.0;
  var g = 0.0;
  var b = 0.0;
  for (final (hue, heat) in lights) {
    r += hue.r * heat;
    g += hue.g * heat;
    b += hue.b * heat;
  }
  return Color.from(
    alpha: 1,
    red: 1 - math.exp(-r),
    green: 1 - math.exp(-g),
    blue: 1 - math.exp(-b),
  );
}

/// The burnt-out core and the bloom around it, on the wall [d] out from
/// it. [streak] dims it a little, column by column, so that even burnt out
/// it has streaks.
List<_Light> _core(double d, {required bool warm, double streak = 1}) => [
      (_heart, 18 * streak * bell(d, 0.014)),
      if (warm)
        (_ember, 2.6 * streak * bell(d, 0.038))
      else
        (_ice, 2 * streak * bell(d, 0.034)),
      if (warm) (_flame, 0.8 * bell(d, 0.08)) else (_sky, 0.6 * bell(d, 0.08)),
    ];

/// The dim glow of every bunch, on the wall or on the floor, under the
/// column that hangs [d] out from the core.
List<_Light> _glow(double d, {required bool warm, required bool floor}) => [
      for (final b in warm ? _warm : _cool)
        (
          floor ? b.floor : b.wall,
          (floor ? b.floorGlow : b.glow) * bell(d - b.middle, b.spread * 0.55),
        ),
    ];

/// Where the core stands on the floor, it lights it, most of all along the
/// run of its own light.
List<_Light> _foot(double x) => [
      (_heart, 3 * bell(x + 0.005, 0.006)),
      (_ember, 2.2 * bell(x + 0.007, 0.012)),
    ];

/// Lights scaled by [by].
Iterable<_Light> _scale(Iterable<_Light> lights, double by) =>
    lights.map((l) => (l.$1, l.$2 * by));

/// Lights grown dim [by] close to the viewer, and deeper in colour.
Iterable<_Light> _deep(
  Iterable<_Light> lights,
  double by, {
  required bool warm,
}) =>
    lights
        .map((l) => (mix(l.$1, warm ? _deepWarm : _deepCool, 0.45), l.$2 * by));

/// One column of the mesh.
class _Column {
  const _Column(
    this.q,
    this.colors, {
    this.off = 0,
    this.widest = double.infinity,
  });

  /// Where its bunch hangs, measured from the core; negative on the left.
  final double q;

  /// Its colour at the top, at the end of the wall, where the floor starts
  /// and where it leaves the picture.
  final List<Color> colors;

  /// How far from [q] it hangs. The floor widens that as it widens the gaps
  /// between the rays, but only up to [widest] times.
  final double off;
  final double widest;
}

/// The columns of one side, from the core outwards: the lines of every
/// bunch with a dip on either side of each, and a dark column in every gap
/// between bunches.
List<_Column> _side({required bool warm, required int seed}) {
  final sign = warm ? -1.0 : 1.0;
  final bunches = warm ? _warm : _cool;
  final columns = <_Column>[];

  _Column column(
    double q,
    double off, {
    _Bunch? bunch,
    double line = 0,
    double top = 1,
    double edge = 1,
    double widest = double.infinity,
  }) {
    final d = q.abs() + off;
    final streak = lerpD(0.6, 1, hash(seed + 7, columns.length));
    final core = _core(d, warm: warm, streak: streak);
    // The bunch glows show between the lines and fade out at the edges of
    // each bunch, wholly on the floor, so the floor is black between them.
    final wall = _scale(_glow(d, warm: warm, floor: false), edge);
    final floor = _scale(_glow(d, warm: warm, floor: true), edge * edge);
    final onWall = [if (bunch != null) (bunch.wall, line * bunch.heat)];
    final onFloor = [if (bunch != null) (bunch.floor, line * bunch.floorHeat)];
    // High up, only the core and the bunches near it still burn, so the
    // dark to either side of the curtain is open to the top.
    final fade = lerpD(1, 0.15, smooth((d - 0.1) / 0.25));
    return _Column(
      q,
      [
        _burn([...core, ..._scale(wall, fade), ..._scale(onWall, fade * top)]),
        _burn([...core, ...wall, ...onWall]),
        _burn([...floor, ..._foot(sign * d), ...onFloor]),
        // Close to the viewer the floor is dim.
        _burn([
          ..._deep(floor, 0.15, warm: warm),
          ..._deep(onFloor, 0.3, warm: warm),
        ]),
      ],
      off: sign * off,
      widest: widest,
    );
  }

  var last = 0.0;
  for (final (i, b) in bunches.indexed) {
    double roll(int slot) => hash(seed + i * 17, slot);
    if (b.d - last > 0.006) {
      columns.add(column(sign * (last + b.d) / 2, 0, edge: 0.3));
    }
    final q = sign * b.d;
    final widest = lerpD(3.5, 6, roll(0));
    const crisp = 0.0016;
    double edge(int slot) => roll(slot) < 0.5
        ? crisp
        : math.min(lerpD(0.003, 0.007, roll(slot + 1)), b.spread / 4);
    final lead = edge(1);
    final tail = edge(3);
    final n = b.lines;
    // Where the lines fall: never evenly.
    final weights = [
      for (var j = 0; j < n - 1; j++) 0.4 + 1.6 * math.pow(roll(10 + j), 2),
    ];
    final sum = weights.fold<double>(0, (a, w) => a + w);
    final span = b.spread - lead - tail;
    final centres = <double>[lead];
    for (final w in weights) {
      centres.add(centres.last + span * w / sum);
    }
    if (n == 1) centres[0] = roll(5) < 0.5 ? crisp : b.spread - crisp;
    columns.add(column(q, 0, edge: 0.3, widest: widest));
    for (var j = 0; j < n; j++) {
      // A few lines burn white; most are dim.
      final r = roll(20 + j);
      final line = 0.2 + 0.8 * r * r + (roll(30 + j) > 0.84 ? 3 : 0);
      columns.add(
        column(
          q,
          centres[j],
          bunch: b,
          line: line,
          top: lerpD(0.3, 1, roll(40 + j)),
          widest: widest,
        ),
      );
      if (j == n - 1) break;
      final gap = centres[j + 1] - centres[j];
      final pick = roll(50 + j);
      final dip = gap < 4 * crisp
          ? centres[j] + gap / 2
          : pick < 0.4
              ? centres[j] + crisp
              : pick < 0.8
                  ? centres[j + 1] - crisp
                  : centres[j] + gap / 2;
      columns.add(column(q, dip, widest: widest));
    }
    columns.add(column(q, b.spread, edge: 0.3, widest: widest));
    last = b.d + b.spread;
  }
  columns.add(column(sign * (last + 0.05), 0, edge: 0));
  return columns;
}

final List<_Column> _columns = [
  ..._side(warm: true, seed: 1000).reversed,
  _Column(0, [
    _burn(_core(0, warm: true)),
    _burn(_core(0, warm: true)),
    _burn(_foot(0)),
    black,
  ]),
  ..._side(warm: false, seed: 2000),
];

/// One vertex of a column, with the handles to the vertices above and
/// below it.
typedef _Knot = ({Offset at, Offset? north, Offset? south});

/// A mesh of [knots] side by side, one row for each of their knots. Down a
/// column the handles are the column's own; across, they point straight at
/// the neighbour.
OMeshRect _sheet(
  List<List<_Knot>> knots,
  List<_Column> columns, {
  Color? bg,
}) {
  const rows = 4;
  OVertex v(Offset o) => OVertex(o.dx, o.dy);
  OVertex? across(int col, int row, int to) {
    if (to < 0 || to >= knots.length) return null;
    final a = knots[col][row].at;
    final b = knots[to][row].at;
    return v(a + (b - a) / 3);
  }

  return OMeshRect(
    width: knots.length,
    height: rows,
    backgroundColor: bg,
    vertices: [
      for (var row = 0; row < rows; row++)
        for (var col = 0; col < knots.length; col++)
          () {
            final k = knots[col][row];
            return BezierOVertex(
              k.at.dx,
              k.at.dy,
              north: k.north == null ? null : v(k.north!),
              east: across(col, row, col + 1),
              south: k.south == null ? null : v(k.south!),
              west: across(col, row, col - 1),
            );
          }(),
    ],
    colors: [
      for (var row = 0; row < rows; row++)
        for (final c in columns) c.colors[row],
    ],
  );
}

List<OMeshRect> _build(List<double> k) {
  const cx = 0.5;
  const fold = 0.44;
  // The floor rays meet a little to the right of the core, so the middle of
  // the floor runs down and to the left.
  const lean = -0.01;
  const y0 = -0.05;
  final m = lerpD(9, 32, k[0]);
  final r0 = lerpD(0.04, 0.08, k[1]);
  final open = k[2] * 1.2;

  List<_Knot> place(_Column c) {
    final a = c.q.abs();
    // The warm side turns through wider bends than the cool one.
    final r = r0 * (1 + (c.q < 0 ? 5 : 2) * a);
    final top = fold - r;
    final x = cx + c.q + c.off;
    // Up the wall the curtain opens: x = cx + (q + off)(1 + lift s³), with
    // s from 0 where the bend starts to 1 at the top, which one cubic draws
    // exactly.
    final lift = open * smooth((a - 0.04) / 0.25);
    final third = (top - y0) / 3;

    // The wall meets the floor at a corner, and the column cuts it with one
    // round turn whose arms are as long down the wall as along the floor.
    final corner = Offset(cx + c.q, fold);
    final ray = Offset(c.q + lean, 1 / m) / Offset(c.q + lean, 1 / m).distance;
    // The ray ends where it has left the picture, by the bottom or by a
    // side.
    final toBottom = (1.1 - fold) / ray.dy;
    final toSide = ray.dx == 0
        ? toBottom
        : ((ray.dx > 0 ? 1.12 : -0.12) - corner.dx) / ray.dx;
    final reach = math.max(math.min(toBottom, toSide), r + 0.04);
    final floor = corner + ray * r;
    final end = corner + ray * reach;
    // Between two rays the gap grows with the depth below the point they
    // leave; the column's own offset grows with it, up to its widest.
    final wide = (end.dy - fold + 1 / m) / (floor.dy - fold + 1 / m);
    final grow = wide / math.pow(1 + math.pow(wide / c.widest, 3), 1 / 3);
    final f = floor.translate(c.off, 0);
    final e = end.translate(c.off * grow, 0);
    final along = e - f;
    return [
      (
        at: Offset(cx + (c.q + c.off) * (1 + lift), y0),
        north: null,
        south: Offset(x, y0 + third),
      ),
      (
        at: Offset(x, top),
        north: Offset(x, top - third),
        south: Offset(x, fold - r / 3),
      ),
      (
        at: f,
        north: f - along / along.distance * (2 * r / 3),
        south: f + along / 3,
      ),
      (at: e, north: e - along / 3, south: null),
    ];
  }

  // A mesh may be 40 columns wide, so the curtain is several that share
  // their edge columns.
  final knots = [for (final c in _columns) place(c)];
  const step = kMaxOMeshRectDimension - 1;
  return [
    for (var from = 0; from < knots.length - 1; from += step)
      () {
        final to = math.min(from + step, knots.length - 1) + 1;
        return _sheet(
          knots.sublist(from, to),
          _columns.sublist(from, to),
          bg: from == 0 ? black : null,
        );
      }(),
  ];
}
