import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const opalGrain = OMeshGrain(
  amount: 0.033,
  scatter: 1.5,
  shadows: 0.35,
  midtones: 1,
  highlights: 0.7,
);

final GalleryEntry opalEntry = stillLayers(
  'Opal',
  'Eight sheets of satin overlap down the picture, their rows following the '
      'wave; two of them carry the fine lines.',
  (k) {
    final swell = k[0];
    final lines = k[1];
    return [
      _sheet(_ground, 10, swell),
      _sheet(
        _crown,
        6,
        swell,
        hem: _Hem.bottom,
        hemWidth: _crownHem,
        taut: true,
      ),
      _sheet(
        _comb(_upperFan, 6, lines),
        6,
        swell,
        hem: _Hem.within,
        fadeLeft: true,
      ),
      _sheet(
        _crest,
        9,
        swell,
        hem: _Hem.top,
        hemWidth: _crestHem,
        space: OMeshColorSpace.linear,
      ),
      _sheet(
        _feathers,
        4,
        swell,
        hem: _Hem.within,
        fadeLeft: true,
        fadeRight: true,
        space: OMeshColorSpace.linear,
      ),
      _sheet(_hollow, 7, swell, clearRow: 4, round: true),
      _sheet(
        _comb(_lowerFan, 5, lines, last: 10),
        5,
        swell,
        hem: _Hem.within,
        fadeRight: true,
        taut: true,
      ),
      _sheet(_flare, 7, swell, hem: _Hem.soft, fadeLeft: true),
    ];
  },
  knobs: const [
    Knob('Swell', 0, min: -1),
    Knob('Fine lines', 1, min: 0.35, max: 1.5),
  ],
);

/// A vertex of a sheet: x, y and its color as 0xRRGGBB.
typedef _Dot = (double, double, int);

/// How a sheet ends over the sheets below it.
enum _Hem {
  /// All of it is opaque.
  none,

  /// One more thin row past the first one fades out: a crisp upper edge.
  top,

  /// One more thin row past the last one fades out: a crisp lower edge.
  bottom,

  /// The first row is transparent.
  soft,

  /// The first and the last row are transparent.
  within,
}

/// The width of a crisp edge.
double _crisp(double x) => 0.0022;

/// The lower edge of the crown: a glow at the left, crisp at the right.
double _crownHem(double x) => lerpD(0.02, 0.003, smooth((x - 0.42) / 0.2));

/// The upper edge of the crest: wide and soft at the left, crisp in the middle
/// and a short glow at the right.
double _crestHem(double x) =>
    lerpD(0.05, 0.0025, smooth(x / 0.34)) + 0.02 * smooth((x - 0.54) / 0.16);

Color _ink(int rgb) => C(0xff000000 | rgb);

/// Lifts and lowers the waves. The top and bottom of the picture stay put.
Offset _wave(double x, double y, double swell) {
  final hold = math.sin(math.pi * y.clamp(0.0, 1.0));
  return Offset(x, y + 0.055 * swell * hold * math.sin(tau * (x + 0.12)));
}

/// Sets how far the lines of a fan stand out from the satin around them, from
/// its second row up to, but not including, row [last]: 0 blends them into it,
/// 1 keeps [dots] as they are, more adds contrast.
List<_Dot> _comb(List<_Dot> dots, int width, double contrast, {int? last}) {
  final rows = last ?? dots.length ~/ width - 1;
  Color own(int row, int c) => _ink(dots[row * width + c].$3);

  /// The mean color of the rows near [row]. A row counts for the height it
  /// fills, so a hair-thin line adds little.
  Color satin(int row, int c) {
    var red = 0.0;
    var green = 0.0;
    var blue = 0.0;
    var sum = 0.0;
    for (var r = math.max(0, row - 5); r <= math.min(rows, row + 5); r++) {
      double y(int i) => dots[i.clamp(0, rows) * width + c].$2;
      final weight = (y(r + 1) - y(r - 1)) * bell(y(r) - y(row), 0.012);
      final color = own(r, c);
      red += color.r * weight;
      green += color.g * weight;
      blue += color.b * weight;
      sum += weight;
    }
    return Color.from(
      alpha: 1,
      red: red / sum,
      green: green / sum,
      blue: blue / sum,
    );
  }

  double push(double from, double to) =>
      lerpD(from, to, contrast).clamp(0.0, 1.0);

  return [
    for (var i = 0; i < dots.length; i++)
      if (i < width || i ~/ width >= rows)
        dots[i]
      else
        () {
          final (x, y, _) = dots[i];
          final to = own(i ~/ width, i % width);
          final from = satin(i ~/ width, i % width);
          final color = Color.from(
            alpha: 1,
            red: push(from.r, to.r),
            green: push(from.g, to.g),
            blue: push(from.b, to.b),
          );
          return (x, y, color.toARGB32() & 0xffffff);
        }(),
  ];
}

