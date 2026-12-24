import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const synapseGrain = OMeshGrain(
  amount: 0.025,
  scatter: 0.6,
  shadows: 1,
  midtones: 0.75,
  highlights: 0.2,
);

final GalleryEntry synapseEntry = stillLayers(
  'Synapse',
  'Two filaments of light, each a mesh whose rows follow it: they pinch '
      'into the core and fan out at both ends. Four small see-through meshes '
      'add the corner glow, a blue tongue, a split and a thin line.',
  (k) {
    OMeshRect sheet(
      List<List<_Dot>> cuts, {
      double start = 1,
      double end = 1,
      double strength = 1,
    }) =>
        _sheet(
          cuts,
          (p) => _pull(p, bend: k[0], gap: k[1]),
          start: start,
          end: end,
          strength: strength,
        );

    return [
      _sheet(_ground, (p) => p, clear: false),
      sheet(_upper),
      sheet(_middle),
      sheet(_tongue, start: 0, end: 0),
      sheet(_shore, end: 0),
      sheet(_split, start: 0, end: 0),
      sheet(_thread, start: 0, end: 0, strength: 0.65),
    ];
  },
  knobs: const [
    Knob('Bend', 0, min: -1),
    Knob('Gap', 0, min: -1),
  ],
  aspect: _width / _height,
);

/// The board the meshes are laid out on.
const _width = 816.0;
const _height = 1456.0;

/// A place on the board and the color there.
typedef _Dot = (double x, double y, Color color);

/// Moves a point of the picture. [bend] sways the middle of the picture
/// sideways in a wave down its height; [gap] pushes the two filaments apart,
/// or together below 0. Bend leaves the left and right edges in place, gap
/// the top and bottom ones.
Offset _pull(Offset p, {required double bend, required double gap}) {
  final inside = math.sin(math.pi * p.dx.clamp(0.0, 1.0));
  final wave = math.sin(tau * 0.9 * p.dy);
  final side = (p.dy - 0.2 - 0.3 * p.dx) / 0.2;
  final held = smooth(p.dy / 0.3) * smooth((1 - p.dy) / 0.4);
  return Offset(
    p.dx + 0.07 * bend * inside * wave,
    p.dy + 0.07 * gap * held * side / math.sqrt(1 + side * side),
  );
}

/// A mesh through [cuts], each a line of dots across the light. Its rows run
/// from cut to cut as smooth curves, moved by [pull].
///
/// A [clear] mesh is see-through along its first and last row. [start] and
/// [end] are how opaque its first and last cut are, and [strength] how
/// opaque the rest is.
OMeshRect _sheet(
  List<List<_Dot>> cuts,
  Offset Function(Offset p) pull, {
  bool clear = true,
  double start = 1,
  double end = 1,
  double strength = 1,
}) {
  final rows = cuts.first.length;
  final cols = cuts.length;
  Offset place(int row, int col) {
    final (x, y, _) = cuts[col][row];
    return Offset(x / _width, y / _height);
  }

  // Cuts are as far apart along a row as they are in the middle of the mesh,
  // so a long gap does not throw a curve wide of the short one before it.
  final us = [0.0];
  for (var col = 1; col < cols; col++) {
    final step = place(rows ~/ 2, col) - place(rows ~/ 2, col - 1);
    us.add(us.last + step.distance);
  }
  final length = us.last;
  for (var col = 0; col < cols; col++) {
    us[col] /= length;
  }

  return surface(
    cols: cols,
    rows: rows,
    us: us,
    space: OMeshColorSpace.linear,
    at: (row, u) => _through((col) => pull(place(row, col)), us, u),
    color: (row, col, _) {
      final rim = clear && (row == 0 || row == rows - 1);
      final along = col == 0
          ? start
          : col == cols - 1
              ? end
              : 1;
      return fade(cuts[col][row].$3, rim ? 0 : strength * along);
    },
  );
}

