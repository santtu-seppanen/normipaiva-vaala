extends SceneTree
## Maan alle piirretyt esineet: käy läpi näkyvät MeshInstance3D- ja MultiMesh-esineet ja metsien puut ja vertaa niitä
## maaston korkeuteen esineen kohdalla (fysiikkasäde maastokerrokseen Terrain.COLLISION_LAYER, varuskunnassa sen h).
## Kartat: ladattu peli (Paapeli, Kaisua ja Vaala), Neittävä, Kajaani ja Hoikankankaan varuskunta.
## Tuloste (MA-rivit):
##   ALI   esine kokonaan maan alla (yläreuna alempana kuin maa sen keskellä ja rajauslaatikon kulmissa),
##   OSIN  pieni esine yli 60 % maan alla (keskikohdan maasta), PUUT metsien tyvet yli 0,5 m maan alla tai ilmassa.
## Yhdistetyt meshit (build.gd ja station_build.gd Batch, meta "osat") tarkistetaan osittain.
## Ohitetaan yli 60 m:n verkot (maasto, vesi, tiet: kulmien maa ei kerro niistä mitään) ja hahmot (character.gd,
## on_foot.gd: paikka asetetaan pelin aikana, ja Kajaanin kävelijät ovat ennen kaupunkiin tuloa origossa).
## Ajo (tallennus, jossa näytös 2, esim. läpipeluun lp12): HOME=<koti> godot --path . --script tools/testit/maan_alla.gd
var main: Node
var _space: PhysicsDirectSpaceState3D
var _q := PhysicsRayQueryParameters3D.new()
var _hroot: Node3D = null  # kartta ilman maastokappaletta: korkeus sen h(x, z):sta
var koko := 0
var mm_n := 0
var ali: Array = []  # [syvyys, polku, kuvaus]
var osin: Array = []  # [osuus, polku, kuvaus]
var yhteensa := 0
const MAX_KOKO := 60.0
const SAARI_MAX := 400000
var ohitettu := 0
const OHITA := ["character.gd", "on_foot.gd"]


func _initialize() -> void:
	(load("res://scripts/build.gd") as GDScript).Batch.osat = true
	(load("res://scripts/station_build.gd") as GDScript).Batch.osat = true
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	_aja.call_deferred()


func _f(n := 1) -> void:
	for i in n:
		await process_frame


func _odota(ehto: Callable, sek: float) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sek * 1000.0:
		if ehto.call():
			return true
		await process_frame
	return false


func _maa(x: float, z: float, y: float) -> float:
	if _hroot != null:
		var l := _hroot.to_local(Vector3(x, y, z))
		return _hroot.to_global(Vector3(l.x, _hroot.h(l.x, l.z), l.z)).y
	_q.from = Vector3(x, y + 400.0, z)
	_q.to = Vector3(x, y - 400.0, z)
	var hit := _space.intersect_ray(_q)
	return (hit["position"] as Vector3).y if not hit.is_empty() else NAN


func _skripti(n: Node) -> String:
	return (n.get_script().resource_path as String).get_file() if n.get_script() != null else ""


func _polku(n: Node) -> String:
	var a: PackedStringArray = []
	var k := n
	while k != null and k != main:
		var nm := String(k.name)
		if nm.begins_with("@") and k.get_script():
			nm = _skripti(k).get_basename()
		a.insert(0, nm)
		k = k.get_parent()
	return "/".join(a)


## Kartta = main:n tai mopo_trip:n lapsi, jonka alla solmu on (paikat raportissa sen kehyksessä).
func _kartta(n: Node) -> Node3D:
	var k := n
	while k.get_parent() != null and k.get_parent() != main and _skripti(k.get_parent()) != "mopo_trip.gd":
		k = k.get_parent()
	return k as Node3D


func _vari(mi: MeshInstance3D) -> String:
	var m: Material = mi.material_override if mi.material_override != null else mi.get_active_material(0)
	if m is StandardMaterial3D:
		return "#" + (m as StandardMaterial3D).albedo_color.to_html(false)
	return "(%s)" % (m.get_class() if m != null else "-")


func _tutki(n: Node) -> void:
	if n is Node3D and not (n as Node3D).visible:
		return
	var sk := _skripti(n)
	if sk in OHITA:
		return
	if n.name == "Tervakanava":
		# Kaivanto on tarkoituksella törmäyskerroksen alla: maa on kaivannon kohdalla reunan tasossa ja maastoverkosta
		# puuttuu seinien välinen alue (kajaani.gd _dig_canal, _canal_patch; V-244). Tarkistetaan kuvista.
		print("MA OHI Tervakanava (kaivanto, maastoverkossa aukko)")
		return
	if sk == "forest.gd":
		_puut(n)
		return
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		_esine(n as MeshInstance3D)
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
		_monta(n as MultiMeshInstance3D)
	for c in n.get_children():
		_tutki(c)


