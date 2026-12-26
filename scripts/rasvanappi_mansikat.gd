extends Node3D
## Mansikat pimeässä olohuoneessa (rasvanappi_game.gd, sääntö "mansikka"; kolmiomittauksen Rasvanappi). Kulho kaatuu, kun valot
## sammuvat, ja marjat vierivät lattialle.
## - Hiljaa kontaten marja jää käteen (peli.strawberries), kiireessä se litistyy: SPLÄT kuuluu kaikille. Muut säikähtävät, ja jos
##   rasvanappi on joku muu, se kuulee, missä olet.
## - Muutkin litistävät marjoja karatessaan ja jahdatessaan, ja joku syö löytönsä: äänestä tietää, missä joku liikkuu.
## - Marjan voi heittää eteensä pimeään: se, johon osuu, huudahtaa omalla tavallaan (people "osuma"), jolloin tiedät, kuka siellä on.
##   Rasvanappi säikähtää osumasta ja unohtaa sinut hetkeksi.
## Säästetyt marjat ovat aamun mansikoita (main.gd _kolmio_morning).
## Solmu on hallin lapsi; pelin 2D-metrit ovat hallin X ja Z.

const Mansikka := preload("res://scripts/mansikka.gd")

const ALUSSA := 8
const ENINTAAN := 10
const POIMINTA := 0.42  # m kädestä
const ASTUU := 0.34  # m vartalosta
const KUULUU := 3.2  # m: litistyksen ääni säikäyttää
const HEITTO := 6.5  # m/s
const KANTAMA := 4.5  # m
const OSUU := 0.55  # m
const PUNAINEN := Color(1.0, 0.42, 0.45)
const ISO := 6.5  # marjan suurennos ylhäältä kuvattuna: oikean kokoinen olisi ruudulla 4 px
const PIENI := 1.7  # konttaajan silmistä

var litistetty := 0  # kaikkien litistämät (loppulause)
var _peli: CanvasLayer
var _hall: Node3D
var _lantit: Array[Node3D] = []
var _fps := false
var _marjat: Array = []  # {"pos", "solmu", "vapaa"}: vapaa = aika, jolloin saman marjan voi taas syödä
var _lento := {}  # {"alku", "suunta", "t", "solmu"}
var _rng := RandomNumberGenerator.new()
var _nyt := 0.0
var _numero := 0


func setup(peli: CanvasLayer, hall: Node3D) -> void:
	_peli = peli
	_hall = hall
	_rng.randomize()


## Kulho kaatuu: marjat ympäri lattiaa, rahin kulho tyhjenee.
func kaada() -> void:
	var kulho := _hall.find_child("Mansikat", true, false)
	if kulho is Node3D:
		(kulho as Node3D).visible = false
	lisaa(ALUSSA)


## Uusia marjoja vapaisiin kohtiin lattialla: ei kalusteiden alle, ei vierekkäin eikä heti pelaajan käteen.
func lisaa(kpl: int) -> void:
	for i in kpl:
		if _marjat.size() >= ENINTAAN:
			return
		for yritys in 60:
			var p := Vector2(_rng.randf_range(0.9, _peli.ROOM.x - 0.9), _rng.randf_range(1.0, _peli.ROOM.y - 0.7))
			if _peli._blocked(p) or p.distance_to(_peli.me.pos) < 1.2:
				continue
			if _marjat.any(func(m: Dictionary) -> bool: return (m.pos as Vector2).distance_to(p) < 0.9):
				continue
			aseta(p)
			break


func aseta(p: Vector2) -> void:
	_numero += 1
	var n := Mansikka.tee(_numero, false)
	add_child(n)
	n.position = Vector3(p.x, 0.0, p.y)
	n.rotation = Vector3(0, _rng.randf() * TAU, 0)
	_hehku(n)
	_hall._set_layers(n)
	_marjat.append({"pos": p, "solmu": n, "vapaa": 0.0})
	_koko(n)


## Pimeässä marja erottuu himmeästi, kuten rasva sormessa.
static func _hehku(n: Node3D) -> void:
	for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m == null:
			continue
		m = m.duplicate()
		m.emission_enabled = true
		m.emission = Color(0.42, 0.02, 0.03) if m.vertex_color_use_as_albedo else m.albedo_color * 0.3
		(mi as MeshInstance3D).material_override = m


## Ylhäältä kuvattuna marja on oikeaa isompi, jotta sen näkee; konttaajan silmistä lähes oikean kokoinen. Marja lepää kyljellään.
func _koko(n: Node3D) -> void:
	var k := PIENI if _hall.fps else ISO
	n.basis = Basis(Vector3.UP, n.rotation.y) * Basis(Vector3.BACK, -1.25) * Basis.from_scale(Vector3.ONE * k)
	n.position.y = Mansikka.R * k * 0.92


func askel(delta: float) -> void:
	_nyt += delta
	if _hall.fps != _fps:  # kamera vaihtui: koot sen mukaan
		_fps = _hall.fps
		for m: Dictionary in _marjat:
			_koko(m.solmu)
		for l in _lantit:
			l.scale = Vector3.ONE * _lantin_koko()
	for i in range(_marjat.size() - 1, -1, -1):
		_tarkista(i, _marjat[i])
	_lenna(delta)


