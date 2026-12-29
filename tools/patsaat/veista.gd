extends Node3D
## Kajaanin pronssipatsaiden veisto: pelin hahmo laitetaan asentoon (IK), kasvot, kädet ja kengät otetaan sen verkosta ja vaatteet,
## hiukset, hatut ja esineet lasketaan vartalon ympärille (vaate.gd) valokuvien mukaan. Valmis verkko tallennetaan
## assets/kajaani/patsaat/<nimi>.res:ään, josta kajaani.gd lataa sen: pelissä ei tarvita hahmoa, luurankoa eikä laskentaa.
## Ajo: tools/testit/aja.sh tscn tools/patsaat/veista.tscn [--vain=leino] [--tallenna]. Verkon etu on +Z, jalkapohjat y = 0.

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Vaate := preload("res://tools/patsaat/vaate.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Merkit := preload("res://tools/patsaat/muistomerkit.gd")

const ETU := Vector3(0, 0, -1)  # hahmon kehys: katse -Z, vasen -X, oikea +X
const VASEN := Vector3(-1, 0, 0)
const OIKEA := Vector3(1, 0, 0)
const RUNKO := ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01"]
const SORMET := ["thumb", "index", "middle", "ring", "pinky"]

var cam: Camera3D
var out := "user://patsaat"
var tallenna := false
var pronssi := StandardMaterial3D.new()
var alku := 0


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif a == "--tallenna":
			tallenna = true
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	_lavastus()
	pronssi.resource_name = "pronssi"
	pronssi.albedo_color = Color(0.36, 0.38, 0.33)
	pronssi.metallic = Looks.PATSAS_METALLI
	pronssi.roughness = Looks.PATSAS_KARHEUS
	pronssi.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tehdyt := 0
	for o: Array in [["leino", leino], ["lonnrot", lonnrot], ["brahe", brahe], ["hyvasti", hyvasti], ["jaakarit", jaakarit],
			["suuriaika", Merkit.suuriaika], ["saattue", Merkit.saattue], ["lippu", Merkit.lippu], ["unkari", Merkit.unkari], ["vapaus", Merkit.vapaus], ["jaakarikivi", Merkit.jaakarikivi], ["sparre", Merkit.sparre],
			["hiljaiset", Merkit.hiljaiset], ["evakko", Merkit.evakko], ["kekkonen", kekkonen]]:
		if vain != "" and not str(o[0]) in vain.split(","):
			continue
		alku = Time.get_ticks_msec()
		var m: Muoto = await (o[1] as Callable).call()
		await _valmis(o[0], m)
		tehdyt += 1
	print("TESTI valmis, patsaita %d, vikoja 0" % tehdyt)
	get_tree().quit(0 if tehdyt > 0 else 1)


func _lavastus() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.66, 0.72, 0.78)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	for o: Array in [[Vector3(-42, 35, 0), 1.0], [Vector3(-12, -60, 0), 0.5], [Vector3(-25, 160, 0), 0.6]]:
		var v := DirectionalLight3D.new()
		v.rotation_degrees = o[0]
		v.light_energy = o[1]
		add_child(v)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true


func _valmis(nimi: String, m: Muoto) -> void:
	var am := _tiivista(m, nimi != "kekkonen")
	var mi := MeshInstance3D.new()
	mi.mesh = am
	for i in am.get_surface_count():
		mi.set_surface_override_material(i, m._jarj[i])
	add_child(mi)
	var bb := am.get_aabb()
	print("PATSAS %s: %d kärkeä, %d kolmiota, koko %s, %d ms" % [nimi, range(am.get_surface_count()).reduce(func(s: int, i: int) -> int: return s + am.surface_get_array_len(i), 0),
		range(am.get_surface_count()).reduce(func(s: int, i: int) -> int: return s + am.surface_get_array_index_len(i) / 3, 0), bb.size.snapped(Vector3.ONE * 0.01), Time.get_ticks_msec() - alku])
	var k := bb.get_center()
	var d := maxf(bb.size.y * 1.06, bb.size.x * 1.65) / (2.0 * tan(deg_to_rad(21.0))) + bb.size.z / 2.0
	for o: Array in [["edesta", Vector3(0, 0.02, 1)], ["viisto", Vector3(0.7, 0.05, 1)], ["viisto2", Vector3(-0.7, 0.05, 1)], ["sivu", Vector3(1, 0.02, 0)], ["takaa", Vector3(0.25, 0.1, -1)]]:
		await _kuva("%s_%s" % [nimi, o[0]], k, o[1], d, 42.0)
	var pk := Vector3(k.x, bb.end.y - 0.17, k.z + 0.02)
	if _paa.has(nimi):
		pk = _paa[nimi]
	for o: Array in [["paa", Vector3(0.25, 0.0, 1)], ["paa_sivu", Vector3(1, 0.05, 0.25)]]:
		await _kuva("%s_%s" % [nimi, o[0]], pk, o[1], 1.0, 38.0)
	await _kuva("%s_rinta" % nimi, pk - Vector3(0, 0.42, 0), Vector3(-0.15, 0.05, 1), 1.35, 42.0)
	mi.queue_free()
	if tallenna:
		DirAccess.make_dir_recursive_absolute("res://assets/kajaani/patsaat")
		var virhe := ResourceSaver.save(am, "res://assets/kajaani/patsaat/%s.res" % nimi, ResourceSaver.FLAG_COMPRESS)
		print("TALLENNUS %s: %d, %d kt" % [nimi, virhe, FileAccess.get_file_as_bytes("res://assets/kajaani/patsaat/%s.res" % nimi).size() / 1024])


var _paa := {}


## Muodon osat indeksoiduiksi pinnoiksi, yksi kutakin materiaalia kohti (pinnan nimi = materiaalin resource_name), tiivis
## tallennusmuoto ja kevyemmät tasot kaukaa katsottuun (meshoptimizer kuten tuoduissa malleissa).
func _tiivista(m: Muoto, jaloilla := true) -> ArrayMesh:
	var im := ImporterMesh.new()
	for mat: Material in m._jarj:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var v: PackedVector3Array = m._osat[mat][0]
		var n: PackedVector3Array = m._osat[mat][1]
		for i in v.size():
			st.set_normal((n[i] * 64.0).round().normalized() if n[i] != Vector3.ZERO else Vector3.UP)
			st.add_vertex((Vector3(v[i].x, maxf(v[i].y, 0.0), v[i].z) if mat == pronssi and jaloilla else v[i]).snapped(Vector3.ONE * 0.0002))
		st.index()
		st.optimize_indices_for_cache()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, null, mat.resource_name, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()


func _kuva(nimi: String, kohde: Vector3, suunta: Vector3, matka: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde, Vector3.UP)
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + ".png"))


# --- Hahmo ---------------------------------------------------------------------------------------------------------

func _hahmo(look: Dictionary, anim := "A_TPose", t := 0.0) -> Node3D:
	var h := Color(0.4, 0.4, 0.4)
	var l := {"shirt": h, "pants": h, "shoes": h, "hair_color": h, "skin": h}
	l.merge(look, true)
	var f := Looks.make(self, l)
	f.play(anim, 0.0)
	f.anim.advance(t)
	f.anim.speed_scale = 0.0
	for i in 2:
		await get_tree().process_frame
	return f


func _asetu(f: Node3D) -> void:
	for i in 3:
		await get_tree().process_frame
	f.refresh_pose()


## Hahmon verkosta luiden luut kolmiot sellaisenaan (kasvot, kädet, kengät), normaalit pehmeinä. Kaikki pinnat (huulet ja kynnet
## ovat omiaan), ja kolmio kuuluu luulle, jonka paino on suurin sen ensimmäisessä kärjessä.
func _osa(m: Muoto, f: Node3D, luut: Array, raja := Callable()) -> void:
	var sk: Skeleton3D = f.skeleton
	var xf := Pose.rel_xf(sk, f)
	var p := PackedVector3Array()
	var tris := PackedInt32Array()
	for mi in sk.get_children():
		if not mi is MeshInstance3D or mi.skin == null or not mi.visible:
			continue
		var nm := str(mi.name)
		if not (nm == "Body" or nm.begins_with("Human_eyebrow") or nm.begins_with("Human_low") or nm.begins_with("Human_shoes")):
			continue
		var mats := {}
		var nimet := {}
		for sf in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(sf)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bi.size() / vs.size()
			var alkuv := p.size()
			var paa := PackedInt32Array()
			for v in vs.size():
				var q := Vector3.ZERO
				var bp := -1.0
				var bb := 0
				for k in per:
					var wk := bw[v * per + k]
					if wk > bp:
						bp = wk
						bb = bi[v * per + k]
					if wk <= 0.0:
						continue
					var b := bi[v * per + k]
					if not mats.has(b):
						mats[b] = Pose._bind_mat(sk, mi.skin, b)
						var bn := str(mi.skin.get_bind_name(b))
						nimet[b] = bn if bn != "" else sk.get_bone_name(mi.skin.get_bind_bone(b))
					q += (mats[b] as Transform3D) * vs[v] * wk
				p.append(xf * q)
				paa.append(bb)
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
			for t in range(0, ix.size(), 3):
				if str(nimet.get(paa[ix[t]], "")) in luut:
					for q in 3:
						tris.append(alkuv + ix[t + q])
	# Sama kohta voi olla verkossa monena kärkenä (UV-sauma): normaalit yhteen paikan mukaan.
	var paikka := {}
	var hyv := PackedInt32Array()
	for i in range(0, tris.size(), 3):
		var a := p[tris[i]]
		var b := p[tris[i + 1]]
		var c := p[tris[i + 2]]
		var fn := (c - a).cross(b - a)
		for q in 3:
			var av := Vector3i((p[tris[i + q]] * 20000.0).round())
			paikka[av] = (paikka.get(av, Vector3.ZERO) as Vector3) + fn
		if raja.is_null() or raja.call((a + b + c) / 3.0):
			hyv.append(i)
	var ov: PackedVector3Array = m._pinta(pronssi)[0]
	var on: PackedVector3Array = m._pinta(pronssi)[1]
	for i in hyv:
		for q in 3:
			var v := p[tris[i + q]]
			ov.append(m.tf * v)
			on.append((m.tf.basis * (paikka[Vector3i((v * 20000.0).round())] as Vector3)).normalized())


## Kengän pohja ja kanta: jalkaterän ääriviiva maahan litistettynä.
func _pohja(m: Muoto, f: Node3D, lr: String, h := 0.022) -> void:
	var pts := Pose.limb_points(f, f, ["foot" + lr, "ball" + lr], 1)
	var ala := INF
	for p in pts:
		ala = minf(ala, p.y)
	var t := PackedVector2Array()
	for p in pts:
		if p.y < ala + 0.05:
			t.append(Vector2(p.x, p.z))
	var h2 := Geometry2D.convex_hull(t)
	h2.remove_at(h2.size() - 1)
	var isompi: PackedVector2Array = Geometry2D.offset_polygon(h2, 0.006, Geometry2D.JOIN_ROUND)[0]
	var r0 := PackedVector3Array()
	var r1 := PackedVector3Array()
	for q in isompi:
		r0.append(Vector3(q.x, ala - 0.004, q.y))
		r1.append(Vector3(q.x, ala + h, q.y))
	m.loft([r0, r1], pronssi)


