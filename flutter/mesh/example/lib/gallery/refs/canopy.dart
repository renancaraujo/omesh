import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The light, from the top of the arc down: each colour and its place on
/// the light. At the default knobs a place is also the colour's distance
/// below the top centre of the picture. The pale band fades up into peach
/// quickly and down into lavender slowly.
const _stops = <(double, Color)>[
  (-0.15, C(0xfff03a6a)),
  (0, C(0xfffe617c)),
  (0.07, C(0xffff7a8b)),
  (0.14, C(0xfffda0a0)),
  (0.19, C(0xfff9bfb2)),
  (0.226, C(0xfff5d9c7)),
  (0.26, C(0xffeef3e2)),
  (0.29, C(0xffe3e6e6)),
  (0.34, C(0xffd6c4ec)),
  (0.395, C(0xffd395ef)),
  (0.45, C(0xffc664e5)),
  (0.505, C(0xffae3dcd)),
  (0.56, C(0xff8821a6)),
  (0.615, C(0xff620f7c)),
  (0.67, C(0xff450757)),
  (0.743, C(0xff2d033f)),
  (0.83, C(0xff1d012b)),
  (0.95, C(0xff120120)),
  (1.1, C(0xff0c0117)),
  (1.5, C(0xff08010e)),
];

/// The middle of the pale band, on [_stops].
const _band = 0.26;

/// The picture's width over its height, which the rows need to keep their
/// distance from the arc in real proportions.
const double _aspect = 16 / 9;

/// One channel of [_stops] at [d], through a monotone cubic so that the
/// falloff has no kinks and no overshoot between stops.
double _channel(double d, double Function(Color) of) {
  final n = _stops.length;
  if (d <= _stops.first.$1) return of(_stops.first.$2);
  if (d >= _stops.last.$1) return of(_stops.last.$2);
  var i = 0;
  while (_stops[i + 1].$1 < d) {
    i++;
  }
  double t(int j) => _stops[j].$1;
  double v(int j) => of(_stops[j].$2);
  double slope(int j) => (v(j + 1) - v(j)) / (t(j + 1) - t(j));
  double tangent(int j) {
    if (j == 0) return slope(0);
    if (j == n - 1) return slope(n - 2);
    final a = slope(j - 1);
    final b = slope(j);
    if (a * b <= 0) return 0;
    return 2 / (1 / a + 1 / b);
  }

  final h = t(i + 1) - t(i);
  final s = (d - t(i)) / h;
  final s2 = s * s;
  final s3 = s2 * s;
  return (2 * s3 - 3 * s2 + 1) * v(i) +
      (s3 - 2 * s2 + s) * h * tangent(i) +
      (-2 * s3 + 3 * s2) * v(i + 1) +
      (s3 - s2) * h * tangent(i + 1);
}

Color _light(double d) => Color.from(
      alpha: 1,
      red: _channel(d, (c) => c.r),
      green: _channel(d, (c) => c.g),
      blue: _channel(d, (c) => c.b),
    );

/// The colour of each row, as a place on [_stops]: close together where
/// the colour turns, wide apart in the dark. The last row only carries the
/// mesh past the bottom corners.
final _qs = <double>[
  -0.1,
  -0.04,
  for (var i = 0; i <= 28; i++) i * 0.025,
  0.76,
  0.83,
  0.91,
  1,
  1.12,
  1.3,
  1.5,
  3,
];

double _tanh(double x) {
  final e = math.exp(2 * x.clamp(-20.0, 20.0));
  return (e - 1) / (e + 1);
}

final GalleryEntry canopyEntry = still(
  'Canopy',
  'A pale arc with rows of light above and below it, each row a set '
      'distance from the arc and given the colour of the light there. Inside '
      'each patch the colour runs straight instead of easing, so the falloff '
      'has no steps.',
  (k) {
    final drop = k[0];
    final curve = k[1];
    final bloom = k[2];

    // How far below the top a row with colour q sits, down the middle.
    // Bloom stretches the pale band around _band by its own factor and
    // shifts the rest of the light up or down to make room.
    const reach = 0.1;
    double depth(double q) =>
        q + (bloom - 1) * reach * _tanh((q - _band) / reach);

    // The pale band is a parabola. Every other row keeps the same distance
    // from it all along, measured square to the arc in the picture's real
    // proportions, so the bands stay as thick where the arc climbs.
    Offset at(double offset, double x) {
      final dx = x - 0.5;
      // Square to the arc and away from the light, in real units: across
      // by climb for every _aspect down.
      final climb = 2 * curve * dx;
      final length = math.sqrt(climb * climb + _aspect * _aspect);
      return Offset(
        x + offset * climb / length / _aspect,
        _band * drop - curve * dx * dx + offset * _aspect / length,
      );
    }

    final offsets = [for (final q in _qs) (depth(q) - _band) * drop];
    return surface(
      cols: 9,
      rows: _qs.length,
      at: (row, u) => at(offsets[row], lerpD(-0.05, 1.05, u)),
      color: (row, _, __) => _light(_qs[row]),
      smoothColors: false,
      space: OMeshColorSpace.linear,
    );
  },
  aspect: _aspect,
  tessellation: 8,
  knobs: const [
    Knob('Drop', 1, min: 0.8, max: 1.1),
    Knob('Curve', 2.1, min: 1.2, max: 2.6),
    Knob('Bloom', 1, min: 0.5, max: 1.4),
  ],
);
