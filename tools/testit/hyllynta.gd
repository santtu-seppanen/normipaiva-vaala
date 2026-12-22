extends Node3D
## Rintojen hyllyntä koon mukaan (Elastic.jiggle_params, Character._update_jiggle): sama hahmo rinnakkain vanhalla
## jousella (koosta riippumaton: 3,5 Hz, vaakasuunta 0,35) ja koon mukaisella. Liikkeet: seisonta, ravistus (hartioiden
## shimmy kuten kaarmetanssi.gd SHIMMY, 3 Hz), ravistuksen loppu (vaimeneminen), kävely, hölkkä ja juoksu.
## Asento askelletaan käsin (1/60 s), joten luvut ovat toistettavia. Virheet: "TESTI VIKA ...".
## Tallentaa rintojen keskipisteen radan (rata_<hahmo>_<liike>.csv) jousen arvojen laskemista varten
## (tools/testit/hyllynta_sovitus.py). Kuvat tanssijasta jokaisen liikkeen ääriasennoista.
## aja.sh tscn tools/testit/hyllynta.tscn; video (vertailu rinnakkain): aja.sh --video tscn tools/testit/hyllynta.tscn

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Elastic := preload("res://scripts/elastic.gd")
const KBaari := preload("res://scripts/kajaani_baari_interior.gd")
const Kaarmetanssi := preload("res://scripts/kaarmetanssi.gd")

const DT := 1.0 / 60.0
const VALI := 0.42  # parin hahmot tämän verran keskiviivan sivuilla
const U := Vector3.UP
const F := Vector3(0, 0, -1)  # hahmon etusuunta (kuten kaarmetanssi.gd)
# Liikkeet: nimi, klippi, nopeus, ravistus, lämmittely (s), mittaus (s), kävelyvauhti videossa (m/s).
const LIIKKEET := [
	["seisonta", "Idle", 1.0, false, 2.0, 2.0, 0.0],
	["ravistus", "Idle", 1.0, true, 2.0, 3.0, 0.0],
	["kavely", "Walk", 1.0, false, 2.0, 4.0, 0.9],
	["holkka", "Jog_Fwd", 1.0, false, 2.0, 3.0, 2.4],
	["juoksu", "Sprint", 1.0, false, 2.0, 3.0, 4.0],
]
const LOPPU_S := 3.0  # ravistuksen jälkeen seurataan tämän verran
const LEPO_MM := 3.0  # hyllyntä on vaimennut, kun siirto pysyy tämän alla (Idlen hengitys antaa n. 1,5 mm)
const SIVU_MM := 26.0  # ravistuksen sivusiirron yläraja: isompi siirto taittaa rinnan ulkoreunan (painokentän reuna)

var out := "user://hyllynta"
var cam: Camera3D
var viat := 0
var parit := []  # {nimi, a (vanha jousi), b (koon mukainen), raja (mm), tulos}
var _video_t := 0.0
var _video_ravistus := {}  # pari -> voimakkuus 0..1 (videon _process asettaa ohitukset)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.13, 0.16)
	env.environment.ambient_light_color = Color(0.8, 0.76, 0.8)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 24, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(12, 0.1, 140)), Vector3(0, -0.05, 40), Color(0.5, 0.42, 0.4))
	for i in 111:
		B.mesh(self, B.boxm(Vector3(12, 0.004, 0.03)), Vector3(0, 0.001, -10.0 + i), Color(0.3, 0.24, 0.24))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30.0
	cam.look_at_from_position(Vector3(0, 1.25, 2.4), Vector3(0, 1.2, 0))
	_run.call_deferred()


## Piirto myös, kun ikkuna on peitossa (main.gd _draw_when_hidden): muuten kuvan odotus jää jumiin (V-373).
func _piirra_piilossa() -> void:
	if DisplayServer.get_name() == "headless" or Engine.get_write_movie_path() != "":
		return
	var last := [-1, 0]
	get_tree().process_frame.connect(func() -> void:
		var drawn := Engine.get_frames_drawn()
		last[1] = last[1] + 1 if drawn == last[0] else 0
		last[0] = drawn
		if last[1] >= 2:
			RenderingServer.force_draw(false))


