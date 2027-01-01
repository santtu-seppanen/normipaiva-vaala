extends Node3D
## Suihkupeli (scripts/suihku_game.gd) Paapelin mökin pesuhuoneessa ilman muuta peliä: pelin oma kamera, jokainen vaihe kuvana.
## Ajo: tools/testit/aja.sh tscn tools/testit/suihku.tscn [--osa=kuvat,kulku,haku,nuppi,nuppihaku] (oletus kuvat ja kulku;
## haku etsii käsien IK:n pole-vihjeet ja kohteen siirrot, HAKU_VAIN=<asento> rajaa; nuppi kuvaa termostaatin säädön
## suihkun alla ja sivussa: ote, lähikuvaikkuna ja läpimenot; nuppihaku etsii säädön käännöksen, askeleen ja otteen,
## NHAKU_SIVUSSA=1 sivussa)
## Kuvat: alku, sivussa, jokaisen kohdan hankaus (pesu_<kohta>), huuhtelu vaahdossa, kuuma, kylmä, huutokupla ja loppu.
## Lisäksi suurennokset hahmosta. Läpimenot (Asento.solids) jokaisessa hankausasennossa: rivi LAPIMENOT suihku.
## Kulku: botti pelaa pelin läpi (kaikki pestyt) ja toisen kerran pallit unohtaen: rivit SUIHKU kulku.

const Interior := preload("res://scripts/mokki_interior.gd")
const SuihkuGame := preload("res://scripts/suihku_game.gd")
const B := preload("res://scripts/build.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://suihku"
var _int: Node3D
var _g: Node3D
var _tulos: Dictionary = {}
var _huudot: Array = []
var _osat := ["kuvat", "kulku"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		out = args[0]
	for a: String in args:
		if a.begins_with("--osa="):
			_osat = Array(a.trim_prefix("--osa=").split(","))
	DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	_env()
	_int = Interior.new()
	add_child(_int)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	_aja.call_deferred()


func _env() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)


func _uusi(ohjattu: bool) -> Node3D:
	var g := SuihkuGame.new()
	g.testi_ohjaus = ohjattu
	g.autopilot = not ohjattu
	g.nayta = [_int.portal_extras]
	g.huutelijat = [{"nimi": "Santtu", "paikka": _int.to_global(Vector3(2.0, 1.6, 0.5)), "mista": "tuvasta"}]
	g.finished.connect(func(r: Dictionary) -> void: _tulos = r)
	g.huuto.connect(func(nimi: String, t: String) -> void: _huudot.append("%s: %s" % [nimi, t]))
	_int.suihku_node.add_child(g)
	_g = g
	return g


func _aja() -> void:
	for i in 10:
		await get_tree().process_frame
	var vikoja := 0
	var lapi := 0
	if "haku" in _osat:
		await _haku()
	if "nuppihaku" in _osat:
		await _nuppihaku()
	if "otehaku" in _osat:
		await _otehaku()
	if "harjahaku" in _osat:
		await _harjahaku()
	if "nuppi" in _osat:
		lapi += await _nuppi()
	if "kuvat" in _osat:
		lapi += await _kuvat()
	if "kulku" in _osat:
		vikoja += await _kulku()
	if lapi > 0:
		print("TESTI VIKA suihku: %d läpimenoa tai kuvavikaa" % lapi)
	print("SUIHKU %d vikaa" % vikoja)
	get_tree().quit()


## Hankaavan käden kämmenen asento (kadet-rivin paino ja sormet, rivit joissa ne on): kierretään sormien ympäri ja
## kallistetaan sormia, ja mitataan nivelrajaukset pelin omilla ruuduilla (hankausliike ja läpimenokorjaus mukana).
## Rivit OTEHAKU <asento> <käsi> rajaukset, ranteen ero ja kulma alkuperäisestä; paras lopuksi (OTEHAKU PARAS).
func _otehaku() -> void:
	var g := _uusi(true)
	g._piikki_t = 999.0
	g._alla_kohde = 0.0
	await _odota(2.0)
	get_viewport().disable_3d = true
	var vain := OS.get_environment("HAKU_VAIN")
	for avain: String in g.kadet:
		if vain != "" and not avain.begins_with(vain):
			continue
		var id := avain.trim_suffix("_o").trim_suffix("_v")
		g._valittu = g._indeksi(id)
		g.testi_puoli = 1.0 if avain.ends_with("_v") else -1.0 if avain.ends_with("_o") else 0.0
		g._hankaa = true
		await _odota(1.0)
		var siirto_tapa := OS.get_environment("OTEHAKU_TAPA") == "siirto"
		for k: Array in g.kadet[avain]:
			var suunnattu := k.size() >= 7  # kämmenen asento rivillä (muuten animaation mukaan)
			if not suunnattu and not siirto_tapa:
				continue
			var lr: String = k[0]
			if OS.get_environment("OTEHAKU_KASI") not in ["", lr]:  # OTEHAKU_KASI=l tai r: vain toinen käsi
				continue
			var p0: Vector3 = k[5] if suunnattu else Vector3.UP
			var s0: Vector3 = (k[6] as Vector3).normalized() if suunnattu else Vector3.FORWARD
			var a1 := s0.cross(p0).normalized()  # kallistusakselit: kämmenen taso ja sen normaali
			var a2 := s0.cross(a1).normalized()
			var tulokset := []
			var c0: Vector3 = k[2]
			var w0: float = k[4]
			var pole0: Vector3 = k[3]
			# OTEHAKU_TAPA=siirto: kämmen ennallaan, haetaan hankausliikkeen koko (kadet-rivin 5. arvo) ja kohteen siirto.
			var yhd := []
			if siirto_tapa:
				for vapaa: bool in ([true, false] if suunnattu else [true]):  # vapaa: kämmenen asento animaatiosta (ei set_ik_orient)
					for w: float in ([0.5, 0.25] if w0 > 0.0 else [w0]):
						for dx: float in ([0.0, 0.03, 0.06] if suunnattu else [-0.03, 0.0, 0.03]):
							for dy: float in [0.0, -0.03]:
								for dp: Vector3 in ([Vector3.ZERO, Vector3(0, -0.15, 0), Vector3(0, 0, -0.15), Vector3(-0.15, 0, 0)] if suunnattu else
										[Vector3.ZERO, Vector3(0, -0.15, 0), Vector3(0, 0, -0.15), Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), Vector3(0, 0.15, 0), Vector3(0, 0, 0.15)]):
									yhd.append([0.0, 0.0, 0.0, w, Vector3(dx, dy, 0.0), dp, vapaa])
			else:
				for rulla: float in [-75.0, -50.0, -25.0, 0.0, 25.0, 50.0, 75.0]:
					for k1: float in [-40.0, -20.0, 0.0, 20.0, 40.0]:
						for k2: float in [-40.0, -20.0, 0.0, 20.0, 40.0]:
							yhd.append([rulla, k1, k2, w0, Vector3.ZERO, Vector3.ZERO, false])
			for y: Array in yhd:
				if true:
					if true:
						var rulla: float = y[0]
						var k1: float = y[1]
						var k2: float = y[2]
						var b := Basis(a1, deg_to_rad(k1)) * Basis(a2, deg_to_rad(k2)) * Basis(s0, deg_to_rad(rulla))
						if k.size() < 7:
							k.resize(7)
						k[5] = b * p0
						k[6] = b * s0
						k[4] = y[3]
						k[2] = c0 + (y[4] as Vector3)
						k[3] = pole0 + (y[5] as Vector3)
						if y[6] or not suunnattu:
							k.resize(5)
						g._ch.set_meta("lapimeno_muisti", {})  # kuin asento alkaisi (suihku_game.gd _kadet)
						await _odota(1.3)  # asettuu kuten kuvissa (läpimenokorjauksen muisti kertyy), vasta sitten mitataan
						Nivelet._logged.clear()
						var oli := Nivelet.loki
						Nivelet.loki = true
						Nivelet.hiljaa = true
						var ero := 0.0
						var t := 0.0
						while t < 2.0:  # neljä hankausliikkeen kierrosta (13 rad/s, pelin aikaa) ja Idle-animaation vaihtelu
							await get_tree().process_frame
							t += get_process_delta_time()
							ero = maxf(ero, (g._ch.bone_position("hand_" + lr) - (g.ik_kohteet[lr] as Vector3)).length())
						var n := 0
						var mitka := []
						var sk: Skeleton3D = g._ch.skeleton
						for key: String in Nivelet._logged:
							if key.begins_with(str(g._ch.get_instance_id())):
								var osat := key.split("|")
								var nimi: String = osat[1] if osat.size() == 2 else "kk " + sk.get_bone_name(int(osat[2]))
								mitka.append(nimi)
								n += 1 if nimi.ends_with("_" + lr) else 0  # vain tämän käden rajaukset
						Nivelet.loki = oli
						Nivelet.hiljaa = false
						var kulma := rad_to_deg(b.get_rotation_quaternion().get_angle())
						var pisteet := n * 5.0 + ero * 100.0 + kulma * 0.03 + (1.0 - float(y[3])) * 2.0 + (y[4] as Vector3).length() * 30.0
						tulokset.append([pisteet, n, ero, kulma, b * p0, b * s0, k[4], k[2], k[3], y[6]])
						print("OTEHAKU %s %s rulla %d k1 %d k2 %d liike %.2f siirto %s pole %s%s: rajauksia %d, ero %.1f cm, kulma %.0f %s" % [avain, lr, rulla, k1,
							k2, y[3], _v(y[4]), _v(y[5]), " vapaa" if y[6] else "", n, ero * 100.0, kulma, mitka])
			tulokset.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
			var t: Array = tulokset[0]
			if k.size() < 7:
				k.resize(7)
			k[5] = t[4]
			k[6] = t[5]
			k[4] = t[6]
			k[2] = t[7]
			k[3] = t[8]
			if t[9] or not suunnattu:
				k.resize(5)
			g._ch.set_meta("lapimeno_muisti", {})
			get_viewport().disable_3d = false
			await _odota(0.5)
			await _lahikuva("otehaku_%s" % avain)
			get_viewport().disable_3d = true
			print("OTEHAKU PARAS %s %s: rajauksia %d, ero %.1f cm, kulma %.0f, paino %s sormet %s%s, liike %.2f kohde %s, pole %s, läpimenot %d" % [avain, lr,
				t[1], t[2] * 100.0, t[3], _v(t[4]), _v(t[5]), " (vapaa)" if t[9] else "", t[6], _v(t[7]), _v(t[8]), Asento.solids(g._ch, _int, 1.5)])
		g._hankaa = false
		await _odota(0.5)
	get_viewport().disable_3d = false
	g._lopetus()
	await _odota(2.5)


