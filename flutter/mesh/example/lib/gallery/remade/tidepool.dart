import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:mesh/mesh.dart';

const tidepoolGrain = OMeshGrain(
  amount: 0.03,
  scatter: 1.5,
  shadows: 0.5,
  highlights: 0.7,
);

/// The point the paint is stirred around, and how far the stir reaches.
const _eye = Offset(0.52, 0.45);
const _reach = 0.22;

/// One sheet of paint: [cols] points on every row, each an x, a y, a middle
/// and a color.
///
/// The middle says where, on the way to the point one row down, the two
/// colors meet: 0.5 is half way, 0.1 is close to this point. A row with its
/// middles close by on both sides is a hairline, and because every point has
/// its own, a line swells and thins as it runs.
class _Sheet {
  const _Sheet(
    this.cols,
    this.points, {
    this.ground,
    this.pieces = const {},
    this.blend = 0,
    this.down = const {},
    this.over = const {},
    this.lines = const {},
    this.wobble = 0,
    this.turns = const {},
    this.bends = false,
  });

  final int cols;
  final List<num> points;

  /// The color behind the sheet; clear when null.
  final Color? ground;

  /// The columns where a new shape starts. Rows do not bend across the gap to
  /// the shape before, and the ends of the shapes are rounded.
  final Set<int> pieces;

  /// How crisp the edge below every row is, from 0 for an even blend to 1
  /// for a cut, except for the rows in [down].
  final double blend;
  final Map<int, double> down;

  /// How crisp the edge to the right of a column is, one value for each row,
  /// where it is not an even blend.
  final Map<int, List<double>> over;

  /// The rows that are veins. The veins knob sets how far their color stands
  /// out from the rows beside them.
  final Set<int> lines;

  /// How far, in radians, the rows turn off their course at each point, so
  /// they waver between the points.
  final double wobble;

  /// A further turn at a column, in radians, one value for each row.
  final Map<int, List<double>> turns;

  /// Whether columns are smooth curves too, instead of straight from row to
  /// row.
  final bool bends;

  int get rows => points.length ~/ (cols * 4);

  Offset at(int i) =>
      Offset(points[i * 4].toDouble(), points[i * 4 + 1].toDouble());

  /// The lengths of the handles between point [i] and the point one row down,
  /// as shares of the way. At the full length for its middle a patch comes to
  /// a stop where its colors meet, which makes a cut without a fold.
  (double, double) below(int i) {
    final lean = (points[i * 4 + 2] - 0.5) / 0.375;
    final full = (8 + math.sqrt(16 - 12 * math.min(lean * lean, 1.3))) / 6;
    final sum = lerpDouble(2 / 3, full, down[i ~/ cols] ?? blend)!;
    return (math.max(0, (sum + lean) / 2), math.max(0, (sum - lean) / 2));
  }

  /// The turn of the row at point [i]. The part from [wobble] changes slowly
  /// from place to place, so rows that lie close together waver together.
  double turn(int i) {
    final p = at(i);
    final wave = math.sin(p.dx * 67 + p.dy * 41 + 2 * math.sin(p.dy * 53));
    return wobble * wave + (turns[i % cols]?[i ~/ cols] ?? 0);
  }

  Color color(int i) => Color(points[i * 4 + 3].toInt());
}

/// Turns [p] around the eye by [angle], less the further out it lies.
Offset _stir(Offset p, double angle) {
  final d = p - _eye;
  final a = angle * math.exp(-d.distanceSquared / (_reach * _reach));
  final c = math.cos(a);
  final s = math.sin(a);
  return _eye + Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c);
}

/// The handles before and after each point of a [row].
///
/// They lie along the line between the two neighbors, so the row is a smooth
/// curve and rows a hair apart do not cross. [turns] turns them at each point
/// and [crisp] gives the crispness of the gap after a point. At the end of a
/// row the handle leans towards the handle of its neighbor. New
/// shapes begin at [starts]. In a row that has them, the handle at an end
/// points across the neighbor and the neighbor's handle is longer, as in a
/// quarter of an ellipse.
List<(Offset, Offset)> _along(
  List<Offset> row, {
  required List<double> turns,
  required double Function(int i) crisp,
  required Set<int> starts,
}) {
  final last = row.length - 1;
  final round = starts.isNotEmpty;

  // The direction of the row at point [i].
  Offset way(int i) {
    final d = row[i + 1] - row[i - 1];
    return Offset.fromDirection(d.direction + turns[i]);
  }

  bool isEnd(int i) =>
      i == 0 || i == last || starts.contains(i) || starts.contains(i + 1);

  // The handle of the inner point [i] towards its neighbor [j].
  Offset inner(int i, int j, [double share = 1 / 3]) =>
      row[i] + way(i) * ((j - i) * (row[j] - row[i]).distance * share);

  // The handle of the end point [i] towards its only neighbor [j]. A handle
  // that leans keeps six tenths of the lean of its neighbor. Handles of 0.55
  // here and 0.5 at the neighbor make close to a quarter of an ellipse.
  Offset end(int i, int j) {
    if (!round) return Offset.lerp(row[i], inner(j, i), 0.6)!;
    final d = row[j] - row[i];
    final u = way(j);
    return row[i] + (d - u * (d.dx * u.dx + d.dy * u.dy)) * 0.55;
  }

  // The handle of point [i] towards its neighbor [j].
  Offset handle(int i, int j) {
    if (j < 0 || j > last) return row[i];
    if (starts.contains(math.max(i, j))) {
      return Offset.lerp(row[i], row[j], 1 / 3)!;
    }
    if (isEnd(i)) return end(i, j);
    final share = lerpDouble(1 / 3, 1, crisp(math.min(i, j)))!;
    return inner(i, j, round && isEnd(j) ? 0.5 : share);
  }

  return [
    for (var i = 0; i <= last; i++) (handle(i, i - 1), handle(i, i + 1)),
  ];
}

