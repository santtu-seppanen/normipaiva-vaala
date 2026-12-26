extends Node
## Rasvanapin maistamiskohta (scripts/rasvanappi_maisto.gd), kermamansikka (rasvanappi_kermamansikka.gd: --osa=mansikka oma sormi, antaja =
## arvaajan sormi, --kuka=kaikki) ja lattian mansikat (rasvanappi_mansikat.gd: --osa=marjat). Maistamiskohta: väärä arvaus (oma sormi taskulampun valossa) ja oikea arvaus (arvaajan
## sormi pimeässä: vain äänet, sitten ilme). Kuvat vaiheista ja tarkistukset: rajaus solisluista ylöspäin, muut piilossa, pimeä ennen
## lamppua, rasvan koko, nivelet ja paluu peliin. --osa=aanet: jokaisella oma repliikki ja kaksi naurua, ne mahtuvat ennen loppua,
## ja ohitus (E) hiljentää kaiken.
## tools/testit/aja.sh --kiintea tscn tools/testit/rasvanappi_maisto.tscn [--osa=oma|toisen|hahmot|mansikka|antaja|marjat|aanet|hae|video|mansikkavideo] [--kuka=pekka]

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
	var antaja: Node3D = m.get("_antaja")
	_ok(nakyvat == (1 if antaja == null else 2), "%s: vain maistaja%s näkyvissä (%d)" % [nimi, "" if antaja == null else " ja arvaaja", nakyvat])


## Arvaajasta saa näkyä vain käsivarsi: pää, vartalo ja jalat kuvan ulkopuolella.
func _tarkista_antaja() -> void:
	var m: Node3D = g._maisto
	var a: Node3D = m.get("_antaja")
	if a == null:
		return
	var ruutu := get_viewport().get_visible_rect()
	var n := 0
	var lahin := INF
	for q: Vector3 in preload("res://scripts/pose.gd").limb_points(a.ch, a.ch, ["Head", "neck_01", "spine_01", "spine_02", "spine_03", "pelvis", "clavicle_r",
			"clavicle_l", "thigh_r", "thigh_l"], 1):
		var gq: Vector3 = a.ch.to_global(q)
		if m.cam.is_position_behind(gq):
			continue
		var s: Vector2 = m.cam.unproject_position(gq)
		n += int(ruutu.has_point(s))
		lahin = minf(lahin, maxf(maxf(-s.x, s.x - ruutu.size.x), maxf(-s.y, s.y - ruutu.size.y)))
	_ok(n == 0, "arvaajasta näkyy vain käsivarsi (%d pistettä kuvassa, lähin %.0f px reunan ulkopuolella)" % [n, lahin])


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
			await _hahmot()
		"aanet":
			await _aanet()
		"hae":
			await _hae()
		"marjat":
			await _marjat()
		"mansikkavideo":
			await _mansikkavideo()
		"haelepo":
			await _hae_lepo()
		"haeantaja":
			await _hae_antaja()
		"video":
			await _video()
		"mansikka", "antaja":
			await _mansikka(osa == "antaja")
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


