import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart'
    show internal, isSkwasm, kIsWeb, listEquals;
import 'package:flutter/widgets.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/grain_blender/grain_blender.dart';
import 'package:mesh/src/internal_stuff/scatter_layer/scatter_layer.dart';

/// A [Widget] that renders a multi-color gradient over a
/// tessellated Two-Dimensional mesh of vertices.
///
/// Each vertex of a mesh has a color that is interpolated
/// trough a [OMeshRect.colorSpace] color space.
///
/// This widget is useful for creating complex gradients with multiple colors.
///
/// Each mesh is tessellated into a grid of [OMeshRect.width]
/// * [OMeshRect.height] vertices, where each vertex is interpolated \
/// from the surrounding vertices.
///
/// Example of usage:
///
/// ```dart
/// OMeshGradient(
///   meshes: [
///     OMeshRect(
///       width: 2,
///       height: 2,
///       vertices: [
///         (0.0, 0.0).v,
///         (1.0, 0.0).v,
///         (0.0, 1.0).v,
///         (1.0, 1.0).v,
///       ],
///       colors: [
///         Colors.red,
///         Colors.green,
///         Colors.blue,
///         Colors.yellow,
///       ],
///       colorSpace: OMeshColorSpace.lab,
///       smoothColors: true,
///     ),
///   ],
/// )
/// ```
///
/// Several [meshes] are painted on top of each other, the first one at the
/// bottom. Use [OMeshRect.blendMode] and [OMeshRect.opacity] to set how each
/// one goes onto what is underneath it:
///
/// ```dart
/// OMeshGradient(
///   meshes: [
///     night,
///     ember.copyWith(blendMode: OMeshBlendMode.screen),
///     haze.copyWith(blendMode: OMeshBlendMode.hardLight, opacity: 0.6),
///   ],
/// )
/// ```
///
/// {@template tessellation-explanation}
/// Use [tessellation] to control the number of vertices that will be
/// interpolated between each vertex of the mesh. The higher the value,
/// the smoother the gradient will be, with some performance cost.
/// Lower values will result in a more blocky gradient, but with better
/// performance. The default value is 12.
///
/// It must be at least 1. Values above 30 are painted with 30.
/// {@endtemplate}
///
/// Use [debugMode] to enable visual cues to assist the visualization of a
/// mesh gradient.
///
/// The meshes are dithered by default, which removes the bands of slow, dark
/// gradients. Set [dither] to false to turn it off:
///
/// ```dart
/// OMeshGradient(meshes: [mesh], dither: false)
/// ```
///
/// {@template omesh-grain}
/// Use [grain] to add film grain and/or scatter. See [OMeshGrain] for more
/// details. Both effects are applied on top of the finished picture of all the
/// meshes.
/// Null draws the meshes without either.
///
/// The grain of one mesh is drawn by [OMeshRectPaint], which describes how it
/// looks on see-through colors.
/// {@endtemplate}
///
/// ```dart
/// OMeshGradient(
///   meshes: [mesh],
///   // Grain of 5% and a scatter of up to 12 logical pixels.
///   grain: const OMeshGrain(amount: 0.05, scatter: 12),
/// )
/// ```
///
/// As for sizing, the widget has a default expanding behavior, meaning that if
/// no size is provided via the [size] parameter, the widget will expand to the
/// maximum size of the parent constraints. To change to a growing behavior,
/// either wrap the widget in a [SizedBox.expand] or provide a size via the
/// [size] parameter to a specific size or [double.infinity] to expand.
///
/// See also:
/// * [OMeshRect], a class that describes a mesh of vertices with colors.
/// * [OMeshRectTween], a class that interpolates between two [OMeshRect].
/// * [AnimatedOMeshGradient], an implicitly animated widget that animates
/// whenever the [meshes] change.
class const OMeshGradient({
  /// The meshes that will be rendered, the first one at the bottom.
  required final List<OMeshRect> meshes,
  super.key,

  /// Whether to enable visual cues to assist the visualization of a
  /// mesh gradient.
  final DebugMode? debugMode,

  /// The number of vertices that will be interpolated between each
  /// passed vertex.
  ///
  /// {@macro tessellation-explanation}
  final int? tessellation,

  /// The preferred size of the widget. If null, it will sized according to
  /// the maximum size of the parent's [BoxConstraints].
  final Size? size,

  /// Whether to add a [RepaintBoundary] around the mesh widget
  /// to avoid repainting the whole widget tree when the mesh changes.
  ///
  /// Read more about [RepaintBoundary](https://api.flutter.dev/flutter/widgets/RepaintBoundary-class.html)
  ///
  /// Default is true
  final bool? addRepaintBoundary,

  /// Whether to enable dithering for the mesh gradient.
  ///
  /// {@template omesh-dither}
  /// Defaults to true. Set it to false to disable dithering.
  ///
  /// The dither is added in the mesh shader before colors are rounded to
  /// 8 bits, so it is invisible at normal contrast but breaks up the
  /// stair-steps of slow, dark gradients. While it is on, the background
  /// color is drawn inside the mesh layer.
  /// {@endtemplate}
  final bool dither = true,

  /// The grain over the meshes, and their scatter.
  ///
  /// {@macro omesh-grain}
  final OMeshGrain? grain,
}) extends StatelessWidget {
  /// Creates a new [OMeshGradient] with the given [meshes].
  this
    : assert(
        tessellation == null || tessellation >= 1,
        'tessellation must be at least 1',
      );

  @override
  Widget build(BuildContext context) {
    return _ShaderPreloader(
      grainProgram: _GrainProgram.of(meshes.length, grain),
      (context, program) {
        Widget child = _OMeshGradient(
          program: program,
          meshes: meshes,
          debugMode: debugMode,
          tessellation: tessellation ?? 12,
          size: size,
          dither: dither,
          grain: grain,
        );

        if (addRepaintBoundary ?? true) {
          child = RepaintBoundary(child: child);
        }

        return child;
      },
    );
  }
}

