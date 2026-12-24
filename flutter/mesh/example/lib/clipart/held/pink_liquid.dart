import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

/// The height of the frame, in widths.
const double _tall = 1 / _aspect;

/// How far one side of a round nose has moved sideways, [u] widths along
/// from the tip: a circle of radius [r] at the tip, straightening towards
/// [slope] widths across per width along.
double _arm(double u, double r, double slope) {
  final b = r * slope;
  return r * slope * slope * (math.sqrt(1 + (u / b) * (u / b)) - 1);
}

double _logCosh(double z) {
  final a = z.abs();
  return a + math.log(1 + math.exp(-2 * a)) - math.ln2;
}

/// Turns the slope of a curve by [m] around [u0], over a length [w]; a
/// negative [w] turns the part before [u0] instead. Zero at the tip.
double _bend(double u, double u0, double w, double m) {
  double f(double z) => (z + _logCosh(z)) / 2;
  return m * w * (f((u - u0) / w) - f(-u0 / w));
}

/// A smooth max that keeps the far edge of a sheet free of corners.
double _softMax(double a, double b) {
  const k = 0.05;
  final d = (a - b) / k;
  return b +
      k * (d > 0 ? d + math.log(1 + math.exp(-d)) : math.log(1 + math.exp(d)));
}

/// A sheet of liquid on one side of [edge], a curve x(y). [rows] are the
/// offsets across the edge (negative is outside, positive is into the body)
/// and the color at each; [width] scales them along y. [fill] colors the
/// body out to the frame.
OMeshRect _sheet(
  double Function(double y) edge, {
  required bool right,
  required double Function(double y) width,
  required List<(double, Color Function(double y))> rows,
  required Color Function(double y) fill,
  required List<double> ys,
}) {
  // Measured over a wide step, so it changes gently around a nose.
  double slant(double y) {
    const d = 0.015;
    final slope = (edge(y + d) - edge(y - d)) / (2 * d) * _aspect;
    return math.sqrt(1 + slope * slope).clamp(1.0, 2.6);
  }

  final side = right ? 1.0 : -1.0;
  double at(double o, double y) {
    final a = o.abs();
    // Near the edge, an offset keeps its width across slanted stretches;
    // past 0.06 it is horizontal.
    final d = math.min(a, 0.06) * slant(y) + math.max(a - 0.06, 0);
    return edge(y) + side * o.sign * d * width(y);
  }

  final last = rows.last.$1;
  final edges = [
    for (final r in rows) Edge((y) => at(r.$1, y), r.$2),
    Edge(
      (y) => side * _softMax(right ? 1.06 : 0.06, side * at(last, y) + 0.15),
      fill,
    ),
  ];
  return vbands(
    right ? edges : edges.reversed.toList(),
    ys: ys,
    // Premultiplied colors fade to transparent cleanly only in linear RGB.
    space: OMeshColorSpace.linear,
  );
}

final GalleryEntry pinkLiquidEntry = animatedLayers(
  'Rosewater',
  'Two sheets of pink over a pale blend, each bounded by a long S-shaped '
      'curve with rows of shading across it: pale outside, deep inside.',
  (t, k) {
    final soft = k[1];
    final tipX = 0.3 - 0.2 * k[0] + 0.025 * math.sin(t * 0.31 + 2);
    final tipY = 0.6 + 0.025 * math.sin(t * 0.23);

    final back = bands(
      [
        Edge(
          (_) => -0.05,
          (x) => ramp(
            const [
              C(0xfffc7cc4),
              C(0xfffe9cc9),
              C(0xffffc4b4),
              C(0xfffeb6d6),
            ],
            x,
          ),
        ),
        Edge(
          (_) => 0.16,
          (x) => ramp(
            const [
              C(0xfffeb4d2),
              C(0xffffd4dc),
              C(0xffffe2e6),
              C(0xfffed8ea),
            ],
            x,
          ),
        ),
        Edge(
          (_) => 0.42,
          (x) => mix(const C(0xffffd2da), const C(0xffffe6f0), smooth(x / 0.7)),
        ),
        Edge(
          (_) => 0.62,
          (x) => mix(const C(0xfff6d6f2), const C(0xfff6e2f8), smooth(x / 0.6)),
        ),
        Edge(
          (_) => 0.82,
          (x) => mix(const C(0xffd4c4fe), const C(0xffeedcfb), smooth(x / 0.6)),
        ),
        Edge.flat(1.05, const C(0xffcbbcfe)),
      ],
      cols: 4,
    );

    // The front sheet: one long S, from the foot of the frame, round a
    // nose at the left, up into a bay at the right and back left at the top.
    double front(double y) {
      final u = (y - tipY) * _tall;
      final x = u < 0
          ? _arm(u, 0.24, 2.4) + _bend(u, -0.5, -0.13, 2.9)
          : _arm(u, 0.24, 1.3) + _bend(u, 0.45, 0.14, -1.7);
      return tipX + x;
    }

    final upTipY = 0.3 + 0.02 * math.sin(t * 0.19 + 1);
    final upTipX = 0.6 + 0.03 * math.sin(t * 0.27 + 4);
    // The upper sheet comes in from the left, its nose tucked into the
    // bay of the front one.
    double upper(double y) {
      final u = (y - upTipY) * _tall;
      final x = u < 0 ? _arm(u, 0.2, 0.7) : _arm(u, 0.2, 2.4);
      return upTipX - x;
    }

    const glow = C(0xfff4ecff);
    Color rim(double y) => mix(
          const C(0xffec5fdc),
          const C(0xfffb8fe4),
          smooth((tipY - y) / 0.3),
        );

    return [
      back,
      _sheet(
        upper,
        right: false,
        width: (_) => 0.7 + soft,
        ys: const [-0.05, 0.08, 0.17, 0.24, 0.3, 0.36, 0.43, 0.52, 0.65, 1.05],
        rows: [
          (-0.16, (_) => fade(glow, 0)),
          (-0.04, (_) => fade(glow, 0.5)),
          (0, (_) => const C(0xffff8fb8)),
          (0.06, (_) => const C(0xffffa8bc)),
          (0.18, (_) => const C(0xffffbfb8)),
        ],
        fill: (y) => mix(const C(0xffffc6b0), const C(0xfffd8cc4), y / 0.4),
      ),
      _sheet(
        front,
        right: true,
        width: (y) => (0.7 + soft) * (0.8 + 0.5 * bell(y - tipY, 0.12)),
        ys: const [
          -0.05,
          0.1,
          0.22,
          0.32,
          0.4,
          0.46,
          0.51,
          0.555,
          0.6,
          0.645,
          0.69,
          0.74,
          0.8,
          0.88,
          0.96,
          1.05,
        ],
        rows: [
          (-0.22, (_) => fade(glow, 0)),
          (-0.05, (_) => fade(glow, 0.55)),
          (
            -0.004,
            (y) => Color.lerp(
                  fade(glow, 0.55),
                  fade(white, 0.95),
                  bell(y - tipY + 0.06, 0.12),
                )!,
          ),
          (0, rim),
          (0.04, (_) => const C(0xfff47ee4)),
          (0.12, (_) => const C(0xfffb9ae6)),
          (0.3, (y) => mix(const C(0xfffbb0e6), const C(0xfff6a4ec), y)),
        ],
        fill: (y) => ramp(
          const [
            C(0xffffc4e0),
            C(0xfffda0e0),
            C(0xfff893ea),
            C(0xffd9a2fc),
          ],
          y,
        ),
      ),
    ];
  },
  aspect: _aspect,
  knobs: const [Knob('Reach', 0.9), Knob('Softness', 0.5)],
);
