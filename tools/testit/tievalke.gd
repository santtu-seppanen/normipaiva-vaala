extends Node
## Välkkyvätkö Neittävän kartan tiet (Paapelin tie, pihatie, polut, järviseudun soratiet)? Kaksi mittausta:
## 1) Verkoista: ruudukon kohdat, joissa kaksi eri tiepintaa on samassa kohdassa alle RAKO metrin päässä toisistaan ja kumpikin näkyy
##    (sora.gdshader leikkaa rosoisen reunan pois). Näytönohjain arpoo silloin joka kuvassa, kumpi jää päälle. Mukana sorat, asfaltit,
##    pientareet, polut ja purot sekä saman soran risteykset (toisen tien karikkeinen reuna toisen keskellä).
## 2) Kuvista: kamera siirtyy 1 mm (silmä ei näe eroa), joten muuttuva pikseli = välke. Varjot ja sumu pois, aika pysäytetty.
## Ajo: aja.sh tscn tools/testit/tievalke.tscn [--vari] [--vaala] (--vari: jokainen tiepinta omalla
## värillään, kuvat silmin katsottaviksi; --vaala: päällekkäiset pinnat myös Vaalan kartasta)

const Ruutu := preload("res://tools/testit/ruutu.gd")
const RUUTU := 0.4   # m, ruudukon väli
const RAKO := 0.0009  # m, tätä lähempänä olevat eri pinnat välkkyvät (pienin tarkoituksellinen väli 1 mm, mokki.gd TIE_NOSTO)
const RAKO_SAMA := 0.0002  # m, sama karikkeinen sora kahdesta tiestä: harja (mokki.gd TIE_HARJA) erottaa ne, kun matkat reunaan eroavat
const REUNA_ERO := 0.35  # m, tätä pienempi ero matkassa reunaan ei näy karikkeessa
const LAATTA := 24.0 # m, päällekkäiset kohdat kootaan paikoiksi
const SALLITTU := 20  # ruutua (3 m²) yhdessä paikassa: pienemmät läikät eivät välky kuvissa (jaannos_*)
const VALKE_RAJA := 400  # tien pikseleitä (1280 x 720), jotka vaihtavat väriä 1 mm:n siirrosta; viallinen tie 1 400–25 000, ehjä alle 180 (reunat, vilja)

var _out := "user://tievalke"
var _vari := false
var _vaala := false
var _nimet: Array[String] = []  # pinnan numero -> nimi
var _mats: Array = []
var _karike: Array[bool] = []  # pinnan numero -> riippuuko väri matkasta reunaan
var _ruudut := {}  # Vector2i -> [[y, pinta, reuna], ...]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--vari":
			_vari = true
		elif a == "--vaala":
			_vaala = true
		elif not a.begins_with("--"):
			_out = a
	_aja.call_deferred()


func _aja() -> void:
	seed(1)
	DirAccess.make_dir_recursive_absolute(_out)
	(load("res://scripts/main.gd") as GDScript).skip_menu = true
	var m: Node3D = load("res://main.tscn").instantiate()
	add_child(m)
	while m.get("mokki") == null:
		await get_tree().process_frame
	m.mokki.ensure_built()
	for i in 60:
		await get_tree().process_frame
	m.clock_min = 13 * 60
	var kartta: Node3D = m.mopo_trip.neittava
	for juuri: Node3D in [kartta, m.mokki]:
		for mi: MeshInstance3D in juuri.find_children("*", "MeshInstance3D", true, false):
			if juuri == m.mokki or not m.mokki.is_ancestor_of(mi):
				_keraa(mi, m.mokki if juuri == m.mokki else null, kartta)
	if _vaala:
		var vaala: Node3D = m.mopo_trip.vaala_solmu()
		vaala.ensure_built()
		await get_tree().process_frame
		for mi: MeshInstance3D in vaala.find_children("*", "MeshInstance3D", true, false):
			_keraa(mi, null, vaala)
	var paikat := _paallekkaiset(m.mokki).filter(func(q: Array) -> bool: return (m.mokki.to_local(q[2]) as Vector3).length() < 1500.0)  # ei Vaalan kartta
	if _vari:
		for i in _mats.size():
			var v := StandardMaterial3D.new()
			v.albedo_color = Color.from_hsv(fmod(i * 0.381, 1.0), 0.9, 1.0)
			v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				if mi.material_override == _mats[i]:
					mi.material_override = v
			print("TIE väri %s = %s" % [_nimet[i], v.albedo_color.to_html(false)])
	await _kuvat(m, paikat)
	print("TESTI tievalke valmis")
	get_tree().quit()


