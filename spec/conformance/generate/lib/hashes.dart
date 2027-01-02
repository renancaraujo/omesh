import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mesh/hash.dart';
import 'package:omesh_conformance_generator/fixture_json.dart';

/// Hashes that a decoder must refuse, by id.
Map<String, String> badHashes() {
  final body = _binaryV2('hash_example').sublist(1);
  final v1 = _binaryV1('simple');
  // Where the parts of the example are in its body. The formal specification
  // lists them.
  const width = 0;
  const height = 1;
  const flags = 2;
  const blend = 3;
  const opacity = 4;
  const paletteLength = 27;
  const firstColor = 28;
  const firstIndex = 37;
  // Where the parts of a 3 by 3 v1 mesh without control points are.
  const paletteLengthV1 = 2 + 9 * 17;
  final firstIndexV1 = paletteLengthV1 + 1 + v1[paletteLengthV1] * 5;

  String changed(int index, List<int> bytes, {int? remove}) => _v2([
    ...body.take(index),
    ...bytes,
    ...body.skip(index + (remove ?? bytes.length)),
  ]);
  String changedV1(int index, int byte) => _v1([...v1]..[index] = byte);

  final deflated = _deflate(body);
  final valid = _envelope(0x82, body);
  assert(_text(valid).substring(3).length % 4 == 0, 'one more is left over');
  return {
    'empty': '',
    'prefix_only': 'OM:',
    'other_prefix': 'om:${_text(valid).substring(3)}',
    'not_base64': 'OM:gg!*AAAA',
    'one_character_left': '${_text(valid)}A',
    'too_short': _text([0x82, 0x01]),
    'checksum': _text([...valid]..last ^= 1),
    'deflate_cut': _text(
      _envelope(0xc2, deflated.sublist(0, deflated.length ~/ 2)),
    ),
    'deflate_damaged': _text(_envelope(0xc2, [0xff, ...deflated.skip(1)])),
    'version_0': _text(_envelope(0x80, body)),
    'version_1_in_envelope': _text(_envelope(0x81, v1.sublist(1))),
    'version_3': _text(_envelope(0x83, body)),
    'no_meshes': _v2([]),
    'next_mesh_missing': changed(blend, [body[blend] | 0x80]),
    'width_1': changed(width, [1]),
    'height_0': changed(height, [0]),
    'width_41': _v2([
      41, 2, 0x0b, 0, 200, // Oklab, smooth, fixed16, last, normal, opaque
      ...Uint8List(41 + 82 * 4 + 1 + 82), // Masks, vertices, palette, colors
    ]),
    'mesh_color_space': changed(flags, [body[flags] & ~7 | 4]),
    'coordinate_encoding': changed(flags, [body[flags] | 0xc0]),
    'blend_mode': changed(blend, [16]),
    'blend_mode_127': changed(blend, [127]),
    'opacity_201': changed(opacity, [201]),
    'opacity_255': changed(opacity, [255]),
    'palette_length': changed(
      paletteLength,
      [
        5,
        for (var i = 0; i < 5; i++) ...body.sublist(firstColor, firstColor + 4),
      ],
      remove: 10,
    ),
    'color_tag': changed(firstColor, [0x0b]),
    'color_encoding': changed(firstColor, [0x28]),
    'color_index': changed(firstIndex, [3]),
    'cut_short': _v2(body.sublist(0, body.length - 1)),
    'v1_checksum': _text(_zlib(v1)..last ^= 1),
    'v1_cut_short': _v1(v1.sublist(0, v1.length - 1)),
    'v1_version_0': changedV1(0, 0),
    'v1_version_3': changedV1(0, 3),
    'v1_width_1': changedV1(1, 0x13),
    'v1_height_1': changedV1(1, 0x31),
    'v1_mesh_color_space': changedV1(v1.length - 1, 0x90),
    'v1_color_tag': changedV1(paletteLengthV1 + 1, 3),
    'v1_color_index': changedV1(firstIndexV1, v1[paletteLengthV1] + 1),
  };
}

