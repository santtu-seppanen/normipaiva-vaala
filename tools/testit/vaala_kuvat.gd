extends Node3D
## Valentin Vaala -elokuvapäivät: matkagramofoni (matkagramofoni.gd), Veturitallin sali (veturitalli_sali.gd), mykkäelokuva (mykkafilmi.gd) ja
## säestyspeli (vaala_esitys.gd) ilman koko maailmaa.
## aja.sh tscn tools/testit/vaala_kuvat.tscn -- --osa=gramofoni
##   sali: talli joka suunnasta valot päällä ja esityksen aikana.
##   filmi: mykkäelokuvan kohtaukset värillisinä ja välitekstit (--kohtaus=raitti|varas|lava|soutu|kortit).
##   vaiheet: peli alusta loppuun ohjelman soittamana, kuva joka vaiheesta ja tarkistukset (jumi, löysä vieteri, väärä levy, neula ohi).
##   video: koko esitys (aja.sh --video), oikea levy joka kohtaukseen.
##   kiinteat: kädet eivät mene gramofonin, levylaatikon, pussien eivätkä lampun läpi missään vaiheessa, eikä yleisö toistensa tai penkkien läpi.
##   lasku: vasemman käden ote lautasella eri laskukulmilla vierekkäin.
##   hae: otteiden haku nivelrajoissa (--ote=levy|varsi|kampi).
##   gramofoni: laukku joka suunnasta, äänivarsi ja -rasia lähikuvina, levy, pussit.

const Sali := preload("res://scripts/veturitalli_sali.gd")
const Filmi := preload("res://scripts/mykkafilmi.gd")
const Gramofoni := preload("res://scripts/matkagramofoni.gd")
const Peli := preload("res://scripts/vaala_esitys.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")

var out := "user://vaala"
var vikoja := 0
var cam: Camera3D


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("vv_%s.png" % nimi))


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.trim_prefix(nimi + "=")
	return oletus


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	match _arg("--osa", "gramofoni"):
		"gramofoni":
			await _gramofoni()
		"sali":
			await _sali()
		"filmi":
			await _filmi()
		"hae":
			await _hae()
		"lasku":
			await _laskut()
		"kiinteat":
			await _kiinteat()
		"katsoja":
			await _katsoja()
		"kurotus":
			await _kurotus()
		"pussit":
			await _pussit()
		"vaiheet":
			await _vaiheet()
		"video":
			await _video()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _ymparisto(taso: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.45, 0.47)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.87, 0.92)
	env.ambient_light_energy = taso
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(silma, kohde)
	await _frames(3)
	await _snap(nimi)


