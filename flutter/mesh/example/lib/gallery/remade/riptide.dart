import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 1232 / 928;

const riptideGrain = OMeshGrain(amount: 0, scatter: 0.6);

final GalleryEntry riptideEntry = stillLayers(
  'Riptide',
  'Eight meshes whose rows run along the current; in the strands each row is a '
      'light or a dark hair.',
  (k) => [
    for (final sheet in _sheets) sheet.build(contrast: k[0], swell: k[1]),
  ],
  knobs: const [
    Knob('Strands', 1, min: 0.7, max: 1.5),
    Knob('Swell', 0, min: -0.6),
  ],
  aspect: _aspect,
);

/// Every mesh of the picture, bottom first.
final List<_Sheet> _sheets = [
  _ground,
  _eye,
  _floor,
  _band,
  _veil,
  _swirl,
  _fan,
  _smoke,
];

/// A straight line across the current, which every row of a sheet crosses.
class _Rib {
  const _Rib(
    this.u, {
    required this.from,
    required this.to,
    required this.headings,
    required this.paces,
  });

  /// How far along the rows the rib stands, from 0 to 1.
  final double u;

  final Offset from;
  final Offset to;

  /// The angles the current runs at, in radians, evenly spread from [from] to
  /// [to].
  final List<double> headings;

  /// How fast the current runs at [from] and at [to], in heights of the
  /// picture.
  final (double, double) paces;

  Offset point(double cut) => Offset.lerp(from, to, cut)!;

  /// The current at [cut].
  Offset current(double cut) {
    final spot = cut * (headings.length - 1);
    final i = spot.floor().clamp(0, headings.length - 2);
    final heading = lerpD(headings[i], headings[i + 1], spot - i);
    final pace = lerpD(paces.$1, paces.$2, cut);
    return Offset.fromDirection(heading, pace).scale(1 / _aspect, 1);
  }
}

/// A mesh laid along the current.
class _Sheet {
  _Sheet({
    required this.ribs,
    required this.rows,
    this.strands = false,
    this.seam,
    this.space,
  });

  final List<_Rib> ribs;

  /// Where each row crosses each rib, in thousandths of the rib, and its
  /// color there in hexadecimal: red, green and blue, then opacity if it is
  /// not opaque.
  final List<(List<int>, String)> rows;

  /// Whether the rows are strands, whose contrast can be turned.
  final bool strands;

  /// The rib shared with a neighboring sheet, where the strands keep their
  /// contrast so that both sheets meet in the same colors.
  final int? seam;

  final OMeshColorSpace? space;

  late final List<List<Color>> _colors = [
    for (final (_, line) in rows)
      [for (final hex in line.split(' ')) _parse(hex)],
  ];

  static Color _parse(String hex) {
    final rgb = int.parse(hex.substring(0, 6), radix: 16);
    final alpha = hex.length > 6 ? int.parse(hex.substring(6), radix: 16) : 255;
    return Color(alpha << 24 | rgb);
  }

  OMeshRect build({required double contrast, required double swell}) {
    return surface(
      cols: ribs.length,
      rows: rows.length,
      space: space,
      us: [for (final rib in ribs) rib.u],
      at: (row, u) => _lift(_along(row, u), swell),
      color: (row, col, _) => _color(row, col, contrast),
    );
  }

  /// The point at [u] on a row: a cubic from rib to rib that leaves each rib
  /// with the current.
  Offset _along(int row, double u) {
    var i = 0;
    while (i < ribs.length - 2 && u >= ribs[i + 1].u) {
      i++;
    }
    final a = ribs[i];
    final b = ribs[i + 1];
    final cutA = rows[row].$1[i] / 1000;
    final cutB = rows[row].$1[i + 1] / 1000;
    final span = b.u - a.u;
    final t = (u - a.u) / span;
    final m = 1 - t;
    return a.point(cutA) * (m * m * (1 + 2 * t)) +
        a.current(cutA) * (m * m * t * span) +
        b.point(cutB) * (t * t * (3 - 2 * t)) -
        b.current(cutB) * (t * t * m * span);
  }

