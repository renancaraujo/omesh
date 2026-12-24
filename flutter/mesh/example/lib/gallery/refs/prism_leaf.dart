import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 4 / 5;

// The guides the background's rows are strung between, left to right, each
// a cubic curve from above the picture to below it, in a space as wide as
// the picture really is. They sit close together at the top and spread out
// lower down. The middle guide follows the leaf, so it is built with it.
const _farLeft = [
  Offset(-0.2, -0.1),
  Offset(-0.2, 0.3),
  Offset(-0.2, 0.7),
  Offset(-0.15, 1.12),
];
const _leftEdge = [
  Offset(0.01, -0.1),
  Offset(0.03, 0.3),
  Offset(0.05, 0.65),
  Offset(0.12, 1.12),
];
const _field = [
  Offset(0.3, -0.1),
  Offset(0.56, 0.1),
  Offset(0.86, 0.34),
  Offset(0.87, 1.12),
];
const _farRight = [
  Offset(0.9, -0.12),
  Offset(1, 0.2),
  Offset(1.1, 0.5),
  Offset(1.1, 1.12),
];

// Colours along a row, from the top down. The glow down the left edge:
// amber at the top, cream, then orange, red and magenta.
const _glow = <(double, Color)>[
  (0, C(0xffffb010)),
  (0.1, C(0xffffc018)),
  (0.25, C(0xffffd83a)),
  (0.33, C(0xffffeab0)),
  (0.42, C(0xfffff2e2)),
  (0.5, C(0xffffb878)),
  (0.56, C(0xffff7a38)),
  (0.62, C(0xffff3c40)),
  (0.74, C(0xffe0189c)),
  (0.88, C(0xffb0148e)),
  (1, C(0xff6a0c7a)),
];

// Where the glow falls off towards the leaf.
const _ember = <(double, Color)>[
  (0, C(0xffff6a30)),
  (0.2, C(0xffff3a5a)),
  (0.4, C(0xffe0409a)),
  (0.55, C(0xffff4060)),
  (0.65, C(0xffe8205a)),
  (0.8, C(0xffb0149a)),
  (1, C(0xff5c0c88)),
];

// The dark lane along the leaf's left flank.
const _dusk = <(double, Color)>[
  (0, C(0xffa01c78)),
  (0.2, C(0xff5a16a8)),
  (0.4, C(0xff3c12a8)),
  (0.6, C(0xff4410a0)),
  (0.8, C(0xff52109a)),
  (1, C(0xff520c86)),
];

// Under the leaf: what its tail and its lower end fade into.
const _under = <(double, Color)>[
  (0, C(0xff9a2ab0)),
  (0.25, C(0xff6a22c8)),
  (0.5, C(0xff5a2ad0)),
  (0.75, C(0xff7020bc)),
  (0.88, C(0xff62149c)),
  (1, C(0xff580c86)),
];

// The magenta lane along the leaf's right flank.
const _lane = <(double, Color)>[
  (0, C(0xff6a18b0)),
  (0.3, C(0xff7a20c4)),
  (0.5, C(0xff9a20bc)),
  (0.7, C(0xffb01aa4)),
  (1, C(0xff660c78)),
];

// The middle of the field on the right: it rises out of the violet at the
// top, runs cream down the right edge and turns red at the bottom.
const _crest = <(double, Color)>[
  (0, C(0xff6a1cb0)),
  (0.12, C(0xffa040b8)),
  (0.25, C(0xffd870b8)),
  (0.38, C(0xfff4a8c4)),
  (0.48, C(0xffffd8d4)),
  (0.58, C(0xfffff4ea)),
  (0.68, C(0xffffe2cc)),
  (0.78, C(0xffffa090)),
  (0.88, C(0xffff5060)),
  (1, C(0xffd01848)),
];

// Between the field and the dark beyond it.
const _plum = <(double, Color)>[
  (0, C(0xff4a1490)),
  (0.3, C(0xff9a28b4)),
  (0.6, C(0xffc82a9a)),
  (1, C(0xffd02060)),
];

// The deep blue of the top right corner.
const _night = <(double, Color)>[
  (0, C(0xff140a56)),
  (0.3, C(0xff1a0c62)),
  (0.6, C(0xff3a1488)),
  (1, C(0xff9a1870)),
];

