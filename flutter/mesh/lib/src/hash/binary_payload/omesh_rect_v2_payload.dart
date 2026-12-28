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

/// Bit of the blend byte that is set when another mesh follows.
const int _kNextMeshFlag = 0x80;

/// The bits of the blend byte that hold the blend mode.
const int _kBlendModeMask = 0x7F;

/// The stored value of an opacity of 1. Opacity is stored as a byte, in steps
/// of 0.5%.
const int _kOpacityScale = 200;

const int _kNorth = 0x1;
const int _kEast = 0x2;
const int _kSouth = 0x4;
const int _kWest = 0x8;

/// The bits of a control point presence byte that hold its first vertex.
const int _kPresenceMask = 0x0F;

/// A mesh in the v2 binary format, and whether another mesh follows it.
typedef OMeshRectV2 = ({OMeshRect mesh, bool hasNext});

/// A [PayloadType] for the meshes of a gradient in the v2 binary format: each
/// one as an [OMeshRectV2PayloadType], bottom first.
class const OMeshRectListV2PayloadType(
  /// The [PayloadType] of each mesh.
  final OMeshRectV2PayloadType meshType,
) extends PayloadType<List<OMeshRect>> {
  /// Creates a [PayloadType] for the meshes of a gradient.
  this;

  @override
  List<OMeshRect> get(ByteReader reader, [Endian? endian]) {
    final meshes = <OMeshRect>[];
    bool hasNext;
    do {
      final value = meshType.get(reader, endian);
      meshes.add(value.mesh);
      hasNext = value.hasNext;
    } while (hasNext);
    return meshes;
  }

  @override
  void set(ByteWriter writer, List<OMeshRect> value, [Endian? endian]) {
    if (value.isEmpty) {
      throw ArgumentError.value(value, 'meshes', 'there is no mesh to write');
    }
    for (var i = 0; i < value.length; i++) {
      final hasNext = i + 1 < value.length;
      meshType.set(writer, (mesh: value[i], hasNext: hasNext), endian);
    }
  }
}

/// {@template omesh_rect_v2_payload_type}
/// A [PayloadType] for [OMeshRectV2] in the v2 binary format.
///
/// Coordinates are stored using the smallest exact fixed-width encoding out of
/// fixed16 (`int16 / 10000`), float32, and float64.
///
/// When [compact] is true, coordinates are quantized to fixed16 whenever every
/// coordinate fits in `[-3.2768, 3.2767]`, else float32 when every coordinate
/// is finite and fits in float32 without overflowing or underflowing a
/// non-zero value to zero. Otherwise it falls back to lossless encoding
/// (float32 when every coordinate is exact in float32, including `±Infinity`,
/// else float64). Colors are always stored losslessly.
///
/// [OMeshRect.opacity] is always rounded to steps of 0.5%.
/// {@endtemplate}
class const OMeshRectV2PayloadType({
  /// Whether to quantize coordinates to fixed16/float32 for shorter output.
  final bool compact = false,
}) extends PayloadType<OMeshRectV2> {
  /// {@macro omesh_rect_v2_payload_type}
  this;

  /// The instance that keeps coordinates exactly.
  static const OMeshRectV2PayloadType lossless = OMeshRectV2PayloadType();

  /// The compact (quantized) instance.
  static const OMeshRectV2PayloadType quantized = OMeshRectV2PayloadType(
    compact: true,
  );

  @override
  OMeshRectV2 get(ByteReader reader, [Endian? endian]) {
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
    final blendModeIndex = blendByte & _kBlendModeMask;
    if (blendModeIndex >= OMeshBlendMode.values.length) {
      throw FormatException('Unknown blend mode $blendModeIndex');
    }

    final opacity = reader.uint8() / _kOpacityScale;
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

    final paletteLength = count <= 0xFF
        ? reader.uint8()
        : reader.uint16(endian);
    if (paletteLength > count) {
      throw FormatException('Palette length $paletteLength out of range');
    }
    final palette = List<Color>.generate(
      paletteLength,
      (_) => ColorV2PayloadType.instance.get(reader, endian),
    );
    final colors = List<Color?>.generate(count, (_) {
      final index = paletteLength <= 0xFF
          ? reader.uint8()
          : reader.uint16(endian);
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

    final mesh = OMeshRect(
      width: width,
      height: height,
      vertices: vertices,
      colors: colors,
      colorSpace: OMeshColorSpace.values[colorSpaceIndex],
      smoothColors: flags & _kFlagSmoothColors != 0,
      fallbackColor: fallbackColor,
      backgroundColor: backgroundColor,
      blendMode: OMeshBlendMode.values[blendModeIndex],
      opacity: opacity,
    );
    return (mesh: mesh, hasNext: blendByte & _kNextMeshFlag != 0);
  }

  @override
  void set(ByteWriter writer, OMeshRectV2 data, [Endian? endian]) {
    final value = data.mesh;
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
      )
      ..uint8(value.blendMode.index | (data.hasNext ? _kNextMeshFlag : 0))
      ..uint8((opacity * _kOpacityScale).round());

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
    ?vertex.north,
    ?vertex.east,
    ?vertex.south,
    ?vertex.west,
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
