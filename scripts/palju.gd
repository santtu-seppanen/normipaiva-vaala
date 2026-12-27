extends Node3D
## Mökin puulämmitteinen palju (mokki.gd _build_hottub): avoin allas pystylaudoista, teräsvanteet, kiertävä istuinpenkki,
## kylkikamiina piippuineen, portaat ja tyhjennysventtiili. Vesi laskee ja nousee altaan sisällä, vanha vesi on vihreää, ja
## tyhjässä altaassa näkyvät levät ja lehdet, jotka lähtevät harjauksen mukana kohta kerrallaan (V-755).
## Kaikki mitat altaan pohjan alta (maan taso = 0). +X:n ja +Z:n välissä kamiina, -X:n puolella portaat.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Ote := preload("res://scripts/ote.gd")
const Kanto := preload("res://scripts/kanto.gd")

const SISA := 0.9  # altaan sisäsäde
const ULKO := 0.955  # lautojen ulkosäde
const REUNA_Y := 0.92  # reunalaudan yläpinta
const POHJA_Y := 0.09
const VESI_YLA := 0.8  # vedenpinta täynnä
const PENKKI_Y := 0.36  # istuinpenkin yläpinta
const PENKKI_LEV := 0.28
const ISTUIN_R := 0.66  # istujan lantion etäisyys keskeltä: selkä seinää vasten
const KAMIINA := Vector3(0.93, 0, 0.93)
const LAUTOJA := 34
const LAIKKUJA := 64  # leväläiskiä ja lehtiä

var vesi: MeshInstance3D
var _laikut: Array[Node3D] = []  # harjausjärjestyksessä
var _roskat: Node3D  # vanhan veden pinnalla kelluvat lehdet
var _harja: Node3D
var _likavesi := -1.0


func _ready() -> void:
	var puu := Color(0.42, 0.29, 0.18)
	var runko := Node3D.new()
	add_child(runko)
	for i in LAUTOJA:
		var a := TAU * i / LAUTOJA
		var r := (SISA + ULKO) / 2.0
		var savy := puu.lightened(0.05 * ((i * 7) % 5) / 4.0).darkened(0.08 * ((i * 3) % 4) / 3.0)
		S.puu(runko, Vector3(TAU * ULKO / LAUTOJA - 0.003, REUNA_Y - 0.04, ULKO - SISA), Vector3(sin(a) * r, (REUNA_Y - 0.04) / 2.0, cos(a) * r), savy,
			Vector3(0, rad_to_deg(a), 0))
	# Reunalaudat: leveä kehä, johon voi nojata.
	for i in 17:
		var a := TAU * (i + 0.5) / 17.0
		S.puu(runko, Vector3(TAU * 1.0 / 17.0 + 0.012, 0.036, 0.15), Vector3(sin(a) * 0.945, REUNA_Y - 0.018, cos(a) * 0.945), puu.lightened(0.12),
			Vector3(0, rad_to_deg(a), 0))
	S.osa(runko, B.cyl(SISA, SISA, 0.03, 34), Vector3(0, POHJA_Y - 0.015, 0), K.kangas(puu.darkened(0.25), 2))
	# Istuinpenkki kiertää seinää; portaiden kohdalta auki, jotta altaaseen mahtuu astumaan.
	for i in 14:
		var a := TAU * (i + 0.5) / 16.0 - PI / 2.0 + TAU / 16.0
		var r := SISA - PENKKI_LEV / 2.0
		S.puu(runko, Vector3(TAU * (SISA - 0.06) / 16.0, 0.03, PENKKI_LEV), Vector3(sin(a) * r, PENKKI_Y - 0.015, cos(a) * r), puu.lightened(0.08),
			Vector3(0, rad_to_deg(a), 0))
		if i % 3 == 0:
			S.puu(runko, Vector3(0.05, PENKKI_Y - 0.03 - POHJA_Y, 0.05), Vector3(sin(a) * (SISA - 0.24), (PENKKI_Y - 0.03 + POHJA_Y) / 2.0, cos(a) * (SISA - 0.24)), puu)
	for y: float in [0.17, 0.44, 0.71]:
		for i in 34:  # teräsvanne lautojen päällä
			var a := TAU * i / 34.0
			S.laatikko(runko, Vector3(TAU * (ULKO + 0.006) / 34.0 + 0.004, 0.034, 0.006), Vector3(sin(a) * (ULKO + 0.004), y, cos(a) * (ULKO + 0.004)), K.rosteri(),
				Vector3(0, rad_to_deg(a), 0))
		S.laatikko(runko, Vector3(0.09, 0.05, 0.03), Vector3(0, y, -ULKO - 0.015), K.rosteri())  # kiristin
	# Tyhjennysventtiili kyljessä: putki ja punainen kahva.
	S.osa(runko, B.cyl(0.028, 0.028, 0.2, 14), Vector3(-ULKO * 0.94 - 0.05, 0.12, ULKO * 0.34), K.rosteri(), Vector3(0, 0, 90))
	S.laatikko(runko, Vector3(0.02, 0.014, 0.12), Vector3(-ULKO * 0.94 - 0.09, 0.165, ULKO * 0.34), B.mat(Color(0.72, 0.1, 0.08)))
	_kamiina(runko)
	_portaat(runko, puu)
	S.yhdista(runko)
	_vesi()
	_levat()


