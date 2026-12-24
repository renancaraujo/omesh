import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const jetstreamGrain = OMeshGrain(
  amount: 0.02,
  scatter: 0.5,
  shadows: 0.5,
);

final GalleryEntry jetstreamEntry = stillLayers(
  'Jetstream',
  'A dark sky with a pale cloud over a dark ground, and along their seam a '
      'band of light that narrows to a line, with fine threads in it.',
  (k) => [
    _sky(k),
    _ground(k),
    _spur(k),
    _jet(k),
    for (final thread in _threads) _thread(thread, k),
  ],
  knobs: const [
    Knob('Cloud', 0.5),
    Knob('Bend', 0.5),
  ],
  aspect: 1232 / 928,
);

/// One place down a column of a sheet: its height and its color.
typedef _Stop = (double y, Color color);

/// A sheet of columns, each a height-ordered list of stops. The first stops
/// of all columns make the first row, and so on; rows curve smoothly from
/// column to column. [place] moves the finished points.
OMeshRect _sheet(
  Map<double, List<_Stop>> columns, {
  required Offset Function(int row, double x, double y) place,
}) {
  final xs = columns.keys.toList();
  final stops = columns.values.toList();
  final from = xs.first;
  final to = xs.last;
  final rows = [
    for (var r = 0; r < stops.first.length; r++)
      _through(xs, [for (final column in stops) column[r].$1]),
  ];
  return surface(
    cols: xs.length,
    rows: rows.length,
    us: [for (final x in xs) (x - from) / (to - from)],
    at: (row, u) {
      final x = lerpD(from, to, u);
      return place(row, x, rows[row](x));
    },
    color: (row, col, _) => stops[col][row].$2,
  );
}

/// A smooth curve through the points ([xs], [ys]), straight past both ends.
double Function(double x) _through(List<double> xs, List<double> ys) {
  final n = xs.length;
  double step(int i) => (ys[i + 1] - ys[i]) / (xs[i + 1] - xs[i]);
  final slopes = [
    for (var i = 0; i < n; i++)
      if (i == 0)
        step(0)
      else if (i == n - 1)
        step(n - 2)
      else
        // The nearer neighbor counts for more.
        lerpD(
          step(i - 1),
          step(i),
          (xs[i] - xs[i - 1]) / (xs[i + 1] - xs[i - 1]),
        ),
  ];
  return (x) {
    if (x <= xs.first) return ys.first + (x - xs.first) * slopes.first;
    if (x >= xs.last) return ys.last + (x - xs.last) * slopes.last;
    var i = 0;
    while (x > xs[i + 1]) {
      i++;
    }
    final h = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / h;
    final s = 1 - t;
    return s * s * (1 + 2 * t) * ys[i] +
        t * t * (3 - 2 * t) * ys[i + 1] +
        h * t * s * (s * slopes[i] - t * slopes[i + 1]);
  };
}

/// Where the band closes to a line. Bend turns the picture about it.
const _knot = Offset(0.5, 0.705);

/// The height where the sky meets the ground, under the jet.
final double Function(double x) _seam = _through(
  const [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1],
  const [
    0.47, 0.55, 0.6, 0.635, 0.668, 0.706, 0.736, 0.76, 0.779, 0.791, 0.801, //
  ],
);

/// Lifts or drops both ends of the picture; the knot stays where it is. The
/// left end moves about three times as far as the right.
double _bent(double x, double y, double bend) {
  final d = x - _knot.dx;
  return y - (bend - 0.5) * 0.5 * d * d.abs() * (d < 0 ? -1.6 : 0.5);
}

/// The sky: black at the top, then the pale cloud on the right, with the
/// dark gap between it and the line.
OMeshRect _sky(List<double> k) {
  final swell = math.exp((k[0] - 0.5) * 0.6);
  return _sheet(
    _skyColumns,
    place: (row, x, y) {
      if (row == 0) return Offset(x, -0.01);
      // The cloud swells up from the seam, more to the right and less near
      // the top edge.
      final up = _seam(x) - y;
      final open = (swell - 1) * smooth((x - 0.2) / 0.3) * smooth(y / 0.35);
      // Columns lean to the right around the rounded front of the cloud.
      final lean = 0.45 * bell(x - 0.55, 0.16) * up.clamp(0, 0.3);
      return Offset(x + lean, _bent(x + lean, y - up * open, k[1]));
    },
  );
}

