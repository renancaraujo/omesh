import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:mesh/mesh.dart';

/// The shader that applies effects like film grain and scatter to a mesh
/// gradient.
///
/// Film grain is described by its [amount] and how it is weighted across
/// [shadows], [midtones] and [highlights]. Zero values turn off the grain
/// in those regions (or turned off entirely if [amount] is 0).
///
/// Scatter is described by its [scatter] distance. It determines how far a
/// pixel can take its color from nearby pixels without changing the
/// overall average color.
///
/// Both effects are applied uniformly on top of one or more meshes. In the
/// case of multiple meshes, they are combined first and the effects are applied
/// to the resulting image.
///
/// The origin for both effects is the top-left corner of the gradient
/// viewport (which is either the widget if you are using [OMeshGradient] or
/// the rectangle if you are using [OMeshRectPaint]). Meaning that the grain
/// and scatter specs keep their position when the gradient or rectangle moves.
///
/// This also means that one grain or scatter specification can be shared
/// across multiple meshes when stacked working as a post effect.
///
/// Pass it to the `shader` option of `OMeshGradient`,
/// `AnimatedOMeshGradient` or `OMeshRectPaint`:
///
/// ```dart
/// // Both effects, with the default strength.
/// OMeshGradient(meshes: [mesh], shader: const OMeshGrain());
///
/// // Heavy grain only.
/// OMeshGradient(
///   meshes: [mesh],
///   shader: const OMeshGrain(amount: 0.15, scatter: 0),
/// );
///
/// // Scatter only.
/// OMeshGradient(
///   meshes: [mesh],
///   shader: const OMeshGrain(amount: 0, scatter: 24),
/// );
///
/// // Grain mostly in the shadows.
/// OMeshGradient(
///   meshes: [mesh],
///   shader: const OMeshGrain(shadows: 1, midtones: 0.5, highlights: 0),
/// );
/// ```
///
/// See also:
/// * [OMeshGrain.none], with every effect off.
/// * [OMeshRectPaint.shader], which applies the grain and scatter to a single
///   mesh.
/// * [OMeshGradient.shader], which applies the grain and scatter to one or more
///   meshes.
class const OMeshGrain({
  /// Strength of the visible grain, as a fraction of full scale.
  ///
  /// 0 turns the grain off. Around 0.05 is subtle; 0.2 is heavy.
  final double amount = 0.05,

  /// The farthest a pixel takes its color from on each axis, in logical
  /// pixels.
  ///
  /// 0 turns scatter off.
  final double scatter = 12,

  /// Grain weight in the shadows, toward brightness 0. Not negative.
  ///
  /// Pure black gets no grain whatever this weight.
  final double shadows = 0.6,

  /// Grain weight in the midtones (brightness 0.5). Not negative.
  final double midtones = 1,

  /// Grain weight in the highlights, toward brightness 1. Not negative.
  ///
  /// Pure white gets no grain whatever this weight.
  final double highlights = 0.5,

  /// Picks a different random pattern. Seeds 997 apart give the same
  /// pattern.
  final int seed = 0,
}) extends OMeshShader {
  /// Creates a grain setting. The defaults turn on both effects.
  this
    : assert(
        amount >= 0 && amount < double.infinity,
        'amount must be finite and not negative',
      ),
      assert(
        scatter >= 0 && scatter < double.infinity,
        'scatter must be finite and not negative',
      ),
      assert(
        shadows >= 0 && shadows < double.infinity,
        'shadows must be finite and not negative',
      ),
      assert(
        midtones >= 0 && midtones < double.infinity,
        'midtones must be finite and not negative',
      ),
      assert(
        highlights >= 0 && highlights < double.infinity,
        'highlights must be finite and not negative',
      ),
      assert(seed >= 0, 'seed must not be negative');

  /// Every effect off. Renders exactly like no grain at all.
  static const none = OMeshGrain(amount: 0, scatter: 0);

  @override
  String get asset => 'packages/mesh/shaders/omesh_grain.frag';

  @override
  Map<String, Object> get values => {
    'uAmount': amount,
    'uScatter': scatter,
    'uWeights': [shadows, midtones, highlights],
    'uSeed': seed % 997,
  };

  /// Lower with more [scatter], and full without it. On the web with
  /// CanvasKit it is at most 0.5, so the edges of a mesh are softer there.
  @override
  double? get detail {
    final detail = scatter > 0 ? math.max(9 / scatter, 0.25) : null;
    if (!kIsWeb || !isCanvasKit) return detail;
    return math.min(detail ?? double.infinity, 0.5);
  }

  /// Whether any of the effects is on.
  @override
  bool get isActive => amount > 0 || scatter > 0;

  /// This grain with an [amount] and a [scatter] of 0, so it grows and shrinks
  /// with its own weights and pattern.
  @override
  OMeshGrain get inactive => copyWith(amount: 0, scatter: 0);

  /// Blends every field but the [seed], which switches at the halfway point.
  @override
  OMeshShader lerpTo(OMeshShader other, double t) {
    if (other is! OMeshGrain) return super.lerpTo(other, t);
    return OMeshGrain(
      amount: lerpDouble(amount, other.amount, t)!,
      scatter: lerpDouble(scatter, other.scatter, t)!,
      shadows: lerpDouble(shadows, other.shadows, t)!,
      midtones: lerpDouble(midtones, other.midtones, t)!,
      highlights: lerpDouble(highlights, other.highlights, t)!,
      seed: t < 0.5 ? seed : other.seed,
    );
  }

  /// Returns a copy of this grain with the given fields replaced.
  OMeshGrain copyWith({
    double? amount,
    double? scatter,
    double? shadows,
    double? midtones,
    double? highlights,
    int? seed,
  }) {
    return OMeshGrain(
      amount: amount ?? this.amount,
      scatter: scatter ?? this.scatter,
      shadows: shadows ?? this.shadows,
      midtones: midtones ?? this.midtones,
      highlights: highlights ?? this.highlights,
      seed: seed ?? this.seed,
    );
  }

  @override
  String toString() {
    return 'OMeshGrain('
        'amount: $amount, '
        'scatter: $scatter, '
        'shadows: $shadows, '
        'midtones: $midtones, '
        'highlights: $highlights, '
        'seed: $seed'
        ')';
  }
}
