extends RefCounted
## Vaalan tuparien välikohtaukset (rikos/porukka_tuparit.gd, docs/tarinarunko.md "Laavun porukka", osa B), cutscene.gd:n kameralla
## ja apufunktioilla (cs):
##   ovella     Joni tulee mopon kyydissä, ja Esa on jo kämpän ovella: "Oikasin suon yli."
##   siitari    kolme tuoppia pöydässä: Esa ei laula. Kolmannen jälkeen Esa kävelee lavalle sanomatta mitään
##   tiilla     Siitarin kynnysmatto: Jonin hohtava pallo ja torin lippu 250 metrin päässä
##   vieraspeli torin griini: Roivainen odottaa partioauton vieressä, puttaa itse ja ei ole nähnyt mitään
##   aamu       Joni nukkuu lattialla, Esa pihalla ("Sisällä on liian kuuma"), sarvet seinällä ja lamppu nurkassa
## Kehys (st.g): origo ja -Z = "eteen" annetaan joka kohtauksessa. Testikohdat: "tupa_ovi", "tupa_poyta1..3", "tupa_nousee",
## "tupa_tii", "tupa_roivainen", "tupa_putti", "tupa_reika", "tupa_aamu", "tupa_sarvet", "tupa_ulkona".

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Liiketyyli := preload("res://scripts/liiketyyli.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Leiri := preload("res://scripts/laavu_porukka.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")
const Lyonti := preload("res://scripts/golf_lyonti.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const NIMET := {"joni": "Joni", "esa": "Esa", "pelaaja": "Sinä", "roivainen": "Roivainen"}
const TUOPPI_R := 0.037
const POYTA := Vector3(0.6, 0.775, -0.2)  # siitari_interior.gd _build_tables: vapaa pyöreä pöytä
const ISTUIN := 0.48

var cs: Node  # cutscene.gd
var hahmot := {}
var _st: Dictionary
var peite := Callable()  # musta peite pois, kun kohtaus on itse mustassa (rikos/porukka_tuparit.gd _peita)


func _init(cutscene: Node) -> void:
	cs = cutscene


func _alku() -> void:
	cs._begin()
	if peite.is_valid():
		cs._fade.color.a = 1.0
		await cs.get_tree().process_frame
		peite.call()
	else:
		await cs._fade_to(1.0, 0.5)
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	cs._cam.current = true


func _lava(at: Vector3, eteen: Vector3, maa: Callable) -> void:
	hahmot = {}
	_st = cs._farm_stage(at, eteen, maa)


func _look(id: String) -> Dictionary:
	match id:
		"joni":
			return Looks.JONI
		"esa":
			return Looks.ESA
		"roivainen":
			return Ratsia.COP
	return Looks.player()


func _hahmo(id: String, at: Vector3, katse: Vector3, look := {}) -> Node3D:
	var c: Node3D = Ratsia.konstaapeli(_st.g) if id == "roivainen" else Looks.make(_st.g, _look(id) if look.is_empty() else look)
	if id == "pelaaja":
		Looks.add_cap(c)
	c.position = _st.on_ground.call(at)
	cs._face(c, katse)
	c.play("Idle", 0.0)
	Liiketyyli.rento(c)
	hahmot[id] = c
	return c


func _puhu(id: String, teksti: String, up := 2.0, kohta := "") -> void:
	var c: Node3D = hahmot[id]
	cs._farm_say(_st, c, NIMET[id], teksti, up)
	_kupla_ruutuun()
	var seisoo: bool = c.current() == "Idle" and not c.has_meta("kadessa")  # esine kämmenellä: ei puhe-eleitä
	if seisoo:
		c.play("Idle_Talking", 0.2)
	if kohta != "":
		await cs._testikohta(kohta)
	await cs._say_wait(teksti, maxf(1.9, 0.9 + teksti.length() * 0.055), "pelaaja" if id == "pelaaja" else "muu")
	if seisoo:
		c.play("Idle", 0.2)
	cs._farm_say(_st, c, "", "")


## Kupla kuva-alalle, jos puhujan pää on kuvan reunassa tai yläpuolella (mustat palkit vievät ylhäältä ja alhaalta 11 %).
func _kupla_ruutuun() -> void:
	var b: Label3D = _st.bubble
	var cam: Camera3D = cs._cam
	if cam.is_position_behind(b.position):
		return
	var koko: Vector2 = cam.get_viewport().get_visible_rect().size
	var p := cam.unproject_position(b.position) / koko
	var fontti: Font = b.font if b.font != null else ThemeDB.fallback_font
	var kork := fontti.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_CENTER, b.width, b.font_size).y * b.pixel_size
	kork *= cam.get_camera_projection().y.y / 2.0  # vakiokokoinen kupla (fixed_size): korkeus osuutena kuvasta, kasvaa ylöspäin
	var q := Vector2(clampf(p.x, 0.24, 0.76), clampf(p.y, clampf(0.14 + kork, 0.21, 0.6), 0.86))
	if not q.is_equal_approx(p):
		b.position = cam.project_position(q * koko, maxf(0.5, -cam.to_local(b.position).z))


## Teksti kuvan kohtaan (0–1): puhuja ei näy kuvassa tai kuvassa on esine.
func _kerro(id: String, teksti: String, kohta: Vector2, testi := "") -> void:
	var cam: Camera3D = cs._cam
	_st.bubble.position = cam.project_position(kohta * cam.get_viewport().get_visible_rect().size, 1.5)
	_st.bubble.text = "%s: %s" % [NIMET[id], teksti]
	if testi != "":
		await cs._testikohta(testi)
	await cs._say_wait(teksti, maxf(1.9, 0.9 + teksti.length() * 0.055), "pelaaja" if id == "pelaaja" else "muu")
	_st.bubble.text = ""


## Katto kohtauksen ajaksi: sisätilat ovat katottomia (pelin kamera katsoo ylhäältä). Ei varjosta, joten valo pysyy samana.
func _katto(kesk: Vector3, koko: Vector2, vari: Color, palkit := 0) -> void:
	var g: Node3D = _st.g
	var k := B.mesh(g, B.boxm(Vector3(koko.x, 0.04, koko.y)), kesk + Vector3(0, 0.02, 0), vari)
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in palkit:
		var x := lerpf(-0.5, 0.5, (i + 0.5) / palkit) * koko.x
		var p := B.mesh(g, B.boxm(Vector3(0.16, 0.2, koko.y)), kesk + Vector3(x, -0.1, 0), vari.darkened(0.3))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _kamera(cam: Vector3, katse: Vector3, fov := 44.0) -> void:
	cs._cam.fov = fov
	cs._cam.global_position = _st.tg.call(cam)
	cs._cam.look_at(_st.tg.call(katse), Vector3.UP)


## Ensimmäinen kamera, josta kaikki kohteet näkyvät (säde kameralta kohteeseen ei osu taloon, aitaan tai puuhun). Kohteet ja
## kandidaatit kohtauksen kehyksessä; kandidaatin korkeus on maasta.
func _vapaa_kamera(kandidaatit: Array, katse: Vector3, kohteet: Array, fov := 44.0) -> int:
	var tila: PhysicsDirectSpaceState3D = (_st.g as Node3D).get_world_3d().direct_space_state
	var paras := 0
	var paras_n := -1
	for i in kandidaatit.size():
		var k: Vector3 = kandidaatit[i]
		var maa: Vector3 = _st.on_ground.call(Vector3(k.x, 0, k.z))
		var p: Vector3 = _st.tg.call(Vector3(k.x, maa.y + k.y, k.z))
		var n := 0
		for q: Vector3 in kohteet:
			var s := PhysicsRayQueryParameters3D.create(p, _st.tg.call(q))
			s.hit_from_inside = true
			n += 1 if tila.intersect_ray(s).is_empty() else 0
		if n > paras_n:
			paras_n = n
			paras = i
		if n == kohteet.size():
			break
	var v: Vector3 = kandidaatit[paras]
	_kamera(Vector3(v.x, (_st.on_ground.call(Vector3(v.x, 0, v.z)) as Vector3).y + v.y, v.z), katse, fov)
	return paras


func _loppu(done: Callable) -> void:
	_st.bubble.queue_free()
	await cs._end(done)


func _ruudut(n: int) -> void:
	for i in n:
		await cs.get_tree().process_frame


# --- 1. Kämpän ovella -------------------------------------------------------------------------------------------------

const OVELLA := [["joni", "Perillä! Esa on varmaan vasta Neittävän tienhaarassa."], ["esa", "Te kestitte."], ["joni", "Esa?! Sää jäit laavulle!"],
	["esa", "Oikasin suon yli."], ["pelaaja", "Me tultiin mopolla. Kovaa."], ["esa", "Tie kiertää."], ["joni", "Onko siellä jääkaappi?"]]


## ovi = kämpän oven paikka maailmassa, ulos = suunta ovesta pihalle, maa = maan korkeus (maailma). Joni tuli mopon kyydissä, ja
## Esa seisoo jo ovella kuksa kädessä.
func ovella(ovi: Vector3, ulos: Vector3, maa: Callable, done: Callable) -> void:
	await _alku()
	_lava(ovi, ulos, maa)
	_hahmo("esa", Vector3(1.05, 0, -0.62), Vector3(0.2, 0, -4.0))
	_hahmo("joni", Vector3(-0.35, 0, -2.5), Vector3(0.9, 0, -0.6))
	_hahmo("pelaaja", Vector3(0.75, 0, -2.75), Vector3(0.9, 0, -0.6))
	cs._face(hahmot.joni, Vector3(0.9, 0, -2.75))  # puhuu sankarille, ei ole vielä huomannut Esaa
	Ote.hold(hahmot.esa, "_l", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	var paat := [hahmot.esa.position + Vector3(0, 1.6, 0), hahmot.joni.position + Vector3(0, 1.6, 0), hahmot.pelaaja.position + Vector3(0, 1.6, 0)]
	_vapaa_kamera([Vector3(-3.6, 1.75, -3.6), Vector3(4.2, 1.75, -3.9), Vector3(-2.6, 1.8, -5.6), Vector3(3.0, 1.8, -6.0), Vector3(0.4, 1.9, -7.2)],
		Vector3(0.45, 1.15, -1.6), paat, 46.0)
	cs._fade_to(0.0, 0.5)
	for i in OVELLA.size():
		if i == 2:
			cs._face(hahmot.joni, hahmot.esa.position)
			Sfx.play("isku", -14.0)
		await _puhu(OVELLA[i][0], OVELLA[i][1], 2.0, "tupa_ovi" if i == 3 else "")
	await _loppu(done)


# --- 2. Siitarin pöytä ------------------------------------------------------------------------------------------------

const PAIKAT := {  # tuolit pyöreän pöydän ympärillä: [istuimen keskikohta, katse, oikean käden tuoppi pöydällä]
	"esa": [Vector3(0.6, 0, -1.12), Vector3(0, 0, 1)],
	"joni": [Vector3(-0.32, 0, -0.12), Vector3(1, 0, 0)],
	"pelaaja": [Vector3(1.52, 0, -0.12), Vector3(-1, 0, 0)],
}

const ESA_LAHI := [Vector3(1.0, 1.27, 0.06), Vector3(0.6, 1.14, -1.12)]  # sankarin puolelta pöydän yli: tuoppi ja kasvot kuvassa

var _tuopit := {}
var _sip := {}
const PAA_NOJA := 0.2 * 0.9  # pose.gd nojaa_eteen(0.2): pään vastakallistus
var _kaanto := {}  # pään kääntö sivulle (rad), _kaanny


static func tuoppi() -> Node3D:
	var n := Node3D.new()
	var lasi := StandardMaterial3D.new()
	lasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lasi.albedo_color = Color(0.86, 0.92, 0.95, 0.13)
	lasi.roughness = 0.05
	lasi.metallic_specular = 0.9
	var k := B.mesh(n, B.cyl(TUOPPI_R, 0.031, 0.165, 24), Vector3(0, 0.0835, 0), Color.WHITE)
	k.material_override = lasi
	var pohja := B.mesh(n, B.cyl(0.0305, 0.0305, 0.012, 24), Vector3(0, 0.007, 0), Color.WHITE)
	pohja.material_override = lasi
	var olut := StandardMaterial3D.new()
	olut.albedo_color = Color(0.86, 0.55, 0.05)
	olut.roughness = 0.2
	olut.emission_enabled = true
	olut.emission = Color(0.9, 0.55, 0.02)
	olut.emission_energy_multiplier = 0.35
	var o := B.mesh(n, B.cyl(0.0335, 0.0288, 0.118, 24), Vector3(0, 0.072, 0), Color.WHITE)
	o.material_override = olut
	o.name = "Olut"
	var v := B.mesh(n, B.cyl(0.0348, 0.0335, 0.018, 24), Vector3(0, 0.14, 0), Color(0.98, 0.96, 0.9))
	v.name = "Vaahto"
	return n


## Pinta tuopissa: 1 = täysi, 0 = tyhjä (pohjalla vaahtorengas).
static func taytto(n: Node3D, k: float) -> void:
	var o: Node3D = n.get_node("Olut")
	var v: Node3D = n.get_node("Vaahto")
	var h := maxf(0.02, 0.118 * k)
	o.scale.y = h / 0.118
	o.position.y = 0.013 + h * 0.5
	v.position.y = 0.013 + h + 0.007
	v.scale = Vector3(1, 0.8 if k > 0.1 else 0.12, 1) * Vector3(0.9 + 0.1 * k, 1, 0.9 + 0.1 * k)
	o.visible = k > 0.03


func _tuoli(at: Vector3) -> void:  # sama tuoli kuin salin muut (siitari_interior.gd _build_tables)
	var g: Node3D = _st.g
	B.mesh(g, B.boxm(Vector3(0.45, 0.06, 0.45)), at + Vector3(0, 0.45, 0), Color(0.35, 0.2, 0.12))
	for dx: float in [-0.18, 0.18]:
		for dz: float in [-0.18, 0.18]:
			B.mesh(g, B.cyl(0.02, 0.02, 0.45, 6), at + Vector3(dx, 0.22, dz), Color(0.2, 0.2, 0.2))


func _istuta(id: String) -> void:
	var at: Vector3 = PAIKAT[id][0]
	var katse: Vector3 = PAIKAT[id][1]
	_tuoli(at)
	var c := _hahmo(id, at, at + katse)
	c.play("Sitting_Idle", 0.0)
	Pose.nojaa_eteen(c, 0.2)
	Pose.seat(c, katse, at + katse * 0.06 + Vector3(0, ISTUIN, 0))


func _istutus_valmis(id: String) -> void:
	var c: Node3D = hahmot[id]
	Pose.pakarat_pintaan(c, _st.g, ISTUIN - 0.004)
	Pose.feet_to_floor(c, 0.0, PAIKAT[id][1])
	c.refresh_pose()


## Tuopin lepopaikka pöydällä istujan oikean käden edessä.
func _lepo(id: String) -> Vector3:
	var at: Vector3 = PAIKAT[id][0]
	var katse: Vector3 = PAIKAT[id][1]
	var oikea := katse.cross(Vector3.UP)
	var p := POYTA + (at - POYTA) * Vector3(1, 0, 1) * 0.4 + oikea * 0.17
	return Vector3(p.x, POYTA.y, p.z)


func _tarjoile(id: String) -> void:
	var c: Node3D = hahmot[id]
	var t := tuoppi()
	Ote.hold(c, "_r", t, 0.034, Vector3(0, 0.075, 0), {"pysty": 1.0})
	_tuopit[id] = t
	_sip[id] = 0.0


## Joka ruutu: käsi pitää tuopin pöydällä (sip 0) tai tuo sen suulle (sip 1), kallistus kasvoja kohti.
func _kasi(id: String) -> void:
	var c: Node3D = hahmot[id]
	var t: Node3D = _tuopit[id]
	var s: float = _sip[id]
	var tilt := (Vector3.UP * cos(0.95) + c.global_basis.z * sin(0.95)).normalized()
	c.set_grip_up("_r", Vector3.UP.slerp(tilt, s))
	var q := Quaternion(Vector3.UP, float(_kaanto.get(id, 0.0)) * 0.5) * Quaternion(Vector3.RIGHT, s * 0.22)
	c.set_override("neck_01", q.get_axis() if q.get_angle() > 0.001 else Vector3.RIGHT, q.get_angle())
	var paa: Vector3 = c.to_global(c.bone_position("Head"))
	var suu := paa + c.global_basis.z * -0.115 + Vector3(0, -0.045, 0)
	var olka: Vector3 = c.to_global(c.bone_position("upperarm_r"))
	var vihje: Vector3 = c.to_local(olka + c.global_basis.x * lerpf(0.18, 0.4, s) + Vector3(0, -0.45, 0) + c.global_basis.z * lerpf(0.2, 0.0, s))
	var lepo: Vector3 = _st.tg.call(_lepo(id))
	var sk: Skeleton3D = c.skeleton
	var hi := sk.find_bone("hand_r")
	var pohja: Vector3 = t.transform * Vector3(0, 0.001, 0)
	var reuna: Vector3 = t.transform * Vector3(0, 0.165, 0)
	for _k in 3:
		var hg: Transform3D = sk.global_transform * sk.get_bone_global_pose(hi)
		var a: Vector3 = lepo + Vector3(0, 0.002, 0) - (hg * pohja - hg.origin)
		var b: Vector3 = suu - (hg * reuna - hg.origin)
		var kaari := Vector3(0, 0.06 * sin(PI * s), 0)
		c.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", c.to_local(a.lerp(b, s) + kaari), vihje)
		c.refresh_pose()


func _kadet() -> void:
	for id: String in _tuopit:
		if is_instance_valid(_tuopit[id]) and is_instance_valid(hahmot[id]):
			_kasi(id)


func _kulaus(ketka: Array, alku: float, loppu: float, s := 2.4) -> void:
	var t := 0.0
	var aani := false
	while t < s:
		await cs.get_tree().process_frame
		t += cs.get_process_delta_time()
		var u := t / s
		var k := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.72, 1.0, u))
		for id: String in ketka:
			_sip[id] = k
			taytto(_tuopit[id], lerpf(alku, loppu, smoothstep(0.3, 0.72, u)))
		if not aani and u > 0.3:
			aani = true
			Sfx.play("kaato", -16.0, 1.3)
	for id: String in ketka:
		_sip[id] = 0.0
	_kadet()


