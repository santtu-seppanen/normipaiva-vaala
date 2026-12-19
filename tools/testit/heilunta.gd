extends Node3D
## Video löysistä sukuelimistä (character.gd _drape_genitals, mpfb_rig.gd _genitals_drape): alaston mies seisoo,
## heiluttaa lantiota eteen ja taakse ja sivuille, pyörittää ympyrää ja istuu penkille. Ajo:
##   tools/testit/aja.sh --video tscn tools/testit/heilunta.tscn
## Kuvat vaiheista ja video (.avi) ajokansioon. Lantion liike: hahmon paikka liikkuu (jalat paikallaan IK:lla, polvet
## joustavat) ja lantio kallistuu liikkeen mukana, selkä vastakkaiseen suuntaan. Lopuksi kyykky taaksepäin penkille ja
## Pose.sit. Mittaa istuessa sukuelinten läpimenon (Asento.sukuelimet) ja sauman (Asento.sauma); vikarivit "TESTI VIKA".
const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const Asento := preload("res://tools/testit/asento.gd")

const SEAT_H := 0.45
const BENCH_Z := 0.42  # penkin keskikohta hahmon takana (+Z; hahmo katsoo -Z)
## Vaiheet: [alku s, loppu s, nimi]
const VAIHEET := [[0.0, 2.0, "seisoo"], [2.0, 5.5, "eteen_taakse"], [5.5, 9.0, "sivuille"], [9.0, 14.5, "ympyra"],
	[14.5, 15.5, "tasaantuu"], [15.5, 18.0, "istuutuu"], [18.0, 21.5, "istuu"]]
const AMP := 0.07
const TILT := 0.22

var ulos := "user://heilunta"
var ch: Node3D
var cam: Camera3D
var bench: Node3D
var t := 0.0
var feet := {}
var vaihe := ""
var istuu := false
var cam_kohde := Vector3(0, 0.85, 0)
var viat := 0
var reisi_max := 0.0
var reisi_kohta := ""
var reisi_vaihe := {}
var heil := {}  # vaihe -> [suurin poikkeama, summa, n, kärki tyven takana n, läpikulut, viimeisin puoli, roikkuu n]
var pussi_vaihe := {}
var pallot: Array = []
var suhde_vaihe := {}
var suhde_min := INF
var lepo := Vector3.ZERO


func _mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.is_empty():
		ulos = a[0]
	DirAccess.make_dir_recursive_absolute(ulos)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.18, 0.13, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.85, 0.7)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-45), deg_to_rad(-35), 0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-0.8, 1.9, -0.9)
	lamp.light_color = Color(1.0, 0.75, 0.5)
	lamp.light_energy = 1.2
	lamp.omni_range = 5.0
	add_child(lamp)
	# Pukuhuone: lautalattia, paneeliseinä ja penkki.
	var puu := Color(0.72, 0.52, 0.32)
	for i in 12:
		_box(self, Vector3(6, 0.04, 0.24), Vector3(0, -0.02, -3.0 + i * 0.5), puu.darkened(0.12 * float(i % 2)))
		_box(self, Vector3(6, 0.04, 0.26), Vector3(0, -0.021, -2.75 + i * 0.5), puu.darkened(0.06))
	for i in 24:
		_box(self, Vector3(0.24, 2.6, 0.03), Vector3(-2.9 + i * 0.25, 1.3, 1.0), Color(0.8, 0.6, 0.4).darkened(0.08 * float(i % 3)))
	bench = Node3D.new()
	bench.name = "Penkki"
	bench.position = Vector3(0, 0, BENCH_Z)
	add_child(bench)
	for k in 3:
		_box(bench, Vector3(1.8, 0.035, 0.12), Vector3(0, SEAT_H - 0.0175, -0.14 + k * 0.14), puu.lightened(0.1))
	for x in [-0.8, 0.8]:
		_box(bench, Vector3(0.06, SEAT_H - 0.035, 0.36), Vector3(x, (SEAT_H - 0.035) / 2.0, 0), puu.darkened(0.25))
	Seat.spot(bench, {"seat": Vector3(0, SEAT_H, 0), "front": Vector3(0, 0, -1), "depth": 0.4, "width": 1.8})
	ch = Looks.make(self, Cutscene.sauna_look(Looks.player("")))
	ch.position = Vector3.ZERO
	ch.play("Idle")
	cam = Camera3D.new()
	cam.fov = 36.0
	add_child(cam)
	cam.current = true
	_aseta_kamera(0.0)


