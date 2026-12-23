extends Node3D
## Pentin farkut, vyö, bootsit ja korut (scripts/pentin_asu.gd, docs/nahkaliivi.md): kuvat joka suunnasta, läheltä ja liikkeissä.
## Läpimenot numeroina samoissa asennoissa: housut bootsin varren läpi, housut vyön läpi, vatsa ja liivi soljen läpi, ketju ihon alla
## tai liivin alla. PENTIN_OSA=lahi|liike|mitat ajaa vain yhden osan (rinnakkaisiin ajoihin). Ajo:
##   tools/testit/aja.sh tscn tools/testit/pentin_asu.tscn
const Looks := preload("res://scripts/looks.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

const ASENNOT := [["Idle", 0.4], ["Walk", 0.2], ["Walk", 0.7], ["Jog_Fwd", 0.45], ["Sprint", 0.2], ["Idle_Talking", 1.0], ["Interact", 0.5],
	["Sitting_Idle", 0.5], ["Crouch_Idle", 0.5], ["Dance", 0.6], ["Punch_Cross", 0.4]]
# Lähikuvat: nimi, kohde hahmon avaruudessa (kasvot -Z, hahmon vasen -X), suunta kohteesta kameraan, etäisyys.
const LAHI := [["bootsit_edesta", Vector3(0, 0.17, 0), Vector3(0, 0.35, -1), 1.0], ["bootsit_sivulta", Vector3(0, 0.17, 0), Vector3(-1, 0.15, -0.1), 1.0],
	["bootsit_viistosta", Vector3(-0.1, 0.17, 0), Vector3(-0.8, 0.6, -1), 0.8], ["bootsit_takaa", Vector3(0, 0.17, 0), Vector3(0.3, 0.3, 1), 1.0],
	["bootsi_ylhaalta", Vector3(-0.12, 0.1, -0.05), Vector3(0, 1, -0.35), 0.6],
	["vyo_edesta", Vector3(0, 0.98, -0.15), Vector3(0, 0.05, -1), 0.55], ["vyo_viistosta", Vector3(-0.1, 0.98, -0.1), Vector3(-0.8, 0.25, -1), 0.6],
	["vyo_takaa", Vector3(0, 0.95, 0.1), Vector3(0.2, 0.1, 1), 0.7], ["lantio", Vector3(0, 0.85, 0), Vector3(-0.5, 0.05, -1), 1.0],
	["ketju", Vector3(0, 1.36, -0.08), Vector3(0, 0.12, -1), 0.5], ["ketju_viistosta", Vector3(0, 1.38, -0.05), Vector3(-0.7, 0.35, -1), 0.5],
	["niska", Vector3(0, 1.45, 0.05), Vector3(0.2, 0.4, 1), 0.5], ["kasvot", Vector3(0, 1.6, -0.05), Vector3(-0.3, 0.0, -1), 0.6]]

var cam: Camera3D
var sun: DirectionalLight3D
var out := ""


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://pentin_asu"
	DirAccess.make_dir_recursive_absolute(out)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var taivas := Sky.new()
	taivas.sky_material = ProceduralSkyMaterial.new()
	env.environment.sky = taivas
	env.environment.background_mode = Environment.BG_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var lattia := MeshInstance3D.new()
	var taso := PlaneMesh.new()
	taso.size = Vector2(12, 12)
	lattia.mesh = taso
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.42, 0.4, 0.37)
	lattia.material_override = lm
	add_child(lattia)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var vikoja := 0
	var hahmot: Array = []
	for l: Array in [["pentti", Looks.PENTTI], ["pelaaja", Looks.player("nahkaliivi")]]:
		var t := Time.get_ticks_usec()
		var c := Looks.make(self, l[1])
		print("ASU %s: rakennus %.0f ms, runko %s" % [l[0], (Time.get_ticks_usec() - t) / 1000.0, c.get("_mpfb_kind")])
		c.set_process(false)
		hahmot.append([l[0], c])
	for i in 2:
		(hahmot[i][1] as Node3D).position.x = 0.5 - i
	for h: Array in hahmot:
		_asento(h[1], "Idle", 0.4)
	var osa := OS.get_environment("PENTIN_OSA")
	if osa in ["", "mitat"]:
		vikoja += _mittaa(hahmot)
		vikoja += await _vaihdot(hahmot)
	if osa in ["", "lahi"]:
		await _lahikuvat(hahmot)
	if osa in ["", "liike"]:
		for a: Array in ASENNOT:
			for h: Array in hahmot:
				_asento(h[1], a[0], a[1])
			await _kuva("liike_%s_%02d" % [String(a[0]).to_lower(), int(float(a[1]) * 10.0)], Vector3(0, 0.85, 0), Vector3(-0.45, 0.15, -1), 3.3, 36.0)
	print("PENTIN ASU vikoja: %d" % vikoja)
	get_tree().quit()


