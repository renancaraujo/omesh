import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// The flow out of the end of a pipe that points down, as a mesh whose rows
/// are its streamlines.
///
/// It is the conformal map z = w + e^w, with w = phi + i psi: phi runs along
/// the flow and psi across it. Each row keeps one psi, so rows never cross.
/// psi = 0 runs down the middle and the walls of the pipe are at psi = ±pi.
/// Inside the pipe (phi far below zero) the rows are straight and [scale]
/// apart per unit of psi; around phi = 0 they bend, and far out each one
/// leaves at the angle psi from straight down.
///
/// The pipe is centred across the picture with its mouth [mouth] down it.
/// Columns: one above the picture, [pipe] more evenly down the pipe to
/// phi = -1.6, then [flare] more evenly in phi out to where the flow has gone
/// [reach] picture heights past the mouth. Even steps in phi crowd them
/// where the rows bend. [color] also gets the spread there, |dz/dw|: 1 in
/// the pipe, growing as the rows part.
OMeshRect _spill({
  required double mouth,
  required double scale,
  required List<double> psis,
  required int pipe,
  required int flare,
  required Color? Function(int row, double phi, double spread) color,
  double reach = 0.5,
  Color? bg,
  bool smoothColors = true,
}) {
  const open = -1.6;
  final top = -(mouth + 0.06) / scale;
  final end = math.log(reach / scale);
  final phis = [
    for (var i = 0; i < pipe; i++) lerpD(top, open, i / pipe),
    for (var i = 0; i <= flare; i++) lerpD(open, end, i / flare),
  ];
  double phiOf(double u) => lerpD(top, end, u);
  return surface(
    cols: phis.length,
    rows: psis.length,
    us: [for (final p in phis) (p - top) / (end - top)],
    flow: true,
    bg: bg,
    smoothColors: smoothColors,
    at: (row, u) {
      final phi = phiOf(u);
      final psi = psis[row];
      final e = math.exp(phi);
      return Offset(
        0.5 + scale * (psi + e * math.sin(psi)) / _aspect,
        mouth + scale * (phi + e * math.cos(psi)),
      );
    },
    color: (row, col, u) {
      final phi = phiOf(u);
      final psi = psis[row];
      final e = math.exp(phi);
      final dx = 1 + e * math.cos(psi);
      final dy = e * math.sin(psi);
      return color(row, phi, math.sqrt(dx * dx + dy * dy));
    },
  );
}

/// Turns a streamline's nominal angle into the one it is given: about the
/// same when small, but never past 1.55, short of level (pi/2), so however
/// far the flare opens the outer rows still slope down.
double _bend(double psi) =>
    psi / math.pow(1 + math.pow(psi.abs() / 1.55, 4), 0.25);

/// How light of a given strength shows: deep red when faint, to almost
/// white where it is strongest. [warm] leans it towards amber.
Color _film(double light, double warm) {
  const crimson = [
    C(0x00c0141e),
    C(0x40600810),
    C(0xa08a0a16),
    C(0xffc8102a),
    C(0xffff3a3a),
    C(0xffff8a80),
    C(0xffffd4d0),
    C(0xfffff4f2),
  ];
  const amber = [
    C(0x00e0501a),
    C(0x40701c08),
    C(0xa0902808),
    C(0xffd8400e),
    C(0xffff6a1a),
    C(0xffffa040),
    C(0xffffdcae),
    C(0xfffff6ea),
  ];
  final x = light / 1.2;
  return mix(ramp(crimson, x), ramp(amber, x), warm);
}

/// How far apart the pulses of light on one stream are, in picture heights
/// down the pipe.
const _wave = 1.0;

/// A soft bright stretch every [_wave] along a stream, uneven in strength,
/// at [run] along it; [seed] staggers one stream from the next. Smooth in
/// [run], so the light never jumps.
double _pulse(double run, int seed) {
  final x = run / _wave + hash(seed, 1);
  final p = math.pow(0.5 + 0.5 * math.cos(tau * x), 2).toDouble();
  return p * (0.3 + 0.7 * noise(x * 0.6, seed));
}

/// One row, from the middle outward: its nominal angle (the hairline is at
/// 1), how strong its light is in the pipe and out in the open, how warm it
/// is, and which stream it belongs to (rows of one stream pulse together).
typedef _Row = ({
  double psi,
  double inside,
  double out,
  double warm,
  int stream,
});

/// The rows on both sides of the middle; the left side's streams are
/// numbered apart from the right's, so the two sides pulse out of step.
List<_Row> _mirror(List<_Row> half) => [
      for (final r in half.reversed.take(half.length - 1))
        (
          psi: -r.psi,
          inside: r.inside,
          out: r.out,
          warm: r.warm,
          stream: r.stream + 20,
        ),
      ...half,
    ];

