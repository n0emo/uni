#version 330

#include "common.glsl"
#include "kitchen.glsl"

in vec3 fragPosition;
in vec2 fragTexCoord;
in vec3 fragNormal;
in vec4 fragColor;

uniform sampler2D texture0;
uniform vec4 colDiffuse;

uniform vec3 uProp;
uniform float uTime;
uniform vec3 uLightDir;
uniform vec3 uViewPos;
uniform vec4 uUvRect;
uniform float uUseAtlas;
uniform float uHover;
uniform float uShaderOrb;

out vec4 finalColor;

void main() {
    vec3 view_dir = normalize(uViewPos - fragPosition);
    if (uKitchen.x > 0.5) {
        vec3 n = normalize(fragNormal);
        vec3 c = uKitchen.x < 1.5 ? bread(localPosition, n, view_dir)
                                  : skillet(floor(fragTexCoord.x * 8.0), n, view_dir, uTime);
        finalColor = vec4(c, 1.0);
        return;
    }
    vec3 surface = colDiffuse.rgb * fragColor.rgb;
    float alpha = colDiffuse.a * fragColor.a;

    if (uShaderOrb > 0.5) {
        surface = shader_orb_pattern(fragNormal, fragPosition, uTime);
    } else if (uUseAtlas > 0.5) {
        // Only the two displays use the atlas. The casing has Motion UV.x = -1.0
        if (fragTexCoord.x >= 0.0) {
            vec2 uv = clamp(fragTexCoord, vec2(0.002), vec2(0.998));
            vec4 sprite = texture(texture0, uUvRect.xy + uv * uUvRect.zw);
            vec2 cell = floor(uv * 10.0);
            vec3 grid = surface + 0.058 * mod(cell.x + cell.y, 2.0);
            surface = mix(grid, sprite.rgb, sprite.a);
        }
    } else {
        vec4 texel = texture(texture0, fragTexCoord);
        surface *= texel.rgb;
        alpha *= texel.a;
    }

    vec3 lit = compute_lighting(surface, fragNormal, view_dir, uLightDir);

    // Motion UV.x identifies the speaker badges and LEDs, rocket glass and nozzle.
    float part = fragTexCoord.x;
    bool speaker = uProp.x > 0.5;
    bool rocket = uProp.x < -0.5;
    if (uUseAtlas > 0.5 && part >= 0.0) {
        lit = mix(surface, lit, 0.12);
    } else if (speaker && part > 0.51 && part < 0.58) {
        lit = mix(surface, lit, 0.23);
    } else if (speaker && part > 0.58) {
        float level = max(uProp.y, uProp.z * 0.8);
        float threshold = (part - 0.58) / 0.40;
        lit = surface * (0.22 + 1.22 * smoothstep(threshold - 0.05, threshold + 0.05, level));
    } else if (rocket && part > 0.8) {
        // Pulsing nozzle.
        lit = surface * (1.2 + 0.14 * sin(uTime * 9.0));
    } else if (rocket && part > 0.6) {
        // Sky reflection in the porthole.
        vec3 r = reflect(-view_dir, normalize(fragNormal));
        float sweep = r.y + 0.32 * r.x;
        vec3 sky = mix(vec3(0.016, 0.09, 0.26), vec3(0.09, 0.88, 0.95), smoothstep(-0.4, 0.85, sweep));
        lit = sky + vec3(0.84, 0.98, 1.0) * smoothstep(0.83, 0.94, 1.0 - abs(sweep - 0.48));
    }

    if (uHover > 0.5) {
        float pulse = 0.65 + 0.35 * sin(uTime * 7.0);
        float edge = pow(1.0 - max(dot(normalize(fragNormal), view_dir), 0.0), 2.0);
        vec3 glow = vec3(1.00, 0.84, 0.42) * (0.20 + 0.55 * edge) * pulse;
        lit += glow;
    }

    finalColor = vec4(lit, alpha);
}
