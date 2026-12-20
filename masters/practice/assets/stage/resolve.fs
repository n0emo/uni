#version 330
// Directional FXAA on the scene texture. The window's MSAA cannot reach this FBO.
uniform sampler2D texture0;
in vec2 fragTexCoord;
out vec4 finalColor;

float luma(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 sampleAt(vec2 delta) {
    return textureLod(texture0, fragTexCoord + delta, 0.0).rgb;
}

void main() {
    vec2 px = 1.0 / vec2(textureSize(texture0, 0));
    vec3 center = sampleAt(vec2(0.0));
    float m = luma(center);
    float nw = luma(sampleAt(-px));
    float se = luma(sampleAt(px));
    float ne = luma(sampleAt(vec2(px.x, -px.y)));
    float sw = luma(sampleAt(vec2(-px.x, px.y)));
    float lo = min(m, min(min(nw, ne), min(sw, se)));
    float hi = max(m, max(max(nw, ne), max(sw, se)));
    finalColor = vec4(center, 1.0);
    if (hi - lo < max(0.038, hi * 0.12))
        return;

    vec2 tangent = vec2(sw + se - nw - ne, nw + sw - ne - se);
    // A real edge has two distinct sides even a few pixels away. Thin glyphs
    // and isolated lines return to the same background on both sides.
    vec2 normal = vec2(-tangent.y, tangent.x) / max(0.001, length(tangent));
    vec2 probe = normal * px * 3.25;
    float contrast = luma(sampleAt(probe)) - luma(sampleAt(-probe));
    float persistence = smoothstep(0.5, 0.92, abs(contrast) / (hi - lo));
    if (persistence < 0.01)
        return;
    float bias = max(0.01, (nw + ne + sw + se) * 0.03125);
    vec2 span = clamp(tangent / (min(abs(tangent.x), abs(tangent.y)) + bias), -6.0, 6.0) * px;
    vec3 closePair = 0.5 * (sampleAt(-span / 6.0) + sampleAt(span / 6.0));
    vec3 along = 0.5 * closePair + 0.25 * (sampleAt(-span * 0.5) + sampleAt(span * 0.5));
    float average = luma(along);
    if (average < lo || average > hi)
        along = closePair;
    // Keep fine strokes and isolated highlights, smooth long silhouette edges.
    float strength = smoothstep(0.08, 0.58, length(tangent)) * 0.87;
    finalColor = vec4(mix(center, along, strength * persistence), 1.0);
}
