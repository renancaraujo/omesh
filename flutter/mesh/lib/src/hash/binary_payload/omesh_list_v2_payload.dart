import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_rect_v2_payload.dart';

/// The first byte of the optional data that can follow the meshes.
const _kOptionalDataMarker = 0;

/// {@template omesh_list_v2_payload_type}
/// A [PayloadType] for the meshes of the v2 binary format.
///
/// The meshes are stored one after the other. The type of a mesh is told by
/// its first byte, which for a rectangular mesh is its width.
///
/// After the last mesh comes the end of the data or the optional data, which
/// goes up to the end of the data. Reading skips the optional data and
/// writing does not write any.
/// {@endtemplate}
class OMeshListV2PayloadType extends PayloadType<List<OMeshRect>> {
  /// {@macro omesh_list_v2_payload_type}
  const OMeshListV2PayloadType({this.compact = false});

  /// The lossless instance.
  static const OMeshListV2PayloadType lossless = OMeshListV2PayloadType();

  /// The compact (quantized) instance.
  static const OMeshListV2PayloadType quantized =
      OMeshListV2PayloadType(compact: true);

  /// Whether to quantize the coordinates of each mesh, see
  /// [OMeshRectV2PayloadType.compact].
  final bool compact;

  OMeshRectV2PayloadType get _rect => compact
      ? OMeshRectV2PayloadType.quantized
      : OMeshRectV2PayloadType.lossless;

  @override
  List<OMeshRect> get(ByteReader reader, [Endian? endian]) {
    final meshes = [_getMesh(reader, reader.uint8(), endian)];
    while (reader.isNotDone) {
      final firstByte = reader.uint8();
      if (firstByte == _kOptionalDataMarker) {
        reader.skip(reader.remainingBytes);
        break;
      }
      meshes.add(_getMesh(reader, firstByte, endian));
    }
    return meshes;
  }

  /// Reads the mesh that starts with [firstByte], which was already read.
  OMeshRect _getMesh(ByteReader reader, int firstByte, Endian? endian) {
    if (!OMeshRectV2PayloadType.isFirstByte(firstByte)) {
      throw FormatException('Unknown mesh type $firstByte');
    }
    return _rect.getAfterWidth(reader, firstByte, endian);
  }

  @override
  void set(ByteWriter writer, List<OMeshRect> value, [Endian? endian]) {
    if (value.isEmpty) {
      throw ArgumentError.value(value, 'meshes', 'must not be empty');
    }
    for (final mesh in value) {
      _rect.set(writer, mesh, endian);
    }
  }
}