func _tyhja(i: int) -> void:
	var t := tuoppi()
	taytto(t, 0.0)
	(_st.g as Node3D).add_child(t)
	t.position = POYTA + [Vector3(-0.06, 0, 0.14), Vector3(0.04, 0, 0.22), Vector3(0.11, 0, 0.12), Vector3(-0.15, 0, 0.23), Vector3(0.14, 0, 0.3), Vector3(-0.05, 0, 0.32)][i]


## Kolme kierrosta. siitari = siitari_interior.gd (rakennettu, sisällä), rep = [[kierroksen repliikit], ...].
func siitari(huone: Node3D, rep: Array, done: Callable) -> void:
	await _alku()
	var lattia: float = huone.global_position.y
	_lava(huone.global_position, -huone.global_basis.z, func(p: Vector3) -> Vector3: return Vector3(p.x, lattia, p.z))
	if "hiljaa" in huone:
		huone.hiljaa = true
		huone.sinikka_syrjaan(true)
	_katto(Vector3(0, 3.0, 0), Vector2(16.0, 11.0), Color(0.2, 0.12, 0.075), 9)
	for id: String in ["esa", "joni", "pelaaja"]:
		_istuta(id)
	await _ruudut(4)
	for id: String in ["esa", "joni", "pelaaja"]:
		_istutus_valmis(id)
	await _ruudut(3)
	for id: String in ["esa", "joni", "pelaaja"]:
		Pose.hands_on_thighs(hahmot[id], _st.g)
		_tarjoile(id)
	cs.get_tree().process_frame.connect(_kadet)
	await _ruudut(2)
	const LAAJA := [Vector3(0.45, 1.72, 2.55), Vector3(0.6, 1.0, -0.6)]
	for k in 3:
		if k > 0:
			for i in 3:
				_tyhja((k - 1) * 3 + i)
			for id: String in _tuopit:
				taytto(_tuopit[id], 1.0)
			Sfx.play("kilahdus", -6.0)
		_kamera(LAAJA[0], LAAJA[1], 46.0)
		await cs._fade_to(0.0, 0.4)
		if k < 2:
			await _kulaus(["joni", "pelaaja", "esa"], 1.0, 0.45)
		else:
			await _kulaus(["joni", "pelaaja"], 1.0, 0.5, 2.0)
		for i in rep[k].size():
			var r: Array = rep[k][i]
			if r[0] == "esa":  # Esan vastaus läheltä: hän katsoo tuoppiin
				_esa_lahelta(true)
			await _puhu(r[0], r[1], 1.6, "tupa_poyta%d" % (k + 1) if i == rep[k].size() - 1 else "")
			_esa_lahelta(false)
			_kamera(LAAJA[0], LAAJA[1], 46.0)
		if k == 2:
			await _esa_nousee()
		await cs._fade_to(1.0, 0.35)
	cs.get_tree().process_frame.disconnect(_kadet)
	if "hiljaa" in huone:
		huone.hiljaa = false
		huone.sinikka_syrjaan(false)
	await _loppu(done)