## Termostaatti yksin (nopea): nuppi kuumalle ja kylmälle suihkun alla ja sivussa, käsi nupilla ja lähikuvaikkuna.
## Nupin säädön haku (suihku_game.gd nuppi_saato): ote, kyynärpää, kierto ja askel suihkun alla (NHAKU_SIVUSSA=1: sivussa).
## Rivit NHAKU (ero cm; NIVELRAJA-rivit ennen riviä kuuluvat sille, kun NIVEL_LOKI=1) ja lopuksi NHAKU LAPI hyville.
func _nuppihaku() -> void:
	var g := _uusi(true)
	g._piikki_t = 999.0
	await _odota(1.6)
	var sivussa := OS.has_environment("NHAKU_SIVUSSA")
	g._alla_kohde = 0.0 if sivussa else 1.0
	await _odota(2.5)
	get_viewport().disable_3d = true
	var otteet := {"etu_alas": [Vector3(0, 0, -1), Vector3(0, -1, 0)], "etu_ylos": [Vector3(0, 0, -1), Vector3(0, 1, 0)],
		"paalta": [Vector3(0, -1, 0), Vector3(0, 0, -1)], "vino_yli": [Vector3(0, -0.7, -0.7), Vector3(0, 0.7, -0.7)],
		"vino_ali": [Vector3(0, 0.7, -0.7), Vector3(0, -0.7, -0.7)]}
	var vihjeet := [Vector3(0.15, 0.3, 0.14), Vector3(0.3, 0.15, 0.2), Vector3(0.05, 0.35, 0.25), Vector3(0.2, -0.15, 0.25), Vector3(-0.1, 0.25, 0.3)]
	var kaannot := [-1.4, -0.9, -0.4, 0.0, 0.3, 0.6]
	var askeleet := [Vector3.ZERO, Vector3(0.09, 0, -0.04), Vector3(-0.08, 0, 0.04)]
	if sivussa:
		askeleet = [Vector3(0.1, 0, -0.35), Vector3(0.2, 0, -0.35), Vector3(0.1, 0, -0.45), Vector3(0.2, 0, -0.45)]
	var e: Vector3 = g.ETU
	var hyvat := []
	for ot: String in otteet:
		for vi: Vector3 in vihjeet:
			for ka: float in kaannot:
				for ask: Vector3 in askeleet:
					g.nuppi_saato = {"kaanto": ka, "askel": ask, "kaanto_sivussa": ka, "askel_sivussa": ask, "paino": otteet[ot][0], "sormet": otteet[ot][1], "vihje": vi}
					g._nuppi_t = 99.0
					g._nuppi_w = 1.0
					g._yaw = atan2(-e.x, -e.z) + ka
					g._asento(0.0005)
					Nivelet._logged.clear()
					var v := _virhe(g, "r")
					var ote: bool = g._nuppi_ote
					print("NHAKU %s vihje %s kaanto %.1f askel %s ote %s ero %.1f" % [ot, _v(vi), ka, _v(ask), ote, v * 100.0])
					if ote and v < 0.012:
						hyvat.append(g.nuppi_saato.duplicate())
	print("NHAKU hyviä %d" % hyvat.size())
	get_viewport().disable_3d = false
	for h: Dictionary in hyvat:
		g.nuppi_saato = h
		g._nuppi_t = 99.0
		g._nuppi_w = 1.0
		g._yaw = atan2(-e.x, -e.z) + float(h.kaanto)
		g._asento(0.0005)
		for i in 4:
			_asenna(g)
		var n := Asento.solids(g._ch, _int, 1.5)
		print("NHAKU LAPI %d %s" % [n, str(h)])


