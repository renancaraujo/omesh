import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart' show isSkwasm, kIsWeb, listEquals;
import 'package:flutter/widgets.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/grain_blender/grain_blender.dart';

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
/// one goes onto what is under it:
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
/// Use [grain] to add film grain or scatter. See [OMeshGrain]. The film grain
/// lies once over the finished picture of all the meshes, like a sheet of
/// glass on top of them. Scatter moves the colors of each mesh. Null draws
/// the meshes without either.
///
/// Under film grain, several meshes are blended with each other first. What
/// they make goes onto the page with the [OMeshRect.blendMode] of the first
/// one.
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
class OMeshGradient extends StatelessWidget {
  /// Creates a new [OMeshGradient] with the given [meshes].
  const OMeshGradient({
    required this.meshes,
    super.key,
    this.debugMode,
    this.tessellation,
    this.size,
    this.addRepaintBoundary,
    this.dither = true,
    this.grain,
  }) : assert(
          tessellation == null || tessellation >= 1,
          'tessellation must be at least 1',
        );

  /// The meshes that will be rendered, the first one at the bottom.
  final List<OMeshRect> meshes;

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
  final bool dither;

  /// The grain over the meshes, and their scatter.
  ///
  /// {@macro omesh-grain}
  final OMeshGrain? grain;

  /// The number of vertices that will be interpolated between each
  /// passed vertex.
  ///
  /// {@macro tessellation-explanation}
  final int? tessellation;

  /// Whether to enable visual cues to assist the visualization of a
  /// mesh gradient.
  final DebugMode? debugMode;

  /// The preferred size of the widget. If null, it will sized according to
  /// the maximum size of the parent's [BoxConstraints].
  final Size? size;

  /// Whether to add a [RepaintBoundary] around the mesh widget
  /// to avoid repainting the whole widget tree when the mesh changes.
  ///
  /// Read more about [RepaintBoundary](https://api.flutter.dev/flutter/widgets/RepaintBoundary-class.html)
  ///
  /// Default is true
  final bool? addRepaintBoundary;