/// A mesh of [dots], [width] to a row.
///
/// Rows are smooth curves through their dots and columns are straight from
/// row to row. [hem] sets how the sheet ends at the top and the bottom;
/// [fadeLeft] and [fadeRight] make the outermost column transparent. With
/// [round] on, columns are smooth curves too, and with [taut] on, the ends of a
/// row do not carry on its bend. Earlier rows lie on top of later
/// ones where they overlap, and the row [clearRow] is transparent, which gives
/// the rows before it a soft edge over the rest. [space] is the color space the
/// colors blend in.
OMeshRect _sheet(
  List<_Dot> dots,
  int width,
  double swell, {
  _Hem hem = _Hem.none,
  double Function(double x) hemWidth = _crisp,
  bool fadeLeft = false,
  bool fadeRight = false,
  bool round = false,
  bool taut = false,
  int? clearRow,
  OMeshColorSpace space = OMeshColorSpace.oklab,
}) {
  final rows = [
    for (var i = 0; i < dots.length; i += width)
      [for (final d in dots.sublist(i, i + width)) _wave(d.$1, d.$2, swell)],
  ];
  final colors = [
    for (var i = 0; i < dots.length; i += width)
      [
        for (var c = 0; c < width; c++)
          fade(
            _ink(dots[i + c].$3),
            (fadeLeft && c == 0) || (fadeRight && c == width - 1) ? 0 : 1,
          ),
      ],
  ];

  /// The row just past [edge], on the side away from [inner].
  List<Offset> past(List<Offset> edge, List<Offset> inner) => [
        for (var c = 0; c < width; c++)
          edge[c] +
              (edge[c] - inner[c]) /
                  (edge[c] - inner[c]).distance *
                  hemWidth(edge[c].dx),
      ];
  List<Color> clear(List<Color> row) => [for (final c in row) fade(c, 0)];
  if (hem == _Hem.top) {
    rows.insert(0, past(rows[0], rows[1]));
    colors.insert(0, clear(colors[0]));
  } else if (hem == _Hem.bottom) {
    rows.add(past(rows.last, rows[rows.length - 2]));
    colors.add(clear(colors.last));
  }

  if (hem == _Hem.soft || hem == _Hem.within) {
    colors.first = clear(colors.first);
  }
  if (hem == _Hem.within) colors.last = clear(colors.last);
  if (clearRow != null) colors[clearRow] = clear(colors[clearRow]);

  OVertex at(Offset p) => OVertex(p.dx, p.dy);

  return OMeshRect(
    width: width,
    height: rows.length,
    colorSpace: space,
    vertices: [
      for (var r = 0; r < rows.length; r++)
        for (var c = 0; c < width; c++)
          () {
            final row = rows[r];
            final p = row[c];
            final along = _along(row, c, taut: taut);
            final column = [for (final row in rows) row[c]];
            final down = round ? _along(column, r) : null;

            OVertex toward(Offset next, double side) => at(
                  p +
                      (down == null
                          ? (next - p) / 3
                          : _reach(down * side, next - p)),
                );
            return BezierOVertex(
              p.dx,
              p.dy,
              north: r == 0 ? null : toward(rows[r - 1][c], -1),
              east:
                  c == width - 1 ? null : at(p + _reach(along, row[c + 1] - p)),
              south: r == rows.length - 1 ? null : toward(rows[r + 1][c], 1),
              west: c == 0 ? null : at(p + _reach(-along, row[c - 1] - p)),
            );
          }(),
    ],
    colors: [for (final row in colors) ...row],
  );
}

/// The handle that leaves a dot along [direction], a unit vector, and draws a
/// round arc to the dot [step] away.
Offset _reach(Offset direction, Offset step) {
  final length = step.distance;
  final lean = (direction.dx * step.dx + direction.dy * step.dy) / length;
  return direction * (length * 2 / 3 / (1 + math.max(lean, 0)));
}

/// The direction of a line of dots, [row], at its dot [c].
///
/// Inside, it leans toward the nearer neighbor. At an end, it carries on the
/// bend of the line, or with [taut] on heads straight for its neighbor.
Offset _along(List<Offset> row, int c, {bool taut = false}) {
  if (c > 0 && c < row.length - 1) {
    final before = row[c] - row[c - 1];
    final after = row[c + 1] - row[c];
    final a = before.distance;
    final b = after.distance;
    return (before / a * b + after / b * a) / (a + b);
  }
  final step = c == 0 ? row[1] - row[0] : row[c] - row[c - 1];
  final straight = step / step.distance;
  if (taut) return straight;
  return straight * 2 - _along(row, c == 0 ? 1 : c - 1);
}

