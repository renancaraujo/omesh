import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

const double _aspect = 3 / 4;

const _bg = C(0xff020a09);

// The upper lobe: grey mint up to white.
const List<Color> _pale = [
  _bg,
  C(0xff04201d),
  C(0xff0d4c48),
  C(0xff23867d),
  C(0xff6cc8bb),
  C(0xffbdeee6),
  C(0xfffafffe),
];

// The lower lobe: saturated teal up to the same white.
const List<Color> _teal = [
  _bg,
  C(0xff02231f),
  C(0xff04544b),
  C(0xff079483),
  C(0xff2cc7b0),
  C(0xffa6efe2),
  C(0xfffafffe),
];

// Across the beam, in multiples of its half width, out from the middle.
const _out = [0.25, 0.52, 0.8, 1.1, 1.45, 1.85, 2.4, 3.5];

final List<double> _v = [for (final v in _out.reversed) -v, 0.0, ..._out];

final GalleryEntry vortexEntry = animated(
  'Narrows',
  'Every point of a widening beam is turned about its waist, more the nearer '
      'it lies, which curls the beam into an S. Near the waist the rows on one '
      'side close up into a hard edge.',
  (t, k) {
    // One slow breath: the waist closes, the light at it flares and the
    // lobes swing a little further round.
    final breath = 0.8 * math.sin(t * 0.75) + 0.2 * math.sin(t * 0.29 + 1.3);
    final pinch = k[1];
    final twist = k[0] * (1 + 0.1 * breath);
    final w0 = lerpD(0.11, 0.02, pinch) * (1 - 0.4 * breath);
    final flare = (1 + 1.4 * pinch) * (1 + 0.4 * breath);
    // How hard the near edge gets at the waist: a broad neck is softer.
    final hardness = 1 - 0.5 * math.pow(1 - pinch, 3);

    // Everything is laid out in units of the picture's height, and x is
    // divided by the aspect at the end, so the twist stays round.
    const mid = Offset(_aspect / 2, 0.5);
    const axis = -1.05;

    // Along the beam, from one end to the other (just past the corners of
    // the picture), with columns closer together near the waist.
    double along(double u) {
      final x = 2 * u - 1;
      return x * (0.3 + 0.45 * x * x);
    }

    // The beam's half width: a waist that opens into straight sides.
    double half(double s) {
      final g = 0.56 * s;
      return math.sqrt(w0 * w0 + g * g);
    }

    // Where a row sits across the beam. Near the waist the middle of the
    // beam leans over onto the near side, and the rows outside the beam on
    // that side close up into a hairline.
    double across(int row, double s) {
      final v = _v[row];
      final h = half(s);
      if (v >= -1) {
        final lean = 0.55 * bell(s, 0.12);
        // The far side never closes up, so the waist stays round.
        final far = math.sqrt(h * h + 0.045 * 0.045) - h;
        return h * (v - lean * (v + 1) * (_out.last - v) / _out.last) +
            far * math.max(v, 0);
      }
      final crisp = -h - 0.005 * (-v - 1) / (_out.last - 1);
      final hard = hardness * (1 - smooth(s.abs() / 0.16));
      return lerpD(v * h, crisp, hard);
    }

    // Every point turns about the waist, more the nearer it lies. The turn
    // depends only on the distance, so the S can never fold over.
    Offset place(double s, double y) {
      final r = math.sqrt(s * s + y * y);
      final a = axis + twist * (bell(r, 0.16) - 1);
      final ca = math.cos(a);
      final sa = math.sin(a);
      final x = mid.dx + s * ca - y * sa;
      return Offset(x / _aspect, mid.dy + s * sa + y * ca);
    }

    // How bright the beam is across it.
    double cross(double v) => 0.8 * bell(v, 0.7) + 0.2 * bell(v, 1.3);

    // And along it: a flare over the waist and a long fade to the corners.
    double exposure(double s) =>
        0.85 - 0.6 * smooth((s.abs() - 0.05) / 0.55) + flare * bell(s, 0.13);

    // Like film, the light runs up to white without ever stopping at it.
    double tone(double b) => 1 - math.exp(-1.6 * b);

    return surface(
      cols: 19,
      rows: _v.length,
      flow: true,
      bg: _bg,
      // Linear blending across the rows, which sit close together at the
      // edge; a smoothstep would stall at every one of them.
      smoothColors: false,
      at: (row, u) {
        final s = along(u);
        return place(s, across(row, s));
      },
      color: (row, col, u) {
        // The outermost rows are the background, so the beam has no rim.
        if (row == 0 || row == _v.length - 1) return _bg;
        final s = along(u);
        final b = tone(cross(_v[row]) * exposure(s));
        return mix(ramp(_teal, b), ramp(_pale, b), smooth(0.5 + s / 0.3));
      },
    );
  },
  knobs: const [
    Knob('Twist', 1.1, min: 0.6, max: 1.2),
    Knob('Pinch', 0.7),
  ],
  aspect: _aspect,
);