func _nuppi() -> int:
	var g := _uusi(true)
	g._piikki_t = 999.0
	await _odota(1.6)
	var lapi := 0
	for alla: float in [1.0, 0.0]:
		g._alla_kohde = alla
		await _odota(1.2)
		for saato: float in [1.0, 0.1]:
			await _saada(g, saato, 0.6)
			var nimi := "nuppi_%s_%s" % ["alla" if alla > 0.5 else "sivussa", "kuuma" if saato > 0.5 else "kylma"]
			await _kuva(nimi)
			print("NUPPI %s lähikuvaikkuna näkyy %s, ote %s" % [nimi, g._nuppi_kuva.visible, g._nuppi_ote])
			if not g._nuppi_kuva.visible or not g._nuppi_ote:
				print("TESTI VIKA %s: termostaatin lähikuva ei näy tai käsi ei ole nupilla" % nimi)
				lapi += 1
			g._nuppi_vp.get_texture().get_image().save_png(out.path_join(nimi + "_ikkuna.png"))
			# Ote kolmesta muusta suunnasta (alta, yltä seinän vierestä, nupin päästä): läpimenot ja sormet näkyviin.
			var kam: Camera3D = g._nuppi_vp.get_child(0)
			var vanha := kam.global_transform
			for kk: Array in [["ala", Vector3(0.3, -0.25, 0.12)], ["yla", Vector3(0.28, 0.3, 0.005)], ["paa", Vector3(0.4, 0.0, 0.03)]]:
				g._nuppi_t = 1.0
				var kohde: Vector3 = g.to_global(g.NUPPI + Vector3(0.026, 0, 0))
				var pk: Vector3 = g.to_global(g.NUPPI + Vector3(0.026, 0, 0) + kk[1])
				kam.global_transform = Transform3D(Basis.looking_at(kohde - pk, Vector3.UP), pk)
				for i in 3:
					await get_tree().process_frame
				g._nuppi_vp.get_texture().get_image().save_png(out.path_join(nimi + "_" + kk[0] + ".png"))
			kam.global_transform = vanha
			g._nuppi_t = 1.0
			await _nuppikuva(g, nimi + "_lahi")
			_kadet_mitta(g, nimi)
			var n := Asento.solids(g._ch, _int, 1.5)
			print("LAPIMENOT suihku %s: %d" % [nimi, n])
			lapi += n
			await _odota(1.2)
	g.queue_free()
	return lapi


