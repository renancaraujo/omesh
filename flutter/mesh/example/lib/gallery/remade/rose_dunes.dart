import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const roseDunesGrain = OMeshGrain(
  amount: 0.034,
  scatter: 1,
  shadows: 0.35,
  midtones: 0.72,
  highlights: 0.1,
);

final GalleryEntry roseDunesEntry = stillLayers(
  'Rose Dunes',
  'Five sheets, from the sky down to the front dune, with rows that follow '
      'the crests, and over them three ribbons of see-through cream light, '
      'two of them with a fine second line.',
  (k) {
    final swell = lerpD(-1, 1, k[0]);
    final light = lerpD(-1, 1, k[1]);
    final dusk = lerpD(-1, 1, k[2]);
    return [
      for (final sheet in const [
        _sky,
        _back,
        _wedge,
        _dune,
        _front,
        _rim,
        _thread,
        _seam,
      ])
        _mesh(sheet, swell: swell, light: light, dusk: dusk),
    ];
  },
  aspect: _width / _height,
  knobs: const [
    Knob('Swell', 0.5),
    Knob('Crest light', 0.5),
    Knob('Dusk', 0.5),
  ],
);

/// The size of the canvas that the sheets are measured on.
const double _width = 992;
const double _height = 1200;

/// Where the sky ends and the dunes begin.
const double _horizon = 540;

const _cream = C(0xfffff4e6);

/// Builds [sheet]. Each of [swell], [light] and [dusk] runs from -1 to 1 and
/// leaves the sheet as it is written at 0.
OMeshRect _mesh(
  _Sheet sheet, {
  required double swell,
  required double light,
  required double dusk,
}) {
  final last = sheet.xs.length - 1;
  return surface(
    cols: sheet.xs.length,
    rows: sheet.rows.length,
    smoothColors: sheet.smooth,
    at: (row, u) {
      final x = _through(sheet.xs, u * last);
      final y = _through(sheet.rows[row].ys, u * last);
      final moved = y + _swell(x, y) * swell + _dusk(y) * dusk;
      return Offset(x / _width, moved / _height);
    },
    color: (row, col, _) => _lit(sheet, row, col, light),
  );
}

/// How far a point moves down at full swell: the dunes rise at the left and
/// sink at the right, most of all halfway down them.
double _swell(double x, double y) {
  final depth = ((y - 420) / (_height - 420)).clamp(0.0, 1.0);
  return -75 * math.sin(math.pi * depth) * math.cos(math.pi * x / _width);
}

/// How far a point moves down at full dusk: the middle of the sky moves, its
/// top and the dunes stay.
double _dusk(double y) =>
    75 * math.sin(math.pi * (y / _horizon).clamp(0.0, 1.0));

/// The color of a vertex. On a crest, more light turns a see-through color more
/// solid and less light turns it fainter. An opaque one goes toward cream with
/// more light, as far as it already stands out from the row below, and toward
/// that row with less.
Color _lit(_Sheet sheet, int row, int col, double light) {
  final color = C(sheet.rows[row].colors[col]);
  if (!sheet.rows[row].crest) return color;
  if (color.a < 1) {
    final alpha = color.a * (1 + (light < 0 ? 0.3 : 0.6) * light);
    return color.withValues(alpha: math.min(1, alpha));
  }
  final below = C(sheet.rows[row + 1].colors[col]);
  if (light < 0) return mix(color, below, -0.25 * light);
  final edge = ((color.g - below.g) * 6).clamp(0.0, 1.0);
  return mix(color, _cream, 0.6 * light * edge);
}

/// A smooth curve through [keys], one apart, at [x].
double _through(List<double> keys, double x) {
  final last = keys.length - 1;
  final i = x.floor().clamp(0, last - 1);
  final f = x - i;
  // Past either end the curve runs on straight.
  double key(int j) {
    if (j < 0) return 2 * keys[0] - keys[1];
    if (j > last) return 2 * keys[last] - keys[last - 1];
    return keys[j];
  }

  final a = key(i - 1);
  final b = key(i);
  final c = key(i + 1);
  final d = key(i + 2);
  return b +
      0.5 * f * (c - a) +
      f * f * (a - 2.5 * b + 2 * c - 0.5 * d) +
      0.5 * f * f * f * (3 * b - a - 3 * c + d);
}

