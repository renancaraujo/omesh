import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const orbitGrain = OMeshGrain(
  amount: 0.022,
  scatter: 0.6,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.35,
);

/// A tilted loop of light with a white-hot spot on its left and a hair-thin
/// thread over two stretches of its right side; the upper thread widens into
/// a blue tail that leaves the picture.
final GalleryEntry orbitEntry = stillLayers(
  'Orbit',
  'Nine rings around a point inside the loop, dark up to a bright crest and '
      'down to black, with two thin threads of light over its right side.',
  (k) => [
    _ring(k[0], k[1]),
    _filament(_upper, k[0], k[1], tail: smooth(k[1] * 2)),
    _filament(_lower, k[0], k[1]),
  ],
  knobs: const [Knob('Softness', 0.5), Knob('Tilt', 0.5)],
  aspect: _width / _height,
);

// Lengths are in units of a picture 816 wide and 1456 high.
const double _width = 816;
const double _height = 1456;

/// The point inside the loop that every column of the ring starts from.
const _center = Offset(430, 700);

/// The row of the ring that carries the crest, the brightest line.
const _crest = 5;

/// The direction of the loop's long axis.
const _axis = -0.95;

/// The point [r] away from the center at [angle], as a fraction of the
/// picture. [tilt] squeezes the loop across its long axis, or opens it.
Offset _place(double angle, double r, double tilt) {
  final squeeze =
      tilt < 0.5 ? lerpD(0.8, 1, tilt * 2) : lerpD(1, 1.16, tilt * 2 - 1);
  final along = r * math.cos(angle - _axis);
  final across = r * math.sin(angle - _axis) * squeeze;
  final x = along * math.cos(_axis) - across * math.sin(_axis);
  final y = along * math.sin(_axis) + across * math.cos(_axis);
  return Offset((_center.dx + x) / _width, (_center.dy + y) / _height);
}

/// How far the glow reaches from the crest, as a factor.
double _reach(double softness) => softness < 0.5
    ? lerpD(0.6, 1, softness * 2)
    : lerpD(1, 1.45, softness * 2 - 1);

/// How far the glow reaches from the crest towards the center, as a power.
double _reachIn(double softness) =>
    softness < 0.5 ? _reach(softness) : lerpD(1, 1.2, softness * 2 - 1);

/// The slope of a smooth curve through three points at the middle one.
double _slope(
  double x0,
  double y0,
  double x1,
  double y1,
  double x2,
  double y2,
) {
  final before = (y1 - y0) / (x1 - x0);
  final after = (y2 - y1) / (x2 - x1);
  return (before * (x2 - x1) + after * (x1 - x0)) / (x2 - x0);
}

/// A smooth curve through [count] points, read at [x].
double _curve(
  double x,
  int count,
  double Function(int i) xs,
  double Function(int i) ys,
) {
  var i = 1;
  while (i < count - 3 && x > xs(i + 1)) {
    i++;
  }
  final span = xs(i + 1) - xs(i);
  final t = (x - xs(i)) / span;
  final from =
      _slope(xs(i - 1), ys(i - 1), xs(i), ys(i), xs(i + 1), ys(i + 1)) * span;
  final to =
      _slope(xs(i), ys(i), xs(i + 1), ys(i + 1), xs(i + 2), ys(i + 2)) * span;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * ys(i) +
      (t3 - 2 * t2 + t) * from +
      (3 * t2 - 2 * t3) * ys(i + 1) +
      (t3 - t2) * to;
}

/// The distance of a [row] of the ring from the center at [degrees].
double _radius(int row, double degrees, double softness) {
  final n = _spokes.length;
  final out = _reach(softness);
  final inward = _reachIn(softness);
  // Spokes wrap around, and the curve reads one past each end.
  double angle(int i) => _spokes[i % n].$1 + 360.0 * (i / n).floor();
  double at(int i) {
    final (spoke, radii, _) = _spokes[i % n];
    final crest = radii[_crest - 1];
    final r = radii[row - 1];
    final sharp = (_sharp[spoke] ?? crest) / crest;
    return lerpD(sharp, 1, smooth(softness * 2)) *
        (row < _crest
            ? crest * math.pow(r / crest, inward)
            : crest + (r - crest) * out);
  }

  return _curve(
    degrees,
    n + 4,
    (i) => angle(i - 2 + n) - 360,
    (i) => at(i - 2 + n),
  );
}