func _kuvat() -> int:
	var lapi := 0
	var g := _uusi(true)
	g._piikki_t = 999.0  # ei keittiön hanaa kuvien aikana
	for i in 6:  # alku 0,35 s välein: kaulalla ei saa näkyä mustaa läiskää (höyryn hiukkaset ennen ensimmäistä hattaraa)
		await _odota(0.35)
		await _kuva("00_alku_%d" % i)
		if i > 0:
			lapi += _tumma_kaula(g, "00_alku_%d" % i)
	await _kuva("01_alku")
	await _odota(1.0)
	await _kuva("02_suihkun_alla")
	lapi += _pisarat_sisalla(g, "02_suihkun_alla")
	var n_alla := Asento.solids(g._ch, _int, 1.5)
	print("LAPIMENOT suihku alla: %d" % n_alla)
	lapi += n_alla
	g._alla_kohde = 0.0
	await _odota(1.2)
	await _kuva("03_sivussa")
	lapi += _harja_esteet(g)
	g.process_mode = Node.PROCESS_MODE_DISABLED  # peli sammuttaa lähikuvaikkunan kameran joka ruutu
	await _sivukuvat(g, "harja_koukussa", g.to_global(g.HARJA_KOUKKU + Vector3(0, -0.15, 0.03)), [["edesta", g.global_basis * Vector3(0.12, 0.05, 0.5)],
		["vasemmalta", g.global_basis * Vector3(-0.2, 0.2, 0.4)]])
	g.process_mode = Node.PROCESS_MODE_INHERIT
	var n_sivu := Asento.solids(g._ch, _int, 1.5)
	print("LAPIMENOT suihku sivussa: %d" % n_sivu)
	lapi += n_sivu
	for i in g.OSAT.size():
		g._valittu = i
		g._hankaa = true
		g.testi_puoli = 1.0 if i == 1 or i == 4 else 0.0  # parikohdat: ensin vasen, sitten oikea (ei vaihtoa kesken mittauksen)
		if g.HARJAT.has(g.OSAT[i].id):  # harjan haku koukusta: askel ja käsi koukulle, kuva kesken siirron
			var t0 := 0.0
			while g._harja_siirto < 0.0 and t0 < 3.0:  # askel koukulle
				await get_tree().process_frame
				t0 += get_process_delta_time()
			# Kurotus koukulle normaalilla nopeudella (läpimenokorjauksen muisti kertyy ruuduittain, joten hidastus muuttaisi
			# asentoa); kun käsi on koukulla, peli pysäytetään kuvien ajaksi.
			lapi += await _nivelrajat(g, "harjan_haku", 0.6, func() -> bool: return g._harja_siirto < 0.0 or g._harja_siirto >= 0.37)
			g.process_mode = Node.PROCESS_MODE_DISABLED
			await _kuva("pesu_%02d_harjan_haku" % i)
			await _lahikuva("lahi_harjan_haku")
			var hk: Vector3 = g.to_global(g.HARJA_KOUKKU + Vector3(0, -0.07, 0.03))
			var n_koukku := Asento.solids(g._ch, _int, 1.5)  # käsi koukulla: ei hyllyn eikä hanan läpi
			print("LAPIMENOT suihku harjan haku: %d" % n_koukku)
			lapi += n_koukku
			await _sivukuvat(g, "harja_koukulla", hk, [["edesta", g.global_basis * Vector3(0.15, 0.05, 0.45)],
				["alta", g.global_basis * Vector3(0.1, -0.35, 0.3)], ["vasemmalta", g.global_basis * Vector3(-0.2, 0.2, 0.4)]])
			g.process_mode = Node.PROCESS_MODE_INHERIT
			lapi += await _nivelrajat(g, "harjan_tartunta", 0.6)  # tarttuminen ja liuku selkään
			await _odota(1.0 - t0)
		else:
			await _odota(1.3 if i != 0 else 1.6)
		var id: String = g.OSAT[i].id
		if i == 0:  # hankausääni soi saippuoidessa (V-990 f)
			print("AANI hankaus %.1f dB, soi %s" % [g._hankaus_aani.volume_db, g._hankaus_aani.playing])
			if g._hankaus_aani.volume_db < -12.0 or not g._hankaus_aani.playing:
				print("TESTI VIKA hankausääni ei kuulu saippuoidessa")
				lapi += 1
		lapi += await _nivelrajat(g, id)
		await _kuva("pesu_%02d_%s" % [i, id])
		await _lahikuva("lahi_%s" % id)
		_kadet_mitta(g, id)
		if g.HARJAT.has(id):
			lapi += _harja_tarkistus(g, id)
			var ch: Node3D = g._ch
			var sel: Vector3 = ch.to_global(ch.bone_position("spine_02"))
			g.process_mode = Node.PROCESS_MODE_DISABLED
			await _sivukuvat(g, "harja_selka", sel, [["takaa", ch.global_basis * Vector3(0.25, 0.1, 0.75)],
				["ylta", ch.global_basis * Vector3(0.35, 0.55, 0.35)], ["oikealta", ch.global_basis * Vector3(0.75, 0.05, 0.1)]], 1.0)
			g.process_mode = Node.PROCESS_MODE_INHERIT
		var n := Asento.solids(g._ch, _int, 1.5)
		print("LAPIMENOT suihku %s: %d" % [id, n])
		lapi += n
		if i == 1 or i == 4:  # parikohdat: toinen puoli
			g.testi_puoli = -1.0
			await _odota(1.2)
			lapi += await _nivelrajat(g, id + "_2")
			_kadet_mitta(g, id + "_2")
			await _kuva("pesu_%02d_%s_2" % [i, id])
			var n2 := Asento.solids(g._ch, _int, 1.5)
			print("LAPIMENOT suihku %s toinen puoli: %d" % [id, n2])
			lapi += n2
	g._hankaa = false
	g.testi_puoli = 0.0
	await _odota(0.4)
	if g._harja_kadessa or g._harja.get_parent() != g:  # jalkoja pestessä harja on viety takaisin koukkuun
		print("TESTI VIKA harja ei palannut koukkuun")
		lapi += 1
	print("AANI hankaus lopetettua %.1f dB" % g._hankaus_aani.volume_db)
	if g._hankaus_aani.volume_db > -40.0:
		print("TESTI VIKA hankausääni jää soimaan, kun hankaus loppuu")
		lapi += 1
	await _kuva("04_vaahdossa")
	g._alla_kohde = 1.0
	await _odota(0.8)
	await _kuva("05_huuhtelu")
	await _odota(2.0)
	print("SUIHKU pesty kuvien jälkeen %d/5" % g._pesty.count(true))
	await _saada(g, 1.0, 0.6)
	await _nuppikuva(g, "06_nuppi_kuuma")  # käsi nupilla ja nuppi kääntynyt kuumalle
	await _lahikuva("lahi_nuppi")
	print("NUPPI käsi nupilla %.2f s" % g._nuppi_t)
	_kadet_mitta(g, "nuppi")
	await _odota(1.05)
	await _kuva("06_kuuma_a")  # ensimmäinen höyry
	lapi += _tumma_kaula(g, "06_kuuma_a")
	await _odota(0.8)
	await _kuva("06_kuuma_b")
	lapi += _tumma_kaula(g, "06_kuuma_b")
	await _odota(2.0)
	await _kuva("06_kuuma")
	await _saada(g, 0.0, 0.6)
	await _nuppikuva(g, "07_nuppi_kylma")
	await _odota(4.4)
	await _kuva("07_kylma")
	g._saato = 0.55
	g._huutelu.ika = 99.0
	g._huutelu.kesto = 0.0
	g._huuda("pallit", 1.0, true)
	await _odota(0.5)
	await _kuva("08_huuto")
	g._lopetus()
	await _odota(1.0)
	await _kuva("09_loppu")
	await _odota(1.6)
	return lapi