/// One row of a [_Sheet]: its height and its color, opacity first, at each
/// column.
class _Row {
  const _Row(this.ys, this.colors, {this.crest = false});

  final List<double> ys;
  final List<int> colors;

  /// Whether the row runs along a crest and takes its light.
  final bool crest;
}

/// The columns and the rows of one mesh.
class _Sheet {
  const _Sheet({required this.xs, required this.rows, this.smooth = false});

  final List<double> xs;
  final List<_Row> rows;

  /// Whether the colors ease from row to row instead of blending evenly.
  final bool smooth;
}

/// The dark red at the top, one patch wide.
const _sky = _Sheet(
  xs: [-10, 1002],
  rows: [
    _Row(
      [-10, -10],
      [
        // Near black.
        0xff580301, 0xff5a0301,
      ],
    ),
    _Row(
      [60, 60],
      [
        // Dark red.
        0xff670502, 0xff670502,
      ],
    ),
    _Row(
      [120, 120],
      [
        // Deep red.
        0xff7a0908, 0xff7a0a09,
      ],
    ),
    _Row(
      [180, 180],
      [
        // Crimson.
        0xff8d1115, 0xff8e1215,
      ],
    ),
    _Row(
      [240, 240],
      [
        // Light crimson.
        0xffa72229, 0xffa52128,
      ],
    ),
    _Row(
      [290, 290],
      [
        // Red rose.
        0xffb9373f, 0xffb9373f,
      ],
    ),
    _Row(
      [334, 334],
      [
        // Rose.
        0xffc94d56, 0xffc74e57,
      ],
    ),
    _Row(
      [394, 394],
      [
        // Light rose.
        0xffd66e78, 0xffd9727b,
      ],
    ),
  ],
);

/// The pale sky, the far crest and the dune below it.
const _back = _Sheet(
  xs: [-10, 220, 330, 430, 530, 640, 780, 1002],
  rows: [
    _Row(
      [394, 394, 394, 394, 394, 394, 394, 394],
      [
        // The foot of the red sky.
        0xffd66e78, 0xffd76f79, 0xffd76f79, 0xffd77079, 0xffd8707a, 0xffd8717a,
        0xffd8717a, 0xffd9727b,
      ],
    ),
    _Row(
      [454, 454, 454, 454, 454, 454, 454, 454],
      [
        // Pink, warm at the left.
        0xffde7d88, 0xffe68f98, 0xffe7969f, 0xffe998a1, 0xffe998a0, 0xffeb98a1,
        0xffea99a1, 0xffe8979f,
      ],
    ),
    _Row(
      [515.9, 507.7, 503.9, 505.4, 514.6, 524, 530, 523],
      [
        // Pale pink.
        0xffe58586, 0xfff0a1a7, 0xffeea8b0, 0xfff2aebc, 0xfff3b5c1, 0xfff6bdcb,
        0xfff7c0cd, 0xfff5b8c7,
      ],
    ),
    _Row(
      [554.4, 541.1, 535, 537.4, 552.4, 571, 581.5, 567],
      [
        // The palest pink.
        0xffe4827f, 0xfff0a5a2, 0xfff5bbba, 0xfff5bec4, 0xfff5c1cc, 0xfffac8d4,
        0xfff8c8d4, 0xfff7c2cc,
      ],
    ),
    _Row(
      [579.5, 561.3, 553, 556.2, 576.8, 605, 620, 598],
      [
        // Just above the crest.
        0xffe3807b, 0xfff0a29d, 0xfff9c0bf, 0xfff9d4cf, 0xfff9d0d3, 0xfffad1d5,
        0xfffccfce, 0xfffabbc0,
      ],
    ),
    _Row(
      [591.5, 573.3, 565, 568.2, 588.8, 617.5, 632.5, 610.5],
      [
        // The far crest.
        0xffe4817a, 0xfff1a59b, 0xfffacabb, 0xfffcdad0, 0xffffe5de, 0xfffcddd8,
        0xffffceca, 0xfff7b8bb,
      ],
      crest: true,
    ),
    _Row(
      [599.5, 581.3, 573, 576.2, 596.8, 625.5, 640.5, 619],
      [
        // Its shaded side.
        0xffe47f77, 0xffec998e, 0xfff2ada2, 0xfff9beb6, 0xfff6bdbe, 0xfff9c9c8,
        0xfffbc3c2, 0xfff6b2b5,
      ],
    ),
    _Row(
      [618.5, 600.3, 592, 595.2, 615.8, 645, 660, 640],
      [
        // Down the slope.
        0xffe47f76, 0xffe48782, 0xffe7928d, 0xffee9f9c, 0xfff1a8aa, 0xfff4b2b5,
        0xfff6b0a9, 0xfff2a4a8,
      ],
    ),
    _Row(
      [642, 642, 646, 654, 668, 668, 671.9, 678],
      [
        // The dark of the dune.
        0xffe27c70, 0xffe07875, 0xffdf7977, 0xffe58380, 0xffe8908e, 0xfff1a7a6,
        0xfff2a9a3, 0xffe88f91,
      ],
    ),
    _Row(
      [694, 694, 698, 706, 720, 720, 723.9, 730],
      [
        // Lighter again.
        0xffe47f77, 0xffdf7a72, 0xffe27c77, 0xffe58880, 0xffec9c91, 0xffed9d95,
        0xffe37d79, 0xffdd6d6c,
      ],
    ),
    _Row(
      [772.3, 803.2, 827.5, 853.1, 875.2, 886.6, 902.6, 928],
      [
        // Peach haze.
        0xffeda08f, 0xffefa696, 0xfff3b0a0, 0xfff6b7a6, 0xfff9b7a2, 0xffe78675,
        0xffd55d53, 0xffc6403e,
      ],
    ),
  ],
);

