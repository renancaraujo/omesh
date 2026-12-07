/*
Copyright (c) 2024, Renan Araujo

Licensed under Mozilla Public License Version 2.0 - https://github.com/renancaraujo/omesh/blob/main/LICENSE

Contains work from tobspr, Licensed under MIT https://github.com/tobspr/GLSL-Color-Spaces/blob/master/LICENSE
*/

#version 460 core

precision highp float;

#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform vec2 uv00;
uniform vec2 uv11;
uniform vec4 uColor00;
uniform vec4 uColor01;
uniform vec4 uColor10;
uniform vec4 uColor11;
uniform float uInterpolationMode;
uniform float uDebugMode;
uniform float uDitherLsb; // TPDF dither in 8-bit steps, not scaled by alpha (0 = off)

// 1.0 if colors are interpolated smoothly, 0.0 otherwise.
uniform float uSmoothColors;

// The colors of the 8 vertices that surround the patch. Each one is named
// after the patch corner it is next to and the side of the patch it is on.
uniform vec4 uColorWest00;
uniform vec4 uColorEast01;
uniform vec4 uColorWest10;
uniform vec4 uColorEast11;
uniform vec4 uColorNorth00;
uniform vec4 uColorNorth01;
uniform vec4 uColorSouth10;
uniform vec4 uColorSouth11;

// What is in the layer under the patch, with premultiplied alpha. A patch
// replaces what is under it, so it is blended onto this color here.
uniform vec4 uBackground;

out vec4 fragColor;

const float lineThickness = 0.8;

/*
GLSL Color Space Utility Functions
(c) 2015 tobspr

-------------------------------------------------------------------------------

The MIT License (MIT)

Copyright (c) 2015

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

-------------------------------------------------------------------------------

Most formulas / matrices are from:
https://en.wikipedia.org/wiki/SRGB

Some are from:
http://www.chilliant.com/rgb2hsv.html
https://www.fourcc.org/fccyvrgb.php
*/

// Define saturation macro, if not already user-defined
#ifndef saturate
#define saturate(v) clamp(v, 0, 1)
#endif

const float SRGB_GAMMA = 1.0 / 2.2;
const float SRGB_INVERSE_GAMMA = 2.2;
const float SRGB_ALPHA = 0.055;

// Used to convert from linear RGB to XYZ space
const mat3 RGB_2_XYZ = (mat3(0.4124564, 0.2126729, 0.0193339, 0.3575761, 0.7151522, 0.1191920, 0.1804375, 0.0721750, 0.9503041));

// Used to convert from XYZ to linear RGB space
const mat3 XYZ_2_RGB = (mat3(3.2404542, -0.9692660, 0.0556434, -1.5371385, 1.8760108, -0.2040259, -0.4985314, 0.0415560, 1.0572252));

const vec3 LUMA_COEFFS = vec3(0.2126, 0.7152, 0.0722);

// Returns the luminance of a !! linear !! rgb color
float get_luminance(vec3 rgb) {
    return dot(LUMA_COEFFS, rgb);
}

// Converts a linear rgb color to a srgb color (approximated, but fast)
vec3 rgb_to_srgb_approx(vec3 rgb) {
    return pow(rgb, vec3(SRGB_GAMMA));
}

// Converts a srgb color to a rgb color (approximated, but fast)
vec3 srgb_to_rgb_approx(vec3 srgb) {
    return pow(srgb, vec3(SRGB_INVERSE_GAMMA));
}

// Converts a single linear channel to srgb
float linear_to_srgb(float channel) {
    if(channel <= 0.0031308)
        return 12.92 * channel;
    else
        return (1.0 + SRGB_ALPHA) * pow(channel, 1.0 / 2.4) - SRGB_ALPHA;
}

// Converts a single srgb channel to rgb
float srgb_to_linear(float channel) {
    if(channel <= 0.04045)
        return channel / 12.92;
    else
        return pow((channel + SRGB_ALPHA) / (1.0 + SRGB_ALPHA), 2.4);
}

// Converts a linear rgb color to a srgb color (exact, not approximated)
vec3 rgb_to_srgb(vec3 rgb) {
    return vec3(linear_to_srgb(rgb.r), linear_to_srgb(rgb.g), linear_to_srgb(rgb.b));
}

// Converts a srgb color to a linear rgb color (exact, not approximated)
vec3 srgb_to_rgb(vec3 srgb) {
    return vec3(srgb_to_linear(srgb.r), srgb_to_linear(srgb.g), srgb_to_linear(srgb.b));
}

// Converts a color from linear RGB to XYZ space
vec3 rgb_to_xyz(vec3 rgb) {
    return RGB_2_XYZ * rgb;
}

// Converts a color from XYZ to linear RGB space
vec3 xyz_to_rgb(vec3 xyz) {
    return XYZ_2_RGB * xyz;
}

const vec2 D65_WHITE = vec2(0.3127, 0.3290);

