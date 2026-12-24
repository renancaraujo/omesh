import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const monolithGrain = OMeshGrain(
  amount: 0.026,
  scatter: 1.2,
  shadows: 0.8,
  highlights: 0.9,
);

final GalleryEntry monolithEntry = stillLayers(
  'Monolith',
  'Sky and sea are sheets whose rows follow the bands and the waves, with '
      'tapered streaks of light and a black block on top.',
  _build,
  knobs: const [
    Knob('Tilt', 0.1, min: -0.05, max: 0.24),
    Knob('Swell', 1, min: 0.3, max: 1.7),
    Knob('Height', 1, min: 0.7, max: 7),
  ],
);

/// A mesh of rows that run across the picture, or part of it.
///
/// [xs] are its columns. Each row has a sway, a height for every column, in ten
/// thousandths of the picture, and a color for every column. The sway slides
/// the middle of the row sideways along its own curve, so the colors of
/// neighboring rows do not line up.
class _Sheet {
  const _Sheet(
    this.xs,
    this.rows, {
    this.space = OMeshColorSpace.oklab,
    this.smooth = true,
  });

  final List<double> xs;
  final List<(double, List<int>, List<int>)> rows;
  final OMeshColorSpace space;

  /// Whether colors ease from vertex to vertex instead of blending evenly.
  final bool smooth;
}

/// The sky, top to bottom.
const _sky = _Sheet(
  [-0.02, 0.2, 0.45, 0.72, 1.02],
  [
    // Black.
    (
      0,
      [-1416, -1400, -1350, -1300, -1250],
      [0xff010101, 0xff010101, 0xff010101, 0xff010101, 0xff010101],
    ),
    (
      0,
      [1318, 1483, 1688, 1912, 2221],
      [0xff010802, 0xff010802, 0xff010802, 0xff010802, 0xff010802],
    ),
    (
      0,
      [1838, 1973, 2144, 2382, 2721],
      [0xff05151b, 0xff05151b, 0xff05151b, 0xff05151b, 0xff05151b],
    ),
    // Deep blue, bright blue and white.
    (
      0,
      [2309, 2392, 2566, 2811, 3157],
      [0xff0c38a8, 0xff0c38a8, 0xff0c38a8, 0xff0c38a8, 0xff0c38a8],
    ),
    (
      0,
      [2638, 2752, 2983, 3257, 3641],
      [0xff56a0de, 0xff56a0de, 0xff56a0de, 0xff56a0de, 0xff56a0de],
    ),
    (
      0,
      [2937, 3063, 3289, 3611, 3971],
      [0xffc6ceee, 0xffc5cfee, 0xffc1cdec, 0xffc1cdec, 0xffbcc9ea],
    ),
    (
      0,
      [3433, 3590, 3809, 4138, 4469],
      [0xfff1ddef, 0xfff1ddef, 0xffefdcef, 0xffefdbef, 0xfff1daed],
    ),
    // Pink.
    (
      0,
      [3595, 3820, 4060, 4325, 4668],
      [0xfff0b2c4, 0xfff1b9cd, 0xfff0c3de, 0xfff1c5e0, 0xfff2c4d9],
    ),
    (
      0,
      [3736, 3986, 4177, 4464, 4742],
      [0xffed9788, 0xffef9993, 0xfff0acc3, 0xfff1b1ca, 0xfff1afc1],
    ),
    // Orange, red at the left.
    (
      0,
      [3800, 4102, 4479, 4793, 5255],
      [0xfff18c70, 0xffef8f73, 0xffef9383, 0xfff09a93, 0xfff09a86],
    ),
    (
      0,
      [3914, 4298, 4753, 5130, 5532],
      [0xffe95a47, 0xffeb604a, 0xfff0825f, 0xffef9474, 0xfff09b7d],
    ),
    (
      0,
      [4491, 4871, 5229, 5504, 5700],
      [0xffde2f32, 0xffe43f3b, 0xffee6a4f, 0xffef8f66, 0xffef9b79],
    ),
    (
      0,
      [6984, 7165, 7391, 7674, 8024],
      [0xffe03840, 0xffe54040, 0xfff27254, 0xfff0936b, 0xfff09a80],
    ),
  ],
);

