import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry coronaEntry = interactiveLayers(
  'Totality',
  'A black disc rimmed by a hairline, over an oval glow that sits on the rim '
      'on the side the pointer is on. Counted from the glow, every direction '
      'has its own hue and reach, and the handles between rings are sized '
      'from the colours so the light fades without steps.',
  _build,
  knobs: const [Knob('Reach', 0.5), Knob('Flare', 0.8)],
);

const _center = Offset(0.5, 0.5);
const _disc = 0.22;
const _hair = 0.003;

/// The side the light comes out on while the pointer is away: upper left.
const _home = 3.9;
const _night = C(0xff020206);
const _spill = C(0xff4030e0);
const _paleSpill = C(0xffa9a2f1);

/// The light around the rim, a twelfth of a turn apart, clockwise from the
/// flare: its hue at the rim, its hue further out, how strong it is, how far
/// it reaches and how much it breaks up into rays. Sky blue and teal lead to
/// green, then a dark gap, then red, orange and crimson; below the disc blue
/// hugs the rim under magenta, and violet leads back to the flare.
const _hues = [
  C(0xffd8a8ff),
  C(0xffb0d0ff),
  C(0xff60f0e0),
  C(0xff30e080),
  C(0xff90a0b0),
  C(0xffff3010),
  C(0xffff7018),
  C(0xffff4070),
  C(0xff5060ff),
  C(0xff4a50ff),
  C(0xff5a48ff),
  C(0xff8050f0),
];
const _tails = [
  C(0xff9a60e0),
  C(0xff6080f0),
  C(0xff18c8c0),
  C(0xff10c868),
  C(0xff405060),
  C(0xffd00818),
  C(0xffe01020),
  C(0xffe83898),
  C(0xffd848d0),
  C(0xff9038d8),
  C(0xff3020a0),
  C(0xff4a2aa8),
];
const _power = [1.0, 0.9, 1.1, 1.2, 0.1, 1.2, 1.1, 1.3, 1.1, 0.9, 0.4, 0.6];
const _far = [0.8, 0.85, 0.95, 1.0, 0.55, 0.6, 0.6, 0.85, 0.8, 0.75, 0.7, 0.75];
const _rays = [0.5, 0.8, 1.0, 1.0, 0.6, 0.45, 0.3, 0.2, 0.25, 0.5, 0.7, 0.6];

/// The flare: rings around a point just inside the rim, flattened along the
/// rim near the core and round further out. How far out each ring is, and
/// how much light is left there.
const _bloomRadius = [0.0, 0.025, 0.055, 0.09, 0.14, 0.21, 0.31, 0.46];
const _bloomLevel = [1.0, 0.95, 0.74, 0.5, 0.32, 0.18, 0.07, 0.0];
const _flareTint = C(0xfff0b0ff);
const _flareHaze = C(0xff6a38c8);

/// [values] set evenly around a turn, read anywhere on it, easing from one to
/// the next.
double _around(List<double> values, double turns) {
  final scaled = (turns - turns.floorToDouble()) * values.length;
  final i = scaled.floor();
  return lerpD(
    values[i % values.length],
    values[(i + 1) % values.length],
    smooth(scaled - i),
  );
}

typedef _Sector = ({
  Color hue,
  Color tail,
  double power,
  double far,
  double rays,
});

/// The light [turns] clockwise of the flare. Where the pointer leaves the
/// flare no side to come out on ([lit] near 0), every direction evens out to
/// the same dim violet, so the corona never spins round.
_Sector _sector(double turns, double lit) => (
      hue: mix(const C(0xff7050e0), loop(_hues, turns), lit),
      tail: mix(const C(0xff3a2890), loop(_tails, turns), lit),
      power: lerpD(0.6, _around(_power, turns), lit),
      far: lerpD(0.75, _around(_far, turns), lit),
      rays: lerpD(0.6, _around(_rays, turns), lit),
    );

