extends Node
## Pelin kaikki kyltit paikoillaan kuvina: etsii kartan jokaisen kyltin (B.sign_plate, kyltit.gd ja irralliset Label3D-tekstit),
## kuvaa sen siltä puolelta, jolta se näkyy, ja kokoaa kuvat numeroiduiksi arkeiksi (arkki_00.png …, 5 x 5 kuvaa). Loki kertoo
## numeron, tekstin, koon, solmun ja sen, onko teksti irrallinen (ei kylttilevyä) tai seinän sisällä.
## Ajo: tools/testit/aja.sh tscn tools/testit/kyltit_kuvat.tscn [--kartta=vaala|kajaani|neittava|mokki|retket] [--vain=<tekstin osa>[,…]] [--isot]
## [--osa=1/3] [--kaikki] [--peittaja]
## --vain="=op": tarkalleen tämä teksti eikä tekstin osa.
## --kartta=huoneet [--huone=siitari,asema]: sisätilat (sisatilat_kuvat.gd PAIKAT) vierekkäin ilman muuta maailmaa, myös --tarkista.
## --kartta=retket: taksimatkojen kohteet (RETKET) vierekkäin ilman muuta maailmaa, valmis alle minuutissa. --kartta=varuskunta samoin.
## Rekisterikilvet, automerkit ja tikkataulujen numerot jäävät pois (--kaikki ottaa nekin).
## Vapaasti seisovasta kaksipuolisesta kyltistä tulee kaksi kuvaa: edestä ja takaa (TAKAA), koska tolpat voivat peittää takapuolen tekstin.
## Samaa kylttiä (teksti ja koko) kuvataan enintään kaksi, --kaikki kuvaa kaikki. --osa=1/3 kuvaa joka kolmannen, joten osat voi ajaa
## rinnakkain omissa ajokansioissaan. Numero on sama osista ja rajauksista riippumatta.
## --paikat: onko kyltti järkevässä paikassa: kuva kauempaa pelaajan silmän korkeudelta (kyltti ja maa näkyvissä) ja PAIKKA-rivi:
## alareunan korkeus maasta, vapaa matka edessä, matka takana olevaan pintaan ja HUOM, jos jokin on epäilyttävää.
## --tarkista: ei kuvia vaan mittaus kolmioista (kyltti_tarkistus.gd): LÄPI, PEITTÄÄ, IRTI, IKKUNA, OSIN TYHJÄN PÄÄLLÄ, YLI REUNAN.
## --isot: jokaisesta kyltistä myös oma kuva täydessä koossa (kyltti_<nro>.png).

const Ruutu := preload("res://tools/testit/ruutu.gd")
const KUVA := Vector2i(480, 270)
const RIVISSA := 5
const RETKET := ["lampi", "hanhikivi", "manamansalo", "paltaniemi", "kuhmo", "hiidenportti", "pyhakoski", "kajaani", "kalajoki", "raate"]