  /// The color of a vertex, with its distance from the average of the rows
  /// around it scaled by [contrast] if the sheet is made of strands. Each row
  /// counts by the width it covers on the rib.
  Color _color(int row, int col, double contrast) {
    final own = _colors[row][col];
    if (!strands || contrast == 1 || col == seam) return own;
    if (row < 2 || row > rows.length - 3) return own;
    var r = 0.0;
    var g = 0.0;
    var b = 0.0;
    var total = 0.0;
    for (var i = row - 2; i <= row + 2; i++) {
      final before = rows[i == 0 ? 0 : i - 1].$1[col];
      final after = rows[i == rows.length - 1 ? i : i + 1].$1[col];
      final width = (after - before).toDouble();
      final c = _colors[i][col];
      r += c.r * width;
      g += c.g * width;
      b += c.b * width;
      total += width;
    }
    double push(double sum, double value) =>
        lerpD(sum / total, value, contrast).clamp(0.0, 1.0);
    return Color.from(
      alpha: own.a,
      red: push(r, own.r),
      green: push(g, own.g),
      blue: push(b, own.b),
    );
  }
}

/// Raises the crest on the right and lowers the trough on the left by up to a
/// ninth of the height at full [swell], or flattens both when it is negative.
/// The top and the bottom of the picture hold still.
Offset _lift(Offset p, double swell) {
  if (swell == 0) return p;
  final across = bell(p.dx - 0.68, 0.16) - 0.8 * bell(p.dx - 0.3, 0.17);
  return p.translate(0, -swell / 9 * across * bell(p.dy - 0.6, 0.2));
}

/// The dark water behind everything, navy under the swirl.
final _ground = _Sheet(
  ribs: const [
    _Rib(
      0,
      from: Offset(-0.005, -0.006),
      to: Offset(-0.005, 0.506),
      headings: [0, 0.3, 0.75],
      paces: (0.77, 1),
    ),
    _Rib(
      0.287,
      from: Offset(0.162, -0.006),
      to: Offset(0.162, 0.69),
      headings: [0, 0.1, 0.5],
      paces: (0.81, 0.94),
    ),
    _Rib(
      0.578,
      from: Offset(0.349, -0.006),
      to: Offset(0.349, 0.744),
      headings: [0, 0, 0],
      paces: (0.85, 0.9),
    ),
    _Rib(
      1,
      from: Offset(0.617, -0.006),
      to: Offset(0.72, 0.56),
      headings: [0, -0.2, -0.6],
      paces: (0.84, 0.92),
    ),
  ],
  rows: const [
    (
      [0, 0, 0, 0],
      '010301 050302 080403 031d37',
    ),
    (
      [391, 365, 368, 364],
      '1b0903 1e0902 010c14 000c0c',
    ),
    (
      [706, 659, 698, 753],
      '040b10 010a09 001624 183450',
    ),
    (
      [1000, 1000, 1000, 1000],
      '0c4a7d 08182a 06284a 0a304a',
    ),
  ],
);

/// The eye of the swirl: a beam of blue light from the top edge, black under
/// it, an ember on the left and dark red in the right corner.
final _eye = _Sheet(
  ribs: const [
    _Rib(
      0,
      from: Offset(0.487, -0.006),
      to: Offset(0.381, 0.334),
      headings: [-0.9, -0.6, 0.1],
      paces: (0.72, 0.85),
    ),
    _Rib(
      0.217,
      from: Offset(0.6, -0.006),
      to: Offset(0.468, 0.342),
      headings: [-0.7, -0.5, 0],
      paces: (0.79, 0.75),
    ),
    _Rib(
      0.431,
      from: Offset(0.743, -0.006),
      to: Offset(0.625, 0.345),
      headings: [-0.3, -0.3, 0],
      paces: (0.77, 0.77),
    ),
    _Rib(
      0.66,
      from: Offset(0.86, -0.006),
      to: Offset(0.779, 0.356),
      headings: [0, -0.1, 0.3],
      paces: (0.63, 0.95),
    ),
    _Rib(
      1,
      from: Offset(1.006, -0.006),
      to: Offset(1.006, 0.517),
      headings: [0.1, 0.2, 0.7],
      paces: (0.57, 1.02),
    ),
  ],
  rows: const [
    // The top edge.
    (
      [0, 0, 0, 0, 0],
      '0b1c31 091a2e 0994bd 01558c 033665',
    ),
    // The middle of the beam.
    (
      [209, 344, 110, 107, 105],
      '1a1420 0a1a30 025a8e 013b6f 012444',
    ),
    // The lower edge of the beam.
    (
      [430, 486, 264, 330, 239],
      '2a1018 0a1420 01213c 002442 02111e',
    ),
    // Black.
    (
      [600, 668, 540, 583, 506],
      '361513 090a0c 000f16 000f15 0f0808',
    ),
    // The ember, and the red corner.
    (
      [830, 810, 755, 792, 733],
      '82301c 160805 000c0c 041119 280a07',
    ),
    (
      [1000, 1000, 1000, 1000, 1000],
      '05101c 020a12 020a12 060608 481210',
    ),
  ],
);

