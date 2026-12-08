// Internal API, not meant to be used directly by package users.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:mesh/internal_stuff.dart';

/// Chooses how finely each patch of a mesh is tessellated, so that triangles
/// are spent only where they can be seen.
///
/// Every patch starts at a base level. The colors inside a patch come from
/// the shader and not from the triangles, so the triangles only show where
/// a side of a patch is a silhouette: on the outline of the mesh, and around
/// the patches that fold over themselves. Those sides, and the inside of
/// folded patches, get as many segments as it takes to stay within a
/// tolerance of the true shape, up to [maxLevel].
///
/// Levels are chosen for whole columns and rows of patches. The patches of a
/// column share the level of their top and bottom sides, and the patches of
/// a row share the level of their left and right sides. Two patches that
/// share a side then split it at the same points, and no crack opens between
/// them.
class AdaptiveTessellation {
  /// The highest level a column or a row of patches is raised to.
  static const maxLevel = 48;

  /// The levels a column or a row of patches can be raised to.
  ///
  /// A few steps rather than any level, so that the number of different
  /// grids to keep around stays small.
  static const List<int> steps = [16, 24, 32, maxLevel];

  /// A patch counts as folded when its [TessellatedMesh.foldMetric] is below
  /// this.
  ///
  /// It is above zero so that a patch is refined shortly before it folds,
  /// while refining it cannot be seen yet.
  static const foldThreshold = 0.25;

  Int32List _columnLevels = Int32List(0);
  Int32List _rowLevels = Int32List(0);
  Uint8List _folded = Uint8List(0);
  int _foldedPatches = 0;
  int _base = 0;
  double _tolerance = 0;

  /// The level of the top and bottom sides of the patches, for each column
  /// of patches, as the last [choose] left it.
  Int32List get columnLevels => _columnLevels;

  /// The level of the left and right sides of the patches, for each row of
  /// patches, as the last [choose] left it.
  Int32List get rowLevels => _rowLevels;

  /// How many patches the last [choose] found folded.
  int get foldedPatches => _foldedPatches;