func _sormiluut(lr: String) -> Array:
	var r := ["hand" + lr]
	for s: String in SORMET:
		for k: String in ["_01", "_02", "_03"]:
			r.append(s + k + lr)
	return r


func _luu(f: Node3D, nimi: String) -> Vector3:
	return f.bone_position(nimi)


func _kasi(f: Node3D, lr: String, kohde: Vector3, kyynar: Vector3, sormet: Vector3, kammen: Vector3, sade := 0.0) -> void:
	f.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kohde, kyynar)
	f.set_ik_orient("arm" + lr, Pose.palm_basis(f, lr, sormet, kammen), 1.0)
	if sade > 0.0:
		var g := Ote.solve(f, lr, sade)
		f.set_grip(lr, g.rots)


func _jalka(f: Node3D, lr: String, nilkka: Vector3, polvi: Vector3) -> void:
	f.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, nilkka, polvi)


# --- Vaatteet hahmon päälle -------------------------------------------------------------------------------------------

## Vaakarenkaat korkeuksilla ys pisteiden pts ympärille; keskipiste on pisteiden laatikon keskellä.
func _vaakaverho(pts: PackedVector3Array, ys: Array, o := {}) -> Vaate.Verho:
	var ak := []
	var ed := Vector3.ZERO
	for y: float in ys:
		if o.has("kesk"):
			ak.append(Vector3(o.kesk.x, y, o.kesk.y))
			continue
		var a := Vector2(INF, INF)
		var b := -a
		for p in pts:
			if absf(p.y - y) < 0.02:
				a = a.min(Vector2(p.x, p.z))
				b = b.max(Vector2(p.x, p.z))
		if a.x < INF:
			ed = Vector3((a.x + b.x) / 2.0, y, (a.y + b.y) / 2.0)
		ak.append(Vector3(ed.x, y, ed.z))
	var oo := {"tangentti": Vector3.UP, "seg": 48}
	oo.merge(o, true)
	return Vaate.verho(pts, ak, ys, ETU, oo)


static func _jako(a: float, b: float, n: int) -> Array:
	var r := []
	for i in n + 1:
		r.append(lerpf(a, b, float(i) / n))
	return r


## Hiha: olan yli vartalon sisältä (kohta s < 0) olkapään kautta ranteeseen (s = 1), kyynärpää on kohdassa 0,5. Laskokset lähtevät
## kyynärtaipeesta vinosti ja loivenevat; suora käsi saa niitä vähän.
func _hiha(f: Node3D, lr: String, vali: float, o := {}) -> Vaate.Verho:
	var pts := Pose.limb_points(f, f, ["upperarm" + lr, "lowerarm" + lr, "clavicle" + lr], 1)
	var a := _luu(f, "upperarm" + lr)
	var b := _luu(f, "lowerarm" + lr)
	var c := _luu(f, "hand" + lr).lerp(b, float(o.get("lyhyt", 0.04)))
	var puoli := 1.0 if lr == "_l" else -1.0
	var sisa := (_luu(f, "spine_03") - a) * Vector3(1, 0, 1)
	sisa = a + sisa.normalized() * 0.11 + Vector3(0, -0.03, 0)
	var taive_k := clampf((b - a).angle_to(c - b) / 1.3, 0.25, 1.6)
	var r := Vaate.raaja(a, b, c, 34, 0.2 + 0.12 * taive_k)
	var ak := []
	var s := []
	for i in 5:  # olan kaari: vartalon sisältä sivulle ja käsivarren suuntaan
		var t := i / 5.0
		var yli := a.lerp(b, 0.3)
		ak.append(sisa.lerp(a, t).lerp(a.lerp(yli, t), t))
		s.append(lerpf(-0.12, 0.15, t))
	for i in r[0].size():
		if r[1][i] > 0.16:
			ak.append(r[0][i])
			s.append(r[1][i])
	var las: float = o.get("laskos", 0.006)
	var suu: float = o.get("suu", 0.008)
	taive_k = minf(taive_k, 1.0)
	return Vaate.verho(pts, ak, s, o.get("etu", ETU), {"seg": 32, "kupera": 0.9, "viipale": 0.024, "silota": 4, "max_r": float(o.get("max_r", 0.1)),
		"sade": func(_a: float, k: float, sa: float) -> float: return lerpf(sa, minf(sa, 0.031 + vali * 0.5 + suu), smoothstep(0.78, 0.98, k)),
		"vali": func(ast: float, k: float) -> float:
			var x := deg_to_rad(ast) * puoli
			var taive := exp(-pow((k - 0.5) / 0.13, 2.0)) * taive_k
			var ranne := exp(-pow((k - 0.92) / 0.08, 2.0)) * 0.6
			var olka := exp(-pow((k - 0.2) / 0.12, 2.0)) * 0.35
			var v1 := 1.0 - absf(sin(k * 19.0 + 1.1 * sin(x + 0.6)))
			var v2 := 1.0 - absf(sin(k * 11.0 - x * 0.5 + 0.4))
			return vali + las * (1.6 * v1 * (taive + ranne) + 1.4 * v2 * olka - 0.5 * taive) + suu * smoothstep(0.8, 1.0, k)})


func _lahje(f: Node3D, lr: String, vali: float, o := {}) -> Vaate.Verho:
	var pts := Pose.limb_points(f, f, ["thigh" + lr, "calf" + lr] + ([] if o.get("istuu", false) else ["pelvis"]), 1)
	var a := _luu(f, "thigh" + lr)
	var b := _luu(f, "calf" + lr)
	var c := _luu(f, "foot" + lr)
	var puoli := -1.0 if lr == "_l" else 1.0
	var rajattu := PackedVector3Array()
	var kesk := _luu(f, "pelvis").x
	for p in pts:
		if (p.x - kesk) * puoli > -0.015:
			rajattu.append(p)
	c = b.lerp(c, float(o.get("loppu", 1.0)))
	var r := Vaate.raaja(a, b, c, int(o.get("k", 30)))
	var las: float = o.get("laskos", 0.006)
	var suu: float = o.get("suu", 0.012)
	var lisa := {}
	if o.has("sade"):
		lisa.sade = func(ast: float, q: float, sa: float) -> float: return o.sade.call(ast * puoli, q, sa)
	lisa.merge({"seg": 30, "kupera": 0.8, "viipale": 0.025, "silota": 3, "max_r": 0.11 if o.get("istuu", false) else 0.19,
		"vali": func(ast: float, s: float) -> float:
			var polvi := exp(-pow((s - 0.52) / 0.09, 2.0))
			var nilkka := exp(-pow((s - 0.95) / 0.09, 2.0))
			var x := deg_to_rad(ast) * puoli
			if o.has("muoto"):
				return vali + (o.muoto as Callable).call(ast * puoli, s)
			var v1 := 1.0 - absf(sin(s * 25.0 + 1.0 * sin(x + 0.6)))
			var v2 := 1.0 - absf(sin(s * 13.0 + x * 0.5))
			return vali + las * (1.5 * v1 * (0.6 * polvi + nilkka) + 0.8 * v2 * exp(-pow((s - 0.12) / 0.12, 2.0))) + suu * smoothstep(0.6, 1.0, s) - 0.06 * smoothstep(0.09, 0.0, s)})
	return Vaate.verho(rajattu, r[0], r[1], o.get("etu", ETU), lisa)


## Säären muoto polvesta (s = 0,5) nilkkaan (1,0): pohje takana. Pelihahmon housunlahje on suora putki, josta muoto ei näy.
static func _saari(ast: float, s: float, lisa := 0.0) -> float:
	var x := deg_to_rad(ast)
	var pohje := exp(-pow((s - 0.68) / 0.12, 2.0))
	var r := lerpf(0.058, 0.04, smoothstep(0.6, 0.97, s)) + 0.012 * pohje - 0.02 * cos(x) * pohje * (1.0 if cos(x) < 0.0 else 0.2)
	return r + lisa


## Tukka pään ympärille: raja = Callable(aste) -> hiusrajan korkeuskulma pään keskeltä (asteita, negatiivinen = alas niskaan),
## paksuus = Callable(aste, korkeus 0..1) -> m. Hiukset laskeutuvat hiusrajan alla suoraan alas.
func _tukka(m: Muoto, f: Node3D, raja: Callable, paksuus: Callable, o := {}) -> Dictionary:
	var pts := Pose.limb_points(f, f, ["Head"], 1)
	var bb := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		bb = bb.expand(p)
	var c := Vector3(bb.get_center().x, bb.end.y - 0.105, bb.position.z + bb.size.z * 0.56)
	c += o.get("siirto", Vector3.ZERO)
	var korva := bb.size.x / 2.0 - 0.018  # korvat pois kallon pinnasta
	var kallo := PackedVector3Array()
	for p in pts:
		if absf(p.x - c.x) < korva and p.y > c.y - 0.06:
			kallo.append(p - c)
	var seg: int = o.get("seg", 72)
	var riv: int = o.get("riv", 26)
	var sade := func(d: Vector3) -> float:
		var paras := 0.0
		var w := 0.0
		for p: Vector3 in kallo:
			var l := p.length()
			var k := p.dot(d) / l
			if k > 0.985:
				var q := pow((k - 0.985) / 0.015, 2.0)
				paras += l * q
				w += q
		return paras / w if w > 0.0 else 0.09
	var g := []
	for i in riv + 1:
		var v := float(i) / riv
		var r := PackedVector3Array()
		for j in seg:
			var ast := 360.0 * j / seg
			if ast > 180.0:
				ast -= 360.0
			var a := deg_to_rad(ast)
			var e0: float = raja.call(ast)
			var e := lerpf(e0, 90.0, v) if v < 1.0 else 90.0
			var vaaka := ETU * cos(a) + VASEN * sin(a)
			var er := deg_to_rad(maxf(e, -4.0))
			var d := vaaka * cos(er) + Vector3.UP * sin(er)
			var sa: float = sade.call(d) + (paksuus.call(ast, v) as float)
			var p := c + d * sa
			if e < -4.0:
				p.y -= sa * tan(deg_to_rad(-4.0 - e))
				p += vaaka * float((o.get("ulos", func(_a: float, _e: float) -> float: return 0.0) as Callable).call(ast, e))
			r.append(p)
		g.append(r)
	# Reuna sisään päin, jottei tukan alta näy läpi.
	var reuna := PackedVector3Array()
	for p: Vector3 in g[0]:
		var q := c + (p - c) * 0.86
		q.y = p.y + 0.004
		reuna.append(q)
	g.push_front(reuna)
	m.hila(g, pronssi, false, 55.0)
	return {"c": c, "bb": bb, "renkaat": g}


## Valmiiden vaatteiden pisteet päällimmäisen vaatteen pohjaksi: takki jää aina housujen ja viitta takin ulkopuolelle.
func _kankaasta(verhot: Array, y_min := -INF, y_max := INF) -> PackedVector3Array:
	var o := PackedVector3Array()
	for v: Vaate.Verho in verhot:
		for r: PackedVector3Array in v.renkaat:
			for p in r:
				if p.y > y_min and p.y < y_max:
					o.append(p)
	return o