/// The loop: a column for each entry of [_spokes], and rows that start at
/// the center, climb to the crest and fall to black outside it.
OMeshRect _ring(double softness, double tilt) {
  final n = _spokes.length;
  return surface(
    cols: n + 1,
    rows: _spokes.first.$2.length + 1,
    us: [for (final s in _spokes) s.$1 / 360, 1],
    closed: true,
    bg: black,
    space: OMeshColorSpace.linear,
    at: (row, u) => _place(
      u * tau,
      row == 0 ? 0 : _radius(row, u * 360, softness),
      tilt,
    ),
    color: (row, col, _) =>
        row == 0 ? _deep : C(0xff000000 | _spokes[col % n].$3[row - 1]),
  );
}

/// A thread of light beside the crest: see-through on both edges, lit down
/// the middle. Each stop is an angle in degrees, a distance from the center,
/// the reach of the light inwards and outwards, and its color. A low
/// [softness] draws the thread in towards the crest; [tail] is the opacity of
/// the last four stops.
OMeshRect _filament(
  List<(double, double, double, double, C)> stops,
  double softness,
  double tilt, {
  double tail = 1,
}) {
  final n = stops.length;
  final first = stops.first.$1;
  final last = stops.last.$1;
  final reach = math.min<double>(_reach(softness), 1);
  double read(double x, double Function(int i) y) {
    // One more point past each end, on a straight line.
    double beyond(double Function(int i) f, int i) => i == 0
        ? 2 * f(0) - f(1)
        : i == n + 1
            ? 2 * f(n - 1) - f(n - 2)
            : f(i - 1);
    return _curve(
      x,
      n + 2,
      (i) => beyond((j) => stops[j].$1, i),
      (i) => beyond(y, i),
    );
  }

  return surface(
    cols: n,
    rows: 3,
    us: [for (final s in stops) (s.$1 - first) / (last - first)],
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final degrees = lerpD(first, last, u);
      final side = switch (row) {
        0 => -read(degrees, (i) => stops[i].$3),
        1 => 0.0,
        _ => read(degrees, (i) => stops[i].$4),
      };
      final crest = _radius(_crest, degrees, 0.5);
      final off = (read(degrees, (i) => stops[i].$2) - crest) * reach;
      final r = _radius(_crest, degrees, softness) + off + side;
      return _place(degrees / 360 * tau, r, tilt);
    },
    color: (row, col, _) {
      final color = fade(stops[col].$5, col < n - 4 ? 1 : tail);
      return row == 1 ? color : fade(color, 0);
    },
  );
}

/// The thread over the top right, which widens into a blue tail.
const _upper = <(double, double, double, double, C)>[
  (291, 465, 5, 4, C(0x00c080ff)),
  (297, 468, 4, 3, C(0xe0dca0fc)),
  (304, 461.2, 2.6, 2.2, C(0xfff2c4ff)),
  (310, 448.6, 2.4, 2.4, C(0xfff8d6ff)),
  (316, 436.7, 3.2, 3.2, C(0xfffadcff)),
  (320, 430.5, 4.5, 5, C(0xffd8b0ff)),
  (324, 426, 6.5, 9, C(0xf08055f0)),
  (328, 424.4, 10, 13, C(0xf0522ed8)),
  (332, 426.6, 13, 14, C(0xb83822bc)),
  (337, 434, 15, 14, C(0x482c1c98)),
  (344, 446, 16, 14, C(0x002c1c98)),
];

/// The thread along the lower right.
const _lower = <(double, double, double, double, C)>[
  (26, 326.5, 4, 4, C(0x00e0c0ff)),
  (34, 327.5, 4, 3.5, C(0xb0e8ccfc)),
  (40, 329.2, 2.8, 2.6, C(0xe0f6d8f8)),
  (45, 331.4, 2.2, 2.2, C(0xd8f8d6f4)),
  (50, 335.2, 2, 2, C(0xccf4cef0)),
  (56, 341.2, 2, 2, C(0xd0f0c8ec)),
  (63, 351.8, 2, 2, C(0xb8ecc2ec)),
  (71, 367.6, 2.2, 2.4, C(0x90e8c0f0)),
  (79, 385.2, 2.4, 2.6, C(0x50e4bcf4)),
  (88, 410.8, 2.6, 2.8, C(0x00e0b8f8)),
];

/// The color at the center.
const _deep = C(0xff000119);

/// The distance of the crest from the center at its sharpest, for the spokes
/// where that differs from [_spokes]: a rounder left side.
const _sharp = <int, double>{
  131: 525,
  140: 474,
  147: 437,
  154: 412,
  162: 394,
  170: 387,
  182: 392,
};

