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
/// With a [rect] or a [devicePixelRatio] that is not finite or not above 0,
/// the stack is drawn without grain.
void paintStackGrain(
  Canvas canvas,
  Rect rect, {
  required FragmentShader shader,
  required OMeshGrain grain,
  required double devicePixelRatio,
  required void Function(Canvas canvas, Rect rect) paintStack,
}) {
  final physicalSize = rect.size * devicePixelRatio;
  if (!rect.isFinite || !physicalSize.isFinite || physicalSize.isEmpty) {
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

  final recorder = PictureRecorder();
  paintStack(
    Canvas(recorder)..scale(scaleX, scaleY),
    Offset.zero & rect.size,
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(width, height);
  picture.dispose();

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
      ..isAntiAlias = false,
  );
  image.dispose();
}

/// Draws what [paintStack] paints into [rect] in a layer, and blends the
/// [OMeshGrain.amount] of [grain] over the finished layer.
///
/// The picture is the one [paintStackGrain] draws, without an image.
/// [noise] is the `omesh_grain_noise.frag` shader. Works only where
/// [canBlendGrain] is true.
void paintStackGrainBlended(
  Canvas canvas,
  Rect rect, {
  required FragmentShader noise,
  required OMeshGrain grain,
  required double devicePixelRatio,
  required void Function(Canvas canvas, Rect rect) paintStack,
}) {
  noise
    ..setFloat(0, rect.left)
    ..setFloat(1, rect.top)
    ..setFloat(2, devicePixelRatio)
    ..setFloat(3, (grain.seed % 997).toDouble());
  canvas.saveLayer(rect, Paint());
  paintStack(canvas, rect);
  blendGrain(canvas, noise: noise, grain: grain);
  canvas.restore();
}