func _tarkista(i: int, m: Dictionary) -> void:
	var me: Dictionary = _peli.me
	var kasi: Vector2 = _peli._hand(me.pos, me.ang)
	var lahella: float = minf(kasi.distance_to(m.pos), (me.pos as Vector2).distance_to(m.pos) + POIMINTA - ASTUU)
	if lahella < POIMINTA and me.moving:
		if Input.is_action_pressed("sprint"):
			litista(i, -1)
		else:
			_poimi(i)
		return
	for j: int in _peli.npcs.size():
		var n: Dictionary = _peli.npcs[j]
		if (n.pos as Vector2).distance_to(m.pos) > ASTUU or not n.moving:
			continue
		if n.flee_t > 0.0 or j == _peli.nappi:
			litista(i, j)
			return
		if _nyt > m.vapaa:
			m.vapaa = _nyt + 6.0
			if _rng.randf() < 0.3:  # löytäjä syö
				_pois(i)
				Sfx.play("rasva_maisk", -10.0 - (n.pos as Vector2).distance_to(me.pos) * 1.6, 1.0)
				_peli._puff(n.pos, "*mums*", PUNAINEN)
				return


func _poimi(i: int) -> void:
	var p: Vector2 = _marjat[i].pos
	_pois(i)
	_peli.strawberries += 1
	Sfx.play("poiminta", -6.0, 1.15)
	_peli._puff(p, "+ mansikka", PUNAINEN, false, 1.3)


func _pois(i: int) -> void:
	(_marjat[i].solmu as Node3D).queue_free()
	_marjat.remove_at(i)


## Marja litistyy: who = litistäjä (-1 = pelaaja).
func litista(i: int, who: int) -> void:
	var p: Vector2 = _marjat[i].pos
	_pois(i)
	_lantti(p)
	var me: Dictionary = _peli.me
	var d := (me.pos as Vector2).distance_to(p)
	Sfx.play("roiske", -9.0 - d * 1.4, 1.35)
	Sfx.play("rasva_plop", -5.0 - d * 1.4, 0.75)
	_peli._puff(p, "SPLÄT!", PUNAINEN, true, 1.6)
	if who >= 0:
		return
	me.noise = 1.0
	_peli._shake = 0.3
	for j: int in _peli.npcs.size():
		var n: Dictionary = _peli.npcs[j]
		if j == _peli.nappi:  # kuulee, missä olet
			if n.butter_t <= 0.0:
				n.target = -1
				n.hunt_t = 12.0
				_peli._puff(n.pos, "…kuulin tuon.", Color(1.0, 0.85, 0.4))
		elif (n.pos as Vector2).distance_to(p) < KUULUU:
			n.flee_t = 1.4
			n.flee_from = p


## Litistynyt marja lattiassa: punainen läntti ja verhiö. Jää näkyviin, kun valot syttyvät.
func _lantti(p: Vector2) -> void:
	litistetty += 1
	var n := Mansikka.lantti(_rng.randi())
	add_child(n)
	n.position = Vector3(p.x, 0.013, p.y)
	n.rotation.y = _rng.randf() * TAU
	n.scale = Vector3.ONE * _lantin_koko()
	_lantit.append(n)
	_hehku(n)
	_hall._set_layers(n)


func _lantin_koko() -> float:
	return 1.0 if _hall.fps else 3.4


# --- Heitto ------------------------------------------------------------------------------------------------------------------

func heita() -> void:
	if _peli.strawberries <= 0 or not _lento.is_empty():
		return
	_peli.strawberries -= 1
	_numero += 1
	var n := Mansikka.tee(_numero, false)
	add_child(n)
	_hehku(n)
	_hall._set_layers(n)
	var me: Dictionary = _peli.me
	_lento = {"alku": _peli._hand(me.pos, me.ang), "suunta": _peli._fwd(me.ang), "t": 0.0, "solmu": n}
	Sfx.play("whoosh", -11.0, 1.6)
	_lenna(0.0)


func _lenna(delta: float) -> void:
	if _lento.is_empty():
		return
	_lento.t += delta
	var matka: float = _lento.t * HEITTO
	var p: Vector2 = _lento.alku + _lento.suunta * matka
	var n: Node3D = _lento.solmu
	var osa := matka / KANTAMA
	n.position = Vector3(p.x, 0.45 + 0.55 * sin(osa * PI) - 0.40 * osa, p.y)
	n.basis = Basis(Vector3(1, 0, 0.3).normalized(), _lento.t * 14.0) * Basis.from_scale(Vector3.ONE * (PIENI if _hall.fps else ISO))
	for j: int in _peli.npcs.size():
		if (_peli.npcs[j].pos as Vector2).distance_to(p) < OSUU:
			_maali(p)
			_osuma(j)
			return
	var seina: bool = p.x < 0.15 or p.y < 0.15 or p.x > _peli.ROOM.x - 0.15 or p.y > _peli.ROOM.y - 0.15
	if osa >= 1.0 or seina:
		_maali(p)
		_lantti(p.clamp(Vector2(0.3, 0.3), _peli.ROOM - Vector2(0.3, 0.3)))
		_peli._puff(p, "läts…", Color(0.8, 0.6, 0.6), false, 1.2)


func _maali(p: Vector2) -> void:
	(_lento.solmu as Node3D).queue_free()
	_lento = {}
	var d := (_peli.me.pos as Vector2).distance_to(p)
	Sfx.play("rasva_plop", -4.0 - d, 0.9)
	_peli.MG.sparks_burst(_peli._sparks, _hall.w2s(p, 0.5), Color(0.95, 0.15, 0.18), 10)


## Osuma: huudahdus kertoo, kuka se on. Muut karkaavat, rasvanappi säikähtää ja vaihtaa kohdetta.
func _osuma(j: int) -> void:
	var n: Dictionary = _peli.npcs[j]
	_peli._npc_say(j, _peli.people[j].get("osuma", "Hei! Mansikka!"), true)
	n.puff_t = maxf(n.puff_t, 3.0)
	n.flee_t = 1.5
	n.flee_from = _peli.me.pos
	if j == _peli.nappi:
		_peli._pick_target(j, -1)