/// The cream wedge at the left.
const _wedge = _Sheet(
  xs: [-10, 220, 330, 430],
  rows: [
    _Row(
      [772.3, 803.2, 827.5, 853.1],
      [
        // Peach haze.
        0xffeda08f, 0xffefa696, 0xfff3b0a0, 0xfff6b7a6,
      ],
    ),
    _Row(
      [828, 879, 915.8, 953.2],
      [
        // The top of the wedge.
        0xfffac7b1, 0xfffbd7bf, 0xfffee4c7, 0xfff6b9a1,
      ],
    ),
    _Row(
      [849.5, 901, 938.8, 976.2],
      [
        // Its cream middle.
        0xfffedbc0, 0xfffeeed8, 0xfffee1c6, 0xfffcccae,
      ],
    ),
    _Row(
      [920.1, 924, 950.8, 988.2],
      [
        // Its lower edge.
        0xfffccfb3, 0xfffff0df, 0xfffee3c8, 0xfffcceb0,
      ],
    ),
  ],
);

/// The dune at the right, whose rows start close together at the left and open
/// out like a fan.
const _dune = _Sheet(
  xs: [270, 325, 440, 540, 640, 750, 870, 1002],
  rows: [
    _Row(
      [869.5, 841, 781, 722, 675, 647.6, 639.9, 635],
      [
        // Clear, above the ridge.
        0x00fdd6bc, 0x00f9beac, 0x00f0ac9b, 0x00f0a498, 0x00f2a7a4, 0x00fcc1bc,
        0x00f9b4b6, 0x00f2a8ac,
      ],
    ),
    _Row(
      [902, 873.5, 811, 747.5, 696, 660.6, 650, 645],
      [
        // The ridge.
        0x00fee7ce, 0x66fbcdb6, 0xfff5b5a4, 0xfff5b3a3, 0xfff3b0a4, 0xfff8b7b5,
        0xfff6b1ae, 0xfff0a1a6,
      ],
    ),
    _Row(
      [905, 881.8, 831, 774, 721, 692, 684, 676],
      [
        // Coral at its foot.
        0x00fee8ce, 0xfffcd2ba, 0xfff4b2a2, 0xffef9e93, 0xffeb9790, 0xffea9190,
        0xffea8e8e, 0xffe89091,
      ],
    ),
    _Row(
      [907, 891.5, 861.7, 830.2, 789, 748.8, 727.3, 714.3],
      [
        // Deeper coral.
        0x00fce9cf, 0xfffbdabf, 0xfff8bba7, 0xfff0a195, 0xffe6847c, 0xffe17573,
        0xffdf7171, 0xffdf7776,
      ],
    ),
    _Row(
      [908, 902, 890, 873, 843, 799, 768, 751],
      [
        // The crease.
        0x00fff0d8, 0xfffee2c5, 0xfffdd0b5, 0xfff8b69f, 0xffeb9182, 0xffe3756d,
        0xffdb6564, 0xffda6566,
      ],
    ),
    _Row(
      [913, 916, 906, 886.5, 856, 812, 781, 764],
      [
        // Red under the crease.
        0x00fef1da, 0xfffde4c8, 0xfffed1b6, 0xfff6b299, 0xffe88b7b, 0xffdd6d64,
        0xffd75c5c, 0xffd55a5b,
      ],
    ),
    _Row(
      [918, 924, 913, 895, 870, 832, 806, 792],
      [
        // Deeper red.
        0x00fff0da, 0xfffbdec3, 0xfffcc7ac, 0xfff2a58f, 0xffe78776, 0xffd9665e,
        0xffcf4e50, 0xffcb494c,
      ],
    ),
    _Row(
      [920, 929, 933, 927.8, 908.8, 877.4, 854.9, 839],
      [
        // The darkest red.
        0x00fff2dc, 0xfffddec3, 0xfffab9a2, 0xffee9985, 0xffe47f6f, 0xffd8635a,
        0xffcc4748, 0xffc43e3f,
      ],
    ),
    _Row(
      [926, 937.5, 959.4, 967.6, 961.3, 943.6, 927, 912.6],
      [
        // Red.
        0x00fee9d0, 0xfffee6ca, 0xfff8b7a0, 0xfff1a08a, 0xffe68474, 0xffdb685e,
        0xffcd4c47, 0xffc13a38,
      ],
    ),
    _Row(
      [926, 940, 971, 990, 997, 992, 984, 964],
      [
        // Just above the arc.
        0x00fff2dd, 0xfffde1c6, 0xfffbc1a7, 0xfff4a992, 0xffec8f7d, 0xffe27668,
        0xffd86056, 0xffcb4742,
      ],
    ),
    _Row(
      [931, 946, 984, 1004, 1012.5, 1005.5, 997, 980],
      [
        // The faint arc.
        0x00fbd4b8, 0xfffbc5a8, 0xfffdcfae, 0xfff9b89d, 0xfff19e89, 0xffe78171,
        0xffe06d5d, 0xffd1514a,
      ],
    ),
    _Row(
      [931, 948, 985.6, 1013, 1026, 1021, 1013, 996],
      [
        // Just below it.
        0x00fee6cc, 0xfffdd3b8, 0xfffdcfae, 0xfff9bb9e, 0xfff1a289, 0xffe47e6d,
        0xffdb685a, 0xffd2534b,
      ],
    ),
    _Row(
      [932, 950.9, 994, 1026, 1046, 1061.8, 1078.6, 1096],
      [
        // Coral at the foot.
        0x00fff2dc, 0xfffee5c9, 0xfffdcdb0, 0xfffabc9f, 0xfff1a48a, 0xffec967f,
        0xffe27765, 0xffdd6a59,
      ],
    ),
  ],
);