var _out := "user://kyltit"
var _kartta := "vaala"
var _kohteet := []  # retket ja varuskunta: retki_<nimi>.gd ilman muuta maailmaa
var _vain := PackedStringArray()
var _huone := PackedStringArray()  # --huone
var _isot := false
var _toistot := false  # --kaikki
var _peitto := false  # --peittaja
var _paikat := false  # --paikat
var _tarkistus: RefCounted  # --tarkista
var _loytoja := 0
var _osa := Vector2i(1, 1)  # osa / osia
var _autot := RegEx.create_from_string("^([A-ZÅÄÖ]{2,3}-\\d{1,3}|V\\d{1,2}|\\d{1,2}|VOLVO|SAAB|LADA|HD|TOYOTA|DATSUN|FORD|OPEL|NISSAN|MAZDA|VW|SKODA|ESCORT|FIAT)$")  # rekisterikilvet, automerkit ja tikkataulun numerot
var _main: Node3D
var _w: Node3D
var _mt: Node3D
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kartta="):
			_kartta = a.trim_prefix("--kartta=")
		elif a.begins_with("--vain="):
			_vain = a.trim_prefix("--vain=").to_lower().split(",", false)
		elif a.begins_with("--huone="):
			_huone = a.trim_prefix("--huone=").split(",", false)
		elif a == "--tarkista":
			_tarkistus = load("res://tools/testit/kyltti_tarkistus.gd").new()
		elif a == "--paikat":
			_paikat = true
		elif a == "--isot":
			_isot = true
		elif a == "--peittaja":
			_peitto = true
		elif a == "--kaikki":
			_toistot = true
		elif a.begins_with("--osa="):
			var o := a.trim_prefix("--osa=").split("/")
			_osa = Vector2i(int(o[0]), int(o[1]))
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	if _kartta == "varuskunta":
		_kohteet = ["varuskunta"]
	if _kartta == "huoneet":
		_kohteet = ["huoneet"]
	if not _kohteet.is_empty() or _kartta == "retket":
		_retket()
		_aja.call_deferred()
		return
	load("res://scripts/main.gd").skip_menu = true
	_main = load("res://main.tscn").instantiate()
	add_child(_main)
	_aja.call_deferred()


## Retkikohteet 3 km:n välein, taivas ja aurinko kuten päivällä.
func _retket() -> void:
	_main = Node3D.new()
	add_child(_main)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.68, 0.85)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	we.environment.ambient_light_energy = 0.7
	_main.add_child(we)
	var aurinko := DirectionalLight3D.new()
	aurinko.rotation_degrees = Vector3(-50, 30, 0)
	aurinko.shadow_enabled = true
	_main.add_child(aurinko)
	_w = Node3D.new()
	_main.add_child(_w)
	if _kohteet.is_empty():
		_kohteet = RETKET
	if _kartta == "huoneet":
		_huoneet()
		return
	for i in _kohteet.size():
		var k: Node3D = load("res://scripts/retki_%s.gd" % _kohteet[i]).new()
		k.name = _kohteet[i]
		k.position.x = i * 3000.0  # vesi ja taivaanranta ulottuvat satoja metrejä: naapurit eivät saa näkyä
		_w.add_child(k)


## Sisätilat 150 m:n välein, kukin kerran (samassa taskussa olevat paikat ovat samaa skriptiä samoin asetuksin).
func _huoneet() -> void:
	var paikat: Dictionary = load("res://tools/testit/sisatilat_kuvat.gd").PAIKAT
	var tehdyt := {}
	for nimi: String in paikat:
		var d: Array = paikat[nimi]
		var avain := "%s %s" % [d[0], d[2]]
		if tehdyt.has(avain) or (_huone.size() > 0 and not nimi in _huone):
			continue
		tehdyt[avain] = true
		var k: Node3D = load("res://scripts/%s.gd" % d[0]).new()
		for a: String in d[2]:
			k.set(a, d[2][a])
		k.name = nimi
		k.position.x = tehdyt.size() * 150.0
		_w.add_child(k)
		if k.has_method("ensure_built"):
			k.ensure_built()
		if nimi == "asema":
			k.enter("Vaala")
			k.set_board("LÄHTEVÄT JUNAT\n11.42  Kajaani (Kontiomäki)  1\n15.05  Kajaani (Kontiomäki)  1")
		elif k.has_method("enter"):  # huone rakentuu vasta sisään mentäessä
			k.enter()


func _aja() -> void:
	if _kohteet.is_empty():
		await _pelin_kartta()
	_cam = Camera3D.new()
	_cam.far = 160.0  # lähikuva: kaukomaisema vain hidastaa
	_cam.fov = 45.0
	_main.add_child(_cam)
	for n in _main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	if _kartta == "retket":  # yleiskuva kunkin kohteen omasta kamerasta: retki_<nimi>.png
		for k in _w.get_children():
			for c: Camera3D in k.find_children("*", "Camera3D", true, false):
				c.current = true
				await get_tree().process_frame
				(await Ruutu.otos(self)).save_png("%s/retki_%s.png" % [_out, k.name])
				break
	await _kuvaa_kaikki()


