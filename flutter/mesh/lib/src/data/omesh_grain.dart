import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';

/// Film grain and scatter applied to a mesh gradient.
///
/// Two independent effects, each turned off by its zero value:
///
/// * [scatter] takes the color of each pixel from a random point close to
///   it, one offset per physical pixel, giving a sandy edge between colors
///   without adding new colors.
/// * [amount] adds visible, brightness-weighted grain over the finished
///   mesh, one grain cell per physical pixel. [shadows], [midtones] and
///   [highlights] weight the grain by the brightness of each pixel. Near
///   black and white each color channel gets less grain, and none at 0 or
///   1, so the grain keeps the average color.
///
/// Scatter lies over the finished gradient and stays in place while the mesh
/// under it moves. A pixel near an edge of the gradient takes its color from
/// inside it. A see-through edge of a mesh is scattered as its colors are.
///
/// In an `OMeshGradient` with several meshes, the grain ([amount] above
/// zero) lies over all of them together too: it follows the color they make
/// on screen, whatever their blend modes and opacities.
///
/// With scatter, or with the grain of several meshes, the meshes are drawn
/// once into an image as large as the gradient, and the image is drawn with
/// both effects. The image has at most 4096 pixels on a side: a larger
/// gradient is drawn smaller and scaled up. On the web with the CanvasKit
/// renderer, the meshes are drawn once into a layer, the scatter is a filter
/// on it, and the grain is blended over it.
///
/// For one mesh without scatter, the grain draws each patch twice, once for
/// the grain strength and once for the color, with noise over the layer
/// between them, all in the layer the mesh is drawn in. On the web with the
/// CanvasKit renderer, one mesh with scatter takes its grain this way too.
///
/// In a mesh drawn with its own grain, a see-through patch takes its grain
/// from its own color over the background color of the mesh, and never more
/// than its own color allows. So the grain differs from the grain of the
/// color on screen in these cases:
///
/// * A channel of a see-through color at 0 gets no grain, and a low one gets
///   less, whatever lies under it. A see-through black over white has no
///   grain; a see-through red over cyan has grain in red only.
/// * Where see-through patches lie over each other, each brings its own
///   grain. Over a background color the grain there is stronger, and a
///   large [amount] makes the color darker.
/// * With unequal [shadows], [midtones] and [highlights], a see-through
///   patch keeps part of the grain of the background color under it.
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