List<OMeshRect> _build(Offset? pointer, List<double> k) {
  final reach = lerpD(0.25, 1.05, k[0]);
  // The further the light reaches, the more it breaks up into rays.
  final streaks = lerpD(0.1, 1, math.sqrt(k[0]));
  // The flare's haze reaches as far as the corona does, and hugs the rim
  // when that is not far; its core stays as it is.
  final haze = lerpD(0.7, 1.25, k[0]);
  final hug = lerpD(1.5, 1, k[0]);
  final flare = k[1];
  final size = lerpD(0.6, 1.1, flare);
  final peak = lerpD(0.7, 1.6, flare);

  // The light comes out on the side the pointer is on. Over the disc the
  // pointer has less and less of a side, so the light eases back to where
  // it rests; half way between two sides it has no side and goes out.
  final to = pointer == null ? Offset.zero : pointer - _center;
  final aim = Offset.lerp(
    Offset.fromDirection(_home),
    Offset.fromDirection(to.direction),
    smooth((to.distance - _disc * 0.3) / (_disc * 0.9)),
  )!;
  final theta = aim.direction;
  final lit = smooth(aim.distance * 2.5);

  final source = _center + Offset.fromDirection(theta, _disc - 0.006);
  final bloom = _falloff(
    polar(
      segments: 8,
      rings: _bloomRadius.length,
      bg: _night,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      center: (_) => source,
      // Its columns point the same way whatever side the light is on, so
      // the glow eases from side to side without turning inside out.
      radius: (ring, a) {
        final s = ring / (_bloomRadius.length - 1);
        final across = math.cos(a - theta);
        final along = math.sin(a - theta) / lerpD(1.7, hug, s);
        return _bloomRadius[ring] *
            size *
            lerpD(1, haze, s) /
            math.sqrt(across * across + along * along);
      },
      color: (ring, _, __) => _glowing(
        mix(_flareTint, _flareHaze, ring / (_bloomRadius.length - 1)),
        _expose(_bloomLevel[ring] * peak) * lit,
      ),
    ),
  );

  // Every direction is read by how far clockwise of the flare it is, so the
  // whole corona turns with the flare.
  _Sector sector(double a) => _sector(turn(a, theta) / tau, lit);

  // The disc is rings 0 to 4, all opaque: black, then the blue spill from
  // ring 1 out to ring 2, then the hairline from ring 3 to the edge at ring
  // 4. The hairline is a crescent whose inner edge is a circle a little off
  // centre, away from the flare, so the black stays round. The corona
  // starts a hair outside the edge, at ring 5, and its rays are rings 6 to
  // 10.
  final shift = lerpD(0.0003, 0.0011, flare) * lit;
  double inner(double a) =>
      _disc - 0.0015 - shift * (1 + math.cos(turn(a, theta)));
  double radius(int ring, double a) => switch (ring) {
        0 => 0,
        1 => _disc - 0.06,
        2 => inner(a) - 0.0012,
        3 => inner(a),
        4 => _disc,
        5 => _disc + _hair,
        _ => _disc +
            0.01 +
            (0.02 + math.pow((ring - 6) / 4, 1.5) * reach) * sector(a).far,
      };

  final corona = surface(
    cols: 25,
    rows: 11,
    closed: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (ring, u) {
      final a = u * tau;
      final r = radius(ring, a);
      // A ray turns a little the further it gets from the rim.
      final bend = 0.3 * math.max(r - _disc, 0) / reach;
      return _center + Offset.fromDirection(a + bend, r);
    },
    color: (ring, column, u) {
      final a = u * tau;
      final off = turn(a, theta);
      final light = sector(a);
      // The flare burns the hairline white and drowns the corona beside it,
      // where its glow shows instead.
      final glare = bell(off, 0.3) * lit * math.min(1, 0.35 + flare);
      final clear = 1 - bell(off, 0.45) * lit * math.min(1, 0.5 + flare);
      // Light spills onto the disc in blue, counter-clockwise of the flare.
      final spill = bell(off + 1.2, 0.55) * lit;
      // The hairline is a pale version of the light outside it, whiter
      // where that light is weak, blue where the spill is and white at the
      // flare. It dims a little when the flare goes out.
      final pale = mix(
        black,
        mix(white, light.hue, 0.5 * light.power),
        lerpD(0.75, 1, light.power) * lerpD(0.6, 1, lit),
      );
      final line = mix(mix(pale, _paleSpill, spill), white, glare);
      return switch (ring) {
        0 || 1 => black,
        2 => mix(black, _spill, spill * 0.9 * (1 - glare)),
        3 || 4 => line,
        5 => fade(
            mix(_glowing(light.hue, 0.55), white, glare),
            light.power * clear,
          ),
        // The rays are a stable shuffle of strengths, one per column.
        _ => _ray(
            light,
            (ring - 6) / 4,
            light.power * clear,
            1 - (1 - hash(12, column)) * streaks * light.rays,
          ),
      };
    },
  );

  return [bloom, _falloff(_falloff(corona, until: 2), from: 5)];
}

