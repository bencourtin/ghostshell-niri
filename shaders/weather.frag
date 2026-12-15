// Escena de clima animado (clima.dc.html) en un solo pase.
// Capas, de atrás a delante: cielo, estrellas, sol/luna, montañas, nubes,
// precipitación, rayo, niebla y viento. Recompilar: scripts/build-shaders.sh
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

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

float hash(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453); }
vec3 rgb(int c) { return vec3((c >> 16) & 255, (c >> 8) & 255, c & 255) / 255.0; }
void paint(inout vec3 col, vec3 c, float a) { col = mix(col, c, clamp(a, 0.0, 1.0)); }
float disc(vec2 p, vec2 c, float r) { return 1.0 - smoothstep(r - 0.8, r + 0.8, length(p - c)); }
float ellipse(vec2 p, vec2 c, vec2 r) { return 1.0 - smoothstep(0.8, 1.12, length((p - c) / r)); }

const int SKY[24] = int[24](
    0x3b3a63, 0xf2a07b, 0x2f80d0, 0xa9dcff, 0x3a2a5a, 0xff8a5c, 0x0b1226, 0x26345c,
    0x4a4a5e, 0x9a8a8c, 0x6b7a88, 0xa7b3bd, 0x3a3550, 0x8a6a70, 0x10151f, 0x232c3c,
    0x2b2a3a, 0x5f5560, 0x39424d, 0x5a6572, 0x241f33, 0x4d4458, 0x07090f, 0x171c28);
const int CLOUD[12] = int[12](
    0xffd9c4, 0xffffff, 0xffbfa8, 0x7f8bab,
    0xb7aaa8, 0xc9d1d9, 0x9d8a93, 0x4a5469,
    0x5a5565, 0x59626d, 0x4d4458, 0x2a3040);
// x e y en % del ancho/alto; ancho en fracción del ancho.
const vec3 SLOTS[7] = vec3[7](
    vec3(-5, 6, .62), vec3(40, 2, .55), vec3(18, 16, .5), vec3(62, 14, .6),
    vec3(2, -2, .5), vec3(50, 22, .45), vec3(30, 8, .7));

// Silueta de la cordillera: y (0..1 dentro de la franja) según x.
float ridge(float x) {
    const vec2 P[9] = vec2[9](vec2(0, .62), vec2(.10, .44), vec2(.22, .58), vec2(.38, .28),
        vec2(.52, .50), vec2(.66, .34), vec2(.80, .54), vec2(.92, .40), vec2(1, .52));
    for (int i = 0; i < 8; i++)
        if (x <= P[i + 1].x)
            return mix(P[i].y, P[i + 1].y, (x - P[i].x) / (P[i + 1].x - P[i].x));
    return .52;
}

// Distancia con signo (negativa dentro) al polígono del rayo, en 0..1.
float bolt(vec2 p) {
    const vec2 V[7] = vec2[7](vec2(.55, 0), vec2(.25, .45), vec2(.48, .45), vec2(.20, 1),
        vec2(.80, .38), vec2(.52, .38), vec2(.75, 0));
    bool inside = false;
    for (int i = 0, j = 6; i < 7; j = i++)
        if ((V[i].y > p.y) != (V[j].y > p.y) && p.x < (V[j].x - V[i].x) * (p.y - V[i].y) / (V[j].y - V[i].y) + V[i].x)
            inside = !inside;
    return inside ? 1.0 : 0.0;
}

