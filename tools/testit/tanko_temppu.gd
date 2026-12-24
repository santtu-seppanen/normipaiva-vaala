extends Node3D
## Amatööri-illan vahinkotemppu (tanko_game.gd _temppu): tankopeli ajetaan Tuulimyllyyn asti, painallus menee tahallaan
## ohi, ja ote lipsahtaa ylösalaiseksi ristiksi. Jokaisesta vaiheesta (potku, kääntö, risti, pyörähdys, alas,
## poseeraus) kuva pelin kamerasta, rististä myös edestä, sivulta ja ylhäältä, ja kiinteät läpimenot (tanko, lattia:
## Asento.solids) sekä vartalon läpimenokorjaukset. Lopuksi peli jatkuu: ote ennallaan, liike laskettu ja juomarahat.
## Videona (aja.sh --video) koko esitys pelin kamerasta ilman pysäytyksiä (kuvat tempun kohdista silti).
## Vika: TESTI VIKA. Ajo: tools/testit/aja.sh tscn tools/testit/tanko_temppu.tscn

const TankoGame := preload("res://scripts/tanko_game.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

const KOHDAT := [0.3, 0.6, 0.8, 1.0, 1.4, 2.0, 2.8, 3.6, 3.95, 4.2, 4.4, 4.7, 5.4, 6.2]
const RISTI_KUVAT := [2.0, 3.6]  # rististä kuvat ympäriltä

var out := "user://tanko_temppu"
var viat := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.22, 0.12, 0.16)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.55, 0.6)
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
	fm.albedo_color = Color(0.3, 0.22, 0.22)
	floor_m.material_override = fm
	add_child(floor_m)
	var pole := MeshInstance3D.new()
	pole.mesh = CylinderMesh.new()
	(pole.mesh as CylinderMesh).top_radius = TankoGame.POLE_R
	(pole.mesh as CylinderMesh).bottom_radius = TankoGame.POLE_R
	(pole.mesh as CylinderMesh).height = 2.6
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.8, 0.8, 0.85)
	pm.metallic = 0.8
	pm.roughness = 0.25
	pole.material_override = pm
	pole.position.y = 1.3
	add_child(pole)
	var g = TankoGame.new()
	g.pole_h = 2.6
	add_child(g)
	_aja(g)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + ".png"))


