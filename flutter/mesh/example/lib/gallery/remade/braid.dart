import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Fine, light grain; no scatter, so the thin lines stay whole.
const braidGrain = OMeshGrain(
  amount: 0.02,
  scatter: 0,
  shadows: 1,
  midtones: 0.8,
  highlights: 0.4,
);

final GalleryEntry braidEntry = stillLayers(
  'Braid',
  'One mesh whose rows follow two crossing ribbons of light, a row on '
      'each strand and each dark gap; six thin strips of red, pink and '
      'violet lie over it.',
  (k) {
    final warp = _Warp(gather: k[0], sway: k[1]);
    return [
      _flow(warp),
      for (final thread in _threads) thread.mesh(warp, k[2]),
    ];
  },
  knobs: const [
    Knob('Gather', 0, min: -1, max: 1),
    Knob('Sway', 0, min: -0.35, max: 1),
    Knob('Threads', 0.5),
  ],
  aspect: 816 / 1456,
);

/// Moves points up and down the picture: the same way for the light and for
/// the threads on it, so they stay together.
class _Warp {
  const _Warp({required this.gather, required this.sway});

  /// Above zero the ribbons close in on the middle line, below it they part.
  final double gather;

  /// Lifts the right of the picture and lowers the left, or the reverse.
  final double sway;

  /// The line the ribbons cross on, left to right.
  static const _middle = [
    .66,
    .65,
    .63,
    .605,
    .58,
    .55,
    .52,
    .48,
    .44,
    .4,
    .36,
  ];

  Offset call(double x, double y) {
    final d = y - _spline(_middle, x);
    final pull = 0.45 * gather * d * math.exp(-d * d / 0.03);
    // The lift grows from zero at the top edge to its full size at 0.4.
    final lift = 0.075 * sway * smooth(y / 0.4) * math.sin(math.pi * (x - 0.5));
    return Offset(x, y - pull - lift);
  }
}

/// One row of the light: heights and colors, evenly spaced from left to right,
/// and where along the picture its vertices are when they are not.
class _Row {
  const _Row(this.y, this.colors, {this.x});

  final List<double> y;
  final List<int> colors;
  final List<double>? x;

  Offset at(double u) => Offset(x == null ? u : _spline(x!, u), _spline(y, u));
}

/// A smooth curve through [keys], spaced evenly as [t] goes from 0 to 1.
double _spline(List<double> keys, double t) {
  final n = keys.length - 1;
  final x = t * n;
  final i = x.floor().clamp(0, n - 1);
  final f = x - i;
  final b = keys[i];
  final c = keys[i + 1];
  final a = i > 0 ? keys[i - 1] : 2 * b - c;
  final d = i < n - 1 ? keys[i + 2] : 2 * c - b;
  return b +
      0.5 * f * (c - a) +
      f * f * (a - 2.5 * b + 2 * c - 0.5 * d) +
      0.5 * f * f * f * (3 * b - a - 3 * c + d);
}

/// [rgb] at full opacity.
Color _opaque(int rgb) => C(0xff000000 | rgb);

/// The light: both ribbons, the haze at the top and the dark around them.
OMeshRect _flow(_Warp warp) {
  final mesh = surface(
    cols: 11,
    rows: _rows.length,
    at: (row, u) {
      final p = _rows[row].at(u);
      return warp(p.dx, p.dy);
    },
    color: (row, col, _) => _opaque(_rows[row].colors[col]),
  );
  return mesh.copyWith(
    vertices: [
      for (final (i, v) in mesh.vertices.indexed)
        if (i ~/ mesh.width case >= 1 && <= _lastHazeRow)
          _leaning(mesh, i, v as BezierOVertex)
        else
          v,
    ],
  );
}

/// The last row whose columns lean with the haze at the top.
const _lastHazeRow = 4;

/// Vertex [i] of [mesh], with its column running through it along the line
/// between the vertices above and below.
OVertex _leaning(OMeshRect mesh, int i, BezierOVertex v) {
  Offset at(int i) => Offset(mesh.vertices[i].x, mesh.vertices[i].y);

  final p = at(i);
  final above = at(i - mesh.width);
  final below = at(i + mesh.width);
  final up = (p - above).distance;
  final down = (below - p).distance;
  final along = (below - above) / (up + down) / 3;
  final north = p - along * up;
  final south = p + along * down;
  return BezierOVertex(
    v.x,
    v.y,
    north: OVertex(north.dx, north.dy),
    east: v.east,
    south: OVertex(south.dx, south.dy),
    west: v.west,
  );
}

