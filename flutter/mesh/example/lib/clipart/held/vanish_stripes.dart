import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;
const _black = C(0xff040208);
const _hot = C(0xfffff2f6);
const double _deg = math.pi / 180;

/// How many degrees apart the two columns of a hard edge are: about a pixel
/// at the far end of a stripe in a gallery tile.
const _eps = 0.12;

/// No wedge gets narrower than this, so the columns of its two edges never
/// cross.
const double _minWidth = 2.5 * _eps;

/// How wide, in degrees, the bright line along the top of a lit stripe is.
const _rimWidth = 0.22;

/// Where the rows sit along a ray, as a fraction of the way from the point
/// to the edge of the picture: at the point, a little way out, and past the
/// edge, so no end shows. Between the first two, each stripe comes out of
/// the color at the point. The crimson band along the horizon takes longer
/// over it, so its thin lines are faint where they get thinner than a pixel.
List<double> _along(double angle) {
  final band = smooth((angle + 19) / 5) * (1 - smooth((angle + 5) / 3));
  return [0, 0.25 + 0.25 * band, 1.1];
}

/// The colors of a ray at the last two of [_along]. At the point itself the
/// color depends only on the direction; see [_pointColor].
typedef _Ray = List<Color>;

const List<Color> _dark = [_black, _black];

/// The color every ray starts with at the point, by direction (0 points
/// left, 90 straight down): black up in the sky, warming towards the
/// horizon, white-hot through the bright block and dark red in the floor.
/// Stripes and gaps that sit side by side start alike, so where the wedges
/// get thinner than a pixel they merge into one color instead of breaking
/// up into steps.
Color _pointColor(double angle) {
  const stops = [
    (-92.0, _black),
    (-30.0, _black),
    (-15.0, C(0xffb0285a)),
    (-5.0, C(0xffff9ab0)),
    (0.0, _hot),
    (40.0, _hot),
    (52.0, C(0xff8a1428)),
    (70.0, C(0xff3a0610)),
    (92.0, _black),
  ];
  for (var i = 1; i < stops.length; i++) {
    final (a, c) = stops[i];
    if (angle <= a) {
      final (a0, c0) = stops[i - 1];
      return mix(c0, c, (angle - a0) / (a - a0));
    }
  }
  return _black;
}

/// One wedge of the fan, [width] degrees wide before it is fitted.
class _Wedge {
  const _Wedge(
    this.width,
    this.top, {
    _Ray? bottom,
    this.rim,
    this.gap = false,
  }) : bottom = bottom ?? top;

  /// A dark gap between stripes, black unless [ray] says otherwise; the
  /// Gaps knob makes these wider or narrower.
  const _Wedge.gap(double width, [_Ray ray = _dark])
      : this(width, ray, gap: true);

  final double width;

  /// Colors along the upper edge of the wedge and along its lower edge.
  final _Ray top;
  final _Ray bottom;

  /// A thin bright line along the upper edge, if any.
  final _Ray? rim;
  final bool gap;
}

/// A stripe lit along its upper edge; [rim] adds a thin bright line there.
_Wedge _lit(
  double width,
  _Ray ray, {
  double lift = 0.12,
  double shade = 0,
  bool rim = false,
}) =>
    _Wedge(
      width,
      [for (final c in ray) mix(c, white, lift)],
      bottom: [for (final c in ray) mix(c, _black, shade)],
      rim: rim ? [for (final c in ray) mix(c, white, 0.4)] : null,
    );

// The upper fan. Each blade is deep blue a quarter of the way out and
// luminous at the far end; the ones that reach the top-left corner are the
// brightest, the near-vertical ones over the point stay dim.
const _navy = [C(0xff080c38), C(0xff1e2898)];
const _blue = [C(0xff101870), C(0xff3448f4)];
const _ice = [C(0xff28329a), C(0xffa8b8ff)];
const _periwinkle = [C(0xff181a88), C(0xff6c6cff)];
const _iris = [C(0xff16128a), C(0xff5448f8)];
const _violet = [C(0xff1a1086), C(0xff7444ff)];
const _orchid = [C(0xff260c8a), C(0xff9a40ff)];
const _magenta = [C(0xff380a6a), C(0xfff448e0)];
const _indigo = [C(0xff0e0a52), C(0xff4632e0)];
const _plum = [C(0xff2a0a3c), C(0xffc04ab0)];

