extends Node3D
## Kaukopuiden kuvat (assets/puut/kaukopuut.png): metsän lähipuu (scripts/forest.gd, foliage.gd) piirretään kerran kuvaksi, ja yli
## 80 metrin päässä puu on kuvakortti (shaders/forest_kortti.gdshader). Ylärivillä puut sivulta (240 x 320, 2 muunnelmaa lajia kohti),
## alarivillä samat ylhäältä (240 x 240). Valo on tasainen taivaanvalo ja heikko valo ylhäältä: auringon suunta lasketaan pelissä.
## Aja uudelleen, kun lähipuiden malli muuttuu: godot --path . tools/kaukopuut.tscn -- <kohde.png>

const Forest := preload("res://scripts/forest.gd")
const LEV := 240
const KORK := 320
const YLI := 4  # ylinäytteistys: korttilehtien reuna pehmeäksi


func _ready() -> void:
	var kohde := "res://assets/puut/kaukopuut.png"
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".png"):
			kohde = a
	var vp := SubViewport.new()
	vp.size = Vector2i(LEV, KORK) * YLI
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.62
	vp.add_child(env)
	var valo := DirectionalLight3D.new()
	valo.rotation_degrees = Vector3(-78, 20, 0)
	valo.light_energy = 0.75
	valo.shadow_enabled = true
	valo.directional_shadow_max_distance = 60.0
	vp.add_child(valo)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	vp.add_child(cam)
	cam.current = true
	var kuva := Image.create(LEV * Forest.KORTTEJA, KORK + LEV, false, Image.FORMAT_RGBA8)
	for i in Forest.KORTTEJA:
		var sp: int = i / 2
		var f := Forest.new()
		vp.add_child(f)
		var m: Vector2 = Forest.MITAT[sp]
		f.lahipuu(sp, i % 2)
		vp.size = Vector2i(LEV, KORK) * YLI
		cam.size = m.x * Forest.KORTTI_K
		cam.look_at_from_position(Vector3(0, cam.size / 2.0, 30.0), Vector3(0, cam.size / 2.0, 0))
		kuva.blit_rect(await _otos(vp, Vector2i(LEV, KORK)), Rect2i(0, 0, LEV, KORK), Vector2i(i * LEV, 0))
		vp.size = Vector2i(LEV, LEV) * YLI
		cam.size = m.x * Forest.KORTTI_K * Forest.KORTTI_SUHDE
		cam.look_at_from_position(Vector3(0, 40.0, 0), Vector3.ZERO, Vector3.FORWARD)
		kuva.blit_rect(await _otos(vp, Vector2i(LEV, LEV)), Rect2i(0, 0, LEV, LEV), Vector2i(i * LEV, KORK))
		vp.remove_child(f)
		f.queue_free()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(kohde.get_base_dir()))
	_levita(kuva)
	kuva.save_png(kohde)
	print("KAUKOPUUT ", kohde, " ", kuva.get_size())
	get_tree().quit()


func _otos(vp: SubViewport, koko: Vector2i) -> Image:
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(koko.x, koko.y, Image.INTERPOLATE_LANCZOS)
	# Tausta on musta, joten pienennys tummensi reunan peiton suhteessa (latvuksen ympärillä oli tumma ääriviiva): väri takaisin.
	for y in koko.y:
		for x in koko.x:
			var c := im.get_pixel(x, y)
			if c.a > 0.02 and c.a < 1.0:
				im.set_pixel(x, y, Color(minf(c.r / c.a, 1.0), minf(c.g / c.a, 1.0), minf(c.b / c.a, 1.0), c.a))
	return im


## Läpinäkyvien pisteiden väri: 10 pisteen verran lähimmästä lehdestä ja siitä ulospäin solun keskiväri. Muuten pienennetty kuva
## (mipmap) saa mustan reunan: kaukana yksi piste kattaa yli 10 pistettä.
func _levita(im: Image) -> void:
	var w := im.get_width()
	var h := im.get_height()
	var vari: Array[Vector3] = []
	var tehty := PackedByteArray()
	vari.resize(w * h)
	tehty.resize(w * h)
	var reuna: Array[int] = []
	var summa := {}  # solu -> [väri, määrä]
	for y in h:
		for x in w:
			var c := im.get_pixel(x, y)
			if c.a > 0.02:
				var i := y * w + x
				vari[i] = Vector3(c.r, c.g, c.b)
				tehty[i] = 1
				reuna.append(i)
				var so := Vector2i(x / LEV, 0 if y < KORK else 1)
				if not summa.has(so):
					summa[so] = [Vector3.ZERO, 0]
				summa[so][0] += vari[i]
				summa[so][1] += 1
	for k in 10:
		var uudet := {}
		for i in reuna:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var x := i % w + d.x
				var y := i / w + d.y
				if x < 0 or y < 0 or x >= w or y >= h or tehty[y * w + x] == 1 or x / LEV != (i % w) / LEV or (y < KORK) != (i / w < KORK):
					continue
				var u: Array = uudet.get_or_add(y * w + x, [Vector3.ZERO, 0])
				u[0] += vari[i]
				u[1] += 1
		reuna.clear()
		for i: int in uudet:
			vari[i] = uudet[i][0] / float(uudet[i][1])
			tehty[i] = 1
			reuna.append(i)
	for y in h:
		for x in w:
			if im.get_pixel(x, y).a > 0.02:
				continue
			var ka: Array = summa[Vector2i(x / LEV, 0 if y < KORK else 1)]
			var v: Vector3 = vari[y * w + x] if tehty[y * w + x] == 1 else ka[0] / float(ka[1])
			im.set_pixel(x, y, Color(v.x, v.y, v.z, 0.0))
