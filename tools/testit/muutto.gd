extends Node
## Muuttopäivä (luku 6 "Oma kämppä", cutscene.gd muuttopaiva) Vaalan Gasthausin ovella (vaala.gd ovilista "gasthaus"):
## ajo Talbotilla (Masa mukana) ja taksilla (ei Masaa) sekä ohitettu ajo. Jokaisesta kohtauksesta kuva (yleiskuva,
## laatikot, nojatuoli, repliikki, otsikko, loppu), kantajien kädet suurennettuina laatikoilla ja tuolissa, kantajista
## kuuden kuvakulman koonti, läpimenot (Asento.solids), kämmenten rako kannettavaan ja kuvarajaus (toiminta palkkien
## välissä). Lopuksi: done kerran, busy pois, välianimaation solmut siivottu ja pelaaja liikkuu taas.
## Ajo: tools/testit/aja.sh scene muutto (main.gd testihaara; näytös 2 nostettu).

const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const MuuttoProps := preload("res://scripts/muutto_props.gd")
const KOHDAT := ["muutto_alku", "muutto_laatikot", "muutto_tuoli", "muutto_repliikki", "muutto_otsikko"]

var main
var vikoja := 0
var _done_n := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("MUUTTO OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_" + suffix + ".png")
	return "user://muutto_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> Image:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_path(suffix))
	print("kuva ", suffix)
	return img


## Suurennos kuvasta: neliö keskipisteen c ympäriltä (puolikas half px), kerroin k.
func _crop(img: Image, c: Vector2, half: int, k: int, suffix: String) -> void:
	var r := Rect2i(int(c.x) - half, int(c.y) - half, half * 2, half * 2).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if r.size.x < 8 or r.size.y < 8:
		_vika("suurennos %s kuvan ulkopuolella (%s)" % [suffix, c])
		return
	var sub := img.get_region(r)
	sub.resize(r.size.x * k, r.size.y * k, Image.INTERPOLATE_LANCZOS)
	sub.save_png(_path(suffix))
	print("kuva ", suffix)