func _gramofoni() -> void:
	_ymparisto(0.5)
	var l := SpotLight3D.new()
	l.light_energy = 5.0
	l.spot_range = 5.0
	l.shadow_enabled = true
	l.light_size = 0.05
	add_child(l)
	l.look_at_from_position(Vector3(-0.7, 1.3, 0.8), Vector3(0, 0.1, 0))
	S.laatikko(self, Vector3(2.4, 0.04, 1.4), Vector3(0, -0.02, 0), K.puu(Color(0.42, 0.28, 0.16), 0, 0.5))
	var t0 := Time.get_ticks_usec()
	var g := Gramofoni.rakenna(self)
	print("KG gramofoni %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	# Neula osuu uralle: sade(kulma(r)) = r ja kärki levyn pinnassa
	for r: float in [Gramofoni.URA.x, 0.08, Gramofoni.URA.y]:
		var karki: Vector3 = Gramofoni.varren_tf(Gramofoni.kulma(r), 0.0) * Vector3(0, -Gramofoni.NEULA_ALA, Gramofoni.VARSI)
		_ok(absf(Vector2(karki.x - Gramofoni.LAUTANEN.x, karki.z - Gramofoni.LAUTANEN.z).length() - r) < 0.0005 and absf(karki.y - Gramofoni.LEVYN_PINTA) < 0.0006, "neula säteellä %.1f mm, korkeus %.4f" % [r * 1000.0, karki.y])
	await _kuva("g1_tyhja", Vector3(0.52, 0.42, 0.62), Vector3(0, 0.17, -0.02), 34.0)
	var levy := Gramofoni.levy({"title": "KYLÄN JENKKA", "artist": "Nils ja Wilhelm Ekman", "vari": Color(0.45, 0.07, 0.07)}, 3)
	(g.lautanen as Node3D).add_child(levy)
	(g.varsi as Node3D).transform = Gramofoni.varren_tf(Gramofoni.kulma(0.108), 0.0)
	await _kuva("g2_soi", Vector3(-0.42, 0.55, 0.62), Vector3(0, 0.15, 0.0), 30.0)
	await _kuva("g3_rasia", Vector3(0.33, 0.27, 0.24), Vector3(0.105, 0.165, 0.055), 24.0)
	await _kuva("g4_rasia2", Vector3(-0.10, 0.26, 0.28), Vector3(0.10, 0.165, 0.04), 24.0)
	await _kuva("g5_etiketti", Vector3(0.0, 0.62, 0.20), Vector3(0, 0.14, 0.05), 24.0)
	(g.varsi as Node3D).transform = Gramofoni.varren_tf(Gramofoni.LEPO, Gramofoni.NOSTO)
	# Pelaajan suunta: veivi pelaajaan päin
	(g.juuri as Node3D).rotation.y = -PI / 2.0
	for i in 4:
		var p := Gramofoni.pussi(["JENKKA · Kylän jenkka", "POLKKA · Säkkijärven polkka", "VALSSI · Juhannusvalssi", "HIDAS · Muistoja Karpaateilta"][i], [Color(0.55, 0.42, 0.28), Color(0.62, 0.52, 0.38), Color(0.48, 0.38, 0.27), Color(0.60, 0.46, 0.30)][i], i)
		add_child(p)
		p.position = Vector3(-0.42, 0.004 + i * 0.032, 0.04 - i * 0.030)
		p.rotation = Vector3(deg_to_rad(-14.0), deg_to_rad(20.0), 0)
	await _kuva("g6_pelaaja", Vector3(-0.08, 0.50, 0.58), Vector3(-0.06, 0.12, 0.0), 58.0)
	(g.kampi as Node3D).rotation.x = deg_to_rad(-120.0)
	await _kuva("g7_veivi", Vector3(0.24, 0.32, 0.60), Vector3(0.03, 0.09, 0.17), 26.0)


func _tee_sali() -> Node3D:
	var t0 := Time.get_ticks_usec()
	var h := Sali.new()
	h.position = Vector3(2800, 0, 3600)
	add_child(h)
	print("KG sali %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	cam.environment = h.ymparisto
	if not h.valmis:
		await h.valmistui
	print("KG sali ja väki %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	return h


func _salikuva(h: Node3D, nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	await _kuva(nimi, h.to_global(silma), h.to_global(kohde), fov)


func _sali() -> void:
	var h: Node3D = await _tee_sali()
	await _frames(8)
	await _salikuva(h, "s1_edesta", Vector3(-3.4, 2.4, 7.4), Vector3(0.9, 1.5, -4.0), 62.0)
	await _salikuva(h, "s2_taakse", Vector3(-2.6, 1.9, -6.6), Vector3(1.4, 1.2, 3.0), 62.0)
	await _salikuva(h, "s3_projektori", Vector3(-0.55, 1.85, 0.75), Vector3(0.95, 1.65, 1.6), 44.0)
	var silma: Vector3 = Sali.POYTA + Vector3(0, Sali.POYTA_H, 0) + Basis(Vector3.UP, Sali.POYTA_YAW) * Vector3(-0.05, 0.5, 0.55)
	await _salikuva(h, "s4_pelaaja", silma, Sali.KANGAS + Vector3(0, -0.9, 0), 52.0)
	h.lamput(0.0, true)
	h.kone(1.0)
	var g := GradientTexture2D.new()
	g.width = 640
	g.height = 480
	h.kuva(g, 1.0, 1.0, 12, 0.6)
	await _frames(20)
	await _salikuva(h, "s5_pimea", silma, Sali.KANGAS + Vector3(0, -0.9, 0), 52.0)
	await _salikuva(h, "s6_pimea_yleiso", Vector3(-2.6, 1.9, -6.6), Vector3(1.4, 1.2, 3.0), 62.0)
	await _salikuva(h, "s7_pimea_takaa", Vector3(-3.4, 2.4, 7.4), Vector3(0.9, 1.5, -4.0), 62.0)
	h.naurakaa(1.0)
	await _frames(40)
	await _salikuva(h, "s8_nauru", Vector3(-1.4, 1.6, -6.3), Vector3(0.9, 1.05, -3.6), 46.0)
	h.naurakaa(0.0)
	h.lamput(1.0, true)
	h.taputtakaa(true)
	await _frames(50)
	await _salikuva(h, "s9_taputus", Vector3(-1.4, 1.6, -6.3), Vector3(0.9, 1.05, -3.6), 46.0)
	h.taputtakaa(false)
	await _frames(60)
	await _salikuva(h, "sa_kadet", Vector3(-0.9, 1.45, -6.1), Vector3(0.0, 0.75, -4.7), 40.0)
	await _salikuva(h, "sb_kadet2", Vector3(1.4, 1.75, -5.6), Vector3(2.0, 0.75, -3.7), 48.0)


## Filmin kuvat suoraan SubViewportista ilman kankaan varjostinta.
func _filmi() -> void:
	var t0 := Time.get_ticks_usec()
	var f := Filmi.new()
	add_child(f)
	await f.rakenna()
	print("KG filmi rakennettu %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var vain := _arg("--kohtaus", "")
	var ajat := {"raitti": [0.5, 4.0, 8.0, 10.5, 13.0, 16.2, 19.5], "varas": [1.5, 3.5, 5.5, 8.0, 10.0, 13.0, 15.5, 17.5, 20.6], "lava": [1.0, 4.0, 8.0, 12.5, 15.0, 18.0, 21.0], "soutu": [1.0, 5.0, 10.0, 12.6, 14.0, 17.0, 21.0]}
	for o: Dictionary in f.osat:
		if vain != "" and vain != "kortit" and o.id != vain:
			continue
		if (vain == "kortit") != (o.tyyppi != "kohtaus"):
			continue
		for t: float in (ajat[o.id] if o.tyyppi == "kohtaus" else ([0.2, 5.0] if o.tyyppi == "alku" else [0.2])):
			# Pari sekuntia ennen hetkeä filmin tahdissa: animaatiot ja koiran suunta ehtivät mukaan
			for k in 24:
				f.aika = float(o.alku) + maxf(t - (23 - k) / 60.0, 0.0)
				f.paivita()
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			f.vp.get_texture().get_image().save_png(out.path_join("vf_%s_%s_%04.1f.png" % [o.tyyppi, o.id, t]))


# --- Peli -----------------------------------------------------------------------------------------------------------------------------------------

var g: Node3D
var sali: Node3D


## Tyhjä filmi otteiden hakuun: peli tarvitsee vain järjestyksen ja ajan.
func _peli(filmi := true, siemen := 5) -> void:
	if sali == null:
		sali = Sali.new()
		sali.position = Vector3(2800, 0, 3600)
		if not filmi:
			sali.filmi = Filmi.new()
			sali.filmi.vp = SubViewport.new()
			sali.filmi.add_child(sali.filmi.vp)
		add_child(sali)
		if not filmi:
			sali.add_child(sali.filmi)
	g = Peli.new()
	g.sali = sali
	g.bot = true
	g.siemen = siemen
	g.paiva = int(_arg("--paiva", "27"))
	sali.poyta.add_child(g)


func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


func _nojaus(lr: String) -> float:
	var h: Node3D = g._omat.hahmo
	return (h.transform * (g._omat._olat[lr] as Vector3)).distance_to(g._omat.olka(lr, g.eye, g.kumarrus))


func _asetu(kulma: String) -> void:
	var r: Array = g._rajaukset()[kulma]
	g._silma = r[0]
	g._katsekohde = r[1]
	g._fov = r[2]
	g.eye = r[0]
	var a: Vector2 = g._aim_to(r[1])
	g._yaw = PI + wrapf(a.x - PI, -PI, PI)
	g._pitch = a.y


## Käden pisteistä (sormet ja kämmen) syvin kohta gramofonin laukun tai pöydän sisällä (m).
func _sisalla(lr: String) -> float:
	var syva := 0.0
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, ["hand" + lr, "index_01" + lr, "index_02" + lr, "index_03" + lr, "middle_01" + lr, "middle_02" + lr, "middle_03" + lr, "ring_01" + lr, "ring_02" + lr, "ring_03" + lr, "pinky_01" + lr, "pinky_02" + lr, "pinky_03" + lr, "thumb_01" + lr, "thumb_02" + lr, "thumb_03" + lr, "lowerarm" + lr]):
		var z := absf(p.z - Peli.GRAMMARI.z)
		if absf(p.x) < 0.2025 and z < 0.145:
			syva = maxf(syva, minf((0.137 if absf(p.x) > 0.193 or z > 0.136 else 0.115) - p.y, minf(0.2025 - absf(p.x), 0.145 - z)))
		if p.z < 0.165 and absf(p.x) < 0.65:
			syva = maxf(syva, minf(-p.y, 0.165 - p.z))
	return syva


func _kohteet(ote: String) -> Array:  # [[rajaus, käsi, asento], ...]
	match ote:
		"varsi":
			var out := []
			for a: float in [Gramofoni.LEPO, Gramofoni.kulma(0.12), Gramofoni.kulma(0.09), Gramofoni.kulma(0.065)]:
				g._a = a
				g._nosto = 1.0 if a == Gramofoni.LEPO else 0.0
				(g._g.varsi as Node3D).transform = g._varren_tf()
				out.append(["varsi", "_r", g.varsiote()])
			return out
		"kampi":
			var out := []
			for i in 6:
				out.append(["veivi", "_r", g.kampiote(i * TAU / 6.0)])
			return out
	return [["valinta", "_l", g.levyote(g._levy_pussissa(0, Peli.NOUSU))], ["valinta", "_l", g.levyote(g._levy_pussissa(3, Peli.NOUSU))], ["valinta", "_l", g.levyote(g._levyn_matka(1, 1.0))],
		["valinta", "_l", g.levyote(g._levyn_matka(1, 1.5))], ["varsi", "_l", g.levyote(g._levyn_matka(1, 2.0))], ["varsi", "_l", g.levyote(g._levyn_matka(1, 3.0))]]


func _hae() -> void:
	_peli(false)
	await _frames(4)
	g._peitto.visible = false
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	for ote: String in _arg("--ote", "levy,varsi,kampi").split(","):
		var l := []
		var lasku: Array = [30.0, 50.0, 70.0, 90.0, 110.0] if ote == "levy" else [0.0]
		var kallistukset: Array = [0.6, 0.85, 1.1] if ote == "kampi" else [0.0, 0.6, 1.2]
		var kyyn := [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.7, 0.6, 0.3), Vector3(0.9, 0.0, 0.6)]
		var raja := 5.0 if ote == "kampi" else 1.6
		for la: float in lasku:
			g.lasku_kulma = deg_to_rad(la)
			for kall: float in kallistukset:
				for kaanto in (1 if ote == "kampi" else 2):
					var kohteet := _kohteet(ote)
					for i in 24:
						var o: Dictionary = g.tee_ote(ote, i, kaanto, kall, kyyn[0], kohteet[0][1]) if ote == "kampi" else {}
						if ote != "kampi":
							var av := "%s%d%.1f" % [ote, kaanto, kall]
							if not _pohjat.has(av):
								_pohjat[av] = g.tee_ote(ote, 0.0, kaanto, kall, kyyn[0], kohteet[0][1])
							o = (_pohjat[av] as Dictionary).duplicate()
							o.kasi = Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), Vector3.ZERO) * (o.kasi as Transform3D)
						for ky: Vector3 in kyyn:
							o.kyynar = ky
							var pahin := 0.0
							var virheet := []
							for q: Array in kohteet:
								_asetu(q[0])
								g._omat.paivita(g.kumarrus, {q[1]: [o, q[2]]})
								h.refresh_pose()
								var v := _virhe(q[1], o, q[2]) + _nojaus(q[1]) * 3.0
								virheet.append(v)
								pahin = maxf(pahin, v)
								if pahin > raja:
									break
							if ote == "levy" and pahin <= raja:  # ranne levyn ulkopuolelle lautasella: käsi ei peitä levyä
								var ranne: Vector3 = (kohteet[5][2] as Transform3D) * (o.kasi as Transform3D).origin
								var r := Vector2(ranne.x, ranne.z).distance_to(Vector2(g.levyt[1].levy.transform.origin.x * 0.0 + kohteet[5][2].origin.x, kohteet[5][2].origin.z) - Vector2(kohteet[5][2].basis.y.x, kohteet[5][2].basis.y.z) * Peli.REUNA)
								pahin += maxf(0.0, 0.185 - r) * 14.0
							if pahin <= raja:
								l.append([pahin, la, kall, kaanto, i, ky, virheet, o.duplicate()])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG ote %s: %d kelvollista" % [ote, l.size()])
		var hyvat := []
		var valitut: Array = l.slice(0, 60)
		if ote == "levy":  # 12 parasta kutakin laskukulmaa kohden
			valitut = []
			for la: float in lasku:
				valitut.append_array(l.filter(func(q: Array) -> bool: return q[1] == la).slice(0, 12))
		for q: Array in valitut:
			g.lasku_kulma = deg_to_rad(q[1])
			var sis := 0.0
			for k: Array in _kohteet(ote):
				_asetu(k[0])
				g._omat.paivita(g.kumarrus, {k[1]: [q[7], k[2]]})
				h.refresh_pose()
				sis = maxf(sis, _sisalla(k[1]))
			hyvat.append([q[0] + sis * 30.0, sis * 1000.0] + q)
		hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for q: Array in hyvat.slice(0, 40 if ote == "levy" else 10):
			print("KG   hinta %.2f läpi %.1f mm virhe %.2f lasku %.0f kallistus %.1f kääntö %d kierto %d kyynär %s  %s" % [q[0], q[1], q[2], q[3], q[4], q[5], q[6], q[7], (q[8] as Array).map(func(v: float) -> String: return "%.2f" % v)])
		for j in mini(3, hyvat.size()):
			var q: Array = hyvat[j * (1 if hyvat.size() < 12 else 4)]
			g.lasku_kulma = deg_to_rad(q[3])
			var n := 0
			for k: Array in _kohteet(ote):
				_asetu(k[0])
				if ote == "levy":
					(g.levyt[1].levy as Node3D).transform = k[2] * g.levyote(Transform3D()).affine_inverse()
				elif ote == "varsi":
					g._a = [Gramofoni.LEPO, Gramofoni.kulma(0.12), Gramofoni.kulma(0.09), Gramofoni.kulma(0.065)][n]
					g._nosto = 1.0 if n == 0 else 0.0
					(g._g.varsi as Node3D).transform = g._varren_tf()
				else:
					(g._g.kampi as Node3D).rotation.x = -n * TAU / 6.0
				g._omat.paivita(g.kumarrus, {k[1]: [q[9], k[2]]})
				g._cam.current = true
				g.super_kamera()
				if n in [0, 2, 3, 5] or ote == "varsi":
					await _snap("hae_%s_%d_%d" % [ote, j, n])
				n += 1


var _pohjat := {}


## Vartalon kurotus (cm), kun levy i kulkee pussista lautaselle: iso kurotus tuo rintakehän kuvaan.
func _kurotus() -> void:
	_peli(false)
	await _frames(4)
	g._peitto.visible = false
	g.set_process(false)
	var o: Dictionary = g.tee_ote("levy", NAN, -1, NAN, Vector3.ZERO, "_l")
	for i in 4:
		var t := ""
		for q: Array in [["valinta", 0.0], ["otto", 0.5], ["otto", 1.0], ["otto", 1.3], ["valinta", 1.6], ["valinta", 2.0], ["varsi", 3.0]]:
			_asetu(q[0])
			var l: Transform3D = g._levyn_matka(i, q[1])
			for j in 4:
				(g.levyt[j].levy as Node3D).transform = g._levy_pussissa(j, 0.0)
			(g.levyt[i].levy as Node3D).transform = l
			g._omat.paivita(g.kumarrus, {"_l": [o, g.levyote(l)]})
			g._omat.hahmo.refresh_pose()
			t += "  %s %.1f: %.1f (%.2f)" % [q[0], q[1], _nojaus("_l") * 100.0, _virhe("_l", o, g.levyote(l))]
			if i in [0, 3] and q[1] in [0.0, 1.0, 1.3, 2.0]:
				g._cam.current = true
				g.super_kamera()
				await _snap("kurotus_%d_%d" % [i, q[1] * 10])
		print("KG   levy %d:%s" % [i, t])


const KASI := ["hand", "index_01", "index_02", "index_03", "middle_01", "middle_02", "middle_03", "ring_01", "ring_02", "ring_03", "pinky_01", "pinky_02", "pinky_03", "thumb_01", "thumb_02", "thumb_03", "lowerarm"]
var _syvin := {}  # esine -> [syvyys (m), vaihe, käsi]


func _mittaa() -> void:
	var vaihe := "%s %s %.2f, veivi %.2f, liuku %s->%s %.2f" % [g.phase(), g.tyo(), g._tt, fposmod(g._kampi, TAU), g._liuku["_r"].get("mista", ""), g._liuku["_r"].avain, g._liuku["_r"].t]
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr):
			continue
		var kurotus := _nojaus(lr)
		if kurotus > float(_syvin.get("kurotus", [0.0])[0]):
			_syvin["kurotus"] = [kurotus, vaihe, lr]
		var luut := {}
		for luu: String in KASI:
			for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, [luu + lr]):
				luut[p] = luu
		for p: Vector3 in luut:
			var s := {}
			if absf(p.x) < 0.2025 and absf(p.z - Peli.GRAMMARI.z) < 0.145:
				s["laukku"] = minf((0.137 if absf(p.x) > 0.193 or absf(p.z - Peli.GRAMMARI.z) > 0.136 else 0.115) - p.y, minf(0.2025 - absf(p.x), 0.145 - absf(p.z - Peli.GRAMMARI.z)))
			if p.z < 0.165 and absf(p.x) < 0.65:
				s["pöytä"] = minf(-p.y, 0.165 - p.z)
			var b := Basis(Vector3.UP, Peli.PUSSI_YAW)
			var q := b.inverse() * (p - Vector3(Peli.LAATIKKO.x, 0, Peli.LAATIKKO.z)) + Vector3(0, 0, Peli.PUSSI_VALI * 1.5 + 0.012)
			s["laatikko"] = minf(minf(0.155 - absf(q.x), 0.05 - q.y), (Peli.PUSSI_VALI * 3.0 + 0.095) / 2.0 - absf(q.z))
			for i in 4:
				var u: Vector3 = g._pussin_tf(i).affine_inverse() * p
				if u.z > 0.0 and u.z < 0.005:
					s["pussi"] = maxf(s.get("pussi", 0.0), minf(0.131 - absf(u.x), minf(u.y, Gramofoni.HOLKKI.y - u.y)))
			var kupu := Vector3(0.315 - 0.245, 0.300, -0.300 + 0.085)
			s["lamppu"] = 0.056 - p.distance_to(kupu)
			for k: String in s:
				if s[k] > float(_syvin.get(k, [0.0])[0]):
					_syvin[k] = [s[k], "%s, %s %s" % [vaihe, luut[p], p], lr]
	# Rintakehä kuvassa: korkein piste kuvan alareunasta (px)
	var kam: Camera3D = g._cam
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, ["spine_01", "spine_02", "spine_03"]):
		var w: Vector3 = g.to_global(p)
		if not kam.is_position_behind(w):
			var r := kam.unproject_position(w)
			if r.x > 0.0 and r.x < 1280.0 and r.y > 0.0 and 720.0 - r.y > float(_syvin.get("vartalo", [0.0])[0]):
				_syvin["vartalo"] = [720.0 - r.y, vaihe, ""]