## Lähikuva Esasta sankarin silmin: sankari ei näy (lippis peittäisi kuvan reunan).
func _esa_lahelta(on: bool) -> void:
	hahmot.pelaaja.visible = not on
	if on:
		_kamera(ESA_LAHI[0], ESA_LAHI[1], 39.0)


## Esa juo kolmannen pohjaan yhdellä kulauksella, laskee tuopin, nousee ja kävelee lavan suuntaan. Kukaan ei sano mitään.
func _esa_nousee() -> void:
	_esa_lahelta(true)
	await _kulaus(["esa"], 1.0, 0.0, 3.4)
	Sfx.play("koputus", -10.0, 0.7)
	await cs._testikohta("tupa_kolmas")
	await cs._wait(0.5)
	var c: Node3D = hahmot.esa
	var t: Node3D = _tuopit.esa
	_tuopit.erase("esa")
	Ote.release(c, "_r")
	if is_instance_valid(t):
		t.queue_free()
	var p := tuoppi()
	taytto(p, 0.0)
	(_st.g as Node3D).add_child(p)
	p.position = _lepo("esa")
	c.clear_ik()
	for b: String in ["spine_01", "spine_02", "Head", "neck_01"]:
		c.set_override(b, Vector3.RIGHT, 0.0)
	c.position = Vector3(0.05, 0, -1.45)
	c.rotation.y = B.yaw_to(Vector3(-1, 0, 0.12))
	c.play("Walk", 0.0)
	Sfx.play("askel_laatta", -8.0)
	_esa_lahelta(false)
	_kamera(Vector3(1.35, 1.75, 2.75), Vector3(-0.5, 1.05, -0.8), 50.0)
	var u := 0.0
	var pysahtyi := false
	while u < 2.6:
		await cs.get_tree().process_frame
		var d: float = cs.get_process_delta_time()
		u += d
		c.position += Vector3(-1, 0, 0.12).normalized() * 1.15 * d
		if not pysahtyi and u > 0.9:
			pysahtyi = true
			_kaanny("joni", c.position)
			_kaanny("pelaaja", c.position)
			await cs._testikohta("tupa_nousee")
	await _puhu("joni", "Se menee. Esa menee! VENAA!", 1.5)


