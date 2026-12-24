import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const redTideGrain = OMeshGrain(
  amount: 0.042,
  scatter: 10,
  shadows: 0.3,
  midtones: 0.75,
  highlights: 0.3,
);

const double _aspect = 992 / 1200;

/// The one scale of light every mesh is colored from, darkest first: black,
/// crimson, orange, pale pink.
const _light = [
  C(0xff020200),
  C(0xff0a0401),
  C(0xff1b0200),
  C(0xff3c0203),
  C(0xff5c0104),
  C(0xff7b010b),
  C(0xff9f0116),
  C(0xffc52625),
  C(0xffe0553c),
  C(0xfff38867),
  C(0xfffbac93),
  C(0xfffdcdc4),
  C(0xfffee6e5),
];

Color _tone(double level) => ramp(_light, level / (_light.length - 1));

final GalleryEntry redTideEntry = stillLayers(
  'Red Tide',
  'Sky and sea are colored row by row from a single scale of light, under '
      'see-through veils for the clouds and very wide thin bands whose scatter '
      'draws out into ripples.',
  (k) {
    final reach = lerpD(0.7, 1.3, k[0]);
    final swell = k[2] * 2;
    return [
      _air(0, _shore, reach, swell),
      _air(_shore, _levels.length - 1, reach, swell),
      for (final folds in _folds) _clouds(folds, 2 * k[1], reach),
      _streaks(reach),
      _ripples(swell),
    ];
  },
  knobs: const [
    Knob('Afterglow', 0.5),
    Knob('Clouds', 0.5, min: 0.25, max: 0.7),
    Knob('Ripples', 0.5, min: 0.25, max: 0.72),
  ],
  aspect: _aspect,
);

/// The columns of the air, and its rows: a height and the level of light at
/// each column.
const _xs = [-0.01, 0.08, 0.2, 0.4, 0.62, 0.82, 1.01];

const _levels = <(double, List<double>)>[
  (-0.01, [0, 0, 0, 0, 0, 0, 0]),
  (0.2, [0.6, 0.6, 0.6, 0.8, 0.9, 0.9, 1.1]),
  (0.34, [1.5, 1.5, 1.6, 1.8, 1.9, 1.9, 2.0]),
  (0.45, [2.6, 2.6, 2.9, 3.2, 3.3, 3.4, 3.4]),
  (0.53, [3.4, 4.0, 4.5, 5.0, 5.2, 5.3, 5.3]),
  (0.59, [4.2, 5.0, 5.7, 6.4, 6.8, 6.8, 6.45]),
  (0.65, [5.3, 6.0, 6.8, 7.9, 8.4, 8.2, 7.6]),
  (0.71, [6.35, 7.05, 8.05, 9.3, 10.1, 9.8, 9.2]),
  (0.76, [7.8, 8.4, 9.3, 10.7, 11.8, 11.3, 10.7]),
  (0.794, [8.95, 9.6, 10.4, 11.4, 12.0, 11.7, 11.0]),
  (0.813, [8.8, 9.2, 9.8, 10.4, 10.7, 10.4, 9.8]),
  (0.835, [7.7, 8.0, 8.5, 9.1, 9.6, 9.1, 8.7]),
  (0.863, [6.45, 6.95, 7.4, 8.05, 8.5, 8.15, 7.8]),
  (0.885, [5.55, 6.1, 6.55, 7.1, 7.6, 7.3, 6.95]),
  (0.91, [4.62, 5.15, 5.65, 6.25, 6.7, 6.45, 6.05]),
  (0.95, [3.0, 3.4, 3.95, 4.65, 5.0, 4.85, 4.3]),
  (1.01, [1.7, 1.95, 2.3, 2.6, 2.8, 2.7, 2.45]),
];

/// The row of [_levels] where the sky mesh ends and the sea mesh starts. With
/// few rows to a mesh, the scatter leaves the sky smooth.
const _shore = 9;

/// Where the horizon lies.
const _horizon = 0.803;

/// Stretches heights above the horizon by [reach].
double _climb(double y, double reach) =>
    y < _horizon ? _horizon - (_horizon - y) * reach : y;

