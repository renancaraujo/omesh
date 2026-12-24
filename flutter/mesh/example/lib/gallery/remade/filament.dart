import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const filamentGrain = OMeshGrain(
  amount: 0.03,
  scatter: 1,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.6,
);

/// The width of the picture over its height.
const double _aspect = 816 / 1456;

/// The height, as a fraction of the picture, that stays put while the core
/// leans.
const double _leanCenter = 0.57;

/// How far above and below that height the lean grows to its full size.
const double _leanReach = 0.18;

final GalleryEntry filamentEntry = still(
  'Filament',
  'One mesh whose rows follow the ribbon, from dark through red to white and '
      'out again, folded back on itself inside each bend.',
  (k) => _ribbon(glow: k[0], swing: k[1]),
  knobs: const [Knob('Glow', 0.5), Knob('Swing', 0.5)],
  aspect: _aspect,
);

/// One cut across the ribbon: a line that starts at [from], crosses the
/// brightest point at [core] and ends at [to].
class _Section {
  const _Section({
    required this.from,
    required this.core,
    required this.to,
    required this.near,
    required this.far,
    required this.colors,
  });

  final Offset from;
  final Offset core;
  final Offset to;

  /// Where the rows cross the line before the core, as fractions of the way
  /// from [from] to [core].
  final List<double> near;

  /// Where they cross it after the core, as fractions of the way from [core]
  /// to [to].
  final List<double> far;

  /// One color a row, both ends and the core included.
  final List<Color> colors;

  /// The point where row [row] crosses the line. A positive [spread] pushes
  /// the rows away from the core, a negative one pulls them in. The rows next
  /// to the core move the most and both ends stay put.
  Offset at(int row, double spread) {
    double moved(double off) => off + spread * off * (1 - off) * (1 - off);
    final middle = near.length + 1;
    if (row == 0) return from;
    if (row == middle) return core;
    if (row == colors.length - 1) return to;
    return row < middle
        ? Offset.lerp(core, from, moved(1 - near[row - 1]))!
        : Offset.lerp(core, to, moved(far[row - middle - 1]))!;
  }
}

OMeshRect _ribbon({required double glow, required double swing}) {
  // Both are 0 with the knobs in the middle, where the rows cross as listed.
  final spread = lerpD(-0.4, 0.4, glow);
  final sway = lerpD(-0.09, 0.09, swing);
  final cols = _sections.length;
  final rows = _sections.first.colors.length;

  // Slides everything above the upper bend one way and everything below the
  // lower bend the other way, and leans the core between them. The result is
  // in picture widths along both axes, so distances and angles are true.
  Offset swayed(Offset p) {
    final lean = ((p.dy - _leanCenter) / _leanReach).clamp(-1.0, 1.0);
    return Offset(
      p.dx + sway * math.sin(lean * math.pi / 2),
      p.dy / _aspect,
    );
  }

  final points = [
    for (var row = 0; row < rows; row++)
      [for (final section in _sections) swayed(section.at(row, spread))],
  ];

  OVertex vertex(int row, int col) {
    final p = points[row][col];
    final before = col > 0 ? points[row][col - 1] : null;
    final after = col < cols - 1 ? points[row][col + 1] : null;
    final along = _direction(before, p, after) / 3;
    OVertex? reach(Offset? to, double way) =>
        to == null ? null : _vertex(p + along * (way * (to - p).distance));
    OVertex? third(int other) => other < 0 || other == rows
        ? null
        : _vertex(Offset.lerp(p, points[other][col], 1 / 3)!);
    return _vertex(p).bezier(
      north: third(row - 1),
      south: third(row + 1),
      east: reach(after, 1),
      west: reach(before, -1),
    );
  }

  return OMeshRect(
    width: cols,
    height: rows,
    smoothColors: false,
    backgroundColor: black,
    vertices: [
      for (var row = 0; row < rows; row++)
        for (var col = 0; col < cols; col++) vertex(row, col),
    ],
    colors: [
      for (var row = 0; row < rows; row++)
        for (final section in _sections) section.colors[row],
    ],
  );
}

/// The vertex at [p], which is given in picture widths.
OVertex _vertex(Offset p) => OVertex(p.dx, p.dy * _aspect);

/// The direction, of length 1, in which a smooth curve from [a] to [c] passes
/// through [b]. It leans toward the nearer of the two.
Offset _direction(Offset? a, Offset b, Offset? c) {
  final back = a == null ? Offset.zero : b - a;
  final on = c == null ? Offset.zero : c - b;
  final near = back.distance;
  final far = on.distance;
  if (near == 0) return far == 0 ? Offset.zero : on / far;
  if (far == 0) return back / near;
  final sum = back * (far / near) + on * (near / far);
  return sum.distance == 0 ? back / near : sum / sum.distance;
}

