import 'dart:math' as math;
import 'dart:ui';

import 'package:mesh/mesh.dart';

/// Short for [Color], which the gallery writes a lot of.
typedef C = Color;

const double tau = math.pi * 2;
const black = C(0xff000000);
const white = C(0xffffffff);

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t.clamp(0.0, 1.0))!;

/// [color] at a fraction of its opacity.
Color fade(Color color, double opacity) =>
    color.withValues(alpha: color.a * opacity.clamp(0.0, 1.0));

/// Walks through [stops] as [t] goes from 0 to 1.
Color ramp(List<Color> stops, double t) {
  final scaled = t.clamp(0.0, 1.0) * (stops.length - 1);
  final i = math.min(scaled.floor(), stops.length - 2);
  return Color.lerp(stops[i], stops[i + 1], scaled - i)!;
}

/// Like [ramp], but the last stop leads back to the first and [t] wraps.
Color loop(List<Color> stops, double t) {
  final scaled = (t - t.floorToDouble()) * stops.length;
  final i = scaled.floor() % stops.length;
  return Color.lerp(
    stops[i],
    stops[(i + 1) % stops.length],
    scaled - scaled.floorToDouble(),
  )!;
}

double lerpD(double a, double b, double t) => a + (b - a) * t;

/// A bump that is 1 at zero and falls off over [sigma].
double bell(double d, double sigma) => math.exp(-(d * d) / (2 * sigma * sigma));

/// Smoothstep, clamped to 0..1.
double smooth(double t) {
  final x = t.clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}

/// A stable pseudo-random value in 0..1 for a seed and a slot.
double hash(int seed, int slot) {
  final x = math.sin(seed * 127.1 + slot * 311.7) * 43758.5453;
  return x - x.floorToDouble();
}

/// Smooth one-dimensional noise in 0..1.
double noise(double x, [int seed = 0]) {
  final i = x.floor();
  return lerpD(hash(seed, i), hash(seed, i + 1), smooth(x - i));
}

/// The shortest signed turn from angle [b] to angle [a].
double turn(double a, double b) {
  var d = (a - b) % tau;
  if (d > math.pi) d -= tau;
  return d;
}

/// A mesh written vertex by vertex.
///
/// The library bends the edges of a mesh a little, towards the horizontal and
/// the vertical, wherever a vertex has no bezier handles. That suits loose,
/// hand-placed meshes. [straight] turns it off for meshes that are drawn with
/// a ruler.
OMeshRect grid(
  int width,
  int height, {
  required (double, double) Function(int c, int r) at,
  required Color? Function(int c, int r) color,
  Color? bg,
  bool smoothColors = true,
  bool straight = false,
  OMeshColorSpace? space,
}) {
  final mesh = OMeshRect(
    width: width,
    height: height,
    backgroundColor: bg,
    smoothColors: smoothColors,
    colorSpace: space,
    vertices: [
      for (var r = 0; r < height; r++)
        for (var c = 0; c < width; c++) at(c, r).v,
    ],
    colors: [
      for (var r = 0; r < height; r++)
        for (var c = 0; c < width; c++) color(c, r),
    ],
  );
  return straight ? straighten(mesh) : mesh;
}

/// Gives every vertex handles a third of the way to each neighbor, which
/// makes every edge of the mesh a straight line.
OMeshRect straighten(OMeshRect mesh) {
  final w = mesh.width;
  final h = mesh.height;

  OVertex? toward(OVertex v, int c, int r) {
    if (c < 0 || c >= w || r < 0 || r >= h) return null;
    final n = mesh.vertices[r * w + c];
    return OVertex(v.x + (n.x - v.x) / 3, v.y + (n.y - v.y) / 3);
  }

  return mesh.copyWith(
    vertices: [
      for (var r = 0; r < h; r++)
        for (var c = 0; c < w; c++)
          () {
            final v = mesh.vertices[r * w + c];
            return BezierOVertex(
              v.x,
              v.y,
              north: toward(v, c, r - 1),
              east: toward(v, c + 1, r),
              south: toward(v, c, r + 1),
              west: toward(v, c - 1, r),
            );
          }(),
    ],
  );
}

