shader_type spatial;
// Reikäpelti tai kaiuttimen ritilä mallin omissa koordinaateissa (verkossa ei tarvita UV:tä): reiät limittäin, ja kaukaa
// katsottuna kuvio häipyy keskiharmaaksi, ettei se välky. taso = kaksi akselia, joiden mukaan reiät jaetaan.

uniform vec3 vari : source_color = vec3(0.10, 0.10, 0.11);
uniform vec3 reika : source_color = vec3(0.012, 0.012, 0.013);
uniform vec3 akseli_u = vec3(1.0, 0.0, 0.0);
uniform vec3 akseli_v = vec3(0.0, 1.0, 0.0);
uniform float jako = 0.004;       // reikien väli (m)
uniform float osuus = 0.34;       // reiän säde jaosta
uniform float metalli = 0.4;
uniform float karheus = 0.45;

varying vec2 kohta;

void vertex() {
	kohta = vec2(dot(VERTEX, akseli_u), dot(VERTEX, akseli_v)) / jako;
}

void fragment() {
	vec2 p = vec2(kohta.x, kohta.y / 0.866);
	float rivi = floor(p.y);
	p.x += 0.5 * mod(rivi, 2.0);
	vec2 q = fract(p) - 0.5;
	q.y *= 0.866;
	float leveys = max(length(fwidth(kohta)), 0.001);
	float r = 1.0 - smoothstep(osuus - leveys * 0.7, osuus + leveys * 0.7, length(q));
	float keski = 3.6276 * osuus * osuus;
	r = mix(r, keski, smoothstep(0.35, 0.9, leveys));
	ALBEDO = mix(vari, reika, r);
	METALLIC = metalli * (1.0 - r);
	ROUGHNESS = mix(karheus, 0.95, r);
	SPECULAR = 0.5 * (1.0 - r);
}
