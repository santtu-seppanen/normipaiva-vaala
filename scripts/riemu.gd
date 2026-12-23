extends Node
## Paikalla olevien hahmojen riemu minipelin ratkaisuhetkellä, voimakkuus onnistumisen mukaan (docs/minipelien-grafiikka.md):
##   0 = pelkkä nyökkäys (hävinnyt vastustaja), 1 = nyökkäys ja muutama taputus (kelpo suoritus), 2 = taputukset (hyvä), 3 = tuuletus ja sitten taputukset (voitto, ennätys).
## Käyttö: `Riemu.juhli(self, [santtu, joni], 2)`. Ei koske animaatioon eikä paikkaan: vain käsivarret (IK) ja pää, joten
## toimii seisovalle ja istuvalle. Käsi, jossa on esine tai jota peli jo ohjaa, jätetään rauhaan: yhdellä vapaalla kädellä
## tuuletetaan nyrkki, ilman vapaata kättä nyökätään.
## Pelissä ei ole taputusanimaatiota (animaatiokirjastossa vain Dance ja Jump), siksi liike lasketaan tässä.

const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const HYVA := 2
const HUIPPU := 3
const TUULETUS_S := 1.5  # tason 3 alku: kädet ylhäällä tai nyrkki
const NOUSU_S := 0.22  # kädet asentoon ja takaisin
const KAMMEN := 0.026  # ranteen etäisyys keskitasosta, kun kämmenet ovat vastakkain (testi: riemu.gd mittaa raon)

var _h: Array = []
var _t := 0.0
var _kesto := 3.0
var _taso := 2


## Riemu käyntiin. aani: aplodit tason mukaan (yksi tai kaksi taputtajaa hiljempaa). Palauttaa solmun, joka poistuu itse.
static func juhli(peli: Node, hahmot: Array, taso: int, kesto := 3.0, aani := true) -> Node:
	for vanha in peli.get_children():  # uusi hetki korvaa saman hahmon vanhan
		if vanha.has_meta("riemu"):
			vanha.call("_pois", hahmot)
	var r: Node = (load("res://scripts/riemu.gd") as GDScript).new()
	r.set_meta("riemu", true)
	r._taso = clampi(taso, 0, 3)
	r._kesto = 1.3 if taso <= 1 else kesto
	for i in hahmot.size():
		var ch: Variant = hahmot[i]
		if ch is Node3D and is_instance_valid(ch) and ch.get("skeleton") != null:
			r._lisaa(ch, i)
			var ilm: Node = ch.get_node_or_null("Ilmeet")  # vain valmiit kasvot: uusien rakentaminen nykisi juuri huipulla
			if ilm != null:
				ilm.hetki("nauru" if taso >= 3 else "hymy", r._kesto + 0.8, 1.0 if taso > 0 else 0.4)
	peli.add_child(r)
	if OS.has_environment("RIEMU_KUVAT") and not r._h.is_empty():
		r._kuvaa.call_deferred(OS.get_environment("RIEMU_KUVAT"), String((peli.get_script() as Script).resource_path).get_file().get_basename())
	if aani and not r._h.is_empty():
		var sfx := peli.get_node_or_null("/root/Sfx")
		if sfx != null and taso >= 2:
			sfx.play("aplodit", (-6.0 if taso >= 3 else -11.0) - (5.0 if hahmot.size() <= 2 else 0.0))
	return r


