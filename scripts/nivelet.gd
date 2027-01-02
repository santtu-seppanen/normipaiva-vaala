extends RefCounted
## Nivelrajat (docs/nivelet.md): ihmisen nivelten liikelaajuudet hahmon luustolle. Jokaisen rajatun luun paikallinen
## kierto puretaan lepoasennosta anatomisiin kulmiin (koukistus, sivutaivutus, kierto oman akselin ympäri) ja rajataan.
##
## Kehykset johdetaan luiden lepopaikoista ja hahmon suunnista (malli katsoo -Z:aan, +Y ylös), eivät luiden akseleista,
## jotka eroavat Quaterniuksen ja MPFB:n välillä. Kulmat ovat suhteessa lepoasentoon (T-asento, kämmenet alas):
## - y0 = luun suunta levossa (lapsiluuhun), vanhemman paikallisessa avaruudessa.
## - f0 = suunta, johon luun kärki liikkuu koukistuessa (esim. polvi: taakse), y0:aa vastaan kohtisuoraan.
## - x0 = sivusuunta (raajoilla ulos, sormilla peukalon puolelle), kohtisuoraan molempia vastaan.
## Koukistus = atan2(d·f0, d·y0), sivu = asin(d·x0), kun d on luun suunta asennossa. Kierto mitataan lyhimmän kaaren
## jälkeen jäävästä kierrosta y0:n ympäri: positiivinen vie f0:n kohti x0:aa (vasen ja oikea peilikuvat).
## Olkanivel ei ole laatikko: sen sallittu suuntien alue on SHOULDER-ehto (taakse enintään 60°, rinnan yli rajattu).
##
## Rajat asteina [koukistus min, max, sivu min, max, kierto min, max]: ihmisen normaalit liikelaajuudet (AAOS, docs/nivelet.md)
## yhdistettynä animaatioiden mitattuihin ääripäihin (tools/testit/nivelet.tscn, +5°), koska lepoasento ei ole anatominen
## nolla-asento (esim. kaula on levossa etukenossa, nilkka koukussa) ja rajaus ei saa nykäistä animaatiota, kun luuhun lisätään
## ohitus. Poikkeus: ranteen sivutaivutus pidetään lähellä anatomista (animaatioissa jopa 65°, ks. V-228).

## Raajat: avain = luun nimi ilman puolta, puoli lisätään (_l/_r). Keskiluut ilman puolta.
## flex/side: suunta levossa ("front", "back", "up", "down", "out", "palm", "radial"); "right" keskiluille (symmetrinen).
## hinge = [kantokulma, kierto koukussa]: sarana, jonka sivutaivutus sallitaan vain koukistuksen mukana (_side_lim).
const SPEC := {
	# Selkäranka: lanne + rinta yhteensä koukistus n. 80, ojennus 30, sivu 35, kierto 45.
	"spine_01": {"flex": "front", "side": "right", "lim": [-15, 35, -15, 15, -20, 20]},
	"spine_02": {"flex": "front", "side": "right", "lim": [-24, 52, -23, 23, -20, 20]},
	"spine_03": {"flex": "front", "side": "right", "lim": [-17, 56, -24, 24, -70, 70]},
	# Kaularanka: koukistus 50, ojennus 60, sivu 45, kierto 80 (kaula + pää). Kaula on levossa etukenossa (mitattu -58..8).
	"neck_01": {"flex": "front", "side": "right", "lim": [-63, 30, -25, 37, -45, 52]},
	"Head": {"flex": "front", "side": "right", "lim": [-38, 59, -25, 25, -50, 50]},
	# Solisluu: kohotus 40, painuma 10, eteen ja taakse 15-20.
	"clavicle": {"flex": "front", "side": "up", "lim": [-39, 35, -34, 40, -25, 25]},
	# Olkavarsi: suuntien alue SHOULDER-ehdolla. Animaatioissa olkavarressa ei ole kiertoa (kierto on kyynärvarressa).
	# IK-ketjussa olkavarren oma kierto lasketaan yhteen kyynärvarren kierron kanssa (rajaa_ketju), koska olkavarren
	# kierto on näissä luurangoissa kyynärvarressa; yksinään (ohitus) ±90.
	"upperarm": {"flex": "front", "side": "up", "lim": [-60, 150, -95, 95, -90, 90], "shoulder": true},
	# Kyynärpää: koukistus 150, yliojennus 5, kantokulma 15; kyynärvarren kierto 80/80. Kierto = olkavarren kierto
	# (ulos 90, sisään 70) + kyynärvarren kierto, jota animaatiot pitävät kyynärvarressa (mitattu -47..118).
	"lowerarm": {"flex": "front", "side": "up", "lim": [-8, 150, -20, 20, -95, 125], "hinge": [20, 85]},
	# Ranne: koukistus 80, ojennus 70, kyynärluun puolelle 30, värttinäluun 20. Kierto = kyynärvarren kierto (pronaatio ja
	# supinaatio), jonka animaatiot pitävät osin kämmenluussa (mitattu ±100).
	"hand": {"flex": "palm", "side": "radial", "lim": [-92, 85, -40, 30, -105, 105]},
	# Lonkka: koukistus 120, ojennus 30, loitonnus 45, lähennys 30. Kierto on sääressä (mitattu reidessä 0).
	"thigh": {"flex": "front", "side": "out", "lim": [-42, 140, -30, 60, -60, 60]},
	# Polvi: koukistus 150, yliojennus 5. Kierto = lonkan kierto 45/40 + sääriluun kierto koukussa (mitattu -61..32).
	"calf": {"flex": "back", "side": "out", "lim": [-10, 155, -12, 12, -66, 45], "hinge": [8, 35]},
	# Nilkka: dorsifleksio 20, plantaarifleksio 50 lepoasennosta, joka on mallissa koukussa (mitattu -96..63); inversio 35,
	# eversio 15 kiertona jalkaterän akselin ympäri.
	"foot": {"flex": "up", "side": "out", "lim": [-101, 68, -51, 32, -40, 45]},
	# Varpaat: ojennus 70, koukistus 40.
	"ball": {"flex": "down", "side": "out", "lim": [-75, 45, -15, 15, -15, 15]},
}
## Sormet: tyvinivel (MCP) 90 + yliojennus 20, keskinivel (PIP) 110, kärkinivel (DIP) 85; harallaan 20 (animaatioissa
## pikkurilli 41).
const FINGER := {
	"01": [-31, 111, -46, 29, -69, 24],
	"02": [-17, 112, -17, 13, -36, 29],
	"03": [-28, 92, -12, 13, -38, 14],
}
## Peukalo: MCP (02) koukistus 60, IP (03) 80 + yliojennus 20; tyvi (01, CMC) vapaampi, ei rajata.
const THUMB := {
	"02": [-39, 70, -47, 20, -55, 41],
	"03": [-28, 91, -53, 26, -18, 15],
}
const FINGERS := ["index", "middle", "ring", "pinky"]

