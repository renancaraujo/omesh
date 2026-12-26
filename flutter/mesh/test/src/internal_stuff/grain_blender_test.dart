@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Matrix4;
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/grain_blender/grain_blender.dart';
import 'package:mesh/src/internal_stuff/grain_blender/grain_blender_web.dart'
    show loadGrainBlender;

JSObject _canvasKit(String type) => globalContext
    .getProperty<JSObject>('flutterCanvasKit'.toJS)
    .getProperty<JSObject>(type.toJS);

JSObject _prototype(String type) =>
    _canvasKit(type).getProperty<JSObject>('prototype'.toJS);

JSAny? _drawPaint() => _prototype('Canvas')['drawPaint'];

/// The first pixel of a layer filled with [below], after [draw].
Future<Uint8List> _pixel(
  Color below,
  void Function(Canvas canvas) draw, {
  ImageByteFormat format = ImageByteFormat.rawStraightRgba,
}) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..saveLayer(const Rect.fromLTWH(0, 0, 4, 4), Paint())
    ..drawRect(const Rect.fromLTWH(0, 0, 4, 4), Paint()..color = below);
  draw(canvas);
  canvas.restore();
  final image = recorder.endRecording().toImageSync(4, 4);
  final bytes = await image.toByteData(format: format);
  return bytes!.buffer.asUint8List(0, 4);
}

/// Noise of one value everywhere, 1 for the brightest grain.
Shader _noise(double value) {
  final color = Color.from(alpha: 1, red: value, green: value, blue: value);
  return Gradient.linear(Offset.zero, const Offset(4, 0), [color, color]);
}

/// One color everywhere, with its red, green and blue already multiplied by
/// its alpha, so they can be above it.
Future<Shader> _premultiplied(List<int> rgba) async {
  final image = Completer<Image>();
  decodeImageFromPixels(
    Uint8List.fromList(rgba),
    1,
    1,
    PixelFormat.rgba8888,
    image.complete,
  );
  return ImageShader(
    await image.future,
    TileMode.clamp,
    TileMode.clamp,
    Matrix4.identity().storage,
  );
}

/// Counts the calls of [name] on [object] until the test ends.
int Function() _countCalls(JSObject object, String name) {
  final original = object.getProperty<JSFunction>(name.toJS);
  var calls = 0;
  addTearDown(() => object[name] = original);
  object[name] = ((JSObject self, [JSAny? argument]) {
    calls++;
    return original.callAsFunction(self, argument);
  }).toJSCaptureThis;
  return () => calls;
}

