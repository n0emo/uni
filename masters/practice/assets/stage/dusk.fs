#version 330
// Height at the waterline is zero. Reflection samples the same landscape.
uniform vec4 phase; // time, light, horizon, moon x
out vec4 finalColor;

float hash(vec2 p) {
    vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
    a += dot(a, a.yzx + 33.33);
    return fract((a.x + a.y) * a.z);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

float ridge(float x, float seed) {
    vec2 p = vec2(x, seed);
    return noise(p) * 0.76 + noise(p * 2.7) * 0.30 + noise(p * 7.1) * 0.12 + noise(p * 18.0) * 0.047 +
           noise(p * 47.0) * 0.022 + noise(p * 126.0) * 0.011;
}

float star(vec2 p, float t) {
    vec2 i = floor(p);
    float h = hash(i);
    vec2 f = fract(p) - 0.2 - 0.6 * vec2(hash(i + 1.0), hash(i + 2.0));
    float radius = length(f) * 29.0;
    return step(0.73, h) * (0.65 + 0.35 * sin(t * 2.0 + 70.0 * h)) *
           (exp(-radius * radius) + 0.18 * exp(-0.55 * radius));
}

float ellipse(vec2 p, float a, float b, float tilt) {
    p = mat2(cos(tilt), sin(tilt), -sin(tilt), cos(tilt)) * p;
    return abs(length(p / vec2(a, b)) - 1.0) * b;
}

const vec3 gold = vec3(1.0, 0.62, 0.24);
const vec3 rose = vec3(0.98, 0.27, 0.25);

vec3 atmosphere(vec2 p, float t, float day) {
    vec3 sky = mix(vec3(0.10, 0.19, 0.32), vec3(0.013, 0.029, 0.093), smoothstep(0.0, 0.68, p.y));
    sky += vec3(0.07, 0.10, 0.20) * exp(-abs(p.y - 0.38 + 0.19 * p.x) * 4.0);
    float clouds = noise(vec2(p.x * 3.0 + t * 0.024, p.y * 21.0)) * 0.65 +
                   noise(vec2(p.x * 6.0 - t * 0.016, p.y * 60.0)) * 0.25 + noise(p * vec2(25, 160)) * 0.10;
    sky += day * (0.52 * rose + vec3(0.11, 0.16, 0.24)) * exp(-p.y * 4.5);
    sky += day * (0.64 * gold + 0.35 * rose) * exp(-p.y * 11.0);
    sky += day * smoothstep(0.43, 0.92, clouds) * vec3(0.57, 0.20, 0.14) * exp(-abs(p.y - 0.21) * 6.0);
    sky +=
        vec3(0.62, 0.85, 1.0) * (star(p * 18.0, t) + 0.42 * star(p * 35.0, t)) * smoothstep(0.11, 0.49, p.y);
    return sky;
}

vec3 eclipse(vec3 sky, vec2 p, float t, float day) {
    vec2 offset = p - vec2(0.0, 0.255);
    float distanceToMoon = length(offset);
    // Vary the corona around the rim, then add a flare at the upper right.
    float angle = atan(offset.y, offset.x);
    float rays = noise(vec2(angle * 46.0, t * 0.38)) * 0.4 + noise(vec2(angle * 12.0, t * 0.2)) * 0.6;
    float rim = abs(distanceToMoon - 0.188);
    sky += day * (gold * 0.5 * exp(-rim * 10.0) + vec3(1.0, 0.83, 0.56) * exp(-rim * 44.0) * (0.55 + rays));
    vec3 moon =
        mix(vec3(0.027, 0.036, 0.105), vec3(0.35, 0.114, 0.19), (1.0 - smoothstep(-0.25, 0.19, offset.y)));
    sky = mix(sky, moon, day * (1.0 - smoothstep(0.185, 0.189, distanceToMoon)));
    sky += day * vec3(1.0, 0.86, 0.52) * (1.0 - smoothstep(0.0008, 0.0035, rim));
    float flare = length(offset - vec2(0.127, 0.139));
    sky += day * gold *
           (exp(-flare * 26.0) + 0.65 * exp(-abs(offset.y - 0.139) * 950.0 - abs(offset.x - 0.127) * 9.0));
    float lines = min(ellipse(offset, 0.46, 0.115, -0.28), ellipse(offset, 0.49, 0.135, -0.28));
    sky += day * vec3(0.78, 0.59, 0.39) * (1.0 - smoothstep(0.00025, 0.0013, lines)) *
           (0.28 + 0.44 * sin(9.0 * offset.x + t * 0.28) * sin(9.0 * offset.x + t * 0.28)) *
           smoothstep(0.185, 0.21, distanceToMoon);
    sky += day * vec3(0.65, 0.39, 0.23) * (1.0 - smoothstep(0.0002, 0.0014, abs(distanceToMoon - 0.235)));
    return sky;
}

vec3 mountains(vec3 sky, vec2 p, float t, float day) {
    for (int i = 0; i < 4; i++) {
        float layer = float(i);
        float x = p.x + 0.002 * t * (layer + 1.0);
        float height =
            0.022 + (0.055 + 0.31 * min(0.92, abs(p.x))) * ridge(3.0 * x + 9.0 * layer, 34.0 + layer);
        height *= 1.24 - layer * 0.235;
        vec3 rock = mix(vec3(0.136, 0.129, 0.247), vec3(0.017, 0.036, 0.085), layer / 3.0);
        rock += day * vec3(0.55, 0.18, 0.105) * exp(-layer * 0.84 - abs(p.x) * 1.7);
        rock += vec3(0.07, 0.05, 0.10) * exp(-max(0.0, height - p.y) * 26.0);
        sky = mix(sky, rock, smoothstep(-0.001, 0.001, height - p.y));
    }
    return sky;
}

void main() {
    float t = phase.x;
    vec2 uv = gl_FragCoord.xy / vec2(1600, 900);
    vec2 p = vec2((uv.x - phase.w) * 1.77778, uv.y - phase.z);
    float depth = max(0.0, -p.y);
    float chop = noise(vec2(p.x * 26.0 + t * 0.37, p.y * 450.0 + t * 1.7)) - 0.5;
    float swell = noise(vec2(p.x * 9.0 - t * 0.21, p.y * 93.0 + t)) - 0.5;
    // Mirror the sky below the horizon, then distort only the reflection.
    p.y = abs(p.y);
    p += vec2(chop * 0.19, (chop + swell) * 0.11) * smoothstep(0.0, 0.20, depth);

    float day = phase.y;
    vec3 sky = atmosphere(p, t, day);
    sky = eclipse(sky, p, t, day);
    sky = mountains(sky, p, t, day);

    if (depth > 0.0) {
        float path = exp(-abs(p.x) * 8.0);
        sky *= vec3(0.62, 0.68, 0.82) * (1.0 - depth);
        sky += day * path * vec3(1.0, 0.49, 0.18) * (0.42 + chop + 0.5 * swell) * exp(-depth * 4.0);
        sky += day * path * vec3(1.0, 0.78, 0.44) * smoothstep(0.27, 0.55, chop + swell * 0.52);
        sky += vec3(0.05, 0.13, 0.20) * max(0.0, chop);
    }

    // Vignette and dither the final gradient.
    sky *= mix(0.45, 1.0, day) * (1.0 - 0.7 * dot(uv - 0.5, uv - 0.5));
    sky += (hash(gl_FragCoord.xy) - 0.5) * 0.021;
    finalColor = vec4(sky, 1.0);
}