/// The haze behind the slope of the left wave, crimson with a dark smear.
const _slope = _Sheet(
  [-0.02, 0.1, 0.18, 0.23, 0.28, 0.36, 0.47],
  [
    // The clear upper edge of the haze.
    (
      0,
      [5000, 5220, 5400, 5480, 5560, 5700, 5990],
      [
        0x00b0252a, 0x00d9333e, 0x00d13236, 0x00dd3941, 0x00dd3843, //
        0x00e24449, 0x00e5584a, //
      ],
    ),
    (
      0.01,
      [5050, 5285, 5455, 5550, 5640, 5790, 6060],
      [
        0xffb0252a, 0xffd9333e, 0xffd13236, 0xffdd3941, 0xffdd3843, //
        0xffe24449, 0xffe5584a, //
      ],
    ),
    // A dark smear that thins out into red.
    (
      -0.01,
      [5090, 5325, 5510, 5600, 5700, 5880, 6130],
      [
        0xff932325, 0xffb62d3c, 0xff851f1c, 0xff74241f, 0xffc6323f, //
        0xffd3353f, 0xffd8403f, //
      ],
    ),
    (
      0.01,
      [5125, 5365, 5555, 5660, 5775, 5980, 6190],
      [
        0xff5a272f, 0xff491d30, 0xff711c17, 0xff0a0606, 0xff7a2024, //
        0xffd63442, 0xffd03a40, //
      ],
    ),
    // The edge under the wave.
    (
      0,
      [5165, 5415, 5620, 5765, 5935, 6175, 6350],
      [
        0xff952c2d, 0xff59212f, 0xff10121a, 0xff160f18, 0xff7a2440, //
        0xffb8303c, 0xffc73550, //
      ],
    ),
  ],
);

