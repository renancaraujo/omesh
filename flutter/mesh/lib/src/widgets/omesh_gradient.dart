import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart' show internal, listEquals;
import 'package:flutter/widgets.dart';
import 'package:mesh/internal_stuff.dart';
import 'package:mesh/mesh.dart';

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
/// {@template omesh-shader}
/// Use [shader] to draw a fragment shader over the finished picture of all the
/// meshes, such as [OMeshGrain] for film grain and scatter. See [OMeshShader]
/// to write one. Null draws the meshes without any.
///
/// With a shader, the meshes are blended with each other first, and the result
/// goes onto the page with the blend mode of the first mesh.
/// {@endtemplate}
///
/// ```dart
/// OMeshGradient(
///   meshes: [mesh],
///   // Grain of 5% and a scatter of up to 12 logical pixels.
///   shader: const OMeshGrain(amount: 0.05, scatter: 12),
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

  /// The shader over the meshes.
  ///
  /// {@macro omesh-shader}
  final OMeshShader? shader,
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
      shader: shader,
      (context, program) {
        Widget child = _OMeshGradient(
          program: program,
          meshes: meshes,
          debugMode: debugMode,
          tessellation: tessellation ?? 12,
          size: size,
          dither: dither,
          shader: shader,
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

  /// The shader over the meshes. A change is animated like a change of
  /// [meshes], with [OMeshShader.lerp].
  ///
  /// {@macro omesh-shader}
  final OMeshShader? shader,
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
    final shader = _ShaderEnd(this.shader);
    // A copy, so that a list the caller changes in place still animates.
    final meshes = _MeshList(List.of(this.meshes));
    return RepaintBoundary(
      child: TweenAnimationBuilder<_ShaderEnd>(
        tween: _ShaderTween(begin: shader, end: shader),
        duration: duration,
        curve: curve,
        builder: (context, shader, _) {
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
                shader: shader.shader,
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

/// A shader, or none, at an end of an animation.
@immutable
class const _ShaderEnd(final OMeshShader? shader) {
  @override
  bool operator ==(Object other) =>
      other is _ShaderEnd && other.shader == shader;

  @override
  int get hashCode => shader.hashCode;
}

/// Interpolates between two shaders with [OMeshShader.lerp].
class _ShaderTween({
  required _ShaderEnd super.begin,
  required _ShaderEnd super.end,
}) extends Tween<_ShaderEnd> {
  @override
  _ShaderEnd lerp(double t) =>
      _ShaderEnd(OMeshShader.lerp(begin!.shader, end!.shader, t));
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
  /// The shader of an [OMeshRectPaint.shader] is loaded separately. See
  /// [OMeshShader.load].
  static Future<OMeshShaderProvider> load() async {
    return OMeshShaderProvider._(await _loadProgram());
  }

  static FragmentProgram? _programCache;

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
      return _programCache = await OMeshShaderProgram.fetchProgram(
        _assetKeys,
      );
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      rethrow;
    }
  }

  final Map<int, FragmentShader> _shaders = {};

  /// Draws the [OMeshRectPaint.shader] of the paint this provider belongs to.
  @internal
  final OMeshShaderPainter shaderPainter = OMeshShaderPainter();

  /// Returns the shader for the given patch index.
  FragmentShader getShaderFor(int index) {
    return _shaders[index] = _shaders[index] ?? _program.fragmentShader();
  }

  /// Disposes the shader provider and all the shaders.
  void dispose() {
    for (final shader in _shaders.values) {
      shader.dispose();
    }
    shaderPainter.release();
  }
}

class const _ShaderPreloader(
  final Widget Function(BuildContext, FragmentProgram) builder, {

  /// The shader over the meshes to load along with the mesh shader, if any.
  required final OMeshShader? shader,
}) extends StatefulWidget {
  @override
  State<_ShaderPreloader> createState() => _ShaderPreloaderState();
}

class _ShaderPreloaderState() extends State<_ShaderPreloader> {
  FragmentProgram? program = OMeshShaderProvider._programCache;

  @override
  void initState() {
    super.initState();

    if (widget.shader case final shader? when shader.isActive) {
      unawaited(shader.load());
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
  final OMeshShader? shader,
}) extends StatefulWidget {
  @override
  State<_OMeshGradient> createState() => _OMeshGradientState();
}

class _OMeshGradientState() extends State<_OMeshGradient> {
  /// The paint of each mesh, bottom first. Each has its own shaders, since
  /// a shader holds the values of one patch.
  final List<OMeshRectPaint> paints = [];

  /// Draws the shader over all the meshes together.
  final OMeshShaderPainter _shaderPainter = OMeshShaderPainter();

  /// The programs this state repaints for once they have loaded.
  final Set<OMeshShaderProgram> _awaitedPrograms = {};

  @override
  void initState() {
    super.initState();
    _loadShader();
  }

  @override
  void didUpdateWidget(_OMeshGradient oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shader != oldWidget.shader) {
      _markNeedsRepaint();
      _loadShader();
    } else if (widget.meshes.length != paints.length) {
      _markNeedsRepaint();
    }
  }

  @override
  void dispose() {
    for (final paint in paints) {
      paint.shaderProvider.dispose();
    }
    _shaderPainter.release();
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
        ),
      );
    }
  }

  /// Loads what the shader needs, then repaints with it.
  void _loadShader() {
    final shader = widget.shader;
    if (shader == null || !shader.isActive) return;
    for (final part in OMeshShaderMix.partsOf(shader)) {
      final shader = part.shader;
      if (shader == null) continue;
      final program = OMeshShaderProgram.of(shader.asset);
      if (program.settled || !_awaitedPrograms.add(program)) continue;
      unawaited(
        program.load().then((_) {
          _awaitedPrograms.remove(program);
          if (mounted) setState(_markNeedsRepaint);
        }),
      );
    }
  }

  void _markNeedsRepaint() {
    for (final paint in paints) {
      paint.markNeedsRepaint();
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    _shaderPainter.release();
    _markNeedsRepaint();
  }

  @override
  Widget build(BuildContext context) {
    _matchPaintsToMeshes();
    final devicePixelRatio =
        MediaQuery.maybeDevicePixelRatioOf(context) ??
        View.maybeOf(context)?.devicePixelRatio ??
        1.0;
    final shader = switch (widget.shader) {
      final shader? when shader.isActive && widget.meshes.isNotEmpty => shader,
      _ => null,
    };
    // Each mesh draws its own dots, unless a shader over all the meshes would
    // change them. The other visual cues are drawn over the meshes.
    final debugMode = widget.debugMode ?? DebugMode.none;
    final meshesDrawDots = debugMode == DebugMode.dots && shader == null;
    // Under a shader, the meshes are blended with each other first, and what
    // they make goes onto the page with the blend mode of the first one. That
    // mesh has nothing under it then, so it is drawn without the mode.
    final groupBlendMode = shader == null
        ? null
        : widget.meshes.first.blendMode;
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
        ..devicePixelRatio = devicePixelRatio;
    }
    final blendsWithPage = groupBlendMode == null
        ? widget.meshes.any((mesh) => mesh.blendMode != OMeshBlendMode.normal)
        : groupBlendMode != OMeshBlendMode.normal;
    return Center(
      child: CustomPaint(
        painter: _OMeshRectsPainter(
          paints: List.of(paints),
          shader: shader,
          shaderPainter: _shaderPainter,
          groupBlendMode: groupBlendMode ?? OMeshBlendMode.normal,
          devicePixelRatio: devicePixelRatio,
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

class _OMeshRectsPainter({
  required final List<OMeshRectPaint> paints,

  /// Drawn over all the meshes together. Null draws each mesh onto the page on
  /// its own.
  required final OMeshShader? shader,
  required final OMeshShaderPainter shaderPainter,

  /// How what the meshes make together goes onto the page, with a [shader].
  required final OMeshBlendMode groupBlendMode,
  required final double devicePixelRatio,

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
    final shader = this.shader;
    // With nothing to see, there is no picture to draw the shader over.
    if (shader == null || paints.every((p) => p.meshRect.opacity <= 0)) {
      shaderPainter.release();
      _paintMeshes(canvas, rect);
      return;
    }
    shaderPainter.paint(
      canvas,
      rect,
      shader: shader,
      devicePixelRatio: devicePixelRatio,
      blendMode: groupBlendMode.mode,
      paintPicture: _paintMeshes,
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
        shader != oldDelegate.shader ||
        groupBlendMode != oldDelegate.groupBlendMode ||
        devicePixelRatio != oldDelegate.devicePixelRatio ||
        debugMode != oldDelegate.debugMode ||
        paints.any((paint) => paint.needsRepaint);
  }
}
