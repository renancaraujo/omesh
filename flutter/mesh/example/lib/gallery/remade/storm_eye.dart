import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const stormEyeGrain = OMeshGrain(
  amount: 0.014,
  scatter: 0,
  shadows: 0.4,
  midtones: 1,
  highlights: 0.6,
);

/// The dark behind everything.
const _ground = 0xff050505;

/// The point the eye folds up into, and how much the line it folds along
/// drops from right to left. Opening moves the picture away from this line.
const _fold = Offset(0.555, 0.498);
const _slope = 0.23;

/// Where the columns of the streams stand.
const _xs = [-0.03, 0.08, 0.18, 0.28, 0.39, 0.5, 0.61, 0.73, 0.87, 1.03];

/// How far the top rows of the streams move left around [_leanAt], which leans
/// the columns between them.
const _lean = [0.055, 0.055, 0.05, 0.035];
const _leanAt = 0.24;

/// The rows of the streams, top to bottom: heights and colors.
const List<List<(double, int)>> _flow = [
  // The onset.
  [
    (0.19, _ground),
    (0.19, _ground),
    (0.2, _ground),
    (0.21, _ground),
    (0.2, _ground),
    (0.18, _ground),
    (0.155, _ground),
    (0.13, _ground),
    (0.11, _ground),
    (0.09, _ground),
  ],
  // The veil.
  [
    (0.28, 0xff070b11),
    (0.285, 0xff070b11),
    (0.3, 0xff070b11),
    (0.325, 0xff070b11),
    (0.3, 0xff070b11),
    (0.265, 0xff070b11),
    (0.235, 0xff06090d),
    (0.19, 0xff06090d),
    (0.165, 0xff06090d),
    (0.15, 0xff06090d),
  ],
  // The dim blue.
  [
    (0.365, 0xff121a3e),
    (0.375, 0xff151f4b),
    (0.389, 0xff152049),
    (0.405, 0xff151c3c),
    (0.402, 0xff1e2954),
    (0.355, 0xff212a58),
    (0.315, 0xff1c2650),
    (0.272, 0xff131b39),
    (0.248, 0xff121930),
    (0.213, 0xff0d1224),
  ],
  // The upper blue.
  [
    (0.433, 0xff2e479d),
    (0.445, 0xff2d469f),
    (0.454, 0xff344da4),
    (0.472, 0xff2f3f88),
    (0.462, 0xff4a5295),
    (0.412, 0xff534e88),
    (0.365, 0xff494d92),
    (0.33, 0xff37407e),
    (0.302, 0xff232b5e),
    (0.258, 0xff161c39),
  ],
  // The bright blue.
  [
    (0.49, 0xff4c70d4),
    (0.52, 0xff78a8f8),
    (0.54, 0xff8bbefb),
    (0.564, 0xff7fa1f3),
    (0.59, 0xffa5ade9),
    (0.61, 0xffddcbf0),
    (0.625, 0xfff8cede),
    (0.625, 0xfff8d2e4),
    (0.58, 0xffb2778c),
    (0.555, 0xff88a6f3),
  ],
  // The white core.
  [
    (0.529, 0xff4e6ecc),
    (0.566, 0xff94b1f3),
    (0.6, 0xffdadefd),
    (0.627, 0xffeee6fb),
    (0.651, 0xffe9e5fc),
    (0.657, 0xffe5e3fb),
    (0.66, 0xfff1effe),
    (0.652, 0xffedebfe),
    (0.632, 0xffd1cdfb),
    (0.6, 0xffa39be0),
  ],
  // The lower edge of the core.
  [
    (0.552, 0xff50598c),
    (0.588, 0xff8b8ac5),
    (0.635, 0xff7e8edb),
    (0.659, 0xffa0b8f9),
    (0.676, 0xffbdcbfd),
    (0.688, 0xffcad9fd),
    (0.69, 0xffc3d5fc),
    (0.685, 0xffc2c5fc),
    (0.668, 0xffcabef1),
    (0.637, 0xffac87b6),
  ],
  // The blue under it.
  [
    (0.582, 0xff2d3056),
    (0.618, 0xff363f74),
    (0.66, 0xff5675d2),
    (0.688, 0xff6c96ea),
    (0.705, 0xff89b5f8),
    (0.712, 0xff94b7f9),
    (0.711, 0xff879be4),
    (0.705, 0xff8486d2),
    (0.69, 0xff8a7cba),
    (0.662, 0xffac779a),
  ],
  // The gap.
  [
    (0.645, 0xff141832),
    (0.677, 0xff1d2754),
    (0.706, 0xff34448b),
    (0.724, 0xff5066bd),
    (0.733, 0xff7194e6),
    (0.738, 0xff87a1ea),
    (0.735, 0xff807fc5),
    (0.727, 0xff413e6f),
    (0.712, 0xff3e324f),
    (0.687, 0xff40212b),
  ],
  // The lower rise.
  [
    (0.752, 0xff283d82),
    (0.753, 0xff3e56b2),
    (0.755, 0xff5f80d9),
    (0.757, 0xff7aa1eb),
    (0.765, 0xff8eb0f2),
    (0.765, 0xff9aa3e4),
    (0.757, 0xff8070a8),
    (0.747, 0xff2a273d),
    (0.733, 0xff1b171d),
    (0.71, 0xff1a0c0a),
  ],
  // The lower stream.
  [
    (0.815, 0xff4664c5),
    (0.81, 0xff6896eb),
    (0.805, 0xff92bdf8),
    (0.8, 0xffb2c9fb),
    (0.798, 0xffc3caf9),
    (0.785, 0xffbbb5ea),
    (0.768, 0xff6e5a96),
    (0.763, 0xff1f1c2a),
    (0.752, 0xff100c0e),
    (0.732, 0xff0d0805),
  ],
  // The lower rim.
  [
    (0.852, 0xff3e53a4),
    (0.855, 0xff6678c6),
    (0.859, 0xff9594d0),
    (0.855, 0xffa9a4dc),
    (0.828, 0xffbab1e5),
    (0.797, 0xffac9fdc),
    (0.786, 0xff443d63),
    (0.773, 0xff1a161e),
    (0.765, 0xff0e0506),
    (0.75, 0xff060503),
  ],
  // The haze under it.
  [
    (0.93, 0xff232130),
    (0.93, 0xff23202c),
    (0.925, 0xff1f1d2b),
    (0.908, 0xff1e1e2f),
    (0.878, 0xff221f33),
    (0.845, 0xff221e32),
    (0.828, 0xff120e14),
    (0.82, 0xff0b0605),
    (0.81, 0xff060606),
    (0.795, 0xff040402),
  ],
  // The end.
  [
    (1.01, _ground),
    (1.01, _ground),
    (1.0, _ground),
    (0.98, _ground),
    (0.945, _ground),
    (0.9, _ground),
    (0.87, _ground),
    (0.85, _ground),
    (0.84, _ground),
    (0.82, _ground),
  ],
];

