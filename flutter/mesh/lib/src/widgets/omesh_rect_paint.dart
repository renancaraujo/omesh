import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:cached_value/cached_value.dart';

import 'package:flutter/foundation.dart'
    show debugPrint, kDebugMode, visibleForTesting;

import 'package:flutter_shaders/flutter_shaders.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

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
/// Grain works as on [OMeshGradient]. Grain cells follow
/// physical pixels, so pass the device pixel ratio of the target canvas,
/// and call [dispose] when done to free the offscreen image the grain uses:
///
/// ```dart
/// final provider = await OMeshShaderProvider.load();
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
/// // When done:
/// meshPaint.dispose();
/// ```
class OMeshRectPaint {
  /// Creates a new [OMeshRectPaint] with the given [shaderProvider]
  /// and [meshRect],
  OMeshRectPaint({
    required this.shaderProvider,
    required OMeshRect meshRect,
    required int tessellation,
    required DebugMode? debugMode,
    bool dither = true,
    OMeshGrain? grain,
    double devicePixelRatio = 1.0,
  })  : assert(
          tessellation >= minTessellation,
          'tessellation must be at least $minTessellation',
        ),
        _debugMode = debugMode,
        _tessellation = tessellation,
        _meshRect = meshRect,
        _dither = dither,
        _grain = grain,
        _devicePixelRatio = devicePixelRatio {
    _debugWarnAboveMax(tessellation);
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

  /// The shader provider instance associated with this paint.
  final OMeshShaderProvider shaderProvider;

  /// The guiding mesh to be rendered.
  OMeshRect get meshRect => _meshRect;
  set meshRect(OMeshRect value) {
    if (value == _meshRect) {
      return;
    }
    _meshRect = value.clone();
    _needsRepaint = true;
  }

  OMeshRect _meshRect;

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

  int _tessellation;

  int get _paintedTessellation => clampTessellation(_tessellation);

  /// The enabled debug features.
  DebugMode? get debugMode => _debugMode;
  set debugMode(DebugMode? value) {
    if (value == _debugMode) return;
    _debugMode = value;
    _needsRepaint = true;
  }

  DebugMode? _debugMode;

  /// Whether to dither the mesh to remove banding.
  ///
  /// {@macro omesh-dither}
  bool get dither => _dither;
  set dither(bool value) {
    if (value == _dither) return;
    _dither = value;
    _needsRepaint = true;
  }

  bool _dither;

  /// The grain and scatter applied to the mesh.
  ///
  /// Null, or [OMeshGrain.none], draws the mesh exactly as without grain.
  OMeshGrain? get grain => _grain;
  set grain(OMeshGrain? value) {
    if (value == _grain) return;
    _grain = value;
    _needsRepaint = true;
  }

  OMeshGrain? _grain;

  /// The number of physical pixels per logical pixel of the target canvas.
  ///
  /// Used to draw [OMeshGrain.amount] grain at one cell per physical pixel.
  /// A canvas does not carry this value, so widgets pass
  /// `MediaQuery.devicePixelRatioOf(context)`. Defaults to 1. A value that
  /// is not finite or not above 0 draws the mesh without that grain.
  double get devicePixelRatio => _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    _needsRepaint = true;
  }

  double _devicePixelRatio;

  /// The offscreen image of the mesh used to draw grain over it.
  Image? _grainImage;

  /// What [_grainImage] was drawn from. Grain amount, weights, the rect
  /// position and the debug dots are applied when the image is drawn, so
  /// they are not part of it. The seed is part of it only with scatter on.
  Object? _grainImageSource;

  /// The shader that draws [_grainImage] with grain. It keeps the image it
  /// was last given alive, so it is disposed with the image.
  FragmentShader? _grainShader;

  /// Whether this paint holds a grain shader.
  @visibleForTesting
  bool get debugHasGrainShader => _grainShader != null;

  bool _disposed = false;

  void _disposeGrainImage() {
    _grainImage?.dispose();
    _grainImage = null;
    _grainImageSource = null;
    _grainShader?.dispose();
    _grainShader = null;
  }

  /// Releases the offscreen image and the shader used for grain.
  ///
  /// Call it when this paint is no longer used. Do not call [paint] after
  /// this.
  void dispose() {
    _disposed = true;
    _disposeGrainImage();
  }

  /// Whether the mesh needs to be repainted.
  bool get needsRepaint => _needsRepaint;
  bool _needsRepaint = true;

  /// Marks the mesh as needing to be repainted.
  ///
  /// The next [paint] also redraws the offscreen image used for grain.
  void markNeedsRepaint() {
    _needsRepaint = true;
    _grainImageSource = null;
  }

