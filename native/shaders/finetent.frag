#version 440

// Flou « optimisé » : agrandissement doux (x2) de l'image floutée. Quatre
// lectures bilinéaires autour du point font un filtre en tente 3 x 3, sans
// marches. Compilé par install.sh avec « qsb --qt6 ».

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Un demi-texel de l'image lue, en coordonnées de texture.
    vec2 halfTexel;
} ubuf;

layout(binding = 1) uniform sampler2D source;

void main()
{
    vec2 h = ubuf.halfTexel;
    vec4 sum = texture(source, qt_TexCoord0 + h)
        + texture(source, qt_TexCoord0 - h)
        + texture(source, qt_TexCoord0 + vec2(h.x, -h.y))
        + texture(source, qt_TexCoord0 + vec2(-h.x, h.y));
    fragColor = sum * 0.25 * ubuf.qt_Opacity;
}
