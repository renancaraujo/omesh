import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

const _epsilon = 0.002;

Matcher _closeToOffset(Offset expected) => isA<Offset>()
    .having((o) => o.dx, 'dx', closeTo(expected.dx, _epsilon))
    .having((o) => o.dy, 'dy', closeTo(expected.dy, _epsilon));

OMeshRect _mesh3x3(List<OVertex> vertices) => OMeshRect(
      width: 3,
      height: 3,
      vertices: vertices,
      colors: List.filled(9, null),
    );

List<RenderedOVertex> _render(
  OMeshRect mesh, {
  Rect rect = const Rect.fromLTWH(0, 0, 1000, 1000),
}) =>
    RenderedOMeshRect(mesh: mesh, rect: rect).vertices;

/// The cross product of two offsets: zero when they point the same or the
/// opposite way.
double _cross(Offset a, Offset b) => a.dx * b.dy - a.dy * b.dx;

double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;

void main() {
  group('$RenderedOMeshRect', () {
    group('infer right positions', () {
      final mesh = _mesh3x3([
        (0, 0).v, (0.6, 0.1).v, (1, 0.0).v, //
        (0, 0.6).v, (0.4, 0.4).v, (1, 0.5).v, //
        (0.1, 1.0).v, (0.5, 1.1).v, (0.7, 1.0).v, //
      ]);

      final renderedMesh = RenderedOMeshRect(
        mesh: mesh,
        rect: Offset.zero & const Size(1000, 1000),
      );
      final vertices = renderedMesh.vertices;

      test('keeps metsh', () {
        expect(renderedMesh.mesh, mesh);
      });

      test('stretches the vertices over the rect', () {
        expect(vertices[0].p, _closeToOffset(Offset.zero));
        expect(vertices[1].p, _closeToOffset(const Offset(600, 100)));
        expect(vertices[4].p, _closeToOffset(const Offset(400, 400)));
        expect(vertices[8].p, _closeToOffset(const Offset(700, 1000)));
      });

      test('leaves a control point with no neighbor on the vertex', () {
        // The top left corner has nothing to its north or west.
        expect(vertices[0].north, vertices[0].p);
        expect(vertices[0].west, vertices[0].p);
        // The bottom right corner has nothing to its south or east.
        expect(vertices[8].south, vertices[8].p);
        expect(vertices[8].east, vertices[8].p);
        // The vertex in the middle of the top row has nothing to its north.
        expect(vertices[1].north, vertices[1].p);
      });

      test('points the end of a line a third of the way to its neighbor', () {
        // Top left corner, the start of the top row and of the left column.
        expect(vertices[0].east, _closeToOffset(const Offset(200, 33.333)));
        expect(vertices[0].south, _closeToOffset(const Offset(0, 200)));
        // Bottom right corner, the end of the bottom row and right column.
        expect(
          vertices[8].west,
          _closeToOffset(const Offset(633.333, 1033.333)),
        );
        expect(vertices[8].north, _closeToOffset(const Offset(800, 833.333)));
      });

      test('puts both control points of a line on its bisector', () {
        // The middle row arrives at the middle vertex from (0, 0.6) and
        // leaves to (1, 0.5).
        expect(
          vertices[4].west,
          _closeToOffset(const Offset(252.586, 422.166)),
        );
        expect(
          vertices[4].east,
          _closeToOffset(const Offset(600.505, 369.851)),
        );
        // The middle column arrives from (0.6, 0.1) and leaves to (0.5, 1.1).
        expect(
          vertices[4].north,
          _closeToOffset(const Offset(426.586, 282.792)),
        );
        expect(
          vertices[4].south,
          _closeToOffset(const Offset(347.861, 629.863)),
        );
      });

      test('keeps the control points of a line on one straight line', () {
        for (final vertex in [vertices[1], vertices[3], vertices[4]]) {
          for (final (before, after) in [
            (vertex.west, vertex.east),
            (vertex.north, vertex.south),
          ]) {
            if (before == vertex.p || after == vertex.p) continue;
            final a = before - vertex.p;
            final b = after - vertex.p;
            // On one line, each on its own side of the vertex.
            expect(_cross(a, b) / (a.distance * b.distance), closeTo(0, 1e-6));
            expect(_dot(a, b), lessThan(0));
          }
        }
      });

      test('makes each control point a third of its edge long', () {
        final middle = vertices[4];
        expect(
          (middle.west - middle.p).distance,
          closeTo((vertices[3].p - middle.p).distance / 3, _epsilon),
        );
        expect(
          (middle.east - middle.p).distance,
          closeTo((vertices[5].p - middle.p).distance / 3, _epsilon),
        );
        expect(
          (middle.north - middle.p).distance,
          closeTo((vertices[1].p - middle.p).distance / 3, _epsilon),
        );
        expect(
          (middle.south - middle.p).distance,
          closeTo((vertices[7].p - middle.p).distance / 3, _epsilon),
        );
      });
    });

    test('keeps the lines of a regular mesh straight', () {
      final vertices = _render(
        _mesh3x3([
          (0, 0).v, (0.5, 0).v, (1, 0).v, //
          (0, 0.5).v, (0.5, 0.5).v, (1, 0.5).v, //
          (0, 1).v, (0.5, 1).v, (1, 1).v, //
        ]),
        rect: const Rect.fromLTWH(0, 0, 600, 300),
      );

      expect(vertices[4].west, _closeToOffset(const Offset(200, 150)));
      expect(vertices[4].east, _closeToOffset(const Offset(400, 150)));
      expect(vertices[4].north, _closeToOffset(const Offset(300, 100)));
      expect(vertices[4].south, _closeToOffset(const Offset(300, 200)));
    });

    test('keeps the shape of the mesh on any rect', () {
      final mesh = _mesh3x3([
        (0, 0).v, (0.6, 0.1).v, (1, 0.0).v, //
        (0, 0.6).v, (0.4, 0.4).v, (1, 0.5).v, //
        (0.1, 1.0).v, (0.5, 1.1).v, (0.7, 1.0).v, //
      ]);
      final square = _render(mesh);
      final wide = _render(mesh, rect: const Rect.fromLTWH(50, 20, 3000, 500));

      Offset onWide(Offset o) => Offset(50 + o.dx * 3, 20 + o.dy / 2);
      for (var i = 0; i < square.length; i++) {
        expect(wide[i].p, _closeToOffset(onWide(square[i].p)));
        expect(wide[i].north, _closeToOffset(onWide(square[i].north)));
        expect(wide[i].east, _closeToOffset(onWide(square[i].east)));
        expect(wide[i].south, _closeToOffset(onWide(square[i].south)));
        expect(wide[i].west, _closeToOffset(onWide(square[i].west)));
      }
    });

    group('on a folded mesh', () {
      test('follows a neighbor that went to the other side', () {
        // The middle vertex was dragged past the one to its east, so the
        // middle row goes right and then comes back left.
        final vertices = _render(
          _mesh3x3([
            (0, 0).v, (0.5, 0).v, (1, 0).v, //
            (0, 0.5).v, (1.2, 0.4).v, (0.7, 0.6).v, //
            (0, 1).v, (0.5, 1).v, (1, 1).v, //
          ]),
        );
        final middle = vertices[4];
        final east = middle.east - middle.p;
        final west = middle.west - middle.p;

        // The control points stay on one line, which is what keeps the fold
        // round. They are not left pointing east where there is no neighbor.
        expect(
          _cross(east, west) / (east.distance * west.distance),
          closeTo(0, 1e-6),
        );
        expect(_dot(east, west), lessThan(0));
        // The line turns down on the way back, so that is where it leaves to.
        expect(east.dy, greaterThan(0));
        expect(east.dy.abs(), greaterThan(east.dx.abs()));
        expect(
          east.distance,
          closeTo((vertices[5].p - middle.p).distance / 3, _epsilon),
        );
      });

      group('on a line that goes back the exact way it came', () {
        // The middle vertex slides along its row, past the one to its east
        // at 0.6.
        RenderedOVertex middleAt(double x) => _render(
              _mesh3x3([
                (0, 0).v, (0.5, 0).v, (1, 0).v, //
                (0, 0.5).v, (x, 0.5).v, (0.6, 0.5).v, //
                (0, 1).v, (0.5, 1).v, (1, 1).v, //
              ]),
            )[4];

        test('leaves both control points on the vertex', () {
          final middle = middleAt(0.9);

          expect(middle.west, middle.p);
          expect(middle.east, middle.p);
          // The column through the vertex still bends as usual.
          expect(middle.north, _closeToOffset(const Offset(900, 286.563)));
          expect(middle.south, _closeToOffset(const Offset(900, 713.437)));
        });

        test('does the same on a column', () {
          final middle = _render(
            _mesh3x3([
              (0, 0).v, (0.5, 0).v, (1, 0).v, //
              (0, 0.5).v, (0.5, 0.9).v, (1, 0.5).v, //
              (0, 1).v, (0.5, 0.6).v, (1, 1).v, //
            ]),
          )[4];

          expect(middle.north, middle.p);
          expect(middle.south, middle.p);
        });

        test('still points at both neighbors right after the crossing', () {
          final middle = middleAt(0.6001);

          // A third of the way to each neighbor, as just before the crossing.
          expect(middle.west, _closeToOffset(const Offset(400.067, 500)));
          expect(middle.east, _closeToOffset(const Offset(600.067, 500)));
        });

        test('lets go of the neighbors little by little', () {
          var lastGrip = 1.0;
          // The edge to the east grows from nothing to 15% of the one to the
          // west, which is at 0.6 / 0.85.
          for (var x = 0.601; x < 0.705; x += 0.004) {
            final middle = middleAt(x);
            final grip = (middle.west - middle.p).distance / (x * 1000 / 3);

            expect(middle.west.dx, lessThan(middle.p.dx));
            expect(middle.east.dx, lessThan(middle.p.dx));
            expect(grip, lessThan(lastGrip));
            expect(
              (middle.east - middle.p).distance / ((x - 0.6) * 1000 / 3),
              closeTo(grip, 1e-3),
            );
            lastGrip = grip;
          }
          expect(lastGrip, closeTo(0, 0.01));

          final after = middleAt(0.6 / 0.85 + 0.001);
          expect(after.west, after.p);
          expect(after.east, after.p);
        });

        test('never moves a control point much from one step to the next', () {
          const step = 0.002;
          var last = middleAt(0.5);
          for (var x = 0.5 + step; x < 0.9; x += step) {
            final middle = middleAt(x);
            // A step moves the vertex 2 px. The control points follow within
            // a few times that, crossing or not.
            expect((middle.west - last.west).distance, lessThan(12));
            expect((middle.east - last.east).distance, lessThan(12));
            last = middle;
          }
        });
      });

      group('as a vertex moves', () {
        // The furthest a control point of the mesh goes in one step, in
        // steps of the vertex that moves: the vertex at [index] goes from
        // [from] to [to] in steps of half a pixel.
        double furthestPerStep(int index, OVertex from, OVertex to) {
          List<RenderedOVertex> at(double t) {
            final vertices = [
              (0, 0).v, (0.5, 0).v, (1, 0).v, //
              (0, 0.5).v, (0.5, 0.5).v, (0.6, 0.5).v, //
              (0, 1).v, (0.5, 1).v, (1, 1).v, //
            ];
            vertices[index] = OVertex(
              from.x + (to.x - from.x) * t,
              from.y + (to.y - from.y) * t,
            );
            return _render(_mesh3x3(vertices));
          }

          final path = Offset(to.x - from.x, to.y - from.y).distance * 1000;
          final steps = (path / 0.5).ceil();
          final step = path / steps;
          var furthest = 0.0;
          var last = at(0);
          for (var i = 1; i <= steps; i++) {
            final now = at(i / steps);
            for (var v = 0; v < now.length; v++) {
              for (final moved in [
                (now[v].north - last[v].north).distance,
                (now[v].east - last[v].east).distance,
                (now[v].south - last[v].south).distance,
                (now[v].west - last[v].west).distance,
              ]) {
                if (moved > furthest) furthest = moved;
              }
            }
            last = now;
          }
          return furthest / step;
        }

        // A control point of a mesh that only wobbles follows its vertex
        // within a couple of steps. No move of a vertex may take it much
        // further than that in one frame, or the mesh jumps: a control point
        // that changes sides in one step goes hundreds of steps.
        const calm = 15.0;

        test('follows a vertex that wobbles in place', () {
          expect(
            furthestPerStep(4, (0.3, 0.4).v, (0.45, 0.6).v),
            lessThan(calm),
          );
        });

        test(
            'does not jump when the vertex crosses the line through its '
            'neighbors', () {
          // The row goes from 0 to the vertex and back to 0.6. Past 0.6, the
          // vertex crosses the line of the row from one side to the other.
          expect(
            furthestPerStep(4, (0.8, 0.4).v, (0.8, 0.6).v),
            lessThan(calm),
          );
          expect(
            furthestPerStep(4, (0.9, 0.45).v, (0.65, 0.56).v),
            lessThan(calm),
          );
        });

        test('does not jump when the vertex passes right by its neighbor', () {
          // A pixel away from the vertex to its east, on either side of it.
          expect(
            furthestPerStep(4, (0.601, 0.4).v, (0.601, 0.6).v),
            lessThan(calm),
          );
          expect(
            furthestPerStep(4, (0.599, 0.4).v, (0.599, 0.6).v),
            lessThan(calm),
          );
          expect(
            furthestPerStep(4, (0.5, 0.499).v, (0.7, 0.501).v),
            lessThan(calm),
          );
        });

        test('does not jump when the vertex goes through its neighbor', () {
          expect(
            furthestPerStep(4, (0.5, 0.4).v, (0.7, 0.6).v),
            lessThan(calm),
          );
        });

        test('does not jump when a neighbor passes right by the vertex', () {
          // The vertex at the west end of the row goes around the middle one,
          // which has the rest of its row on the other side.
          expect(
            furthestPerStep(3, (0.499, 0.3).v, (0.499, 0.7).v),
            lessThan(calm),
          );
          expect(
            furthestPerStep(3, (0.3, 0.4).v, (0.8, 0.52).v),
            lessThan(calm),
          );
        });

        test('does the same on a column', () {
          // The vertex in the middle of the top row goes down its column and
          // around the middle vertex, across the line of the column.
          expect(
            furthestPerStep(1, (0.4, 0.8).v, (0.6, 0.8).v),
            lessThan(calm),
          );
          expect(
            furthestPerStep(1, (0.45, 0.499).v, (0.55, 0.499).v),
            lessThan(calm),
          );
        });
      });

      test('copes with two vertices on the same spot', () {
        final vertices = _render(
          _mesh3x3([
            (0, 0).v, (0.5, 0).v, (1, 0).v, //
            (0, 0.5).v, (1, 0.5).v, (1, 0.5).v, //
            (0, 1).v, (0.5, 1).v, (1, 1).v, //
          ]),
        );

        for (final vertex in vertices) {
          for (final offset in [
            vertex.p,
            vertex.north,
            vertex.east,
            vertex.south,
            vertex.west,
          ]) {
            expect(offset.isFinite, isTrue);
          }
        }
        // Nothing to the east to bend towards, so the row stays straight.
        expect(vertices[4].east, vertices[4].p);
        expect(vertices[4].west, _closeToOffset(const Offset(666.667, 500)));
      });
    });

    group('with bezier vertices', () {
      test('keeps the control points that were given', () {
        final vertices = _render(
          _mesh3x3([
            (0, 0).v, (0.5, 0).v, (1, 0).v, //
            (0, 0.5).v,
            (0.5, 0.5).v.bezier(
                  east: (0.9, 0.2).v,
                  north: (0.4, 0.3).v,
                ),
            (1, 0.5).v, //
            (0, 1).v, (0.5, 1).v, (1, 1).v, //
          ]),
          rect: const Rect.fromLTWH(10, 20, 100, 200),
        );

        expect(vertices[4].east, _closeToOffset(const Offset(100, 60)));
        expect(vertices[4].north, _closeToOffset(const Offset(50, 80)));
        // The ones that were not given are inferred as usual.
        expect(vertices[4].west, _closeToOffset(const Offset(43.333, 120)));
        expect(vertices[4].south, _closeToOffset(const Offset(60, 153.333)));
      });

      test('infers the control points of the vertices around them', () {
        final vertices = _render(
          _mesh3x3([
            (0, 0).v, (0.5, 0).v, (1, 0).v, //
            (0, 0.5).v,
            (0.5, 0.5).v.bezier(east: (0.9, 0.2).v),
            (1, 0.5).v, //
            (0, 1).v, (0.5, 1).v, (1, 1).v, //
          ]),
        );

        expect(vertices[3].east, _closeToOffset(const Offset(166.667, 500)));
        expect(vertices[5].west, _closeToOffset(const Offset(833.333, 500)));
      });
    });
  });
}
