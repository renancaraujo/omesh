meta:
  id: omesh
  title: O'Mesh Binary Format v2
  ks-version: '0.10'
  endian: be
  bit-endian: be

doc: |
  Binary format v2 for O'Mesh gradients.

  Vertices are listed row by row, from the top-left corner.

  Encoders are lossless by default: they pick the first lossless coordinate
  encoding out of fixed16, float32, and float64, and for each color the first
  lossless encoding out of uint8 (opaque or with alpha), fixed16, float32, and
  float64. The opacity of a mesh uses the first lossless encoding out of opaque,
  fixed16, float32, and float64.

  A compact encoder quantizes coordinates to fixed16 when every coordinate is in
  [-3.2768, 3.2767], else float32 when every coordinate is finite and fits in
  float32 without overflowing or underflowing a non-zero value to zero, else
  falls back to lossless encoding (float32 if every coordinate is exact in
  float32, including ±Infinity, else float64), while keeping colors and
  opacity lossless.

  For the legacy v1 format, see legacy/omesh_v1.ksy.

seq:
  - id: spec_version
    type: u1
    valid: 2
  - id: num_meshes
    type: u1
    valid:
      min: 1
  - id: meshes
    type: rectangular_mesh
    repeat: expr
    repeat-expr: num_meshes
    doc: Painted on top of each other, the first one at the bottom.

enums:
  mesh_color_space:
    0: linear
    1: lab
    2: xy_y
    3: oklab

  coord_encoding:
    0: fixed16
    1: float32
    2: float64

  blend_mode:
    0: normal
    1: multiply
    2: screen
    3: overlay
    4: darken
    5: lighten
    6: color_dodge
    7: color_burn
    8: hard_light
    9: soft_light
    10: difference
    11: exclusion
    12: hue
    13: saturation
    14: color
    15: luminosity

  opacity_encoding:
    0: opaque
    1: fixed16
    2: float32
    3: float64

  color_space:
    0: srgb
    1: extended_srgb
    2: display_p3

  color_encoding:
    0: uint8
    1: uint8_opaque
    2: fixed16
    3: float32
    4: float64