func _aja(g: Node3D) -> void:
	var video := OS.has_feature("movie")
	await _wait(30)
	var me: Node3D = g._me
	var gcam: Camera3D = g._cam
	var n := 0
	while g._phase != "wait" and n < 600:
		n += 1
		await get_tree().process_frame
	# Liikkeet ennen ohilyöntiä ajallaan (oletus kävely ja keinahdus: temppu kahden käden otteesta; TEMPPU_LIIKE=3:
	# Tuulimyllyn jälkeen kävelyn yhden käden otteesta); välissä lasso kuvaan ja läpimenot.
	var ohi_i := int(OS.get_environment("TEMPPU_LIIKE")) if OS.has_environment("TEMPPU_LIIKE") else 2
	var lasso_kuvattu := false
	n = 0
	while g._i < ohi_i and n < 4000:
		n += 1
		await get_tree().process_frame
		if not lasso_kuvattu and not video and g._phase == "wait" and g._lasso_paino() > 0.99:
			lasso_kuvattu = true
			g.set_process(false)
			await _wait(2)
			print("TEMPPU lasso: kiinteät läpimenot %d, läpimenokorjauksia %d" % [Asento.solids(me, self, 1.6), int(me.get("lapimeno_korjaukset"))])
			await _shot("lasso")
			var keep := gcam.global_transform
			var paa: Vector3 = me.global_transform * me.bone_position("Head")
			var fwd: Vector3 = (me.global_basis * Vector3(0, 0, -1)).normalized()
			for vn: Array in [["lasso_edesta", fwd * 1.3 + Vector3.UP * 0.2], ["lasso_sivulta", fwd.cross(Vector3.UP) * -1.3 + Vector3.UP * 0.3]]:
				gcam.look_at_from_position(paa + vn[1], paa + Vector3.UP * 0.12)
				await _wait(2)
				await _shot(vn[0])
			gcam.global_transform = keep
			g.set_process(true)
		if g._phase == "wait" and absf(g._mark - 0.5) < 0.03:
			g._press()
	if not lasso_kuvattu and not video:
		print("TESTI VIKA lasso ei noussut kävelyssä")
		viat += 1
	n = 0
	while g._phase != "wait" and n < 600:
		n += 1
		await get_tree().process_frame
	var tips0: float = g.tips
	n = 0
	while absf(g._mark - 0.5) < 0.35 and n < 600:
		n += 1
		await get_tree().process_frame
	print("TEMPPU ohi liikkeessä %d (%s), ote %s käden" % [g._i, TankoGame.MOVES[g._i].nimi, g._cur.hands])
	g._press()  # ohi: vahinkotemppu
	if g._phase != "temppu":
		print("TESTI VIKA ohi mennyt painallus ilmaliikkeeseen ei aloittanut vahinkotemppua (%s)" % g._phase)
		get_tree().quit()
		return
	print("TEMPPU alkaa: kulma %.2f, ote %d" % [g._theta, g._grip])
	Nivelet._logged.clear()  # aiemmat rivit (lasso, kävely) eivät kuulu temppuun
	var korjaukset := 0
	var ruudut := 0
	var nivel_rivit := 0
	var k := 0
	var ed_kasi := {}
	var kiiht := 0.0
	var kiiht_t := 0.0
	while is_instance_valid(g) and g._phase == "temppu":
		await get_tree().process_frame
		ruudut += 1
		korjaukset += int(me.get("lapimeno_korjaukset"))
		if Nivelet.loki:
			nivel_rivit += Nivelet._logged.size()
			if not Nivelet._logged.is_empty():
				print("TEMPPU nivel %.2f" % g._pt)
			Nivelet._logged.clear()
		if OS.has_environment("TEMPPU_JALJ") and g._pt < 1.2:
			print("JALJ %.3f l %s r %s kl %s" % [g._pt, me.bone_position("hand_l"), me.bone_position("hand_r"), me.bone_position("lowerarm_l")])
		for lr: String in ["_l", "_r"]:  # ranteen kiihtyvyys hahmon avaruudessa (käsien nykiminen ilman koko vartalon kiertoa)
			var p: Vector3 = me.bone_position("hand" + lr)
			if ed_kasi.has(lr) and (ed_kasi[lr] as Array).size() == 2:
				var e: Array = ed_kasi[lr]
				var dt := get_process_delta_time()  # video: 30 ruutua/s
				var acc := ((p - 2.0 * (e[1] as Vector3) + (e[0] as Vector3)) / (dt * dt)).length()
				if acc > kiiht:
					kiiht = acc
					kiiht_t = g._pt
				ed_kasi[lr] = [e[1], p]
			elif ed_kasi.has(lr):
				ed_kasi[lr] = [ed_kasi[lr][0], p]
			else:
				ed_kasi[lr] = [p]
		if k >= KOHDAT.size() or g._pt < float(KOHDAT[k]):
			continue
		var u: float = KOHDAT[k]
		k += 1
		if video:  # kuva pysäyttämättä (aja.sh tarkistaa, että kuvia on)
			await _shot("temppu_%.2f" % u)
			continue
		g.set_process(false)
		await _wait(2)
		var nl := Asento.solids(me, self, 1.6)
		var ylin: Vector3 = me.global_transform * me.bone_position("foot_r")
		var pää: Vector3 = me.global_transform * me.bone_position("Head")
		print("TEMPPU kohta %.2f: kiinteät läpimenot %d, pää %.2f m, jalkaterä %.2f m, kierto %s, kulma %.2f" % [u, nl, pää.y, ylin.y,
			me.rotation, g._theta])
		if nl > 0:
			viat += 1
			print("TESTI VIKA vahinkotempun kohdassa %.2f hahmo menee tangon tai lattian sisään (%d)" % [u, nl])
		await _shot("temppu_%04.2f" % u)
		if u in RISTI_KUVAT:
			var keep := gcam.global_transform
			var hips: Vector3 = me.global_transform * me.bone_position("pelvis")
			var cen := hips + Vector3.DOWN * 0.25
			var fwd: Vector3 = (me.global_basis * Vector3(0, 0, -1)).normalized()
			fwd = Vector3(fwd.x, 0, fwd.z).normalized()
			var rgt := fwd.cross(Vector3.UP)
			for vn: Array in [["edesta", fwd * 3.2], ["sivulta", rgt * 3.2], ["takaa", -fwd * 3.2], ["ylhaalta", Vector3.UP * 3.4 + fwd * 0.3]]:
				gcam.look_at_from_position(cen + vn[1], cen, Vector3.UP if vn[0] != "ylhaalta" else fwd)
				await _wait(2)
				await _shot("temppu_%04.2f_%s" % [u, vn[0]])
			# Lähikuva haarasta ja reisistä tangon kohdalla.
			var haara: Vector3 = me.global_transform * ((me.bone_position("thigh_l") + me.bone_position("thigh_r")) * 0.5)
			gcam.look_at_from_position(haara + (rgt * 0.8 + fwd * 0.6).normalized() * 0.9, haara)
			await _wait(2)
			await _shot("temppu_%04.2f_haara" % u)
			gcam.global_transform = keep
		g.set_process(true)
		ed_kasi.clear()
	print("TEMPPU ruutuja %d, läpimenokorjauksia %d, nivelrajoja %d, suurin ranteen kiihtyvyys hahmon avaruudessa %.0f m/s² (%.2f s)" % [
		ruudut, korjaukset, nivel_rivit, kiiht, kiiht_t])
	if kiiht > 150.0:
		viat += 1
		print("TESTI VIKA vahinkotempun kädet nykäisevät (%.0f m/s²)" % kiiht)
	if nivel_rivit > 0:
		print("TEMPPU nivelrajat ylittyivät %d ruudussa (NIVEL_LOKI)" % nivel_rivit)
	if not is_instance_valid(g):
		print("TESTI VIKA tankopeli päättyi kesken tempun")
		get_tree().quit()
		return
	print("TEMPPU loppu: vaihe %s, liike %d, ote %d, juomarahat +%.1f mk, kierto %s" % [g._phase, g._i, g._grip, g.tips - tips0,
		me.rotation])
	if g._phase != "wait" or g._i != ohi_i + 1 or g._grip != 3:
		viat += 1
		print("TESTI VIKA tempun jälkeen peli ei jatkunut seuraavaan liikkeeseen otteen säilyessä")
	if absf(me.rotation.x) > 0.01 or absf(me.rotation.z) > 0.01:
		viat += 1
		print("TESTI VIKA hahmo jäi kallelleen tempun jälkeen")
	if g.tips - tips0 < 5.0:
		viat += 1
		print("TESTI VIKA vahinkotemppu ei tuonut isoja juomarahoja")
	await _wait(60)
	if not video:
		await _shot("temppu_jalkeen")
	# Loput liikkeet ajallaan loppuun (video: koko esitys).
	var tulos := [""]
	g.finished.connect(func(_t: float, r: String) -> void: tulos[0] = r)
	n = 0
	var ed := ""
	var nl := 0
	while is_instance_valid(g) and n < 4000:
		n += 1
		await get_tree().process_frame
		if not is_instance_valid(g):
			break
		var tila := "%s %d lasso %d" % [g._phase, g._i, roundi(g._lasso_w)]
		if tila != ed:
			ed = tila
			Nivelet._logged.clear()  # rivit uudestaan joka vaiheessa (NIVEL_LOKI)
			nl = 0
			print("TEMPPU jatko: %s" % tila)
		if Nivelet.loki and Nivelet._logged.size() != nl:
			nl = Nivelet._logged.size()
			print("TEMPPU jatko: rivi ruudulla %d, vaihe %s, pt %.2f, jalkojen IK-paino %.2f" % [n, g._phase, g._pt, g._jalat_w])
		if g._phase == "wait" and absf(g._mark - 0.5) < 0.03:
			g._press()
	print("TEMPPU esitys päättyi: %s" % tulos[0])
	if tulos[0] != "valmis":
		viat += 1
		print("TESTI VIKA esitys ei päättynyt kumarrukseen tempun jälkeen (%s)" % tulos[0])
	print("TEMPPU viat %d" % viat)
	get_tree().quit()