  /// Fills [columnLevels] and [rowLevels] for [mesh].
  ///
  /// [baseGrid] holds every patch of [mesh] as written by [baseTessellation],
  /// one after the other in reading order. The level of [baseTessellation]
  /// is the one every column and row starts at.
  ///
  /// [tolerance] is how far the triangles may be from the true shape, in the
  /// unit of the positions of [mesh].
  void choose({
    required RenderedOMeshRect mesh,
    required TessellatedMesh baseTessellation,
    required Float32List baseGrid,
    required double tolerance,
  }) {
    assert(
      baseTessellation.tessellation == baseTessellation.verticalTessellation,
      'the base level must be the same for columns and rows',
    );
    assert(tolerance > 0, 'tolerance must be above zero');

    final width = mesh.mesh.width;
    final columns = width - 1;
    final rows = mesh.mesh.height - 1;
    final patches = columns * rows;
    final floatsPerPatch = baseTessellation.floatsPerPatch;
    assert(
      baseGrid.length >= patches * floatsPerPatch,
      'baseGrid must hold every patch of the mesh',
    );

    _base = baseTessellation.tessellation;
    _tolerance = tolerance;
    if (_columnLevels.length != columns) _columnLevels = Int32List(columns);
    if (_rowLevels.length != rows) _rowLevels = Int32List(rows);
    if (_folded.length != patches) _folded = Uint8List(patches);
    final columnLevels = _columnLevels..fillRange(0, columns, _base);
    final rowLevels = _rowLevels..fillRange(0, rows, _base);
    final folded = _folded;

    var foldedPatches = 0;
    for (var patch = 0; patch < patches; patch++) {
      final metric = baseTessellation.foldMetric(
        baseGrid,
        patch * floatsPerPatch,
      );
      final isFolded = metric < foldThreshold;
      folded[patch] = isFolded ? 1 : 0;
      if (isFolded) foldedPatches++;
    }
    _foldedPatches = foldedPatches;

    final vertices = mesh.vertices;
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final patch = row * columns + column;
        final self = folded[patch] == 1;

        // The sides of this patch that can be seen as a silhouette: the ones
        // on the outline of the mesh, and the ones of a folded patch, be it
        // this one or the one on the other side.
        final top = row == 0 || self || folded[patch - columns] == 1;
        final bottom = row == rows - 1 || self || folded[patch + columns] == 1;
        final left = column == 0 || self || folded[patch - 1] == 1;
        final right = column == columns - 1 || self || folded[patch + 1] == 1;
        if (!(top || bottom || left || right)) continue;

        final topLeft = vertices[row * width + column];
        final topRight = vertices[row * width + column + 1];
        final bottomLeft = vertices[(row + 1) * width + column];
        final bottomRight = vertices[(row + 1) * width + column + 1];

        var columnLevel = columnLevels[column];
        var rowLevel = rowLevels[row];
        if (top) {
          columnLevel = math.max(
            columnLevel,
            _edgeLevel(topLeft.p, topLeft.east, topRight.west, topRight.p),
          );
        }
        if (bottom) {
          columnLevel = math.max(
            columnLevel,
            _edgeLevel(
              bottomLeft.p,
              bottomLeft.east,
              bottomRight.west,
              bottomRight.p,
            ),
          );
        }
        if (left) {
          rowLevel = math.max(
            rowLevel,
            _edgeLevel(
              topLeft.p,
              topLeft.south,
              bottomLeft.north,
              bottomLeft.p,
            ),
          );
        }
        if (right) {
          rowLevel = math.max(
            rowLevel,
            _edgeLevel(
              topRight.p,
              topRight.south,
              bottomRight.north,
              bottomRight.p,
            ),
          );
        }
        if (self) {
          final level = _interiorLevel(
            topLeft,
            topRight,
            bottomLeft,
            bottomRight,
          );
          columnLevel = math.max(columnLevel, level);
          rowLevel = math.max(rowLevel, level);
        }
        columnLevels[column] = columnLevel;
        rowLevels[row] = rowLevel;
      }
    }
  }

  /// The first of [steps] with at least [segments] segments, never below the
  /// base level nor above [maxLevel].
  int _quantize(double segments) {
    if (segments <= _base) return _base;
    for (final step in steps) {
      if (step > _base && step >= segments) return step;
    }
    return math.max(_base, maxLevel);
  }

  /// The level at which the segments along a side of a patch stay within the
  /// tolerance of its curve, a cubic Bézier from [p0] to [p3] with the
  /// control points [p1] and [p2].
  int _edgeLevel(Offset p0, Offset p1, Offset p2, Offset p3) {
    // A straight side looks the same at any level. It is straight when both
    // control points are within the tolerance of the line from p0 to p3.
    final chordX = p3.dx - p0.dx;
    final chordY = p3.dy - p0.dy;
    final chordSquared = chordX * chordX + chordY * chordY;
    final cross1 = (p1.dx - p0.dx) * chordY - (p1.dy - p0.dy) * chordX;
    final cross2 = (p2.dx - p0.dx) * chordY - (p2.dy - p0.dy) * chordX;
    final limit = _tolerance * _tolerance * chordSquared;
    if (chordSquared > 0 &&
        cross1 * cross1 <= limit &&
        cross2 * cross2 <= limit) {
      return _base;
    }

    // Wang's formula: with m, the largest second difference of the control
    // points, sqrt(0.75 * m / tolerance) segments are enough.
    final ax = p0.dx - 2 * p1.dx + p2.dx;
    final ay = p0.dy - 2 * p1.dy + p2.dy;
    final bx = p1.dx - 2 * p2.dx + p3.dx;
    final by = p1.dy - 2 * p2.dy + p3.dy;
    final mSquared = math.max(ax * ax + ay * ay, bx * bx + by * by);
    return _quantize(math.sqrt(0.75 * math.sqrt(mSquared) / _tolerance));
  }

  /// The level at which the triangles inside a patch stay within the
  /// tolerance of its surface.
  ///
  /// A triangle side of 1 / n of the patch is at most d / (8 * n * n) away
  /// from the surface, d being how much the surface bends along that side:
  /// its second derivative. The sides of the triangles run along the rows,
  /// the columns and one diagonal of the grid, so d is the largest of
  /// |S_uu|, |S_vv| and |S_uu + 2 * S_uv + S_vv|, taken at 3 by 3 points of
  /// the patch.
  int _interiorLevel(
    RenderedOVertex topLeft,
    RenderedOVertex topRight,
    RenderedOVertex bottomLeft,
    RenderedOVertex bottomRight,
  ) {
    // The control points of the top, bottom, left and right sides. Left and
    // right start and end at the corners, which are on top and bottom.
    final t0x = topLeft.p.dx;
    final t0y = topLeft.p.dy;
    final t1x = topLeft.east.dx;
    final t1y = topLeft.east.dy;
    final t2x = topRight.west.dx;
    final t2y = topRight.west.dy;
    final t3x = topRight.p.dx;
    final t3y = topRight.p.dy;
    final b0x = bottomLeft.p.dx;
    final b0y = bottomLeft.p.dy;
    final b1x = bottomLeft.east.dx;
    final b1y = bottomLeft.east.dy;
    final b2x = bottomRight.west.dx;
    final b2y = bottomRight.west.dy;
    final b3x = bottomRight.p.dx;
    final b3y = bottomRight.p.dy;
    final l1x = topLeft.south.dx;
    final l1y = topLeft.south.dy;
    final l2x = bottomLeft.north.dx;
    final l2y = bottomLeft.north.dy;
    final r1x = topRight.south.dx;
    final r1y = topRight.south.dy;
    final r2x = bottomRight.north.dx;
    final r2y = bottomRight.north.dy;

    // S_uu changes evenly between the corners, where it is 6 times the
    // second differences of the top and bottom sides.
    final uuTopLeftX = 6 * (t0x - 2 * t1x + t2x);
    final uuTopLeftY = 6 * (t0y - 2 * t1y + t2y);
    final uuTopRightX = 6 * (t1x - 2 * t2x + t3x);
    final uuTopRightY = 6 * (t1y - 2 * t2y + t3y);
    final uuBottomLeftX = 6 * (b0x - 2 * b1x + b2x);
    final uuBottomLeftY = 6 * (b0y - 2 * b1y + b2y);
    final uuBottomRightX = 6 * (b1x - 2 * b2x + b3x);
    final uuBottomRightY = 6 * (b1y - 2 * b2y + b3y);

    // S_vv likewise, from the left and right sides.
    final vvTopLeftX = 6 * (t0x - 2 * l1x + l2x);
    final vvTopLeftY = 6 * (t0y - 2 * l1y + l2y);
    final vvBottomLeftX = 6 * (l1x - 2 * l2x + b0x);
    final vvBottomLeftY = 6 * (l1y - 2 * l2y + b0y);
    final vvTopRightX = 6 * (t3x - 2 * r1x + r2x);
    final vvTopRightY = 6 * (t3y - 2 * r1y + r2y);
    final vvBottomRightX = 6 * (r1x - 2 * r2x + b3x);
    final vvBottomRightY = 6 * (r1y - 2 * r2y + b3y);

    // S_uv at the point i, j is horizontal[i] + vertical[j] - twist: how
    // much faster the bottom side runs than the top one there, how much
    // faster the right side runs than the left one, and the twist of the
    // corners.
    final horizontal0x = 3 * ((b1x - b0x) - (t1x - t0x));
    final horizontal0y = 3 * ((b1y - b0y) - (t1y - t0y));
    final horizontal1x = 3 * ((b2x - b1x) - (t2x - t1x));
    final horizontal1y = 3 * ((b2y - b1y) - (t2y - t1y));
    final horizontal2x = 3 * ((b3x - b2x) - (t3x - t2x));
    final horizontal2y = 3 * ((b3y - b2y) - (t3y - t2y));
    final vertical0x = 3 * ((r1x - t3x) - (l1x - t0x));
    final vertical0y = 3 * ((r1y - t3y) - (l1y - t0y));
    final vertical1x = 3 * ((r2x - r1x) - (l2x - l1x));
    final vertical1y = 3 * ((r2y - r1y) - (l2y - l1y));
    final vertical2x = 3 * ((b3x - r2x) - (b0x - l2x));
    final vertical2y = 3 * ((b3y - r2y) - (b0y - l2y));
    final twistX = t0x - t3x - b0x + b3x;
    final twistY = t0y - t3y - b0y + b3y;

    var largest = 0.0;
    for (var i = 0; i < 3; i++) {
      final u = i * 0.5;
      final horizontalX = switch (i) {
        0 => horizontal0x,
        1 => horizontal1x,
        _ => horizontal2x,
      };
      final horizontalY = switch (i) {
        0 => horizontal0y,
        1 => horizontal1y,
        _ => horizontal2y,
      };
      for (var j = 0; j < 3; j++) {
        final v = j * 0.5;
        final verticalX = switch (j) {
          0 => vertical0x,
          1 => vertical1x,
          _ => vertical2x,
        };
        final verticalY = switch (j) {
          0 => vertical0y,
          1 => vertical1y,
          _ => vertical2y,
        };

        final uuX = (1 - v) * ((1 - u) * uuTopLeftX + u * uuTopRightX) +
            v * ((1 - u) * uuBottomLeftX + u * uuBottomRightX);
        final uuY = (1 - v) * ((1 - u) * uuTopLeftY + u * uuTopRightY) +
            v * ((1 - u) * uuBottomLeftY + u * uuBottomRightY);
        final vvX = (1 - u) * ((1 - v) * vvTopLeftX + v * vvBottomLeftX) +
            u * ((1 - v) * vvTopRightX + v * vvBottomRightX);
        final vvY = (1 - u) * ((1 - v) * vvTopLeftY + v * vvBottomLeftY) +
            u * ((1 - v) * vvTopRightY + v * vvBottomRightY);
        final diagonalX = uuX + 2 * (horizontalX + verticalX - twistX) + vvX;
        final diagonalY = uuY + 2 * (horizontalY + verticalY - twistY) + vvY;

        final diagonal = diagonalX * diagonalX + diagonalY * diagonalY;
        if (diagonal > largest) largest = diagonal;
        final uu = uuX * uuX + uuY * uuY;
        if (uu > largest) largest = uu;
        final vv = vvX * vvX + vvY * vvY;
        if (vv > largest) largest = vv;
      }
    }
    return _quantize(math.sqrt(math.sqrt(largest) / (8 * _tolerance)));
  }
}
