import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// A row across the picture.
class _Row {
  const _Row(this.ys, this.colors);

  /// The heights at the left edge, the middle and the right edge.
  final List<double> ys;

  /// One color for each column of the strip.
  final List<Color> colors;
}

/// A mesh as wide as the picture.
class _Strip {
  const _Strip(this.xs, this.rows);

  /// Where the columns stand.
  final List<double> xs;

  final List<_Row> rows;
}

/// A row of the lens: it comes in from the right edge, turns at [tip] and
/// goes back out to the right.
class _Fold {
  const _Fold(this.tip, this.ys, this.colors);

  /// How far left the row turns.
  final double tip;

  /// The heights along the row, evenly spaced, from the upper end to the
  /// lower one. The middle one is the tip.
  final List<double> ys;

  /// One color for each of [_turns].
  final List<Color> colors;
}

/// The height of the middle of the lens.
const _middle = 0.549;

/// How far from [_middle] the arms of the band lie.
const _reach = 0.11;

/// Where the meshes end on the right.
const _right = 1.01;

/// Where the columns of the lens stand along a row: -1 is the upper end, 0
/// the tip, 1 the lower end.
const _turns = [-1.0, -0.88, -0.7, -0.36, 0.0, 0.36, 0.7, 0.88, 1.0];

