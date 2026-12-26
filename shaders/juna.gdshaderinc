// Junien yhteiset apufunktiot (junamalli.gd): maalaus ja ikkunat lasketaan kappaleen omissa koordinaateissa (metrejä, y = 0
// kiskon yläpinta, -Z = keula), joten raidat, saumat ja ikkunat ovat teräviä miltä etäisyydeltä tahansa eivätkä vaadi tekstuuria.

// Pehmennetty väli a..b.
float vali(float v, float a, float b) {
	float f = max(fwidth(v), 0.0005) * 0.6;
	return smoothstep(a - f, a + f, v) * (1.0 - smoothstep(b - f, b + f, v));
}

// Viiva kohdassa 0, w = puolileveys.
float viiva(float v, float w) {
	float f = max(fwidth(v), 0.0005) * 0.6;
	return (1.0 - smoothstep(w - f, w + f, abs(v))) * min(1.0, w / f);
}

// Pyöristetty suorakaide: k = puolikkaat, r = nurkan säde. Alle 0 = sisällä.
float ruutu(vec2 q, vec2 k, float r) {
	vec2 d = abs(q) - k + r;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - r;
}

float sisalla(float d) {
	return 1.0 - smoothstep(-0.6, 0.6, d / max(fwidth(d), 0.0005));
}
