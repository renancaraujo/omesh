import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:cached_value/cached_value.dart';

import 'package:flutter/foundation.dart'
    show debugPrint, internal, kDebugMode, kIsWeb, visibleForTesting;

import 'package:flutter_shaders/flutter_shaders.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/scatter_layer/scatter_layer.dart';

/// A class that draws a [OMeshRect] into a [Canvas].
///
/// Useful to render mesh gradients outside of widget contexts, such as
/// custom paints, flame engine components, and render objects.
///
/// A tessellation below [minTessellation] fails an assertion in debug mode.
/// In release mode it is painted with [minTessellation]. A tessellation above
/// [maxTessellation] is painted with [maxTessellation], and warns once per
/// value in debug mode.
///
/// As on [OMeshGradient], the mesh is dithered by default. Pass
/// `dither: false` to turn it off.
///
/// Grain and scatter work as on an [OMeshGradient] with one mesh. Their cells
/// follow physical pixels, so pass the device pixel ratio of the target
/// canvas. The mesh is drawn without them until their shaders have loaded:
///
/// ```dart
/// final provider = await OMeshShaderProvider.load();
/// await provider.loadGrainShader();
/// final meshPaint = OMeshRectPaint(
///   shaderProvider: provider,
///   meshRect: mesh,
///   tessellation: 12,
///   debugMode: null,
///   grain: const OMeshGrain(),
///   devicePixelRatio: 2,
/// );
///
/// // In a paint method:
/// meshPaint.paint(canvas, Offset.zero & size);
///
/// // When no longer needed:
/// provider.dispose();
/// ```
///
/// Without scatter, the grain draws each patch twice: once for the strength of
/// the grain and once for the color, with noise between them. On the web with
/// the CanvasKit renderer, it does so with scatter too.
///
/// A see-through patch drawn this way takes its grain from its own color over
/// [OMeshRect.backgroundColor], and never more than its own color allows. So
/// the grain differs from the grain of the color on screen in these cases:
///
/// * A channel of a see-through color at 0 gets no grain, and a low one gets
///   less, whatever lies under it. A see-through black over white has no
///   grain; a see-through red over cyan has grain in red only.
/// * Where see-through patches lie over each other, each brings its own
///   grain. Over a background color the grain there is stronger, and a large
///   [OMeshGrain.amount] makes the color darker.
/// * With unequal [OMeshGrain.shadows], [OMeshGrain.midtones] and
///   [OMeshGrain.highlights], a see-through patch keeps part of the grain of
///   the background color under it.
class OMeshRectPaint({
  /// The shader provider instance associated with this paint.
  required final OMeshShaderProvider shaderProvider,
  required var OMeshRect _meshRect,
  required var int _tessellation,
  required var DebugMode? _debugMode,
  var bool _dither = true,
  var OMeshGrain? _grain,
  var double _devicePixelRatio = 1.0,
}) {
  /// Creates a new [OMeshRectPaint] with the given [shaderProvider]
  /// and [meshRect],
  this
    : assert(
        _tessellation >= minTessellation,
        'tessellation must be at least $minTessellation',
      ) {
    _debugWarnAboveMax(_tessellation);
  }

  /// The smallest tessellation a mesh can be painted with.
  static const minTessellation = 1;

  /// The largest tessellation a mesh is painted with. Higher values are
  /// painted with this one.
  static const maxTessellation = 30;

  /// The tessellation a mesh is painted with when given [tessellation].
  @visibleForTesting
  static int clampTessellation(int tessellation) =>
      tessellation.clamp(minTessellation, maxTessellation);

  static final _warnedTessellations = <int>{};

  static void _debugWarnAboveMax(int tessellation) {
    if (kDebugMode &&
        tessellation > maxTessellation &&
        _warnedTessellations.add(tessellation)) {
      debugPrint(
        'OMesh: tessellation $tessellation is above the maximum of '
        '$maxTessellation. Painting with $maxTessellation.',
      );
    }
  }

  /// The guiding mesh to be rendered.
  OMeshRect get meshRect => _meshRect;
  set meshRect(OMeshRect value) {
    if (value == _meshRect) {
      return;
    }
    _meshRect = value.clone();
    _needsRepaint = true;
  }

  /// The tessellation level of the mesh, from [minTessellation] up.
  ///
  /// Values above [maxTessellation] are painted with [maxTessellation].
  int get tessellation => _tessellation;
  set tessellation(int value) {
    assert(
      value >= minTessellation,
      'tessellation must be at least $minTessellation',
    );
    if (value == _tessellation) return;
    _debugWarnAboveMax(value);
    _tessellation = value;
    _needsRepaint = true;
  }

  int get _paintedTessellation => clampTessellation(_tessellation);

  /// The visual cue drawn on the mesh.
  DebugMode? get debugMode => _debugMode;
  set debugMode(DebugMode? value) {
    if (value == _debugMode) return;
    _debugMode = value;
    _needsRepaint = true;
  }

  /// Whether to dither the mesh to remove banding.
  ///
  /// {@macro omesh-dither}
  bool get dither => _dither;
  set dither(bool value) {
    if (value == _dither) return;
    _dither = value;
    _needsRepaint = true;
  }

  /// The grain and scatter applied to the mesh.
  ///
  /// Null, or [OMeshGrain.none], draws the mesh exactly as without grain.
  OMeshGrain? get grain => _grain;
  set grain(OMeshGrain? value) {
    if (value == _grain) return;
    _grain = value;
    _needsRepaint = true;
  }

  /// The number of physical pixels per logical pixel of the target canvas.
  ///
  /// Used to draw grain and scatter at one cell per physical pixel. A canvas
  /// does not carry this value, so widgets pass
  /// `MediaQuery.devicePixelRatioOf(context)`. Defaults to 1. A value that
  /// is not finite or not above 0 draws the mesh without either.
  double get devicePixelRatio => _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    _needsRepaint = true;
  }

  /// The paint the grain noise is drawn with.
  final Paint _noisePaint = Paint()..blendMode = BlendMode.modulate;

  /// The vertices of each patch, front to back, drawn by both grain passes
  /// of one paint.
  final List<Vertices> _grainVertices = [];

  /// The grain uniforms of the background color for the mesh shader: the
  /// premultiplied color, then the strength its rectangle stores in the
  /// grain strength pass. All 0 without a background color.
  final Float32List _grainBackground = Float32List(7);

  /// Whether the mesh needs to be repainted.
  bool get needsRepaint => _needsRepaint;
  bool _needsRepaint = true;

  /// Marks the mesh as needing to be repainted.
  void markNeedsRepaint() {
    _needsRepaint = true;
  }

  /// A [CachedValue] that holds the undistorted vertices of the mesh.
  ///
  /// It is dependent on the [meshRect]'s width and height.
  late final CachedValue<List<OVertex>> _textureVerticesCache =
      CachedValue(
        () {
          return List.generate(
            growable: false,
            meshRect.width * meshRect.height,
            (index) {
              final x = index % meshRect.width / (meshRect.width - 1);
              final y = index ~/ meshRect.width / (meshRect.height - 1);
              return OVertex(x, y);
            },
          );
        },
      ).withDependency(
        () => (
          meshRect.width,
          meshRect.height,
        ),
      );

  /// A [CachedValue] that holds the indices of vertices in groups
  /// of 4 that form a patch  of the mesh.
  ///
  /// It is dependent on the [meshRect]'s width and height.
  late final CachedValue<List<List<int>>> _patchesCache =
      CachedValue(() {
        final mw = meshRect.width;
        final mh = meshRect.height;
        final nRectX = mw - 1;
        final nRectY = mh - 1;

        return List.generate(
          growable: false,
          nRectX * nRectY,
          (index) {
            final y = index ~/ nRectX;
            final x = index % nRectX;

            return [
              (x, y).onGrid(mw, mh), (x + 1, y).onGrid(mw, mh), //
              (x, y + 1).onGrid(mw, mh), (x + 1, y + 1).onGrid(mw, mh), //
            ];
          },
        );
      }).withDependency(
        () => (
          meshRect.width,
          meshRect.height,
        ),
      );

  /// A [CachedValue] that holds the vertex colors of the mesh, premultiplied
  /// and converted to [OMeshRect.colorSpace] as 4 floats per vertex.
  ///
  /// It is dependent on the [meshRect].
  late final CachedValue<Float32List> _shaderColorsCache =
      CachedValue<Float32List>(() {
            final colorMixer = OMeshRectColorMixer(meshRect);
            final colorSpace = meshRect.colorSpace;
            final length = meshRect.width * meshRect.height;

            final shaderColors = Float32List(length * 4);
            for (var index = 0; index < length; index++) {
              colorSpace.writeShaderColor(
                colorMixer.getVertexColor(index),
                shaderColors,
                index * 4,
              );
            }
            return shaderColors;
          })
          .withDependency(() => meshRect.colors)
          .withDependency(() => meshRect.fallbackColor)
          .withDependency(() => meshRect.colorSpace)
          .withDependency(() => (meshRect.width, meshRect.height));

  /// A [CachedValue] that holds the per-vertex horizontal and vertical cubic
  /// Hermite color slopes in [OMeshRect.colorSpace].
  ///
  /// It is dependent on the converted vertex colors and the [meshRect]'s width
  /// and height.
  late final CachedValue<(Float32List dx, Float32List dy)> _colorSlopesCache =
      CachedValue<(Float32List dx, Float32List dy)>(
            () => computeShaderColorSlopes(
              shaderColors: _shaderColorsCache.value,
              width: meshRect.width,
              height: meshRect.height,
            ),
          )
          .withDependency(() => _shaderColorsCache.value)
          .withDependency(() => (meshRect.width, meshRect.height));

  /// A [CachedValue] that holds the tessellated mesh.
  late final CachedValue<TessellatedMesh> _tessellatedMeshCache = CachedValue(
    () => TessellatedMesh(
      tessellation: _paintedTessellation,
    ),
  ).withDependency(() => _paintedTessellation);

  Size _paintSize = Size.zero;

  /// How many times the texture grid was built.
  @visibleForTesting
  int debugTextureGridBuilds = 0;

  late final CachedValue<Float32List> _textureGridCache =
      CachedValue(() {
        debugTextureGridBuilds++;
        final tessellated = _tessellatedMeshCache.value;
        final floatsPerPatch = tessellated.floatsPerPatch;
        final textureMesh = RenderedOMeshRect(
          mesh: meshRect,
          normalizedVerticesOverride: _textureVerticesCache.value,
          rect: Offset.zero & _paintSize,
        );
        final patches = _patchesCache.value;
        final grid = Float32List(patches.length * floatsPerPatch);
        for (final (index, cornerIndices) in patches.indexed) {
          tessellated.writePatchGrid(
            cornerIndices: cornerIndices,
            mesh: textureMesh,
            output: grid,
            offset: index * floatsPerPatch,
          );
        }
        return grid;
      }).withDependency(
        () =>
            (meshRect.width, meshRect.height, _paintSize, _paintedTessellation),
      );

  /// Paints the mesh into the given [canvas] and [rect].
  void paint(Canvas canvas, Rect rect) {
    // In every blend mode, a mesh with an opacity of 0 changes nothing.
    if (meshRect.opacity <= 0) {
      _needsRepaint = false;
      shaderProvider.releaseScatterShader();
      return;
    }
    if (!_paintScattered(canvas, rect)) {
      _paintGrained(canvas, rect);
    }
    switch (debugMode) {
      case null || DebugMode.none || DebugMode.dots:
        break;
      case final mode:
        paintDebug(canvas, rect, mode);
    }
  }

  /// Paints the mesh with its grain, scattered, and returns whether it did.
  ///
  /// Without scatter, or where it cannot be drawn, paints nothing.
  bool _paintScattered(Canvas canvas, Rect rect) {
    final grain = this.grain;
    if (grain == null || grain.scatter <= 0) {
      shaderProvider.releaseScatterShader();
      return false;
    }
    final dpr = devicePixelRatio;
    if (!rect.isFinite || !dpr.isFinite || dpr <= 0) return false;
    final blendMode = meshRect.blendMode.mode;
    if (canScatterLayer) {
      paintStackGrainInLayers(
        canvas,
        rect,
        noise: null,
        grain: grain,
        devicePixelRatio: dpr,
        blendMode: blendMode,
        paintStack: (canvas, rect) => _paintGrained(canvas, rect, alone: true),
      );
    } else {
      final shader = shaderProvider.getScatterShader();
      if (shader == null) return false;
      paintStackGrain(
        canvas,
        rect,
        shader: shader,
        grain: grain,
        devicePixelRatio: dpr,
        blendMode: blendMode,
        paintStack: (canvas, rect) => _paintMesh(canvas, rect, alone: true),
      );
    }
    if (debugMode == DebugMode.dots) {
      paintDebug(canvas, rect, DebugMode.dots);
    }
    return true;
  }

  /// Paints the mesh with its [OMeshGrain.amount] grain.
  ///
  /// With [alone], the mesh does not blend with what is underneath it, and has
  /// no debug dots.
  void _paintGrained(Canvas canvas, Rect rect, {bool alone = false}) {
    final grain = this.grain;
    final dpr = devicePixelRatio;
    if (grain == null ||
        grain.amount <= 0 ||
        !rect.isFinite ||
        !dpr.isFinite ||
        dpr <= 0) {
      _paintMesh(canvas, rect, alone: alone);
      return;
    }
    final noise = shaderProvider.getGrainShader();
    if (noise == null) {
      _paintMesh(canvas, rect, alone: alone);
      return;
    }
    noise
      ..setFloat(0, rect.left)
      ..setFloat(1, rect.top)
      ..setFloat(2, dpr)
      ..setFloat(3, (grain.seed % 997).toDouble());
    _noisePaint.shader = noise;
    _paintMesh(canvas, rect, visibleGrain: grain, alone: alone);
  }

  /// Paints the mesh into [canvas] at [rect], with the debug dots when they
  /// are enabled.
  ///
  /// With [visibleGrain], the mesh gets that grain, with the noise shader
  /// already set on [_noisePaint]. With [alone], it does not blend with what
  /// is under it, and has no debug dots.
  void _paintMesh(
    Canvas canvas,
    Rect rect, {
    OMeshGrain? visibleGrain,
    bool alone = false,
  }) {
    _needsRepaint = false;
    _paintSize = rect.size;

    // Extract the current texture vertices, patches, shader colors and
    // (when smoothing is enabled) color slopes from the caches.
    final textureVertices = _textureVerticesCache.value;
    final patches = _patchesCache.value;
    final shaderColors = _shaderColorsCache.value;
    final colorSlopes = meshRect.smoothColors ? _colorSlopesCache.value : null;

    // Denormalize the vertices and infer control points.
    final verticesMesh = RenderedOMeshRect(
      mesh: meshRect,
      rect: rect,
    );
    final tessellated = _tessellatedMeshCache.value;
    final textureGrid = _textureGridCache.value;
    final floatsPerPatch = tessellated.floatsPerPatch;

    Vertices verticesFor(int index, {bool frontToBack = false}) {
      final gridOffset = index * floatsPerPatch;
      return tessellated.getVerticesForPatch(
        cornerIndices: patches[index],
        verticesMesh: verticesMesh,
        textureCoordinates: Float32List.sublistView(
          textureGrid,
          gridOffset,
          gridOffset + floatsPerPatch,
        ),
        frontToBack: frontToBack,
      );
    }

    Paint shaderPaint(int index, int shaderIndex, _MeshPass pass) {
      final cornerIndices = patches[index];
      return _getShaderPaint(
        shaderIndex: shaderIndex,
        pass: pass,
        textureTopLeft: textureVertices[cornerIndices[0]],
        textureBottomRight: textureVertices[cornerIndices[3]],
        cornerIndices: cornerIndices,
        shaderColors: shaderColors,
        colorSlopes: colorSlopes,
        rect: rect,
      );
    }

    // With dither on, the background is drawn inside the layer, so the
    // dithered patches are blended onto it before the only rounding to
    // 8 bits. Drawn under the layer, the layer's restore rounds a second
    // time without dither and the bands come back. With grain, it is drawn
    // inside the layer too, where it gets grain. A blend mode or an opacity
    // applies to the layer, so it holds the background as well.
    final blendMode = alone ? OMeshBlendMode.normal : meshRect.blendMode;
    final opacity = meshRect.opacity;
    final backgroundInLayer =
        dither ||
        visibleGrain != null ||
        blendMode != OMeshBlendMode.normal ||
        opacity < 1;
    final backgroundColor = meshRect.backgroundColor;
    if (backgroundColor != null && !backgroundInLayer) {
      canvas.drawRect(rect, Paint()..color = backgroundColor);
    }
    canvas.saveLayer(
      rect,
      Paint()
        ..blendMode = blendMode.mode
        ..color = Color.from(alpha: opacity, red: 0, green: 0, blue: 0),
    );

    final count = patches.length;
    if (visibleGrain == null) {
      if (backgroundColor != null && backgroundInLayer) {
        canvas.drawRect(rect, Paint()..color = backgroundColor);
      }

      // Draw each patch one at a time, back to front.
      for (var shaderIndex = 0; shaderIndex < count; shaderIndex++) {
        final index = count - 1 - shaderIndex;
        final vertices = verticesFor(index);
        try {
          canvas.drawVertices(
            vertices,
            BlendMode.srcOver,
            shaderPaint(index, shaderIndex, _MeshPass.color),
          );
        } finally {
          vertices.dispose();
        }
      }
    } else {
      // Grain in three steps. Each patch, and then the background, is drawn
      // front to back, under what is already in the layer:
      //  1. The grain strength of each patch and of the background.
      //  2. Noise over the whole layer, which multiplies the strength and
      //     clears the alpha.
      //  3. The color of each patch and of the background, half a strength
      //     lower. The layer ends with color + strength * (noise - 0.5).
      // The color pass has its own shaders: on the web, a shader drawn twice
      // in one picture uses its last uniforms for both draws.
      // Both passes draw the same shapes as the mesh without grain, so the
      // layer gets the same alpha.
      // Each patch takes its grain from its color over the background color,
      // as the shader works it out from these uniforms.
      final grainBackground = _layerColor(backgroundColor);
      _setGrainBackground(grainBackground, visibleGrain);
      final kept = _grainVertices;
      try {
        for (var index = 0; index < count; index++) {
          final vertices = verticesFor(index, frontToBack: true);
          kept.add(vertices);
          canvas.drawVertices(
            vertices,
            BlendMode.srcOver,
            shaderPaint(index, count - 1 - index, _MeshPass.grainStrength)
              ..blendMode = BlendMode.dstOver,
          );
        }
        if (grainBackground != null) {
          canvas.drawRect(
            rect,
            Paint()
              ..color = _grainedBackground(
                grainBackground,
                visibleGrain,
                strengthPass: true,
              )
              ..blendMode = BlendMode.dstOver,
          );
        }
        // The noise covers the whole layer, so every pixel that holds a
        // strength.
        canvas.drawPaint(_noisePaint);
        for (var index = 0; index < count; index++) {
          canvas.drawVertices(
            kept[index],
            BlendMode.srcOver,
            shaderPaint(index, count + index, _MeshPass.grainColor)
              ..blendMode = BlendMode.dstOver,
          );
        }
        if (grainBackground != null) {
          canvas.drawRect(
            rect,
            Paint()
              ..color = _colorPassBackground(
                backgroundColor!,
                grainBackground,
                visibleGrain,
              )
              ..blendMode = BlendMode.dstOver,
          );
        }
      } finally {
        for (final vertices in kept) {
          vertices.dispose();
        }
        kept.clear();
      }
    }
    if (!alone && debugMode == DebugMode.dots) {
      _paintDots(canvas, rect, verticesMesh);
    }
    canvas.restore();
  }

  /// [color] as an 8-bit layer stores it: in extended sRGB, with each
  /// premultiplied channel cut to 0..1 and on the nearest 8-bit step. The
  /// channels are premultiplied in 32-bit floats, as the engine
  /// premultiplies a paint color, so they round to the same step. Null
  /// without a color or with an alpha of 0.
  static Color? _layerColor(Color? color) {
    if (color == null || color.a <= 0) {
      return null;
    }
    final srgb = color.withValues(colorSpace: ColorSpace.extendedSRGB);
    final floats = _layerFloats
      ..[0] = srgb.a
      ..[1] = srgb.r
      ..[2] = srgb.g
      ..[3] = srgb.b;
    double channel(int index) {
      floats[index] *= floats[0];
      final premultiplied = floats[index].clamp(0.0, 1.0);
      return (premultiplied * 255).roundToDouble() / 255 / srgb.a;
    }

    return Color.from(
      alpha: srgb.a,
      red: channel(1),
      green: channel(2),
      blue: channel(3),
      colorSpace: ColorSpace.extendedSRGB,
    );
  }

  /// The alpha and channels of a color in 32-bit floats, for [_layerColor].
  static final Float32List _layerFloats = Float32List(4);

  /// [color] as the mesh shader draws a patch of that color in the grain
  /// strength pass, with [strengthPass], or else in the grain color pass.
  static Color _grainedBackground(
    Color color,
    OMeshGrain grain, {
    required bool strengthPass,
  }) {
    final alpha = color.a;
    final most = _grainPeak(color, grain);
    double channel(double value) {
      final strength = _grainStrength(value, alpha, most);
      if (strengthPass) {
        return strength / alpha;
      }
      final lo = math.min<double>(value, 0);
      return math.max(lo, value - 0.5 * strength / alpha);
    }

    return Color.from(
      alpha: alpha,
      red: channel(color.r),
      green: channel(color.g),
      blue: channel(color.b),
      colorSpace: color.colorSpace,
    );
  }

  /// The color of the background rectangle in the grain color pass:
  /// [stored], the [_layerColor] of [background], half its grain strength
  /// lower. A channel of [background] outside 0..1 has no grain and keeps
  /// its value, which a wide gamut layer shows.
  static Color _colorPassBackground(
    Color background,
    Color stored,
    OMeshGrain grain,
  ) {
    final under = _grainedBackground(stored, grain, strengthPass: false);
    final wide = background.withValues(colorSpace: ColorSpace.extendedSRGB);
    double channel(double wideValue, double value) {
      final premultiplied = wideValue * wide.a;
      return premultiplied < 0 || premultiplied > 1 ? wideValue : value;
    }

    return Color.from(
      alpha: under.a,
      red: channel(wide.r, under.r),
      green: channel(wide.g, under.g),
      blue: channel(wide.b, under.b),
      colorSpace: ColorSpace.extendedSRGB,
    );
  }

  /// The color [OMeshRectPaint] draws the background [color] with in the
  /// grain color pass. Null without a color to draw.
  @visibleForTesting
  static Color? debugGrainBackground(Color color, OMeshGrain grain) {
    final stored = _layerColor(color);
    return stored == null ? null : _colorPassBackground(color, stored, grain);
  }

  /// Writes the grain uniforms of the background [color] into
  /// [_grainBackground].
  void _setGrainBackground(Color? color, OMeshGrain grain) {
    final values = _grainBackground;
    if (color == null) {
      values.fillRange(0, values.length, 0);
      return;
    }
    final alpha = color.a;
    final most = _grainPeak(color, grain);
    values
      ..[0] = color.r * alpha
      ..[1] = color.g * alpha
      ..[2] = color.b * alpha
      ..[3] = alpha
      ..[4] = _grainStrength(color.r, alpha, most)
      ..[5] = _grainStrength(color.g, alpha, most)
      ..[6] = _grainStrength(color.b, alpha, most);
  }

  /// The most grain moves a channel of [color], as in the mesh shader.
  static double _grainPeak(Color color, OMeshGrain grain) {
    final brightness =
        0.2126 * color.r.clamp(0.0, 1.0) +
        0.7152 * color.g.clamp(0.0, 1.0) +
        0.0722 * color.b.clamp(0.0, 1.0);
    return math.max<double>(
      0,
      grain.amount * _grainResponse(brightness, grain),
    );
  }

  /// The grain strength the strength pass stores for a channel [value] of
  /// a color with [alpha], whose grain moves a channel at most [most]:
  /// premultiplied, and rounded to an even number of 8-bit steps. The color
  /// pass takes away half of it, so a color on the steps stays on them and
  /// rounds as it does without grain.
  static double _grainStrength(double value, double alpha, double most) {
    final lo = math.min<double>(value, 0);
    final hi = math.max<double>(value, 1);
    final size = math.min(most, math.min(value - lo, hi - value));
    return 2 * (alpha * size * 255 + 0.5).floorToDouble() / 255;
  }

  /// The grain weight at [brightness], as in the mesh shader.
  static double _grainResponse(double brightness, OMeshGrain grain) {
    double smoothstep(double from, double to, double x) {
      final t = ((x - from) / (to - from)).clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    double mix(double a, double b, double t) => a + (b - a) * t;
    final low = mix(
      grain.shadows,
      grain.midtones,
      smoothstep(0, 0.5, brightness),
    );
    return mix(low, grain.highlights, smoothstep(0.5, 1, brightness));
  }

  /// The radius of a debug dot, in logical pixels.
  static const _debugDotRadius = 0.8;

  /// The color of a debug line on an edge of a patch.
  static const _patchEdgeColor = Color(0xccffffff);

  /// The color of a debug line on an edge of a triangle.
  static const _triangleEdgeColor = Color(0x99ffffff);

  /// The width of a debug line: one physical pixel, at any scale. Skia draws
  /// lines of this width the fastest.
  static const _debugLineWidth = 0.0;

  /// Paints the visual cue of [mode] for the mesh, whatever [debugMode] is.
  ///
  /// A mesh with an opacity of 0 has none.
  @internal
  void paintDebug(Canvas canvas, Rect rect, DebugMode mode) {
    if (mode == DebugMode.none || meshRect.opacity <= 0) return;
    final rendered = RenderedOMeshRect(mesh: meshRect, rect: rect);
    canvas
      ..save()
      ..clipRect(rect);
    switch (mode) {
      case DebugMode.none:
        break;
      case DebugMode.dots:
        _paintDots(canvas, rect, rendered);
      case DebugMode.patchEdges:
        canvas.drawPath(
          patchEdges(rendered),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = _patchEdgeColor
            ..strokeWidth = _debugLineWidth,
        );
      case DebugMode.triangles:
        _paintTriangles(canvas, rendered);
    }
    canvas.restore();
  }

  /// The vertices of the tessellated mesh, row by row, as x and y pairs.
  ({Float32List points, int columns, int rows}) _tessellatedGrid(
    RenderedOMeshRect rendered,
  ) {
    final tessellated = _tessellatedMeshCache.value;
    final tessellation = _paintedTessellation;
    final patchesPerRow = meshRect.width - 1;
    final columns = patchesPerRow * tessellation + 1;
    final rows = (meshRect.height - 1) * tessellation + 1;
    final points = Float32List(columns * rows * 2);

    final patchGrid = Float32List(tessellated.floatsPerPatch);
    final patchRowLength = (tessellation + 1) * 2;
    for (final (index, cornerIndices) in _patchesCache.value.indexed) {
      tessellated.writePatchGrid(
        cornerIndices: cornerIndices,
        mesh: rendered,
        output: patchGrid,
      );
      // Neighboring patches share the vertices on the edge between them.
      final firstRow = index ~/ patchesPerRow * tessellation;
      final firstColumn = index % patchesPerRow * tessellation;
      for (var row = 0; row <= tessellation; row++) {
        final start = ((firstRow + row) * columns + firstColumn) * 2;
        points.setRange(
          start,
          start + patchRowLength,
          patchGrid,
          row * patchRowLength,
        );
      }
    }
    return (points: points, columns: columns, rows: rows);
  }

  /// Paints a dot on each vertex of the tessellated mesh, with the inverse
  /// of the color under it.
  void _paintDots(Canvas canvas, Rect rect, RenderedOMeshRect rendered) {
    final dots = _tessellatedGrid(rendered).points;

    // The layer inverts the colors under all the dots in one blend.
    canvas.saveLayer(rect, Paint()..blendMode = BlendMode.difference);
    if (kIsWeb) {
      // Skia draws round points one by one.
      paintDotsAsTriangles(
        canvas,
        dots,
        radius: _debugDotRadius,
        devicePixelRatio: devicePixelRatio,
      );
    } else {
      canvas.drawRawPoints(
        PointMode.points,
        dots,
        Paint()
          ..color = const Color(0xffffffff)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = _debugDotRadius * 2,
      );
    }
    canvas.restore();
  }

  /// Paints a line on each edge of the triangles of the tessellated mesh.
  void _paintTriangles(Canvas canvas, RenderedOMeshRect rendered) {
    final (:points, :columns, :rows) = _tessellatedGrid(rendered);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = _triangleEdgeColor
      ..strokeWidth = _debugLineWidth;
    if (kIsWeb) {
      // Skia draws separate lines in one go when their edges are not smooth.
      canvas.drawRawPoints(
        PointMode.lines,
        triangleEdgeLines(points, columns: columns, rows: rows),
        paint..isAntiAlias = false,
      );
    } else {
      canvas.drawPath(
        triangleEdgePath(points, columns: columns, rows: rows),
        paint,
      );
    }
  }

  Paint _getShaderPaint({
    required int shaderIndex,
    required _MeshPass pass,
    required OVertex textureTopLeft,
    required OVertex textureBottomRight,
    required List<int> cornerIndices,
    required Float32List shaderColors,
    required (Float32List dx, Float32List dy)? colorSlopes,
    required Rect rect,
  }) {
    final grain = this.grain;
    final grainPass = pass != _MeshPass.color;
    return Paint()
      ..shader = (shaderProvider.getShaderFor(shaderIndex)
        ..setFloatUniforms(
          (s) {
            s
              ..setSize(rect.size)
              ..setFloats([
                textureTopLeft.x,
                textureTopLeft.y,
              ])
              ..setFloats([
                textureBottomRight.x,
                textureBottomRight.y,
              ])
              ..setShaderVec4s(shaderColors, cornerIndices)
              ..setColorSpace(meshRect.colorSpace)
              ..setFloat(dither ? 1.0 : 0.0)
              // Grain uniforms, in omesh.frag order: pass, amount, the
              // weights in shadows, midtones and highlights, then the
              // background color and its strength.
              ..setFloat(pass.index.toDouble());
            if (grainPass && grain != null) {
              s
                ..setFloat(grain.amount)
                ..setFloat(grain.shadows)
                ..setFloat(grain.midtones)
                ..setFloat(grain.highlights);
              for (var i = 0; i < _grainBackground.length; i++) {
                s.setFloat(_grainBackground[i]);
              }
            } else {
              s.setZeros(4 + _grainBackground.length);
            }
            s.setBool(meshRect.smoothColors);
            if (colorSlopes case (final dx, final dy)) {
              s
                ..setShaderVec4s(dx, cornerIndices)
                ..setShaderVec4s(dy, cornerIndices);
            } else {
              s.setZeros(32);
            }
          },
        ));
  }
}

/// What the mesh shader draws, by its uGrainPass value.
enum _MeshPass() {
  /// The mesh color.
  color,

  /// The grain strength, with the mesh alpha.
  grainStrength,

  /// The mesh color, half a grain strength lower.
  grainColor,
}

extension on (int, int) {
  int onGrid(int gridWidth, int gridHeight) {
    return $2 * gridWidth + $1;
  }
}

extension on UniformsSetter {
  void setBool(bool value) {
    setFloat(value ? 1.0 : 0.0);
  }

  void setColorSpace(OMeshColorSpace colorSpace) {
    setFloat(
      switch (colorSpace) {
        OMeshColorSpace.lab => 0.0,
        OMeshColorSpace.linear => 1.0,
        OMeshColorSpace.xyY => 2.0,
        OMeshColorSpace.oklab => 3.0,
      },
    );
  }

  void setShaderVec4s(Float32List values, List<int> indices) {
    for (final index in indices) {
      final offset = index * 4;
      setFloat(values[offset]);
      setFloat(values[offset + 1]);
      setFloat(values[offset + 2]);
      setFloat(values[offset + 3]);
    }
  }

  void setZeros(int count) {
    for (var i = 0; i < count; i++) {
      setFloat(0);
    }
  }
}
