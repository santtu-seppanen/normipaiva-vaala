extends Control
## Paltaniemen kuvakirkon monistettu A5-esite: kuusi mustavalkoista yksityiskohtaa kirkon maalauksista (kuvakirkko_game.gd KOHTEET) ja niiden
## nimet. Löydetty ympyröidään punakynällä. Piirretään SubViewportiin, jonka kuva on esitteen etukannessa (arkki()). Esitteen kehys: etukansi
## katsoo +X:ään, +Y ylös, lukijan oikea -Z.

const Kyltit := preload("res://scripts/kyltit.gd")
const Holvi := preload("res://scripts/kuvakirkon_holvi.gd")
const KUVA := preload("res://shaders/esitekuva.gdshader")

const KOKO := Vector2(740, 1050)  # 5 px / mm
const MITAT := Vector2(0.148, 0.210)
const MUSTE := Color(0.13, 0.12, 0.14)
const PAPERI := Color(0.95, 0.93, 0.86)
const PUNA := Color(0.80, 0.07, 0.09)
const RUUTU := Vector2(316, 208)
const PINNAN_R := 0.0011  # taitetun esitteen puolipaksuus (m)

var kohteet: Dictionary = {}  # id -> {"nimi", "kuva", "uv", "koko"}
var loydetyt: Array = []
var kyna_t := 9.0  # viimeisen ympyrän piirto (s)
var vp: SubViewport
var _kuvat: Control
var _kyna: Control


func _init() -> void:
	size = KOKO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kuvat = Control.new()
	_kuvat.size = KOKO
	var m := ShaderMaterial.new()
	m.shader = KUVA
	_kuvat.material = m
	_kuvat.draw.connect(_piirra_kuvat)
	add_child(_kuvat)
	_kyna = Control.new()
	_kyna.size = KOKO
	_kyna.draw.connect(_piirra_kyna)
	add_child(_kyna)


static func luo(p: Node, kohteet_: Dictionary) -> Control:
	var v := SubViewport.new()
	v.name = "Esite"
	v.size = Vector2i(KOKO)
	v.disable_3d = true
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r: Control = load("res://scripts/kuvakirkko_esite.gd").new()
	r.vp = v
	r.kohteet = kohteet_
	v.add_child(r)
	p.add_child(v)
	return r


static func ruutu(i: int) -> Rect2:
	return Rect2(Vector2(38 + (i % 2) * 348, 196 + (i / 2) * 262), RUUTU)


## Uusi löytö: ympyrä piirtyy käden liikkeen tahdissa.
func ympyroi(id: String) -> void:
	if not id in loydetyt:
		loydetyt.append(id)
	kyna_t = 0.0
	paivita()


func askel(delta: float) -> void:
	if kyna_t < 0.7:
		kyna_t += delta
		_kyna.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func paivita() -> void:
	queue_redraw()
	_kuvat.queue_redraw()
	_kyna.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _keskelle(f: Font, t: String, y: float, koko: int, c := MUSTE) -> void:
	draw_string(f, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, KOKO.x, koko, c)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), PAPERI)
	var af := Kyltit.fontti("antiikva")
	var f := Kyltit.fontti()
	draw_rect(Rect2(18, 18, KOKO.x - 36, KOKO.y - 36), MUSTE, false, 3.0)
	draw_rect(Rect2(25, 25, KOKO.x - 50, KOKO.y - 50), MUSTE, false, 1.2)
	_keskelle(af, "PALTANIEMEN KUVAKIRKKO", 82, 42)
	_keskelle(f, "Esite kävijöille", 116, 21)
	draw_line(Vector2(150, 131), Vector2(KOKO.x - 150, 131), MUSTE, 1.6)
	_keskelle(af, "Löydätkö nämä maalauksista?", 169, 33)
	var i := 0
	for id: String in kohteet:
		var r := ruutu(i)
		draw_rect(r.grow(2.0), MUSTE, false, 2.0)
		draw_string(f, Vector2(r.position.x, r.end.y + 31), "%d. %s" % [i + 1, kohteet[id].nimi], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 27, MUSTE)
		i += 1
	_keskelle(f, "Kiikarin saa lainaksi suntiolta. Maalauksiin ei kosketa.", 1003, 21)


