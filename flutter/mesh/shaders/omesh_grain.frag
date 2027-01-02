// Scatter and grain over the finished picture of a gradient.
#version 460 core
precision highp float;
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;        // gradient size, logical px
uniform float uPixelRatio; // physical px per logical px
uniform float uAmount;     // grain peak, fraction of full scale
uniform float uScatter;    // most a lookup moves on each axis, logical px (0 = off)
uniform vec3 uWeights;     // grain weight in shadows, midtones and highlights
uniform float uSeed;       // [0, 997)
uniform sampler2D uImage;  // the picture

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

void main() {
    vec2 pos = FlutterFragCoord().xy;
    // One cell per physical pixel.
    vec2 cell = mod(floor(pos * uPixelRatio), 4096.0);
    if (uScatter > 0.0) {
        vec3 h = hash33(vec3(cell, uSeed + 0.5));
        pos += vec2(toTriangular(h.x), toTriangular(h.y)) * uScatter;
        // A lookup past an edge folds back inside, so the edge pixels are not
        // repeated in a line along it.
        pos = uSize - abs(uSize - abs(pos));
    }
    vec4 color = texture(uImage, clamp(pos / uSize, 0.0, 1.0));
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