/// The point at [u] on a smooth curve through the points [p], one for each
/// of [us].
Offset _through(Offset Function(int i) p, List<double> us, double u) {
  final last = us.length - 1;
  var i = 0;
  while (i < last - 1 && u >= us[i + 1]) {
    i++;
  }
  // The direction of the curve at a point: from the one before it to the one
  // after it.
  Offset along(int i) {
    final before = math.max(i - 1, 0);
    final after = math.min(i + 1, last);
    return (p(after) - p(before)) / (us[after] - us[before]);
  }

  final gap = us[i + 1] - us[i];
  final t = (u - us[i]) / gap;
  final s = 1 - t;
  return p(i) * (s * s * (1 + 2 * t)) +
      p(i + 1) * (t * t * (1 + 2 * s)) +
      along(i) * (gap * t * s * s) -
      along(i + 1) * (gap * t * t * s);
}

/// The ground, one line of dots down the picture after another.
const _ground = <List<_Dot>>[
  [
    (-20, -30, C(0xff010101)),
    (-20, 200, C(0xff000000)),
    (-20, 480, C(0xff0e0202)),
    (-20, 650, C(0xff10020e)),
    (-20, 820, C(0xff130215)),
    (-20, 1000, C(0xff080111)),
    (-20, 1160, C(0xff0c0159)),
    (-20, 1310, C(0xff3f18b4)),
    (-20, 1486, C(0xff5b2b8f)),
  ],
  [
    (150, -30, C(0xff060000)),
    (150, 200, C(0xff000000)),
    (150, 480, C(0xff060000)),
    (150, 650, C(0xff0c0310)),
    (150, 820, C(0xff150216)),
    (150, 1000, C(0xff0e0314)),
    (150, 1160, C(0xff0c0360)),
    (150, 1310, C(0xff140750)),
    (150, 1486, C(0xff0d0030)),
  ],
  [
    (320, -30, C(0xff100118)),
    (320, 200, C(0xff030108)),
    (320, 480, C(0xff010104)),
    (320, 650, C(0xff040128)),
    (320, 820, C(0xff1c0512)),
    (320, 1000, C(0xff1f032b)),
    (320, 1160, C(0xff150236)),
    (320, 1310, C(0xff0d0118)),
    (320, 1486, C(0xff020107)),
  ],
  [
    (490, -30, C(0xff000027)),
    (490, 200, C(0xff100440)),
    (490, 480, C(0xff030116)),
    (490, 650, C(0xff020122)),
    (490, 820, C(0xff0c0144)),
    (490, 1000, C(0xff2a0628)),
    (490, 1160, C(0xff150316)),
    (490, 1310, C(0xff040000)),
    (490, 1486, C(0xff000000)),
  ],
  [
    (660, -30, C(0xff000002)),
    (660, 200, C(0xff02000a)),
    (660, 480, C(0xff08012a)),
    (660, 650, C(0xff04022e)),
    (660, 820, C(0xff100140)),
    (660, 1000, C(0xff2a0428)),
    (660, 1160, C(0xff120308)),
    (660, 1310, C(0xff000000)),
    (660, 1486, C(0xff000000)),
  ],
  [
    (840, -30, C(0xff000000)),
    (840, 200, C(0xff000000)),
    (840, 480, C(0xff0a0020)),
    (840, 650, C(0xff050350)),
    (840, 820, C(0xff050039)),
    (840, 1000, C(0xff1d013d)),
    (840, 1160, C(0xff1c0215)),
    (840, 1310, C(0xff020001)),
    (840, 1486, C(0xff010101)),
  ],
];

