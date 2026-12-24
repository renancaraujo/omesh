// Examples that were taken out of the gallery. Nothing in the app refers to
// this directory; the examples only need `gallery/mesh_kit.dart` and
// `gallery/entry.dart`, so the three can be moved elsewhere together.
// `clipart_retired.dart` also needs `gallery/sun_scene.dart` and
// `gallery/gist_meshes.dart`.

import 'package:example/clipart/clipart_form.dart';
import 'package:example/clipart/clipart_light.dart';
import 'package:example/clipart/clipart_retired.dart';
import 'package:example/clipart/clipart_scenes.dart';
import 'package:example/clipart/held/arcs.dart';
import 'package:example/clipart/held/ember_dusk.dart';
import 'package:example/clipart/held/half_burst.dart';
import 'package:example/clipart/held/horizon_flare.dart';
import 'package:example/clipart/held/pink_liquid.dart';
import 'package:example/clipart/held/pinstripe.dart';
import 'package:example/clipart/held/prism_fan.dart';
import 'package:example/clipart/held/rain.dart';
import 'package:example/clipart/held/tunnel.dart';
import 'package:example/clipart/held/vanish_stripes.dart';
import 'package:example/clipart/held/zigzag.dart';
import 'package:example/gallery/entry.dart';

final List<GalleryEntry> clipartEntries = [
  ...clipartScenes,
  ...clipartLight,
  ...clipartForm,
  ...retiredEntries,
  // Made from reference pictures and held back from the gallery.
  arcsEntry,
  horizonFlareEntry,
  pinkLiquidEntry,
  rainEntry,
  zigzagEntry,
  // Taken out of the gallery by the owner after seeing them there.
  pinstripeEntry,
  prismFanEntry,
  halfBurstEntry,
  emberDuskEntry,
  tunnelEntry,
  vanishStripesEntry,
];
