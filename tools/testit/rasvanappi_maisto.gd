extends Node
## Rasvanapin maistamiskohta (scripts/rasvanappi_maisto.gd): väärä arvaus (oma sormi taskulampun valossa) ja oikea arvaus (arvaajan
## sormi pimeässä: vain äänet, sitten ilme). Kuvat vaiheista ja tarkistukset: rajaus solisluista ylöspäin, muut piilossa, pimeä ennen
## lamppua, rasvan koko, nivelet ja paluu peliin. --osa=aanet: jokaisella oma repliikki ja kaksi naurua, ne mahtuvat ennen loppua,
## ja ohitus (E) hiljentää kaiken.
## tools/testit/aja.sh --kiintea tscn tools/testit/rasvanappi_maisto.tscn [--osa=oma|toisen|hahmot|kerma|aanet|hae|video] [--kuka=pekka]

const Game := preload("res://scripts/rasvanappi_game.gd")
const Kolmio := preload("res://scripts/kolmiomittaus.gd")

var out := "user://maisto"
var osa := "oma"
var kuka := ""
var g: CanvasLayer
var viat := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.get_slice("=", 1)
		elif a.begins_with("--kuka="):
			kuka = a.get_slice("=", 1)
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	_aja.call_deferred()


func _ok(ehto: bool, mita: String) -> void:
	print("OK " if ehto else "TESTI VIKA maisto: ", mita)
	if not ehto:
		viat += 1


func _uusi(kerma: bool) -> void:
	if g != null:
		g.queue_free()
		await get_tree().process_frame
	var ankkuri := Node3D.new()
	add_child(ankkuri)
	g = Game.new()
	g.anchor = ankkuri
	if kerma:
		g.people = Kolmio.RASVA_PEOPLE["vaala"]
		g.rules = (Kolmio.RASVA_RULES["vaala"] as Dictionary).duplicate(true)
		g.rules["kerma"] = true
	add_child(g)
	g._hall.crawl_start()


## Maistamiskohta alusta: i = maistajan indeksi (-1 = pelaaja), toisen = oikea arvaus.
func _alusta(i: int, toisen: bool) -> void:
	var muu := 0 if i != 0 else 1
	if i < 0:
		g._lick = {"kind": "me_other" if toisen else "me_self", "who": muu}
		g._pending = {"poker": muu if toisen else -1, "poked": -1 if toisen else muu, "right": toisen, "guess": ""}
	else:
		g._lick = {"kind": "other_me" if toisen else "other_self", "who": i}
		g._pending = {"poker": -1 if toisen else i, "poked": i if toisen else -1, "right": toisen, "guess": ""}
	g._maisto_alkaa()
	_tarkista_rajaus(i)


func _tarkista_rajaus(i: int) -> void:
	var m: Node3D = g._maisto
	var ch: Node3D = m._ch
	var nimi := "pelaaja" if i < 0 else String(g.people[i].id)
	var k: float = get_viewport().get_visible_rect().size.y
	var rinta: Vector3 = ch.bone_position("spine_03")
	var olka: Vector3 = (ch.bone_position("upperarm_r") + ch.bone_position("upperarm_l")) * 0.5
	var suu: Vector2 = m.cam.unproject_position(m.suu())
	var olka_y: float = m.cam.unproject_position(ch.to_global(olka)).y
	var rinta_y: float = m.cam.unproject_position(ch.to_global(rinta + Vector3(0, -0.02, -0.1))).y
	_ok(rinta_y > k, "%s: rintakehä kuvan alapuolella (y %.0f / %.0f), olkapäät y %.0f, suu %s" % [nimi, rinta_y, k, olka_y, suu.round()])
	var etummainen := Vector3(0, 0, INF)  # rinnan etummainen kohta: reilusti kuvan alapuolella
	for q in preload("res://scripts/pose.gd").limb_points(ch, ch, ["spine_01", "spine_02", "spine_03"], 1):
		if absf(q.x) > 0.04 and q.z < etummainen.z:
			etummainen = q
	var etu_y: float = m.cam.unproject_position(ch.to_global(etummainen)).y
	_ok(etu_y > k + 60.0, "%s: rinnan etummainen kohta y %.0f / %.0f" % [nimi, etu_y, k])
	var nakyvat := 0
	for c: Node3D in g._hall.crawlers:
		nakyvat += int(c.visible)
	_ok(nakyvat == 1, "%s: vain maistaja näkyvissä (%d)" % [nimi, nakyvat])


func _aikaan(t: float) -> void:
	while is_instance_valid(g) and g._mode == "nuolu" and g._t < t:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kuva_" + nimi + ".png"))


