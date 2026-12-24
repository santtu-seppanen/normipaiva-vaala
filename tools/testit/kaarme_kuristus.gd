extends Node
## Maken kuristus (Titty Twister, docs/pelin-sisalto.md): main.gd _kuristus_*, scripts/maken_kuristus.gd, kuristus_game.gd,
## pyyttoni.gd tila "kurista", kaarmetanssi.gd, kabinetti_show.gd. Ajo: tools/testit/aja.sh scene kaarme_kuristus
## (kuvat <polku>_kur_*.png), video: KURISTUS_VIDEO=1 tools/testit/aja.sh --video scene kaarme_kuristus
## (KURISTUS_VIDEO=kabinetti: vain kabinetin esitys).
## Osat: 1 laukaisuehdot, 2 ennakko ja kierre (läpimeno, venymä, kierrokset, kämmenet), 3 vastaamatta jättäminen (Rami),
## 4 poistuminen kesken, 5 pelastus botilla ja ohjaimen säännöt, 6 palkinnot ja tallennus, 7 epäonnistumiset,
## 8 kuristus keskeyttää lavaesityksen riisumisen (kaarmetanssi.gd _keskeyta_show, docs/tupsut.md),
## 9 kabinetin yksityisesitys pelastuksen palkintona (kabinetti_show.gd): kahdeksan vaihetta, läpimenot, kämmenraot,
## suukon rako, sisältövahti joka ruudulla (myös videossa), "jää"- ja "kiitä"-valinta.
## KUR_OSAT=1,2,5 ajaa vain osat.

const Asento := preload("res://tools/testit/asento.gd")
const B := preload("res://scripts/build.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Pose := preload("res://scripts/pose.gd")
const Rekvisiitta := preload("res://scripts/bikini_rekvisiitta.gd")
const Show := preload("res://scripts/kabinetti_show.gd")

const IHO_MM := 5.0
const HIUS_MM := 30.0  # hiukset painuvat (HIUS_PAINUMA 12 mm) ja heiluvat pään mukana
const VENYMA := 1.35
const VENYMA_PELI := 1.8  # irrotuksen aikana käsi vetää kierrettä
const NOPEUS := 7.0
const NIVEL_ASTE := 20  # tätä suurempi nivelrajan ylitys on vika (pienemmät listataan)

var main
var vikoja := 0
var kb
var cam: Camera3D
var _rako_osa := ""  # _kasi_rako: syvin käden luu ja käärmeen kohta
var _nivel_id := {}
var _show_id := {}  # kabinetin hahmot: nivelrajan rajaus on vika
var _show_nivel := []  # kabinetin NIVELRAJA-avaimet vaiheineen (_nivelvaihe)
var _kellojalki := []  # kabinetin kello vaiheittain (_nivelvaihe): tulostetaan, jos kulunut aika ei täsmää


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA kaarme_kuristus: " + t)


func _ok(cond: bool, t: String) -> bool:
	if cond:
		print("KUR OK " + t)
	else:
		_vika(t)
	return cond


## Tarkistus, joka lukee paistetun verkon (ihon läpimeno, kämmenen rako): ilman piirtoa pisteitä ei ole, joten sitä ei voi tehdä (V-481).
func _ok_verkko(cond: bool, t: String) -> bool:
	if DisplayServer.get_name() == "headless":
		print("KUR ei tarkistettu (headless): " + t)
		return true
	return _ok(cond, t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_kur_" + suffix + ".png")
	return "user://kur_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return  # ilman ikkunaa frame_post_draw ei laukea (V-373)
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))


func _odota(ehto: Callable, raja_s: float, mita: String) -> bool:
	var t := 0.0
	while not ehto.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > raja_s:
			_vika("aikaraja %.0f s: %s" % [raja_s, mita])
			return false
	return true


## Kuva testikameralla (pelin kamera palautetaan).
func _lahi(suffix: String, eye: Vector3, look: Vector3, up := Vector3.UP) -> void:
	var prev := get_viewport().get_camera_3d()
	cam.look_at_from_position(eye, look, up)
	cam.current = true
	await _snap(suffix)
	if is_instance_valid(prev):
		prev.current = true


## Tanssijan kasvot (ilmeet.gd): kanavan paino vähintään raja (tai enintään, jos raja < 0) ja lähikuva kasvoista
## edestä (jalkaterien suunta, kuten tools/testit/ilmeet.gd).
var _kasvo_akseli := Vector3.ZERO  # pään luun paikallinen akseli kasvoista eteen (_kasvot kalibroi)
var _ylos_akseli := Vector3.ZERO  # pään luun paikallinen akseli päälaelle


func _kasvot(d: Node3D, nimi: String, ehdot: Dictionary, kulma := 0.0) -> void:
	var ilm = d.get("ilmeet")
	if not _ok(ilm != null, "%s: tanssijalla on kasvot" % nimi):
		return
	var rivi := PackedStringArray()
	var ok := true
	for k: String in ehdot:
		var a: float = ilm.arvo(k)
		var r: float = ehdot[k]
		rivi.append("%s %.2f (%s %.2f)" % [k, a, ">=" if r >= 0.0 else "<=", absf(r)])
		ok = ok and (a >= r if r >= 0.0 else a <= -r)
	_ok(ok, "KUR ilme %s: %s" % [nimi, ", ".join(rivi)])
	# Kasvojen suunta pään luusta: luun akseli, joka pystyasennossa osoittaa vartalon etusuuntaan (jalkaterät), ja ylös luun
	# pituusakseli. Kamera lähellä (0,32 m), jotta istujan pää ei jää väliin; poskisuukossa sivulta (kulma).
	var sk: Skeleton3D = d.skeleton
	var hx: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))
	var fwd: Vector3 = d.to_global(d.bone_position("ball_l")) - d.to_global(d.bone_position("foot_l"))
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3.BACK
	if _kasvo_akseli == Vector3.ZERO:  # kalibrointi pystyasennosta: luun akselit, jotka osoittavat eteen ja ylös
		var lb := hx.basis.orthonormalized()
		var akselit := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
		for ax: Vector3 in akselit:
			if _kasvo_akseli == Vector3.ZERO or (lb * ax).dot(fwd) > (lb * _kasvo_akseli).dot(fwd):
				_kasvo_akseli = ax
		for ax: Vector3 in akselit:
			if absf(ax.dot(_kasvo_akseli)) < 0.5 and (_ylos_akseli == Vector3.ZERO or (lb * ax).y > (lb * _ylos_akseli).y):
				_ylos_akseli = ax
		print("KUR kasvojen akselit pään luussa: eteen %s, ylös %s" % [_kasvo_akseli, _ylos_akseli])
	var paras: Vector3 = (hx.basis.orthonormalized() * _kasvo_akseli).normalized()
	var ylos: Vector3 = (hx.basis.orthonormalized() * _ylos_akseli).normalized()
	var etu: Vector3 = paras.rotated(ylos, deg_to_rad(kulma))
	var kohde: Vector3 = hx.origin + ylos * 0.04 + paras * 0.06
	var fov := cam.fov
	cam.fov = 45.0
	await _lahi("ilme_%s" % nimi, kohde + etu * 0.32, kohde, ylos)
	cam.fov = fov


func _suunnat() -> Array:
	var b: Basis = kb.stage_dancer.global_basis
	return [(b * Vector3(0, 0, -1)).normalized(), (b * Vector3(1, 0, 0)).normalized()]


func _osa(n: int) -> bool:
	var o := OS.get_environment("KUR_OSAT")
	return o == "" or str(n) in o.split(",")


func _uusi_ilta() -> void:
	main._kuristus_day = -1
	main._kuristus_t = -1.0
	main._kuristus_odotus = -1.0
	main._kabinetti_day = -1
	kb.kabinetti_auki(false)
	kb.stage_snake.palauta()
	main.clock_min = 22.5 * 60.0
	kb.walker.position = Vector3(0.5, 0, -1.8)


