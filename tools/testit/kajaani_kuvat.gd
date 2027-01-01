extends Node3D
## Kajaanin keskustan kartta (scripts/kajaani.gd) kuvina: ylhäältä, asema ja laituri, Kauppatori, Kauppakatu, kirkko,
## Raatihuone, linnan rauniot Linnansillalta, joki ja koski sekä kävelijä kadulla. Mittaa rakennusajan ja tarkistaa,
## että asema, laituri, juna ja kohteet löytyivät.
## Kuvat juna_laiturilla, juna_vaunut, juna_laiturit ja juna_saavuttu: juna seisoo asemalla (--vain=juna_ ottaa vain ne ja lopettaa).
## Ajo: tools/testit/aja.sh tscn tools/testit/kajaani_kuvat.tscn [kansio] [--vain=<nimen osa>[,<nimen osa>...]]

const Kajaani := preload("res://scripts/kajaani.gd")
const B := preload("res://scripts/build.gd")

var out := "user://kajaani"
var only := ""
var kujat := false  # --kujat (--vrt:n kanssa): kävely kujien läpi (kajaanin_kujat.gd) ennen kuvia
var vrt := ""  # --vrt=<json>: vertailukuvat [{"nimi", "kamera": [x, z, korkeus maasta], "kohde": [x, z, korkeus maasta], "fov"}]
var cam: Camera3D
var k: Node3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			only = a.trim_prefix("--vain=")
		elif a == "--kujat":
			kujat = true
		elif a.begins_with("--vrt="):
			vrt = a.trim_prefix("--vrt=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.fog_enabled = true
	env.environment.fog_density = 0.0006
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 140, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 250.0
	add_child(sun)
	cam = Camera3D.new()
	cam.far = 5000.0
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	k = Kajaani.new()
	add_child(k)
	k.ensure_built()
	print("KAJAANI_KUVAT rakennus %d ms" % (Time.get_ticks_msec() - t0))
	if OS.get_cmdline_user_args().has("--kierto"):  # talopintojen kiertosuunta (kiertosuunta.gd), ei kuvia
		var vaarin: int = load("res://tools/testit/kiertosuunta.gd").raportti(k)
		print("TESTI %s kiertosuunta" % ("VIKA" if vaarin > 0 else "OK"))
		var varjot: Array = load("res://tools/testit/kiertosuunta.gd").varjottomat(k, k.data.buildings)
		print("TESTI %s varjottomat talopinnat" % ("VIKA" if not varjot.is_empty() else "OK"))
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--metsa"):  # aluskasvillisuus kolmessa metsässä silmän korkeudelta, ei muita kuvia
		var pohja := load("res://tools/testit/metsanpohja.gd")
		var paikat: Array[Vector3] = pohja.kohdat(k, Vector2.ZERO)
		for i in paikat.size():
			cam.global_position = k.to_global(paikat[i] + Vector3(0, 1.7, 0))
			for _f in 60:  # ruudut täyttyvät kameran ympärille
				await get_tree().process_frame
			print("METSÄNPOHJA %d: varpuja, saniaisia, oksia %s" % [i, pohja.kasveja(k)])
			await _shot("metsa_%d" % i, paikat[i] + Vector3(0, 1.7, 0), paikat[i] + Vector3(6, 0.5, 5), 60.0)
		get_tree().quit()
		return
	for a in OS.get_cmdline_user_args():  # --katto=<id,id>: siipikatot yläviistosta ja maasta (raystaat.gd siivet), ei muita kuvia
		if a.begins_with("--katto="):
			for id: String in a.trim_prefix("--katto=").split(","):
				for b: Dictionary in k.data.buildings:
					if str(int(b.id)) == id:
						await _katto(b)
			get_tree().quit()
			return
	if k.platform_board == Vector3.ZERO:
		print("TESTI VIKA laituria ei löytynyt")
	if k.train == null:
		print("TESTI VIKA junaa ei rakennettu")
	# Juna laiturilla: veturi ja vaunut laiturin puolelta (junamalli.gd oikeassa ympäristössä). Ennen pitkiä tarkistuksia, ja jos
	# muuta ei pyydetty, testi loppuu tähän.
	elif _wanted("juna_laiturilla") or _wanted("juna_vaunut") or _wanted("juna_laiturit") or _wanted("juna_saavuttu"):
		k.train.random = false
		k.train.arrive_stopped(k.station_t, 100000.0)
		var veturi: Node3D = k.train._units[0][0]
		var puoli := signf((k.train.global_transform.affine_inverse() * k.to_global(k.platform_board) - veturi.position).dot(veturi.basis.x))
		var v := func(x: float, y: float, z: float) -> Vector3: return k.to_local(veturi.to_global(Vector3(puoli * x, y, z)))
		# Laiturilaatta ei ulotu junan alle (V-899): 1,65 m keskilinjasta ei saa olla pintaa kiskon yläpinnan yllä.
		await get_tree().physics_frame
		var alla := 0
		for u: Array in k.train._units:
			var vaunu: Node3D = u[0]
			for z: float in [-11.0, -6.0, 0.0, 6.0, 11.0]:
				for x: float in [-1.65, 1.65]:
					var ylh := vaunu.to_global(Vector3(x, 0.95, z))
					var q := PhysicsRayQueryParameters3D.create(ylh, vaunu.to_global(Vector3(x, 0.2, z)))
					alla += 0 if get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 1
		print("KAJAANI laituri junan alla: %d / %d kohdassa" % [alla, k.train._units.size() * 10])
		if alla > 0:
			print("TESTI VIKA laituri ulottuu junan alle (V-899)")
		# Juna on laiturin 1 vieressä (V-900): laatan pinta alkaa enintään 0,4 m junan kyljestä jokaisen vaunun keskellä.
		var irti := 0
		for u: Array in k.train._units:
			var vaunu: Node3D = u[0]
			var kylki := signf(vaunu.to_local(k.to_global(k.platform_board)).x) * 2.0
			var q := PhysicsRayQueryParameters3D.create(vaunu.to_global(Vector3(kylki, 1.5, 0)), vaunu.to_global(Vector3(kylki, 0.3, 0)))
			irti += 1 if get_world_3d().direct_space_state.intersect_ray(q).is_empty() else 0
		var nousu: Vector3 = k.train.point_t(k.station_t)
		var vali := Vector2(nousu.x - k.platform_board.x, nousu.z - k.platform_board.z).length()
		print("KAJAANI juna laiturilla 1: nousukohta %.1f m raiteesta, vaunuja irti laiturista %d / %d" % [vali, irti, k.train._units.size()])
		if irti > 0 or vali > 7.0:
			print("TESTI VIKA juna ei ole laiturin 1 vieressä (V-900)")
		await _shot("juna_laiturilla", v.call(5.6, 2.9, -12.0), v.call(0.0, 2.2, 6.0), 52.0)
		await _shot("juna_vaunut", v.call(6.4, 3.2, 26.0), v.call(0.5, 2.3, 48.0), 55.0)
		await _shot("juna_laiturit", v.call(5.0, 16.0, -26.0), v.call(4.0, 0.0, 30.0), 60.0)
		# Näkymä junasta tullessa: pelaajan oma kamera.
		if _wanted("juna_saavuttu"):
			k.train._despawn()
			k.arrive()
			for i in 30:
				await get_tree().process_frame
			await load("res://tools/testit/ruutu.gd").kuva(self, out + "/juna_saavuttu.png")
			k.leave()
		k.train._despawn()
		if only != "" and Array(only.split(",")).all(func(o: String) -> bool: return o.begins_with("juna_")):
			get_tree().quit()
			return
	for s in ["asema", "kirkko", "raatihuone", "linna", "taneli"]:
		if not k.spots.has(s):
			print("TESTI VIKA kohde puuttuu: " + s)
	print("KAJAANI laituri %s, juna t %.0f, vesi %.2f" % [k.platform_board, k.station_t, k.water_level])
	# V-245: padon alajuoksun vaahtokiekot eivät saa olla maan alla (kuivan maan kohdalta ne jätetään pois).
	var vaahdot := 0
	var haudattu := 0
	for mi: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("pato_vaahto"):
			vaahdot += 1
			var lp: Vector3 = k.to_local(mi.global_position)
			if lp.y + 0.025 < k.h(lp.x, lp.z) - 0.02:
				haudattu += 1
	print("KAJAANI padon vaahtokiekot %d, maan alla %d, pois jätetty %d" % [vaahdot, haudattu, k.pato_vaahto_pois])
	# V-247: laserpuiden tyvet maaston pinnassa.
	var lf := k.get_node_or_null("KajaaninPuut")
	if lf != null:
		var irti: Vector2i = lf.tyvet_irti(k.h)
		print("KAJAANI puut %d: maan alla %d, ilmassa %d (siirretty %d, raivattu %d)" % [lf.count, irti.x, irti.y, lf.tyvi_siirretty, lf.tyvi_raivattu])
		if irti != Vector2i.ZERO:
			print("TESTI VIKA Kajaanin puiden tyviä irti maasta: alla %d, ilmassa %d (V-247)" % [irti.x, irti.y])
	if haudattu > 0:
		print("TESTI VIKA padon vaahtokiekkoja maan alla %d (V-245)" % haudattu)
	var g := func(x: float, z: float, up: float) -> Vector3: return Vector3(x, k.h(x, z) + up, z)
	# Kadulta: lähin katu pisteen (x, z) kohdalla, silmän korkeudella.
	var st := func(x: float, z: float, up := 1.7) -> Vector3:
		var q: Vector2 = k.nearest_street(Vector2(x, z), false)[0]
		return Vector3(q.x, k.h(q.x, q.y) + up, q.y)
	# Kohteen edestä: kohdepisteestä (spots) poispäin rakennuksen keskeltä, dist m päähän ja up m korkeuteen.
	var front := func(id: String, center: Vector2, dist: float, up: float) -> Array:
		var sp: Vector3 = k.spots[id][0]
		var d := (Vector2(sp.x, sp.z) - center).normalized()
		var at := Vector2(sp.x, sp.z) + d * dist
		return [Vector3(at.x, k.h(at.x, at.y) + up, at.y), Vector3(center.x, k.h(center.x, center.y) + up + 2.0, center.y)]
	# Kauppakatu: lähin Kauppakadun piste torin kohdalla ja katse kadun suuntaan.
	var kk := Vector3.ZERO
	var kd := Vector3.ZERO
	var best := INF
	for r: Dictionary in k.data.roads:
		if r.name != "Kauppakatu":
			continue
		for i in r.pts.size() - 1:
			var a := Vector2(r.pts[i][0], r.pts[i][1])
			var b := Vector2(r.pts[i + 1][0], r.pts[i + 1][1])
			var dd := a.distance_to(Vector2(-300, -620))
			if dd < best:
				best = dd
				kk = Vector3(a.x, k.h(a.x, a.y) + 1.8, a.y)
				var dv := (b - a).normalized()
				kd = Vector3(dv.x, 0, dv.y)
	var kir: Array = front.call("kirkko", Vector2(-462, -565), 30.0, 5.0)
	var raa: Array = front.call("raatihuone", Vector2(-505, -778), 8.0, 2.0)  # Linnankadun yli on Kauppakatu 30 (palautettu)
	# Pitkä Taneli (pelin baari, kajaani.gd _build_pitka_taneli): oven edestä Linnankadulta ja vinosti terassin yli.
	var tan := [g.call(0, 0, 0), g.call(0, 0, 0)]
	var tan2 := tan
	if k.spots.has("taneli"):
		var tpts: PackedVector2Array = k._pts(k._bld(232773030).pts)
		var tcen := Vector2.ZERO
		for q in tpts:
			tcen += q
		tcen /= tpts.size()
		tan = front.call("taneli", tcen, 6.5, 1.7)
		var tsp: Vector3 = k.spots.taneli[0]
		var tout := (Vector2(tsp.x, tsp.z) - tcen).normalized()
		var tq := Vector2(tsp.x, tsp.z) + tout * 9.0 + tout.orthogonal() * 9.0
		tan2 = [g.call(tq.x, tq.y, 2.2), tsp + Vector3(0, 2.5, 0)]
	# Liikekatu: torin lähin näyteikkuna, kamera 14 m kadulle päin ja hieman sivuun.
	var sf := Transform3D()
	var sb := INF
	for xf: Transform3D in k._shop_frames:
		var dd := Vector2(xf.origin.x, xf.origin.z).distance_to(Vector2(-250, -560))
		if dd < sb:
			sb = dd
			sf = xf
	var sout := sf.basis.z.normalized()
	var sside := sout.cross(Vector3.UP)
	var shops := [sf.origin + sout * 14.0 + sside * 6.0 + Vector3(0, 0.6, 0), sf.origin + Vector3(0, 1.2, 0) - sside * 4.0]
	var tc := Vector2(-161, -528)  # Kauppatorin keskusta (OSM 571430614)
	# Rautatieasema Commons-kuvien suunnista (x itään, z etelään laitureille, aseman keskeltä): kadulta edestä (2023),
	# kaakosta laiturin puoli ja itäpääty (2006, 2016), lounaasta laiturilta länsipää (2017), laiturin puoli kaakosta
	# läheltä (2026), itäpääty suoraan, erkkeri ja keskipääty lähempää ja ylhäältä.
	var asc: Vector2 = k._station_center()
	var ag := func(dx: float, dz: float, up: float) -> Vector3: return g.call(asc.x + dx, asc.y + dz, up)
	var shots := [
		# Padot ja Tervakanava (kajaani.gd DAMS, CANAL_*): Koivukoski alavirrasta (kuva 2014) ja ylhäältä, Ämmäkoski
		# alavirrasta ja ylhäältä, kanava ylhäältä.
		["pato_koivu", Vector3(-88, 132.5, -768), Vector3(-92, 134.5, -695), 58.0],
		["pato_koivu_ylha", Vector3(-30, 165, -790), Vector3(-100, 133, -705), 55.0],
		["pato_amma", Vector3(-445, 126.0, -1090), Vector3(-386, 128.5, -1072), 58.0],
		["pato_amma_ylha", Vector3(-470, 158, -1120), Vector3(-388, 126, -1072), 55.0],
		["kanava_ylha", Vector3(-372, 148, -1090), Vector3(-415, 123, -1132), 55.0],
		# Kanava maan tasolta (V-244): pohjoisreunan polulta, akselin yltä, sululta ja eteläreunalta.
		["kanava_polku", g.call(-391.5, -1129.8, 1.7), g.call(-416.5, -1132.55, -1.5), 60.0],
		["kanava_ylla", g.call(-389.7, -1121.45, 6.0), g.call(-429.95, -1138.1, -3.0), 60.0],
		["kanava_sulku", g.call(-399.4, -1130.9, 1.7), g.call(-407.6, -1128.85, -2.0), 60.0],
		["kanava_etela", g.call(-424.06, -1127.0, 1.7), g.call(-420.2, -1136.3, -1.5), 60.0],
		# Laajennus etelään 2026-12 (Hoikankatu 35): Titty Twister kadulta ja kartan uusi etelälaita ylhäältä.
		["titty_twister"] + front.call("titty_twister", Vector2(-205, 740), 16.0, 1.7) + [60.0],
		["titty_twister_kulma", g.call(-160, 778, 1.7), g.call(-204, 740, 4.0), 55.0],
		["manta"] + front.call("manta_paa", Vector2(-405, 1135.5), 9.0, 1.7) + [60.0],
		["manta_kadulta", st.call(-430, 1150), g.call(-405, 1135.5, 2.0), 55.0],
		["manta_luukku"] + front.call("manta_paa", Vector2(-405, 1135.5), 3.5, 1.6) + [55.0],
		["reuna_etela_ylha", g.call(-300, 700, 420.0), g.call(-300, 1050, 0.0), 60.0],
		["reuna_etela_kaukaa", g.call(250, 600, 220.0), g.call(-150, 1150, 0.0), 65.0],
		["asema_c_katu_2023", ag.call(0, -40, 1.7), ag.call(0, 0, 6.0), 36.0],
		["asema_c_kaakko_2006", ag.call(26, 13, 1.7), ag.call(2, 2, 6.0), 52.0],
		["asema_c_kaakko_2016", ag.call(19, 12.5, 1.5), ag.call(6, 0, 7.5), 62.0],
		["asema_c_lounas_2017", ag.call(-33, 19, 1.7), ag.call(-5, 2, 5.0), 46.0],
		["asema_c_laituri_2026", ag.call(15, 15.5, 1.6), ag.call(-2, 7, 6.5), 60.0],
		["asema_c_itapaaty", ag.call(32, -2, 2.0), ag.call(13, 0, 6.5), 45.0],
		["asema_c_erkkeri", ag.call(-1, -19, 2.0), ag.call(-0.5, -8, 6.5), 48.0],
		["asema_c_ylhaalta", ag.call(28, 34, 38.0), ag.call(0, 0, 3.0), 45.0],
		["tori_ylhaalta", g.call(tc.x + 30, tc.y + 45, 30), g.call(tc.x, tc.y, 0), 60.0],
		["tori_kojut", g.call(tc.x + 22, tc.y + 22, 6.0), g.call(tc.x, tc.y, 1.0), 60.0],
		["tori_lahella", g.call(tc.x + 9, tc.y - 9, 3.2), g.call(tc.x - 3, tc.y + 2, 0.8), 65.0],
		["liikekatu", shops[0], shops[1], 70.0],
		["kauppakatu_pitkin", kk, kk + kd * 40.0 + Vector3(0, 1.0, 0), 65.0],
		["kauppakatu_toisin", kk + kd * 60.0, kk + Vector3(0, 1.0, 0), 65.0],
		["kirkko_edesta", kir[0], kir[1], 70.0],
		["raatihuone_edesta", raa[0], raa[1], 70.0],
		["taneli_edesta", tan[0], tan[1], 65.0],
		["taneli_vino", tan2[0], tan2[1], 60.0],
		["raatihuoneentori", g.call(-430, -760, 22.0), g.call(-480, -800, 0.0), 60.0],
		["asema_erkkeri", st.call(-5, -45) + Vector3(0, 2.0, 0), g.call(3, -2, 6), 45.0],
		["ylhaalta", Vector3(-150, 900, 400), Vector3(-200, 140, -500), 50.0],
		["keskusta_ilmasta", g.call(150, 120, 0) + Vector3(0, 140, 0), g.call(-250, -550, 0), 55.0],
		["asema_laiturilta", k.platform_board + Vector3(40, 1.7, 8), k.platform_board + Vector3(-10, 3, -15), 60.0],
		["asema_kadulta", st.call(-5, -45), g.call(3, -2, 5), 65.0],
		["tori", st.call(-130, -460), g.call(-163, -500, 3), 65.0],
		["linna", st.call(-250, -1000, 4.0), g.call(-279, -1030, 2), 70.0],
		["joki", st.call(-150, -780, 8.0), g.call(-350, -1050, 0), 60.0],
		["omakotialue", st.call(220, 320), st.call(300, 380, 2.0), 60.0],
	]
	# Kajaanin linna ja Linnansilta Commons-kuvien suunnista (kajaani.gd _build_ruins, _build_linnansilta). Linnan
	# kehys: u pitkää akselia kaakkoon, v koilliseen (k._lk_world); korkeus maasta tai vedestä. Sillan kehys: t m
	# pohjoispäästä, s m itään (k._ls_pt).
	var lw := func(u: float, v: float, up: float) -> Vector3:
		var q: Vector2 = k._lk_world(u, v)
		return Vector3(q.x, maxf(k.h(q.x, q.y), k.water_y(q.x, q.y)) + up, q.y)
	if k._ls_built:
		var wl: float = k.water_y(k._lk_world(0, 26).x, k._lk_world(0, 26).y)
		var gm: float = (k._ls_gap.x + k._ls_gap.y) / 2.0
		var under: Vector3 = k._ls_pt(104.0, 13.0)
		shots.append_array([
			["linna_joelta_ita", lw.call(85, -4, 1.6), lw.call(-6, 0, 3.0), 50.0],  # 1985 tervavene, 2013 joelta
			["linna_joelta_lansi", lw.call(-95, 6, 1.6), lw.call(0, 0, 3.0), 50.0],
			["linna_etelasta", lw.call(8, -58, 2.0), lw.call(2, 0, 2.5), 55.0],  # 2004 panoramio, 2013 ruins_1
			["linna_sillalta", k._ls_pt(72.0, 4.0, 1.7), lw.call(16, -3, 0.0), 60.0],  # 1985 HK-4744 lipputanko
			["linna_sillan_alta", lw.call(1.5, 1.0, 1.6), lw.call(-14, 0.5, 2.2), 70.0],  # 2010 Castle_4
			["linna_huoneet", lw.call(12, -6, 6.8), lw.call(0, 8, 1.0), 60.0],  # 2003 ja 2016 ylhäältä huoneisiin
			["linna_torni", lw.call(-15.5, 3.0, 1.6), lw.call(-28.6, 0.4, 2.6), 65.0],  # 2021_06 ja 2018 torni ovelta
			["linna_itatorni", lw.call(36, -8, 1.6), lw.call(23.7, 1.5, 3.0), 60.0],
			["linna_ylhaalta", lw.call(-4, -32, 48.0), lw.call(-3, 0, 0.0), 50.0],
			["linna_portaat", lw.call(-24, -24, 1.7), lw.call(-13, -14, 3.0), 60.0],
			["linnansilta_alta", Vector3(under.x, wl + 1.0, under.z), k._ls_pt(90.0, -2.0, -3.0), 60.0],  # 2021_01
			["linnansilta_kansi", k._ls_pt(150.0, 1.5, 3.0), k._ls_pt(80.0, 0.0, 1.0), 50.0],  # 2021_02
			["linnansilta_kaide", k._ls_pt(gm + 4.0, -3.0, 1.6), k._ls_pt(gm - 6.0, -4.8, 0.8), 60.0],
		])
	else:
		print("TESTI VIKA Linnansiltaa ei rakennettu")
	# Patsaat: kustakin kuva lähimmän kadun puolelta 7 m päästä.
	for nm: String in ["Pietari Brahe", "Eino Leino", "Elias Lönnrot", "Sankaripatsas", "Vapaussodan muistomerkki", "Veteraanimuistomerkki",
			"Jääkärimuistomerkki", "Saattue", "Konstruktio 92", "Unkarilaisten ääni"]:
		var pp: Vector2 = k._poi(nm)
		if pp == Vector2.INF:
			print("TESTI VIKA patsaan paikka puuttuu: " + nm)
			continue
		var sp2: Vector2 = k.nearest_street(pp, false)[0]
		var dv := (sp2 - pp).normalized() if sp2.distance_to(pp) > 0.5 else Vector2(0, 1)
		var cam_p := pp + dv * 7.0 + dv.orthogonal() * 2.0
		shots.append(["patsas_" + nm.split(" ")[0].to_lower(), Vector3(cam_p.x, k.h(cam_p.x, cam_p.y) + 2.6, cam_p.y), Vector3(pp.x, k.h(pp.x, pp.y) + 2.2, pp.y), 60.0])
	# Kuvakeskus Hynnisen kaareva kulma Kauppakadun ja Kirkkokadun risteyksessä (Commons 2014 ja 2017).
	var hyk := Vector2(-390.7, -716.7)
	var hyc := Vector2(-395.2, -697.7)  # risteyksen keskeltä kulmasta poispäin (ei talon sisällä)
	shots.append(["hynninen_kulma", Vector3(hyc.x, k.h(hyc.x, hyc.y) + 1.7, hyc.y), Vector3(hyk.x, k.h(hyk.x, hyk.y) + 7.0, hyk.y), 65.0])
	# Kerroslukujen tarkistus (#124): kamerapaikat laskettu kadulta, ei talon sisällä eikä naapuri näkölinjalla.
	for kchk: Array in [["kerros_233174789", Vector2(-368.2, -678.6), Vector2(-362.8, -698.7), 8.0],
			["kerros_344276331", Vector2(-712.6, -755.4), Vector2(-715.9, -671.1), 9.0]]:
		var kc: Vector2 = kchk[1]
		var kt: Vector2 = kchk[2]
		shots.append([kchk[0], Vector3(kc.x, k.h(kc.x, kc.y) + 1.7, kc.y), Vector3(kt.x, k.h(kt.x, kt.y) + float(kchk[3]), kt.y), 70.0])
	# Louis Sparren muistokivi (ei POI:ta; paikka kajaani.gd _build_statues): lähikuva kadun puolelta.
	var spk := Vector2(-412.4, -1119.1)
	var spd: Vector2 = ((k.nearest_street(spk, false)[0] as Vector2) - spk).normalized()
	var spc := spk + spd * 3.5 + spd.orthogonal() * 1.0
	shots.append(["patsas_sparre", Vector3(spc.x, k.h(spc.x, spc.y) + 1.4, spc.y), Vector3(spk.x, k.h(spk.x, spk.y) + 0.7, spk.y), 50.0])
	# Muistomerkit, joilla ei ole omaa POI-pistettä, ja talojen seinien Kekkosreliefit: kuva rakennetun mallin edestä.
	for o: Array in [["hiljaiset", Vector3(1.5, 1.6, 6.0), 1.0], ["evakko", Vector3(1.0, 1.5, 4.5), 0.8], ["kekkonen", Vector3(0.6, 0.0, 3.0), 0.0]]:
		var mallit: Array = k.find_children("Patsas_%s*" % o[0], "", true, false)
		if mallit.is_empty():
			print("TESTI VIKA muistomerkki puuttuu: " + str(o[0]))
		for i in mallit.size():
			var juuri := (mallit[i] as Node3D).get_parent() as Node3D
			shots.append(["patsas_%s%d" % [o[0], i], k.to_local(juuri.to_global(o[1])), k.to_local(juuri.to_global(Vector3(0, o[2], 0))), 55.0])
	# Legendaariset paikat: kyltti ja ovi kadulta.
	print("KAJAANI legendat %d" % k.legend_places.size())
	if k.legend_places.size() < 4:
		print("TESTI VIKA legendaarisia paikkoja liian vähän: %d" % k.legend_places.size())
	for lp: Array in k.legend_places:
		var lpos: Vector3 = lp[1]
		var lout: Vector3 = lp[2]
		var cpos := lpos + lout * 11.0 + lout.cross(Vector3.UP) * 3.0
		shots.append(["liike_" + str(lp[0]).split(" ")[0].to_lower(), Vector3(cpos.x, k.h(cpos.x, cpos.z) + 2.2, cpos.z), Vector3(lpos.x, k.h(lpos.x, lpos.z) + 3.0, lpos.z), 60.0])
	# Julkisivut (BUILDING_LOOKS ja FACADE_SIGNS): kadun puolelta 18 m päästä. [id, katu tai ilmansuunta (COMPASS), etäisyys,
	# katseen korkeus]; tyhjä katu = oven seinä.
	for fe: Array in [[37901713, "Kauppakatu"], [706391238, "Kauppakatu"], [173780332, ""], [233176822, "Kauppakatu"], [232773152, "Kauppakatu"],
			[37901712, "Kauppakatu"], [232553552, "Lönnrotinkatu"], [670307938, ""], [121529266, ""],
			# Kansanpirtti rinteessä (#124): alarinteen länsipääty (3 kerrosta) ja ylärinteen itäpääty (1 kerros)
			[670307938, "W", 26.0, 5.0, 1.7, "_alarinne"], [670307938, "E", 22.0, 3.0, 1.7, "_ylarinne"], [-7, "Välikatu"], [-30, "Kauppakatu"],
			[-26, "Kauppakatu"], [-241, "Kauppakatu"], [-201, "Kauppakatu"], [-202, "Kauppakatu"],
			# Commons-kuvat 2026
			[516817389, "Pohjolankatu", 22.0], [230941730, "Linnankatu", 22.0], [643094591, "Asemakatu", 24.0], [643050656, "SE", 40.0, 9.0],
			[-191, "NE", 34.0, 8.0], [532271490, "Sammonkatu", 20.0], [243278927, "", 24.0], [116907604, "E", 30.0, 7.0],
			[173780333, "", 14.0, 3.0], [828268026, "", 26.0], [230941731, "SE", 32.0, 10.0], [230997611, "Kauppakatu", 26.0, 8.0],
			[233174789, "Kauppakatu", 26.0, 9.0], [643078092, "Kauppakatu", 24.0], [643051581, "", 30.0, 8.0], [643051579, "", 24.0],
			[232773030, "Linnankatu", 22.0], [232772371, "", 30.0, 8.0], [643092538, "", 26.0], [243285134, "Kalevankatu", 24.0],
			[825128390, "", 24.0], [571430612, "Pohjolankatu", 22.0, 4.0], [-611, "Kauppakatu", 30.0, 5.0], [-611, "Kauppakatu", 12.0, 2.0, 1.7, "_ovet"], [-611, "Kauppakatu", 40.0, 4.0, 26.0], [-126, "Kauppakatu", 12.0, 3.5], [344276331, "", 34.0, 8.0], [826195063, "", 30.0], [1339100487, "", 40.0, 9.0], [173780335, "", 26.0],
			# katot ylhäältä (5. kenttä: kameran korkeus)
			[643094591, "Asemakatu", 30.0, 0.0, 22.0], [643050656, "SE", 50.0, 6.0, 30.0], [-191, "NE", 50.0, 6.0, 30.0],
			[643078092, "Kauppakatu", 30.0, 2.0, 20.0], [643051579, "", 30.0, 2.0, 20.0], [828268026, "", 30.0, 2.0, 22.0],
			[516817389, "Pohjolankatu", 26.0, 3.0, 16.0], [532271490, "Sammonkatu", 24.0, 4.0, 14.0], [643051581, "", 34.0, 6.0, 24.0]]:
		var fid: int = fe[0]
		var bi: int = k._bld_ids.find(fid)
		if bi < 0:
			print("TESTI VIKA julkisivun talo puuttuu: %d" % fid)
			continue
		var poly: PackedVector2Array = k._bld_polys[bi]
		var e: Array = [] if fe[1] == "" else (k._edge_toward(poly, fe[1]) if Kajaani.COMPASS.has(fe[1]) else k._edge_facing(poly, fe[1]))
		if e.is_empty():
			var dr: Array = k._door_for(poly, 0.0, false)
			e = [dr[0], dr[1], 10.0]
		var em: Vector2 = e[0]
		var eo: Vector2 = e[1]
		var dist: float = fe[2] if fe.size() > 2 else (11.0 if fid in [37901712, -26, -241] else 18.0)
		var cp := em + eo * dist + eo.orthogonal() * 4.0
		while dist > 7.0 and _in_building(cp):  # kamera ei toisen talon sisään: lähemmäs
			dist -= 2.0
			cp = em + eo * dist + eo.orthogonal() * 4.0
		var look: float = fe[3] if fe.size() > 3 else 5.0
		var up: float = fe[4] if fe.size() > 4 else 2.5
		shots.append(["julkisivu_%d%s" % [fid, str(fe[5]) if fe.size() > 5 else ("_ylhaalta" if fe.size() > 4 else "")], Vector3(cp.x, k.h(cp.x, cp.y) + up, cp.y),
			Vector3(em.x, k.h(em.x, em.y) + look, em.y), 65.0])
	# 90-luvun pohjat: Commonsin 1989 kuvien kuvakulmat (Suutari, Wuoren kirjakauppa, Yhdyspankki, Hotelli Valjus) ja
	# SYP:n päätyseinä Lönnrotinkadulta: [nimi, kamera (x, z), katse (x, z), katseen korkeus, näkökenttä].
	for vk: Array in [["vrt_suutari", Vector2(-351.5, -668.5), Vector2(-367.5, -662.5), 4.0, 62.0],
			["vrt_wuori", Vector2(-336.0, -652.5), Vector2(-349.0, -641.0), 4.5, 72.0],
			["vrt_yhdyspankki", Vector2(-232.5, -528.0), Vector2(-262.0, -546.0), 7.0, 60.0],
			["vrt_valjus", Vector2(-277.0, -586.0), Vector2(-295.0, -582.0), 5.0, 72.0],
			["vrt_syp_paaty", Vector2(-226.0, -515.0), Vector2(-258.0, -525.0), 9.0, 60.0]]:
		shots.append([vk[0], g.call(vk[1].x, vk[1].y, 1.7), g.call(vk[2].x, vk[2].y, vk[3]), vk[4]])
	for lp: Array in k.legend_places:
		if lp[0] == "Hupari":
			var hp: Vector3 = lp[1]
			var ho: Vector3 = lp[2]
			var hc := hp + ho * 22.0 + ho.cross(Vector3.UP) * 10.0
			shots.append(["julkisivu_hupari", Vector3(hc.x, k.h(hc.x, hc.z) + 6.0, hc.z), Vector3(hp.x, k.h(hp.x, hp.z) + 1.5, hp.z) - ho * 10.0, 65.0])
	# Vanha linja-autoasema: kuvat aseman paikallisessa kehyksessä (+X kaakkoon, +Z laitureille), ilmakuva 2018 kuvan
	# suunnasta, laiturilta, katto, bussi, pääty ja ylhäältä.
	var la: Node3D = k.get_node_or_null("Linja-autoasema")
	if la == null:
		print("TESTI VIKA linja-autoasema puuttuu")
	else:
		var lx := la.global_transform
		for sh: Array in [["linja_ilma", Vector3(-4, 22, 52), Vector3(-2, 3, 2), 55.0],
				["linja_laituri", Vector3(-19, 2.2, 21), Vector3(-12, 2.8, 6.5), 65.0],
				["linja_katto", Vector3(-8, 12, 27), Vector3(-6, 5.5, 0), 50.0],
				["linja_bussi", Vector3(-33, 2.2, 19), Vector3(-25, 1.6, 12.3), 60.0],
				["linja_paaty", Vector3(-56, 6, 6), Vector3(-20, 4, 6), 50.0],
				["linja_matkahuolto", Vector3(15, 7.5, 17), Vector3(10, 5.6, 5.7), 50.0],
				["linja_grilli", Vector3(3.5, 2.3, 13.5), Vector3(-0.5, 2.0, 6.5), 55.0],
				["linja_grilli_luukku", Vector3(1.2, 2.1, 9.6), Vector3(-0.6, 1.9, 5.8), 50.0],
				["linja_ylha", Vector3(0, 75, 28), Vector3(0, 0, 24), 55.0]]:
			shots.append([sh[0], lx * (sh[1] as Vector3), lx * (sh[2] as Vector3), sh[3]])
	# Kirkko kolmesta kulmasta lähempää (pääty ja torni, sivulaiva, ylhäältä) ja jääkärimuistomerkki lähikuvana.
	var kc: Vector3 = k.spots["kirkko"][0]
	var kb: Dictionary = k._bld(k.CHURCH_ID)
	var kcen := Vector3.ZERO
	for q in kb.pts:
		kcen += Vector3(q[0], 0, q[1]) / float(kb.pts.size())
	var kdir := (kcen - Vector3(kc.x, 0, kc.z)).normalized()  # pääovelta kirkon keskelle (pituussuunta)
	var kside := kdir.cross(Vector3.UP)
	var ky: float = k.h(kcen.x, kcen.z)
	var kp1 := kcen - kdir * 45.0 + kside * 18.0
	shots.append(["kirkko_paaty", Vector3(kp1.x, ky + 3.0, kp1.z), Vector3(kcen.x, ky + 12.0, kcen.z) - kdir * 12.0, 60.0])
	var kp2 := kcen + kside * 40.0 + kdir * 5.0
	shots.append(["kirkko_sivu", Vector3(kp2.x, ky + 4.0, kp2.z), Vector3(kcen.x, ky + 10.0, kcen.z), 60.0])
	var kp3 := kcen - kside * 30.0 - kdir * 35.0
	shots.append(["kirkko_ylhaalta", Vector3(kp3.x, ky + 45.0, kp3.z), Vector3(kcen.x, ky + 5.0, kcen.z), 55.0])
	var kp4 := kcen - kdir * 34.0 - kside * 7.0
	shots.append(["kirkko_ovet", Vector3(kp4.x, ky + 2.0, kp4.z), Vector3(kcen.x, ky + 4.0, kcen.z) - kdir * 20.0, 55.0])
	var jp: Vector2 = k._poi("Jääkärimuistomerkki")
	if jp != Vector2.INF:
		var js: Vector2 = k.nearest_street(jp, false)[0]
		var jd := (js - jp).normalized() if js.distance_to(jp) > 0.5 else Vector2(0, 1)
		var jc := jp + jd * 6.0
		shots.append(["jaakari_lahi", Vector3(jc.x, k.h(jc.x, jc.y) + 2.4, jc.y), Vector3(jp.x, k.h(jp.x, jp.y) + 2.6, jp.y), 45.0])
		var jc2 := jp + jd.rotated(1.2) * 6.0
		shots.append(["jaakari_sivu", Vector3(jc2.x, k.h(jc2.x, jc2.y) + 2.4, jc2.y), Vector3(jp.x, k.h(jp.x, jp.y) + 2.6, jp.y), 45.0])
	# Kirkko esikuvien suunnista (Visit Kajaani 2022): alttaripääty viistosti tornin puolelta ja kylki tornin puolelta.
	var kk_n: Node3D = k.get_node_or_null("Kirkko")
	if kk_n != null:
		var kx := kk_n.global_transform
		# Torni on kirkon kehyksen -Z-kulmassa: alttaripääty ja kylki tornin puolelta, toinen kylki kulmatornin puolelta
		# (trip.com 1), tornipääty edestä (trip.com 5).
		shots.append(["kirkko_alttari", kx * Vector3(34, 2.0, -16), kx * Vector3(8, 9.0, -1), 60.0])
		shots.append(["kirkko_kylki", kx * Vector3(-2, 2.5, -48), kx * Vector3(-6, 14.0, 0), 60.0])
		shots.append(["kirkko_torni", kx * Vector3(-30, 6.0, -22), kx * Vector3(-12, 26.0, -8), 50.0])
		shots.append(["kirkko_lansi", kx * Vector3(-42, 1.8, -2), kx * Vector3(-14, 12.0, -1), 60.0])
		shots.append(["kirkko_kylki2", kx * Vector3(-14, 1.8, 22), kx * Vector3(4, 8.0, 6), 65.0])
	# Ortodoksinen kirkko esikuvien suunnista (kehys: origo kupolin akselilla, +Z eteisen julkisivu, +X oikealle edestä
	# katsoen, torni +X/-Z): edestä sorapihalta (Commons 2011 ja 2016), julkisivu lähempää, kylki ja torni lounaasta
	# (Commons 2021), kupoli ja lyhty, takaa ja ylhäältä.
	var ok_n: Node3D = k.get_node_or_null("Ortodoksinen kirkko")
	if ok_n == null:
		print("TESTI VIKA ortodoksinen kirkko puuttuu")
	else:
		var ox := ok_n.global_transform
		# Kameran korkeus maasta (y), kohde kirkon kehyksessä. orto_edesta kuten 2011 kuva (sovitettu: n. 47 m päästä).
		for sh: Array in [["orto_edesta", Vector3(5.0, 1.6, 47.0), Vector3(0.8, 8.0, 0.0), 40.0],
				["orto_edesta_lahi", Vector3(3.0, 1.7, 32.0), Vector3(1.0, 7.0, 0.0), 55.0],
				["orto_julkisivu", Vector3(0.15, 2.0, 22.0), Vector3(0.15, 4.6, 11.8), 55.0],
				["orto_ovet", Vector3(0.15, 1.7, 16.5), Vector3(0.15, 3.4, 11.8), 50.0],
				["orto_kylki", Vector3(28.0, 1.7, 2.0), Vector3(6.0, 9.5, -5.0), 62.0],
				["orto_torni", Vector3(28.0, 6.0, 14.0), Vector3(8.0, 9.0, -4.0), 42.0],
				["orto_kupoli", Vector3(-12.0, 13.0, 20.0), Vector3(0.0, 11.0, -1.0), 40.0],
				["orto_takaa", Vector3(-20.0, 3.0, -32.0), Vector3(2.0, 7.0, -6.0), 60.0],
				["orto_ylhaalta", Vector3(-26.0, 42.0, 30.0), Vector3(1.0, 5.0, -2.0), 55.0]]:
			var cp: Vector3 = ox * (sh[1] as Vector3)
			cp.y = k.h(cp.x, cp.z) + (sh[1] as Vector3).y
			shots.append([sh[0], cp, ox * (sh[2] as Vector3), sh[3]])
	# Raatihuone esikuvien suunnista (Commons 2009–2022) raatihuoneen kehyksessä (+Z torille, +X pitkä sivu): torilta
	# edestä, viistosti molemmista kulmista, tornin lähikuva, julkisivun keskiosa, pääty, takaa ja ylhäältä.
	var rh: Node3D = k.get_node_or_null("Raatihuone")
	if rh == null:
		print("TESTI VIKA raatihuone puuttuu")
	else:
		var rx := rh.global_transform
		for sh: Array in [["raati_tori", Vector3(0, 1.7, 34), Vector3(0, 5.5, 0), 50.0],
				["raati_viisto_a", Vector3(-22, 1.7, 27), Vector3(-1, 5.5, 0), 55.0],
				["raati_viisto_b", Vector3(15, 1.7, 31), Vector3(1, 5.5, 0), 55.0],
				["raati_torni", Vector3(12, 1.8, 11), Vector3(0, 11.5, 0), 28.0],
				["raati_keski", Vector3(-2, 2.2, 13), Vector3(-1, 4.6, 4.6), 50.0],
				["raati_paaty", Vector3(17, 10.0, 12), Vector3(8, 4.5, 0), 60.0],
				["raati_taka", Vector3(-8, 14.0, -20), Vector3(0, 4.5, 0), 60.0],
				["raati_ylha", Vector3(-16, 32, 24), Vector3(0, 6, 0), 50.0]]:
			shots.append([sh[0], rx * (sh[1] as Vector3), rx * (sh[2] as Vector3), sh[3]])
	var ka := Vector2(-532.6, -501.7)
	shots.append(["patsas_suuri_aika", Vector3(ka.x + 9, k.h(ka.x + 9, ka.y + 6) + 2.5, ka.y + 6), Vector3(ka.x, k.h(ka.x, ka.y) + 4.0, ka.y), 65.0])
	print("KAJAANI patsaat: %s" % [k.statues])
	# Ovet maan tasossa: rinteessä talon lattia tulee alimmasta kulmasta, joten ylärinteen ovi voi jäädä maan sisään.
	var ovia := 0
	var alla := 0
	for tyyli: Array in k._doors_s:
		for o: Transform3D in tyyli:
			ovia += 1
			var edessa: Vector3 = o.origin + o.basis.z.normalized() * 0.6
			var maa: float = k.h(edessa.x, edessa.z) - o.origin.y
			if maa > 0.3:
				alla += 1
				print("TESTI VIKA KAJAANI ovi maan sisällä %.2f m: (%.1f, %.1f)" % [maa, o.origin.x, o.origin.z])
	print("KAJAANI ovet: %d, maan sisällä %d" % [ovia, alla])
	# Ovet ja parvekkeet ovat seinässä (talon pohjan reuna enintään 0,5 m:n päässä) ja ovi enintään 0,6 m maan yläpuolella.
	var irti := 0
	var ilmassa := 0
	for laji: Array in [["ovi", k._doors_s], ["parveke", k._balc_s]]:
		for tyyli: Array in laji[1]:
			for o: Transform3D in tyyli:
				var p := Vector2(o.origin.x, o.origin.z)
				var d := INF
				for pts: PackedVector2Array in k._bld_polys + k.kuistit:
					if pts[0].distance_squared_to(p) > 40000.0:
						continue
					for i in pts.size():
						d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])))
				if d > 0.5:
					irti += 1
					print("TESTI VIKA KAJAANI %s %.2f m irti seinästä: (%.1f, %.1f)" % [laji[0], d, p.x, p.y])
				var eteen := p + Vector2(o.basis.z.x, o.basis.z.z).normalized() * 1.6
				if laji[0] == "ovi" and o.origin.y - k.h(eteen.x, eteen.y) > 0.6:
					ilmassa += 1
					print("MITTA KAJAANI ovi %.2f m maan yläpuolella: (%.1f, %.1f)" % [o.origin.y - k.h(eteen.x, eteen.y), p.x, p.y])
	print("KAJAANI ovia ja parvekkeita irti seinästä %d, ovia ilmassa %d" % [irti, ilmassa])
	# Ikkunat koko leveydeltä maan päällä (alareuna vähintään maan tasossa 0,5 m seinästä).
	for laji: Array in [["ikkuna", k._win_frames, 0.55, 0.65], ["näyteikkuna", k._shop_frames, 1.55, 1.3]]:
		var pahin := 0.0
		var pielessa := 0
		for o: Transform3D in laji[1]:
			var yli := -INF
			for u: float in [-1.0, 0.0, 1.0]:
				var q: Vector3 = o * Vector3(u * laji[2], -laji[3], 0.0) + o.basis.z.normalized() * 0.5
				yli = maxf(yli, k.h(q.x, q.z) - q.y)
			if yli > 0.05:
				pielessa += 1
				if yli > pahin or pielessa < 12:
					print("TESTI VIKA KAJAANI %s %.2f m maan sisällä: (%.1f, %.1f), ulos (%.2f, %.2f)" % [laji[0], yli, o.origin.x, o.origin.z, o.basis.z.normalized().x, o.basis.z.normalized().z])
				pahin = maxf(pahin, yli)
		print("KAJAANI %s: %d, alareuna maan sisällä %d, pahin %.2f m" % [laji[0], (laji[1] as Array).size(), pielessa, pahin])
	# Torin kahvikoju ja grilli luukun puolelta ja takaviistosta (--vain=torikioski).
	for kioski: Node3D in k.find_children("Torikioski_*", "Node3D", true, false):
		var kg := kioski.global_transform
		var kn := str(kioski.name).to_lower()
		shots.append([kn, kg * Vector3(2.6, 1.8, 5.2), kg * Vector3(0, 1.5, 0.6), 55.0])
		shots.append([kn + "_luukku", kg * Vector3(-0.7, 1.6, 2.6), kg * Vector3(0, 1.35, 0.4), 60.0])
		shots.append([kn + "_takaa", kg * Vector3(4.2, 2.2, -4.4), kg * Vector3(0, 1.3, 0), 55.0])
	# Torikojut asiakkaan silmin (--vain=torikoju): myyntipuoli on kojun +Z.
	for i in k.tori_kauppa.size():
		var koju: Node3D = k.tori_kauppa[i][1]
		var kt := koju.global_transform
		shots.append(["torikoju%02d" % i, kt * Vector3(1.0, 1.75, 1.75), kt * Vector3(-0.25, 0.75, 0.0), 62.0])
	# Vertailukuvat esikuvien kamerapaikoilta (tiedosto --vrt): vain ne, ei muita kuvia.
	if vrt != "":
		if kujat:
			await load("res://tools/testit/kajaanin_kujat.gd").kavelyt(self, k)
		for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(vrt)):
			var vk: Array = e.get("kamera", [0.0, 0.0, 1.7])
			var vo: Array = e.get("kohde", [0.0, 0.0, 4.0])
			if e.has("talo"):
				# Talon seinä ilmansuunnan (COMPASS) tai kadun nimen mukaan: kamera seinän normaalin suuntaan "etaisyys" m
				# ja "sivu" m sivuun, katse seinän keskelle korkeudella "katse".
				var vbi: int = k._bld_ids.find(int(e.talo))
				if vbi < 0:
					print("TESTI VIKA vertailun talo puuttuu: %s" % e.talo)
					continue
				var vp: PackedVector2Array = k._bld_polys[vbi]
				var vs := str(e.get("seina", ""))
				var ve: Array = k._edge_toward(vp, vs) if Kajaani.COMPASS.has(vs) else k._edge_facing(vp, vs)
				if ve.is_empty():
					var vdr: Array = k._door_for(vp, 0.0, false)
					ve = [vdr[0], vdr[1], 10.0]
				var vm2: Vector2 = ve[0]
				var vn: Vector2 = ve[1]
				# Naapuritalo ei peitä seinää: ensimmäinen paikka (pyydetty sivusiirto ensin, etäisyys alenevasti 8 m:iin asti,
				# sitten ±6 ja ±12 m sivuun), josta näkölinja seinän keskelle on vapaa eikä kamera ole talon sisällä.
				var vsivu := float(e.get("sivu", 0.0))
				var vq := vm2 + vn * float(e.get("etaisyys", 25.0)) + vn.orthogonal() * vsivu
				var vfound := false
				for vds: float in [0.0, 6.0, -6.0, 12.0, -12.0]:
					var vdist := float(e.get("etaisyys", 25.0))
					while vdist >= 8.0 and not vfound:
						var vc2 := vm2 + vn * vdist + vn.orthogonal() * (vsivu + vds)
						if not _in_building(vc2) and not _sight_blocked(vc2, vm2 + vn * 0.5, vbi):
							vq = vc2
							vfound = true
						vdist -= 2.0
					if vfound:
						break
				if not vfound:
					print("KAJAANI_KUVAT vertailu %s: näkölinja peittyy kaikista paikoista" % e.nimi)
				vk = [vq.x, vq.y, float(e.get("korkeus", 1.7))]
				vo = [vm2.x, vm2.y, float(e.get("katse", 5.0))]
			# Kamera ei talon sisään: siirretään kohteesta poispäin, kunnes se on ulkona (enintään 40 m).
			var vc := Vector2(vk[0], vk[1])
			var vd := (vc - Vector2(vo[0], vo[1])).normalized()
			var vm := 0
			while _in_building(vc) and vm < 40:
				vc += vd
				vm += 1
			vk = [vc.x, vc.y, vk[2]]
			var vy := maxf(k.h(vk[0], vk[1]), k.water_y(vk[0], vk[1]))
			await _shot(str(e.nimi), Vector3(vk[0], vy + float(vk[2]), vk[1]), Vector3(vo[0], k.h(vo[0], vo[1]) + float(vo[2]), vo[1]), float(e.get("fov", 55.0)))
		get_tree().quit()
		return
	# Liikenne ja kävelijät: kaupunki käyntiin 6 s ennen katukuvia, sitten autoja ja ihmisiä pitää näkyä.
	k.active = true
	# Pelkille talo- ja patsaskuville (--vain) liikennettä ei odoteta: 360 ruutua vie ohjelmistopiirrolla yli 10 min.
	var liikenne := only == "" or _wanted("liikenne_auto") or _wanted("kavelijat") or only.contains("linna")
	for i in 360 if liikenne else 6:
		await get_tree().process_frame
	if k._ls_built and liikenne:
		_linna_reitti()
	var near_cars := 0
	for car: Node3D in k.cars:
		var lp := k.to_local(car.global_position)
		if Vector2(lp.x, lp.z).distance_to(Vector2(-163, -500)) < 450.0:
			near_cars += 1
	print("KAJAANI autoja %d (keskustassa %d), kävelijöitä %d" % [k.cars.size(), near_cars, k._people.size()])
	if liikenne and (k.cars.size() < 10 or k._people.size() < 30):
		print("TESTI VIKA liian vähän autoja tai ihmisiä")
	var c0: Node3D = k.cars[0]
	var cl := k.to_local(c0.global_position)
	# Kuva heti (auto liikkuu): keskustassa ajava auto takaviistosta ja lähin kävelijä.
	var cc0: Node3D = c0
	for car: Node3D in k.cars:
		var lp2 := k.to_local(car.global_position)
		if Vector2(lp2.x, lp2.z).distance_to(Vector2(-163, -500)) < 450.0:
			cc0 = car
			break
	var cb := cc0.global_transform.basis
	if liikenne:
		await _shot("liikenne_auto", cc0.global_position + cb.z * 9.0 + cb.x * 3.0 + Vector3(0, 3.0, 0), cc0.global_position + Vector3(0, 1.0, 0), 60.0)
	var pe0: Node3D = null
	var pd := INF
	for pe: Array in k._people:
		var lp3 := k.to_local((pe[0] as Node3D).global_position)
		var dd := Vector2(lp3.x, lp3.z).distance_to(Vector2(-250, -560))
		if dd < pd:
			pd = dd
			pe0 = pe[0]
	if pe0 != null and liikenne:
		var pb := pe0.global_transform.basis
		await _shot("kavelijat", pe0.global_position - pb.z * 5.0 + pb.x * 2.0 + Vector3(0, 1.8, 0), pe0.global_position + Vector3(0, 1.0, 0), 60.0)
	print("KAJAANI auto 0 paikallinen %s maa %.2f" % [cl, k.drive_y(cl.x, cl.z)])
	# Katukalusteet (kajaani.gd _build_street_props, prop_spots): ensimmäinen A-teline ja julistepylväät läheltä.
	if _wanted("kalusteet"):
		if k.prop_spots.size() < 3:
			print("TESTI VIKA katukalusteita liian vähän: %d" % k.prop_spots.size())
		for pi in mini(k.prop_spots.size(), 4):
			var pp: Vector3 = k.prop_spots[pi if pi < 2 else k.prop_spots.size() - 4 + pi]
			await _shot("kalusteet_%d" % pi, pp + Vector3(3.2, 1.9, 3.2), pp + Vector3(0, 1.0, 0), 55.0)
	# Kaupunginteatteri samasta kulmasta kuin vertailukuva (Kauppakadun toiselta puolelta, tornin pää lähempänä).
	if _wanted("teatteri_vrt"):
		var tfar := Vector2(-184.2, -467.4)
		var tcor := Vector2(-213.0, -498.7)
		var tfd := (tcor - tfar).normalized()
		var tfo := Vector2(tfd.y, -tfd.x)  # ulos Kauppakadulle (koillinen)
		if tfo.dot(Vector2(1, -1)) < 0.0:
			tfo = -tfo
		var tcam := tfar + tfd * 27.0 + tfo * 22.0
		var tlook := tfar + tfd * 21.0
		var tbi: int = k._bld_ids.find(-611)
		if tbi >= 0:
			var tov: PackedVector2Array = k._teatteri_ovet(k._bld_polys[tbi])
			if tov.size() != 2:
				print("TESTI VIKA teatterin ovia %d (pitäisi 2)" % tov.size())
			for oi in tov.size():
				var oq: Vector2 = tov[oi] + tfo * 6.5 - tfd * 1.5
				await _shot("teatteri_ovi_%d" % oi, Vector3(oq.x, k.h(oq.x, oq.y) + 1.6, oq.y), Vector3(tov[oi].x, k.h(tov[oi].x, tov[oi].y) + 1.6, tov[oi].y), 60.0)
		var tq := tcor + tfo * 13.0 - tfd * 6.0
		await _shot("teatteri_torni", Vector3(tq.x, k.h(tq.x, tq.y) + 2.0, tq.y), Vector3(tcor.x, k.h(tcor.x, tcor.y) + 6.5, tcor.y), 55.0)
		await _shot("teatteri_vrt", Vector3(tcam.x, k.h(tcam.x, tcam.y) + 1.6, tcam.y), Vector3(tlook.x, k.h(tlook.x, tlook.y) + 4.5, tlook.y), 72.0)
	# Ämmäkosken voimala Commons-kuvien kulmista: yläkanavan puolelta (etelä, nostoportaalit; Ämmäkoski_power_plant_
	# Kajaani_20210623.jpg) ja alajuoksulta (länsi, graniittijalusta ja pato; Ämmäkoski_power_plant_2.jpg). Kamera aina
	# maan tai veden yläpuolelle (pelkkä maasto jäi rannan veden kohdalla joenpohjaan tai penkan sisään).
	if _wanted("voimala_amma"):
		var wg := func(x: float, z: float, up: float) -> Vector3:
			return Vector3(x, maxf(k.h(x, z), k.water_y(x, z)) + up, z)
		var vc := Vector2(-424.0, -1048.0)  # voimalan pohjan keskikohta (OSM 828152690)
		# Kaakkoissivu (yläallas) idästä altaan yli (ilmakuvat 1987, 2021); alajuoksun puoli näkyy kuvassa pato_amma.
		await _shot("voimala_amma_ylakanava", wg.call(-370.0, -1030.0, 2.5), Vector3(-400.0, 133.0, -1045.0), 50.0)
	# Suojatiet ja liikennevalot (kajaani.gd CROSSINGS): Anttilan kulma jalkakäytävältä ja ylhäältä, Kirkkokadun kulma.
	for jpair: Array in [["valot_anttila", "Kauppakatu", "Lönnrotinkatu"], ["suojatie_kirkkokatu", "Kauppakatu", "Kirkkokatu"]]:
		if not _wanted(str(jpair[0])):
			continue
		var xs: Array = k._junctions(jpair[1], jpair[2])
		if xs.is_empty():
			print("TESTI VIKA risteystä ei löytynyt: %s × %s" % [jpair[1], jpair[2]])
			continue
		var xp: Vector2 = xs[0][0]
		var xd: Vector2 = xs[0][1]
		var xy: float = k.h(xp.x, xp.y)
		var xeye := xp + xd * 22.0 + xd.orthogonal() * (7.0 if jpair[0] == "valot_anttila" else 4.0)  # Kirkkokadulla talo on 7 m:n päässä
		await _shot(str(jpair[0]), Vector3(xeye.x, float(k.h(xeye.x, xeye.y)) + 1.7, xeye.y), Vector3(xp.x, xy + 2.0, xp.y), 60.0)
		await _shot(str(jpair[0]) + "_ylha", Vector3(xp.x + 18.0, xy + 22.0, xp.y + 18.0), Vector3(xp.x, xy, xp.y), 55.0)
	for s in shots:
		if not _wanted(str(s[0])):
			continue
		await _shot(s[0], s[1], s[2], s[3])
	# Tervakanavan kaide (V-244): kävelijä kävelee kohti kanavaa molemmilta reunoilta ja sulun kohdalla (päät ovat jokea);
	# se ei saa päästä seinien väliin (maa ja törmäys ovat kaivannon kohdalla reunan tasossa) eikä pudota.
	if _wanted("kanava_kaide"):
		var tk_d: Vector2 = Kajaani.CANAL_B - Kajaani.CANAL_A
		var tk_n := tk_d.normalized().orthogonal()
		for tk_kv: Array in [["pohjoinen", Kajaani.CANAL_A + tk_d * 0.3 - tk_n * 7.0, tk_n], ["etela", Kajaani.CANAL_A + tk_d * 0.7 + tk_n * 7.0, -tk_n],
				["sulku", Kajaani.CANAL_A + tk_d * Kajaani.CANAL_LOCK - tk_n * 7.0, tk_n]]:
			var tk_alku: Vector2 = tk_kv[1]
			var tk_suunta: Vector2 = tk_kv[2]
			k.enter_at(Vector3(tk_alku.x, k.h(tk_alku.x, tk_alku.y), tk_alku.y), atan2(-tk_suunta.x, -tk_suunta.y))
			await get_tree().process_frame
			Input.action_press("forward")
			var tk_ymin := INF
			for i in 150:
				await get_tree().physics_frame
				tk_ymin = minf(tk_ymin, k.walker.position.y)
			Input.action_release("forward")
			var tk_p: Vector3 = k.walker.position
			var tk_e: Vector3 = k._canal_local(Vector2(tk_p.x, tk_p.z))
			var tk_sisalla: bool = k._in_canal(Vector2(tk_p.x, tk_p.z), 0.0)
			print("KAJAANI kanavan kaide %s: alku %s loppu %s, akselilta %.2f m, matka %.1f m, alin y %.2f, maa %.2f" % [tk_kv[0],
				tk_alku.round(), Vector2(tk_p.x, tk_p.z).round(), absf(tk_e.y), tk_e.x, tk_ymin, k.h(tk_p.x, tk_p.z)])
			if tk_sisalla or tk_ymin < k.h(tk_p.x, tk_p.z) - 1.0:
				print("TESTI VIKA kävelijä pääsi Tervakanavaan (%s)" % tk_kv[0])
			# Kansikiven reuna (5,5 m akselista) pysäyttää kävelijän jo ennen kaidetta (ajo 14.12.: 5,8 m).
			if absf(tk_e.y) < Kajaani.CANAL_HALF + 0.2:
				print("TESTI VIKA kävelijä seinällä tai sen yli (%s, %.2f m)" % [tk_kv[0], absf(tk_e.y)])
		await _shot("kanava_kaide", k.walker.global_position + Vector3(4, 3, 4), k.walker.global_position + Vector3(0, 0.8, 0), 60.0)
		k.walker.visible = false
	# Kävelijä laiturilla (junasta tultu).
	if only == "" or "kavelija".contains(only):
		k.arrive()
		for i in 60:
			await get_tree().process_frame
		var w: Node3D = k.walker
		print("KAJAANI kävelijä %s maa %.2f" % [w.position, k.h(w.position.x, w.position.z)])
		if w.position.y < k.h(w.position.x, w.position.z) - 0.5:
			print("TESTI VIKA kävelijä maan alla")
		await _shot("kavelija", w.global_position + Vector3(3, 2.2, 5), w.global_position + Vector3(0, 1.2, 0), 60.0)
	get_tree().quit()


