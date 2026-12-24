import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 4 / 3;
const _bg = C(0xff100c12);
const _white = C(0xfffff7f4);
const _blush = C(0xffffa8d4);
const _magenta = C(0xffd844c8);
const _dusk = C(0xffa62fd8);
const _haze = C(0xff4c1680);
const _lilac = C(0xff7426c4);
const _glint = C(0xffffe2bc);

// Where the source sits.
const _cx = 0.51;
const _top = 0.4;

// The two halves of the bell: how far it carries a lane, how much later it
// starts and how steeply it bends. The left opens later and further, the
// right sooner and wider.
const ({double bend, double late, double lift}) _bellLeft =
    (lift: 0.435, late: 0.04, bend: 1.16);
const ({double bend, double late, double lift}) _bellRight =
    (lift: 0.373, late: 0.0, bend: 1.0);

// One column of the bundle. `s` places it across the stem: -1 and 1 are
// about the stem's edges, and the bell carries a lane out by the square of
// it. Each stream is two warm lanes, `stream` being its number; the rest,
// with -1, are the violet between streams.
typedef _Lane = ({double s, Color color, int stream, double burn});

// A violet lane; [burn] is how pale it runs by the source.
_Lane _gap(double s, int color, double burn) =>
    (s: s, color: C(color), stream: -1, burn: burn);

// The two warm lanes of stream [n], [half] either side of [s], so that
// its warm middle is broad.
List<_Lane> _warm(int n, double s, double half, int color) => [
      (s: s - half, color: C(color), stream: n, burn: 1),
      (s: s + half, color: C(color), stream: n, burn: 1),
    ];

// Five streams, each violet at its edges and warm in its middle, with a
// channel splitting the two on the left from the three on the right. They
// differ a little in width and spacing, the middle two on the right running
// close together.
final List<({double burn, Color color, double s, int stream})> _lanes = [
  _gap(-1, 0xff7a24c8, 0.1),
  ..._warm(0, -0.75, 0.045, 0xffff9a4c),
  _gap(-0.54, 0xffa02ad6, 0.35),
  ..._warm(1, -0.39, 0.025, 0xffff7e9a),
  _gap(-0.22, 0xff6a2cb0, 0.25),
  _gap(0.03, 0xff6a2cb0, 0.25),
  ..._warm(2, 0.2, 0.035, 0xffffa05a),
  _gap(0.36, 0xffb030d0, 0.45),
  ..._warm(3, 0.53, 0.045, 0xffff8c5e),
  _gap(0.75, 0xff9a28d6, 0.3),
  ..._warm(4, 0.95, 0.025, 0xffff7cb2),
  _gap(1.18, 0xff7a24c8, 0.1),
];

// Where each stream's first warm lane is.
final List<int> _firsts = [
  for (var n = 0; n < 5; n++) _lanes.indexWhere((lane) => lane.stream == n),
];

// Each stream sends a streak of light down every [_cycle] seconds, the
// streams out of step by [_stagger], so that three to five are on their way.
const _cycle = 14.0;
const _stagger = [0.0, 8.4, 2.8, 11.2, 5.6];
const _speed = 0.13;

// A streak's rows, as (distance behind its head, brightness): a soft front
// and a long tail.
const _trail = [
  (-0.42, 0.0),
  (-0.28, 0.3),
  (-0.13, 0.75),
  (0.0, 1.0),
  (0.08, 0.0),
];

// The glow outside the bundle, as (distance out, strength), falling off in
// straight lines so that it has no rings.
const _falloff = [
  (0.0, 1.0),
  (0.5, 0.66),
  (1.2, 0.3),
  (2.2, 0.08),
  (3.6, 0.0),
];

