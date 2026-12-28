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
  return (await tester.runAsync(
    () async => await _bytes(await boundary.toImage()),
  ))!;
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

    testWidgets('repaints when a mesh is added, changed or removed', (
      tester,
    ) async {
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

    testWidgets('hints at a change when a mesh or the grain changes', (
      tester,
    ) async {
      await load(tester);
      bool willChange() => tester
          .widget<CustomPaint>(
            find.descendant(
              of: find.byType(OMeshGradient),
              matching: find.byType(CustomPaint),
            ),
          )
          .willChange;
      final meshes = [_flat(_blue), _flat(_orange).setOpacity(0.5)];
      const grain = OMeshGrain(scatter: 0);

      Future<void> pump(List<OMeshRect> meshes, OMeshGrain grain) => tester
          .pumpWidget(OMeshGradient(meshes: List.of(meshes), grain: grain));
      await tester.runAsync(OMeshShaderProvider.debugLoadStackGrainShader);
      await pump(meshes, grain);
      await tester.pump();
      await pump(meshes, grain);
      expect(willChange(), isFalse);

      await pump(meshes, grain.copyWith(amount: 0.1));
      expect(willChange(), isTrue);
      await pump(meshes, grain.copyWith(amount: 0.1));
      expect(willChange(), isFalse);

      await pump(meshes.sublist(0, 1), grain.copyWith(amount: 0.1));
      expect(willChange(), isTrue);
    });

    testWidgets('is not kept as a texture while it blends with the page', (
      tester,
    ) async {
      await load(tester);
      Future<bool> willChangeAfterResize(
        List<OMeshRect> meshes, {
        OMeshGrain? grain,
      }) async {
        for (final side in [16.0, 20.0]) {
          await tester.pumpWidget(
            Center(
              child: SizedBox.square(
                dimension: side,
                child: OMeshGradient(meshes: meshes, grain: grain),
              ),
            ),
          );
        }
        return tester.widget<CustomPaint>(find.byType(CustomPaint)).willChange;
      }

      const grain = OMeshGrain();
      final normal = _flat(_blue);
      final multiply = normal.setBlendMode(OMeshBlendMode.multiply);
      expect(await willChangeAfterResize([normal, normal]), isFalse);
      expect(await willChangeAfterResize([multiply]), isTrue);
      expect(await willChangeAfterResize([normal, multiply]), isTrue);
      // Under grain, only the first mesh blends with the page.
      expect(
        await willChangeAfterResize([multiply, normal], grain: grain),
        isTrue,
      );
      expect(
        await willChangeAfterResize([normal, multiply], grain: grain),
        isFalse,
      );
    });

    testWidgets('follows a list that got shorter in place', (tester) async {
      await load(tester);
      final meshes = [_flat(_blue), _flat(_orange)];
      final gradient = Center(
        child: SizedBox.fromSize(
          size: _rect.size,
          child: OMeshGradient(meshes: meshes),
        ),
      );
      Widget at(double devicePixelRatio) => MediaQuery(
        data: MediaQueryData(devicePixelRatio: devicePixelRatio),
        child: gradient,
      );
      await tester.pumpWidget(at(1));
      meshes.removeLast();
      await tester.pumpWidget(at(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('draws nothing for a mesh with an opacity of 0', (
      tester,
    ) async {
      final provider = (await tester.runAsync(
        () async => await OMeshShaderProvider.load(),
      ))!;
      addTearDown(provider.dispose);
      final paint = OMeshRectPaint(
        shaderProvider: provider,
        meshRect: _flat(_blue).setBackgroundColor(_orange).setOpacity(0),
        debugMode: DebugMode.dots,
        tessellation: 4,
      );
      final canvas = TestRecordingCanvas();
      paint.paint(canvas, _rect);
      expect(canvas.invocations, isEmpty);
      expect(paint.needsRepaint, isFalse);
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

    testWidgets('animates a list that is changed in place', (tester) async {
      final from = _flat(_blue);
      final to = _flat(_orange);
      final meshes = [from];

      await tester.pumpWidget(animated(meshes));
      meshes
        ..[0] = to
        ..add(from);
      await tester.pumpWidget(animated(meshes));
      await tester.pump(const Duration(milliseconds: 50));
      expect(shown(tester), OMeshRect.lerpList([from], [to, from], 0.5));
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