## Koko esityksen kädet ruutu ruudulta; yleisön läpimenot valot päällä, katse soittajassa ja taputtaessa.
func _kiinteat() -> void:
	_peli()
	await _alkuun()
	var asento: Script = load("res://tools/testit/asento.gd")
	for q: Array in [["katsoo kangasta", Callable()], ["katsoo soittajaa", func() -> void: sali.katsokaa(sali.to_local(g.to_global(Vector3(0, 0.35, 0.5))), 1.0)],
		["taputtaa", func() -> void: sali.taputtakaa(true)], ["nauraa", func() -> void:
			sali.taputtakaa(false)
			sali.katsokaa(Vector3.ZERO, 0.0)
			sali.naurakaa(1.0)
			sali.keinukaa(1.0, 0.6)]]:
		if (q[1] as Callable).is_valid():
			(q[1] as Callable).call()
		await _pelaa(func() -> bool: return false, 1.6, false)
		for n: String in sali.yleiso:
			var v: int = asento.solids(sali.yleiso[n], sali)
			if v > 0:
				print("TESTI VIKA %s %s: %d läpimenoa" % [n, q[0], v])
				vikoja += 1
	sali.naurakaa(0.0)
	sali.keinukaa(0.0, 0.5)
	g.press()
	for i in int(125.0 * 60.0):
		_soittaja()
		await get_tree().process_frame
		if g._omat.hahmo.visible and (i % 3 == 0):
			_mittaa()
		if g.phase() == "loppu" and g._vt > 3.0:
			break
	for k: String in ["laukku", "pöytä", "laatikko", "pussi", "lamppu"]:
		var x: Array = _syvin.get(k, [0.0, "", ""])
		_ok(float(x[0]) < 0.006, "%s: syvin %.1f mm (%s %s)" % [k, x[0] * 1000.0, x[1], x[2]])
	var ku: Array = _syvin.get("kurotus", [0.0, "", ""])
	print("KG   vartalon kurotus %.1f cm (%s %s)" % [ku[0] * 100.0, ku[1], ku[2]])
	var va: Array = _syvin.get("vartalo", [0.0, "", ""])
	_ok(float(va[0]) < 40.0, "rintakehä näkyy kuvan alareunassa %.0f px (%s)" % [va[0], va[1]])