func run() -> void:
	Nivelet.loki = true
	await _odota(func() -> bool: return main.state == "ulkona" and not main.cutscene.busy, 60.0, "pelin alku")
	main.tilat.firsts.erase("kaarme_kuristus")  # ajokansion vanha tallennus
	main.clock_min = 22.5 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	main.kajaani.enter_at(main.kajaani.spots["titty_twister"][0], 0.0)
	await _frames(10)
	main._on_kajaani_acted("titty_twister")
	await _frames(40)
	if main.state != "in_kbaari" or main.kbaari_int.stage_snake == null:
		_vika("Titty Twisteriin ei päästy (tila %s)" % main.state)
		return
	kb = main.kbaari_int
	cam = Camera3D.new()
	cam.near = 0.02
	cam.fov = 42.0
	kb.add_child(cam)
	main._testi_hud = true  # --nohud ei piilota HUDia: paluun tarkistus näkee sen
	if OS.get_environment("KURISTUS_VIDEO") != "":
		await _video()
		return
	_ok(main._kuristus_t >= 40.0 and main._kuristus_t <= 90.0, "ensimmäinen käynti ajastaa 45-90 s (%.0f)" % main._kuristus_t)
	if kb.stage_snake.tila == "tanssi" and kb.stage_snake._strip < 0.0:
		await _frames(20)
		await _kasvot(kb.stage_dancer, "lava_tanssi", {"silmat_viiru": 0.35, "hymy": 0.3})
	if _osa(1):
		await _logiikka()
	if _osa(2):
		await _kierre()
	if _osa(3):
		await _vastaamatta()
	if _osa(4):
		await _poistuminen()
	if _osa(8):
		await _kesken_riisumisen()
	if _osa(7):
		await _epaonnistumiset()
	if _osa(5):
		await _pelastus()
	if _osa(6):
		await _tallennus()
	if _osa(9):
		await _kabinetti()
	_nivelraportti()
	_puheaanet()
	print("KUR valmis: %s" % ("ei vikoja" if vikoja == 0 else "[%d vikaa]" % vikoja))


# --- 1 Laukaisu --------------------------------------------------------------------

func _logiikka() -> void:
	print("KUR --- 1 laukaisu")
	var ehto := func(odotus: String, mita: String) -> void:
		var e: String = main._kuristus_ehdot()
		_ok(e == odotus, "ehdot %s: \"%s\"" % [mita, e])
	_uusi_ilta()
	await _frames(3)
	ehto.call("", "klo 22.30")
	main.clock_min = 21.0 * 60.0
	ehto.call("kello", "klo 21.00")
	main._kuristus_t = 50.0
	await _frames(20)
	_ok(is_equal_approx(main._kuristus_t, 50.0), "ajastin ei kulu klo 21")
	main.clock_min = 45.0
	ehto.call("kello", "klo 00.45")
	main.clock_min = 10.0
	ehto.call("", "klo 00.10")
	main.clock_min = 22.5 * 60.0
	main._kuristus_day = main.day
	ehto.call("paiva", "jo tänään")
	main._kuristus_day = -1
	kb.busy = true
	ehto.call("busy", "busy-tilassa")
	_ok(main._minigame_open(), "sammumissuoja: baarin minipeli näkyy _minigame_open():lle")
	kb.busy = false
	kb.stage_snake.dancing = false
	ehto.call("tanko", "amatööriesityksen aikana")
	kb.stage_snake.dancing = true
	await _frames(20)
	_ok(main._kuristus_t < 50.0, "ajastin kuluu klo 22.30 (%.2f)" % main._kuristus_t)
	main._kuristus_t = -1.0


# --- 2 Kierre ----------------------------------------------------------------------

func _kierre() -> void:
	print("KUR --- 2 ennakko ja kierre")
	_uusi_ilta()
	var s = kb.stage_snake.snake
	var kt = kb.stage_snake
	main._kuristus_t = 12.1
	await _odota(func() -> bool: return kt.tila == "ennakko", 5.0, "ennakko")
	await get_tree().create_timer(1.6).timeout
	await _snap("ennakko_sali")
	var dn: Node3D = kb.stage_dancer
	var su := _suunnat()
	var f: Vector3 = su[0]
	var r: Vector3 = su[1]
	var c := dn.global_position + Vector3.UP * 1.42
	await _lahi("ennakko", c + f * 1.9 + r * 0.5, c - Vector3.UP * 0.1)
	main._kuristus_t = 0.01
	await _odota(func() -> bool: return main._kuristus_odotus >= 0.0, 5.0, "hälytys")
	_ok(kb.spots.has("pelasta") and not kb.spots.has("lava"), "hälytyksessä piste pelasta on ja lava ei")
	_ok(not kb.bouncer.visible, "portsari on tupakalla")
	_ok(main._kuristus_day == main.day, "kuristus kirjattu tälle päivälle")
	main._kuristus_odotus = 60.0  # mittausten ajaksi
	var nop := 0.0
	var ven := 0.0
	var pahin := 0.0
	var hius := 0.0
	var naytteet := 0
	var seur := 0.25
	var kuvattu := false
	var jalki := OS.get_environment("KUR_JALKI") != ""  # venymä joka ruudulta (V-375)
	while kt._kt < 3.2:
		await get_tree().process_frame
		nop = maxf(nop, s.max_nopeus())
		ven = maxf(ven, s.venyma().x)
		if jalki:
			print("KUR jälki %.3f s: venymä %.3f väli %d, ruutu %.3f s, kiristys %.2f" % [kt._kt, s.venyma().x, int(s.venyma().y), get_process_delta_time(), s.kiristys])
		if kt._kt >= seur:
			seur += 0.4
			naytteet += 1
			var iho: Dictionary = s.syvyys_iho()
			pahin = maxf(pahin, iho.iho_mm)
			hius = maxf(hius, iho.hius_mm)
			print("KUR siirtymä %.2f s: iho %.1f mm (%s), hiukset %.1f mm, venymä %.2f, nopeus %.1f m/s" % [kt._kt, iho.iho_mm, iho.iho_luu, iho.hius_mm, s.venyma().x, s.max_nopeus()])
		if kt._kt > 1.2 and not kuvattu:
			kuvattu = true
			await _lahi("kiertyy", c + f * 1.9 + r * 0.6, c)
	_ok_verkko(pahin <= IHO_MM, "siirtymän ihon läpimeno enintään %.1f mm (%.1f)" % [IHO_MM, pahin])
	_ok(nop <= NOPEUS, "siirtymän suurin nopeus %.1f m/s" % nop)
	print("KUR siirtymän suurin venymä %.2f, hiukset %.1f mm" % [ven, hius])
	await _snap("halytys_sali")
	# Asento paikallaan: mitat ja kuvat joka suunnasta.
	var iho2: Dictionary = s.syvyys_iho()
	print("KUR kierre: iho %.1f mm, hiukset %.1f mm, venymä %.2f (väli %d, kierre %d..%d), itseväli %.2f, kierroksia %.2f, %.1f ms/ruutu" % [iho2.iho_mm, iho2.hius_mm,
		s.venyma().x, int(s.venyma().y), s._c0, s.LOPPU_I, s.itsevali(), s.kierrokset(), s.process_us / 1000.0])
	_ok(s.kierrokset() >= 1.0, "kierroksia vähintään 1,0 (%.2f)" % s.kierrokset())
	_ok_verkko(iho2.iho_mm <= IHO_MM, "kierteen ihon läpimeno %.1f mm" % iho2.iho_mm)
	_ok(iho2.hius_mm <= HIUS_MM, "hiusten painuma %.1f mm" % iho2.hius_mm)
	_ok(s.venyma().x <= VENYMA, "kierteen venymä %.2f" % s.venyma().x)
	_ok(s.itsevali() >= 0.95, "kierrokset eivät mene toistensa sisään (%.2f)" % s.itsevali())
	_ok(s.process_us < 7000.0, "käärmeen laskenta %.1f ms ruudussa" % (s.process_us / 1000.0))
	for i in s._p.size():
		if is_nan(s._p[i].x):
			_vika("käärmeen piste %d on NaN" % i)
			break
	await _lahi("kurista_edesta", c + f * 1.15, c)
	await _lahi("kurista_sivulta", c + r * 1.15 + f * 0.1, c)
	await _lahi("kurista_vasen", c - r * 0.9 + f * 0.7, c)
	await _lahi("kurista_takaa", c - f * 0.45 + r * 0.95 + Vector3.UP * 0.1, c)
	await _lahi("kurista_ylhaalta", c + Vector3.UP * 0.95 + f * 0.05, c, f)
	await _odota(func() -> bool: return kt.kiristys > 0.95, 8.0, "puristus")
	await _frames(10)
	var iho3: Dictionary = s.syvyys_iho()
	_ok_verkko(iho3.iho_mm <= IHO_MM, "puristuksen ihon läpimeno %.1f mm" % iho3.iho_mm)
	await _lahi("puristus", c + (f + r * 0.4).normalized() * 0.72 + Vector3.UP * 0.05, c + Vector3.UP * 0.03)
	await _lahi("kadet_lahi", c + (f - r * 0.8).normalized() * 0.6, c + Vector3.UP * 0.03)
	for lr: String in ["_l", "_r"]:
		var rako := _kasi_rako(dn, lr)
		_ok_verkko(rako > -9.0 and rako < 20.0, "tanssijan kämmenen rako käärmeeseen %s %.1f mm" % [lr, rako])
	_ok(Asento.solids(dn, kb) == 0, "tanssija ei mene kiinteisiin kappaleisiin")


