import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Fine grain, strongest in the middle tones, faint in the darks and the
/// light.
const duskBankGrain = OMeshGrain(
  amount: 0.06,
  scatter: 1,
  shadows: 0.32,
  midtones: 0.68,
  highlights: 0.25,
);

/// Where the columns of the bank sit across the picture. They gather on the
/// left of the middle, where blue turns to violet in one quick step.
const _xs = <double>[
  -0.01, 0.255, 0.288, 0.33, 0.354, 0.42, 0.5, 0.585, 0.65, 0.71, //
  0.775, 0.86, 1.01,
];

/// Where the rows of the bank sit: 0 is the crest, -1 the top of the
/// picture and 1 the bottom.
const _rows = <double>[
  -1, -0.7, -0.47, -0.34, -0.235, -0.165, -0.1, -0.05, 0, //
  0.05, 0.11, 0.19, 0.275, 0.355, 0.45, 0.62, 1,
];

/// The color of every vertex of the bank, one line of [_xs] for each of
/// [_rows].
const _colors = <List<int>>[
  [
    0xff010a09, 0xff020c13, 0xff020d16, 0xff020e1b, 0xff03101d, 0xff031227, //
    0xff051431, 0xff061635, 0xff071536, 0xff071431, 0xff041228, 0xff04101f, //
    0xff04101c,
  ],
  [
    0xff031225, 0xff031229, 0xff04132c, 0xff051431, 0xff071636, 0xff0d183d, //
    0xff13183a, 0xff191935, 0xff19172e, 0xff15162a, 0xff101322, 0xff0a101c, //
    0xff080f1a,
  ],
  [
    0xff082359, 0xff0a2457, 0xff0e2459, 0xff1c285c, 0xff252b5f, 0xff3e2d5a, //
    0xff4e2b4a, 0xff54293a, 0xff522734, 0xff47222d, 0xff3a1c26, 0xff26161d, //
    0xff1d1519,
  ],
  [
    0xff133e95, 0xff123a8c, 0xff1d3e90, 0xff35408d, 0xff464591, 0xff6d4a82, //
    0xff85425e, 0xff8f3b46, 0xff8f3637, 0xff813031, 0xff6b2829, 0xff522127, //
    0xff431e22,
  ],
  [
    0xff295dd5, 0xff2657cb, 0xff355ed0, 0xff4a5bc5, 0xff6266d4, 0xff906cc6, //
    0xffb0608f, 0xffc15360, 0xffc44947, 0xffc04239, 0xffb13b31, 0xff963330, //
    0xff84302d,
  ],
  [
    0xff3e7af2, 0xff3972ee, 0xff4b79f0, 0xff5c77ee, 0xff7485f3, 0xff9888ee, //
    0xffb77cca, 0xffce698a, 0xffd95d60, 0xffdd544b, 0xffdb493b, 0xffcc4033, //
    0xffc23d31,
  ],
  [
    0xff5d9bf9, 0xff5391f7, 0xff659bfa, 0xff7499f8, 0xff8ba7f9, 0xffa4a7f7, //
    0xffb498ef, 0xffcb86c7, 0xffda7794, 0xffe26968, 0xffe75e4a, 0xffea5341, //
    0xffe9503f,
  ],
  [
    0xff8abafb, 0xff76affa, 0xff86b7fb, 0xff90b7fa, 0xffa3bffc, 0xffb2c0fb, //
    0xffb7acf6, 0xffc79ae7, 0xffd58dc8, 0xffdf7d94, 0xffe8756d, 0xffec6b54, //
    0xffec6a53,
  ],
  [
    0xffb7d8fe, 0xffafd5fd, 0xffb1d5fc, 0xffb2d4fe, 0xffb7d5fd, 0xffbed2fe, //
    0xffbcbdfb, 0xffc5adf5, 0xffd39ce4, 0xffdd8ebc, 0xffe68690, 0xffeb8275, //
    0xffec8981,
  ],
  [
    0xffb2d3fe, 0xffb0d7fd, 0xffb2d6fd, 0xffb2d2fe, 0xffb5d5fd, 0xffbbd0fe, //
    0xffb8bcfa, 0xffc1abf6, 0xffcf9ae5, 0xffdb88b7, 0xffe57a7f, 0xffea7159, //
    0xffeb7963,
  ],
  [
    0xff93c2fd, 0xff9cc8fd, 0xff9ec8fc, 0xff9fc7fc, 0xffa2c7fc, 0xffa4c2fc, //
    0xffa9b2f9, 0xffb7a2f3, 0xffc98eda, 0xffd77698, 0xffe1615a, 0xffe45242, //
    0xffe95542,
  ],
  [
    0xff72acfb, 0xff74aefc, 0xff77b1fd, 0xff79b0fc, 0xff7db2fc, 0xff7dacfa, //
    0xff869efa, 0xff9f89ea, 0xffb676b8, 0xffbf5c6e, 0xffba4844, 0xffab3a30, //
    0xffb53b2d,
  ],
  [
    0xff5696f9, 0xff5695f9, 0xff5696fa, 0xff5896f9, 0xff5c96fb, 0xff5c91f9, //
    0xff6182f5, 0xff7570cd, 0xff835d90, 0xff844559, 0xff733337, 0xff5f2828, //
    0xff5a2422,
  ],
  [
    0xff4783f5, 0xff427ff3, 0xff427ef2, 0xff437ff2, 0xff447ff2, 0xff447aef, //
    0xff446ddf, 0xff4d58ab, 0xff4b4273, 0xff463048, 0xff37202a, 0xff281718, //
    0xff1f1310,
  ],
  [
    0xff3671e6, 0xff3068e0, 0xff2f68df, 0xff3066e0, 0xff3267de, 0xff2f61d5, //
    0xff2a56ba, 0xff27428a, 0xff202d5b, 0xff1d1d36, 0xff12121a, 0xff0a0c08, //
    0xff050a03,
  ],
  [
    0xff2558c6, 0xff1d4db1, 0xff1a4bae, 0xff1a4aa9, 0xff1a47a6, 0xff144094, //
    0xff0f3678, 0xff0a2655, 0xff061a36, 0xff04111c, 0xff020809, 0xff000701, //
    0xff010301,
  ],
  [
    0xff0b2a63, 0xff07234f, 0xff07214b, 0xff071e45, 0xff061c41, 0xff051733, //
    0xff031022, 0xff020c12, 0xff010709, 0xff000502, 0xff010301, 0xff010101, //
    0xff000200,
  ],
];

