import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

const _ink = C(0xff02041a);
const _navy = C(0xff04072a);
const _indigo = C(0xff2420c0);
const _blue = C(0xff3a66ff);
const _violet = C(0xff7a4cff);
const _cyan = C(0xff4fe6ff);
const _teal = C(0xff1696c8);
const _red = C(0xffff2418);
const _orange = C(0xffff6a2a);
const _gold = C(0xffffe070);

/// Rotates [p] about [c] by an angle that is [strength] at the centre and
/// fades out over [radius]: one stroke of the marbling comb.
Offset _swirl(Offset p, Offset c, double strength, double radius) {
  final d = p - c;
  final a = strength * math.exp(-d.distanceSquared / (radius * radius));
  final cs = math.cos(a);
  final sn = math.sin(a);
  return c + Offset(d.dx * cs - d.dy * sn, d.dx * sn + d.dy * cs);
}

/// The colour of a row at a point `s` along the flow, given how hot the
/// row burns there.
typedef _Paint = Color Function(double s, double heat);

/// One row across the flow, at offset [o]. [q] adds up the part of the dark
/// gaps before it that a pinch can close; lines keep their width.
class _Row {
  const _Row(this.o, this.q, this.paint);

  final double o;
  final double q;
  final _Paint paint;
}

class _Rows {
  final _rows = <_Row>[];
  var _o = 0.0;
  var _q = 0.0;
  var _seed = 0;
  Color _ground = _ink;
  var _core = 0;
  final _cuts = <int>[];

  void _to(double d, _Paint paint, {double give = 0}) {
    assert(d > 0, 'each row must lie past the last');
    _o += d;
    _q += d * give;
    _rows.add(_Row(_o, _q, paint));
  }

  /// Ground of [color], [d] past the last row. A pinch can close the
  /// fraction [give] of it.
  void gap(double d, Color color, {double give = 0}) {
    final c = _ground = color;
    _to(d, (_, __) => c, give: give);
  }

  /// A hairline [w] to either side of its middle, back on the ground after.
  /// It thins and thickens along its length like ink that ran unevenly.
  void line(double w, Color color, {double run = 0.4}) {
    final g = _ground;
    final seed = _seed++;
    _to(w, (s, _) => mix(g, color, 1 - run * noise(s * 3 + 0.5, seed)));
    _to(w, (_, __) => g);
  }

  /// A bright edge: up to [color] over [w], then straight down to [after].
  void rim(double w, Color color, Color after) {
    _to(w, (_, __) => color);
    gap(0.003, after);
  }

  /// A red ribbon with a gold core: a short glow on the side it comes from,
  /// a crisp drop to the ground on the other.
  void hot(double glow, double w, {double dim = 0}) {
    final g = _ground;
    Color body(double h) => mix(mix(_red, _orange, h), g, dim);
    _to(glow, (_, h) => mix(g, mix(_red, g, dim), 0.3 + 0.1 * h));
    _to(w * 1.6, (_, h) => body(h));
    _to(w * 1.3, (_, h) => body(h));
    if (dim == 0) _core = _rows.length;
    _to(w, (_, h) => mix(mix(_gold, white, h), body(h), dim * 0.5));
    _to(w, (_, h) => body(h));
    _to(w, (_, __) => g);
  }

  /// Ends a layer on the last row, a plain ground the next layer starts
  /// from too, so the two meet without a seam.
  void cut() => _cuts.add(_rows.length - 1);

  /// The rows of each layer, measured from the core of the first undimmed
  /// hot line.
  List<List<_Row>> get layers {
    final zero = _rows[_core];
    final rows = [
      for (final r in _rows) _Row(r.o - zero.o, r.q - zero.q, r.paint),
    ];
    final ends = [0, ..._cuts, rows.length - 1];
    return [
      for (var i = 0; i < ends.length - 1; i++)
        rows.sublist(ends[i], ends[i + 1] + 1),
    ];
  }
}

