extends Node3D
## Kaisuan torjunnasta läpi päässeet utajärvisten lennokit Vaalan keskustassa (main.gd _lennokit_vaalassa_tick): kun pelaaja tulee
## keskustaan, kone lentää suoraan K-Marketin yli, moottori sammuu, kone tipahtaa parkkipaikan ajokaistalle, keula aukeaa ja
## siitä lennähtää Utajärvisten lehtisiä (lehtinen.gd). Lehtisen voi lukea (vihje ja lue), ja penkin mummot lukevat
## sen ja suuttuvat (mummot.gd lue_lappu). Koneet ja lehtiset
## jäävät pihaan päivän loppuun; valmiina = jo tipahtanut tänään (tallennuksen jälkeen).
## Solmu on vaala.gd:n lapsi (Vaalan paikallinen kehys).

signal viesti(teksti: String)
signal tipahti

const Malli := preload("res://scripts/lennokki_malli.gd")
const Lehtinen := preload("res://scripts/lehtinen.gd")
const Rajahdys := preload("res://scripts/rajahdys.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")

const KORKEUS := 85.0  # m: tulolento keskustan yli
const NOPEUS := 27.0
const ALKU := 300.0  # m ennen laskupaikkaa
const LIUKU := 120.0  # m: moottori sammuu ja kone painuu alas
const LUISU := 9.0  # m asfaltilla
const KESKUSTA_R := 190.0  # m: tapahtuma alkaa, kun pelaaja on näin lähellä
const KOKO := 1.7
const MAAVARA := 0.24  # rungon keskeltä vatsaan: kone luisuu vatsallaan (moottori ja alaevät litistyvät asfalttiin)
const LEHTISIA := 80
const PAPERI := Vector2(0.46, 0.322)
const LUE_R := 1.7

var maara := 1
var valmiina := false
var kohde: Node3D
var _koneet: Array = []  # {"root", "keula", "d", "loppu", "s", "tila", "aika", "aani", "viive"}
var _paperit: Array = []  # lentävät: [solmu, nopeus, vaihe, pyörintä]
var _maassa: Array = []  # maahan jääneet solmut
var _kaynnissa := false
var _mat: StandardMaterial3D
var _t := 0.0
var _luku: CanvasLayer
var _luku_p := Vector3.ZERO


func _paikat() -> Dictionary:
	var vl := get_parent() as Node3D
	var f: Vector3 = vl.kmarket_face.normalized()
	var a: Vector3 = vl.kmarket_along.normalized()
	var c: Vector3 = vl.kmarket_center + f * (vl.kmarket_half.y + 2.4 + vl.LOT_BAY_D + 2.6)
	c.y = _maa(c)
	return {"c": c, "a": a, "f": f}


func _maa(p: Vector3) -> float:
	return float((get_parent() as Node3D).h(p.x, p.z)) + 0.1  # asfaltti maaston päällä


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = Lehtinen.tekstuuri(self)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.roughness = 0.95
	var q := _paikat()
	for i in maara:
		var m := Malli.luo(self, i + 1, true, true, true)
		(m.root as Node3D).scale = Vector3.ONE * KOKO
		(m.root as Node3D).visible = false
		var d: Vector3 = q.a * (1.0 if i % 2 == 0 else -1.0)
		var loppu: Vector3 = q.c - d * 6.5
		loppu.y = _maa(loppu)
		_koneet.append({"root": m.root, "keula": m.keula, "d": d, "loppu": loppu, "s": ALKU, "tila": "odottaa", "aika": 0.0, "viive": i * 4.5})
	if valmiina:
		_kaynnissa = true
		for k: Dictionary in _koneet:
			_asemaan(k)
			(k.keula as Node3D).rotation.x = 1.7
			k.tila = "maassa"
			for i in LEHTISIA:
				var n := _paperi()
				var p: Vector3 = k.loppu + (k.d as Vector3) * randf_range(-3, 14) + (q.f as Vector3) * randf_range(-7, 6)
				_laske(n, p)


func _asemaan(k: Dictionary) -> void:
	var r: Node3D = k.root
	r.visible = true
	r.position = k.loppu + Vector3(0, MAAVARA * KOKO, 0)
	r.basis = (Basis.looking_at(k.d, Vector3.UP) * Basis(Vector3.FORWARD, 0.16)).scaled(Vector3.ONE * KOKO)


