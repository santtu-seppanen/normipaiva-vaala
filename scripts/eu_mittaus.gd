extends Node3D
## EU-tukihakemus Kaisuan tilalla (#111 idea 2): peltolohkojen mittaus pelimaailmassa. Lapsi kaisua.gd:n solmulle
## (Kaisuan tila, ei toinen tila), tila tallessa kaisua_tila.gd:n eu-sanakirjassa.
## Kulku: isäntä kaivaa pöydälle EU-lomakkeen (kaisua.gd talk_choose "eu") ja antaa nipun merkkipaaluja. Pelaaja kiertää
## pellon reunaa jalan ja lyö paalun (toiminto) jokaiseen kulmaan; paalujen väliin vedetään merkkinauha. Kun paaluja on
## vähintään kolme ja pelaaja palaa ensimmäiselle, toiminto sulkee lohkon, ja ala lasketaan paalujen monikulmiosta
## (kengännauhakaava). Oikaisu kulmasta pienentää alaa ja metsän tai tien puolelle mittaaminen kasvattaa sitä. Soittokello
## poistaa viimeisimmän paalun tai avaa suljetun lohkon uudelleen. Lomake täytetään isännän kanssa (eu_lomake_game.gd),
## ja maaseutusihteerin kirje tulee seuraavana päivänä (tulos): ilmoitettu ala verrataan pellon oikeaan alaan.
## Keksittyä: lomake, mittaustapa (paalut ja nauha), sallitut poikkeamat ja isännän palkkio. Vuonna 1995 viljelijät
## ilmoittivat lohkojen alat itse; tarkkaa menettelyä ei ole tarkistettu lähteestä.

const B := preload("res://scripts/build.gd")

const EDGE_R := 6.0      # paalun saa lyödä näin läheltä pellon reunaa (m)
const CLOSE_R := 4.0     # lohko suljetaan näin läheltä ensimmäistä paalua
const KASVIT := ["nurmi", "ohra", "kaura", "kesanto"]
const SALLITTU := 0.03   # ilmoitetun alan poikkeama, jonka valvonta hyväksyy
const HYLKY := 0.10      # tätä suurempi ylitys hylkää lohkon
const PALKKA := {"ok": 15.0, "ali": 8.0, "ali_iso": 4.0, "yli": 6.0, "kasvi": 5.0, "hylatty": 0.0, "puuttuu": 0.0}
const BONUS := 20.0

var K: Node3D
var _nodes := {}        # pellon indeksi -> Node3D (paalut ja nauhat)
var _hud: Control
var _seen_t := 0.0      # logic() kutsuttu äskettäin (käyttöliittymä näkyy vain jalan tilalla)
var _edge := {}         # viimeisin lähin reuna: {fi, d, sisalla}
var _nippu: Node
var _nippu_owner: Node3D
var hud_on := true      # testit: lähikuvat ilman käyttöliittymää


func _ready() -> void:
	K = get_parent()
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	_hud.visible = false
	layer.add_child(_hud)
	add_to_group("viestin_este")
	for fi in fields():
		_rebuild(fi)


func eu() -> Dictionary:
	return K.tila.eu


func state() -> String:
	return String(eu().get("tila", ""))


func fields() -> Array:
	var out: Array = []
	for pe in K.pellot:
		out.append(int(pe.index))
	return out


func _pelto(fi: int) -> Node3D:
	for pe in K.pellot:
		if int(pe.index) == fi:
			return pe
	return null


func stakes(fi: int) -> Array:
	return (eu().get("paalut", {}) as Dictionary).get(fi, [])


func closed(fi: int) -> bool:
	return bool((eu().get("suljettu", {}) as Dictionary).get(fi, false))


func open_field() -> int:
	return int(eu().get("auki", -1))


static func poly_area(pts: Array) -> float:
	var a := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5


