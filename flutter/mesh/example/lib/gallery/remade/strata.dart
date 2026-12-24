import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain of the picture: fine, strongest in the midtones.
const strataGrain = OMeshGrain(
  amount: 0.025,
  scatter: 2,
  shadows: 0.5,
  highlights: 0.4,
);

/// Where the color changes between a row and the next one: how far down the
/// gap the upper and the lower handle of each column sit.
typedef _Blend = (double, double);

/// An even change over the whole gap.
const _soft = (0.333, 0.667);

/// Both colors hold and meet at a crisp edge halfway.
const _cut = (0.87, 0.13);

/// The color changes right under the upper row.
const _under = (0.07, 0.18);

/// The color changes right above the lower row.
const _over = (0.82, 0.93);

/// The change is quick at the upper row and dies out slowly.
const _trail = (0.12, 0.45);

/// A chain of cubic curves: a vertex, two handles, a vertex, and so on.
typedef _Curve = List<(double, double)>;

/// A row of a sheet: the way its color turns into that of the next row, where
/// it runs between the guides at each column, and its colors.
typedef _Row = (_Blend, List<double>, List<int>);

/// The number of a line, and the way it runs.
typedef _Guide = (double, _Curve);

/// Moves a point of the picture.
typedef _Move = Offset Function(Offset p);

/// The guides of the sky: the haze, the bright ribbon and, from the seventh
/// on, the veil.
const _skyGuides = <_Curve>[
  [
    (-0.01, 0.018),
    (0.0703, 0.025),
    (0.1318, 0.0405),
    (0.21, 0.06),
    (0.2647, 0.0736),
    (0.3043, 0.0962),
    (0.36, 0.105),
    (0.4291, 0.1159),
    (0.4827, 0.1267),
    (0.545, 0.14),
    (0.58, 0.162),
    (0.638, 0.258),
    (0.735, 0.318),
  ],
  [
    (-0.01, 0.137),
    (0.1224, 0.1393),
    (0.1303, 0.1598),
    (0.205, 0.187),
    (0.2573, 0.206),
    (0.301, 0.2105),
    (0.355, 0.224),
    (0.4079, 0.2372),
    (0.4471, 0.2548),
    (0.5, 0.268),
    (0.5737, 0.2864),
    (0.6286, 0.309),
    (0.7, 0.335),
  ],
  [
    (-0.01, 0.1625),
    (0.1308, 0.1625),
    (0.1316, 0.1651),
    (0.2, 0.2),
    (0.2513, 0.2261),
    (0.2929, 0.224),
    (0.355, 0.2395),
    (0.4016, 0.2583),
    (0.4123, 0.2726),
    (0.475, 0.277),
    (0.5581, 0.2814),
    (0.6044, 0.318),
    (0.661, 0.3582),
  ],
  [
    (-0.01, 0.1725),
    (0.1274, 0.1725),
    (0.1301, 0.171),
    (0.195, 0.2085),
    (0.2463, 0.2381),
    (0.2907, 0.2328),
    (0.355, 0.2465),
    (0.4003, 0.263),
    (0.4099, 0.2783),
    (0.47, 0.2825),
    (0.5635, 0.2858),
    (0.6022, 0.3174),
    (0.6605, 0.3592),
  ],
  [
    (-0.01, 0.1955),
    (0.1237, 0.1908),
    (0.1291, 0.2041),
    (0.185, 0.251),
    (0.2296, 0.2885),
    (0.2672, 0.2532),
    (0.345, 0.2755),
    (0.3827, 0.2973),
    (0.3924, 0.289),
    (0.465, 0.2915),
    (0.5503, 0.2915),
    (0.6006, 0.3146),
    (0.659, 0.3606),
  ],
  [
    (-0.01, 0.245),
    (0.1098, 0.2366),
    (0.1239, 0.2518),
    (0.185, 0.29),
    (0.2402, 0.3245),
    (0.2951, 0.3305),
    (0.36, 0.335),
    (0.4032, 0.338),
    (0.4368, 0.342),
    (0.48, 0.345),
    (0.5385, 0.3491),
    (0.582, 0.3668),
    (0.64, 0.375),
  ],
  [
    (0.5664, 0.3418),
    (0.6094, 0.3288),
    (0.6505, 0.3049),
    (0.6953, 0.3027),
    (0.7275, 0.3047),
    (0.7715, 0.3262),
    (0.8086, 0.3301),
    (0.8281, 0.3105),
    (0.8594, 0.3027),
    (0.8838, 0.3086),
    (0.9131, 0.3164),
    (0.9749, 0.3151),
    (1.0205, 0.3184),
  ],
  [
    (0.61, 0.42),
    (0.6432, 0.42),
    (0.6668, 0.44),
    (0.7, 0.44),
    (0.736, 0.44),
    (0.764, 0.44),
    (0.8, 0.44),
    (0.8367, 0.44),
    (0.8633, 0.42),
    (0.9, 0.42),
    (0.9445, 0.42),
    (0.9755, 0.45),
    (1.02, 0.45),
  ],
  [
    (0.66, 0.56),
    (0.694, 0.56),
    (0.706, 0.61),
    (0.74, 0.61),
    (0.7697, 0.61),
    (0.7903, 0.59),
    (0.82, 0.59),
    (0.854, 0.59),
    (0.866, 0.54),
    (0.9, 0.54),
    (0.9432, 0.54),
    (0.9768, 0.54),
    (1.02, 0.54),
  ]
];

