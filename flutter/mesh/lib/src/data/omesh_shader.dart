import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/internal_stuff/shader_mix.dart';
import 'package:mesh/src/internal_stuff/shader_program.dart';

/// An effect over a finished mesh gradient, drawn by a fragment shader.
///
/// [OMeshGrain] is one. To write another, extend this class with the [asset]
/// of the shader and its [values], or use [OMeshShader.fromAsset]. For example,
/// this one darkens the corners:
///
/// ```dart
/// class Vignette extends OMeshShader {
///   const Vignette({this.strength = 0.6});
///
///   final double strength;
///
///   @override
///   String get asset => 'shaders/vignette.frag';
///
///   @override
///   Map<String, Object> get values => {'uStrength': strength};
/// }
///
/// OMeshGradient(meshes: [mesh], shader: const Vignette(strength: 0.4))
/// ```
///
/// Its `shaders/vignette.frag`:
///
/// ```glsl
/// #version 460 core
/// #include <flutter/runtime_effect.glsl>
///
/// uniform vec2 uSize; // size of the gradient, in logical pixels
/// uniform float uStrength; // from `values`
/// uniform sampler2D uImage; // picture of the meshes, premultiplied
///
/// out vec4 fragColor;
///
/// void main() {
///   vec2 uv = FlutterFragCoord().xy / uSize;
///   float corner = smoothstep(0.3, 0.8, distance(uv, vec2(0.5)));
///   vec4 color = texture(uImage, uv);
///   fragColor = vec4(color.rgb * (1.0 - uStrength * corner), color.a);
/// }
/// ```
///
/// `uSize`, `uImage` and `uPixelRatio`, a float with the physical pixels of a
/// logical one, are set for every shader that declares them. `uImage` must be
/// the only sampler. A shader without it needs a [detail] of 0.
///
/// The shader stays in place while the meshes move, and draws only inside the
/// rectangle of the gradient. Until its asset has loaded, or if it cannot be
/// loaded, the meshes are drawn without it.
///
/// See also:
/// * [OMeshGrain], film grain and scatter.
/// * [OMeshGradient.shader], [AnimatedOMeshGradient.shader] and
///   [OMeshRectPaint.shader], which take one.
@immutable
abstract class const OMeshShader() {
  /// Lets subclasses have const constructors.
  this;

  /// The fragment shader at [asset], with its uniforms in [values].
  ///
  /// [detail] is the resolution of `uImage`.
  const factory fromAsset(
    String asset, {
    Map<String, Object> values,
    double? detail,
  }) = _AssetShader;

  /// The asset key of the fragment shader.
  ///
  /// List the file under `flutter: shaders:` in `pubspec.yaml`. The asset of a
  /// package starts with `packages/` and its name.
  String get asset;

  /// The values of the shader's own uniforms, by their names.
  ///
  /// A [num] or a [bool] sets a `float`, an [Offset] or a [Size] a `vec2`, and
  /// a [Color] a `vec4`, which the shader gets premultiplied. A list of doubles
  /// sets a vector or an array, and a list of colors an array of `vec4`.
  ///
  /// Each of those uniforms needs a value, and each name must be a uniform of
  /// the shader, or painting throws an [ArgumentError].
  Map<String, Object> get values => const {};

  /// Pixels of `uImage` the shader needs for each logical pixel.
  ///
  /// Null is one for each physical pixel. A lower value is faster, and right
  /// for a shader that does not show the meshes sharp. 0 is for a shader
  /// without `uImage`, which cannot paint with any other value.
  ///
  /// `uImage` has at most 4096 pixels on a side. The picture of a larger
  /// gradient is scaled up.
  double? get detail => null;

  /// Whether the shader changes the picture. While it is false, the meshes
  /// are drawn without the shader.
  bool get isActive => true;

  /// The shader that [lerp] starts from when this one appears, and ends at
  /// when it goes away.
  ///
  /// Its values leave the picture as it is. Null fades this shader in and out
  /// instead.
  OMeshShader? get inactive => null;

