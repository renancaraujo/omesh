import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const cinderConeGrain = OMeshGrain(
  amount: 0.03,
  scatter: 1.5,
  midtones: 0.8,
  highlights: 1,
);

/// A height and a color, as a fraction of the picture and an ARGB value.
typedef _Stop = (double, int);

const _xs = [-0.02, 0.24, 0.355, 0.48, 0.535, 0.59, 0.7, 0.86, 1.02];

// The rows that carry the shape.
const _edge = 4;
const _flank = 5;
const _body = 6;
const _foot = 7;
const _crest = 9;
const _ground = 13;

// Where the peak is, and how far to either side it lifts the rows.
const _peakCol = 5;
const _peakWidth = 0.14;

// The columns on either side of the summit.
const _leftCol = 3;
const _rightCol = 6;

/// The lowest lift of the peak.
const _lowest = -0.04;

/// The smallest scale of the ember band.
const _thinnest = 0.8;

/// The rows from top to bottom, with one stop at each of [_xs]: the sky down
/// to [_edge], the dark of the cone from [_flank], and the ember band, which
/// is brightest at [_crest], down to the black from [_ground].
const List<List<_Stop>> _rows = [
  [
    (-0.02, 0xff071622),
    (-0.02, 0xff06141f),
    (-0.02, 0xff06141d),
    (-0.02, 0xff06131a),
    (-0.02, 0xff06131a),
    (-0.02, 0xff06141a),
    (-0.02, 0xff061214),
    (-0.02, 0xff071111),
    (-0.02, 0xff071112),
  ],
  [
    (0.16, 0xff10275c),
    (0.126, 0xff0d1e47),
    (0.113, 0xff0c1d3d),
    (0.09, 0xff08192e),
    (0.08, 0xff071829),
    (0.07, 0xff071727),
    (0.085, 0xff071725),
    (0.1, 0xff061622),
    (0.115, 0xff051620),
  ],
  [
    (0.302, 0xff2f4ca8),
    (0.231, 0xff1b3584),
    (0.196, 0xff152d6b),
    (0.155, 0xff0d204b),
    (0.14, 0xff0c1e42),
    (0.125, 0xff0a1a36),
    (0.155, 0xff091b38),
    (0.19, 0xff0a1c3b),
    (0.235, 0xff0b1d40),
  ],
  [
    (0.425, 0xff6373c3),
    (0.337, 0xff3d56b3),
    (0.285, 0xff2a44a1),
    (0.213, 0xff173073),
    (0.187, 0xff0f2558),
    (0.165, 0xff0c1d46),
    (0.235, 0xff0e2457),
    (0.3, 0xff162e70),
    (0.366, 0xff1f3a8c),
  ],
  [
    (0.488, 0xffa18ac8),
    (0.426, 0xff706fbc),
    (0.368, 0xff4157b3),
    (0.272, 0xff233f93),
    (0.236, 0xff162d6e),
    (0.212, 0xff0d2352),
    (0.291, 0xff132961),
    (0.411, 0xff2642a0),
    (0.507, 0xff2f50b2),
  ],
  [
    (0.561, 0xffee94b8),
    (0.498, 0xffc75b7c),
    (0.442, 0xff684078),
    (0.349, 0xff1d2559),
    (0.302, 0xff121f46),
    (0.287, 0xff0c1935),
    (0.353, 0xff0d1830),
    (0.463, 0xff16214d),
    (0.555, 0xff182450),
  ],
  [
    (0.597, 0xfff3a194),
    (0.536, 0xffec5f61),
    (0.485, 0xff9a4258),
    (0.455, 0xff432340),
    (0.457, 0xff321d33),
    (0.462, 0xff2a1b2f),
    (0.484, 0xff251a31),
    (0.59, 0xff38223c),
    (0.654, 0xff3b2643),
  ],
  [
    (0.61, 0xfff4a38c),
    (0.561, 0xfff36758),
    (0.533, 0xffdc4645),
    (0.518, 0xff803039),
    (0.54, 0xff842f34),
    (0.56, 0xff7e2e34),
    (0.6, 0xff7a323c),
    (0.674, 0xff7f3a4d),
    (0.733, 0xff7e3b4e),
  ],
  [
    (0.62, 0xfff3a285),
    (0.581, 0xfff56d55),
    (0.555, 0xffef4f44),
    (0.591, 0xffe74136),
    (0.612, 0xffe94438),
    (0.632, 0xffe64238),
    (0.679, 0xffe7473d),
    (0.753, 0xffe74e48),
    (0.805, 0xffe7524a),
  ],
  [
    (0.632, 0xfff29d7d),
    (0.607, 0xfff46c4e),
    (0.616, 0xfff35c3f),
    (0.655, 0xfff55c3d),
    (0.673, 0xfff45d3e),
    (0.69, 0xfff4613f),
    (0.732, 0xfff56845),
    (0.782, 0xfff46546),
    (0.82, 0xfff46046),
  ],
  [
    (0.66, 0xffe4696a),
    (0.648, 0xffe84941),
    (0.675, 0xffe94134),
    (0.711, 0xffe73f33),
    (0.726, 0xffec4333),
    (0.741, 0xffea4234),
    (0.774, 0xffea4336),
    (0.807, 0xffea493b),
    (0.832, 0xffea4d3f),
  ],
  [
    (0.716, 0xff693660),
    (0.717, 0xff692d38),
    (0.739, 0xff6a2925),
    (0.771, 0xff6a2924),
    (0.786, 0xff6d2a25),
    (0.8, 0xff682a24),
    (0.827, 0xff6a2b26),
    (0.86, 0xff672b27),
    (0.881, 0xff682c28),
  ],
  [
    (0.768, 0xff1c2143),
    (0.775, 0xff251a23),
    (0.798, 0xff271815),
    (0.832, 0xff271915),
    (0.847, 0xff271915),
    (0.86, 0xff281915),
    (0.889, 0xff271916),
    (0.918, 0xff271916),
    (0.931, 0xff271916),
  ],
  [
    (0.86, 0xff091515),
    (0.846, 0xff0e1212),
    (0.865, 0xff11130f),
    (0.9, 0xff11120f),
    (0.914, 0xff12130f),
    (0.926, 0xff12130f),
    (0.955, 0xff121310),
    (0.989, 0xff121411),
    (0.99, 0xff121310),
  ],
  [
    (1.02, 0xff080e0a),
    (1.02, 0xff0a0f0a),
    (1.02, 0xff0b100c),
    (1.02, 0xff0b100c),
    (1.02, 0xff0c100b),
    (1.02, 0xff0d100b),
    (1.02, 0xff0e110e),
    (1.02, 0xff101310),
    (1.02, 0xff111310),
  ],
];

