extends Node
## Käärmetanssin riisumisen ja tupsujen testi (main.gd testikohtaus "kaarmetanssi", docs/tupsut.md, docs/kehitys.md).
## watch: joka ruutu sisältövarmistin (yläosa piilossa => laput näkyvissä), kädet ja käärme riisumisen aikana, tupsujen
## rako ihoon ja käärmeeseen sekä kiinnityspisteen kohina. strip_shots: kuvat vaiheista ja TUPSU/RIISU-rivit,
## TESTI VIKA, jos raja ylittyy. video_cam: kamera videolle (KAARME_VIDEO ja KAARME_RIISU).

const Lapimenot := preload("res://scripts/lapimenot.gd")
const Tanssikeho := preload("res://scripts/tanssikeho.gd")

var kt: Node
var dn: Node3D
var frames := 0
var bare := 0  # ruudut, joissa yläosa piilossa ilman näkyviä lappuja
var shot_bare := 0
var hand_pen := {}  # läpimenot solmun aikana: kuvaus -> suurin mm
var hand_gap := INF  # kämmenen keskikohdan etäisyys vartalon pinnasta solmun aikana (m), pienin
var hand_gap_max := 0.0
var snake_drop := 0.0  # käärmeen keskiosan suurin etäisyys niskasta riisumisen aikana (m)
var snake_low := INF  # käärmeen rungon matalin kohta (hahmon avaruus, m) riisumisen aikana
var clear_skin := INF
var clear_snake := INF
var clear_at := ""
var clear_snake_at := ""
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _cam_ok := false
var hylly := {}  # tupsutila -> [suurin siirto, sivu, pysty, etu-taka] mm (rintojen hyllyntä, luurangon akselit)


func watch(main: Node, k: Node, d: Node3D) -> void:
	kt = k
	dn = d
	name = "TupsutTesti"
	process_priority = 20  # hahmon asennon (0) ja tupsujen (10) jälkeen: mitataan saman ruudun tilaa
	main.add_child(self)


func _process(_delta: float) -> void:
	if kt == null or dn == null or dn.tupsut == null:
		return
	var s: float = kt.stripping()
	if s < 0.0:
		return
	frames += 1
	if not dn.top_visible() and not dn.tupsut.pasty_visible():
		bare += 1
	var T = dn.tupsut
	if s > 6.6:
		# Rintojen hyllyntä tupsuliikkeessä (jig_u = näytönohjaimen uniformi luurangon avaruudessa: -X oikea, +Y ylös, +Z eteen).
		# Rinnoilla on oma jousensa: vasen = rinta + rinta_ero, oikea = rinta - rinta_ero. Kierto = kiinnityspisteen radan
		# suunta edestä katsoen (+ vastapäivään lapun normaalin ympäri kuten spin_hz): sama suunta kuin tupsun tavoite auttaa.
		var jm: Vector3 = dn.jig_u.get("rinta", Vector3.ZERO)
		var je: Vector3 = dn.jig_u.get("rinta_ero", Vector3.ZERO)
		var tila: int = kt.tassel_mode()
		var h: Array = hylly.get(tila, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Vector3.ZERO, Vector3.ZERO])
		for k in 2:
			var ju: Vector3 = (jm + je * (1.0 if k == 0 else -1.0)) * float(dn._scale) * 1000.0
			var ed: Vector3 = h[6 + k]
			h = [maxf(h[0], ju.length()), maxf(h[1], absf(ju.x)), maxf(h[2], absf(ju.y)), maxf(h[3], absf(ju.z)), h[4], h[5], h[6], h[7]]
			h[4 + k] = float(h[4 + k]) + ed.x * ju.y - ed.y * ju.x
			h[6 + k] = ju
		hylly[tila] = h
	if s > 1.5 and s < 2.4:
		# Kämmenet selkää vasten: kämmenen keskikohdan (käden Lapimenot-kappaleen keskipiste) etäisyys vartalon
		# lähimmästä pinnasta (pienin vara, jolla piste on paisutetun vartalokappaleen sisällä) ja raajojen läpimenot.
		# Sormet osoittavat solmua kohti, joten kämmen on selällä ja ranne 10 cm sivummalla kyljen kohdalla: ranteen
		# etäisyys selästä tai solmun kautta kulkevasta tasosta ei kerro rakoa (2026-12-24). Kämmen sovitetaan pintaan
		# varalla, joka on käden suurin säde (tanssikeho.gd kammen_pinnalle, n. 58 mm mallin pinnasta). Yli 10 cm = 10 cm.
		var sk: Skeleton3D = dn.skeleton
		var ps := Lapimenot.parts(dn)
		for lr: String in ["_l", "_r"]:
			var esteet: Array = Lapimenot._obstacles(sk, ps, true, lr).filter(
				func(O: Dictionary) -> bool: return Lapimenot.TORSO.has(O.nm))
			var x: Vector3 = sk.get_bone_global_pose(sk.find_bone("hand" + lr)) * (ps["hand" + lr].c as Vector3)
			var g := 0.1
			var t := 0.0
			while t <= 0.1:
				if Tanssikeho._sisalla(esteet, x, t):
					g = t
					break
				t += 0.001
			hand_gap = minf(hand_gap, g)
			hand_gap_max = maxf(hand_gap_max, g)
		if frames % 5 == 0:
			for ln: String in Lapimenot.mittaa(dn):
				var key := ln.substr(0, ln.rfind(" ", ln.length() - 4))
				var mm := float(ln.split(" ")[-2])
				hand_pen[key] = maxf(float(hand_pen.get(key, 0.0)), mm)
	if s < 6.6 and frames % 3 == 0:
		# Käärme pysyy harteilla: keskiosan pisteet lähellä niskaa, runko ei valu alas.
		var sn = kt.snake
		var xf: Transform3D = dn.model.transform * dn.skeleton.transform
		var neck: Vector3 = dn.bone_position("neck_01")
		var p: PackedVector3Array = sn._p
		var tail_pin: int = 10  # pyyttoni.gd TAIL_PIN, NECK_PIN 6, HEAD_N 9
		for i in range(tail_pin, p.size() - 15):
			var q: Vector3 = xf * p[i]
			snake_low = minf(snake_low, q.y)
			if i == tail_pin + 11:
				snake_drop = maxf(snake_drop, q.distance_to(neck))
	if s > 6.6 and frames % 15 == 0 and T.stats().awake:
		var cl: Dictionary = T.clearance()
		if float(cl.skin) < clear_skin:
			clear_at = "S %.2f, ihon piste %s (lepoasento), tupsun piste %d" % [s, cl.skin_at, cl.skin_pt]
		clear_skin = minf(clear_skin, float(cl.skin))
		if float(cl.snake) < clear_snake:
			clear_snake_at = "S %.2f, %s" % [s, kt.koreo_kohta()]
		clear_snake = minf(clear_snake, float(cl.snake))


