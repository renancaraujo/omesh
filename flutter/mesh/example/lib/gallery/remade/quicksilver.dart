import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:mesh/mesh.dart';

const quicksilverGrain = OMeshGrain(
  amount: 0.055,
  scatter: 10,
  shadows: 0.5,
  highlights: 0.4,
);

final GalleryEntry quicksilverEntry = stillLayers(
  'Quicksilver',
  'Eight stacked meshes, each written as straight cuts across the liquid; '
      'handles pulled toward the place where two colors meet make it crisp.',
  (k) {
    Offset warp(Offset p) => _reach(_coil(p, k[0]), k[1]);
    return [
      for (final sheet in _stack) sheet.build(warp),
    ];
  },
  knobs: const [
    Knob('Coil', 0, min: -1, max: 0.6),
    Knob('Reach', 0, min: -1, max: 0.8),
  ],
);

/// Bottom to top.
final List<_Sheet> _stack = [
  _night,
  _field,
  _folds,
  _torn,
  _accents,
  _sheets,
  _flow,
  _drop,
];

/// Zero at the edges of the picture and beyond, one well inside.
double _inside(Offset p) {
  final d = math.min(math.min(p.dx, 1 - p.dx), math.min(p.dy, 1 - p.dy));
  final t = (d / 0.3).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Turns the middle of the picture about a point beside the river, less and
/// less with the distance from it.
Offset _coil(Offset p, double k) {
  final d = p - const Offset(0.56, 0.5);
  final a = 0.6 * k * _inside(p) * math.exp(-d.distanceSquared / 0.09);
  final c = math.cos(a);
  final s = math.sin(a);
  return p + Offset(d.dx * (c - 1) - d.dy * s, d.dx * s + d.dy * (c - 1));
}

/// Draws the fingers out to the left, or back in. The pull is strongest
/// between the tips of the fingers and fades out over a seventh of the
/// picture.
Offset _reach(Offset p, double k) {
  final d = p - const Offset(0.42, 0.5);
  final pull = math.exp(-(d.dx * d.dx / 0.02 + d.dy * d.dy / 0.03));
  return p - const Offset(0.11, -0.02) * (k * pull);
}

/// A mesh written as straight cuts across the liquid, one after the other
/// along the flow.
///
/// A cut starts with the two points it runs between, in thousandths of the
/// picture, and goes on with the stripes it crosses, each a color and a
/// width. The widths share out the length of the cut. A color of eight digits
/// starts with its opacity. A third number says how soft the border to the
/// next stripe is, from 0, a crisp edge, to 9, an even blend; without one it
/// is [soft].
///
/// The first and the last stripe have their vertices on the two ends of the
/// cut, every other stripe has its vertex in its middle.
///
/// After the two points, a cut may say how it meets its neighbors. `~` and a
/// digit is how soft the change to the next cut is inside the outline, on the
/// same scale. `o`, on a cut with no width, makes a round end there instead of
/// a pointed one.
class _Sheet {
  _Sheet(List<String> cuts, {this.soft = 0}) {
    for (final cut in cuts) {
      final words = cut.trim().split(RegExp(r'\s+'));
      final [ax, ay, bx, by] = [
        for (final word in words.take(4)) double.parse(word) / 1000,
      ];
      final meets = words.skip(4).where((word) => !word.contains(':'));
      rounds.add(meets.contains('o'));
      paces.add(9);
      for (final word in meets) {
        if (word.startsWith('~')) paces.last = int.parse(word.substring(1));
      }
      final stripes = [
        for (final word in words.skip(4 + meets.length)) word.split(':'),
      ];
      final widths = [for (final s in stripes) double.parse(s[1])];
      final total = widths.reduce((a, b) => a + b);
      Offset at(double way) =>
          Offset.lerp(Offset(ax, ay), Offset(bx, by), way / total)!;

      final ends = <double>[];
      for (final width in widths) {
        ends.add((ends.lastOrNull ?? 0) + width);
      }
      borders.add([for (final end in ends) at(end)]);
      points.add([
        at(0),
        for (var i = 1; i < stripes.length - 1; i++)
          at(ends[i] - widths[i] / 2),
        at(total),
      ]);
      blends.add([
        for (final s in stripes) int.parse(s.elementAtOrNull(2) ?? '$soft'),
      ]);
      for (final s in stripes) {
        colors.add(Color(int.parse(s[0].padLeft(8, 'f'), radix: 16)));
      }
    }
  }

  final int soft;

  final rounds = <bool>[];
  final paces = <int>[];
  final points = <List<Offset>>[];
  final borders = <List<Offset>>[];
  final blends = <List<int>>[];
  final colors = <Color>[];

  OMeshRect build(Offset Function(Offset p) warp) {
    final cuts = [
      for (final cut in points) [for (final p in cut) warp(p)],
    ];
    final edges = [
      for (final cut in borders) [for (final p in cut) warp(p)],
    ];
    final width = cuts.first.length;
    final joins = [for (final cut in points) cut.first == cut.last];
    final flow = [
      for (var c = 0; c < width; c++)
        _Line(
          [for (final cut in cuts) cut[c]],
          joins: joins,
          paces: c == 0 || c == width - 1 ? null : paces,
        ),
    ];
    final across = [
      for (var r = 0; r < cuts.length; r++)
        _Line.stepped(cuts[r], edges[r], blends[r]),
    ];
    // The outline of a round end leaves it sideways, toward its place on the
    // next cut.
    for (var r = 0; r < cuts.length; r++) {
      if (!rounds[r]) continue;
      for (final next in [r - 1, r + 1]) {
        if (next < 0 || next == cuts.length || joins[next]) continue;
        final middle = Offset.lerp(cuts[next].first, cuts[next].last, 0.5)!;
        for (var c = 0; c < width; c++) {
          final handles = next > r ? flow[c].after : flow[c].before;
          handles[r] = cuts[r][c] + (cuts[next][c] - middle) * 0.6;
        }
      }
    }
    return OMeshRect(
      width: width,
      height: cuts.length,
      vertices: [
        for (var r = 0; r < cuts.length; r++)
          for (var c = 0; c < width; c++)
            BezierOVertex(
              cuts[r][c].dx,
              cuts[r][c].dy,
              north: flow[c].before[r]?.toOVertex(),
              east: across[r].after[c]?.toOVertex(),
              south: flow[c].after[r]?.toOVertex(),
              west: across[r].before[c]?.toOVertex(),
            ),
      ],
      colors: colors,
    );
  }
}

/// The bezier handles before and after each of a row of points.
class _Line {
  /// A smooth curve. The handles follow the direction through each point and
  /// are a third as long as the way to the neighbor. The way between two
  /// [joins] is a straight line. With [paces], the change of color on the way
  /// to the next point is as soft as they say.
  _Line(
    List<Offset> points, {
    required List<bool> joins,
    List<int>? paces,
  })  : before = List.filled(points.length, null),
        after = List.filled(points.length, null) {
    final last = points.length - 1;
    for (var i = 0; i <= last; i++) {
      final p = points[i];
      final back = i > 0 ? p - points[i - 1] : null;
      final on = i < last ? points[i + 1] - p : null;
      if (back != null) before[i] = p - back / 3;
      if (on != null) after[i] = p + on / 3;
      if (back == null || on == null) continue;
      final a = back.distance;
      final b = on.distance;
      if (a == 0 || b == 0) continue;
      final along = (on * (a / b) + back * (b / a)) / (a + b);
      before[i] = p - along * (a / 3);
      after[i] = p + along * (b / 3);
    }
    for (var i = 0; i <= last; i++) {
      final starts = i == 0 || joins[i] && joins[i - 1];
      final ends = i == last || joins[i] && joins[i + 1];
      if (starts && !ends) {
        after[i] = Offset.lerp(points[i], before[i + 1], 0.5);
      } else if (ends && !starts) {
        before[i] = Offset.lerp(points[i], after[i - 1], 0.5);
      }
    }
    for (var i = 0; i < last; i++) {
      if (!joins[i] || !joins[i + 1]) continue;
      after[i] = before[i + 1] = Offset.lerp(points[i], points[i + 1], 0.5);
    }
    for (var i = 0; i < last; i++) {
      if (paces == null || paces[i] == 9) continue;
      final reach = 3 - (paces[i] + 1) / 5;
      after[i] = points[i] + (after[i]! - points[i]) * reach;
      before[i + 1] = points[i + 1] + (before[i + 1]! - points[i + 1]) * reach;
    }
  }

  /// A straight line whose handles bring the middle of each gap, where its two
  /// colors meet, to the border there and slow the way down around it.
  _Line.stepped(List<Offset> points, List<Offset> borders, List<int> blends)
      : before = List.filled(points.length, null),
        after = List.filled(points.length, null) {
    for (var i = 0; i < points.length - 1; i++) {
      final p = points[i];
      final gap = points[i + 1] - p;
      final length = gap.distance;
      final border = length == 0 ? 0.5 : (borders[i] - p).distance / length;
      final sum = (border - 0.125) / 0.375;
      final spread = 1 - (blends[i] + 1) / 7.5;
      after[i] = p + gap * ((sum + spread) / 2).clamp(-0.1, 1.1);
      before[i + 1] = p + gap * ((sum - spread) / 2).clamp(-0.1, 1.1);
    }
  }

  final List<Offset?> before;
  final List<Offset?> after;
}

/// The night behind the liquid: near black, navy, blue, then dusty rose.
final _night = _Sheet(
  [
    '-10 -10 -10 1050 0c0d11:330 05071a:220 2a4284:210 6c7c9c:260 a4505e:60',
    '1010 -10 1010 1050 1c1c19:330 1b1a1a:220 4c6898:210 848ca2:260 a06474:60',
  ],
  soft: 9,
);

/// The soft side, from the pour on the left to the right edge of the picture.
final _field = _Sheet(
  [
    // Top edge.
    '''
    297 -2 1005 -2
    e8987c:44:4 1c1b18:112:1 4a3230:30 1f1c1c:152 2a3888:40:5 1f1c1e:120
    1b1b1a:210''',
    '''
    289 130 1003 1
    e89a80:44:4 1c1b18:62:1 5c3a38:50 281e20:147:8 2a3890:34:4 2a2026:170
    1b1b1a:215''',
    '''
    332 290 1000 30
    f08c78:50:3 2a2622:52:3 6e362c:86:5 8c4c44:164 6058a0:20:4 5c3c38:130
    1b1b1a:200''',
    // Through the salmon lobe.
    '''
    405 362 1000 180 ~4
    f86850:112:2 1c1a48:40:3 10a0d8:42:1 f0806c:170 b07890:14:5 90504a:100
    1c1a1a:130''',
    '''
    452 385 1000 330
    c8e4d0:76:4 2c2870:48:4 b880b0:76:3 20b4e4:68:1 f0887c:84 e88078:120
    603430:75''',
    // Through the drop of light.
    '''
    540 432 1000 450
    d4e8c4:74:3 30283c:36:3 2c60c0:60:3 28a8d0:74:2 a880d0:68:1 ff7890:44:6
    ff7464:104''',
    '''
    660 525 1000 530
    dcecc8:56:4 38305c:24:3 9890c0:40 c4d8cc:66:3 38a8e0:44:1 fa70a8:38
    ff6c70:84''',
    '''
    728 612 1000 610
    dce8c0:65:4 48b4dc:20:5 b8c4c0:24 d8d8c0:28:4 38a0e0:26:1 ff64a0:36
    ff6c66:74''',
    '''
    706 943 1000 760
    dcecc8:106:4 7880c0:30 9088c0:30 88a8cc:40 88a8cc:40 88a8cc:40 88a8cc:45''',
  ],
  soft: 7,
);

/// The pale mound and the folds that meet at the foot. Cuts start in the
/// violet above and end in the corner below.
final _folds = _Sheet(
  [
    '''
    1002 610 1002 1060
    4080c0:30:6 60a8d0:45:7 b8dccc:55:7 c8e0c0:112:7 2070d0:24:3 ff8850:9:1
    ece0bc:7:1 d85868:36:5 3050b0:131''',
    '''
    865 645 913 1060
    007890c8:42:6 8078c0:62:5 80b0dc:31:6 d0e4c4:77:6 1420a0:30:3 ff6848:20:1
    ece0bc:6:1 f86a54:40 f87058:100''',
    '''
    822 720 888 1063
    007880c8:42:6 7068b8:55 18149c:23 b0e0d8:34 100c80:19:2 ff7048:24:1
    ece4c8:4:1 f86a50:36 f86a50:112''',
    '''
    772 872 840 1055
    0090c8e8:24 1028a0:8:3 a02420:12:3 1070e8:13:3 801c30:9:2 ff7848:22:1
    e8f0e0:3:1 f07060:28 f07060:70''',
    '''
    722 980 800 1090
    f08048:14:2 c04830:12:2 101060:8:2 30b8d8:9:3 f07040:6:3 f88050:32:2
    f0e0c0:5:1 f07060:30 f07060:20''',
  ],
  soft: 4,
);

/// The torn left side of the liquid: a hook, four fingers and the grey veil.
/// Where one ends and the next begins a cut has no width.
final _torn = _Sheet(
  [
    // Hook and tongue.
    '171 324 171 324 000009:1 000009:1 000009:1 000009:1',
    '186 299 184 293 2c58b8:2 2c58b8:1 e88868:1 e88868:2',
    '228 318 232 312 2850a8:2 3878c8:1 d88870:1 80b8d8:1',
    '256 338 262 300 c86c60:3 e8c088:14:5 c8c8a0:14:4 304860:7',
    '330 362 345 342 706860:4 bb806e:8:5 7a8783:8:4 0e1629:5',
    '450 378 450 378 808880:1 808880:1 808880:1 808880:1',
    // First finger, then the body behind the river.
    '342 419 342 419 o c0a8c0:1 c0a8c0:1 c0a8c0:1 c0a8c0:1',
    '362 426 364 401 d0b8c8:4:1 0a0808:9:1 f0b888:10:4 9098b0:3',
    '425 432 432 398 8888b0:4:1 b85080:9:4 302428:13:4 88a8c0:7',
    '478 444 500 408 b0a8b0:3:1 b0b090:14:7 a08880:12:6 90a8a8:14',
    '492 478 545 450 b0a8b0:3:1 c8a480:22:7 d0a088:18:7 a08890:14',
    '535 542 582 508 f0a070:7:4 8840a0:16:5 a8a090:18:6 b89898:12',
    '625 565 625 565 a0a8a0:1 a0a8a0:1 a0a8a0:1 a0a8a0:1',
    // Second finger.
    '418 476 418 476 303048:1 303048:1 303048:1 303048:1',
    '442 481 446 467 0a0a10:3 f86848:5:3 f8a070:4:3 9080b8:2',
    '474 504 486 478 0a0a10:7 f85838:8:3 2060e0:7:4 a0c8c8:6',
    '512 552 532 528 0a0a10:6 f89060:6:3 2888e8:8:4 b0c8b8:8',
    '605 562 605 562 a0c8d0:1 a0c8d0:1 a0c8d0:1 a0c8d0:1',
    // Third finger.
    '438 615 438 615 o 0a0a0a:1 0a0a0a:1 0a0a0a:1 0a0a0a:1',
    '460 594 454 586 0a0a0a:4:1 f05838:3 f0a888:2 90b0c0:1',
    '492 575 486 548 0a0a0a:5:1 f87048:7:3 b0c8b0:11:3 90a8b8:4',
    '580 566 580 566 303870:1 303870:1 303870:1 303870:1',
    // Fourth finger, then the veil.
    '490 628 490 628 806070:1 806070:1 806070:1 806070:1',
    '515 600 512 594 806070:1 181418:1.5 504858:1.5 707890:1',
    '555 594 552 580 906068:2:1 0a0a0a:6 504858:5:3 606080:2',
    '600 606 598 566 c07878:2:1 0a0a0a:13 484450:20:4 807888:5',
    '640 624 662 590 505070:4 2a2c30:9:4 687870:10:4 90a8a8:14',
    '621 700 716 686 a0b090:7 3868b0:10:4 7098a8:30:6 6890b0:35',
    '632 775 712 770 787090:4 4070b8:9:4 88b0a8:14:4 6088a8:42',
    '602 845 700 850 c08898:4:1 4058b0:8 98b8a8:14:4 6078b0:72',
    '617 915 700 890 b0a0a8:7 a8b898:7 7088b0:12:4 6888b0:60',
    '664 953 664 953 o b0a0b0:1 c8d0a8:1 c8d0a8:1 b0a0b0:1',
  ],
  soft: 2,
);

/// The black pool, the drop of light, the line around the black at the top
/// right and the strand on the left.
final _accents = _Sheet(
  [
    // Pool, from below the picture up under the river.
    '556 1016 715 1030 60a8d0:8:1 0a0a0a:50:7 30241c:50:7 0a0a0a:30',
    '690 940 764 918 0a0a0a:20:7 38281e:28:7 0a0a0a:20:1 e07050:4',
    '676 893 772 878 0a0a0a:30:7 100c0a:35:7 0a0a0a:28:1 f07048:5',
    '730 860 730 860 0a0a0a:1 0a0a0a:1 0a0a0a:1 0a0a0a:1',
    // Drop of light.
    '729 368 729 368 o f07048:1 f07048:1 f07048:1 f07048:1',
    '705 398 744 392 f07850:7 90a078:12:3 d8ecd8:9 f07060:6',
    '726 436 744 426 3860a0:5 201c28:5:3 d0e0e0:6 f06860:4',
    '764 478 764 478 303038:1 303038:1 303038:1 303038:1',
    // The line around the black, down from its hook.
    '906 -14 906 -14 e87898:1 e87898:1 e87898:1 e87898:1',
    '889 62 872 56 f090b0:2.5:1 1c2050:6:4 2c44a8:5:4 002c44a8:8',
    '874 104 866 82 4c68d8:2.5:1 181c40:7:4 2c44b0:6:4 002c44b0:8',
    '806 62 799 20 4458b8:2:1 201c28:10:4 34489c:12:6 002c44b0:20',
    '776 88 728 76 6c4c50:2:1 241e22:14:4 40488c:12:6 0040488c:22',
    '854 204 812 228 98645c:2:1 34241f:14:4 7c5048:8:6 007c5048:24',
    '1012 352 1012 352 b06058:1 b06058:1 b06058:1 b06058:1',
    // Strand, from the drop up to the left edge.
    '258 845 258 845 e06050:1 e06050:1 e06050:1 e06050:1',
    '200 795 186 820 88b0a0:2 0a0808:8 e86050:14:1 6070a8:2',
    '150 752 126 788 5078a0:4:4 60a0a0:10:3 0e0c10:16:1 a88098:3',
    '85 670 60 735 706488:16:6 588890:20:5 4c80b0:26 182028:6',
    '-8 535 -8 718 806470:20:5 5a8a84:75:7 5084b4:60:4 7070b0:20',
  ],
  soft: 2,
);

/// The wide sheets of the pour, from beyond the corner to the neck.
final _sheets = _Sheet(
  [
    '''
    -70 42 405 -276
    d8a090:3:1 1c3050:7:1 f09878:45:6 6890c0:110:1 f0a868:20:2 b898b0:20:5
    a89c88:70:8 f08878:115:1 101c3c:7:1 1848a8d8:10''',
    '''
    70 188 330 95
    d8a090:3:1 1c3050:4:1 e89070:3:1 244078:27:2 f08c70:8:2 4888c0:24
    a0987c:56:8 ec8070:92:2 101c3c:7:1 0048a8d8:14''',
    '''
    112 230 332 170
    d8a090:3:1 3870b0:5:2 80a0c0:2 a05870:4:4 f87860:32:5 90506c:40:6
    604858:85:5 ec8874:16:2 101c3c:6:1 0048a8d8:11''',
    '''
    165 265 345 220
    d8a090:2:1 3870b0:8:2 7088b0:3 805880:15:5 c08070:18:5 d0b070:50:4
    24265c:48 e89878:8:1 101c3c:4:1 0048a8d8:9''',
    '''
    290 330 392 312
    c8c890:7:2 a8c8c0:4:1 101c28:4:1 b0c0a0:6 b8a870:8 706048:4:2 14183c:18:2
    c09080:6:2 304880:4:2 00a86080:6''',
    '''
    438 398 468 366
    1166b3:4 4e697d:6:4 626563:3 646a66:3 888b86:3.5 7e8480:2:1 dc9365:5.5:2
    913f3c:1 1f1a71:3 003c90d8:10''',
  ],
  soft: 3,
);

/// The river, from the neck to the lip over the pool.
final _flow = _Sheet(
  [
    // Neck.
    '''
    440 396 468 366
    2a6bac:4:3 5e5f63:6:4 797d78:9.5 62696e:.4:1 62696e:.4:1 62696e:.4:1
    6d6765:.4:1 7a6254:.4:1 f07038:6 0c0850:4:3 003c90d8:10''',
    '''
    520 450 566 398
    645c85:2 625879:2 826f80:1 2d2829:4.5:1 b09890:10.5:5 e08070:10:5
    d87888:6:4 f07860:6 e0c8c0:3:1 0c0840:5 003c90d8:12''',
    // The knot at the top.
    '''
    556 506 634 444
    ab909c:2 4c3545:1.5 31262b:1 09090b:16.5:1 de6b4f:6 3058e8:23:4 1a0c60:14:3
    a93e5f:6:3 968da4:14 201b60:7 003c90d8:9''',
    '''
    562 522 650 456
    afaca6:2 a1858b:3 787f8c:3 2b2b2a:11:1 f97e53:7.5 2058e8:11.5 f77f65:8:3
    250c40:29:3 c7bca6:13:3 0b509c:7:3 003c90d8:12''',
    '''
    590 546 690 486
    b8c8c8:7:1 302838:1.5:1 a0b0b0:5.5:1 14100e:5:1 f86f3e:9:3 911a1f:6:4
    2c0a26:18:5 67c2dd:14:4 a9bcb4:17:3 bde3ca:11 003c90d8:12''',
    '''
    648 604 776 556
    f0c8b8:11:1 302830:1.5:1 88a0a0:12.5 14100e:6 f49c68:15:3 de3628:12:3
    0d085c:6:3 67c9db:14:4 f4b37c:31:3 a0d8dc:8:3 003c90d8:12''',
    // The eye.
    '''
    682 629 798 603
    f0d0c0:14:1 283040:1.5:1 88b0b0:11.5 14100e:6 f68966:11:3 ff5038:8:3
    2070f0:12:3 180878:20 ff9850:15 0a0850:6:3 003c90d8:11''',
    '''
    701 660 800 650
    e0dcd0:10:1 302830:1.5:1 88a898:9.5 14100e:7 ea9370:10:3 dd452d:7:3
    0a0c92:9:3 9dd4ae:5:3 dc4d34:22:3 06279b:7:3 003c90d8:12''',
    '''
    688 704 783 701
    f87084:11:1 b8dcc8:9:1 605858:7:1 14100e:8 f69e6f:11:3 cf452b:3:3 100c58:12
    4d81b1:2:1 a96b67:3:1 120b61:11:3 003c90d8:17''',
    '''
    680 802 770 800
    9bb2ab:3:1 937a81:7 879186:9 84624a:1.5:1 a97055:4.5:3 0d0b17:11:4
    035cc9:8:4 2693b2:12:3 e3aa87:6:1 0c1794:10:4 003c90d8:17''',
    // The second knot.
    '''
    690 824 768 817
    bfb4aa:2 879488:2.5 62716d:2.5 978364:.5 f09058:3 180818:7:3 10a0d8:8:4
    2838c0:11 f04838:19 080850:6:4 003c90d8:16''',
    '''
    694 860 770 851
    40475e:2 40505e:3 97ac96:3 bcaf89:.5 f0a068:19 50101c:5:3 184898:2.5
    a8d8e0:4.5:1 d82c30:9 0a0858:5:4 003c90d8:18''',
    '''
    704 890 770 868
    6d3c39:.5 6d3c39:.5 eea690:.5 eea690:.5 f0a078:9 281048:3 10a0d8:6:3
    88e0d0:12:1 c02430:11 0a0858:7:4 003c90d8:12''',
    '''
    754 889 764 877
    3e4744:.2 3e4744:.2 c4d3c1:.2 c4d3c1:.2 a0aa99:1:1 c4d9bc:1:1 999983:1:1
    443515:3:1 19060b:4 e66c49:2 003c90d8:2''',
  ],
  soft: 2,
);

/// The drop at the bottom left. Cuts run from its round head to the tip of
/// its horn.
final _drop = _Sheet(
  [
    '23 926 23 926 o 0a0608:1 0a0608:1 0a0608:1 0a0608:1 0a0608:1 0a0608:1',
    '''
    44 876 62 978
    302028:3 e05840:12:3 201830:30:4 40a0d0:22:3 f89050:24 0a0608:13''',
    '''
    82 848 104 962 ~3
    302028:3:1 f86850:17 2858b0:30:5 586078:28:4 f0e8a0:9:1 0a0608:26''',
    '''
    150 821 174 916
    c06050:2:1 f0604c:56:1 1c1c3c:13:3 28a0b8:12 0a0608:14:1 f87050:5''',
    '''
    236 826 254 880 ~3
    f06850:2:1 f06850:6 181420:14:3 5078b0:10 0a0608:12:1 f07048:4''',
    '''
    262 750 298 864
    181c38:6:1 e8b888:26:1 34508c:28:4 80b0c0:22 0a0608:30:1 f07048:4''',
    '''
    340 738 362 834
    0a0a12:6:1 d8d0a0:54 34508c:14:3 b07090:5 0a0608:14:1 f0a080:3''',
    '''
    424 714 434 756
    0a0a12:5 d0a888:16:5 b0b0a0:9:4 8078a0:7:3 5058a0:5:3 6080b0:3''',
    '503 622 503 622 101018:1 101018:1 101018:1 101018:1 101018:1 101018:1',
  ],
  soft: 2,
);