## Paidan kauluksen kärjet, solmion solmu ja lapa V-aukossa.
func _solmio(m: Muoto, v: Vaate.Verho, yla: float, ala: float) -> void:
	for sx: float in [-1.0, 1.0]:
		Vaate.laatta(m, v, [Vector2(sx * 6, yla + 0.03), Vector2(sx * 40, yla + 0.045), Vector2(sx * 36, yla + 0.01), Vector2(sx * 20, yla - 0.035)], 0.01, pronssi)
	Vaate.laatta(m, v, [Vector2(-9, yla + 0.012), Vector2(9, yla + 0.012), Vector2(6, yla - 0.03), Vector2(-6, yla - 0.03)], 0.014, pronssi)
	Vaate.nauha(m, v, [Vector2(0, yla - 0.028), Vector2(0, (yla + ala) / 2.0), Vector2(0, ala)], func(t: float) -> float: return lerpf(0.032, 0.055, t), 0.007, pronssi)


## Vyö takin ympäri korkeudella y ja solki edessä.
func _vyo(m: Muoto, v: Vaate.Verho, y: float, lev: float, solki := true, pak := 0.009) -> void:
	var pol := []
	for i in 24:
		pol.append(Vector2(i * 15.0, y))
	pol.append(Vector2(360.0, y))
	Vaate.nauha(m, v, pol, lev, pak, pronssi, 2, true)
	if solki:
		Vaate.laatta(m, v, [Vector2(-11, y + lev * 0.62), Vector2(11, y + lev * 0.62), Vector2(11, y - lev * 0.62), Vector2(-11, y - lev * 0.62)], pak + 0.006, pronssi, 3, 3)


## Läpällinen paikkatasku: keskikulma, yläreunan korkeus, leveys asteina ja korkeus.
func _tasku(m: Muoto, v: Vaate.Verho, a: float, y: float, da: float, h: float) -> void:
	Vaate.laatta(m, v, [Vector2(a - da, y), Vector2(a + da, y), Vector2(a + da, y - h), Vector2(a - da, y - h)], 0.006, pronssi)
	Vaate.laatta(m, v, [Vector2(a - da * 1.06, y + 0.008), Vector2(a + da * 1.06, y + 0.008), Vector2(a + da * 1.04, y - h * 0.3), Vector2(a, y - h * 0.42)], 0.011, pronssi)
	Vaate.laatta(m, v, [Vector2(a - da * 1.06, y + 0.008), Vector2(a, y + 0.008), Vector2(a, y - h * 0.42), Vector2(a - da * 1.04, y - h * 0.3)], 0.011, pronssi)
	Vaate.nappi(m, v, Vector2(a, y - h * 0.27), 0.008, 0.013, pronssi)


## Pukeutuminen vyötäröstä alas: kengät ja lahkeet (o kuten _lahje) tai saappaat (varsi = Vector2(ylä, ala) osuutena säärestä).
func _jalat(m: Muoto, f: Node3D, o := {}, saapas := false) -> Array[Vaate.Verho]:
	var r: Array[Vaate.Verho] = []
	for lr: String in ["_l", "_r"]:
		_osa(m, f, ["foot" + lr, "ball" + lr, "ball_leaf" + lr])
		_pohja(m, f, lr, 0.026 if saapas else 0.022)
		var oo := o.duplicate()
		if saapas:
			oo.sade = func(_a: float, q: float, sa: float) -> float: return lerpf(sa, minf(sa, 0.066), smoothstep(0.52, 0.64, q))
		var l := _lahje(f, lr, 0.012 if saapas else 0.016, oo)
		r.append(l)
		Vaate.kangas(m, l, pronssi, 0.0, 0.012)
		if saapas:
			var a := _luu(f, "calf" + lr)
			var b := _luu(f, "foot" + lr)
			var rr := Vaate.raaja(a.lerp(b, 0.16), a.lerp(b, 0.6), b.lerp(a, -0.12), 18)
			var jalka := Pose.limb_points(f, f, ["foot" + lr], 1)
			Vaate.kangas(m, Vaate.verho(jalka, rr[0], rr[1], ETU, {"seg": 32, "tangentti": Vector3.UP if absf((a - b).normalized().y) > 0.85 else Vector3.ZERO, "sade": func(ast: float, q: float, _sa: float) -> float:
				var nil := exp(-pow((q - 0.93) / 0.07, 2.0))
				return _saari(ast, lerpf(0.58, 1.03, q), 0.018) + 0.004 * smoothstep(0.03, 0.0, q) + 0.005 * nil * (1.0 - absf(sin(q * 40.0 + 0.9 * sin(deg_to_rad(ast)))))}), pronssi, 0.009, 0.0)
	return r


## Hihan kangas ja suun pohja: ranteen ja kankaan väli ei näy onttona.
func _hihansuu(m: Muoto, h: Vaate.Verho) -> void:
	Vaate.kangas(m, h, pronssi, 0.0, 0.01)
	var r: PackedVector3Array = (h.renkaat[-2] as PackedVector3Array).duplicate()
	var k := Muoto._keski(r)
	for j in r.size():
		r[j] = k + (r[j] - k) * 0.96
	m.kansi(r, Muoto._keski(h.renkaat[-1]) - k, pronssi)


func _kadet(m: Muoto, f: Node3D, vali := 0.013, o := {}) -> Array[Vaate.Verho]:
	var r: Array[Vaate.Verho] = []
	for lr: String in ["_l", "_r"]:
		_osa(m, f, _sormiluut(lr))
		var h := _hiha(f, lr, vali, o)
		r.append(h)
		_hihansuu(m, h)
	return r


## Takki, pusero tai nuttu: ala = helman korkeus lantiosta, helma = levitys, vyo = kurouma vyötäröllä.
func _takki(m: Muoto, f: Node3D, lahkeet: Array, o := {}) -> Vaate.Verho:
	var pv := _luu(f, "pelvis")
	var nk := _luu(f, "neck_01")
	var pts := PackedVector3Array()
	if o.get("istuu", false):  # istuvan takin helma ei kierrä reisiä
		for p in Pose.limb_points(f, f, RUNKO, 1):
			if p.z > pv.z - 0.15:
				pts.append(p)
	else:
		pts = Pose.limb_points(f, f, RUNKO + ["thigh_l", "thigh_r"], 1)
	var ala: float = pv.y + float(o.get("ala", -0.14))
	pts.append_array(_kankaasta(lahkeet, ala - 0.08, pv.y + 0.06))
	var ys := _jako(ala, nk.y - 0.14, int(o.get("rivit", 30))) + _jako(nk.y - 0.125, nk.y + 0.025, 12)
	var vali: float = o.get("vali", 0.017)
	var helma: float = o.get("helma", 0.022)
	var lisa: Callable = o.get("lisa", func(_a: float, _y: float) -> float: return 0.0)
	var vyo: float = o.get("vyotaro", 0.0)
	var v := _vaakaverho(pts, ys, {"kupera": float(o.get("kupera", 0.85)), "seg": int(o.get("seg", 60)),
		"sade": func(_a: float, y: float, sa: float) -> float:
			sa -= vyo * exp(-pow((y - pv.y - 0.1) / 0.07, 2.0))
			return lerpf(sa, minf(sa, 0.086), smoothstep(nk.y - 0.055, nk.y + 0.005, y)),
		"vali": func(ast: float, y: float) -> float:
		return vali + helma * smoothstep(pv.y + 0.12, ala, y) + lisa.call(ast, y) \
			+ float(o.get("poimu", 0.0015)) * sin(y * 24.0 + 1.2 * sin(deg_to_rad(ast) * 2.0)) * (1.0 - smoothstep(nk.y - 0.25, nk.y - 0.1, y))})
	Vaate.kangas(m, v, pronssi, 0.014, 0.0)
	# Kaulan juuri umpeen kauluksen sisällä.
	var kk := Vector3.ZERO
	for q in (v.renkaat[-1] as PackedVector3Array):
		kk += q / v.n
	m.loft([Muoto.soikio(kk - Vector3(0, 0.03, 0), Vector3(0.078, 0, 0), Vector3(0, 0, 0.078), 20), Muoto.soikio(kk + Vector3(0, 0.002, 0), Vector3(0.079, 0, 0), Vector3(0, 0, 0.079), 20)], pronssi)
	return v


## Sotilaan tai siviilin lyhyt tukka: hiusraja otsalla, korvien yli ja niskassa; uurteet kampauksen suuntaan.
func _lyhyt_tukka(m: Muoto, f: Node3D, otsa := 40.0, pak := 0.012, suunta := 1.0, uurre := 0.0016) -> Dictionary:
	return _tukka(m, f, func(a: float) -> float:
			var k := absf(a)
			if k < 50.0:
				return lerpf(otsa, otsa - 9.0, smoothstep(0.0, 50.0, k))
			if k < 112.0:
				return lerpf(otsa - 9.0, 6.0, smoothstep(50.0, 74.0, k))
			return lerpf(6.0, -28.0, smoothstep(112.0, 138.0, k)),
		func(a: float, v: float) -> float:
			var x := deg_to_rad(a)
			return -0.004 + (pak + 0.004) * smoothstep(0.0, 0.34, v) + uurre * smoothstep(0.02, 0.2, v) * sin(x * 26.0 * (1.0 - v * 0.5) + v * 9.0 * suunta) * (1.0 - smoothstep(0.55, 0.95, v)) + pak * 0.35 * smoothstep(60.0, 0.0, absf(a - 15.0 * suunta)) * sin(PI * clampf(v * 1.4, 0.0, 1.0)))


## Takin avoin kaulus: V-aukko yla -> ala (korkeudet), kaula-aukon puolikulma alhaalla a0, käänteen leveys lev. Aukossa paidanrinta.
func _kaulus(m: Muoto, v: Vaate.Verho, yla: float, ala: float, a0: float, lev: float) -> void:
	for sx: float in [-1.0, 1.0]:
		var pol := []
		for i in 9:
			var t := i / 8.0
			pol.append(Vector2(sx * lerpf(62.0, a0, pow(t, 0.62)), lerpf(yla, ala, t)))
		Vaate.nauha(m, v, pol, func(t: float) -> float: return lev * (0.55 + 0.75 * sin(PI * clampf(t * 0.86 + 0.12, 0.0, 1.0))) * (1.0 - smoothstep(0.86, 1.0, t) * 0.8), 0.009, pronssi, 4)
	# Niskakaulus.
	var nis := []
	for i in 13:
		nis.append(Vector2(62.0 + i * (236.0 / 12.0), yla + 0.008 * sin(PI * i / 12.0)))
	Vaate.nauha(m, v, nis, 0.05, 0.012, pronssi, 2)


# --- Eino Leino (Alpo ja Nina Sailo 1980) --------------------------------------------------------------------------------