/// The smooth floor under the band, blue on the left and orange on the right.
final _floor = _Sheet(
  space: OMeshColorSpace.linear,
  ribs: const [
    _Rib(
      0,
      from: Offset(-0.005, 0.774),
      to: Offset(-0.005, 1.024),
      headings: [0.55, 0.3, 0],
      paces: (1.45, 1.34),
    ),
    _Rib(
      0.198,
      from: Offset(0.195, 0.878),
      to: Offset(0.195, 1.024),
      headings: [0.25, 0.1, 0],
      paces: (1.43, 1.37),
    ),
    _Rib(
      0.375,
      from: Offset(0.381, 0.893),
      to: Offset(0.381, 1.024),
      headings: [-0.15, -0.08, 0],
      paces: (1.44, 1.37),
    ),
    _Rib(
      0.511,
      from: Offset(0.519, 0.824),
      to: Offset(0.519, 1.024),
      headings: [-0.6, -0.3, 0],
      paces: (1.46, 1.33),
    ),
    _Rib(
      0.682,
      from: Offset(0.69, 0.737),
      to: Offset(0.69, 1.024),
      headings: [-0.15, 0, 0],
      paces: (1.46, 1.32),
    ),
    _Rib(
      1,
      from: Offset(1.006, 0.916),
      to: Offset(1.006, 1.024),
      headings: [0.6, 0.3, 0],
      paces: (1.48, 1.32),
    ),
  ],
  rows: const [
    // The glow under the rim.
    (
      [0, 0, 0, 0, 0, 0],
      '52b9d6 a0e4f6 9fcfe2 cbbbc5 febb89 fe7e53',
    ),
    // The fall into blue, plum and orange.
    (
      [235, 301, 344, 294, 155, 310],
      '078fb8 12a0c4 4a86ae 724356 f25e41 fe7348',
    ),
    (
      [527, 657, 626, 578, 444, 580],
      '014381 024e8b 203c68 63202c c73628 fd6d41',
    ),
    (
      [1000, 1000, 1000, 1000, 1000, 1000],
      '02407d 00407b 1e2b50 57171e 911f15 fc6a41',
    ),
  ],
);

