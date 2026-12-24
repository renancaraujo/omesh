import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const List<Color> _tones = [
  black,
  C(0xff0c0625),
  C(0xff1d114e),
  C(0xff3d278c),
  C(0xff6c52bf),
  C(0xffa890e4),
  C(0xffece2ff),
];

// The hairline: lavender where it passes the light, a paler and greyer
// lavender out on the arcs, where it fades.
const _thread = C(0xffc4b2ff);
const _faint = C(0xffb4aed6);

// The faint light the far edges of the satin pick up from the room.
const _haze = C(0xff2a2358);

// Light of any strength as a tone: straight up to mid violet, then easing
// into white the way film does, so an overexposed core has no cut edge.
C _exposed(double v) => ramp(
      _tones,
      v < 0.6 ? v : 0.6 + 0.4 * (1 - math.exp(-(v - 0.6) / 0.4)),
    );

C _plus(C a, C b, double t) => C.from(
      alpha: 1,
      red: math.min(a.r + b.r * t, 1),
      green: math.min(a.g + b.g * t, 1),
      blue: math.min(a.b + b.b * t, 1),
    );

// Where the columns sit along the seam: fractions of the way from the
// middle of the picture to the brightest point of the light, then steps of
// the length over which the light dies, then fractions of what is left.
const _before = [0.0, 0.15, 0.32, 0.52, 0.75, 1.0];
const _dying = [0.35, 0.8, 1.4, 2.2, 3.2, 4.5, 6.0];
const _after = [0.3, 0.65, 1.0];

// How far up the seam the last column is, past the top of the picture.
const _end = 0.66;

// How far along the seam the light takes to die past its brightest point.
const _dies = 0.05;

// A lobe is one curve, the seam pushed a hair to one side, drawn again and
// again turned about the middle of the picture. The rows nearest the seam
// are turned in crests of the light ([turn]); each keeps a share of its
// turn even at the middle ([keep]), so the rows there do not land on top
// of one another.
const List<({double keep, double turn})> _near = [
  (turn: 0.0, keep: 0.0),
  (turn: 0.45, keep: 0.06),
  (turn: 0.74, keep: 0.06),
  (turn: 0.9, keep: 0.06),
  (turn: 1.02, keep: 0.06),
  (turn: 1.25, keep: 0.07),
  (turn: 1.55, keep: 0.09),
  (turn: 2.0, keep: 0.13),
  (turn: 2.7, keep: 0.22),
  (turn: 3.6, keep: 0.34),
];

// The rows on the far side of the lobe share out what is left of the half
// turn, and keep most of it, so the dark side stays wide.
const List<({double keep, double turn})> _far = [
  (turn: 0.2, keep: 0.5),
  (turn: 0.4, keep: 0.75),
  (turn: 0.6, keep: 0.9),
  (turn: 0.8, keep: 1.0),
  (turn: 0.96, keep: 1.0),
];

// The seam, the turned rows, and the row that closes the other half of the
// seam from this side.
final int _perLobe = 1 + _near.length + _far.length + 1;

const _hair = 0.004;
const double _tall = 16 / 9;

// How far the rows that carry the crest of the light are turned where the
// fan is wide open, in radians.
const _crest = 0.4;

// How far from the middle the fan is half open.
const _opensAt = 0.35;

// The least the crest of the light stands off the seam, and the least it
// takes to rise: about a pixel and a half of a phone-sized picture. Nearer
// the middle the rows crowd closer than that, and light that changed
// between them would break into dots.
const _gapMin = 0.0035;
const _px = 0.0025;

// The satin's own glow, away from the light.
const _sheen = 0.36;

// How far from the middle the room light on the far edges begins.
const _hazeFrom = 0.56;

