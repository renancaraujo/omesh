import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/hash.dart';
import 'package:mesh/mesh.dart';

typedef _Fixture = ({
  String name,
  OMeshRect mesh,
  String v1Hash,
  String v2Hash,
});

final _verySimpleOMesh = OMeshRect(
  width: 2,
  height: 2,
  colorSpace: OMeshColorSpace.lab,
  vertices: [
    (0.0, 0.0).v, (1.0, 0.0).v, // Row 1
    (0.0, 1.0).v, (1.0, 1.0).v, // Row 2
  ],
  colors: const [
    null, Color(0xff4693a9), // Row 1
    null, Color(0xff4693a9), // Row 2
  ],
);

final _simpleOMesh = OMeshRect(
  width: 3,
  height: 3,
  colorSpace: OMeshColorSpace.lab,
  vertices: [
    (0.00, -0.08).v,
    (0.58, -0.05).v,
    (1.36, 0.04).v, // Row 1

    (0.00, 0.31).v,
    (0.44, 0.63).v,
    (1.11, 0.4).v, // Row 2

    (0.0, 1.01).v,
    (1.0, 1.0).v,
    (1.0, 0.73).v, // Row 3
  ],
  colors: const [
    Color(0xffa52b68),
    Color(0xff4693a9),
    Color(0xff4693a9), // Row 1

    Color(0xffa52ba0),
    Color(0xffe8dad4),
    Color(0xff4693a9), // Row 2

    Color(0xff9715a9),
    Color(0xff4693a9),
    Color(0xff4693a9), // Row 3
  ],
);

final _customOMesh = OMeshRect(
  width: 5,
  height: 4,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: const Color(0xff0e0e0e),
  vertices: [
    (-0.07, -0.04).v, (0.27, -0.07).v, (0.52, -0.08).v, (0.79, -0.07).v,
    (1.08, -0.08).v, // Row 1
    (-0.02, 0.41).v.bezier(
      north: (-0.03, 0.3).v,
      east: (0.15, 0.43).v,
    ),
    (0.52, 0.48).v.bezier(
      north: (0.54, 0.26).v,
      west: (0.38, 0.39).v,
    ),
    (0.57, 0.6).v.bezier(
      north: (0.66, 0.42).v,
      east: (0.69, 0.65).v,
      west: (0.52, 0.56).v,
    ),
    (0.75, 0.33).v.bezier(
      south: (0.8, 0.53).v,
    ),
    (1, 0.33).v, // Row 2
    (0, 0.67).v,
    (0.4, 0.6).v.bezier(
      south: (0.29, 0.62).v,
    ),
    (0.51, 0.71).v,
    (0.75, 0.67).v,
    (1, 0.67).v, // Row 3
    (-0.15, 1.09).v, (0.23, 1.08).v, (0.5, 1.1).v, (0.77, 1.14).v,
    (1.06, 1.06).v, // Row 4
  ],
  colors: const [
    Color(0xffc1aaa2), Color(0xffff0018), Color(0xffff0053),
    Color(0xffffb266), Color(0xffd3ff60), // Row 1
    Color(0xffff0053), Color(0xffff0053), Color(0xffff70c8),
    Color(0xffff0053), Color(0xffff0053), // Row 2
    Color(0xffff0053), Color(0xffff70c8), Color(0xffff0053),
    Color(0xffff0053), Color(0xffff0053), // Row 3
    Color(0xff9883a9), Color.fromARGB(255, 34, 16, 16), Color(0xffde9a9a),
    Color(0xffde9a9a), Color(0xffde9a9a), // Row 4
  ],
);

final _complexOMesh = OMeshRect(
  width: 5,
  height: 5,
  colorSpace: OMeshColorSpace.lab,
  fallbackColor: const Color(0xffade3fa),
  backgroundColor: const Color(0xffcae3ec),
  vertices: [
    (-0.06, -0.01).v,
    (0.24, -0.07).v,
    (0.51, -0.11).v,
    (0.74, -0.05).v,
    (1.03, -0.02).v, // Row 1

    (-0.04, 0.34).v,
    (0.25, 0.29).v,
    (0.51, 0.17).v,
    (0.75, 0.25).v,
    (1.03, 0.27).v, // Row 2

    (-0.05, 0.44).v,
    (0.15, 0.61).v.bezier(
      east: (0.25, 0.57).v,
      west: (0.05, 0.65).v,
    ),
    (0.48, 0.44).v.bezier(
      east: (0.66, 0.43).v,
      west: (0.3, 0.47).v,
    ),
    (0.81, 0.51).v.bezier(
      east: (0.89, 0.51).v,
      west: (0.68, 0.48).v,
    ),
    (1.03, 0.4).v, // Row 3

    (-0.06, 0.67).v,
    (0.15, 0.65).v.bezier(
      east: (0.25, 0.61).v,
      west: (0.07, 0.68).v,
    ),
    (0.48, 0.54).v.bezier(
      east: (0.69, 0.55).v,
      west: (0.28, 0.56).v,
    ),
    (0.92, 0.67).v.bezier(
      north: (0.92, 0.6).v,
    ),
    (1.03, 0.7).v, // Row 4

    (-0.03, 1.04).v,
    (0.35, 1.02).v,
    (0.65, 1.06).v,
    (0.93, 1.02).v,
    (1.07, 1.03).v, // Row 5
  ],
  colors: const [
    null,
    null,
    null,
    null,
    null, // Row 1

    Color(0xffeef8ff),
    Color(0xffd5ebff),
    Color(0xffedf5ff),
    Color(0xffedf5ff),
    Color(0xffedf5ff), // Row 2

    Color(0x73efe8ff),
    Color(0x73efe8ff),
    Color(0x54efe8ff),
    Color(0x73efe8ff),
    Color(0x73efe8ff), // Row 3

    Color(0xff003e48),
    Color(0xff00495b),
    Color(0xff004e5b),
    Color(0xff004e5b),
    Color(0xff004e5b), // Row 4

    Color(0xf7010c0c),
    Color(0xf7011515),
    Color(0xf7011e1e),
    Color(0xf7013131),
    Color(0xff025352), // Row 5
  ],
);

const _displayP3Color = Color.from(
  alpha: 1,
  red: 0.4,
  green: 0.59,
  blue: 0.65,
  colorSpace: ColorSpace.displayP3,
);

final _colorSpacesOMesh = OMeshRect(
  width: 3,
  height: 3,
  colorSpace: OMeshColorSpace.xyY,
  fallbackColor: const Color(0xff0e0e0e),
  vertices: [
    (0.00, -0.08).v,
    (0.58, -0.05).v,
    (1.36, 0.04).v, // Row 1

    (0.00, 0.31).v,
    (0.44, 0.63).v,
    (1.11, 0.4).v, // Row 2

    (0.0, 1.01).v,
    (1.0, 1.0).v,
    (1.0, 0.73).v, // Row 3
  ],
  colors: const [
    Color(0xffa52b68),
    _displayP3Color,
    Color(0xff4693a9), // Row 1

    Color(0xffa52ba0),
    null,
    _displayP3Color, // Row 2

    Color(0xff9715a9),
    null,
    _displayP3Color, // Row 3
  ],
);