types:
  rectangular_mesh:
    seq:
      - id: width
        type: u1
        valid:
          min: 2
          max: 255
      - id: height
        type: u1
        valid:
          min: 2
          max: 255
      - id: coord_encoding
        type: b2
        enum: coord_encoding
        valid:
          any-of:
            - coord_encoding::fixed16
            - coord_encoding::float32
            - coord_encoding::float64
        doc: Bits 6-7 of flags.
      - id: has_background_color
        type: b1
        doc: Bit 5 of flags.
      - id: has_fallback_color
        type: b1
        doc: Bit 4 of flags.
      - id: smooth_colors
        type: b1
        doc: Bit 3 of flags.
      - id: color_space
        type: b3
        enum: mesh_color_space
        valid:
          any-of:
            - mesh_color_space::linear
            - mesh_color_space::lab
            - mesh_color_space::xy_y
            - mesh_color_space::oklab
        doc: Bits 0-2 of flags.
      - id: opacity_encoding
        type: b4
        enum: opacity_encoding
        valid:
          any-of:
            - opacity_encoding::opaque
            - opacity_encoding::fixed16
            - opacity_encoding::float32
            - opacity_encoding::float64
        doc: Bits 4-7 of the blend byte.
      - id: blend_mode
        type: b4
        enum: blend_mode
        doc: |
          Bits 0-3 of the blend byte. How the mesh goes onto what is under it,
          as defined in https://www.w3.org/TR/compositing-1/#blending.
      - id: opacity
        type:
          switch-on: opacity_encoding
          cases:
            'opacity_encoding::fixed16': fixed16
            'opacity_encoding::float32': f4
            'opacity_encoding::float64': f8
        if: opacity_encoding != opacity_encoding::opaque
        doc: From 0 to 1. A mesh without it has an opacity of 1.
      - id: control_point_presence
        type: u1
        repeat: expr
        repeat-expr: (num_vertices + 1) / 2
        doc: |
          Nibble-packed 4-bit control point masks (bit 0 north, bit 1 east,
          bit 2 south, bit 3 west). Vertex 2i is in the low nibble, vertex
          2i+1 in the high nibble.
      - id: vertices
        type: >-
          vertex(
            coord_encoding,
            _index % 2 == 0
              ? (control_point_presence[_index / 2] & 0x0f)
              : ((control_point_presence[_index / 2] >> 4) & 0x0f)
          )
        repeat: expr
        repeat-expr: num_vertices
      - id: num_palette
        type:
          switch-on: num_vertices <= 255
          cases:
            true: u1
            false: u2
        valid:
          max: num_vertices
      - id: palette
        type: color
        repeat: expr
        repeat-expr: num_palette
      - id: color_indices
        type:
          switch-on: num_palette <= 255
          cases:
            true: u1
            false: u2
        repeat: expr
        repeat-expr: num_vertices
        valid:
          max: num_palette
        doc: 0 for no color; i for palette[i - 1].
      - id: fallback_color
        type: color
        if: has_fallback_color
      - id: background_color
        type: color
        if: has_background_color
    instances:
      num_vertices:
        value: width * height

  vertex:
    params:
      - id: encoding
        type: u1
        enum: coord_encoding
      - id: presence_mask
        type: u1
    seq:
      - id: position
        type: point(encoding)
      - id: north
        type: point(encoding)
        if: (presence_mask & 0x01) != 0
      - id: east
        type: point(encoding)
        if: (presence_mask & 0x02) != 0
      - id: south
        type: point(encoding)
        if: (presence_mask & 0x04) != 0
      - id: west
        type: point(encoding)
        if: (presence_mask & 0x08) != 0

  point:
    params:
      - id: encoding
        type: u1
        enum: coord_encoding
    seq:
      - id: x
        type:
          switch-on: encoding
          cases:
            'coord_encoding::fixed16': fixed16
            'coord_encoding::float32': f4
            'coord_encoding::float64': f8
      - id: y
        type:
          switch-on: encoding
          cases:
            'coord_encoding::fixed16': fixed16
            'coord_encoding::float32': f4
            'coord_encoding::float64': f8

  fixed16:
    seq:
      - id: raw
        type: s2
    instances:
      value:
        value: raw / 10000.0

  color:
    seq:
      - id: encoding
        type: b5
        enum: color_encoding
        valid:
          any-of:
            - color_encoding::uint8
            - color_encoding::uint8_opaque
            - color_encoding::fixed16
            - color_encoding::float32
            - color_encoding::float64
        doc: Bits 3-7 of color header.
      - id: color_space
        type: b3
        enum: color_space
        valid:
          any-of:
            - color_space::srgb
            - color_space::extended_srgb
            - color_space::display_p3
        doc: Bits 0-2 of color header.
      - id: value
        type:
          switch-on: encoding
          cases:
            'color_encoding::uint8': rgba_uint8
            'color_encoding::uint8_opaque': rgb_uint8
            'color_encoding::fixed16': rgba_fixed16
            'color_encoding::float32': rgba_float32
            'color_encoding::float64': rgba_float64

  rgba_uint8:
    seq:
      - id: red_raw
        type: u1
      - id: green_raw
        type: u1
      - id: blue_raw
        type: u1
      - id: alpha_raw
        type: u1
    instances:
      red:
        value: red_raw / 255.0
      green:
        value: green_raw / 255.0
      blue:
        value: blue_raw / 255.0
      alpha:
        value: alpha_raw / 255.0

  rgb_uint8:
    seq:
      - id: red_raw
        type: u1
      - id: green_raw
        type: u1
      - id: blue_raw
        type: u1
    instances:
      red:
        value: red_raw / 255.0
      green:
        value: green_raw / 255.0
      blue:
        value: blue_raw / 255.0
      alpha:
        value: 1.0

  rgba_fixed16:
    seq:
      - id: red
        type: fixed16
      - id: green
        type: fixed16
      - id: blue
        type: fixed16
      - id: alpha
        type: fixed16

  rgba_float32:
    seq:
      - id: red
        type: f4
      - id: green
        type: f4
      - id: blue
        type: f4
      - id: alpha
        type: f4

  rgba_float64:
    seq:
      - id: red
        type: f8
      - id: green
        type: f8
      - id: blue
        type: f8
      - id: alpha
        type: f8