/// A ray of [light] at [s] from the rim (0) to its tip (1): its rim hue gives
/// way to its outer hue and it fades out. Only once it is clear of the rim
/// does it part from its neighbours, by its own [strength].
Color _ray(_Sector light, double s, double power, double strength) => fade(
      mix(light.hue, light.tail, smooth(s * 3)),
      power *
          lerpD(1, strength, math.min(1, 0.45 + s * 2)) *
          0.9 *
          math.pow(1 - s, 1.3),
    );

/// Light past 0.8 rolls off towards 1 instead of stopping there, so an
/// overexposed core has no edge.
double _expose(double level) =>
    level < 0.8 ? level : 1 - 0.2 * math.exp((0.8 - level) / 0.2);

/// A light of the colour [tint] at a [level] from 0 to 1. Up to the knee it
/// only gets brighter. Past it the film burns out: every channel is pushed
/// towards full, the weak ones fastest, so the hue pales and ends in white.
Color _glowing(Color tint, double level) {
  const knee = 0.45;
  if (level <= knee) return mix(_night, tint, level / knee);
  final burn = 1 - math.pow((level - knee) / (1 - knee), 0.8);
  return tint.withValues(
    red: math.pow(tint.r, burn).toDouble(),
    green: math.pow(tint.g, burn).toDouble(),
    blue: math.pow(tint.b, burn).toDouble(),
  );
}

/// How much light a colour puts on the screen.
double _light(Color? color) => color == null
    ? 0
    : color.a * (color.r * 0.3 + color.g * 0.5 + color.b * 0.2);

/// Sets the handles between the rings [from] to [until] of [mesh] so that a
/// glow falls off as one smooth curve, not in steps. Colours blend evenly
/// along a patch, so where the patch is stretched (a long handle) the glow
/// lingers, and where it is squeezed (a short one) it changes fast. The
/// handles are sized, from the colours on each ring, to make the brightness
/// run through every ring at one speed.
OMeshRect _falloff(OMeshRect mesh, {int from = 0, int? until}) {
  final w = mesh.width;
  final last = until ?? mesh.height - 1;
  for (var c = 0; c < w; c++) {
    Offset at(int r) {
      final v = mesh.vertices[r * w + c];
      return Offset(v.x, v.y);
    }

    double light(int r) => _light(mesh.colors[r * w + c]);
    // How fast the brightness changes between a ring and the next.
    double? fall(int r) {
      if (r < from || r >= last) return null;
      final gap = (at(r + 1) - at(r)).distance;
      return gap == 0 ? null : (light(r + 1) - light(r)) / gap;
    }

    for (var r = from; r <= last; r++) {
      final before = fall(r - 1);
      final after = fall(r);
      // The speed at the ring itself, by the monotone cubic (Fritsch-Carlson)
      // rule: the harmonic mean of the two sides if they agree in direction,
      // at rest if they do not. At the dim end of a glow it is at rest; at
      // the bright end it carries on the way it was going.
      final only = after ?? before ?? 0;
      final next = after != null ? fall(r + 1) : fall(r - 2);
      final double speed;
      if (before != null && after != null) {
        speed = before * after > 0 ? 2 * before * after / (before + after) : 0;
      } else if (after != null ? only > 0 : only < 0) {
        speed = 0;
      } else if (next != null && only * next > 0) {
        speed = only * 1.5 - next * 0.5;
      } else {
        speed = only;
      }
      double length(double? side) => side == null
          ? 1
          : (speed == 0 ? 2.5 : (side / speed).clamp(0.1, 2.5));

      final p = at(r);
      final inner = r > from ? at(r - 1) : p;
      final outer = r < last ? at(r + 1) : p;
      final span = (outer - inner).distance;
      final along = span > 0 ? (outer - inner) / span : Offset.zero;
      final v = mesh.vertices[r * w + c] as BezierOVertex;
      if (r > from) {
        final north = along * ((p - inner).distance / 3 * length(before));
        v.north = OVertex(p.dx - north.dx, p.dy - north.dy);
      }
      if (r < last) {
        final south = along * ((outer - p).distance / 3 * length(after));
        v.south = OVertex(p.dx + south.dx, p.dy + south.dy);
      }
    }
  }
  return mesh;
}
