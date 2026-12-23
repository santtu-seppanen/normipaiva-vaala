extends Node3D
## Nimettyjen hahmojen ja pelaajan asujen vaatteet kokovartalokuvina (6 hahmoa kuvassa, edestä ja takaa) sekä VAATE-rivit:
## mitkä ulkonäön vaateavaimet MPFB-hahmo jättää piirtämättä ja mikä kenkäverkko tulee mistäkin kenkätyypistä.
## Ajo: tools/testit/aja.sh tscn tools/testit/vaatteet_kuvat.tscn [kansio] [--osa=0/3] [--vain=tero,arto]
const Looks := preload("res://scripts/looks.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")
const PER := 6
## Vaateavaimet, jotka piirtää vain vanhan hahmon varjostin (character.gdshader). "asu" korvaa ne (asu.gd).
const VANHAT := ["jeans", "belt_y", "denim", "suspenders", "workwear", "net_shirt", "grime", "satin", "ski_suit"]

var out := "user://vaatteet"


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
	var sivuja := ceili(lista.size() / float(PER))
	for sivu in sivuja:
		if sivu % osia != osa:
			continue
		var pidin := Node3D.new()
		add_child(pidin)
		for i in mini(PER, lista.size() - sivu * PER):
			var e: Array = lista[sivu * PER + i]
			var n := Node3D.new()
			n.position.x = -(i - (PER - 1) * 0.5) * 0.98
			pidin.add_child(n)
			var c := Looks.make(n, e[2])
			c.restart("Idle_Talking" if c.anim.has_animation("Idle_Talking") else "Idle", 0.0, 0.0)
			_rivi(e, c)
			var l := Label3D.new()
			l.text = e[0]
			l.font_size = 40
			l.outline_size = 12
			l.pixel_size = 0.0022
			l.position = Vector3(0, 2.02, 0)
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test = true
			n.add_child(l)
		for k in 2:
			pidin.rotation.y = PI * k
			cam.position = Vector3(0, 1.25, -7.6)
			cam.look_at(Vector3(0, 1.0, 0))
			for j in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/vaate_%02d_%s.png" % [out, sivu, ["etu", "taka"][k]])
		pidin.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _rivi(e: Array, c: Node3D) -> void:
	var look: Dictionary = e[2]
	var pois: Array = []
	if c._mpfb_kind != "" and not look.has("asu"):
		for k: String in VANHAT:
			var v: Variant = look.get(k)
			if v != null and not (v is bool and v == false):
				pois.append(k)
	var kenka := String(look.get("shoe", "-"))
	print("VAATE %-20s %-8s kenkä %s -> %s%s" % [e[0], c._mpfb_kind, kenka, String(c.shoe_mi.name) if c.shoe_mi != null else "ei verkkoa",
		"" if pois.is_empty() else "  EI PIIRRY: " + ", ".join(pois)])


## [otsikko, tunnus, ulkonäkö]: pelaajan asut, nimetyt hahmot (ilmeet_hahmot.gd) ja muut Looks-vakiot.
func _lista() -> Array:
	var r: Array = []
	for o: String in Looks.OUTFITS:
		r.append(["Pelaaja: " + o, "pelaaja", Looks.player(o)])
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