/// The lower strands of the long band, red and orange, and the rim of light
/// under them. The first row lies under the last one of [_veil].
final _band = _Sheet(
  strands: true,
  ribs: const [
    _Rib(
      0,
      from: Offset(-0.002, 0.557),
      to: Offset(-0.002, 0.807),
      headings: [0.6, 0.5, 0.42],
      paces: (1.53, 1.46),
    ),
    _Rib(
      0.182,
      from: Offset(0.19, 0.715),
      to: Offset(0.19, 0.915),
      headings: [0.49, 0.42, 0.33, 0.28, 0.25],
      paces: (1.54, 1.45),
    ),
    _Rib(
      0.364,
      from: Offset(0.381, 0.773),
      to: Offset(0.381, 0.922),
      headings: [-0.08, -0.13, -0.16],
      paces: (1.52, 1.44),
    ),
    _Rib(
      0.503,
      from: Offset(0.524, 0.689),
      to: Offset(0.524, 0.867),
      headings: [-0.74, -0.68, -0.48],
      paces: (1.54, 1.41),
    ),
    _Rib(
      0.655,
      from: Offset(0.666, 0.556),
      to: Offset(0.666, 0.769),
      headings: [0.1, 0, -0.36],
      paces: (1.59, 1.39),
    ),
    _Rib(
      0.81,
      from: Offset(0.82, 0.691),
      to: Offset(0.82, 0.797),
      headings: [0.6, 0.56, 0.5],
      paces: (1.53, 1.45),
    ),
    _Rib(
      1,
      from: Offset(1.003, 0.827),
      to: Offset(1.003, 0.95),
      headings: [0.47, 0.5, 0.5],
      paces: (1.47, 1.52),
    ),
  ],
  rows: const [
    // Red hairs in the last of the blue.
    (
      [32, 58, 16, 16, 0, 0, 0],
      '2f62aa 121f40 703237 e17a5e ff8b5a fde4b9 fdb58d',
    ),
    (
      [64, 115, 68, 45, 35, 35, 38],
      '00234d 365276 957f7c f87f64 fea26d fef3cd feb591',
    ),
    (
      [150, 132, 105, 78, 50, 66, 54],
      '0e407c 192042 914b51 f25839 fb734b fdeac7 ffb791',
    ),
    (
      [216, 205, 152, 90, 65, 90, 70],
      '474980 554f70 ba5c5a fc6a48 fc8159 fff2d6 feb88f',
    ),
    // Red strands, orange and cream at the crest.
    (
      [238, 226, 166, 127, 80, 105, 87],
      '22204a 211f3c b75654 ef3e21 f96f4b fff9e1 fdb78d',
    ),
    (
      [285, 256, 206, 145, 144, 117, 104],
      '354271 693c54 df6e5e fd6440 ffe3c3 fffce6 fcb58b',
    ),
    (
      [336, 309, 231, 160, 202, 163, 122],
      '3c2530 731f25 d84438 e34326 f88a56 fdf3d6 fbb48a',
    ),
    (
      [390, 348, 330, 186, 303, 222, 200],
      '4a1925 9a3034 ee6350 ff8f62 fcc796 fdf6d6 fea87a',
    ),
    (
      [490, 409, 358, 212, 352, 275, 278],
      '7f2623 a43439 eba083 feab7b fbb185 fffce4 faa174',
    ),
    (
      [530, 430, 456, 300, 374, 315, 322],
      '5b232b 922627 d24232 e94829 f8b185 fcf3d7 fe9c71',
    ),
    // The pale lines along the lower edge.
    (
      [558, 466, 500, 384, 425, 345, 365],
      '802722 c3403b ee8b6e feaf85 fee8c9 fff9de fc9769',
    ),
    (
      [600, 509, 565, 421, 465, 455, 417],
      '6b1318 a62927 d8513b f97d55 faab76 fad7a6 fc9365',
    ),
    (
      [640, 592, 585, 439, 501, 510, 478],
      'ce3728 eb806e ea9e7c fa8c61 fcc99d fefce4 fb9062',
    ),
    (
      [704, 609, 619, 463, 531, 561, 557],
      'be3321 ce4b3e f7c8b4 ed7a50 f69263 f5c193 ff9667',
    ),
    (
      [733, 638, 644, 509, 546, 586, 600],
      'e08071 ed9080 ef846b fecba4 fd9963 fecba1 ff8e61',
    ),
    // The hairs above the rim.
    (
      [764, 668, 670, 536, 567, 615, 635],
      '972219 b6362a f4ac8d f39166 fa8b5c fdbb8e fe875c',
    ),
    (
      [838, 738, 731, 554, 606, 657, 678],
      '88c8d6 a8c8d5 e76150 feae7f f79e84 fea277 ff8258',
    ),
    (
      [862, 760, 770, 615, 640, 717, 722],
      '32405a 5c6484 c0b7c0 f57553 f6ada0 fc8f61 fe7e53',
    ),
    // The rim of light.
    (
      [889, 800, 806, 725, 687, 778, 765],
      'a0f8ff b4f4fa b5dbee c8aebc f3baac fc8c5e fe7b51',
    ),
    (
      [914, 814, 856, 795, 788, 838, 826],
      '4cb3d6 6cb4cc 98c2d4 daecf3 f9ccae fe885a fd7a4c',
    ),
    (
      [941, 842, 905, 861, 879, 899, 896],
      'b8fcff d8fcff b0ecf6 b4a6ad fdbf92 fe8556 fe7748',
    ),
    (
      [1000, 895, 970, 1000, 1000, 1000, 1000],
      '60c8e600 5cc0dc00 5799ba00 7b5c6b00 f5714e00 fe805000 fe734800',
    ),
  ],
);