/// The haze with the bright ribbon in it, and the veil on the right.
const _sky = <_Row>[
  (
    _cut,
    [0.0, 0.0, 0.0, 0.0, 0.0],
    [0x0003091c, 0x00010b1c, 0x00020d1e, 0x00020d20, 0x00081a34],
  ),
  (
    _soft,
    [0.08, 0.08, 0.08, 0.08, 0.08],
    [0xff04091a, 0xff020b1c, 0xff020f24, 0xff031226, 0x30081a34],
  ),
  (
    _soft,
    [0.7, 0.75, 0.88, 0.9, 0.6],
    [0xff040713, 0xff080f1c, 0xff161a2c, 0xff0e1c36, 0x00081a34],
  ),
  (
    _cut,
    [1.15, 1.2, 1.3, 1.35, 1.3],
    [0xff3e3d4e, 0xff5a5464, 0xff40445e, 0xff22304c, 0x001c2c4a],
  ),
  (
    _over,
    [2.0, 1.75, 1.95, 2.1, 2.2],
    [0xffa9b2d0, 0xff8ca0d0, 0xff6078b4, 0xff4c66a4, 0x0046608e],
  ),
  (
    _trail,
    [2.92, 2.94, 2.92, 2.9, 2.85],
    [0xffc4bcc8, 0xffd0c4c8, 0xffb8b0c0, 0xffa0a0b8, 0xff8a8498],
  ),
  (
    _soft,
    [3.0, 3.03, 3.0, 3.01, 3.0],
    [0xffc0a4a0, 0xffb4532f, 0xffb0603f, 0xffa87058, 0xffa88078],
  ),
  (
    _over,
    [3.07, 3.11, 3.07, 3.08, 3.15],
    [0xffdfe0ee, 0xffd2d4e4, 0xffccd0e4, 0xffa8b4d6, 0xff8c9cc4],
  ),
  (
    _cut,
    [3.24, 3.27, 3.3, 3.28, 3.35],
    [0xff94a4cc, 0xffb4c0e0, 0xff8094c4, 0xffb4c0de, 0xff8c9cc4],
  ),
  (
    _soft,
    [3.36, 3.36, 3.42, 3.4, 3.5],
    [0xffe4e4f0, 0xffe6e6f0, 0xffdcdeec, 0xffa0b0d4, 0xff5c70a4],
  ),
  (
    _soft,
    [3.64, 3.68, 3.68, 3.7, 3.75],
    [0xffb0bcdc, 0xff8498c8, 0xffb0bcdc, 0xffa4b2d4, 0xff8090b8],
  ),
  (
    _cut,
    [3.76, 3.8, 3.8, 3.82, 3.82],
    [0xff6a6470, 0xffa4a8c0, 0xffe4e2ea, 0xffc8d0e4, 0xff8898c0],
  ),
  (
    _cut,
    [3.83, 3.88, 3.87, 3.89, 3.88],
    [0xffe8e6ee, 0xff2a2024, 0xff3a3440, 0xffa4b2d4, 0xff8090b8],
  ),
  (
    _cut,
    [3.9, 3.94, 3.94, 3.94, 3.94],
    [0xff2a262e, 0xffe6e4ec, 0xffdfe0ee, 0xffc4cae0, 0xff8898c0],
  ),
  (
    _cut,
    [3.96, 4.01, 4.0, 3.99, 4.0],
    [0xffe0e0ea, 0xff14141c, 0xff1c1820, 0xffa4b2d4, 0xff8090b8],
  ),
  (
    _cut,
    [4.02, 4.08, 4.05, 4.03, 4.04],
    [0xff1c1a22, 0xffdfe0ee, 0xffdfe0ee, 0xffc4cae0, 0xff0c1628],
  ),
  (
    _soft,
    [4.1, 4.15, 4.1, 4.07, 4.1],
    [0xff24222c, 0xff14141c, 0xff141826, 0xff0c1628, 0xff0c1628],
  ),
  (
    _soft,
    [4.45, 4.5, 4.5, 4.4, 4.5],
    [0xff302e3a, 0xff1c2546, 0xff121c3c, 0xff0a1830, 0xff08162c],
  ),
  (
    _soft,
    [5.0, 5.0, 5.0, 5.0, 5.0],
    [0x00040817, 0x00040817, 0x00040817, 0x00040817, 0x00040817],
  ),
  (
    _cut,
    [6.0, 6.0, 6.0, 6.0, 6.0],
    [0x0010203c, 0x001c345c, 0x001a3258, 0x003a6ca8, 0x000c1a38],
  ),
  (
    _soft,
    [6.05, 6.07, 6.07, 6.05, 6.07],
    [0xff10203c, 0xff1c345c, 0xff1e3a68, 0xff305c94, 0xff0e1e40],
  ),
  (
    _soft,
    [6.95, 6.95, 6.95, 6.95, 6.95],
    [0xff0c1628, 0xff0a1428, 0xff143058, 0xff1c3a6c, 0xff14264c],
  ),
  (
    _soft,
    [8.0, 8.0, 8.0, 8.0, 8.0],
    [0xff060c18, 0xff060e1c, 0xff14305c, 0xff1c3a74, 0xff1c2e58],
  ),
];

/// The guides of the fold and, from the seventh on, of the layers on the
/// left.
const _foldGuides = <_Curve>[
  [
    (0.375, 0.388),
    (0.4169, 0.3638),
    (0.4566, 0.3535),
    (0.505, 0.3535),
    (0.5631, 0.3535),
    (0.6192, 0.3392),
    (0.665, 0.375),
    (0.7346, 0.4294),
    (0.7475, 0.5105),
    (0.81, 0.573),
  ],
  [
    (0.32, 0.427),
    (0.366, 0.41),
    (0.375, 0.383),
    (0.47, 0.388),
    (0.5311, 0.3923),
    (0.5998, 0.3798),
    (0.635, 0.43),
    (0.6792, 0.4931),
    (0.7205, 0.5375),
    (0.775, 0.592),
  ],
  [
    (0.348, 0.468),
    (0.432, 0.49),
    (0.388, 0.41),
    (0.465, 0.406),
    (0.5241, 0.4091),
    (0.5644, 0.4527),
    (0.6, 0.5),
    (0.6417, 0.5553),
    (0.6858, 0.6116),
    (0.755, 0.614),
  ],
  [
    (0.385, 0.503),
    (0.478, 0.535),
    (0.442, 0.452),
    (0.48, 0.4555),
    (0.5344, 0.4552),
    (0.544, 0.5209),
    (0.575, 0.562),
    (0.6183, 0.6195),
    (0.6866, 0.6397),
    (0.77, 0.606),
  ],
  [
    (0.392, 0.512),
    (0.47, 0.535),
    (0.494, 0.503),
    (0.515, 0.522),
    (0.5448, 0.5392),
    (0.5561, 0.5673),
    (0.58, 0.592),
    (0.629, 0.6428),
    (0.6944, 0.6479),
    (0.775, 0.612),
  ],
  [
    (0.396, 0.52),
    (0.455, 0.545),
    (0.49, 0.522),
    (0.51, 0.535),
    (0.5403, 0.5511),
    (0.5541, 0.5773),
    (0.578, 0.602),
    (0.6288, 0.6546),
    (0.6966, 0.6592),
    (0.78, 0.622),
  ],
  [
    (-0.01, 0.3225),
    (0.0675, 0.3252),
    (0.1309, 0.3113),
    (0.205, 0.334),
    (0.2744, 0.3552),
    (0.3148, 0.4243),
    (0.352, 0.472),
    (0.3754, 0.4995),
    (0.432, 0.513),
    (0.482, 0.5315),
  ],
  [
    (-0.01, 0.372),
    (0.0676, 0.372),
    (0.1194, 0.3445),
    (0.205, 0.355),
    (0.28, 0.3642),
    (0.3145, 0.4271),
    (0.35, 0.476),
    (0.3741, 0.5052),
    (0.433, 0.522),
    (0.482, 0.5322),
  ],
  [
    (-0.01, 0.3955),
    (0.0669, 0.4077),
    (0.1196, 0.3855),
    (0.205, 0.372),
    (0.2763, 0.3607),
    (0.307, 0.4364),
    (0.348, 0.482),
    (0.3774, 0.5127),
    (0.434, 0.532),
    (0.482, 0.5329),
  ],
  [
    (-0.01, 0.405),
    (0.0657, 0.4211),
    (0.1212, 0.4184),
    (0.205, 0.399),
    (0.2703, 0.3839),
    (0.2922, 0.4554),
    (0.345, 0.491),
    (0.3858, 0.5216),
    (0.437, 0.545),
    (0.482, 0.5336),
  ],
  [
    (-0.01, 0.462),
    (0.0674, 0.462),
    (0.1278, 0.4576),
    (0.205, 0.463),
    (0.2698, 0.4675),
    (0.2901, 0.4806),
    (0.345, 0.4985),
    (0.3898, 0.522),
    (0.44, 0.558),
    (0.482, 0.5345),
  ]
];

