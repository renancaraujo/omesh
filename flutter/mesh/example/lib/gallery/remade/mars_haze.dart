import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const marsHazeGrain = OMeshGrain(
  amount: 0.07,
  scatter: 1,
  shadows: 0.8,
  midtones: 0.8,
  highlights: 0,
);

/// Positions below are written on a sheet this wide and this high.
const _wide = 992.0;
const _high = 1200.0;

/// The one scale every color comes from: black through red to a pale pink.
const _tones = [
  C(0xff000000),
  C(0xff0e0202),
  C(0xff2a0202),
  C(0xff560103),
  C(0xff850109),
  C(0xffb5011b),
  C(0xffc70427),
  C(0xffd51635),
  C(0xffe03441),
  C(0xffe8594f),
  C(0xffef7c65),
  C(0xfff59780),
  C(0xfffab0a8),
  C(0xfffcc8c8),
  C(0xffffd8da),
];

Color _tone(double t) => ramp(_tones, t / (_tones.length - 1));

/// The value of a smooth curve through the points ([xs], [ys]) at [x].
double _curve(List<double> xs, List<double> ys, double x) {
  var i = 0;
  while (i < xs.length - 2 && x > xs[i + 1]) {
    i++;
  }
  double chord(int a, int b) => (ys[b] - ys[a]) / (xs[b] - xs[a]);
  double slope(int j) {
    // The ends keep the bend of the points next to them.
    if (j == 0) return 2 * chord(0, 1) - chord(0, 2);
    final n = xs.length - 1;
    if (j == n) return 2 * chord(n - 1, n) - chord(n - 2, n);
    return chord(j - 1, j + 1);
  }

  final w = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / w;
  final s = t * t * (3 - 2 * t);
  return ys[i] +
      (ys[i + 1] - ys[i]) * s +
      w * t * (1 - t) * ((1 - t) * slope(i) - t * slope(i + 1));
}

/// One row of a landscape: a height, a tone and an opacity for each column.
class _Row {
  const _Row(this.ys, this.tones, {this.shift = 0, this.alphas});

  final List<double> ys;
  final List<double> tones;

  /// Moves the whole row down.
  final double shift;

  /// Opaque everywhere when null.
  final List<double>? alphas;
}

/// A mesh with a row for each of [rows] and a column at each of [xs], raised
/// by [lift] at each x.
OMeshRect _land(
  List<double> xs,
  List<_Row> rows, {
  double Function(double x)? lift,
  bool smoothColors = false,
}) {
  return surface(
    cols: xs.length,
    rows: rows.length,
    us: [for (final x in xs) (x - xs.first) / (xs.last - xs.first)],
    smoothColors: smoothColors,
    at: (row, u) {
      final x = lerpD(xs.first, xs.last, u);
      final y = _curve(xs, rows[row].ys, x) + rows[row].shift;
      return Offset(x / _wide, (y - (lift?.call(x) ?? 0)) / _high);
    },
    color: (row, col, _) => fade(
      _tone(rows[row].tones[col]),
      rows[row].alphas?[col] ?? 1,
    ),
  );
}

/// A ridge: the line of its crest, the haze right above it, the dune right
/// below it and half the height the change takes at each column.
class _Ridge {
  const _Ridge(
    this.ys,
    this.edges,
    this.above,
    this.below, [
    this.slopes = const [],
  ]);

  final List<double> ys;
  final List<double> edges;
  final List<double> above;
  final List<double> below;

  /// Lines of tones down the dune: how far to the next ridge each one lies,
  /// and a tone for each column.
  final List<(double, List<double>)> slopes;

  /// The crest line moved by [f] of the half height of the change.
  List<double> edge(double f) => [
        for (var i = 0; i < ys.length; i++) ys[i] + f * edges[i],
      ];

  /// The line [f] of the way down to the heights of [next].
  List<double> toward(List<double> next, double f) => [
        for (var i = 0; i < ys.length; i++) lerpD(ys[i], next[i], f),
      ];
}

