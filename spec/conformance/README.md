# O'Mesh conformance kit

Use this kit to check that an implementation draws and encodes meshes as the
[formal specification](../formal-specification.md) says.

- `fixtures.json`: meshes, stacks of meshes with their hashes, the settings of each
  reference picture, bad hashes, unusual but valid hashes, and lerp results.
- `renders/`: the reference pictures.
- `compare.py`: compares the pictures of an implementation with the references.
- `generate/`: the program that writes `fixtures.json` and `renders/`. You need it only to
  change the kit.

## Check an implementation

1. Check the hashes. A program that only reads and writes hashes needs only this step.
   Numbers must be exactly equal, so read them as 64-bit floats.
   - Decode the `hashV2` of every stack and compare the result with its meshes, or
     with `meshesV2` when that is not null.
   - Decode every `hashV1` that is not null and compare the result with the mesh of
     the stack, or with `meshV1` when that is not null.
   - Encode the meshes of every stack and compare the bytes, before compression, with
     `binaryV2Hex`. These are the canonical bytes of section 15.4. If your encoder makes
     other valid choices, decode your own hashes and compare the meshes instead.
   - Check that every hash of `badHashes` is an error, and that every hash of
     `otherHashes` gives the meshes of its stack.
2. Check `lerps` with the lerp of lists of meshes and `grainLerps` with the lerp of
   grains (section 5.6).
   Numbers may differ by 1e-9.
3. Draw every entry of `renders` and write each one as a PNG with the same file name, for
   example `very_simple_plain.png`, all in one folder.
   The picture is transparent where nothing is drawn. The PNG has the physical size:
   `width` and `height` times `devicePixelRatio`, always whole numbers. It is 8-bit
   RGB or RGBA, not interlaced, with straight alpha. To get straight alpha from
   premultiplied pixels, divide each channel by alpha and cut the result to 255.
   Smooth colors can give a premultiplied channel above alpha, and the references
   were cut the same way.
4. Compare the folder, from the root of this repository. This needs Python 3 and nothing
   else. Start with the pictures without noise:

   ```sh
   python3 spec/conformance/compare.py path/to/renders --only '*_plain'
   ```

   Then compare all of them:

   ```sh
   python3 spec/conformance/compare.py path/to/renders
   ```

`compare.py` prints a line for each render and exits with 1 when one fails or is missing.
`compare.py --help` explains the measurements, and `THRESHOLDS` in that file holds the limits
of each `kind`. The dither of a stack of several meshes has a looser one.

Dither, scatter and film grain come from a fixed function of the pixel position, so they are
compared pixel by pixel. Use the noise functions of section 11.4, and the cells and seeds of
sections 11.5 and 14.

If your implementation cannot blend with the page (section 13.1), leave out the renders with a
`backdrop`: add `--skip '*_backdrop_*'`.

## Fields of `fixtures.json`

Numbers are written so that they read back as the same 64-bit float.

`meshes` holds `{ id, mesh }`. A mesh has `width`, `height`, `colorSpace`
(`linear`, `lab`, `xyY` or `oklab`), `smoothColors`, `fallbackColor`,
`backgroundColor`, `blendMode`, `opacity`, `vertices` and `colors`. A vertex is
`{ x, y }` with an optional `north`, `east`, `south` and `west` control point,
each `{ x, y }` in the coordinates of the mesh, not relative to the vertex. A
color is null or `{ r, g, b, a, colorSpace }`, not premultiplied, where
`colorSpace` is `sRGB`, `extendedSRGB` or `displayP3`.

`stacks` holds:

| Field | |
| --- | --- |
| `id` | The name of the stack. |
| `meshes` | Mesh ids, bottom first. |
| `hashV2` | A version 2 hash of the stack. |
| `binaryV2Hex` | The uncompressed v2 binary, from its version byte on. |
| `meshesV2` | The meshes that `hashV2` gives, when they are not those of the stack: a hash holds opacity in steps of 0.5%. Else null. |
| `hashV1` | The v1 hash, or null when format v1 cannot hold the stack. |
| `meshV1` | The mesh that `hashV1` gives, when it is not that of the stack. Else null. |

`renders` holds:

| Field | |
| --- | --- |
| `file` | The path of the reference, from this folder. |
| `stack` | The id of the stack. |
| `width`, `height` | The size of the picture in logical pixels. |
| `devicePixelRatio` | Physical pixels for each logical pixel. |
| `tessellation` | As given to the gradient. A value above 30 is drawn as 30. |
| `dither` | True or false. |
| `grain` | Null, or `amount`, `scatter`, `shadows`, `midtones`, `highlights` and `seed`. |
| `rect` | Null when the gradient fills the picture. Else its `left`, `top`, `width` and `height` in the picture, in logical pixels. |
| `backdrop` | Null, or a color painted over the whole picture before the gradient. |
| `kind` | `plain`, `dither`, `scatter` or `grain`. Picks the limits of `compare.py`. |

`badHashes` holds `{ id, hash }`. The id names what is wrong.

`otherHashes` holds `{ id, stack, hash }`: valid hashes that are not canonical.

`lerps` holds `{ id, from, to, t, meshes }`, where `from` and `to` are lists of mesh
ids and `meshes` is the result. Your lerp may give a vertex without control points as a plain
vertex or as a bezier vertex. `grainLerps` holds `{ id, from, to, t, grain }`, each grain as in
`renders`.

## Change the kit

You do not need this part to check an implementation.

### Regenerate

```sh
(cd spec/conformance/generate && flutter test)
```

This needs Flutter 3.47 or newer. The same Flutter version writes the same bytes on every run,
and the files here were written with Flutter 3.50.0. To write somewhere else, add
`--dart-define=OUT=<absolute path>`. The generator first deletes every PNG in the `renders`
folder there. If a change to a shader does not show, delete `spec/conformance/generate/build`.

The meshes are in `generate/lib/meshes.dart`, the stacks in `stacks.dart` and
the renders in `renders.dart`. The bad and the unusual hashes are in `hashes.dart`, the lerps
in `lerps.dart`, and the mistakes that `test_compare.py` draws in `defects.dart`.

### Test the comparison

```sh
python3 spec/conformance/compare.py --self-test
python3 spec/conformance/test_compare.py
```

The first pairs references with each other: each must pass against itself and
fail against one with other settings. The second needs Flutter. It draws the
references again with one mistake at a time, and all of them must fail.