// Converts a color from XYZ to xyY space (Y is luminosity)
vec3 xyz_to_xyY(vec3 xyz) {
    float Y = xyz.y;
    float sum = xyz.x + xyz.y + xyz.z;
    if(sum == 0.0) {
        return vec3(D65_WHITE, Y);
    }
    float x = xyz.x / sum;
    float y = xyz.y / sum;
    return vec3(x, y, Y);
}

// Converts a color from xyY space to XYZ space
vec3 xyY_to_xyz(vec3 xyY) {
    float Y = xyY.z;
    float x = Y * xyY.x / xyY.y;
    float z = Y * (1.0 - xyY.x - xyY.y) / xyY.y;
    return vec3(x, Y, z);
}

// Converts a color from linear RGB to xyY space
vec3 rgb_to_xyY(vec3 rgb) {
    vec3 xyz = rgb_to_xyz(rgb);
    return xyz_to_xyY(xyz);
}

// Converts a color from xyY space to linear RGB
vec3 xyY_to_rgb(vec3 xyY) {
    vec3 xyz = xyY_to_xyz(xyY);
    return xyz_to_rgb(xyz);
}

/** End of code from "GLSL Color Space Utility Functions" */

// Oklab color space, by Bjorn Ottosson
// https://bottosson.github.io/posts/oklab/
//
// Colors are interpolated as the non-linear cone responses of Oklab
// (l', m', s'). L, a and b are a linear transformation of these, so
// interpolating either gives the same color.

// Used to convert from linear RGB to cone responses
const mat3 RGB_2_LMS = (mat3(0.4122214708, 0.2119034982, 0.0883024619, 0.5363325363, 0.6806995451, 0.2817188376, 0.0514459929, 0.1073969566, 0.6299787005));

// Used to convert from cone responses to linear RGB
const mat3 LMS_2_RGB = (mat3(4.0767416621, -1.2684380046, -0.0041960863, -3.3077115913, 2.6097574011, -0.7034186147, 0.2309699292, -0.3413193965, 1.7076147010));

// Converts a srgb color to the non-linear cone responses of Oklab.
// Both have premultiplied alpha.
vec4 srgb_to_oklab(vec4 color) {
    vec3 srgb = color.a > 0.0 ? color.rgb / color.a : vec3(0.0);
    vec3 lms = RGB_2_LMS * srgb_to_rgb(srgb);
    return vec4(sign(lms) * pow(abs(lms), vec3(1.0 / 3.0)) * color.a, color.a);
}

// Minimum alpha before unpremultiplying Oklab cone responses. Coons patch
// interpolation can drive alpha toward or below zero while premultiplied
// l', m', s' remain positive; dividing by a near-zero alpha blows up the
// decoded RGB ((x / a)^(3 / 2.4) * a -> +inf) or overflows to NaN.
// Half an 8-bit step keeps every alpha that rounds to >= 1/255 intact while
// zeroing pixels that round to transparent.
const float OKLAB_MIN_ALPHA = 0.5 / 255.0;

// Converts the non-linear cone responses of Oklab to a srgb color.
// Both have premultiplied alpha.
vec4 oklab_to_srgb(vec4 color) {
    float a = clamp(color.a, 0.0, 1.0);
    if(a < OKLAB_MIN_ALPHA) {
        return vec4(0.0);
    }
    vec3 lms = color.xyz / a;
    vec3 rgb = max(LMS_2_RGB * (lms * lms * lms), vec3(0.0));
    return vec4(rgb_to_srgb(rgb) * a, a);
}

// Converts a srgb color to the color space set by uInterpolationMode
vec4 toInterpolationSpace(vec4 color) {
    if(uInterpolationMode == 2.0) {
        return vec4(rgb_to_xyY(color.rgb), color.a);
    } else if(uInterpolationMode == 1.0) {
        return color;
    }
    return srgb_to_oklab(color);
}

// Converts a color in the color space set by uInterpolationMode to srgb
vec4 fromInterpolationSpace(vec4 color) {
    if(uInterpolationMode == 2.0) {
        return vec4(xyY_to_rgb(color.xyz), color.a);
    } else if(uInterpolationMode == 1.0) {
        return color;
    }
    return oklab_to_srgb(color);
}

// Calculates the slope of a color at a vertex from the colors of the
// vertices before and after it. Each channel is calculated separately.
//
// The slope is the average of the differences to both neighbors
// (Catmull-Rom). It is zero if the vertex is a local minimum or maximum, and
// it is limited to 3 times the smallest of the two differences
// (Fritsch-Carlson).
vec4 colorSlope(vec4 before, vec4 current, vec4 after) {
    vec4 a = current - before;
    vec4 b = after - current;
    vec4 slope = (a + b) * 0.5;
    vec4 limit = 3.0 * min(abs(a), abs(b));
    vec4 sameDirection = step(0.0, a * b);
    return sign(slope) * min(abs(slope), limit) * sameDirection;
}

