import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const darkLensGrain = OMeshGrain(
  amount: 0.016,
  scatter: 0.4,
  shadows: 1.2,
);

/// The size, in units, of the picture the curl is laid out on.
const _w = 816.0;
const _h = 1456.0;

final GalleryEntry darkLensEntry = stillLayers(
  'Dark Lens',
  'Curved bands of violet and black, with a hairpin of light around the tip '
      'of the lens and a hair-thin streak above it.',
  (k) {
    final open = lerpD(-0.05, 0.09, k[0]);
    return [_flow(open, k[2]), _curl(open, k[1]), _hair()];
  },
  knobs: const [
    Knob('Opening', 0.05 / 0.14),
    Knob('Halo', 0.5),
    Knob('Veil', 0.5),
  ],
  aspect: _w / _h,
);

/// A smooth curve through [points], walked evenly as [u] goes from 0 to 1.
Offset _through(List<Offset> points, double u) {
  final last = points.length - 1;
  final s = u * last;
  final i = s.floor().clamp(0, last - 1);
  final t = s - i;
  final a = points[i];
  final b = points[i + 1];
  final ta = i == 0 ? b - a : (b - points[i - 1]) / 2;
  final tb = i == last - 1 ? b - a : (points[i + 2] - a) / 2;
  final t2 = t * t;
  final t3 = t2 * t;
  return a * (2 * t3 - 3 * t2 + 1) +
      ta * (t3 - 2 * t2 + t) +
      b * (3 * t2 - 2 * t3) +
      tb * (t3 - t2);
}

/// How much of the opening a point at [x] takes: none at the tip of the lens,
/// all of it at the right edge.
double _give(double x) =>
    math.pow(math.max(0, (x - 0.28) / 0.72), 1.4).toDouble();

/// Where the columns of the bands stand.
const _xs = [-.01, .202, .288, .368, .456, .554, .656, .748, .858, 1.01];

/// The height of each band at each column, top to bottom.
const _ys = [
  // The veil.
  [.237, .234, .230, .225, .216, .203, .182, .159, .130, .082],
  [.375, .371, .368, .364, .353, .335, .310, .287, .247, .180],
  [.432, .426, .415, .402, .386, .363, .338, .319, .291, .258],
  [.465, .450, .440, .427, .412, .391, .369, .348, .322, .283],
  [.490, .466, .455, .443, .429, .411, .391, .370, .344, .302],
  [.508, .488, .479, .467, .453, .434, .411, .387, .355, .311],
  // The crest of the sweep.
  [.519, .504, .498, .489, .475, .453, .428, .402, .365, .319],
  [.533, .518, .511, .502, .483, .462, .438, .409, .375, .333],
  [.556, .538, .530, .520, .491, .467, .447, .418, .386, .349],
  // The hollow on the left, and the top of the lens.
  [.601, .560, .571, .548, .516, .489, .464, .442, .418, .389],
  // The floor of the lens.
  [.639, .611, .615, .613, .600, .584, .563, .532, .507, .450],
  [.668, .642, .642, .630, .622, .615, .589, .565, .536, .489],
  [.694, .670, .670, .652, .647, .635, .613, .589, .558, .522],
  [.721, .694, .694, .677, .673, .665, .639, .618, .589, .560],
  [.749, .721, .718, .702, .699, .689, .665, .646, .615, .592],
  // The crest of the haze.
  [.800, .757, .748, .744, .745, .723, .695, .674, .637, .608],
  [.842, .805, .795, .783, .771, .745, .714, .692, .656, .622],
  [.867, .832, .819, .807, .790, .762, .731, .706, .671, .639],
  [.889, .853, .839, .826, .809, .780, .747, .723, .687, .654],
  [.913, .872, .859, .843, .828, .800, .768, .743, .709, .677],
  [.940, .900, .886, .872, .855, .827, .795, .771, .741, .711],
  [.990, .952, .938, .923, .907, .880, .847, .822, .792, .762],
];

/// The rows of the crest of the sweep and of the floor of the lens.
const _crest = 6;
const _floor = 10;