const _sections = [
  _Section(
    from: Offset(1.12, -0.22),
    core: Offset(1.12, 0.158),
    to: Offset(1.2, 0.5),
    near: [0.54, 0.62, 0.71, 0.78, 0.85, 0.92],
    far: [0.07, 0.15, 0.2, 0.25, 0.33, 0.43, 0.55],
    colors: [
      C(0xff000000),
      C(0xff680718),
      C(0xff7d0d24),
      C(0xffbb1d3c),
      C(0xffe84560),
      C(0xfffa7a95),
      C(0xfff79ec3),
      C(0xfff6b0e8),
      C(0xfff2a4e4),
      C(0xffe653ca),
      C(0xffbc2caa),
      C(0xff871a89),
      C(0xff3f115b),
      C(0xff120739),
      C(0xff020612),
      C(0xff020401),
    ],
  ),
  _Section(
    from: Offset(0.66, -0.15),
    core: Offset(0.875, 0.212),
    to: Offset(1.04, 0.48),
    near: [0.49, 0.6, 0.7, 0.78, 0.85, 0.92],
    far: [0.075, 0.16, 0.22, 0.29, 0.38, 0.49, 0.63],
    colors: [
      C(0xff000000),
      C(0xff2a0505),
      C(0xff5d0a15),
      C(0xffa8172e),
      C(0xffe53f53),
      C(0xfff77788),
      C(0xfff9a0c0),
      C(0xfff69dd3),
      C(0xfff573c2),
      C(0xffce33a2),
      C(0xff9b1d84),
      C(0xff601263),
      C(0xff2f0b48),
      C(0xff12082a),
      C(0xff020612),
      C(0xff010000),
    ],
  ),
  _Section(
    from: Offset(0.33, -0.02),
    core: Offset(0.68, 0.26),
    to: Offset(0.9, 0.46),
    near: [0.39, 0.55, 0.67, 0.76, 0.84, 0.92],
    far: [0.095, 0.2, 0.26, 0.35, 0.45, 0.58, 0.72],
    colors: [
      C(0xff000000),
      C(0xff120602),
      C(0xff3f080a),
      C(0xff881026),
      C(0xffcf283f),
      C(0xfff55d6c),
      C(0xfffa8aa2),
      C(0xfff892b9),
      C(0xfff471ac),
      C(0xffd83588),
      C(0xffb11e6e),
      C(0xff721251),
      C(0xff3e0d39),
      C(0xff1c0821),
      C(0xff09060f),
      C(0xff020401),
    ],
  ),
  _Section(
    from: Offset(-0.02, 0.06),
    core: Offset(0.545, 0.315),
    to: Offset(0.84, 0.452),
    near: [0.47, 0.62, 0.725, 0.805, 0.875, 0.94],
    far: [0.121, 0.236, 0.31, 0.395, 0.5, 0.636, 0.764],
    colors: [
      C(0xff000000),
      C(0xff0a0502),
      C(0xff38090a),
      C(0xff851227),
      C(0xffd12b3e),
      C(0xfff66366),
      C(0xfffb8e96),
      C(0xfffc9baf),
      C(0xfff67da4),
      C(0xffe94783),
      C(0xffca2867),
      C(0xff94144c),
      C(0xff5d1036),
      C(0xff300c20),
      C(0xff17080f),
      C(0xff070602),
    ],
  ),
  _Section(
    from: Offset(-0.36, 0.205),
    core: Offset(0.465, 0.373),
    to: Offset(0.76, 0.442),
    near: [0.543, 0.672, 0.772, 0.843, 0.892, 0.952],
    far: [0.152, 0.286, 0.367, 0.449, 0.543, 0.648, 0.777],
    colors: [
      C(0xff00020a),
      C(0xff060406),
      C(0xff2b0911),
      C(0xff87142b),
      C(0xffda3644),
      C(0xfff97568),
      C(0xfffbb5a7),
      C(0xfffbc6c5),
      C(0xfffcb1bb),
      C(0xfff87a93),
      C(0xfff05176),
      C(0xffd9305c),
      C(0xffad1a46),
      C(0xff771130),
      C(0xff470d20),
      C(0xff1d0b09),
    ],
  ),
  _Section(
    from: Offset(-0.12, 0.32),
    core: Offset(0.455, 0.425),
    to: Offset(0.76, 0.442),
    near: [0.4, 0.56, 0.68, 0.775, 0.85, 0.94],
    far: [0.152, 0.277, 0.357, 0.439, 0.533, 0.638, 0.777],
    colors: [
      C(0xff00051b),
      C(0xff140718),
      C(0xff470d24),
      C(0xffa21b36),
      C(0xffe94e51),
      C(0xfffc9a85),
      C(0xfffbd9c9),
      C(0xfffce7e2),
      C(0xfffcd4d6),
      C(0xfffba1a3),
      C(0xfff8707c),
      C(0xffe9415b),
      C(0xffbc2141),
      C(0xff86132f),
      C(0xff4c0f1e),
      C(0xff1d0b09),
    ],
  ),
  _Section(
    from: Offset(0.12, 0.435),
    core: Offset(0.5, 0.48),
    to: Offset(0.84, 0.452),
    near: [0.2, 0.36, 0.52, 0.66, 0.785, 0.93],
    far: [0.124, 0.224, 0.298, 0.372, 0.467, 0.592, 0.729],
    colors: [
      C(0xff1f0e3f),
      C(0xff3a1037),
      C(0xff77163b),
      C(0xffca2a46),
      C(0xfff8736b),
      C(0xfffcc3ad),
      C(0xfffef4f0),
      C(0xfffefbfc),
      C(0xfffce3de),
      C(0xfffcaa9c),
      C(0xfff96666),
      C(0xffdc3144),
      C(0xff97162d),
      C(0xff500e17),
      C(0xff240b09),
      C(0xff070602),
    ],
  ),
  _Section(
    from: Offset(0.29, 0.54),
    core: Offset(0.585, 0.533),
    to: Offset(0.9, 0.46),
    near: [0.18, 0.36, 0.52, 0.65, 0.77, 0.93],
    far: [0.115, 0.2, 0.26, 0.33, 0.41, 0.52, 0.67],
    colors: [
      C(0xff3b1a6a),
      C(0xff5f1b5b),
      C(0xffa12258),
      C(0xffe34562),
      C(0xfffa8888),
      C(0xfffccdc8),
      C(0xfffffefe),
      C(0xffffffff),
      C(0xfffde5de),
      C(0xfff99986),
      C(0xfff35355),
      C(0xffc22431),
      C(0xff7f1320),
      C(0xff3a0d0b),
      C(0xff150903),
      C(0xff020401),
    ],
  ),
  _Section(
    from: Offset(0.45, 0.617),
    core: Offset(0.722, 0.613),
    to: Offset(1.04, 0.48),
    near: [0.21, 0.38, 0.53, 0.65, 0.77, 0.93],
    far: [0.08, 0.145, 0.2, 0.253, 0.318, 0.415, 0.55],
    colors: [
      C(0xff4428a3),
      C(0xff662295),
      C(0xff9d2897),
      C(0xffd63a9e),
      C(0xfff36aaa),
      C(0xfffaaac8),
      C(0xfffdeef6),
      C(0xfffefcfe),
      C(0xfffdf7f3),
      C(0xfffbbda1),
      C(0xfff26354),
      C(0xffc3282c),
      C(0xff771517),
      C(0xff2e0d05),
      C(0xff0e0801),
      C(0xff010000),
    ],
  ),
  _Section(
    from: Offset(0.54, 0.674),
    core: Offset(0.813, 0.68),
    to: Offset(1.28, 0.655),
    near: [0.18, 0.34, 0.48, 0.62, 0.76, 0.93],
    far: [0.087, 0.148, 0.204, 0.254, 0.319, 0.42, 0.55],
    colors: [
      C(0xff5051da),
      C(0xff6a4bd8),
      C(0xff9749da),
      C(0xffc65ae1),
      C(0xffee7de2),
      C(0xfffaafe8),
      C(0xfffce4f5),
      C(0xfffef2f9),
      C(0xfffce5d1),
      C(0xfffdae87),
      C(0xffef5e4a),
      C(0xffc72c2f),
      C(0xff7f171b),
      C(0xff3b0b09),
      C(0xff150803),
      C(0xff010100),
    ],
  ),
  _Section(
    from: Offset(0.54, 0.674),
    core: Offset(0.825, 0.738),
    to: Offset(1.43, 0.958),
    near: [0.18, 0.34, 0.48, 0.62, 0.76, 0.93],
    far: [0.081, 0.155, 0.226, 0.292, 0.4, 0.555, 0.76],
    colors: [
      C(0xff5051da),
      C(0xff6c59e0),
      C(0xff9769e9),
      C(0xffbe7fed),
      C(0xffe49ef5),
      C(0xfff5c1f5),
      C(0xfffae4f7),
      C(0xfffdebf7),
      C(0xfffce4d2),
      C(0xfffbb086),
      C(0xfff26452),
      C(0xffc72b32),
      C(0xff80111e),
      C(0xff41090b),
      C(0xff1a0702),
      C(0xff000000),
    ],
  ),
  _Section(
    from: Offset(0.54, 0.674),
    core: Offset(0.765, 0.765),
    to: Offset(1.062, 1.03),
    near: [0.18, 0.34, 0.48, 0.62, 0.76, 0.93],
    far: [0.072, 0.147, 0.215, 0.275, 0.359, 0.497, 0.731],
    colors: [
      C(0xff5051da),
      C(0xff6962e6),
      C(0xff8f7aec),
      C(0xffb593f1),
      C(0xffd9b0f8),
      C(0xffefccfa),
      C(0xfffbe5f9),
      C(0xfffdecf8),
      C(0xfffbe5d7),
      C(0xfffdaf84),
      C(0xfff15d4b),
      C(0xffc72931),
      C(0xff82121e),
      C(0xff410909),
      C(0xff160702),
      C(0xff000000),
    ],
  ),
  _Section(
    from: Offset(0.54, 0.674),
    core: Offset(0.68, 0.772),
    to: Offset(0.725, 1.08),
    near: [0.13, 0.29, 0.44, 0.58, 0.73, 0.93],
    far: [0.033, 0.074, 0.117, 0.151, 0.201, 0.269, 0.401],
    colors: [
      C(0xff5051da),
      C(0xff6062e4),
      C(0xff7c7bed),
      C(0xffa598f0),
      C(0xffcbb0f6),
      C(0xffeacff9),
      C(0xfffde8f7),
      C(0xfffdeaef),
      C(0xfffbe0ce),
      C(0xfffcaf86),
      C(0xfff15f49),
      C(0xffc82d2e),
      C(0xff82151a),
      C(0xff3e0c08),
      C(0xff150801),
      C(0xff000000),
    ],
  ),
  _Section(
    from: Offset(0.45, 0.617),
    core: Offset(0.495, 0.741),
    to: Offset(0.36, 0.975),
    near: [0.17, 0.36, 0.51, 0.63, 0.75, 0.93],
    far: [0.045, 0.09, 0.12, 0.16, 0.2, 0.26, 0.37],
    colors: [
      C(0xff4428a3),
      C(0xff3c35c0),
      C(0xff4251db),
      C(0xff5773ea),
      C(0xff7e90ef),
      C(0xffbbb1f4),
      C(0xfff5def8),
      C(0xfffbe5f1),
      C(0xfffcdac7),
      C(0xfffb9674),
      C(0xffec5a48),
      C(0xffb42626),
      C(0xff741615),
      C(0xff350d07),
      C(0xff100802),
      C(0xff000000),
    ],
  ),
  _Section(
    from: Offset(0.29, 0.54),
    core: Offset(0.27, 0.68),
    to: Offset(0.128, 0.879),
    near: [0.21, 0.41, 0.57, 0.68, 0.78, 0.93],
    far: [0.07, 0.13, 0.17, 0.22, 0.27, 0.35, 0.49],
    colors: [
      C(0xff3b1a6b),
      C(0xff2e2399),
      C(0xff383ec6),
      C(0xff5165e1),
      C(0xff7f87eb),
      C(0xffb9adf2),
      C(0xfff4dcfa),
      C(0xfffce7f5),
      C(0xfffcd5c2),
      C(0xfff78469),
      C(0xffe0493f),
      C(0xffa22025),
      C(0xff641310),
      C(0xff2d0b04),
      C(0xff0c0800),
      C(0xff000000),
    ],
  ),
  _Section(
    from: Offset(0.12, 0.435),
    core: Offset(0.06, 0.603),
    to: Offset(-0.08, 0.797),
    near: [0.22, 0.42, 0.58, 0.68, 0.78, 0.93],
    far: [0.1, 0.18, 0.24, 0.3, 0.37, 0.47, 0.63],
    colors: [
      C(0xff1f0e3f),
      C(0xff1e1666),
      C(0xff2d2a9a),
      C(0xff534bc3),
      C(0xff846cd4),
      C(0xffc29ce6),
      C(0xfff6d8f7),
      C(0xfffce2f6),
      C(0xfffbd0ca),
      C(0xfffb8e7e),
      C(0xffec514e),
      C(0xffc1252f),
      C(0xff81121c),
      C(0xff420a09),
      C(0xff150802),
      C(0xff020202),
    ],
  ),
  _Section(
    from: Offset(-0.12, 0.32),
    core: Offset(-0.16, 0.53),
    to: Offset(-0.3, 0.721),
    near: [0.27, 0.46, 0.61, 0.71, 0.8, 0.93],
    far: [0.13, 0.24, 0.31, 0.39, 0.47, 0.58, 0.75],
    colors: [
      C(0xff00051b),
      C(0xff090b44),
      C(0xff252278),
      C(0xff513ca0),
      C(0xff9667c2),
      C(0xffc98ed3),
      C(0xffe7b1ef),
      C(0xfff5bbe6),
      C(0xfff1bdce),
      C(0xffffab9a),
      C(0xffeb514f),
      C(0xffc12530),
      C(0xff82121c),
      C(0xff300c04),
      C(0xff0e0900),
      C(0xff000000),
    ],
  ),
];