func _check_shot() -> void:
	if not dn.top_visible() and not dn.tupsut.pasty_visible():
		shot_bare += 1


## Riisumisen ja tupsuliikkeen kuvat (S = s riisumisen alusta) ja tarkistukset.
func strip_shots(main: Node, k: Node, d: Node3D, KB: Node3D, fc: Camera3D, shot: Callable) -> void:
	var tree := main.get_tree()
	var T = d.tupsut
	if T == null:
		print("TESTI VIKA kaarmetanssi: tanssijalla ei ole nännilappuja (look.tupsut)")
		return
	var fwd := (d.global_basis * Vector3(0, 0, -1)).normalized()
	var rgt := (d.global_basis * Vector3(1, 0, 0)).normalized()
	var U := Vector3.UP
	var chest := d.global_position + U * 1.25
	var feet := d.global_position
	var wait := func(t: float) -> void:
		var n := 0
		while k.stripping() < t and n < 60 * 90:
			await tree.process_frame
			n += 1
	# Tupsutila m (kaarmetanssi.gd tassel_mode) ollut voimassa yhtäjaksoisesti kesto s (tupsu_kesto).
	var wait_mode := func(m: int, kesto: float) -> void:
		var n := 0
		while n < 60 * 120:
			if k.tassel_mode() == m and k.tupsu_kesto() >= kesto:
				return
			await tree.process_frame
			n += 1
		print("TESTI VIKA kaarmetanssi: tupsutila %d ei kestänyt %.1f s (S %.2f)" % [m, kesto, k.stripping()])
	var snap := func(nm: String, eye: Vector3, at: Vector3) -> void:
		fc.look_at_from_position(eye, at, Vector3.UP)
		_check_shot()
		await shot.call("_%s.png" % nm)
	# Ennen riisumista.
	while k.stripping() < 0.0:
		await tree.process_frame
	await snap.call("riisu_0_ennen", chest + fwd * 2.0 + U * 0.05, chest)
	await wait.call(1.0)
	await snap.call("riisu_1_kurotus", chest - fwd * 1.6 + rgt * 0.9 + U * 0.1, chest)
	await wait.call(1.9)
	await snap.call("riisu_2_solmu", chest - fwd * 1.3 + rgt * 0.25 + U * 0.05, chest - U * 0.1)
	await snap.call("riisu_2_solmu_sivu", chest + rgt * 1.3 - fwd * 0.2, chest - U * 0.1)
	await wait.call(3.2)
	await snap.call("riisu_3_auki", chest + fwd * 1.9 + U * 0.15, chest + U * 0.1)
	print("TUPSU peitto riisuttaessa: %s" % [T.coverage(false)])
	await wait.call(3.9)
	await snap.call("riisu_4_pyoritys", chest + fwd * 2.4 + rgt * 0.4 + U * 0.3, chest + U * 0.3)
	# Heitto ja lasku yleisön puolelta vasemmalta (oikealla puolella on seinä lähellä).
	var wide := feet + fwd * 3.2 - rgt * 1.4 + U * 1.5
	await wait.call(4.86)
	await snap.call("riisu_5_heitto", wide, feet + fwd * 0.5 + U * 1.1)
	await wait.call(5.3)
	await snap.call("riisu_6_lento", wide, feet + fwd * 0.7 + U * 0.7)
	await wait.call(6.2)
	await snap.call("riisu_7_lattialla", wide, feet + fwd * 0.8 + U * 0.6)
	var plp: Vector3 = k.prop.global_position
	await snap.call("riisu_7_lattialla_lahi", plp + fwd * 0.55 - rgt * 0.25 + U * 0.45, plp)
	fc.look_at_from_position(chest + fwd * 1.8 + U * 0.05, chest - U * 0.05)  # tanssija takaisin kuvaan odottaessa
	var pr = k.prop
	var lp: Vector3 = KB.to_local(pr.global_position)
	var consts: Dictionary = KB.get_script().get_script_constant_map()
	var st: Rect2 = consts["STAGE"]
	var stage_y: float = consts["STAGE_Y"]
	var edge := st.end.x - lp.x
	print("RIISU rekvisiitta: tila %d, paikka %s, lavan reunasta %.2f m, lavan pinnasta %.3f m" % [pr.state, lp, edge, lp.y - stage_y])
	if not pr.landed() or not st.has_point(Vector2(lp.x, lp.z)) or edge < 0.1 or edge > 0.5 or absf(lp.y - stage_y) > 0.02:
		print("TESTI VIKA kaarmetanssi: yläosa ei laskeutunut lavan reunalle (%s)" % lp)
	print("RIISU kädet: kämmen vartalon pinnasta %.1f..%.1f mm solmun aikana, läpimenot %s" % [hand_gap * 1000.0, hand_gap_max * 1000.0, hand_pen])
	if hand_gap < 0.012 or hand_gap > 0.07:
		print("TESTI VIKA kaarmetanssi: kädet eivät ole selkää vasten solmun aikana (%.1f..%.1f mm)" % [hand_gap * 1000.0, hand_gap_max * 1000.0])
	for key: String in hand_pen:
		if key.begins_with("hand") or key.begins_with("lowerarm"):
			print("TESTI VIKA kaarmetanssi: käsi menee vartalon läpi solmun aikana: %s %.0f mm" % [key, hand_pen[key]])
	print("RIISU käärme: keskiosa niskasta enintään %.2f m, rungon matalin kohta %.2f m" % [snake_drop, snake_low])
	if snake_drop > 0.3 or snake_low < 0.75:
		print("TESTI VIKA kaarmetanssi: käärme valui harteilta riisuttaessa")
	# Tupsuohjelma (kaarmetanssi.gd ohjelma_tupsut, iskuina): propellit kahdesti (3,2 ja 5,0 s tilan alusta), propellien
	# jälkeen tauko (tupsut riippuvat, 1,0 s), samaan suuntaan (4,4 s). Tunnisteet ovat aiempien kuvien nimiä
	# (aiempi aikataulu S 12,0 / 13,8 / 15,8 / 21,0). Tila ennen kuvia (kuvat vievät pelin aikaa).
	for t_s: float in [12.0, 13.8, 15.8, 21.0]:
		if t_s == 12.0:
			await wait_mode.call(1, 3.2)
		elif t_s == 13.8:
			await wait_mode.call(1, 5.0)
		elif t_s == 15.8:
			await wait_mode.call(0, 1.0)
		else:
			await wait_mode.call(2, 4.4)
		var stt: Dictionary = T.stats(2.0)
		var mode_now: int = k.tassel_mode()
		var s_now: float = k.stripping()
		var tag := "%04.1f" % t_s
		var a0: Vector3 = d.skeleton.to_global(T.anchor(0)[0])
		var a1: Vector3 = d.skeleton.to_global(T.anchor(1)[0])
		var mid := (a0 + a1) * 0.5
		if t_s == 15.8:
			await snap.call("tupsut_riippuu", mid + fwd * 0.75 + U * 0.05, mid - U * 0.04)
		else:
			await snap.call("tupsut_edesta_" + tag, chest + fwd * 1.8 + U * 0.05, chest - U * 0.05)
			await snap.call("tupsut_sivulta_" + tag, chest + rgt * 1.5 + fwd * 0.5, chest - U * 0.05)
			await snap.call("tupsut_ylhaalta_" + tag, mid + U * 0.6 + fwd * 0.45, mid)
			await snap.call("tupsut_rinta_lahi_" + tag, mid + fwd * 0.6 + U * 0.04, mid - U * 0.03)
			await snap.call("tupsut_rinta_sivu_lahi_" + tag, a1 + rgt * 0.42 + fwd * 0.3 - U * 0.14, a1 - rgt * 0.04)
		print("TUPSU tila %s s (S %.2f): tila %d, kierrosta/s %.2f / %.2f, kulma keskim. %.0f / %.0f astetta, apu %.1f m/s², %.2f ms/ruutu" % [tag, s_now, mode_now,
			stt.rps[0], stt.rps[1], stt.mean_ang[0], stt.mean_ang[1], stt.assist, stt.ms])
		var r0: float = stt.rps[0]
		var r1: float = stt.rps[1]
		if t_s == 12.0 or t_s == 13.8:
			if absf(r0) < 1.5 or absf(r1) < 1.5 or signf(r0) == signf(r1):
				print("TESTI VIKA kaarmetanssi: tupsut eivät pyöri propelleina vastakkaisiin suuntiin (%.2f / %.2f)" % [r0, r1])
		elif t_s == 21.0:
			if absf(r0) < 1.5 or absf(r1) < 1.5 or signf(r0) != signf(r1):
				print("TESTI VIKA kaarmetanssi: tupsut eivät pyöri samaan suuntaan (%.2f / %.2f)" % [r0, r1])
		if t_s == 13.8:
			var cv: Dictionary = T.coverage(false)
			print("TUPSU peitto tanssissa: %s" % [cv])
			if float(cv.margin_mm) < 9.5 or int(cv.pierce) > 0 or int(cv.loose) > 0 or not bool(cv.pasty):
				print("TESTI VIKA kaarmetanssi: nännilappu ei peitä (marginaali %.1f mm, läpi %d, irti %d)" % [cv.margin_mm, cv.pierce, cv.loose])
			var bk: float = T.bake_check()
			print("TUPSU kiinnitys: helmen paikka vs. CPU-skinnaus %.4f mm" % (bk * 1000.0))
			if bk > 0.0002:
				print("TESTI VIKA kaarmetanssi: tupsun kiinnityspiste ei seuraa lappua (%.3f mm)" % (bk * 1000.0))
	T.debug_draw = true
	await tree.process_frame
	var mid2: Vector3 = d.skeleton.to_global((T.anchor(0)[0] + T.anchor(1)[0]) * 0.5)
	await snap.call("tupsut_debug", mid2 + fwd * 0.5 + rgt * 0.35 + U * 0.15, mid2)
	T.debug_draw = false
	var fr: Array = T.frame_rate_test()
	var angs := []
	for r: Dictionary in fr:
		angs.append("%d Hz %.1f°" % [int(r.hz), r.mean_ang])
	var lo := INF
	var hi := -INF
	for r: Dictionary in fr:
		lo = minf(lo, float(r.mean_ang))
		hi = maxf(hi, float(r.mean_ang))
	print("TUPSU ruudunpäivitys: keskikulma %s (ero %.1f°)" % [", ".join(angs), hi - lo])
	# Säännöllinen pakotettu heilunta (tupsut.gd FR_DRIVE_*, n. 5°, ilman rintapalloja): sama tulos toistettaessa, joten raja on tiukka.
	if hi - lo > maxf(1.0, 0.15 * hi) or hi < 3.0:
		print("TESTI VIKA kaarmetanssi: tupsujen heilunta riippuu ruudunpäivityksestä (%.1f..%.1f°)" % [lo, hi])
	print("TUPSU rako: iho vähintään %.1f mm (%s), käärme vähintään %.1f mm (%s)" % [clear_skin * 1000.0, clear_at,
		clear_snake * 1000.0, clear_snake_at])
	if clear_skin < 0.0 or clear_snake < 0.0:
		print("TESTI VIKA kaarmetanssi: tupsu menee ihon tai käärmeen läpi (%.1f / %.1f mm)" % [clear_skin * 1000.0, clear_snake * 1000.0])
	# Hyllyntä paikallaan: tanssi ja animaatio pysäytetään, jousi asettuu, sitten kiinnityspisteen ja hyllynnän vaihtelu
	# (kaukana origosta float32 pyöristää maailman koordinaatit n. 2 mm:iin; character.gd laskee hyllynnän vanhemman avaruudessa).
	k.set_process(false)
	var sp0: float = d.anim.speed_scale
	d.anim.speed_scale = 0.0
	for i in 200:  # ison rinnan jousi (2,6 Hz, vaimennus 0,12) vaimenee 20 mm:stä alle 0,1 mm:n n. 2,7 s:ssa
		await tree.process_frame
	var pts := []
	var jig := []
	for i in 60:
		await tree.process_frame
		pts.append(T.anchor(0)[0])
		jig.append(d.jig_u.get("rinta", Vector3.ZERO))
	var dev := 0.0
	var jdev := 0.0
	for i in pts.size():
		dev = maxf(dev, ((pts[i] as Vector3) - (pts[0] as Vector3)).length() * float(d._scale) * 1000.0)
		jdev = maxf(jdev, ((jig[i] as Vector3) - (jig[0] as Vector3)).length() * float(d._scale) * 1000.0)
	d.anim.speed_scale = sp0
	k.set_process(true)
	print("TUPSU hyllyntä paikallaan: kiinnityspiste vaihtelee %.3f mm, hyllyntä %.3f mm 1 s:ssa (Titty Twister %s)" % [dev, jdev, d.global_position.round()])
	if dev > 0.5 or jdev > 0.5:
		print("TESTI VIKA kaarmetanssi: lappu ja tupsun juuri väreilevät paikallaan (%.2f / %.2f mm)" % [dev, jdev])