## Olkapää: suunta d luun kehyksessä (y = ulos, f = eteen, x = ylös). Taakse vartalon tason taakse enintään SHOULDER_BACK,
## rinnan yli (mediaalisesti) eteenpäin osoittaessa enintään SHOULDER_ACROSS, alhaalla vartalon edessä SHOULDER_DOWN_IN.
const SHOULDER_BACK := 60.0
const SHOULDER_ACROSS := 45.0
const SHOULDER_DOWN_IN := 25.0

## NIVEL_LOKI-ympäristömuuttuja: jokainen rajaus tulostetaan kerran hahmoa ja luuta kohti (NIVELRAJA-rivit), jotta
## nähdään, mikä koodi vie nivelen yli (testiajot: NIVEL_LOKI=1 tools/testit/aja.sh ...).
static var loki := OS.has_environment("NIVEL_LOKI")
## NIVEL_POIS: rajaus pois kaikilta (vertailukuvat ennen ja jälkeen).
static var pois := OS.has_environment("NIVEL_POIS")
static var _logged := {}
## Testit: rajaukset kirjataan _logged-sanakirjaan (luu kerran) tulostamatta (esim. haku, joka laskee rajaukset tuhansista asennoista).
static var hiljaa := false
const EPS := 0.5  # astetta: alle tämän ylitystä ei korjata eikä raportoida
const BISECT := 12


## Kehykset hahmolle (kerran, skeletonin metaan). Palauttaa luu-indeksi -> kehys.
static func frames(ch: Node3D) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	if sk.has_meta("nivelet"):
		return sk.get_meta("nivelet")
	var out := {}
	var to_sk: Basis = (ch.model.transform * sk.transform).basis.orthonormalized().inverse()
	var front := (to_sk * Vector3(0, 0, -1)).normalized()
	var up := (to_sk * Vector3.UP).normalized()
	var right := (to_sk * Vector3.RIGHT).normalized()
	for base: String in SPEC:
		var sides := [""] if sk.find_bone(base) >= 0 else ["_l", "_r"]
		for lr: String in sides:
			_add(sk, out, base + lr, lr, SPEC[base], front, up, right)
	for lr: String in ["_l", "_r"]:
		for fn: String in FINGERS:
			for k: String in FINGER:
				_add(sk, out, "%s_%s%s" % [fn, k, lr], lr, {"flex": "palm", "side": "radial", "lim": FINGER[k]}, front, up, right)
		for k: String in THUMB:
			_add(sk, out, "thumb_%s%s" % [k, lr], lr, {"flex": "thumb", "side": "palm", "lim": THUMB[k]}, front, up, right)
	sk.set_meta("nivelet", out)
	return out


static func _add(sk: Skeleton3D, out: Dictionary, bone: String, lr: String, spec: Dictionary, front: Vector3, up: Vector3,
		right: Vector3) -> void:
	var i := sk.find_bone(bone)
	if i < 0:
		return
	var p := sk.get_bone_parent(i)
	if p < 0:
		return
	var rest := sk.get_bone_rest(i)
	var r0 := rest.basis.get_rotation_quaternion()
	# Luun suunta: lapsiluun lepopaikka (ensimmäinen lapsi, jonka paikka ei ole nolla), muuten luun oma +Y.
	var tip := Vector3.ZERO
	for c in sk.get_bone_children(i):
		var o := sk.get_bone_rest(c).origin
		if o.length() > 0.0001 and (tip == Vector3.ZERO or sk.get_bone_name(c).begins_with(_chain_next(bone))):
			tip = o
	if tip == Vector3.ZERO:
		tip = Vector3.UP
	var y0 := (Basis(r0) * tip).normalized()
	var pg := sk.get_bone_global_rest(p).basis.orthonormalized()
	var pinv := pg.inverse()
	var outv := right if lr == "_r" else -right
	if lr == "":
		outv = right
	var hf := _hand_dirs(sk, lr) if lr != "" else {}
	var dirs := {"front": front, "back": -front, "up": up, "down": -up, "out": outv, "right": right,
		"palm": hf.get("palm", -up), "radial": hf.get("radial", front), "thumb": hf.get("thumb", -up)}
	var f0: Vector3 = pinv * (dirs[spec.flex] as Vector3)
	f0 = (f0 - y0 * y0.dot(f0)).normalized()
	var x0: Vector3 = pinv * (dirs[spec.side] as Vector3)
	x0 = (x0 - y0 * y0.dot(x0) - f0 * f0.dot(x0)).normalized()
	if f0.length() < 0.5 or x0.length() < 0.5:
		push_warning("Nivelet: %s kehys ei määräydy" % bone)
		return
	var lim: Array = spec.lim
	out[i] = {"name": bone, "r0": r0, "y0": y0, "f0": f0, "x0": x0, "lim": lim, "shoulder": spec.get("shoulder", false)}
	if spec.has("hinge"):
		out[i]["hinge"] = spec.hinge


