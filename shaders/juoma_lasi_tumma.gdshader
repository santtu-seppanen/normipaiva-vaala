shader_type spatial;
// Ruskea tai vihreä pullolasi (scripts/juomat.gd): peittävä, joten ei lajitteluongelmia hyllyissä. Väri tummuu lasin paksuuden mukaan
// (reunoilla enemmän), ja juoman pinnan alla se on lähes musta, paitsi valokaistat reunojen sisäpuolella, joihin linssi kokoaa
// taustan valon. Pinta pysyy vaakasuorassa, kun pulloa kallistetaan.
uniform vec3 ohut : source_color = vec3(0.56, 0.27, 0.05);
uniform vec3 paksu : source_color = vec3(0.10, 0.034, 0.010);
uniform float pinta = 0.15;  // juoman pinta pullon akselilla (m pohjasta); alle 0 = tyhjä
varying float yli;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = (MODEL_MATRIX * vec4(0.0, pinta, 0.0, 1.0)).xyz;
	yli = pinta < 0.0 ? 1.0 : dot(w - o, vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float nv = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float reuna = smoothstep(0.62, 0.05, nv);
	float neste = 1.0 - smoothstep(-0.0005, 0.0005, yli);
	// Tyhjä: läpi näkyvä takaseinä vaaleampana, reunat paksut. Pohjan paksu lasi tummana.
	vec3 tyhja = mix(ohut * 0.72, paksu, clamp(0.18 + 0.95 * reuna, 0.0, 1.0));
	float kaista = smoothstep(0.26, 0.40, nv) * (1.0 - smoothstep(0.40, 0.66, nv));
	vec3 taysi = mix(paksu * 1.25, paksu * 0.45, reuna) + ohut * kaista * (0.30 + 0.12 * n.x);
	vec3 c = mix(tyhja, taysi, neste) + ohut * 0.40 * exp(-pow(yli / 0.0011, 2.0));
	ALBEDO = c;
	ROUGHNESS = 0.05;
	SPECULAR = 0.65;
}