Color Function(double) _ramp(List<(double, Color)> stops) =>
    (t) => _at(stops, t);

Color Function(double) _mixed(
  List<(double, Color)> a,
  List<(double, Color)> b,
  double amount,
) =>
    (t) => mix(_at(a, t), _at(b, t), amount);

// Each row of the background: the guide it starts from, how far it sits
// towards the next guide, and its colour along its length. The rows either
// side of the field's middle mix it with what lies beside it in steps,
// which shapes the field as a soft hump rather than a ridge.
final _stream = <(int, double, Color Function(double))>[
  (0, 0, _ramp(_glow)),
  (1, 0, _ramp(_glow)),
  (1, 0.4, _ramp(_ember)),
  (1, 0.64, _ramp(_dusk)),
  (1, 0.8, _ramp(_dusk)),
  (2, 0, _ramp(_under)),
  (2, 0.36, _ramp(_lane)),
  (2, 0.68, _mixed(_crest, _lane, 0.6)),
  (2, 0.84, _mixed(_crest, _lane, 0.22)),
  (2, 0.94, _mixed(_crest, _lane, 0.04)),
  (3, 0.03, _ramp(_crest)),
  (3, 0.09, _mixed(_crest, _plum, 0.12)),
  (3, 0.17, _mixed(_crest, _plum, 0.5)),
  (3, 0.27, _mixed(_plum, _night, 0.55)),
  (3, 0.38, _mixed(_plum, _night, 0.88)),
  (3, 0.5, _ramp(_night)),
  (3, 1, _ramp(_night)),
];

// The leaf's rows run its length side by side. Each sits at a fraction of
// the half-width on its side of the midline; negative is the lower left.
const _leafRows = [
  -2.0,
  -1.55,
  -1.25,
  -1.0,
  -0.75,
  -0.5,
  -0.25,
  0.05,
  0.4,
  0.75,
  1.15,
  1.6,
  2.1,
];

const _violet = C(0xff7a34dc);
const _royal = C(0xff3038e0);
const _electric = C(0xff1f74ff);
const _orchid = C(0xff8a30e0);
const _cyan = C(0xff0ad4ff);
const _aqua = C(0xffc4faff);

Offset _cubic(List<Offset> p, double t) {
  final s = 1 - t;
  return p[0] * (s * s * s) +
      p[1] * (3 * s * s * t) +
      p[2] * (3 * s * t * t) +
      p[3] * (t * t * t);
}

// The colour at t, between the two stops either side of it.
Color _at(List<(double, Color)> stops, double t) {
  for (var i = 1; i < stops.length; i++) {
    final (b, cb) = stops[i];
    if (t <= b) {
      final (a, ca) = stops[i - 1];
      return mix(ca, cb, (t - a) / (b - a));
    }
  }
  return stops.last.$2;
}

// A bell that is [sigma] wide before its peak and half that after it.
double _lopsided(double d, double sigma) => bell(d, d < 0 ? sigma : sigma / 2);

// The leaf's width along its length, 1 at the widest. Up to the widest
// point it mixes a round rise with a smoothstep, which starts thin, so the
// tail is long and fine; past it the width drops off to 0.15 at the end.
double _width(double u) {
  if (u <= 0.55) {
    final x = (u / 0.55).clamp(0.0, 1.0);
    return lerpD(x * (2 - x), x * x * (3 - 2 * x), 0.6);
  }
  final y = ((u - 0.55) / 0.45).clamp(0.0, 1.0);
  return 1 - 0.85 * y * y;
}