func _laske(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _laske(ch)
	return c


## Välianimaation omat solmut (nimet muutto_props.gd ja cutscene.gd muuttopaiva) koko puussa.
func _jaanteet(n: Node) -> int:
	var c := 0
	var nm := String(n.name)
	if nm.begins_with("Muutto") or nm.begins_with("Nojatuoli") or nm.begins_with("Kattoteline"):
		c += 1
	for ch in n.get_children():
		c += _jaanteet(ch)
	return c


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.clock_min = 12.0 * 60.0
	main._test_mopo("vaala")
	var k := 0
	while not main._vaala_valmis() and k < 3000:
		await get_tree().process_frame
		k += 1
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala
	var at: Vector3 = vl.to_global(vl.door_pos("gasthaus"))
	var out := Vector3.ZERO
	for d in vl.doors:
		if d.id == "gasthaus":
			out = vl.global_basis * (d.out as Vector3)
	print("MUUTTO ovi gasthaus %s ulos %s" % [at, out])
	_ok(out.length() > 0.5, "Gasthausin ovi löytyi")
	# Pelaaja jalan oven edessä ja mopo pihalla, kuten pelissä ovelle tultaessa (mopomatka pysäytetään _act_begin:ssä).
	var mp: CharacterBody3D = main.mopo_trip.mopo
	var side := out.cross(Vector3.UP).normalized()
	mp.global_position = at + out * 8.0 + side * 5.0 + Vector3(0, 0.5, 0)
	await _frames(10)
	main._mopo_dismount()
	main.walker_out.global_position = at + Vector3(0, 0.3, 0)
	await _frames(30)
	await _ajo("talbot", at, out, true, KOHDAT)
	await _ajo("taksi", at, out, false, KOHDAT)
	await _ajo("ohitus", at, out, false, ["muutto_laatikot"], true)
	print("MUUTTO valmis, vikoja %d" % vikoja)


func _ajo(nimi: String, at: Vector3, out: Vector3, talbot: bool, kohdat: Array, ohita := false) -> void:
	var cs: Node3D = main.cutscene
	var ennen := _laske(cs)
	_done_n = 0
	main._act_begin()
	cs.hide_nodes = [main.mopo_trip.mopo, main.walker_out]
	for kk: String in kohdat:
		cs.test_pysayta[kk] = true
	var cast := {"pelaaja": Looks.player(), "santtu": preload("res://scripts/mokki.gd").SANTTU_LOOK,
		"masa": preload("res://scripts/rikos/amikset.gd").LOOKS.masa if talbot else {}, "talbot": talbot, "kamppa": "gasthaus"}
	var t0 := Time.get_ticks_msec()
	var pito := 0  # testikohtien kuvaukseen kulunut aika (ms): välianimaatio odottaa sen ajan
	var suunniteltu := 0.0
	cs.muuttopaiva(at, out, cast, func() -> void:
		_done_n += 1
		cs.hide_nodes = []
		main._act_end())
	for kk: String in kohdat:
		var f := 0
		while cs.test_odottaa != kk and f < 4000 and _done_n == 0:
			await get_tree().process_frame
			f += 1
		if cs.test_odottaa != kk:
			_vika("%s: testikohta %s ei tullut" % [nimi, kk])
			cs.test_pysayta.erase(kk)
			continue
		var tp := Time.get_ticks_msec()
		await _frames(4)
		if ohita:
			cs._muutto_ohi = true
		else:
			await _kuvaa(nimi, kk)
		suunniteltu = float(cs.muutto_cast.get("kesto", suunniteltu))
		cs.test_pysayta.erase(kk)
		pito += Time.get_ticks_msec() - tp
	var f2 := 0
	while (cs.busy or _done_n == 0) and f2 < 1500:
		await get_tree().process_frame
		f2 += 1
	var kesto := (Time.get_ticks_msec() - t0) / 1000.0
	var netto := kesto - pito / 1000.0
	print("MUUTTO %s kesto %.1f s, ilman testikohtien kuvausta %.1f s (suunniteltu %.1f s ilman laskentaa mustassa)"
		% [nimi, kesto, netto, suunniteltu])
	if not ohita:
		_ok(netto >= 24.0 and netto <= 42.0, "%s: pituus noin 25-40 s (%.1f s)" % [nimi, netto])
	await _frames(90)  # häivytys valmis ja queue_free tehty
	_ok(_done_n == 1, "%s: done kutsuttu kerran (%d)" % [nimi, _done_n])
	_ok(not cs.busy, "%s: cutscene.busy pois" % nimi)
	var jalkeen := _laske(cs)
	_ok(jalkeen == ennen, "%s: välianimaation solmut siivottu (%d -> %d)" % [nimi, ennen, jalkeen])
	var jaa := _jaanteet(get_tree().root)
	_ok(jaa == 0, "%s: ei jäänteitä puussa (%d)" % [nimi, jaa])
	_ok(cs.muutto_cast.is_empty(), "%s: muutto_cast tyhjennetty" % nimi)
	_ok(cs.test_odottaa == "", "%s: ei odottavaa testikohtaa" % nimi)
	if not ohita:
		await _snap(nimi + "_loppu")
	var w: CharacterBody3D = main.walker_out
	_ok(w.visible and w.controls_enabled, "%s: pelaaja näkyvissä ja ohjattavissa" % nimi)
	var p0 := w.global_position
	Input.action_press("forward")
	await _frames(50)
	Input.action_release("forward")
	await _frames(10)
	var siirto := Vector2(w.global_position.x - p0.x, w.global_position.z - p0.z).length()
	_ok(siirto > 0.4, "%s: pelaaja liikkuu välianimaation jälkeen (%.2f m)" % [nimi, siirto])
	w.global_position = at + Vector3(0, 0.3, 0)
	await _frames(10)


## Testikohdan kuvat ja mittaukset: koko ruutu, kuvarajaus, kantajien kädet suurennettuina, läpimenot, kämmenten rako
## ja kantajista kuuden kuvakulman koonti.
func _kuvaa(nimi: String, kohta: String) -> void:
	var cs: Node3D = main.cutscene
	var mc: Dictionary = cs.muutto_cast
	var cam: Camera3D = cs._cam
	var lyhyt := kohta.trim_prefix("muutto_")
	var img := await _snap("%s_%s" % [nimi, lyhyt])
	print("MUUTTO %s %s kuvakulmat %s seinä %.2f m" % [nimi, lyhyt, str(mc.get("kuvat", {})), float(mc.get("seina", 0.0))])
	if lyhyt == "tuoli":
		var o: Dictionary = mc.get("tuoli_ote", {})
		print("MUUTTO %s tuolin ote: nosto %.2f m, tuoli %.2f m Santun edessä, Masa %.2f m tuolin edessä, ote selkänojassa %.2f m, ylettyy %s"
			% [nimi, float(o.get("lift", 0.0)), -float(o.get("zc", 0.0)), -float(o.get("zm", 0.0)), float(o.get("yk", 0.0)), str(o.get("ylettyy"))])
		_ok(bool(o.get("ylettyy", false)), "%s tuoli: kantajien kädet ylettyvät otteeseen" % nimi)
	# Toiminta palkkien välissä (kamera rajattu laskemalla).
	var vp := get_viewport().get_visible_rect().size
	var ulkona := []
	var toiminta := _toiminta(mc, lyhyt)
	for p: Vector3 in toiminta:
		var s := cam.unproject_position(p)
		if cam.is_position_behind(p) or s.x < 0.0 or s.x > vp.x or s.y < vp.y * 0.11 or s.y > vp.y * 0.89:
			ulkona.append(s.round())
	_ok(ulkona.is_empty(), "%s %s: toiminta kuvassa (%d/%d pistettä palkkien välissä, ulkona %s)" % [nimi, lyhyt,
		toiminta.size() - ulkona.size(), toiminta.size(), str(ulkona)])
	if lyhyt == "otsikko":
		# Otsikkonauha (0,36-0,56 ruudun korkeudesta) ja alaotsikko (teksti n. 0,77-0,83) eivät peitä porukkaa.
		var peitossa := []
		for ch: Node3D in [mc.get("hero"), mc.get("santtu"), mc.get("masa")]:
			if ch != null and ch.is_visible_in_tree():
				var yp := cam.unproject_position(ch.to_global(ch.bone_position("Head")) + Vector3.UP * 0.12).y / vp.y
				var ya := cam.unproject_position(ch.global_position).y / vp.y
				print("MUUTTO %s otsikko: %s päälaki %.3f, jalat %.3f (ruudun korkeudesta)" % [nimi, ch.name, yp, ya])
				if yp < 0.56 or ya > 0.77:
					peitossa.append(String(ch.name))
		_ok(peitossa.is_empty(), "%s otsikko: porukka otsikkonauhan ja alaotsikon välissä (peitossa %s)" % [nimi, str(peitossa)])
	# Läpimenot kaikille näkyville hahmoille.
	for ch: Node3D in [mc.get("hero"), mc.get("santtu"), mc.get("masa")]:
		if ch != null and ch.is_visible_in_tree():
			Asento.solids(ch, ch.get_parent(), 2.0)
	if lyhyt != "laatikot" and lyhyt != "tuoli":
		return
	# Kantajat: kädet suurennettuina, kämmenten rako ja kuvakulmat.
	var kantajat := []
	if lyhyt == "laatikot":
		for ch: Node3D in [mc.get("hero"), mc.get("masa")]:
			if ch != null and (mc.kannettavat as Dictionary).has(ch.name):
				kantajat.append(ch)
	else:
		for ch: Node3D in [mc.get("santtu"), mc.get("masa")]:
			if ch != null:
				kantajat.append(ch)
	for ch: Node3D in kantajat:
		var hr: Vector3 = ch.to_global(ch.bone_position("hand_r"))
		var hl: Vector3 = ch.to_global(ch.bone_position("hand_l"))
		var c := (cam.unproject_position(hr) + cam.unproject_position(hl)) * 0.5
		var m := (hr + hl) * 0.5
		var px_m := cam.unproject_position(m).distance_to(cam.unproject_position(m + cam.global_basis.x * 0.5)) * 2.0
		var half := clampi(int(px_m * 0.42), 50, 240)
		_crop(img, c, half, maxi(2, 480 / (half * 2) + 1), "%s_%s_kadet_%s" % [nimi, lyhyt, String(ch.name).to_lower()])
		for lr: String in ["_r", "_l"]:
			_rako(nimi, ch, lr, mc, lyhyt)
			_kammen_suunta(nimi, ch, lr, mc, lyhyt)
	# Lähikuvat käsistä kuudesta suunnasta (kamera kantajan käsien keskellä, n. 1,1 m päässä); vasta suurennosten
	# jälkeen, koska koonti liikuttaa kameraa.
	for ch: Node3D in kantajat:
		var m := (ch.to_global(ch.bone_position("hand_r")) + ch.to_global(ch.bone_position("hand_l"))) * 0.5
		await Asento.views(cam, _path("x").get_base_dir(), "kuva_%s_%s_kadet_lahi_%s" % [nimi, lyhyt, String(ch.name).to_lower()],
			m, 0.7, -ch.global_basis.z, false)
	var keski := Vector3.ZERO
	for ch: Node3D in kantajat:
		keski += ch.global_position
	keski /= float(kantajat.size())
	var eteen: Vector3 = -(kantajat[0] as Node3D).global_basis.z
	var koko := 1.8 if kantajat.size() == 1 else 2.6
	await Asento.views(cam, _path("x").get_base_dir(), "kuva_%s_%s_kulmat" % [nimi, lyhyt], keski + Vector3.UP * 0.9, koko, eteen, false)


## Kohtauksen toiminnan pisteet (maailmassa) kuvarajauksen tarkistukseen.
func _toiminta(mc: Dictionary, lyhyt: String) -> Array:
	var pts := []
	var hahmo := func(ch: Node3D) -> void:
		if ch != null and ch.is_visible_in_tree():
			pts.append(ch.global_position)
			pts.append(ch.to_global(ch.bone_position("Head")) + Vector3.UP * 0.12)
	match lyhyt:
		"alku", "otsikko":
			for ch: Node3D in [mc.get("hero"), mc.get("santtu"), mc.get("masa")]:
				hahmo.call(ch)
		"laatikot":
			for ch: Node3D in [mc.get("hero"), mc.get("masa")]:
				hahmo.call(ch)
			for nm: String in mc.kannettavat:
				var e: Array = mc.kannettavat[nm]
				var n: Node3D = e[0]
				var sz: Vector3 = e[1]
				if n.is_visible_in_tree():
					for i in 8:
						pts.append(n.to_global(Vector3((0.5 if i & 1 else -0.5) * sz.x, sz.y if i & 2 else 0.0, (0.5 if i & 4 else -0.5) * sz.z)))
		"tuoli":
			for ch: Node3D in [mc.get("santtu"), mc.get("masa")]:
				hahmo.call(ch)
			var t: Node3D = mc.get("tuoli")
			if t != null:
				for i in 8:
					pts.append(t.to_global(Vector3(0.38 if i & 1 else -0.38, MuuttoProps.tuoli_korkeus() if i & 2 else 0.0, 0.47 if i & 4 else -0.4)))
		"repliikki":  # puolilähikuva: pää ja lantio kuvassa, jalat rajautuvat pois
			var h: Node3D = mc.get("hero")
			pts.append(h.to_global(h.bone_position("Head")) + Vector3.UP * 0.12)
			pts.append(h.to_global(h.bone_position("pelvis")))
	return pts


## Kämmenen suunta: käden luun nykyasennosta (luuston omat akselit, cutscene._muutto_kasi_akselit) kämmenen normaali
## hahmon avaruudessa verrattuna tavoitteeseen: laatikon ja selkänojan kylki (kämmen sisäänpäin, -X oikealla kädellä),
## Masan ote käsinojan alta (kämmen ylös). Otteen kallistus (MUUTTO_SORMET_IRTI) mahtuu rajaan.
func _kammen_suunta(nimi: String, ch: Node3D, lr: String, mc: Dictionary, lyhyt: String) -> void:
	var cs: Node3D = main.cutscene
	var ax: Array = cs._muutto_kasi_akselit(ch, lr)
	if ax.is_empty():
		print("MUUTTO kämmenen suunta %s %s%s: ei käden akseleita" % [nimi, ch.name, lr])
		return
	var sk: Skeleton3D = ch.skeleton
	var gp := sk.get_bone_global_pose(sk.find_bone("hand" + lr))
	var bc: Basis = ch.global_basis.orthonormalized().inverse() * (sk.global_basis * gp.basis).orthonormalized()
	var n_act: Vector3 = bc * (ax[1] as Vector3)
	var s := 1.0 if lr == "_r" else -1.0
	var want := Vector3.UP if lyhyt == "tuoli" and ch == mc.get("masa") else Vector3(-s, 0, 0)
	var kulma := rad_to_deg(n_act.angle_to(want))
	print("MUUTTO kämmenen suunta %s %s %s%s: luun akselit sormet %s kämmen %s, kämmen %.0f° tavoitteesta %s" % [nimi, lyhyt,
		ch.name, lr, str((ax[0] as Vector3).snapped(Vector3.ONE * 0.01)), str((ax[1] as Vector3).snapped(Vector3.ONE * 0.01)), kulma, str(want)])
	_ok(kulma < 25.0, "%s %s: %s%s kämmen kannettavaa kohti (%.0f°)" % [nimi, lyhyt, ch.name, lr, kulma])


## Kämmenen rako kannettavaan (paistettu verkko): laatikossa käden pisteiden etäisyys X-kyljestä (kyljen kohdalla),
## tuolissa käsinojan alapinnasta (käsinojan kohdalla). Negatiivinen = sisällä.
func _rako(nimi: String, ch: Node3D, lr: String, mc: Dictionary, lyhyt: String) -> void:
	var skel: Skeleton3D = ch.skeleton
	var bones := []
	for i in skel.get_bone_count():
		var bn := skel.get_bone_name(i)
		if bn.ends_with(lr) and (bn.begins_with("hand") or bn.contains("index") or bn.contains("middle") or bn.contains("ring")
				or bn.contains("pinky") or bn.contains("thumb")):
			bones.append(bn)
	var s := 1.0 if lr == "_r" else -1.0
	var lahin := INF
	var n := 0
	if lyhyt == "laatikot":
		var e: Array = mc.kannettavat[ch.name]
		var box: Node3D = e[0]
		var sz: Vector3 = e[1]
		for p in Pose.limb_points(ch, box, bones):
			if absf(p.z) < sz.z * 0.5 and p.y > 0.0 and p.y < sz.y and absf(p.x) < sz.x * 0.5 + 0.06:
				lahin = minf(lahin, s * p.x - sz.x * 0.5)
				n += 1
	elif ch == mc.get("santtu"):
		# Santtu: kämmenet selkänojan kyljillä. Pisteet selkänojan levyn avaruuteen (nivel alareunan etureunassa,
		# kallistus X-akselin ympäri, muutto_props.gd), rako = |x| - levyn puolileveys kyljen kohdalla.
		var t: Node3D = mc.tuoli
		var kb := Basis(Vector3.RIGHT, deg_to_rad(MuuttoProps.TUOLI_SELKA_KALLISTUS)).inverse()
		var nivel := Vector3(0, MuuttoProps.TUOLI_ISTUIN_Y, MuuttoProps.TUOLI_SELKA_Z)
		for p in Pose.limb_points(ch, t, bones):
			var q: Vector3 = kb * (p - nivel)
			if q.x * s > 0.0 and q.y > 0.01 and q.y < MuuttoProps.TUOLI_SELKA_KORKEUS - 0.01 and q.z > 0.0 \
					and q.z < MuuttoProps.TUOLI_SELKA_PAKSUUS and absf(q.x) < MuuttoProps.TUOLI_SELKA_PUOLI + 0.06:
				lahin = minf(lahin, absf(q.x) - MuuttoProps.TUOLI_SELKA_PUOLI)
				n += 1
	else:
		var t: Node3D = mc.tuoli
		var x0 := MuuttoProps.TUOLI_KASINOJA_X
		var hw := MuuttoProps.TUOLI_KASINOJA_W * 0.5
		var ala := MuuttoProps.TUOLI_KASINOJA_Y - MuuttoProps.TUOLI_KASINOJA_T
		# Tuolin avaruudessa Masan (kasvot tuoliin) oikea käsi on tuolin -X-käsinojalla.
		var tx := -s * x0
		for p in Pose.limb_points(ch, t, bones):
			if absf(p.x - tx) < hw and p.z > MuuttoProps.TUOLI_KASINOJA_Z0 and p.z < MuuttoProps.TUOLI_KASINOJA_Z1 and p.y < ala + 0.06:
				lahin = minf(lahin, ala - p.y)
				n += 1
	if n == 0:
		print("MUUTTO kämmen %s %s%s: ei pisteitä kannettavan kohdalla" % [nimi, ch.name, lr])
		return
	print("MUUTTO kämmen %s %s %s%s: lähin %.3f m (%d pistettä kannettavan kohdalla)" % [nimi, lyhyt, ch.name, lr, lahin, n])
	if lahin < -0.012:
		_vika("%s %s: %s%s käsi kannettavan sisällä %.3f m" % [nimi, lyhyt, ch.name, lr, lahin])
	elif lahin > 0.03:
		_vika("%s %s: %s%s käsi irti kannettavasta %.3f m" % [nimi, lyhyt, ch.name, lr, lahin])
