extends Node3D
## Metsän puiden tarkkuustasot (scripts/forest.gd) ilman pelimaailmaa: lähipuu ja kaukopuun kuvakortti samalla etäisyydellä
## vierekkäin, metsänreuna kentän takana (100–300 m), siirtymä lähipuusta korttiin ja metsä ylhäältä. VARI-rivit: latvuksen
## keskiväri lähipuulla ja kortilla lajeittain ja katselukulmittain, RUNKO-rivit: rungon sävy samoin, keskiarvo neljästä auringon suunnasta (ero yli SALLITTU =
## TESTI VIKA). NOPEUS-rivi: metsän piirtoaika. --osa=saada hakee sävyt mittaamalla ja tulostaa forest.gd:n vakiot (SAVYTYS...).
## Ajo: tools/testit/aja.sh tscn tools/testit/puut_kuvat.tscn [-- --osa=vari|metsa|suunta|saada|lahi|myotavalo] [--laji=pensas] [--vain=manty,tyvi_koivu]

const Forest := preload("res://scripts/forest.gd")
const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

const LAJIT := ["manty", "kuusi", "koivu", "haapa", "pensas"]
const AURINKO := [50.0, 140.0, 230.0, 320.0]  # auringon suunnat (yaw): takaa oikealta, sivulta, vastaan, sivulta
const KULMAT := [-5.0, 35.0, 60.0]  # katsojan korkeuskulma: maan tasolta, harjulta ja droonista
const VALI := 60.0  # etäisyys, jolla lähipuu vaihtuu kortiksi (forest.gd near_end 38–66 m)
const SALLITTU := 0.05  # keskivärin ero (0..1) kanavaa kohti
const SALLITTU_SUUNTA := 0.1  # ero yhdestä auringon suunnasta
const SALLITTU_RUNKO := 0.1  # rungon kanavien suhteen ero

var out := "user://puut_kuvat"
var cam: Camera3D
var aurinko: DirectionalLight3D
var osa := ""
var laji := ""  # vain tämä puulaji värivertailuun
var vain := PackedStringArray()  # --vain=manty,tyvi_koivu: vain nämä lähikuvat
var vikoja := 0
var mm := StandardMaterial3D.new()  # maa


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
		elif a.begins_with("--osa="):
			osa = a.get_slice("=", 1)
		elif a.begins_with("--laji="):
			laji = a.get_slice("=", 1)
		elif a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	# Valo ja sävykartta kuten pelissä (main.gd _setup_environment), usva pois: se alkaa vasta 90 m:n päästä.
	var env := WorldEnvironment.new()
	var e := Environment.new()
	env.environment = e
	e.sky = Sky.new()
	e.sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.85
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 1.8
	e.ssil_enabled = true
	e.ssil_intensity = 0.6
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.05
	e.adjustment_contrast = 1.05
	add_child(env)
	aurinko = DirectionalLight3D.new()
	aurinko.rotation_degrees = Vector3(-34, 50, 0)
	aurinko.light_color = Color(1.0, 0.93, 0.82)
	aurinko.light_energy = 1.35
	aurinko.shadow_enabled = true
	aurinko.directional_shadow_max_distance = 180.0
	add_child(aurinko)
	var maa := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(3000, 3000)
	mm.albedo_color = Color(0.45, 0.36, 0.3)  # ei vihreä: maa ei sekoitu latvuksen mittaukseen
	mm.roughness = 1.0
	pm.material = mm
	maa.mesh = pm
	add_child(maa)
	cam = Camera3D.new()
	cam.far = 2000.0
	add_child(cam)
	cam.current = true
	if osa == "suunta":
		await _hae_suunta()
	if osa == "saada":
		await _saada()
	elif osa == "lahi":
		mm.albedo_color = Color(0.32, 0.36, 0.2)
		await _lahikuvat()
	elif osa == "myotavalo":
		mm.albedo_color = Color(0.32, 0.36, 0.2)
		await _myotavalo()
	elif osa != "metsa":
		await _vertailu()
		aurinko.rotation_degrees.y = AURINKO[0]
	if osa in ["", "metsa"]:
		mm.albedo_color = Color(0.32, 0.4, 0.2)
		await _metsa()
	print("TESTI valmis" if vikoja == 0 else "TESTI VIKA puiden tasoissa %d vikaa" % vikoja)
	get_tree().quit()