final List<_Fixture> _fixtures = [
  (
    name: 'a very simple mesh',
    mesh: _verySimpleOMesh,
    v1Hash: 'OM:eAFjVGJAB_YfMITQJGAMuAAjg9vklf-BFKMBAMdnB5Q',
    v2Hash: 'OM:wmNi4mQ4wQAG6gIQEgQZOdwmr2RgZGAEAEcc',
  ),
  (
    name: 'a simple mesh',
    mesh: _simpleOMesh,
    v1Hash: '''
OM:eAFjNGaAgv1bqh66rxOpZrB_1B-j8fVQ__6VM0FgFoM9kAMUOWy_BKoCBuwvX-eyLVh8ncH-DkhDjKb9EwjNYP8RquUm1Ay4lg8wFR9gAgyoDPvnYNtjGFgZlmpn_Gdwm7zyP5C14D_Di1tX_jNMF135n5GJiZmFiZWJyQAAOTlFhA''',
    v2Hash: '''
OM:wmNm5mQ4wQABfx6IrfjHY6rAOIGBgUdG0EBijnYM_wIGBvUSdQEQlGlh5ViqncHhNnklkF7A8eLWFY7poisZmZiYWZhYmZgAlCM''',
  ),
  (
    name: 'a custom mesh',
    mesh: _customOMesh,
    v1Hash: '''
OM:eAFdUS1Mw0AUfqPlp5A0ExMoSFB49PJJsAMEAoFCFzskmcYgoALBZkCQQBBzDWAQLGEsZGMkS8vYwjLESgL2uOu7a8Je0nsv776fd6-ZzeBqWFqoFr6CSjFavcztE-oyFaM1c0EIy83ZvFcJbgxiMI6IdcMggiMu0M57imwFp9WCAqOxkgTudX5TCsOS8UCHcQ4ilsSTvmgl_XW0fu4Ot5d_8c7K6LLQHHqJ0CLazEQ_l8yAj0cVtdQh4qHxSUnghXk2BicqfITaYfQfQCbQS5z3CK-aoWew8SyJko2usio3Eeqh-_wqSk1TidFYIzCLiQ2ixoXZsfwdmhKzuxTVL_vmlUhR8wLO5NDtxZkgQfPq2JDH9a6ghtiRlfcg6PjgXNBSNiuo4_siM2HZk5Y1ZfE3PeM4zha5riv-ADA18mc''',
    v2Hash: '''
OM:ggUEGgDIAAAwuQRAAAAAAP1E_nAKjP1EFFD84B7c_UQqMPzg_zgQBP7UC7gF3BDMFFASwBUYCigO2A88FkQXcBnIEGga9BlkFFAV4B1MDOQfQBS0JxAM5AAAGiwPoBdwC1QYOBPsG7wdTBosJxAaLPokKpQI_CowE4gq-B4ULIgpaCloCQjBqqII_wAYCP8AUwj_smYI0_9gCP9wyAiYg6kIIhAQCN6amgECAwQFAwMGAwMDBgMDAwcICQkJCA4ODl2C''',
  ),
  (
    name: 'a complex mesh',
    mesh: _complexOMesh,
    v1Hash: '''
OM:eAFlkD9MwlAQxq9QFStssOKKI3EVbwQXE1AnnZ0xbrrKzOKig4ssDpK4MZg0gbgYNaJBYzTEWosYQHFAjEt9f-49Bm_4aMvdd7_7jBW7XMl2CvGKvbPlpMvRbcAr-nDCNdsFfBbvOfs0MagW12YA38pR3mwf7fHaB-zLWXuXPOySfMAGG0gMaoDXIApv-Hu1qE3xTHW0qYM6tSnW03xdBtQ6fFIctVlR6HLQTsHSW15S-cN7K4Vq4vWC1yU25WnKwUJPDE7jo3TAW3JsigOj-C4zULQWdglK4XsSXzsr6AeKRsWLniDaGEET0wiarkDK_Z-1I3OwsEVwDl1XpwGHfntylVpp6A8urVaQrXVRYB8oet6XLwHeyX-wL88EnWCfB5f4BuwRne74oijJHCLw8eP70Ogw6Q2YfLb9TS7LAPMZH2BhlckiEyMcHoIRizGJx5kkk0MILOV8EYsRCAaDpjlmmuMToVBo0poKR-bg2P314dzt-n8jFURH''',
    v2Hash: '''
OM:wmNltWQ4wQACC1YxrGIE0n9X_J_DmfDXRfjN7y0yL_7xaNj8t_hXwOvBeYQ7RPgN2xJZH84jGjZcPf94BA1Y74hf4Twi5sL4RTJF6ICggeQJgTPcO4Ri5JcIv1E6IvxGaoLQAQ0b_gV_V0jpsN6RTOE8In6FaQ9IVFRC6otoDdcH0QfKH6R0lD-IF2jYSEf8u6KxgHeN-g3JFM0MlRD1G5pnNGx4Od79-M9x9fV_jrdf_zO8f_G_GESEcDDYeXAweEZzMPhFMzDy8HxnYBQVBRJyckDC0PA7B1NwENhfjEzMzMwsLKwsLGzsHBwcnFzcPLwcax__4jj1-A0AyjY''',
  ),
  (
    name: 'a mesh with colors with different color spaces',
    mesh: _colorSpacesOMesh,
    v1Hash: '''
OM:eAFjNGaAgv1bqh66rxOpZrB_1B-j8fVQ__6VM0FgFoM9kAMUOWy_BKoCBuwvX-eyLVh8ncH-DkhDjKb9EwjNYP8RquUm1Ay4lg8wFR9gAgyoDPvnYNtjGFgZlmpn_GeCGWH_CGR51UP7J2dA4Cxco9vklf-BShf8Z5guuvI_IxMzCwMTKwNTBAMfH99_AKdAU24''',
    v2Hash: '''
OM:wmNmlmI4wQABfx6IrfjHY6rAOIGBgUdG0EBijnYM_wIGBvUSdQEQlGlh5ViqnSHEv0CcRzJFXYDDbfJKoMACjumiKxmZmFkYmFgZmDj4-PgA53k''',
  ),
];

/// A regular [width] x [height] mesh with coordinates offset by [offset]
/// and a different color on every vertex.
OMeshRect _grid(
  int width,
  int height, {
  double Function(int index)? offset,
  List<Color?>? colors,
  OMeshColorSpace colorSpace = OMeshColorSpace.lab,
}) {
  final count = width * height;
  return OMeshRect(
    width: width,
    height: height,
    colorSpace: colorSpace,
    vertices: [
      for (var i = 0; i < count; i++)
        (
          (i % width) / (width - 1) + (offset?.call(i) ?? 0),
          (i ~/ width) / (height - 1) - (offset?.call(i) ?? 0),
        ).v,
    ],
    colors:
        colors ??
        [
          for (var i = 0; i < count; i++)
            Color(0xff000000 | (i * 0x9e3779) & 0xffffff),
        ],
  );
}

/// A mesh with any [opacity], as the asserts of [OMeshRect] let through in a
/// release build.
class _OpacityOMesh(@override final double opacity)
    extends Fake
    implements OMeshRect {
  final OMeshRect _mesh = _grid(2, 2);

  @override
  int get width => _mesh.width;

  @override
  int get height => _mesh.height;

  @override
  List<OVertex> get vertices => _mesh.vertices;

  @override
  List<Color?> get colors => _mesh.colors;

  @override
  OMeshColorSpace get colorSpace => _mesh.colorSpace;

  @override
  bool get smoothColors => _mesh.smoothColors;

  @override
  Color? get fallbackColor => _mesh.fallbackColor;

  @override
  Color? get backgroundColor => _mesh.backgroundColor;

  @override
  OMeshBlendMode get blendMode => _mesh.blendMode;
}

/// The hash of a single [mesh].
String _hashOf(
  OMeshRect mesh, {
  OMeshBinaryFormatCodec codec = OMeshBinaryFormatCodec.v2,
}) {
  return getHashFromMeshes([mesh], codec: codec);
}

/// The only mesh of [hash].
OMeshRect _meshOf(String hash) => getMeshesFromHash(hash).single;

/// The data of a single mesh.
extension on OMeshBinaryFormatCodec {
  Uint8List encodeMesh(OMeshRect mesh) => encode([mesh]);

  OMeshRect decodeMesh(Uint8List data) => decode(data).single;
}

OMeshRect _roundTrip(OMeshRect mesh, OMeshBinaryFormatCodec codec) {
  return codec.decodeMesh(codec.encodeMesh(mesh));
}

/// Applies [change] to the bytes encoded in [hash].
String _mapHashBytes(String hash, Uint8List Function(Uint8List) change) {
  final bytes = base64Url.decode(base64Url.normalize(hash.substring(3)));
  final changed = base64Url.encode(change(bytes)).replaceAll('=', '');
  return 'OM:$changed';
}

/// [hash] with every bit of its last byte flipped, which is part of the
/// checksum of a zlib stream.
String _corruptLastByte(String hash) {
  return _mapHashBytes(hash, (bytes) => bytes..last ^= 0xFF);
}

/// A large mesh with irregular coordinates, built only out of operations
/// that are exact on every platform.
OMeshRect _largeMesh(int size) {
  return _grid(size, size, offset: (i) => ((i * 37) % 101 - 50) / 1000);
}

/// A short digest of [hash] that is the same on every platform, to pin
/// long hashes.
int _digest(String hash) {
  var digest = 0;
  for (final unit in hash.codeUnits) {
    digest = (digest * 31 + unit) % 1000000007;
  }
  return digest;
}

/// [hash] without the last 4 bytes, the checksum of a zlib stream.
String _truncate(String hash) {
  return _mapHashBytes(
    hash,
    (bytes) => Uint8List.sublistView(bytes, 0, bytes.length - 4),
  );
}

/// [hash] without the byte in the middle of its compressed data.
String _removeMiddleByte(String hash) {
  return _mapHashBytes(hash, (bytes) {
    final middle = bytes.length ~/ 2;
    return Uint8List.fromList([
      ...bytes.take(middle),
      ...bytes.skip(middle + 1),
    ]);
  });
}

