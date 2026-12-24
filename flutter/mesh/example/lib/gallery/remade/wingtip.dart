import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry wingtipEntry = stillLayers(
  'Wingtip',
  'One sheet whose rows follow the flow and part around a black blade, '
      'close together along its edges. Under the tip curve thin threads, '
      'three of light and a dark one.',
  (k) => [
    _dark,
    _sheet(gape: k[0], ember: k[2]),
    if (k[1] > 0)
      for (final thread in _threads) _thread(thread, k[0], k[1]),
  ],
  knobs: const [
    Knob('Gape', 0.5),
    Knob('Threads', 0.5),
    Knob('Ember', 0.5),
  ],
  aspect: 1232 / 928,
);

const wingtipGrain = OMeshGrain(
  amount: 0.014,
  scatter: 0,
  highlights: 0.4,
);

/// The near-black at the top: one patch that slants with the band.
final OMeshRect _dark = grid(
  2,
  2,
  straight: true,
  space: OMeshColorSpace.linear,
  at: (c, r) => const [
    [(0.0, -0.01), (1.0, -0.01)],
    [(0.0, 0.42), (1.0, 0.18)],
  ][r][c],
  color: (c, r) => const [
    [C(0xff000000), C(0xff0d0d0d)],
    [C(0xff07090c), C(0xff181717)],
  ][r][c],
);

/// Where the columns of the sheet stand, close together at the tip.
const _xs = [0.0, 0.1, 0.2, 0.3, 0.38, 0.44, 0.515, 0.6, 0.67, 0.84, 1.0];

/// A row of the sheet: its height in thousandths and its color at each of
/// [_xs], first at the left half of the columns, then at the right half.
class _Row {
  const _Row(this.ys, this.left, this.right);

  final List<int> ys;
  final List<int> left;
  final List<int> right;

  double y(int i) => ys[i] / 1000;

  Color color(int i) => C(
        0xff000000 | (i < left.length ? left[i] : right[i - left.length]),
      );
}

/// A smooth curve through the points ([xs], [y]).
double _curve(List<double> xs, double Function(int i) y, double x) {
  final n = xs.length;
  double slope(int i) {
    final a = math.max(i - 1, 0);
    final b = math.min(i + 1, n - 1);
    return (y(b) - y(a)) / (xs[b] - xs[a]);
  }

  final i = _before(xs, x);
  final h = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / h;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * y(i) +
      (t3 - 2 * t2 + t) * h * slope(i) +
      (3 * t2 - 2 * t3) * y(i + 1) +
      (t3 - t2) * h * slope(i + 1);
}

/// The index of the last of [xs] that has a next one and is not past [x].
int _before(List<double> xs, double x) {
  var i = 0;
  while (i < xs.length - 2 && x > xs[i + 1]) {
    i++;
  }
  return i;
}

/// The first row below the blade, and the first row of the ember.
const _underRow = 10;
const _emberRow = 16;

/// How far the edges of the blade move apart at [x] for a [gape] of 0 to 1:
/// not at all at 0.5, and never at the tip.
double _part(double gape, double x) =>
    (gape - 0.5) * 0.13 * math.pow(math.max(0, (x - 0.42) / 0.58), 1.4);

OMeshRect _sheet({required double gape, required double ember}) {
  // How many times longer the ember is.
  final reach = math.pow(1.7, 2 * ember - 1).toDouble();
  // The place a row takes its height and color from at x. The ember rows are
  // stretched from the left, less and less towards the right edge, which
  // stays. The top of the ember and the two rows above it follow in part.
  double source(int row, double x) => lerpD(
        x,
        x / (reach + (1 - reach) * x),
        smooth((row - _emberRow + 3) / 4),
      );

  return surface(
    cols: _xs.length,
    rows: _rows.length,
    us: _xs,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      // Rows next to the blade move all the way, the ones further off less,
      // and the row along its middle stays.
      final pull = row < _underRow - 1
          ? -smooth(row / (_underRow - 2))
          : row < _underRow
              ? 0.0
              : 0.5 * smooth((_emberRow - row) / (_emberRow - _underRow));
      return Offset(
        u,
        _curve(_xs, _rows[row].y, source(row, u)) + pull * _part(gape, u),
      );
    },
    color: (row, _, u) {
      final x = source(row, u);
      final i = _before(_xs, x);
      final color = mix(
        _rows[row].color(i),
        _rows[row].color(i + 1),
        (x - _xs[i]) / (_xs[i + 1] - _xs[i]),
      );
      return row == 0 ? fade(color, 0) : color;
    },
  );
}

