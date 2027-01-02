// A lens over the line. The shader is the app's own, shaders/liquid_glass.frag.

import { tr } from '../core/lang.js';
import { draggable } from '../core/parts.js';
import { capsule, COLORS, ring } from '../core/draw.js';
import { clamp, lerp, smooth } from '../core/motion.js';

const VERTEX = `#version 300 es
void main() {
  gl_Position = vec4(vec2(gl_VertexID & 1, gl_VertexID >> 1) * 4.0 - 1.0, 0.0, 1.0);
}`;

// As in the app but for main(): it reads gl_FragCoord from the top, and leaves what is outside
// the glass transparent, because the page itself shows there.
const FRAGMENT = `#version 300 es
precision highp float;

uniform vec2 uSize;
uniform vec4 uRect;
uniform float uRadius;
uniform vec4 uCradle;
uniform vec4 uFade;
uniform vec4 uOptics;   // bezel depth, largest shift, chromatic split, blur
uniform vec4 uTint;
uniform vec4 uLight;    // direction, rim at its best, one logical pixel
uniform vec4 uTouch;    // x, y, radius, strength
uniform vec4 uTone;     // saturation, shade, rim along the sides, haze
uniform sampler2D uBackdrop;

out vec4 fragColor;

const float IOR = 1.5;
const float BASE = 0.35;
const float SHIFT_PEAK = 0.7477;
const float IN_THE_DARK = 0.78;
const float COUNTER_LIGHT = 0.3;
const int TAPS = 9;

vec4 backdrop(vec2 pixel) {
  return texture(uBackdrop, clamp(pixel / uSize, vec2(0.0), vec2(1.0)));
}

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

float bezelHeight(float t) {
  float u = 1.0 - t;
  return sqrt(sqrt(max(1.0 - u * u * u * u, 0.0)));
}

float bezelSlope(float t) {
  float u = 1.0 - t;
  float h = max(bezelHeight(t), 0.001);
  return (u * u * u) / (h * h * h);
}

// Lateral offset of a vertical ray refracted at t, by Snell's law, 0 to 1.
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

void main() {
  vec2 frag = vec2(gl_FragCoord.x, uSize.y - gl_FragCoord.y);

  float raw = shapeDistance(frag);
  vec2 gradient = vec2(
      shapeDistance(frag + vec2(0.5, 0.0)) - shapeDistance(frag - vec2(0.5, 0.0)),
      shapeDistance(frag + vec2(0.0, 0.5)) - shapeDistance(frag - vec2(0.0, 0.5)));
  float steepness = max(length(gradient), 0.02);
  vec2 normal = gradient / steepness;
  float inside = -raw / steepness;
  float cover = clamp(inside + 0.5, 0.0, 1.0);

  vec2 along = clamp((frag - uFade.xz) / (uFade.yw - uFade.xz), 0.0, 1.0);
  along = along * along * (3.0 - 2.0 * along);
  float optic = along.x * along.y;

  float t = clamp(inside / max(uOptics.x, 0.001), 0.0, 1.0);
  float edge = 1.0 - t;

  // Nine taps: a small disc on the flat glass, one per step of the spectrum where it bends.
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
    spoke = mat2(-0.73737, 0.67549, -0.67549, -0.73737) * spoke;
  }
  vec3 color = sum / weight;
  alpha /= float(TAPS);

  float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = clamp(mix(vec3(luma), color, uTone.x), 0.0, 1.0);
  vec3 behind = color;
  color = mix(color, uTint.rgb, uTint.a);

  float facing = dot(normal, uLight.xy);
  float toward = max(facing, 0.0);
  float away = max(-facing, 0.0);
  float reflection = toward * toward * toward + COUNTER_LIGHT * away * away * away;
  float line = max(1.0 - max(inside / uLight.w - 0.3, 0.0) / 0.8, 0.0);
  float white = line * mix(uTone.z, uLight.z, reflection)
      + uTone.w * edge * edge * edge * (0.4 + 0.6 * toward);
  float bright = smoothstep(0.0, 0.7, luma);
  white = clamp(white * mix(IN_THE_DARK, 1.25, bright), 0.0, 1.0) * optic;
  vec3 shine = mix(vec3(1.0), behind / max(max(behind.r, behind.g), max(behind.b, 0.001)), 0.35 * bright);
  float shade = uTone.y * edge * edge * away * optic;

  float pool = clamp(1.0 - length(frag - uTouch.xy) / max(uTouch.z, 0.001), 0.0, 1.0);
  pool = pool * pool * uTouch.w;
  float touch = clamp(pool * (0.16 + 0.3 * line * optic), 0.0, 1.0);

  color *= 1.0 - shade;
  color = mix(color, shine, white);
  color = mix(color, vec3(1.0), touch);

  float glassAlpha = max(alpha, max(uTint.a, white));
  fragColor = vec4(min(color, vec3(glassAlpha)), glassAlpha) * cover;
}`;

