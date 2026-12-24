import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const frostLineGrain = OMeshGrain(
  amount: 0,
  scatter: 3,
);

final GalleryEntry frostLineEntry = stillLayers(
  'Frost Line',
  'Wavy rows of sky and dune, a hairline of light on the crest, and '
      'stretched lit and clear rows that scatter breaks into glitter.',
  (k) {
    // Every point goes through the same swell, so the layers stay together.
    // Turned up, it lifts the left of the picture and sinks the right of the
    // middle; turned down, the reverse. It dies out at the top and the bottom.
    Offset swell(double x, double y) {
      final wave = -math.cos(tau * (x - 0.15) / 1.1);
      final reach = math.sin(math.pi * y.clamp(0.0, 1.0));
      return Offset(x, y + 0.16 * (k[1] - 0.5) * wave * reach);
    }

    return [
      _sheet(_skyRows, swell, bg: black),
      _sheet(_duneRows, swell),
      _crestLight(swell),
      if (k[0] > 0) _dust(k[0], swell),
    ];
  },
  knobs: const [Knob('Glitter', 0.5), Knob('Swell', 0.5, min: 0.35)],
  aspect: 1344 / 896,
);

typedef _Swell = Offset Function(double x, double y);

/// One row of a sheet: its height and its color at eleven even steps across
/// the picture.
typedef _Row = (List<double> ys, List<int> colors);

/// From the black at the top, through the blue glow and the pale band, down
/// to the dark under the band. The left half ends behind the dune.
const List<_Row> _skyRows = [
  (
    [.1, .06, .03, .03, .05, .09, .14, .19, .22, .21, .18],
    [
      0x000000, 0x000000, 0x000000, 0x000000, 0x000000, 0x000000, //
      0x000000, 0x000000, 0x000000, 0x000000, 0x000000,
    ],
  ),
  (
    [.215, .185, .165, .165, .185, .225, .275, .325, .35, .335, .29],
    [
      0x0a0b1a, 0x0e0f24, 0x11112a, 0x0e0f27, 0x111129, 0x0b0d1a, //
      0x090a14, 0x040510, 0x06070f, 0x04050f, 0x040307,
    ],
  ),
  (
    [.32, .29, .27, .27, .29, .33, .375, .415, .43, .4, .345],
    [
      0x25286b, 0x2e3582, 0x363d8c, 0x343c8d, 0x2e3680, 0x242767, //
      0x181a42, 0x101334, 0x101332, 0x0f102b, 0x080915,
    ],
  ),
  (
    [.4, .375, .355, .36, .385, .42, .448, .47, .473, .443, .385],
    [
      0x4a50b2, 0x4d5ac5, 0x4a59c1, 0x4a54c2, 0x434bb6, 0x383d99, //
      0x2c3178, 0x2b326d, 0x384177, 0x2b306a, 0x121230,
    ],
  ),
  (
    [.44, .42, .41, .41, .42, .452, .478, .492, .492, .465, .415],
    [
      0x626acb, 0x7786ec, 0x7d8fec, 0x7580e5, 0x6064d2, 0x5d62c0, //
      0x5c69b3, 0x687ab8, 0x7694cf, 0x5a6db6, 0x292b6a,
    ],
  ),
  (
    [.46, .44, .43, .43, .442, .47, .495, .5055, .5055, .483, .44],
    [
      0x7179da, 0x879cf8, 0x90abfe, 0x949cf6, 0x9491ef, 0x8d95e5, //
      0xabbdf6, 0xb2c8fb, 0xb5dcf6, 0x85b0f3, 0x4f55b0,
    ],
  ),
  (
    [.472, .455, .445, .447, .46, .488, .507, .5125, .5125, .497, .46],
    [
      0x777ee0, 0x96a9fe, 0xa0bcfd, 0xa4bdfa, 0xb3b9fc, 0xcbdcfc, //
      0xddfafb, 0xe5fefe, 0xccf9fa, 0x9cccfd, 0x677ae4,
    ],
  ),
  (
    [.495, .48, .475, .495, .52, .555, .562, .562, .56, .555, .53],
    [
      0x8b92ec, 0xa6b5fd, 0xbaccfd, 0xb5cffd, 0xc2d0ff, 0xdfdffc, //
      0xebeafc, 0xdbe7fd, 0xbed1fb, 0x9eaffc, 0x7f91f5,
    ],
  ),
  (
    [.505, .49, .49, .512, .55, .588, .6, .602, .6, .595, .585],
    [
      0x8b92ec, 0xb8c5fe, 0xcfd5fd, 0xe0dcfe, 0xadbbfd, 0xbccafc, //
      0xd0ccfd, 0xd5bffa, 0xafaeef, 0x8699e6, 0x7b8be3,
    ],
  ),
  (
    [.515, .5, .505, .53, .572, .62, .638, .645, .645, .645, .65],
    [
      0x8b92ec, 0xb8c5fe, 0xcfd5fd, 0xe0dcfe, 0xb5c0fb, 0xb2b7f7, //
      0xa8b2f3, 0x9095ce, 0x545d9b, 0x394786, 0x2f3b82,
    ],
  ),
  (
    [.58, .54, .54, .56, .6, .65, .68, .696, .714, .739, .779],
    [
      0x8b92ec, 0xb8c5fe, 0xcfd5fd, 0xe0dcfe, 0xb5c0fb, 0xb2b7f7, //
      0xb4ace8, 0x7b7bc6, 0x3b4188, 0x1a1b50, 0x0f132f,
    ],
  ),
];