/// The ground: the deep blue channel, the orange edge under it and the
/// powder blue slope.
const _ground = <_Dot>[
  (-0.005, -0.03, 0xd5bfbb),
  (0.076, -0.03, 0xd6347a),
  (0.1, -0.03, 0x8a3084),
  (0.128, -0.03, 0x0c3480),
  (0.335, -0.035, 0x00a2d0),
  (0.55, 0.13, 0x1483b8),
  (0.8, 0.262, 0x0a80bc),
  (0.875, 0.262, 0xdcd0ce),
  (0.94, 0.25, 0xd49abc),
  (1.03, 0.245, 0x2a5fae),
  //
  (-0.005, 0.03, 0xcfc6c3),
  (0.09, 0.043, 0xc23c7c),
  (0.14, 0.06, 0x242c7c),
  (0.23, 0.0965, 0x022a70),
  (0.365, 0.105, 0x00265e),
  (0.53, 0.245, 0x00246a),
  (0.79, 0.297, 0x1a8abc),
  (0.868, 0.293, 0xccc2c6),
  (0.932, 0.286, 0xc884ae),
  (1.03, 0.286, 0x3a5cac),
  //
  (-0.01, 0.085, 0xccc9c7),
  (0.1, 0.095, 0xd85078),
  (0.203, 0.118, 0x6c2a7c),
  (0.276, 0.144, 0x14226a),
  (0.374, 0.2155, 0x022266),
  (0.55, 0.347, 0x001e60),
  (0.755, 0.341, 0x0068b0),
  (0.833, 0.336, 0x9cb4c6),
  (0.925, 0.324, 0xb27cae),
  (1.03, 0.331, 0x2a66b0),
  //
  (-0.03, 0.108, 0xccd0d6),
  (0.108, 0.137, 0xea7a6c),
  (0.172, 0.146, 0xbc2058),
  (0.262, 0.1615, 0x8c1048),
  (0.3635, 0.226, 0x8c0a40),
  (0.547, 0.366, 0x801848),
  (0.72, 0.363, 0x021c5a),
  (0.83, 0.355, 0x01286a),
  (0.93, 0.338, 0x08306e),
  (1.03, 0.348, 0x2a62a8),
  //
  (-0.03, 0.122, 0xccd3df),
  (0.09, 0.15, 0xe4ae94),
  (0.163, 0.1585, 0xf06c3c),
  (0.253, 0.1765, 0xf0702a),
  (0.352, 0.2385, 0xda622c),
  (0.536, 0.38, 0xb03e5c),
  (0.685, 0.419, 0x3e1c60),
  (0.84, 0.4, 0x012362),
  (0.93, 0.375, 0x002c6f),
  (1.03, 0.395, 0x003883),
  //
  (-0.03, 0.137, 0xc7d2e0),
  (0.08, 0.168, 0xced2e2),
  (0.155, 0.183, 0xd2d3dc),
  (0.24, 0.2035, 0xced4d6),
  (0.328, 0.269, 0xc4c6c6),
  (0.508, 0.418, 0x808cb4),
  (0.665, 0.4375, 0x642c68),
  (0.86, 0.46, 0x001c5b),
  (0.94, 0.47, 0x001d55),
  (1.03, 0.47, 0x012060),
  //
  (-0.03, 0.178, 0x7a68b0),
  (0.07, 0.198, 0x7a7cb8),
  (0.15, 0.218, 0x7091bc),
  (0.235, 0.268, 0x85a2c2),
  (0.315, 0.355, 0x6699c0),
  (0.48, 0.45, 0x1f8fc1),
  (0.68, 0.468, 0x586098),
  (0.86, 0.52, 0x0a256f),
  (0.948, 0.515, 0x021c5a),
  (1.02, 0.52, 0x44083a),
  //
  (-0.03, 0.265, 0x0b75ab),
  (0.07, 0.275, 0x057cb4),
  (0.16, 0.325, 0x4292bf),
  (0.25, 0.395, 0x2891bf),
  (0.33, 0.45, 0x138fc1),
  (0.46, 0.4725, 0x198fc4),
  (0.68, 0.52, 0x1a74b0),
  (0.86, 0.57, 0x033284),
  (0.94, 0.58, 0x01438e),
  (1.03, 0.6, 0x3a3979),
  //
  (-0.03, 0.345, 0xb4c0ce),
  (0.07, 0.37, 0xb2bdcb),
  (0.14, 0.42, 0xb0bbca),
  (0.21, 0.47, 0xaebaca),
  (0.28, 0.505, 0xb0bccd),
  (0.42, 0.5235, 0xa2b6cb),
  (0.575, 0.532, 0x1a80b4),
  (0.85, 0.62, 0x003b86),
  (0.94, 0.65, 0x016096),
  (1.03, 0.67, 0x6f7f93),
  //
  (-0.03, 0.6, 0x8eb4c8),
  (0.07, 0.645, 0x8eb1c8),
  (0.17, 0.655, 0x8eb0c8),
  (0.28, 0.64, 0x92aec8),
  (0.4, 0.588, 0x74a4c4),
  (0.505, 0.559, 0x006cae),
  (0.66, 0.64, 0x0a4a98),
  (0.85, 0.755, 0x005294),
  (0.94, 0.775, 0x2a7c9c),
  (1.03, 0.785, 0x9088a8),
];