static func poly_len(pts: Array, loop: bool) -> float:
	var l := 0.0
	for i in pts.size() - (0 if loop else 1):
		l += (pts[i] as Vector2).distance_to(pts[(i + 1) % pts.size()])
	return l


func true_area(fi: int) -> float:
	return poly_area(Array(_pelto(fi).poly))


func true_crop(fi: int) -> String:
	return "nurmi" if String(K.tila.defs[fi].kind) == "heina" else "ohra"


## Mitatut lohkot: indeksi -> {m2, piiri, paaluja, nimi}.
func measured() -> Dictionary:
	var out := {}
	for fi in fields():
		if closed(fi):
			var s := stakes(fi)
			out[fi] = {"m2": poly_area(s), "piiri": poly_len(s, true), "paaluja": s.size(), "nimi": _pelto(fi).field_name(), "pts": s}
	return out


## Lähin pellon reuna pisteestä: {fi, d, sisalla}.
func nearest_edge(p: Vector2) -> Dictionary:
	var best := {"fi": -1, "d": INF, "sisalla": false}
	for pe in K.pellot:
		var poly: PackedVector2Array = pe.poly
		for i in poly.size():
			var c := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
			var d := p.distance_to(c)
			if d < float(best.d):
				best = {"fi": int(pe.index), "d": d, "sisalla": Geometry2D.is_point_in_polygon(p, poly)}
	return best


## Jalan tilalla (kaisua.gd _logic_body): palauttaa ohjerivin tai tyhjän.
func logic(walker: Node3D, p: Vector3, e: bool, q: bool) -> String:
	if state() != "mittaus":
		_carry(null)
		return ""
	_seen_t = 0.4
	_carry(walker)
	var p2 := Vector2(p.x, p.z)
	_edge = nearest_edge(p2)
	var auki := open_field()
	if auki >= 0:
		var s := stakes(auki)
		var nimi: String = _pelto(auki).field_name()
		if q and not s.is_empty():
			s.pop_back()
			if s.is_empty():
				eu().auki = -1
			_rebuild(auki)
			Sfx.nappi("poiminta", -3.0)
			return "Paalu pois."
		if s.size() >= 3 and p2.distance_to(s[0]) < CLOSE_R:
			if e:
				_close(auki)
				return ""
			return "%s Sulje lohko: %s, %d paalua, noin %s" % [Settings.cap("interact"), nimi, s.size(), ha_text(poly_area(s))]
		if int(_edge.fi) == auki and float(_edge.d) < EDGE_R:
			if e:
				_add_stake(auki, p2)
				return ""
			return "%s Lyö paalu (%s, %d.)  ·  %s poista viimeisin" % [Settings.cap("interact"), nimi, s.size() + 1, Settings.cap("bell")]
		return "%s kesken: %d paalua. Kierrä reunaa ja palaa ensimmäiselle paalulle." % [nimi, s.size()]
	var fi := int(_edge.fi)
	if fi < 0 or float(_edge.d) > EDGE_R:
		return ""
	var nimi2: String = _pelto(fi).field_name()
	if closed(fi):
		if q:
			(eu().suljettu as Dictionary).erase(fi)
			(eu().paalut as Dictionary).erase(fi)
			_rebuild(fi)
			Sfx.nappi("poiminta", -3.0)
			return "%s: paalut kerätty, mittaa uudelleen." % nimi2
		return "%s mitattu: %s  ·  %s mittaa uudelleen" % [nimi2, ha_text(poly_area(stakes(fi))), Settings.cap("bell")]
	if e:
		eu().auki = fi
		_add_stake(fi, p2)
		return ""
	return "%s Lyö ensimmäinen paalu (%s)" % [Settings.cap("interact"), nimi2]


static func ha_text(m2: float) -> String:
	return ("%.2f ha" % (m2 / 10000.0)).replace(".", ",")


func _add_stake(fi: int, p2: Vector2) -> void:
	if not eu().has("paalut"):
		eu().paalut = {}
	var d: Dictionary = eu().paalut
	if not d.has(fi):
		d[fi] = []
	(d[fi] as Array).append(p2)
	_rebuild(fi)
	Sfx.play("vasara", 0.0)
	Sfx.play("rattle", -14.0, 1.3)