/// The big fold, and over its start the layers of paint that run into it.
const _fold = <_Row>[
  (
    _cut,
    [1.0, 0.0, 0.0, 0.0],
    [0x003a5c88, 0x003a5c88, 0x003a5c88, 0x003a5c88],
  ),
  (
    _soft,
    [1.03, 0.07, 0.1, 0.15],
    [0xff5c80b0, 0xff7898c8, 0xff46587e, 0xff0e2448],
  ),
  (
    _cut,
    [1.15, 1.06, 0.75, 0.7],
    [0xff7098cc, 0xff90a8d0, 0xff6a6072, 0xff4c4450],
  ),
  (
    _soft,
    [1.25, 1.17, 0.97, 0.9],
    [0xff54688c, 0xff5c5a72, 0xff746672, 0xff584c58],
  ),
  (
    _soft,
    [1.38, 1.36, 1.12, 1.05],
    [0xff7c9cd0, 0xff4c4048, 0xff14101a, 0xff100e18],
  ),
  (
    _cut,
    [1.52, 1.52, 1.6, 1.6],
    [0xff4c6ca4, 0xff3c3c58, 0xff241a1e, 0xff181620],
  ),
  (
    _soft,
    [1.62, 1.68, 1.78, 1.8],
    [0xff7ea6e4, 0xff486cb0, 0xff443848, 0xff34344e],
  ),
  (
    _cut,
    [1.85, 1.88, 1.95, 1.98],
    [0xff4078d0, 0xff3a68bc, 0xff3c74e0, 0xff4a7ce4],
  ),
  (
    _cut,
    [2.1, 2.16, 2.18, 2.3],
    [0xff54424a, 0xff4c404c, 0xff2c2834, 0xff24242e],
  ),
  (
    _cut,
    [2.35, 2.42, 2.4, 2.5],
    [0xff5a3c34, 0xff74402a, 0xff3c2620, 0xff3c3638],
  ),
  (
    _cut,
    [2.8, 2.9, 2.7, 2.82],
    [0xff140c0c, 0xff120c0c, 0xff0a0809, 0xff141420],
  ),
  (
    _soft,
    [3.02, 3.06, 2.84, 3.0],
    [0xff909cc4, 0xffa8b2d4, 0xff6c80b8, 0xff7480a4],
  ),
  (
    _soft,
    [3.5, 3.5, 3.4, 3.4],
    [0xffb0b8d6, 0xffa2aed2, 0xff54689c, 0xff8088ac],
  ),
  (
    _cut,
    [3.95, 3.88, 3.8, 3.8],
    [0xffb4b8d2, 0xffa8a4b8, 0xff8a92b8, 0xff8088ac],
  ),
  (
    _cut,
    [4.06, 4.0, 3.93, 3.95],
    [0xff6a6a80, 0xff08080e, 0xff06080e, 0xff50587a],
  ),
  (
    _cut,
    [4.4, 4.2, 4.15, 4.2],
    [0xff8c94b4, 0xff8c98bc, 0xff7884b0, 0xff6c7494],
  ),
  (
    _soft,
    [4.9, 4.75, 4.6, 4.7],
    [0x008c94b4, 0x008c98bc, 0x007884b0, 0x006c7494],
  ),
  (
    _cut,
    [6.0, 6.0, 6.0, 6.0],
    [0x006278b8, 0x0056689c, 0x004c5a80, 0x00b0a49c],
  ),
  (
    _cut,
    [6.08, 6.03, 6.03, 6.03],
    [0xff6278b8, 0xff56689c, 0xff4c5a80, 0xffb0a49c],
  ),
  (
    _soft,
    [6.22, 6.1, 6.1, 6.12],
    [0xff4c2a20, 0xff48261a, 0xff2a1c1c, 0xff7a5a48],
  ),
  (
    _cut,
    [6.48, 6.36, 6.3, 6.3],
    [0xff5e4a4a, 0xff4c3230, 0xff3c3a4c, 0xffc0b8c0],
  ),
  (
    _over,
    [6.62, 6.5, 6.45, 6.5],
    [0xff2c4c9c, 0xff3c5490, 0xff4c5c88, 0xff8a6a54],
  ),
  (
    _soft,
    [6.78, 6.62, 6.6, 6.7],
    [0xff5c5270, 0xff484458, 0xff2c2a34, 0xffa89ca0],
  ),
  (
    _cut,
    [6.92, 6.78, 6.75, 6.85],
    [0xff8480c4, 0xff706cb0, 0xff4c5478, 0xffd0ccd8],
  ),
  (
    _cut,
    [7.05, 6.93, 6.9, 7.0],
    [0xff86a2e4, 0xff6c86d0, 0xff50628e, 0xff9a9cb8],
  ),
  (
    _cut,
    [7.25, 7.06, 7.05, 7.2],
    [0xff1c3480, 0xff1a2c60, 0xff1a1a24, 0xff6a4228],
  ),
  (
    _soft,
    [7.45, 7.25, 7.25, 7.4],
    [0xff0a080a, 0xff100a0a, 0xff100c0c, 0xff50301c],
  ),
  (
    _cut,
    [7.74, 7.6, 7.5, 7.6],
    [0xff1c1a20, 0xff34466a, 0xff241c1e, 0xffa8a4b4],
  ),
  (
    _cut,
    [7.88, 7.9, 7.8, 7.9],
    [0xff6a3c26, 0xff6c4434, 0xff38241c, 0xffd4cede],
  ),
  (
    _over,
    [8.05, 8.08, 8.1, 8.15],
    [0xff060405, 0xff0a0607, 0xff0c0808, 0xff6c5c58],
  ),
  (
    _cut,
    [8.75, 8.45, 8.4, 8.4],
    [0xff241210, 0xff3a1e14, 0xff3a2a26, 0xff9a6c4c],
  ),
  (
    _soft,
    [9.0, 8.75, 8.65, 8.7],
    [0xff5a6494, 0xff5670b0, 0xff6a80b4, 0xffb8b4c8],
  ),
  (
    _over,
    [9.32, 9.06, 8.95, 9.0],
    [0xff646c98, 0xff5c6898, 0xff6c7294, 0xff7c7ea0],
  ),
  (
    _trail,
    [9.42, 9.16, 9.1, 9.2],
    [0xff48445a, 0xff403844, 0xff4a4248, 0xff4a4048],
  ),
  (
    _cut,
    [9.64, 9.5, 9.5, 9.5],
    [0xff3c4060, 0xff525e90, 0xff5c6684, 0xff7480a4],
  ),
  (
    _cut,
    [9.74, 9.62, 9.7, 9.75],
    [0xffc4c8da, 0xff2c3660, 0xff2c3450, 0xff30344a],
  ),
  (
    _soft,
    [9.82, 9.86, 10.0, 10.0],
    [0x00c4c8da, 0x002c3660, 0x002c3450, 0x0030344a],
  ),
];