/// The picture without the cream band, from top to bottom. Each strip starts a
/// little above the end of the one before it, so no gap opens between them.
const _strips = [
  _Strip(
    [-0.03, 1.01],
    [
      _Row(
        [-0.03, -0.03, -0.03],
        [
          C(0xff000000),
          C(0xff000000),
        ],
      ),
      _Row(
        [0.176, 0.148, 0.126],
        [
          C(0xff080101),
          C(0xff060100),
        ],
      ),
      _Row(
        [0.312, 0.263, 0.224],
        [
          C(0xff290102),
          C(0xff280201),
        ],
      ),
      _Row(
        [0.376, 0.328, 0.287],
        [
          C(0xff560204),
          C(0xff540203),
        ],
      ),
      _Row(
        [0.432, 0.38, 0.34],
        [
          C(0xffa20106),
          C(0xff9d0304),
        ],
      ),
    ],
  ),
  _Strip(
    [-0.03, 0.1, 0.4, 0.72, 1.01],
    [
      _Row(
        [0.426, 0.374, 0.334],
        [
          C(0xff980205),
          C(0xff960205),
          C(0xff940204),
          C(0xff940204),
          C(0xff930203),
        ],
      ),
      _Row(
        [0.456, 0.402, 0.359],
        [
          C(0xffcd181b),
          C(0xffc50d12),
          C(0xffc6070f),
          C(0xffce0a11),
          C(0xffc70509),
        ],
      ),
      _Row(
        [0.471, 0.417, 0.373],
        [
          C(0xffde2f2a),
          C(0xffde2326),
          C(0xffe11822),
          C(0xffe41c21),
          C(0xffe31115),
        ],
      ),
      _Row(
        [0.484, 0.429, 0.385],
        [
          C(0xffee4b3e),
          C(0xffed443d),
          C(0xfff03436),
          C(0xfff13c34),
          C(0xffed2420),
        ],
      ),
      _Row(
        [0.502, 0.444, 0.4],
        [
          C(0xfff46e54),
          C(0xfff87460),
          C(0xfff85e52),
          C(0xfff7654d),
          C(0xfff44c32),
        ],
      ),
    ],
  ),
  _Strip(
    [-0.03, 0.1, 0.22, 0.4, 0.72, 0.87, 1.01],
    [
      _Row(
        [0.5, 0.442, 0.398],
        [
          C(0xfff46a54),
          C(0xfff76f5b),
          C(0xfff86556),
          C(0xfff7594f),
          C(0xfff7614b),
          C(0xfff5553e),
          C(0xfff44830),
        ],
      ),
      _Row(
        [0.538, 0.466, 0.432],
        [
          C(0xfffa7e58),
          C(0xfff9a77f),
          C(0xfffab392),
          C(0xfffaa286),
          C(0xfff9a27f),
          C(0xfffa9d71),
          C(0xfff99262),
        ],
      ),
      _Row(
        [0.568, 0.488, 0.447],
        [
          C(0xfffbb38a),
          C(0xfffbc69d),
          C(0xfffbdfbe),
          C(0xfffcdcbe),
          C(0xfffbcbb3),
          C(0xfffac29d),
          C(0xfffaa674),
        ],
      ),
      _Row(
        [0.589, 0.521, 0.462],
        [
          C(0xfffdba84),
          C(0xfffdf9e4),
          C(0xfffdfbe1),
          C(0xfffdfdf6),
          C(0xfffcede5),
          C(0xfffbd8c0),
          C(0xfffba87a),
        ],
      ),
      _Row(
        [0.611, 0.658, 0.663],
        [
          C(0xfffdaf79),
          C(0xfffde4b8),
          C(0xfffdecc8),
          C(0xfffdd6a2),
          C(0xfff8b48c),
          C(0xffe66e46),
          C(0xffc03a19),
        ],
      ),
    ],
  ),
  _Strip(
    [-0.03, 0.1, 0.24, 0.38, 0.54, 0.72, 0.86, 1.01],
    [
      _Row(
        [0.608, 0.655, 0.66],
        [
          C(0xfffdb17b),
          C(0xfffde6bb),
          C(0xfffeefcf),
          C(0xfffbddab),
          C(0xfffbcf9e),
          C(0xfff9b48c),
          C(0xffe56f47),
          C(0xffbd3718),
        ],
      ),
      _Row(
        [0.655, 0.666, 0.667],
        [
          C(0xffdf371c),
          C(0xfff16b3b),
          C(0xfff9a466),
          C(0xfffcbd85),
          C(0xfffcca9c),
          C(0xfffbbf9b),
          C(0xffea7a52),
          C(0xffc03d1c),
        ],
      ),
      _Row(
        [0.672, 0.676, 0.676],
        [
          C(0xffd21e10),
          C(0xffe74724),
          C(0xfff8834e),
          C(0xfffbaa73),
          C(0xfffcc99b),
          C(0xfffcbf9d),
          C(0xffee825c),
          C(0xffc23f1f),
        ],
      ),
      _Row(
        [0.692, 0.689, 0.688],
        [
          C(0xffd32a19),
          C(0xffe6492c),
          C(0xfff57748),
          C(0xfffba372),
          C(0xfffcc49b),
          C(0xfffcbb9d),
          C(0xffef8562),
          C(0xffc34222),
        ],
      ),
      _Row(
        [0.714, 0.705, 0.702],
        [
          C(0xffe9523c),
          C(0xfff16e4c),
          C(0xfff98a61),
          C(0xfffaa97f),
          C(0xfffbbe9c),
          C(0xfff9af94),
          C(0xffe77a57),
          C(0xffbd3d1e),
        ],
      ),
      _Row(
        [0.742, 0.72, 0.712],
        [
          C(0xfffa917b),
          C(0xfffaa388),
          C(0xfffaad90),
          C(0xfffbb596),
          C(0xfffbb99e),
          C(0xfff49c7c),
          C(0xffe26b4b),
          C(0xffb23316),
        ],
      ),
      _Row(
        [0.77, 0.735, 0.722],
        [
          C(0xfffdbaab),
          C(0xfffbc1b5),
          C(0xfffbc2b4),
          C(0xfffcbdaa),
          C(0xfff9b198),
          C(0xffee8767),
          C(0xffd5593a),
          C(0xffa3280f),
        ],
      ),
      _Row(
        [0.797, 0.75, 0.732],
        [
          C(0xfff8b9b0),
          C(0xfffbc5c2),
          C(0xfffcc5c1),
          C(0xfffcb9ad),
          C(0xfff79f86),
          C(0xffe46e4f),
          C(0xffc54427),
          C(0xff921e08),
        ],
      ),
      _Row(
        [0.823, 0.768, 0.743],
        [
          C(0xfffaa195),
          C(0xfffab2ab),
          C(0xfffbb4af),
          C(0xfff8a799),
          C(0xffee7f67),
          C(0xffce4c30),
          C(0xffad2b13),
          C(0xff861305),
        ],
      ),
      _Row(
        [0.848, 0.786, 0.755],
        [
          C(0xffef6d64),
          C(0xfff6877b),
          C(0xfff69286),
          C(0xfff08373),
          C(0xffdc5844),
          C(0xffb32e16),
          C(0xff941906),
          C(0xff760a05),
        ],
      ),
      _Row(
        [0.871, 0.805, 0.768],
        [
          C(0xffc93428),
          C(0xffd74a3c),
          C(0xffe05749),
          C(0xffda5142),
          C(0xffbb301d),
          C(0xff961406),
          C(0xff7c0a04),
          C(0xff640404),
        ],
      ),
      _Row(
        [0.892, 0.826, 0.781],
        [
          C(0xffa21309),
          C(0xffa8190d),
          C(0xffae2113),
          C(0xffa91d10),
          C(0xff930f04),
          C(0xff770403),
          C(0xff630202),
          C(0xff530201),
        ],
      ),
      _Row(
        [0.913, 0.846, 0.795],
        [
          C(0xff770102),
          C(0xff7b0302),
          C(0xff800404),
          C(0xff800504),
          C(0xff730302),
          C(0xff5e0101),
          C(0xff510101),
          C(0xff450102),
        ],
      ),
    ],
  ),
  _Strip(
    [-0.03, 0.38, 0.7, 1.01],
    [
      _Row(
        [0.91, 0.843, 0.792],
        [
          C(0xff7e0403),
          C(0xff860803),
          C(0xff640201),
          C(0xff470102),
        ],
      ),
      _Row(
        [0.95, 0.886, 0.829],
        [
          C(0xff4e0100),
          C(0xff4d0001),
          C(0xff3d0000),
          C(0xff300001),
        ],
      ),
      _Row(
        [1.005, 0.965, 0.9],
        [
          C(0xff310000),
          C(0xff1f0100),
          C(0xff170103),
          C(0xff150203),
        ],
      ),
      _Row(
        [1.02, 1.02, 1.02],
        [
          C(0xff2e0000),
          C(0xff100001),
          C(0xff050000),
          C(0xff050000),
        ],
      ),
    ],
  ),
];