## Istuja kääntää päätä kohti pistettä (enintään 70°), lantio ja jalat pysyvät tuolilla.
func _kaanny(id: String, kohti: Vector3) -> void:
	var c: Node3D = hahmot[id]
	var d := c.to_local(_st.tg.call(Vector3(kohti.x, 0, kohti.z)))
	var a := clampf(atan2(-d.x, -d.z), -1.2, 1.2)
	var tw: Tween = cs._tween()
	tw.tween_method(func(u: float) -> void:
		_kaanto[id] = a * u
		var q := Quaternion(Vector3.UP, a * 0.5 * u) * Quaternion(Vector3.RIGHT, PAA_NOJA)
		c.set_override("Head", q.get_axis(), q.get_angle()), 0.0, 1.0, 0.35)


# --- 3. Tiillä --------------------------------------------------------------------------------------------------------

## luo = kutsutaan mustassa: rakentaa radan (yogolf_rata.gd) ja palauttaa sen.
func tiilla(luo: Callable, maa: Callable, rep: Array, done: Callable) -> void:
	await _alku()
	var rata: Node3D = await luo.call()
	var v: Dictionary = rata.vayla(0)
	var tii: Vector2 = v.tii
	var d := ((v.alku as Vector2) - tii).normalized()
	_lava(rata.to_global(Vector3(tii.x, 0, tii.y)), rata.global_basis * Vector3(d.x, 0, d.y), maa)
	_hahmo("joni", Vector3(-0.75, 0, 0.35), Vector3(0.6, 0, -2.0))
	_hahmo("esa", Vector3(1.75, 0, 0.55), Vector3(-0.3, 0, -1.2))
	_hahmo("pelaaja", Vector3(0.75, 0, 1.0), Vector3(-0.5, 0, -0.6))
	var pallo := Mallit.pallo(1.35)
	var hohto := StandardMaterial3D.new()
	hohto.albedo_color = Color(0.6, 1.0, 0.5)
	hohto.emission_enabled = true
	hohto.emission = Color(0.35, 1.0, 0.35)
	hohto.emission_energy_multiplier = 2.4
	pallo.material_override = hohto
	var joni: Node3D = hahmot.joni
	(_st.g as Node3D).add_child(pallo)
	var valo := OmniLight3D.new()
	valo.light_color = Color(0.4, 1.0, 0.45)
	valo.light_energy = 0.26
	valo.omni_range = 1.7
	pallo.add_child(valo)
	await _ruudut(3)
	# Pallo Jonin oikealla kämmenellä rinnan edessä. Kamera on vielä kaukana, ja kaukainen hahmo päivittyy harvoin
	# (character.gd _lod_interval): asento lasketaan itse ennen mittausta.
	joni.refresh_pose()
	var olka: Vector3 = joni.bone_position("upperarm_r")
	var sx := signf(olka.x)
	var kasi := olka + Vector3(-sx * 0.05, -0.2, -0.36)
	joni.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kasi, olka + Vector3(sx * 0.3, -0.5, 0.05))
	joni.set_ik_orient("arm_r", Pose.palm_on(Vector3(-sx * 0.35, 0, -1).normalized(), Vector3.UP, false), 1.0)
	joni.refresh_pose()
	var kb: Vector3 = joni.to_global(joni.bone_position("hand_r")).lerp(joni.to_global(joni.bone_position("middle_01_r")), 0.85)
	var p: Vector3 = (_st.g as Node3D).to_local(kb)
	var luut := Array((joni.skeleton as Skeleton3D).get_concatenated_bone_names().split(",")).filter(func(b: String) -> bool:
		return b.ends_with("_r") and b.get_slice("_", 0) in ["hand", "thumb", "index", "middle", "ring", "pinky"])
	var y := Pose.top_y(Pose.limb_points(joni, _st.g, luut, 1), p, Mallit.PALLO_R * 1.35 + 0.004, p.y + 0.08)  # kämmenen ja sormien ylin kohta pallon alla
	pallo.position = Vector3(p.x, (y if y > -100.0 else p.y + 0.03) + Mallit.PALLO_R * 1.35 + 0.001, p.z)
	var kiinni := BoneAttachment3D.new()  # pallo seuraa kättä, kun Joni elehtii
	kiinni.bone_name = "hand_r"
	(joni.skeleton as Skeleton3D).add_child(kiinni)
	kiinni.global_transform = joni.skeleton.global_transform * joni.skeleton.get_bone_global_pose(joni.skeleton.find_bone("hand_r"))
	pallo.reparent(kiinni)
	joni.set_meta("kadessa", true)
	_vapaa_kamera([Vector3(0.2, 1.6, -4.4), Vector3(-2.2, 1.6, -4.0), Vector3(2.4, 1.6, -4.2)], Vector3(0.45, 1.33, 0.4),
		[Vector3(-0.75, 1.6, 0.35), Vector3(1.75, 1.6, 0.55), Vector3(0.75, 1.6, 1.0)], 44.0)
	cs._fade_to(0.0, 0.6)
	for i in rep.size():
		if i == rep.size() - 2:  # tiiltä torille: porukan selät ja 250 m kylänraittia
			_kamera(Vector3(-1.4, 2.1, 3.4), Vector3(0.4, 1.0, -8.0), 52.0)
		await _puhu(rep[i][0], rep[i][1], 2.0, "tupa_tii" if i == 1 else "tupa_raitti" if i == rep.size() - 1 else "")
	await _loppu(done)


