extends RefCounted
## Klaffipöydän varusteet (klaffipoyta.gd): maalarinteipistä tehty 3×3-ruudukko, teippilaput, kierrevihko resepteineen (SubViewport, kuviot
## reseptit.gd:stä) ja huivi, joka vedetään ruudukon yli. Kehys kuten retkipoyta.gd: levyn pinta y = 0, +Z pelaajan puoli.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Reseptit := preload("res://scripts/reseptit.gd")
const Poyta := preload("res://scripts/retkipoyta.gd")

const RUUTU := 0.086
const RUUDUKKO := Vector3(-0.055, 0, 0.078)  # keskikohta
const TEIPPI := 0.0095
const VIHKO := Vector3(-0.307, 0, -0.150)
const VIHKO_K := Vector2(0.190, 0.224)
const VIHKO_YAW := 0.05


static func ruutu(i: int) -> Vector3:
	return RUUDUKKO + Vector3((i % 3 - 1) * RUUTU, 0, (i / 3 - 1) * RUUTU)


static func _teippi() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.83, 0.62)
	m.roughness = 0.92
	return m


## Ruudukko teippisuikaleista. Taitoksen yli menevä suikale on leikattu saranan kohdalta, ja palat ovat puolikkaiden lapsia: pöytä taittuu
## teippeineen. poyta = Poyta.rakenna()-sanakirja.
static func ruudukko(poyta: Dictionary) -> void:
	var m := _teippi()
	var puoli := RUUTU * 1.5
	var palat: Array = []  # [x0, x1, z, leveys z:ssa] ja pystyt
	for i in 4:
		var z := RUUDUKKO.z - puoli + i * RUUTU
		var x0: float = RUUDUKKO.x - puoli - TEIPPI * [0.9, 0.7, 1.1, 0.8][i]
		var x1: float = RUUDUKKO.x + puoli + TEIPPI * [0.8, 1.2, 0.7, 1.0][i]
		palat.append([Vector2(x0, -0.0008), z, 0.0])
		palat.append([Vector2(0.0008, x1), z, 0.0])
	for i in 4:
		var x := RUUDUKKO.x - puoli + i * RUUTU
		palat.append([Vector2(RUUDUKKO.z - puoli - TEIPPI * [1.0, 0.7, 0.9, 1.2][i], RUUDUKKO.z + puoli + TEIPPI * [0.7, 1.1, 0.8, 0.9][i]), x, 1.0])
	for q: Array in palat:
		var v: Vector2 = q[0]
		var pysty: bool = q[2] > 0.5
		var kesk := Vector3(q[1], 0, (v.x + v.y) / 2.0) if pysty else Vector3((v.x + v.y) / 2.0, 0, q[1])
		var koko := Vector3(TEIPPI, 0.0005, v.y - v.x) if pysty else Vector3(v.y - v.x, 0.0005, TEIPPI)
		var isa: Node3D = poyta.puolet[1 if kesk.x > 0.0 else 0]
		S.osa(isa, B.boxm(koko), kesk + Vector3(0, Poyta.KOKO.y + (0.0006 if pysty else 0.0002), 0), m, Vector3(0, [0.5, -0.4, 0.3, -0.6][int(absf(q[1]) * 1000.0) % 4], 0))


## Teippilappu, johon on kirjoitettu määrä: palauttaa {"solmu", "teksti"}.
static func lappu(isa: Node3D, pos: Vector3, siemen: int) -> Dictionary:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = [0.05, -0.04, 0.02, -0.06, 0.03][siemen % 5]
	isa.add_child(n)
	S.osa(n, B.boxm(Vector3(0.030, 0.0005, 0.0150)), Vector3(0, 0.0003, 0), _teippi())
	var l := S.teksti(n, "", Vector3(0, 0.0008, 0.0004), 48, Color(0.08, 0.10, 0.34), "kasin")
	l.outline_size = 0
	l.pixel_size = 0.0145 / 48.0
	l.rotation_degrees = Vector3(-90, 0, 0)
	return {"solmu": n, "teksti": l}


# --- Vihko --------------------------------------------------------------------------------------------------------------------