/// The rows of the air from [first] to [last]. Under the ripples their colors
/// make up for what [swell] lays over them, so they come out at their own
/// levels.
OMeshRect _air(int first, int last, double reach, double swell) => grid(
      _xs.length,
      last - first + 1,
      straight: true,
      at: (c, r) {
        final y = _levels[first + r].$1;
        final top = first + r == 0;
        return (
          _xs[c],
          top ? math.min(y, _climb(y, reach)) : _climb(y, reach),
        );
      },
      color: (c, r) {
        final (y, levels) = _levels[first + r];
        return _under(swell, y, _tone(levels[c]));
      },
    );

/// The colors of the shade in the clouds, on the same scale of levels but
/// with next to nothing besides red in them.
const _shades = [
  C(0xff020000),
  C(0xff0a0000),
  C(0xff1b0000),
  C(0xff3c0002),
  C(0xff5c0004),
  C(0xff7b0008),
  C(0xff9a000e),
  C(0xffb20a12),
  C(0xffc81c16),
  C(0xffdc3c28),
];

/// A fold of cloud, in a frame 992 by 1200: curves through the points of its
/// lit rim, through how far in from the rim its shade is full, and through
/// where it is gone, then the level and the weight of the shade at each point
/// of the rim.
typedef _Fold = ({
  List<Offset> rim,
  List<Offset> depth,
  List<Offset> end,
  List<double> levels,
  List<double> weights,
});

/// The folds, by mesh. Folds in the same mesh have as many points.
const _folds = <List<_Fold>>[
  [
    (
      rim: [
        Offset(-20, 806),
        Offset(60, 790),
        Offset(128, 760),
        Offset(180, 744),
        Offset(221, 760),
        Offset(242, 790),
        Offset(268, 802),
        Offset(296, 838),
        Offset(372, 900),
      ],
      depth: [
        Offset(0, 26),
        Offset(-4, 26),
        Offset(-8, 26),
        Offset(-24, 24),
        Offset(-28, 20),
        Offset(-22, 8),
      ],
      end: [
        Offset(-20, 872),
        Offset(56, 862),
        Offset(118, 830),
        Offset(160, 862),
        Offset(200, 852),
        Offset(230, 878),
        Offset(264, 886),
        Offset(302, 912),
        Offset(372, 924),
      ],
      levels: [6.8, 6.6, 6.3, 6.2, 6.5, 7.1, 7.7, 8.5, 9],
      weights: [0.12, 0.3, 0.54, 0.68, 0.58, 0.38, 0.24, 0.16, 0],
    ),
    (
      rim: [
        Offset(762, 846),
        Offset(769, 802),
        Offset(782, 761),
        Offset(804, 737),
        Offset(833, 749),
        Offset(850, 734),
        Offset(875, 722),
        Offset(892, 692),
        Offset(922, 626),
      ],
      depth: [
        Offset(16, 12),
        Offset(12, 12),
        Offset(4, 13),
        Offset(6, 11),
        Offset(13, 13),
        Offset(24, 24),
      ],
      end: [
        Offset(796, 880),
        Offset(816, 872),
        Offset(840, 858),
        Offset(866, 838),
        Offset(896, 810),
        Offset(922, 786),
        Offset(946, 768),
        Offset(972, 746),
        Offset(1010, 706),
      ],
      levels: [9, 8.7, 8.3, 8, 7.8, 7.5, 6.9, 6.1, 5.5],
      weights: [0, 0.13, 0.25, 0.36, 0.36, 0.54, 0.62, 0.5, 0.3],
    ),
  ],
  [
    (
      rim: [
        Offset(20, 555),
        Offset(46, 606),
        Offset(84, 644),
        Offset(92, 690),
        Offset(112, 730),
        Offset(128, 770),
        Offset(134, 812),
        Offset(126, 852),
        Offset(100, 900),
      ],
      depth: [
        Offset(-64, 4),
        Offset(-74, 4),
        Offset(-84, 4),
        Offset(-120, 3),
        Offset(-160, 2),
      ],
      end: [
        Offset(-420, 520),
        Offset(-420, 900),
      ],
      levels: [2.4, 2.8, 3.1, 3.5, 4.1, 4.9, 5.8, 6.8, 7.8],
      weights: [0.28, 0.5, 0.62, 0.62, 0.55, 0.4, 0.22, 0.06, 0],
    ),
    (
      rim: [
        Offset(160, 716),
        Offset(230, 666),
        Offset(292, 672),
        Offset(316, 712),
        Offset(333, 742),
        Offset(358, 742),
        Offset(386, 768),
        Offset(408, 829),
        Offset(474, 898),
      ],
      depth: [
        Offset(-4, 34),
        Offset(-14, 34),
        Offset(-14, 26),
        Offset(-20, 18),
        Offset(-34, 6),
      ],
      end: [
        Offset(160, 776),
        Offset(206, 798),
        Offset(246, 806),
        Offset(272, 836),
        Offset(300, 838),
        Offset(324, 856),
        Offset(352, 866),
        Offset(388, 888),
        Offset(450, 916),
      ],
      levels: [5.9, 5.8, 6, 6.7, 7.2, 7.3, 7.8, 8.7, 9.6],
      weights: [0, 0.5, 0.63, 0.61, 0.61, 0.56, 0.36, 0.17, 0],
    ),
    (
      rim: [
        Offset(690, 900),
        Offset(778, 872),
        Offset(846, 826),
        Offset(886, 804),
        Offset(917, 758),
        Offset(930, 706),
        Offset(939, 660),
        Offset(948, 606),
        Offset(981, 545),
      ],
      depth: [
        Offset(20, 8),
        Offset(30, 14),
        Offset(26, 12),
        Offset(20, 10),
        Offset(26, 12),
      ],
      end: [
        Offset(740, 918),
        Offset(1014, 822),
        Offset(1250, 560),
      ],
      levels: [10, 9.3, 8.4, 7.4, 6.5, 5.5, 4.5, 3.4, 2.8],
      weights: [0, 0.05, 0.13, 0.17, 0.33, 0.56, 0.74, 0.8, 0.78],
    ),
  ],
];