/// A blade of the upper fan, lit along its upper side.
_Wedge _blade(double width, _Ray ray, {bool rim = false}) =>
    _lit(width, ray, lift: 0.03, shade: 0.15, rim: rim);

/// The upper fan, from straight up to the horizon: a few broad blades
/// against hairlines, now and then two touching, with black between.
final List<_Wedge> _sky = [
  const _Wedge.gap(2.5),
  _blade(1.4, _navy),
  const _Wedge.gap(2.2),
  _blade(0.3, _ice),
  const _Wedge.gap(1.6),
  _blade(2.4, _navy),
  _blade(1, _blue),
  const _Wedge.gap(3.2),
  _blade(0.3, _periwinkle),
  const _Wedge.gap(1.4),
  _blade(1.8, _indigo),
  const _Wedge.gap(2.4),
  _blade(4.4, _iris, rim: true),
  _blade(1.2, _indigo),
  const _Wedge.gap(2.6),
  _blade(3.4, _blue),
  const _Wedge.gap(2.6),
  _blade(0.3, _periwinkle),
  const _Wedge.gap(1),
  _blade(3.8, _violet, rim: true),
  _blade(1.2, _magenta),
  const _Wedge.gap(2.4),
  _blade(3.2, _orchid, rim: true),
  const _Wedge.gap(0.8),
  _blade(0.3, _blue),
  const _Wedge.gap(2),
  _blade(2.6, _indigo),
  const _Wedge.gap(1.4),
  _blade(0.3, _plum),
  const _Wedge.gap(1.2),
];

// The crimson band along the horizon: near-black slabs that glow deep red
// towards the point, carried by bright red lines.
const _maroon = [C(0xff7a0c28), C(0xff140208)];
const _crimson = [C(0xffff3a5a), C(0xffe0183a)];
const _scarlet = [C(0xffff3048), C(0xffc8102c)];

/// The dark between them glows a little towards the point.
const List<Color> _ember = [C(0xff4a0818), _black];

/// The band along the horizon, top to bottom.
const _horizon = [
  _Wedge.gap(1),
  _Wedge(1.4, _maroon),
  _Wedge(0.4, _crimson),
  _Wedge.gap(0.6, _ember),
  _Wedge(2, _scarlet, bottom: _maroon),
  _Wedge(0.3, _crimson),
  _Wedge.gap(0.8, _ember),
  _Wedge(0.4, _crimson),
  _Wedge(1.2, _maroon),
  _Wedge.gap(1.2),
];

// The bright block, by family: a quarter of the way out, and at the far
// end. Every one is deeper at the far end and pales towards the point.
const _lilac = [C(0xffdeacff), C(0xffae78fa)];
const _frost = [C(0xfff6e2ff), C(0xffc89cf8)];
const _pale = [C(0xffffc0e2), C(0xffe090d4)];
const _pink = [C(0xffff80b8), C(0xffdc3884)];
const _orange = [C(0xffff9838), C(0xffe03a18)];
const _amber = [C(0xffffb850), C(0xffff7020)];
const _coral = [C(0xffff9078), C(0xffec5640)];
const _red = [C(0xffff4458), C(0xffbc102c)];

/// A dark rose stripe that sets off the light ones around it.
const _rose = [C(0xffc84480), C(0xff70103c)];

/// A thin dark red seam between stripes of the block.
const _seam = [C(0xff4a0c22), C(0xff220410)];