/// The upper filament, from the top edge down to the right one.
const _upper = <List<_Dot>>[
  [
    (640, -40, C(0xff010005)),
    (545, -40, C(0xff020015)),
    (425, -40, C(0xff110148)),
    (340, -30, C(0xff2d0155)),
    (280, -30, C(0xff24021a)),
    (225, -30, C(0xff190208)),
    (200, -30, C(0xff130306)),
    (165, -30, C(0xff0a0200)),
    (100, -30, C(0xff020001)),
  ],
  [
    (685, 35, C(0xff000000)),
    (568, 40, C(0xff01000e)),
    (438, 45, C(0xff0e0146)),
    (365, 74, C(0xff2e0252)),
    (325, 86, C(0xff380833)),
    (311, 94, C(0xff3b0647)),
    (299, 104, C(0xff1a021d)),
    (270, 130, C(0xff040205)),
    (200, 190, C(0xff000000)),
  ],
  [
    (700, 70, C(0xff000000)),
    (580, 75, C(0xff010010)),
    (452, 80, C(0xff0f0143)),
    (368, 111.6, C(0xff29023c)),
    (354.5, 127.6, C(0xff55097b)),
    (350, 133, C(0xff4f0a87)),
    (345.5, 138.4, C(0xff2c014c)),
    (329.4, 157.5, C(0xff050213)),
    (276.1, 221.1, C(0xff000000)),
  ],
  [
    (712, 105, C(0xff000000)),
    (592, 108, C(0xff01000f)),
    (470, 112, C(0xff100240)),
    (398.1, 148.5, C(0xff290334)),
    (391, 156.2, C(0xff4a16c6)),
    (387.7, 159.3, C(0xff7a36f8)),
    (384.6, 162.6, C(0xff3c0693)),
    (367.5, 180.1, C(0xff050224)),
    (307.1, 242.7, C(0xff000000)),
  ],
  [
    (722, 135, C(0xff000000)),
    (604, 135, C(0xff010011)),
    (484, 135, C(0xff120241)),
    (427.7, 173.1, C(0xff2c0439)),
    (420, 182, C(0xff4211aa)),
    (417.3, 184.6, C(0xff8a50ff)),
    (414.6, 187.6, C(0xff4f109f)),
    (398.3, 205.8, C(0xff0f0032)),
    (340, 270.5, C(0xff010103)),
  ],
  [
    (732, 165, C(0xff000000)),
    (614, 163, C(0xff010013)),
    (500, 165, C(0xff130144)),
    (464.8, 196.9, C(0xff29014a)),
    (453.7, 207, C(0xff340a8b)),
    (447.5, 211.5, C(0xff4727ef)),
    (440.5, 217.5, C(0xff3c0982)),
    (423.2, 234.4, C(0xff1c003b)),
    (361.5, 290, C(0xff010103)),
  ],
  [
    (740, 193, C(0xff000002)),
    (626, 190, C(0xff020015)),
    (538, 221, C(0xff17014c)),
    (506, 236, C(0xff260060)),
    (485, 242, C(0xff290a91)),
    (463, 249, C(0xff3c12b2)),
    (449, 253, C(0xff33086d)),
    (433, 258, C(0xff19003f)),
    (371, 314, C(0xff010103)),
  ],
  [
    (747, 215, C(0xff000002)),
    (632, 212, C(0xff00011c)),
    (552, 250, C(0xff1e024d)),
    (525, 267, C(0xff2b0362)),
    (506, 277, C(0xff2a0d9a)),
    (486, 288, C(0xff3d24dc)),
    (474, 295, C(0xff2a0a90)),
    (456, 305, C(0xff0c013f)),
    (385, 341, C(0xff000004)),
  ],
  [
    (754, 238, C(0xff000002)),
    (640, 234, C(0xff01021d)),
    (568, 272, C(0xff1f014b)),
    (541, 293, C(0xff2b0264)),
    (523, 304, C(0xff3014b2)),
    (513, 311, C(0xff724fff)),
    (502.5, 318, C(0xff4219b2)),
    (484, 330, C(0xff12014e)),
    (415, 372, C(0xff02020a)),
  ],
  [
    (760, 262, C(0xff010005)),
    (648, 256, C(0xff01001f)),
    (580, 300, C(0xff210250)),
    (550, 323, C(0xff29067c)),
    (538, 331, C(0xff4d23da)),
    (531, 335, C(0xffdbb2fe)),
    (523.5, 338.8, C(0xff854af1)),
    (508, 347, C(0xff250677)),
    (434, 389, C(0xff01010b)),
  ],
  [
    (768, 290, C(0xff000009)),
    (658, 285, C(0xff000021)),
    (598, 337, C(0xff230253)),
    (565, 371, C(0xff3b1ac1)),
    (555, 376.5, C(0xff9e6afb)),
    (548.5, 380, C(0xfff9e0fe)),
    (541, 383.5, C(0xffa344cf)),
    (528, 389.5, C(0xff3b0a77)),
    (449, 428, C(0xff010011)),
  ],
  [
    (775, 315, C(0xff02020a)),
    (668, 315, C(0xff050124)),
    (614, 375, C(0xff2f015f)),
    (590, 397, C(0xff3c19b9)),
    (576, 404.5, C(0xffa066fd)),
    (565, 410.5, C(0xfff6e2fd)),
    (555, 416, C(0xff9645e3)),
    (542, 423, C(0xff3b0571)),
    (466, 465, C(0xff00001d)),
  ],
  [
    (785, 335, C(0xff02020a)),
    (685, 345, C(0xff0a0022)),
    (640, 406, C(0xff370476)),
    (612, 422, C(0xff4e1fc1)),
    (595, 434, C(0xffb765f9)),
    (579, 444, C(0xffe4c0fe)),
    (565, 452, C(0xff774afc)),
    (550, 461, C(0xff2e0779)),
    (474, 506, C(0xff010221)),
  ],
  [
    (800, 352, C(0xff01000a)),
    (715, 375, C(0xff0e0223)),
    (688, 424, C(0xff300277)),
    (657, 450, C(0xff5b15c1)),
    (633, 472, C(0xff8225c4)),
    (606, 497, C(0xff8856fc)),
    (590, 510, C(0xff3a2aee)),
    (569, 527, C(0xff060268)),
    (487, 575, C(0xff010221)),
  ],
  [
    (815, 366, C(0xff02000d)),
    (757, 405, C(0xff160221)),
    (744, 440, C(0xff2b0063)),
    (736, 464, C(0xff4509a0)),
    (720, 489, C(0xff370271)),
    (658, 547, C(0xff3817d4)),
    (637, 562, C(0xff1f10c4)),
    (616, 584, C(0xff00026b)),
    (540, 660, C(0xff010221)),
  ],
  [
    (850, 385, C(0xff040112)),
    (846, 428, C(0xff10001e)),
    (842, 452, C(0xff25023e)),
    (840, 476, C(0xff350278)),
    (838, 508, C(0xff240169)),
    (838, 625, C(0xff0d0171)),
    (838, 690, C(0xff040256)),
    (838, 755, C(0xff04003d)),
    (838, 820, C(0xff050039)),
  ],
];

