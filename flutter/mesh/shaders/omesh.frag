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

// Patch corner colors, pre-converted on the CPU into the space selected by
// uInterpolationMode (with premultiplied alpha).
uniform vec4 uColor00;
uniform vec4 uColor01;
uniform vec4 uColor10;
uniform vec4 uColor11;
uniform float uInterpolationMode;
uniform float uDitherLsb; // TPDF dither in 8-bit steps, not scaled by alpha (0 = off)
uniform float uGrainScatter; // max color-lookup jitter in px (0 = off)
uniform float uGrainSeed;    // [0, 1000)
// 0 draws the mesh color, 1 the grain strength, 2 the color under the grain.
uniform float uGrainPass;
uniform float uGrainAmount;  // grain peak, fraction of full scale
uniform vec3 uGrainWeights;  // grain weight in shadows, midtones, highlights
// The background color of the mesh, premultiplied, and the grain strength
// its rectangle stores in the strength pass. Both are 0 without one.
uniform vec4 uGrainBackground;
uniform vec3 uGrainBackgroundStrength;

// 1.0 if colors are interpolated smoothly, 0.0 otherwise.
uniform float uSmoothColors;

// Per-corner horizontal and vertical cubic Hermite slopes in the interpolation
// space, precomputed on the CPU with Fritsch-Carlson clamping.
uniform vec4 uDx00;
uniform vec4 uDx01;
uniform vec4 uDx10;
uniform vec4 uDx11;
uniform vec4 uDy00;
uniform vec4 uDy01;
uniform vec4 uDy10;
uniform vec4 uDy11;

out vec4 fragColor;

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

const float SRGB_ALPHA = 0.055;

// Used to convert from XYZ to linear RGB space
const mat3 XYZ_2_RGB = (mat3(3.2404542, -0.9692660, 0.0556434, -1.5371385, 1.8760108, -0.2040259, -0.4985314, 0.0415560, 1.0572252));

// Converts a single extended linear sRGB channel to extended sRGB, mirroring
// around zero for negative out-of-gamut values (IEC 61966-2-2).
float linear_to_srgb(float channel) {
    float absChannel = abs(channel);
    float srgb = absChannel <= 0.0031308
        ? 12.92 * absChannel
        : (1.0 + SRGB_ALPHA) * pow(absChannel, 1.0 / 2.4) - SRGB_ALPHA;
    return channel < 0.0 ? -srgb : srgb;
}

// Converts an extended linear sRGB color to extended sRGB (exact).
vec3 rgb_to_srgb(vec3 rgb) {
    return vec3(linear_to_srgb(rgb.r), linear_to_srgb(rgb.g), linear_to_srgb(rgb.b));
}

// Converts a color from XYZ to linear RGB space
vec3 xyz_to_rgb(vec3 xyz) {
    return XYZ_2_RGB * xyz;
}

