extends Node3D
## Lehdenjako Kainuun Sanomien talolta (#111 idea 10, main.gd _start_lehdenjako). Pelimaailmassa (CLAUDE.md malli 1):
## lapsi kajaani.gd:n solmulle, pelaaja kulkee omalla kävelijällään (on_foot.gd) Kajaanin keskustassa aamuyöllä.
## Laukussa on kymmenen lehteä ja listalla kahdeksan tilaajaa Kauppakadun talon (Kauppakatu 34) ympärillä: luukku on
## postilaatikko talon seinustalla (vieressä naapurin laatikko, joka ei tilaa lehteä: nimi luetaan kilvestä) ja rappu
## on kerrostalon ovi portaineen. Toiminto jakaa lehden lähimpään laatikkoon tai rappuun. Kello käy 4.10:stä 6.00:aan
## (270 s): sen jälkeen väki herää ja jakamatta jääneet jäävät jakamatta.
## Haitat: rappujen edessä kivetys on kasteesta märkä (lätäkkö): juosten liukastuu, ja päällimmäinen lehti kastuu.
## Kahdella pihalla nukkuu pystykorva ketjussa: juoksuaskelet tai liian läheltä kulkeminen herättävät sen, se
## hyökkää ketjun mitan päähän ja puree lahkeesta (kaatuminen, haukku herättää naapureita = kello hyppää eteenpäin).
## Kävellen ohi pääsee herättämättä. Palkka: 3 mk kuivasta ja 1,50 mk kastuneesta lehdestä, 6 mk lisä, jos kaikki
## kahdeksan on jaettu ennen kuutta, ja 2 mk pois väärään laatikkoon jaetusta.
## Paikat lasketaan talojen pohjista (kartta.json, osoite addr): seinä, jonka edusta on vapaa ja lähinnä osoitteen
## katua (site). Keksittyä: jakelureitti, tilaajat ja nimet, laatikot, raput, koirat ja palkka; Kainuun Sanomien
## jakelusta ei löytynyt lähdettä. Keskustan kerrostaloissa lehti jaettiin oikeasti oven postiluukkuun.
## finished(r): {quit, jaettu, kuivat, kastuneet, vaarat, liukastumiset, puremat, ajoissa, kello, palkka}.

signal finished(r: Dictionary)