/// The mesh of [sheet], stirred by [angle]. At [veins] 0 its veins melt into
/// the rows beside them, at 1 they have their own color, and above 1 they
/// stand out further.
OMeshRect _mesh(_Sheet sheet, double veins, double angle) {
  final cols = sheet.cols;
  final rows = sheet.rows;
  final at = [
    for (var i = 0; i < cols * rows; i++) _stir(sheet.at(i), angle),
  ];
  final along = [
    for (var row = 0; row < rows; row++)
      ..._along(
        at.sublist(row * cols, (row + 1) * cols),
        turns: [
          for (var i = 0; i < cols; i++) sheet.turn(row * cols + i),
        ],
        crisp: (i) => sheet.over[i]?[row] ?? 0,
        starts: sheet.pieces,
      ),
  ];

  // The handle of point [i] towards point [j] one row up or down, or the
  // point itself at the edge of the sheet. It points at [j], or along the
  // line between the rows on both sides if the columns bend.
  Offset across(int i, int j) {
    if (j < 0 || j >= at.length) return at[i];
    final (a, b) = sheet.below(math.min(i, j));
    final share = j > i ? a : b;
    final k = 2 * i - j;
    if (!sheet.bends || k < 0 || k >= at.length) {
      return Offset.lerp(at[i], at[j], share)!;
    }
    final d = at[j] - at[k];
    final reach = (at[j] - at[i]).distance * share;
    return at[i] + d * (reach / math.max(d.distance, 1e-9));
  }

  Color color(int i) {
    final own = sheet.color(i);
    if (!sheet.lines.contains(i ~/ cols)) return own;
    final beside =
        Color.lerp(sheet.color(i - cols), sheet.color(i + cols), .5)!;
    double vein(double a, double b) => (a + (b - a) * veins).clamp(0, 1);
    return own.withValues(
      red: vein(beside.r, own.r),
      green: vein(beside.g, own.g),
      blue: vein(beside.b, own.b),
    );
  }

  OVertex vertex(Offset o) => OVertex(o.dx, o.dy);

  return OMeshRect(
    width: cols,
    height: rows,
    backgroundColor: sheet.ground,
    vertices: [
      for (var i = 0; i < at.length; i++)
        BezierOVertex(
          at[i].dx,
          at[i].dy,
          north: vertex(across(i, i - cols)),
          east: vertex(along[i].$2),
          south: vertex(across(i, i + cols)),
          west: vertex(along[i].$1),
        ),
    ],
    colors: [for (var i = 0; i < at.length; i++) color(i)],
  );
}

final GalleryEntry tidepoolEntry = stillLayers(
  'Tidepool',
  'Eight stacked meshes whose rows run along the flow of the paint; long '
      'handles between two rows bring their colors together in a crisp edge.',
  (k) => [
    for (final sheet in _sheets) _mesh(sheet, k[0], k[1]),
  ],
  knobs: const [
    Knob('Veins', 1.15, min: 0.3, max: 1.4),
    Knob('Stir', 0, min: -0.2, max: 0.38),
  ],
);

/// The sheets, bottom first.
const List<_Sheet> _sheets = [
  _clouds,
  _pool,
  _fold,
  _strands,
  _foot,
  _ribbon,
  _arch,
  _shapes,
];

/// Salmon, orange and olive clouds in slanted streaks, over a black ground.
const _clouds = _Sheet(
  9,
  [
    // top edge
    -0.040, -0.040, 0.50, 0xff1c2a34,
    0.205, -0.040, 0.50, 0xff9a7c4c,
    0.290, -0.040, 0.50, 0xffe08a58,
    0.372, -0.040, 0.50, 0xff40403e,
    0.425, -0.040, 0.50, 0xffc87850,
    0.500, -0.040, 0.50, 0xffdc9060,
    0.575, -0.040, 0.50, 0xffb09068,
    0.655, -0.040, 0.50, 0xff5c8068,
    0.715, -0.040, 0.50, 0x001c4448,
    // streaks
    -0.040, 0.090, 0.50, 0xff10121e,
    0.170, 0.075, 0.50, 0xff4c3424,
    0.245, 0.065, 0.50, 0xff6c593d,
    0.330, 0.065, 0.50, 0xff3c4a50,
    0.385, 0.060, 0.50, 0xffee7155,
    0.460, 0.070, 0.50, 0xfff4b06a,
    0.540, 0.060, 0.50, 0xffb49468,
    0.603, 0.080, 0.50, 0xffa85440,
    0.712, 0.070, 0.50, 0x001c4c50,
    // olive to red
    -0.040, 0.210, 0.50, 0xff201f1c,
    0.115, 0.210, 0.50, 0xff24261c,
    0.192, 0.205, 0.50, 0xff744430,
    0.268, 0.185, 0.50, 0xffb0584a,
    0.345, 0.170, 0.50, 0xffff5c50,
    0.420, 0.180, 0.50, 0xffff9468,
    0.472, 0.205, 0.50, 0xff90a490,
    0.560, 0.185, 0.50, 0xff8c6450,
    0.592, 0.170, 0.50, 0x00203c48,
    // above the arch
    -0.040, 0.360, 0.50, 0xff5c2c20,
    0.085, 0.375, 0.50, 0xff1c140e,
    0.130, 0.375, 0.50, 0xffa03c30,
    0.190, 0.330, 0.50, 0xfff0544a,
    0.300, 0.295, 0.50, 0xfff0585a,
    0.415, 0.285, 0.50, 0xff466a98,
    0.485, 0.350, 0.50, 0xff9a5c80,
    0.535, 0.385, 0.50, 0xff7ca494,
    0.578, 0.340, 0.50, 0xff50a0b0,
    // lilac glow
    -0.040, 0.460, 0.50, 0xff2c1810,
    0.095, 0.450, 0.50, 0xff1c120e,
    0.150, 0.428, 0.50, 0xfff0a8a8,
    0.208, 0.420, 0.50, 0xff9a5c50,
    0.262, 0.452, 0.50, 0xffffffff,
    0.400, 0.385, 0.50, 0xff54384c,
    0.505, 0.430, 0.50, 0xff9a4a78,
    0.565, 0.455, 0.50, 0xff64a49c,
    0.692, 0.452, 0.50, 0xff40a8c4,
    // under the arch
    -0.040, 0.570, 0.50, 0xff6c3428,
    0.090, 0.545, 0.50, 0xff3c2a1c,
    0.165, 0.550, 0.50, 0xff5c6050,
    0.215, 0.545, 0.50, 0xff46606c,
    0.275, 0.505, 0.50, 0xff9cdcf0,
    0.420, 0.500, 0.50, 0x0054384c,
    0.600, 0.550, 0.50, 0xffb08c80,
    0.612, 0.500, 0.50, 0xff64a49c,
    0.714, 0.485, 0.50, 0xff4890a0,
  ],
  ground: Color(0xff0d0d10),
  over: {
    3: [0.6, 0.6, 0.4, 0, 0, 0],
    5: [0.3, 0.4, 0.3, 0, 0, 0],
    7: [0.6, 0.6, 0.2, 0.2, 0.2, 0.2],
  },
);

