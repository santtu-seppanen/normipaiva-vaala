extends Node
## Hoikankankaan varuskunta (retki_varuskunta.gd) kuvina ilman muuta maailmaa: portti, kasarmit, keskusrakennukset, kentät, metsä,
## ampumarata ja esikunta. Valmis noin minuutissa (pelin kautta: scene varuskunta).
## Ajo: tools/testit/aja.sh tscn tools/testit/varuskunta_kuvat.tscn [--vain=kasarmi,metsa] [--talot=150785216,...]
## --talot: talot tunnuksen (OSM) mukaan kummaltakin pitkältä sivulta (rinteessä ylä- ja alapuoli).
## Tarkistaa samalla, ettei puita ole teillä, taloissa eikä kentillä eikä yksikään ikkuna tai ovi ole maan alla (TESTI VIKA) ja kertoo puiden määrän ja rakennusajan.

const Ruutu := preload("res://tools/testit/ruutu.gd")
## nimi: [kamera (Kajaanin kehys x, z), korkeus maasta, kohde (x, z), kohteen korkeus maasta, fov]
const PAIKAT := {
	"portti": [Vector2(-1008, 1998), 1.8, Vector2(-1112, 2010), 2.5, 60.0],
	"kasarmi1_keha": [Vector2(-1336, 2226), 1.8, Vector2(-1400, 2180), 6.0, 60.0],
	"kasarmi1_lahi": [Vector2(-1392, 2208), 1.8, Vector2(-1404, 2178), 5.0, 60.0],
	"kasarmi1_ikkunat": [Vector2(-1398, 2200), 4.5, Vector2(-1408, 2180), 5.5, 35.0],
	"teltta": [Vector2(-1445, 2295), 1.7, Vector2(-1452, 2292), 1.3, 45.0],
	"teltta_sivu": [Vector2(-1449, 2299), 1.7, Vector2(-1452, 2292), 1.3, 45.0],
	"teltta_taka": [Vector2(-1458, 2288), 2.2, Vector2(-1452, 2292), 1.4, 45.0],
	"teltta_ovi": [Vector2(-1448.2, 2292.2), 1.6, Vector2(-1452, 2292), 0.9, 60.0],
	"kasarmi1_ovi_a": [Vector2(-1478, 2243), 1.7, Vector2(-1485, 2228), 2.0, 65.0],
	"kasarmi_paaty": [Vector2(-1306, 2112), 1.8, Vector2(-1335, 2135), 6.0, 65.0],
	"tykistokasarmi": [Vector2(-1420, 2290), 1.8, Vector2(-1486, 2320), 6.0, 60.0],
	"sotilaskoti": [Vector2(-1360, 2240), 1.8, Vector2(-1290, 2195), 4.0, 60.0],
	"heikinhalli": [Vector2(-1180, 2200), 1.8, Vector2(-1215, 2225), 5.0, 65.0],
	"kentta": [Vector2(-1130, 2090), 4.0, Vector2(-1080, 2180), 0.0, 65.0],
	"metsa": [Vector2(-1180, 2330), 1.7, Vector2(-1130, 2370), 3.0, 65.0],
	"metsa_lahi": [Vector2(-1040, 2420), 1.7, Vector2(-1070, 2440), 1.0, 65.0],
	"rata": [Vector2(-1414, 2264), 1.7, Vector2(-1300, 2324), 1.0, 60.0],
	"paloasema_piha": [Vector2(-1270, 2612), 1.8, Vector2(-1250, 2588), 8.0, 65.0],
	"paloasema_ovet": [Vector2(-1251, 2602), 1.7, Vector2(-1243.5, 2596), 2.2, 65.0],
	"paloasema_kaakko": [Vector2(-1222, 2614), 1.8, Vector2(-1238, 2592), 8.0, 65.0],
	"paloasema_lansi": [Vector2(-1290, 2588), 1.8, Vector2(-1258, 2576), 7.0, 65.0],
	"paloasema_ylapiha": [Vector2(-1218, 2577), 1.8, Vector2(-1238, 2576), 4.0, 75.0],
	"paloasema_ovi": [Vector2(-1230, 2550), 1.8, Vector2(-1240, 2562), 3.0, 75.0],
	"esikunta": [Vector2(-1138, 1936), 1.8, Vector2(-1112, 1898), 3.5, 60.0],
	"terveysasema": [Vector2(-985, 2318), 1.8, Vector2(-1025, 2350), 4.0, 65.0],
	"ilmasta": [Vector2(-1180, 2420), 130.0, Vector2(-1360, 2200), 0.0, 60.0],
}

