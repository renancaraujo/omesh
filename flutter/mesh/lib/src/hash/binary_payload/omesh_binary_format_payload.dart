import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_list_v2_payload.dart';
import 'package:mesh/src/hash/binary_payload/omesh_rect_payload.dart';

/// The whole information contained on a omesh binary file
///
/// Spec version 1 holds exactly one mesh. Spec version 2 holds one or more.
typedef OMeshBinaryFormat = ({
  int specVersion,
  List<OMeshRect> meshes,
});

/// A [PayloadType] for [OMeshBinaryFormat]
///
/// Reading accepts every known spec version. Writing uses the spec version
/// of the given [OMeshBinaryFormat].
///
/// Reading spec version 2 reads every mesh and skips the optional data after
/// them.
class OMeshBinaryFormatPayloadType extends PayloadType<OMeshBinaryFormat> {
  /// Creates a [PayloadType] for [OMeshBinaryFormat].
  ///
  /// [compact] only affects writing spec version 2 and above, see
  /// [OMeshListV2PayloadType.compact].
  const OMeshBinaryFormatPayloadType({this.compact = false});

  /// The singleton lossless instance.
  static const OMeshBinaryFormatPayloadType instance =
      OMeshBinaryFormatPayloadType();

  /// Whether to quantize coordinates when writing spec version 2.
  final bool compact;

  @override
  OMeshBinaryFormat get(ByteReader reader, [Endian? endian]) {
    final specVersion = reader.uint8();

    final meshes = switch (specVersion) {
      1 => [OMeshRectPayloadType.instance.get(reader, endian)],
      2 => OMeshListV2PayloadType.lossless.get(reader, endian),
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
    switch (value.specVersion) {
      case 1:
        if (value.meshes.length != 1) {
          throw ArgumentError.value(
            value.meshes.length,
            'meshes',
            'the v1 binary format holds exactly one mesh, '
                'use OMeshBinaryFormatCodec.v2 instead',
          );
        }
        writer.uint8(value.specVersion);
        OMeshRectPayloadType.instance.set(writer, value.meshes.single, endian);
      case 2:
        writer.uint8(value.specVersion);
        OMeshListV2PayloadType(compact: compact)
            .set(writer, value.meshes, endian);
      default:
        throw ArgumentError.value(
          value.specVersion,
          'specVersion',
          "Unsupported O'Mesh binary format version",
        );
    }
  }
}