func _process(delta: float) -> void:
	_t += delta
	if not _kaynnissa:
		if kohde == null or not is_instance_valid(kohde):
			return
		if (get_parent() as Node3D).to_local(kohde.global_position).distance_to(_paikat().c) > KESKUSTA_R:
			return
		_kaynnissa = true
	for k: Dictionary in _koneet:
		_kone(k, delta)
	_paperit_tick(delta)
	if _luku != null and kohde != null and is_instance_valid(kohde) and kohde.global_position.distance_to(_luku_p) > 2.5:
		sulje()


func _kone(k: Dictionary, delta: float) -> void:
	var r: Node3D = k.root
	k.aika += delta
	match k.tila:
		"odottaa":
			if k.aika < k.viive:
				return
			k.tila = "lento"
			r.visible = true
			var a: AudioStreamPlayer3D = Sfx.loop_on(r, "suihku", 5.0)
			a.unit_size = 44.0
			a.max_distance = 600.0
			k.aani = a
		"lento":
			k.s = maxf(0.0, k.s - NOPEUS * delta)
			var p := _linja(k, k.s)
			var v := _linja(k, k.s - 0.5) - p
			r.position = p
			r.basis = (Basis.looking_at(v.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, sin(_t * 3.1) * 0.12 * (1.0 if k.s < LIUKU else 0.2))) \
				.scaled(Vector3.ONE * KOKO)
			if k.s < LIUKU:  # moottori yskii ja sammuu
				if not k.has("savu"):
					k.savu = Rajahdys.vana(r, Vector3(0, 0.014, 2.0), 0.35)
				var u: float = k.s / LIUKU
				k.aani.pitch_scale = lerpf(0.45, 1.0, u)
				k.aani.volume_db = 5.0 - (1.0 - u) * 16.0
			if k.s <= LUISU:
				k.tila = "luisu"
				k.v = NOPEUS * 0.62
				k.aani.stop()
				_isku(p, k.d)
		"luisu":
			k.v = maxf(0.0, float(k.v) - 15.5 * delta)
			k.s = maxf(0.0, k.s - k.v * delta)
			_asemaan(k)
			r.position = k.loppu - (k.d as Vector3) * float(k.s) + Vector3(0, MAAVARA * KOKO, 0)
			if k.v > 2.0 and randf() < 0.7:
				Roiskeet.polly3d(self, r.position + (k.d as Vector3) * 2.2 - Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.35), 5, 4.5, 0.07, true, -9.0, 0.5)
			if k.v <= 0.0:
				k.tila = "auki"
				k.aika = 0.0
				k.savu.sammuta()
				Sfx.play_on(r, "autonovi", 4.0, 0.7)
		"auki":
			# Keula ponnahtaa auki jousella ja lehtiset syöksyvät ulos.
			var u := clampf(k.aika / 0.32, 0.0, 1.0)
			(k.keula as Node3D).rotation.x = 1.7 * (u + sin(u * PI) * 0.18)
			if not k.has("syoksy") and k.aika > 0.1:
				k.syoksy = true
				_lehtiset(r.position + (k.d as Vector3) * 1.75 * KOKO * 0.55 + Vector3(0, 0.1, 0), k.d)
				Sfx.play_on(r, "whoosh", 6.0, 0.8)
				Sfx.play_on(r, "paperi", 8.0, 0.9)
			if k.aika > 1.2:
				k.tila = "maassa"
				tipahti.emit()
				viesti.emit("Lennokki tipahti K-Marketin pihaan, ja keulasta lensi lehtisiä.")
				get_tree().create_timer(2.0).timeout.connect(func() -> void:
					(get_parent() as Node3D).mummot.lue_lappu(_mat))


## Tulolento ja liuku: s = matka laskupaikan loppuun. Suora linja, lopussa loiveneva pudotus asfaltille.
func _linja(k: Dictionary, s: float) -> Vector3:
	var p: Vector3 = k.loppu - (k.d as Vector3) * s
	var u := clampf((s - LUISU) / (LIUKU - LUISU), 0.0, 1.0)
	p.y = float(k.loppu.y) + MAAVARA * KOKO + (KORKEUS - 1.0) * (1.0 - pow(1.0 - u, 1.55)) * minf(1.0, 0.25 + u) + (1.0 if s > LIUKU else 0.0)
	return p