const Kyltit := preload("res://scripts/kyltit.gd")
const B := preload("res://scripts/build.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const DOG := preload("res://assets/animals/ShibaInu.glb")

const KS_ADDR := "Kauppakatu 34"
const CLOCK0 := 4.0 * 60.0 + 10.0
const CLOCK1 := 6.0 * 60.0
const DURATION := 270.0     # s: 4.10 -> 6.00
const PAPERS := 10
const REACH := 1.9          # laatikolle
const DOOR_REACH := 2.0     # rapun ovelle (märän kivetyksen päältä)
const RUN_V := 3.0          # tätä nopeampi on juoksua (kävely 2,3, juoksu 5,4 m/s)
const CHAIN := 4.8          # koiran ketju kopilta
const STEPS_D := 0.55       # kynnysportaan syvyys seinästä
## Tilaajat: osoite, talon nimi (jos samalla osoitteella on monta), nimi, laji, rappu tai laatikon kirjain, naapuri.
const TILAAJAT := [
	{"addr": "Pohjolankatu 35", "nimi": "Kemppainen", "laji": "luukku", "kirjain": "A", "naapuri": "Heikkinen", "koira": "MUSTI"},
	{"addr": "Kauppakatu 28", "nimi": "Väisänen", "laji": "rappu", "kirjain": "A"},
	{"addr": "Pohjolankatu 33", "nimi": "Moilanen", "laji": "rappu", "kirjain": "A"},
	{"addr": "Kauppakatu 23", "nimi": "Karjalainen", "laji": "luukku", "kirjain": "B", "naapuri": "Piirainen"},
	{"addr": "Kauppakatu 25", "nimi": "Tolonen", "laji": "rappu", "kirjain": "B"},
	{"addr": "Kauppakatu 30", "nimi": "Kellosepänliike", "laji": "luukku", "kirjain": "A", "naapuri": "Parturi"},
	{"addr": "Kauppakatu 21", "nimi": "Juntunen", "laji": "rappu", "kirjain": "C"},
	{"addr": "Välikatu 19", "nimi": "Leinonen", "laji": "luukku", "kirjain": "B", "naapuri": "Mustonen", "koira": "REKU"},
]
const PAPER := Color(0.9, 0.88, 0.8)

var bot := false
var auto := false       # testi: ei näppäimistöä eikä bottia
var test_speed := -1.0  # testi: kävelijän vauhti koirille ja lätäköille (-1 = oikea)

var K: Node3D
var W: CharacterBody3D
var _boxes: Array = []    # {addr, nimi, laji, tilaaja, done, wet, pos: Vector3, stand: Vector3, paper: Node3D, idx}
var _puddles: Array = []  # {pos: Vector3, r, cd}
var _dogs: Array = []     # {root, anim, kennel: Vector3, home: Vector3, pos: Vector3, st, t, far_t, bark_t, chain, nimi}
var _hud_c: Control
var _tint: ColorRect
var _keys: Control
var _t := 0.0
var _extra := 0.0         # kellon hypyt (min): haukku ja kaatumiset
var _phase := "jako"      # jako, loppu
var _papers := PAPERS
var _wet_next := false
var _vaarat := 0
var _slips := 0
var _bites := 0
var _narr := ""
var _narr_t := 0.0
var _near := -1
var _loppu_t := 0.0
var _loppu_syy := ""
var _ajoissa := false
var _done := false
var _hidden: Array = []
var _bag: Node
var _said_530 := false
var _bot_t := 0.0


## Talon ovi (kajaani.gd _door_for: kadun puoleisen pitkän seinän keskellä) osoitteen mukaan: {wall, out, tan, len}
## tai tyhjä. Samalla osoitteella voi olla monta taloa: ensimmäinen, jonka oven edusta on vapaa.
static func site(k: Node3D, addr: String, bname := "") -> Dictionary:
	for b: Dictionary in k.data.buildings:
		if String(b.get("addr", "")) != addr or (bname != "" and String(b.get("name", "")) != bname):
			continue
		var pts := PackedVector2Array()
		for q: Array in b.pts:
			pts.append(Vector2(q[0], q[1]))
		if pts.size() < 3:
			continue
		var d: Array = k._door_for(pts, 0.0, false)
		var m: Vector2 = d[0]
		var o: Vector2 = d[1]
		# Talolla on oltava oma ovi tässä kohdassa (maamerkeillä, kuten Raatihuoneella, ovet ovat muualla).
		var free := false
		for arr: Array in k._doors_s:
			for t: Transform3D in arr:
				if Vector2(t.origin.x - m.x, t.origin.z - m.y).length() < 0.6:
					free = true
		for dd: float in [1.3, 2.4]:
			if not k._no_building(m + o * dd, 0.6) or k.is_water((m + o * dd).x, (m + o * dd).y):
				free = false
		if not free:
			continue
		var ln := 6.0
		for i in pts.size():
			if ((pts[i] + pts[(i + 1) % pts.size()]) * 0.5).distance_to(m) < 0.05:
				ln = pts[i].distance_to(pts[(i + 1) % pts.size()])
		return {"wall": m, "out": o, "tan": o.orthogonal(), "len": ln}
	return {}


func _ready() -> void:
	add_to_group("esc_lopettaa")
	K = get_parent()
	W = K.walker
	for i in TILAAJAT.size():
		_build_site(i)
	# Aamuyön kadut: ei liikennettä eikä kulkijoita.
	var hide: Array = []
	for c in K.get("cars") if K.get("cars") != null else []:
		hide.append(c)
	for arr_name: String in ["_people", "tori_people"]:
		for e in K.get(arr_name) if K.get(arr_name) != null else []:
			if e is Array and not (e as Array).is_empty():
				hide.append(e[0])
	for n in hide:
		if n is Node3D and is_instance_valid(n) and (n as Node3D).visible:
			(n as Node3D).visible = false
			_hidden.append(n)
	# Lehtilaukku lantiolla ja rullattu lehti kädessä.
	var bag := Node3D.new()
	B.mesh(bag, B.boxm(Vector3(0.14, 0.3, 0.36)), Vector3.ZERO, Color(0.36, 0.38, 0.3))
	B.mesh(bag, B.boxm(Vector3(0.15, 0.1, 0.37)), Vector3(0, 0.11, 0), Color(0.28, 0.3, 0.24))
	for k in 4:
		B.mesh(bag, B.boxm(Vector3(0.022, 0.12, 0.3)), Vector3(-0.045 + k * 0.03, 0.2, 0), PAPER.darkened(0.04 * (k % 2)))
	if W.get("_body") != null:
		_bag = W._body.attach("pelvis", bag, Vector3(-0.24, 0.02, 0.02))
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_tint = ColorRect.new()
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.color = Color(0.16, 0.24, 0.58, 0.3)
	hud.add_child(_tint)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	hud.add_child(_hud_c)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	_say("Kello 4.10. Jakelupäällikkö: \"Kahdeksan tilaajaa, lista on nipun päällä. Kuudelta väki hakee lehtensä.\"", 6.0)


func _exit_tree() -> void:
	for n in _hidden:
		if is_instance_valid(n):
			(n as Node3D).visible = true
	if _bag != null and is_instance_valid(_bag):
		_bag.queue_free()


# --- Rakennus ---------------------------------------------------------------------------------------------------------

## Solmu seinän kohdalle: +Z ulos kadulle, +X seinää pitkin, maan tasossa.
func _frame(wall: Vector2, out: Vector2) -> Node3D:
	var n := Node3D.new()
	var z := Vector3(out.x, 0, out.y)
	var x := Vector3.UP.cross(z).normalized()
	n.transform = Transform3D(Basis(x, Vector3.UP, z), Vector3(wall.x, K.h(wall.x + out.x, wall.y + out.y), wall.y))
	add_child(n)
	return n


func _solid(parent: Node3D, size: Vector3, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	sb.position = pos
	sb.add_child(cs)
	parent.add_child(sb)


func _plate(parent: Node3D, text: String, h: float, pos: Vector3, bg := Color(0.96, 0.96, 0.93), fg := Color(0.08, 0.08, 0.1)) -> Node3D:
	var p := B.sign_plate(parent, text, bg, fg, 0.3, 44, Color(0.2, 0.2, 0.22), "virallinen", {"laji": 1})
	var sc := h / float(p.get_meta("height"))
	Kyltit.skaalaa(p, sc)
	p.position = pos
	# Pieneksi skaalatussa kilvessä teksti jäisi alle millin päähän levystä (välkkyy tai katoaa): 5 mm irti pinnasta.
	for c in p.get_children():
		if c is Label3D:
			(c as Label3D).position.z = signf((c as Label3D).position.z) * (0.015 + 0.005 / sc)
	return p


## Sanomalehti: taitettu nippu, otsikkopalkki ja palstat.
func _newspaper(parent: Node3D, pos: Vector3, rot: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	B.mesh(n, B.boxm(Vector3(0.3, 0.03, 0.22)), Vector3.ZERO, PAPER)
	B.mesh(n, B.boxm(Vector3(0.26, 0.004, 0.035)), Vector3(0, 0.016, -0.075), Color(0.12, 0.12, 0.14))
	for k in 3:
		B.mesh(n, B.boxm(Vector3(0.07, 0.004, 0.11)), Vector3(-0.09 + k * 0.09, 0.016, 0.03), Color(0.55, 0.55, 0.55))
	n.visible = false
	return n


func _build_site(i: int) -> void:
	var d: Dictionary = TILAAJAT[i]
	var st := site(K, String(d.addr), String(d.get("talo", "")))
	if st.is_empty():
		push_warning("Lehdenjako: osoitteelle %s ei löytynyt vapaata seinää." % String(d.addr))
		return
	var wall: Vector2 = st.wall
	var out: Vector2 = st.out
	var half := float(st.len) * 0.5
	var f := _frame(wall, out)
	var num := String(d.addr).substr(String(d.addr).rfind(" ") + 1)
	if String(d.laji) == "luukku":
		# Kaksi laatikkoa tolpissa oven vieressä seinän edessä: tilaaja ja naapuri. Puoli, jolla seinää ja vapaata maata
		# riittää; lyhyellä seinällä laatikot jäävät oven kummallekin puolelle.
		var xs := [1.15, 2.15]
		var side := 0.0
		for sd: float in [1.0, -1.0]:
			var ok := half > 2.6
			for xx: float in xs:
				var q: Vector3 = f.transform * Vector3(sd * xx, 0, 1.4)
				if not K._no_building(Vector2(q.x, q.z), 0.5):
					ok = false
			if ok:
				side = sd
				break
		if side == 0.0:
			xs = [-0.95, 0.95]
			side = 1.0
		var oma := String(d.kirjain)
		var cx := 0.0
		for j in 2:
			var kir := "A" if j == 0 else "B"
			var tilaaja := kir == oma
			var x: float = side * float(xs[j])
			cx += x * 0.5
			var nimi := String(d.nimi) if tilaaja else String(d.naapuri)
			var col := Color(0.17, 0.33, 0.24) if j == 0 else Color(0.42, 0.44, 0.46)
			var bx := Node3D.new()
			bx.position = Vector3(x, 0, 0.45)
			f.add_child(bx)
			B.mesh(bx, B.cyl(0.026, 0.03, 1.02, 8), Vector3(0, 0.51, 0), Color(0.2, 0.2, 0.22))
			B.mesh(bx, B.boxm(Vector3(0.38, 0.27, 0.17)), Vector3(0, 1.15, 0), col)
			B.mesh(bx, B.boxm(Vector3(0.41, 0.03, 0.21)), Vector3(0, 1.295, 0.01), col.darkened(0.25), Vector3(6, 0, 0))
			B.mesh(bx, B.boxm(Vector3(0.3, 0.022, 0.006)), Vector3(0, 1.245, 0.087), Color(0.03, 0.03, 0.04))
			_plate(bx, "%s %s\n%s" % [num, kir, nimi.to_upper()], 0.11, Vector3(0, 1.12, 0.09))
			var paper := _newspaper(bx, Vector3(0, 1.265, 0.15), Vector3(-25, 0, 0))
			_solid(bx, Vector3(0.4, 1.3, 0.2), Vector3(0, 0.65, 0))
			_boxes.append({"addr": "%s %s" % [String(d.addr), kir], "nimi": nimi, "laji": "luukku", "tilaaja": tilaaja, "done": false, "wet": false,
				"pos": f.transform * Vector3(x, 0, 0.45), "stand": f.transform * Vector3(x, 0, 1.4), "paper": paper, "idx": i, "out": out})
		if d.has("koira"):
			# Koppi laatikoiden takana samalla seinustalla, tai oven toisella puolella, jos seinä on lyhyt.
			var kx: float = side * 5.2 if half > 5.9 and xs[0] > 0.0 else -side * clampf(half - 0.7, 2.6, 3.6)
			_build_dog(f, String(d.koira), kx)
	else:
		# Rappu: talon oma ovi (seinän keskellä), sen edessä graniittinen kynnysporras, osoitekilpi oven pielessä ja
		# kasteesta märkä kivetys portaan edessä.
		var top := 0.1
		B.mesh(f, B.boxm(Vector3(1.5, top, STEPS_D)), Vector3(0, top * 0.5, STEPS_D * 0.5 + 0.06), Color(0.56, 0.55, 0.53))
		_solid(f, Vector3(1.5, top, STEPS_D), Vector3(0, top * 0.5, STEPS_D * 0.5 + 0.06))
		var kilpi := "%s %s" % [String(d.addr).to_upper(), String(d.kirjain)] if String(d.kirjain) != "" else String(d.nimi).to_upper()
		_plate(f, kilpi, 0.17, Vector3(1.05, 1.85, 0.07), Color(0.1, 0.2, 0.42), Color(0.96, 0.96, 0.94))
		var paper := _newspaper(f, Vector3(-0.15, top + 0.016, 0.32), Vector3(0, 14, 0))
		var pz := STEPS_D + 1.0
		var pud := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.3, 1.7)
		pud.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.05, 0.07, 0.1, 0.62)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.04
		mat.metallic = 0.4
		pud.material_override = mat
		pud.position = Vector3(0, 0.025, pz)
		pud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(pud)
		_puddles.append({"pos": f.transform * Vector3(0, 0, pz), "r": 1.05, "cd": 0.0})
		_boxes.append({"addr": ("%s %s" % [String(d.addr), String(d.kirjain)]).strip_edges(), "nimi": String(d.nimi), "laji": "rappu", "tilaaja": true,
			"done": false, "wet": false, "pos": f.transform * Vector3(0, 0, 0.3), "stand": f.transform * Vector3(0, 0, pz + 0.2),
			"paper": paper, "idx": i, "out": out})


## Koirankoppi seinän vieressä ja pystykorva ketjussa sen edessä.
func _build_dog(f: Node3D, nimi: String, kx: float) -> void:
	var ken := Node3D.new()
	ken.position = Vector3(kx, 0, 0.75)
	f.add_child(ken)
	var wood := Color(0.62, 0.2, 0.14)
	B.mesh(ken, B.boxm(Vector3(0.85, 0.62, 1.05)), Vector3(0, 0.31, 0), wood)
	for sx: float in [-1.0, 1.0]:
		B.mesh(ken, B.boxm(Vector3(0.62, 0.05, 1.2)), Vector3(sx * 0.23, 0.78, 0), Color(0.2, 0.2, 0.22), Vector3(0, 0, -sx * 38.0))
	B.mesh(ken, B.boxm(Vector3(0.84, 0.3, 0.04)), Vector3(0, 0.74, 0.5), wood.darkened(0.1))
	B.mesh(ken, B.boxm(Vector3(0.36, 0.42, 0.02)), Vector3(0, 0.23, 0.53), Color(0.04, 0.03, 0.03))  # oviaukko
	B.mesh(ken, B.cyl(0.18, 0.18, 0.02, 14), Vector3(0, 0.44, 0.53), Color(0.04, 0.03, 0.03), Vector3(90, 0, 0))
	_plate(ken, nimi, 0.09, Vector3(0, 0.72, 0.535))
	_solid(ken, Vector3(0.9, 0.9, 1.1), Vector3(0, 0.45, 0))
	var root := Node3D.new()
	add_child(root)
	var m: Node3D = DOG.instantiate()
	m.scale = Vector3.ONE * 0.3
	m.rotation.y = PI
	root.add_child(m)
	var anim: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	for an: String in ["Idle", "Gallop", "Walk"]:
		anim.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	var chain := B.mesh(self, B.cyl(0.008, 0.008, 1.0, 5), Vector3.ZERO, Color(0.3, 0.3, 0.32))
	var kennel: Vector3 = f.transform * Vector3(kx, 0, 0.75)
	var home: Vector3 = f.transform * Vector3(kx, 0, 1.9)
	var dg := {"root": root, "anim": anim, "kennel": kennel, "home": home, "pos": home, "st": "", "t": 0.0, "far_t": 0.0, "bark_t": 0.0, "chain": chain,
		"nimi": nimi, "yaw": atan2(-(f.transform.basis.z.x), -(f.transform.basis.z.z))}
	_dogs.append(dg)
	_dog_sleep(dg)
	_place_dog(dg)


func _dog_sleep(dg: Dictionary) -> void:
	dg.st = "nukkuu"
	var a: AnimationPlayer = dg.anim
	a.play("Death")
	a.seek(a.get_animation("Death").length - 0.02, true)
	a.pause()


func _place_dog(dg: Dictionary) -> void:
	var p: Vector3 = dg.pos
	p.y = K.h(p.x, p.z) + 0.02
	(dg.root as Node3D).position = p
	(dg.root as Node3D).rotation.y = float(dg.yaw)
	# Ketju kopin renkaasta kaulaan.
	var a: Vector3 = (dg.kennel as Vector3) + Vector3(0, 0.3, 0)
	a.y = K.h(a.x, a.z) + 0.3
	var b: Vector3 = p + Vector3(0, 0.12 if String(dg.st) == "nukkuu" else 0.3, 0)
	var ch: MeshInstance3D = dg.chain
	var d := b - a
	if d.length() > 0.05:
		var y := d.normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		ch.transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), (a + b) * 0.5)


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _say(t: String, secs := 4.0) -> void:
	_narr = t
	_narr_t = secs


