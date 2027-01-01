#version 460 core

// A real field under real clouds, alive: clouds drift, wind runs over the crop
// in waves, light comes up behind the sun's place. Both pictures are photos,
// see assets/scene/README.md.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec4 uLand;    // left, top, width and height of the field picture
uniform vec2 uSun;
uniform float uReach;  // how far the sun's light goes
uniform float uUp;     // first light at 0, the sun up at 1
uniform float uWind;   // 0 still, 1 blowing
uniform vec4 uAir;     // near clouds, far clouds, gusts, beams; each runs 0..1
uniform float uSway;   // phase of the blades, 0..2 pi
uniform vec3 uTop;
uniform vec3 uMid;
uniform vec3 uLow;
uniform vec3 uWarm;
uniform vec3 uTint;    // the light of the hour on the land
uniform sampler2D uField;
uniform sampler2D uClouds;  // brightness, thickness
uniform sampler2D uNoise;   // smooth, its sides meet

out vec4 color;

const float kRidge = 0.05;  // the hills' top in the picture
const float kCrop = 0.266;  // where the crop starts in the picture

float noise(vec2 p) { return texture(uNoise, fract(p)).r; }

vec2 cloud(vec2 uv) {
  float inside = step(0.0, uv.y) * step(uv.y, 1.0);
  return texture(uClouds, vec2(fract(uv.x), clamp(uv.y, 0.002, 0.998))).rg *
      vec2(1.0, inside);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float horizon = uLand.y + kRidge * uLand.w;

  // Sky, warmer and lower before the sun is up.
  float y = clamp(p.y / max(horizon, 1.0), 0.0, 1.0);
  vec3 sky = y < 0.5 ? mix(uTop, uMid, y * 2.0) : mix(uMid, uLow, y * 2.0 - 1.0);
  float early = 1.0 - uUp;
  sky = mix(sky, uLow * vec3(0.97, 0.94, 0.86), early * 0.55);

  // The sun's light and its beams, turning slowly as haze passes.
  vec2 away = p - uSun;
  float far = length(away);
  float d = far / uReach;
  vec2 way = away / max(far, 1.0);
  float glow = exp(-d * d * 3.2);
  float heart = exp(-d * d * 13.0);
  sky = mix(sky, uWarm, glow * (0.42 + 0.25 * early));
  float beam = noise(way * 0.17 + vec2(uAir.w, 0.31)) * 0.65 +
      noise(way * 0.41 + vec2(0.57, uAir.w)) * 0.35;
  beam = smoothstep(0.42, 0.72, beam) * exp(-d * 1.5) * smoothstep(0.12, 0.5, d);

  // Clouds: a near row, and small ones far off above the hills.
  float wide = max(uSize.x * 1.55, 560.0);
  vec2 near = vec2((p.x - uSun.x) / wide + 0.47 + uAir.x,
                   (p.y - horizon * 0.96) / (wide * 0.5) + 1.02);
  near += (vec2(noise(near * 1.7 + uAir.y), noise(near * 1.7 + 0.5 - uAir.y)) - 0.5) * 0.016;
  vec2 c = cloud(near);
  vec2 toSun = -way * vec2(0.5, 1.0) * 0.02;
  float lining = clamp(c.y - cloud(near + toSun).y, 0.0, 1.0);
  vec2 off = vec2((p.x - uSun.x) / (wide * 0.52) + 0.2 + uAir.y,
                  (p.y - horizon) / (wide * 0.17) + 1.0);
  vec2 f = cloud(off);
  vec3 shade = mix(uMid, uWarm, 0.18) * vec3(0.90, 0.90, 0.84);
  vec3 white = vec3(1.0, 0.998, 0.975);
  float clear = 1.0 - heart * 0.8;
  sky = mix(sky, mix(shade, white, 0.45 + 0.55 * f.x), f.y * 0.5 * clear);
  sky = mix(sky, mix(shade, white, smoothstep(0.25, 0.95, c.x)) , c.y * 0.9 * clear);
  sky += uWarm * lining * 0.22 * glow;
  sky = mix(sky, vec3(1.0, 0.99, 0.9), beam * 0.55 * (0.4 + 0.6 * uUp));
  sky = mix(sky, vec3(1.0, 0.995, 0.95), heart * 0.92);
  // The disc itself, as long as it is low enough to look at.
  float low = smoothstep(1.0, 0.72, uUp);
  float disc = smoothstep(0.100, 0.082, d);
  sky += uWarm * exp(-d * d * 42.0) * 0.5 * low;
  sky = mix(sky, vec3(1.0, 0.998, 0.93), disc * low);

  vec3 see = sky;
  vec2 at = (p - uLand.xy) / uLand.zw;
  if (at.y > 0.0) {
    // The crop lies flat and goes away from us, so the wind has to as well.
    float deep = clamp((at.y - kCrop) / (1.0 - kCrop), 0.0, 1.0);
    float crop = smoothstep(0.0, 0.07, deep);
    float z = 1.0 / (deep + 0.13);
    vec2 ground = vec2((at.x - 0.5) * z * 1.5, z);
    float gust = noise(ground * vec2(0.10, 0.085) + vec2(-uAir.z, uAir.z));
    float ripple = noise(ground * vec2(0.34, 0.2) + vec2(-uAir.z * 3.0, uAir.z * 2.0));
    // Neighbouring blades never quite agree, and each springs back.
    float blade = sin(uSway + at.x * 46.0 + gust * 7.0) * 0.6 +
        sin(uSway * 2.0 - at.x * 97.0) * 0.4;
    float here = uWind * crop;
    float lean = (gust - 0.5) * 1.5 + blade * 0.10 * smoothstep(0.35, 0.7, gust);
    vec2 bend = vec2(lean * 0.019, abs(lean) * 0.003) * (0.10 + 0.90 * deep) * here;
    vec4 land = texture(uField, clamp(at - bend, vec2(0.001), vec2(0.999)));

    // Leaning blades turn their bright side up: the waves one sees.
    float wave = (smoothstep(0.35, 0.72, gust) - 0.5) * 0.34 + (ripple - 0.5) * 0.22;
    land.rgb *= 1.0 + wave * here;
    land.rgb = mix(land.rgb, land.rgb * vec3(1.10, 1.05, 0.82), clamp(wave * here * 2.0, 0.0, 0.5));
    // Shadows of the clouds.
    float shadow = smoothstep(0.52, 0.74, noise(ground * 0.05 + vec2(uAir.y * 2.0, 0.2)));
    land.rgb *= 1.0 - 0.17 * shadow * crop;

    // The first sun comes over the hills and runs towards us.
    float front = uUp * 1.9 - 0.25;
    float lit = smoothstep(deep * 0.95 - 0.15, deep * 0.95 + 0.35, front);
    land.rgb *= mix(vec3(0.50, 0.60, 0.52), vec3(1.0), lit);
    float edge = lit * (1.0 - lit) * 4.0;
    land.rgb *= 1.0 + edge * vec3(0.38, 0.30, 0.05);
    land.rgb *= uTint;

    // Haze over the plain under the sun.
    float side = (p.x - uSun.x) / uReach;
    float haze = exp(-abs(at.y - 0.15) * 11.0) * exp(-side * side * 1.6);
    land.rgb = mix(land.rgb, mix(uLow, uWarm, 0.3) * land.a, haze * 0.42 * (0.35 + 0.65 * uUp));
    see = sky * (1.0 - land.a) + land.rgb;
    see = mix(see, uWarm * 1.05, glow * glow * 0.5 * early * land.a);
  }

  // Hides the steps between two close shades.
  see += (fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
  color = vec4(clamp(see, 0.0, 1.0), 1.0);
}
