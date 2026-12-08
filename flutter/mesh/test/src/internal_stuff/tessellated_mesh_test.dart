import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

Offset _referencePoint(List<RenderedOVertex> corners, double u, double v) {
  final [topLeft, topRight, bottomLeft, bottomRight] = corners;
  Offset lerp(Offset a, Offset b, double t) => a * (1.0 - t) + b * t;
  Offset bezier(Offset p1, Offset c1, Offset c2, Offset p2, double t) {
    final mt = 1.0 - t;
    final mt2 = mt * mt;
    final mt3 = mt2 * mt;
    final t3 = t * t * t;
    return Offset(
      mt3 * p1.dx + c1.dx * mt2 * t * 3 + c2.dx * mt * t * t * 3 + p2.dx * t3,
      mt3 * p1.dy + c1.dy * mt2 * t * 3 + c2.dy * mt * t * t * 3 + p2.dy * t3,
    );
  }

  // A Coons patch: opposite edges blended, minus what the corners add twice.
  final top = bezier(topLeft.p, topLeft.east, topRight.west, topRight.p, u);
  final bottom = bezier(
    bottomLeft.p,
    bottomLeft.east,
    bottomRight.west,
    bottomRight.p,
    u,
  );
  final left =
      bezier(topLeft.p, topLeft.south, bottomLeft.north, bottomLeft.p, v);
  final right = bezier(
    topRight.p,
    topRight.south,
    bottomRight.north,
    bottomRight.p,
    v,
  );
  final flat = lerp(
    lerp(topLeft.p, topRight.p, u),
    lerp(bottomLeft.p, bottomRight.p, u),
    v,
  );
  return lerp(top, bottom, v) + lerp(left, right, u) - flat;
}

final _mesh = OMeshRect(
  width: 3,
  height: 3,
  vertices: [
    (0.0, 0.0).v, (0.5, 0.1).v, (1.0, 0.0).v, //
    (0.1, 0.5).v,
    (0.6, 0.4).v.bezier(east: (0.9, 0.5).v, west: (0.2, 0.3).v),
    (1.0, 0.6).v, //
    (0.0, 1.0).v, (0.4, 0.9).v, (1.0, 1.0).v, //
  ],
  colors: List.filled(9, null),
);