/// The spokes of the loop: an angle in degrees, clockwise from the right,
/// the distance of each row from the center, and its color.
const _spokes = <(int, List<double>, List<int>)>[
  (
    0,
    [214, 292, 316, 328, 338, 351.6, 373.2, 406, 490],
    [
      0x060219,
      0x170840,
      0x33177b,
      0x5d26bb,
      0x8632e0,
      0x5c17a6,
      0x2d0564,
      0x190444,
      0x000000,
    ],
  ),
  (
    15,
    [225, 288, 308, 318, 328, 342.2, 364.1, 393, 452],
    [
      0x07021c,
      0x180f57,
      0x3525a8,
      0x714deb,
      0xa168f0,
      0x4f26d5,
      0x1a0a7b,
      0x06022e,
      0x000000,
    ],
  ),
  (
    28,
    [247, 290, 308, 317, 327, 336.4, 348.6, 368, 420],
    [
      0x090224,
      0x161465,
      0x2f34ba,
      0x6963ef,
      0xc6a6f5,
      0x5e49e5,
      0x19168f,
      0x08043a,
      0x000000,
    ],
  ),
  (
    40,
    [268, 302, 314, 322, 328, 336.5, 343.3, 357, 392],
    [
      0x0b042a,
      0x171b75,
      0x2e3cc3,
      0x6a68f0,
      0xcbb0f3,
      0x5d51e0,
      0x1f2096,
      0x080738,
      0x000000,
    ],
  ),
  (
    50,
    [260, 306, 320, 326, 332, 339.4, 344.8, 355.6, 387],
    [
      0x0b0327,
      0x18116e,
      0x3433c8,
      0x625aeb,
      0x9b7ff5,
      0x7a5edc,
      0x413ecd,
      0x0c0d48,
      0x000000,
    ],
  ),
  (
    72,
    [275, 326, 340, 351, 364, 373.4, 381, 392, 422],
    [
      0x11011f,
      0x2b0764,
      0x4b1ebc,
      0x8855f1,
      0xd2acfa,
      0x8c68e6,
      0x4738cb,
      0x110742,
      0x000000,
    ],
  ),
  (
    86,
    [300, 350, 370, 384, 405.5, 421, 432.4, 444, 476],
    [
      0x110019,
      0x34045d,
      0x5e1ab3,
      0x934bed,
      0xe4c8fb,
      0x814fe8,
      0x2f137b,
      0x160532,
      0x000000,
    ],
  ),
  (
    100,
    [304, 382, 416, 444, 464, 482.8, 499.5, 518, 556],
    [
      0x140018,
      0x400460,
      0x771ac3,
      0xba6ef7,
      0xe5c0fe,
      0xa146f1,
      0x42117f,
      0x180318,
      0x000000,
    ],
  ),
  (
    112,
    [262, 390, 440, 482, 514, 537, 553.7, 579, 612],
    [
      0x13032a,
      0x40045a,
      0x7610b1,
      0xba4bf8,
      0xe4affd,
      0xb947f6,
      0x610f8b,
      0x1c021a,
      0x000000,
    ],
  ),
  (
    122,
    [228, 350, 430, 490, 538, 562.8, 582.8, 612, 654],
    [
      0x0e073b,
      0x3b0567,
      0x7514b7,
      0xb740f7,
      0xd882fc,
      0xb635f5,
      0x5b0c7c,
      0x1b0212,
      0x000000,
    ],
  ),
  (
    131,
    [160, 290, 370, 440, 510, 548, 582.1, 614, 660],
    [
      0x03083a,
      0x261684,
      0x622ac9,
      0x9c49ea,
      0xc874fa,
      0xa52bec,
      0x4b086a,
      0x1b020f,
      0x000000,
    ],
  ),
  (
    140,
    [145, 240, 306, 374, 424, 493.8, 547.5, 592, 660],
    [
      0x020943,
      0x161e8d,
      0x4342da,
      0x8f8ef7,
      0xcfbafd,
      0xa745f0,
      0x50097a,
      0x2d0340,
      0x000000,
    ],
  ),
  (
    147,
    [132, 230, 286, 338, 383, 446, 502, 570, 660],
    [
      0x020942,
      0x16269d,
      0x3c4ee0,
      0x9aabf9,
      0xdfdefe,
      0xaa72f9,
      0x6812ba,
      0x3a075e,
      0x000000,
    ],
  ),
  (
    154,
    [122, 214, 272, 326, 361, 432, 496, 570, 655],
    [
      0x02093f,
      0x132497,
      0x3751de,
      0x9db3fa,
      0xcad3fd,
      0x8956f1,
      0x5712ac,
      0x28084c,
      0x000000,
    ],
  ),
  (
    162,
    [116, 205, 262, 314, 359, 415, 490, 560, 650],
    [
      0x02083f,
      0x12218e,
      0x2f45d2,
      0x5f69f1,
      0x9e93fa,
      0x6e44ed,
      0x521bb6,
      0x220b4b,
      0x000000,
    ],
  ),
  (
    170,
    [112, 200, 258, 316, 374, 437.8, 497.5, 556, 640],
    [
      0x02083b,
      0x111a7c,
      0x2a31b9,
      0x463ddc,
      0x7055f1,
      0x4e21ca,
      0x3b1997,
      0x180a3d,
      0x000000,
    ],
  ),
  (
    182,
    [108, 192, 248, 314, 400, 452, 502, 550, 620],
    [
      0x040737,
      0x0a0e5c,
      0x191675,
      0x231785,
      0x3721a5,
      0x3822a5,
      0x23156a,
      0x0d0829,
      0x000000,
    ],
  ),
  (
    196,
    [115, 200, 260, 325, 395, 440, 480, 530, 600],
    [
      0x060432,
      0x09043a,
      0x0c0537,
      0x13022f,
      0x160330,
      0x12022d,
      0x110327,
      0x070111,
      0x000000,
    ],
  ),
  (
    220,
    [140, 235, 300, 345, 378, 398, 414, 432, 462],
    [
      0x040322,
      0x050215,
      0x080210,
      0x080112,
      0x06000f,
      0x020006,
      0x010004,
      0x000002,
      0x000000,
    ],
  ),
  (
    250,
    [160, 270, 330, 352, 368, 386, 402, 420, 452],
    [
      0x020113,
      0x02000a,
      0x080113,
      0x090125,
      0x0d042f,
      0x0c0222,
      0x060212,
      0x020106,
      0x000000,
    ],
  ),
  (
    266,
    [240, 350, 380, 395, 406, 417.5, 432, 450, 480],
    [
      0x01000b,
      0x080115,
      0x0d0433,
      0x180b59,
      0x1d0b62,
      0x150544,
      0x090422,
      0x04020f,
      0x000000,
    ],
  ),
  (
    282,
    [326, 398, 420, 434, 446, 457.1, 467.5, 480, 510],
    [
      0x060212,
      0x180632,
      0x29125a,
      0x412a97,
      0x5f3dcc,
      0x3f2199,
      0x1c0d4c,
      0x0b0623,
      0x000000,
    ],
  ),
  (
    294,
    [340, 412, 436, 452, 466, 473.5, 480.9, 492, 515],
    [
      0x0c0116,
      0x2e064e,
      0x521a90,
      0x793dd1,
      0xb277f3,
      0x7443c9,
      0x2e146c,
      0x170334,
      0x000000,
    ],
  ),
  (
    303,
    [325, 400, 432, 452, 461.5, 464.5, 469, 476, 502],
    [
      0x0f0219,
      0x370757,
      0x601a9e,
      0x873ad2,
      0x8c46da,
      0x662eb8,
      0x461396,
      0x2c0552,
      0x000000,
    ],
  ),
  (
    312,
    [292, 375, 412, 430, 444.3, 447.2, 451.5, 459, 488],
    [
      0x0c0117,
      0x2e054e,
      0x5b1a99,
      0x682bb6,
      0x7c44c8,
      0x5e2cac,
      0x390e82,
      0x1d0336,
      0x000000,
    ],
  ),
  (
    322,
    [285, 365, 400, 414, 428.5, 433, 436.8, 443, 462],
    [
      0x0e0219,
      0x2c0851,
      0x52269a,
      0x5c2cb0,
      0x6a3ec4,
      0x6446cc,
      0x2c1685,
      0x120237,
      0x000000,
    ],
  ),
  (
    332,
    [248, 342, 364, 378, 388, 403.6, 418, 430, 470],
    [
      0x0b0216,
      0x25083f,
      0x3e156c,
      0x571b90,
      0x611794,
      0x3c0a6d,
      0x261476,
      0x180a58,
      0x000000,
    ],
  ),
  (
    342,
    [252, 328, 348, 357, 367, 378.4, 390.6, 410, 490],
    [
      0x0d0119,
      0x240946,
      0x421577,
      0x591d96,
      0x68199f,
      0x4a0a65,
      0x2c0349,
      0x1a0339,
      0x000000,
    ],
  ),
];