func _pelin_kartta() -> void:
	while _main.get("mokki") == null:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	_main.clock_min = 12 * 60
	_main.set_process_unhandled_input(false)
	_main._start_mopo(false)
	for n in 5:
		await get_tree().process_frame
	_mt = _main.mopo_trip
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	if _kartta == "kajaani":
		_w = load("res://scripts/kajaani.gd").new()
		_w.position = load("res://scripts/main.gd").KAJAANI_POS  # pelin paikka: kaukana origosta sijainti pyöristyy 2 mm:iin
		_main.add_child(_w)
		_w.ensure_built()
	elif _kartta == "mokki":
		_main.mokki.ensure_built()
		_w = _main.mokki
	else:
		if _kartta == "vaala":
			await _mt.vaala_rakenna(func(_teksti: String, _osa: float) -> void: pass)
		_mt.set_world(_kartta)
		_w = _mt.vaala if _kartta == "vaala" else _mt.neittava


func _kuvaa_kaikki() -> void:
	var kaikki := _kyltit()
	print("KYLTIT %s: %d kylttiä tai tekstiä" % [_kartta, kaikki.size()])
	var arkki: Image = null
	var a_nro := 0
	var i := 0
	var nro := -1
	var montako := {}
	for q: Dictionary in kaikki:
		nro += 1
		var laji := "%s/%.1f/%s" % [q.teksti, q.koko.x, q.irti]
		montako[laji] = int(montako.get(laji, 0)) + 1
		if not is_instance_valid(q.n) or (montako[laji] > 2 and not _toistot) or nro % _osa.y != _osa.x - 1:
			continue
		if _tarkistus != null:
			await _mittaa(q, nro)
			i += 1
			continue
		var kuvat := await _kuvaa_paikka(q, nro) if _paikat else await _kuvaa(q)
		for kk in kuvat.size():
			var im: Image = kuvat[kk]
			if _isot:
				im.save_png("%s/kyltti_%04d%s.png" % [_out, nro, ["", "_takaa"][kk]])
			im.resize(KUVA.x, KUVA.y, Image.INTERPOLATE_LANCZOS)
			im.convert(Image.FORMAT_RGB8)
			if arkki == null:
				arkki = Image.create(KUVA.x * RIVISSA, KUVA.y * RIVISSA, false, Image.FORMAT_RGB8)
			var k := i % (RIVISSA * RIVISSA)
			arkki.blit_rect(im, Rect2i(Vector2i.ZERO, KUVA), Vector2i((k % RIVISSA) * KUVA.x, (k / RIVISSA) * KUVA.y))
			print("KYLTTI %04d arkki %02d ruutu %d,%d %s%s | %.2f x %.2f m | %s | %s" % [nro, a_nro, k / RIVISSA + 1, k % RIVISSA + 1,
				"IRRALLINEN" if q.irti else "levy", ["", " TAKAA"][kk], q.koko.x, q.koko.y, str(q.teksti).replace("\n", " / "), q.polku])
			i += 1
			if i % (RIVISSA * RIVISSA) == 0:
				arkki.save_png("%s/arkki_%02d.png" % [_out, a_nro])
				arkki = null
				a_nro += 1
	if arkki != null:
		arkki.save_png("%s/arkki_%02d.png" % [_out, a_nro])
	for laji: String in montako:
		if montako[laji] > 2:
			print("KYLTIT samoja %d: %s" % [montako[laji], laji.replace("\n", " / ")])
	print("KYLTIT OK: %d %s" % [i, "kuvattu" if _tarkistus == null else "mitattu, löydöksiä %d" % _loytoja])
	get_tree().quit()