/// The color of each band at each column.
const _tints = [
  [
    0x000000, 0x000000, 0x000000, 0x000000, 0x000000, 0x000000, //
    0x000000, 0x000000, 0x000000, 0x000000,
  ],
  [
    0x16020a, 0x18030c, 0x17010a, 0x1c0310, 0x200417, 0x220518, //
    0x200316, 0x200314, 0x1f0310, 0x110205,
  ],
  [
    0x2f0c49, 0x330e48, 0x350d47, 0x350a42, 0x370d41, 0x350a38, //
    0x320831, 0x2f0631, 0x350a38, 0x320c3c,
  ],
  [
    0x4b28a6, 0x57239e, 0x5b1d97, 0x591988, 0x531a81, 0x501775, //
    0x4b1567, 0x42125d, 0x3f1865, 0x3c1e68,
  ],
  [
    0x7246e2, 0x7d3ddd, 0x7d32d7, 0x792cce, 0x7128c0, 0x742cc4, //
    0x732cc0, 0x682cb6, 0x6531c1, 0x592eba,
  ],
  [
    0x956bfa, 0xb591fc, 0xb48dfd, 0xae7efd, 0xad82fc, 0xaf87fb, //
    0xac80fd, 0xa06cf8, 0x8c50ee, 0x6e3cd7,
  ],
  [
    0xa782fa, 0xceb7fd, 0xd2c0fd, 0xd8ccfd, 0xdbccfd, 0xe3d5fb, //
    0xdfc6fc, 0xc79ffa, 0x985bf7, 0x6537ce,
  ],
  [
    0xa178fc, 0xd0bffd, 0xdad0fb, 0xddd6fd, 0xe4cafc, 0xddc0fb, //
    0xddb0fc, 0xca83f5, 0x9a4eea, 0x5e2cba,
  ],
  [
    0x844eed, 0x9876fb, 0x9a78fc, 0x9c7cfa, 0xcab9fb, 0xd6a5fc, //
    0xd47bed, 0xe26aea, 0xa62cb0, 0x541054,
  ],
  [
    0x5f2fbb, 0x7040d8, 0x120410, 0x060104, 0x020001, 0x000000, //
    0x050102, 0x080102, 0x080001, 0x040000,
  ],
  [
    0x6d2db7, 0xa256ff, 0x1c0209, 0x160102, 0x0e0102, 0x0a0100, //
    0x060000, 0x030200, 0x060000, 0x020001,
  ],
  [
    0x872fc1, 0xd276ff, 0x5c0418, 0x520210, 0x390309, 0x2c020e, //
    0x1e0310, 0x1b0310, 0x1e0218, 0x210222,
  ],
  [
    0xa144db, 0xd464fa, 0xf355e2, 0xd6125a, 0x7b0622, 0x5b0c4b, //
    0x3e0f4e, 0x350e49, 0x2b0d42, 0x301867,
  ],
  [
    0xb264f2, 0xee5ce2, 0xef3ebc, 0xe03cbc, 0xc440cc, 0xb046d6, //
    0x6e2ca7, 0x53248e, 0x3b1f81, 0x3e259b,
  ],
  [
    0xba82f8, 0xe487f7, 0xec74f0, 0xe25ae0, 0xd462ea, 0xb859e7, //
    0x903fd3, 0x6331bd, 0x4c29ac, 0x3f269c,
  ],
  [
    0xc8a7fd, 0xddb0fd, 0xdd9bfd, 0xd593fd, 0xc994fd, 0xb37cfd, //
    0x9557f6, 0x7b46e8, 0x5b33c6, 0x3a2089,
  ],
  [
    0xb98afc, 0xcca5fd, 0xc598fd, 0xbd8ffd, 0xab77fe, 0x9b66f9, //
    0x8d57f3, 0x6a3dd8, 0x542fbb, 0x311866,
  ],
  [
    0x824ae2, 0xa162f9, 0xa167f9, 0x9558f1, 0x8243e1, 0x723dd6, //
    0x6538ce, 0x4e2ba9, 0x41238e, 0x2a0b3c,
  ],
  [
    0x522594, 0x5e2cac, 0x6130b4, 0x5d2eb0, 0x4e228c, 0x492084, //
    0x441f84, 0x3a1862, 0x371557, 0x240427,
  ],
  [
    0x2b0625, 0x2f0930, 0x31082e, 0x300830, 0x280424, 0x270522, //
    0x2a0628, 0x2a0628, 0x280728, 0x160210,
  ],
  [
    0x0e0102, 0x0f0102, 0x0f0102, 0x0f0102, 0x0f0102, 0x0f0103, //
    0x0f0104, 0x0e0104, 0x0d0104, 0x070102,
  ],
  [
    0x000000, 0x000000, 0x000000, 0x000000, 0x000000, 0x000000, //
    0x000000, 0x000000, 0x000000, 0x000000,
  ],
];

