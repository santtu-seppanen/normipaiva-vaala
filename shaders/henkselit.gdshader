shader_type spatial;
#include "res://shaders/kangas.gdshaderinc"
// Henkselit (scripts/henkselit.gd). CUSTOM0 = lepoasennon paikka ja osa (0 kuminauha, 1 nahka, 2 metalli), UV = matka nauhan
// keskeltä sivulle ja pitkin nauhaa (m), UV2.x = nauhan puolileveys (m).
uniform vec4 vari : source_color = vec4(0.26, 0.19, 0.13, 1.0);
uniform vec3 nahka : source_color = vec3(0.31, 0.15, 0.05);
varying vec4 rp;

void vertex() {
	rp = CUSTOM0;
}

void fragment() {
	vec3 c;
	float korko = 0.0;
	float reuna = UV2.x - abs(UV.x);
	if (rp.w < 0.5) {
		// Kudottu kuminauha: poikkirivit, pystyloimi ja tummemmat hulpiot, joiden sisällä ohuet vaaleat raidat.
		float lahella = 1.0 - smoothstep(0.35, 1.1, fwidth(UV.y) / 0.0021);
		float rivi = 0.5 + 0.5 * sin(UV.y * 6.28318 / 0.0021);
		float loimi = 0.5 + 0.5 * sin(UV.x * 6.28318 / 0.0017);
		c = vari.rgb * (0.9 + 0.16 * kg_vn(rp.xyz * 45.0));
		c *= mix(1.0, 0.74 + 0.36 * rivi * (0.75 + 0.25 * loimi), lahella);
		c = mix(c, vari.rgb * 0.5, 1.0 - smoothstep(0.0022, 0.0028, reuna));
		c = mix(c, vari.rgb * 1.9 + vec3(0.06), kg_viiva(reuna - 0.0052, 0.0007) * 0.75);
		korko = 0.00025 * rivi * lahella;
		ROUGHNESS = 0.92;
		SPECULAR = 0.2;
	} else if (rp.w < 1.5) {
		c = nahka * (0.72 + 0.5 * kg_vn(rp.xyz * 130.0)) * mix(0.55, 1.0, smoothstep(0.0, 0.0016, reuna));
		c = mix(c, vec3(0.62, 0.47, 0.28), kg_tikki(reuna - 0.0024, UV.y) * (UV2.x > 0.0105 ? 0.7 : 0.28));
		korko = 0.0003 * kg_vn(rp.xyz * 400.0);
		ROUGHNESS = 0.55;
		SPECULAR = 0.4;
	} else {
		c = vec3(0.56, 0.54, 0.48) * (0.85 + 0.2 * kg_vn(rp.xyz * 200.0));
		METALLIC = 0.8;
		ROUGHNESS = 0.36;
	}
	NORMAL = kg_kohouma(NORMAL, VERTEX, korko);
	ALBEDO = c;
}