/// The bright block below the horizon, top to bottom: a tight bunch of
/// orange stripes and a wide gap, then pale and deep lilac with orange and
/// pink among them, then red.
final List<_Wedge> _block = [
  _lit(1, _orange),
  const _Wedge.gap(0.3, _seam),
  _lit(2.6, _orange, rim: true),
  const _Wedge.gap(0.25, _seam),
  _lit(0.6, _amber),
  const _Wedge.gap(2),
  _lit(0.3, _frost, lift: 0.5),
  const _Wedge.gap(0.4, _seam),
  _lit(3.2, _frost, rim: true),
  _lit(0.9, _orange),
  _lit(1.8, _lilac),
  _lit(0.3, _pink),
  _lit(2.2, _frost),
  _lit(1.2, _coral),
  _lit(0.6, _pale),
  const _Wedge.gap(0.3, _seam),
  _lit(3, _lilac, rim: true),
  _lit(0.8, _orange),
  _lit(1.4, _frost),
  _lit(0.8, _rose),
  _lit(1.6, _pale),
  _lit(0.9, _red),
  _lit(1.8, _lilac),
  const _Wedge.gap(0.3, _seam),
  _lit(1.2, _coral),
  _lit(1.6, _frost),
  _lit(0.7, _pink),
  _lit(1.4, _lilac),
  _lit(1.8, _pink),
  const _Wedge.gap(0.4),
  _lit(2.2, _red, rim: true),
  const _Wedge.gap(0.3),
  _lit(1, _red),
  _lit(0.8, _rose),
  const _Wedge.gap(1),
];

/// Red-orange stripes on black below the block: hottest where they meet the
/// bottom edge, and deeper red towards the right edge.
List<_Wedge> _floor() {
  var slot = 0;
  double h() => hash(73, slot++);
  const count = 9;
  final wedges = <_Wedge>[];
  var shade = false;
  for (var i = 0; i < count; i++) {
    final t = i / (count - 1);
    // Saturated red-orange, dimming towards the right edge. A stripe that
    // touches the one before is a deep crimson.
    final c = shade
        ? const C(0xffc0102a)
        : mix(const C(0xffff4a14), const C(0xffff1a2c), h());
    final b = 1 - smooth((t - 0.5) / 0.5) * 0.75;
    _Ray ray(Color base) => [
          mix(base, const C(0xff2a0408), 0.75),
          mix(base, _black, 1 - b),
        ];
    final s = h();
    final width = s < 0.25 ? 0.3 : lerpD(0.9, 2.4, h());
    // Lit along the upper edge: hotter and more orange there.
    wedges.add(
      _Wedge(
        width,
        ray(mix(c, const C(0xffff8a2a), 0.35)),
        bottom: ray(mix(c, const C(0xffa00a26), 0.3)),
      ),
    );
    shade = !shade && i < count - 1 && h() < 0.5;
    if (shade) continue;
    final r = h();
    final gap = r < 0.3 ? 0.4 : lerpD(1.2, 3.2, h());
    // The last gap is the black wedge under the point.
    wedges.add(_Wedge.gap(gap * (0.8 + t) + (i == count - 1 ? 4 : 0)));
  }
  return wedges;
}

/// The four parts of the fan, top to bottom, each with the angles it fills.
/// The Gaps knob trades stripe for gap inside each part, so the parts
/// themselves stay put.
final List<({double from, double to, List<_Wedge> wedges})> _parts = [
  (from: -92.0, to: -15.0, wedges: _sky),
  (from: -15.0, to: -2.0, wedges: _horizon),
  (from: -2.0, to: 50.0, wedges: _block),
  (from: 50.0, to: 92.0, wedges: _floor()),
];

/// The widths of [wedges] in degrees: gaps scaled by [gaps], all of them
/// stretched to fill [span], and none narrower than [_minWidth].
List<double> _fit(List<_Wedge> wedges, double span, double gaps) {
  double sum(Iterable<double> xs) => xs.fold(0, (s, x) => s + x);
  final raw = [for (final w in wedges) w.width * (w.gap ? gaps : 1)];
  var scale = span / sum(raw);
  for (var i = 0; i < 3; i++) {
    final thin = raw.where((s) => s * scale < _minWidth);
    scale = (span - thin.length * _minWidth) / (sum(raw) - sum(thin));
  }
  final sizes = [for (final s in raw) math.max(s * scale, _minWidth)];
  final fix = span / sum(sizes);
  return [for (final s in sizes) s * fix];
}