/// An implicitly animated widget that animates the [meshes] of an
/// [OMeshGradient].
///
/// A change in the [meshes] will be animated over the [duration] with the given
/// [curve]. Meshes are paired by position. An added mesh fades in and a removed
/// mesh fades out.
///
/// Usage example:
///
/// ```dart
///
/// // state value
/// double center = 0.5;
///
/// // in the build method
///
/// return GestureDetector(
///   onTap: () {
///     setState(() {
///       center = center == 0.5 ? 0.7 : 0.5;
///     });
///   },
///   child: AnimatedOMeshGradient(
///     meshes: [
///       OMeshRect(
///         width: 3,
///         height: 3,
///         vertices: [
///           (0.0, 0.0).v,
///           (0.5, 0.0).v,
///           (1.0, 0.0).v, // top row
///
///           (0.0, 0.5).v,
///           (center, center).v,
///           (1.0, 0.5).v, // middle row
///
///           (0.0, 1.0).v,
///           (0.5, 1.0).v,
///           (1.0, 1.0).v, // bottom row
///         ],
///         colors: [
///           Colors.red,
///           Colors.green,
///           Colors.blue,
///           Colors.yellow,
///           Colors.purple,
///           Colors.orange,
///           Colors.pink,
///           Colors.teal,
///           Colors.cyan,
///         ],
///         colorSpace: OMeshColorSpace.lab,
///       ),
///     ],
///     duration: const Duration(seconds: 1),
///     curve: Curves.easeInOut,
///   ),
/// );
/// ```
///
/// In the above example, the mesh will animate between two states when the
/// widget is tapped.
///
/// See also:
/// * [OMeshGradient], The non implicitly animated version of this widget.
/// * [OMeshRect], a class that describes a mesh of vertices with colors.
/// * [OMeshRectTween], a class that interpolates between two [OMeshRect].
/// * [AnimatedContainer], a widget that animates changes in its properties.
class const AnimatedOMeshGradient({
  /// The meshes that will be rendered, the first one at the bottom.
  required final List<OMeshRect> meshes,

  /// The duration of the animation.
  required final Duration duration,

  /// The curve to apply when animating the [meshes].
  final Curve? curve,

  /// The number of vertices that will be interpolated between each
  /// passed vertex.
  ///
  /// {@macro tessellation-explanation}
  final int? tessellation,

  /// Whether to enable visual cues to assist
  /// the visualization of a mesh gradient.
  final DebugMode? debugMode,

  /// The preferred size of the widget. If null, it will sized according to
  /// the minimum size of the parent constraints.
  final Size? size,

  /// Whether to add a plus or minus one color step dither that removes
  /// banding.
  ///
  /// {@macro omesh-dither}
  final bool dither = true,

  /// The grain over the meshes, and their scatter. A change is animated like
  /// a change of [meshes], with [OMeshGrain.lerp].
  ///
  /// {@macro omesh-grain}
  final OMeshGrain? grain,
  super.key,
}) extends StatelessWidget {
  /// Creates a new [AnimatedOMeshGradient] with the given [meshes].
  this
    : assert(
        tessellation == null || tessellation >= 1,
        'tessellation must be at least 1',
      );

  @override
  Widget build(BuildContext context) {
    final curve = this.curve ?? Curves.linear;
    final grain = this.grain ?? OMeshGrain.none;
    // A copy, so that a list the caller changes in place still animates.
    final meshes = _MeshList(List.of(this.meshes));
    return RepaintBoundary(
      child: TweenAnimationBuilder<OMeshGrain>(
        tween: _OMeshGrainTween(begin: grain, end: grain),
        duration: duration,
        curve: curve,
        builder: (context, grain, _) {
          return TweenAnimationBuilder<_MeshList>(
            tween: _MeshListTween(begin: meshes, end: meshes),
            duration: duration,
            curve: curve,
            builder: (context, meshes, _) {
              return OMeshGradient(
                size: size,
                meshes: meshes.list,
                debugMode: debugMode,
                tessellation: tessellation,
                addRepaintBoundary: false,
                dither: dither,
                grain: grain,
              );
            },
          );
        },
      ),
    );
  }
}