/// The red dune at the bottom.
const _front = _Sheet(
  xs: [-10, 240, 400, 490, 600, 740, 870, 1002],
  rows: [
    _Row(
      [904.1, 907.5, 961.5, 993.2, 1021, 1042.5, 1054, 1067],
      [
        // Clear, above the crest.
        0x00fccfb3, 0x00fef4e1, 0x00fdd2b2, 0x00fbc7a8, 0x00f5ad91, 0x00ec917c,
        0x00e47967, 0x00da6756,
      ],
    ),
    _Row(
      [914.1, 917.5, 971.5, 1003.2, 1031, 1052.5, 1064, 1077],
      [
        // The near crest.
        0xfffccfb3, 0xfffff5e2, 0xfffed7b5, 0xfffcc8a9, 0xfff8b699, 0xffee967f,
        0xffe27765, 0xffda6759,
      ],
      crest: true,
    ),
    _Row(
      [922, 926.5, 978.5, 1010.5, 1039.5, 1061.5, 1074, 1088],
      [
        // Its shaded side.
        0xfffcba9f, 0xfffcd4b6, 0xfff7b49a, 0xfff5a98f, 0xfff3a58c, 0xffec967f,
        0xffe17664, 0xffdc6958,
      ],
    ),
    _Row(
      [950, 954, 1000, 1028, 1053, 1072, 1088, 1103],
      [
        // Coral.
        0xffeb8770, 0xfff39c83, 0xffea8671, 0xffe98573, 0xffed927a, 0xffeb8b76,
        0xffe27665, 0xffdb6c5c,
      ],
    ),
    _Row(
      [990, 998, 1040, 1064, 1084, 1099, 1112, 1124],
      [
        // Red.
        0xffda5e52, 0xffda6053, 0xffd85953, 0xffda5b55, 0xffda5f55, 0xffe47968,
        0xffe27463, 0xffdf7060,
      ],
    ),
    _Row(
      [1044, 1052, 1086, 1106, 1122, 1132, 1141, 1150],
      [
        // Deep red.
        0xffc33530, 0xffc13530, 0xffc03130, 0xffc63735, 0xffcc443d, 0xffdc5f57,
        0xffe17162, 0xffe27466,
      ],
    ),
    _Row(
      [1112, 1120, 1145, 1158, 1167, 1172, 1177, 1181],
      [
        // The darkest red.
        0xffac1816, 0xffa71311, 0xffa91615, 0xffb01b1b, 0xffba2926, 0xffce4743,
        0xffdc6058, 0xffe16c62,
      ],
    ),
    _Row(
      [1212, 1212, 1212, 1212, 1212, 1212, 1212, 1212],
      [
        // Below the edge.
        0xffa51411, 0xffa10d0a, 0xff9e0c08, 0xffa5110f, 0xffb31f1d, 0xffc63d39,
        0xffd95a53, 0xffdd675e,
      ],
    ),
  ],
  smooth: true,
);