## Kylkikamiina: teräslaatikko altaan ulkopuolella, luukku, kiertoputket seinään ja piippu suojaritilöineen.
func _kamiina(n: Node3D) -> void:
	var ulos := KAMIINA.normalized()
	var yaw := rad_to_deg(atan2(ulos.x, ulos.z))
	var musta := B.mat(Color(0.12, 0.12, 0.13))
	var sivu := ulos.cross(Vector3.UP)
	var noki := B.mat(Color(0.05, 0.045, 0.04))
	# Pesä levyistä: luukun kohta on auki ritilän takana, jotta tuli näkyy.
	S.laatikko(n, Vector3(0.44, 0.56, 0.02), KAMIINA - ulos * 0.21 + Vector3(0, 0.36, 0), musta, Vector3(0, yaw, 0))
	for sx: float in [-0.21, 0.21]:
		S.laatikko(n, Vector3(0.02, 0.56, 0.44), KAMIINA + sivu * sx + Vector3(0, 0.36, 0), musta, Vector3(0, yaw, 0))
	S.laatikko(n, Vector3(0.42, 0.02, 0.42), KAMIINA + Vector3(0, 0.1, 0), noki, Vector3(0, yaw, 0))
	S.laatikko(n, Vector3(0.48, 0.025, 0.48), KAMIINA + Vector3(0, 0.652, 0), K.rosteri(), Vector3(0, yaw, 0))
	var etu := KAMIINA + ulos * 0.21
	S.laatikko(n, Vector3(0.44, 0.12, 0.02), etu + Vector3(0, 0.14, 0), musta, Vector3(0, yaw, 0))
	S.laatikko(n, Vector3(0.44, 0.14, 0.02), etu + Vector3(0, 0.57, 0), musta, Vector3(0, yaw, 0))
	for sx: float in [-0.18, 0.18]:
		S.laatikko(n, Vector3(0.08, 0.3, 0.02), etu + sivu * sx + Vector3(0, 0.35, 0), musta, Vector3(0, yaw, 0))
	for i in 6:  # luukun ritilä
		S.osa(n, B.cyl(0.006, 0.006, 0.31, 8), etu + ulos * 0.014 + sivu * (-0.125 + i * 0.05) + Vector3(0, 0.35, 0), K.rosteri())
	S.laatikko(n, Vector3(0.1, 0.022, 0.03), etu + ulos * 0.03 + Vector3(0, 0.53, 0), K.rosteri(), Vector3(0, yaw, 0))
	for i in 3:  # halot pesässä
		K.putki(n, KAMIINA + sivu * -0.14 + ulos * (0.02 + i * 0.05) + Vector3(0, 0.14, 0), KAMIINA + sivu * 0.14 + ulos * (0.05 + i * 0.03) + Vector3(0, 0.15 + 0.02 * (i % 2), 0),
			0.03, noki, 10)
	for sx: float in [-0.16, 0.16]:
		for y: float in [0.24, 0.56]:  # kiertoputket veteen
			var p := KAMIINA + sivu * sx + Vector3(0, y, 0)
			K.putki(n, p - ulos * 0.2, p - ulos * 0.42, 0.03, K.rosteri(), 12)
		for sz: float in [-0.16, 0.16]:
			S.laatikko(n, Vector3(0.04, 0.09, 0.04), KAMIINA + sivu * sx + ulos * sz + Vector3(0, 0.045, 0), musta)
	var pi_ := KAMIINA - ulos * 0.08
	S.osa(n, B.cyl(0.06, 0.06, 1.5, 18), pi_ + Vector3(0, 1.4, 0), K.rosteri())
	S.osa(n, B.cyl(0.02, 0.1, 0.07, 18), pi_ + Vector3(0, 2.23, 0), K.rosteri())
	for i in 3:
		var a := TAU * i / 3.0
		S.laatikko(n, Vector3(0.008, 0.07, 0.008), pi_ + Vector3(cos(a) * 0.05, 2.17, sin(a) * 0.05), K.rosteri())


