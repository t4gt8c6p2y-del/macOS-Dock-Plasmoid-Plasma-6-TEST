#version 440

// Flou « optimisé » (voir contents/ui/GlassGpu.qml) : gaussien à une dimension,
// appliqué à une image réduite, une passe horizontale puis une verticale. Les
// texels sont lus par paires (une lecture bilinéaire pour deux) : 11 lectures
// couvrent 10 texels de chaque côté, soit plus de 3 écarts types. Compilé par
// install.sh avec « qsb --qt6 ».

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Écart type, en texels de l'image lue.
    float sigma;
    // Un texel dans le sens du flou, en coordonnées de texture.
    vec2 texelStep;
} ubuf;

layout(binding = 1) uniform sampler2D source;

void main()
{
    float s = max(ubuf.sigma, 0.1);
    float k = -0.5 / (s * s);
    vec4 sum = texture(source, qt_TexCoord0);
    float total = 1.0;
    for (int i = 0; i < 5; ++i) {
        float first = float(2 * i + 1);
        float second = first + 1.0;
        float a = exp(k * first * first);
        float b = exp(k * second * second);
        float weight = a + b;
        // Petit écart type : les poids lointains valent 0 (pas de 0 / 0).
        vec2 shift = ubuf.texelStep * (first + b / max(weight, 0.000001));
        sum += (texture(source, qt_TexCoord0 + shift)
            + texture(source, qt_TexCoord0 - shift)) * weight;
        total += 2.0 * weight;
    }
    fragColor = sum / total * ubuf.qt_Opacity;
}
