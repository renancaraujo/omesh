import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const lavaLampGrain = OMeshGrain(
  amount: 0.065,
  scatter: 2,
  shadows: 0.4,
  midtones: 0.95,
  highlights: 0.2,
);

const double _aspect = 816 / 1456;
const _ground = C(0xff020502);

/// The size the positions and distances in this file are measured in.
const double _w = 816;
const double _h = 1456;

/// A smooth curve through [points], evenly spaced in [u]; it runs straight
/// on past both ends.
Offset _through(List<Offset> points, double u) {
  final n = points.length;
  Offset at(int i) {
    if (i < 0) return points[0] * 2 - points[1];
    if (i >= n) return points[n - 1] * 2 - points[n - 2];
    return points[i];
  }

  final s = u * (n - 1);
  final i = s.floor().clamp(0, n - 2);
  final t = s - i;
  final t2 = t * t;
  final t3 = t2 * t;
  return at(i - 1) * (0.5 * (-t + 2 * t2 - t3)) +
      at(i) * (0.5 * (2 - 5 * t2 + 3 * t3)) +
      at(i + 1) * (0.5 * (t + 4 * t2 - 3 * t3)) +
      at(i + 2) * (0.5 * (t3 - t2));
}

/// Each point of [line] moved [by] to its right, seen walking along the line.
/// With [spread], each point goes that many times as far.
List<Offset> _beside(List<Offset> line, double by, [List<double>? spread]) {
  final last = line.length - 1;
  return [
    for (var i = 0; i <= last; i++)
      () {
        final along = line[math.min(i + 1, last)] - line[math.max(i - 1, 0)];
        final far = by * (spread?[i] ?? 1) / along.distance;
        return line[i] + Offset(-along.dy, along.dx) * far;
      }(),
  ];
}

/// A mesh whose rows are smooth curves through [rows], one color a point.
/// [cover] is how solid each row is; rows past its end are solid.
OMeshRect _sheet(
  List<List<Offset>> rows,
  List<List<int>> colors, {
  List<double> cover = const [],
  Color? bg,
}) {
  return surface(
    cols: rows.first.length,
    rows: rows.length,
    bg: bg,
    smoothColors: false,
    at: (row, u) => _through(rows[row], u).scale(1 / _w, 1 / _h),
    color: (row, col, _) => fade(
      C(0xff000000 | colors[row][col]),
      row < cover.length ? cover[row] : 1,
    ),
  );
}

/// A black hollow. Its rows run along [rim], at the distances [at], to the
/// black line [core] inside. The first row, outside the rim, is clear and the
/// second half clear, so the hollow fades in over the band.
OMeshRect _hollow({
  required List<Offset> rim,
  required List<Offset> core,
  required List<double> at,
  required List<List<int>> colors,
}) {
  return _sheet(
    [for (final d in at) _beside(rim, d), core],
    [...colors, List.filled(rim.length, _ground.toARGB32())],
    cover: const [0, 0.5],
  );
}

// The upper band, from the corner side to the open side.
const _bandLine = [
  Offset(-200, 275),
  Offset(45, 202),
  Offset(155, 147),
  Offset(253, 71),
  Offset(338, -33),
  Offset(452, -285),
];
const _bandAt = [
  -152.0, -120.0, -88.0, -58.0, -30.0, -5.0, 20.0, 48.0, 80.0, 115.0, //
  155.0, 200.0, 254.0,
];

/// How much wider the outer side of the upper band is along its way.
const _bandSpread = [0.98, 1.0, 1.0, 1.09, 1.27, 1.5];
const _bandColors = [
  [0x020502, 0x020502, 0x020502, 0x020502, 0x020502, 0x020502],
  [0x041a30, 0x041524, 0x050c15, 0x05081a, 0x05081c, 0x05081c],
  [0x182c48, 0x0d2742, 0x0a1e36, 0x081b32, 0x0a1832, 0x0a1832],
  [0x644a54, 0x4d3a4b, 0x41253c, 0x391c39, 0x451d39, 0x481d39],
  [0xae6455, 0x99544c, 0x85373d, 0x742837, 0xa03036, 0xa43036],
  [0xe0795a, 0xd1654a, 0xc04634, 0xb63430, 0xd83d2c, 0xdc402c],
  [0xdc7c5c, 0xe06545, 0xdb4c32, 0xde3f29, 0xf04a2e, 0xf24d2f],
  [0xb0685a, 0xc25a43, 0xc84734, 0xd93f2b, 0xef5235, 0xf05538],
  [0x583f55, 0x753c47, 0x85333f, 0xa03437, 0xc44e40, 0xc4503f],
  [0x0c2a52, 0x2b2342, 0x3e2040, 0x4e2440, 0x5a2f50, 0x6a3552],
  [0x031a3e, 0x04193a, 0x0c1736, 0x151838, 0x0a204a, 0x072456],
  [0x05080e, 0x060918, 0x04091c, 0x040c22, 0x04122c, 0x041634],
  [0x020502, 0x020502, 0x020502, 0x020502, 0x020502, 0x020502],
];