/// From the crest, through the dark face, to the lilac light at the foot.
/// On the right the crest runs out and the rows go on along the edge of the
/// lilac, where the first one has the place and the color of the last row of
/// the sky.
const List<_Row> _duneRows = [
  (
    [.5, .491, .4945, .5215, .5625, .61, .656, .692, .71, .735, .775],
    [
      0x8b92ec, 0xb0bffb, 0xc4ccfe, 0x9fb0f6, 0x7088e0, 0xa0a8ee, //
      0xb2aae6, 0x7675c1, 0x3b4188, 0x1a1b50, 0x0f132f,
    ],
  ),
  (
    [.55, .526, .525, .545, .582, .64, .686, .722, .757, .8, .85],
    [
      0x605f9d, 0x5e66b7, 0x5964ca, 0x3b4092, 0x292c5d, 0x5656a5, //
      0xc0b8f2, 0xadb3f5, 0x737bd5, 0x34397d, 0x1e1d4d,
    ],
  ),
  (
    [.61, .57, .56, .58, .61, .665, .708, .742, .785, .845, .9],
    [
      0x1a1f3f, 0x282b5d, 0x34347e, 0x28295e, 0x1f1f38, 0x6862ab, //
      0xc4c0f3, 0xbbc8f9, 0x95a2fc, 0x4e58b5, 0x282b6f,
    ],
  ),
  (
    [.66, .64, .63, .63, .645, .685, .725, .765, .815, .88, .95],
    [
      0x15172e, 0x1c1b39, 0x1e2042, 0x23264c, 0x303462, 0xa28bc9, //
      0xc2c8f5, 0xbdcdf9, 0x9aabfd, 0x5361c5, 0x262d74,
    ],
  ),
  (
    [.72, .7, .685, .68, .685, .71, .75, .79, .845, .92, .985],
    [
      0x0e101f, 0x16192b, 0x1c1d38, 0x323668, 0x5258a6, 0x888cdc, //
      0xb7c5f2, 0xb5c8fc, 0x97a7fe, 0x5661c2, 0x272866,
    ],
  ),
  (
    [.78, .76, .745, .75, .755, .775, .79, .83, .875, .955, 1.005],
    [
      0x0b0c16, 0x121326, 0x25284f, 0x4b4a84, 0x6c6ab2, 0x9699de, //
      0xb2bcfb, 0xb0bcfd, 0x94a4fc, 0x545bad, 0x23275c,
    ],
  ),
  (
    [.88, .85, .835, .835, .845, .85, .865, .9, .93, .985, 1.015],
    [
      0x030305, 0x07090c, 0x101222, 0x212447, 0x444584, 0x7977c8, //
      0x9da2ea, 0x9ca7f3, 0x818ee3, 0x4d4f99, 0x23275c,
    ],
  ),
  (
    [1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02],
    [
      0x000000, 0x020203, 0x05070a, 0x111227, 0x24285c, 0x434692, //
      0x575caa, 0x5f69b5, 0x5c62af, 0x474990, 0x23275c,
    ],
  ),
];

/// A smooth curve through [ys], spread evenly from 0 to 1.
double _along(List<double> ys, double x) {
  final last = ys.length - 1;
  final s = x * last;
  final i = s.floor().clamp(0, last - 1);
  final t = s - i;
  double slope(int j) =>
      (ys[(j + 1).clamp(0, last)] - ys[(j - 1).clamp(0, last)]) /
      (j == 0 || j == last ? 1 : 2);
  final a = ys[i];
  final b = ys[i + 1];
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * a +
      (t3 - 2 * t2 + t) * slope(i) +
      (3 * t2 - 2 * t3) * b +
      (t3 - t2) * slope(i + 1);
}

/// The height of the crest.
double _crest(double x) => _along(_duneRows.first.$1, x);

/// An opaque mesh of [rows].
OMeshRect _sheet(List<_Row> rows, _Swell swell, {Color? bg}) => surface(
      cols: 11,
      rows: rows.length,
      bg: bg,
      at: (row, u) => swell(lerpD(-0.004, 1.004, u), _along(rows[row].$1, u)),
      color: (row, col, _) => C(0xff000000 | rows[row].$2[col]),
    );

