extends Node
## Oman kämpän sisätila (scripts/kamppa_interior.gd, kalusteet.gd; luku 6 Oma kämppä, #169).
## Ajo: GODOT_AIKARAJA=900 tools/testit/aja.sh scene kamppa_sisa  (kuvat ajokansioon kuva_*.png)
## Sisätila luodaan suoraan (preload) kauas muusta maailmasta (26000, 0, 0). Jokaiselle vaihtoehdolle (kiertotie,
## gasthaus, asema): tyhjä (patja, puhelin ja laatikot) ja kalustettu yleiskuva sekä iltakuva, pelikamera ovelta,
## kohtien olemassaolo ja vihjeet kalusteiden mukaan, kävelijä jokaisella kohdalla (kuva vihjeineen), toiminto oikealla
## näppäimellä (acted / exited), estoaika (enter, block_interact), kaikki kohdat saavutettavissa ovelta (leveyshaku
## kävelijän kapselilla törmäyksiä vasten) eivätkä kalusteiden sisällä, puhelin soi (kuuloke hyppii, kupla, ääni
## toistuu, vihje, kävelijä ei peitä puhelinta pelikameralta, leave lopettaa soiton) ja vieraat: Santtu ja Helena
## nojatuolissa ja Helena sängyn tai patjan reunalla (läpimeno Asento.solids, lantion ja selän rako, kämmenet reisillä,
## ei ruutukohtaisia läpimeno- eikä nivelkorjauksia koko animaation ajan, kuvat edestä, päädyistä ja ylhäältä muut
## vieraat ja esteet piilossa), nojatuolin vieras siirtyy sängylle tai ikkunalle ilman nojatuolin selkäkulmia.
## Seinäryhmä piilottaa seinät kaikkine seinäesineineen, taivas ikkunassa kellon mukaan. Vaihdon ja kalusteiden vaihdon
## jälkeen ei jäänteitä. Rivit KS, viat TESTI VIKA.