/// The neighbor of a positive [value] one unit in the last place above it.
double _nextUp(double value) {
  final data = ByteData(8)..setFloat64(0, value);
  data.setUint32(4, data.getUint32(4) + 1);
  return data.getFloat64(0);
}

/// The v2 data of a regular 2x2 mesh without colors, which is short enough
/// to be listed byte by byte and to build invalid data from.
Uint8List _plainV2Data() {
  return OMeshBinaryFormatCodec.v2.encodeMesh(
    _grid(2, 2, colors: List.filled(4, null)),
  );
}

/// The CRC-16/CCITT-FALSE of [bytes], one bit at a time.
int _crc16(List<int> bytes) {
  var crc = 0xFFFF;
  for (final byte in bytes) {
    for (var bit = 7; bit >= 0; bit--) {
      final feedback = ((crc >> 15) & 1) ^ ((byte >> bit) & 1);
      crc = (crc << 1) & 0xFFFF;
      if (feedback == 1) crc ^= 0x1021;
    }
  }
  return crc;
}

/// The bytes encoded in [hash].
Uint8List _hashBytes(String hash) {
  return base64Url.decode(base64Url.normalize(hash.substring(3)));
}

/// A v2 hash of [bytes], the header and the content, with its checksum.
String _v2Hash(List<int> bytes) {
  final crc = _crc16(bytes);
  final encoded = base64Url.encode([...bytes, crc >> 8, crc & 0xFF]);
  return 'OM:${encoded.replaceAll('=', '')}';
}

/// The mesh [hash] decodes to, or null when it throws a [FormatException].
/// Any other error is not caught.
OMeshRect? _tryDecode(String hash) {
  try {
    return _meshOf(hash);
  } on FormatException {
    return null;
  }
}

const _kBase64UrlAlphabet =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';

