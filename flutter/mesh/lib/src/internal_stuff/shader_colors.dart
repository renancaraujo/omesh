import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:mesh/mesh.dart';

/// D65 white point, the chromaticity given to colors with no luminance.
const double _whiteX = 0.3127;
const double _whiteY = 0.3290;

const double _srgbAlpha = 0.055;
const double _labD = 6 / 29;

/// Converts vertex colors to the space interpolated by the mesh shader.
extension OMeshShaderColorSpace on OMeshColorSpace {
  /// Writes [color], premultiplied and converted to this color space, into
  /// [output] starting at [offset] as four floats.
  ///
  /// For [OMeshColorSpace.oklab], colors are written as premultiplied Oklab
  /// non-linear cone responses `(l', m', s')`. With linear interpolation
  /// (`smoothColors == false`), `(L, a, b)` is a linear transform of
  /// `(l', m', s')` so either produces the same color. With cubic smoothing
  /// (`smoothColors == true`), [computeShaderColorSlopes] applies nonlinear
  /// per-channel extrema zeroing and Fritsch-Carlson clamping, so the two are
  /// not equivalent; `(l', m', s')` is used because the native mesh gradient
  /// of macOS 26 limits slopes in `(l', m', s')`.
  void writeShaderColor(Color color, Float32List output, int offset) {
    final alpha = color.a;

    switch (this) {
      case OMeshColorSpace.linear:
        output
          ..[offset] = color.r * alpha
          ..[offset + 1] = color.g * alpha
          ..[offset + 2] = color.b * alpha;
      case OMeshColorSpace.lab:
        final (x, y, z) = _rgbToXyz(
          color.r * alpha,
          color.g * alpha,
          color.b * alpha,
        );
        final fx = _labF(x / 0.950489);
        final fy = _labF(y);
        final fz = _labF(z / 0.825188);
        output
          ..[offset] = 116 * fy - 16
          ..[offset + 1] = 500 * (fx - fy)
          ..[offset + 2] = 200 * (fy - fz);
      case OMeshColorSpace.xyY:
        final (x, y, z) = _rgbToXyz(
          color.r * alpha,
          color.g * alpha,
          color.b * alpha,
        );
        final sum = x + y + z;
        output
          ..[offset] = sum == 0 ? _whiteX : x / sum
          ..[offset + 1] = sum == 0 ? _whiteY : y / sum
          ..[offset + 2] = y;
      case OMeshColorSpace.oklab:
        if (alpha <= 0) {
          output
            ..[offset] = 0
            ..[offset + 1] = 0
            ..[offset + 2] = 0;
        } else {
          final lr = _srgbToLinear(color.r);
          final lg = _srgbToLinear(color.g);
          final lb = _srgbToLinear(color.b);
          final l = 0.4122214708 * lr + 0.5363325363 * lg + 0.0514459929 * lb;
          final m = 0.2119034982 * lr + 0.6806995451 * lg + 0.1073969566 * lb;
          final s = 0.0883024619 * lr + 0.2817188376 * lg + 0.6299787005 * lb;
          output
            ..[offset] = _cbrt(l) * alpha
            ..[offset + 1] = _cbrt(m) * alpha
            ..[offset + 2] = _cbrt(s) * alpha;
        }
    }
    output[offset + 3] = alpha;
  }
}

/// Computes per-vertex horizontal (`dx`) and vertical (`dy`) cubic Hermite
/// color slopes for a [width] by [height] grid of 4-component [shaderColors].
///
/// Each channel gets a Catmull-Rom central difference `(after - before) / 2`,
/// zeroed on mesh borders and local extrema, and clamped to
/// `3 * min(|current - before|, |after - current|)` (Fritsch-Carlson) so each
/// 1D patch edge remains monotone.
(Float32List dx, Float32List dy) computeShaderColorSlopes({
  required Float32List shaderColors,
  required int width,
  required int height,
}) {
  assert(
    shaderColors.length == width * height * 4,
    'shaderColors must contain 4 floats per vertex',
  );
  final dx = Float32List(shaderColors.length);
  final dy = Float32List(shaderColors.length);

  for (var row = 0; row < height; row++) {
    for (var col = 1; col < width - 1; col++) {
      final offset = (row * width + col) * 4;
      for (var c = 0; c < 4; c++) {
        dx[offset + c] = _colorSlope(
          shaderColors[offset - 4 + c],
          shaderColors[offset + c],
          shaderColors[offset + 4 + c],
        );
      }
    }
  }

  final rowStride = width * 4;
  for (var row = 1; row < height - 1; row++) {
    for (var col = 0; col < width; col++) {
      final offset = (row * width + col) * 4;
      for (var c = 0; c < 4; c++) {
        dy[offset + c] = _colorSlope(
          shaderColors[offset - rowStride + c],
          shaderColors[offset + c],
          shaderColors[offset + rowStride + c],
        );
      }
    }
  }

  return (dx, dy);
}

(double, double, double) _rgbToXyz(double r, double g, double b) {
  return (
    0.4124564 * r + 0.3575761 * g + 0.1804375 * b,
    0.2126729 * r + 0.7151522 * g + 0.0721750 * b,
    0.0193339 * r + 0.1191920 * g + 0.9503041 * b,
  );
}

double _labF(double t) {
  if (t > _labD * _labD * _labD) {
    return math.pow(t, 1 / 3).toDouble();
  }
  return t / (3 * _labD * _labD) + 4 / 29;
}

/// Converts a single extended sRGB channel to extended linear sRGB, mirroring
/// the transfer curve around zero for negative out-of-gamut values
/// (IEC 61966-2-2).
double _srgbToLinear(double channel) {
  final abs = channel.abs();
  final linear = abs <= 0.04045
      ? abs / 12.92
      : math.pow((abs + _srgbAlpha) / (1 + _srgbAlpha), 2.4).toDouble();
  return channel < 0 ? -linear : linear;
}

double _cbrt(double value) {
  if (value == 0) return 0;
  final root = math.pow(value.abs(), 1 / 3).toDouble();
  return value < 0 ? -root : root;
}

double _colorSlope(double before, double current, double after) {
  final a = current - before;
  final b = after - current;
  if (a * b <= 0) return 0;
  final slope = (a + b) * 0.5;
  final limit = 3 * math.min(a.abs(), b.abs());
  return slope.sign * math.min(slope.abs(), limit);
}