/// The upright streaks: how far across each edge sits, and how strong it
/// is. The strong edges are pale strands and the weak ones the gaps between;
/// an edge below zero is blue, which shows as a darker line on the bright
/// band. Their spacing, width and strength are uneven.
const _threads = <(double, double)>[
  (0.17, 0), (0.2, 0.35), (0.24, -0.4), (0.265, 0.45), (0.277, -0.3), //
  (0.281, 0.55), (0.285, 0.1), (0.289, 0.4), (0.297, -0.35), (0.304, 0.5),
  (0.322, -0.5), (0.334, 0.2), (0.345, 0.55), (0.35, -0.2), (0.36, 0.7),
  (0.371, 0.4), (0.386, 0.6), (0.41, 0.15), (0.455, 0.9), (0.478, 0.2),
  (0.5, 0.7), (0.53, 0.1), (0.552, 0.65), (0.6, 0.05), (0.67, 0.45),
  (0.69, 0.1), (0.715, 0.4), (0.76, 0),
];

const _pale = C(0xffe6f1ff);
const _blue = C(0xff4a86f0);

/// The height of the crest: an S curve, low on the left and high on the
/// right. The left end drops 0.08 below 0.755, the climb from there to the
/// right end is 0.172, and it is steepest at 0.46 across; a larger 10.5
/// packs the climb into less width. With no [rise] the crest is level.
double _crest(double x, double rise) =>
    0.755 + rise * (0.08 - 0.172 / (1 + math.exp(-10.5 * (x - 0.46))));

/// The height [s] of the way from the crest to the top of the picture. A
/// larger [climb] lifts everything between the two.
double _above(double x, double s, double rise, double climb) {
  final crest = _crest(x, rise);
  return crest - math.pow(s, 1 / climb) * (crest + 0.02);
}

/// The field of color. [rise] scales the bend of the crest, and [climb]
/// how far the glow carries up from it.
OMeshRect _bank(double rise, double climb) => surface(
      cols: _xs.length,
      rows: _rows.length,
      us: [for (final x in _xs) (x - _xs.first) / (_xs.last - _xs.first)],
      smoothColors: false,
      at: (row, u) {
        final x = lerpD(_xs.first, _xs.last, u);
        final s = _rows[row];
        return Offset(
          x,
          s < 0 ? _above(x, -s, rise, climb) : lerpD(_crest(x, rise), 1.004, s),
        );
      },
      color: (row, col, _) => Color(_colors[row][col]),
    );

/// Thin strands that stand on the crest. The three rows are the clear tip,
/// the strongest height and the clear foot, which dips under the crest so
/// the strands run out inside the light. Tips get lower to the right, and
/// tips and feet sit at a different height for every edge. A small [climb]
/// makes the strands low and faint along with the glow.
OMeshRect _streaks(double rise, double climb, double amount) {
  final strength = 0.08 * amount * math.min(1, climb * climb);
  return grid(
    _threads.length,
    3,
    straight: true,
    at: (c, r) {
      final (x, _) = _threads[c];
      if (r == 2) {
        return (x, _crest(x, rise) + lerpD(0.03, 0.06, hash(8, c)));
      }
      final tip = lerpD(0.66, 0.08, x) * lerpD(0.7, 1.2, hash(9, c));
      return (x, _above(x, r == 0 ? tip : tip * 0.12, rise, climb));
    },
    color: (c, r) {
      final (_, s) = _threads[c];
      return fade(s < 0 ? _blue : _pale, r == 1 ? s.abs() * strength : 0);
    },
  );
}

final GalleryEntry duskBankEntry = stillLayers(
  'Dusk Bank',
  'One mesh whose rows follow a rising crest, packed close where the light '
      'peaks, blue on one side and red on the other, under a comb of thin '
      'see-through strands that stand on the crest as upright streaks.',
  aspect: 1232 / 928,
  knobs: const [
    Knob('Rise', 1, max: 1.6),
    Knob('Climb', 1, min: 0.7, max: 1.5),
    Knob('Streaks', 1, max: 2),
  ],
  (k) => [_bank(k[0], k[1]), _streaks(k[0], k[1], k[2])],
);
