extends Node3D
## Liiketyyli (scripts/liiketyyli.gd, docs/liiketyyli.md): sama hahmo ilman tyyliä ja tyylillä rinnakkain.
## Mittaa kävelystä raiteen leveyden, lantion keinun, kallistuksen ja kierron, hartioiden vastakierron, pään vakauden,
## tukijalan liukuman, jalkapohjan korkeuden, jalan yltämisen, nivelrajat ja kehon omat läpimenot, seisonnasta
## painonsiirron ja siirtymistä (seisonta, kävely, kohtauksen ohjaus) asennon pehmeyden. Kuvat edestä, takaa ja ylhäältä.
## Asento askelletaan käsin (1/60 s), joten luvut ovat toistettavia. Virheet: "TESTI VIKA ...".
## aja.sh tscn tools/testit/liiketyyli.tscn; video (vertailu rinnakkain): aja.sh --video tscn tools/testit/liiketyyli.tscn

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const Liiketyyli := preload("res://scripts/liiketyyli.gd")
const KBaari := preload("res://scripts/kajaani_baari_interior.gd")

const DT := 1.0 / 60.0
const SUUNTA := Vector3(0, 0, 1)  # kävelysuunta maailmassa (hahmon -Z)
const VALI := 0.55  # parin hahmot tämän verran keskiviivan sivuilla

var out := "user://liiketyyli"
var cam: Camera3D
var viat := 0
var parit := []  # {nimi, paino, a (ilman tyyliä), b (tyylillä)}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.13, 0.16)
	env.environment.ambient_light_color = Color(0.8, 0.76, 0.8)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var vasta := DirectionalLight3D.new()  # takaa, jotta takakuvassa vartalo ei jää varjoon
	vasta.rotation_degrees = Vector3(-35, 205, 0)
	vasta.light_energy = 0.55
	add_child(vasta)
	# Lattia ja poikkiviivat metrin välein: tukijalan liukuma näkyy viivaa vasten.
	B.mesh(self, B.boxm(Vector3(12, 0.1, 140)), Vector3(0, -0.05, 40), Color(0.5, 0.42, 0.4))
	for i in 111:
		B.mesh(self, B.boxm(Vector3(12, 0.004, 0.03)), Vector3(0, 0.001, -10.0 + i), Color(0.3, 0.24, 0.24))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30.0
	_run.call_deferred()


## Piirto myös, kun ikkuna on peitossa (main.gd _draw_when_hidden): muuten kuvan odotus jää jumiin (V-373).
func _piirra_piilossa() -> void:
	if DisplayServer.get_name() == "headless" or Engine.get_write_movie_path() != "":
		return
	var last := [-1, 0]
	get_tree().process_frame.connect(func() -> void:
		var drawn := Engine.get_frames_drawn()
		last[1] = last[1] + 1 if drawn == last[0] else 0
		last[0] = drawn
		if last[1] >= 2:
			RenderingServer.force_draw(false))


func _vika(s: String) -> void:
	viat += 1
	print("TESTI VIKA liiketyyli: ", s)


func _tarkista(ok: bool, s: String) -> void:
	print("LT   %s %s" % ["ok  " if ok else "VIKA", s])
	if not ok:
		_vika(s)


func _luo(look: Dictionary, x: float, tyyli := "", paino := 1.0) -> Node3D:
	var l := look.duplicate()
	l.erase("tyyli")  # vertailuhahmo ilman tyyliä, vaikka pelin look antaisi sen
	if tyyli != "":
		l["tyyli"] = tyyli
		l["tyyli_paino"] = paino
	var ch: Node3D = Looks.make(self, l)
	ch.position = Vector3(x, 0, 0)
	ch.rotation.y = B.yaw_to(SUUNTA)
	ch.set_process(false)  # asento askelletaan käsin
	ch.play("Idle", 0.0)
	ch._update_pose(0.0)
	return ch


func _pari(nimi: String, look: Dictionary, paino: float) -> Dictionary:
	var p := {"nimi": nimi, "paino": paino, "a": _luo(look, -VALI), "b": _luo(look, VALI, "viehkea", paino)}
	parit.append(p)
	return p


func _askel(p: Dictionary, n := 1) -> void:
	for i in n:
		p.a._update_pose(DT)
		p.b._update_pose(DT)


func _nayta(p: Dictionary) -> void:
	for q: Dictionary in parit:
		q.a.visible = q == p
		q.b.visible = q == p


## Animaation kävelyvauhti (m/s nopeudella 1): tukijalan nopeus hahmon avaruudessa tukivaiheen keskellä.
func _vauhti(ch: Node3D, clip: String) -> float:
	ch.play(clip, 0.0)
	var pit: float = ch.anim_length(clip)
	ch.anim.seek(pit * 0.1, true)
	ch._update_pose(0.0)
	var z0: float = ch.bone_position("foot_l").z
	ch.anim.seek(pit * 0.4, true)
	ch._update_pose(0.0)
	return (ch.bone_position("foot_l").z - z0) / (pit * 0.3)


