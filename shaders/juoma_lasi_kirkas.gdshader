shader_type spatial;
render_mode cull_back, shadows_disabled;
// Kirkas pullolasi (scripts/juomat.gd): tausta näkyy läpi taittuneena. Tyhjä pullo taittaa vain reunoilta, juoma tekee pullosta
// linssin, joka kääntää taustan peilikuvaksi. Juoman pinta pysyy vaakasuorassa, kun pulloa kallistetaan.
uniform sampler2D ruutu : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 juoma : source_color = vec4(0.97, 0.99, 1.0, 0.0);  // a = sameus: 0 kirkas, 1 peittävä
uniform float pinta = 0.15;
uniform float sade = 0.033;
uniform float muovi = 0.0;
varying float yli;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = (MODEL_MATRIX * vec4(0.0, pinta, 0.0, 1.0)).xyz;
	yli = pinta < 0.0 ? 1.0 : dot(w - o, vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float nv = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float reuna = pow(1.0 - nv, 2.4);
	float neste = 1.0 - smoothstep(-0.0005, 0.0005, yli);
	// Taitto metreinä kuvatasossa -> ruudun osuutena.
	float m = mix(0.35 * sade * reuna, -1.35 * sade, neste);
	vec2 siirto = n.xy * vec2(1.0, -1.0) * m * vec2(PROJECTION_MATRIX[0][0], abs(PROJECTION_MATRIX[1][1])) * 0.5 / max(-VERTEX.z, 0.05);
	vec3 tausta = textureLod(ruutu, clamp(SCREEN_UV + siirto, vec2(0.002), vec2(0.998)), neste * 1.2).rgb;
	// Lasi: vihertävä ja tumma reunoilta, joissa katse kulkee seinämää pitkin.
	vec3 lasi = mix(mix(vec3(0.90, 0.95, 0.93), vec3(0.95, 0.96, 0.97), muovi), mix(vec3(0.26, 0.36, 0.33), vec3(0.55, 0.60, 0.62), muovi), smoothstep(0.0, 0.75, reuna));
	// Juoma: läpi kulkeva valo värjäytyy matkan mukaan (keskellä pisin matka).
	vec3 lapi = pow(max(juoma.rgb, vec3(0.002)), vec3(0.35 + 1.5 * nv * step(0.001, 1.0 - juoma.b)));
	vec3 valo = tausta * lasi * mix(vec3(1.0), lapi, neste);
	float viiva = exp(-pow(yli / 0.0010, 2.0));
	float s = juoma.a * neste;
	vec3 oma = juoma.rgb * mix(1.0, 0.45, reuna) * (0.80 + 0.35 * smoothstep(0.25, 0.45, nv) * (1.0 - smoothstep(0.45, 0.75, nv)));
	ALBEDO = oma * s + vec3(0.25) * viiva;
	EMISSION = valo * (1.0 - s) * (1.0 - 0.35 * viiva);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
}