/// The top right: dark folds in the corner, a pale sweep over a blue pocket and
/// the bright rim that ends the sheet.
const _crown = <_Dot>[
  (0.875, -0.034, 0x0c5a92),
  (0.902, -0.03, 0x6a2058),
  (0.938, -0.012, 0x7a2050),
  (0.972, -0.014, 0x3a2460),
  (1, -0.014, 0x012c70),
  (1.035, -0.006, 0x024898),
  //
  (0.858, -0.032, 0x0a5c98),
  (0.884, 0.004, 0x005c98),
  (0.923, 0.0305, 0x005890),
  (0.96, 0.037, 0x025088),
  (0.992, 0.047, 0x04407a),
  (1.035, 0.0645, 0x0a4680),
  //
  (0.846, -0.032, 0x1c4a80),
  (0.877, 0.0145, 0x2c3c70),
  (0.92, 0.0455, 0x583254),
  (0.957, 0.0555, 0x2c3c6c),
  (0.991, 0.0635, 0x5a3050),
  (1.035, 0.0755, 0x44365e),
  //
  (0.832, -0.032, 0x0a60a0),
  (0.868, 0.022, 0x0662a2),
  (0.915, 0.0585, 0x04569a),
  (0.955, 0.0675, 0x045092),
  (0.99, 0.0755, 0x024c90),
  (1.035, 0.086, 0x045698),
  //
  (0.775, -0.032, 0x018dc5),
  (0.835, 0.04, 0x007ebc),
  (0.89, 0.084, 0x006ab2),
  (0.925, 0.1015, 0x0064b0),
  (0.965, 0.112, 0x005cac),
  (1.035, 0.1185, 0x0056a8),
  //
  (0.72, -0.032, 0x5ca8d0),
  (0.785, 0.044, 0x4ea2ca),
  (0.855, 0.0975, 0x96b4c8),
  (0.918, 0.119, 0xd2d0cf),
  (0.965, 0.126, 0xdcd4cc),
  (1.035, 0.1315, 0xdccfc8),
  //
  (0.665, -0.032, 0x8c9ed0),
  (0.672, 0.072, 0x3a92ca),
  (0.7, 0.108, 0x0480c2),
  (0.832, 0.184, 0x0484c0),
  (0.93, 0.242, 0xccc0ca),
  (1.008, 0.215, 0xd8bcb8),
  //
  (0.625, -0.032, 0xa892c8),
  (0.642, 0.066, 0x988ec8),
  (0.61, 0.155, 0x0a66b8),
  (0.728, 0.2595, 0x003a94),
  (0.876, 0.2585, 0x0072b0),
  (1.008, 0.2475, 0xd0b8ba),
  //
  (0.57, -0.032, 0xd480ae),
  (0.585, 0.085, 0xc890be),
  (0.5935, 0.1905, 0xae2c72),
  (0.705, 0.2665, 0xa42a6c),
  (0.905, 0.2635, 0x0c6cae),
  (1.008, 0.2545, 0xc4a6b8),
  //
  (0.51, -0.032, 0xdfb9b6),
  (0.52, 0.112, 0xe89c84),
  (0.5755, 0.203, 0xea5452),
  (0.7025, 0.2735, 0xf0645c),
  (0.905, 0.2665, 0x3a5cac),
  (1.008, 0.2595, 0x7c90c4),
  //
  (0.41, -0.032, 0xcaceda),
  (0.499, 0.12, 0xccccc6),
  (0.565, 0.2075, 0xecd0b4),
  (0.7, 0.279, 0xe8bcb8),
  (0.905, 0.269, 0x3a66b0),
  (1.008, 0.2635, 0x1468b0),
  //
  (0.362, -0.032, 0x0fa0cc),
  (0.49, 0.128, 0x2a90c0),
  (0.5595, 0.2115, 0x2a78b8),
  (0.6975, 0.286, 0x186cb4),
  (0.905, 0.2725, 0x2268b0),
  (1.008, 0.2685, 0x0858a6),
];