## Kaksi askelmaa ja kaide portaiden sivussa.
func _portaat(n: Node3D, puu: Color) -> void:
	for i in 2:
		var x := -ULKO - 0.46 + i * 0.28
		var y := 0.26 + i * 0.26
		S.puu(n, Vector3(0.27, 0.035, 0.6), Vector3(x, y, 0), puu.lightened(0.14))
	for sz: float in [-0.28, 0.28]:
		S.puu(n, Vector3(0.72, 0.1, 0.035), Vector3(-ULKO - 0.32, 0.3, sz), puu, Vector3(0, 0, 43))
		S.puu(n, Vector3(0.05, 0.26, 0.05), Vector3(-ULKO - 0.46, 0.13, sz), puu)
		S.puu(n, Vector3(0.05, 0.52, 0.05), Vector3(-ULKO - 0.18, 0.26, sz), puu)
	S.puu(n, Vector3(0.05, 1.25, 0.05), Vector3(-ULKO - 0.5, 0.62, 0.33), puu)
	S.puu(n, Vector3(0.05, 1.45, 0.05), Vector3(-ULKO - 0.1, 0.72, 0.33), puu)
	S.puu(n, Vector3(0.52, 0.05, 0.06), Vector3(-ULKO - 0.3, 1.34, 0.33), puu.lightened(0.1), Vector3(0, 0, 26))


func _vesi() -> void:
	vesi = B.mesh(self, B.cyl(SISA - 0.002, SISA - 0.002, 0.012, 34), Vector3(0, VESI_YLA, 0), Color.WHITE)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic_specular = 0.6
	m.normal_enabled = true
	m.normal_scale = 0.35
	var aallot := NoiseTexture2D.new()
	aallot.width = 256
	aallot.height = 256
	aallot.seamless = true
	aallot.as_normal_map = true
	aallot.bump_strength = 3.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	aallot.noise = fn
	m.normal_texture = aallot
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.9
	vesi.material_override = m
	vesi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Vanhan veden pinta: koivunlehtiä ja neulasia.
	_roskat = Node3D.new()
	vesi.add_child(_roskat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 26:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (SISA - 0.08)
		_lehti(_roskat, Vector3(cos(a) * r, 0.009, sin(a) * r), Vector3.UP, rng)


func _lehti(p: Node3D, at: Vector3, n: Vector3, rng: RandomNumberGenerator) -> MeshInstance3D:
	var c: Color = [Color(0.72, 0.56, 0.12), Color(0.5, 0.36, 0.14), Color(0.42, 0.44, 0.12)][rng.randi() % 3]
	var l := B.mesh(p, B.sphere(0.5, 10), at, c)
	var sivu := n.cross(Vector3(0.3, 0.2, 1.0)).normalized()
	l.basis = (Basis(sivu, n, sivu.cross(n)) * Basis(Vector3.UP, rng.randf() * TAU)).scaled_local(Vector3(0.034, 0.004, 0.055) * rng.randf_range(0.8, 1.3))
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return l


## Leväläiskät seinässä, pohjalla ja penkillä sekä märät lehdet pohjalla. Järjestys = harjan kierros altaan ympäri.
func _levat() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in LAIKKUJA:
		var a := TAU * i / LAIKKUJA
		var kohta := i % 4
		var p: Vector3
		var n := Vector3.UP
		if kohta < 2:  # seinä: enimmäkseen vedenrajan alla
			n = Vector3(-cos(a), 0, -sin(a))
			p = Vector3(cos(a), 0, sin(a)) * (SISA - 0.006) + Vector3(0, rng.randf_range(0.42, 0.76), 0)
		elif kohta == 2:  # penkki
			p = Vector3(cos(a), 0, sin(a)) * rng.randf_range(SISA - 0.24, SISA - 0.05) + Vector3(0, PENKKI_Y + 0.004, 0)
		else:  # pohja
			p = Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.05, SISA - 0.32) + Vector3(0, POHJA_Y + 0.006, 0)
		if i % 6 == 3:
			_laikut.append(_lehti(self, p + n * 0.006, n, rng))
			continue
		var l := B.mesh(self, B.sphere(0.5, 14), p, Color(0.2, 0.3, 0.09).lerp(Color(0.33, 0.38, 0.12), rng.randf()))
		var sivu := n.cross(Vector3(0.1, 1.0, 0.2)).normalized()
		l.basis = (Basis(sivu, n, sivu.cross(n)) * Basis(Vector3.UP, rng.randf_range(-0.5, 0.5))).scaled_local(
			Vector3(rng.randf_range(0.13, 0.26), 0.012, rng.randf_range(0.1, 0.24)))
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_laikut.append(l)


