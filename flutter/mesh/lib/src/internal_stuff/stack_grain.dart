import 'dart:math' as math;
import 'dart:ui';

import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/grain_blender/grain_blender.dart';
import 'package:mesh/src/internal_stuff/scatter_layer/scatter_layer.dart';

/// The largest side, in pixels, of the image [paintStackGrain] draws a stack
/// into. A larger stack is drawn smaller and stretched.
const maxStackImageSide = 4096;

/// Draws what [paintStack] paints into [rect], with the scatter and the grain
/// of [grain] laid once over the finished picture.
///
/// The picture is drawn into an image first. Each pixel takes its color from
/// a point of the image up to [OMeshGrain.scatter] away, and its grain
/// follows that color. [shader] is the `omesh_stack_grain.frag` shader. Both
/// effects have one cell per physical pixel, at [devicePixelRatio] physical
/// pixels per logical pixel.
///
/// The finished picture is drawn onto [canvas] with [blendMode].
///
/// With a [rect] or a [devicePixelRatio] that is not finite or not above 0,
/// the stack is drawn without either.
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
    // Whole pixels only. The stack covers a part of the last pixel of a size
    // between two whole ones, and scatter would spread what shows through it.
    width = math.max(1, (physicalSize.width + 1e-3).floor());
    height = math.max(1, (physicalSize.height + 1e-3).floor());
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
      ..setFloat(12, grain.scatter)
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
/// grain and scatter can be drawn at.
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

/// Draws what [paintStack] paints into [rect] in a layer, and lays the
/// scatter and the grain of [grain] over the finished layer.
///
/// The picture is the one [paintStackGrain] draws, without an image. The
/// layer is drawn onto [canvas] with [blendMode].
///
/// [noise] is the `omesh_grain_noise.frag` shader, or null to draw no grain.
/// The grain needs [canBlendGrain] and the scatter [canScatterLayer]; an
/// effect that does not work here is left out. With a [rect] or a
/// [devicePixelRatio] that is not finite or not above 0, the stack is drawn
/// without either.
void paintStackGrainInLayers(
  Canvas canvas,
  Rect rect, {
  required FragmentShader? noise,
  required OMeshGrain grain,
  required double devicePixelRatio,
  required void Function(Canvas canvas, Rect rect) paintStack,
  BlendMode blendMode = BlendMode.srcOver,
}) {
  if (_physicalSize(rect, devicePixelRatio) == null) {
    paintStack(canvas, rect);
    return;
  }
  final blendsGrain = noise != null && grain.amount > 0 && canBlendGrain;
  final scatters = grain.scatter > 0 && canScatterLayer;
  final saveCount = canvas.getSaveCount();
  try {
    // Without either effect, the layer still blends the stack as one picture.
    if (blendsGrain || !scatters) {
      canvas.saveLayer(rect, Paint()..blendMode = blendMode);
    }
    final grainLayer = canvas.getSaveCount();
    if (scatters) {
      // A left or right edge in the middle of a pixel is rounded to the left by
      // the meshes and to the right by the clip, so move the clip a little.
      final nudge = 1e-3 / devicePixelRatio;
      canvas
        ..save()
        ..clipRect(rect.translate(-nudge, 0), doAntiAlias: false);
      saveScatterLayer(
        canvas,
        rect,
        grain: grain,
        devicePixelRatio: devicePixelRatio,
        blendMode: blendsGrain ? BlendMode.srcOver : blendMode,
      );
    }
    paintStack(canvas, rect);
    canvas.restoreToCount(grainLayer);
    if (blendsGrain) {
      noise
        ..setFloat(0, rect.left)
        ..setFloat(1, rect.top)
        ..setFloat(2, devicePixelRatio)
        ..setFloat(3, (grain.seed % 997).toDouble());
      blendGrain(canvas, noise: noise, grain: grain);
    }
  } finally {
    canvas.restoreToCount(saveCount);
  }
}
