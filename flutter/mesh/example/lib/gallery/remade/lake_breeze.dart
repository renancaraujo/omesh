import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const lakeBreezeGrain = OMeshGrain(
  amount: 0.155,
  scatter: 1,
  shadows: 0.5,
  midtones: 0.36,
  highlights: 0.1,
);

final GalleryEntry lakeBreezeEntry = animatedLayers(
  'Lake Breeze',
  'One mesh for the sky, the bar and the water, one for every thread of '
      'light: the cone and the ray lean, the loop breathes, ripples travel.',
  (t, k) {
    final motion = _Motion(t, cone: k[0], loop: k[1]);
    return [_lake(motion), _light(motion, k[2])];
  },
  knobs: const [
    Knob('Cone', 0.5),
    Knob('Loop', 0.4),
    Knob('Ripples', 0.7),
  ],
  aspect: _w / _h,
);

// Everything below is measured on a sheet of this size.
const _w = 1232.0;
const _h = 928.0;

/// A slow drift between -1 and 1 that passes zero at three seconds: three
/// sines with the periods [a], [b] and [c] in seconds. [apart] turns the
/// first two against each other, which sets how fast the drift is and which
/// way it goes as it passes zero.
double _drift(double t, double a, double b, double c, double apart) {
  final s = (t - 3) * tau;
  final ahead = math.asin(0.6 * math.sin(apart));
  return 0.5 * math.sin(s / a + ahead) +
      0.3 * math.sin(s / b - apart) +
      0.2 * math.sin(s / c);
}

/// Where everything that moves stands at one moment.
class _Motion {
  _Motion(this.t, {required double cone, required double loop})
      : lean = 128 * _drift(t, 23, 13.7, 37, 0.1),
        width = lerpD(-0.24, 0.24, cone) + 0.18 * _drift(t, 13.3, 21, 8.9, 1.3),
        glow = 0.1 * _drift(t, 17, 9.1, 29, -0.4),
        ray = 26 * _drift(t, 29, 47, 18.7, -1.3),
        shine = 0.05 * _drift(t, 14.3, 25, 8.9, -1.5),
        open = 65 * (loop - 0.4) -
            (6 + 17 * loop) * _drift(t, 18.1, 29, 10.7, 1.5),
        tip = 45 * _drift(t, 26, 15.1, 41, -0.9),
        dusk = 9 * _drift(t, 20.3, 33, 12.1, -1.4);

  final double t;

  /// How far the top of the cone leans to the right.
  final double lean;

  /// How much wider the cone is than its columns are drawn.
  final double width;

  /// How much brighter the cone and its reflection are.
  final double glow;

  /// How far the left end of the ray is lifted.
  final double ray;

  /// How much brighter the ray is.
  final double shine;

  /// How far the right end of the lower arm of the loop sinks.
  final double open;

  /// How far the tip of the loop slides to the right.
  final double tip;

  /// How far the pale light at the left spreads from the horizon.
  final double dusk;

  /// How far the lower arm of the loop sinks at [x].
  double sink(double x) => open * smooth((x - 400) / 850);
}

/// Numbers written side by side.
List<double> _numbers(String s) =>
    [for (final n in s.split(' ')) double.parse(n)];

/// Hex colors written side by side.
List<Color> _hues(String s) => [
      for (final c in s.split(' ')) Color(0xff000000 | int.parse(c, radix: 16)),
    ];

/// [color] with its light turned up or down.
Color _lit(Color color, double by) => Color.from(
      alpha: color.a,
      red: math.min(1, color.r * (1 + by)),
      green: math.min(1, color.g * (1 + by)),
      blue: math.min(1, color.b * (1 + by)),
    );

/// The slope at a point between two stretches, zero where they turn.
double _slope(double before, double after) =>
    before * after <= 0 ? 0 : 2 * before * after / (before + after);

/// A vertex on the sheet, or null for no point.
OVertex _at(double x, double y) => OVertex(x / _w, y / _h);

/// How far a column moves sideways for each step down, from [a] to [b].
double _shift(Offset a, Offset b) =>
    b.dy - a.dy < 0.01 ? 0 : (b.dx - a.dx) / (b.dy - a.dy);