func _esine(mi: MeshInstance3D) -> void:
	var nimi: String = mi.mesh.resource_name if mi.mesh.resource_name != "" else mi.mesh.get_class()
	if mi.mesh.has_meta("osat"):
		# Yhdistetty mesh (build.gd / station_build.gd Batch): jokainen osa erikseen.
		var osat: Array = mi.mesh.get_meta("osat")
		for i in osat.size():
			_laatikko(mi, mi.global_transform * (osat[i] as AABB), "%s osa %d/%d" % [nimi, i, osat.size()])
		return
	var bb: AABB = mi.global_transform * mi.get_aabb()
	if maxf(bb.size.x, bb.size.z) > MAX_KOKO or bb.size.y >= 6.0:
		# Iso tai korkea mesh ilman osatietoja (SurfaceToolilla koottu lohko, tie, välimuistista ladattu): yhtenäiset
		# kappaleet erikseen. Maasto ja vesi ohitetaan varjostimen mukaan.
		var m: Material = mi.material_override if mi.material_override != null else mi.get_active_material(0)
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			var sp: String = (m as ShaderMaterial).shader.resource_path
			if "ground" in sp or "water" in sp or "terrain" in sp:
				ohitettu += 1
				return
		var saaret := _saaret(mi.mesh)
		if saaret.is_empty():
			ohitettu += 1
			print("MA OHI liian iso: %s %s" % [_polku(mi), bb.size.snapped(Vector3.ONE)])
			return
		for i in saaret.size():
			_laatikko(mi, mi.global_transform * (saaret[i] as AABB), "%s kappale %d/%d" % [nimi, i, saaret.size()])
		return
	_laatikko(mi, bb, nimi)


