# O'Mesh Formal Specification

Draft, 2 January 2027

## Abstract

O'Mesh draws mesh gradients: smooth pictures made from a grid of colored
points. This specification defines how an implementation draws one mesh or
several meshes, how it adds scatter and film grain, and how it reads and writes
a hash, which is the text form of the meshes. Two implementations that follow
this specification draw the same picture from the same meshes, and each one
reads the hashes of the other.

## Status of This Document

This document is a draft. It is not a W3C document, and no standards body
reviewed or endorsed it. It follows the editorial conventions of W3C
specifications.

A test suite accompanies this specification. Section 17 describes it.

## 1. Introduction

This section is non-normative.

An implementation draws a list of meshes into a rect. Section 4 gives the whole
pipeline, and sections 5 to 15 define each stage. Section 16 defines the public
interface, and section 17 describes the test suite.

Some rules of this specification differ from what an implementer expects from
common practice. Appendix A lists them.

## 2. Conformance

As well as sections marked as non-normative, all notes and examples in this
specification are non-normative. Everything else in this specification is
normative.

The key words MUST, MUST NOT, and MAY in this document are to be interpreted as
described in BCP 14 [RFC2119] [RFC8174] when, and only when, they appear in all
capitals, as shown here.

This specification defines conformance for one class of product, the
implementation. An implementation has a decoder if it reads hashes, and an
encoder if it writes them.

A conforming implementation satisfies every requirement of this specification
that applies to it. The requirements take these forms:

- A sentence with a key word is a requirement.
- A sentence that describes what an implementation, the mesh shader, a decoder,
  or an encoder does is a requirement on the result. An implementation MUST
  give the same pixels and the same data. It MAY get them in any way.

Two pictures are the same when they differ by no more than the limits of the
test suite (section 17).

## 3. Terms and definitions

For the purposes of this specification, the following terms and abbreviated
terms apply.

- implementation: software that draws O'Mesh gradients, or reads or writes
  their hashes, as this specification defines.
- decoder: the part of an implementation that reads a hash.
- encoder: the part of an implementation that writes a hash.
- page: what is painted behind the gradient.
- stack: all the meshes of a gradient together.
- logical pixel: the unit of layout.
- physical pixel: a pixel of the output.
- device pixel ratio (`dpr`): the number of physical pixels per logical pixel.
- premultiplied color: the color `(r * a, g * a, b * a, a)`.
- `lerp`: the function `lerp(a, b, t) = a + (b - a) * t`.
- 8-bit step: the value `1 / 255`.
- check value: a number that this specification gives so that a unit test can
  compare a formula with it.
- CPU: central processing unit.
- GPU: graphics processing unit.
- CRC: cyclic redundancy check.

## 4. The whole pipeline

To draw a list of meshes, given the list and a rect of logical size `w` x `h`,
an implementation performs these steps:

1. For each mesh, compute the vertex colors (section 6), their conversion to
   the interpolation space (section 7), and the color slopes (section 8).
2. For each mesh, compute the control points (section 9) and the tessellation
   (section 10).
3. For each mesh, from first to last, draw its patches into a layer of its own
   with the mesh shader (section 11). Then blend the layer onto what is under it
   (sections 12 and 13).
4. If the grain is active, apply scatter and film grain to the finished picture
   (section 14).

An implementation MAY keep the results of steps 1 and 2 while their inputs do
not change.

There is no color management for vertex colors. The mesh shader works on
gamma-encoded components, and the implementation stores the output of the
shader as it is. The render target MUST be a plain 8-bit RGBA format with
premultiplied alpha. It MUST NOT be a format that encodes or decodes sRGB.

## 5. Data model

### 5.1 Mesh

| Field | Type | Default |
|---|---|---|
| `width`, `height` | number of vertices in each dimension | required |
| `vertices` | list of vertex | required |
| `colors` | list of color or null | required |
| `fallbackColor` | color or null | null |
| `backgroundColor` | color or null | null |
| `colorSpace` | color space | `oklab` |
| `smoothColors` | bool | true |
| `blendMode` | blend mode | `normal` |
| `opacity` | number | 1 |

The lists hold vertices and colors row by row from the top left. The vertex at
column `col` and row `row` has index `row * width + col`.

A mesh has these limits:

- `width` and `height` are from 2 to 40.
- `vertices` and `colors` each have at least `width * height` elements.
- `opacity` is from 0 to 1.

An implementation MUST refuse a mesh outside these limits or leave it out, and
its documentation MUST say which of the two it does.

Elements past `width * height` are allowed. An implementation never draws
them, and hashes drop them. They count for equality (section 5.7).

`fallbackColor` replaces a missing color on a corner of the mesh (section 6).
`backgroundColor` fills the rect under the patches (section 12).

### 5.2 Vertex

`x` and `y` are normalized: 0 to 1 covers the painted rect, with (0, 0) at the
top left. Values outside 0 to 1 are allowed.

A bezier vertex also has `north`, `east`, `south` and `west` control points.
Each one is a point or null. They are absolute normalized positions, not offsets
from the vertex.

### 5.3 Colors

A color has `r`, `g`, `b`, `a` as 64-bit floats, not premultiplied, and a color
space tag: `sRGB`, `extendedSRGB` or `displayP3`.

For vertex colors and `fallbackColor`, an implementation MUST draw the
components as they are, whatever the tag is.

Example: A vertex with the Display P3 color `(0.2, 0.8, 0.3)` draws the same
bytes as a vertex with the sRGB color `(0.2, 0.8, 0.3)`.

For `backgroundColor`, the tag counts. On an sRGB target, these rules apply:

- The implementation converts a Display P3 background to extended sRGB with the
  steps below. It uses an `sRGB` or `extendedSRGB` background as it is.
- The implementation then premultiplies the color and cuts each premultiplied
  channel to 0..1. An implementation MUST cut after it premultiplies, not
  before, because a see-through color with a channel above 1 keeps that extra
  brightness.

To convert a color from Display P3 to extended sRGB, given its channels, an
implementation performs these steps:

1. Decode each channel `v` to linear. With `m = |v|`, the result is
   `m <= 0.04045 ? m / 12.92 : ((m + 0.055) / 1.055) ^ 2.4`, with the sign of
   `v`.
2. Multiply by this matrix, given row by row:
   `1.2249401 -0.2249402 0`, `-0.0420569 1.0420571 0`,
   `-0.0196376 -0.0786507 1.0982884`.
3. Encode each channel. With `m = |v|`, the result is
   `m <= 0.0031308 ? m * 12.92 : 1.055 * m ^ (1 / 2.4) - 0.055`, with the sign
   of `v`.

These are the check values, as premultiplied bytes `(r, g, b, a)`:

| Background | Stored |
|---|---|
| Display P3 `(0.2, 0.8, 0.3)`, alpha 1 | `(0, 208, 50, 255)` |
| Display P3 `(1, 0, 0)`, alpha 0.5 | `(139, 0, 0, 128)` |
| `extendedSRGB` `(1.5, -0.2, 0.3)`, alpha 0.5 | `(191, 0, 38, 128)` |

The tag also matters for lerp (section 5.6) and for hashes (section 15).

### 5.4 Color spaces and blend modes

A mesh has one of these color spaces, in index order: `linear` 0, `lab` 1,
`xyY` 2, `oklab` 3. Hashes use these indices.

A mesh has one of these blend modes, in index order: `normal` 0, `multiply` 1,
`screen` 2, `overlay` 3, `darken` 4, `lighten` 5, `colorDodge` 6, `colorBurn` 7,
`hardLight` 8, `softLight` 9, `difference` 10, `exclusion` 11, `hue` 12,
`saturation` 13, `color` 14, `luminosity` 15.

### 5.5 Grain

| Field | Default | Meaning |
|---|---|---|
| `amount` | 0.05 | This is the peak of the visible grain, as a fraction of full scale. 0 is off. |
| `scatter` | 12 | This is the largest random offset of a pixel's color lookup on each axis, in logical pixels. 0 is off. |
| `shadows` | 0.6 | This is the grain weight at brightness 0. |
| `midtones` | 1 | This is the grain weight at brightness 0.5. |
| `highlights` | 0.5 | This is the grain weight at brightness 1. |
| `seed` | 0 | This is an integer that picks the pattern. |

Every number is finite and not negative. The grain `none` has `amount` 0 and
`scatter` 0. A grain is active when `amount > 0` or `scatter > 0`. The formulas
of section 14 get `seed % 997`.

There is one grain setting for the whole gradient, never one per mesh. Grain is
not part of a mesh and is not in hashes.

### 5.6 Lerp

The lerp of two meshes `a` and `b` at `t` follows these rules:

- `t <= 0` gives `a`. `t >= 1` gives `b`.
- If `width` or `height` differs, the result is `b` for every `t > 0`.
- `colorSpace` and `smoothColors` come from `b`.
- `blendMode` comes from `a` when `t < 0.5`, and from `b` otherwise.
- `opacity` is `a.opacity + (b.opacity - a.opacity) * t`.
- Vertices lerp as described below. Vertex colors, `fallbackColor` and
  `backgroundColor` lerp as colors.
- An implementation lerps the first `width * height` vertices and colors.

For vertices, `x = a.x * (1 - t) + b.x * t`. The same formula applies to `y` and
to each control point. This table gives the control points of the result:

| `a` | `b` | Result |
|---|---|---|
| plain | any | The result is a plain vertex, and the control points of `b` are dropped. |
| bezier | plain | The result is a bezier vertex without control points. It draws as a plain vertex but is not equal to it (section 5.7). |
| bezier, point missing | bezier | That point is missing. |
| bezier, point present | bezier, point present | The point is lerped. |
| bezier, point present | bezier, point missing | That point is missing. |