/// The vertices of one row of the lake between the rows [above] and [below].
/// The row never swings past its points and the columns bend smoothly.
List<OVertex> _knots(
  List<Offset>? above,
  List<Offset> row,
  List<Offset>? below,
) {
  final last = row.length - 1;
  double rise(int c) =>
      (row[c + 1].dy - row[c].dy) / (row[c + 1].dx - row[c].dx);
  final vertices = <OVertex>[];
  for (var c = 0; c <= last; c++) {
    final p = row[c];
    final slope = c == 0
        ? rise(0)
        : c == last
            ? rise(last - 1)
            : _slope(rise(c - 1), rise(c));
    final up = above?[c];
    final down = below?[c];
    final lean = up == null
        ? _shift(p, down!)
        : down == null
            ? _shift(up, p)
            : _slope(_shift(up, p), _shift(p, down));
    final north = up == null ? 0.0 : (p.dy - up.dy) / 3;
    final south = down == null ? 0.0 : (down.dy - p.dy) / 3;
    final east = c == last ? 0.0 : (row[c + 1].dx - p.dx) / 3;
    final west = c == 0 ? 0.0 : (p.dx - row[c - 1].dx) / 3;
    vertices.add(
      BezierOVertex(
        p.dx / _w,
        p.dy / _h,
        north: _at(p.dx - lean * north, p.dy - north),
        east: _at(p.dx + east, p.dy + slope * east),
        south: _at(p.dx + lean * south, p.dy + south),
        west: _at(p.dx - west, p.dy - slope * west),
      ),
    );
  }
  return vertices;
}

/// The rows of the picture, top to bottom: where each crosses the seven
/// columns, across and down, and its colors there.
const List<(String, String, String)> _table = [
  // The sky.
  (
    '-8 430 535 610 720 850 1242',
    '-8 -8 -8 -8 -8 -8 -8',
    '0b0c36 0b0a2e 180a28 1a0820 0d0414 010009 010108',
  ),
  (
    '-8 455 566 660 780 935 1242',
    '115 115 115 115 115 115 115',
    '13206c 17206e 3a1c6c 641846 480f2a 07020f 030119',
  ),
  (
    '-8 490 610 726 846 1022 1242',
    '218 218 218 218 218 218 218',
    '2446c0 2648d6 4a40d2 da346e cc344c 200c2a 060526',
  ),
  (
    '-8 560 690 818 935 1108 1242',
    '336 316 312 312 312 312 312',
    '4478e6 489af4 5264f0 f756a6 f86868 341848 0c0c3c',
  ),
  (
    '-8 510 770 880 1010 1132 1242',
    '408 402 400 400 400 400 400',
    'dcdfee 5c94f0 8490f4 f088f3 f6a8e0 442478 1b1755',
  ),
  (
    '-8 500 800 915 1030 1125 1242',
    '439 441 441 441 441 441 441',
    'f29a98 dc86b0 b0a4f6 eaeefd f2bcee 5f68c8 2f3598',
  ),
  // The horizon: a dark thread, a bright one and the dark bar.
  (
    '-8 420 740 880 985 1110 1242',
    '458 458 458 458 458 458 458',
    'c65271 67275e 8248a0 8c6bea e4ecfd fbfefd b0b4f2',
  ),
  (
    '-8 420 740 880 975 1080 1242',
    '463.2 463.2 463.2 463.2 463.2 463.2 463.2',
    'e27890 c85a80 f0849c fea4e4 fce6ff fafefe fdeafe',
  ),
  (
    '-8 420 730 880 955 1040 1242',
    '467 467 467 467 467 467 467',
    '82426c 3a1a4c 4e2256 5c3088 8cacf8 b6e2fa d6b6f6',
  ),
  (
    '-8 460 720 890 940 1040 1242',
    '485 485 485 485 485 485 485',
    '3a2150 212466 2f2880 2a226e 3049c6 4d96ec 5687f6',
  ),
  // The opening of the loop.
  (
    '-8 380 540 710 866 950 1242',
    '505 515 516 525 518 523 526',
    'e85a66 f0bcf0 b8d8fd 9cc8fc 1e1030 1c3094 3a5ed4',
  ),
  // The water under the loop.
  (
    '-8 380 540 690 800 900 1242',
    '545 531 532 541 545 549 559',
    'e9d2df d4c8f9 c4e2fe c8a0f8 f890e6 fc88de fb88da',
  ),
  (
    '-8 380 540 690 800 900 1242',
    '585 568 568 570 572 576 578',
    '88a0d0 5474d6 4680f2 625ae6 cc46b4 fc3e84 e43c8a',
  ),
  (
    '-8 380 540 700 820 925 1242',
    '640 636 636 636 638 642 632',
    '1c367c 101a4c 111850 1f113e 3a0e2c 5a122c 401430',
  ),
  (
    '-8 380 540 700 820 925 1242',
    '780 755 745 760 805 835 850',
    '000004 000002 000002 000000 000000 000000 000000',
  ),
];

