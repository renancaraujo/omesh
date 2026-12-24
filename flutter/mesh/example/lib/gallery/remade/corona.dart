import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const coronaGrain = OMeshGrain(
  amount: 0.08,
  scatter: 1.2,
  shadows: 0.42,
  midtones: 0.48,
  highlights: 0,
);

final GalleryEntry coronaEntry = stillLayers(
  'Corona',
  'Rows follow the edge of a dark planet, from the black inside it out '
      'through the thin bright lines, the blush and the dome of light.',
  _build,
  knobs: const [
    Knob('Dome height', 1, min: 0.7, max: 1.4),
    Knob('Rim width', 1, min: 0.4, max: 1.4),
    Knob('Blush', 1, min: 0.3, max: 1.4),
  ],
  aspect: _w / _h,
);

/// The size of the picture in the pixels that every number below is in.
const double _w = 992;
const double _h = 1200;

/// A line that stands across the edge of the planet: where it crosses the
/// edge, and the angle it leaves at in degrees, counterclockwise from the
/// right.
typedef _Spoke = (double, double, double);

/// A place on a spoke, in pixels out from the edge, and the color there.
typedef _Stop = (double, int);

/// Where the columns of the dome stand, left to right.
const _glowSpokes = <_Spoke>[
  (-3, 611, 90),
  (220, 621.3, 87.4),
  (380, 639.5, 82.7),
  (490, 658.3, 78.2),
  (610, 690, 69.9),
  (653, 706.3, 68),
  (693, 723.4, 66),
  (735, 746.5, 64),
  (768, 770.3, 57),
  (806, 806, 40),
  (845, 858, 11),
];

