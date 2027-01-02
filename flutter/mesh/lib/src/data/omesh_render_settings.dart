import 'package:flutter/foundation.dart';
import 'package:mesh/src/data/omesh_grain.dart';
import 'package:mesh/src/widgets/omesh_gradient.dart';
import 'package:mesh/src/widgets/omesh_rect_paint.dart';

/// How the meshes of a gradient are drawn.
///
/// Every setting is optional. A null setting was not chosen.
///
/// See also:
/// * [OMeshGradient], which has an option for each setting.
/// * [OMeshGrain], the film grain and scatter over the meshes.
@immutable
class const OMeshRenderSettings({
  /// The number of cells along each side of a patch. At least
  /// [OMeshRectPaint.minTessellation].
  final int? tessellation,

  /// Whether the meshes are dithered.
  final bool? dither,

  /// The film grain and scatter over the meshes.
  final OMeshGrain? grain,
}) {
  /// Creates the settings of a gradient.
  this
    : assert(
        tessellation == null || tessellation >= OMeshRectPaint.minTessellation,
        'tessellation must be at least ${OMeshRectPaint.minTessellation}',
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OMeshRenderSettings &&
        other.tessellation == tessellation &&
        other.dither == dither &&
        other.grain == grain;
  }

  @override
  int get hashCode => Object.hash(tessellation, dither, grain);

  @override
  String toString() {
    return 'OMeshRenderSettings('
        'tessellation: $tessellation, '
        'dither: $dither, '
        'grain: $grain'
        ')';
  }
}