/// The pool, from its pale shore on the left to the black bay on the right.
/// Its last columns run down the edge of the bay and along its lower side.
const _pool = _Sheet(
  9,
  [
    // clear edge
    -0.040, 0.405, 0.50, 0x00c07050,
    0.050, 0.478, 0.50, 0x00c89060,
    0.098, 0.512, 0.50, 0x00406878,
    0.158, 0.515, 0.50, 0x00406878,
    0.290, 0.476, 0.50, 0x0090d0f0,
    0.330, 0.438, 0.50, 0x000a0c14,
    0.415, 0.432, 0.50, 0x0010182c,
    0.456, 0.455, 0.50, 0x000c1018,
    0.474, 0.465, 0.50, 0x000c1018,
    // line of light
    -0.040, 0.437, 0.50, 0xffe8a070,
    0.042, 0.503, 0.50, 0xfffff0b0,
    0.088, 0.538, 0.50, 0xffb8ecf0,
    0.150, 0.542, 0.50, 0xff6cc0e8,
    0.300, 0.498, 0.50, 0xff58a8f0,
    0.330, 0.475, 0.50, 0xff0a0c14,
    0.415, 0.455, 0.50, 0xff10182c,
    0.455, 0.472, 0.50, 0xff0c1018,
    0.474, 0.480, 0.50, 0x000c1018,
    // black wedge
    -0.040, 0.510, 0.50, 0xff140c0c,
    0.040, 0.545, 0.50, 0xff140c0c,
    0.100, 0.561, 0.50, 0xff3c1810,
    0.160, 0.563, 0.50, 0xffa8d4e4,
    0.290, 0.522, 0.50, 0xff2c48f8,
    0.322, 0.515, 0.50, 0xff0a0c14,
    0.395, 0.520, 0.50, 0xff2c5880,
    0.462, 0.560, 0.50, 0xff0e1628,
    0.486, 0.560, 0.50, 0x000e1628,
    // red shore
    -0.040, 0.575, 0.50, 0xffd84c3c,
    0.040, 0.580, 0.50, 0xfffc7860,
    0.098, 0.577, 0.50, 0xfffc7058,
    0.166, 0.577, 0.50, 0xffb0b8b0,
    0.240, 0.578, 0.50, 0xff3064fc,
    0.266, 0.575, 0.50, 0xff0a0c16,
    0.380, 0.580, 0.50, 0xff24427c,
    0.480, 0.610, 0.50, 0xff16283c,
    0.500, 0.608, 0.50, 0x0016283c,
    // royal blue
    -0.040, 0.615, 0.50, 0xfff46058,
    0.030, 0.612, 0.50, 0xfffce088,
    0.056, 0.612, 0.50, 0xfff8f8f4,
    0.115, 0.608, 0.50, 0xff5088fa,
    0.229, 0.618, 0.50, 0xff2c5cfc,
    0.246, 0.615, 0.50, 0xff0e1024,
    0.360, 0.625, 0.50, 0xff2c4c94,
    0.484, 0.645, 0.50, 0xff3c6cb0,
    0.508, 0.645, 0.50, 0x003c6cb0,
    // notch in the border
    -0.040, 0.680, 0.50, 0xffecd8e0,
    0.036, 0.685, 0.50, 0xfff4e49c,
    0.070, 0.688, 0.50, 0xffa8e4fc,
    0.118, 0.690, 0.70, 0xff4488fc,
    0.204, 0.655, 0.50, 0xff3064fa,
    0.226, 0.662, 0.50, 0xff181c48,
    0.360, 0.690, 0.50, 0xff3c5cb0,
    0.495, 0.715, 0.50, 0xff549ae4,
    0.516, 0.715, 0.50, 0x00549ae4,
    // point of the shore
    -0.040, 0.800, 0.50, 0xfff0e0d0,
    0.055, 0.775, 0.50, 0xfff8f0d0,
    0.100, 0.777, 0.50, 0xfff0f8ec,
    0.131, 0.789, 0.30, 0xffa4d4f0,
    0.225, 0.762, 0.50, 0xff3c80fa,
    0.262, 0.795, 0.50, 0xff4c80e4,
    0.410, 0.765, 0.50, 0xff3f6cb8,
    0.508, 0.812, 0.50, 0xff4478c0,
    0.548, 0.803, 0.50, 0x004c84d0,
    // lower pool
    -0.040, 0.890, 0.50, 0xffb4dcd8,
    0.040, 0.860, 0.50, 0xffb8d8d0,
    0.095, 0.850, 0.50, 0xffd4c4b8,
    0.144, 0.855, 0.50, 0xffd8b8a8,
    0.176, 0.845, 0.50, 0xff9cc0d0,
    0.275, 0.865, 0.50, 0xff64b0f8,
    0.440, 0.915, 0.50, 0xff68aef8,
    0.648, 0.846, 0.50, 0xff5490e0,
    0.632, 0.768, 0.50, 0x005c9cec,
    // bottom edge
    -0.040, 1.040, 0.50, 0xfff4b094,
    0.050, 1.040, 0.50, 0xfff0ac94,
    0.110, 1.040, 0.50, 0xffeab0a0,
    0.185, 1.040, 0.50, 0xffe0b0a8,
    0.235, 1.040, 0.50, 0xffb8b0c4,
    0.330, 1.040, 0.50, 0xff80a8f0,
    0.800, 1.050, 0.50, 0xff78acf8,
    0.834, 0.875, 0.50, 0xff5c90ec,
    0.812, 0.815, 0.50, 0x005a88e8,
  ],
  down: {0: 0.5, 1: 0.65, 2: 0.8, 3: 0.4, 5: 0.35},
  over: {
    0: [0, 0, 0, 0, 0.2, 0.2, 0, 0, 0],
    2: [0, 0, 0, 0, 0.3, 0.5, 0.2, 0, 0],
    3: [0, 0, 0, 0, 0, 0, 0, 0.6, 0.3],
    4: [0.2, 0.5, 0.7, 0.8, 0.7, 0.5, 0.2, 0, 0],
    7: [0, 0, 0, 0.3, 0.6, 0.7, 0.7, 0.7, 0.7],
  },
  bends: true,
);