/// The heights of a row along [_xs], and its slope at each of them.
typedef _Curve = ({List<double> ys, List<double> slopes});

/// The smoothest curve through [ys] at [_xs]: neither its direction nor its
/// bend jumps at a point, and it leaves both ends without a bend.
_Curve _curve(List<double> ys) {
  final last = ys.length - 1;
  double width(int i) => _xs[i + 1] - _xs[i];
  double slope(int i) => (ys[i + 1] - ys[i]) / width(i);

  // Each slope depends on the slopes to either side. Going right, every one
  // is written in terms of the next; going back left fills them in.
  final share = List<double>.filled(last + 1, 0);
  final slopes = List<double>.filled(last + 1, 0);
  for (var i = 0; i <= last; i++) {
    final before = i > 0 ? 1 / width(i - 1) : 0.0;
    final after = i < last ? 1 / width(i) : 0.0;
    final pull = 3 *
        ((i > 0 ? slope(i - 1) * before : 0) +
            (i < last ? slope(i) * after : 0));
    final left = i > 0 ? i - 1 : 0;
    final own = 2 * (before + after) - before * share[left];
    share[i] = after / own;
    slopes[i] = (pull - before * slopes[left]) / own;
  }
  for (var i = last - 1; i >= 0; i--) {
    slopes[i] -= share[i] * slopes[i + 1];
  }
  return (ys: ys, slopes: slopes);
}

