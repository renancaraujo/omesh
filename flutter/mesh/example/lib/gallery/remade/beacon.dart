import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const beaconGrain = OMeshGrain(
  amount: 0.03,
  scatter: 1,
  shadows: 0.85,
  midtones: 0.7,
  highlights: 0.1,
);

final GalleryEntry beaconEntry = stillLayers(
  'Beacon',
  'A level sky, a red glow with fine light and dark hairlines over it, and '
      'a hill with a crisp crest and a fringe of trees.',
  (k) {
    final beam = k[0];
    final width = k[1];
    final mist = k[2];
    return [
      _skyAbove(),
      _skyBelow(),
      _wash(beam, width),
      _stripes(beam, width, 0),
      _stripes(beam, width, 1),
      _hill(mist),
      _crest(mist),
      _fringe(mist),
    ];
  },
  knobs: const [
    Knob('Beam', 1, max: 2.5),
    Knob('Beam width', 1, min: 0.3, max: 2.4),
    Knob('Mist', 0.15),
  ],
);

/// Where the two parts of the sky meet.
const _join = 0.620;

/// The sky down to [_join]: a height and the RGB colors along it, at the
/// left, the middle and the right. The left side is warmer than the right, so
/// the bands lean a little.
const _aboveXs = [0.0, 0.5, 1.0];
const _aboveRows = <(double, List<int>)>[
  (0.000, [0x162232, 0x121f2f, 0x111f2d]),
  (0.055, [0x152540, 0x15213d, 0x121f2f]),
  (0.115, [0x1a284b, 0x172644, 0x14243e]),
  (0.220, [0x253165, 0x212e5a, 0x1d2b51]),
  (0.285, [0x353c70, 0x2c3667, 0x283360]),
  (0.315, [0x46406d, 0x3c3c65, 0x353661]),
  (0.370, [0x744861, 0x6b4059, 0x633b52]),
  (0.410, [0xa95049, 0x9f4540, 0x903f3e]),
  (0.445, [0xdd5f35, 0xd25430, 0xc14c2e]),
  (0.475, [0xf4772f, 0xf0672f, 0xe4592d]),
  (0.505, [0xf88a37, 0xf67a38, 0xf46b3c]),
  (0.530, [0xf69042, 0xf78538, 0xf37645]),
  (0.550, [0xf69e2f, 0xf99033, 0xf48041]),
  (0.590, [0xf5ac3f, 0xf7a13c, 0xf48841]),
  (_join, [0xf2af42, 0xf59d3f, 0xf2763d]),
];

/// The sky from [_join] down and the ground under it, with a column more near
/// each side.
const _belowXs = [0.0, 0.105, 0.5, 0.88, 1.0];
const _belowRows = <(double, List<int>)>[
  (_join, [0xf2af42, 0xf3ab41, 0xf59d3f, 0xf37f3d, 0xf2763d]),
  (0.636, [0xf5a23e, 0xf7a13f, 0xf7913d, 0xf26538, 0xf06034]),
  (0.650, [0xf69339, 0xf78d39, 0xf4793b, 0xf1542c, 0xee4e27]),
  (0.670, [0xf5773a, 0xf57138, 0xea5427, 0xe13816, 0xda3515]),
  (0.690, [0xf36332, 0xf25c2e, 0xd13f1d, 0xb1250f, 0xb52611]),
  (0.710, [0xef4b1f, 0xe43b14, 0xa9270e, 0x7d1c0c, 0x871f0f]),
  (0.735, [0xd43412, 0xb9280f, 0x7f1e0b, 0x4d1807, 0x511807]),
  (0.760, [0xa1220d, 0x7f1d0c, 0x4c1708, 0x231405, 0x241405]),
  (0.805, [0x3d1507, 0x271305, 0x141202, 0x051000, 0x040f01]),
  (0.830, [0x171302, 0x0d1102, 0x060f02, 0x010d01, 0x010d01]),
  (0.865, [0x010d01, 0x010d01, 0x010d01, 0x010d01, 0x020c02]),
  (1.000, [0x020901, 0x020901, 0x020901, 0x020901, 0x010901]),
];

Color _rgb(int value) => Color(0xff000000 | value);

/// The upper sky. Its last row reaches a hair under the lower one.
OMeshRect _skyAbove() => _sky(_aboveXs, _aboveRows, 0.001);

OMeshRect _skyBelow() => _sky(_belowXs, _belowRows, 0);

