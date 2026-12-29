import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

const _rect = Rect.fromLTWH(10, 20, 300, 200);
const _tessellation = 6;

OMeshRect _mesh(int width, int height, List<OVertex> vertices) => OMeshRect(
  width: width,
  height: height,
  vertices: vertices,
  colors: List.filled(width * height, const Color(0xff0000ff)),
);

final Map<String, OMeshRect> _meshes = {
  'with inferred handles': _mesh(4, 3, [
    (0.0, 0.0).v, (0.4, -0.1).v, (0.7, 0.1).v, (1.0, 0.0).v, //
    (-0.1, 0.4).v, (0.2, 0.7).v, (0.8, 0.3).v, (1.1, 0.6).v, //
    (0.0, 1.0).v, (0.3, 0.9).v, (0.6, 1.1).v, (1.0, 1.0).v, //
  ]),
  'with its own handles': _mesh(2, 2, [
    (0.1, 0.1).v.bezier(east: (0.4, 0.6).v, south: (0.5, 0.4).v),
    (0.9, 0.1).v.bezier(west: (0.6, -0.3).v, south: (0.5, 0.5).v),
    (0.1, 0.9).v.bezier(east: (0.4, 0.4).v, north: (0.4, 0.6).v),
    (0.9, 0.9).v.bezier(west: (0.6, 1.2).v, north: (1.2, 0.6).v),
  ]),
};

/// The shortest distance from [point] to [line], measured at points a tenth
/// of a pixel apart.
double _distance(Offset point, PathMetric line) {
  var least = double.infinity;
  for (var at = 0.0; at <= line.length; at += 0.1) {
    final position = line.getTangentForOffset(at)!.position;
    least = math.min(least, (position - point).distance);
  }
  return least;
}

void main() {
  group('patchEdges', () {
    for (final MapEntry(key: name, value: mesh) in _meshes.entries) {
      test('follows the edges of the patches of a mesh $name', () {
        final rendered = RenderedOMeshRect(mesh: mesh, rect: _rect);
        final lines = patchEdges(rendered).computeMetrics().toList();
        expect(lines, hasLength(mesh.height + mesh.width));

        final tessellated = TessellatedMesh(tessellation: _tessellation);
        final grid = Float32List(tessellated.floatsPerPatch);
        for (var row = 0; row < mesh.height - 1; row++) {
          for (var column = 0; column < mesh.width - 1; column++) {
            final topLeft = row * mesh.width + column;
            tessellated.writePatchGrid(
              cornerIndices: [
                topLeft, topLeft + 1, //
                topLeft + mesh.width, topLeft + mesh.width + 1, //
              ],
              mesh: rendered,
              output: grid,
            );
            Offset at(int gridColumn, int gridRow) {
              final i = (gridRow * (_tessellation + 1) + gridColumn) * 2;
              return Offset(grid[i], grid[i + 1]);
            }

            for (var i = 0; i <= _tessellation; i++) {
              for (final (point, line) in [
                (at(i, 0), row),
                (at(i, _tessellation), row + 1),
                (at(0, i), mesh.height + column),
                (at(_tessellation, i), mesh.height + column + 1),
              ]) {
                expect(_distance(point, lines[line]), lessThan(0.2));
              }
            }
          }
        }
      });
    }
  });
}