## Tiepinnan kolmiot ruudukkoon: korkeus ja matka näkyvästä reunasta kuten sora.gdshader. Tiepinta = kartan _surf_mat, sora.gdshader tai
## mökin tie- ja puronauha (meta "ground").
func _keraa(mi: MeshInstance3D, mokki: Node3D, kartta: Node3D) -> void:
	var mat := mi.material_override
	if mat == null or mi.mesh == null:
		return
	var sm := mat as ShaderMaterial
	var varjostin := "" if sm == null or sm.shader == null else sm.shader.resource_path.get_file().get_basename()
	var laji: Variant = kartta._surf_mats.find_key(mat)
	if laji == null and varjostin != "sora" and not (mokki != null and varjostin != "" and mi.has_meta("ground")):
		return
	var p := _mats.find(mat)
	if p < 0:
		p = _mats.size()
		_mats.append(mat)
		_karike.append(varjostin == "sora" and float(sm.get_shader_parameter("karike") if sm.get_shader_parameter("karike") != null else 0.0) > 0.0)
		if laji != null:
			_nimet.append("kartta " + str(laji))
		else:
			var vari: Variant = sm.get_shader_parameter("color_a")
			var karike: Variant = sm.get_shader_parameter("karike")
			_nimet.append("%s %s %s karike %s" % ["mökki" if mokki != null else "kartta", varjostin, "" if vari == null else (vari as Color).to_html(false), "0" if karike == null else str(karike)])
	var tr := mi.global_transform
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cs: Variant = arr[Mesh.ARRAY_COLOR]
		var idx: Variant = arr[Mesh.ARRAY_INDEX]
		var n: int = vs.size() if idx == null or (idx as PackedInt32Array).is_empty() else (idx as PackedInt32Array).size()
		var suora: bool = n == vs.size() and (idx == null or (idx as PackedInt32Array).is_empty())
		for t in range(0, n - 2, 3):
			var i := [t, t + 1, t + 2] if suora else [idx[t], idx[t + 1], idx[t + 2]]
			var a := tr * vs[i[0]]
			var b := tr * vs[i[1]]
			var c := tr * vs[i[2]]
			var ala := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
			if absf(ala) < 1e-6:
				continue
			for gx in range(ceili(minf(a.x, minf(b.x, c.x)) / RUUTU), floori(maxf(a.x, maxf(b.x, c.x)) / RUUTU) + 1):
				for gz in range(ceili(minf(a.z, minf(b.z, c.z)) / RUUTU), floori(maxf(a.z, maxf(b.z, c.z)) / RUUTU) + 1):
					var x := gx * RUUTU
					var z := gz * RUUTU
					var u := ((b.x - x) * (c.z - z) - (c.x - x) * (b.z - z)) / ala
					var v := ((c.x - x) * (a.z - z) - (a.x - x) * (c.z - z)) / ala
					var w := 1.0 - u - v
					if u < 0.0 or v < 0.0 or w < 0.0:
						continue
					var reuna := 1.0
					if cs != null and not (cs as PackedColorArray).is_empty():
						var k: Color = cs[i[0]] * u + cs[i[1]] * v + cs[i[2]] * w
						reuna = k.r
						if k.g > 0.002 and k.g < 0.998:
							reuna = minf(k.g * 8.0 * (1.0 - absf(k.r * 2.0 - 1.0)), k.b * 8.0)
					if reuna < 0.24:
						continue  # tästä reuna on keskimäärin leikattu pois
					var avain := Vector2i(gx, gz)
					if not _ruudut.has(avain):
						_ruudut[avain] = []
					_ruudut[avain].append([a.y * u + b.y * v + c.y * w, p, reuna])