func _aseta_kamera(delta: float) -> void:
	var want := Vector3(0, 0.82, 0)
	if ch != null and ch.skeleton != null:
		var ip: int = ch.skeleton.find_bone("pelvis")
		want = ch.skeleton.global_transform * ch.skeleton.get_bone_global_pose(ip).origin + Vector3(0, -0.05, 0)
		want.x *= 0.3
		want.z *= 0.3
	# Istuessa kamera korkeammalle ja enemmän eteen, jotta haara näkyy reisien välistä eivätkä polvet peitä.
	var k := smoothstep(15.5, 18.0, t)
	if ch != null and ch.skeleton != null and k > 0.0:
		var ip: int = ch.skeleton.find_bone("pelvis")
		var pel: Vector3 = ch.skeleton.global_transform * ch.skeleton.get_bone_global_pose(ip).origin
		want = want.lerp(pel + Vector3(0, 0.12, -0.2), k)
	cam_kohde = want if delta == 0.0 else cam_kohde.lerp(want, minf(1.0, delta * 3.0))
	# HEILUNTA_KULMA: kameran kulma edestä (astetta oikealle, 90 = sivukuva, josta heilahdus taakse näkyy).
	var ka := OS.get_environment("HEILUNTA_KULMA")
	var kulma := deg_to_rad(lerpf(float(ka) if ka != "" else 35.0, 20.0, k))
	var suunta := Vector3(sin(kulma), lerpf(0.05, 0.55, k), -cos(kulma)).normalized()
	cam.position = cam_kohde + suunta * lerpf(1.5, 1.75, k)
	cam.look_at(cam_kohde, Vector3.UP)


func _vaihe_nyt() -> Array:
	for v: Array in VAIHEET:
		if t < v[1]:
			return v
	return []


