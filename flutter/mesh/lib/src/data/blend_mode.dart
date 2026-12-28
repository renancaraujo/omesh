import 'dart:ui' show BlendMode;

import 'package:mesh/mesh.dart';

/// Describes the color blending mode of a mesh to what is underneath it.
///
/// The values correspond to the existing blend modes available on CSS.
/// See more at
/// [Compositing and Blending](https://www.w3.org/TR/compositing-1/#blending).
///
/// See also:
/// * [OMeshRect.blendMode], the blend mode of a mesh.
/// * [BlendMode], the corresponding Flutter blend mode.
enum OMeshBlendMode(
  /// The Flutter blend mode that draws it.
  final BlendMode mode,
) {
  // The binary format stores the index of a mode, so the order must not
  // change and a new mode goes last.

  /// Draws the mesh over what is underneath it.
  normal(BlendMode.srcOver),

  /// See [BlendMode.multiply].
  multiply(BlendMode.multiply),

  /// See [BlendMode.screen].
  screen(BlendMode.screen),

  /// See [BlendMode.overlay].
  overlay(BlendMode.overlay),

  /// See [BlendMode.darken].
  darken(BlendMode.darken),

  /// See [BlendMode.lighten].
  lighten(BlendMode.lighten),

  /// See [BlendMode.colorDodge].
  colorDodge(BlendMode.colorDodge),

  /// See [BlendMode.colorBurn].
  colorBurn(BlendMode.colorBurn),

  /// See [BlendMode.hardLight].
  hardLight(BlendMode.hardLight),

  /// See [BlendMode.softLight].
  softLight(BlendMode.softLight),

  /// See [BlendMode.difference].
  difference(BlendMode.difference),

  /// See [BlendMode.exclusion].
  exclusion(BlendMode.exclusion),

  /// See [BlendMode.hue].
  hue(BlendMode.hue),

  /// See [BlendMode.saturation].
  saturation(BlendMode.saturation),

  /// See [BlendMode.color].
  color(BlendMode.color),

  /// See [BlendMode.luminosity].
  luminosity(BlendMode.luminosity),
}