/// The braid down the upper right in columns 0-6, then the fold from the flare
/// at the right edge up along the blue streak to the teal rim.
const _fold = _Sheet(
  15,
  [
    // clear edge
    0.712, -0.050, 0.60, 0x00b08870,
    0.734, 0.032, 0.60, 0x00f0b088,
    0.747, 0.080, 0.60, 0x00f0c0a0,
    0.780, 0.142, 0.60, 0x004cb0b8,
    0.836, 0.202, 0.60, 0x00587c88,
    0.858, 0.316, 0.60, 0x0054686c,
    1.050, 0.352, 0.60, 0x0024282a,
    1.050, 0.525, 0.50, 0x002c1408,
    0.950, 0.462, 0.50, 0x002c1408,
    0.880, 0.425, 0.60, 0x00181410,
    0.812, 0.290, 0.70, 0x00141c24,
    0.752, 0.180, 0.70, 0x00141c24,
    0.690, 0.105, 0.70, 0x001c3440,
    0.600, 0.140, 0.60, 0x002c4c58,
    0.548, 0.200, 0.60, 0x00406068,
    // teal rim, scallops
    0.722, -0.050, 0.42, 0xffb08870,
    0.743, 0.030, 0.42, 0xfff0b088,
    0.757, 0.077, 0.42, 0xfff0c0a0,
    0.789, 0.137, 0.42, 0xff4cb0b8,
    0.847, 0.198, 0.42, 0xff587c88,
    0.872, 0.304, 0.42, 0xff54686c,
    1.050, 0.338, 0.42, 0xff24282a,
    1.050, 0.562, 0.60, 0xffd87c30,
    0.928, 0.482, 0.55, 0xffd06438,
    0.868, 0.436, 0.50, 0xff3c3020,
    0.796, 0.310, 0.40, 0xff222c38,
    0.738, 0.205, 0.35, 0xff20303c,
    0.692, 0.136, 0.30, 0xff2c5060,
    0.606, 0.166, 0.35, 0xff406878,
    0.558, 0.232, 0.50, 0xff60707c,
    // navy fold, dark of the braid
    0.748, -0.050, 0.62, 0xff2c1e18,
    0.766, 0.030, 0.62, 0xff4c342a,
    0.779, 0.072, 0.62, 0xff2a1c18,
    0.808, 0.128, 0.62, 0xff241c1a,
    0.858, 0.190, 0.62, 0xff342c2a,
    0.882, 0.294, 0.62, 0xff1a1816,
    1.050, 0.326, 0.62, 0xff101010,
    1.050, 0.588, 0.60, 0xfffffaf0,
    0.912, 0.512, 0.60, 0xfff8ecc4,
    0.850, 0.442, 0.40, 0xff203050,
    0.778, 0.325, 0.50, 0xff121418,
    0.722, 0.235, 0.55, 0xff141820,
    0.690, 0.170, 0.65, 0xff14243c,
    0.618, 0.196, 0.60, 0xff1a2c50,
    0.570, 0.244, 0.45, 0xff142c50,
    // bright blue, grey strand
    0.772, -0.050, 0.40, 0xff8c8c78,
    0.786, 0.024, 0.40, 0xffb49084,
    0.800, 0.070, 0.40, 0xff8ca49c,
    0.824, 0.122, 0.40, 0xff9cb0a8,
    0.872, 0.182, 0.40, 0xff7c9098,
    0.893, 0.284, 0.40, 0xff4c423c,
    1.050, 0.318, 0.40, 0xff24282a,
    1.050, 0.614, 0.55, 0xff3464ff,
    0.896, 0.540, 0.50, 0xff3c70ff,
    0.820, 0.454, 0.50, 0xff2448e0,
    0.762, 0.372, 0.50, 0xff2458f0,
    0.714, 0.302, 0.50, 0xff1c4cec,
    0.686, 0.240, 0.45, 0xff1c2888,
    0.640, 0.232, 0.50, 0xff2434c0,
    0.586, 0.268, 0.50, 0xff1c5078,
    // clear edge
    0.800, -0.050, 0.50, 0x008c8c78,
    0.812, 0.014, 0.50, 0x00b49084,
    0.826, 0.058, 0.50, 0x008ca49c,
    0.848, 0.108, 0.50, 0x009cb0a8,
    0.896, 0.168, 0.50, 0x007c9098,
    0.914, 0.264, 0.50, 0x004c423c,
    1.050, 0.300, 0.50, 0x0024282a,
    1.050, 0.650, 0.55, 0x001c40ff,
    0.874, 0.572, 0.50, 0x001c30f0,
    0.794, 0.482, 0.50, 0x00102048,
    0.734, 0.392, 0.50, 0x00104020,
    0.690, 0.332, 0.50, 0x00104020,
    0.664, 0.285, 0.45, 0x00103c30,
    0.636, 0.272, 0.50, 0x00184c60,
    0.596, 0.302, 0.50, 0x00205058,
  ],
  pieces: {7},
  blend: 0.45,
  down: {0: 0.6, 1: 0.65},
  wobble: 0.1,
  turns: {
    1: [0.9, 0.9, 0.4, 0.2, 0],
    2: [1, 1, 0.4, 0.2, 0],
    3: [0.9, 0.9, 0.3, 0.1, 0],
    4: [0.7, 0.7, 0.2, 0, 0],
    8: [0, 0.1, 0.25, 0.3, 0.3],
    9: [0, 0, 0, 0.3, 0.35],
    10: [0, 0, 0, 0.4, 0.4],
    11: [0, 0, 0, 0.3, 0.35],
  },
);