/// The middle filament, from the left edge to the right one.
const _middle = <List<_Dot>>[
  [
    (-20, 512, C(0xff0f0106)),
    (-20, 567, C(0xff13011b)),
    (-20, 602, C(0xff2a052d)),
    (-20, 623, C(0xff360672)),
    (-20, 648, C(0xff300648)),
    (-20, 671, C(0xff290650)),
    (-20, 740, C(0xff200120)),
    (-20, 777, C(0xff19011b)),
    (-20, 807, C(0xff160117)),
    (-20, 865, C(0xff0d010d)),
    (-20, 950, C(0xff08000d)),
  ],
  [
    (50, 527, C(0xff100105)),
    (50, 582, C(0xff1c0228)),
    (50, 614, C(0xff3a0636)),
    (50, 632, C(0xff480896)),
    (50, 650, C(0xff400a50)),
    (50, 668, C(0xff400c6c)),
    (50, 712, C(0xff380736)),
    (50, 742, C(0xff26022e)),
    (50, 780, C(0xff1b0421)),
    (50, 835, C(0xff100213)),
    (40, 925, C(0xff08010a)),
  ],
  [
    (113.5, 525.1, C(0xff0b0203)),
    (111.6, 580, C(0xff190313)),
    (110.6, 609, C(0xff44094c)),
    (110.1, 622, C(0xff591174)),
    (108, 639, C(0xff701f80)),
    (107, 655, C(0xff5a1888)),
    (107.8, 688, C(0xff651762)),
    (107, 709.9, C(0xff390543)),
    (105, 752, C(0xff20042a)),
    (100, 815, C(0xff150218)),
    (75, 915, C(0xff0c020b)),
  ],
  [
    (193.7, 554.6, C(0xff0d0101)),
    (175, 600.9, C(0xff2a0317)),
    (165.2, 625, C(0xff480c60)),
    (160.4, 637.1, C(0xff89269e)),
    (157, 645.4, C(0xff912d84)),
    (153.6, 653.8, C(0xff862886)),
    (147.3, 669.5, C(0xff832485)),
    (139.4, 689, C(0xff581069)),
    (145, 738, C(0xff26032b)),
    (135, 803, C(0xff190318)),
    (95, 910, C(0xff0d020c)),
  ],
  [
    (229.5, 578.4, C(0xff120205)),
    (204.5, 621.7, C(0xff37062f)),
    (193, 641.6, C(0xff65166c)),
    (188.5, 649.4, C(0xffb5438e)),
    (187, 652, C(0xffca559c)),
    (184.5, 656.3, C(0xffce54a4)),
    (179, 665.9, C(0xffa03297)),
    (169.5, 682.3, C(0xff5b1480)),
    (175, 732, C(0xff2f0533)),
    (160, 800, C(0xff1b0319)),
    (115, 910, C(0xff0d020d)),
  ],
  [
    (244, 592, C(0xff240520)),
    (234.4, 643.2, C(0xff440a7d)),
    (222.4, 661.6, C(0xff7c2398)),
    (219.2, 666.6, C(0xffd971c4)),
    (218.1, 668.3, C(0xfff89edb)),
    (215.9, 671.7, C(0xffe979ca)),
    (210.5, 680.1, C(0xff8533da)),
    (200.7, 695.2, C(0xff4a0f7b)),
    (200, 737, C(0xff360836)),
    (183, 803, C(0xff1b0217)),
    (135, 912, C(0xff0d010d)),
  ],
  [
    (263, 598, C(0xff220140)),
    (263, 658, C(0xff5215b8)),
    (253.5, 676.7, C(0xff7720b4)),
    (249, 684.5, C(0xffd157ec)),
    (247.5, 687.1, C(0xffd561f0)),
    (245.8, 690.2, C(0xffe06dfd)),
    (242.5, 695.8, C(0xff7d28cf)),
    (234.5, 709.7, C(0xff4f0d77)),
    (218, 748, C(0xff3e0d32)),
    (200, 808, C(0xff1b0217)),
    (152, 915, C(0xff0d030c)),
  ],
  [
    (279, 608, C(0xff180240)),
    (285, 673, C(0xff4a1ae2)),
    (284.6, 693.5, C(0xffa052fc)),
    (281.7, 697.3, C(0xff6a3ad8)),
    (278, 702, C(0xff6a3ad8)),
    (274.6, 706.3, C(0xff6a3ad8)),
    (271.2, 710.7, C(0xff982fcf)),
    (262, 722.5, C(0xff5d107c)),
    (240, 757, C(0xff4d1136)),
    (222, 815, C(0xff200419)),
    (168, 920, C(0xff0e020c)),
  ],
  [
    (348, 628, C(0xff1a0258)),
    (316, 690, C(0xff250594)),
    (303.8, 702.3, C(0xff7c38f8)),
    (298.2, 709, C(0xffce9dfb)),
    (295, 712.9, C(0xfff0d8ff)),
    (291.4, 717.1, C(0xffe098fe)),
    (286.3, 723.2, C(0xff923adc)),
    (276, 735.4, C(0xff6d1a89)),
    (257, 762, C(0xff611941)),
    (235, 818, C(0xff200518)),
    (178, 923, C(0xff0f030f)),
  ],
  [
    (410, 676, C(0xff0c0048)),
    (355.5, 735, C(0xff270884)),
    (347.8, 742.6, C(0xff4911a6)),
    (342, 748.1, C(0xffb248ed)),
    (337, 753, C(0xffffffff)),
    (332, 757.9, C(0xfff6ddfe)),
    (323.3, 766.2, C(0xffdc8df1)),
    (314, 775.2, C(0xffc763c3)),
    (303.2, 785.6, C(0xffa43a69)),
    (276, 824, C(0xff2e071a)),
    (212, 932, C(0xff0f0112)),
  ],
  [
    (438, 702, C(0xff05003a)),
    (378, 759, C(0xff2f14ab)),
    (369.7, 766.9, C(0xff6a38f1)),
    (363.5, 773.4, C(0xffd6b5fd)),
    (359.3, 777.7, C(0xfffbeeff)),
    (354.4, 782.8, C(0xffebb9fb)),
    (347.5, 789.9, C(0xffd090f8)),
    (339.2, 798.6, C(0xffa942b7)),
    (330.8, 807.2, C(0xff8e2e79)),
    (308, 836, C(0xff390a24)),
    (245, 940, C(0xff130417)),
  ],
  [
    (474, 736, C(0xff070053)),
    (420, 795, C(0xff4918be)),
    (408.5, 804.4, C(0xff7c2bdb)),
    (398.4, 812.6, C(0xffb96ffe)),
    (392.2, 817.6, C(0xffd9abff)),
    (386.8, 822, C(0xffcf8df7)),
    (380.6, 827.1, C(0xff9a34b7)),
    (372.8, 833.4, C(0xff882483)),
    (365, 839.7, C(0xff832861)),
    (342.5, 857.9, C(0xff400a2a)),
    (286, 950, C(0xff18011b)),
  ],
  [
    (480, 757, C(0xff080065)),
    (463, 815, C(0xff3b087d)),
    (442.3, 844.2, C(0xff9134da)),
    (433.9, 852.8, C(0xffba8afe)),
    (427.7, 859.3, C(0xffe0b7fe)),
    (422.8, 864.3, C(0xffe591f5)),
    (418.7, 868.6, C(0xffd466c9)),
    (413.8, 873.7, C(0xffb13f96)),
    (407.5, 880.1, C(0xff7c2266)),
    (388.8, 899.6, C(0xff3d0b36)),
    (328, 978, C(0xff20052a)),
  ],
  [
    (498, 765, C(0xff0b0060)),
    (479, 826, C(0xff3e097b)),
    (462.1, 852.3, C(0xff7f23ba)),
    (456.5, 862.9, C(0xffba7cfc)),
    (450.9, 873.5, C(0xffdeaff9)),
    (446.2, 882.3, C(0xffeb9cfa)),
    (442.4, 889.4, C(0xffc662cf)),
    (439.6, 894.7, C(0xffa339a4)),
    (435.9, 901.7, C(0xff852888)),
    (423.2, 925.6, C(0xff3c0947)),
    (379, 1012, C(0xff2c0242)),
  ],
  [
    (515, 768, C(0xff0d0156)),
    (500, 830, C(0xff3a0772)),
    (495, 862, C(0xff781ba6)),
    (491, 878, C(0xffcb77ee)),
    (489, 889, C(0xffeab5f8)),
    (486, 902, C(0xffbe8efc)),
    (484, 907, C(0xffa67efe)),
    (482, 914, C(0xff865def)),
    (479, 924, C(0xff5a28c0)),
    (466, 972, C(0xff330984)),
    (440, 1060, C(0xff490e3a)),
  ],
  [
    (535, 768, C(0xff0d0146)),
    (528, 835, C(0xff360669)),
    (526, 868, C(0xff72199a)),
    (524, 882, C(0xffba42cc)),
    (523, 893, C(0xffe67fe1)),
    (522, 908, C(0xffc46ddf)),
    (520, 930, C(0xff683dd8)),
    (520, 944, C(0xff572fd5)),
    (520, 957, C(0xff4a26d0)),
    (515, 1004, C(0xff711d86)),
    (510, 1072, C(0xff2c0724)),
  ],
  [
    (565, 770, C(0xff10013b)),
    (562, 830, C(0xff2d0357)),
    (560, 858, C(0xff4d0c77)),
    (557, 872, C(0xff761c9c)),
    (556, 884, C(0xffb03ac9)),
    (555, 905, C(0xffb342bb)),
    (554, 935, C(0xff7229b4)),
    (556, 977, C(0xff5927d1)),
    (556, 989.5, C(0xff7b33df)),
    (553, 1020, C(0xff62167b)),
    (550, 1070, C(0xff280624)),
  ],
  [
    (610, 770, C(0xff0d002e)),
    (606, 815, C(0xff1f0145)),
    (602, 845, C(0xff390767)),
    (600, 862, C(0xff540f91)),
    (600, 885, C(0xff681cb1)),
    (600, 915, C(0xff6a1b9a)),
    (601, 950, C(0xff541295)),
    (603, 998, C(0xff561fd3)),
    (603, 1010.5, C(0xff6e20b6)),
    (599, 1037, C(0xff4c0b67)),
    (594, 1090, C(0xff1e041d)),
  ],
  [
    (680, 760, C(0xff0a022c)),
    (678, 800, C(0xff10013c)),
    (676, 835, C(0xff1b005e)),
    (675, 865, C(0xff1c037e)),
    (675, 900, C(0xff250688)),
    (676, 940, C(0xff300475)),
    (678, 985, C(0xff2d047d)),
    (682, 1034, C(0xff4212b9)),
    (682, 1047, C(0xff4b15a2)),
    (678, 1074, C(0xff380543)),
    (670, 1135, C(0xff190310)),
  ],
  [
    (755, 750, C(0xff06033a)),
    (753, 800, C(0xff060141)),
    (752, 840, C(0xff080248)),
    (751, 880, C(0xff110248)),
    (750, 930, C(0xff1a0048)),
    (750, 980, C(0xff220256)),
    (750, 1030, C(0xff25026a)),
    (750, 1076, C(0xff3a086d)),
    (750, 1089, C(0xff410958)),
    (748, 1120, C(0xff260428)),
    (745, 1190, C(0xff120304)),
  ],
  [
    (840, 750, C(0xff060040)),
    (840, 800, C(0xff02013c)),
    (840, 850, C(0xff070036)),
    (840, 900, C(0xff0a0035)),
    (840, 950, C(0xff150039)),
    (840, 1000, C(0xff1d013d)),
    (840, 1040, C(0xff240240)),
    (840, 1079, C(0xff33053f)),
    (840, 1092, C(0xff370638)),
    (840, 1125, C(0xff26041b)),
    (840, 1200, C(0xff100202)),
  ],
];