/// A thread: where it runs, how wide it is at its far end and its color and
/// strength at each of its points.
class _Thread {
  const _Thread(this.xs, this.ys, this.width, this.colors, this.light);

  final List<double> xs;
  final List<double> ys;
  final double width;
  final List<int> colors;
  final List<double> light;
}

const _threads = [
  // The dark thread between the edge of the blade and the light.
  _Thread(
    [0.49, 0.56, 0.64, 0.75],
    [0.621, 0.6378, 0.644, 0.643],
    0.0042,
    [0x8f9ce8, 0x5570d8, 0x3444a0, 0x2a2c50],
    [0, 0.28, 0.34, 0],
  ),
  // The blue thread along the edge of the blade.
  _Thread(
    [0.44, 0.52, 0.6, 0.69],
    [0.588, 0.623, 0.6365, 0.637],
    0.0043,
    [0xe8ecff, 0xb6c8ff, 0x6a94ff, 0x4050a0],
    [0, 0.4, 0.4, 0],
  ),
  // The brightest thread.
  _Thread(
    [0.34, 0.41, 0.5, 0.58, 0.66, 0.74, 0.82],
    [0.594, 0.6215, 0.6465, 0.6575, 0.6632, 0.661, 0.6535],
    0.006,
    [0xf9fcff, 0xf9fdff, 0xf6fcff, 0xdcf0ff, 0xa0c2ff, 0x7f92f0, 0x5a60b0],
    [0, 0.75, 0.9, 0.9, 0.5, 0.2, 0],
  ),
  // The pale violet thread below it.
  _Thread(
    [0.37, 0.45, 0.54, 0.62, 0.69, 0.76, 0.83],
    [0.636, 0.661, 0.676, 0.6823, 0.6815, 0.677, 0.669],
    0.0048,
    [0xe4ecff, 0xeef3ff, 0xeceeff, 0xd6d4ff, 0xbcb4f4, 0x9488d4, 0x5a4a78],
    [0, 0.6, 0.6, 0.75, 0.68, 0.22, 0],
  ),
];

/// Three rows close together, colored along the middle one and clear at the
/// others.
OMeshRect _thread(_Thread thread, double gape, double strength) {
  final from = thread.xs.first;
  final to = thread.xs.last;
  // A stronger thread is a wider one too.
  final width = thread.width * lerpD(0.7, 1.3, strength);
  return surface(
    cols: thread.xs.length,
    rows: 3,
    us: [for (final x in thread.xs) (x - from) / (to - from)],
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final x = lerpD(from, to, u);
      return Offset(
        x,
        _curve(thread.xs, (i) => thread.ys[i], x) +
            (row - 1) * width * lerpD(1.8, 0.85, smooth(1.7 * u)) +
            0.5 * _part(gape, x),
      );
    },
    color: (row, col, _) => fade(
      C(0xff000000 | thread.colors[col]),
      row == 1 ? thread.light[col] * strength * 2 : 0,
    ),
  );
}

