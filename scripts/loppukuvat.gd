extends RefCounted
## Tarinan loppujen jälkikuvat (cutscene.gd tarina_loppu): otsikon ja jälkikirjoituksen alla näkyy se, mitä teksti kertoo, omassa
## lavasteessaan: 1 putka, 2 Paapelin takapiha ja kassi, 3 hiljainen luksuskämppä yöllä, 4 kahvipöytä, josta Santtu lähti, 5 Helena
## kadulla, 6 peli-ilta tietokoneella ja 7 kanto ja kahvikuppi. Kuvaus: docs/tarinarunko.md (loput) ja docs/kehitys.md.
##
## Huoneissa kamera on +Z-puolella ja takaseinä -Z:ssä. Huoneella on oma valo (kameran ympäristö) ja varjostava kuori, joten
## kellonaika ulkona ei vaikuta kuvaan.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Kal := preload("res://scripts/kalusteet.gd")
const Sis := preload("res://scripts/sisustus.gd")
const Props := preload("res://scripts/muutto_props.gd")

const PAIKKA := Vector3(-9000, 0, -5200)
const SEK := 6.0  # otsikkokuvan kesto

var cs: Node3D
var n: Node3D  # lavaste
var _nakyvyys: Array = []  # [solmu, näkyvyys ennen kuvaa]


func _init(c: Node3D) -> void:
	cs = c


## Jälkikuva lopulle loppu. st ja hahmot = ovikohtauksen lavaste (loppu 5 käyttää samaa katua). Ruutu on musta alussa.
func nayta(loppu: int, st: Dictionary, hahmot: Array) -> void:
	n = Node3D.new()
	n.position = PAIKKA
	cs._props.add_child(n)
	if loppu != 5:
		(st.g as Node3D).visible = false
	match loppu:
		1: await _putka()
		2: await _paapelin_piha()
		3: await _luksus()
		4: await _kahvipoyta()
		5: await _katu(st, hahmot[0])
		6: await _peli_ilta()
		7: await _kanto()


## Kutsutaan pimeässä kohtauksen lopussa.
func siivoa() -> void:
	cs._cam.environment = null
	for x: Array in _nakyvyys:
		if is_instance_valid(x[0]):
			x[0].visible = x[1]
	_nakyvyys = []


# --- Kamera ja valo ---------------------------------------------------------------------------------------------------