## Vasen käsi pussissa i: mitkä osat menevät pussin k tason läpi, eri nostoilla.
func _pussit() -> void:
	_peli(false)
	await _frames(4)
	g._peitto.visible = false
	g.set_process(false)
	var o: Dictionary = g.tee_ote("levy", NAN, -1, NAN, Vector3.ZERO, "_l")
	_asetu("valinta")
	for nosto: float in [Peli.NOUSU, 0.04, 0.055]:
		for i in 4:
			var l: Transform3D = g._levy_pussissa(i, nosto)
			for j in 4:
				(g.levyt[j].levy as Node3D).transform = g._levy_pussissa(j, 0.0)
			(g.levyt[i].levy as Node3D).transform = l
			g._omat.paivita(g.kumarrus, {"_l": [o, g.levyote(l)]})
			g._omat.hahmo.refresh_pose()
			var t := ""
			for luu: String in KASI:
				for k in 4:
					var syva := 0.0
					for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, [luu + "_l"]):
						var u: Vector3 = g._pussin_tf(k).affine_inverse() * p
						if u.z > 0.0 and u.z < 0.005:
							syva = maxf(syva, minf(0.131 - absf(u.x), minf(u.y, Gramofoni.HOLKKI.y - u.y)))
					if syva > 0.001:
						t += " %s/%d %.0f" % [luu, k, syva * 1000.0]
			print("KG   nosto %.3f levy %d:%s" % [nosto, i, t])
			g._cam.current = true
			g.super_kamera()
			if nosto != 0.04:
				await _snap("pussi_%d_%d" % [nosto * 1000, i])