func _lisaa(ch: Node3D, i: int) -> void:
	var vapaat: Array[String] = []
	for lr: String in ["_r", "_l"]:
		var vapaa: bool = not ch.has_grip(lr)
		for k: String in ch._ik:
			if String((ch._ik[k] as Array)[1]) == "lowerarm" + lr:
				vapaa = false
		if vapaa:
			vapaat.append(lr)
	var sr: Vector3 = ch.bone_position("upperarm_r")
	var sl: Vector3 = ch.bone_position("upperarm_l")
	var kasi: float = sr.distance_to(ch.bone_position("lowerarm_r")) + (ch.bone_position("lowerarm_r") as Vector3).distance_to(ch.bone_position("hand_r"))
	_h.append({"ch": ch, "vapaat": vapaat, "sr": sr, "sl": sl, "l": kasi, "vaihe": fposmod(i * 0.37, 1.0), "tahti": 3.1 + fposmod(i * 0.61, 0.9),
		"viive": fposmod(i * 0.13, 0.35), "ele": "nyrkki" if i % 2 == 1 else "kadet", "nyrkki": "", "paa": not ch._overrides.has("neck_01")})


func _process(delta: float) -> void:
	_t += delta
	var elossa := false
	for h in _h:
		if is_instance_valid(h.ch):
			_ohjaa(h, _t - float(h.viive))
			elossa = true
	if not elossa or _t > _kesto + 0.4 + NOUSU_S:
		_lopeta()


func _ohjaa(h: Dictionary, t: float) -> void:
	var ch: Node3D = h.ch
	if t <= 0.0:
		return
	h.sr = ch.bone_position("upperarm_r")  # olkapäät elävät animaation mukana (hyppy, istuminen)
	h.sl = ch.bone_position("upperarm_l")
	var vapaita: int = h.vapaat.size()
	if (_taso <= 1 or vapaita < 2) and h.paa:
		ch.set_override("neck_01", Vector3.RIGHT, -0.22 * maxf(sin(clampf(t / 0.9, 0.0, 1.0) * TAU), 0.0))
	if vapaita == 0 or _taso == 0 or (vapaita == 1 and _taso < 3):
		return
	if vapaita == 1:
		var loppu := minf(_kesto, TUULETUS_S * 1.5)
		if t < loppu:
			_nyrkki(h, t, smoothstep(0.0, NOUSU_S, t) * (1.0 - smoothstep(loppu - NOUSU_S, loppu, t)), h.vapaat[0])
		elif h.nyrkki != "":
			_kasi_vapaaksi(h, h.vapaat[0])
		return
	var w := smoothstep(0.0, NOUSU_S, t) * (1.0 - smoothstep(_kesto - NOUSU_S, _kesto, t))
	var tuulettaa := _taso == 3 and t < TUULETUS_S
	if tuulettaa and h.ele == "nyrkki":
		_nyrkki(h, t, w, "_r")
	elif tuulettaa:
		_kadet_ylos(h, t, w)
	else:
		if h.nyrkki != "":
			_nyrkki_auki(h)
		_taputa(h, t, w, smoothstep(TUULETUS_S, TUULETUS_S + 0.25, t) if _taso == 3 else 1.0)


## Kämmenet vastakkain rinnan edessä. Kädet lähestyvät hitaammin kuin loittonevat, ja jokaisella on oma tahti.
func _taputa(h: Dictionary, t: float, w: float, siirtyma: float) -> void:
	var rako := KAMMEN + 0.085 * pow(absf(sin((t + float(h.vaihe)) * float(h.tahti) * PI)), 0.8)
	for lr: String in ["_r", "_l"]:
		var mista := Vector3.INF
		var paino := w
		if siirtyma < 1.0:
			if h.ele == "nyrkki" and lr == "_l":  # vasen nousee lepoasennosta, oikea tulee nyrkistä
				paino = w * siirtyma
			else:
				var olka: Vector3 = h.sr if lr == "_r" else h.sl
				mista = olka + Vector3(signf(olka.x) * 0.16, -0.02, -0.52) * float(h.l) if h.ele == "nyrkki" else _ylhaalla(h, lr, 0.0)
		_taputuskasi(h.ch, lr, h.sr, h.sl, h.l, rako, paino, mista, siirtyma, h.ele == "kadet")


