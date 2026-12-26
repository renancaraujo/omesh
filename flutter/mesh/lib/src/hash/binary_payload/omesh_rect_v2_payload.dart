import 'dart:typed_data';
import 'dart:ui' show Color;

import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/color_v2_payload.dart';
import 'package:mesh/src/hash/binary_payload/number_encoding.dart';

/// The bits of the flags byte that hold the mesh color space.
const int _kColorSpaceMask = 0x07;

const int _kFlagSmoothColors = 0x08;
const int _kFlagFallbackColor = 0x10;
const int _kFlagBackgroundColor = 0x20;

/// Bit shift of the 2-bit coordinate encoding inside the flags byte.
const int _kCoordEncodingShift = 6;

/// Coordinates stored as signed int16 (`n / 10000`).
const int _kCoordFixed16 = 0;

/// Coordinates stored as IEEE 754 float32.
const int _kCoordFloat32 = 1;

/// Coordinates stored as IEEE 754 float64.
const int _kCoordFloat64 = 2;

/// The bits of the blend byte that hold the blend mode.
const int _kBlendModeMask = 0x0F;

/// Bit shift of the 4-bit opacity encoding inside the blend byte.
const int _kOpacityEncodingShift = 4;

/// An opacity of 1, which is not stored.
const int _kOpacityOpaque = 0;

/// Opacity stored as signed int16 (`n / 10000`).
const int _kOpacityFixed16 = 1;

/// Opacity stored as IEEE 754 float32.
const int _kOpacityFloat32 = 2;

/// Opacity stored as IEEE 754 float64.
const int _kOpacityFloat64 = 3;

const int _kNorth = 0x1;
const int _kEast = 0x2;
const int _kSouth = 0x4;
const int _kWest = 0x8;

/// The bits of a control point presence byte that hold its first vertex.
const int _kPresenceMask = 0x0F;

/// The largest number of meshes that fits in the byte that stores it.
const int _kMaxMeshes = 0xFF;

/// A [PayloadType] for the meshes of a gradient in the v2 binary format: their
/// number, then each one as an [OMeshRectV2PayloadType], bottom first.
class OMeshRectListV2PayloadType extends PayloadType<List<OMeshRect>> {
  /// Creates a [PayloadType] for the meshes of a gradient.
  const OMeshRectListV2PayloadType(this.meshType);

  /// The [PayloadType] of each mesh.
  final OMeshRectV2PayloadType meshType;

  @override
  List<OMeshRect> get(ByteReader reader, [Endian? endian]) {
    final count = reader.uint8();
    if (count == 0) {
      throw const FormatException("O'Mesh data has no meshes");
    }
    return List.generate(count, (_) => meshType.get(reader, endian));
  }

  @override
  void set(ByteWriter writer, List<OMeshRect> value, [Endian? endian]) {
    if (value.isEmpty || value.length > _kMaxMeshes) {
      throw ArgumentError.value(
        value.length,
        'meshes',
        'the number of meshes must be between 1 and $_kMaxMeshes',
      );
    }
    writer.uint8(value.length);
    for (final mesh in value) {
      meshType.set(writer, mesh, endian);
    }
  }
}

/// {@template omesh_rect_v2_payload_type}
/// A [PayloadType] for [OMeshRect] in the v2 binary format.
///
/// Coordinates are stored using the smallest exact fixed-width encoding out of
/// fixed16 (`int16 / 10000`), float32, and float64.
///
/// When [compact] is true, coordinates are quantized to fixed16 whenever every
/// coordinate fits in `[-3.2768, 3.2767]`, else float32 when every coordinate
/// is finite and fits in float32 without overflowing or underflowing a
/// non-zero value to zero. Otherwise it falls back to lossless encoding
/// (float32 when every coordinate is exact in float32, including `±Infinity`,
/// else float64). Colors and opacity are always stored losslessly.
/// {@endtemplate}
class OMeshRectV2PayloadType extends PayloadType<OMeshRect> {
  /// {@macro omesh_rect_v2_payload_type}
  const OMeshRectV2PayloadType({this.compact = false});

  /// The lossless instance.
  static const OMeshRectV2PayloadType lossless = OMeshRectV2PayloadType();

  /// The compact (quantized) instance.
  static const OMeshRectV2PayloadType quantized =
      OMeshRectV2PayloadType(compact: true);

  /// Whether to quantize coordinates to fixed16/float32 for shorter output.
  final bool compact;

