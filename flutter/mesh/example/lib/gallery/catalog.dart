import 'dart:math' as math;

import 'package:example/gallery/catalog_form.dart';
import 'package:example/gallery/catalog_light.dart';
import 'package:example/gallery/catalog_playground.dart';
import 'package:example/gallery/catalog_refs.dart';
import 'package:example/gallery/catalog_remade.dart';
import 'package:example/gallery/catalog_sky.dart';
import 'package:example/gallery/catalog_space.dart';
import 'package:example/gallery/entry.dart';

/// Every example in the gallery: the playground meshes first, then the
/// examples remade from pictures, then the rest in an order that mixes
/// subjects and behaviors.
final List<GalleryEntry> galleryEntries = [
  ...playgroundEntries,
  ...remadeEntries,
  ...[
    ...skyEntries,
    ...spaceEntries,
    ...lightEntries,
    ...formEntries,
    ...refEntries,
  ]..shuffle(math.Random(11)),
];

/// The same examples grouped by catalog, for looking them over.
final List<GalleryEntry> catalogOrder = [
  ...playgroundEntries,
  ...skyEntries,
  ...spaceEntries,
  ...lightEntries,
  ...formEntries,
  ...refEntries,
  ...remadeEntries,
];