  /// A [CachedValue] that holds the undistorted vertices of the mesh.
  ///
  /// It is dependent on the [meshRect]'s width and height.
  late final CachedValue<List<OVertex>> _textureVerticesCache = CachedValue(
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
  late final CachedValue<List<List<int>>> _patchesCache = CachedValue(() {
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

  late final CachedValue<Float32List> _textureGridCache = CachedValue(() {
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
    () => (meshRect.width, meshRect.height, _paintSize, _paintedTessellation),
  );

  /// Paints the mesh into the given [canvas] and [rect].
  void paint(Canvas canvas, Rect rect) {
    assert(!_disposed, 'OMeshRectPaint.paint was called after dispose.');
    final grain = this.grain;
    final dpr = devicePixelRatio;
    if (_disposed ||
        grain == null ||
        grain.amount <= 0 ||
        !rect.isFinite ||
        !dpr.isFinite ||
        dpr <= 0) {
      _disposeGrainImage();
      _paintMesh(canvas, rect);
      return;
    }
    final grainShader = _grainShader ??= shaderProvider.createGrainShader();
    if (grainShader == null) {
      _disposeGrainImage();
      _paintMesh(canvas, rect);
      return;
    }

    // Visible grain: render the mesh into an image, then draw that image
    // through the grain shader. Only the part inside the canvas clip is
    // rendered.
    final visible = rect.intersect(canvas.getLocalClipBounds());
    if (visible.isEmpty) {
      _disposeGrainImage();
      _needsRepaint = false;
      return;
    }
    final double imageLeft;
    final double imageTop;
    final int width;
    final int height;
    final double scaleX;
    final double scaleY;
    final fullWidth = (visible.width * dpr).ceil() + 1;
    final fullHeight = (visible.height * dpr).ceil() + 1;
    if (math.max(fullWidth, fullHeight) <= _maxGrainImageSide) {
      // At physical resolution, on the physical pixel grid of the rect.
      final left = ((visible.left - rect.left) * dpr).floor();
      final top = ((visible.top - rect.top) * dpr).floor();
      width = ((visible.right - rect.left) * dpr).ceil() - left;
      height = ((visible.bottom - rect.top) * dpr).ceil() - top;
      imageLeft = left / dpr;
      imageTop = top / dpr;
      scaleX = scaleY = dpr;
    } else {
      // Smaller, fitted exactly to the visible part, and stretched; grain
      // stays at one cell per physical pixel.
      final fit = _maxGrainImageSide / math.max(visible.width, visible.height);
      width = math.max(1, (visible.width * fit).floor());
      height = math.max(1, (visible.height * fit).floor());
      imageLeft = visible.left - rect.left;
      imageTop = visible.top - rect.top;
      scaleX = width / visible.width;
      scaleY = height / visible.height;
    }
    if (width <= 0 || height <= 0) {
      _disposeGrainImage();
      _paintMesh(canvas, rect);
      return;
    }

    // The image is kept until something that goes into it changes.
    final source = (
      meshRect,
      _paintedTessellation,
      dither,
      grain.scatter,
      grain.scatter > 0 ? grain.seed : 0,
      rect.size,
      imageLeft,
      imageTop,
      width,
      height,
      scaleX,
      scaleY,
    );
    var image = _grainImage;
    if (image == null || source != _grainImageSource) {
      final recorder = PictureRecorder();
      _paintMesh(
        Canvas(recorder)
          ..scale(scaleX, scaleY)
          ..translate(-imageLeft, -imageTop),
        Offset.zero & rect.size,
        debugDots: false,
      );
      final picture = recorder.endRecording();
      image = picture.toImageSync(width, height);
      picture.dispose();
      _grainImage?.dispose();
      _grainImage = image;
      _grainImageSource = source;
    }
    _needsRepaint = false;

    grainShader
      ..setFloat(0, rect.left)
      ..setFloat(1, rect.top)
      ..setFloat(2, dpr)
      ..setFloat(3, grain.amount)
      ..setFloat(4, grain.shadows)
      ..setFloat(5, grain.midtones)
      ..setFloat(6, grain.highlights)
      ..setFloat(7, (grain.seed % 997).toDouble())
      ..setFloat(8, imageLeft)
      ..setFloat(9, imageTop)
      ..setFloat(10, width.toDouble())
      ..setFloat(11, height.toDouble())
      ..setFloat(12, scaleX)
      ..setFloat(13, scaleY)
      ..setImageSampler(0, image);

    // The debug dots go over the grain, in one layer with it, so that they
    // invert the grained mesh alone.
    final debugDots = debugMode?.enableDots ?? false;
    if (debugDots) {
      canvas.saveLayer(rect, Paint());
    }
    canvas.drawRect(
      visible,
      Paint()
        ..shader = grainShader
        ..isAntiAlias = false,
    );
    if (debugDots) {
      _paintDebugDots(canvas, RenderedOMeshRect(mesh: meshRect, rect: rect));
      canvas.restore();
    }
  }

  /// The largest side, in pixels, of the image grain is drawn from.
  ///
  /// GPUs refuse larger images; 4096 is within the limit of nearly all of
  /// them.
  static const _maxGrainImageSide = 4096;

  /// Paints the mesh itself, without visible grain, into [canvas] at [rect],
  /// with the debug dots when [debugDots] is true and they are enabled.
  void _paintMesh(Canvas canvas, Rect rect, {bool debugDots = true}) {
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

    // With dither on, the background is drawn inside the layer, so the
    // dithered patches are blended onto it before the only rounding to
    // 8 bits. Drawn under the layer, the layer's restore rounds a second
    // time without dither and the bands come back.
    final backgroundInLayer = dither;
    final backgroundColor = meshRect.backgroundColor;
    if (backgroundColor != null && !backgroundInLayer) {
      canvas.drawRect(rect, Paint()..color = backgroundColor);
    }
    canvas.saveLayer(
      rect,
      Paint(),
    );
    if (backgroundColor != null && backgroundInLayer) {
      canvas.drawRect(rect, Paint()..color = backgroundColor);
    }

    // Draw each patch one at a time.
    for (final tuple in patches.reversed.indexed) {
      final (patchIndex, cornerIndices) = tuple;
      final [index00, _, _, index11] = cornerIndices;

      final gradientPaint = _getShaderPaint(
        patchIndex: patchIndex,
        textureTopLeft: textureVertices[index00],
        textureBottomRight: textureVertices[index11],
        cornerIndices: cornerIndices,
        shaderColors: shaderColors,
        colorSlopes: colorSlopes,
        rect: rect,
      );

      final gridOffset = (patches.length - 1 - patchIndex) * floatsPerPatch;
      final vertices = tessellated.getVerticesForPatch(
        cornerIndices: cornerIndices,
        verticesMesh: verticesMesh,
        textureCoordinates: Float32List.sublistView(
          textureGrid,
          gridOffset,
          gridOffset + floatsPerPatch,
        ),
      );

      try {
        canvas.drawVertices(
          vertices,
          BlendMode.srcOver,
          gradientPaint,
        );
      } finally {
        vertices.dispose();
      }
    }
    if (debugDots && (debugMode?.enableDots ?? false)) {
      _paintDebugDots(canvas, verticesMesh);
    }
    canvas.restore();
  }

  /// The radius of a debug dot, in logical pixels.
  static const _debugDotRadius = 0.8;

  /// Paints a dot on each vertex of the tessellated mesh, with the inverse
  /// of the color under it.
  void _paintDebugDots(Canvas canvas, RenderedOMeshRect verticesMesh) {
    final tessellated = _tessellatedMeshCache.value;
    final patches = _patchesCache.value;
    final patchesPerRow = meshRect.width - 1;
    final patchesPerColumn = meshRect.height - 1;
    final tessellation = _paintedTessellation;
    final side = tessellation + 1;

    final patchGrid = Float32List(tessellated.floatsPerPatch);
    final dots = Float32List(
      (patchesPerRow * tessellation + 1) *
          (patchesPerColumn * tessellation + 1) *
          2,
    );
    var length = 0;
    for (final (index, cornerIndices) in patches.indexed) {
      tessellated.writePatchGrid(
        cornerIndices: cornerIndices,
        mesh: verticesMesh,
        output: patchGrid,
      );

      // Neighboring patches share the vertices on the edge between them.
      // Each one is taken from the patch on its east and south, so that it
      // is painted once.
      final isLastInRow = index % patchesPerRow == patchesPerRow - 1;
      final isLastInColumn = index ~/ patchesPerRow == patchesPerColumn - 1;
      final columns = isLastInRow ? side : tessellation;
      final rows = isLastInColumn ? side : tessellation;
      for (var row = 0; row < rows; row++) {
        for (var column = 0; column < columns; column++) {
          final i = (row * side + column) * 2;
          dots[length++] = patchGrid[i];
          dots[length++] = patchGrid[i + 1];
        }
      }
    }

    canvas.drawRawPoints(
      PointMode.points,
      dots,
      Paint()
        ..color = const Color(0xffffffff)
        ..blendMode = BlendMode.difference
        ..strokeCap = StrokeCap.round
        ..strokeWidth = _debugDotRadius * 2,
    );
  }

  Paint _getShaderPaint({
    required int patchIndex,
    required OVertex textureTopLeft,
    required OVertex textureBottomRight,
    required List<int> cornerIndices,
    required Float32List shaderColors,
    required (Float32List dx, Float32List dy)? colorSlopes,
    required Rect rect,
  }) {
    return Paint()
      ..shader = (shaderProvider.getShaderFor(patchIndex)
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
              // Grain uniforms, in omesh.frag order: scatter, seed.
              ..setFloat(grain?.scatter ?? 0)
              ..setFloat(((grain?.seed ?? 0) % 997).toDouble())
              ..setBool(meshRect.smoothColors);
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