func _close(fi: int) -> void:
	if not eu().has("suljettu"):
		eu().suljettu = {}
	(eu().suljettu as Dictionary)[fi] = true
	eu().auki = -1
	_rebuild(fi)
	Sfx.palaute("onnistuminen")
	var s := stakes(fi)
	K.message.emit("%s mitattu: %s (%d paalua, piiri %d m). Mitattu %d/%d lohkoa." % [_pelto(fi).field_name(), ha_text(poly_area(s)), s.size(),
		roundi(poly_len(s, true)), measured().size(), fields().size()], 5.0)


func _g(p2: Vector2, up := 0.0) -> Vector3:
	return Vector3(p2.x, K._gy(p2.x, p2.y) + up, p2.y)


## Paalut ja nauhat pellolle tilan mukaan.
func _rebuild(fi: int) -> void:
	if _nodes.has(fi) and is_instance_valid(_nodes[fi]):
		(_nodes[fi] as Node3D).queue_free()
	var root := Node3D.new()
	add_child(root)
	_nodes[fi] = root
	var s := stakes(fi)
	for i in s.size():
		_stake(root, s[i], i == 0)
	var n := s.size() if closed(fi) else s.size() - 1
	for i in n:
		_tape(root, s[i], s[(i + 1) % s.size()])


## Merkkipaalu: rima, punainen pää ja kuitunauhan pätkä. Ensimmäisessä on keltainen pää (lohko suljetaan sille).
func _stake(root: Node3D, p2: Vector2, first: bool) -> void:
	var n := Node3D.new()
	n.position = _g(p2)
	n.rotation.y = fposmod(p2.x * 1.7 + p2.y * 0.9, TAU)
	root.add_child(n)
	B.mesh(n, B.boxm(Vector3(0.045, 1.3, 0.03)), Vector3(0, 0.6, 0), Color(0.78, 0.66, 0.44), Vector3(0, 0, 2.5))
	B.mesh(n, B.boxm(Vector3(0.05, 0.2, 0.035)), Vector3(-0.025, 1.17, 0), Color(0.95, 0.8, 0.1) if first else Color(0.85, 0.12, 0.1), Vector3(0, 0, 2.5))
	B.mesh(n, B.boxm(Vector3(0.3, 0.07, 0.006)), Vector3(0.13, 1.02, 0), Color(0.92, 0.3, 0.1), Vector3(0, 0, -28))
	B.mesh(n, B.boxm(Vector3(0.22, 0.07, 0.006)), Vector3(0.09, 0.98, 0.012), Color(0.95, 0.95, 0.92), Vector3(0, 0, -52))