/// The light on the far crest, and a veil above it that narrows into the line.
const _rim = _Sheet(
  xs: [170, 250, 330, 410, 490, 590, 740],
  rows: [
    _Row(
      [490, 494, 506, 528, 558, 594, 622],
      [
        // Clear, above the veil.
        0x00f6b4ac, 0x00f8bfb0, 0x00fbd2bb, 0x00fde2d0, 0x00fff0e4, 0x00fff0e6,
        0x00fde0da,
      ],
    ),
    _Row(
      [526, 530, 540, 554, 570, 601, 628],
      [
        // The veil.
        0x00f6b4ac, 0x4cf8bfb0, 0x54fbd2bb, 0x42fde2d0, 0x1ffff0e4, 0x0dfff0e6,
        0x00fde0da,
      ],
    ),
    _Row(
      [572, 562, 558, 561.5, 573, 602.5, 629],
      [
        // The gap under it.
        0x00f6b4ac, 0x08f8bfb0, 0x0dfbd2bb, 0x1afde2d0, 0x29fff0e4, 0x1ffff0e6,
        0x00fde0da,
      ],
    ),
    _Row(
      [580, 571.5, 565, 566.5, 577.5, 606.5, 632.2],
      [
        // The far crest.
        0x00f6b4ac, 0x57f8bfb0, 0x73fbd2bb, 0x8cfde2d0, 0x80fff0e4, 0x61fff0e6,
        0x00fde0da,
      ],
      crest: true,
    ),
    _Row(
      [583.5, 575, 568.3, 569.8, 581, 610, 636],
      [
        // Clear, below the line.
        0x00f6b4ac, 0x00f8bfb0, 0x00fbd2bb, 0x00fde2d0, 0x00fff0e4, 0x00fff0e6,
        0x00fde0da,
      ],
    ),
  ],
);