final Map<double, List<_Stop>> _skyColumns = {
  -0.01: const [
    (0, C(0xff030303)), (0.23, C(0xff0b0b0a)), (0.31, C(0xff0f1119)), //
    (0.345, C(0xff161831)), (0.375, C(0xff1a203e)), (0.39, C(0xff1c2149)),
    (0.4, C(0xff1e2555)), (0.41, C(0xff212a66)), (0.42, C(0xff253072)),
    (0.43, C(0xff263274)), (0.44, C(0xff24326f)), (0.455, C(0xff283775)),
    (0.475, C(0xff2f3e82)),
  ],
  0.15: const [
    (0, C(0xff030303)), (0.23, C(0xff0a0b09)), (0.33, C(0xff0e1015)), //
    (0.38, C(0xff141725)), (0.42, C(0xff181d39)), (0.45, C(0xff1d254c)),
    (0.475, C(0xff242c60)), (0.495, C(0xff2c3774)), (0.51, C(0xff323f89)),
    (0.525, C(0xff3c4aa9)), (0.54, C(0xff4658c5)), (0.56, C(0xff5a6fe9)),
    (0.583, C(0xff6075f3)),
  ],
  0.34: const [
    (0, C(0xff030303)), (0.23, C(0xff080a07)), (0.38, C(0xff141822)), //
    (0.435, C(0xff191f37)), (0.48, C(0xff222c57)), (0.52, C(0xff2b3870)),
    (0.55, C(0xff364588)), (0.575, C(0xff4054a4)), (0.598, C(0xff465ab8)),
    (0.615, C(0xff5065d4)), (0.628, C(0xff566bea)), (0.638, C(0xff6076f6)),
    (0.648, C(0xff647af8)),
  ],
  0.43: const [
    (0, C(0xff030303)), (0.236, C(0xff080a07)), (0.374, C(0xff141821)), //
    (0.43, C(0xff1b2343)), (0.479, C(0xff2b387c)), (0.519, C(0xff3e52b2)),
    (0.551, C(0xff566cda)), (0.592, C(0xff7189f4)), (0.621, C(0xff7d93fa)),
    (0.64, C(0xff8a9ffe)), (0.655, C(0xff99aafe)), (0.669, C(0xffa4b2fe)),
    (0.682, C(0xffadb9fe)),
  ],
  0.5: const [
    (0, C(0xff030303)), (0.24, C(0xff080a07)), (0.364, C(0xff141823)), //
    (0.418, C(0xff1e2754)), (0.471, C(0xff33429c)), (0.509, C(0xff5066de)),
    (0.543, C(0xff7b96fe)), (0.602, C(0xffaebffe)), (0.635, C(0xffb5bffd)),
    (0.655, C(0xffb1b8fd)), (0.672, C(0xffb4bafe)), (0.69, C(0xffb9bdff)),
    (0.707, C(0xffbcc2fb)),
  ],
  0.58: const [
    (0, C(0xff030303)), (0.24, C(0xff080a07)), (0.356, C(0xff141724)), //
    (0.4, C(0xff1d2750)), (0.452, C(0xff314196)), (0.492, C(0xff5266df)),
    (0.528, C(0xff7b95fe)), (0.568, C(0xffaec3fe)), (0.62, C(0xffd9dcfe)),
    (0.655, C(0xffd2d0fe)), (0.678, C(0xffb4b5fe)), (0.7, C(0xffa5a7f9)),
    (0.731, C(0xff9a98e4)),
  ],
  0.68: const [
    (0, C(0xff030303)), (0.24, C(0xff090a08)), (0.348, C(0xff141826)), //
    (0.392, C(0xff1e2751)), (0.44, C(0xff324298)), (0.48, C(0xff5368df)),
    (0.516, C(0xff7a94fe)), (0.556, C(0xffacc2fd)), (0.624, C(0xffe6e3fe)),
    (0.66, C(0xffd2cbfd)), (0.683, C(0xff9494da)), (0.708, C(0xff5f6394)),
    (0.756, C(0xff5f5b80)),
  ],
  0.78: const [
    (0, C(0xff030303)), (0.24, C(0xff0a0a0a)), (0.336, C(0xff141822)), //
    (0.384, C(0xff1e2852)), (0.432, C(0xff314196)), (0.472, C(0xff5367df)),
    (0.508, C(0xff7893fe)), (0.552, C(0xffafc5fe)), (0.616, C(0xffe5e2fe)),
    (0.652, C(0xffcfc7fe)), (0.675, C(0xff8486c4)), (0.703, C(0xff363952)),
    (0.776, C(0xff373545)),
  ],
  0.89: const [
    (0, C(0xff030303)), (0.24, C(0xff0c0c0c)), (0.324, C(0xff131822)), //
    (0.376, C(0xff1e2952)), (0.424, C(0xff324297)), (0.464, C(0xff5368df)),
    (0.5, C(0xff7994fe)), (0.544, C(0xffaec2fe)), (0.604, C(0xffdadefe)),
    (0.638, C(0xffbebdfc)), (0.66, C(0xff777abb)), (0.69, C(0xff252736)),
    (0.79, C(0xff292637)),
  ],
  1.01: const [
    (0, C(0xff030303)), (0.24, C(0xff0c0c0c)), (0.316, C(0xff141824)), //
    (0.368, C(0xff1c2955)), (0.416, C(0xff35449b)), (0.452, C(0xff5368dd)),
    (0.496, C(0xff7d97fe)), (0.54, C(0xffaec1fb)), (0.592, C(0xffd2d8fc)),
    (0.625, C(0xffb1b6fc)), (0.647, C(0xff666bae)), (0.674, C(0xff1f2030)),
    (0.802, C(0xff24243c)),
  ],
};