func _rivi(ch: Node3D, s: float) -> Dictionary:
	var h: Vector3 = ch.bone_position("thigh_r") - ch.bone_position("thigh_l")
	var sh: Vector3 = ch.bone_position("upperarm_r") - ch.bone_position("upperarm_l")
	var sk: Skeleton3D = ch.skeleton
	return {"v": ch.anim.current_animation_position / ch.anim.current_animation_length, "s": s,
		"fl": ch.bone_position("foot_l"), "fr": ch.bone_position("foot_r"), "pe": ch.bone_position("pelvis"),
		"pa": ch.bone_position("Head"), "kal": rad_to_deg(atan2(-h.y, h.x)), "kie": rad_to_deg(atan2(-h.z, h.x)),
		"hkie": rad_to_deg(atan2(-sh.z, sh.x)), "hkal": rad_to_deg(atan2(-sh.y, sh.x)),
		"etu": float(ch.bone_position("foot_l").z) - float(ch.bone_position("foot_r").z),  # > 0: oikea jalka edellä
		"pq": sk.get_bone_global_pose(sk.find_bone("Head")).basis.get_rotation_quaternion()}


func _amp(rows: Array, f: Callable) -> float:
	var lo := INF
	var hi := -INF
	for r: Dictionary in rows:
		var v: float = f.call(r)
		lo = minf(lo, v)
		hi = maxf(hi, v)
	return (hi - lo) * 0.5


## Tukivaiheet (vasen v 0,08..0,42, oikea 0,58..0,92) jaksoittain: suurin sivu- ja pitkittäisliukuma (m) ja nilkkojen väli.
func _tuki(rows: Array) -> Dictionary:
	var sivu := 0.0
	var pitkin := 0.0
	var xl := []
	var xr := []
	for jalka: String in ["fl", "fr"]:
		var lo: float = 0.08 if jalka == "fl" else 0.58
		var ikk := []
		for r: Dictionary in rows:
			var sisalla: bool = r.v >= lo and r.v <= lo + 0.34
			if sisalla:
				ikk.append(r)
				(xl if jalka == "fl" else xr).append((r[jalka] as Vector3).x)
			if (not sisalla or r == rows[-1]) and ikk.size() > 3:
				sivu = maxf(sivu, _amp(ikk, func(q: Dictionary) -> float: return (q[jalka] as Vector3).x) * 2.0)
				pitkin = maxf(pitkin, _amp(ikk, func(q: Dictionary) -> float: return float(q.s) - (q[jalka] as Vector3).z) * 2.0)
			if not sisalla:
				ikk = []
	var ml := 0.0
	for x: float in xl:
		ml += x / xl.size()
	var mr := 0.0
	for x: float in xr:
		mr += x / xr.size()
	return {"sivu": sivu, "pitkin": pitkin, "raide": mr - ml}


func _korrelaatio(rows: Array, ka: String, kb: String) -> float:
	var ma := 0.0
	var mb := 0.0
	for r: Dictionary in rows:
		ma += float(r[ka]) / rows.size()
		mb += float(r[kb]) / rows.size()
	var sab := 0.0
	var saa := 0.0
	var sbb := 0.0
	for r: Dictionary in rows:
		sab += (float(r[ka]) - ma) * (float(r[kb]) - mb)
		saa += (float(r[ka]) - ma) * (float(r[ka]) - ma)
		sbb += (float(r[kb]) - mb) * (float(r[kb]) - mb)
	return sab / maxf(sqrt(saa * sbb), 1e-9)


func _pohja(ch: Node3D) -> float:
	var lo := INF
	for q in Pose.limb_points(ch, ch, ["foot_l", "ball_l", "foot_r", "ball_r"], 1):
		lo = minf(lo, q.y)
	return lo


## Käsien ja kyynärvarsien pienin väli omaan vartaloon ja reisiin oikeasta paistetusta verkosta (m). Lapimenot-moduulin
## kappalemalli on arvio (kappale on lihan sisällä ja päät karkeita, docs/lapimenot.md), joten todellinen väli mitataan verkosta.
func _kasivali(ch: Node3D) -> float:
	if DisplayServer.get_name() == "headless":
		return INF
	var kadet := Pose.limb_points(ch, ch, ["lowerarm_l", "hand_l", "lowerarm_r", "hand_r"], 1)
	var runko := Pose.limb_points(ch, ch, ["pelvis", "spine_01", "spine_02", "thigh_l", "thigh_r"], 1)
	var lo := INF
	for i in range(0, kadet.size(), 2):
		for j in range(0, runko.size(), 3):
			lo = minf(lo, kadet[i].distance_squared_to(runko[j]))
	return sqrt(lo)