## Kermamansikka vaiheittain: oma kerma tai arvaajan ojentama sormi (antaja).
func _mansikka(toisen: bool) -> void:
	await _uusi(true)
	for i in range(-1, g.people.size()):
		var nimi := "me" if i < 0 else String(g.people[i].id)
		if kuka != "kaikki" and nimi != (kuka if kuka != "" else "tero"):
			continue
		_alusta(i, toisen)
		for a: float in ([0.9, 1.35, 1.6, 1.75, 2.0, 2.35, 2.6, 2.75, 3.1, 3.6, 4.1, 5.0] if kuka != "kaikki" else [1.7, 2.6, 5.0]):
			await _aikaan(a)
			var m: Node3D = g._maisto
			var ch: Node3D = m._ch
			_tarkista_antaja()
			if toisen and a < 2.1:  # arvaajan käsi lähellä: ei syöjän eikä kalusteiden sisällä
				_ok(preload("res://tools/testit/asento.gd").solids(m._sch, g._hall, 0.3) == 0, "%s %.2f s: arvaajan käsi ei mene minkään läpi" % [nimi, a])
			var marja: Vector3 = ch.to_local(m._marja.to_global(Vector3(0, m.Mansikka.KARKI_Y, 0))) - m._huuli_nyt()
			var kr: Vector3 = ch.bone_position("hand_r") - (ch._ik["arm_r"] as Array)[3]
			var ks: Vector3 = m._sch.bone_position("hand" + m._slr) - (m._sch._ik["arm" + m._slr] as Array)[3]
			print("MITTA %s t %.2f marjan kärki huulista %s mm, sormenpää %s mm, käsien virhe %.0f / %.0f mm, korjauksia %d / %d" % [nimi, a, (marja * 1000.0).round(),
				((ch.to_local(m._nokare.global_position) - m._huuli_nyt()) * 1000.0).round(), kr.length() * 1000.0, ks.length() * 1000.0, ch.nivel_korjaukset,
				m._sch.nivel_korjaukset])
			await _kuva("%s_%s_%03d" % [osa, nimi, roundi(a * 100.0)])
		g._maisto.lopeta()


## Jokainen pelaaja: katselu, käsi suulla ja reaktio.
func _hahmot() -> void:
	await _uusi(false)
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


## Haku: mansikan näyttöasento haukkaamisen jälkeen: puraisupinta kameraan päin ilman nivelkorjauksia.
func _hae_lepo() -> void:
	await _uusi(true)
	_alusta(_indeksi(kuka if kuka != "" else "tero"), false)
	await get_tree().process_frame
	var m: Node3D = g._maisto
	var ch: Node3D = m._ch
	g.set_process(false)
	ch.set_process(false)
	m.t = 4.6
	var tulos: Array = []
	for p: Vector3 in [Vector3(0.05, -0.045, -0.15), Vector3(0.075, -0.05, -0.17), Vector3(0.10, -0.06, -0.19)]:
		for kaanto: float in [0.2, 0.5, 0.8, 1.1]:  # 0 = kameraan, + = vasemmalle
			for nousu: float in [-0.2, 0.1, 0.4]:
				var d := Vector3(-sin(kaanto) * cos(nousu), sin(nousu), -cos(kaanto) * cos(nousu))
				for kierre: float in [-1.6, -1.2, -0.8, -0.4, 0.0, 0.4, 0.8]:
					var kynsi := (Vector3.UP - d * d.y).normalized().rotated(d, kierre)
					for ky: Vector3 in [Vector3(0.42, -0.62, -0.12), Vector3(0.7, -0.35, -0.1), Vector3(0.55, -0.55, 0.15)]:
						m.marja_lepo = [p, d, kynsi]
						m.marja_kyynar = ky
						m._asento(0.0)
						ch.refresh_pose()
						var virhe: float = (ch.bone_position("hand_r") as Vector3).distance_to(ch._ik["arm_r"][3])
						tulos.append([virhe * 1000.0 + ch.nivel_korjaukset * 15.0 + kaanto * 12.0 + absf(kierre) * 3.0, virhe, ch.nivel_korjaukset, p, kaanto, nousu, kierre, ky, d, kynsi])
	tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in 10:
		var r: Array = tulos[i]
		print("MITTA pisteet %.1f virhe %.1f mm korjauksia %d paikka %s kääntö %.1f nousu %.1f kierre %.1f kyynär %s d %s kynsi %s" % [r[0], r[1] * 1000.0, r[2], r[3], r[4], r[5], r[6],
			r[7], r[8], r[9]])


