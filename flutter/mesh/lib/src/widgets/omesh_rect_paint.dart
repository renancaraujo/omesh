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
/// Every patch is painted with [tessellation], unless
/// [adaptiveTessellation] is on. Then [tessellation] is where every patch
/// starts, and the patches whose triangles would show get more.
///
/// As on [OMeshGradient], the mesh is dithered by default. Pass
/// `dither: false` to turn it off:
///
/// ```dart
/// final provider = await OMeshShaderProvider.load();
/// final meshPaint = OMeshRectPaint(
///   shaderProvider: provider,
///   meshRect: mesh,
///   tessellation: 12,
///   debugMode: null,
///   dither: false,
/// );
///
/// // In a paint method:
/// meshPaint.paint(canvas, Offset.zero & size);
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
    bool adaptiveTessellation = false,
    double devicePixelRatio = 1.0,
  })  : assert(
          tessellation >= minTessellation,
          'tessellation must be at least $minTessellation',
        ),
        assert(devicePixelRatio > 0, 'devicePixelRatio must be above zero'),
        _debugMode = debugMode,
        _tessellation = tessellation,
        _adaptiveTessellation = adaptiveTessellation,
        _devicePixelRatio = devicePixelRatio,
        _meshRect = meshRect,
        _dither = dither {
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

  static const _noBackground = Color(0x00000000);

  /// How far, in physical pixels, the triangles may be from the true shape
  /// of the mesh with [adaptiveTessellation].
  static const _adaptiveTolerance = 0.5;

  // A patch above the level of [tessellation] takes its colors from the
  // whole texture, from its top left to its bottom right.
  static final _wholeTextureTopLeft = OVertex.zero();
  static final _wholeTextureBottomRight = OVertex.all(1);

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

  /// Whether the patches whose triangles would show are painted with more
  /// than [tessellation].
  ///
  /// When false, which is the default, every patch is painted with
  /// [tessellation].
  ///
  /// When true, [tessellation] is the level every patch starts at. Colors
  /// come out the same at any level, so the triangles of a patch can only
  /// be seen where one of its sides is a silhouette: on the outline of the
  /// mesh, and around a patch that folds over itself. Where such a side is
  /// curved, the column or row of patches it runs along is painted with 16,
  /// 24, 32 or 48 instead, the first of them that keeps the triangles within
  /// half a physical pixel of the true shape. A patch that folds over itself
  /// has its column and its row raised until its inside is that close too.
  ///
  /// The levels are chosen again on every [paint], from the mesh, the size
  /// of the painted rect and [devicePixelRatio]. A mesh with straight
  /// borders and no folds stays at [tessellation] everywhere, and is painted
  /// just as it is with this off.
  ///
  /// The dots of [DebugMode.enableDots] stay where [tessellation] puts them,
  /// whatever the level of the patch they are on.
  bool get adaptiveTessellation => _adaptiveTessellation;
  set adaptiveTessellation(bool value) {
    if (value == _adaptiveTessellation) return;
    _adaptiveTessellation = value;
    _needsRepaint = true;
  }

  bool _adaptiveTessellation;

  /// The number of physical pixels for each logical pixel of the [Canvas]
  /// given to [paint].
  ///
  /// Only used with [adaptiveTessellation], which works in physical pixels
  /// to tell which triangles would show. The paint cannot tell if the canvas
  /// is scaled any further, by a transform for example. To take that into
  /// account, multiply the scale into this value.
  ///
  /// Defaults to 1.
  double get devicePixelRatio => _devicePixelRatio;
  set devicePixelRatio(double value) {
    assert(value > 0, 'devicePixelRatio must be above zero');
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    _needsRepaint = true;
  }

  double _devicePixelRatio;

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

  final _levels = AdaptiveTessellation();

  /// Every patch at the level of [tessellation], one after the other in
  /// reading order. The levels are chosen from it.
  Float32List _baseGrid = Float32List(0);

  /// What it takes to paint a patch above the level of [tessellation], for
  /// each pair of levels of its column and its row.
  final _raisedTessellations = <int, TessellatedMesh>{};
  final _raisedTextureGrids = <int, Float32List>{};
  int? _raisedBase;
  Size? _raisedSize;

  bool _debugPaintedAdaptive = false;

  /// The level of the top and bottom sides of the patches of each column of
  /// patches in the last [paint], or null if [adaptiveTessellation] was off.
  @visibleForTesting
  List<int>? get debugColumnLevels =>
      _debugPaintedAdaptive ? _levels.columnLevels : null;

  /// The level of the left and right sides of the patches of each row of
  /// patches in the last [paint], or null if [adaptiveTessellation] was off.
  @visibleForTesting
  List<int>? get debugRowLevels =>
      _debugPaintedAdaptive ? _levels.rowLevels : null;

  /// Chooses the level of every column and row of patches of [verticesMesh].
  AdaptiveTessellation _chooseLevels(
    RenderedOMeshRect verticesMesh,
    TessellatedMesh tessellated,
    List<List<int>> patches,
  ) {
    final floatsPerPatch = tessellated.floatsPerPatch;
    if (_baseGrid.length != patches.length * floatsPerPatch) {
      _baseGrid = Float32List(patches.length * floatsPerPatch);
    }
    for (final (patchIndex, cornerIndices) in patches.indexed) {
      tessellated.writePatchGrid(
        cornerIndices: cornerIndices,
        mesh: verticesMesh,
        output: _baseGrid,
        offset: patchIndex * floatsPerPatch,
      );
    }

    // The grids of the raised patches are for one base level and one size.
    if (_raisedBase != tessellated.tessellation) {
      _raisedBase = tessellated.tessellation;
      _raisedTessellations.clear();
      _raisedTextureGrids.clear();
    }
    if (_raisedSize != _paintSize) {
      _raisedSize = _paintSize;
      _raisedTextureGrids.clear();
    }

    return _levels
      ..choose(
        mesh: verticesMesh,
        baseTessellation: tessellated,
        baseGrid: _baseGrid,
        // The mesh is in logical pixels.
        tolerance: _adaptiveTolerance / _devicePixelRatio,
      );
  }

  /// A key for a pair of levels, which are far below 256 each.
  static int _levelsKey(int columnLevel, int rowLevel) =>
      columnLevel << 8 | rowLevel;

  TessellatedMesh _raisedTessellation(int columnLevel, int rowLevel) {
    return _raisedTessellations[_levelsKey(columnLevel, rowLevel)] ??=
        TessellatedMesh(
      tessellation: columnLevel,
      verticalTessellation: rowLevel,
    );
  }

  /// The texture positions of a patch above the level of [tessellation].
  ///
  /// Without distortion a mesh is an even grid, so every patch takes the
  /// same share of the colors between its corners. One grid over the whole
  /// texture does for all the patches of a pair of levels.
  Float32List _raisedTextureGrid(int columnLevel, int rowLevel) {
    final key = _levelsKey(columnLevel, rowLevel);
    final cached = _raisedTextureGrids[key];
    if (cached != null) return cached;

    final grid = Float32List((columnLevel + 1) * (rowLevel + 1) * 2);
    var i = 0;
    for (var row = 0; row <= rowLevel; row++) {
      for (var column = 0; column <= columnLevel; column++) {
        grid[i++] = column / columnLevel * _paintSize.width;
        grid[i++] = row / rowLevel * _paintSize.height;
      }
    }
    return _raisedTextureGrids[key] = grid;
  }

  /// Paints the mesh into the given [canvas] and [rect].
  void paint(Canvas canvas, Rect rect) {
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
    late final textureGrid = _textureGridCache.value;
    final floatsPerPatch = tessellated.floatsPerPatch;
    final baseLevel = tessellated.tessellation;
    final columns = meshRect.width - 1;
    final levels = _adaptiveTessellation
        ? _chooseLevels(verticesMesh, tessellated, patches)
        : null;
    _debugPaintedAdaptive = levels != null;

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

    // Draw each patch one at a time, in reading order. Where the mesh is
    // folded over itself, a patch covers the ones that come before it.
    for (final tuple in patches.indexed) {
      final (patchIndex, cornerIndices) = tuple;
      final [index00, _, _, index11] = cornerIndices;

      // The level of the top and bottom sides of this patch, which it shares
      // with its column of patches, and the one of its left and right sides,
      // which it shares with its row.
      final columnLevel =
          levels?.columnLevels[patchIndex % columns] ?? baseLevel;
      final rowLevel = levels?.rowLevels[patchIndex ~/ columns] ?? baseLevel;
      final raised = columnLevel != baseLevel || rowLevel != baseLevel;

      // The patches of a pair of levels share one grid over the whole
      // texture.
      final textureTopLeft =
          raised ? _wholeTextureTopLeft : textureVertices[index00];
      final textureBottomRight =
          raised ? _wholeTextureBottomRight : textureVertices[index11];

      final gradientPaint = _getShaderPaint(
        patchIndex: patchIndex,
        textureTopLeft: textureTopLeft,
        textureBottomRight: textureBottomRight,
        cornerIndices: cornerIndices,
        shaderColors: shaderColors,
        colorSlopes: colorSlopes,
        // A patch replaces what is in the layer under it, so it takes care
        // of blending itself onto the background that is in there.
        layerBackground: backgroundInLayer ? backgroundColor : null,
        rect: rect,
      );

      final Vertices vertices;
      if (raised) {
        vertices =
            _raisedTessellation(columnLevel, rowLevel).getVerticesForPatch(
          cornerIndices: cornerIndices,
          verticesMesh: verticesMesh,
          textureCoordinates: _raisedTextureGrid(columnLevel, rowLevel),
        );
      } else {
        final gridOffset = patchIndex * floatsPerPatch;
        final textureCoordinates = Float32List.sublistView(
          textureGrid,
          gridOffset,
          gridOffset + floatsPerPatch,
        );
        vertices = levels == null
            ? tessellated.getVerticesForPatch(
                cornerIndices: cornerIndices,
                verticesMesh: verticesMesh,
                textureCoordinates: textureCoordinates,
              )
            // Choosing the levels left the grid of this patch written.
            : tessellated.getVerticesForGrid(
                positions: Float32List.sublistView(
                  _baseGrid,
                  gridOffset,
                  gridOffset + floatsPerPatch,
                ),
                textureCoordinates: textureCoordinates,
              );
      }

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
    if (debugMode?.enableDots ?? false) {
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
    required Color? layerBackground,
    required Rect rect,
  }) {
    return Paint()
      // A patch replaces what is under it. Blending it over would show the
      // patches it covers through any color that is not opaque. The shader
      // blends it onto [layerBackground], which it replaces too.
      ..blendMode = BlendMode.src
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
              ..setBool(meshRect.smoothColors);
            if (colorSlopes case (final dx, final dy)) {
              s
                ..setShaderVec4s(dx, cornerIndices)
                ..setShaderVec4s(dy, cornerIndices);
            } else {
              s.setZeros(32);
            }
            s.setPremultiplied(layerBackground ?? _noBackground);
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

  /// Sets [color] with premultiplied alpha.
  void setPremultiplied(Color color) {
    setFloat(color.r * color.a);
    setFloat(color.g * color.a);
    setFloat(color.b * color.a);
    setFloat(color.a);
  }

  void setZeros(int count) {
    for (var i = 0; i < count; i++) {
      setFloat(0);
    }
  }
}