func _piirra_kuvat() -> void:
	var i := 0
	for id: String in kohteet:
		var q: Dictionary = kohteet[id]
		var tex: Texture2D = load(Holvi.KANSIO % q.kuva)
		var tk := tex.get_size()
		# Rajaus kohteen ympäriltä samassa kuvasuhteessa kuin ruutu
		var w: float = maxf(float(q.koko.x) * tk.x, float(q.koko.y) * tk.y * RUUTU.x / RUUTU.y) * 2.0 * 1.45
		var h := w * RUUTU.y / RUUTU.x
		var c := Vector2(q.uv.x * tk.x, q.uv.y * tk.y)
		var alue := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
		var savy := _savyt(tex, alue)
		_kuvat.draw_texture_rect_region(tex, ruutu(i), alue, Color(savy.x, savy.y, 0))
		i += 1


## Rajauksen tummin ja vaalein sävy (5 % ja 92 % kohdat), jotta haaleatkin kohteet erottuvat painettuina.
static func _savyt(tex: Texture2D, alue: Rect2) -> Vector2:
	var im := tex.get_image()
	if im == null:
		return Vector2(0.1, 0.8)
	if im.is_compressed():
		im.decompress()
	var l := []
	for y in 24:
		for x in 36:
			var p := alue.position + alue.size * Vector2((x + 0.5) / 36.0, (y + 0.5) / 24.0)
			var c := im.get_pixel(clampi(int(p.x), 0, im.get_width() - 1), clampi(int(p.y), 0, im.get_height() - 1))
			l.append(c.r * 0.32 + c.g * 0.52 + c.b * 0.16)
	l.sort()
	return Vector2(l[int(l.size() * 0.05)], l[int(l.size() * 0.92)])


## Punakynän ympyrät: käsin vedetty soikio puolitoista kierrosta.
func _piirra_kyna() -> void:
	var rng := RandomNumberGenerator.new()
	var i := 0
	for id: String in kohteet:
		if id in loydetyt:
			rng.seed = hash(id)
			var r := ruutu(i)
			var osuus := clampf(kyna_t / 0.6, 0.0, 1.0) if id == loydetyt[-1] else 1.0
			var pts := PackedVector2Array()
			var a0 := rng.randf_range(-2.4, -1.8)
			var n := 60
			for k in int(n * osuus) + 1:
				var u := float(k) / n
				var a := a0 + u * TAU * 1.22
				var s := Vector2(RUUTU.x * (0.49 + 0.022 * sin(a * 2.0 + i) + 0.03 * u), RUUTU.y * (0.50 + 0.03 * cos(a * 1.7 + i) + 0.035 * u))
				pts.append(r.get_center() + Vector2(cos(a) * s.x, sin(a) * s.y))
			if pts.size() > 1:
				_kyna.draw_polyline(pts, PUNA, 7.0, true)
		i += 1


# --- Esite kädessä ------------------------------------------------------------------------------------------------------------

## Etukannen kaarevuus: paperi taipuu hieman pystyakselin ympäri. z = paikka leveyssuunnassa (m); reunassa, josta käsi pitää, kaari on nollassa.
static func kaari(z: float) -> float:
	var u := clampf((MITAT.x / 2.0 - z) / MITAT.x, 0.0, 1.0)  # 0 = vasen reuna (käsi)
	return -0.010 * u * u


## Taitettu esite: etukansi, takakansi ja niiden rako oikeassa reunassa.
static func arkki(kuva: Texture2D) -> Node3D:
	var n := Node3D.new()
	n.name = "Esite"
	for puoli in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 14
		for i in nx + 1:
			var u := float(i) / nx
			var z := MITAT.x * (0.5 - u)
			var rako := 0.0 if puoli == 0 else 0.006 * u * u  # takakansi repsottaa auki
			var x := kaari(z) + (PINNAN_R if puoli == 0 else -PINNAN_R - rako)
			for v in 2:
				st.set_uv(Vector2(u, 1.0 - v))
				st.set_normal(Vector3(1, 0, 0.13 * u) * (1.0 if puoli == 0 else -1.0))
				st.add_vertex(Vector3(x, MITAT.y * (v - 0.5), z))
		for i in nx:
			var a := i * 2
			for k: int in ([a, a + 1, a + 2, a + 1, a + 3, a + 2] if puoli == 0 else [a, a + 2, a + 1, a + 1, a + 2, a + 3]):
				st.add_index(k)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.roughness = 0.85
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if puoli == 0:
			m.albedo_texture = kuva
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		else:
			m.albedo_color = PAPERI
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n