func clock() -> float:
	return CLOCK0 + (CLOCK1 - CLOCK0) * _t / DURATION + _extra


func _speed() -> float:
	return test_speed if test_speed >= 0.0 else absf(float(W.speed))


func _process(delta: float) -> void:
	if _done:
		return
	_narr_t -= delta
	if _phase == "loppu":
		_loppu_t += delta
		if (bot and _loppu_t > 0.8) or (not bot and not auto and _loppu_t > 1.0 and Input.is_action_just_pressed("interact")):
			_end(false)
			return
		_hud_c.queue_redraw()
		return
	_t += delta
	if not bot and not auto and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	var pp := W.position
	# Lähin laatikko tai rappu, johon yltää.
	_near = -1
	var bd := INF
	for i in _boxes.size():
		var bx: Dictionary = _boxes[i]
		var d := Vector2(pp.x - (bx.pos as Vector3).x, pp.z - (bx.pos as Vector3).z).length()
		var o: Vector2 = bx.out
		var front := o.dot(Vector2(pp.x - (bx.pos as Vector3).x, pp.z - (bx.pos as Vector3).z)) > 0.1
		if front and d < (REACH if String(bx.laji) == "luukku" else DOOR_REACH) and d < bd:
			bd = d
			_near = i
	if bot:
		_tick_bot(delta)
	elif not auto and Input.is_action_just_pressed("interact"):
		press()
	_tick_puddles(delta)
	_tick_dogs(delta)
	var c := clock()
	if not _said_530 and c >= 5.5 * 60.0:
		_said_530 = true
		_say("Kello 5.30: ensimmäiset keittiön valot syttyvät.", 3.5)
	_tint.color.a = lerpf(0.3, 0.05, clampf((c - CLOCK0) / (CLOCK1 - CLOCK0), 0.0, 1.0))
	Sfx.aika((CLOCK1 - c) / (CLOCK1 - CLOCK0) * DURATION)
	if c >= CLOCK1:
		_finish("Kello löi kuusi: väki hakee jo lehteään.")
	_update_keys()
	_hud_c.queue_redraw()