func _vika(s: String) -> void:
	viat += 1
	print("TESTI VIKA hyllynta: ", s)


func _tarkista(ok: bool, s: String) -> void:
	print("HY   %s %s" % ["ok  " if ok else "VIKA", s])
	if not ok:
		_vika(s)


func _luo(look: Dictionary, x: float) -> Node3D:
	var ch: Node3D = Looks.make(self, look)
	ch.position = Vector3(x, 0, 0)
	ch.rotation.y = B.yaw_to(Vector3(0, 0, 1))  # kasvot kameraan (+Z): hahmon oikea = maailman -X
	ch.set_process(false)  # asento askelletaan käsin
	ch.play("Idle", 0.0)
	ch._update_pose(0.0)
	return ch


func _pari(nimi: String, look: Dictionary) -> Dictionary:
	var p := {"nimi": nimi, "a": _luo(look, -VALI), "b": _luo(look, VALI), "tulos": {}}
	p["raja"] = float(Elastic.jiggle_params("rinta", p.b.body_shape).max) * 1000.0
	parit.append(p)
	return p


## Vanha jousi vertailuhahmolle: Elastic.JIGGLE:n perusarvot ilman koon vaikutusta (sama suurin siirto).
func _vanha(ch: Node3D, uudet_arvot := false) -> void:
	var prm: Dictionary = Elastic.JIGGLE.rinta
	var bi: int = ch.skeleton.find_bone(prm.bone)
	var uusi := []
	var muuttui := false
	for j: Array in ch._jig:
		if j[0] == "rinta":
			if float(j[8]) < 0.0:  # oikean rinnan jousi pois: ennen rinnoilla oli yksi yhteinen jousi keskiviivalla
				muuttui = true
				continue
			if float(j[8]) > 0.0:
				j[2] = ch.skeleton.get_bone_global_rest(bi).affine_inverse() * (prm.center as Vector3)
				j[8] = 0.0
				muuttui = true
			if not uudet_arvot:
				j[3] = {"hz": prm.hz, "hz_side": prm.hz, "zeta": prm.zeta, "side": prm.side, "pari": 0.0,
					"max": float(prm.max) * Elastic.jiggle_gain("rinta", ch.body_shape)}
		uusi.append(j)
	if muuttui:
		ch._jig = uusi
		ch._jig_taso = []
		ch._jig_valid = false  # ajopiste vaihtui: jousi lepoon seuraavalla ruudulla
		ch._set_jiggle("rinta_ero", Vector3.ZERO)


## Hartioiden shimmy kuten tupsuliikkeessä (kaarmetanssi.gd): rinnan kierto ja sivutaivutus, solisluiden nosto.
func _ravista(ch: Node3D, t: float, env: float) -> void:
	var sm: Array = Kaarmetanssi.SHIMMY
	var ws: float = TAU * Kaarmetanssi.SPIN_HZ
	var q := Quaternion(U, sm[0] * env * sin(t * ws)) * Quaternion(F, sm[1] * env * cos(t * ws))
	ch.set_override("spine_03", q.get_axis().normalized() if q.get_angle() > 1e-5 else U, q.get_angle())
	ch.set_override("clavicle_l", F, sm[2] * env * sin(t * ws))
	ch.set_override("clavicle_r", F, sm[2] * env * sin(t * ws))


## Rintojen hyllyntäsiirto (mm) hahmon akseleilla: x sivu (hahmon oikea), y pysty, z etu-taka.
## puoli: 0 = rintojen keskiarvo, +1 vasen rinta, -1 oikea; 2 = se rinta, jonka siirto on suurempi.
func _siirto(ch: Node3D, puoli := 2.0) -> Vector3:
	var u: Vector3 = ch.jig_u.get("rinta", Vector3.ZERO)
	var e: Vector3 = ch.jig_u.get("rinta_ero", Vector3.ZERO)
	if puoli == 2.0:
		u = u + e if (u + e).length() >= (u - e).length() else u - e
	else:
		u += e * puoli
	var w: Vector3 = ch.body_mi.global_basis * u
	var b: Basis = ch.global_basis.orthonormalized()
	return Vector3(w.dot(b.x), w.dot(b.y), w.dot(b.z)) * 1000.0