/// The upper fan: fine lines that open from left to right, red at the crown
/// and blue down the slope, then a blue band with two bright threads.
const _upperFan = <_Dot>[
  (0.44, 0.505, 0x97aec9),
  (0.57, 0.4665, 0x5585a7),
  (0.68, 0.4395, 0x55406a),
  (0.77, 0.4475, 0x4a2458),
  (0.9, 0.52, 0x041c5c),
  (1.012, 0.574, 0x10205e),
  //
  (0.44, 0.5085, 0xa2b2cb),
  (0.57, 0.4705, 0x8088b0),
  (0.68, 0.4455, 0xa8446c),
  (0.77, 0.4555, 0x8c3058),
  (0.9, 0.531, 0x06246a),
  (1.012, 0.581, 0x18286a),
  //
  (0.44, 0.511, 0x98aeca),
  (0.57, 0.4745, 0x5a93b8),
  (0.68, 0.4525, 0x6a4878),
  (0.77, 0.4645, 0x4a2a66),
  (0.9, 0.54, 0x00286e),
  (1.012, 0.587, 0x1c2e70),
  //
  (0.44, 0.5135, 0xa3b5c8),
  (0.57, 0.478, 0x7a94ba),
  (0.68, 0.458, 0xb05c80),
  (0.77, 0.471, 0x70386e),
  (0.9, 0.5465, 0x063078),
  (1.012, 0.5925, 0x2c4480),
  //
  (0.44, 0.5155, 0x90abc8),
  (0.57, 0.4802, 0x4a8dbd),
  (0.68, 0.4605, 0x5c4a80),
  (0.77, 0.474, 0x3a2a6c),
  (0.9, 0.5495, 0x002c7a),
  (1.012, 0.595, 0x24407e),
  //
  (0.44, 0.5185, 0xa5b6c9),
  (0.57, 0.4845, 0x7a90b8),
  (0.68, 0.4647, 0xb86070),
  (0.77, 0.48, 0x743862),
  (0.9, 0.555, 0x003684),
  (1.012, 0.601, 0x345490),
  //
  (0.44, 0.5205, 0x8aabc9),
  (0.57, 0.4865, 0x2a84b8),
  (0.68, 0.4675, 0x46609a),
  (0.77, 0.483, 0x34307a),
  (0.9, 0.558, 0x00327e),
  (1.012, 0.604, 0x2c5290),
  //
  (0.44, 0.5245, 0x90b0cc),
  (0.57, 0.4925, 0x6a90b8),
  (0.68, 0.4812, 0x8c6494),
  (0.77, 0.5065, 0x443a82),
  (0.9, 0.586, 0x064692),
  (1.012, 0.63, 0x4a749f),
  //
  (0.44, 0.526, 0x84a9c7),
  (0.57, 0.494, 0x2484b6),
  (0.68, 0.4836, 0x3c5e94),
  (0.77, 0.5095, 0x2e367f),
  (0.9, 0.589, 0x024490),
  (1.012, 0.633, 0x3a6a9c),
  //
  (0.44, 0.533, 0x84abc9),
  (0.57, 0.503, 0x4a8cbc),
  (0.68, 0.508, 0x68629c),
  (0.77, 0.5495, 0x323a88),
  (0.9, 0.62, 0x06549c),
  (1.012, 0.656, 0x6c84a8),
  //
  (0.44, 0.535, 0x60a0c4),
  (0.57, 0.505, 0x1080b8),
  (0.68, 0.5105, 0x3a5894),
  (0.77, 0.5525, 0x243884),
  (0.9, 0.623, 0x00509a),
  (1.012, 0.659, 0x587ea6),
  //
  (0.44, 0.5425, 0x6a9cc2),
  (0.57, 0.52, 0x5a88b0),
  (0.68, 0.5413, 0xb4687c),
  (0.77, 0.5965, 0xa04e6a),
  (0.9, 0.67, 0x1c5e94),
  (1.012, 0.686, 0xc49088),
  //
  (0.44, 0.546, 0x2a8cba),
  (0.57, 0.5255, 0x0a70a8),
  (0.68, 0.5492, 0x2c648e),
  (0.77, 0.6045, 0x0a4c8e),
  (0.9, 0.677, 0x0a5a84),
  (1.012, 0.6925, 0x4a6878),
  //
  (0.44, 0.5475, 0x1082b6),
  (0.57, 0.5288, 0x0064a8),
  (0.68, 0.5565, 0x01509a),
  (0.77, 0.6165, 0x004394),
  (0.9, 0.6835, 0x026aa2),
  (1.012, 0.6975, 0x4a80a0),
  //
  (0.44, 0.5495, 0x0a7cb2),
  (0.57, 0.5325, 0x4a80b2),
  (0.68, 0.5675, 0xa065a2),
  (0.77, 0.6285, 0x995090),
  (0.9, 0.69, 0x5a74a0),
  (1.012, 0.7045, 0xd08880),
  //
  (0.44, 0.551, 0x0a78b0),
  (0.57, 0.5348, 0x0e66a2),
  (0.68, 0.5715, 0x184a88),
  (0.77, 0.6325, 0x203b82),
  (0.9, 0.6935, 0x2a6498),
  (1.012, 0.7085, 0x8a7078),
  //
  (0.44, 0.5525, 0x0476b0),
  (0.57, 0.5372, 0x3070b0),
  (0.68, 0.5752, 0x7a68ae),
  (0.77, 0.6358, 0x80549e),
  (0.9, 0.697, 0x7a74a0),
  (1.012, 0.713, 0xcc867e),
  //
  (0.44, 0.557, 0x0074ae),
  (0.57, 0.5435, 0x0062a6),
  (0.68, 0.582, 0x0754a6),
  (0.77, 0.643, 0x014191),
  (0.9, 0.704, 0x006ca0),
  (1.012, 0.7195, 0xa88a9c),
];

