import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:mesh/src/widgets/omesh_gradient.dart';
import 'package:mesh/src/widgets/omesh_rect_paint.dart';

/// A description of how effects like film grain and scatter are applied to a
/// mesh gradient.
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
/// Pass it to the `grain` option of `OMeshGradient`,
/// `AnimatedOMeshGradient` or `OMeshRectPaint`:
///
/// ```dart
/// // Both effects, with the default strength.
/// OMeshGradient(meshes: [mesh], grain: const OMeshGrain());
///
/// // Heavy grain only.
/// OMeshGradient(
///   meshes: [mesh],
///   grain: const OMeshGrain(amount: 0.15, scatter: 0),
/// );
///
/// // Scatter only.
/// OMeshGradient(
///   meshes: [mesh],
///   grain: const OMeshGrain(amount: 0, scatter: 24),
/// );
///
/// // Grain mostly in the shadows.
/// OMeshGradient(
///   meshes: [mesh],
///   grain: const OMeshGrain(shadows: 1, midtones: 0.5, highlights: 0),
/// );
/// ```
///
/// See also:
/// * [OMeshGrain.none], with every effect off.
/// * [OMeshRectPaint.grain], which applies the grain and scatter to a single
///   mesh.
/// * [OMeshGradient.grain], which applies the grain and scatter to one or more
///   meshes.
@immutable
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
}) {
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

  /// Whether any of the effects is on.
  bool get isActive => amount > 0 || scatter > 0;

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

  /// Linearly interpolates between two grain settings.
  ///
  /// [amount], [scatter] and the brightness weights interpolate. [seed]
  /// switches at the halfway point. An end that is null, or that has every
  /// effect off while the other end has one on, counts as the other end with
  /// an [amount] and a [scatter] of 0, so grain fades in and out with its own
  /// weights and pattern.
  static OMeshGrain? lerp(OMeshGrain? a, OMeshGrain? b, double t) {
    if (identical(a, b)) {
      return a;
    }
    OMeshGrain end(OMeshGrain? grain, OMeshGrain? other) {
      if (grain != null &&
          (grain.isActive || other == null || !other.isActive)) {
        return grain;
      }
      return other!.copyWith(amount: 0, scatter: 0);
    }

    final from = end(a, b);
    final to = end(b, a);
    double mix(double x, double y) => lerpDouble(x, y, t)!;
    return OMeshGrain(
      amount: mix(from.amount, to.amount).clamp(0, double.infinity),
      scatter: mix(from.scatter, to.scatter).clamp(0, double.infinity),
      shadows: mix(from.shadows, to.shadows).clamp(0, double.infinity),
      midtones: mix(from.midtones, to.midtones).clamp(0, double.infinity),
      highlights: mix(from.highlights, to.highlights).clamp(0, double.infinity),
      seed: t < 0.5 ? from.seed : to.seed,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OMeshGrain &&
        other.amount == amount &&
        other.scatter == scatter &&
        other.shadows == shadows &&
        other.midtones == midtones &&
        other.highlights == highlights &&
        other.seed == seed;
  }

  @override
  int get hashCode => Object.hash(
    amount,
    scatter,
    shadows,
    midtones,
    highlights,
    seed,
  );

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
