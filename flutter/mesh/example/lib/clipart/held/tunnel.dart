import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;
const _vx = 0.563;
const _vy = 0.503;

/// The radius at which a streak points in its nominal direction.
const _reach = 0.41;

// Directions of streaks, in degrees (-90 is up): the sides of the two black
// wedges, and the edge of the level band along the horizon. Opening widens
// the wedges and squeezes the bundles between them to make room; these are
// where the squeezing starts and stops.
const _upperFrom = -173.4;
const _upperTo = -141.4;
const _lowerFrom = 154.1;
const _lowerTo = 167.6;
const _horizon = 3.2;

const _void = C(0xff0c0403);
const _slot = C(0xff1a0905);
const _ember = C(0xff7a3006);
const _maroon = C(0xff4a0303);
const _wine = C(0xff6b0709);
const _darkRed = C(0xff8a1503);
const _red = C(0xffaa2402);
const _rust = C(0xffcc4202);
const _orange = C(0xffe45c04);
const _tang = C(0xfff27a0c);
const _gold = C(0xfffaa22a);
const _amberDeep = C(0xffc87000);
const _amber = C(0xffde9a00);
const _yellow = C(0xffffc83a);
const _peach = C(0xffffbe8c);
const _cream = C(0xffffdca0);
const _pale = C(0xfffde6cc);
const _pink = C(0xffd9909f);
const _blush = C(0xfff7cdd4);
const _hot = C(0xfffffae0);

class _Row {
  const _Row(this.a, this.far, this.near);
  final double a;

  /// The colour at the edge of the picture.
  final Color far;

  /// The colour at the point.
  final Color near;
}

