import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const leewardGrain = OMeshGrain(
  amount: 0.014,
  scatter: 3,
  shadows: 0.8,
  midtones: 1,
  highlights: 0.7,
);

final GalleryEntry leewardEntry = stillLayers(
  'Leeward',
  'Curved sheets for a sky, a plain and a dark hill, with a thin veil of tall '
      'slanted patches on the sky that draws the scatter out into streaks.',
  (k) => [_sky(k[0], k[1]), _rain(k[0], k[1]), _plain(k[0]), _hill(k[0])],
  knobs: const [Knob('Ridge', 0.5), Knob('Afterglow', 0.5)],
  aspect: 1232 / 928,
);

/// A curve through the points ([xs], [ys]), smooth at each of them and
/// straight beyond the first and the last.
double Function(double x) _through(List<double> xs, List<double> ys) {
  final last = xs.length - 1;
  double slope(int i) {
    if (i == 0) return (ys[1] - ys[0]) / (xs[1] - xs[0]);
    if (i == last) {
      return (ys[last] - ys[last - 1]) / (xs[last] - xs[last - 1]);
    }
    final a = xs[i] - xs[i - 1];
    final b = xs[i + 1] - xs[i];
    final before = (ys[i] - ys[i - 1]) / a;
    final after = (ys[i + 1] - ys[i]) / b;
    return (before * b + after * a) / (a + b);
  }

  return (x) {
    if (x < xs.first) return ys.first + slope(0) * (x - xs.first);
    if (x > xs.last) return ys.last + slope(last) * (x - xs.last);
    var i = 0;
    while (i < last - 1 && x > xs[i + 1]) {
      i++;
    }
    final h = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / h;
    final t2 = t * t;
    final t3 = t2 * t;
    return (2 * t3 - 3 * t2 + 1) * ys[i] +
        (t3 - 2 * t2 + t) * h * slope(i) +
        (3 * t2 - 2 * t3) * ys[i + 1] +
        (t3 - t2) * h * slope(i + 1);
  };
}

/// One row of a sheet: its height at each column, its color at each column
/// and how opaque it is.
typedef _Row = (List<double> ys, List<int> colors, double opacity);

/// A mesh whose rows are smooth curves through the heights given at the
/// columns [xs], after the Ridge knob has moved them. With [clearEnd] on, the
/// last column is clear. Each row moves up by [lift] times its entry in
/// [climbs], and its columns slide along it by its entry in [slides]: all the
/// way near the middle of the picture and hardly at all at the edges.
OMeshRect _sheet(
  double ridge,
  List<double> xs,
  List<_Row> rows, {
  required bool smoothColors,
  bool clearEnd = false,
  List<double>? climbs,
  List<double>? slides,
  double lift = 0,
}) {
  final curves = [
    for (final (row, (ys, _, _)) in rows.indexed)
      _through(xs, [
        for (final (i, y) in ys.indexed)
          _ridge(ridge, xs[i], y) - lift * (climbs?[row] ?? 0),
      ]),
  ];
  final span = xs.last - xs.first;
  return surface(
    cols: xs.length,
    rows: rows.length,
    smoothColors: smoothColors,
    us: [for (final x in xs) (x - xs.first) / span],
    at: (row, u) {
      final even = xs.first + u * span;
      final x = even + (slides?[row] ?? 0) * bell(even - 0.42, 0.12);
      return Offset(x, curves[row](x));
    },
    color: (row, col, _) {
      final (_, colors, opacity) = rows[row];
      final foot = clearEnd && col == xs.length - 1;
      return fade(C(0xff000000 | colors[col]), foot ? 0 : opacity);
    },
  );
}

/// Height [y] after the Ridge knob has raised or lowered the hill: most at
/// the left, nothing past its foot, and less and less towards the top and the
/// bottom edge.
double _ridge(double knob, double x, double y) {
  final hold = smooth((y + 0.05) / 0.42) * (1 - smooth((y - 0.45) / 0.55));
  return y - (knob - 0.5) * 0.26 * (1 - smooth((x + 0.02) / 0.74)) * hold;
}

