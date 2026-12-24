import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// The color of light by how hot it is, from black to white.
Color _heat(double h) => ramp(
      const [
        black,
        C(0xff1a0302),
        C(0xff4e0804),
        C(0xffb8160a),
        C(0xfff2301a),
        C(0xffff7020),
        C(0xffffa040),
        C(0xffffd080),
        C(0xfffff6e6),
      ],
      h,
    );

/// The same for the blue ribbon, from black to pale cyan.
Color _cold(double h) => ramp(
      const [
        black,
        C(0xff030a14),
        C(0xff0a2442),
        C(0xff164f86),
        C(0xff2f86c4),
        C(0xff7fd2f6),
        C(0xffd6f4ff),
      ],
      h,
    );

/// A curve drawn by steering: [heading] gives the direction of travel, in
/// degrees, at each distance along it. Measured in true distances, where x
/// runs from 0 to the aspect.
class _Path {
  _Path(Offset start, this.length, this.heading) : _step = length / _n {
    var p = start;
    _points.add(p);
    for (var i = 0; i < _n; i++) {
      final s = i * _step;
      // One Simpson step of the direction of travel.
      p += (_dir(s) + _dir(s + _step / 2) * 4 + _dir(s + _step)) * (_step / 6);
      _points.add(p);
    }
  }

  static const _n = 240;

  final double length;
  final double Function(double s) heading;
  final double _step;
  final _points = <Offset>[];

  Offset _dir(double s) {
    final a = heading(s) * math.pi / 180;
    return Offset(math.cos(a), math.sin(a));
  }

  /// The point a fraction [u] of the way along.
  Offset point(double u) {
    final s = u * length;
    final i = (s / _step).floor().clamp(0, _points.length - 2);
    final t = s / _step - i;
    // Cubic Hermite between samples, with the exact direction as tangent.
    final t2 = t * t;
    final t3 = t2 * t;
    return _points[i] * (2 * t3 - 3 * t2 + 1) +
        _dir(i * _step) * (_step * (t3 - 2 * t2 + t)) +
        _points[i + 1] * (3 * t2 - 2 * t3) +
        _dir((i + 1) * _step) * (_step * (t3 - t2));
  }

  /// The unit normal to the right of the direction of travel.
  Offset normal(double u) {
    final d = _dir(u * length);
    return Offset(-d.dy, d.dx);
  }
}

/// One row of a ribbon: how far it sits to the right of the path, and its
/// color, both along the path.
class _Lane {
  const _Lane(this.d, this.color);

  final double Function(double u) d;
  final Color Function(double u) color;
}

/// A ribbon of [lanes] along [path], with a column at each of [us].
///
/// Colors blend linearly between rows, not with the usual smoothstep, so a
/// handful of rows sampling one smooth profile reads as one smooth sheen
/// instead of a stack of soft bands.
OMeshRect _ribbon(
  _Path path,
  List<_Lane> lanes, {
  required List<double> us,
  Color? bg,
}) {
  return surface(
    cols: us.length,
    rows: lanes.length,
    us: us,
    bg: bg,
    smoothColors: false,
    at: (row, u) {
      final p = path.point(u) + path.normal(u) * lanes[row].d(u);
      return Offset(p.dx / _aspect, p.dy);
    },
    color: (row, _, u) => lanes[row].color(u),
  );
}

/// Goes from 0 to 1 around zero, easing in and out over a long tail.
double _sway(double x) => 1 / (1 + math.exp(-2 * x));

// The main ribbon: in from the top right, a slow swing to the left, a hard
// turn, and out to the right. It lies to the right of this path, which is
// the outside of the hard turn, and so does the blue ribbon past it.
final _spine = _Path(
  const Offset(0.615, -0.1),
  1.3,
  (s) => 98 + 50 * _sway((s - 0.3) / 0.17) - 146 * _sway((s - 0.76) / 0.1),
);

/// How far past the hard turn [u] is along the spine, from 0 to 1.
double _past(double u) => smooth((u - 0.36) / 0.5);