// The source, a white smear the streams pour from: rings that are wide and
// flat by the core and rounder further out, as (half-width, height above,
// depth below, colour), so that it fades up quickly and reaches down into
// the streams. They blend in straight lines so the falloff has no shelves.
const _bloom = [
  (0.0, 0.0, 0.0, C(0xfffffaf8)),
  (0.04, 0.007, 0.014, C(0xfffff6f6)),
  (0.058, 0.014, 0.03, C(0xd8ffe0f4)),
  (0.075, 0.024, 0.05, C(0x80e090f0)),
  (0.1, 0.04, 0.075, C(0x40b050e0)),
  (0.13, 0.06, 0.1, C(0x209840dc)),
  (0.17, 0.09, 0.13, C(0x0e8a34d4)),
  (0.23, 0.13, 0.18, C(0x057a28c8)),
  (0.32, 0.2, 0.25, C(0x016a20c0)),
  (0.45, 0.3, 0.35, C(0x006a20c0)),
];

final GalleryEntry soulStreamsEntry = animatedLayers(
  'Exhale',
  'Five streams pour from a white smear as one straight stem, each violet at '
      'its edges and warm in its middle, until the bell opens and carries the '
      'outer ones to the corners. Streaks of light slide down them in turn.',
  (t, k) {
    final flare = k[0];
    final haze = k[1];
    final bellAt = _top + 0.16 - 0.08 * flare;
    final reach = 0.35 + 1.3 * flare + 1.6 * flare * flare * flare;
    final power = 3.3 - 1.1 * flare;

    // Past [bellAt] the bell opens and carries each lane out by the square
    // of where it sits.
    double x(double s, double y) {
      final a = s.abs();
      final side = s < 0 ? _bellLeft : _bellRight;
      final stem = 0.048 + 0.1 * math.max(0.0, y - _top);
      final from = bellAt + side.late;
      final u = math.max(0, y - from) / (1.05 - from);
      final bell = side.lift * math.pow(u, side.bend * power);
      return _cx + s.sign * (a * stem + (0.5 * a + a * a) * bell * reach);
    }

    // A warm lane is white-hot by the source, then a pale tint of its own
    // colour, then its colour.
    Color warm(_Lane lane, double y) => ramp(
          [_white, _white, mix(_white, lane.color, 0.55), lane.color],
          (y - _top) / 0.14,
        );

    Color tone(_Lane lane, double y) {
      // The violet lanes run pale by the source as far as they burn; the
      // warm ones cool to magenta and violet near the bottom. Everything
      // fades in just above the source, under the smear.
      final color = lane.stream < 0
          ? mix(lane.color, _blush, lane.burn * (1 - smooth((y - _top) / 0.1)))
          : ramp([warm(lane, y), _magenta, _dusk], (y - 0.79) / 0.27);
      return fade(color, smooth((y - _top + 0.03) / 0.035));
    }

    final streams = vbands(
      [
        for (final lane in _lanes)
          Edge((y) => x(lane.s, y), (y) => tone(lane, y)),
      ],
      ys: const [
        _top - 0.03,
        _top + 0.015,
        _top + 0.08,
        _top + 0.16,
        0.66,
        0.76,
        0.88,
        1.05,
      ],
      space: OMeshColorSpace.linear,
    );

    // A violet glow around the bundle, carrying on from its outer edges;
    // Haze widens it and lengthens its tail.
    final spread = 0.025 + 0.07 * haze;
    double halo(double d, double y) {
      final edge = x(d < 0 ? _lanes.first.s : _lanes.last.s, y);
      return edge + d * spread * (1 + 2.5 * smooth((y - bellAt) / 0.45));
    }

    Color glow(int i, double y) {
      final (_, strength) = _falloff[i];
      final edge = tone(_lanes.first, y);
      final color = mix(edge, mix(_haze, _lilac, haze), i / 2);
      final rise = smooth((y - _top + 0.02) / 0.08);
      return fade(color, math.pow(strength, 1.6 - haze) * rise);
    }

    final envelope = vbands(
      [
        for (var i = _falloff.length - 1; i >= 0; i--)
          Edge((y) => halo(-_falloff[i].$1 - 0.0001, y), (y) => glow(i, y)),
        for (var i = 0; i < _falloff.length; i++)
          Edge((y) => halo(_falloff[i].$1 + 0.0001, y), (y) => glow(i, y)),
      ],
      ys: const [_top - 0.02, _top + 0.1, 0.64, 0.82, 1.05],
      smoothColors: false,
      space: OMeshColorSpace.linear,
    );

    // How far down lane [s] a streak is once it has run [arc] from the
    // source, measured on screen so that it keeps one speed as the lane
    // bends out.
    double travelled(double s, double arc) {
      var y = _top;
      var left = math.max(0, arc);
      while (y < 1.6) {
        final dx = (x(s, y + 0.02) - x(s, y)) * _aspect;
        final step = math.sqrt(dx * dx + 0.0004);
        if (step >= left) return y + 0.02 * left / step;
        left -= step;
        y += 0.02;
      }
      return y;
    }

    // A streak on a stream: its own warm colour, brightened, with a soft
    // front and a long tail, that slides down and leaves the picture
    // before its next turn.
    OMeshRect? streak(int n) {
      final first = _firsts[n];
      final lane = _lanes[first];
      final s = (lane.s + _lanes[first + 1].s) / 2;
      final phase = (t + _stagger[n]) / _cycle;
      final head = (phase - phase.floorToDouble()) * _cycle * _speed - 0.05;
      final ys = [for (final (d, _) in _trail) travelled(s, head + d)];
      final tail = ys.first;
      final xTail = x(s, tail);
      if (tail > 1.12 || xTail < -0.12 || xTail > 1.12) return null;
      final light = smooth(head / 0.12);
      return surface(
        cols: 3,
        rows: _trail.length,
        flow: true,
        space: OMeshColorSpace.linear,
        at: (row, u) {
          // Out to either side along the stream's normal, most of the way
          // to the violet but never wider than a stream, however far the
          // bell spreads the lanes.
          final y = ys[row];
          final side = u < 0.5 ? _lanes[first - 1].s : _lanes[first + 2].s;
          final room = (x(side, y) - x(s, y)).clamp(-0.08, 0.08);
          final h = 0.8 * room * (u - 0.5).abs() * 2;
          final m = (x(s, y + 0.001) - x(s, y - 0.001)) / 0.002;
          final norm = 1 + m * m;
          return Offset(x(s, y) + h / norm, y - m * h / norm);
        },
        color: (row, col, _) {
          // Brighter than the stream where it is warm, and warm again where
          // the stream has cooled.
          final y = ys[row];
          final glint = 0.55 * (1 - smooth((y - 0.68) / 0.22));
          final color = mix(warm(lane, y), _glint, glint);
          return fade(color, col == 1 ? 0.95 * light * _trail[row].$2 : 0);
        },
      );
    }

    // Near black above, a violet glow over the lower half that Haze fills
    // out.
    final under = mix(_bg, const C(0xff6a1cc0), 0.08 + 0.92 * haze);
    final backdrop = polar(
      segments: 4,
      rings: 4,
      squash: 0.9,
      bg: _bg,
      space: OMeshColorSpace.linear,
      center: (_) => const Offset(_cx, 1.02),
      radius: (ring, _) => const [0.0, 0.4, 0.85, 1.6][ring],
      color: (ring, _, __) => [
        under,
        mix(_bg, under, 0.55),
        mix(_bg, under, 0.12),
        _bg,
      ][ring],
    );

    // A faint warm haze on the right edge in the lower half.
    final rust = polar(
      segments: 4,
      rings: 2,
      squash: _aspect,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      center: (_) => const Offset(1.08, 0.72),
      radius: (ring, _) => 0.45 * ring,
      color: (ring, _, __) => fade(const C(0xffc0502c), 0.15 - 0.15 * ring),
    );

    final bloom = surface(
      cols: 5,
      rows: _bloom.length,
      closed: true,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      at: (ring, u) {
        final (w, up, down, _) = _bloom[ring];
        final sin = math.sin(tau * u);
        return Offset(
          _cx + w * math.cos(tau * u),
          _top + 0.004 + sin * (sin < 0 ? up : down),
        );
      },
      color: (ring, _, __) => _bloom[ring].$4,
    );

    return [
      backdrop,
      rust,
      envelope,
      streams,
      for (var n = 0; n < _firsts.length; n++)
        if (streak(n) case final s?) s,
      bloom,
    ];
  },
  knobs: const [Knob('Flare', 0.5), Knob('Haze', 0.5)],
  tessellation: 10,
  aspect: _aspect,
);