## Käden pienin rako käärmeen pintaan (mm, negatiivinen = sisällä).
func _kasi_rako(ch: Node3D, lr: String) -> float:
	var s = kb.stage_snake.snake
	var bones := ["hand" + lr]
	for fn in ["thumb", "index", "middle", "ring", "pinky"]:
		for k in ["01", "02", "03"]:
			bones.append("%s_%s%s" % [fn, k, lr])
	var w: Array = []
	var pts := Pose.limb_points(ch, kb, bones, 1, w)
	var m := INF
	for i in range(8, 47):
		var a: Vector3 = s.point_in(i, kb)
		var b: Vector3 = s.point_in(i + 1, kb)
		var rs: float = lerpf(s.sade(i), s.sade(i + 1), 0.5)
		for k in pts.size():
			var q := pts[k]
			if q.distance_squared_to(a) < 0.04:
				var d := q.distance_to(Geometry3D.get_closest_point_to_segment(q, a, b)) - rs
				if d < m:
					m = d
					var bw := -1.0
					for bn: String in w[k]:
						if float(w[k][bn]) > bw:
							bw = w[k][bn]
							_rako_osa = "%s, kohta %d" % [bn, i]
	return m * 1000.0


# --- 3 ja 4 ------------------------------------------------------------------------

func _halytys() -> void:
	_uusi_ilta()
	await _frames(2)
	main._kuristus_alku()
	await _frames(2)


func _vastaamatta() -> void:
	print("KUR --- 3 vastaamatta")
	await _halytys()
	var m0: float = main.money
	await get_tree().create_timer(2.8).timeout
	main._on_kbaari_acted("tiski")
	await _frames(3)
	var odotus0: float = main._kuristus_odotus
	await get_tree().create_timer(1.0).timeout
	_ok(main._talk_box.is_open() and is_equal_approx(main._kuristus_odotus, odotus0), "hälytyksen aika ei kulu tiskikeskustelussa (%.1f s)" % odotus0)
	main._talk_box.close()
	await _frames(10)
	_ok(main._kuristus_odotus < odotus0, "aika jatkuu keskustelun jälkeen")
	main._kuristus_odotus = 0.3
	await _odota(func() -> bool: return kb.busy, 4.0, "Rami lähtee")
	await get_tree().create_timer(1.3).timeout
	await _snap("rami_juoksee")
	await _odota(func() -> bool: return kb.stage_snake.tila == "toipuu", 12.0, "Rami lavalla")
	_ok(not kb.stage_snake.snake.visible, "käärme on piilossa")
	await get_tree().create_timer(1.2).timeout
	await _snap("ohi_rami_sali")
	var dn: Node3D = kb.stage_dancer
	var d := dn.global_position
	await _lahi("ohi_rami", d + Vector3(2.6, 1.5, 1.6), d + Vector3(0.5, 0.8, 0.2))
	var rh: Vector3 = kb.bouncer.global_transform * kb.bouncer.bone_position("Head")
	var rf: Vector3 = kb.bouncer.global_basis * Vector3(0, 0, -1)
	await _lahi("rami_savuke", rh + rf * 0.5 + Vector3.UP * 0.05 + rf.cross(Vector3.UP) * 0.2, rh + Vector3.UP * 0.04)
	_ok(not kb.busy and kb.walker.controls_enabled, "ohjaus palasi Ramin jälkeen")
	_ok(main.money == m0 and not main.has_tt_kortti, "ei palkintoa")
	_ok(main._kuristus_day == main.day and main._kuristus_ehdot() == "paiva", "ei toista kertaa samana päivänä")
	_ok(kb.spots.has("lava") and not kb.spots.has("pelasta"), "lavan piste palasi")
	await _odota(func() -> bool: return kb.stage_snake.tila == "lepo", 12.0, "tanssija jatkaa ilman käärmettä")
	_ok(kb.kuristus._sakki.visible, "Make on säkissä tiskillä")
	await _lahi("sakki", kb.to_global(Vector3(-2.2, 1.75, -1.9)), kb.to_global(Vector3(-2.35, 1.35, -3.45)))
	await _odota(func() -> bool: return kb.kuristus._ajo == null, 25.0, "Rami takaisin ovelle")
	_ok(kb.bouncer.visible and kb.bouncer.position.distance_to(Vector3(5.9, 0, 2.7)) < 0.05 and kb.kuristus._savuke == null, "Rami palasi ovelle ilman savuketta")


func _poistuminen() -> void:
	print("KUR --- 4 poistuminen kesken")
	await _halytys()
	await get_tree().create_timer(0.8).timeout
	main._on_kbaari_exited()
	_ok(main.state == "in_kajaani" and main._kuristus_odotus < 0.0, "ulos kesken hälytyksen")
	await _frames(20)
	main._on_kajaani_acted("titty_twister")
	await _frames(20)
	_ok(main.state == "in_kbaari" and kb.spots.has("lava") and not kb.spots.has("pelasta") and kb.bouncer.visible and not kb.kuristus.halytys,
		"uusi käynti alkaa normaalitilassa")
	_ok(kb.stage_snake.tila == "lepo" and not kb.stage_snake.snake.visible, "Make on laatikossa loppuillan (%s)" % kb.stage_snake.tila)
	main._kuristus_day = main.day - 1
	main._on_kbaari_exited()
	await _frames(10)
	main._on_kajaani_acted("titty_twister")
	await _frames(20)
	_ok(kb.stage_snake.tila == "tanssi" and kb.stage_snake.snake.visible, "uutena päivänä Make on taas harteilla")


# --- 8 Kesken riisumisen ------------------------------------------------------------

## Ennakko alkaa kesken riisumisen: (a) kädet selän takana solmulla, yläosa päällä: riisuminen perutaan, yläosa jää
## päälle ja kädet palaavat pehmeästi; (b) yläosa kädessä: se heitetään lavalle ja laput jäävät näkyviin. Uusi ilta
## palauttaa yläosan. Joka ruudussa: yläosa piilossa => laput näkyvissä.
func _kesken_riisumisen() -> void:
	print("KUR --- 8 kesken riisumisen")
	var kt = kb.stage_snake
	var dn: Node3D = kb.stage_dancer
	if dn.get("tupsut") == null or dn.tupsut == null:
		_vika("tanssijalla ei lappuja: riisumista ei voi kokeilla")
		return
	var su := _suunnat()
	var f: Vector3 = su[0]
	var r: Vector3 = su[1]
	var c := dn.global_position + Vector3.UP * 1.15
	var paljas := [0]
	var peitto := func() -> void:
		if not dn.top_visible() and not dn.tupsut.pasty_visible():
			paljas[0] += 1
	for vaihe: Array in [["solmu", 2.0], ["kadessa", 3.5]]:
		_uusi_ilta()
		main._kuristus_ennakko = false
		await _frames(2)
		kt.strip_now()
		await _odota(func() -> bool: return kt.stripping() >= float(vaihe[1]), 15.0, "riisuminen %.1f s" % vaihe[1])
		await _lahi("riisu_%s_ennen" % vaihe[0], c + f * 1.5 + r * 0.9, c)
		var piti: bool = kt.prop.state == Rekvisiitta.HELD
		main._kuristus_t = 12.05
		await _odota(func() -> bool: return kt.tila == "ennakko", 5.0, "ennakko kesken riisumisen")
		var t0: float = kt._t
		var tp: float = kt._t
		var pl: Vector3 = dn.bone_position("hand_l")
		var pr: Vector3 = dn.bone_position("hand_r")
		var nopein := 0.0
		var kuvattu := false
		while kt._t - t0 < 3.5:  # peruutus (enintään R_OFF / PERU_NOPEUS) ja 1 s asentoon B
			await get_tree().process_frame
			peitto.call()
			var dt: float = kt._t - tp
			if dt <= 0.0:
				continue
			var nl: Vector3 = dn.bone_position("hand_l")
			var nr: Vector3 = dn.bone_position("hand_r")
			nopein = maxf(nopein, maxf(nl.distance_to(pl), nr.distance_to(pr)) / dt)
			if OS.has_environment("KUR_LOKI"):
				print("KUR paluu %.2f s: dt %.3f, irti %.2f, tila %s, asento %.2f, vasen %.2f m/s %s, oikea %.2f m/s %s" % [kt._t - t0, dt, kt._irti, kt.tila,
					kt.pose_w(), nl.distance_to(pl) / dt, nl, nr.distance_to(pr) / dt, nr])
			pl = nl
			pr = nr
			tp = kt._t
			if not kuvattu and kt._t - t0 >= 0.4:
				kuvattu = true
				await _lahi("riisu_%s_paluu" % vaihe[0], c + f * 1.5 + r * 0.9, c)
				tp = kt._t
				pl = dn.bone_position("hand_l")
				pr = dn.bone_position("hand_r")
		main._kuristus_t = -1.0  # ei kuristusta tällä kertaa
		await _lahi("riisu_%s_jalkeen" % vaihe[0], c + f * 1.5 + r * 0.9, c)
		print("KUR kesken riisumisen (%s): yläosa %s, riisuminen %.2f, rekvisiitta %d (piti %s), kädet nopeimmillaan %.2f m/s, kierteet %.2f/%.2f" % [
			vaihe[0], "päällä" if dn.top_visible() else "pois", kt.stripping(), kt.prop.state, piti, nopein, kt.snake.slide_l, kt.snake.slide_r])
		_ok(nopein < 2.5, "kädet palaavat riisumisesta pehmeästi (%s, %.2f m/s)" % [vaihe[0], nopein])
		_ok(kt.snake.slide_l == 0.0 and kt.snake.slide_r == 0.0, "kierteet takaisin kyynärvarsilla (%s)" % vaihe[0])
		if vaihe[0] == "solmu":
			_ok(dn.top_visible() and kt.stripping() < 0.0 and not piti, "solmulla keskeytetty riisuminen perutaan, yläosa päällä")
		else:
			_ok(piti and kt.prop.state == Rekvisiitta.LANDED and not dn.top_visible() and dn.tupsut.pasty_visible(),
				"kädessä ollut yläosa heitetään lavalle, laput näkyvät (tila %d)" % kt.prop.state)
	_uusi_ilta()
	await _frames(4)
	_ok(dn.top_visible() and kt.prop.state == Rekvisiitta.HIDDEN and kt.stripping() < 0.0, "uusi ilta: yläosa takaisin")
	_ok(paljas[0] == 0, "yläosa piilossa => laput näkyvissä joka ruudussa (%d ruutua ilman)" % paljas[0])


