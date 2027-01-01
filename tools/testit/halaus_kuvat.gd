extends Node3D
## Halaus ja suudelma (scripts/halaus.gd) yksinään: Helena ja pelaaja vaatteissa. Mittaa vartaloiden läpimenon, kämmenten ja huulten
## raot ja kuvaa edestä, takaa, sivulta, ylhäältä ja läheltä. Ajo: aja.sh --kiintea tscn tools/testit/halaus_kuvat.tscn

const Looks := preload("res://scripts/looks.gd")
const Cut := preload("res://scripts/cutscene.gd")
const Halaus := preload("res://scripts/halaus.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://halaus"
var vikoja := 0


func _ok(ehto: bool, t: String) -> void:
	print("%s %s" % ["HA OK" if ehto else "TESTI VIKA halaus:", t])
	vikoja += int(not ehto)


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			out = x
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.58)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	add_child(sun)
	_aja.call_deferred()


func _aja() -> void:
	var he := Looks.make(self, Cut.HELENA)
	var me := Looks.make(self, Looks.player())
	for c: Node3D in [he, me]:
		c.play("Idle", 0.0)
	var h := Halaus.new(he, me, Vector3.ZERO, Vector3.RIGHT)
	h.aseta(0.0, 0.0, 0.0)
	for i in 6:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	h.laske()
	print("HA laskenta %d ms, väli %.3f / %.3f m, huulirako %.4f, kumarrus %.2f, sivu %.3f, ohi %.2f" % [Time.get_ticks_msec() - t0, h.vali, h.vali_suukko, h.huulirako, h._kumarrus, h._sivu, h._ohi])
	_ok(h.vali > 0.25 and h.vali < 0.55, "vartaloiden väli %.2f m" % h.vali)
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.current = true
	for v: Array in [["halaus", 0.0], ["suukko", 1.0]]:
		for i in 30:
			h.aseta(1.0, 1.0, v[1])
			if he.get_node_or_null("Ilmeet") != null:
				he.get_node("Ilmeet").aseta("pusu" if v[1] > 0.5 else "hymy", 1.0, true)
			if me.get_node_or_null("Ilmeet") != null:
				me.get_node("Ilmeet").aseta("pusu" if v[1] > 0.5 else "hymy", 1.0, true)
			await get_tree().process_frame
		_mittaa(v[0], he, me)
		_mittaa(v[0], me, he)
		var e: Vector3 = h.ero() * 1000.0
		print("HA %s: huulten ero sivulle %.1f, korkeus %.1f, rako %.1f mm" % [v[0], e.x, e.y, e.z])
		if v[1] > 0.5:
			_ok(absf(e.x) < 12.0 and absf(e.y) < 12.0 and e.z > -3.0 and e.z < 14.0, "huulet kohdakkain")
		for k: Array in [["sivu", Vector3(0, 1.1, 3.4), 1.0], ["helena_takaa", Vector3(-3.0, 1.6, 1.3), 1.1], ["sankari_takaa", Vector3(3.0, 1.6, 1.3), 1.1],
				["ylhaalta", Vector3(0.0, 4.4, 0.4), 1.2], ["lahi", Vector3(0.1, 1.65, 1.1), 1.58]]:
			cam.look_at_from_position(k[1], Vector3(0, k[2], 0), Vector3.UP)
			await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s_%s.png" % [out, v[0], k[0]])
	print("HA valmis, vikoja %d" % vikoja)
	get_tree().quit()


## Vartaloiden ja jalkojen läpimeno 2 cm:n ruuduissa ja kämmenten etäisyys selän pinnasta.
func _mittaa(nimi: String, c: Node3D, o: Node3D) -> void:
	var oma := {}
	for p in Pose.limb_points(c, self, Halaus.vartalo(c)):
		var k := Vector2i(roundi(p.z / 0.02), roundi(p.y / 0.02))
		oma[k] = maxf(float(oma.get(k, -INF)), p.x if c.position.x < o.position.x else -p.x)
	var syvin := 0.0
	for p in Pose.limb_points(o, self, Halaus.vartalo(o)):
		var k := Vector2i(roundi(p.z / 0.02), roundi(p.y / 0.02))
		if oma.has(k):
			syvin = maxf(syvin, float(oma[k]) - (p.x if c.position.x < o.position.x else -p.x) - (1.0 if false else 0.0) if (p.x if c.position.x < o.position.x else -p.x) < float(oma[k]) and absf(p.x) < 0.12 else 0.0)
	_ok(syvin < 0.012, "%s: %s vartalo ja jalat eivät mene läpi (%.1f mm)" % [nimi, c.name, syvin * 1000.0])
	for lr: String in ["_l", "_r"]:
		var k := INF
		var muu := Pose.limb_points(o, self, Halaus.vartalo(o))
		for p in Pose.limb_points(c, self, ["hand" + lr]):
			for q in muu:
				k = minf(k, p.distance_squared_to(q))
		_ok(sqrt(k) < 0.02, "%s: %s käsi%s selän pinnassa (%.1f mm)" % [nimi, c.name, lr, sqrt(k) * 1000.0])