## Kartan kyltit: jokainen kylttilevy kerran (Label3D:n vanhempi, jolla on leveys) ja irralliset tekstit.
func _kyltit() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var nahdyt := {}
	for l: Node in _w.find_children("*", "Label3D", true, false) + _w.find_children("*", "Node3D", true, false).filter(
			func(m: Node) -> bool: return m.has_meta("kyltti")):
		var n := l as Node3D
		var irti := true
		var p := n
		while p != null and p != _w:
			if p.has_meta("width") or p.has_meta("kyltti"):
				n = p
				irti = false
				break
			p = p.get_parent() as Node3D
		if nahdyt.has(n) or not n.is_visible_in_tree():
			continue  # piilossa oleva (kauppa-auto, toinen vuodenaika) kuvataan omassa testikohtauksessaan
		nahdyt[n] = true
		var teksti: String = str(n.get_meta("kyltti")) if n.has_meta("kyltti") else ((l as Label3D).text if l is Label3D else "")
		if teksti.strip_edges() == "" or (_vain.size() > 0 and not Array(_vain).any(func(v: String) -> bool: return teksti.to_lower() == v.substr(1) if v.begins_with("=") else v in teksti.to_lower())):
			continue
		if irti and not _toistot and _autot.search(teksti) != null:
			continue
		var koko := Vector2(1, 0.4)
		if n.has_meta("width"):
			koko = Vector2(n.get_meta("width"), n.get_meta("height"))
		elif l is Label3D:
			var bb := (l as Label3D).get_aabb()
			koko = Vector2(bb.size.x, bb.size.y)
		var sk := n.global_basis.get_scale()
		out.append({"n": n, "teksti": teksti, "koko": koko * Vector2(absf(sk.x), absf(sk.y)), "irti": irti, "polku": str(_w.get_path_to(n)).right(60)})
	return out


## --peittaja: mitkä verkot ja MultiMesh-osat ovat kyltin edessä (enintään 3 m, laatikko leikkaa suoran kyltistä kameraan).
func _peittajat(q: Dictionary, kamera: Vector3) -> void:
	var o: Vector3 = (q.n as Node3D).global_position
	for gi: Node in _w.find_children("*", "GeometryInstance3D", true, false):
		if (q.n as Node).is_ancestor_of(gi) or not (gi as Node3D).is_visible_in_tree():
			continue
		var osat: Array = []
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			osat.append([(gi as MeshInstance3D).global_transform, (gi as MeshInstance3D).mesh.get_aabb()])
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null and (gi as MultiMeshInstance3D).multimesh.mesh != null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				osat.append([(gi as MultiMeshInstance3D).global_transform * mm.get_instance_transform(i), mm.mesh.get_aabb()])
		for os: Array in osat:
			var bb: AABB = os[1]
			if bb.size.length() * (os[0] as Transform3D).basis.get_scale().length() > 15.0:
				continue  # yhdistetty verkko
			var inv := (os[0] as Transform3D).affine_inverse()
			if bb.intersects_segment(inv * (o + (kamera - o).normalized() * 0.1), inv * kamera):
				print("PEITTÄJÄ %s: %s %s paikassa %s" % [str(q.teksti).left(20).replace("\n", " / "), _w.get_path_to(gi), bb.size * (os[0] as Transform3D).basis.get_scale(),
					(q.n as Node3D).global_transform.affine_inverse() * (os[0] as Transform3D).origin])