/// The dome of light, from the white next to the edge out to black.
const _glow = <List<_Stop>>[
  [
    (3, 0x6882fd),
    (1, 0xc4c2fe),
    (0, 0xe9e4fd),
    (0, 0xf1effc),
    (1, 0xf3f4fe),
    (1, 0xf1f3fe),
    (1, 0xeef3fe),
    (2, 0xe0ebfc),
    (3, 0xbdd2fc),
    (8, 0xa0b7fe),
    (6, 0x647cfd),
  ],
  [
    (18, 0x7f83fb),
    (12, 0xc9c0fd),
    (12, 0xecdffe),
    (13, 0xf0e6fe),
    (15, 0xf2edfe),
    (17.5, 0xf3f0fe),
    (20, 0xf2f2fd),
    (24, 0xf5f3fe),
    (30, 0xf0f1fc),
    (28, 0xd3e0ff),
    (31, 0x90adff),
  ],
  [
    (28, 0x7f81fc),
    (24, 0xccb0fc),
    (21, 0xefc9fa),
    (20, 0xf3d0fd),
    (22, 0xecd6fe),
    (24.5, 0xeddcfe),
    (27, 0xede1fd),
    (33, 0xece1fd),
    (44, 0xe5dcfd),
    (43, 0xedeffe),
    (66, 0xd6dcfe),
  ],
  [
    (40, 0x7177fc),
    (39, 0xbc9def),
    (34, 0xf6b4e8),
    (34, 0xfcb1df),
    (38, 0xe598ef),
    (40, 0xd99efe),
    (42, 0xddacfd),
    (46, 0xe3c0fe),
    (58, 0xdfbbfe),
    (62, 0xdfddfe),
    (90, 0xd4d7ff),
  ],
  [
    (54, 0x646df4),
    (51, 0xb195ee),
    (46, 0xefb1e7),
    (46, 0xfcb6db),
    (52, 0xf387bd),
    (55, 0xc76fcb),
    (58, 0xa361e3),
    (60, 0xbc80fd),
    (72, 0xbc87fd),
    (80, 0xd6cdfe),
    (143, 0xc4bcfe),
  ],
  [
    (70, 0x5c67f6),
    (65, 0xa492f7),
    (58, 0xe3b2f0),
    (58, 0xf8c5e9),
    (61, 0xf299be),
    (66.5, 0xce73b4),
    (72, 0x9b52b3),
    (76, 0x7b41d2),
    (86, 0x8049ec),
    (104, 0xb286ff),
    (200, 0xa992ff),
  ],
  [
    (88, 0x5762fb),
    (81, 0x9491fc),
    (73, 0xd4bbfd),
    (72, 0xeed5fc),
    (77, 0xe7c4e8),
    (80, 0xce9ccc),
    (86, 0x9a6db6),
    (94, 0x6338a8),
    (100, 0x582fbe),
    (131, 0x5c3ae0),
    (270, 0x6748f3),
  ],
  [
    (110, 0x4e64fb),
    (103, 0x8691fd),
    (93, 0xc4c0fd),
    (93, 0xe0ddfd),
    (95.5, 0xe1e4ff),
    (107, 0xc4cdff),
    (110, 0x9499f4),
    (107.5, 0x5848b4),
    (118, 0x41219b),
    (160, 0x341e9a),
    (360, 0x341e9d),
  ],
  [
    (190, 0x4061f9),
    (184, 0x6988fc),
    (175, 0x9fb5fd),
    (168, 0xb3c9fe),
    (153, 0xb1ccfe),
    (139, 0xaec5fe),
    (142, 0x709cff),
    (140, 0x3a51e9),
    (160, 0x1f1a90),
    (210, 0x170a59),
    (450, 0x170a5b),
  ],
  [
    (215, 0x3a57f6),
    (219, 0x5179fc),
    (210, 0x82a0fd),
    (200, 0x93b1fd),
    (178, 0x88abfe),
    (164, 0x7a9efe),
    (159, 0x4f7ffe),
    (160, 0x2640eb),
    (182, 0x18117f),
    (232, 0x100643),
    (490, 0x100645),
  ],
  [
    (249, 0x2a45e1),
    (247, 0x345efa),
    (237, 0x4e7dfb),
    (226, 0x4f81fb),
    (198.5, 0x3466fc),
    (189, 0x2e5cfe),
    (178, 0x2651fc),
    (175, 0x1f30d2),
    (208, 0x0f075c),
    (260, 0x090231),
    (530, 0x0a0333),
  ],
  [
    (289, 0x1f2ec3),
    (277, 0x1f3ee2),
    (267, 0x1d40e6),
    (251, 0x1c3de2),
    (223, 0x1634da),
    (214, 0x182dce),
    (205, 0x1421b7),
    (210, 0x0a1083),
    (238, 0x05022b),
    (290, 0x050228),
    (560, 0x060226),
  ],
  [
    (323, 0x121b9c),
    (307, 0x1520a7),
    (295, 0x1420ae),
    (283, 0x131ea6),
    (253, 0x0a148f),
    (245, 0x091384),
    (238, 0x050e6f),
    (248, 0x030438),
    (270, 0x010113),
    (325, 0x04021f),
    (600, 0x04021c),
  ],
  [
    (372, 0x04085a),
    (368, 0x07095c),
    (360, 0x050857),
    (342, 0x040955),
    (308, 0x010644),
    (303, 0x010534),
    (298, 0x03031a),
    (286, 0x03020f),
    (305, 0x000106),
    (352, 0x000000),
    (630, 0x02010f),
  ],
  [
    (440, 0x020229),
    (432, 0x020328),
    (420, 0x040326),
    (400, 0x020121),
    (362, 0x01010e),
    (348, 0x01010a),
    (335, 0x010208),
    (330, 0x010104),
    (330, 0x010103),
    (400, 0x000000),
    (690, 0x010107),
  ],
  [
    (550, 0x000000),
    (535, 0x000000),
    (515, 0x000000),
    (490, 0x000000),
    (450, 0x000000),
    (432, 0x000000),
    (415, 0x000000),
    (405, 0x000000),
    (440, 0x000000),
    (480, 0x000000),
    (790, 0x000000),
  ],
];

/// Where the columns of the light down the right side stand.
const _skirtSpokes = <_Spoke>[
  (806, 806, 40),
  (845, 858, 11),
  (861, 915, 2),
  (848, 970, -14),
  (805, 1035, -28),
  (735, 1110, -38),
  (600, 1270, -48),
];

