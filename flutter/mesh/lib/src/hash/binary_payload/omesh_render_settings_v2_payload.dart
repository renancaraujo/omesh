import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';
import 'package:mesh/src/hash/binary_payload/omesh_grain_v2_payload.dart';

const int _kFlagTessellation = 0x01;
const int _kFlagDither = 0x02;

/// Bit that holds the value of the dither, when [_kFlagDither] is set.
const int _kDitherValue = 0x04;

const int _kFlagGrain = 0x08;

/// The largest tessellation that fits in the byte that stores it.
const int _kMaxTessellation = 0xFF;

/// {@template omesh_render_settings_v2_payload_type}
/// A [PayloadType] for [OMeshRenderSettings] in the v2 binary format: a byte
/// that says which settings are present, then each of them.
/// {@endtemplate}
class const OMeshRenderSettingsV2PayloadType._()
    extends PayloadType<OMeshRenderSettings> {
  /// {@macro omesh_render_settings_v2_payload_type}
  static const OMeshRenderSettingsV2PayloadType instance =
      OMeshRenderSettingsV2PayloadType._();

  @override
  OMeshRenderSettings get(ByteReader reader, [Endian? endian]) {
    final flags = reader.uint8();
    final tessellation = flags & _kFlagTessellation != 0
        ? reader.uint8()
        : null;
    if (tessellation != null && !_isValidTessellation(tessellation)) {
      throw FormatException('Tessellation $tessellation out of range');
    }
    return OMeshRenderSettings(
      tessellation: tessellation,
      dither: flags & _kFlagDither != 0 ? flags & _kDitherValue != 0 : null,
      grain: flags & _kFlagGrain != 0
          ? OMeshGrainV2PayloadType.instance.get(reader, endian)
          : null,
    );
  }

  @override
  void set(ByteWriter writer, OMeshRenderSettings value, [Endian? endian]) {
    final OMeshRenderSettings(:tessellation, :dither, :grain) = value;
    if (tessellation != null && !_isValidTessellation(tessellation)) {
      throw ArgumentError.value(
        tessellation,
        'settings',
        'tessellation must be between ${OMeshRectPaint.minTessellation} and '
            '$_kMaxTessellation',
      );
    }

    writer.uint8(
      (tessellation != null ? _kFlagTessellation : 0) |
          (dither != null ? _kFlagDither : 0) |
          (dither ?? false ? _kDitherValue : 0) |
          (grain != null ? _kFlagGrain : 0),
    );
    if (tessellation != null) {
      writer.uint8(tessellation);
    }
    if (grain != null) {
      OMeshGrainV2PayloadType.instance.set(writer, grain, endian);
    }
  }
}

bool _isValidTessellation(int value) =>
    value >= OMeshRectPaint.minTessellation && value <= _kMaxTessellation;
