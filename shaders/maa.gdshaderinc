// Maanpinnan yksityiskohdat valokuvista (assets/luonto/, tools/luonto/maa.py): metsänpohja ja nurmi (nurmi) sekä hiekkasora (sora).
// Kuvat ovat kertoimia (0,5 = pinnan oma väri), joten väri tulee edelleen maankäytöstä. Kuvat ovat maailmankoordinaateissa, ja
// kaukana pienennetty kuva (mipmap) on tasainen 0,5: yksityiskohta häipyy itsestään.

uniform sampler2D maa_nurmi : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D maa_sora : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D maa_normaali : filter_linear_mipmap_anisotropic, repeat_enable;

const float MAA_KOKO = 0.42;  // kuvan toisto: 2,4 m

vec3 maa_lineaariseksi(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(max(c, vec3(0.0)), vec3(2.2)) : c;
}

vec3 maa_ulos(vec3 c) {
	return OUTPUT_IS_SRGB ? pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)) : c;
}

// Metsänpohjan kerroin: sama kuva kahdessa koossa ja kulmassa, joten toisto ei erotu.
vec3 maa_nurmi_kerroin(vec2 p) {
	vec3 a = texture(maa_nurmi, p * MAA_KOKO).rgb;
	vec3 b = texture(maa_nurmi, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) * 0.149).rgb;
	return a * (0.5 + b) * 2.0;
}

vec3 maa_sora_kerroin(vec2 p) {
	return texture(maa_sora, p * MAA_KOKO).rgb * 2.0;
}

// Pinnan kaltevuus (maailman x, z): sora = soran osuus.
vec2 maa_kaltevuus(vec2 p, float sora) {
	vec4 k = texture(maa_normaali, p * MAA_KOKO) * 2.0 - 1.0;
	vec2 g = mix(k.rg, k.ba * 0.7, sora);
	return vec2(g.x, -g.y);
}
