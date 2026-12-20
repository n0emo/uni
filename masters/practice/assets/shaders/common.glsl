// Shared lighting and palette helpers included by scene.fs.
// Edit this file and save to hot-reload the shader live!

vec3 compute_lighting(vec3 base_color, vec3 normal, vec3 view_dir, vec3 light_dir) {
    vec3 n = normalize(normal);
    vec3 l = normalize(light_dir);
    vec3 v = normalize(view_dir);

    float ndotl = max(dot(n, l), 0.0);
    float diffuse = 0.35 + 0.65 * ndotl;

    vec3 half_vec = normalize(l + v);
    float spec = pow(max(dot(n, half_vec), 0.0), 32.0) * 0.25;

    float rim = pow(1.0 - max(dot(n, v), 0.0), 3.0) * 0.35;
    vec3 rim_color = vec3(0.50, 0.90, 1.00);

    return base_color * diffuse + vec3(spec) + rim_color * rim;
}

vec3 shader_orb_pattern(vec3 normal, vec3 world_pos, float time) {
    float wave = sin(world_pos.y * 5.0 - time * 3.0) * 0.5 + 0.5;
    float bands = sin((world_pos.x + world_pos.z) * 4.0 + time * 2.0) * 0.5 + 0.5;

    vec3 deep = vec3(0.18, 0.14, 0.45);
    vec3 aqua = vec3(0.24, 0.85, 0.95);
    vec3 coral = vec3(1.00, 0.42, 0.54);

    vec3 mixed = mix(deep, aqua, wave);
    return mix(mixed, coral, bands * 0.55 + abs(normal.y) * 0.2);
}