const Kamppa := preload("res://scripts/kamppa_interior.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Seat := preload("res://scripts/seat.gd")
const Pose := preload("res://scripts/pose.gd")
const PAIKKA := Vector3(26000, 0, 0)
const KAIKKI := {"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true}
const EI_MITAAN := {"sanky": false, "poyta": false, "jaakaappi": false, "nojatuoli": false}

var main
var vikoja := 0
var k: Node3D
var _acted: Array = []
var _exited := 0
var _cam: Camera3D
var _vihje: Label
var _otsikko: Label
var _nayta_vihje := true
var _out := ""


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KS OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_" + suffix + ".png")
	return "user://kamppa_sisa_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await get_tree().process_frame


## Pelin aikaa s sekuntia (ruutujen delta): hitaalla koneella pelin aika voi jäädä seinäkellosta. Enintään 60 s seinäkelloa.
func _wait_peli(s: float) -> void:
	var acc := 0.0
	var t0 := Time.get_ticks_msec()
	while acc < s and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		acc += get_process_delta_time()


func _snap(suffix: String, otsikko := "") -> void:
	_otsikko.text = otsikko if otsikko != "" else suffix
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


func _process(_d: float) -> void:
	if _vihje != null:
		_vihje.text = k.hint if k != null and _nayta_vihje else ""


func _overlay() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 60
	add_child(cl)
	_vihje = Label.new()
	_vihje.add_theme_font_size_override("font_size", 26)
	_vihje.add_theme_color_override("font_color", Color(1, 1, 0.92))
	_vihje.add_theme_constant_override("outline_size", 8)
	_vihje.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_vihje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vihje.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_vihje.offset_left = -400
	_vihje.offset_right = 400
	_vihje.offset_top = -86
	_vihje.offset_bottom = -50
	cl.add_child(_vihje)
	_otsikko = Label.new()
	_otsikko.add_theme_font_size_override("font_size", 18)
	_otsikko.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	_otsikko.add_theme_constant_override("outline_size", 6)
	_otsikko.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_otsikko.position = Vector2(14, 10)
	cl.add_child(_otsikko)


# --- Kamerat -------------------------------------------------------------------------------------------------------

func _peli_kamera() -> void:
	k.walker.activate()
	_nayta_vihje = true
	await _frames(3)


## Yleiskuva huoneesta pelikameran suunnasta (edestä yläviistosta), lähempää kuin pelikamera.
func _yleis(suffix: String, otsikko := "") -> void:
	var r: Rect2 = k.walker.bounds[0]
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	_cam.fov = 50.0
	_cam.global_position = k.to_global(c + Vector3(0, 6.9, 4.6))
	_cam.look_at(k.to_global(c + Vector3(0, 0.25, -0.35)), Vector3.UP)
	_cam.current = true
	_nayta_vihje = false
	await _frames(3)
	await _snap(suffix, otsikko)


func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out


## Hahmon rajaus luiden paikoista (paistettu verkko ei kelpaa AABB:ksi: skinnatun verkon AABB on lepoasennon T-asento).
func _hahmo_aabb(ch: Node3D) -> AABB:
	var out := AABB(ch.to_global(ch.bone_position("pelvis")), Vector3.ZERO)
	for b: String in ["Head", "neck_01", "hand_l", "hand_r", "foot_l", "foot_r", "upperarm_l", "upperarm_r", "calf_l", "calf_r"]:
		out = out.expand(ch.to_global(ch.bone_position(b)))
	out = out.expand(ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.16, 0))
	return out.grow(0.1)


## Vapaasti seisovat kalusteet ja laatikot (esteet lähikuvissa), lukuun ottamatta pidettäviä. Seinäesineet (keittiö,
## pesuallas, naulakko, julisteet) jäävät lähikuviin: kamera on huoneen sisällä, joten ne eivät ole kameran ja kohteen
## välissä. kaikki = myös ne (Asento.views kiertää kohteen 2,7 m:n päästä, seinien takaa).
func _esteet(pida: Array, kaikki := false) -> Array:
	var out := []
	for key: String in k.osat:
		var n: Node3D = k.osat[key]
		if n in pida or not kaikki and (key.begins_with("juliste") or key in ["keittio", "pesuallas", "naulakko"]):
			continue
		out.append(n)
	for ch: Node in k.get_node("Vieraat").get_children():
		if not ch in pida:
			out.append(ch)
	out.append(k.walker)
	return out


## Solmun ja sen lasten näkyvien verkkojen yhteinen AABB (maailmassa); tyhjä, jos verkkoja ei ole.
func _aabb_kaikki(n: Node3D) -> AABB:
	var bb := _aabb(n)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and n.is_visible_in_tree():
		var oma: AABB = n.global_transform * (n as MeshInstance3D).get_aabb()
		bb = oma if bb.size == Vector3.ZERO else bb.merge(oma)
	return bb


## Kameran ja kohteen välissä olevat solmut: solmu peittää jonkin näkösäteen (alkaa 5 cm kamerasta ja päättyy 5 cm
## ennen kohdetta, joten seinä kohteen takana ei ole peittäjä) kohteen rajauslaatikon keskelle, kulmiin tai tahkojen
## keskelle (laatikko 80 %:iin kutistettuna), joten myös kohteen reunan (vieraan jalat) peittävä seinävalaisin löytyy.
## Isot pinnat (seinä, vino katto, kattoparru) peittävät vain, jos ne ovat keskisäteen tiellä: laatikon kulmat ovat
## usein tyhjää tilaa kohteen ympärillä (ullakolla vieraan pään yläpuolinen kulma on vinon katon takana).
## Seinäryhmän pienet esineet (seinävalaisin, kukka, patteri) ovat peittäjiä myös etualalla: kuvassa ja alle puolet
## kohteen lähimmän kulman syvyydestä kamerasta, vaikka ne eivät peittäisi kohdetta (seinävalaisin kuvan alareunassa
## vieraan jalkojen edessä); saman seinän viereinen juliste on kauempana eikä piiloudu. Ehdokkaat: seinäryhmän osat, kalusteet, vieraat ja kävelijä. Kohteet ja niiden lapset ja
## vanhemmat eivät ole peittäjiä. Lähikuvissa nämä piilotetaan kuvan ajaksi (kamera on jo paikallaan).
func _peittajat(from: Vector3, kohde: AABB, kohteet: Array) -> Array:
	var out := []
	var eteen := -_cam.global_transform.basis.z
	var lahin := INF
	for i in 8:
		lahin = minf(lahin, (kohde.get_endpoint(i) - from).dot(eteen))
	var seinat := get_tree().get_nodes_in_group(Kamppa.SEINA_RYHMA)
	var c := kohde.get_center()
	var h := kohde.size * 0.4
	var pisteet: Array[Vector3] = [c]
	for ix in [-1, 1]:
		for iy in [-1, 1]:
			for iz in [-1, 1]:
				pisteet.append(c + Vector3(h.x * ix, h.y * iy, h.z * iz))
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var v := Vector3.ZERO
			v[ax] = h[ax] * sg
			pisteet.append(c + v)
	var janat := []
	for q: Vector3 in pisteet:
		var dq := (q - from).normalized()
		if from.distance_to(q) > 0.15:
			janat.append([from + dq * 0.05, q - dq * 0.05])
	var ehdokkaat: Array = []
	ehdokkaat.append_array(seinat)
	ehdokkaat.append_array(k.osat.values())
	ehdokkaat.append_array(k.get_node("Vieraat").get_children())
	ehdokkaat.append(k.walker)
	for e: Variant in ehdokkaat:
		if not is_instance_valid(e) or not (e as Node3D).is_visible_in_tree() or e in out:
			continue
		var oma := false
		for kn: Node3D in kohteet:
			if e == kn or kn.is_ancestor_of(e) or (e as Node).is_ancestor_of(kn):
				oma = true
		if not oma and _peittaa(e, janat, from, lahin * 0.5 if e in seinat else -1.0):
			out.append(e)
	return out


## Peittääkö solmu jonkin janoista (janat[0] = keskisäde): hahmoilla luiden rajauslaatikko (skinnatun verkon kolmiot
## ovat lepoasennossa), kävelijällä verkkojen rajauslaatikko, muilla verkkojen kolmiot (kalteva katto tai seinä on
## rajauslaatikoltaan koko huoneen sivun kokoinen, joten pelkkä laatikko piilottaisi sen turhaan). Pieni esine, jonka
## rajauslaatikon sisällä kamera on (seinävalaisimen kupu kameran edessä), peittää aina, samoin etualalla oleva pieni
## esine, kun etuala > 0 (esine kuvassa ja syvyydeltään alle etuala kamerasta); iso pinta (laatikon lävistäjä yli 1,5 m) peittää
## vain keskisäteen.
func _peittaa(e: Node3D, janat: Array, cam: Vector3, etuala := -1.0) -> bool:
	if e.has_method("bone_position") or e == k.walker:
		var bb := _hahmo_aabb(e) if e.has_method("bone_position") else _aabb_kaikki(e)
		if bb.size == Vector3.ZERO:
			return false
		for j: Array in janat:
			if bb.intersects_segment(j[0], j[1]):
				return true
		return false
	var mis: Array = e.find_children("*", "MeshInstance3D", true, false)
	if e is MeshInstance3D:
		mis.append(e)
	for mi: MeshInstance3D in mis:
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var gt := mi.global_transform
		var bb: AABB = gt * mi.get_aabb()
		var iso := bb.size.length() > 1.5
		if not iso and bb.grow(0.05).has_point(cam):
			return true
		if not iso and etuala > 0.0:
			var eteen := -_cam.global_transform.basis.z
			for i in 9:
				var q: Vector3 = bb.get_center() if i == 8 else bb.get_endpoint(i)
				var syv := (q - cam).dot(eteen)
				if syv > 0.05 and syv < etuala and _cam.is_position_in_frustum(q):
					return true
		var osuvat := []
		for j: Array in (janat.slice(0, 1) if iso else janat):
			if bb.intersects_segment(j[0], j[1]):
				osuvat.append(j)
		if osuvat.is_empty():
			continue
		var f: PackedVector3Array = mi.mesh.get_faces()
		for t in range(0, f.size() - 2, 3):
			var a := gt * f[t]
			var b := gt * f[t + 1]
			var cc := gt * f[t + 2]
			for j: Array in osuvat:
				if Geometry3D.segment_intersects_triangle(j[0], j[1], a, b, cc) != null:
					return true
	return false


func _piilota(lista: Array) -> Array:
	var piilotetut := []
	for n: Variant in lista:
		if is_instance_valid(n) and (n as Node3D).visible:
			(n as Node3D).visible = false
			piilotetut.append(n)
	return piilotetut


func _palauta(lista: Array) -> void:
	for n: Variant in lista:
		if is_instance_valid(n):
			(n as Node3D).visible = true


## Lähikuva osasta: kamera etupuolelta (solmun +Z), sivulta ja ylhäältä, etäisyys osan koosta. Kamera pidetään
## huoneen sisällä (seinät eivät peitä); jos raja tuo sen lähemmäs, kuvakulma levenee niin, että koko kohde mahtuu.
## mukaan = hahmot, jotka rajataan kohteen kanssa; piiloon = solmut, jotka piilotetaan kuvan ajaksi (esteet).
func _lahi(suffix: String, n: Node3D, sivu := 0.5, ylos := 0.55, vali := 1.0, nayta_vihje := false, mukaan := [],
		piiloon := []) -> void:
	var bb := _aabb(n)
	for ch: Node3D in mukaan:
		bb = bb.merge(_hahmo_aabb(ch))
	var c := bb.get_center()
	var etu: Vector3 = n.global_transform.basis.z
	etu = Vector3(etu.x, 0, etu.z).normalized()
	var oik := etu.cross(Vector3.UP).normalized()
	var r := maxf(bb.size.length() * 0.5, 0.18)
	_cam.fov = 45.0
	var d := r / tan(deg_to_rad(_cam.fov * 0.5)) * 1.05 * vali
	var dir := (etu + oik * sivu + Vector3.UP * ylos).normalized()
	var p := k.to_local(c + dir * d)
	var g: Rect2 = (k.walker.bounds[0] as Rect2).grow(-0.08)
	p.x = clampf(p.x, g.position.x, g.end.x)
	p.z = clampf(p.z, g.position.y, g.end.y)
	_cam.global_position = k.to_global(p)
	_cam.look_at(c, Vector3.UP)
	# Raja toi kameran lähemmäs: sama rajaus leveämmällä kuvakulmalla (kohteen koko ruudulla kuten etäisyydellä d)
	var dist := _cam.global_position.distance_to(c)
	if dist < d * 0.98:
		_cam.fov = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(22.5)) * d / maxf(dist, 0.1))), 20.0, 100.0)
	_cam.current = true
	_nayta_vihje = nayta_vihje
	var kohteet: Array = [n]
	kohteet.append_array(mukaan)
	var lista: Array = piiloon.duplicate()
	lista.append_array(_peittajat(_cam.global_position, bb, kohteet))
	var piilossa := _piilota(lista)
	await _frames(3)
	await _snap(suffix)
	_palauta(piilossa)


