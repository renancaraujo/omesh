import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show isCanvasKit, visibleForTesting;
import 'package:mesh/mesh.dart';

@JS('window.flutterCanvasKit')
external JSObject? get _canvasKit;

/// The offsets of `omesh_stack_grain.frag`, as the displacement map of a Skia
/// image filter: -uScatter..uScatter on each axis, stored in 0..1.
const _source = '''
uniform float2 uOrigin;
uniform float2 uSize;
uniform float uDpr;
uniform float uScatter;
uniform float uSeed;

float3 hash33(float3 p3) {
  p3 = fract(p3 * float3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yxz + 33.33);
  return fract((p3.xxy + p3.yxx) * p3.zyx);
}

float toTriangular(float v) {
  float o = v * 2.0 - 1.0;
  return sign(o) * (1.0 - sqrt(1.0 - abs(o)));
}

half4 main(float2 position) {
  float2 local = position - uOrigin;
  float2 cell = mod(floor(local * uDpr), 4096.0);
  float3 h = hash33(float3(cell, uSeed + 0.5));
  float2 to = local + float2(toTriangular(h.x), toTriangular(h.y)) * uScatter;
  to = uSize - abs(uSize - abs(to));
  // One pixel in from the edges, and as much as an offset is off when it is
  // stored in 8 bits.
  float2 inset = min(float2(1.0 / uDpr + uScatter / 255.0), uSize * 0.5);
  float2 offset = clamp(to, inset, uSize - inset) - local;
  return half4(half2(offset / (2.0 * uScatter) + 0.5), 0.0, 1.0);
}
''';

final JSObject? _effect = loadScatterEffect();

/// Compiles the displacement map and saves a layer with it once, off screen.
///
/// Returns null without the CanvasKit renderer, when CanvasKit lacks what the
/// layer needs, and when the filter does not reach the paint Flutter saves
/// the layer with.
@visibleForTesting
JSObject? loadScatterEffect() {
  if (!isCanvasKit) return null;
  final effects = _canvasKit?.getProperty<JSObject?>('RuntimeEffect'.toJS);
  final filters = _canvasKit?.getProperty<JSObject?>('ImageFilter'.toJS);
  if (effects == null ||
      !_has(effects, 'Make') ||
      !_has(filters, 'MakeDisplacementMap') ||
      !_has(filters, 'MakeShader') ||
      !_has(_prototype('Paint'), 'setImageFilter') ||
      !_has(_prototype('Canvas'), 'saveLayer')) {
    return null;
  }
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  JSObject? effect;
  var works = false;
  try {
    effect = effects.callMethod<JSObject?>('Make'.toJS, _source.toJS);
    if (effect == null) return null;
    works = _saveLayer(
      canvas,
      const Rect.fromLTWH(0, 0, 1, 1),
      Paint(),
      effect,
      const OMeshGrain(scatter: 1),
      1,
    );
    canvas.restore();
    return works ? effect : null;
  } on Object {
    return null;
  } finally {
    if (!works) effect?.callMethod<JSAny?>('delete'.toJS);
    recorder.endRecording().dispose();
  }
}

JSObject? _prototype(String type) => _canvasKit
    ?.getProperty<JSObject?>(type.toJS)
    ?.getProperty<JSObject?>('prototype'.toJS);

bool _has(JSObject? object, String method) =>
    object?.getProperty<JSAny?>(method.toJS).isA<JSFunction>() ?? false;

/// Whether [saveScatterLayer] works here.
bool get canScatterLayer => _effect != null;

/// Saves a layer over [rect] whose picture is scattered when it is restored,
/// and drawn with [blendMode].
///
/// The scattered picture reaches past [rect], so clip to it first.
void saveScatterLayer(
  Canvas canvas,
  Rect rect, {
  required OMeshGrain grain,
  required double devicePixelRatio,
  BlendMode blendMode = BlendMode.srcOver,
}) {
  _saveLayer(
    canvas,
    rect,
    Paint()..blendMode = blendMode,
    _effect!,
    grain,
    devicePixelRatio,
  );
}

/// Calls [Canvas.saveLayer] with the scatter filter on [paint], and returns
/// whether the filter was used.
///
/// `dart:ui` has no displacement filter. It is set on the paint Flutter hands
/// to CanvasKit's `saveLayer`, which is replaced for this one call.
bool _saveLayer(
  Canvas canvas,
  Rect rect,
  Paint paint,
  JSObject effect,
  OMeshGrain grain,
  double devicePixelRatio,
) {
  final uniforms = Float32List.fromList([
    rect.left,
    rect.top,
    rect.width,
    rect.height,
    devicePixelRatio,
    grain.scatter,
    (grain.seed % 997).toDouble(),
  ]);
  final filters = _canvasKit!.getProperty<JSObject>('ImageFilter'.toJS);
  final channels = _canvasKit!.getProperty<JSObject>('ColorChannel'.toJS);
  final shader = effect.callMethod<JSObject>('makeShader'.toJS, uniforms.toJS);
  final map = filters.callMethod<JSObject>('MakeShader'.toJS, shader);
  final filter = filters.callMethodVarArgs<JSObject>(
    'MakeDisplacementMap'.toJS,
    [
      channels.getProperty<JSAny>('Red'.toJS),
      channels.getProperty<JSAny>('Green'.toJS),
      (2 * grain.scatter).toJS,
      map,
      null,
    ],
  );
  final skCanvas = _prototype('Canvas')!;
  final saveLayer = skCanvas.getProperty<JSFunction>('saveLayer'.toJS);
  var used = false;
  skCanvas['saveLayer'] =
      ((
            JSObject canvas,
            JSObject paint,
            JSAny? bounds,
            JSAny? backdrop,
            JSAny? flags,
            JSAny? tileMode,
          ) {
            try {
              paint.callMethod<JSAny?>('setImageFilter'.toJS, filter);
              used = true;
            } on Object {
              // Flutter frees its paint after this call, so nothing is thrown
              // here.
            }
            return saveLayer.callMethodVarArgs<JSAny?>(
              'call'.toJS,
              [canvas, paint, bounds, backdrop, flags, tileMode],
            );
          })
          .toJSCaptureThis;
  try {
    canvas.saveLayer(rect, paint);
  } finally {
    skCanvas['saveLayer'] = saveLayer;
    for (final object in [filter, map, shader]) {
      object.callMethod<JSAny?>('delete'.toJS);
    }
  }
  return used;
}