/// The streaks, by the direction they point in, in degrees: -90 is up.
List<_Row> _fan() {
  final rows = <_Row>[];
  void add(double a, Color far, [Color? near]) =>
      rows.add(_Row(a, far, near ?? mix(far, _hot, 0.6)));

  // Fills from..to with [count] rows, one streak each. Their tone drifts
  // through [tones] from one end of the zone to the other and wanders on
  // the way; now and then one is an accent, a thin line that sits close to
  // its neighbours. With [crisp], some streaks start a hair after the last
  // one in a tone of their own, which gives them a hard edge; [jitter] lets
  // neighbouring streaks differ more. Near the point every row melts into
  // the zone's tone warmed towards [glow], so where they crowd together
  // they are one glow.
  void zone(
    double from,
    double to,
    int seed,
    int count,
    List<Color> tones,
    List<Color> accents, {
    double accent = 0.42,
    double crisp = 0,
    double jitter = 0,
    Color glow = _gold,
    double heat = 0.5,
  }) {
    const hair = 0.14;
    bool isAccent(int i) => i >= 0 && i < count && hash(seed, i + 300) < accent;
    bool isCrisp(int i) =>
        i < count &&
        !isAccent(i) &&
        !isAccent(i - 1) &&
        hash(seed, i + 700) < crisp;
    // The gap before each row, and one after the last: a share of the zone,
    // or (when negative) a hair in degrees.
    final gaps = [
      for (var i = 0; i <= count; i++)
        if (isCrisp(i))
          -hair
        else if (isAccent(i) || isAccent(i - 1))
          0.35 + 0.2 * hash(seed, i)
        else
          0.6 + hash(seed, i),
    ];
    final hairs = gaps.fold<double>(0, (s, g) => g < 0 ? s - g : s);
    final shares = gaps.fold<double>(0, (s, g) => g > 0 ? s + g : s);
    final scale = (to - from - hairs) / shares;
    var a = from;
    for (var i = 0; i < count; i++) {
      a += gaps[i] < 0 ? -gaps[i] : gaps[i] * scale;
      final drift =
          0.5 * i / (count - 1) + 0.5 * noise(i * 0.3 + seed * 7.3, seed);
      final tone = ramp(tones, drift);
      final c = isAccent(i)
          ? accents[(hash(seed, i + 500) * accents.length).floor()]
          : ramp(tones, drift + jitter * (hash(seed, i + 900) - 0.5));
      rows.add(_Row(a, c, mix(tone, glow, heat)));
    }
  }

  // Left of the point, below the upper wedge: the dark gap on the horizon,
  // then a thin band of level streaks.
  add(-180, _slot, mix(_slot, _tang, 0.4));
  add(-179.6, _slot, mix(_slot, _tang, 0.4));
  zone(
    -179.6,
    -173.6,
    1,
    7,
    [_rust, _tang, _orange],
    [_cream, _yellow, _gold],
    accent: 0.35,
    crisp: 0.3,
    jitter: 0.3,
    glow: _hot,
    heat: 0.7,
  );
  add(_upperFrom, _gold, _hot);
  // Under the upper wedge: only the part next to the point is seen.
  add(-157, _gold, _hot);
  // The edge of the top bundle, bright against the black.
  add(-141.3, _gold, _cream);
  add(-141.1, _cream, _hot);
  add(-140.8, _gold, _cream);
  zone(
    -140.8,
    -136.5,
    2,
    6,
    [_gold, _tang, _orange, _rust],
    [_cream, _pale, _darkRed],
    heat: 0.6,
  );
  zone(
    -136.5,
    -114.5,
    3,
    23,
    [_rust, _darkRed, _wine, _maroon, _wine],
    [_red, _rust, _orange],
    accent: 0.4,
    heat: 0.55,
  );
  zone(
    -114.5,
    -97,
    4,
    18,
    [_wine, _darkRed, _red, _rust, _red],
    [_tang, _gold, _maroon],
    heat: 0.55,
  );
  // Left of the top ribbon: deep red, so the ribbon stands out.
  zone(
    -97,
    -84.9,
    5,
    12,
    [_rust, _red, _darkRed, _red],
    [_blush, _tang, _gold],
    heat: 0.6,
  );
  // The top ribbon: pale pink with a white edge, paler towards the point.
  add(-84.7, _red, _gold);
  add(-84.5, _pale, _hot);
  add(-84.25, mix(_pink, _blush, 0.45), _hot);
  add(-73.3, _pink, _blush);
  add(-73.05, _rust, _gold);
  zone(
    -73.05,
    -57.6,
    6,
    11,
    [_darkRed, _red, _rust, _orange, _tang],
    [_gold, _cream, _blush],
    jitter: 0.2,
    heat: 0.6,
  );
  zone(
    -57.6,
    -25,
    7,
    16,
    [_orange, _tang, _gold, _tang],
    [_peach, _blush, _cream, _yellow],
    accent: 0.45,
    jitter: 0.3,
    glow: _cream,
    heat: 0.6,
  );
  // Just above the horizon on the right: overexposed by the point.
  zone(
    -25,
    -3.6,
    13,
    10,
    [_gold, _yellow, _gold],
    [_cream, _pale, _hot],
    accent: 0.45,
    jitter: 0.3,
    glow: _hot,
    heat: 0.85,
  );
  add(-3.6, _gold, _hot);
  // The horizon on the right: a soft darker line.
  add(-2.2, _ember, mix(_ember, _tang, 0.4));
  add(2.2, _ember, mix(_ember, _tang, 0.4));
  add(3.6, _gold, _hot);
  zone(
    3.6,
    13,
    8,
    6,
    [_yellow, _cream, _gold],
    [_hot, _pale],
    accent: 0.4,
    glow: _hot,
    heat: 0.85,
  );
  // Below it, a band of deep red.
  zone(
    13,
    37,
    9,
    10,
    [_rust, _red, _darkRed, _red, _rust],
    [_tang, _gold],
  );
  zone(
    37,
    59.2,
    10,
    12,
    [_red, _rust, _orange, _amberDeep, _amber],
    [_yellow, _gold, _cream],
  );
  // The bottom ribbons: a pink strip, its left edge white, then the amber
  // ribbon with a bright row along its right edge.
  add(59.4, _yellow, _hot);
  add(59.75, _pink, _blush);
  add(70.1, mix(_pink, _blush, 0.35), _hot);
  add(70.4, _pale, _hot);
  add(70.65, _yellow, _hot);
  add(71.5, _amber, const C(0xffffd660));
  add(96.6, _amberDeep, const C(0xfffbbb30));
  add(97, _red, _gold);
  zone(
    97,
    118.6,
    11,
    26,
    [_red, _darkRed, _red, _rust, _orange],
    [_tang, _gold, _yellow],
    accent: 0.35,
    crisp: 0.4,
    jitter: 0.4,
  );
  // Next to the lower wedge: pale streaks and bunched hairlines.
  zone(
    118.6,
    153.4,
    12,
    52,
    [_orange, _tang, _gold, _yellow, _cream, _gold],
    [_cream, _blush, _pale, _hot, _yellow],
    accent: 0.4,
    crisp: 0.35,
    jitter: 0.45,
    glow: _cream,
    heat: 0.6,
  );
  add(153.7, _cream, _hot);
  add(_lowerFrom, _gold, _hot);
  // Under the lower wedge.
  add(161, _tang, _hot);
  zone(
    _lowerTo,
    175,
    14,
    7,
    [_gold, _tang, _orange],
    [_cream, _pale, _yellow],
    accent: 0.35,
    crisp: 0.3,
    glow: _hot,
    heat: 0.7,
  );
  add(175.4, _slot, mix(_slot, _tang, 0.4));
  add(180, _slot, mix(_slot, _tang, 0.4));
  return rows;
}

