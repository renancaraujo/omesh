import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_rect_v2_payload.dart';

/// The type of a rectangular mesh.
const _kRectangularMeshType = 0;

// The byte that ends the meshes when there is data after them.
const _kOptionalDataMarker = 255;

/// {@template omesh_list_v2_payload_type}
/// A [PayloadType] for the meshes of the v2 binary format.
///
/// The meshes are stored one after the other, each after a byte with its
/// type.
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
      final type = reader.uint8();
      if (type == _kOptionalDataMarker) {
        reader.skip(reader.remainingBytes);
        break;
      }
      meshes.add(_getMesh(reader, type, endian));
    }
    return meshes;
  }

  /// Reads the mesh that follows its [type].
  OMeshRect _getMesh(ByteReader reader, int type, Endian? endian) {
    if (type != _kRectangularMeshType) {
      throw FormatException('Unknown mesh type $type');
    }
    return _rect.get(reader, endian);
  }

  @override
  void set(ByteWriter writer, List<OMeshRect> value, [Endian? endian]) {
    if (value.isEmpty) {
      throw ArgumentError.value(value, 'meshes', 'must not be empty');
    }
    for (final mesh in value) {
      writer.uint8(_kRectangularMeshType);
      _rect.set(writer, mesh, endian);
    }
  }
}
