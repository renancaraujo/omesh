import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

// Each test file runs in its own isolate, so no shader has loaded here.

final OMeshRect _grey = OMeshRect(
  width: 2,
  height: 2,
  colorSpace: OMeshColorSpace.linear,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, //
    (0.0, 1.0).v, (1.0, 1.0).v, //
  ],
  colors: List.filled(4, const Color(0xff808080)),
);

void main() {
  testWidgets(
    'when the shader for several meshes cannot be loaded, it is reported '
    'once and each mesh draws its own grain',
    (tester) async {
      OMeshShaderProvider.debugStackGrainShaderAssetKeys = const [
        'missing.frag',
      ];
      final key = GlobalKey();
      Widget gradient(double amount) => Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox.square(
            dimension: 32,
            child: OMeshGradient(
              meshes: [_grey, _grey],
              grain: OMeshGrain(amount: amount, scatter: 0),
            ),
          ),
        ),
      );

      await tester.pumpWidget(gradient(0.1));
      final provider = (await tester.runAsync(OMeshShaderProvider.load))!;
      addTearDown(provider.dispose);
      await tester.runAsync(OMeshShaderProvider.debugLoadStackGrainShader);
      await tester.pump();
      expect(tester.takeException(), isNotNull);

      // The shader for one mesh loads next.
      expect(OMeshShaderProvider.debugGrainShaderLoadStarted, isTrue);
      await tester.runAsync(provider.loadGrainShader);
      await tester.pump();
      expect(tester.takeException(), isNull);

      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final values = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data!.buffer.asUint8List().toSet();
      });
      expect(values!.length, greaterThan(20));

      await tester.pumpWidget(gradient(0.2));
      expect(tester.takeException(), isNull);
    },
  );
}