/// A thin line: a colored row between two clear ones, from one x to another.
class _Thread {
  const _Thread({
    required this.y,
    required this.colors,
    required this.alpha,
    required this.above,
    required this.below,
    this.least = 0,
    this.shine = .5,
    this.from = 0,
    this.to = 1,
  });

  final List<double> y;
  final List<int> colors;

  /// The opacity of each color with the threads at full strength.
  final List<double> alpha;

  /// How far the line fades out above and below it, at its left end and at
  /// its right end.
  final (double, double) above;
  final (double, double) below;

  /// The share of that opacity left with the threads at zero.
  final double least;

  /// How far the line turns to [_glare] where it is the most opaque, with the
  /// threads at full strength.
  final double shine;

  final double from;
  final double to;

  /// The line at a [strength] from zero to one: the stronger, the more
  /// opaque and the narrower, and the paler above one half.
  OMeshRect mesh(_Warp warp, double strength) {
    final width = lerpD(1.3, 0.7, strength);
    final glare = shine * math.max(0, 2 * strength - 1);
    final peak = alpha.reduce(math.max);
    double lit(int col) => alpha[col] / peak;
    return surface(
      cols: colors.length,
      rows: 3,
      at: (row, u) {
        final side = [
          -lerpD(above.$1, above.$2, u),
          0.0,
          lerpD(below.$1, below.$2, u),
        ][row];
        return warp(lerpD(from, to, u), _spline(y, u) + side * width);
      },
      color: (row, col, _) => fade(
        mix(_opaque(colors[col]), _glare, glare * lit(col) * lit(col)),
        row == 1 ? alpha[col] * lerpD(least, 1, strength) : 0,
      ),
    );
  }
}

/// The pale pink the threads turn to at full strength.
const _glare = C(0xffffa8dc);

const _threads = [
  // The red line, turning pink as it reaches the ribbon.
  _Thread(
    y: [.4405, .4465, .451, .4495, .443, .429],
    colors: [0xff3862, 0xff3664, 0xff3a74, 0xf05cb8, 0xe89ce4, 0xf0d0f8],
    alpha: [1, 1, 1, .85, .6, 0],
    above: (.015, .008),
    below: (.02, .011),
    least: .7,
    to: .5,
  ),
  // The pink line along the lower of the two bright strands.
  _Thread(
    y: [.5776, .5742, .5632, .5488, .5323],
    colors: [0xb8409a, 0xc850b0, 0xdc78cc, 0xf4a4e0, 0xffd8f4],
    alpha: [.56, .63, .56, .42, 0],
    above: (.01, .008),
    below: (.01, .008),
    to: .4,
  ),
  // The long pink line between the ribbons, from edge to edge.
  _Thread(
    y: [.72, .695, .668, .638, .607, .575, .539, .501, .472, .4405, .41],
    colors: [0xa03c88, 0xbc5cbc, 0xcc80d4, 0xc470cc, 0xd460c2, 0xb044ac],
    alpha: [.6, .55, .25, .42, 1, .8],
    above: (.012, .005),
    below: (.014, .003),
  ),
  // A fainter one below it, pink at the left and pale in the middle.
  _Thread(
    y: [.7605, .716, .649, .583, .53],
    colors: [0xb050b4, 0xd890e0, 0xf4dcf8, 0xf4d4f4, 0xecbce8],
    alpha: [.75, .6, .4, .6, 0],
    above: (.012, .01),
    below: (.014, .012),
    to: .68,
  ),
  // The crimson line in the dark wedge on the right.
  _Thread(
    y: [.503, .489, .476, .463, .4505, .4385, .4255, .411, .3955],
    colors: [0xd070c8, 0xd456b8, 0xd44098, 0xcc3c98, 0xb43090],
    alpha: [0, .9, 1, .8, .2],
    above: (.008, .009),
    below: (.007, .006),
    from: .57,
    to: 1.01,
  ),
  // The violet shade between the two bright strands.
  _Thread(
    y: [.533, .52, .507, .4938, .4775, .4581, .4395, .421, .402],
    colors: [0xc4acee, 0xc4acee, 0xbca4ec, 0xa48ce6, 0x8c70da],
    alpha: [0, .8, .98, .9, 0],
    above: (.014, .014),
    below: (.012, .012),
    from: .35,
    to: .75,
    shine: 0,
  ),
];