  @override
  OMeshRect get(ByteReader reader, [Endian? endian]) {
    final width = reader.uint8();
    final height = reader.uint8();
    if (!_isValidDimension(width) || !_isValidDimension(height)) {
      throw FormatException('Invalid mesh size ${width}x$height');
    }

    final flags = reader.uint8();
    final colorSpaceIndex = flags & _kColorSpaceMask;
    if (colorSpaceIndex >= OMeshColorSpace.values.length) {
      throw FormatException('Unknown mesh color space $colorSpaceIndex');
    }

    final coordEncoding = flags >> _kCoordEncodingShift;
    final readCoord = switch (coordEncoding) {
      _kCoordFixed16 => () => fromFixed16(reader.int16(endian)),
      _kCoordFloat32 => () => reader.float32(endian),
      _kCoordFloat64 => () => reader.float64(endian),
      _ => throw FormatException(
          'Unknown coordinate encoding $coordEncoding',
        ),
    };

    final blendByte = reader.uint8();
    final blendMode = OMeshBlendMode.values[blendByte & _kBlendModeMask];
    final opacityEncoding = blendByte >> _kOpacityEncodingShift;
    final opacity = switch (opacityEncoding) {
      _kOpacityOpaque => 1.0,
      _kOpacityFixed16 => fromFixed16(reader.int16(endian)),
      _kOpacityFloat32 => reader.float32(endian),
      _kOpacityFloat64 => reader.float64(endian),
      _ => throw FormatException('Unknown opacity encoding $opacityEncoding'),
    };
    if (!_isValidOpacity(opacity)) {
      throw FormatException('Opacity $opacity out of range');
    }

    final count = width * height;
    final presence = Uint8List(count);
    for (var i = 0; i < count; i += 2) {
      final byte = reader.uint8();
      presence[i] = byte & _kPresenceMask;
      if (i + 1 < count) {
        presence[i + 1] = byte >> 4;
      }
    }

    OVertex readPoint() => OVertex(readCoord(), readCoord());
    final vertices = List<OVertex>.generate(
      count,
      (i) => _buildVertex(readPoint(), presence[i], readPoint),
    );

    final paletteLength =
        count <= 0xFF ? reader.uint8() : reader.uint16(endian);
    if (paletteLength > count) {
      throw FormatException('Palette length $paletteLength out of range');
    }
    final palette = List<Color>.generate(
      paletteLength,
      (_) => ColorV2PayloadType.instance.get(reader, endian),
    );
    final colors = List<Color?>.generate(count, (_) {
      final index =
          paletteLength <= 0xFF ? reader.uint8() : reader.uint16(endian);
      if (index == 0) return null;
      if (index > paletteLength) {
        throw FormatException('Color index $index out of range');
      }
      return palette[index - 1];
    });

    final fallbackColor = flags & _kFlagFallbackColor != 0
        ? ColorV2PayloadType.instance.get(reader, endian)
        : null;
    final backgroundColor = flags & _kFlagBackgroundColor != 0
        ? ColorV2PayloadType.instance.get(reader, endian)
        : null;

    return OMeshRect(
      width: width,
      height: height,
      vertices: vertices,
      colors: colors,
      colorSpace: OMeshColorSpace.values[colorSpaceIndex],
      smoothColors: flags & _kFlagSmoothColors != 0,
      fallbackColor: fallbackColor,
      backgroundColor: backgroundColor,
      blendMode: blendMode,
      opacity: opacity,
    );
  }

