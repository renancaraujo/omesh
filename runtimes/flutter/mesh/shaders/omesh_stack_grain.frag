// Scatter and grain over a finished stack of meshes. The stack is an image,
// bound with setImageSampler, and this shader is drawn over the painted rect
// with drawRect.
#version 460 core
precision highp float;
#include <flutter/runtime_effect.glsl>

uniform vec2 uOrigin;     // rect top-left, logical px
uniform float uDpr;       // physical px per logical px
uniform float uAmount;    // grain peak, fraction of full scale
uniform vec3 uWeights;    // grain weight in shadows, midtones and highlights
uniform float uSeed;      // [0, 997)
uniform vec2 uImageSize;  // image size, image px
uniform vec2 uImageScale; // image px per logical px, at most uDpr
uniform float uScatter;   // most a lookup moves on each axis, logical px (0 = off)
uniform sampler2D uImage;

out vec4 fragColor;

// Dave Hoskins, "Hash without Sine" (MIT). Float-only: SkSL / GLES safe.
float hash13(vec3 p3) {
    p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.x + p3.y) * p3.z + (p3.y + p3.z) * p3.x);
}

// Dave Hoskins, "Hash without Sine" (MIT). Float-only: SkSL / GLES safe.
vec3 hash33(vec3 p3) {
    p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.xxy + p3.yxx) * p3.zyx);
}

// Uniform [0,1) -> triangular PDF [-1,1].
float toTriangular(float v) {
    float o = v * 2.0 - 1.0;
    return sign(o) * (1.0 - sqrt(1.0 - abs(o)));
}

float grainResponse(float y, vec3 w) {
    float lo = mix(w.x, w.y, smoothstep(0.0, 0.5, y));
    return mix(lo, w.z, smoothstep(0.5, 1.0, y));
}

// The image at px, in image pixels. Between the centers of image pixels, as
// when the image is drawn larger than it is, the four around px are blended.
vec4 sampleImage(vec2 px) {
    vec2 p = clamp(px, vec2(0.5), uImageSize - 0.5) - 0.5;
    vec2 texel = 1.0 / uImageSize;
    vec2 nearest = floor(p + 0.5);
    vec2 off = abs(p - nearest);
    if (max(off.x, off.y) < 1.0 / 256.0) {
        return texture(uImage, (nearest + 0.5) * texel);
    }
    vec2 i = floor(p);
    vec2 f = p - i;
    vec4 a = texture(uImage, (i + vec2(0.5, 0.5)) * texel);
    vec4 b = texture(uImage, (i + vec2(1.5, 0.5)) * texel);
    vec4 c = texture(uImage, (i + vec2(0.5, 1.5)) * texel);
    vec4 d = texture(uImage, (i + vec2(1.5, 1.5)) * texel);
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void main() {
    vec2 local = FlutterFragCoord().xy - uOrigin;
    vec2 cell = mod(floor(local * uDpr), 4096.0);
    vec2 px = local * uImageScale;
    if (uScatter > 0.0) {
        vec3 h = hash33(vec3(cell, uSeed + 0.5));
        px += vec2(toTriangular(h.x), toTriangular(h.y)) * uScatter * uImageScale;
        // A lookup past an edge folds back inside, so the edge pixels are not
        // repeated in a line along it.
        px = uImageSize - abs(uImageSize - abs(px));
        px = clamp(px, vec2(0.5), uImageSize - 0.5);
        // The offset is random, so at full size the nearest pixel will do,
        // which is one lookup instead of four.
        if (uImageScale.x >= uDpr && uImageScale.y >= uDpr) {
            px = floor(px) + 0.5;
        }
    }
    vec4 color = sampleImage(px);
    if (color.a > 0.0) {
        // Each channel moves at most its distance to 0 or 1, so nothing is
        // clipped and the average color stays where it was. A channel
        // outside 0..1 keeps its value.
        vec3 c = color.rgb / color.a;
        vec3 lo = min(c, vec3(0.0));
        vec3 hi = max(c, vec3(1.0));
        float y = dot(clamp(c, 0.0, 1.0), vec3(0.2126, 0.7152, 0.0722));
        float s = max(0.0, uAmount * grainResponse(y, uWeights));
        float n = toTriangular(hash13(vec3(cell, uSeed + 0.5)));
        c += min(vec3(s), min(c - lo, hi - c)) * n;
        color.rgb = c * color.a;
    }
    fragColor = color;
}