static func _taputuskasi(ch: Node3D, lr: String, sr: Vector3, sl: Vector3, l: float, rako: float, w: float, mista: Vector3, siirtyma: float, ylhaalta := false) -> void:
	var olka := sr if lr == "_r" else sl
	var puoli := signf(olka.x)
	var kohde := (sr + sl) / 2.0 + Vector3(0, -0.2, -0.62) * l + Vector3(puoli * rako, 0, 0)
	var napa := Vector3(puoli * 0.2, -0.6, 0.0)
	if mista != Vector3.INF:
		kohde = mista.lerp(kohde, siirtyma)
		if ylhaalta:  # kyynärpää kääntyy sivulta alas samaa tahtia kuin käsi laskeutuu
			napa = Vector3(puoli * 0.6, 0.1, -0.1).lerp(napa, siirtyma)
	_kasi(ch, lr, kohde, olka + napa,
		Pose.palm_basis(ch, lr, Vector3(-puoli * 0.1, 0.72, -0.62), Vector3(-puoli, 0, -0.05)), w)


func _ylhaalla(h: Dictionary, lr: String, pumppu: float) -> Vector3:
	var olka: Vector3 = h.sr if lr == "_r" else h.sl
	return olka + Vector3(signf(olka.x) * 0.3, 0.84 + 0.07 * pumppu, -0.16) * float(h.l)


## Molemmat kädet ylös, kämmenet eteen, pieni pumppaus.
func _kadet_ylos(h: Dictionary, t: float, w: float) -> void:
	for lr: String in ["_r", "_l"]:
		var olka: Vector3 = h.sr if lr == "_r" else h.sl
		var puoli := signf(olka.x)
		_kasi(h.ch, lr, _ylhaalla(h, lr, sin(t * 13.0)), olka + Vector3(puoli * 0.6, 0.1, -0.1),
			Pose.palm_basis(h.ch, lr, Vector3(puoli * 0.15, 1.0, -0.1), Vector3(0, 0, -1)), w)


## "Jes!": nyrkki olkapään eteen ylös ja napakasti alas, kyynärpää koukussa.
func _nyrkki(h: Dictionary, t: float, w: float, lr: String) -> void:
	if h.nyrkki == "":
		h.nyrkki = lr
		var g: Dictionary = Ote.solve(h.ch, lr, 0.018)
		if g.has("rots"):
			h.ch.set_grip(lr, g.rots)
	var isku := smoothstep(0.32, 0.46, fposmod(t, 0.75)) * (1.0 - smoothstep(0.62, 0.75, fposmod(t, 0.75)))
	var olka: Vector3 = h.sr if lr == "_r" else h.sl
	var puoli := signf(olka.x)
	var kohde: Vector3 = olka + Vector3(puoli * 0.12, 0.42, -0.5).lerp(Vector3(puoli * 0.16, -0.02, -0.52), isku) * float(h.l)
	_kasi(h.ch, lr, kohde, olka + Vector3(puoli * 0.3, -0.5, -0.05),
		Pose.palm_basis(h.ch, lr, Vector3(0, 1, -0.12), Vector3(-puoli, 0, 0.25)), w)


func _nyrkki_auki(h: Dictionary) -> void:
	if is_instance_valid(h.ch) and h.nyrkki != "":
		h.ch.clear_grip(h.nyrkki)
	h.nyrkki = ""


static func _kasi(ch: Node3D, lr: String, kohde: Vector3, napa: Vector3, kanta: Basis, w: float) -> void:
	var k := "riemu" + lr
	ch.set_ik(k, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde, napa)
	ch.set_ik_orient(k, kanta, 1.0)
	ch.set_ik_weight(k, w)
	if not (ch.has_grip(lr)):
		ch.set_open_hand(lr, 0.85 * w, true)


func _kasi_vapaaksi(h: Dictionary, lr: String) -> void:
	if h.nyrkki == lr:
		_nyrkki_auki(h)
	h.ch.clear_ik_chain("riemu" + lr)
	h.ch._open.erase(lr)
	h.ch._thumb_flat.erase(lr)