  @override
  void set(ByteWriter writer, OMeshRect value, [Endian? endian]) {
    final width = value.width;
    final height = value.height;
    if (!_isValidDimension(width) || !_isValidDimension(height)) {
      throw ArgumentError.value(
        '${width}x$height',
        'mesh',
        'width and height must be between 2 and $_kMaxDimension',
      );
    }

    final count = width * height;
    if (value.vertices.length < count || value.colors.length < count) {
      throw ArgumentError.value(
        value,
        'mesh',
        'vertices and colors must have at least $count elements',
      );
    }
    final opacity = value.opacity;
    if (!_isValidOpacity(opacity)) {
      throw ArgumentError.value(
        opacity,
        'mesh',
        'opacity must be between 0 and 1',
      );
    }
    final vertices = value.vertices.sublist(0, count);
    final colors = value.colors.sublist(0, count);

    final coordEncoding = _chooseCoordEncoding(vertices);

    writer
      ..uint8(width)
      ..uint8(height)
      ..uint8(
        value.colorSpace.index |
            (value.smoothColors ? _kFlagSmoothColors : 0) |
            (value.fallbackColor != null ? _kFlagFallbackColor : 0) |
            (value.backgroundColor != null ? _kFlagBackgroundColor : 0) |
            (coordEncoding << _kCoordEncodingShift),
      );

    final opacityEncoding = _chooseOpacityEncoding(opacity);
    writer.uint8(
      value.blendMode.index | opacityEncoding << _kOpacityEncodingShift,
    );
    switch (opacityEncoding) {
      case _kOpacityFixed16:
        writer.int16(toFixed16(opacity), endian);
      case _kOpacityFloat32:
        writer.float32(opacity, endian);
      case _kOpacityFloat64:
        writer.float64(opacity, endian);
    }

    for (var i = 0; i < count; i += 2) {
      final low = _presenceOf(vertices[i]);
      final high = i + 1 < count ? _presenceOf(vertices[i + 1]) : 0;
      writer.uint8(low | high << 4);
    }

    final writeCoord = switch (coordEncoding) {
      _kCoordFixed16 => (double v) => writer.int16(toFixed16(v), endian),
      _kCoordFloat32 => (double v) => writer.float32(v, endian),
      _ => (double v) => writer.float64(v, endian),
    };

    for (final vertex in vertices) {
      writeCoord(vertex.x);
      writeCoord(vertex.y);
      for (final controlPoint in _controlPointsOf(vertex)) {
        writeCoord(controlPoint.x);
        writeCoord(controlPoint.y);
      }
    }

    final palette = <Color, int>{};
    for (final color in colors) {
      if (color != null) {
        palette.putIfAbsent(color, () => palette.length);
      }
    }
    if (count <= 0xFF) {
      writer.uint8(palette.length);
    } else {
      writer.uint16(palette.length, endian);
    }
    for (final color in palette.keys) {
      ColorV2PayloadType.instance.set(writer, color, endian);
    }
    final wideIndices = palette.length > 0xFF;
    for (final color in colors) {
      final index = color == null ? 0 : palette[color]! + 1;
      if (wideIndices) {
        writer.uint16(index, endian);
      } else {
        writer.uint8(index);
      }
    }

    if (value.fallbackColor case final fallbackColor?) {
      ColorV2PayloadType.instance.set(writer, fallbackColor, endian);
    }
    if (value.backgroundColor case final backgroundColor?) {
      ColorV2PayloadType.instance.set(writer, backgroundColor, endian);
    }
  }

  int _chooseCoordEncoding(List<OVertex> vertices) {
    final values = <double>[
      for (final vertex in vertices) ...[
        vertex.x,
        vertex.y,
        for (final controlPoint in _controlPointsOf(vertex)) ...[
          controlPoint.x,
          controlPoint.y,
        ],
      ],
    ];

    if (compact) {
      if (values.every(fitsFixed16)) return _kCoordFixed16;
      if (values.every(fitsFiniteFloat32)) return _kCoordFloat32;
    }

    if (values.every(isExactFixed16)) return _kCoordFixed16;
    if (values.every(isExactFloat32)) return _kCoordFloat32;
    return _kCoordFloat64;
  }
}

/// The largest width or height that fits in the byte that stores it.
const _kMaxDimension = 0xFF;

bool _isValidDimension(int value) => value >= 2 && value <= _kMaxDimension;

bool _isValidOpacity(double value) => value >= 0 && value <= 1;

/// The shortest encoding that holds [opacity] exactly.
int _chooseOpacityEncoding(double opacity) {
  if (opacity == 1) return _kOpacityOpaque;
  if (isExactFixed16(opacity)) return _kOpacityFixed16;
  if (isExactFloat32(opacity)) return _kOpacityFloat32;
  return _kOpacityFloat64;
}

int _presenceOf(OVertex vertex) {
  if (vertex is! BezierOVertex) return 0;
  return (vertex.north != null ? _kNorth : 0) |
      (vertex.east != null ? _kEast : 0) |
      (vertex.south != null ? _kSouth : 0) |
      (vertex.west != null ? _kWest : 0);
}

/// The control points of [vertex] in north, east, south, west order.
List<OVertex> _controlPointsOf(OVertex vertex) {
  if (vertex is! BezierOVertex) return const [];
  return [
    if (vertex.north case final north?) north,
    if (vertex.east case final east?) east,
    if (vertex.south case final south?) south,
    if (vertex.west case final west?) west,
  ];
}

/// Builds a vertex at [position], reading one control point with
/// [readControlPoint] for each bit set in [presence], in north, east, south,
/// west order.
OVertex _buildVertex(
  OVertex position,
  int presence,
  OVertex Function() readControlPoint,
) {
  if (presence == 0) return position;

  final north = presence & _kNorth != 0 ? readControlPoint() : null;
  final east = presence & _kEast != 0 ? readControlPoint() : null;
  final south = presence & _kSouth != 0 ? readControlPoint() : null;
  final west = presence & _kWest != 0 ? readControlPoint() : null;

  return BezierOVertex(
    position.x,
    position.y,
    north: north,
    east: east,
    south: south,
    west: west,
  );
}
