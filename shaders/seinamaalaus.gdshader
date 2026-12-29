shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode depth_draw_never, specular_disabled, cull_back;
#else
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
#endif
// Lautaan maalattu kuva (kuvakirkon_holvi.gd): tekstuuri on maalin heijastavuus valkoiseen lautaan nähden (valkoinen = 1), ja se kerrotaan
// valmiiksi valaistun lautapinnan päälle, joten valo, saumat ja halkeamat näkyvät maalauksen läpi. Kiikarilla katsottuna kuvapiste on
// ruudulla monen pikselin kokoinen: silloin tekstuuri luetaan Catmull-Rom-suodolla, jottei kuva näytä palikoilta.
// OpenGL (selain) tummentaa kerrotun pinnan lähes mustaksi, koska sävynmuunnos tehdään jokaiselle piirrolle erikseen. Siellä kerto jaetaan
// kahtia: kuvan tummin kanava himmentää laudan alfalla ja loppu väri tulee omasta, laudan valaistuksesta.

uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float voima = 1.0;
uniform vec3 lauta : source_color = vec3(0.86, 0.84, 0.79);  // maalatun laudan väri (vain OpenGL)

vec3 terava(sampler2D t, vec2 uv, vec2 koko) {
	vec2 p = uv * koko;
	vec2 c = floor(p - 0.5) + 0.5;
	vec2 f = p - c;
	vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
	vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
	vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
	vec2 w3 = f * f * (-0.5 + 0.5 * f);
	vec2 w12 = w1 + w2;
	vec2 t0 = (c - 1.0) / koko;
	vec2 t3 = (c + 2.0) / koko;
	vec2 t12 = (c + w2 / w12) / koko;
	vec3 o = textureLod(t, vec2(t12.x, t0.y), 0.0).rgb * w12.x * w0.y;
	o += textureLod(t, vec2(t0.x, t12.y), 0.0).rgb * w0.x * w12.y;
	o += textureLod(t, t12, 0.0).rgb * w12.x * w12.y;
	o += textureLod(t, vec2(t3.x, t12.y), 0.0).rgb * w3.x * w12.y;
	o += textureLod(t, vec2(t12.x, t3.y), 0.0).rgb * w12.x * w3.y;
	float s = w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y;
	return clamp(o / s, 0.0, 1.0);
}

void fragment() {
	vec2 koko = vec2(textureSize(kuva, 0));
	vec2 d = fwidth(UV) * koko;
	vec3 c = texture(kuva, UV).rgb;
	float lahella = 1.0 - smoothstep(0.55, 0.95, max(d.x, d.y));  // kuvapiste yli pikselin kokoinen
	if (lahella > 0.0) {
		c = mix(c, terava(kuva, UV, koko), lahella);
	}
	c = mix(vec3(1.0), c, voima);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 k = OUTPUT_IS_SRGB ? c : pow(c, vec3(1.0 / 2.2));
	float pohja = min(k.r, min(k.g, k.b));
	float peitto = 1.0 - pohja;
	ALBEDO = lauta * (k - pohja) / max(peitto, 0.004);
	ROUGHNESS = 1.0;
	ALPHA = peitto;
#else
	ALBEDO = c;
#endif
}
