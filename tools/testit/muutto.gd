extends Node
## Muuttopäivä (luku 6 "Oma kämppä", cutscene.gd muuttopaiva) Vaalassa kolmen kämpän ovella: Gasthausin ovi (vaala.gd
## ovilista "gasthaus") Talbotilla (Masa mukana) ja taksilla (ei Masaa), Kiertotie 3:n sivuovi (house_doors, id -101578,
## kuten luvun 6 ovi "kamppa_kiertotie") Talbotilla ja aseman yläkerran päätyovi (station_build.gd, z = D/4, kuten ovi
## "kamppa_asema") taksilla, sekä kaksi ohitettua ajoa oikeilla näppäimillä (Esc laatikoiden kohdalla, interact heti
## alussa). Jokaisesta kohtauksesta kuva (yleiskuva, laatikot, nojatuoli, repliikki, otsikko, loppu) ja tarkistukset:
## toiminta palkkien välissä ja näkyvissä (ei talon tai katon takana), kulkuneuvot ja katon tuoli kokonaan kuvassa tai
## kokonaan poissa (otsikossa kuvassa), ei lähiseinää kuvassa, otsikko ja alaotsikko, läpimenot (Asento.solids), nivelrajat (NIVEL_LOKI: NIVELRAJA = vika),
## kämmenten rako ja suunta, sormet kannettavan pinnassa (ei läpi, ei harallaan ilmassa) ja Santun kasvot tuolin
## selkänojasta. Gasthausin ajoista myös kantajien kädet ja kantajat kuudesta suunnasta (kameran lähitaso kohteen eteen,
## seinä ei peitä). Lopuksi: done kerran, busy pois, välianimaation solmut siivottu, kamera ja piilotetut solmut
## palautettu ja pelaaja liikkuu taas.
## Ajo: tools/testit/aja.sh scene muutto (main.gd testihaara; näytös 2 nostettu). Kehitys: MUUTTO_VAIN=kiertotie,asema
## ajaa vain nimetyt ajot (talbot, taksi, ohitus, ohitus_alku, kiertotie, asema).