func leino() -> Muoto:
	var m := Muoto.new()
	m.tf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var f := await _hahmo({"height": 1.85, "bulk": 0.1})
	var hp := _luu(f, "Head")
	var sl := _luu(f, "upperarm_l")
	var sr := _luu(f, "upperarm_r")
	print("LEINO luut: pää %s olka %s %s reisi %s nilkka %s" % [hp, sl, sr, _luu(f, "thigh_l"), _luu(f, "foot_l")])
	f.set_override("Head", Vector3.RIGHT, -0.12)
	# Oikea käsi kynää pidellen poskella, vasen kannattaa vihkoa rinnan edessä kämmen kirjoittajaan päin.
	_kasi(f, "_r", hp + Vector3(0.13, -0.15, -0.23), sr + Vector3(0.16, -0.6, 0.0), Vector3(-0.25, 1, 0.1), Vector3(-0.6, 0, 0.8), 0.02)
	_kasi(f, "_l", Vector3(-0.12, sl.y - 0.13, sl.z - 0.29), sl + Vector3(-0.16, -0.6, 0.0), Vector3(0.1, 1, 0.0), Vector3(0.15, 0, 1))
	var nl := _luu(f, "foot_l")
	var nr := _luu(f, "foot_r")
	_jalka(f, "_r", nr + Vector3(0.0, 0.0, -0.05), nr + Vector3(0.05, 0.5, -1.0))
	_jalka(f, "_l", nl + Vector3(-0.02, 0.0, 0.03), nl + Vector3(-0.12, 0.5, -1.0))
	await _asetu(f)
	_osa(m, f, ["Head", "neck_01"])
	var lahkeet: Array[Vaate.Verho] = []
	for lr: String in ["_l", "_r"]:
		_osa(m, f, ["foot" + lr, "ball" + lr, "calf" + lr], func(p: Vector3) -> bool: return p.y < 0.16)
		_pohja(m, f, lr)
		lahkeet.append(_lahje(f, lr, 0.016, {"laskos": 0.007, "suu": 0.004, "loppu": 1.03}))
		Vaate.kangas(m, lahkeet[-1], pronssi, 0.0, 0.012)
	var hihat := _kadet(m, f, 0.015)
	# Takki lantiolle, kaksirivinen.
	var pv := _luu(f, "pelvis")
	var nk := _luu(f, "neck_01")
	var takki := _takki(m, f, lahkeet, {"ala": -0.14, "vali": 0.017, "helma": 0.024, "vyotaro": 0.008, "poimu": 0.003})
	# Paita ja solmio V-aukossa, iso kaksirivinen kaulus, napit ja taskut.
	_kaulus(m, takki, nk.y + 0.02, nk.y - 0.27, 4.0, 0.075)
	_solmio(m, takki, nk.y - 0.03, nk.y - 0.25)
	for o: Vector2 in [Vector2(-20, nk.y - 0.33), Vector2(20, nk.y - 0.33), Vector2(-19, nk.y - 0.43), Vector2(19, nk.y - 0.43)]:
		Vaate.nappi(m, takki, o, 0.012, 0.005, pronssi)
	Vaate.nauha(m, takki, [Vector2(16, nk.y - 0.27), Vector2(17, pv.y), Vector2(14, pv.y - 0.135)], 0.006, 0.006, pronssi)
	for sx: float in [-1.0, 1.0]:
		Vaate.laatta(m, takki, [Vector2(sx * 38, pv.y + 0.03), Vector2(sx * 66, pv.y + 0.045), Vector2(sx * 66, pv.y - 0.005), Vector2(sx * 38, pv.y - 0.02)], 0.006, pronssi)
	# Vihko vasemmassa kädessä kämmenen ja kirjoittajan välissä.
	var hl := _luu(f, "middle_01_l")
	var perus := m.tf
	m.tf = perus * Transform3D(Basis(Vector3.RIGHT, 0.16) * Basis(Vector3.UP, PI / 2.0 + 0.1), hl + Vector3(0.0, 0.0, 0.034))
	m.levy(Muoto.pyorista([Vector2(-0.075, -0.075), Vector2(0.075, -0.075), Vector2(0.075, 0.125), Vector2(-0.075, 0.125)], 0.006), 0.008, 0.003, pronssi)
	m.tf = perus
	# Tuuhea, taakse kammattu ja kihara tukka korvien päältä niskaan.
	_tukka(m, f, func(a: float) -> float:
			var k := absf(a)
			return lerpf(41.0, 30.0, smoothstep(0.0, 42.0, k)) if k < 42.0 else lerpf(30.0, -42.0, smoothstep(42.0, 78.0, k)),
		func(a: float, v: float) -> float:
			var k := absf(a)
			var x := deg_to_rad(a)
			var kihara := sin(x * 9.0 + 2.2 * sin(v * 13.0)) * sin(v * 21.0 + 1.7 * sin(x * 5.0))
			var sivu := smoothstep(45.0, 80.0, k)
			kihara *= 1.0 - smoothstep(0.7, 0.97, v)
			return lerpf(-0.002, 0.012, sivu) + lerpf(0.026, 0.016, sivu) * smoothstep(0.0, 0.22, v) + 0.02 * sivu * (1.0 - smoothstep(0.5, 0.9, v)) + kihara * lerpf(0.004, 0.009, sivu) + 0.0025 * sin(x * 38.0 + 5.0 * sin(v * 7.0)) * (1.0 - smoothstep(0.6, 0.95, v)) * smoothstep(0.0, 0.1, v),
		{"ulos": func(_a: float, e: float) -> float: return 0.012 * sin(deg_to_rad(-e) * 4.0)})
	# Viitta hartioilta pohkeisiin: oikea reuna jää käsivarren taakse, vasen tulee olkavarren yli eteen ja laskeutuu poimuina.
	var vp := Pose.limb_points(f, f, RUNKO + ["upperarm_l", "thigh_l", "thigh_r", "calf_l", "calf_r"], 1)
	vp.append_array(_kankaasta([takki, lahkeet[0], lahkeet[1]]))
	for i in hihat[0].renkaat.size():  # vasen käsivarsi jää viitan alle kyynärpäähän asti
		if hihat[0].s[i] < 0.6:
			vp.append_array(hihat[0].renkaat[i])
	var vys := _jako(nk.y + 0.012, nk.y - 0.14, 11) + _jako(nk.y - 0.17, 0.27, 34)
	var muisti := {}
	var vv := _vaakaverho(vp, vys, {"seg": 72, "kupera": 1.0, "silota": 4, "kesk": Vector2(pv.x, pv.z), "sade": func(a: float, y: float, sa: float) -> float:
		var k := int(roundf(a))
		var r: float = sa + 0.012
		r = lerpf(r, minf(r, 0.106), smoothstep(nk.y - 0.05, nk.y + 0.005, y))
		if muisti.has(k) and y < nk.y - 0.2:
			r = maxf(r, float(muisti[k]) * 0.994)
		muisti[k] = r
		return r})
	Vaate.viitta(m, vv, vys, func(y: float) -> Vector2:
			var t := inverse_lerp(nk.y, 0.27, y)
			var vas := lerpf(66.0, 44.0, smoothstep(0.02, 0.16, t)) - 14.0 * smoothstep(0.3, 1.0, t) + 5.0 * sin(t * 17.0) * smoothstep(0.3, 0.6, t)
			var oik := lerpf(290.0, 243.0, smoothstep(0.015, 0.09, t)) + 26.0 * smoothstep(0.32, 0.8, t) + 3.0 * sin(t * 11.0)
			return Vector2(vas, oik),
		func(a: float, y: float) -> float:
			var t := inverse_lerp(nk.y - 0.15, 0.27, y)
			return 0.004 + 0.022 * smoothstep(0.0, 0.7, t) * sin(deg_to_rad(a) * 8.0 + 1.2 * sin(t * 4.0)),
		0.016, pronssi)
	f.queue_free()
	_paa["leino"] = m.tf * (hp + Vector3(0, 0.06, 0))
	return m


# --- Elias Lönnrot (Mauno Oittinen 1942) ------------------------------------------------------------------------------------