func _kavely(p: Dictionary, clip: String, nopeus: float) -> void:
	var a: Node3D = p.a
	var b: Node3D = p.b
	var w: float = p.paino
	var v := _vauhti(a, clip) * nopeus
	for ch: Node3D in [a, b]:
		ch.play("Idle", 0.0)
		ch.play(clip, 0.0, nopeus)
		ch.anim.seek(0.0, true)
	_askel(p, 150)  # tyyli häivittyy sisään
	var ra := []
	var rb := []
	var kurotus := 0.0
	var rajattu := 0
	var lapi_a := 0
	var lapi_b := 0
	var pohja_a := INF
	var pohja_b := INF
	var nilkka := 0.0
	var vali_a := INF
	var vali_b := INF
	var n := int(round(4.0 * a.anim_length(clip) / nopeus / DT))
	for i in n:
		_askel(p)
		ra.append(_rivi(a, v * i * DT))
		rb.append(_rivi(b, v * i * DT))
		kurotus = maxf(kurotus, float(b.tyyli.kurotus) * b.model.scale.y)
		rajattu = maxi(rajattu, int(b.tyyli.rajattu))
		lapi_a += a.lapimeno_korjaukset
		lapi_b += b.lapimeno_korjaukset
		nilkka = maxf(nilkka, maxf(absf(ra[-1].fl.y - rb[-1].fl.y), absf(ra[-1].fr.y - rb[-1].fr.y)))
		if i % 8 == 0 and DisplayServer.get_name() != "headless":
			pohja_a = minf(pohja_a, _pohja(a))
			pohja_b = minf(pohja_b, _pohja(b))
		if i % 20 == 0:
			vali_a = minf(vali_a, _kasivali(a))
			vali_b = minf(vali_b, _kasivali(b))
	var ta := _tuki(ra)
	var tb := _tuki(rb)
	var f_x := func(r: Dictionary) -> float: return (r.pe as Vector3).x
	var f_px := func(r: Dictionary) -> float: return (r.pa as Vector3).x
	var f_kal := func(r: Dictionary) -> float: return r.kal
	var f_kie := func(r: Dictionary) -> float: return r.kie
	var f_hkie := func(r: Dictionary) -> float: return r.hkie
	var paa := [0.0, 0.0]
	for k in 2:
		var rows: Array = [ra, rb][k]
		for r: Dictionary in rows:
			paa[k] = maxf(paa[k], rad_to_deg((rows[0].pq as Quaternion).angle_to(r.pq)))
	print("LT %s %s x%.2f (%.2f m/s), paino %.1f: ilman tyyliä | tyylillä" % [p.nimi, clip, nopeus, v, w])
	print("LT   raide (nilkkojen väli tukivaiheessa) %.1f | %.1f cm" % [ta.raide * 100, tb.raide * 100])
	print("LT   lantio: sivusiirto ±%.1f | ±%.1f cm, kallistus ±%.1f | ±%.1f°, kierto ±%.1f | ±%.1f°" % [
		_amp(ra, f_x) * 100, _amp(rb, f_x) * 100, _amp(ra, f_kal), _amp(rb, f_kal), _amp(ra, f_kie), _amp(rb, f_kie)])
	print("LT   hartiat: kierto ±%.1f | ±%.1f°, korrelaatio lantion kiertoon %.2f | %.2f" % [
		_amp(ra, f_hkie), _amp(rb, f_hkie), _korrelaatio(ra, "kie", "hkie"), _korrelaatio(rb, "kie", "hkie")])
	print("LT   pää: sivuliike ±%.1f | ±%.1f cm, kulma enint. %.1f | %.1f°" % [_amp(ra, f_px) * 100, _amp(rb, f_px) * 100, paa[0], paa[1]])
	print("LT   tukijalan liukuma: sivulle %.1f | %.1f mm, pitkin %.1f | %.1f mm" % [ta.sivu * 1000, tb.sivu * 1000, ta.pitkin * 1000, tb.pitkin * 1000])
	print("LT   jalkapohjan alin kohta %.1f | %.1f mm, nilkan korkeusero enint. %.1f mm, lantion lasku jalan ylettämiseksi enint. %.1f mm" % [
		pohja_a * 1000, pohja_b * 1000, nilkka * 1000, kurotus * 1000])
	print("LT   nivelrajauksia tyylillä %d, läpimenokorjauksia %d | %d, käsien pienin väli vartaloon %.0f | %.0f mm" % [
		rajattu, lapi_a, lapi_b, vali_a * 1000, vali_b * 1000])
	_tarkista(tb.raide <= ta.raide * (1.0 - 0.65 * w), "%s %s: raide kapenee (%.1f -> %.1f cm)" % [p.nimi, clip, ta.raide * 100, tb.raide * 100])
	_tarkista(_amp(rb, f_kal) >= _amp(ra, f_kal) + 5.0 * w, "%s %s: lantio kallistuu enemmän" % [p.nimi, clip])
	# Animaatiossa lantio kiertyy hartioiden mukana (askeleen vastaisesti); tyylillä etummaisen jalan lonkka on edellä.
	_tarkista(_korrelaatio(rb, "kie", "etu") > 0.5, "%s %s: etummaisen jalan lonkka kiertyy eteen (korrelaatio %.2f, ilman tyyliä %.2f)" % [
		p.nimi, clip, _korrelaatio(rb, "kie", "etu"), _korrelaatio(ra, "kie", "etu")])
	_tarkista(_amp(rb, f_x) >= _amp(ra, f_x) + 0.007 * w, "%s %s: lantio keinuu sivulle enemmän" % [p.nimi, clip])
	_tarkista(_korrelaatio(rb, "kie", "hkie") < -0.3, "%s %s: hartiat kiertyvät lantiota vastaan" % [p.nimi, clip])
	_tarkista(_amp(rb, f_px) <= _amp(ra, f_px) + 0.015 and paa[1] <= paa[0] + 4.0, "%s %s: pää pysyy vakaana" % [p.nimi, clip])
	_tarkista(tb.sivu <= ta.sivu + 0.003 and tb.pitkin <= ta.pitkin + 0.003, "%s %s: tukijalka ei liu'u enempää kuin animaatiossa" % [p.nimi, clip])
	_tarkista(nilkka <= 0.003 and kurotus <= 0.012, "%s %s: jalat ylettävät kohteisiinsa" % [p.nimi, clip])
	if pohja_a < INF:
		_tarkista(pohja_b >= pohja_a - 0.002, "%s %s: jalkapohja ei painu lattiaan animaatiota syvemmälle" % [p.nimi, clip])
	else:
		print("LT   jalkapohja: ei tarkistettu (headless)")
	_tarkista(rajattu == 0, "%s %s: tyyli mahtuu nivelrajoihin" % [p.nimi, clip])
	_tarkista(vali_b >= minf(vali_a, 0.025) - 0.003, "%s %s: kädet eivät mene vartalon läpi eivätkä lähemmäs kuin animaatiossa" % [p.nimi, clip])
	if p.nimi == "tanssija":  # pelissä tyyliä käyttävä hahmo: läpimenokorjaus ei saa käynnistyä edes väärästä hälytyksestä
		_tarkista(lapi_b <= lapi_a, "%s %s: tyyli ei käynnistä läpimenokorjausta" % [p.nimi, clip])