/// The bands of light and dark that cross the whole picture.
///
/// [open] lowers everything from the floor of the lens down, more and more
/// to the right. [veil] sets how high the glow above the sweep climbs.
OMeshRect _flow(double open, double veil) {
  final climb =
      veil < 0.5 ? lerpD(0.45, 1, veil * 2) : lerpD(1, 1.9, veil * 2 - 1);
  double height(int row, int col) {
    final y = _ys[row][col];
    if (row < _crest) return lerpD(_ys[_crest][col], y, climb);
    return row < _floor ? y : y + open * _give(_xs[col]);
  }

  final rows = [
    for (var r = 0; r < _ys.length; r++)
      [for (var c = 0; c < _xs.length; c++) Offset(_xs[c], height(r, c))],
  ];
  return surface(
    cols: _xs.length,
    rows: rows.length,
    bg: black,
    smoothColors: false,
    at: (row, u) => _through(rows[row], u),
    color: (row, col, _) => C(0xff000000 | _tints[row][col]),
  );
}

/// One column of the curl: a point on the line of light, and what lies along
/// a path from inside the lens, through that point, out into the haze.
class _Rib {
  const _Rib(this.line, this.heart, this.angle, this.reach, this.colors);

  final Offset line;

  /// Where the column starts, inside the lens.
  final Offset heart;

  /// Which way the column leaves the lens: degrees, clockwise from pointing
  /// right.
  final double angle;

  /// How far from the line the rows between it and the heart are, then the
  /// rows outside it.
  final List<double> reach;
  final List<int> colors;

  /// The place of a row, with the rows outside the line [spread] times as
  /// far from it.
  Offset at(int row, double spread) {
    final Offset p;
    if (row == 0) {
      p = heart;
    } else if (row < 4) {
      final inward = heart - line;
      p = line + inward * (reach[row - 1] / inward.distance);
    } else if (row == 4) {
      p = line;
    } else {
      p = line +
          Offset.fromDirection(angle * math.pi / 180, reach[row - 2] * spread);
    }
    return Offset(p.dx / _w, p.dy / _h);
  }
}

/// Where the halo spreads most, counted in columns.
const _glow = 9.5;