/// The middle filament where it splits in two around a sliver of blue.
const _split = <List<_Dot>>[
  [
    (241, 676.5, C(0xfff088c8)),
    (238.5, 681, C(0xfff088c8)),
    (237.5, 682.5, C(0xffe07cd8)),
    (236.5, 684, C(0xfff088c8)),
    (234, 688, C(0xfff088c8)),
  ],
  [
    (263, 685.5, C(0xffdc78e0)),
    (260.5, 690, C(0xffdc78e0)),
    (258, 693, C(0xffb06ce6)),
    (256, 696, C(0xffe884d4)),
    (253, 700, C(0xffe884d4)),
  ],
  [
    (286, 693, C(0xffc890fc)),
    (282, 698, C(0xffc890fc)),
    (278.5, 702.5, C(0xff9c7cf4)),
    (275, 707, C(0xffdc84e4)),
    (271, 712, C(0xffdc84e4)),
  ],
  [
    (305, 710, C(0xffe0b8ff)),
    (300.5, 713.5, C(0xffe0b8ff)),
    (297, 717, C(0xffc8a8ff)),
    (293, 720.5, C(0xffdca4f6)),
    (289, 724.5, C(0xffdca4f6)),
  ],
  [
    (319, 725, C(0xffffffff)),
    (315, 729, C(0xffffffff)),
    (311.5, 732, C(0xfff0d8ff)),
    (308, 735, C(0xfff0d0ff)),
    (304, 739, C(0xfff0d0ff)),
  ],
];