/// A list of meshes that is equal to another with equal meshes, so that a
/// rebuild with the same meshes does not restart the animation.
@immutable
class const _MeshList(final List<OMeshRect> list) {
  @override
  bool operator ==(Object other) =>
      other is _MeshList && listEquals(other.list, list);

  @override
  int get hashCode => Object.hashAll(list);
}

/// Interpolates between two lists of meshes with [OMeshRect.lerpList].
class _MeshListTween({
  required _MeshList super.begin,
  required _MeshList super.end,
}) extends Tween<_MeshList> {
  @override
  _MeshList lerp(double t) =>
      _MeshList(OMeshRect.lerpList(begin!.list, end!.list, t));
}

/// Interpolates between two [OMeshGrain] with [OMeshGrain.lerp].
class _OMeshGrainTween({
  required OMeshGrain super.begin,
  required OMeshGrain super.end,
}) extends Tween<OMeshGrain> {
  @override
  OMeshGrain lerp(double t) => OMeshGrain.lerp(begin, end, t)!;
}

/// A class responsible for loading and caching the fragment shader
/// responsible for interpolation the colors of the mesh.
///
/// This class is used internally by the [OMeshGradient]
/// and [AnimatedOMeshGradient] and should be used directly only
/// if you want to render a mesn on canvas  directly (eg. by using
/// [OMeshRectPaint]).
///
/// Should be loaded via [OMeshShaderProvider.load] and disposed
/// when no longer needed.
///
/// Avoid sharing instances of this class between different
/// mesh gradient areas.
class OMeshShaderProvider._(final FragmentProgram _program) {
  /// Loads the shader provider. It will resolve after
  /// the [FragmentProgram] is loaded.
  ///
  /// The shader that draws the noise of [OMeshGrain.amount] grain is loaded
  /// separately, the first time grain is drawn. See [loadGrainShader].
  static Future<OMeshShaderProvider> load() async {
    return OMeshShaderProvider._(await _loadProgram());
  }

  static FragmentProgram? _programCache;

  /// The shader that draws the noise of the grain of one mesh.
  static final _noise = _GrainProgram([
    'packages/mesh/shaders/omesh_grain_noise.frag',
    'shaders/omesh_grain_noise.frag',
  ]);

  /// The shader that lays scatter and grain over finished meshes.
  static final _stackGrain = _GrainProgram([
    'packages/mesh/shaders/omesh_stack_grain.frag',
    'shaders/omesh_stack_grain.frag',
  ]);

  /// Whether loading the grain shader has started.
  @visibleForTesting
  static bool get debugGrainShaderLoadStarted => _noise.loadStarted;

