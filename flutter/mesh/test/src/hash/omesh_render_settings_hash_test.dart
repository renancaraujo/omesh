import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/hash.dart';
import 'package:mesh/mesh.dart';

const OMeshBinaryFormatCodec _v2 = OMeshBinaryFormatCodec.v2;

final _mesh = OMeshRect(
  width: 2,
  height: 2,
  vertices: [(0.0, 0.0).v, (1.0, 0.0).v, (0.0, 1.0).v, (1.0, 1.0).v],
  colors: List.filled(4, null),
);

final List<OMeshRect> _meshes = [
  _mesh.copyWith(blendMode: OMeshBlendMode.screen),
  _mesh.copyWith(opacity: 0.5),
];

const _grain = OMeshGrain(
  amount: 0.15,
  scatter: 24.5,
  shadows: 1,
  midtones: 0.3333,
  highlights: 0,
  seed: 996,
);

/// The bytes of [settings], which come after the meshes.
List<int> _bytesOf(OMeshRenderSettings settings) => _v2
    .encodeWithSettings(_meshes, settings)
    .sublist(_v2.encode(_meshes).length);

OMeshRenderSettings? _settingsOf(Uint8List data) =>
    _v2.decodeWithSettings(data).settings;

/// The data of [_meshes] followed by [bytes].
Uint8List _followedBy(List<int> bytes) =>
    Uint8List.fromList([..._v2.encode(_meshes), ...bytes]);

Matcher _throwsArgumentErrorSaying(String message) => throwsA(
  isA<ArgumentError>().having((e) => e.message, 'message', message),
);

