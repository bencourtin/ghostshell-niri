// El vertex shader integrado de Qt solo trae GLSL ES 1.00, que no enlaza con el
// fragment shader (necesita ES 3.00): este hace lo mismo en la misma versión.
#version 440

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 qt_TexCoord0;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;       // segundos
    float cond;       // 0 despejado, 1 parcial, 2 nublado, 3 lluvia, 4 tormenta,
                      // 5 nieve, 6 granizo, 7 niebla, 8 viento
    float tod;        // 0 amanecer, 1 día, 2 atardecer, 3 noche
    float intensity;  // 0..2
    float wind;       // 0..2
    float dens;       // fracción de partículas
    float mountains;  // 0 / 1
    float radius;     // esquinas, en px
    float width_;
    float height_;
    vec4 accent;      // primario de matugen (tiñe el cielo)
};

void main() {
    qt_TexCoord0 = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;
}