# --- 4. Vieraspeli ----------------------------------------------------------------------------------------------------

## Torin griini kierroksen jälkeen. rep: {"alku": [...], "loppu": [...]}.
func vieraspeli(rata: Node3D, tie: Vector2, maa: Callable, rep: Dictionary, otsikko: String, ala: String, done: Callable) -> void:
	await _alku()
	var c: Vector2 = rata.vayla(0).kuppi
	var d := (tie - c).normalized()
	_lava(rata.to_global(Vector3(c.x, 0, c.y)), rata.global_basis * Vector3(d.x, 0, d.y), maa)
	var g: Node3D = _st.g
	var auto := Node3D.new()
	g.add_child(auto)
	auto.position = _st.on_ground.call(Vector3(0.9, 0, -6.4))
	auto.rotation.y = PI / 2.0 + 0.12
	Vehicles.saab(auto, Color.WHITE, "", true, true)
	var vilkut: Array = Vehicles.police_lights(auto)
	for l: MeshInstance3D in vilkut:
		l.material_override = Vehicles.vilkku_mat(false)
	var valo := OmniLight3D.new()  # sisävalo ja katulampun jälkivalo: Roivainen erottuu autosta
	valo.light_color = Color(1.0, 0.82, 0.58)
	valo.light_energy = 1.3
	valo.omni_range = 6.0
	valo.position = Vector3(-0.6, 3.0, -4.2)
	g.add_child(valo)
	var r := _hahmo("roivainen", Vector3(0.35, 0, -4.95), Vector3(0.0, 0, 0))
	_hahmo("joni", Vector3(-1.35, 0, -2.15), Vector3(0.3, 0, -5.0))
	_hahmo("esa", Vector3(-2.15, 0, -1.5), Vector3(0.3, 0, -5.0))
	_hahmo("pelaaja", Vector3(1.75, 0, -1.6), Vector3(0.3, 0, -5.0))
	for id: String in ["joni", "esa", "pelaaja"]:
		hahmot[id].position.y += 0.008  # kärki painuu seisonnassa: kengänpohjat tekonurmen nukan päällä
	var maila: Node3D = Mallit.maila("putti")
	g.add_child(maila)
	maila.visible = false
	var pallo := Mallit.pallo(1.0)
	var hohto := StandardMaterial3D.new()
	hohto.albedo_color = Color(0.6, 1.0, 0.5)
	hohto.emission_enabled = true
	hohto.emission = Color(0.35, 1.0, 0.35)
	hohto.emission_energy_multiplier = 2.2
	pallo.material_override = hohto
	g.add_child(pallo)
	var alku := Vector3(0.35, 0, -2.7)
	pallo.position = _st.on_ground.call(alku) + Vector3(0, Mallit.PALLO_R + 0.003, 0)
	cs._fade_to(0.0, 0.6)
	var kam := Vector3(-0.6, 1.5, 3.4)
	var katse := Vector3(0.1, 0.95, -3.4)
	await cs._farm_move(_st, kam + Vector3(0.5, 0.25, 0.8), kam, katse, katse, 1.6)
	for i in rep.alku.size():
		var q: Array = rep.alku[i]
		if q[0] == "roivainen" and i > 0:
			_kamera(Vector3(-0.75, 1.55, -2.6), Vector3(0.45, 1.35, -5.3), 42.0)
		else:
			_kamera(kam, katse)
		await _puhu(q[0], q[1], 2.05, "tupa_roivainen" if i == 0 else "tupa_roivainen2" if i == 2 else "")
	# Roivainen kävelee pallolle ja saa Jonin putterin.
	await cs._fade_to(1.0, 0.25)
	maila.queue_free()
	var ly := Lyonti.new(r, "putti")
	var suunta := -(alku.normalized())
	ly.aseta(pallo.position, suunta, func(p: Vector3) -> float: return (_st.on_ground.call(p) as Vector3).y + 0.008)
	ly.asento(0.0)
	cs._face(hahmot.joni, Vector3(0.2, 0, -2.2))
	cs._face(hahmot.esa, Vector3(0.2, 0, -2.2))
	cs._face(hahmot.pelaaja, Vector3(0.2, 0, -2.4))
	_kamera(Vector3(-0.75, 0.55, 1.35), Vector3(0.25, 0.75, -2.3), 50.0)
	await _ruudut(3)
	await cs._fade_to(0.0, 0.3)
	await cs._testikohta("tupa_putti")
	await _puhu("joni", "Kolme metriä. Vähän vasemmalle.", 2.0)
	await _putti(ly, pallo, alku)
	await cs._testikohta("tupa_reika")
	for i in rep.loppu.size():
		var q: Array = rep.loppu[i]
		await _puhu(q[0], q[1], 2.05, "tupa_vieras" if i == 1 else "")
	ly.vapauta()
	_kamera(kam, Vector3(0.1, 0.3, -3.4))
	cs._farm_title(otsikko, ala)
	cs._band.visible = true
	Sfx.palaute("onnistuminen")
	await cs._wait(2.6)
	await _loppu(done)


