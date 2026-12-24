import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 1232 / 928;

const whirlpoolGrain = OMeshGrain(
  amount: 0.014,
  scatter: 0.8,
  highlights: 0.4,
);

final GalleryEntry whirlpoolEntry = stillLayers(
  'Whirlpool',
  'Meshes whose rows follow the flow: the eye, the glow under the band, '
      'the band, and fans of see-through streaks and a few thin lines on '
      'top.',
  (k) {
    final opening = _around(k[1], 0.6, 1.35);
    final reach = _around(k[2], 0.3, 2);
    Offset open(Offset p) => _pull(p, _spine, opening, -0.8);
    Offset place(Offset p) => _pull(open(p), _rim, reach, 0.35);

    return [
      _weave(
        _points(_eyePoints, 11, open),
        _colors(_eyeColors, 11),
        bg: const C(0xff020202),
      ),
      _weave(_points(_floorPoints, 9, place), _colors(_floorColors, 9)),
      _weave(_points(_bandPoints, 10, open), _bandLight()),
      _strokes(place),
      _arm.draw(k[0], open),
      _head.draw(k[0], open),
      _turn.draw(k[0], open),
      _reflection.draw(k[0], place),
    ];
  },
  knobs: const [
    Knob('Streaks', 0.5),
    Knob('Opening', 0.5),
    Knob('Underglow', 0.5),
  ],
  aspect: _aspect,
);

/// Goes from [low] through 1 to [high] as [t] goes from 0 to 1.
double _around(double t, double low, double high) =>
    t < 0.5 ? lerpD(low, 1, t * 2) : lerpD(1, high, t * 2 - 1);

/// The bright line in the middle of the band.
final List<Offset> _spine = _points(_bandPoints, 10)[_spineRow];
const _spineRow = 5;

/// Where the glow under the band begins.
final List<Offset> _rim = _points(_floorPoints, 9)[_rimRow];
const _rimRow = 1;

/// Moves [p] away from [line], or towards it with a [scale] below 1. Only
/// the side of the line that [depth] points to moves, up when negative; the
/// pull is strongest at the line and gone at [depth].
Offset _pull(Offset p, List<Offset> line, double scale, double depth) {
  var i = 0;
  while (i < line.length - 2 && line[i + 1].dx < p.dx) {
    i++;
  }
  final along = (p.dx - line[i].dx) / (line[i + 1].dx - line[i].dx);
  final base = lerpD(line[i].dy, line[i + 1].dy, along.clamp(0, 1));
  final share = (p.dy - base) / depth;
  if (share <= 0 || share >= 1) return p;
  return Offset(p.dx, base + (p.dy - base) * math.pow(scale, 1 - share));
}

/// A mesh through a table of points, one row a line of the flow. Every edge
/// passes smoothly through its points along the rows, and across them too
/// unless [straight] is set.
OMeshRect _weave(
  List<List<Offset>> points,
  List<List<Color>> colors, {
  C? bg,
  bool straight = false,
}) {
  final rows = points.length;
  final cols = points.first.length;

  // A third of the way to the neighbor, along the line between the two
  // neighbors on either side, or straight at it.
  OVertex? handle(int r, int c, int dr, int dc) {
    bool has(int r, int c) => r >= 0 && r < rows && c >= 0 && c < cols;
    if (!has(r + dr, c + dc)) return null;
    final p = points[r][c];
    final next = points[r + dr][c + dc];
    final smooth = has(r - dr, c - dc) && !(straight && dr != 0);
    final along = next - (smooth ? points[r - dr][c - dc] : p);
    final h = p + along * ((next - p).distance / along.distance / 3);
    return OVertex(h.dx, h.dy);
  }

  return OMeshRect(
    width: cols,
    height: rows,
    backgroundColor: bg,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++)
          BezierOVertex(
            points[r][c].dx,
            points[r][c].dy,
            north: handle(r, c, -1, 0),
            east: handle(r, c, 0, 1),
            south: handle(r, c, 1, 0),
            west: handle(r, c, 0, -1),
          ),
    ],
    colors: [for (final row in colors) ...row],
  );
}