## Rintojen keskikohdan paikka hahmon akseleilla (mm): ajopiste + hyllynnän keskiarvo. Tämä on se liike, jonka katsoja
## näkee; pelkkä siirto (_siirto) on liike vartalon suhteen.
func _nakyva(ch: Node3D) -> Vector3:
	var w: Vector3 = _keski(ch) - ch.global_position
	var b: Basis = ch.global_basis.orthonormalized()
	return Vector3(w.dot(b.x), w.dot(b.y), w.dot(b.z)) * 1000.0 + _siirto(ch, 0.0)


## Rintojen keskipiste, jonka kiihtyvyys ajaa jousta (Character._update_jiggle, vanhemman avaruus = maailma).
func _keski(ch: Node3D) -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for j: Array in ch._jig:
		if j[0] == "rinta":
			c += j[6]
			n += 1
	return c / float(n) if n > 0 else Vector3.ZERO


func _alusta(p: Dictionary, clip: String, nopeus: float) -> void:
	for ch: Node3D in [p.a, p.b]:
		ch.clear_overrides()
		ch.play("Idle" if clip != "Idle" else "Walk", 0.0)  # play ei aloita samaa klippiä alusta
		ch.play(clip, 0.0, nopeus)
		ch.anim.seek(0.0, true)
		ch._reset_jiggle()
		ch._update_pose(0.0)


func _askel(p: Dictionary, t: float, env: float) -> void:
	for ch: Node3D in [p.a, p.b]:
		if env >= 0.0:
			_ravista(ch, t, env)
		ch._update_pose(DT)
	_vanha(p.a)


## Ajaa liikkeen alusta: lämmittely, mittaus ja ravistuksella lopun vaimeneminen. kuvat: askel -> kuvan nimi
## (toinen ajo samoilla askelilla ottaa kuvat ääriasennoista). Palauttaa rivit [askel, a (mm), b (mm), keskipiste].
func _aja(p: Dictionary, l: Array, kuvat := {}) -> Array:
	_alusta(p, l[1], l[2])
	var rav: bool = l[3]
	var n0 := roundi(float(l[4]) / DT)
	var n1 := n0 + roundi(float(l[5]) / DT)
	var n2 := n1 + (roundi(LOPPU_S / DT) if rav else 0)
	var rivit := []
	for i in n2:
		var t := i * DT
		# Ravistus nousee 0,4 s:ssa ja loppuu kerralla mittauksen päätyttyä (pysähdys = vaimenemisen alku).
		var env := -1.0
		if rav:
			env = smoothstep(0.0, 0.4, t) if i < n1 else 0.0
		_askel(p, t, env)
		if i >= n0:
			rivit.append([i, _siirto(p.a), _siirto(p.b), _keski(p.b), _siirto(p.b, 0.0), _siirto(p.b, 1.0) - _siirto(p.b, -1.0),
				_nakyva(p.a), _nakyva(p.b)])
		if kuvat.has(i):
			await _kuvaa(p, str(kuvat[i]))
	return rivit


func _huiput(rivit: Array, k: int, n: int) -> Dictionary:
	var h := {"sivu": 0.0, "pysty": 0.0, "etu": 0.0, "suurin": 0.0}
	for r: Array in rivit.slice(0, n):
		var v: Vector3 = r[k]
		h.sivu = maxf(h.sivu, absf(v.x))
		h.pysty = maxf(h.pysty, absf(v.y))
		h.etu = maxf(h.etu, absf(v.z))
		h.suurin = maxf(h.suurin, v.length())
	return h