  /// The asset keys the grain shader is looked for under, in order.
  @visibleForTesting
  static List<String> get debugGrainShaderAssetKeys => _noise.assetKeys;
  @visibleForTesting
  static set debugGrainShaderAssetKeys(List<String> value) =>
      _noise.assetKeys = value;

  /// The asset keys the shader that lays grain over several meshes is
  /// looked for under, in order.
  @visibleForTesting
  static List<String> get debugStackGrainShaderAssetKeys =>
      _stackGrain.assetKeys;
  @visibleForTesting
  static set debugStackGrainShaderAssetKeys(List<String> value) =>
      _stackGrain.assetKeys = value;

  /// Loads the shader that lays grain over several meshes.
  @visibleForTesting
  static Future<void> debugLoadStackGrainShader() => _stackGrain.load();

  /// Loads the shaders that draw [OMeshGrain.amount] grain and
  /// [OMeshGrain.scatter].
  ///
  /// Grain and scatter are drawn once these shaders have loaded; until then
  /// the mesh is drawn without them. [OMeshGradient] and
  /// [AnimatedOMeshGradient] load what they need on their own. Code that
  /// paints with [OMeshRectPaint] can await this before its first paint.
  Future<void> loadGrainShader() => Future.wait([
    _noise.load(),
    if (_GrainProgram.drawsImagesOnGpu) _stackGrain.load(),
  ]);

  static const _assetKeys = [
    'packages/mesh/shaders/omesh.frag',
    'shaders/omesh.frag',
  ];

  static Future<FragmentProgram> _loadProgram() async {
    final p = _programCache;
    if (p != null) {
      return p;
    }

    try {
      return _programCache = await _fetchProgram(_assetKeys);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      rethrow;
    }
  }

  /// Loads the shader from the first of [assetKeys] that has it.
  static Future<FragmentProgram> _fetchProgram(List<String> assetKeys) async {
    Object? firstError;
    StackTrace? firstStackTrace;
    for (final assetKey in assetKeys) {
      try {
        return await FragmentProgram.fromAsset(assetKey);
      } catch (error, stackTrace) {
        firstError ??= error;
        firstStackTrace ??= stackTrace;
      }
    }
    Error.throwWithStackTrace(firstError!, firstStackTrace!);
  }

  final Map<int, FragmentShader> _shaders = {};

  FragmentShader? _grainShader;

  /// Whether this provider holds a grain shader.
  @visibleForTesting
  bool get debugHasGrainShader => _grainShader != null;

  /// Returns the shader that draws the noise of [OMeshGrain.amount] grain.
  ///
  /// Null until the shader has loaded, or if it could not be loaded. The
  /// first call starts loading it.
  FragmentShader? getGrainShader() {
    final shader = _grainShader;
    if (shader != null) {
      return shader;
    }
    final program = _noise.program;
    if (program == null) {
      unawaited(_noise.load());
      return null;
    }
    return _grainShader = program.fragmentShader();
  }

  FragmentShader? _scatterShader;

  /// Returns the shader that draws [OMeshGrain.scatter] from an image of the
  /// mesh.
  ///
  /// Null until the shader has loaded, if it could not be loaded, and where
  /// images are not drawn on the GPU. The first call starts loading it.
  @internal
  FragmentShader? getScatterShader() {
    if (_scatterShader case final shader?) return shader;
    if (!_GrainProgram.drawsImagesOnGpu) return null;
    final program = _stackGrain.program;
    if (program == null) {
      unawaited(_stackGrain.load());
      return null;
    }
    return _scatterShader = program.fragmentShader();
  }

  /// Disposes the scatter shader, which holds the image of its last paint.
  @internal
  void releaseScatterShader() {
    _scatterShader?.dispose();
    _scatterShader = null;
  }

  /// Returns the shader for the given patch index.
  FragmentShader getShaderFor(int index) {
    return _shaders[index] = _shaders[index] ?? _program.fragmentShader();
  }

  /// Disposes the shader provider and all the shaders.
  void dispose() {
    for (final shader in _shaders.values) {
      shader.dispose();
    }
    _grainShader?.dispose();
    _grainShader = null;
    releaseScatterShader();
  }
}

