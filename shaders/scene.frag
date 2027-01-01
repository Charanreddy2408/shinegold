#version 460 core

// A real field under real clouds, alive: clouds drift, gusts run over the crop
// in waves, light comes up behind the sun's place. Both pictures are photos,
// see assets/scene/README.md.

#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec4 uLand;    // left, top, width and height of the field picture
uniform float uLift;   // how far the crop stands up in front of the plain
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

float noise(vec2 p) { return texture(uNoise, fract(p)).r; }

vec2 cloud(vec2 uv) {
  float inside = step(0.0, uv.y) * step(uv.y, 1.0);
  return texture(uClouds, vec2(fract(uv.x), clamp(uv.y, 0.002, 0.998))).rg *
      vec2(1.0, inside);
}

// Where the crop begins in the picture: lower beside the knoll on the left,
// higher on the right.
float cropEdge(float x) {
  return 0.2625 + 0.52 * max(0.18 - x, 0.0) - 0.05 * clamp(x - 0.34, 0.0, 0.13) -
      0.16 * clamp(x - 0.58, 0.0, 0.16) - 0.042 * max(x - 0.74, 0.0);
}

// One stand of crop: the picture's own, or its nearest blades once more, a
// little larger, every other time the other way round, clear of the track.
vec4 stand(vec2 at, float more, float turn) {
  if (turn < 0.0) return texture(uField, clamp(at, vec2(0.001), vec2(0.999)));
  float across = clamp(mod(turn, 2.0) < 0.5 ? at.x : 1.0 - at.x, 0.0, 1.0);
  return texture(uField, vec2(0.24 + 0.75 * across,
                              clamp(0.60 + 0.8 * (more - 0.35 * turn), 0.3, 0.999)));
}