# --- 5 Pelastus --------------------------------------------------------------------

func _peli_alkaa() -> Node3D:
	await _halytys()
	await get_tree().create_timer(3.0).timeout
	kb.walker.position = kb.spots.pelasta[0]
	await _frames(6)
	_ok(kb.spot == "pelasta" and kb.hint.contains("Hyppää lavalle"), "pelastuspisteen vihje \"%s\"" % kb.hint)
	main._on_kbaari_acted("pelasta")
	await _frames(3)
	return main._kuristus_game


func _pelastus() -> void:
	print("KUR --- 5 pelastus")
	var fr: Array = main.tilat.firsts
	if "kaarme_pelastus" in fr:
		fr.erase("kaarme_pelastus")
	main.has_tt_kortti = false
	var m0: float = main.money
	var maine0: float = main.maine
	var miel0: float = main.mielihyva
	var stressi0: float = main.tilat.value("stressi")
	var g = await _peli_alkaa()
	if g == null:
		_vika("pelastuspeli ei alkanut")
		return
	_nivel_id[g._me.get_instance_id()] = "pelastaja"
	_ok(kb.busy and not kb.walker.visible and not main._hud.visible and g._cam.current, "pelin alku: busy, kävelijä ja HUD piilossa, oma kamera")
	g._rng.seed = 7
	await get_tree().create_timer(0.35).timeout
	await _snap("peli_hyppy")
	await _odota(func() -> bool: return g._vaihe == "tartu", 5.0, "tartu-vaihe")
	await get_tree().create_timer(0.7).timeout
	await _snap("peli_alku")
	_ohje(g, "interact")
	# Tahallinen ohi.
	await _odota(func() -> bool: return g._vaihe == "tartu" and g._sy == "heilu" and g._syt > 0.3, 5.0, "heilunta")
	var h0: float = g._happi
	g.tartu()
	_ok(g._ohi == 1 and g._happi < h0 - 2.5, "tarttuminen ohi: happi laskee, ohi %d" % g._ohi)
	await get_tree().create_timer(0.25).timeout
	await _snap("tartu_ohi")
	await _odota(func() -> bool: return g.state().ulottuu and g._syt > 0.1 and g._jaahy <= 0.0, 12.0, "pää pysähtyy")
	await _snap("tartu")
	_rajaus(g, "tartu")
	if not g.state().ulottuu:
		await _odota(func() -> bool: return g.state().ulottuu, 8.0, "pää pysähtyy uudestaan")
	g.tartu()
	_ok(g._vaihe == "kierra", "ote niskasta onnistui")
	await get_tree().create_timer(0.9).timeout
	_ohje(g, "pair")
	_mitat(g, "ote")
	await _otekuvat(g)
	# Ohjauksen säännöt.
	await _odota(func() -> bool: return g._rytmi == "loysa" and g._rt < 0.6, 8.0, "löysä")
	var v0: float = g._vap
	g.veda(g._odotettu)
	_ok(g._vap > v0, "oikea vuoro avaa kierrettä")
	v0 = g._vap
	g.veda(g._odotettu)  # sama ruutu: liian nopea
	_ok(is_equal_approx(g._vap, v0) and g._lipsut == 0, "alle 0,09 s:n väli ei vaikuta")
	await get_tree().create_timer(0.15).timeout
	g.veda(-g._odotettu)
	_ok(g._lipsut == 1 and g._vap < v0, "sama käsi kahdesti: ote lipsuu")
	await _odota(func() -> bool: return g._rytmi == "puristus", 8.0, "puristus")
	await get_tree().create_timer(0.2).timeout
	await _snap("puristus_peli")
	await _kasvot(kb.stage_dancer, "kuristus", {"kulmat_sisa": 0.6, "suu_auki": 0.2, "hymy": -0.1})
	_ok(g._ohje().begins_with("ODOTA"), "puristuksen ohje \"%s\"" % g._ohje())
	var vp: float = g._vap
	g.veda(g._odotettu)
	_ok(g._vap <= vp, "veto puristuksessa ei auta")
	g.bot = 0.2
	var seur := 0.35
	var n := 0
	while is_instance_valid(g) and g._vaihe in ["tartu", "kierra", "riuhtaisu"]:
		await get_tree().process_frame
		if is_instance_valid(g) and g._vaihe == "kierra" and g._vap_naky >= seur:
			n += 1
			seur += 0.55
			await _snap("kierre%d" % n)
			if not is_instance_valid(g) or g._vaihe != "kierra":
				break
			var k := g.to_global(g._kaula()) as Vector3
			await _lahi("kierre%d_lahi" % n, k + (g._f * 0.75 - g._r * 0.6 + Vector3.UP * 0.25), k + Vector3.UP * 0.12)
			_mitat(g, "kierre %d (auki %.2f)" % [n, g._vap_naky])
	_ok(is_instance_valid(g) and g._vaihe == "vapaa", "pelastus onnistui")
	if is_instance_valid(g):
		print("KUR KESTO %.1f s, happi %.0f" % [g._t, g._happi])
		await get_tree().create_timer(1.3).timeout
		await _snap("vapaa")
		await _odota(func() -> bool: return g._vaihe == "loppu", 6.0, "musta")
		await get_tree().create_timer(1.2).timeout
		await _snap("onnistui")
		_ok(kb.stage_snake.tila == "toipuu", "tanssija toipuu")
		# toipuminen: ensin tuska (yskii, kaarmetanssi.gd _ilme), kulmat koholla sisältä myös helpotuksessa
		await _kasvot(kb.stage_dancer, "toipuu", {"kulmat_sisa": 0.4})
	await _odota(func() -> bool: return main._kuristus_game == null, 8.0, "pelin loppu")
	await _frames(5)
	await _snap("jalkeen_sali")
	_ok(not kb.busy and kb.walker.visible and kb.walker.controls_enabled and main._hud.visible and not CamCtl.free_mouse and kb.walker._cam.current,
		"paluu: kävelijä, HUD, hiiri ja kamera")
	print("KUR --- 6 palkinnot")
	_ok(main.money >= m0 + 100.0 + 4.0 and main.money <= m0 + 131.0, "satanen ja juomarahat (%.2f -> %.2f)" % [m0, main.money])
	_ok(is_equal_approx(main.maine, minf(maine0 + 6.0, 100.0)), "maine +6 (%.0f -> %.0f)" % [maine0, main.maine])
	_ok(is_equal_approx(main.mielihyva, minf(miel0 + 5.0, 100.0)), "mielihyvä +5")
	_ok(main.tilat.value("stressi") >= minf(stressi0 + 0.1, 1.0) - 0.001, "stressi helpottaa (%.2f -> %.2f)" % [stressi0, main.tilat.value("stressi")])
	_ok("kaarme_pelastus" in main.tilat.firsts, "ensikerta kaarme_pelastus kirjattu")
	_ok(int(main.endings.counts.get("maken_kesyttaja", 0)) >= 1, "legendaarinen hetki Maken kesyttäjä")
	_ok(main.has_tt_kortti, "kanta-asiakaskortti")
	_ok(kb.spots.has("kabinetti") and main._kabinetti_day == main.day, "kabinetti auki tänä iltana")
	_ok(is_equal_approx(main._kaj_hinta("titty_twister", "tuoppi"), 0.7 * float(main.KAJ_TISKIT.titty_twister.menu.tuoppi[1]))
		and is_equal_approx(main._kaj_hinta("domino", "tuoppi"), float(main.KAJ_TISKIT.domino.menu.tuoppi[1])), "alennus vain Titty Twisterissä (%.2f)" % main._kaj_hinta("titty_twister", "tuoppi"))
	var repussa := false
	for it: Dictionary in main.inventory_items():
		if it.icon == "tt_kortti":
			repussa = true
	_ok(repussa, "kortti näkyy repussa")
	# Tiskillä alennettu hinta näkyy ja veloitetaan.
	kb.walker.position = kb.spots.tiski[0]
	await _frames(6)
	main._on_kbaari_acted("tiski")
	await _frames(6)
	var m1: float = main.money
	await _snap("tiski_alennus")
	var vaihto: Dictionary = main._talk_options()[0]
	main._talk_choose(vaihto.id)
	_ok(absf(m1 - main.money - main._kaj_hinta("titty_twister", str(vaihto.id).trim_prefix("tiski_"))) < 0.01, "tiskiltä alennettu hinta (%s)" % vaihto.get("text", vaihto.get("label", "")))
	main._talk_box.close()
	await _frames(10)
	main._inventory.toggle()
	await _frames(40)
	await _snap("reppu")
	main._inventory.toggle()
	await _frames(20)