/// The white crest, the lilac face under it and the blue body on the right.
const _crest = <_Dot>[
  (-0.03, 0.598, 0xd0d4d8),
  (0.23, 0.628, 0xccdadd),
  (0.38, 0.578, 0xccd6dc),
  (0.5, 0.5485, 0xc4c8da),
  (0.613, 0.566, 0xbc90bc),
  (0.705, 0.618, 0xa04e9c),
  (0.785, 0.7, 0x054297),
  (0.9, 0.735, 0x016aa4),
  (1.02, 0.735, 0xa8a4ba),
  //
  (-0.03, 0.66, 0x9ea4c6),
  (0.23, 0.655, 0xa8b0cb),
  (0.38, 0.612, 0xafbece),
  (0.5, 0.592, 0xc3c6cd),
  (0.612, 0.63, 0xcba8c1),
  (0.695, 0.675, 0xcf5aa3),
  (0.79, 0.745, 0x014296),
  (0.9, 0.77, 0x006b9b),
  (1.02, 0.775, 0x8aa0b4),
  //
  (-0.03, 0.69, 0xa4becf),
  (0.23, 0.682, 0x76aeca),
  (0.38, 0.64, 0x058dc0),
  (0.46, 0.651, 0x0b90bd),
  (0.555, 0.672, 0xaca4b4),
  (0.685, 0.745, 0xea5286),
  (0.8, 0.78, 0x163789),
  (0.9, 0.795, 0x01558f),
  (1.03, 0.805, 0x036f9e),
  //
  (-0.03, 0.8, 0x5e9bc0),
  (0.23, 0.74, 0x2a84b6),
  (0.38, 0.775, 0x8a9cb0),
  (0.5, 0.85, 0xc0c2c6),
  (0.635, 0.9, 0xd3b4a4),
  (0.715, 0.915, 0xe83c58),
  (0.8, 0.905, 0x6a1a50),
  (0.9, 0.88, 0x2a1a50),
  (1.03, 0.85, 0x2a1a50),
];

/// The feathers where the pink face breaks into the blue.
const _feathers = <_Dot>[
  (0.655, 0.575, 0x1d58a8),
  (0.7, 0.607, 0x2a459a),
  (0.74, 0.64, 0x403a92),
  (0.778, 0.675, 0x08429a),
  //
  (0.65, 0.6, 0xd697b5),
  (0.695, 0.637, 0xda6c9e),
  (0.735, 0.666, 0xa85aa4),
  (0.765, 0.69, 0x4a4a9e),
  //
  (0.625, 0.625, 0xd49cb9),
  (0.712, 0.672, 0xcc5a9c),
  (0.752, 0.694, 0x8a4a9c),
  (0.782, 0.71, 0x2a4498),
  //
  (0.63, 0.645, 0xcfa0bf),
  (0.7, 0.685, 0xd0609c),
  (0.742, 0.7105, 0x5c409e),
  (0.764, 0.718, 0x1c4497),
  //
  (0.65, 0.67, 0xd0a2be),
  (0.71, 0.712, 0xc850a0),
  (0.748, 0.732, 0x8844a0),
  (0.774, 0.744, 0x1c4096),
  //
  (0.645, 0.685, 0xd19cb9),
  (0.695, 0.72, 0xd84e96),
  (0.735, 0.743, 0x6a3a98),
  (0.757, 0.7505, 0x143c92),
  //
  (0.62, 0.7, 0xd090b4),
  (0.72, 0.744, 0xcc3d90),
  (0.77, 0.76, 0x8a3c94),
  (0.808, 0.771, 0x0a3888),
  //
  (0.63, 0.722, 0xd886a8),
  (0.705, 0.767, 0xd8347a),
  (0.75, 0.785, 0x6a2c8a),
  (0.778, 0.789, 0x0c328c),
  //
  (0.65, 0.745, 0xdc84a0),
  (0.715, 0.783, 0xd83074),
  (0.76, 0.7955, 0x7c2e8c),
  (0.802, 0.8, 0x0a3088),
  //
  (0.64, 0.762, 0xdc8098),
  (0.7, 0.799, 0xdc3074),
  (0.745, 0.812, 0x54288a),
  (0.775, 0.815, 0x08308a),
  //
  (0.625, 0.785, 0xdc9098),
  (0.715, 0.8145, 0xe04074),
  (0.79, 0.8235, 0x6c308c),
  (0.845, 0.829, 0x1c2e98),
  //
  (0.63, 0.85, 0xd3a098),
  (0.71, 0.87, 0xe43c60),
  (0.78, 0.87, 0x902268),
  (0.87, 0.855, 0x1e2a78),
];

