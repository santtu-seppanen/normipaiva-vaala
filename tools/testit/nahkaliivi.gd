extends Node3D
## Avonainen nahkaliivi (look.vest_open, amatoori_asu.gd liivi): pelaajan nahkaliiviasu ja Pentti. Kuvat joka suunnasta ja
## liikkeissä sekä läpimenot (iho, raaja ja housujen vyötärö liivin läpi) numeroina: yli 3 mm = TESTI VIKA. Ajo:
##   tools/testit/aja.sh tscn tools/testit/nahkaliivi.tscn
const Looks := preload("res://scripts/looks.gd")
const AmatooriAsu := preload("res://scripts/amatoori_asu.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

const RAJA_MM := 3.0
# Syvät kumarrukset ja koukistettu käsivarsi: reisi painuu vatsaa ja hauis rintaa vasten jo ilman liiviä (V-593). Raja on mitattu arvo +2 mm.
const TUNNETUT := {"Sprint": 24.5, "Crouch_Idle": 25.0, "Sitting_Idle": 8.5, "Punch_Cross": 14.5}
const ASENNOT := [["Idle", 0.4], ["Walk", 0.2], ["Walk", 0.7], ["Jog_Fwd", 0.15], ["Jog_Fwd", 0.45], ["Sprint", 0.2], ["Idle_Talking", 1.0], ["Interact", 0.5],
	["Sitting_Idle", 0.5], ["Driving", 0.3], ["Crouch_Idle", 0.5], ["Dance", 0.6], ["Punch_Cross", 0.4]]

var cam: Camera3D
var sun: DirectionalLight3D


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://nahkaliivi"
	DirAccess.make_dir_recursive_absolute(out)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var taivas := Sky.new()  # taivas: kulta heijastaa jotain, kuten pelissä
	taivas.sky_material = ProceduralSkyMaterial.new()
	env.environment.sky = taivas
	env.environment.background_mode = Environment.BG_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var vikoja := 0
	var hahmot: Array = []
	for l: Array in [["pelaaja", Looks.player("nahkaliivi")], ["pentti", Looks.PENTTI], ["pelaaja toisen kerran", Looks.player("nahkaliivi")]]:
		var t := Time.get_ticks_usec()
		var c := Looks.make(self, l[1])
		print("LIIVI %s: rakennus %.0f ms, runko %s" % [l[0], (Time.get_ticks_usec() - t) / 1000.0, c.get("_mpfb_kind")])
		var liivi := c.skeleton.get_node_or_null("Nahkaliivi") as MeshInstance3D
		var paita := false
		for mi in c.skeleton.get_children():
			paita = paita or (mi is MeshInstance3D and mi.visible and String(mi.name).begins_with("Shirt_"))
		if liivi == null or paita:
			vikoja += 1
			print("TESTI VIKA %s: liivi %s, paita näkyvissä %s" % [l[0], liivi != null, paita])
		if hahmot.size() < 2:
			c.position = Vector3(-0.5 + hahmot.size() * 1.0, 0, 0)
			hahmot.append([l[0], c])
		else:
			c.free()
	for a: Array in ASENNOT:
		for h: Array in hahmot:
			var c: Node3D = h[1]
			c.set_process(false)
			if not c.anim.has_animation(a[0]):
				print("LIIVI ei animaatiota %s" % a[0])
				continue
			c.play(a[0], 0.0)
			c.anim.seek(a[1], true)
			c.skeleton.force_update_all_bone_transforms()
			var r: Dictionary = AmatooriAsu.lapimenot(c)
			print("LIIVI %s %s %.2f: iho %d (%.1f mm), raaja %d (%.1f mm)" % [h[0], a[0], a[1], r.iho, r.iho_mm, r.raaja, r.raaja_mm])
			var housut := _housut_lapi(c)
			if housut > 1.0:
				vikoja += 1
				print("TESTI VIKA %s %s %.2f: housujen vyötärö %.1f mm liivin läpi" % [h[0], a[0], a[1], housut])
			if maxf(r.iho_mm, r.raaja_mm) > float(TUNNETUT.get(a[0], RAJA_MM)):
				vikoja += 1
				print("TESTI VIKA %s %s %.2f: %s" % [h[0], a[0], a[1], str(r.missa).left(400)])
		var nimi := "%s_%02d" % [String(a[0]).to_lower(), int(float(a[1]) * 10.0)]
		await _kuva(out, "liike_" + nimi, 25.0, 3.4, 1.0, 36.0)
	for h: Array in hahmot:
		h[1].play("Idle", 0.0)
		h[1].anim.seek(0.4, true)
	for k in [["edesta", 0.0], ["viistosta", 45.0], ["sivulta", 90.0], ["takaa", 180.0]]:
		await _kuva(out, "seisoo_" + String(k[0]), k[1], 3.6, 0.95, 36.0)
		for i in 2:
			await _kuva(out, "lahi_%s_%s" % [hahmot[i][0], k[0]], k[1], 1.25, 1.22, 36.0, (hahmot[i][1] as Node3D).position)
	# Yksityiskohdat: napit, tasku, kaarroke, selän merkki ja reunan punos (paikka hahmon avaruudessa, suunta, etäisyys).
	var p0 := (hahmot[1][1] as Node3D).position
	for k: Array in [["napit", Vector3(-0.09, 1.2, -0.13), Vector3(-0.35, 0.1, -1), 0.42], ["nappi", Vector3(-0.085, 1.24, -0.14), Vector3(-0.3, 0.2, -1), 0.13],
			["tasku", Vector3(-0.15, 1.11, -0.09), Vector3(-1, 0.1, -0.75), 0.32], ["kaarroke", Vector3(-0.1, 1.4, -0.1), Vector3(-0.4, 0.15, -1), 0.34],
			["selka", Vector3(0, 1.25, 0.12), Vector3(0, 0.05, 1), 0.75], ["selkamerkki", Vector3(0, 1.2, 0.12), Vector3(0.25, 0.1, 1), 0.36], ["selkakaarroke", Vector3(0.05, 1.4, 0.1), Vector3(0.2, 0.3, 1), 0.36],
			["helma", Vector3(-0.1, 1.05, 0.1), Vector3(-0.6, 0.25, 1), 0.4]]:
		cam.fov = 40.0
		cam.look_at_from_position(p0 + (k[1] as Vector3) + (k[2] as Vector3).normalized() * float(k[3]), p0 + (k[1] as Vector3))
		_valo()
		for i in 3:
			await get_tree().process_frame
		await Ruutu.kuva(self, out.path_join("yks_%s.png" % k[0]))
	print("NAHKALIIVI vikoja: %d" % vikoja)
	get_tree().quit()


## Kuinka paljon housujen vyötärö tulee liivin ulkopinnan läpi (mm, nykyinen asento): housujen pisteet lähimmän liivin pisteen
## tasoon verrattuna. Aivan helman reunassa (alle 6 mm) ei mitata.
func _housut_lapi(c: Node3D) -> float:
	var liivi := c.skeleton.get_node("Nahkaliivi") as MeshInstance3D
	var housut: MeshInstance3D = null
	for mi in c.skeleton.get_children():
		if mi is MeshInstance3D and mi.visible and String(mi.name).begins_with("Pants_"):
			housut = mi
	if housut == null:
		return 0.0
	var la := liivi.mesh.surface_get_arrays(0)
	var ha := housut.mesh.surface_get_arrays(0)
	var lp := _luilla(liivi, la, c.skeleton, false)
	var ln := _luilla(liivi, la, c.skeleton, true)
	var hp := _luilla(housut, ha, c.skeleton, false)
	var lepo: PackedVector3Array = la[Mesh.ARRAY_VERTEX]
	var reuna: PackedVector2Array = la[Mesh.ARRAY_TEX_UV2]
	var ulko: int = liivi.mesh.get_meta("ulko")
	var alin := INF
	for i in ulko:
		alin = minf(alin, lepo[i].y)
	var ehdokkaat: Array[int] = []
	for i in ulko:
		if lepo[i].y < alin + 0.09:
			ehdokkaat.append(i)
	var pahin := 0.0
	var hl: PackedVector3Array = ha[Mesh.ARRAY_VERTEX]
	for i in hl.size():
		if hl[i].y < alin:
			continue
		var paras := 0.0004  # (2 cm)²
		var o := -1
		for e in ehdokkaat:
			var d := lp[e].distance_squared_to(hp[i])
			if d < paras:
				paras = d
				o = e
		if o >= 0 and reuna[o].x > 0.006:
			pahin = maxf(pahin, (hp[i] - lp[o]).dot(ln[o].normalized()) * 1000.0)
	return pahin


## Verkon pisteet (tai normaalit) luurangon nykyisessä asennossa.
func _luilla(mi: MeshInstance3D, a: Array, sk: Skeleton3D, normaalit: bool) -> PackedVector3Array:
	var p: PackedVector3Array = a[Mesh.ARRAY_NORMAL if normaalit else Mesh.ARRAY_VERTEX]
	var luut: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var painot: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var m: Array[Transform3D] = []
	for b in mi.skin.get_bind_count():
		var nimi := mi.skin.get_bind_name(b)
		var idx := sk.find_bone(nimi) if nimi != &"" else mi.skin.get_bind_bone(b)
		m.append(sk.get_bone_global_pose(idx) * mi.skin.get_bind_pose(b))
	var k := luut.size() / p.size()
	var ulos := PackedVector3Array()
	ulos.resize(p.size())
	for i in p.size():
		var v := Vector3.ZERO
		for h in k:
			var w := painot[i * k + h]
			if w > 0.0:
				v += (m[luut[i * k + h]].basis * p[i] if normaalit else m[luut[i * k + h]] * p[i]) * w
		ulos[i] = v
	return ulos


## Aurinko kameran takaa vasemmalta ylhäältä: kuvattava puoli on aina valossa.
func _valo() -> void:
	sun.global_rotation = Vector3(deg_to_rad(-38), cam.global_rotation.y - deg_to_rad(35), 0)


## Kulma 0 = edestä (hahmon kasvot -Z).
func _kuva(out: String, nimi: String, kulma: float, etaisyys: float, y: float, fov: float, kohde := Vector3.ZERO) -> void:
	var d := Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(kulma))
	cam.fov = fov
	cam.look_at_from_position(kohde + d * etaisyys + Vector3(0, y + 0.12, 0), kohde + Vector3(0, y, 0))
	_valo()
	for i in 3:
		await get_tree().process_frame
	await Ruutu.kuva(self, out.path_join(nimi + ".png"))