func _mittaa(p: Dictionary, l: Array) -> void:
	var rivit: Array = await _aja(p, l)
	var n := roundi(float(l[5]) / DT)
	var a := _huiput(rivit, 1, n)
	var b := _huiput(rivit, 2, n)
	var ero := 0.0  # vanha jousi vastaan uusien jousien keskiarvo: pienellä rinnalla sama liike
	var puoliero := Vector3.ZERO  # vasemman ja oikean rinnan suurin ero akseleittain (sivu, pysty, etu-taka)
	for r: Array in rivit:
		ero = maxf(ero, ((r[1] as Vector3) - (r[4] as Vector3)).length())
	for r: Array in rivit.slice(0, n):
		puoliero = puoliero.max((r[5] as Vector3).abs())
	var tulos := {"a": a, "b": b, "ero": ero, "puoliero": puoliero}
	# Näkyvä liike: rintojen keskikohdan radan laajuus (puolet huipusta huippuun) sivulle ja pystyyn.
	for k: Array in [["nak_a", 6], ["nak_b", 7]]:
		var lo := Vector3.ONE * INF
		var hi := Vector3.ONE * -INF
		for r: Array in rivit.slice(0, n):
			lo = lo.min(r[k[1]])
			hi = hi.max(r[k[1]])
		tulos[k[0]] = (hi - lo) * 0.5
	print("HY %s %s: näkyvä liike (rintojen keskikohta maailmassa, puolet huipusta huippuun) ennen sivu %.1f pysty %.1f | jälkeen sivu %.1f pysty %.1f mm" % [
		p.nimi, l[0], tulos.nak_a.x, tulos.nak_a.y, tulos.nak_b.x, tulos.nak_b.y])
	print("HY %s %s: rintojen ero vasen - oikea enintään sivu %.1f pysty %.1f etu-taka %.1f mm; keskiarvo poikkeaa vanhasta enintään %.2f mm" % [
		p.nimi, l[0], puoliero.x, puoliero.y, puoliero.z, ero])
	print("HY %s %s: ennen sivu %.1f pysty %.1f etu-taka %.1f (suurin %.1f) | jälkeen sivu %.1f pysty %.1f etu-taka %.1f (suurin %.1f) mm, raja %.1f" % [
		p.nimi, l[0], a.sivu, a.pysty, a.etu, a.suurin, b.sivu, b.pysty, b.etu, b.suurin, p.raja])
	if l[3]:
		# Vaimeneminen pysähdyksen jälkeen: viimeinen hetki, jolloin siirto on vielä yli LEPO_MM.
		for k in [1, 2]:
			var viim := 0
			for i in range(n, rivit.size()):
				if (rivit[i][k] as Vector3).length() > LEPO_MM:
					viim = i - n + 1
			tulos["lepo_" + ("a" if k == 1 else "b")] = viim * DT
		print("HY %s ravistuksen loppu: lepoon (alle %.0f mm) ennen %.2f s, jälkeen %.2f s" % [p.nimi, LEPO_MM, tulos.lepo_a, tulos.lepo_b])
	if l[0] != "seisonta" and float(a.suurin) > 0.5 and p.nimi != "pieni":
		_tarkista(float(b.suurin) >= float(a.suurin) - 0.5, "%s %s: iso rinta ei hylly vähemmän kuin ennen (%.1f -> %.1f mm)" % [p.nimi, l[0], a.suurin, b.suurin])
	# Ääriasentojen askeleet kuvia varten: suurin siirto sivulle kumpaankin suuntaan ja ylös ja alas (koon mukainen jousi).
	var aari := {"vasen": [0.0, -1], "oikea": [0.0, -1], "ylos": [0.0, -1], "alas": [0.0, -1]}
	for r: Array in rivit.slice(0, n):
		var v: Vector3 = r[2]
		for e: Array in [["oikea", v.x], ["vasen", -v.x], ["ylos", v.y], ["alas", -v.y]]:
			if float(e[1]) > float(aari[e[0]][0]):
				aari[e[0]] = [e[1], r[0]]
	tulos["aari"] = aari
	p.tulos[l[0]] = tulos
	# Rata jousen arvojen sovitusta varten: maailman koordinaatit (m), hahmon oikea = -X.
	var f := FileAccess.open(out.path_join("rata_%s_%s.csv" % [p.nimi, l[0]]), FileAccess.WRITE)
	if f != null:
		f.store_line("askel,x,y,z,mitattu")
		for r: Array in rivit:
			var c: Vector3 = r[3]
			f.store_line("%d,%.6f,%.6f,%.6f,%d" % [r[0], c.x, c.y, c.z, 1 if int(r[0]) < roundi(float(l[4]) / DT) + n else 0])
		f.close()