/// The upper strands of the long band, blue and violet with hairs of red on
/// the left, orange and cream past the crest.
final _veil = _Sheet(
  strands: true,
  ribs: const [
    _Rib(
      0,
      from: Offset(-0.002, 0.412),
      to: Offset(-0.002, 0.59),
      headings: [0.6, 0.68, 0.6],
      paces: (1.52, 1.54),
    ),
    _Rib(
      0.18,
      from: Offset(0.19, 0.54),
      to: Offset(0.19, 0.74),
      headings: [0.45, 0.6, 0.6, 0.57, 0.46],
      paces: (1.55, 1.58),
    ),
    _Rib(
      0.36,
      from: Offset(0.381, 0.544),
      to: Offset(0.381, 0.777),
      headings: [-0.35, -0.1, -0.08],
      paces: (1.51, 1.55),
    ),
    _Rib(
      0.495,
      from: Offset(0.524, 0.474),
      to: Offset(0.524, 0.695),
      headings: [-0.5, -0.66, -0.74],
      paces: (1.32, 1.48),
    ),
    _Rib(
      0.655,
      from: Offset(0.708, 0.4),
      to: Offset(0.658, 0.563),
      headings: [0.6, 0.8, 0.85, 0.72, 0.38, 0],
      paces: (1.38, 1.53),
    ),
    _Rib(
      0.814,
      from: Offset(0.82, 0.577),
      to: Offset(0.82, 0.695),
      headings: [0.75, 0.62, 0.6],
      paces: (1.68, 1.47),
    ),
    _Rib(
      1,
      from: Offset(1.003, 0.76),
      to: Offset(1.003, 0.829),
      headings: [0.5, 0.42, 0.47],
      paces: (1.65, 1.5),
    ),
  ],
  rows: const [
    // The slope under the fold, clear on the left.
    (
      [0, 0, 0, 0, 0, 100, 180],
      '06213a00 00101700 00141f00 032e4f00 66506200 fbd09c00 f8b68200',
    ),
    (
      [75, 290, 635, 440, 232, 165, 218],
      '021b32 041626 08264a 0a3154 5f4c58 b0685a f5b683',
    ),
    (
      [145, 318, 665, 530, 310, 228, 300],
      '143157 291d2b 393d60 20395c a05b5d c8765c f8d7ac',
    ),
    // The hair that is red on the left of the dip.
    (
      [169, 334, 681, 565, 428, 290, 340],
      '132d54 402835 2a365a 333c5a c17062 ea9169 fae8c2',
    ),
    // A pale line over the crest.
    (
      [200, 347, 687, 579, 466, 318, 357],
      '0b3164 2d2434 34385a 3c3a54 e2957b fdb07c fbe2c8',
    ),
    (
      [240, 360, 693, 592, 543, 345, 375],
      '063166 1f1d2e 34375a 3a3248 d4694f f7ae7b fcedce',
    ),
    // The hair that glints at the bottom of the dip.
    (
      [306, 384, 703, 606, 592, 407, 410],
      '003871 241a28 e8606a 3c2e48 ff9b66 ffc38e fee5c5',
    ),
    (
      [335, 397, 712, 618, 630, 455, 425],
      '0a62a0 181925 663044 4a3046 bc5d49 f9b07d fedcb8',
    ),
    // The hair that glints on the climb to the crest.
    (
      [368, 412, 722, 628, 668, 511, 440],
      '0e6ba9 0d1624 2c283c 8c4649 ff8c62 ffc68f fed9ae',
    ),
    // Blue and teal strands, light beside dark.
    (
      [400, 500, 755, 643, 726, 545, 470],
      '022f6e 092035 2c344e 5b3744 bd5a46 fab980 fbcb99',
    ),
    (
      [432, 555, 789, 678, 760, 600, 507],
      '0a3f78 031832 233d5a 744b51 f9805e ffe9bf fac39b',
    ),
    (
      [493, 588, 803, 692, 800, 639, 555],
      '065d92 032a47 23334e 3e445a db704b fef7da ffcaad',
    ),
    (
      [585, 652, 832, 740, 828, 720, 700],
      '223b68 0f4367 40354f 534255 ee9479 f5c091 feccaa',
    ),
    // Violet and grey strands.
    (
      [651, 706, 879, 775, 849, 753, 750],
      '131b35 081b46 474052 724a57 f6a883 ffe1ba fecaa7',
    ),
    (
      [693, 754, 891, 790, 901, 771, 781],
      '03122b 31273a 34364e 6d3a49 dc6f52 f5d3a9 ffc5a2',
    ),
    (
      [730, 775, 905, 839, 918, 800, 844],
      '0f3360 12192c 344566 9c555c f47f4f fee7c5 febb94',
    ),
    (
      [760, 851, 920, 855, 932, 825, 875],
      '0e214c 2d496c 4b465b 5b5e68 fa9862 faeed3 fcb78f',
    ),
    (
      [812, 884, 944, 921, 950, 849, 906],
      '0a4982 0f1b33 5c6270 c68270 feb688 fefdee fbb78d',
    ),
    (
      [848, 900, 956, 941, 981, 949, 969],
      '102557 36213f 5c5968 a85f5a ef5e35 f7c997 fab58b',
    ),
    (
      [866, 944, 1000, 1000, 1000, 1000, 1000],
      '2f62aa 121f40 703237 e17a5e ff8b5a fde4b9 fdb58d',
    ),
  ],
);

