import 'dart:convert';

import 'package:binarize/binarize.dart';
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_binary_format_payload.dart'
    show OMeshBinaryFormat, OMeshBinaryFormatPayloadType;

export 'package:mesh/src/hash/binary_payload/omesh_binary_format_payload.dart'
    show OMeshBinaryFormat, OMeshBinaryFormatPayloadType;

/// a [Codec] for the meshes of a gradient to/from binary format.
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
class const OMeshBinaryFormatCodec._({
  /// The spec version written by this codec.
  required final int specVersion,

  /// Whether this codec quantizes coordinates for shorter output.
  final bool compact = false,
}) extends Codec<List<OMeshRect>, Uint8List> {
  /// The original binary format.
  ///
  /// Holds a single mesh of up to 15 vertices in each dimension, without
  /// [OMeshRect.blendMode] or [OMeshRect.opacity], and stores sRGB and extended
  /// sRGB colors with 8 bits per component.
  ///
  /// Prefer [v2] unless the data must be read by versions of this package
  /// prior to the introduction of [v2].
  static const v1 = OMeshBinaryFormatCodec._(
    specVersion: 1,
  );

  /// A compact binary format.
  ///
  /// Holds one or more meshes of up to 255 vertices in each dimension, and
  /// preserves every coordinate and color exactly, including the color space of
  /// each color.
  ///
  /// [OMeshRect.opacity] is rounded to steps of 0.5%. A mesh with an opacity
  /// between two steps is not equal to itself after encoding and decoding.
  static const v2 = OMeshBinaryFormatCodec._(
    specVersion: 2,
  );

  /// A [v2] codec that rounds coordinates for shorter output.
  ///
  /// When every coordinate of a mesh is within `[-3.2768, 3.2767]`, they
  /// are all rounded to steps of `1 / 10000`. Otherwise, when every
  /// coordinate is finite and fits in float32 (without overflowing or
  /// underflowing a non-zero value to zero), they are all stored as float32.
  /// Otherwise it falls back to lossless encoding: float32 when every
  /// coordinate is exact in float32 (including `±Infinity`), or float64.
  /// Colors are kept exactly, and opacity is rounded as in [v2].
  ///
  /// This is lossy: a mesh with coordinates that need more precision than
  /// that is not equal to itself after encoding and decoding.
  static const v2Compact = OMeshBinaryFormatCodec._(
    specVersion: 2,
    compact: true,
  );

  @override
  Converter<Uint8List, List<OMeshRect>> get decoder =>
      _OMeshBinaryFormatDecoder();

  @override
  Converter<List<OMeshRect>, Uint8List> get encoder =>
      _OMeshBinaryFormatEncoder(
        specVersion: specVersion,
        compact: compact,
      );
}

class _OMeshBinaryFormatDecoder()
    extends Converter<Uint8List, List<OMeshRect>> {
  @override
  List<OMeshRect> convert(Uint8List input) {
    final reader = Payload.read(input);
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
}

class _OMeshBinaryFormatEncoder({
  required final int specVersion,
  required final bool compact,
}) extends Converter<List<OMeshRect>, Uint8List> {
  @override
  Uint8List convert(List<OMeshRect> input) {
    final format = (
      specVersion: specVersion,
      meshes: input,
    );

    final writer = Payload.write()
      ..set<OMeshBinaryFormat>(
        OMeshBinaryFormatPayloadType(compact: compact),
        format,
      );

    return binarize(writer);
  }
}