/// Veils of shade, three rows to a fold: see-through at the rim, fullest just
/// inside it, then thinning out.
OMeshRect _clouds(List<_Fold> folds, double strength, double reach) => surface(
      cols: folds.first.rim.length,
      rows: 3 * folds.length,
      space: OMeshColorSpace.linear,
      at: (index, u) {
        final fold = folds[index ~/ 3];
        final p = switch (index % 3) {
          0 => _along(fold.rim, u),
          1 => _along(fold.rim, u) + _along(fold.depth, u),
          _ => _along(fold.end, u),
        };
        return Offset(p.dx / 992, _climb(p.dy / 1200, reach));
      },
      color: (index, col, _) {
        final fold = folds[index ~/ 3];
        return fade(
          ramp(_shades, fold.levels[col] / (_shades.length - 1)),
          index % 3 == 1 ? strength * fold.weights[col] : 0,
        );
      },
    );

/// A smooth curve through [points], from the first at 0 to the last at 1.
Offset _along(List<Offset> points, double u) {
  final last = points.length - 1;
  final s = u * last;
  final i = s.floor().clamp(0, last - 1);
  final f = s - i;
  Offset p(int j) => points[j.clamp(0, last)];
  final (a, b, c, d) = (p(i - 1), p(i), p(i + 1), p(i + 2));
  return (b * 2 +
          (c - a) * f +
          (a * 2 - b * 5 + c * 4 - d) * (f * f) +
          (b * 3 - a - c * 3 + d) * (f * f * f)) *
      0.5;
}

/// The columns of the haze.
const _hazeXs = [-10.0, 130.0, 280.0, 430.0, 620.0, 780.0, 890.0, 1002.0];