## Vihkon aukeava sivu: neljä reseptikorttia mustekynällä. opitut = main.gd craft_known.
class Sivu extends Control:
	const PX := Vector2(1140, 1344)
	var opitut := {}
	var _k: Font
	var _f: Font

	func _init() -> void:
		size = PX
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_k = Kyltit.fontti("kasin")
		_f = Kyltit.fontti("lihava")

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, PX), Color(0.80, 0.785, 0.735))
		for i in 34:  # ruutupaperi
			draw_line(Vector2(0, 96 + i * 38), Vector2(PX.x, 96 + i * 38), Color(0.36, 0.52, 0.72, 0.38), 2.0)
		for i in 31:
			draw_line(Vector2(i * 38, 96), Vector2(i * 38, PX.y), Color(0.36, 0.52, 0.72, 0.38), 2.0)
		var muste := Color(0.09, 0.13, 0.42)
		draw_string(_k, Vector2(60, 178), "Reseptit", HORIZONTAL_ALIGNMENT_LEFT, -1, 82, muste)
		draw_string(_k, Vector2(0, 178), "%d / %d" % [opitut.size(), Reseptit.IDS.size()], HORIZONTAL_ALIGNMENT_RIGHT, PX.x - 60, 70, muste)
		_viiva(Vector2(56, 200), Vector2(PX.x - 56, 196), muste, 5.0)
		for n in Reseptit.IDS.size():
			_kortti(Vector2(44 + (n % 2) * 536, 236 + (n / 2) * 552), Reseptit.IDS[n], muste)

	## Käsin vedetty viiva: pieni kaarre.
	func _viiva(a: Vector2, b: Vector2, c: Color, w: float) -> void:
		var p := PackedVector2Array()
		var n := (b - a).orthogonal().normalized()
		for i in 9:
			var u := i / 8.0
			p.append(a.lerp(b, u) + n * (sin(u * PI) * 3.0 + sin(u * 9.0 + a.x) * 1.4))
		draw_polyline(p, c, w, true)

	## Tavaran kuva vihkossa: sama kuin reppupäiväkirjassa, kynällä kehystettynä.
	func _kuva(r: Rect2, avain: String, muste: Color) -> void:
		Reseptit.draw_item(self, r, avain, _f, false)
		draw_rect(r.grow(-r.size.x * 0.13), Color(muste, 0.85), false, 5.0)

	func _kortti(o: Vector2, id: String, muste: Color) -> void:
		var rc: Dictionary = Reseptit.RECIPES[id]
		var ok := opitut.has(id)
		var w := 516.0
		if not ok:
			draw_string(_k, o + Vector2(0, 290), "???", HORIZONTAL_ALIGNMENT_CENTER, w, 150, Color(muste, 0.45))
			for i in 3:
				_viiva(o + Vector2(70, 380 + i * 30), o + Vector2(w - 90 - i * 50, 376 + i * 30), Color(muste, 0.25), 5.0)
			return
		var osat := str(rc.name).split(" + ")
		draw_string(_k, o + Vector2(10, 48), osat[0], HORIZONTAL_ALIGNMENT_LEFT, w, 54, muste)
		draw_string(_k, o + Vector2(10, 104), "+ " + osat[1], HORIZONTAL_ALIGNMENT_LEFT, w, 54, muste)
		var cell := 104.0
		var g0 := o + Vector2(12, 134)
		for i in 4:
			_viiva(g0 + Vector2(0, i * cell), g0 + Vector2(3 * cell, i * cell), muste, 6.0)
			_viiva(g0 + Vector2(i * cell, 0), g0 + Vector2(i * cell, 3 * cell), muste, 6.0)
		var pat: Array = rc.pattern
		for r in pat.size():
			for c in pat[r].size():
				if pat[r][c] != ".":
					_kuva(Rect2(g0 + Vector2(c, r) * cell, Vector2(cell, cell)), str(rc.drug) if pat[r][c] == "D" else str(rc.agent), muste)
		var a := g0 + Vector2(3 * cell + 14, 1.5 * cell)
		_viiva(a, a + Vector2(52, 0), muste, 7.0)
		_viiva(a + Vector2(34, -18), a + Vector2(54, 0), muste, 7.0)
		_viiva(a + Vector2(34, 18), a + Vector2(54, 0), muste, 7.0)
		_kuva(Rect2(a + Vector2(56, -62), Vector2(124, 124)), "%s~%d" % [rc.drug, int(rc.cuts)], muste)
		draw_string(_k, a + Vector2(56, 112), "×%d" % int(rc.yield), HORIZONTAL_ALIGNMENT_CENTER, 124, 58, muste)
		draw_string(_k, o + Vector2(10, 500), "teho %d %%" % roundi(100.0 * pow(0.5, int(rc.cuts))), HORIZONTAL_ALIGNMENT_LEFT, w, 50, Color(0.62, 0.10, 0.10))


