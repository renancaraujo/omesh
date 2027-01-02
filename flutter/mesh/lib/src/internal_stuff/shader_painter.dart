import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/shader_mix.dart';
import 'package:mesh/src/internal_stuff/shader_program.dart';

/// Draws a picture with an [OMeshShader] over it.
///
/// Holds the fragment shaders of its last paint. Two gradients do not share
/// one: on the web, a fragment shader drawn twice in a picture uses its last
/// uniforms for both draws.
class OMeshShaderPainter() {
  /// Creates a painter that holds no fragment shaders yet.
  this;

  /// The largest side, in pixels, of the image a shader reads. A larger
  /// picture is drawn smaller and stretched.
  static const maxImageSide = 4096;

  /// The fragment shader of each part of the last paint, by its asset.
  final Map<String, _BoundShader> _fragmentShaders = {};

  /// The fragment shaders this painter holds.
  @visibleForTesting
  List<FragmentShader> get debugFragmentShaders => [
    for (final bound in _fragmentShaders.values) bound.fragmentShader,
  ];

  /// Draws what [paintPicture] paints into [rect], with [shader] over it, onto
  /// [canvas] with [blendMode].
  ///
  /// A shader that is not active, has not loaded or could not be loaded is
  /// left out, as is every shader with a [rect] or a [devicePixelRatio] that
  /// is not finite or not above 0. The first paint with a shader starts
  /// loading it.
  void paint(
    Canvas canvas,
    Rect rect, {
    required OMeshShader shader,
    required double devicePixelRatio,
    required BlendMode blendMode,
    required void Function(Canvas canvas, Rect rect) paintPicture,
  }) {
    if (kDebugMode) _debugCountPaint();
    final physicalSize = rect.size * devicePixelRatio;
    final hasPixels =
        rect.isFinite && physicalSize.isFinite && !physicalSize.isEmpty;

    final used = <String>{};
    void paintPart(OMeshShader? shader, BlendMode blendMode) {
      FragmentProgram? program;
      if (shader != null && shader.isActive && hasPixels) {
        final shaderProgram = OMeshShaderProgram.of(shader.asset);
        program = shaderProgram.program;
        if (!shaderProgram.loadStarted) unawaited(shaderProgram.load());
      }
      if (shader == null || program == null) {
        canvas.saveLayer(rect, Paint()..blendMode = blendMode);
        paintPicture(canvas, rect);
        canvas.restore();
        return;
      }
      used.add(shader.asset);
      _paintShader(
        canvas,
        rect,
        shader: shader,
        program: program,
        devicePixelRatio: devicePixelRatio,
        blendMode: blendMode,
        paintPicture: paintPicture,
      );
    }

    final saveCount = canvas.getSaveCount();
    try {
      final parts = OMeshShaderMix.partsOf(shader);
      if (parts case [final part]) {
        paintPart(part.shader, blendMode);
      } else {
        canvas.saveLayer(rect, Paint()..blendMode = blendMode);
        for (final (:shader, :share) in parts) {
          canvas.saveLayer(
            rect,
            Paint()
              ..blendMode = BlendMode.plus
              ..color = Color.from(alpha: share, red: 0, green: 0, blue: 0),
          );
          paintPart(shader, BlendMode.srcOver);
          canvas.restore();
        }
        canvas.restore();
      }
    } finally {
      canvas.restoreToCount(saveCount);
      _disposeAllBut(used);
    }
  }

  void _paintShader(
    Canvas canvas,
    Rect rect, {
    required OMeshShader shader,
    required FragmentProgram program,
    required double devicePixelRatio,
    required BlendMode blendMode,
    required void Function(Canvas canvas, Rect rect) paintPicture,
  }) {
    final size = rect.size;
    final values = {
      for (final MapEntry(key: name, :value) in shader.values.entries)
        name: _floatsOf(name, value),
    };
    var bound = _fragmentShaders[shader.asset];
    if (bound == null || !bound.takes(values)) {
      // A uniform that lost its value would keep the last one.
      _fragmentShaders.remove(shader.asset)?.fragmentShader.dispose();
      bound = _BoundShader(program.fragmentShader(), values);
      _fragmentShaders[shader.asset] = bound;
    }
    bound.set(size: size, devicePixelRatio: devicePixelRatio, values: values);
    final fragmentShader = bound.fragmentShader;

    Image? image;
    final detail = shader.detail;
    if (detail == null || detail > 0) {
      var scale = math.min(detail ?? devicePixelRatio, devicePixelRatio);
      scale = math.min(scale, maxImageSide / size.longestSide);
      // A whole number of pixels, which the picture is stretched to fill, so
      // no pixel on an edge is half empty.
      final width = math.max(1, (size.width * scale).round());
      final height = math.max(1, (size.height * scale).round());
      image = _drawImage(width, height, (canvas) {
        canvas.scale(width / size.width, height / size.height);
        paintPicture(canvas, Offset.zero & size);
      });
      if (kDebugMode) _debugWarnSlow(shader, width, height);
    }
    try {
      if (image != null) _setImage(shader, fragmentShader, image);
      canvas
        ..save()
        ..translate(rect.left, rect.top)
        ..drawRect(
          Offset.zero & size,
          Paint()
            ..shader = fragmentShader
            ..blendMode = blendMode
            ..isAntiAlias = false,
        )
        ..restore();
    } finally {
      image?.dispose();
    }
  }

