extends Node3D
## Amatööri-illan esiintymisasu erikseen (scripts/amatoori_asu.gd): pelaaja asussa neutraalissa valossa.
## 1. Asennot (Idle, Walk_Formal, Jump, Dance, Hit_Chest, Death) animaation eri kohdista: läpimenot numeroina
##    (AmatooriAsu.lapimenot: iho asun läpi ja raaja asun alle; AmatooriAsu.paa_lapimenot: iho tai tukka lakin tai
##    lasien läpi; ASU-rivit) ja kuvat edestä, sivulta, takaa ja 3/4.
## 2. Lähikuvat pussista, takanauhasta, lakista, laseista ja liivin reunasta.
## 3. Tankotanssi (tanko_game.gd) samassa valossa: jokainen liike, läpimenot liikkeen keskeltä ja kuvat.
## Vika: TESTI VIKA. Ajo: tools/testit/aja.sh tscn tools/testit/amatoori_asu.tscn

const Looks := preload("res://scripts/looks.gd")
const AmatooriAsu := preload("res://scripts/amatoori_asu.gd")
const Ote := preload("res://scripts/ote.gd")
const TankoGame := preload("res://scripts/tanko_game.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://amatoori_asu"
var cam: Camera3D
var viat := 0
var pahin: Array = []  # viimeisimmän tarkistuksen syvin läpimeno: [nimi, paikka, normaali] (lähikuva)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.53, 0.58)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.63)
	we.environment.ambient_light_energy = 0.6
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(we)
	for l: Array in [[Vector3(-40, 30, 0), 1.2, true], [Vector3(-20, 200, 0), 0.5, false], [Vector3(-15, 110, 0), 0.4, false]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.shadow_enabled = l[2]
		add_child(sun)
	var floor_m := MeshInstance3D.new()
	floor_m.mesh = PlaneMesh.new()
	(floor_m.mesh as PlaneMesh).size = Vector2(8, 8)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.32, 0.3, 0.3)
	floor_m.material_override = fm
	add_child(floor_m)
	cam = Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	var base := Looks.player()
	var c: Node3D = Looks.make(self, AmatooriAsu.look(base))
	var t0 := Time.get_ticks_msec()
	AmatooriAsu.pue(c)
	print("ASU rakennus %d ms (lakki, lasit, liivi, stringi)" % (Time.get_ticks_msec() - t0))
	var t1 := Time.get_ticks_msec()
	var c2: Node3D = Looks.make(self, AmatooriAsu.look(base))
	AmatooriAsu.pue(c2)
	print("ASU rakennus välimuistista %d ms" % (Time.get_ticks_msec() - t1))
	c2.queue_free()
	for mi in c.skeleton.get_children():
		if mi is MeshInstance3D and mi.has_meta("asu"):
			print("ASU osa %s: %d pistettä, pintoja %d" % [mi.name, (mi.mesh as ArrayMesh).surface_get_array_len(0), mi.mesh.get_surface_count()])
		if mi is MeshInstance3D and String(mi.name) == "Genitals":
			print("TESTI VIKA sukuelinten verkko lisättiin asun alle")
			viat += 1
	if Looks.player() != base:
		print("TESTI VIKA Looks.player() muuttui asusta")
		viat += 1
	c.set_process(false)
	await _wait(6)
	if "--vain=tanko" in OS.get_cmdline_user_args():
		c.queue_free()
		await _wait(3)
		await _tanko()
		print("ASU viat yhteensä %d" % viat)
		get_tree().quit()
		return
	var poses := [["idle", "Idle", 0.3], ["kavely_a", "Walk_Formal", 0.25], ["kavely_b", "Walk_Formal", 0.75],
		["hyppy_a", "Jump", 0.3], ["hyppy_b", "Jump", 0.55], ["hyppy_c", "Jump", 0.8], ["dance_a", "Dance", 0.2],
		["dance_b", "Dance", 0.45], ["dance_c", "Dance", 0.7], ["dance_d", "Dance", 0.92], ["isku", "Hit_Chest", 0.4],
		["kaatuu", "Death01", 0.45], ["maassa", "Death01", 0.99]]
	for ps: Array in poses:
		_pose(c, ps[1], ps[2])
		await _wait(3)
		_check(c, ps[0])
		await _worst()
		if ps[0] == "idle":
			await _views(c, ps[0], true)
			await _closeups(c)
		else:
			await _views(c, ps[0], false)
			await _crotch(c, ps[0])
	c.queue_free()
	await _wait(3)
	await _tanko()
	print("ASU viat yhteensä %d" % viat)
	get_tree().quit()


## Lähikuva syvimmästä läpimenosta (normaalin suunnasta 30 cm).
func _worst() -> void:
	if pahin.is_empty():
		return
	var p: Vector3 = pahin[1]
	cam.look_at_from_position(p + (pahin[2] as Vector3) * 0.3 + Vector3.UP * 0.02, p)
	await _wait(2)
	await _shot("%s_pahin" % pahin[0])


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _pose(c: Node3D, anim: String, frac: float) -> void:
	c.play(anim, 0.0)
	c.anim.seek(c.anim_length(anim) * frac, true)
	c.refresh_pose()


func _check(c: Node3D, nm: String) -> void:
	pahin = []
	var r: Dictionary = AmatooriAsu.lapimenot(c)
	print("ASU %s: iho asun läpi %d (syvin %.1f mm), raaja asun alla %d (syvin %.1f mm), pehmeät %d (syvin %.1f mm), nivelrajat %d, lapimenokorjaukset %d" % [nm,
		r.iho, r.iho_mm, r.raaja, r.raaja_mm, r.pehmea, r.pehmea_mm, c.nivel_korjaukset, c.lapimeno_korjaukset])
	if r.iho > 0:
		pahin = [nm, r.pahin, r.pahin_n]
	for m: String in r.missa:
		print("  ASU %s %s" % [nm, m])
	if r.iho > 0 or r.raaja > 0:
		print("TESTI VIKA asun läpimeno asennossa %s: iho %d, raaja %d" % [nm, r.iho, r.raaja])
		viat += 1
	# Koppalakki ja pilotit: iho tai tukka lakin tai sankojen läpi.
	var h: Dictionary = AmatooriAsu.paa_lapimenot(c)
	for osa: String in h:
		var o: Dictionary = h[osa]
		print("ASU %s %s: pisteitä %d, ihon tai tukan sisällä %d (syvin %.1f mm)" % [nm, osa, o.pisteet, o.n, o.mm])
		for m: String in o.missa:
			print("  ASU %s %s" % [nm, m])
		if int(o.pisteet) == 0 or int(o.n) > 0:
			print("TESTI VIKA %s: %s puuttuu tai menee pään tai tukan läpi (%d pistettä, syvin %.1f mm)" % [nm, osa, o.n, o.mm])
			viat += 1


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))