/// The cream band and the dark lens inside it, from the outermost row to the
/// innermost. The two halves of the last row cross a little, so the lens has
/// no slit where it closes.
const _lens = [
  _Fold(
    0.07,
    [0.443, 0.525, 0.592, 0.659, 0.694],
    [
      C(0xfffaa170),
      C(0xfffad9c4),
      C(0xfffbeade),
      C(0xfffbe9cd),
      C(0xfffceaca),
      C(0xfffbd7a0),
      C(0xfffcc397),
      C(0xfff3a17f),
      C(0xffc34223),
    ],
  ),
  _Fold(
    0.1,
    [0.4495, 0.5285, 0.591, 0.6495, 0.684],
    [
      C(0xfff9a976),
      C(0xfffbdbc7),
      C(0xfffdf3ea),
      C(0xfffdf8ea),
      C(0xfffef8e2),
      C(0xfffceac6),
      C(0xfffcc899),
      C(0xfff39a77),
      C(0xffc54425),
    ],
  ),
  _Fold(
    0.145,
    [0.459, 0.5345, 0.5897, 0.6395, 0.672],
    [
      C(0xfffaab7a),
      C(0xfffbe4d5),
      C(0xfffffaf5),
      C(0xfffffeee),
      C(0xfffffeea),
      C(0xfffdf2d3),
      C(0xfffccf9f),
      C(0xfff18f65),
      C(0xffc34121),
    ],
  ),
  _Fold(
    0.19,
    [0.4665, 0.539, 0.588, 0.6345, 0.664],
    [
      C(0xfffaa074),
      C(0xfffbe0ce),
      C(0xfffef8ed),
      C(0xfffefae0),
      C(0xfffdf5ce),
      C(0xfffbe9be),
      C(0xfffcc896),
      C(0xffea7e54),
      C(0xffc03a19),
    ],
  ),
  _Fold(
    0.25,
    [0.476, 0.5432, 0.5845, 0.6255, 0.653],
    [
      C(0xfff9815e),
      C(0xfff9ba93),
      C(0xfff9cb9b),
      C(0xfff9d79c),
      C(0xfffbcf90),
      C(0xfff9c98a),
      C(0xfff7b079),
      C(0xffe0643a),
      C(0xffb22a10),
    ],
  ),
  _Fold(
    0.335,
    [0.4875, 0.549, 0.5805, 0.61, 0.639],
    [
      C(0xffe43c2d),
      C(0xffd83d20),
      C(0xffcf3a16),
      C(0xffe16a30),
      C(0xffef8a4c),
      C(0xffed8548),
      C(0xffe46d3b),
      C(0xffc53715),
      C(0xffa71f09),
    ],
  ),
  _Fold(
    0.43,
    [0.498, 0.544, 0.573, 0.6, 0.623],
    [
      C(0xffb80805),
      C(0xffb10803),
      C(0xffb9140a),
      C(0xffc83713),
      C(0xffd43f19),
      C(0xffd84d23),
      C(0xffcb3a18),
      C(0xffad1c07),
      C(0xff930f05),
    ],
  ),
  _Fold(
    0.58,
    [0.522, 0.5425, 0.559, 0.576, 0.584],
    [
      C(0xff5f0100),
      C(0xff6a0202),
      C(0xff830001),
      C(0xffa50604),
      C(0xffad0c06),
      C(0xffaa0e08),
      C(0xff910605),
      C(0xff730204),
      C(0xff5d0102),
    ],
  ),
  _Fold(
    0.76,
    [0.551, 0.551, 0.55, 0.547, 0.547],
    [
      C(0xff540005),
      C(0xff560103),
      C(0xff620102),
      C(0xff730102),
      C(0xff7a0002),
      C(0xff730101),
      C(0xff620101),
      C(0xff570102),
      C(0xff540104),
    ],
  ),
];