## Päällekkäiset kohdat pintapareittain.
func _paallekkaiset(mokki: Node3D) -> Array:
	var parit := {}
	for q: Vector2i in _ruudut:
		var r: Array = _ruudut[q]
		var nahty := {}
		for i in r.size():
			for j in range(i + 1, r.size()):
				var sama: bool = r[i][1] == r[j][1]
				if absf(r[i][0] - r[j][0]) > (RAKO_SAMA if sama else RAKO):
					continue
				if sama and (not _karike[r[i][1]] or absf(minf(r[i][2], 1.0) - minf(r[j][2], 1.0)) < REUNA_ERO):
					continue  # samanvärinen kohta kahdesti: vaihtelu ei näy
				var pari := Vector2i(mini(r[i][1], r[j][1]), maxi(r[i][1], r[j][1]))
				if nahty.has(pari):
					continue
				nahty[pari] = true
				if not parit.has(pari):
					parit[pari] = {}
				var l := Vector2i(floori(q.x * RUUTU / LAATTA), floori(q.y * RUUTU / LAATTA))
				if not parit[pari].has(l):
					parit[pari][l] = []
				parit[pari][l].append(Vector3(q.x * RUUTU, r[i][0], q.y * RUUTU))
	print("TIE pintoja %d, ruutuja %d" % [_mats.size(), _ruudut.size()])
	var paikat: Array = []
	for pari: Vector2i in parit:
		var n := 0
		var suurin := 0
		for l: Vector2i in parit[pari]:
			n += parit[pari][l].size()
			suurin = maxi(suurin, parit[pari][l].size())
		var otsikko := "%s | %s: %d ruutua (%.0f m²) %d paikassa, suurin %d" % [_nimet[pari.x], _nimet[pari.y], n, n * RUUTU * RUUTU, parit[pari].size(), suurin]
		# Sama sora mutkassa tai risteyksessä kahdesti: vain karikkeen määrä vaihtelee, joten kuvat (jaannos_*) ratkaisevat.
		print(("TIETO sama pinta kahdesti " if pari.x == pari.y else ("TESTI VIKA päällekkäin " if suurin > SALLITTU else "OK päällekkäin vain ")) + otsikko)
		for l: Vector2i in parit[pari]:
			var ps: Array = parit[pari][l]
			var c := Vector3.ZERO
			for v: Vector3 in ps:
				c += v / ps.size()
			var kauin: Vector3 = ps[0]
			for v: Vector3 in ps:
				if v.distance_to(c) > kauin.distance_to(c):
					kauin = v
			var lahin: Vector3 = ps[0]
			for v: Vector3 in ps:
				if v.distance_to(c) < lahin.distance_to(c):
					lahin = v
			paikat.append([ps.size(), "p%d_%d" % [pari.x, pari.y], lahin, Vector3(kauin.x - c.x, 0, kauin.z - c.z).normalized()])
	if parit.is_empty():
		print("OK ei päällekkäisiä tiepintoja")
	paikat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q: Array in paikat.slice(0, 12):
		print("TIE paikka %s %d ruutua, mökin kehys %s" % [q[1], q[0], (mokki.to_local(q[2]) as Vector3).snapped(Vector3.ONE * 0.1)])
	return paikat


## [nimi, silmä, katsottu kohta] mökin kehyksessä (x, z): kamera tiellä 1,7 m korkeudella. Kaisuantien pahimmat kohdat 31.12.2026,
## pihatie ja sen liittymä.
const KOHDAT := [["kaisuantie_1", Vector2(-118.8, -231.2), Vector2(-114.1, -229.4)], ["kaisuantie_2", Vector2(42.0, -49.1), Vector2(38.8, -53.0)],
	["kaisuantie_3", Vector2(-14.9, -182.2), Vector2(-18.7, -185.4)], ["kaisuantie_4", Vector2(-148.7, -290.3), Vector2(-151.9, -294.2)],
	["pihatie", Vector2.ZERO, Vector2.ZERO], ["liittyma", Vector2.ZERO, Vector2.ZERO]]