/// The ground: near black under the jet, with a pool of deep blue at the
/// bottom left.
OMeshRect _ground(List<double> k) => _sheet(
      _groundColumns,
      place: (row, x, y) => row == _groundColumns.values.first.length - 1
          ? Offset(x, math.max(1.01, _bent(x, y, k[1])))
          : Offset(x, _bent(x, y, k[1])),
    );

final Map<double, List<_Stop>> _groundColumns = {
  -0.01: const [
    (0.468, C(0xff14171c)), (0.68, C(0xff14171c)), (0.72, C(0xff151725)), //
    (0.8, C(0xff181e51)), (0.84, C(0xff1a1f57)), (0.93, C(0xff0e1018)),
    (1, C(0xff050805)),
  ],
  0.26: const [
    (0.62, C(0xff2a3360)), (0.72, C(0xff27305c)), (0.75, C(0xff1e264e)), //
    (0.8, C(0xff1a2050)), (0.83, C(0xff151a4a)), (0.91, C(0xff0c0f1c)),
    (1, C(0xff040603)),
  ],
  0.4: const [
    (0.666, C(0xff515da6)), (0.735, C(0xff434e90)), (0.76, C(0xff2c3364)), //
    (0.8, C(0xff1e244f)), (0.825, C(0xff191d3e)), (0.9, C(0xff0c0e12)),
    (1, C(0xff050805)),
  ],
  0.52: const [
    (0.708, C(0xff5862a8)), (0.745, C(0xff4e5797)), (0.768, C(0xff343a69)), //
    (0.803, C(0xff1f213b)), (0.825, C(0xff191a2c)), (0.9, C(0xff0d0e0f)),
    (1, C(0xff050805)),
  ],
  0.65: const [
    (0.746, C(0xff5a5c84)), (0.762, C(0xff494b69)), (0.778, C(0xff343549)), //
    (0.805, C(0xff20212d)), (0.825, C(0xff1a1b22)), (0.9, C(0xff0e0e0f)),
    (1, C(0xff050805)),
  ],
  0.8: const [
    (0.777, C(0xff3a3540)), (0.795, C(0xff302d34)), (0.803, C(0xff28252c)), //
    (0.822, C(0xff1e1d23)), (0.835, C(0xff18161d)), (0.9, C(0xff0d0d0e)),
    (1, C(0xff050604)),
  ],
  1.01: const [
    (0.8, C(0xff302b3a)), (0.812, C(0xff2a2634)), (0.82, C(0xff272333)), //
    (0.835, C(0xff1a1823)), (0.845, C(0xff151418)), (0.9, C(0xff090c09)),
    (1, C(0xff040704)),
  ],
};