/// The smooth curve that takes the values [ys] at [at], read at [t].
double _through(List<double> at, List<double> ys, double t) {
  var sum = 0.0;
  for (var i = 0; i < at.length; i++) {
    var term = ys[i];
    for (var j = 0; j < at.length; j++) {
      if (j != i) term *= (t - at[j]) / (at[i] - at[j]);
    }
    sum += term;
  }
  return sum;
}

const switchbackGrain = OMeshGrain(
  amount: 0.026,
  scatter: 0.6,
  shadows: 0.7,
  midtones: 1,
  highlights: 0.9,
);

final GalleryEntry switchbackEntry = stillLayers(
  'Switchback',
  'Six meshes: five strips stacked from black through red, cream and pink '
      'back to black, and over them a cream band folded around a dark lens, '
      'all its rows turning at the left.',
  (k) {
    final [turn, open, slant] = k;

    // Moves a point of any of the meshes. The top and the bottom of the
    // picture stay in place, and so does its right side in x.
    Offset bend(double x, double y) {
      // The height from the middle of the lens, in units of [_reach].
      final d = (y - _middle) / _reach;
      // 1 halfway down the picture, 0 at its top and bottom.
      final room = math.max(4 * y * (1 - y), 0);
      // 0 at both sides and largest a third of the way across, where 6.75
      // brings it to 1.
      final inward = 6.75 * x * (1 - x) * (1 - x);
      // Above the lens this moves points up, below it down. It grows quickly
      // up to one [_reach] away and hardly from there on, so the arms of the
      // band keep their thickness.
      final spread = open * x * 1.3 * d / math.sqrt(1 + d * d);
      return Offset(
        x + turn * inward * room / (1 + d * d / 2),
        y + (spread + slant * (0.5 - x)) * room,
      );
    }

    // One strip as a mesh.
    OMeshRect across(_Strip strip) {
      final _Strip(:xs, :rows) = strip;
      return surface(
        cols: xs.length,
        rows: rows.length,
        us: [for (final x in xs) (x - xs.first) / (xs.last - xs.first)],
        smoothColors: false,
        at: (row, u) {
          final x = lerpD(xs.first, xs.last, u);
          return bend(x, _through(const [0, 0.5, 1], rows[row].ys, x));
        },
        color: (row, col, _) => rows[row].colors[col],
      );
    }

    final lens = surface(
      cols: _turns.length,
      rows: _lens.length,
      us: [for (final s in _turns) (s + 1) / 2],
      smoothColors: false,
      at: (row, u) {
        final s = u * 2 - 1;
        final fold = _lens[row];
        return bend(
          lerpD(fold.tip, _right, s * s),
          _through(const [-1, -0.5, 0, 0.5, 1], fold.ys, s),
        );
      },
      // The outermost row is clear and the next one half clear, so the lens
      // melts into the strips.
      color: (row, col, _) => fade(_lens[row].colors[col], row / 2),
    );
    return [..._strips.map(across), lens];
  },
  aspect: 816 / 1456,
  knobs: const [
    Knob('Turn', 0, min: -0.1, max: 0.13),
    Knob('Opening', 0, min: -0.04, max: 0.055),
    Knob('Slant', 0, min: -0.09, max: 0.16),
  ],
);
