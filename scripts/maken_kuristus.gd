extends Node
## Maken kuristus baarin puolella (Titty Twister, kajaani_baari_interior.gd): ennakkovaroitus, hälytys (valot sykkivät
## punaisina, yleisö ja baarimikko huutavat, E-piste "pelasta"), portsari Ramin varapelastus ja tilan nollaus.
## Laukaisu ja palkinnot ovat main.gd:ssä (_kuristus_*), pelastus kuristus_game.gd:ssä, käärme pyyttoni.gd:ssä.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const HUUDOT := [
	["yleiso", "Kuuluuko tää showhun?"], ["mikko", "Rami on tupakalla! Joku, menkää!"], ["tanssija", "Hhk…!"],
	["yleiso", "Hakekaa joku kana!"], ["mikko", "Älä vedä sitä päästä, se suuttuu! Kierrä auki!"],
	["yleiso", "Mää en mee, mää pelkään käärmeitä."], ["tanssija", "Make… ei…"],
]

var kb: Node3D  # baari (kajaani_baari_interior.gd)
var halytys := false
var _lava: Array = []  # "lava"-piste talteen hälytyksen ajaksi
var _huuto := 0
var _huuto_t := 0.0
var _t := 0.0
var _varit: Array = []  # [valo, väri, teho]
var _bouncer_koti := Transform3D()
var _savuke: Node3D
var _ajo: Tween
var _sihina: AudioStreamPlayer3D
var _sakki: Node3D  # Make perunasäkissä tiskillä loppuillan
var _st := 0.0


func setup(baari: Node3D) -> void:
	kb = baari
	_tee_sakki()
	_bouncer_koti = kb.bouncer.transform


## Noin 12 s ennen: baarimikon vihje, ja käärme kääntyy tanssijaan.
func ennakko() -> void:
	kb.bartender_say("Make on ollu levoton. Kana jäi tältä kuulta syömättä.")
	kb.stage_snake.ennakko()


func alku() -> void:
	kb.stage_snake.aloita_kuristus()
	kb.say(kb.stage_dancer, "Make… ei… nyt!", 2.2)
	kb.bouncer.visible = false  # tupakalla
	if kb.spots.has("lava"):
		_lava = kb.spots.lava
		kb.spots.erase("lava")  # sama kohta kuin pelastuspiste
	kb.spots["pelasta"] = [Vector3(kb.STAGE.end.x + 0.6, 0, kb.stage_dancer.position.z), ""]
	aseta_aika(20.0)
	_huuto = 0
	_huuto_t = 1.6
	set_halytys(true)


func aseta_aika(s: float) -> void:
	if kb.spots.has("pelasta"):
		kb.spots.pelasta[1] = "[E] Hyppää lavalle auttamaan! (%d s)" % ceili(s)


## Punaiset, sykkivät valot; kiinteät valot puolella teholla. Alkuperäiset värit ja tehot palautetaan.
func set_halytys(on: bool) -> void:
	if on == halytys:
		return
	halytys = on
	_t = 0.0
	if on:
		_sihina = Sfx.loop_on(kb.stage_snake.snake, "wind", -40.0)
		if _sihina != null:
			_sihina.pitch_scale = 2.5
		_varit = []
		for l in kb.get_children():
			if l is OmniLight3D:
				_varit.append([l, l.light_color, l.light_energy])
				if l in kb._lights:
					l.light_color = Color(1.0, 0.08, 0.06)
				else:
					l.light_energy *= 0.5
	else:
		if _sihina != null and is_instance_valid(_sihina):
			_sihina.queue_free()
		_sihina = null
		for v: Array in _varit:
			v[0].light_color = v[1]
			v[0].light_energy = v[2]
		_varit = []