/// The core between the hairlines is an even red in the pipe; past the bend
/// it opens into a dim fan with three streaks of their own width on each
/// side, bunched towards the middle. Outside the hairline: dark in the pipe,
/// an orange wing in the open.
final List<_Row> _rows = _mirror(const [
  (psi: 0, inside: 0.46, out: 0.3, warm: 0.3, stream: 0),
  (psi: 0.05, inside: 0.44, out: 0.26, warm: 0.2, stream: 0),
  (psi: 0.1, inside: 0.5, out: 0.85, warm: 0.2, stream: 1),
  (psi: 0.14, inside: 0.44, out: 0.25, warm: 0.1, stream: 1),
  (psi: 0.26, inside: 0.44, out: 0.2, warm: 0, stream: 2),
  (psi: 0.35, inside: 0.5, out: 0.6, warm: 0, stream: 2),
  (psi: 0.45, inside: 0.44, out: 0.16, warm: 0, stream: 2),
  (psi: 0.57, inside: 0.44, out: 0.14, warm: 0, stream: 3),
  (psi: 0.64, inside: 0.5, out: 0.8, warm: 0, stream: 3),
  (psi: 0.7, inside: 0.44, out: 0.1, warm: 0, stream: 3),
  (psi: 0.86, inside: 0.6, out: 0.05, warm: 0, stream: 7),
  (psi: 1, inside: 1.1, out: 0.95, warm: 0, stream: 7),
  (psi: 1.08, inside: 0.4, out: 0.15, warm: 0.4, stream: 7),
  (psi: 1.5, inside: 0, out: 0.9, warm: 1, stream: 7),
  (psi: 2.2, inside: 0, out: 0, warm: 1, stream: 7),
]);

final GalleryEntry fountainEntry = animatedLayers(
  'Outpour',
  'Every row is a streamline of the flow out of a pipe: straight and bunched '
      'inside, curving apart past the mouth. Light runs down them, gathers '
      'where they turn and fades as they spread. A wider, dimmer copy of the '
      'flow underneath is the glow.',
  aspect: _aspect,
  (t, k) {
    const mouth = 0.6;
    final flare = 0.8 + 0.4 * k[0];
    final width = 0.02 + 0.03 * k[1];
    // The hairlines sit at the same place in the pipe whatever the flare.
    final scale = width / _bend(flare);

    // The glow is the same flow, wider, with its bend on the streams' bend.
    const glowScale = 2.6;
    final glow = _spill(
      mouth: mouth + scale - width * glowScale + 0.01,
      scale: width * glowScale,
      pipe: 2,
      flare: 3,
      reach: 0.6,
      bg: black,
      smoothColors: false,
      psis: const [-2.7, -1.2, 0, 1.2, 2.7],
      color: (row, phi, spread) {
        const across = [0.0, 0.44, 1.0, 0.44, 0.0];
        // Haze thins out exponentially up the column and fades as the flow
        // spreads past the bend.
        final above = -math.min(0, phi) * width * glowScale;
        final rise = 0.05 + 0.95 * math.exp(-above / 0.16);
        final fall = math.min<double>(1, math.pow(spread, -1.6).toDouble());
        final level = across[row] * rise * fall;
        return ramp(
          const [
            black,
            C(0xff2a0306),
            C(0xff6a0a10),
            C(0xffb01818),
            C(0xffe8361a),
            C(0xffff7a3a),
          ],
          level,
        );
      },
    );

    final streams = _spill(
      mouth: mouth,
      scale: scale,
      pipe: 5,
      flare: 5,
      smoothColors: false,
      psis: [for (final r in _rows) _bend(r.psi * flare)],
      color: (row, phi, spread) {
        final r = _rows[row];
        final side = r.psi.abs();
        final core = side < 1;
        // The hairline, the one row brighter than 1, is lit all the way up;
        // the rest gather light towards the bend.
        final lit = r.inside > 1;
        final above = -math.min(0, phi) * scale;
        final rise = lit ? 1.0 : 0.12 + 0.88 * math.exp(-above / 0.17);
        // From the pipe's light to the open's, and fading as rows part.
        final open = smooth((phi + 1.6) / 3.6);
        final fall = math.min<double>(1, math.pow(spread, -0.9).toDouble());
        // Where the streams turn they burn out, and the outer rows carry
        // that sideways along the wings.
        final peak = 0.5 * side - 0.4;
        final hot = bell(phi - peak, (phi < peak ? 0.9 : 1.2) + 0.5 * side) *
            (core ? 0.5 : (r.out > 0 ? 0.36 : 0));
        // How far down the stream, less how far the light has travelled. In
        // the pipe that is the distance; past the mouth the light slows, so
        // a pulse bunches up in the bend and then fans out.
        final run =
            scale * phi + 0.16 * math.log(1 + math.exp(phi + 0.5)) - t * 0.28;
        final pulse = _pulse(run, r.stream);
        // The two halves of the fan are lit unevenly.
        final out =
            side < 0.9 ? r.out * (0.6 + 0.8 * hash(r.stream, 5)) : r.out;
        final base = lerpD(r.inside * rise, out * fall, open);
        // A pulse fades more slowly than the stream it runs along, and the
        // rows either side of a hairline glow with it all the way up.
        final line = (side - 1).abs() < 0.15;
        final glint = lerpD(
          r.inside * (line ? 1 : rise),
          out * math.sqrt(fall),
          open,
        );
        // The hairline itself stays near white; the light shows as it swells.
        final depth = lit ? 0.4 : (line ? 1.2 : 1.0);
        final light = base * (1 - 0.55 * depth) +
            glint * depth * pulse * 1.7 +
            hot * (0.95 + 0.2 * pulse);
        return _film(light, r.warm + 0.6 * (1 - r.warm) * bell(phi, 1));
      },
    );

    return [glow, streams];
  },
  knobs: const [Knob('Flare', 0.5), Knob('Width', 0.4)],
);