/// The swirl: strands that come down from the top, turn around the eye and
/// climb to the crest.
final _swirl = _Sheet(
  strands: true,
  seam: 3,
  ribs: const [
    _Rib(
      0,
      from: Offset(0.536, -0.006),
      to: Offset(0.345, -0.006),
      headings: [2.2, 2.15, 1.95],
      paces: (0.77, 0.8),
    ),
    _Rib(
      0.35,
      from: Offset(0.442, 0.232),
      to: Offset(0.286, 0.265),
      headings: [1.75, 1.62, 1.6, 1.6, 1.7],
      paces: (0.57, 1.75),
    ),
    _Rib(
      0.74,
      from: Offset(0.536, 0.307),
      to: Offset(0.528, 0.537),
      headings: [0.05, -0.05, -0.12, -0.3, -0.5],
      paces: (0.56, 1.9),
    ),
    _Rib(
      1,
      from: Offset(0.678, 0.282),
      to: Offset(0.678, 0.44),
      headings: [-0.12, -0.05, -0.02, 0.05, 0.35],
      paces: (0.73, 0.8),
    ),
  ],
  rows: const [
    // The dark blue edge.
    (
      [0, 20, 0, 0],
      '0b223a00 4a161200 000c0c00 01131900',
    ),
    (
      [112, 160, 103, 150],
      '063556 48262b 04203c 002745',
    ),
    (
      [190, 210, 170, 240],
      '072c51 45394a 091b2f 1e2b41',
    ),
    (
      [225, 277, 240, 300],
      '0f274c 395372 1d1f35 313751',
    ),
    // Teal and rust lines around the bend.
    (
      [262, 295, 300, 340],
      '1a2642 2e476a 1b3452 673c4e',
    ),
    (
      [290, 311, 351, 365],
      '2f2532 2f5175 314865 a44347',
    ),
    (
      [315, 329, 358, 395],
      '3e222a 1f4f73 2d4562 cf574f',
    ),
    (
      [340, 341, 370, 417],
      '3a222a 205678 604a54 894247',
    ),
    (
      [365, 366, 385, 434],
      '3d1f2a 164c69 36456a b5534f',
    ),
    (
      [390, 401, 398, 457],
      '421d21 50505f 50485c e47162',
    ),
    (
      [420, 425, 430, 490],
      '441a1a 2a4d6d 1f4165 c2514d',
    ),
    // The wide blue side of the bend, dying away outwards.
    (
      [470, 468, 500, 570],
      '3a1a20 084672 0c4266 9b474f',
    ),
    (
      [560, 530, 600, 640],
      '26182a 002e52 083154 763640',
    ),
    // Two dark arcs under the crest.
    (
      [690, 670, 665, 695],
      '39100a 01223c 02253f 3a374b',
    ),
    (
      [776, 780, 707, 790],
      '200b09 00182a 052b4c 484558',
    ),
    (
      [860, 890, 819, 885],
      '1f0b0480 01131f70 01233e 4c4255',
    ),
    (
      [1000, 1000, 960, 1000],
      '220b1300 01101800 022c4600 95575c00',
    ),
  ],
);