## Lähipuut katsojan korkeudelta: lajit rivissä, rungon tyvi ja kaarna läheltä, metsikkö sisältä ja kameran edessä oleva oksa.
func _lahikuvat() -> void:
	var f := Forest.new()
	add_child(f)
	var lista := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for sp in 5:
		for i in 2:
			lista.append({"pos": Vector3((sp - 2) * 9.0 + i * 3.6 - 1.8, 0, -24.0 - i * 3.0), "h": (2.4 if sp == 4 else 13.0) * (0.92 + 0.16 * i), "sp": sp})
	for i in 260:  # metsikkö katsojan takana
		var p := Vector3(rng.randf_range(-45, 45), 0, rng.randf_range(12, 90))
		var r := rng.randf()
		lista.append({"pos": p, "h": rng.randf_range(1.2, 2.6) if r > 0.85 else rng.randf_range(8.0, 18.0), "sp": 4 if r > 0.85 else 0 if r < 0.4 else 1 if r < 0.62 else 2 if r < 0.8 else 3})
	f.load_list(lista, 5)
	for s: Array in [["lajit", Vector3(0, 1.7, 0), Vector3(0, 6.2, -24), 62.0], ["manty", Vector3(-18, 1.7, -8), Vector3(-18, 7.0, -24), 55.0], ["kuusi", Vector3(-9, 1.7, -8), Vector3(-9, 6.0, -24), 52.0],
			["koivu", Vector3(0, 1.7, -8), Vector3(0, 6.5, -24), 55.0], ["haapa", Vector3(9, 1.7, -8), Vector3(9, 6.5, -24), 55.0], ["pensas", Vector3(18, 1.6, -18), Vector3(18, 1.0, -25), 50.0],
			["tyvi_manty", Vector3(-18.4, 1.5, -21.2), Vector3(-19.7, 0.9, -24), 60.0], ["tyvi_koivu", Vector3(-0.4, 1.5, -21.2), Vector3(-1.7, 0.9, -24), 60.0],
			["tyvi_kuusi", Vector3(-9.0, 1.5, -20.0), Vector3(-10.7, 0.9, -24), 60.0], ["metsikko", Vector3(0, 1.7, 8), Vector3(0, 3.6, 30), 70.0], ["metsikko2", Vector3(10, 1.7, 40), Vector3(-10, 3.0, 60), 70.0],
			["oksa_edessa", Vector3(-9.6, 1.6, -21.3), Vector3(-10.8, 2.2, -24), 70.0]]:
		if not vain.is_empty() and s[0] not in vain:
			continue
		cam.fov = s[3]
		cam.look_at_from_position(s[1], s[2])
		for k in 12:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/lahi_%s.png" % [out, s[0]])


## Männikön reuna 20–90 m:n päässä, aurinko 30 astetta korkealla: takaa, edestä (Paapelin takapiha klo 19, alkuvideon loppu) ja sivulta.
## Latvukset eivät saa näyttää beigeiltä missään suunnassa. --savy=r,g,b kokeilee männyn latvuksen sävyä (forest.gd spec PINE crown), kortti samassa suhteessa.
func _myotavalo() -> void:
	aurinko.rotation_degrees = Vector3(-30, 25, 0)
	var f := Forest.new()
	add_child(f)
	var lista := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 420:
		var r := rng.randf()
		lista.append({"pos": Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-120, -22)), "h": rng.randf_range(9.0, 18.0),
			"sp": Forest.PINE if r < 0.7 else Forest.SPRUCE if r < 0.85 else Forest.BIRCH})
	f.load_list(lista, 7)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--savy="):
			var o: PackedStringArray = a.get_slice("=", 1).split(",")
			var uusi := Vector3(float(o[0]), float(o[1]), float(o[2]))
			for avain: String in ["near", "mid"]:
				var m: ArrayMesh = f._meshes[avain][Forest.PINE]
				for i in m.get_surface_count():
					var sm := m.surface_get_material(i) as ShaderMaterial
					var vanha: Variant = sm.get_shader_parameter("color")
					if avain == "near" and vanha is Vector3:
						set_meta("suhde", uusi / (vanha as Vector3))
						sm.set_shader_parameter("color", uusi)
					elif avain == "mid":
						for k: String in ["savytys", "savytys_yla"]:
							sm.set_shader_parameter(k, sm.get_shader_parameter(k) * (get_meta("suhde") as Vector3))
	for s: Array in [["myota", Vector3(0, 6.0, -40), 60.0, 25.0], ["myota_latvat", Vector3(-4, 10.0, -40), 26.0, 25.0], ["vasta", Vector3(0, 6.0, -40), 60.0, 205.0],
			["vasta_latvat", Vector3(-4, 10.0, -40), 26.0, 205.0], ["sivu", Vector3(0, 6.0, -40), 60.0, 130.0], ["sivu_latvat", Vector3(-4, 10.0, -40), 26.0, 130.0]]:
		cam.fov = s[2]
		cam.look_at_from_position(Vector3(0, 1.7, 0), s[1])
		aurinko.rotation_degrees.y = s[3]
		for k in 12:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/valo_%s.png" % [out, s[0]])


