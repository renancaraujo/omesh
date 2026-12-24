import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const _night = C(0xff0a090c);

// The library premultiplies colours before it blends them, so every colour
// at alpha 0 is the same colour; one name for it will do.
const _clear = C(0x00000000);

/// Every red, orange and white in the picture comes off this one ramp, from
/// a dull ember up to a white that clips.
const _fire = [
  C(0xff1c0408),
  C(0xff6a0a16),
  C(0xffb4121e),
  C(0xffdc221e),
  C(0xffec4a20),
  C(0xfff47624),
  C(0xfffaa63c),
  C(0xffffd586),
  C(0xfffffaf0),
];

/// The colour of something burning at heat [h], from 0 to 1.
Color _ember(double h) => ramp(_fire, h);

/// The colour of the row of [rows] nearest [y]. A band is only asked for
/// colours at its own rows; the mesh blends between them.
Color _row(List<(double, Color)> rows, double y) {
  var best = rows.first;
  for (final row in rows) {
    if ((row.$1 - y).abs() < (best.$1 - y).abs()) best = row;
  }
  return best.$2;
}

/// [s], eased so that it never reaches [limit].
double _cap(double s, double limit) =>
    s / math.sqrt(1 + (s / limit) * (s / limit));

/// A soft band of light running down the picture: full colour between
/// [left] and [right], blurring over [soft] to either side of each of them
/// (over [softRight] on the right, if given). The blur never eats more than
/// nearly half the band from each side, so the columns never cross. [rows]
/// are where the colour changes down the band, and to what.
OMeshRect _band({
  required double Function(double y) left,
  required double Function(double y) right,
  required double Function(double y) soft,
  required List<(double, Color)> rows,
  double Function(double y)? softRight,
  Color? bg,
}) {
  final sr = softRight ?? soft;
  double inset(double y, double s) => _cap(s, 0.45 * (right(y) - left(y)));
  Color full(double y) => _row(rows, y);
  // Linear, not lab, because lab would darken every fade to clear.
  return vbands(
    [
      Edge((y) => left(y) - soft(y), (_) => _clear),
      Edge((y) => left(y) + inset(y, soft(y)), full),
      Edge((y) => right(y) - inset(y, sr(y)), full),
      Edge((y) => right(y) + sr(y), (_) => _clear),
    ],
    ys: [for (final (y, _) in rows) y],
    bg: bg,
    space: OMeshColorSpace.linear,
  );
}