/// The rows of the sheet, from the top of the picture down.
const _rows = [
  // The dark above the band.
  _Row(
    [250, 228, 215, 192, 172, 156, 137, 113, 97, 72, 30],
    [0x070707, 0x060908, 0x060c0c, 0x060b0c, 0x070a0e, 0x070a0f],
    [0x080b0f, 0x0b0c0d, 0x0c0d0d, 0x0f0f0f, 0x0e0e0f],
  ),
  // Its brown fringe begins.
  _Row(
    [360, 350, 335, 315, 295, 278, 257, 230, 209, 153, 100],
    [0x0a0d15, 0x0d1019, 0x0f131f, 0x141826, 0x1a1920, 0x1b1a22],
    [0x211c21, 0x221d22, 0x231d22, 0x221c20, 0x1d181b],
  ),
  // The brown fringe.
  _Row(
    [445, 430, 410, 387, 362, 343, 322, 295, 275, 214, 160],
    [0x181c26, 0x1d1f2f, 0x23263e, 0x2c2c45, 0x312b43, 0x373044],
    [0x3f344a, 0x43384c, 0x4a384d, 0x453342, 0x3c2932],
  ),
  // The violet flank.
  _Row(
    [530, 515, 490, 460, 430, 413, 387, 360, 339, 288, 240],
    [0x2d385c, 0x3e4781, 0x50599f, 0x5f65ae, 0x6065a9, 0x6468b2],
    [0x646aae, 0x676bad, 0x696bac, 0x6e6dae, 0x5c5c8e],
  ),
  // The lilac flank.
  _Row(
    [575, 560, 535, 500, 470, 449, 421, 395, 374, 323, 280],
    [0x464e8b, 0x6069b4, 0x7f8bd9, 0x9da5e9, 0x989fe5, 0x959ae5],
    [0x9096df, 0x9197de, 0x9097dd, 0x8a8fd6, 0x7c80c9],
  ),
  // The pale crest.
  _Row(
    [610, 595, 570, 535, 505, 483, 466, 445, 424, 368, 325],
    [0x5b65a9, 0x828ad7, 0xabb3f0, 0xd6d8f9, 0xccccf5, 0xc7c6f5],
    [0xccccf4, 0xcdcff3, 0xc9cbf2, 0xb4b9f3, 0xa5b0ed],
  ),
  // The pink under the crest.
  _Row(
    [625, 610, 590, 555, 530, 520, 513, 497, 477, 425, 372],
    [0x666cb5, 0x8890dd, 0xb3b9f7, 0xe7e6f7, 0xe5e2f7, 0xe8dff6],
    [0xeddaee, 0xedd1e2, 0xeccfe4, 0xcfb8db, 0x918ac6],
  ),
  // The orange edge.
  _Row(
    [640, 625, 605, 575, 552, 548, 549, 535, 518, 469, 418],
    [0x666cb5, 0x8088d7, 0xafb5f4, 0xe8eafb, 0xf3edfb, 0xefe2f6],
    [0xe6bcdb, 0xe599a3, 0xf09a92, 0xe6807a, 0x895960],
  ),
  // The top of the blade.
  _Row(
    [650, 635, 620, 590, 572, 565, 571, 557, 541, 497, 452],
    [0x5a60a9, 0x7a81d2, 0xa3adf3, 0xe7e9fa, 0xf5f2fd, 0xecdef7],
    [0xa48fcc, 0x725879, 0x4a384a, 0x3f313c, 0x2a2229],
  ),
  // Along the middle of the blade.
  _Row(
    [660, 645, 635, 605, 585, 575, 583, 591, 586, 565, 550],
    [0x5059a1, 0x747bcd, 0x97a8f5, 0xe0e6fa, 0xf5f3fe, 0xe4d5f8],
    [0x8882cc, 0x3a345f, 0x30293a, 0x181923, 0x090d16],
  ),
  // The bottom of the blade.
  _Row(
    [665, 655, 645, 617, 597, 586, 599, 621, 623, 615, 610],
    [0x4e579f, 0x6874d0, 0x8ea4f0, 0xd5dff9, 0xf2f5fe, 0xdcddf7],
    [0x7e85dc, 0x3a3a65, 0x302e4a, 0x1d2333, 0x0a1119],
  ),
  // The blue light under the blade.
  _Row(
    [675, 665, 660, 630, 612, 608, 629, 646, 655, 652, 640],
    [0x465199, 0x6171cd, 0x8da3f2, 0xc6d8f8, 0xf0f1fd, 0xeff0fd],
    [0xd8e3fb, 0x88a8f7, 0x5f71d2, 0x323560, 0x131520],
  ),
  // The pale light around the threads.
  _Row(
    [690, 680, 675, 650, 630, 641, 661, 671, 673, 665, 665],
    [0x404c94, 0x6070d2, 0x8ba2f4, 0xbbd1fb, 0xe8eefd, 0xecf0fd],
    [0xe5ecfa, 0xb9c4f8, 0x908fe2, 0x3b3e70, 0x191a25],
  ),
  // The violet light.
  _Row(
    [715, 705, 700, 685, 672, 673, 682, 692, 694, 690, 690],
    [0x4150a1, 0x6474d6, 0x7b8eea, 0x9cb0f5, 0xc7d4fc, 0xd5dafc],
    [0xcaccfa, 0xafabe9, 0x8c83c8, 0x463c5b, 0x201a22],
  ),
  // The violet fade.
  _Row(
    [740, 730, 722, 710, 705, 702, 704, 710, 714, 715, 720],
    [0x4654a7, 0x5d6dcf, 0x6b79dc, 0x7b8ae6, 0x8c98e8, 0x98a0eb],
    [0x9a99e2, 0x9085cb, 0x78699e, 0x3f3042, 0x171317],
  ),
  // The warm haze.
  _Row(
    [780, 765, 755, 740, 735, 735, 735, 740, 744, 750, 755],
    [0x59539a, 0x5c5aa7, 0x5f5aa5, 0x6462b5, 0x6a69b7, 0x706ab4],
    [0x786bac, 0x705d89, 0x604862, 0x2b1e22, 0x0e0c0c],
  ),
  // The top of the ember.
  _Row(
    [835, 820, 805, 785, 775, 770, 770, 775, 778, 789, 800],
    [0x5c3d44, 0x5c3c45, 0x604153, 0x62475f, 0x5f4867, 0x674d74],
    [0x634761, 0x553a44, 0x422c32, 0x171314, 0x050403],
  ),
  // The bright upper part of the ember.
  _Row(
    [922, 902, 876, 852, 830, 816, 817, 832, 840, 862, 882],
    [0xd8674e, 0xe46d56, 0xdb6755, 0xc45d4f, 0x9e4d4a, 0x764143],
    [0x583537, 0x322120, 0x1f1615, 0x070707, 0x030201],
  ),
  // The core of the ember.
  _Row(
    [978, 955, 928, 893, 862, 841, 838, 852, 860, 882, 902],
    [0xfa9265, 0xfb9b6d, 0xfb946f, 0xf97c5e, 0xc65445, 0x853f39],
    [0x512d2d, 0x26181b, 0x151110, 0x060604, 0x030201],
  ),
  // The lower edge of the ember.
  _Row(
    [1045, 1010, 966, 922, 882, 862, 864, 885, 897, 920, 940],
    [0xfa8258, 0xfb6644, 0xf06a48, 0xf26446, 0xc45141, 0x823932],
    [0x3e2422, 0x17120e, 0x0f0b08, 0x050503, 0x020201],
  ),
  // The dark below it.
  _Row(
    [1120, 1065, 1020, 974, 944, 920, 906, 920, 928, 950, 970],
    [0x5a1a10, 0x40130b, 0x3a120b, 0x401812, 0x321711, 0x2e1a15],
    [0x1f1411, 0x100c09, 0x0a0805, 0x030201, 0x020202],
  ),
  // The bottom of the picture.
  _Row(
    [1180, 1140, 1100, 1050, 1020, 1010, 1010, 1010, 1010, 1010, 1010],
    [0x0a0302, 0x0a0302, 0x0a0302, 0x0a0302, 0x1a0c0c, 0x0b0703],
    [0x0b0704, 0x070504, 0x060604, 0x030201, 0x030303],
  ),
];