## Haku (--osa=haku): jokaisen kohdan jokaiselle kädelle kyynärpään suunta (pole) ja ranteen paikka, joilla ranne osuu
## kohteeseen nivelrajoissa (Nivelet rajaa IK:n tuloksen, joten kaikki suunnat eivät ylety). Tulostaa rivit HAKU; arvot
## siirretään suihku_game.gd:n KADET-taulukkoon.
func _haku() -> void:
	var g := _uusi(true)
	g._piikki_t = 999.0
	g._alla_kohde = 0.0  # saippuoidaan sivussa
	await _odota(2.0)
	get_viewport().disable_3d = true
	g.testi_pyor = 0.0
	if OS.has_environment("HAKU_EI_LAPI"):
		g._ch.lapimenot = false
	var suunnat: Array[Vector3] = []
	var n_s := 160
	for i in n_s:  # tasaisesti pallolle (Fibonacci)
		var y := 1.0 - (i + 0.5) * 2.0 / n_s
		var r := sqrt(1.0 - y * y)
		var fi := i * PI * (3.0 - sqrt(5.0))
		suunnat.append(Vector3(cos(fi) * r, y, sin(fi) * r))
	var siirrot := [Vector3.ZERO]
	for sx: float in [-0.08, -0.04, 0.04, 0.08]:
		siirrot.append(Vector3(sx, 0, 0))
		siirrot.append(Vector3(0, sx, 0))
		siirrot.append(Vector3(0, 0, sx))
	var vain := OS.get_environment("HAKU_VAIN")  # esim. HAKU_VAIN=kainalot: vain nämä asennot
	for avain: String in g.kadet:
		if vain != "" and not avain.begins_with(vain):
			continue
		var id := avain.trim_suffix("_o").trim_suffix("_v")
		g._valittu = g._indeksi(id)
		g.testi_puoli = 1.0 if avain.ends_with("_v") else -1.0 if avain.ends_with("_o") else 0.0
		g._hankaa = true
		await _odota(0.6)
		for j in g.kadet[avain].size():
			var k: Array = g.kadet[avain][j]
			var lr: String = k[0]
			var alku: Array = k.duplicate()
			var v0: float = _virhe(g, lr)
			var r0 := _rajat(g, lr)
			# Pisteet: ranteen etäisyys kohteesta + 5 cm jokaisesta nivelrajauksesta (asento, jossa rajausta ei tarvita).
			var tulokset: Array = [[v0 + 0.05 * r0, alku[2], alku[3]]]
			if v0 > 0.01 or r0 > 0:
				for dt: Vector3 in siirrot:
					for d: Vector3 in suunnat:
						for et: float in [0.35, 0.6]:
							k[2] = alku[2] + dt
							k[3] = alku[2] + d * et
							var v := _virhe(g, lr, dt)
							tulokset.append([v + 0.05 * _rajat(g, lr), k[2], k[3]])
			tulokset.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			var valittu: Array = tulokset[0]
			for t: Array in tulokset.slice(0, 12):  # paras ilman läpimenoa
				k[2] = t[1]
				k[3] = t[2]
				_asenna(g)
				if Asento.solids(g._ch, _int, 1.5) == 0:
					valittu = t
					break
			k[2] = valittu[1]
			k[3] = valittu[2]
			var v1 := _virhe(g, lr)
			# Syy: nivelrajat pois / läpimenokorjaus pois.
			var syy := []
			for tila: Array in [[true, false], [false, true]]:
				g._ch.vapaat_nivelet = tila[0]
				g._ch.lapimenot = not tila[1]
				syy.append("%.1f" % (_virhe(g, lr) * 100.0))
			g._ch.vapaat_nivelet = false
			g._ch.lapimenot = true
			_asenna(g)
			# Oikeilla ruuduilla (pelin oma päivitys): viimeinen arvo.
			var pelissa := 0.0
			for r in 20:
				await get_tree().process_frame
				pelissa = maxf(pelissa, (g._ch.bone_position("hand_" + lr) - (g.ik_kohteet[lr] as Vector3)).length())
			print("HAKU %s %s alku %.1f cm -> %.1f cm (pelissä %.1f; ilman nivelrajoja %s, ilman läpimenokorjausta %s) rajauksia %d -> %d kohde %s pole %s läpimenot %d" % [
				avain, lr, v0 * 100.0, v1 * 100.0, pelissa * 100.0, syy[0], syy[1], r0, _rajat(g, lr), _v(valittu[1]), _v(valittu[2]),
				Asento.solids(g._ch, _int, 1.5)])
		g._hankaa = false
		await _odota(0.3)
	get_viewport().disable_3d = false
	g._lopetus()
	await _odota(2.5)


## Ranteen suurin etäisyys kohteesta kuutena animaation hetkenä (2,5 s) (Idle liikuttaa kättä: kyynärpään kiertoratkaisu ei saa
## hyppiä hetkestä toiseen).
## Kohde lasketaan luista, joten asento lasketaan kahdesti: ensin animaatio eteenpäin, sitten uudelleen tuoreilla luilla.
## siirto = ehdokkaan ranteen siirto nimellisestä kohteesta (virhe mitataan nimelliseen kohteeseen).
func _virhe(g: Node3D, lr: String, siirto := Vector3.ZERO) -> float:
	var v := 0.0
	for i in 6:
		_asenna(g, 0.41)
		_asenna(g)
		v = maxf(v, (g._ch.bone_position("hand_" + lr) - (g.ik_kohteet[lr] as Vector3) + siirto).length())
	return v


## Käden (lr) nivelrajaukset asennossa heti (_asenna): olkavarsi, kyynärvarsi, käsi ja kyynärpään kiertokulma.
func _rajat(g: Node3D, lr: String) -> int:
	var oli := Nivelet.loki
	Nivelet.loki = true
	Nivelet.hiljaa = true
	Nivelet._logged.clear()
	for i in 3:
		_asenna(g)
	Nivelet.loki = oli
	Nivelet.hiljaa = false
	var n := 0
	var sk: Skeleton3D = g._ch.skeleton
	for avain: String in Nivelet._logged:
		var osat := avain.split("|")
		var nimi := osat[1] if osat.size() == 2 else sk.get_bone_name(int(osat[2]))
		n += 1 if nimi.ends_with("_" + lr) else 0
	return n


## Asento heti (ei ruudun odotusta: hahmo päivittää asentonsa kauempana vain joka toinen ruutu).
func _asenna(g: Node3D, dt := 0.0005) -> void:
	g._kadet()
	g._ch.set_meta("lapimeno_muisti", {})  # läpimenokorjauksen muisti: ehdokkaat eivät saa periä edellisen korjausta
	g._ch._update_pose(dt)  # askel: animaatio kirjoittaa luut uudelleen, joten edellinen IK ei jää lähtöasennoksi


func _v(v: Vector3) -> String:
	return "Vector3(%.3f, %.3f, %.3f)" % [v.x, v.y, v.z]


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Kulku: botti pelaa kaikki, sitten unohtaa pallit.
func _kulku() -> int:
	var vikoja := 0
	for unohda: String in ["", "pallit"]:
		_tulos = {}
		_huudot.clear()
		var b := _uusi(false)
		b.autopilot_unohda = unohda
		var t := 0.0
		while _tulos.is_empty() and t < 120.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		print("SUIHKU kulku unohda='%s': %s" % [unohda, _tulos])
		print("SUIHKU huudot: %s" % " | ".join(_huudot))
		if _tulos.is_empty():
			print("TESTI VIKA suihku: peli ei päättynyt")
			vikoja += 1
		elif unohda == "" and not _tulos.kaikki:
			print("TESTI VIKA suihku: botti ei saanut kaikkea pestyä")
			vikoja += 1
		elif unohda == "pallit" and _tulos.pallit:
			print("TESTI VIKA suihku: pallit pesty, vaikka unohdettiin")
			vikoja += 1
		if not _huudot.any(func(h: String) -> bool: return h.contains("pallien alta") or h.contains("Pallien alta")):
			print("TESTI VIKA suihku: Santtu ei muistuttanut palleista")
			vikoja += 1
	return vikoja


