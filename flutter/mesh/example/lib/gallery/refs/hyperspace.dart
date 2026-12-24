import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 4 / 5;

/// The point everything falls into, in units of the picture's height.
const _core = Offset(0.36, 0.47);

const _ink = C(0xff04020c);
const _hot = C(0xfffffbff);

/// The library premultiplies, so any colour at opacity 0 is the same
/// see-through.
const _clear = C(0x00000000);

/// Each light as it gets stronger, from black through its full colour to
/// white.
const List<Color> _violet = [
  _ink,
  C(0xff1c0a54),
  C(0xff4a14cc),
  C(0xff7a2cff),
  C(0xff9c4cff),
  C(0xffdcc0ff),
  _hot,
];
const List<Color> _blue = [
  _ink,
  C(0xff0c1658),
  C(0xff2040d8),
  C(0xff4468ff),
  C(0xff8aa8ff),
  C(0xffdee8ff),
  _hot,
];
const List<Color> _pink = [
  _ink,
  C(0xff480c38),
  C(0xffb82680),
  C(0xffff4ca8),
  C(0xffff9ccc),
  C(0xffffdef0),
  _hot,
];
const List<Color> _peach = [
  _ink,
  C(0xff481404),
  C(0xffc83c08),
  C(0xffff6a16),
  C(0xffffa660),
  C(0xffffdcc4),
  _hot,
];

/// One streak: the direction it leaves the picture in (degrees round the
/// core, clockwise from the right), its light, and how far up that light
/// it is.
typedef _Row = (double angle, List<Color> light, double level);

/// The three sheets, each a run of light from black to black. These are
/// the stops; streaks are filled in between them. The first pours in from
/// the upper left, with an overexposed band at each side; the second is a
/// narrow one at the upper right; the third comes up from the lower right,
/// with one overexposed band. The white bands of the first and third have
/// a fringe of peach and orange hairlines, and every sheet edge that meets
/// the dark is lit.
const _keys = <List<_Row>>[
  [
    (167, _violet, 0),
    (167.8, _peach, 0.68),
    (168.4, _peach, 0.44),
    (169, _peach, 0.74),
    (169.7, _peach, 0.52),
    (170.6, _peach, 0.8),
    (171.6, _violet, 0.93),
    (180, _violet, 0.92),
    (181.2, _pink, 0.74),
    (183, _violet, 0.46),
    (200, _violet, 0.4),
    (214, _violet, 0.46),
    (228, _violet, 0.41),
    (238.5, _violet, 0.43),
    (240.5, _pink, 0.6),
    (243, _violet, 0.45),
    (260, _violet, 0.5),
    (261.5, _pink, 0.76),
    (262.6, _blue, 0.93),
    (268, _blue, 0.92),
    (269.4, _blue, 0.74),
    (273, _blue, 0.46),
    (280, _blue, 0.4),
    (281.5, _blue, 0.7),
    (282, _blue, 0),
  ],
  [
    (291.5, _blue, 0),
    (292, _blue, 0.66),
    (293, _blue, 0.42),
    (300, _violet, 0.48),
    (302.5, _blue, 0.82),
    (306, _blue, 0.46),
    (310.5, _violet, 0.8),
    (314, _violet, 0.46),
    (320.5, _blue, 0.4),
    (322.1, _violet, 0.66),
    (322.6, _violet, 0),
  ],
  [
    (359.5, _violet, 0),
    (360.3, _peach, 0.64),
    (360.9, _peach, 0.42),
    (361.6, _peach, 0.56),
    (362.6, _violet, 0.42),
    (378, _violet, 0.47),
    (380, _pink, 0.62),
    (382, _pink, 0.8),
    (383.4, _violet, 0.93),
    (392, _violet, 0.92),
    (393, _peach, 0.8),
    (393.6, _peach, 0.56),
    (394.3, _peach, 0.72),
    (395.2, _violet, 0.45),
    (408, _violet, 0.43),
    (418, _violet, 0.45),
    (430, _violet, 0.47),
    (440, _violet, 0.43),
    (452, _violet, 0.42),
    (464, _violet, 0.36),
    (469.6, _violet, 0.36),
    (470.8, _pink, 0.66),
    (471.3, _violet, 0),
  ],
];