/// The colors of the band, see-through along both edges and where its top
/// rows begin.
List<List<Color>> _bandLight() {
  final light = _colors(_bandColors, 10);
  return [
    [for (final color in light[1]) fade(color, 0)],
    for (var r = 1; r < light.length - 1; r++)
      [
        if (r < 3) fade(light[r].first, 0) else light[r].first,
        ...light[r].skip(1),
      ],
    [for (final color in light.last) fade(color, 0)],
  ];
}

/// The lines: three rows each, see-through on both sides and at both ends.
OMeshRect _strokes(Offset Function(Offset p) move) {
  final points = <List<Offset>>[];
  final colors = <List<Color>>[];
  for (final line in _lines) {
    final path = _points(line.points, 5, move).single;
    final lit = _colors(line.colors, 5).single;
    final last = path.length - 1;
    for (final side in const [-1, 0, 1]) {
      final out = side * line.width;
      points.add([
        for (var c = 0; c <= last; c++) path[c] + _across(path, c) * out,
      ]);
      colors.add([
        for (var c = 0; c <= last; c++)
          fade(lit[c], side == 0 && c > 0 && c < last ? line.strength : 0),
      ]);
    }
  }
  return _weave(points, colors, straight: true);
}

/// Streaks side by side: rows from the [top] line to the [bottom] line, one
/// a streak, placed at the shares in [at]. The first and the last row take
/// the color next to them and are see-through.
class _Fan {
  const _Fan(
    this.top,
    this.bottom,
    this.at,
    this.shown,
    this.colors, {
    required this.punch,
  });

  final String top;
  final String bottom;
  final List<double> at;

  /// How solid each column is.
  final List<double> shown;
  final String colors;

  /// How far the streaks move apart in color at full power.
  final double punch;

  /// Up to half of [power] the streaks fade in; past it each moves away from
  /// the color of the two beside it.
  OMeshRect draw(double power, Offset Function(Offset p) move) {
    final cols = shown.length;
    final from = _points(top, cols).single;
    final to = _points(bottom, cols).single;
    final solid = math.min(power * 2, 1);
    final push = math.max(power * 2 - 1, 0) * punch;
    final inner = _colors(colors, cols);
    final rows = [inner.first, ...inner, inner.last];
    final last = rows.length - 1;

    Color lit(int r, int c) {
      final color = rows[r][c];
      final beside = mix(
        rows[math.max(r - 1, 0)][c],
        rows[math.min(r + 1, last)][c],
        0.5,
      );
      double away(double a, double b) => (a + (a - b) * push).clamp(0, 1);
      return Color.from(
        alpha: r == 0 || r == last ? 0 : shown[c] * solid,
        red: away(color.r, beside.r),
        green: away(color.g, beside.g),
        blue: away(color.b, beside.b),
      );
    }

    return _weave(
      [
        for (final share in at)
          [
            for (var c = 0; c < cols; c++)
              move(Offset.lerp(from[c], to[c], share)!),
          ],
      ],
      [
        for (var r = 0; r <= last; r++)
          [for (var c = 0; c < cols; c++) lit(r, c)],
      ],
    );
  }
}

/// The direction across [path] at its point [c], one picture width long.
Offset _across(List<Offset> path, int c) {
  final d = path[math.min(c + 1, path.length - 1)] - path[math.max(c - 1, 0)];
  final n = Offset(-d.dy / _aspect, d.dx);
  return Offset(n.dx, n.dy * _aspect) / n.distance;
}

/// A thin line through [points], lit by [colors].
class _Line {
  const _Line(
    this.points,
    this.colors, {
    required this.width,
    required this.strength,
  });

  final String points;
  final String colors;

  /// Half its thickness, as a share of the picture's width.
  final double width;
  final double strength;
}

/// Reads points, written as `x,y` in thousandths of the picture and [cols] to
/// a row, and places each with [move].
List<List<Offset>> _points(
  String table,
  int cols, [
  Offset Function(Offset p)? move,
]) =>
    _rows(table, cols, (cell) {
      final [x, y] = cell.split(',');
      final p = Offset(double.parse(x), double.parse(y)) / 1000;
      return move == null ? p : move(p);
    });

/// Reads colors, written as `rrggbb` and [cols] to a row.
List<List<Color>> _colors(String table, int cols) => _rows(
      table,
      cols,
      (rgb) => Color(0xff000000 | int.parse(rgb, radix: 16)),
    );

