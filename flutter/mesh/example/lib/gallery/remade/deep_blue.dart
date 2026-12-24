import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const deepBlueGrain = OMeshGrain(
  amount: 0.022,
  scatter: 0.6,
  shadows: 0.15,
  midtones: 1.1,
  highlights: 0.85,
);

/// Where the columns of the ground stand, left to right.
const _xs = <double>[
  0,
  0.13,
  0.25,
  0.325,
  0.4,
  0.48,
  0.52,
  0.56,
  0.6,
  0.68,
  0.8,
  1,
];

/// The heights of the rows at each of [_xs], in thousandths.
const _rows = [
  '-20 -20 -20 -20 -20 -20 -20 -20 -20 -20 -20 -20',
  '129 146 187 210 225 227 217 193 157 92 51 41',
  '227 235 261 286 310 324 319 300 262 191 139 129',
  '305 307 325 353 382 398 393 368 330 255 207 197',
  '373 380 396 414 437 451 446 422 384 309 266 256',
  '471 472 475 487 494 500 490 466 434 362 324 324',
  '539 539 539 542 548 549 534 505 469 411 383 383',
  '588 582 586 591 593 593 573 539 505 463 437 432',
  '627 623 630 635 637 637 612 570 538 500 480 480',
  '661 652 664 668 668 661 648 601 580 544 528 522',
  '678 667 679 688 694 695 685 642 615 587 580 592',
  '695 680 690 705 724 739 734 692 651 618 615 652',
  '710 694 703 720 746 768 768 720 706 690 692 745',
  '724 711 721 742 770 803 818 827 835 858 851 871',
  '783 746 746 764 794 828 847 866 883 902 924 934',
  '851 794 781 787 808 845 872 895 919 950 963 968',
  '929 859 834 837 858 895 920 939 953 974 983 986',
  '1040 1040 1040 1040 1040 1040 1040 1040 1040 1040 1040 1040',
];

/// How far the low rows slide to the right around x 0.72, by row.
///
/// The columns lean along the blue band there.
const _slides = {13: 0.085, 14: 0.09, 15: 0.07, 16: 0.035};

/// The color of each vertex, row by row, each row in two halves.
const _hues = [
  (
    '020205 010103 020204 020203 010103 010203',
    '010204 000205 000408 030510 0c0e20 121e47',
  ),
  (
    '030815 030814 010916 020b18 010b17 010916',
    '010a17 010b18 010816 0b0a19 12132a 192152',
  ),
  (
    '041531 04132c 03122b 03132d 04132d 051634',
    '051939 081a3e 111b3e 211e3b 202353 272b71',
  ),
  (
    '082051 061e48 051b42 041b44 061c49 0e2464',
    '172f78 1d3374 293066 403a68 33397d 373e96',
  ),
  (
    '102662 0c225a 092153 13266c 162a74 2446a7',
    '3258b3 3c5db5 605892 6664b0 4e5db6 3f51b4',
  ),
  (
    '0d1f4b 0b1c45 0c2055 1a3081 2c49af 467cd9',
    '5189e4 5289e4 6986d8 7e89d6 6582dc 4d71d2',
  ),
  (
    '152462 132867 202d79 283fa1 3e57c5 6184e4',
    '73a0f2 76aaf5 82adf0 8cabee 7aa1ed 5a84e0',
  ),
  (
    '253387 243582 313f90 5d50a1 5e62c1 788be1',
    '9ea9e8 95b7f6 95bdfa 98bffa 80b1f4 5f93e6',
  ),
  (
    '2c4aa9 36489e 625da5 9f71ad c180b0 948bd6',
    'a1a1df aeb9ef 9fc2fa 98c6fb 81b7f8 5c94e7',
  ),
  (
    '385fc3 4065c3 8f84c0 c097a8 f19e91 b58cc7',
    '9d92ce a9ace2 99b1e7 96bef4 79abee 4c81de',
  ),
  (
    '3e6dd1 4873d0 9294d4 dcb1bc f9ba9f dd9198',
    '886ea3 576fbb 506ec4 4573ca 3763c2 304cb2',
  ),
  (
    '4575db 4f7bda 869ce4 ccbfe5 e2c2ce a27cba',
    '4e4d96 1f3173 142b6c 152a71 1b2d79 1c296a',
  ),
  (
    '4879e0 5083e5 7fa4ee b8c0f2 cfc6e9 7b8dd8',
    '4b5eb3 1d2a66 0d1c47 07142f 071535 0a163b',
  ),
  (
    '497ae1 5186e9 6ea3f5 81b2f7 85bafb 5b99ee',
    '4177da 2d56be 1b3d99 081e51 05183a 051634',
  ),
  (
    '315ac8 3a6ad8 3b70d8 3467ce 1f43a2 19358d',
    '0f266b 081d4e 051a44 04183a 04193e 061a3f',
  ),
  (
    '0d2156 1b3184 142b77 11256d 0c215d 05183c',
    '031129 020f20 020d1d 021023 031735 071c45',
  ),
  (
    '020714 051126 030f22 020e1e 020a17 030713',
    '030612 020511 040814 020a18 03122c 061c45',
  ),
  (
    '000205 010304 020203 020204 020204 020204',
    '000407 000409 02030b 020612 010e1f 061c42',
  ),
];

