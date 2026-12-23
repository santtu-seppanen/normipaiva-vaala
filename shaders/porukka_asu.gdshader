shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kangas.gdshaderinc"
// Jonin ja Esan asun osat (scripts/porukan_asu.gd), kuvio lepoasennon paikasta CUSTOM0.xyz (m, +Y ylös, +Z eteen, vasen +X).
// laji: 0 = golfin satulakenkä (MPFB shoes01, kartan kirkkaus antaa saumat ja nauhat), 1 = golfhansikas, 2 = nahkavyö.
uniform int laji = 0;
uniform vec4 vari : source_color = vec4(0.88, 0.86, 0.80, 1.0);
uniform vec4 vari2 : source_color = vec4(0.22, 0.10, 0.045, 1.0);
uniform sampler2D kartta : source_color, filter_linear_mipmap;
uniform vec3 nivel = vec3(0.6, 1.4, 0.0);  // hansikas: ranteen paikka
uniform float vyo_lev = 0.038;
varying vec3 rp;

void vertex() {
	rp = CUSTOM0.xyz;
}

void fragment() {
	vec3 c = vari.rgb;
	float r = 0.45;
	float korko = 0.0;
	float lahi = 1.0 - smoothstep(0.0005, 0.0018, fwidth(rp.x) + fwidth(rp.y) + fwidth(rp.z));
	float rae = kg_vn(rp * 900.0) * 0.6 + kg_vn(rp * 430.0) * 0.4;
	if (laji == 0) {
		vec3 k = texture(kartta, UV).rgb;
		float valo = dot(k, vec3(0.45, 0.40, 0.15));
		float yksit = clamp(valo / 0.30, 0.25, 1.30);
		float x = abs(rp.x) - 0.108;
		float h = rp.y;
		// Satula: tumma nahka kulkee jalkapöydän yli pohjaan asti, etureuna kaartuu varpaita kohti.
		float etu = rp.z - (0.108 - 0.62 * max(h - 0.01, 0.0) + 0.2 * abs(x));
		float taka = (0.012 + 0.10 * max(0.09 - h, 0.0)) - rp.z;
		float sat = max(etu, taka);
		float s = 1.0 - smoothstep(-0.0006, 0.0006, sat);
		c = mix(vari.rgb, vari2.rgb, s) * mix(1.0, yksit, mix(0.32, 0.85, s));
		c = mix(c, c * 0.45, kg_viiva(sat, 0.0008) * 0.7);
		c = mix(c, vari.rgb * 0.55, kg_tikki(sat + 0.0042, h + x) * s * 0.7);
		float pohja = 1.0 - smoothstep(0.0125, 0.0140, h);
		c = mix(c, vec3(0.115, 0.042, 0.025) * (0.7 + 0.5 * yksit), pohja);  // punaruskea kumipohja
		c = mix(c, vec3(0.52, 0.45, 0.33) * yksit, kg_viiva(h - 0.0150, 0.0014) * 0.8);  // reunus
		// Ruohon ja lian tahrat kärjessä ja pohjan reunassa.
		float tahra = smoothstep(0.58, 0.82, kg_vn(rp * 60.0)) * smoothstep(0.050, 0.016, h);
		c = mix(c, c * vec3(0.52, 0.60, 0.34), tahra * 0.8);
		r = mix(0.30, 0.8, pohja);
		korko = 0.0011 * yksit + 0.0010 * s;
		CLEARCOAT = 0.35 * (1.0 - pohja);
		CLEARCOAT_ROUGHNESS = 0.25;
	} else if (laji == 1) {
		// Golfhansikas: ohut valkoinen nahka, ilmareiät sormissa, tarraläppä kämmenselässä ja kuminauha ranteessa.
		float u = rp.x - nivel.x;
		float w = rp.z - nivel.z;
		float ylos = NORMAL.y;
		c *= 0.93 + 0.10 * rae * lahi + 0.05 * kg_vn(rp * 40.0);
		float selka = step(nivel.y - 0.004, rp.y);
		vec2 g = vec2(u, w) / 0.0052;
		float reika = 1.0 - smoothstep(0.16, 0.24, length(fract(g) - 0.5));
		c = mix(c, vec3(0.30, 0.29, 0.27), reika * selka * step(0.098, u) * lahi * 0.85);
		float la = kg_laatikko(vec2(u - 0.034, w - 0.004), vec2(0.021, 0.024));
		float lp = (1.0 - smoothstep(-0.0004, 0.0004, la)) * selka;
		c = mix(c, c * 0.5, (1.0 - smoothstep(0.0, 0.0035, la)) * step(0.0, la) * selka * 0.6);
		c = mix(c, vari2.rgb, lp);
		c = mix(c, vari.rgb, kg_tikki(la + 0.0028, u + w) * lp);
		// Lippu: tanko ranteeseen päin, viiri tangon päästä sivulle kapeneva.
		float ve = clamp((w - 0.0010) / 0.0105, 0.0, 1.0);
		float viiri = max(abs(u - 0.0275) - 0.0042 * (1.0 - ve), max(0.0010 - w, w - 0.0115));
		float lippu = min(kg_laatikko(vec2(u - 0.034, w - 0.0010), vec2(0.0108, 0.0009)), viiri);
		c = mix(c, vari.rgb, (1.0 - smoothstep(-0.0002, 0.0004, lippu)) * lp);
		korko = 0.0016 * lp + 0.00016 * rae * lahi;
		float ryppy = smoothstep(0.012, 0.0, u) * (0.5 + 0.5 * sin(u * 2600.0));
		c *= 1.0 - 0.18 * ryppy * lahi;
		korko += 0.0008 * ryppy * lahi;
		c = mix(c, c * 0.6, kg_viiva(rp.y - nivel.y + 0.002, 0.0007) * step(0.085, u) * 0.7);  // sormien sivusauma
		r = 0.62;
	} else {
		// Vyö: nahan rakeet, reunatikit, kuluma ja reikärivi soljesta hahmon vasemmalle.
		float h = 0.5 * vyo_lev - (UV.y * 1024.0 - 20.0) / 3000.0;
		float a = atan(rp.x, rp.z - 0.045);
		float m = a * 0.165;
		c *= 0.76 + 0.34 * kg_vn(rp * 45.0) + 0.16 * (rae - 0.5) * lahi;
		c = mix(c, vari2.rgb, max(kg_tikki(abs(h) - vyo_lev * 0.5 + 0.0042, m), 0.0) * 0.9);
		c *= 0.70 + 0.30 * smoothstep(vyo_lev * 0.5, vyo_lev * 0.5 - 0.0028, abs(h));
		float re = length(vec2(abs(fract((m - 0.048) / 0.024) - 0.5) * 0.024 - 0.0, h));
		c = mix(c, vec3(0.015), (1.0 - smoothstep(0.0016, 0.0022, re)) * step(0.034, m) * step(m, 0.125));
		korko = 0.00022 * rae * lahi;
		r = 0.42 + 0.15 * kg_vn(rp * 45.0);
	}
	if (korko != 0.0) {
		NORMAL = kg_kohouma(NORMAL, VERTEX, korko);
	}
	ALBEDO = FRONT_FACING ? c : c * 0.3;
	ROUGHNESS = r;
	SPECULAR = 0.45;
}