## Kuvat hahmon ympäriltä: edestä, sivulta (oikea), takaa ja 3/4 (vasen etuviisto).
func _views(c: Node3D, nm: String, all: bool) -> void:
	var gp: Vector3 = c.global_position
	var cen := gp + Vector3.UP * 0.95
	var hips: Vector3 = c.skeleton.to_global(c.skeleton.get_bone_global_pose(c.skeleton.find_bone("pelvis")).origin)
	cen = Vector3(hips.x, maxf(hips.y, 0.35) + 0.25, hips.z)
	var fwd: Vector3 = (c.global_basis * Vector3(0, 0, -1)).normalized()
	var rgt: Vector3 = (c.global_basis * Vector3(1, 0, 0)).normalized()
	var d := 4.6
	var views := {"edesta": fwd, "sivulta": rgt, "takaa": -fwd, "34": (fwd - rgt * 0.8).normalized()}
	for vn: String in views:
		if not all and vn == "takaa" and nm != "kavely_a" and nm != "dance_b":
			continue
		cam.look_at_from_position(cen + views[vn] * d + Vector3.UP * 0.15, cen)
		await _wait(2)
		await _shot("%s_%s" % [nm, vn])


## Haaran lähikuva viistosti edestä ja sivulta (pussi ja reidet liikkeessä).
func _crotch(c: Node3D, nm: String) -> void:
	var sk: Skeleton3D = c.skeleton
	var hip: Vector3 = sk.to_global(sk.get_bone_global_pose(sk.find_bone("pelvis")).origin)
	var fwd: Vector3 = (c.global_basis * Vector3(0, 0, -1)).normalized()
	var rgt: Vector3 = (c.global_basis * Vector3(1, 0, 0)).normalized()
	var t := hip + Vector3.DOWN * 0.06 + fwd * 0.04
	cam.look_at_from_position(t + (fwd - rgt * 0.6).normalized() * 0.9 + Vector3.UP * 0.1, t)
	await _wait(2)
	await _shot("%s_haara34" % nm)
	cam.look_at_from_position(t + rgt * 0.9 + Vector3.UP * 0.05, t)
	await _wait(2)
	await _shot("%s_haarasivu" % nm)


