import 'dart:ui' show Color, ColorSpace;

import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/src/hash/binary_payload/number_encoding.dart';

/// The bits of the color header that hold the color space.
const int _kColorSpaceMask = 0x07;

/// Components stored as four uint8 values (`n / 255`): r, g, b, a.
const int _kEncodingUint8 = 0;

/// Components stored as three uint8 values (`n / 255`): r, g, b (alpha = 1).
const int _kEncodingUint8Opaque = 1;

/// Components stored as four int16 fixed-point values (`n / 10000`): r, g, b,
/// a.
const int _kEncodingFixed16 = 2;

/// Components stored as four IEEE 754 float32 values: r, g, b, a.
const int _kEncodingFloat32 = 3;

/// Components stored as four IEEE 754 float64 values: r, g, b, a.
const int _kEncodingFloat64 = 4;

/// {@template color_v2_payload_type}
/// A [PayloadType] for a single color in the v2 binary format.
///
/// Colors are always encoded losslessly, picking the smallest exact
/// fixed-width representation out of 8-bit (`n / 255`), fixed16 (`n / 10000`),
/// float32, and float64 while preserving the color space.
/// {@endtemplate}
class ColorV2PayloadType extends PayloadType<Color> {
  const ColorV2PayloadType._();

  /// {@macro color_v2_payload_type}
  static const ColorV2PayloadType instance = ColorV2PayloadType._();

  @override
  Color get(ByteReader reader, [Endian? endian]) {
    final header = reader.uint8();
    final colorSpace = _colorSpaceFromCode(header & _kColorSpaceMask);
    final encoding = header >> 3;

    final double red;
    final double green;
    final double blue;
    final double alpha;
    switch (encoding) {
      case _kEncodingUint8:
        red = reader.uint8() / 255;
        green = reader.uint8() / 255;
        blue = reader.uint8() / 255;
        alpha = reader.uint8() / 255;
      case _kEncodingUint8Opaque:
        red = reader.uint8() / 255;
        green = reader.uint8() / 255;
        blue = reader.uint8() / 255;
        alpha = 1;
      case _kEncodingFixed16:
        red = fromFixed16(reader.int16(endian));
        green = fromFixed16(reader.int16(endian));
        blue = fromFixed16(reader.int16(endian));
        alpha = fromFixed16(reader.int16(endian));
      case _kEncodingFloat32:
        red = reader.float32(endian);
        green = reader.float32(endian);
        blue = reader.float32(endian);
        alpha = reader.float32(endian);
      case _kEncodingFloat64:
        red = reader.float64(endian);
        green = reader.float64(endian);
        blue = reader.float64(endian);
        alpha = reader.float64(endian);
      default:
        throw FormatException('Unknown color encoding $encoding');
    }

    return Color.from(
      alpha: alpha,
      red: red,
      green: green,
      blue: blue,
      colorSpace: colorSpace,
    );
  }

  @override
  void set(ByteWriter writer, Color value, [Endian? endian]) {
    final colorSpaceCode = _colorSpaceToCode(value.colorSpace);
    final components = [value.r, value.g, value.b, value.a];

    if (components.every(_isUint8Fraction)) {
      final opaque = value.a == 1;
      writer.uint8(
        colorSpaceCode |
            (opaque ? _kEncodingUint8Opaque : _kEncodingUint8) << 3,
      );
      for (final component in opaque ? components.take(3) : components) {
        writer.uint8((component * 255).round());
      }
      return;
    }

    if (components.every(isExactFixed16)) {
      writer.uint8(colorSpaceCode | _kEncodingFixed16 << 3);
      for (final component in components) {
        writer.int16(toFixed16(component), endian);
      }
      return;
    }

    if (components.every(isExactFloat32)) {
      writer.uint8(colorSpaceCode | _kEncodingFloat32 << 3);
      for (final component in components) {
        writer.float32(component, endian);
      }
      return;
    }

    writer.uint8(colorSpaceCode | _kEncodingFloat64 << 3);
    for (final component in components) {
      writer.float64(component, endian);
    }
  }
}

/// Whether [value] is exactly `n / 255` with `n` in `0..255`, which is how
/// [Color] stores 8-bit sRGB components.
bool _isUint8Fraction(double value) {
  // Checked before multiplying, which overflows for very large values. Also
  // false for NaN.
  if (!(value >= 0 && value <= 1)) return false;
  return (value * 255).round() / 255 == value;
}

int _colorSpaceToCode(ColorSpace colorSpace) {
  return switch (colorSpace) {
    ColorSpace.sRGB => 0,
    ColorSpace.extendedSRGB => 1,
    ColorSpace.displayP3 => 2,
  };
}

ColorSpace _colorSpaceFromCode(int code) {
  return switch (code) {
    0 => ColorSpace.sRGB,
    1 => ColorSpace.extendedSRGB,
    2 => ColorSpace.displayP3,
    _ => throw FormatException('Unknown color space $code'),
  };
}