func report() -> void:
	for tila: int in hylly:
		var h: Array = hylly[tila]
		print("TUPSU hyllyntä tilassa %d (0 lepo, 1 propellit, 2 sama suunta): suurin siirto %.1f mm (sivu %.1f, pysty %.1f, etu-taka %.1f), radan kierto vasen %+.0f oikea %+.0f mm²" % [tila, h[0], h[1], h[2], h[3], h[4], h[5]])
	print("TUPSU peitto ruuduissa: %d ruutua riisumisesta, %d ilman yläosaa ja lappuja, kuvissa %d" % [frames, bare, shot_bare])
	if bare > 0 or shot_bare > 0:
		print("TESTI VIKA kaarmetanssi: nännit paljaana (%d ruutua, %d kuvaa)" % [bare, shot_bare])


## Videon kamera riisumisen vaiheiden mukaan (pehmeästi kohti vaiheen kuvakulmaa).
func video_cam(fc: Camera3D, k: Node, d: Node3D) -> void:
	var fwd := (d.global_basis * Vector3(0, 0, -1)).normalized()
	var rgt := (d.global_basis * Vector3(1, 0, 0)).normalized()
	var U := Vector3.UP
	var chest := d.global_position + U * 1.25
	var s: float = k.stripping()
	var eye: Vector3
	var at: Vector3
	if s < 0.0:
		eye = chest + fwd * 2.3 + U * 0.1
		at = chest - U * 0.05
	elif s < 2.6:
		var a := lerpf(0.0, 2.5, smoothstep(0.2, 1.4, s))  # kiertää selän taakse
		eye = chest + (fwd * cos(a) + rgt * sin(a)) * 1.9 + U * 0.1
		at = chest - U * 0.05
	elif s < 4.7:
		eye = chest + fwd * 2.5 + rgt * 0.3 + U * 0.35
		at = chest + U * 0.25
	elif s < 6.6:
		eye = d.global_position + fwd * 3.2 - rgt * 1.4 + U * 1.5
		at = d.global_position + fwd * 0.6 + U * 0.9
	else:
		var a2 := 0.7 * sin((s - 6.6) * 0.35)
		var dist := lerpf(1.5, 0.95, smoothstep(6.6, 10.0, s))
		eye = chest + (fwd * cos(a2) + rgt * sin(a2)) * dist + U * 0.02
		at = chest - U * 0.12
	if not _cam_ok:
		_eye = eye
		_look = at
		_cam_ok = true
	var f := 1.0 - exp(-d.get_process_delta_time() * 3.0)
	_eye = _eye.lerp(eye, f)
	_look = _look.lerp(at, f)
	fc.look_at_from_position(_eye, _look, U)