## Seuraava luu ketjussa (luun suunnan valintaan, jos lapsia on monta: kämmen -> keskisormi, rinta -> kaula).
static func _chain_next(bone: String) -> String:
	if bone.begins_with("hand"):
		return "middle_01"
	if bone == "spine_03":
		return "neck_01"
	if bone.begins_with("foot"):
		return "ball"
	return "~"


## Käden suunnat mallin luurangon avaruudessa (levossa): kämmenen puoli, värttinäluun (peukalon) puoli ja peukalon
## koukistussuunta (kämmenen yli pikkurillin puolelle).
static func _hand_dirs(sk: Skeleton3D, lr: String) -> Dictionary:
	var hi := sk.find_bone("hand" + lr)
	var ii := sk.find_bone("index_01" + lr)
	var mi := sk.find_bone("middle_01" + lr)
	var pi := sk.find_bone("pinky_01" + lr)
	if hi < 0 or ii < 0 or mi < 0 or pi < 0:
		return {}
	var h := sk.get_bone_global_rest(hi).origin
	var f := (sk.get_bone_global_rest(mi).origin - h).normalized()
	var radial := sk.get_bone_global_rest(ii).origin - sk.get_bone_global_rest(pi).origin
	radial = (radial - f * f.dot(radial)).normalized()
	var palm := Vector3.DOWN - f * f.dot(Vector3.DOWN)
	palm = (palm - radial * radial.dot(palm)).normalized()
	return {"palm": palm, "radial": radial, "thumb": (palm - radial).normalized()}


## Kulmat (asteina) luun nykyisestä paikallisesta kierrosta: [koukistus, sivu, kierto].
static func angles(fr: Dictionary, q: Quaternion) -> Vector3:
	var d := q * (fr.r0 as Quaternion).inverse()
	var y0: Vector3 = fr.y0
	var f0: Vector3 = fr.f0
	var x0: Vector3 = fr.x0
	var dv := d * y0
	var tw := _twist(d, y0, f0, x0, dv)
	var dl := _local_dir(fr, dv, tw)
	var flex := rad_to_deg(atan2(dl.dot(f0), dl.dot(y0)))
	var side := rad_to_deg(asin(clampf(dl.dot(x0), -1.0, 1.0)))
	return Vector3(flex, side, tw)


## Luun suunta omassa (kierretyssä) kehyksessä: kierto y0:n ympäri poistettu (D = kierto · taivutus). Näissä luurangoissa
## olkavarren ja reiden kierto on kyynärvarressa ja sääressä, joten polven ja kyynärpään taivutus näkyy puhtaana koukistuksena
## vasta, kun kierto on poistettu. Olkapään alue mitataan vanhemman kehyksessä (minne käsivarsi osoittaa).
static func _local_dir(fr: Dictionary, dv: Vector3, tw: float) -> Vector3:
	if fr.shoulder:
		return dv
	return Quaternion(fr.y0, -deg_to_rad(tw) * _twist_sign(fr.y0, fr.f0, fr.x0)) * dv


static func _twist(d: Quaternion, y0: Vector3, f0: Vector3, x0: Vector3, dv: Vector3) -> float:
	# Normalisoitu: läpimenokorjauksen (lapimenot.gd) peräkkäiset kierrot kasaavat pyöristysvirhettä, ja Godot
	# kieltäytyy kiertämästä vektoria normalisoimattomalla kvaterniolla (virhe joka ruudussa, läpipeluu 2026-12-11).
	var t := (_arc(y0, dv).inverse() * d.normalized()).normalized()
	var ft := t * f0
	return rad_to_deg(atan2(ft.dot(x0), ft.dot(f0)))


## Suunnan d sallittuus (kulmat asteina): laatikko tai olkapään alue.
static func _ok_dir(fr: Dictionary, dv: Vector3) -> bool:
	var lim: Array = fr.lim
	var y0: Vector3 = fr.y0
	var f0: Vector3 = fr.f0
	var x0: Vector3 = fr.x0
	if fr.shoulder:
		return _shoulder_excess(dv.dot(y0), dv.dot(f0), dv.dot(x0)) <= EPS
	var flex := rad_to_deg(atan2(dv.dot(f0), dv.dot(y0)))
	var side := rad_to_deg(asin(clampf(dv.dot(x0), -1.0, 1.0)))
	var sl := _side_lim(fr, flex)
	return flex >= float(lim[0]) - EPS and flex <= float(lim[1]) + EPS and side >= sl.x - EPS and side <= sl.y + EPS


## Sivutaivutuksen rajat. Saranoissa (polvi, kyynärpää) sivu on kantokulma + kierto koukistetussa nivelessä:
## sääriluun tai kyynärvarren kierto näkyy sivuna sin(koukistus) · sin(kierto).
static func _side_lim(fr: Dictionary, flex: float) -> Vector2:
	var lim: Array = fr.lim
	if not fr.has("hinge"):
		return Vector2(float(lim[2]), float(lim[3]))
	var h: Array = fr.hinge
	var extra := rad_to_deg(asin(absf(sin(deg_to_rad(clampf(flex, 0.0, 180.0)))) * sin(deg_to_rad(float(h[1])))))
	return Vector2(-float(h[0]) - extra, float(h[0]) + extra)


## Olkapään ylitys asteina (0 = sallittu). o = ulos, fr = eteen, u = ylös (yksikkövektorin komponentit).
static func _shoulder_excess(o: float, fr: float, u: float) -> float:
	var ex := 0.0
	# Taakse: kulma vartalon etutason takana.
	ex = maxf(ex, rad_to_deg(asin(clampf(-fr, -1.0, 1.0))) - SHOULDER_BACK)
	# Mediaalisesti (o < 0): sallittu vain edessä; eteen osoittaessa rinnan yli SHOULDER_ACROSS, alhaalla SHOULDER_DOWN_IN.
	if o < 0.0:
		var inward := rad_to_deg(asin(clampf(-o, -1.0, 1.0)))
		var down := clampf(-u, 0.0, 1.0)  # 1 = suoraan alas
		var allow := lerpf(SHOULDER_ACROSS, SHOULDER_DOWN_IN, down) * clampf(fr * 2.0 + 0.3, 0.0, 1.0)
		ex = maxf(ex, inward - allow)
	return ex


