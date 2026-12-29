import 'dart:ui';

import 'package:mesh/internal_stuff.dart';

/// The edges of the patches of [rendered]: a curve along each row of
/// vertices, then one along each column.
Path patchEdges(RenderedOMeshRect rendered) {
  final width = rendered.mesh.width;
  final height = rendered.mesh.height;
  final vertices = rendered.vertices;
  final path = Path();

  for (var row = 0; row < height; row++) {
    var from = vertices[row * width];
    path.moveTo(from.p.dx, from.p.dy);
    for (var column = 1; column < width; column++) {
      final to = vertices[row * width + column];
      path.cubicTo(
        from.east.dx,
        from.east.dy,
        to.west.dx,
        to.west.dy,
        to.p.dx,
        to.p.dy,
      );
      from = to;
    }
  }

  for (var column = 0; column < width; column++) {
    var from = vertices[column];
    path.moveTo(from.p.dx, from.p.dy);
    for (var row = 1; row < height; row++) {
      final to = vertices[row * width + column];
      path.cubicTo(
        from.south.dx,
        from.south.dy,
        to.north.dx,
        to.north.dy,
        to.p.dx,
        to.p.dy,
      );
      from = to;
    }
  }

  return path;
}