/// The loops around the eye, outside in: along the top from the right, around
/// the tip on the left and back along the bottom.
const _eye = [
  // The outermost, see-through.
  [
    (1.05, 0.215, 0x000d1020),
    (0.93, 0.24, 0x00141730),
    (0.82, 0.262, 0x00151b3e),
    (0.71, 0.29, 0x001b234d),
    (0.605, 0.322, 0x001f2857),
    (0.505, 0.37, 0x002d3772),
    (0.42, 0.43, 0x003e4786),
    (0.36, 0.52, 0x006465b2),
    (0.385, 0.6, 0x00b2b8f0),
    (0.47, 0.634, 0x00ded8f9),
    (0.555, 0.652, 0x00eae7fc),
    (0.65, 0.657, 0x00faeefe),
    (0.785, 0.637, 0x00e6defb),
    (0.9, 0.62, 0x00c9bbf0),
    (0.955, 0.607, 0x00b8a9e6),
    (1.01, 0.595, 0x00a09de2),
  ],
  // The haze around the eye, peach below.
  [
    (1.05, 0.255, 0xc8151c38),
    (0.93, 0.285, 0xc821284f),
    (0.82, 0.307, 0xc82c3470),
    (0.71, 0.335, 0xc83e4689),
    (0.61, 0.365, 0xc84a4f95),
    (0.525, 0.405, 0xc84b5194),
    (0.452, 0.456, 0xc858446c),
    (0.405, 0.53, 0xc8855f8a),
    (0.427, 0.58, 0xc0bd8cb0),
    (0.492, 0.604, 0xd8e39fb0),
    (0.565, 0.626, 0xe8f9c1c3),
    (0.65, 0.631, 0xf0fcd4d3),
    (0.79, 0.617, 0xd8f7c5cc),
    (0.888, 0.601, 0xc8c2a4cc),
    (0.955, 0.583, 0xc8a4a4e8),
    (1.01, 0.565, 0xc890aaf4),
  ],
  // The rim, orange below.
  [
    (1.05, 0.29, 0xff171929),
    (0.93, 0.318, 0xff151620),
    (0.82, 0.343, 0xff1d1e31),
    (0.71, 0.372, 0xff2d2a3c),
    (0.62, 0.403, 0xff392a3b),
    (0.54, 0.439, 0xff3c2731),
    (0.475, 0.485, 0xff402330),
    (0.443, 0.54, 0xff834352),
    (0.463, 0.571, 0xffb0575d),
    (0.517, 0.588, 0xffe47268),
    (0.58, 0.601, 0xfff87e5b),
    (0.655, 0.606, 0xfffb8c64),
    (0.79, 0.595, 0xfff48864),
    (0.888, 0.585, 0xffb98ba2),
    (0.955, 0.56, 0xff8a9cec),
    (1.01, 0.535, 0xff7a9cf8),
  ],
  // The ember, red below.
  [
    (1.05, 0.32, 0xff0c0b10),
    (0.93, 0.348, 0xff090909),
    (0.82, 0.374, 0xff0c0b10),
    (0.71, 0.403, 0xff140f13),
    (0.63, 0.432, 0xff170f11),
    (0.565, 0.465, 0xff190d0d),
    (0.508, 0.501, 0xff211419),
    (0.48, 0.54, 0xff5f2c33),
    (0.5, 0.557, 0xff8c3a3b),
    (0.543, 0.564, 0xffb13e37),
    (0.6, 0.573, 0xffdc4837),
    (0.67, 0.576, 0xffee533b),
    (0.795, 0.581, 0xffd05f4c),
    (0.885, 0.561, 0xff856597),
    (0.955, 0.532, 0xff6c80dc),
    (1.01, 0.505, 0xff5268cc),
  ],
  // The edge of the dark.
  [
    (1.05, 0.345, 0xff060606),
    (0.93, 0.373, 0xff060606),
    (0.82, 0.4, 0xff060606),
    (0.72, 0.428, 0xff090705),
    (0.65, 0.452, 0xff0b0706),
    (0.595, 0.478, 0xff090909),
    (0.55, 0.503, 0xff171015),
    (0.525, 0.518, 0xff25161c),
    (0.54, 0.525, 0xff2f191d),
    (0.578, 0.523, 0xff2b161b),
    (0.625, 0.525, 0xff2a1519),
    (0.69, 0.524, 0xff25141a),
    (0.79, 0.526, 0xff2f1f26),
    (0.89, 0.502, 0xff2b273f),
    (0.955, 0.478, 0xff20264a),
    (1.01, 0.46, 0xff20274d),
  ],
  // Folded flat along the middle. The way back lies a hair higher, so the two
  // sides overlap.
  [
    (1.05, 0.385, 0xff050505),
    (0.92, 0.42, 0xff060606),
    (0.81, 0.45, 0xff050505),
    (0.72, 0.47, 0xff060604),
    (0.65, 0.484, 0xff0c0807),
    (0.6, 0.493, 0xff100c0e),
    (0.565, 0.497, 0xff120d11),
    (0.555, 0.498, 0xff140f13),
    (0.565, 0.497, 0xff120d11),
    (0.6, 0.492, 0xff100c0e),
    (0.65, 0.481, 0xff0c0807),
    (0.72, 0.466, 0xff060604),
    (0.81, 0.4455, 0xff050505),
    (0.92, 0.415, 0xff060606),
    (0.98, 0.3985, 0xff050505),
    (1.05, 0.38, 0xff050505),
  ],
];