func _nayta(p: Dictionary) -> void:
	for q: Dictionary in parit:
		q.a.visible = q == p
		q.b.visible = q == p


func _shot(tag: String, pos: Vector3, look: Vector3) -> void:
	cam.look_at_from_position(pos, look)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	cam.get_viewport().get_texture().get_image().save_png(out.path_join(tag + ".png"))


## Kuvat parista nykyisessä asennossa: molemmat edestä ja lähikuva kummankin rinnasta.
func _kuvaa(p: Dictionary, tag: String) -> void:
	var y: float = (_keski(p.b)).y if _keski(p.b) != Vector3.ZERO else 1.25
	await _shot("%s_%s_pari" % [p.nimi, tag], Vector3(0, y + 0.02, 2.1), Vector3(0, y - 0.04, 0))
	await _shot("%s_%s_ennen" % [p.nimi, tag], Vector3(-VALI, y + 0.02, 1.15), Vector3(-VALI, y - 0.02, 0))
	await _shot("%s_%s_jalkeen" % [p.nimi, tag], Vector3(VALI, y + 0.02, 1.15), Vector3(VALI, y - 0.02, 0))


## Videon tekstit ruudun päällä (testin ohjeteksti): pysyvät näkyvissä myös lähikuvassa.
func _teksti(taso: CanvasLayer, x: float, y: float, koko: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", koko)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(x - 300.0, y)
	l.size = Vector2(600.0, 40.0)
	taso.add_child(l)
	return l


func _process(delta: float) -> void:
	if Engine.get_write_movie_path() == "":
		return
	_video_t += delta
	for p: Dictionary in parit:
		_vanha(p.a)
		if _video_ravistus.has(p.nimi):
			for ch: Node3D in [p.a, p.b]:
				_ravista(ch, _video_t, _video_ravistus[p.nimi])


## Vertailuvideo: vasemmalla vanha jousi, oikealla koon mukainen. Tanssija: ravistus yläosa päällä, pysähdys, ravistus
## ilman yläosaa (nännilaput ja tupsut), kävely, hölkkä. Sitten Sinikka: ravistus ja hölkkä.
func _video() -> void:
	process_priority = -10  # ohitukset ennen hahmojen asentoa
	var taso := CanvasLayer.new()
	add_child(taso)
	var koko := get_viewport().get_visible_rect().size
	_teksti(taso, koko.x * 0.3, 18.0, 34).text = "ennen"
	_teksti(taso, koko.x * 0.7, 18.0, 34).text = "jälkeen"
	var otsikko := _teksti(taso, koko.x * 0.5, koko.y - 60.0, 28)
	var otsikot := {"ravistus": "ravistus (shimmy 3 Hz)", "tauko": "pysähdys", "ravistus_paljas": "ravistus ilman yläosaa",
		"kavely": "kävely", "holkka": "hölkkä"}
	var ruutu := false
	for p: Dictionary in parit:
		for ch: Node3D in [p.a, p.b]:
			ch.set_process(true)
	for p: Dictionary in parit:
		if p.nimi == "pieni":
			continue
		_nayta(p)
		var otot := [["ravistus", 6.0], ["tauko", 2.5], ["ravistus_paljas", 7.0], ["tauko", 2.0], ["kavely", 6.0], ["holkka", 5.0]]
		if p != parit[0]:
			otot = [["ravistus", 5.0], ["tauko", 2.0], ["holkka", 5.0]]
		var z := 0.0
		for otto: Array in otot:
			var nimi: String = otto[0]
			otsikko.text = "%s: %s" % [p.nimi, otsikot.get(nimi, nimi)]
			var v := 0.0
			var clip := "Idle"
			for l: Array in LIIKKEET:
				if l[0] == nimi:
					clip = l[1]
					v = l[6]
			for ch: Node3D in [p.a, p.b]:
				ch.play(clip, 0.3)
				if nimi == "ravistus_paljas":
					ch.set_top_visible(false)
				elif nimi == "kavely":
					ch.set_top_visible(true)
			var t := 0.0
			while t < float(otto[1]):
				var d := get_process_delta_time()
				t += d
				z += v * d
				if nimi.begins_with("ravistus"):
					_video_ravistus[p.nimi] = smoothstep(0.0, 0.5, t)
				else:
					_video_ravistus[p.nimi] = 0.0
				p.a.position = Vector3(-VALI, 0, z)
				p.b.position = Vector3(VALI, 0, z)
				if v > 0.0:
					cam.look_at_from_position(Vector3(0, 1.2, z + 3.4), Vector3(0, 1.05, z))
				else:
					cam.look_at_from_position(Vector3(0, 1.3, z + 1.55), Vector3(0, 1.24, z))
				await get_tree().process_frame
				if not ruutu and t > 2.0:  # yksi ruutu talteen: aja.sh vaatii ajosta kuvan
					ruutu = true
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(out.path_join("video_ravistus.png"))
		_video_ravistus.erase(p.nimi)
		for ch: Node3D in [p.a, p.b]:
			ch.clear_overrides()


## Tupsujen pyöriminen ravistuksessa eri jousilla (HY_TUPSUT=1): tanssija ilman yläosaa, shimmy ja lantion liike kuten
## kaarmetanssi.gd:n tupsuliikkeessä, tupsujen apu päällä. Asento ja tupsut askelletaan käsin, joten luvut toistuvat.
## Jouset: vanha (yksi yhteinen, 3,5 Hz), yksi (yhteinen, koon mukaiset arvot), pari (oma jousi kummallekin rinnalle).
## Suunnat [vasen, oikea] kierrosta/s lapun normaalin ympäri. Tulos: kierrokset/s 3 s:n ikkunoissa ja kiinnityspisteen
## hyllyntäradan kiertosuunta (+ = vastapäivään normaalin ympäri).
func _tupsumittaus() -> void:
	var hz: float = Kaarmetanssi.SPIN_HZ
	var suunnat := {"propelli +-": [hz, -hz], "propelli -+": [-hz, hz], "sama ++": [hz, hz], "sama --": [-hz, -hz]}
	for jousi: String in ["vanha", "yksi", "pari"]:
		for sn: String in suunnat:
			var ch: Node3D = _luo(KBaari.STRIPPARI_LOOK, 0.0)
			for i in 3:
				await get_tree().process_frame
			ch.set_top_visible(false)
			var T: Node3D = ch.tupsut
			T.set_process(false)
			ch._update_pose(DT)
			if jousi != "pari":
				_vanha(ch, jousi == "yksi")
			var propelli: bool = sn.begins_with("propelli")
			var kierto := [0.0, 0.0]
			var ed := [Vector3.ZERO, Vector3.ZERO]
			var huippu := 0.0
			var rps := []
			var rako := INF
			var rako_tieto := ""
			var n := roundi(13.0 / DT)
			for i in n:
				var t := i * DT
				var env := smoothstep(0.0, 0.6, t)
				_ravista(ch, t, env)
				# Lantio kuten tupsuliikkeessä: propelleissa nyökkäys eteen ja taakse, samaan suuntaan ympyrä.
				var wc := TAU / 1.6
				var circ := F * sin(t * wc) if propelli else F * cos(t * wc) + Vector3.RIGHT * sin(t * wc)
				ch.set_override("pelvis", circ.normalized(), 0.09 * env * circ.length())
				T.spin_hz = suunnat[sn]
				T.assist_max = Kaarmetanssi.ASSIST * env
				ch._update_pose(DT)
				T._process(DT)
				if t > 4.0:
					var jm: Vector3 = ch.jig_u.get("rinta", Vector3.ZERO)
					var je: Vector3 = ch.jig_u.get("rinta_ero", Vector3.ZERO)
					for k in 2:
						var ju: Vector3 = (jm + je * (1.0 if k == 0 else -1.0)) * 1000.0
						kierto[k] = float(kierto[k]) + (ed[k] as Vector3).x * ju.y - (ed[k] as Vector3).y * ju.x
						ed[k] = ju
						huippu = maxf(huippu, ju.length())
				if t > 2.0:
					var cl: Dictionary = T.clearance()
					if float(cl.skin) < rako:
						rako = float(cl.skin)
						# Missä ja miksi: tupsun puoli, ihon piste, pisteen etäisyys kummankin rintapallon pinnasta (törmäysmalli)
						# ja ihon pisteen etäisyys oman puolensa pallon pinnasta (malli vs. oikea iho).
						var q: Vector3 = cl.skin_q
						var sk: Vector3 = cl.skin_now
						var osat := []
						for sp: Array in T._spheres:
							osat.append("%.1f/%.1f" % [(q.distance_to(sp[0]) - float(sp[1])) * 1000.0, (sk.distance_to(sp[0]) - float(sp[1])) * 1000.0])
						rako_tieto = "t %.2f s, tupsu %d piste %d, iho lepo %s, pallot (tupsu/iho mm) %s" % [t, cl.skin_side, cl.skin_pt,
							(cl.skin_at as Vector3).snapped(Vector3.ONE * 0.001), ", ".join(osat)]
				if i > 0 and i % roundi(3.0 / DT) == 0:
					var st: Dictionary = T.stats(3.0)
					rps.append("%.2f / %.2f" % [st.rps[0], st.rps[1]])
			var st2: Dictionary = T.stats(3.0)
			print("HY tupsut %s, %s: kierrosta/s (3, 6, 9, 12 s) %s | lopussa %.2f / %.2f, apu %.1f m/s², hyllyntä enintään %.1f mm, radan kierto vasen %+.0f oikea %+.0f, rako ihoon vähintään %.1f mm (%s)" % [
				jousi, sn, ", ".join(rps), st2.rps[0], st2.rps[1], st2.assist, huippu, kierto[0], kierto[1], rako * 1000.0, rako_tieto])
			ch.queue_free()
			await get_tree().process_frame


func _run() -> void:
	_piirra_piilossa()
	if OS.has_environment("HY_TUPSUT"):
		await _tupsumittaus()
		cam.get_viewport().get_texture().get_image().save_png(out.path_join("tupsumittaus.png"))
		get_tree().quit()
		return
	var pieni_look: Dictionary = KBaari.STRIPPARI_LOOK.duplicate()
	pieni_look["bust"] = 1.0  # koko 0: jousen pitää olla täsmälleen vanha
	var tanssija := _pari("tanssija", KBaari.STRIPPARI_LOOK)
	var sinikka := _pari("sinikka", Looks.sinikka_seura())
	var pieni := _pari("pieni", pieni_look)
	for i in 4:
		await get_tree().process_frame
	if Engine.get_write_movie_path() != "":
		await _video()
		get_tree().quit()
		return
	for p: Dictionary in parit:
		_nayta(p)
		var jp: Dictionary = Elastic.jiggle_params("rinta", p.b.body_shape)
		var geo: Dictionary = p.b._mpfb_bust_geo(p.b._mpfb_kind, p.b.body_mi)
		print("HY %s: koko %.2f, jousi %.2f Hz, vaimennus %.2f, vaakasuunta %.2f, suurin siirto %.1f mm, hyllyntäalueen säde %.1f cm" % [
			p.nimi, Elastic.jiggle_koko("rinta", p.b.body_shape), jp.hz, jp.zeta, jp.side, p.raja, float(geo.get("r", 0.0)) * 100.0])
		for l: Array in LIIKKEET:
			await _mittaa(p, l)
	# Tarkistukset.
	for p: Dictionary in parit:
		var t: Dictionary = p.tulos
		_tarkista(float(t.seisonta.b.suurin) < 3.0, "%s: paikallaan vain hengityksen liike (%.2f mm)" % [p.nimi, t.seisonta.b.suurin])
		for l: Array in LIIKKEET:
			var b: Dictionary = t[l[0]].b
			_tarkista(float(b.suurin) <= float(p.raja) + 0.01 and is_finite(b.suurin), "%s %s: siirto pysyy rajassa (%.1f / %.1f mm)" % [p.nimi, l[0], b.suurin, p.raja])
	for l: Array in LIIKKEET:
		# Koko 0: jousen arvot ovat vanhat, joten rintojen keskiarvo liikkuu kuten vanha yhteinen jousi (pehmeä raja on
		# jousikohtainen, siitä pieni ero suurilla siirroilla). Rintojen keskinäinen ero on uutta kaikilla.
		# Rajan lähellä (hölkkä, juoksu) pehmeä raja litistää jouset eri tahtiin, joten vertailu vain alle 60 %:n siirroilla.
		if float(pieni.tulos[l[0]].a.suurin) < 0.6 * float(pieni.raja):
			_tarkista(float(pieni.tulos[l[0]].ero) < 1.0, "pieni %s: koko 0 -> rintojen keskiarvo kuten ennen (ero %.3f mm)" % [l[0], pieni.tulos[l[0]].ero])
	for p: Dictionary in [tanssija, sinikka]:
		var r: Dictionary = p.tulos.ravistus
		_tarkista(float(r.b.sivu) >= 1.6 * float(r.a.sivu) and float(r.b.sivu) >= 14.0,
			"%s: ravistuksessa iso rinta hyllyy sivulle selvästi enemmän (%.1f -> %.1f mm)" % [p.nimi, r.a.sivu, r.b.sivu])
		_tarkista(float(r.b.sivu) <= SIVU_MM, "%s: ravistuksen sivusiirto ei taita rinnan reunaa (%.1f mm, raja %.0f)" % [p.nimi, r.b.sivu, SIVU_MM])
		# Isompi hyllyntä vartalon suhteen ei riitä: jos jousi on pehmeämpi kuin ravistus on nopea, rinta jää paikalleen ja
		# vartalo ravistaa alla (näkyvä liike pienenee). Rinnan pitää liikkua maailmassa selvästi enemmän kuin ennen.
		_tarkista(float(r.nak_b.x) >= 1.2 * float(r.nak_a.x), "%s: ravistuksessa rinta heiluu näkyvästi enemmän kuin ennen (%.1f -> %.1f mm)" % [p.nimi, r.nak_a.x, r.nak_b.x])
		var kv: Dictionary = p.tulos.kavely
		_tarkista(float(kv.nak_b.y) >= 1.1 * float(kv.nak_a.y), "%s: kävelyssä rinta pomppii näkyvästi enemmän kuin ennen (%.1f -> %.1f mm)" % [p.nimi, kv.nak_a.y, kv.nak_b.y])
		_tarkista(float(r.lepo_b) < 1.5, "%s: hyllyntä vaimenee ravistuksen jälkeen (%.2f s)" % [p.nimi, r.lepo_b])
		var k: Dictionary = p.tulos.kavely
		_tarkista(float(k.b.suurin) <= 0.6 * float(p.raja), "%s: kävelyssä hyllyntä pysyy maltillisena (%.1f mm, raja %.1f)" % [p.nimi, k.b.suurin, p.raja])
	# Kuvat tanssijasta: jokaisen liikkeen ääriasennot (toinen ajo samoilla askelilla).
	_nayta(tanssija)
	for l: Array in LIIKKEET:
		var aari: Dictionary = tanssija.tulos[l[0]].aari
		var kuvat := {}
		if l[0] == "seisonta":
			kuvat[roundi(float(l[4]) / DT)] = "seisonta"
		else:
			for suunta: String in (["vasen", "oikea"] if l[3] else ["ylos", "alas"]):
				if int(aari[suunta][1]) >= 0:
					kuvat[int(aari[suunta][1])] = "%s_%s" % [l[0], suunta]
		await _aja(tanssija, l, kuvat)
	print("HY valmis: %s" % ("ei vikoja" if viat == 0 else "%d vikaa" % viat))
	get_tree().quit()