/// How far up Afterglow moves the glow: none at the middle of the knob, and
/// further at its maximum than down at its minimum.
double _lift(double knob) => 0.25 * knob + 0.5 * knob * knob - 0.25;

/// The sky and the glow behind the hill. Each row falls to the right.
OMeshRect _sky(double ridge, double afterglow) => _sheet(
      ridge,
      const [-0.02, 0.2, 0.4, 0.6, 0.8, 1.02],
      const [
        // Above the top edge.
        (
          [
            -0.04,
            -0.04,
            -0.04,
            -0.04,
            -0.04,
            -0.04,
          ],
          [
            0x070600,
            0x050700,
            0x060802,
            0x030f10,
            0x061328,
            0x08172e,
          ],
          1
        ),
        // The end of the black.
        (
          [
            0.07,
            0.09,
            0.11,
            0.13,
            0.15,
            0.17,
          ],
          [
            0x0b0700,
            0x0a0500,
            0x050a06,
            0x031238,
            0x041c58,
            0x0a1f64,
          ],
          1
        ),
        // Plum, indigo and navy.
        (
          [
            0.16,
            0.185,
            0.215,
            0.245,
            0.28,
            0.315,
          ],
          [
            0x180706,
            0x190912,
            0x100d3e,
            0x162880,
            0x2240a6,
            0x3050b2,
          ],
          1
        ),
        // Wine, violet and blue.
        (
          [
            0.235,
            0.265,
            0.305,
            0.35,
            0.395,
            0.44,
          ],
          [
            0x441a31,
            0x4a1c35,
            0x5a2e5a,
            0x5c55a8,
            0x687adf,
            0x6a80e2,
          ],
          1
        ),
        // Rose and periwinkle.
        (
          [
            0.305,
            0.34,
            0.39,
            0.44,
            0.495,
            0.545,
          ],
          [
            0x7f2b40,
            0x983446,
            0xc24a50,
            0xc86876,
            0xb978a6,
            0xa884cc,
          ],
          1
        ),
        // Tangerine, the heart of the glow.
        (
          [
            0.39,
            0.425,
            0.48,
            0.53,
            0.57,
            0.61,
          ],
          [
            0xa52f2a,
            0xd2463e,
            0xf05e4c,
            0xf76b5a,
            0xe5707e,
            0xbc70ac,
          ],
          1
        ),
        // Pink, under the hill and the plain.
        (
          [
            0.6,
            0.62,
            0.64,
            0.66,
            0.67,
            0.68,
          ],
          [
            0xa83030,
            0xf07050,
            0xff8468,
            0xfb98b0,
            0xd47cbc,
            0xa06cbc,
          ],
          1
        ),
      ],
      smoothColors: true,
      climbs: const [0, 0.1, 0.16, 0.2, 0.21, 0.13, 0],
      lift: _lift(afterglow),
    );

/// How far the streaks lean right on their way down.
const _lean = 0.52;

/// How many rows the streaks have. The more there are, the thinner the slice
/// of the lookup space each patch takes, and the longer its streaks.
const _streakRows = 28;

/// The left edge, the middle and the right edge of the streaks at the height
/// of 0.6.
const _streakXs = [0.0, 0.67, 1.34];

/// The rows of a panel of streaks: the height and the color at each of
/// [_streakXs], how opaque the row is, and how far Afterglow moves it.
const List<(List<double>, List<int>, double, double)> _streaks = [
  ([-0.1, -0.1, -0.1], [0x060500, 0x000603, 0x041030], 0.5, 0),
  ([0.13, 0.13, 0.16], [0x26140a, 0x09183a, 0x163c98], 0.5, 0.13),
  ([0.33, 0.36, 0.44], [0x8c3240, 0x6a4784, 0x5868d8], 0.48, 0.2),
  ([0.47, 0.51, 0.6], [0xc04030, 0xf8705a, 0xa868b8], 0, 0.08),
];