/// The guides of the ridge and the hill.
const _ridgeGuides = <_Curve>[
  [
    (0.8477, 0.5703),
    (0.8639, 0.5485),
    (0.8613, 0.5176),
    (0.8965, 0.5049),
    (0.9136, 0.4953),
    (0.9358, 0.506),
    (0.9551, 0.5098),
    (0.9774, 0.5142),
    (0.9987, 0.5228),
    (1.0205, 0.5293),
  ],
  [
    (0.8516, 0.5723),
    (0.8688, 0.5602),
    (0.8652, 0.5469),
    (0.9033, 0.5361),
    (0.9233, 0.5326),
    (0.9416, 0.5516),
    (0.9619, 0.5527),
    (0.9817, 0.5539),
    (1.001, 0.5462),
    (1.0205, 0.543),
  ],
  [
    (0.6836, 0.6367),
    (0.7568, 0.627),
    (0.805, 0.5782),
    (0.8691, 0.5586),
    (0.8956, 0.5505),
    (0.9245, 0.554),
    (0.9521, 0.5547),
    (0.9751, 0.5553),
    (0.9977, 0.5599),
    (1.0205, 0.5625),
  ],
  [
    (0.6738, 0.6523),
    (0.7617, 0.6367),
    (0.8015, 0.5902),
    (0.8691, 0.5693),
    (0.8956, 0.5612),
    (0.925, 0.561),
    (0.9521, 0.5664),
    (0.977, 0.5714),
    (0.9977, 0.5885),
    (1.0205, 0.5996),
  ],
  [
    (0.6738, 0.6885),
    (0.7389, 0.6771),
    (0.8037, 0.6633),
    (0.8691, 0.6543),
    (0.8966, 0.6505),
    (0.9248, 0.6458),
    (0.9521, 0.6504),
    (0.9766, 0.6545),
    (0.9977, 0.6699),
    (1.0205, 0.6797),
  ],
];

/// The ridge on the right and the black hill under it.
const _ridge = <_Row>[
  (
    _cut,
    [0.0, 0.0, 0.0, 0.0],
    [0x002d4065, 0x004a5082, 0x003a4878, 0x004860a8],
  ),
  (
    _soft,
    [0.1, 0.1, 0.1, 0.1],
    [0x002d4065, 0xff5a5c88, 0xff4c5480, 0xff5068b0],
  ),
  (
    _cut,
    [0.5, 0.45, 0.5, 0.4],
    [0x005c4448, 0xff6a5254, 0xff54485c, 0xff44588c],
  ),
  (
    _cut,
    [0.9, 0.9, 0.9, 0.9],
    [0x008c8ca4, 0xffccd0ec, 0xffb8c0e6, 0xffa0aad4],
  ),
  (
    _cut,
    [2.0, 1.3, 1.3, 1.4],
    [0xff020204, 0xff020204, 0xff020204, 0xff020204],
  ),
  (
    _under,
    [3.0, 3.0, 3.0, 3.0],
    [0xff020204, 0xff1c1c22, 0xff302f38, 0xff484c60],
  ),
  (
    _soft,
    [3.1, 3.1, 3.1, 3.1],
    [0xff020204, 0xff020204, 0xff020204, 0xff020204],
  ),
  (
    _soft,
    [4.0, 4.0, 4.0, 4.0],
    [0x00020204, 0x00020204, 0x00020204, 0x00020204],
  ),
];

/// The guides of the crest.
const _crestGuides = <_Curve>[
  [
    (0.3125, 0.6836),
    (0.3711, 0.6634),
    (0.4264, 0.6204),
    (0.4883, 0.623),
    (0.5418, 0.6253),
    (0.5918, 0.6953),
    (0.6309, 0.6973),
    (0.6543, 0.666),
    (0.7539, 0.6289),
    (0.7871, 0.7207),
    (0.8066, 0.7266),
    (0.8467, 0.6628),
    (0.8838, 0.665),
    (0.9334, 0.668),
    (0.9717, 0.7113),
    (1.0156, 0.7344),
  ],
  [
    (0.3633, 0.6895),
    (0.4082, 0.6875),
    (0.4532, 0.6809),
    (0.498, 0.6836),
    (0.5402, 0.6861),
    (0.5713, 0.7227),
    (0.623, 0.7051),
    (0.6738, 0.6895),
    (0.72, 0.7771),
    (0.7773, 0.7832),
    (0.8212, 0.7878),
    (0.8563, 0.7326),
    (0.9004, 0.7344),
    (0.9434, 0.7361),
    (0.9772, 0.7734),
    (1.0156, 0.793),
  ],
  [
    (0.376, 0.6992),
    (0.4199, 0.707),
    (0.4633, 0.7193),
    (0.5078, 0.7227),
    (0.5494, 0.7258),
    (0.5925, 0.7081),
    (0.6328, 0.7188),
    (0.6841, 0.7323),
    (0.7214, 0.7831),
    (0.7734, 0.793),
    (0.8127, 0.8004),
    (0.851, 0.7621),
    (0.8906, 0.7676),
    (0.9362, 0.7738),
    (0.974, 0.8066),
    (1.0156, 0.8262),
  ],
  [
    (0.3906, 0.7207),
    (0.4303, 0.7262),
    (0.4697, 0.7358),
    (0.5098, 0.7373),
    (0.5541, 0.739),
    (0.5859, 0.7598),
    (0.6426, 0.7305),
    (0.6836, 0.7305),
    (0.7336, 0.7877),
    (0.7812, 0.8125),
    (0.8087, 0.8268),
    (0.8369, 0.8411),
    (0.8672, 0.8477),
    (0.8965, 0.8398),
    (0.9258, 0.7861),
    (1.0156, 0.8633),
  ],
];

