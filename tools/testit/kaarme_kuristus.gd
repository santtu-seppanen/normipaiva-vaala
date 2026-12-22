extends Node
## Maken kuristus (Titty Twister, docs/pelin-sisalto.md): main.gd _kuristus_*, scripts/maken_kuristus.gd, kuristus_game.gd,
## pyyttoni.gd tila "kurista", kaarmetanssi.gd. Ajo: tools/testit/aja.sh scene kaarme_kuristus
## (kuvat <polku>_kur_*.png), video: KURISTUS_VIDEO=1 tools/testit/aja.sh --video scene kaarme_kuristus.
## Osat: 1 laukaisuehdot, 2 ennakko ja kierre (läpimeno, venymä, kierrokset, kämmenet), 3 vastaamatta jättäminen (Rami),
## 4 poistuminen kesken, 5 pelastus botilla ja ohjaimen säännöt, 6 palkinnot ja tallennus, 7 epäonnistumiset,
## 8 kuristus keskeyttää lavaesityksen riisumisen (kaarmetanssi.gd _keskeyta_show, docs/tupsut.md).
## KUR_OSAT=1,2,5 ajaa vain osat.

const Asento := preload("res://tools/testit/asento.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Pose := preload("res://scripts/pose.gd")
const Rekvisiitta := preload("res://scripts/bikini_rekvisiitta.gd")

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


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA kaarme_kuristus: " + t)


func _ok(cond: bool, t: String) -> bool:
	if cond:
		print("KUR OK " + t)
	else:
		_vika(t)
	return cond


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
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))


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
	_ok(pahin <= IHO_MM, "siirtymän ihon läpimeno enintään %.1f mm (%.1f)" % [IHO_MM, pahin])
	_ok(nop <= NOPEUS, "siirtymän suurin nopeus %.1f m/s" % nop)
	print("KUR siirtymän suurin venymä %.2f, hiukset %.1f mm" % [ven, hius])
	await _snap("halytys_sali")
	# Asento paikallaan: mitat ja kuvat joka suunnasta.
	var iho2: Dictionary = s.syvyys_iho()
	print("KUR kierre: iho %.1f mm, hiukset %.1f mm, venymä %.2f (väli %d, kierre %d..%d), itseväli %.2f, kierroksia %.2f, %.1f ms/ruutu" % [iho2.iho_mm, iho2.hius_mm,
		s.venyma().x, int(s.venyma().y), s._c0, s.LOPPU_I, s.itsevali(), s.kierrokset(), s.process_us / 1000.0])
	_ok(s.kierrokset() >= 1.0, "kierroksia vähintään 1,0 (%.2f)" % s.kierrokset())
	_ok(iho2.iho_mm <= IHO_MM, "kierteen ihon läpimeno %.1f mm" % iho2.iho_mm)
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
	_ok(iho3.iho_mm <= IHO_MM, "puristuksen ihon läpimeno %.1f mm" % iho3.iho_mm)
	await _lahi("puristus", c + (f + r * 0.4).normalized() * 0.72 + Vector3.UP * 0.05, c + Vector3.UP * 0.03)
	await _lahi("kadet_lahi", c + (f - r * 0.8).normalized() * 0.6, c + Vector3.UP * 0.03)
	for lr: String in ["_l", "_r"]:
		var rako := _kasi_rako(dn, lr)
		_ok(rako > -9.0 and rako < 20.0, "tanssijan kämmenen rako käärmeeseen %s %.1f mm" % [lr, rako])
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
	_ok(iho.iho_mm <= IHO_MM + 3.0, "ihon läpimeno pelissä %.1f mm (%s)" % [iho.iho_mm, nimi])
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
	_ok(main.has_tt_kortti == kortti0, "ei korttia")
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


# --- 6 Tallennus -------------------------------------------------------------------

func _tallennus() -> void:
	print("KUR --- 6 tallennus")
	main.has_tt_kortti = true
	main._kuristus_day = main.day
	main._save_game()
	var t := FileAccess.get_file_as_string(main.SAVE_PATH)
	_ok(t.contains("tt_kortti=true"), "kortti tallennuksessa")
	_ok(t.contains("_kuristus_day"), "päivän raja tallennuksessa")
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


## Uusien repliikkien puuttuvat äänet (tieto, docs/avoimet-viat.md).
func _puheaanet() -> void:
	var puuttuu := 0
	var rep := ["Make on ollu levoton. Kana jäi tältä kuulta syömättä.", "Make. Taas.", "Rami hoiti Maken. Missä sää olit?", "Kiitos… Luulin jo, että tää oli tässä."]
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
	g._rng.seed = 3
	await _odota(func() -> bool: return g._vaihe == "tartu" and g._sy == "heilu" and g._syt > 0.6, 8.0, "heilunta")
	g.tartu()  # ohi: Make nuolaisee
	await get_tree().create_timer(1.6).timeout
	g.bot = 0.24
	await _odota(func() -> bool: return main._kuristus_game == null, 60.0, "pelastus")
	await get_tree().create_timer(5.0).timeout
	await _snap("video_loppu")  # aja.sh vaatii ainakin yhden kuvan
	print("KUR video valmis")