## Kuva edestä (+Z) ja takaa, jos sielläkin on tekstiä ja tilaa. Seinässä oleva kyltti kuvataan siltä puolelta, jolla on tilaa.
func _kuvaa(q: Dictionary) -> Array[Image]:
	var n: Node3D = q.n
	var o := n.global_position
	if _kartta in ["vaala", "neittava"]:  # maaston ja talojen lataus seuraa mopoa: mopo kyltin sivuun, ei kuvan eteen
		_mt.mopo.global_position = o + n.global_basis.x.normalized() * (q.koko.x / 2.0 + 14.0)
		_mt.mopo.speed = 0.0
		for i in 3:
			await get_tree().physics_frame
		_mt._raja_kesken = true
		_mt.set_world(_kartta)
	if _kohteet.is_empty():
		_main._env.fog_enabled = false
	var z := n.global_basis.z.normalized()
	var d := clampf(maxf(q.koko.x * 1.15, q.koko.y * 1.9) + 0.6, 1.0, 40.0)
	var avaruus := _main.get_world_3d().direct_space_state
	var tila := {}
	for s: float in [1.0, -1.0]:
		var ray := PhysicsRayQueryParameters3D.create(o + z * s * 0.12 + Vector3(0, 0.02, 0), o + z * s * d)
		var hit := avaruus.intersect_ray(ray)
		tila[s] = d if hit.is_empty() else o.distance_to(hit.position)
	var puolet: Array[float] = [1.0 if tila[1.0] >= minf(tila[-1.0], d * 0.6) - 0.05 else -1.0]
	if puolet[0] > 0.0 and tila[-1.0] >= d * 0.6 and _teksti_takana(n):
		puolet.append(-1.0)
	var out: Array[Image] = []
	for s in puolet:
		var paras := z * s
		var sivu := paras.cross(Vector3.UP).normalized()
		_cam.look_at_from_position(o + paras * maxf(minf(d, tila[s] - 0.1), 0.5) + sivu * d * 0.25 + Vector3(0, d * (0.5 if _kartta == "retket" else -0.06), 0), o, Vector3.UP)  # retkillä pelin kamera on ylhäällä
		if _peitto:
			_peittajat(q, _cam.global_position)
		if _w.has_method("h"):  # rinteessä kamera ei saa jäädä maan sisään
			var kp: Vector3 = _w.to_local(_cam.global_position)
			var maa := float(_w.h(kp.x, kp.z)) + 0.6
			if kp.y < maa:
				kp.y = maa
				_cam.look_at_from_position(_w.to_global(kp), o, Vector3.UP)
		_cam.current = true
		await get_tree().process_frame  # peli voi ottaa oman kameransa takaisin, kun kuvauspaikka vaihtuu
		_cam.current = true
		var im := await Ruutu.otos(self)
		for yritys in 5:
			if get_viewport().get_camera_3d() == _cam:
				break
			_cam.current = true
			await get_tree().process_frame
			im = await Ruutu.otos(self)
		out.append(im)
	return out


## --tarkista: kiinnityksen mittaus, rivi vain löydöksistä.
func _mittaa(q: Dictionary, nro: int) -> void:
	var n: Node3D = q.n
	if _kartta in ["vaala", "neittava"]:
		_mt.mopo.global_position = n.global_position + n.global_basis.x.normalized() * (q.koko.x / 2.0 + 30.0)
		_mt.mopo.speed = 0.0
		for i in 3:
			await get_tree().physics_frame
		_mt._raja_kesken = true
		_mt.set_world(_kartta)
		_tarkistus.keraa(_w)
	elif nro % 500 == _osa.x - 1:
		_tarkistus.keraa(_w)
	var loyto: PackedStringArray = _tarkistus.tarkista(_w, n, q.koko)
	if not loyto.is_empty():
		_loytoja += 1
		print("TARKISTA %04d %s | %.2f x %.2f m | %s | %s" % [nro, str(q.teksti).replace("\n", " / ").left(34), q.koko.x, q.koko.y, "; ".join(loyto), str(q.polku).right(50)])