/// The water, from the crest of the waves to the bottom of the picture.
///
/// Its rows are lighter and darker in turn and follow the streaks. They fall
/// from the back of the left wave, meet at the foot of the block and fan out
/// again to the right.
const _water = _Sheet(
  [-0.02, 0.1, 0.22, 0.335, 0.45, 0.62, 0.81, 1.02],
  [
    // A clear row, then the edge of the waves.
    (
      0,
      [5095, 5335, 5685, 6045, 6240, 6160, 6115, 6100],
      [
        0x00000e19, 0x00001a2b, 0x0010141c, 0x00862c49, 0x00c84c86, //
        0x00cc5c98, 0x0034307c, 0x003a3480, //
      ],
    ),
    (
      0,
      [5145, 5385, 5730, 6080, 6272, 6222, 6185, 6150],
      [
        0xff000e19, 0xff001a2b, 0xff10141c, 0xff862c49, 0xffc84c86, //
        0xffcc5c98, 0xff34307c, 0xff3a3480, //
      ],
    ),
    (
      0,
      [5230, 5500, 5820, 6110, 6305, 6285, 6220, 6190],
      [
        0xff000100, 0xff000904, 0xff001119, 0xff1c2450, 0xffc858a0, //
        0xff6a4490, 0xff0e2c68, 0xff102c64, //
      ],
    ),
    (
      0.01,
      [5500, 5720, 5970, 6150, 6335, 6335, 6290, 6330],
      [
        0xff050f0f, 0xff03141b, 0xff071e3a, 0xff102c60, 0xffc05aa8, //
        0xff1e3a7c, 0xff061f3e, 0xff03192c, //
      ],
    ),
    (
      -0.01,
      [5750, 5900, 6080, 6185, 6350, 6355, 6357, 6430],
      [
        0xff041317, 0xff051721, 0xff09234b, 0xff2c3c7c, 0xff8a4c9c, //
        0xff173874, 0xff021c34, 0xff09264a, //
      ],
    ),
    (
      0.01,
      [5930, 6030, 6180, 6220, 6365, 6375, 6396, 6530],
      [
        0xff061928, 0xff06203c, 0xff09285a, 0xffa04e98, 0xffac549e, //
        0xff0f3070, 0xff08233e, 0xff041c30, //
      ],
    ),
    (
      -0.005,
      [6080, 6160, 6265, 6280, 6380, 6400, 6474, 6669],
      [
        0xff05203c, 0xff05254d, 0xff113175, 0xff5a4694, 0xff603f92, //
        0xff0f306e, 0xff02182a, 0xff001524, //
      ],
    ),
    (
      0,
      [6230, 6280, 6340, 6340, 6395, 6430, 6540, 6738],
      [
        0xff072144, 0xff082961, 0xff273985, 0xff914997, 0xff8a4a96, //
        0xff0a2660, 0xff061d34, 0xff062444, //
      ],
    ),
    (
      0,
      [6396, 6396, 6406, 6396, 6412, 6470, 6611, 6806],
      [
        0xff072658, 0xff0a2d72, 0xff0f3281, 0xff9a56ad, 0xff744697, //
        0xff082655, 0xff08264a, 0xff021a30, //
      ],
    ),
    (
      0.005,
      [6500, 6520, 6533, 6445, 6440, 6523, 6670, 6900],
      [
        0xff05235e, 0xff0d3291, 0xff6b69cf, 0xff1a42a6, 0xff5d4295, //
        0xff05224c, 0xff041c34, 0xff052244, //
      ],
    ),
    (
      -0.005,
      [6570, 6600, 6591, 6474, 6480, 6590, 6728, 7001],
      [
        0xff0a2a73, 0xff0e379d, 0xff1c47b5, 0xff2046ab, 0xff6a4b9c, //
        0xff0a2962, 0xff001526, 0xff0a2e5e, //
      ],
    ),
    (
      0.01,
      [6620, 6669, 6630, 6520, 6530, 6650, 6820, 7138],
      [
        0xff123aa5, 0xff0b3295, 0xff1b4ab7, 0xff1a40a3, 0xff1e3387, //
        0xff0c3182, 0xff06244a, 0xff031e3c, //
      ],
    ),
    (
      -0.01,
      [6670, 6740, 6670, 6560, 6562, 6710, 6914, 7240],
      [
        0xff1044b7, 0xff0f37a1, 0xff1042a4, 0xff163fa5, 0xff1d2e85, //
        0xff092a63, 0xff0b2f66, 0xff06244c, //
      ],
    ),
    (
      0.01,
      [6720, 6806, 6730, 6610, 6601, 6770, 6960, 7353],
      [
        0xff1f4ec6, 0xff2d5ccf, 0xff0d3194, 0xff0f46b2, 0xff122682, //
        0xff0f2e6d, 0xff062858, 0xff0a2c5e, //
      ],
    ),
    (
      -0.01,
      [6777, 6850, 6787, 6690, 6700, 6840, 7001, 7420],
      [
        0xff082d86, 0xff1442b1, 0xff1d53ba, 0xff0a2a82, 0xff0a2571, //
        0xff0b2a61, 0xff04224a, 0xff072655, //
      ],
    ),
    (
      0.015,
      [6830, 6920, 6830, 6790, 6790, 6875, 7055, 7480],
      [
        0xff0c3691, 0xff0a3194, 0xff1949b3, 0xff06255f, 0xff052555, //
        0xff04224e, 0xff052d5c, 0xff052655, //
      ],
    ),
    (
      -0.015,
      [6914, 6992, 6875, 6850, 6880, 6914, 7150, 7578],
      [
        0xff153fa5, 0xff0c3296, 0xff0c3295, 0xff082765, 0xff042558, //
        0xff0d2b65, 0xff07224d, 0xff092858, //
      ],
    ),
    (
      0.01,
      [6970, 7041, 6953, 6943, 6960, 7020, 7260, 7660],
      [
        0xff123ea7, 0xff0e3ea3, 0xff1642ab, 0xff041f46, 0xff052247, //
        0xff062755, 0xff061e41, 0xff07234c, //
      ],
    ),
    (
      -0.01,
      [7031, 7119, 7050, 7030, 7001, 7110, 7370, 7740],
      [
        0xff0f3aa5, 0xff072e8b, 0xff0b308e, 0xff0a2976, 0xff031f43, //
        0xff06214c, 0xff052041, 0xff072243, //
      ],
    ),
    (
      0.02,
      [7070, 7158, 7130, 7160, 7177, 7220, 7450, 7861],
      [
        0xff143ead, 0xff09318f, 0xff093075, 0xff092769, 0xff071f4b, //
        0xff081e48, 0xff05203e, 0xff06213f, //
      ],
    ),
    (
      -0.02,
      [7180, 7260, 7240, 7260, 7290, 7330, 7530, 7929],
      [
        0xff0b3389, 0xff0d2f89, 0xff0a2a71, 0xff082b6c, 0xff082147, //
        0xff071f40, 0xff041e36, 0xff052244, //
      ],
    ),
    (
      0.01,
      [7310, 7363, 7363, 7343, 7412, 7402, 7607, 8010],
      [
        0xff0c2f86, 0xff0a2e75, 0xff07266d, 0xff052656, 0xff051c44, //
        0xff051f39, 0xff021c33, 0xff061e40, //
      ],
    ),
    (
      -0.01,
      [7360, 7420, 7441, 7421, 7480, 7519, 7700, 8090],
      [
        0xff092f7e, 0xff0c3178, 0xff05286e, 0xff0d2962, 0xff06234e, //
        0xff072240, 0xff052038, 0xff04203c, //
      ],
    ),
    (
      0.02,
      [7430, 7480, 7500, 7529, 7560, 7568, 7790, 8180],
      [
        0xff062a64, 0xff092a71, 0xff092b74, 0xff07255c, 0xff06224c, //
        0xff051e41, 0xff05203b, 0xff05213d, //
      ],
    ),
    (
      -0.01,
      [7520, 7548, 7607, 7597, 7646, 7680, 7890, 8280],
      [
        0xff032142, 0xff072c6a, 0xff153b9d, 0xff092c66, 0xff082a60, //
        0xff051e40, 0xff042144, 0xff042246, //
      ],
    ),
    (
      0.01,
      [7646, 7626, 7753, 7734, 7740, 7800, 8010, 8400],
      [
        0xff042243, 0xff0c2d75, 0xff052552, 0xff04264d, 0xff032651, //
        0xff051d42, 0xff052349, 0xff062449, //
      ],
    ),
    (
      -0.02,
      [7802, 7750, 7871, 7850, 7832, 7930, 8160, 8550],
      [
        0xff06254b, 0xff06244a, 0xff0c2870, 0xff08255f, 0xff03224e, //
        0xff07224f, 0xff02244e, 0xff042551, //
      ],
    ),
    (
      0.02,
      [7939, 7861, 8076, 7978, 7980, 8110, 8360, 8740],
      [
        0xff042346, 0xff03244c, 0xff062550, 0xff082661, 0xff062553, //
        0xff052452, 0xff062553, 0xff04254f, //
      ],
    ),
    (
      -0.02,
      [8150, 8150, 8180, 8150, 8200, 8350, 8600, 8950],
      [
        0xff052352, 0xff062553, 0xff07275d, 0xff08265a, 0xff08265c, //
        0xff08265c, 0xff062656, 0xff062456, //
      ],
    ),
    (
      0.03,
      [8450, 8450, 8400, 8400, 8450, 8650, 8900, 9230],
      [
        0xff072556, 0xff072656, 0xff07265d, 0xff092763, 0xff092763, //
        0xff092867, 0xff082762, 0xff082756, //
      ],
    ),
    (
      -0.03,
      [8850, 8800, 8750, 8750, 8800, 9000, 9280, 9600],
      [
        0xff072558, 0xff08255d, 0xff082761, 0xff0a2863, 0xff0a2968, //
        0xff092c71, 0xff062c72, 0xff082b70, //
      ],
    ),
    (
      0.02,
      [9250, 9200, 9150, 9150, 9230, 9400, 9660, 9850],
      [
        0xff092763, 0xff082869, 0xff062c72, 0xff08296e, 0xff082b71, //
        0xff082d79, 0xff0a2e7e, 0xff082d74, //
      ],
    ),
    (
      0,
      [10195, 10195, 10195, 10195, 10195, 10195, 10195, 10195],
      [
        0xff082b6e, 0xff092d7a, 0xff0b2c80, 0xff0a2b7c, 0xff0b2d7c, //
        0xff0c2d7e, 0xff092c73, 0xff092d76, //
      ],
    ),
  ],
  space: OMeshColorSpace.linear,
  smooth: false,
);

