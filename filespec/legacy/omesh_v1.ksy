meta:
  id: omesh_v1
  title: O'Mesh Binary Format v1 (legacy)
  ks-version: '0.10'
  endian: be
  bit-endian: be

doc: |
  Legacy binary format v1 for O'Mesh  mesh gradients.

  Vertices are listed row by row, from the top-left corner.

seq:
  - id: spec_version
    type: u1
    valid: 1
  - id: mesh
    type: rectangular_mesh

enums:
  mesh_color_space:
    0: linear
    1: lab
    2: xy_y
    3: oklab

  color_space:
    0: srgb
    1: extended_srgb
    2: display_p3

types:
  rectangular_mesh:
    seq:
      - id: width
        type: b4
        valid:
          min: 2
          max: 15
        doc: High nibble (bits 4-7).
      - id: height
        type: b4
        valid:
          min: 2
          max: 15
        doc: Low nibble (bits 0-3).
      - id: vertices
        type: vertex
        repeat: expr
        repeat-expr: num_vertices
      - id: colors
        type: color_dict(num_vertices)
      - id: color_space
        type: b3
        enum: mesh_color_space
        valid:
          any-of:
            - mesh_color_space::linear
            - mesh_color_space::lab
            - mesh_color_space::xy_y
            - mesh_color_space::oklab
        doc: Bits 5-7 of metadata byte.
      - id: smooth_colors
        type: b1
        doc: Bit 4 of metadata byte.
      - id: has_fallback_color
        type: b1
        doc: Bit 3 of metadata byte.
      - id: has_background_color
        type: b1
        doc: Bit 2 of metadata byte.
      - id: reserved
        type: b2
        doc: Bits 0-1 of metadata byte (unused, written as 0).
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
    seq:
      - id: x
        type: f8
      - id: y
        type: f8
      - id: reserved
        type: b4
        doc: Bits 4-7 of control point presence byte (unused, written as 0).
      - id: has_west
        type: b1
        doc: Bit 3 of control point presence byte.
      - id: has_south
        type: b1
        doc: Bit 2 of control point presence byte.
      - id: has_east
        type: b1
        doc: Bit 1 of control point presence byte.
      - id: has_north
        type: b1
        doc: Bit 0 of control point presence byte.
      - id: north
        type: plain_vertex
        if: has_north
      - id: east
        type: plain_vertex
        if: has_east
      - id: south
        type: plain_vertex
        if: has_south
      - id: west
        type: plain_vertex
        if: has_west

  plain_vertex:
    seq:
      - id: x
        type: f8
      - id: y
        type: f8

  color_dict:
    params:
      - id: num_color_indices
        type: u4
    seq:
      - id: num_palette
        type: u1
      - id: palette
        type: color
        repeat: expr
        repeat-expr: num_palette
      - id: color_indices
        type: u1
        repeat: expr
        repeat-expr: num_color_indices
        valid:
          max: num_palette
        doc: 0 for no color; i for palette[i - 1].

  color:
    seq:
      - id: reserved
        type: b5
        doc: Bits 3-7 of color header (unused, written as 0).
      - id: color_space
        type: b3
        enum: color_space
        valid:
          any-of:
            - color_space::srgb
            - color_space::extended_srgb
            - color_space::display_p3
        doc: |
          Bits 0-2 of color header. An extended_srgb color decodes as sRGB in
          v1.
      - id: value
        type:
          switch-on: color_space
          cases:
            'color_space::srgb': rgba_uint8
            'color_space::extended_srgb': rgba_uint8
            'color_space::display_p3': rgba_float64

  rgba_uint8:
    doc: Each channel is n / 255, clamped to 0..255 when encoding.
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
