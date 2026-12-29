extends Node
## Mökin rannan pumppu pihalla (mokki.gd _build_pump, pumpun_malli): kehikko näkyvän maan pinnassa, imuletku järvessä ja maan päällä, täyttöletku
## maata pitkin paljun laidan yli, ja käynti: tärinä, savu ja vesi letkun päästä. Kuvat sammuneena ja käydessä.
## Ajo: aja.sh scene pumppu_piha

const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Malli := preload("res://scripts/pumppu_malli.gd")
const Palju := preload("res://scripts/palju.gd")

var main
var shot_dir := ""
var vikoja := 0
var _cam: Camera3D


func _ok(ehto: bool, t: String) -> void:
	print(("PUMPPU OK " if ehto else "TESTI VIKA pumppu: ") + t)
	vikoja += 0 if ehto else 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String, mista: Vector3, minne: Vector3, fov := 45.0) -> void:
	var m: Node3D = main.mokki
	_cam.fov = fov
	_cam.look_at_from_position(m.to_global(mista), m.to_global(minne))
	await _frames(3)
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png") if shot_dir != "" else "user://%s.png" % nimi)


## Letkun verkon kärkien pienin ja suurin korkeus maasta (vain pisteet, joissa on maata ja jotka kelpaavat ehtoon).
func _maasta(m: Node3D, mi: MeshInstance3D, ehto: Callable) -> Array:
	var pienin := INF
	var solut := {}  # ruudun (0,25 m) alin kärki: kuinka paljon letku irtoaa maasta
	for v: Vector3 in mi.mesh.get_faces():
		var p: Vector3 = mi.transform * v
		if m.water_at(p.x, p.z) >= 0 or not ehto.call(p):
			continue
		var d: float = p.y - m.pinta_h(p.x, p.z)
		pienin = minf(pienin, d)
		var k := Vector2i(floori(p.x / 0.25), floori(p.z / 0.25))
		solut[k] = minf(solut.get(k, INF), d)
	return [pienin, solut.values().max() if not solut.is_empty() else INF]


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m: Node3D = main.mokki
	m.ensure_built()
	main._ensure_mopo_trip()
	main.clock_min = 13.0 * 60.0
	main.walker_out.global_position = m.gpos(Mokki.pump_local() + Vector3(-1.5, 0.3, -2.5))
	await _frames(20)
	for dz in range(-6, 5):
		var s := "PINTA dz %+d:" % dz
		for dx: float in [-1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5, 2.0]:
			var k := Mokki.pump_local() + Vector3(dx, 0, dz)
			s += " %.2f" % m.pinta_h(k.x, k.z)
		print(s)
	_ok(not (m._pumpun_osat as Dictionary).is_empty() and m._hose.mesh != null, "malli ja letkut rakentuivat pelin käynnistyessä")
	m.pumpun_malli()
	_cam = Camera3D.new()
	_cam.near = 0.03
	add_child(_cam)
	_cam.current = true
	var pumppu: Node3D = m.pumppu
	var t: Transform3D = pumppu.transform
	# Kehikon jalakset maassa: neljä kulmaa ja sivujen keskikohdat.
	var raot := []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.75, 0.0, 0.75]:
			var p: Vector3 = t * Vector3(sx * Malli.KEHIKKO.x, 0, sz * Malli.KEHIKKO.z)
			raot.append(p.y - m.pinta_h(p.x, p.z))
	_ok(raot.min() > -0.015 and raot.max() < 0.015, "kehikko maassa: raot %.3f..%.3f m, kallistus %.1f°" % [raot.min(), raot.max(), rad_to_deg(t.basis.y.angle_to(Vector3.UP))])
	var imu: MeshInstance3D = m.get_node("Imuletku")
	var letku: MeshInstance3D = m._hose
	# Sama näkyvistä kolmioista: hiekan pinta voi olla muualla kuin laskettu maa.
	var pinnat := []
	for nimi: String in ["Hiekka", "Kivihiekka"]:
		var hm := main.find_child(nimi, true, false) as MeshInstance3D
		_ok(hm != null, "pinta %s löytyy" % nimi)
		if hm != null:
			pinnat.append([m.global_transform.affine_inverse() * hm.global_transform, hm.mesh.get_faces()])
	var uppoaa := 0.0
	var ilmassa := 0.0
	var mitattu := 0
	var kohdat := []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
			kohdat.append(t * Vector3(sx * Malli.KEHIKKO.x, 0, sz * Malli.KEHIKKO.z))
	for mi: MeshInstance3D in [imu, letku]:
		var alin := {}
		for v: Vector3 in mi.mesh.get_faces():
			if Vector2(v.x - t.origin.x, v.z - t.origin.z).length() > 0.85 and Vector2(v.x - t.origin.x, v.z - t.origin.z).length() < 6.0:
				var k := Vector2i(floori(v.x / 0.2), floori(v.z / 0.2))
				if not alin.has(k) or (alin[k] as Vector3).y > v.y:
					alin[k] = v
		kohdat.append_array(alin.values())
	for p: Vector3 in kohdat:
		var y := -INF
		for q3: Array in pinnat:
			var f: PackedVector3Array = q3[1]
			for i2 in range(0, f.size(), 3):
				var a2: Vector3 = q3[0] * f[i2]
				if absf(a2.x - p.x) > 1.5 or absf(a2.z - p.z) > 1.5:
					continue
				var osu: Variant = Geometry3D.ray_intersects_triangle(p + Vector3(0, 2, 0), Vector3.DOWN, a2, q3[0] * f[i2 + 1], q3[0] * f[i2 + 2])
				if osu != null:
					y = maxf(y, (osu as Vector3).y)
		if y > -INF:
			mitattu += 1
			uppoaa = maxf(uppoaa, y - p.y)
			ilmassa = maxf(ilmassa, p.y - y)
	_ok(mitattu >= 10 and uppoaa < 0.02 and ilmassa < 0.05, "näkyvällä hiekalla: uppoaa enintään %.3f, irti %.3f m (%d kohtaa)" % [uppoaa, ilmassa, mitattu])
	var q := _maasta(m, imu, func(p: Vector3) -> bool: return p.z > t.origin.z + 0.75 and m.pinta_h(p.x, p.z) > -6.3)
	_ok(q[0] > -0.03 and q[1] < 0.05, "imuletku maata pitkin: alin %.3f, irti enintään %.3f m" % q)
	var a := imu.mesh.get_aabb()
	var i: int = m.water_at(t.origin.x + 0.9, a.end.z - 0.1)
	_ok(i >= 0 and a.position.y < m.water_level(i) - 0.35, "siivilä vedessä (%.2f m pinnan alla)" % ((m.water_level(i) - a.position.y) if i >= 0 else -1.0))
	var c: Vector3 = (m.palju.get_parent() as Node3D).position
	var ulkona := func(p: Vector3) -> bool: return Vector2(p.x - c.x, p.z - c.z).length() > 1.35 and p.distance_to(t.origin) > 0.95
	q = _maasta(m, letku, ulkona)
	_ok(q[0] > -0.03 and q[1] < 0.05, "täyttöletku maata pitkin: alin %.3f, irti enintään %.3f m" % q)
	var lapi := 0  # letku ei mene paljun laudoista läpi
	for v: Vector3 in letku.mesh.get_faces():
		var p: Vector3 = letku.transform * v - c
		var r := Vector2(p.x, p.z).length()
		lapi += 1 if p.y < Palju.REUNA_Y - 0.01 and r > Palju.SISA + 0.005 and r < Palju.ULKO - 0.005 else 0
	_ok(lapi == 0, "täyttöletku ei mene paljun seinän läpi (%d kärkeä)" % lapi)
	var paa: Vector3 = (m._suihku as Node3D).position - c
	_ok(Vector2(paa.x, paa.z).length() < Palju.SISA - 0.05 and paa.y < Palju.REUNA_Y and paa.y > Palju.VESI_YLA - 0.05, "letkun pää paljun sisällä reunan alla (r %.2f, y %.2f)" % [Vector2(paa.x, paa.z).length(), paa.y])
	# Pakoputki, suuttimet ja muut paikat: reitti ei kulje esineiden läpi (törmäyskappaleet 3 cm maan yllä).
	var osumat := {}
	var tila: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var pq := PhysicsPointQueryParameters3D.new()
	for v: Vector3 in letku.mesh.get_faces():
		var p: Vector3 = letku.transform * v
		if ulkona.call(p):
			pq.position = m.to_global(p + Vector3(0, 0.05, 0))
			for h in tila.intersect_point(pq, 4):
				if not (h.collider as Node).name.contains("round") and not (h.collider as Node) is CharacterBody3D:
					osumat[str((h.collider as Node).get_path()).get_slice("/", 3) + "/" + (h.collider as Node).name] = p
	_ok(osumat.is_empty(), "letkun reitillä ei ole esineitä %s" % osumat)
	# Kivipelin katsoja ja pelaaja mahtuvat paikoilleen (kivet_game.gd).
	for q2: Array in [["kivipelin katsoja", Mokki.KIVI_PELI_LOCAL + Vector3(1.95, 0, 1.25)], ["kivipelin pelaaja", Mokki.KIVI_PELI_LOCAL]]:
		var lahin := INF
		for v: Vector3 in Array(letku.mesh.get_faces()) + Array(imu.mesh.get_faces()):
			lahin = minf(lahin, Vector2(v.x - q2[1].x, v.z - q2[1].z).length())
		var e := Vector2(t.origin.x - q2[1].x, t.origin.z - q2[1].z).length() - 0.30
		_ok(minf(lahin, e) > 0.45, "%s: letku %.2f m, pumppu %.2f m" % [q2[0], lahin, e])
	m.palju_dirt = 0.0
	m.palju_level = 0.35
	m.set_hose(true)
	var o := t.origin
	await _kuva("1_sammunut", o + Vector3(-1.2, 0.95, -1.5), o + Vector3(-0.05, 0.18, 0.1))
	await _kuva("2_ranta", o + Vector3(-1.6, 1.9, -2.4), o + Vector3(0.6, 0.0, 1.9), 60.0)
	# Käynti.
	m.set_pump(true)
	await _frames(40)
	_ok((m._pumpun_osat.savu as CPUParticles3D).emitting and m._suihku.visible, "käydessä savu ja vesi")
	var siirto := 0.0
	for k in 20:
		await get_tree().process_frame
		siirto = maxf(siirto, (m._pumpun_osat.runko as Node3D).position.length())
	_ok(siirto > 0.0003 and siirto < 0.003, "moottori tärisee (%.2f mm)" % (siirto * 1000.0))
	await _kuva("3_kay", o + Vector3(1.35, 0.75, -0.9), o + Vector3(0.08, 0.22, 0.0))
	await _kuva("4_silmista", o + Vector3(-1.0, 1.65, -1.6), o + Vector3(0, 0.15, 0.2), 70.0)
	await _kuva("5_letku_pihalla", c + Vector3(3.6, 1.9, 6.5), c + Vector3(0.6, 0.1, 2.0), 60.0)
	await _kuva("6_palju", c + Vector3(1.2, 1.75, 2.3), c + Vector3(-0.05, 0.75, 0.75))
	await _kuva("7_vesi", c + Vector3(0.75, 1.7, -0.55), c + Vector3(-0.08, 0.6, 0.80), 50.0)
	m.set_pump(false)
	await _frames(60)
	_ok(not (m._pumpun_osat.savu as CPUParticles3D).emitting and not m._suihku.visible and (m._pumpun_osat.runko as Node3D).position.length() < 0.00001, "sammunut on paikallaan")
	print("TESTI %s pumppu_piha: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])