func _isku(p: Vector3, d: Vector3) -> void:
	var m := p - Vector3(0, 0.6, 0)
	Roiskeet.polly3d(self, m, Color(1.0, 0.75, 0.35), 60, 11.0, 0.1, true, -9.0, 0.8)
	Roiskeet.polly3d(self, m, Color(0.55, 0.52, 0.48, 0.55), 26, 4.0, 0.9, false, 0.3, 1.6)
	Roiskeet.palat3d(self, m, Color(0.66, 0.67, 0.68), 14, 8.0, Vector3(0.22, 0.03, 0.14))
	var gp: Vector3 = (get_parent() as Node3D).to_global(m)
	Sfx.play_at(gp, "punch_heavy", 8.0, 0.55)
	Sfx.play_at(gp, "rattle_hard", 8.0, 0.7)
	Sfx.play_at(gp, "rajahdys_ilma", -2.0, 0.7)


# --- Lehtiset --------------------------------------------------------------------------------------------------------

func _paperi() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = PAPERI
	n.mesh = q
	n.material_override = _mat
	add_child(n)
	return n


func _lehtiset(p: Vector3, d: Vector3) -> void:
	for i in LEHTISIA:
		var n := _paperi()
		n.position = p + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))
		n.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var sivu := d.cross(Vector3.UP) * randf_range(-6.5, 6.5)
		_paperit.append([n, d * randf_range(1.0, 13.0) + sivu + Vector3.UP * randf_range(7.0, 19.0), randf() * TAU, randf_range(2.0, 5.0)])


## Paperi: kova ilmanvastus, leijuu alas heiluen; maassa lappeelleen.
func _paperit_tick(delta: float) -> void:
	for i in range(_paperit.size() - 1, -1, -1):
		var q: Array = _paperit[i]
		var n: Node3D = q[0]
		var v: Vector3 = q[1]
		v += Vector3.DOWN * 9.8 * delta - v * v.length() * 0.13 * delta
		if v.y < -1.7:
			v.y = -1.7
		q[1] = v
		var a: float = _t * float(q[3]) + float(q[2])
		n.position += (v + Vector3(cos(a), 0, sin(a * 0.8)) * 1.1) * delta
		var tyyni := clampf(-v.y / 1.7, 0.0, 1.0)  # leijuessa melkein vaakasuorassa, lähdössä pyörii
		n.rotation = n.rotation.lerp(Vector3(-PI / 2.0 + sin(a) * 0.55, n.rotation.y + delta * 1.4, cos(a * 1.2) * 0.5), minf(1.0, delta * 3.0 * tyyni)) \
			+ Vector3(3.0, 2.0, 4.0) * delta * (1.0 - tyyni)
		if n.position.y <= _maa(n.position) + 0.03:
			_laske(n, n.position)
			_paperit.remove_at(i)


func _laske(n: Node3D, p: Vector3) -> void:
	n.position = Vector3(p.x, _maa(p) + 0.012 + randf() * 0.012, p.z)
	n.rotation = Vector3(-PI / 2.0, randf() * TAU, 0)
	_maassa.append(n)


## Vihje lehtisen vieressä ("" = ei lähellä). p = pelaaja maailmassa.
func vihje(p: Vector3) -> String:
	if _luku != null:
		return "%s Laita lehtinen pois" % Settings.cap("interact")
	for n: Node3D in _maassa:
		if n.global_position.distance_to(p) < LUE_R:
			return "%s Lue lehtinen" % Settings.cap("interact")
	return ""


## E: lehtinen esiin tai pois. Palauttaa true, kun se avattiin.
func lue(p: Vector3) -> bool:
	if _luku != null:
		sulje()
		return false
	_luku = Lehtinen.nayta(self)
	_luku_p = p
	Sfx.play("paperi", -2.0)
	return true


func sulje() -> void:
	if _luku != null:
		_luku.queue_free()
		_luku = null
		Sfx.play("paperi_taitto", -8.0)