## Yksi katsoja läheltä (--nimi=Toivo); terästä olevat osat magentana (--varita=1).
func _katsoja() -> void:
	_peli(false)
	await _frames(30)
	g.visible = false
	g._layer.visible = false
	var o: Node3D = sali.yleiso[_arg("--nimi", "Toivo")]
	for mi: MeshInstance3D in sali.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.mesh.get_class() in ["ArrayMesh", "CylinderMesh"] or mi.skin != null:
			continue
		var n := 0
		var ala := Vector3.ONE * 99.0
		var yla := Vector3.ONE * -99.0
		for v: Vector3 in mi.mesh.get_faces():
			var q: Vector3 = sali.to_local(mi.to_global(v)) - sali.to_local(o.global_position)
			if absf(q.x) < 0.14 and absf(q.z) < 0.14 and q.y > 1.05 and q.y < 1.5:
				n += 1
				ala = ala.min(q)
				yla = yla.max(q)
		if n > 0:
			print("KG   lähellä: %s %s %d pistettä %s .. %s aine %s" % [mi.name, mi.get_parent().name, n, ala, yla, mi.material_override])
	if _arg("--varita", "") != "":
		for mi: MeshInstance3D in sali.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is CylinderMesh or String(mi.name).contains("yhd") or mi.name == "@MeshInstance3D@518":
				mi.material_override = K.hehku(Color(1, 0, 1), 1.0)
	for q: Array in [["edesta", Vector3(0.25, 1.35, -0.9)], ["sivu", Vector3(0.9, 1.3, 0.0)], ["takaa", Vector3(0.3, 1.45, 0.9)]]:
		cam.current = true
		cam.fov = 45.0
		cam.look_at_from_position(o.global_position + q[1], o.global_position + Vector3(0, 1.15, 0))
		await _snap("katsoja_" + q[0])