func lonnrot() -> Muoto:
	var m := Muoto.new()
	m.tf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var f := await _hahmo({"height": 1.84, "bulk": -0.15})
	var reisi := _luu(f, "thigh_l").distance_to(_luu(f, "calf_l"))
	var lonkka := _luu(f, "thigh_l")
	var istuin := 0.47  # istuinlaatan yläpinta
	f.lantio_siirto = Vector3(0, istuin + 0.105 - lonkka.y, 0.1)
	var hz: float = lonkka.z + 0.1
	_jalka(f, "_r", Vector3(0.115, 0.1, hz - reisi + 0.03), Vector3(0.12, 0.9, hz - 2.0))
	_jalka(f, "_l", Vector3(-0.15, 0.1, hz - reisi - 0.05), Vector3(-0.16, 0.9, hz - 2.0))
	f.set_override("Head", Vector3.UP, -0.12)
	var sl: Vector3 = _luu(f, "upperarm_l") + f.lantio_siirto
	var sr: Vector3 = _luu(f, "upperarm_r") + f.lantio_siirto
	_kasi(f, "_r", Vector3(0.09, istuin + 0.245, hz - 0.24), sr + Vector3(0.4, -0.5, 0.1), Vector3(-0.55, -0.12, -0.8), Vector3(-0.1, -1, 0.1), 0.07)
	_kasi(f, "_l", Vector3(-0.16, istuin + 0.33, hz - 0.3), sl + Vector3(-0.45, -0.4, 0.1), Vector3(-0.1, -0.3, -0.95), Vector3(0.0, -1, 0.3), 0.07)
	await _asetu(f)
	var pv := _luu(f, "pelvis")
	_osa(m, f, ["Head", "neck_01"])
	var lahkeet := _jalat(m, f, {"laskos": 0.004, "suu": 0.0, "loppu": 0.95, "istuu": true, "sade": func(_a: float, q: float, sa: float) -> float: return lerpf(sa, minf(sa, 0.068), smoothstep(0.55, 0.8, q))})
	for v: Vaate.Verho in lahkeet:  # käänteet lahkeen suussa
		var kaa := []
		for i in 25:
			kaa.append(Vector2(i * 15.0, 0.965))
		Vaate.nauha(m, v, kaa, 0.05, 0.007, pronssi, 2, true)
	_kadet(m, f, 0.018, {"laskos": 0.004, "suu": 0.012})
	var nk := _luu(f, "neck_01")
	var takki := _takki(m, f, [], {"ala": -0.09, "vali": 0.02, "helma": 0.012, "poimu": 0.001, "istuu": true})
	_kaulus(m, takki, nk.y + 0.02, nk.y - 0.36, 7.0, 0.095)
	# Liivi, liivin napit ja solmuke.
	Vaate.nauha(m, takki, [Vector2(0, nk.y - 0.12), Vector2(0, nk.y - 0.36)], 0.012, 0.004, pronssi)
	for k in 4:
		Vaate.nappi(m, takki, Vector2(5, nk.y - 0.17 - k * 0.055), 0.008, 0.007, pronssi)
	var rp := takki.piste(0, nk.y - 0.03) + ETU * 0.012
	for sx: float in [-1.0, 1.0]:
		m.loft([Muoto.soikio(rp + Vector3(sx * 0.004, 0, 0), Vector3(0, 0.013, 0), Vector3(0, 0, 0.01), 12), Muoto.soikio(rp + Vector3(sx * 0.035, 0.004, 0.004), Vector3(0, 0.024, 0), Vector3(0, 0, 0.013), 12), Muoto.soikio(rp + Vector3(sx * 0.058, -0.004, 0.014), Vector3(0, 0.021, 0), Vector3(0, 0, 0.008), 12)], pronssi)
	m.loft([Muoto.soikio(rp + Vector3(0, 0.017, 0), Vector3(0.013, 0, 0), Vector3(0, 0, 0.013), 12), Muoto.soikio(rp + Vector3(0, 0, -0.004), Vector3(0.017, 0, 0), Vector3(0, 0, 0.017), 12), Muoto.soikio(rp + Vector3(0, -0.017, 0), Vector3(0.013, 0, 0), Vector3(0, 0, 0.013), 12)], pronssi)
	var kau := _vaakaverho(Pose.limb_points(f, f, ["neck_01"], 1), _jako(nk.y - 0.01, nk.y + 0.055, 5), {"seg": 32, "kupera": 1.0, "vali": 0.009, "max_r": 0.085})
	Vaate.kangas(m, kau, pronssi, 0.0, 0.008)
	# Takin liepeet reisien yli jakkaran sivuille.
	for lr: String in ["_l", "_r"]:
		var puoli := 1.0 if lr == "_l" else -1.0
		var a := _luu(f, "thigh" + lr)
		var b := _luu(f, "calf" + lr)
		var ak := []
		var ks := []
		for i in 17:
			var t := lerpf(-0.22, 0.8, i / 16.0)
			ak.append(a.lerp(b, t))
			ks.append(t)
		var lp := _kankaasta([lahkeet[0 if lr == "_l" else 1]])
		lp.append_array(Pose.limb_points(f, f, ["thigh" + lr], 1))
		var alas := a.y - istuin
		var li := Vaate.verho(lp, ak, ks, Vector3.UP, {"seg": 40, "kupera": 1.0, "viipale": 0.03, "silota": 4, "max_r": 0.15, "oletus": 0.1, "tangentti": (b - a).normalized(),
			"sade": func(ast: float, q: float, sa: float) -> float:
				var u := ast * puoli
				var x := deg_to_rad(u)
				var ulko := 0.135 + 0.02 * q + 0.008 * sin(q * 16.0)
				var ala := alas + 0.01 + 0.075 * smoothstep(0.1, 0.8, q) + 0.01 * sin(q * 13.0)
				var laatikko := pow(pow(maxf(sin(x), 0.0) / ulko, 4.0) + pow(maxf(-cos(x), 0.0) / ala, 4.0) + 0.001, -0.25)
				return lerpf(sa + 0.012, maxf(sa + 0.012, minf(laatikko, 0.24)), smoothstep(35.0, 95.0, u) * (1.0 - smoothstep(165.0, 180.0, u)))})
		Vaate.kangas(m, li, pronssi, 0.0, 0.016)
	# Sileä, jakaukselta korvien yli leualle laskeutuva tukka.
	_tukka(m, f, func(a: float) -> float:
			var k := absf(a)
			return lerpf(41.0, 32.0, smoothstep(0.0, 45.0, k)) if k < 45.0 else lerpf(32.0, -40.0, smoothstep(45.0, 80.0, k)),
		func(a: float, v: float) -> float:
			var k := absf(a)
			var x := deg_to_rad(a)
			var sivu := smoothstep(45.0, 80.0, k)
			var jakaus := 0.006 * exp(-pow((a - 22.0) / 6.0, 2.0)) * (1.0 - smoothstep(0.5, 0.9, v))
			return lerpf(-0.004, 0.012, sivu) + lerpf(0.018, 0.012, sivu) * smoothstep(0.0, lerpf(0.45, 0.25, sivu), v) + 0.01 * sivu * (1.0 - smoothstep(0.4, 0.9, v)) - jakaus \
				+ 0.0018 * sin(x * 30.0 + v * 6.0) * (1.0 - smoothstep(0.6, 0.95, v)) * smoothstep(0.0, 0.08, v),
		{"ulos": func(_a: float, e: float) -> float: return 0.014 * sin(PI * smoothstep(-8.0, -44.0, e))})
	# Kirja pystyssä vasemman polven päällä käden alla.
	var perus := m.tf
	var kasi := (_luu(f, "middle_02_l") + _luu(f, "ring_02_l")) / 2.0
	var polvi := _luu(f, "calf_l")
	var ky := polvi.y + 0.07
	m.tf = perus * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.12), Vector3(kasi.x, ky, kasi.z))
	var kh := maxf(kasi.y - 0.018 - ky, 0.12)
	m.levy(Muoto.pyorista([Vector2(-0.1, 0.0), Vector2(0.1, 0.0), Vector2(0.1, kh), Vector2(-0.1, kh)], 0.004), 0.024, 0.003, pronssi)
	m.levy([Vector2(-0.092, 0.006), Vector2(0.104, 0.006), Vector2(0.104, kh - 0.006), Vector2(-0.092, kh - 0.006)], 0.017, 0.001, pronssi)
	m.tf = perus
	# Jakkara: paksu istuinlaatta ja ulospäin kaartuvat levyjalat.
	var iy := istuin
	m.tf = perus * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 0, hz + 0.0))
	m.levy(Muoto.pyorista([Vector2(-0.22, iy - 0.085), Vector2(0.22, iy - 0.085), Vector2(0.22, iy), Vector2(-0.22, iy)], 0.012), 0.26, 0.01, pronssi)
	for sz: float in [-1.0, 1.0]:
		var ul := []
		for i in 9:
			var t := i / 8.0
			ul.append(Vector2(sz * (0.185 - 0.045 * sin(PI * t * 0.8) + 0.05 * t * t), lerpf(iy - 0.08, 0.0, t)))
		for i in 9:
			var t := 1.0 - i / 8.0
			ul.append(Vector2(sz * (0.1 - 0.04 * sin(PI * t * 0.8) + 0.03 * t * t), lerpf(iy - 0.08, 0.0, t)))
		m.levy(ul, 0.235, 0.006, pronssi)
	m.tf = perus
	f.queue_free()
	_paa["lonnrot"] = m.tf * (_luu(f, "Head") + Vector3(0, 0.06, 0))
	return m


# --- Pietari Brahe (Yrjö Liipola 1954) ----------------------------------------------------------------------------------------