typedef _Knot = (Offset, Color);

/// A mesh from rows of points, each moved by [bend]. A row runs smoothly
/// through its points; between rows the edges are straight. [ground] fills
/// the box behind the mesh.
OMeshRect _weave(
  Offset Function(Offset p) bend,
  List<List<_Knot>> rows, {
  bool smoothColors = true,
  Color? ground,
}) {
  final cols = rows.first.length;
  final points = [
    for (final row in rows) [for (final (p, _) in row) bend(p)],
  ];
  Offset at(int r, int c) => points[r][c];
  OVertex v(Offset p) => OVertex(p.dx, p.dy);

  return OMeshRect(
    width: cols,
    height: rows.length,
    smoothColors: smoothColors,
    backgroundColor: ground,
    vertices: [
      for (var r = 0; r < rows.length; r++)
        for (var c = 0; c < cols; c++)
          () {
            final p = at(r, c);
            // Past either end the row goes on bending the way it did.
            final before =
                c > 0 ? at(r, c - 1) : p * 3 - at(r, c + 1) * 3 + at(r, c + 2);
            final after = c < cols - 1
                ? at(r, c + 1)
                : p * 3 - at(r, c - 1) * 3 + at(r, c - 2);
            final chord = (after - before).distance;
            final along = chord == 0 ? Offset.zero : (after - before) / chord;
            return BezierOVertex(
              p.dx,
              p.dy,
              north: r > 0 ? v(p + (at(r - 1, c) - p) / 3) : null,
              south: r < rows.length - 1 ? v(p + (at(r + 1, c) - p) / 3) : null,
              west: v(p - along * ((p - before).distance / 3)),
              east: v(p + along * ((after - p).distance / 3)),
            );
          }(),
    ],
    colors: [
      for (final row in rows)
        for (final (_, color) in row) color,
    ],
  );
}