void main() {
    vec2 size = vec2(width_, height_);
    vec2 p = qt_TexCoord0 * size;
    float S = width_, H = height_;
    int C = int(cond + .5), T = int(tod + .5), I = int(intensity + .5);
    bool gray = C == 2 || C == 3 || C == 5 || C == 6 || C == 7;
    bool storm = C == 4;
    bool openSky = C == 0 || C == 1 || C == 8;
    bool hazy = C == 2 || C == 7;
    bool night = T == 3;
    bool icon = S < 60.0;   // círculos pequeños: formas más gruesas

    // ---------- cielo ----------
    int pal = (storm ? 16 : gray ? 8 : 0) + T * 2;
    vec3 col = mix(rgb(SKY[pal]), rgb(SKY[pal + 1]), qt_TexCoord0.y);
    col = mix(col, accent.rgb, .14);

    // ---------- estrellas ----------
    if (night && openSky && !icon) {
        float cell = max(12.0, sqrt(S * H * .55 / max(1.0, 30.0 * dens)));
        vec2 id = floor(p / cell);
        float n = id.x + id.y * 57.0;
        vec2 c = (id + .15 + .7 * vec2(hash(n), hash(n + 1.0))) * cell;
        float tw = .6 + .4 * sin(time * (1.3 + hash(n + 2.0) * 1.8) + hash(n + 3.0) * 6.28);
        if (p.y < H * .55)
            paint(col, vec3(1), disc(p, c, .6 + hash(n + 4.0)) * tw);
    }

    // ---------- sol / luna ----------
    if (openSky || hazy) {
        float op = hazy ? .45 : 1.0;
        if (night) {
            float m = max(S * .15, icon ? S * .42 : 0.0);
            vec2 c = icon ? vec2(S * .62, H * .36) : vec2(S * .68 + m * .5, H * .12 + m * .5);
            float d = length(p - c);
            paint(col, vec3(.94, .94, .82), .28 * op * exp(-max(d - m * .5, 0.0) / (m * .35)));
            // creciente: el disco menos otro desplazado
            float a = disc(p, c, m * .5) * (1.0 - disc(p, c + vec2(m * .22, -m * .05), m * .5));
            paint(col, rgb(0xf1eed8), a * op);
        } else {
            float sz = S * (icon ? .42 : .2);
            vec2 pos = T == 0 ? vec2(.18, .50) : T == 2 ? vec2(.74, .50) : vec2(.66, .18);
            if (icon)
                pos = vec2(.6, .4);
            vec2 v = p - pos * size;
            float d = length(v);
            float ang = atan(v.y, v.x) + time * 6.2832 / 50.0;
            float ray = smoothstep(.55, .9, sin(ang * 15.0));
            float ring = smoothstep(sz * .55, sz * .75, d) * (1.0 - smoothstep(sz * .8, sz * 1.5, d));
            paint(col, vec3(1, .9, .59), ray * ring * .5 * op);
            float pulse = 1.0 + .035 * (1.0 - cos(time * 1.2566));
            float r = sz * .5 * pulse;
            paint(col, vec3(1, .78, .39), .5 * op * exp(-max(d - r, 0.0) / (sz * .4)));
            vec3 mid = T == 1 ? rgb(0xfff3b8) : rgb(0xffd0a0);
            vec3 sun = mix(vec3(1), mid, smoothstep(.3, .6, d / r));
            sun = mix(sun, rgb(0xffc24a), smoothstep(.6, 1.0, d / r));
            paint(col, sun, disc(p, pos * size, r) * op);
        }
    }

    // ---------- cordillera ----------
    if (mountains > .5) {
        float band = H * .24, y0 = H - band;
        float ry = y0 + ridge(qt_TexCoord0.x) * band;
        vec3 mc = night ? rgb(0x0a0f18) : T == 1 ? rgb(0x3a4a5c) : rgb(0x2b2a3f);
        paint(col, mix(mc, accent.rgb, .14), smoothstep(ry - .8, ry + .8, p.y) * .95);
        // nieve en la cumbre principal
        float x = qt_TexCoord0.x;
        if (x > .34 && x < .43) {
            float depth = band * .10 * (1.0 - abs(x - .385) / .045);
            float a = smoothstep(ry - .8, ry + .8, p.y) * (1.0 - smoothstep(ry + depth, ry + depth + 1.5, p.y));
            paint(col, vec3(1), a * (night ? .3 : .75));
        }
    }

    // ---------- nubes ----------
    int nCloud = C == 0 ? 0 : C == 1 ? 3 : C == 4 ? 7 : C == 5 ? 5 : C == 8 ? 4 : C == 7 ? 2 : 6;
    if (icon)
        nCloud = min(nCloud, 3);
    vec3 top = rgb(CLOUD[(storm ? 8 : gray ? 4 : 0) + T]);
    vec3 base = top * .72;
    for (int i = 0; i < nCloud; i++) {
        float fi = float(i);
        float cw = S * SLOTS[i].z * (storm ? 1.15 : 1.0), ch = cw * .5;
        float dur = (24.0 + hash(fi + 3.0) * 20.0) / (1.0 + wind * .9);
        float x0 = SLOTS[i].x * .01 * S, dx;
        if (wind > 1.5) {   // viento fuerte: cruzan la escena
            float t = fract(time / (dur * .45) + hash(fi + 9.0));
            x0 = 0.0;
            dx = mix(-.9 * S, S * 1.2, t);
        } else {            // van y vienen
            dx = cw * .12 * sin(time * 3.1416 / dur + hash(fi + 9.0) * 6.28);
        }
        vec2 q = (p - vec2(x0 + dx, (SLOTS[i].y * .01 + (icon ? .16 : 0.0)) * H)) / vec2(cw, ch);
        if (q.x < -.1 || q.x > 1.1 || q.y < -.1 || q.y > 1.2)
            continue;
        float op = C == 7 ? .35 : .95;
        paint(col, base, ellipse(q, vec2(.50, .80), vec2(.36, .21)) * op);
        float a = max(ellipse(q, vec2(.26, .64), vec2(.23, .29)),
                  max(ellipse(q, vec2(.50, .42), vec2(.20, .38)), ellipse(q, vec2(.74, .62), vec2(.23, .30))));
        paint(col, top, a * op);
    }

    // ---------- lluvia ----------
    if (C == 3 || C == 4) {
        int k = C == 4 ? max(I, 1) : I;
        float n = (k == 0 ? 28.0 : k == 1 ? 60.0 : 110.0) * dens;
        float cw = S * 1.15 / max(n * .5, 3.0);
        float slope = wind * S * .1 / (H * 1.2);
        float len = S * (.04 + .015 * float(k)) * (icon ? 2.5 : 1.0);
        float w = max(1.0, S * (.0032 + .001 * float(k)));
        for (int layer = 0; layer < 2; layer++) {
            float xs = p.x - p.y * slope + float(layer) * cw * .5 + S * .2;
            float id = floor(xs / cw) + float(layer) * 101.0;
            float dur = (.95 - .2 * float(k)) * (.8 + hash(id) * .5) / (1.0 + wind * .25);
            float y = fract(time / dur + hash(id + 1.0)) * (H * 1.2 + len) - len;
            float cx = (.2 + .6 * hash(id + 2.0)) * cw;
            float along = (p.y - y) / len;
            float a = (1.0 - smoothstep(w * .5, w * .5 + .8, abs(mod(xs, cw) - cx)))
                    * step(0.0, along) * step(along, 1.0) * along;
            paint(col, vec3(.91, .95, 1), a * (.55 + .45 * hash(id + 3.0)));
        }
    }

    // ---------- nieve y granizo ----------
    if (C == 5 || C == 6) {
        bool snow = C == 5;
        float n = (snow ? (I == 0 ? 30.0 : I == 1 ? 60.0 : 110.0) : (I == 0 ? 20.0 : I == 1 ? 40.0 : 70.0)) * dens;
        float cw = S * 1.12 / max(n * .34, 3.0);
        for (int layer = 0; layer < 3; layer++) {
            float shift = float(layer) * cw * .37 + S * .06;
            float base_id = floor((p.x + shift) / cw);
            for (int k = -1; k <= 1; k++) {
                float id = base_id + float(k) + float(layer) * 131.0;
                float dur = snow ? (7.0 + hash(id) * 6.0) / (1.0 + wind * .4) : (.5 + hash(id) * .25) / (1.0 + wind * .2);
                float t = fract(time / dur + hash(id + 1.0));
                float r = S * (snow ? .003 + hash(id + 2.0) * .005 : .0045 + hash(id + 2.0) * .004);
                r = max(r, icon ? 1.3 : .9);
                float x = (base_id + float(k) + .2 + .6 * hash(id + 3.0)) * cw - shift;
                x += snow ? sin(t * 12.566) * S * (.02 + .02 * wind) : t * wind * S * .05;
                float y = t * H * 1.15 - S * .05;
                vec3 c = snow ? vec3(1) : mix(vec3(1), rgb(0xbcd8f0), smoothstep(0.0, r, length(p - vec2(x, y))));
                paint(col, c, disc(p, vec2(x, y), r) * (snow ? .6 + .4 * hash(id + 4.0) : 1.0));
            }
        }
        if (snow)
            paint(col, vec3(1), .55 * smoothstep(H * .93, H, p.y));
    }

    // ---------- salpicaduras ----------
    if ((C == 3 || C == 4 || C == 6) && I >= 1 && !icon) {
        float cw = S / max(12.0 * dens, 2.0);
        float id = floor(p.x / cw);
        float t = fract(time / .8 + hash(id + 40.0));
        float sc = mix(.2, 1.7, 1.0 - (1.0 - t) * (1.0 - t));
        vec2 c = vec2((id + .2 + .6 * hash(id + 41.0)) * cw, H * (.99 - .05 * hash(id + 42.0)));
        vec2 r = vec2(S * .015, S * .004) * sc;
        float d = abs(length((p - c) / r) - 1.0) * r.y;
        paint(col, vec3(.86, .92, 1), (1.0 - smoothstep(.4, 1.2, d)) * .7 * (1.0 - t));
    }

    // ---------- relámpago y rayo ----------
    if (storm) {
        float t = fract(time / 7.0);
        float f = t > .86 && t < .96 ? (t < .88 ? (t - .86) / .02 : t < .90 ? mix(1.0, .12, (t - .88) / .02)
                  : t < .92 ? mix(.12, .82, (t - .90) / .02) : mix(.82, 0.0, (t - .92) / .04)) : 0.0;
        vec2 v = (qt_TexCoord0 - vec2(.62, .18)) * vec2(1.3, 1.6);
        paint(col, vec3(.82, .87, 1), f * .8 * (1.0 - smoothstep(0.0, 1.0, length(v))));
        vec2 q = (p - vec2(S * .58, H * .06)) / vec2(S * (icon ? .35 : .15), H * .55);
        if (q.x >= 0.0 && q.x <= 1.0 && q.y >= 0.0 && q.y <= 1.0)
            paint(col, vec3(1), bolt(q) * min(1.0, f * 1.4));
    }

    // ---------- niebla ----------
    if (C == 7) {
        for (int i = 0; i < 4; i++) {
            float fi = float(i);
            float y = (qt_TexCoord0.y - (.28 + fi * .14)) / .20;
            if (y < 0.0 || y > 1.0)
                continue;
            float ph = time * 3.1416 / (14.0 + fi * 4.0) + fi * 2.0;
            float wave = .8 + .2 * sin(qt_TexCoord0.x * 6.0 + fi * 1.7 + 2.0 * sin(ph));
            paint(col, rgb(0xe0e6ee), sin(y * 3.1416) * (.55 - fi * .05) * wave);
        }
    }

    // ---------- ráfagas de viento ----------
    if (C == 8 || wind > 1.5) {
        float n = (6.0 + wind * 5.0) * max(dens, .5);
        float rh = H * .72 / n;
        float id = floor((p.y - H * .08) / rh);
        if (id >= 0.0 && id < n) {
            float dur = .9 + hash(id + 60.0) * .9;
            float t = fract(time / dur + hash(id + 61.0));
            float len = S * (.15 + hash(id + 62.0) * .2);
            float x = mix(-S * .3, S * 1.1, t);
            float along = (p.x - x) / len;
            float th = max(1.0, S * .003);
            float y = H * .08 + (id + .5) * rh;
            float fade = min(1.0, min(t, 1.0 - t) / .15);
            if (along >= 0.0 && along <= 1.0)
                paint(col, vec3(1), (1.0 - smoothstep(th * .5, th * .5 + .8, abs(p.y - y))) * sin(along * 3.1416) * .65 * fade);
        }
    }

    // ---------- máscara redondeada (alfa premultiplicado) ----------
    float rad = min(radius, min(size.x, size.y) * .5);
    vec2 q = abs(p - size * .5) - size * .5 + rad;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
    float a = clamp(.5 - d, 0.0, 1.0) * qt_Opacity;
    fragColor = vec4(col * a, a);
}