// The large band. Its line runs along the deep blue edge.
const _blueLine = [
  Offset(-16, 1062),
  Offset(69, 1041),
  Offset(188, 1028),
  Offset(290, 999),
  Offset(378, 926),
  Offset(436, 847),
  Offset(527, 691),
  Offset(643, 568),
  Offset(758, 521),
  Offset(836, 513),
];

/// The way from the blue edge into the warm side, one for each point.
const _across = [
  Offset(0, 1),
  Offset(0.1, 0.995),
  Offset(0.2, 0.98),
  Offset(0.3, 0.954),
  Offset(0.4, 0.917),
  Offset(0.8, 0.6),
  Offset(0.82, 0.57),
  Offset(0.6, 0.8),
  Offset(0.25, 0.97),
  Offset(0, 1),
];

/// Distances from the blue edge into the dark.
const _haloAt = [-125.0, -62.0, -36.0, -2.0];

/// Distances from the blue edge into the warm side, one list a row.
const _warmAt = [
  [48.0, 25.0, 22.0, 24.0, 28.0, 20.0, 17.0, 22.0, 26.0, 28.0],
  [105.0, 62.0, 47.0, 50.0, 52.0, 37.0, 35.0, 43.0, 52.0, 55.0],
  [142.0, 90.0, 72.0, 74.0, 75.0, 52.0, 50.0, 65.0, 75.0, 75.0],
  [175.0, 117.0, 96.0, 100.0, 100.0, 70.0, 68.0, 87.0, 98.0, 98.0],
  [211.0, 140.0, 115.0, 122.0, 122.0, 85.0, 84.0, 107.0, 117.0, 117.0],
  [240.0, 165.0, 140.0, 150.0, 155.0, 98.0, 99.0, 130.0, 134.0, 134.0],
  [285.0, 190.0, 165.0, 190.0, 210.0, 120.0, 122.0, 150.0, 150.0, 149.0],
  [330.0, 212.0, 190.0, 228.0, 285.0, 142.0, 144.0, 176.0, 176.0, 174.0],
  [375.0, 250.0, 228.0, 270.0, 350.0, 185.0, 185.0, 215.0, 212.0, 212.0],
  [430.0, 330.0, 290.0, 340.0, 430.0, 260.0, 250.0, 270.0, 270.0, 270.0],
];

const _bodyColors = [
  [
    0x020502, 0x020502, 0x020502, 0x020502, 0x020502, 0x020502, //
    0x020502, 0x020502, 0x020502, 0x020502,
  ],
  [
    0x070d22, 0x050815, 0x04070b, 0x04070a, 0x040707, 0x040609, //
    0x040710, 0x050a18, 0x060912, 0x050811,
  ],
  [
    0x051c4b, 0x031a45, 0x02173a, 0x031638, 0x04122e, 0x03112b, //
    0x03183a, 0x031b42, 0x031939, 0x031838,
  ],
  [
    0x042468, 0x04226a, 0x042060, 0x041f58, 0x031b4d, 0x031c4c, //
    0x042158, 0x042161, 0x042058, 0x042156,
  ],
  [
    0x0a3094, 0x08359e, 0x0b369f, 0x063294, 0x042b87, 0x063090, //
    0x0b3a9f, 0x08389b, 0x06308e, 0x05308a,
  ],
  [
    0x3a4cbd, 0x3c4ebd, 0x4855c1, 0x4055c0, 0x3853be, 0x4258bf, //
    0x475abf, 0x4658c0, 0x3e50b7, 0x3b51b7,
  ],
  [
    0x7371c4, 0x7977c8, 0x7777cd, 0x757bd0, 0x7475cd, 0x7976ca, //
    0x7472c7, 0x7374c9, 0x7675c5, 0x7675c2,
  ],
  [
    0x9484bd, 0x9288c7, 0x9896ce, 0x9596cf, 0x9493ce, 0x9791c7, //
    0x948ec6, 0x9692c9, 0x9891c6, 0x9187c1,
  ],
  [
    0xb090b3, 0xb497c0, 0xbba2c8, 0xb7a5d1, 0xb7a4cf, 0xbca0c3, //
    0xb69fc5, 0xb8a2c6, 0xbc9cbb, 0xbb9cbd,
  ],
  [
    0xc799a2, 0xcd9db0, 0xd5a4be, 0xd5abc9, 0xd4aac9, 0xd5a4b3, //
    0xd3a3b6, 0xd4a4b7, 0xd6a0ab, 0xd5a0ac,
  ],
  [
    0xd58f8d, 0xe09b98, 0xe9a69f, 0xecafac, 0xedafab, 0xe6a19d, //
    0xe9a19d, 0xeea095, 0xec9e94, 0xeb9c92,
  ],
  [
    0xdd7c73, 0xed8d7a, 0xf7977c, 0xfaaa85, 0xfbaa85, 0xf89072, //
    0xf79072, 0xf89578, 0xf7957b, 0xf79378,
  ],
  [
    0xd16257, 0xe87660, 0xf67b5c, 0xfb8a5d, 0xfb854f, 0xfa6f4d, //
    0xfa6e4e, 0xfa7350, 0xf87551, 0xf87551,
  ],
  [
    0xbb4c49, 0xdc6452, 0xee6c50, 0xf85c3e, 0xfb6634, 0xf85a3a, //
    0xf85a3a, 0xf85838, 0xf85838, 0xf85838,
  ],
  [
    0xb04648, 0xcc5048, 0xe05040, 0xf84c30, 0xf83a22, 0xf04028, //
    0xf04028, 0xf04028, 0xf04028, 0xf04028,
  ],
];

