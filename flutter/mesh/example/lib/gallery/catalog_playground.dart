import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/gist_meshes.dart';
import 'package:mesh/mesh.dart';

double _swing(double t) => 0.5 - 0.5 * math.cos(t * 0.9);

/// Meshes made by hand on the playground, used exactly as they were written.
final playgroundEntries = <GalleryEntry>[
  still(
    'Supermesh',
    'Made by hand on the playground: a 4x4 mesh with bezier vertices.',
    (_) => gistSupermesh,
  ),
  interactive(
    'Aurora Card',
    'Two meshes and OMeshRect.lerp: the height of the pointer picks a point '
        'between them.',
    (p, _) => OMeshRect.lerp(
      gistAuroraLow,
      gistAuroraHigh,
      p == null ? 0 : (1 - p.dy).clamp(0.0, 1.0),
    ),
    duration: const Duration(milliseconds: 250),
  ),
  still(
    'Galactic Tube',
    'Made by hand on the playground: twelve vertices, most with bezier '
        'handles, in the xyY color space.',
    (_) => gistGalacticTube,
  ),
  still(
    'Tricolor',
    'Made by hand on the playground: a tall 4x8 mesh whose outer columns '
        'have no color.',
    (_) => gistColgate,
  ),
  animated(
    'Waves',
    'Two playground meshes with the same colors and different vertices, '
        'looped with OMeshRect.lerp.',
    (t, _) => OMeshRect.lerp(gistWaves1, gistWaves2, _swing(t)),
    aspect: 16 / 9,
  ),
  still(
    'Album Cover',
    'Made by hand on the playground: a 3x4 mesh that fades to transparent at '
        'the top and bottom rows.',
    (_) => gistAlbumCover,
  ),
  still(
    'Pink',
    'Made by hand on the playground: bezier handles pull a 3x4 mesh into a '
        'thin band.',
    (_) => gistPink,
  ),
  animated(
    'Purple',
    'Two playground meshes that differ in colors too, looped with '
        'OMeshRect.lerp.',
    (t, _) => OMeshRect.lerp(gistPurple, gistPurple2, _swing(t)),
  ),
  still(
    'First',
    'Made by hand on the playground: a 3x4 mesh squeezed towards the right '
        'edge.',
    (_) => gistFirst,
  ),
  still(
    'Tube',
    'Made by hand on the playground: plain vertices, no bezier handles.',
    (_) => gistTube,
  ),
  still(
    'Pink Flame',
    'Made by hand on the playground: a 5x5 mesh where most vertices are '
        'translucent.',
    (_) => gistPinkFlame,
  ),
];
