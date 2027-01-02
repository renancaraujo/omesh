import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

void main() {
  group('$OMeshRect', () {
    group('constructors', () {
      test('creates an OMeshRect instance', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            // Converted from Color(0xFF000000)
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          // Converted from Color(0xFF0000FF)
          fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
          // Converted from Color(0xFF00FF00)
          backgroundColor: const Color.from(
            alpha: 1,
            red: 0,
            green: 1,
            blue: 0,
          ),
          colorSpace: OMeshColorSpace.xyY,
          smoothColors: false,
        );

        expect(mesh.width, 2);
        expect(mesh.height, 2);
        expect(mesh.vertices, [
          OVertex(0, 0),
          OVertex(1, 0),
          OVertex(0, 1),
          OVertex(1, 1),
        ]);
        expect(mesh.colors, const [
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
        ]);
        expect(
          mesh.fallbackColor,
          const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
        );
        expect(
          mesh.backgroundColor,
          const Color.from(alpha: 1, red: 0, green: 1, blue: 0),
        );
        expect(mesh.colorSpace, OMeshColorSpace.xyY);
        expect(mesh.smoothColors, false);
      });

      test('default values', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
        );
        // Converted from Color(0x00000000)
        expect(
          mesh.fallbackColor,
          null,
        );
        expect(mesh.backgroundColor, null);
        expect(mesh.colorSpace, OMeshColorSpace.oklab);
        expect(mesh.smoothColors, true);
      });
    });

    group('equals', () {
      final mesh = OMeshRect(
        width: 2,
        height: 2,
        vertices: [
          OVertex(0, 0),
          OVertex(1, 0),
          OVertex(0, 1),
          OVertex(1, 1),
        ],
        colors: const [
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
        ],
        fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
        backgroundColor: const Color.from(alpha: 1, red: 0, green: 1, blue: 0),
        colorSpace: OMeshColorSpace.xyY,
        smoothColors: false,
      );

      test('returns true if the meshes are equal', () {
        final mesh2 = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
          backgroundColor: const Color.from(
            alpha: 1,
            red: 0,
            green: 1,
            blue: 0,
          ),
          colorSpace: OMeshColorSpace.xyY,
          smoothColors: false,
        );

        expect(mesh == mesh2, true);
      });

      test('has the same hashCode as an equal mesh', () {
        final copy = mesh.clone();

        expect(identical(copy.vertices, mesh.vertices), isFalse);
        expect(copy, mesh);
        expect(copy.hashCode, mesh.hashCode);
        expect({mesh, copy}, hasLength(1));
      });

      test('has the same hashCode for equal vertices and colors', () {
        OMeshRect build() => OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1).bezier(north: OVertex(1, 0.5)),
          ],
          colors: const [
            Color(0xFFFF0000),
            null,
            Color(0xFF00FF00),
            Color(0xFF0000FF),
          ],
        );

        expect(build().hashCode, build().hashCode);
      });

      test('returns false if the meshes are not equal', () {
        final mesh2 = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
          backgroundColor: const Color.from(
            alpha: 1,
            red: 0,
            green: 1,
            blue: 0,
          ),
          colorSpace: OMeshColorSpace.xyY,
          // smoothColors not provided defaults to true in this case.
        );

        expect(mesh == mesh2, false);
      });
    });

    group('lerp', () {
      final mesh = OMeshRect(
        width: 2,
        height: 2,
        vertices: [
          OVertex(0, 0),
          OVertex(1, 0),
          OVertex(0, 1),
          OVertex(1, 1),
        ],
        colors: const [
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
        ],
        fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
        backgroundColor: const Color.from(alpha: 1, red: 0, green: 1, blue: 0),
        colorSpace: OMeshColorSpace.xyY,
        smoothColors: false,
      );

      test('returns a mesh with the interpolated values', () {
        final mesh2 = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(1, 1),
            OVertex(2, 1),
            OVertex(1, 2),
            OVertex(2, 2),
          ],
          colors: const [
            Color.from(alpha: 1, red: 1, green: 1, blue: 1),
            Color.from(alpha: 1, red: 1, green: 1, blue: 1),
            Color.from(alpha: 1, red: 1, green: 1, blue: 1),
            Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          ],
          fallbackColor: const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          backgroundColor: const Color.from(
            alpha: 1,
            red: 1,
            green: 1,
            blue: 0,
          ),
          colorSpace: OMeshColorSpace.xyY,
          smoothColors: false,
        );

        final lerp = OMeshRect.lerp(mesh, mesh2, 0.5);

        expect(lerp.width, 2);
        expect(lerp.height, 2);
        expect(lerp.vertices, [
          OVertex(0.5, 0.5),
          OVertex(1.5, 0.5),
          OVertex(0.5, 1.5),
          OVertex(1.5, 1.5),
        ]);
        expect(lerp.colors, const [
          // Converted from Color(0xff7f7f7f)
          Color.from(alpha: 1, red: 0.5, green: 0.5, blue: 0.5),
          Color.from(alpha: 1, red: 0.5, green: 0.5, blue: 0.5),
          Color.from(alpha: 1, red: 0.5, green: 0.5, blue: 0.5),
          Color.from(alpha: 1, red: 0.5, green: 0.5, blue: 0.5),
        ]);
        // Converted from Color(0xff7f7fff)
        expect(
          lerp.fallbackColor,
          const Color.from(alpha: 1, red: 0.5, green: 0.5, blue: 1),
        );
        // Converted from Color(0xff7fff00)
        expect(
          lerp.backgroundColor,
          const Color.from(alpha: 1, red: 0.5, green: 1, blue: 0),
        );
        expect(lerp.colorSpace, OMeshColorSpace.xyY);
        expect(lerp.smoothColors, false);
      });
    });

    group('setters', () {
      test('setVertices', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
        );

        final changed = mesh.setVertices([
          OVertex(1, 1),
          OVertex(2, 1),
          OVertex(1, 2),
          OVertex(2, 2),
        ]);

        expect(changed.vertices, [
          OVertex(1, 1),
          OVertex(2, 1),
          OVertex(1, 2),
          OVertex(2, 2),
        ]);
      });

      test('setVertex', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
        );

        final changed = mesh.setVertex(OVertex(1, 1), onIndex: 0);

        expect(changed.vertices, [
          OVertex(1, 1),
          OVertex(1, 0),
          OVertex(0, 1),
          OVertex(1, 1),
        ]);
      });

      test('setFallbackColor', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
        );

        final changed = mesh.setFallbackColor(
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
        );

        expect(
          changed.fallbackColor,
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
        );
      });

      test('setBackgroundColor', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          backgroundColor: const Color.from(
            alpha: 1,
            red: 0,
            green: 1,
            blue: 0,
          ),
        );

        final changed = mesh.setBackgroundColor(
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
        );

        expect(
          changed.backgroundColor,
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
        );
      });

      test('setColors', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
          backgroundColor: const Color.from(
            alpha: 1,
            red: 0,
            green: 1,
            blue: 0,
          ),
          colorSpace: OMeshColorSpace.xyY,
          smoothColors: false,
        );

        final changed = mesh.setColors([
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
        ]);

        expect(changed.colors, const [
          Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          Color.from(alpha: 1, red: 1, green: 1, blue: 1),
        ]);
      });

      test('setColor', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          fallbackColor: const Color.from(alpha: 1, red: 0, green: 0, blue: 1),
          backgroundColor: const Color.from(
            alpha: 1,
            red: 0,
            green: 1,
            blue: 0,
          ),
          colorSpace: OMeshColorSpace.xyY,
          smoothColors: false,
        );

        final changed = mesh.setColor(
          const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          onIndex: 0,
        );

        expect(changed.colors, const [
          Color.from(alpha: 1, red: 1, green: 1, blue: 1),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          Color.from(alpha: 1, red: 0, green: 0, blue: 0),
        ]);
      });

      test('setColorSpace', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          colorSpace: OMeshColorSpace.xyY,
        );

        final changed = mesh.setColorSpace(OMeshColorSpace.lab);

        expect(changed.colorSpace, OMeshColorSpace.lab);
      });

      test('setSmoothColors', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
            Color.from(alpha: 1, red: 0, green: 0, blue: 0),
          ],
          smoothColors: false,
        );

        final changed = mesh.setSmoothColors(true);

        expect(changed.smoothColors, true);
      });
    });

    group('blend mode and opacity', () {
      final mesh = OMeshRect(
        width: 2,
        height: 2,
        vertices: [
          (0.0, 0.0).v, (1.0, 0.0).v, //
          (0.0, 1.0).v, (1.0, 1.0).v, //
        ],
        colors: List.filled(4, const Color(0xff0000ff)),
      );

      test('are normal and opaque by default', () {
        expect(mesh.blendMode, OMeshBlendMode.normal);
        expect(mesh.opacity, 1);
      });

      test('are kept by every other setter', () {
        final set = mesh.copyWith(
          blendMode: OMeshBlendMode.screen,
          opacity: 0.4,
        );
        const color = Color(0xffff0000);
        for (final changed in [
          set.clone(),
          set.copyWith(width: 2),
          set.setVertices(mesh.vertices),
          set.setVertex((0.1, 0.0).v, onIndex: 0),
          set.setColors(mesh.colors),
          set.setColor(color, onIndex: 0),
          set.setFallbackColor(color),
          set.setBackgroundColor(color),
          set.setColorSpace(OMeshColorSpace.lab),
          set.setSmoothColors(false),
        ]) {
          expect(changed.blendMode, OMeshBlendMode.screen);
          expect(changed.opacity, 0.4);
        }
      });

      test('are part of equality', () {
        final blended = mesh.setBlendMode(OMeshBlendMode.screen);
        final faded = mesh.setOpacity(0.5);

        expect(blended, isNot(mesh));
        expect(faded, isNot(mesh));
        expect(blended, mesh.setBlendMode(OMeshBlendMode.screen));
        expect(blended.hashCode, isNot(mesh.hashCode));
        expect(faded.hashCode, isNot(mesh.hashCode));
      });

      test('opacity must be between 0 and 1', () {
        for (final opacity in [-0.1, 1.1, double.nan]) {
          expect(() => mesh.setOpacity(opacity), throwsAssertionError);
        }
      });

      test('lerp fades the opacity and changes the blend mode halfway', () {
        final from = mesh.setOpacity(0.2);
        final to = mesh.copyWith(
          opacity: 0.6,
          blendMode: OMeshBlendMode.multiply,
        );
        final half = OMeshRect.lerp(from, to, 0.5);

        expect(half.opacity, closeTo(0.4, 1e-9));
        expect(half.blendMode, OMeshBlendMode.multiply);
        expect(OMeshRect.lerp(from, to, 0.4).blendMode, from.blendMode);
      });

      test('lerpList pairs by position and fades what has no pair', () {
        final a = mesh.setColor(const Color(0xff000000), onIndex: 0);
        final b = mesh.setColor(const Color(0xffffffff), onIndex: 0);
        final extra = mesh.setOpacity(0.8);

        expect(OMeshRect.lerpList([a], [b, extra], 0), [a]);
        expect(OMeshRect.lerpList([a], [b, extra], 1), [b, extra]);

        final fadingIn = OMeshRect.lerpList([a], [b, extra], 0.25);
        expect(fadingIn.first, OMeshRect.lerp(a, b, 0.25));
        expect(fadingIn.last, extra.setOpacity(0.2));

        final fadingOut = OMeshRect.lerpList([a, extra], [b], 0.25);
        expect(fadingOut.first, OMeshRect.lerp(a, b, 0.25));
        expect(fadingOut.last.opacity, closeTo(0.6, 1e-9));
      });
    });

    group('getHash', () {
      test('takes a codec with only mesh.dart imported', () {
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            OVertex(0, 0),
            OVertex(1, 0),
            OVertex(0, 1),
            OVertex(1, 1),
          ],
          colors: const [
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0xFF000000),
          ],
        );

        final v1 = mesh.getHash(codec: OMeshBinaryFormatCodec.v1);
        final v2 = mesh.getHash();

        expect(v1, isNot(v2));
        expect(OMeshRect.fromHash(hash: v1), mesh);
        expect(OMeshRect.fromHash(hash: v2), mesh);
      });
    });
  });
}