func brahe() -> Muoto:
	var m := Muoto.new()
	m.tf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	var f := await _hahmo({"height": 1.85, "bulk": 0.35, "belly": 0.3, "beard": true})
	var pv := _luu(f, "pelvis")
	var sl := _luu(f, "upperarm_l")
	var sr := _luu(f, "upperarm_r")
	var nl := _luu(f, "foot_l")
	var nr := _luu(f, "foot_r")
	_jalka(f, "_r", nr + Vector3(0.05, 0, 0.02), nr + Vector3(0.12, 0.5, -1.0))
	_jalka(f, "_l", nl + Vector3(-0.04, 0, -0.08), nl + Vector3(-0.16, 0.5, -1.0))
	_kasi(f, "_r", pv + Vector3(0.24, 0.05, 0.08), sr + Vector3(0.9, -0.5, 0.25), Vector3(-0.7, -0.3, 0.6), Vector3(-0.7, 0.1, -0.5), 0.05)
	_kasi(f, "_l", pv + Vector3(-0.31, -0.1, -0.1), sl + Vector3(-0.9, -0.5, 0.35), Vector3(0.15, -0.65, -0.7), Vector3(0.9, 0.0, 0.2), 0.022)
	await _asetu(f)
	pv = _luu(f, "pelvis")
	_osa(m, f, ["Head", "neck_01"])
	_kadet(m, f, 0.028, {"laskos": 0.01, "suu": 0.016})
	var housut: Array[Vaate.Verho] = []
	for lr: String in ["_l", "_r"]:
		_osa(m, f, ["foot" + lr, "ball" + lr, "ball_leaf" + lr])
		_pohja(m, f, lr, 0.024)
		Vaate.kangas(m, _lahje(f, lr, 0.0, {"loppu": 1.04, "sade": func(a: float, q: float, _sa: float) -> float: return _saari(a, q)}), pronssi)  # sukka
		var h := _lahje(f, lr, 0.0, {"loppu": 0.26, "k": 40, "sade": func(a: float, s: float, sa: float) -> float:
			var x := deg_to_rad(a)
			var pussi := smoothstep(0.02, 0.7, s)
			var suu := smoothstep(0.84, 0.99, s)
			var poimu := (1.0 - absf(sin(x * 5.0 + 0.6 * sin(s * 6.0)))) * smoothstep(0.15, 0.6, s)
			return lerpf(sa + 0.012 + 0.045 * pussi - 0.02 * poimu * (1.0 - 0.5 * suu), 0.07 - 0.008 * poimu, suu)})
		housut.append(h)
		Vaate.kangas(m, h, pronssi, 0.0, 0.006)
		# Kengän nauharusetti.
		var n := _luu(f, "foot" + lr)
		for sx: float in [-1.0, 1.0]:
			m.putki([n + Vector3(0, -0.005, -0.075), n + Vector3(sx * 0.03, 0.02, -0.07), n + Vector3(sx * 0.055, 0.0, -0.068), n + Vector3(sx * 0.025, -0.012, -0.078)], 0.007, pronssi, 6, 3)
	var nk := _luu(f, "neck_01")
	# Nuttu: tiivis yläosa, vyötäröllä leveä vyöhuivi, helman liuskat kärjiksi.
	var vyo_y := pv.y + 0.14
	var takki := _takki(m, f, housut, {"ala": -0.1, "vali": 0.02, "helma": 0.03, "seg": 72, "vyotaro": 0.012})
	for v in 7:  # etunapitus
		Vaate.nappi(m, takki, Vector2(0, nk.y - 0.05 - v * 0.04), 0.007, 0.006, pronssi)
	for v in 3:
		Vaate.nappi(m, takki, Vector2(0, vyo_y - 0.075 - v * 0.03), 0.007, 0.006, pronssi)
	for k in 3:  # vyöhuivin poimut
		var pol := []
		for i in 25:
			pol.append(Vector2(i * 15.0, vyo_y - 0.034 + k * 0.034 + 0.006 * sin(i * 1.1 + k)))
		Vaate.nauha(m, takki, pol, 0.04, 0.02, pronssi, 2, true)
	for a: float in [-60.0, -22.0, 22.0, 60.0, 100.0, 180.0, 260.0]:  # helman halkiot
		Vaate.nauha(m, takki, [Vector2(a, vyo_y - 0.06), Vector2(a, pv.y - 0.095)], 0.008, 0.01, pronssi)
	for q in 6:  # helman liuskat kärjiksi, sauma edessä keskellä
		var a0 := -180.0 + q * 60.0
		var riv := []
		for k in 6:
			var t := k / 5.0
			var r := PackedVector3Array()
			for j in 9:
				var u := j / 8.0
				var pp2 := takki.piste(a0 + 1.0 + 58.0 * u, pv.y - 0.085)
				r.append(pp2 + takki.normaali(a0 + 30.0, pv.y - 0.08) * 0.003 + Vector3(0, -0.075 * t * (1.0 - pow(absf(u * 2.0 - 1.0), 1.4)) , 0))
			riv.append(r)
		m.avoin(riv, pronssi, takki.normaali(a0 + 30.0, pv.y - 0.08), 60.0)
	# Olkasiivekkeet: leveä kaareva reunus hihan juuressa.
	for lr: String in ["_l", "_r"]:
		var o := _luu(f, "upperarm" + lr)
		var b := _luu(f, "lowerarm" + lr)
		var ak := (b - o).normalized()
		var pp := Pose.limb_points(f, f, ["upperarm" + lr, "clavicle" + lr], 1)
		var sy := Vaate.verho(pp, [o.lerp(b, 0.0), o.lerp(b, 0.08), o.lerp(b, 0.17)], [0.0, 0.5, 1.0], ETU, {"seg": 32, "kupera": 1.0, "tangentti": ak, "max_r": 0.13, "silota": 4,
			"vali": func(a: float, s: float) -> float: return 0.012 + 0.03 * s + 0.003 * sin(deg_to_rad(a) * 14.0) * s})
		Vaate.kangas(m, sy, pronssi, 0.0, 0.012)
	# Leveä pitsikaulus hartioilla.
	var kaul := []
	for i in 25:
		kaul.append(Vector2(i * 15.0, nk.y - 0.018))
	Vaate.nauha(m, takki, kaul, 0.075, 0.008, pronssi, 2, true)
	# Miekan kannatin oikealta olalta vasemmalle lanteelle ja solki.
	Vaate.nauha(m, takki, [Vector2(-62, nk.y - 0.03), Vector2(-34, nk.y - 0.13), Vector2(-4, nk.y - 0.27), Vector2(28, vyo_y - 0.02), Vector2(52, pv.y + 0.02), Vector2(74, pv.y - 0.08)], 0.045, 0.03, pronssi, 6)
	Vaate.laatta(m, takki, [Vector2(-14, nk.y - 0.2), Vector2(2, nk.y - 0.23), Vector2(6, nk.y - 0.3), Vector2(-10, nk.y - 0.27)], 0.038, pronssi, 3, 3)
	# Rusetti vyöhuivin vasemmassa sivussa.
	var rs := takki.piste(62, vyo_y)
	var rn := takki.normaali(62, vyo_y)
	for o2: Array in [[Vector3(0.0, 0.05, 0), 0.03], [Vector3(-0.02, -0.03, 0.01), 0.034], [Vector3(0.02, -0.02, -0.02), 0.03]]:
		m.sorvi(rs + rn * 0.0 + (o2[0] as Vector3), rn, [Vector2(0, 0), Vector2(float(o2[1]), 0.012), Vector2(float(o2[1]) * 0.7, 0.045), Vector2(0, 0.055)], pronssi, 10)
	m.putki([rs + rn * 0.02, rs + rn * 0.045 + Vector3(0, -0.12, 0.01), rs + rn * 0.05 + Vector3(0, -0.24, 0.02)], func(t: float) -> float: return 0.018 + 0.016 * t, pronssi, 8)
	# Miekka: kahva vasemmassa kädessä, huotra taakse alas.
	var kh := (_luu(f, "index_02_l") + _luu(f, "pinky_02_l") + _luu(f, "thumb_02_l")) / 3.0
	var ms := Vector3(-0.1, -0.72, 0.68).normalized()
	m.tanko(kh - ms * 0.1, kh + ms * 0.06, 0.013, pronssi)
	m.sorvi(kh - ms * 0.13, ms, [Vector2(0, 0), Vector2(0.02, 0.008), Vector2(0.02, 0.028), Vector2(0, 0.036)], pronssi, 12)
	m.sorvi(kh + ms * 0.055, ms, [Vector2(0, 0), Vector2(0.05, 0.0), Vector2(0.052, 0.008), Vector2(0, 0.012)], pronssi, 18)
	m.loft([Muoto.soikio(kh + ms * 0.06, Vector3(0.008, 0, 0), ms.cross(Vector3.RIGHT).normalized() * 0.02, 10), Muoto.soikio(kh + ms * 0.74, Vector3(0.005, 0, 0), ms.cross(Vector3.RIGHT).normalized() * 0.011, 10)], pronssi)
	# Hiukset hatun alta korvien yli ja kiharat suortuvina hartioille.
	var tk := _tukka(m, f, func(a: float) -> float:
			var k := absf(a)
			return lerpf(36.0, 28.0, smoothstep(0.0, 40.0, k)) if k < 40.0 else lerpf(28.0, -40.0, smoothstep(40.0, 80.0, k)),
		func(a: float, v: float) -> float:
			var sivu := smoothstep(40.0, 80.0, absf(a))
			return lerpf(-0.002, 0.012, sivu) + 0.008 * smoothstep(0.0, 0.3, v) + 0.0025 * sin(deg_to_rad(a) * 24.0 + v * 9.0) * (1.0 - smoothstep(0.5, 0.9, v)))
	for i in 17:
		var a := lerpf(66.0, 294.0, i / 16.0)
		var x := deg_to_rad(a)
		var vaaka := ETU * cos(x) + VASEN * sin(x)
		var pit := 0.215 + 0.03 * sin(i * 2.3)
		var pol := []
		for k in 13:
			var t := k / 12.0
			var kier := t * 15.0 + i * 1.7
			var sivulle := vaaka.cross(Vector3.UP)
			pol.append((tk.c as Vector3) + vaaka * (0.088 + 0.034 * sin(PI * t * 0.75) + 0.011 * cos(kier) * smoothstep(0.1, 0.4, t)) + sivulle * 0.013 * sin(kier) * smoothstep(0.1, 0.4, t) + Vector3(0, 0.02 - pit * t, 0))
		m.putki(pol, func(t: float) -> float: return 0.021 * (0.75 + 0.35 * sin(PI * t)) * (1.0 - 0.55 * smoothstep(0.75, 1.0, t)), pronssi, 8, 3)
	# Leveälierinen hattu takaraivolla: lieri nousee edestä ja vasemmalta, ja päälaki on matala.
	var hb := Basis(Vector3.RIGHT, 0.46) * Basis(Vector3.FORWARD, 0.1)
	var hc: Vector3 = tk.c + Vector3(0, 0.036, 0.028)
	var hr := []
	for o3: Array in [[0.094, 0.004], [0.15, 0.0], [0.205, 0.006], [0.226, 0.014], [0.231, 0.021], [0.226, 0.027], [0.205, 0.02], [0.15, 0.014], [0.118, 0.014], [0.113, 0.03], [0.112, 0.055], [0.1, 0.082], [0.07, 0.098], [0.002, 0.102]]:
		var r := PackedVector3Array()
		for j in 56:
			var a := TAU * j / 56.0
			var ulk := clampf((float(o3[0]) - 0.1) / 0.131, 0.0, 1.0)
			var kohotus := ulk * ulk * (0.006 + 0.045 * pow(maxf(0.0, sin(a - 0.3)), 2.0) - 0.012 * cos(a) + 0.01 * sin(a * 3.0 + 0.5))
			r.append(hc + hb * (ETU * cos(a) * float(o3[0]) * 1.08 + VASEN * sin(a) * float(o3[0]) + Vector3.UP * (float(o3[1]) + kohotus)))
		hr.append(r)
	m.hila(hr, pronssi, false, 50.0)
	var nau := []
	for j in 25:
		var a := TAU * j / 24.0
		nau.append(hc + hb * (ETU * cos(a) * 0.123 + VASEN * sin(a) * 0.114 + Vector3.UP * 0.028))
	m.putki(nau, 0.009, pronssi, 6, 2)
	# Viikset nenän alla ja pieni leukaparta: paikat kasvojen omasta pinnasta.
	var kasvot := Pose.limb_points(f, f, ["Head"], 1)
	var nena := Vector3(0, 0, INF)
	for p in kasvot:
		if p.z < nena.z:
			nena = p
	var pinta := func(x: float, y: float) -> Vector3:
		var z := INF
		for p: Vector3 in kasvot:
			if Vector2(p.x - x, p.y - y).length() < 0.009:
				z = minf(z, p.z)
		return Vector3(x, y, z if z < INF else nena.z + 0.03)
	for sx: float in [-1.0, 1.0]:
		var vi := []
		for k in 6:
			var t := k / 5.0
			vi.append((pinta.call(nena.x + sx * 0.042 * t, nena.y - 0.019 - 0.007 * sin(PI * t) + 0.004 * t) as Vector3) + ETU * 0.002)
		m.putki(vi, func(t: float) -> float: return 0.0065 * (1.0 - 0.7 * t), pronssi, 8, 3)
	var leuka := []
	for k in 4:
		leuka.append((pinta.call(nena.x, nena.y - 0.05 - k * 0.009) as Vector3) + ETU * 0.001)
	m.putki(leuka, func(t: float) -> float: return 0.009 * (1.0 - 0.45 * t), pronssi, 8, 3)
	f.queue_free()
	_paa["brahe"] = m.tf * (_luu(f, "Head") + Vector3(0, 0.08, 0))
	return m


# --- Hyvästijättö (Jooseppi Manninen 1955) ------------------------------------------------------------------------------------