## Kamera pisteestä a (katse ka) pisteeseen b (kb) lavasteen kehyksessä. rajat = päiden pisteet, joiden on pysyttävä otsikon alla.
func _ajo(a: Vector3, ka: Vector3, b: Vector3, kb: Vector3, sek: float, fov: float, rajat: Array, tick := Callable(), kohta := "") -> void:
	cs._cam.fov = fov
	var s := 0.0
	var testattu := kohta == ""
	while true:
		var u := clampf(s / sek, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		cs._cam.global_position = n.to_global(a.lerp(b, e))
		cs._cam.look_at(n.to_global(ka.lerp(kb, e)), Vector3.UP)
		if tick.is_valid():
			tick.call(s)
		if not testattu and u >= 0.6:
			testattu = true
			_kirjaa(kohta, rajat)
			await cs._testikohta(kohta)
		if u >= 1.0:
			break
		await cs.get_tree().process_frame
		s += minf(cs.get_process_delta_time() / maxf(Engine.time_scale, 0.001) * cs.pikakelaus, 0.1)


## Rajauksen tarkistus testille (tarina_muutto): päät ruudulla, otsikon ja jälkikirjoituksen alapuolella.
func _kirjaa(kohta: String, rajat: Array) -> void:
	var koko: Vector2 = cs.get_viewport().get_visible_rect().size
	var ok := not rajat.is_empty()
	var out: Array = []
	for p: Variant in rajat:
		var g: Vector3 = (p as Node3D).to_global((p as Node3D).bone_position("Head")) if p is Node3D else n.to_global(p)
		var q: Vector2 = cs._cam.unproject_position(g) / koko
		out.append(q.snapped(Vector2.ONE * 0.01))
		ok = ok and not cs._cam.is_position_behind(g) and q.x > 0.05 and q.x < 0.95 and q.y > 0.36 and q.y < 0.86
	if cs.tarina_loppu_cast.has("kuvat"):
		cs.tarina_loppu_cast.kuvat[kohta] = {"ok": ok, "paat": out}


func _otsikko(vali := Callable()) -> void:
	if vali.is_valid():
		vali.call()
	cs._fade_to(0.0, 0.7)


## Huoneen oma valo: tasainen hajavalo väreineen, ei taivasta eikä usvaa. Kuori estää pelin auringon.
func _huonevalo(vari: Color, energia: float, tausta := Color(0.01, 0.012, 0.02)) -> void:
	var peli: Node = cs.get_parent()
	var e: Environment = (peli.get("_env") as Environment).duplicate() if peli.get("_env") != null else Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = tausta
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = vari
	e.ambient_light_energy = energia
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = false
	cs._cam.environment = e
	var kuori := B.mesh(n, B.boxm(Vector3(18, 12, 18)), Vector3(0, 2, 0), Color.WHITE)
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	kuori.material_override = m
	kuori.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _lamppu(p: Vector3, vari: Color, energia: float, kanto: float, varjo := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = vari
	l.light_energy = energia
	l.omni_range = kanto
	l.shadow_enabled = varjo
	n.add_child(l)
	return l


func _keila(p: Vector3, kohde: Vector3, vari: Color, energia: float, kulma: float, kanto: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	n.add_child(l)
	l.position = p
	l.look_at(n.to_global(kohde), Vector3.UP if absf((kohde - p).normalized().y) < 0.98 else Vector3.RIGHT)
	l.light_color = vari
	l.light_energy = energia
	l.spot_angle = kulma
	l.spot_range = kanto
	l.shadow_enabled = true
	return l


# --- Huone ------------------------------------------------------------------------------------------------------------

func _pala(koko: Vector3, p: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return Kal._laatikko(n, koko, p, mat, rot)


## Seinä tasossa z, jossa aukko (keskipiste a, koko ak).
func _aukkoseina(lev: float, kork: float, z: float, a: Vector2, ak: Vector2, mat: Material) -> void:
	var x0 := a.x - ak.x / 2.0
	var x1 := a.x + ak.x / 2.0
	var y0 := a.y - ak.y / 2.0
	var y1 := a.y + ak.y / 2.0
	var h := lev / 2.0
	_pala(Vector3(x0 + h, kork, 0.12), Vector3((x0 - h) / 2.0, kork / 2.0, z), mat)
	_pala(Vector3(h - x1, kork, 0.12), Vector3((x1 + h) / 2.0, kork / 2.0, z), mat)
	if y0 > 0.01:
		_pala(Vector3(ak.x, y0, 0.12), Vector3(a.x, y0 / 2.0, z), mat)
	if kork - y1 > 0.01:
		_pala(Vector3(ak.x, kork - y1, 0.12), Vector3(a.x, (y1 + kork) / 2.0, z), mat)


## Huone: lattia, katto, sivuseinät ja ikkunallinen takaseinä. Palauttaa takaseinän sisäpinnan z:n.
func _huone(lev: float, syv: float, kork: float, seina: Material, lattia: Material, ikk := Vector2.ZERO, ikk_koko := Vector2.ZERO) -> float:
	var z := -syv / 2.0
	# Lattia, katto ja takaseinä menevät nurkissa toistensa taakse: pelkkä reunakosketus vuosi valoa ikkunan takaa.
	_pala(Vector3(lev, 0.1, syv + 3.12), Vector3(0, -0.05, 1.44), lattia)
	_pala(Vector3(lev + 0.24, 0.1, syv + 3.12), Vector3(0, kork + 0.05, 1.44), B.mat(Color(0.86, 0.85, 0.8)))
	for sx: float in [-1.0, 1.0]:
		_pala(Vector3(0.12, kork, syv + 3.0), Vector3(sx * (lev / 2.0 + 0.06), kork / 2.0, 1.5), seina)
		_pala(Vector3(0.02, 0.09, syv + 3.0), Vector3(sx * (lev / 2.0 - 0.01), 0.045, 1.5), B.mat(Color(0.9, 0.88, 0.82)))  # jalkalista
	if ikk_koko == Vector2.ZERO:
		_pala(Vector3(lev + 0.24, kork, 0.12), Vector3(0, kork / 2.0, z - 0.06), seina)
	else:
		_aukkoseina(lev + 0.24, kork, z - 0.06, ikk, ikk_koko, seina)
	_pala(Vector3(lev, 0.09, 0.02), Vector3(0, 0.045, z + 0.01), B.mat(Color(0.9, 0.88, 0.82)))
	return z


## Ikkunan puitteet, välipuut, ikkunalauta ja verhot (verho = väri, läpinäkyvä alfa 0 = ei verhoja).
func _ikkuna(z: float, a: Vector2, k: Vector2, ruudut: int, verho := Color(0, 0, 0, 0)) -> void:
	var maali := B.mat(Color(0.93, 0.92, 0.88))
	for sy: float in [-1.0, 1.0]:
		_pala(Vector3(k.x + 0.12, 0.07, 0.1), Vector3(a.x, a.y + sy * k.y / 2.0, z), maali)
	for i in ruudut + 1:
		var reuna := i == 0 or i == ruudut
		_pala(Vector3(0.07 if reuna else 0.045, k.y, 0.08), Vector3(a.x - k.x / 2.0 + k.x * i / ruudut, a.y, z), maali)
	_pala(Vector3(k.x + 0.24, 0.04, 0.26), Vector3(a.x, a.y - k.y / 2.0 - 0.05, z + 0.1), maali)
	if verho.a > 0.0:
		B.tube(n, Vector3(a.x - k.x / 2.0 - 0.45, a.y + k.y / 2.0 + 0.14, z + 0.14), Vector3(a.x + k.x / 2.0 + 0.45, a.y + k.y / 2.0 + 0.14, z + 0.14), 0.014, Color(0.4, 0.27, 0.15))
		for sx: float in [-1.0, 1.0]:
			for i in 7:  # laskokset
				var m := _pala(Vector3(0.075, k.y + 0.55, 0.05), Vector3(a.x + sx * (k.x / 2.0 + 0.34 - i * 0.068), a.y - 0.13, z + 0.13 + 0.022 * (i % 2)), B.mat(verho.darkened(0.12 * (i % 2))))
				m.rotation.y = 0.35 if i % 2 == 0 else -0.35


## Kaupunki ikkunan takana yöllä: taivas, kerrostalot valoineen ja tehtaan piiput.
func _yokaupunki(z: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	var taivas := B.unshaded(Color(0.045, 0.06, 0.13))
	_pala(Vector3(16, 9, 0.05), Vector3(0, 2.5, z - 5.4), taivas)
	_pala(Vector3(16, 1.3, 0.05), Vector3(0, 0.75, z - 5.3), B.unshaded(Color(0.13, 0.1, 0.13)))  # kajo taivaanrannassa
	for i in 14:
		var w := rng.randf_range(0.7, 1.5)
		var h := rng.randf_range(0.9, 2.3)
		var x := -6.5 + i * 1.0
		var zz := z - 3.4 - rng.randf() * 1.4
		_pala(Vector3(w, h, 0.4), Vector3(x, h / 2.0, zz), B.unshaded(Color(0.03, 0.035, 0.06)))
		for ky in int(h / 0.2):
			for kx in int(w / 0.17):
				if rng.randf() < 0.36:
					_pala(Vector3(0.075, 0.09, 0.02), Vector3(x - w / 2.0 + 0.1 + kx * 0.17, 0.12 + ky * 0.2, zz + 0.21),
						B.unshaded(Color(1.0, 0.78, 0.42).lerp(Color(0.75, 0.85, 1.0), rng.randf() * 0.6).darkened(rng.randf() * 0.35)))
	for p: Array in [[1.6, 3.4], [2.1, 3.0]]:
		_pala(Vector3(0.12, p[1], 0.12), Vector3(p[0], p[1] / 2.0, z - 3.2), B.unshaded(Color(0.05, 0.05, 0.08)))
		_pala(Vector3(0.05, 0.05, 0.05), Vector3(p[0], p[1] + 0.03, z - 3.1), B.unshaded(Color(1.0, 0.15, 0.1)))


func _istu(look: Dictionary, kaluste: Node3D, piste: Vector3, lippis := false) -> Node3D:
	var c := Looks.make(n, look)
	if lippis:
		Looks.add_cap(c)
	c.play("Sitting_Idle", 0.0)
	var etu := kaluste.basis * Vector3(0, 0, 1)
	Pose.seat(c, etu, kaluste.transform * piste)
	Pose.feet_to_floor(c, 0.0, etu)
	return c


func _ilme(c: Node3D, ilme: Variant, voima := 1.0) -> void:
	if c.ilmeet != null:
		c.ilmeet.aseta(ilme, voima, true)


func _ruutuja(k: int) -> void:
	for i in k:
		await cs.get_tree().process_frame


func _kuppi(p: Node3D, paikka: Vector3, kahvia := true) -> Node3D:
	var k := Node3D.new()
	k.position = paikka
	p.add_child(k)
	var posliini := Kal.emali(Color(0.95, 0.94, 0.9))
	Kal._osa(k, B.cyl(0.075, 0.05, 0.012, 20), Vector3(0, 0.006, 0), posliini)
	Kal._osa(k, B.cyl(0.04, 0.028, 0.06, 18), Vector3(0, 0.042, 0), posliini)
	Kal._osa(k, B.cyl(0.0405, 0.0395, 0.008, 18), Vector3(0, 0.06, 0), Kal.emali(Color(0.2, 0.32, 0.62)))
	Kal._osa(k, B.cyl(0.036, 0.036, 0.002, 18), Vector3(0, 0.0725 if kahvia else 0.03, 0), B.mat(Color(0.17, 0.09, 0.04)))
	var korva := TorusMesh.new()
	korva.inner_radius = 0.011
	korva.outer_radius = 0.018
	Kal._osa(k, korva, Vector3(0.045, 0.044, 0), posliini, Vector3(90, 0, 0))
	return k


## Höyry kupista: ohut, hidas.
func _hoyry(p: Node3D, paikka: Vector3) -> void:
	var h: CPUParticles3D = cs._soft_particles(Color(1, 1, 1, 0.1), 0.05)
	h.local_coords = true
	h.position = paikka
	h.amount = 8
	h.lifetime = 1.6
	h.preprocess = 1.6
	h.direction = Vector3.UP
	h.spread = 8.0
	h.gravity = Vector3.ZERO
	h.initial_velocity_min = 0.05
	h.initial_velocity_max = 0.1
	h.emitting = true
	p.add_child(h)


# --- 1. Putka ---------------------------------------------------------------------------------------------------------

func _putka() -> void:
	_huonevalo(Color(0.66, 0.7, 0.74), 0.8)
	var yla := B.mat(Color(0.74, 0.74, 0.68))
	var ala := B.mat(Color(0.36, 0.47, 0.42))
	var teras := B.mat(Color(0.3, 0.32, 0.34))
	var z := _huone(2.7, 3.2, 2.7, yla, B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.34, 0.34, 0.33), "color_b": Color(0.44, 0.43, 0.41),
		"scale": 0.8, "fine_scale": 6.0, "bump": 0.1}), Vector2(0.25, 2.12), Vector2(0.86, 0.5))
	# Vihreä öljymaali puoliväliin ja tumma raja.
	_pala(Vector3(2.7, 1.35, 0.012), Vector3(0, 0.675, z + 0.006), ala)
	_pala(Vector3(2.7, 0.03, 0.016), Vector3(0, 1.36, z + 0.008), B.mat(Color(0.2, 0.26, 0.24)))
	for sx: float in [-1.0, 1.0]:
		_pala(Vector3(0.012, 1.35, 3.2), Vector3(sx * 1.344, 0.675, 0), ala)
		_pala(Vector3(0.016, 0.03, 3.2), Vector3(sx * 1.342, 1.36, 0), B.mat(Color(0.2, 0.26, 0.24)))
	# Ikkuna kalteriineen ja aamutaivas takana.
	_pala(Vector3(5, 3, 0.05), Vector3(0.25, 2.4, z - 1.6), B.unshaded(Color(0.86, 0.8, 0.66)))
	for i in 6:
		B.tube(n, Vector3(-0.1 + i * 0.14, 1.86, z - 0.05), Vector3(-0.1 + i * 0.14, 2.38, z - 0.05), 0.012, Color(0.2, 0.21, 0.22))
	for sy: float in [1.87, 2.37]:
		_pala(Vector3(0.94, 0.05, 0.14), Vector3(0.25, sy, z), teras)
	_keila(Vector3(0.95, 3.75, z - 1.45), Vector3(-0.35, 0.0, 0.75), Color(1.0, 0.9, 0.7), 16.0, 28.0, 9.0)
	_lamppu(Vector3(0.9, 2.45, 2.6), Color(1.0, 0.93, 0.8), 0.9, 5.0)  # käytävän lamppu
	# Laveri ikkunan alla: teräsrunko, patja, huopa ja tyyny.
	_pala(Vector3(2.0, 0.05, 0.72), Vector3(-0.3, 0.38, z + 0.4), teras)
	for sx: float in [-1.2, 0.6]:
		_pala(Vector3(0.05, 0.36, 0.66), Vector3(sx, 0.18, z + 0.4), teras)
	_pala(Vector3(1.94, 0.09, 0.68), Vector3(-0.3, 0.45, z + 0.4), Kal.kangas(Color(0.42, 0.5, 0.6), 1, Color(0.85, 0.85, 0.82), Color(0.3, 0.36, 0.45), 0.09, 0.4))
	Sis.osa(n, Sis.pehmuste(Vector3(0.36, 0.085, 0.5), 0.045, 0.02), Vector3(-1.05, 0.537, z + 0.4), Kal.kangas(Color(0.86, 0.85, 0.8)), Vector3(0, 4, 0))
	# Harmaa huopa taiteltuna: kerrosten pyöreät taitteet etureunassa ja vaaleat raidat päällä.
	for i in 4:
		Sis.osa(n, Sis.pehmuste(Vector3(0.42 - 0.012 * (i % 2), 0.024, 0.54 - 0.01 * (i / 2)), 0.0115), Vector3(0.42 + 0.004 * (i % 3), 0.507 + i * 0.0225, z + 0.4),
			Kal.kangas(Color(0.4, 0.39, 0.38).darkened(0.05 * (i % 2))), Vector3(0, 1.5 * (i % 3) - 1.0, 0))
	for k in 2:
		_pala(Vector3(0.022, 0.0015, 0.5), Vector3(0.55 + k * 0.035, 0.5865, z + 0.4), Kal.kangas(Color(0.74, 0.72, 0.66)), Vector3(0, -1.0, 0))
	# Tukkimiehen kirjanpito seinässä, pesuallas ja muki.
	for i in 11:
		var viisi := i % 5 == 4
		_pala(Vector3(0.008, 0.1, 0.004), Vector3(-1.0 + (i / 5) * 0.15 + (i % 5) * 0.024 - (0.055 if viisi else 0.0), 1.62, z + 0.004), B.mat(Color(0.4, 0.4, 0.38)),
			Vector3(0, 0, 62.0 if viisi else 3.0 * sin(i * 2.0)))
	var allas: Node3D = Kal.pesuallas()
	n.add_child(allas)
	allas.position = Vector3(1.32, 0, -0.35)
	allas.rotation.y = -PI / 2.0
	# Käytävän seinä ja ristikko-ovi, joka vedetään kiinni.
	for sx: float in [-1.0, 1.0]:
		_pala(Vector3(2.4, 3.2, 0.16), Vector3(sx * 2.05, 1.6, 1.62), B.mat(Color(0.52, 0.55, 0.52)))
	_pala(Vector3(1.8, 0.7, 0.16), Vector3(0, 2.75, 1.62), B.mat(Color(0.52, 0.55, 0.52)))
	var ovi := Node3D.new()
	n.add_child(ovi)
	ovi.position = Vector3(-1.75, 0, 1.76)
	for i in 14:
		B.tube(ovi, Vector3(-0.85 + i * 0.131, 0.05, 0), Vector3(-0.85 + i * 0.131, 2.38, 0), 0.014, Color(0.17, 0.18, 0.2))
	for y: float in [0.07, 0.72, 1.78, 2.36]:  # poikkipuut pään ylä- ja polvien alapuolella
		B.mesh(ovi, B.boxm(Vector3(1.78, 0.05, 0.035)), Vector3(0, y, 0), Color(0.17, 0.18, 0.2))
	B.mesh(ovi, B.boxm(Vector3(0.16, 0.24, 0.07)), Vector3(0.8, 1.05, 0), Color(0.28, 0.29, 0.31))
	var me := Looks.make(n, Looks.player())
	me.play("Sitting_Idle", 0.0)
	Pose.nojaa_eteen(me, 0.5)
	Pose.seat(me, Vector3(0, 0, 1), Vector3(-0.3, 0.495, z + 0.56))
	Pose.feet_to_floor(me, 0.0, Vector3(0, 0, 1))
	me.set_override("Head", Vector3.RIGHT, -0.1)  # katse lattiassa
	_ilme(me, "surullinen")
	await _ruutuja(3)
	kadet_polville(me, n)
	_otsikko()
	var kiinni := [false]
	# Kameran x laskettu niin, että kasvot ovat koko ajan kahden kalterin välissä (tangot 0,131 m välein tasossa z 1,76).
	await _ajo(Vector3(0.454, 1.5, 3.7), Vector3(-0.1, 1.38, -1.0), Vector3(0.397, 1.45, 3.35), Vector3(-0.12, 1.34, -1.0), SEK, 40.0, [me], func(s: float) -> void:
		var u := clampf((s - 0.7) / 1.1, 0.0, 1.0)
		ovi.position.x = lerpf(-1.75, 0.0, u * u)
		if u >= 1.0 and not kiinni[0]:
			kiinni[0] = true
			Sfx.play("punch", -4.0, 0.55), "loppu_otsikko")


## Kämmenet polvien päälle, sormet polven yli: polvi on lieriö, jonka yläpinta ja etureuna mitataan paistetusta verkosta, ja sormet
## sovitetaan sen ympäri (Ote). Kutsu vasta, kun jalka-IK on ollut voimassa ruudun ajan (kuten Pose.hands_on_thighs).
const POLVI_R := 0.08
static func kadet_polville(ch: Node3D, tila: Node3D) -> void:
	var pts := Pose.limb_points(ch, tila, ["thigh_l", "thigh_r", "calf_l", "calf_r"])
	for lr: String in ["_l", "_r"]:
		var sh: Vector3 = ch.bone_position("upperarm" + lr)
		var polvi: Vector3 = ch.bone_position("calf" + lr)
		var c := tila.to_local(ch.to_global(polvi))
		var fw := (tila.global_basis.inverse() * (ch.global_basis * (polvi - (ch.bone_position("thigh" + lr) as Vector3)))) * Vector3(1, 0, 1)
		fw = fw.normalized()
		var sivu := Vector3.UP.cross(fw)
		var ylin := c.y + 0.07
		var etu := 0.06
		for q in pts:
			var d := q - c
			if absf(d.dot(sivu)) < 0.05:
				if d.dot(fw) > -0.09:
					ylin = maxf(ylin, q.y)
				if d.y > -0.06:
					etu = maxf(etu, d.dot(fw))
		var p := c + fw * (etu - POLVI_R)
		p.y = ylin - POLVI_R
		var inv := ch.global_transform.affine_inverse() * tila.global_transform
		Ote.tartu(ch, lr, POLVI_R + 0.004, inv * p, inv.basis * sivu, inv.basis * Vector3.DOWN, inv.basis * fw, (sh + polvi) / 2.0 + Vector3(signf(sh.x) * 0.12, -0.2, 0.1),
			{"oblique": 0.12, "spread": 0.6})


# --- 2. Paapelin takapiha ja 7. kanto (oikea mökki) --------------------------------------------------------------------

## Mökki ja Neittävän kartta näkyviin kuvan ajaksi (Kajaanissa ne ovat piilossa); siivoa() palauttaa.
func _mokki_esiin() -> Node3D:
	var peli: Node = cs.get_parent()
	var mk: Node3D = peli.mokki
	mk.ensure_built()
	var esiin: Array = [mk]
	var piiloon: Array = [peli.get("kajaani")]
	var mt: Variant = peli.get("mopo_trip")
	if is_instance_valid(mt):
		esiin.append(mt.neittava)
		if mt.world != mt.neittava:
			piiloon.append(mt.world)
	for nd: Variant in mk.santtu_nodes():
		piiloon.append(nd)
	for x: Array in [[esiin, true], [piiloon, false]]:
		for nd: Variant in x[0]:
			if is_instance_valid(nd) and nd is Node3D:
				_nakyvyys.append([nd, (nd as Node3D).visible])
				(nd as Node3D).visible = x[1]
	n.global_transform = mk.global_transform
	return mk


func _maahan(mk: Node3D, x: float, z: float) -> Vector3:
	return Vector3(x, mk.seat_ground(x, z), z)


func _paapelin_piha() -> void:
	var mk := _mokki_esiin()
	var me := Looks.make(n, Looks.player())
	Looks.add_cap(me)
	me.position = _maahan(mk, 1.4, -7.2)
	me.rotation.y = B.yaw_to(Vector3(-0.35, 0, 1.0))  # katse mökkiin päin
	me.play("Idle", 0.0)
	me.set_override("neck_01", Vector3.RIGHT, 0.3)
	_ilme(me, "surullinen")
	var kassi: Node3D = Kal.urheilukassi(Color(0.13, 0.2, 0.48), false)
	n.add_child(kassi)
	kassi.position = _maahan(mk, 0.75, -7.25) + Vector3(0, 0.02, 0)
	kassi.rotation.y = 0.5
	await _ruutuja(3)
	_otsikko()
	# Sama piha ja sama kassi kuin pelin alussa: kamera pihatien puolella, sankari selin ja mökki hänen edessään.
	var h := me.position
	var a := _vapaa_kulma(h, Vector3(1.0, 0, -4.4).normalized(), 3.3, 5.8)
	await _ajo(h + a * 3.3 + Vector3(0, 1.75, 0), h + Vector3(0.05, 1.5, 0), h + a * 5.8 + Vector3(0, 2.6, 0), h + Vector3(0.1, 1.95, 0), SEK, 44.0, [me], Callable(), "loppu_otsikko")


## Vaakasuunta h:sta kameraan, jossa mikään kiinteä ei ole tiellä lähellä eikä kaukana: toive tai sen lähin kierto.
func _vapaa_kulma(h: Vector3, toive: Vector3, lahi: float, kauko: float) -> Vector3:
	for k in 13:
		var d := toive.rotated(Vector3.UP, deg_to_rad(12.0 * ((k + 1) / 2) * (1 if k % 2 else -1)))
		var ok := true
		for e: float in [lahi, (lahi + kauko) / 2.0, kauko]:
			var pos := h + d * e + Vector3(0, lerpf(1.75, 2.6, (e - lahi) / (kauko - lahi)), 0)
			for y: float in [0.6, 1.5]:
				ok = ok and cs._hl_vapaa(n.to_global(pos), n.to_global(h + Vector3(0, y, 0)))
		if ok:
			return d
	return toive


func _kanto() -> void:
	var mk := _mokki_esiin()
	var me := Looks.make(n, Looks.player())
	Looks.add_cap(me)
	me.play("Sitting_Idle", 0.0)
	me.position = mk.santtu_seat()
	var etu: Vector3 = mk.kanto_etu(mk.SANTTU_LOCAL)
	me.rotation.y = B.yaw_to(etu)
	var he := Looks.make(n, cs.HELENA)
	he.play("Sitting_Idle", 0.0)
	he.position = mk.guest_seat()
	he.rotation.y = B.yaw_to(mk.kanto_etu(mk.GUEST_LOCAL))
	for c: Node3D in [me, he]:
		var muki := Node3D.new()
		B.mesh(muki, B.cyl(0.035, 0.035, 0.08, 14), Vector3(0, 0.04, 0), Color(0.95, 0.95, 0.92))
		B.mesh(muki, B.cyl(0.031, 0.031, 0.004, 12), Vector3(0, 0.072, 0), Color(0.2, 0.11, 0.05))
		_hoyry(muki, Vector3(0, 0.09, 0))
		Ote.hold(c, "_r", muki, 0.035, Vector3(0, 0.04, 0), {"pysty": 1.0})
	me.set_override("neck_01", Vector3.UP, -0.4)  # toisiaan kohti
	he.set_override("neck_01", Vector3.UP, 0.35)
	_ilme(me, "hymy")
	_ilme(he, "hymy")
	await _ruutuja(3)
	_otsikko()
	var mid: Vector3 = (me.position + he.position) * 0.5
	_lamppu(mid + etu * 2.4 + Vector3(0, 2.4, 0), Color(1.0, 0.86, 0.66), 0.7, 6.0)  # aamun hajavalo: talo varjostaa kannot
	var sivu := etu.cross(Vector3.UP).normalized()
	await _ajo(mid + etu * 3.0 + sivu * 0.7 + Vector3(0, 1.05, 0), mid + Vector3(0, 1.3, 0), mid + etu * 4.6 - sivu * 0.6 + Vector3(0, 1.5, 0), mid + Vector3(0, 1.5, 0),
		SEK, 42.0, [me, he], Callable(), "loppu_otsikko")


# --- 3. Luksuskämppä --------------------------------------------------------------------------------------------------

func _luksus() -> void:
	_huonevalo(Color(0.46, 0.54, 0.8), 0.34)
	var z := _huone(6.4, 5.0, 2.7, B.mat(Color(0.62, 0.62, 0.66)), Kal.lattia(1, Color(0.36, 0.22, 0.13), Color(0.46, 0.3, 0.18), 0.16), Vector2(0.2, 1.5), Vector2(3.4, 1.7))
	_ikkuna(z, Vector2(0.2, 1.5), Vector2(3.4, 1.7), 3)
	_yokaupunki(z)
	var matto := _pala(Vector3(2.6, 0.02, 1.9), Vector3(0.1, 0.01, 0.0), Kal.kangas(Color(0.82, 0.8, 0.76), 0, Color(0.9, 0.88, 0.84), Color(0.7, 0.68, 0.64), 0.05))
	matto.name = "Matto"
	var tuoli: Node3D = Kal.nojatuoli(Color(0.1, 0.1, 0.12), Color(0.14, 0.11, 0.1), false)
	n.add_child(tuoli)
	tuoli.position = Vector3(0.35, 0.02, -1.0)
	tuoli.rotation.y = -0.25
	var me := _istu(Looks.player(), tuoli, Vector3(0, 0.38, -0.02), true)
	me.set_override("neck_01", Vector3.UP, 0.45)  # katsoo puhelinta
	_ilme(me, "surullinen", 0.8)
	# Lasipöytä etualalla: puhelin, joka ei soi, seteleitä ja viskilasi.
	_pala(Vector3(1.3, 0.025, 0.62), Vector3(-0.55, 0.45, 0.5), Kal.lasi(Color(0.55, 0.7, 0.75), 0.4))
	for q: Array in [[-1.12, 0.25], [0.02, 0.25], [-1.12, 0.75], [0.02, 0.75]]:
		B.tube(n, Vector3(q[0], 0.0, q[1]), Vector3(q[0], 0.44, q[1]), 0.016, Color(0.78, 0.79, 0.82))
	var puh: Node3D = Kal.puhelin(Color(0.12, 0.12, 0.13))
	n.add_child(puh)
	puh.position = Vector3(-0.8, 0.463, 0.5)
	puh.rotation.y = 0.35
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 16:  # setelinippuja
		_pala(Vector3(0.14, 0.012, 0.066), Vector3(-0.3 + (i % 2) * 0.17, 0.47 + (i / 2) * 0.012, 0.42), B.mat(Color(0.5, 0.62, 0.5).lerp(Color(0.62, 0.55, 0.4), rng.randf())), Vector3(0, rng.randf_range(-7, 7), 0))
	Kal._osa(n, B.cyl(0.036, 0.032, 0.09, 14), Vector3(-0.08, 0.51, 0.64), Kal.lasi(Color(0.9, 0.9, 0.95), 0.3))
	Kal._osa(n, B.cyl(0.031, 0.03, 0.03, 14), Vector3(-0.08, 0.483, 0.64), Kal.lasi(Color(0.8, 0.45, 0.1), 0.8))
	_lamppu(Vector3(-1.1, 1.7, 0.7), Color(1.0, 0.74, 0.46), 0.75, 3.4)  # jalkalampun kajo sankariin
	# Iso televisio ja avaamattomat muuttolaatikot.
	_pala(Vector3(1.0, 0.45, 0.5), Vector3(2.45, 0.225, -0.9), Kal.emali(Color(0.07, 0.07, 0.08)), Vector3(0, -58, 0))
	_pala(Vector3(0.95, 0.72, 0.52), Vector3(2.45, 0.81, -0.9), Kal.emali(Color(0.09, 0.09, 0.1)), Vector3(0, -58, 0))
	var ruutu := _pala(Vector3(0.78, 0.56, 0.02), Vector3(2.23, 0.83, -0.76), Kal.hehku(Color(0.45, 0.6, 0.95), 1.6), Vector3(0, -58, 0))
	ruutu.name = "Ruutu"
	var kuvat := [_pelikuva(0, true), _pelikuva(1, true)]  # pelaa yksin omaa peliään: hahmoja on ruudulla vain yksi
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_texture = kuvat[0]
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var pinta := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(0.76, 0.54)
	pinta.mesh = pq
	pinta.material_override = pm
	pinta.position = Vector3(0, 0, 0.012)
	ruutu.add_child(pinta)
	var tv := _lamppu(Vector3(1.75, 1.0, -0.4), Color(0.5, 0.65, 1.0), 1.4, 4.0)
	for i in 3:
		var b: Node3D = Props.muuttolaatikko([Vector3(0.6, 0.42, 0.42), Vector3(0.5, 0.38, 0.38), Vector3(0.55, 0.4, 0.42)][i])
		n.add_child(b)
		b.position = [Vector3(-2.5, 0.21, -1.8), Vector3(-2.48, 0.61, -1.82), Vector3(-1.85, 0.2, -2.0)][i]
		b.rotation.y = [0.1, -0.2, 0.4][i]
	_lamppu(Vector3(-2.4, 1.75, -0.2), Color(1.0, 0.72, 0.4), 1.1, 3.6, true)  # jalkalamppu nurkassa
	B.tube(n, Vector3(-2.7, 0.0, -0.3), Vector3(-2.7, 1.6, -0.3), 0.014, Color(0.7, 0.6, 0.35))
	Kal._osa(n, B.cyl(0.12, 0.2, 0.26, 18), Vector3(-2.7, 1.7, -0.3), Kal.hehku(Color(1.0, 0.75, 0.42), 1.3))
	await _ruutuja(3)
	Pose.hands_on_thighs(me, n)
	_otsikko()
	await _ajo(Vector3(-1.45, 1.3, 2.3), Vector3(-0.2, 1.05, -0.4), Vector3(-1.85, 1.75, 3.5), Vector3(0.05, 1.28, -0.8), SEK, 46.0, [me], func(s: float) -> void:
		pm.albedo_texture = kuvat[int(s * 3.0) % 2]
		tv.light_energy = 1.2 + 0.25 * sin(s * 13.0) * sin(s * 5.3), "loppu_otsikko")


# --- 4. Kahvipöytä ----------------------------------------------------------------------------------------------------

func _kahvipoyta() -> void:
	_huonevalo(Color(0.92, 0.9, 0.88), 0.85)
	var z := _huone(4.6, 4.0, 2.6, Kal.tapetti(Color(0.86, 0.8, 0.62), Color(0.72, 0.55, 0.32), Color(0.5, 0.56, 0.4), 1, 0.26), Kal.lattia(0, Color(0.72, 0.66, 0.52), Color(0.56, 0.44, 0.32), 0.3),
		Vector2(-0.1, 1.5), Vector2(1.5, 1.1))
	_ikkuna(z, Vector2(-0.1, 1.5), Vector2(1.5, 1.1), 2, Color(0.78, 0.35, 0.22))
	_pala(Vector3(9, 5, 0.05), Vector3(0, 2.4, z - 3.0), B.unshaded(Color(0.72, 0.8, 0.9)))
	for i in 5:  # naapuritalo ikkunan takana
		_pala(Vector3(0.36, 0.5, 0.03), Vector3(-1.8 + i * 0.9, 1.75, z - 2.35), B.unshaded(Color(0.24, 0.3, 0.38)))
	_pala(Vector3(6, 2.7, 0.05), Vector3(0, 1.1, z - 2.4), B.unshaded(Color(0.78, 0.74, 0.64)))
	_keila(Vector3(-1.4, 3.6, z - 2.0), Vector3(0.4, 0.5, 0.4), Color(1.0, 0.94, 0.8), 14.0, 32.0, 9.0)
	var p: Node3D = Kal.poyta(Vector2(1.2, 0.78), 1, Color(0.6, 0.42, 0.25), false)
	n.add_child(p)
	p.position = Vector3(0, 0, 0)
	var py: float = p.get_meta("pinta_y")
	var t1: Node3D = Kal.tuoli(Color(0.6, 0.42, 0.25), false)
	var t2: Node3D = Kal.tuoli(Color(0.6, 0.42, 0.25), false)
	var t3: Node3D = Kal.tuoli(Color(0.6, 0.42, 0.25), false)
	for x: Array in [[t1, Vector3(-0.36, 0, -0.68), 0.0], [t2, Vector3(0.36, 0, -0.68), 0.0], [t3, Vector3(0.95, 0, 0.95), PI + 0.75]]:
		n.add_child(x[0])
		x[0].position = x[1]
		x[0].rotation.y = x[2]
	var me := _istu(Looks.player(), t1, Vector3(0, 0.45, 0.0), true)
	var he := _istu(cs.HELENA, t2, Vector3(0, 0.45, 0.0))
	me.set_override("neck_01", Vector3.RIGHT, 0.3)
	he.set_override("neck_01", Vector3.UP, 0.5)  # katsoo sankaria
	_ilme(me, "surullinen", 0.7)
	_ilme(he, "epaluulo")
	_kuppi(p, Vector3(-0.36, py, -0.12))
	_kuppi(p, Vector3(0.36, py, -0.12))
	var santun := _kuppi(p, Vector3(0.28, py, 0.24))
	_hoyry(santun, Vector3(0, 0.08, 0))
	Kal._osa(p, B.cyl(0.13, 0.12, 0.014, 22), Vector3(-0.08, py + 0.007, 0.1), Kal.emali(Color(0.95, 0.94, 0.9)))
	for i in 5:  # pullat
		var pulla := Kal._osa(p, B.sphere(0.04, 12), Vector3(-0.08 + cos(i * 1.256) * 0.066, py + 0.034, 0.1 + sin(i * 1.256) * 0.066), B.mat(Color(0.72, 0.46, 0.2)))
		pulla.scale.y = 0.7
	var keitin: Node3D = Kal.kahvinkeitin()
	_pala(Vector3(1.5, 0.86, 0.5), Vector3(1.55, 0.43, z + 0.27), B.mat(Color(0.86, 0.83, 0.74)))
	for i in 3:  # kaapin ovet ja vetimet
		_pala(Vector3(0.46, 0.74, 0.02), Vector3(1.05 + i * 0.5, 0.45, z + 0.53), B.mat(Color(0.93, 0.9, 0.82)))
		_pala(Vector3(0.1, 0.018, 0.02), Vector3(1.05 + i * 0.5, 0.74, z + 0.55), B.mat(Color(0.35, 0.34, 0.32)))
	_pala(Vector3(1.54, 0.04, 0.54), Vector3(1.55, 0.88, z + 0.28), B.mat(Color(0.5, 0.5, 0.48)))
	n.add_child(keitin)
	keitin.position = Vector3(1.25, 0.9, z + 0.28)
	# Torin tavaraa ilman kuitteja: laatikoita ja autoradioita seinän vieressä.
	for i in 4:
		var b: Node3D = Props.muuttolaatikko(Vector3(0.52, 0.36, 0.4))
		n.add_child(b)
		b.position = Vector3(-1.85 + (0.05 if i % 2 else 0.0), 0.18 + (i % 3) * 0.36, -1.35 + (0.62 if i == 3 else 0.0))
		b.rotation.y = 1.4 + i * 0.13
	for i in 5:
		var r := Vector3(-1.72, 0.38 + i * 0.062, -0.72)
		_pala(Vector3(0.18, 0.055, 0.2), r, Kal.emali(Color(0.09, 0.09, 0.1)), Vector3(0, 80 + i * 6, 0))
		_pala(Vector3(0.012, 0.03, 0.12), r + Vector3(0.095, 0.0, 0.0), Kal.hehku(Color(0.3, 0.9, 0.5), 0.6), Vector3(0, i * 6 - 10, 0))
	await _ruutuja(3)
	Pose.hands_on_thighs(me, n, true)
	Pose.hands_on_thighs(he, n, true)
	_otsikko()
	await _ajo(Vector3(1.35, 1.35, 2.3), Vector3(0.05, 1.24, -0.4), Vector3(1.75, 1.55, 2.75), Vector3(0.1, 1.3, -0.4), SEK, 42.0, [me, he], Callable(), "loppu_otsikko")


# --- 5. Helena kadulla ------------------------------------------------------------------------------------------------

## Sama katu kuin ovikohtauksessa: Helena kävelee ohi, kääntää katseen ja hymyilee. st:n kehys: -Z = ovelta kadulle.
func _katu(st: Dictionary, me: Node3D) -> void:
	n.global_transform = (st.g as Node3D).global_transform
	var he: Node3D = Looks.make(st.g, cs.HELENA)
	he.play("Walk", 0.0, 0.65)
	me.play("Idle", 0.0)
	_ilme(me, "yllattynyt", 0.4)
	_otsikko()
	# Kamerasta katsoen Helena on koko ajan sankarin pään oikealla puolella (24° -> 54°, pää 15–24°) ja kuvassa loppuun asti.
	var alku := Vector3(-3.6, 0, -3.1)
	var paassa: Vector3 = me.position + Vector3(0, 1.55, 0)
	await _ajo(paassa + Vector3(1.75, 0.12, 0.62), paassa + Vector3(-1.3, 0.1, -1.0), paassa + Vector3(1.55, 0.1, 0.5), paassa + Vector3(-0.9, 0.18, -1.0), SEK, 44.0, [me], func(s: float) -> void:
		var p := alku + Vector3(s * 3.7 / SEK, 0, 0)
		he.position = st.on_ground.call(p)
		he.rotation.y = B.yaw_to(Vector3(1, 0, 0))
		var kohti: Vector3 = me.position - he.position
		var kulma := clampf(atan2(kohti.z, kohti.x), -1.0, 1.0)
		var w := smoothstep(0.8, 1.9, s)
		he.set_override("neck_01", Vector3.UP, -kulma * 0.5 * w)
		he.set_override("Head", Vector3.UP, -kulma * 0.45 * w)
		if he.ilmeet != null:
			he.ilmeet.aseta("hymy", w)
		var oma := B.yaw_to(he.position - me.position)
		me.rotation.y = lerp_angle(me.rotation.y, oma, 0.06)
		if s > 3.0 and me.ilmeet != null:
			me.ilmeet.aseta("hymy", 0.8), "loppu_otsikko")


# --- 6. Peli-ilta -----------------------------------------------------------------------------------------------------

func _peli_ilta() -> void:
	_huonevalo(Color(0.8, 0.68, 0.6), 0.42)
	var z := _huone(5.2, 4.4, 2.6, Kal.tapetti(Color(0.62, 0.68, 0.6), Color(0.45, 0.55, 0.46), Color(0.78, 0.72, 0.5), 2, 0.3), Kal.lattia(1, Color(0.55, 0.37, 0.2), Color(0.66, 0.46, 0.27), 0.14),
		Vector2(1.0, 1.5), Vector2(1.3, 1.1))
	_ikkuna(z, Vector2(1.0, 1.5), Vector2(1.3, 1.1), 2, Color(0.25, 0.36, 0.55))
	_yokaupunki(z)
	var matto: Node3D = Kal.rasymatto(Vector2(2.4, 1.5))
	n.add_child(matto)
	matto.position = Vector3(0, 0.005, -0.5)
	var jul: Node3D = Kal.juliste("NORMIPÄIVÄ", Color(0.95, 0.75, 0.3), Color.WHITE, 2)
	n.add_child(jul)
	jul.position = Vector3(-0.75, 1.62, z + 0.02)
	var mummon: Node3D = Props.nojatuoli()
	n.add_child(mummon)
	mummon.position = Vector3(-1.85, 0, -1.35)
	mummon.rotation.y = 0.75
	var kukka: Node3D = Kal.kasvi(true)
	n.add_child(kukka)
	kukka.position = Vector3(1.0, 0.93, z + 0.1)
	for i in 2:
		var b: Node3D = Props.muuttolaatikko(Vector3(0.55, 0.4, 0.42))
		n.add_child(b)
		b.position = Vector3(2.2, 0.2 + i * 0.4, -1.4)
		b.rotation.y = 1.3 + i * 0.2
	var lampun: Node3D = Kal.seinalamppu()
	n.add_child(lampun)
	lampun.position = Vector3(-1.75, 1.75, z + 0.02)
	_lamppu(Vector3(-1.6, 1.8, z + 0.6), Color(1.0, 0.72, 0.42), 1.6, 4.2, true)
	# Pöytä, tietokone selkä kameraan, näppäimistö, peliohjain ja kahvikupit.
	var p: Node3D = Kal.poyta(Vector2(1.5, 0.7), 0, Color(0.5, 0.33, 0.19), false)
	n.add_child(p)
	p.position = Vector3(0, 0, 0.55)
	var py: float = p.get_meta("pinta_y")
	var beige := Kal.emali(Color(0.8, 0.77, 0.66))
	var kone := Node3D.new()
	p.add_child(kone)
	kone.position = Vector3(0, py, 0.1)
	Kal._laatikko(kone, Vector3(0.44, 0.1, 0.36), Vector3(0, 0.05, 0), beige)
	Kal._laatikko(kone, Vector3(0.4, 0.34, 0.16), Vector3(0, 0.29, -0.1), beige)
	Kal._laatikko(kone, Vector3(0.3, 0.26, 0.2), Vector3(0, 0.28, 0.07), beige)
	for i in 6:  # jäähdytysraot takana
		Kal._laatikko(kone, Vector3(0.2, 0.008, 0.004), Vector3(0, 0.22 + i * 0.024, 0.172), B.mat(Color(0.3, 0.29, 0.26)))
	Kal.putkiketju(kone, [Vector3(0.1, 0.06, 0.18), Vector3(0.2, 0.01, 0.24), Vector3(0.45, 0.01, 0.2)], 0.006, B.mat(Color(0.1, 0.1, 0.1)))
	var ruutu := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.25)
	ruutu.mesh = qm
	ruutu.position = Vector3(0, 0.295, -0.182)
	ruutu.rotation.y = PI
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_texture = _pelikuva(0)
	rm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ruutu.material_override = rm
	kone.add_child(ruutu)
	Kal._laatikko(p, Vector3(0.42, 0.025, 0.15), Vector3(0, py + 0.0125, -0.2), beige)
	for i in 4:
		Kal._laatikko(p, Vector3(0.38, 0.008, 0.024), Vector3(0, py + 0.029, -0.155 - i * 0.03), B.mat(Color(0.62, 0.6, 0.52)))
	_kuppi(p, Vector3(-0.52, py, -0.1))
	_hoyry(_kuppi(p, Vector3(0.55, py, -0.05)), Vector3(0, 0.08, 0))
	var kajo := _lamppu(Vector3(0, py + 0.32, 0.12), Color(0.6, 0.8, 1.0), 0.45, 2.2)
	var t1: Node3D = Kal.tuoli(Color(0.5, 0.33, 0.19), false)
	var t2: Node3D = Kal.tuoli(Color(0.5, 0.33, 0.19), false)
	for x: Array in [[t1, -0.34], [t2, 0.34]]:
		n.add_child(x[0])
		x[0].position = Vector3(x[1], 0, -0.42)
	var me := _istu(Looks.player(), t1, Vector3(0, 0.45, 0.0))  # sisällä ilman lippistä: silmät näkyvät
	var he := _istu(cs.HELENA, t2, Vector3(0, 0.45, 0.0))
	me.set_override("neck_01", Vector3.UP, 0.25)
	he.set_override("neck_01", Vector3.UP, -0.2)
	_ilme(me, "hymy")
	_ilme(he, "hymy")
	await _ruutuja(3)
	Pose.hands_on_thighs(me, n)
	Pose.hands_on_thighs(he, n)
	# Ensin ruutu heidän välistään: pelissä on mökki, sankari ja Helena.
	var kuvat := [rm.albedo_texture, _pelikuva(1)]
	var elo := func(s: float) -> void:
		rm.albedo_texture = kuvat[int(s * 3.0) % 2]
		kajo.light_energy = 0.45 + 0.08 * sin(s * 9.0)
	_otsikko()
	await _ajo(Vector3(0.02, 1.36, -0.72), Vector3(0, 1.1, 0.5), Vector3(0.0, 1.28, -0.42), Vector3(0, 1.06, 0.5), 2.4, 46.0, [], elo)
	await _ajo(Vector3(0.75, 1.95, 2.0), Vector3(0, 1.22, -0.3), Vector3(1.1, 2.05, 2.55), Vector3(-0.02, 1.3, -0.4), SEK, 38.0, [me, he], elo, "loppu_otsikko")


## Sankarin oma peli ruudulla (64 x 50 pikseliä): iltataivas, mökki, järvi, sankari ja Helena (yksin: vain sankari). vaihe = askel.
func _pelikuva(vaihe: int, yksin := false) -> ImageTexture:
	var im := Image.create(64, 50, false, Image.FORMAT_RGB8)
	var r := func(x: int, y: int, w: int, h: int, c: Color) -> void: im.fill_rect(Rect2i(x, y, w, h), c)
	for y in 26:
		r.call(0, y, 64, 1, Color(0.2, 0.25, 0.55).lerp(Color(0.98, 0.6, 0.35), y / 26.0))
	r.call(46, 14, 8, 8, Color(1.0, 0.86, 0.4))  # aurinko
	r.call(0, 24, 64, 4, Color(0.1, 0.24, 0.2))  # metsä
	for i in 11:
		r.call(i * 6, 20 + (i * 7) % 4, 3, 6, Color(0.1, 0.24, 0.2))
	r.call(0, 28, 64, 6, Color(0.3, 0.5, 0.75))  # järvi
	r.call(0, 34, 64, 16, Color(0.3, 0.56, 0.22))
	r.call(5, 21, 18, 13, Color(0.6, 0.18, 0.14))  # mökki
	for i in 5:
		r.call(4 + i, 20 - i, 20 - 2 * i, 1, Color(0.2, 0.18, 0.18))
	r.call(9, 25, 5, 5, Color(1.0, 0.9, 0.5))
	r.call(17, 26, 4, 8, Color(0.35, 0.2, 0.12))
	for h: Array in [[31, Color(0.15, 0.35, 0.9), Color(0.1, 0.12, 0.4), Color(0.08, 0.08, 0.1)], [41, Color(0.95, 0.95, 0.95), Color(0.88, 0.1, 0.12), Color(0.3, 0.16, 0.08)]]:
		var x: int = h[0]
		if yksin and x > 40:
			break
		r.call(x, 28, 4, 2, h[3])
		r.call(x, 30, 4, 3, Color(0.95, 0.75, 0.6))
		r.call(x - 1, 33, 6, 5, h[1])
		r.call(x, 38, 4, 2, h[2])
		r.call(x + (0 if vaihe == 0 else 1), 40, 1, 3, h[2] if x < 40 else Color(0.95, 0.75, 0.6))
		r.call(x + (3 if vaihe == 0 else 2), 40, 1, 3, h[2] if x < 40 else Color(0.95, 0.75, 0.6))
	if not yksin:
		r.call(37, 25 - vaihe, 3, 2, Color(0.95, 0.2, 0.3))  # sydän
		r.call(38, 27 - vaihe, 1, 1, Color(0.95, 0.2, 0.3))
	r.call(2, 45, 60, 1, Color(0.95, 0.85, 0.4))  # tilarivi
	r.call(3, 47, 22, 2, Color(0.9, 0.25, 0.2))
	r.call(40, 47, 14, 2, Color(0.95, 0.85, 0.4))
	return ImageTexture.create_from_image(im)