OMeshRect _sky(List<double> xs, List<(double, List<int>)> rows, double lap) =>
    grid(
      xs.length,
      rows.length,
      straight: true,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      at: (c, r) => (xs[c], rows[r].$1 + (r == rows.length - 1 ? lap : 0)),
      color: (c, r) => _rgb(rows[r].$2[c]),
    );

/// The middle of the column of light and half its width.
const _beamX = 0.5035;
const _beamHalf = 0.0595;

/// The rows of the wash: a height, how strongly it tints, with what color, and
/// how soft its right edge is, from 0 to 1.
const _washRows = <(double, double, Color, double)>[
  (0.000, 0.000, C(0xff7030c0), 0.8),
  (0.190, 0.016, C(0xff6028d0), 0.4),
  (0.295, 0.055, C(0xffff0048), 0.0),
  (0.375, 0.118, C(0xffff2838), 0.1),
  (0.425, 0.225, C(0xffff3c10), 0.15),
  (0.475, 0.220, C(0xffff6804), 0.5),
  (0.540, 0.095, C(0xffff8e0c), 1.0),
  (0.660, 0.050, C(0xffffa800), 1.0),
];

/// The red glow of the column. It fades in slowly from the left; on the right
/// it stops short high up and dissolves lower down.
OMeshRect _wash(double beam, double width) {
  const strengths = [0.0, 0.74, 1.0, 0.8, 0.0];

  double across(int c, double soft) => switch (c) {
        0 => -1,
        1 => -0.74,
        2 => 0,
        3 => lerpD(0.96, 0.45, soft),
        _ => lerpD(0.99, 1.25, soft),
      };

  return grid(
    strengths.length,
    _washRows.length,
    straight: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (c, r) {
      final (y, _, _, soft) = _washRows[r];
      return (_beamX + _beamHalf * width * across(c, soft), y);
    },
    color: (c, r) {
      final (_, strength, color, _) = _washRows[r];
      return fade(color, strength * strengths[c] * beam);
    },
  );
}

/// Half of the fine upright lines: [half] 0 is the left half, 1 the right.
///
/// Light lines and dark ones take turns, unevenly spaced. Each has its own
/// strength at the top, the middle and the foot, and its middle sits at its
/// own height, so lines come and go on the way up. A few light lines are much
/// brighter than the rest. A stronger beam adds less to the lines than to the
/// glow, and a narrow or wide one thins them out.
OMeshRect _stripes(double beam, double width, int half) {
  const cols = 38;
  const last = 2 * (cols - 1);
  const ys = [0.0, 0.43, 0.63];
  const light = [C(0x0248a0ff), C(0x0ddca488), C(0x09ffd080)];
  const dark = [C(0x07000618), C(0x0a500800), C(0x07a04400)];
  const uneven = [0.7, 0.35, 0.4];
  final strength = math.sqrt(beam) * math.min(width, 1 / width);

  // The place of a line across the column, whose middle is 0.
  double across(int i) {
    final fixed = i % (cols - 1) == 0;
    final nudge = fixed ? 0.0 : (hash(5, i) - 0.5) * 0.5;
    return lerpD(-0.88, 0.97, (i + nudge) / last);
  }

  return grid(
    cols,
    ys.length,
    straight: true,
    space: OMeshColorSpace.linear,
    at: (c, r) {
      final i = c + half * (cols - 1);
      final shift = r == 1 ? (hash(7, i) - 0.5) * 0.12 : 0.0;
      return (_beamX + _beamHalf * width * across(i), ys[r] + shift);
    },
    color: (c, r) {
      final i = c + half * (cols - 1);
      final edges = smooth(i / 13) * smooth((last - i) / 6);
      final draw = 0.6 * hash(11, i) + 1.4 * hash(23 + r, i);
      final own =
          i.isOdd ? 0.2 + 0.6 * draw * draw : 1 + uneven[r] * (draw - 1);
      final color = i.isOdd ? light[r] : dark[r];
      return fade(color, edges * own * strength);
    },
  );
}