/// The path of a streak: where it starts, the point it bends towards and
/// where it ends.
typedef _Path = (Offset, Offset, Offset);

/// Fine brushed streaks, side by side, from the first path to the last.
///
/// Rows run along the streaks, lighter and darker by turns than what lies
/// under them, each by its own amount and with its own width. They fade out at
/// the far end. A streak that starts inside the picture fades in, and one that
/// enters from the left starts with a multiple of its strength, up to [enter].
/// The lighter streaks go from the first color of [light] to the last.
OMeshRect _brush(
  Offset Function(Offset p) bend, {
  required int rows,
  required int seed,
  required _Path first,
  required _Path last,
  required double enter,
  required (Color, Color) light,
  required Color dark,
  required double strength,
}) {
  final across = [0.0];
  for (var r = 1; r < rows; r++) {
    final h = hash(seed, r);
    across.add(across.last + 0.9 + 1.9 * h * h);
  }
  return _weave(bend, [
    for (var r = 0; r < rows; r++)
      () {
        final s = across[r] / across.last;
        final a = Offset.lerp(first.$1, last.$1, s)!;
        final b = Offset.lerp(first.$2, last.$2, s)!;
        final c = Offset.lerp(first.$3, last.$3, s)!;
        Offset at(double u) =>
            a * ((1 - u) * (1 - u)) + b * (2 * u * (1 - u)) + c * (u * u);

        final color = r.isEven ? mix(light.$1, light.$2, s) : dark;
        // A few streaks are strong and the rest are faint.
        final h = hash(seed + 1, r);
        final tone = 0.35 + 0.45 * h * h;
        // The bundle is clear along both sides.
        final alpha = strength * tone * smooth(s * 4) * smooth((1 - s) * 4);
        final from =
            enter * smooth(-a.dx / 0.03) * (0.2 + 0.5 * hash(seed + 2, r));
        return [
          (a, fade(color, alpha * from)),
          (at(0.5), fade(color, alpha)),
          (at(1), fade(color, 0)),
        ];
      }(),
  ]);
}