func _laskut() -> void:
	_peli(false)
	await _frames(4)
	g._peitto.visible = false
	g.set_process(false)
	for la: float in [55.0, 68.0, 80.0, 95.0]:
		g.lasku_kulma = deg_to_rad(la)
		for q: Array in [["valinta", 1.6], ["varsi", 2.0], ["varsi", 3.0]]:
			_asetu(q[0])
			var l: Transform3D = g._levyn_matka(1, q[1])
			(g.levyt[1].levy as Node3D).transform = l
			var o: Dictionary = g.tee_ote("levy", NAN, -1, NAN, Vector3.ZERO, "_l")
			g._omat.paivita(g.kumarrus, {"_l": [o, g.levyote(l)]})
			g._omat.hahmo.refresh_pose()
			print("KG   lasku %d vaihe %.1f virhe %.2f" % [la, q[1], _virhe("_l", o, g.levyote(l))])
			g._cam.current = true
			g.super_kamera()
			await _snap("lasku_%d_%d" % [la, q[1] * 10])


var _bt := 0.0
var _taitava := true  # soittaja veivaa ja vaihtaa levyn ajoissa


## Tuleva tai nykyinen kohtaus: siihen sopiva levy.
func _tavoite() -> String:
	var f: Node = g.filmi
	for o: Dictionary in f.osat:
		if o.id != "" and f.aika < float(o.alku) + float(o.kesto) - 0.05:
			return f.KOHTAUKSET[o.id][0]
	return ""


