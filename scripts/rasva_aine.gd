extends RefCounted
## Rasvanapin rasva pintana: kermavaahto tai margariini, jossa on ruskeita raitoja ja pisteitä (rasvajaljet.gdshader).
## Eri siemen antaa eri kuvion.

const JALJET := preload("res://shaders/rasvajaljet.gdshader")
const KERMA := [Color(0.99, 0.96, 0.88), 0.62]  # [väri, karheus]
const MARGARIINI := [Color(0.95, 0.82, 0.42), 0.4]


static func tee(laji: Array, siemen: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = JALJET
	m.set_shader_parameter("pohja", laji[0])
	m.set_shader_parameter("karheus", laji[1])
	m.set_shader_parameter("siirto", Vector3(31.0, 47.0, 13.0) * (1 + posmod(siemen, 40)))
	return m


## Sama rasva ilman jälkiä: roiskeen pisarat ovat raitaa pienempiä ja värjäytyisivät kokonaan ruskeiksi.
static func puhdas(laji: Array) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = laji[0]
	m.roughness = laji[1]
	return m
