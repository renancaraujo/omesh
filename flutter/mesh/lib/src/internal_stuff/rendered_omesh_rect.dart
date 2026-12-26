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
      meshWidth * mesh.height,
      (index) => RenderedOVertex._fromVertexOnMesh(
        index,
        meshWidth,
        mesh.height,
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
    int meshHeight,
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
    final toTheSouth = index + meshWidth < meshWidth * meshHeight
        ? normalizedVertices[index + meshWidth]
        : null;

    // Control points are inferred before the mesh is stretched over the rect,
    // which keeps the shape of the mesh the same on any aspect ratio.
    final (west, east) = _inferControlPoints(
      toTheWest,
      vertex,
      toTheEast,
      isBorder: toTheNorth == null || toTheSouth == null,
    );
    final (north, south) = _inferControlPoints(
      toTheNorth,
      vertex,
      toTheSouth,
      isBorder: toTheWest == null || toTheEast == null,
    );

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
  ///
  /// The control points never jump as a vertex moves. Where the line turns
  /// back on itself they are pulled in, down to the vertex where it goes back
  /// the exact way it came. Right next to a neighbor they point at their own
  /// neighbors instead.
  ///
  /// On the border of the mesh ([isBorder]) they also turn away from the
  /// bisector, and come closer to the vertex, where they would go too far into
  /// the painted area. An edge with both ends on a side of the area, or beyond
  /// it, then stays there. See [_holdAtTheSides].
  static (OVertex, OVertex) _inferControlPoints(
    OVertex? previous,
    OVertex vertex,
    OVertex? next, {
    required bool isBorder,
  }) {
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

    // On the bisector, each control point is a third of its own edge away.
    // Where the line turns back on itself the bisector is short, and it
    // points the other way as soon as the vertex crosses the line through
    // its neighbors. The control points are pulled in as it gets short, so
    // they go through the vertex instead of jumping across it.
    final turn = bisectorLength > 0
        ? _smoothStep(bisectorLength / _turnBackBisector) / bisectorLength
        : 0.0;
    var tangentX = bisectorX * turn;
    var tangentY = bisectorY * turn;
    final towardsPrevious = -inLength * _oneThird;
    final towardsNext = outLength * _oneThird;

    // Next to a neighbor, the direction of the short edge to it swings with
    // the smallest move, and the bisector with it. There the control points
    // let go of the bisector and point at their own neighbors, which is also
    // where they are when the vertex is right on a neighbor.
    final shorter = min(inLength, outLength);
    final longer = max(inLength, outLength);
    final onBisector =
        longer > 0 ? _smoothStep(shorter / (longer * _shortEdgeRatio)) : 0.0;
    final atNeighbors = _oneThird * (1 - onBisector);

    if (isBorder && onBisector > 0) {
      tangentX = _holdAtTheSides(
        tangentX,
        previous: previous.x,
        vertex: vertex.x,
        next: next.x,
        towardsPrevious: towardsPrevious,
        towardsNext: towardsNext,
      );
      tangentY = _holdAtTheSides(
        tangentY,
        previous: previous.y,
        vertex: vertex.y,
        next: next.y,
        towardsPrevious: towardsPrevious,
        towardsNext: towardsNext,
      );
    }

    return (
      OVertex(
        vertex.x + tangentX * towardsPrevious * onBisector - inX * atNeighbors,
        vertex.y + tangentY * towardsPrevious * onBisector - inY * atNeighbors,
      ),
      OVertex(
        vertex.x + tangentX * towardsNext * onBisector + outX * atNeighbors,
        vertex.y + tangentY * towardsNext * onBisector + outY * atNeighbors,
      ),
    );
  }

  /// Holds back one axis of the [tangent] of a vertex on the border of the
  /// mesh, so that neither of its control points goes deeper into the painted
  /// area, which spans from 0 to 1, than its edge may [_reach].
  ///
  /// The control points sit at [towardsPrevious] and [towardsNext] times the
  /// tangent from the [vertex]. They turn together, so the line still goes
  /// through the vertex without a kink.
  static double _holdAtTheSides(
    double tangent, {
    required double previous,
    required double vertex,
    required double next,
    required double towardsPrevious,
    required double towardsNext,
  }) {
    if (tangent > 0) {
      return min(
        tangent,
        min(
          (_reach(vertex, next) - vertex) / towardsNext,
          (1 - _reach(1 - vertex, 1 - previous) - vertex) / towardsPrevious,
        ),
      );
    }
    if (tangent < 0) {
      return max(
        tangent,
        max(
          (_reach(vertex, previous) - vertex) / towardsPrevious,
          (1 - _reach(1 - vertex, 1 - next) - vertex) / towardsNext,
        ),
      );
    }
    return tangent;
  }

  /// How deep the control points of an edge may go into the painted area from
  /// one of its sides, when the ends of the edge are [a] and [b] deep. With
  /// neither end inside, that is no further than the side.
  static double _reach(double a, double b) =>
      _reachPerDepth * max(0, max(a, b));

  /// How deep a control point on the border may go into the painted area, as a
  /// share of how deep the deeper end of its edge is.
  ///
  /// A higher value lets go of the control points sooner as a vertex moves in
  /// from a side, and makes them move faster while they catch up.
  static const double _reachPerDepth = 2;

  static const double _oneThird = 1 / 3;

  /// How short the bisector is when the control points start to be pulled
  /// in. It is 2 on a straight line and 0 where the line goes back the exact
  /// way it came, and this is within 9 degrees of that.
  ///
  /// A higher value makes the control points cross the vertex more slowly,
  /// and takes the round tip off more of the folds.
  static const double _turnBackBisector = 0.15;

  /// How long the shorter edge is, as a share of the longer one, when the
  /// control points are all the way on the bisector.
  static const double _shortEdgeRatio = 0.15;

  static OVertex _aThirdOfTheWay(OVertex from, OVertex to) =>
      _partOfTheWay(from, to, _oneThird);

  static OVertex _partOfTheWay(OVertex from, OVertex to, double part) =>
      OVertex(
        from.x + (to.x - from.x) * part,
        from.y + (to.y - from.y) * part,
      );

  /// Eases from 0 to 1 as [x] goes from 0 to 1, with no kink at either end.
  static double _smoothStep(double x) {
    final t = x.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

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
