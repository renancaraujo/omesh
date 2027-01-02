# O'Mesh hash

A hash is one or more meshes written as a short text, so that a gradient fits in a link, in
code or in the clipboard. For example:

```
OM:wmNi0mZKaWAAAXUBBgbpCOYXIBYIMnH8B4v_b2BkYGLk-P__PwCsBA
```

This document defines how that text holds the [binary format](file-format/omesh.ksy) of the
meshes. That format is a [Kaitai Struct](https://kaitai.io) definition, and its compiler can
write a parser from it in many languages. A hash holds the meshes only, without grain, dither
or tessellation.

The key words MUST and MAY are to be interpreted as described in BCP 14
([RFC 2119](https://www.rfc-editor.org/rfc/rfc2119),
[RFC 8174](https://www.rfc-editor.org/rfc/rfc8174)).

## Text

A hash is `OM:` followed by bytes in base64 with the URL-safe alphabet
([RFC 4648](https://www.rfc-editor.org/rfc/rfc4648)), without `=` padding.

An encoder MUST write exactly that. A decoder also accepts:

- a hash without `OM:`
- the standard base64 characters `+` and `/`
- `=` padding, whole or in part

The prefix is case sensitive. These are errors:

- any other prefix
- an empty hash, or `OM:` alone
- a character outside the alphabet
- a length that leaves one character over
- more `=` than needed

Check for them yourself if your base64 library skips wrong characters. A decoder MAY ignore
spaces and line breaks around the hash, or reject them.

## Versions

The highest bit of the first byte tells the version. When it is set, the hash is version 2.
When it is clear, the hash is version 1.

A decoder MUST read both. An encoder writes version 2, and MAY also write version 1 for
programs that read nothing newer.

## Version 2

| Bytes | Content |
| --- | --- |
| 1 | The header. Bit 7 is set. Bit 6 is set when the body is compressed. Bits 0-5 are the version, 2. |
| n | The body: the [binary format](file-format/omesh.ksy) without its first byte, which is the version. It is plain, or compressed as raw DEFLATE ([RFC 1951](https://www.rfc-editor.org/rfc/rfc1951)), without a zlib header. |
| 2 | The CRC-16 of every byte before it, big-endian. |

The checksum is CRC-16/CCITT-FALSE: polynomial `0x1021`, initial value `0xFFFF`, most
significant bit first, no final XOR. The CRC of the ASCII text `123456789` is `0x29B1`. It
covers the body as it is in the hash, so an encoder computes it after compression.

### Read

1. Check that there are 3 bytes or more.
2. Check the CRC.
3. Check that the version is 2.
4. Unpack the body when bit 6 of the header is set.
5. Put the byte `02` before the body, and read the result as the binary format.

A failed check is an error, and so is a damaged or incomplete DEFLATE stream.

A short hash can unpack to a very large body, so a decoder MUST stop at a limit and report an
error. The limit MUST be 47,142,615 bytes or more, which is the size of 255 meshes of 40 x 40
vertices in the largest encodings.

### Write

An encoder MAY compress the body at any level, or leave it plain. A good rule is to compress
it, and to keep the result only when it is shorter.

An encoder MUST fail when there are no meshes, and when an opacity is outside 0 to 1. To write
the same bytes as the conformance kit, follow
[section 15.4](formal-specification.md#154-writing-v2) of the formal specification too. For
example, the palette lists each color once, in the order of first use.

The same meshes can have several valid hashes. To find out if two hashes hold the
same meshes, decode them and compare the meshes.

## Version 1

The bytes are the whole [version 1 binary format](file-format/legacy/omesh_v1.ksy), its
version byte included, as a zlib stream
([RFC 1950](https://www.rfc-editor.org/rfc/rfc1950)). There is no CRC-16: the decoder checks
the Adler-32 checksum of the stream.

It holds one mesh of up to 15 x 15 vertices, without a blend mode or an opacity. The mesh gets
the blend mode `normal` and the opacity 1. The largest one unpacks to 25,945 bytes.

An encoder MUST refuse more than one mesh, a larger mesh, and any other blend mode or opacity.

## Limits of a mesh

The width and the height of a mesh are 2 to 40 vertices. The binary format has room for 255,
but a decoder MUST report a mesh above 40 as an error.

A decoder ignores bytes after the last mesh, and it ignores unused bits. For example, when the
number of vertices is odd, half of the last control point byte is unused.

## Example

This mesh has 2 x 2 vertices, the color space `oklab`, smooth colors, the blend mode `screen`,
the opacity 0.5 and an opaque white background. Its colors are all sRGB:

| Vertex | Position | Color (r, g, b, a) |
| --- | --- | --- |
| 0 | (0, 0) | (1, 0, 0, 1) |
| 1 | (1, 0), with a west control point at (0.7, 0.1) | none |
| 2 | (0, 1) | (0, 0, 1, 128 / 255) |
| 3 | (1, 1) | (1, 0, 0, 1) |

Its body is:

```
02 02 2b 02 64 80 00 00 00 00 00 27 10 00 00 1b
58 03 e8 00 00 27 10 27 10 27 10 02 08 ff 00 00
00 00 00 ff 80 01 00 02 01 08 ff ff ff
```

With a plain body, the header is `82` and the CRC is `2b67`:

```
OM:ggICKwJkgAAAAAAAJxAAABtYA-gAACcQJxAnEAII_wAAAAAA_4ABAAIBCP___ytn
```

With a compressed body, the header is `c2`:

```
OM:wmNi0mZKaWAAAXUBBgbpCOYXIBYIMnH8B4v_b2BkYGLk-P__PwCsBA
```

Both give the same mesh. The end of
[section 15.4](formal-specification.md#154-writing-v2) of the formal specification explains
each byte of this body. The [conformance kit](conformance) has more hashes to test with,
damaged ones included.