func _process(delta: float) -> void:
	t += delta
	var v := _vaihe_nyt()
	if v.is_empty():
		_loppu()
		set_process(false)
		return
	if v[2] != vaihe:
		if vaihe != "":
			_kuva(vaihe)
		vaihe = v[2]
		print("VAIHE ", vaihe, " %.1f s" % t)
	if feet.is_empty() and ch.skeleton != null:
		# Jalat tasajalkaa lantion alle (Idlen askelasento jättäisi oikean jalan penkin alle kyykyssä).
		var zl: Vector3 = ch.transform * ch.bone_position("thigh_l")
		var zr: Vector3 = ch.transform * ch.bone_position("thigh_r")
		var fy: float = minf((ch.transform * ch.bone_position("foot_l")).y, (ch.transform * ch.bone_position("foot_r")).y)
		var zm := (zl.z + zr.z) / 2.0 - 0.04
		feet["_l"] = Vector3(zl.x * 1.3, fy, zm)
		feet["_r"] = Vector3(zr.x * 1.3, fy, zm)
	var s: float = t - float(v[0])
	var len: float = float(v[1]) - float(v[0])
	var off := Vector3.ZERO
	var tilt_x := 0.0
	var tilt_z := 0.0
	var ramp := smoothstep(0.0, 0.6, s) * smoothstep(0.0, 0.4, len - s)
	match vaihe:
		"eteen_taakse":  # lantio eteen (-Z): lantion yläreuna taakse (kierto +X)
			var w := sin(TAU * 1.6 * s) * ramp
			off.z = -AMP * w
			tilt_x = TILT * w
		"sivuille":  # lantio +X:ään: sen puoli ylös (kierto +Z)
			var w := sin(TAU * 1.6 * s) * ramp
			off.x = AMP * w
			tilt_z = TILT * w
		"ympyra":  # kierrosnopeus 1,1 -> 1,9 Hz
			var ph := TAU * (1.1 * s + 0.8 * s * s / (2.0 * len))
			off = Vector3(cos(ph), 0, -sin(ph)) * AMP * ramp
			tilt_x = TILT * sin(ph) * ramp
			tilt_z = TILT * cos(ph) * ramp
		"istuutuu":  # kyykky taaksepäin penkille, yläkroppa eteen
			var k := smoothstep(0.0, 1.0, s / len)
			off = Vector3(0, -0.42 * k, BENCH_Z * 0.55 * k)
			tilt_x = -0.25 * sin(PI * k)
			if s / len > 0.92 and not istuu:
				istuu = true
				ch.clear_ik()
				ch.set_override("pelvis", Vector3(1, 0, 0), 0.0)
				ch.set_override("spine_01", Vector3(1, 0, 0), 0.0)
				Pose.sit(ch, bench, Pose.SUORA)
				_polvet_erilleen()
				_kadet_penkille()
	_heil_mittaa()
	if Engine.get_process_frames() % 3 == 0 and (vaihe != "seisoo" or t > 1.0):
		var syv: float = Asento.reidet(ch, false)
		if syv > 0.015 and OS.has_environment("REISI_DEBUG"):
			Asento.reidet(ch, true)
		if syv > float(reisi_vaihe.get(vaihe, 0.0)):
			reisi_vaihe[vaihe] = syv
		if syv > reisi_max:
			reisi_max = syv
			reisi_kohta = "%s %.1f s" % [vaihe, t]
	if istuu:
		_aseta_kamera(delta)
		return
	if vaihe != "istuutuu":
		off.y -= 0.03 * ramp
	ch.position = off
	var ax := Vector3(tilt_x, 0, tilt_z)
	if ax.length() > 0.0001:
		ch.set_override("pelvis", ax.normalized(), ax.length())
		ch.set_override("spine_01", ax.normalized(), -ax.length() * (0.8 if vaihe != "istuutuu" else -1.6))
	else:
		ch.set_override("pelvis", Vector3(1, 0, 0), 0.0)
		ch.set_override("spine_01", Vector3(1, 0, 0), 0.0)
	if not feet.is_empty():
		var inv: Transform3D = ch.transform.affine_inverse()
		for lr: String in feet:
			var tgt: Vector3 = feet[lr]
			var knee: Vector3 = tgt + Vector3(0.15 * (-1.0 if lr == "_l" else 1.0), 0.5, -0.45)  # polvet eteen ja hieman ulos
			ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * tgt, inv * knee)
	if vaihe == "istuutuu" and int(t * 4.0) != int((t - delta) * 4.0):
		var sk: Skeleton3D = ch.skeleton
		var r := []
		for bn in ["thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
			var q: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bn)).origin
			r.append("%s (%.2f %.2f %.2f)" % [bn, q.x, q.y, q.z])
		print("JALAT %.2f s: %s" % [t, ", ".join(r)])
	_aseta_kamera(delta)


## Istuessa polvet erilleen (Pose.sit panee jalat yhteen, jolloin reidet peittävät haaran): jalkaterien IK-kohteet ja
## polvien suunta sivuille hahmon avaruudessa (oikea = +X).
func _polvet_erilleen() -> void:
	var ik: Dictionary = ch.get("_ik")
	for lr: String in ["_l", "_r"]:
		if not ik.has("leg" + lr):
			continue
		var c: Array = ik["leg" + lr]
		var sgn := -1.0 if lr == "_l" else 1.0
		c[3] = (c[3] as Vector3) + Vector3(sgn * 0.1, 0, 0)
		c[4] = (c[4] as Vector3) + Vector3(sgn * 0.25, 0, 0)


