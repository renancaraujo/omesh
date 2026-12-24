import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show isCanvasKit, visibleForTesting;
import 'package:mesh/mesh.dart';

@JS('window.flutterCanvasKit')
external JSObject? get _canvasKit;

/// The grain of `omesh_stack_grain.frag`, as a Skia blender: a shader that is
/// given the pixel it draws over.
///
/// `noise` comes from `omesh_grain_noise.frag`, with -1..1 stored in 0..1.
const _source = '''
uniform float uAmount;
uniform float3 uWeights;

half4 main(half4 noise, half4 below) {
  if (below.a <= 0.0) return below;
  float3 c = below.rgb / below.a;
  float y = dot(c, float3(0.2126, 0.7152, 0.0722));
  float lo = mix(uWeights.x, uWeights.y, smoothstep(0.0, 0.5, y));
  float response = mix(lo, uWeights.z, smoothstep(0.5, 1.0, y));
  float s = max(0.0, uAmount * response);
  float n = noise.r * 2.0 - 1.0;
  c += min(float3(s), min(c, 1.0 - c)) * n;
  return half4(half3(c * below.a), below.a);
}
''';

final JSObject? _effect = loadGrainBlender();

/// Compiles the blender and draws with it once, off screen.
///
/// Returns null without the CanvasKit renderer, when CanvasKit lacks what the
/// blender needs, and when the blender does not reach the paint Flutter draws
/// with.
@visibleForTesting
JSObject? loadGrainBlender() {
  if (!isCanvasKit) return null;
  final effects = _canvasKit?.getProperty<JSObject?>('RuntimeEffect'.toJS);
  if (effects == null ||
      !_has(effects, 'MakeForBlender') ||
      !_has(_prototype('RuntimeEffect'), 'makeBlender') ||
      !_has(_prototype('Paint'), 'setBlender') ||
      !_has(_prototype('Canvas'), 'drawPaint')) {
    return null;
  }
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  try {
    final effect = effects.callMethod<JSObject?>(
      'MakeForBlender'.toJS,
      _source.toJS,
    );
    if (effect == null) return null;
    return _drawPaint(canvas, Paint(), effect, const OMeshGrain())
        ? effect
        : null;
  } on Object {
    return null;
  } finally {
    recorder.endRecording().dispose();
  }
}

JSObject? _prototype(String type) => _canvasKit
    ?.getProperty<JSObject?>(type.toJS)
    ?.getProperty<JSObject?>('prototype'.toJS);

bool _has(JSObject? object, String method) =>
    object?.getProperty<JSAny?>(method.toJS).isA<JSFunction>() ?? false;

/// Whether [blendGrain] works here.
bool get canBlendGrain => _effect != null;

/// Draws [noise] over the layer of [canvas] as grain.
///
/// The grain of each pixel follows the color the layer has there. The alpha
/// of the layer does not change.
void blendGrain(
  Canvas canvas, {
  required Shader noise,
  required OMeshGrain grain,
}) {
  final paint = Paint()
    ..shader = noise
    ..blendMode = BlendMode.dst;
  _drawPaint(canvas, paint, _effect!, grain);
}

/// Calls [Canvas.drawPaint] with a blender of [effect] on [paint], and
/// returns whether the blender was used.
///
/// `dart:ui` has no blenders. The blender is set on the paint Flutter hands
/// to CanvasKit's `drawPaint`, which is replaced for this one call.
bool _drawPaint(
  Canvas canvas,
  Paint paint,
  JSObject effect,
  OMeshGrain grain,
) {
  final uniforms = Float32List.fromList([
    grain.amount,
    grain.shadows,
    grain.midtones,
    grain.highlights,
  ]);
  final blender = effect.callMethod<JSObject>(
    'makeBlender'.toJS,
    uniforms.toJS,
  );
  final skCanvas = _prototype('Canvas')!;
  final drawPaint = skCanvas.getProperty<JSFunction>('drawPaint'.toJS);
  var used = false;
  skCanvas['drawPaint'] = ((JSObject canvas, JSObject paint) {
    paint.callMethod<JSAny?>('setBlender'.toJS, blender);
    drawPaint.callAsFunction(canvas, paint);
    used = true;
  }).toJSCaptureThis;
  try {
    canvas.drawPaint(paint);
  } finally {
    skCanvas['drawPaint'] = drawPaint;
    blender.callMethod<JSAny?>('delete'.toJS);
  }
  return used;
}