## Merkkinauha paalulta toiselle maaston mukaan (enintään 10 m pätkissä, metrin korkeudella).
func _tape(root: Node3D, a: Vector2, b: Vector2) -> void:
	var l := a.distance_to(b)
	var k := maxi(1, ceili(l / 10.0))
	for i in k:
		var p := a.lerp(b, float(i) / k)
		var q := a.lerp(b, float(i + 1) / k)
		var sag := 0.0 if i == 0 else -0.12
		var sag2 := 0.0 if i == k - 1 else -0.12
		var t := B.tube(root, _g(p, 1.0 + sag), _g(q, 1.0 + sag2), 0.012, Color(0.92, 0.3, 0.1) if i % 2 == 0 else Color(0.95, 0.95, 0.92))
		if t is GeometryInstance3D:
			(t as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Paalunippu selässä mittauksen ajan.
func _carry(walker: Node3D) -> void:
	if walker == _nippu_owner and (walker == null or (_nippu != null and is_instance_valid(_nippu))):
		return
	if _nippu != null and is_instance_valid(_nippu):
		_nippu.queue_free()
	_nippu = null
	_nippu_owner = walker
	if walker == null or walker.get("_body") == null:
		return
	# Neljä rimaa narulla nipussa vinosti selässä (kärjet oikean olan yli), ei lankkua: rimat erillään ja eri kulmissa.
	var n := Node3D.new()
	var nippu := Node3D.new()
	nippu.rotation_degrees = Vector3(0, 0, -32)
	n.add_child(nippu)
	for i in 4:
		var rima := Node3D.new()
		rima.position = Vector3(-0.06 + i * 0.04, 0.0, 0.012 * (i % 2))
		rima.rotation_degrees = Vector3(0, 0, [-3.0, 1.5, -1.0, 3.5][i])
		nippu.add_child(rima)
		B.mesh(rima, B.boxm(Vector3(0.026, 0.82, 0.02)), Vector3.ZERO, Color(0.78, 0.66, 0.44).darkened(0.06 * (i % 3)))
		B.mesh(rima, B.boxm(Vector3(0.028, 0.12, 0.022)), Vector3(0, 0.35, 0), Color(0.85, 0.12, 0.1))
	for sy: float in [-0.14, 0.12]:
		B.mesh(nippu, B.boxm(Vector3(0.17, 0.018, 0.05)), Vector3(0, sy, 0.006), Color(0.6, 0.5, 0.32))
	_nippu = walker._body.attach("spine_03", n, Vector3(0.0, 0.02, 0.15))


func _process(delta: float) -> void:
	_seen_t -= delta
	var show := hud_on and _seen_t > 0.0 and state() == "mittaus"
	if show != _hud.visible:
		_hud.visible = show
	if show:
		_hud.queue_redraw()
	elif _seen_t < -1.0 and _nippu_owner != null:
		_carry(null)


func _exit_tree() -> void:
	if _nippu != null and is_instance_valid(_nippu):
		_nippu.queue_free()


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

func _panel(r: Rect2) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.09, 0.84)
	sb.set_corner_radius_all(10)
	sb.border_color = Color(1, 1, 1, 0.16)
	sb.set_border_width_all(2)
	_hud.draw_style_box(sb, r)


## Lohkolistan paikka: päivän tilapalkkien alla (stat_bars.gd: y 36–126).
func _lista_rect() -> Rect2:
	return Rect2(_hud.size.x - 364.0, 136.0, 350.0, 62.0 + fields().size() * 23.0)


## Ruutuviesti väistää listaa (main.gd _msg_reunoista, V-751).
func viestin_este() -> Rect2:
	return _lista_rect() if _hud != null and _hud.is_visible_in_tree() else Rect2()


func _draw_hud() -> void:
	var f: Font = ThemeDB.fallback_font
	var cream := Color(0.95, 0.94, 0.88)
	var gold := Color(1.0, 0.9, 0.6)
	var fl := fields()
	var r := _lista_rect()
	_panel(r)
	_hud.draw_string(f, r.position + Vector2(12, 23), "EU-TUKIHAKEMUS · LOHKOJEN MITTAUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, gold)
	for i in fl.size():
		var fi: int = fl[i]
		var y := r.position.y + 47.0 + i * 23.0
		var s := stakes(fi)
		var txt := "mittaamatta"
		var col := cream
		if closed(fi):
			txt = "%s · piiri %d m" % [ha_text(poly_area(s)), roundi(poly_len(s, true))]
			col = Color(0.55, 0.8, 0.55)
		elif open_field() == fi:
			txt = "%d paalua, matkaa %d m" % [s.size(), roundi(poly_len(s, false))]
			col = gold
		var box := Rect2(r.position.x + 12, y - 12, 13, 13)
		_hud.draw_rect(box, cream, false, 1.5)
		if closed(fi):
			_hud.draw_polyline(PackedVector2Array([box.position + Vector2(2, 7), box.position + Vector2(5, 11), box.position + Vector2(12, 1)]), col, 2.5)
		_hud.draw_string(f, Vector2(r.position.x + 33, y), "%s: %s" % [_pelto(fi).field_name(), txt], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)
	var y2 := r.position.y + 49.0 + fl.size() * 23.0
	var line := "Pellon reunalle on matkaa."
	if not _edge.is_empty() and float(_edge.d) < 60.0:
		var d := float(_edge.d)
		line = "%s (%s): reunaan %s m, %s" % [_pelto(int(_edge.fi)).field_name(), true_crop(int(_edge.fi)), ("%.1f" % d).replace(".", ","),
			"pellolla" if bool(_edge.sisalla) else "ulkopuolella"]
	_hud.draw_string(f, Vector2(r.position.x + 12, y2), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.6, 0.9, 0.6) if not _edge.is_empty() and float(_edge.d) < 1.0 else Color(0.8, 0.85, 0.95))