## Haku: arvaajan paikka, suunta ja sormen asento, kun käsi yltää ilman nivelkorjauksia ja olkapää jää kuvan ulkopuolelle.
func _hae_antaja() -> void:
	await _uusi(true)
	var pisteet := {}
	for antaja_i: int in [0, 1]:  # Katja (lyhyet kädet) ja Tero
		g._lick = {"kind": "me_other", "who": antaja_i}
		g._pending = {"poker": antaja_i, "poked": -1, "right": true, "guess": ""}
		g._maisto_alkaa()
		await get_tree().process_frame
		var m: Node3D = g._maisto
		var a: Node3D = m._sch
		g.set_process(false)
		a.set_process(false)
		m._ch.set_process(false)
		m.t = 1.7
		for x: float in [-0.66, -0.58, -0.50, -0.42]:
			for z: float in [0.0, -0.15, -0.30, -0.42]:
				for ka: float in [-0.9, -0.35, 0.2]:
					for kall: float in [0.15, 0.5, 0.85]:
						var d := Vector3(sin(kall), cos(kall), -0.1).normalized()
						for kierre: float in [-0.7, 0.0, 0.7]:
							for ky: Vector3 in [Vector3(-0.50, -0.65, -0.10), Vector3(-0.7, -0.45, -0.3)]:
								m.antaja_paikka = Vector3(x, 0.07, z)
								m.sormi_antaa = [m.sormi_antaa[0], d, Vector3(0, 0, -1).rotated(d, kierre)]
								m.antaja_kyynar = ky
								m._antaja.rotation.y = PI + ka
								m._asento(0.0)
								a.refresh_pose()
								var virhe: float = (a.bone_position("hand_r") as Vector3).distance_to(a._ik["arm_r"][3])
								var reuna := INF  # olkapään ja pään etäisyys kuvan reunasta (px, + = ulkona)
								for luu in ["upperarm_r", "Head", "clavicle_r"]:
									var gq: Vector3 = a.to_global(a.bone_position(luu))
									if not m.cam.is_position_behind(gq):
										reuna = minf(reuna, m.cam.unproject_position(gq).x - 1280.0)
								var avain := [x, z, ka, kall, kierre, ky]
								if not pisteet.has(avain):
									pisteet[avain] = [0.0, []]
								pisteet[avain][0] += virhe * 1000.0 + a.nivel_korjaukset * 8.0 + maxf(0.0, 110.0 - reuna) * 0.5
								pisteet[avain][1].append([roundi(virhe * 1000.0), a.nivel_korjaukset, roundi(reuna)])
		g._maisto.lopeta()
	var tulos := pisteet.keys()
	tulos.sort_custom(func(p: Array, q: Array) -> bool: return pisteet[p][0] < pisteet[q][0])
	for i in 14:
		print("MITTA %.1f x, z, kääntö, sormen kallistus, kierre, kyynär %s: [virhe mm, korjauksia, reuna px] %s" % [pisteet[tulos[i]][0], tulos[i], pisteet[tulos[i]][1]])


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Hahmot syrjään (paikallaan nurkissa) ja pelaaja lähtöpaikkaan; kuvissa hahmot piilossa, vain lattia ja mansikat.
func _tyhjaa(paikka: Vector2, kulma: float) -> void:
	for i in g.npcs.size():
		g.npcs[i].merge({"pos": Vector2(11.3 - i * 0.7, 3.0 if i % 2 == 0 else 4.4), "flee_t": 0.0, "pause_t": 60.0, "turn_t": 60.0, "puff_t": 60.0, "moving": false}, true)
	g.me.pos = paikka
	g.me.ang = kulma
	g.me.moving = false
	for c: Node3D in g._hall.crawlers:
		c.visible = false
	for m: Dictionary in g._mansikat._marjat.duplicate():
		m.solmu.queue_free()
	g._mansikat._marjat.clear()
	g._puffs.clear()


func _paina(nimi: String, kesto: int) -> void:
	Input.action_press(nimi)
	await _ruutuja(kesto)
	Input.action_release(nimi)
	await _ruutuja(1)


