extends Node3D
## Pihapingiksen lyönnit vaiheittain läheltä (pingis_pelaaja.gd): sama pallo joka kerta, kuvat sivulta ja edestä.
## Mittaa samalla lavan ja pallon eron osumassa sekä mailan ja vartalon ja jalkojen ja maan läpimenot.
## Ajo: tools/testit/aja.sh tscn tools/testit/pihapingis_vaiheet.tscn [--vain=kammen,rysty] [--santtu]
const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Pelaaja := preload("res://scripts/pingis_pelaaja.gd")
const Pose := preload("res://scripts/pose.gd")
## Tilat ilman lyöntiä: nimi -> [pelaajan tila, nopeus eteen (m/s), kuvien hetket]
const TILAT := {
	"juoksu_eteen": ["valmis", 3.6, [0.05, 0.15, 0.25, 0.35, 0.45, 0.55, 0.65]],
	"juoksu_taakse": ["valmis", -3.6, [0.05, 0.15, 0.25, 0.35, 0.45, 0.55, 0.65]],
	"ilo": ["ilo", 0.0, [0.1, 0.25, 0.4, 0.55, 0.8, 1.1, 1.7]],
	"suru": ["suru", 0.0, [0.1, 0.3, 0.5, 0.8, 1.1, 1.5, 2.0]],
	"voitto": ["voitto", 0.0, [0.1, 0.25, 0.4, 0.6, 0.8, 1.1, 1.5]],
}
## nimi: [pallon korkeus osumassa, sivulle (oikea +), eteen, smash, juoksu alussa (m/s eteen), hyppy]
const LYONNIT := {
	"kammen": [1.1, 0.5, 0.5, false, 0.0, false],
	"kammen_matala": [0.45, 0.5, 1.0, false, 1.5, false],
	"kammen_korkea": [1.45, 0.45, 0.5, false, 0.0, false],
	"rysty": [1.1, -0.35, 0.5, false, 0.0, false],
	"rysty_matala": [0.45, -0.3, 1.0, false, 1.5, false],
	"rysty_korkea": [1.45, -0.3, 0.45, false, 0.0, false],
	"yla": [2.05, 0.2, 0.35, true, 0.0, false],
	"hyppy": [2.55, 0.2, 0.35, true, 0.0, true],
	"syotto": [0.0, 0.0, 0.0, false, 0.0, false],
}
var out := "user://pihapingis"
var cam: Camera3D
var pallo: MeshInstance3D
var osuu_vartaloon := 0