func _closeups(c: Node3D) -> void:
	var sk: Skeleton3D = c.skeleton
	var bone := func(n: String) -> Vector3: return sk.to_global(sk.get_bone_global_pose(sk.find_bone(n)).origin)
	var fwd: Vector3 = (c.global_basis * Vector3(0, 0, -1)).normalized()
	var rgt: Vector3 = (c.global_basis * Vector3(1, 0, 0)).normalized()
	var hip: Vector3 = bone.call("pelvis")
	var head: Vector3 = bone.call("Head")
	var chest: Vector3 = bone.call("spine_03")
	var crotch := hip + Vector3.DOWN * 0.07 + fwd * 0.06
	var shots := [
		["lahi_pussi_edesta", crotch + fwd * 0.75 + Vector3.UP * 0.05, crotch],
		["lahi_pussi_sivulta", crotch + rgt * 0.75 + Vector3.UP * 0.03, crotch - fwd * 0.03],
		["lahi_pussi_34", crotch + (fwd - rgt).normalized() * 0.7 + Vector3.UP * 0.12, crotch],
		["lahi_pussi_alta", crotch + fwd * 0.55 + Vector3.DOWN * 0.45, crotch],
		["lahi_takanauha", hip - fwd * 0.85 + Vector3.UP * 0.02, hip + Vector3.DOWN * 0.04],
		["lahi_lantio_sivu", hip + (rgt - fwd * 0.4).normalized() * 0.8, hip + Vector3.DOWN * 0.03],
		["lahi_lakki_edesta", head + fwd * 0.6 + Vector3.UP * 0.12, head + Vector3.UP * 0.1],
		["lahi_lakki_sivulta", head + rgt * 0.6 + Vector3.UP * 0.1, head + Vector3.UP * 0.1],
		["lahi_lakki_34", head + (fwd + rgt).normalized() * 0.55 + Vector3.UP * 0.2, head + Vector3.UP * 0.08],
		["lahi_lakki_takaa", head - fwd * 0.6 + Vector3.UP * 0.12, head + Vector3.UP * 0.08],
		["lahi_lasit", head + fwd * 0.42 + Vector3.UP * 0.05 + rgt * 0.06, head + Vector3.UP * 0.06 + fwd * 0.08],
		["lahi_lasit_sivulta", head + (rgt * 0.9 + fwd * 0.2).normalized() * 0.4 + Vector3.UP * 0.06, head + Vector3.UP * 0.06],
		["lahi_liivi_rinta", chest + fwd * 0.9 + Vector3.UP * 0.05, chest + Vector3.DOWN * 0.05],
		["lahi_liivi_kainalo", chest + (rgt * 0.9 + fwd * 0.3).normalized() * 0.75, chest + rgt * 0.1],
		["lahi_liivi_selka", chest - fwd * 0.9, chest + Vector3.DOWN * 0.05],
	]
	for s: Array in shots:
		cam.look_at_from_position(s[1], s[2])
		await _wait(2)
		await _shot(s[0])