## Kädet penkille lantion viereen (Pose.sit panee ne reisille, jolloin ne peittävät haaran): kämmen alas, kyynärpää
## sivulle ja taakse. Hahmo katsoo -Z:aan, joten sen oikea puoli on +X.
func _kadet_penkille() -> void:
	var inv: Transform3D = ch.global_transform.affine_inverse()
	var gb: Basis = ch.global_transform.basis.inverse()
	var ip: int = ch.skeleton.find_bone("pelvis")
	var pel: Vector3 = ch.skeleton.global_transform * ch.skeleton.get_bone_global_pose(ip).origin
	var front := Vector3(0, 0, -1)
	var right := Vector3(1, 0, 0)
	for lr: String in ["_l", "_r"]:
		var sgn := -1.0 if lr == "_l" else 1.0
		var p := Vector3(pel.x + sgn * 0.27, SEAT_H + 0.03, pel.z + 0.02)
		var sh: Vector3 = ch.to_global(ch.bone_position("upperarm" + lr))
		var elbow := (sh + p) / 2.0 + right * sgn * 0.12 - front * 0.1
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * p, inv * elbow)
		ch.set_ik_orient("arm" + lr, Pose.palm_on(gb * front, gb * Vector3.DOWN, lr == "_l"), 1.0)


## Heilahduksen laajuus: peniksen kärjen suunnan poikkeama seisoma-asennon suunnasta (jänne, 0,5 = n. 29°) ja osuus
## ajasta, jolloin kärki on tyven takana (reisien välissä, piilossa edestä).
## Penis pussin sisällä: syvin peniksen nivelen (k >= 2) pallo pussin nivelen (j >= 1) pallon sisällä (m) ja pienin
## etäisyys suhteessa säteiden summaan (suhde_min; säteet verkon mitoista maailmaan, seg / c.seg). Säteet ovat yläkanttiin,
## joten levossa suhde on noin 0,5. Tyven nivelet jäävät pois: ne ovat saumassa kiinni toisissaan.
func _pussi_syv() -> float:
	var chains = ch.get("_gen_chains")
	if chains == null or (chains as Array).size() < 2:
		return 0.0
	var a: Dictionary = chains[0]
	var b: Dictionary = chains[1]
	var pa: PackedVector3Array = a.p
	var pb: PackedVector3Array = b.p
	if pa.size() < 3 or pb.size() < 2:
		return 0.0
	var sa: float = pa[1].distance_to(pa[0]) / float(a.seg)
	var sb: float = pb[1].distance_to(pb[0]) / float(b.seg)
	var syv := 0.0
	for k in range(2, pa.size()):
		for j in range(1, pb.size()):
			var r: float = (a.rad as PackedFloat32Array)[k] * sa + (b.rad as PackedFloat32Array)[j] * sb
			syv = maxf(syv, r - pa[k].distance_to(pb[j]))
			suhde_min = minf(suhde_min, pa[k].distance_to(pb[j]) / r)
	return syv


## HEILUNTA_PALLOT=1: ketjujen nivelet palloina läpi kaiken (penis magenta, pussi syaani), säde kosketussäde
## (character.gd GEN_PUSSI_R kertaa nivelen säde), jotta heilahdus pussia vasten näkyy sivukuvasta reiden takaa.
func _pallot() -> void:
	var chains = ch.get("_gen_chains")
	if chains == null:
		return
	var i := 0
	for ci in (chains as Array).size():
		var c: Dictionary = chains[ci]
		var p: PackedVector3Array = c.p
		var sc: float = c.get("sc", 1.0)
		for k in p.size():
			if i >= pallot.size():
				var mi := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 1.0
				sm.height = 2.0
				mi.mesh = sm
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.no_depth_test = true
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.render_priority = 10
				mi.material_override = m
				add_child(mi)
				pallot.append(mi)
			var pm: MeshInstance3D = pallot[i]
			(pm.material_override as StandardMaterial3D).albedo_color = Color(1, 0, 1, 0.75) if ci == 0 else Color(0, 1, 1, 0.6)
			pm.global_position = p[k]
			pm.scale = Vector3.ONE * maxf(0.004, (c.rad as PackedFloat32Array)[k] * sc * 0.45)
			i += 1


