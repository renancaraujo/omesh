import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// The edges of the triangles of a grid of [points], as separate lines: the x
/// and y of one end, then of the other.
///
/// [points] has the x and y of each point, row by row. Each cell of the grid
/// is two triangles, which meet on the diagonal from its top left.
Float32List triangleEdgeLines(
  Float32List points, {
  required int columns,
  required int rows,
}) {
  final cellsAcross = columns - 1;
  final cellsDown = rows - 1;
  final edges =
      cellsAcross * rows + columns * cellsDown + cellsAcross * cellsDown;
  final lines = Float32List(edges * 4);
  var length = 0;
  _forEachLine(columns, rows, (first, stride, count) {
    for (var i = 1; i < count; i++) {
      final from = (first + (i - 1) * stride) * 2;
      final to = from + stride * 2;
      lines
        ..[length++] = points[from]
        ..[length++] = points[from + 1]
        ..[length++] = points[to]
        ..[length++] = points[to + 1];
    }
  });
  return lines;
}

/// The edges [triangleEdgeLines] gives, as a path.
Path triangleEdgePath(
  Float32List points, {
  required int columns,
  required int rows,
}) {
  final path = Path();
  _forEachLine(columns, rows, (first, stride, count) {
    path.moveTo(points[first * 2], points[first * 2 + 1]);
    for (var i = 1; i < count; i++) {
      final at = (first + i * stride) * 2;
      path.lineTo(points[at], points[at + 1]);
    }
  });
  return path;
}

/// Calls [line] for each row, column and diagonal of a grid, with the index
/// of its first point, the step to the next one, and how many it has.
void _forEachLine(
  int columns,
  int rows,
  void Function(int first, int stride, int count) line,
) {
  for (var row = 0; row < rows; row++) {
    line(row * columns, 1, columns);
  }
  for (var column = 0; column < columns; column++) {
    line(column, columns, rows);
  }
  for (var column = 0; column < columns - 1; column++) {
    line(column, columns + 1, math.min(columns - column, rows));
  }
  for (var row = 1; row < rows - 1; row++) {
    line(row * columns, columns + 1, math.min(rows - row, columns));
  }
}