  /// An image of what [draw] draws.
  static Image _drawImage(
    int width,
    int height,
    void Function(Canvas canvas) draw,
  ) {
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

  static void _setImage(
    OMeshShader shader,
    FragmentShader fragmentShader,
    Image image,
  ) {
    try {
      fragmentShader.setImageSampler(
        0,
        image,
        filterQuality: FilterQuality.low,
      );
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        FlutterError(
          'The shader ${shader.asset} has no `uImage`.\n'
          'Give it a `detail` of 0, so that no picture of the meshes is made '
          'for it. Flutter says: $error',
        ),
        stackTrace,
      );
    }
  }

  /// The floats of the uniform [name] with this [value].
  static List<double> _floatsOf(String name, Object value) => switch (value) {
    final num value => [value.toDouble()],
    final bool value => [if (value) 1 else 0],
    final Offset value => [value.dx, value.dy],
    final Size value => [value.width, value.height],
    final Color value => _premultiplied(value),
    final List<double> value => value,
    final List<Color> value => [
      for (final color in value) ..._premultiplied(color),
    ],
    _ => throw ArgumentError.value(value, name, 'not a value of a uniform'),
  };

  static List<double> _premultiplied(Color color) {
    final srgb = color.withValues(colorSpace: ColorSpace.extendedSRGB);
    return [srgb.r * srgb.a, srgb.g * srgb.a, srgb.b * srgb.a, srgb.a];
  }

  void _disposeAllBut(Set<String> used) {
    _fragmentShaders.removeWhere((asset, bound) {
      if (used.contains(asset)) return false;
      bound.fragmentShader.dispose();
      return true;
    });
  }

  /// Disposes the fragment shaders, which hold the images of the last paint.
  ///
  /// The painter can paint again after it.
  void release() => _disposeAllBut(const {});

  /// Images with more pixels than this take CanvasKit a noticeable part of a
  /// frame to copy.
  static const _slowImagePixels = 100000;

  /// Paints in a row, each within [_movingInterval] of the one before, that
  /// make a gradient a moving one.
  static const _movingPaints = 10;
  static const _movingInterval = Duration(milliseconds: 500);

  /// Whether the renderer copies each image through main memory.
  @visibleForTesting
  static bool debugCopiesImages = kIsWeb && isCanvasKit;

  /// The assets of the shaders already warned about.
  @visibleForTesting
  static final debugWarnedAssets = <String>{};

  final _debugSinceLastPaint = Stopwatch();
  int _debugPaintsInARow = 0;

  void _debugCountPaint() {
    final follows =
        _debugSinceLastPaint.isRunning &&
        _debugSinceLastPaint.elapsed < _movingInterval;
    _debugPaintsInARow = follows ? _debugPaintsInARow + 1 : 0;
    _debugSinceLastPaint
      ..reset()
      ..start();
  }

  /// Says, once for each shader, that CanvasKit is slow to draw a moving
  /// gradient with it.
  void _debugWarnSlow(OMeshShader shader, int width, int height) {
    if (!debugCopiesImages ||
        _debugPaintsInARow < _movingPaints ||
        width * height < _slowImagePixels ||
        !debugWarnedAssets.add(shader.asset)) {
      return;
    }
    debugPrint(
      'OMesh: ${shader.asset} is slow on CanvasKit, the web renderer of this '
      'session. CanvasKit copies an image of the meshes, $width x $height '
      'pixels, through main memory for every frame that moves. WebAssembly '
      'does not: try `flutter run --wasm`. Safari and Firefox use CanvasKit '
      'by default.',
    );
  }
}

/// A fragment shader and the places of its uniforms.
///
/// Flutter looks a uniform up by its name, which is slow to do for every paint.
class _BoundShader._(
  final FragmentShader fragmentShader,

  /// Empty for a shader that does not have it.
  final List<UniformFloatSlot> _size,

  /// Empty for a shader that does not have it.
  final List<UniformFloatSlot> _pixelRatio,
  final Map<String, List<UniformFloatSlot>> _values,
) {
  /// Finds the uniforms of [fragmentShader] that [values] are for.
  factory(FragmentShader fragmentShader, Map<String, List<double>> values) {
    try {
      return _BoundShader._(
        fragmentShader,
        _optionalSlots(fragmentShader, 'uSize', 2),
        _optionalSlots(fragmentShader, 'uPixelRatio', 1),
        {
          for (final MapEntry(key: name, value: floats) in values.entries)
            name: _slots(fragmentShader, name, floats.length),
        },
      );
    } on Object {
      fragmentShader.dispose();
      rethrow;
    }
  }

  static List<UniformFloatSlot> _slots(
    FragmentShader fragmentShader,
    String name,
    int length,
  ) => [
    for (var i = 0; i < length; i++) fragmentShader.getUniformFloat(name, i),
  ];

  static List<UniformFloatSlot> _optionalSlots(
    FragmentShader fragmentShader,
    String name,
    int length,
  ) {
    try {
      return _slots(fragmentShader, name, length);
      // There is no other way to ask whether a shader has a uniform.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      return const [];
    }
  }

  /// Whether [values] are for the same uniforms as the ones before.
  bool takes(Map<String, List<double>> values) =>
      values.length == _values.length &&
      values.entries.every((e) => _values[e.key]?.length == e.value.length);

  /// Sets every uniform but the image.
  void set({
    required Size size,
    required double devicePixelRatio,
    required Map<String, List<double>> values,
  }) {
    _setSlots(_size, [size.width, size.height]);
    _setSlots(_pixelRatio, [devicePixelRatio]);
    values.forEach((name, floats) => _setSlots(_values[name]!, floats));
  }

  static void _setSlots(List<UniformFloatSlot> slots, List<double> floats) {
    for (final (index, slot) in slots.indexed) {
      slot.set(floats[index]);
    }
  }
}
