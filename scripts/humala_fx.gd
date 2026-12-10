extends CanvasLayer
## Humalan kuvaefekti koko ruudun päälle (main.gd luo, päivittää _drunk_fx_tick): kaksoiskuva ja hidas keinunta
## humalan mukaan (alkaen VISION_FROM), sammumisen varoituksessa (ylihumala) reunat tummuvat tunneliksi ja sykkivät,
## ja "silmät kiinni" (blink 0..1, mopo.gd) pimentää kuvan hetkeksi. Kerros on HUDin ja minipelien alla (layer -1, 3D-kuvan päällä):
## käyttöliittymä pysyy terävänä, vain maailma sumenee.

const VISION_FROM := 0.5

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float vision = 0.0;  // 0..1 kaksoiskuva ja keinunta
uniform float tunnel = 0.0;  // 0..1 reunojen tummuus (sammumisen varoitus)
uniform float dark = 0.0;    // 0..1 koko kuvan pimennys (silmät kiinni, sammuminen)
void fragment() {
	vec2 uv = SCREEN_UV;
	uv += vec2(sin(TIME * 0.6), cos(TIME * 0.47)) * 0.006 * vision;
	vec2 off = vec2(sin(TIME * 0.71) * 0.7 + 0.5, cos(TIME * 0.53) * 0.4) * 0.018 * vision;
	vec3 a = textureLod(screen_tex, uv, 0.0).rgb;
	vec3 b = textureLod(screen_tex, uv + off, 0.0).rgb;
	vec3 blur = textureLod(screen_tex, uv, 2.5 * tunnel).rgb;
	vec3 c = mix(a, mix(a, b, 0.45), vision);
	float d = distance(uv, vec2(0.5)) * 1.4;
	float edge = smoothstep(0.85 - 0.55 * tunnel, 1.05 - 0.3 * tunnel, d) * tunnel;
	c = mix(c, blur, clamp(tunnel * d * 1.2, 0.0, 1.0));
	c *= 1.0 - edge * (0.85 + 0.15 * sin(TIME * 2.2));
	c *= 1.0 - dark;
	COLOR = vec4(c, 1.0);
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = -1
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)


## drunk = humalatila 0..1, warn = sammumisen varoitus 0..1, dark = pimennys 0..1.
func set_levels(drunk: float, warn: float, dark: float) -> void:
	var vision := clampf((drunk - VISION_FROM) / (1.0 - VISION_FROM), 0.0, 1.0) * 0.8 + 0.2 * warn
	_rect.visible = vision > 0.01 or warn > 0.01 or dark > 0.01
	_mat.set_shader_parameter("vision", vision if vision > 0.01 else 0.0)
	_mat.set_shader_parameter("tunnel", warn)
	_mat.set_shader_parameter("dark", dark)