func _ohje(g, mita: String) -> void:
	var t: String = g._ohje()
	var osat: Array = [Settings.cap("mount")] + ([Settings.cap("interact", "Hiiri vasen")] if mita == "interact" else [Settings.pair("left", "right")])
	var kaikki := true
	for o: String in osat:
		if not t.contains(o) and not t.begins_with("ODOTA"):
			kaikki = false
	_ok(kaikki, "näppäinohje asetuksista: \"%s\"" % t)


func _rajaus(g, vaihe: String) -> void:
	var k: Dictionary = g.kehys()
	print("KUR RAJAUS %s: kaula %s, kierre %.0f px, käärmeen pää %s %.0f px, pelastaja %s, kädet %s %s" % [vaihe, k.kaula.snappedf(0.01), k.kierre_px,
		k.kaarme.snappedf(0.01), k.kaarme_px, k.pelastaja.snappedf(0.01), k.kasi_r.snappedf(0.01), k.kasi_l.snappedf(0.01)])
	_ok(absf(k.kaula.x - 0.5) <= 0.1 and absf(k.kaula.y - 0.47) <= 0.1, "kaula ruudun keskellä")
	_ok(k.kierre_px >= 85.0 and k.kierre_px <= 165.0, "kierteen koko %.0f px" % k.kierre_px)
	for nm: String in ["tanssija", "kaarme", "pelastaja", "kasi_r"]:
		var p: Vector2 = k[nm]
		if p.x < 0.04 or p.x > 0.96 or p.y < 0.08 or p.y > 0.86:
			_vika("%s ruudun reunalla %s (%s)" % [nm, p, vaihe])
	if vaihe == "tartu":
		_ok(k.kaarme_px >= 38.0, "käärmeen pää vähintään 40 px (%.0f)" % k.kaarme_px)


func _mitat(g, nimi: String) -> void:
	var s = kb.stage_snake.snake
	var iho: Dictionary = s.syvyys_iho()
	var rr := _kasi_rako(g._me, "_r")
	var ro := _rako_osa
	var rl := _kasi_rako(g._me, "_l")
	print("KUR %s: iho %.1f mm (%s), hiukset %.1f, venymä %.2f, kädet r %.1f mm (%s) l %.1f mm (%s, pito %d)" % [nimi, iho.iho_mm, iho.iho_luu, iho.hius_mm,
		s.venyma().x, rr, ro, rl, _rako_osa, g._vasen_piste(g._me.transform * g._me.bone_position("upperarm_l"))])
	_ok_verkko(iho.iho_mm <= IHO_MM + 3.0, "ihon läpimeno pelissä %.1f mm (%s)" % [iho.iho_mm, nimi])
	_ok(s.venyma().x <= VENYMA_PELI, "venymä pelissä %.2f (%s)" % [s.venyma().x, nimi])
	_ok(rr > -12.0 and rr < 12.0, "oikea käsi kiinni Makessa (%s)" % nimi)
	_ok(rl > -12.0, "vasen käsi ei mene Maken sisään (%s)" % nimi)
	_ok(Asento.solids(g._me, kb) == 0, "pelastaja ei mene kappaleisiin eikä tanssijaan (%s)" % nimi)
	var tanko: Vector3 = kb.POLE - g.position
	var d := Vector2(g._me.position.x - tanko.x, g._me.position.z - tanko.z).length()
	_ok(d >= 0.2, "etäisyys tankoon %.2f m (%s)" % [d, nimi])
	_rajaus(g, "kierra")


func _otekuvat(g) -> void:
	var s = kb.stage_snake.snake
	var o := g.global_position as Vector3
	var p: Vector3 = kb.to_global(s.point_in(45, kb))
	await _lahi("ote_oikea", p + (g._f * 0.55 - g._r * 0.25 + Vector3.UP * 0.15), p)
	await _lahi("ote_oikea2", p + (-g._r * 0.5 + Vector3.UP * 0.3 - g._f * 0.1), p)
	var h: Vector3 = g._me.global_transform * g._me.bone_position("hand_l")
	await _lahi("ote_vasen", h + (g._r * 0.05 - g._f * 0.25 + Vector3.UP * 0.5), h, g._f)
	await _lahi("ote_vasen2", h + (-g._f * 0.35 - g._r * 0.35 + Vector3.UP * 0.25), h)


# --- 7 Epäonnistumiset -------------------------------------------------------------

func _epaonnistumiset() -> void:
	print("KUR --- 7 epäonnistumiset")
	var kortti0: bool = main.has_tt_kortti
	var g = await _peli_alkaa()
	if g == null:
		_vika("peli ei alkanut")
		return
	var tulos := []
	g.finished.connect(func(r: String, st: Dictionary) -> void: tulos.append([r, st]))
	await _odota(func() -> bool: return g._vaihe == "rami", 45.0, "happi loppuu")
	_ok(is_instance_valid(g) and g._t >= 28.0 and g._t <= 42.0, "toimettomuus: Rami tulee %.1f s:ssa" % g._t)
	await get_tree().create_timer(1.2).timeout
	await _snap("epaonnistui_rami")
	await _odota(func() -> bool: return g._vaihe == "loppu", 14.0, "Rami lavalla")
	await get_tree().create_timer(1.0).timeout
	await _snap("epaonnistui")
	await _odota(func() -> bool: return main._kuristus_game == null, 8.0, "pelin loppu")
	_ok(not tulos.is_empty() and tulos[0][0] == "portsari", "tulos portsari")
	_ok(main.has_tt_kortti == kortti0 and not kb.spots.has("kabinetti"), "ei korttia eikä kabinettia")
	_ok(not kb.busy and kb.walker.visible and kb.walker.controls_enabled, "ohjaus palasi")
	await _odota(func() -> bool: return kb.kuristus._ajo == null, 25.0, "Rami ovelle")
	g = await _peli_alkaa()
	tulos.clear()
	g.finished.connect(func(r: String, st: Dictionary) -> void: tulos.append([r, st]))
	await _odota(func() -> bool: return g._vaihe == "tartu", 5.0, "tartu")
	Input.action_press("mount")
	await _frames(2)
	Input.action_release("mount")
	_ok(g._loppu == "lopetti", "F: Rami hoitaa")
	await _odota(func() -> bool: return main._kuristus_game == null, 20.0, "luovutus")
	_ok(not tulos.is_empty() and tulos[0][0] == "lopetti", "tulos lopetti")
	await _odota(func() -> bool: return kb.kuristus._ajo == null, 25.0, "Rami ovelle")


# --- 9 Kabinetti -------------------------------------------------------------------

var _sis_ruutuja := 0
var _sis_paljas := 0
var _sis_rikkeet := 0


func _ready() -> void:
	process_priority = 1000  # vahti ruudun viimeisenä: show'n ja testin kamera ovat jo paikallaan


func _process(_delta: float) -> void:
	if main != null and kb != null:
		_sisalto()


## Sisältövahti joka ruudulla show'n omasta vahdista riippumatta: alaosa näkyvissä, ei Genitals-verkkoa, ja yläosan ollessa
## pois nännilaput näkyvät. Laput peittävät (tupsuvaiheessa tarkistetaan T.coverage), joten tanssija saa näkyä edestä
## (käyttäjän päätös 2026-12-22; suunnitelman kohta 6 vaati alun perin kameran tanssijan taakse). Musta ruutu ja
## piilotettu tanssija ohitetaan.
func _sisalto() -> void:
	var s = main._kabinetti_show
	if s == null or not is_instance_valid(s) or s._d == null or not (s._d as Node3D).is_visible_in_tree():
		return
	if s._musta != null and s._musta.color.a >= 0.99:
		return
	var vc := get_viewport().get_camera_3d()
	if vc == null:
		return
	_sis_ruutuja += 1
	var d: Node3D = s._d
	var osat: Dictionary = Mpfb.meshes(d.skeleton)
	var syy := ""
	if not (osat.has("Pants_bikini") and (osat.Pants_bikini as Node3D).visible):
		syy = "alaosa piilossa"
	elif osat.has("Genitals"):
		syy = "Genitals-verkko"
	elif not d.top_visible():
		_sis_paljas += 1
		if d.tupsut == null or not d.tupsut.pasty_visible():
			syy = "yläosa pois ilman lappuja"
	if syy != "":
		_sis_rikkeet += 1
		if _sis_rikkeet <= 6:
			_vika("KUR SISÄLTÖ: %s (%s %.2f s, kamera %s)" % [syy, s._vaihe, s._vt, "show" if vc == s._cam else "testi"])