The implementation infers a missing point (section 9), so a shape can jump at
the ends of an animation.

Colors lerp by these rules:

- If both colors are null, the result is null.
- If one color is null, the result is the other color with only its alpha
  changed. The alpha is multiplied by `t` (if `a` is null) or by `1 - t` (if `b`
  is null), then cut to 0..1. A vertex color that goes to null therefore fades
  to transparent, and changes to the inferred color at `t = 1`. A vertex color
  that comes from null jumps from the inferred color to transparent on the first
  frame, then fades in. A `fallbackColor` does the same to every vertex whose
  color is inferred from it.
- If both colors are set, the result is the lerp of `r`, `g`, `b`, `a` as stored
  (not premultiplied), each cut to 0..1. When the tags differ, an
  implementation first converts both colors to the wider space. sRGB with
  Display P3 gives Display P3: the sRGB color goes through steps 1 to 3 of
  section 5.3 with this matrix instead: `0.8224622 0.1775380 0`,
  `0.0331942 0.9668058 0`, `0.0170806 0.0723974 0.9105220`. Drawing ignores
  the tag of a vertex color (section 5.3), so the converted numbers are drawn
  as they are. A vertex color or `fallbackColor` that goes from sRGB to
  Display P3 therefore jumps on the first frame, and one that goes from
  Display P3 to sRGB jumps at `t = 1`.
- An implementation MUST treat `extendedSRGB` like `sRGB` here. With a
  Display P3 color, the result is Display P3. Otherwise the result has the tag
  of `a`, or the tag of the one color that is set.

The lerp of two lists of meshes `a` and `b` at `t` follows these rules:

- `t <= 0` gives `a`. `t >= 1` gives `b`.
- The lerp pairs meshes by position and lerps each pair as above.
- The extra meshes of `a` follow, with their opacity multiplied by `1 - t`. The
  extra meshes of `b` follow, with their opacity multiplied by `t`. Nothing else
  in the extra meshes changes.

The lerp of two grains `a` and `b` at `t` follows these rules:

- If both ends are null, the result is null.
- Otherwise, the lerp first replaces some ends. If an end is null, or if it is
  not active while the other end is active, the lerp replaces it with the other
  end with `amount` and `scatter` set to 0.
- `amount`, `scatter` and the three weights lerp, and the lerp cuts them to 0 or
  more.
- `seed` is the seed of the first end for `t < 0.5`. Otherwise it is the seed of
  the second end.
- The lerp does not cut `t` to 0..1.

### 5.7 Equality

Two meshes are equal when every field is equal. The lists are compared in full,
element by element. Two colors are equal when their components and tags are
equal. A bezier vertex without control points is not equal to a plain vertex at
the same place, though both draw the same. A hash writes both as a plain vertex
(section 15.4), so a mesh with such a bezier vertex is not equal to the mesh
that its hash gives. A hash also rounds the opacity of a mesh (section 15.3), so
the opacity can differ too.

To compare colors, an implementation MUST compare numbers and tags, and nothing
else.

Equality decides whether an animation restarts (section 16). Two equal meshes
can have different hashes on different implementations. An implementation MUST
NOT compare hashes to compare meshes.

## 6. Vertex colors

The vertex with index `i` is at `col = i % width`, `row = floor(i / width)`. It
gets its color in one of two ways:

- If `colors[i]` is set, it is the color.
- Otherwise, an implementation takes the four corner colors, at the
  indices `0`, `width - 1`, `width * (height - 1)` and `width * height - 1`. If
  a corner has no color, it uses `fallbackColor`. If that is null too, the
  corner uses transparent black. Then it mixes the
  corner colors:

```
top    = mix(topLeft, topRight, col / (width - 1))
bottom = mix(bottomLeft, bottomRight, col / (width - 1))
color  = mix(top, bottom, row / (height - 1))
```

If `t <= 0`, `mix` returns the first color. If `t >= 1`, it returns the second
color. Otherwise, it lerps `r`, `g`, `b`, `a` as stored. The components are not
premultiplied, so a transparent black corner darkens the inferred colors next to
it.

`smoothColors` is a setting of the whole mesh. An implementation
smooths vertices with an inferred color like the others.

## 7. Color conversion

Each vertex color becomes four 32-bit floats: three components in the
interpolation space, then the alpha. An implementation does the math
in 64-bit floats and rounds the results to 32 bits.

In this section, `(r, g, b, a)` is the vertex color, and `pr, pg, pb` are
`r * a, g * a, b * a`.

In the linear space, the result is `(pr, pg, pb, a)`. The name means linear
interpolation. The values are gamma-encoded.

In the lab space, the premultiplied, gamma-encoded components go into the XYZ
matrix as if they were linear light. A standard CIELAB conversion does not
match.

```
X = 0.4124564 pr + 0.3575761 pg + 0.1804375 pb
Y = 0.2126729 pr + 0.7151522 pg + 0.0721750 pb
Z = 0.0193339 pr + 0.1191920 pg + 0.9503041 pb

d    = 6 / 29
f(t) = t > d^3 ? t^(1/3) : t / (3 d^2) + 4 / 29

fx = f(X / 0.950489)   fy = f(Y)   fz = f(Z / 0.825188)
result = (116 fy - 16, 500 (fx - fy), 200 (fy - fz), a)
```

The Z value of the white, 0.825188, is not the one of D65. The shader uses the
same number, so it cancels out at the vertices, but not between them. An
implementation MUST copy this number.

The xyY space uses the same `X`, `Y`, `Z` from the premultiplied components.
Then the result is:

```
sum = X + Y + Z
result = sum == 0 ? (0.3127, 0.3290, Y, a) : (X / sum, Y / sum, Y, a)
```

Black and fully transparent colors get the chromaticity of D65 white. A color
that is one 8-bit step from black keeps its own chromaticity at full strength.

Example: The color halfway from white to `#000001` is `(106, 106, 255)`, and the
color halfway from white to `#000000` is `(126, 126, 126)`.

In the oklab space, an implementation interpolates the colors as the
non-linear cone responses `(l', m', s')`, not as `(L, a, b)`. With smooth
colors, the two do not give the same result.

```
a <= 0: result = (0, 0, 0, a)

lin(v) = |v| <= 0.04045 ? |v| / 12.92 : ((|v| + 0.055) / 1.055)^2.4,
         with the sign of v
R, G, B = lin(r), lin(g), lin(b)          // not premultiplied

l = 0.4122214708 R + 0.5363325363 G + 0.0514459929 B
m = 0.2119034982 R + 0.6806995451 G + 0.1073969566 B
s = 0.0883024619 R + 0.2817188376 G + 0.6299787005 B

result = (cbrt(l) a, cbrt(m) a, cbrt(s) a, a)
```

`cbrt` keeps the sign. The premultiplication happens after the conversion, on
the cone responses.

These are the check values, as 32-bit floats:

| Color | Space | Result |
|---|---|---|
| `0xffa52b68` (a, r, g, b) | linear | 0.6470588, 0.1686275, 0.4078431, 1 |
| | lab | 60.57298, 44.87650, -27.68523, 1 |
| | xyY | 0.3615117, 0.2594650, 0.2876422, 1 |
| | oklab | 0.5595379, 0.4806509, 0.5029684, 1 |
| `0x804693a9` | linear | 0.1377932, 0.2893656, 0.3326721, 0.5019608 |
| | lab | 58.06134, -12.08324, -23.04660, 0.5019608 |
| | xyY | 0.2642231, 0.3121023, 0.2602559, 0.5019608 |
| | oklab | 0.2945939, 0.3179751, 0.3495026, 0.5019608 |

## 8. Color slopes

An implementation needs this step only when `smoothColors` is true. The input is
the converted colors of section 7, as 32-bit floats. The output is two grids of
four 32-bit floats per vertex. `dx` is the slope along the row, and `dy` is the
slope along the column.

The slope is computed for each of the four channels, and alpha is one of them:

```
slope(before, current, after):
  p = current - before
  q = after - current
  if p * q <= 0: return 0
  s = (p + q) / 2
  return sign(s) * min(|s|, 3 * min(|p|, |q|))
```

- `dx` uses the left and right neighbors. It is 0 in the first and last column.
- `dy` uses the neighbors above and below. It is 0 in the first and last row.

Slopes are per patch, not per pixel or per normalized unit. The distance between
two vertices counts as 1, whatever that distance is on screen.

These are the check values for one channel of a 4 x 3 grid:

```
colors  0    0.1  0.5  0.6     dx  0  0.25   0.25  0     dy  0    0  0  0
        0.2  0.3  0.35 0.9         0  0.075  0.15  0         0.2  0  0  0.2
        0.4  0.2  0.4  1.0         0  0      0.4   0         0    0  0  0
```

## 9. Control points

Each vertex gets four control points: `north`, `east`, `south` and `west`. If a
control point is explicit, an implementation uses it as is. If a control point
is missing, an implementation infers it.

An implementation infers control points in the coordinates of the mesh, before
it places the mesh in the painted rect. So an inferred control point is at the
same place of the mesh in a rect of any size. The math is in 64-bit floats.

The neighbors of vertex `i` are north `i - width`, east `i + 1`, south
`i + width` and west `i - 1`, when they are in the same row or column of the
mesh. A neighbor is always a vertex, never one of its control points.

Vertex `i` has no west neighbor when `i % width` is 0. An implementation uses
only the first `width * height` vertices.

Note: In some languages, `-1 % width` is `-1`. A test for the west edge that
uses `(i - 1) % width` then fails for vertex 0.

A vertex is on two lines of the mesh, its row and its column. An implementation
infers the control points of each line on its own:

- Along the row, `previous` is the west neighbor and `next` is the east
  neighbor. The result is `west` and `east`. The row is a border line when the
  vertex is in the first row or in the last row.
