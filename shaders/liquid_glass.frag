// Liquid glass backdrop shader.
//
// This is the minimal valid body: it returns the backdrop unchanged. The glass
// engineer replaces the body with the refraction, rim light and chromatic split.
// The first sampler and the first vec2 are filled in by the engine when the
// program is used through ImageFilter.shader, so their order must not change.

#version 460 core

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform sampler2D uBackdrop;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  fragColor = texture(uBackdrop, uv);
}
