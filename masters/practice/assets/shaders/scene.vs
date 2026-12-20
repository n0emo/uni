#version 330

in vec3 vertexPosition;
in vec2 vertexTexCoord;
in vec3 vertexNormal;
in vec4 vertexColor;

uniform vec3 uProp; // -1 rocket, +1 speaker, then bass and mid band
uniform mat4 mvp;
uniform mat4 matModel;
uniform mat4 matNormal;

out vec3 fragPosition;
out vec3 localPosition;
out vec2 fragTexCoord;
out vec3 fragNormal;
out vec4 fragColor;

void main() {
    vec3 pos = vertexPosition;
    // The Motion UV layer weights the cone and its flexible surround.
    if (uProp.x > 0.5 && vertexTexCoord.x < 0.54)
        pos.z += 0.12 * min(0.5, vertexTexCoord.x) * uProp.y;
    vec4 world = matModel * vec4(pos, 1.0);
    localPosition = vertexPosition;
    fragPosition = world.xyz;
    fragTexCoord = vertexTexCoord;
    fragNormal = normalize(vec3(matNormal * vec4(vertexNormal, 0.0)));
    fragColor = vertexColor;

    gl_Position = mvp * vec4(pos, 1.0);
}