  /// Loads the asset, so that the first paint already has the shader.
  ///
  /// The widgets start this on their own, and draw the meshes without the
  /// shader until it is done. If the asset cannot be loaded, the error goes to
  /// [FlutterError.onError] and the future still completes.
  Future<void> load() => OMeshShaderProgram.of(asset).load();

  /// Interpolates between two shaders, where null is no shader.
  ///
  /// Two shaders with the same [asset] become one on the way, with [lerpTo].
  /// Shaders with different assets fade into each other, with both drawn.
  static OMeshShader? lerp(OMeshShader? a, OMeshShader? b, double t) {
    if (t <= 0 || a == b) return a;
    if (t >= 1) return b;
    final aActive = a?.isActive ?? false;
    final bActive = b?.isActive ?? false;
    if (!aActive && !bActive) return t < 0.5 ? a : b;
    final from = aActive ? a : b!.inactive;
    final to = bActive ? b : a!.inactive;
    if (from == null ||
        to == null ||
        from is OMeshShaderMix ||
        to is OMeshShaderMix ||
        from.asset != to.asset) {
      return OMeshShaderMix.lerp(from, to, t);
    }
    return from.lerpTo(to, t);
  }

  /// This shader [t] of the way to [other], which has the same [asset].
  ///
  /// It blends the numbers, offsets, sizes, colors and lists of [values]. A
  /// [bool], and lists of different lengths, switch at the halfway point.
  /// Override it to treat a value in another way, such as a count that has to
  /// stay whole.
  @protected
  OMeshShader lerpTo(OMeshShader other, double t) {
    final from = values;
    final to = other.values;
    final fromDetail = detail;
    final toDetail = other.detail;
    return _AssetShader(
      asset,
      values: {
        for (final name in {...from.keys, ...to.keys})
          name: _lerpValue(from[name] ?? to[name]!, to[name] ?? from[name]!, t),
      },
      detail: fromDetail == null || toDetail == null
          ? null
          : math.max(fromDetail, toDetail),
      inactive: other.inactive ?? inactive,
    );
  }

  static Object _lerpValue(Object a, Object b, double t) => switch ((a, b)) {
    (final num a, final num b) => lerpDouble(a, b, t)!,
    (final Offset a, final Offset b) => Offset.lerp(a, b, t)!,
    (final Size a, final Size b) => Size.lerp(a, b, t)!,
    (final Color a, final Color b) => Color.lerp(a, b, t)!,
    (final List<double> a, final List<double> b) when a.length == b.length => [
      for (final (index, value) in a.indexed) lerpDouble(value, b[index], t)!,
    ],
    (final List<Color> a, final List<Color> b) when a.length == b.length => [
      for (final (index, color) in a.indexed) Color.lerp(color, b[index], t)!,
    ],
    _ => t < 0.5 ? a : b,
  };

  /// Whether [other] draws the same: the same [asset], with equal [values]
  /// and [detail].
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OMeshShader &&
          other is! OMeshShaderMix &&
          other.asset == asset &&
          other.detail == detail &&
          other.isActive == isActive &&
          _sameValues(other.values, values);

  static bool _sameValues(Map<String, Object> a, Map<String, Object> b) {
    if (a.length != b.length) return false;
    for (final MapEntry(:key, :value) in a.entries) {
      final same = switch ((value, b[key])) {
        (final List<Object> value, final List<Object> other) => listEquals(
          value,
          other,
        ),
        (_, final other) => value == other,
      };
      if (!same) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    asset,
    detail,
    Object.hashAllUnordered([
      for (final MapEntry(:key, :value) in values.entries)
        Object.hash(key, value is List ? Object.hashAll(value) : value),
    ]),
  );
}

class const _AssetShader(
  @override final String asset, {
  @override final Map<String, Object> values = const {},
  @override final double? detail,
  @override final OMeshShader? inactive,
}) extends OMeshShader;
