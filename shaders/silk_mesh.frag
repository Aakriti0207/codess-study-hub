#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uPhase;
uniform vec2 uPointer;
uniform float uHover;
out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  float aspect = uSize.x / uSize.y;
  vec2 p = (uv - 0.5) * vec2(aspect, 1.0);
  vec2 delta = (uv - uPointer) * vec2(aspect, 1.0);
  p += uHover * exp(-5.0 * dot(delta, delta)) * vec2(0.035, -0.055);

  // Broad folds with a finer, displaced harmonic to shape the creases.
  float warp = sin(2.6 * p.x + 2.8 * p.y + uPhase) * 0.24;
  float fold = 11.0 * (p.y + 0.32 * p.x + warp)
      + 1.15 * sin(4.3 * p.x - 3.0 * p.y - uPhase);
  float lighting = pow(0.5 + 0.5 * cos(fold), 2.5);
  lighting *= 0.66 + 0.34 * sin(fold * 2.0 + 0.7);

  vec2 meshUV = vec2(p.x + 0.035 * sin(fold), p.y + 0.31 * warp);
  vec2 mesh = abs(fract(meshUV * 21.0 - 0.5) - 0.5);
  float grid = 1.0 - smoothstep(0.0, 0.032, min(mesh.x, mesh.y));
  float falloff = 1.0 - 0.66 * smoothstep(0.12, 0.8, length(uv - vec2(0.42, 0.48)));
  float shade = 0.020 + falloff * (0.072 * lighting + 0.012 * grid);
  fragColor = vec4(vec3(shade), 1.0);
}