/// From the right edge along the top of the lens, around its tip and into
/// the haze below.
const _ribs = [
  _Rib(
    Offset(830, 531),
    Offset(845, 572),
    248,
    [30, 19, 10, 12, 19.5, 27, 34],
    [
      0x00130101, 0xff280205, 0xff45020e, 0xff68031a, //
      0xff86042e, 0xff6e0329, 0xff5a042c, 0xff531050,
      0x005c1f8d,
    ],
  ),
  _Rib(
    Offset(735, 568),
    Offset(750, 608),
    248,
    [26, 13, 5, 9, 16, 20, 27],
    [
      0x00140101, 0xff3d0209, 0xff880320, 0xffc80c4a, //
      0xffd0146c, 0xffb80b50, 0xff9a0c50, 0xff92187c,
      0x008f36c6,
    ],
  ),
  _Rib(
    Offset(655, 599),
    Offset(669, 635),
    248,
    [24, 15, 6, 6, 12, 18, 26],
    [
      0x00120102, 0xff500210, 0xffbc0433, 0xffec30a8, //
      0xfff44cd8, 0xffe82fae, 0xffd336bc, 0xffbb53df,
      0x00b57af6,
    ],
  ),
  _Rib(
    Offset(606, 619),
    Offset(619, 651),
    248,
    [22, 12, 6, 8, 15, 22, 31],
    [
      0x00140105, 0xff420414, 0xffc00c58, 0xfff050d0, //
      0xfff076f0, 0xffe078f3, 0xffcd7ef4, 0xffcda0fb,
      0x00ccabfd,
    ],
  ),
  _Rib(
    Offset(512, 658),
    Offset(526, 691),
    247,
    [21, 10, 5, 8, 16, 23, 31],
    [
      0x000c0104, 0xff280426, 0xff701e76, 0xffca6aec, //
      0xffda94fd, 0xffdabbfd, 0xffe5ccfd, 0xffe3cffc,
      0x00d6befd,
    ],
  ),
  _Rib(
    Offset(400, 709),
    Offset(417, 743),
    243,
    [19, 10, 4, 7, 15, 22, 30],
    [
      0x00090100, 0xff2e0831, 0xff672bab, 0xff9a60f0, //
      0xffbc9cfd, 0xffdac4fe, 0xffe2cafa, 0xffddcefe,
      0x00d9c9fd,
    ],
  ),
  _Rib(
    Offset(320, 757),
    Offset(340, 789),
    239,
    [20, 10, 4, 8, 17, 24, 33],
    [
      0x000a0101, 0xff220422, 0xff49125d, 0xff823ad1, //
      0xffb088fb, 0xff9878fb, 0xffb0a0fd, 0xffcfc8fe,
      0x00e2dafd,
    ],
  ),
  _Rib(
    Offset(248, 800),
    Offset(282, 831),
    234,
    [25, 13, 5, 4, 20, 30, 45],
    [
      0x00100104, 0xff240523, 0xff582288, 0xffbc96f8, //
      0xffdec8ff, 0xffb8a8fb, 0xff936cf8, 0xff9771fc,
      0x00ad90fb,
    ],
  ),
  _Rib(
    Offset(202, 840),
    Offset(259, 853),
    220,
    [32, 16, 6, 8, 26, 38, 54],
    [
      0x001b020b, 0xff2f0729, 0xff7129a4, 0xffb085f5, //
      0xffe8dcff, 0xffc2b6fc, 0xff8256e2, 0xff7744d0,
      0x007850dc,
    ],
  ),
  _Rib(
    Offset(175, 876),
    Offset(255, 869),
    196,
    [46, 25, 10, 8, 42, 64, 100],
    [
      0x0021030a, 0xff39082b, 0xff8f2aa9, 0xffc07ef6, //
      0xffeeeeff, 0xffd3d2fa, 0xff976aee, 0xff7946d1,
      0x006034c2,
    ],
  ),
  _Rib(
    Offset(174, 903),
    Offset(262, 876),
    170,
    [56, 32, 14, 22, 50, 80, 152],
    [
      0x00240109, 0xff470529, 0xffac279d, 0xffdc6aef, //
      0xffefe0fe, 0xffe0d1fd, 0xffc8a6fd, 0xffae76fc,
      0x007732c5,
    ],
  ),
  _Rib(
    Offset(192, 929),
    Offset(277, 880),
    136,
    [60, 37, 16, 24, 45, 72, 128],
    [
      0x00230107, 0xff500524, 0xffba2189, 0xffef65ea, //
      0xfff0d2fd, 0xffeac7fd, 0xffe8b4fd, 0xffdd7ff5,
      0x00d470f1,
    ],
  ),
  _Rib(
    Offset(222, 944),
    Offset(294, 881),
    115,
    [56, 34, 16, 14, 46, 62, 115],
    [
      0x00220205, 0xff580318, 0xffcb197c, 0xffe94dd4, //
      0xfff2a6f7, 0xfff0a4f9, 0xfff468ec, 0xfff152e1,
      0x00ea80f4,
    ],
  ),
  _Rib(
    Offset(256, 954),
    Offset(309, 880),
    108,
    [56, 33, 16, 14, 42, 66, 104],
    [
      0x001b0201, 0xff50020d, 0xffbc0b48, 0xffe931b5, //
      0xfff25ae3, 0xfff248d5, 0xfff038b8, 0xffee48d2,
      0x00ea78f6,
    ],
  ),
  _Rib(
    Offset(279, 957),
    Offset(322, 876),
    103,
    [56, 35, 18, 14, 40, 65, 98],
    [
      0x00170203, 0xff47020a, 0xffa4052a, 0xffd91567, //
      0xffec26a4, 0xffeb2193, 0xffe92692, 0xffe842c6,
      0x00e77af8,
    ],
  ),
  _Rib(
    Offset(306, 955),
    Offset(337, 870),
    97,
    [56, 36, 18, 14, 38, 57, 95],
    [
      0x00130002, 0xff360207, 0xff740314, 0xffb50531, //
      0xffd31055, 0xffd8135a, 0xffdd2180, 0xffde39ba,
      0x00e374f6,
    ],
  ),
  _Rib(
    Offset(366, 940),
    Offset(375, 858),
    82,
    [52, 31, 14, 15, 38, 58, 97],
    [
      0x000a0201, 0xff1f0204, 0xff40030b, 0xff5f0310, //
      0xff7b031b, 0xff9b0b3d, 0xffb62089, 0xffc43cc8,
      0x00d572f3,
    ],
  ),
  _Rib(
    Offset(436, 908),
    Offset(432, 840),
    70,
    [48, 29, 13, 22, 44, 68, 95],
    [
      0x00060000, 0xff0e0202, 0xff1b0404, 0xff2b0206, //
      0xff3c0417, 0xff600d4d, 0xff822086, 0xffa13ac6,
      0x00b156e5,
    ],
  ),
  _Rib(
    Offset(530, 866),
    Offset(520, 800),
    68,
    [46, 28, 13, 22, 50, 72, 95],
    [
      0x00020001, 0x00060000, 0x000e0202, 0x00180107, //
      0x00260318, 0x003a0c46, 0x00542088, 0x007332b0,
      0x007d3ac8,
    ],
  ),
];

