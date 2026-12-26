import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_rect_payload.dart';
import 'package:mesh/src/hash/binary_payload/omesh_rect_v2_payload.dart';

/// The whole information contained on a omesh binary file
typedef OMeshBinaryFormat = ({
  int specVersion,
  List<OMeshRect> meshes,
});

/// A [PayloadType] for [OMeshBinaryFormat]
///
/// Reading accepts every known spec version. Writing uses the spec version
/// of the given [OMeshBinaryFormat].
class OMeshBinaryFormatPayloadType extends PayloadType<OMeshBinaryFormat> {
  /// Creates a [PayloadType] for [OMeshBinaryFormat].
  ///
  /// [compact] only affects writing spec version 2 and above, see
  /// [OMeshRectV2PayloadType.compact].
  const OMeshBinaryFormatPayloadType({this.compact = false});

  /// The singleton lossless instance.
  static const OMeshBinaryFormatPayloadType instance =
      OMeshBinaryFormatPayloadType();

  /// Whether to quantize coordinates when writing spec version 2.
  final bool compact;

  static const _v2 =
      OMeshRectListV2PayloadType(OMeshRectV2PayloadType.lossless);
  static const _v2Compact =
      OMeshRectListV2PayloadType(OMeshRectV2PayloadType.quantized);

  @override
  OMeshBinaryFormat get(ByteReader reader, [Endian? endian]) {
    final specVersion = reader.uint8();

    final meshes = switch (specVersion) {
      1 => [OMeshRectPayloadType.instance.get(reader, endian)],
      2 => _v2.get(reader, endian),
      _ => throw FormatException(
          "Unsupported O'Mesh binary format version $specVersion",
        ),
    };
    return (
      specVersion: specVersion,
      meshes: meshes,
    );
  }

  @override
  void set(ByteWriter writer, OMeshBinaryFormat value, [Endian? endian]) {
    writer.uint8(value.specVersion);
    switch (value.specVersion) {
      case 1:
        if (value.meshes.length != 1) {
          throw ArgumentError.value(
            value.meshes.length,
            'meshes',
            value.meshes.isEmpty
                ? 'there is no mesh to write'
                : 'the v1 binary format holds a single mesh, '
                    'use OMeshBinaryFormatCodec.v2 instead',
          );
        }
        OMeshRectPayloadType.instance.set(writer, value.meshes.single, endian);
      case 2:
        (compact ? _v2Compact : _v2).set(writer, value.meshes, endian);
      default:
        throw ArgumentError.value(
          value.specVersion,
          'specVersion',
          "Unsupported O'Mesh binary format version",
        );
    }
  }
}
