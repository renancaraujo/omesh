#!/usr/bin/env python3
"""Compares the renders of a runtime with the reference renders.

Usage: compare.py <folder> [--only <glob>] [--skip <glob>] [--json <file>]
       compare.py --self-test

<folder> holds one PNG for each entry of "renders" in fixtures.json, with the
same file name. --only takes the renders whose name matches, such as
'trio_*', and --skip leaves out the ones whose name matches. --json writes the
measurements to a file.

Exits with 1 when a render fails or is missing, and with 2 when the arguments
are wrong.

Standard library only. PNGs must be 8-bit RGB or RGBA, not interlaced, at the
physical size of the render. Pixels are compared premultiplied.

Measurements, in 8-bit steps:
  mad    mean absolute difference over all channels
  p8     share of pixels with a channel more than 8 steps off
  max    largest difference of a channel
  block  mean absolute difference of the averages of 8x8 blocks
  detail how alike the fine detail of both is, from 1 (the same) to 0 (nothing
         in common). It is the correlation of what each color channel differs
         from the pixels around it. Only checked on renders with noise.

The shaders make noise from a hash of the pixel position, so a runtime has the
same noise as the reference, pixel by pixel.
"""
import argparse
import concurrent.futures
import fnmatch
import json
import math
import os
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, "fixtures.json")
BLOCK = 8

# The largest step of fine detail that counts, so that dither, one step high,
# is not lost next to the edges of a mesh.
DETAIL_LIMIT = 4

# kind -> the largest mad, p8 and block and the smallest detail that pass.
# None skips a check. In a stack of several meshes, each layer is rounded to 8
# bits before the next one blends with it, so its dither differs more between
# devices.
THRESHOLDS = {
    "plain": (1.0, 0.02, 0.75, None),
    "dither": (1.0, 0.02, 0.75, 0.8),
    "stacked dither": (1.0, 0.02, 0.75, 0.6),
    "scatter": (1.5, None, 0.75, 0.65),
    "grain": (0.7, None, 0.75, 0.85),
}


def read_png(path):
    """Returns the width, the height and the premultiplied RGBA bytes."""
    with open(path, "rb") as file:
        data = file.read()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")
    position = 8
    packed = b""
    width = height = depth = color_type = interlace = None
    while position < len(data):
        (length,) = struct.unpack(">I", data[position : position + 4])
        chunk = data[position + 4 : position + 8]
        body = data[position + 8 : position + 8 + length]
        position += 12 + length
        if chunk == b"IHDR":
            width, height, depth, color_type, _, _, interlace = struct.unpack(
                ">IIBBBBB", body
            )
        elif chunk == b"IDAT":
            packed += body
        elif chunk == b"IEND":
            break
    if depth != 8 or color_type not in (2, 6) or interlace != 0:
        raise ValueError(
            "need 8-bit RGB or RGBA, not interlaced "
            f"(depth {depth}, type {color_type}, interlace {interlace})"
        )
    channels = 4 if color_type == 6 else 3
    raw = zlib.decompress(packed)
    stride = width * channels
    out = bytearray(width * height * 4)
    previous = bytearray(stride)
    position = 0
    for y in range(height):
        filter_type = raw[position]
        line = bytearray(raw[position + 1 : position + 1 + stride])
        position += 1 + stride
        if filter_type == 1:
            for i in range(channels, stride):
                line[i] = (line[i] + line[i - channels]) & 255
        elif filter_type == 2:
            for i in range(stride):
                line[i] = (line[i] + previous[i]) & 255
        elif filter_type == 3:
            for i in range(stride):
                left = line[i - channels] if i >= channels else 0
                line[i] = (line[i] + ((left + previous[i]) >> 1)) & 255
        elif filter_type == 4:
            for i in range(stride):
                a = line[i - channels] if i >= channels else 0
                b = previous[i]
                c = previous[i - channels] if i >= channels else 0
                pa = abs(b - c)
                pb = abs(a - c)
                pc = abs(a + b - 2 * c)
                nearest = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                line[i] = (line[i] + nearest) & 255
        elif filter_type != 0:
            raise ValueError(f"bad filter {filter_type}")
        previous = line
        o = y * width * 4
        for x in range(0, stride, channels):
            a = line[x + 3] if channels == 4 else 255
            out[o] = (line[x] * a + 127) // 255
            out[o + 1] = (line[x + 1] * a + 127) // 255
            out[o + 2] = (line[x + 2] * a + 127) // 255
            out[o + 3] = a
            o += 4
    return width, height, out


def fine_detail(image):
    """What each color channel differs from the four pixels around it."""
    width, height, pixels = image
    row = width * 4
    detail = []
    for y in range(1, height - 1):
        for i in range(y * row + 4, (y + 1) * row - 4):
            if i % 4 == 3:
                continue
            step = (
                4 * pixels[i]
                - pixels[i - 4]
                - pixels[i + 4]
                - pixels[i - row]
                - pixels[i + row]
            )
            detail.append(max(-DETAIL_LIMIT, min(DETAIL_LIMIT, step)))
    return detail


