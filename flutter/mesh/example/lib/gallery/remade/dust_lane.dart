import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const dustLaneGrain = OMeshGrain(
  amount: 1,
  scatter: 2,
  shadows: 1,
  midtones: 1,
  highlights: 1,
);

final GalleryEntry dustLaneEntry = still(
  'Dust Lane',
  'One soft sheet of light whose rows follow the bands, broken into dust by '
      'full-strength grain.',
  _light,
  knobs: const [
    Knob('Haze', 1, min: 0.8, max: 1.15),
    Knob('Hot band', 1, min: 0.75, max: 1.15),
  ],
);

/// The color of the dust, from the dimmest to the brightest.
const _dust = [
  C(0xfffff5ed),
  C(0xfffff5e6),
  C(0xfffff6e3),
  C(0xfffffdf5),
];

/// The orange beside the hot band, where it is bright and where it is dim.
const _amber = C(0xffff6c04);
const _red = C(0xffff4a10);
const _blue = C(0xff2038ff);

/// The soft light: where each vertex sits and how bright it is, in percent.
///
/// Each row runs from the upper left to the lower right and lies on a crest
/// of light, in the middle of a dark lane or on a slope between them.
const _rows = <List<(double, double, double)>>[
  // The dark right edge.
  [
    (1.04, -.06, 7),
    (1.015, .06, 6),
    (1.005, .17, 7),
    (1.004, .26, 7),
    (1.002, .335, 7),
    (1.01, .4, 7),
    (1.012, .45, 13),
    (1.04, .49, 30),
    (1.13, .54, 46),
    (1.25, .57, 46),
  ],
  // The plume and the flare.
  [
    (.9, -.06, 12),
    (.9, .06, 11),
    (.895, .17, 21),
    (.9, .26, 33),
    (.91, .335, 46),
    (.92, .39, 69),
    (.927, .447, 87),
    (.975, .51, 56),
    (1.07, .56, 46),
    (1.2, .63, 34),
  ],
  // The silver pocket.
  [
    (.81, -.06, 31),
    (.81, .06, 19),
    (.81, .16, 17),
    (.82, .25, 25),
    (.835, .325, 37),
    (.855, .385, 52),
    (.885, .435, 73),
    (.94, .515, 62),
    (1.035, .59, 42),
    (1.17, .69, 28),
  ],
  // The slope from the pocket to the pale band.
  [
    (.73, -.06, 52),
    (.725, .06, 44),
    (.72, .155, 34),
    (.735, .24, 31),
    (.765, .315, 36),
    (.795, .38, 42),
    (.845, .447, 53),
    (.91, .53, 55),
    (1.01, .62, 36),
    (1.15, .75, 22),
  ],
  // The crest of the pale band.
  [
    (.65, -.06, 68),
    (.637, .05, 78),
    (.612, .14, 64),
    (.625, .22, 77),
    (.663, .295, 66),
    (.72, .375, 56),
    (.8, .46, 61),
    (.878, .545, 54),
    (.985, .65, 27),
    (1.12, .8, 22),
  ],
  // The slope on its left.
  [
    (.53, -.06, 38),
    (.52, .05, 43),
    (.51, .14, 39),
    (.525, .225, 29),
    (.565, .31, 24),
    (.64, .41, 20),
    (.735, .52, 13),
    (.825, .62, 7),
    (.94, .74, 11),
    (1.08, .92, 14),
  ],
  // The taupe wedge, then the dark lane.
  [
    (.4, -.1, 3),
    (.39, -.02, 4),
    (.385, .12, 15),
    (.41, .23, 10),
    (.465, .33, 4),
    (.55, .45, 3),
    (.64, .57, 3),
    (.745, .7, 3),
    (.865, .85, 4),
    (1, 1.09, 4),
  ],
  // The dark lane.
  [
    (.27, -.13, 3),
    (.235, -.05, 3),
    (.21, .05, 2),
    (.275, .225, 8),
    (.36, .385, 8),
    (.445, .5, 3),
    (.54, .62, 2),
    (.655, .75, 2),
    (.77, .89, 2),
    (.86, 1.09, 2),
  ],
  // From the clump in the corner.
  [
    (-.07, -.07, 30),
    (.035, .028, 46),
    (.12, .112, 2),
    (.2, .27, 8),
    (.285, .41, 10),
    (.37, .505, 7),
    (.47, .615, 6),
    (.59, .745, 5),
    (.72, .89, 2),
    (.79, 1.09, 2),
  ],
  // The dust above the hot band.
  [
    (-.14, .14, 6),
    (-.045, .235, 2),
    (.05, .21, 2),
    (.155, .37, 14),
    (.235, .46, 16),
    (.32, .55, 18),
    (.425, .645, 18),
    (.555, .765, 11),
    (.697, .895, 4),
    (.745, 1.09, 3),
  ],
  // The dust thickens.
  [
    (-.13, .3, 4),
    (-.01, .36, 7),
    (.075, .42, 18),
    (.145, .485, 26),
    (.22, .53, 30),
    (.312, .588, 33),
    (.415, .67, 35),
    (.54, .785, 30),
    (.67, .905, 15),
    (.71, 1.09, 14),
  ],
  // The rim above the hot band.
  [
    (-.1, .43, 12),
    (0, .49, 15),
    (.08, .532, 36),
    (.146, .562, 57),
    (.226, .598, 84),
    (.324, .648, 86),
    (.415, .713, 70),
    (.53, .81, 56),
    (.638, .912, 46),
    (.676, 1.09, 44),
  ],
  // The crest of the hot band and its arc.
  [
    (-.1, .5, 12),
    (0, .55, 16),
    (.08, .6, 46),
    (.155, .643, 91),
    (.24, .678, 100),
    (.32, .722, 96),
    (.415, .77, 74),
    (.52, .84, 68),
    (.603, .93, 84),
    (.632, 1.09, 86),
  ],
  // The lower flank of the hot band.
  [
    (-.1, .53, 10),
    (-.005, .582, 9),
    (.068, .634, 22),
    (.136, .686, 54),
    (.219, .741, 68),
    (.301, .773, 66),
    (.4, .808, 52),
    (.5, .868, 54),
    (.58, .95, 64),
    (.61, 1.09, 66),
  ],
  // The rim below the hot band.
  [
    (-.1, .56, 8),
    (-.01, .61, 4),
    (.057, .668, 7),
    (.119, .718, 14),
    (.197, .768, 20),
    (.286, .8, 26),
    (.381, .844, 32),
    (.475, .895, 38),
    (.55, .965, 44),
    (.585, 1.09, 46),
  ],
  // The field inside the arc.
  [
    (-.1, .6, 5),
    (-.01, .66, 4),
    (.05, .71, 2),
    (.11, .76, 1),
    (.18, .81, 2),
    (.26, .855, 7),
    (.34, .9, 14),
    (.41, .95, 18),
    (.46, 1.01, 20),
    (.5, 1.09, 22),
  ],
  // The black lane.
  [
    (-.1, .67, 4),
    (-.01, .72, 10),
    (.04, .77, 9),
    (.09, .82, 6),
    (.145, .87, 5),
    (.2, .91, 2),
    (.25, .96, 2),
    (.3, 1.01, 5),
    (.34, 1.05, 9),
    (.38, 1.1, 12),
  ],
  // The haze in the bottom left corner.
  [
    (-.1, .78, 21),
    (-.04, .82, 26),
    (.01, .86, 26),
    (.05, .9, 22),
    (.09, .94, 19),
    (.13, .98, 19),
    (.17, 1.02, 14),
    (.2, 1.06, 11),
    (.23, 1.09, 6),
    (.26, 1.12, 4),
  ],
  // The dark end of the corner.
  [
    (-.15, .9, 18),
    (-.1, .93, 11),
    (-.05, .96, 5),
    (-.01, .99, 1),
    (.02, 1.02, 1),
    (.05, 1.05, 7),
    (.08, 1.08, 13),
    (.1, 1.1, 17),
    (.12, 1.13, 21),
    (.14, 1.16, 19),
  ],
];

