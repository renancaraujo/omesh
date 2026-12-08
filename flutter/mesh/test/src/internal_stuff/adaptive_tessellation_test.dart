import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

/// A mesh on an even grid, but for the vertices in [moved], which are keyed
/// by row and column.
OMeshRect _grid(
  int width,
  int height, {
  Map<(int, int), OVertex> moved = const {},
}) {
  return OMeshRect(
    width: width,
    height: height,
    vertices: _withControlPoints(width, height, [
      for (var row = 0; row < height; row++)
        for (var col = 0; col < width; col++)
          moved[(row, col)] ?? (col / (width - 1), row / (height - 1)).v,
    ]),
    colors: List.filled(width * height, null),
  );
}

/// Gives every vertex the control points it was not given, so that the shape
/// of the mesh does not depend on how control points are inferred.
///
/// They sit a third of the way to each neighbor, which makes straight edges.
/// With [smooth], the ones of a vertex between two neighbors sit on the line
/// that is parallel to the one through those neighbors, which makes curves.
List<OVertex> _withControlPoints(
  int width,
  int height,
  List<OVertex> vertices, {
  bool smooth = false,
}) {
  OVertex? at(int column, int row) =>
      column < 0 || column >= width || row < 0 || row >= height
          ? null
          : vertices[row * width + column];

  OVertex? towards(OVertex from, OVertex? to, OVertex? opposite) {
    if (to == null) return null;
    if (smooth && opposite != null) {
      return OVertex(
        from.x + (to.x - opposite.x) / 6,
        from.y + (to.y - opposite.y) / 6,
      );
    }
    return OVertex(from.x + (to.x - from.x) / 3, from.y + (to.y - from.y) / 3);
  }

  return [
    for (var row = 0; row < height; row++)
      for (var column = 0; column < width; column++)
        () {
          final vertex = vertices[row * width + column];
          final given = vertex is BezierOVertex ? vertex : null;
          final north = at(column, row - 1);
          final east = at(column + 1, row);
          final south = at(column, row + 1);
          final west = at(column - 1, row);
          return OVertex.bezier(
            position: OVertex(vertex.x, vertex.y),
            north: given?.north ?? towards(vertex, north, south),
            east: given?.east ?? towards(vertex, east, west),
            south: given?.south ?? towards(vertex, south, north),
            west: given?.west ?? towards(vertex, west, east),
          );
        }(),
  ];
}

/// An even grid with one vertex dragged across the neighbor on its right,
/// which folds the two patches between them.
OMeshRect _localFold(int size) {
  final step = 1 / (size - 1);
  return _grid(size, size, moved: {(1, 1): (step * 2.4, step * 1.6).v});
}

/// An even grid whose inner vertices are all off their places, and whose
/// border is left alone.
OMeshRect _wobble(int size) {
  final step = 1 / (size - 1);
  return _grid(
    size,
    size,
    moved: {
      for (var row = 1; row < size - 1; row++)
        for (var col = 1; col < size - 1; col++)
          (row, col): (
            col * step + math.sin(row * 1.3 + col * 0.7) * step / 4,
            row * step + math.cos(col * 1.1 + row * 0.5) * step / 4,
          ).v,
    },
  );
}

/// A mesh with every vertex of its border pulled in or pushed out, so that
/// its whole outline is curved.
final _blob = OMeshRect(
  width: 3,
  height: 3,
  vertices: _withControlPoints(
    3,
    3,
    [
      (0.22, 0.2).v, (0.5, 0.05).v, (0.8, 0.22).v, //
      (0.06, 0.5).v, (0.5, 0.5).v, (0.94, 0.52).v, //
      (0.2, 0.8).v, (0.48, 0.95).v, (0.78, 0.82).v, //
    ],
    smooth: true,
  ),
  colors: List.filled(9, null),
);

const _phone = Size(1170, 2532);

AdaptiveTessellation _choose(
  OMeshRect mesh, {
  Size size = const Size(400, 400),
  int base = 12,
  double tolerance = 0.5,
  AdaptiveTessellation? levels,
}) {
  final rendered = RenderedOMeshRect(mesh: mesh, rect: Offset.zero & size);
  final tessellated = TessellatedMesh(tessellation: base);
  final floatsPerPatch = tessellated.floatsPerPatch;
  final width = mesh.width;
  final columns = width - 1;
  final rows = mesh.height - 1;
  final grid = Float32List(columns * rows * floatsPerPatch);
  for (var row = 0; row < rows; row++) {
    for (var col = 0; col < columns; col++) {
      tessellated.writePatchGrid(
        cornerIndices: [
          row * width + col,
          row * width + col + 1,
          (row + 1) * width + col,
          (row + 1) * width + col + 1,
        ],
        mesh: rendered,
        output: grid,
        offset: (row * columns + col) * floatsPerPatch,
      );
    }
  }
  return (levels ?? AdaptiveTessellation())
    ..choose(
      mesh: rendered,
      baseTessellation: tessellated,
      baseGrid: grid,
      tolerance: tolerance,
    );
}