func _lahikuvat(hahmot: Array) -> void:
	for h: Array in hahmot:
		_asento(h[1], "Idle", 0.4)
	for k in [["edesta", 0.0], ["viistosta", 40.0], ["sivulta", 90.0], ["takaa", 180.0]]:
		await _kuva("seisoo_" + String(k[0]), Vector3(0, 0.92, 0), Vector3(0, 0.12, -1).rotated(Vector3.UP, deg_to_rad(k[1])), 3.3, 36.0)
	for i in 2:
		var c: Node3D = hahmot[i][1]
		(hahmot[1 - i][1] as Node3D).visible = false
		for k: Array in LAHI:
			await _kuva("%s_%s" % [hahmot[i][0], k[0]], c.position + (k[1] as Vector3), k[2], k[3], 40.0)
		for lr: String in ["_l", "_r"]:
			var sk: Skeleton3D = c.skeleton
			var ranne: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr)).origin
			var ulos := signf(ranne.x - c.position.x)
			await _kuva("%s_ranne%s" % [hahmot[i][0], lr], ranne + Vector3(0, -0.04, 0), Vector3(ulos, 0.35, -0.7), 0.34, 40.0)
			await _kuva("%s_sormet%s" % [hahmot[i][0], lr], ranne + Vector3(0, -0.09, -0.02), Vector3(ulos * 0.5, -0.25, -1), 0.24, 40.0)
		(hahmot[1 - i][1] as Node3D).visible = true


## Pelaajan vaihdot: kumisaappaat nahkaliivin kanssa (ei bootseja, saappaat näkyvät, vyö jää) ja asun vaihto (ei jäänteitä).
func _vaihdot(hahmot: Array) -> int:
	var vikoja := 0
	var nakyvat := func(c: Node3D) -> Array:
		var out: Array = []
		for mi in c.skeleton.get_children():
			if mi is MeshInstance3D and mi.visible:
				out.append(String(mi.name))
		return out
	for h: Array in hahmot:
		(h[1] as Node3D).visible = false
	Looks.boots = "jalassa"
	var c := Looks.make(self, Looks.player("nahkaliivi"))
	c.set_process(false)
	_asento(c, "Idle", 0.4)
	var n: Array = nakyvat.call(c)
	print("PENTIN kumisaappaat: %s" % str(n))
	if n.has("PentinBootsit") or not n.has("PentinVyo") or c.shoe_mi == null or not c.shoe_mi.visible:
		vikoja += 1
		print("TESTI VIKA kumisaappaat nahkaliivin kanssa: %s" % str(n))
	await _kuva("vaihto_kumisaappaat", Vector3(0, 0.6, 0), Vector3(-0.4, 0.15, -1), 2.2, 36.0)
	Looks.boots = ""
	c.restyle(Looks.player("tyovaatteet"))
	c.set_process(false)
	_asento(c, "Idle", 0.4)
	n = nakyvat.call(c)
	print("PENTIN vaihto työvaatteisiin: %s" % str(n))
	if n.has("PentinBootsit") or n.has("PentinVyo") or n.has("Nahkaliivi"):
		vikoja += 1
		print("TESTI VIKA asun vaihto jätti osia: %s" % str(n))
	await _kuva("vaihto_tyovaatteet", Vector3(0, 0.9, 0), Vector3(-0.4, 0.15, -1), 3.0, 36.0)
	c.free()
	for h: Array in hahmot:
		(h[1] as Node3D).visible = true
	return vikoja


