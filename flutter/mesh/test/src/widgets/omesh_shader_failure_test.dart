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

Widget _gradient(double amount) => Center(
  child: RepaintBoundary(
    key: _boundaryKey,
    child: SizedBox.square(
      dimension: 32,
      child: OMeshGradient(
        meshes: [_grey],
        shader: OMeshShader.fromAsset(
          'missing.frag',
          values: {'uAmount': amount},
        ),
        dither: false,
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'a gradient whose shader cannot be loaded reports it once and draws the '
    'mesh without it',
    (tester) async {
      await tester.pumpWidget(_gradient(0.1));
      final provider = (await tester.runAsync(OMeshShaderProvider.load))!;
      addTearDown(provider.dispose);
      await tester.runAsync<void>(
        const OMeshShader.fromAsset('missing.frag').load,
      );
      await tester.pump();
      expect(tester.takeException(), isNotNull);
      expect((await _pixels(tester)).toSet(), {0x80, 0xff});

      await tester.pumpWidget(_gradient(0.2));
      await tester.runAsync<void>(
        const OMeshShader.fromAsset('missing.frag').load,
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect((await _pixels(tester)).toSet(), {0x80, 0xff});
    },
  );
}