const LIGHT = [Math.cos(-2 * Math.PI / 3), Math.sin(-2 * Math.PI / 3)]; // from above, a little left
const ROW = 44; // height in the app of what the lens stands for: one row of a wheel
const ROOM = 1.12; // the canvas is this much larger than the lens, for its stretch

/** The program on `canvas`, or null where there is none to be had: then the lens is frosted. */
function createGlass(canvas) {
  const gl = canvas.getContext('webgl2', { antialias: false, depth: false });
  if (!gl) return null;
  const program = gl.createProgram();
  for (const [type, source] of [[gl.VERTEX_SHADER, VERTEX], [gl.FRAGMENT_SHADER, FRAGMENT]]) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
  }
  gl.linkProgram(program);
  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  for (const [key, value] of [
    [gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR],
    [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE],
  ]) gl.texParameteri(gl.TEXTURE_2D, key, value);
  let places = null;
  return {
    draw(backdrop, uniforms) {
      if (!places) {
        // Asked for as late as this, so that the driver can compile while other scenes are on.
        if (!gl.getProgramParameter(program, gl.LINK_STATUS)) return false;
        gl.useProgram(program);
        places = Object.fromEntries(Object.keys(uniforms).map((name) => [name, gl.getUniformLocation(program, name)]));
      }
      gl.viewport(0, 0, canvas.width, canvas.height);
      gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, backdrop);
      for (const [name, value] of Object.entries(uniforms)) gl[`uniform${value.length}fv`](places[name], value);
      gl.drawArrays(gl.TRIANGLES, 0, 3);
      return true;
    },
  };
}