## Läpimenot (mm) joka asennossa. Raja koskee jokaista mittaa erikseen. Ketju saa painua pehmeään ihoon langan paksuuden verran.
const RAJAT := {"varsi": 1.0, "vyo": 1.5, "solki": 1.0, "solkiliivi": 1.0, "ketju": 2.5, "nahassa": 0.0, "solkihousut": 1.0, "liivi": 1.5, "lattia": 1.0}


func _mittaa(hahmot: Array) -> int:
	var vikoja := 0
	for h: Array in hahmot:
		var c: Node3D = h[1]
		var sk: Skeleton3D = c.skeleton
		var osat := {}
		for mi in sk.get_children():
			if mi is MeshInstance3D and mi.mesh != null and mi.skin != null:
				osat[String(mi.name)] = mi
		var housut: MeshInstance3D = null
		for n: String in osat:
			if n.begins_with("Pants_") and osat[n].visible:
				housut = osat[n]
		if housut == null or not osat.has("PentinVyo") or not osat.has("PentinBootsit") or osat.has("PentinKetju") != (h[0] == "pentti"):
			print("TESTI VIKA %s: osia puuttuu %s" % [h[0], str(osat.keys())])
			vikoja += 1
			continue
		var m := {"housut": _tiedot(housut, 0), "bootsit": _tiedot(osat["PentinBootsit"], 0), "vyo": _tiedot(osat["PentinVyo"], 0), "iho": _tiedot(c.body_mi, 0),
			"liivi": _tiedot(osat["Nahkaliivi"], 0)}
		if osat.has("PentinKetju"):
			m["ketju"] = _tiedot(osat["PentinKetju"], 0)
		# Pistejoukot lepoasennon mukaan.
		var l: Dictionary = m["bootsit"]
		var varsi := PackedInt32Array()
		for i in l.v.size():
			if l.osa[i] < 0.5 and l.v[i].y > 0.21:
				varsi.append(i)
		var lahkeet := PackedInt32Array()
		for i in m["housut"].v.size():
			var y: float = m["housut"].v[i].y
			if y > 0.212 and y < 0.335:
				lahkeet.append(i)
		var vyo := PackedInt32Array()
		var solki := PackedInt32Array()
		var y0 := 0.0
		for i in m["vyo"].v.size():
			if m["vyo"].osa[i] > 3.5:
				if m["vyo"].n[i].z > 0.6:  # soljen etupinta
					solki.append(i)
			else:
				vyo.append(i)
		for i in vyo:
			y0 += m["vyo"].v[i].y / vyo.size()
		var vyotaro := PackedInt32Array()
		var vatsa := PackedInt32Array()
		var helma := PackedInt32Array()
		var kaulus := PackedInt32Array()
		var ulko: int = osat["Nahkaliivi"].mesh.get_meta("ulko")
		var rinta := PackedInt32Array()
		for i in m["housut"].v.size():
			if absf(m["housut"].v[i].y - y0) < 0.015:
				vyotaro.append(i)
		for i in m["iho"].v.size():
			var p: Vector3 = m["iho"].v[i]
			if absf(p.y - y0) < 0.045 and absf(p.x) < 0.06 and p.z > 0.05:
				vatsa.append(i)
			if p.y > 1.28 and p.y < 1.58 and absf(p.x) < 0.16:
				rinta.append(i)
		for i in m["liivi"].v.size():
			var p: Vector3 = m["liivi"].v[i]
			if i < ulko and m["liivi"].reuna[i].x > 0.006:  # liivin ulkopinta ilman reunan punosta
				if p.y < y0 + 0.09:
					helma.append(i)
				elif p.y > 1.28 and absf(p.x) < 0.16:
					kaulus.append(i)
		var ketju := PackedInt32Array()
		if m.has("ketju"):
			for i in range(0, m["ketju"].v.size(), 9):
				ketju.append(i)
		for a: Array in ASENNOT:
			_asento(c, a[0], a[1])
			for n: String in m:
				_paista(m[n], sk)
			var tulos := {"varsi": _lapi(m["housut"], lahkeet, m["bootsit"], varsi, 0.03), "vyo": _lapi(m["housut"], vyotaro, m["vyo"], vyo, 0.02),
				"solki": _lapi(m["iho"], vatsa, m["vyo"], solki, 0.02), "solkihousut": _lapi(m["housut"], vyotaro, m["vyo"], solki, 0.02), "solkiliivi": _lapi(m["liivi"], helma, m["vyo"], solki, 0.02),
				"liivi": _lapi(m["vyo"], vyo, m["liivi"], helma, 0.02)}
			if m.has("ketju"):
				tulos["ketju"] = _lapi(m["ketju"], ketju, m["iho"], rinta, 0.03, -1.0)
				tulos["nahassa"] = _nahassa(m["ketju"], ketju, m["liivi"], kaulus)
			if a[0] in ["Idle", "Interact", "Crouch_Idle"]:  # jalat maassa: bootsin alin kohta lattian (y = 0) alla
				var alin := 1.0
				for p: Vector3 in m["bootsit"].p:
					alin = minf(alin, (sk.global_transform * p).y)
				tulos["lattia"] = [-alin * 1000.0, m["bootsit"].p.size(), Vector3.ZERO]
			var rivi := ""
			for n: String in tulos:
				rivi += "  %s %.1f/%d" % [n, tulos[n][0], tulos[n][1]]
			print("PENTIN %s %s %.2f:%s" % [h[0], a[0], a[1], rivi])
			for n: String in tulos:
				if tulos[n][0] > float(RAJAT[n]):
					vikoja += 1
					print("TESTI VIKA %s %s %.2f: %s läpi %.1f mm, lepopaikka %s" % [h[0], a[0], a[1], n, tulos[n][0], tulos[n][2]])
	return vikoja


