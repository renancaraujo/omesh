import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

const double _aspect = 9 / 16;

const _bg = C(0xff0b0709);

// One per stripe, outer to inner: red, amber, green, cyan.
const _body = [C(0xffff2a16), C(0xffffb814), C(0xff1fe38a), C(0xff7ff0e2)];
// The same hues deep but still saturated, for the dim far end.
const _deep = [C(0xff7c0805), C(0xff933f00), C(0xff006e40), C(0xff006a74)];
// The hairline along each stripe's outer edge, where the light catches it.
const _shine = [C(0xffffe0d6), C(0xfffffbec), C(0xffeefff7), C(0xfff8ffff)];

final GalleryEntry retroBendEntry = still(
  'Offramp',
  'Four stripes offset from one curve, so their edges stay parallel through '
      'the turn. The light gathers where they bend and catches each outer '
      'edge as a hairline.',
  aspect: _aspect,
  (k) {
    final straight = math.atan(1.85);
    // How far the stripes turn; even at most they still lean as they leave
    // the bottom of the picture.
    final turn = 0.2 + k[0] * 0.26;
    const start = Offset(0.46, 0.78);
    double heading(double arc) => straight + turn * smooth(arc);
    Offset dir(double a) => Offset(math.cos(a), math.sin(a));

    // The center line, in picture widths: straight, then a turn one picture
    // width long whose curvature rises and falls smoothly, then straight
    // again. The turn is integrated with Simpson's rule.
    Offset along(double arc) {
      if (arc <= 0) return start + dir(straight) * arc;
      const n = 24;
      final step = math.min(arc, 1) / n;
      var sum = Offset.zero;
      for (var i = 0; i <= n; i++) {
        final weight = i == 0 || i == n ? 1 : (i.isOdd ? 4 : 2);
        sum += dir(heading(i * step)) * weight.toDouble();
      }
      return start +
          sum * (step / 3) +
          dir(straight + turn) * math.max(0, arc - 1);
    }

    final w = 0.035 + k[2] * 0.04;
    final gap = 0.006 + w * 0.32;
    final half = (4 * w + 3 * gap) / 2;
    const eps = 0.003;
    const hair = 0.0032;

    // Deep up the straight part, full where the stripes bend.
    double lit(double arc) =>
        smooth((arc + 1.1) / 1.45) - 0.45 * smooth((arc - 0.6) / 0.65);
    // The highlight along the bend; Sheen sets how far it spreads.
    final spread = 0.08 + k[1] * 0.34;
    double sheen(double arc) => bell(arc - 0.42, spread);
    double glow(double arc) => bell(arc - 0.6, 0.42);

    // Each row: an offset across the stripes and a color along them.
    final offsets = <double>[];
    final colors = <Color Function(double arc)>[];
    void row(double d, Color Function(double arc) color) {
      offsets.add(d);
      colors.add(color);
    }

    row(-1.4, (_) => _bg);
    row(-half - 0.1, (_) => _bg);
    for (var i = 0; i < 4; i++) {
      final o = -half + i * (w + gap);
      Color body(double arc) => ramp([_deep[i], _body[i]], lit(arc));
      row(
        o - eps,
        (arc) => i == 0 ? mix(_bg, const C(0xff3c0a07), sheen(arc)) : _bg,
      );
      row(o, (arc) => mix(body(arc), _shine[i], sheen(arc)));
      row(o + hair, (arc) => mix(body(arc), _shine[i], sheen(arc)));
      row(o + 2 * hair, (arc) => mix(body(arc), _shine[i], 0.3 * sheen(arc)));
      row(o + 0.2 * w, body);
      row(o + w - eps, (arc) => mix(body(arc), _deep[i], 0.2));
      row(
        o + w,
        (arc) => i == 3 ? mix(_bg, const C(0xff2f62ff), lit(arc)) : _bg,
      );
    }
    row(half + 0.02, (arc) => mix(_bg, const C(0xff1f27a0), glow(arc)));
    row(half + 0.09, (arc) => mix(_bg, const C(0xff141660), glow(arc)));
    row(half + 0.24, (arc) => mix(_bg, const C(0xff0d0b30), glow(arc)));
    row(half + 0.45, (_) => _bg);

    // Where the columns sit along the stripes: close where the light
    // changes, closest through the turn.
    const columnsAt = [
      -1.35,
      -0.85,
      -0.6,
      -0.38,
      -0.18,
      0.12,
      0.22,
      0.3,
      0.37,
      0.44,
      0.51,
      0.58,
      0.66,
      0.76,
      0.88,
      1.02,
      1.55,
    ];
    final first = columnsAt.first;
    final last = columnsAt.last;

    return surface(
      cols: columnsAt.length,
      rows: offsets.length,
      us: [for (final v in columnsAt) (v - first) / (last - first)],
      bg: _bg,
      smoothColors: false,
      at: (r, u) {
        final arc = lerpD(first, last, u);
        final a = heading(arc);
        final p = along(arc) + Offset(-math.sin(a), math.cos(a)) * offsets[r];
        return Offset(p.dx, p.dy * _aspect);
      },
      color: (r, _, u) => colors[r](lerpD(first, last, u)),
    );
  },
  knobs: const [Knob('Bend', 0.5), Knob('Sheen', 0.4), Knob('Width', 0.55)],
);