/// The crest of the hill, left to right: long slopes and the flat top.
const _crestLine = <(double, double)>[
  (0.0850, 0.7180),
  (0.1050, 0.7080),
  (0.1300, 0.6985),
  (0.1700, 0.6870),
  (0.1948, 0.6823),
  (0.1968, 0.6814),
  (0.2437, 0.6743),
  (0.2476, 0.6729),
  (0.2593, 0.6728),
  (0.2612, 0.6718),
  (0.2671, 0.6718),
  (0.2690, 0.6707),
  (0.2788, 0.6696),
  (0.2808, 0.6684),
  (0.2964, 0.6661),
  (0.3081, 0.6640),
  (0.3120, 0.6642),
  (0.3159, 0.6627),
  (0.3198, 0.6632),
  (0.3237, 0.6612),
  (0.3433, 0.6582),
  (0.3452, 0.6569),
  (0.3804, 0.6522),
  (0.3979, 0.6494),
  (0.4058, 0.6469),
  (0.4194, 0.6438),
  (0.4348, 0.6432),
  (0.4946, 0.6334),
  (0.5200, 0.6332),
  (0.5669, 0.6296),
  (0.5757, 0.6310),
  (0.5903, 0.6358),
  (0.6050, 0.6378),
  (0.6372, 0.6393),
  (0.6530, 0.6428),
  (0.6848, 0.6514),
  (0.7200, 0.6580),
  (0.8300, 0.6721),
  (0.8700, 0.6765),
  (0.9100, 0.6833),
];

/// The scrub and the trees along the crest, left to right: a place and the
/// height it reaches.
const _growth = <(double, double)>[
  (0.4180, 0.6442),
  (0.4292, 0.6423),
  (0.4307, 0.6432),
  (0.4380, 0.6420),
  (0.4438, 0.6412),
  (0.4502, 0.6395),
  (0.4517, 0.6404),
  (0.4634, 0.6376),
  (0.4712, 0.6377),
  (0.4751, 0.6356),
  (0.4771, 0.6368),
  (0.4810, 0.6357),
  (0.4946, 0.6329),
  (0.5083, 0.6315),
  (0.5171, 0.6328),
  (0.5200, 0.6324),
  (0.5220, 0.6332),
  (0.5278, 0.6327),
  (0.5415, 0.6309),
  (0.5435, 0.6275),
  (0.5446, 0.6304),
  (0.5493, 0.6295),
  (0.5532, 0.6307),
  (0.5551, 0.6273),
  (0.5564, 0.6301),
  (0.5669, 0.6289),
  (0.5757, 0.6306),
  (0.5903, 0.6354),
  (0.6030, 0.6375),
  (0.6040, 0.6362),
  (0.6060, 0.6378),
  (0.6206, 0.6384),
  (0.6217, 0.6356),
  (0.6235, 0.6387),
  (0.6372, 0.6389),
  (0.6499, 0.6407),
  (0.6530, 0.6428),
  (0.6558, 0.6409),
  (0.6587, 0.6444),
  (0.6840, 0.6513),
];

/// The height of the crest at [x].
double _crestAt(double x) {
  var i = 0;
  while (i < _crestLine.length - 2 && x > _crestLine[i + 1].$1) {
    i++;
  }
  final (left, from) = _crestLine[i];
  final (right, to) = _crestLine[i + 1];
  return lerpD(from, to, (x - left) / (right - left));
}

/// Where the columns of the hill stand, and how high the body of the hill
/// starts in each.
const _hillXs = [0.085, 0.17, 0.38, 0.5, 0.6, 0.72, 0.83, 0.91];
const _hillTops = [
  0.7290,
  0.6979,
  0.6638,
  0.6439,
  0.6481,
  0.6692,
  0.6824,
  0.6943,
];
const _hillFoot = 0.86;

/// The colors right under the outline, one per hill column.
const _outline = [
  0xd33012,
  0xd83010,
  0x931e0d,
  0x6d170b,
  0x781909,
  0x9c1f0d,
  0xc02810,
  0xba2810,
];

/// How far down the hill each row of its body is, from its top to its foot.
const _hillDown = [0.0, 0.1, 0.22, 0.34, 0.46, 0.58, 0.74, 1.0];

