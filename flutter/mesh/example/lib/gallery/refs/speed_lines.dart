import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// One row of a fan of straight lines: where it crosses the middle of the
/// picture, its color at either end, and where those ends are.
class _Row {
  const _Row(
    this.at,
    this.left,
    this.right, [
    this.from = -0.05,
    this.to = 1.05,
  ]);

  final double at;
  final Color left;
  final Color right;
  final double from;
  final double to;
}

/// Where the line to [vanish] that crosses the middle of the picture at
/// the height [at] is by the time it gets to [x].
Offset _on(Offset vanish, double at, double x) {
  final k = (vanish.dx - x) / (vanish.dx - 0.5);
  return Offset(x, vanish.dy + (at - vanish.dy) * k);
}

/// Rows that all point at [vanish], so they close up towards it.
OMeshRect _fan(List<_Row> rows, Offset vanish) => surface(
      cols: 2,
      rows: rows.length,
      round: false,
      at: (row, u) => _on(
        vanish,
        rows[row].at,
        lerpD(rows[row].from, rows[row].to, u),
      ),
      color: (row, col, _) => col == 0 ? rows[row].left : rows[row].right,
    );

/// The same fan with four columns, for what changes along the way.
OMeshRect _sheet(
  List<double> ats,
  List<List<Color>> colors,
  Offset vanish, {
  Color? bg,
}) {
  const xs = [-0.05, 0.3, 0.7, 1.05];
  return surface(
    cols: xs.length,
    rows: ats.length,
    us: [for (final x in xs) (x + 0.05) / 1.1],
    round: false,
    bg: bg,
    at: (row, u) => _on(vanish, ats[row], lerpD(-0.05, 1.05, u)),
    color: (row, col, _) => colors[row][col],
  );
}

/// Cuts a long fan into meshes of at most forty rows. Neighbors share the
/// row they are cut at, and the cut is made at the darkest row in reach.
List<OMeshRect> _fans(List<_Row> rows, Offset vanish) {
  double light(int i) =>
      rows[i].left.a * rows[i].left.computeLuminance() +
      rows[i].right.a * rows[i].right.computeLuminance();

  final meshes = <OMeshRect>[];
  var start = 0;
  while (start < rows.length - 1) {
    var end = math.min(start + 39, rows.length - 1);
    if (end < rows.length - 1) {
      for (var i = end - 1; i > end - 12; i--) {
        if (light(i) < light(end)) end = i;
      }
    }
    meshes.add(_fan(rows.sublist(start, end + 1), vanish));
    start = end;
  }
  return meshes;
}

const List<Color> _blues = [
  black,
  C(0xff02142c),
  C(0xff043a70),
  C(0xff0670c6),
  C(0xff1a98f0),
  C(0xff54c2ff),
  C(0xffe8f9ff),
];

Color _blue(double level) => ramp(_blues, level);

_Row _lit(double at, double left, double right) =>
    _Row(at, _blue(left), _blue(right));

/// The blue that hangs in the air at a height: a little under the upper
/// beams, a lot in the belt near the floor, and patches from a noise that
/// tie neighboring streaks into ribbons.
double _haze(double at, double amount) {
  final patch = noise(at * 60, 9);
  return 0.015 +
      0.13 * bell(at - 0.31, 0.04) +
      0.08 * bell(at - 0.39, 0.022) +
      0.05 * bell(at - 0.58, 0.03) +
      0.5 * bell(at - 0.737, 0.028) +
      0.22 * patch * patch * smooth((at - 0.2) / 0.1) * amount;
}

/// Hairlines between two heights: dark, lit, dark, lit, a hash apart.
List<_Row> _traffic(
  double from,
  double to,
  int seed,
  double amount, {
  double loose = 0.011,
}) {
  final steps = <double>[];
  var span = 0.0;
  for (var i = 0; span < to - from; i++) {
    final h = hash(seed, i);
    steps.add(0.0027 + loose * h * h * h * h);
    span += steps.last;
  }
  if (steps.length.isEven) steps.removeLast();
  steps.removeLast();
  final total = steps.fold<double>(0, (a, b) => a + b);
  final stretch = (to - from) / total;

  final rows = <_Row>[];
  var at = from;
  for (var i = 0; i <= steps.length; i++) {
    double h(int n) => hash(seed + 50, i * 8 + n);
    final haze = _haze(at, 0.4 + 0.6 * amount);
    if (i.isEven) {
      final level = haze * (0.3 + 0.7 * h(0));
      rows.add(_lit(at, level * 0.8, level));
    } else {
      final rise = smooth((at - 0.17) / 0.13);
      final gate = smooth((amount * 1.25 - h(1)) / 0.25);
      final level = (0.16 + 0.7 * math.pow(h(2), 2.6)) * rise * gate;
      // About a third of them are lit at one end only.
      final dies = h(5) < 0.16 ? 3 : (h(5) < 0.32 ? 4 : 0);
      double end(int n) =>
          haze + (1 - haze) * level * (n == dies ? 0.06 : 0.45 + 0.55 * h(n));
      // The upper ones come in dim and brighten on their way.
      final dim = 0.55 + 0.45 * smooth((at - 0.22) / 0.25);
      rows.add(_lit(at, end(3) * dim, end(4)));
    }
    if (i < steps.length) at += steps[i] * stretch;
  }
  return rows;
}