/// Where the sky turns coral, just above the dunes.
const _horizon = 737.0;

/// How far the bands of the sky hang down at [x], lowest at the left.
double _sag(double x) {
  final d = 2 * x / _wide - 1;
  return 6 * d * d - 3 * d;
}

/// The sky: a height and a tone for each row.
const _sky = <(double, double)>[
  (-10.0, 0.0),
  (284.0, 0.5),
  (463.0, 2.0),
  (542.0, 3.0),
  (648.0, 4.8),
  (672.0, 5.6),
  (700.0, 7.0),
  (720.0, 8.0),
  (_horizon, 9.0),
  (757.0, 9.95),
  (785.0, 11.28),
];

/// The columns of the far dunes, and their ridges from the farthest on.
const _farX = <double>[
  -8, 45, 82, 112, 145, 185, 240, 290, 345, 395, 430, 495, 590, 690, 770, 850,
  920, 1000, //
];
const _far = [
  _Ridge(
    [
      768, 768, 766, 765, 763, 762, 763, 766, 752.7, 762.5, 781, 801, 824, 827,
      805, 776, 767, 756, //
    ],
    [
      5, 5, 5, 5, 5, 5, 5, 4, 1.3, 4, 7, 9, 9, 8, 3, 1.3, 1.3, 1.3, //
    ],
    [
      9.75, 9.75, 9.75, 9.7, 9.65, 9.65, 9.7, 10, 9.75, 10.2, 10.8, 11.65, 12.4,
      12.4, 11.75, 10.6, 10.2, 9.4, //
    ],
    [
      10.2, 10.2, 10.2, 10.2, 10.2, 10.2, 10.2, 9.75, 8.5, 9.8, 10.95, 12,
      12.8, 12.7, 11.7, 10.3, 9.6, 9, //
    ],
  ),
  _Ridge(
    [
      786, 787, 788, 791, 785, 779, 781, 778, 768.5, 775, 797, 819, 838, 839,
      826, 811, 794, 802, //
    ],
    [
      4, 4, 4, 5, 3, 1.5, 1.5, 1.8, 1.8, 5, 3, 4, 3, 3, 2, 1.3, 1.3, 1.3, //
    ],
    [
      10.6, 10.6, 10.6, 10.6, 10.5, 10.8, 10.8, 9.8, 9.15, 9.8, 10.8, 12.1,
      12.8, 12.6, 12, 11.5, 10.5, 10.8, //
    ],
    [
      10.9, 10.9, 10.8, 10.4, 9.6, 9.3, 9.4, 8.7, 8.3, 9.65, 10.8, 12.2, 12.95,
      12.75, 12.1, 11.2, 10.1, 10.8, //
    ],
  ),
  _Ridge(
    [
      797, 801, 797.5, 804.5, 801, 796, 803, 826, 844, 846, 846, 846, 874, 847,
      848, 837, 835, 844, //
    ],
    [
      2.5, 4, 2.5, 6, 4, 1.3, 3.5, 7, 6, 4, 4, 3, 2, 1.5, 1.5, 1.5, 1.5, 1.5, //
    ],
    [
      10.9, 10.9, 10.9, 10.1, 9.9, 9.8, 10, 10.2, 11.2, 11.6, 11.8, 12.4, 13.5,
      12.8, 12.5, 11.7, 11.9, 12.2, //
    ],
    [
      10.2, 9.8, 9.1, 8.4, 7.3, 6.4, 8.9, 10.2, 11.3, 11.8, 12, 12.5, 13.1,
      12.1, 12, 11.4, 10.4, 11.2, //
    ],
  ),
  _Ridge(
    [
      837.5, 838.5, 848.5, 864, 873, 870, 868, 868, 888, 889, 880, 867, 884,
      902, 900, 875, 859, 865, //
    ],
    [
      1.3, 1.8, 4.5, 8, 6, 5, 5, 4, 4, 4, 3, 1.5, 2, 3, 3, 2, 1.5, 1.5, //
    ],
    [
      10.2, 9.5, 9.1, 9, 9.2, 9.5, 9.9, 10.3, 11.45, 11.95, 12.2, 12.8, 13.2,
      13, 12.4, 11.7, 11.2, 11.3, //
    ],
    [
      5.6, 6, 7.3, 8.2, 9.1, 9.6, 10, 10.4, 11.45, 11.95, 12.1, 12.1, 12.7, 13,
      12.4, 11.5, 10.5, 11.1, //
    ],
    [
      (
        0.25,
        <double>[
          5.7, 6.5, 7.4, 8.3, 9.1, 9.8, 10.5, 11.1, 11.9, 12.25, 12.4, 12.5,
          13.2, 13.2, 12.6, 12, 11.4, 11.7, //
        ],
      ),
      (
        0.6,
        <double>[
          6.4, 7.5, 8.5, 9.3, 9.9, 10.7, 11.4, 11.8, 12, 12.3, 12.6, 12.9, 13.3,
          13.2, 12.85, 12.35, 11.9, 11.3, //
        ],
      ),
    ],
  ),
];