/// The pink light along the horizon, from the block to the right edge.
const _crest = _Sheet(
  [
    0.53, 0.56, 0.6, 0.645, 0.685, 0.72, 0.75, //
    0.815, 0.845, 0.87, 0.905, 0.94, 1.02, //
  ],
  [
    // A clear row, then the bright top.
    (
      0,
      [
        6225, 6165, 6165, 6155, 6095, 6110, 6095, //
        6035, 6055, 6060, 6045, 6025, 6045, //
      ],
      [
        0x008b4daa, 0x00d75e8c, 0x00d56294, 0x00c85c9c, 0x00d25b95, //
        0x00e36e91, 0x00dc6493, 0x00d86488, 0x00dc6a88, 0x00ee7489, //
        0x00e66c7e, 0x00e66c84, 0x00e87c84, //
      ],
    ),
    (
      0,
      [
        6262, 6220, 6215, 6205, 6150, 6155, 6145, //
        6085, 6095, 6112, 6090, 6085, 6095, //
      ],
      [
        0x008b4daa, 0xffd75e8c, 0xffd56294, 0xffc85c9c, 0xffd25b95, //
        0xffe36e91, 0xffdc6493, 0xffd86488, 0xffdc6a88, 0xffee7489, //
        0xffe66c7e, 0xffe66c84, 0xffe87c84, //
      ],
    ),
    // Violet under it, thicker and thinner in turn.
    (
      0,
      [
        6290, 6270, 6260, 6250, 6195, 6185, 6180, //
        6130, 6125, 6135, 6130, 6130, 6125, //
      ],
      [
        0x00994da1, 0xff99549d, 0xffb04e97, 0xffaf539f, 0xffb4539d, //
        0xffa04690, 0xffbb559c, 0xffbe5092, 0xff9a4690, 0xffd66590, //
        0xffde5c82, 0xffb84c80, 0xffb85488, //
      ],
    ),
    (
      0,
      [
        6325, 6300, 6300, 6300, 6245, 6212, 6205, //
        6180, 6150, 6160, 6175, 6185, 6150, //
      ],
      [
        0x009e499c, 0xff80549e, 0xff84468e, 0xff8a4998, 0xff7a4494, //
        0xff9a509a, 0xff8a4e9b, 0xffa4458f, 0xff7a4292, 0xffa45596, //
        0xffb8548e, 0xffb8508f, 0xff7a4490, //
      ],
    ),
    // Clear again, over the water.
    (
      0,
      [
        6355, 6330, 6328, 6330, 6272, 6240, 6238, //
        6212, 6182, 6188, 6203, 6215, 6182, //
      ],
      [
        0x009e499c, 0x0080549e, 0x0084468e, 0x008a4998, 0x007a4494, //
        0x009a509a, 0x008a4e9b, 0x00a4458f, 0x007a4292, 0x00a45596, //
        0x00b8548e, 0x00b8508f, 0x007a4490, //
      ],
    ),
  ],
  space: OMeshColorSpace.linear,
);

