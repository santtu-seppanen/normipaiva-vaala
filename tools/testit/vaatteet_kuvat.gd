extends Node3D
## Nimettyjen hahmojen ja pelaajan asujen vaatteet kokovartalokuvina (6 hahmoa kuvassa, edestä ja takaa) sekä VAATE-rivit:
## mitkä ulkonäön vaateavaimet MPFB-hahmo jättää piirtämättä ja mikä kenkäverkko tulee mistäkin kenkätyypistä.
## Ajo: tools/testit/aja.sh tscn tools/testit/vaatteet_kuvat.tscn [kansio] [--osa=0/3] [--vain=tero,arto]
## [--rajaus=jalat|yla] (lähikuvat, 4 hahmoa kuvassa) [--anim=Walk --hetki=0.3] [--suunta=0,90,180]
const Looks := preload("res://scripts/looks.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const Perusvaate := preload("res://scripts/perusvaate.gd")
## Vaateavaimet, jotka piirtää vain vanhan hahmon varjostin (character.gdshader). "asu" korvaa ne (asu.gd).
const VANHAT := ["satin"]

var out := "user://vaatteet"
var per := 6  # hahmoja kuvassa
var rajaus := ""
var vikoja := 0
var liike := ""
var hetki := 0.0
var suunnat := PackedStringArray(["0", "180"])


func _ready() -> void:
	var osa := 0
	var osia := 1
	var vain := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = int(a.trim_prefix("--osa=").get_slice("/", 0))
			osia = int(a.get_slice("/", 1))
		elif a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif a.begins_with("--rajaus="):
			rajaus = a.trim_prefix("--rajaus=")
			per = 4
		elif a.begins_with("--anim="):
			liike = a.trim_prefix("--anim=")
		elif a.begins_with("--hetki="):
			hetki = float(a.trim_prefix("--hetki="))
		elif a.begins_with("--suunta="):
			suunnat = a.trim_prefix("--suunta=").split(",")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.87, 0.92)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24.0
	add_child(cam)
	cam.current = true
	var lista: Array = _lista()
	if not vain.is_empty():
		lista = lista.filter(func(e: Array) -> bool: return String(e[1]) in vain)
	var sivuja := ceili(lista.size() / float(per))
	for sivu in sivuja:
		if sivu % osia != osa:
			continue
		var pidin := Node3D.new()
		var hahmot: Array[Node3D] = []
		add_child(pidin)
		for i in mini(per, lista.size() - sivu * per):
			var e: Array = lista[sivu * per + i]
			var n := Node3D.new()
			n.position.x = -(i - (per - 1) * 0.5) * (0.98 if rajaus == "" else 0.62)
			pidin.add_child(n)
			var c := Looks.make(n, e[2])
			if liike != "":
				c.restart(liike, 0.0, 0.0)
				c.anim.seek(hetki, true)
			else:
				c.restart("Idle_Talking" if c.anim.has_animation("Idle_Talking") else "Idle", 0.0, 0.0)
			hahmot.append(n)
			_rivi(e, c)
			var l := Label3D.new()
			l.text = e[0]
			l.font_size = 40
			l.outline_size = 12
			l.pixel_size = 0.0022
			l.position = Vector3(0, {"": 2.02, "jalat": 0.86, "yla": 1.98}[rajaus], 0)
			if rajaus != "":
				l.pixel_size = 0.0011
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			n.add_child(l)
		for k in suunnat:
			for n in hahmot:
				n.rotation.y = deg_to_rad(float(k))
			var y: float = {"": 1.0, "jalat": 0.4, "yla": 1.42}[rajaus]
			cam.position = Vector3(0, y + (0.25 if rajaus == "" else 0.35), -7.6 if rajaus == "" else -3.4)
			cam.look_at(Vector3(0, y, 0))
			for j in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/vaate_%02d_%s.png" % [out, sivu, {"0": "etu", "180": "taka"}.get(k, "s" + k)])
		pidin.queue_free()
		await get_tree().process_frame
	print("VAATTEET: %s" % ("OK" if vikoja == 0 else "%d vikaa" % vikoja))
	get_tree().quit(1 if vikoja > 0 else 0)


func _rivi(e: Array, c: Node3D) -> void:
	var look: Dictionary = e[2]
	var pois: Array = []
	if c._mpfb_kind != "" and not look.has("asu"):
		for k: String in VANHAT:
			var v: Variant = look.get(k)
			if v != null and not (v is bool and v == false):
				pois.append(k)
	# Vaate, jonka verkossa ei ole yhtään pintaa, ei piirry (leivonta epäonnistui): hahmo jäisi alasti.
	for n in c.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.visible and (mi.mesh == null or mi.mesh.get_surface_count() == 0):
			print("VIKA: %s: osassa %s ei ole pintaa" % [e[0], mi.name])
			vikoja += 1
			continue
		# Rikkinäinen piste (NaN, INF) piirtyy repaleisena tai ei lainkaan (sandaalit ja pitkät housut 2026-12-23).
		if mi.visible and mi.mesh is ArrayMesh:
			var rikki := 0
			for s in mi.mesh.get_surface_count():
				for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					if not v.is_finite():
						rikki += 1
			if rikki > 0:
				print("VIKA: %s: osassa %s on %d rikkinäistä pistettä" % [e[0], mi.name, rikki])
				vikoja += 1
	var kenka := String(look.get("shoe", "-"))
	var malli: Dictionary = {} if look.has("asu") else Perusvaate.malli(look, c._mpfb_kind)
	print("VAATE %-20s %-8s paita %s, housut %s, kenkä %s -> %s%s" % [e[0], c._mpfb_kind, malli.get("paita", "asu"), malli.get("housut", "asu"), kenka,
		String(c.shoe_mi.name) if c.shoe_mi != null else "ei verkkoa",
		"" if pois.is_empty() else "  EI PIIRRY: " + ", ".join(pois)])


## [otsikko, tunnus, ulkonäkö]: pelaajan asut, nimetyt hahmot (ilmeet_hahmot.gd) ja muut Looks-vakiot.
func _lista() -> Array:
	var r: Array = []
	for o: String in Looks.OUTFITS:
		r.append(["Pelaaja: " + o, "pelaaja", Looks.player(o)])
	for m: String in ["male", "female"]:  # taneli_interior.gd laulaja ja muut sandaalit pitkien housujen kanssa
		r.append(["Sandaalit " + m, "sandaalit", {"model": m, "shirt": Color(0.2, 0.55, 0.75), "pants": Color(0.35, 0.33, 0.28),
			"shoes": Color(0.3, 0.18, 0.1), "shoe": "sandaali", "hair": "Hair_Buns" if m == "female" else "Hair_Buzzed", "height": 1.7}])
	var t: Node = load("res://tools/testit/ilmeet_hahmot.gd").new()
	var tunnetut := {}
	for e: Array in t._lista():
		r.append([e[0], e[1], e[2]])
		tunnetut[e[2]] = true
	t.free()
	var vakiot: Dictionary = (Looks as GDScript).get_script_constant_map()
	for k: String in vakiot:
		var v: Variant = vakiot[k]
		for l: Variant in (v if v is Array else [v]):
			if l is Dictionary and l.has("shirt") and not tunnetut.has(l) and not l.has("string_bikini") and not l.has("tupsut") and k != "PLAYER":
				r.append([k.capitalize(), k.to_lower(), l])
	return r