/// The height of [curve] at [x].
double _heightAt(_Curve curve, double x) {
  var i = 0;
  while (i < _xs.length - 2 && x > _xs[i + 1]) {
    i++;
  }
  final h = _xs[i + 1] - _xs[i];
  final t = (x - _xs[i]) / h;
  final t2 = t * t;
  final t3 = t2 * t;
  return curve.ys[i] * (2 * t3 - 3 * t2 + 1) +
      curve.ys[i + 1] * (3 * t2 - 2 * t3) +
      curve.slopes[i] * h * (t3 - 2 * t2 + t) +
      curve.slopes[i + 1] * h * (t3 - t2);
}

final List<_Curve> _curves = [
  for (final row in _rows) _curve([for (final (y, _) in row) y]),
];

/// The height of [row] at [x]. [lift] raises the peak, [glow] scales the
/// ember band around its crest and [haze] scales the soft edge of the cone.
double _height(int row, double x, double lift, double glow, double haze) {
  double at(int r) => _heightAt(_curves[r], x);

  final y = at(row);
  final rise = lift * bell(x - _xs[_peakCol], _peakWidth);

  if (row <= _flank) {
    final edge = at(_edge) - rise;
    final flank = at(_flank) - rise;
    // The haze changes least at the left, where the edge meets the glow.
    final soft = (flank - edge) * lerpD(1, haze, lerpD(0.4, 1, smooth(x * 2)));
    // A sharper edge closes in on its middle; a softer one reaches up.
    final low = haze < 1 ? (edge + flank + soft) / 2 : flank;
    if (row == _flank) return low;
    if (row == _edge) return low - soft;
    // The sky keeps its spacing between the top and the edge.
    return y * (low - soft) / at(_edge);
  }

  if (row > _ground) return y;
  final crest = at(_crest);
  // The first and last of these rows follow the glow only in part, and the
  // first two follow the lift only in part, so all rows stay in order.
  final spread = switch (row) {
    _body => 1 + (glow - 1) * 0.4,
    _ground => 1 + (glow - 1) * 0.5,
    _ => glow,
  };
  final follow = switch (row) { _body => 0.6, _foot => 0.2, _ => 0.0 };
  return crest + (y - crest) * spread - rise * follow;
}

/// The color of the sky at height [y] in column [col].
Color _sky(int col, double y) {
  var row = 0;
  while (row < _edge - 1 && y > _rows[row + 1][col].$1) {
    row++;
  }
  final (top, above) = _rows[row][col];
  final (bottom, below) = _rows[row + 1][col];
  return mix(C(above), C(below), smooth((y - top) / (bottom - top)));
}

final GalleryEntry cinderConeEntry = still(
  'Cinder Cone',
  'One mesh of curved rows: flat at the top, bending more and more towards '
      'the cone, bunched at its soft edge and again in the ember band across '
      'its foot.',
  (k) {
    final lift = lerpD(_lowest, 0.06, k[0]);
    final glow = lerpD(_thinnest, 1.25, k[1]);
    final haze = lerpD(0.55, 1.35, k[2]);
    double height(int row, double x) => _height(row, x, lift, glow, haze);
    return surface(
      cols: _xs.length,
      rows: _rows.length,
      us: _xs,
      at: (row, x) => Offset(x, height(row, x)),
      color: (row, col, x) {
        if (row > _edge) {
          final own = C(_rows[row][col].$2);
          if (row > _body || col == 0 || col >= _peakCol) return own;
          // Above a thinner band the red fades out sooner up the slope.
          final thin = (1 - glow).clamp(0.0, 1.0) / (1 - _thinnest);
          return mix(own, C(_rows[row][col + 1].$2), 0.15 * thin);
        }
        // The sky keeps its colors in place while its rows move. Over a
        // lowered peak it fills in from the sky on both sides.
        final y = height(row, x);
        final sky = _sky(col, y);
        if (col <= _leftCol || col >= _rightCol || lift >= 0) return sky;
        final across = (x - _xs[_leftCol]) / (_xs[_rightCol] - _xs[_leftCol]);
        final beside = mix(_sky(_leftCol, y), _sky(_rightCol, y), across);
        return mix(sky, beside, lift / _lowest);
      },
      space: OMeshColorSpace.linear,
    );
  },
  knobs: const [
    Knob('Peak', 0.4),
    Knob('Embers', 4 / 9),
    Knob('Haze', 9 / 16),
  ],
  aspect: 1232 / 928,
);