var _out := "user://varuskunta"
var _vain := PackedStringArray()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			_vain = a.trim_prefix("--vain=").split(",", false)
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	_aja.call_deferred()


func _aja() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.68, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.7
	we.environment = env
	add_child(we)
	var aurinko := DirectionalLight3D.new()
	aurinko.rotation_degrees = Vector3(-42, 150, 0)  # etelälounaasta: kehän puoleiset julkisivut valossa
	aurinko.shadow_enabled = true
	aurinko.light_energy = 0.6  # OpenGL lisää varjollisen valon sRGB:nä: 1.0 palaa puhki
	add_child(aurinko)
	var t0 := Time.get_ticks_msec()
	var kartta := "res://scripts/retki_varuskunta.gd"
	var talot := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kartta="):
			kartta = a.trim_prefix("--kartta=")
		elif a.begins_with("--talot="):
			talot = a.trim_prefix("--talot=").split(",", false)
	var k: Node3D = load(kartta).new()
	add_child(k)
	print("VARUSKUNTA rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	var vikoja := _tarkista(k) + _aukot(k)
	vikoja += (load("res://tools/testit/kiertosuunta.gd").varjottomat(k, k.data.buildings) as Array).size()
	var cam := Camera3D.new()
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	for id: String in talot:
		for b: Dictionary in k.data.buildings:
			if str(int(b.id)) == id:
				await _talo(k, cam, id, b)
	for nimi: String in PAIKAT:
		if not talot.is_empty() and _vain.is_empty():
			break
		if not _vain.is_empty() and not Array(_vain).any(func(v: String) -> bool: return nimi.begins_with(v)):
			continue
		var p: Array = PAIKAT[nimi]
		cam.fov = p[4]
		cam.look_at_from_position(k.kp(p[0], p[1]), k.kp(p[2], p[3]))
		for i in 12:  # metsän lähilohkot rakentuvat muutamassa ruudussa
			await get_tree().process_frame
		(await Ruutu.otos(self)).save_png("%s/%s.png" % [_out, nimi])
	print("VARUSKUNTAKUVAT: %s" % ("OK" if vikoja == 0 else "%d vikaa" % vikoja))
	get_tree().quit(0 if vikoja == 0 else 1)


## Talo kummaltakin pitkältä sivulta 16 m:n päästä ja lähempää vinosti seinän viertä.
func _talo(k: Node3D, cam: Camera3D, id: String, b: Dictionary) -> void:
	var pts := PackedVector2Array()
	for q in b.pts:
		pts.append(Vector2(q[0], q[1]))
	var ob: Dictionary = k._obb(pts)
	var c: Vector2 = ob.center
	var ax: Vector2 = ob.ax
	var sz: Vector2 = ob.size
	for s: int in [-1, 1]:
		var ulos := ax.orthogonal() * s
		for n in 2:
			var kohde := c + ulos * sz.y / 2.0 + ax * (sz.x * (0.1 if n == 0 else -0.05))
			var kam := c + ulos * (sz.y / 2.0 + (20.0 if n == 0 else 7.0)) - ax * (sz.x * (0.12 if n == 0 else 0.3))
			cam.fov = 70.0 if n == 0 else 60.0
			cam.look_at_from_position(k.kp(kam, 2.2 if n == 0 else 1.7), k.kp(kohde, 3.0 if n == 0 else 1.5))
			for i in 12:
				await get_tree().process_frame
			(await Ruutu.otos(self)).save_png("%s/talo_%s_%s%d.png" % [_out, id, "a" if s < 0 else "b", n])


## Ikkunat, ovet ja porraskäytävien ikkunat maan päällä: aukon alareuna vähintään AUKKO_VARA maanpinnasta koko leveydeltä.
const AUKKO_VARA := {"ikkuna": 0.15, "ovi": -0.02}

func _aukot(k: Node3D) -> int:
	var viat := {}  # talo -> [pahin, määrä, laji, kohta]
	var n := {"ikkuna": 0, "ovi": 0}
	var aukot: Array = []  # [laji, alareunan keskikohta, sivusuunta, puolileveys, ulos]
	for i in k._win.size():
		var t: Transform3D = k._win[i]
		var koko: Vector3 = k._win_koko[i]
		aukot.append(["ikkuna", t.origin - Vector3(0, koko.y / 2.0, 0), t.basis.x.normalized(), koko.x / 2.0, t.basis.z.normalized()])
	for t: Transform3D in k._doors:
		aukot.append(["ovi", t.origin, t.basis.x.normalized(), 0.55, t.basis.z.normalized()])
	for a: Array in aukot:
		n[a[0]] += 1
		var vara := INF
		for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for d: float in [0.1, 0.6]:
				var q: Vector3 = (a[1] as Vector3) + (a[2] as Vector3) * (a[3] * u) + (a[4] as Vector3) * d
				vara = minf(vara, q.y - k.h(q.x, q.z))
		if vara >= AUKKO_VARA[a[0]]:
			continue
		var kohta := Vector2(a[1].x, a[1].z) + (k.CENTER as Vector2) - Vector2(a[4].x, a[4].z) * 0.5
		var talo := "?"
		for b: Dictionary in k.data.buildings:
			var pts := PackedVector2Array()
			for q in b.pts:
				pts.append(Vector2(q[0], q[1]))
			if Geometry2D.is_point_in_polygon(kohta, pts):
				talo = "%d %s" % [int(b.id), k.NAMES.get(int(b.id), b.name if b.name != "" else b.type)]
		var v: Array = viat.get(talo + " " + a[0], [INF, 0, Vector2.ZERO])
		v[1] += 1
		if vara < v[0]:
			v[0] = vara
			v[2] = kohta
		viat[talo + " " + a[0]] = v
	for s: String in viat:
		print("TESTI VIKA maan alla: %s, %d kpl, pahin %.2f m maasta kohdassa %s" % [s, viat[s][1], viat[s][0], (viat[s][2] as Vector2).snapped(Vector2.ONE)])
	print("VARUSKUNTA aukot: %d ikkunaa ja %d ovea tarkistettu, maan alla %d talossa" % [n["ikkuna"], n["ovi"], viat.size()])
	return viat.size()


## Puut eivät kasva teillä, taloissa, kentillä eivätkä radalla.
func _tarkista(k: Node3D) -> int:
	var metsa: Node3D = k.get("metsa")
	if metsa == null:
		return 0
	var talot: Array = []
	for b: Dictionary in k.data.buildings:
		var pts := PackedVector2Array()
		for q in b.pts:
			pts.append(Vector2(q[0], q[1]))
		talot.append(pts)
	var n := {"tiellä": 0, "talossa": 0, "kentällä": 0, "radalla": 0}
	for i in metsa.count:
		var q := Vector2(metsa.data_a[i * 4], metsa.data_a[i * 4 + 2]) + (k.CENTER as Vector2)
		if k._road_at(q) > 0:
			n["tiellä"] += 1
		if k._code_at(q) == 4:
			n["kentällä"] += 1
		if k.on_rata(q, 0.0):
			n["radalla"] += 1
		for t: PackedVector2Array in talot:
			if Geometry2D.is_point_in_polygon(q, t):
				n["talossa"] += 1
				break
	var v := 0
	for s: String in n:
		if n[s] > 0:
			print("TESTI VIKA: %d puuta %s" % [n[s], s])
			v += 1
	print("VARUSKUNTA metsä: %d puuta" % metsa.count)
	return v