/// The table as points and colors.
final List<(List<Offset>, List<Color>)> _rows = [
  for (final (xs, ys, hues) in _table)
    (
      [
        for (final (c, x) in _numbers(xs).indexed) Offset(x, _numbers(ys)[c]),
      ],
      _hues(hues),
    ),
];

/// The last row of the sky.
const _skyEnd = 5;

/// The row inside the loop.
const _opening = 10;

/// The last row of the water.
const _lastRow = 14;

/// The vertices of the rows between the sky and the loop whose neighbors
/// stand still too.
final List<List<OVertex>> _level = [
  for (var r = _skyEnd + 1; r < _opening - 1; r++)
    _knots(_rows[r - 1].$1, _rows[r].$1, _rows[r + 1].$1),
];

/// How much each column leans with the cone.
const List<double> _leans = [0, 0.8, 1, 1, 1, 0.9, 0];

/// How much each column moves away from the middle of a widening cone.
const List<double> _spreads = [0, 0.4, 1, 1, 1, 0.7, 0];

/// How much each column takes part in the glow of the cone.
const List<double> _glows = [0, 0, 0.3, 1, 1, 0.6, 0];

/// How much of the glow each column of the water mirrors.
const List<double> _mirrored = [0, 0, 0, 0.3, 0.8, 1, 0.8];

/// How much the row inside the loop and each row of the water follow the
/// lower arm.
const List<double> _follows = [0.5, 1, 1, 0.5, 0.15];

OMeshRect _lake(_Motion m) {
  final points = <List<Offset>>[];
  final colors = <Color>[];
  for (final (r, (row, hues)) in _rows.indexed) {
    if (r <= _skyEnd) {
      points.add(_skyRow(m, r, row));
      for (final (c, hue) in hues.indexed) {
        colors.add(_glows[c] == 0 ? hue : _lit(hue, m.glow * _glows[c]));
      }
    } else if (r < _opening) {
      points.add(row);
      colors.addAll(hues);
    } else {
      points.add(_waterRow(m, r, row));
      for (final (c, hue) in hues.indexed) {
        final glow = r > _opening ? m.glow * _mirrored[c] : 0.0;
        colors.add(glow == 0 ? hue : _lit(hue, glow));
      }
    }
  }
  return OMeshRect(
    width: _leans.length,
    height: points.length,
    vertices: [
      for (var r = 0; r <= _lastRow; r++)
        if (r > _skyEnd && r < _opening - 1)
          ..._level[r - _skyEnd - 1]
        else
          ..._knots(
            r == 0 ? null : points[r - 1],
            points[r],
            r == _lastRow ? null : points[r + 1],
          ),
    ],
    colors: colors,
    colorSpace: OMeshColorSpace.oklab,
    backgroundColor: black,
  );
}

/// Row [r] of the sky: it leans and widens more the higher it is.
List<Offset> _skyRow(_Motion m, int r, List<Offset> row) {
  final middle = (row[3].dx + row[4].dx) / 2;
  final up = (441 - row[3].dy) / 449;
  final lean = m.lean * up;
  final wide = m.width * smooth(up * 1.6);
  return [
    for (final (c, p) in row.indexed)
      Offset(
        p.dx + lean * _leans[c] + (p.dx - middle) * wide * _spreads[c],
        r == _skyEnd - 1 && c == 0 ? p.dy - m.dusk : p.dy,
      ),
  ];
}

/// Row [r] of the loop or of the water: it sinks with the lower arm, and the
/// tip of the loop slides along it.
List<Offset> _waterRow(_Motion m, int r, List<Offset> row) {
  final follow = _follows[r - _opening];
  final deep = math.max(0, r - _opening - 1) / (_lastRow - _opening - 1);
  return [
    for (final (c, p) in row.indexed)
      Offset(
        c == 1 || c == 2
            ? p.dx + m.tip * (1 - deep)
            : c > 2 && c < 6
                ? p.dx + m.lean * 0.5 * deep
                : p.dx,
        p.dy + m.sink(p.dx) * follow + (c == 0 ? m.dusk * deep : 0),
      ),
  ];
}

/// A curve on the sheet from [a] to [d], pulled by [b] and [c]. Light changes
/// fastest along it near the end its pulls are close to.
class _Curve {
  const _Curve(this.a, this.b, this.c, this.d);

  final Offset a;
  final Offset b;
  final Offset c;
  final Offset d;
}

/// The thread under the dark bar.
const _underBar = _Curve(
  Offset(-8, 495.5),
  Offset(300, 495.5),
  Offset(700, 489.5),
  Offset(1242, 490.5),
);

/// The core of the ray.
const _ray = _Curve(
  Offset(-10, 232),
  Offset(60, 250),
  Offset(225, 374),
  Offset(1242, 462.6),
);