def correlation(a, b):
    size = math.sqrt(sum(x * x for x in a) * sum(y * y for y in b))
    if size == 0:
        return 1.0 if a == b else 0.0
    return sum(x * y for x, y in zip(a, b)) / size


def compare(reference, render):
    """Measures how far [render] is from [reference]."""
    width, height, expected = reference
    if (width, height) != render[:2]:
        return {"error": f"size {render[0]}x{render[1]}, expected {width}x{height}"}
    actual = render[2]
    total = 0
    over8 = 0
    largest = 0
    columns = width // BLOCK
    rows = height // BLOCK
    blocks = [0] * (columns * rows * 4)
    for y in range(height):
        for x in range(width):
            o = (y * width + x) * 4
            differences = [actual[o + c] - expected[o + c] for c in range(4)]
            sizes = [abs(d) for d in differences]
            total += sum(sizes)
            most = max(sizes)
            over8 += most > 8
            largest = max(largest, most)
            if x < columns * BLOCK and y < rows * BLOCK:
                b = ((y // BLOCK) * columns + x // BLOCK) * 4
                for c in range(4):
                    blocks[b + c] += differences[c]
    return {
        "mad": total / (width * height * 4),
        "p8": over8 / (width * height),
        "max": largest,
        "block": sum(abs(b) for b in blocks) / (BLOCK * BLOCK) / len(blocks),
        "detail": correlation(fine_detail(reference), fine_detail(render)),
    }


def limits_of(render):
    stacked = render["kind"] == "dither" and render["meshCount"] > 1
    return THRESHOLDS["stacked dither" if stacked else render["kind"]]


def passes(render, measured):
    if "error" in measured:
        return False
    mad, p8, block, detail = limits_of(render)
    return (
        measured["mad"] <= mad
        and (p8 is None or measured["p8"] <= p8)
        and measured["block"] <= block
        and (detail is None or measured["detail"] >= detail)
    )


def name_of(render):
    return os.path.splitext(os.path.basename(render["file"]))[0]


def load_renders():
    """Returns the renders, each with the number of meshes of its stack."""
    with open(FIXTURES) as file:
        fixtures = json.load(file)
    counts = {stack["id"]: len(stack["meshes"]) for stack in fixtures["stacks"]}
    return [
        {**render, "meshCount": counts[render["stack"]]}
        for render in fixtures["renders"]
    ]


def reference_path(render):
    return os.path.join(HERE, render["file"])


def compare_files(paths):
    """Compares two PNGs, the reference first. None when one is missing."""
    if not all(os.path.exists(path) for path in paths):
        return None
    try:
        return compare(*(read_png(path) for path in paths))
    except (ValueError, struct.error, zlib.error, IndexError, TypeError) as error:
        return {"error": f"cannot read the PNG: {error}"}


def describe(measured):
    return (
        f"{measured['mad']:6.2f} {measured['p8'] * 100:6.2f}% {measured['max']:4d} "
        f"{measured['block']:6.2f} {measured['detail']:6.2f}"
    )


def matches(render, glob):
    name = name_of(render)
    return fnmatch.fnmatchcase(name, glob) or fnmatch.fnmatchcase(name + ".png", glob)


def check_folder(folder, only, skip, json_path):
    renders = [
        render
        for render in load_renders()
        if (only is None or matches(render, only))
        and not (skip is not None and matches(render, skip))
    ]
    if not renders:
        print("no render matches", file=sys.stderr)
        return 2
    paths = [
        (reference_path(render), os.path.join(folder, os.path.basename(render["file"])))
        for render in renders
    ]
    counts = {"ok": 0, "fail": 0, "missing": 0}
    rows = []
    print(
        f"{'render':32} {'kind':8} {'mad':>6} {'p8':>7} {'max':>4} "
        f"{'block':>6} {'detail':>6}  result"
    )
    with concurrent.futures.ProcessPoolExecutor() as pool:
        for render, measured in zip(renders, pool.map(compare_files, paths)):
            name = name_of(render)
            kind = render["kind"]
            if measured is None:
                result, text = "missing", ""
            else:
                result = "ok" if passes(render, measured) else "fail"
                text = measured.get("error") or describe(measured)
            counts[result] += 1
            print(f"{name:32} {kind:8} {text:33}  {result}", flush=True)
            rows.append(
                {"file": render["file"], "kind": kind, "result": result, **(measured or {})}
            )
    print(
        f"\n{counts['ok']} ok, {counts['fail']} failed, {counts['missing']} missing, "
        f"of {len(renders)}"
    )
    if json_path:
        with open(json_path, "w") as file:
            json.dump(rows, file, indent=1)
            file.write("\n")
    return 0 if counts["ok"] == len(renders) else 1


# What two renders share when only their dither and grain differ.
SHAPE = (
    "stack",
    "width",
    "height",
    "devicePixelRatio",
    "tessellation",
    "rect",
    "backdrop",
)


def wrong_pairs(renders):
    """Yields a mistake, a render and the reference that looks like the mistake."""
    by_name = {name_of(render): render for render in renders}

    def pair(mistake, right, wrong):
        return mistake, by_name[right], by_name[wrong]

    def same_shape(a, b):
        return all(
            a[key] == b[key]
            for key in SHAPE
        )

    for render in renders:
        for other in renders:
            if not same_shape(render, other):
                continue
            if render["kind"] == "dither" and other["kind"] == "plain":
                yield "dither missing", render, other
            if render["kind"] == "grain" and other["kind"] in ("plain", "dither"):
                yield "grain missing", render, other
            if render["kind"] == "scatter":
                if other["kind"] in ("plain", "dither", "grain"):
                    yield "scatter missing", render, other
                elif render["grain"]["amount"] > 0 and other["grain"]["amount"] == 0:
                    yield "grain missing", render, other

    trios = [
        render
        for render in renders
        if render["file"].endswith("_plain.png")
        and render["stack"].startswith("trio_")
        and render["stack"].count("_") == 1
        and render["stack"] != "trio_background"
    ]
    over_clear = [
        render for render in renders if render["stack"].startswith("over_clear_")
    ]
    for group in (trios, over_clear):
        for render in group:
            for other in group:
                if render is not other:
                    yield "wrong blend mode", render, other

    for name in ("normal_faded_plain", "multiply_faded_plain"):
        yield pair("opacity ignored", f"trio_{name}", f"trio_{name.replace('faded_', '')}")
    yield pair("opacity ignored", "half_plain", "simple_plain")
    yield pair("opacity ignored", "half_grain", "simple_grain")
    for kind in ("plain", "dither"):
        yield pair("lab for oklab", f"simple_{kind}", f"simple_lab_{kind}")
    yield pair("lab for oklab", "clear_oklab_plain", "clear_lab_plain")
    yield pair("order reversed", "clear_stack_plain", "clear_stack_reversed_plain")
    yield pair("order reversed", "clear_stack_reversed_plain", "clear_stack_plain")
    for name in ("simple_2x_dither", "simple_2x_scatter", "trio_multiply_2x_dither"):
        yield pair("cells of physical size", name, name.replace("2x_", ""))


def with_logical_cells(image):
    """Gives each two by two pixels the color of the first of them."""
    width, height, pixels = image
    out = bytearray(len(pixels))
    for y in range(height):
        for x in range(width):
            to = (y * width + x) * 4
            source = ((y - y % 2) * width + x - x % 2) * 4
            out[to : to + 4] = pixels[source : source + 4]
    return width, height, out


def self_test():
    """Checks that the references pass, and that wrong renders fail."""
    renders = load_renders()
    cases = [("the reference", render, render) for render in renders]
    cases += wrong_pairs(renders)
    results = {}

    def record(mistake, render, other, measured):
        expected = mistake == "the reference"
        right = passes(render, measured) == expected
        count, bad = results.setdefault(mistake, (0, 0))
        results[mistake] = (count + 1, bad + (not right))
        if not right:
            print(
                f"{mistake}: {name_of(render)} against {name_of(other)}: "
                f"{describe(measured)}"
            )

    paths = [(reference_path(a), reference_path(b)) for _, a, b in cases]
    with concurrent.futures.ProcessPoolExecutor() as pool:
        for (mistake, a, b), measured in zip(cases, pool.map(compare_files, paths)):
            record(mistake, a, b, measured)
    for render in renders:
        if render["kind"] == "grain" and render["devicePixelRatio"] == 2:
            image = read_png(reference_path(render))
            measured = compare(image, with_logical_cells(image))
            record("grain cells of logical size", render, render, measured)

    for mistake, (count, bad) in results.items():
        verdict = "pass" if mistake == "the reference" else "fail"
        print(f"{mistake:28} {count - bad} of {count} {verdict}")
    return 1 if any(bad for _, bad in results.values()) else 0


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("folder", nargs="?")
    parser.add_argument("--only", metavar="<glob>")
    parser.add_argument("--skip", metavar="<glob>")
    parser.add_argument("--json", metavar="<file>")
    parser.add_argument("--self-test", action="store_true")
    arguments = parser.parse_args()
    if arguments.self_test:
        return self_test()
    if arguments.folder is None:
        parser.error("name the folder with the renders")
    return check_folder(arguments.folder, arguments.only, arguments.skip, arguments.json)


if __name__ == "__main__":
    sys.exit(main())