/// Strands: the curl at the left edge in columns 0-3, the smoke in the bay in
/// columns 4-8 and the right half of the pool with its cream line.
const _strands = _Sheet(
  13,
  [
    // clear edge
    -0.050, 0.318, 0.50, 0x00e87058,
    0.044, 0.306, 0.50, 0x00ff8468,
    0.090, 0.345, 0.50, 0x00f06050,
    0.118, 0.450, 0.50, 0x009080d0,
    0.548, 0.711, 0.50, 0x003c7898,
    0.604, 0.668, 0.50, 0x003c7898,
    0.648, 0.664, 0.50, 0x003c7494,
    0.730, 0.678, 0.50, 0x005484cc,
    0.740, 0.776, 0.50, 0x003c64a8,
    0.772, 0.724, 0.70, 0x0068a8f0,
    0.782, 0.775, 0.70, 0x00f8f0c8,
    0.792, 0.900, 0.70, 0x00fcf4d4,
    0.745, 1.050, 0.70, 0x00f8ecc0,
    // first strand
    -0.050, 0.338, 0.50, 0xffe87058,
    0.044, 0.325, 0.50, 0xffff8468,
    0.080, 0.356, 0.50, 0xfff06050,
    0.108, 0.453, 0.50, 0x009080d0,
    0.548, 0.711, 0.50, 0x003c7898,
    0.604, 0.694, 0.50, 0xff3c7898,
    0.650, 0.688, 0.50, 0xff3c7494,
    0.712, 0.698, 0.50, 0xff5484cc,
    0.727, 0.788, 0.50, 0x003c64a8,
    0.800, 0.742, 0.50, 0x0068a8f0,
    0.815, 0.785, 0.35, 0xfff8f0c8,
    0.826, 0.905, 0.25, 0xfffcf4d4,
    0.776, 1.050, 0.40, 0xfff8ecc0,
    // second strand
    -0.050, 0.354, 0.50, 0xff3c1c18,
    0.036, 0.346, 0.50, 0xff4c2420,
    0.056, 0.372, 0.50, 0xff40243c,
    0.084, 0.448, 0.50, 0x00402830,
    0.548, 0.711, 0.50, 0x004888a8,
    0.606, 0.722, 0.50, 0xff4888a8,
    0.656, 0.724, 0.35, 0xffa8e4f4,
    0.684, 0.748, 0.40, 0xff98dcfc,
    0.712, 0.797, 0.50, 0x0090d4f8,
    0.850, 0.732, 0.50, 0x0084c8a8,
    0.860, 0.785, 0.50, 0xff68ccd8,
    0.852, 0.875, 0.50, 0xff60d0f0,
    0.812, 1.050, 0.50, 0xff5060f0,
    // clear edge
    -0.050, 0.368, 0.50, 0x003c1c18,
    0.030, 0.364, 0.50, 0x004c2420,
    0.044, 0.388, 0.50, 0x0040243c,
    0.066, 0.452, 0.50, 0x00402830,
    0.548, 0.711, 0.50, 0x004888a8,
    0.604, 0.740, 0.50, 0x004888a8,
    0.648, 0.752, 0.50, 0x00a8e4f4,
    0.674, 0.768, 0.50, 0x0098dcfc,
    0.697, 0.794, 0.50, 0x0090d4f8,
    1.050, 0.700, 0.50, 0x0084c8a8,
    1.050, 0.780, 0.50, 0xff181c50,
    1.050, 0.890, 0.50, 0xff14142c,
    1.050, 1.050, 0.50, 0xff3c50f0,
  ],
  pieces: {4, 9},
  blend: 0.5,
  down: {0: 0.3, 1: 0.6},
  wobble: 0.1,
  turns: {
    5: [0.3, 0.3, -0.3, -0.3],
    10: [-0.1, -0.1, 0, 0],
    11: [0.3, 0.35, 0.3, 0],
  },
);

/// The foot of the ribbon. Its lines loop around the blue core and run back
/// to the hook.
const _foot = _Sheet(
  7,
  [
    // clear edge
    0.724, 0.425, 0.41, 0x008c4c40,
    0.803, 0.553, 0.41, 0x00888c8a,
    0.800, 0.600, 0.52, 0x00568f94,
    0.735, 0.629, 0.42, 0x00939a9b,
    0.659, 0.643, 0.53, 0x008d8e89,
    0.688, 0.520, 0.58, 0x00788b9e,
    0.611, 0.499, 0.51, 0x00a6b5b0,
    // rust outline
    0.713, 0.429, 0.18, 0xff8c4c40,
    0.789, 0.552, 0.13, 0xffb08c74,
    0.789, 0.597, 0.23, 0xff988878,
    0.732, 0.621, 0.29, 0xffb48468,
    0.666, 0.635, 0.14, 0xffc49478,
    0.690, 0.520, 0.30, 0xff788b9e,
    0.614, 0.495, 0.21, 0xffa6b5b0,
    // teal
    0.707, 0.432, 0.85, 0xff693e34,
    0.770, 0.551, 0.77, 0xff343c40,
    0.776, 0.594, 0.82, 0xff3c5c60,
    0.730, 0.614, 0.77, 0xff44585c,
    0.679, 0.622, 0.69, 0xff785848,
    0.696, 0.518, 0.81, 0xff537b90,
    0.620, 0.486, 0.76, 0xff64a49c,
    // pale line
    0.702, 0.434, 0.12, 0xff805241,
    0.756, 0.550, 0.27, 0xff88b4b0,
    0.759, 0.590, 0.19, 0xff6cb8bc,
    0.727, 0.605, 0.20, 0xffc4a890,
    0.690, 0.610, 0.35, 0xffa2988e,
    0.702, 0.517, 0.33, 0xff6ea8bc,
    0.623, 0.481, 0.23, 0xff64a49c,
    // dark
    0.693, 0.437, 0.69, 0xff392f27,
    0.746, 0.549, 0.67, 0xff3c7888,
    0.754, 0.588, 0.78, 0xff34687c,
    0.725, 0.601, 0.87, 0xff3c6488,
    0.699, 0.600, 0.72, 0xff3468a4,
    0.707, 0.516, 0.86, 0xff4c7c9c,
    0.626, 0.477, 0.75, 0xff64a49c,
    // inner line
    0.672, 0.445, 0.23, 0xff72b1cc,
    0.737, 0.548, 0.36, 0xff7db1c7,
    0.736, 0.584, 0.26, 0xff63a3c1,
    0.723, 0.595, 0.37, 0xff98b4bc,
    0.709, 0.590, 0.12, 0xff728ea7,
    0.709, 0.516, 0.14, 0xff70a6b7,
    0.634, 0.466, 0.12, 0xff64a49c,
    // core
    0.664, 0.448, 0.48, 0xff3c88c0,
    0.708, 0.546, 0.56, 0xff3c88c0,
    0.712, 0.578, 0.57, 0xff3c88c0,
    0.718, 0.580, 0.47, 0xff3c88c0,
    0.724, 0.574, 0.48, 0xff3c88c0,
    0.718, 0.514, 0.43, 0xff3c88c0,
    0.638, 0.460, 0.60, 0x003c88c0,
  ],
  blend: 0.75,
  down: {0: 0.3, 5: 0.35},
  lines: {1, 3, 5},
  wobble: 0.15,
);