/// The light down the right side, from the edge out past the frame.
const _skirt = <List<_Stop>>[
  [
    (13, 0x9cb8fe),
    (12, 0x6f92fd),
    (8, 0x5268fe),
    (10, 0x4148fb),
    (12, 0x3031cb),
    (22, 0x28189e),
    (12, 0x1b0d78),
  ],
  [
    (28, 0xd3e0ff),
    (48, 0xbeccff),
    (43, 0x7f97fe),
    (45, 0x4e66fe),
    (65, 0x3e3ff2),
    (60, 0x241eb3),
    (60, 0x1c1080),
  ],
  [
    (45, 0xedecfe),
    (74, 0xd5daff),
    (77, 0xb3bdfe),
    (80, 0x7282ff),
    (110, 0x5059ff),
    (110, 0x2f28ce),
    (120, 0x1e0f7b),
  ],
  [
    (60, 0xe0ddfe),
    (143, 0xc2bafe),
    (136, 0xbbc3fe),
    (135, 0x939efe),
    (190, 0x5a63ff),
    (190, 0x3c34ec),
    (200, 0x1f1796),
  ],
  [
    (84, 0xd4c0fe),
    (205, 0xb7a6ff),
    (215, 0xc4c8ff),
    (230, 0xb0b6ff),
    (300, 0x7c85ff),
    (420, 0x3e40f8),
    (560, 0x494cfd),
  ],
];

/// Where the columns of the rim stand, left to right and down.
const _rimSpokes = <_Spoke>[
  (-2, 611, 90),
  (130, 617.3, 89),
  (260, 625, 88),
  (390, 641, 84),
  (512, 663, 78),
  (610, 690, 71),
  (690, 722, 62),
  (752, 758, 52),
  (806, 806, 40),
  (845, 858, 24),
  (861, 915, 6),
  (848, 970, -14),
  (735, 1110, -38),
  (600, 1270, -48),
];

/// Where each of them ends, deep inside the planet.
const _rimEnds = <Offset>[
  Offset(-5, 780),
  Offset(122, 793),
  Offset(250, 812),
  Offset(314, 866),
  Offset(297, 928),
  Offset(316, 933),
  Offset(317, 951),
  Offset(320, 970),
  Offset(318, 993),
  Offset(308, 1011),
  Offset(282, 1039),
  Offset(262, 1071),
  Offset(127, 1215),
  Offset(10, 1310),
];

/// The dark inside the planet. A black row through [_rimEnds] goes before it,
/// and the first row of [_rim] after it.
const _shade = <_Stop>[
  (-88, 0x000012),
  (-90, 0x010011),
  (-92, 0x020115),
  (-112.4, 0x020114),
  (-139.2, 0x030116),
  (-166, 0x03011b),
  (-208, 0x03011b),
  (-225, 0x050122),
  (-245, 0x07022a),
  (-265, 0x080232),
  (-300, 0x08022f),
  (-310, 0x070131),
  (-290, 0x090232),
  (-266.1, 0x08022e),
];