func hyvasti() -> Muoto:
	var m := Muoto.new()
	# Seisova sotilas, vasen käsi alas polvistuvan rinnalle.
	var ps := Transform3D(Basis(Vector3.UP, PI), Vector3(0.2, 0, -0.17))
	var pp := Transform3D(Basis(Vector3.UP, PI + 0.25), Vector3(-0.22, 0, 0.08))
	var a := await _hahmo({"height": 1.86, "bulk": 0.25})
	var sl := _luu(a, "upperarm_l")
	var sr := _luu(a, "upperarm_r")
	var ia := ps.affine_inverse()
	a.set_override("Head", Vector3.RIGHT, -0.05)
	_kasi(a, "_l", ia * Vector3(0.14, 1.09, 0.13), sl + Vector3(-0.7, -0.5, 0.1), ia.basis * Vector3(-1, -0.2, 0.35), ia.basis * Vector3(-0.3, -0.2, -1), 0.1)
	_kasi(a, "_r", ia * Vector3(-0.08, 1.12, -0.13), sr + Vector3(0.6, -0.5, 0.35), ia.basis * Vector3(-0.85, -0.5, 0.15), ia.basis * Vector3(0.0, 0.0, 1), 0.12)
	var na := _luu(a, "foot_l")
	_jalka(a, "_l", na + Vector3(-0.03, 0, -0.04), na + Vector3(-0.12, 0.5, -1.0))
	await _asetu(a)
	m.tf = ps
	_osa(m, a, ["Head", "neck_01"])
	var la := _jalat(m, a, {"laskos": 0.007, "suu": 0.0, "loppu": 0.75}, true)
	_kadet(m, a, 0.018, {"laskos": 0.008})
	_sotilastakki(m, a, la, {"taskut": [28.0], "kaulus": "kaannetty"})
	_lyhyt_tukka(m, a, 37.0, 0.011, 1.0)
	_paa["hyvasti"] = ps * (_luu(a, "Head") + Vector3(-0.1, -0.05, 0))
	# Polvistuva nuori mies: vyötetty pusero, jonka helma laskostuu, ja huivi solmittuna kaulaan.
	var b := await _hahmo({"height": 1.8, "bulk": 0.05})
	var ib := pp.affine_inverse()
	var reisi := _luu(b, "thigh_l").distance_to(_luu(b, "calf_l"))
	var saari := _luu(b, "calf_l").distance_to(_luu(b, "foot_l"))
	var lh := _luu(b, "thigh_l")
	b.lantio_siirto = Vector3(0, -(lh.y - reisi - 0.055), 0)
	for lr: String in ["_l", "_r"]:
		var x := _luu(b, "thigh" + lr).x * 1.1
		_jalka(b, lr, Vector3(x, 0.085, lh.z - 0.02 + saari * 0.98), Vector3(x, 0.0, lh.z - 1.0))
		(b._ik["leg" + lr] as Array)[5] = Basis(Vector3.RIGHT, -0.75)
	b.set_override("Head", Vector3.RIGHT, -0.12)
	b.set_override("neck_01", Vector3.FORWARD, -0.1)
	var bl: Vector3 = _luu(b, "upperarm_l") + b.lantio_siirto
	var br: Vector3 = _luu(b, "upperarm_r") + b.lantio_siirto
	_kasi(b, "_l", ib * Vector3(-0.0, 0.92, 0.2), bl + Vector3(-0.4, -0.8, 0.0), ib.basis * Vector3(-0.7, 0.75, 0.05), ib.basis * Vector3(0.1, 0, -1), 0.14)
	_kasi(b, "_r", br + Vector3(0.09, -0.54, -0.03), br + Vector3(0.3, -0.3, 0.6), Vector3(0.05, -1, -0.1), Vector3(-1, 0, 0.1), 0.06)
	await _asetu(b)
	m.tf = pp
	_osa(m, b, ["Head", "neck_01"])
	var lb := _jalat(m, b, {"laskos": 0.008, "suu": 0.006, "loppu": 0.98})
	_kadet(m, b, 0.018, {"laskos": 0.009})
	var pv := _luu(b, "pelvis")
	var nk := _luu(b, "neck_01")
	var pus := _takki(m, b, lb, {"ala": -0.26, "vali": 0.022, "helma": 0.05, "seg": 84, "rivit": 36, "poimu": 0.0, "vyotaro": 0.02, "lisa": func(x: float, y: float) -> float:
		return 0.012 * sin(deg_to_rad(x) * 15.0) * smoothstep(pv.y + 0.02, pv.y - 0.16, y)})
	_vyo(m, pus, pv.y + 0.075, 0.055, false, 0.012)
	Vaate.nauha(m, pus, [Vector2(0, nk.y - 0.05), Vector2(0, pv.y + 0.1)], 0.03, 0.004, pronssi)
	var hu := []
	for i in 25:
		hu.append(Vector2(i * 15.0, nk.y - 0.018 - 0.03 * maxf(0.0, cos(deg_to_rad(i * 15.0)))))
	Vaate.nauha(m, pus, hu, 0.07, 0.022, pronssi, 2, true)
	Vaate.laatta(m, pus, [Vector2(-10, nk.y - 0.035), Vector2(10, nk.y - 0.035), Vector2(9, nk.y - 0.075), Vector2(-9, nk.y - 0.075)], 0.036, pronssi, 4, 4)
	for sx: float in [-1.0, 1.0]:
		Vaate.nauha(m, pus, [Vector2(sx * 2, nk.y - 0.065), Vector2(sx * 11, nk.y - 0.1), Vector2(sx * 15, nk.y - 0.15)], func(t: float) -> float: return 0.02 + 0.022 * t, 0.012, pronssi)
	_lyhyt_tukka(m, b, 36.0, 0.014, -1.0)
	# Pronssilaatta molempien alla tulee kajaani.gd:n jalustasta.
	# Esikuvassa hahmot on valettu yhteen: polvistuva nojaa sotilaaseen, joten kosketus on tarkoituksellinen (vain tiedoksi).
	print("KOSKETUS hyvästijättö, tarkoituksella yhteen valetut hahmot: %d" % Asento.solids(b, self, 1.5))
	a.queue_free()
	b.queue_free()
	return m


## Suomalainen kenttäpusero tai jääkärin takki: vyö, rintataskut, napitus ja kaulus.
## Kekkosen reliefi (kotitalon laatta, Matti Hynynen 1980): vaakalaatta, vasemmalla tekstipinta ja oikealla syvennyksestä esiin
## työntyvät kasvot: kalju pää, raskas leuka ja paksusankaiset lasit. Laatan keskipiste origossa, takapinta z = -0,03, etu +Z.
func kekkonen() -> Muoto:
	var m := Muoto.new()
	var f := await _hahmo({"height": 1.8, "belly": 0.5, "bulk": 0.4})
	await _asetu(f)
	var fm := Looks.face_marks(f)
	var o := _luu(f, "Head")
	var silma: float = fm.eye
	var nena := fm.nose as Vector2  # (y, z)
	var kesk := Vector3(o.x, (float(fm.top) + float(fm.top) - 0.235) / 2.0, nena.y + 0.105)
	var kohta := Vector3(0.245, 0.03, 0.055)
	var skaala := Vector3(2.35, 2.15, 1.6)
	var muunna := func(q: Vector3) -> Vector3:
		var d := q - kesk
		# Raskaat posket ja leuka, leveä niska pois: alapää levenee.
		var ala := smoothstep(0.02, -0.09, d.y)
		d.x *= 1.0 + 0.32 * ala
		if d.y > 0.06:  # matala, leveä päälaki
			d.y = 0.06 + (d.y - 0.06) * 0.72
		return kohta + Vector3(-d.x, d.y, -d.z) * skaala
	_osa(m, f, ["Head", "neck_01"], func(q: Vector3) -> bool: return q.z < kesk.z + 0.02 and q.y > float(fm.top) - 0.262)
	var v: PackedVector3Array = m._osat[pronssi][0]
	var n: PackedVector3Array = m._osat[pronssi][1]
	for i in v.size():
		v[i] = muunna.call(v[i])
		n[i] = (Vector3(-n[i].x, n[i].y, -n[i].z) / skaala).normalized()
	m._osat[pronssi][0] = v
	m._osat[pronssi][1] = n
	f.queue_free()
	# Lasit: kaksi paksua kulmikasta kehystä, nenäsilta ja sangat laattaan.
	var ys: float = (muunna.call(Vector3(o.x, silma, 0)) as Vector3).y + 0.022
	var zs: float = (muunna.call(Vector3(o.x, silma, nena.y + 0.014)) as Vector3).z + 0.012
	for sx: float in [-1.0, 1.0]:
		var ke := []
		for q: Vector2 in Muoto.pyorista([Vector2(-0.056, -0.034), Vector2(0.05, -0.046), Vector2(0.064, 0.036), Vector2(-0.06, 0.042)], 0.018, 3):
			ke.append(Vector3(kohta.x + sx * (0.074 + q.x), ys + q.y, zs - 0.004 - absf(0.074 + q.x) * 0.2))
		m.putki(ke, 0.0105, pronssi, 8, 1, true)
		m.putki([Vector3(kohta.x + sx * 0.136, ys + 0.028, zs - 0.032), Vector3(kohta.x + sx * 0.156, ys + 0.025, zs - 0.07), Vector3(kohta.x + sx * 0.16, ys + 0.016, 0.02)], 0.011, pronssi, 8, 3)
	m.tanko(Vector3(kohta.x - 0.018, ys + 0.024, zs - 0.004), Vector3(kohta.x + 0.018, ys + 0.024, zs - 0.004), 0.01, pronssi)
	# Laatta: karhea reunus, sileä tekstipinta koholla.
	Merkit.laatikko(m, Vector3.ZERO, Vector3(0.96, 0.6, 0.06), pronssi, 0.008)
	Merkit.laatikko(m, Vector3(-0.19, 0.0, 0.034), Vector3(0.46, 0.5, 0.024), pronssi, 0.005)
	# Reunan karhea valupinta: tiheä ruudukko, jonka korkeus vaihtelee; kasvojen ympärillä matala syvennys.
	var koh := FastNoiseLite.new()
	koh.seed = 9
	koh.frequency = 42.0
	var g := []
	for iy in 73:
		var rivi := PackedVector3Array()
		for ix in 117:
			var q := Vector2(lerpf(-0.474, 0.474, ix / 116.0), lerpf(-0.294, 0.294, iy / 72.0))
			var kuoppa := 1.0 - smoothstep(0.82, 1.0, Vector2((q.x - kohta.x) / 0.19, q.y / 0.265).length())
			var reuna := smoothstep(0.0, 0.012, minf(0.474 - absf(q.x), 0.294 - absf(q.y)))
			rivi.append(Vector3(q.x, q.y, 0.0295 + reuna * lerpf(0.008 + 0.009 * koh.get_noise_2d(q.x, q.y), 0.001, kuoppa)))
		g.append(rivi)
	m.avoin(g, pronssi, Vector3.BACK, 60.0)
	return m


func _sotilastakki(m: Muoto, f: Node3D, lahkeet: Array, o := {}) -> Vaate.Verho:
	var pv := _luu(f, "pelvis")
	var nk := _luu(f, "neck_01")
	var v := _takki(m, f, lahkeet, {"ala": float(o.get("ala", -0.2)), "vali": 0.018, "helma": 0.034, "seg": 72, "vyotaro": 0.022})
	_vyo(m, v, pv.y + 0.1, float(o.get("vyo", 0.05)), bool(o.get("solki", true)))
	Vaate.nauha(m, v, [Vector2(3, nk.y - 0.03), Vector2(3, pv.y + 0.13)], 0.034, 0.005, pronssi)
	Vaate.nauha(m, v, [Vector2(3, pv.y + 0.07), Vector2(4, pv.y - 0.195)], 0.034, 0.005, pronssi)
	for k in 5:
		Vaate.nappi(m, v, Vector2(3, nk.y - 0.07 - k * 0.065), 0.009, 0.009, pronssi)
	for a: float in [-28.0, 28.0]:
		_tasku(m, v, a, nk.y - 0.15, 12.0, 0.13)
	if o.get("alataskut", false):
		for a: float in [-42.0, 42.0]:
			_tasku(m, v, a, pv.y + 0.02, 15.0, 0.15)
	# Käännetty kaulus: pysty osa ja kaksi kärkeä edessä.
	var ta := []
	for i in 13:
		ta.append(Vector2(20.0 + i * (320.0 / 12.0), nk.y + 0.004))
	Vaate.nauha(m, v, ta, 0.055, 0.013, pronssi, 2)
	for sx: float in [-1.0, 1.0]:
		Vaate.laatta(m, v, [Vector2(sx * 3, nk.y + 0.012), Vector2(sx * 34, nk.y + 0.03), Vector2(sx * 38, nk.y - 0.03), Vector2(sx * 17, nk.y - 0.062)], 0.015, pronssi)
	return v