## Meshin yhtenäiset kappaleet (kolmiot, joilla on yhteinen kärki samassa paikassa) rajauslaatikkoina. Tyhjä, jos
## kärkiä on yli SAARI_MAX (tarkistus olisi hidas).
func _saaret(mesh: Mesh) -> Array[AABB]:
	var out: Array[AABB] = []
	var nverts := 0
	for si in mesh.get_surface_count():
		nverts += (mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if nverts > SAARI_MAX:
		return out
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		# Sama paikka = sama kärki (generate_normals ilman indeksiä kahdentaa kärjet).
		var id := PackedInt32Array()
		id.resize(v.size())
		var paikat := {}
		for i in v.size():
			var k := Vector3i(roundi(v[i].x * 1000.0), roundi(v[i].y * 1000.0), roundi(v[i].z * 1000.0))
			if not paikat.has(k):
				paikat[k] = paikat.size()
			id[i] = paikat[k]
		var vanhempi := PackedInt32Array()
		vanhempi.resize(paikat.size())
		for i in vanhempi.size():
			vanhempi[i] = i
		var tri := ind.size() if not ind.is_empty() else v.size()
		for t in range(0, tri - 2, 3):
			var a := id[ind[t] if not ind.is_empty() else t]
			for j in [1, 2]:
				var b := id[ind[t + j] if not ind.is_empty() else t + j]
				var ra := _juuri(vanhempi, a)
				var rb := _juuri(vanhempi, b)
				if ra != rb:
					vanhempi[ra] = rb
		var laatikot := {}
		for i in v.size():
			var r := _juuri(vanhempi, id[i])
			if laatikot.has(r):
				laatikot[r] = (laatikot[r] as AABB).expand(v[i])
			else:
				laatikot[r] = AABB(v[i], Vector3.ZERO)
		for r in laatikot:
			out.append(laatikot[r])
	return out


func _juuri(vanhempi: PackedInt32Array, i: int) -> int:
	while vanhempi[i] != i:
		vanhempi[i] = vanhempi[vanhempi[i]]
		i = vanhempi[i]
	return i


func _laatikko(mi: MeshInstance3D, b: AABB, nimi: String) -> void:
	if maxf(b.size.x, b.size.z) > MAX_KOKO:
		return
	koko += 1
	var c := b.get_center()
	var g := [_maa(c.x, c.z, b.end.y)]
	for sx in [0.0, 1.0]:
		for sz in [0.0, 1.0]:
			g.append(_maa(b.position.x + b.size.x * sx, b.position.z + b.size.z * sz, b.end.y))
	var gmin := INF
	for v in g:
		if is_nan(v):
			return
		gmin = minf(gmin, v)
	var paikka := _kartta(mi).to_local(c).snapped(Vector3.ONE * 0.1)
	if b.end.y < gmin - 0.03:
		ali.append([gmin - b.end.y, _polku(mi), "%s %s paikka %s koko %s yläreuna %.2f maa %.2f" % [_vari(mi), nimi, paikka,
			b.size.snapped(Vector3.ONE * 0.01), b.end.y, gmin]])
	elif b.size.y > 0.05 and b.size.y < 6.0 and maxf(b.size.x, b.size.z) < 8.0:
		var f: float = (g[0] - b.position.y) / b.size.y
		if f > 0.6:
			osin.append([f, _polku(mi), "%s %s paikka %s koko %s pohja %.2f yläreuna %.2f maa %.2f (%.0f %% maan alla)" % [_vari(mi),
				nimi, paikka, b.size.snapped(Vector3.ONE * 0.01), b.position.y, b.end.y, g[0], f * 100.0]])


## MultiMesh-instanssit (forest.gd ohitetaan yllä: sen instanssit ovat identiteettejä, paikka tulee varjostimesta).
func _monta(mmi: MultiMeshInstance3D) -> void:
	var mm := mmi.multimesh
	var ma: AABB = mm.mesh.get_aabb()
	var lkm := 0
	var esim := ""
	var syv := 0.0
	var nakyvat := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
	for i in nakyvat:
		var b: AABB = mmi.global_transform * mm.get_instance_transform(i) * ma
		if b.size.y < 0.001:
			continue  # piilotettu nollaskaalalla
		mm_n += 1
		var c := b.get_center()
		var gy: float = _maa(c.x, c.z, b.end.y)
		if not is_nan(gy) and b.end.y < gy - 0.03:
			lkm += 1
			if gy - b.end.y > syv:
				syv = gy - b.end.y
				esim = "%s yläreuna %.2f maa %.2f" % [_kartta(mmi).to_local(c).snapped(Vector3.ONE * 0.1), b.end.y, gy]
	if lkm > 0:
		ali.append([syv, _polku(mmi), "MultiMesh %s: %d / %d instanssia maan alla, syvin %s" % [mm.mesh.resource_name, lkm, nakyvat, esim]])


## Metsän puut (forest.gd data_a: x, y = tyvi, z, pituus solmun kehyksessä; raivatut puut pituus 0).
func _puut(f: Node3D) -> void:
	var a: PackedFloat32Array = f.data_a
	var alla := 0
	var ilmassa := 0
	var esim_a := ""
	var esim_i := ""
	var syv := 0.0
	var kork := 0.0
	var n := 0
	for i in a.size() / 4:
		if a[i * 4 + 3] <= 0.0:
			continue
		n += 1
		var p := f.to_global(Vector3(a[i * 4], a[i * 4 + 1], a[i * 4 + 2]))
		var g := _maa(p.x, p.z, p.y)
		if is_nan(g):
			continue
		var lp := _kartta(f).to_local(p).snapped(Vector3.ONE * 0.1)
		if p.y < g - 0.5:
			alla += 1
			if g - p.y > syv:
				syv = g - p.y
				esim_a = "%s pituus %.1f" % [lp, a[i * 4 + 3]]
		elif p.y > g + 0.5:
			ilmassa += 1
			if p.y - g > kork:
				kork = p.y - g
				esim_i = "%s" % lp
	print("MA PUUT %s: %d puuta; tyvi yli 0,5 m maan alla %d (syvin %.2f m, %s), ilmassa %d (korkein %.2f m, %s)" % [_polku(f), n, alla,
		syv, esim_a, ilmassa, kork, esim_i])


func _raportti(nimi: String) -> void:
	ali.sort_custom(func(a, b): return a[0] > b[0])
	osin.sort_custom(func(a, b): return a[0] > b[0])
	print("MA === %s: %d esinettä, %d MultiMesh-instanssia; kokonaan maan alla %d, enimmäkseen %d" % [nimi, koko, mm_n, ali.size(), osin.size()])
	for r in ali:
		print("MA ALI %.2f m  %s  %s" % [r[0], r[1], r[2]])
	for r in osin:
		print("MA OSIN %s  %s" % [r[1], r[2]])
	yhteensa += ali.size()
	ali.clear()
	osin.clear()
	koko = 0
	mm_n = 0


func _aja() -> void:
	if not await _odota(func() -> bool: return main.get("menu") != null and main.menu.visible, 60):
		quit(1)
		return
	(main.menu._box.find_children("*", "Button", false, false)[0] as Button).pressed.emit()
	if not await _odota(func() -> bool: return main.ladattu and not main.menu.visible, 300):
		print("MA lataus ei valmistunut")
		quit(1)
		return
	await _f(60)
	_space = main.get_viewport().world_3d.direct_space_state
	_q.collision_mask = 16  # terrain.gd COLLISION_LAYER
	_tutki(main)
	_raportti("ladattu peli (Paapeli, Kaisua, Vaala)")
	main.mopo_trip.set_world("neittava")
	await _f(30)
	_tutki(main.mopo_trip)
	_raportti("Neittävä")
	main.mopo_trip.set_world("vaala")
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main.kajaani.visible = true
	main.kajaani.process_mode = Node.PROCESS_MODE_INHERIT
	await _f(60)
	_tutki(main.kajaani)
	_raportti("Kajaani")
	var r: Node3D = main.RetkiVaruskunta.new()
	r.position = main.RETKI_INT_POS
	main.add_child(r)
	await _f(30)
	_hroot = r
	_tutki(r)
	_raportti("Hoikankankaan varuskunta")
	print("MA valmis: kokonaan maan alla yhteensä %d; ohitettuja meshejä (maasto, vesi, liian iso) %d" % [yhteensa, ohitettu])
	quit()