/// The strands of the swirl past the crest, where they open into a fan. The
/// first rib stands on the last rib of [_swirl].
final _fan = _Sheet(
  strands: true,
  seam: 0,
  ribs: const [
    _Rib(
      0,
      from: Offset(0.678, 0.282),
      to: Offset(0.678, 0.44),
      headings: [-0.12, -0.05, -0.02, 0.05, 0.35],
      paces: (0.92, 0.1),
    ),
    _Rib(
      0.25,
      from: Offset(0.845, 0.318),
      to: Offset(0.69, 0.452),
      headings: [0.42, 0.4, 0.36, 0.38, 0.52, 0.85, 0.95, 0.86, 0.8],
      paces: (0.7, 0.28),
    ),
    _Rib(
      0.42,
      from: Offset(0.896, 0.358),
      to: Offset(0.736, 0.544),
      headings: [0.5, 0.5, 0.51, 0.64, 0.82, 0.95, 1.08, 1.22, 1.4, 1.1, 0.88],
      paces: (0.5, 0.8),
    ),
    _Rib(
      0.62,
      from: Offset(0.93, 0.38),
      to: Offset(0.832, 0.647),
      headings: [
        0.52,
        0.52,
        0.52,
        0.62,
        0.79,
        0.83,
        0.87,
        0.85,
        0.76,
        0.68,
        0.64,
      ],
      paces: (0.3, 0.78),
    ),
    _Rib(
      1,
      from: Offset(1.003, 0.472),
      to: Offset(1.003, 0.792),
      headings: [0.68, 0.62, 0.64, 0.64, 0.6, 0.58],
      paces: (0.36, 0.7),
    ),
  ],
  rows: const [
    // The dark blue edge.
    (
      [0, 10, 20, 45, 16],
      '01131900 0b151c00 1c101200 2b0e0f00 431c1e00',
    ),
    (
      [150, 165, 110, 125, 50],
      '002745 103650 1a2c42 27394b 45313a',
    ),
    (
      [240, 225, 158, 160, 80],
      '1e2b41 484053 4f4455 3f3c49 614744',
    ),
    // Thin red and blue strands along the edge.
    (
      [300, 262, 178, 186, 98],
      '313751 3f5069 91494a b14f4d bd5448',
    ),
    (
      [340, 290, 208, 206, 112],
      '673c4e 5b4860 8a464c c04942 e6573f',
    ),
    (
      [365, 324, 238, 235, 138],
      'a44347 895d67 c65a56 fe6c4a fd5c3b',
    ),
    (
      [395, 348, 268, 285, 196],
      'cf574f cc594f e3654e ff744c fd7348',
    ),
    (
      [406, 362, 290, 315, 250],
      'ab4d4c de5d4e d0604e fa643f f5583a',
    ),
    (
      [417, 395, 330, 345, 400],
      '894247 fe8359 fe7b57 ff8157 fbc290',
    ),
    // The folds, red beside cream.
    (
      [434, 437, 355, 404, 474],
      'b5534f ee5f4b de5742 ed5a42 f86f45',
    ),
    (
      [445, 448, 392, 496, 600],
      'cb6158 eb6d53 fe7a4b f77b4e fceeca',
    ),
    (
      [457, 457, 417, 522, 632],
      'e47162 dc684c f15d44 c15042 f8b77c',
    ),
    (
      [472, 470, 457, 547, 660],
      'd56359 fb8a6c ff9464 ed6142 fad097',
    ),
    (
      [490, 490, 474, 604, 715],
      'c2514d fa6f50 ff8152 ffaa6c ffebc4',
    ),
    // The smooth hollow of the fold.
    (
      [510, 536, 560, 649, 787],
      'bc4f4e e95b45 f55d3f f97f4b fdeccb',
    ),
    (
      [535, 560, 735, 780, 843],
      'ab4b4f f26042 ea6044 fdb47e fde8c6',
    ),
    (
      [570, 578, 795, 865, 860],
      '9b474f fc6f45 f8764b fee1b6 fef5db',
    ),
    // The bright lip, which opens into the hot spot.
    (
      [605, 597, 839, 915, 881],
      '883e47 fe7b4a fc7a44 fefde5 fffde8',
    ),
    (
      [640, 680, 858, 930, 915],
      '763640 cf5442 e4825f fbcfa1 fcedce',
    ),
    // Two dark arcs under it.
    (
      [695, 767, 877, 947, 947],
      '3a374b 744548 b47462 fbb27a f5b885',
    ),
    (
      [790, 872, 904, 966, 970],
      '484558 9a5b5f fc8c65 fcba86 faeac5',
    ),
    (
      [885, 928, 938, 977, 980],
      '4c4255 75525a ce6c50 fbb27a fdf3d8',
    ),
    (
      [888, 958, 960, 986, 989],
      '4d4355 85555b f3936a ffc38e fee0b9',
    ),
    (
      [1000, 1000, 1000, 1000, 1000],
      '95575c00 ac625f00 f0946f00 feb88500 f9ca9700',
    ),
  ],
);