# --- Lomake ja tulos --------------------------------------------------------------------------------------------------

## Lomake jätetty: ilmoitus = indeksi -> {kasvi, ha}.
func jata(ilmoitus: Dictionary, day: int) -> void:
	eu().ilmoitus = ilmoitus
	eu().tila = "jatetty"
	eu().paiva = day
	eu().auki = -1
	_carry(null)


## Valvonnan tulos lohkoittain: [{fi, nimi, tulos, ha, oikea_ha, ero, kasvi, oikea_kasvi, palkka}] ja summa.
func tulos() -> Dictionary:
	var rows: Array = []
	var sum := 0.0
	var kaikki := true
	var ilm: Dictionary = eu().get("ilmoitus", {})
	for fi in fields():
		var oikea := true_area(fi) / 10000.0
		var row := {"fi": fi, "nimi": _pelto(fi).field_name(), "oikea_ha": oikea, "oikea_kasvi": true_crop(fi), "ha": 0.0, "ero": -1.0, "kasvi": "", "tulos": "puuttuu"}
		if ilm.has(fi):
			var ha := float(ilm[fi].ha)
			var ero := ha / oikea - 1.0
			row.ha = ha
			row.ero = ero
			row.kasvi = String(ilm[fi].kasvi)
			if ero > HYLKY:
				row.tulos = "hylatty"
			elif row.kasvi != row.oikea_kasvi:
				row.tulos = "kasvi"
			elif ero > SALLITTU:
				row.tulos = "yli"
			elif ero < -HYLKY:
				row.tulos = "ali_iso"
			elif ero < -SALLITTU:
				row.tulos = "ali"
			else:
				row.tulos = "ok"
		row.palkka = float(PALKKA[row.tulos])
		sum += float(row.palkka)
		if String(row.tulos) != "ok":
			kaikki = false
		rows.append(row)
	if kaikki:
		sum += BONUS
	return {"rivit": rows, "palkka": sum, "kaikki": kaikki}


## Kirjeen sisältö lyhyesti (isännän repliikki, kaisua.gd talk_hello).
func kirje(t: Dictionary) -> String:
	var parts: Array[String] = []
	for row: Dictionary in t.rivit:
		var pros := ("%+d %%" % roundi(float(row.ero) * 100.0))
		match String(row.tulos):
			"ok":
				parts.append("%s hyväksytty" % row.nimi)
			"ali", "ali_iso":
				parts.append("%s ilmoitettu liian pienenä (%s): tukea jää saamatta" % [row.nimi, pros])
			"yli":
				parts.append("%s ilmoitettu liian suurena (%s): tukea leikataan" % [row.nimi, pros])
			"hylatty":
				parts.append("%s hylätty, ala ylittyi valvonnassa (%s)" % [row.nimi, pros])
			"kasvi":
				parts.append("%s: kasvi väärin (lomakkeessa %s, pellolla %s)" % [row.nimi, row.kasvi, row.oikea_kasvi])
			"puuttuu":
				parts.append("%s puuttuu hakemuksesta kokonaan" % row.nimi)
	return ", ".join(parts) + "."
