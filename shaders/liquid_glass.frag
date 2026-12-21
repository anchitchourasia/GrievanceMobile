#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uBeadX;
uniform float uRise;
uniform float uStretch;
uniform vec3 uAcc;
uniform float uTapX;
uniform float uTapAge;
uniform float uSw;

out vec4 fragColor;

float sq(float x) { return x * x; }

float sdBox(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float smin(float a, float b, float k) {
  float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

vec2 toStage(vec2 pos) {
  float s = min(uSize.x / 840.0, uSize.y / 170.0);
  return (pos - vec2(uSize.x * 0.5, uSize.y - 46.0 * s)) / max(s, 0.001) + vec2(540.0, 600.0);
}

vec2 beadPos(float bxStage) {
  return vec2(bxStage, 572.0 - uRise * 46.0);
}

float shape(vec2 p, float bxStage) {
  float bar = sdBox(p - vec2(540.0, 600.0), vec2(404.0, 62.0), 46.0);
  vec2 q = p - beadPos(bxStage);
  float sx = max(uStretch, 0.5);
  float syMix = mix(1.0, sx, 0.35);
  q.x /= sx;
  q.y *= syMix;
  float bd = (length(q) - 46.0) * min(1.0, 1.0 / syMix);
  return smin(bar, bd, 38.0);
}

vec3 bgGlow(vec2 p, float bxStage) {
  vec2 d = p - vec2(bxStage, 650.0);
  return vec3(0.012, 0.012, 0.018)
       + uAcc * exp(-dot(d * vec2(1.0, 1.5), d * vec2(1.0, 1.5)) / 105800.0) * 0.42;
}

void main() {
  vec2 p = toStage(FlutterFragCoord().xy);
  float bxStage = mix(136.0, 944.0, clamp(uBeadX, 0.0, 1.0));
  float tapStageX = mix(136.0, 944.0, clamp(uTapX, 0.0, 1.0));

  float d = shape(p, bxStage);
  float inM = smoothstep(0.8, -0.8, d);
  vec3 outerGlow = bgGlow(p, bxStage);
  float outerAlpha = clamp(length(outerGlow) * 1.1, 0.0, 0.50);

  if (inM <= 0.001) {
    float shadow = 0.40 * exp(-max(d, 0.0) / 34.0) * smoothstep(520.0, 640.0, p.y + 40.0);
    vec3 col = 1.0 - exp(-outerGlow * 1.25);
    float a = clamp(max(outerAlpha, shadow), 0.0, 0.62);
    fragColor = vec4(col * a, a);
    return;
  }

  float e = 1.5;
  vec2 g = vec2(shape(p + vec2(e, 0.0), bxStage) - d, shape(p + vec2(0.0, e), bxStage) - d) / e;

  // Fast single-tap edge refraction
  float edge = exp(d / 15.0);
  vec3 fr = bgGlow(p - g * edge * 46.0, bxStage);
  vec3 glass = fr * (0.5 + 0.4 * edge) + vec3(0.03, 0.03, 0.04);

  // Internal bead light
  vec2 b = beadPos(bxStage);
  vec2 q = p - vec2(b.x, b.y + 10.0);
  float l = length(q * vec2(1.0 / max(uStretch, 0.5), 1.15));
  float risePos = max(uRise, 0.0);
  glass += uAcc * (exp(-l / 78.0) * 0.5 + exp(-l / 26.0) * 0.55 * risePos)
         + vec3(1.0) * exp(-l / 12.0) * 0.12 * risePos;

  // Tap ripple
  if (uTapAge >= 0.0 && uTapAge < 0.45) {
    float r = length(p - vec2(tapStageX, 600.0));
    glass += (uAcc * 0.6 + 0.2)
           * exp(-sq((r - 20.0 - uTapAge * 90.0) / 3.0))
           * max(0.0, 1.0 - uTapAge / 0.45) * 0.22;
  }

  // Directional 1.1px rim + rainbow iridescence
  float rim = exp(-sq((d + 1.3) / 1.1));
  float lit = 0.2 + 0.8 * pow(clamp(dot(normalize(g + 1e-4), normalize(vec2(-0.35, -0.94))), 0.0, 1.0), 1.4);
  float ang = atan(g.y, g.x);
  vec3 irid = (0.5 + 0.5 * cos(ang * 2.0 + p.x * 0.006 + vec3(0.0, 2.1, 4.2))) * 0.16;
  glass += (vec3(1.0) * 0.55 + uAcc * 0.35 + irid) * rim * lit;

  // Light sweep + bead cap specular
  float swx = 136.0 + 808.0 * uSw + (p.y - 600.0) * 0.7;
  glass += vec3(1.0) * exp(-sq((p.x - swx) / 46.0)) * sin(3.14159 * uSw) * 0.06;
  vec2 s = p - (b + vec2(-14.0, -20.0) * uRise);
  glass += vec3(1.0) * exp(-dot(s * vec2(0.6, 1.4), s * vec2(0.6, 1.4)) / 60.0) * 0.22 * risePos;

  vec3 col = mix(outerGlow, glass, inM);
  col = 1.0 - exp(-col * 1.25);

  float alpha = mix(outerAlpha, clamp(0.66 + rim * 0.28 + edge * 0.12, 0.0, 0.92), inM);
  fragColor = vec4(col * alpha, alpha);
}