func _aja() -> void:
	match osa:
		"oma", "toisen":
			await _vaiheet(osa == "toisen")
		"hahmot":
			await _hahmot(false)
		"kerma":
			await _hahmot(true)
		"aanet":
			await _aanet()
		"hae":
			await _hae()
		"video":
			await _video()
	print("MAISTO valmis, vikoja %d" % viat)
	get_tree().quit()


func _indeksi(id: String) -> int:
	for i in g.people.size():
		if g.people[i].id == id:
			return i
	return -1


func _vaiheet(toisen: bool) -> void:
	await _uusi(false)
	var i := _indeksi(kuka if kuka != "" else "pekka")
	_alusta(i, toisen)
	var ajat := [0.5, 1.1, 1.52, 1.62, 1.9, 2.2, 2.4, 3.1, 4.2] if not toisen else [0.4, 1.1, 1.6, 2.1, 2.4, 3.2, 4.3]
	for a: float in ajat:
		await _aikaan(a)
		var m: Node3D = g._maisto
		if toisen and a < m.T.pois:
			_ok(m._valo.light_energy == 0.0 and m._taytto.light_energy == 0.0 and m._reuna.light_energy == 0.0, "pimeää maistamisen aikana (%.1f s)" % a)
		if m._nokare != null and m._nokare.visible and a > 1.0 and a < 1.4:
			var p: Vector2 = m.cam.unproject_position(m._nokare.global_position)
			var q: Vector2 = m.cam.unproject_position(m._nokare.to_global(Vector3(0, 0.017, 0)))
			print("nokare ruudulla %s, korkeus %.0f px" % [p.round(), p.distance_to(q)])
			_ok(Rect2(60, 60, 1160, 480).has_point(p), "sormenpää kuvassa")
		var o: Array = m._ch._ik.get("arm_r", [])
		if not o.is_empty():
			var ch: Node3D = m._ch
			print("MITTA t %.2f ranne %s tavoite %s sormenpää %s huuli %s olka %s kyynär %s korjauksia %d" % [a, ch.bone_position("hand_r"), o[3], ch.bone_position("index_03_r"),
				m._huuli_nyt(), ch.bone_position("upperarm_r"), ch.bone_position("lowerarm_r"), ch.nivel_korjaukset])
		await _kuva("%s_%03d" % [osa, roundi(a * 100.0)])
	await _aikaan(99.0)
	_ok(g._mode == "pimea" and not g._maisto.paalla, "peli jatkuu pimeässä")
	var nak := 0
	for c: Node3D in g._hall.crawlers:
		nak += int(c.visible and c.stance == "crawl")
	_ok(nak == g._hall.crawlers.size(), "kaikki taas konttaamassa (%d)" % nak)
	_ok(g._hall.play_cam().current, "pelin kamera takaisin")


## Jokainen pelaaja: katselu, käsi suulla ja reaktio.
func _hahmot(kerma: bool) -> void:
	await _uusi(kerma)
	var n: int = g.people.size()
	for i in range(-1, n):
		if kuka != "" and (i < 0 or g.people[i].id != kuka) and not (kuka == "me" and i < 0):
			continue
		_alusta(i, false)
		var nimi := "me" if i < 0 else String(g.people[i].id)
		for a: float in [1.2, 1.9, 2.35, 3.3]:
			await _aikaan(a)
			await _kuva("%s_%s_%03d" % [osa, nimi, roundi(a * 100.0)])
		g._maisto.lopeta()


## Neljä kohtausta peräkkäin (--video): oma sormi, arvaajan sormi pimeässä, pelaaja itse ja Raimo.
func _video() -> void:
	await _uusi(false)
	for e: Array in [["pekka", false], ["arto", true], ["me", false], ["raimo", true]]:
		if g._maisto != null:
			g._maisto_hiljaa(false)
			g._maisto.lopeta()
		_alusta(_indeksi(e[0]), e[1])
		print("VIDEO %.2f s: %s %s, repliikki %s, naurut %s" % [Engine.get_process_frames() / float(Engine.max_fps if Engine.max_fps > 0 else 30), e[0], "toisen" if e[1] else "oma",
			g._maisto.T.reaktio, g._naurut.map(func(n: Array) -> String: return "%s_%d %.2f" % [n[4], n[5], n[0]])])
		await _aikaan(g._maisto.T.loppu - 0.02)