/// The line of light that hugs the lens, dark on its inner side.
///
/// [open] lowers its last columns with the floor of the lens. [halo] sets how
/// far the light spreads from the line where it rounds the tip.
OMeshRect _curl(double open, double halo) {
  final reach =
      halo < 0.5 ? lerpD(0.8, 1, halo * 2) : lerpD(1, 2.4, halo * 2 - 1);
  Offset place(int row, int col) {
    final spread = lerpD(1, reach, bell(col - _glow, 2));
    final p = _ribs[col].at(row, spread);
    return col < _glow ? p : p + Offset(0, open * _give(p.dx));
  }

  final rows = [
    for (var row = 0; row < _ribs.first.colors.length; row++)
      [for (var col = 0; col < _ribs.length; col++) place(row, col)],
  ];
  return surface(
    cols: _ribs.length,
    rows: rows.length,
    smoothColors: false,
    at: (row, u) => _through(rows[row], u),
    color: (row, col, _) => C(_ribs[col].colors[row]),
  );
}

/// A hair-thin streak where the sweep meets the line of light.
OMeshRect _hair() {
  const path = [
    Offset(225, 749),
    Offset(275, 734),
    Offset(330, 721),
    Offset(400, 700),
    Offset(480, 669),
    Offset(560, 634),
    Offset(640, 601),
    Offset(710, 573),
  ];
  const tints = [
    0xffd4f8, 0xffd4f8, 0xffd4f8, 0xffd0f4, //
    0xffc4f8, 0xffa8f8, 0xff70f0, 0xf050c8,
  ];
  const strength = [0.0, 0.3, 0.45, 0.42, 0.38, 0.35, 0.25, 0.0];
  const across = [-3.5, 0.0, 2.5];
  const light = [0.0, 1.0, 0.0];
  final rows = [
    for (final d in across)
      [for (final p in path) Offset(p.dx / _w, (p.dy + d) / _h)],
  ];
  return surface(
    cols: path.length,
    rows: rows.length,
    smoothColors: false,
    at: (row, u) => _through(rows[row], u),
    color: (row, col, _) =>
        fade(C(0xff000000 | tints[col]), strength[col] * light[row]),
  );
}