/// A mesh whose rows are curves.
///
/// [at] places a row at any point `u` along it, from 0 to 1. Columns sample
/// the rows at [us] (evenly, by default). Every vertex gets all four bezier
/// handles: along its row they follow the curve, measured from [at] itself,
/// so rows stay smooth however few columns there are; between rows they
/// point straight at the neighbor, so nothing is left for the library to
/// bend.
///
/// With [round] off, rows are straight from vertex to vertex too. With [flow]
/// on, columns curve through the rows instead of running straight between
/// them, which suits meshes that twist. A [closed] row ends where it started,
/// which makes rings.
OMeshRect surface({
  required int cols,
  required int rows,
  required Offset Function(int row, double u) at,
  required Color? Function(int row, int col, double u) color,
  List<double>? us,
  bool closed = false,
  bool round = true,
  bool flow = false,
  Color? bg,
  bool smoothColors = true,
  OMeshColorSpace? space,
}) {
  final u = us ?? [for (var c = 0; c < cols; c++) c / (cols - 1)];
  assert(u.length == cols, 'one u per column');
  const d = 0.0005;

  final points = [
    for (var row = 0; row < rows; row++)
      [for (var col = 0; col < cols; col++) at(row, u[col])],
  ];
  OVertex third(Offset from, Offset to) => OVertex(
        from.dx + (to.dx - from.dx) / 3,
        from.dy + (to.dy - from.dy) / 3,
      );

  final vertices = <OVertex>[];
  final colors = <Color?>[];
  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < cols; col++) {
      final p = points[row][col];
      // A closed row ends on the vertex it started from.
      colors.add(color(row, closed && col == cols - 1 ? 0 : col, u[col]));

      // The columns to either side, going around if the row is closed.
      final nextCol = col < cols - 1 ? col + 1 : (closed ? 1 : null);
      final prevCol = col > 0 ? col - 1 : (closed ? cols - 2 : null);

      OVertex? east;
      OVertex? west;
      if (round) {
        final before = at(row, u[col] - d);
        final after = at(row, u[col] + d);
        final tx = (after.dx - before.dx) / (2 * d);
        final ty = (after.dy - before.dy) / (2 * d);
        final next =
            col < cols - 1 ? u[col + 1] - u[col] : (closed ? u[1] - u[0] : 0.0);
        final prev = col > 0
            ? u[col] - u[col - 1]
            : (closed ? u[cols - 1] - u[cols - 2] : 0.0);
        east = OVertex(p.dx + tx * next / 3, p.dy + ty * next / 3);
        west = OVertex(p.dx - tx * prev / 3, p.dy - ty * prev / 3);
      } else {
        east = nextCol == null ? null : third(p, points[row][nextCol]);
        west = prevCol == null ? null : third(p, points[row][prevCol]);
      }

      var north = row > 0 ? third(p, points[row - 1][col]) : null;
      var south = row < rows - 1 ? third(p, points[row + 1][col]) : null;
      if (flow && row > 0 && row < rows - 1) {
        // Leave along the line between the rows above and below, so the
        // column bends through this vertex instead of turning a corner.
        final along = (points[row + 1][col] - points[row - 1][col]) / 6;
        north = OVertex(p.dx - along.dx, p.dy - along.dy);
        south = OVertex(p.dx + along.dx, p.dy + along.dy);
      }

      vertices.add(
        BezierOVertex(
          p.dx,
          p.dy,
          north: north,
          east: east,
          south: south,
          west: west,
        ),
      );
    }
  }

  return OMeshRect(
    width: cols,
    height: rows,
    backgroundColor: bg,
    smoothColors: smoothColors,
    colorSpace: space,
    vertices: vertices,
    colors: colors,
  );
}

/// A mesh laid out around a point: rows are rings, from the innermost out,
/// and columns are directions.
///
/// [squash] flattens the rings into ellipses and [tilt] turns them.
OMeshRect polar({
  required int segments,
  required int rings,
  required Offset Function(int ring) center,
  required double Function(int ring, double angle) radius,
  required Color? Function(int ring, int segment, double angle) color,
  double Function(int ring)? twist,
  double start = 0,
  double sweep = tau,
  List<double>? us,
  bool round = true,
  bool flow = false,
  double squash = 1,
  double tilt = 0,
  Color? bg,
  bool smoothColors = true,
  OMeshColorSpace? space,
}) {
  final cosT = math.cos(tilt);
  final sinT = math.sin(tilt);
  return surface(
    cols: us?.length ?? segments + 1,
    rows: rings,
    us: us,
    closed: (sweep.abs() - tau).abs() < 0.0001,
    round: round,
    flow: flow,
    bg: bg,
    smoothColors: smoothColors,
    space: space,
    at: (ring, u) {
      final nominal = start + sweep * u;
      final angle = nominal + (twist?.call(ring) ?? 0);
      final r = radius(ring, nominal);
      final c = center(ring);
      final x = r * math.cos(angle);
      final y = r * math.sin(angle) * squash;
      return Offset(c.dx + x * cosT - y * sinT, c.dy + x * sinT + y * cosT);
    },
    color: (ring, col, u) => color(ring, col, start + sweep * u),
  );
}