// The neck that runs down between the hollows. Each row crosses it.
const _neckAt = [
  [Offset(372, 1309), Offset(462, 1201), Offset(552, 1093)],
  [Offset(409, 1338), Offset(499, 1230), Offset(589, 1122)],
  [Offset(451, 1371), Offset(541, 1263), Offset(631, 1155)],
  [Offset(515, 1425), Offset(605, 1317), Offset(695, 1209)],
  [Offset(600, 1493), Offset(690, 1385), Offset(780, 1277)],
  [Offset(670, 1548), Offset(760, 1440), Offset(850, 1332)],
  [Offset(745, 1608), Offset(835, 1500), Offset(925, 1392)],
];

/// How far each row of the neck moves down as the hollows shrink.
const _drop = [1.0, 1.0, 1.0, 0.5, 0.0, 0.0, 0.0];
const _neckColors = [
  [0xfa8e5c, 0xfb8e5c, 0xfa8e5c],
  [0xfa6a3c, 0xfb703e, 0xfa6434],
  [0xf84a20, 0xfb5729, 0xf44022],
  [0xf21420, 0xfa3a22, 0xf21420],
  [0xf6401f, 0xfa4a2a, 0xf43020],
  [0xfb6c46, 0xfb7a50, 0xf86a48],
  [0xfc9468, 0xfcac80, 0xfb9468],
];

const _leftRim = [
  Offset(-30, 1530),
  Offset(-10, 1400),
  Offset(38, 1306),
  Offset(130, 1248),
  Offset(255, 1226),
  Offset(382, 1260),
  Offset(506, 1319),
  Offset(624, 1400),
  Offset(740, 1490),
];
const _leftCore = [
  Offset(140, 1550),
  Offset(155, 1490),
  Offset(185, 1470),
  Offset(220, 1464),
  Offset(262, 1462),
  Offset(330, 1464),
  Offset(425, 1475),
  Offset(540, 1530),
  Offset(655, 1612),
];
const _leftAt = [-52.0, -24.0, 0.0, 20.0, 40.0, 62.0, 84.0, 130.0];
const _leftColors = [
  [
    0xbc5854, 0xda7268, 0xc795a0, 0xe99a8f, 0xf3a18c, 0xfb895d, //
    0xfa5327, 0xf93f24, 0xfa5a30,
  ],
  [
    0xc65a54, 0xdc7062, 0xdf8982, 0xf48a72, 0xfb8e6e, 0xfb6d4a, //
    0xf8321c, 0xf22216, 0xfa4a28,
  ],
  [
    0xb84e4c, 0xca5c54, 0xdc7062, 0xdf6752, 0xec6c50, 0xea4c36, //
    0xe42420, 0xc62022, 0xe84030,
  ],
  [
    0xa84650, 0xb54d50, 0xb95250, 0x9e4748, 0xa54c45, 0x92363b, //
    0x911f2f, 0x8c2230, 0xa83034,
  ],
  [
    0x7c2f52, 0x7e3353, 0x7e364d, 0x5b2d44, 0x553042, 0x46223a, //
    0x4f1933, 0x4d1935, 0x621f38,
  ],
  [
    0x402046, 0x40204a, 0x422041, 0x271d38, 0x1f1d36, 0x151733, //
    0x1e122f, 0x201230, 0x30142f,
  ],
  [
    0x0e1538, 0x0d1538, 0x101735, 0x071834, 0x06142f, 0x050d28, //
    0x070d2a, 0x0b0e2c, 0x100e2b,
  ],
  [
    0x050714, 0x050713, 0x050714, 0x05080f, 0x030605, 0x030604, //
    0x030604, 0x030604, 0x030604,
  ],
];