## Ohjelman soittama askel: valitsee, asettaa, laskee neulan, veivaa ja tönäisee kuten pelaaja.
func _soittaja() -> void:
	_bt += g.askel
	var t := _tavoite()
	if g.phase() != "esitys" or t == "":
		return
	match g.tyo():
		"valinta":
			if _bt > 0.42:
				_bt = 0.0
				if g.levyt[g.valittu].laji != t:
					g.sivulle(1)
				else:
					g.press()
		"varsi":
			g.syote = 1.0 if g.neula_r() > Gramofoni.URA.x - 0.0025 else 0.0
			if g.syote == 0.0 and g._tt > 0.5:
				g.press()
		"soi":
			g.syote = 0.0
			if g.levyt[g._soi_i].laji != t:
				g.press()
			elif g._jumissa and g._jumi_t > 0.3:
				g.tonaise()
			elif _taitava and _bt > 0.24 and (g.vieteri < 0.5 or (_veivaa_nyt and g.vieteri < 0.9)):
				_bt = 0.0
				_veivaa_nyt = true
				g.sivulle(1 if posmod(roundi(g._kampi_kohde / PI), 2) == 0 else -1)
			elif g.vieteri >= 0.9:
				_veivaa_nyt = false


var _veivaa_nyt := false


## Pelaa kunnes ehto täyttyy tai s sekuntia on kulunut; true, kun ehto täyttyi.
func _pelaa(ehto: Callable, s: float, soittaja := true) -> bool:
	for i in int(s / g.askel):
		if ehto.call():
			return true
		if soittaja:
			_soittaja()
		await get_tree().process_frame
	return ehto.call()