List<List<T>> _rows<T>(String table, int cols, T Function(String cell) read) {
  final cells = table.trim().split(RegExp(r'\s+'));
  return [
    for (var i = 0; i < cells.length; i += cols)
      [for (final cell in cells.sublist(i, i + cols)) read(cell)],
  ];
}

/// The eye, top to bottom: the dark, the haze above the oval, two rows of its
/// dim outer edge, its bright edge, two rows of blue, two dusky rows, two rows
/// of the core from dark red to pink, and a row under the band.
const _eyePoints = '''
-50,90 225,90 300,90 370,90 440,90 485,90 540,90 620,90 720,90 840,90 1020,90
-50,290 250,310 280,330 318,335 355,330 400,325 472,322 500,320 640,320 820,330 1020,340
-50,380 258,420 291,414 315,388 360,372 420,358 472,353 530,350 670,368 830,405 1020,440
-50,420 262,456 288,440 312,411 360,391 420,369 472,367 530,366 670,387 830,435 1020,475
-50,440 266,474 287,452 312,420 359,401 420,386 472,389 530,393 670,412 830,472 1020,520
-50,455 262,481 291,470 321,450 358,430 420,420 472,421 530,425 670,447 830,515 1020,570
-50,468 262,491 293,483 323,473 358,467 420,460 472,455 530,453 670,480 830,550 1020,620
-50,480 268,502 300,497 328,496 358,500 420,487 472,479 530,475 670,515 830,585 1020,655
-50,495 278,520 310,514 335,518 365,525 420,510 472,503 530,500 670,550 830,620 1020,685
-50,515 295,545 327,538 352,545 378,555 420,570 476,578 546,592 670,605 830,657 1020,715
-50,580 262,585 290,590 325,595 360,605 420,610 482,632 560,654 670,665 830,700 1020,745
-50,700 262,700 290,700 325,700 360,700 420,700 472,706 530,715 670,735 830,750 1020,790
''';

const _eyeColors = '''
020202 020202 020202 020202 020202 020202 010101 020202 020202 020202 020202
111a36 080c15 070a0e 05080b 05090c 070a0f 070a10 070b13 060815 070a13 06090e
141622 0f1012 19161b 15151a 181a23 161a2b 151a33 0f172d 15204a 18204c 1a224c
13151f 17151a 3e2730 231f29 333358 242a4f 273266 22336e 253b8c 233379 293985
16192c 1e191b 5c3338 3d2d3d 605285 546cce 6e8cea 6986e5 3e55b8 3f5bcb 4766d7
151517 201a1c 6c2c34 72415d 8971b9 718bed 5985ee 4e78ec 466fe4 5d87f2 73a1f4
151517 1e191b 541f26 653a5d 867fd9 6586ed 576cdb 4556bd 3e55c8 7598f4 98bbf4
151517 1c181c 391a1e 532e4c 494396 485cca 455bc6 4251ae 5a62bc 86a3f0 abc6f5
151517 1e181c 2a171a 372131 3a2b46 443659 4e4885 4c51a1 8b80cd acb8f3 bad1f1
080705 21181c 25191b 321f25 41272e 6a3a3f a3657a c48fb2 c6aee2 ccd3f5 c6d6f4
080705 221922 231a24 332027 46282f 9e5250 df847b f3bec4 eedaf3 eceafa d0daf6
080705 21181c 241c2b 36222d 462930 ecedfb f7f6fd f7f5fa f8f0fd f7f5ff b7abe8
''';

/// The band, top to bottom: its see-through edge, four rows of blue, the bright
/// line, the blue under it, the violet, the orange rim and the other
/// see-through edge.
const _bandPoints = '''
300,170 255,270 205,350 200,430 265,520 360,585 500,652 640,687 790,708 1020,734
170,160 215,260 180,350 185,445 255,535 355,598 500,670 640,699 790,720 1020,750
60,150 118,255 125,360 160,455 245,547 350,609 500,680 640,707 790,729 1020,762
-60,210 45,280 90,366 145,465 235,558 345,620 500,688 640,714 790,737 1020,773
-40,360 25,390 79,426 150,492 237,571 345,630 500,695 655,723 800,748 1020,784
-40,515 25,541 85,571 156,603 248,640 353,675 500,712 660,745 840,785 1020,822
-40,527 25,552 85,582 156,611 248,650 353,685 500,721 660,765 840,812 1020,853
-40,545 25,569 85,594 157,624 248,663 354,709 500,765 660,806 840,853 1020,890
-40,562 25,587 85,613 158,644 250,681 356,735 500,790 660,831 840,881 1020,918
-40,577 25,602 85,629 158,660 251,698 358,755 500,812 660,870 840,905 1020,936
''';