/// The red smoke in the top left corner and the blue wisps along its edge.
final _smoke = _Sheet(
  ribs: const [
    _Rib(
      0,
      from: Offset(-0.005, 0.086),
      to: Offset(-0.005, 0.302),
      headings: [0.5, 0.5, 0.4],
      paces: (0.63, 0.62),
    ),
    _Rib(
      0.395,
      from: Offset(0.175, 0.14),
      to: Offset(0.175, 0.42),
      headings: [0, 0, 0],
      paces: (0.43, 0.84),
    ),
    _Rib(
      0.623,
      from: Offset(0.2, 0.145),
      to: Offset(0.305, 0.305),
      headings: [-0.55, -0.85, -1.2],
      paces: (0.4, 0.8),
    ),
    _Rib(
      1,
      from: Offset(0.28, -0.006),
      to: Offset(0.398, -0.006),
      headings: [-1.4, -1.3, -1.25],
      paces: (0.45, 0.81),
    ),
  ],
  rows: const [
    (
      [215, 240, 250, 90],
      '0c070000 14070200 18090300 06060500',
    ),
    (
      [275, 362, 335, 230],
      '280b04 220b04 240905 2f1012',
    ),
    // The fine line in the smoke.
    (
      [420, 440, 425, 375],
      '290b07 1e0a03 2a0a03 410f08',
    ),
    (
      [475, 500, 485, 465],
      '1a0a03 140701 180a06 47150e',
    ),
    // The blue line along the bowl.
    (
      [600, 585, 531, 545],
      '0e0600 071522 0b2c4c 240d16',
    ),
    (
      [690, 650, 587, 670],
      '070706 05090c 08101a 1b0905',
    ),
    (
      [790, 800, 790, 770],
      '060806 030a0a 010a0d 1d0905',
    ),
    // A thin blue wisp beside it.
    (
      [860, 970, 877, 850],
      '060806 020a0b 052036 230f15',
    ),
    (
      [1000, 1000, 960, 950],
      '04060200 010a0900 000e1500 2a0b0800',
    ),
  ],
);
