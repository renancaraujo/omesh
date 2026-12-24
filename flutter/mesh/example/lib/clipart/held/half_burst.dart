import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;

// Physical units: x is scaled so that one unit is as long across as down.
Offset _out(Offset p) => Offset(p.dx / _aspect, p.dy);

/// The burst, in physical units: at mid-height, just left of the centre.
const _burst = Offset(0.47 * _aspect, 0.5);

/// How far along a ray most of its bend happens.
const _settle = 0.1;

/// Where a ray is after [d], in physical units. It leaves the burst at
/// angle [a] (0 is straight left; a quarter turn either way runs along the
/// front) and turns towards straight left by the fraction [bend], most of
/// it within [_settle] of the burst, so the outer rays bow away from the
/// front and the front itself bulges to the right.
Offset _ray(double a, double d, double bend) {
  // The mean of 1 - e^(-x / _settle) over 0..d.
  final m = d <= 0 ? 0.0 : 1 - _settle / d * (1 - math.exp(-d / _settle));
  final b = a * (1 - bend * m);
  return _burst + Offset(-math.cos(b), -math.sin(b)) * d;
}

/// The angle a column leaves the burst at, for its place [u] across the
/// fan: a half turn in all, a little denser near straight left.
double _angle(double u) {
  final s = 2 * u - 1;
  return math.pi / 2 * (0.9 * s + 0.1 * s * s * s);
}

/// How far each row of the fan is from the burst.
const _reach = [0.0, 0.2, 0.75];

/// How many columns the fan has.
const _count = 137;

/// What a column of the fan is: a dip between streaks, the crest of a
/// hairline, or the crest of a soft, wide band.
enum _Kind { dip, line, band }

/// One column of the fan: where it sits across the fan, and what it is.
typedef _Col = (double u, _Kind kind);

/// Streaks are mostly hairlines, a crest with a dip close on either side;
/// now and then two hairlines share a dip, or a streak is a soft band.
final List<_Col> _columns = () {
  const dip = _Kind.dip;
  const line = _Kind.line;
  // Each step: the gap before a column, and what that column is.
  final steps = <(double, _Kind)>[];
  for (var j = 0; steps.length < _count - 1; j++) {
    final gap = 0.4 + 1.2 * hash(8, j);
    final e = 0.14 + 0.16 * hash(6, j);
    final kind = hash(4, j);
    if (kind < 0.5) {
      steps.addAll([(gap, dip), (e, line), (e, dip)]);
    } else if (kind < 0.76) {
      steps.addAll([(gap, dip), (e, line), (e, dip), (e, line), (e, dip)]);
    } else {
      final w = 0.6 + 0.8 * hash(9, j);
      steps.addAll([(gap, dip), (w, _Kind.band), (w, dip)]);
    }
  }
  // The fan runs right up to the front: no wide gaps by its two edges.
  final kept = [
    for (var i = 0; i < _count - 1; i++)
      (
        i < 3 || i > _count - 6 ? math.min(steps[i].$1, 0.25) : steps[i].$1,
        steps[i].$2,
      ),
  ];
  final total = kept.fold<double>(0, (a, s) => a + s.$1);
  final cols = <_Col>[(0, dip)];
  var u = 0.0;
  for (var i = 0; i < kept.length; i++) {
    u += kept[i].$1 / total;
    final last = i == kept.length - 1;
    cols.add((last ? 1.0 : u, last ? dip : kept[i].$2));
  }
  return cols;
}();

// Streak colours: near straight left, then halfway out and along the
// front, for the upper and the lower half. Every palette has five colours,
// and a streak keeps the same place in each.
const List<Color> _inner = [
  white,
  C(0xffff8ad8),
  C(0xff6ae0ff),
  C(0xffff50c0),
  C(0xffa0c0ff),
];
const _upperMid = [
  C(0xffff4ab8),
  C(0xffe04ad8),
  C(0xffb08aff),
  C(0xff4a7aff),
  C(0xff8a5aff),
];
const _upperOut = [
  C(0xff3a6aff),
  C(0xff4a9aff),
  C(0xff7a5aff),
  C(0xff2a5aff),
  C(0xff9a8aff),
];
const _lowerMid = [
  C(0xff6ad4ff),
  C(0xffb8a8ff),
  C(0xffff5ac8),
  C(0xff4aa0ff),
  C(0xffc0d8ff),
];
const _lowerOut = [
  C(0xff3a8cff),
  C(0xff5ab8ff),
  C(0xffa090ff),
  C(0xff2a6aff),
  C(0xff8ab0ff),
];

// Soft bands are strongly coloured, but never white.
const _bands = [
  C(0xffff5ac8),
  C(0xff5ad8ff),
  C(0xffb48aff),
  C(0xff4a7aff),
  C(0xffff8ae0),
];