/// The crest on the lower right: a dark crust over pale agate.
const _crest = <_Row>[
  (
    _cut,
    [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
    [0x00302e40, 0x004c4858, 0x004c5478, 0x006c7290, 0x004c4858, 0x003a3c50],
  ),
  (
    _under,
    [0.05, 0.05, 0.05, 0.05, 0.05, 0.05],
    [0x00302e40, 0xff4c4858, 0xff4c5478, 0xff6c7290, 0xff4c4858, 0xff3a3c50],
  ),
  (
    _soft,
    [0.14, 0.18, 0.3, 0.12, 0.16, 0.14],
    [0x0016141c, 0xff1e1c28, 0xff2c3048, 0xff2e2a36, 0xff15121a, 0xff18151c],
  ),
  (
    _soft,
    [0.42, 0.36, 0.6, 0.3, 0.42, 0.5],
    [0x002a2630, 0xff2c2630, 0xff6874a0, 0xff7a6470, 0xff1c1618, 0xff4c3c3c],
  ),
  (
    _over,
    [0.9, 0.95, 0.95, 0.84, 0.92, 0.92],
    [0x005c5464, 0xff8c80a0, 0xff5468a0, 0xff94707c, 0xff7c5c50, 0xff3c3034],
  ),
  (
    _over,
    [1.05, 1.06, 1.1, 1.1, 1.05, 1.08],
    [0x00ecd8d4, 0xffdcd8ec, 0xffb8c4e8, 0xffdcc8dc, 0xffecd4c0, 0xffe0c4b4],
  ),
  (
    _under,
    [1.45, 1.48, 1.48, 1.46, 1.42, 1.42],
    [0x00dcc8d0, 0xff7488c8, 0xff5870b4, 0xffb4745c, 0xffb87048, 0xffb0522c],
  ),
  (
    _cut,
    [1.62, 1.66, 1.65, 1.62, 1.55, 1.55],
    [0x00ece0e4, 0xffdcd8ee, 0xffccd4f0, 0xfff0ded8, 0xfff6ebe2, 0xfff0dccc],
  ),
  (
    _cut,
    [2.4, 2.4, 2.45, 2.42, 2.4, 2.45],
    [0x00b8c0e0, 0xffccd4f0, 0xffb8c8f4, 0xffa49cb0, 0xff3c2420, 0xffdce4f0],
  ),
  (
    _cut,
    [2.78, 2.78, 2.78, 2.74, 2.76, 2.76],
    [0x0088a0e0, 0xff5c80d8, 0xff4c6cc4, 0xffc8ccdc, 0xffd0d8e8, 0xffa0b4d8],
  ),
  (
    _cut,
    [2.94, 2.94, 2.94, 2.94, 2.94, 2.94],
    [0x004468c0, 0xff3c60bc, 0xff4464b8, 0xff7084b0, 0xff7c88a4, 0xff5c70a0],
  ),
  (
    _soft,
    [3.01, 3.01, 3.01, 3.01, 3.01, 3.01],
    [0x004468c0, 0x003c60bc, 0x004464b8, 0x007084b0, 0x007c88a4, 0x005c70a0],
  ),
];

/// The guides of the pale body.
const _paleGuides = <_Curve>[
  [
    (-0.0098, 0.7246),
    (0.0319, 0.7109),
    (0.0715, 0.6862),
    (0.1152, 0.6836),
    (0.1502, 0.6815),
    (0.1834, 0.7003),
    (0.2168, 0.7109),
    (0.25, 0.6855),
    (0.2891, 0.75),
    (0.3105, 0.7461),
    (0.332, 0.7461),
    (0.3535, 0.6875),
    (0.3887, 0.6758),
    (0.4199, 0.666),
    (0.4512, 0.6914),
    (0.4824, 0.6992),
  ],
  [
    (-0.0098, 0.7812),
    (0.0319, 0.7695),
    (0.0721, 0.7494),
    (0.1152, 0.7461),
    (0.1505, 0.7434),
    (0.1849, 0.7579),
    (0.2197, 0.7637),
    (0.2513, 0.7689),
    (0.283, 0.7849),
    (0.3145, 0.7793),
    (0.3483, 0.7732),
    (0.3733, 0.743),
    (0.4053, 0.7305),
    (0.4317, 0.7201),
    (0.4606, 0.7174),
    (0.4883, 0.7109),
  ],
  [
    (-0.0098, 0.8301),
    (0.0277, 0.8288),
    (0.0658, 0.8333),
    (0.1025, 0.8262),
    (0.1467, 0.8176),
    (0.1863, 0.7918),
    (0.2305, 0.7832),
    (0.2637, 0.7793),
    (0.292, 0.7877),
    (0.3223, 0.7832),
    (0.35, 0.7791),
    (0.3756, 0.7662),
    (0.4023, 0.7578),
    (0.4277, 0.7499),
    (0.4531, 0.7422),
    (0.4785, 0.7344),
  ],
  [
    (-0.0098, 0.8516),
    (0.0244, 0.8503),
    (0.0597, 0.8564),
    (0.0928, 0.8477),
    (0.1398, 0.8352),
    (0.1787, 0.798),
    (0.2266, 0.7891),
    (0.2588, 0.7969),
    (0.29, 0.8069),
    (0.3223, 0.8047),
    (0.3498, 0.8028),
    (0.3746, 0.7871),
    (0.4004, 0.7773),
    (0.4228, 0.7689),
    (0.4447, 0.7591),
    (0.4668, 0.75),
  ],
  [
    (-0.0098, 0.8838),
    (0.0195, 0.8838),
    (0.0492, 0.8882),
    (0.0781, 0.8838),
    (0.1197, 0.8774),
    (0.1588, 0.859),
    (0.2002, 0.8516),
    (0.2365, 0.845),
    (0.2741, 0.848),
    (0.3105, 0.8418),
    (0.3353, 0.8376),
    (0.3588, 0.8277),
    (0.3828, 0.8203),
    (0.4011, 0.8147),
    (0.4193, 0.8086),
    (0.4375, 0.8027),
  ],
  [
    (-0.0098, 0.9043),
    (0.0179, 0.9069),
    (0.0456, 0.9145),
    (0.0732, 0.9121),
    (0.1147, 0.9086),
    (0.1547, 0.8954),
    (0.1953, 0.8867),
    (0.2247, 0.8804),
    (0.2532, 0.869),
    (0.2832, 0.8672),
    (0.3088, 0.8657),
    (0.3338, 0.8773),
    (0.3594, 0.877),
    (0.3774, 0.8767),
    (0.3945, 0.8691),
    (0.4121, 0.8652),
  ],
  [
    (-0.0098, 0.9551),
    (0.0163, 0.957),
    (0.0425, 0.9647),
    (0.0684, 0.9609),
    (0.1022, 0.9561),
    (0.1343, 0.9425),
    (0.166, 0.9297),
    (0.1957, 0.9177),
    (0.2214, 0.8963),
    (0.252, 0.8867),
    (0.2712, 0.8807),
    (0.2923, 0.8826),
    (0.3125, 0.8838),
    (0.3323, 0.8849),
    (0.3516, 0.8903),
    (0.3711, 0.8936),
  ],
  [
    (-0.0098, 0.9766),
    (0.0163, 0.9753),
    (0.0423, 0.974),
    (0.0684, 0.9727),
    (0.0944, 0.9714),
    (0.1205, 0.9709),
    (0.1465, 0.9688),
    (0.1645, 0.9673),
    (0.1822, 0.9638),
    (0.2002, 0.9619),
    (0.2041, 0.9615),
    (0.208, 0.9616),
    (0.2119, 0.9619),
    (0.2266, 0.9632),
    (0.2412, 0.9652),
    (0.2559, 0.9668),
  ],
  [
    (-0.0098, 1.0645),
    (0.0163, 1.0645),
    (0.0424, 1.0669),
    (0.0684, 1.0645),
    (0.0947, 1.062),
    (0.1209, 1.0569),
    (0.1465, 1.0498),
    (0.1683, 1.0438),
    (0.1889, 1.0337),
    (0.21, 1.0254),
    (0.2136, 1.0239),
    (0.2168, 1.0212),
    (0.2207, 1.0205),
    (0.2349, 1.0179),
    (0.2493, 1.0173),
    (0.2637, 1.0156),
  ],
];

/// The pale body on the lower left, the rust and the sheet under it.
const _pale = <_Row>[
  (
    _soft,
    [0.0, -0.05, -0.05, -0.05, -0.03, 0.0],
    [0x00c8c0d4, 0x00c8c0d4, 0x00c8c0d4, 0x00c8c0d4, 0x00c8c0d4, 0x00c8c0d4],
  ),
  (
    _soft,
    [0.12, 0.1, 0.14, 0.16, 0.1, 0.15],
    [0xa09999b3, 0xd0a39ea8, 0xd0c5bac0, 0xa0cfc5cc, 0xffd4bcc8, 0x28b8c0e8],
  ),
  (
    _soft,
    [0.55, 0.55, 0.6, 0.6, 0.5, 0.5],
    [0xff94a0c8, 0xff8c9ccc, 0xffb6b5ca, 0xffcdc9d9, 0xffb0b8e4, 0x2898a8e0],
  ),
  (
    _over,
    [1.95, 1.9, 1.9, 1.85, 1.8, 1.8],
    [0xffbab8ca, 0xffc8bdc5, 0xffdcc6c4, 0xffdad3d9, 0xffe0d4e0, 0x28c8d0f4],
  ),
  (
    _cut,
    [2.3, 2.3, 2.3, 2.2, 2.2, 2.2],
    [0xffbcb9cb, 0xffbdb6c3, 0xfff4e6de, 0xfffdf6f2, 0xffa8bcf0, 0x004c74d8],
  ),
  (
    _soft,
    [3.0, 3.0, 3.1, 3.05, 3.0, 3.0],
    [0xffb8b5c6, 0xffb7b2c2, 0xffe1c8c7, 0xffdcb8b0, 0xffb8c8f0, 0x002c54b8],
  ),
  (
    _soft,
    [4.0, 4.0, 4.0, 4.0, 4.0, 4.0],
    [0xffb7b3c3, 0xffa0acd4, 0xffddc3c1, 0xffe3cfce, 0xff6c90e4, 0x0014307c],
  ),
  (
    _over,
    [4.8, 4.8, 4.7, 4.8, 4.75, 4.75],
    [0xffb7a9b3, 0xffc1aaac, 0xffb6aebd, 0xffc4b8cc, 0xff3c60b8, 0x000c2060],
  ),
  (
    _soft,
    [5.15, 5.1, 5.1, 5.1, 5.1, 5.1],
    [0xffd4a490, 0xffbc7c60, 0xffa05a40, 0x508a4a34, 0x002c3c78, 0x000c2060],
  ),
  (
    _under,
    [6.1, 6.1, 6.0, 6.0, 6.0, 6.0],
    [0xff8c4a30, 0xff8a4a32, 0x501c1210, 0x007a5a51, 0x00858a9f, 0x000d0b0f],
  ),
  (
    _soft,
    [7.0, 7.0, 7.0, 7.0, 7.0, 7.0],
    [0xffdcdce8, 0xffd0d4e4, 0xff7c8cac, 0x002a3040, 0x001a1a1c, 0x00010005],
  ),
  (
    _soft,
    [8.0, 8.0, 8.0, 8.0, 8.0, 8.0],
    [0xffe0e0ea, 0xffb8bcca, 0xc040444e, 0x00232325, 0x00161618, 0x00010005],
  ),
];

/// The strands of the veil, from the crest down to the ridge.
const _strandGuides = <_Guide>[
  (
    0.0,
    [(0.5957, 0.3711), (0.6738, 0.415), (0.6738, 0.5469), (0.7959, 0.5918)],
  ),
  (
    3.0,
    [(0.6982, 0.3438), (0.7422, 0.3906), (0.7471, 0.542), (0.8594, 0.5859)],
  ),
  (
    8.0,
    [(0.8184, 0.3281), (0.8301, 0.4297), (0.8301, 0.5127), (0.9424, 0.5527)],
  ),
  (
    12.0,
    [(0.9375, 0.3105), (0.9229, 0.4102), (0.9375, 0.4932), (1.0352, 0.5273)],
  ),
];

/// The first threads, with a small wave at their left end.
const _waveGuides = <_Guide>[
  (
    0.0,
    [
      (-0.0488, 0.6172),
      (-0.0342, 0.6191),
      (0.0449, 0.6621),
      (0.0703, 0.626),
      (0.0928, 0.5938),
      (0.3516, 0.7246),
      (0.5029, 0.6738),
    ],
  ),
  (
    5.0,
    [
      (-0.0488, 0.6484),
      (-0.0342, 0.6523),
      (0.0469, 0.6816),
      (0.0703, 0.6553),
      (0.0918, 0.6309),
      (0.3516, 0.7695),
      (0.5078, 0.6875),
    ],
  ),
];

/// The other threads over the black and the top of the pale body.
const _upperGuides = <_Guide>[
  (
    5.0,
    [(-0.0586, 0.7139), (0.0586, 0.542), (0.3516, 0.8027), (0.5078, 0.6875)],
  ),
  (
    18.0,
    [(-0.0586, 0.7871), (0.0586, 0.5742), (0.3516, 0.877), (0.5371, 0.7109)],
  ),
];

/// The faint threads over the pale body, on into the dark on the right.
const _lowerGuides = <_Guide>[
  (
    0.0,
    [(-0.0586, 0.7393), (0.1367, 0.6602), (0.3369, 0.8516), (0.5566, 0.7188)],
  ),
  (
    14.0,
    [(-0.0586, 0.7832), (0.1367, 0.6973), (0.3369, 0.9336), (0.5859, 0.7656)],
  ),
  (
    28.0,
    [(-0.0586, 0.8613), (0.1367, 0.8262), (0.3369, 0.9688), (0.5762, 0.8223)],
  ),
];

/// The threads over the rust and the sheet in the corner.
const _cornerGuides = <_Guide>[
  (
    29.0,
    [(-0.0586, 0.9082), (0.0586, 0.9082), (0.1562, 0.9131), (0.2686, 0.8613)],
  ),
  (
    33.0,
    [(-0.0586, 0.9521), (0.0586, 0.9453), (0.1367, 0.9473), (0.2559, 0.8936)],
  ),
  (
    39.0,
    [(-0.0586, 1.0156), (0.0586, 0.9619), (0.1367, 0.9619), (0.2441, 1.0107)],
  ),
];

/// A mesh whose rows lie between [guides]. A place of 1.5 is halfway between
/// the second and the third guide; places change smoothly along a row, handles
/// included, so a row follows the bends of the guides around it. Between two
/// vertices each visible row strays its own way towards the rows next to it,
/// which makes the layers swell and thin along their length.
OMeshRect _sheet(
  List<_Curve> guides,
  List<_Row> rows,
  _Move move, {
  Color? bg,
}) {
  final w = rows.first.$2.length;
  final h = rows.length;

  bool clear(int r) => rows[r].$3.every((color) => color >> 24 == 0);

  // The point [i] of a row: every third one is a vertex.
  Offset at(int r, int i) {
    final places = rows[r].$2;
    final c = math.min(i ~/ 3, w - 2);
    var place = lerpD(places[c], places[c + 1], i / 3 - c);
    final near = (i + 1) ~/ 3;
    if (r > 0 && r < h - 1 && i != 3 * near && !clear(r)) {
      // The two handles of a vertex shift opposite ways.
      final room = [
        places[near] - rows[r - 1].$2[near],
        rows[r + 1].$2[near] - places[near],
        0.3,
      ].reduce(math.min);
      place += (i - 3 * near) * (2 * hash(r + h, near) - 1) * room;
    }
    final guide = place.floor().clamp(0, guides.length - 2);
    final (ax, ay) = guides[guide][i];
    final (bx, by) = guides[guide + 1][i];
    final t = place - guide;
    return move(Offset(lerpD(ax, bx, t), lerpD(ay, by, t)));
  }

  OVertex v(Offset p) => OVertex(p.dx, p.dy);
  OVertex vertex(int r, int c) {
    final p = at(r, 3 * c);
    return BezierOVertex(
      p.dx,
      p.dy,
      north: r > 0
          ? v(Offset.lerp(at(r - 1, 3 * c), p, rows[r - 1].$1.$2)!)
          : null,
      south: r < h - 1
          ? v(Offset.lerp(p, at(r + 1, 3 * c), rows[r].$1.$1)!)
          : null,
      east: c < w - 1 ? v(at(r, 3 * c + 1)) : null,
      west: c > 0 ? v(at(r, 3 * c - 1)) : null,
    );
  }

  return OMeshRect(
    width: w,
    height: h,
    backgroundColor: bg,
    vertices: [
      for (var r = 0; r < h; r++)
        for (var c = 0; c < w; c++) vertex(r, c),
    ],
    colors: [
      for (final row in rows)
        for (final color in row.$3) C(color),
    ],
  );
}

/// A place on a band: the point, the way from it to the clear sides above and
/// below it, and its color. The two handles lead to the place before and to
/// the one after.
typedef _Knot = ({
  Offset? before,
  Offset p,
  Offset? after,
  Offset up,
  Offset down,
  int color,
});

/// A band that runs from knot to knot, one stretch a column. The color sits on
/// the knots and fades to clear above them and, with [soft] on, below them.
OMeshRect _band(List<_Knot> knots, _Move move, {bool soft = true}) {
  final w = knots.length;
  // Where the rows lie: 1 is the upper clear side and -1 the lower one.
  final sides = soft ? const [1, 0, -1] : const [1, 0];

  OVertex? at(_Knot knot, Offset? point, double side) {
    if (point == null) return null;
    final p = move(point + (side > 0 ? knot.up * side : knot.down * -side));
    return OVertex(p.dx, p.dy);
  }

  BezierOVertex vertex(_Knot knot, double side) {
    final p = at(knot, knot.p, side)!;
    return BezierOVertex(
      p.x,
      p.y,
      north: side < 1 ? at(knot, knot.p, side + 0.45) : null,
      south: side > sides.last ? at(knot, knot.p, side - 0.45) : null,
      east: at(knot, knot.after, side),
      west: at(knot, knot.before, side),
    );
  }

  return OMeshRect(
    width: w,
    height: sides.length,
    vertices: [
      for (final side in sides)
        for (final knot in knots) vertex(knot, side.toDouble()),
    ],
    colors: [
      for (final side in sides)
        for (final knot in knots) fade(C(knot.color), side == 0 ? 1 : 0),
    ],
  );
}

/// The point [j] of line [line], which runs between [guides].
Offset _along(List<_Guide> guides, double line, int j) {
  var g = 0;
  while (g < guides.length - 2 && line > guides[g + 1].$1) {
    g++;
  }
  final (k0, a) = guides[g];
  final (k1, b) = guides[g + 1];
  final t = (line - k0) / (k1 - k0);
  return Offset(lerpD(a[j].$1, b[j].$1, t), lerpD(a[j].$2, b[j].$2, t));
}

/// The knots of the lines from [first] up to [last], side by side between
/// [guides]. The lines run there and back by turns, and a line starts where
/// the one before it ends. Each leaves that place at a wider angle than it
/// needs, so that the lines soon run at an even distance.
///
/// [color] and [size], the way to the two clear sides, depend on the line and
/// on where a knot lies along it, from 0 to 1. [ripple] bends the lines up near
/// one end and down near the other.
List<_Knot> _comb(
  List<_Guide> guides,
  int first,
  int last, {
  required int Function(int line, double u) color,
  required (Offset, Offset) Function(int line, double u) size,
  double ripple = 0,
}) {
  final end = guides.first.$2.length - 1;

  Offset point(int i, int j) {
    // Half a line up at the end shared with the line before, half a line down
    // at the end shared with the next one, and past them in between.
    final step = i.isEven ? j : end - j;
    final line = switch (step) {
      0 => i - 0.5,
      1 => i + 0.45,
      _ when step == end => i + 0.5,
      _ when step == end - 1 => i - 0.45,
      _ => i.toDouble(),
    };
    final wave = switch (j % 3) { 1 => -ripple, 2 => ripple, _ => 0.0 };
    return _along(guides, line, j) + Offset(0, wave);
  }

  final knots = <_Knot>[];
  for (var i = first; i <= last; i++) {
    for (var step = i == first ? 0 : 3; step <= end; step += 3) {
      int j(int step) => i.isEven ? step : end - step;
      final turn = step == end && i < last;
      final u = j(step) / end;
      final (up, down) = size(i, u);
      knots.add(
        (
          before: step > 0 ? point(i, j(step - 1)) : null,
          p: point(i, j(step)),
          after: turn
              ? point(i + 1, j(step - 1))
              : step < end
                  ? point(i, j(step + 1))
                  : null,
          up: up,
          down: down,
          color: color(i, u),
        ),
      );
    }
  }
  return knots;
}

/// Moves a point of the picture: [swell] deepens the waves, and [gap] pushes
/// the upper layers and the pale body apart.
Offset _move(Offset p, double swell, double gap) {
  // The middle of the black channel between the two bodies.
  final channel = 0.56 + 0.1 * smooth((p.dx - 0.35) / 0.4);
  final side = 2 * smooth((p.dy - channel + 0.3) / 0.6) - 1;
  // A little over one wave across the picture, leaning to the left.
  final wave = math.sin(tau * (1.15 * p.dx + 0.35 * p.dy - 0.12));
  return p + Offset(0, swell * wave + gap * side);
}

/// How wide a thread is above and below its middle: it thins out to the right.
(Offset, Offset) _taper(int line, double u) {
  final half = u == 1 ? 0.0009 : 0.0013;
  return (Offset(0, -half), Offset(0, half));
}

/// The thin copper line over the veil.
const _copper = <_Knot>[
  (
    before: null,
    p: Offset(0.655, 0.358),
    after: Offset(0.712, 0.368),
    up: Offset(0, -0.0011),
    down: Offset(0, 0.0011),
    color: 0xffa8949c,
  ),
  (
    before: Offset(0.755, 0.387),
    p: Offset(0.805, 0.3925),
    after: Offset(0.86, 0.3985),
    up: Offset(0, -0.0016),
    down: Offset(0, 0.0018),
    color: 0xffdc9880,
  ),
  (
    before: Offset(0.88, 0.462),
    p: Offset(0.94, 0.4635),
    after: Offset(0.975, 0.464),
    up: Offset(0, -0.0011),
    down: Offset(0, 0.002),
    color: 0xffa8a4c0,
  ),
  (
    before: Offset(0.99, 0.452),
    p: Offset(1.03, 0.448),
    after: null,
    up: Offset(0, -0.0011),
    down: Offset(0, 0.0011),
    color: 0x009a9aa8,
  ),
];

/// The colors of the strands of the veil at their upper and lower ends, two
/// strands a pair.
const _strandColors = [
  (0x00406cb0, 0x00406cb0),
  (0x00406cb0, 0xa05a8cd8),
  (0x00406cb0, 0xc04a86d0),
  (0x00507cc0, 0x7060a0e0),
  (0x0088a0d8, 0x906c90d4),
  (0x0c94b0e0, 0xa05078c0),
  (0x2080b4ec, 0xb07090d8),
];

final GalleryEntry strataEntry = stillLayers(
  'Strata',
  'Eight stacked meshes: the rows of five follow the layers of paint, and '
      'three are bands folded into combs of fine lines.',
  (k) {
    Offset move(Offset p) => _move(p, k[0], k[1]);
    final ripple = k[2];
    return [
      _sheet(_skyGuides, _sky, move, bg: const C(0xff010104)),
      _sheet(_foldGuides, _fold, move),
      _band(
        [
          ..._copper,
          ..._comb(
            _strandGuides,
            0,
            11,
            color: (i, u) {
              final (upper, lower) = _strandColors[(i + 1) ~/ 2];
              return u == 0 ? upper : lower;
            },
            size: (i, u) {
              // Some strands are wide and dim, some thin.
              final wide = 0.5 + 1.2 * hash(3, i);
              return u == 0
                  ? const (Offset(0.008, -0.003), Offset(-0.008, 0.003))
                  : (
                      const Offset(0.005, -0.009) * wide,
                      const Offset(-0.006, 0.012) * wide,
                    );
            },
          ),
        ],
        move,
      ),
      _sheet(_ridgeGuides, _ridge, move),
      _sheet(_paleGuides, _pale, move),
      _sheet(_crestGuides, _crest, move),
      _band(
        [
          ..._comb(
            _waveGuides,
            0,
            4,
            color: (i, u) => u == 1 ? 0x40f6f3f0 : 0xd0f6f3f0,
            size: _taper,
            ripple: ripple,
          ),
          ..._comb(
            _upperGuides,
            5,
            18,
            color: (i, u) => u == 0 ? 0xf0f6f3f0 : 0x40f6f3f0,
            size: _taper,
            ripple: ripple,
          ),
        ],
        move,
      ),
      _band(
        [
          ..._comb(
            _lowerGuides,
            0,
            27,
            color: (i, u) => u == 0 ? 0x80f6f3f0 : 0x0af6f3f0,
            size: (i, u) => (
              Offset(0, u == 1 ? -0.0022 : -0.0034),
              Offset.zero,
            ),
            ripple: ripple,
          ),
          ..._comb(
            _cornerGuides,
            29,
            38,
            color: (i, u) => switch (i) {
              < 33 => u == 0 ? 0x98ecc8b4 : 0x00ecc8b4,
              _ => u == 0 ? 0xa0eef0f6 : 0x00eef0f6,
            },
            size: (i, u) => const (Offset(0, -0.004), Offset.zero),
          ),
        ],
        move,
        soft: false,
      ),
    ];
  },
  tessellation: 32,
  knobs: const [
    Knob('Swell', 0, min: -0.03, max: 0.04),
    Knob('Gap', 0, min: -0.03, max: 0.05),
    Knob('Ripple', 0, min: -0.045, max: 0.045),
  ],
);
