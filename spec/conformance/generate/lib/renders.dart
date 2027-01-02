import 'dart:ui';

import 'package:mesh/mesh.dart';

/// The tessellation of an `OMeshGradient` that is not given one.
const defaultTessellation = 12;

const _size = Size(240, 160);

/// The logical size of the renders at two physical pixels for each logical
/// one. The image has the pixels of [_size].
const _halfSize = Size(120, 80);

/// The logical size of the renders at one and a half physical pixels for each
/// logical one. The image is 153 by 102 pixels.
const _fractionalSize = Size(102, 68);

/// A reference render.
class Render {
  const Render(
    this.name,
    this.stack, {
    this.size = _size,
    this.devicePixelRatio = 1,
    this.tessellation = defaultTessellation,
    this.dither = false,
    this.grain,
    this.rect,
    this.backdrop,
  });

  /// The file name, without its extension.
  final String name;

  /// The id of the stack.
  final String stack;

  /// The logical size of the picture. The gradient fills it when [rect] is null.
  final Size size;

  final double devicePixelRatio;
  final int tessellation;
  final bool dither;
  final OMeshGrain? grain;

  /// Where the gradient is in the picture, in logical pixels.
  final Rect? rect;

  /// The color painted behind the gradient.
  final Color? backdrop;

  /// This render with other settings.
  Render copyWith({
    Size? size,
    double? devicePixelRatio,
    bool? dither,
    OMeshGrain? grain,
    Color? backdrop,
  }) => Render(
    name,
    stack,
    size: size ?? this.size,
    devicePixelRatio: devicePixelRatio ?? this.devicePixelRatio,
    tessellation: tessellation,
    dither: dither ?? this.dither,
    grain: grain ?? this.grain,
    rect: rect,
    backdrop: backdrop ?? this.backdrop,
  );

  /// What decides how `compare.py` compares it.
  String get kind {
    if ((grain?.scatter ?? 0) > 0) return 'scatter';
    if ((grain?.amount ?? 0) > 0) return 'grain';
    return dither ? 'dither' : 'plain';
  }
}

const _scatter = OMeshGrain(amount: 0, seed: 3);
const _scatterHighSeed = OMeshGrain(amount: 0, seed: 1234);
const _scatterFar = OMeshGrain(amount: 0, scatter: 40, seed: 5);
const _amount = OMeshGrain(amount: 0.08, scatter: 0, seed: 7);
const _both = OMeshGrain();
const _weights = OMeshGrain(
  amount: 0.1,
  scatter: 0,
  shadows: 1.6,
  midtones: 0.2,
  highlights: 1.3,
  seed: 1234,
);
const _strong = OMeshGrain(
  amount: 0.3,
  scatter: 0,
  shadows: 1,
  highlights: 1,
);

/// A place inside a picture of [_insideSize].
const _inside = Rect.fromLTWH(23, 17, 113, 83);
const _insideSize = Size(160, 120);
const _backdrop = Color(0xff20c060);