func _kabinetti() -> void:
	print("KUR --- 9 kabinetti")
	if main._kabinetti_day != main.day:  # osa ajettu yksin: pelastus (osa 5) avaa kabinetin
		_uusi_ilta()
		main._kabinetti_day = main.day
	kb.kabinetti_auki(true)
	main.tilat.firsts.erase("kabinetti")
	main.clock_min = 22.75 * 60.0
	_sis_ruutuja = 0
	_sis_paljas = 0
	_sis_rikkeet = 0
	kb.walker.position = kb.spots.kabinetti[0]
	await _frames(6)
	_ok(kb.spot == "kabinetti" and kb.hint.contains("Kabinetti"), "kabinetin piste \"%s\"" % kb.hint)
	await _snap("kabinetti_sali")
	var kp: Vector3 = kb.to_global(Vector3(5.17, 1.4, -2.0))
	await _lahi("kabinetti_ulkoa", kp + Vector3(-0.9, 0.5, 3.1), kp)
	var kello0: float = main.clock_min
	var miel0: float = main.mielihyva
	var stressi0: float = main.tilat.value("stressi")
	var lapset0: int = kb.get_child_count()
	var orvot0 := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	main._on_kbaari_acted("kabinetti")
	var s = main._kabinetti_show
	if s == null:
		_vika("kabinetti ei alkanut")
		return
	for v: String in s.JARJESTYS:
		s.test_pysayta[v] = true
	s.test_pysayta["verho"] = true
	_tanssi_seuranta(s)  # rinnalla, ilman awaitia
	for v: String in s.JARJESTYS:
		if not await _odota(func() -> bool: return s.test_odottaa == v, 40.0, "show %s" % v):
			return
		await _frames(20)
		var d: Node3D = s._d
		var p: Node3D = s._p
		if v == "sisaan":
			_ok(main.cutscene.busy and s._cam.current and not kb.walker.visible and not main._hud.visible, "show: välikohtauksen kehys ja oma kamera")
			_show_id[d.get_instance_id()] = "show tanssija"
			_show_id[p.get_instance_id()] = "show istuja"
			_ok(d.get("tupsut") != null and d.tupsut != null and d.top_visible(), "show'n tanssija lappuineen, yläosa päällä")
		await _snap("show_%s" % v)
		var ilmeen_ehdot: Dictionary = {"sisaan": {"hymy": 0.6}, "tanssi": {"silmat_viiru": 0.35}, "tuoli": {"silmat_viiru": 0.35},
			"nojaus": {"silmat_viiru": 0.35}, "yla": {"silmat_viiru": 0.35}, "heitto": {"hymy": 0.7}, "tupsut": {"hymy": 0.6},
			"lahella": {"suu_torvi": 0.6}, "valinta": {"hymy": 0.6}}[v]
		await _kasvot(d, "show_" + v, ilmeen_ehdot, 65.0 if v == "lahella" else 0.0)
		s._cam.current = true
		var a: int = Asento.solids(d, kb)
		var b: int = Asento.solids(p, kb)
		_ok(a == 0 and b == 0, "show %s: ei läpimenoja (tanssija %d, istuja %d)" % [v, a, b])
		_ok(Asento.seat_report(p, kb, Kalusteet.NT_ISTUIN, 0.0, s._f, true) == 0, "show %s: istuja tuolissa" % v)
		var ph: Vector3 = kb.to_global(p.transform * p.bone_position("Head"))
		var dh: Vector3 = kb.to_global(d.transform * d.bone_position("Head"))
		var f: Vector3 = kb.global_basis * s._f  # tuolista tanssijaan
		var sv: Vector3 = kb.global_basis * s._s
		match v:
			"sisaan":
				var dp: Vector3 = d.global_position
				await _lahi("show_sisaan_lahi", ph + f * 0.25 + sv * 0.35 + Vector3.UP * 0.1, dp + Vector3.UP * 0.95)
			"tanssi":
				await _lahi("show_tanssi_lahi", dh - f * 0.9 + Vector3.UP * 0.05 + sv * 0.35, dh + Vector3.UP * 0.05)
			"tuoli":
				var rk := Show.ylapuu_rako(Pose.limb_points(d, s._tuoli, Show.kasi_luut(d, "_r")))
				print("KUR selkänoja: oikean kämmenen rako yläpuuhun %.1f mm" % rk)
				_ok(rk >= -4.0 and rk <= 25.0, "kämmen selkänojan yläpuulla (%.1f mm)" % rk)
				var h: Vector3 = d.to_global(d.bone_position("hand_r"))
				await _lahi("show_tuoli_kasi", h + f * 0.35 + sv * 0.45 + Vector3.UP * 0.3, h)
			"nojaus":
				var suu: Vector3 = s._suu_nyt()
				var hd: Vector3 = p.transform * p.bone_position("Head")
				_ok(suu.distance_to(hd) > 0.25, "nojaus: kasvojen väli %.2f m" % suu.distance_to(hd))
				for sx: float in [-1.0, 1.0]:
					var lr := "_l" if sx < 0.0 else "_r"
					var rk := Show.kasinoja_rako(Pose.limb_points(d, s._tuoli, Show.kasi_luut(d, lr)), sx)
					print("KUR käsinoja %s: kämmenen rako %.1f mm" % [lr, rk])
					_ok(rk >= -4.0 and rk <= 25.0, "kämmen käsinojalla %s (%.1f mm)" % [lr, rk])
				var kc: Vector3 = kb.to_global(s._tuoli.position + Vector3.UP * 0.62) + f * 0.25
				await _lahi("show_nojaus_kadet", kc + f * 0.9 + sv * 0.9 + Vector3.UP * 0.55, kc)
				await _lahi("show_nojaus_sivu", kc - sv * 0.95 + f * 0.2 + Vector3.UP * 0.35, kc + Vector3.UP * 0.2)
			"yla":
				_ok(not d.top_visible() and d.tupsut.pasty_visible() and s._prop.state == Rekvisiitta.HELD,
					"yläosa pois, laput näkyvät ja yläosa kädessä (tila %d)" % s._prop.state)
				await _lahi("show_yla_takaa", dh + f * 0.75 + Vector3.UP * 0.1 - sv * 0.3, ph)
				await _lahi("show_yla_kasi", dh + f * 0.6 + sv * 0.5 + Vector3.UP * 0.05, s._prop.global_position)
			"heitto":
				var hk: Vector3 = s._prop.global_position
				var kruunu: Vector3 = kb.to_global(s._kruunu()[0])
				print("KUR hattu: rekvisiitta %.0f mm kruunusta" % (hk.distance_to(kruunu) * 1000.0))
				_ok(s._prop.state == Rekvisiitta.PINNED and hk.distance_to(kruunu) < 0.12, "yläosa istujan päässä (tila %d)" % s._prop.state)
				await _lahi("show_heitto_hattu", ph + f * 0.55 + Vector3.UP * 0.12 + sv * 0.12, ph + Vector3.UP * 0.07)
				await _lahi("show_heitto_sivu", ph + sv * 0.6 + f * 0.25 + Vector3.UP * 0.1, ph + Vector3.UP * 0.07)
			"tupsut":
				var T = d.tupsut
				var st: Dictionary = T.stats(2.0)
				print("KUR tupsut propellit (tila %d): kierrosta/s %.2f / %.2f, kulma %.0f / %.0f astetta" % [s.tupsutila, st.rps[0], st.rps[1],
					st.mean_ang[0], st.mean_ang[1]])
				_ok(s.tupsutila == 1 and absf(st.rps[0]) >= 1.5 and absf(st.rps[1]) >= 1.5 and signf(st.rps[0]) != signf(st.rps[1]),
					"tupsut pyörivät propelleina vastakkaisiin suuntiin (%.2f / %.2f)" % [st.rps[0], st.rps[1]])
				var cv: Dictionary = T.coverage(false)
				print("KUR tupsut peitto: %s" % [cv])
				_ok(float(cv.margin_mm) >= 9.5 and int(cv.pierce) == 0 and int(cv.loose) == 0 and bool(cv.pasty),
					"nännilaput peittävät tupsuliikkeessä (marginaali %.1f mm)" % float(cv.margin_mm))
				var a0: Vector3 = d.skeleton.to_global(T.anchor(0)[0])
				var a1: Vector3 = d.skeleton.to_global(T.anchor(1)[0])
				var mid := (a0 + a1) * 0.5
				await _lahi("show_tupsut_rinta", mid - f * 0.55 + Vector3.UP * 0.04, mid - Vector3.UP * 0.03)
				await _lahi("show_tupsut_sivu", a1 + sv * 0.4 - f * 0.3 - Vector3.UP * 0.12, a1)
				s.test_pysayta["tupsut"] = false
				await _odota(func() -> bool: return s._vaihe == "tupsut" and s._vt >= 11.2, 12.0, "tupsut samaan suuntaan")
				st = T.stats(2.0)
				print("KUR tupsut samaan suuntaan (tila %d): kierrosta/s %.2f / %.2f" % [s.tupsutila, st.rps[0], st.rps[1]])
				_ok(s.tupsutila == 2 and absf(st.rps[0]) >= 1.5 and absf(st.rps[1]) >= 1.5 and signf(st.rps[0]) == signf(st.rps[1]),
					"tupsut pyörivät samaan suuntaan (%.2f / %.2f)" % [st.rps[0], st.rps[1]])
				await _snap("show_tupsut_samaan")
				var a3: int = Asento.solids(d, kb)
				_ok(a3 == 0, "tupsut samaan suuntaan: ei läpimenoja (%d)" % a3)
			"lahella":
				# Pinta on ilman muotoavaimia: pusun huulet ulottuvat lähemmäs (kabinetti_show.gd PUSU_ULKONEMA).
				var ulk: float = s.PUSU_ULKONEMA * 1000.0 * (d.ilmeet.arvo("suu_torvi") if d.ilmeet != null else 0.0)
				print("KUR pusu: suun etusuunta pään luussa %s (pään kasvoakseli %s)" % [s._suu_eteen, _kasvo_akseli])
				var rk := _paiden_rako(s) - ulk
				_ok(rk >= 5.0 and rk <= 30.0, "poskisuukko: päiden rako %.1f mm (pusun ulkonema %.1f mm vähennetty)" % [rk, ulk])
				await _lahi("show_lahella_ylh", ph + f * 0.45 + Vector3.UP * 0.55, ph + f * 0.05)
				var po: Vector3 = kb.to_global(s._poski_nyt())
				var sp := signf((po - ph).dot(sv))
				await _lahi("show_lahella_paat", ph + sv * sp * 0.5 + f * 0.15 + Vector3.UP * 0.12, ph + f * 0.08 + Vector3.UP * 0.05)
				await _lahi("show_lahella_poski", po + f * 0.35 - sv * sp * 0.25 + Vector3.UP * 0.12, po + Vector3.UP * 0.03)
			"valinta":
				_ok(s._ohje_nyt().contains(Settings.cap("interact")) and s._ohje_nyt().contains(Settings.cap("mount")), "valinnan ohje \"%s\"" % s._ohje_nyt())
				await _lahi("show_valinta_takaa", dh + f * 0.8 + Vector3.UP * 0.05 + sv * 0.35, ph)
		_nivelvaihe(v)
		s.test_pysayta[v] = false
	await _frames(3)
	Input.action_press("interact")
	await _frames(2)
	Input.action_release("interact")
	await _odota(func() -> bool: return s.test_odottaa == "verho", 10.0, "verho kiinni")
	_ok(kb.kabinetti.varattu.visible and s._teksti.text == "", "VARATTU-kyltti verhossa")
	await _snap("show_verho")
	s.test_pysayta["verho"] = false
	await _odota(func() -> bool: return is_instance_valid(s) and s._teksti.text != "", 6.0, "alateksti")
	await _frames(20)
	_ok(s._musta.color.a >= 0.99, "ruutu on musta alatekstin aikana")
	await _snap("show_loppu")
	var omat_rikkeet: int = s.rikkeet
	await _odota(func() -> bool: return main._kabinetti_show == null, 12.0, "show päättyy")
	_nivelvaihe("jaa")
	await get_tree().create_timer(1.4).timeout
	await _snap("baari_jalkeen")
	_ok(not main.cutscene.busy and not kb.busy and kb.walker.visible and kb.walker.controls_enabled and main._hud.visible and kb.walker._cam.current
		and not CamCtl.free_mouse and kb.stage_dancer.visible, "paluu baariin")
	var kului := fposmod(main.clock_min - kello0, 1440.0)  # kello käy myös testin pysäytyksissä
	if not (kului >= 59.0 and kului < 120.0):
		print("KUR kello vaiheittain (alku %s): %s" % [main._hhmm(kello0), " | ".join(_kellojalki)])
	_ok(kului >= 59.0 and kului < 120.0, "aikaa kului tunti (%.0f min)" % kului)
	_ok(int(main.endings.counts.get("kabinetti", 0)) >= 1, "legendaarinen hetki Titty Twisterin kabinetti")
	_ok(kb._bubbles[kb.bouncer].text.begins_with("Aika loppu"), "Ramin repliikki")
	_ok(not kb.spots.has("kabinetti") and main._kabinetti_day == -1, "kabinetti kiinni")
	_ok(is_equal_approx(main.mielihyva, minf(miel0 + 8.0, 100.0)), "mielihyvä +8 (%.0f -> %.0f)" % [miel0, main.mielihyva])
	_ok(main.tilat.value("stressi") >= minf(stressi0 + 0.15, 1.0) - 0.001, "stressi helpottaa (%.2f -> %.2f)" % [stressi0, main.tilat.value("stressi")])
	_ok("kabinetti" in main.tilat.firsts, "ensikerta kabinetti kirjattu")
	await _frames(4)
	var orvot := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_ok(kb.get_child_count() == lapset0 and orvot <= orvot0, "ei jääneitä solmuja (lapset %d -> %d, orvot %d -> %d)" % [lapset0, kb.get_child_count(), orvot0, orvot])
	# Toinen kerta: lyhyt alku tuolista, ohitus valintaan ja "kiitä".
	main._kabinetti_day = main.day
	kb.kabinetti_auki(true)
	main.clock_min = 23.0 * 60.0
	kello0 = main.clock_min
	main._on_kbaari_acted("kabinetti")
	s = main._kabinetti_show
	await _odota(func() -> bool: return s._vaihe != "", 5.0, "toinen show")
	_show_id[s._d.get_instance_id()] = "show tanssija 2"
	_show_id[s._p.get_instance_id()] = "show istuja 2"
	_ok(s._vaihe == "tuoli", "toistokerta alkaa tuolista (%s)" % s._vaihe)
	await get_tree().create_timer(1.4).timeout
	await _frames(1)
	Input.action_press("mount")
	await _frames(2)
	Input.action_release("mount")
	var t1 := Time.get_ticks_msec()
	await _odota(func() -> bool: return s._vaihe == "valinta" and not s._paattyy, 3.0, "ohitus valintaan alle 3 s")
	print("KUR ohitus valintaan %d ms" % (Time.get_ticks_msec() - t1))
	await get_tree().create_timer(0.7).timeout
	await _snap("show_ohitettu")
	await _frames(1)  # _snap päättyy ruudun lopussa: painallus seuraavan ruudun alkuun
	Input.action_press("mount")
	await _frames(2)
	Input.action_release("mount")
	await get_tree().create_timer(0.5).timeout
	await _snap("show_kiitos")
	omat_rikkeet += int(s.rikkeet)
	await _odota(func() -> bool: return main._kabinetti_show == null, 8.0, "kiitos")
	_nivelvaihe("toinen kerta")
	await get_tree().create_timer(1.2).timeout
	_ok(not main.cutscene.busy and not kb.busy and kb.walker.controls_enabled and main._hud.visible, "paluu kiitoksen jälkeen")
	kului = fposmod(main.clock_min - kello0, 1440.0)
	_ok(kului >= 29.0 and kului < 55.0, "aikaa kului puoli tuntia (%.0f min)" % kului)
	print("KUR SISÄLTÖ: %d ruutua, %d yläosatta, %d rikettä; show'n oma vahti %d rikettä" % [_sis_ruutuja, _sis_paljas, _sis_rikkeet, omat_rikkeet])
	_ok(_sis_rikkeet == 0 and omat_rikkeet == 0 and _sis_ruutuja > 200 and _sis_paljas > 50, "sisältövahti joka ruudulla")