## Tankotanssin liikkeet samassa valossa: painallus rytmipalkin keskellä, kuva ja läpimenot liikkeen puolivälissä.
func _tanko() -> void:
	var g = TankoGame.new()
	g.pole_h = 2.6
	add_child(g)
	var pole := MeshInstance3D.new()
	pole.mesh = CylinderMesh.new()
	(pole.mesh as CylinderMesh).top_radius = 0.025
	(pole.mesh as CylinderMesh).bottom_radius = 0.025
	(pole.mesh as CylinderMesh).height = 2.6
	pole.position.y = 1.3
	add_child(pole)
	await _wait(30)
	var me: Node3D = g._me
	var gcam: Camera3D = g._cam
	await _shot("tanko_alku")
	var mv := 0
	var tw := 0
	var loppu := false
	while is_instance_valid(g) and tw < 4000:
		tw += 1
		await get_tree().process_frame
		if not is_instance_valid(g):
			break
		if g._phase == "final" and g._pt > 1.0 and not loppu:
			# Kumarrus liikkeiden jälkeen: kasvot yleisöön (pelin kamera on yleisön puolella, face).
			loppu = true
			var to_cam: Vector3 = gcam.global_position - me.global_position
			var nf: Vector3 = (me.global_basis * Vector3(0, 0, -1)).normalized()
			print("ASU tanko loppu: etusuunta · kameraan %.2f" % nf.dot(Vector3(to_cam.x, 0, to_cam.z).normalized()))
			if nf.dot(Vector3(to_cam.x, 0, to_cam.z).normalized()) < 0.5:
				print("TESTI VIKA tankotanssin loppuposeeraus ei ole yleisöön päin")
				viat += 1
			await _shot("tanko_loppu")
		if g._phase == "wait" and absf(g._mark - 0.5) < 0.03:
			g._press()
			mv += 1
			Nivelet._logged.clear()  # NIVEL_LOKI: rajaukset uudestaan joka liikkeessä (muuten vain ensimmäinen luuta kohti)
			print("ASU tanko liike %d alkaa" % mv)
			while is_instance_valid(g) and g._phase in ["move", "final"] and g._pt < 1.3:
				await get_tree().process_frame
			if not is_instance_valid(g):
				break
			_check(me, "tanko_liike%d" % mv)
			# Kiinteät kappaleet (tanko, lattia, setelit): hahmon paistettu verkko ei saa mennä niiden sisään (LÄPI-rivit).
			var nl := Asento.solids(me, self, 1.5)
			print("ASU tanko_liike%d kiinteät läpimenot %d" % [mv, nl])
			if mv == 6:
				var tc6: Vector3 = gcam.global_position - me.global_position
				var nf6: Vector3 = (me.global_basis * Vector3(0, 0, -1)).normalized()
				var dd: float = nf6.dot(Vector3(tc6.x, 0, tc6.z).normalized())
				print("ASU tanko liike 6: etusuunta · kameraan %.2f (theta %.3f, tavoite %.3f, kierto %.3f, pt %.2f)" % [dd, wrapf(g._theta, -PI, PI), wrapf(g._audience_theta(), -PI, PI), me.rotation.y, g._pt])
				if dd < 0.5:
					print("TESTI VIKA tankotanssin loppuposeeraus (liike 6) ei ole yleisöön päin")
					viat += 1
			await _shot("tanko_liike%d" % mv)
			if not pahin.is_empty():
				g.set_process(false)
				var keep := gcam.global_transform
				var p: Vector3 = pahin[1]
				gcam.look_at_from_position(p + (pahin[2] as Vector3) * 0.3 + Vector3.UP * 0.02, p)
				await _wait(2)
				await _shot("%s_pahin" % pahin[0])
				gcam.global_transform = keep
			# Lähikuvat lantiosta ja olkapäästä (peli seis hetken, kamera hahmon viereen).
			var sk: Skeleton3D = me.skeleton
			var hips: Vector3 = sk.to_global(sk.get_bone_global_pose(sk.find_bone("pelvis")).origin)
			var sh: Vector3 = sk.to_global(sk.get_bone_global_pose(sk.find_bone("clavicle_r")).origin)
			var fwd: Vector3 = (me.global_basis * Vector3(0, 0, -1)).normalized()
			var rgt: Vector3 = (me.global_basis * Vector3(1, 0, 0)).normalized()
			g.set_process(false)
			var tc := hips + Vector3.DOWN * 0.06
			gcam.look_at_from_position(tc + (fwd * 0.8 + rgt).normalized() * 1.0 + Vector3.UP * 0.1, tc)
			await _wait(2)
			await _shot("tanko_liike%d_lahi" % mv)
			gcam.look_at_from_position(tc + (fwd - rgt * 0.7).normalized() * 0.9 + Vector3.DOWN * 0.15, tc)
			await _wait(2)
			await _shot("tanko_liike%d_haara" % mv)
			gcam.look_at_from_position(sh + (fwd * 0.7 - rgt).normalized() * 0.7 + Vector3.UP * 0.1, sh)
			await _wait(2)
			await _shot("tanko_liike%d_olka" % mv)
			# Ote tangosta: sormien ja kämmenen rako pintaan (V-440) ja lähikuvat käsistä kahdelta puolelta.
			for lr: String in ["_r", "_l"]:
				var avain := "tanko_ote%s_%d" % [lr, roundi(TankoGame.POLE_R * 10000.0)]
				if not me.has_grip(lr):
					continue
				var kasi: Vector3 = sk.to_global(sk.get_bone_global_pose(sk.find_bone("hand" + lr)).origin)
				var tangolla := Vector3(0, kasi.y, 0)  # tanko on pelin origossa
				print("ASU tanko_liike%d ote%s: ranne tangon akselista %.0f mm, raot %s" % [mv, lr, kasi.distance_to(tangolla) * 1000.0,
					Ote.gaps(me, lr, me.get_meta(avain))])
				for s: float in [1.0, -1.0]:
					gcam.look_at_from_position(tangolla + (rgt * s + fwd * 0.5).normalized() * 0.45 + Vector3.UP * 0.08, tangolla)
					await _wait(2)
					await _shot("tanko_liike%d_kasi%s_%s" % [mv, lr, "oik" if s > 0.0 else "vas"])
			gcam.look_at_from_position(tc + (-fwd + rgt * 0.5).normalized() * 1.6 + Vector3.UP * 0.3, tc + Vector3.UP * 0.3)
			await _wait(2)
			await _shot("tanko_liike%d_takaa" % mv)
			# Koko hahmo edestä, sivulta (oikea) ja ylhäältä: polvien ja kyynärpäiden taivutustasot ja suunta yleisöön
			# (V-349). Ylhäältä kuvan yläreuna on hahmon etusuunta.
			var mid := (hips + sh) * 0.5
			gcam.look_at_from_position(mid + fwd * 2.4, mid)
			await _wait(2)
			await _shot("tanko_liike%d_edesta" % mv)
			gcam.look_at_from_position(mid + rgt * 2.4, mid)
			await _wait(2)
			await _shot("tanko_liike%d_sivulta" % mv)
			gcam.look_at_from_position(mid + Vector3.UP * 2.6, mid, fwd)
			await _wait(2)
			await _shot("tanko_liike%d_ylhaalta" % mv)
			g.set_process(true)
	print("ASU tanko: liikkeitä %d" % mv)
	if mv < 6:
		print("TESTI VIKA tankotanssin liikkeet jäivät kesken (%d)" % mv)
		viat += 1