/// The bottom left, from the bottom up: the last fold and its ribbon, a
/// transparent row that softens the edge of the ribbon, the blue dome, whose
/// rows arch from foot to foot, and the pale face around it.
const _hollow = <_Dot>[
  (-0.03, 1.03, 0x2d8dc4),
  (0.09, 1.03, 0x0379b9),
  (0.15, 1.03, 0x0165ad),
  (0.225, 1.03, 0x003078),
  (0.31, 1.03, 0x004a8a),
  (0.41, 1.03, 0xc7c7ca),
  (0.67, 1.1, 0xc8c4c4),
  //
  (-0.03, 1, 0x5a9ecc),
  (0.085, 0.965, 0x60a0c5),
  (0.15, 0.944, 0x0072b3),
  (0.225, 0.9475, 0x015292),
  (0.295, 0.9705, 0x0a6ea0),
  (0.385, 1, 0xa2b3ba),
  (0.67, 1.09, 0xc8c4c4),
  //
  (-0.03, 0.965, 0xd4bcc4),
  (0.075, 0.946, 0x9db5cb),
  (0.15, 0.932, 0x0188bf),
  (0.225, 0.939, 0x16679b),
  (0.295, 0.9595, 0x9a9399),
  (0.385, 0.985, 0xd0bfb9),
  (0.67, 1.075, 0xd8c4c4),
  //
  (-0.03, 0.928, 0xdcc8cc),
  (0.08, 0.923, 0xbbc9d4),
  (0.14, 0.922, 0x038ac1),
  (0.225, 0.932, 0x076197),
  (0.295, 0.949, 0xa68899),
  (0.385, 0.9735, 0xdfa4b4),
  (0.67, 1.04, 0xe8a0b8),
  //
  (-0.03, 0.912, 0xced5de),
  (0.08, 0.911, 0x70b2ce),
  (0.14, 0.908, 0x0064ac),
  (0.225, 0.917, 0x003e88),
  (0.298, 0.9385, 0x117ca7),
  (0.387, 0.9625, 0xc4becb),
  (0.671, 1.0365, 0xe8a0b8),
  //
  (-0.03, 0.94, 0xd0d2d8),
  (0.09, 0.94, 0x0a96ca),
  (0.14, 0.935, 0x0062b0),
  (0.205, 0.938, 0x003880),
  (0.262, 0.95, 0x0060a4),
  (0.325, 0.988, 0xa8b8be),
  (0.67, 1.07, 0xc6c6ca),
  //
  (-0.03, 0.936, 0xd0d4da),
  (0.098, 0.933, 0x0a96ca),
  (0.128, 0.868, 0x0072b6),
  (0.206, 0.838, 0x004290),
  (0.256, 0.88, 0x005aa2),
  (0.305, 0.978, 0x0a86b0),
  (0.67, 1.066, 0xc6c6ca),
  //
  (-0.03, 0.932, 0xd0d6dc),
  (0.092, 0.931, 0x1c9cca),
  (0.09, 0.828, 0x0196ca),
  (0.268, 0.786, 0x0070b0),
  (0.288, 0.88, 0x007ea6),
  (0.322, 0.968, 0x2a90b0),
  (0.67, 1.062, 0xc6c6ca),
  //
  (-0.03, 0.928, 0xd0d8de),
  (0.06, 0.928, 0xc4d2dc),
  (0.061, 0.818, 0xc4d4dc),
  (0.278, 0.771, 0xa8b4b8),
  (0.314, 0.87, 0xa8a8a4),
  (0.356, 0.975, 0xb4bcc0),
  (0.67, 1.05, 0xc6c6ca),
  //
  (-0.03, 0.79, 0xe8b8b0),
  (0, 0.775, 0xe9c0ba),
  (0.07, 0.745, 0xe7cac8),
  (0.2, 0.718, 0xd8dcdc),
  (0.387, 0.757, 0xc0ced6),
  (0.47, 0.805, 0xb8c8d4),
  (0.667, 0.9, 0xd4b0a4),
];

/// The lower fan: fine lines combed over the blue crest and down the slope,
/// then the glowing rim, a white band and a teal thread under it.
const _lowerFan = <_Dot>[
  (-0.02, 0.702, 0xa3bdcf),
  (0.24, 0.668, 0xa0bccb),
  (0.36, 0.643, 0x5aa4c4),
  (0.46, 0.656, 0x1494c4),
  (0.645, 0.7758, 0xdc9098),
  //
  (-0.02, 0.711, 0x8db3cb),
  (0.24, 0.6735, 0x90b8d0),
  (0.36, 0.6545, 0x5cacd0),
  (0.46, 0.6755, 0x8cb4cc),
  (0.6495, 0.7864, 0xe6b4a8),
  //
  (-0.02, 0.7135, 0x82adc8),
  (0.24, 0.6755, 0x5ca2c4),
  (0.36, 0.6575, 0x0890bc),
  (0.46, 0.68, 0x68a0be),
  (0.654, 0.7928, 0xdc9c9c),
  //
  (-0.02, 0.7185, 0x7aaac8),
  (0.24, 0.68, 0x7cb0cf),
  (0.36, 0.6645, 0x3c9ac8),
  (0.46, 0.69, 0xb4bcc6),
  (0.6585, 0.8025, 0xdca8a0),
  //
  (-0.02, 0.721, 0x70a4c4),
  (0.24, 0.6825, 0x3c9ac6),
  (0.36, 0.668, 0x0a8ec0),
  (0.46, 0.6935, 0x90aabc),
  (0.663, 0.8085, 0xdc8c8a),
  //
  (-0.02, 0.727, 0x6aa4c6),
  (0.24, 0.6885, 0x6cacd0),
  (0.36, 0.6785, 0x58a4cc),
  (0.46, 0.709, 0xc0c4ca),
  (0.6675, 0.8222, 0xecb898),
  //
  (-0.02, 0.7295, 0x62a0c4),
  (0.24, 0.691, 0x148abc),
  (0.36, 0.6815, 0x0486b8),
  (0.46, 0.7125, 0x88a6b8),
  (0.672, 0.8282, 0xe07c74),
  //
  (-0.02, 0.736, 0x5e9fc4),
  (0.24, 0.697, 0x3090c0),
  (0.36, 0.693, 0x3c8cba),
  (0.46, 0.728, 0xbcbcc0),
  (0.6765, 0.8395, 0xe49080),
  //
  (-0.02, 0.739, 0x589cc0),
  (0.24, 0.6995, 0x087cb0),
  (0.36, 0.6965, 0x0678ac),
  (0.46, 0.7315, 0x92a8b6),
  (0.681, 0.8456, 0xe07c70),
  //
  (-0.02, 0.752, 0x5298be),
  (0.24, 0.71, 0x1878b0),
  (0.36, 0.7125, 0x3a80ae),
  (0.46, 0.7535, 0xc2bebc),
  (0.6855, 0.8639, 0xe8a880),
  //
  (-0.02, 0.776, 0x709cbc),
  (0.24, 0.717, 0x1a5e9c),
  (0.36, 0.7335, 0x2a669e),
  (0.46, 0.78, 0xa4a2b2),
  (0.69, 0.89, 0xe27858),
  //
  (-0.02, 0.782, 0xdc8890),
  (0.24, 0.721, 0xd86848),
  (0.36, 0.741, 0xd08078),
  (0.46, 0.792, 0xc8b0bc),
  (0.6945, 0.8979, 0xd65742),
  //
  (-0.02, 0.787, 0xe6c0ba),
  (0.24, 0.7255, 0xd0d8dc),
  (0.36, 0.7475, 0xd0d6da),
  (0.46, 0.799, 0xc4cace),
  (0.699, 0.9041, 0xdd5c3b),
  //
  (-0.02, 0.7965, 0xe8bcb4),
  (0.24, 0.7425, 0xc8d6dc),
  (0.36, 0.7625, 0xc8d4da),
  (0.46, 0.8135, 0xb8c8d2),
  (0.7035, 0.912, 0xdf4a5e),
  //
  (-0.02, 0.799, 0xe8bcb4),
  (0.24, 0.7455, 0x4ca2be),
  (0.36, 0.7655, 0x4c9cba),
  (0.46, 0.8165, 0xb4c6d0),
  (0.708, 0.9162, 0xdf4a5e),
  //
  (-0.02, 0.803, 0xe8bcb4),
  (0.24, 0.7495, 0xa8babc),
  (0.36, 0.7695, 0xa8b8be),
  (0.46, 0.8205, 0xb4c7d0),
  (0.7125, 0.9212, 0xe54763),
];