## Ranteen etäisyys IK:n kohteesta (cm): suuri ero = käsi ei ylety tai nivelrajat estävät.
## Pisarat, jotka ovat hahmon sisällä (V-990 e): elossa olevan pisaran paikka kehon esteen (kapseli) sisällä. Palauttaa 1 viasta.
func _pisarat_sisalla(g: Node3D, nimi: String) -> int:
	var sisalla := 0
	var elossa := 0
	var osuivat := 0
	for i in g.PISARAT:
		if g._pis_ika[i] < 0.0:
			continue
		elossa += 1
		var p: Vector3 = g._pis_p[i]
		for e: Array in g.testi_esteet:
			if p.distance_to(Geometry3D.get_closest_point_to_segment(p, e[0], e[1])) < float(e[2]):
				sisalla += 1
				break
	for i in g.PISARAT:
		osuivat += 1 if g._pis_ika[i] < 0.0 else 0
	print("PISARAT %s: elossa %d, kehon sisällä %d" % [nimi, elossa, sisalla])
	if sisalla > 0 or elossa < 50:
		print("TESTI VIKA %s: pisaroita kehon sisällä %d tai liian vähän elossa (%d)" % [nimi, sisalla, elossa])
		return 1
	return 0


## Harja-asennon haku (suihku_game.gd harjat, harja_ote): otteen kierto varren ympäri ja peukalon puoli, varren suunta
## harjasten tasossa, harjasten kallistus ja kyynärpää. Pisteet: harjaspään ero tavoitteesta + 5 cm nivelrajausta kohti.
## Ensin selän iho kohdan kohdalla (SELKA iho). Rivit HHAKU, lopuksi HHAKU PARAS.
func _harjahaku() -> void:
	var g := _uusi(true)
	g._piikki_t = 999.0
	g._alla_kohde = 0.0
	await _odota(2.0)
	# Koko matka koukulle ja takaisin pelin omilla ruuduilla: harja haetaan (selkä valittuna) ja palautetaan (kainalot
	# valittuna, oikea käsi päälaelle kuten kuvissa ennen selkää), ja oikean käden nivelrajaukset lasketaan kummastakin.
	g.testi_puoli = -1.0
	var koukku := []
	var kyhd := []
	for kierto: float in [0.0, 90.0, -90.0, 180.0]:
		for vihje: Vector3 in [Vector3(0.0, -0.4, 0.2), Vector3(0.3, -0.3, 0.1), Vector3(0.3, 0.0, 0.2), Vector3(0.4, -0.1, -0.1)]:
			kyhd.append([kierto, vihje])
	for y: Array in kyhd:
		if true:
			var paino := true
			var vihje: Vector3 = y[1]
			g.harja_koukku_kierto = y[0]
			g.harja_matka_paino = paino
			g.harja_koukku_vihje = vihje
			var tulos := []
			for kohta: String in ["selka", "kainalot"]:
				var sk: Skeleton3D = g._ch.skeleton
				g._valittu = g._indeksi(kohta)
				g._hankaa = true
				Nivelet._logged.clear()
				Nivelet.loki = true
				Nivelet.hiljaa = true
				var t := 0.0
				var halutaan := kohta == "selka"
				while t < 4.0 and not (g._harja_kadessa == halutaan and g._harja_siirto < 0.0 and g._harja_jalkeen > 0.4):
					await get_tree().process_frame
					t += get_process_delta_time()
				Nivelet.loki = false
				Nivelet.hiljaa = false
				var mitka := []
				for avain: String in Nivelet._logged:
					var osat := avain.split("|")
					var nimi: String = osat[1] if osat.size() == 2 else "kk " + sk.get_bone_name(int(osat[2]))
					if nimi.ends_with("_r"):
						mitka.append(nimi)
				tulos.append(mitka)
				await _odota(1.5 if kohta == "kainalot" else 0.6)
			var n: int = (tulos[0] as Array).size() + (tulos[1] as Array).size()
			koukku.append([n, y[0], vihje, tulos])
			print("HHAKU koukku kierto %d vihje %s: haku %s, palautus %s" % [y[0], _v(vihje), tulos[0], tulos[1]])
	koukku.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for t: Array in koukku.slice(0, 6):
		print("HHAKU KOUKKU PARAS kierto %d vihje %s: rajauksia %d %s" % [t[1], _v(t[2]), t[0], t[3]])
	g.harja_koukku_kierto = koukku[0][1]
	g.harja_koukku_vihje = koukku[0][2]
	g._valittu = g._indeksi("selka")
	g._hankaa = true
	g.testi_puoli = 0.0
	if OS.get_environment("HHAKU_VAIN") == "koukku":
		g._lopetus()
		await _odota(1.0)
		return
	g._harja_siirto = 0.3
	await _odota(2.5)  # harja haetaan koukusta
	var c: Vector3 = g.kohta_nyt("selka")
	for n0: Vector3 in [Vector3(0, 0, -1), Vector3(0, -0.3, -0.95)]:
		var n := n0.normalized()
		var lahin := INF
		for q: Vector3 in Pose.limb_points(g._ch, g._ch, ["spine_01", "spine_02", "spine_03", "neck_01"]):
			var d := q - c
			var syv := d.dot(n)
			if (d - n * syv).length() < 0.03:
				lahin = minf(lahin, syv)
		print("SELKA iho kohdasta %s suuntaan %s: %.1f cm (kohta %s, spine_03 %s)" % [_v(c), _v(n), lahin * 100.0, _v(c), _v(g._ch.bone_position("spine_03"))])
	get_viewport().disable_3d = true
	# Selkä: ote pysyy (harja_ote), haetaan harjasten kallistus, varren suunta ja kyynärpää. Jokainen yhdistelmä neljänä
	# Idle-animaation hetkenä ja vedon ääripäissä (testi_pyor ±1 vedon huipussa): rajaukset lasketaan yhteen.
	var h: Dictionary = g.harjat["selka"]
	var tulokset := []
	var nimet := {}
	g.testi_pyor = 1.0
	var yhd := []
	for rulla: float in [270.0]:
		for dy: float in [0.0]:
			for th: float in [0.0, 0.1, 0.15]:
				yhd.append([rulla, dy, th])
	for y: Array in yhd:
		var rulla: float = y[0]
		var dy: float = y[1]
		var th: float = y[2]
		g.harja_ote = {"kammen": Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(rulla)), "sormet": Vector3(-1, 0, 0).rotated(Vector3.UP, deg_to_rad(rulla))}
		g._harja_kateen()
		var n := Vector3(0, -sin(th), -cos(th))
		var alas := (Vector3.DOWN - n * Vector3.DOWN.dot(n)).normalized()
		for fi: float in [-60.0, -50.0, -40.0, -35.0, -30.0]:
			var u := alas.rotated(n, deg_to_rad(fi))
			for vihje: Vector3 in [Vector3(0.28, -0.15, 0.05), Vector3(0.25, -0.25, -0.1), Vector3(0.35, 0.1, 0.0), Vector3(0.4, 0.2, -0.05),
					Vector3(0.35, 0.0, -0.05)]:
				h.harjas = n
				h.varsi = u
				h.vihje = vihje
				h.kohta = Vector3(0, dy, 0)
				var rajat := 0
				var ero := 0.0
				var kulma := 0.0
				for hetki in 4:
					_asenna(g, 0.45)  # Idle eteenpäin
					for veto: float in [0.0, 1.0, -1.0]:
						g.testi_pyor = veto
						g._harja_veto_t = PI / 14.0 - 0.0005  # sin(7 t) = 1
						rajat += _rajat(g, "r")
						for avain: String in Nivelet._logged:
							var osat := avain.split("|")
							nimet[osat[1] if osat.size() == 2 else "kk " + g._ch.skeleton.get_bone_name(int(osat[2]))] = true
						if veto == 0.0:
							var tav: Transform3D = g.harja_kohde
							var xf := _harja_kadessa(g)
							ero = maxf(ero, (xf * Vector3(0, g.HARJA_PAA, 0)).distance_to(tav * Vector3(0, g.HARJA_PAA, 0)))
							kulma = maxf(kulma, rad_to_deg(xf.basis.z.angle_to(tav.basis.z)))
				tulokset.append([ero * 100.0 + rajat * 5.0 + kulma * 0.05, rulla, dy, th, fi, vihje, rajat, ero, kulma])
				print("HHAKU rulla %d kohta %.2f kallistus %.1f varsi %d vihje %s: rajauksia %d, harjaspää %.1f cm, harjakset %.0f° %s" % [
					rulla, dy, th, fi, _v(vihje), rajat, ero * 100.0, kulma, nimet.keys()])
				nimet.clear()
	g.testi_pyor = 1.0
	oikeat_paras(tulokset)
	get_viewport().disable_3d = false
	g._lopetus()
	await _odota(2.5)