## Ylitys asteina (mittaus ja raportti): suurin yksittäinen ylitys koukistuksesta, sivusta, kierrosta tai olka-alueesta.
static func excess(fr: Dictionary, q: Quaternion) -> Dictionary:
	var a := angles(fr, q)
	var lim: Array = fr.lim
	var d := q * (fr.r0 as Quaternion).inverse()
	var dv := d * (fr.y0 as Vector3)
	var res := {}
	if fr.shoulder:
		var s := _shoulder_excess(dv.dot(fr.y0), dv.dot(fr.f0), dv.dot(fr.x0))
		if s > EPS:
			res["suunta"] = s
	else:
		var sl := _side_lim(fr, a.x)
		for k in 2:
			var v: float = a[k]
			var lo := float(lim[0]) if k == 0 else sl.x
			var hi := float(lim[1]) if k == 0 else sl.y
			if v < lo - EPS or v > hi + EPS:
				res["koukistus" if k == 0 else "sivu"] = v - (lo if v < lo else hi)
	if a.z < float(lim[4]) - EPS or a.z > float(lim[5]) + EPS:
		res["kierto"] = a.z - (float(lim[4]) if a.z < float(lim[4]) else float(lim[5]))
	return res


static func _log(ch: Node3D, fr: Dictionary, q: Quaternion, tapa: String) -> void:
	var key := "%d|%s" % [ch.get_instance_id(), fr.name]
	if _logged.has(key):
		return
	_logged[key] = true
	if hiljaa:
		return
	var parts := []
	var ex := excess(fr, q)
	for k: String in ex:
		parts.append("%s %+.0f" % [k, ex[k]])
	var who: String = ch.name
	var p := ch.get_parent()
	if p != null:
		who = String(p.name) + "/" + who
	print("NIVELRAJA %s %s %s (%s) animaatio %s" % [who, fr.name, ", ".join(parts), tapa, ch.call("current") if ch.has_method("current") else "?"])


## Rajaa luun paikallisen kierron sallittuun alueeseen. Palauttaa uuden kierron (tai saman, jos sallittu).
static func clamp_rot(fr: Dictionary, q: Quaternion) -> Quaternion:
	var r0: Quaternion = fr.r0
	var d := q * r0.inverse()
	var y0: Vector3 = fr.y0
	var f0: Vector3 = fr.f0
	var x0: Vector3 = fr.x0
	var lim: Array = fr.lim
	var dv := d * y0
	var tw := _twist(d, y0, f0, x0, dv)
	var tw2 := clampf(tw, float(lim[4]), float(lim[5]))
	var changed := absf(tw2 - tw) > EPS
	dv = _local_dir(fr, dv, tw)
	var dv2 := dv
	if not _ok_dir(fr, dv):
		changed = true
		if fr.shoulder:
			# Puolitushaku suoraan kohti sallittua keskisuuntaa (ulos, eteen ja alas).
			var c := (y0 * 0.6 + f0 * 0.5 - x0 * 0.6).normalized()
			var lo := 0.0
			var hi := 1.0
			for _k in BISECT:
				var m := (lo + hi) * 0.5
				if _ok_dir(fr, _slerp_dir(c, dv, m)):
					lo = m
				else:
					hi = m
			dv2 = _slerp_dir(c, dv, lo)
		else:
			var flex := clampf(rad_to_deg(atan2(dv.dot(f0), dv.dot(y0))), float(lim[0]), float(lim[1]))
			var sl := _side_lim(fr, flex)
			var side := clampf(rad_to_deg(asin(clampf(dv.dot(x0), -1.0, 1.0))), sl.x, sl.y)
			var fl := deg_to_rad(flex)
			var sd := deg_to_rad(side)
			dv2 = ((y0 * cos(fl) + f0 * sin(fl)) * cos(sd) + x0 * sin(sd)).normalized()
	if not changed:
		return q
	var t := Quaternion(y0, deg_to_rad(tw2 * _twist_sign(y0, f0, x0)))
	if fr.shoulder:
		return (_arc(y0, dv2) * t * r0).normalized()  # suunta vanhemman kehyksessä: taivutus kierron jälkeen
	return (t * _arc(y0, dv2) * r0).normalized()  # oma kehys: D = kierto · taivutus


## Askel kierrosta a kohti kiertoa b: suunta ja kierto erikseen (enintään osuus matkasta ja enintään suurin radiaania). Kierto ei mene rajan
## yli, jos a ja b ovat rajoissa; kvaternioiden suora väli voi kulkea rajan takaa, jolloin rajaus heittää luun toiselle puolelle.
static func askel(fr: Dictionary, a: Quaternion, b: Quaternion, osuus: float, suurin: float) -> Quaternion:
	var y0: Vector3 = fr.y0
	var r0: Quaternion = fr.r0
	var kohti: Array = [a, b].map(func(q: Quaternion) -> Array:
		var d := (q * r0.inverse()).normalized()
		var dv := d * y0
		var tw := _twist(d, y0, fr.f0, fr.x0, dv)
		return [_local_dir(fr, dv, tw), tw])
	var va: Vector3 = kohti[0][0]
	var vb: Vector3 = kohti[1][0]
	var matka := maxf(va.angle_to(vb), absf(deg_to_rad(float(kohti[1][1]) - float(kohti[0][1]))))
	var k := minf(osuus, suurin / maxf(matka, 0.0001))
	var arc := _arc(y0, _slerp_dir(va, vb, k))
	var t := Quaternion(y0, deg_to_rad(lerpf(kohti[0][1], kohti[1][1], k) * _twist_sign(y0, fr.f0, fr.x0)))
	return ((arc * t if fr.shoulder else t * arc) * r0).normalized()


