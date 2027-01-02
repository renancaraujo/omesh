# O'Mesh specifications

What a program needs to follow to draw O'Mesh gradients, or to read and write them.

| | |
| --- | --- |
| [Formal specification](formal-specification.md) | How to draw meshes, pixel by pixel: colors, control points, tessellation, blending, dither, scatter and film grain. It also covers hashes and the public API. |
| [File format](file-format/omesh.ksy) | The bytes of a mesh file, as a [Kaitai Struct](https://kaitai.io) definition. Old hashes use [version 1](file-format/legacy/omesh_v1.ksy). |
| [Hash](hash.md) | The text form of the same bytes, such as `OM:wmNi0mZK…`, for links, code and the clipboard. |
| [Conformance kit](conformance) | Meshes, hashes and reference pictures, with a script that compares your pictures with them. |

To draw O'Mesh gradients on a new platform, start with the formal specification, and check
your work with the conformance kit. To read or write meshes without drawing them, the file
format and the hash are enough.

To use O'Mesh in an app you need none of this. See the [Flutter package](../runtimes/flutter/mesh).
