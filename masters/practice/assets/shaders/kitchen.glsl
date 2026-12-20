// The first UV component of the skillet stores a surface ID in eighths.
uniform vec4 uKitchen; // object switch, browning, seed, heat
in vec3 localPosition;

float doughHash(vec3 p) {
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

float grain(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    vec3 x = vec3(1.0, 0.0, 0.0), y = x.zxy, z = x.yzx;
    return mix(
        mix(mix(doughHash(i), doughHash(i + x), f.x), mix(doughHash(i + y), doughHash(i + x + y), f.x), f.y),
        mix(mix(doughHash(i + z), doughHash(i + x + z), f.x),
            mix(doughHash(i + y + z), doughHash(i + 1.0), f.x), f.y),
        f.z);
}

vec3 bread(vec3 p, vec3 normal, vec3 viewDir) {
    vec2 uv = vec2(p.x / 0.73 + 0.185 * p.z, -p.z / 0.646);
    float seam = p.y - 0.032 * cos(3.0 * uv.y - 1.6 * uv.x) - 0.043 * sin(5.0 * uv.x + 3.0 * uv.y) -
                 0.012 * sin(12.0 * uv.y + 6.0 * uv.x) - 0.029 * sin(2.0 * uv.y + uv.x) - 0.046 * uv.x * uv.y;
    // A different noise offset gives each task its own crust.
    vec3 q = p + uKitchen.z;
    float patches = grain(q * 4.8) - 0.5;
    float skin = grain(q * 14.0);
    float fine = grain(q * 39.0);
    float pores = smoothstep(0.72, 0.93, fine);
    float crisp = grain(q * 89.0);
    float fold = 1.0 - smoothstep(0.007, 0.112, abs(seam + 0.037 * patches + 0.026 * (skin - 0.5)));
    float cooked = clamp(uKitchen.y, 0.0, 1.0);
    float brown = clamp(0.79 * cooked + (0.25 + 0.35 * cooked) * patches + 0.24 * (skin - 0.5) +
                            0.11 * (fine - 0.5) + 0.2 * pores - 0.49 * fold + 0.085 * abs(p.y),
                        0.0, 1.0);
    vec3 dough = mix(vec3(1.0, 0.921, 0.719), vec3(1.0, 0.735, 0.292), smoothstep(0.03, 0.54, brown));
    dough = mix(dough, vec3(0.957, 0.447, 0.072), smoothstep(0.49, 0.81, brown));
    dough = mix(dough, vec3(0.581, 0.185, 0.034), smoothstep(0.78, 1.0, brown));
    // Screen-space relief follows the rotated surface without a tangent attribute.
    float bump = skin * 0.50 + fine * 0.39 + crisp * 0.14 - 0.30 * pores;
    vec3 viewRight = normalize(cross(vec3(0.0, 1.0, 0.0), viewDir) + vec3(0.00001, 0.0, 0.0));
    vec3 slope = dFdx(bump) * viewRight + dFdy(bump) * cross(viewDir, viewRight);
    normal = normalize(normal - 0.75 * slope);
    vec3 lightDir = normalize(vec3(-0.43, 0.83, 0.49));
    vec3 halfDir = normalize(lightDir + viewDir);
    float diffuse = clamp(dot(normal, lightDir) * 0.57 + 0.56, 0.0, 1.0);
    vec3 light = mix(vec3(0.48, 0.255, 0.154), vec3(1.13, 1.05, 0.94), diffuse);
    float edge = pow(1.0 - clamp(dot(normal, viewDir), 0.0, 1.0), 2.0);
    float shine = pow(max(0.0, dot(normal, halfDir)), 26.0) * (0.46 + 0.87 * crisp);
    float back = pow(max(0.0, dot(normal, normalize(vec3(0.9, 0.6, -0.48)))), 3.0);
    return dough * light * (0.945 + 0.12 * crisp - 0.22 * pores - 0.067 * fold) +
           vec3(1.0, 0.87, 0.60) * (0.198 * shine + 0.18 * edge) + vec3(1.0, 0.56, 0.19) * (0.52 * back) +
           vec3(1.0, 0.37, 0.07) * uKitchen.w * 0.25 * (1.0 - diffuse);
}

// A cell gets one expanding ring per cycle, offset by its own random phase.
vec3 fryingOil(vec2 q, float t) {
    float ripples = grain(vec3(q * 9.0, t * 0.98)) + 0.27 * grain(vec3(q * 24.0, t * 1.35));
    float waves = sin(length(q) * 23.0 - t * 3.0 + 4.0 * ripples);
    vec3 oil = mix(vec3(0.24, 0.078, 0.018), vec3(0.78, 0.36, 0.065), ripples * 0.68 + waves * 0.09);
    oil += vec3(1.0, 0.84, 0.39) * smoothstep(0.79, 0.99, ripples + 0.07 * waves);
    vec2 cell = q * 11.0;
    float seed = doughHash(vec3(floor(cell), 0.0));
    float cycle = fract(seed * 29.0 + t * (0.55 + seed));
    float bubble = length(fract(cell) - 0.5 - 0.16 * sin(vec2(34.0, 62.0) * seed));
    float ring = abs(bubble - 0.32 * sqrt(cycle));
    oil += vec3(1.0, 0.84, 0.55) * step(0.65, seed) * (1.0 - smoothstep(0.013, 0.083, ring)) *
           (1.0 - cycle * cycle);
    float radius = length(q);
    float caustic = 1.0 - smoothstep(0.006, 0.036, abs(radius - 1.351 + 0.025 * ripples));
    float window = pow(max(0.0, 1.0 - abs(q.x + 0.52 * q.y + 0.7 + 0.20 * waves)), 7.0);
    return oil * (1.0 - 0.7 * smoothstep(1.17, 1.41, radius)) +
           vec3(1.0, 0.76, 0.31) * (0.43 * caustic + 0.28 * window);
}

// Surface IDs come from the skillet mesh's UV strip.
const float CAST_IRON = 1.0;
const float OIL = 2.0;
const float STEEL = 3.0;
const float WOOD = 4.0;
const float ENAMEL = 6.0;

vec3 skillet(float id, vec3 normal, vec3 viewDir, float t) {
    vec3 p = localPosition;
    vec3 lightDir = normalize(vec3(-0.55, 0.7, 0.76));
    float diffuseLight = max(0.0, dot(normal, lightDir));
    vec3 reflection = reflect(-viewDir, normal);
    float glint = pow(max(0.0, dot(reflection, lightDir)), 24.0);
    float edge = pow(1.0 - clamp(dot(normal, viewDir), 0.0, 1.0), 3.0);
    if (id == OIL) {
        return fryingOil(p.xz, t);
    }
    if (id == WOOD) {
        float heart = length(p.zy - vec2(0.055, -0.05)) + 0.021 * sin(6.0 * p.x);
        float burl = grain(p * vec3(4.0, 15.0, 12.0));
        float lines =
            0.46 + 0.23 * sin(162.0 * heart + 7.0 * burl) + 0.44 * (grain(p * vec3(4.0, 68.0, 55.0)) - 0.5);
        return mix(vec3(0.245, 0.063, 0.022), vec3(0.772, 0.388, 0.166), lines) *
                   (0.52 + 0.59 * diffuseLight) +
               0.18 * glint + 0.06 * edge;
    }
    float strip = pow(max(0.0, 1.0 - abs(reflection.y - 0.15) * 0.79), 8.0);
    float key = pow(max(0.0, 1.0 - abs(reflection.x + 0.55 * reflection.y - 0.5)), 7.0);
    vec3 spec = vec3(0.99, 0.88, 0.68) * (0.58 * glint + 0.29 * edge + 0.23 * key);
    if (id == ENAMEL) {
        vec3 enamel = mix(vec3(0.008, 0.127, 0.164), vec3(0.011, 0.541, 0.537),
                          0.29 + 0.48 * diffuseLight + 0.19 * grain(p * 36.0));
        return enamel + spec * 0.81 + vec3(0.13, 0.41, 0.42) * strip;
    }
    vec3 steel = id == CAST_IRON ? vec3(0.115, 0.145, 0.20)
                 : id == STEEL   ? vec3(0.58, 0.68, 0.78)
                                 : vec3(1.0, 0.63, 0.19);
    float textureGain = id == CAST_IRON ? (0.71 + 0.36 * grain(p * 115.0)) : 1.0;
    return steel * (0.51 + 0.58 * diffuseLight + 0.9 * strip) * textureGain + spec +
           vec3(0.5, 0.12, 0.02) * max(0.0, -normal.y) * uKitchen.w;
}