/// The light the streaks of each sheet draw together into at the core.
const List<List<Color>> _hearts = [_violet, _blue, _violet];

/// How far apart, in degrees, streaks of middling light are.
const _spacing = 1.27;

/// Streaks between two stops of a sheet, touching, each a little brighter
/// or dimmer than the next. Here and there they crowd together, finer and
/// climbing towards white; across a band of white they are white, peach
/// and lilac. None at the dark edges or in a fringe, which are placed by
/// hand.
List<_Row> _fill(int s, _Row from, _Row to) {
  final (a0, light, l0) = from;
  final (a1, _, l1) = to;
  if (math.min(l0, l1) < 0.08 || a1 - a0 < 1.2) return [];
  final blaze = math.min(l0, l1) > 0.85;
  final other = identical(light, _blue) ? _violet : _blue;
  final out = <_Row>[];
  var a = a0;
  for (var n = 0;; n++) {
    final slot = (a0 * 10).round() * 64 + n;
    double h(int purpose) => hash(s * 16 + purpose, slot);
    // Where the streaks crowd together, from 0 to 1.
    final crowd = noise(a / 5, s * 16 + 5);
    final base = lerpD(l0, l1, (a - a0) / (a1 - a0));
    final step = blaze
        ? 0.45
        : lerpD(1.5, 0.5, crowd) * lerpD(1, 0.7, smooth((base - 0.4) / 0.35));
    a += _spacing * step * (0.7 + 0.6 * h(1));
    if (a > a1 - 0.25) break;
    final level =
        lerpD(l0, l1, (a - a0) / (a1 - a0)) + 0.36 * math.pow(crowd, 4);
    final pick = h(2);
    final lift = h(3);
    out.add(
      blaze
          ? switch (pick) {
              < 0.18 => (a, _peach, 0.8 + 0.08 * lift),
              < 0.24 => (a, _pink, 0.82 + 0.08 * lift),
              < 0.4 => (a, light, 0.82 + 0.06 * lift),
              _ => (a, light, 0.92 + 0.08 * lift),
            }
          : switch (pick) {
              < 0.07 => (a, light, 0.74 + 0.12 * lift),
              < 0.12 => (a, _pink, level + 0.05 + 0.1 * lift),
              < 0.24 => (a, other, level + 0.04 + 0.12 * lift),
              _ => (a, light, level - 0.08 + 0.2 * lift),
            },
    );
  }
  return out;
}

/// Every streak of each sheet: its stops, with streaks filled in.
final List<List<(double, List<Color>, double)>> _sheets = [
  for (final (s, keys) in _keys.indexed)
    [
      for (var i = 0; i < keys.length; i++) ...[
        keys[i],
        if (i + 1 < keys.length) ..._fill(s, keys[i], keys[i + 1]),
      ],
    ],
];

/// One pink hairline crossing the dark at the lower left.
const _lone = 506.0;

double _rad(double degrees) => degrees * math.pi / 180;

/// How long the handles of a streak are where it leaves the core (at no
/// Swirl; it grows with Swirl) and where it leaves the picture. The
/// short one puts the bend near the core. The long one reaches back to
/// near the core too, which spreads the bend over enough of the curve that
/// the library's even cuts along it stay smooth.
const _hookHandle = 0.07;
const _endHandle = 0.85;