# --- Tarkistukset ---------------------------------------------------------------------------------------------------

func _paina() -> void:
	await get_tree().process_frame
	Input.action_press("interact")
	await get_tree().process_frame
	Input.action_release("interact")
	await _frames(2)


func _eff(v: String, kal: Dictionary) -> Dictionary:
	var e := kal.duplicate()
	if v == "gasthaus":
		e["sanky"] = true
		e["poyta"] = true
	if v == "talo":  # omakotitalo: kaikki kalusteet aina
		for key: String in ["sanky", "poyta", "jaakaappi", "nojatuoli"]:
			e[key] = true
	return e


func _kohdat(v: String, kal: Dictionary) -> void:
	var e := _eff(v, kal)
	var odotettu := ["ovi", "sanky", "puhelin"]
	if e["nojatuoli"]:
		odotettu.append("nojatuoli")
	if e["jaakaappi"]:
		odotettu.append("jaakaappi")
	if v == "asema":
		odotettu.append("laatikot")
	if v == "talo":
		odotettu.append_array(["sauna", "tv"])
	if v == "kerrostalo":  # Kajaanin kämppä (V-271)
		odotettu.append("tv")
	odotettu.sort()
	var on: Array = k.spots.keys()
	on.sort()
	var tila := "kalustettu" if kal["sanky"] else "tyhjä"
	_ok(on == odotettu, "%s %s: kohdat %s (odotettu %s)" % [v, tila, on, odotettu])
	for id: String in k.spots:
		_ok(str(k.spots[id][1]) == Kamppa.HINTS[id], "%s %s: kohdan %s vihje '%s'" % [v, tila, id, k.spots[id][1]])
	_ok(k.osat.has("sanky") == e["sanky"] and k.osat.has("patja") == not e["sanky"],
		"%s %s: %s" % [v, tila, "sänky" if k.osat.has("sanky") else "patja lattialla"])
	_ok(k.osat.has("poyta") == e["poyta"], "%s %s: pöytä %s" % [v, tila, k.osat.has("poyta")])
	_ok(k.osat.has("jaakaappi") == e["jaakaappi"], "%s %s: jääkaappi %s" % [v, tila, k.osat.has("jaakaappi")])
	_ok(k.osat.has("nojatuoli") == e["nojatuoli"], "%s %s: nojatuoli %s" % [v, tila, k.osat.has("nojatuoli")])
	_ok(k.osat.has("puhelin"), "%s %s: puhelin aina" % [v, tila])
	_ok(k.osat.has("muuttolaatikko0") and k.osat.has("juliste0"), "%s %s: muuttolaatikot ja juliste" % [v, tila])
	if k.osat.has("puhelin"):
		var ph: Node3D = k.osat["puhelin"]
		var alla: Node3D = k.osat.get("poyta", k.osat.get("puhelinteline"))
		var pinta: float = float(alla.get_meta("pinta_y")) if alla != null else -1.0
		_ok(alla != null and absf(ph.position.y - pinta) < 0.005, "%s %s: puhelin %s päällä (y %.3f, pinta %.3f)" % [v,
			tila, "pöydän" if e["poyta"] else "telineen", ph.position.y, pinta])
	# Piilotettuja jäänteitä ei ole: kalusteita on puussa täsmälleen niin monta kuin pitää
	var n_nt := k.find_children("Nojatuoli*", "Node3D", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size()
	var n_jk := k.find_children("Jaakaappi*", "Node3D", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size()
	_ok(n_nt == (1 if e["nojatuoli"] else 0) and n_jk == (1 if e["jaakaappi"] else 0),
		"%s %s: puussa nojatuoleja %d, jääkaappeja %d" % [v, tila, n_nt, n_jk])


## Peittääkö kävelijä puhelimen nykyiseltä kameralta: näkösäteen (kamerasta kuulokkeeseen) lyhin etäisyys kävelijän
## törmäyskapselin akselista (jalkojen ja pään välillä) ja kapselin säde (m): [etäisyys, säde]. Puhelin näkyy, kun
## etäisyys on säteen yli (kävelijän takana seisova ei peitä, vaikka on kuvassa puhelimen yllä).
func _puhelin_nakyy() -> Array:
	var cam := get_viewport().get_camera_3d()
	var hs: Node3D = (k.osat["puhelin"] as Node3D).get_meta("kuuloke")
	var w: Vector3 = k.walker.global_position
	var r := 0.3
	var h := 1.8
	for cs: Node in k.walker.get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).shape is CapsuleShape3D:
			r = ((cs as CollisionShape3D).shape as CapsuleShape3D).radius
			h = ((cs as CollisionShape3D).shape as CapsuleShape3D).height
	var q := Geometry3D.get_closest_points_between_segments(cam.global_position, hs.global_position,
		w + Vector3(0, r, 0), w + Vector3(0, h - r, 0))
	return [q[0].distance_to(q[1]), r]


## Kävelijä kohtaan, vihje ja toiminto oikealla näppäimellä. kuva = otetaanko pelikamerakuva.
func _kohta(v: String, id: String, kuva: bool) -> void:
	k.walker.position = k.spots[id][0]
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _frames(3)
	var siirtyi: float = Vector2(k.walker.position.x - (k.spots[id][0] as Vector3).x, k.walker.position.z - (k.spots[id][0] as Vector3).z).length()
	_ok(siirtyi < 0.03, "%s: kävelijä pysyy kohdassa %s (siirtymä %.3f m)" % [v, id, siirtyi])
	_ok(k.spot == id and k.hint == str(k.spots[id][1]), "%s: kohdassa %s vihje '%s' (spot %s)" % [v, id, k.hint, k.spot])
	if id == "puhelin":  # pelikamera on päällä (_peli_kamera ennen kohtia)
		var vali := _puhelin_nakyy()
		_ok(vali[0] > vali[1] + 0.05, "%s: kävelijä ei peitä puhelinta pelikameralta kohdassa puhelin (näkösäde %.2f m kävelijän akselista, säde %.2f)" % [v, vali[0], vali[1]])
	if kuva:
		await _snap("%s_kohta_%s" % [v, id], "%s: kävelijä kohdassa %s" % [v, id])
	var a0 := _acted.size()
	var e0 := _exited
	await _paina()
	if id == "ovi":
		_ok(_exited == e0 + 1 and _acted.size() == a0, "%s: E ovella -> exited" % v)
	else:
		_ok(_acted.size() == a0 + 1 and _exited == e0 and _acted.back() == id, "%s: E kohdassa %s -> acted(%s)" % [v, id,
			_acted.back() if _acted.size() > a0 else "-"])


## Leveyshaku ovelta kävelijän omalla törmäyskapselilla (player_walker.gd, säde ja korkeus sen CollisionShape3D:stä)
## 0,1 m:n ruudukossa kävelyrajojen sisällä: jokaisen kohdan pitää olla saavutettavissa, eikä yksikään kohta saa olla
## kalusteen sisällä.
func _saavutettavat(v: String) -> void:
	var r: Rect2 = (k.walker.bounds[0] as Rect2).grow(-0.35)
	var step := 0.1
	var nx := int(floor(r.size.x / step)) + 1
	var nz := int(floor(r.size.y / step)) + 1
	var ss := k.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	var cap_y := 0.9
	for cs: Node in k.walker.get_children():
		if cs is CollisionShape3D and (cs as CollisionShape3D).shape is CapsuleShape3D:
			cap.radius = ((cs as CollisionShape3D).shape as CapsuleShape3D).radius
			cap.height = ((cs as CollisionShape3D).shape as CapsuleShape3D).height
			cap_y = (cs as CollisionShape3D).position.y
			break
	print("KS %s: saavutettavuus kävelijän kapselilla r %.2f, korkeus %.2f" % [v, cap.radius, cap.height])
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [k.walker.get_rid()]
	var vapaa := PackedByteArray()
	vapaa.resize(nx * nz)
	var nvapaa := 0
	for iz in nz:
		for ix in nx:
			q.transform = Transform3D(Basis(), k.to_global(Vector3(r.position.x + ix * step, cap_y, r.position.y + iz * step)))
			var f := ss.intersect_shape(q, 1).is_empty()
			vapaa[iz * nx + ix] = 1 if f else 0
			nvapaa += 1 if f else 0
	var solu := func(p: Vector3) -> Vector2i:
		return Vector2i(clampi(int(round((p.x - r.position.x) / step)), 0, nx - 1), clampi(int(round((p.z - r.position.y) / step)), 0, nz - 1))
	var alku: Vector2i = solu.call(k.spots["ovi"][0])
	var kayty := PackedByteArray()
	kayty.resize(nx * nz)
	var jono: Array[Vector2i] = []
	if vapaa[alku.y * nx + alku.x] == 1:
		jono.append(alku)
		kayty[alku.y * nx + alku.x] = 1
	var n := 0
	while not jono.is_empty():
		var c: Vector2i = jono.pop_back()
		n += 1
		for dd: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c + dd
			if m.x < 0 or m.y < 0 or m.x >= nx or m.y >= nz:
				continue
			var i := m.y * nx + m.x
			if vapaa[i] == 1 and kayty[i] == 0:
				kayty[i] = 1
				jono.append(m)
	print("KS %s: lattiaa vapaana %d / %d ruutua, ovelta saavutettavissa %d" % [v, nvapaa, nx * nz, n])
	for id: String in k.spots:
		var sp: Vector3 = k.spots[id][0]
		q.transform = Transform3D(Basis(), k.to_global(Vector3(sp.x, cap_y, sp.z)))
		var osumat := ss.intersect_shape(q, 4)
		var nimet := osumat.map(func(o: Dictionary) -> String: return str((o["collider"] as Node).get_parent().name))
		_ok(osumat.is_empty(), "%s: kohta %s ei kalusteen sisällä %s" % [v, id, nimet])
		var s: Vector2i = solu.call(sp)
		var lahin := false
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var m := s + Vector2i(dx, dz)
				if m.x >= 0 and m.y >= 0 and m.x < nx and m.y < nz and kayty[m.y * nx + m.x] == 1:
					lahin = true
		_ok(lahin, "%s: kohta %s saavutettavissa ovelta" % [v, id])
		_ok(r.has_point(Vector2(sp.x, sp.z)), "%s: kohta %s kävelyrajojen sisällä" % [v, id])


func _laske(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _laske(ch)
	return c


# --- Vieraat --------------------------------------------------------------------------------------------------------

func _odota_istuu(ch: Node3D) -> bool:
	var t := 0
	while not bool(ch.get_meta("istuu_valmis", false)) and t < 180:
		await get_tree().process_frame
		t += 1
	await _frames(4)
	return bool(ch.get_meta("istuu_valmis", false))


## Vieras istumaan: odottaa tarkennetun asennon, mittaa lantion (ja nojatuolissa selän) raon ja läpimenot ja ottaa kuvat.
func _vieras(v: String, look: Dictionary, where: String, nimi: String, kuvaus: String) -> Node3D:
	var ch: Node3D = k.seat_guest(look, where)
	var valmis: bool = await _odota_istuu(ch)
	var paikka := str(ch.get_meta("kamppa_paikka", ""))
	_ok(valmis and is_instance_valid(ch), "%s: %s %s, asento valmis" % [v, nimi, kuvaus])
	if paikka != "ikkuna":
		await _ei_korjauksia(ch, "%s: %s %s" % [v, nimi, kuvaus])
		_kammenet(ch, "%s: %s %s" % [v, nimi, kuvaus])
	k.walker.visible = false
	var keski: Vector3
	var etu: Vector3
	if paikka == "ikkuna":
		etu = -ch.global_transform.basis.z
		keski = ch.global_position + Vector3(0, 0.9, 0)
		var lapi := Asento.solids(ch, k)
		_ok(lapi == 0, "%s: %s ikkunan luona ei läpimenoja (%d)" % [v, nimi, lapi])
	else:
		var node: Node3D = k.osat["nojatuoli"] if paikka == "nojatuoli" else k.osat.get("sanky", k.osat.get("patja"))
		var d := Seat.of(node)
		var seat_l: Vector3 = k.to_local(node.to_global(d["seat"]))
		etu = node.global_transform.basis * (d["front"] as Vector3)
		etu = Vector3(etu.x, 0, etu.z).normalized()
		var bad := Asento.seat_report(ch, k, seat_l.y, 0.0, k.global_transform.basis.inverse() * etu)
		if paikka == "nojatuoli":
			var bp: Vector3 = k.to_local(node.to_global(d["back"]["p"]))
			var bn: Vector3 = k.global_transform.basis.inverse() * (node.global_transform.basis * (d["back"]["n"] as Vector3))
			bad += Asento.back_report(ch, k, bp, bn)
		_ok(bad == 0, "%s: %s %s, istuma-asento mitoissa (%d poikkeamaa)" % [v, nimi, kuvaus, bad])
		var luut := []
		var bd: Dictionary = d.get("back", {})
		for b: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "thigh_l", "calf_l", "foot_l"]:
			var q: Vector3 = node.to_local(ch.to_global(ch.bone_position(b)))
			var nd := ""
			if not bd.is_empty():
				nd = ", nojaan %.2f" % (q - (bd["p"] as Vector3)).dot(bd["n"])
			luut.append("%s (z %.2f, y %.2f%s)" % [b, q.z, q.y, nd])
		print("KS %s: %s %s, luut kalusteen kehyksessä (etu +Z): %s" % [v, nimi, kuvaus, ", ".join(luut)])
		var lapi := Asento.solids(ch, k)
		_ok(lapi == 0, "%s: %s %s ei mene kalusteen sisään (%d läpimenoa)" % [v, nimi, kuvaus, lapi])
		keski = node.to_global(d["seat"]) + Vector3(0, 0.35, 0) + etu * 0.12
	var kaluste := "ikkuna" if paikka == "ikkuna" else str((k.osat["nojatuoli"] if paikka == "nojatuoli" else k.osat.get("sanky", k.osat.get("patja"))).name).to_lower()
	await _koottu(ch, "kuva_vieras_%s_%s" % [v, kaluste], keski, etu)
	k.walker.visible = true
	return ch


## Asento.views-kooste vieraasta: seinät seinäesineineen (SEINA_RYHMA), muut vieraat, kävelijä ja vapaasti seisovat
## kalusteet ja laatikot piiloon, jotta mikään ei ole kameran ja vieraan välissä (kamera on 2,7 m päässä, osin seinien
## takana). Vieraan oma istuin jää.
func _koottu(ch: Node3D, prefix: String, keski: Vector3, etu: Vector3) -> void:
	var paikka := str(ch.get_meta("kamppa_paikka", ""))
	var pida: Array = [ch]
	if paikka == "nojatuoli":
		pida.append(k.osat["nojatuoli"])
	elif paikka == "sanky":
		pida.append(k.osat.get("sanky", k.osat.get("patja")))
	var lista: Array = []
	lista.append_array(get_tree().get_nodes_in_group(Kamppa.SEINA_RYHMA))
	lista.append_array(_esteet(pida, true))
	var piilossa := _piilota(lista)
	_cam.fov = 45.0
	_cam.current = true
	_nayta_vihje = false
	_otsikko.text = ""
	await Asento.views(_cam, _out, prefix, keski, 1.7, etu, false)
	_palauta(piilossa)


## Istuja pysyy asennossaan ilman ruutukohtaisia korjauksia koko animaatiosyklin ajan: kehon läpimenokorjaus
## (Lapimenot: käsi reiteen, vatsaan tai rintaan) ja nivelrajat (IK, ohitukset) eivät muuta asentoa animaation
## (Sitting_Idle: hengitys ja huojunta) kahdeksassa vaiheessa eivätkä 8 ruudun aikana.
func _ei_korjauksia(ch: Node3D, kuvaus: String) -> void:
	var lk := 0
	var nk := 0
	var ap: AnimationPlayer = ch.get("anim")
	if ap != null and ap.current_animation != "" and ap.current_animation_length > 0.0:
		var t0 := ap.current_animation_position
		for i in 8:
			ap.seek(fposmod(t0 + ap.current_animation_length * i / 8.0, ap.current_animation_length), true)
			ch.refresh_pose()
			lk = maxi(lk, int(ch.get("lapimeno_korjaukset")))
			nk = maxi(nk, int(ch.get("nivel_korjaukset")))
		ap.seek(t0, true)
		ch.refresh_pose()
	for i in 8:
		await get_tree().process_frame
		lk = maxi(lk, int(ch.get("lapimeno_korjaukset")))
		nk = maxi(nk, int(ch.get("nivel_korjaukset")))
	_ok(lk == 0 and nk == 0, "%s, asento ilman ruutukohtaisia korjauksia koko animaation ajan (läpimeno %d, nivelraja %d)" % [kuvaus, lk, nk])


## Kämmenet lepäävät reisillä: kämmenen ja sormien alin rako reiden tai sääriluun pintaan pystysuunnassa (paistetusta
## verkosta kuten Pose._fit_hands) kummallakin kädellä alle 2 cm (ei leijuvia käsiä, kun läpimenokorjaus on viety IK:hon).
func _kammenet(ch: Node3D, kuvaus: String) -> void:
	var leg := Pose.limb_points(ch, ch, ["thigh_l", "thigh_r", "calf_l", "calf_r"])
	if leg.is_empty():
		return
	var raot := []
	for lr: String in ["_l", "_r"]:
		var names := []
		var sk: Skeleton3D = ch.get("skeleton")
		for i in sk.get_bone_count():
			var bn := sk.get_bone_name(i)
			if bn.ends_with(lr) and (bn.begins_with("hand") or bn.begins_with("thumb") or bn.begins_with("index")
					or bn.begins_with("middle") or bn.begins_with("ring") or bn.begins_with("pinky")):
				names.append(bn)
		var gap := INF
		for q in Pose.limb_points(ch, ch, names):
			var top := Pose.top_y(leg, q, 0.03)
			if top > -INF:
				gap = minf(gap, q.y - top)
		raot.append(gap)
	_ok(raot[0] < 0.02 and raot[1] < 0.02, "%s: kämmenet reisillä (rako vasen %.3f m, oikea %.3f m)" % [kuvaus, raot[0], raot[1]])


## Vartalon kallistus taaksepäin (astetta, + = taakse, - = eteen): lantiosta niskaan kasvojen suunnassa.
func _kallistus(ch: Node3D) -> float:
	var v: Vector3 = ch.to_global(ch.bone_position("neck_01")) - ch.to_global(ch.bone_position("pelvis"))
	var face: Vector3 = -ch.global_transform.basis.z
	face = Vector3(face.x, 0, face.z).normalized()
	return rad_to_deg(atan2(v.dot(-face), v.y))


## Nojatuolista siirretty vieras: nojatuolin selkäkulmat ja muut ohitukset poissa (samat ohitukset kuin suoraan paikalle
## istutetulla, avaimet), vartalo pystyssä (istuja ei nojaa taakse tyhjään vaan istuu kuten suoraan istutettu verrokki,
## kal_ref astetta; seisoja seisoo suorassa), ei läpimenoja ja kooste kuvista.
func _siirretty(ch: Node3D, odotettu: String, avaimet: Array, kal_ref: float) -> void:
	var paikka := str(ch.get_meta("kamppa_paikka", ""))
	_ok(paikka == odotettu, "siirretty vieras: paikka %s (odotettu %s)" % [paikka, odotettu])
	var ohitukset: Dictionary = ch.get("_overrides")
	var omat := ohitukset.keys()
	omat.sort()
	var odot := avaimet.duplicate()
	odot.sort()
	_ok(not ch.has_meta("selka_kulmat") and omat == odot,
		"siirretty vieras (%s): nojatuolin selkäkulmat poissa (ohitukset %s, suoraan istutetulla %s)" % [paikka, omat, odot])
	var kal := _kallistus(ch)
	if paikka == "ikkuna":
		_ok(absf(kal) < 10.0, "siirretty vieras seisoo ikkunan luona suorassa (vartalo %.1f astetta)" % kal)
	else:
		_ok(kal < 10.0 and absf(kal - kal_ref) < 4.0, "siirretty vieras istuu sängyllä nojaamatta taakse (vartalo %.1f astetta, suoraan istutettu %.1f)" % [kal, kal_ref])
	k.walker.visible = false
	var lapi := Asento.solids(ch, k)
	_ok(lapi == 0, "siirretty vieras (%s) ei mene kalusteiden sisään (%d)" % [paikka, lapi])
	var etu: Vector3 = -ch.global_transform.basis.z
	var keski := ch.global_position + Vector3(0, 0.9 if paikka == "ikkuna" else 0.6, 0) + Vector3(etu.x, 0, etu.z).normalized() * 0.1
	await _koottu(ch, "kuva_vieras_siirretty_%s" % paikka, keski, etu)
	k.walker.visible = true


# --- Testi ----------------------------------------------------------------------------------------------------------

func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.state = "cutscene"
	main.player.controls_enabled = false
	main.clock_min = 12.0 * 60.0
	main._day_rhythm()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_out = a.substr(7).get_base_dir()
	_overlay()
	_cam = Camera3D.new()
	_cam.name = "TestiKamera"
	main.add_child(_cam)

	k = Kamppa.new()
	k.name = "KamppaTesti"
	k.position = PAIKKA
	main.add_child(k)
	k.exited.connect(func() -> void: _exited += 1)
	k.acted.connect(func(kind: String) -> void: _acted.append(kind))
	k.ensure_built()
	_ok(k.variant == "kiertotie" and k.walker != null and k.spots.has("ovi"), "oletus: kiertotie, kävelijä ja kohdat")
	var runko: Variant = k.walker.get("_body")
	print("KS kävelijän hahmo %s (NIVELRAJA-rivien tunnistukseen)" % (str((runko as Node).name) if runko is Node else "?"))

	# Osat valittavissa kehitysajoon: aja.sh scene kamppa_sisa --osa=vieraat (oletus kaikki)
	var osat: Array = ["variantit", "jaanteet", "lahi", "soitto", "vieraat"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osat = Array(a.substr(6).split(","))
	if "variantit" in osat:
		for v: String in ["kiertotie", "gasthaus", "asema", "talo", "kerrostalo"]:
			await _variantti(v)
	if "jaanteet" in osat:
		await _jaanteet()
	if "lahi" in osat:
		await _lahikuvat()
	if "soitto" in osat:
		await _soitto()
	if "vieraat" in osat:
		await _vieraat()
	_otsikko.text = ""
	print("KS valmis, vikoja %d" % vikoja)


func _variantti(v: String) -> void:
	main.clock_min = 12.0 * 60.0
	main._day_rhythm()
	k.set_variant(v)
	k.set_kalusteet(EI_MITAAN)
	await _frames(6)
	# Sisääntulo: sama painallus, jolla ovesta tultiin, ei vie heti takaisin ulos (enter estää hetken)
	var e0 := _exited
	Input.action_press("interact")
	k.enter("ovi")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("interact")
	await get_tree().process_frame
	Input.action_press("interact")  # toinen painallus heti perään (alle 0,3 s) ei myöskään vie ulos
	await get_tree().process_frame
	Input.action_release("interact")
	await get_tree().process_frame
	_ok(_exited == e0, "%s: sisääntulon painallus ei vie heti ulos" % v)
	_ok(k.variant == v and k.get_node("Huone").get_meta("variantti") == v, "%s: vaihtoehto rakennettu" % v)
	_kohdat(v, EI_MITAAN)
	await _yleis(v + "_tyhja", "%s: tyhjä (patja, puhelin, laatikot)" % v)
	await _peli_kamera()
	await _wait(0.35)
	await _snap(v + "_peli", "%s: pelikamera ovella" % v)
	for id: String in k.spots:
		await _kohta(v, id, false)

	k.set_kalusteet(KAIKKI)
	await _frames(4)
	_kohdat(v, KAIKKI)
	await _yleis(v + "_kalustettu", "%s: kalustettu" % v)
	_saavutettavat(v)
	await _peli_kamera()
	for id: String in k.spots:
		await _kohta(v, id, true)
	# Estoaika: block_interact estää painalluksen, sen jälkeen toimii
	k.walker.position = k.spots["sanky"][0]
	await _frames(3)
	k.block_interact(0.4)
	var a0 := _acted.size()
	await _paina()
	_ok(_acted.size() == a0, "%s: block_interact estää" % v)
	await _wait(0.45)
	await _frames(Kamppa.ESTO_RUUDUT + 1)  # esto kestää myös ruutuina: hitaalla koneella 0,45 s on vain pari ruutua
	await _paina()
	_ok(_acted.size() == a0 + 1, "%s: eston jälkeen toimii" % v)
	# Aamu: enter("sanky") sängyn viereen
	k.leave()
	_ok(not k.active and k.hint == "", "%s: leave" % v)
	k.enter("sanky")
	await _frames(3)
	var sp: Vector3 = k.spots["sanky"][0]
	_ok(Vector2(k.walker.position.x - sp.x, k.walker.position.z - sp.z).length() < 0.05 and k.spot == "sanky",
		"%s: enter(sanky) herättää sängyn viereen" % v)
	# Seinäryhmä: seinät ja kaikki niissä kiinni oleva piiloutuvat kerralla (välianimaatioiden kamerat)
	var seinaesineet := []
	for key: String in ["juliste0", "juliste1", "naulakko", "pesuallas"]:
		if k.osat.has(key):
			seinaesineet.append(k.osat[key])
	var piilossa := _piilota(get_tree().get_nodes_in_group(Kamppa.SEINA_RYHMA))
	var taivasmat := []  # ikkunoiden taivas- ja metsäpinnan materiaalit (kamppa_interior.gd _taivaat)
	for pr: Array in k._taivaat:
		taivasmat.append_array(pr)
	var taivaat := k.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		return m.material_override in taivasmat)
	var tutkittavat: Array = seinaesineet.duplicate()
	tutkittavat.append_array(taivaat)
	var nakyvat := tutkittavat.filter(func(n: Node3D) -> bool: return n.is_visible_in_tree())
	_ok(not seinaesineet.is_empty() and not taivaat.is_empty() and nakyvat.is_empty(),
		"%s: seinäryhmä piilottaa seinäesineet ja ikkunan taivaan (%d esinettä, %d taivasta, näkyviin jäi %d)" % [v, seinaesineet.size(), taivaat.size(), nakyvat.size()])
	_palauta(piilossa)
	# Ilta: seinävalaisimet ja ikkunan takana hämärä
	var taivas_paiva: Color = (taivasmat[0] as StandardMaterial3D).albedo_color if not taivasmat.is_empty() else Color.BLACK
	main.clock_min = 22.5 * 60.0
	main._day_rhythm()
	await _frames(4)
	var taivas_ilta: Color = (taivasmat[0] as StandardMaterial3D).albedo_color if not taivasmat.is_empty() else Color.WHITE
	_ok(taivas_ilta.v < taivas_paiva.v - 0.3, "%s: ikkunan taivas tummuu illalla (kirkkaus %.2f -> %.2f)" % [v, taivas_paiva.v, taivas_ilta.v])
	await _yleis(v + "_ilta", "%s: ilta, seinävalaisimet" % v)
	main.clock_min = 12.0 * 60.0
	main._day_rhythm()


func _jaanteet() -> void:
	k.clear_guests()
	k.set_variant("kiertotie")
	k.set_kalusteet(KAIKKI)
	await _frames(4)
	var n1 := _laske(k)
	var c1 := k.get_child_count()
	k.set_variant("asema")
	k.set_kalusteet(EI_MITAAN)
	await _frames(2)
	k.set_kalusteet({"nojatuoli": true})
	k.set_variant("gasthaus")
	k.set_kalusteet(KAIKKI)
	await _frames(2)
	k.set_variant("kiertotie")
	await _frames(4)
	var n2 := _laske(k)
	_ok(n1 == n2 and k.get_child_count() == c1 and c1 == 4, "vaihdot: ei jäänteitä (solmuja %d -> %d, lapsia %d)" % [n1, n2, k.get_child_count()])
	var vaarat := k.find_children("*", "Node3D", true, false).filter(func(x: Node) -> bool:
		return x.has_meta("variantti") and x.get_meta("variantti") != "kiertotie")
	_ok(vaarat.is_empty(), "vaihdot: vanhan vaihtoehdon solmuja ei puussa (%d)" % vaarat.size())
	# Kalusteet pois ja takaisin: sama määrä solmuja
	k.set_kalusteet(EI_MITAAN)
	await _frames(2)
	k.set_kalusteet(KAIKKI)
	await _frames(4)
	_ok(_laske(k) == n1, "kalusteet pois ja takaisin: ei jäänteitä (%d)" % _laske(k))


func _lahikuvat() -> void:
	k.clear_guests()
	k.set_variant("kiertotie")
	k.set_kalusteet(KAIKKI)
	k.enter("ovi")
	k.walker.visible = false
	await _frames(6)
	await _lahi("lahi_nojatuoli", k.osat["nojatuoli"], 0.6, 0.45, 1.1)
	await _lahi("lahi_sanky", k.osat["sanky"], 0.3, 0.6, 0.9)
	await _lahi("lahi_poyta", k.osat["poyta"], -0.4, 0.7, 1.15)
	await _lahi("lahi_tuoli", k.osat["tuoli0"], 0.6, 0.4, 1.2)
	await _lahi("lahi_jaakaappi", k.osat["jaakaappi"], -0.5, 0.25, 0.9)
	await _lahi("lahi_puhelin", k.osat["puhelin"], 0.3, 0.8, 1.6)
	await _lahi("lahi_keittio", k.osat["keittio"], 0.15, 0.3, 0.75)
	await _lahi("lahi_muuttolaatikot", k.osat["muuttolaatikko0"], 0.4, 0.5, 1.6)
	await _lahi("lahi_julisteet", k.osat["juliste0"], -0.6, 0.1, 1.8)
	k.set_kalusteet(EI_MITAAN)
	await _frames(4)
	await _lahi("lahi_patja", k.osat["patja"], 0.3, 0.7, 0.9)
	await _lahi("lahi_puhelinpoyta", k.osat["puhelinteline"], 0.4, 0.5, 1.6)
	k.set_variant("gasthaus")
	k.set_kalusteet(KAIKKI)
	await _frames(6)
	await _lahi("lahi_gasthaus_pesuallas", k.osat["pesuallas"], 0.4, 0.25, 0.95)
	await _lahi("lahi_gasthaus_sanky", k.osat["sanky"], 0.4, 0.6, 0.9)
	await _lahi("lahi_gasthaus_poyta", k.osat["poyta"], 0.3, 0.5, 1.4)
	await _lahi("lahi_gasthaus_naulakko", k.osat["naulakko"], 0.4, 0.15, 1.2)
	k.set_variant("asema")
	k.set_kalusteet(EI_MITAAN)
	await _frames(6)
	await _lahi("lahi_asema_katko", k.osat["laatikot"], 0.2, 0.45, 0.8)
	await _lahi("lahi_asema_patja", k.osat["patja"], 0.3, 0.6, 0.9)
	await _lahi("lahi_asema_jakkara", k.osat["puhelinteline"], 0.5, 0.5, 1.5)
	k.walker.visible = true


func _soitto() -> void:
	k.set_variant("kiertotie")
	k.set_kalusteet(KAIKKI)
	k.enter("ovi")
	await _frames(4)
	k.walker.position = k.spots["puhelin"][0]
	await _frames(4)
	var ph: Node3D = k.osat["puhelin"]
	var hs: Node3D = ph.get_meta("kuuloke")
	var lepo: Transform3D = hs.transform
	var pl: AudioStreamPlayer3D = ph.get_node("Soittoaani")
	_ok(k.hint == Kamppa.HINTS["puhelin"], "puhelin: vihje ennen soittoa '%s'" % k.hint)
	k.phone_ring(true)
	await _frames(2)
	_ok(k.is_ringing() and k.hint == Kamppa.HINT_SOI and str(k.spots["puhelin"][1]) == Kamppa.HINT_SOI,
		"puhelin soi: vihje '%s'" % k.hint)
	var kupla: Label3D = ph.get_node("SoittoKupla")
	var maxd := 0.0
	var maxr := 0.0
	var soi := false
	var kupla_nakyi := false
	for i in 30:
		await get_tree().process_frame
		maxd = maxf(maxd, hs.transform.origin.distance_to(lepo.origin))
		maxr = maxf(maxr, hs.transform.basis.get_euler().length())
		soi = soi or pl.playing
		kupla_nakyi = kupla_nakyi or kupla.text == Kamppa.SOITTO_KUPLA
	_ok(maxd > 0.015 and maxr > 0.05, "puhelin soi: kuuloke hyppii haarukasta (%.3f m, %.3f rad)" % [maxd, maxr])
	_ok(soi, "puhelin soi: soittoääni soi")
	_ok(kupla_nakyi, "puhelin soi: kupla '%s' puhelimen yllä" % Kamppa.SOITTO_KUPLA)
	# Kuva hetkestä, jolloin kuuloke on koholla
	for i in 60:
		if hs.transform.origin.y - lepo.origin.y > 0.02:
			break
		await get_tree().process_frame
	await _lahi("puhelin_soi", ph, 0.35, 0.55, 1.5, true)
	await _peli_kamera()
	# Pelikamerasta puhelin näkyy: kävelijä ei ole kameran ja kuulokkeen välissä
	var vali := _puhelin_nakyy()
	_ok(vali[0] > vali[1] + 0.05, "puhelin soi: kävelijä ei peitä puhelinta pelikameralta (näkösäde %.2f m kävelijän akselista, säde %.2f)" % [vali[0], vali[1]])
	await _snap("puhelin_soi_peli", "puhelin soi: pelikamera, vihje")
	# Soitto toistuu jaksoittain
	var kierros: int = k._ring_cycle
	await _wait_peli(Kamppa.RING_CYCLE + 0.3)
	_ok(k._ring_cycle > kierros, "puhelin soi: soitto toistuu (jakso %d -> %d)" % [kierros, k._ring_cycle])
	var a0 := _acted.size()
	await _paina()
	_ok(_acted.size() == a0 + 1 and _acted.back() == "puhelin", "puhelin soi: E vastaa (acted puhelin)")
	k.phone_ring(false)
	await _frames(3)
	_ok(not k.is_ringing() and k.hint == Kamppa.HINTS["puhelin"], "puhelin hiljaa: vihje '%s'" % k.hint)
	_ok(hs.transform.origin.distance_to(lepo.origin) < 0.0005 and not pl.playing and kupla.text == "",
		"puhelin hiljaa: kuuloke haarukassa, ääni ja kupla pois")
	# Poistuminen lopettaa soiton (main.gd soittaa uudelleen, kun palataan)
	k.phone_ring(true)
	await _frames(3)
	k.leave()
	await _frames(3)
	_ok(not k.is_ringing() and not pl.playing and kupla.text == "" and hs.transform.origin.distance_to(lepo.origin) < 0.0005,
		"leave lopettaa soiton")
	k.enter("ovi")
	await _frames(2)
	# Soitto kalusteiden vaihdon yli: vihje säilyy, kun puhelin siirtyy pöydältä telineelle
	k.phone_ring(true)
	k.set_kalusteet({"poyta": false})
	await _frames(3)
	_ok(str(k.spots["puhelin"][1]) == Kamppa.HINT_SOI and k.osat.has("puhelinteline"), "puhelin soi telineellä kalusteiden vaihdon jälkeen")
	k.phone_ring(false)
	k.set_kalusteet({"poyta": true})
	await _frames(3)


func _vieraat() -> void:
	var santtu: Dictionary = load("res://scripts/mokki.gd").SANTTU_LOOK
	var helena: Dictionary = load("res://scripts/cutscene.gd").HELENA
	for v: String in ["kiertotie", "gasthaus", "asema", "talo", "kerrostalo"]:
		k.clear_guests()
		k.set_variant(v)
		k.set_kalusteet(KAIKKI)
		k.enter("ovi")
		await _frames(6)
		var s := await _vieras(v, santtu, "nojatuoli", "Santtu", "nojatuolissa")
		var h := await _vieras(v, helena, "sanky", "Helena", "sängyn reunalla")
		_ok(k.guest_at("nojatuoli") == s and k.guest_at("sanky") == h, "%s: vieraat paikoillaan" % v)
		k.walker.position = k.spots["ovi"][0]
		await _yleis("vieraat_%s" % v, "%s: Santtu nojatuolissa, Helena sängyllä" % v)
		var nt: Node3D = k.osat["nojatuoli"]
		await _lahi("vieras_nojatuoli_%s" % v, nt, 0.5, 0.35, 1.1, false, [s], _esteet([nt, s]))
		await _lahi("vieras_nojatuoli_sivu_%s" % v, nt, 6.0, 0.45, 1.0, false, [s], _esteet([nt, s]))
		await _lahi("vieras_sanky_%s" % v, k.osat["sanky"], 0.35, 0.35, 0.9, false, [h], _esteet([k.osat["sanky"], h]))
	# Helena nojatuolissa (main.gd istuttaa Helenan vierailulla nojatuoliin, jos se on): pitkät hiukset ja eri vartalo
	k.clear_guests()
	k.set_variant("kiertotie")
	k.set_kalusteet(KAIKKI)
	await _frames(4)
	var hn := await _vieras("kiertotie_helena", helena, "nojatuoli", "Helena", "nojatuolissa")
	var ntk: Node3D = k.osat["nojatuoli"]
	await _lahi("vieras_nojatuoli_helena_kiertotie", ntk, 0.5, 0.35, 1.1, false, [hn], _esteet([ntk, hn]))
	await _lahi("vieras_nojatuoli_helena_sivu_kiertotie", ntk, 6.0, 0.45, 1.0, false, [hn], _esteet([ntk, hn]))
	# Kiertotie: Helena patjan reunalla, Santtu ikkunan luona, nojatuolin vieras siirtyy, kun tuoli viedään
	k.clear_guests()
	k.set_variant("kiertotie")
	k.set_kalusteet(EI_MITAAN)
	await _frames(4)
	var h2 := await _vieras("kiertotie", helena, "sanky", "Helena", "patjan reunalla")
	await _lahi("vieras_patja_kiertotie", k.osat["patja"], 0.35, 0.4, 0.9, false, [h2], _esteet([k.osat["patja"], h2]))
	var s2 := await _vieras("kiertotie", santtu, "ikkuna", "Santtu", "ikkunan luona")
	_ok(s2.get_meta("kamppa_paikka") == "ikkuna" and s2.get_node("VierasRunko") != null, "ikkunavieras seisoo ikkunan luona")
	await _yleis("vieras_ikkuna_kiertotie", "kiertotie: Helena patjalla, Santtu ikkunan luona")
	k.clear_guests()
	await _frames(2)
	var s3: Node3D = k.seat_guest(santtu, "nojatuoli")
	_ok(s3.get_meta("kamppa_paikka") == "sanky", "nojatuolia ei ole: vieras istuu sängyn reunalle (%s)" % s3.get_meta("kamppa_paikka"))
	await _odota_istuu(s3)
	var s3b: Node3D = k.seat_guest(helena, "nojatuoli")
	_ok(s3b.get_meta("kamppa_paikka") == "ikkuna" and k.guest_at("sanky") == s3,
		"nojatuolia ei ole ja sängyllä istutaan: toinen vieras ikkunan luo (%s)" % s3b.get_meta("kamppa_paikka"))
	# Verrokki: Santtu istutettuna suoraan sängyn reunalle (ohitukset ja vartalon kallistus vertailuun)
	k.clear_guests()
	k.set_kalusteet(KAIKKI)
	await _frames(3)
	var vr0: Node3D = k.seat_guest(santtu, "sanky")
	await _odota_istuu(vr0)
	var verrokki_ohitukset: Dictionary = (vr0.get("_overrides") as Dictionary).duplicate()
	var verrokki_kal := _kallistus(vr0)
	print("KS verrokki: Santtu sängyn reunalla, ohitukset %s, vartalo %.1f astetta" % [verrokki_ohitukset.keys(), verrokki_kal])
	# Nojatuoli viedään: nojatuolin vieras siirtyy sängylle (sänky vapaa)
	k.clear_guests()
	await _frames(2)
	var s4: Node3D = k.seat_guest(santtu, "nojatuoli")
	await _odota_istuu(s4)
	_ok(s4.has_meta("selka_kulmat") and not (s4.get("_overrides") as Dictionary).is_empty(), "nojatuolissa selkä nojaa (ohitukset asetettu)")
	k.set_kalusteet({"nojatuoli": false})
	await _frames(2)
	_ok(is_instance_valid(s4) and k.guest_at("sanky") == s4 and s4.get_meta("kamppa_paikka") == "sanky",
		"nojatuoli viedään: vieras siirtyy sängylle")
	var valmis: bool = await _odota_istuu(s4)
	_ok(valmis, "siirretty vieras istuu")
	await _ei_korjauksia(s4, "siirretty vieras sängyllä")
	await _siirretty(s4, "sanky", verrokki_ohitukset.keys(), verrokki_kal)
	# Nojatuoli viedään, kun sängyllä jo istutaan: nojatuolin vieras siirtyy ikkunan luo seisomaan
	k.clear_guests()
	k.set_kalusteet(KAIKKI)
	await _frames(3)
	var h5: Node3D = k.seat_guest(helena, "sanky")
	await _odota_istuu(h5)
	var s5: Node3D = k.seat_guest(santtu, "nojatuoli")
	await _odota_istuu(s5)
	k.set_kalusteet({"nojatuoli": false})
	await _frames(2)
	_ok(is_instance_valid(s5) and k.guest_at("ikkuna") == s5 and k.guest_at("sanky") == h5,
		"nojatuoli viedään, sängyllä istutaan: vieras siirtyy ikkunan luo")
	await _odota_istuu(s5)
	await _frames(4)
	await _siirretty(s5, "ikkuna", [], 0.0)
	k.clear_guests()
	await _frames(2)
	var vr: Node = k.get_node("Vieraat")
	_ok(vr.get_children().filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).is_empty() and k.guest_at("sanky") == null,
		"clear_guests: vieraat pois")
	_ok(is_instance_valid(h2) == false or h2.is_queued_for_deletion() or h2.get_parent() == null, "clear_guests: vanha vieras vapautettu")