## Veden määrä (0..1) ja lika (0..1) näkyviin. Vesi on vihreää, kun lika on harjaamatta.
func paivita(taso: float, lika: float) -> void:
	vesi.visible = taso > 0.03
	vesi.position.y = lerpf(POHJA_Y + 0.02, VESI_YLA, clampf(taso, 0.0, 1.0))
	var vihrea := 1.0 if lika > 0.02 else 0.0
	if vihrea != _likavesi:
		_likavesi = vihrea
		(vesi.material_override as StandardMaterial3D).albedo_color = Color(0.16, 0.27, 0.06, 0.94) if vihrea > 0.0 else Color(0.1, 0.26, 0.3, 0.72)
		_roskat.visible = vihrea > 0.0
	var harjattu := int((1.0 - lika) * _laikut.size() + 0.001)
	for i in _laikut.size():
		_laikut[i].visible = lika > 0.0 and i >= harjattu


## Lämpimän veden höyry: pehmeitä tupsuja veden pinnasta (mökin pihalla, kun vesi on lämmin, ja välikohtauksessa).
static func hoyrya(p: Node, maara := 14) -> CPUParticles3D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.4))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.45, Color(1, 1, 1, 0.16))
	tex.gradient = g
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.albedo_color = Color(0.86, 0.89, 0.92, 0.5)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	q.material = m
	var h := CPUParticles3D.new()
	h.amount = maara
	h.lifetime = 3.2
	h.preprocess = 3.0
	h.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	h.emission_sphere_radius = 0.6
	h.direction = Vector3.UP
	h.spread = 25.0
	h.initial_velocity_min = 0.1
	h.initial_velocity_max = 0.3
	h.gravity = Vector3(0.05, 0.05, 0.0)
	h.scale_amount_min = 0.7
	h.scale_amount_max = 1.5
	var r := Gradient.new()
	r.set_color(0, Color(1, 1, 1, 0.0))
	r.set_color(1, Color(1, 1, 1, 0.0))
	r.add_point(0.3, Color(1, 1, 1, 0.8))
	h.color_ramp = r
	h.mesh = q
	p.add_child(h)
	return h


## Seuraavan läiskän paikka altaan kehyksessä: harja hankaa sitä.
func harjauskohta(lika: float) -> Vector3:
	return _laikut[clampi(int((1.0 - lika) * _laikut.size()), 0, _laikut.size() - 1)].position


const VARSI := 2.5  # pitkä allasharja: ylettyy altaan vastakkaiseen laitaan
const OIKEA_KASI := Vector3(0.27, 1.16, -0.06)  # hahmon avaruudessa, kyljen vieressä
const KASIVALI := 0.38
const SIVUTTAIN := 0.6  # hahmo seisoo hieman oikealle kääntyneenä: altaan keskipiste jää etuvasemmalle (rad)
const VARSI_R := 0.014
const SEISO := 1.36  # hahmon etäisyys altaan keskeltä harjatessa
const PORRAS_KULMA := 0.72  # portaiden kohdalta (-X) sivuun (rad)
var _hahmo: Node3D
var _harjattu_ruutu := -10
var _hanka := 0.0


## Varsiharja: solmu "Varsi" (+Y käsiä kohti, juuri origossa) ja solmu "Paa" (harjakset -Y:n puolella).
static func varsiharja() -> Node3D:
	var n := Node3D.new()
	var v := Node3D.new()
	v.name = "Varsi"
	n.add_child(v)
	S.osa(v, B.cyl(VARSI_R, VARSI_R, VARSI, 14), Vector3(0, VARSI / 2.0, 0), B.mat(Color(0.74, 0.58, 0.36)))
	S.osa(v, B.sphere(VARSI_R, 10), Vector3(0, VARSI, 0), B.mat(Color(0.74, 0.58, 0.36)))
	var p := Node3D.new()
	p.name = "Paa"
	n.add_child(p)
	S.puu(p, Vector3(0.26, 0.03, 0.07), Vector3(0, 0.0, 0), Color(0.62, 0.44, 0.25))
	for i in 9:
		for k in 3:
			S.osa(p, B.cyl(0.008, 0.012, 0.045, 6), Vector3(-0.112 + i * 0.028, -0.037, -0.022 + k * 0.022), B.mat(Color(0.86, 0.8, 0.62).darkened(0.1 * ((i + k) % 2))))
	return n