final List<List<double>> _heights = [
  for (final row in _rows)
    [for (final y in row.split(' ')) int.parse(y) / 1000],
];

final List<List<Color>> _colors = [
  for (final (left, right) in _hues)
    [
      for (final hex in '$left $right'.split(' '))
        C(int.parse('ff$hex', radix: 16)),
    ],
];

/// A smooth curve through the points ([xs], [ys]), read at [x].
double _curve(List<double> xs, List<double> ys, double x) {
  final last = xs.length - 1;
  var i = 0;
  while (i < last - 1 && x > xs[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = j == 0 ? 0 : j - 1;
    final b = j == last ? last : j + 1;
    return (ys[b] - ys[a]) / (xs[b] - xs[a]);
  }

  final h = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / h;
  final u = 1 - t;
  return u * u * (1 + 2 * t) * ys[i] +
      t * t * (3 - 2 * t) * ys[i + 1] +
      h * t * u * (u * slope(i) - t * slope(i + 1));
}

/// The blues of the picture, from the dark ones to the pale ones.
const _blues = [
  C(0xff020812),
  C(0xff1e3a9a),
  C(0xff4a7fe0),
  C(0xff8ab8f8),
];

/// [color] with its warmth turned to a blue of [_blues] about as light, the
/// more so the warmer it is. The near-black colors stay.
Color _cool(Color color) {
  final light = 0.3 * color.r + 0.5 * color.g + 0.2 * color.b;
  final warmth = smooth((color.r / math.max(color.g, 0.01) - 0.55) / 0.25);
  return mix(color, ramp(_blues, light * 1.1), warmth * smooth(light / 0.1));
}

/// Lifts the point at ([x], [y]) by [swell] where the two dark hills stand:
/// the one along the bottom and the one on the right.
Offset _lift(double x, double y, double swell) => Offset(
      x,
      y -
          swell *
              (0.07 * bell(x - 0.27, 0.17) * bell(y - 0.8, 0.13) +
                  0.08 * bell(x - 0.76, 0.17) * bell(y - 0.62, 0.14)),
    );

/// One point along a [_streak]: where it is, its color, and how far the
/// streak reaches to either side.
typedef _Stop = ({double x, double y, Color color, double up, double down});

/// A streak of light along [stops]: a lit row between two clear ones.
///
/// It spreads along [across], by the `up` of each stop on one side and the
/// `down` on the other.
OMeshRect _streak(
  List<_Stop> stops, {
  required double strength,
  required double swell,
  Offset across = const Offset(0, 1),
}) {
  // The stops are numbered, and every value is read as a curve over them.
  final at = [for (var i = 0; i < stops.length; i++) i.toDouble()];
  double read(double Function(_Stop s) of, double u) =>
      _curve(at, [for (final s in stops) of(s)], u * (stops.length - 1));
  return surface(
    cols: stops.length,
    rows: 3,
    at: (row, u) {
      final reach = switch (row) {
        0 => -read((s) => s.up, u),
        1 => 0.0,
        _ => read((s) => s.down, u),
      };
      final p =
          Offset(read((s) => s.x, u), read((s) => s.y, u)) + across * reach;
      return _lift(p.dx, p.dy, swell);
    },
    color: (row, col, _) => fade(stops[col].color, row == 1 ? strength : 0),
  );
}

final GalleryEntry deepBlueEntry = stillLayers(
  'Deep Blue',
  'Blue rows that follow the flow and bunch up at the dark rims, with six '
      'small streaks and glows of light on top.',
  (k) {
    final flare = k[0];
    final swell = 2 * k[1] - 1;
    final ground = surface(
      cols: _xs.length,
      rows: _rows.length,
      us: _xs,
      at: (row, u) {
        final edge = u * 1.01 - 0.005;
        final x = edge + (_slides[row] ?? 0) * bell(edge - 0.72, 0.09);
        return _lift(x, _curve(_xs, _heights[row], x), swell);
      },
      color: (row, col, _) {
        // The ground turns blue as the flares go out.
        final color = _colors[row][col];
        return mix(_cool(color), color, flare);
      },
    );
    // The coral body of the lower flare.
    final coral = _streak(
      const [
        (x: 0.322, y: 0.62, color: C(0x00a86aa8), up: 0.034, down: 0.025),
        (x: 0.355, y: 0.64, color: C(0x98c87a9c), up: 0.038, down: 0.026),
        (x: 0.388, y: 0.663, color: C(0xe8e88c88), up: 0.042, down: 0.026),
        (x: 0.421, y: 0.676, color: C(0xfff89b84), up: 0.044, down: 0.026),
        (x: 0.455, y: 0.69, color: C(0xd8ee9490), up: 0.044, down: 0.032),
        (x: 0.49, y: 0.703, color: C(0xb8d47c94), up: 0.034, down: 0.04),
        (x: 0.526, y: 0.712, color: C(0x0080508a), up: 0.024, down: 0.024),
      ],
      strength: flare,
      swell: swell,
    );
    // The yellower light along its lower side.
    final ember = _streak(
      const [
        (x: 0.32, y: 0.682, color: C(0x00d5a8a6), up: 0.016, down: 0.014),
        (x: 0.355, y: 0.689, color: C(0x90e2ac9f), up: 0.018, down: 0.016),
        (x: 0.388, y: 0.692, color: C(0xe0f7b592), up: 0.026, down: 0.016),
        (x: 0.42, y: 0.695, color: C(0xfffdb488), up: 0.027, down: 0.015),
        (x: 0.455, y: 0.698, color: C(0xd8f9a886), up: 0.022, down: 0.013),
        (x: 0.485, y: 0.703, color: C(0x80da8c94), up: 0.014, down: 0.013),
        (x: 0.52, y: 0.713, color: C(0x00a06a98), up: 0.01, down: 0.012),
      ],
      strength: flare,
      swell: swell,
    );
    // The pale line under it.
    final line = _streak(
      const [
        (x: 0.205, y: 0.615, color: C(0x00806098), up: 0.026, down: 0.02),
        (x: 0.255, y: 0.648, color: C(0x40b07ca4), up: 0.028, down: 0.019),
        (x: 0.3, y: 0.679, color: C(0xacdaa2a8), up: 0.021, down: 0.014),
        (x: 0.345, y: 0.708, color: C(0xece8bfba), up: 0.018, down: 0.015),
        (x: 0.38, y: 0.728, color: C(0xf4ecd6da), up: 0.016, down: 0.014),
        (x: 0.415, y: 0.743, color: C(0x90e0cadc), up: 0.013, down: 0.013),
        (x: 0.46, y: 0.76, color: C(0x00a8aae2), up: 0.012, down: 0.012),
      ],
      strength: flare,
      swell: swell,
    );
    // The rusty glow of the upper flare.
    final rust = _streak(
      const [
        (x: 0.606, y: 0.47, color: C(0x008c88d0), up: 0.026, down: 0.044),
        (x: 0.614, y: 0.41, color: C(0x98987ec4), up: 0.028, down: 0.044),
        (x: 0.622, y: 0.368, color: C(0xd486609e), up: 0.031, down: 0.042),
        (x: 0.635, y: 0.32, color: C(0xf07e4864), up: 0.033, down: 0.056),
        (x: 0.654, y: 0.265, color: C(0xa85a3a50), up: 0.034, down: 0.062),
        (x: 0.676, y: 0.195, color: C(0x00352a44), up: 0.032, down: 0.06),
      ],
      strength: flare,
      swell: swell,
      across: const Offset(1, 0),
    );
    // The orange line under the glow.
    final edge = _streak(
      const [
        (x: 0.515, y: 0.452, color: C(0x0040508c), up: 0.01, down: 0.008),
        (x: 0.56, y: 0.408, color: C(0x40645c88), up: 0.014, down: 0.008),
        (x: 0.594, y: 0.379, color: C(0x88885c7a), up: 0.02, down: 0.009),
        (x: 0.626, y: 0.35, color: C(0x949c6270), up: 0.024, down: 0.012),
        (x: 0.658, y: 0.32, color: C(0x7ca0626c), up: 0.03, down: 0.018),
        (x: 0.692, y: 0.295, color: C(0x50846084), up: 0.034, down: 0.022),
        (x: 0.73, y: 0.278, color: C(0x00685a9c), up: 0.024, down: 0.018),
      ],
      strength: flare,
      swell: swell,
    );
    // The pink thread that crosses it downwards.
    final thread = _streak(
      const [
        (x: 0.664, y: 0.286, color: C(0x00906070), up: 0.008, down: 0.01),
        (x: 0.656, y: 0.314, color: C(0x40ac6c74), up: 0.01, down: 0.011),
        (x: 0.649, y: 0.342, color: C(0x88b87290), up: 0.013, down: 0.024),
        (x: 0.642, y: 0.368, color: C(0xb8be82a8), up: 0.013, down: 0.02),
        (x: 0.632, y: 0.4, color: C(0x90b490cc), up: 0.02, down: 0.024),
        (x: 0.614, y: 0.452, color: C(0x009ca6e6), up: 0.026, down: 0.026),
      ],
      strength: flare,
      swell: swell,
      across: const Offset(1, 0),
    );
    return [ground, coral, ember, line, rust, edge, thread];
  },
  aspect: 1232 / 928,
  knobs: const [Knob('Flares', 1), Knob('Swell', 0.5)],
);