## Ylitykset ilman kiertoa (koukistus, sivu, olka-alue): kierto voidaan usein siirtää saranaan.
static func _swing_excess(fr: Dictionary, q: Quaternion) -> Dictionary:
	var ex := excess(fr, q)
	ex.erase("kierto")
	return ex


static func _cost(fr: Dictionary, q: Quaternion, twist_w: float) -> float:
	var ex := excess(fr, q)
	var c := 0.0
	for k: String in ex:
		c += absf(float(ex[k])) * (twist_w if k == "kierto" else 1.0)
	return c


const SWIVEL_STEP := 15.0
const SWIVEL_MAX := 120.0
const SWIVEL_LIFT := 0.5
## Ketjun kierto olkapää-ranne-akselin ympäri (kyynärpään tai polven kiertokulma). Ylemmän luun ja saranan maailman
## kierrot kiertyvät akselin ympäri, kärkiluun maailman asento säilyy. Valitaan kulma, jolla ylemmän luun ja kärkiluun
## ylitys on pienin (kärkiluun kierto painolla 0,3, koska se siirretään saranaan); tasapelissä pienin kulma.
static func _swivel(ch: Node3D, sk: Skeleton3D, frs: Dictionary, ia: int, ib: int, ic: int) -> int:
	var fc: Dictionary = frs[ic]
	var has_a := frs.has(ia)
	var pa := sk.get_bone_parent(ia)
	var gp := sk.get_bone_global_pose(pa).basis.orthonormalized() if pa >= 0 else Basis()
	var ga := sk.get_bone_global_pose(ia)
	var gb := sk.get_bone_global_pose(ib).basis.orthonormalized()
	var gc := sk.get_bone_global_pose(ic)
	var axis := gc.origin - ga.origin
	if axis.length() < 0.001:
		return 0
	axis = axis.normalized()
	var gab := ga.basis.orthonormalized()
	var gcb := gc.basis.orthonormalized()
	var gpi := gp.inverse()
	var up_sk: Vector3 = ((ch.model.transform * sk.transform).basis.orthonormalized().inverse() * Vector3.UP).normalized()
	var mid := sk.get_bone_global_pose(ib).origin - ga.origin
	var eval := func(psi: float) -> Array:
		var r := Basis(axis, deg_to_rad(psi))
		var qa := (gpi * r * gab).get_rotation_quaternion()
		var qc := ((r * gb).inverse() * gcb).get_rotation_quaternion()
		var cost := _cost(fc, qc, 0.3) + (_cost(frs[ia], qa, 1.0) * 3.0 if has_a else 0.0)
		# Kyynärpää (polvi) mieluummin alhaalla: nosto vaakatason yläpuolelle maksaa 0,5 astetta asteelta, joten ranteen
		# taivutus vaihtuu kyynärpään nostoon vain, kun se kannattaa. Ylitys rajataan lopuksi ranteesta.
		var elev := rad_to_deg(asin(clampf((r * mid).normalized().dot(up_sk), -1.0, 1.0)))
		cost += maxf(elev, 0.0) * SWIVEL_LIFT
		return [cost + absf(psi) * 0.002, qa, qc]
	var best: Array = eval.call(0.0)
	var best_psi := 0.0
	if float(best[0]) <= 0.0005:
		return 0
	var psi := -SWIVEL_MAX
	while psi <= SWIVEL_MAX + 0.01:
		var e: Array = eval.call(psi)
		if float(e[0]) < float(best[0]):
			best = e
			best_psi = psi
		psi += SWIVEL_STEP
	var step := SWIVEL_STEP * 0.5
	for _k in 3:
		var base := best_psi
		for d: float in [-step, step]:
			var e: Array = eval.call(base + d)
			if float(e[0]) < float(best[0]):
				best = e
				best_psi = base + d
		step *= 0.5
	if absf(best_psi) < 0.1:
		return 0
	if loki and not _logged.has("%d|kk|%d" % [ch.get_instance_id(), ib]):
		_logged["%d|kk|%d" % [ch.get_instance_id(), ib]] = true
		if not hiljaa:
			print("NIVELRAJA %s kiertokulma %s %.0f (ensimmäinen; ranne tai olkapää rajoihin kyynärpäätä kiertämällä)" % [ch.name, sk.get_bone_name(ib), best_psi])
	sk.set_bone_pose_rotation(ia, best[1])
	sk.set_bone_pose_rotation(ic, best[2])
	return 1


## Kierron etumerkki y0:n ympäri niin, että positiivinen vie f0:n kohti x0:aa.
static func _twist_sign(y0: Vector3, f0: Vector3, x0: Vector3) -> float:
	return 1.0 if y0.dot(f0.cross(x0)) > 0.0 else -1.0


static func _slerp_dir(a: Vector3, b: Vector3, t: float) -> Vector3:
	var ang := a.angle_to(b)
	if ang < 0.0001:
		return a
	var ax := a.cross(b)
	if ax.length() < 0.00001:
		ax = a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT)
	return (Quaternion(ax.normalized(), ang * t) * a).normalized()


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	var axis := f.cross(t)
	if axis.length() < 0.00001:
		if f.dot(t) > 0.0:
			return Quaternion.IDENTITY
		axis = f.cross(Vector3.UP if absf(f.y) < 0.9 else Vector3.RIGHT)
	return Quaternion(axis.normalized(), f.angle_to(t))