/// One row of a [bands] mesh: a height and a color, both along x.
class Edge {
  const Edge(this.y, this.color);

  /// An edge that is level and of one color.
  Edge.flat(double y, Color? color) : this((_) => y, (_) => color);

  final double Function(double x) y;
  final Color? Function(double x) color;
}

/// Two edges a hair apart: [above] stops and [below] starts with no blend
/// between them, which is how a mesh gradient gets a crisp line.
List<Edge> hard(
  double Function(double x) y,
  Color? Function(double x) above,
  Color? Function(double x) below,
) =>
    [Edge((x) => y(x) - 0.004, above), Edge(y, below)];

/// A mesh of [edges] that run across the picture, top to bottom.
OMeshRect bands(
  List<Edge> edges, {
  int cols = 7,
  List<double>? xs,
  bool round = true,
  Color? bg,
  bool smoothColors = true,
  OMeshColorSpace? space,
  double from = -0.05,
  double to = 1.05,
}) {
  return surface(
    cols: xs?.length ?? cols,
    rows: edges.length,
    us: xs == null ? null : [for (final x in xs) (x - from) / (to - from)],
    round: round,
    bg: bg,
    smoothColors: smoothColors,
    space: space,
    at: (row, u) {
      final x = lerpD(from, to, u);
      return Offset(x, edges[row].y(x));
    },
    color: (row, _, u) => edges[row].color(lerpD(from, to, u)),
  );
}

/// Like [bands], but the edges run down the picture, left to right; each
/// [Edge] gives an x and a color along y.
OMeshRect vbands(
  List<Edge> edges, {
  int rows = 7,
  List<double>? ys,
  bool round = true,
  Color? bg,
  bool smoothColors = true,
  OMeshColorSpace? space,
  double from = -0.05,
  double to = 1.05,
}) {
  return transpose(
    surface(
      cols: ys?.length ?? rows,
      rows: edges.length,
      us: ys == null ? null : [for (final y in ys) (y - from) / (to - from)],
      round: round,
      bg: bg,
      smoothColors: smoothColors,
      space: space,
      at: (row, u) {
        final y = lerpD(from, to, u);
        return Offset(edges[row].y(y), y);
      },
      color: (row, _, u) => edges[row].color(lerpD(from, to, u)),
    ),
  );
}

/// Swaps the rows and the columns of a mesh, bezier handles included.
OMeshRect transpose(OMeshRect mesh) {
  OVertex swap(OVertex v) => v is BezierOVertex
      ? BezierOVertex(
          v.x,
          v.y,
          north: v.west,
          east: v.south,
          south: v.east,
          west: v.north,
        )
      : v;

  return OMeshRect(
    width: mesh.height,
    height: mesh.width,
    backgroundColor: mesh.backgroundColor,
    fallbackColor: mesh.fallbackColor,
    smoothColors: mesh.smoothColors,
    colorSpace: mesh.colorSpace,
    vertices: [
      for (var r = 0; r < mesh.width; r++)
        for (var c = 0; c < mesh.height; c++)
          swap(mesh.vertices[c * mesh.width + r]),
    ],
    colors: [
      for (var r = 0; r < mesh.width; r++)
        for (var c = 0; c < mesh.height; c++) mesh.colors[c * mesh.width + r],
    ],
  );
}

/// A round patch of color: [stops] run from the middle to the rim, evenly.
OMeshRect disc(
  Offset center,
  double radius,
  List<Color> stops, {
  int segments = 8,
  double squash = 1,
  double tilt = 0,
  Color? bg,
}) {
  return polar(
    segments: segments,
    rings: stops.length,
    squash: squash,
    tilt: tilt,
    bg: bg,
    center: (_) => center,
    radius: (ring, _) => radius * ring / (stops.length - 1),
    color: (ring, _, __) => stops[ring],
  );
}