- Along the column, `previous` is the north neighbor and `next` is the south
  neighbor. The result is `north` and `south`. The column is a border line when
  the vertex is in the first column or in the last column.

With `p` the vertex, `cpPrevious` is the control point towards `previous` and
`cpNext` is the control point towards `next`:

- If there is no `previous`, `cpPrevious` is `p`. If there is no `next`,
  `cpNext` is `p`.
- If there is only one neighbor `n`, the control point towards it is
  `p + (n - p) / 3`.
- If there are two neighbors, the control points are:

```
smooth(x)   = t * t * (3 - 2 * t), with t = x limited to 0..1
reach(a, b) = 2 * max(0, a, b)

in     = p - previous
out    = next - p
inLen  = length(in)
outLen = length(out)

bis = (0, 0)
if inLen > 0:  bis = bis + in / inLen
if outLen > 0: bis = bis + out / outLen
bisLen = length(bis)

tan = (0, 0)
if bisLen > 0: tan = bis * smooth(bisLen / 0.15) / bisLen

toPrevious = -inLen / 3
toNext     = outLen / 3

shorter = min(inLen, outLen)
longer  = max(inLen, outLen)
onBis   = 0
if longer > 0: onBis = smooth(shorter / (longer * 0.15))

if the line is a border line and onBis > 0:
  tan.x = hold(tan.x, previous.x, p.x, next.x)
  tan.y = hold(tan.y, previous.y, p.y, next.y)

cpPrevious = p + tan * toPrevious * onBis - in * (1 - onBis) / 3
cpNext     = p + tan * toNext * onBis + out * (1 - onBis) / 3
```

`hold` works on one axis. Its arguments are that axis of `tan`, of `previous`,
of `p` and of `next`:

```
hold(tan, previous, p, next):
  if tan > 0:
    return min(tan,
               (reach(p, next) - p) / toNext,
               (1 - reach(1 - p, 1 - previous) - p) / toPrevious)
  if tan < 0:
    return max(tan,
               (reach(p, previous) - p) / toPrevious,
               (1 - reach(1 - p, 1 - next) - p) / toNext)
  return tan
```

When `onBis` is above 0, `inLen` and `outLen` are both above 0, so `hold` never
divides by 0.

Note: `bis` is the bisector of the angle that the line makes at the vertex. The
two control points are on one straight line through the vertex, each a third of
the length of its own edge away, so the line has no kink at the vertex. Where
the line turns back on itself, `bis` gets short and the control points come
closer to the vertex. When one edge is much shorter than the other, the control
points turn towards their own neighbors. On a border line, `hold` keeps a
control point from going deeper into the area from 0 to 1 than twice the depth
of the deeper end of its edge. So an edge with both ends on a side of that area,
or beyond it, leaves no part of the rect bare. A control point does not jump
when a vertex moves.

After this step, an implementation places every vertex and every control point,
explicit or inferred, in the painted rect: `px = x * w + left`,
`py = y * h + top`. The result is the vertices mesh. It is in logical pixels.

The texture mesh is a regular grid of the same `width` and `height`. It has
plain vertices at `x = col / (width - 1)`, `y = row / (height - 1)`. It gets its
control points in the same way, and it is placed in the rect `(0, 0, w, h)`. Its
origin is always 0, wherever the painted rect is.

The check values below are for a 3 x 3 mesh in the rect `(0, 0, 200, 100)`. Its
vertices are `(0, 0) (0.5, 0) (1, 0)`, `(0, 0.5) (0.4, 0.6) (1, 0.5)`,
`(0, 1) (0.5, 1) (1, 1)`, and the middle one has `east = (0.7, 0.7)`:

| Vertex | p | north | east | south | west |
|---|---|---|---|---|---|
| 0 | 0, 0 | 0, 0 | 33.33, 0 | 0, 16.67 | 0, 0 |
| 1 | 100, 0 | 100, 0 | 133.33, 0 | 93.33, 20 | 66.67, 0 |
| 4 | 80, 60 | 78.38, 39.74 | 140, 70 | 81.10, 73.73 | 52.53, 59.45 |

The check values below are for a 4 x 3 mesh in the rect with `left = 10`,
`top = 20`, `w = 300` and `h = 150`. Its vertices are
`(0, 0) (0.3, 0) (0.7, 0.2) (1, 0)`, `(0, 0.5) (0.6, 0.4) (0.62, 0.45) (1, 0.5)`,
`(0, 1) (0.5, 1.1) (0.2, 1) (1, 1)`. In the row of vertex 5 one edge is much
shorter than the other. The row of vertex 9 turns back on itself. `hold` changes
the row of vertex 10:

| Vertex | p | north | east | south | west |
|---|---|---|---|---|---|
| 1 | 100, 20 | 100, 20 | 143.53, 25.14 | 130, 40 | 70.80, 16.55 |
| 5 | 190, 80 | 177.59, 55.78 | 193.71, 81.75 | 207.55, 114.25 | 134.43, 72.38 |
| 6 | 196, 87.5 | 208.14, 75.86 | 226.35, 99.15 | 163.99, 118.18 | 191.77, 85.84 |
| 9 | 160, 185 | 170, 150 | 167.48, 170.91 | 160, 185 | 147.94, 207.72 |
| 10 | 70, 170 | 112, 142.5 | 82.81, 170 | 70, 170 | 64.93, 170 |

## 10. Tessellation

`tessellation` is the number of cells along each side of a patch. The default is
12. A value below 1 is an error. An implementation draws a value above 30 as 30.

A mesh has `(width - 1) * (height - 1)` patches. The patch at column `x` and row
`y` has the index `y * (width - 1) + x`. Its corners are `tl = (x, y)`,
`tr = (x + 1, y)`, `bl = (x, y + 1)`, `br = (x + 1, y + 1)`. Everything that
lists corners uses the order `tl, tr, bl, br`.

This is the formula for the point of a patch at `(u, v)`:

```
cubic(p0, p1, p2, p3, t) = (1-t)^3 p0 + 3 (1-t)^2 t p1 + 3 (1-t) t^2 p2 + t^3 p3

top    = cubic(tl.p, tl.east, tr.west, tr.p, u)
bottom = cubic(bl.p, bl.east, br.west, br.p, u)
left   = cubic(tl.p, tl.south, bl.north, bl.p, v)
right  = cubic(tr.p, tr.south, br.north, br.p, v)

leftBow  = left - lerp(tl.p, bl.p, v)
rightBow = right - lerp(tr.p, br.p, v)

point = lerp(top, bottom, v) + lerp(leftBow, rightBow, u)
```

Note: This surface is a Coons patch. It fills the four curved edges of the
patch, and it treats rows and columns alike.

With tessellation `t` and `side = t + 1`, a patch is a grid of `side * side`
points. The point at grid column `col` and row `row` is at `u = col / t`,
`v = row / t`, and has the index `row * side + col`. An implementation
does the math in 64-bit floats and stores the points as 32-bit
floats.

Each cell is two triangles. The cells go row by row. With
`a = row * side + col`, the triangles of a cell are:

```
a, a + 1, a + side + 1
a, a + side, a + side + 1
```

Both triangles share the diagonal from the top left to the bottom right of the
cell. The other diagonal gives other pixels in a distorted cell.

Each grid point has two attributes:

- The position is the point of the vertices mesh. An implementation draws the
  grid point there.
- The texture position is the same point of the texture mesh. The mesh shader
  gets this position.

The lines of the texture mesh are straight and its control points are a third
of the way along them, so the patch formula gives evenly spaced points. For the
patch at column `x` and row `y`, the texture position at `(u, v)` is
`((x + u) / (width - 1) * w, (y + v) / (height - 1) * h)`. The points change
only with `width`, `height`, the size of the rect and the tessellation, so an
implementation MAY cache them.

An implementation draws patches from the last index to the first. So where a
mesh folds over itself, the patch nearer the top left is on top. Inside a patch,
an implementation draws triangles in index order, so a later cell is on top.
There is no culling, so both sides of a triangle are drawn. Nothing else is done
for folded meshes. See-through triangles that overlap blend with each other, in
the same patch or in two.

A triangle covers a physical pixel when the center of the pixel is inside the
triangle. Patches share their edge points, so they meet without gaps and without
overlap. An implementation MAY antialias the outer edges of the mesh.

Note: The reference pictures of the test suite have no antialiased edges.

An implementation does not need the texture position grid to test this step. As
check values, patch 0 of the mesh of section 9 has these points with `t = 2`:
`(0, 0) (50, 0) (100, 0)`, `(0, 25) (43.30, 27.97) (86.89, 29.90)`,
`(0, 50) (39.70, 56.04) (80, 60)`.

## 11. The mesh shader

The mesh shader is the program that gives the color of each physical pixel of a
patch. This section defines its inputs and its steps.

### 11.1 Inputs

Each patch has one set of inputs:

| Input | Value |
|---|---|
| `size` | These are `w` and `h` in logical pixels. |
| `uv00` | This is the texture mesh position of `tl`, normalized: `col / (width - 1)`, `row / (height - 1)`. |
| `uv11` | This is the same for `br`. |
| `c00`, `c01`, `c10`, `c11` | These are the converted colors of `tl`, `tr`, `bl`, `br` (section 7). |
| color space | This is the color space of the mesh. |
| dither | This is on or off. |
| smooth colors | This is on or off. |
| `dx00`, `dx01`, `dx10`, `dx11` | These are the `dx` slopes of the four corners (section 8). |
| `dy00`, `dy01`, `dy10`, `dy11` | These are the `dy` slopes of the four corners (section 8). |

The first digit of a corner is its row and the second digit is its column, so
`01` is `tr` and `10` is `bl`. The shader needs the slopes only with smooth
colors.

### 11.2 Position