func _heil_mittaa() -> void:
	if OS.get_environment("HEILUNTA_PALLOT") != "":
		_pallot()
	suhde_min = INF
	var ps := _pussi_syv()
	suhde_vaihe[vaihe] = snappedf(minf(suhde_vaihe.get(vaihe, INF), suhde_min), 0.01)
	pussi_vaihe[vaihe] = snappedf(maxf(pussi_vaihe.get(vaihe, 0.0), ps), 0.001)
	var chains = ch.get("_gen_chains")
	if chains == null or (chains as Array).is_empty():
		return
	var p: PackedVector3Array = (chains as Array)[0].p
	if p.size() < 2:
		return
	var v: Vector3 = ch.global_transform.basis.inverse() * (p[p.size() - 1] - p[0])
	if vaihe == "seisoo":
		if t > 1.0:
			lepo += v.normalized()
		return
	var h: Array = heil.get(vaihe, [0.0, 0.0, 0, 0, 0, 0, 0, 0.0, 0.0, 0])
	var dv := v.normalized() - lepo.normalized()
	var dev := dv.length()
	# Läpikulut: heilunnan pääsuunnan (eteen-taakse -vaiheessa eteen, muuten sivulle) merkin vaihdot keskikohdan yli
	# (raja 0,05). Jumiin sivulle jäänyt penis ei heilu läpi, vaikka poikkeama on suuri.
	var comp := -dv.z if vaihe == "eteen_taakse" else dv.x
	var puoli := 1 if comp > 0.05 else (-1 if comp < -0.05 else 0)
	if dev < 0.12:  # käy roikkuma-asennossa (heiluu läpi eikä jää jumiin sivulle)
		h[6] = int(h[6]) + 1
	if puoli != 0 and puoli != int(h[5]):
		if int(h[5]) != 0:
			h[4] = int(h[4]) + 1
		h[5] = puoli
	h[0] = maxf(h[0], dev)
	h[1] = float(h[1]) + dev
	h[2] = int(h[2]) + 1
	if v.z > 0.0:
		h[3] = int(h[3]) + 1
	# Kulma pystysuorasta sivukuvassa (yz-taso): taakse (+Z) ja eteen (-Z), asteina.
	var kulma := rad_to_deg(atan2(v.z, -v.y))
	h[7] = maxf(h[7], kulma)
	h[8] = maxf(h[8], -kulma)
	if rad_to_deg(acos(clampf(-v.normalized().y, -1.0, 1.0))) > 55.0:  # lähes vaakasuorassa (jumi sivulle tai eteen)
		h[9] = int(h[9]) + 1
	heil[vaihe] = h


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ulos.path_join(nimi + ".png"))
	print("kuva ", nimi)


