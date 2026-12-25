shader_type spatial;
// Kiven paikan haamu (kiuas_game.gd): läpikuultava kivi. Muoto tulee kiinteästä suunnasta lasketusta valosta (valoisa ja
// varjoisa puoli kuten oikeassa kivessä) ja ääriviivasta (haamukivi_reuna.gdshader, next_pass). Varjostamaton: näkyy
// hämärässä saunassa samanlaisena joka paikassa. Syvyys kirjoitetaan, jotta ääriviivan takapinnat jäävät kiven taakse.
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;

uniform vec4 vari : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float syke = 0.0;  // 0..1, hidas sykintä
uniform vec3 valo_suunta = vec3(-0.2, 0.6, -0.75);  // maailman kehys: mistä päin haamu on valaistu (lyhdyn puoli, ylhäältä)

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.5);
	float valo = clamp(0.5 + 0.5 * dot(nw, normalize(valo_suunta)), 0.0, 1.0);
	valo *= valo;
	ALBEDO = vari.rgb * (0.12 + 0.88 * valo + 0.3 * fres);
	ALPHA = clamp(0.3 + 0.08 * syke + 0.3 * valo + 0.25 * fres, 0.0, 0.9);
}