## Kaikki puut yhdellä tasolla: lahi = lähipuut, muuten kortit (varjostimen etäisyysrajat ja näkyvyysalueet auki).
func _taso(f: Node3D, lahi: bool) -> void:
	for avain: String in ["near", "mid", "far"]:
		for m: ArrayMesh in f._meshes[avain]:
			for i in m.get_surface_count():
				var sm := m.surface_get_material(i) as ShaderMaterial
				var nakyy: bool = (avain == "near") == lahi and avain != "far"
				sm.set_shader_parameter("lod_min", 0.0 if nakyy else 1.0e6)
				sm.set_shader_parameter("lod_max", 1.0e6)
	for c in f.get_children():
		if c is MultiMeshInstance3D:
			c.visibility_range_begin = 0.0
			c.visibility_range_end = 0.0


## Kuusi eripituista puuta rivissä VALI metrin päässä.
func _rivi(sp: int) -> Node3D:
	var f := Forest.new()
	add_child(f)
	var lista := []
	for i in 6:
		var hh := (2.6 if sp == 4 else 15.0) * (0.85 + 0.06 * i)
		lista.append({"pos": Vector3((i - 2.5) * (2.6 if sp == 4 else 9.0), 0, -VALI), "h": hh, "sp": sp})
	f.load_list(lista, 7)
	return f


func _kamera(sp: int, kulma: float) -> void:
	var kohde := Vector3(0, 1.4 if sp == 4 else 8.0, -VALI)
	var a := deg_to_rad(maxf(kulma, 0.5) if sp == 4 else kulma)
	cam.fov = 7.0 if sp == 4 else 23.0
	cam.look_at_from_position(kohde + Vector3(0, sin(a), cos(a)) * VALI, kohde)
	for k in 6:
		await get_tree().process_frame


## Latvuksen lineaarinen väri auringon suunnasta riippuen ja kuva.
func _mittaa(suunta: float) -> Array:
	aurinko.rotation_degrees.y = suunta
	for k in 3:
		await get_tree().process_frame
	var im: Image = await Ruutu.otos(self)
	return [_keskivari(im), im]


func _vertailu() -> void:
	for sp in 5:
		if laji != "" and LAJIT[sp] != laji:
			continue
		var f := _rivi(sp)
		for kulma: float in KULMAT:
			await _kamera(sp, kulma)
			var nimi := "%s_%d" % [LAJIT[sp], maxi(int(kulma), 0)]
			var koko: Image = null
			var summa: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  # lineaarinen
			var peitto := [0.0, 0.0]
			var suunnat := [[], []]
			var rungot: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
			for n in 2:
				_taso(f, n == 0)
				for s in AURINKO.size():
					var tulos: Array = await _mittaa(AURINKO[s])
					var l: Color = tulos[0]
					var im: Image = tulos[1]
					suunnat[n].append(l.linear_to_srgb())
					summa[n] += Vector3(l.r, l.g, l.b) / AURINKO.size()
					peitto[n] += l.a / AURINKO.size()
					rungot[n] += _runko(im, sp)
					im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_LANCZOS)
					if koko == null:
						koko = Image.create(im.get_width() * 2, im.get_height() * 4, false, im.get_format())
					koko.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width() * n, im.get_height() * s))
			koko.save_png("%s/vertailu_%s.png" % [out, nimi])  # vasen lähipuu, oikea kortti; rivit auringon suunnat
			var a := Color(summa[0].x, summa[0].y, summa[0].z).linear_to_srgb()
			var b := Color(summa[1].x, summa[1].y, summa[1].z).linear_to_srgb()
			var ero := _ero(a, b)
			print("VARI %s: lähipuu %.3f %.3f %.3f (peitto %.1f %%), kortti %.3f %.3f %.3f (peitto %.1f %%), ero %.3f" % [nimi,
				a.r, a.g, a.b, peitto[0] * 100.0, b.r, b.g, b.b, peitto[1] * 100.0, ero])
			if ero > SALLITTU:
				vikoja += 1
				print("TESTI VIKA %s: kortin väri poikkeaa lähipuusta" % nimi)
			if kulma == KULMAT[0] and sp not in [1, 4]:  # kuusen ja pensaan runko on oksien takana
				# Rungon sävy (kanavien suhde, ei kirkkaus): kortin lehtien sävytys ei saa värjätä runkoa (haapa oli violetti).
				var ra := rungot[0] / maxf(rungot[0][rungot[0].max_axis_index()], 0.001)
				var rb := rungot[1] / maxf(rungot[1][rungot[1].max_axis_index()], 0.001)
				var rero := (ra - rb).abs()
				print("RUNKO %s: lähipuu %.2f %.2f %.2f, kortti %.2f %.2f %.2f" % [LAJIT[sp], ra.x, ra.y, ra.z, rb.x, rb.y, rb.z])
				if rero[rero.max_axis_index()] > SALLITTU_RUNKO:
					vikoja += 1
					print("TESTI VIKA %s: kortin rungon sävy poikkeaa lähipuusta" % LAJIT[sp])
			for s in AURINKO.size():
				var u: Color = suunnat[0][s]
				var w: Color = suunnat[1][s]
				print("VARI %s aurinko %d: lähipuu %.3f %.3f %.3f, kortti %.3f %.3f %.3f, ero %.3f" % [nimi, AURINKO[s], u.r, u.g, u.b, w.r, w.g, w.b,
					_ero(u, w)])
				if _ero(u, w) > SALLITTU_SUUNTA:
					vikoja += 1
					print("TESTI VIKA %s: kortin väri poikkeaa, kun aurinko on suunnassa %d" % [nimi, AURINKO[s]])
		f.queue_free()
		await get_tree().process_frame