/// Slanted streaks over the sky, in the colors of the sky: two tall panels
/// side by side on one strip of patches, down the first and up the second.
/// The strip is clear where it turns, and the rows left over lie on its start.
///
/// Each patch takes a thin slice of the lookup space and is stretched down
/// the slant. The scatter stretches with it, into streaks.
OMeshRect _rain(double ridge, double afterglow) {
  final lift = _lift(afterglow);
  final last = _streaks.length - 1;
  final strip = [
    for (var i = 2 * _streaks.length; i < _streakRows; i++) (0, 0),
    for (var row = 0; row <= last; row++) (0, row),
    for (var row = last; row >= 0; row--) (1, row),
  ];

  Offset at(int row, int edge) {
    final (heights, _, _, climb) = _streaks[row];
    final x = _streakXs[edge];
    final y = _ridge(ridge, x, heights[edge]) - lift * climb;
    return Offset(x + _lean * (y - 0.6), y);
  }

  return surface(
    cols: 2,
    rows: _streakRows,
    round: false,
    at: (i, u) {
      final (panel, row) = strip[i];
      return Offset.lerp(at(row, panel), at(row, panel + 1), u)!;
    },
    color: (i, col, _) {
      final (panel, row) = strip[i];
      final (_, colors, opacity, _) = _streaks[row];
      return fade(C(0xff000000 | colors[panel + col]), opacity);
    },
  );
}

/// The far plain, which fades up into the glow, and the pale sweep that runs
/// from the right edge down to the lower left.
OMeshRect _plain(double ridge) => _sheet(
      ridge,
      const [0.14, 0.4, 0.58, 0.75, 0.9, 1.02],
      const [
        // The clear top.
        (
          [
            0.68,
            0.615,
            0.592,
            0.58,
            0.592,
            0.604,
          ],
          [
            0xf890b0,
            0xf890b0,
            0xfb90a0,
            0xf17784,
            0xdc78a2,
            0xba74b0,
          ],
          0
        ),
        // Pink.
        (
          [
            0.74,
            0.65,
            0.63,
            0.63,
            0.645,
            0.665,
          ],
          [
            0xd890d0,
            0xf590c0,
            0xfc92b8,
            0xe28abc,
            0xb572bc,
            0x8869bf,
          ],
          1
        ),
        // Lavender.
        (
          [
            0.8,
            0.68,
            0.656,
            0.65,
            0.668,
            0.684,
          ],
          [
            0x6c97f7,
            0xb08cd8,
            0xc292de,
            0xba99e7,
            0x9a86dd,
            0x7575d6,
          ],
          1
        ),
        // Pale blue.
        (
          [
            0.95,
            0.82,
            0.7,
            0.685,
            0.702,
            0.73,
          ],
          [
            0x5a80e6,
            0x5684ea,
            0x88a8f8,
            0x8eaafa,
            0x94b5fb,
            0x90b9fb,
          ],
          1
        ),
        // The palest line of the sweep.
        (
          [
            1.15,
            0.955,
            0.89,
            0.83,
            0.775,
            0.77,
          ],
          [
            0x5a80e6,
            0x5c8cee,
            0x81aefc,
            0x88b4fa,
            0x98c2fc,
            0x96c1fb,
          ],
          1
        ),
        // Periwinkle.
        (
          [
            1.2,
            1.03,
            0.945,
            0.9,
            0.86,
            0.845,
          ],
          [
            0x5a80e6,
            0x5a7ee6,
            0x709bf8,
            0x78a2f8,
            0x759cf6,
            0x6f98f5,
          ],
          1
        ),
        // Past the bottom edge.
        (
          [
            1.25,
            1.09,
            1.02,
            1.03,
            1.04,
            1.05,
          ],
          [
            0x5a80e6,
            0x5a7ee4,
            0x607ae2,
            0x6478e0,
            0x647ae0,
            0x6379e0,
          ],
          1
        ),
      ],
      smoothColors: true,
    );

