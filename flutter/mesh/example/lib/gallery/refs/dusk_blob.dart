import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 19;

/// Height of the picture, in widths.
const double _tall = 1 / _aspect;

/// How far a soft edge has gone at [y] (in widths of the light), as the
/// square of a distance: a bell near the middle, whose tail is [tail]
/// times as long. Below 1 it reaches black sooner; above 1 it leaves a
/// long haze.
double _edge(double y, double tail) {
  final u = y * y;
  return u * (1 + u) / (1 + tail * tail * u);
}

/// A soft oval that is 1 at its middle and fades to 0.
///
/// Distances are in widths: `a` along the diagonal (positive towards the
/// upper right) and `b` across it (positive towards the lower right). The
/// oval reaches [back] and [front] along and [width] across. Ahead of its
/// middle it bends across by [bend] times the square of the distance.
class _Oval {
  const _Oval({
    required this.back,
    required this.front,
    required this.width,
    this.along = 0,
    this.across = 0,
    this.bend = 0,
  });

  final double along;
  final double across;
  final double back;
  final double front;
  final double width;
  final double bend;

  double at(double a, double b, double spread) {
    final x = (a - along) / (a < along ? back : front);
    final ahead = math.max(0, a - along);
    final y = (b - across - bend * ahead * ahead) / (width * spread);
    return math.exp(-0.5 * (x * x + y * y));
  }
}

/// The pool of light, carried by blue: long towards the lower left, where
/// it leaves the picture, and rounded at the upper right. Above its axis it
/// fades quickly; below, it swells out under the middle and fades with
/// [haze].
double _pool(double a, double b, double spread, double haze) {
  final x = a / (a < 0 ? 0.9 : 0.41);
  final swell = 0.065 * math.exp(-0.5 * math.pow((a - 0.3) / 0.3, 2));
  final t = b < 0
      ? _edge(b / (0.31 * spread), 0.8)
      : _edge(b / ((0.37 + swell) * spread), haze);
  return math.exp(-0.5 * math.pow(x * x + t, 1.45));
}

/// More blue at the upper end, turning towards the right edge.
const _end = _Oval(
  along: 0.42,
  across: 0.06,
  back: 0.3,
  front: 0.3,
  width: 0.22,
  bend: 1.5,
);

/// Where red joins in and turns the violet pink: low and towards the back.
const _pink = _Oval(across: 0.02, back: 0.6, front: 0.29, width: 0.28);

/// Where green joins in and turns it lilac: the middle of the pool.
const _lilac = _Oval(along: 0.13, back: 0.45, front: 0.24, width: 0.25);

/// The light at a point. Red and green are fractions of blue, so wherever
/// the light fades, it fades through the same violet to black.
Color _shade(double a, double b, double spread, double haze) {
  final pool = _pool(a, b, spread, haze);
  // The end only lights what the pool leaves dark, so the two never add up
  // to more than the middle of the pool.
  final blue = 0.88 * (pool + 0.92 * _end.at(a, b, spread) * (1 - pool));
  return Color.from(
    alpha: 1,
    red: blue * (0.38 + 0.6 * _pink.at(a, b, spread)),
    green: blue * (0.19 + 0.48 * _lilac.at(a, b, spread)),
    blue: blue,
  );
}

/// Where the columns stand along the diagonal, in widths; closer together
/// where the violet end falls away.
const _columns = <double>[
  -1.25, -1, -0.8, -0.62, -0.45, -0.3, -0.18, -0.08, 0, 0.08, //
  0.18, 0.3, 0.38, 0.45, 0.52, 0.6, 0.68, 0.76, 0.85, 0.94, 1.2,
];

/// Where the rows run across the diagonal, in widths at a spread of 1;
/// closest together over the crest of the light.
const _rows = <double>[
  -0.7, -0.57, -0.46, -0.36, -0.27, -0.18, -0.1, -0.04, 0, 0.04, 0.1, //
  0.18, 0.27, 0.36, 0.46, 0.57, 0.7, 0.85, 1, 1.2,
];