`pos` is the texture position of the pixel, interpolated over the triangle, in
logical pixels, with the origin at the top left of the rect. It is not the
position of the physical pixel on the target. The interpolation is linear, and
there is no perspective.

An implementation MUST compute the color for each physical pixel.

### 11.3 Color

```
uv = pos / size
t  = (uv - uv00) / (uv11 - uv00)    // position inside the patch
```

`t` stays inside 0..1 by construction, so an implementation MAY clamp it and no
pixel changes.

When the colors are not smooth, the shader makes a bilinear mix of the four
corner colors, along `t.x` first, then along `t.y`. Then it converts the result
to sRGB.

When the colors are smooth, the shader computes a Coons patch over four cubic
Hermite edges.

```
hermite(p0, m0, p1, m1, t) = (2t^3 - 3t^2 + 1) p0 + (t^3 - 2t^2 + t) m0
                           + (-2t^3 + 3t^2) p1 + (t^3 - t^2) m1

top    = hermite(c00, dx00, c01, dx01, t.x)
bottom = hermite(c10, dx10, c11, dx11, t.x)
left   = hermite(c00, dy00, c10, dy10, t.y)
right  = hermite(c01, dy01, c11, dy11, t.y)
flat   = bilinear mix of c00, c01, c10, c11 at t

mixed   = mix(top, bottom, t.y) + mix(left, right, t.x) - flat
mixed.a = clamp(mixed.a, 0, 1)
```

Then the shader converts the result to sRGB. It clamps only the alpha, so the
inside of a patch can overshoot the colors of its corners.

The conversion to sRGB starts from the color space of the mesh. The result is
premultiplied and gamma-encoded.

- For `linear`, the shader returns the value as it is.
- For `lab`, the shader applies the inverse of section 7, with `d = 6 / 29`:

```
f2(t) = t > d ? t^3 : 3 d^2 (t - 4 / 29)
X = 0.950489 f2((L + 16) / 116 + A / 500)
Y =          f2((L + 16) / 116)
Z = 0.825188 f2((L + 16) / 116 - B / 200)
rgb = M * (X, Y, Z),   alpha unchanged
```

- For `xyY`, the shader computes `X = Y x / y`, `Z = Y (1 - x - y) / y`, and
  `rgb = M * (X, Y, Z)`. The alpha is unchanged.

This is `M`, row by row:

```
 3.2404542 -1.5371385 -0.4985314
-0.9692660  1.8760108  0.0415560
 0.0556434 -0.2040259  1.0572252
```

There is no gamma step for `lab` and `xyY`, as there is none in section 7.

- For `oklab`, the shader does these steps:

```
a = clamp(alpha, 0, 1)
if a < 0.5 / 255: return (0, 0, 0, 0)
lms = (l', m', s') / a
rgb = N * (lms * lms * lms)
srgb(v) = |v| <= 0.0031308 ? 12.92 |v| : 1.055 |v|^(1/2.4) - 0.055,
          with the sign of v
return (srgb(r) a, srgb(g) a, srgb(b) a, a)
```

This is `N`, row by row:

```
 4.0767416621 -3.3077115913  0.2309699292
-1.2684380046  2.6097574011 -0.3413193965
-0.0041960863 -0.7034186147  1.7076147010
```

Note: Many shading languages take a matrix column by column.

### 11.4 Noise functions

All three hash functions use 32-bit float math. In them,
`fract(x) = x - floor(x)`.

```
prepare(p, order):  p = fract(p * (0.1031, 0.1030, 0.0973))
                    p = p + dot(p, p.order + 33.33)

hash22(c):  p = prepare((c.x, c.y, c.x), yzx)          // dither
            fract((p.x + p.y) p.z), fract((p.x + p.z) p.y)
hash33(c):  p = prepare(c, yxz)                        // scatter
            fract((p.x + p.y) p.z), fract((p.x + p.x) p.y), fract((p.y + p.x) p.x)
hash13(c):  p = prepare(c, yxz)                        // film grain
            fract((p.x + p.y) p.z + (p.y + p.z) p.x)

triangular(v):  o = 2 v - 1;  sign(o) * (1 - sqrt(1 - |o|))
```

`hash22` uses the order `yzx`, and the other two use `yxz`.

This table gives the check values for seed 0, so the third input of `hash33` and
`hash13` is 0.5:

| Cell | dither `h.x`, `h.y` | scatter `h.x`, `h.y` | grain hash | grain noise |
|---|---|---|---|---|
| 0, 0 | 0, 0 | 0.431919, 0.273916 | 0.784837 | 0.344007 |
| 1, 0 | 0.496635, 0.835732 | 0.230213, 0.254547 | 0.735954 | 0.273301 |
| 0, 1 | 0.924438, 0.278038 | 0.161591, 0.185410 | 0.072159 | -0.620108 |
| 4, 3 | 0.596191, 0.561523 | 0.261719, 0.660034 | 0.065430 | -0.638255 |
| 7, 3 | 0.641113, 0.798340 | 0.421875, 0.815186 | 0.566406 | 0.068771 |
| 100, 200 | 0.290527, 0.033691 | 0.573242, 0.172363 | 0.751953 | 0.295661 |
| 4095, 0 | 0.981934, 0.425842 | 0.828384, 0.607101 | 0.839355 | 0.433176 |

A cell is `mod(floor(position), 4096)`.

Example: The position `(4100.5, 3.2)` is in cell `4, 3`, and the position
`(-0.5, 0.5)` is in cell `4095, 0`.

Note: No reference picture of the test suite is large enough to test this.

The check values come from the formulas, with every step rounded to 32 bits.
GPUs round differently. The difference is larger in large cells, and a value
near 0 can come out near 1. About one cell in a thousand then has opposite
noise. That conforms, and the limits of the test suite leave room for it.

### 11.5 Dither

With dither, the shader adds it after everything else:

```
h  = hash22(mod(floor(pos), 4096))
d  = h.x - h.y
lo = min(rgb, 0)        // per channel
hi = max(rgb, alpha)    // per channel
rgb = clamp(rgb + d / 255, lo, hi)
```

- `rgb` is premultiplied. The shader does not scale the noise by alpha.
- `d` is one number for the three channels.
- The shader does not dither alpha.
- The pattern has no seed. Every mesh of a gradient has the same pattern at the
  same texture position.
- The background color is not dithered.
- The clamp cuts half of the noise where a channel is at 0 or at alpha. On pure
  black, about one pixel in eight becomes 1. On pure white, about one pixel in
  eight becomes 254.

Dither is on by default.

### 11.6 Precision and ranges

- Dither cells are logical pixels of the texture mesh, because dither uses
  `floor(pos)`. At a `dpr` of 2, a cell is 2 x 2 physical pixels, and in a
  distorted mesh the cells are distorted with the mesh. Scatter and film grain
  are different, because their cells are physical pixels (section 14). At a
  `dpr` that is not a whole number, such as 1.5, pixel centers fall on cell
  borders, and rounding picks the cell.
- The corner colors come in premultiplied. In `oklab`, the shader divides by the
  interpolated alpha. In `lab` and `xyY` it does not.
- In `lab`, in `xyY`, and after an overshoot, a premultiplied channel can be
  above alpha, below 0 or above 1. An implementation MUST NOT clamp to alpha.
  Values are cut to 0..1 when they go to the 8-bit target, before blending.
- The hash functions need 32-bit floats. An implementation MUST NOT compute
  them in a shorter float type.
- The power of a negative number is undefined in shading languages. An
  implementation MUST take the absolute value first, as the formulas do.
- `mod(x, y)` is `x - y floor(x / y)`. A remainder function that rounds toward
  zero differs for negative numbers.

## 12. Drawing one mesh

This section is for a mesh without grain. The layer of a mesh is a transparent
8-bit premultiplied image. It has the size of the rect in physical pixels.

To draw one mesh, given the mesh, its rect and a target, an implementation
performs these steps:

1. Decide where the background goes. It goes inside the layer when any of these
   is true: dither is on, `blendMode` is not `normal`, `opacity < 1`, or the
   mesh draws its own film grain (section 14.3). Otherwise it goes under the
   layer, straight onto the target.
2. If there is a `backgroundColor` and it goes under the layer, fill the rect
   with it on the target.
3. Start the layer.
4. If there is a `backgroundColor` and it goes inside the layer, fill the rect
   with it in the layer.
5. Draw every patch into the layer, with the last index first. Blend each patch
   source-over with premultiplied alpha (`src + dst * (1 - src.a)`).
6. Multiply the layer by `opacity` (all four channels) and blend it onto the
   target with `blendMode` (section 13).

A mesh with an `opacity` of 0 changes nothing, in every blend mode. An
implementation does not draw it, and does not draw its background.

An implementation rounds to 8 bits at two moments:

- It rounds each patch when it blends the patch into the layer.
- It rounds the target when it blends the layer onto the target. It does not
  round the product with `opacity` on its own.

For `normal` with `opacity < 1`, an implementation MAY compute the blend on
bytes. The result MAY differ from the formula of section 13.2 by at most 2 in
8-bit steps. When a channel of the layer is above its alpha (section 11.6) over
a bright target, the sum can pass 255. An implementation MUST cut it to 255.

Note: The reference pictures of the test suite use this form. `S` is the layer,
`D` is the target and `Sa` is the alpha of the layer, all from 0 to 255:

```
k   = round(opacity * 255) + 1
p   = 65535 - Sa * k
q   = (p + (p >> 8)) >> 8
out = (S * k + D * q) >> 8
```

So the place of the background changes the pixels of a see-through mesh. When
the background is under the layer, the implementation rounds the patches before
it blends them onto the background. When the background is inside the layer, the
implementation blends a dithered patch onto the background before the rounding.
That is what lets dither remove bands.