const _bandColors = '''
08090b 090f21 151c40 161623 1c1c31 4c354b eeabb4 f9e0f0 f0edfc cdd8f7
090a0c 0f1629 19204d 1f244c 313a8e 5f5094 ecc6e4 f9e1ee f2f0fd cad1f3
08090d 1a1a2d 2b2c59 424ba8 4050c0 726eca ebd8f2 f9e1ee f6f5fd c6c8f2
11111d 2a294c 5757a9 4669dc 495bcc 8a87df ece1f8 f9e2ee f7f6fc c0baf1
4250af 5263cb 6086ed 5a76e5 4658c6 9fa1ed ede5fa fae7f7 f3f1fb b9adeb
1a2861 273ca0 456ae3 7099f7 b3c3f5 e3e4fa f8f7fb f9f1fe efd0ed c99ecc
1c2d75 2d3894 4f5cc4 798fe9 b8b0e5 dfddf6 f4effb fcecfa f6d0cf f18a86
212d6e 33254a 594379 8a6bad bd97c0 edcbe7 fdeef7 fdf3fb fbe4ee f6d8d2
231a32 211115 491d20 893432 e66d52 eb7a60 f0af82 f9deec f5b19b f18463
160c0f 0d0707 150b0a 301614 8d3126 c0432f ef926a f8d4e8 e695a7 a5454c
''';

/// The glow under the band, top to bottom: the hot rim, two rows of orange
/// that go dark at the left, two rows of the violet reflection, the bottom of
/// the picture and the dark below it.
const _floorPoints = '''
-50,580 120,632 240,670 340,710 440,750 540,785 660,820 870,865 1020,900
-50,600 120,665 240,711 340,752 440,790 540,820 660,855 870,902 1020,930
-50,630 120,690 240,735 340,785 440,815 540,836 660,875 870,919 1020,943
-50,780 120,785 240,800 340,832 440,852 540,862 660,897 870,948 1020,967
-50,850 120,860 240,872 340,878 440,890 540,905 660,925 870,965 1020,980
-50,870 120,880 240,900 340,925 440,950 540,975 660,990 870,1006 1020,1020
-50,1100 120,1100 240,1100 340,1100 440,1100 540,1100 660,1100 870,1100 1020,1100
''';

const _floorColors = '''
070604 150c0a ac4032 e96a53 ed865b f0a984 f7d4e8 fadee3 f6c5b1
070604 0e0a06 391715 9a3626 e96f4b f1a784 f7d4e8 f38e8b d1514e
040402 090806 1c0d0d 561b16 e15640 f3a990 f6cfe3 b77797 714051
030303 050505 0e0808 2e1518 9f4e5a f2bad2 e4cbef 716dbb 48406f
060604 06070a 0f0f13 452027 84475a bc95d0 bebff2 6971cf 3e3c6e
050402 060505 0a0707 150b0c 261315 452530 624f82 5a6cd0 394180
020202 020202 030303 040303 0a0505 160c10 1c1424 1c1c3a 14162c
''';

/// The navy smoke beside the arm, the white line in the band, its end that
/// curls up in the eye and the hot lower rim.
const _lines = [
  _Line(
    '345,205 270,245 224,296 202,345 190,425',
    '0a1020 0c1630 0f1d42 141e48 1a204b',
    width: 0.036,
    strength: 0.55,
  ),
  _Line(
    '154,602 248,640 349,673 455,702 600,729',
    '719af8 b3c4f5 e4e6fa f6f7fe faf8fd',
    width: 0.0055,
    strength: 0.9,
  ),
  _Line(
    '500,712 625,735 725,743 795,737 856,718',
    'f8f7fd faf8ff f9f8ff fcfcff f1f1fd',
    width: 0.0085,
    strength: 0.85,
  ),
  _Line(
    '110,620 195,659 247,680 302,698 400,731',
    '813032 c24d42 ec7253 f4a978 f5a98a',
    width: 0.005,
    strength: 0.9,
  ),
];