/// A rectangular grid turned to [d] around [o] (both in widths), with a
/// straight column at every distance in [along] and a straight row at every
/// distance in [across], colored by [shade].
///
/// The patches blend their corner colors linearly (`smoothColors: false`,
/// in linear RGB), which on its own would leave a faint crease at every
/// row. So each handle is as long as it must be for the colors to leave its
/// vertex at the slope [shade] has there, as near as one length can serve
/// all three channels: short where the light changes quickly, long where it
/// is nearly flat. That only holds for a linear blend of the stored RGB:
/// with smooth colors or another color space the creases come back.
OMeshRect _sheet({
  required List<double> along,
  required List<double> across,
  required Offset o,
  required Offset d,
  required Color Function(double a, double b) shade,
}) {
  final n = Offset(-d.dy, d.dx);
  const e = 0.001;
  final rows = across.length;
  final cols = along.length;

  final colors = [
    for (final b in across) [for (final a in along) shade(a, b)],
  ];
  List<double> rate(Color lo, Color hi) => [
        (hi.r - lo.r) / (2 * e),
        (hi.g - lo.g) / (2 * e),
        (hi.b - lo.b) / (2 * e),
      ];
  List<double> slopeA(int c, int r) =>
      rate(shade(along[c] - e, across[r]), shade(along[c] + e, across[r]));
  List<double> slopeB(int c, int r) =>
      rate(shade(along[c], across[r] - e), shade(along[c], across[r] + e));

  // The handles out of the start and into the end of one side of a patch.
  (double, double) reach(
    double span,
    Color from,
    Color to,
    List<double> slopeFrom,
    List<double> slopeTo,
  ) {
    final rise = [to.r - from.r, to.g - from.g, to.b - from.b];
    final squares = rise.fold<double>(0, (sum, x) => sum + x * x);
    double one(List<double> slope) {
      if (squares < 1e-8) return span / 3;
      var dot = 0.0;
      for (var i = 0; i < 3; i++) {
        dot += rise[i] * slope[i];
      }
      // A linear blend leaves its vertex at rise / (3 * handle).
      final h = squares / (3 * dot);
      if (!h.isFinite || h <= 0) return span * 0.9;
      return h.clamp(span * 0.04, span * 0.9);
    }

    var h0 = one(slopeFrom);
    var h1 = one(slopeTo);
    // Keep the two handles from crossing, which would fold the patch.
    final total = h0 + h1;
    if (total > span * 0.95) {
      h0 *= span * 0.95 / total;
      h1 *= span * 0.95 / total;
    }
    return (h0, h1);
  }

  final east = List.generate(rows, (_) => List<double>.filled(cols, 0));
  final west = List.generate(rows, (_) => List<double>.filled(cols, 0));
  final south = List.generate(rows, (_) => List<double>.filled(cols, 0));
  final north = List.generate(rows, (_) => List<double>.filled(cols, 0));
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols - 1; c++) {
      final (h0, h1) = reach(
        along[c + 1] - along[c],
        colors[r][c],
        colors[r][c + 1],
        slopeA(c, r),
        slopeA(c + 1, r),
      );
      east[r][c] = h0;
      west[r][c + 1] = h1;
    }
  }
  for (var c = 0; c < cols; c++) {
    for (var r = 0; r < rows - 1; r++) {
      final (h0, h1) = reach(
        across[r + 1] - across[r],
        colors[r][c],
        colors[r + 1][c],
        slopeB(c, r),
        slopeB(c, r + 1),
      );
      south[r][c] = h0;
      north[r + 1][c] = h1;
    }
  }

  OVertex at(Offset p) => OVertex(p.dx, p.dy / _tall);

  BezierOVertex vertex(int r, int c) {
    final p = o + d * along[c] + n * across[r];
    final v = at(p);
    return BezierOVertex(
      v.x,
      v.y,
      north: r > 0 ? at(p - n * north[r][c]) : null,
      east: c < cols - 1 ? at(p + d * east[r][c]) : null,
      south: r < rows - 1 ? at(p + n * south[r][c]) : null,
      west: c > 0 ? at(p - d * west[r][c]) : null,
    );
  }

  return OMeshRect(
    width: cols,
    height: rows,
    backgroundColor: black,
    smoothColors: false,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++) vertex(r, c),
    ],
    colors: [
      for (final row in colors) ...row,
    ],
  );
}

final GalleryEntry duskBlobEntry = still(
  'Lilac Hour',
  'Light on a wall, on a tilted grid of straight rows. Blue spreads as one '
      'soft oval, red and green are fractions of it that rise low on the left '
      'and in the middle, and every handle is sized so that no row leaves a '
      'crease.',
  (k) {
    final spread = 0.74 + k[0] * 0.4;
    final haze = 0.6 + k[1] * 0.8;
    const angle = 49 * math.pi / 180;
    return _sheet(
      along: _columns,
      // The rows close up as the light narrows, so that every width is
      // sampled as finely; the first and last always reach past the frame.
      across: [-0.95, for (final b in _rows) b * spread, 1.8],
      o: const Offset(0.32, 0.95),
      d: Offset(math.cos(angle), -math.sin(angle)),
      shade: (a, b) => _shade(a, b, spread, haze),
    );
  },
  knobs: const [Knob('Spread', 0.5), Knob('Haze', 0.3)],
  tessellation: 6,
  aspect: _aspect,
);