## Rivin runkojen keskiväri (sRGB) metrin korkeudella: 3 × 9 kuvapistettä rungon keskeltä.
func _runko(im: Image, sp: int) -> Vector3:
	var v := Vector3.ZERO
	var sk := Vector2(im.get_size()) / get_viewport().get_visible_rect().size
	for i in 6:
		var q := cam.unproject_position(Vector3((i - 2.5) * (2.6 if sp == 4 else 9.0), 1.0, -VALI)) * sk
		for x in 3:
			for y in 9:
				var c := im.get_pixel(clampi(int(q.x) + x - 1, 0, im.get_width() - 1), clampi(int(q.y) + y - 4, 0, im.get_height() - 1))
				v += Vector3(c.r, c.g, c.b) / 162.0
	return v


func _ero(a: Color, b: Color) -> float:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))


## Hakee forest.gd:n SUUNTA-arvon: kuinka paljon kirkkaampi latvus on myötävalossa kuin vastavalossa (lähipuu ja kortti eri arvoilla).
## Aja ennen sävyjen hakua (--osa=saada), koska suunta muuttaa myös kortin kirkkautta.
func _hae_suunta() -> void:
	var arvot := [-0.2, 0.0, 0.2, 0.4, 0.6]
	var parhaat := []
	for sp in 5:
		if laji != "" and LAJIT[sp] != laji:
			continue
		var f := _rivi(sp)
		var virhe := []
		virhe.resize(arvot.size())
		virhe.fill(0.0)
		for kulma: float in [KULMAT[0], KULMAT[1]]:
			await _kamera(sp, kulma)
			_taso(f, true)
			var lahi: float = await _suuntasuhde()
			_taso(f, false)
			var rivi := ""
			for i in arvot.size():
				for m: ArrayMesh in f._meshes.mid:
					for k in m.get_surface_count():
						(m.surface_get_material(k) as ShaderMaterial).set_shader_parameter("suunta", arvot[i])
				var q: float = await _suuntasuhde()
				virhe[i] += absf(log(q / lahi))
				rivi += "  %.1f: %.2f" % [arvot[i], q]
			print("SUUNTA %s kulma %d: myötävalo / vastavalo lähipuu %.2f, kortti%s" % [LAJIT[sp], kulma, lahi, rivi])
		parhaat.append("%.1f" % arvot[virhe.find(virhe.min())])
		f.queue_free()
		await get_tree().process_frame
	print("SUUNTA paras: [%s]" % ", ".join(parhaat))


## Latvuksen vihreän suhde myötävalossa ja vastavalossa (lineaarinen).
func _suuntasuhde() -> float:
	var g := []
	for s in AURINKO.size():
		g.append(((await _mittaa(AURINKO[s]))[0] as Color).g)
	return (g[0] + g[3]) / maxf(g[1] + g[2], 0.0001)