/// The bottom right: the crossing, the bright lines that leave it, the hot
/// beam under it and the glow in the corner.
const _flare = <_Dot>[
  (0.58, 0.873, 0xc6b0b0),
  (0.665, 0.893, 0xe06048),
  (0.715, 0.898, 0xe04438),
  (0.765, 0.897, 0xc83850),
  (0.83, 0.885, 0x5a1a4a),
  (0.91, 0.865, 0x281a4e),
  (1.03, 0.828, 0x24164c),
  //
  (0.53, 0.863, 0xd8a0a8),
  (0.665, 0.9025, 0xe0609a),
  (0.715, 0.9065, 0xec3f7e),
  (0.765, 0.9025, 0xffb838),
  (0.83, 0.8905, 0xe82848),
  (0.91, 0.87, 0xc82c5a),
  (1.03, 0.8365, 0x8a2a60),
  //
  (0.53, 0.866, 0xd8b0b4),
  (0.665, 0.9055, 0xec88a8),
  (0.715, 0.9095, 0xf8c4bc),
  (0.765, 0.9068, 0xfffad0),
  (0.83, 0.8945, 0xff6a48),
  (0.91, 0.8748, 0xf0588a),
  (1.03, 0.8415, 0xf0688a),
  //
  (0.53, 0.872, 0xd0b0b8),
  (0.665, 0.911, 0xdd5f86),
  (0.715, 0.9155, 0xe85a88),
  (0.765, 0.9122, 0xd09450),
  (0.83, 0.902, 0x2a1248),
  (0.91, 0.8825, 0x1e1450),
  (1.03, 0.8475, 0x20164e),
  //
  (0.54, 0.878, 0xd8b0b0),
  (0.665, 0.915, 0xe87a78),
  (0.715, 0.9195, 0xf07a88),
  (0.765, 0.9175, 0xffe65c),
  (0.83, 0.9065, 0xff9a3a),
  (0.91, 0.8865, 0xff7038),
  (1.03, 0.8515, 0xf07048),
  //
  (0.59, 0.905, 0xd0b8b0),
  (0.663, 0.921, 0xe46a4c),
  (0.708, 0.926, 0xea4a74),
  (0.762, 0.926, 0xf4b060),
  (0.83, 0.911, 0xa01a3a),
  (0.91, 0.891, 0x3a1a50),
  (1.03, 0.856, 0x2a1a52),
  //
  (0.578, 0.955, 0xc8bab0),
  (0.643, 0.955, 0xe87a38),
  (0.667, 0.955, 0xe4485c),
  (0.703, 0.953, 0xe8c2a4),
  (0.75, 0.952, 0xf07818),
  (0.808, 0.95, 0x3a1650),
  (1.03, 0.955, 0x04235c),
  //
  (0.55, 1.03, 0xc8c0bc),
  (0.592, 1.03, 0xea9040),
  (0.62, 1.03, 0xe8406c),
  (0.653, 1.03, 0xdcccc6),
  (0.7, 1.03, 0xf08020),
  (0.765, 1.03, 0x2a1450),
  (1.03, 0.996, 0xf4688a),
];
