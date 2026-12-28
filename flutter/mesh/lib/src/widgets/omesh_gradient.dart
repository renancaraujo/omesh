import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// A [Widget] that renders a multi-color gradient over a
/// tessellated Two-Dimensional mesh of vertices.
///
/// Each vertex of the [mesh] has a color that is interpolated
/// trough a [OMeshRect.colorSpace] color space.
///
/// This widget is useful for creating complex gradients with multiple colors.
///
/// The [mesh] is tessellated into a grid of [OMeshRect.width]
/// * [OMeshRect.height] vertices, where each vertex is interpolated \
/// from the surrounding vertices.
///
/// Example of usage:
///
/// ```dart
/// OMeshGradient(
///  mesh: OMeshRect(
///   width: 2,
///   height: 2,
///   vertices: [
///     (0.0, 0.0).v,
///     (1.0, 0.0).v,
///     (0.0, 1.0).v,
///     (1.0, 1.0).v,
///   ],
///   colors: [
///     Colors.red,
///     Colors.green,
///     Colors.blue,
///     Colors.yellow,
///   ],
///   colorSpace: OMeshColorSpace.lab,
///   smoothColors: true,
///  ),
/// )
/// ```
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
/// The mesh is dithered by default, which removes the bands of slow, dark
/// gradients. Set [dither] to false to turn it off:
///
/// ```dart
/// OMeshGradient(mesh: mesh, dither: false)
/// ```
///
/// {@template omesh-grain}
/// Use [grain] to add film grain or scatter. See [OMeshGrain]. Null draws
/// the mesh without either.
/// {@endtemplate}
///
/// ```dart
/// OMeshGradient(
///   mesh: mesh,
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
/// whenever the [mesh] changes.
class OMeshGradient extends StatelessWidget {
  /// Creates a new [OMeshGradient] with the given [mesh].
  const OMeshGradient({
    required this.mesh,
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

  /// The mesh that will be rendered.
  final OMeshRect mesh;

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

  /// Grain and scatter applied to the mesh.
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
      withGrain: (grain?.amount ?? 0) > 0,
      (context, shaderProvider) {
        Widget child = _OMeshGradient(
          shaderProvider: shaderProvider,
          mesh: mesh,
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

/// An implicitly animated widget that animates the [mesh] of an
/// [OMeshGradient].
///
/// A change in the [mesh] will be animated over the [duration] with the given
/// [curve].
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
///     mesh: OMeshRect(
///       width: 3,
///       height: 3,
///       vertices: [
///        (0.0, 0.0).v,
///        (0.5, 0.0).v,
///        (1.0, 0.0).v, // top row
///
///        (0.0, 0.5).v,
///        (center, center).v,
///        (1.0, 0.5).v, // middle row
///
///        (0.0, 1.0).v,
///        (0.5, 1.0).v,
///        (1.0, 1.0).v, // bottom row
///       ],
///       colors: [
///         Colors.red,
///         Colors.green,
///         Colors.blue,
///         Colors.yellow,
///         Colors.purple,
///         Colors.orange,
///         Colors.pink,
///         Colors.teal,
///         Colors.cyan,
///       ],
///       colorSpace: OMeshColorSpace.lab,
///     ),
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
  /// Creates a new [AnimatedOMeshGradient] with the given [mesh].
  const AnimatedOMeshGradient({
    required this.mesh,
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

  /// Grain and scatter applied to the mesh. A change is animated like a
  /// change of [mesh], with [OMeshGrain.lerp].
  ///
  /// {@macro omesh-grain}
  final OMeshGrain? grain;

  /// The mesh that will be rendered.
  final OMeshRect mesh;

  /// Whether to add a plus or minus one color step dither that removes
  /// banding.
  ///
  /// {@macro omesh-dither}
  final bool dither;

  /// The duration of the animation.
  final Duration duration;

  /// The curve to apply when animating the [mesh].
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
    return RepaintBoundary(
      child: TweenAnimationBuilder<OMeshGrain>(
        tween: _OMeshGrainTween(begin: grain, end: grain),
        duration: duration,
        curve: curve,
        builder: (context, grain, _) {
          return TweenAnimationBuilder<OMeshRect>(
            tween: OMeshRectTween(begin: mesh, end: mesh),
            duration: duration,
            curve: curve,
            builder: (context, mesh, _) {
              return OMeshGradient(
                size: size,
                mesh: mesh,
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

  static OMeshShaderProvider? _loadFromCache() {
    final program = _programCache;
    if (program == null) {
      return null;
    }
    return OMeshShaderProvider._(program);
  }

  static FragmentProgram? _grainProgramCache;
  static Future<FragmentProgram?>? _grainProgramLoad;
  static bool _grainProgramSettled = false;

  /// Whether loading the grain shader has started.
  @visibleForTesting
  static bool get debugGrainShaderLoadStarted => _grainProgramLoad != null;

  /// The asset keys the grain shader is looked for under, in order.
  @visibleForTesting
  static List<String> debugGrainShaderAssetKeys = const [
    'packages/mesh/shaders/omesh_grain_noise.frag',
    'shaders/omesh_grain_noise.frag',
  ];

  static Future<FragmentProgram?> _loadGrainProgram() =>
      _grainProgramLoad ??= _fetchGrainProgram();

  /// Fetches the grain shader. A failure is reported once and disables
  /// visible grain; the mesh itself still draws.
  static Future<FragmentProgram?> _fetchGrainProgram() async {
    try {
      _grainProgramCache = await _fetchProgram(debugGrainShaderAssetKeys);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'mesh',
          context: ErrorDescription(
            'while loading the grain shader; OMeshGrain.amount is ignored',
          ),
        ),
      );
    }
    _grainProgramSettled = true;
    return _grainProgramCache;
  }

  /// Loads the shader that draws [OMeshGrain.amount] grain.
  ///
  /// Grain is drawn once this shader has loaded; until then the mesh is
  /// drawn without it. [OMeshGradient] and [AnimatedOMeshGradient] load it
  /// on their own when given visible grain. Code that paints with
  /// [OMeshRectPaint] can await this before its first paint.
  Future<void> loadGrainShader() => _loadGrainProgram();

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
    final program = _grainProgramCache;
    if (program == null) {
      unawaited(_loadGrainProgram());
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

class _ShaderPreloader extends StatefulWidget {
  const _ShaderPreloader(this.builder, {required this.withGrain});

  final Widget Function(BuildContext, OMeshShaderProvider) builder;

  /// Whether to load the grain shader along with the mesh shader.
  final bool withGrain;

  @override
  State<_ShaderPreloader> createState() => _ShaderPreloaderState();
}

class _ShaderPreloaderState extends State<_ShaderPreloader> {
  OMeshShaderProvider? shaderProvider;

  @override
  void initState() {
    super.initState();

    if (widget.withGrain) {
      unawaited(OMeshShaderProvider._loadGrainProgram());
    }

    final cached = OMeshShaderProvider._loadFromCache();
    if (cached != null) {
      shaderProvider = cached;
      return;
    }

    unawaited(
      OMeshShaderProvider.load().then((provider) {
        if (mounted) {
          setState(() {
            shaderProvider = provider;
          });
        }
      }),
    );
  }

  @override
  void dispose() {
    shaderProvider?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (shaderProvider == null) {
      return const SizedBox.shrink();
    }
    return widget.builder(context, shaderProvider!);
  }
}

class _OMeshGradient extends StatefulWidget {
  const _OMeshGradient({
    required this.mesh,
    required this.tessellation,
    required this.debugMode,
    required this.shaderProvider,
    required this.dither,
    this.size,
    this.grain,
  });

  final OMeshShaderProvider shaderProvider;
  final bool dither;
  final OMeshGrain? grain;
  final OMeshRect mesh;
  final int tessellation;
  final DebugMode? debugMode;
  final Size? size;

  @override
  State<_OMeshGradient> createState() => _OMeshGradientState();
}

class _OMeshGradientState extends State<_OMeshGradient> {
  late final draw = OMeshRectPaint(
    shaderProvider: widget.shaderProvider,
    meshRect: widget.mesh,
    debugMode: widget.debugMode,
    tessellation: widget.tessellation,
    dither: widget.dither,
    grain: widget.grain,
  );

  bool _loadingGrainShader = false;

  @override
  void initState() {
    super.initState();
    _loadGrainShaderIfNeeded();
  }

  @override
  void didUpdateWidget(_OMeshGradient oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadGrainShaderIfNeeded();
  }

  /// Loads the grain shader the first time visible grain is asked for,
  /// then repaints with it.
  void _loadGrainShaderIfNeeded() {
    final grain = widget.grain;
    if (grain == null ||
        grain.amount <= 0 ||
        _loadingGrainShader ||
        OMeshShaderProvider._grainProgramSettled) {
      return;
    }
    _loadingGrainShader = true;
    unawaited(
      widget.shaderProvider.loadGrainShader().then((_) {
        _loadingGrainShader = false;
        if (mounted) setState(draw.markNeedsRepaint);
      }),
    );
  }

  @override
  void reassemble() {
    super.reassemble();
    draw.markNeedsRepaint();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CustomPaint(
        painter: _OMeshRectPainter(
          draw: draw
            ..meshRect = widget.mesh
            ..tessellation = widget.tessellation
            ..debugMode = widget.debugMode
            ..dither = widget.dither
            ..grain = widget.grain
            ..devicePixelRatio =
                MediaQuery.maybeDevicePixelRatioOf(context) ??
                View.maybeOf(context)?.devicePixelRatio ??
                1.0,
        ),
        isComplex: draw.tessellation > 2,
        willChange: draw.needsRepaint,
        size: widget.size ?? Size.infinite,
      ),
    );
  }
}

class _OMeshRectPainter extends CustomPainter {
  _OMeshRectPainter({
    required this.draw,
  });

  final OMeshRectPaint draw;

  @override
  void paint(Canvas canvas, Size size) {
    draw.paint(canvas, Offset.zero & size);
  }

  @override
  bool shouldRepaint(_OMeshRectPainter oldDelegate) {
    return draw.needsRepaint;
  }
}