An implementation needs the layer only where drawing straight onto the target
gives other pixels:

- With one mesh, `opacity` 1, no background and nothing under the mesh, an
  implementation MAY draw straight into the target, cut to the rect.
- An opaque mesh with `normal` and `opacity` 1 replaces what is under it,
  whatever its shape.
- If the patches of a mesh cover every pixel of the rect exactly once (no side
  inside the rect, no fold), no patches overlap. Such a mesh needs no layer at
  any `opacity`, when the shader cuts the color to 0..1 and rounds it to 8 bits
  before the product with `opacity`.
- Otherwise, with `opacity < 1` or a blend mode other than `normal`, an
  implementation MUST blend the patches that overlap before the product and the
  blend.

The layer also cuts the mesh to the rect. The implementation does not draw the
parts of the mesh outside the rect. When the rect does not fall on whole
physical pixels, the layer covers the pixels that the rect touches. On those
edge pixels the patches are cut to whole pixels, so patches that reach past the
rect fill a pixel that the rect only touches. A mesh that ends at the rect
follows the pixel center rule. The background rectangle is antialiased, so its
color is multiplied by the part of the pixel that the rect covers.

Note: No reference picture of the test suite has such a rect.

With a `backgroundColor`, the background shows through the transparent parts of
the mesh and in the parts of the rect that the mesh does not cover.

An empty list of meshes draws nothing.

### 12.1 Debug modes

An implementation MAY provide a debug mode, which draws a visual cue for each
mesh. The debug mode is one of these values:

| Value | What it draws |
|---|---|
| `none` | Nothing. This is the default. |
| `dots` | A dot on each tessellated point. |
| `patchEdges` | A line on each edge of each patch. |
| `triangles` | A line on each edge of each triangle of the tessellated mesh. |

A visual cue is inside the pixels of the painted rect. A mesh with an `opacity`
of 0 has no visual cue.

A dot is round, with a radius of 0.8 logical pixels. It is white with the
`difference` blend mode. A point that two patches share gets one dot. Dots that
overlap blend as one shape, so the colors under them change once. An
implementation draws the dots of a mesh last inside the layer of that mesh. With
scatter, it draws the dots after the scatter, so that they stay whole.

A line is one physical pixel wide, at any device pixel ratio. An implementation
draws the lines of every mesh after the finished picture, with the scatter and
the film grain, and the lines of the first mesh first.

With `patchEdges`, a line is white with an alpha of 0.8. The lines are the cubic
curves of section 10. Each row of vertices has one line from its first vertex to
its last vertex, which goes through the `east` and `west` control points. Each
column of vertices has one line from its first vertex to its last vertex, which
goes through the `south` and `north` control points. Two patches that meet share
one edge.

With `triangles`, a line is white with an alpha of 0.6. The tessellated mesh has
`columns = (width - 1) * t + 1` points in a row and `rows = (height - 1) * t + 1`
points in a column, where `t` is the tessellation. A line goes along each row,
along each column, and along each diagonal from the top left to the bottom right
of a cell. An edge that two triangles share is drawn once. So the number of
edges is:

```
(columns - 1) * rows + columns * (rows - 1) + (columns - 1) * (rows - 1)
```

Example: A mesh of 3 x 3 vertices with a tessellation of 2 has 5 x 5 points and
56 edges.

Note: The test suite has no reference picture with a debug mode.

## 13. Drawing several meshes

The implementation draws the meshes from first to last onto the same target,
each one as in section 12. The first mesh is at the bottom. All the meshes use
the same rect, `tessellation` and `dither`.

### 13.1 What a mesh blends with

- Without an active grain, each mesh blends with everything under it. That is
  the meshes before it, and the page. A first mesh with `multiply` multiplies
  the page.
- With an active grain, the implementation draws the meshes into a transparent
  picture of their own, and they blend only with each other. The first mesh has
  nothing under it, so the implementation draws it there with `normal`. After
  scatter and film grain (section 14), the implementation blends the picture
  onto the page with the blend mode of the first mesh.

Both rules apply to one mesh as well as to several.

An implementation that draws into a surface of its own might be unable to reach
the pixels of the page. In that case, the meshes blend only with each other in
both cases above, and the surface goes over the page with source-over. The
documentation of that implementation MUST say so.

If every mesh has an `opacity` of 0, the implementation draws nothing.

### 13.2 Blend formulas

The formulas are those of Compositing and Blending Level 1 [COMPOSITING-1]. `S`
is the pixel of the layer after the product with `opacity`, and `D` is the pixel
of the target. Both are premultiplied, and their alphas are `Sa` and `Da`. These
formulas apply to every mode:

```
alpha = Sa + Da - Sa Da
rgb   = S (1 - Da) + D (1 - Sa) + Sa Da B(Cb, Cs)
Cs = S / Sa,  Cb = D / Da
```

When `Sa` or `Da` is 0, the last term is 0. The implementation cuts the result
to 0..1.

This table gives `B` for the modes that work channel by channel, with `b = Cb`
and `s = Cs`:

| Mode | `B(b, s)` |
|---|---|
| `normal` | `s` |
| `multiply` | `b s` |
| `screen` | `b + s - b s` |
| `overlay` | `hardLight(s, b)`, with the arguments swapped |
| `darken` | `min(b, s)` |
| `lighten` | `max(b, s)` |
| `colorDodge` | `b == 0 ? 0 : s == 1 ? 1 : min(1, b / (1 - s))` |
| `colorBurn` | `b == 1 ? 1 : s == 0 ? 0 : 1 - min(1, (1 - b) / s)` |
| `hardLight` | `s <= 0.5 ? 2 b s : b + (2s - 1) - b (2s - 1)` |
| `softLight` | `s <= 0.5 ? b - (1 - 2s) b (1 - b) : b + (2s - 1)(g(b) - b)` |
| `difference` | `abs(b - s)` |
| `exclusion` | `b + s - 2 b s` |

The table uses `g(b) = b <= 0.25 ? ((16 b - 12) b + 4) b : sqrt(b)`.

In `colorDodge` and `colorBurn`, the test on `b` comes first. A channel above
alpha (section 11.6) gives a `b` above 1, and `colorBurn` then uses the last
formula. So an implementation MUST test for `b == 1`, not for `b >= 1`. On
premultiplied values, that test is `D == Da`.

The modes that work on whole colors use these functions in their `B`:

```
lum(c) = 0.3 c.r + 0.59 c.g + 0.11 c.b
sat(c) = max(c) - min(c)

clipColor(c):
  l = lum(c), n = min(c), x = max(c)       // taken once, before any change
  if n < 0 and l != n: c = l + (c - l) l / (l - n)
  if x > 1 and l != x: c = l + (c - l) (1 - l) / (x - l)

setLum(c, l) = clipColor(c + (l - lum(c)))
setSat(c, s) = max(c) > min(c) ? (c - min(c)) s / (max(c) - min(c)) : (0, 0, 0)
```

Note: The tests on `l` are needed, because rounding can leave a gray color just
outside 0..1, and the division is then 0 / 0.

| Mode | `B(Cb, Cs)` |
|---|---|
| `hue` | `setLum(setSat(Cs, sat(Cb)), lum(Cb))` |
| `saturation` | `setLum(setSat(Cb, sat(Cs)), lum(Cb))` |
| `color` | `setLum(Cs, lum(Cb))` |
| `luminosity` | `setLum(Cb, lum(Cs))` |

An implementation MAY compute these channel-by-channel modes without a division,
directly on premultiplied values. This table gives the full `rgb`:

| Mode | `rgb` |
|---|---|
| `normal` | `S + D (1 - Sa)` |
| `multiply` | `S (1 - Da) + D (1 - Sa) + S D` |
| `screen` | `S + D - S D` |
| `darken` | `S + D - max(S Da, D Sa)` |
| `lighten` | `S + D - min(S Da, D Sa)` |
| `difference` | `S + D - 2 min(S Da, D Sa)` |
| `exclusion` | `S + D - 2 S D` |

Note: Only `normal`, `screen` and `exclusion` fit the fixed blending of a GPU,
and `exclusion` needs separate factors for its alpha. `multiply` fits only when
the target is opaque in every pixel (`Da = 1`), where it is `S D + D (1 - Sa)`.
Over a see-through target, the term `S (1 - Da)` is lost. The other modes need
the target as a texture, or they need framebuffer fetch.

Note: `hue` and `saturation` with an almost gray color are sensitive to their
input. A difference of one 8-bit step in the layer or the target can change the
result by tens of 8-bit steps. `hue`, `saturation`, `color` and `luminosity`
with a channel above alpha are sensitive in the same way.

## 14. Scatter and film grain

Scatter is the `scatter` of the grain, and film grain is its `amount`. This
section applies when the grain is active (section 5.5).

### 14.1 The rule

- Scatter and film grain look like one sheet of glass over the finished picture
  of the stack. They follow the color that the stack has in a pixel, whatever
  meshes, blend modes and opacities made that color.
- With scatter, each physical pixel takes its color from a point of the picture
  that is at most `scatter` logical pixels away on each axis.
- Film grain follows the color after scatter. It keeps the average color, does
  not change alpha, and leaves transparent pixels transparent.
- There is one grain setting for all the meshes. An added mesh does not add
  scatter or film grain.
- Scatter and film grain have one cell per physical pixel, when nothing around
  the gradient scales it.

### 14.2 The formula

To apply scatter and film grain, given the meshes, the rect, the `dpr` and the
grain, an implementation performs these steps:

1. Draw the stack, as section 13.1 says for an active grain, into a transparent
   8-bit premultiplied image.
2. For each physical pixel of the rect, compute the color with the formula
   below.
3. Blend the result onto the page with the blend mode of the first mesh
   (section 13.1), without antialiasing.