/// The ribbon. Its lines run from the cloud down to the foot.
const _ribbon = _Sheet(
  7,
  [
    // clear edge
    0.470, 0.110, 0.44, 0x008db193,
    0.480, 0.200, 0.42, 0x008db193,
    0.496, 0.285, 0.42, 0x0087a395,
    0.522, 0.358, 0.40, 0x00a1b099,
    0.540, 0.418, 0.51, 0x0099ad9a,
    0.582, 0.469, 0.46, 0x0092b5ba,
    0.692, 0.497, 0.54, 0x0092b5ba,
    // orange line
    0.475, 0.111, 0.23, 0x00c89870,
    0.486, 0.200, 0.12, 0xffc89870,
    0.502, 0.284, 0.15, 0xffc8a070,
    0.530, 0.356, 0.30, 0xffd0a070,
    0.551, 0.416, 0.16, 0xffc8a47c,
    0.594, 0.466, 0.30, 0xffb8a488,
    0.697, 0.497, 0.31, 0x00b8a488,
    // ground
    0.493, 0.117, 0.63, 0x007d9f8b,
    0.493, 0.201, 0.83, 0xff7d9f8b,
    0.510, 0.282, 0.86, 0xff709d91,
    0.545, 0.354, 0.66, 0xff959b8c,
    0.565, 0.413, 0.87, 0xff7faab2,
    0.608, 0.463, 0.72, 0xff8ba8b5,
    0.704, 0.498, 0.86, 0x008ba8b5,
    // pink line
    0.505, 0.120, 0.35, 0x0098aa9c,
    0.500, 0.201, 0.40, 0xff98aa9c,
    0.522, 0.280, 0.36, 0xfff4b498,
    0.559, 0.351, 0.56, 0xffe8b0b8,
    0.583, 0.410, 0.44, 0xffc4c0dc,
    0.620, 0.460, 0.38, 0xffe0d0d8,
    0.709, 0.498, 0.45, 0x00e0d0d8,
    // dark side
    0.512, 0.122, 0.78, 0x00a08a82,
    0.506, 0.201, 0.90, 0xffa08a82,
    0.526, 0.280, 0.79, 0xff93917a,
    0.566, 0.350, 0.69, 0xff948e8b,
    0.594, 0.408, 0.73, 0xff0b85b5,
    0.627, 0.458, 0.77, 0xff8c9597,
    0.716, 0.499, 0.78, 0x008c9597,
    // pale line
    0.523, 0.126, 0.46, 0x00ffc492,
    0.514, 0.202, 0.49, 0xffffc492,
    0.532, 0.279, 0.50, 0xffeab297,
    0.578, 0.348, 0.36, 0xffada8bd,
    0.607, 0.405, 0.60, 0xff6fb2cf,
    0.639, 0.455, 0.62, 0xff82bfd7,
    0.720, 0.499, 0.40, 0x0082bfd7,
    // dark side
    0.526, 0.127, 0.81, 0x00ef9d65,
    0.517, 0.202, 0.79, 0xffef9d65,
    0.537, 0.278, 0.78, 0xffd17f63,
    0.587, 0.346, 0.89, 0xff3a81a5,
    0.614, 0.404, 0.71, 0xff1083af,
    0.650, 0.453, 0.77, 0xff0e8ec2,
    0.725, 0.499, 0.73, 0x000e8ec2,
    // white line
    0.537, 0.130, 0.16, 0x00ffba78,
    0.525, 0.203, 0.35, 0xffffba78,
    0.547, 0.276, 0.36, 0xfff4d080,
    0.598, 0.344, 0.24, 0xffd8ecf0,
    0.625, 0.402, 0.19, 0xffe4f0f4,
    0.660, 0.451, 0.14, 0xffa8e0ec,
    0.729, 0.499, 0.15, 0x00a8e0ec,
    // sand
    0.553, 0.135, 0.85, 0x00f0a878,
    0.535, 0.203, 0.80, 0xfff0a878,
    0.556, 0.274, 0.72, 0xfff4b868,
    0.614, 0.341, 0.84, 0xff5ca0ac,
    0.652, 0.397, 0.82, 0xff3c9cbc,
    0.682, 0.445, 0.78, 0xff48a8c4,
    0.739, 0.500, 0.78, 0x0048a8c4,
    // shade
    0.567, 0.139, 0.36, 0x0078725e,
    0.545, 0.204, 0.13, 0xff78725e,
    0.567, 0.272, 0.24, 0xffd8a450,
    0.632, 0.337, 0.21, 0xffa8803c,
    0.665, 0.394, 0.34, 0xff70695c,
    0.695, 0.442, 0.28, 0xff646e70,
    0.746, 0.501, 0.23, 0x00646e70,
    // ground
    0.583, 0.144, 0.74, 0x0076706b,
    0.553, 0.204, 0.86, 0xff76706b,
    0.577, 0.271, 0.64, 0xff679081,
    0.649, 0.334, 0.86, 0xff2c1a14,
    0.681, 0.391, 0.71, 0xff1c1412,
    0.715, 0.437, 0.67, 0xff241c1a,
    0.754, 0.501, 0.85, 0x00241c1a,
    // rust line
    0.597, 0.148, 0.16, 0x00837a7d,
    0.562, 0.205, 0.32, 0xff837a7d,
    0.586, 0.269, 0.36, 0xff4f81b1,
    0.662, 0.332, 0.12, 0xffb04c38,
    0.703, 0.387, 0.20, 0xffc05840,
    0.726, 0.435, 0.12, 0xffa86450,
    0.761, 0.502, 0.21, 0x00a86450,
    // clear edge
    0.605, 0.150, 0.55, 0x00837a7d,
    0.566, 0.205, 0.45, 0x00837a7d,
    0.592, 0.268, 0.50, 0x004f81b1,
    0.672, 0.330, 0.51, 0x00673d31,
    0.712, 0.385, 0.42, 0x00352a25,
    0.738, 0.432, 0.50, 0x002e231e,
    0.768, 0.502, 0.58, 0x002e231e,
  ],
  blend: 0.75,
  down: {0: 0.4, 4: 0.4, 6: 0.4, 11: 0.5},
  lines: {1, 3, 5, 7, 9, 11},
  wobble: 0.2,
);