func _putti(ly: RefCounted, pallo: Node3D, alku: Vector3) -> void:
	var u := 0.0
	while u < 1.0:
		await cs.get_tree().process_frame
		u = minf(1.0, u + cs.get_process_delta_time() / 0.7)
		ly.asento(smoothstep(0.0, 1.0, u))
	while u < 2.0:
		await cs.get_tree().process_frame
		u = minf(2.0, u + cs.get_process_delta_time() / 0.28)
		ly.asento(u)
	Sfx.play_at(pallo.global_position, "golf_putti", 2.0)
	var t := 0.0
	var kesto := 2.3
	var kaari := 0.09
	var sivu := Vector3(alku.z, 0, -alku.x).normalized()
	while t < kesto:
		await cs.get_tree().process_frame
		t = minf(kesto, t + cs.get_process_delta_time())
		var s := t / kesto
		var e := 1.0 - pow(1.0 - s, 1.7)
		if u < 3.0:
			u = minf(3.0, u + cs.get_process_delta_time() / 0.6)
			ly.asento(u)
		var p := alku.lerp(Vector3.ZERO, e) + sivu * kaari * sin(PI * e)
		var y: float = (_st.on_ground.call(p) as Vector3).y + Mallit.PALLO_R + 0.003
		if e > 0.985:
			y -= 0.09
		var ed := pallo.position
		pallo.position = Vector3(p.x, y, p.z)
		var liike := pallo.position - ed
		if Vector2(liike.x, liike.z).length() > 0.0005:
			pallo.rotate((_st.g as Node3D).basis * Vector3.UP.cross(liike).normalized(), liike.length() / Mallit.PALLO_R)
	Sfx.play_at(pallo.global_position, "golf_reika", 3.0)
	pallo.visible = false
	Sfx.palaute("legenda")


