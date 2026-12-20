#version 330

#include "common.glsl"

in vec3 fragPosition;
in vec2 fragTexCoord;
in vec3 fragNormal;
in vec4 fragColor;

uniform sampler2D texture0;
uniform vec4 colDiffuse;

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
    vec3 surface = colDiffuse.rgb * fragColor.rgb;
    float alpha = colDiffuse.a * fragColor.a;

    if (uShaderOrb > 0.5) {
        surface = shader_orb_pattern(fragNormal, fragPosition, uTime);
    } else if (uUseAtlas > 0.5) {
        vec2 local_uv = clamp(fragTexCoord, vec2(0.002), vec2(0.998));
        vec2 atlas_uv = uUvRect.xy + local_uv * uUvRect.zw;
        vec4 sprite = texture(texture0, atlas_uv);
        surface = mix(surface, sprite.rgb, sprite.a);
    } else {
        vec4 texel = texture(texture0, fragTexCoord);
        surface *= texel.rgb;
        alpha *= texel.a;
    }

    vec3 lit = compute_lighting(surface, fragNormal, view_dir, uLightDir);

    if (uHover > 0.5) {
        float pulse = 0.65 + 0.35 * sin(uTime * 7.0);
        float edge = pow(1.0 - max(dot(normalize(fragNormal), view_dir), 0.0), 2.0);
        vec3 glow = vec3(1.00, 0.84, 0.42) * (0.20 + 0.55 * edge) * pulse;
        lit += glow;
    }

    finalColor = vec4(lit, alpha);
}
