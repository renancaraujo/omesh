import 'dart:ui';

/// A color space defines how colors are interpolated in a mesh gradient.
///
/// There are several ways to generate colors that are in between two colors.
/// Each color space has its own way of doing this.
///
/// Dont confuse this with the [ColorSpace] in the [Color] class which
/// defines how colors are represented in memory.
enum OMeshColorSpace {
  /// The most common way of interpolating colors, this performs linear
  /// interpolation in the RGB color space.
  linear,

  /// Interpolates colors in the Oklab color space.
  ///
  /// This color space is designed to be perceptually uniform, meaning that
  /// colors that are evenly spaced in it also look evenly spaced.
  ///
  /// https://bottosson.github.io/posts/oklab/
  lab,

  /// Interpolates colors in the CIE xyY color space.
  ///
  /// This colorspace is very reliant on luminance.
  ///
  /// https://en.wikipedia.org/wiki/CIE_1931_color_space#CIE_xy_chromaticity_diagram_and_the_CIE_xyY_color_space
  xyY,
}