/// The light on the crest: a white core with a faint warm veil above it and
/// a blue one below, wide and dim on the left, hair-thin from the middle on.
/// Its tail is a peach thread.
OMeshRect _crestLight(_Swell swell) {
  // Down the crest in even steps: how strong, half the core, the veil.
  const strength = [0.0, 0.35, 0.85, 1.0, 1.0, 0.95, 0.7, 0.25, 0.0];
  const core = [.0060, .0050, .0036, .0040, .0043, .0033, .0022, .0015, .0012];
  const veil = [.020, .018, .012, .013, .014, .012, .008, .005, .003];
  return surface(
    cols: strength.length,
    rows: 5,
    us: [
      for (var c = 0; c < strength.length; c++)
        _crestEnd * c / (strength.length - 1),
    ],
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final half = _along(core, u / _crestEnd);
      final reach = _along(veil, u / _crestEnd);
      final off = [-0.4 * reach - half, -half, 0.0, half, half + reach][row];
      return swell(u, _crest(u) + off);
    },
    color: (row, col, _) {
      final a = strength[col];
      return switch (row) {
        0 => fade(const C(0xffe0c8f4), 0),
        1 => fade(
            mix(const C(0xfff2e6fa), const C(0xfff6d4dc), (col - 5) / 2),
            0.8 * a,
          ),
        2 => fade(mix(white, const C(0xffffe6e2), (col - 5) / 2), a),
        3 => fade(
            mix(const C(0xffa4bcff), const C(0xffd0b4e0), (col - 5) / 2),
            0.95 * a,
          ),
        _ => fade(const C(0xff4a68f0), 0),
      };
    },
  );
}

/// How far across the crest is lit.
const _crestEnd = 0.7;

/// One bed of dust: where it starts and ends across the picture, then, at
/// four steps across, its top, its foot, how strong it is and the color of
/// its grains. Then how strong each of its lines is, from the top down.
typedef _Bed = ({
  double from,
  double to,
  List<double> top,
  List<double> foot,
  List<double> strength,
  List<Color> colors,
  List<double> lines,
});

/// The dust on the face of the dune: a few grains high in the hollow, most of
/// them along the middle, then out over the end of the crest.
const _Bed _faceDust = (
  from: 0.1,
  to: 0.85,
  top: [.62, .575, .56, .61],
  foot: [.755, .805, .82, .765],
  strength: [0, .28, .17, 0],
  colors: [C(0xff303878), C(0xff5862b4), C(0xff7484de), C(0xff6068b0)],
  lines: [
    .22, .26, .27, .28, .31, .38, .5, .67, //
    .9, 1, 1, .85, .65, .45, .28, .14,
  ],
);

/// The dusting over the top edge of the pale band.
const _Bed _bandDust = (
  from: 0.25,
  to: 0.72,
  top: [.40, .42, .45, .475],
  foot: [.44, .46, .495, .51],
  strength: [0, .08, .09, 0],
  colors: [C(0xffa080e0), C(0xffb494f0), C(0xffaca8f0), C(0xffa8c8f0)],
  lines: [.5, 1, .8],
);

/// Glitter: lines of grains, each lit and between two clear rows. Scatter
/// looks each pixel up a little off its place and shows what the mesh has
/// there. The clear rows are black with an alpha far below zero, so on the way
/// to them the alpha runs out before the light does: the few lookups that land
/// there give the brightest grains, and those near the line a soft glow.
///
/// The clear rows lie in turn far above and far below their lines, and to one
/// side or the other. That stretches the patches, so the grains of a line
/// spread about as wide as the lines are apart and lean both ways, and the
/// lines close up into one cloud. Every lit vertex has a strength of its own.
OMeshRect _dust(double amount, _Swell swell) {
  final rows = [
    for (final bed in const [_faceDust, _bandDust])
      for (var r = 0; r <= 2 * bed.lines.length; r++) (bed, r),
  ];
  return surface(
    cols: 4,
    rows: rows.length,
    smoothColors: false,
    at: (row, u) {
      final (bed, r) = rows[row];
      // Minus one above the lines, one below them and zero on a line.
      final side = r.isOdd ? 0 : (r % 4 == 0 ? -1 : 1);
      final lean = r % 8 < 4 ? side : -side;
      return swell(
        lerpD(bed.from, bed.to, u) + lean * _reach.dx,
        lerpD(
              _along(bed.top, u),
              _along(bed.foot, u),
              r / (2 * bed.lines.length),
            ) +
            side * _reach.dy,
      );
    },
    color: (row, col, _) {
      final (bed, r) = rows[row];
      if (r.isEven) return black.withValues(alpha: -2.2);
      return bed.colors[col].withValues(
        alpha: amount *
            (2.5 - amount) *
            bed.strength[col] *
            bed.lines[r ~/ 2] *
            lerpD(0.85, 1.15, hash(row, col)),
      );
    },
  );
}

/// How far a clear row is from the lines beside it.
const _reach = Offset(0.022, 0.058);