// Converts a color from xyY space to XYZ space
vec3 xyY_to_xyz(vec3 xyY) {
    float Y = xyY.z;
    float x = Y * xyY.x / xyY.y;
    float z = Y * (1.0 - xyY.x - xyY.y) / xyY.y;
    return vec3(x, Y, z);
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
// (l', m', s'). For bilinear mixing (uSmoothColors == 0.0), (L, a, b) is a
// linear transform of (l', m', s') so either gives the same color. For cubic
// smoothing (uSmoothColors != 0.0), per-channel extrema zeroing and
// Fritsch-Carlson clamping are nonlinear, so (l', m', s') and (L, a, b) do
// not give the same color; we use (l', m', s') to match the native mesh
// gradient of macOS 26.

// Used to convert from cone responses to linear RGB
const mat3 LMS_2_RGB = (mat3(4.0767416621, -1.2684380046, -0.0041960863, -3.3077115913, 2.6097574011, -0.7034186147, 0.2309699292, -0.3413193965, 1.7076147010));

// Minimum alpha before unpremultiplying Oklab cone responses. Coons patch
// interpolation can drive alpha toward or below zero while premultiplied
// l', m', s' remain positive; dividing by a near-zero alpha blows up the
// decoded RGB ((x / a)^(3 / 2.4) * a -> +inf) or overflows to NaN.
// Half an 8-bit step keeps every alpha that rounds to >= 1/255 intact while
// zeroing pixels that round to transparent.
const float OKLAB_MIN_ALPHA = 0.5 / 255.0;

// Converts the non-linear cone responses of Oklab to an extended sRGB color.
// Both have premultiplied alpha.
vec4 oklab_to_srgb(vec4 color) {
    float a = clamp(color.a, 0.0, 1.0);
    if(a < OKLAB_MIN_ALPHA) {
        return vec4(0.0);
    }
    vec3 lms = color.xyz / a;
    vec3 rgb = LMS_2_RGB * (lms * lms * lms);
    return vec4(rgb_to_srgb(rgb) * a, a);
}

// Converts a CIELAB color back to RGB (matches pre-Oklab OMeshColorSpace.lab).
float f2(float t) {
    float d = 6.0 / 29.0;
    return t > d ? t * t * t : 3.0 * d * d * (t - 4.0 / 29.0);
}

vec3 lab_to_xyz(vec3 lab) {
    float Xn = 0.950489;  // reference white
    float Yn = 1.0;
    float Zn = 0.825188;
    float X = Xn * f2((lab.x + 16.0) / 116.0 + lab.y / 500.0);
    float Y = Yn * f2((lab.x + 16.0) / 116.0);
    float Z = Zn * f2((lab.x + 16.0) / 116.0 - lab.z / 200.0);
    return vec3(X, Y, Z);
}

vec3 lab_to_rgb(vec3 lab) {
    return xyz_to_rgb(lab_to_xyz(lab));
}

// Converts a color in the color space set by uInterpolationMode to sRGB
vec4 fromInterpolationSpace(vec4 color) {
    if(uInterpolationMode == 3.0) {
        return oklab_to_srgb(color);
    } else if(uInterpolationMode == 2.0) {
        return vec4(xyY_to_rgb(color.xyz), color.a);
    } else if(uInterpolationMode == 1.0) {
        return color;
    }
    return vec4(lab_to_rgb(color.xyz), color.a);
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
    vec4 top = hermite(uColor00, uDx00, uColor01, uDx01, t.x);
    vec4 bottom = hermite(uColor10, uDx10, uColor11, uDx11, t.x);
    vec4 left = hermite(uColor00, uDy00, uColor10, uDy10, t.y);
    vec4 right = hermite(uColor01, uDy01, uColor11, uDy11, t.y);
    vec4 corners = mix(mix(uColor00, uColor01, t.x), mix(uColor10, uColor11, t.x), t.y);

    vec4 mixed = mix(top, bottom, t.y) + mix(left, right, t.x) - corners;
    mixed.a = clamp(mixed.a, 0.0, 1.0);
    return fromInterpolationSpace(mixed);
}

// Interpolates the colors of the four corners of the patch bilinearly
vec4 linearColor(vec2 t) {
    vec4 top = mix(uColor00, uColor01, t.x);
    vec4 bottom = mix(uColor10, uColor11, t.x);
    return fromInterpolationSpace(mix(top, bottom, t.y));
}

void fragment(vec2 uv, vec2 pos, inout vec4 color) {
    vec2 uvInSquare = (uv - uv00) / (uv11 - uv00);
    if(uGrainScatter > 0.0) {
        // Jittered lookups near a patch edge must not extrapolate past it.
        uvInSquare = clamp(uvInSquare, 0.0, 1.0);
    }

    if(uSmoothColors != 0.0) {
        color = cubicColor(uvInSquare);
    } else {
        color = linearColor(uvInSquare);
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
// Dave Hoskins, "Hash without Sine" (MIT). Float-only: SkSL / GLES 1.00 safe.
vec3 grainHash33(vec3 p3) {
    p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}
// Uniform [0,1) -> triangular PDF [-1,1].
float toTriangular(float v) {
    float o = v * 2.0 - 1.0;
    return sign(o) * (1.0 - sqrt(1.0 - abs(o)));
}

float grainResponse3(float y, vec3 w) {
    float lo = mix(w.x, w.y, smoothstep(0.0, 0.5, y));
    return mix(lo, w.z, smoothstep(0.5, 1.0, y));
}

// Twice the most the grain moves each channel of a premultiplied color.
// The grain is weighted by brightness, and each channel moves at most its
// distance to 0 or 1, so nothing is clipped and the average color stays
// where it was. A channel outside 0..1, as translucent lab and xyY meshes
// give, keeps its value.
vec3 grainRange(vec4 color) {
    if(color.a <= 0.0) {
        return vec3(0.0);
    }
    vec3 c = color.rgb / color.a;
    vec3 lo = min(c, vec3(0.0));
    vec3 hi = max(c, vec3(1.0));
    float y = dot(clamp(c, 0.0, 1.0), vec3(0.2126, 0.7152, 0.0722));
    float s = max(0.0, uGrainAmount * grainResponse3(y, uGrainWeights));
    vec3 g = min(vec3(s), min(c - lo, hi - c));
    return 2.0 * color.a * g;
}

// The grain strength the patch stores, for its premultiplied color.
// The grain follows the color the patch gives over the background color:
// with the strength of the background under the patch, the pixel gets the
// grain of that color. The strength is a whole number of the 8-bit steps a
// layer stores, so the color pass takes away exactly half of what the
// strength pass stored. Without dither it is an even number of steps, so
// the color pass, half a strength lower, moves by whole steps and rounds as
// the color does. The dither of the color pass moves it by up to uDitherLsb
// steps and is cut off at 0, so the strength is at most twice the patch
// color less one dither step. The color pass then stays at least a quarter
// of a dither step above 0, where little of the dither is cut off.
vec3 grainStrength(vec4 color) {
    if(color.a <= 0.0) {
        return vec3(0.0);
    }
    float under = 1.0 - color.a;
    vec3 strength = grainRange(color + under * uGrainBackground) -
        under * uGrainBackgroundStrength;
    float steps = uDitherLsb > 0.0 ? 1.0 : 2.0;
    vec3 most = 2.0 * color.rgb * 255.0 - uDitherLsb;
    strength = steps * floor(min(strength * 255.0, most) / steps + 0.5);
    return max(strength, vec3(0.0)) / 255.0;
}

void main() {
    vec2 pos = FlutterFragCoord().xy;
    vec2 lookup = pos;
    if(uGrainScatter > 0.0) {
        vec3 h = grainHash33(vec3(mod(floor(pos), 4096.0), uGrainSeed + 0.5));
        lookup += vec2(toTriangular(h.x), toTriangular(h.y)) * uGrainScatter;
    }
    vec2 uv = lookup / uSize;
    vec4 color;

    fragment(uv, lookup, color);
    if(uGrainPass > 0.0) {
        // Grain in three draws inside the mesh layer. The strength pass
        // stores the strength with the mesh alpha, without dither. Noise in
        // 0..1 with alpha 0 multiplies it. The color pass, half a strength
        // lower, then goes under it. The layer ends with
        // color + strength * (noise - 0.5).
        vec3 strength = grainStrength(color);
        if(uGrainPass < 1.5) {
            fragColor = vec4(strength, color.a);
            return;
        }
        color.rgb -= 0.5 * strength;
    }
    if(uDitherLsb > 0.0) {
        // Last, and not scaled by alpha: it targets the 8-bit premultiplied store.
        vec2 h = ditherHash22(mod(floor(pos), 4096.0));
        float d = h.x - h.y;
        // Keep the noise inside [0, alpha], but never pull a channel past its
        // own value: lab, oklab, and xyY can give translucent rgb above alpha,
        // and that must stay as it is with dither off.
        vec3 lo = min(color.rgb, vec3(0.0));
        vec3 hi = max(color.rgb, vec3(color.a));
        color.rgb = clamp(color.rgb + d * uDitherLsb / 255.0, lo, hi);
    }
    fragColor = color;
}