/// The salmon arch. Its lines run from the foot on the left over the top and
/// curl into the hook, with the rim of light and its blue glow below them.
const _arch = _Sheet(
  10,
  [
    // clear edge
    0.128, 0.480, 0.50, 0x00ff927f,
    0.160, 0.408, 0.50, 0x00ff927f,
    0.216, 0.298, 0.50, 0x00ff594c,
    0.296, 0.276, 0.50, 0x00ff6b59,
    0.408, 0.292, 0.50, 0x00ff6874,
    0.500, 0.370, 0.50, 0x00ff8885,
    0.541, 0.462, 0.50, 0x00e98493,
    0.562, 0.508, 0.50, 0x00f3979f,
    0.582, 0.514, 0.50, 0x0090b8bb,
    0.588, 0.495, 0.50, 0x0090b8bb,
    // coral band
    0.139, 0.488, 0.47, 0x00d87c68,
    0.174, 0.417, 0.55, 0xffd87c68,
    0.231, 0.317, 0.61, 0xffff594c,
    0.299, 0.296, 0.60, 0xffff6b59,
    0.400, 0.314, 0.56, 0xffff6874,
    0.483, 0.384, 0.62, 0xffff8885,
    0.524, 0.468, 0.58, 0xffe98493,
    0.555, 0.523, 0.60, 0xfff3979f,
    0.594, 0.523, 0.57, 0xff94b0a0,
    0.593, 0.496, 0.61, 0x0094b0a0,
    // its shade
    0.142, 0.490, 0.71, 0x007c5444,
    0.181, 0.420, 0.69, 0xff7c5444,
    0.234, 0.323, 0.81, 0xffff4234,
    0.299, 0.303, 0.82, 0xffda4231,
    0.398, 0.322, 0.86, 0xffe46862,
    0.478, 0.387, 0.76, 0xffbe4f6a,
    0.521, 0.470, 0.82, 0xffc46678,
    0.553, 0.529, 0.86, 0xffba7284,
    0.597, 0.526, 0.73, 0xff80a094,
    0.594, 0.496, 0.83, 0x0080a094,
    // first line
    0.148, 0.495, 0.60, 0x00b8a080,
    0.188, 0.423, 0.61, 0xffb8a080,
    0.239, 0.333, 0.49, 0xffff5a49,
    0.300, 0.316, 0.50, 0xffe96759,
    0.396, 0.331, 0.43, 0xffe17375,
    0.470, 0.393, 0.42, 0xffed7c81,
    0.509, 0.478, 0.61, 0xffdd9296,
    0.550, 0.540, 0.62, 0xfff5938d,
    0.603, 0.530, 0.36, 0xffd8a088,
    0.596, 0.496, 0.49, 0x00d8a088,
    // its shade
    0.150, 0.496, 0.71, 0x0068604c,
    0.191, 0.425, 0.82, 0xff68604c,
    0.243, 0.339, 0.78, 0xffd13c27,
    0.300, 0.321, 0.69, 0xffbf4e40,
    0.395, 0.335, 0.78, 0xffc85456,
    0.466, 0.397, 0.86, 0xffdb6769,
    0.504, 0.481, 0.85, 0xffbe6266,
    0.549, 0.546, 0.82, 0xffd87170,
    0.605, 0.532, 0.88, 0xff8c9c90,
    0.597, 0.496, 0.75, 0x008c9c90,
    // second line
    0.156, 0.501, 0.40, 0x00a8a488,
    0.199, 0.429, 0.61, 0xffa8a488,
    0.247, 0.348, 0.46, 0xffd15543,
    0.301, 0.330, 0.65, 0xffe76d5b,
    0.393, 0.343, 0.56, 0xfffa7f7b,
    0.459, 0.402, 0.57, 0xfff56879,
    0.499, 0.484, 0.63, 0xffdc918e,
    0.547, 0.553, 0.63, 0xfffe958a,
    0.609, 0.535, 0.60, 0xfff0a084,
    0.599, 0.497, 0.62, 0x00f0a084,
    // its shade
    0.160, 0.503, 0.70, 0x00687060,
    0.202, 0.430, 0.87, 0xff687060,
    0.250, 0.354, 0.80, 0xff953627,
    0.301, 0.337, 0.81, 0xffa1453b,
    0.391, 0.349, 0.78, 0xffac474a,
    0.454, 0.406, 0.87, 0xffcb3a50,
    0.495, 0.487, 0.69, 0xffb4726f,
    0.545, 0.560, 0.74, 0xffe1886c,
    0.612, 0.537, 0.74, 0xffa89484,
    0.599, 0.497, 0.87, 0x00a89484,
    // third line
    0.166, 0.508, 0.48, 0x00b8bca0,
    0.211, 0.435, 0.47, 0xffb8bca0,
    0.254, 0.361, 0.41, 0xffdb6755,
    0.302, 0.351, 0.38, 0xffee755a,
    0.388, 0.359, 0.42, 0xfff2736a,
    0.446, 0.412, 0.49, 0xfffa6071,
    0.486, 0.492, 0.47, 0xffe08b81,
    0.543, 0.568, 0.45, 0xffffb18d,
    0.616, 0.540, 0.39, 0xfff4b080,
    0.602, 0.497, 0.61, 0x00f4b080,
    // its shade
    0.170, 0.511, 0.36, 0x0064706c,
    0.219, 0.439, 0.37, 0xff64706c,
    0.259, 0.370, 0.28, 0xffb53926,
    0.303, 0.360, 0.23, 0xffd24d3a,
    0.386, 0.368, 0.35, 0xff88293b,
    0.440, 0.416, 0.26, 0xffb22a4a,
    0.478, 0.497, 0.20, 0xff914870,
    0.541, 0.574, 0.16, 0xffdaa678,
    0.620, 0.543, 0.21, 0xffd0b078,
    0.603, 0.497, 0.27, 0x00d0b078,
    // plum
    0.180, 0.518, 0.60, 0x0050606a,
    0.232, 0.446, 0.60, 0xff50606a,
    0.274, 0.402, 0.70, 0xff3c3c50,
    0.308, 0.402, 0.70, 0xff3c3444,
    0.380, 0.402, 0.65, 0xff583044,
    0.428, 0.442, 0.60, 0xff84304c,
    0.466, 0.497, 0.55, 0xffa83c60,
    0.546, 0.590, 0.40, 0xffe8d890,
    0.630, 0.553, 0.45, 0xfff8e898,
    0.608, 0.500, 0.50, 0xfff0b080,
    // rim
    0.190, 0.522, 0.50, 0x007c9498,
    0.250, 0.455, 0.50, 0xff7c9498,
    0.276, 0.424, 0.50, 0xfff8f0fc,
    0.312, 0.424, 0.50, 0xfff4dcec,
    0.380, 0.418, 0.50, 0xfff0c8e0,
    0.424, 0.452, 0.50, 0xfff0c0ec,
    0.461, 0.500, 0.50, 0xffe8c0e4,
    0.546, 0.600, 0.50, 0xffffffff,
    0.639, 0.556, 0.50, 0xffffffff,
    0.612, 0.504, 0.50, 0xffe0e0ff,
    // blue glow
    0.195, 0.524, 0.40, 0x007c9498,
    0.256, 0.458, 0.40, 0x00607880,
    0.280, 0.434, 0.40, 0xffc0e0f0,
    0.314, 0.436, 0.40, 0xff786058,
    0.377, 0.429, 0.40, 0xff584850,
    0.420, 0.458, 0.40, 0xff3c5098,
    0.456, 0.503, 0.40, 0xff2c4ca0,
    0.545, 0.609, 0.40, 0xff4c8cf8,
    0.648, 0.559, 0.40, 0xff2c50ff,
    0.618, 0.508, 0.40, 0xff2030e0,
    // clear edge
    0.200, 0.526, 0.50, 0x00b0d8e8,
    0.262, 0.462, 0.50, 0x00b0d8e8,
    0.284, 0.446, 0.50, 0x00c0e0f0,
    0.316, 0.452, 0.50, 0x00182038,
    0.374, 0.446, 0.50, 0x00182038,
    0.412, 0.468, 0.50, 0x00182c60,
    0.446, 0.508, 0.50, 0x00182c60,
    0.544, 0.622, 0.50, 0x001c3c90,
    0.668, 0.562, 0.50, 0x001420a0,
    0.630, 0.516, 0.50, 0x001420a0,
  ],
  blend: 0.7,
  down: {0: 0.4, 2: 0.45, 4: 0.45, 6: 0.45, 8: 0.45, 9: 0.75, 10: 0.6, 11: 0.2},
  lines: {1, 3, 5, 7},
  wobble: 0.22,
  over: {
    7: [0, 0, 0, 0, 0, 0.1, 0.1, 0.1, 0.1, 0.12, 0.12, 0.12, 0.12],
  },
  turns: {
    3: [0, 0, 0, 0, 0, 0, 0, 0, 0, -0.35, -0.35, -0.3, -0.2],
    4: [0, 0, 0, 0, 0, 0, 0, 0, 0.1, 0.25, 0.25, 0.2, 0.1],
    5: [0, 0, 0, 0, 0, 0, 0, 0, 0, -0.25, -0.3, -0.3, -0.2],
    7: [0, 0, 0, 0, 0, 0, 0, -0.1, -0.1, -0.1, -0.1, -0.1, -0.1],
    8: [0, 0, -0.2, -0.2, -0.2, -0.4, -0.4, -0.4, -0.4, -0.6, -0.6, -0.6, -0.6],
  },
);