/// The row of [_rows] on the crest of the hot band.
const _hot = 12;

/// The color of the dust around the hot band, by row of [_rows]: 1 is orange,
/// 0 is ivory and -1 is blue.
const _tint = {
  8: [.0, .0, .0, .0, .0, -.2, -.2, -.35, .0, .0],
  9: [.0, .0, .0, .0, .05, -.05, -.35, -.3, -.2, .0],
  10: [.0, .0, .0, .03, .1, .14, .16, .03, -.1, .0],
  11: [.0, .05, .16, .32, .37, .39, .42, .14, .0, .0],
  12: [.3, .35, .36, .24, .0, .0, .05, .03, .0, .0],
  13: [.4, .5, .56, .52, .42, .4, .2, .05, .0, .0],
  14: [.5, .6, .65, .62, .6, .5, .35, .1, .0, .0],
  15: [.2, .2, .3, .4, .4, .35, .3, .2, .1, .0],
  16: [.0, .1, .1, .2, .2, -.2, -.2, .1, .0, .0],
};

/// The value of evenly spaced [stops] at [u], on a Catmull-Rom curve.
double _through(List<double> stops, double u) {
  final last = stops.length - 1;
  final i = (u * last).floor().clamp(0, last - 1);
  final t = u * last - i;
  final from = stops[i];
  final to = stops[i + 1];
  final before = i > 0 ? stops[i - 1] : 2 * from - to;
  final after = i + 2 <= last ? stops[i + 2] : 2 * to - from;
  final a = to - before;
  final b = 2 * before - 5 * from + 4 * to - after;
  final c = 3 * (from - to) + after - before;
  return from + t * (a + t * (b + t * c)) / 2;
}

/// The point at [u] on a row of [_rows].
Offset _on(int row, double u) => Offset(
      _through([for (final v in _rows[row]) v.$1], u),
      _through([for (final v in _rows[row]) v.$2], u),
    );

/// A point on a row of [_rows], with the rows beside the hot crest moved
/// away from it or towards it by the 'Hot band' knob.
Offset _place(int row, double u, List<double> k) {
  if (row < _hot - 1 || row > _hot + 2) return _on(row, u);
  return Offset.lerp(_on(_hot, u), _on(row, u), k[1])!;
}

/// The light of [_rows] on black.
OMeshRect _light(List<double> k) => surface(
      cols: _rows.first.length,
      rows: _rows.length,
      space: OMeshColorSpace.linear,
      at: (row, u) => _place(row, u, k),
      color: (row, col, u) {
        // Lifts or sinks the dim levels most and leaves full white in place.
        final level = math.pow(_rows[row][col].$3 / 100, 1 / k[0]).toDouble();
        final dust = ramp(_dust, level);
        final tint = _tint[row]?[col] ?? 0;
        final glow = tint < 0 ? _blue : mix(_red, _amber, level);
        final color = mix(dust, glow, tint.abs());
        return mix(black, color, level);
      },
    );