## Rajaa annetut luut (indeksit) tai kaikki, jos lista on tyhjä. Vanhemmat ennen lapsia (indeksijärjestys).
## Palauttaa korjattujen luiden määrän.
static func rajaa(ch: Node3D, bones: Array = []) -> int:
	var sk: Skeleton3D = ch.skeleton
	var frs := frames(ch)
	var list: Array = bones if not bones.is_empty() else frs.keys()
	var n := 0
	for i: int in list:
		if not frs.has(i):
			continue
		var q := sk.get_bone_pose_rotation(i)
		var q2 := clamp_rot(frs[i], q)
		if q2 != q:
			if loki:
				_log(ch, frs[i], q, "luu")
			sk.set_bone_pose_rotation(i, q2)
			n += 1
	return n


## Luun koukistusakseli hahmon avaruudessa nykyisessä asennossa: kierto +kulma tämän akselin ympäri koukistaa nivelen
## (sormi kämmenen puolelle, polvi taakse) ilman sivutaivutusta. Akseli lasketaan luun omasta kehyksestä (lepo + nykyinen
## kierto), joten se on oikein molemmissa luurangoissa ja kummassakin kädessä. set_override-kutsuja varten.
static func flex_axis(ch: Node3D, bone: String) -> Vector3:
	var sk: Skeleton3D = ch.skeleton
	var i := sk.find_bone(bone)
	var frs := frames(ch)
	if i < 0 or not frs.has(i):
		return Vector3.ZERO
	var fr: Dictionary = frs[i]
	var p := sk.get_bone_parent(i)
	var pg := sk.get_bone_global_pose(p).basis.orthonormalized()
	# Luun nykyinen kierto: oma kehys (y0, f0) kiertyy vanhemman avaruudessa D:n mukana.
	var d := sk.get_bone_pose_rotation(i) * (fr.r0 as Quaternion).inverse()
	var ax_local: Vector3 = d * (fr.y0 as Vector3).cross(fr.f0 as Vector3)
	var to_char: Basis = (ch.model.transform * sk.transform).basis.orthonormalized()
	return (to_char * (pg * ax_local)).normalized()


## Yhden luun paikallinen kierto rajoihin (otteen sormet: kierrot lasketaan kerran, Character.set_grip).
static func rajaa_kierto(ch: Node3D, i: int, q: Quaternion) -> Quaternion:
	var frs := frames(ch)
	if not frs.has(i):
		return q
	var q2 := clamp_rot(frs[i], q)
	if loki and q2 != q:
		_log(ch, frs[i], q, "ote")
	return q2


## Ohitus (set_override): luu kääntyy animaation asennosta base kohti pyydettyä asentoa vain niin pitkälle kuin nivel
## sallii, samaa reittiä (puolitushaku). Komponenteittain rajattuna esim. 180°:n pään kääntö jäisi kallistumaan
## sivulle. Jos jo animaation asento on rajojen yli, rajataan tavallisesti.
static func rajaa_kohti(ch: Node3D, i: int, base: Quaternion) -> int:
	var frs := frames(ch)
	if not frs.has(i):
		return 0
	var sk: Skeleton3D = ch.skeleton
	var fr: Dictionary = frs[i]
	var q := sk.get_bone_pose_rotation(i)
	if excess(fr, q).is_empty():
		return 0
	if loki:
		_log(ch, fr, q, "ohitus")
	if not excess(fr, base).is_empty():
		sk.set_bone_pose_rotation(i, clamp_rot(fr, q))
		return 1
	var lo := 0.0
	var hi := 1.0
	for _k in BISECT:
		var m := (lo + hi) * 0.5
		if excess(fr, base.slerp(q, m)).is_empty():
			lo = m
		else:
			hi = m
	sk.set_bone_pose_rotation(i, base.slerp(q, lo))
	return 1


## Mittaus: luun nimi -> {kulmat: Vector3, ylitys: {...}} vain ylittäville luille.
static func mittaa(ch: Node3D) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var frs := frames(ch)
	var res := {}
	for i: int in frs:
		var fr: Dictionary = frs[i]
		if fr.has("hinge"):
			fr = _sum_twist(frs, sk.get_bone_parent(i), i, sk)  # polven ja kyynärpään kierto: summa ylemmän luun kanssa
		var q := sk.get_bone_pose_rotation(i)
		var ex := excess(fr, q)
		if not ex.is_empty():
			res[fr.name] = {"kulmat": angles(fr, q), "ylitys": ex}
	return res