func _seisonta(p: Dictionary) -> void:
	var a: Node3D = p.a
	var b: Node3D = p.b
	var w: float = p.paino
	for ch: Node3D in [a, b]:
		ch.play("Walk", 0.0)
		ch.play("Idle", 0.0)
	_askel(p, 150)
	var ra := []
	var rb := []
	var puolet := []
	var rajattu := 0
	var kurotus := 0.0
	var lapi_a := 0
	var lapi_b := 0
	var vali_a := INF
	var vali_b := INF
	for i in int(24.0 / DT):
		_askel(p)
		if i % 120 == 0:
			vali_a = minf(vali_a, _kasivali(a))
			vali_b = minf(vali_b, _kasivali(b))
		ra.append(_rivi(a, 0.0))
		rb.append(_rivi(b, 0.0))
		puolet.append(float(b.tyyli.puoli))
		rajattu = maxi(rajattu, int(b.tyyli.rajattu))
		kurotus = maxf(kurotus, float(b.tyyli.kurotus) * b.model.scale.y)
		lapi_a += a.lapimeno_korjaukset
		lapi_b += b.lapimeno_korjaukset
	var f_x := func(r: Dictionary) -> float: return (r.pe as Vector3).x
	var f_kal := func(r: Dictionary) -> float: return r.kal
	var jalat := func(rows: Array) -> float:
		var m := 0.0
		for k: String in ["fl", "fr"]:
			for akseli in 3:
				m = maxf(m, _amp(rows, func(r: Dictionary) -> float: return (r[k] as Vector3)[akseli]) * 2.0)
		return m
	var vali := func(r: Dictionary) -> float: return ((r.fr as Vector3) - (r.fl as Vector3)).length()
	print("LT %s seisonta (Idle, 24 s), paino %.1f: ilman tyyliä | tyylillä" % [p.nimi, w])
	print("LT   lantio: sivusiirto ±%.1f | ±%.1f cm, kallistus ±%.1f | ±%.1f°; painojalka %.2f..%.2f" % [
		_amp(ra, f_x) * 100, _amp(rb, f_x) * 100, _amp(ra, f_kal), _amp(rb, f_kal), puolet.min(), puolet.max()])
	print("LT   nilkkojen väli %.1f | %.1f cm, jalkaterien liike seistessä %.1f | %.1f mm, lantion lasku enint. %.1f mm" % [
		vali.call(ra[0]) * 100, vali.call(rb[0]) * 100, jalat.call(ra) * 1000, jalat.call(rb) * 1000, kurotus * 1000])
	print("LT   nivelrajauksia %d, läpimenokorjauksia %d | %d, käsien pienin väli vartaloon %.0f | %.0f mm" % [
		rajattu, lapi_a, lapi_b, vali_a * 1000, vali_b * 1000])
	_tarkista(puolet.min() < -0.95 and puolet.max() > 0.95, "%s seisonta: paino siirtyy jalalta toiselle" % p.nimi)
	_tarkista(_amp(rb, f_kal) >= _amp(ra, f_kal) + 5.0 * w, "%s seisonta: lantio kallistuu painojalan mukaan" % p.nimi)
	_tarkista(vali.call(rb[0]) <= vali.call(ra[0]) * (1.0 - 0.3 * w), "%s seisonta: jalat lähempänä toisiaan" % p.nimi)
	_tarkista(jalat.call(rb) <= jalat.call(ra) + 0.003, "%s seisonta: jalkaterät pysyvät paikoillaan painonsiirrossa" % p.nimi)
	_tarkista(rajattu == 0, "%s seisonta: tyyli mahtuu nivelrajoihin" % p.nimi)
	_tarkista(vali_b >= minf(vali_a, 0.025) - 0.003, "%s seisonta: kädet eivät mene vartalon läpi eivätkä lähemmäs kuin animaatiossa" % p.nimi)
	if p.nimi == "tanssija":
		_tarkista(lapi_b <= lapi_a, "%s seisonta: tyyli ei käynnistä läpimenokorjausta" % p.nimi)