/// One column of the fan: a direction, its colors along it, and whether a
/// mesh may be cut there.
typedef _Col = ({double angle, _Ray ray, bool cut});

List<_Col> _columns(double gaps) {
  final cols = <_Col>[];
  for (final part in _parts) {
    final sizes = _fit(part.wedges, part.to - part.from, gaps);
    var a = part.from;
    for (var i = 0; i < sizes.length; i++) {
      // Each wedge is two columns a hair inside its ends (three with a rim),
      // so neighbors meet in a hard edge. A gap is one flat color across, so
      // a mesh can be cut on either of its columns.
      final w = part.wedges[i];
      final end = a + sizes[i];
      final rim = w.rim;
      if (rim != null) cols.add((angle: a + _eps / 2, ray: rim, cut: false));
      cols
        ..add(
          (
            angle: a + _eps / 2 + (rim == null ? 0 : _rimWidth),
            ray: w.top,
            cut: w.gap,
          ),
        )
        ..add((angle: end - _eps / 2, ray: w.bottom, cut: w.gap));
      a = end;
    }
  }
  return cols;
}

final GalleryEntry vanishStripesEntry = stillLayers(
  'Vanishing Point',
  'Stripes fanning out from one point on the right edge. Every edge is two '
      'columns a hair apart, and color runs along each stripe from one '
      'shared color at the point.',
  aspect: _aspect,
  (k) {
    final vp = Offset(1, k[1]);
    final cols = _columns(k[0]);

    // How far a ray from the point runs before it leaves the picture; the
    // last row goes a little past that, so no end shows.
    double exit(double phi) {
      final dx = math.cos(phi) / _aspect;
      final dy = math.sin(phi);
      var t = 10.0;
      if (dx > 0.001) t = math.min(t, vp.dx / dx);
      if (dy < -0.001) t = math.min(t, vp.dy / -dy);
      if (dy > 0.001) t = math.min(t, (1 - vp.dy) / dy);
      return t;
    }

    // Three rows along every ray; see [_along].
    OMeshRect piece(List<_Col> part, {Color? bg}) => grid(
          part.length,
          3,
          straight: true,
          bg: bg,
          at: (c, r) {
            final phi = part[c].angle * _deg;
            final rad = _along(part[c].angle)[r] * exit(phi);
            return (
              vp.dx - rad * math.cos(phi) / _aspect,
              vp.dy + rad * math.sin(phi),
            );
          },
          color: (c, r) =>
              r == 0 ? _pointColor(part[c].angle) : part[c].ray[r - 1],
        );

    // A mesh holds at most 40 columns, so the fan is cut into pieces. Each
    // cut sits on a gap column that both pieces share, with the same place
    // and colors in each, so the cut cannot show and no hard edge is split.
    final meshes = <OMeshRect>[];
    var start = 0;
    while (start < cols.length - 1) {
      var end = math.min(start + 39, cols.length - 1);
      if (end < cols.length - 1) {
        while (end > start + 1 && !cols[end].cut) {
          end--;
        }
      }
      meshes.add(
        piece(cols.sublist(start, end + 1), bg: meshes.isEmpty ? _black : null),
      );
      start = end;
    }

    // An overexposed knot right on the point, flattened a little.
    const coreR = [0.0, 0.025, 0.075];
    const coreA = [1.0, 0.45, 0.0];
    final core = polar(
      segments: 4,
      rings: coreR.length,
      start: math.pi / 2 - 0.3,
      sweep: math.pi + 0.6,
      squash: 0.8 * _aspect,
      center: (_) => vp,
      radius: (ring, _) => coreR[ring],
      color: (ring, _, __) => fade(
        mix(white, const C(0xffffb0d0), ring / (coreR.length - 1)),
        coreA[ring],
      ),
    );

    return [...meshes, core];
  },
  knobs: const [
    Knob('Gaps', 1.2, min: 0.3, max: 3),
    Knob('Horizon', 0.48, min: 0.4, max: 0.6),
  ],
);