## Mansikat lattialla: kaatuminen, poiminta hiljaa, litistys kiireessä, heitto ja osuma, jahtaajan litistys ja loppulause.
func _marjat() -> void:
	await _uusi(true)
	_ok(g._mansikat != null and g.rules.mansikka and g.rules.kerma, "olohuoneessa on kerma ja mansikat")
	g._lights_out()
	await _ruutuja(3)
	var ms: Node3D = g._mansikat
	var paikat: Array = ms._marjat.map(func(m: Dictionary) -> Vector2: return m.pos)
	_ok(paikat.size() == ms.ALUSSA and paikat.all(func(p: Vector2) -> bool: return not g._blocked(p)), "kaatuessa %d marjaa vapailla paikoilla" % paikat.size())
	var kulho: Node3D = g._hall.find_child("Mansikat", true, false)
	_ok(kulho == null or not kulho.visible, "rahin kulho tyhjeni (%s)" % kulho)
	while g._mode != "pimea":
		await get_tree().process_frame
	await get_tree().create_timer(2.2).timeout
	for c: Node3D in g._hall.crawlers:
		c.visible = false
	await _kuva("marjat_alku")
	# Hiljaa kontaten marja jää käteen.
	_tyhjaa(Vector2(5.0, 3.0), 0.0)
	ms.aseta(Vector2(6.0, 3.0))
	ms.aseta(Vector2(6.5, 2.2))
	await _ruutuja(2)
	await _kuva("marjat_lattia")
	var ennen: int = g.strawberries
	await _paina("right", 50)
	_ok(g.strawberries == ennen + 1 and ms.litistetty == 0, "hiljaa: marja käteen (%d)" % g.strawberries)
	await _kuva("marjat_poiminta")
	# Kiireessä se litistyy ja rasvanappi kuulee.
	_tyhjaa(Vector2(5.0, 3.0), 0.0)
	g.nappi = 1
	g.npcs[1].merge({"butter_t": 0.0, "target": 2, "hunt_t": 20.0, "pos": Vector2(9.0, 4.6)}, true)
	g.npcs[0].pos = Vector2(6.6, 4.6)
	ms.aseta(Vector2(6.2, 3.0))
	Input.action_press("sprint")
	await _paina("right", 36)
	Input.action_release("sprint")
	_ok(g.strawberries == ennen + 1 and ms.litistetty == 1, "kiireessä: marja litistyi")
	_ok(g.npcs[1].target == -1 and g.npcs[0].flee_t > 0.0, "rasvanappi kuuli (kohde %d) ja lähellä oleva säikähti (%.1f s)" % [g.npcs[1].target, g.npcs[0].flee_t])
	await _kuva("marjat_litistys")
	# Sama konttaajan silmistä: marja ja läntti lattialla edessä.
	_tyhjaa(Vector2(4.9, 3.0), 0.0)
	g._hall.set_fps(true)
	ms.aseta(Vector2(6.3, 2.75))
	await _ruutuja(3)
	for c: Node3D in g._hall.crawlers:
		c.visible = false
	await _kuva("marjat_fps")
	g._hall.set_fps(false)
	await _ruutuja(2)
	# Heitto: osuma huudattaa ja säikäyttää rasvanapin.
	_tyhjaa(Vector2(4.6, 3.0), 0.0)
	g.npcs[1].merge({"pos": Vector2(7.4, 3.0), "target": -1, "hunt_t": 20.0, "butter_t": 5.0}, true)
	await _paina("bell", 2)
	await _ruutuja(5)
	await _kuva("marjat_heitto")
	_ok(g.strawberries == ennen, "heitto vei marjan (%d)" % g.strawberries)
	var huuto := ""
	for i in 60:
		await get_tree().process_frame
		for q: Dictionary in g._puffs:
			if q.text == g.people[1].osuma:
				huuto = q.text
		if huuto != "":
			break
	_ok(huuto != "" and g.npcs[1].flee_t > 0.0 and g.npcs[1].target != -1, "osuma: \"%s\", rasvanappi pakenee %.1f s, uusi kohde %d" % [huuto, g.npcs[1].flee_t, g.npcs[1].target])
	await _ruutuja(4)
	await _kuva("marjat_osuma")
	await _paina("bell", 2)
	_ok(ms._lento.is_empty() and g.strawberries == ennen, "tyhjin käsin ei heitetä")
	# Ohi mennyt marja läiskähtää lattiaan.
	_tyhjaa(Vector2(2.0, 3.0), 0.0)
	g.nappi = -1
	g.strawberries = 1
	var l0: int = ms.litistetty
	await _paina("bell", 2)
	await _ruutuja(60)
	_ok(ms._lento.is_empty() and ms.litistetty == l0 + 1 and g.strawberries == 0, "ohi: läntti lattiassa")
	# Jahtaava rasvanappi litistää marjan itse.
	_tyhjaa(Vector2(2.0, 3.0), 0.0)
	g.nappi = 2
	g.npcs[2].merge({"pos": Vector2(6.0, 5.0), "target": -1, "hunt_t": 20.0, "butter_t": 0.0, "ang": PI, "goal": PI}, true)
	ms.aseta(Vector2(5.4, 4.9))
	for i in 90:
		await get_tree().process_frame
		if ms.litistetty > l0 + 1:
			break
	_ok(ms.litistetty == l0 + 2, "jahtaaja litisti marjan")
	# Kierroksen jälkeen lisää, enintään ENINTAAN.
	for i in 12:
		ms.lisaa(2)
	_ok(ms._marjat.size() <= ms.ENINTAAN and ms._marjat.size() >= 8, "marjoja enintään %d (%d)" % [ms.ENINTAAN, ms._marjat.size()])
	g.strawberries = 3
	g._end()
	_ok("litistynyttä mansikkaa" in String(g._end_lines[-1]), "loppulause: %s" % g._end_lines[-1])
	for c: Node3D in g._hall.crawlers:
		c.visible = false
	await get_tree().create_timer(1.1).timeout
	for c: Node3D in g._hall.crawlers:
		c.visible = false
	await _kuva("marjat_loppu")
	var tulos := {}
	g.finished.connect(func(r: Dictionary) -> void: tulos.merge(r))
	g._done(true)
	_ok(tulos.get("mansikat", -1) == 3, "aamun yhteenvetoon mansikoita %s" % tulos.get("mansikat", -1))
	g = null


