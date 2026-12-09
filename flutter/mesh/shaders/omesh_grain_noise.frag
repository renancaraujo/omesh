// Grain noise, drawn over the painted rect with BlendMode.modulate between
// the strength pass and the color pass of the mesh. One noise value per
// physical pixel, in 0..1, with alpha 0.
#version 460 core
precision highp float;
#include <flutter/runtime_effect.glsl>

uniform vec2 uOrigin; // rect top-left, logical px
uniform float uDpr;   // physical px per logical px
uniform float uSeed;  // [0, 1000)

out vec4 fragColor;

float hash13(vec3 p3) {
    p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yxz + 33.33);
    return fract((p3.x + p3.y) * p3.z + (p3.y + p3.z) * p3.x);
}
// Uniform [0,1) -> triangular PDF [-1,1].
float toTriangular(float v) {
    float o = v * 2.0 - 1.0;
    return sign(o) * (1.0 - sqrt(1.0 - abs(o)));
}

void main() {
    vec2 cell = mod(floor((FlutterFragCoord().xy - uOrigin) * uDpr), 4096.0);
    float n = toTriangular(hash13(vec3(cell, uSeed + 0.5)));
    // Alpha 0: modulated over the strength pass, it leaves the layer clear
    // for the color pass that goes under it.
    fragColor = vec4(vec3(0.5 + 0.5 * n), 0.0);
}
