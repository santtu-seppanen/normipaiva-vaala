extends Node
## Kajaanin ruudunpäivitys: kamera kulkee keskustan katuja (asema -> kirkko -> Raatihuone -> Kapteenin Kulma -> linna,
## kadun keskiviivalla 3 m korkeudella kuin kävelijän kamera) Keski- ja Korkea-asetuksella, vsync pois. Tulostaa
## keskimääräisen ja huonoimman ruutuajan (seinäkello ruudusta ruutuun), 95. persentiilin, piirtokutsut, kohteet ja kolmiot.
## (GPU-aikaa viewport_get_measured_render_time_gpu ei saatu Metalilla: aina 0.)
## Ei vikarajaa (docs/kehitys.md: ruutuaika riippuu koneesta); luvut kirjataan docs/kehitys.md:hen.
## Ajo: tools/testit/aja.sh scene kajaani_fps

var main: Node3D
const FRAMES := 900


func _shot(suffix: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.substr(7).replace(".png", "_" + suffix + ".png"))


func run() -> void:
	main.clock_min = 12.0 * 60.0
	Settings.values.vsync = false
	main._ensure_kajaani()
	var k: Node3D = main.kajaani
	var t0 := Time.get_ticks_msec()
	k.ensure_built()
	print("KFPS rakennus %d ms" % (Time.get_ticks_msec() - t0))
	main._enter_kajaani()
	for i in 30:
		await get_tree().process_frame
	# Reitti: kohteiden välit 3 m:n välein, kukin piste lähimmälle kadulle.
	var way: Array = []
	for s in ["asema", "kirkko", "raatihuone", "kapteeni", "linna"]:
		if k.spots.has(s):
			way.append(k.spots[s][0])
	var pts: Array = []
	for i in way.size() - 1:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var n := maxi(int(a.distance_to(b) / 3.0), 1)
		for j in n:
			var q: Vector2 = k.nearest_street(Vector2(lerpf(a.x, b.x, float(j) / n), lerpf(a.z, b.z, float(j) / n)), false)[0]
			pts.append(Vector3(q.x, k.h(q.x, q.y), q.y))
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	print("KFPS reitti %d pistettä, %.0f m" % [pts.size(), total])
	var cam := Camera3D.new()
	cam.far = Settings.view_far()
	cam.fov = 70.0
	main.add_child(cam)
	for q in [2, 3]:
		Settings.values.quality = q
		Settings.apply()
		for i in 20:
			await get_tree().process_frame
		var times := PackedFloat32Array()
		var calls := 0
		var calls_max := 0
		var objs := 0
		var prims := 0
		var last := Time.get_ticks_usec()
		for f in FRAMES:
			var u := float(f) / FRAMES * (pts.size() - 1)
			var i0 := mini(int(u), pts.size() - 2)
			var p: Vector3 = (pts[i0] as Vector3).lerp(pts[i0 + 1], u - i0)
			var ahead := Vector3.ZERO  # katse kadun suuntaan: seuraavien pisteiden keskiarvo (6-24 m edessä)
			for o in range(2, 9):
				ahead += pts[mini(i0 + o, pts.size() - 1)] / 7.0
			cam.current = true
			cam.global_position = k.to_global(p + Vector3(0, 3.0, 0))
			var la: Vector3 = k.to_global(ahead + Vector3(0, 1.6, 0))
			if la.distance_to(cam.global_position) > 0.5:
				cam.look_at(la, Vector3.UP)
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			if f >= 5:
				times.append((now - last) / 1000.0)
				var c := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				calls += c
				calls_max = maxi(calls_max, c)
				objs += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
				prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			last = now
			if f == FRAMES / 3:
				await _shot("%s_%d" % [Settings.QUALITY[q], f])
				last = Time.get_ticks_usec()
		var n := times.size()
		var sum := 0.0
		var worst := 0.0
		for t in times:
			sum += t
			worst = maxf(worst, t)
		var sorted := times.duplicate()
		sorted.sort()
		print("KFPS %s: ruutuaika ka %.2f ms, huonoin %.2f ms, 95 %% %.2f ms, piirtokutsut ka %d (huippu %d), kohteet ka %d, kolmiot ka %d, ruutu %s" % [
			Settings.QUALITY[q], sum / n, worst, sorted[int(n * 0.95)], calls / n, calls_max, objs / n, prims / n,
			get_viewport().get_visible_rect().size])
	await _shot("loppu")