func _ready() -> void:
	var vain := PackedStringArray()
	var look := Looks.player()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif a == "--santtu":
			look = Mokki.SANTTU_LOOK
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.76, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_energy = 0.6
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(30, 0.1, 30)), Vector3(0, -0.05, 0), Color(0.36, 0.5, 0.24))
	cam = Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	pallo = MeshInstance3D.new()
	pallo.mesh = B.sphere(Pelaaja.PALLO_R, 16)
	pallo.material_override = B.unshaded(Color(1.0, 0.6, 0.15))
	add_child(pallo)
	var ch := Looks.make(self, look)
	var p: RefCounted = Pelaaja.new(ch, 0.0, 1.0, Color(0.85, 0.72, 0.5))
	ch.set_process(false)  # kello käy vain tästä: joka kuva tarkalla hetkellä
	for k in 4:
		await get_tree().process_frame
	for nimi: String in LYONNIT:
		if not vain.is_empty() and not vain.has(nimi):
			continue
		var l: Array = LYONNIT[nimi]
		var syotto := nimi == "syotto"
		p.aseta(0.0)
		p.vaihda_tila("valmis")
		p.ota_pallo(syotto)
		var aika := 0.28
		var osumapaikka: Vector3 = Vector3(l[2], l[0], l[1])
		var tulo := Vector3(-5.0, -1.5 if l[0] < 1.8 else -2.5, 0.0)
		var rata := PackedVector3Array()
		var alku := 0.9  # näin kauan pallo lentää ennen lyöntinappia
		for k in int((alku + 1.2) * Pelaaja.HZ):
			var t := k / Pelaaja.HZ - (alku + aika)
			rata.append(osumapaikka + tulo * t - Vector3(0, Pelaaja.G * t * t / 2.0, 0))
		var dt := 1.0 / 120.0
		var kello := 0.0
		p.kohde_v = l[4]
		p.havahdu()
		while kello < alku - 0.0001:
			p.katse = rata[int(kello * Pelaaja.HZ)] if not syotto else p.pallon_paikka()
			if not syotto:
				p.odota(rata, kello)
			if l[5] and kello >= alku - 0.20 and kello < alku - 0.19:
				p.hyppaa()
			_askel(p, dt)
			kello += dt
		var ulos := Vector3(6, 3.4, 0) if not l[3] else Vector3(11, -0.4, 0)
		if syotto:
			p.syota(Vector3(6, 4.5, 0))
			aika = Pelaaja.SYOTTO_T
		else:
			var plan: Dictionary = p.suunnittele(l[3], rata, kello)
			aika = plan.aika
			osumapaikka = plan.piste
			p.lyo(plan, (ulos * 1.25 - tulo).normalized(), 1.0 if l[3] else 0.15)
			print("VAIHE %s: osuu %s, laji %s, aika %.2f, laatu %.2f, h %.2f" % [nimi, plan.osuu, plan.laji, plan.aika, plan.laatu, plan.h])
		var hetket := [0.0, aika - 0.17, aika - 0.07, aika, aika + 0.06, aika + 0.17, aika + 0.45]
		if syotto:
			hetket = [0.0, 0.2, 0.4, 0.55, aika, aika + 0.08, aika + 0.2]
		var kuvat: Array = [[], []]
		var t := 0.0
		var irti := Vector3.ZERO
		for h: float in hetket:
			while t < h - 0.0001:
				var s := minf(dt, h - t)
				var pp := pallo.position
				_askel(p, s)
				t += s
			if syotto:
				if t < Pelaaja.HEITTO_T:
					pallo.position = p.pallon_paikka()
					irti = pallo.position
				else:
					p.ota_pallo(false)
					osumapaikka = p.syottopiste_l() if p.lyomassa() else osumapaikka
					var kesto := Pelaaja.SYOTTO_T - Pelaaja.HEITTO_T
					var u := t - Pelaaja.HEITTO_T
					pallo.position = irti + ((osumapaikka - irti) / kesto + Vector3(0, Pelaaja.G * kesto / 2.0, 0)) * u - Vector3(0, Pelaaja.G * u * u / 2.0, 0)
			else:
				pallo.position = rata[mini(int((kello + t) * Pelaaja.HZ), rata.size() - 1)]
			if t > aika + 0.001:
				pallo.position = osumapaikka + ulos * (t - aika) - Vector3(0, Pelaaja.G * (t - aika) * (t - aika) / 2.0, 0)
			p.katse = pallo.position
			if absf(t - aika) < 0.001:
				var lapa: Transform3D = p.lapa_nyt()
				print("MITTA %s osuma: lapa pallosta %.3f m, kulma %.0f°, nivelrajauksia %d" % [nimi, lapa.origin.distance_to(osumapaikka - (p._l.n as Vector3) * (Pelaaja.PALLO_R + Pelaaja.LAPA_PAKSUUS / 2.0)),
					rad_to_deg(acos(clampf(absf(lapa.basis.z.dot(p._l.n)), 0, 1))), ch.nivel_korjaukset])
			await _kuvaa(p, kuvat, "%s %.2f" % [nimi, t - aika])
		_arkki(kuvat, nimi)
	pallo.visible = false
	for nimi: String in TILAT:
		if not vain.is_empty() and not vain.has(nimi):
			continue
		var l: Array = TILAT[nimi]
		p.aseta(0.0)
		p.ota_pallo(false)
		p.ei_odota()
		p.vaihda_tila(l[0])
		p.kohde_v = l[1]
		var kuvat: Array = [[], []]
		var t := 0.0
		for h: float in l[2]:
			while t < h - 0.0001:
				p.katse = p.juuri + Vector3(4, 1.6, 0)
				_askel(p, 1.0 / 120.0)
				t += 1.0 / 120.0
				if OS.get_cmdline_user_args().has("--jalkaloki") and roundi(t * 120.0) % 5 == 0:
					var osat := ""
					for lr: String in ["_l", "_r"]:
						var j: Dictionary = p._jalka[lr]
						osat += "  %s z %+.2f y %.2f %s" % [lr, p._juureen(j.p).z, j.y, "askel %.2f/%.2f" % [j.t, j.kesto] if j.askel else "maassa"]
					print("MITTA JALKA %s t %.2f v %.1f lasku %.2f%s" % [nimi, t, p.v.x, p._lasku, osat])
			await _kuvaa(p, kuvat, "%s %.2f" % [nimi, t])
		p.kohde_v = 0.0
		_arkki(kuvat, nimi)
	if osuu_vartaloon > 0:
		print("TESTI VIKA maila tai käsi vartalon sisällä %d kuvassa" % osuu_vartaloon)
	print("TESTI valmis")
	get_tree().quit()