## Äänet: tiedostot, kestot aikatauluun nähden, ruudun teksti = soiva nauru, ja ohitus kesken naurujen.
func _aanet() -> void:
	for kerma in [false, true]:
		await _uusi(kerma)
		for i in range(-1, g.people.size()):
			for toisen in [false, true]:
				_alusta(i, toisen)
				var T: Dictionary = g._maisto.T
				var teksti: String = g._maisto_rivit()[2]
				var kesto: float = Sfx.voice_length(g._maistajan_aani(), teksti)
				_ok(kesto > 0.2 and T.reaktio + kesto < T.loppu, "%s/%s: \"%s\" %.2f s, loppuu %.2f / %.2f" % [g._maistajan_aani(), "toisen" if toisen else "oma", teksti,
					kesto, T.reaktio + kesto, T.loppu])
				for n: Array in g._naurut:
					var st: AudioStream = Sfx.stream("nauru_" + String(n[4]), n[5])
					_ok(st != null and n[1] == g.NAURUT[n[4]][n[5]] and float(n[0]) + st.get_length() - 0.3 < T.loppu, "nauru %s %d \"%s\" %.2f–%.2f s" % [n[4], n[5], n[1], n[0],
						float(n[0]) + (st.get_length() if st != null else 0.0)])
				g._maisto.lopeta()
	for e: Array in [["rasva_maisk", 0.4], ["rasva_maisk_pitka", 0.55], ["rasva_plop", 0.3]]:
		for j in 3:
			_ok(Sfx.stream(e[0], j).get_length() <= float(e[1]) + 0.005, "%s %d: %.2f s" % [e[0], j, Sfx.stream(e[0], j).get_length()])
	_alusta(0, false)
	await _aikaan(g._maisto.T.reaktio + 0.25)
	_ok(Sfx.puhe_soi() and g._maisto_aanet.size() >= 4, "reaktiossa soi repliikki ja nauru (%d ääntä alkanut)" % g._maisto_aanet.size())
	await _kuva("aanet_reaktio")
	var soittimet: Array = g._maisto_aanet.duplicate()
	Input.action_press("interact")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("interact")
	await get_tree().create_timer(0.3).timeout
	var soi := soittimet.filter(func(p: Variant) -> bool: return is_instance_valid(p) and p.playing).size()
	_ok(g._mode != "nuolu" and soi == 0 and not Sfx.puhe_soi(), "ohitus hiljentää kaiken (%d soi)" % soi)
	await _kuva("aanet_ohitettu")


## Haku: sormen suunta, kynnen puoli ja kyynärpää, joilla käsi pääsee suulle ilman nivelkorjauksia ja rystyset peittävät suun.
func _hae() -> void:
	await _uusi(false)
	_alusta(_indeksi(kuka if kuka != "" else "pekka"), false)
	await get_tree().process_frame
	var m: Node3D = g._maisto
	var ch: Node3D = m._ch
	g.set_process(false)
	ch.set_process(false)
	m.t = 1.9
	var tulos: Array = []
	for kaanto: float in [-0.2, 0.1, 0.4, 0.7, 1.0]:  # sormi tulee oikealta
		for nousu: float in [-1.1, -0.9, -0.7, -0.5, -0.3]:
			var d := Vector3(-sin(kaanto) * cos(nousu), sin(nousu), cos(kaanto) * cos(nousu))
			for kierre: float in [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2]:
				var ylos := (Vector3.UP - d * d.y).normalized()
				var kynsi := ylos.rotated(d, kierre)
				for ky: Vector3 in [Vector3(0.42, -0.62, -0.12), Vector3(0.7, -0.35, -0.1), Vector3(0.7, 0.0, -0.1), Vector3(0.6, -0.5, -0.45)]:
					m.suuasento = [d, kynsi, ky]
					m._asento(0.0)
					ch.refresh_pose()
					var virhe: float = (ch.bone_position("hand_r") as Vector3).distance_to(ch._ik["arm_r"][3])
					var suu: Vector2 = m.cam.unproject_position(m.suu())
					var peitto := 0.0  # rystysten etäisyys suusta ruudulla (m, 1800 px/m)
					for luu in ["index_02_r", "middle_01_r", "middle_02_r"]:
						peitto += m.cam.unproject_position(ch.to_global(ch.bone_position(luu))).distance_to(suu) / 5400.0
					tulos.append([virhe * 1000.0 + ch.nivel_korjaukset * 20.0 + peitto * 300.0, virhe, ch.nivel_korjaukset, peitto, kaanto, nousu, kierre, ky, d, kynsi])
	tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in 12:
		var r: Array = tulos[i]
		print("MITTA pisteet %.1f virhe %.1f mm korjauksia %d peitto %.0f mm kääntö %.2f nousu %.2f kierre %.1f kyynär %s d %s kynsi %s" % [r[0], r[1] * 1000.0, r[2], r[3] * 1000.0, r[4], r[5],
			r[6], r[7], r[8], r[9]])