## Siirtymät: seisonta -> kävely -> seisonta -> kohtaus ohjaa runkoa -> vapaa. Suurin nopeus (m/s, hahmon avaruus)
## lantiolle, päälle ja jalkaterille ruudusta toiseen: tyyli ei saa nykäistä. Ohjauksessa tyylin pitää väistyä kokonaan.
func _siirtymat(p: Dictionary) -> void:
	var a: Node3D = p.a
	var b: Node3D = p.b
	for ch: Node3D in [a, b]:
		ch.play("Walk", 0.0)
		ch.play("Idle", 0.0)
	_askel(p, 120)
	var luut := ["pelvis", "Head", "foot_l", "foot_r"]
	var huippu := {}
	var ed := {}
	var vaiheet := [["kävelyyn", 180], ["seisontaan", 150], ["ohjaus päälle", 150], ["ohjaus pois", 150], ["nollaohitus", 60]]
	var rajattu := 0
	for vaihe: Array in vaiheet:
		match vaihe[0]:
			"kävelyyn":
				a.play("Walk_Formal", 0.3, 0.8)
				b.play("Walk_Formal", 0.3, 0.8)
			"seisontaan":
				a.play("Idle", 0.35)
				b.play("Idle", 0.35)
			"ohjaus päälle":  # kohtaus kääntää lantiota: tyyli väistyy, asento on sama kuin ilman tyyliä
				a.set_override("pelvis", Vector3.UP, 0.06)
				b.set_override("pelvis", Vector3.UP, 0.06)
			"ohjaus pois":
				a.clear_overrides()
				b.clear_overrides()
			"nollaohitus":  # kulmalla 0 asetettu ohitus ei ole ohjausta (Tanssiliike.lantio voimakkuudella 0): tyyli pysyy
				a.set_override("pelvis", Vector3.UP, 0.0)
				b.set_override("pelvis", Vector3.UP, 0.0)
		var m := [{}, {}]
		for i: int in vaihe[1]:
			_askel(p)
			rajattu = maxi(rajattu, int(b.tyyli.rajattu))
			for k in 2:
				var ch: Node3D = [a, b][k]
				for l: String in luut:
					var q: Vector3 = ch.bone_position(l)
					var key := "%d%s" % [k, l]
					if ed.has(key) and i > 0:
						m[k][l] = maxf(m[k].get(l, 0.0), q.distance_to(ed[key]) / DT)
					ed[key] = q
		huippu[vaihe[0]] = m
		var osat := []
		for l: String in luut:
			osat.append("%s %.2f | %.2f" % [l, m[0].get(l, 0.0), m[1].get(l, 0.0)])
		print("LT %s siirtymä %s, suurin nopeus m/s (ilman | tyylillä): %s" % [p.nimi, vaihe[0], ", ".join(osat)])
		if vaihe[0] == "ohjaus päälle":
			var ero := 0.0
			for l: String in ["pelvis", "Head", "foot_l", "foot_r", "hand_l", "hand_r", "spine_03"]:
				ero = maxf(ero, (a.bone_position(l) as Vector3).distance_to(b.bone_position(l)))
			_tarkista(float(b.tyyli.wk) == 0.0 and float(b.tyyli.ws) == 0.0 and ero < 0.0005,
				"%s: tyyli väistyy kokonaan, kun kohtaus ohjaa runkoa (ero %.2f mm)" % [p.nimi, ero * 1000])
		if vaihe[0] == "nollaohitus":
			_tarkista(float(b.tyyli.ws) == 1.0, "%s: nollakulmainen ohitus ei sammuta tyyliä (ws %.2f)" % [p.nimi, b.tyyli.ws])
	_tarkista(rajattu == 0, "%s siirtymät: tyyli mahtuu nivelrajoihin" % p.nimi)
	for nimi: String in huippu:
		for l: String in luut:
			var va: float = huippu[nimi][0].get(l, 0.0)
			var vb: float = huippu[nimi][1].get(l, 0.0)
			if vb > maxf(maxf(va * 1.6, va + 0.45), 0.6):  # 0,6 m/s: jalat palaavat animaation asentoon HAIVYTYS-ajassa
				_vika("%s siirtymä %s: %s nykäisee tyylillä (%.2f m/s, ilman %.2f)" % [p.nimi, nimi, l, vb, va])


## Selvitys (LT_LAPI=1): mitkä raajat menisivät kehon läpi ilman korjausta (Lapimenot pois) kävelyssä ja seisonnassa.
func _lapi_selvitys(p: Dictionary) -> void:
	for clip: String in ["Walk_Formal", "Idle"]:
		var nahty := [{}, {}]
		for k in 2:
			var ch: Node3D = [p.a, p.b][k]
			ch.lapimenot = false
			ch.play("Walk", 0.0)
			ch.play(clip, 0.0, 0.8)
		for i in 900:
			_askel(p)
			if i > 150 and i % 4 == 0:
				for k in 2:
					for r: String in Lapimenot.mittaa([p.a, p.b][k]):
						var osat := r.rsplit(" ", true, 2)
						nahty[k][osat[0]] = maxi(int(nahty[k].get(osat[0], 0)), int(osat[1]))
		print("LT %s %s läpimenot ilman korjausta (mm): ilman tyyliä %s | tyylillä %s" % [p.nimi, clip, nahty[0], nahty[1]])
	p.a.lapimenot = true
	p.b.lapimenot = true


