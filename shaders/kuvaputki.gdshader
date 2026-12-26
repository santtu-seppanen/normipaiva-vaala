shader_type spatial;
render_mode specular_schlick_ggx;
// Kuvaputkinäytön lasi: ruudun kuva hehkuna, juovat ja aukkomaski (vain läheltä, muuten moiré), reunojen tummuus ja lasin kiilto.
// UV 0..1 = kuva, sen yli meneva osa on lasin mustaa reunaa.
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float paalla = 1.0;      // 0 = virta pois
uniform float avaus = 1.0;       // käynnistys: 0 = piste, 0.3 = viiva, 1 = koko kuva
uniform float kirkkaus = 0.92;
uniform float valke = 0.0;       // lyhyt kirkastuminen (tilan vaihto)

void fragment() {
	vec2 p = UV - 0.5;
	// Lievä tynnyrivääristymä kuten säätämättömässä putkessa
	p *= 1.0 + 0.012 * dot(p, p) * 4.0;
	float ax = max(0.004, smoothstep(0.0, 0.35, avaus));
	float ay = max(0.004, smoothstep(0.30, 0.95, avaus));
	vec2 q = p / vec2(ax, ay) + 0.5;
	vec3 c = texture(kuva, q).rgb;
	vec2 r = smoothstep(vec2(0.0), fwidth(q) + vec2(0.0015), q) * smoothstep(vec2(0.0), fwidth(q) + vec2(0.0015), 1.0 - q);
	float sis = r.x * r.y;
	// Juovat 480 riviä: häipyvät, kun yksi rivi on alle kaksi kuvapistettä
	float rivi = q.y * 480.0;
	float juova = 1.0 - 0.22 * (0.5 + 0.5 * cos(rivi * TAU)) * smoothstep(0.55, 0.22, fwidth(rivi));
	float maski = UV.x * 1000.0;
	float mv = smoothstep(0.5, 0.15, fwidth(maski));
	vec3 m = mix(vec3(1.0), 0.72 + 0.42 * vec3(cos(maski * TAU), cos((maski - 0.333) * TAU), cos((maski - 0.667) * TAU)), mv * 0.6);
	float vig = 1.0 - 0.32 * smoothstep(0.30, 0.78, length(p * vec2(1.05, 1.0)));
	float tiivis = mix(3.5, 1.0, smoothstep(0.3, 0.9, avaus));  // viivana koko kuvan valo on pienellä alalla
	vec3 hehku = c * juova * m * vig * tiivis;
	hehku += vec3(0.002, 0.0026, 0.003);  // musta ei ole aivan musta
	ALBEDO = vec3(0.012, 0.015, 0.014);
	METALLIC = 0.0;
	ROUGHNESS = 0.10;
	SPECULAR = 0.22;
	EMISSION = hehku * sis * paalla * (kirkkaus + valke);
}
