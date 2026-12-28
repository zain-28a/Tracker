// Liquid glass: refracts the backdrop through the bevelled rim of a glass slab.
//
// Used as ImageFilter.shader on a backdrop layer (Impeller only). The outline is
// one signed distance field: a rounded rectangle, optionally with a round cradle
// carved out of it by a smooth subtraction. Inside a band along the outline (the
// bezel) the surface curves down as a squircle; a vertical ray meeting it bends
// by Snell's law, so each pixel shows the backdrop from further in. The same
// surface normal gives the specular and the rim, so light follows the shape.
//
// The maths is mirrored in Dart: lib/ui/glass/glass_geometry.dart (the field)
// and lib/ui/glass/glass_optics.dart (refraction and light). Change both.
//
// The engine fills the first vec2 and the first sampler, so their order is
// fixed. All lengths are in physical pixels. No ternaries: a Mali Vulkan
// compiler gets them wrong; step() and mix() are used instead.

#version 460 core

#include <flutter/runtime_effect.glsl>

precision highp float;

// Set by the engine: size of the backdrop texture.
uniform vec2 uSize;
// Optical outline: left, top, width, height. Sides that bleed lie off screen.
uniform vec4 uRect;
uniform float uRadius;
// Cradle: centre x, centre y, radius (0 = none), smoothing.
uniform vec4 uCradle;
// Where the optics fade out toward an open side: x0, x1, y0, y1 (0 at x0, 1 at x1).
uniform vec4 uFade;
// Bezel depth, largest shift, chromatic split (fraction), blur sigma.
uniform vec4 uOptics;
// Surface tint, not premultiplied.
uniform vec4 uTint;
// Direction toward the light (unit), light strength, one logical pixel.
uniform vec4 uLight;
// Touch light: x, y, radius, strength.
uniform vec4 uTouch;
// Backdrop saturation, shade on the side away from the light.
uniform vec2 uTone;
// Set by the engine: the backdrop.
uniform sampler2D uBackdrop;

out vec4 fragColor;

const float IOR = 1.5;
const float BASE = 0.35;          // glass below the bezel, in bezel heights
const float SHIFT_PEAK = 0.7477;  // largest value of the refraction curve
const float LIGHT_Z = 0.9;        // height of the light over the surface
const int TAPS = 9;

