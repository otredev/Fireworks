const float PALITO = 1.0;
float vivo(float s) { return smoothstep(0.0, 0.5, s) * (1.0 - smoothstep(dura - 0.5, dura, s)); }
vec3 vara(float edad, float alto) { return mano(edad) + vec3(0.17, 0.985, 0.0) * alto; }
float quema(float s) { return mix(112.0, 21.0, clamp(s / dura, 0.0, 1.0)); }
vec3 punta(float edad) { return vara(edad, quema(max(0.0, t - edad))); }
void chispa(float id, vec3 r, vec3 q, inout vec3 a, inout vec3 b, inout vec3 col, inout float tam) {
  float f = 0.75 + 0.5 * hash3(id, floor(t * 34.0)).x;
  float on = vivo(t);
  float queda = 1.0 - smoothstep(dura + 0.2, dura + 1.4, t);
  vec3 vivoC = mix(color, vec3(1.0, 0.86, 0.55), 0.30);
  vec3 brasa = color * vec3(1.0, 0.52, 0.35);
  vec3 p = punta(0.0);
  float hq = quema(t);
  if (id < 1.0) { a = p; tam = 4.6 * (0.85 + 0.3 * f); col = mix(color, vec3(1.0, 0.90, 0.62), 0.7) * 20.0 * f * on; }
  else if (id < 2.0) { a = p; tam = 17.0; col = color * 0.85 * f * on; }
  else if (id < 202.0) {
    float grano = step(46.0, id);
    float h = grano < 0.5 ? (id - 2.0) * 4.2 - 62.0 : mix(20.0, 122.0, r.x);
    float madera = 1.0 - smoothstep(17.0, 20.5, h);
    float arriba = smoothstep(-2.0, 2.0, h - hq);
    float gordo = mix(mix(2.7, 3.1, smoothstep(20.0, 110.0, h)) * mix(1.0, 0.62, arriba), 1.25, madera);
    float lado = (r.y - 0.5) * gordo * 0.95;
    vec3 c = vara(0.0, h) + vec3(0.985, -0.17, 0.0) * lado * grano;
    float lejos = abs(h - hq);
    float medio = 0.5 * (4.2 - 0.83 * gordo);
    a = vara(0.0, h + medio); b = vara(0.0, h - medio); tam = gordo * (0.93 + 0.14 * q.x);
    vec3 luz = mix(vec3(0.019, 0.015, 0.012), vec3(0.040, 0.025, 0.013), madera) + mix(color, vec3(1.0, 0.80, 0.62), 0.55) * on * (0.26 * exp(-lejos / 7.0) + 0.022 * exp(-lejos / 34.0)) * (0.9 + 0.2 * f);
    luz *= mix(1.0, 0.6, arriba);
    col = luz * (0.62 + 0.55 * q.y);
    if (grano > 0.5) { a = c; b = c; tam = 0.42 + 0.5 * q.x; col = luz * (0.5 + 3.6 * q.y * q.y * q.y); }
    col += brasa * 3.5 * arriba * exp(-lejos / 3.5) * on * (1.0 - madera);
    col *= PALITO * queda * smoothstep(0.0, 0.25, t);
  }
  else if (id < 222.0) {
    float e0 = (id - 202.0) * 0.02;
    a = punta(e0); b = punta(e0 + 0.02); tam = 1.7 * (1.0 - e0 / 0.42);
    col = color * 2.6 * pow(1.0 - e0 / 0.42, 2.0) * step(0.8, distance(a, b)) * vivo(t - e0);
  }
  else if (id < 482.0) {
    float ciclo = 0.07 + 0.10 * r.x;
    float s = t + r.y * ciclo;
    float vuelta = floor(s / ciclo);
    float e = s - vuelta * ciclo;
    vec3 u = hash3(id + 11.0, seed + vuelta * 7.0);
    vec3 w = hash3(id + 3300.0, seed + vuelta * 7.0);
    vec3 dir = rand_dir(u);
    float largo = 12.0 + 44.0 * w.x * w.x;
    float k = e / ciclo;
    vec3 o = punta(e);
    a = o + dir * largo * min(1.0, 0.35 + k * 1.1) - vec3(0.0, 3.0 * k * k, 0.0);
    b = o + dir * largo * max(0.0, k * 1.5 - 0.5);
    tam = 0.24 + 0.22 * w.y;
    col = mix(vivoC, color, 0.35 + 0.65 * k) * (1.6 + 4.5 * w.z * w.z) * (1.0 - k * k) * vivo(t - e);
  }
  else {
    float g = floor((id - 482.0) / 10.0);
    float hijo = mod(id - 482.0, 10.0);
    vec3 h = hash3(g + 900.0, seed);
    float vida = 0.12 + 0.34 * h.y * h.y;
    float rama = 0.13;
    float ciclo = vida + rama;
    float s = t + h.x * ciclo;
    float vuelta = floor(s / ciclo);
    float e = s - vuelta * ciclo;
    float on2 = vivo(t - e);
    vec3 u = hash3(g + 40.0, seed + vuelta * 3.0);
    vec3 w = hash3(g + 7000.0, seed + vuelta * 3.0);
    vec3 dir = rand_dir(u);
    float vel = 130.0 + 260.0 * w.x;
    vec3 o = punta(e);
    float tiene = step(0.5, w.y);
    if (hijo < 0.5) {
      float x = min(e, vida);
      float ant = max(0.0, x - 0.06 - 0.08 * w.y);
      a = o + dir * vel * (1.0 - exp(-3.2 * x)) / 3.2 - vec3(0.0, 40.0 * x * x, 0.0);
      b = o + dir * vel * (1.0 - exp(-3.2 * ant)) / 3.2 - vec3(0.0, 40.0 * ant * ant, 0.0);
      tam = 0.50 + 0.55 * w.z * w.z;
      col = mix(vivoC, brasa, smoothstep(0.1, 1.0, e / vida)) * (1.8 + 4.2 * w.z * w.z) * step(e, vida) * on2;
    } else {
      float y = e - vida;
      vec3 c = o + dir * vel * (1.0 - exp(-3.2 * vida)) / 3.2 - vec3(0.0, 40.0 * vida * vida, 0.0);
      float fin = 1.0 - smoothstep(0.45, 1.0, y / rama);
      if (hijo < 1.5) { a = c; tam = 0.85; col = vivoC * 4.0 * step(0.0, y) * fin * tiene * on2; }
      else {
        vec3 d2 = rand_dir(hash3(id + 300.0, seed + vuelta * 5.0));
        float largo = (4.0 + 12.0 * q.x * q.x) * (0.7 + 0.7 * w.z);
        b = c;
        a = c + d2 * largo * min(1.0, y / 0.035);
        b = c + d2 * largo * 0.8 * clamp((y - 0.06) / 0.07, 0.0, 1.0);
        tam = 0.21;
        col = mix(vivoC, color, y / rama) * 4.6 * step(0.0, y) * fin * tiene * on2;
      }
    }
  }
}