## Kabinetin hahmojen uudet nivelrajan rajaukset vaiheen kohdalla: tulostetaan ja poistetaan lokista, jotta sama luu
## raportoidaan myös myöhemmässä vaiheessa (Nivelet tulostaa luun kerran).
## Kabinetin tanssivaihe (kabinetti_show.gd _tanssi, tanssikeho): koko vaiheen ajan ranteiden kiihtyvyys hahmon
## avaruudessa ja kiinteiden läpimenot iskun välein (myös pysäytyskohdan jälkeen vaiheen loppuun). Kulkee vaiheiden
## pysäytyskuvien rinnalla; pysäytettynä (test_odottaa) ei mitata.
func _tanssi_seuranta(s) -> void:
	var ed := {}
	var suurin := 0.0
	var suurin_kohta := ""
	var tark := 0
	var lapi := 0
	var seur := 0.0
	var nahty := false
	while is_instance_valid(s) and s._vaihe in ["", "sisaan", "tanssi"]:
		await get_tree().process_frame
		if not is_instance_valid(s) or s._vaihe != "tanssi" or s.test_odottaa != "":
			ed.clear()
			continue
		nahty = true
		var d: Node3D = s._d
		var dt := get_process_delta_time()
		for lr: String in ["_l", "_r"]:
			var p: Vector3 = d.bone_position("hand" + lr)
			var e: Array = ed.get(lr, [])
			if e.size() == 2:
				var acc := ((p - 2.0 * (e[1] as Vector3) + (e[0] as Vector3)) / (dt * dt)).length()
				if acc > suurin:
					suurin = acc
					suurin_kohta = "%s %s" % [lr, s.tanssin_kohta()]
				e = [e[1], p]
			else:
				e.append(p)
			ed[lr] = e
		if s._vt >= seur:
			seur = s._vt + 60.0 / s.KAB_BPM * 0.5
			var n: int = Asento.solids(d, kb)
			tark += 1
			lapi += n
			if n > 0:
				print("KUR tanssi %s: läpimenoja %d" % [s.tanssin_kohta(), n])
	if not nahty:
		_vika("kabinetin tanssivaihetta ei nähty")
		return
	print("KUR tanssi: suurin ranteen kiihtyvyys hahmon avaruudessa %.0f m/s² (%s), läpimenotarkistuksia %d, läpimenoja %d" % [
		suurin, suurin_kohta, tark, lapi])
	_ok(lapi == 0, "kabinetin tanssi: ei läpimenoja %d tarkistuksessa (%d)" % [tark, lapi])
	_ok(suurin <= 150.0, "kabinetin tanssi: kädet eivät nyki (%.0f m/s², %s)" % [suurin, suurin_kohta])


