// Proyeccion y azar compartidos. El mundo esta en metros: x derecha, y arriba, z hacia el fondo.
uniform vec2 vp = vec2(1280.0, 720.0);
uniform float t = 0.0;
uniform float seed = 0.0;
uniform vec3 origin = vec3(0.0);
global uniform vec2 pan;     // giro del telefono en modo camara, en alturas de pantalla

const float DIST = 450.0;    // metros entre el publico y el lanzamiento
const float FOCAL = 1.05;    // en alturas de pantalla
const float HORIZON = 0.80;  // altura del horizonte (0 arriba, 1 abajo)

vec3 hash3(float a, float b) {
	uvec3 v = uvec3(uint(int(a) + 4096), uint(int(b) + 977), 1597334677u);
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> uvec3(16u);
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return vec3(v & uvec3(65535u)) / 65535.0;
}

vec3 rand_dir(vec3 r) {
	float z = r.x * 2.0 - 1.0;
	float a = r.y * 6.2831853;
	return vec3(sqrt(max(0.0, 1.0 - z * z)) * vec2(cos(a), sin(a)), z);
}

vec2 project(vec3 p) {
	float k = FOCAL * vp.y / max(60.0, DIST + p.z);
	return vec2(vp.x * 0.5 + p.x * k, vp.y * HORIZON - p.y * k) + pan * vp.y;
}

float px_per_m(float z) { return FOCAL * vp.y / max(60.0, DIST + z); }
