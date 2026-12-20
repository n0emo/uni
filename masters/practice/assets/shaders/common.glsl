// Материал сферы для демонстрации горячей перезагрузки.
const vec3 accent = vec3(0.10, 0.94, 0.92);

vec3 compute_lighting(vec3 base, vec3 normal, vec3 view_dir, vec3 light_dir) {
    vec3 surfaceNormal = normalize(normal), viewDir = normalize(view_dir), lightDir = normalize(light_dir);
    float diffuse = max(dot(surfaceNormal, lightDir), 0.0);
    vec3 sky = mix(vec3(0.15, 0.16, 0.36), vec3(0.86, 0.95, 1.0), surfaceNormal.y * 0.5 + 0.5);
    vec3 reflection = reflect(-viewDir, surfaceNormal);
    float rim = pow(1.0 - clamp(dot(surfaceNormal, viewDir), 0.0, 1.0), 2.6);
    float strip = pow(max(0.0, 1.0 - abs(reflection.y - 0.5)), 19.0);
    vec3 color = base * (sky * 0.64 + 0.7 * diffuse) + vec3(0.12, 0.25, 0.36) * strip;
    color +=
        vec3(1.0, 0.57, 0.23) * pow(max(0.0, -surfaceNormal.x * 0.85 + surfaceNormal.y * 0.38), 4.0) * 0.83;
    color +=
        vec3(1.0, 0.91, 0.73) * pow(max(dot(surfaceNormal, normalize(lightDir + viewDir)), 0.0), 57.0) * 0.87;
    return color + rim * mix(vec3(1.0, 0.49, 0.17), accent, smoothstep(-0.3, 0.3, surfaceNormal.x));
}

vec3 shader_orb_pattern(vec3 normal, vec3 p, float t) {
    vec3 surfaceNormal = normalize(normal);
    float wave =
        4.0 * surfaceNormal.y + 1.6 * surfaceNormal.x + sin(t * 0.72 + surfaceNormal.z * 3.0 + p.x) * 0.58;
    for (int i = 1; i <= 4; i++)
        wave += sin(wave * 2.0 + surfaceNormal.x * float(i) * 3.0 - t * 0.57) * (0.58 / float(i));
    float band = sin(wave * 4.0);
    vec3 color = mix(vec3(0.075, 0.025, 0.27), accent, smoothstep(-0.77, 0.84, band));
    return color + vec3(1.0, 0.68, 0.22) * pow(1.0 - abs(band), 6.0);
}