final GalleryEntry tunnelEntry = stillLayers(
  'Redshift',
  'Some 240 thin rows, all ending at one point, each turning as it closes '
      'in so the fan swirls and warming from a deep tone at the edge to a hot '
      'one at the point. Two black wedges with round tips lie over the left '
      'side, on top of a small flare at the point.',
  aspect: _aspect,
  tessellation: 24,
  (k) {
    final open = 0.5 + k[0];
    final twist = 0.62 + k[1] * 0.98;
    final rows = _fan();

    // Opens the two wedges by [open] and squeezes the bundles next to them
    // to make room, leaving the bands and the horizon where they are.
    double warp(double a) {
      final upper = _upperFrom + (_upperTo - _upperFrom) * open;
      final lower = _lowerTo - (_lowerTo - _lowerFrom) * open;
      if (a <= _upperFrom || a >= _lowerTo || a.abs() <= _horizon) return a;
      if (a < _upperTo) return _upperFrom + (a - _upperFrom) * open;
      if (a < -_horizon) {
        return lerpD(upper, -_horizon, (a - _upperTo) / (-_horizon - _upperTo));
      }
      if (a < _lowerFrom) {
        return lerpD(_horizon, lower, (a - _horizon) / (_lowerFrom - _horizon));
      }
      return lower + (a - _lowerFrom) * open;
    }

    // How hard a streak turns on its way in: the same all over the top,
    // a little less below, and hardly at all on the lower left.
    double bend(double a) => lerpD(
          lerpD(0.41, 0.33, smooth((a + 10) / 20)),
          0.08,
          smooth((a - 90) / 70),
        );

    Offset at(double design, double r) {
      final a = warp(design);
      // Inside a small radius the turn stops and the row runs straight in.
      final s = math.max(r, 0.04) / _reach;
      final half = a * math.pi / 360;
      final psi = 2 * math.atan(math.tan(half) * math.pow(s, bend(a) * twist));
      final d = math.max(r, 0);
      // Right at the point everything is pressed flat onto the horizon.
      final flat = 1 - math.exp(-math.pow(d / 0.06, 1.5));
      return Offset(
        _vx + d * math.cos(psi) / _aspect,
        _vy + d * math.sin(psi) * flat,
      );
    }

    // Where a row pointing in [design] starts: a little past the edge of
    // the picture, so its colour turns from far to near on screen.
    double far(double design) {
      final a = warp(design) * math.pi / 180;
      final c = math.cos(a);
      final s = math.sin(a);
      var d = 2.0;
      if (c < -1e-6) d = math.min(d, (_vx + 0.05) * _aspect / -c);
      if (c > 1e-6) d = math.min(d, (1.05 - _vx) * _aspect / c);
      if (s < -1e-6) d = math.min(d, (_vy + 0.05) / -s);
      if (s > 1e-6) d = math.min(d, (1.05 - _vy) / s);
      return d + 0.08;
    }

    // From outside the picture (u = 0) to the point (u = 1), slowing down
    // at the end, so each row's last handle is short and its turn onto the
    // horizon stays tight.
    double radius(double design, double u) =>
        far(design) * (1 - u) * (1 - 0.85 * u);

    // A mesh holds at most 40 rows, so the fan is cut into pieces that
    // overlap by one patch.
    final pieces = <OMeshRect>[];
    for (var start = 0; start < rows.length - 1; start += 38) {
      final part = rows.sublist(start, math.min(start + 40, rows.length));
      pieces.add(
        surface(
          cols: 2,
          rows: part.length,
          bg: start == 0 ? _void : null,
          at: (i, u) => at(part[i].a, radius(part[i].a, u)),
          color: (i, c, _) => c == 0 ? part[i].far : part[i].near,
        ),
      );
    }

    // The cubic that a row of the fan draws: its ends, and handles a third
    // of the way along the tangent, measured the way [surface] measures it.
    List<Offset> cubic(double a) {
      const d = 0.0005;
      Offset p(double u) => at(a, radius(a, u));
      final p0 = p(0);
      final p3 = p(1);
      return [
        p0,
        p0 + (p(d) - p(-d)) / (6 * d),
        p3 - (p(1 + d) - p(1 - d)) / (6 * d),
        p3,
      ];
    }

    Offset bez(List<Offset> c, double t) {
      final s = 1 - t;
      return c[0] * (s * s * s) +
          c[1] * (3 * s * s * t) +
          c[2] * (3 * s * t * t) +
          c[3] * (t * t * t);
    }

    // Distance on screen, in heights of the picture.
    double apart(Offset p, Offset q) =>
        Offset((p.dx - q.dx) * _aspect, p.dy - q.dy).distance;
    const point = Offset(_vx, _vy);

    // Where along cubic [c] it comes closest to [p], and how close.
    (double, double) closest(List<Offset> c, Offset p) {
      const steps = 48;
      var best = 0.0;
      var gap = double.infinity;
      for (var i = 0; i <= steps; i++) {
        final d = apart(bez(c, i / steps), p);
        if (d < gap) {
          gap = d;
          best = i / steps;
        }
      }
      var lo = (best - 1 / steps).clamp(0.0, 1.0);
      var hi = (best + 1 / steps).clamp(0.0, 1.0);
      for (var i = 0; i < 24; i++) {
        final m1 = lo + (hi - lo) / 3;
        final m2 = hi - (hi - lo) / 3;
        if (apart(bez(c, m1), p) < apart(bez(c, m2), p)) {
          hi = m2;
        } else {
          lo = m1;
        }
      }
      final t = (lo + hi) / 2;
      return (t, apart(bez(c, t), p));
    }

    // Finds t in lo..hi where [inside] turns false, given it is true at lo.
    double edgeOf(bool Function(double t) inside, double lo, double hi) {
      var a = lo;
      var b = hi;
      for (var i = 0; i < 30; i++) {
        final m = (a + b) / 2;
        if (inside(m)) {
          a = m;
        } else {
          b = m;
        }
      }
      return a;
    }

    // A black wedge over the fan, from one streak to another, ending in a
    // round tip whose front is [front] from the point. Its rows follow the
    // fan's own curves, so its sides sit exactly on streaks, and fade out
    // over a hair.
    OMeshRect wedge(double from, double to, double front) {
      const n = 8;
      final sides = [cubic(from), cubic(to)];

      // The tip is a circle touching both sides: find the streak [mid]
      // that runs midway between them at a distance [reach] from the
      // point, and the circle's centre and radius there.
      var mid = (from + to) / 2;
      var centre = point;
      var round = 0.0;
      var reach = 2 * front;
      for (var pass = 0; pass < 4; pass++) {
        Offset across(double a) {
          final c = cubic(a);
          return bez(c, edgeOf((t) => apart(bez(c, t), point) > reach, 0, 1));
        }

        var lo = from;
        var hi = to;
        for (var i = 0; i < 18; i++) {
          mid = (lo + hi) / 2;
          final p = across(mid);
          if (closest(sides[0], p).$2 < closest(sides[1], p).$2) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        centre = across(mid);
        round = math.min(closest(sides[0], centre).$2, 0.8 * reach);
        reach = front + round;
      }

      // -1..1 across the wedge, bunched towards the sides, so the row ends
      // fall evenly around the tip.
      final xs = [
        for (var i = 0; i < n; i++)
          -math.cos(math.pi * ((i - 1) / (n - 3)).clamp(0.0, 1.0)),
      ];
      double edge(int i) =>
          xs[i] < 0 ? lerpD(from, mid, xs[i] + 1) : lerpD(mid, to, xs[i]);

      // Each row stops where it leaves the circle on the side of the point.
      double end(int i) {
        final c = cubic(edge(i));
        final (t, gap) = closest(c, centre);
        if (gap >= round) return t;
        return edgeOf((t) => apart(bez(c, t), centre) < round, t, 1);
      }

      final ends = [for (var i = 0; i < n; i++) end(i.clamp(1, n - 2))];
      // The sides stop a little short of where they touch the circle, so
      // the end of the wedge runs on along them, then round the tip.
      for (final (side, row) in [(0, 0), (1, n - 1)]) {
        final c = sides[side];
        final touch = bez(c, ends[row]);
        ends[row] = edgeOf(
          (t) => apart(bez(c, t), touch) > 0.6 * round,
          0,
          ends[row],
        );
      }
      final sign = (to - from).sign;

      return surface(
        cols: 3,
        rows: n,
        us: const [0, 0.995, 1],
        flow: true,
        at: (i, u) {
          final t = ends[i] * u;
          if (i == 0 || i == n - 1) return bez(sides[i == 0 ? 0 : 1], t);
          // Inside, the rows keep a hair (0.0018 of the height) clear of
          // the sides; at the very tip they spread out to the outline, so
          // the tip fades out across its edge all the way round.
          final e = edge(i);
          final perDegree = apart(
            bez(cubic(e + 0.5), t),
            bez(cubic(e - 0.5), t),
          );
          final inside = e - xs[i] * sign * 0.0018 / math.max(perDegree, 1e-4);
          return bez(
            // Starts past the column at 0.995, so its handles stay put.
            cubic(lerpD(inside, e, smooth((u - 0.996) / 0.004))),
            t,
          );
        },
        color: (i, c, _) =>
            i == 0 || i == n - 1 || c == 2 ? fade(_void, 0) : _void,
      );
    }

    // A pinpoint, and a small flare drawn out along the horizon: rings of
    // ellipses, white in the middle, fading out in their own warm colour.
    // It lies under the wedges, so their tips stay black.
    final flare = [
      (0.0, 0.0, white),
      (0.004, 0.004, white),
      (0.022, 0.0065, fade(_hot, 0.8)),
      (0.07, 0.015, fade(_cream, 0.3)),
      (0.16, 0.03, fade(_cream, 0)),
    ];
    final glow = surface(
      cols: 7,
      rows: flare.length,
      closed: true,
      at: (ring, u) {
        final (w, h, _) = flare[ring];
        return Offset(
          _vx +
              (0.006 * math.max(0, ring - 2) + w * math.cos(tau * u)) / _aspect,
          _vy + h * math.sin(tau * u),
        );
      },
      color: (ring, _, __) => flare[ring].$3,
    );

    return [
      ...pieces,
      glow,
      wedge(_upperFrom, _upperTo, 0.024),
      wedge(_lowerFrom, _lowerTo, 0.045),
    ];
  },
  knobs: const [Knob('Opening', 0.5), Knob('Twist', 0.4)],
);