func _process(delta: float) -> void:
	# Make on säkissä tiskillä, kun tanssija on ilman käärmettä; säkki nytkähtää muutaman sekunnin välein.
	_sakki.visible = kb.stage_snake.tila in ["toipuu", "lepo"]
	if _sakki.visible:
		_st += delta
		var n := fmod(_st, 4.3)
		var k := sin(n * 26.0) * maxf(0.0, 1.0 - n / 0.55)
		_sakki.rotation.z = 0.09 * k
		_sakki.scale.y = 1.0 + 0.05 * k
	if not halytys:
		return
	if _sihina != null:
		_sihina.volume_db = lerpf(-36.0, -14.0, clampf(kb.stage_snake.snake.kiristys, 0.0, 1.0))
	_t += delta
	for v: Array in _varit:  # kb._animate on jo asettanut värivalojen tehon
		if v[0] in kb._lights:
			v[0].light_energy = 0.7 + 1.1 * maxf(sin(_t * TAU * 1.5), 0.0)
	_huuto_t -= delta
	if _huuto_t <= 0.0 and kb.active and _huuto < HUUDOT.size() * 2:
		_huuto_t = randf_range(2.4, 3.4)
		var h: Array = HUUDOT[_huuto % HUUDOT.size()]
		_huuto += 1
		match h[0]:
			"yleiso":
				if not kb._seated.is_empty():
					kb.say(kb._seated[_huuto % kb._seated.size()], h[1], 2.6)
			"mikko":
				kb.bartender_say(h[1])
			_:
				kb.say(kb.stage_dancer, h[1], 1.6)


## Pelastuspiste pois ja lavan piste takaisin (tapahtuma ohi, Rami saa kävellä rauhassa ovelle).
func pisteet_ennalleen() -> void:
	kb.spots.erase("pelasta")
	if not _lava.is_empty():
		kb.spots["lava"] = _lava
		_lava = []
	set_halytys(false)
	if _ajo == null:
		_rami_kotiin()


## Kaikki ennalleen heti (baariin tultaessa ja lähdettäessä). rami_hoiti: käärme laatikkoon, tanssija jatkaa ilman sitä.
func nollaa(rami_hoiti: bool) -> void:
	pisteet_ennalleen()
	if _ajo != null:
		_ajo.kill()
		_ajo = null
	_rami_kotiin()
	if rami_hoiti:
		kb.stage_snake.lepo()


func _rami_kotiin() -> void:
	if _savuke != null and is_instance_valid(_savuke):
		_savuke.queue_free()
	_savuke = null
	kb.bouncer.visible = true
	kb.bouncer.transform = _bouncer_koti
	kb.bouncer.play("Idle", 0.2)


## Rami juoksee tupakalta ovelta lavan eteen, ruutu käy mustana (blink = main.cutscene.blink), käärme on laatikossa ja
## Rami lavan reunalla. valmis kutsutaan heti mustan jälkeen; Rami kävelee itse takaisin ovelle.
func portsari_pelastaa(blink: Callable, valmis: Callable) -> void:
	var r: Node3D = kb.bouncer
	r.visible = true
	r.position = Vector3(kb.HALF.x - 1.0, 0, kb.HALF.y - 0.95)
	_tee_savuke(r)
	r.play("Jog_Fwd", 0.0, 1.15)
	Sfx.play_on(r, "door", -4.0)
	var reitti := [Vector3(3.0, 0, 3.55), Vector3(-2.7, 0, 3.55), Vector3(-3.0, 0, 0.9)]
	if _ajo != null:
		_ajo.kill()
	_ajo = create_tween()
	_kulje(_ajo, r, r.position, reitti, 3.6)
	_ajo.tween_callback(func() -> void:
		blink.call(func() -> void:
			kb.stage_snake.vapauta()
			set_halytys(false)
			var dn: Node3D = kb.stage_dancer  # tanssijan vasemmalle puolelle: pelin kamera ja pelastaja ovat edessä ja oikealla
			r.position = dn.position + dn.basis * Vector3(-0.95, 0, -0.35)
			var d: Vector3 = kb.stage_dancer.position - r.position
			r.rotation.y = B.yaw_to(Vector3(d.x, 0, d.z))
			r.play("Idle", 0.0)
			kb.say(r, "Make. Taas.", 2.8)
			valmis.call())
		_ajo = create_tween()
		_ajo.tween_interval(8.0)
		_ajo.tween_callback(func() -> void:
			r.position.y = 0.0
			r.position.x = kb.STAGE.end.x + 0.5
			r.play("Walk", 0.2))
		var alas := Vector3(kb.STAGE.end.x + 0.5, 0, kb.stage_dancer.position.z + 0.6)
		_kulje(_ajo, r, alas, [Vector3(-2.7, 0, 3.55), Vector3(3.0, 0, 3.55), _bouncer_koti.origin], 1.5)
		_ajo.tween_callback(func() -> void:
			_ajo = null
			_rami_kotiin()))