final GalleryEntry ribbonEntry = stillLayers(
  'Afterburn',
  'Each ribbon is rows offset along the normal of one steered curve, '
      'blended linearly so the rows trace a single sheen: a crisp rim at '
      'either edge, a hot streak a little inside, white only at the turn.',
  aspect: _aspect,
  (k) {
    final scale = 0.6 + k[0];

    // How wide the main ribbon is along its length.
    double width(double u) =>
        scale *
        (0.12 +
            0.05 * smooth((0.57 - u) / 0.35) +
            0.03 * smooth((u - 0.57) / 0.35));
    // How hot its sheen is along its length: deep crimson up the top run,
    // white for a short stretch at the turn, cooling to orange and then red
    // on the way out.
    double hot(double u) {
      final base = 0.32 +
          0.32 * smooth((u - 0.24) / 0.3) -
          0.1 * smooth((u - 0.7) / 0.25);
      return lerpD(base, 1, bell(u - 0.565, u < 0.565 ? 0.05 : 0.11));
    }

    // How hot the rims are: lit all along, hottest at the turn.
    double rim(double u) => 0.58 + 0.2 * bell(u - 0.565, 0.12);
    // Where the sheen crosses the ribbon, as a fraction of the way from
    // the inner rim: near the middle up top, drifting in toward the inner
    // rim at the turn, as if the ribbon twisted.
    double crest(double u) =>
        0.38 - 0.1 * smooth((u - 0.3) / 0.25) + 0.04 * smooth((u - 0.65) / 0.2);
    // The heat a fraction [q] of the way across, from the inner rim to the
    // outer one: dark crimson at the inner rim, the sheen at [crest],
    // falling to near black before the outer rim.
    double sheen(double q, double u) {
      final c = crest(u);
      final lit = bell(q - c, q < c ? 0.14 : 0.22);
      return lerpD(0.3 - 0.1 * smooth((q - 0.4) / 0.4), hot(u), lit);
    }

    // A row a fraction [q] of the way across, then [dd] further out.
    _Lane across(double q, [double dd = 0]) => _Lane(
          (u) => q * width(u) + dd,
          (u) => _heat(sheen(q + dd / width(u), u)),
        );
    // A row [dq] across from the crest of the sheen.
    _Lane nearCrest(double dq) => _Lane(
          (u) => (crest(u) + dq) * width(u),
          (u) => _heat(sheen(crest(u) + dq, u)),
        );
    // A faint streak in the sheen, up to [lift] hotter, coming and going.
    List<_Lane> streak(double q, double lift, int seed) => [
          across(q, -0.0025),
          _Lane(
            (u) => q * width(u),
            (u) => _heat(sheen(q, u) + lift * noise(u * 5, seed)),
          ),
          across(q, 0.0025),
        ];
    // Rows of glow on the black side of each rim, so no edge meets black
    // directly. The inner glow takes the rim's color, the outer a deeper red.
    _Lane glowIn(double d, double opacity) =>
        _Lane((u) => d, (u) => fade(_heat(rim(u)), opacity));
    _Lane glowOut(double dd, double opacity) => _Lane(
          (u) => width(u) + dd,
          (u) => fade(_heat(rim(u) - 0.14), opacity),
        );
    // How wide the gap between the red and the blue ribbon is; it opens
    // past the turn.
    double gap(double u) => 0.032 + 0.1 * _past(u) * _past(u);
    double opening(double u) =>
        smooth((u - 0.5) / 0.1) * (1 - 0.5 * smooth((u - 0.8) / 0.2));
    // A thin red line in the gap, early ([g] = 0) or late ([g] = 1) in it.
    List<_Lane> gapLine(double g, double h, int seed) {
      double d(double u) =>
          width(u) + 0.024 + 0.008 * g + (0.25 + 0.45 * g) * (gap(u) - 0.032);
      Color c(double u) => _heat(h * hot(u));
      return [
        _Lane((u) => d(u) - 0.003, (u) => fade(c(u), 0)),
        _Lane(
          d,
          (u) => fade(c(u), opening(u) * (0.4 + 0.6 * noise(u * 6, seed))),
        ),
        _Lane((u) => d(u) + 0.003, (u) => fade(c(u), 0)),
      ];
    }

    // Two streaks in the outer half, placed and lit irregularly.
    final qa = 0.5 + 0.1 * hash(3, 1);
    final qb = 0.74 + 0.1 * hash(5, 1);
    final redLanes = [
      glowIn(-0.035, 0),
      glowIn(-0.012, 0.22),
      glowIn(-0.0035, 0.6),
      _Lane((u) => 0, (u) => _heat(rim(u))),
      across(0, 0.0035),
      nearCrest(-0.17),
      nearCrest(-0.08),
      nearCrest(0),
      nearCrest(0.1),
      ...streak(qa, 0.05 + 0.05 * hash(3, 2), 3),
      across((qa + qb) / 2),
      ...streak(qb, 0.04 + 0.05 * hash(5, 2), 5),
      across(0.91),
      across(1, -0.0035),
      _Lane(width, (u) => _heat(rim(u) - 0.04)),
      glowOut(0.0035, 0.6),
      glowOut(0.012, 0.2),
      glowOut(0.02, 0),
      ...gapLine(0, 0.5, 7),
      ...gapLine(1, 0.42, 9),
    ];

    // The blue ribbon, past the gap. It lights up after the turn and fades
    // and narrows toward the bottom right: a soft top, a sheen inside its
    // width, a faint lower edge, then navy fanning out with faint streaks.
    double blueTop(double u) => width(u) + gap(u);
    double blueWidth(double u) => 0.075 - 0.045 * smooth((u - 0.58) / 0.42);
    double fanWidth(double u) => 0.05 + 0.28 * _past(u);
    double blueOn(double u) =>
        smooth((u - 0.5) / 0.1) * (1 - 0.7 * smooth((u - 0.58) / 0.32));
    // A fraction [f] of the way across the blue ribbon, or across the navy
    // fan below it.
    double inBlue(double u, double f) => blueTop(u) + f * blueWidth(u);
    double inFan(double u, double f) =>
        blueTop(u) + blueWidth(u) + f * fanWidth(u);
    _Lane blue(double Function(double u) d, double h, [double opacity = 1]) =>
        _Lane(d, (u) => fade(_cold(h), blueOn(u) * opacity));
    // A faint streak in the fan, of heat up to [h] in navy of heat [body].
    List<_Lane> fanStreak(double f, double h, double body, int seed) => [
          blue((u) => inFan(u, f) - 0.003, body),
          _Lane(
            (u) => inFan(u, f),
            (u) => fade(_cold(h * noise(u * 5, seed)), blueOn(u)),
          ),
          blue((u) => inFan(u, f) + 0.003, body),
        ];
    final blueLanes = [
      blue((u) => blueTop(u) - 0.02, 0.3, 0),
      blue((u) => inBlue(u, 0), 0.3),
      _Lane(
        (u) => inBlue(u, 0.3),
        (u) => fade(_cold(0.64 + 0.18 * bell(u - 0.6, 0.08)), blueOn(u)),
      ),
      blue((u) => inBlue(u, 0.55), 0.56),
      blue((u) => inBlue(u, 0.85), 0.34),
      blue((u) => inBlue(u, 1) - 0.003, 0.26),
      blue((u) => inBlue(u, 1), 0.5),
      blue((u) => inFan(u, 0) + 0.003, 0.2),
      blue((u) => inFan(u, 0.25), 0.16),
      ...fanStreak(0.45, 0.4, 0.14, 11),
      blue((u) => inFan(u, 0.65), 0.11),
      ...fanStreak(0.8, 0.32, 0.09, 13),
      blue((u) => inFan(u, 1), 0.09, 0),
    ];

    // A thinner, darker ribbon inside the turn that curls back on itself
    // into a loop on the right edge: a strand where it comes in, widening
    // as it turns, lit along its outer rim only. Curl turns it further back
    // and tighter.
    final curl = _Path(
      const Offset(0.635, 0.14),
      1,
      (s) => 146 - (150 + 65 * k[1]) * _sway((s - 0.38) / (0.13 - 0.02 * k[1])),
    );
    double curlWidth(double u) =>
        scale * (0.016 + 0.03 * smooth((u - 0.2) / 0.35));
    double curlLum(double u) => 0.62 + 0.38 * bell(u - 0.38, 0.12);
    Color curlRim(double u) => _heat(0.78 * curlLum(u));
    Color curlEdge(double u) => _heat(0.22 * curlLum(u));
    _Lane curlBody(double f, double h) => _Lane(
          (u) => 0.003 + f * (curlWidth(u) - 0.006),
          (u) => _heat(h * curlLum(u)),
        );
    _Lane curlGlow(double dd, double opacity) => _Lane(
          (u) => curlWidth(u) + dd,
          (u) => fade(curlRim(u), opacity),
        );
    final curlLanes = [
      _Lane((u) => -0.02, (u) => fade(curlEdge(u), 0)),
      _Lane((u) => -0.004, (u) => fade(curlEdge(u), 0.3)),
      _Lane((u) => 0, curlEdge),
      curlBody(0, 0.18),
      curlBody(0.55, 0.26),
      curlBody(0.85, 0.36),
      curlBody(1, 0.28),
      _Lane(curlWidth, curlRim),
      curlGlow(0.0035, 0.5),
      curlGlow(0.012, 0.15),
      curlGlow(0.025, 0),
    ];

    return [
      _ribbon(
        curl,
        curlLanes,
        us: const [0, 0.14, 0.24, 0.31, 0.38, 0.45, 0.53, 0.66, 1],
        bg: black,
      ),
      _ribbon(
        _spine,
        blueLanes,
        us: const [0.42, 0.5, 0.56, 0.62, 0.7, 0.8, 1],
      ),
      _ribbon(
        _spine,
        redLanes,
        us: const [
          0,
          0.14,
          0.27,
          0.37,
          0.45,
          0.51,
          0.565,
          0.62,
          0.68,
          0.76,
          0.86,
          1,
        ],
      ),
    ];
  },
  knobs: const [
    Knob('Width', 0.5),
    Knob('Curl', 0.5),
  ],
);