/// Red, yellow and green on the left; all of it pink by the right.
const _first = [
  _Row(0.4965, C(0xff601232), C(0xff4a2080)),
  _Row(0.5015, C(0xffff3b52), C(0xfff05cc8)),
  _Row(0.5045, C(0xffffc4a8), C(0xffffdcf6)),
  _Row(0.5075, C(0xffff8a3a), C(0xffff8ad8)),
  _Row(0.512, C(0xffc05610), C(0xffa450c4)),
  _Row(0.5155, C(0xffffeaa8), C(0xfff2ccff)),
  _Row(0.5185, C(0xffffa41e), C(0xffb88cf0)),
  _Row(0.524, C(0xff6a4c08), C(0xff4a3498)),
  _Row(0.528, C(0xff141a04), C(0xff0c1420)),
  _Row(0.532, C(0xffb4d03c), C(0xff78b048)),
  _Row(0.537, C(0xff34480e), C(0xff142008)),
  _Row(0.541, C(0xff020400), C(0xff010204)),
  _Row(0.544, C(0xff6aa838), C(0xff8ad048)),
];

/// Orange around yellow, a dark seam, then magenta around pink and a blue
/// line to close.
const _second = [
  _Row(0.6145, C(0xff300804), C(0xff4a081a)),
  _Row(0.6225, C(0xffa03406), C(0xffc8540a)),
  _Row(0.6265, C(0xfff07408), C(0xffffa424)),
  _Row(0.6298, C(0xffffd890), C(0xfffffcb0)),
  _Row(0.6332, C(0xffff9414), C(0xffffc050)),
  _Row(0.6365, C(0xffe85a10), C(0xffffa070)),
  _Row(0.641, C(0xff7a2414), C(0xffe078c0)),
  _Row(0.6452, C(0xff7a2c80), C(0xffff9cf4)),
  _Row(0.6485, C(0xffd870c0), C(0xffffdcfa)),
  _Row(0.652, C(0xff8044b0), C(0xffcc88ea)),
  _Row(0.6572, C(0xff2c3498), C(0xff4444b0)),
  _Row(0.6605, C(0xff081838), C(0xff0c1c48)),
  _Row(0.6635, C(0xff58b0ff), C(0xff8cd0ff)),
];

/// Every row of the road, top to bottom: hash traffic between the streaks
/// that are placed by hand.
List<_Row> _road(double amount) {
  const ember = C(0xff5a1804);
  const orange = C(0xffff8a1e);
  var seed = 0;
  List<_Row> to(double from, double to) => _traffic(from, to, ++seed, amount);
  List<_Row> tight(double from, double to) =>
      _traffic(from, to, ++seed, amount, loose: 0.004);

  return [
    const _Row(0.168, C(0x00000000), C(0x00000000)),
    ...to(0.172, 0.252),
    // A wide beam that builds up slowly and stops dead.
    _lit(0.262, 0.26, 0.32),
    _lit(0.275, 0.5, 0.6),
    _lit(0.2855, 0.66, 0.76),
    _lit(0.2925, 0.84, 0.95),
    ...to(0.297, 0.371),
    // A sharper one that starts bright and trails off below.
    _lit(0.3745, 0.56, 0.46),
    _lit(0.378, 0.97, 0.84),
    _lit(0.3815, 0.66, 0.56),
    _lit(0.389, 0.36, 0.28),
    ...to(0.399, 0.4255),
    _lit(0.4285, 0.74, 0.86),
    ...to(0.4315, 0.4605),
    // An orange hairline.
    const _Row(0.4645, C(0xff2a0c04), C(0xff3a1404)),
    const _Row(0.4685, orange, C(0xffffb050)),
    const _Row(0.4725, C(0xff2a0c04), C(0xff3a1404)),
    ...to(0.4765, 0.4915),
    ..._first,
    ...to(0.547, 0.598),
    _lit(0.601, 0.7, 0.8),
    ...to(0.604, 0.6085),
    ..._second,
    ...to(0.6665, 0.687),
    _lit(0.69, 0.78, 0.7),
    ...tight(0.693, 0.712),
    // White-hot lines in the belt near the floor.
    _lit(0.715, 0.7, 0.85),
    ...tight(0.718, 0.726),
    _lit(0.729, 0.8, 0.92),
    ...tight(0.732, 0.746),
    _lit(0.749, 0.9, 1),
    ...tight(0.752, 0.765),
    _lit(0.768, 0.85, 0.7),
    ...tight(0.771, 0.808),
    // An orange line near the floor, in a red glow.
    const _Row(0.8155, ember, C(0xff6a2004)),
    const _Row(0.82, orange, C(0xffffc040)),
    const _Row(0.8235, ember, C(0xff5a1602)),
    ...to(0.8275, 0.84),
    _lit(0.843, 0.5, 0.74),
    _Row(0.846, fade(_blue(0.2), 0), fade(_blue(0.3), 0)),
  ];
}