/// The RGB colors of the body, one list per column, from its top to
/// its foot.
const _hillColors = [
  [
    0xca2d0f,
    0xb3260f,
    0x8c1e0e,
    0x671907,
    0x4a1708,
    0x2c1407,
    0x121304,
    0x010d01,
  ],
  [
    0xcf2e12,
    0xbc290f,
    0xa2220d,
    0x781b0a,
    0x511808,
    0x301406,
    0x121202,
    0x010d01,
  ],
  [
    0x931e0c,
    0x9c1f0b,
    0x901d0b,
    0x70180b,
    0x4b1609,
    0x241506,
    0x0a0f02,
    0x010d01,
  ],
  [
    0x721708,
    0x87190b,
    0x8c1c0d,
    0x70180a,
    0x491707,
    0x221305,
    0x080e01,
    0x010d01,
  ],
  [
    0x7b180a,
    0x8b1a0d,
    0x831a0d,
    0x611907,
    0x401408,
    0x1d1203,
    0x070d00,
    0x010d01,
  ],
  [
    0x98200d,
    0x8d1c0c,
    0x6b190a,
    0x491607,
    0x261506,
    0x101103,
    0x040f01,
    0x010d01,
  ],
  [
    0xb22610,
    0x8a1c0c,
    0x601809,
    0x3d1405,
    0x1f1303,
    0x0d1103,
    0x030f03,
    0x010d01,
  ],
  [
    0xab2511,
    0x7f1d0e,
    0x57170a,
    0x341409,
    0x191304,
    0x0a1004,
    0x030f02,
    0x010d01,
  ],
];

/// The value at [x] of a line through [value], given for each hill column.
T _along<T>(
  T Function(int c) value,
  double x,
  T Function(T a, T b, double t) lerp,
) {
  var i = 0;
  while (i < _hillXs.length - 2 && x > _hillXs[i + 1]) {
    i++;
  }
  final t = (x - _hillXs[i]) / (_hillXs[i + 1] - _hillXs[i]);
  return lerp(value(i), value(i + 1), t);
}

/// How high the body of the hill is in column [c], at its row [r].
double _hillHeight(int c, int r) =>
    lerpD(_hillTops[c], _hillFoot, _hillDown[r]);

/// The color of the mist.
const _haze = C(0xffe8401a);

/// The color of the hill in column [c]: under its outline or, given a [row] of
/// the body, along that row. The mist climbs the hill from both ends, reddens
/// its upper part and lets the sky show through the outline and the body alike.
Color _hillColor(int? row, int c, double mist) {
  final x = _hillXs[c];
  final own = _rgb(row == null ? _outline[c] : _hillColors[c][row]);
  final clear = smooth((x - _hillXs.first) / lerpD(0.07, 0.36, mist)) *
      smooth((_hillXs.last - x) / lerpD(0.06, 0.31, mist)) *
      (1 - 0.12 * mist * mist);
  final red = 0.5 * mist * (1 - clear) * smooth(1 - _hillDown[row ?? 0] / 0.4);
  return fade(mix(own, _haze, red), clear);
}

/// Blends two colors the way a mesh does: the clearer one weighs less.
Color _blend(Color a, Color b, double t) {
  final alpha = lerpD(a.a, b.a, t);
  if (alpha == 0) return fade(a, 0);
  return mix(a, b, b.a * t / alpha).withValues(alpha: alpha);
}

/// The hill below its crest.
OMeshRect _hill(double mist) => grid(
      _hillXs.length,
      _hillDown.length,
      straight: true,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      at: (c, r) => (_hillXs[c], _hillHeight(c, r)),
      color: (c, r) => _hillColor(r, c, mist),
    );

/// The crest: a see-through row that softens the outline, by a hair along
/// the top and more toward the ends, the outline itself, and a row that
/// lands on the body of the hill in the same color.
OMeshRect _crest(double mist) {
  double height(int c, int r) {
    final (x, y) = _crestLine[c];
    final soft = 0.0008 +
        0.009 * smooth((0.165 - x) / 0.08) +
        0.007 * smooth((x - 0.82) / 0.09);
    return switch (r) {
      0 => y - soft,
      1 => y + soft,
      _ => _along((c) => _hillTops[c], x, lerpD) + 0.00004,
    };
  }

  return grid(
    _crestLine.length,
    3,
    straight: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (c, r) => (_crestLine[c].$1, height(c, r)),
    color: (c, r) {
      final row = r < 2 ? null : 0;
      final color =
          _along((i) => _hillColor(row, i, mist), _crestLine[c].$1, _blend);
      return fade(color, r == 0 ? 0 : 1);
    },
  );
}

/// The growth on the crest: it stands on the hill in the color of the outline
/// and thins out toward its tips and in the mist.
OMeshRect _fringe(double mist) => grid(
      _growth.length,
      2,
      straight: true,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      at: (c, r) {
        final (x, top) = _growth[c];
        return (x, r == 0 ? top - 0.0002 : _crestAt(x) + 0.0010);
      },
      color: (c, r) {
        final (x, _) = _growth[c];
        final color = _along((i) => _hillColor(null, i, mist), x, _blend);
        return fade(color, r == 0 ? 0.45 : 1);
      },
    );