## IK-ketju (olkavarsi, kyynärvarsi, käsi tai reisi, sääri, jalkaterä): rajaa ylimmän luun, sitten saranan ja lopuksi
## kärkiluun niin, että kärkiluun (käsi, jalkaterä) asento maailmassa säilyy, kun se on sallittu.
## Sarana (polvi, kyynärpää) korjataan ensin kiertämällä luuta sen oman akselin ympäri, kunnes mutkan taso osuu nivelen
## saranaan (polven kierto = lonkan kierto, kyynärvarren = olkavarren kierto): kärjen paikka ei muutu. Vasta mahdoton mutka
## (taaksepäin, liian kierretty) muuttaa suuntaa, jolloin käsi tai jalka siirtyy kohteesta.
## Kärkiluun liika kierto (kyynärvarren kierto kämmenluussa) siirretään saranan kiertoon, jos se mahtuu sen rajoihin.
static func rajaa_ketju(ch: Node3D, a: String, b: String, c: String) -> int:
	var sk: Skeleton3D = ch.skeleton
	var frs := frames(ch)
	var ia := sk.find_bone(a)
	var ib := sk.find_bone(b)
	var ic := sk.find_bone(c)
	if ia < 0 or ib < 0 or ic < 0 or sk.get_bone_parent(ib) != ia or sk.get_bone_parent(ic) != ib:
		return 0
	var n := 0
	var gc := sk.get_bone_global_pose(ic).basis.orthonormalized()
	if frs.has(ib) and frs[ib].has("hinge"):
		n += _mirror_hinge(sk, frs, ia, ib, ic)
	if frs.has(ia):
		var qa := sk.get_bone_pose_rotation(ia)
		var qa2 := clamp_rot(frs[ia], qa)
		if qa2 != qa:
			if loki:
				_log(ch, frs[ia], qa, "ketju")
			sk.set_bone_pose_rotation(ia, qa2)
			n += 1
	if frs.has(ib) and frs[ib].has("hinge"):
		var fbh := _sum_twist(frs, ia, ib, sk)
		var qb := sk.get_bone_pose_rotation(ib)
		var qb2 := _align_hinge(fbh, qb)
		if qb2 != qb and not excess(fbh, qb).is_empty():
			if loki:
				_log(ch, fbh, qb, "ketju")
		if qb2 != qb:
			sk.set_bone_pose_rotation(ib, qb2)
			n += 1
	# Kärkiluu takaisin entiseen maailman asentoon saranan kierron jälkeen.
	var gb := sk.get_bone_global_pose(ib).basis.orthonormalized()
	sk.set_bone_pose_rotation(ic, (gb.inverse() * gc).get_rotation_quaternion())
	if frs.has(ic):
		var fc: Dictionary = frs[ic]
		# Ranne tai olkapää yli: kyynärpää (polvi) kiertyy olkapää-ranne-akselin ympäri, kunnes kärkiluun tarvitsema
		# asento mahtuu rajoihin. Käden paikka ja suunta maailmassa eivät muutu (ihminen nostaa kyynärpäätä).
		var qc0 := sk.get_bone_pose_rotation(ic)
		var bad_a := frs.has(ia) and not excess(frs[ia], sk.get_bone_pose_rotation(ia)).is_empty()
		if bad_a or not _swing_excess(fc, qc0).is_empty():
			n += _swivel(ch, sk, frs, ia, ib, ic)
		var qc := sk.get_bone_pose_rotation(ic)
		var tw := angles(fc, qc).z
		var lim: Array = fc.lim
		var over := tw - clampf(tw, float(lim[4]), float(lim[5]))
		if absf(over) > EPS and frs.has(ib):
			# Liika kierto saranaluuhun (sama akseli kuin kärkiluun y0 levossa): kierretään saranaa ja palautetaan kärki.
			var fb: Dictionary = _sum_twist(frs, ia, ib, sk)
			var qb := sk.get_bone_pose_rotation(ib)
			var twb := angles(fb, qb).z
			var room := clampf(twb + over, float(fb.lim[4]), float(fb.lim[5])) - twb
			# D = S · T: lisäkierto luun omaan akseliin ennen taivutusta (suunta ei muutu). Saranan mutkan taso kääntyy
			# kierron mukana, joten siirtoa pienennetään, kunnes sarana pysyy rajoissaan.
			var r0b: Quaternion = fb.r0
			var qb2 := qb
			for _k in 5:
				if absf(room) <= EPS:
					break
				var tq := Quaternion(fb.y0, deg_to_rad(room) * _twist_sign(fb.y0, fb.f0, fb.x0))
				var cand := (qb * r0b.inverse() * tq * r0b).normalized()
				if excess(fb, cand).is_empty():
					qb2 = cand
					break
				room *= 0.5
			if qb2 != qb:
				sk.set_bone_pose_rotation(ib, qb2)
				gb = sk.get_bone_global_pose(ib).basis.orthonormalized()
				sk.set_bone_pose_rotation(ic, (gb.inverse() * gc).get_rotation_quaternion())
				n += 1
		# Olkapää (lonkka) yhä yli kiertokulman jälkeen: rajataan, käsi siirtyy hieman; kärkiluu takaisin maailman asentoon.
		if frs.has(ia):
			var qa1 := sk.get_bone_pose_rotation(ia)
			var qa3 := clamp_rot(frs[ia], qa1)
			if qa3 != qa1:
				if loki:
					_log(ch, frs[ia], qa1, "ketju, kiertokulman jälkeen")
				sk.set_bone_pose_rotation(ia, qa3)
				gb = sk.get_bone_global_pose(ib).basis.orthonormalized()
				sk.set_bone_pose_rotation(ic, (gb.inverse() * gc).get_rotation_quaternion())
				n += 1
		var qc1 := sk.get_bone_pose_rotation(ic)
		var qc2 := clamp_rot(fc, qc1)
		if qc2 != qc1:
			if loki:
				_log(ch, fc, qc1, "ketju")
			sk.set_bone_pose_rotation(ic, qc2)
			n += 1
	return n


## Ketju, jonka asento on annettu nivelkulmina (character.gd set_joint_pose): jokainen luu rajataan erikseen. Pieni ylitys
## avainasentojen välillä korjautuu pienellä siirrolla, kun taas rajaa_ketju etsisi kyynärpäälle uuden paikan ja käsi hyppäisi.
static func rajaa_kulmina(ch: Node3D, a: String, b: String, c: String) -> int:
	var sk: Skeleton3D = ch.skeleton
	var frs := frames(ch)
	var ia := sk.find_bone(a)
	var ib := sk.find_bone(b)
	var n := 0
	for luu: String in [a, b, c]:
		var i := sk.find_bone(luu)
		if not frs.has(i):
			continue
		var fr: Dictionary = _sum_twist(frs, ia, ib, sk) if i == ib else frs[i]
		var q := sk.get_bone_pose_rotation(i)
		if excess(fr, q).is_empty():
			continue
		if loki:
			_log(ch, fr, q, "kulmina")
		sk.set_bone_pose_rotation(i, clamp_rot(fr, q))
		n += 1
	return n


## Saranaluun kehys, jonka kierron rajoja siirretään ylemmän luun (olkavarsi, reisi) oman kierron verran: olkavarren
## ja lonkan kierto = ylemmän luun kierto + saranaluun kierto, ja vain summa on anatomisesti rajattu.
## Kuinka monta astetta saranan rajaus kääntäisi kyynärvartta (säärtä): iso luku = mutka väärään suuntaan.
static func _hinge_move(sk: Skeleton3D, frs: Dictionary, ia: int, ib: int) -> float:
	var fb := _sum_twist(frs, ia, ib, sk)
	var qb := sk.get_bone_pose_rotation(ib)
	var qb2 := _align_hinge(fb, qb)
	var r0i := (fb.r0 as Quaternion).inverse()
	var y0: Vector3 = fb.y0
	return rad_to_deg((qb * r0i * y0).angle_to(qb2 * r0i * y0))