## Kävelyreitti tweeniin: paikasta alku pisteiden läpi vauhdilla v (m/s), katse kulkusuuntaan.
func _kulje(tw: Tween, r: Node3D, alku: Vector3, reitti: Array, v: float) -> void:
	var a := alku
	for k: Vector3 in reitti:
		tw.tween_method(_askel.bind(r, a, k), 0.0, 1.0, maxf(a.distance_to(k), 0.1) / v)
		a = k


func _askel(u: float, r: Node3D, a: Vector3, k: Vector3) -> void:
	r.position = a.lerp(k, u)
	r.rotation.y = lerp_angle(r.rotation.y, B.yaw_to(Vector3(k.x - a.x, 0, k.z - a.z)), 0.25)


func _tee_savuke(r: Node3D) -> void:
	if _savuke != null and is_instance_valid(_savuke):
		return
	var s := Node3D.new()
	var runko := B.mesh(s, B.cyl(0.004, 0.004, 0.06, 8), Vector3(0, 0, -0.03), Color(0.97, 0.96, 0.92), Vector3(90, 0, 0))
	runko.name = "Savuke"
	var hehku := B.mesh(s, B.cyl(0.0042, 0.0042, 0.006, 8), Vector3(0, 0, -0.063), Color.WHITE, Vector3(90, 0, 0))
	hehku.material_override = B.unshaded(Color(1.0, 0.4, 0.1))
	_savuke = r.attach("Head", s, Vector3(0.012, 0.027, -0.112))


## Perunasäkki tiskin vasemmassa päässä ja lappu.
func _tee_sakki() -> void:
	_sakki = Node3D.new()
	_sakki.position = Vector3(-2.35, 1.16, -kb.HALF.y + 1.15)
	kb.add_child(_sakki)
	var sakki := Color(0.62, 0.5, 0.33)
	var m := B.mesh(_sakki, B.sphere(0.2, 20), Vector3(0, 0.155, 0), sakki)
	m.scale = Vector3(1.1, 0.8, 0.85)
	var y := B.mesh(_sakki, B.sphere(0.13, 16), Vector3(0.02, 0.3, 0), sakki.lightened(0.06))
	y.scale = Vector3(0.9, 0.75, 0.8)
	B.mesh(_sakki, B.cyl(0.035, 0.05, 0.05, 12), Vector3(0.03, 0.4, 0), Color(0.35, 0.24, 0.12))
	B.mesh(_sakki, B.cyl(0.085, 0.03, 0.08, 14), Vector3(0.035, 0.46, 0), sakki.darkened(0.12))
	# Pahvilappu säkin kyljessä: säkkiä kapeampi, kiinni sen etupinnassa ja kupeen mukaan kallellaan.
	var lappu := B.sign_plate(_sakki, "MAKE\nÄLÄ AVAA", Color(0.97, 0.96, 0.88), Color(0.7, 0.08, 0.08), 0.1,
			16, Color(0.35, 0.24, 0.12), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0, "paksuus": 0.012, "otsikko": true})
	Kyltit.skaalaa(lappu, 0.24 / float(lappu.get_meta("width")))
	lappu.position = Vector3(0.0, 0.16, 0.172)
	lappu.rotation = Vector3(-0.05, 0, 0.06)
	_sakki.visible = false