## Hakee kortin sävyt mittaamalla: kerrotaan lähipuun ja kortin suhteella, kunnes väri täsmää. Tulostaa forest.gd:n vakiot.
func _saada() -> void:
	var gl := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var askel := 0.8 if gl else 1.0
	var kierroksia := 5 if gl else 4
	for k in 2:
		var tulokset := []
		for sp in 5:
			var f := _rivi(sp)
			await _kamera(sp, KULMAT[k])
			var savy: Vector3 = ([Forest.SAVYTYS_GL, Forest.SAVYTYS_YLA_GL] if gl else [Forest.SAVYTYS, Forest.SAVYTYS_YLA])[k][sp]
			_taso(f, true)
			var lahi := Vector3.ZERO
			for s: float in [AURINKO[0], AURINKO[2]]:
				var l: Color = (await _mittaa(s))[0]
				lahi += Vector3(l.r, l.g, l.b) / 2.0
			_taso(f, false)
			var suhde := Vector3.ONE
			for kierros in kierroksia:
				_savy(f, savy)
				var kortti := Vector3.ZERO
				for s: float in [AURINKO[0], AURINKO[2]]:
					var l: Color = (await _mittaa(s))[0]
					kortti += Vector3(l.r, l.g, l.b) / 2.0
				suhde = lahi / kortti
				print("SAADA %s kulma %d kierros %d: sävy %.2f %.2f %.2f, lähipuu / kortti %.2f %.2f %.2f" % [LAJIT[sp], KULMAT[k], kierros,
					savy.x, savy.y, savy.z, suhde.x, suhde.y, suhde.z])
				if kierros < kierroksia - 1:
					var q := suhde.clamp(Vector3.ONE * 0.4, Vector3.ONE * 2.5)
					savy *= Vector3(pow(q.x, askel), pow(q.y, askel), pow(q.z, askel))
			tulokset.append("Vector3(%.2f, %.2f, %.2f)" % [savy.x, savy.y, savy.z])
			f.queue_free()
			await get_tree().process_frame
		print("SAADA const %s%s := [%s]" % [["SAVYTYS", "SAVYTYS_YLA"][k], "_GL" if gl else "", ", ".join(tulokset)])


func _savy(f: Node3D, savy: Vector3) -> void:
	for m: ArrayMesh in f._meshes.mid:
		for i in m.get_surface_count():
			var sm := m.surface_get_material(i) as ShaderMaterial
			sm.set_shader_parameter("savytys", savy)
			sm.set_shader_parameter("savytys_yla", savy)


## Latvuksen lineaarinen keskiväri: vihreät pisteet, joten taivas, runko ja maa jäävät pois.
## a = peitto.
func _keskivari(im: Image) -> Color:
	var s := Vector3.ZERO
	var n := 0
	var kaikki := 0
	for y in range(0, im.get_height(), 2):
		for x in range(0, im.get_width(), 2):
			var c := im.get_pixel(x, y)
			kaikki += 1
			if c.g > c.r * 1.03 and c.g > c.b * 1.12:
				var l := c.srgb_to_linear()
				s += Vector3(l.r, l.g, l.b)
				n += 1
	return Color(s.x / maxi(n, 1), s.y / maxi(n, 1), s.z / maxi(n, 1), float(n) / kaikki)


func _metsa() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var lista := []
	for i in 5200:
		var p := Vector3(rng.randf_range(-260, 260), 0, rng.randf_range(-420, 40))
		if p.z > -100.0 and absf(p.x) < 60.0:
			continue  # kenttä
		var r := rng.randf()
		var sp := Forest.PINE if r < 0.45 else (Forest.SPRUCE if r < 0.75 else (Forest.BIRCH if r < 0.93 else Forest.ASPEN))
		lista.append({"pos": p, "h": rng.randf_range(9.0, 19.0), "sp": sp})
	var f := Forest.new()
	add_child(f)
	f.load_list(lista, 9)
	for s: Array in [["kentta", Vector3(0, 1.7, 0), Vector3(0, 9, -110), 60.0], ["reuna", Vector3(0, 1.7, 0), Vector3(-20, 8, -110), 25.0],
			["siirtyma", Vector3(0, 1.7, 0), Vector3(-75, 8, -60), 45.0], ["yla_35", Vector3(0, 75, 40), Vector3(0, 0, -150), 60.0],
			["yla_80", Vector3(0, 160, -200), Vector3(0, 0, -230), 60.0]]:
		cam.fov = s[3]
		cam.look_at_from_position(s[1], s[2])
		for k in 30:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s.png" % [out, s[0]])
	var t := Time.get_ticks_usec()
	for k in 20:
		await Ruutu.piirra(self)
	print("NOPEUS metsä %.1f ms/ruutu, kolmioita %d, piirtoja %d" % [(Time.get_ticks_usec() - t) / 20000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