```
cell = mod(floor(local * dpr), 4096)
px   = local * scale                          // in image pixels

if scatter > 0:
  h  = hash33(cell, seed + 0.5)
  px = px + (triangular(h.x), triangular(h.y)) * scatter * scale
  px = imageSize - |imageSize - |px||         // per axis
  px = clamp(px, 0.5, imageSize - 0.5)
  if scale.x >= dpr and scale.y >= dpr: px = floor(px) + 0.5

color = sample(px)

if color.a > 0:
  c  = color.rgb / color.a
  lo = min(c, 0)                              // per channel
  hi = max(c, 1)                              // per channel
  y  = dot(clamp(c, 0, 1), (0.2126, 0.7152, 0.0722))
  s  = max(0, amount * response(y))
  n  = triangular(hash13(cell, seed + 0.5))
  c  = c + min(s, min(c - lo, hi - c)) * n
  color.rgb = c * color.a

response(y) = mix(mix(shadows, midtones, smoothstep(0, 0.5, y)),
                  highlights, smoothstep(0.5, 1, y))
smoothstep(e0, e1, x):  t = clamp((x - e0) / (e1 - e0), 0, 1);  t^2 (3 - 2t)

sample(px):
  p = clamp(px, 0.5, imageSize - 0.5) - 0.5
  nearest = floor(p + 0.5)
  if max(|p.x - nearest.x|, |p.y - nearest.y|) < 1 / 256:
    return the image pixel `nearest`
  i = floor(p);  f = p - i
  return the bilinear mix at `f` of the image pixels
         i, i + (1, 0), i + (0, 1), i + (1, 1)
```

- `local` is the position in the rect in logical pixels. It is the center of the
  physical pixel, minus the top left of the rect.
- `seed` is the seed of the grain `% 997`.
- `scale` is the number of image pixels per logical pixel on each axis, and
  `imageSize` is the size of the image in image pixels.
- `hash33`, `hash13` and `triangular` are those of section 11.4.
- A lookup that passes an edge of the image folds back inside, so scatter does
  not repeat the edge pixels in a line along the edge.
- In `sample`, an image pixel outside the image is the nearest pixel inside it.
- `n` is one number for the three channels, from -1 to 1.
- Each channel moves by at most its distance to 0 or 1, so no channel is
  clipped. A channel outside 0..1 keeps its value.
- The implementation rounds the result to 8 bits a second time, without dither.

These rules apply to the image:

- The size of the image is `max(1, floor(w * dpr + 0.001))` x
  `max(1, floor(h * dpr + 0.001))`. The image holds whole pixels only. The
  implementation draws the meshes into it scaled by `dpr`, with the top left of
  the rect at (0, 0), and `scale` is `dpr` on both axes.
- An implementation MAY limit the longest side of the image to 4096. With that
  limit, when `max(w, h) * dpr` is larger than 4096, let
  `fit = 4096 / (max(w, h) * dpr)`. The image is then
  `max(1, floor(w * dpr * fit))` x `max(1, floor(h * dpr * fit))`, and `scale`
  on each axis is the image size divided by the logical size. The cells stay
  one physical pixel.
- The result covers the physical pixels whose center the rect holds.

If the rect or the `dpr` is not finite or is not above 0, the implementation
draws the stack without scatter and without film grain.

An implementation MAY reach the same pixels in another way, such as a second
pass over its own render target.

### 14.3 One mesh without scatter

For a gradient with one mesh and a `scatter` of 0, an implementation MAY get the
film grain from three passes inside the layer of the mesh (section 12), instead
of the image of section 14.2.

Note: For an opaque mesh, the result is within one 8-bit step of the result of
section 14.2 nearly everywhere. The difference, in 8-bit steps, is at most 2 up
to an `amount` of 0.3, and at most 4 at an `amount` of 1. Where the mesh is
see-through and lies over a background color or over another of its own patches,
the three passes take the film grain from the color of the patch. A channel at 0
gets no film grain there, overlapping patches each bring their own film grain,
and alpha can move by one 8-bit step.

To draw one mesh with the three passes, given the patches of the mesh, the
background and the grain, an implementation performs these steps inside the
layer:

1. In the strength pass, draw the strength of each patch, from the first index
   to the last. Draw the triangles of each patch in reverse order. Blend them
   with destination-over (`dst + src * (1 - dst.a)`). Then draw the background
   rectangle in the same way.
2. For the noise, multiply every channel over the whole layer by
   `(0.5 + 0.5 n, 0.5 + 0.5 n, 0.5 + 0.5 n, 0)`, with `n` as in section 14.2.
   This leaves the alpha at 0.
3. In the color pass, draw the color of each patch and then the background. Use
   the same order and the same blending as in step 1.

At the end, the layer holds `color + strength * (noise - 0.5)`, where `noise` is
from 0 to 1. The patches go front to back, because destination-over puts each
patch under what is already there. The implementation then blends the layer as
in step 6 of section 12.

The next formula gives the strength of a patch for its premultiplied `color`,
which is the output of section 11.3. In it, `bg` is the premultiplied background
and `bgS` is the strength of the background:

```
range(color) = color.a <= 0 ? 0
             : 2 color.a * min(s, min(c - lo, hi - c))    // as in section 14.2

if color.a <= 0: strength = 0
under    = 1 - color.a
strength = range(color + under * bg) - under * bgS
steps    = dither ? 1 : 2
most     = 2 * color.rgb * 255 - (dither ? 1 : 0)
strength = steps * floor(min(strength * 255, most) / steps + 0.5)
strength = max(strength, 0) / 255
```

The strength pass writes `(strength, color.a)` without dither. The color pass
writes `color.rgb - 0.5 * strength`, then dithers as in section 11.5.

These rules apply to the background, with or without dither:

- `stored` is the background in extended sRGB, with each premultiplied channel
  cut to 0..1 and rounded to the nearest 8-bit step. The implementation computes
  the product with alpha in 32-bit floats. A background with alpha 0 counts as
  no background.
- The strength of the background in a channel `v` (not premultiplied) with alpha
  `a` is
  `2 * floor(a * min(peak, min(v - min(v, 0), max(v, 1) - v)) * 255 + 0.5) / 255`,
  with `peak = max(0, amount * response(y))`. It is always an even number of
  8-bit steps.
- `bg` is `stored`, premultiplied, and `bgS` is its strength.
- Step 1 draws the rectangle with the color `strength / a` and alpha `a`. Step 3
  draws it with `max(min(v, 0), v - 0.5 * strength / a)` and alpha `a`. A
  channel whose premultiplied value was outside 0..1 keeps its value.

Without dither, the strength is even. So half of it is a whole number of 8-bit
steps, and the color rounds as it does without film grain.

If the rect is not finite, or if the `dpr` is not finite or is not above 0, the
implementation draws the mesh without film grain.

## 15. Hash

A hash is a list of meshes as text. It does not hold the grain, the dither or
the tessellation.

### 15.1 Text

A hash is `OM:` followed by base64 with the URL-safe alphabet [RFC4648] (`-` and
`_`), without `=` padding.

An encoder writes exactly that. These rules apply to a decoder:

- It accepts a hash without `OM:`. The prefix is case sensitive, and any other
  prefix is an error.
- It also accepts the standard base64 characters `+` and `/`.
- If the padding is missing, the decoder adds it. It also reads a hash that
  already has its `=` padding, or part of it. More `=` than needed is an error.
- It MAY reject spaces and line breaks around the hash, or it MAY ignore them.
- It fails on an empty hash, and on `OM:` alone.
- It fails when the text is not valid base64. A length that leaves one character
  over is not valid. If the unused bits of the last character are not 0, a
  decoder MAY fail or MAY ignore those bits.

### 15.2 Envelope

The first byte tells the version. If its highest bit is clear, the hash is v1
(section 15.5). Otherwise the hash has these bytes:

| Bytes | Content |
|---|---|
| 1 | This is the header. Bit 7 is 1. Bit 6 is 1 when the body is compressed. Bits 0-5 are the version (2). |
| n | This is the body: the binary format without its version byte. It is plain, or it is raw DEFLATE [RFC1951] (no zlib header). |
| 2 | This is the CRC-16 of every byte before it, big-endian. |

The CRC is CRC-16/CCITT-FALSE. Its polynomial is `0x1021`, its initial value is
`0xFFFF`, it takes the most significant bit first, and it has no final XOR. The
check value, which is the CRC of the ASCII text `123456789`, is `0x29B1`. The
CRC covers the header and the body as they are in the hash, so it is computed
after compression.

An encoder MAY leave the body plain, or it MAY compress the body with any
DEFLATE encoder at any level.

Note: An encoder can compress the body and keep the result only when it is
shorter than the plain body. So implementations can write different hashes for
the same meshes, and all of them are valid.

A decoder MUST read both forms. It checks the length first (3 bytes or more),
then the CRC, then the version, which MUST be 2. Only then does it unpack the
body. Any other version, 1 included, is an error here. A DEFLATE stream that is
damaged or cut short is an error.

The unpacked size is not in the hash. A decoder MUST limit it, because a short
hash can unpack to a very large body. The decoder stops the unpacking at the
limit, and a larger body is an error.

The number of meshes has no limit, so the body has no largest size. The limit of
a decoder MUST be 47,142,615 bytes or more. That is the size of 255 meshes of
40 x 40 with the largest encodings. The largest v1 binary is 25,945 bytes.

### 15.3 Binary format v2

Every number of more than one byte is big-endian. The bytes come in this order:

| Bytes | Content |
|---|---|
| 1 | This is the version, 2. A hash does not have this byte, because its header has the version. |
| | The rows below repeat for each mesh, and the bottom mesh comes first. The first mesh whose blend byte has a clear bit 7 is the last mesh. |
| 1 | This is `width`, 2 to 255. |
| 1 | This is `height`, 2 to 255. |
| 1 | These are the flags. Bits 0-2 are the color space index. Bit 3 means smooth colors. Bit 4 means that the mesh has a fallback color. Bit 5 means that it has a background color. Bits 6-7 are the coordinate encoding (0 fixed16, 1 float32, 2 float64). |
| 1 | This is the blend byte. Bits 0-6 are the blend mode index, 0 to 15. Bit 7 means that another mesh follows this one. |
| 1 | This is the opacity byte, 0 to 200. It is the opacity in steps of 0.5%. |
| `ceil(count / 2)` | These are the control point masks, with 4 bits per vertex: 1 north, 2 east, 4 south, 8 west. Vertex `2i` is in the low half of byte `i`, and vertex `2i + 1` is in the high half. If the last half is unused, an encoder writes 0 in it and a decoder ignores it. |
| | For each vertex, this is `x`, `y`, then `x`, `y` of each control point in its mask, in the order north, east, south, west. |
| 1 or 2 | This is the palette length. It takes 1 byte when `count <= 255`, else 2. |
| | These are the palette colors. |
| `count` or `2 count` | This is the color of each vertex: 0 for none, `i` for palette entry `i - 1`. Each takes 1 byte when the palette length is at most 255, else 2. |
| | This is the fallback color, if the mesh has one. |
| | This is the background color, if the mesh has one. |

`count` is `width * height`. All the coordinates of one mesh, control points
included, use one encoding. Two meshes of a hash can use different encodings.

The binary format does not hold the number of meshes, and that number has no
limit. An encoder MUST set bit 7 of the blend byte of every mesh except the last
one, and MUST clear it on the last one. A decoder MUST read meshes until it has
read one with a clear bit 7.

These rules apply to the opacity byte:

- Every mesh has an opacity byte, also when its opacity is 1.
- An encoder MUST store the integer nearest to `opacity * 200`. It MUST compute
  the product in 64-bit floats. If the product is halfway between two integers,
  the encoder MUST round it up.
- A decoder MUST return `n / 200` for the byte `n`, and does the division in
  64-bit floats. A byte above 200 is an error.

These are the check values:

| Opacity | Product | Byte |
|---|---|---|
| 0 | 0 | 0 |
| 0.0024999999999999996 | 0.49999999999999994 | 0 |
| 0.005 | 1 | 1 |
| 0.0125 | 2.5 | 3 |
| 0.0525 | 10.5 | 11 |
| 0.0725 | 14.499999999999998 | 14 |
| 1 / 3 | 66.66666666666666 | 67 |
| 1 | 200 | 200 |

Note: Three common ways to round fail one of these values.
`floor(product + 0.5)` gives 1 for the second opacity. Rounding halves to the
even integer gives 2 for 0.0125. A product in 32-bit floats gives 15 for 0.0725.

Note: Whole and half percents of opacity come back exactly.

A color is a header byte followed by its components in the order r, g, b, a. The
components are not premultiplied. Bits 0-2 of the header are the tag: 0 `sRGB`,
1 `extendedSRGB`, 2 `displayP3`. Bits 3-7 are the encoding:

| Encoding | Components |
|---|---|
| 0 | The components are four bytes, each `n / 255`. |
| 1 | The components are three bytes `r, g, b`, each `n / 255`. Alpha is 1. |
| 2 | The components are four fixed16. |
| 3 | The components are four float32. |
| 4 | The components are four float64. |

A fixed16 is a signed 16-bit integer `n` that stands for `n / 10000`. The
division is done in 64-bit floats. The range of a fixed16 is -3.2768 to 3.2767.

### 15.4 Writing v2

An encoder of `v2` keeps coordinates and colors exactly. It makes two choices.
For each one, it takes the first encoding that gives every value back exactly:

- For the coordinates of a mesh, it tries fixed16, then float32, then float64.
- For each color, it tries bytes (encoding 1 when alpha is exactly 1, else 0),
  then fixed16, then float32, then float64. All four components MUST fit.

An encoding gives a value `v` back exactly in these cases:

- For a byte, `0 <= v <= 1` and `round(v * 255) / 255 == v`.
- For a fixed16, `-3.2768 <= v <= 3.2767` and `round(v * 10000) / 10000 == v`.
- For a float32, rounding `v` to 32 bits and back gives `v`. Infinity passes,
  but NaN does not.

`-0.0 == 0.0` is true here, so a negative zero becomes a positive zero in bytes,
in fixed16 and in the opacity. Float32 and float64 keep the sign.

`round` goes to the nearest integer, and halves go away from zero.

Note: Some languages have a rounding function that sends negative halves up.
Such a function gives other bytes.

The palette holds the different vertex colors in the order of their first use.
Two colors are the same when their components and their tags are equal. Colors
that differ only in the sign of a zero are equal, and they share the entry that
was used first. So a positive zero can also come back negative.

The encoder has a second mode, `v2Compact`, for shorter hashes. It writes the
same format, and decoders read it like any other v2 hash. It also rounds
coordinates. It keeps colors exactly, and it writes the opacity as `v2` does.

To choose the encoding of the coordinates, given the coordinates of a mesh, an
encoder in this mode performs these steps:

1. If every coordinate is from -3.2768 to 3.2767, the encoder uses fixed16. It
   rounds the coordinates as above.
2. Otherwise, the encoder uses float32 if every coordinate is finite, stays
   finite in 32 bits, and does not become 0 unless it was 0.
3. Otherwise, the encoder chooses between float32 and float64 as `v2` does.

An encoder writes a vertex whose control points are all missing as a plain
vertex, and the vertex comes back as a plain one. It does not write vertices and
colors past `count`.

An encoder MUST fail in each of these cases:

- There are no meshes.
- A dimension is outside 2 to 255.
- A list is shorter than `count`.
- The opacity is not from 0 to 1.

An encoder that follows this section writes the canonical v2 binary of a list
of meshes. An encoder MAY choose a larger encoding than it needs, or list the
palette in another order. The result is valid, but it is not canonical. An
encoder MAY give each color with a NaN component a palette entry of its own.

An encoder writes `fallbackColor` and `backgroundColor` in full, also when they
equal a palette color. A NaN coordinate makes its mesh float64 and comes back as
NaN.

A decoder accepts any valid choice, and gives back the exact 64-bit values and
the tags. It MUST fail in each of these cases:

- The data ends too early. This includes a body with no bytes, and a mesh with
  a set bit 7 in its blend byte and no mesh after it.
- The version is one that the decoder does not know.
- A dimension is below 2.
- A mesh color space, a blend mode, a color tag, a coordinate encoding or a
  color encoding is unknown.
- An opacity byte is above 200.
- A palette is longer than `count`, or a color index is above the palette
  length.

A decoder ignores bytes after the last mesh. It MAY ignore or reject bytes
between the end of the compressed stream and the CRC.

The format allows dimensions up to 255, but a mesh stops at 40 (section 5.1). A
decoder reports a larger mesh as an error.

Example: This is a 2 x 2 mesh with the vertices `(0, 0)`, `(1, 0)` with
`west = (0.7, 0.1)`, `(0, 1)`, `(1, 1)`. Its colors are `0xffff0000`, none,
`0x800000ff`, `0xffff0000`. It has a white background, `screen`, opacity 0.5,
`oklab` and smooth colors:

```
02              version
02 02           2 x 2
2b              oklab (3), smooth (8), background (20), fixed16
02              screen (2), no mesh follows
64              opacity 0.5 (100 / 200)
80 00           vertex 1 has a west control point
00 00 00 00                 vertex 0
27 10 00 00 1b 58 03 e8     vertex 1 and its west control point
00 00 27 10                 vertex 2
27 10 27 10                 vertex 3
02              two palette colors
08 ff 00 00     sRGB, opaque bytes
00 00 00 ff 80  sRGB, bytes with alpha
01 00 02 01     color of each vertex
08 ff ff ff     background
```

This is the hash with a plain body (header `82`, CRC `2b67`):

```
OM:ggICKwJkgAAAAAAAJxAAABtYA-gAACcQJxAnEAII_wAAAAAA_4ABAAIBCP___ytn
```

This is a hash of the same mesh with a compressed body (header `c2`):

```
OM:wmNi0mZKaWAAAXUBBgbpCOYXIBYIMnH8B4v_b2BkYGLk-P__PwCsBA
```

### 15.5 v1

A v1 hash is the whole binary, version byte included, as a zlib stream
[RFC1950]. There is no CRC-16. The decoder checks the Adler-32 of the stream.

A decoder MUST read v1. A v1 hash holds one mesh, which gets `blendMode`
`normal` and `opacity` 1. The unpacked stream has the bytes below, in this
order. Numbers of more than one byte are big-endian.

| Bytes | Content |
|---|---|
| 1 | This is the version, 1. |
| 1 | This is `width` in bits 4-7 and `height` in bits 0-3, each 2 to 15. |
| | For each vertex, this is `x`, `y` as float64, then a mask byte (bits 0-3: 1 north, 2 east, 4 south, 8 west), then `x`, `y` as float64 of each control point in the mask, in the order north, east, south, west. |
| 1 | This is the palette length. |
| | These are the palette colors. |
| `count` | This is the color of each vertex: 0 for none, `i` for palette entry `i - 1`. |
| 1 | This is the metadata. Bits 5-7 are the color space index. Bit 4 means smooth colors. Bit 3 means that the mesh has a fallback color. Bit 2 means that it has a background color. |
| | This is the fallback color, if the mesh has one. |
| | This is the background color, if the mesh has one. |

A color is a byte with the tag in bits 0-2, then r, g, b, a, not premultiplied.
For the tags 0 and 1, the components are four bytes, each `n / 255`. For the tag
2, they are four float64.