/// The jet: a wide band with soft edges on the left that narrows into the
/// line. Its first and last rows are clear.
OMeshRect _jet(List<double> k) => _sheet(
      _jetColumns,
      place: (_, x, y) => Offset(x, _bent(x, y, k[1])),
    );

final Map<double, List<_Stop>> _jetColumns = {
  -0.01: const [
    (0.372, C(0x001e2556)), (0.42, C(0xff263173)), (0.46, C(0xff2a3875)), //
    (0.51, C(0xff37489b)), (0.56, C(0xff475bbd)), (0.607, C(0xff354379)),
    (0.65, C(0x00354379)),
  ],
  0.07: const [
    (0.432, C(0x00232e66)), (0.492, C(0xff30459a)), (0.52, C(0xff4053b2)), //
    (0.555, C(0xff4e62d4)), (0.59, C(0xff5b70e0)), (0.625, C(0xff42529a)),
    (0.668, C(0x0042529a)),
  ],
  0.15: const [
    (0.508, C(0x0039469e)), (0.56, C(0xff556de0)), (0.585, C(0xff657afa)), //
    (0.605, C(0xff6f86ff)), (0.62, C(0xff7389fa)), (0.648, C(0xff5a6bc0)),
    (0.69, C(0x005a6bc0)),
  ],
  0.24: const [
    (0.532, C(0x004a5ac4)), (0.592, C(0xff6d88fc)), (0.61, C(0xff7c96fe)), //
    (0.63, C(0xff89a0fe)), (0.645, C(0xff8da5fe)), (0.68, C(0xff5c70c2)),
    (0.716, C(0x005c70c2)),
  ],
  0.32: const [
    (0.565, C(0x005a70e6)), (0.607, C(0xff7f9afe)), (0.628, C(0xffa1b9ff)), //
    (0.65, C(0xffa9bbfd)), (0.665, C(0xffabb7fe)), (0.697, C(0xff667acf)),
    (0.73, C(0x00667acf)),
  ],
  0.4: const [
    (0.615, C(0x007c92fc)), (0.6515, C(0xffb0bffc)), (0.6615, C(0xffdfe2fe)), //
    (0.676, C(0xffe1e1fb)), (0.686, C(0xffd9d7fe)), (0.712, C(0xff7b8bda)),
    (0.738, C(0x007b8bda)),
  ],
  0.5: const [
    (0.667, C(0x00b6bcfe)), (0.6925, C(0xffd2cffe)), (0.705, C(0xfffbf7ff)), //
    (0.7105, C(0xfff4effe)), (0.716, C(0xffe1d8fb)), (0.7262, C(0xff9396e4)),
    (0.7455, C(0x009396e4)),
  ],
  0.6: const [
    (0.705, C(0x00aca8f2)), (0.7255, C(0xffcdbdfc)), (0.7345, C(0xffffeefe)), //
    (0.737, C(0xfffae5fc)), (0.7393, C(0xffead1f6)), (0.7443, C(0xffa794c6)),
    (0.754, C(0x00a794c6)),
  ],
  0.68: const [
    (0.717, C(0x007c74a2)), (0.7395, C(0xffa391bd)), (0.7535, C(0xfffacdeb)), //
    (0.7555, C(0xfff5c8e5)), (0.758, C(0xffe9bfdd)), (0.7622, C(0xff917d98)),
    (0.769, C(0x00917d98)),
  ],
  0.77: const [
    (0.728, C(0x00443f56)), (0.759, C(0xff7e6b87)), (0.7675, C(0xffb794ac)), //
    (0.7715, C(0xffbb96a9)), (0.7765, C(0xffa4889c)), (0.7805, C(0xff71606d)),
    (0.7895, C(0x0071606d)),
  ],
  0.87: const [
    (0.736, C(0x00383350)), (0.7675, C(0xff483d53)), (0.7825, C(0xff705e75)), //
    (0.7865, C(0xff756278)), (0.7905, C(0xff6b5b6c)), (0.7985, C(0xff4e414f)),
    (0.816, C(0x004e414f)),
  ],
  1.01: const [
    (0.745, C(0x0026253e)), (0.784, C(0xff2e2a45)), (0.7955, C(0xff39344c)), //
    (0.8, C(0xff3e374e)), (0.806, C(0xff3b3247)), (0.818, C(0xff292434)),
    (0.846, C(0x00292434)),
  ],
};