/// Where the haze ends, behind the front dune.
const _floorY = <double>[
  960, 960, 965, 975, 985, 990, 990, 1000, 1020, 1030, 1010, 1000, 1010,
  1010, 1000, 990, 990, 1000, //
];
const _floor = <double>[
  7, 7.5, 8.6, 9.4, 10.2, 11, 11.4, 11.4, 11.2, 11.2, 12, 12.8, 13.2, 13.1,
  12.75, 12.3, 11.7, 10.9, //
];

/// The columns of the near ridge at the left, its crest and slopes, and the
/// line where it ends behind the front dune.
const _nearX = <double>[-8, 45, 90, 150, 210, 270, 330, 400];
const _near = _Ridge(
  [917, 918.5, 927, 950.5, 959, 957, 968, 986],
  [7, 3, 3, 6, 4, 1.8, 4, 6],
  [9, 9, 9.5, 10.5, 11, 11.8, 11.9, 11.9],
  [6, 6.3, 7.2, 8.9, 9.8, 10, 11.2, 11.4],
  [
    (0.2, [6.1, 6.6, 7.4, 8.6, 9.5, 10.3, 11.2, 11.5]),
    (0.5, [7.1, 7.8, 8.5, 9, 9.5, 10.2, 10.7, 10.4]),
  ],
);
const _nearFloorY = <double>[1085, 1085, 1085, 1080, 1072, 1062, 1045, 1025];
const _nearFloor = <double>[8.4, 8.4, 8.4, 8.4, 8.5, 8.8, 9, 9];

/// The columns of the front dune.
const _duneX = <double>[
  -8, 100, 200, 300, 390, 470, 550, 630, 700, 760, 825, 900, 1000, //
];

/// The haze over the front dune: the line where its tint starts, then the line
/// where the tint is full.
const _brimY = <double>[
  1004, 1000, 1008, 1000, 986, 978.2, 954.6, 939.3, 937.8, 938.5, 939.5, 934,
  915, //
];
const _veilY = <double>[
  1038, 1043, 1036, 1022, 1004.5, 982.4, 956.1, 940.4, 940, 944.5, 951.5, 955,
  957, //
];
const _veil = <double>[
  8.2, 8.9, 9.2, 9.8, 9.8, 9.2, 9, 9, 10.2, 11.6, 11.65, 11.3, 10.6, //
];

/// The rim of the front dune, where it turns solid.
const _rimY = <double>[
  1048, 1052.5, 1047, 1034.6, 1012, 984.4, 957, 941.1, 941.4, 950.1, 963, 976.5,
  990, //
];
const _rim = <double>[
  8.1, 8.5, 8.5, 8.5, 8.5, 8.1, 7.8, 7.6, 8, 8.5, 8.5, 8.5, 8.5, //
];