## Video (--video): lattian mansikat ilman hahmoja (poiminta, litistys, heitto) ja kermamansikka neljästi.
func _mansikkavideo() -> void:
	await _uusi(true)
	g._lights_out()
	while g._mode != "pimea":
		await get_tree().process_frame
	_tyhjaa(Vector2(3.4, 3.0), 0.0)
	var ms: Node3D = g._mansikat
	for p: Vector2 in [Vector2(4.6, 3.0), Vector2(5.4, 3.1), Vector2(7.6, 3.0), Vector2(6.2, 2.0), Vector2(8.8, 4.4), Vector2(3.0, 5.0), Vector2(10.2, 3.2)]:
		ms.aseta(p)
	var fr := int(Engine.max_fps if Engine.max_fps > 0 else 30)
	await _ruutuja(fr)
	await _paina("right", fr * 5 / 2)
	await _ruutuja(fr / 2)
	Input.action_press("sprint")
	await _paina("right", fr * 9 / 5)
	Input.action_release("sprint")
	await _ruutuja(fr)
	g.npcs[1].merge({"pos": g.me.pos + Vector2(2.6, 0.0)}, true)
	await _paina("bell", 2)
	await _ruutuja(fr * 2)
	for e: Array in [["tero", false], ["katja", true], ["me", false], ["timo", true]]:
		if g._maisto != null:
			g._maisto_hiljaa(false)
			g._maisto.lopeta()
		_alusta(_indeksi(e[0]), e[1])
		await _aikaan(g._maisto.T.loppu - 0.02)