/// From the dark pool on the right, across the bundle, to the teal shelf on
/// the left.
final List<List<_Row>> _layers = () {
  final r = _Rows()
    // The pool: soft rings, then a rim that brightens to a crisp edge.
    ..gap(0.01, _ink)
    ..gap(0.09, mix(_ink, _indigo, 0.16))
    ..gap(0.05, mix(_ink, _indigo, 0.04))
    ..gap(0.06, mix(_ink, _indigo, 0.26))
    ..gap(0.04, mix(_ink, _indigo, 0.1))
    ..gap(0.055, mix(_ink, _indigo, 0.55))
    ..rim(0.005, mix(_violet, white, 0.25), _navy)
    // The bundle.
    ..line(0.007, _blue)
    ..line(0.007, _violet)
    ..line(0.007, _cyan)
    ..gap(0.085, _navy, give: 0.95)
    ..cut()
    ..hot(0.009, 0.003)
    ..line(0.0055, _cyan)
    ..gap(0.02, _navy, give: 0.9)
    ..line(0.006, _violet)
    ..gap(0.012, _navy, give: 0.9)
    ..line(0.0055, _blue)
    ..hot(0.007, 0.0026, dim: 0.15)
    ..line(0.0055, _blue)
    ..gap(0.018, _navy, give: 0.9)
    ..line(0.0055, _blue)
    ..line(0.0055, _cyan)
    // The teal shelf: ribbons and hairlines, bunched and spread.
    ..gap(0.015, _ink)
    ..cut()
    ..gap(0.02, mix(_ink, _teal, 0.6))
    ..line(0.004, mix(_teal, _cyan, 0.7), run: 0.2)
    ..gap(0.03, mix(_ink, _teal, 0.32))
    ..gap(0.02, mix(_ink, _teal, 0.05))
    ..line(0.005, mix(_ink, _teal, 0.9))
    ..line(0.005, mix(_teal, _cyan, 0.5))
    ..gap(0.01, mix(_ink, _teal, 0.05))
    ..line(0.006, mix(_ink, _teal, 0.6))
    ..gap(0.03, mix(_ink, _teal, 0.75))
    ..gap(0.03, mix(_ink, _teal, 0.08))
    ..gap(0.035, mix(_ink, _teal, 0.45))
    ..line(0.004, mix(_teal, _cyan, 0.5))
    ..gap(0.04, mix(_ink, _teal, 0.12))
    ..gap(0.05, mix(_ink, _teal, 0.4))
    ..gap(0.08, _ink);
  return r.layers;
}();

/// Where the flow starts and ends, either side of the middle.
const _len = 0.66;

/// Where along the flow the columns sit: closer together round the hook,
/// fewer on the teal shelf, which bends gently.
const List<double> _ss = [
  -_len,
  -0.33,
  -0.17,
  -0.07,
  0.01,
  0.09,
  0.2,
  0.3,
  0.42,
  _len,
];
const List<double> _shelf = [-_len, -0.33, -0.1, 0.1, 0.3, _len];

/// The middle of the flow, in a space with square pixels (x runs
/// 0.._aspect), and the way it runs.
const _center = Offset(0.30, 0.494);
const _angle = 1.28;

/// Where along the flow the bundle pinches, and where it splays after.
const _pinchAt = 0.19;
const _splayAt = 0.4;

final GalleryEntry marblingEntry = stillLayers(
  'Undertow',
  'Straight rows of hairlines and two red lines with gold cores, dragged by '
      'three swirls the way a stylus drags ink on water. A pinch closes the '
      'dark gaps between the lines but keeps the lines their width.',
  (k) {
    final dir = Offset(math.cos(_angle), math.sin(_angle));
    final across = Offset(-dir.dy, dir.dx);

    Offset warp(double s, _Row r) {
      final pinch =
          k[2] * (bell(s - _pinchAt, 0.08) - 0.6 * bell(s - _splayAt, 0.08));
      // The pinch moves the bundle; the pools either side follow less the
      // further out they lie.
      final reach = smooth((0.32 - r.o.abs()) / 0.17);
      var p = _center + dir * s + across * (r.o - pinch * r.q * reach);
      p = _swirl(p, const Offset(0.4, 0.44), 2.9 * k[0], 0.2);
      p = _swirl(p, const Offset(0.12, 0.74), -0.8 * k[0], 0.2);
      return _swirl(p, const Offset(0.38, 0.8), -k[1], 0.18);
    }

    // A line burns hotter where it bends hard.
    double heat(double s, _Row r) {
      const h = 0.004;
      final a = warp(s - h, r);
      final b = warp(s, r);
      final c = warp(s + h, r);
      final d1 = (c - a) / (2 * h);
      final d2 = (c - b * 2 + a) / (h * h);
      final v = d1.distance;
      final bend = (d1.dx * d2.dy - d1.dy * d2.dx).abs() / (v * v * v);
      return smooth((bend - 8) / 30);
    }

    OMeshRect layer(List<_Row> rows, List<double> ss, {Color? bg}) => surface(
          cols: ss.length,
          rows: rows.length,
          us: [for (final s in ss) (s + _len) / (2 * _len)],
          bg: bg,
          at: (row, u) {
            final p = warp(lerpD(-_len, _len, u), rows[row]);
            return Offset(p.dx / _aspect, p.dy);
          },
          color: (row, _, u) {
            final s = lerpD(-_len, _len, u);
            return rows[row].paint(s, heat(s, rows[row]));
          },
        );

    return [
      layer(_layers[2], _shelf, bg: _ink),
      layer(_layers[0], _ss),
      layer(_layers[1], _ss),
    ];
  },
  knobs: const [
    Knob('Swirl', 1, min: 0.75, max: 1.15),
    Knob('Sweep', 1, min: 0.3, max: 1.5),
    Knob('Squeeze', 0.85, max: 1),
  ],
  tessellation: 24,
  aspect: _aspect,
);