  @override
  Widget build(BuildContext context) {
    return _ShaderPreloader(
      grainProgram:
          (grain?.amount ?? 0) > 0 ? _GrainProgram.of(meshes.length) : null,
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
class AnimatedOMeshGradient extends StatelessWidget {
  /// Creates a new [AnimatedOMeshGradient] with the given [meshes].
  const AnimatedOMeshGradient({
    required this.meshes,
    required this.duration,
    this.curve,
    this.tessellation,
    this.debugMode,
    this.size,
    this.dither = true,
    this.grain,
    super.key,
  }) : assert(
          tessellation == null || tessellation >= 1,
          'tessellation must be at least 1',
        );

  /// The grain over the meshes, and their scatter. A change is animated like
  /// a change of [meshes], with [OMeshGrain.lerp].
  ///
  /// {@macro omesh-grain}
  final OMeshGrain? grain;

  /// The meshes that will be rendered, the first one at the bottom.
  final List<OMeshRect> meshes;

  /// Whether to add a plus or minus one color step dither that removes
  /// banding.
  ///
  /// {@macro omesh-dither}
  final bool dither;

  /// The duration of the animation.
  final Duration duration;

  /// The curve to apply when animating the [meshes].
  final Curve? curve;

  /// The number of vertices that will be interpolated between each
  /// passed vertex.
  ///
  /// {@macro tessellation-explanation}
  final int? tessellation;

  /// Whether to enable visual cues to assist
  /// the visualization of a mesh gradient.
  final DebugMode? debugMode;

  /// The preferred size of the widget. If null, it will sized according to
  /// the minimum size of the parent constraints.
  final Size? size;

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
class _MeshList {
  const _MeshList(this.list);

  final List<OMeshRect> list;

  @override
  bool operator ==(Object other) =>
      other is _MeshList && listEquals(other.list, list);

  @override
  int get hashCode => Object.hashAll(list);
}

/// Interpolates between two lists of meshes with [OMeshRect.lerpList].
class _MeshListTween extends Tween<_MeshList> {
  _MeshListTween({
    required _MeshList super.begin,
    required _MeshList super.end,
  });

  @override
  _MeshList lerp(double t) =>
      _MeshList(OMeshRect.lerpList(begin!.list, end!.list, t));
}

/// Interpolates between two [OMeshGrain] with [OMeshGrain.lerp].
class _OMeshGrainTween extends Tween<OMeshGrain> {
  _OMeshGrainTween({
    required OMeshGrain super.begin,
    required OMeshGrain super.end,
  });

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
class OMeshShaderProvider {
  OMeshShaderProvider._(this._program);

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

  /// The shader that lays grain over a finished stack of meshes.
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

  /// Loads the shader that draws [OMeshGrain.amount] grain.
  ///
  /// Grain is drawn once this shader has loaded; until then the mesh is
  /// drawn without it. [OMeshGradient] and [AnimatedOMeshGradient] load it
  /// on their own when given visible grain. Code that paints with
  /// [OMeshRectPaint] can await this before its first paint.
  Future<void> loadGrainShader() => _noise.load();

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

  final FragmentProgram _program;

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
  }
}

/// A shader that draws grain, loaded the first time it is needed.
class _GrainProgram {
  _GrainProgram(this.assetKeys);

  /// The shader that draws the grain of a gradient with [meshCount] meshes.
  ///
  /// The grain of several meshes is drawn from an image of them all. The
  /// CanvasKit renderer copies such an image through main memory on every
  /// paint, so there the grain is noise blended over the meshes, see
  /// [canBlendGrain]. Where neither works, or the shader for several meshes
  /// could not be loaded, each mesh draws its own grain.
  static _GrainProgram of(int meshCount) {
    final drawsImagesOnGpu = !kIsWeb || isSkwasm;
    final stackGrain = OMeshShaderProvider._stackGrain;
    final failed = stackGrain.settled && stackGrain.program == null;
    return meshCount > 1 && drawsImagesOnGpu && !failed
        ? stackGrain
        : OMeshShaderProvider._noise;
  }

  /// The asset keys the shader is looked for under, in order.
  List<String> assetKeys;

  /// The shader, or null until it has loaded or if it could not be loaded.
  FragmentProgram? program;

  Future<void>? _load;

  /// Whether loading has started.
  bool get loadStarted => _load != null;

  /// Whether loading has ended, with the shader or without it.
  bool settled = false;

  /// Loads the shader once. A failure is reported once; the mesh itself
  /// still draws.
  Future<void> load() => _load ??= _fetch();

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

class _ShaderPreloader extends StatefulWidget {
  const _ShaderPreloader(this.builder, {required this.grainProgram});

  final Widget Function(BuildContext, FragmentProgram) builder;

  /// The grain shader to load along with the mesh shader, if any.
  final _GrainProgram? grainProgram;

  @override
  State<_ShaderPreloader> createState() => _ShaderPreloaderState();
}

class _ShaderPreloaderState extends State<_ShaderPreloader> {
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

class _OMeshGradient extends StatefulWidget {
  const _OMeshGradient({
    required this.meshes,
    required this.tessellation,
    required this.debugMode,
    required this.program,
    required this.dither,
    this.size,
    this.grain,
  });

  final FragmentProgram program;
  final bool dither;
  final OMeshGrain? grain;
  final List<OMeshRect> meshes;
  final int tessellation;
  final DebugMode? debugMode;
  final Size? size;

  @override
  State<_OMeshGradient> createState() => _OMeshGradientState();
}

class _OMeshGradientState extends State<_OMeshGradient> {
  /// The paint of each mesh, bottom first. Each has its own shaders, since
  /// a shader holds the values of one patch.
  final List<OMeshRectPaint> paints = [];

  /// The grain shaders this state repaints for once they have loaded.
  final Set<_GrainProgram> _awaitedGrainPrograms = {};

  /// Lays grain over all the meshes together. Created on first use.
  FragmentShader? _stackGrainShader;

  @override
  void initState() {
    super.initState();
    _matchPaintsToMeshes();
    _loadGrainShaderIfNeeded();
  }

  @override
  void didUpdateWidget(_OMeshGradient oldWidget) {
    super.didUpdateWidget(oldWidget);
    _matchPaintsToMeshes();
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

  /// Loads the grain shader the first time visible grain is asked for,
  /// then repaints with it.
  void _loadGrainShaderIfNeeded() {
    if ((widget.grain?.amount ?? 0) <= 0) return;
    final program = _GrainProgram.of(widget.meshes.length);
    if (program.settled || !_awaitedGrainPrograms.add(program)) return;
    unawaited(
      program.load().then((_) {
        _awaitedGrainPrograms.remove(program);
        if (!mounted) return;
        setState(_markNeedsRepaint);
        _loadGrainShaderIfNeeded();
      }),
    );
  }

  /// Whether the grain is noise blended over all the meshes together.
  bool get _blendsGrain => widget.meshes.length > 1 && canBlendGrain;

  /// Whether each mesh draws its own grain.
  ///
  /// While the shader for several meshes loads, meshes that can already draw
  /// their own grain do, so grain does not go away when a mesh is added.
  bool get _meshesDrawGrain {
    if (_blendsGrain) return false;
    final program = _GrainProgram.of(widget.meshes.length);
    final noise = OMeshShaderProvider._noise;
    return program == noise ||
        (program.program == null && noise.program != null);
  }

  /// The shader that lays grain over all the meshes together, or null when
  /// each mesh draws its own grain or there is none.
  FragmentShader? _getStackGrainShader() {
    final program = (widget.grain?.amount ?? 0) > 0
        ? _GrainProgram.of(widget.meshes.length)
        : null;
    if (program == null ||
        (program == OMeshShaderProvider._noise && !_blendsGrain)) {
      // The shader holds the image of its last paint.
      _stackGrainShader?.dispose();
      return _stackGrainShader = null;
    }
    return _stackGrainShader ??= program.program?.fragmentShader();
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
    final devicePixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ??
        View.maybeOf(context)?.devicePixelRatio ??
        1.0;
    final grain = widget.grain;
    final stackGrainShader = _getStackGrainShader();
    // Scatter moves the colors of each mesh, so it stays with the meshes.
    final meshGrain = _meshesDrawGrain ? grain : grain?.copyWith(amount: 0);
    // Under grain, several meshes are blended with each other first, and what
    // they make goes onto the page with the blend mode of the first one. That
    // mesh has nothing under it then, so it is drawn without the mode.
    final groupBlendMode = widget.meshes.length > 1 && (grain?.amount ?? 0) > 0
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
        ..debugMode = widget.debugMode
        ..dither = widget.dither
        ..grain = meshGrain
        ..devicePixelRatio = devicePixelRatio;
    }
    return Center(
      child: CustomPaint(
        painter: _OMeshRectsPainter(
          paints: List.of(paints),
          groupBlendMode: groupBlendMode,
          stackGrain: stackGrainShader == null || grain == null
              ? null
              : (
                  shader: stackGrainShader,
                  grain: grain,
                  devicePixelRatio: devicePixelRatio,
                ),
        ),
        isComplex: widget.tessellation > 2,
        willChange: paints.any((paint) => paint.needsRepaint),
        size: widget.size ?? Size.infinite,
      ),
    );
  }
}

/// The grain laid once over all the meshes, and what it is drawn with.
typedef _StackGrain = ({
  FragmentShader shader,
  OMeshGrain grain,
  double devicePixelRatio,
});

class _OMeshRectsPainter extends CustomPainter {
  _OMeshRectsPainter({
    required this.paints,
    required this.groupBlendMode,
    required this.stackGrain,
  });

  final List<OMeshRectPaint> paints;

  /// How what the meshes make together goes onto the page. Null when each
  /// mesh is blended onto the page on its own.
  final OMeshBlendMode? groupBlendMode;

  /// Null when each mesh draws its own grain, or there is none.
  final _StackGrain? stackGrain;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stackGrain = this.stackGrain;
    final groupBlendMode = this.groupBlendMode;
    if (stackGrain == null) {
      final blends = groupBlendMode != null &&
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
    if (canBlendGrain) {
      paintStackGrainBlended(
        canvas,
        rect,
        noise: stackGrain.shader,
        grain: stackGrain.grain,
        devicePixelRatio: stackGrain.devicePixelRatio,
        blendMode: blendMode,
        paintStack: _paintMeshes,
      );
      return;
    }
    paintStackGrain(
      canvas,
      rect,
      shader: stackGrain.shader,
      grain: stackGrain.grain,
      devicePixelRatio: stackGrain.devicePixelRatio,
      blendMode: blendMode,
      paintStack: _paintMeshes,
    );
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
        paints.any((paint) => paint.needsRepaint);
  }
}