/// The one clear streak that leaves the lower edge of the core on the left.
const _spur = [
  (Offset(-0.03, 0.617), 0.12),
  (Offset(0.24, 0.677), 1.0),
  (Offset(0.62, 0.72), 0.0),
];

/// Its rows, across it: how far each lies from the middle and how strong it is.
const _spurWidths = [(-0.014, 0.0), (0.0, 0.42), (0.016, 0.0)];

const _spurBlue = C(0xff5280ea);

/// The value of a knob that is 0 in the middle and [low] and [high] at the
/// ends.
double _turn(double k, double low, double high) =>
    k < 0.5 ? low * (1 - k * 2) : high * (k * 2 - 1);

final GalleryEntry stormEyeEntry = stillLayers(
  'Storm Eye',
  'One mesh of long rows for the streams, one of nested loops for the dark '
      'eye and its red rim, and four of see-through streaks on the left.',
  (k) {
    final opening = _turn(k[0], -0.45, 0.42);
    final sweep = _turn(k[1], -0.18, 0.24);
    final strength = 0.1 + 0.18 * k[2];

    // Moves a point: away from or towards the line the eye folds along, and
    // up or down with the left ends of the streams.
    Offset bend(Offset p) {
      final d = p.dy - _fold.dy + (p.dx - _fold.dx) * _slope;
      final near = smooth((p.dx - 0.1) / 0.45) * bell(d, 0.15);
      final left = math.max(0, 0.6 - p.dx);
      return p.translate(0, opening * d * near - sweep * left * left);
    }

    return [
      _weave(
        bend,
        [
          for (final (r, row) in _flow.indexed)
            [
              for (final (c, (y, color)) in row.indexed)
                (
                  Offset(
                    r < _lean.length
                        ? _xs[c] - _lean[r] * bell(_xs[c] - _leanAt, 0.085)
                        : _xs[c],
                    y,
                  ),
                  Color(color),
                ),
            ],
        ],
        ground: const Color(_ground),
      ),
      _weave(
        bend,
        [
          for (final loop in _eye)
            [for (final (x, y, color) in loop) (Offset(x, y), Color(color))],
        ],
        smoothColors: false,
      ),
      _weave(bend, [
        for (final (side, alpha) in _spurWidths)
          [
            for (final (p, share) in _spur)
              (p.translate(0, side), fade(_spurBlue, alpha * share)),
          ],
      ]),
      _brush(
        bend,
        rows: 27,
        seed: 23,
        first: const (
          Offset(0.235, 0.3),
          Offset(0.245, 0.535),
          Offset(0.47, 0.605),
        ),
        last: const (
          Offset(-0.16, 0.43),
          Offset(0.04, 0.56),
          Offset(0.27, 0.64),
        ),
        enter: 1,
        light: const (C(0xff6486f4), C(0xff80acff)),
        dark: const C(0x502c46a8),
        strength: strength,
      ),
      _brush(
        bend,
        rows: 9,
        seed: 26,
        first: const (
          Offset(-0.03, 0.52),
          Offset(0.14, 0.605),
          Offset(0.45, 0.67),
        ),
        last: const (
          Offset(-0.03, 0.65),
          Offset(0.15, 0.7),
          Offset(0.45, 0.73),
        ),
        enter: 0.6,
        light: const (C(0xff7fb0ff), C(0xff7fb0ff)),
        dark: const C(0x901e2a66),
        strength: strength * 0.65,
      ),
      _brush(
        bend,
        rows: 15,
        seed: 24,
        first: const (
          Offset(-0.03, 0.7),
          Offset(0.2, 0.72),
          Offset(0.6, 0.715),
        ),
        last: const (
          Offset(-0.03, 0.875),
          Offset(0.2, 0.88),
          Offset(0.5, 0.82),
        ),
        enter: 1.4,
        light: const (C(0xff9cc0ff), C(0xff9cc0ff)),
        dark: const C(0xff2a48a8),
        strength: strength * 0.35,
      ),
    ];
  },
  knobs: const [
    Knob('Opening', 0.5),
    Knob('Sweep', 0.5),
    Knob('Streaks', 0.5),
  ],
  aspect: 1232 / 928,
);