# --- 5. Aamu ----------------------------------------------------------------------------------------------------------

## Kämpittäin: Jonin jalkapohjat lattialla ja suunta päähän, sankarin paikka, kamera ja kameran katse, katon [korkeus, puolileveys,
## puolisyvyys] (kamppa_interior.gd _build_*).
const AAMU := {
	"kiertotie": {"jalat": Vector3(0.45, 0, 0.98), "paa": Vector3(-1, 0, 0), "sina": Vector3(-0.35, 0, -0.55), "cam": Vector3(0.75, 1.95, 3.9), "katse": Vector3(-0.55, 0.75, 0.0), "katto": [2.5, 3.0, 2.3]},
	"gasthaus": {"jalat": Vector3(0.8, 0, 0.62), "paa": Vector3(-1, 0, 0), "sina": Vector3(-0.45, 0, -0.45), "cam": Vector3(0.75, 1.95, 3.7), "katse": Vector3(-0.35, 0.75, 0.0), "katto": [2.8, 2.4, 2.0]},
	"asema": {"jalat": Vector3(0.8, 0, 1.22), "paa": Vector3(-1, 0, 0), "sina": Vector3(-1.2, 0, -0.1), "cam": Vector3(0.7, 1.95, 4.2), "katse": Vector3(-0.45, 0.75, 0.2), "katto": [2.4, 1.75, 2.6]},
}


