shader_type spatial;
// Haamukiven ääriviiva (haamukivi.gdshader, next_pass): sama kivi säteen suunnassa hieman suurennettuna, vain takapinnat.
// Kiven oma pinta peittää sen keskeltä (syvyys), joten näkyviin jää ohut viiva kiven ympärille.
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 vari : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float paksuus = 0.0035;  // m

void vertex() {
	VERTEX += normalize(VERTEX) * paksuus;
}

void fragment() {
	ALBEDO = vari.rgb;
	ALPHA = 0.9;
}