// The crop at a place in the picture. Where a page shows more land than the
// picture has, more stands follow in front, their bright tips over the end of
// the one behind. Two take turns, so that neither is seen moving on. A page that
// shows the picture as it is, without a lift, needs none.
vec4 cropAt(vec2 at) {
  float more = at.y - 1.05 + 0.20 * smoothstep(0.0, 0.02, uLift);
  vec4 odd = stand(at, more, 2.0 * floor((more - 0.25) / 0.70) + 1.0);
  if (more < -0.03) return odd;
  vec4 even = stand(at, more, 2.0 * floor((more + 0.10) / 0.70));
  float wavy = more + 0.018 * sin(at.x * 11.0 + 1.0) + 0.011 * sin(at.x * 29.0);
  float turn = floor(wavy / 0.35);
  float down = wavy - 0.35 * turn;
  float first = step(mod(turn, 2.0), 0.5);
  vec4 front = mix(odd, even, first);
  float over = max(step(0.12, down),
                   smoothstep(0.35, 0.65, down * 9.0 + (front.g - 0.45) * 0.9));
  return mix(mix(even, odd, first), front, over);
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  float horizon = uLand.y + kRidge * uLand.w;
  float early = 1.0 - uUp;
  vec2 away = p - uSun;
  float far = length(away);
  float d = far / uReach;
  float glow = exp(-d * d * 3.2);

  vec2 at = (p - uLand.xy) / uLand.zw;
  vec4 land = vec4(0.0);
  if (at.y > 0.0) {
    // The crop stands in front of the plain, so it may cover more of it.
    float row = at.y + uLift;
    float into = row - cropEdge(at.x);
    // It lies flat and goes away from us, so the wind has to as well.
    float near = max((row - 0.1706) / 0.734, 0.05);
    float z = 1.0 / near;
    vec2 ground = vec2((at.x - 0.5) * z * 1.5, z);
    if (into < 0.02) land = texture(uField, min(at, vec2(0.999)));
    if (into > -0.003) {
      // A gust is a patch of wind on its way, and in it the crop runs in waves:
      // across the field and towards us.
      float along = ground.x * 0.86 - ground.y * 0.51;
      float across = ground.x * 0.51 + ground.y * 0.86;
      float gust = noise(vec2(along * 0.055 - uAir.z, across * 0.05 + 0.2));
      vec2 on = vec2(along * 0.275 - uAir.z * 5.0, across * 0.10 + 0.6);
      float wave = noise(on);
      float ahead = noise(on + vec2(0.05, 0.0));
      float blows = uWind * (0.15 + 0.85 * smoothstep(0.20, 0.58, gust)) *
          smoothstep(0.07, 0.18, near);
      float high = smoothstep(0.28, 0.78, wave);
      // Blades lean with the wave, tremble in it and spring back. Further away
      // less, or the rows would bend into each other.
      float tremble =
          sin(uSway * 2.0 + at.x * 151.0 + row * 9.0 + wave * 6.0) * 0.12 * (1.2 - near) +
          sin(uSway * 3.0 - at.x * 83.0 + row * 14.0) * 0.07;
      float size = min(near, 1.13);
      float lean = blows * (high + tremble) * 0.014 * size * size / (size + 0.22);
      vec4 front = cropAt(vec2(at.x - lean, row - lean * 0.35));
      // Its edge is the bright tips of the blades, not a line.
      float crop = smoothstep(0.0, 0.006, into + (front.g - 0.5) * 0.014);

      // The side of a wave towards the light turns gold, the other one deeper.
      float face = clamp((wave - ahead) * 5.0, -1.0, 1.0) * blows;
      float gold = max(face, 0.0) + 0.25 * high * blows;
      float deeper = max(-face, 0.0);
      front.rgb *= 1.0 + 0.28 * gold - 0.18 * deeper;
      front.rgb *= mix(vec3(1.0), vec3(1.10, 1.03, 0.72), min(gold, 1.0) * 0.8);
      front.rgb *= mix(vec3(1.0), vec3(0.93, 1.0, 0.96), deeper);
      // Shadows of the clouds.
      float shadow = smoothstep(0.52, 0.74, noise(ground * 0.05 + vec2(uAir.y * 2.0, 0.2)));
      front.rgb *= 1.0 - 0.17 * shadow * smoothstep(0.13, 0.20, near);
      land = mix(land, front, crop);
    }

    float deep = clamp(near - 0.13, 0.0, 1.0);
    // The first sun comes over the hills and runs towards us.
    float front = uUp * 1.9 - 0.25;
    float lit = smoothstep(deep * 0.95 - 0.15, deep * 0.95 + 0.35, front);
    land.rgb *= mix(vec3(0.50, 0.60, 0.52), vec3(1.0), lit);
    float rim = lit * (1.0 - lit) * 4.0;
    land.rgb *= 1.0 + rim * vec3(0.38, 0.30, 0.05);
    land.rgb *= uTint;

    // Haze over the plain under the sun.
    float side = (p.x - uSun.x) / uReach;
    float haze = exp(-abs(at.y - 0.15) * 11.0) * exp(-side * side * 1.6);
    land.rgb = mix(land.rgb, mix(uLow, uWarm, 0.3) * land.a, haze * 0.42 * (0.35 + 0.65 * uUp));
    land.rgb = mix(land.rgb, uWarm * 1.05 * land.a, glow * glow * 0.5 * early);
  }

  vec3 see = land.rgb;
  if (land.a < 0.996) {
    // Sky, warmer and lower before the sun is up.
    float y = clamp(p.y / max(horizon, 1.0), 0.0, 1.0);
    vec3 sky = y < 0.5 ? mix(uTop, uMid, y * 2.0) : mix(uMid, uLow, y * 2.0 - 1.0);
    sky = mix(sky, uLow * vec3(0.97, 0.94, 0.86), early * 0.55);

    // The sun's light and its beams, turning slowly as haze passes.
    vec2 way = away / max(far, 1.0);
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
    sky = mix(sky, mix(shade, white, smoothstep(0.25, 0.95, c.x)), c.y * 0.9 * clear);
    sky += uWarm * lining * 0.22 * glow;
    sky = mix(sky, vec3(1.0, 0.99, 0.9), beam * 0.55 * (0.4 + 0.6 * uUp));
    sky = mix(sky, vec3(1.0, 0.995, 0.95), heart * 0.92);
    // The disc itself, as long as it is low enough to look at.
    float low = smoothstep(1.0, 0.72, uUp);
    float disc = smoothstep(0.100, 0.082, d);
    sky += uWarm * exp(-d * d * 42.0) * 0.5 * low;
    sky = mix(sky, vec3(1.0, 0.998, 0.93), disc * low);
    see = sky * (1.0 - land.a) + land.rgb;
  }

  // Hides the steps between two close shades.
  see += (fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
  color = vec4(clamp(see, 0.0, 1.0), 1.0);
}
