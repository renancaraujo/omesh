import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;
const double _deg = math.pi / 180;

// Picture space: x across, y down, both in widths, so angles are true. The
// slit frame: `a` runs down the slit from where it starts, `b` across it,
// positive below.
const _start = Offset(0.34, 0.70);
const double _theta = 40 * _deg;
final _d = Offset(math.cos(_theta), math.sin(_theta));
final _n = Offset(-math.sin(_theta), math.cos(_theta));

/// A point of the slit frame, in the 0..1 coordinates of the mesh.
Offset _at(double a, double b) {
  final q = _start + _d * a + _n * b;
  return Offset(q.dx, q.dy * _aspect);
}

final GalleryEntry pinstripeEntry = stillLayers(
  'Raking Light',
  'About a hundred and twenty hairlines over lit blue, each a clear row '
      'then a dark one. Near the start of the slit they curve in and end '
      'there; in front, a white streak cools along the slit above a thin '
      'black crease.',
  (k) => [_field(k), ..._lines(k)],
  knobs: const [Knob('Pull', 0.6), Knob('Reach', 0.5)],
  tessellation: 16,
  aspect: _aspect,
);

const _cyan = C(0xff66ccff);
const _blue = C(0xff4a7cff);

Color _shade(double v) => ramp(
      const [
        black,
        C(0xff060a30),
        C(0xff1c2490),
        C(0xff3a4ae6),
        _blue,
        _cyan,
        C(0xffeafbff),
      ],
      v,
    );

/// The lit surface under the lines: black behind the start of the slit, a
/// broad glow along it, darker toward the lower right.
OMeshRect _field(List<double> k) {
  const phis = [-180.0, -125, -80, -45, -22, -9, 0, 9, 22, 45, 80, 125, 180];
  const radii = [0.0, 0.05, 0.14, 0.3, 0.55, 0.9, 1.4, 2.2];
  final length = 0.3 + 0.35 * k[1];
  return polar(
    segments: phis.length - 1,
    rings: radii.length,
    us: [for (final phi in phis) (phi + 180) / 360],
    start: _theta - math.pi,
    squash: _aspect,
    bg: black,
    center: (_) => _at(0, 0),
    radius: (ring, _) => radii[ring],
    color: (ring, seg, _) {
      final r = radii[ring];
      final a = r * math.cos(phis[seg] * _deg);
      final b = r * math.sin(phis[seg] * _deg);
      final q = _start + _d * a + _n * b;
      final x = q.dx;
      final y = q.dy * _aspect;

      final front = smooth((a + 0.1 + 0.6 * math.max(0, b.abs() - 0.12)) / 0.5);
      final corner = smooth((x - 0.45) / 0.55) * smooth((y - 0.6) / 0.4);
      final ambient = 0.47 * front * (1 - 0.45 * corner);

      final along =
          math.exp(-math.max(a, 0) / length) * smooth((a + 0.1) / 0.14);
      final across = 0.45 * math.exp(-b.abs() / 0.06) + 0.55 * bell(b, 0.15);
      final glow = 0.42 * along * across;

      final core = 0.3 * math.exp(-r / 0.06) * smooth((a + 0.05) / 0.08);
      return _shade(ambient + glow + core);
    },
  );
}

/// The lines, as cubics in the slit frame: far end, two handles, near end.
///
/// Lines within [cap] of the slit end at its start, arriving from every
/// side; the rest pass by and come out shifted toward the slit, which is
/// how a sink bends a stream.
List<Offset> _curve(
  double c,
  double cap,
  double hi,
  double Function(double) lo,
) {
  final m = c.abs();
  final side = c < 0 ? -1.0 : 1.0;
  const q1 = 0.42;
  final q2 = 0.02 + 0.6 * cap;
  if (m < cap) {
    final f = m / cap;
    final phi = side * f * math.pi;
    final reach = lerpD(0.025, q2, f * f);
    return [
      Offset(hi, c),
      Offset(q1, c),
      Offset(reach * math.cos(phi), reach * math.sin(phi)),
      Offset.zero,
    ];
  }
  final shift = side * cap * math.exp(-(m - cap) / 0.8);
  final end = lo(c - shift);
  final w = smooth((m - cap) / 0.3);
  return [
    Offset(hi, c),
    Offset(lerpD(q1, (2 * hi + end) / 3, w), c),
    Offset(lerpD(-q2, (hi + 2 * end) / 3, w), c - shift),
    Offset(end, c - shift),
  ];
}