## Kierrevihko: kannet, sivupino, kierre yläreunassa ja kynä vieressä. Palauttaa {"solmu", "sivu" (Sivu), "vp"}.
static func vihko(isa: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Vihko"
	n.position = VIHKO
	n.rotation.y = VIHKO_YAW
	isa.add_child(n)
	var vp := SubViewport.new()
	vp.size = Vector2i(Sivu.PX)
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	n.add_child(vp)
	var sivu := Sivu.new()
	vp.add_child(sivu)
	var k := VIHKO_K
	S.osa(n, S.pehmuste(Vector3(k.x + 0.004, 0.0016, k.y + 0.004), 0.0007), Vector3(0, 0.0010, 0), _paperi(Color(0.13, 0.22, 0.40)))
	S.osa(n, S.pehmuste(Vector3(k.x, 0.0050, k.y), 0.0005), Vector3(0, 0.0043, 0), _paperi(Color(0.80, 0.785, 0.735)))
	var q := PlaneMesh.new()
	q.size = k
	var m := StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.95
	m.metallic_specular = 0.2
	S.osa(n, q, Vector3(0, 0.0071, 0), m)
	var e := Muoto.new()
	var lanka := K.kromi()
	for i in 24:
		var x := (i - 11.5) * k.x / 24.6
		e.putki([Vector3(x, 0.0078, -k.y / 2.0 + 0.0062), Vector3(x + 0.0008, 0.0122, -k.y / 2.0 + 0.0020), Vector3(x + 0.0016, 0.0100, -k.y / 2.0 - 0.0036), Vector3(x + 0.0022, 0.0042, -k.y / 2.0 - 0.0040)], 0.00055, lanka, 6, 4)
		e.tanko(Vector3(x, 0.00712, -k.y / 2.0 + 0.0062), Vector3(x, 0.00722, -k.y / 2.0 + 0.0062), 0.0016, _paperi(Color(0.10, 0.10, 0.12)), -1.0, 10)
	# Kuulakärkikynä vihkon päällä alareunassa
	var a := Vector3(-0.030, 0.0112, k.y / 2.0 - 0.010)
	var b := Vector3(0.062, 0.0112, k.y / 2.0 - 0.017)
	var u := (b - a).normalized()
	e.tanko(a, a + u * 0.070, 0.0038, _paperi(Color(0.93, 0.92, 0.88), 0.35), -1.0, 12)
	e.tanko(a + u * 0.070, a + u * 0.092, 0.0038, _paperi(Color(0.10, 0.18, 0.50), 0.35), 0.0009, 12)
	e.tanko(a - u * 0.004, a, 0.0030, _paperi(Color(0.10, 0.18, 0.50), 0.35), 0.0038, 12)
	e.tanko(a + u * 0.002 + Vector3(0, 0.0044, 0), a + u * 0.036 + Vector3(0, 0.0044, 0), 0.0008, _paperi(Color(0.10, 0.18, 0.50), 0.35), -1.0, 6)
	e.solmu(n, "Kierre ja kynä")
	return {"solmu": n, "sivu": sivu, "vp": vp}


static func _paperi(c: Color, r := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = r
	return m


# --- Huivi --------------------------------------------------------------------------------------------------------------------

const HUIVI := Vector2(0.315, 0.315)
const HUIVI_N := 34
const HUIVI_TAKA := -0.086  # takareuna levitettynä (z)
const LEPO_TAKA := -0.200  # rypyssä ruudukon takana: takareuna ja etureuna
const LEPO_ETU := -0.092


## Huivi verkkona, joka lasketaan joka muutoksella: aseta(). Kangas on pehmeä (saa painua tavaroiden ja sormien pintaan).
static func huivi(isa: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Huivi"
	mi.mesh = ArrayMesh.new()
	mi.set_meta("pehmea", true)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _huivikuva()
	m.roughness = 0.95
	m.metallic_specular = 0.1
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = m
	isa.add_child(mi)
	return mi


static var _kuva: ImageTexture


## Punainen huivi: valkoiset pilkut vinoruudukossa, reunassa kaksi raitaa ja kulmissa isot pilkut.
static func _huivikuva() -> ImageTexture:
	if _kuva != null:
		return _kuva
	var n := 256
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	var puna := Color(0.62, 0.065, 0.075)
	var valk := Color(0.93, 0.89, 0.83)
	for y in n:
		for x in n:
			var c := puna
			var r := mini(mini(x, n - 1 - x), mini(y, n - 1 - y))
			if (r >= 14 and r < 18) or (r >= 23 and r < 25):
				c = valk
			elif r >= 34:
				var g := 18.0
				var q := Vector2(fposmod(x - n / 2.0 + g / 2.0, g) - g / 2.0, fposmod(y - n / 2.0 + g / 2.0, g) - g / 2.0)
				var q2 := Vector2(fposmod(x - n / 2.0, g) - g / 2.0, fposmod(y - n / 2.0, g) - g / 2.0)
				c = puna.lerp(valk, clampf(3.9 - minf(q.length(), q2.length()), 0.0, 1.0))
			var kude := 0.93 + 0.07 * float((x + y) % 2)
			im.set_pixel(x, y, Color(c.r * kude, c.g * kude, c.b * kude))
	im.generate_mipmaps()
	_kuva = ImageTexture.create_from_image(im)
	return _kuva


## Huivin muoto. taka, etu = reunojen z; esineet = [[keskikohta (x, z), puolikoko (x, z), korkeus], ...] kankaan alla; kasi = piste, jossa
## etureunaa pidetään (INF = ei kädessä). Kun kangasta on enemmän kuin matkaa, ylimäärä menee poimuiksi.
static func aseta(mi: MeshInstance3D, taka: float, etu: float, esineet: Array, kasi := Vector3.INF) -> void:
	var n := HUIVI_N
	var pit := maxf(etu - taka, 0.02)
	var loysa := clampf(1.0 - pit / HUIVI.y, 0.0, 1.0)
	var ps := PackedVector3Array()
	var uv := PackedVector2Array()
	ps.resize((n + 1) * (n + 1))
	uv.resize(ps.size())
	var x0 := RUUDUKKO.x
	var aalto := 0.030 * sqrt(loysa)
	for j in n + 1:
		var v := float(j) / n
		for i in n + 1:
			var u := float(i) / n
			var lev := HUIVI.x * (1.0 - 0.34 * loysa * (0.7 + 0.3 * sin(v * 5.0)))
			var p := Vector3(x0 + (u - 0.5) * lev, 0.0, lerpf(taka, etu, v))
			p.x += 0.010 * loysa * sin(v * 23.0 + u * 3.0)
			p.z += 0.006 * loysa * sin(u * 17.0 + v * 4.0)
			var y := 0.0022 + 0.0012 * sin(u * 21.0 + 1.0) * sin(v * 17.0)
			y += aalto * (0.5 + 0.5 * sin(v * 31.0 + 1.6 * sin(u * 6.0) + u * 2.0)) * (0.45 + 0.55 * sin(PI * u)) * smoothstep(0.0, 0.12, v) * smoothstep(0.0, 0.10, 1.0 - v)
			for e: Array in esineet:
				var d := (Vector2(p.x, p.z) - (e[0] as Vector2)).abs() - (e[1] as Vector2)
				var ulko := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()
				y = maxf(y, float(e[2]) + 0.0022 - maxf(0.0, ulko - 0.004) * 1.15)
			if kasi != Vector3.INF:
				y = maxf(y, kasi.y - Vector2(p.x - kasi.x, (p.z - kasi.z) * 0.8).length() * 0.62)
			p.y = maxf(y, 0.0016)
			ps[j * (n + 1) + i] = p
			uv[j * (n + 1) + i] = Vector2(u, v)
	var no := PackedVector3Array()
	no.resize(ps.size())
	var ix := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var dx := ps[j * (n + 1) + mini(i + 1, n)] - ps[j * (n + 1) + maxi(i - 1, 0)]
			var dz := ps[mini(j + 1, n) * (n + 1) + i] - ps[maxi(j - 1, 0) * (n + 1) + i]
			var nn := dz.cross(dx).normalized()
			no[j * (n + 1) + i] = nn if nn.y >= 0.0 else -nn
			if i < n and j < n:
				var a := j * (n + 1) + i
				ix.append_array(PackedInt32Array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]))
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = ps
	o[Mesh.ARRAY_NORMAL] = no
	o[Mesh.ARRAY_TEX_UV] = uv
	o[Mesh.ARRAY_INDEX] = ix
	var am := mi.mesh as ArrayMesh
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