- The flags are at the other end of their byte than in v2.
- A color with the tag 1 (`extendedSRGB`) comes back tagged `sRGB`.
- A decoder ignores unused bits and bytes after the mesh. It MAY ignore or
  reject bytes after the zlib stream.

A version other than 1, a color space above 3, a color tag above 2, a dimension
below 2 and a color index above the palette length are errors. Data that ends
too early is also an error. A decoder MAY read or reject a version 2 binary
inside a zlib stream. An encoder MUST NOT write one.

An implementation MAY write v1. An encoder MUST refuse a list that does not hold
exactly one mesh, a dimension above 15, a blend mode other than `normal` and an
opacity other than 1. It cuts sRGB and extended sRGB components to bytes with
`round(v * 255)` limited to 0..255, and it fails when `v * 255` is not finite.
It writes Display P3 components as they are. The palette holds the colors that
differ before the cut, so two entries can hold the same bytes.

## 16. Public API

An implementation keeps the names of this section where its language allows.
For everything else (how a view gets its size, how a component takes
properties), it follows the habits of its platform.

`OMeshGradient` is a view or a component. It has these properties:

| Property | Default | |
|---|---|---|
| `meshes` | required | This is a list, and its first mesh is at the bottom. An empty list draws nothing. |
| `tessellation` | 12 | The value is at least 1. A value above 30 is drawn as 30. |
| `dither` | true | |
| `grain` | none | This is a grain (section 5.5). No grain and the grain `none` draw the same. |

`OMeshGradient` fills the space that it is given. If it has a size, it is drawn
at that size, no larger than the space, in the center of the space. It takes the
device pixel ratio from the platform, and it draws again when that ratio
changes. An implementation MAY provide the debug modes of section 12.1, as a property
`debugMode` with the default `none`.

`AnimatedOMeshGradient` has the same properties, a `duration` and a `curve`
(default linear). If the platform has its own habit for animation, that habit
MAY replace this component, with the same results:

- A change of `meshes` animates from what is on screen to the new list with the
  lerp of lists (section 5.6). A change of `grain` animates with the lerp of
  grains, on its own clock. No grain counts as the grain `none`.
- A change in the middle of an animation starts from the current state and takes
  the full `duration` again.
- A curve that leaves 0..1 overshoots for the grain only. The meshes stop at the
  ends (section 5.6).
- If the component gets an equal list, the animation does not restart.
- Nothing animates the first time it is shown.
- `tessellation` and `dither` change at once.
- A mesh that is added fades in, and a mesh that is removed fades out. Both do
  so at the top of the stack. If the first mesh of a list is removed, every
  other mesh is paired with the one before it.
- A mesh whose `width` or `height` changes jumps to the new mesh. A new
  `colorSpace` or `smoothColors` applies from the first frame whose curve value
  is above 0. A new `blendMode` applies from the first frame whose curve value
  is 0.5 or more.
- The grain decides what the meshes blend with (section 13.1) as soon as it is
  active. So a stack over a page can jump when grain fades in or out.

The data types are `OMeshRect` (a mesh), `OVertex` (a vertex), a vertex with
bezier control points, `OMeshColorSpace`, `OMeshBlendMode` and `OMeshGrain`.
The functions `lerp` and `lerpList` are those of section 5.6. The fields have
the names and defaults of section 5.

These functions read and write hashes:

- `getHashFromMeshes(meshes, codec)` gives a hash in the chosen format: `v2`
  (the default), `v2Compact` (section 15.4) or `v1` (section 15.5). An
  implementation MAY leave out `v2Compact` and `v1`.
- `getMeshesFromHash(hash)` reads v1 and v2 and always gives a list.
- `OMeshRect.fromHash(hash)` and `mesh.getHash(codec)` are for a single mesh.
  `fromHash` fails when the hash holds more than one mesh.

An implementation reports a bad hash with the error type of its language. A bad
hash never causes a crash.

An implementation MAY provide painting without a view.

Where the language lets a caller change a vertex or a list in place, an
implementation MUST draw and animate the change.

## 17. Test suite

This section is non-normative.

The test suite holds meshes, stacks, hashes, render settings and reference
pictures. It checks these things:

- Data: when an implementation decodes the hashes of the suite, each one gives
  back the stored meshes, with the exact numbers and tags. The suite also holds
  hashes that are errors, and valid hashes that are not canonical.
- Encoding: the v2 binary of every stack is the canonical one, byte for byte
  (section 15.4). The suite compares the binary and not the hash text, because
  compressed bodies can differ.
- Lerp: the suite holds results of section 5.6.
- Shapes and colors: pictures without dither, scatter and film grain are
  compared pixel by pixel with the reference pictures.
- Noise: dither, scatter and film grain come from a hash function of the cell,
  so they are also compared pixel by pixel. They are compared too by how much
  their fine detail is alike. A picture passes only when the implementation
  uses the hash functions, the cells and the seeds of sections 11 and 14
  exactly.

The suite holds the limits of each comparison. The limits leave room for the
few cells whose hash function rounds the other way on a GPU. Both ways to draw
the film grain of one mesh (sections 14.2 and 14.3) are within them.

The check values in sections 5 to 11 and 15 are for unit tests. They find a
wrong formula sooner than a picture does.

## A. Rules that differ from common practice

This section is non-normative.

This section lists rules of this specification that an implementer might not
expect. Each rule is a requirement of the section that the table names. A
standard formula in its place gives other pixels or other data.

| Rule | Section |
|---|---|
| The color space tag of a vertex color and of `fallbackColor` is ignored, so Display P3 numbers are drawn as sRGB numbers. The tag of `backgroundColor` counts. | 5.3 |
| A color that lerps to or from null fades through transparent, and it jumps to or from the inferred color. | 5.6 |
| A vertex color that lerps between sRGB and Display P3 jumps, because the lerp converts the numbers and drawing ignores the tag. | 5.6 |
| When `a` has a plain vertex, the lerp drops the control points of `b` until `t = 1`. | 5.6 |
| `colorSpace` and `smoothColors` jump to those of `b` at the first `t` above 0. `blendMode` jumps at `t = 0.5`. | 5.6 |
| A bezier vertex without control points is not equal to a plain vertex, and elements past `width * height` count for equality. | 5.7 |
| An inferred vertex color is mixed from the corners without premultiplication. A missing corner counts as transparent black, so it darkens the colors next to it. | 6 |
| In `lab` and `xyY`, gamma-encoded, premultiplied components go into the XYZ matrix as if they were linear light, and there is no gamma step on the way back. | 7, 11.3 |
| In `lab`, the white of Z is 0.825188. | 7 |
| In `xyY`, exact black gets the chromaticity of white. A color one 8-bit step from black keeps its own chromaticity at full strength. | 7 |
| In `oklab`, colors are interpolated as cone responses, not as `(L, a, b)`. | 7 |
| The slopes count the distance between two vertices as 1, whatever that distance is on screen. | 8 |
| Control points are inferred in the coordinates of the mesh, before the mesh is placed in the rect. On the border of the mesh, a control point is held back so that it does not go too deep into the rect. | 9 |
| A patch is a Coons patch of its four edges, not a bicubic patch of 16 control points. | 10 |
| See-through triangles that overlap blend with each other. The patch of the lowest index is on top. | 10 |
| A `tessellation` above 30 is drawn as 30. | 10 |
| Dither cells are logical pixels of the texture mesh. Scatter cells and film grain cells are physical pixels. | 11.6, 14 |
| Dither is not scaled by alpha, and the background color gets no dither. Dither turns about one pixel in eight of pure black into 1. | 11.5 |
| In `lab` and `xyY`, the shader does not divide by the interpolated alpha. A premultiplied channel can end above alpha. | 11.6 |
| The background color goes inside the layer of the mesh or under it. Dither, blend mode, opacity and grain decide which, and that changes how a see-through mesh is rounded. | 12 |
| With an active grain, the stack blends only with itself, and it goes onto the page with the blend mode of the first mesh. | 13.1 |
| The grain seed is used `% 997`, and noise cells repeat every 4096. | 5.5, 11.4 |
| A curve that leaves 0..1 overshoots for the grain and not for the meshes. | 16 |
| The sign of a zero is lost in bytes, in fixed16 and in the opacity. Palette colors that differ only in that sign share the entry that was used first. | 15.4 |
| In v1, an `extendedSRGB` color comes back tagged `sRGB`. The encoder cuts sRGB and extended sRGB components to bytes, but not Display P3 components. | 15.5 |

## B. References

### B.1 Normative references

- [COMPOSITING-1] Compositing and Blending Level 1. Chris Harrelson. W3C.
  21 March 2024. W3C Candidate Recommendation Draft. URL:
  https://www.w3.org/TR/2024/CRD-compositing-1-20240321/
- [RFC1950] ZLIB Compressed Data Format Specification version 3.3.
  P. Deutsch, J-L. Gailly. IETF. May 1996. URL:
  https://www.rfc-editor.org/rfc/rfc1950
- [RFC1951] DEFLATE Compressed Data Format Specification version 1.3.
  P. Deutsch. IETF. May 1996. URL: https://www.rfc-editor.org/rfc/rfc1951
- [RFC2119] Key words for use in RFCs to Indicate Requirement Levels.
  S. Bradner. IETF. March 1997. Best Current Practice. URL:
  https://www.rfc-editor.org/rfc/rfc2119
- [RFC4648] The Base16, Base32, and Base64 Data Encodings. S. Josefsson. IETF.
  October 2006. URL: https://www.rfc-editor.org/rfc/rfc4648
- [RFC8174] Ambiguity of Uppercase vs Lowercase in RFC 2119 Key Words.
  B. Leiba. IETF. May 2017. Best Current Practice. URL:
  https://www.rfc-editor.org/rfc/rfc8174