func _tiedot(mi: MeshInstance3D, pinta: int) -> Dictionary:
	var a := mi.mesh.surface_get_arrays(pinta)
	var c0: Variant = a[Mesh.ARRAY_CUSTOM0]
	var osa := PackedFloat32Array()
	osa.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	if c0 is PackedFloat32Array and (c0 as PackedFloat32Array).size() == osa.size() * 4:
		for i in osa.size():
			osa[i] = c0[i * 4 + 3]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(osa.size()))
	var naapurit := {}  # pisteen paikka lepoasennossa -> sen kolmiot (saumojen kaksoispisteet yhdessä)
	for t in range(0, idx.size(), 3):
		for e in 3:
			var k := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[idx[t + e]].snapped(Vector3.ONE * 0.0001)
			if not naapurit.has(k):
				naapurit[k] = []
			naapurit[k].append(t)
	return {"mi": mi, "idx": idx, "naapurit": naapurit, "reuna": a[Mesh.ARRAY_TEX_UV2], "v": a[Mesh.ARRAY_VERTEX], "n": a[Mesh.ARRAY_NORMAL], "luut": a[Mesh.ARRAY_BONES], "painot": a[Mesh.ARRAY_WEIGHTS], "osa": osa,
		"p": PackedVector3Array(), "pn": PackedVector3Array()}


## Pisteet ja normaalit nykyisessä asennossa.
func _paista(d: Dictionary, sk: Skeleton3D) -> void:
	var mi: MeshInstance3D = d.mi
	var m: Array[Transform3D] = []
	for b in mi.skin.get_bind_count():
		var nimi := mi.skin.get_bind_name(b)
		m.append(sk.get_bone_global_pose(sk.find_bone(nimi) if nimi != &"" else mi.skin.get_bind_bone(b)) * mi.skin.get_bind_pose(b))
	var v: PackedVector3Array = d.v
	var n: PackedVector3Array = d.n
	var luut: PackedInt32Array = d.luut
	var w: PackedFloat32Array = d.painot
	var k := luut.size() / v.size()
	var p := PackedVector3Array()
	var pn := PackedVector3Array()
	p.resize(v.size())
	pn.resize(v.size())
	for i in v.size():
		var s := Vector3.ZERO
		var t := Vector3.ZERO
		for j in k:
			var q := w[i * k + j]
			if q > 0.0:
				var x := m[luut[i * k + j]]
				s += x * v[i] * q
				t += x.basis * n[i] * q
		p[i] = s
		pn[i] = t.normalized()
	d.p = p
	d.pn = pn


