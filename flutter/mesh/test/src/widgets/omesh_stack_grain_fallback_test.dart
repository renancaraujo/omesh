import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

// Each test file runs in its own isolate, so no shader has loaded here.

/// A mesh with the same [color] everywhere.
OMeshRect _flat(Color color) => OMeshRect(
  width: 2,
  height: 2,
  colorSpace: OMeshColorSpace.linear,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: List.filled(4, color),
);

void main() {
  testWidgets(
    'meshes that draw their own grain are blended with each other before '
    'they are blended with the page',
    (tester) async {
      const page = Color(0xff3050c0);
      const under = Color(0x80e09030);
      const over = Color(0xff40a060);
      const rect = Rect.fromLTWH(0, 0, 8, 8);
      OMeshShaderProvider.debugStackGrainShaderAssetKeys = const [
        'missing.frag',
      ];
      await tester.runAsync(() async {
        final provider = await OMeshShaderProvider.load();
        await OMeshShaderProvider.debugLoadStackGrainShader();
        await provider.loadGrainShader();
        provider.dispose();
      });
      expect(tester.takeException(), isNotNull);

      Future<Uint8List> pixels(Widget child) async {
        final key = GlobalKey();
        await tester.pumpWidget(
          Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox.fromSize(size: rect.size, child: child),
            ),
          ),
        );
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        return (await tester.runAsync(() async {
          final image = await boundary.toImage();
          final data = await image.toByteData();
          image.dispose();
          return data!.buffer.asUint8List();
        }))!;
      }

      for (final first in [OMeshBlendMode.normal, OMeshBlendMode.screen]) {
        final actual = await pixels(
          ColoredBox(
            color: page,
            child: OMeshGradient(
              meshes: [
                _flat(under).setBlendMode(first),
                _flat(over).setBlendMode(OMeshBlendMode.multiply),
              ],
              dither: false,
              grain: const OMeshGrain(
                scatter: 0,
                shadows: 0,
                midtones: 0,
                highlights: 0,
              ),
            ),
          ),
        );
        final expected = await pixels(
          CustomPaint(
            painter: _Painter(
              (canvas) => canvas
                ..drawColor(page, BlendMode.src)
                ..saveLayer(rect, Paint()..blendMode = first.mode)
                ..drawRect(rect, Paint()..color = under)
                ..drawRect(
                  rect,
                  Paint()
                    ..color = over
                    ..blendMode = BlendMode.multiply,
                )
                ..restore(),
            ),
          ),
        );
        for (var i = 0; i < expected.length; i++) {
          expect(actual[i], closeTo(expected[i], 2), reason: '$first at $i');
        }
      }
    },
  );
}

class _Painter(final void Function(Canvas canvas) draw) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => draw(canvas);

  @override
  bool shouldRepaint(_Painter oldDelegate) => true;
}