## Harja kädessä hahmon avaruudessa suoraan käden luusta (luukiinnitys päivittyy vasta ruudun lopussa).
func _harja_kadessa(g: Node3D) -> Transform3D:
	var sk: Skeleton3D = g._ch.skeleton
	var a: Transform3D = g._ch.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))
	return Transform3D(a.basis.orthonormalized(), a.origin) * g._harja_kahva(Transform3D()).affine_inverse()


func oikeat_paras(tulokset: Array) -> void:
	tulokset.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for t: Array in tulokset.slice(0, 8):
		print("HHAKU PARAS rulla %d kohta %.2f kallistus %.1f varsi %d vihje %s: rajauksia %d, harjaspää %.1f cm, harjakset %.0f°" % [
			t[1], t[2], t[3], t[4], _v(t[5]), t[6], t[7] * 100.0, t[8]])


## Koukussa roikkuva harja ei saa osua pesuhuoneen pieniin esineisiin (pullohylly, pullot, hana): harjan osien
## rajaavat laatikot vs. sisätilan verkot, joiden suurin mitta on alle 1,5 m (seinät ja lattiat jäävät pois; seinään harja
## ei ulotu, selkä 2 cm irti). Palauttaa 1 viasta.
func _harja_esteet(g: Node3D) -> int:
	var harja := AABB()
	var eka := true
	for mi: Node in g._harja.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		harja = bb if eka else harja.merge(bb)
		eka = false
	var osuu := []
	for mi: Node in _int.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.is_ancestor_of(g) or g.is_ancestor_of(m) or not m.is_visible_in_tree():
			continue
		var bb: AABB = m.global_transform * m.get_aabb()
		if bb.get_longest_axis_size() < 1.5 and bb.intersects(harja.grow(-0.002)):
			osuu.append("%s %s" % [m.name, bb])
	print("HARJA koukussa: %s, osuu %s" % [harja, osuu])
	if not osuu.is_empty():
		print("TESTI VIKA harja koukussa osuu esineisiin")
		return 1
	return 0


## Lähikuvat muista suunnista termostaatin lähikuvaikkunan kameralla (testin omat kuvat, ei pelin näkymä): kohde maailman
## avaruudessa, suunnat [nimi, kameran siirto kohteesta], kuvat <nimi>_<suunta>.png. Ikkunan kamera palautetaan.
func _sivukuvat(g: Node3D, nimi: String, kohde: Vector3, suunnat: Array, kauempana := 0.6) -> void:
	var vp: SubViewport = g._nuppi_vp
	var kam: Camera3D = vp.get_child(0)
	var vanha := kam.global_transform
	var tila := vp.render_target_update_mode
	var fov := kam.fov
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	kam.fov = 40.0 * kauempana / 0.6
	for kk: Array in suunnat:
		var pk: Vector3 = kohde + (kk[1] as Vector3)
		kam.global_transform = Transform3D(Basis.looking_at(kohde - pk, Vector3.UP), pk)
		for i in 3:
			await get_tree().process_frame
		vp.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [nimi, kk[0]]))
	kam.global_transform = vanha
	kam.fov = fov
	vp.render_target_update_mode = tila