# --- Jääkärimuistomerkin hahmot (Ensio Seppänen 1983) ----------------------------------------------------------------------------

func jaakarit() -> Muoto:
	var m := Muoto.new()
	var p1 := Transform3D(Basis(Vector3.UP, PI - 0.1), Vector3(-0.36, 0, 0.05))
	var p2 := Transform3D(Basis(Vector3.UP, PI - 0.25), Vector3(0.36, 0, 0.0))
	# Vasen: turkislakki, villapusero ja reppu; oikea käsi osoittaa oikealle ylös, oikea jalka astuu kivelle.
	var a := await _hahmo({"height": 1.78, "bulk": 0.05})
	var sl := _luu(a, "upperarm_l")
	var sr := _luu(a, "upperarm_r")
	var nl := _luu(a, "foot_l")
	var nr := _luu(a, "foot_r")
	_kasi(a, "_r", sr + Vector3(0.5, 0.19, -0.18), sr + Vector3(0.3, -0.6, 0.2), Vector3(0.93, 0.3, -0.25), Vector3(-0.1, -0.6, -0.8), 0.035)
	_kasi(a, "_l", sl + Vector3(-0.1, -0.54, -0.1), sl + Vector3(-0.5, -0.4, 0.4), Vector3(-0.05, -1, -0.15), Vector3(1, 0, 0.1), 0.03)
	_jalka(a, "_r", nr + Vector3(0.1, 0.0, -0.16), nr + Vector3(0.25, 0.5, -1.2))
	_jalka(a, "_l", nl + Vector3(-0.02, 0, 0.06), nl + Vector3(-0.1, 0.5, -1.0))
	a.set_override("Head", Vector3.UP, -0.35)
	await _asetu(a)
	_etusormi(a, "_r")
	await _asetu(a)
	m.tf = p1
	_osa(m, a, ["Head", "neck_01"])
	var la := _jalat(m, a, {"laskos": 0.006, "suu": 0.0, "loppu": 0.75}, true)
	_kadet(m, a, 0.018, {"laskos": 0.009})
	var pv := _luu(a, "pelvis")
	var nk := _luu(a, "neck_01")
	var pus := _takki(m, a, la, {"ala": 0.03, "vali": 0.02, "helma": 0.012, "lisa": func(x: float, y: float) -> float:
		return 0.016 * smoothstep(pv.y + 0.03, pv.y + 0.09, y) * (1.0 - smoothstep(pv.y + 0.1, pv.y + 0.22, y)) + 0.004 * sin(deg_to_rad(x) * 14.0) * (1.0 - smoothstep(pv.y + 0.1, pv.y + 0.3, y))})
	var vp := Pose.limb_points(a, a, ["pelvis", "spine_01", "thigh_l", "thigh_r"], 1)
	vp.append_array(_kankaasta(la, pv.y - 0.12, pv.y + 0.03))
	var vy := _vaakaverho(vp, _jako(pv.y - 0.1, pv.y + 0.06, 10), {"kupera": 1.0, "vali": 0.006})
	Vaate.kangas(m, vy, pronssi, 0.01, 0.0)
	_vyo(m, vy, pv.y + 0.0, 0.04)
	var kau := _vaakaverho(Pose.limb_points(a, a, ["neck_01"], 1), _jako(nk.y + 0.0, nk.y + 0.055, 5), {"seg": 32, "kupera": 1.0, "vali": 0.014, "max_r": 0.085})
	Vaate.kangas(m, kau, pronssi, 0.0, 0.01)
	Vaate.nauha(m, pus, [Vector2(4, nk.y - 0.02), Vector2(4, pv.y + 0.06)], 0.03, 0.004, pronssi)
	for k in 5:
		Vaate.nappi(m, pus, Vector2(4, nk.y - 0.05 - k * 0.085), 0.009, 0.008, pronssi)
	for x: float in [-28.0, 32.0]:
		Vaate.nauha(m, pus, [Vector2(x - 11, nk.y - 0.17), Vector2(x + 11, nk.y - 0.17)], 0.014, 0.006, pronssi)
	_turkislakki(m, a)
	# Reppu vasemmassa kädessä.
	var hr := (_luu(a, "middle_02_l") + _luu(a, "middle_03_l")) / 2.0
	var perus := m.tf
	m.tf = perus * Transform3D(Basis(Vector3.UP, 0.3), hr + Vector3(0, -0.03, 0))
	m.putki([Vector3(0, -0.07, -0.05), Vector3(0, 0.022, -0.035), Vector3(0, 0.022, 0.035), Vector3(0, -0.07, 0.05)], 0.009, pronssi, 6, 4)
	m.levy(Muoto.pyorista([Vector2(-0.1, -0.29), Vector2(0.1, -0.29), Vector2(0.11, -0.14), Vector2(0.085, -0.06), Vector2(-0.085, -0.06), Vector2(-0.11, -0.14)], 0.02), 0.062, 0.012, pronssi)
	m.levy(Muoto.pyorista([Vector2(-0.112, -0.17), Vector2(0.112, -0.17), Vector2(0.092, -0.05), Vector2(-0.092, -0.05)], 0.015), 0.07, 0.008, pronssi)
	m.levy(Muoto.pyorista([Vector2(-0.012, -0.24), Vector2(0.012, -0.24), Vector2(0.012, -0.06), Vector2(-0.012, -0.06)], 0.004), 0.076, 0.004, pronssi)
	m.tf = perus
	var sl_a := _luu(a, "upperarm_l")
	# Oikea: jääkärin univormu, lippalakki, käsivarsinauha; oikea käsi toverin olalla, vasen riippuu.
	var b := await _hahmo({"height": 1.86, "bulk": 0.15})
	sl = _luu(b, "upperarm_l")
	sr = _luu(b, "upperarm_r")
	nl = _luu(b, "foot_l")
	var olka := p2.affine_inverse() * (p1 * sl_a) + Vector3(-0.0, 0.075, 0.03)  # toverin vasen olkapää
	_kasi(b, "_r", olka + Vector3(-0.1, 0.025, 0.05), sr + Vector3(0.3, -0.7, 0.4), p2.basis.inverse() * Vector3(-0.9, -0.12, 0.25), Vector3(0, -1, 0), 0.12)
	_kasi(b, "_l", sl + Vector3(-0.12, -0.5, -0.12), sl + Vector3(-0.8, -0.3, 0.5), Vector3(0.1, -1, -0.2), Vector3(1, 0, 0.1), 0.04)
	_jalka(b, "_l", nl + Vector3(-0.05, 0, -0.1), nl + Vector3(-0.2, 0.5, -1.0))
	b.set_override("Head", Vector3.UP, 0.4)
	await _asetu(b)
	m.tf = p2
	_osa(m, b, ["Head", "neck_01"])
	var lb := _jalat(m, b, {"laskos": 0.006, "suu": 0.0, "loppu": 0.75}, true)
	var hih := _kadet(m, b, 0.018, {"laskos": 0.009})
	var tk := _sotilastakki(m, b, lb, {"ala": -0.22, "alataskut": true})
	var bp := _luu(b, "pelvis")
	var bn := _luu(b, "neck_01")
	# Hihna oikealta olalta lanteelle ja käsivarsinauha vasemmassa hihassa.
	Vaate.nauha(m, tk, [Vector2(-48, bn.y - 0.035), Vector2(-30, bn.y - 0.12), Vector2(-2, bn.y - 0.24), Vector2(34, bp.y + 0.13)], 0.03, 0.012, pronssi)
	var kn := []
	for i in 25:
		kn.append(Vector2(i * 15.0, 0.3))
	Vaate.nauha(m, hih[0], kn, 0.085, 0.006, pronssi, 2, true)
	_lippalakki(m, b)
	_lyhyt_tukka(m, b, 34.0, 0.003, 1.0, 0.0006)
	_paa["jaakarit"] = p2 * (_luu(b, "Head") + Vector3(0.3, 0.02, 0))
	a.queue_free()
	b.queue_free()
	return m


## Osoittava etusormi: muut sormet nyrkissä, etusormi suoraksi.
func _etusormi(f: Node3D, lr: String) -> void:
	var g: Array = f._grip.get(lr, [])
	if g.is_empty():
		return
	for k: String in ["_01", "_02", "_03"]:
		(g[0] as Dictionary).erase(f.skeleton.find_bone("index" + k + lr))


## Turkislakki: karvainen reunus otsalla ja korvilla, sileä kupu.
func _turkislakki(m: Muoto, f: Node3D) -> void:
	var t := _tukka(m, f, func(a: float) -> float: return lerpf(24.0, -12.0, smoothstep(35.0, 85.0, absf(a))) if absf(a) < 130.0 else lerpf(-12.0, -18.0, smoothstep(130.0, 180.0, absf(a))),
		func(a: float, v: float) -> float:
			var x := deg_to_rad(a)
			var reunus := smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.42, 0.5, v))
			return 0.012 + 0.03 * reunus + 0.018 * smoothstep(0.5, 0.75, v) + reunus * 0.005 * sin(x * 31.0 + 4.0 * sin(v * 40.0)) * sin(v * 60.0 + x * 7.0), {"seg": 96, "riv": 34})
	t.clear()


## Jääkärin kenttälakki: pehmeä kupu, nauhan sauma ja suora lippa.
func _lippalakki(m: Muoto, f: Node3D) -> void:
	var t := _tukka(m, f, func(a: float) -> float: return lerpf(27.0, 9.0, smoothstep(30.0, 100.0, absf(a))) - 3.0 * smoothstep(120.0, 180.0, absf(a)),
		func(a: float, v: float) -> float:
			var nauha := 1.0 - smoothstep(0.3, 0.36, v)
			return 0.016 + 0.004 * nauha + 0.026 * sin(PI * clampf(v * 1.15, 0.0, 1.0)) * (1.0 - nauha) + 0.012 * v + 0.002 * sin(deg_to_rad(a) * 6.0) * v, {"seg": 72, "riv": 30})
	var alin: PackedVector3Array = t.renkaat[1]
	var n := alin.size()
	var rivit := []
	for k in 5:
		var r := PackedVector3Array()
		for i in 21:
			var a := lerpf(-62.0, 62.0, i / 20.0)
			var j := fposmod(a, 360.0) / 360.0 * n
			var p := alin[int(j)].lerp(alin[(int(j) + 1) % n], j - int(j))
			var ulos := (p - (t.c as Vector3)) * Vector3(1, 0, 1)
			var syv := cos(deg_to_rad(a) * 90.0 / 62.0)
			var q: float = [0.0, 0.5, 1.0, 1.0, 0.0][k]
			r.append(p + ulos.normalized() * (0.058 * syv * q + 0.002) + Vector3(0, -0.026 * syv * q + (0.0 if k < 3 else -0.004) + 0.006, 0))
		rivit.append(r)
	m.avoin(rivit, pronssi, Vector3(0, 1, -0.4), 60.0)