/// The thin line under the middle filament.
const _thread = <List<_Dot>>[
  [
    (439.1, 876.6, C(0xffcd5ec6)),
    (434, 884, C(0xffcd5ec6)),
    (428.9, 891.4, C(0xffcd5ec6)),
  ],
  [
    (485.1, 920.6, C(0xff8a38b4)),
    (480, 928, C(0xff8a38b4)),
    (474.9, 935.4, C(0xff8a38b4)),
  ],
  [
    (527, 956.8, C(0xff7638d6)),
    (523, 962.5, C(0xff7638d6)),
    (519, 968.2, C(0xff7638d6)),
  ],
  [
    (601.4, 1003.6, C(0xff7c30d0)),
    (598, 1008.5, C(0xff7c30d0)),
    (594.6, 1013.4, C(0xff7c30d0)),
  ],
  [
    (663.4, 1028.6, C(0xff6222b4)),
    (660, 1033.5, C(0xff6222b4)),
    (656.6, 1038.4, C(0xff6222b4)),
  ],
  [
    (738.4, 1078.1, C(0xff440b68)),
    (735, 1083, C(0xff440b68)),
    (731.6, 1087.9, C(0xff440b68)),
  ],
];

/// The blue tongue that leaves the middle filament for the right.
const _tongue = <List<_Dot>>[
  [
    (332, 732, C(0xff7821c1)),
    (343, 750, C(0xffbb55f5)),
    (354, 767, C(0xffe9c6fe)),
    (368, 785, C(0xffe2b5fe)),
    (382, 806, C(0xffdca4fd)),
  ],
  [
    (387, 734, C(0xff150368)),
    (385, 757, C(0xff2810a0)),
    (385, 774, C(0xff5636f6)),
    (392, 787, C(0xff6430ee)),
    (401, 804, C(0xff8a3aec)),
  ],
  [
    (434, 726, C(0xff0d0155)),
    (432, 757, C(0xff0d0785)),
    (432, 778, C(0xff2013b8)),
    (436, 793, C(0xff3111aa)),
    (441, 812, C(0xff4c0f97)),
  ],
  [
    (560, 722, C(0xff050029)),
    (560, 760, C(0xff0e013b)),
    (560, 784, C(0xff13013f)),
    (560, 804, C(0xff1b0048)),
    (560, 826, C(0xff290355)),
  ],
];