func _alkuun() -> void:
	var t0 := Time.get_ticks_msec()
	var ok: bool = await _pelaa(func() -> bool: return g.phase() == "alku", 60.0)
	_ok(ok, "sali ja filmi valmiit %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))


func _pk(nimi: String) -> void:
	if nimi in ["02_valinta", "11_soitto", "12_veivi2", "13_jumi"]:
		var ylin := 9999.0
		var alin := 0.0
		for i in 16:
			var y: float = g._cam.unproject_position(g.to_global(Peli._grammari() * Gramofoni.LAUTANEN + Vector3(cos(i * TAU / 16.0), 0, sin(i * TAU / 16.0)) * Gramofoni.LEVY_R)).y
			ylin = minf(ylin, y)
			alin = maxf(alin, y)
		print("KG   rajaus %s: kangas %s levy y %d..%d fov %.1f" % [g._rajaus, g.filmin_alue(), ylin, alin, g._cam.fov])
	await _snap("p_" + nimi)
	print("KG   %s: %s/%s aika %.1f vieteri %.2f nopeus %.2f neula %.1f mm levy %s" % [nimi, g.phase(), g.tyo(), g.filmi.aika, g.vieteri, g.nopeus, g.neula_r() * 1000.0, g._soi_i])


func _vaiheet() -> void:
	_peli()
	await _frames(20)
	await _pk("00_odotus")
	await _alkuun()
	await _pelaa(func() -> bool: return g._vt > 1.6, 4.0)
	await _pk("01_alku")
	g.press()
	await _pelaa(func() -> bool: return g._vt > 1.8, 4.0, false)
	await _pk("02_valinta")
	var ennen: int = g.valittu
	g.sivulle(1)
	_ok(g.valittu == posmod(ennen + 1, 4), "D vaihtaa levyä")
	await _pelaa(func() -> bool: return false, 0.4, false)
	await _pk("03_valinta2")
	await _pelaa(func() -> bool: return g.tyo() == "paalle" and g._tt > 0.45, 12.0)
	for q: Array in [["04_ylos", 0.60], ["05_yli", 0.92], ["06_lasku", 1.30], ["07_lautasella", 1.62]]:
		await _pelaa(func() -> bool: return g._tt >= q[1], 3.0, false)
		await _pk(q[0])
	await _pelaa(func() -> bool: return g.tyo() == "varsi" and g._tt > 0.4, 3.0, false)
	await _pk("08_varsi")
	# Neula levyn ohi: raapaisu ja uusi yritys
	g.press()
	await _pelaa(func() -> bool: return g.tyo() == "varsi" and g._tt < 0.3, 2.0, false)
	_ok(g.tyo() == "varsi" and not g.soi(), "neula ohi levyn: varsi nousee takaisin")
	await _pelaa(func() -> bool: return false, 0.5, false)
	await _pk("09_ohi")
	await _pelaa(func() -> bool: return g.tyo() == "lasku", 4.0)
	await _pelaa(func() -> bool: return g.soi(), 2.0, false)
	_ok(g.soi() and g._soitin.playing, "levy soi")
	await _pk("10_soi")
	await _pelaa(func() -> bool: return g._tt > 1.6, 3.0, false)
	await _pk("11_soitto")
	var v0: float = g.vieteri
	for i in 5:
		g.sivulle(1 if posmod(roundi(g._kampi_kohde / PI), 2) == 0 else -1)
		await _pelaa(func() -> bool: return false, 0.2, false)
		if i in [1, 2, 4]:
			await _pk("12_veivi%d" % i)
	_ok(g.vieteri > v0 + 0.12, "veivaus kiristää vieteriä %.2f -> %.2f" % [v0, g.vieteri])
	var v1: float = g.vieteri
	var kohde: float = g._kampi_kohde
	g.sivulle(1 if posmod(roundi(kohde / PI), 2) != 0 else -1)
	_ok(is_equal_approx(g._kampi_kohde, kohde) and is_equal_approx(g.vieteri, v1), "sama puoli kahdesti ei veivaa")
	# Jumi
	var jumi: bool = await _pelaa(func() -> bool: return g._jumissa, 60.0)
	_ok(jumi, "levy jää jumiin kohdassa %.1f s" % g.filmi.aika)
	await _pelaa(func() -> bool: return false, 0.5, false)
	await _pk("13_jumi")
	g.tonaise()
	await _pelaa(func() -> bool: return g._tonaisy > 0.24, 2.0, false)
	await _pk("14_tonaisy")
	await _pelaa(func() -> bool: return not g._jumissa, 1.0, false)
	_ok(not g._jumissa, "tönäisy irrottaa neulan")
	# Kohtaus vaihtuu: varsi pois, levy takaisin pussiin
	await _pelaa(func() -> bool: return g.tyo() == "pois", 40.0)
	for q: Array in [["15_pois", 0.45], ["16_pois", 0.95], ["17_pois", 1.40], ["18_pois", 1.95]]:
		await _pelaa(func() -> bool: return g._tt >= q[1], 3.0, false)
		await _pk(q[0])
	await _pelaa(func() -> bool: return g.soi(), 12.0)
	_ok(g.soi(), "uusi levy soi %.1f s kohtauksen alusta" % (g.filmi.aika - float(g.filmi.osa().alku)))
	for id: String in g.kohtaukset:
		print("KG   %s %.2f" % [id, g._osuus(id)])
	# Löysä vieteri
	g.vieteri = 0.10
	await _pelaa(func() -> bool: return g.nopeus < 0.4, 6.0, false)
	_ok(g.nopeus < 0.45 and g._soitin.pitch_scale < 0.45, "löysä vieteri hidastaa levyä, nopeus %.2f" % g.nopeus)
	await _pk("19_vasyy")
	g.vieteri = 0.8
	# Väärä levy viimeisessä kohtauksessa
	var loppu: Dictionary = g.filmi.osat[-2]
	g.filmi.aika = float(loppu.alku) + 1.0
	await _pelaa(func() -> bool: return g._vaarin > 3.4, 9.0, false)
	_ok(g._vaarin > 3.0, "väärä levy huomataan")
	await _pk("20_vaara")
	g.filmi.aika = float(g.filmi.osat[-1].alku) + 1.0
	await _pelaa(func() -> bool: return g.phase() == "loppu", 9.0, false)
	await _pelaa(func() -> bool: return g._vt > 2.6, 4.0, false)
	await _pk("21_loppu")
	var tu: Dictionary = g.tulos()
	_ok(not tu.quit and tu.osuus >= 0.0 and tu.osuus <= 1.0 and tu.kohtaukset.size() == 4, "tulos %s" % tu)
	var loppui := [false]
	g.finished.connect(func() -> void: loppui[0] = true)
	g.press()
	await _frames(3)
	_ok(loppui[0], "peli sulkeutui")


func _video() -> void:
	_peli()
	g.askel = 1.0 / 30.0  # videon kuvataajuus: musiikki ja liike samassa tahdissa
	await _alkuun()
	await _pelaa(func() -> bool: return g._vt > 2.5, 4.0)
	g.press()
	await _pelaa(func() -> bool: return g.phase() == "loppu" and g._vt > 6.0, 150.0)
	print("KG tulos %s" % [g.tulos()])