/// The rim: the glow inside the edge, then the thin lines, then white.
const _rim = <List<_Stop>>[
  [
    (-64, 0x07002a),
    (-66, 0x030128),
    (-68, 0x080030),
    (-72, 0x08013c),
    (-86, 0x0d0248),
    (-105.8, 0x100551),
    (-121.4, 0x120860),
    (-132, 0x150e6e),
    (-142, 0x17137e),
    (-153, 0x16127c),
    (-158.7, 0x150b6f),
    (-159.4, 0x140766),
    (-146, 0x0f0550),
    (-135, 0x0b0343),
  ],
  [
    (-47, 0x150661),
    (-48.5, 0x110555),
    (-50, 0x15065f),
    (-54, 0x150763),
    (-61, 0x1b0e77),
    (-68, 0x20188e),
    (-80, 0x221f9d),
    (-108, 0x1c198e),
    (-125, 0x18198f),
    (-125, 0x161280),
    (-125, 0x170c73),
    (-120, 0x15096b),
    (-108, 0x120657),
    (-90, 0x0e0450),
  ],
  [
    (-35, 0x3823a3),
    (-36, 0x2e1c91),
    (-37, 0x32219a),
    (-39, 0x2f209b),
    (-42, 0x352eb1),
    (-46, 0x4340cf),
    (-52, 0x3e45d7),
    (-78, 0x262cb2),
    (-96, 0x1a1e9c),
    (-100, 0x190f82),
    (-104, 0x190c76),
    (-102, 0x180b73),
    (-80, 0x14085e),
    (-65, 0x110559),
  ],
  [
    (-26, 0x785df9),
    (-26, 0x775ce1),
    (-26.5, 0x896ff1),
    (-27.5, 0x7c68ed),
    (-28, 0x807bfd),
    (-32, 0x717cfe),
    (-37, 0x4f6afc),
    (-52, 0x2e3dce),
    (-74, 0x1e1b9c),
    (-86, 0x1c0f84),
    (-90, 0x1b0d7f),
    (-90, 0x1a0c7a),
    (-60, 0x150865),
    (-48, 0x12065d),
  ],
  [
    (-22, 0x8c72fc),
    (-19.5, 0xaf95ff),
    (-17.5, 0xdcc1ff),
    (-12.5, 0xe3d4fd),
    (-12.5, 0xc1c1fc),
    (-15.5, 0x95a7fe),
    (-21.5, 0x5b79fc),
    (-35, 0x373fd6),
    (-52, 0x24169a),
    (-68, 0x1f1088),
    (-74, 0x1d128b),
    (-74, 0x1b1184),
    (-44, 0x170a70),
    (-36, 0x140761),
  ],
  [
    (-18, 0x8e7efb),
    (-15, 0xcaaeff),
    (-12, 0xf0d6fe),
    (-8.5, 0xf5d9fd),
    (-8.5, 0xe1c0fd),
    (-11.5, 0xaaa6fe),
    (-16.5, 0x6e72fd),
    (-29, 0x3b3ad3),
    (-46, 0x24159b),
    (-62, 0x1e118d),
    (-68, 0x1d1697),
    (-64.5, 0x1b148e),
    (-31.5, 0x170e77),
    (-27, 0x150765),
  ],
  [
    (-7, 0x7671ff),
    (-6.5, 0xb29cff),
    (-6, 0xd3b4fd),
    (-4.5, 0xd9b6fa),
    (-4.5, 0xb194fc),
    (-6, 0x7d67fb),
    (-11, 0x4f44ee),
    (-21, 0x3a27c9),
    (-36, 0x27169d),
    (-50, 0x1d18a2),
    (-53, 0x1f1eac),
    (-49.5, 0x1d1aa2),
    (-19.5, 0x1a0f7d),
    (-18, 0x16086a),
  ],
  [
    (-1, 0x5868fe),
    (-1.25, 0x9690fd),
    (-1.5, 0xbcb2fb),
    (-2, 0xc3b5f9),
    (-2.5, 0xa3a1f9),
    (-3.5, 0x6e6efd),
    (-8, 0x4a43f1),
    (-14, 0x3929cf),
    (-22, 0x2c26c0),
    (-32, 0x272cca),
    (-34, 0x292fd4),
    (-32.5, 0x2426bb),
    (-9.5, 0x1b1186),
    (-11, 0x180a6f),
  ],
  [
    (2, 0x5d72fe),
    (1.5, 0x8f90ff),
    (1, 0xc8c5fd),
    (0, 0xd2d0fb),
    (0, 0xc5cdf9),
    (0, 0x8b9bfc),
    (-2, 0x5566fe),
    (-4, 0x4554f7),
    (-3, 0x415bfd),
    (-8, 0x425dfe),
    (-14, 0x434dfa),
    (-14.5, 0x3235db),
    (0.5, 0x20138e),
    (-4, 0x1b0b74),
  ],
  [
    (5, 0x627bfe),
    (4, 0x98a0fe),
    (3, 0xcecdfe),
    (2, 0xe7e9fd),
    (2, 0xe8f0fe),
    (3, 0xdee5fe),
    (2.6, 0x8fa9fc),
    (4.5, 0x7697fc),
    (9, 0x7296fe),
    (3, 0x697dfe),
    (-6, 0x515efd),
    (-7, 0x3e40e7),
    (8, 0x261596),
    (4, 0x1c0c78),
  ],
  [
    (9, 0x6882fd),
    (7.5, 0x9da9fd),
    (6, 0xcfcdfd),
    (4.5, 0xe8e9fe),
    (4.5, 0xf0f2fc),
    (6.5, 0xf1f3fd),
    (6.6, 0xdce6fe),
    (9.5, 0xc8d8fe),
    (13, 0xb4c6ff),
    (8, 0x7a91ff),
    (-1, 0x5a66fc),
    (0, 0x4246f1),
    (17, 0x29179d),
    (13, 0x1a0c78),
  ],
  [
    (14, 0x7385fe),
    (12.5, 0xa3aafe),
    (11, 0xd3cafd),
    (8, 0xe9e5fc),
    (8.5, 0xf1effd),
    (11, 0xf2f3fd),
    (12.5, 0xf1f3fe),
    (11.7, 0xc8d8fb),
    (16.2, 0xa4bffd),
    (12.5, 0x6e90fe),
    (7.5, 0x526afe),
    (7, 0x4048f8),
    (30, 0x2519a0),
    (26, 0x180e78),
  ],
  [
    (20, 0x8384fd),
    (17.5, 0xaca9fd),
    (15, 0xd8c5fd),
    (13, 0xf0dfff),
    (14, 0xf2e3fd),
    (16, 0xf0e9fe),
    (19, 0xf1f2fd),
    (17, 0xeff3ff),
    (23.7, 0xc2d5ff),
    (19.5, 0x7ca3fe),
    (19, 0x5a77fe),
    (36, 0x485efe),
    (52, 0x241daf),
    (50, 0x1a127f),
  ],
];