/// The glow in the lower left corner and the edge it lies on, which rises
/// to a dim hump under the middle filament.
const _shore = <List<_Dot>>[
  [
    (-118, 1382, C(0xff5722b8)),
    (-50, 1450, C(0xff4420c4)),
    (-29, 1471, C(0xff38228c)),
    (-15, 1485, C(0xff4a1c78)),
    (2, 1502, C(0xff2a0a52)),
    (26, 1526, C(0xff14033c)),
    (63, 1563, C(0xff090023)),
  ],
  [
    (-57, 1309, C(0xff3a12a2)),
    (13, 1379, C(0xff7026ca)),
    (35, 1401, C(0xff8e32b4)),
    (47, 1413, C(0xff7c269f)),
    (63, 1429, C(0xff450f70)),
    (87, 1453, C(0xff1f0448)),
    (124, 1490, C(0xff060020)),
  ],
  [
    (3, 1242, C(0xff1c0c94)),
    (71, 1313, C(0xff5a30ec)),
    (93, 1335, C(0xffa846ee)),
    (105, 1347, C(0xff8e29c5)),
    (121, 1364, C(0xff4e0d77)),
    (145, 1389, C(0xff210449)),
    (182, 1427, C(0xff0d012b)),
  ],
  [
    (70, 1189, C(0xff0d0571)),
    (132, 1262, C(0xff2f20e6)),
    (152, 1286, C(0xff5e2eec)),
    (164, 1301, C(0xff5119b3)),
    (179, 1319, C(0xff34065f)),
    (201, 1345, C(0xff19013b)),
    (235, 1386, C(0xff0c0021)),
  ],
  [
    (144, 1125, C(0xff100147)),
    (202, 1197, C(0xff0d0983)),
    (226, 1226, C(0xff1d0d96)),
    (240, 1243, C(0xff260779)),
    (255, 1262, C(0xff24044b)),
    (276, 1288, C(0xff150130)),
    (311, 1331, C(0xff0a0217)),
  ],
  [
    (244, 1078, C(0xff140130)),
    (282, 1120, C(0xff190146)),
    (306, 1145, C(0xff1c024b)),
    (320, 1160, C(0xff1e0247)),
    (344, 1186, C(0xff20023e)),
    (371, 1215, C(0xff17011f)),
    (405, 1251, C(0xff0e0010)),
  ],
  [
    (324, 993, C(0xff1d0228)),
    (362, 1035, C(0xff2a023f)),
    (386, 1060, C(0xff34063e)),
    (400, 1075, C(0xff3a0b3b)),
    (424, 1101, C(0xff340834)),
    (444, 1123, C(0xff220320)),
    (475, 1155, C(0xff130112)),
  ],
  [
    (441, 962, C(0xff330660)),
    (455, 989, C(0xff440d70)),
    (467, 1011, C(0xff5b145d)),
    (474, 1024, C(0xff61194c)),
    (487, 1049, C(0xff470e36)),
    (500, 1073, C(0xff2e0624)),
    (516, 1103, C(0xff1d0319)),
  ],
  [
    (535, 984, C(0xff6529d2)),
    (538, 999, C(0xff6f21af)),
    (540, 1012, C(0xff6d1a89)),
    (542, 1022, C(0xff60146a)),
    (546, 1044, C(0xff450b44)),
    (551, 1066, C(0xff2b0628)),
    (558, 1105, C(0xff190416)),
  ],
];
