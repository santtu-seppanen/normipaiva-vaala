shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// Metsän lähipuun latvus oksakorteista (foliage.gd): oksakuva alfaleikkauksella, tuulihuojunta oksien kärjissä.
// UV2.x = varjo latvuksen sisällä, UV2.y = osuus oksan kärkeen. Ei pisteväreissä: OpenGL (selain) kertoo ne monistetun verkon
// (MultiMesh) omalla värillä, joka on nolla, kun käytössä on vain custom data.

#include "res://shaders/forest_tree.gdshaderinc"

uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 color = vec3(1.0);
uniform float sway = 0.06;
uniform float cutoff = 0.42;
uniform float lapi = 0.5;  // valon läpäisy: lehdet kuultavat vastavalossa, neulaset vähemmän

void vertex() {
	float hh = max(VERTEX.y, 0.0);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float tn;
	place_tree(v, n, INSTANCE_ID, INSTANCE_CUSTOM.xy, MODEL_MATRIX, tn);
	float s = sin(TIME * 1.3 + v.x * 0.13 + v.z * 0.09) * sway * hh * 0.12
		+ sin(TIME * 2.9 + v.x * 1.3 + v.y * 1.7) * sway * 0.5 * UV2.y;
	v.x += s;
	v.z += s * 0.6;
	VERTEX = v;
	NORMAL = n;
	tint = tn;
	wpos = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
}

void fragment() {
	vec4 t = texture(leaf_tex, UV);
	float nz = texture(noise_tex, UV * 3.0 + wpos.xz * 0.05).r;  // neulastupsut: näkyy vielä 60 m:n päästä
	// Kameran edessä (alle 3 m) lehvästö harvenee lehti ja tupsu kerrallaan, ettei se peitä näkymää.
	float d = length(VERTEX);
	if (d < 3.0 && nz * 0.7 + 0.15 > (d - 0.7) / 2.3) {
		discard;
	}
	// Pienennetyn kuvan peitto harvenee: alfaa vahvistetaan mipmap-tason mukaan, muuten latvus ohenee etäällä.
	vec2 px = UV * vec2(textureSize(leaf_tex, 0));
	float taso = max(0.0, 0.5 * log2(max(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px))), 1.0)));
	vec3 c = lineaariseksi(t.rgb) * color * (1.0 + tint * 0.4) * (0.62 + nz * 0.76);
	c.r *= 1.0 + tint * 0.25;  // osa puista kellertävämpiä
	ALBEDO = ulos(c * mix(0.35, 1.0, UV2.x));
	ALPHA = clamp(t.a * (1.0 + taso * 0.3), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ROUGHNESS = 0.85;
	SPECULAR = 0.0;  // kiilto harmaannuttaisi latvuksen beigeksi, kun aurinko paistaa vastaan
	BACKLIGHT = ulos(c * lapi * UV2.x);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;  // moottori kääntää takapinnan normaalin: latvuksen normaali osoittaa aina keskeltä ulos
	}
}