/// The body of the front dune, as lines of one tone down from its rim.
const _dune = <(double, List<double>)>[
  (
    7,
    [
      1069.5, 1069.8, 1064, 1049, 1020.5, 987.5, 957.8, 941.6, 942.6, 952.4,
      967, 984.7, 1008, //
    ],
  ),
  (
    5,
    [
      1088, 1100, 1097.5, 1081.5, 1050, 1006.6, 967.5, 946.3, 949.2, 960.6,
      980.4, 1004.8, 1040, //
    ],
  ),
  (
    4.4,
    [
      1106, 1118.5, 1124.5, 1115.5, 1096, 1060.5, 990, 959.3, 961.6, 977.8,
      1003, 1036.5, 1070, //
    ],
  ),
  (
    3.8,
    [
      1132, 1146.5, 1156, 1153.6, 1142.5, 1122, 1089, 1056, 1038, 1045.5, 1069,
      1089, 1109, //
    ],
  ),
  (
    3.2,
    [
      1168, 1181.5, 1189, 1189.5, 1185.5, 1172, 1152.5, 1140, 1130, 1125.4,
      1128.6, 1135, 1150, //
    ],
  ),
];

/// The last line of the front dune, below the picture.
const _foot = <double>[
  2.4, 2.55, 2.7, 2.75, 2.7, 2.65, 2.5, 2.4, 2.35, 2.3, 2.35, 2.4, 2.5, //
];

