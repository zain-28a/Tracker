// A drop of liquid glass over a row of labels: it bends, enlarges and splits
// the colours of an image of what lies under it, and lights its own edge.
//
// Used as a paint shader over a picture of the row (lib/ui/glass/liquid), not
// as a backdrop filter: it needs no second read of the screen and runs on
// every renderer. The outline is one signed distance field: two round ends of
// their own size and the sides between them, leaned, kept inside the bar and
// carved by the button's cradle with a smooth subtraction. Bezel, refraction
// and rim light are those of liquid_glass.frag.
//
// Where the ends are comes from lib/ui/glass/liquid/drop_shape.dart, which also
// knows the drop's area. All lengths are in logical pixels. No ternaries, see liquid_glass.frag.

#version 460 core

#include <flutter/runtime_effect.glsl>

precision highp float;

// The image under the drop: left, top, width, height.
uniform vec4 uImage;
// The ends: left x, left radius, right x, right radius.
uniform vec4 uEnds;
// Middle height of the drop, lean (sideways per pixel down), bar width, bar height.
uniform vec4 uPose;
// How far the sides bulge; the cradle: centre x, centre y, radius (0 = none).
uniform vec4 uWalls;
// Bezel depth, largest shift, chromatic split (fraction), enlargement.
uniform vec4 uOptics;
// Direction toward the light (unit), rim at its best, one physical pixel.
uniform vec4 uLight;
// White on the face at the top and at the bottom, haze over the bezel, how
// softly the cradle cuts in.
uniform vec4 uTone;
// Light of the button: strength, its radius; shadow around the drop; 1 where
// the renderer stores images upside down.
uniform vec4 uGlow;
uniform sampler2D uRow;

out vec4 fragColor;

const float IOR = 1.5;
const float BASE = 0.35;
const float SHIFT_PEAK = 0.7477;
const float COUNTER_LIGHT = 0.3;
const float RIM_SIDE = 0.1;
const float WALL = 2.5;           // least space to the bar's edge
const float WALL_SOFTNESS = 5.0;
const int TAPS = 7;

vec4 row(vec2 p) {
  vec2 uv = clamp((p - uImage.xy) / uImage.zw, vec2(0.0), vec2(1.0));
  uv.y = mix(uv.y, 1.0 - uv.y, uGlow.w);
  return texture(uRow, uv);
}

float softMax(float a, float b, float k) {
  float h = max(k - abs(a - b), 0.0) / k;
  return max(a, b) + h * h * k * 0.25;
}

// Signed distance to the drop, negative inside.
float dropDistance(vec2 p) {
  vec2 q = vec2(p.x - uPose.y * (p.y - uPose.x) - uEnds.x, abs(p.y - uPose.x));
  float span = max(uEnds.z - uEnds.x, 0.001);
  float s = clamp((uEnds.y - uEnds.w) / span, -0.999, 0.999);
  float c = sqrt(1.0 - s * s);
  float along = q.x * c - q.y * s;
  float left = length(q) - uEnds.y;
  float right = length(q - vec2(span, 0.0)) - uEnds.w;
  // The sides swell a little between the ends, as a liquid's skin does.
  float way = clamp(along / (c * span), 0.0, 1.0);
  float bump = 4.0 * way * (1.0 - way);
  float side = q.y * c + q.x * s - uEnds.y - uWalls.x * bump * bump;
  float d = mix(left, side, step(0.0, along));
  d = mix(d, right, step(c * span, along));

  vec2 halfSize = uPose.zw * 0.5;
  float r = min(halfSize.x, halfSize.y);
  vec2 w = abs(p - halfSize) - (halfSize - r);
  float bar = length(max(w, 0.0)) + min(max(w.x, w.y), 0.0) - r;
  d = softMax(d, bar + WALL, WALL_SOFTNESS);

  float cradle = uWalls.w - length(p - uWalls.yz);
  return mix(d, softMax(d, cradle, uTone.w), step(0.001, uWalls.w));
}

float bezelHeight(float t) {
  float u = 1.0 - t;
  return sqrt(sqrt(max(1.0 - u * u * u * u, 0.0)));
}