/// The two arms of the loop.
const _upperArm = _Curve(
  Offset(392, 513),
  Offset(430, 509),
  Offset(540, 505.2),
  Offset(1244, 499),
);
const _lowerArm = _Curve(
  Offset(392, 514),
  Offset(430, 521),
  Offset(500, 534.3),
  Offset(1244, 555.5),
);

/// The rows of the ray, top to bottom: how far each is from the core at the
/// four points of its curve and how full it is at the right end.
const List<(List<double>, double)> _rayRows = [
  ([-60, -96, -30, -5], 0),
  ([-22, -34, -9, -1.4], 0.54),
  ([0, 0, 0, 0], 0.95),
  ([20, 30, 8, 1.8], 0.52),
  ([50, 80, 24, 6], 0),
];

const _rayHue = C(0xffe0fcff);

/// The line of light inside the loop, top to bottom: how far down the
/// opening each row is at its left and its right end and how full it is.
const List<(double, double, double)> _inside = [
  (0.3, 0.26, 0),
  (0.4, 0.4, 0.9),
  (0.62, 0.62, 0),
];

/// Where the line inside the loop starts.
const _insideStart = 915.0;

/// The colors of the ripples from the lower arm of the loop down.
final List<Color> _crests =
    _hues('ff8cd4 f850a8 d83c80 b03068 92284f 762242 5c1a34 3c1220');
final List<Color> _troughs =
    _hues('d83880 701a40 300b1c 180610 0c0306 080204 040002 040002');

/// The two uprights the ripples are measured on: how far across each is, how
/// far down the first ripple crosses it and how far apart ripples are there.
const ({double x, double y, double step}) _near =
    (x: 900.0, y: 539.0, step: 8.0);
const ({double x, double y, double step}) _far =
    (x: 1244.0, y: 545.0, step: 17.5);

/// How far the middle of a ripple hangs under a straight line.
const _bend = 6.0;

/// How many ripples there are.
const _ripples = 11;

/// Seconds for a ripple to take the place of the next one.
const _pace = 3.2;

/// The rows of the threads of light, each one curve from left to right.
class _Threads {
  final vertices = <OVertex>[];
  final colors = <Color>[];

  /// Adds a row along [line], [away] under it at its four points.
  void add(_Curve line, List<double> away, Color left, Color right) {
    vertices
      ..add(
        BezierOVertex(
          line.a.dx / _w,
          (line.a.dy + away[0]) / _h,
          east: _at(line.b.dx, line.b.dy + away[1]),
        ),
      )
      ..add(
        BezierOVertex(
          line.d.dx / _w,
          (line.d.dy + away[3]) / _h,
          west: _at(line.c.dx, line.c.dy + away[2]),
        ),
      );
    colors
      ..add(left)
      ..add(right);
  }

  /// Adds a thin thread along [line] that is gone [up] above it and [down]
  /// under it, where it has turned to the color [under]. Both are given for
  /// the left end, the pulls and the right end.
  void thin(
    _Curve line,
    Color left,
    Color right, {
    required (double, double, double) up,
    required (double, double, double) down,
    Color? under,
  }) {
    List<double> away((double, double, double) to, double sign) =>
        [sign * to.$1, sign * to.$2, sign * to.$2, sign * to.$3];
    add(line, away(up, -1), fade(left, 0), fade(right, 0));
    add(line, const [0, 0, 0, 0], left, right);
    add(line, away(down, 1), fade(left, 0), fade(under ?? right, 0));
  }

  /// The threads as a mesh whose columns run straight between the rows.
  OMeshRect mesh() {
    OVertex? toward(OVertex v, int i) {
      if (i < 0 || i >= vertices.length) return null;
      final n = vertices[i];
      return OVertex(v.x + (n.x - v.x) / 3, v.y + (n.y - v.y) / 3);
    }

    return OMeshRect(
      width: 2,
      height: vertices.length ~/ 2,
      vertices: [
        for (final (i, v) in vertices.indexed)
          BezierOVertex(
            v.x,
            v.y,
            north: toward(v, i - 2),
            south: toward(v, i + 2),
            east: (v as BezierOVertex).east,
            west: v.west,
          ),
      ],
      colors: colors,
      colorSpace: OMeshColorSpace.linear,
      smoothColors: false,
    );
  }
}

OMeshRect _light(_Motion m, double ripples) {
  final threads = _Threads();
  _addRay(threads, m);
  threads.thin(
    _underBar,
    const C(0xffe4708c),
    const C(0xfffccafe),
    up: (3, 3.2, 3.4),
    down: (3.4, 3.4, 3.4),
  );
  _addLoop(threads, m);
  _addRipples(threads, m, ripples);
  return threads.mesh();
}

