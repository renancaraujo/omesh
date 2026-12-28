import 'dart:typed_data';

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
  colors: const [
    Color(0xff808080), Color(0xff808080), //
    Color(0xff808080), Color(0xff808080), //
  ],
);

final GlobalKey _boundaryKey = GlobalKey();

Future<Uint8List> _pixels(WidgetTester tester) async {
  final boundary =
      _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

Widget _gradient(OMeshGrain grain) => Center(
  child: RepaintBoundary(
    key: _boundaryKey,
    child: SizedBox.square(
      dimension: 32,
      child: OMeshGradient(meshes: [_grey], grain: grain, dither: false),
    ),
  ),
);

void main() {
  testWidgets(
    'a gradient whose grain shader cannot be loaded reports it once and '
    'draws the mesh without grain',
    (tester) async {
      OMeshShaderProvider.debugGrainShaderAssetKeys = const ['missing.frag'];
      const grain = OMeshGrain(amount: 0.1, scatter: 0, shadows: 1);

      await tester.pumpWidget(_gradient(grain));
      // The grain shader starts loading along with the mesh shader.
      expect(OMeshShaderProvider.debugGrainShaderLoadStarted, isTrue);

      final provider = (await tester.runAsync(OMeshShaderProvider.load))!;
      addTearDown(provider.dispose);
      await tester.runAsync(provider.loadGrainShader);
      await tester.pump();

      final error = tester.takeException();
      expect(error, isNotNull);
      expect(provider.getGrainShader(), isNull);
      expect((await _pixels(tester)).toSet(), {0x80, 0xff});

      await tester.pumpWidget(_gradient(grain.copyWith(amount: 0.2)));
      await tester.runAsync(provider.loadGrainShader);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect((await _pixels(tester)).toSet(), {0x80, 0xff});
    },
  );
}
