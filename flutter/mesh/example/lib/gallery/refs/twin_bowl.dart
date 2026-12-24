import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// The middle of the gap, in units of the width.
const double _mid = 0.5 / _aspect;

/// Where the arc ends and the edge of the cone carries on straight, in
/// radians from the bottom of the arc.
const double _tip = 70 * math.pi / 180;

/// Light from the near black of the gap up to lilac white, one stop for
/// every 20 of brightness.
const _violet = [
  C(0xff000008),
  C(0xff27075d),
  C(0xff47148d),
  C(0xff6226ad),
  C(0xff7838c2),
  C(0xff8e4ddd),
  C(0xff9f62e5),
  C(0xffb277ef),
  C(0xffc08cf6),
  C(0xffcfa5f9),
  C(0xffdebefd),
  C(0xffebd6fe),
];

Color _shade(double l) => ramp(_violet, l / 220);

/// The smaller of [a] and [b], with the corner where they cross rounded off
/// so that a row built from it stays smooth.
double _softMin(double a, double b) =>
    (a + b - math.sqrt((a - b) * (a - b) + 1e-7)) / 2;

/// The columns of the right half: degrees along the arc, then shares of the
/// straight edge.
const _arc = <double>[0, 20, 40, 51, 59, 65, 70];
const _line = [0.12, 0.35, 0.65, 1.0];

/// Past the tip the edge runs straight along the tangent for [_reach]
/// radii, then turns [_lean] steeper over [_turn] radii, and runs straight
/// again out past the side of the picture.
const _reach = 1.4;
const double _lean = 10 * math.pi / 180;
const _turn = 0.6;

/// The edge of one bowl, worked in units of the width both ways so that the
/// arc comes out round: the bottom of a circle up to [_tip] on either side,
/// then the edge of the cone of light above it.
class _Edge {
  _Edge(this.r, double gap) : cy = _mid - gap / _aspect / 2 - r;

  final double r;
  final double cy;

  double get _tipX => r * math.sin(_tip);
  double get _tipY => cy + r * math.cos(_tip);
  double get _curl => _lean / (_turn * r);

  /// Where the straight part ends and the turn starts, and where it ends.
  Offset get _bent => Offset(
        _tipX + math.cos(_tip) * _reach * r,
        _tipY - math.sin(_tip) * _reach * r,
      );
  Offset get _turned =>
      _bent +
      Offset(
            math.sin(_tip + _lean) - math.sin(_tip),
            math.cos(_tip + _lean) - math.cos(_tip),
          ) /
          _curl;
  double get _run =>
      (_reach + _turn) * r + (0.56 - _turned.dx) / math.cos(_tip + _lean);

  /// Places along the edge, as one number that runs like an angle round the
  /// arc and then on past the tip at the same speed.
  double arc(double degrees) => degrees * math.pi / 180;
  double line(double share) => _tip + share * _run / r;
  double get end => line(1);

  Offset at(double s) {
    final a = s.abs();
    final t = a / 1 * r - _tip * r;
    final Offset p;
    if (a <= _tip) {
      p = Offset(r * math.sin(a), cy + r * math.cos(a));
    } else if (t <= _reach * r) {
      p = Offset(_tipX + math.cos(_tip) * t, _tipY - math.sin(_tip) * t);
    } else if (t <= (_reach + _turn) * r) {
      final f = _tip + _curl * (t - _reach * r);
      p = _bent +
          Offset(math.sin(f) - math.sin(_tip), math.cos(f) - math.cos(_tip)) /
              _curl;
    } else {
      p = _turned +
          Offset(math.cos(_tip + _lean), -math.sin(_tip + _lean)) *
              (t - (_reach + _turn) * r);
    }
    return Offset(0.5 + (s < 0 ? -p.dx : p.dx), p.dy);
  }

  /// The top row: just above the picture, or on the edge where the edge is
  /// higher still.
  double top(double s) => _softMin(-0.15, at(s).dy);
}