void main() {
  group('v1 hashes', () {
    for (final fixture in _fixtures) {
      test('of ${fixture.name} are generated by the v1 codec', () {
        expect(
          _hashOf(fixture.mesh, codec: OMeshBinaryFormatCodec.v1),
          fixture.v1Hash,
        );
      });

      test('of ${fixture.name} still decode', () {
        expect(_meshOf(fixture.v1Hash), fixture.mesh);
      });
    }

    test('of large meshes are the same on every platform', () {
      final mesh = _largeMesh(15);
      final hash = _hashOf(mesh, codec: OMeshBinaryFormatCodec.v1);

      expect((hash.length, _digest(hash)), (5117, 532470858));
      expect(_meshOf(hash), mesh);
    });

    test('of meshes that compress well are the same on every platform', () {
      const pinned = {
        4: (97, 671319480),
        10: (402, 497707824),
        15: (797, 271513937),
      };

      for (final MapEntry(key: size, value: expected) in pinned.entries) {
        final mesh = _grid(
          size,
          size,
          colors: List.filled(size * size, const Color(0xff4693a9)),
        );
        final hash = _hashOf(mesh, codec: OMeshBinaryFormatCodec.v1);

        expect((hash.length, _digest(hash)), expected, reason: 'size $size');
        expect(_meshOf(hash), mesh);
      }
    });

    test('throw a FormatException when corrupted', () {
      for (final fixture in _fixtures) {
        final hash = fixture.v1Hash;

        expect(
          () => _meshOf(_corruptLastByte(hash)),
          throwsFormatException,
        );
        expect(
          () => _meshOf(_truncate(hash)),
          throwsFormatException,
        );
        expect(
          () => _meshOf(_removeMiddleByte(hash)),
          throwsFormatException,
        );
      }
    });
  });

  group('v2 hashes', () {
    for (final fixture in _fixtures) {
      test('encodes and decodes ${fixture.name}', () {
        final hash = _hashOf(fixture.mesh);

        expect(hash, fixture.v2Hash);
        expect(_meshOf(hash), fixture.mesh);
      });

      test('of ${fixture.name} are shorter than v1 hashes', () {
        expect(
          _hashOf(fixture.mesh).length,
          lessThan(fixture.v1Hash.length),
        );
      });
    }

    test('of large meshes are the same on every platform', () {
      final mesh = _largeMesh(40);
      final hash = _hashOf(mesh);

      expect((hash.length, _digest(hash)), (33253, 513032023));
      expect(_meshOf(hash), mesh);
    });

    test('of large fixed16 meshes are the same on every platform', () {
      const size = kMaxOMeshRectDimension;
      final mesh = _grid(size, size).copyWith(
        vertices: [
          for (var i = 0; i < size * size; i++)
            (
              (i % size * 25 + (i * 37) % 11 - 5) / 1000,
              (i ~/ size * 25 - (i * 53) % 13 + 6) / 1000,
            ).v,
        ],
      );
      final hash = _hashOf(mesh);

      // Coordinate encoding bits 6-7 == 0 (fixed16).
      expect(OMeshBinaryFormatCodec.v2.encodeMesh(mesh)[3] >> 6, 0);
      expect((hash.length, _digest(hash)), (19467, 668851999));
      expect(_meshOf(hash), mesh);
    });

    test('of meshes that compress well are the same on every platform', () {
      final mesh = _grid(
        15,
        15,
        colors: List.filled(15 * 15, const Color(0xff4693a9)),
      );
      final hash = _hashOf(mesh);

      expect((hash.length, _digest(hash)), (725, 759800265));
      expect(_meshOf(hash), mesh);
    });

    test('are not compressed when that would not make them shorter', () {
      final mesh = OMeshRect(
        width: 2,
        height: 2,
        vertices: [
          (0.1234, -0.5678).v,
          (1.2345, -0.4321).v,
          (-0.3456, 1.1111).v,
          (0.9876, 0.8765).v,
        ],
        colors: const [
          Color(0xff13579b),
          Color(0xff2468ac),
          Color(0xff3579bd),
          Color(0xff468ace),
        ],
      );

      final hash = _hashOf(mesh);
      // Header byte has envelope bit set, deflated bit clear, spec version 2.
      expect(_hashBytes(hash).first, 0x80 | 2);
      expect(_meshOf(hash), mesh);
    });

    test('end with the CRC-16 of the bytes before it', () {
      expect(_crc16(ascii.encode('123456789')), 0x29B1);

      for (final fixture in _fixtures) {
        final bytes = _hashBytes(fixture.v2Hash);
        final end = bytes.length - 2;

        expect(
          bytes[end] << 8 | bytes[end + 1],
          _crc16(bytes.sublist(0, end)),
          reason: fixture.name,
        );
      }
    });

    test('throw a FormatException for any mistyped character', () {
      for (final fixture in _fixtures) {
        final hash = fixture.v2Hash;

        for (var i = 3; i < hash.length; i++) {
          for (final character in _kBase64UrlAlphabet.split('')) {
            if (character == hash[i]) continue;
            final decoded = _tryDecode(hash.replaceRange(i, i + 1, character));

            expect(
              decoded,
              i == hash.length - 1 ? anyOf(isNull, fixture.mesh) : isNull,
              reason: '${fixture.name}, $character at $i',
            );
          }
        }
      }
    });

    test('throw a FormatException for any two swapped characters', () {
      for (final fixture in _fixtures) {
        final hash = fixture.v2Hash;

        for (var i = 3; i < hash.length - 1; i++) {
          if (hash[i] == hash[i + 1]) continue;
          final swapped = hash.replaceRange(
            i,
            i + 2,
            '${hash[i + 1]}${hash[i]}',
          );

          expect(_tryDecode(swapped), isNull, reason: '${fixture.name}, $i');
        }
      }
    });

    test('throw a FormatException when cut short', () {
      for (final fixture in _fixtures) {
        final hash = fixture.v2Hash;

        for (var length = 3; length < hash.length; length++) {
          expect(
            _tryDecode(hash.substring(0, length)),
            isNull,
            reason: '${fixture.name}, $length characters',
          );
        }
      }
    });

    test('throw a FormatException when empty', () {
      for (final hash in ['', 'OM:']) {
        expect(
          () => _meshOf(hash),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              "O'Mesh hash is empty",
            ),
          ),
        );
      }
    });

    test('throw a FormatException on a part of the prefix', () {
      for (final hash in ['O', 'OM', ':']) {
        expect(() => _meshOf(hash), throwsFormatException);
      }
    });

    test('throw a FormatException when too short for a checksum', () {
      for (final hash in ['OM:gg', 'OM:ggI', 'OM:__8']) {
        expect(
          () => _meshOf(hash),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              "O'Mesh hash is too short",
            ),
          ),
          reason: hash,
        );
      }
    });

    test('throw a FormatException when the content is cut short', () {
      final content = _plainV2Data().sublist(1);

      expect(
        _meshOf(_v2Hash([0x80 | 2, ...content])),
        _grid(2, 2, colors: List.filled(4, null)),
      );
      for (var length = 0; length < content.length; length++) {
        expect(
          () => _meshOf(_v2Hash([0x80 | 2, ...content.take(length)])),
          throwsFormatException,
          reason: '$length of ${content.length} bytes',
        );
      }
    });

    test('throw a FormatException on an incomplete or corrupt deflate '
        'stream', () {
      List<int> storedBlock(List<int> data, {required bool isFinal}) {
        final len = data.length;
        final nlen = len ^ 0xFFFF;
        return [
          if (isFinal) 0x01 else 0x00,
          len & 0xFF,
          len >> 8,
          nlen & 0xFF,
          nlen >> 8,
          ...data,
        ];
      }

      final plain = _plainV2Data().sublist(1);
      expect(
        _meshOf(_v2Hash([0xC2, ...storedBlock(plain, isFinal: true)])),
        _grid(2, 2, colors: List.filled(4, null)),
      );
      // Valid mesh bytes, but the DEFLATE stream never reaches a final block.
      expect(
        () => _meshOf(
          _v2Hash([0xC2, ...storedBlock(plain, isFinal: false)]),
        ),
        throwsFormatException,
      );
      // Valid mesh bytes followed by a reserved (invalid) block type (BTYPE=3).
      expect(
        () => _meshOf(
          _v2Hash([0xC2, ...storedBlock(plain, isFinal: false), 0x07]),
        ),
        throwsFormatException,
      );
      // Truncated deflated payload with a valid checksum.
      final bytes = _hashBytes(_fixtures.first.v2Hash);
      final content = bytes.sublist(1, bytes.length - 2);
      for (var length = 0; length < content.length; length++) {
        expect(
          () => _meshOf(_v2Hash([0xC2, ...content.take(length)])),
          throwsFormatException,
          reason: '$length of ${content.length} bytes',
        );
      }
    });

    test('throw a FormatException on an unknown spec version', () {
      final bytes = _hashBytes(_fixtures.first.v2Hash);
      final content = bytes.sublist(1, bytes.length - 2);

      expect(_meshOf(_v2Hash([0xC2, ...content])), _verySimpleOMesh);
      for (final version in [0, 1, for (var i = 3; i < 64; i++) i]) {
        expect(
          () => _meshOf(_v2Hash([0xC0 | version, ...content])),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              endsWith('format version $version'),
            ),
          ),
        );
      }

      // A valid v1 payload in the v2 envelope (raw or deflated) is rejected.
      final v1Body = OMeshBinaryFormatCodec.v1
          .encodeMesh(_verySimpleOMesh)
          .sublist(1);
      final len = v1Body.length;
      final nlen = len ^ 0xFFFF;
      final v1Deflated = [
        0x01,
        len & 0xFF,
        len >> 8,
        nlen & 0xFF,
        nlen >> 8,
        ...v1Body,
      ];
      for (final header in [0x81, 0xC1]) {
        expect(
          () => _meshOf(
            _v2Hash([header, ...(header == 0x81 ? v1Body : v1Deflated)]),
          ),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              endsWith('format version 1'),
            ),
          ),
          reason: 'header 0x${header.toRadixString(16)}',
        );
      }
    });

    test('start with a byte that no v1 hash starts with', () {
      for (final fixture in _fixtures) {
        expect(
          _hashBytes(fixture.v1Hash).first,
          lessThan(0x80),
          reason: fixture.name,
        );
        expect(
          _hashBytes(fixture.v2Hash).first,
          anyOf(0x80 | 2, 0x80 | 0x40 | 2),
          reason: fixture.name,
        );
      }
    });

    test('throw a FormatException when the first byte is below 0x80', () {
      final bytes = _hashBytes(_fixtures.first.v2Hash);
      final content = bytes.sublist(1, bytes.length - 2);

      for (var header = 0; header < 0x80; header++) {
        expect(
          () => _meshOf(_v2Hash([header, ...content])),
          throwsFormatException,
          reason: '$header',
        );
      }
    });

    test('are the default of OMeshRect.getHash', () {
      expect(_complexOMesh.getHash(), _hashOf(_complexOMesh));
      expect(
        _complexOMesh.getHash(codec: OMeshBinaryFormatCodec.v1),
        _hashOf(_complexOMesh, codec: OMeshBinaryFormatCodec.v1),
      );
      expect(
        _complexOMesh.getHash(codec: OMeshBinaryFormatCodec.v2Compact),
        _hashOf(
          _complexOMesh,
          codec: OMeshBinaryFormatCodec.v2Compact,
        ),
      );
      expect(
        OMeshRect.fromHash(hash: _complexOMesh.getHash()),
        _complexOMesh,
      );
      expect(
        () => OMeshRect.fromHash(
          hash: getHashFromMeshes([_simpleOMesh, _complexOMesh]),
        ),
        throwsFormatException,
      );
    });
  });

  group('getMeshesFromHash', () {
    test('decodes hashes without the prefix', () {
      for (final fixture in _fixtures) {
        expect(
          _meshOf(fixture.v1Hash.substring(3)),
          fixture.mesh,
          reason: fixture.name,
        );
        expect(
          _meshOf(fixture.v2Hash.substring(3)),
          fixture.mesh,
          reason: fixture.name,
        );
      }
    });

    test('rejects prefixes other than OM:', () {
      for (final prefix in ['om:', 'Om:', 'oM:', 'XX:']) {
        for (final fixture in _fixtures) {
          expect(
            () => _meshOf('$prefix${fixture.v1Hash.substring(3)}'),
            throwsFormatException,
            reason: 'v1 $prefix ${fixture.name}',
          );
          expect(
            () => _meshOf('$prefix${fixture.v2Hash.substring(3)}'),
            throwsFormatException,
            reason: 'v2 $prefix ${fixture.name}',
          );
        }
      }
    });
  });

  group('OMeshBinaryFormatCodec', () {
    test('every codec decodes every spec version', () {
      final v1Bytes = OMeshBinaryFormatCodec.v1.encodeMesh(_complexOMesh);
      final v2Bytes = OMeshBinaryFormatCodec.v2.encodeMesh(_complexOMesh);

      expect(v1Bytes.first, 1);
      expect(v2Bytes.first, 2);
      for (final codec in [
        OMeshBinaryFormatCodec.v1,
        OMeshBinaryFormatCodec.v2,
        OMeshBinaryFormatCodec.v2Compact,
      ]) {
        expect(codec.decodeMesh(v1Bytes), _complexOMesh);
        expect(codec.decodeMesh(v2Bytes), _complexOMesh);
      }
    });

    test('throws on unknown spec versions', () {
      final bytes = OMeshBinaryFormatCodec.v2.encodeMesh(_simpleOMesh)
        ..[0] = 99;

      expect(
        () => OMeshBinaryFormatCodec.v2.decodeMesh(bytes),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            endsWith('format version 99'),
          ),
        ),
      );
    });

    group('v1', () {
      test('refuses meshes over 15 vertices in a dimension', () {
        expect(
          () => OMeshBinaryFormatCodec.v1.encodeMesh(_grid(16, 3)),
          throwsArgumentError,
        );
        expect(
          () => OMeshBinaryFormatCodec.v1.encodeMesh(_grid(3, 16)),
          throwsArgumentError,
        );
      });

      test('refuses what it has no field for', () {
        final mesh = _grid(2, 2);
        for (final meshes in [
          <OMeshRect>[],
          [mesh, mesh],
          [mesh.setBlendMode(OMeshBlendMode.multiply)],
          [mesh.setOpacity(0.5)],
        ]) {
          expect(
            () => OMeshBinaryFormatCodec.v1.encode(meshes),
            throwsArgumentError,
          );
        }
      });

      test('clamps color components that do not fit in 8 bits', () {
        final mesh = _grid(
          2,
          2,
          colors: const [
            Color.from(
              alpha: 1,
              red: 1.2,
              green: -0.1,
              blue: 0.5,
              colorSpace: ColorSpace.extendedSRGB,
            ),
            null,
            null,
            null,
          ],
        );

        expect(
          _roundTrip(mesh, OMeshBinaryFormatCodec.v1).colors.first,
          const Color(0xffff0080),
        );
      });

      test('ignores vertices and colors beyond width * height', () {
        final mesh = _grid(3, 3);
        final withExtras = mesh.copyWith(
          vertices: [...mesh.vertices, (0.5, 0.5).v],
          colors: [...mesh.colors, const Color(0xffff0000)],
        );

        expect(_roundTrip(withExtras, OMeshBinaryFormatCodec.v1), mesh);
      });

      test('throws a FormatException on a width or height below 2', () {
        for (final (size, name) in [
          (0x00, '0x0'),
          (0x12, '1x2'),
          (0x21, '2x1'),
        ]) {
          expect(
            () => OMeshBinaryFormatCodec.v1.decodeMesh(
              Uint8List.fromList([1, size]),
            ),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'message',
                'Invalid mesh size $name',
              ),
            ),
          );
        }
        expect(
          () => _meshOf('OM:eAEBBAD7_wEAACAAKAAi'),
          throwsFormatException,
        );
      });

      test('throws a FormatException on NaN, infinite and huge colors', () {
        for (final component in [
          double.nan,
          double.infinity,
          double.negativeInfinity,
          1e308,
        ]) {
          final mesh = _grid(
            2,
            2,
            colors: [
              Color.from(
                alpha: 1,
                red: component,
                green: 0,
                blue: 0,
                colorSpace: ColorSpace.extendedSRGB,
              ),
              null,
              null,
              null,
            ],
          );

          expect(
            () => OMeshBinaryFormatCodec.v1.encodeMesh(mesh),
            throwsFormatException,
            reason: '$component',
          );
          expect(
            () => _hashOf(mesh, codec: OMeshBinaryFormatCodec.v1),
            throwsFormatException,
            reason: '$component',
          );
        }
      });
    });

    group('v2', () {
      test('supports meshes up to the maximum dimension', () {
        final mesh = _grid(kMaxOMeshRectDimension, kMaxOMeshRectDimension);

        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
        expect(_meshOf(_hashOf(mesh)), mesh);
      });

      test('supports wide palettes with more than 255 distinct colors', () {
        // 17 x 17 = 289 distinct colors requires 2-byte palette length and
        // 2-byte color indices.
        final mesh = _grid(17, 17);

        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
        expect(_meshOf(_hashOf(mesh)), mesh);
      });

      test('switches palette length and index widths at 255/256', () {
        OMeshRect flatMesh(int width, int height, int distinctColors) {
          final count = width * height;
          return OMeshRect(
            width: width,
            height: height,
            vertices: List.filled(count, (0.0, 0.0).v),
            colors: [
              for (var i = 0; i < count; i++)
                Color(0xff000000 | (i % distinctColors)),
            ],
          );
        }

        for (final (width, height, distinct, lenBytes, indexBytes) in [
          (15, 17, 255, 1, 1), // 255 vertices, 255 colors
          (16, 16, 255, 2, 1), // 256 vertices, 255 colors
          (16, 16, 256, 2, 2), // 256 vertices, 256 colors
        ]) {
          final mesh = flatMesh(width, height, distinct);
          final count = width * height;
          final data = OMeshBinaryFormatCodec.v2.encodeMesh(mesh);
          final expectedLength =
              6 + // version, w, h, flags, blend, opacity
              (count + 1) ~/ 2 + // control point presence nibbles
              count * 4 + // fixed16 (x, y)
              lenBytes + // palette length
              distinct * 4 + // opaque uint8 palette entries
              count * indexBytes; // color indices

          expect(
            data.length,
            expectedLength,
            reason: '${width}x$height with $distinct colors',
          );
          expect(OMeshBinaryFormatCodec.v2.decodeMesh(data), mesh);
          expect(_meshOf(_hashOf(mesh)), mesh);
        }
      });

      test('preserves all four bezier control points in order', () {
        final mesh = _grid(2, 2, colors: List.filled(4, null)).copyWith(
          vertices: [
            (0.2, 0.3).v.bezier(
              north: (0.21, 0.1).v,
              east: (0.4, 0.31).v,
              south: (0.19, 0.5).v,
              west: (0.05, 0.29).v,
            ),
            (1.0, 0.0).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v,
          ],
        );

        final data = OMeshBinaryFormatCodec.v2.encodeMesh(mesh);
        expect(data[6] & 0x0F, 0x0F);
        expect(OMeshBinaryFormatCodec.v2.decodeMesh(data), mesh);
        expect(_meshOf(_hashOf(mesh)), mesh);
      });

      test('decodes a BezierOVertex without control points as an OVertex', () {
        final mesh = _grid(2, 2, colors: List.filled(4, null)).copyWith(
          vertices: [
            BezierOVertex(0.25, 0.75),
            (1.0, 0.0).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v,
          ],
        );

        final decoded = _roundTrip(mesh, OMeshBinaryFormatCodec.v2);
        expect(decoded.vertices.first.runtimeType, OVertex);
        expect(decoded.vertices.first, (0.25, 0.75).v);
      });

      test('normalizes negative zero in fixed16 coordinates and 8-bit '
          'colors', () {
        // Constructed via ByteData so JS compilers do not fold const -0.0 to 0.
        final negativeZero = (ByteData(8)..setUint8(0, 0x80)).getFloat64(0);
        expect(negativeZero.isNegative, isTrue);
        final mesh = OMeshRect(
          width: 2,
          height: 2,
          vertices: [
            (negativeZero, 0.0).v,
            (1.0, negativeZero).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v,
          ],
          colors: [
            Color.from(alpha: 1, red: negativeZero, green: 0, blue: 0),
            null,
            null,
            null,
          ],
        );

        final decoded = _roundTrip(mesh, OMeshBinaryFormatCodec.v2);
        expect(decoded, mesh);
        expect(decoded.vertices.first.x.isNegative, isFalse);
        expect(decoded.vertices[1].y.isNegative, isFalse);
        expect(decoded.colors.first!.r.isNegative, isFalse);
      });

      test('keeps NaN coordinates as float64', () {
        final mesh = _grid(2, 2, colors: List.filled(4, null)).copyWith(
          vertices: [
            (double.nan, 0.5).v,
            (1.0, 0.0).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v,
          ],
        );

        for (final codec in [
          OMeshBinaryFormatCodec.v2,
          OMeshBinaryFormatCodec.v2Compact,
        ]) {
          final data = codec.encodeMesh(mesh);
          final decoded = codec.decodeMesh(data);

          expect(data[3] >> 6, 2); // float64
          expect(decoded.vertices.first.x.isNaN, isTrue);
          expect(decoded.vertices.first.y, 0.5);
          expect(decoded.vertices.skip(1), mesh.vertices.skip(1));
        }
      });

      test('keeps NaN and infinite colors losslessly', () {
        // Non-const calls create distinct instances to cover palette lookup.
        Color nanColor(double red) => Color.from(
          alpha: 1,
          red: red,
          green: 0.5,
          blue: 0,
          colorSpace: ColorSpace.extendedSRGB,
        );
        final firstNan = nanColor(double.nan);
        final secondNan = nanColor(double.nan);
        expect(identical(firstNan, secondNan), isFalse);
        const infColor = Color.from(
          alpha: 1,
          red: double.infinity,
          green: double.negativeInfinity,
          blue: 0,
          colorSpace: ColorSpace.extendedSRGB,
        );

        final mesh = _grid(
          2,
          2,
          colors: [firstNan, firstNan, secondNan, infColor],
        );
        final decoded = _roundTrip(mesh, OMeshBinaryFormatCodec.v2);

        for (final i in [0, 1, 2]) {
          final c = decoded.colors[i]!;
          expect(c.r.isNaN, isTrue, reason: 'color $i');
          expect(c.g, 0.5, reason: 'color $i');
          expect(c.b, 0, reason: 'color $i');
          expect(c.a, 1, reason: 'color $i');
          expect(c.colorSpace, ColorSpace.extendedSRGB, reason: 'color $i');
        }
        expect(decoded.colors[3], infColor);

        // Encoding headers: float64 (4) for NaN, float32 (3) for ±Infinity.
        final nanData = OMeshBinaryFormatCodec.v2.encodeMesh(
          _grid(2, 2, colors: [firstNan, null, null, null]),
        );
        final infData = OMeshBinaryFormatCodec.v2.encodeMesh(
          _grid(2, 2, colors: [infColor, null, null, null]),
        );
        expect(nanData[25], 4 << 3 | 1);
        expect(infData[25], 3 << 3 | 1);
      });

      test('supports odd vertex counts and negative coordinates', () {
        final mesh = _grid(3, 5, offset: (i) => -2.5 + i * 0.75);

        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
      });

      test('ignores vertices and colors beyond width * height', () {
        final mesh = _grid(3, 3);
        final withExtras = mesh.copyWith(
          vertices: [...mesh.vertices, (0.5, 0.5).v],
          colors: [...mesh.colors, const Color(0xffff0000)],
        );

        expect(_roundTrip(withExtras, OMeshBinaryFormatCodec.v2), mesh);
        // An extra vertex that cannot fit fixed16 changes no byte.
        expect(
          OMeshBinaryFormatCodec.v2.encodeMesh(
            mesh.copyWith(vertices: [...mesh.vertices, (1 / 3, 0.5).v]),
          ),
          OMeshBinaryFormatCodec.v2.encodeMesh(mesh),
        );
      });

      test('keeps full precision coordinates exactly', () {
        final random = math.Random(7);
        final dragged = _grid(
          6,
          6,
          offset: (_) => random.nextDouble() * 0.01,
        );

        expect(_roundTrip(dragged, OMeshBinaryFormatCodec.v2), dragged);
        expect(_meshOf(_hashOf(dragged)), dragged);
      });

      test('keeps extreme coordinates exactly', () {
        final mesh = _grid(2, 2).copyWith(
          vertices: [
            (1 / 3, math.pi).v,
            (1e300, -1e-300).v,
            (-0.5, 1.5).v.bezier(
              north: (double.infinity, double.negativeInfinity).v,
            ),
            (1, 1).v,
          ],
        );

        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2Compact), mesh);
      });

      test('picks fixed16, float32, or float64 for coordinates', () {
        OMeshRect withFirst(OVertex vertex) {
          return _grid(2, 2, colors: List.filled(4, null)).copyWith(
            vertices: [vertex, (1.0, 0.0).v, (0.0, 1.0).v, (1.0, 1.0).v],
          );
        }

        // Exact 4-decimal and boundary values fit fixed16 (mode 0).
        final fixed = withFirst((-3.2768, 3.2767).v);
        // Exact float32 outside fixed16 range picks float32 (mode 1).
        final f32 = withFirst((100.25, -4.5).v);
        // Irrational double needs float64 (mode 2).
        final f64 = withFirst((1 / 3, 0.0).v);

        expect(OMeshBinaryFormatCodec.v2.encodeMesh(fixed)[3] >> 6, 0);
        expect(OMeshBinaryFormatCodec.v2.encodeMesh(f32)[3] >> 6, 1);
        expect(OMeshBinaryFormatCodec.v2.encodeMesh(f64)[3] >> 6, 2);

        for (final mesh in [fixed, f32, f64]) {
          expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
          expect(_meshOf(_hashOf(mesh)), mesh);
        }
      });

      test('keeps coordinates next to a fixed16 value exactly', () {
        final mesh = _grid(2, 2).copyWith(
          vertices: [
            (0.1 + 0.2, _nextUp(0.5)).v,
            (_nextUp(0.25), -_nextUp(0.125)).v,
            (_nextUp(0.1234), 1.0).v,
            (1.0, _nextUp(1e-4)).v,
          ],
        );

        expect(0.1 + 0.2, isNot(0.3));
        expect(OMeshBinaryFormatCodec.v2.encodeMesh(mesh)[3] >> 6, 2);
        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
        expect(_meshOf(_hashOf(mesh)), mesh);
      });

      test('considers control points when choosing coordinate encoding', () {
        final f32 = _grid(2, 2).copyWith(
          vertices: [
            (0.0, 0.0).v.bezier(east: (10.5, 0.5).v),
            (1.0, 0.0).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v,
          ],
        );
        final f64 = _grid(2, 2).copyWith(
          vertices: [
            (0.0, 0.0).v,
            (1.0, 0.0).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v.bezier(west: (1 / 3, 1.0).v),
          ],
        );

        expect(OMeshBinaryFormatCodec.v2.encodeMesh(f32)[3] >> 6, 1);
        expect(_roundTrip(f32, OMeshBinaryFormatCodec.v2), f32);
        expect(OMeshBinaryFormatCodec.v2.encodeMesh(f64)[3] >> 6, 2);
        expect(_roundTrip(f64, OMeshBinaryFormatCodec.v2), f64);
      });

      test('keeps colors exactly, including their color space', () {
        final mesh = _grid(
          3,
          2,
          colors: const [
            Color.from(
              alpha: 1,
              red: 1.2,
              green: -0.1,
              blue: 0.5,
              colorSpace: ColorSpace.extendedSRGB,
            ),
            Color.from(alpha: 0.5, red: 0.123456789, green: 0, blue: 1),
            Color.from(
              alpha: 0.3,
              red: 1 / 3,
              green: 2 / 3,
              blue: 0.999,
              colorSpace: ColorSpace.displayP3,
            ),
            Color(0x00000000),
            Color(0x80ff8000),
            null,
          ],
        );

        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
        expect(_meshOf(_hashOf(mesh)), mesh);
      });

      test('keeps extended range colors exactly', () {
        const components = [
          [1.5, 4.0, -0.25],
          [12.75, 1000.123456789, 1.0000001],
          [1e308, -1e308, double.maxFinite],
        ];
        final mesh = _grid(
          3,
          2,
          colors: [
            for (final colorSpace in [
              ColorSpace.extendedSRGB,
              ColorSpace.displayP3,
            ])
              for (final [red, green, blue] in components)
                Color.from(
                  alpha: 1,
                  red: red,
                  green: green,
                  blue: blue,
                  colorSpace: colorSpace,
                ),
          ],
        );

        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
        expect(_meshOf(_hashOf(mesh)), mesh);
      });

      test('keeps colors next to an 8-bit color exactly', () {
        final mesh = _grid(
          2,
          2,
          colors: [
            Color.from(alpha: 1, red: _nextUp(128 / 255), green: 0, blue: 1),
            Color.from(alpha: _nextUp(0.5), red: 1, green: 1, blue: 1),
            null,
            null,
          ],
        );

        expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
      });

      test('writes a regular mesh without colors field by field', () {
        // 1.0 in fixed16 = 10000 = 0x2710.
        expect(_plainV2Data(), [
          2, // spec version
          2, 2, // width and height
          9, // flags: lab (1) | smooth (8) | fixed16 (0 << 6)
          0, // no next mesh, normal blend mode
          200, // opacity: 1
          0, 0, // no control points
          0x00, 0x00, 0x00, 0x00, // (0, 0)
          0x27, 0x10, 0x00, 0x00, // (1, 0)
          0x00, 0x00, 0x27, 0x10, // (0, 1)
          0x27, 0x10, 0x27, 0x10, // (1, 1)
          0, // empty palette
          0, 0, 0, 0, // no colors
        ]);
      });

      test('writes each color with its shortest exact fixed-width '
          'encoding', () {
        List<int> colorData(Color color) {
          final data = OMeshBinaryFormatCodec.v2.encodeMesh(
            _grid(2, 2, colors: [color, null, null, null]),
          );
          // 1 (version) + 2 (w,h) + 1 (flags) + 1 (blend) + 1 (opacity) +
          // 2 (presence) + 16 (4*4B) = 24.
          expect(data[24], 1);
          return data.sublist(25, data.length - 4);
        }

        List<int> int16(int value) =>
            (ByteData(2)..setInt16(0, value)).buffer.asUint8List();
        List<int> float32(double value) =>
            (ByteData(4)..setFloat32(0, value)).buffer.asUint8List();
        List<int> float64(double value) =>
            (ByteData(8)..setFloat64(0, value)).buffer.asUint8List();

        // Encoding 1: opaque uint8.
        expect(
          colorData(const Color(0xff4693a9)),
          [1 << 3, 0x46, 0x93, 0xa9],
        );
        // Encoding 0: translucent uint8.
        expect(
          colorData(const Color(0x80ff8000)),
          [0 << 3, 0xff, 0x80, 0x00, 0x80],
        );
        // Encoding 1 in Display P3.
        expect(
          colorData(
            const Color.from(
              alpha: 1,
              red: 1,
              green: 0,
              blue: 0,
              colorSpace: ColorSpace.displayP3,
            ),
          ),
          [1 << 3 | 2, 0xff, 0x00, 0x00],
        );
        // Encoding 2: fixed16 (exact 4-decimal Display P3).
        expect(
          colorData(_displayP3Color),
          [
            2 << 3 | 2,
            ...int16(4000),
            ...int16(5900),
            ...int16(6500),
            ...int16(10000),
          ],
        );
        // Encoding 3: float32 (extendedSRGB outside fixed16 range).
        expect(
          colorData(
            const Color.from(
              alpha: 1,
              red: 4.5,
              green: -0.25,
              blue: 0,
              colorSpace: ColorSpace.extendedSRGB,
            ),
          ),
          [
            3 << 3 | 1,
            ...float32(4.5),
            ...float32(-0.25),
            ...float32(0),
            ...float32(1),
          ],
        );
        // Encoding 4: float64 (irrational component).
        expect(
          colorData(
            const Color.from(
              alpha: 1,
              red: 1 / 7,
              green: 0,
              blue: 0,
              colorSpace: ColorSpace.extendedSRGB,
            ),
          ),
          [
            4 << 3 | 1,
            ...float64(1 / 7),
            ...float64(0),
            ...float64(0),
            ...float64(1),
          ],
        );
      });

      test('keeps every combination of metadata', () {
        const color = Color(0xff4693a9);

        for (final colorSpace in OMeshColorSpace.values) {
          for (final smoothColors in [false, true]) {
            for (final fallbackColor in [null, color]) {
              for (final backgroundColor in [null, _displayP3Color]) {
                final plain = _grid(2, 2);
                final mesh = OMeshRect(
                  width: 2,
                  height: 2,
                  vertices: plain.vertices,
                  colors: plain.colors,
                  colorSpace: colorSpace,
                  smoothColors: smoothColors,
                  fallbackColor: fallbackColor,
                  backgroundColor: backgroundColor,
                );
                final data = OMeshBinaryFormatCodec.v2.encodeMesh(mesh);

                expect(
                  data[3],
                  colorSpace.index |
                      (smoothColors ? 0x08 : 0) |
                      (fallbackColor != null ? 0x10 : 0) |
                      (backgroundColor != null ? 0x20 : 0),
                );
                expect(OMeshBinaryFormatCodec.v2.decodeMesh(data), mesh);
              }
            }
          }
        }
      });

      test('writes several meshes one after the other, bottom first', () {
        final bottom = _grid(3, 3).setBlendMode(OMeshBlendMode.luminosity);
        final middle = _grid(2, 4).copyWith(
          blendMode: OMeshBlendMode.screen,
          opacity: 0.6,
        );
        final top = _grid(2, 2);
        final meshes = [bottom, middle, top];
        final data = OMeshBinaryFormatCodec.v2.encode(meshes);

        // The bytes of a mesh alone, without the spec version, and with
        // [nextMeshBit] in its blend byte.
        List<int> meshData(OMeshRect mesh, int nextMeshBit) {
          final bytes = OMeshBinaryFormatCodec.v2.encodeMesh(mesh).sublist(1);
          return bytes..[3] |= nextMeshBit;
        }

        expect(data, [
          2, // spec version
          ...meshData(bottom, 0x80),
          ...meshData(middle, 0x80),
          ...meshData(top, 0),
        ]);
        // Another mesh follows, screen, then 0.6 in steps of 0.5%.
        expect(meshData(middle, 0x80).sublist(3, 5), [0x80 | 2, 120]);
        expect(OMeshBinaryFormatCodec.v2.decode(data), meshes);
        expect(getMeshesFromHash(getHashFromMeshes(meshes)), meshes);
      });

      test('rounds opacity to a byte in steps of 0.5%', () {
        for (final (opacity, byte) in [
          (0.0, 0),
          (0.0024, 0),
          (0.0025, 1), // halfway goes up
          (0.005, 1),
          (1 / 3, 67),
          (0.5, 100),
          (0.6373829104, 127),
          (0.7, 140),
          (0.9974, 199),
          (0.9976, 200),
          (1.0, 200),
        ]) {
          final mesh = _grid(2, 2).setOpacity(opacity);
          for (final codec in [
            OMeshBinaryFormatCodec.v2,
            OMeshBinaryFormatCodec.v2Compact,
          ]) {
            final data = codec.encodeMesh(mesh);
            final decoded = codec.decodeMesh(data);

            expect(data[5], byte, reason: '$opacity');
            expect(decoded, mesh.setOpacity(byte / 200), reason: '$opacity');
            expect(codec.encodeMesh(decoded), data, reason: '$opacity');
          }
        }
      });

      test('throws an ArgumentError on an opacity outside 0 to 1', () {
        for (final opacity in [1.001, 1.28, 2.0, -0.001, double.nan]) {
          for (final codec in [
            OMeshBinaryFormatCodec.v2,
            OMeshBinaryFormatCodec.v2Compact,
          ]) {
            expect(
              () => codec.encodeMesh(_OpacityOMesh(opacity)),
              throwsArgumentError,
              reason: '$opacity',
            );
          }
        }
        expect(OMeshBinaryFormatCodec.v2.encodeMesh(_OpacityOMesh(1))[5], 200);
      });

      test('keeps every whole and half percent of opacity exactly', () {
        for (var i = 0; i <= 200; i++) {
          final opacity = double.parse((i * 0.005).toStringAsFixed(3));
          final mesh = _grid(2, 2).setOpacity(opacity);

          expect(_roundTrip(mesh, OMeshBinaryFormatCodec.v2), mesh);
        }
      });

      test('keeps every blend mode, in the order of the web', () {
        const names = [
          'normal', 'multiply', 'screen', 'overlay', //
          'darken', 'lighten', 'colorDodge', 'colorBurn', //
          'hardLight', 'softLight', 'difference', 'exclusion', //
          'hue', 'saturation', 'color', 'luminosity', //
        ];
        expect([for (final mode in OMeshBlendMode.values) mode.name], names);

        for (final mode in OMeshBlendMode.values) {
          final mesh = _grid(2, 2).setBlendMode(mode);
          final data = OMeshBinaryFormatCodec.v2.encodeMesh(mesh);

          expect(data[4], mode.index);
          expect(OMeshBinaryFormatCodec.v2.decodeMesh(data), mesh);
        }
      });

      test('holds any number of meshes but zero', () {
        final mesh = _grid(2, 2);

        for (final count in [1, 2, 255, 256, 1000]) {
          final meshes = List.filled(count, mesh);
          expect(getMeshesFromHash(getHashFromMeshes(meshes)), meshes);
        }
        expect(
          () => OMeshBinaryFormatCodec.v2.encode([]),
          throwsArgumentError,
        );
      });

      test('ends at the mesh without the next mesh bit', () {
        final data = _plainV2Data();
        final mesh = OMeshBinaryFormatCodec.v2.decodeMesh(data);

        expect(
          OMeshBinaryFormatCodec.v2.decode(
            Uint8List.fromList([...data, ...data.skip(1)]),
          ),
          [mesh],
        );
      });

      test('throws a FormatException when the next mesh is missing', () {
        final data = _plainV2Data()..[4] |= 0x80;

        expect(
          () => OMeshBinaryFormatCodec.v2.decode(data),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              startsWith("O'Mesh data is truncated or invalid: "),
            ),
          ),
        );
        expect(
          () => getMeshesFromHash(_v2Hash([0x80 | 2, ...data.skip(1)])),
          throwsFormatException,
        );
      });

      test('throws a FormatException on invalid fields', () {
        Uint8List withByte(int index, int value) {
          return _plainV2Data()..[index] = value;
        }

        // The data up to the palette (24 bytes), then [palette] and indices.
        Uint8List withPalette(List<int> palette, {int firstIndex = 0}) {
          return Uint8List.fromList(
            [..._plainV2Data().take(24), ...palette, firstIndex, 0, 0, 0],
          );
        }

        final invalid = {
          'Invalid mesh size 1x2': withByte(1, 1),
          'Invalid mesh size 2x1': withByte(2, 1),
          'Unknown mesh color space 4': withByte(3, 0x08 | 4),
          'Unknown mesh color space 7': withByte(3, 0x08 | 7),
          'Unknown coordinate encoding 3': withByte(3, (3 << 6) | 9),
          'Unknown blend mode 16': withByte(4, 16),
          'Unknown blend mode 17': withByte(4, 0x80 | 17),
          'Unknown blend mode 127': withByte(4, 127),
          'Opacity 1.005 out of range': withByte(5, 201),
          'Opacity 1.275 out of range': withByte(5, 255),
          'Palette length 5 out of range': withByte(24, 5),
          'Color index 1 out of range': withByte(25, 1),
          'Color index 2 out of range': withPalette([
            1,
            1 << 3,
            0,
            0,
            0,
          ], firstIndex: 2),
          'Unknown color encoding 5': withPalette([1, 5 << 3, 0, 0, 0, 0]),
          'Unknown color encoding 16': withPalette([1, 16 << 3, 0, 0, 0, 0]),
          'Unknown color encoding 31': withPalette([1, 31 << 3, 0, 0, 0, 0]),
          'Unknown color space 3': withPalette([1, 1 << 3 | 3, 0, 0, 0]),
          'Unknown color space 4': withPalette([1, 1 << 3 | 4, 0, 0, 0]),
          'Unknown color space 7': withPalette([1, 1 << 3 | 7, 0, 0, 0]),
        };

        expect(
          OMeshBinaryFormatCodec.v2.decodeMesh(
            withPalette([1, 1 << 3, 0, 0, 0], firstIndex: 1),
          ),
          _grid(2, 2, colors: const [Color(0xff000000), null, null, null]),
        );
        for (final MapEntry(key: message, value: data) in invalid.entries) {
          expect(
            () => OMeshBinaryFormatCodec.v2.decodeMesh(data),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'message',
                message,
              ),
            ),
            reason: message,
          );
        }
      });

      test('leaves the maximum size of a mesh to OMeshRect', () {
        Uint8List data(int width, int height) {
          final count = width * height;
          return Uint8List.fromList([
            2, width, height, // version, w, h
            9, 0, 200, // flags (fixed16), blend, opacity
            ...List.filled((count + 1) ~/ 2, 0), // no control points
            ...List.filled(count * 4, 0), // all (0, 0) in fixed16
            if (count <= 0xFF) 0 else ...[0, 0], // empty palette
            ...List.filled(count, 0), // no colors
          ]);
        }

        const max = kMaxOMeshRectDimension;
        final largest = OMeshBinaryFormatCodec.v2.decodeMesh(data(max, 2));

        expect((largest.width, largest.height), (max, 2));
        expect(largest.vertices.first, (0.0, 0.0).v);
        expect(
          () => OMeshBinaryFormatCodec.v2.decodeMesh(data(max + 1, 2)),
          throwsAssertionError,
        );
        expect(
          () => OMeshBinaryFormatCodec.v2.decodeMesh(data(255, 255)),
          throwsAssertionError,
        );
      });

      test('throws a FormatException on truncated data', () {
        for (final codec in [
          OMeshBinaryFormatCodec.v1,
          OMeshBinaryFormatCodec.v2,
        ]) {
          final bytes = codec.encodeMesh(_complexOMesh);

          for (var length = 0; length < bytes.length; length++) {
            expect(
              () => codec.decodeMesh(Uint8List.sublistView(bytes, 0, length)),
              throwsA(
                isA<FormatException>().having(
                  (e) => e.message,
                  'message',
                  startsWith("O'Mesh data is truncated or invalid: "),
                ),
              ),
              reason: '$length of ${bytes.length} bytes',
            );
          }
        }
      });
    });

    group('v2Compact', () {
      test('keeps coordinates that already fit fixed16 exactly', () {
        for (final fixture in _fixtures) {
          expect(
            _roundTrip(fixture.mesh, OMeshBinaryFormatCodec.v2Compact),
            fixture.mesh,
          );
          expect(
            OMeshBinaryFormatCodec.v2Compact.encodeMesh(fixture.mesh),
            OMeshBinaryFormatCodec.v2.encodeMesh(fixture.mesh),
          );
        }
      });

      test(
        'quantizes dragged coordinates to fixed16 with 1/10000 precision',
        () {
          final random = math.Random(7);
          final mesh = _grid(
            6,
            6,
            offset: (_) => random.nextDouble() * 0.01,
          );

          const codec = OMeshBinaryFormatCodec.v2Compact;
          final encoded = codec.encodeMesh(mesh);
          final decoded = codec.decodeMesh(encoded);

          expect(encoded[3] >> 6, 0); // fixed16
          expect(decoded, isNot(mesh));
          expect(decoded.colors, mesh.colors);
          for (var i = 0; i < mesh.vertices.length; i++) {
            final original = mesh.vertices[i];
            final quantized = decoded.vertices[i];
            expect(quantized.x, closeTo(original.x, 0.00005));
            expect(quantized.y, closeTo(original.y, 0.00005));
            expect(quantized.x, (original.x * 10000).round() / 10000);
            expect(quantized.y, (original.y * 10000).round() / 10000);
          }
          expect(
            _hashOf(mesh, codec: codec).length,
            lessThan(_hashOf(mesh).length),
          );
        },
      );

      test('falls back to float32 for coordinates outside fixed16 range', () {
        final mesh = _grid(2, 2).copyWith(
          vertices: [
            (10 / 3, -5.123456789).v,
            (1.0, 0.0).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v,
          ],
        );

        final encoded = OMeshBinaryFormatCodec.v2Compact.encodeMesh(mesh);
        final decoded = OMeshBinaryFormatCodec.v2Compact.decodeMesh(encoded);

        expect(encoded[3] >> 6, 1); // float32
        expect(decoded.colors, mesh.colors);
        expect(decoded.vertices.first.x, closeTo(10 / 3, 1e-6));
        expect(decoded.vertices.first.y, closeTo(-5.123456789, 1e-6));
        expect(
          encoded.length,
          lessThan(OMeshBinaryFormatCodec.v2.encodeMesh(mesh).length),
        );
      });

      test('keeps exact colors even when quantizing coordinates', () {
        final mesh = _grid(
          2,
          2,
          offset: (_) => 1 / 7,
          colors: const [
            Color.from(
              alpha: 0.3,
              red: 1 / 3,
              green: 2 / 3,
              blue: 0.999,
              colorSpace: ColorSpace.displayP3,
            ),
            Color(0xff4693a9),
            null,
            null,
          ],
        );

        final decoded = _roundTrip(mesh, OMeshBinaryFormatCodec.v2Compact);
        expect(decoded.colors, mesh.colors);
      });

      test('falls back to float64 on float32 overflow', () {
        final mesh = _grid(2, 2, colors: List.filled(4, null)).copyWith(
          vertices: [
            (1e39, 0.0).v,
            (1.0, 0.0).v,
            (0.0, 1.0).v,
            (1.0, 1.0).v,
          ],
        );

        final encoded = OMeshBinaryFormatCodec.v2Compact.encodeMesh(mesh);
        expect(encoded[3] >> 6, 2); // float64
        expect(OMeshBinaryFormatCodec.v2Compact.decodeMesh(encoded), mesh);
      });

      test(
        'falls back to float64 on float32 underflow outside fixed16 range',
        () {
          final mesh = _grid(2, 2, colors: List.filled(4, null)).copyWith(
            vertices: [
              (10.0, 1e-300).v,
              (1.0, 0.0).v,
              (0.0, 1.0).v,
              (1.0, 1.0).v,
            ],
          );

          final encoded = OMeshBinaryFormatCodec.v2Compact.encodeMesh(mesh);
          expect(encoded[3] >> 6, 2); // float64
          expect(OMeshBinaryFormatCodec.v2Compact.decodeMesh(encoded), mesh);
        },
      );

      test(
        'falls back to lossless encoding when coordinates include infinity',
        () {
          final exactF32 = _grid(2, 2, colors: List.filled(4, null)).copyWith(
            vertices: [
              (double.infinity, double.negativeInfinity).v,
              (1.0, 0.0).v,
              (0.0, 1.0).v,
              (1.0, 1.0).v,
            ],
          );
          final needsF64 = _grid(2, 2, colors: List.filled(4, null)).copyWith(
            vertices: [
              (double.infinity, 1 / 3).v,
              (1.0, 0.0).v,
              (0.0, 1.0).v,
              (1.0, 1.0).v,
            ],
          );

          final f32Encoded = OMeshBinaryFormatCodec.v2Compact.encodeMesh(
            exactF32,
          );
          final f64Encoded = OMeshBinaryFormatCodec.v2Compact.encodeMesh(
            needsF64,
          );

          expect(f32Encoded[3] >> 6, 1); // float32 (lossless)
          expect(
            OMeshBinaryFormatCodec.v2Compact.decodeMesh(f32Encoded),
            exactF32,
          );
          expect(f64Encoded[3] >> 6, 2); // float64 (lossless)
          expect(
            OMeshBinaryFormatCodec.v2Compact.decodeMesh(f64Encoded),
            needsF64,
          );
        },
      );
    });
  });

  test('preserves color space indices and round-trips every color space', () {
    expect(OMeshColorSpace.linear.index, 0);
    expect(OMeshColorSpace.lab.index, 1);
    expect(OMeshColorSpace.xyY.index, 2);
    expect(OMeshColorSpace.oklab.index, 3);

    for (final colorSpace in OMeshColorSpace.values) {
      final mesh = _grid(2, 2, colorSpace: colorSpace);
      final decoded = _meshOf(_hashOf(mesh));
      expect(decoded, mesh);
      expect(decoded.colorSpace, colorSpace);
    }
  });
}