const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const MuuttoProps := preload("res://scripts/muutto_props.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const KOHDAT := ["muutto_alku", "muutto_laatikot", "muutto_tuoli", "muutto_repliikki", "muutto_otsikko"]
const ALA := {"kiertotie": "Kiertotie 3", "gasthaus": "Gasthaus Vaala", "asema": "Aseman yläkerta"}
const SORMET := ["index", "middle", "ring", "pinky"]
const ETUALA_RAJA := 0.12  # lähiseinää enintään tämä osuus kuva-alasta (cutscene MUUTTO_ETUALA_MAX 0,1 + kameran ajo)
const PIILO_RAJA := 0.15  # toiminnan pisteistä enintään tämä osuus talon, katon tai kyltin takana (jalat voivat jäädä kynnyksen taa)

var main
var vikoja := 0
var _done_n := 0
var _ids := {}  # ajon hahmojen instance id -> nimi (nivelrajojen loki)
var _headless := DisplayServer.get_name() == "headless"
var _peli := 0.0  # välianimaation kello: ruudun aika enintään 0,1 s kuten cutscene.gd _muutto_ajo
var _ruutuja := 0


func _process(delta: float) -> void:
	_peli += minf(delta / maxf(Engine.time_scale, 0.001), 0.1)
	_ruutuja += 1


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
	Nivelet.loki = true  # NIVELRAJA-rivit: jokainen rajaus on vika asennon koodissa (docs/nivelet.md)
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
	await _paikalle(at, out)
	main._mopo_dismount()
	await _paikalle(at, out)
	await _ajo("talbot", at, out, true, KOHDAT, "gasthaus")
	await _ajo("taksi", at, out, false, KOHDAT, "gasthaus")
	await _ajo("ohitus", at, out, false, ["muutto_laatikot"], "gasthaus", "ui_cancel")
	await _ajo("ohitus_alku", at, out, true, ["muutto_alku"], "gasthaus", "interact")
	# Luvun 6 muut kämpät: ovet kuten main.gd:n luvun 6 ovilistassa (vaala.gd kamppa_kiertotie ja kamppa_asema).
	# hide_nodes jätetään tyhjäksi kuten main.gd _kamppa_muutto: välianimaatio piilottaa mopon ja pelaajan itse.
	var kt := _kiertotie_ovi(vl)
	if kt.is_empty():
		print("MUUTTO Kiertotie 3: ovea ei löytynyt (ei 1:1-dataa), ei tarkistettu")
	else:
		print("MUUTTO ovi kiertotie %s ulos %s" % [kt[0], kt[1]])
		await _paikalle(kt[0], kt[1])
		await _ajo("kiertotie", kt[0], kt[1], true, KOHDAT, "kiertotie", "", false, false)
	var asema := _asema_ovi(vl)
	if asema.is_empty():
		print("MUUTTO aseman yläkerta: asemaa ei löytynyt, ei tarkistettu")
	else:
		print("MUUTTO ovi asema %s ulos %s" % [asema[0], asema[1]])
		await _paikalle(asema[0], asema[1])
		await _ajo("asema", asema[0], asema[1], false, KOHDAT, "asema", "", false, false)
	print("MUUTTO valmis, vikoja %d" % vikoja)


## Mopo pihalle ja pelaaja jalan oven eteen.
func _paikalle(at: Vector3, out: Vector3) -> void:
	var mp: CharacterBody3D = main.mopo_trip.mopo
	var side := out.cross(Vector3.UP).normalized()
	mp.global_position = at + out * 8.0 + side * 5.0 + Vector3(0, 0.5, 0)
	await _frames(10)
	main.walker_out.global_position = at + Vector3(0, 0.3, 0)
	await _frames(30)


## Kiertotie 3:n sivuasunnon ovi (vaala.gd house_doors id -101578, 1,6 m oven edestä kuten "kamppa_kiertotie"):
## [paikka, ulos] maailmassa tai tyhjä.
func _kiertotie_ovi(vl: Node3D) -> Array:
	for hd: Dictionary in vl.house_doors:
		if int(hd.get("id", 0)) == -101578:
			return [vl.to_global((hd.pos as Vector3) + (hd.out as Vector3) * 1.6), vl.global_basis * (hd.out as Vector3)]
	return []


## Aseman yläkerran päätyovi (+X-pääty, z = D/4, 1,6 m oven edestä) kuten vaala.gd:n "kamppa_asema": aseman runko
## lasketaan samoin kuin _build_station:ssa. [paikka, ulos] maailmassa tai tyhjä.
func _asema_ovi(vl: Node3D) -> Array:
	var st: Variant = (vl.data as Dictionary).get("keskusta", {}).get("asema")
	if st == null:
		return []
	var pts := PackedVector2Array()
	for q: Array in st.pts:
		pts.append(Vector2(q[0], q[1]))
	var obb: Dictionary = vl._obb(pts)
	var c: Vector2 = obb.center
	var along := Vector2(st.along[0], st.along[1])
	var pp := PackedVector2Array()
	for q: Array in st.platform:
		pp.append(Vector2(q[0], q[1]))
	var plat_c: Vector2 = (vl._obb(pp) as Dictionary).center
	var back := -Vector2(st.out[0], st.out[1]).normalized() if (st as Dictionary).has("out") else (plat_c - c).normalized()
	var pitka := absf((obb.ax as Vector2).dot(along)) > 0.7
	var L: float = (obb.size as Vector2).x if pitka else (obb.size as Vector2).y
	var D: float = (obb.size as Vector2).y if pitka else (obb.size as Vector2).x
	var base := INF
	for q in pts:
		base = minf(base, float(vl.h(q.x, q.y)))
	var root := Transform3D(Basis.looking_at(Vector3(back.x, 0, back.y), Vector3.UP), Vector3(c.x, base, c.y))
	var kp: Vector3 = root * Vector3(L / 2.0 + 1.6, 0, D / 4.0)
	return [vl.to_global(Vector3(kp.x, float(vl.h(kp.x, kp.z)), kp.z)), vl.global_basis * root.basis.x.normalized()]


## Yksi muuttopäivä: kohdat = testikohdat, joissa kuvataan (tai ohitetaan); ohita = näppäin (toiminto), jolla ohitetaan
## ensimmäisessä kohdassa; kulmat = kantajien kädet ja kuuden kuvakulman koonnit; piilota = hide_nodes (muuten
## välianimaatio piilottaa itse, kuten main.gd _kamppa_muutto).
func _ajo(nimi: String, at: Vector3, out: Vector3, talbot: bool, kohdat: Array, kamppa: String, ohita := "", kulmat := true,
		piilota := true) -> void:
	var vain := OS.get_environment("MUUTTO_VAIN")
	if vain != "" and not (nimi in vain.split(",")):
		print("MUUTTO %s ohitettu (MUUTTO_VAIN=%s)" % [nimi, vain])
		return
	var cs: Node3D = main.cutscene
	var ennen := _laske(cs)
	_done_n = 0
	_ids = {}
	main._act_begin()
	cs.hide_nodes = [main.mopo_trip.mopo, main.walker_out] if piilota else []
	var mopo_nakyi: bool = main.mopo_trip.mopo.visible
	for kk: String in kohdat:
		cs.test_pysayta[kk] = true
	var cast := {"pelaaja": Looks.player(), "santtu": preload("res://scripts/mokki.gd").SANTTU_LOOK,
		"masa": preload("res://scripts/rikos/amikset.gd").LOOKS.masa if talbot else {}, "talbot": talbot, "kamppa": kamppa}
	var t0 := Time.get_ticks_msec()
	var peli0 := _peli
	var r0 := _ruutuja
	var pito_peli := 0.0  # sama välianimaation kellossa
	var pito := 0  # testikohtien kuvaukseen kulunut aika (ms): välianimaatio odottaa sen ajan
	var suunniteltu := 0.0
	var ohitettu := 0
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
		var mc: Dictionary = cs.muutto_cast
		for ch: Variant in [mc.get("hero"), mc.get("santtu"), mc.get("masa")]:
			if ch != null:
				_ids[(ch as Node3D).get_instance_id()] = String((ch as Node3D).name)
		if kk == kohdat[0]:
			_ok(is_instance_valid(cs._muutto_ohje) and (cs._muutto_ohje as Control).is_visible_in_tree(),
				"%s: ohitusvihje näkyvissä" % nimi)
			if not piilota:
				_ok(not main.walker_out.visible and not main.mopo_trip.mopo.visible,
					"%s: pelaaja ja mopo piilotettu ilman hide_nodes:ia" % nimi)
			if talbot:
				_ok(mc.get("maali") is Material, "%s: Talbotin korin materiaali (amikset tai pohjamaali)" % nimi)
		var pp := _peli
		if ohita != "":
			cs.test_pysayta.erase(kk)
			pito += Time.get_ticks_msec() - tp
			pito_peli += _peli - pp
			Input.action_press(ohita)  # oikea syöte: _muutto_ohitus lukee näppäimen tilan
			await _frames(3)
			Input.action_release(ohita)
			ohitettu = Time.get_ticks_msec()
			break
		await _kuvaa(nimi, kk, kamppa, kulmat)
		suunniteltu = float(cs.muutto_cast.get("kesto", suunniteltu))
		cs.test_pysayta.erase(kk)
		pito += Time.get_ticks_msec() - tp
		pito_peli += _peli - pp
	var f2 := 0
	while (cs.busy or _done_n == 0) and f2 < 1500:
		await get_tree().process_frame
		f2 += 1
	var kesto := (Time.get_ticks_msec() - t0) / 1000.0
	var netto := kesto - pito / 1000.0
	print("MUUTTO %s kesto %.1f s, ilman testikohtien kuvausta %.1f s (suunniteltu %.1f s ilman laskentaa mustassa)"
		% [nimi, kesto, netto, suunniteltu])
	# Hidas (ohjelmallinen) renderöinti: yli 0,1 s ruudut venyttävät välianimaation seinäkelloa (_muutto_ajo rajaa
	# ruudun ajan), joten pituus mitataan silloin välianimaation kellosta.
	var ruutu := kesto / maxi(_ruutuja - r0, 1)
	if ruutu > 0.1:
		netto = _peli - peli0 - pito_peli
		print("MUUTTO %s hidas renderöinti (%.2f s/ruutu): pituus välianimaation kellosta %.1f s" % [nimi, ruutu, netto])
	if ohita == "":
		_ok(netto >= 25.0 and netto <= 40.0, "%s: pituus 25-40 s (%.1f s)" % [nimi, netto])
	else:
		var loppuun := (Time.get_ticks_msec() - ohitettu) / 1000.0
		_ok(_done_n == 1 and loppuun < 3.0, "%s: ohitus (%s) päättää välianimaation heti (%.1f s)" % [nimi, ohita, loppuun])
	await _frames(90)  # häivytys valmis ja queue_free tehty
	_ok(_done_n == 1, "%s: done kutsuttu kerran (%d)" % [nimi, _done_n])
	_ok(not cs.busy, "%s: cutscene.busy pois" % nimi)
	var jalkeen := _laske(cs)
	_ok(jalkeen == ennen, "%s: välianimaation solmut siivottu (%d -> %d)" % [nimi, ennen, jalkeen])
	var jaa := _jaanteet(get_tree().root)
	_ok(jaa == 0, "%s: ei jäänteitä puussa (%d)" % [nimi, jaa])
	_ok(cs.muutto_cast.is_empty(), "%s: muutto_cast tyhjennetty" % nimi)
	_ok(cs.test_odottaa == "", "%s: ei odottavaa testikohtaa" % nimi)
	_ok(is_equal_approx((cs._cam as Camera3D).fov, 50.0), "%s: kameran fov palautettu (%.0f)" % [nimi, (cs._cam as Camera3D).fov])
	_ok(cs._muutto_ohje == null, "%s: ohitusvihje poistettu" % nimi)
	_ok(main.mopo_trip.mopo.visible == mopo_nakyi, "%s: mopon näkyvyys palautettu" % nimi)
	var rajat := []
	for key: String in Nivelet._logged:
		var id := int(key.get_slice("|", 0))
		if _ids.has(id):
			rajat.append("%s %s" % [_ids[id], key.substr(key.find("|") + 1)])
	_ok(rajat.is_empty(), "%s: nivelet liikeradoissa (NIVELRAJA %s)" % [nimi, str(rajat)])
	if ohita == "":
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


## Testikohdan kuvat ja mittaukset: koko ruutu, kuvarajaus (toiminta, kulkuneuvot, lähiseinä), otsikko, läpimenot,
## kantajien kädet (suurennos, rako, suunta, sormet) ja Gasthausin ajoissa kuuden kuvakulman koonnit.
func _kuvaa(nimi: String, kohta: String, kamppa: String, kulmat: bool) -> void:
	var cs: Node3D = main.cutscene
	var mc: Dictionary = cs.muutto_cast
	var cam: Camera3D = cs._cam
	var lyhyt := kohta.trim_prefix("muutto_")
	var img := await _snap("%s_%s" % [nimi, lyhyt])
	var kv: Dictionary = (mc.get("kuvat", {}) as Dictionary).get(lyhyt, {})
	print("MUUTTO %s %s kuvakulma %s seinä %.2f m" % [nimi, lyhyt, str(kv), float(mc.get("seina", 0.0))])
	if lyhyt == "tuoli":
		var o: Dictionary = mc.get("tuoli_ote", {})
		var leuka_vara := float(o.get("leuka", 0.0)) - float(o.get("yla", 0.0)) - float(o.get("lift", 0.0))
		print("MUUTTO %s tuolin ote: nosto %.2f m, kallistus %.0f°, tuoli %.2f m Santun edessä, Masa %.2f m Santun edessä, ote selkänojassa %.2f m, selkänojan yläreuna %.2f m leuan alla, kurotus %s (kauimmasta olkapäästä askelsyklissä, olkapään liike %s m), ylettyy %s"
			% [nimi, float(o.get("lift", 0.0)), rad_to_deg(float(o.get("kallistus", 0.0))), -float(o.get("zc", 0.0)), -float(o.get("zm", 0.0)),
			float(o.get("yk", 0.0)), leuka_vara, str(o.get("suhde")), str(o.get("olka_heilunta")), str(o.get("ylettyy"))])
		_ok(bool(o.get("ylettyy", false)), "%s tuoli: kantajien kädet ylettyvät otteeseen" % nimi)
		_ok(leuka_vara >= 0.115, "%s tuoli: selkänojan yläreuna vähintään 0,12 m Santun leuan alla (%.3f m)" % [nimi, leuka_vara])
		_kasvot(nimi, mc)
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
	# Kulkuneuvot ja katon tuoli: laatikoissa katon tuoli ja tuolikuvassa mopo kokonaan kuvassa tai kokonaan poissa
	# (ei puolikasta palkin tai reunan takana), otsikossa auto ja mopo kokonaan kuvassa; muut tiedoksi.
	var auto: Node3D = mc.get("auto")
	var kohteet := {"auto": auto, "mopo": mc.get("mopo")}
	if auto != null and _katto_tuoli(auto) != null:
		kohteet["katon tuoli"] = _katto_tuoli(auto)
	var tilat := {}
	for kn: String in kohteet:
		var n: Node3D = kohteet[kn]
		if n != null and n.is_visible_in_tree():
			tilat[kn] = _rajaus(cam, n)
	print("MUUTTO %s %s rajaus: %s" % [nimi, lyhyt, str(tilat)])
	var ehjat: Array = {"laatikot": ["katon tuoli"], "tuoli": ["mopo"]}.get(lyhyt, [])
	for kn: String in ehjat:
		if tilat.has(kn):
			_ok(tilat[kn] != "osin", "%s %s: %s kokonaan kuvassa tai poissa (%s)" % [nimi, lyhyt, kn, tilat[kn]])
	if lyhyt == "otsikko":
		for kn: String in ["auto", "mopo"]:
			_ok(tilat.get(kn, "") == "kuvassa", "%s otsikko: %s kokonaan kuvassa (%s)" % [nimi, kn, tilat.get(kn, "?")])
	# Lähiseinä, lista tai kyltti ei täytä kuvaa (sama mittari kuin kuvakulman valinnassa: törmäyskappaleet ja näkyvät
	# verkot, myös kyltit ilman törmäystä).
	var katse := cam.global_position - cam.global_basis.z * 5.0
	var verkot: Array = cs._muutto_verkot(cam.global_position, 30.0)
	var et: float = cs._muutto_etuala(cam.global_position, katse, toiminta, verkot)
	_ok(et <= ETUALA_RAJA, "%s %s: lähiseinää %.0f %% kuvasta (raja %.0f %%, keskellä lähin verkko %s)" % [nimi, lyhyt,
		et * 100.0, ETUALA_RAJA * 100.0, cs._muutto_lahin_verkko(cam.global_position, katse, verkot)])
	# Toiminta näkyy: talo, katto, aita tai kyltti ei ole kameran ja toiminnan välissä (sama mittari kuin valinnassa).
	var piilo: float = cs._muutto_piilossa(cam.global_position, toiminta, verkot)
	_ok(piilo <= PIILO_RAJA, "%s %s: toiminta näkyy, kiinteä kappale ei piilota (%.0f %% pisteistä piilossa)" % [nimi, lyhyt,
		piilo * 100.0])
	if not kv.is_empty():
		_ok(not bool(kv.get("peitto", false)), "%s %s: este ei peitä toimintaa (kuvakulman valinta)" % [nimi, lyhyt])
	if lyhyt == "otsikko":
		_ok(cs._title.text == "OMA KÄMPPÄ" and cs._sub.text == ALA.get(kamppa, "?"),
			"%s otsikko: \"%s\" / \"%s\"" % [nimi, cs._title.text, cs._sub.text])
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
	# Läpimenot kaikille näkyville hahmoille (talon seinät, ikkunat, kynnyslaatta, kulkuneuvot, kannettavat, toiset hahmot).
	for ch: Node3D in [mc.get("hero"), mc.get("santtu"), mc.get("masa")]:
		if ch != null and ch.is_visible_in_tree():
			var lapi := Asento.solids(ch, ch.get_parent(), 2.0)
			_ok(lapi == 0, "%s %s: %s ei läpimenoja (%d)" % [nimi, lyhyt, ch.name, lapi])
	if lyhyt != "laatikot" and lyhyt != "tuoli":
		return
	# Kantajat: kädet suurennettuina, kämmenten rako ja suunta, sormet.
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
			_sormet(nimi, ch, lr, mc, lyhyt)
	if not kulmat:
		return
	# Lähikuvat käsistä kuudesta suunnasta (n. 1,1 m päässä) ja kantajat kuudesta suunnasta; vasta suurennosten
	# jälkeen, koska koonti liikuttaa kameraa.
	for ch: Node3D in kantajat:
		var hr: Vector3 = ch.to_global(ch.bone_position("hand_r"))
		var hl: Vector3 = ch.to_global(ch.bone_position("hand_l"))
		var lahi := _laatikko_pts((hr + hl) * 0.5, Vector3(absf((hr - hl).length()) * 0.5 + 0.15, 0.18, 0.18))
		await _koonti(cam, "kuva_%s_%s_kadet_lahi_%s" % [nimi, lyhyt, String(ch.name).to_lower()], (hr + hl) * 0.5, 0.7,
			-ch.global_basis.z, lahi)
	var keski := Vector3.ZERO
	var kohde := []
	for ch: Node3D in kantajat:
		keski += ch.global_position
		kohde.append_array(cs._muutto_hahmo_pts(ch))
	keski /= float(kantajat.size())
	if lyhyt == "tuoli" and mc.get("tuoli") != null:
		kohde.append_array(cs._muutto_kulmat(mc.tuoli, Vector3(-0.4, 0, -0.45), Vector3(0.4, MuuttoProps.tuoli_korkeus(), 0.47)))
	var eteen: Vector3 = -(kantajat[0] as Node3D).global_basis.z
	var koko := 1.8 if kantajat.size() == 1 else 2.6
	await _koonti(cam, "kuva_%s_%s_kulmat" % [nimi, lyhyt], keski + Vector3.UP * 0.9, koko, eteen, kohde)


## Laatikon kulmapisteet maailmassa (keskipiste c, puolikoot h maailman akseleilla).
func _laatikko_pts(c: Vector3, h: Vector3) -> Array:
	var out := []
	for i in 8:
		out.append(c + Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
	return out


## Kuuden kuvakulman koonti kuten Asento.views (edestä, vino, päädyt, ylhäältä, takaa), mutta kameran lähitaso kunkin
## kuvan kohteen (kohde: pisteet maailmassa) eteen: kameran ja kohteen väliin jäävä seinä, ovenpieli tai kyltti
## leikkautuu pois, joten kantajat näkyvät joka suunnasta. Kamera ja lähitaso palautetaan.
func _koonti(cam: Camera3D, prefix: String, center: Vector3, size: float, front: Vector3, kohde: Array) -> void:
	front = Vector3(front.x, 0, front.z).normalized()
	var side := front.cross(Vector3.UP).normalized()
	var d := size * 1.6
	var kulmat := [
		["edesta", center + front * d + Vector3(0, size * 0.35, 0)],
		["vino", center + (front + side * 0.8).normalized() * d + Vector3(0, size * 0.5, 0)],
		["paaty_a", center + side * d + Vector3(0, size * 0.15, 0)],
		["paaty_b", center - side * d + Vector3(0, size * 0.15, 0)],
		["ylhaalta", center + Vector3(0, d * 1.2, 0) + front * 0.01],
		["takaa", center - front * d + Vector3(0, size * 0.45, 0)],
	]
	var tr := cam.global_transform
	var near0 := cam.near
	var imgs := []
	for k: Array in kulmat:
		cam.look_at_from_position(k[1], center, Vector3.UP if k[0] != "ylhaalta" else -front)
		var lahin := INF
		for p: Vector3 in kohde:
			lahin = minf(lahin, (p - cam.global_position).dot(-cam.global_basis.z))
		cam.near = clampf(lahin - 0.15, near0, d)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		imgs.append(get_viewport().get_texture().get_image())
	cam.near = near0
	cam.global_transform = tr
	var w: int = imgs[0].get_width() / 2
	var h: int = imgs[0].get_height() / 2
	var sheet := Image.create(w * 3, h * 2, false, imgs[0].get_format())
	for i in imgs.size():
		var im: Image = imgs[i]
		im.resize(w, h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
	sheet.save_png(_path("x").get_base_dir().path_join(prefix + "_koottu.png"))
	print("kuva ", prefix, "_koottu (", ", ".join(kulmat.map(func(k): return k[0])), ")")


## Katon nojatuoli auton alta (muutto_props.gd nojatuoli: solmun nimi alkaa "Nojatuoli").
func _katto_tuoli(auto: Node3D) -> Node3D:
	for ch in auto.get_children():
		if ch is Node3D and String(ch.name).begins_with("Nojatuoli"):
			return ch
	return null


## Solmun näkyvien verkkojen rajauslaatikko solmun omassa avaruudessa.
func _aabb(n: Node3D) -> AABB:
	var inv := n.global_transform.affine_inverse()
	var out := AABB()
	var eka := true
	var pino: Array = [n]
	while not pino.is_empty():
		var x: Node = pino.pop_back()
		pino.append_array(x.get_children())
		if (x is MeshInstance3D or x is MultiMeshInstance3D) and (x as VisualInstance3D).is_visible_in_tree():
			var a: AABB = (inv * (x as VisualInstance3D).global_transform) * (x as VisualInstance3D).get_aabb()
			out = a if eka else out.merge(a)
			eka = false
	return out


## Solmu kuvassa palkkien välissä: "kuvassa" (kokonaan), "poissa" (kokonaan) tai "osin".
func _rajaus(cam: Camera3D, n: Node3D) -> String:
	var a := _aabb(n)
	var vp := get_viewport().get_visible_rect().size
	var kuva := Rect2(0.0, vp.y * 0.11, vp.x, vp.y * 0.78)
	var mn := Vector2(INF, INF)
	var mx := -mn
	var takana := 0
	for i in 8:
		var p := n.to_global(a.position + a.size * Vector3(i & 1, (i >> 1) & 1, (i >> 2) & 1))
		if cam.is_position_behind(p):
			takana += 1
			continue
		var s := cam.unproject_position(p)
		mn = mn.min(s)
		mx = mx.max(s)
	var r := Rect2(mn, mx - mn)
	if takana == 8 or not kuva.intersects(r):
		return "poissa"
	if takana > 0 or not kuva.encloses(r):
		return "osin"
	return "kuvassa"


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
## Masan ote käsinojan alta (kämmen tuolin yläsuuntaan; tuoli voi olla kallistettu).
func _kammen_suunta(nimi: String, ch: Node3D, lr: String, mc: Dictionary, lyhyt: String) -> void:
	var cs: Node3D = main.cutscene
	var ax: Array = cs._muutto_kasi_akselit(ch, lr)
	if ax.is_empty():
		print("MUUTTO kämmenen suunta %s %s%s: ei käden akseleita, ei tarkistettu" % [nimi, ch.name, lr])
		return
	var sk: Skeleton3D = ch.skeleton
	var gp := sk.get_bone_global_pose(sk.find_bone("hand" + lr))
	var hinv := ch.global_basis.orthonormalized().inverse()
	var bc: Basis = hinv * (sk.global_basis * gp.basis).orthonormalized()
	var n_act: Vector3 = bc * (ax[1] as Vector3)
	var s := 1.0 if lr == "_r" else -1.0
	var want := Vector3(-s, 0, 0)
	if lyhyt == "tuoli" and ch == mc.get("masa"):
		want = (hinv * (mc.tuoli as Node3D).global_basis.orthonormalized().y).normalized()
	var kulma := rad_to_deg(n_act.angle_to(want))
	print("MUUTTO kämmenen suunta %s %s %s%s: kämmen %.0f° tavoitteesta %s" % [nimi, lyhyt, ch.name, lr, kulma, str(want.snapped(Vector3.ONE * 0.01))])
	_ok(kulma < 25.0, "%s %s: %s%s kämmen kannettavaa kohti (%.0f°)" % [nimi, lyhyt, ch.name, lr, kulma])


## Kannettava, sen solmu ja etäisyysfunktio (solmun avaruudessa, + = ulkona): laatikko tai nojatuoli kaikkine osineen.
func _pinta(ch: Node3D, mc: Dictionary, lyhyt: String) -> Array:
	var cs: Node3D = main.cutscene
	if lyhyt == "laatikot":
		var e: Array = mc.kannettavat[ch.name]
		var sz: Vector3 = e[1]
		return [e[0], func(p: Vector3) -> float: return cs._muutto_sdf_laatikko(p - Vector3(0, sz.y * 0.5, 0), sz * 0.5)]
	return [mc.tuoli, func(p: Vector3) -> float: return cs._muutto_sdf_tuoli(p, true, true)]


## Sormet kannettavan pinnassa (paistettu verkko): etu-, keski-, nimettömän ja pikkusormen lähin piste pinnasta. Vika,
## jos jokin sormi on yli 6 mm sisällä tai alle kaksi sormea koskee pintaa (sormet harallaan ilmassa).
func _sormet(nimi: String, ch: Node3D, lr: String, mc: Dictionary, lyhyt: String) -> void:
	var bones := []
	for fn: String in SORMET:
		for k: String in ["01", "02", "03"]:
			bones.append("%s_%s%s" % [fn, k, lr])
	var pn := _pinta(ch, mc, lyhyt)
	var w := []
	var pts := Pose.limb_points(ch, pn[0], bones, 1, w)
	if pts.is_empty():
		print("MUUTTO sormet %s %s%s: ei verkkoa (headless), ei tarkistettu" % [nimi, ch.name, lr])
		return
	var lahin := {}
	for i in pts.size():
		var paras := ""
		var pw := -1.0
		for bn: String in (w[i] as Dictionary):
			if float(w[i][bn]) > pw:
				pw = float(w[i][bn])
				paras = bn
		var fn := paras.get_slice("_", 0)
		lahin[fn] = minf(float(lahin.get(fn, INF)), float((pn[1] as Callable).call(pts[i])))
	var koskee := 0
	var syvin := INF
	var rivi := []
	for fn: String in SORMET:
		var dd: float = lahin.get(fn, INF)
		rivi.append("%s %.3f" % [fn, dd])
		syvin = minf(syvin, dd)
		if dd < 0.015:
			koskee += 1
	print("MUUTTO sormet %s %s %s%s: lähin pinnasta %s m" % [nimi, lyhyt, ch.name, lr, ", ".join(rivi)])
	_ok(syvin >= -0.006, "%s %s: %s%s sormet eivät mene kannettavan sisään (syvin %.3f m)" % [nimi, lyhyt, ch.name, lr, syvin])
	_ok(koskee >= 2, "%s %s: %s%s sormet pinnassa, eivät harallaan (%d/4 koskee)" % [nimi, lyhyt, ch.name, lr, koskee])


## Santun kasvot tuolin kanssa: pään paistetun verkon (ilman hiuksia) lähin piste tuolin pinnasta (_muutto_sdf_tuoli).
func _kasvot(nimi: String, mc: Dictionary) -> void:
	var san: Node3D = mc.get("santtu")
	var t: Node3D = mc.get("tuoli")
	if san == null or t == null:
		return
	var pts := Pose.limb_points(san, t, ["Head", "neck_01"], 1)
	if pts.is_empty():
		print("MUUTTO %s tuoli: kasvojen etäisyys tuolista ei tarkistettu (headless)" % nimi)
		return
	var cs: Node3D = main.cutscene
	var lahin := INF
	for p in pts:
		lahin = minf(lahin, float(cs._muutto_sdf_tuoli(p, true, true)))
	_ok(lahin >= 0.06, "%s tuoli: Santun kasvot ja kaula vähintään 6 cm tuolista (%.3f m)" % [nimi, lahin])


## Kämmenen rako kannettavaan (paistettu verkko): laatikossa käden pisteiden etäisyys X-kyljestä (kyljen kohdalla),
## tuolissa selkänojan kyljestä tai käsinojan alapinnasta (kohdalla). Negatiivinen = sisällä. Ilman pisteitä vika
## (rako jäisi mittaamatta), headless "ei tarkistettu".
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
	if _headless:
		print("MUUTTO kämmen %s %s%s: ei verkkoa (headless), ei tarkistettu" % [nimi, ch.name, lr])
		return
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
		_vika("%s %s: %s%s kädestä ei yhtään pistettä kannettavan kohdalla (rako mittaamatta)" % [nimi, lyhyt, ch.name, lr])
		return
	print("MUUTTO kämmen %s %s %s%s: lähin %.3f m (%d pistettä kannettavan kohdalla)" % [nimi, lyhyt, ch.name, lr, lahin, n])
	if lahin < -0.012:
		_vika("%s %s: %s%s käsi kannettavan sisällä %.3f m" % [nimi, lyhyt, ch.name, lr, lahin])
	elif lahin > 0.03:
		_vika("%s %s: %s%s käsi irti kannettavasta %.3f m" % [nimi, lyhyt, ch.name, lr, lahin])