/// The rows of the light, top to bottom.
const _rows = [
  // Just above the picture: black, magenta, blue.
  _Row(
    [-.01, -.01, -.01, -.01, -.01, -.01, -.01, -.01, -.01, -.01, -.01],
    [
      0x0a0200,
      0x0d0101,
      0x130103,
      0x1d0208,
      0x2c0214,
      0x330226,
      0x330144,
      0x390168,
      0x2b0276,
      0x180250,
      0x24011f,
    ],
    x: [0, .11, .19, .25, .305, .36, .41, .455, .505, .65, 1],
  ),
  // Lower down the same haze, around the black.
  _Row(
    [.17, .17, .17, .17, .16, .14, .115, .095, .08, .085, .09],
    [
      0x050000,
      0x010100,
      0x040102,
      0x060102,
      0x0b0010,
      0x110225,
      0x2a0541,
      0x3a0862,
      0x280875,
      0x1b074f,
      0x240438,
    ],
    x: [0, .12, .24, .345, .425, .475, .52, .56, .625, .81, 1],
  ),
  // The dark above the red line and the violet above the ribbon.
  _Row(
    [.355, .36, .365, .361, .345, .302, .241, .208, .183, .17, .15],
    [
      0x220006,
      0x200109,
      0x1d020c,
      0x1d0219,
      0x1b0631,
      0x1f0d56,
      0x3b23a0,
      0x6a34c6,
      0x4624a7,
      0x3a1b8b,
      0x2c1675,
    ],
    x: [0, .1, .2, .3, .405, .53, .65, .73, .805, .9, 1],
  ),
  // Where the glow over the upper ribbon starts.
  _Row(
    [.402, .405, .411, .41, .403, .3745, .3065, .245, .23, .215, .19],
    [
      0x500018,
      0x48021c,
      0x48042a,
      0x460f40,
      0x4e218a,
      0x6b4bcf,
      0x8367e1,
      0x9069e3,
      0x7450d2,
      0x6641c5,
      0x5534b7,
    ],
    x: [0, .1, .2, .3, .4, .52, .655, .75, .838, .92, 1],
  ),
  // The glow of the red line, which turns into the edge of the ribbon.
  _Row(
    [.4405, .4445, .449, .447, .4415, .4245, .3615, .304, .277, .25, .205],
    [
      0xc80e3c,
      0xbc0a48,
      0xa80f56,
      0xa64396,
      0xbe88e6,
      0xe6d5f7,
      0xe4defb,
      0xdfd7fa,
      0xbfa8ee,
      0xa07ee5,
      0x7355d5,
    ],
    x: [0, .1, .2, .3, .4, .505, .641, .718, .81, .905, 1],
  ),
  // Below it: wine, violet and white.
  _Row(
    [.498, .499, .497, .489, .478, .461, .406, .352, .312, .27, .228],
    [
      0x500a2a,
      0x5c144e,
      0x6e289a,
      0x8b52d3,
      0xb093ec,
      0xd3c2f3,
      0xf0e9fc,
      0xf5f1fe,
      0xe1d4f8,
      0xcab6f2,
      0xb9aaef,
    ],
  ),
  // The upper of the two bright strands.
  _Row(
    [.545, .54, .531, .525, .505, .482, .439, .393, .357, .298, .246],
    [
      0x480e4c,
      0x5a1e7e,
      0x7038b0,
      0xa477e2,
      0xd1bdf4,
      0xece5fa,
      0xe3daf8,
      0xd4c8f5,
      0xc4aff2,
      0xe2d2f7,
      0xd6c6f5,
    ],
  ),
  // The lower strand, violet at both ends.
  _Row(
    [.582, .574, .563, .549, .533, .51, .473, .44, .386, .331, .273],
    [
      0x7e257b,
      0x9b39a4,
      0xb760cc,
      0xd997e5,
      0xecd3f4,
      0xf7f1fe,
      0xe7daf8,
      0xad83e3,
      0x653fc2,
      0x5a30b0,
      0x7138b8,
    ],
  ),
  // Under that strand: violet, lilac, then the dark wedge on the right.
  _Row(
    [.6, .594, .581, .567, .549, .522, .488, .456, .402, .362, .336],
    [
      0x541868,
      0x66268d,
      0x8b4bc4,
      0xb482e4,
      0xd0b0f0,
      0xe3d3f7,
      0xd8bdf2,
      0xa658c6,
      0x592190,
      0x340c4c,
      0x33063b,
    ],
  ),
  // The mauve gap between the ribbons, and the foot of the wedge.
  _Row(
    [.63, .62, .605, .587, .562, .534, .506, .468, .437, .407, .385],
    [
      0x461545,
      0x5c1d5d,
      0x82378e,
      0xa75cbb,
      0xbe87dd,
      0xceb2ee,
      0xb98ee4,
      0xb255ba,
      0x8c277c,
      0x71155a,
      0x6c1258,
    ],
  ),
  // A faint lilac strand that turns into a dark gap.
  _Row(
    [.668, .656, .642, .617, .592, .555, .524, .486, .457, .431, .404],
    [
      0x4f1649,
      0x72276e,
      0x9c49a6,
      0xbb79d6,
      0xdcb3ee,
      0xe2c7f2,
      0xcb9ae6,
      0xa35cc0,
      0x9c42a2,
      0x9c3c9e,
      0x983092,
    ],
  ),
  // The pink under it.
  _Row(
    [.718, .694, .668, .638, .607, .575, .539, .499, .471, .441, .41],
    [
      0x742470,
      0x9c3f94,
      0xbd64be,
      0xd18bda,
      0xdea6e5,
      0xd8a8e4,
      0xc78dde,
      0xbc64c6,
      0xb05cc0,
      0xa854c0,
      0xa040ac,
    ],
  ),
  // Where the lower ribbon starts.
  _Row(
    [.768, .712, .685, .656, .62, .588, .552, .517, .485, .452, .426],
    [
      0x8c44ae,
      0x9e49a9,
      0xc172cb,
      0xd89fe3,
      0xe1b1e7,
      0xdeb2e8,
      0xd4a2e7,
      0xbe87de,
      0xb287e2,
      0x9f73dc,
      0x8a58d1,
    ],
  ),
  // The soft upper side of the lower ribbon.
  _Row(
    [.905, .8, .738, .692, .65, .614, .579, .545, .513, .479, .46],
    [
      0xd6c8f8,
      0xe3ccf3,
      0xf0d6f3,
      0xf7e5f9,
      0xf5e2f6,
      0xf2caed,
      0xedb9e4,
      0xe6b6e5,
      0xdbb7ed,
      0xd5c6f5,
      0xd8cefa,
    ],
  ),
  // The brightest line of the lower ribbon.
  _Row(
    [1.02, .884, .776, .707, .661, .624, .589, .556, .522, .489, .471],
    [
      0xefe9fd,
      0xfefeff,
      0xfffdff,
      0xfef3fe,
      0xfdebf9,
      0xfdd9ef,
      0xfccbe8,
      0xf8c5e5,
      0xe9bbe8,
      0xdcccf5,
      0xf0e8fd,
    ],
  ),
  // Its pink lower edge.
  _Row(
    [1.068, .928, .81, .728, .681, .641, .606, .572, .538, .502, .486],
    [
      0xc0acef,
      0xdfcff7,
      0xece0fb,
      0xf5dcf2,
      0xedbde4,
      0xe8a2d7,
      0xe89dd1,
      0xeda2d2,
      0xeaa8dc,
      0xe4bfee,
      0xeadaf8,
    ],
  ),
  // The violet falloff below it.
  _Row(
    [1.12, .97, .85, .767, .705, .66, .624, .592, .563, .535, .517],
    [
      0x866ad8,
      0xae94eb,
      0xb69ae9,
      0xb58add,
      0xb377ce,
      0xa55fbb,
      0xa153ac,
      0xa251ac,
      0x9550ba,
      0x915fd3,
      0x9a76e0,
    ],
  ),
  // The end of the falloff.
  _Row(
    [1.24, 1.05, .9, .815, .75, .7, .656, .626, .603, .582, .565],
    [
      0x5c3cb8,
      0x6a4ac8,
      0x7b56cb,
      0x6e42b1,
      0x633091,
      0x55227b,
      0x4d2070,
      0x481d64,
      0x3f1a6b,
      0x391b7e,
      0x3b1e8c,
    ],
  ),
  // The dark below.
  _Row(
    [1.45, 1.19, .985, .89, .825, .775, .74, .715, .695, .672, .65],
    [
      0x2c1a80,
      0x331e8e,
      0x361b91,
      0x36196e,
      0x2d104c,
      0x260b37,
      0x20082c,
      0x170421,
      0x14041f,
      0x11021d,
      0x10021b,
    ],
  ),
  // Below the picture, nearly black.
  _Row(
    [2, 1.6, 1.35, 1.22, 1.12, 1.07, 1.09, 1.1, 1.12, 1.13, 1.13],
    [
      0x100830,
      0x100830,
      0x0c0528,
      0x080214,
      0x020003,
      0x020002,
      0x000000,
      0x000000,
      0x000000,
      0x000000,
      0x000000,
    ],
  ),
];