func _vapauta(h: Dictionary) -> void:
	if not is_instance_valid(h.ch):
		return
	for lr: String in h.vapaat:
		_kasi_vapaaksi(h, lr)
	if h.paa:
		h.ch._overrides.erase("neck_01")


## Nämä hahmot pois tästä riemusta (uusi hetki alkoi).
func _pois(hahmot: Array) -> void:
	for h in _h:
		if h.ch in hahmot:
			_vapauta(h)
	_h = _h.filter(func(h: Dictionary) -> bool: return not (h.ch in hahmot))


func _lopeta() -> void:
	set_process(false)
	queue_free()


func _exit_tree() -> void:
	for h in _h:
		_vapauta(h)
	_h.clear()


## Testi (RIEMU_KUVAT=<kansio>): kuva jokaisesta huippuhetkestä kesken riemun, myös kun kohtaus ei itse kuvaa sitä.
func _kuvaa(kansio: String, peli: String) -> void:
	DirAccess.make_dir_recursive_absolute(kansio)
	var tunnus := "%s_t%d_%d" % [peli, _taso, Engine.get_process_frames()]
	for v: Array in [[0.7, "a"], [1.5, "b"]]:
		while is_inside_tree() and _t < float(v[0]):
			await get_tree().process_frame
		if not is_inside_tree():
			return
		await RenderingServer.frame_post_draw
		if is_inside_tree():
			get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [kansio, tunnus, v[1]])
			_rajaus(tunnus + String(v[1]))


## Testi: missä juhlijat ovat ruudulla (pää, jalat ja pituus kuvapisteinä), jotta tuloslaatikon päällekkäisyys näkyy numeroina.
func _rajaus(tunnus: String) -> void:
	for h in _h:
		if not is_instance_valid(h.ch):
			continue
		var nakyma: Viewport = h.ch.get_viewport()  # osa peleistä piirtyy omaan SubViewportiin (sotku)
		var kam := nakyma.get_camera_3d()
		if kam == null:
			continue
		var ruutu := nakyma.get_visible_rect()
		var paa: Vector3 = h.ch.to_global(h.ch.bone_position("Head") if h.ch.skeleton.find_bone("Head") >= 0 else (h.sr + h.sl) / 2.0 + Vector3(0, 0.25, 0))
		if kam.is_position_behind(paa):
			print("RIEMU rajaus %s: kameran takana" % tunnus)
			continue
		var a := kam.unproject_position(paa)
		var b := kam.unproject_position(h.ch.global_position)
		print("RIEMU rajaus %s: pää (%d, %d) %s, pituus %d px, ruutu %dx%d" % [tunnus, a.x, a.y, "ruudulla" if ruutu.has_point(a) else "RUUDUN ULKONA",
			absf(b.y - a.y), ruutu.size.x, ruutu.size.y])


## Jatkuva taputus pelin omaan tahtiin (soittokunnan yleisö): auki 0 = kämmenet vastakkain, 1 = auki. Kutsutaan joka
## ruudulla; lopuksi taputus_pois.
static func taputus(ch: Node3D, auki: float) -> void:
	var sr: Vector3 = ch.bone_position("upperarm_r")
	var sl: Vector3 = ch.bone_position("upperarm_l")
	var l: float = sr.distance_to(ch.bone_position("lowerarm_r")) + (ch.bone_position("lowerarm_r") as Vector3).distance_to(ch.bone_position("hand_r"))
	for lr: String in ["_r", "_l"]:
		_taputuskasi(ch, lr, sr, sl, l, KAMMEN + 0.085 * auki, 1.0, Vector3.INF, 1.0)


static func taputus_pois(ch: Node3D) -> void:
	for lr: String in ["_r", "_l"]:
		ch.clear_ik_chain("riemu" + lr)
		ch._open.erase(lr)
		ch._thumb_flat.erase(lr)
