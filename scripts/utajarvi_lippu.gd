extends RefCounted
## Utajärvisten lippu: punainen kangas, keskellä keltainen sirppi ja vasara ristissä. Keksitty (käyttäjän kuvaus 2026-12-25).
## merkki() antaa pelkän kuvion monikulmiot (lehtinen.gd), liehuva() lipun tangon päähän 3D:nä (trailerin lentokenttä).

const PUNA := Color(0.78, 0.07, 0.07)
const KELTA := Color(1.0, 0.82, 0.12)

static var _tex: ImageTexture


## Sirpin ja vasaran monikulmiot: keskikohta c, säde r (y alas kuten ruudulla).
static func merkki(c: Vector2, r: float) -> Array:
	var o: Array = []
	# Sirppi: terä kärjestä (ylhäällä) oikean kautta alas vasemmalle, paksuin keskeltä, ja kädensija.
	var tera := PackedVector2Array()
	var sisa := PackedVector2Array()
	for i in 29:
		var u := i / 28.0
		var a := lerpf(deg_to_rad(-112.0), deg_to_rad(128.0), u)
		var w := lerpf(0.02, 0.09, u) + 0.15 * sin(u * PI)
		tera.append(c + Vector2(cos(a), sin(a)) * 0.82 * r)
		sisa.append(c + Vector2(cos(a), sin(a)) * (0.82 - w) * r)
	sisa.reverse()
	tera.append_array(sisa)
	o.append(tera)
	o.append(_palkki(c, r, Vector2(-0.42, 0.54), Vector2(-0.78, 0.9), 0.15))
	# Vasara: varsi alhaalta oikealta ylös vasemmalle ja poikittainen pää, jonka toinen pää on viistottu.
	o.append(_palkki(c, r, Vector2(0.78, 0.84), Vector2(-0.4, -0.34), 0.13))
	var e := Vector2(1, 1).normalized()
	var n := Vector2(1, -1).normalized()
	var paa := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.13, -0.3), Vector2(0.13, -0.3), Vector2(0.13, 0.22), Vector2(0.02, 0.36), Vector2(-0.13, 0.36)]:
		paa.append(c + (Vector2(-0.4, -0.34) + e * q.x + n * q.y) * r)
	o.append(paa)
	return o


static func _palkki(c: Vector2, r: float, a: Vector2, b: Vector2, w: float) -> PackedVector2Array:
	var n := (b - a).normalized().orthogonal() * w / 2.0
	return PackedVector2Array([c + (a + n) * r, c + (b + n) * r, c + (b - n) * r, c + (a - n) * r])


## Lipun kuva 2:1, lasketaan kerran (reunat pehmennetään 3 x 3 näytteellä).
static func tekstuuri() -> ImageTexture:
	if _tex != null:
		return _tex
	var im := Image.create(512, 256, true, Image.FORMAT_RGB8)
	im.fill(PUNA)
	var kuviot := merkki(Vector2(256, 128), 92.0)
	for y in range(28, 228):
		for x in range(156, 356):
			var n := 0
			for k in 9:
				var p := Vector2(x + (k % 3) / 3.0, y + (k / 3) / 3.0)
				if kuviot.any(func(m: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, m)):
					n += 1
			if n > 0:
				im.set_pixel(x, y, PUNA.lerp(KELTA, n / 9.0))
	im.generate_mipmaps()
	_tex = ImageTexture.create_from_image(im)
	return _tex


## Liehuva lippu: origo tangon puolen yläkulmassa, kangas +X:ään ja alas. leveys metreinä (korkeus puolet).
static func liehuva(isa: Node3D, leveys: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(leveys, leveys / 2.0)
	q.center_offset = Vector3(leveys / 2.0, -leveys / 4.0, 0)
	q.subdivide_width = 28
	q.subdivide_depth = 8
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D kuva : source_color, filter_linear_mipmap_anisotropic;
uniform float leveys;
void vertex() {
	float u = UV.x;
	float a = u * 9.0 - TIME * 5.5 + UV.y * 0.8;
	VERTEX.z += sin(a) * 0.07 * leveys * u;
	VERTEX.y -= u * u * 0.06 * leveys;
	NORMAL = normalize(vec3(-cos(a) * 0.63 * u, 0.0, 1.0));
}
void fragment() {
	ALBEDO = texture(kuva, UV).rgb;
	ROUGHNESS = 0.9;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("kuva", tekstuuri())
	m.set_shader_parameter("leveys", leveys)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.extra_cull_margin = leveys * 0.2
	isa.add_child(mi)
	return mi