## Harja (suihku_game.gd HARJAT): kädessä harjatessa, harjasten kärjet iholla ja varsi irti päästä ja käsivarsista. Rako
## paistetusta verkosta (Pose.limb_points): harjaspään alla olevista ihopisteistä lähin harjasten suunnassa, + = ilmaa,
## - = harjakset painuvat ihoon (sallittu -1,5 ... +1,0 cm). Varren läpi: ihopisteet varren sisällä (säde 1,2 cm).
func _harja_tarkistus(g: Node3D, nimi: String) -> int:
	if not g._harja_kadessa:
		print("TESTI VIKA %s: harja ei ole kädessä" % nimi)
		return 1
	var xf: Transform3D = g._harja.global_transform.orthonormalized()
	var paa := xf * Vector3(0, g.HARJA_PAA, 0)
	var n := xf.basis.z
	var lahin := INF
	var maara := 0
	for q: Vector3 in Pose.limb_points(g._ch, _int, ["spine_01", "spine_02", "spine_03", "neck_01"]):
		var d := _int.to_global(q) - paa
		var syv := d.dot(n)
		var sivu := d - n * syv
		var lx := sivu.dot(xf.basis.x) / 0.025
		var ly := sivu.dot(xf.basis.y) / 0.05
		if lx * lx + ly * ly <= 1.0 and syv > -0.05:
			lahin = minf(lahin, syv)
			maara += 1
	var rako: float = lahin - g.HARJA_KARKI
	var lapi := 0
	var a := xf * Vector3(0, -0.05, 0)
	var b := xf * Vector3(0, 0.26, 0)
	for q: Vector3 in Pose.limb_points(g._ch, _int, ["Head", "neck_01", "upperarm_l", "lowerarm_l", "upperarm_r", "spine_03"]):
		var p := _int.to_global(q)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		lapi += 1 if p.distance_to(a.lerp(b, t)) < g.HARJA_R else 0
	print("HARJA %s: rako %.1f cm (%d ihopistettä harjaspään alla), varren sisällä %d ihopistettä" % [nimi, rako * 100.0, maara, lapi])
	if maara == 0 or rako > 0.01 or rako < -0.015 or lapi > 3:
		print("TESTI VIKA %s: harja ei ole iholla tai varsi menee kehon läpi" % nimi)
		return 1
	return 0


## Nivelrajaukset asennossa (docs/nivelet.md): rajausloki tyhjäksi, hetki asennossa ja uudet rajaukset (luu kerran). Siirtymän
## rajaukset eivät näy tässä, vain asennon omat. NIVEL_LOKI=1 tulostaa ne NIVELRAJA-riveinä. Palauttaa 1 viasta.
func _nivelrajat(g: Node3D, nimi: String, kesto := 0.5, valmis := Callable()) -> int:
	var oli := Nivelet.loki
	Nivelet.loki = true
	Nivelet._logged.clear()
	var t := 0.0
	while t < kesto and not (valmis.is_valid() and valmis.call()):  # valmis: lopetusehto ennen kestoa
		await get_tree().process_frame
		t += get_process_delta_time()
	var luut := []
	var sk: Skeleton3D = g._ch.skeleton
	for k: String in Nivelet._logged:
		if k.begins_with(str(g._ch.get_instance_id())):
			var osat := k.split("|")
			luut.append(osat[1] if osat.size() == 2 else "kiertokulma " + sk.get_bone_name(int(osat[2])))
	var n := luut.size()
	Nivelet.loki = oli
	print("NIVEL %s: %d rajausta asennossa %s" % [nimi, n, ", ".join(luut)])
	if n > 0:
		print("TESTI VIKA %s: nivelrajauksia asennossa %d" % [nimi, n])
		return 1
	return 0


## Termostaatin säätö kuin näppäintä pidettäisiin: säätö liikkuu tasaisesti kohti arvoa kesto sekunnissa.
func _saada(g: Node3D, arvo: float, kesto: float) -> void:
	var alku: float = g._saato
	var t := 0.0
	while t < kesto:
		await get_tree().process_frame
		t += get_process_delta_time()
		g._saato = lerpf(alku, arvo, minf(t / kesto, 1.0))


func _kadet_mitta(g: Node3D, id: String) -> void:
	for lr: String in g.ik_kohteet:
		var k: Vector3 = g.ik_kohteet[lr]
		var h: Vector3 = g._ch.bone_position("hand_" + lr)
		var olka: Vector3 = g._ch.bone_position("upperarm_" + lr)
		print("KASI %s %s kohde %s ranne %s ero %.1f cm (olasta kohteeseen %.1f cm)" % [id, lr, k, h, (h - k).length() * 100.0,
			olka.distance_to(k) * 100.0])


## Musta läiskä kaulalla (V-991) juuri otetussa kuvassa: lähes mustia pikseleitä kaulan ja rinnan yläosan ympärillä
## (parta ja avoin suu jäävät alueen yläpuolelle ja ovat ruskeita, eivät mustia). Palauttaa 1 viasta.
func _tumma_kaula(g: Node3D, nimi: String) -> int:
	var img := get_viewport().get_texture().get_image()
	var cam := get_viewport().get_camera_3d()
	var kaula: Vector3 = g._ch.to_global(g._ch.bone_position("neck_01"))
	var rinta: Vector3 = g._ch.to_global(g._ch.bone_position("spine_03"))
	var p := cam.unproject_position(kaula.lerp(rinta, 0.3))
	var mustia := 0
	for dx in range(-40, 41, 2):
		for dy in range(-25, 31, 2):
			var q := Vector2i(clampi(int(p.x) + dx, 0, img.get_width() - 1), clampi(int(p.y) + dy, 0, img.get_height() - 1))
			if img.get_pixelv(q).get_luminance() < 0.06:
				mustia += 1
	print("KAULA %s keskus %s mustia %d" % [nimi, p.round(), mustia])
	if mustia > 10:
		print("TESTI VIKA kaulalla musta läiskä kuvassa %s (%d mustaa näytettä)" % [nimi, mustia])
		return 1
	return 0


func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _kuva(nimi: String) -> void:
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


## Suurennos hahmon ympäriltä pelin kamerasta (pää ja jalat rajattu kuvaan).
## Termostaatin nuppi ja sitä kääntävä käsi suurennettuna pelin kamerasta (vertailuksi myös nupin asento).
func _nuppikuva(g: Node3D, nimi: String) -> void:
	for i in 2:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var cam := get_viewport().get_camera_3d()
	var p := cam.unproject_position(g.to_global(g.NUPPI))
	var r := Rect2i(int(p.x) - 110, int(p.y) - 150, 220, 220).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var reg := img.get_region(r)
	reg.resize(reg.get_width() * 2, reg.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	reg.save_png(out.path_join(nimi + ".png"))
	print("NUPPI %s ruudulla %s saato %.2f kierto %.2f" % [nimi, p.round(), g._saato, g._nuppi.rotation.x])


func _lahikuva(nimi: String) -> void:
	for i in 2:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var cam := get_viewport().get_camera_3d()
	var ch: Node3D = _g._ch
	var p := cam.unproject_position(ch.to_global(ch.bone_position("spine_02")))
	var w := 360
	var r := Rect2i(int(p.x) - w / 2, int(p.y) - 260, w, 520).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(out.path_join(nimi + ".png"))