const _rightRim = [
  Offset(899, 1400),
  Offset(714, 1325),
  Offset(586, 1218),
  Offset(531, 1077),
  Offset(537, 934),
  Offset(605, 809),
  Offset(726, 730),
  Offset(876, 714),
];
const _rightCore = [
  Offset(898, 1078),
  Offset(898, 1058),
  Offset(898, 1036),
  Offset(898, 1016),
  Offset(898, 994),
  Offset(898, 974),
  Offset(898, 952),
  Offset(898, 932),
];
const _rightAt = [
  -46.0, -20.0, 0.0, 17.0, 36.0, 56.0, 79.0, 105.0, 170.0, //
];
const _rightColors = [
  [
    0xfa6a44, 0xfa4829, 0xfb5528, 0xfa9b75, 0xd4a5b7, 0xd6a2af, //
    0xf49d88, 0xf98867,
  ],
  [
    0xfa7048, 0xf42216, 0xfa3219, 0xfa7d57, 0xf39d8a, 0xf59781, //
    0xfa805d, 0xf76543,
  ],
  [
    0xf0543c, 0xde2422, 0xec2823, 0xfa6143, 0xf9815f, 0xf97b57, //
    0xfb5e41, 0xe74634,
  ],
  [
    0xac3438, 0xaa1c2b, 0xbe202b, 0xeb4937, 0xfd6847, 0xfb5d3e, //
    0xec3f32, 0xa02c33,
  ],
  [
    0x601f3b, 0x711c38, 0x871e37, 0xa1313c, 0xd44335, 0xc73332, //
    0x88263a, 0x50203a,
  ],
  [
    0x381637, 0x431637, 0x51183a, 0x591f3e, 0x722539, 0x5b1a3a, //
    0x391638, 0x1f112f,
  ],
  [
    0x181031, 0x1b1231, 0x291334, 0x251535, 0x27142f, 0x1b102e, //
    0x080e2c, 0x06091d,
  ],
  [
    0x060c26, 0x060c23, 0x090e2a, 0x050c25, 0x060a22, 0x05091a, //
    0x05070f, 0x040607,
  ],
  [
    0x030506, 0x020603, 0x030504, 0x020603, 0x020602, 0x030502, //
    0x020502, 0x020401,
  ],
];

/// [points] moved away from [center] by [size].
List<Offset> _scaled(List<Offset> points, Offset center, double size) =>
    [for (final p in points) center + (p - center) * size];

final GalleryEntry lavaLampEntry = stillLayers(
  'Lava Lamp',
  'Two glowing bands made of curved rows, one color step a row, with two '
      'black hollows and a short neck laid over the lower one.',
  (k) {
    final size = lerpD(0.9, 1.15, k[0]);

    // Smaller hollows leave the warm side of the large band more room.
    final give = 270 * (1 - size);
    final halo = lerpD(0.4, 1.6, k[1]);
    final edge = lerpD(0.7, 1.25, k[1]);
    final slide = Offset(lerpD(-70, 70, k[2]), lerpD(-66, 66, k[2]));

    List<Offset> along(double Function(int i) by) => [
          for (final (i, p) in _blueLine.indexed) p + _across[i] * by(i),
        ];
    OMeshRect hollow(
      Offset center,
      List<Offset> rim,
      List<Offset> core,
      List<double> at,
      List<List<int>> colors,
    ) =>
        _hollow(
          rim: _scaled(rim, center, size),
          core: _scaled(core, center, size),
          at: at,
          colors: colors,
        );

    return [
      _sheet(
        [
          for (final d in _bandAt)
            _beside(
              [for (final p in _bandLine) p + slide],
              d,
              d > 0 ? _bandSpread : null,
            ),
        ],
        _bandColors,
        bg: _ground,
      ),
      _sheet(
        [
          _beside(_blueLine, -210 * edge),
          for (final d in _haloAt) _beside(_blueLine, d * halo),
          for (final (r, row) in _warmAt.indexed)
            along((i) => row[i] + give * math.min(1, (r + 1) / 8)),
        ],
        _bodyColors,
        cover: const [0],
      ),
      _sheet(
        [
          for (final (r, row) in _neckAt.indexed)
            [for (final p in row) p + const Offset(0.7, 0.7) * give * _drop[r]],
        ],
        _neckColors,
        cover: const [0, 0.5],
      ),
      hollow(
        const Offset(269, 1456),
        _leftRim,
        _leftCore,
        _leftAt,
        _leftColors,
      ),
      hollow(
        const Offset(800, 1005),
        _rightRim,
        _rightCore,
        _rightAt,
        _rightColors,
      ),
    ];
  },
  aspect: _aspect,
  knobs: const [
    Knob('Hollows', 0.4),
    Knob('Halo', 0.5),
    Knob('Upper band', 0.5),
  ],
);
