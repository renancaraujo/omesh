import 'dart:ui';

import 'package:mesh/mesh.dart';

/// Whether [blendGrain] works here.
bool get canBlendGrain => false;

/// Draws [noise] over the layer of [canvas] as grain.
void blendGrain(
  Canvas canvas, {
  required Shader noise,
  required OMeshGrain grain,
}) =>
    throw UnsupportedError('The grain blender needs the CanvasKit renderer.');
