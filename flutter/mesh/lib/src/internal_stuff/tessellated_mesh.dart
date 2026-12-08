// Internal API, not meant to be used directly by package users.
// ignore_for_file: public_member_api_docs

import 'dart:typed_data';
import 'dart:ui' show VertexMode, Vertices;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:mesh/internal_stuff.dart';

class TessellatedMesh {
  /// Splits every side of a patch in [tessellation] segments.
  ///
  /// With a [verticalTessellation], that one is for the left and right sides
  /// of a patch, and [tessellation] is left for its top and bottom sides.
  TessellatedMesh({
    required int tessellation,
    int? verticalTessellation,
  }) : this._(
          RangeError.checkValueInInterval(
            tessellation,
            minTessellation,
            maxTessellation,
            'tessellation',
          ),
          RangeError.checkValueInInterval(
            verticalTessellation ?? tessellation,
            minTessellation,
            maxTessellation,
            'verticalTessellation',
          ),
        );

  TessellatedMesh._(this.tessellation, this.verticalTessellation)
      : _weights = _BernsteinWeights(tessellation),
        _verticalWeights = _BernsteinWeights(verticalTessellation),
        _indices = _gridIndices(tessellation, verticalTessellation),
        _positions = Float32List(
          (tessellation + 1) * (verticalTessellation + 1) * 2,
        );

  static const minTessellation = 1;

  static const maxTessellation = 254;

  /// The number of segments along the top and bottom sides of a patch.
  final int tessellation;

  /// The number of segments along the left and right sides of a patch.
  final int verticalTessellation;

  final _BernsteinWeights _weights;
  final _BernsteinWeights _verticalWeights;
  final Uint16List _indices;
  final Float32List _positions;
  Float32List? _textureCoordinates;

  @visibleForTesting
  Uint16List get debugIndices => _indices;

  int get floatsPerPatch => _positions.length;

  void writePatchGrid({
    required List<int> cornerIndices,
    required RenderedOMeshRect mesh,
    required Float32List output,
    int offset = 0,
  }) {
    final vertices = mesh.vertices;
    _writeGrid(
      vertices[cornerIndices[0]],
      vertices[cornerIndices[1]],
      vertices[cornerIndices[2]],
      vertices[cornerIndices[3]],
      output,
      offset,
    );
  }

  Vertices getVerticesForPatch({
    required List<int> cornerIndices,
    required RenderedOMeshRect verticesMesh,
    required Float32List textureCoordinates,
  }) {
    writePatchGrid(
      cornerIndices: cornerIndices,
      mesh: verticesMesh,
      output: _positions,
    );

    return getVerticesForGrid(
      positions: _positions,
      textureCoordinates: textureCoordinates,
    );
  }

  /// Returns the [Vertices] of a patch whose grid of [positions] was
  /// written by [writePatchGrid] already.
  Vertices getVerticesForGrid({
    required Float32List positions,
    required Float32List textureCoordinates,
  }) {
    return Vertices.raw(
      VertexMode.triangles,
      positions,
      textureCoordinates: textureCoordinates,
      indices: _indices,
    );
  }

  /// Returns a [Vertices] object with the given
  /// [cornerIndices], [verticesMesh] and [textureMesh].
  ///
  /// [tessellation] must match the one this mesh was created with.
  Vertices getTessellatedVerticesForPatch({
    required List<int> cornerIndices,
    required RenderedOMeshRect verticesMesh,
    required RenderedOMeshRect textureMesh,
    required int tessellation,
  }) {
    assert(
      tessellation == this.tessellation,
      'tessellation must match the one this mesh was created with',
    );
    final textureCoordinates =
        _textureCoordinates ??= Float32List(_positions.length);
    writePatchGrid(
      cornerIndices: cornerIndices,
      mesh: textureMesh,
      output: textureCoordinates,
    );
    return getVerticesForPatch(
      cornerIndices: cornerIndices,
      verticesMesh: verticesMesh,
      textureCoordinates: textureCoordinates,
    );
  }