void main() {
  group('$AdaptiveTessellation', () {
    test('leaves an even mesh at the base level', () {
      final levels = _choose(_grid(4, 5), size: _phone);
      expect(levels.columnLevels, [12, 12, 12]);
      expect(levels.rowLevels, [12, 12, 12, 12]);
      expect(levels.foldedPatches, 0);
    });

    test('leaves a mesh that only bends inside at the base level', () {
      final levels = _choose(_wobble(6), size: _phone);
      expect(levels.columnLevels, everyElement(12));
      expect(levels.rowLevels, everyElement(12));
      expect(levels.foldedPatches, 0);
    });

    test('raises the column under a curved side of the top border', () {
      final mesh = _grid(
        4,
        4,
        moved: {(0, 1): (1 / 3, 0.0).v.bezier(east: (0.45, 0.2).v)},
      );
      final levels = _choose(mesh);
      expect(levels.columnLevels[0], 12);
      expect(levels.columnLevels[1], greaterThan(12));
      expect(levels.columnLevels[2], 12);
      expect(levels.rowLevels, everyElement(12));
      expect(levels.foldedPatches, 0);
    });

    test('raises the row next to a curved side of the left border', () {
      final mesh = _grid(
        4,
        4,
        moved: {(2, 0): (0.0, 2 / 3).v.bezier(north: (0.2, 0.55).v)},
      );
      final levels = _choose(mesh);
      expect(levels.rowLevels[0], 12);
      expect(levels.rowLevels[1], greaterThan(12));
      expect(levels.rowLevels[2], 12);
      expect(levels.columnLevels, everyElement(12));
    });

    test('raises the columns and rows of the bottom and right borders too', () {
      final mesh = _grid(
        4,
        4,
        moved: {
          (3, 2): (2 / 3, 1.0).v.bezier(east: (0.8, 0.8).v),
          (0, 3): (1.0, 0.0).v.bezier(south: (0.8, 0.15).v),
        },
      );
      final levels = _choose(mesh);
      expect(levels.columnLevels[0], 12);
      expect(levels.columnLevels[1], 12);
      expect(levels.columnLevels[2], greaterThan(12));
      expect(levels.rowLevels[0], greaterThan(12));
      expect(levels.rowLevels[1], 12);
      expect(levels.rowLevels[2], 12);
    });

    test('leaves a straight side alone, however its control points are spread',
        () {
      final mesh = _grid(
        4,
        4,
        moved: {(0, 1): (1 / 3, 0.0).v.bezier(east: (0.6, 0.0).v)},
      );
      final levels = _choose(mesh, size: _phone);
      expect(levels.columnLevels, everyElement(12));
      expect(levels.rowLevels, everyElement(12));
    });

    test('raises only the columns and rows that touch a fold', () {
      final levels = _choose(_localFold(6), size: _phone);
      // The two patches on the right of the dragged vertex are turned over.
      expect(levels.foldedPatches, 2);
      expect(levels.columnLevels, [12, 16, 12, 12, 12]);
      expect(levels.rowLevels, [16, 16, 12, 12, 12]);
    });

    test('raises the whole outline of a mesh with curved borders', () {
      final levels = _choose(_blob, size: _phone);
      expect(levels.foldedPatches, 0);
      expect(levels.columnLevels, [24, 24]);
      expect(levels.rowLevels, [16, 16]);
    });

    test('gives more to a bigger mesh', () {
      final small = _choose(_blob, size: const Size(360, 360));
      final big = _choose(_blob, size: const Size(3200, 2000));
      for (var i = 0; i < 2; i++) {
        expect(
          big.columnLevels[i],
          greaterThan(small.columnLevels[i]),
          reason: 'column $i',
        );
        expect(
          big.rowLevels[i],
          greaterThan(small.rowLevels[i]),
          reason: 'row $i',
        );
      }
    });

    test('gives more to a tighter tolerance', () {
      final loose = _choose(_blob, size: _phone, tolerance: 1);
      expect(loose.columnLevels, [16, 16]);
      expect(loose.rowLevels, [12, 12]);

      final tight = _choose(_blob, size: _phone, tolerance: 0.125);
      expect(tight.columnLevels, [48, 48]);
      expect(tight.rowLevels, [32, 32]);
    });

    test('never goes above the highest level', () {
      expect(AdaptiveTessellation.maxLevel, 48);

      final curved = _choose(_blob, size: _phone, tolerance: 0.001);
      expect(curved.columnLevels, [48, 48]);
      expect(curved.rowLevels, [48, 48]);

      // The first and last columns and the last row are away from the fold,
      // and stay as they are.
      final folded = _choose(_localFold(4), size: _phone, tolerance: 0.001);
      expect(folded.columnLevels, [12, 48, 12]);
      expect(folded.rowLevels, [48, 48, 12]);
    });

    test('starts at the level of the base tessellation', () {
      final calm = _choose(_grid(3, 3), base: 20);
      expect(calm.columnLevels, [20, 20]);
      expect(calm.rowLevels, [20, 20]);

      // What takes 16 from a base of 12 is covered by a base of 20, and what
      // takes 24 still does.
      final curved = _choose(_blob, size: _phone, base: 20);
      expect(curved.columnLevels, [24, 24]);
      expect(curved.rowLevels, [20, 20]);
    });

    test('follows the size of the mesh when used again', () {
      final levels = AdaptiveTessellation();
      _choose(_localFold(6), size: _phone, levels: levels);
      expect(levels.columnLevels, hasLength(5));
      expect(levels.foldedPatches, 2);

      _choose(_grid(3, 4), size: _phone, levels: levels);
      expect(levels.columnLevels, [12, 12]);
      expect(levels.rowLevels, [12, 12, 12]);
      expect(levels.foldedPatches, 0);
    });
  });
}