/// One place along a thread: where it is, how far its light reaches above and
/// below it, and its color.
typedef _Node = (double x, double y, double above, double below, Color color);

/// A thread of light: a lit row between two clear ones.
OMeshRect _thread(List<_Node> nodes, List<double> k) => _sheet(
      {
        for (final (x, y, above, below, color) in nodes)
          x: [
            (y - above, fade(color, 0)),
            (y, color),
            (y + below, fade(color, 0)),
          ],
      },
      place: (_, x, y) => Offset(x, _bent(x, y, k[1])),
    );

/// The rim of the wide end, then two threads that run into the line: a clear
/// one along its top and a faint one along its underside.
const List<List<_Node>> _threads = [
  [
    (-0.01, 0.408, 0.014, 0.026, C(0x48334ab0)),
    (0.05, 0.464, 0.014, 0.026, C(0x58384dbc)),
    (0.11, 0.522, 0.013, 0.024, C(0x505068e0)),
    (0.18, 0.576, 0.01, 0.022, C(0x00667cf8)),
  ],
  [
    (0.19, 0.535, 0.006, 0.016, C(0x006e88ff)),
    (0.26, 0.586, 0.006, 0.015, C(0x4c92acff)),
    (0.33, 0.6278, 0.005, 0.013, C(0x68ccdaff)),
    (0.4, 0.661, 0.0045, 0.009, C(0xa0ffffff)),
    (0.47, 0.6928, 0.0028, 0.006, C(0xe0ffffff)),
    (0.55, 0.721, 0.0022, 0.003, C(0xffffffff)),
    (0.63, 0.7425, 0.002, 0.0028, C(0xa0fff4fd)),
    (0.72, 0.7605, 0.002, 0.002, C(0x00ffd8ec)),
  ],
  [
    (0.3, 0.665, 0.009, 0.006, C(0x00c4d0ff)),
    (0.37, 0.6815, 0.007, 0.005, C(0x50dce4ff)),
    (0.44, 0.6995, 0.0055, 0.0045, C(0x50f6f0ff)),
    (0.51, 0.7165, 0.003, 0.003, C(0x00f6eafd)),
  ],
];

/// The spur: a curl of blue that peels off the upper edge of the jet. It
/// starts as nothing at the top, is clear along its outer side and runs in
/// under the jet on the other.
OMeshRect _spur(List<double> k) {
  const along = [0.0, 0.25, 0.5, 0.75, 1.0];
  final x = _through(along, const [0.238, 0.258, 0.3, 0.355, 0.41]);
  final y = _through(along, const [0.468, 0.53, 0.584, 0.631, 0.666]);
  final reach = [
    _through(along, const [-0.022, -0.025, -0.026, -0.024, -0.02]),
    (double _) => 0.0,
    _through(along, const [0.03, 0.04, 0.035, 0.03, 0.02]),
  ];
  const lit = [
    [0.0, 0.0, 0.0, 0.0, 0.0],
    [0.0, 0.5, 0.8, 0.95, 0.0],
    [0.0, 0.0, 0.7, 1.0, 0.0],
  ];
  const colors = [
    C(0xff4456c0), C(0xff4f61d6), C(0xff6681f8), //
    C(0xff84a0fb), C(0xffc0cdfb),
  ];
  return surface(
    cols: along.length,
    rows: reach.length,
    at: (row, u) {
      const d = 0.01;
      final run = Offset(x(u + d) - x(u - d), y(u + d) - y(u - d));
      final across = Offset(-run.dy, run.dx) / run.distance;
      final p = Offset(x(u), y(u)) + across * reach[row](u);
      return Offset(p.dx, _bent(p.dx, p.dy, k[1]));
    },
    color: (row, col, _) => fade(colors[col], lit[row][col]),
  );
}