/// The rows of the haze, in the same frame as the clouds: a height and a
/// weight at each column, pale above zero, coral below.
const _haze = <(List<double>, List<double>)>[
  (
    [822, 850, 880, 908, 915, 896, 876, 860],
    [0, 0, 0, 0, 0, 0, 0, 0],
  ),
  (
    [846, 872, 899, 922, 926, 907, 890, 876],
    [-0.13, -0.11, -0.09, -0.05, 0, -0.04, -0.05, -0.07],
  ),
  (
    [866, 893, 916, 932, 934, 920, 907, 896],
    [0, 0.03, 0.05, 0.03, 0, 0.02, 0.03, 0.05],
  ),
  (
    [890, 910, 927, 939, 940, 931, 919, 910],
    [-0.08, -0.04, -0.07, -0.02, 0, 0, -0.03, -0.05],
  ),
  (
    [914, 926, 937, 945, 946, 939, 931, 922],
    [0.05, 0.05, 0.03, 0.01, 0, 0.02, 0.04, 0.07],
  ),
  (
    [936, 940, 945, 950, 951, 946, 940, 932],
    [-0.06, -0.04, -0.02, -0.01, 0, 0, -0.02, 0],
  ),
  (
    [946, 949, 952, 956, 957, 953, 948, 942],
    [0.02, 0.07, 0.12, 0.08, 0.05, 0.06, 0.09, 0.13],
  ),
  (
    [957, 958, 959, 961, 962, 959, 956, 953],
    [-0.03, 0, -0.04, 0, 0, 0, 0, -0.03],
  ),
  (
    [966, 966, 967, 968, 969, 968, 967, 966],
    [0.16, 0.12, 0.03, 0.02, 0.02, 0.02, 0.02, 0.03],
  ),
  (
    [978, 978, 978, 978, 978, 978, 978, 978],
    [0, 0, 0, 0, 0, 0, 0, 0],
  ),
];

/// Thin streaks that fan out of the glow to either side and settle into level
/// lines along the horizon.
OMeshRect _streaks(double reach) => surface(
      cols: _hazeXs.length,
      rows: _haze.length,
      at: (row, u) {
        final p = _along(
          [
            for (var c = 0; c < _hazeXs.length; c++)
              Offset(_hazeXs[c], _haze[row].$1[c]),
          ],
          u,
        );
        return Offset(p.dx / 992, _climb(p.dy / 1200, reach));
      },
      color: (row, col, _) {
        final weight = _haze[row].$2[col];
        return fade(
          weight < 0 ? const C(0xffef6f45) : const C(0xffffece6),
          weight.abs(),
        );
      },
    );

/// The two sides of the ripples, by height: the color of the crests and how
/// much of it one sheet lays over the sea at most, then the same for the
/// troughs.
const _swells = <(double, Color, double, Color, double)>[
  (0.812, C(0xffffb498), 0, C(0xffb42820), 0),
  (0.838, C(0xffff9a7c), 0.18, C(0xffa01c1c), 0.08),
  (0.862, C(0xffff6e54), 0.23, C(0xff8c0c12), 0.08),
  (0.887, C(0xfffa2824), 0.29, C(0xff72000a), 0.12),
  (0.915, C(0xfff01414), 0.27, C(0xff500006), 0.12),
  (0.94, C(0xffe41816), 0.19, C(0xff300003), 0.1),
  (0.97, C(0xffd2100e), 0.16, C(0xff140001), 0.09),
  (1.002, C(0xffbe0c0a), 0.14, C(0xff080000), 0.09),
];

/// The crest and the trough at height [y], as opaque as one sheet gets.
(Color, Color) _swellAt(double y, double swell) {
  var i = 1;
  while (i < _swells.length - 1 && y > _swells[i].$1) {
    i++;
  }
  final (y0, crest0, lit0, trough0, dark0) = _swells[i - 1];
  final (y1, crest1, lit1, trough1, dark1) = _swells[i];
  final t = ((y - y0) / (y1 - y0)).clamp(0.0, 1.0);
  return (
    fade(mix(crest0, crest1, t), swell * lerpD(lit0, lit1, t)),
    fade(mix(trough0, trough1, t), swell * lerpD(dark0, dark1, t)),
  );
}

/// How much of a sheet of ripples is crest on average.
const _crestShare = 0.44;