/// A shader that draws grain or scatter, loaded the first time it is needed.
class _GrainProgram(
  /// The asset keys the shader is looked for under, in order.
  var List<String> assetKeys,
) {
  /// Whether an image drawn with a shader stays on the GPU.
  ///
  /// The CanvasKit renderer copies such an image through main memory on
  /// every paint. There the grain is noise blended over the meshes, see
  /// [canBlendGrain], and the scatter a filter on their layer, see
  /// [canScatterLayer].
  static bool get drawsImagesOnGpu => !kIsWeb || isSkwasm;

  /// The shader that draws [grain] on a gradient with [meshCount] meshes, or
  /// null when it needs none.
  ///
  /// Scatter, and the grain of several meshes, are drawn from an image of
  /// all the meshes. Where images are not drawn on the GPU, or that shader
  /// could not be loaded, the grain is noise and needs its shader.
  static _GrainProgram? of(int meshCount, OMeshGrain? grain) {
    if (grain == null || !grain.isActive) return null;
    final stackGrain = OMeshShaderProvider._stackGrain;
    final failed = stackGrain.settled && stackGrain.program == null;
    if (drawsImagesOnGpu && !failed && (meshCount > 1 || grain.scatter > 0)) {
      return stackGrain;
    }
    return grain.amount > 0 ? OMeshShaderProvider._noise : null;
  }

  /// The shader, or null until it has loaded or if it could not be loaded.
  FragmentProgram? program;

  Future<void>? _load;

  /// Whether loading has started.
  bool get loadStarted => _load != null;

  /// Whether loading has ended, with the shader or without it.
  bool settled = false;

  /// Loads the shader once. A failure is reported once; the mesh itself
  /// still draws.
  Future<void> load() async {
    // A widget test cannot await what ended in the zone of an earlier one.
    if (settled) return;
    await (_load ??= _fetch());
  }

  Future<void> _fetch() async {
    try {
      program = await OMeshShaderProvider._fetchProgram(assetKeys);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'mesh',
          context: ErrorDescription('while loading a grain shader'),
        ),
      );
    }
    settled = true;
  }
}

class const _ShaderPreloader(
  final Widget Function(BuildContext, FragmentProgram) builder, {

  /// The grain shader to load along with the mesh shader, if any.
  required final _GrainProgram? grainProgram,
}) extends StatefulWidget {
  @override
  State<_ShaderPreloader> createState() => _ShaderPreloaderState();
}

class _ShaderPreloaderState() extends State<_ShaderPreloader> {
  FragmentProgram? program = OMeshShaderProvider._programCache;