vec4 backdrop(vec2 pixel) {
  vec2 uv = clamp(pixel / uSize, vec2(0.0), vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return texture(uBackdrop, uv);
}

// Signed distance to the outline, negative inside.
float shapeDistance(vec2 p) {
  vec2 halfSize = uRect.zw * 0.5;
  vec2 q = abs(p - uRect.xy - halfSize) - (halfSize - uRadius);
  float slab = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - uRadius;
  float disc = length(p - uCradle.xy) - uCradle.z;
  float k = max(uCradle.w, 0.001);
  float m = max(k - abs(-slab - disc), 0.0) / k;
  float carved = m * m * k * 0.25 - min(-slab, disc);
  return mix(slab, carved, step(0.001, uCradle.z));
}

// Height of the bezel at t: 0 at the outline, 1 where it meets the flat top.
float bezelHeight(float t) {
  float u = 1.0 - t;
  return sqrt(sqrt(max(1.0 - u * u * u * u, 0.0)));
}

float bezelSlope(float t) {
  float u = 1.0 - t;
  float h = max(bezelHeight(t), 0.001);
  return (u * u * u) / (h * h * h);
}

// Lateral offset of a vertical ray refracted at t, 0 to 1.
float refraction(float t) {
  float x = clamp(t, 0.01, 1.0);
  float s = bezelSlope(x);
  float cos1 = 1.0 / sqrt(1.0 + s * s);
  float sin1 = s * cos1;
  float sin2 = sin1 / IOR;
  float cos2 = sqrt(1.0 - sin2 * sin2);
  float bend = (sin1 * cos2 - cos1 * sin2) / (cos1 * cos2 + sin1 * sin2);
  return bend * (BASE + bezelHeight(x)) / SHIFT_PEAK;
}

float pow6(float x) {
  float x2 = x * x;
  return x2 * x2 * x2;
}

// Highlight of a light over the bezel, less what the flat top already returns.
float highlight(vec3 surface, vec2 direction) {
  vec3 light = normalize(vec3(direction, LIGHT_Z));
  return max(pow6(max(dot(surface, light), 0.0)) - pow6(light.z), 0.0);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;

  float raw = shapeDistance(frag);
  vec2 gradient = vec2(
      shapeDistance(frag + vec2(0.5, 0.0)) - shapeDistance(frag - vec2(0.5, 0.0)),
      shapeDistance(frag + vec2(0.0, 0.5)) - shapeDistance(frag - vec2(0.0, 0.5)));
  // The smooth subtraction is not an exact distance: divide by its slope.
  float steepness = max(length(gradient), 0.02);
  vec2 normal = gradient / steepness;
  float inside = -raw / steepness;
  float cover = clamp(inside + 0.5, 0.0, 1.0);

  vec2 along = clamp((frag - uFade.xz) / (uFade.yw - uFade.xz), 0.0, 1.0);
  along = along * along * (3.0 - 2.0 * along);
  float optic = along.x * along.y;

  float t = clamp(inside / max(uOptics.x, 0.001), 0.0, 1.0);
  float edge = 1.0 - t;

  // Nine taps. On the flat glass they cover a small disc and soften the
  // backdrop a little. Where it bends they line up along the bend instead, one
  // per step of the spectrum: red is carried furthest, blue least.
  vec2 shift = -normal * refraction(t) * uOptics.y * optic;
  float split = clamp(length(shift) * uOptics.z / uLight.w, 0.0, 1.0);
  vec2 spoke = vec2(1.0, 0.0);
  vec3 sum = vec3(0.0);
  vec3 weight = vec3(0.0);
  float alpha = 0.0;
  for (int i = 0; i < TAPS; i++) {
    float n = float(i);
    float hue = n * 0.25 - 1.0;
    float reach = sqrt((n + 0.5) / float(TAPS)) * 2.0 * uOptics.w * (1.0 - split);
    vec4 tap = backdrop(frag + shift * (1.0 + uOptics.z * hue * split) + spoke * reach);
    vec3 band = vec3(max(hue, 0.0), 1.0 - abs(hue), max(-hue, 0.0));
    vec3 w = mix(vec3(0.4), band, split);
    sum += tap.rgb * w;
    weight += w;
    alpha += tap.a;
    // Golden angle: the taps cover the disc evenly.
    spoke = mat2(-0.73737, 0.67549, -0.67549, -0.73737) * spoke;
  }
  vec3 color = sum / weight;
  alpha /= float(TAPS);

  float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = clamp(mix(vec3(luma), color, uTone.x), 0.0, 1.0);
  color = mix(color, uTint.rgb, uTint.a);

  // Light from the surface normal of the bezel.
  vec3 surface = normalize(vec3(normal * min(bezelSlope(max(t, 0.001)) * 0.6, 6.0), 1.0));
  float facing = dot(normal, uLight.xy);
  float line = max(1.0 - max(inside / uLight.w - 0.4, 0.0) / 1.1, 0.0);
  float white = highlight(surface, uLight.xy) * 0.68
      + highlight(surface, -uLight.xy) * 0.29
      + edge * edge * edge * 0.16
      + edge * edge * 0.05
      + line * (0.12 + 0.6 * max(facing, 0.0) + 0.3 * max(-facing, 0.0));
  white = clamp(white * uLight.z, 0.0, 1.0) * optic;
  float shade = uTone.y * edge * edge * max(-facing, 0.0) * optic;

  // Touch light: a soft pool under the finger that also catches the rim.
  float pool = clamp(1.0 - length(frag - uTouch.xy) / max(uTouch.z, 0.001), 0.0, 1.0);
  pool = pool * pool * uTouch.w;
  float touch = clamp(pool * (0.16 + 0.5 * line * optic), 0.0, 1.0);

  color *= 1.0 - shade;
  color = mix(color, vec3(1.0), white);
  color = mix(color, vec3(1.0), touch);

  // Premultiplied: the backdrop is opaque except behind a transparent window.
  float glassAlpha = max(alpha, max(uTint.a, white));
  vec4 glass = vec4(min(color, vec3(glassAlpha)), glassAlpha);
  fragColor = mix(backdrop(frag), glass, cover);
}
