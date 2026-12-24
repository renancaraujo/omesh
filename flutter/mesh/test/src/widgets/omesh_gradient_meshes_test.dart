import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';

const _size = 16;
const _rect = Rect.fromLTWH(0, 0, _size + 0.0, _size + 0.0);

const _blue = Color(0xff3050c0);
const _orange = Color(0xffe09030);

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

final GlobalKey<State<StatefulWidget>> _boundaryKey = GlobalKey();

/// Pumps [gradient] and returns its pixels.
Future<Uint8List> _render(WidgetTester tester, Widget gradient) async {
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(size: _rect.size, child: gradient),
      ),
    ),
  );
  return await _pixels(tester);
}

/// The pixels of what is on screen.
Future<Uint8List> _pixels(WidgetTester tester) async {
  final boundary =
      _boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester
      .runAsync(() async => await _bytes(await boundary.toImage())))!;
}

/// The pixels [paint] draws.
Future<Uint8List> _draw(
  WidgetTester tester,
  void Function(Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  return (await tester.runAsync(
    () async => await _bytes(await picture.toImage(_size, _size)),
  ))!;
}

Future<Uint8List> _bytes(ui.Image image) async {
  final data = await image.toByteData();
  image.dispose();
  return data!.buffer.asUint8List();
}

int _maxDifference(Uint8List a, Uint8List b) {
  var most = 0;
  for (var i = 0; i < a.length; i++) {
    final difference = (a[i] - b[i]).abs();
    if (difference > most) most = difference;
  }
  return most;
}

void main() {
  Future<void> load(WidgetTester tester) =>
      tester.runAsync(OMeshShaderProvider.load);

  group('$OMeshGradient with several meshes', () {
    testWidgets('paints the first mesh at the bottom', (tester) async {
      await load(tester);
      final both = await _render(
        tester,
        OMeshGradient(meshes: [_flat(_blue), _flat(_orange)], dither: false),
      );
      final top = await _render(
        tester,
        OMeshGradient(meshes: [_flat(_orange)], dither: false),
      );
      expect(_maxDifference(both, top), 0);
    });

    testWidgets('blends each mesh with its mode and opacity', (tester) async {
      await load(tester);
      for (final mode in OMeshBlendMode.values) {
        for (final opacity in [1.0, 0.6]) {
          final actual = await _render(
            tester,
            OMeshGradient(
              dither: false,
              meshes: [
                _flat(_blue),
                _flat(_orange).copyWith(blendMode: mode, opacity: opacity),
              ],
            ),
          );
          final expected = await _draw(tester, (canvas) {
            canvas
              ..drawRect(_rect, Paint()..color = _blue)
              ..drawRect(
                _rect,
                Paint()
                  ..color = _orange.withValues(alpha: opacity)
                  ..blendMode = mode.mode,
              );
          });
          expect(
            _maxDifference(actual, expected),
            lessThanOrEqualTo(1),
            reason: '$mode at $opacity',
          );
        }
      }
    });

    testWidgets('fades the background color with the mesh', (tester) async {
      await load(tester);
      const clear = Color(0x00000000);
      for (final dither in [false, true]) {
        final actual = await _render(
          tester,
          OMeshGradient(
            dither: dither,
            meshes: [
              _flat(_blue),
              _flat(clear).setBackgroundColor(_orange).setOpacity(0.5),
            ],
          ),
        );
        final expected = await _draw(tester, (canvas) {
          canvas
            ..drawRect(_rect, Paint()..color = _blue)
            ..drawRect(_rect, Paint()..color = _orange.withValues(alpha: 0.5));
        });
        expect(_maxDifference(actual, expected), lessThanOrEqualTo(2));
      }
    });

    testWidgets('repaints when a mesh is added, changed or removed',
        (tester) async {
      await load(tester);
      Future<Uint8List> render(List<OMeshRect> meshes) => _render(
            tester,
            OMeshGradient(meshes: meshes, dither: false),
          );
      final blue = _flat(_blue);
      final orange = _flat(_orange);

      final one = await render([blue]);
      final two = await render([blue, orange]);
      final faded = await render([blue, orange.setOpacity(0.5)]);
      final back = await render([blue]);

      expect(_maxDifference(one, two), greaterThan(50));
      expect(_maxDifference(two, faded), greaterThan(20));
      expect(_maxDifference(one, back), 0);
    });

    testWidgets('paints nothing without meshes', (tester) async {
      await load(tester);
      final pixels = await _render(tester, const OMeshGradient(meshes: []));
      expect(pixels, everyElement(0));
    });
  });

  group('$AnimatedOMeshGradient with several meshes', () {
    List<OMeshRect> shown(WidgetTester tester) =>
        tester.widget<OMeshGradient>(find.byType(OMeshGradient)).meshes;

    Widget animated(List<OMeshRect> meshes) => AnimatedOMeshGradient(
          meshes: meshes,
          duration: const Duration(milliseconds: 100),
        );

    testWidgets('animates each mesh and fades in a new one', (tester) async {
      final from = [_flat(_blue)];
      final to = [_flat(_orange), _flat(_blue)];

      await tester.pumpWidget(animated(from));
      await tester.pumpWidget(animated(to));
      await tester.pump(const Duration(milliseconds: 50));
      expect(shown(tester), OMeshRect.lerpList(from, to, 0.5));

      await tester.pump(const Duration(milliseconds: 50));
      expect(shown(tester), to);
    });

    testWidgets('keeps going when rebuilt with equal meshes', (tester) async {
      final from = [_flat(_blue)];

      await tester.pumpWidget(animated(from));
      await tester.pumpWidget(animated([_flat(_orange)]));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(animated([_flat(_orange)]));
      await tester.pump(const Duration(milliseconds: 50));

      expect(shown(tester), [_flat(_orange)]);
    });
  });
}