void main() {
  group('render settings', () {
    test('come after the last mesh', () {
      final data = _v2.encodeWithSettings(
        _meshes,
        const OMeshRenderSettings(
          tessellation: 14,
          dither: true,
          grain: _grain,
        ),
      );
      final meshData = _v2.encode(_meshes);

      expect(data.sublist(0, meshData.length), meshData);
      expect(data.sublist(meshData.length), [
        0x01 | 0x02 | 0x04 | 0x08, // tessellation, dither, on, grain
        14, // tessellation
        0x05, 0xDC, // amount, 1500 / 10000
        0x09, 0x92, // scatter, 2450 / 100
        0x27, 0x10, // shadows, 10000 / 10000
        0x0D, 0x05, // midtones, 3333 / 10000
        0x00, 0x00, // highlights
        0x03, 0xE4, // seed
      ]);
    });

    test('hold only the settings that are present', () {
      for (final (settings, bytes) in [
        (const OMeshRenderSettings(), [0x00]),
        (const OMeshRenderSettings(tessellation: 1), [0x01, 1]),
        (const OMeshRenderSettings(tessellation: 255), [0x01, 255]),
        (const OMeshRenderSettings(dither: false), [0x02]),
        (const OMeshRenderSettings(dither: true), [0x02 | 0x04]),
        (
          const OMeshRenderSettings(grain: OMeshGrain.none),
          [0x08, 0, 0, 0, 0, 0x17, 0x70, 0x27, 0x10, 0x13, 0x88, 0, 0],
        ),
      ]) {
        expect(_bytesOf(settings), bytes, reason: '$settings');
      }
    });

    test('survive encoding and decoding in every combination', () {
      for (final tessellation in [null, 1, 12, 30, 255]) {
        for (final dither in [null, true, false]) {
          for (final grain in [
            null,
            OMeshGrain.none,
            const OMeshGrain(),
            _grain,
          ]) {
            final settings = OMeshRenderSettings(
              tessellation: tessellation,
              dither: dither,
              grain: grain,
            );
            for (final codec in [_v2, OMeshBinaryFormatCodec.v2Compact]) {
              final data = codec.encodeWithSettings(_meshes, settings);
              final decoded = codec.decodeWithSettings(data);
              expect(decoded.meshes, _meshes);
              expect(decoded.settings, settings);
              expect(codec.decode(data), _meshes);

              final hash = getHashFromMeshes(
                _meshes,
                settings: settings,
                codec: codec,
              );
              expect(getRenderSettingsFromHash(hash), settings);
              expect(getMeshesFromHash(hash), _meshes);
            }
          }
        }
      }
    });

    test('are null when there are only meshes', () {
      expect(_v2.encodeWithSettings(_meshes, null), _v2.encode(_meshes));
      expect(_settingsOf(_v2.encode(_meshes)), isNull);
      expect(getRenderSettingsFromHash(getHashFromMeshes(_meshes)), isNull);
      expect(
        getRenderSettingsFromHash(
          getHashFromMeshes([_mesh], codec: OMeshBinaryFormatCodec.v1),
        ),
        isNull,
      );
    });

    test('keep every step of the grain exactly', () {
      double decimal(int steps, int digits) =>
          double.parse('${steps}e-$digits');

      for (var i = 0; i <= 0xFFFF; i++) {
        final level = decimal(i, 4);
        final grain = OMeshGrain(
          amount: level,
          scatter: decimal(i, 2),
          shadows: level,
          midtones: level,
          highlights: level,
          seed: i % 997,
        );
        final bytes = _bytesOfGrain(grain);

        if (_grainOf(bytes) != grain) {
          fail('$grain became ${_grainOf(bytes)}');
        }
      }
    });

    test('round the grain to the nearest step', () {
      for (final (value, amount, scatter) in [
        (0.00004, 0, 0),
        (0.0000625, 1, 0),
        (0.005, 50, 1), // halfway goes up
        (1 / 3, 3333, 33),
        (2 / 3, 6667, 67),
      ]) {
        final data = ByteData.sublistView(
          _bytesOfGrain(OMeshGrain(amount: value, scatter: value)),
        );

        expect(data.getUint16(1), amount, reason: 'amount $value');
        expect(data.getUint16(3), scatter, reason: 'scatter $value');
      }
    });

    test('keep the pattern of a seed', () {
      for (final (seed, stored) in [
        (0, 0),
        (996, 996),
        (997, 0),
        (1234, 237),
        (0x7FFFFFFF, 0x7FFFFFFF % 997),
      ]) {
        expect(_grainOf(_bytesOfGrain(OMeshGrain(seed: seed))).seed, stored);
      }
    });

    test('throw an ArgumentError when a number does not fit', () {
      for (final (settings, message) in [
        (
          const OMeshRenderSettings(tessellation: 256),
          'tessellation must be between 1 and 255',
        ),
        (
          const OMeshRenderSettings(grain: OMeshGrain(amount: 6.5536)),
          'amount must be between 0 and 6.5535',
        ),
        (
          const OMeshRenderSettings(grain: OMeshGrain(scatter: 655.36)),
          'scatter must be between 0 and 655.35',
        ),
        (
          const OMeshRenderSettings(grain: OMeshGrain(shadows: 7)),
          'shadows must be between 0 and 6.5535',
        ),
        (
          const OMeshRenderSettings(grain: OMeshGrain(midtones: 1e300)),
          'midtones must be between 0 and 6.5535',
        ),
        (
          const OMeshRenderSettings(
            grain: OMeshGrain(highlights: double.maxFinite),
          ),
          'highlights must be between 0 and 6.5535',
        ),
      ]) {
        expect(
          () => getHashFromMeshes(_meshes, settings: settings),
          _throwsArgumentErrorSaying(message),
        );
      }
    });

    test('are refused by the v1 codec', () {
      for (final settings in [
        const OMeshRenderSettings(),
        const OMeshRenderSettings(dither: true),
      ]) {
        expect(
          () => getHashFromMeshes(
            [_mesh],
            settings: settings,
            codec: OMeshBinaryFormatCodec.v1,
          ),
          _throwsArgumentErrorSaying(
            'the v1 binary format has no render settings, '
            'use OMeshBinaryFormatCodec.v2 instead',
          ),
        );
      }
    });

    test('ignore the bits without a meaning and what comes after', () {
      for (final (bytes, settings) in [
        ([0x00, 1, 2, 3], const OMeshRenderSettings()),
        ([0xF0], const OMeshRenderSettings()),
        ([0x04], const OMeshRenderSettings()),
        (
          [0xF1, 14, 1, 2, 3],
          const OMeshRenderSettings(tessellation: 14),
        ),
      ]) {
        final data = _followedBy(bytes);

        expect(_settingsOf(data), settings, reason: '$bytes');
        expect(_v2.decode(data), _meshes, reason: '$bytes');
      }
    });

    test('throw a FormatException on a tessellation of 0', () {
      final data = _followedBy([0x01, 0]);
      final throwsOutOfRange = throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          'Tessellation 0 out of range',
        ),
      );

      expect(() => _settingsOf(data), throwsOutOfRange);
      expect(() => _v2.decode(data), throwsOutOfRange);
    });

    test('throw a FormatException when cut short', () {
      final bytes = _bytesOf(
        const OMeshRenderSettings(tessellation: 14, grain: _grain),
      );

      for (var length = 1; length < bytes.length; length++) {
        expect(
          () => _settingsOf(_followedBy(bytes.sublist(0, length))),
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
    });
  });
}

/// The bytes of settings with only [grain].
Uint8List _bytesOfGrain(OMeshGrain grain) =>
    Uint8List.fromList(_bytesOf(OMeshRenderSettings(grain: grain)));

/// The grain of settings with only grain, read from [bytes].
OMeshGrain _grainOf(List<int> bytes) => _settingsOf(_followedBy(bytes))!.grain!;