  @override
  void initState() {
    super.initState();

    if (widget.grainProgram case final grainProgram?) {
      unawaited(grainProgram.load());
    }

    if (program != null) {
      return;
    }

    unawaited(
      OMeshShaderProvider._loadProgram().then((loaded) {
        if (mounted) {
          setState(() {
            program = loaded;
          });
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final program = this.program;
    if (program == null) {
      return const SizedBox.shrink();
    }
    return widget.builder(context, program);
  }
}

class const _OMeshGradient({
  required final List<OMeshRect> meshes,
  required final int tessellation,
  required final DebugMode? debugMode,
  required final FragmentProgram program,
  required final bool dither,
  final Size? size,
  final OMeshGrain? grain,
}) extends StatefulWidget {
  @override
  State<_OMeshGradient> createState() => _OMeshGradientState();
}

class _OMeshGradientState() extends State<_OMeshGradient> {
  /// The paint of each mesh, bottom first. Each has its own shaders, since
  /// a shader holds the values of one patch.
  final List<OMeshRectPaint> paints = [];

  /// The grain shaders this state repaints for once they have loaded.
  final Set<_GrainProgram> _awaitedGrainPrograms = {};

  /// Lays scatter and grain over all the meshes together. Created on first
  /// use.
  FragmentShader? _stackGrainShader;

  @override
  void initState() {
    super.initState();
    _loadGrainShaderIfNeeded();
  }

  @override
  void didUpdateWidget(_OMeshGradient oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.grain != oldWidget.grain ||
        widget.meshes.length != oldWidget.meshes.length) {
      _markNeedsRepaint();
    }
    _loadGrainShaderIfNeeded();
  }

  @override
  void dispose() {
    for (final paint in paints) {
      paint.shaderProvider.dispose();
    }
    _stackGrainShader?.dispose();
    super.dispose();
  }

  /// Adds or removes paints at the top until there is one for each mesh.
  void _matchPaintsToMeshes() {
    while (paints.length > widget.meshes.length) {
      paints.removeLast().shaderProvider.dispose();
    }
    for (final mesh in widget.meshes.skip(paints.length)) {
      paints.add(
        OMeshRectPaint(
          shaderProvider: OMeshShaderProvider._(widget.program),
          meshRect: mesh,
          debugMode: widget.debugMode,
          tessellation: widget.tessellation,
          dither: widget.dither,
          grain: widget.grain,
        ),
      );
    }
  }

  /// Loads the shader the grain needs the first time it is asked for, then
  /// repaints with it.
  void _loadGrainShaderIfNeeded() {
    final program = _GrainProgram.of(widget.meshes.length, widget.grain);
    if (program == null ||
        program.settled ||
        !_awaitedGrainPrograms.add(program)) {
      return;
    }
    unawaited(
      program.load().then((_) {
        _awaitedGrainPrograms.remove(program);
        if (!mounted) return;
        setState(_markNeedsRepaint);
        _loadGrainShaderIfNeeded();
      }),
    );
  }

  /// The grain each mesh draws itself.
  ///
  /// One mesh draws its scatter and its grain. Several meshes draw nothing
  /// that is laid over all of them. While the shader for that loads, meshes
  /// that can already draw their own grain do, so grain does not go away when
  /// a mesh is added.
  OMeshGrain? get _meshGrain {
    final grain = widget.grain;
    if (widget.meshes.length < 2) return grain;
    final noise = OMeshShaderProvider._noise;
    final program = _GrainProgram.of(widget.meshes.length, grain);
    final drawsOwn =
        (program == noise ||
            (program?.program == null && noise.program != null)) &&
        !canBlendGrain;
    return grain?.copyWith(amount: drawsOwn ? null : 0, scatter: 0);
  }

  /// What lays scatter and grain over all the meshes together, or null when
  /// nothing does.
  _StackGrain? _getStackGrain(double devicePixelRatio) {
    final grain = widget.grain;
    final program = widget.meshes.length > 1
        ? _GrainProgram.of(widget.meshes.length, grain)
        : null;
    if (program == null ||
        (program == OMeshShaderProvider._noise && !canBlendGrain)) {
      // The shader holds the image of its last paint.
      _stackGrainShader?.dispose();
      _stackGrainShader = null;
    } else {
      _stackGrainShader ??= program.program?.fragmentShader();
    }
    if (grain == null || widget.meshes.length < 2) return null;
    if (_stackGrainShader == null && (grain.scatter <= 0 || !canScatterLayer)) {
      return null;
    }
    return (
      shader: _stackGrainShader,
      grain: grain,
      devicePixelRatio: devicePixelRatio,
    );
  }

  void _markNeedsRepaint() {
    for (final paint in paints) {
      paint.markNeedsRepaint();
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    _markNeedsRepaint();
  }

  @override
  Widget build(BuildContext context) {
    _matchPaintsToMeshes();
    final devicePixelRatio =
        MediaQuery.maybeDevicePixelRatioOf(context) ??
        View.maybeOf(context)?.devicePixelRatio ??
        1.0;
    final stackGrain = _getStackGrain(devicePixelRatio);
    final meshGrain = _meshGrain;
    // Each mesh draws its own dots, unless scatter over all the meshes would
    // take them apart. The other visual cues are drawn over the meshes.
    final debugMode = widget.debugMode ?? DebugMode.none;
    final meshesDrawDots =
        debugMode == DebugMode.dots && (stackGrain?.grain.scatter ?? 0) <= 0;
    // Under grain or scatter, several meshes are blended with each other
    // first, and what they make goes onto the page with the blend mode of the
    // first one. That mesh has nothing under it then, so it is drawn without
    // the mode.
    final groupBlendMode =
        widget.meshes.length > 1 && (widget.grain?.isActive ?? false)
        ? widget.meshes.first.blendMode
        : null;
    for (final (index, paint) in paints.indexed) {
      var mesh = widget.meshes[index];
      if (index == 0 &&
          groupBlendMode != null &&
          groupBlendMode != OMeshBlendMode.normal) {
        mesh = mesh.setBlendMode(OMeshBlendMode.normal);
      }
      paint
        ..meshRect = mesh
        ..tessellation = widget.tessellation
        ..debugMode = meshesDrawDots ? DebugMode.dots : DebugMode.none
        ..dither = widget.dither
        ..grain = meshGrain
        ..devicePixelRatio = devicePixelRatio;
    }
    final blendsWithPage = groupBlendMode == null
        ? widget.meshes.any((mesh) => mesh.blendMode != OMeshBlendMode.normal)
        : groupBlendMode != OMeshBlendMode.normal;
    return Center(
      child: CustomPaint(
        painter: _OMeshRectsPainter(
          paints: List.of(paints),
          groupBlendMode: groupBlendMode,
          stackGrain: stackGrain,
          debugMode: meshesDrawDots ? DebugMode.none : debugMode,
        ),
        isComplex: widget.tessellation > 2,
        // Flutter can keep a complex picture that does not change as a
        // texture, which goes onto the page without the blend modes in it.
        willChange: blendsWithPage || paints.any((paint) => paint.needsRepaint),
        size: widget.size ?? Size.infinite,
      ),
    );
  }
}

/// The scatter and grain laid once over all the meshes, and what they are
/// drawn with.
typedef _StackGrain = ({
  /// Null when only a layer filter is needed, or the grain is still loading.
  FragmentShader? shader,
  OMeshGrain grain,
  double devicePixelRatio,
});

class _OMeshRectsPainter({
  required final List<OMeshRectPaint> paints,

  /// How what the meshes make together goes onto the page. Null when each
  /// mesh is blended onto the page on its own.
  required final OMeshBlendMode? groupBlendMode,

  /// Null when nothing is laid over the meshes together.
  required final _StackGrain? stackGrain,

  /// What is drawn for each mesh over the finished picture.
  required final DebugMode debugMode,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _paintPicture(canvas, rect);
    for (final paint in paints) {
      paint.paintDebug(canvas, rect, debugMode);
    }
  }

  void _paintPicture(Canvas canvas, Rect rect) {
    final stackGrain = this.stackGrain;
    final groupBlendMode = this.groupBlendMode;
    if (paints.every((paint) => paint.meshRect.opacity <= 0)) {
      // There is no picture to lay anything over.
      _paintMeshes(canvas, rect);
      return;
    }
    if (stackGrain == null) {
      final blends =
          groupBlendMode != null &&
          (groupBlendMode != OMeshBlendMode.normal ||
              paints.any(
                (paint) => paint.meshRect.blendMode != OMeshBlendMode.normal,
              ));
      if (blends) {
        canvas.saveLayer(rect, Paint()..blendMode = groupBlendMode.mode);
      }
      _paintMeshes(canvas, rect);
      if (blends) canvas.restore();
      return;
    }
    final blendMode = (groupBlendMode ?? OMeshBlendMode.normal).mode;
    final shader = stackGrain.shader;
    if (shader == null || !_GrainProgram.drawsImagesOnGpu) {
      paintStackGrainInLayers(
        canvas,
        rect,
        noise: shader,
        grain: stackGrain.grain,
        devicePixelRatio: stackGrain.devicePixelRatio,
        blendMode: blendMode,
        paintStack: _paintMeshes,
      );
    } else {
      paintStackGrain(
        canvas,
        rect,
        shader: shader,
        grain: stackGrain.grain,
        devicePixelRatio: stackGrain.devicePixelRatio,
        blendMode: blendMode,
        paintStack: _paintMeshes,
      );
    }
  }

  void _paintMeshes(Canvas canvas, Rect rect) {
    for (final paint in paints) {
      paint.paint(canvas, rect);
    }
  }

  @override
  bool shouldRepaint(_OMeshRectsPainter oldDelegate) {
    return paints.length != oldDelegate.paints.length ||
        groupBlendMode != oldDelegate.groupBlendMode ||
        stackGrain != oldDelegate.stackGrain ||
        debugMode != oldDelegate.debugMode ||
        paints.any((paint) => paint.needsRepaint);
  }
}