List<OMeshRect> _build(List<double> k) {
  final [dome, width, blush] = k;
  return [
    grid(
      2,
      2,
      at: (c, r) => (c.toDouble(), r.toDouble()),
      color: (_, __) => black,
    ),
    // The dome stops growing towards its right end, where it meets the light
    // that runs down the side of the planet.
    _across(
      _glowSpokes,
      _blushed(blush),
      move: (t, col, _) {
        final towardsEnd =
            (col - _growsUpTo) / (_glowSpokes.length - 1 - _growsUpTo);
        final grow = lerpD(dome, 1, smooth(towardsEnd));
        return t <= _domeFoot ? t : _domeFoot + (t - _domeFoot) * grow;
      },
    ),
    // Fades in over the right end of the dome, and out across its fringe.
    _across(
      _skirtSpokes,
      _skirt,
      opacity: (row, col) =>
          col == 0 || (col == 1 && row == _skirt.length - 1) ? 0 : 1,
    ),
    _across(
      _rimSpokes,
      [
        [
          for (final (col, spoke) in _rimSpokes.indexed)
            (_reach(spoke, _rimEnds[col]), 0x000000),
        ],
        _shade,
        [for (final (t, rgb) in _rim.first) (t + _overlap, rgb)],
      ],
      ends: _rimEnds,
      move: (t, _, end) => _widened(t, end, width),
    ),
    // Fades out over the white that the dome starts with.
    _across(
      _rimSpokes,
      _rim,
      ends: _rimEnds,
      opacity: (row, _) => row == _rim.length - 1 ? 0 : 1,
      move: (t, _, end) => t >= 0 ? t : _widened(t, end, width),
    ),
  ];
}

/// Pixels out from the edge up to which the dome keeps its place.
const double _domeFoot = 50;

/// The last spoke of the dome that grows in full.
const _growsUpTo = 6;

/// How many pixels the dark reaches out under the rim.
const double _overlap = 4;

/// How much of a spoke inside the planet belongs to the rim.
const _rimShare = 0.35;

/// Scales the rim, the part of a spoke next to the edge, by [width] and fits
/// the rest into what is left before its inner [end].
double _widened(double t, double end, double width) {
  final knee = end * _rimShare;
  if (t > knee) return t * width;
  return lerpD(knee * width, end, (t - knee) / (end - knee));
}

/// The rows of the dome with the pink ones, between [_calmBelow] and
/// [_calmAbove], pulled towards the blend of those two at 0 and pushed away
/// from it above 1. Each channel moves on its own and stops at 0 and 255.
List<List<_Stop>> _blushed(double blush) {
  int channel(int shift, int rgb, int calm, double amount) {
    final from = calm >> shift & 0xff;
    final to = rgb >> shift & 0xff;
    return lerpD(from.toDouble(), to.toDouble(), amount)
            .round()
            .clamp(0, 255) <<
        shift;
  }

  int tint(int row, int col) {
    final (t, rgb) = _glow[row][col];
    final (t0, below) = _glow[_calmBelow][col];
    final (t1, above) = _glow[_calmAbove][col];
    final calm = mix(Color(below), Color(above), (t - t0) / (t1 - t0));
    final argb = calm.toARGB32();
    final amount = lerpD(1, blush, 1 - smooth((col - _blushFrom) / _blushFade));
    return channel(16, rgb, argb, amount) |
        channel(8, rgb, argb, amount) |
        channel(0, rgb, argb, amount);
  }

  return [
    for (final (row, stops) in _glow.indexed)
      [
        for (final (col, (t, rgb)) in stops.indexed)
          (
            t,
            row > _calmBelow && row < _calmAbove ? tint(row, col) : rgb,
          ),
      ],
  ];
}

