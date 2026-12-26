shader_type spatial;
// Perhon sulan kuitu (scripts/perho_malli.gd): yksikkökartio (pituus 1, säde 1) venytetään ilmentymän mittoihin, taivutetaan ja heilutetaan.
// INSTANCE_CUSTOM: x = pituus (dm), y = tyven säde (mm), z = taivutus (osuus pituudesta, +Z), w = satunnaisluku 0..1.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 tyvi : source_color = vec3(0.3);
uniform vec3 karki : source_color = vec3(0.6);
uniform vec3 hohto : source_color = vec3(0.0);
uniform vec3 hohto2 : source_color = vec3(0.0);
uniform float raidat = 0.0; // kukon sulan tummat poikkiraidat
uniform float heilunta = 0.0; // kärjen liike (osuus pituudesta)
uniform float hajonta = 0.2; // vaaleuden vaihtelu kuidusta toiseen

varying float osuus;
varying float arpa;

void vertex() {
	float u = VERTEX.y;
	float pit = INSTANCE_CUSTOM.x * 0.1;
	float r = INSTANCE_CUSTOM.y * 0.001;
	osuus = u;
	arpa = INSTANCE_CUSTOM.w;
	VERTEX = vec3(VERTEX.x * r, u * pit, VERTEX.z * r);
	VERTEX.z += INSTANCE_CUSTOM.z * pit * u * u;
	float v = TIME * 1.7 + arpa * 6.283;
	VERTEX.x += (sin(v + u * 3.0) + 0.5 * sin(v * 2.3)) * heilunta * pit * u * u;
	VERTEX.z += cos(v * 0.8 + u * 2.0) * heilunta * 0.7 * pit * u * u;
	// Pehmeä valo: normaali kuidun kyljestä hieman kärkeen päin.
	NORMAL = normalize(vec3(NORMAL.x, 0.35, NORMAL.z));
}

void fragment() {
	vec3 c = mix(tyvi, karki, smoothstep(0.05, 0.9, osuus));
	float raita = smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(osuus * 15.0 + arpa * 0.8));
	c *= mix(1.0, mix(0.42, 1.12, raita), raidat);
	c *= 1.0 + (arpa - 0.5) * 2.0 * hajonta;
	float f = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	vec3 h = mix(hohto, hohto2, smoothstep(0.2, 0.9, f + (arpa - 0.5) * 0.5));
	ALBEDO = clamp(c + h * (0.35 + f), vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.45;
	SPECULAR = 0.35;
	BACKLIGHT = ALBEDO * 0.5;
}
