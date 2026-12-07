import 'dart:typed_data';

/// Scale factor for 16-bit signed fixed-point numbers (`n / 10000`).
///
/// Covers `[-3.2768, 3.2767]` at `0.0001` precision and represents every
/// integer, 1/2, 1/4, 1/8, 1/16 and 1..4 decimal value in that range
/// losslessly.
const int kFixed16Scale = 10000;

const int _kInt16Min = -32768;
const int _kInt16Max = 32767;
const double _kFixed16Min = _kInt16Min / kFixed16Scale;
const double _kFixed16Max = _kInt16Max / kFixed16Scale;

final Float32List _float32Scratch = Float32List(1);

/// Whether [value] is within the representable range of fixed16
/// (`[-3.2768, 3.2767]`). Returns false for `NaN` and infinities.
bool fitsFixed16(double value) =>
    value >= _kFixed16Min && value <= _kFixed16Max;

/// Quantizes [value] to the nearest fixed16 integer.
int toFixed16(double value) => (value * kFixed16Scale).round();

/// Decodes a fixed16 integer back to a [double].
double fromFixed16(int value) => value / kFixed16Scale;

/// Whether [value] round-trips through fixed16 with zero precision loss.
bool isExactFixed16(double value) {
  if (!fitsFixed16(value)) return false;
  final scaled = toFixed16(value);
  return scaled >= _kInt16Min &&
      scaled <= _kInt16Max &&
      fromFixed16(scaled) == value;
}

/// Whether [value] round-trips through IEEE 754 float32 with zero precision
/// loss.
///
/// Returns false for `NaN` so NaN payloads fall back to float64.
bool isExactFloat32(double value) {
  _float32Scratch[0] = value;
  return _float32Scratch[0] == value;
}

/// Whether [value] is finite and fits in float32 without overflowing to
/// infinity or underflowing a non-zero value to zero.
bool fitsFiniteFloat32(double value) {
  if (!value.isFinite) return false;
  _float32Scratch[0] = value;
  final rounded = _float32Scratch[0];
  return rounded.isFinite && (value == 0 || rounded != 0);
}