OMeshRect _bowl(double gap, double radius, {bool below = false}) {
  final e = _Edge(radius, gap);
  final right = [
    for (final d in _arc) e.arc(d),
    for (final f in _line) e.line(f),
  ];
  final cols = [for (final s in right.reversed) -s, ...right.skip(1)];

  // A hair past the middle of the gap, so the two bowls overlap there.
  const bottom = _mid + 0.002;
  final deepest = e.at(0).dy - e.top(0);

  /// A row inside the edge: [h] radii over the bottom of the arc, coming
  /// down to meet the edge, tangentially, at [meet].
  double over(double s, double h, double meet) {
    final u = s.abs() / meet;
    final w = u >= 1 ? 0 : (1 - u * u * u) * (1 - math.pow(u, 8));
    return (e.at(s).dy - e.top(s)) / deepest * h * radius * w;
  }

  /// How far the light spreads outside the edge: little under the arc, more
  /// at its ends, and more and more along the straight part.
  double spread(double s) {
    final a = s.abs();
    final t = math.max(0, radius * (a - _tip));
    return 0.008 + 0.022 * smooth((a - 0.85) / (_tip - 0.85)) + 0.5 * t;
  }

  /// The bright row and the dark row of the edge are a hair apart along
  /// most of the arc, which makes it crisp, then part from about 52
  /// degrees, so that the arc ends soft.
  double hair(double s) =>
      0.003 + 0.4 * (spread(s) - 0.008) * smooth((s.abs() - 0.9) / 0.4);

  // From the top of the picture down to the middle of the gap. Each row is
  // a function of the place along the edge, the height of the edge there
  // and the depth from it down to the middle of the gap.
  final rows = <double Function(double s, double y, double d)>[
    (s, y, d) => e.top(s),
    (s, y, d) => y - over(s, 2.6, e.line(0.6)),
    (s, y, d) => y - over(s, 1.95, e.line(0.3)),
    (s, y, d) => y - over(s, 1.52, e.arc(67)),
    (s, y, d) => y - over(s, 1.22, e.arc(66)),
    (s, y, d) => y - over(s, 0.95, e.arc(64)),
    (s, y, d) => y - over(s, 0.3, e.arc(64)),
    (s, y, d) => y,
    (s, y, d) => y + hair(s),
    (s, y, d) => y + _softMin(1.0 * spread(s), 0.2 * d),
    (s, y, d) => y + _softMin(2.5 * spread(s), 0.4 * d),
    (s, y, d) => y + _softMin(5.0 * spread(s), 0.62 * d),
    (s, y, d) => y + d - _softMin(0.012 + 0.08 * d, 0.2 * d),
    (s, y, d) => bottom,
  ];

  return surface(
    cols: cols.length,
    rows: rows.length,
    // Straight blends between rows: smoothed ones would stop the light in a
    // flat terrace at every row.
    smoothColors: false,
    us: [for (final s in cols) (s / e.end + 1) / 2],
    at: (k, u) {
      final s = (u * 2 - 1) * e.end;
      final p = e.at(s);
      final y = rows[k](s, p.dy, bottom - p.dy) * _aspect;
      return Offset(p.dx, below ? 1 - y : y);
    },
    color: (k, c, u) {
      final l = _levels[k][(c - right.length + 1).abs()];
      // The lower bowl is a little dimmer, but not in the gap, where the
      // two meet.
      return _shade(below ? l - 0.13 * math.max(0, l - 30) : l);
    },
  );
}

/// Brightness of each row at each column of the right half. Rows that have
/// come down onto the edge take the edge's brightness.
const _levels = <List<double>>[
  [34.0, 35, 38, 42, 45, 46, 47, 50, 52, 52, 52],
  [134.0, 130, 116, 106, 99, 94, 91, 72, 54, 50, 52],
  [182.0, 178, 164, 150, 140, 132, 126, 98, 54, 50, 52],
  [214.0, 214, 214, 214, 218, 206, 190, 92, 54, 50, 52],
  [214.0, 214, 214, 214, 218, 206, 190, 92, 54, 50, 52],
  [188.0, 188, 194, 200, 214, 206, 190, 92, 54, 50, 52],
  [132.0, 136, 160, 180, 210, 206, 190, 92, 54, 50, 52],
  [116.0, 120, 140, 166, 218, 206, 190, 92, 54, 50, 52],
  [30.0, 34, 56, 88, 114, 118, 134, 86, 54, 48, 48],
  [22.0, 25, 44, 74, 70, 70, 86, 76, 54, 48, 48],
  [14.0, 15, 27, 42, 30, 26, 30, 48, 47, 44, 44],
  [9.0, 9, 14, 21, 13, 13, 14, 22, 28, 30, 30],
  [8.0, 8, 8, 8, 8, 8, 8, 10, 11, 12, 12],
  [8.0, 8, 8, 8, 8, 8, 8, 10, 11, 12, 12],
];

final GalleryEntry twinBowlEntry = stillLayers(
  'Hourglass',
  'Two bowls of light, the lower one mirrored and a little dimmer.',
  aspect: _aspect,
  (k) => [
    _bowl(k[0], k[1]),
    _bowl(k[0], k[1], below: true),
  ],
  knobs: const [
    Knob('Gap', 0.037, min: 0.015, max: 0.08),
    Knob('Size', 0.24, min: 0.2, max: 0.26),
  ],
);