final List<Render> renders = [
  // One mesh.
  for (final id in const [
    'very_simple',
    'simple',
    'simple_linear',
    'simple_lab',
    'simple_xyy',
    'simple_sharp',
    'custom',
    'complex',
    'color_spaces',
    'translucent',
    'clear_oklab',
    'bezier',
    'nulls_clear',
    'wide_colors',
    'folded_clear',
    'clear_background',
  ]) ...[
    Render('${id}_plain', id),
    Render('${id}_dither', id, dither: true),
  ],
  for (final id in const [
    'clear_linear',
    'clear_lab',
    'clear_xyy',
    'nulls_fallback',
    'folded',
    'inset',
    'half',
    'self_folded',
    'black_xyy',
  ])
    Render('${id}_plain', id),
  const Render('custom_t1_plain', 'custom', tessellation: 1),
  const Render('custom_t3_plain', 'custom', tessellation: 3),
  const Render('custom_t60_plain', 'custom', tessellation: 60),
  const Render('custom_portrait_plain', 'custom', size: Size(100, 240)),

  // Grain on one mesh.
  const Render('simple_scatter', 'simple', grain: _scatter),
  const Render('simple_grain', 'simple', grain: _amount),
  const Render('simple_grain_scatter', 'simple', dither: true, grain: _both),
  const Render('simple_grain_weights', 'simple', grain: _weights),
  const Render(
    'custom_scatter',
    'custom',
    dither: true,
    grain: _scatterHighSeed,
  ),
  const Render('complex_grain', 'complex', dither: true, grain: _amount),
  const Render('translucent_grain', 'translucent', grain: _amount),
  const Render('clear_oklab_grain', 'clear_oklab', grain: _amount),
  const Render('folded_clear_grain', 'folded_clear', grain: _amount),
  const Render('half_grain', 'half', grain: _amount),
  const Render('clear_background_grain', 'clear_background', grain: _amount),
  const Render('self_folded_grain', 'self_folded', grain: _amount),
  const Render('contrast_scatter', 'contrast', grain: _scatterFar),
  const Render('extremes_grain', 'extremes', grain: _strong),

  // Several meshes.
  for (final mode in OMeshBlendMode.values)
    Render('trio_${mode.name}_plain', 'trio_${mode.name}'),
  for (final mode in const ['normal', 'multiply', 'softLight', 'hue'])
    Render('trio_${mode}_dither', 'trio_$mode', dither: true),
  for (final id in const [
    'trio_normal_faded',
    'trio_multiply_faded',
    'trio_background',
    'bottom_multiply',
    'clear_stack',
    'clear_stack_reversed',
    'duo',
    'octet',
    'mixed',
  ])
    Render('${id}_plain', id),
  for (final id in const ['clear_stack', 'octet', 'mixed'])
    Render('${id}_dither', id, dither: true),
  const Render('trio_multiply_grain', 'trio_multiply', grain: _amount),
  const Render('trio_multiply_scatter', 'trio_multiply', grain: _scatter),
  const Render(
    'trio_multiply_grain_scatter',
    'trio_multiply',
    dither: true,
    grain: _both,
  ),
  const Render('trio_multiply_grain_weights', 'trio_multiply', grain: _weights),
  const Render('trio_difference_grain', 'trio_difference', grain: _amount),
  const Render('clear_stack_grain', 'clear_stack', grain: _amount),
  const Render('extremes_glow_grain', 'extremes_glow', grain: _strong),

  // Each blend mode over a see-through mesh.
  for (final mode in OMeshBlendMode.values)
    Render(
      'over_clear_${mode.name}_plain',
      'over_clear_${mode.name}',
      size: _halfSize,
    ),

  // Two physical pixels for each logical one.
  for (final (suffix, stack, dither, grain) in const [
    ('plain', 'simple', false, null),
    ('dither', 'simple', true, null),
    ('scatter', 'simple', false, _scatter),
    ('grain', 'simple', false, _amount),
    ('dither', 'trio_multiply', true, null),
    ('grain', 'trio_multiply', false, _amount),
    ('grain_scatter', 'trio_multiply', true, _both),
  ])
    Render(
      '${stack}_2x_$suffix',
      stack,
      size: _halfSize,
      devicePixelRatio: 2,
      dither: dither,
      grain: grain,
    ),

  // One and a half physical pixels for each logical one.
  for (final (suffix, stack, dither, grain) in const [
    ('plain', 'simple', false, null),
    ('dither', 'simple', true, null),
    ('grain', 'simple', false, _amount),
    ('grain', 'trio_multiply', false, _amount),
  ])
    Render(
      '${stack}_1.5x_$suffix',
      stack,
      size: _fractionalSize,
      devicePixelRatio: 1.5,
      dither: dither,
      grain: grain,
    ),

  // A gradient that does not fill the picture.
  for (final (suffix, stack, dither, grain) in const [
    ('plain', 'simple', false, null),
    ('dither', 'simple', true, null),
    ('grain', 'simple', false, _amount),
    ('grain', 'trio_difference', false, _amount),
  ])
    Render(
      '${stack}_inside_$suffix',
      stack,
      size: _insideSize,
      dither: dither,
      grain: grain,
      rect: _inside,
    ),

  // A color behind the gradient.
  for (final (suffix, stack, grain) in const [
    ('plain', 'one_multiply', null),
    ('grain', 'one_multiply', _amount),
    ('plain', 'bottom_multiply', null),
    ('grain', 'bottom_multiply', _amount),
  ])
    Render(
      '${stack}_backdrop_$suffix',
      stack,
      size: _halfSize,
      grain: grain,
      backdrop: _backdrop,
    ),
];
