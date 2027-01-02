import 'package:mesh/mesh.dart';

/// A step between two lists of meshes, named by their ids.
typedef ListLerp = ({String id, List<String> from, List<String> to, double t});

/// A step between two grains.
typedef GrainLerp = ({String id, OMeshGrain? from, OMeshGrain? to, double t});

/// The steps between lists of meshes whose results are in `fixtures.json`.
const List<ListLerp> listLerps = [
  (id: 'colors', from: ['simple'], to: ['folded_clear'], t: 0.25),
  (id: 'color_spaces', from: ['simple'], to: ['color_spaces'], t: 0.25),
  (id: 'color_spaces_back', from: ['color_spaces'], to: ['simple'], t: 0.25),
  (
    id: 'fallback_from_none',
    from: ['nulls_clear'],
    to: ['nulls_fallback'],
    t: 0.4,
  ),
  (
    id: 'fallback_to_none',
    from: ['nulls_fallback'],
    to: ['nulls_clear'],
    t: 0.4,
  ),
  (id: 'smooth_colors', from: ['simple'], to: ['simple_sharp'], t: 0.1),
  (id: 'control_points', from: ['bezier'], to: ['bezier'], t: 0.5),
  (id: 'control_points_some', from: ['lerp_bezier'], to: ['bezier'], t: 0.3),
  (id: 'control_points_to_plain', from: ['bezier'], to: ['simple'], t: 0.3),
  (id: 'control_points_from_plain', from: ['simple'], to: ['bezier'], t: 0.3),
  (
    id: 'blend_and_opacity',
    from: ['top_normal_faded'],
    to: ['top_background'],
    t: 0.25,
  ),
  (id: 'other_size', from: ['simple'], to: ['custom'], t: 0.01),
  (id: 'before_start', from: ['simple'], to: ['clear_oklab'], t: -0.2),
  (id: 'after_end', from: ['simple'], to: ['clear_oklab'], t: 1.2),
  (
    id: 'meshes_added',
    from: ['simple'],
    to: ['base', 'top_multiply_faded', 'glow_right'],
    t: 0.25,
  ),
  (
    id: 'meshes_removed',
    from: ['base', 'top_multiply_faded'],
    to: ['simple'],
    t: 0.25,
  ),
  (id: 'from_no_meshes', from: [], to: ['half'], t: 0.5),
];

const _grain = OMeshGrain(amount: 0.1, scatter: 8, seed: 5);
const _other = OMeshGrain(
  amount: 0.02,
  scatter: 20,
  shadows: 1.5,
  midtones: 0.25,
  highlights: 0,
  seed: 9,
);
const _off = OMeshGrain(
  amount: 0,
  scatter: 0,
  shadows: 2,
  midtones: 2,
  highlights: 2,
  seed: 3,
);

/// The steps between grains whose results are in `fixtures.json`.
const List<GrainLerp> grainLerps = [
  (id: 'both', from: _grain, to: _other, t: 0.25),
  (id: 'both_at_half', from: _grain, to: _other, t: 0.5),
  (id: 'from_null', from: null, to: _other, t: 0.25),
  (id: 'to_null', from: _grain, to: null, t: 0.75),
  (id: 'from_off', from: _off, to: _other, t: 0.25),
  (id: 'to_off', from: _grain, to: _off, t: 0.75),
  (id: 'off_to_null', from: _off, to: null, t: 0.25),
  (id: 'nulls', from: null, to: null, t: 0.5),
  (id: 'before_start', from: _grain, to: _other, t: -0.5),
  (id: 'after_end', from: _grain, to: _other, t: 1.5),
];