/// A thin streak that tapers to a point at both ends.
class _Streak {
  const _Streak(
    this.x0,
    this.y0,
    this.x1,
    this.y1,
    this.color,
    this.above,
    this.below, [
    this.bend = 0,
    this.peak = 0.5,
    this.wave = 0,
  ]);

  /// One end.
  final double x0;
  final double y0;

  /// The other end.
  final double x1;
  final double y1;

  /// The color where the streak is strongest.
  final int color;

  /// How far the color reaches above and below the line at its widest.
  final double above;
  final double below;

  /// How far down the middle hangs from a straight line.
  final double bend;

  /// How far along the streak is strongest, from 0 to 1.
  final double peak;

  /// How far the first half swings down and the second half up.
  final double wave;
}

/// Faint pink lines along the lower border of the white band.
const _skyLines = [
  _Streak(0.3, 0.387, 0.78, 0.433, 0x60e098c4, 0.003, 0.007),
  _Streak(-0.06, 0.349, 0.4, 0.3945, 0x70e09cba, 0.003, 0.005, 0, 0.3),
];

/// The red reflection under the block, a pink sliver beside its foot, the pink
/// strands that meet left of it and the swells of the crest.
const _shine = [
  _Streak(0.48, 0.6465, 0.548, 0.6595, 0xfff0506c, 0.005, 0.006, 0, 0.62),
  _Streak(0.5, 0.6335, 0.585, 0.644, 0xffcc58a0, 0.003, 0.004, 0, 0.6),
  _Streak(
    0.165,
    0.6565,
    0.42,
    0.631,
    0xc0e070b0,
    0.0014,
    0.0028,
    0,
    0.32,
    0.002,
  ),
  _Streak(0.18, 0.627, 0.36, 0.636, 0xd8d060ac, 0.0015, 0.003, 0.002, 0.45),
  _Streak(0.255, 0.606, 0.38, 0.622, 0xd8d05ca8, 0.0015, 0.003, 0.004, 0.4),
  _Streak(0.6, 0.6285, 0.7, 0.6215, 0xc84a3684, 0.0015, 0.0025),
  _Streak(0.8, 0.6135, 0.9, 0.621, 0xf01c2c78, 0.003, 0.003, 0, 0.45),
  _Streak(0.845, 0.606, 0.945, 0.6205, 0xe0e8607c, 0.002, 0.003),
  _Streak(0.925, 0.6085, 1.03, 0.618, 0xe0e06080, 0.002, 0.003),
];