/// The colour of column [col] of the fan at row [row], before streaks too
/// thin to draw are blended away.
Color _paint(int row, int col) {
  final (u, kind) = _columns[col];
  final a = _angle(u);
  final off = a.abs();
  final d = _reach[row];
  final far = d / _reach.last;

  // How bright the fan is at this angle: brightest just below straight
  // left, lifted again in the lower half and along the front, dim towards
  // the top.
  final env = 0.2 +
      0.8 * bell(a + 0.12, 0.4) +
      0.45 * bell(a + 0.8, 0.45) +
      (a < 0 ? 0.45 : 0.25) * smooth((off - 1.1) / 0.3);
  // The light between streaks: soft lanes of uneven brightness and tint,
  // and a thin lit rim right at the front, so the fan ends on a bright
  // edge.
  final lane =
      0.35 + 0.65 * math.max(noise(a * 11 + 3, 31), smooth((off - 1.5) / 0.05));
  var lit = ramp(
    const [
      C(0xff03021a),
      C(0xff0e0e64),
      C(0xff2430d0),
      C(0xff6470f4),
      C(0xffb8a8f8),
      C(0xffe0d8ff),
    ],
    env * lane * (1 - 0.65 * far),
  );
  final tint = loop(
    const [C(0xffff6ad8), C(0xff5adcff), C(0xffa890ff), C(0xff4a7cff)],
    noise(a * 6 + 5, 41) * 2,
  );
  lit = mix(lit, tint, 0.7 * math.min(1, env * env));
  // A violet cast in the upper fan.
  lit = mix(lit, const C(0xff4a22c0), 0.45 * bell(a - 0.7, 0.25));

  final pick = (hash(11, col) * _inner.length).floor();
  // Streaks narrow to nothing at the burst, so they fade out towards it
  // instead of breaking up into dashes.
  final shown = smooth(d / 0.1);
  if (kind == _Kind.line) {
    final up = a > 0;
    final hue = mix(
      ramp(
        [
          _inner[pick],
          (up ? _upperMid : _lowerMid)[pick],
          (up ? _upperOut : _lowerOut)[pick],
        ],
        off / 1.2,
      ),
      const C(0xff3a5aff),
      far * 0.25,
    );
    // Some streaks hold their brightness to the edge, some die out early.
    final hold = hash(13, col);
    final strength = (0.6 + 0.4 * math.pow(hash(17, col), 0.6)) *
        (1 - far * (0.8 - 0.6 * hold));
    lit = mix(lit, hue, strength * shown);
  } else if (kind == _Kind.band) {
    // No soft bands by the front, where one cut in half by the edge would
    // read as a flat strip.
    final strength = (0.5 + 0.35 * hash(17, col)) *
        (1 - 0.5 * far) *
        (1 - smooth((off - 1.3) / 0.15));
    lit = mix(lit, _bands[pick], strength * shown);
  }
  // Overexposed near the burst: white near straight left, pink and less of
  // it towards the front.
  final hot = math.exp(-d / 0.05) * (1 - 0.35 * smooth(off / 1.4));
  final glare = mix(white, const C(0xffff6ad0), smooth(off / 1.0));
  return mix(lit, glare, hot);
}

/// The picture height, in pixels, that the streak blending is tuned for:
/// about the height of the whole picture behind a gallery tile.
const _tunedHeight = 680;

/// The colour of every vertex of the fan, row by row. Streaks narrower than
/// about a pixel at [_tunedHeight] are blended into their neighbours, so a
/// streak too thin to draw fades out instead of breaking up into dashes.
final List<List<Color>> _fan = () {
  const n = _count;
  final angles = [for (final c in _columns) _angle(c.$1)];
  final gap = [
    for (var c = 0; c < n; c++)
      math.min(
        c > 0 ? angles[c] - angles[c - 1] : 1.0,
        c < n - 1 ? angles[c + 1] - angles[c] : 1.0,
      ),
  ];
  Color mean(Color a, Color b, Color c) => Color.from(
        alpha: 1,
        red: (a.r + b.r + c.r) / 3,
        green: (a.g + b.g + c.g) / 3,
        blue: (a.b + b.b + c.b) / 3,
      );

  List<Color> row(int row) {
    var colors = [for (var c = 0; c < n; c++) _paint(row, c)];
    for (var pass = 0; pass < 2; pass++) {
      final was = colors;
      colors = [
        for (var c = 0; c < n; c++)
          mix(
            was[c],
            mean(was[math.max(c - 1, 0)], was[c], was[math.min(c + 1, n - 1)]),
            1 - smooth((gap[c] * _reach[row] * _tunedHeight - 0.6) / 1.2),
          ),
      ];
    }
    // The two outermost columns run along the front and are transparent,
    // so the fan's edge is soft for the last hair before them.
    return [
      for (var c = 0; c < n; c++)
        fade(colors[c], smooth((math.pi / 2 - angles[c].abs()) / 0.006)),
    ];
  }

  return [for (var r = 0; r < _reach.length; r++) row(r)];
}();