// The handle that leaves [p] for [q] along the circle about [pivot] rather
// than straight at it, so a column that goes around a fan is round.
OVertex _arc(OVertex p, OVertex q, Offset pivot) {
  final rx = p.x - pivot.dx;
  final ry = (p.y - pivot.dy) * _tall;
  final qx = q.x - p.x;
  final qy = (q.y - p.y) * _tall;
  final r = math.sqrt(rx * rx + ry * ry);
  final chord = math.sqrt(qx * qx + qy * qy);
  if (r < 1e-6 || chord < 1e-6) {
    return OVertex(p.x + qx / 3, p.y + qy / (3 * _tall));
  }
  final side = (-ry * qx + rx * qy).sign * chord / (3 * r);
  return OVertex(p.x - ry * side, p.y + rx * side / _tall);
}

final GalleryEntry sFoldEntry = still(
  'Satin',
  'An S-shaped hairline with a fan of rows on each side of it: the same '
      'curve again and again, turned about the middle of the picture, more '
      'the further it is from the middle. So the light on the rows is a '
      'needle at the middle and further out stands off the seam across a '
      'thin dark gap.',
  (k) {
    const amp = 0.45;
    const c = 0.04;
    const w = tau * 0.9;
    double seam(double y) {
      final th = (y - 0.5) * w;
      return 0.5 + amp * (math.sin(th) + c * math.sin(3 * th)) / (1 - c);
    }

    // How far the seam leans (dx/dy).
    double slope(double y) {
      final th = (y - 0.5) * w;
      return amp * w * (math.cos(th) + 3 * c * math.cos(3 * th)) / (1 - c);
    }

    // The sideways part of the seam's normal, in a square picture.
    double across(double y) =>
        _tall / math.sqrt(slope(y) * slope(y) + _tall * _tall);

    // A point [d] up the seam from the middle, pushed a hair to its right.
    Offset beside(double d) {
      final y = 0.5 - d;
      final nx = across(y);
      return Offset(
        seam(y) + _hair * nx,
        y - _hair * slope(y) * nx / (_tall * _tall),
      );
    }

    // Everything turns about the point beside the middle of the seam.
    final pivot = beside(0);
    double radius(double d) {
      final p = beside(d);
      final x = p.dx - pivot.dx;
      final y = (p.dy - pivot.dy) * _tall;
      return math.sqrt(x * x + y * y);
    }

    // How far the fan has opened at [d]: shut at the middle, wide open far
    // from it.
    double open(double d) {
      final r = radius(d);
      return r * r / (r * r + _opensAt * _opensAt);
    }

    // The brightest point of the light, as a distance up the seam.
    final core = lerpD(0.06, 0.11, k[0]);
    // How far the glow fans across the lobe past the crest, in radians.
    final spread = lerpD(0.3, 0.65, k[1]);

    // How far row [j] of a lobe is turned at [d], in radians.
    double swing(int j, double d) {
      if (j == _perLobe - 1) return math.pi;
      if (j <= _near.length) {
        final row = _near[j - 1];
        return row.turn * _crest * lerpD(open(d), 1, row.keep);
      }
      final row = _far[j - 1 - _near.length];
      final full = lerpD(_near.last.turn * _crest, math.pi, row.turn);
      return full * lerpD(open(d), 1, row.keep);
    }

    // Row [j] of the lobe to the right of the upper half of the seam.
    Offset lobe(int j, double d) {
      if (j == 0) return Offset(seam(0.5 - d), 0.5 - d);
      if (j == _perLobe - 1) return beside(-d);
      final p = beside(d);
      final by = swing(j, d);
      final x = p.dx - pivot.dx;
      final y = (p.dy - pivot.dy) * _tall;
      return Offset(
        pivot.dx + x * math.cos(by) - y * math.sin(by),
        pivot.dy + (x * math.sin(by) + y * math.cos(by)) / _tall,
      );
    }

    // How bright row [j] of a lobe is at [d], before the haze.
    double light(int j, double d) {
      final r = radius(d);
      final by = swing(j, d);
      final opened = open(d);
      // Where the crest of the light stands off the seam, and how far
      // across the row is, in those gaps.
      final gap = math.max(r * _crest * opened, _gapMin);
      final s = r * by / gap;
      final past = math.max(d - core, 0) / _dies;
      // After the dark gap the light starts on a sharp edge, which
      // softens as the light travels out along the seam.
      final soft = math.max(0.16 + 0.5 * smooth(past / 3), _px / gap);
      final edge = smooth((s - 1 + soft) / soft);
      // An overexposed core hard against the edge, short along the seam,
      // and from the brightest point to the middle a fading needle.
      final beyond = math.max(s - 1, 0) * gap;
      final hot = math.exp(-beyond / math.max(0.45 * gap, 1.5 * _px)) *
          bell(past, 1.1) *
          (0.1 + 0.9 * smooth(d / core));
      // A glow that fans wide across the lobe from just past the
      // brightest point, narrower where the fan is shut.
      final turned = math.max<double>(by - _crest * opened, 0);
      final glow = bell(turned, spread * (0.3 + 0.7 * opened)) *
          bell(d - core - _dies, 0.09) *
          smooth(d / (1.5 * core));
      // The satin itself, dim in the gap by the seam, dying across the
      // lobe and further out.
      final sheen = _sheen *
          smooth(r / 0.16) *
          (0.25 + 0.75 * bell(math.max(r - 0.25, 0), 0.25)) *
          (0.35 + 0.65 * smooth(s)) *
          bell(by, 0.9);
      return edge * (1.25 * hot + 0.5 * glow) + sheen;
    }

    // The hairline: brightest at the middle and past the light, fading
    // into a paler lavender round the arcs.
    C hairline(double d) {
      final lit = bell(math.max(d - 0.8 * core, 0), 0.16);
      return mix(black, mix(_faint, _thread, lit), 0.1 + 0.8 * lit);
    }

    // The room light at the far edges, outside the bends.
    double haze(int j, double d) {
      if (j == 0) return 0;
      final r = radius(d);
      return smooth((r - _hazeFrom) / 0.4) * smooth((swing(j, d) - 1.9) / 0.8) +
          0.4 * smooth((r - 0.62) / 0.3);
    }

    Offset flip(Offset p) => Offset(1 - p.dx, 1 - p.dy);

    final dead = core + _dying.last * _dies;
    final ds = [
      for (final f in _before) f * core,
      for (final f in _dying) core + f * _dies,
      for (final f in _after) lerpD(dead, _end, f),
    ];
    final cols = ds.length;

    final mesh = surface(
      cols: cols,
      rows: _perLobe * 2 + 1,
      us: [for (final d in ds) d / _end],
      // Straight blends, not smoothed ones: the falloffs are sampled finely
      // enough to read as curves, and smoothing would make a step of every
      // sample.
      smoothColors: false,
      bg: black,
      at: (row, u) {
        final p = lobe(row % _perLobe, u * _end);
        return row ~/ _perLobe == 1 ? flip(p) : p;
      },
      color: (row, _, u) {
        final j = row % _perLobe;
        final d = u * _end;
        if (j == 0) return hairline(d);
        // The upper lobe is a little further from the lamp.
        final lamp = row < _perLobe ? 0.92 : 1.0;
        return _plus(_exposed(lamp * light(j, d)), _haze, haze(j, d));
      },
    );

    // From the first turned row of a lobe to its last turned row the
    // columns go around the middle; across the hairline, and into the row
    // that closes the seam, they are straight.
    bool around(int row) =>
        row % _perLobe >= 1 && row % _perLobe < _perLobe - 2;
    BezierOVertex rounded(int i) {
      final v = mesh.vertices[i] as BezierOVertex;
      final row = i ~/ cols;
      final about = row < _perLobe ? pivot : flip(pivot);
      return BezierOVertex(
        v.x,
        v.y,
        north:
            around(row - 1) ? _arc(v, mesh.vertices[i - cols], about) : v.north,
        east: v.east,
        south: around(row) ? _arc(v, mesh.vertices[i + cols], about) : v.south,
        west: v.west,
      );
    }

    return mesh.copyWith(
      vertices: [for (var i = 0; i < mesh.vertices.length; i++) rounded(i)],
    );
  },
  knobs: const [
    Knob('Travel', 0.35),
    Knob('Spread', 0.45),
  ],
  aspect: 1 / _tall,
);
