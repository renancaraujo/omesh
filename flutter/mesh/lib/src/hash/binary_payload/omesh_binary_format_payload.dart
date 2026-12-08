import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_rect_payload.dart';
import 'package:mesh/src/hash/binary_payload/omesh_rect_v2_payload.dart';

/// The whole information contained on a omesh binary file
typedef OMeshBinaryFormat = ({
  int specVersion,
  OMeshRect mesh,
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

  @override
  OMeshBinaryFormat get(ByteReader reader, [Endian? endian]) {
    final specVersion = reader.uint8();

    final mesh = switch (specVersion) {
      1 => OMeshRectPayloadType.instance.get(reader, endian),
      2 => OMeshRectV2PayloadType.lossless.get(reader, endian),
      _ => throw FormatException(
          "Unsupported O'Mesh binary format version $specVersion",
        ),
    };
    return (
      specVersion: specVersion,
      mesh: mesh,
    );
  }

  @override
  void set(ByteWriter writer, OMeshBinaryFormat value, [Endian? endian]) {
    final meshPayloadType = switch (value.specVersion) {
      1 => OMeshRectPayloadType.instance,
      2 => compact
          ? OMeshRectV2PayloadType.quantized
          : OMeshRectV2PayloadType.lossless,
      _ => throw ArgumentError.value(
          value.specVersion,
          'specVersion',
          "Unsupported O'Mesh binary format version",
        ),
    };

    writer.uint8(value.specVersion);
    meshPayloadType.set(writer, value.mesh, endian);
  }
}