  // This is the hottest function in the animated mesh gradient example.
  void _writeGrid(
    RenderedOVertex topLeft,
    RenderedOVertex topRight,
    RenderedOVertex bottomLeft,
    RenderedOVertex bottomRight,
    Float32List output,
    int offset,
  ) {
    // Thanks mr Paul de Casteljau
    final tlx = topLeft.p.dx;
    final tly = topLeft.p.dy;
    final trx = topRight.p.dx;
    final try_ = topRight.p.dy;
    final blx = bottomLeft.p.dx;
    final bly = bottomLeft.p.dy;
    final brx = bottomRight.p.dx;
    final bry = bottomRight.p.dy;

    final tlex = topLeft.east.dx;
    final tley = topLeft.east.dy;
    final trwx = topRight.west.dx;
    final trwy = topRight.west.dy;
    final blex = bottomLeft.east.dx;
    final bley = bottomLeft.east.dy;
    final brwx = bottomRight.west.dx;
    final brwy = bottomRight.west.dy;

    final tlsx = topLeft.south.dx - tlx;
    final tlsy = topLeft.south.dy - tly;
    final trsx = topRight.south.dx - trx;
    final trsy = topRight.south.dy - try_;
    final blnx = bottomLeft.north.dx - blx;
    final blny = bottomLeft.north.dy - bly;
    final brnx = bottomRight.north.dx - brx;
    final brny = bottomRight.north.dy - bry;

    final w = _weights;
    final wv = _verticalWeights;
    final side = tessellation + 1;
    final rows = verticalTessellation + 1;
    for (var col = 0; col < side; col++) {
      final u = w.t[col];
      final mu = 1.0 - u;
      final u0 = w.b0[col];
      final u1 = w.b1[col];
      final u2 = w.b2[col];
      final u3 = w.b3[col];

      final topX = u0 * tlx + u1 * tlex + u2 * trwx + u3 * trx;
      final topY = u0 * tly + u1 * tley + u2 * trwy + u3 * try_;
      final bottomX = u0 * blx + u1 * blex + u2 * brwx + u3 * brx;
      final bottomY = u0 * bly + u1 * bley + u2 * brwy + u3 * bry;
      final topControlX = tlsx * mu + trsx * u + topX;
      final topControlY = tlsy * mu + trsy * u + topY;
      final bottomControlX = blnx * mu + brnx * u + bottomX;
      final bottomControlY = blny * mu + brny * u + bottomY;

      for (var row = 0; row < rows; row++) {
        final v0 = wv.b0[row];
        final v1 = wv.b1[row];
        final v2 = wv.b2[row];
        final v3 = wv.b3[row];
        final i = offset + (row * side + col) * 2;
        output[i] =
            v0 * topX + v1 * topControlX + v2 * bottomControlX + v3 * bottomX;
        output[i + 1] =
            v0 * topY + v1 * topControlY + v2 * bottomControlY + v3 * bottomY;
      }
    }
  }

  /// How far the grid of a patch is from folding over itself.
  ///
  /// It is the smallest triangle of the grid written at [offset] of [grid],
  /// against the size its triangles have on average: one for a patch of even
  /// triangles, close to zero when one of them is squashed flat, and below
  /// zero when one is turned over, which is what a fold does.
  double foldMetric(Float32List grid, int offset) {
    final rowStep = (tessellation + 1) * 2;
    var smallest = double.infinity;
    var sum = 0.0;
    for (var row = 0; row < verticalTessellation; row++) {
      var i = offset + row * rowStep;
      var topLeftX = grid[i];
      var topLeftY = grid[i + 1];
      var bottomLeftX = grid[i + rowStep];
      var bottomLeftY = grid[i + rowStep + 1];
      for (var col = 0; col < tessellation; col++) {
        i += 2;
        final topRightX = grid[i];
        final topRightY = grid[i + 1];
        final bottomRightX = grid[i + rowStep];
        final bottomRightY = grid[i + rowStep + 1];

        // Twice the areas of the two triangles of the quad, which share the
        // diagonal from its top left to its bottom right.
        final diagonalX = bottomRightX - topLeftX;
        final diagonalY = bottomRightY - topLeftY;
        final upper = (topRightX - topLeftX) * diagonalY -
            (topRightY - topLeftY) * diagonalX;
        final lower = diagonalX * (bottomLeftY - topLeftY) -
            diagonalY * (bottomLeftX - topLeftX);
        if (upper < smallest) smallest = upper;
        if (lower < smallest) smallest = lower;
        sum += upper.abs() + lower.abs();

        topLeftX = topRightX;
        topLeftY = topRightY;
        bottomLeftX = bottomRightX;
        bottomLeftY = bottomRightY;
      }
    }
    if (sum == 0) return 0;
    return smallest * (2 * tessellation * verticalTessellation) / sum;
  }

  static Uint16List _gridIndices(int tessellation, int verticalTessellation) {
    final side = tessellation + 1;
    final indices = Uint16List(tessellation * verticalTessellation * 6);
    var i = 0;
    for (var row = 0; row < verticalTessellation; row++) {
      for (var col = 0; col < tessellation; col++) {
        final topLeft = row * side + col;
        indices
          ..[i++] = topLeft
          ..[i++] = topLeft + 1
          ..[i++] = topLeft + side + 1
          ..[i++] = topLeft
          ..[i++] = topLeft + side
          ..[i++] = topLeft + side + 1;
      }
    }
    return indices;
  }
}

class _BernsteinWeights {
  _BernsteinWeights(int tessellation)
      : t = Float64List(tessellation + 1),
        b0 = Float64List(tessellation + 1),
        b1 = Float64List(tessellation + 1),
        b2 = Float64List(tessellation + 1),
        b3 = Float64List(tessellation + 1) {
    for (var i = 0; i <= tessellation; i++) {
      final step = i / tessellation;
      final mt = 1.0 - step;
      t[i] = step;
      b0[i] = mt * mt * mt;
      b1[i] = mt * mt * step * 3;
      b2[i] = mt * step * step * 3;
      b3[i] = step * step * step;
    }
  }

  final Float64List t;
  final Float64List b0;
  final Float64List b1;
  final Float64List b2;
  final Float64List b3;
}
