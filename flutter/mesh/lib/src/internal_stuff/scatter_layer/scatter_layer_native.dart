import 'dart:ui';

import 'package:mesh/mesh.dart';

/// Whether [saveScatterLayer] works here.
bool get canScatterLayer => false;

/// Saves a layer over [rect] whose picture is scattered when it is restored,
/// and drawn with [blendMode].
void saveScatterLayer(
  Canvas canvas,
  Rect rect, {
  required OMeshGrain grain,
  required double devicePixelRatio,
  BlendMode blendMode = BlendMode.srcOver,
}) => throw UnsupportedError('Scatter layers need the CanvasKit renderer.');
