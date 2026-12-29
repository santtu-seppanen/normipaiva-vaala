extends Node
## Hoikankankaan varuskunta (retki_varuskunta.gd) kuvina ilman muuta maailmaa: portti, kasarmit, keskusrakennukset, kentät, metsä,
## ampumarata ja esikunta. Valmis noin minuutissa (pelin kautta: scene varuskunta).
## Ajo: tools/testit/aja.sh tscn tools/testit/varuskunta_kuvat.tscn [--vain=kasarmi,metsa]
## Tarkistaa samalla, ettei puita ole teillä, taloissa eikä kentillä (TESTI VIKA) ja kertoo puiden määrän ja rakennusajan.

const Ruutu := preload("res://tools/testit/ruutu.gd")
## nimi: [kamera (Kajaanin kehys x, z), korkeus maasta, kohde (x, z), kohteen korkeus maasta, fov]
const PAIKAT := {
	"portti": [Vector2(-1008, 1998), 1.8, Vector2(-1112, 2010), 2.5, 60.0],
	"kasarmi1_keha": [Vector2(-1336, 2226), 1.8, Vector2(-1400, 2180), 6.0, 60.0],
	"kasarmi1_lahi": [Vector2(-1392, 2208), 1.8, Vector2(-1404, 2178), 5.0, 60.0],
	"kasarmi1_ikkunat": [Vector2(-1398, 2200), 4.5, Vector2(-1408, 2180), 5.5, 35.0],
	"kasarmi_paaty": [Vector2(-1306, 2112), 1.8, Vector2(-1335, 2135), 6.0, 65.0],
	"tykistokasarmi": [Vector2(-1420, 2290), 1.8, Vector2(-1486, 2320), 6.0, 60.0],
	"sotilaskoti": [Vector2(-1360, 2240), 1.8, Vector2(-1290, 2195), 4.0, 60.0],
	"heikinhalli": [Vector2(-1180, 2200), 1.8, Vector2(-1215, 2225), 5.0, 65.0],
	"kentta": [Vector2(-1130, 2090), 4.0, Vector2(-1080, 2180), 0.0, 65.0],
	"metsa": [Vector2(-1180, 2330), 1.7, Vector2(-1130, 2370), 3.0, 65.0],
	"metsa_lahi": [Vector2(-1040, 2420), 1.7, Vector2(-1070, 2440), 1.0, 65.0],
	"rata": [Vector2(-1414, 2264), 1.7, Vector2(-1300, 2324), 1.0, 60.0],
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
	var k: Node3D = load("res://scripts/retki_varuskunta.gd").new()
	add_child(k)
	print("VARUSKUNTA rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	var vikoja := _tarkista(k)
	var cam := Camera3D.new()
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	for nimi: String in PAIKAT:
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