/// Light and dark streaks in the water.
const _glints = [
  _Streak(0.525, 0.6425, 0.67, 0.6375, 0xc00d2c70, 0.004, 0.004, 0, 0.45),
  _Streak(0.09, 0.744, 0.29, 0.769, 0x702450bb, 0.0025, 0.006, 0, 0.55),
  _Streak(0.68, 0.669, 0.86, 0.707, 0x70143a78, 0.003, 0.005, 0, 0.45),
  _Streak(0.7, 0.632, 0.92, 0.653, 0x90021828, 0.003, 0.005),
];

/// The horizon, from the wave on the left to the right edge.
const _horizonXs = [-0.02, 0.1, 0.2, 0.28, 0.36, 0.44, 0.55, 0.7, 0.85, 1.02];
const _horizonYs = [
  0.5145, 0.5395, 0.5675, 0.5945, 0.616, 0.628, 0.626, 0.617, 0.6125, 0.613, //
];

/// The height of a level sea.
const _seaLevel = 0.626;

/// The slope of the sky as its rows are written.
const _skySlope = 0.1;

/// Moves a point down, by an amount that depends on where it is.
typedef _Shift = double Function(double x, double y);

/// A smooth curve through [ys] at [xs], read at [x].
double _curve(List<double> xs, List<double> ys, double x) {
  final last = xs.length - 1;
  double chord(int i) => (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]);
  double slope(int i) {
    if (i == 0) return chord(0);
    if (i == last) return chord(last - 1);
    final before = xs[i] - xs[i - 1];
    final after = xs[i + 1] - xs[i];
    return (chord(i - 1) * after + chord(i) * before) / (before + after);
  }

  var i = 0;
  while (i < last - 1 && x > xs[i + 1]) {
    i++;
  }
  final h = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / h;
  final s = 1 - t;
  return s * s * (1 + 2 * t) * ys[i] +
      t * t * (3 - 2 * t) * ys[i + 1] +
      t * s * h * (s * slope(i) - t * slope(i + 1));
}

/// Builds [sheet], with every vertex moved down by [shift].
OMeshRect _mesh(_Sheet sheet, _Shift shift) {
  final xs = sheet.xs;
  final from = xs.first;
  final to = xs.last;
  final heights = [
    for (final (_, ys, _) in sheet.rows)
      [
        for (final (c, y) in ys.indexed) y / 10000 + shift(xs[c], y / 10000),
      ],
  ];
  return surface(
    cols: xs.length,
    rows: heights.length,
    us: [for (final x in xs) (x - from) / (to - from)],
    space: sheet.space,
    smoothColors: sheet.smooth,
    at: (row, u) {
      final sway = sheet.rows[row].$1 * math.sin(math.pi * u);
      final x = lerpD(from, to, u) + sway;
      return Offset(x, _curve(xs, heights[row], x));
    },
    color: (row, col, _) => C(sheet.rows[row].$3[col]),
  );
}