## --paikat: yksi kuva 5–14 m:n päästä sieltä, missä edessä on tilaa, ja mitat.
func _kuvaa_paikka(q: Dictionary, nro: int) -> Array[Image]:
	var n: Node3D = q.n
	var o := n.global_position
	if _kartta in ["vaala", "neittava"]:
		_mt.mopo.global_position = o + n.global_basis.x.normalized() * (q.koko.x / 2.0 + 30.0)
		_mt.mopo.speed = 0.0
		for i in 3:
			await get_tree().physics_frame
		_mt._raja_kesken = true
		_mt.set_world(_kartta)
	if _kohteet.is_empty():
		_main._env.fog_enabled = false
	var z := n.global_basis.z
	z.y = 0.0
	if z.length() < 0.05:
		z = Vector3(0, 0, 1)
	z = z.normalized()
	var avaruus := _main.get_world_3d().direct_space_state
	var vapaa := {}
	var haluttu := clampf(q.koko.x * 1.6 + 4.0, 6.0, 16.0)
	for s: float in [1.0, -1.0]:
		var hit := avaruus.intersect_ray(PhysicsRayQueryParameters3D.create(o + z * s * 0.25, o + z * s * haluttu))
		vapaa[s] = haluttu if hit.is_empty() else o.distance_to(hit.position)
	var s := 1.0 if vapaa[1.0] >= minf(vapaa[-1.0], 3.0) or not _teksti_takana(n) else -1.0
	var kartta: Node3D = _w
	for kohde: Node3D in _w.get_children() if not _kohteet.is_empty() else []:
		if kohde.is_ancestor_of(n):
			kartta = kohde
	var maa := _maan_korkeus(kartta, o + z * s * 0.6)
	var ala: float = o.y - q.koko.y / 2.0 - maa
	var huom := PackedStringArray()
	if ala < 0.05 and absf(n.global_basis.z.normalized().y) < 0.7:  # lappeellaan oleva laatta kuuluu maahan
		huom.append("maassa")
	elif ala > 7.0:
		huom.append("korkealla")
	if vapaa[s] < 2.0:
		huom.append("edessä este")
	if _w.has_method("nearest_street"):
		var lp := _w.to_local(o)
		var ks: Array = _w.nearest_street(Vector2(lp.x, lp.z))
		if not ks.is_empty() and float(ks[2]) < 2.5:
			huom.append("ajoradalla %s" % str(ks.slice(1)).left(40))
	if kartta.has_method("_road_at"):  # varuskunta: levyn päiden kohdalla ajorata
		for x: float in [-0.4, 0.0, 0.4]:
			var lp := kartta.to_local(o + n.global_basis.x.normalized() * q.koko.x * x)
			if kartta._road_at(Vector2(lp.x, lp.z) + kartta.CENTER) == 2 and not "ajoradalla" in huom:
				huom.append("ajoradalla")
	print("PAIKKA %04d %s | alareuna %.2f m | edessä %.1f m, takana %.1f m | %s%s" % [nro, str(q.teksti).replace("\n", " / ").left(40), ala, vapaa[s], vapaa[-s],
		"HUOM " if not huom.is_empty() else "", ", ".join(huom)])
	var d := maxf(minf(haluttu, vapaa[s] - 0.3), 1.5)
	var k := o + z * s * d + z.cross(Vector3.UP) * s * d * 0.35
	k.y = maxf(maa, _maan_korkeus(kartta, k)) + 1.7
	_cam.fov = 65.0
	_cam.look_at_from_position(k, Vector3(o.x, lerpf(maa, o.y, 0.6), o.z), Vector3.UP)
	var out: Array[Image] = []
	for yritys in 5:
		_cam.current = true
		await get_tree().process_frame
		_cam.current = true
		var im := await Ruutu.otos(self)
		if get_viewport().get_camera_3d() == _cam or yritys == 4:
			out.append(im)
			break
	return out


## Kartan maanpinta pisteen alla; kartta ilman korkeusfunktiota (retkikohde) on tasainen.
func _maan_korkeus(kartta: Node3D, p: Vector3) -> float:
	if not kartta.has_method("h"):
		return kartta.global_position.y
	var l := kartta.to_local(p)
	return kartta.to_global(Vector3(l.x, float(kartta.h(l.x, l.z)), l.z)).y


func _teksti_takana(n: Node3D) -> bool:
	for l: Node3D in n.find_children("*", "Label3D", true, false):
		if l.global_basis.z.dot(n.global_basis.z) < -0.5 * n.global_basis.z.length():
			return true
	return false