final GalleryEntry prismLeafEntry = stillLayers(
  'Maelstrom',
  'Rows run the length of a curved blue leaf with a cyan core; they fade out '
      'slowly up the tail and across the right flank, and keep an edge low on '
      'the left. Behind it, warm rows stream past on both sides, bunched at '
      'the top and spreading as they fall.',
  aspect: _aspect,
  (k) {
    final bend = 0.06 + k[0] * 0.16;
    final breadth = 0.7 + k[1] * 0.5;
    Offset place(Offset p) => Offset(p.dx / _aspect, p.dy);

    // The leaf's midline, a quadratic curve from the tail (top left) to the
    // lower end. The curve bows out by half as much as its control point is
    // moved.
    const tail = Offset(0.08, 0.062);
    const end = Offset(0.44, 0.97);
    final chord = end - tail;
    final across = Offset(chord.dy, -chord.dx) / chord.distance;
    final control = (tail + end) / 2 + across * (bend * 2);
    Offset mid(double u) =>
        tail * ((1 - u) * (1 - u)) +
        control * (2 * u * (1 - u)) +
        end * (u * u);
    Offset normal(double u) {
      final d = (control - tail) * (1 - u) + (end - control) * u;
      return Offset(d.dy, -d.dx) / d.distance;
    }

    // The background's middle guide follows the leaf through its body, and
    // above the shoulder it eases off to the right, which leaves the top
    // left corner to the glow.
    Offset middle(double t) {
      final u = lerpD(-0.14, 1.1, t);
      final above = math.max(0, 0.4 - u);
      return mid(u) + across * (0.75 * above * above);
    }

    Offset guide(int i, double t) => switch (i) {
          0 => _cubic(_farLeft, t),
          1 => _cubic(_leftEdge, t),
          2 => middle(t),
          3 => _cubic(_field, t),
          _ => _cubic(_farRight, t),
        };

    final streamMesh = surface(
      cols: 13,
      rows: _stream.length,
      flow: true,
      // Linear blends: smooth ones would hold each colour flat at every
      // column and terrace the glow down the left edge into blocks.
      smoothColors: false,
      // Orange next to violet stays clean in lab instead of going grey.
      space: OMeshColorSpace.lab,
      at: (row, t) {
        final (from, f, _) = _stream[row];
        return place(Offset.lerp(guide(from, t), guide(from + 1, t), f)!);
      },
      color: (row, _, t) => _stream[row].$3(t),
    );

    // The leaf, at a row's offset from the midline and a point u along it.
    final leftWidth = 0.08 * breadth;
    final rightWidth = 0.1 * breadth;
    Color leafColor(double offset, double u) {
      // Violet at the tail, royal blue in the body, electric blue lower down
      // and orchid at the very end, where it meets the magenta behind it.
      final body = mix(
        mix(
          mix(_violet, _royal, smooth(u / 0.3)),
          _electric,
          smooth((u - 0.25) / 0.5),
        ),
        _orchid,
        smooth((u - 0.74) / 0.22),
      );
      // A cyan core low in the leaf, nearer its left flank, and a smaller
      // overexposed spot inside it. Both fall off twice as fast below as
      // above, so no pale smear hangs under them. The rows are close
      // together across the core, so the linear blend between them leaves
      // no ridge.
      final core = _lopsided(u - 0.7, 0.18) * bell(offset + 0.4, 0.75);
      final hot = _lopsided(u - 0.73, 0.11) * bell(offset + 0.45, 0.4);
      final lit = mix(mix(body, _cyan, core), _aqua, hot * 0.85);
      // The left flank fades over a short way low down and a long way near
      // the tail; the right one fades slowly into the stream everywhere.
      final sharp = smooth((u - 0.3) / 0.3);
      final fromLeft = smooth(
        (offset - lerpD(-2, -1.8, sharp)) / lerpD(1.5, 0.95, sharp),
      );
      final fromRight = smooth((2.1 - offset) / 1.6);
      // A long fade up the tail and a shorter one at the lower end.
      final ends = smooth(u / 0.35) * smooth((1 - u) / 0.28);
      return fade(lit, fromLeft * fromRight * ends);
    }

    final leaf = surface(
      cols: 15,
      rows: _leafRows.length,
      // Linear too: smooth blends terrace the leaf into lengthwise bands.
      smoothColors: false,
      space: OMeshColorSpace.linear,
      // Each column is a straight line across the leaf, square to the
      // midline.
      at: (row, u) {
        final offset = _leafRows[row];
        final side = offset < 0 ? leftWidth : rightWidth;
        return place(mid(u) + normal(u) * (offset * side * _width(u)));
      },
      color: (row, _, u) => leafColor(_leafRows[row], u),
    );

    return [streamMesh, leaf];
  },
  knobs: const [Knob('Bend', 0.5), Knob('Breadth', 0.6)],
);
