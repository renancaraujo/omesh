@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/scatter_layer/scatter_layer.dart';
import 'package:mesh/src/internal_stuff/scatter_layer/scatter_layer_web.dart'
    show loadScatterEffect;

JSObject _canvasKit(String type) => globalContext
    .getProperty<JSObject>('flutterCanvasKit'.toJS)
    .getProperty<JSObject>(type.toJS);

JSObject _prototype(String type) =>
    _canvasKit(type).getProperty<JSObject>('prototype'.toJS);

JSAny? _saveLayer() => _prototype('Canvas')['saveLayer'];

const _rect = Rect.fromLTWH(8, 8, 48, 48);

/// The pixels of a black to red ramp in [_rect], scattered by [grain], on a
/// picture of 64 by 64 pixels.
Future<Uint8List> _ramp(OMeshGrain grain) async {
  final recorder = PictureRecorder();
  paintStackGrainInLayers(
    Canvas(recorder),
    _rect,
    noise: null,
    grain: grain,
    devicePixelRatio: 1,
    paintStack: (canvas, rect) => canvas.drawRect(
      rect,
      Paint()
        ..shader = Gradient.linear(
          rect.centerLeft,
          rect.centerRight,
          const [Color(0xFF000000), Color(0xFFFF0000)],
        ),
    ),
  );
  final image = recorder.endRecording().toImageSync(64, 64);
  final bytes = await image.toByteData();
  return bytes!.buffer.asUint8List();
}

void main() {
  const scatter = OMeshGrain(amount: 0, scatter: 6);

  test('works with the CanvasKit renderer', () {
    expect(canScatterLayer, isCanvasKit);
  });

  group(
    'saveScatterLayer',
    () {
      test('moves colors by up to the scatter', () async {
        final plain = await _ramp(OMeshGrain.none);
        final scattered = await _ramp(scatter);
        // A pixel to the side is 255 / 48 levels.
        var largest = 0;
        for (var i = 0; i < plain.length; i += 4) {
          final moved = (scattered[i] - plain[i]).abs();
          if (moved > largest) largest = moved;
        }
        expect(largest / (255 / 48), inInclusiveRange(4, 6.5));
      });

      test('fills the rect and nothing around it', () async {
        final scattered = await _ramp(scatter);
        for (var y = 0; y < 64; y++) {
          for (var x = 0; x < 64; x++) {
            final inside = _rect.contains(Offset(x + 0.5, y + 0.5));
            expect(
              scattered[(y * 64 + x) * 4 + 3],
              inside ? 255 : 0,
              reason: 'at $x, $y',
            );
          }
        }
      });

      test('leaves CanvasKit as it was', () async {
        final before = _saveLayer();
        await _ramp(scatter);
        expect(_saveLayer().strictEquals(before).toDart, isTrue);
      });
    },
    skip: !isCanvasKit,
  );

  group(
    'loadScatterEffect',
    () {
      /// Sets [name] of [object] to [value] until the test ends.
      void change(JSObject object, String name, JSAny? value) {
        final original = object[name];
        addTearDown(() => object[name] = original);
        object[name] = value;
      }

      test('returns the effect', () {
        expect(loadScatterEffect(), isNotNull);
      });

      test('returns null when CanvasKit has no displacement filter', () {
        change(_canvasKit('ImageFilter'), 'MakeDisplacementMap', null);
        expect(loadScatterEffect(), isNull);
      });

      test('returns null when the offsets do not compile', () {
        change(
          _canvasKit('RuntimeEffect'),
          'Make',
          ((JSAny? source) => null).toJS,
        );
        expect(loadScatterEffect(), isNull);
      });

      test('returns null when a paint does not take the filter', () {
        void refuse(JSAny? filter) => throw StateError('no filters');
        final before = _saveLayer();
        change(_prototype('Paint'), 'setImageFilter', refuse.toJS);
        expect(loadScatterEffect(), isNull);
        expect(_saveLayer().strictEquals(before).toDart, isTrue);
      });
    },
    skip: !isCanvasKit,
  );
}