/// The ray, clear at the left and held at its right end.
void _addRay(_Threads threads, _Motion m) {
  final core = _Curve(
    _ray.a.translate(0, -m.ray),
    _ray.b.translate(0, -m.ray),
    _ray.c.translate(0, -m.ray * 0.4),
    _ray.d,
  );
  for (final (away, full) in _rayRows) {
    threads.add(
      core,
      away,
      fade(_rayHue, 0),
      fade(_rayHue, full * (1 + m.shine)),
    );
  }
}

/// The loop: its upper arm, the line inside it and its lower arm.
void _addLoop(_Threads threads, _Motion m) {
  _Curve arm(_Curve line, double sink) => _Curve(
        line.a.translate(m.tip, 0),
        line.b.translate(m.tip, 0),
        line.c.translate(m.tip * 0.5, sink * 0.2),
        line.d.translate(0, sink),
      );
  threads.thin(
    arm(_upperArm, 0),
    const C(0x58ffffff),
    const C(0xffffccfa),
    up: (0.5, 6, 3.6),
    down: (0.5, 7, 10),
    under: const C(0xffe050b8),
  );
  const hue = C(0xff86aeff);
  final top = _upperArm.d.dy;
  final opening = _lowerArm.d.dy - top;
  final left = opening * 0.82 + m.sink(_insideStart);
  final right = opening + m.sink(_upperArm.d.dx);
  for (final (from, to, full) in _inside) {
    final y0 = top + 2 + left * from;
    final y3 = top + right * to;
    threads.add(
      _Curve(
        Offset(_insideStart, y0),
        Offset(_insideStart + 60, y0 + 3),
        Offset(1130, y3),
        Offset(_upperArm.d.dx, y3),
      ),
      const [0, 0, 0, 0],
      fade(hue, 0),
      fade(hue, full),
    );
  }
  threads.thin(
    arm(_lowerArm, m.sink(_lowerArm.d.dx)),
    const C(0x58ffffff),
    const C(0xfffff4ff),
    up: (0.5, 7, 4.4),
    down: (0.5, 10, 6),
    under: const C(0xffff90e0),
  );
}

/// The ripples. They move down with time; after one [_pace] every ripple
/// stands where the next one was. They come and go at both ends.
void _addRipples(_Threads threads, _Motion m, double ripples) {
  final travel = (m.t - 3) / _pace + 100;
  final turns = travel.floor();
  final part = travel - turns;
  final strong = lerpD(0.35, 1.25, ripples);
  final step = _far.step * lerpD(0.75, 1.1, ripples);
  final sinkLeft = m.sink(_near.x);
  final sinkRight = m.sink(_far.x);

  void row(double s, double own, Color color, double full) {
    // All rows hang alike, and rows with a larger [s] lie lower at both
    // uprights, so no two of them cross wherever they start.
    final left = _near.y + _near.step * s + sinkLeft;
    final right = _far.y + step * s + sinkRight;
    double y(double x) {
      final v = (x - _near.x) / (_far.x - _near.x);
      return lerpD(left, right, v) + 4 * _bend * v * (1 - v);
    }

    final from = 845 + 90 * own;
    final third = (_far.x - from) / 3;
    double pull(double x, double to) => y(x) + (y(x + to) - y(x - to)) / 2;
    threads.add(
      _Curve(
        Offset(from, y(from)),
        Offset(from + third, pull(from, third)),
        Offset(_far.x - third, pull(_far.x, -third)),
        Offset(_far.x, right),
      ),
      const [0, 0, 0, 0],
      fade(color, 0),
      fade(color, full),
    );
  }

  // How full a row is: clear at the start, clear again at the end. The first
  // row is clear all the time.
  double shown(double s) =>
      smooth((s - 1.15) / 1.1) * smooth((_ripples - 0.6 - s) / 2.4);
  Color hue(List<Color> hues, double s) => ramp(hues, (s - 1) / (_ripples - 1));

  for (var j = 0; j < _ripples; j++) {
    final own = hash(3, j - turns);
    final s = j + part + 0.3 * (own - 0.5);
    final crest = shown(s) * math.min(1, strong * (0.4 + 0.75 * own));
    row(s, own, hue(_crests, s), crest);
    final next = hash(3, j + 1 - turns);
    final dip = j + part + 0.5 + 0.15 * (own + next - 1);
    final trough = shown(dip) * math.min(0.92, strong * 1.1);
    row(dip, next, hue(_troughs, dip), trough);
  }
}