/// The left arm, light and dark by turns.
const _arm = _Fan(
  '-12,356 70,441 150,508 235,564 350,616 500,667',
  '-12,533 70,571 150,604 235,633 350,671 500,717',
  [
    -0.22,
    -0.08,
    0.03,
    0.15,
    0.27,
    0.36,
    0.47,
    0.55,
    0.64,
    0.72,
    0.8,
    0.88,
    0.97,
    1.07,
  ],
  [1, 1, 1, 1, 0.8, 0],
  '''
47499c 698bf2 6f87f0 4a5dd0 756fc9 edbacd
4052b6 5270d9 5569d8 435bcc 847ed7 eec4e5
4b5ac1 3f60d1 4157ce 4655c5 938fe8 e8ceee
2d4ead 3d5ad8 314397 4953b4 a3a8ef ebdbf4
385ddc 263989 363e96 5b61c8 a8aef0 eadff6
1f2f70 26305f 363a70 655eb3 b0b2f1 eee2fa
1d2b6f 262e6f 38418f 756bc9 bbaff0 ede6fa
152041 273477 3e4392 8778d6 bab0ec ede6fa
1b2860 272b55 484996 8a80d8 c0bbec ede9f9
151b38 333b96 5960d2 9b94e4 cccdf6 efeef6
1e285b 3251d4 668efb b3b1f5 d2d5f7 fcfcfc
1b3085 416af6 69a6ff aac2f8 e3e4fb f8f6fb
''',
  punch: 0.4,
);

/// The head of the eye, from its bright top edge to its blue underside.
const _head = _Fan(
  '325,425 390,398 460,390 540,395 640,412 760,445',
  '352,502 392,490 465,474 550,480 650,510 770,560',
  [-0.14, 0.03, 0.14, 0.3, 0.48, 0.68, 0.95, 1.36],
  [0, 0.9, 1, 1, 0.9, 0],
  '''
6d4360 7b80d8 859bf6 7391f3 5069d6 3c52c0
73496a 747cd8 668aeb 5780e7 456ee0 3c5ccf
7f537f 838ce8 5b86ed 4e7bec 4774e8 456de1
815c99 8193ef 5c83ed 4769e2 4264df 5472e4
7b60ac 778ff1 5a76e4 4455bf 3d4fbb 5e76e2
55438a 4f6be5 4e68d8 404ea6 5059b2 7384e8
''',
  punch: 0.85,
);

/// The arcs around the right end of the eye, from the outside in.
const _turn = _Fan(
  '800,490 880,535 935,590 968,655 955,715 910,750',
  '760,530 815,575 860,625 885,675 872,705 840,725',
  [-0.35, 0, 0.32, 0.68, 1, 1.35],
  [0, 0.8, 1, 1, 0.6, 0],
  '''
4c70e2 6c98f6 92b4f7 b8cff4 d2dcf7 dadcf4
5677ea 769bf4 9ebaf8 b9cdf2 cfdbf7 eeedfc
5c7ae3 7fa2f8 9abbf3 bed0f6 dbe2f9 f1edfe
5f72da 8198ee aac0f6 c9d8f8 dee3fa f6f5fd
''',
  punch: 0.3,
);

/// The glow at the bottom right.
const _reflection = _Fan(
  '390,845 560,880 690,903 830,925 1010,955',
  '390,925 560,970 690,1006 830,1035 1010,1060',
  [-0.12, 0.03, 0.16, 0.3, 0.45, 0.62, 0.82, 1.1],
  [0, 0.8, 1, 1, 1],
  '''
6a3238 e1b1dd d4cdf7 7c77c9 483e5c
75394b d1aee1 bebbef 7f84d2 414481
6f3843 c7ace6 b2c1fa 7381e2 3c3869
6c3238 a886bc acb5f0 7696f6 3b478f
5d2e31 977fce 9593ed 697ad8 3c4486
4c2324 6f4670 614d91 6577d4 3c4486
''',
  punch: 0.85,
);