## Missä hahmo seisoo harjatessa (altaan kehyksessä, y = 0): nykyisellä puolellaan reunan vieressä, ei portaissa eikä
## kamiinan päällä.
static func seisomapaikka(p: Vector3) -> Vector3:
	var a := atan2(p.z, p.x)
	if PI - absf(a) < PORRAS_KULMA:
		a = (PI - PORRAS_KULMA) * (1.0 if a >= 0.0 else -1.0)
	elif absf(a - PI / 4.0) < 0.55:
		a = PI / 4.0 + (0.55 if a >= PI / 4.0 else -0.55)
	return Vector3(cos(a), 0, sin(a)) * SEISO


## Hahmo hankaa altaan seinää ja pohjaa varsiharjalla molemmin käsin. Kutsu joka ruutu, kun harjataan; kädet vapautuvat
## itsestään, kun kutsut loppuvat.
func harjaa(ch: Node3D, lika: float, delta: float) -> void:
	if _harja == null:
		_harja = varsiharja()
		add_child(_harja)
	_harja.visible = true
	_hahmo = ch
	_harjattu_ruutu = Engine.get_process_frames()
	_hanka += delta
	var u := to_local(ch.global_position)
	u.y = 0.0
	u = u.normalized()
	# Hangattava kohta: läiskä, mutta ei hahmon puoleista seinää reunan alla (varsi ei taivu reunan yli).
	var p := harjauskohta(lika)
	var n := Vector3(-p.x, 0, -p.z).normalized() if Vector2(p.x, p.z).length() > SISA - 0.03 else Vector3.UP
	var d := p.dot(u)
	if d > -0.15:
		p -= u * (d + 0.15)
		if n != Vector3.UP:
			p.y = POHJA_Y
			n = Vector3.UP
	var veto := n.cross(u).normalized() if absf(n.dot(u)) < 0.9 else Vector3.UP
	p += n * 0.075 + veto * 0.09 * sin(_hanka * 10.0)
	p.y = maxf(p.y, POHJA_Y + 0.075)
	# Allasharjan pitkä varsi kulkee hahmon oikean kyljen ohi: oikea käsi takana kyljen vieressä, vasen edessä, ja loppu
	# varresta jää taakse. Oikean käden korkeus lasketaan niin, että varsi ylittää altaan reunan (V-755).
	var oikea := to_local(ch.global_transform * (OIKEA_KASI + Vector3(0, 0, 0.04 * sin(_hanka * 10.0))))
	var hp := p.dot(u)
	oikea.y = maxf(oikea.y, p.y + (REUNA_Y + 0.05 - p.y) * (oikea.dot(u) - hp) / (SISA - 0.05 - hp))
	var v := (oikea - p).normalized()
	var vasen := oikea - v * KASIVALI
	var x := v.cross(n).normalized() if absf(v.dot(n)) < 0.98 else u.cross(Vector3.UP)
	(_harja.get_node("Varsi") as Node3D).transform = Transform3D(Basis(x, v, x.cross(v)), p)
	(_harja.get_node("Paa") as Node3D).transform = Transform3D(Basis(x, n, x.cross(n)), p)
	var inv := ch.global_transform.affine_inverse() * global_transform
	var ak := inv.basis * v
	Ote.tartu(ch, "_r", VARSI_R, inv * oikea, ak, Vector3(-1, 0, 0), Vector3(-0.1, 0.6, -0.75), Vector3(0.42, 0.85, 0.25))
	Ote.tartu(ch, "_l", VARSI_R, inv * vasen, ak, Vector3(0, -1, 0), Vector3(0.8, -0.1, -0.5), Vector3(-0.35, 0.9, -0.15))
	ch.set_override("spine_01", Vector3.RIGHT, -0.22)
	ch.set_override("spine_02", Vector3.RIGHT, -0.12)
	ch.set_override("neck_01", Vector3.RIGHT, -0.2)


func _process(_delta: float) -> void:
	if _hahmo == null or Engine.get_process_frames() - _harjattu_ruutu < 3:
		return
	if is_instance_valid(_hahmo):
		Kanto.irti(_hahmo)
		_hahmo.clear_overrides()
	_hahmo = null
	_harja.visible = false
