import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

const double _aspect = 1 / 2;

// Lengths are in picture widths, so y runs down to 1 / _aspect.
//
// The front is a gently tilted line with one smooth step in it. Walking
// along it from the right (u < 0) to the left (u > 0), the step carries the
// line down by twice [_drop] and pushes it right by up to twice the reach.
// Where the reach outruns the walk, the line doubles back on itself: the S.
// Its turns are spread over [_stepLength], which keeps them open.
const _neck = Offset(0.364, 0.83);
const _stepLength = 0.75;
const _drop = 0.345;
const _tilt = 0.063;

// The reach, as a share of the step length, across the Bend knob: a lazy S
// at the bottom of the range; past 1 the waist leans back.
const _bendMin = 0.85;
const _bendMax = 1.25;

// Every row is the front slid along one slant: down and right on the hot
// side, up and left on the cold side. The slant leans further than the
// waist does, by [_slantPastWaist], so it is never parallel to the front
// and no two rows can cross. Where the front runs across the slant, on the
// two bends, the rows spread out; through the waist, which runs closer to
// it, they crowd together. So the ramp blooms on the bends and pinches at
// the waist, and the far rows, the fall into black, keep the S's shape.
const double _slantPastWaist = 28 * math.pi / 180;

// Right at the front, part of each step is square to it instead, which
// keeps the white soft where the waist pinches. The share fades with
// distance, never faster than a row moves out, so no row overtakes the
// next.
const _square = 0.6;
const _squareFades = 0.08;

// Along the lower arm the bands near the front widen, by up to [_bloom]
// at full Spread, while the far fall into black keeps its length: the
// extra width is gathered over the first [_bloomDepth] of the slide.
const _bloom = 0.2;
const _bloomDepth = 0.15;

// Behind the waist the far hot rows slide a share [_tuck] less (never so
// much less that one overtakes the next), so the black comes in close
// there: a wedge between the two red lobes, pointing at the waist.
const _tuck = 0.25;

// Every row: how far it sits from the front, in picture widths along the
// slant (cold side negative), and its colour. The ramp only passes through
// each hue: no colour is held, and the white peaks right at the front.
const _rows = <(double, Color)>[
  (-1.5, C(0xff000000)),
  (-0.7, C(0xff030304)),
  (-0.52, C(0xff0b0b0b)),
  (-0.42, C(0xff18181a)),
  (-0.345, C(0xff2c2b2f)),
  (-0.28, C(0xff444148)),
  (-0.225, C(0xff615f65)),
  (-0.18, C(0xff818085)),
  (-0.14, C(0xffa2a2a4)),
  (-0.105, C(0xffc0c0c1)),
  (-0.075, C(0xffd7d7d6)),
  (-0.05, C(0xffe8e7e4)),
  (-0.028, C(0xfff4f2ec)),
  (0, C(0xfffffbee)),
  (0.016, C(0xfffef3d3)),
  (0.034, C(0xfffde9b2)),
  (0.054, C(0xfffdde8d)),
  (0.076, C(0xfffdd367)),
  (0.1, C(0xfffcbf49)),
  (0.125, C(0xfffba73c)),
  (0.151, C(0xfffa8d35)),
  (0.178, C(0xfff97231)),
  (0.206, C(0xfff75b2b)),
  (0.235, C(0xfff44324)),
  (0.265, C(0xffef2e1f)),
  (0.296, C(0xffe61b19)),
  (0.328, C(0xffd71015)),
  (0.362, C(0xffc40d12)),
  (0.398, C(0xffae0b0f)),
  (0.437, C(0xff93090d)),
  (0.48, C(0xff76080b)),
  (0.528, C(0xff560608)),
  (0.58, C(0xff3b0405)),
  (0.638, C(0xff250303)),
  (0.7, C(0xff160202)),
  (0.77, C(0xff0c0101)),
  (0.85, C(0xff060000)),
  (0.95, C(0xff030000)),
  (1.1, C(0xff000000)),
  (2, C(0xff000000)),
];

// Where the columns sit along the front: closest together at the turns.
const _us = [
  -2.4, -1.7, -1.2, -0.85, -0.58, -0.36, -0.15, //
  0.06, 0.28, 0.52, 0.8, 1.15, 1.65, 2.5,
];

final GalleryEntry thermalEntry = still(
  'Isotherm',
  'One S: a line with a smooth step that doubles back on itself. Rows '
      'stack on both sides, grey up to white, then yellow, orange and red '
      'down to black, each one the S slid along the same slant, so they '
      'crowd through the waist and spread on the bends.',
  (k) {
    final reach = _stepLength * lerpD(_bendMin, _bendMax, k[0]);
    final spread = k[1];

    Offset front(double u) {
      final step = _tanh(u / _stepLength);
      return Offset(
        _neck.dx - u + reach * step,
        _neck.dy + _tilt * u + _drop * step,
      );
    }

    // The slant: the waist's direction at the middle of the step, where it
    // leans most, turned further towards the hot side.
    const e = 0.001;
    final waist = front(e) - front(-e);
    final lean = math.atan2(waist.dx, waist.dy) + _slantPastWaist;
    final slant = Offset(math.sin(lean), math.cos(lean));

    Offset row(double u, double p) {
      final t = front(u + e) - front(u - e);
      final normal = Offset(t.dy, -t.dx) / t.distance;
      final square = _square / (1 + p.abs() / _squareFades);
      final away = normal * square + slant * (1 - square);
      // Zero through the waist, full along the lower arm.
      final bloom = _bloom * spread * smooth((u - 0.1) / 0.9);
      final extra = bloom * (1 - math.exp(-p.abs() / _bloomDepth));
      // Around the waist, and only for far rows.
      final tuck = p > 0 ? _tuck * bell(u - 0.1, 0.45) * smooth(p / 0.6) : 0;
      return front(u) + away * (p * (1 - tuck) + p.sign * extra);
    }

    return surface(
      cols: _us.length,
      rows: _rows.length,
      us: _us,
      flow: true,
      // Straight blends between rows: the ramp is sampled finely enough
      // that it needs no easing, and easing would show every row.
      smoothColors: false,
      bg: black,
      at: (r, u) {
        final p = row(u, _rows[r].$1);
        return Offset(p.dx, p.dy * _aspect);
      },
      color: (r, _, __) => _rows[r].$2,
    );
  },
  knobs: const [Knob('Bend', 0.75), Knob('Spread', 0.5)],
  aspect: _aspect,
);

double _tanh(double x) => 1 - 2 / (math.exp(2 * x) + 1);