void main() {
  const grain = OMeshGrain(amount: 0.1, shadows: 1, midtones: 1, highlights: 1);

  testWidgets(
    'is not made for a gradient with one mesh',
    (tester) async {
      final made = _countCalls(_canvasKit('RuntimeEffect'), 'MakeForBlender');
      await tester.pumpWidget(
        OMeshGradient(
          meshes: [
            OMeshRect(
              width: 2,
              height: 2,
              vertices: [
                (0.0, 0.0).v, (1.0, 0.0).v, //
                (0.0, 1.0).v, (1.0, 1.0).v, //
              ],
              colors: List.filled(4, const Color(0xff3050c0)),
            ),
          ],
          grain: grain,
        ),
      );
      expect(made(), 0);
    },
    skip: !isCanvasKit,
  );

  test('works with the CanvasKit renderer', () {
    expect(canBlendGrain, isCanvasKit);
  });

  group(
    'blendGrain',
    () {
      Future<Uint8List> blend(Color below, double noise) => _pixel(
            below,
            (canvas) => blendGrain(canvas, noise: _noise(noise), grain: grain),
          );

      test('moves a color by the amount', () async {
        const below = Color(0xFF808080);
        expect((await blend(below, 1)).first, closeTo(128 + 25.5, 1));
        expect((await blend(below, 0)).first, closeTo(128 - 25.5, 1));
      });

      test('leaves black, white and clear pixels as they are', () async {
        expect(await blend(const Color(0xFF000000), 1), [0, 0, 0, 255]);
        expect(await blend(const Color(0xFFFFFFFF), 0), [255, 255, 255, 255]);
        expect((await blend(const Color(0x00000000), 1)).last, 0);
      });

      test('keeps the alpha of a see-through color', () async {
        final pixel = await blend(const Color(0x80808080), 1);
        expect(pixel.last, 0x80);
        expect(pixel.first, closeTo(128 + 25.5, 2));
      });

      test('keeps a color brighter than its alpha', () async {
        const bright = [229, 64, 64, 128];
        final color = await _premultiplied(bright);
        for (final noise in [0.0, 1.0]) {
          final grained = await _pixel(
            const Color(0x00000000),
            (canvas) {
              canvas.drawPaint(Paint()..shader = color);
              blendGrain(
                canvas,
                noise: _noise(noise),
                grain: const OMeshGrain(shadows: 0, midtones: 0, highlights: 0),
              );
            },
            format: ImageByteFormat.rawRgba,
          );
          expect(grained, bright, reason: 'noise $noise');
        }
      });

      test('takes noise with an alpha of 0, as its shader draws', () async {
        final noise = await _premultiplied([255, 255, 255, 0]);
        final pixel = await _pixel(
          const Color(0xFF808080),
          (canvas) => blendGrain(canvas, noise: noise, grain: grain),
        );
        expect(pixel.first, closeTo(128 + 25.5, 1));
        expect(pixel.last, 255);
      });

      test('leaves CanvasKit as it was', () async {
        final before = _drawPaint();
        await blend(const Color(0xFF808080), 1);
        expect(_drawPaint().strictEquals(before).toDart, isTrue);
      });
    },
    skip: !isCanvasKit,
  );

  group(
    'loadGrainBlender',
    () {
      /// Sets [name] of [object] to [value] until the test ends.
      void change(JSObject object, String name, JSAny? value) {
        final original = object[name];
        addTearDown(() => object[name] = original);
        object[name] = value;
      }

      test('returns the blender', () {
        expect(loadGrainBlender(), isNotNull);
      });

      test('returns null when CanvasKit cannot make blenders', () {
        change(_canvasKit('RuntimeEffect'), 'MakeForBlender', null);
        expect(loadGrainBlender(), isNull);
      });

      test('returns null when the blender does not compile', () {
        change(
          _canvasKit('RuntimeEffect'),
          'MakeForBlender',
          ((JSAny? source) => null).toJS,
        );
        expect(loadGrainBlender(), isNull);
      });

      test('returns null when CanvasKit makes no blender', () {
        change(
          _prototype('RuntimeEffect'),
          'makeBlender',
          ((JSAny? uniforms) => null).toJS,
        );
        expect(loadGrainBlender(), isNull);
      });

      test('returns null when a paint does not take the blender', () {
        void refuse(JSAny? blender) => throw StateError('no blenders');
        final before = _drawPaint();
        change(_prototype('Paint'), 'setBlender', refuse.toJS);
        expect(loadGrainBlender(), isNull);
        expect(_drawPaint().strictEquals(before).toDart, isTrue);
      });

      test('frees the effect it cannot use', () {
        void refuse(JSAny? blender) => throw StateError('no blenders');
        final freed = _countCalls(_prototype('RuntimeEffect'), 'delete');
        change(_prototype('Paint'), 'setBlender', refuse.toJS);
        expect(loadGrainBlender(), isNull);
        expect(freed(), 1);
      });

      test('draws with the blend mode of blendGrain', () {
        final modes = <JSAny?>[];
        change(
          _prototype('Paint'),
          'setBlendMode',
          ((JSObject self, JSAny? mode) {
            modes.add(mode);
            return null;
          }).toJSCaptureThis,
        );
        expect(loadGrainBlender(), isNotNull);
        final dst = _canvasKit('BlendMode')['Dst'];
        expect(modes.any((mode) => mode.strictEquals(dst).toDart), isTrue);
      });

      test('returns null when Flutter draws in another way', () {
        final canvas = _prototype('Canvas');
        final original = canvas['drawPaint']!;
        final object = globalContext.getProperty<JSObject>('Object'.toJS);
        void define(JSObject property) => object.callMethodVarArgs<JSAny?>(
              'defineProperty'.toJS,
              [canvas, 'drawPaint'.toJS, property],
            );
        addTearDown(
          () => define(
            JSObject()
              ..['value'] = original
              ..['writable'] = true.toJS
              ..['configurable'] = true.toJS
              ..['enumerable'] = true.toJS,
          ),
        );
        // The replacement is ignored, so Flutter calls the original.
        define(
          JSObject()
            ..['get'] = (() => original).toJS
            ..['set'] = ((JSAny? value) {}).toJS
            ..['configurable'] = true.toJS,
        );
        expect(loadGrainBlender(), isNull);
      });
    },
    skip: !isCanvasKit,
  );
}