func _askel(p: RefCounted, dt: float) -> void:
	p.paivita(dt)
	p.osuma_nyt()
	p.ch._update_pose(dt)


func _kuvaa(p: RefCounted, kuvat: Array, nimi: String) -> void:
	var c: Vector3 = p.juuri + Vector3(0.15, 1.15 + p.y * 0.7, 0)
	for v in 2:
		cam.look_at_from_position(c + (Vector3(0, 0.15, 5.0) if v == 0 else Vector3(4.6, 0.5, -1.7)), c, Vector3.UP)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		var w := im.get_width()
		var hh := im.get_height()
		var osa := im.get_region(Rect2i(w / 2 - hh * 4 / 10, 0, hh * 8 / 10, hh))
		osa.resize(400, 500, Image.INTERPOLATE_LANCZOS)
		kuvat[v].append(osa)
	# Maila vartaloa vasten: paistetun verkon pisteet lavan levyn sisällä (1,2 cm:n paksuudelta).
	var lapa: Transform3D = p.lapa_nyt().affine_inverse()
	for osa: Array in [["vartalo ja pää", ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"]], ["jalat", ["thigh_l", "thigh_r", "calf_l", "calf_r"]],
			["vasen käsi", ["upperarm_l", "lowerarm_l", "hand_l"]]]:
		var n := 0
		for q: Vector3 in Pose.limb_points(p.ch, self, osa[1], 0, null, null, true):
			var k := lapa * q
			if absf(k.z) < 0.012 and Vector2(k.x, k.y).length() < Pelaaja.LAPA_R:
				n += 1
		if n > 0:
			osuu_vartaloon += 1
			print("MITTA LAPA %s: %d pistettä lavassa (%s)" % [nimi, n, osa[0]])
	# Jalat maassa: syvin kohta (maa on y = 0).
	var alin := 9.0
	for q: Vector3 in Pose.limb_points(p.ch, self, ["foot_l", "foot_r", "ball_l", "ball_r"]):
		alin = minf(alin, q.y)
	if alin < -0.02 or (alin > 0.03 and p.y <= 0.0 and p._hop < 0.0):
		print("MITTA MAA %s: alin kohta %.3f m" % [nimi, alin])


func _arkki(kuvat: Array, nimi: String) -> void:
	var arkki := Image.create(400 * kuvat[0].size(), 1000, false, kuvat[0][0].get_format())
	for v in 2:
		for i in kuvat[v].size():
			arkki.blit_rect(kuvat[v][i], Rect2i(0, 0, 400, 500), Vector2i(i * 400, v * 500))
	arkki.save_png("%s/%s.png" % [out, nimi])
