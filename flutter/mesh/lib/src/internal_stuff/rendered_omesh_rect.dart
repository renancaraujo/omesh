import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:mesh/mesh.dart';

/// A version of [OMeshRect] after rendered into a rectangualar area.
///
/// Vertices are non-normalized to positions relative to a [ui.Rect].
///
/// Bezier control points are inferred from the positions of the
/// sorrounding vertices.

class RenderedOMeshRect {
  /// Creates a new [RenderedOMeshRect] from a [OMeshRect] and a [ui.Rect].
  RenderedOMeshRect({
    required this.mesh,
    required ui.Rect rect,
    List<OVertex>? normalizedVerticesOverride,
  }) {
    final normalizedVertices = normalizedVerticesOverride ?? mesh.vertices;
    final meshWidth = mesh.width;

    vertices = List.generate(
      growable: false,
      normalizedVertices.length,
      (index) => RenderedOVertex._fromVertexOnMesh(
        index,
        meshWidth,
        normalizedVertices,
        rect,
      ),
    );
  }

  /// The mesh that was rendered.
  final OMeshRect mesh;

  /// The vertices of the mesh after rendering.
  late final List<RenderedOVertex> vertices;
}

/// A vertex after being rendered into a rectangular area.
///
/// Control points are inferred from the positions of the sorrounding vertices
/// on a [RenderedOMeshRect].
///
/// The position of the vertex [p] is not normalized.
@immutable
class RenderedOVertex {
  /// Creates a new [RenderedOVertex] with the given
  /// [p], [north], [east], [south], and [west] values.
  const RenderedOVertex({
    required this.p,
    required this.north,
    required this.east,
    required this.south,
    required this.west,
  });

  factory RenderedOVertex._fromVertexOnMesh(
    int index,
    int meshWidth,
    List<OVertex> normalizedVertices,
    ui.Rect rect,
  ) {
    final vertex = normalizedVertices[index];
    final column = index % meshWidth;

    final toTheWest = column > 0 ? normalizedVertices[index - 1] : null;
    final toTheEast =
        column < meshWidth - 1 ? normalizedVertices[index + 1] : null;
    final toTheNorth =
        index >= meshWidth ? normalizedVertices[index - meshWidth] : null;
    final toTheSouth = index + meshWidth < normalizedVertices.length
        ? normalizedVertices[index + meshWidth]
        : null;

    // Control points are inferred before the mesh is stretched over the rect,
    // which keeps the shape of the mesh the same on any aspect ratio.
    final (west, east) = _inferControlPoints(toTheWest, vertex, toTheEast);
    final (north, south) = _inferControlPoints(toTheNorth, vertex, toTheSouth);

    final bezier = vertex is BezierOVertex ? vertex : null;

    ui.Offset within(OVertex v) => ui.Offset(
          v.x * rect.width + rect.left,
          v.y * rect.height + rect.top,
        );

    return RenderedOVertex(
      p: within(vertex),
      north: within(bezier?.north ?? north),
      east: within(bezier?.east ?? east),
      south: within(bezier?.south ?? south),
      west: within(bezier?.west ?? west),
    );
  }

  /// Infers the control points of [vertex] along a row or a column of the
  /// mesh: the one towards [previous] and the one towards [next].
  ///
  /// Both sit on the bisector of the angle the line makes on [vertex], each a
  /// third of the way to its own neighbor. The line then goes through the
  /// vertex without a kink, wherever the neighbors are, which is what keeps
  /// the mesh in shape when it is folded over itself.
  ///
  /// A vertex at the end of the line points at its only neighbor.
  static (OVertex, OVertex) _inferControlPoints(
    OVertex? previous,
    OVertex vertex,
    OVertex? next,
  ) {
    if (previous == null) {
      return (
        vertex,
        next == null ? vertex : _aThirdOfTheWay(vertex, next),
      );
    }
    if (next == null) {
      return (_aThirdOfTheWay(vertex, previous), vertex);
    }

    final inX = vertex.x - previous.x;
    final inY = vertex.y - previous.y;
    final outX = next.x - vertex.x;
    final outY = next.y - vertex.y;
    final inLength = sqrt(inX * inX + inY * inY);
    final outLength = sqrt(outX * outX + outY * outY);

    // The directions the line arrives and leaves in, added up. A neighbor on
    // the very spot of the vertex has no direction to add.
    var bisectorX = 0.0;
    var bisectorY = 0.0;
    if (inLength > 0) {
      bisectorX += inX / inLength;
      bisectorY += inY / inLength;
    }
    if (outLength > 0) {
      bisectorX += outX / outLength;
      bisectorY += outY / outLength;
    }
    final bisectorLength = sqrt(bisectorX * bisectorX + bisectorY * bisectorY);
    if (bisectorLength < 1e-9) {
      // The line goes back the exact way it came, so no side is the bisector.
      return (
        _aThirdOfTheWay(vertex, previous),
        _aThirdOfTheWay(vertex, next),
      );
    }

    final towardsPrevious = -inLength * _oneThird / bisectorLength;
    final towardsNext = outLength * _oneThird / bisectorLength;
    return (
      OVertex(
        vertex.x + bisectorX * towardsPrevious,
        vertex.y + bisectorY * towardsPrevious,
      ),
      OVertex(
        vertex.x + bisectorX * towardsNext,
        vertex.y + bisectorY * towardsNext,
      ),
    );
  }

  static const double _oneThird = 1 / 3;

  static OVertex _aThirdOfTheWay(OVertex from, OVertex to) => OVertex(
        from.x + (to.x - from.x) * _oneThird,
        from.y + (to.y - from.y) * _oneThird,
      );

  /// The position of the vertex.
  final ui.Offset p;

  /// The control point for the north direction.
  final ui.Offset north;

  /// The control point for the east direction.
  final ui.Offset east;

  /// The control point for the south direction.
  final ui.Offset south;

  /// The control point for the west direction.
  final ui.Offset west;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is RenderedOVertex &&
        other.p == p &&
        other.north == north &&
        other.east == east &&
        other.south == south &&
        other.west == west;
  }

  @override
  int get hashCode => Object.hash(p, north, east, south, west);

  @override
  String toString() {
    return '''
RenderedOVertex(p: $p, north: $north, east: $east, south: $south, west: $west)''';
  }
}
