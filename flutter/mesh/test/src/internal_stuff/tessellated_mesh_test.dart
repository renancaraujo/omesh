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

    group('paint order', () {
      const rect = Rect.fromLTWH(0, 0, 100, 100);

      Uint16List paintOrder(OMeshRect patch, {int tessellation = 2}) =>
          TessellatedMesh(tessellation: tessellation).debugPaintOrderForPatch(
            cornerIndices: const [0, 1, 2, 3],
            verticesMesh: RenderedOMeshRect(mesh: patch, rect: rect),
          );

      OMeshRect patch(List<OVertex> vertices) => OMeshRect(
            width: 2,
            height: 2,
            vertices: vertices,
            colors: List.filled(4, null),
          );

      List<List<int>> triangles(Uint16List indices) => [
            for (var i = 0; i < indices.length; i += 3)
              indices.sublist(i, i + 3),
          ];

      test('goes along each row when the patch leans back', () {
        // Going along a row moves the patch up it: to the left, which is
        // where the rows above are.
        final order = paintOrder(
          patch([(0.3, 0).v, (1.3, 0).v, (0, 1).v, (1, 1).v]),
        );

        expect(order, TessellatedMesh(tessellation: 2).debugIndices);
      });

      test('goes back along each row when the patch leans forward', () {
        // Going along a row moves the patch down it: to the right, which is
        // where the rows below are.
        final order = paintOrder(
          patch([(0, 0).v, (1, 0).v, (0.3, 1).v, (1.3, 1).v]),
        );

        expect(order, [
          1, 2, 5, 1, 4, 5, //
          0, 1, 4, 0, 3, 4, //
          4, 5, 8, 4, 7, 8, //
          3, 4, 7, 3, 6, 7, //
        ]);
      });

      test('decides for each row', () {
        // The sides bow out to the right: the top half of the patch leans
        // forward and the bottom half leans back.
        final order = paintOrder(
          patch([
            (0, 0).v.bezier(south: (0.3, 1 / 3).v),
            (1, 0).v.bezier(south: (1.3, 1 / 3).v),
            (0, 1).v.bezier(north: (0.3, 2 / 3).v),
            (1, 1).v.bezier(north: (1.3, 2 / 3).v),
          ]),
        );

        expect(order, [
          1, 2, 5, 1, 4, 5, //
          0, 1, 4, 0, 3, 4, //
          3, 4, 7, 3, 6, 7, //
          4, 5, 8, 4, 7, 8, //
        ]);
      });

      test('keeps the rows in order and paints every triangle once', () {
        const tessellation = 6;
        final forward =
            TessellatedMesh(tessellation: tessellation).debugIndices;
        final order = paintOrder(
          patch([
            (0, 0).v.bezier(south: (0.3, 1 / 3).v),
            (1, 0).v.bezier(south: (1.3, 1 / 3).v),
            (0, 1).v.bezier(north: (0.3, 2 / 3).v),
            (1, 1).v.bezier(north: (1.3, 2 / 3).v),
          ]),
          tessellation: tessellation,
        );

        expect(order, isNot(forward));
        const perRow = tessellation * 6;
        for (var row = 0; row < tessellation; row++) {
          String key(List<int> triangle) => triangle.join(',');
          final expected = triangles(
            forward.sublist(row * perRow, (row + 1) * perRow),
          ).map(key).toSet();
          final actual = triangles(
            order.sublist(row * perRow, (row + 1) * perRow),
          ).map(key).toSet();
          expect(actual, expected, reason: 'row $row');
        }
      });

      test('is not kept between patches', () {
        final tessellated = TessellatedMesh(tessellation: 2);
        Uint16List orderOf(OMeshRect patch) =>
            tessellated.debugPaintOrderForPatch(
              cornerIndices: const [0, 1, 2, 3],
              verticesMesh: RenderedOMeshRect(mesh: patch, rect: rect),
            );

        final bowed = orderOf(
          patch([
            (0, 0).v.bezier(south: (0.3, 1 / 3).v),
            (1, 0).v.bezier(south: (1.3, 1 / 3).v),
            (0, 1).v.bezier(north: (0.3, 2 / 3).v),
            (1, 1).v.bezier(north: (1.3, 2 / 3).v),
          ]),
        );
        final leaningBack = orderOf(
          patch([(0.3, 0).v, (1.3, 0).v, (0, 1).v, (1, 1).v]),
        );

        expect(bowed, isNot(tessellated.debugIndices));
        expect(leaningBack, tessellated.debugIndices);
      });
    });

    test('accepts tessellations from 1 to 254', () {
      expect(() => TessellatedMesh(tessellation: 0), throwsRangeError);
      expect(() => TessellatedMesh(tessellation: -1), throwsRangeError);
      expect(() => TessellatedMesh(tessellation: 255), throwsRangeError);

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
  });
}