// Cubic Hermite interpolation from p0 to p1, with slopes m0 and m1
vec4 hermite(vec4 p0, vec4 m0, vec4 p1, vec4 m1, float t) {
    float t2 = t * t;
    float t3 = t2 * t;
    return (2.0 * t3 - 3.0 * t2 + 1.0) * p0 + (t3 - 2.0 * t2 + t) * m0 + (-2.0 * t3 + 3.0 * t2) * p1 + (t3 - t2) * m1;
}

// Interpolates the colors of the patch as a Coons patch: each edge is a
// cubic Hermite curve between the colors of two corners, and the colors
// inside the patch are a blend of the four edges.
vec4 cubicColor(vec2 t) {
    vec4 c00 = toInterpolationSpace(uColor00);
    vec4 c01 = toInterpolationSpace(uColor01);
    vec4 c10 = toInterpolationSpace(uColor10);
    vec4 c11 = toInterpolationSpace(uColor11);

    vec4 dx00 = colorSlope(toInterpolationSpace(uColorWest00), c00, c01);
    vec4 dx01 = colorSlope(c00, c01, toInterpolationSpace(uColorEast01));
    vec4 dx10 = colorSlope(toInterpolationSpace(uColorWest10), c10, c11);
    vec4 dx11 = colorSlope(c10, c11, toInterpolationSpace(uColorEast11));

    vec4 dy00 = colorSlope(toInterpolationSpace(uColorNorth00), c00, c10);
    vec4 dy01 = colorSlope(toInterpolationSpace(uColorNorth01), c01, c11);
    vec4 dy10 = colorSlope(c00, c10, toInterpolationSpace(uColorSouth10));
    vec4 dy11 = colorSlope(c01, c11, toInterpolationSpace(uColorSouth11));

    vec4 top = hermite(c00, dx00, c01, dx01, t.x);
    vec4 bottom = hermite(c10, dx10, c11, dx11, t.x);
    vec4 left = hermite(c00, dy00, c10, dy10, t.y);
    vec4 right = hermite(c01, dy01, c11, dy11, t.y);
    vec4 corners = mix(mix(c00, c01, t.x), mix(c10, c11, t.x), t.y);

    vec4 mixed = mix(top, bottom, t.y) + mix(left, right, t.x) - corners;
    mixed.a = clamp(mixed.a, 0.0, 1.0);
    return fromInterpolationSpace(mixed);
}

// Interpolates the colors of the four corners of the patch bilinearly
vec4 linearColor(vec2 t) {
    vec4 top = mix(toInterpolationSpace(uColor00), toInterpolationSpace(uColor01), t.x);
    vec4 bottom = mix(toInterpolationSpace(uColor10), toInterpolationSpace(uColor11), t.x);
    return fromInterpolationSpace(mix(top, bottom, t.y));
}

void fragment(vec2 uv, vec2 pos, inout vec4 color) {
    vec2 uvInSquare = (uv - uv00) / (uv11 - uv00);

    if(uSmoothColors != 0.0) {
        color = cubicColor(uvInSquare);
    } else {
        color = linearColor(uvInSquare);
    }
}

void debugMode(vec2 uv, vec2 pos, inout vec4 color) {
    vec2 fragCoord = gl_FragCoord.xy;
    float rectWidth = uSize.x / float(uDebugMode);
    float rectHeight = uSize.y / float(uDebugMode);
    float gridX = floor(fragCoord.x / rectWidth) * rectWidth + rectWidth / 2.0;
    float gridY = floor(fragCoord.y / rectHeight) * rectHeight + rectHeight / 2.0;
    float distToCenter = distance(fragCoord, vec2(gridX, gridY));
    float radius = lineThickness * 1;
    if(distToCenter < radius) {
        color = vec4(1.0 - color.rgb, 1.0);
    }
}

// Dave Hoskins, "Hash without Sine" (MIT). Float-only: SkSL / GLES safe.
// Two independent uniform [0,1) samples per pixel; their difference gives
// exact zero-mean triangular-PDF white noise in (-1, 1) without the periodic
// diagonal streaks of IGN (which moire when Impeller warps a patch snapshot).
vec2 ditherHash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

void main() {
    vec2 pos = FlutterFragCoord().xy;
    vec2 uv = pos / uSize;
    vec4 color;

    fragment(uv, pos, color);
    color += uBackground * (1.0 - color.a);
    if(uDebugMode > 0.0) {
        debugMode(uv, pos, color);
    }
    if(uDitherLsb > 0.0) {
        // Last, and not scaled by alpha: it targets the 8-bit premultiplied store.
        vec2 h = ditherHash22(mod(floor(pos), 4096.0));
        float d = h.x - h.y;
        // Keep the noise inside [0, alpha], but never pull a channel past its
        // own value: lab and xyY can give translucent rgb above alpha, and
        // that must stay as it is with dither off.
        vec3 lo = min(color.rgb, vec3(0.0));
        vec3 hi = max(color.rgb, vec3(color.a));
        color.rgb = clamp(color.rgb + d * uDitherLsb / 255.0, lo, hi);
    }
    fragColor = color;
}