/// Two thin lines where the fan of the right dune begins, which close into one
/// along the crease.
const _thread = _Sheet(
  xs: [235, 325, 400, 470, 560, 680, 830, 1002],
  rows: [
    _Row(
      [908, 891, 885.5, 876, 858, 820, 768, 739],
      [
        // Clear, above both.
        0x00fff4e0, 0x00ffeed4, 0x00ffe2c6, 0x00fdd2b0, 0x00fbc3a5, 0x00f5a78f,
        0x00ee8f7c, 0x00e98684,
      ],
    ),
    _Row(
      [913, 896.5, 891, 882, 866, 830, 779, 749.5],
      [
        // The upper line.
        0x00fff4e0, 0x6bffeed4, 0x66ffe2c6, 0x57fdd2b0, 0x33fbc3a5, 0x1af5a78f,
        0x1aee8f7c, 0x17e98684,
      ],
      crest: true,
    ),
    _Row(
      [913, 907, 900.5, 891, 875, 836.5, 783, 752],
      [
        // The gap between them.
        0x00fff4e0, 0x14ffeed4, 0x05ffe2c6, 0x05fdd2b0, 0x0afbc3a5, 0x14f5a78f,
        0x14ee8f7c, 0x0de98684,
      ],
    ),
    _Row(
      [913, 917.5, 910, 900, 882, 842, 786, 754],
      [
        // The lower line.
        0x00fff4e0, 0x99ffeed4, 0x9effe2c6, 0x8cfdd2b0, 0x4cfbc3a5, 0x1af5a78f,
        0x0aee8f7c, 0x05e98684,
      ],
      crest: true,
    ),
    _Row(
      [917, 921.5, 914, 904, 887, 848, 792, 760],
      [
        // Clear, below both.
        0x00fff4e0, 0x00ffeed4, 0x00ffe2c6, 0x00fdd2b0, 0x00fbc3a5, 0x00f5a78f,
        0x00ee8f7c, 0x00e98684,
      ],
    ),
  ],
);

/// The light on the near crest, with a dimmer line just under it.
const _seam = _Sheet(
  xs: [230, 310, 400, 490, 590, 700, 830, 960],
  rows: [
    _Row(
      [910, 930.5, 965, 995.2, 1021, 1035, 1033.5, 1028],
      [
        // Clear, above both.
        0x00fff6e4, 0x00fff0d8, 0x00fee0c0, 0x00fccdaa, 0x00f8bb9f, 0x00f4aa8f,
        0x00ee9681, 0x00e88a78,
      ],
    ),
    _Row(
      [917, 937.5, 972, 1003.2, 1030, 1049, 1053.5, 1052],
      [
        // The near crest.
        0x00fff6e4, 0x80fff0d8, 0x8cfee0c0, 0x80fccdaa, 0x66f8bb9f, 0x3df4aa8f,
        0x1fee9681, 0x00e88a78,
      ],
      crest: true,
    ),
    _Row(
      [918, 940.5, 976.5, 1008.2, 1035, 1055, 1061.5, 1061],
      [
        // The gap under it.
        0x00fff6e4, 0x0dfff0d8, 0x08fee0c0, 0x08fccdaa, 0x0ff8bb9f, 0x1ff4aa8f,
        0x1aee9681, 0x00e88a78,
      ],
    ),
    _Row(
      [919, 945.5, 983, 1014.2, 1040, 1061, 1070.5, 1072],
      [
        // The second line.
        0x00fff6e4, 0x1afff0d8, 0x33fee0c0, 0x3dfccdaa, 0x33f8bb9f, 0x29f4aa8f,
        0x1aee9681, 0x00e88a78,
      ],
      crest: true,
    ),
    _Row(
      [921, 949.5, 987, 1018.2, 1045, 1069, 1081.5, 1084],
      [
        // Clear, below both.
        0x00fff6e4, 0x00fff0d8, 0x00fee0c0, 0x00fccdaa, 0x00f8bb9f, 0x00f4aa8f,
        0x00ee9681, 0x00e88a78,
      ],
    ),
  ],
);