/// The color that comes out as [color] at height [y] under the three sheets of
/// ripples that lie over it. On average they are crest for [_crestShare].
Color _under(double swell, double y, Color color) {
  final (crest, trough) = _swellAt(y, swell);
  final cover = lerpD(trough.a, crest.a, _crestShare);
  if (cover == 0) return color;
  final clear = math.pow(1 - cover, 3);
  double undo(double c, double lit, double dark) {
    final laid = lerpD(dark * trough.a, lit * crest.a, _crestShare) / cover;
    return ((c - laid * (1 - clear)) / clear).clamp(0.0, 1.0);
  }

  return Color.from(
    alpha: 1,
    red: undo(color.r, crest.r, trough.r),
    green: undo(color.g, crest.g, trough.g),
    blue: undo(color.b, crest.b, trough.b),
  );
}

/// The sheets of ripples, three near and three far: the heights they start and
/// end at, how many bands they have, how far they are shifted toward the
/// viewer, in bands, and how wide they are, in pictures.
const _sheets = <(double, double, int, double, double)>[
  (0.872, 1.012, 5, 0, 5),
  (0.872, 1.012, 5, 2 / 3, 7),
  (0.872, 1.012, 5, 4 / 3, 6),
  (0.812, 0.935, 6, 0, 1.35),
  (0.812, 0.935, 6, 2 / 3, 1.8),
  (0.812, 0.935, 6, 4 / 3, 1.55),
];

/// How much of a ripple at height [y] the near sheets draw. The far ones draw
/// the rest.
double _nearness(double y) => smooth((y - 0.88) / 0.045);

/// Level bands over the sea that go from trough to crest and back by turns.
/// The rows run up and down by turns, which lays the sheets over each other.
/// The sheets of a kind are a third of a turn apart, so together they nearly
/// even out.
///
/// What shows is the scatter. Each band is a single patch, wider than the
/// picture, so the scatter is drawn out into level dashes: short and thin in
/// the narrow, low bands of the far sheets, long and thick in the near ones.
/// The handles are longer at the troughs than at the crests, which gives the
/// troughs more room. The rows shift left and right by turns, which draws the
/// ends of the dashes out to points.
OMeshRect _ripples(double swell) {
  final rows = <({double y, double x, double wide, bool lit, Color color})>[];
  for (final (index, sheet) in _sheets.indexed) {
    final (start, end, bands, shift, wide) = sheet;
    double y(double band) =>
        lerpD(start, end, math.pow(band / bands, 1.15).toDouble());
    for (var step = 0; step <= bands; step++) {
      final band = index.isOdd ? step : bands - step;
      final height = band == 0 ? start : y(band + shift);
      final lean = 2 * (y(band + 1.0) - y(band * 1.0));
      final near = _nearness(height);
      final (crest, trough) = _swellAt(height, swell);
      rows.add(
        (
          y: height,
          x: 0.5 + (band.isEven ? lean : -lean),
          wide: wide,
          lit: band.isOdd,
          color: fade(
            band.isOdd ? crest : trough,
            band == 0 ? 0 : (index < 3 ? near : 1 - near),
          ),
        ),
      );
    }
  }

  Offset at(int r, int c) =>
      Offset(rows[r].x + (c - 0.5) * rows[r].wide, rows[r].y);
  OVertex toward(int r, int c, int other) {
    final p = at(r, c);
    final next = at(other.clamp(0, rows.length - 1), c);
    final to = p + (next - p) * (rows[r].lit ? 0.2 : 0.46);
    return OVertex(to.dx, to.dy);
  }

  return OMeshRect(
    width: 2,
    height: rows.length,
    smoothColors: false,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < rows.length; r++)
        for (var c = 0; c < 2; c++)
          BezierOVertex(
            at(r, c).dx,
            at(r, c).dy,
            north: toward(r, c, r - 1),
            south: toward(r, c, r + 1),
            east: OVertex(at(r, c).dx + rows[r].wide / 3, rows[r].y),
            west: OVertex(at(r, c).dx - rows[r].wide / 3, rows[r].y),
          ),
    ],
    colors: [
      for (final row in rows) ...[row.color, row.color],
    ],
  );
}
