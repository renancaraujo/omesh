import 'package:binarize/binarize.dart'
    show ByteReader, ByteWriter, Endian, PayloadType;
import 'package:mesh/mesh.dart';

/// The stored value of an amount or a weight of 1. They are stored as uint16,
/// in steps of 0.0001.
const int _kLevelScale = 10000;

/// The stored value of a scatter of 1 logical pixel. Scatter is stored as
/// uint16, in steps of 0.01.
const int _kScatterScale = 100;

const int _kUint16Max = 0xFFFF;

/// Seeds this far apart give the same pattern.
const int _kSeedCount = 997;

/// {@template omesh_grain_v2_payload_type}
/// A [PayloadType] for [OMeshGrain] in the v2 binary format.
///
/// [OMeshGrain.amount], [OMeshGrain.shadows], [OMeshGrain.midtones] and
/// [OMeshGrain.highlights] are rounded to steps of 0.0001, up to 6.5535.
/// [OMeshGrain.scatter] is rounded to steps of 0.01, up to 655.35.
/// [OMeshGrain.seed] is stored as the seed below 997 with the same pattern.
/// {@endtemplate}
class const OMeshGrainV2PayloadType._() extends PayloadType<OMeshGrain> {
  /// {@macro omesh_grain_v2_payload_type}
  static const OMeshGrainV2PayloadType instance = OMeshGrainV2PayloadType._();

  @override
  OMeshGrain get(ByteReader reader, [Endian? endian]) {
    double read(int scale) => reader.uint16(endian) / scale;
    return OMeshGrain(
      amount: read(_kLevelScale),
      scatter: read(_kScatterScale),
      shadows: read(_kLevelScale),
      midtones: read(_kLevelScale),
      highlights: read(_kLevelScale),
      seed: reader.uint16(endian),
    );
  }

  @override
  void set(ByteWriter writer, OMeshGrain value, [Endian? endian]) {
    void write(String name, double number, int scale) {
      final scaled = number * scale;
      if (!(scaled >= 0 && scaled < _kUint16Max + 0.5)) {
        throw ArgumentError.value(
          number,
          'grain',
          '$name must be between 0 and ${_kUint16Max / scale}',
        );
      }
      writer.uint16(scaled.round(), endian);
    }

    write('amount', value.amount, _kLevelScale);
    write('scatter', value.scatter, _kScatterScale);
    write('shadows', value.shadows, _kLevelScale);
    write('midtones', value.midtones, _kLevelScale);
    write('highlights', value.highlights, _kLevelScale);
    writer.uint16(value.seed % _kSeedCount, endian);
  }
}