## Selvitys (LT_LAPI=1): Lapimenot-mallin pahin hälytys tyylillä ja sama kohta oikeasta paistetusta verkosta. Malli:
## pen = ro (esteen säde) + rl (raajan säde) - akselien etäisyys. Verkko: sama säde mitattuna pinnan pisteistä säteen
## (lähtö akselin pisteestä, suunta toista akselia kohti) ympäriltä 2,5 cm:n lieriöstä.
func _lapi_malli(p: Dictionary) -> void:
	var ch: Node3D = p.b
	var sk: Skeleton3D = ch.skeleton
	var ps: Dictionary = Lapimenot.parts(ch)
	_lapi_sovitus(p)
	for nm: String in Lapimenot.TORSO:
		if ps.has(nm):
			var pt: Dictionary = ps[nm]
			var g := sk.get_bone_global_rest(pt.bi)
			var r: PackedFloat32Array = pt.r
			var paat := []
			for sg in Lapimenot.SEGS:
				var lo := INF
				var hi := 0.0
				for bn in Lapimenot.BINS:
					lo = minf(lo, r[sg * Lapimenot.BINS + bn])
					hi = maxf(hi, r[sg * Lapimenot.BINS + bn])
				paat.append("%.0f-%.0f" % [lo * 1000.0, hi * 1000.0])
			print("LT lapi-malli %s kappale %s: akseli (luurangon lepoavaruus) %s, pituus %.0f mm, säteet kohdittain mm %s" % [
				p.nimi, nm, (g.basis * (pt.a as Vector3)).normalized().snappedf(0.01), (float(pt.t1) - float(pt.t0)) * 1000.0, paat])
	for clip: String in ["Walk_Formal", "Idle"]:
		ch.lapimenot = false
		ch.play("Walk", 0.0)
		ch.play(clip, 0.0, 0.8)
		var pahin := {"pen": 0.0}
		for i in 900:
			_askel(p)
			if i <= 150 or i % 2 != 0:
				continue
			for lr: String in ["_l", "_r"]:
				for part: String in ["hand" + lr, "lowerarm" + lr]:
					for obs: String in Lapimenot.TORSO + ["thigh_l", "thigh_r"]:
						if not ps.has(part) or not ps.has(obs):
							continue
						var t := _lapi_tiedot(ch, part, obs)
						if float(t.pen) > float(pahin.pen):
							pahin = t
							pahin["ruutu"] = i
							var runko := Pose.limb_points(ch, sk, ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"], 1)
							var kasi := Pose.limb_points(ch, sk, ["lowerarm" + lr, "hand" + lr], 1)
							pahin["ro_v"] = _ulottuma(runko, t.q, t.dir)
							pahin["rl_v"] = _ulottuma(kasi, t.p, -(t.dir as Vector3))
		ch.lapimenot = true
		if float(pahin.pen) <= 0.0:
			print("LT lapi-malli %s %s: ei päällekkäisyyttä mallissa" % [p.nimi, clip])
			continue
		print("LT lapi-malli %s %s: %s / %s ruutu %d: malli pen %.1f mm = ro %.1f + rl %.1f - etäisyys %.1f | verkko ro %.1f rl %.1f -> väli %.1f mm | esteen akseli %s, q akselilla t %.0f (t0 %.0f..t1 %.0f mm), suunnan ja akselin kulma %.0f°, suunta %s" % [
			p.nimi, clip, pahin.part, pahin.obs, pahin.ruutu, float(pahin.pen) * 1000.0, float(pahin.ro) * 1000.0, float(pahin.rl) * 1000.0,
			float(pahin.dist) * 1000.0, float(pahin.ro_v) * 1000.0, float(pahin.rl_v) * 1000.0,
			(float(pahin.dist) - float(pahin.ro_v) - float(pahin.rl_v)) * 1000.0, (pahin.akseli as Vector3).snappedf(0.01),
			float(pahin.t) * 1000.0, float(pahin.t0) * 1000.0, float(pahin.t1) * 1000.0, pahin.kulma, (pahin.dir as Vector3).snappedf(0.01)])


## Vartalon kappaleiden yhdiste ihoa vasten nykyasennossa: jokaiselle vartalon ihon pisteelle p peitto = suurin
## (kappaleen säde suuntaan p - etäisyys akselista) kappaleiden yli. Peitto > 0: malli ulottuu ihon ulkopuolelle sen
## verran (väärä hälytys, jos raaja on siinä välissä); peitto < 0: iho on mallin ulkopuolella (läpimeno jää näkemättä).
## Säteet ovat tarkoituksella ihon sisäpuolella (Lapimenot.PCT), joten pieni alipeitto kuuluu malliin. Vertailu: vanha
## pää (pallo, Lapimenot._radius) | uusi pää (litteä, Lapimenot._este_sade).
func _lapi_sovitus(p: Dictionary) -> void:
	var ch: Node3D = p.b
	var sk: Skeleton3D = ch.skeleton
	var ps: Dictionary = Lapimenot.parts(ch)
	var bodies := []
	for nm: String in Lapimenot.TORSO:
		if ps.has(nm):
			bodies.append(Lapimenot._body(sk, ps, nm))
	var pts := Pose.limb_points(ch, sk, Lapimenot.TORSO, 1)
	if pts.is_empty() or bodies.is_empty():
		return
	var yli := [0.0, 0.0]  # suurin ylipeitto: vanha, uusi
	var ali := [0.0, 0.0]  # suurin alipeitto
	var ali10 := [0, 0]  # pisteitä, joissa alipeitto yli 10 mm
	var yli20 := [0, 0]  # pisteitä, joissa ylipeitto yli 20 mm
	var missa := ["", ""]
	for v in pts:
		var c := [-INF, -INF]
		for O: Dictionary in bodies:
			var q := Geometry3D.get_closest_point_to_segment(v, O.p0, O.p1)
			var d := v - q
			var dist := d.length()
			if dist < 0.0001:
				continue
			var dir := d / dist
			var pt: Dictionary = O.pt
			var oinv: Transform3D = O.inv
			var vanha: float = Lapimenot._radius(pt, (oinv * q - (pt.c as Vector3)).dot(pt.a), oinv.basis * dir)
			c[0] = maxf(c[0], vanha - dist)
			c[1] = maxf(c[1], Lapimenot._este_sade(O, q, dir) - dist)
		for k in 2:
			if c[k] > yli[k]:
				yli[k] = c[k]
			if c[k] < -ali[k]:
				ali[k] = -c[k]
				missa[k] = str(v.snappedf(0.01))
			if c[k] < -0.01:
				ali10[k] += 1
			if c[k] > 0.02:
				yli20[k] += 1
	var e := []
	for O: Dictionary in bodies:
		e.append("%.0f/%.0f" % [float(O.pt.e0) * 1000.0, float(O.pt.e1) * 1000.0])
	print("LT lapi-sovitus %s (%d ihon pistettä, vanha | uusi pää): malli ihon ulkopuolella enint. %.0f | %.0f mm (yli 20 mm: %d | %d pistettä), iho mallin ulkopuolella enint. %.0f | %.0f mm (yli 10 mm: %d | %d pistettä, pahin kohta %s | %s); päiden ylitykset e0/e1 mm %s" % [
		p.nimi, pts.size(), yli[0] * 1000.0, yli[1] * 1000.0, yli20[0], yli20[1], ali[0] * 1000.0, ali[1] * 1000.0, ali10[0], ali10[1],
		missa[0], missa[1], e])


## Lapimenot._pen auki kirjoitettuna yhdelle parille: pahimman näytepisteen osat (luurangon avaruus, m).
func _lapi_tiedot(ch: Node3D, part: String, obs: String) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var ps: Dictionary = Lapimenot.parts(ch)
	var L: Dictionary = Lapimenot._body(sk, ps, part)
	var O: Dictionary = Lapimenot._body(sk, ps, obs)
	var lp: Dictionary = L.pt
	var op: Dictionary = O.pt
	var best := {"pen": 0.0}
	for k in Lapimenot.SAMPLES:
		var f := float(k) / (Lapimenot.SAMPLES - 1)
		var pt: Vector3 = (L.p0 as Vector3).lerp(L.p1, f)
		var q := Geometry3D.get_closest_point_to_segment(pt, O.p0, O.p1)
		var d := pt - q
		var dist := d.length()
		if dist < 0.0001:
			continue
		var dir := d / dist
		if part.begins_with("hand") and obs == "pelvis" and dir.dot(Vector3.FORWARD) > 0.35:
			continue  # pakarat sallittu kuten Lapimenot._limb_pen
		var to := ((O.inv as Transform3D) * q - (op.c as Vector3)).dot(op.a)
		var ro: float = Lapimenot._este_sade(O, q, dir)
		var rl: float = Lapimenot._radius(lp, lerpf(float(lp.t0), float(lp.t1), f), (L.inv as Transform3D).basis * -dir)
		var pen := ro + rl - dist
		if pen > float(best.pen):
			var oa: Vector3 = ((O.p1 as Vector3) - (O.p0 as Vector3)).normalized()
			best = {"pen": pen, "part": part, "obs": obs, "p": pt, "q": q, "dir": dir, "dist": dist, "ro": ro, "rl": rl, "t": to,
				"t0": op.t0, "t1": op.t1, "akseli": oa, "kulma": rad_to_deg(acos(clampf(absf(dir.dot(oa)), 0.0, 1.0)))}
	return best


## Pinnan pisteiden suurin ulottuma pisteestä o suuntaan dir (m), pisteistä, jotka ovat alle sade-etäisyydellä säteestä.
func _ulottuma(pts: PackedVector3Array, o: Vector3, dir: Vector3, sade := 0.025) -> float:
	var hi := 0.0
	for v in pts:
		var d := v - o
		var t := d.dot(dir)
		if t > hi and (d - dir * t).length() < sade:
			hi = t
	return hi


func _aika(p: Dictionary) -> void:
	var t := [0, 0]
	for k in 2:
		var ch: Node3D = [p.a, p.b][k]
		ch.play("Walk_Formal", 0.0)
		for i in 60:
			ch._update_pose(DT)
		var t0 := Time.get_ticks_usec()
		for i in 600:
			ch._update_pose(DT)
		t[k] = Time.get_ticks_usec() - t0
	print("LT %s: asennon lasku %.0f | %.0f µs ruudussa (tyylin lisä %.0f µs)" % [p.nimi, t[0] / 600.0, t[1] / 600.0, (t[1] - t[0]) / 600.0])


func _shot(tag: String, pos: Vector3, look: Vector3, up := Vector3.UP) -> void:
	cam.look_at_from_position(pos, look, up)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	cam.get_viewport().get_texture().get_image().save_png(out.path_join(tag + ".png"))


func _kuvat(p: Dictionary) -> void:
	_nayta(p)
	var a: Node3D = p.a
	var b: Node3D = p.b
	for ch: Node3D in [a, b]:
		ch.play("Idle", 0.0)
		ch.play("Walk_Formal", 0.0, 0.8)
		ch.anim.seek(0.0, true)
	_askel(p, 150)
	for v: float in [0.0, 0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875]:
		for i in 400:  # askelletaan, kunnes animaation vaihe on v
			var nyt: float = a.anim.current_animation_position / a.anim.current_animation_length
			if absf(fposmod(nyt - v + 0.5, 1.0) - 0.5) < 0.006:
				break
			_askel(p)
		var tag := "%s_kavely_%03d" % [p.nimi, int(round(v * 1000))]
		await _shot(tag + "_edesta", Vector3(0, 1.0, 4.4), Vector3(0, 0.92, 0))
		await _shot(tag + "_takaa", Vector3(0, 1.0, -4.4), Vector3(0, 0.92, 0))
		if v in [0.0, 0.25, 0.5, 0.75]:
			await _shot(tag + "_ylta", Vector3(0, 5.2, 0), Vector3(0, 0, 0), SUUNTA)
			await _shot(tag + "_lantio", Vector3(0, 0.95, -2.3), Vector3(0, 0.82, 0))
	for ch: Node3D in [a, b]:
		ch.play("Idle", 0.35)
	_askel(p, 150)
	var kuvattu := {}
	for i in int(20.0 / DT):
		_askel(p)
		var s: float = b.tyyli.puoli
		var nimi := "oikea" if s > 0.99 else ("vasen" if s < -0.99 else ("vaihto" if absf(s) < 0.1 else ""))
		if nimi != "" and not kuvattu.has(nimi):
			kuvattu[nimi] = true
			var tag := "%s_seisonta_%s" % [p.nimi, nimi]
			await _shot(tag + "_edesta", Vector3(0, 1.0, 4.4), Vector3(0, 0.92, 0))
			await _shot(tag + "_takaa", Vector3(0, 1.0, -4.4), Vector3(0, 0.92, 0))
			await _shot(tag + "_sivulta", Vector3(5.0, 1.0, 0), Vector3(0, 0.92, 0))
		if kuvattu.size() == 3:
			break


func _nimi(ch: Node3D, teksti: String) -> void:
	var l := Label3D.new()
	l.text = teksti
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 40
	l.pixel_size = 0.004
	l.outline_size = 10
	l.position = Vector3(0, 1.98, 0)
	ch.add_child(l)


## Vertailuvideo: pari kävelee rinnakkain (vasemmalla pelkkä animaatio, oikealla tyyli), kamera seuraa edestä, takaa,
## lantion korkeudelta takaa ja sivulta, sitten seisonta edestä ja takaa. Lopuksi toinen pari.
func _video() -> void:
	var ruutu := false
	for p: Dictionary in parit:
		_nimi(p.a, "animaatio")
		_nimi(p.b, "viehkeä" if p.paino >= 1.0 else "viehkeä %d %%" % int(round(p.paino * 100)))
		for ch: Node3D in [p.a, p.b]:
			ch.set_process(true)
	var vain := OS.get_environment("LT_VIDEO").split(",", false)  # LT_VIDEO=sinikka,helena: vain nämä videoon
	for p: Dictionary in parit:
		if p.nimi == "mies" or (not vain.is_empty() and not vain.has(p.nimi)):
			continue
		_nayta(p)
		var a: Node3D = p.a
		var b: Node3D = p.b
		var v := _vauhti(a, "Walk_Formal") * 0.8
		var otot := [["edesta", 7.0], ["takaa", 7.0], ["lantio", 6.0], ["sivulta", 6.0], ["seis_edesta", 11.0], ["seis_takaa", 8.0]]
		if p != parit[0]:
			otot = [["edesta", 6.0], ["takaa", 6.0], ["seis_edesta", 8.0]]
		var z := 0.0
		for ch: Node3D in [a, b]:
			ch.position.z = 0.0
			ch.play("Idle", 0.0)
		for otto: Array in otot:
			var kavely: bool = not str(otto[0]).begins_with("seis")
			for ch: Node3D in [a, b]:
				if kavely:
					ch.play("Walk_Formal", 0.3, 0.8)
				else:
					ch.play("Idle", 0.35)
			var t := 0.0
			while t < float(otto[1]):
				var d := get_process_delta_time()
				t += d
				if kavely:
					z += v * d
				a.position = Vector3(-VALI, 0, z + (1.5 if otto[0] == "sivulta" else 0.0))
				b.position = Vector3(VALI, 0, z)
				match otto[0]:
					"edesta", "seis_edesta":
						cam.look_at_from_position(Vector3(0, 1.05, z + 4.7), Vector3(0, 0.93, z))
					"takaa", "seis_takaa":
						cam.look_at_from_position(Vector3(0, 1.05, z - 4.7), Vector3(0, 0.93, z))
					"lantio":
						cam.look_at_from_position(Vector3(0, 1.0, z - 2.5), Vector3(0, 0.8, z))
					"sivulta":
						cam.look_at_from_position(Vector3(6.2, 1.05, z + 0.75), Vector3(0, 0.93, z + 0.75))
				await get_tree().process_frame
				if not ruutu and t > 2.0:  # yksi ruutu talteen: aja.sh vaatii ajosta kuvan
					ruutu = true
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(out.path_join("video_kavely.png"))


func _run() -> void:
	_piirra_piilossa()
	var tanssija := _pari("tanssija", KBaari.STRIPPARI_LOOK, 1.0)
	# Pelin päänaiset täydellä painolla (lookissa "tyyli": "viehkea"): jokaisella oma vartalo, kengät ja asu.
	var sinikka := _pari("sinikka", Looks.sinikka_seura(), 1.0)
	var helena := _pari("helena", load("res://scripts/cutscene.gd").HELENA, 1.0)
	var minttu := _pari("minttu", Looks.MINTTU, 1.0)
	var katja := _pari("katja", Looks.KATJA, 1.0)
	var mies := _pari("mies", Looks.player(), 1.0)  # vain mittaus: sama laskenta toisella luurangon mitoituksella
	for i in 4:
		await get_tree().process_frame
	if Engine.get_write_movie_path() != "":
		await _video()
		get_tree().quit()
		return
	for p: Dictionary in parit:
		if (p.b.tyyli as Dictionary).is_empty():
			_vika("%s: tyyli ei asettunut (luita puuttuu)" % p.nimi)
			continue
		_nayta(p)
		_kavely(p, "Walk_Formal", 0.8)
		_kavely(p, "Walk", 1.0)
		_seisonta(p)
		_siirtymat(p)
		if OS.has_environment("LT_LAPI"):
			_lapi_selvitys(p)
			_lapi_malli(p)
		_aika(p)
	for p: Dictionary in [tanssija, sinikka, helena, minttu, katja]:
		if OS.get_environment("LT_KUVAT") in ["", p.nimi]:  # LT_KUVAT=<nimi>: vain yhden hahmon kuvat
			await _kuvat(p)
	print("LT valmis: %s" % ("ei vikoja" if viat == 0 else "%d vikaa" % viat))
	get_tree().quit()
