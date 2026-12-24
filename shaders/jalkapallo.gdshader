shader_type spatial;
// Jalkapallo: 12 mustaa viisikulmiota ikosaedrin kärjissä, 20 valkoista kuusikulmiota ja saumat niiden välissä.

varying vec3 suunta;

void vertex() {
	suunta = normalize(VERTEX);
}

void fragment() {
	const float g = 1.618034;
	vec3 n = normalize(suunta);
	float eka = -1.0;
	float toka = -1.0;
	bool musta = false;
	for (int i = 0; i < 32; i++) {
		vec3 c;
		float a = (i & 1) == 0 ? 1.0 : -1.0;
		float b = (i & 2) == 0 ? 1.0 : -1.0;
		if (i < 12) {  // ikosaedrin kärjet
			vec3 q = vec3(0.0, a, b * g);
			c = i < 4 ? q : (i < 8 ? q.yzx : q.zxy);
		} else if (i < 20) {  // kuution kärjet
			c = vec3(a, b, ((i - 12) & 4) == 0 ? 1.0 : -1.0);
		} else {
			vec3 q = vec3(0.0, a / g, b * g);
			c = i < 24 ? q.xzy : (i < 28 ? q.zyx : q.yxz);
		}
		float d = dot(n, normalize(c)) - (i < 12 ? 0.022 : 0.0);  // viisikulmiot hieman pienempiä
		if (d > eka) {
			toka = eka;
			eka = d;
			musta = i < 12;
		} else if (d > toka) {
			toka = d;
		}
	}
	float sauma = smoothstep(0.0, 0.016, eka - toka);
	ALBEDO = (musta ? vec3(0.03, 0.03, 0.035) : vec3(0.93, 0.93, 0.9)) * mix(0.45, 1.0, sauma);
	ROUGHNESS = 0.4;
}
