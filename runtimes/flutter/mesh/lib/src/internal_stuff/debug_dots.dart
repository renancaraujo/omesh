import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Paints a white dot of [radius] on each of [centers], given as x and y
/// pairs, all in one draw.
///
/// Each dot is a triangle around the circle. A radial gradient makes the
/// triangle round, with an edge as soft as one physical pixel. A
/// [devicePixelRatio] that is not finite or not above 0 counts as 1.
void paintDotsAsTriangles(
  Canvas canvas,
  Float32List centers, {
  required double radius,
  required double devicePixelRatio,
}) {
  final dpr = devicePixelRatio;
  final halfPixel = 0.5 / (dpr.isFinite && dpr > 0 ? dpr : 1);
  final outer = radius + halfPixel;
  final inner = math.max<double>(0, radius - halfPixel);

  // The corners of a triangle around a circle of radius 1.
  final right = math.sqrt(3);
  final corners = [0.0, -2.0, right, 1.0, -right, 1.0];
  final count = corners.length;

  final positions = Float32List(centers.length ~/ 2 * count);
  final textureCoordinates = Float32List(positions.length);
  var i = 0;
  for (var center = 0; center < centers.length; center += 2) {
    final x = centers[center];
    final y = centers[center + 1];
    for (var corner = 0; corner < count; corner += 2) {
      final cornerX = corners[corner];
      final cornerY = corners[corner + 1];
      positions[i] = x + cornerX * outer;
      textureCoordinates[i++] = cornerX;
      positions[i] = y + cornerY * outer;
      textureCoordinates[i++] = cornerY;
    }
  }

  final vertices = Vertices.raw(
    VertexMode.triangles,
    positions,
    textureCoordinates: textureCoordinates,
  );
  const white = Color(0xffffffff);
  canvas.drawVertices(
    vertices,
    BlendMode.srcOver,
    Paint()
      ..shader = Gradient.radial(
        Offset.zero,
        1,
        [white, white, white.withValues(alpha: 0)],
        [0, inner / outer, 1],
      ),
  );
  vertices.dispose();
}