final GalleryEntry hyperspaceEntry = stillLayers(
  'Hyperspace',
  'Some 270 streaks pour into a bright point in three sheets, one row '
      'each: a single curve that hooks into the point, hardest along the '
      'edge that borders the dark, a little brighter or dimmer than its '
      'neighbours and brighter towards the core. A small disc fading from '
      'white sits on the point.',
  aspect: _aspect,
  tessellation: 28,
  (k) {
    final swirl = k[0];
    // How far round from straight out a streak leaves the core, and how far
    // out its first handle reaches.
    final hook = _rad(100 * swirl);
    final hookReach = _hookHandle * (1 + 1.4 * swirl);
    // How much more the streaks along the edge by the dark hook, so near
    // the core a sheet narrows.
    final narrow = 0.38 * swirl;
    // How far past straight out a streak is heading as it leaves the
    // picture.
    final lean = _rad(6 * swirl);
    final drift = const Offset(0.025, -0.015) * swirl;
    const reach = 1.0;
    Offset dir(double a) => Offset(math.cos(a), math.sin(a));

    // A streak of sheet [s] that leaves the picture at [angle] degrees: one
    // curve from the core out past the frame.
    Offset streak(int s, double angle, double t) {
      final to = _sheets[s].last.$1;
      final theta = _rad(angle);
      final phi = theta + hook + narrow * _rad(math.max(0, to - angle));
      final out = _core + dir(theta) * reach + drift;
      final c1 = _core + dir(phi) * hookReach;
      final c2 = out - dir(theta - lean) * _endHandle;
      final v = 1 - t;
      final p = _core * (v * v * v) +
          c1 * (3 * t * v * v) +
          c2 * (3 * t * t * v) +
          out * (t * t * t);
      return Offset(p.dx / _aspect, p.dy);
    }

    // A mesh takes at most 40 rows, so long lists of rows go into several
    // meshes that share their edge rows.
    final meshes = <OMeshRect>[];
    void add(
      int s,
      List<_Row> rows,
      List<double> us,
      Color Function(_Row row, int col) color, {
      OMeshColorSpace? space,
    }) {
      final parts = (rows.length - 2) ~/ 39 + 1;
      for (var i = 0; i < parts; i++) {
        final start = (rows.length - 1) * i ~/ parts;
        final end = (rows.length - 1) * (i + 1) ~/ parts + 1;
        meshes.add(
          surface(
            cols: us.length,
            rows: end - start,
            us: us,
            smoothColors: false,
            space: space,
            bg: meshes.isEmpty ? _ink : null,
            at: (row, u) => streak(s, rows[start + row].$1, u),
            color: (row, col, u) => color(rows[start + row], col),
          ),
        );
      }
    }

    for (final (s, rows) in _sheets.indexed) {
      add(s, rows, const [0, 1], (row, col) {
        final (_, light, level) = row;
        // Every streak is brighter at the core and dimmer past the frame,
        // except the white ones, which stay white; the dark edges stay
        // dark all the way.
        final lit = smooth(level / 0.2);
        if (col == 0) {
          // At the core the streaks of a sheet also draw together in
          // colour, so where they are thinner than a pixel they do not
          // speckle.
          final own = ramp(light, level + 0.2 * lit);
          return mix(own, ramp(_hearts[s], 0.9), 0.3 * lit);
        }
        final dim = 0.16 * (1 - smooth((level - 0.7) / 0.22));
        return ramp(light, level - dim * lit);
      });
    }

    // The lone hairline is see-through near the core and at full strength
    // where it is wide enough not to break up.
    add(
      2,
      const [
        (_lone - 0.4, _pink, 0),
        (_lone, _pink, 0.7),
        (_lone + 0.4, _pink, 0),
      ],
      const [0.25, 0.45, 1.0],
      (row, col) => row.$3 == 0 || col == 0 ? _clear : ramp(row.$2, row.$3),
      // The library mixes colours with their opacity already applied, so a
      // fade towards see-through is a fade towards black; mixed in lab that
      // black arrives early and leaves a dark edge. Linear mixing keeps the
      // edge clean.
      space: OMeshColorSpace.linear,
    );

    // The bloom: white on the point, falling off through pink and violet
    // over a tenth of the picture's height.
    const radii = [0.0, 0.0035, 0.009, 0.02, 0.038, 0.065, 0.11];
    const alpha = [1.0, 1.0, 0.85, 0.5, 0.22, 0.08, 0.0];
    const glow = [
      _hot,
      _hot,
      C(0xffffd8fa),
      C(0xffe070ff),
      C(0xff9a40ff),
      C(0xff6a20e0),
      C(0xff6a20e0),
    ];
    return [
      ...meshes,
      polar(
        segments: 4,
        rings: radii.length,
        squash: _aspect,
        smoothColors: false,
        space: OMeshColorSpace.linear,
        center: (_) => Offset(_core.dx / _aspect, _core.dy),
        radius: (ring, _) => radii[ring] / _aspect,
        color: (ring, _, __) => fade(glow[ring], alpha[ring]),
      ),
    ];
  },
  knobs: const [Knob('Swirl', 0.75)],
);