void main() {
  group('$TessellatedMesh', () {
    final rendered = RenderedOMeshRect(
      mesh: _mesh,
      rect: const Rect.fromLTWH(10, 20, 300, 200),
    );

    for (final tessellation in [1, 2, 7, 12, 13, 20, 30]) {
      test('matches the reference evaluation at tessellation $tessellation',
          () {
        final tessellated = TessellatedMesh(tessellation: tessellation);
        final side = tessellation + 1;
        for (final cornerIndices in const [
          [0, 1, 3, 4],
          [4, 5, 7, 8],
        ]) {
          final grid = Float32List(tessellated.floatsPerPatch);
          tessellated.writePatchGrid(
            cornerIndices: cornerIndices,
            mesh: rendered,
            output: grid,
          );
          final corners = [
            for (final index in cornerIndices) rendered.vertices[index],
          ];
          for (var row = 0; row < side; row++) {
            for (var col = 0; col < side; col++) {
              final expected = _referencePoint(
                corners,
                col / tessellation,
                row / tessellation,
              );
              final i = (row * side + col) * 2;
              expect(grid[i], closeTo(expected.dx, 1e-3));
              expect(grid[i + 1], closeTo(expected.dy, 1e-3));
            }
          }
        }
      });
    }

    test('matches the reference evaluation with a level of its own for rows',
        () {
      const columns = 7;
      const rows = 20;
      final tessellated = TessellatedMesh(
        tessellation: columns,
        verticalTessellation: rows,
      );
      expect(tessellated.tessellation, columns);
      expect(tessellated.verticalTessellation, rows);
      expect(tessellated.floatsPerPatch, (columns + 1) * (rows + 1) * 2);

      const cornerIndices = [4, 5, 7, 8];
      final grid = Float32List(tessellated.floatsPerPatch);
      tessellated.writePatchGrid(
        cornerIndices: cornerIndices,
        mesh: rendered,
        output: grid,
      );
      final corners = [
        for (final index in cornerIndices) rendered.vertices[index],
      ];
      for (var row = 0; row <= rows; row++) {
        for (var col = 0; col <= columns; col++) {
          final expected = _referencePoint(corners, col / columns, row / rows);
          final i = (row * (columns + 1) + col) * 2;
          expect(grid[i], closeTo(expected.dx, 1e-3));
          expect(grid[i + 1], closeTo(expected.dy, 1e-3));
        }
      }
    });

    test('patches with different levels share their border bit for bit', () {
      Float32List grid(List<int> cornerIndices, int columns, int rows) {
        final tessellated = TessellatedMesh(
          tessellation: columns,
          verticalTessellation: rows,
        );
        final grid = Float32List(tessellated.floatsPerPatch);
        tessellated.writePatchGrid(
          cornerIndices: cornerIndices,
          mesh: rendered,
          output: grid,
        );
        return grid;
      }

      // Side by side: one level for the rows of both, and a level of its own
      // for the columns of each.
      const rows = 16;
      const leftColumns = 12;
      const rightColumns = 48;
      final left = grid(const [3, 4, 6, 7], leftColumns, rows);
      final right = grid(const [4, 5, 7, 8], rightColumns, rows);
      for (var row = 0; row <= rows; row++) {
        final l = (row * (leftColumns + 1) + leftColumns) * 2;
        final r = row * (rightColumns + 1) * 2;
        expect(left[l], right[r], reason: 'x of row $row');
        expect(left[l + 1], right[r + 1], reason: 'y of row $row');
      }

      // One above the other: one level for the columns of both, and a level
      // of its own for the rows of each.
      const columns = 24;
      const topRows = 12;
      const bottomRows = 32;
      final top = grid(const [1, 2, 4, 5], columns, topRows);
      final bottom = grid(const [4, 5, 7, 8], columns, bottomRows);
      for (var col = 0; col <= columns; col++) {
        final t = (topRows * (columns + 1) + col) * 2;
        final b = col * 2;
        expect(top[t], bottom[b], reason: 'x of column $col');
        expect(top[t + 1], bottom[b + 1], reason: 'y of column $col');
      }
    });

    test('treats rows and columns alike', () {
      // A patch with x and y swapped, which also swaps its rows with its
      // columns, has to come out as the same points with x and y swapped.
      RenderedOVertex flip(RenderedOVertex v) => RenderedOVertex(
            p: Offset(v.p.dy, v.p.dx),
            north: Offset(v.west.dy, v.west.dx),
            east: Offset(v.south.dy, v.south.dx),
            south: Offset(v.east.dy, v.east.dx),
            west: Offset(v.north.dy, v.north.dx),
          );
      final flipped = RenderedOMeshRect(
        mesh: OMeshRect(
          width: 2,
          height: 2,
          vertices: [(0, 0).v, (1, 0).v, (0, 1).v, (1, 1).v],
          colors: List.filled(4, null),
        ),
        rect: const Rect.fromLTWH(0, 0, 1, 1),
      );
      // Top left, top right, bottom left and bottom right of the flipped
      // patch are top left, bottom left, top right and bottom right of the
      // original one.
      for (final (i, index) in const [4, 7, 5, 8].indexed) {
        flipped.vertices[i] = flip(rendered.vertices[index]);
      }

      const tessellation = 8;
      const side = tessellation + 1;
      final tessellated = TessellatedMesh(tessellation: tessellation);
      final grid = Float32List(tessellated.floatsPerPatch);
      final flippedGrid = Float32List(tessellated.floatsPerPatch);
      tessellated
        ..writePatchGrid(
          cornerIndices: const [4, 5, 7, 8],
          mesh: rendered,
          output: grid,
        )
        ..writePatchGrid(
          cornerIndices: const [0, 1, 2, 3],
          mesh: flipped,
          output: flippedGrid,
        );
      for (var row = 0; row < side; row++) {
        for (var col = 0; col < side; col++) {
          final i = (row * side + col) * 2;
          final j = (col * side + row) * 2;
          expect(flippedGrid[j], closeTo(grid[i + 1], 1e-3));
          expect(flippedGrid[j + 1], closeTo(grid[i], 1e-3));
        }
      }
    });

    test('writes at the given offset', () {
      final tessellated = TessellatedMesh(tessellation: 2);
      final grid = Float32List(tessellated.floatsPerPatch * 2);
      tessellated.writePatchGrid(
        cornerIndices: const [0, 1, 3, 4],
        mesh: rendered,
        output: grid,
        offset: tessellated.floatsPerPatch,
      );
      expect(grid.take(tessellated.floatsPerPatch), everyElement(0));
      expect(grid[tessellated.floatsPerPatch], rendered.vertices[0].p.dx);
    });

    test('draws each quad as two triangles sharing its main diagonal', () {
      expect(TessellatedMesh(tessellation: 1).debugIndices, [0, 1, 3, 0, 2, 3]);
      expect(TessellatedMesh(tessellation: 2).debugIndices, [
        0, 1, 4, 0, 3, 4, //
        1, 2, 5, 1, 4, 5, //
        3, 4, 7, 3, 6, 7, //
        4, 5, 8, 4, 7, 8, //
      ]);
    });

    test('draws a grid with a level of its own for rows', () {
      expect(
        TessellatedMesh(tessellation: 2, verticalTessellation: 1).debugIndices,
        [
          0, 1, 4, 0, 3, 4, //
          1, 2, 5, 1, 4, 5, //
        ],
      );
      expect(
        TessellatedMesh(tessellation: 1, verticalTessellation: 2).debugIndices,
        [
          0, 1, 3, 0, 2, 3, //
          2, 3, 5, 2, 4, 5, //
        ],
      );
    });

    test('accepts tessellations from 1 to 254', () {
      expect(() => TessellatedMesh(tessellation: 0), throwsRangeError);
      expect(() => TessellatedMesh(tessellation: -1), throwsRangeError);
      expect(() => TessellatedMesh(tessellation: 255), throwsRangeError);
      expect(
        () => TessellatedMesh(tessellation: 12, verticalTessellation: 0),
        throwsRangeError,
      );
      expect(
        () => TessellatedMesh(tessellation: 12, verticalTessellation: 255),
        throwsRangeError,
      );

      final indices = TessellatedMesh(tessellation: 254).debugIndices;
      expect(indices.length, 254 * 254 * 6);
      expect(indices.reduce((a, b) => a > b ? a : b), 255 * 255 - 1);
      expect(indices, isNot(contains(0xFFFF)));
    });

    test('the legacy method builds vertices', () {
      final tessellated = TessellatedMesh(tessellation: 12);
      expect(
        () => tessellated.getTessellatedVerticesForPatch(
          cornerIndices: const [0, 1, 3, 4],
          verticesMesh: rendered,
          textureMesh: rendered,
          tessellation: 12,
        ).dispose(),
        returnsNormally,
      );
    });

    test('the legacy method rejects another tessellation', () {
      final tessellated = TessellatedMesh(tessellation: 12);
      expect(
        () => tessellated.getTessellatedVerticesForPatch(
          cornerIndices: const [0, 1, 3, 4],
          verticesMesh: rendered,
          textureMesh: rendered,
          tessellation: 8,
        ),
        throwsAssertionError,
      );
    });

    test('builds vertices from a grid written before', () {
      final tessellated = TessellatedMesh(
        tessellation: 4,
        verticalTessellation: 6,
      );
      final grid = Float32List(tessellated.floatsPerPatch * 2);
      tessellated.writePatchGrid(
        cornerIndices: const [0, 1, 3, 4],
        mesh: rendered,
        output: grid,
        offset: tessellated.floatsPerPatch,
      );
      expect(
        () => tessellated
            .getVerticesForGrid(
              positions: Float32List.sublistView(
                grid,
                tessellated.floatsPerPatch,
              ),
              textureCoordinates: Float32List(tessellated.floatsPerPatch),
            )
            .dispose(),
        returnsNormally,
      );
    });
  });

  group('foldMetric', () {
    const tessellation = 12;
    final tessellated = TessellatedMesh(tessellation: tessellation);

    /// The metric of the only patch of a mesh with these corners: top left,
    /// top right, bottom left and bottom right.
    double metric(List<OVertex> corners, {int offset = 0}) {
      final rendered = RenderedOMeshRect(
        mesh: OMeshRect(
          width: 2,
          height: 2,
          vertices: corners,
          colors: List.filled(4, null),
        ),
        rect: const Rect.fromLTWH(10, 20, 300, 200),
      );
      final grid = Float32List(offset + tessellated.floatsPerPatch);
      tessellated.writePatchGrid(
        cornerIndices: const [0, 1, 2, 3],
        mesh: rendered,
        output: grid,
        offset: offset,
      );
      return tessellated.foldMetric(grid, offset);
    }

    test('is one for a patch of even triangles', () {
      expect(
        metric([(0, 0).v, (1, 0).v, (0, 1).v, (1, 1).v]),
        closeTo(1, 1e-4),
      );
    });

    test('goes down as a corner is pushed in', () {
      final pushed = metric([(0, 0).v, (1, 0).v, (0, 1).v, (0.6, 0.6).v]);
      final pushedFurther =
          metric([(0, 0).v, (1, 0).v, (0, 1).v, (0.52, 0.52).v]);
      expect(pushed, inExclusiveRange(0, 1));
      expect(pushedFurther, inExclusiveRange(0, pushed));
    });

    test('is below zero for a patch that folds over itself', () {
      // The bottom corners swapped: the sides cross each other.
      expect(
        metric([(0, 0).v, (1, 0).v, (1, 1).v, (0, 1).v]),
        lessThan(0),
      );
    });

    test('is minus one for an even patch turned over', () {
      // Left and right swapped: every triangle faces the other way.
      expect(
        metric([(1, 0).v, (0, 0).v, (1, 1).v, (0, 1).v]),
        closeTo(-1, 1e-4),
      );
    });

    test('is zero for a patch with no area', () {
      expect(metric(List.filled(4, (0.5, 0.5).v)), 0);
    });

    test('reads the grid at the given offset', () {
      final corners = [(0, 0).v, (1, 0).v, (0, 1).v, (0.6, 0.6).v];
      expect(metric(corners, offset: 14), metric(corners));
    });
  });
}