func _katto(b: Dictionary) -> void:
	var pts := PackedVector2Array()
	for q: Array in b.pts:
		pts.append(Vector2(q[0], q[1]))
	var ob: Dictionary = k._obb(pts)
	var c: Vector2 = ob.center
	var l: float = maxf((ob.size as Vector2).x, (ob.size as Vector2).y)
	for i in 3:
		var p := c + Vector2.from_angle(float(ob.angle) + 0.7 + i * PI) * (l * 0.7 + 14.0)
		var y: float = k.h(c.x, c.y) + l * 0.45 + 15.0 if i < 2 else k.h(p.x, p.y) + 2.0
		await _shot("katto_%d_%d" % [int(b.id), i], Vector3(p.x, y, p.y), Vector3(c.x, k.h(c.x, c.y) + 4.0, c.y), 58.0)


func _shot(name: String, from: Vector3, to: Vector3, fov: float) -> void:
	cam.current = true
	cam.fov = fov
	cam.look_at_from_position(from, to)
	if k != null and not k.active:
		k._cull(1.0)  # paikallaan olevat hahmot näkyviin myös ilman liikennettä (--vrt)
	for i in 6:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out + "/" + name + ".png")
	print("KAJAANI_KUVAT kuva " + out + "/" + name + ".png")
	print("KUORMA %s piirtokutsuja %d, kolmioita %d tuhatta" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


## Linnansaarelle pääsee kävellen: sillan jalkakäytävältä kaiteen aukon, tasanteen ja portaiden kautta nurmelle,
## etelämuurin ovesta sisään ja sillan alle sisäpihalle (kohde "linna"). Säteet alas 0,3 m välein (askel < 0,4 m,
## pinta löytyy) ja vaakasäteet 0,5 ja 1,4 m korkeudella (ei esteitä).
func _linna_reitti() -> void:
	var space := k.get_world_3d().direct_space_state
	var gm: float = (k._ls_gap.x + k._ls_gap.y) / 2.0
	var s_end: float = -k.LS_HALF - k.LS_LANDING - k.LS_STAIR_RUN
	var way: Array[Vector2] = []
	for p3: Vector3 in [k._ls_pt(gm, -3.9), k._ls_pt(gm, -k.LS_HALF - 0.6), k._ls_pt(gm, s_end - 0.6), k._ls_pt(k._ls_gap.x - 0.8, s_end - 0.4)]:
		way.append(Vector2(p3.x, p3.z))
	# Portaiden juurelta etelämuurin länsiovelle (u -20,9), sisään ja itään sillan alle sisäpihalle.
	for uv: Vector2 in [Vector2(-20.9, -12.6), Vector2(-20.9, -8.0), Vector2(-20.9, -4.2), Vector2(-10.0, -4.0), Vector2(-6.5, 0.5)]:
		way.append(k._lk_world(uv.x, uv.y))
	var prev_y := INF
	var prev := Vector3.INF
	var bad := 0
	var n := 0
	for i in way.size() - 1:
		var steps := ceili(way[i].distance_to(way[i + 1]) / 0.3)
		for j in steps:
			var q := way[i].lerp(way[i + 1], float(j) / steps)
			# Ylin pinta voi olla sillan kansi tai oviaukon kaari: kävelypinta on ylin, joka on enintään 0,5 m edellistä
			# ylempänä.
			var hit := {}
			var y := INF
			var from := 150.0
			while true:
				hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, from, q.y), Vector3(q.x, 100.0, q.y)))
				if hit.is_empty():
					y = INF
					break
				y = hit.position.y
				if prev_y == INF or y < prev_y + 0.5:
					break
				from = y - 0.05
			n += 1
			if y == INF:
				print("TESTI VIKA linnan reitti: ei pintaa kohdassa %s" % q)
				bad += 1
				continue
			if prev_y != INF and absf(y - prev_y) > 0.4:
				print("TESTI VIKA linnan reitti: askel %.2f m kohdassa %s (osa %d)" % [y - prev_y, q, i])
				bad += 1
			var here := Vector3(q.x, y, q.y)
			if prev != Vector3.INF:
				for up: float in [0.5, 1.4]:
					var blk := space.intersect_ray(PhysicsRayQueryParameters3D.create(prev + Vector3(0, up, 0), here + Vector3(0, up, 0)))
					if not blk.is_empty():
						print("TESTI VIKA linnan reitti: este %.1f m korkeudella kohdassa %s (osa %d)" % [up, blk.position, i])
						bad += 1
			prev_y = y
			prev = here
	print("LINNA reitti %d pistettä, vikoja %d, loppu %.2f (sisäpihan maa %.2f)" % [n, bad, prev_y, k.h(way[-1].x, way[-1].y)])

## Kulkeeko näkölinja a -> b jonkin muun talon kuin skip:n läpi (näyte metrin välein).
func _sight_blocked(a: Vector2, b: Vector2, skip: int) -> bool:
	var n := int(a.distance_to(b))
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		for j in k._bld_polys.size():
			if j != skip and Geometry2D.is_point_in_polygon(p, k._bld_polys[j]):
				return true
	return false


func _in_building(p: Vector2) -> bool:
	if Kajaani.Kujat.kaytavassa(p):
		return false
	for poly: PackedVector2Array in k._bld_polys:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false


## Kuvan nimi --vain-suodattimen mukaan (pilkuilla erotetut nimen osat, mikä tahansa riittää).
func _wanted(n: String) -> bool:
	if only == "":
		return true
	for o in only.split(","):
		if o != "" and n.contains(o):
			return true
	return false
