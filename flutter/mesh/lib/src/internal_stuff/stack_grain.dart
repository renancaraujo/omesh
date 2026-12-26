import 'dart:math' as math;
import 'dart:ui';

import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/grain_blender/grain_blender.dart';

/// The largest side, in pixels, of the image [paintStackGrain] draws a stack
/// into. A larger stack is drawn smaller and stretched.
const maxStackImageSide = 4096;

/// Draws what [paintStack] paints into [rect], with the
/// [OMeshGrain.amount] of [grain] laid once over the finished picture.
///
/// The picture is drawn into an image first, so the grain of each pixel
/// follows the color the whole stack has there. [shader] is the
/// `omesh_stack_grain.frag` shader. The grain has one cell per physical
/// pixel, at [devicePixelRatio] physical pixels per logical pixel.
///
/// The finished picture is drawn onto [canvas] with [blendMode].
///
/// With a [rect] or a [devicePixelRatio] that is not finite or not above 0,
/// the stack is drawn without grain.
void paintStackGrain(
  Canvas canvas,
  Rect rect, {
  required FragmentShader shader,
  required OMeshGrain grain,
  required double devicePixelRatio,
  required void Function(Canvas canvas, Rect rect) paintStack,
  BlendMode blendMode = BlendMode.srcOver,
}) {
  final physicalSize = _physicalSize(rect, devicePixelRatio);
  if (physicalSize == null) {
    paintStack(canvas, rect);
    return;
  }

  final int width;
  final int height;
  final double scaleX;
  final double scaleY;
  final longestSide = physicalSize.longestSide;
  if (longestSide <= maxStackImageSide) {
    width = physicalSize.width.ceil();
    height = physicalSize.height.ceil();
    scaleX = scaleY = devicePixelRatio;
  } else {
    final fit = maxStackImageSide / longestSide;
    width = math.max(1, (physicalSize.width * fit).floor());
    height = math.max(1, (physicalSize.height * fit).floor());
    scaleX = width / rect.width;
    scaleY = height / rect.height;
  }

  final image = _drawImage(width, height, (canvas) {
    canvas.scale(scaleX, scaleY);
    paintStack(canvas, Offset.zero & rect.size);
  });
  try {
    shader
      ..setFloat(0, rect.left)
      ..setFloat(1, rect.top)
      ..setFloat(2, devicePixelRatio)
      ..setFloat(3, grain.amount)
      ..setFloat(4, grain.shadows)
      ..setFloat(5, grain.midtones)
      ..setFloat(6, grain.highlights)
      ..setFloat(7, (grain.seed % 997).toDouble())
      ..setFloat(8, width.toDouble())
      ..setFloat(9, height.toDouble())
      ..setFloat(10, scaleX)
      ..setFloat(11, scaleY)
      ..setImageSampler(0, image);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = shader
        ..blendMode = blendMode
        ..isAntiAlias = false,
    );
  } finally {
    image.dispose();
  }
}

/// The size of [rect] in physical pixels, or null if it is not one that
/// grain can be drawn at.
Size? _physicalSize(Rect rect, double devicePixelRatio) {
  final size = rect.size * devicePixelRatio;
  return rect.isFinite && size.isFinite && !size.isEmpty ? size : null;
}

/// An image of what [draw] draws.
Image _drawImage(int width, int height, void Function(Canvas canvas) draw) {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  try {
    draw(canvas);
  } on Object {
    recorder.endRecording().dispose();
    rethrow;
  }
  final picture = recorder.endRecording();
  try {
    return picture.toImageSync(width, height);
  } finally {
    picture.dispose();
  }
}

/// Draws what [paintStack] paints into [rect] in a layer, and blends the
/// [OMeshGrain.amount] of [grain] over the finished layer.
///
/// The picture is the one [paintStackGrain] draws, without an image. The
/// layer is drawn onto [canvas] with [blendMode].
///
/// [noise] is the `omesh_grain_noise.frag` shader. Works only where
/// [canBlendGrain] is true. With a [rect] or a [devicePixelRatio] that is
/// not finite or not above 0, the stack is drawn without grain.
void paintStackGrainBlended(
  Canvas canvas,
  Rect rect, {
  required FragmentShader noise,
  required OMeshGrain grain,
  required double devicePixelRatio,
  required void Function(Canvas canvas, Rect rect) paintStack,
  BlendMode blendMode = BlendMode.srcOver,
}) {
  if (_physicalSize(rect, devicePixelRatio) == null) {
    paintStack(canvas, rect);
    return;
  }
  noise
    ..setFloat(0, rect.left)
    ..setFloat(1, rect.top)
    ..setFloat(2, devicePixelRatio)
    ..setFloat(3, (grain.seed % 997).toDouble());
  final saveCount = canvas.getSaveCount();
  canvas.saveLayer(rect, Paint()..blendMode = blendMode);
  try {
    paintStack(canvas, rect);
    blendGrain(canvas, noise: noise, grain: grain);
  } finally {
    canvas.restoreToCount(saveCount);
  }
}
