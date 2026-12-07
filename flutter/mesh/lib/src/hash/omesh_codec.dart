import 'dart:convert';

import 'package:binarize/binarize.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_binary_format_payload.dart'
    show OMeshBinaryFormat, OMeshBinaryFormatPayloadType;

export 'package:mesh/src/hash/binary_payload/omesh_binary_format_payload.dart'
    show OMeshBinaryFormat, OMeshBinaryFormatPayloadType;

/// a [Codec] for [OMeshRect] to/from binary format.
///
/// This codec is used to encode and decode the mesh data in a binary format
/// that can be used to store the mesh data in a file or send it over the
/// network.
/// The binary format is a compact representation of the mesh data that
/// can be easily serialized and deserialized.
///
/// The binary format is defined by the [OMeshBinaryFormatPayloadType]
/// and is used to encode and decode the mesh data.
///
/// The codecs differ only on how they encode. Every codec decodes every
/// known spec version, so data encoded by [v1], [v2] or [v2Compact] can be
/// decoded by any of them.
class OMeshBinaryFormatCodec extends Codec<OMeshRect, Uint8List> {
  const OMeshBinaryFormatCodec._({
    required this.specVersion,
    this.compact = false,
  });

  /// The original binary format.
  ///
  /// Only supports meshes up to 15 vertices in each dimension, and stores
  /// sRGB and extended sRGB colors with 8 bits per component.
  ///
  /// Prefer [v2] unless the data must be read by versions of this package
  /// prior to the introduction of [v2].
  static const v1 = OMeshBinaryFormatCodec._(
    specVersion: 1,
  );

  /// A compact and lossless binary format.
  ///
  /// Supports meshes up to 255 vertices in each dimension and preserves
  /// every coordinate and color exactly, including the color space of each
  /// color.
  ///
  /// Holds one or more meshes, see [encodeMeshes] and [decodeMeshes].
  static const v2 = OMeshBinaryFormatCodec._(
    specVersion: 2,
  );

  /// A [v2] codec that rounds coordinates for shorter output.
  ///
  /// When every coordinate of the mesh is within `[-3.2768, 3.2767]`, they
  /// are all rounded to steps of `1 / 10000`. Otherwise they are all stored
  /// as float32, or as float64 when one of them is not finite or does not
  /// fit in a float32. Colors are kept exactly.
  ///
  /// This is lossy: a mesh with coordinates that need more precision than
  /// that is not equal to itself after encoding and decoding.
  static const v2Compact = OMeshBinaryFormatCodec._(
    specVersion: 2,
    compact: true,
  );

  /// The spec version written by this codec.
  final int specVersion;

  /// Whether this codec quantizes coordinates for shorter output.
  final bool compact;

  /// Encodes [meshes], in the given order, into a single piece of data.
  ///
  /// Throws an [ArgumentError] when [meshes] is empty, or when this codec is
  /// [v1] and there is more than one mesh.
  Uint8List encodeMeshes(List<OMeshRect> meshes) {
    final format = (
      specVersion: specVersion,
      meshes: meshes,
    );

    final writer = Payload.write()
      ..set<OMeshBinaryFormat>(
        OMeshBinaryFormatPayloadType(compact: compact),
        format,
      );

    return binarize(writer);
  }

  /// Decodes every mesh in [data], in the order they were encoded.
  ///
  /// Data of spec version 1 always holds one mesh.
  ///
  /// Throws a [FormatException] when [data] is truncated or invalid.
  List<OMeshRect> decodeMeshes(Uint8List data) {
    final reader = Payload.read(data);
    try {
      final format = reader.get(OMeshBinaryFormatPayloadType.instance);
      return format.meshes;
      // Reading past the end of the data throws a different error on each
      // platform, each of them an ArgumentError.
      // ignore: avoid_catching_errors
    } on ArgumentError catch (error) {
      throw FormatException("O'Mesh data is truncated or invalid: $error");
    }
  }

  @override
  Converter<Uint8List, OMeshRect> get decoder =>
      _OMeshBinaryFormatDecoder(this);

  @override
  Converter<OMeshRect, Uint8List> get encoder =>
      _OMeshBinaryFormatEncoder(this);
}

class _OMeshBinaryFormatDecoder extends Converter<Uint8List, OMeshRect> {
  _OMeshBinaryFormatDecoder(this.codec);

  final OMeshBinaryFormatCodec codec;

  @override
  OMeshRect convert(Uint8List input) {
    final meshes = codec.decodeMeshes(input);
    if (meshes.length != 1) {
      throw FormatException(
        "O'Mesh data has ${meshes.length} meshes, expected one",
      );
    }
    return meshes.single;
  }
}

class _OMeshBinaryFormatEncoder extends Converter<OMeshRect, Uint8List> {
  _OMeshBinaryFormatEncoder(this.codec);

  final OMeshBinaryFormatCodec codec;

  @override
  Uint8List convert(OMeshRect input) => codec.encodeMeshes([input]);
}
