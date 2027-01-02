import 'dart:typed_data';
import 'dart:ui';

import 'package:cached_value/cached_value.dart';

import 'package:flutter/foundation.dart'
    show debugPrint, internal, kDebugMode, kIsWeb, visibleForTesting;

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
/// A [shader] works as on an [OMeshGradient] with one mesh. Pass the device
/// pixel ratio of the target canvas with it. The mesh is drawn without the
/// shader until that has loaded:
///
/// ```dart
/// const grain = OMeshGrain();
/// final provider = await OMeshShaderProvider.load();
/// await grain.load();
/// final meshPaint = OMeshRectPaint(
///   shaderProvider: provider,
///   meshRect: mesh,
///   tessellation: 12,
///   debugMode: null,
///   shader: grain,
///   devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
/// );
///
/// // In a paint method:
/// meshPaint.paint(canvas, Offset.zero & size);
///
/// // When no longer needed:
/// provider.dispose();
/// ```
class OMeshRectPaint({
  /// The shader provider instance associated with this paint.
  required final OMeshShaderProvider shaderProvider,
  required var OMeshRect _meshRect,
  required var int _tessellation,
  required var DebugMode? _debugMode,
  var bool _dither = true,
  var OMeshShader? _shader,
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

  /// The shader over the mesh. Null draws the mesh without any.
  OMeshShader? get shader => _shader;
  set shader(OMeshShader? value) {
    if (value == _shader) return;
    _shader = value;
    _needsRepaint = true;
  }

  /// The number of physical pixels per logical pixel of the target canvas.
  ///
  /// Used to draw the [shader] sharp. A canvas does not carry this value, so
  /// widgets pass `MediaQuery.devicePixelRatioOf(context)`. Defaults to 1. A
  /// value that is not finite or not above 0 draws the mesh without the shader.
  double get devicePixelRatio => _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    _needsRepaint = true;
  }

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
    final shaderPainter = shaderProvider.shaderPainter;
    // In every blend mode, a mesh with an opacity of 0 changes nothing.
    if (meshRect.opacity <= 0) {
      _needsRepaint = false;
      shaderPainter.release();
      return;
    }
    final shader = this.shader;
    final debugMode = this.debugMode ?? DebugMode.none;
    if (shader == null || !shader.isActive) {
      shaderPainter.release();
      _paintMesh(canvas, rect);
      if (debugMode != DebugMode.dots) paintDebug(canvas, rect, debugMode);
      return;
    }
    shaderPainter.paint(
      canvas,
      rect,
      shader: shader,
      devicePixelRatio: devicePixelRatio,
      blendMode: meshRect.blendMode.mode,
      paintPicture: (canvas, rect) => _paintMesh(canvas, rect, alone: true),
    );
    paintDebug(canvas, rect, debugMode);
  }

  /// Paints the mesh into [canvas] at [rect], with the debug dots when they
  /// are enabled.
  ///
  /// With [alone], it does not blend with what is underneath it, and has no
  /// debug dots.
  void _paintMesh(Canvas canvas, Rect rect, {bool alone = false}) {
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
    // time without dither and the bands come back. A blend mode or an opacity
    // applies to the layer, so it holds the background as well.
    final blendMode = alone ? OMeshBlendMode.normal : meshRect.blendMode;
    final opacity = meshRect.opacity;
    final backgroundInLayer =
        dither || blendMode != OMeshBlendMode.normal || opacity < 1;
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

    if (backgroundColor != null && backgroundInLayer) {
      canvas.drawRect(rect, Paint()..color = backgroundColor);
    }

    // Draw each patch one at a time, back to front.
    final count = patches.length;
    for (var shaderIndex = 0; shaderIndex < count; shaderIndex++) {
      final index = count - 1 - shaderIndex;
      final cornerIndices = patches[index];
      final gridOffset = index * floatsPerPatch;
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
          _getShaderPaint(
            shaderIndex: shaderIndex,
            textureTopLeft: textureVertices[cornerIndices[0]],
            textureBottomRight: textureVertices[cornerIndices[3]],
            cornerIndices: cornerIndices,
            shaderColors: shaderColors,
            colorSlopes: colorSlopes,
            rect: rect,
          ),
        );
      } finally {
        vertices.dispose();
      }
    }
    if (!alone && debugMode == DebugMode.dots) {
      _paintDots(canvas, rect, verticesMesh);
    }
    canvas.restore();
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
    required OVertex textureTopLeft,
    required OVertex textureBottomRight,
    required List<int> cornerIndices,
    required Float32List shaderColors,
    required (Float32List dx, Float32List dy)? colorSlopes,
    required Rect rect,
  }) {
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