## huone = kamppa_interior.gd (lahjat esillä), ovi/ulos/maa = kämpän ovi kartalla ([] = ei ulkokuvaa).
func aamu(huone: Node3D, variantti: String, ovi: Array, maa: Callable, rep: Dictionary, otsikko: String, ala: String, done: Callable) -> void:
	await _alku()
	var a: Dictionary = AAMU[variantti]
	var lattia: float = huone.global_position.y
	_lava(huone.global_position, -huone.global_basis.z, func(p: Vector3) -> Vector3: return Vector3(p.x, lattia, p.z))
	if huone.kyltti != null:
		huone.kyltti.visible = false  # matalan etuseinän ULOS-kyltti on pelin kameraa varten
	_katto(Vector3(0, a.katto[0], 0), Vector2(a.katto[1], a.katto[2]) * 2.0, Color(0.93, 0.91, 0.86))
	var look := Looks.JONI.duplicate()
	look.erase("sandels")
	var joni := Leiri.makuupussissa(_st.g, look, a.jalat, a.paa, true)
	hahmot["joni"] = joni
	_hahmo("pelaaja", a.sina, a.jalat + (a.paa as Vector3) * 1.5)
	_kamera(a.cam, a.katse, 44.0)
	await _ruudut(3)
	Sfx.play("lintu_lokki", -14.0)
	cs._fade_to(0.0, 1.2)
	await cs._wait(1.0)
	var paa: Vector3 = (a.jalat as Vector3) + (a.paa as Vector3) * 1.72
	for i in rep.sisalla.size():
		var q: Array = rep.sisalla[i]
		if q[0] == "joni":  # hahmo makaa, joten kupla ei voi olla sen oman ylös-suunnan päässä
			var p: Vector2 = cs._cam.unproject_position(_st.tg.call(paa + Vector3(0, 0.75, 0))) / cs._cam.get_viewport().get_visible_rect().size
			await _kerro("joni", q[1], Vector2(clampf(p.x, 0.24, 0.76), clampf(p.y, 0.34, 0.86)), "tupa_aamu" if i == 1 else "")
		else:
			await _puhu(q[0], q[1], 2.0)
	var l: Dictionary = huone.osat
	if l.has("sarvet"):
		var sp: Vector3 = (l.sarvet as Node3D).position
		cs._cam.fov = 44.0
		await cs._farm_move(_st, sp + Vector3(0.7, -0.05, 2.2), sp + Vector3(0.35, -0.05, 1.75), sp + Vector3(0, 0.0, 0), sp + Vector3(0, 0.0, 0), 1.4)
		for i in rep.lahjat.size():
			var q: Array = rep.lahjat[i]
			if i == 1:  # koko lamppu Sandels-korista varjostimeen
				var lp: Vector3 = (l.lamppu as Node3D).position
				var sivu := Vector3(2.13, 0, 0.46)
				var katse := lp + Vector3(0.0, 0.84, 0) + sivu.cross(Vector3.UP).normalized() * -0.25
				if variantti == "kiertotie":  # nurkassa etuseinän vieressä: kamera viistoon, ettei avoin etuseinä näy
					sivu = Vector3(1.7, 0, 0.75)
					katse = lp + Vector3(0.0, 0.76, -0.67)
				hahmot.pelaaja.visible = false
				_kamera(lp + sivu + Vector3(0, 1.35, 0), katse, 58.0)
			await _kerro(q[0], q[1], Vector2(0.5, 0.85) if i == 0 else Vector2(0.68, 0.36), "tupa_sarvet" if i == 0 else "tupa_lamppu" if i == 1 else "")
	if huone.kyltti != null:
		huone.kyltti.visible = true
	if not ovi.is_empty():
		await cs._fade_to(1.0, 0.35)
		_st.bubble.queue_free()
		(_st.g as Node3D).queue_free()
		await _ulkona(ovi, maa, rep.ulkona)
	cs._farm_title(otsikko, ala)
	cs._band.visible = true
	Sfx.palaute("legenda")
	await cs._wait(3.0)
	await _loppu(done)


## Esa makuupussissa pihalla oven vieressä, silmät auki, kuksa pään vieressä. Sankari tulee ulos ovesta.
func _ulkona(ovi: Array, maa: Callable, rep: Array) -> void:
	_lava(ovi[0], ovi[1], maa)
	var paikat := [[Vector3(2.9, 0, -1.25), Vector3(-1, 0, 0)], [Vector3(-2.9, 0, -1.25), Vector3(1, 0, 0)], [Vector3(1.0, 0, -3.6), Vector3(-1, 0, 0)]]
	var tila: PhysicsDirectSpaceState3D = (_st.g as Node3D).get_world_3d().direct_space_state
	var valittu: Array = paikat[2]
	for p: Array in paikat:  # tasainen ja vapaa kohta oven vierestä
		var j: Vector3 = _st.on_ground.call(p[0])
		var h: Vector3 = _st.on_ground.call(p[0] + p[1] * 1.75)
		var s := PhysicsRayQueryParameters3D.create(_st.tg.call(j + Vector3(0, 0.45, 0)), _st.tg.call(h + Vector3(0, 0.45, 0)))
		s.hit_from_inside = true
		if tila.intersect_ray(s).is_empty() and absf(j.y - h.y) < 0.25:
			valittu = p
			break
	var j0: Vector3 = _st.on_ground.call(valittu[0])
	var h0: Vector3 = _st.on_ground.call(valittu[0] + valittu[1] * 1.75)
	j0.y = maxf(j0.y, h0.y) + 0.02
	var esa := Leiri.makuupussissa(_st.g, Looks.ESA, j0, valittu[1], false, Color(0.32, 0.27, 0.16))
	hahmot["esa"] = esa
	var paa: Vector3 = j0 + (valittu[1] as Vector3) * 1.72
	var ku := Leiri.kuksa()
	(_st.g as Node3D).add_child(ku)
	var kp: Vector3 = paa + Vector3(-(valittu[1] as Vector3).x * 0.1, 0, -0.5)
	ku.position = _st.on_ground.call(kp) + Vector3(0, 0.005, 0)
	_hahmo("pelaaja", Vector3(paa.x * 0.45, 0, paa.z - 0.15 if absf(paa.x) > 0.6 else -1.2), paa)
	var keski := Vector3((paa.x + hahmot.pelaaja.position.x) * 0.5, 0.75, paa.z)
	var sx := signf(paa.x) if absf(paa.x) > 0.1 else 1.0
	_vapaa_kamera([Vector3(keski.x + sx * 0.5, 1.7, paa.z - 3.6), Vector3(keski.x - sx * 1.6, 1.7, paa.z - 3.4), Vector3(keski.x + sx * 2.4, 1.8, paa.z - 3.0), Vector3(keski.x, 2.4, paa.z - 4.6)],
		keski, [paa + Vector3(0, 0.4, 0), hahmot.pelaaja.position + Vector3(0, 1.6, 0)], 44.0)
	await _ruudut(3)
	cs._fade_to(0.0, 0.6)
	var kuvattu := false
	for i in rep.size():
		var q: Array = rep[i]
		if q[0] == "esa":
			var p: Vector2 = cs._cam.unproject_position(_st.tg.call(paa + Vector3(0, 0.7, 0))) / cs._cam.get_viewport().get_visible_rect().size
			await _kerro("esa", q[1], Vector2(clampf(p.x, 0.24, 0.76), clampf(p.y, 0.34, 0.86)), "" if kuvattu else "tupa_ulkona")
			kuvattu = true
		else:
			await _puhu(q[0], q[1], 2.0)
