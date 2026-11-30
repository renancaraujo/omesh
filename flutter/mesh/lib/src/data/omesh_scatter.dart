import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';

/// Color-lookup scatter applied to a mesh gradient.
///
/// Moves the point where each pixel looks up its color by a small random
/// offset (up to [amount] logical pixels), creating a sandy edge between
/// colors without introducing new colors or extra render passes.
///
/// Pass it to the `scatter` option of `OMeshGradient`,
/// `AnimatedOMeshGradient` or `OMeshRectPaint`:
///
/// ```dart
/// // Default scatter strength (12 logical pixels).
/// OMeshGradient(mesh: mesh, scatter: const OMeshScatter());
///
/// // Stronger scatter with a custom seed.
/// OMeshGradient(
///   mesh: mesh,
///   scatter: const OMeshScatter(amount: 24, seed: 7),
/// );
/// ```
///
/// See also:
/// * [OMeshScatter.none], with scatter turned off.
@immutable
class OMeshScatter {
  /// Creates a scatter setting.
  const OMeshScatter({
    this.amount = 12,
    this.seed = 0,
  })  : assert(amount >= 0, 'amount must not be negative'),
        assert(seed >= 0, 'seed must not be negative');

  /// Scatter turned off. Renders identically to `null`.
  static const none = OMeshScatter(amount: 0);

  /// Maximum random offset of each pixel's color lookup, in logical pixels.
  ///
  /// 0 turns scatter off.
  final double amount;

  /// Picks a different random pattern. Seeds 997 apart give the same
  /// pattern.
  final int seed;

  /// Whether scatter is enabled.
  bool get isActive => amount > 0;

  /// Returns a copy of this scatter setting with the given fields replaced.
  OMeshScatter copyWith({
    double? amount,
    int? seed,
  }) {
    return OMeshScatter(
      amount: amount ?? this.amount,
      seed: seed ?? this.seed,
    );
  }

  /// Linearly interpolates between two scatter settings.
  ///
  /// [amount] interpolates smoothly and [seed] switches at the halfway point.
  /// A null value counts as [OMeshScatter.none].
  static OMeshScatter? lerp(OMeshScatter? a, OMeshScatter? b, double t) {
    if (identical(a, b)) {
      return a;
    }
    final from = a ?? none;
    final to = b ?? none;
    return OMeshScatter(
      amount: lerpDouble(from.amount, to.amount, t)!.clamp(0, double.infinity),
      seed: t < 0.5 ? from.seed : to.seed,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is OMeshScatter && amount == other.amount && seed == other.seed;
  }

  @override
  int get hashCode => Object.hash(amount, seed);

  @override
  String toString() => 'OMeshScatter(amount: $amount, seed: $seed)';
}