const MIRROR_MIN := 10.0  # astetta: tätä isompi saranan rajaus kokeillaan peilaamalla ensin


## Kyynärpää tai polvi taipuu väärään suuntaan (IK:n vihje osoitti väärälle puolelle): nivel peilataan olkapää-ranne-
## (lonkka-nilkka-) suoran toiselle puolelle, jolloin sama käden tai jalan paikka saavutetaan oikeaan suuntaan taivutetulla
## nivelellä. Olkavarsi kääntyy mutkan tasossa, kyynärvarsi osoittaa uudesta kyynärpäästä ranteeseen. Peilaus pidetään vain,
## jos se pienentää saranan rajausta; kärkiluun maailman asento palautetaan kutsujassa.
static func _mirror_hinge(sk: Skeleton3D, frs: Dictionary, ia: int, ib: int, ic: int) -> int:
	var before := _hinge_move(sk, frs, ia, ib)
	if before < MIRROR_MIN:
		return 0
	var qa0 := sk.get_bone_pose_rotation(ia)
	var qb0 := sk.get_bone_pose_rotation(ib)
	var ga := sk.get_bone_global_pose(ia)
	var s := ga.origin
	var e := sk.get_bone_global_pose(ib).origin
	var w := sk.get_bone_global_pose(ic).origin
	var u := (w - s).normalized()
	var e2 := 2.0 * (s + u * (e - s).dot(u)) - e
	if (e2 - e).length() < 0.005:
		return 0
	var pa := sk.get_bone_parent(ia)
	var gp := sk.get_bone_global_pose(pa).basis.orthonormalized() if pa >= 0 else Basis()
	var ga2 := Basis(_arc((e - s).normalized(), (e2 - s).normalized())) * ga.basis.orthonormalized()
	sk.set_bone_pose_rotation(ia, (gp.inverse() * ga2).get_rotation_quaternion())
	var gb := sk.get_bone_global_pose(ib)
	var dc := sk.get_bone_global_pose(ic).origin - gb.origin
	var gb2 := Basis(_arc(dc.normalized(), (w - gb.origin).normalized())) * gb.basis.orthonormalized()
	sk.set_bone_pose_rotation(ib, (ga2.inverse() * gb2).get_rotation_quaternion())
	if _hinge_move(sk, frs, ia, ib) < before:
		return 2
	sk.set_bone_pose_rotation(ia, qa0)
	sk.set_bone_pose_rotation(ib, qb0)
	return 0


static func _sum_twist(frs: Dictionary, ia: int, ib: int, sk: Skeleton3D) -> Dictionary:
	var fb: Dictionary = frs[ib]
	if not frs.has(ia):
		return fb
	var fa: Dictionary = frs[ia]
	var ta := angles(fa, sk.get_bone_pose_rotation(ia)).z
	# Kiertojen positiiviset suunnat voivat olla vastakkaiset (reisi: etu -> ulos, sääri: taka -> ulos); akselit ovat
	# levossa samansuuntaiset (molemmat alas tai ulos).
	ta *= _twist_sign(fa.y0, fa.f0, fa.x0) * _twist_sign(fb.y0, fb.f0, fb.x0)
	if absf(ta) < 1.0:
		return fb
	var f2 := fb.duplicate()
	var lim: Array = (fb.lim as Array).duplicate()
	lim[4] = float(lim[4]) - ta
	lim[5] = float(lim[5]) - ta
	f2["lim"] = lim
	return f2


## Saranaluu (polvi, kyynärpää): kierto oman akselin ympäri niin, että mutka on saranan tasossa (sivu = 0), jos kierto
## mahtuu rajoihin; sitten tavallinen rajaus. Suoralla nivelellä (alle 8°) mutkan taso ei määräydy: vain rajaus.
static func _align_hinge(fr: Dictionary, q: Quaternion) -> Quaternion:
	var r0: Quaternion = fr.r0
	var d := q * r0.inverse()
	var y0: Vector3 = fr.y0
	var f0: Vector3 = fr.f0
	var x0: Vector3 = fr.x0
	var dv := d * y0
	var bend := rad_to_deg(y0.angle_to(dv))
	if bend < 8.0:
		return clamp_rot(fr, q)
	var tw := _twist(d, y0, f0, x0, dv)
	var dl := _local_dir(fr, dv, tw)
	var side := rad_to_deg(asin(clampf(dl.dot(x0), -1.0, 1.0)))
	var sl := _side_lim(fr, rad_to_deg(atan2(dl.dot(f0), dl.dot(y0))))
	var flex := rad_to_deg(atan2(dl.dot(f0), dl.dot(y0)))
	if side >= sl.x - EPS and side <= sl.y + EPS and flex >= float(fr.lim[0]) - EPS:
		return clamp_rot(fr, q)
	# Mutkan atsimuutti vanhemman kehyksessä (f0 -> x0): kierretään luuta niin, että sen oma f0 osoittaa mutkan suuntaan.
	var phi := rad_to_deg(atan2(dv.dot(x0), dv.dot(f0)))
	var lim: Array = fr.lim
	var tw2 := clampf(phi, float(lim[4]), float(lim[5]))
	var sgn := _twist_sign(y0, f0, x0)
	# Uusi kierto = D' = R(y0, tw2) · arc(y0, R(y0, -tw2) d); suunta d säilyy (kärjen paikka ei muutu).
	var dl2 := Quaternion(y0, -deg_to_rad(tw2) * sgn) * dv
	var q2 := (Quaternion(y0, deg_to_rad(tw2) * sgn) * _arc(y0, dl2) * r0).normalized()
	return clamp_rot(fr, q2)