final GalleryEntry halfBurstEntry = stillLayers(
  'Bow Shock',
  'Columns fan out to the left from one point across a half turn, bright '
      'and dark by turns, each bowing away from the front that the two '
      'outermost make. A thin arc with a pink spill traces the front, a small '
      'halo sits on the point, and past it lies one soft oval of rings.',
  aspect: _aspect,
  tessellation: 6,
  (k) {
    final bend = k[0];

    OMeshRect part(int from, int to) => surface(
          cols: to - from,
          rows: _reach.length,
          us: [for (var c = from; c < to; c++) _columns[c].$1],
          at: (row, u) => _out(_ray(_angle(u), _reach[row], bend)),
          color: (row, col, _) => _fan[row][col + from],
          flow: true,
          // Linear blending gives each crest a peaked, line-like profile
          // between its dips instead of a flat plateau at the vertex.
          smoothColors: false,
        );

    // The front: the two outermost rays, joined at the burst, for t from -1
    // (the bottom end) to 1 (the top end), each traced for 0.46 of their
    // length, close to the top and bottom of the picture.
    Offset front(double t) =>
        _ray(t < 0 ? -math.pi / 2 : math.pi / 2, t.abs() * 0.46, bend);
    // The direction away from the fan, square to the front.
    Offset side(double t) {
      final tan = front(t + 0.0001) - front(t - 0.0001);
      return Offset(-tan.dy, tan.dx) / tan.distance;
    }

    // The shock: rows that follow the front, a thin bright one with a short
    // fade inside and a long pink spill outside.
    const spill = [-0.006, -0.0015, 0.0, 0.004, 0.016, 0.045, 0.1, 0.18];
    const spillAlpha = [0.0, 0.5, 1.0, 0.8, 0.45, 0.2, 0.06, 0.0];
    final shock = surface(
      cols: 9,
      rows: spill.length,
      us: const [0, 0.1, 0.22, 0.36, 0.5, 0.64, 0.78, 0.9, 1],
      at: (row, u) {
        final t = 2 * u - 1;
        // The spill is widest beside the burst.
        final wide = spill[row] > 0.005 ? 0.7 + 0.6 * bell(t, 0.3) : 1.0;
        return _out(front(t) + side(t) * spill[row] * wide);
      },
      color: (row, col, u) {
        final t = (2 * u - 1).abs();
        // The line runs most of the front; the spill gathers by the burst.
        final along = row < 4
            ? bell(t, 0.5) * smooth((1 - t) / 0.25)
            : 1.3 * bell(t, 0.32);
        final rim = ramp(
          const [C(0xffffe0f6), C(0xffff5ad6), C(0xffc040ff), C(0xff5a5cff)],
          t,
        );
        final pink = row == 2
            ? rim
            : row < 2
                ? const C(0xffff4ad0)
                : mix(
                    const C(0xffff4ad0),
                    const C(0xffa04aff),
                    (row - 2) / (spill.length - 3),
                  );
        return fade(pink, spillAlpha[row] * along);
      },
      smoothColors: false,
    );

    // A hot white core with a pink halo, round in physical units.
    const halo = [0.0, 0.003, 0.011, 0.03, 0.065, 0.12];
    const haloColor = [
      white,
      C(0xfffff0fa),
      C(0xffff8ade),
      C(0xffff4ac8),
      C(0xffe03ad0),
      C(0xffe03ad0),
    ];
    const haloAlpha = [1.0, 0.9, 0.6, 0.3, 0.1, 0.0];
    final core = polar(
      segments: 6,
      rings: halo.length,
      squash: _aspect,
      center: (_) => _out(_burst),
      radius: (ring, _) => halo[ring] / _aspect,
      color: (ring, _, __) => fade(haloColor[ring], haloAlpha[ring]),
      smoothColors: false,
    );

    // The calm half: an oval, a little wider than high, pale at
    // the middle and falling off slowly to black.
    const radii = [0.0, 0.05, 0.11, 0.18, 0.26, 0.35, 0.46, 0.6];
    const mist = [
      C(0xffc8c0ff),
      C(0xff94a2ff),
      C(0xff6a6af8),
      C(0xff4a3af0),
      C(0xff3012b8),
      C(0xff180a6a),
      C(0xff08052a),
      black,
    ];
    final glow = polar(
      segments: 6,
      rings: radii.length,
      squash: 0.85 * _aspect,
      bg: black,
      center: (_) => const Offset(0.63, 0.5),
      radius: (ring, _) => radii[ring] * k[1] / _aspect,
      color: (ring, _, a) {
        // The side that faces the burst is a little pinker: none of it at
        // the very middle, where every direction meets, and none in the
        // outer rings, so the glow still fades to plain black.
        final r = radii[ring];
        final toFront =
            smooth(-math.cos(a)) * smooth(r / 0.15) * (1 - smooth(r / 0.4));
        return mix(mist[ring], const C(0xffb05aff), toFront * 0.35);
      },
      smoothColors: false,
    );

    // A mesh is at most 40 columns wide, so the fan is cut into meshes that
    // share one patch each.
    return [
      glow,
      for (var from = 0; from < _count - 2; from += 38)
        part(from, math.min(from + 40, _count)),
      shock,
      core,
    ];
  },
  knobs: const [
    Knob('Bend', 0.13, min: 0.04, max: 0.22),
    Knob('Mist', 1, min: 0.85, max: 1.15),
  ],
);