func _kuvat(m: Node3D, paikat: Array) -> void:
	var mokki: Node3D = m.mokki
	m._env.fog_enabled = false
	m._sun.shadow_enabled = false  # varjojen reunojen välke on oma asiansa (V-731)
	for n in m.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	m.walker_out.visible = false
	var piha := Vector2(1.0, -4.5)
	var tielle := Vector2(mokki.RIDE_LOCAL.x, mokki.RIDE_LOCAL.z)
	var nakymat: Array = []
	for q: Array in KOHDAT:
		var a: Vector2 = q[1]
		var b: Vector2 = q[2]
		if q[0] == "pihatie":
			a = piha
			b = tielle
		elif q[0] == "liittyma":
			a = piha.lerp(tielle, 0.6)
			b = tielle
		var pa: Vector3 = mokki.gpos(Vector3(a.x, 0, a.y))
		var pb: Vector3 = mokki.gpos(Vector3(b.x, 0, b.y))
		nakymat.append([q[0], pa, Vector3(pb.x - pa.x, 0, pb.z - pa.z).normalized()])
	for q: Array in paikat.slice(0, 4):
		nakymat.append(["jaannos_%d" % (nakymat.size() - KOHDAT.size() + 1), q[2] - q[3] * 4.0, q[3]])
	var magenta := StandardMaterial3D.new()
	magenta.albedo_color = Color(1, 0, 1)
	magenta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tiet: Array = m.find_children("*", "MeshInstance3D", true, false).filter(
		func(mi: MeshInstance3D) -> bool: return mi.material_override != null and mi.material_override in _mats)
	var cam := Camera3D.new()
	cam.fov = 65.0
	cam.far = 600.0
	m.add_child(cam)
	for q: Array in nakymat:
		var silma: Vector3 = q[1]
		silma.y = mokki.gpos(mokki.to_local(silma) * Vector3(1, 0, 1)).y + 1.7
		var kohde: Vector3 = silma + q[2] * 9.0 - Vector3(0, 1.9, 0)
		m.process_mode = Node.PROCESS_MODE_INHERIT  # puut ja ruoho latautuvat uuden paikan ympärille
		Engine.time_scale = 1.0
		m.walker_out.global_position = silma - Vector3(0, 1.4, 0)
		for i in 25:
			cam.look_at_from_position(silma, kohde)
			cam.current = true
			await get_tree().process_frame
		m.process_mode = Node.PROCESS_MODE_DISABLED
		Engine.time_scale = 0.0
		var kuvat: Array = []
		for f: int in [0, 0, 1, 2, 3]:
			var ero: Vector3 = (q[2] as Vector3).cross(Vector3.UP) * 0.001 * f
			cam.look_at_from_position(silma + ero, kohde + ero)
			cam.current = true
			for i in 3:
				await get_tree().process_frame
			kuvat.append(await Ruutu.otos(self))
		(kuvat[1] as Image).save_png(_out.path_join("%s.png" % q[0]))
		# Tien pikselit: sama kuva, tiet magentana. Puiden ja oksien reunat eivät kuulu tähän.
		var omat := {}
		for mi: MeshInstance3D in tiet:
			omat[mi] = mi.material_override
			mi.material_override = magenta
		for i in 3:
			await get_tree().process_frame
		_maski = await Ruutu.otos(self)
		_maski.convert(Image.FORMAT_RGB8)
		for mi: MeshInstance3D in omat:
			mi.material_override = omat[mi]
		var kohina := _muuttuneet(kuvat[0], kuvat[1], null)
		var kartta := Image.create(kuvat[1].get_width(), kuvat[1].get_height(), false, Image.FORMAT_RGB8)
		var valke := 0
		for f: int in [2, 3, 4]:
			valke = maxi(valke, _muuttuneet(kuvat[f - 1], kuvat[f], kartta))
		kartta.save_png(_out.path_join("%s_valke.png" % q[0]))
		print("%s välke %s: %d pikseliä / tietä %d (kohina %d), mökin kehys %s" % ["TESTI VIKA" if valke > VALKE_RAJA and not _vari else "OK", q[0], valke, _tiepikselit, kohina,
			(mokki.to_local(silma) as Vector3).snapped(Vector3.ONE * 0.1)])
	Engine.time_scale = 1.0


## Tien pikselit, joiden väri vaihtuu kuvien välillä yli 10/255. Yksinäiset pikselit (soran rakeen reuna) eivät ole välkettä: 3 x 3 pikselin
## alueesta vähintään 5 on vaihtunut.
var _maski: Image


func _muuttuneet(a: Image, b: Image, kartta: Image) -> int:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var da := a.get_data()
	var db := b.get_data()
	var dm := _maski.get_data()
	var w := a.get_width()
	var k := a.get_height()
	var muuttui := PackedByteArray()
	muuttui.resize(w * k)
	var tie := 0
	for i in w * k:
		var j := i * 3
		if dm[j] - dm[j + 1] < 90 or dm[j + 2] - dm[j + 1] < 90:
			continue
		tie += 1
		if absi(da[j] - db[j]) > 10 or absi(da[j + 1] - db[j + 1]) > 10 or absi(da[j + 2] - db[j + 2]) > 10:
			muuttui[i] = 1
	_tiepikselit = tie
	var n := 0
	for y in range(1, k - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if muuttui[i] == 0:
				continue
			var s := 0
			for dy: int in [-w, 0, w]:
				s += muuttui[i + dy - 1] + muuttui[i + dy] + muuttui[i + dy + 1]
			if s >= 5:
				n += 1
				if kartta != null:
					kartta.set_pixel(x, y, Color.WHITE)
	return n


var _tiepikselit := 0