/// The rows of the dome on either side of its pink ones.
const _calmBelow = 1;
const _calmAbove = 7;

/// The spoke from which the hold on the pink lets go, and over how many.
const _blushFrom = 3;
const _blushFade = 4;

/// The place inside the edge, in pixels out from it, where a spoke with an
/// inner end turns towards that end.
const double _bendAt = -60;

/// The point [t] pixels out from the edge along [spoke]. Past [_bendAt] the
/// spoke turns towards [end].
Offset _on(_Spoke spoke, double t, Offset? end) {
  final (x, y, degrees) = spoke;
  final out = Offset.fromDirection(-degrees * math.pi / 180);
  if (end == null || t >= _bendAt) return Offset(x, y) + out * t;
  final bend = Offset(x, y) + out * _bendAt;
  final inward = end - bend;
  return bend + inward * ((_bendAt - t) / inward.distance);
}

/// How far along [spoke] its inner [end] lies, as [_on] counts it.
double _reach(_Spoke spoke, Offset end) =>
    _bendAt - (end - _on(spoke, _bendAt, null)).distance;

/// A mesh with a column on every spoke and a row through every stop. Rows
/// are smooth curves; columns run straight from stop to stop.
///
/// [ends] are the inner ends of spokes that turn inside the planet, and
/// [move] shifts a stop along its spoke, given the column and how far
/// along the spoke its inner end lies.
OMeshRect _across(
  List<_Spoke> spokes,
  List<List<_Stop>> rows, {
  List<Offset>? ends,
  double Function(double t, int col, double end)? move,
  double Function(int row, int col)? opacity,
}) {
  final points = [
    for (final row in rows)
      [
        for (final (c, (t, _)) in row.indexed)
          _on(
            spokes[c],
            move?.call(
                  t,
                  c,
                  ends == null ? 0 : _reach(spokes[c], ends[c]),
                ) ??
                t,
            ends?[c],
          ),
      ],
  ];

  OVertex at(Offset p) => OVertex(p.dx / _w, p.dy / _h);

  OVertex vertex(int r, int c) {
    final p = points[r][c];
    final slope = _slope(points[r], c);
    OVertex along(int col) {
      final reach = (points[r][col] - p).distance / 3;
      return at(col > c ? p + slope * reach : p - slope * reach);
    }

    OVertex toward(int row) => at(p + (points[row][c] - p) / 3);
    return BezierOVertex(
      p.dx / _w,
      p.dy / _h,
      north: r == 0 ? null : toward(r - 1),
      east: c == spokes.length - 1 ? null : along(c + 1),
      south: r == rows.length - 1 ? null : toward(r + 1),
      west: c == 0 ? null : along(c - 1),
    );
  }

  return OMeshRect(
    width: spokes.length,
    height: rows.length,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < rows.length; r++)
        for (var c = 0; c < spokes.length; c++) vertex(r, c),
    ],
    colors: [
      for (final (r, row) in rows.indexed)
        for (final (c, (_, rgb)) in row.indexed)
          fade(Color(0xff000000 | rgb), opacity?.call(r, c) ?? 1),
    ],
  );
}

/// The direction in which a smooth curve through [p] passes its point [i].
Offset _slope(List<Offset> p, int i) {
  if (i == 0) return (p[1] - p[0]) / (p[1] - p[0]).distance;
  final before = p[i] - p[i - 1];
  final a = before.distance;
  if (i == p.length - 1) return before / a;
  final after = p[i + 1] - p[i];
  final b = after.distance;
  return (before * (b / a) + after * (a / b)) / (a + b);
}