func _loppu() -> void:
	await _kuva("istuu")
	var syvin: float = Asento.sukuelimet(ch, self)
	if syvin > 0.005:
		viat += 1
		print("TESTI VIKA heilunta: sukuelimet penkin sisällä %.3f m" % syvin)
	var hr := []
	for k: String in heil:
		var h: Array = heil[k]
		hr.append("%s max %.2f ka %.2f taakse %d%% (%d°, eteen %d°) läpi %d roikkuu %d%% vaaka %d%%" % [k, h[0],
			float(h[1]) / maxi(1, h[2]), roundi(100.0 * h[3] / maxi(1, h[2])), roundi(h[7]), roundi(h[8]), h[4],
			roundi(100.0 * h[6] / maxi(1, h[2])), roundi(100.0 * h[9] / maxi(1, h[2]))])
	var ln := lepo.normalized()
	print("HEILUNTA lepo: %d° eteen pystysuorasta" % roundi(rad_to_deg(atan2(-ln.z, -ln.y))))
	print("HEILUNTA heilahdus: ", ", ".join(hr))
	print("HEILUNTA penis pussin sisällä (syvin, m): %s, etäisyys / säteiden summa pienin %s" % [pussi_vaihe, suhde_vaihe])
	print("HEILUNTA reidet: syvin %.3f m (%s), vaiheittain %s" % [reisi_max, reisi_kohta, reisi_vaihe])
	# Rajat: reiden kappaleen arvio leikkaa haaraa jo seistessä levossa (kiinnityskohdan lähellä), joten liikkeen
	# läpimeno verrataan seisovaan lepoarvoon (enintään 1,2 cm lisää; istuutumisen Pose.sit-hyppy pois). Penis heiluu
	# läpi eikä jää jumiin: eteen-taakse ja sivuille vähintään 6 läpikulkua, levossa roikkuu lähes pystyssä (alle 15°
	# eteen; jumiin jäänyt #272:n versio 33°) ja heilahtaa eteen-taakse-heilunnassa vähintään 15° taakse (reisien väliin).
	var lepo_syv: float = reisi_vaihe.get("seisoo", 0.0)
	var liike := 0.0
	var liike_k := ""
	for k: String in reisi_vaihe:
		if k != "seisoo" and k != "istuutuu" and float(reisi_vaihe[k]) - lepo_syv > liike:
			liike = float(reisi_vaihe[k]) - lepo_syv
			liike_k = k
	print("HEILUNTA reidet liikkeessä yli levon: %.3f m (%s, lepo %.3f m)" % [liike, liike_k, lepo_syv])
	if liike > 0.012:
		viat += 1
		print("TESTI VIKA heilunta: sukuelimet reiden sisällä liikkeessä %.3f m yli levon (%s)" % [liike, liike_k])
	for k: String in ["eteen_taakse", "sivuille"]:
		var h: Array = heil.get(k, [0.0, 0.0, 1, 0, 0, 0, 0, 0.0, 0.0, 0])
		if int(h[4]) < 6:
			viat += 1
			print("TESTI VIKA heilunta %s: penis ei heilu läpi (%d läpikulkua)" % [k, h[4]])
	# Pussi pysäyttää peniksen (character.gd _gen_kosketus): liikkeessä peniksen ja pussin nivelet eivät mene paljon
	# lepoa lähemmäs (suhde levossa 0,5, ilman kosketusta taakse heilahtaessa 0,24 ja ympyrässä 0,07).
	var suhde_liike := INF
	for k: String in suhde_vaihe:
		if k in ["eteen_taakse", "sivuille", "ympyra"]:
			suhde_liike = minf(suhde_liike, suhde_vaihe[k])
	if suhde_liike < 0.36:
		viat += 1
		print("TESTI VIKA heilunta: penis menee pussin sisään (etäisyys %.2f säteiden summasta)" % suhde_liike)
	var lepo_kulma := rad_to_deg(atan2(-lepo.normalized().z, -lepo.normalized().y))
	var taakse: float = (heil.get("eteen_taakse", [0, 0, 0, 0, 0, 0, 0, 0.0]) as Array)[7]
	if lepo_kulma > 15.0 or taakse < 15.0:
		viat += 1
		print("TESTI VIKA heilunta: penis jumissa (levossa %d° eteen, heilahdus taakse %d°)" % [roundi(lepo_kulma),
			roundi(taakse)])
	print("HEILUNTA valmis, viat %d" % viat)
	get_tree().quit()