/// Shapes chained end to end: the rim across the corner, the hook in the
/// corner, the oval, the pebble and the thin line around the red wedge.
const _shapes = _Sheet(
  20,
  [
    // clear edge
    -0.040, 0.212, 0.50, 0x00f8f8e0,
    0.030, 0.180, 0.50, 0x00f4f4dc,
    0.072, 0.118, 0.50, 0x0098d8f0,
    0.106, 0.052, 0.50, 0x0080c8dc,
    0.150, -0.140, 0.50, 0x0074b4b8,
    1.060, 0.030, 0.50, 0x009c5430,
    0.968, 0.004, 0.50, 0x00e0a060,
    0.916, 0.020, 0.50, 0x008cd49c,
    0.910, 0.126, 0.50, 0x00d4743c,
    1.060, 0.056, 0.50, 0x009c5430,
    0.530, 0.672, 0.50, 0x005c9ad8,
    0.572, 0.656, 0.50, 0x0064a0dc,
    0.594, 0.692, 0.50, 0x005c9ad8,
    0.754, 0.734, 0.50, 0x00a0e0d0,
    0.786, 0.760, 0.50, 0x00c8f8f0,
    0.772, 0.798, 0.50, 0x00d8fff4,
    0.556, 0.120, 0.50, 0x00ffd0b0,
    0.584, 0.150, 0.50, 0x00ffe8d8,
    0.624, 0.136, 0.50, 0x00e8c8b0,
    0.652, 0.066, 0.50, 0x00b0a890,
    // body
    -0.040, 0.224, 0.50, 0xfff8f8e0,
    0.050, 0.193, 0.50, 0xfff4f4dc,
    0.095, 0.130, 0.50, 0xff98d8f0,
    0.133, 0.064, 0.50, 0xff80c8dc,
    0.185, -0.140, 0.50, 0x0074b4b8,
    1.060, 0.052, 0.50, 0x009c5430,
    0.974, 0.020, 0.50, 0xffe0a060,
    0.938, 0.034, 0.50, 0xff8cd49c,
    0.942, 0.108, 0.50, 0xffd4743c,
    1.060, 0.050, 0.50, 0x009c5430,
    0.530, 0.672, 0.50, 0x005c9ad8,
    0.562, 0.676, 0.50, 0xff64a0dc,
    0.594, 0.692, 0.50, 0x005c9ad8,
    0.754, 0.734, 0.50, 0x00a0e0d0,
    0.769, 0.764, 0.50, 0xffc8f8f0,
    0.772, 0.798, 0.50, 0x00d8fff4,
    0.557, 0.123, 0.50, 0x00ffd0b0,
    0.582, 0.153, 0.50, 0xffffe8d8,
    0.625, 0.139, 0.50, 0xffe8c8b0,
    0.655, 0.068, 0.50, 0x00b0a890,
    // clear edge
    -0.040, 0.246, 0.50, 0x00f8f8e0,
    0.082, 0.216, 0.50, 0x00f4f4dc,
    0.146, 0.158, 0.50, 0x0098d8f0,
    0.192, 0.084, 0.50, 0x0080c8dc,
    0.260, -0.140, 0.50, 0x0074b4b8,
    1.060, 0.068, 0.50, 0x009c5430,
    0.982, 0.032, 0.50, 0x00e0a060,
    0.956, 0.046, 0.50, 0x008cd49c,
    0.966, 0.074, 0.50, 0x00d4743c,
    1.060, 0.030, 0.50, 0x009c5430,
    0.530, 0.672, 0.50, 0x005c9ad8,
    0.549, 0.694, 0.50, 0x0064a0dc,
    0.594, 0.692, 0.50, 0x005c9ad8,
    0.754, 0.734, 0.50, 0x00a0e0d0,
    0.752, 0.768, 0.50, 0x00c8f8f0,
    0.772, 0.798, 0.50, 0x00d8fff4,
    0.555, 0.127, 0.50, 0x00ffd0b0,
    0.580, 0.157, 0.50, 0x00ffe8d8,
    0.627, 0.143, 0.50, 0x00e8c8b0,
    0.658, 0.070, 0.50, 0x00b0a890,
  ],
  pieces: {5, 10, 13, 16},
  down: {0: 0.8, 1: 0.6},
  wobble: 0.35,
  turns: {
    1: [0.1, 0.1, 0],
    2: [0.6, 0.6, 0.3],
    3: [0.5, 0.5, 0.2],
    18: [-0.4, -0.4, -0.4],
  },
);
