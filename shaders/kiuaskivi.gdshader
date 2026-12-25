shader_type spatial;
// Kiuaskivi (kiuaskivi.gd): rakeinen diabaasi, liuskeen kerrokset, halkeama, noki ja rapautunut pinta. Kuviot lasketaan kiven
// omassa avaruudessa, joten ne pysyvät kivessä, kun sitä käännellään kädessä (kallio.gdshader käyttää maailman koordinaatteja).

uniform vec3 savy : source_color = vec3(0.2, 0.21, 0.2);
uniform float tapla = 0.5;  // vaaleat ja tummat rakeet
uniform float raita = 0.0;  // liuskeen kerrokset kiven Y-suunnassa
uniform float raita_tiheys = 260.0;
uniform float halkeama = 0.0;  // halkeama kiven ympäri tasossa halki
uniform vec4 halki = vec4(0.3, 0.2, 0.93, 0.0);  // tason normaali (xyz) ja etäisyys origosta (w)
uniform float noki = 0.0;  // kiukaan noki
uniform float rapautuma = 0.0;  // vaalea, mureneva pinta ja säröverkko
uniform float korostus = 0.0;  // tähtäimen alla: lämmin reunahehku
uniform float siemen = 0.0;
uniform float mitta = 1.0;  // verkon mittakaava (kasan kivet ovat yksikön kokoisia verkkoja pienennettyinä)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

varying vec3 opos;
varying vec3 onrm;

void vertex() {
	opos = VERTEX;
	onrm = NORMAL;
}

// Kohina kolmelta sivulta kiven normaalin mukaan painotettuna.
float n3(vec3 p, vec3 w) {
	return texture(noise_tex, p.yz).r * w.x + texture(noise_tex, p.xz).r * w.y + texture(noise_tex, p.xy).r * w.z;
}

void fragment() {
	vec3 w = abs(normalize(onrm));
	w = w * w;
	w /= (w.x + w.y + w.z);
	vec3 p = opos * mitta + vec3(siemen * 0.37, siemen * 0.11, siemen * 0.23);
	float iso = n3(p * 2.6, w);
	float keski = n3(p * 7.0 + 0.4, w);
	float hieno = n3(p * 19.0 + 0.7, w);
	vec3 c = savy * (0.72 + 0.56 * iso);
	// Rakeet: vaaleat maasälpärakeet ja tummat pilkut.
	c = mix(c, c * 1.9 + 0.045, smoothstep(0.6, 0.72, hieno) * tapla);
	c *= 1.0 - 0.4 * smoothstep(0.4, 0.28, hieno) * tapla;
	c = mix(c, c * vec3(1.12, 1.02, 0.9), smoothstep(0.5, 0.75, keski) * 0.35);
	// Liuske: vaaleat ja tummat kerrokset, kerrosten rajoissa ohut varjo ja ruosteen sävy. Laattojen tasaisilla pinnoilla ei raitaa.
	float kylki = 1.0 - smoothstep(0.55, 0.9, abs(normalize(onrm).y));
	float k = opos.y * raita_tiheys + (iso - 0.5) * 5.0 + keski * 2.0;
	float juova = 0.5 + 0.5 * sin(k);
	c = mix(c, c * mix(0.62, 1.4, juova), raita * kylki);
	c *= 1.0 - 0.5 * smoothstep(0.86, 1.0, abs(sin(k * 0.5))) * raita * kylki;
	c = mix(c, vec3(0.4, 0.26, 0.15) * (0.7 + 0.6 * hieno), raita * 0.22 * smoothstep(0.55, 0.8, n3(p * 14.0 + 2.0, w)));
	// Halkeama: tumma viiva ja sen ympärillä vaaleampi lohkeama.
	float d = dot(opos, normalize(halki.xyz)) - halki.w + (n3(p * 6.0 + 1.3, w) - 0.5) * 0.02;
	float viiva = 1.0 - smoothstep(0.0011, 0.0032, abs(d));
	float reuna = (1.0 - smoothstep(0.003, 0.011, abs(d))) * (1.0 - viiva);
	c = mix(c, c * 1.7 + 0.04, reuna * halkeama * 0.7);
	c = mix(c, vec3(0.015, 0.014, 0.013), viiva * halkeama);
	// Rapautunut kiuaskivi: vaalea, punertava ja tuhkainen, säröverkko.
	float rap = rapautuma * smoothstep(0.3, 0.62, iso * 0.6 + keski * 0.5);
	c = mix(c, vec3(0.3, 0.25, 0.21) * (0.6 + 0.8 * hieno), rap);
	c = mix(c, vec3(0.27, 0.13, 0.07), rapautuma * 0.45 * smoothstep(0.56, 0.74, n3(p * 4.0 + 7.3, w)));  // ruostetta
	float saro = (1.0 - smoothstep(0.0, 0.02, abs(n3(p * 5.0 + 3.1, w) - 0.5))) + (1.0 - smoothstep(0.0, 0.016, abs(n3(p * 8.0 + 5.7, w) - 0.5)));
	c *= 1.0 - 0.45 * clamp(saro, 0.0, 1.0) * rapautuma;
	// Lohkojen raot (pisteväri 0 leikkauksen reunalla): lika ja varjo särössä.
	c *= mix(0.2, 1.0, smoothstep(0.0, 0.32, COLOR.r));
	// Noki: tasaisesti tummempi, painanteissa mustaa.
	c = mix(c, vec3(0.03, 0.027, 0.025), noki * (0.5 + 0.5 * smoothstep(0.35, 0.65, iso)));
	ALBEDO = c;
	ROUGHNESS = mix(0.82, 0.97, max(rapautuma, noki));
	SPECULAR = 0.3;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	EMISSION = vec3(1.0, 0.86, 0.55) * korostus * (0.07 + 0.55 * fres);
}