final GalleryEntry marsHazeEntry = stillLayers(
  'Mars Haze',
  'Dunes in stacked meshes whose rows are the crests, two rows a hair apart '
      'for each edge, with a dark dune drawn as lines of equal tone in front.',
  (k) {
    // How much haze is taken away or added: both 0 at the default.
    final clear = math.max<double>(0, 1 - 2 * k[0]);
    final thick = math.max<double>(0, 2 * k[0] - 1);
    final rise = lerpD(-50, 75, k[1]);
    // The haze reaches down to a lower dune.
    final drop = math.max<double>(0, -rise * 1.2);

    // The tone of a [dune] at a point where the haze in front has tone [haze].
    double seen(double x, double y, double haze, double dune) {
      final contrast = haze - dune;
      // Thick haze is a wide oval that is palest behind the front dune. It
      // hides half of a strong contrast and any light on a slope, and keeps
      // the faint crests.
      final dx = (x - 560) / 270;
      final dy = (y - 880) / 85;
      final oval = 10.2 + 3.1 * math.exp(-(dx * dx + dy * dy) / 2);
      final hidden =
          thick * (contrast > 0 ? lerpD(-0.6, 0.5, smooth(contrast / 1.4)) : 1);
      final cover = 0.75 * thick * smooth((y - 740) / 70);
      // Clear air deepens everything but the deep reds, more so further down,
      // and brings out faint contrasts most.
      final room = ((dune - 4.5) / 4).clamp(0.0, 1.0);
      final deeper = 1.2 * smooth((y - 760) / 140) +
          math.max(0, contrast) * (0.35 + bell(contrast, 1.2));
      return (lerpD(haze, oval, cover) -
              contrast * (1 - hidden) -
              clear * room * deeper)
          .clamp(0.0, 13.8);
    }

    // The tones of a row of dunes at the columns [xs] and the heights [ys].
    List<double> through(
      List<double> xs,
      List<double> ys,
      List<double> haze,
      List<double> dune,
    ) =>
        [
          for (var i = 0; i < xs.length; i++)
            seen(xs[i], ys[i], haze[i], dune[i]),
        ];

    // The rows of [ridge], from its edge down its slopes toward [next].
    List<_Row> rows(
      List<double> xs,
      _Ridge ridge,
      List<double> next, {
      List<double>? alphas,
    }) =>
        [
          for (final (ys, tones) in [
            (ridge.edge(1), ridge.below),
            for (final (f, tones) in ridge.slopes)
              (ridge.toward(next, f), tones),
          ])
            _Row(ys, through(xs, ys, ridge.above, tones), alphas: alphas),
        ];

    // A small rise, a little darker than the haze above it, that fades out down
    // its slope and at the ends where [strength] is zero. [edge] is half the
    // height its crest takes.
    OMeshRect mound(
      List<double> xs,
      List<double> ys,
      List<double> dune,
      List<double> strength,
      double depth, {
      double edge = 1.3,
    }) {
      final tones = through(xs, ys, [for (final t in dune) t + 0.7], dune);
      final none = List<double>.filled(xs.length, 0);
      return _land(xs, [
        _Row(ys, tones, shift: -edge, alphas: none),
        _Row(ys, tones, shift: edge, alphas: strength),
        _Row(ys, tones, shift: depth, alphas: none),
      ]);
    }

    final sky = surface(
      cols: 2,
      rows: _sky.length,
      at: (row, u) {
        final x = lerpD(-8, 1000, u);
        final (y, _) = _sky[row];
        return Offset(
          x / _wide,
          (y + _sag(x) * smooth((y - 560) / 100)) / _high,
        );
      },
      color: (row, _, __) => _tone(_sky[row].$2),
    );

    // How far below the horizon the haze starts, on the way to the first ridge.
    double down(int col, double x) =>
        0.4 * (_far[0].ys[col] - _horizon - _sag(x));
    final far = _land(
      _farX,
      [
        // The haze takes over from the sky along a line of the same tones.
        _Row(
          [
            for (final (i, x) in _farX.indexed) _horizon + _sag(x) + down(i, x),
          ],
          [for (final (i, x) in _farX.indexed) 9 + 0.0475 * down(i, x)],
        ),
        for (final (i, ridge) in _far.indexed) ...[
          _Row(
            ridge.edge(-1),
            through(_farX, ridge.ys, ridge.above, ridge.above),
          ),
          ...rows(
            _farX,
            ridge,
            i + 1 < _far.length ? _far[i + 1].ys : _floorY,
          ),
        ],
        _Row(
          _floorY,
          through(_farX, _floorY, _floor, _floor),
          shift: drop,
        ),
      ],
      smoothColors: true,
    );

    final last = [
      for (final x in _nearX)
        if (x == _nearX.last) 0.0 else 1.0,
    ];
    final near = _land(_nearX, [
      _Row(
        _near.edge(-1),
        through(_nearX, _near.ys, _near.above, _near.below),
        alphas: List.filled(_nearX.length, 0),
      ),
      ...rows(_nearX, _near, _nearFloorY, alphas: last),
      _Row(
        _nearFloorY,
        [for (final t in _nearFloor) t - 1.2 * clear],
        shift: drop,
        alphas: last,
      ),
    ]);

    // The light at the foot of the dunes, which dims in clear air.
    final veil = [for (final t in _veil) t - 1.2 * clear * smooth((t - 6) / 4)];
    final dune = _land(
      _duneX,
      [
        _Row(_brimY, veil, alphas: List.filled(_duneX.length, 0)),
        _Row(_veilY, veil),
        const _Row(_rimY, _rim),
        for (final (tone, ys) in _dune)
          _Row(ys, List.filled(_duneX.length, tone)),
        _Row(List.filled(_duneX.length, 1212 + rise.abs()), _foot),
      ],
      lift: (x) => rise * bell(x - 680, 240),
      smoothColors: true,
    );

    return [
      sky,
      far,
      // The faint rise in the bright middle, and the one at the right edge.
      mound(
        const [305, 350, 400, 455, 525],
        const [963, 952, 942, 936, 938],
        const [11.3, 11.6, 11.9, 12.2, 12.6],
        [0, 0.8, 1, 0.8, 0],
        30,
      ),
      mound(
        const [900, 945, 1000],
        const [941, 925, 911],
        const [11, 11, 10.6],
        [0, 0.35, 0.8],
        60,
        edge: 4,
      ),
      near,
      dune,
    ];
  },
  knobs: const [Knob('Haze', 0.5), Knob('Rise', 0.4)],
  aspect: 992 / 1200,
);