final GalleryEntry blurBandsEntry = stillLayers(
  'Defocus',
  'Each band is its own mesh: a colour between two columns that fade to '
      'clear, so its edges blur into the black. See-through orange, amber '
      'and white layers on the broad one, each narrower and starting lower '
      'than the last, make its hot core.',
  (k) {
    // How far every edge blurs to either side of where it sits: defined but
    // never crisp at the low end, wide and dreamy at the high end.
    final blur = 0.022 + 0.078 * k[0];
    final burn = k[1];
    double blurred(double _) => blur;

    // Every edge leans its own way and wavers slowly, like light seen
    // through wet glass.
    double waver(double y, int seed) =>
        0.011 * math.sin(y * 4.3 + seed * 2.4) +
        0.005 * math.sin(y * 8.1 + seed * 1.7);

    // The dull gold band against the left edge: brightest low down, gone
    // near the top, rusting at the foot, with a long fade on its right.
    // It is drawn first, so it also lays the black under everything.
    const gold = C(0xffb39a66);
    const rust = C(0xff8a4a2c);
    final ochre = _band(
      left: (_) => -0.1,
      right: (y) =>
          0.045 + 0.012 * y + 0.03 * bell(y - 0.74, 0.17) + waver(y, 0),
      soft: blurred,
      softRight: (y) => 1.6 * blur + 0.02,
      rows: [
        (0.18, _clear),
        (0.72, gold),
        (1.05, fade(rust, 0.6)),
      ],
      bg: _night,
    );

    // The red band cut off by the right edge: dim at the top, red-orange
    // above the middle, deep red and spreading at the foot.
    final redBand = _band(
      left: (y) =>
          0.945 -
          0.035 * y -
          0.025 * bell(y - 0.38, 0.14) -
          0.09 * smooth((y - 0.58) / 0.47) +
          waver(y, 7),
      right: (_) => 1.1,
      soft: (y) => blur * (1 + 1.2 * smooth((y - 0.55) / 0.45)),
      rows: [
        (-0.05, _ember(0.1)),
        (0.16, _ember(0.14)),
        (0.44, _ember(0.43)),
        (1.05, _ember(0.15)),
      ],
    );

    // The cool grey band: narrow and dim at the top, widest and brightest a
    // little above the middle, then dimming and narrowing into the dark.
    const steel = C(0xff8f99a4);
    const dusk = C(0xff8f8890);
    double greyLeft(double y) =>
        0.778 + 0.012 * y + 0.035 * smooth((y - 0.5) / 0.4) + 0.6 * waver(y, 5);
    double greyRight(double y) =>
        0.842 + 0.012 * y + 0.06 * bell(y - 0.45, 0.22) + 0.6 * waver(y, 6);
    final greyBand = _band(
      left: greyLeft,
      right: greyRight,
      soft: blurred,
      rows: [
        (-0.05, _clear),
        (0.36, steel),
        (0.5, dusk),
        (0.88, _clear),
      ],
    );

    // The thinner red band, rising out of the dark and widening.
    double thinMid(double y) => 0.628 + 0.03 * y + waver(y, 3);
    double thinHalf(double y) => 0.038 + 0.014 * y + 0.5 * waver(y, 4);
    final thinBand = _band(
      left: (y) => thinMid(y) - thinHalf(y),
      right: (y) => thinMid(y) + thinHalf(y),
      soft: blurred,
      rows: [
        (0.3, _clear),
        (0.68, _ember(0.24)),
        (1.05, _ember(0.5)),
      ],
    );

    // The broad band: deep red at the top, red all the way down, its right
    // side drifting out below the middle. A dim halo under it spills a
    // little of its light into the black on either side.
    double broadLeft(double y) => 0.19 + 0.045 * y + waver(y, 1);
    double broadRight(double y) =>
        0.455 + 0.02 * y + 0.09 * smooth((y - 0.32) / 0.55) + 0.8 * waver(y, 2);
    final halo = _band(
      left: (y) => broadLeft(y) - 0.03,
      right: (y) => broadRight(y) + 0.02,
      soft: (_) => 0.05 + 1.2 * blur,
      rows: [
        (-0.05, fade(_ember(0.2), 0.3)),
        (1.05, fade(_ember(0.24), 0.4)),
      ],
    );
    final broadBand = _band(
      left: broadLeft,
      right: broadRight,
      soft: (_) => 1.4 * blur,
      softRight: (_) => 1.1 * blur,
      rows: [
        (-0.05, _ember(0.19)),
        (0.32, _ember(0.35)),
        (1.05, _ember(0.22)),
      ],
    );

    // The light inside the broad band leans with it.
    double axis(double y) => 0.34 + 0.13 * y + 0.4 * waver(y, 2);

    // A see-through layer on the broad band, [half] wide either side of the
    // axis ([wide] times that on the right), soft all the way to its middle.
    OMeshRect glow(
      double Function(double y) half,
      List<(double, Color)> rows, {
      double wide = 1,
    }) =>
        _band(
          left: (y) => axis(y) - half(y),
          right: (y) => axis(y) + wide * half(y),
          soft: (y) => 0.85 * half(y) + 0.3 * blur,
          softRight: (y) => 0.85 * wide * half(y) + 0.3 * blur,
          rows: rows,
        );

    // Orange, faint at the top and full from the middle down.
    final orange = glow(
      (y) => 0.075 + 0.03 * y,
      [
        (-0.05, fade(_ember(0.45), 0.12)),
        (0.56, fade(_ember(0.6), 0.85)),
        (1.05, fade(_ember(0.62), 0.9)),
      ],
    );

    // Amber lower down, spilling further to the right. Burn lifts it.
    final amberTop = 0.42 - 0.1 * burn;
    final amber = glow(
      (y) => (0.05 + 0.025 * smooth((y - amberTop) / 0.6)) * (1 + 0.3 * burn),
      [
        (amberTop, _clear),
        (0.86 - 0.1 * burn, _ember(0.72)),
        (1.05, _ember(0.77)),
      ],
      wide: 1.5,
    );

    // White, brightest and widest at the bottom edge, as if the light
    // itself sat just below the frame. Burn lifts it, never above the
    // middle.
    final whiteTop = 0.72 - 0.24 * burn;
    final white = glow(
      (y) =>
          (0.029 + 0.016 * smooth((y - whiteTop) / (1.05 - whiteTop))) *
          (1 + 0.35 * burn),
      [
        (whiteTop, _clear),
        (0.99 - 0.17 * burn, _ember(0.97)),
        (1.05, _ember(1)),
      ],
    );

    return [
      ochre,
      greyBand,
      redBand,
      thinBand,
      halo,
      broadBand,
      orange,
      amber,
      white,
    ];
  },
  knobs: const [Knob('Blur', 0.3), Knob('Burn', 0.5)],
  aspect: 3 / 4,
);