func _nivelvaihe(vaihe: String) -> void:
	_kellojalki.append("%s %s%s ts %.1f %s" % [vaihe, main._hhmm(main.clock_min), " NOPEA" if main._clock_fast else "", Engine.time_scale, main.state])
	var uudet := []
	for key: String in Nivelet._logged.keys():
		if _show_id.has(int(key.get_slice("|", 0))):
			uudet.append("%s %s" % [_show_id[int(key.get_slice("|", 0))], key.substr(key.find("|") + 1)])
			Nivelet._logged.erase(key)
	if not uudet.is_empty():
		print("KUR NIVELRAJA %s: %s" % [vaihe, ", ".join(uudet)])
		for u: String in uudet:
			_show_nivel.append("%s: %s" % [vaihe, u])


## Tanssijan ja istujan päiden pienin rako (mm), vain iho (hiukset ja vaatteet pois).
func _paiden_rako(s) -> float:
	var a := _iho_pisteet(s._p, ["Head"])
	var b := _iho_pisteet(s._d, ["Head"])
	var m := INF
	for q in b:
		for p in a:
			m = minf(m, q.distance_squared_to(p))
	return sqrt(m) * 1000.0


func _iho_pisteet(ch: Node3D, bones: Array) -> PackedVector3Array:
	var piilo := []
	for mi in ch.skeleton.get_children():
		if mi is MeshInstance3D and String(mi.name).trim_prefix("Human_") != "Body" and mi.visible:
			mi.visible = false
			piilo.append(mi)
	var out := Pose.limb_points(ch, kb, bones, 1)
	for mi in piilo:
		mi.visible = true
	return out


# --- 6 Tallennus -------------------------------------------------------------------

func _tallennus() -> void:
	print("KUR --- 6 tallennus")
	main.has_tt_kortti = true
	main._kuristus_day = main.day
	main._save_game()
	var t := FileAccess.get_file_as_string(main.SAVE_PATH)
	_ok(t.contains("tt_kortti=true"), "kortti tallennuksessa")
	_ok(t.contains("_kuristus_day") and t.contains("_kabinetti_day"), "päivän rajat tallennuksessa")
	main.has_tt_kortti = false
	main._load_game()
	_ok(main.has_tt_kortti, "kortti säilyy latauksessa")


## Nivelrajat (Nivelet.loki): tanssijan ja pelastajan ylitykset; yli NIVEL_ASTE astetta on vika.
func _nivelraportti() -> void:
	_nivel_id[kb.stage_dancer.get_instance_id()] = "tanssija"
	var n := 0
	for key: String in Nivelet._logged:
		var id := int(key.get_slice("|", 0))
		if _nivel_id.has(id):
			n += 1
	print("KUR NIVELET: %d nivelrajan rajausta tanssijalla ja pelastajalla (NIVELRAJA-rivit)" % n)
	if not _show_id.is_empty():
		_nivelvaihe("loppu")
		_ok(_show_nivel.is_empty(), "kabinetissa ei nivelrajan rajauksia (%s)" % ", ".join(_show_nivel))


## Uusien repliikkien puuttuvat äänet (tieto, docs/avoimet-viat.md).
func _puheaanet() -> void:
	var puuttuu := 0
	var rep := ["Make on ollu levoton. Kana jäi tältä kuulta syömättä.", "Make. Taas.", "Rami hoiti Maken. Missä sää olit?",
		"Kiitos… tuu kabinettiin, niin kiitän kunnolla.", "Make kiittää. Ja minä myös.", "Sopii sulle.", "Tule toistekin. Make muistaa sut.",
		"Aika loppu, Romeo. Ja paita on nurinpäin."]
	for h: Array in kb.kuristus.HUUDOT:
		rep.append(h[1])
	for t: String in rep:
		if Sfx.voice_length("muu", t) <= 0.0:
			puuttuu += 1
	print("KUR puheäänet: %d/%d repliikiltä puuttuu ääni" % [puuttuu, rep.size()])


# --- Video -------------------------------------------------------------------------

func _video() -> void:
	print("KUR video alkaa ruudusta %d" % Engine.get_process_frames())
	main.clock_min = 22.5 * 60.0
	if OS.get_environment("KURISTUS_VIDEO") == "kabinetti":  # vain kabinetti: pelastus on jo tehty
		main._kabinetti_day = main.day
		kb.kabinetti_auki(true)
	elif not await _video_pelastus():
		return
	main.tilat.firsts.erase("kabinetti")  # koko esitys
	kb.walker.position = kb.spots.kabinetti[0] + Vector3(0.6, 0, 1.2)
	kb.walker.rotation.y = B.yaw_to(Vector3(-0.4, 0, -1))
	await get_tree().create_timer(1.0).timeout
	kb.walker.position = kb.spots.kabinetti[0]
	await get_tree().create_timer(0.8).timeout
	main._on_kbaari_acted("kabinetti")
	var s = main._kabinetti_show
	if s == null:
		_vika("kabinetti ei alkanut videossa")
		return
	await _odota(func() -> bool: return s._vaihe == "valinta" and s._vt > 1.6, 90.0, "show")
	Input.action_press("interact")  # pelaaja valitsee "jää"
	await _frames(2)
	Input.action_release("interact")
	await _odota(func() -> bool: return main._kabinetti_show == null, 15.0, "show loppu")
	await get_tree().create_timer(4.0).timeout
	await _snap("video_loppu")  # aja.sh vaatii ainakin yhden kuvan
	_ok(_sis_rikkeet == 0, "videon sisältövahti (%d ruutua, %d yläosatta, %d rikettä)" % [_sis_ruutuja, _sis_paljas, _sis_rikkeet])
	print("KUR video valmis")


## Videon alku: hälytys, kuristus ja pelastus botin pelaamana. false, jos pelastus ei alkanut.
func _video_pelastus() -> bool:
	kb.walker.position = Vector3(-1.0, 0, -0.4)
	kb.walker.rotation.y = PI / 2.0
	main._kuristus_t = 12.05
	await get_tree().create_timer(4.0).timeout
	main._kuristus_t = 0.01
	await get_tree().create_timer(5.5).timeout
	kb.walker.position = kb.spots.pelasta[0]
	await get_tree().create_timer(1.0).timeout
	main._on_kbaari_acted("pelasta")
	var g = main._kuristus_game
	if g == null:
		_vika("pelastus ei alkanut videossa")
		return false
	g._rng.seed = 3
	await _odota(func() -> bool: return g._vaihe == "tartu" and g._sy == "heilu" and g._syt > 0.6, 8.0, "heilunta")
	g.tartu()  # ohi: Make nuolaisee
	await get_tree().create_timer(1.6).timeout
	g.bot = 0.24
	await _odota(func() -> bool: return main._kuristus_game == null, 60.0, "pelastus")
	await get_tree().create_timer(4.0).timeout
	return true