/// The hill and its shadow on the plain. The top fades in over the glow,
/// which makes the crest, and the foot and the bottom fade out over the plain.
/// The columns slant down to the left, much like the line where red turns to
/// navy.
OMeshRect _hill(double ridge) => _sheet(
      ridge,
      const [-0.02, 0.28, 0.4, 0.5, 0.58, 0.66, 0.75, 0.835],
      const [
        // The clear top.
        (
          [
            0.34,
            0.453,
            0.533,
            0.5905,
            0.6365,
            0.659,
            0.68,
            0.713,
          ],
          [
            0x8f1d10,
            0x9c2218,
            0x98231d,
            0x98323f,
            0x78397f,
            0x5350b8,
            0x6287e7,
            0x98c2fc,
          ],
          0
        ),
        // The dark side of the crest.
        (
          [
            0.386,
            0.473,
            0.544,
            0.601,
            0.6435,
            0.682,
            0.711,
            0.731,
          ],
          [
            0x8f1d10,
            0x9c2218,
            0x98231d,
            0x98323f,
            0x78397f,
            0x5350b8,
            0x6287e7,
            0x98c2fc,
          ],
          1
        ),
        // Red dying out.
        (
          [
            0.444,
            0.53,
            0.59,
            0.63,
            0.668,
            0.697,
            0.722,
            0.738,
          ],
          [
            0x570a02,
            0x5a0b04,
            0x500f0e,
            0x4a1b3e,
            0x32297b,
            0x3a45ad,
            0x5985e8,
            0x98c2fc,
          ],
          1
        ),
        // Nearly black.
        (
          [
            0.508,
            0.585,
            0.63,
            0.66,
            0.69,
            0.71,
            0.73,
            0.744,
          ],
          [
            0x270801,
            0x200901,
            0x1a0c0d,
            0x19122f,
            0x14246e,
            0x3143ab,
            0x5984e8,
            0x98c2fc,
          ],
          1
        ),
        // Black, then navy at the foot.
        (
          [
            0.6,
            0.64,
            0.66,
            0.7,
            0.715,
            0.725,
            0.742,
            0.748,
          ],
          [
            0x130901,
            0x0f0a02,
            0x0c0c0a,
            0x07122c,
            0x0c2370,
            0x2e45b1,
            0x5e8eed,
            0x98c2fc,
          ],
          1
        ),
        // The end of the black.
        (
          [
            0.8,
            0.725,
            0.705,
            0.727,
            0.734,
            0.747,
            0.76,
            0.754,
          ],
          [
            0x080e03,
            0x060e07,
            0x030f0e,
            0x041332,
            0x0e277e,
            0x3954c2,
            0x6a9cf5,
            0x98c2fc,
          ],
          1
        ),
        // Navy.
        (
          [
            0.945,
            0.8,
            0.755,
            0.75,
            0.758,
            0.772,
            0.78,
            0.761,
          ],
          [
            0x051720,
            0x041836,
            0x02183c,
            0x041c59,
            0x1b369a,
            0x4773d9,
            0x77a5f8,
            0x98c2fc,
          ],
          1
        ),
        // Deep blue.
        (
          [
            1.05,
            0.887,
            0.835,
            0.8,
            0.795,
            0.797,
            0.8,
            0.769,
          ],
          [
            0x0a2d72,
            0x183496,
            0x1e389f,
            0x243eac,
            0x4266d1,
            0x6496f2,
            0x82b1fb,
            0x98c2fc,
          ],
          1
        ),
        // Bright blue.
        (
          [
            1.1,
            0.955,
            0.895,
            0.855,
            0.835,
            0.825,
            0.82,
            0.778,
          ],
          [
            0x2844af,
            0x3f60cc,
            0x4876db,
            0x5286e6,
            0x689af3,
            0x7cacfa,
            0x88b4fa,
            0x98c2fc,
          ],
          1
        ),
        // Clear, on the palest line of the plain.
        (
          [
            1.2,
            1.05,
            0.965,
            0.91,
            0.88,
            0.86,
            0.845,
            0.79,
          ],
          [
            0x5a80e6,
            0x5a7fe6,
            0x5c8cee,
            0x71a2fb,
            0x82aefc,
            0x88b3fa,
            0x88b4fa,
            0x98c2fc,
          ],
          0
        ),
      ],
      smoothColors: false,
      clearEnd: true,
      slides: const [0.03, 0.03, 0.03, 0, -0.04, -0.07, -0.06, -0.04, 0, 0],
    );