/// The heights with only blue in them, where a stray streak may run.
const _open = [(0.2, 0.458), (0.553, 0.606), (0.672, 0.81)];

/// Streaks that are lit at one end only and fade out along the way.
List<_Row> _strays(double amount) {
  const count = 32;
  final room = _open.fold<double>(0, (sum, o) => sum + o.$2 - o.$1);
  final rows = <_Row>[];
  for (var i = 0; i < count; i++) {
    double h(int n) => hash(77, i * 8 + n);
    var at = room * (i + 0.3 + 0.4 * h(0)) / count;
    for (final (from, to) in _open) {
      if (at < to - from) {
        at += from;
        break;
      }
      at -= to - from;
    }
    final rise = smooth((at - 0.17) / 0.13);
    final gate = smooth((amount * 1.25 - h(1)) / 0.25);
    final color = _blue((0.5 + 0.34 * h(2)) * rise);
    final lit = fade(color, gate);
    final clear = fade(color, 0);
    final w = 0.0027 + 0.0015 * h(3) * h(3);
    final fromLeft = h(4) < 0.5;
    final from = fromLeft ? -0.05 : 0.5 - 0.6 * h(5);
    final to = fromLeft ? 0.5 + 0.6 * h(5) : 1.05;
    rows
      ..add(_Row(at - w, clear, clear, from, to))
      ..add(
        _Row(at, fromLeft ? lit : clear, fromLeft ? clear : lit, from, to),
      )
      ..add(_Row(at + w, clear, clear, from, to));
  }
  return rows;
}

/// Black, with a blue glow on the floor that is strongest on the right.
OMeshRect _floor(Offset vanish) => _sheet(
      const [-1.5, 0.84, 0.862, 0.9, 0.97, 1.1, 1.35, 2.6],
      const [
        [black, black, black, black],
        [black, black, black, black],
        [C(0xff01060c), C(0xff04101e), C(0xff10284a), C(0xff1c3660)],
        [C(0xff020a14), C(0xff08192e), C(0xff1c3c6c), C(0xff2c4c8a)],
        [C(0xff030e1a), C(0xff081626), C(0xff1a2a56), C(0xff2c2c60)],
        [C(0xff041424), C(0xff060f1c), C(0xff10162e), C(0xff181a38)],
        [C(0xff041424), C(0xff040a14), C(0xff06080f), C(0xff080a14)],
        [black, black, black, black],
      ],
      vanish,
      bg: black,
    );

/// Where three of the streaks burn out: their rows again, on top, lit for
/// part of the way only.
OMeshRect _glints(Offset vanish) {
  List<Color> row(double level, List<double> alphas) =>
      [for (final a in alphas) fade(_blue(level), a)];
  const off = [0.0, 0.0, 0.0, 0.0];
  const glow = [0.0, 0.0, 0.5, 0.25];
  const core = [0.0, 0.15, 1.0, 0.6];
  return _sheet(
    const [
      ...[0.272, 0.2845, 0.2925, 0.2962],
      ...[0.3705, 0.3748, 0.378, 0.3812, 0.3855],
      ...[0.7425, 0.746, 0.749, 0.752, 0.7555],
    ],
    [
      row(0.7, off),
      row(0.7, glow),
      row(0.97, core),
      row(0.97, off),
      row(0.72, off),
      row(0.72, const [0.1, 0.5, 0.1, 0]),
      row(1, const [0.3, 1, 0.3, 0]),
      row(0.72, const [0.1, 0.5, 0.1, 0]),
      row(0.72, off),
      row(0.7, off),
      row(0.7, glow),
      row(1, core),
      row(0.7, glow),
      row(0.7, off),
    ],
    vanish,
  );
}

final GalleryEntry speedLinesEntry = stillLayers(
  'Rush Hour',
  'A fan of rows that all point at one spot off the right edge. Each streak '
      'is a bright row between two dark ones a hair apart, spaced by a hash.',
  (k) {
    final vanish = Offset(0.5 + 1 / k[0], 0.68);
    return [
      _floor(vanish),
      ..._fans(_road(k[1]), vanish),
      ..._fans(_strays(k[1]), vanish),
      _glints(vanish),
    ];
  },
  knobs: const [
    Knob('Converge', 0.71, min: 0.3, max: 0.9),
    Knob('Traffic', 0.8, min: 0.2),
  ],
  tessellation: 6,
  aspect: 9 / 16,
);