Offset _bezier(List<Offset> p, double t) {
  final s = 1 - t;
  return p[0] * (s * s * s) +
      p[1] * (3 * s * s * t) +
      p[2] * (3 * s * t * t) +
      p[3] * (t * t * t);
}

const double _height = 1 / _aspect;

/// Where the line `b` leaves the picture, going down the slit.
double _exit(double b) =>
    math.min(
      (1 - _start.dx - b * _n.dx) / _d.dx,
      (_height - _start.dy - b * _n.dy) / _d.dy,
    ) +
    0.05;

/// Where the line `b` enters the picture, coming from behind the slit.
double _entry(double b) =>
    math.max(
      (0 - _start.dx - b * _n.dx) / _d.dx,
      (0 - _start.dy - b * _n.dy) / _d.dy,
    ) -
    0.05;

List<OMeshRect> _lines(List<double> k) {
  final cap = lerpD(0.03, 0.12, k[0]);

  double period(double c) =>
      lerpD(0.0105, 0.021, smooth((c.abs() - 0.15) / 0.8));
  final lines = <double>[
    for (var c = -period(0) / 2; c > -1.05; c -= period(c)) c,
  ].reversed.toList();
  for (var c = period(0) / 2; c < 1.1; c += period(c)) {
    lines.add(c);
  }

  // A clear row on every line and a dark row halfway to the next.
  final rows = <double>[];
  for (var i = 0; i < lines.length; i++) {
    rows.add(lines[i]);
    if (i < lines.length - 1) rows.add((lines[i] + lines[i + 1]) / 2);
  }

  OMeshRect bundle(int from, int to) {
    final curves = [
      for (var i = from; i < to; i++)
        _curve(rows[i], cap, _exit(rows[i]), (b) {
          final e = _entry(b);
          return math.min(e, _exit(rows[i]) - 0.2);
        }),
    ];
    final mesh = surface(
      cols: 2,
      rows: to - from,
      at: (row, u) {
        final p = _bezier(curves[row], u);
        return _at(p.dx, p.dy);
      },
      color: (row, col, _) {
        final i = from + row;
        if (i.isEven) return fade(black, 0);
        final m = rows[i].abs();
        final front = 0.8 - 0.08 * bell(m, 0.15);
        final back = m < cap ? 0.2 : lerpD(0.3, 0.8, smooth((m - cap) / 0.5));
        return fade(black, col == 0 ? front : back);
      },
    );
    return _hairline(mesh, from);
  }

  // A mesh may be 40 rows at most, so the lines come in bundles that share
  // a clear row with the next.
  return [
    for (var i = 0; i < rows.length - 1; i += 38)
      bundle(i, math.min(i + 39, rows.length)),
  ];
}

/// Shortens the handles across the clear rows and lengthens them across the
/// dark ones, so each patch spends most of its blend near the clear row: the
/// light shows as a hairline instead of half of every stripe.
OMeshRect _hairline(OMeshRect mesh, int first) {
  OVertex? scale(OVertex p, OVertex? h, double s) =>
      h == null ? null : OVertex(p.x + (h.x - p.x) * s, p.y + (h.y - p.y) * s);
  return mesh.copyWith(
    vertices: [
      for (var i = 0; i < mesh.vertices.length; i++)
        () {
          final v = mesh.vertices[i] as BezierOVertex;
          final s = (first + i ~/ mesh.width).isEven ? 0.15 : 2.1;
          return BezierOVertex(
            v.x,
            v.y,
            north: scale(v, v.north, s),
            east: v.east,
            south: scale(v, v.south, s),
            west: v.west,
          );
        }(),
    ],
  );
}