## Pisteen etäisyys pinnasta (mm, + = ulkopuolella): lähin kohta lähimmän pisteen kolmioilla. Jos piste on pinnan reunan ohi (yli 2 mm
## sivussa), palautetaan NAN.
func _etaisyys(p: Vector3, b: Dictionary, ib: PackedInt32Array, sade: float) -> float:
	var paras := sade * sade
	var o := -1
	for j in ib:
		var d := p.distance_squared_to(b.p[j])
		if d < paras:
			paras = d
			o = j
	if o < 0:
		return NAN
	var pie := INF
	var tulos := NAN
	for t: int in b.naapurit.get((b.v[o] as Vector3).snapped(Vector3.ONE * 0.0001), []):
		var q := PackedVector3Array()
		var n := Vector3.ZERO
		for e in 3:
			q.append(b.p[b.idx[t + e]])
			n += b.pn[b.idx[t + e]]
		var kn := (q[1] - q[0]).cross(q[2] - q[0]).normalized()
		if kn == Vector3.ZERO:
			continue
		if kn.dot(n) < 0.0:
			kn = -kn
		var h := (p - q[0]).dot(kn)
		var l := p - kn * h
		var bar := Geometry3D.get_triangle_barycentric_coords(l, q[0], q[1], q[2])
		if minf(bar.x, minf(bar.y, bar.z)) < 0.0:  # lähin kohta reunalla
			var r := INF
			var lk := l
			for e in 3:
				var s := Geometry3D.get_closest_point_to_segment(l, q[e], q[(e + 1) % 3])
				if s.distance_to(l) < r:
					r = s.distance_to(l)
					lk = s
			l = lk
		var d := p.distance_to(l)
		if d < pie:
			pie = d
			tulos = NAN if ((p - l) - kn * (p - l).dot(kn)).length() > 0.002 else (p - l).dot(kn) * 1000.0
	return tulos


## Suurin läpimeno (mm): kuinka paljon pisteet (a, ia) ovat pinnan (b, ib) ulkopuolella (merkki 1) tai alla (merkki -1). Negatiivinen =
## pienin rako. Palauttaa [mm, mitattuja pisteitä, pahimman pisteen paikka lepoasennossa].
func _lapi(a: Dictionary, ia: PackedInt32Array, b: Dictionary, ib: PackedInt32Array, sade: float, merkki := 1.0) -> Array:
	var tulos := [-INF, 0, Vector3.ZERO]
	for i in ia:
		var d := _etaisyys(a.p[i], b, ib, sade)
		if not is_nan(d):
			tulos[1] += 1
			if d * merkki > float(tulos[0]):
				tulos[0] = d * merkki
				tulos[2] = a.v[i]
	return tulos


## Ketjun pisteet liivin nahan sisällä (0,5–2,5 mm ulkopinnan alla; syvemmällä ketju on liivin alla ihoa vasten, mikä on oikein).
func _nahassa(a: Dictionary, ia: PackedInt32Array, b: Dictionary, ib: PackedInt32Array) -> Array:
	var tulos := [0.0, 0, Vector3.ZERO]
	for i in ia:
		var d := _etaisyys(a.p[i], b, ib, 0.02)
		if not is_nan(d):
			tulos[1] += 1
			if d < -0.5 and d > -2.5:
				tulos[0] += 1.0
				tulos[2] = a.v[i]
	return tulos


func _asento(c: Node3D, nimi: String, t: float) -> void:
	if c.anim.has_animation(nimi):
		c.play(nimi, 0.0)
		c.anim.seek(t, true)
		c.skeleton.force_update_all_bone_transforms()


## Aurinko kameran takaa vasemmalta: kuvattava puoli on valossa.
func _kuva(nimi: String, kohde: Vector3, suunta: Vector3, etaisyys: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(kohde + suunta.normalized() * etaisyys, kohde, Vector3.UP if absf(suunta.normalized().y) < 0.95 else Vector3.FORWARD)
	sun.global_rotation = Vector3(deg_to_rad(-38), cam.global_rotation.y - deg_to_rad(35), 0)
	for i in 3:
		await get_tree().process_frame
	await Ruutu.kuva(self, out.path_join(nimi + ".png"))
