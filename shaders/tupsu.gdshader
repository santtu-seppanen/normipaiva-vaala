shader_type spatial;
// Tupsun nauhakortti (scripts/tupsut.gd _draw): kortissa SAIKEET ohutta kultaista säiettä UV.x:n raidoista, välit
// läpinäkyviä (discard). Säikeet pyöreitä (normaali kääntyy poikittain), kärjet ohenevat. Kaukaa (raita alle pikselin)
// kortti piirretään umpinaisena keskisävyllä, ettei se välky.
render_mode cull_disabled;
uniform vec4 vari : source_color = vec4(1.0, 0.78, 0.32, 1.0);
uniform float saikeet = 5.0;

void fragment() {
	float u = UV.x * saikeet;
	float f = fract(u);
	float w = fwidth(u);
	float half_w = mix(0.36, 0.22, UV.y);  // säie ohenee kärkeä kohti
	float d = abs(f - 0.5);
	float a = 1.0 - smoothstep(half_w - w, half_w + w, d);
	float far = smoothstep(0.35, 0.9, w);
	a = mix(a, 0.8, far);
	if (a < 0.5) {
		discard;
	}
	float id = floor(u);
	float x = clamp((f - 0.5) / max(half_w, 0.01), -1.0, 1.0);
	vec3 col = vari.rgb * (0.85 + 0.15 * sin(id * 12.9898 + 1.7));
	ALBEDO = col;
	METALLIC = 0.7;
	ROUGHNESS = 0.32;
	SPECULAR = 0.7;
	NORMAL_MAP = vec3(x * 0.5 * (1.0 - far), 0.0, 1.0) * 0.5 + 0.5;
}