float refraction(float t) {
  float x = clamp(t, 0.01, 1.0);
  float u = 1.0 - x;
  float h = max(bezelHeight(x), 0.001);
  float s = (u * u * u) / (h * h * h);
  float cos1 = 1.0 / sqrt(1.0 + s * s);
  float sin1 = s * cos1;
  float sin2 = sin1 / IOR;
  float cos2 = sqrt(1.0 - sin2 * sin2);
  float bend = (sin1 * cos2 - cos1 * sin2) / (cos1 * cos2 + sin1 * sin2);
  return bend * (BASE + h) / SHIFT_PEAK;
}

// Lays white of the given strength over a premultiplied colour.
vec4 whiten(vec4 color, float white) {
  return color * (1.0 - white) + vec4(white);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float raw = dropDistance(p);
  vec2 gradient = vec2(
      dropDistance(p + vec2(0.25, 0.0)) - dropDistance(p - vec2(0.25, 0.0)),
      dropDistance(p + vec2(0.0, 0.25)) - dropDistance(p - vec2(0.0, 0.25))) * 2.0;
  float steepness = max(length(gradient), 0.05);
  vec2 normal = gradient / steepness;
  float inside = -raw / steepness;
  float cover = clamp(inside / uLight.w + 0.5, 0.0, 1.0);

  // Outside: the row itself, a touch darker close to the drop, below it most.
  vec4 bare = row(p);
  float shadow = uGlow.z * exp(min(inside, 0.0) / 3.5) * (0.55 + 0.45 * normal.y);
  bare = vec4(bare.rgb * (1.0 - shadow), bare.a + (1.0 - bare.a) * shadow);

  // Inside: the row through the glass.
  float t = clamp(inside / max(uOptics.x, 0.001), 0.0, 1.0);
  float edge = 1.0 - t;
  vec2 middle = vec2((uEnds.x + uEnds.z) * 0.5, uPose.x);
  vec2 source = middle + (p - middle) / uOptics.w;
  vec2 shift = -normal * refraction(t) * uOptics.y;
  vec3 sum = vec3(0.0);
  vec3 weight = vec3(0.0);
  float alpha = 0.0;
  for (int i = 0; i < TAPS; i++) {
    float hue = float(i) / float(TAPS - 1) * 2.0 - 1.0;
    vec4 tap = row(source + shift * (1.0 + uOptics.z * hue));
    vec3 band = vec3(max(hue, 0.0), 1.0 - abs(hue), max(-hue, 0.0));
    sum += tap.rgb * band;
    weight += band;
    alpha += tap.a;
  }
  vec4 glass = vec4(sum / weight, alpha / float(TAPS));

  // The face: lit from above.
  float down = clamp((p.y - uPose.x) / max(uPose.w, 1.0) + 0.5, 0.0, 1.0);
  glass = whiten(glass, mix(uTone.x, uTone.y, down));

  // The rim: as on every glass of the app, a short arc toward the light and a
  // weaker one opposite.
  float facing = dot(normal, uLight.xy);
  float toward = max(facing, 0.0);
  float away = max(-facing, 0.0);
  float reflection = toward * toward * toward + COUNTER_LIGHT * away * away * away;
  float line = max(1.0 - max(inside - 0.3, 0.0) / 0.9, 0.0);
  float white = line * mix(RIM_SIDE, uLight.z, reflection)
      + uTone.z * edge * edge * edge * (0.4 + 0.6 * toward);

  // The button's light: it falls on the glass near it and runs along the edge
  // that faces it.
  vec2 lamp = uWalls.yz - p;
  float reach = length(lamp);
  float near = uGlow.x * exp(-max(reach - uGlow.y, 0.0) / 11.0);
  float lit = max(dot(normal, lamp / max(reach, 0.001)), 0.0);
  white += near * (0.12 + 0.3 * edge * edge * lit + 0.6 * line * lit);

  glass = whiten(glass, clamp(white, 0.0, 1.0));
  fragColor = mix(bare, glass, cover);
}