/** Draws the words of `element` where the page shows them, so that the lens bends them too. */
function drawWords(g, element) {
  const style = getComputedStyle(element);
  g.save();
  g.globalAlpha = +style.opacity;
  g.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`;
  g.letterSpacing = style.letterSpacing === 'normal' ? '0px' : style.letterSpacing;
  g.fillStyle = style.color;
  const node = element.firstChild, range = document.createRange();
  for (const { 0: word, index } of node.data.matchAll(/\S+/g)) {
    range.setStart(node, index);
    range.setEnd(node, index + word.length);
    const box = range.getBoundingClientRect();
    g.fillText(word, box.left, box.top + g.measureText(word).fontBoundingBoxAscent);
  }
  g.restore();
}

const at = {}; // where things are on this screen
let glass = null, arrived = false, held = false;
const capture = document.createElement('canvas');
const captured = capture.getContext('2d', { alpha: false });

function figures(ctx, g) {
  const { size, parts } = at;
  g.save();
  g.font = `700 ${size}px Figtree, sans-serif`;
  g.textAlign = 'center';
  g.lineJoin = 'round';
  g.strokeStyle = '#000';
  g.fillStyle = COLORS.ink;
  g.lineWidth = size * 0.045;
  for (const [text, x, y] of parts) {
    g.strokeText(text, x, y); // the line passes behind
    g.fillText(text, x, y);
  }
  g.restore();
}

function measure(ctx) {
  const { view } = ctx, { w } = view;
  const stage = ctx.$('.copy').offsetTop, y = stage * 0.5;
  const tall = view.tall;
  captured.font = '700 100px Figtree, sans-serif';
  const wide = (text) => captured.measureText(text).width / 100;
  if (tall) {
    const gap = stage * 0.17;
    const size = Math.min((w * 0.84) / wide('36'), (stage - gap - 64) / 1.4);
    const off = gap / 2 + size * 0.35;
    Object.assign(at, { size, now: w / 2, parts: [['10', w / 2, y - off + size * 0.35], ['36', w / 2, y + off + size * 0.35]] });
  } else {
    const [a, b, c] = [wide('10'), wide(':') + 0.07, wide('36')];
    const size = Math.min((w * 0.62) / (a + b + c), (stage * 0.74) / 0.7);
    const left = w / 2 - ((a + b + c) * size) / 2, base = y + size * 0.35;
    // The colon is lifted to stand evenly about the line.
    // The line turns quiet behind the last stroke of the 10.
    Object.assign(at, { size, now: left + (a - 0.11) * size, parts: [
      ['10', left + (a * size) / 2, base], [':', left + (a + b / 2) * size, base - size * 0.095], ['36', left + (a + b + c / 2) * size, base],
    ] });
  }
  const lensH = tall ? Math.min(stage * 0.27, w * 0.36) : at.size * 0.56;
  const lensW = tall ? Math.min(w * 0.74, lensH * 2.2) : lensH * 2.1;
  const digitsEnd = tall ? w * 0.6 : at.parts[2][1] + at.size * 0.42;
  Object.assign(at, {
    w, y, tall, lensW, lensH, thick: tall ? w * 0.075 : at.size * 0.12,
    rest: { x: Math.min(digitsEnd, w - lensW * 0.5 - 12), y: y + lensH * 0.2 },
    low: view.h - view.foot,
  });
  const dpr = ctx.canvas.width / w;
  const canvas = ctx.$('.lens-glass');
  canvas.width = capture.width = Math.ceil(lensW * ROOM * dpr);
  canvas.height = capture.height = Math.ceil(lensH * ROOM * dpr);
  canvas.style.width = `${canvas.width / dpr}px`;
  canvas.style.height = `${canvas.height / dpr}px`;
  for (const part of ctx.$$('.lens, .lens-frost')) {
    part.style.width = `${lensW}px`;
    part.style.height = `${lensH}px`;
  }
}

const springs = (ctx) => ({ x: ctx.spring('x'), y: ctx.spring('y'), energy: ctx.spring('energy'), touch: ctx.spring('touch', 0, { response: 0.3 }) });

function moveTo(ctx, x, y, response) {
  const s = springs(ctx);
  s.x.to(clamp(x, at.lensW * 0.3, at.w - at.lensW * 0.3)).response = response;
  s.y.to(clamp(y, at.lensH / 2, at.low - at.lensH / 2)).response = response;
  const across = Math.round((s.x.target / at.w) * 100);
  const lens = ctx.$('.lens');
  lens.setAttribute('aria-valuenow', across);
  lens.setAttribute('aria-valuetext', tr(`${across}% across, ${Math.round((s.y.target / at.low) * 100)}% down`, `${across}% أفقيًا، ${Math.round((s.y.target / at.low) * 100)}% عموديًا`));
}

function paintLens(ctx) {
  const { x, y, energy, touch } = springs(ctx);
  const canvas = ctx.$('.lens-glass'), frost = ctx.$('.lens-frost');
  const place = (element, left, top) => { element.style.transform = `translate(${left}px, ${top}px)`; };
  place(ctx.$('.lens'), x.value - at.lensW / 2, y.value - at.lensH / 2);

  const dpr = ctx.canvas.width / at.w, e = energy.value;
  const left = Math.round(x.value * dpr - canvas.width / 2), top = Math.round(y.value * dpr - canvas.height / 2);
  let drawn = false;
  if (glass) {
    captured.setTransform(1, 0, 0, 1, 0, 0);
    captured.fillStyle = '#000';
    captured.fillRect(0, 0, capture.width, capture.height);
    captured.drawImage(ctx.canvas, -left, -top);
    captured.setTransform(dpr, 0, 0, dpr, -left, -top);
    if (y.value + at.lensH > ctx.$('.copy').offsetTop) ctx.$$('.copy > *').forEach((words) => drawWords(captured, words));

    // It runs a little longer and thinner while it moves, as the app's bubble does.
    const sideways = Math.abs(x.velocity) / (Math.abs(x.velocity) + Math.abs(y.velocity) + 1);
    const stretch = 0.07 * e * (sideways * 2 - 1);
    const w = at.lensW * dpr * (1 + stretch), h = at.lensH * dpr * (1 - stretch);
    const unit = (at.lensH / ROW) * dpr, px = x.value * dpr - left, py = y.value * dpr - top;
    // The values of GlassMaterial.wheelLens, stirred up by the speed.
    drawn = glass.draw(capture, {
      uSize: [canvas.width, canvas.height],
      uRect: [px - w / 2, py - h / 2, w, h],
      uRadius: [h / 2],
      uCradle: [0, 0, 0, 0],
      uFade: [-1000, -999, -1000, -999],
      uOptics: [15 * unit, (12 + 6 * e) * unit, 0.12, 0],
      uTint: [1, 1, 1, 0.05],
      // The rim stays a hairline however large the glass is.
      uLight: [...LIGHT, 0.4 + 0.14 * e, 1.6 * dpr],
      uTouch: [at.touchX * dpr - left, at.touchY * dpr - top, 96 * unit * 0.6, touch.value],
      uTone: [1, 0.18, 0.06, 0.07],
    });
  }
  canvas.hidden = !drawn;
  frost.hidden = drawn;
  canvas.style.opacity = frost.style.opacity = ctx.current ? 1 : ctx.presence;
  place(canvas, left / dpr, top / dpr);
  if (!drawn) place(frost, x.value - at.lensW / 2, y.value - at.lensH / 2);
}

export default {
  id: 'glass',
  title: tr('Glass', 'الزجاج'),
  html: `
    <div class="copy">
      <h2 class="title" data-in="1">${tr('Glass that bends light.', 'زجاج يكسر الضوء.')}</h2>
      <p class="lede" data-in="2">${tr('The app works out every ray at the rim with Snell’s law, from the curve of the edge. Drag the lens.', 'يحسب التطبيق كل شعاع عند الحافة بقانون سنيل، من انحناء الحافة نفسها. اسحب العدسة.')}</p>
    </div>
    <canvas class="lens-glass" aria-hidden="true"></canvas>
    <div class="lens-frost" aria-hidden="true" hidden></div>
    <div class="lens" role="slider" tabindex="0" aria-label="${tr('Glass lens, moved with the arrow keys', 'عدسة زجاجية، تتحرك بالأسهم')}" aria-valuemin="0" aria-valuemax="100"></div>`,

  mount(ctx) {
    const canvas = ctx.$('.lens-glass'), lens = ctx.$('.lens');
    glass = createGlass(canvas);
    canvas.addEventListener('webglcontextlost', (event) => { event.preventDefault(); glass = null; });
    canvas.addEventListener('webglcontextrestored', () => { glass = createGlass(canvas); });
    Object.assign(at, { touchX: 0, touchY: 0 });
    measure(ctx);

    const { x, y, touch } = springs(ctx);
    const light = (event) => { at.touchX = event.clientX; at.touchY = event.clientY; };
    lens.addEventListener('pointermove', (event) => { light(event); if (!held) touch.to(0.6); });
    lens.addEventListener('pointerleave', () => { if (!held) touch.to(0); });
    let grab;
    draggable(lens, {
      onStart(point) {
        grab = { x: point.x - x.value, y: point.y - y.value };
        held = arrived = true;
        light(point.event);
        touch.to(1);
      },
      onMove: (point) => moveTo(ctx, point.x - grab.x, point.y - grab.y, 0.16),
      onEnd({ event }) {
        held = false;
        touch.to(event.pointerType === 'mouse' ? 0.6 : 0);
        moveTo(ctx, x.value + x.velocity * 0.2, y.value + y.velocity * 0.2, 0.55);
        lens.blur(); // the arrows go back to the presenter
      },
    });
    lens.addEventListener('keydown', (event) => {
      const step = { ArrowRight: [1, 0], ArrowLeft: [-1, 0], ArrowDown: [0, 1], ArrowUp: [0, -1] }[event.key];
      if (!step) return;
      event.preventDefault();
      event.stopPropagation();
      arrived = true;
      const by = at.lensH * 0.25;
      moveTo(ctx, x.target + step[0] * by, y.target + step[1] * by, 0.4);
    });
  },

  resize(ctx) {
    measure(ctx);
    if (!ctx.current) return;
    springs(ctx).x.jump(at.rest.x);
    springs(ctx).y.jump(at.rest.y);
  },

  enter(ctx) {
    measure(ctx);
    arrived = held = false;
    const { x, y, energy, touch } = springs(ctx);
    x.jump(-at.lensW);
    y.jump(at.rest.y);
    energy.jump(0);
    touch.jump(0);
  },

  strands: ({ view }) => [{
    at(u, out) {
      out.x = lerp(-40, view.w + 40, u);
      out.y = at.y;
      const ahead = smooth(at.now - 10, at.now + 10, out.x);
      out.w = lerp(7, 3, ahead);
      out.l = lerp(1, 0.55, ahead);
    },
  }],

  // Between the dots of the colon there is no room for it.
  bead: ({ view }) => (at.tall ? { x: view.w / 2, y: at.y, r: 11 } : null),

  draw(ctx, g) {
    const { w, y, thick } = at;
    const logged = at.tall ? [[-0.1, 0.12, COLORS.blue], [0.2, 0.36, COLORS.green]] : [[-0.05, 0.075, COLORS.blue], [0.105, 0.165, COLORS.green]];
    for (const [from, to, color] of logged) capsule(g, from * w, to * w, y, thick, color);
    if (at.tall) ring(g, w * 0.66, y, thick * 0.36, COLORS.amber, { width: thick * 0.14 });
    capsule(g, w * (at.tall ? 0.8 : 0.865), w * 1.1, y, thick, COLORS.violet);
    figures(ctx, g);
    if (!ctx.current) paintLens(ctx); // the glass bends the line until it has gone
  },

  frame(ctx) {
    if (!arrived && ctx.presence > 0.6) {
      arrived = true;
      moveTo(ctx, at.rest.x, at.rest.y, 1.7);
    }
    const { x, y, energy } = springs(ctx);
    energy.to(clamp(Math.hypot(x.velocity, y.velocity) / 1400));
    paintLens(ctx);
  },
};