/// Builds [streaks] as one mesh, moved down by [shift].
///
/// Each streak is three rows: clear, its color, clear. The rows meet at the
/// two ends. The patches from one streak to the next are clear all over. The
/// first streak is on top.
OMeshRect _light(List<_Streak> streaks, _Shift shift) {
  return surface(
    cols: 3,
    rows: streaks.length * 3,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final s = streaks[row ~/ 3];
      // 0 at the ends of the streak and 1 in the middle column.
      final arch = 4 * u * (1 - u);
      final along = u + (s.peak - 0.5) * arch;
      final reach = [-s.above, 0.0, s.below][row % 3];
      final x = lerpD(s.x0, s.x1, along);
      final y = lerpD(s.y0, s.y1, along) +
          (s.bend + reach) * arch +
          s.wave * math.sin(tau * u);
      return Offset(x, y + shift(x, y));
    },
    color: (row, col, _) => fade(
      C(streaks[row ~/ 3].color),
      col == 1 && row % 3 == 1 ? 1 : 0,
    ),
  );
}

/// The block: two faces that meet on an upright edge, black at the top and
/// blue at the foot, with a clear rim a hair wide around them.
///
/// Above 1, [height] lifts the top. Below 1, it lets the block sink. The blue
/// at the foot stays the same size. The block is moved [drop] down.
OMeshRect _block(double height, double drop) {
  const rim = 0.0013;
  // The left, middle and right edges: x and y of the top, x and y of the
  // foot, and the color of the foot.
  const edges = [
    (0.4688, 0.5867, 0.4630, 0.6272, 0xff2c3ca6),
    (0.5088, 0.5804, 0.5050, 0.6266, 0xff2438a2),
    (0.5466, 0.5902, 0.5419, 0.6250, 0xff4a42aa),
  ];
  // The colors down the faces, and how far below the top of a block of
  // height 1 each one is.
  const stops = [(0.0, 0xff010306), (0.4, 0xff040a1e), (0.72, 0xff061552)];
  final lift = (height - 1) * 0.044;
  final sunk = height < 1 ? -lift : 0.0;
  return grid(
    5,
    6,
    straight: true,
    space: OMeshColorSpace.linear,
    at: (c, r) {
      final (topX, topY, footX, footY, _) = edges[(c - 1).clamp(0, 2)];
      final t = r < 4 ? stops[(r - 1).clamp(0, 2)].$1 : 1.0;
      final side = c == 0 ? -rim : (c == 4 ? rim : 0);
      final end = r == 0 ? -rim : (r == 5 ? 4 * rim : 0);
      final top = topY - lift;
      final y = r < 2 ? top : lerpD(topY + sunk, footY, t);
      final x = height < 1
          ? topX + (footX - topX) * (y - top) / (footY - topY)
          : lerpD(topX, footX, (y - top) / (footY - top));
      return (x + side, y + end + drop);
    },
    color: (c, r) => fade(
      C(r < 4 ? stops[(r - 1).clamp(0, 2)].$2 : edges[(c - 1).clamp(0, 2)].$5),
      c == 0 || c == 4 || r == 0 || r == 5 ? 0 : 1,
    ),
  );
}

List<OMeshRect> _build(List<double> k) {
  final [tilt, swell, height] = k;

  double horizon(double x) => _curve(_horizonXs, _horizonYs, x);
  double lean(double x, double y) => (tilt - _skySlope) * (x - 0.5);
  // The waves grow from sea level at the horizon and die out at the bottom.
  double heave(double x, double y) =>
      (swell - 1) *
      (horizon(x) - _seaLevel) *
      (1 - smooth((y - horizon(x)) / 0.4));

  return [
    _mesh(_sky, lean),
    _light(_skyLines, lean),
    _mesh(_slope, heave),
    _mesh(_water, heave),
    _block(height, heave(0.505, 0.627)),
    _mesh(_crest, heave),
    _light(_glints, heave),
    _light(_shine, heave),
  ];
}
