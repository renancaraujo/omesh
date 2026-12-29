import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';

typedef _Point = (double, double);
typedef _Edge = Set<_Point>;

void main() {
  group('triangle edges', () {
    for (final (columns, rows) in [(2, 2), (4, 4), (6, 3), (3, 6), (2, 5)]) {
      // Points at different distances, so that no two edges are alike.
      final points = Float32List.fromList([
        for (var row = 0; row < rows; row++)
          for (var column = 0; column < columns; column++) ...[
            column * 10.0 + row,
            row * 7.0 + column * column,
          ],
      ]);
      _Point at(int index) => (points[index * 2], points[index * 2 + 1]);

      test('are each drawn once in a grid of $columns by $rows', () {
        final expected = <String>{};
        String name(_Edge edge) =>
            (edge.map((point) => '$point').toList()..sort()).join(' to ');
        // The two triangles of a cell, as in the tessellated mesh.
        final [a, b, c, d, e, f] = TessellatedMesh(
          tessellation: 1,
        ).debugIndices.toList();
        for (var row = 0; row < rows - 1; row++) {
          for (var column = 0; column < columns - 1; column++) {
            final topLeft = row * columns + column;
            final corners = [
              topLeft, topLeft + 1, //
              topLeft + columns, topLeft + columns + 1, //
            ];
            for (final (from, to) in [
              (a, b), (b, c), (c, a), //
              (d, e), (e, f), (f, d), //
            ]) {
              expected.add(name({at(corners[from]), at(corners[to])}));
            }
          }
        }

        final lines = triangleEdgeLines(points, columns: columns, rows: rows);
        final drawn = [
          for (var i = 0; i < lines.length; i += 4)
            name({(lines[i], lines[i + 1]), (lines[i + 2], lines[i + 3])}),
        ];
        expect(drawn, unorderedEquals(expected));
      });

      test('are as long in the path of a grid of $columns by $rows', () {
        final lines = triangleEdgeLines(points, columns: columns, rows: rows);
        var length = 0.0;
        for (var i = 0; i < lines.length; i += 4) {
          length +=
              (Offset(lines[i], lines[i + 1]) -
                      Offset(lines[i + 2], lines[i + 3]))
                  .distance;
        }
        final path = triangleEdgePath(points, columns: columns, rows: rows);
        final metrics = path.computeMetrics();
        expect(
          metrics.fold<double>(0, (sum, metric) => sum + metric.length),
          moreOrLessEquals(length, epsilon: 0.1),
        );
      });
    }
  });
}