## Toiminto: lehti lähimpään laatikkoon tai rappuun.
func press() -> void:
	if _done or _phase != "jako" or _near < 0 or W.is_stunned():
		return
	var bx: Dictionary = _boxes[_near]
	if bool(bx.done):
		_say("%s: lehti on jo jaettu." % String(bx.addr), 2.0)
		return
	if _papers <= 0:
		_say("Laukku on tyhjä.", 2.0)
		return
	_papers -= 1
	(bx.paper as Node3D).visible = true
	bx.done = true
	if not bool(bx.tilaaja):
		_vaarat += 1
		Sfx.palaute("virhe")
		_say("%s (%s) ei tilaa lehteä. Yksi lehti meni hukkaan." % [String(bx.addr), String(bx.nimi)], 3.5)
	else:
		bx.wet = _wet_next
		if _wet_next:
			(bx.paper as Node3D).scale = Vector3(1.0, 0.7, 1.0)
			for mi in (bx.paper as Node3D).get_children():
				if mi is MeshInstance3D and (mi as MeshInstance3D).material_override is StandardMaterial3D:
					var mm := ((mi as MeshInstance3D).material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
					mm.albedo_color = mm.albedo_color.darkened(0.3)
					(mi as MeshInstance3D).material_override = mm
		_wet_next = false
		Sfx.play("paperi", -3.0)
		Sfx.play("step_wood" if String(bx.laji) == "rappu" else "door_close", -12.0, 1.4)
		_say("%s: lehti %s%s." % [String(bx.addr), "rappuun" if String(bx.laji) == "rappu" else "luukkuun", " (kastunut)" if bool(bx.wet) else ""], 2.2)
	if jaettu() >= tilaajia():
		_ajoissa = true
		_finish("Kaikki kahdeksan lehteä on jaettu.")
	elif _papers <= 0:
		_finish("Laukku tyhjeni ennen kuin kaikki tilaajat saivat lehtensä.")


func _tick_puddles(delta: float) -> void:
	var pp := W.position
	for pd: Dictionary in _puddles:
		pd.cd = maxf(0.0, float(pd.cd) - delta)
		var d := Vector2(pp.x - (pd.pos as Vector3).x, pp.z - (pd.pos as Vector3).z).length()
		if d < float(pd.r) and _speed() > RUN_V and float(pd.cd) <= 0.0 and not W.is_stunned():
			pd.cd = 4.0
			_slips += 1
			_wet_next = true
			_extra += 1.5
			var fwd := -W.global_transform.basis.z
			W.stun(Vector3(fwd.x, 0, fwd.z).normalized() * 0.5, 1.8)
			Sfx.play("water", -6.0)
			_say("Liukastuit kasteesta märillä kivillä. Päällimmäinen lehti kastui.", 3.5)


func _tick_dogs(delta: float) -> void:
	var pp := Vector2(W.position.x, W.position.z)
	var running := _speed() > RUN_V
	for dg: Dictionary in _dogs:
		var dp := Vector2((dg.pos as Vector3).x, (dg.pos as Vector3).z)
		var kp := Vector2((dg.kennel as Vector3).x, (dg.kennel as Vector3).z)
		var d := pp.distance_to(dp)
		var dk := pp.distance_to(kp)
		dg.t = float(dg.t) + delta
		var anim: AnimationPlayer = dg.anim
		match String(dg.st):
			"nukkuu":
				if (running and d < 6.5) or d < 1.2:
					dg.st = "hyokkaa"
					dg.t = 0.0
					_extra += 2.0
					anim.play("Gallop", 0.15)
					Sfx.play("dog", 2.0, 1.25)
					_say("%s heräsi %s ja haukkuu koko korttelin hereille." % [String(dg.nimi), "juoksuaskeliin" if d >= 1.2 else "kun kuljit liian läheltä"], 3.5)
			"hyokkaa":
				var to := pp - dp
				var np := dp + to.normalized() * minf(to.length(), 6.5 * delta) if to.length() > 0.01 else dp
				if np.distance_to(kp) > CHAIN:
					np = kp + (np - kp).normalized() * CHAIN
				dg.pos = Vector3(np.x, 0, np.y)
				if to.length() > 0.05:
					dg.yaw = atan2(-to.x, -to.y)
				if np.distance_to(pp) < 0.85 and not W.is_stunned():
					_bites += 1
					_extra += 4.0
					anim.play("Attack", 0.05)
					var away := (pp - kp).normalized()
					W.stun(Vector3(away.x, 0, away.y) * 0.9, 1.5)
					Sfx.play("dog", 4.0, 1.1)
					Sfx.play("grunt", -4.0)
					_say("%s puri lahkeesta. Haukku herätti naapurit: kello käy." % String(dg.nimi), 3.5)
					dg.st = "vahtii"
					dg.t = 0.0
					dg.far_t = 0.0
				elif dk > CHAIN + 0.9:
					dg.st = "vahtii"
					dg.t = 1.0
					dg.far_t = 0.0
					anim.play("Idle", 0.2)
			"vahtii":
				var to2 := pp - dp
				if to2.length() > 0.05:
					dg.yaw = atan2(-to2.x, -to2.y)
				dg.bark_t = float(dg.bark_t) - delta
				if float(dg.bark_t) <= 0.0 and d < 14.0:
					dg.bark_t = 1.1
					Sfx.play("dog", -3.0, randf_range(1.15, 1.35))
				if float(dg.t) > 1.4 and anim.current_animation != "Idle":
					anim.play("Idle", 0.2)
				dg.far_t = float(dg.far_t) + delta if dk > CHAIN + 0.9 else 0.0
				if dk < CHAIN + 0.3 and float(dg.t) > 2.6 and not W.is_stunned():
					dg.st = "hyokkaa"
					anim.play("Gallop", 0.15)
				elif float(dg.far_t) > 7.0:
					dg.pos = dg.home
					dg.yaw = 0.0
					_dog_sleep(dg)
					_say("%s käpertyi takaisin nukkumaan." % String(dg.nimi), 2.5)
		_place_dog(dg)


## Botti: siirtyy suoraan seuraavan tilaajan eteen ja jakaa lehden (ei kävele reittiä).
func _tick_bot(delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0:
		return
	_bot_t = 0.5
	for i in _boxes.size():
		var bx: Dictionary = _boxes[i]
		if bool(bx.tilaaja) and not bool(bx.done):
			if _near == i:
				press()
			else:
				test_speed = 0.0
				W.position = (bx.stand as Vector3) + Vector3(0, 0.3, 0)
				W.velocity = Vector3.ZERO
			return


func tilaajia() -> int:
	return _boxes.filter(func(b: Dictionary) -> bool: return bool(b.tilaaja)).size()


func jaettu() -> int:
	return _boxes.filter(func(b: Dictionary) -> bool: return bool(b.tilaaja) and bool(b.done)).size()


func kastuneet() -> int:
	return _boxes.filter(func(b: Dictionary) -> bool: return bool(b.tilaaja) and bool(b.done) and bool(b.wet)).size()


func palkka() -> float:
	var kuivat := jaettu() - kastuneet()
	return maxf(0.0, 3.0 * kuivat + 1.5 * kastuneet() + (6.0 if _ajoissa else 0.0) - 2.0 * _vaarat)


func result() -> Dictionary:
	return {"quit": false, "jaettu": jaettu(), "tilaajia": tilaajia(), "kuivat": jaettu() - kastuneet(), "kastuneet": kastuneet(), "vaarat": _vaarat,
		"liukastumiset": _slips, "puremat": _bites, "ajoissa": _ajoissa, "kello": clock(), "palkka": palkka()}


func _finish(syy: String) -> void:
	if _phase == "loppu":
		return
	_phase = "loppu"
	_loppu_syy = syy
	_loppu_t = 0.0
	W.controls_enabled = false
	W.velocity = Vector3.ZERO
	Sfx.palaute("voitto" if _ajoissa and _vaarat == 0 else "onnistuminen")
	_update_keys()


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


func _update_keys() -> void:
	if not _hud_c.visible:
		_keys.set_text("")
		return
	if _phase == "loppu":
		_keys.set_text("%s jatka" % Settings.cap("interact"))
		return
	var teko := "jaa lehti"
	if _near >= 0:
		var bx: Dictionary = _boxes[_near]
		teko = "lehti %s: %s · %s" % ["rappuun" if String(bx.laji) == "rappu" else "luukkuun", String(bx.addr), String(bx.nimi)]
	_keys.set_text("%s %s   %s juokse   %s lopeta" % [Settings.cap("interact"), teko, Settings.cap("sprint"), Settings.cap("mount")])


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.86), radius := 10, border := Color(1, 1, 1, 0.16)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(2)
	_hud_c.draw_style_box(sb, r)


func _hhmm(m: float) -> String:
	var mm := int(minf(m, CLOCK1))
	return "%d.%02d" % [mm / 60, mm % 60]


## Lähin jakamaton tilaaja: [indeksi, etäisyys].
func nearest_open() -> Array:
	var best := -1
	var bd := INF
	for i in _boxes.size():
		var bx: Dictionary = _boxes[i]
		if bool(bx.tilaaja) and not bool(bx.done):
			var d := Vector2(W.position.x - (bx.pos as Vector3).x, W.position.z - (bx.pos as Vector3).z).length()
			if d < bd:
				bd = d
				best = i
	return [best, bd]


func _draw_hud() -> void:
	var sz := _hud_c.size
	var cream := Color(0.95, 0.94, 0.88)
	var gold := Color(1.0, 0.9, 0.6)
	var c := clock()
	# Tila: kello, väen herääminen ja laukku.
	var sr := Rect2(14, 12, 336, 84)
	_panel(sr)
	_text("LEHDENJAKO · KAINUUN SANOMAT", sr.position + Vector2(12, 24), 16, gold)
	_text("Kello %s" % _hhmm(c), sr.position + Vector2(12, 50), 17, cream)
	var tr := Rect2(sr.position + Vector2(112, 37), Vector2(150, 14))
	_hud_c.draw_rect(tr, Color(0.2, 0.2, 0.22))
	var f := clampf((c - CLOCK0) / (CLOCK1 - CLOCK0), 0.0, 1.0)
	_hud_c.draw_rect(Rect2(tr.position, Vector2(tr.size.x * f, tr.size.y)), Color(0.4, 0.6, 0.95).lerp(Color(1.0, 0.6, 0.25), f))
	_text("6.00", Vector2(tr.end.x + 8, sr.position.y + 50), 14, cream)
	_text("Lehtiä laukussa %d%s" % [_papers, "   päällimmäinen kastunut" if _wet_next else ""], sr.position + Vector2(12, 74), 14, cream)
	# Tilaajalista.
	var subs: Array = _boxes.filter(func(b: Dictionary) -> bool: return bool(b.tilaaja))
	var lr := Rect2(14, 104, 336, 30.0 + subs.size() * 23.0)
	_panel(lr)
	_text("Tilaajat %d/%d" % [jaettu(), subs.size()], lr.position + Vector2(12, 21), 14, gold)
	var no: Array = nearest_open()
	for i in subs.size():
		var bx: Dictionary = subs[i]
		var y := lr.position.y + 44.0 + i * 23.0
		var box := Rect2(lr.position.x + 12, y - 13, 14, 14)
		_hud_c.draw_rect(box, cream, false, 1.5)
		var col := cream
		if bool(bx.done):
			col = Color(0.55, 0.8, 0.55) if not bool(bx.wet) else Color(0.6, 0.7, 0.9)
			_hud_c.draw_polyline(PackedVector2Array([box.position + Vector2(2, 7), box.position + Vector2(6, 12), box.position + Vector2(13, 1)]), col, 2.5)
		elif int(no[0]) >= 0 and _boxes[int(no[0])] == bx:
			col = gold
		var laji := String(bx.laji) if not bool(bx.done) else ("kastui" if bool(bx.wet) else "jaettu")
		_text("%s · %s (%s)" % [String(bx.addr), String(bx.nimi), laji], Vector2(lr.position.x + 34, y), 14, col)
	if _narr_t > 0.0 and _narr != "" and _phase != "loppu":
		var nw := minf(sz.x - 60.0, _font().get_string_size(_narr, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 44.0)
		nw = minf(nw, sz.x - 378.0)
		var nr := Rect2(364.0 + (sz.x - 378.0 - nw) * 0.5, 14, nw, 38)
		_panel(nr, Color(0.06, 0.07, 0.09, 0.9), 8, gold)
		var fs := 18 if _font().get_string_size(_narr, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 30.0 < nw else 15
		_text(_narr, nr.position + Vector2(0, 26), fs, cream, nw, HORIZONTAL_ALIGNMENT_CENTER)
	if _phase == "jako" and int(no[0]) >= 0:
		# Suuntanuoli lähimmälle jakamattomalle tilaajalle (ylös = suoraan edessä).
		var bx2: Dictionary = _boxes[int(no[0])]
		var d := Vector2((bx2.pos as Vector3).x - W.position.x, (bx2.pos as Vector3).z - W.position.z)
		var yaw := W.rotation.y
		var fw := Vector2(-sin(yaw), -cos(yaw))
		var rt := Vector2(cos(yaw), -sin(yaw))
		var ang := atan2(d.dot(rt), d.dot(fw))
		var cr := Rect2(sz.x * 0.5 - 150.0, sz.y - 132.0, 300.0, 62.0)
		_panel(cr, Color(0.05, 0.06, 0.08, 0.88), 10)
		var ac := cr.position + Vector2(34, 31)
		var pts := PackedVector2Array()
		for q: Vector2 in [Vector2(0, -19), Vector2(13, 12), Vector2(0, 5), Vector2(-13, 12)]:
			pts.append(ac + q.rotated(ang))
		_hud_c.draw_colored_polygon(pts, gold)
		_text(String(bx2.addr), cr.position + Vector2(70, 26), 16, cream)
		_text("%s · %d m" % [String(bx2.nimi), int(float(no[1]))], cr.position + Vector2(70, 48), 14, Color(0.8, 0.85, 0.95))
	if _phase == "loppu":
		var cw := 620.0
		var er := Rect2(maxf((sz.x - cw) * 0.5, 364.0 + (sz.x - 378.0 - cw) * 0.5), sz.y * 0.26, cw, 236.0)  # tilaajalistan oikealle puolelle
		_panel(er, Color(0.05, 0.06, 0.08, 0.94))
		_text("LEHDET JAETTU" if _ajoissa else "JAKO JÄI KESKEN", er.position + Vector2(0, 40), 24, gold, cw, HORIZONTAL_ALIGNMENT_CENTER)
		var rows: Array[String] = [_loppu_syy, "Jaettu %d/%d (kastuneita %d), vääriin laatikoihin %d · kello %s" % [jaettu(), tilaajia(), kastuneet(), _vaarat, _hhmm(c)],
			"Liukastumisia %d · koiran puremia %d" % [_slips, _bites], "Palkka %s mk" % String.num(palkka(), 2).replace(".", ","), "",
			"Jakelupäällikkö: \"Taukohuoneen sohva on vapaa. Nuku siinä aamuun.\""]
		for i in rows.size():
			_text(rows[i], er.position + Vector2(0, 76 + i * 28.0), 17, Color(0.9, 0.9, 0.9) if i < 4 else Color(0.75, 0.85, 1.0), cw, HORIZONTAL_ALIGNMENT_CENTER)


# --- Testi ------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"t": _t, "phase": _phase, "kello": clock(), "papers": _papers, "near": _near, "jaettu": jaettu(), "vaarat": _vaarat, "slips": _slips,
		"bites": _bites, "wet_next": _wet_next, "narr": _narr}


func boxes() -> Array:
	return _boxes


func dogs() -> Array:
	return _dogs


func puddles() -> Array:
	return _puddles


func set_hud(v: bool) -> void:
	_hud_c.visible = v
	_tint.visible = v


func skip_time(secs: float) -> void:
	_t += secs


func press_end() -> void:
	if _phase == "loppu":
		_end(false)