/// Valid hashes that the encoder does not write, by id, each with the id of
/// the stack it gives.
Map<String, ({String stack, String hash})> otherHashes() {
  final body = _binaryV2('hash_example').sublist(1);
  final simple = _binaryV2('simple').sublist(1);
  final v1 = _binaryV1('simple');
  // The mask of the last vertex, after the 5 bytes before the masks.
  const lastMask = 5 + 4;
  final hash = _v2(body);
  final short = _v2(simple);
  final symbols = getHashFromMeshes(meshesOf('complex'));
  assert(symbols.contains('-') && symbols.contains('_'), 'needs both');
  assert(short.substring(3).length % 4 != 0, 'needs padding');
  return {
    'plain_body': (stack: 'hash_example', hash: hash),
    'deflated_body': (
      stack: 'hash_example',
      hash: _text(_envelope(0xc2, _deflate(body))),
    ),
    'no_prefix': (stack: 'hash_example', hash: hash.substring(3)),
    'padded': (
      stack: 'simple',
      hash: 'OM:${base64Url.normalize(short.substring(3))}',
    ),
    'standard_alphabet': (
      stack: 'complex',
      hash: symbols.replaceAll('-', '+').replaceAll('_', '/'),
    ),
    'larger_encodings': (stack: 'hash_example', hash: _v2(_largerExample())),
    'extra_bytes': (stack: 'hash_example', hash: _v2([...body, 1, 2, 3])),
    'unused_mask': (
      stack: 'simple',
      hash: _v2([...simple]..[lastMask] |= 0xf0),
    ),
    'v1_extra_bytes': (stack: 'simple', hash: _v1([...v1, 1, 2, 3])),
    'v1_unused_bits': (
      stack: 'simple',
      hash: _v1(
        [...v1]
          ..[2 + 16] |=
              0xf0 // The mask of the first vertex.
          ..last |= 0x03,
      ),
    ),
  };
}

/// The body of the example with the largest encodings and with its palette in
/// another order, one of its colors twice.
List<int> _largerExample() {
  final bytes = BytesBuilder();
  void floats(List<double> values) {
    for (final value in values) {
      bytes.add(
        (ByteData(8)..setFloat64(0, value)).buffer.asUint8List(),
      );
    }
  }

  void color(List<double> channels) {
    bytes.addByte(4 << 3);
    floats(channels);
  }

  bytes.add([2, 2, 0xab, 0x02, 100, 0x80, 0x00]);
  floats([0, 0, 1, 0, 0.7, 0.1, 0, 1, 1, 1]);
  bytes.addByte(3);
  color([0, 0, 1, 128 / 255]);
  color([1, 0, 0, 1]);
  color([1, 0, 0, 1]);
  bytes.add([3, 0, 1, 2]);
  color([1, 1, 1, 1]);
  return bytes.toBytes();
}

Uint8List _binaryV2(String stack) =>
    OMeshBinaryFormatCodec.v2.encode(meshesOf(stack));

Uint8List _binaryV1(String stack) =>
    OMeshBinaryFormatCodec.v1.encode(meshesOf(stack));

String _v2(List<int> body) => _text(_envelope(0x82, body));

String _v1(List<int> binary) => _text(_zlib(binary));

String _text(List<int> bytes) =>
    'OM:${base64Url.encode(bytes).replaceAll('=', '')}';

List<int> _deflate(List<int> bytes) => ZLibCodec(raw: true).encode(bytes);

List<int> _zlib(List<int> bytes) => [...zlib.encode(bytes)];

/// [content] between its [header] and its CRC-16.
List<int> _envelope(int header, List<int> content) {
  final bytes = [header, ...content];
  var crc = 0xffff;
  for (final byte in bytes) {
    crc ^= byte << 8;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 0x8000 != 0 ? crc << 1 ^ 0x1021 : crc << 1) & 0xffff;
    }
  }
  return [...bytes, crc >> 8, crc & 0xff];
}
