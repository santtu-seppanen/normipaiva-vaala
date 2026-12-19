extends RefCounted
## T9 Mopon keulinta (#110, temput.gd:n VHS-temppu): Zabukin mopopojat sopivat keulinnan Vaalantien suoralle (sama
## suora kuin kiihdytyskisassa, vaala.gd race_track). Pelaaja ajaa mopolla lähtötötsille, ja otossa pelaajan näköinen
## kuski ajaa käsikirjoitettua linjaa: mopo kiihdyttää itse, pelaaja säätää vain keulan kulmaa kaasulla (eteen-näppäin
## pohjassa nostaa keulaa, päästäminen laskee). Keula pitää saada pysymään vihreällä alueella (25–55°) yhteensä
## TAVOITE sekuntia ennen maalitötsiä (MATKA). Yli 70° mopo kaatuu selälleen ja kuski putoaa taakse; keula liian kauan
## maassa tai matka loppuu = pieleen. Tunturi-Jani kuvaa tien pientareelta suoran puolivälistä, joten keula näkyy
## sivulta.
##
## Linjan kehys: s = takapyörän kosketuskohdan matka lähdöstä tien keskiviivaa pitkin (m). Mopon malli on pelin oma
## (mopo.gd build_model, make_rider, pose_rider): -Z = keula, +X = oikea, origo maassa pyörien välissä, takapyörän
## akseli AKSELI. Keula nousee akselin ympäri, joten takapyörä pysyy maassa. Tunturi-Jani on keksitty hahmo.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Mopo := preload("res://scripts/mopo.gd")

const JANI_LOOK := {"shirt": Color(0.85, 0.2, 0.3), "pants": Color(0.1, 0.35, 0.6), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
	"hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.4, 0.25), "height": 1.72, "bulk": -0.5,
	"tracksuit": {"a": Color(0.1, 0.35, 0.6), "b": Color(0.85, 0.2, 0.3)}}

# Linja.
const MATKA := 80.0  # maalitötsät: tavoite pitää täyttyä ennen tätä
const S_LOPPU := 102.0  # linjan pitää olla vapaa tähän asti (jarrutus ja kaatuminen maalin jälkeen)
const S_KUVA := 42.0  # kuvaaja suoran puolivälin kohdalla
const KAYTAVA := 1.3  # vapaana pidettävä käytävä keskiviivan molemmin puolin (säteet)
const NOSTO := 0.07  # asfaltin näkyvä pinta törmäyspinnan (maaston) yllä: ilman tätä rengas upposi tiehen (kuten temppu_karry.gd)
const MAKUU := 0.03  # selällään makaava kuski: Death01-asennon selkä painuu hahmon origon alle
const LAHTO_R := 6.0  # lähtövihjeen säde lähtötötsiltä
# Ajo.
const V_MAX := 8.0  # m/s (n. 29 km/h)
const KIIHTYVYYS := 3.0
const JARRU := 4.5
const TAVOITE := 6.0  # s keulimista vihreällä alueella
const VIHREA_A := 0.4363  # 25°
const VIHREA_B := 0.9599  # 55°
const KAATUU := 1.2217  # 70°: tämän yli mopo menee selälleen
const TASAPAINO := 1.3963  # 80°: painopiste akselin päällä (painon momentti nolla)
const ALHAALLA := 0.14  # 8°: tämän alla keula on "maassa"
const ALHAALLA_AIKA := 3.0  # s keula maassa yhtäjaksoisesti = pieleen
const KAASU := 5.2  # kaasun kulmakiihtyvyys (rad/s²)
const PAINO := 3.6  # painon kulmakiihtyvyys keula vaakatasossa
const VAIM := 1.2
const TOYSSY := 0.7  # tien töyssyt heiluttavat keulaa (rad/s²)
# Mopon malli (mopo.gd build_model).
const AKSELI := Vector3(0, 0.3, 0.6)  # takapyörän akseli; pyörän säde = AKSELI.y
const ETU_Z := -0.58  # etupyörän akseli
const TANKO := Vector3(0.35, 1.08, -0.46)  # ohjaustangon kahvan pää
const RENGAS_X := 0.05  # renkaan puolileveys
const KAHVA_R := 0.028

var t  # temput.gd (rikos-osa): yhteiset apurit ja otto
var _s := {}  # lavastus: root, vl, rata, cum, maa, jani, kuva {p, puoli}, totsat
var _botti := ""  # testi: "" = ei kaasua, "pohjassa", "matala" (keula n. 14°), "aja" (säädin pitää 40°)
var _tauko := false  # testi: ajo seisoo lähikuvien ajan
var _toisto := {}  # toiston ajan tila (V-159 f): {kuski, kulmat (Vector2 otto-aika, keulan kulma), min, max, kulma_max}
var _toisto_tulos := {}  # testi: viimeisen toiston nojauksen vaihteluväli {min, max, kulma_max} (jää toiston jälkeen)


func _init(temput: Object) -> void:
	t = temput


func _valid() -> bool:
	return not _s.is_empty() and is_instance_valid(_s.root) and is_instance_valid(_s.vl)


# --- Linja -----------------------------------------------------------------------------------------------------------

## Tien keskiviivan piste matkalla s (Vaalan kehys, y = radan näyte).
func _at(s: float) -> Vector3:
	var rata: Array = _s.rata
	var cum: Array = _s.cum
	if s <= 0.0:
		var d0: Vector3 = ((rata[1] as Vector3) - (rata[0] as Vector3)).normalized()
		return (rata[0] as Vector3) + d0 * s
	for i in range(1, cum.size()):
		if float(cum[i]) >= s:
			var u := (s - float(cum[i - 1])) / maxf(float(cum[i]) - float(cum[i - 1]), 0.001)
			return (rata[i - 1] as Vector3).lerp(rata[i], u)
	return rata[-1]


## Ajosuunta (vaakatasossa) ja oikea puoli ajosuuntaan nähden.
func _dir(s: float) -> Vector3:
	var a := _at(s - 2.0)
	var b := _at(s + 2.0)
	return Vector3(b.x - a.x, 0, b.z - a.z).normalized()


func _side(s: float) -> Vector3:
	return _dir(s).cross(Vector3.UP).normalized()


## Säteissä ohitettavat: pelaajan oma mopo ja kävelijä sekä liikenteen autot (pysäytetään oton ajaksi).
func _ohi() -> Array:
	var ohi: Array = []
	var mt: Node = t.game.mopo_trip
	if mt != null:
		ohi.append((mt.mopo as CollisionObject3D).get_rid())
		if mt.on_foot != null:
			ohi.append((mt.on_foot as CollisionObject3D).get_rid())
		for car: Variant in mt._cars:
			if car is CollisionObject3D:
				ohi.append((car as CollisionObject3D).get_rid())
	return ohi


## Ajopinnan korkeus pisteessä (Vaalan kehys): säde ylhäältä alas siihen pintaan, jolla oikea mopokin ajaa.
func _maa_sade(vl: Node3D, p: Vector3) -> float:
	var tila: PhysicsDirectSpaceState3D = vl.get_world_3d().direct_space_state
	var y0: float = vl.h(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(vl.to_global(Vector3(p.x, y0 + 2.5, p.z)), vl.to_global(Vector3(p.x, y0 - 2.0, p.z)))
	q.exclude = _ohi()
	var hit := tila.intersect_ray(q)
	if hit.is_empty():
		return y0
	return vl.to_local(hit.position).y


## Linjan korkeusprofiili metrin välein (s -4 .. S_LOPPU + 4).
func _profiili() -> void:
	var vl: Node3D = _s.vl
	var maa := PackedFloat32Array()
	var s := -4.0
	while s <= S_LOPPU + 4.0:
		maa.append(_maa_sade(vl, _at(s)))
		s += 1.0
	_s["maa"] = maa


## Piste linjalla ajopinnan korkeudella (profiilista).
func _piste(s: float) -> Vector3:
	var p := _at(s)
	var maa: PackedFloat32Array = _s.maa
	var f := clampf(s + 4.0, 0.0, maa.size() - 1.001)
	var i := int(f)
	p.y = lerpf(maa[i], maa[i + 1], f - i) + NOSTO
	return p


## Onko käytävä vapaa lähdöstä S_LOPPUun (leveys ±KAYTAVA): säteet 0,5 ja 1,2 m korkeudelta kymmenen metrin pätkissä.
## Palauttaa esteen kuvauksen tai "".
func _este(vl: Node3D) -> String:
	var tila: PhysicsDirectSpaceState3D = vl.get_world_3d().direct_space_state
	var ohi := _ohi()
	var s := -2.0
	while s < S_LOPPU:
		var s1 := minf(s + 10.0, S_LOPPU)
		for sx: float in [-KAYTAVA, 0.0, KAYTAVA]:
			var p0: Vector3 = _piste(s) + _side(s) * sx
			var p1: Vector3 = _piste(s1) + _side(s1) * sx
			for hy: float in [0.5, 1.2]:
				var q := PhysicsRayQueryParameters3D.create(vl.to_global(p0 + Vector3(0, hy, 0)), vl.to_global(p1 + Vector3(0, hy, 0)))
				q.exclude = ohi
				var hit := tila.intersect_ray(q)
				if not hit.is_empty():
					var c: Object = hit.collider
					return "%s (sivu %.1f, korkeus %.1f, %.0f m lähdöstä)" % [str(c.name) if c is Node else "este", sx, hy,
						s + (vl.to_local(hit.position) - p0).length()]
		s = s1
	return ""


## Kuvaajan paikka tien pientareella suoran puolivälissä: asfaltin (puolileveys 4 m) ja pientareen ulkopuolella, maa
## enintään metrin tien pinnasta, ja silmistä (1,6 m) näkyy koko linja (säteet 4 m välein 1 m korkeudelle). {} = ei paikkaa.
func _kuvapaikka(vl: Node3D) -> Dictionary:
	var tila: PhysicsDirectSpaceState3D = vl.get_world_3d().direct_space_state
	var ohi := _ohi()
	for x: float in [7.5, 9.0, 6.5, 11.0]:
		for sk: float in [S_KUVA, S_KUVA - 8.0, S_KUVA + 8.0]:
			for sg: float in [1.0, -1.0]:
				var p: Vector3 = _at(sk) + _side(sk) * sg * x
				p.y = _maa_sade(vl, p)
				if absf(p.y + NOSTO - _piste(sk).y) > 1.0:
					continue
				var silma := p + Vector3(0, 1.6, 0)
				var ok := true
				var s := 0.0
				while s <= S_LOPPU and ok:
					var q := PhysicsRayQueryParameters3D.create(vl.to_global(silma), vl.to_global(_piste(s) + Vector3(0, 1.0, 0)))
					q.exclude = ohi
					ok = tila.intersect_ray(q).is_empty()
					s += 4.0
				if ok:
					return {"p": p, "puoli": sg, "s": sk, "x": x}
	return {}


# --- Lavastus: tötsät ja kuvaaja -------------------------------------------------------------------------------------

## Liikennetötsä: oranssi kartio, valkoinen heijastinvyö ja neliöjalusta.
func _totsa(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	var or_ := Color(1.0, 0.42, 0.05)
	B.mesh(n, B.boxm(Vector3(0.3, 0.025, 0.3)), Vector3(0, 0.0125, 0), or_.darkened(0.15))
	B.mesh(n, B.cyl(0.025, 0.125, 0.5, 12), Vector3(0, 0.275, 0), or_)
	B.mesh(n, B.cyl(0.062, 0.085, 0.1, 12), Vector3(0, 0.33, 0), Color(0.95, 0.95, 0.95))
	return n


## Lavastus: linja kiihdytyssuoralta, lähtötötsät, maalitötsät ja Tunturi-Jani pientareella. uusi = haetaan uudelleen.
func _rakenna(vl: Node3D, uusi: bool) -> bool:
	if _valid() and _s.vl == vl and not uusi:
		return true
	var rata: Array[Vector3] = vl.race_track()
	if rata.size() < 2:
		return false
	var cum: Array = [0.0]
	for i in range(1, rata.size()):
		cum.append(float(cum[i - 1]) + rata[i - 1].distance_to(rata[i]))
	if float(cum[-1]) < S_LOPPU + 6.0:
		return false
	if not _s.is_empty() and is_instance_valid(_s.get("root")):
		(_s.root as Node).queue_free()
	var root := Node3D.new()
	root.name = "Keulinta"
	(t._v.root as Node3D).add_child(root)
	_s = {"root": root, "vl": vl, "rata": rata, "cum": cum}
	_profiili()
	var kuva := _kuvapaikka(vl)
	if kuva.is_empty():
		root.queue_free()
		_s = {}
		return false
	_s["kuva"] = kuva
	var totsat: Array = []
	for pari: Array in [[-1.0, 2.0], [MATKA, 3.2]]:
		for sx: float in [-1.0, 1.0]:
			var p: Vector3 = _piste(pari[0]) + _side(pari[0]) * sx * float(pari[1])
			p.y = _maa_sade(vl, p) + NOSTO
			totsat.append(_totsa(root, p))
	_s["totsat"] = totsat
	var kp: Vector3 = kuva.p
	var jani: Node3D = t._kuvaaja(root, JANI_LOOK, vl.to_global(kp + Vector3(0, 0.03, 0)), vl.global_basis * (_piste(0.0) - kp))
	jani.name = "TunturiJani"
	_s["jani"] = jani
	if B.diag():
		print("TEMPUT keulinta: linja %.0f m, kuvaaja %.1f m tien %s puolella kohdassa %.0f m" % [float(cum[-1]), float(kuva.x),
			"oikealla" if float(kuva.puoli) > 0.0 else "vasemmalla", float(kuva.s)])
	return true


# --- Pelin koukut (temput.gd tick, choose) -------------------------------------------------------------------------------

func _paalla() -> bool:
	return t.sovittu == "t9" or (t.kuvaamassa() and str(t._otto.id) == "t9")


## Mopopoikien valinta "temput_t9": linja haetaan ja lavastus rakennetaan; ilman linjaa temppua ei sovita.
func valitse() -> void:
	var vl: Node3D = t._v.vl
	if not _rakenna(vl, true):
		t.game._show_message("Tunturi-Jani: \"Suoralla on tietyö, ei siinä keulita. Tuu myöhemmin.\"", 4.0)
		return
	t.sovittu = "t9"
	var mt: Node = t.game.mopo_trip
	var mista: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	t.game._show_message("Tunturi-Jani: \"Vaalantien suoralla on tötsät, %s täältä. Aja mopolla niille. Kaasulla keula ylös ja " % t.game._dist_text(
		mista.global_position, vl.to_global(_piste(0.0))) + "pidä se ylhäällä maalitötsille asti, mutta älä vedä selälleen. Mää kuvaan pientareelta.\"", 5.5)


## Joka ruutu Vaalassa: lavastus (tötsät ja Jani) näkyy vain, kun temppu on sovittu tai käynnissä.
func tick_lava(vl: Node3D) -> void:
	if not _paalla():
		if _valid():
			(_s.root as Node3D).visible = false
		return
	if not _valid() or _s.vl != vl:
		if not _rakenna(vl, false):
			t.sovittu = ""
			return
	(_s.root as Node3D).visible = true


## Lähtövihje mopon selässä lähtötötsillä: [vuorovaikutus] REC. Palauttaa true, jos vihje näytettiin.
func tick_vihje(wp: Vector3, riding: bool, e: bool) -> bool:
	if t.sovittu != "t9" or not _valid() or not riding or not t._tasolla(wp, _piste(0.0), LAHTO_R):
		return false
	t.game._hint.text = "%s REC: Mopon keulinta (Tunturi-Jani kuvaa)" % Settings.cap("interact")
	if e and Engine.get_process_frames() != t.game._talk_end_frame:
		t._aloita("t9")
	return true


func nappaimet() -> String:
	return "%s Kaasu: nosta keula ja pidä se vihreällä" % Settings.cap("forward")


# --- Otto --------------------------------------------------------------------------------------------------------------

## Liikenteen autot pois oton ja toiston ajaksi (kuten kiihdytyskisassa) ja takaisin sen jälkeen.
func _liikenne(on: bool) -> void:
	var mt: Node = t.game.mopo_trip
	if mt == null or (on and not mt.active):
		return
	for car: Variant in mt._cars:
		if is_instance_valid(car):
			(car as Node3D).process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
			(car as Node3D).visible = on


## Mopon paikka linjalla (Vaalan kehys): takapyörä koskettaa maata kohdassa s, runko tien kaltevuudessa ja keula
## nostettuna kulman verran takapyörän akselin ympäri.
func _mopo_tf(s: float, kulma: float) -> Transform3D:
	var r := _piste(s)
	var f := _piste(s + AKSELI.z - ETU_Z)
	var rinne := atan2(f.y - r.y, AKSELI.z - ETU_Z)
	return Transform3D(Basis.looking_at(_dir(s), Vector3.UP), r + Vector3(0, AKSELI.y, 0)) * \
		Transform3D(Basis(Vector3.RIGHT, rinne + kulma), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -AKSELI)


## Kyljelleen kaatuva mopo (kallistus phi puolelle sg: +1 = mopon oikea): kiertyy renkaiden kosketusviivan ympäri ja
## nousee sen verran, ettei matalin kohta (rengas tai ohjaustangon kahva) mene maan sisään.
func _kylki_tf(s: float, phi: float, sg: float) -> Transform3D:
	var r := _piste(s)
	var f := _piste(s + AKSELI.z - ETU_Z)
	var rinne := atan2(f.y - r.y, AKSELI.z - ETU_Z)
	var kierto := Basis(Vector3.BACK, -sg * phi)
	var alin := 0.0
	for k: Array in [[Vector3(sg * RENGAS_X, 0, 0), 0.0], [Vector3(sg * TANKO.x, TANKO.y, 0), KAHVA_R]]:
		alin = minf(alin, (kierto * (k[0] as Vector3)).y - float(k[1]))
	return Transform3D(Basis.looking_at(_dir(s), Vector3.UP), r + Vector3(0, -alin, 0)) * \
		Transform3D(Basis(Vector3.RIGHT, rinne), Vector3.ZERO) * Transform3D(kierto, Vector3(0, 0, -AKSELI.z))


## Kyljellään makaavan mopon lepokulma: renkaan reuna ja ohjaustangon kahva maassa yhtä aikaa.
static func _lepokulma() -> float:
	return atan2(TANKO.y, TANKO.x - RENGAS_X) - 0.03


func alku() -> bool:
	var mt: Node = t.game.mopo_trip
	var vl: Node3D = t._v.vl
	if mt.on_foot != null or not _rakenna(vl, false):
		return false
	_profiili()
	var este := _este(vl)
	if este != "":
		t.game._show_message("Tunturi-Jani: \"Suoralla on jotain tiellä, ei voi keulia!\"", 3.5)
		if B.diag():
			print("TEMPUT keulinta: este linjalla: " + este)
		return false
	_liikenne(false)
	# Pelaajan oma mopo jää lähtöön piiloon: otossa ajaa käsikirjoitettu malli.
	var mp: Node3D = mt.mopo
	mp.set("controls_enabled", false)
	mp.set("speed", 0.0)
	mp.set("velocity", Vector3.ZERO)
	mp.visible = false
	mp.set_engine(false)
	var root: Node3D = _s.root
	var malli := Node3D.new()
	malli.name = "Keulijamopo"
	root.add_child(malli)
	var pyorat: Array[Node3D] = Mopo.build_model(malli)  # [etu, taka]
	var kuski: Node3D = Mopo.make_rider(malli)
	kuski.name = "Kuski"
	# Kuski puristaa ohjaustangon kumikahvoja: sormet ja kämmen kiertyvät kahvan ja tangon pään ympäri, joten ne ovat
	# läpimenotarkistuksessa pehmeitä (tarkoituksellinen sisäkkäisyys, ks. CLAUDE.md). Muu mopo on kiinteä.
	for c: Node in malli.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh and absf((c as MeshInstance3D).position.y - TANKO.y) < 0.01 \
				and absf((c as MeshInstance3D).position.z - TANKO.z) < 0.01:
			c.set_meta("pehmea", true)
	malli.transform = _mopo_tf(0.0, 0.0)
	Mopo.pose_rider(kuski)
	var aani := AudioStreamPlayer.new()
	aani.stream = Sfx.stream("engine")
	aani.bus = "SFX"
	aani.volume_db = -9.0
	aani.pitch_scale = 1.1
	malli.add_child(aani)
	aani.play()
	var jani: Node3D = _s.jani
	jani.rotation.y = B.yaw_to(_piste(0.0) - jani.position)
	var o: Dictionary = t._otto
	o["kuvaaja"] = jani
	o["hyppaaja"] = kuski
	o["malli"] = malli
	o["pyorat"] = pyorat
	o["aani"] = aani
	o["vapauta"] = [malli, kuski]
	o["vaihe"] = "ajo"
	o["s"] = 0.0
	o["v"] = 0.0
	o["kulma"] = 0.0
	o["kulmat"] = []  # keulan kulma otto-ajan mukaan: toistossa kuskin nojaus samasta kaavasta (V-159 f)
	o["om"] = 0.0
	o["keula"] = 0.0
	o["alhaalla"] = 0.0
	o["etu_v"] = 0.0
	o["toyssy_k"] = randf() * TAU
	t._nayttelija(malli)
	var a: Dictionary = t._nayttelija(kuski, kuski)
	a.anim = "Driving"
	o["kuski_a"] = a
	for w: Node3D in pyorat:
		t._nayttelija(w)
	o["keski"] = vl.to_global(_piste(MATKA * 0.5))
	o["puoli"] = 1.9
	o["info"] = "MOPON KEULINTA"
	var live := Camera3D.new()
	live.far = 3000.0
	t.game.add_child(live)
	live.current = true
	o["live"] = live
	(o.vapauta as Array).append(live)
	o["kohde"] = vl.to_global(_piste(0.4) + Vector3(0, 0.65, 0))  # tähtäys matalalle: mopo jää kuvan yläosaan mittarin yläpuolelle
	return true


## Kuskin nojaus eteen keulan kulmasta (selkärangan kierto spine_01): otossa ja toistossa sama kaava.
static func _nojaus(kulma: float) -> float:
	return -0.15 - 0.45 * clampf(kulma / VIHREA_B, 0.0, 1.3)


## Toiston aikana (temput.gd _toisto_tick, u = otto-aika): nauha tallentaa vain paikat ja animaation, joten kuskin
## nojaus lasketaan otossa tallennetusta keulan kulmasta (V-159 f).
func toisto_tick(u: float) -> void:
	if _toisto.is_empty():
		return
	var kuski: Node3D = _toisto.kuski
	var km: Array = _toisto.kulmat
	if not is_instance_valid(kuski) or km.is_empty():
		return
	var i: int = km.bsearch_custom(Vector2(u, 0.0), func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var kulma: float
	if i <= 0:
		kulma = (km[0] as Vector2).y
	elif i >= km.size():
		kulma = (km[-1] as Vector2).y
	else:
		var a: Vector2 = km[i - 1]
		var b: Vector2 = km[i]
		kulma = lerpf(a.y, b.y, clampf((u - a.x) / maxf(b.x - a.x, 0.0001), 0.0, 1.0))
	var n := _nojaus(kulma)
	kuski.set_override("spine_01", Vector3.RIGHT, n)
	_toisto.min = minf(float(_toisto.min), n)
	_toisto.max = maxf(float(_toisto.max), n)
	_toisto.kulma_max = maxf(float(_toisto.kulma_max), kulma)
	_toisto_tulos = {"min": _toisto.min, "max": _toisto.max, "kulma_max": _toisto.kulma_max}


static func _luku(x: float) -> String:
	return ("%.1f" % x).replace(".", ",")


func tick(tt: float, dt: float) -> void:
	var o: Dictionary = t._otto
	var mt: Node = t.game.mopo_trip
	if mt == null or not mt.active or t.game.state != "ulkona" or not _valid() or mt.on_foot != null:
		t._pieleen("Kuvaus katkesi.")
		return
	var vl: Node3D = _s.vl
	var malli: Node3D = o.malli
	var kuski: Node3D = o.hyppaaja
	var aani: AudioStreamPlayer = o.aani
	if o.vaihe == "kaatuu":
		# Kuva seuraa kuskin ja mopon väliä ja loittonee, jotta molemmat mahtuvat.
		var vali: Vector3 = (kuski.global_position + malli.global_position) * 0.5 + Vector3(0, 0.2, 0)
		o["kohde"] = (o.kohde as Vector3).lerp(vali, minf(1.0, 4.0 * dt))
		o["puoli"] = lerpf(float(o.puoli), 3.4, minf(1.0, 2.0 * dt))
	else:
		o["kohde"] = vl.to_global(_piste(float(o.s) + 0.4) + Vector3(0, 0.65 + 0.25 * sin(float(o.kulma)), 0))
	if o.has("live") and is_instance_valid(o.live) and o.kuvaaja != null:
		var ct: Array = t._kuvaaja_kamera(o.kuvaaja, o.kohde, 0.0, float(o.puoli))
		(o.live as Camera3D).global_transform = ct[0]
		(o.live as Camera3D).fov = ct[1]
	if tt < 0.0:
		aani.pitch_scale = 1.1 + 0.25 * absf(sin(tt * 4.0))  # kuski revittelee lähtölaskennan ajan
		return
	if _tauko:
		return
	if o.vaihe == "kaatuu":
		_kaatuu_tick(dt)
		return
	var ajo: bool = o.vaihe == "ajo"
	var kaasu: bool = ajo and Input.is_action_pressed("forward")
	var v: float = o.v
	v = minf(V_MAX, v + KIIHTYVYYS * dt) if ajo else maxf(0.0, v - JARRU * dt)
	o.v = v
	o.s += v * dt
	var kulma: float = o.kulma
	var om: float = o.om
	if ajo:
		# Keula: kaasu nostaa (seisovalla mopolla ei), paino laskee (momentti häviää tasapainokulmassa) ja töyssyt heiluttavat.
		var teho := clampf(v / 2.0, 0.0, 1.0)
		var kiiht := (KAASU * teho if kaasu else 0.0) - PAINO * cos(kulma * (PI * 0.5) / TASAPAINO) - VAIM * om
		if kulma > 0.02:
			kiiht += TOYSSY * sin(1.7 * tt + float(o.toyssy_k))
		om += kiiht * dt
		kulma += om * dt
		if kulma <= 0.0:
			if om < -1.2:
				Sfx.play("rattle_hard", -12.0, 1.3)  # etupyörä tömähtää tiehen
			kulma = 0.0
			om = maxf(om, 0.0)
	else:
		om = 0.0
		kulma = maxf(0.0, kulma - (0.5 + 2.5 * kulma) * dt)  # maalissa keula lasketaan hallitusti
	o.kulma = kulma
	o.om = om
	malli.transform = _mopo_tf(float(o.s), kulma)
	# Takapyörä pyörii vauhdin mukaan, ilmassa oleva etupyörä hidastuu.
	var pyorat: Array = o.pyorat
	o.etu_v = v if kulma < 0.02 else maxf(0.0, float(o.etu_v) - 2.0 * dt)
	(pyorat[0] as Node3D).rotation.x -= float(o.etu_v) * dt / AKSELI.y
	(pyorat[1] as Node3D).rotation.x -= v * dt / AKSELI.y
	# Kuski nojaa eteen sitä enemmän, mitä korkeammalla keula on (kädet pysyvät tangolla IK:lla).
	kuski.set_override("spine_01", Vector3.RIGHT, _nojaus(kulma))
	if tt >= 0.0:
		(o.kulmat as Array).append(Vector2(tt, kulma))
	aani.pitch_scale = lerpf(1.1, 2.2, v / V_MAX) + (0.45 if kaasu else 0.0)
	aani.volume_db = -6.0 if kaasu else -10.0
	if not ajo:
		if v <= 0.05 and kulma <= 0.01:
			_toisto = {"kuski": kuski, "kulmat": o.kulmat, "min": INF, "max": -INF, "kulma_max": 0.0}
			_toisto_tulos = {}
			t._valmis()
		return
	var keula0: float = o.keula
	if kulma >= VIHREA_A and kulma <= VIHREA_B:
		o.keula = keula0 + dt
		if int(float(o.keula)) > int(keula0):
			Sfx.play("pickup", -8.0, 1.0 + 0.1 * int(float(o.keula)))
	o.alhaalla = float(o.alhaalla) + dt if kulma < ALHAALLA else 0.0
	o.info = "MOPON KEULINTA   keula ylhäällä %s / %s s" % [_luku(minf(float(o.keula), TAVOITE)), _luku(TAVOITE)]
	if kulma > KAATUU:
		_kaadu()
	elif float(o.keula) >= TAVOITE:
		o.vaihe = "maali"
		Sfx.play("win_small", -6.0)
	elif float(o.alhaalla) > ALHAALLA_AIKA:
		t._pieleen("Keula pysyi maassa: pelkkää ajelua ei kukaan katso. Uusi otto tötsiltä.")
	elif float(o.s) >= MATKA:
		t._pieleen("Maalitötsät tuli vastaan: keula oli ylhäällä vain %s / %s s. Uusi otto tötsiltä." % [_luku(float(o.keula)), _luku(TAVOITE)])


## Keula meni yli: mopo nousee pystyyn takapyörälleen, kuski putoaa satulasta taakse, ja mopo jatkaa ilman kuskia,
## tömähtää pyörilleen ja kaatuu kyljelleen kuvaajan puolelle.
func _kaadu() -> void:
	var o: Dictionary = t._otto
	var vl: Node3D = _s.vl
	var kuski: Node3D = o.hyppaaja
	o.vaihe = "kaatuu"
	o["lt"] = 0.0
	o["kulma0"] = float(o.kulma)
	# Kuski irti moposta (lavastuksen lapseksi, paikka säilyy): putoaa taakse, liukuu ja jää selälleen linjalle.
	kuski.reparent(_s.root as Node3D, true)
	var p0: Vector3 = vl.to_local(kuski.global_position)
	var ks: float = float(o.s) + (p0 - _at(float(o.s))).dot(_dir(float(o.s)))
	o["k_s"] = ks
	o["k_y"] = p0.y - _piste(ks).y
	o["k_v"] = float(o.v) * 0.3
	# Kuskiton mopo nytkähtää eteenpäin ja pysähtyy 1,5 s:ssa (ennen kuin se on kyljellään): jää selvästi kuskin eteen.
	o.v = maxf(float(o.v), 5.5)
	o["jarru"] = float(o.v) / 1.5
	o["k_vy"] = 1.2
	o["k_b0"] = (vl.global_basis.inverse() * kuski.global_basis).orthonormalized()
	o["k_sc"] = kuski.global_basis.get_scale()
	o["maassa"] = false
	o["aanet"] = 0
	kuski.clear_ik()
	kuski.clear_overrides()
	kuski.play("Jump", 0.12)
	(o.kuski_a as Dictionary).anim = "Jump"
	Sfx.play("whoosh", -6.0, 0.8)


func _kaatuu_tick(dt: float) -> void:
	var o: Dictionary = t._otto
	var vl: Node3D = _s.vl
	var malli: Node3D = o.malli
	var kuski: Node3D = o.hyppaaja
	o.lt += dt
	var lt: float = o.lt
	# Mopo: hidastuu, nousee pystyyn (88°: takalokasuoja ei vielä osu maahan), putoaa pyörilleen ja kaatuu kyljelleen.
	o.v = maxf(0.0, float(o.v) - float(o.jarru) * dt)
	o.s += float(o.v) * dt
	var sg: float = _s.kuva.puoli
	if lt < 1.0:
		var ylos := smoothstep(0.0, 1.0, clampf(lt / 0.3, 0.0, 1.0))
		var alas := clampf((lt - 0.55) / 0.4, 0.0, 1.0)
		malli.transform = _mopo_tf(float(o.s), lerpf(float(o.kulma0), 1.53, ylos) * (1.0 - alas * alas))
	else:
		var u := clampf((lt - 1.0) / 0.55, 0.0, 1.0)
		malli.transform = _kylki_tf(float(o.s), _lepokulma() * u * u, sg)
	var aanet: int = o.aanet
	if aanet == 0 and lt >= 0.95:
		o.aanet = 1
		Sfx.play("rattle_hard", -6.0, 1.0)
	elif aanet == 1 and lt >= 1.55:
		o.aanet = 2
		Sfx.play("bike_fall", -3.0, 1.0)
		(o.aani as AudioStreamPlayer).stop()
	(o.aani as AudioStreamPlayer).pitch_scale = maxf(0.6, 2.4 - 1.6 * lt)
	var pyorat: Array = o.pyorat
	(pyorat[1] as Node3D).rotation.x -= float(o.v) * dt / AKSELI.y
	# Kuski: lentää kaaressa taakse (mopon vauhtia hitaammin), suoristuu, osuu jaloilleen, liukuu ja kaatuu selälleen.
	var ks: float = o.k_s
	var dir := _dir(ks)
	var pysty := Basis.looking_at(dir, Vector3.UP)
	if not bool(o.maassa):
		o.k_vy = float(o.k_vy) - 9.8 * dt
		o.k_y = float(o.k_y) + float(o.k_vy) * dt
		ks += float(o.k_v) * dt
		if float(o.k_y) <= MAKUU:
			o.k_y = MAKUU
			o.maassa = true
			kuski.play("Death01", 0.1)
			(o.kuski_a as Dictionary).anim = "Death01"
			Sfx.play("body_fall", -3.0)
	else:
		o.k_v = maxf(0.0, float(o.k_v) - 14.0 * dt)
		ks += float(o.k_v) * dt
	o.k_s = ks
	var kb: Basis = (o.k_b0 as Basis).slerp(pysty, smoothstep(0.0, 1.0, clampf(lt / 0.25, 0.0, 1.0))).scaled(o.k_sc)
	kuski.global_transform = vl.global_transform * Transform3D(kb, _piste(ks) + Vector3(0, float(o.k_y), 0))
	if lt > 3.0:
		t._pieleen("Keula nousi yli ja mopo meni selälleen. Uusi otto tötsiltä.")


## Oton jälkeen (pieleen tai toiston loputtua): pelaajan oma mopo näkyviin lähtöön (se ei ole liikkunut) ja liikenne
## takaisin.
func takaisin(_o: Dictionary, paikalla: bool) -> void:
	_toisto = {}
	_liikenne(true)
	var mt: Node = t.game.mopo_trip
	if mt == null or mt.mopo == null:
		return
	var mp: Node3D = mt.mopo
	mp.visible = true
	if mt.on_foot != null:
		return
	mp.set("controls_enabled", true)
	mp.set_engine(true)
	if paikalla:
		mp.activate_camera()


## Kulmamittari ja kertymä etsinkuvan alareunassa: neljännesympyrä (0° = vaaka, 90° = pysty), vihreä alue 25–55°,
## punainen yli 70°, viisari = keulan kulma. Vieressä kertymäpalkki (keula ylhäällä / tavoite) ja matkapalkki.
func ui_draw(ci: Control, s: Vector2, m: float) -> void:
	var o: Dictionary = t._otto
	if float(o.t) < 0.0 or not o.has("kulma"):
		return
	var f := ThemeDB.fallback_font
	var c := Vector2(s.x / 2.0 + 70.0, s.y - m - 58.0)
	var r := 96.0
	var kulma: float = o.kulma
	var kaari := func(a0: float, a1: float, sade: float, col: Color) -> void:
		var pts := PackedVector2Array([c])
		for i in 13:
			var a := lerpf(a0, a1, i / 12.0)
			pts.append(c + Vector2(cos(a), -sin(a)) * sade)
		ci.draw_colored_polygon(pts, col)
	kaari.call(-0.04, PI * 0.5 + 0.04, r + 6.0, Color(0, 0, 0, 0.55))
	kaari.call(0.0, VIHREA_A, r, Color(0.85, 0.7, 0.15, 0.92))
	kaari.call(VIHREA_A, VIHREA_B, r, Color(0.25, 0.65, 0.25, 0.92))
	kaari.call(VIHREA_B, KAATUU, r, Color(0.9, 0.5, 0.1, 0.92))
	kaari.call(KAATUU, PI * 0.5, r, Color(0.75, 0.15, 0.1, 0.92))
	kaari.call(0.0, PI * 0.5, 30.0, Color(0.12, 0.12, 0.13, 0.95))
	# Viisari: mopon keula. Musta reunus ja valkoinen ydin, kärjessä etupyörä.
	var k := clampf(kulma, 0.0, PI * 0.5)
	var karki := c + Vector2(cos(k), -sin(k)) * (r + 2.0)
	ci.draw_line(c, karki, Color(0, 0, 0, 0.85), 9.0)
	ci.draw_line(c, karki, Color(1, 1, 1, 0.95), 5.0)
	ci.draw_circle(karki, 9.0, Color(0, 0, 0, 0.85))
	ci.draw_circle(karki, 6.0, Color(1, 1, 1, 0.95))
	ci.draw_circle(c, 13.0, Color(0, 0, 0, 0.85))
	ci.draw_circle(c, 9.0, Color(0.8, 0.8, 0.82))
	var asteet := "%d°" % roundi(rad_to_deg(kulma))
	ci.draw_string_outline(f, Vector2(c.x - 24.0, c.y - r - 14.0), asteet, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0, 0, 0, 0.7))
	ci.draw_string(f, Vector2(c.x - 24.0, c.y - r - 14.0), asteet, HORIZONTAL_ALIGNMENT_LEFT, -1, 30,
		Color(0.5, 1.0, 0.5) if kulma >= VIHREA_A and kulma <= VIHREA_B else Color(1, 1, 1, 0.95))
	# Kertymä (keula ylhäällä vihreällä) ja matka maalitötsille.
	var bx := c.x + r + 34.0
	var bw := 260.0
	var osuus := clampf(float(o.keula) / TAVOITE, 0.0, 1.0)
	ci.draw_rect(Rect2(bx - 3, c.y - 47, bw + 6, 30), Color(0, 0, 0, 0.55))
	ci.draw_rect(Rect2(bx, c.y - 44, bw, 24), Color(0.3, 0.3, 0.32, 0.9))
	ci.draw_rect(Rect2(bx, c.y - 44, bw * osuus, 24), Color(0.25, 0.65, 0.25, 0.95))
	for i in range(1, int(TAVOITE)):
		ci.draw_line(Vector2(bx + bw * i / TAVOITE, c.y - 44), Vector2(bx + bw * i / TAVOITE, c.y - 20), Color(0, 0, 0, 0.5), 2.0)
	ci.draw_string_outline(f, Vector2(bx, c.y - 54), "KEULA YLHÄÄLLÄ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.7))
	ci.draw_string(f, Vector2(bx, c.y - 54), "KEULA YLHÄÄLLÄ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.95))
	var matka := clampf(float(o.s) / MATKA, 0.0, 1.0)
	ci.draw_rect(Rect2(bx - 3, c.y - 11, bw + 6, 14), Color(0, 0, 0, 0.55))
	ci.draw_rect(Rect2(bx, c.y - 8, bw, 8), Color(0.3, 0.3, 0.32, 0.9))
	ci.draw_rect(Rect2(bx, c.y - 8, bw * matka, 8), Color(1, 1, 1, 0.9))
	# Maalitötsä matkapalkin päässä.
	ci.draw_colored_polygon(PackedVector2Array([Vector2(bx + bw + 6, c.y + 2), Vector2(bx + bw + 22, c.y + 2), Vector2(bx + bw + 14, c.y - 22)]),
		Color(1.0, 0.45, 0.05))


# --- Testi: --scene=temput_keulinta --------------------------------------------------------------------------------------

## Testin kaasu näppäimellä kuten pelaaja: "pohjassa" = koko ajan, "matala" ja "aja" = säädin kohti 14° tai 40°.
func _botti_tick() -> void:
	var o: Dictionary = t._otto
	var paina := false
	if _botti != "" and not o.is_empty() and str(o.id) == "t9" and o.has("kulma") and float(o.t) >= 0.0 and str(o.vaihe) == "ajo":
		var ennuste: float = float(o.kulma) + 0.22 * float(o.om)
		match _botti:
			"pohjassa":
				paina = true
			"matala":
				paina = ennuste < deg_to_rad(14.0)
			"aja":
				paina = ennuste < deg_to_rad(40.0)
	if paina:
		Input.action_press("forward")
	else:
		Input.action_release("forward")


## Mopon keulinta: valinta mopopojilta, linjan esteettömyys ja maan korkeus, lähtövihje mopon selässä, neljä ottoa
## (ei kaasua: keula pysyy maassa; kaasu pohjassa: mopo selälleen ja kuski putoaa; matala keula: matka loppuu; säädin:
## onnistuu) toistoineen, palkinto, sarvihatun repliikki sekä oman mopon ja liikenteen paluu.
func testi() -> void:
	var game: Node = t.game
	var gw: Object = t._gw()
	game.money = 100.0
	game.mokki.ensure_built()
	game._start_mopo()
	await t._tf(20)
	var mt: Node3D = game.mopo_trip
	var vl: Node3D = mt.vaala
	mt.siirra("vaala", vl.race_spot + Vector3(0, 0.3, 0), 0.0)
	await t._tf(40)
	t._eristys()
	if t._v.is_empty():
		t._vika("Vaalan osaa ei rakennettu")
		return
	gw.kamera = true
	game.hatut_omat = ["sarvet"]
	game._set_hat("sarvet")
	# Valinta mopopojilta jalan (kuten T3).
	if mt.on_foot == null:
		game._mopo_dismount()
	await t._tf(2)
	var kd: Dictionary = vl.doors.filter(func(d: Dictionary) -> bool: return d.id == "kiihdytys")[0]
	game.walker_out.global_position = mt.to_global(vl.race_spot + Vector3(0, 0.5, 0) + (kd.out as Vector3) * 3.0)
	await t._tf(15)
	game._on_vaala_door("kiihdytys")
	await t._tf(3)
	var o9: Dictionary = t._valinta("mopopojat", "temput_t9")
	print("TEMPUT T9 valinta '%s' %s" % [o9.get("text"), o9.get("enabled")])
	if o9.is_empty() or not o9.enabled:
		t._vika("keulinnan valinta puuttuu mopopojilta")
		game._talk_box.close()
		return
	game._talk_choose("temput_t9")
	await t._tf(5)
	print("TEMPUT T9 sovittu '%s', lavastus %s, viesti '%s'" % [t.sovittu, _valid(), game._msg.text.left(120)])
	if t.sovittu != "t9" or not _valid():
		t._vika("keulinta: ei sovittu tai linjaa ei löytynyt")
		return
	var G := func(s: float, x: float, y: float) -> Vector3: return vl.to_global(_piste(s) + _side(s) * x + Vector3(0, y, 0))
	var kuva: Dictionary = _s.kuva
	var jani: Node3D = _s.jani
	var este := _este(vl)
	# Linjan suoruus ja korkeus: suurin poikkeama lähdön ja lopun välisestä janasta, korkeusero ja ajopinta vs. maasto.
	var a0 := _at(0.0)
	var a1 := _at(S_LOPPU)
	var mutka := 0.0
	var lo := INF
	var hi := -INF
	var ero_h := 0.0
	var ero_r := 0.0
	var si := 0.0
	while si <= S_LOPPU:
		var p := _piste(si)
		mutka = maxf(mutka, Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a0.x, a0.z), Vector2(a1.x, a1.z)).distance_to(Vector2(p.x, p.z)))
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
		ero_h = maxf(ero_h, absf(p.y - float(vl.h(p.x, p.z))))
		ero_r = maxf(ero_r, absf(p.y - _at(si).y))
		si += 2.0
	print("TEMPUT T9 linja: mutka %.2f m, korkeusero %.2f m, ajopinta maastosta enintään %.2f m ja radan näytteistä %.2f m, este '%s', kuvaaja %.1f m %s kohdassa %.0f m, lähtö %.0f m mopopojista" % [
		mutka, hi - lo, ero_h, ero_r, este, float(kuva.x), "oikealla" if float(kuva.puoli) > 0.0 else "vasemmalla", float(kuva.s),
		_piste(0.0).distance_to(vl.race_spot)])
	if este != "":
		t._vika("linjalla on este: " + este)
	if mutka > 1.5:
		t._vika("linja ei ole suora (%.1f m)" % mutka)
	# Takaisin mopon selkään ja lähtötötsille.
	game._mopo_remount()
	await t._tf(3)
	var mp: Node3D = mt.mopo
	var lahtoon := func() -> void:
		var d := _dir(0.0)
		mp.global_position = vl.to_global(_piste(-0.4) + Vector3(0, 0.3, 0))
		mp.global_rotation.y = vl.global_rotation.y + atan2(-d.x, -d.z)
		mp.set("velocity", Vector3.ZERO)
		mp.set("speed", 0.0)
	lahtoon.call()
	await t._tf(25)
	print("TEMPUT T9 vihje '%s', Jani näkyy %s" % [game._hint.text, jani.is_visible_in_tree()])
	if not game._hint.text.contains("Mopon keulinta"):
		t._vika("keulinnan lähtövihje puuttuu")
	await t._lahikuva("_01_linja_ylhaalta", G.call(50.0, 0.01, 95.0), G.call(50.0, 0.0, 0.0), 60.0)
	await t._lahikuva("_02_lahto", G.call(-8.0, 2.5, 2.6), G.call(6.0, 0.0, 0.6), 50.0)
	await t._lahikuva("_02b_maali", G.call(MATKA - 9.0, 0.0, 2.2), G.call(MATKA, 0.0, 0.3), 50.0)
	await t._lahikuva("_02c_kuvaaja_tielta", G.call(float(kuva.s), 0.0, 1.6), jani.global_position + Vector3(0, 1.0, 0), 45.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	game.get_tree().process_frame.connect(_botti_tick)
	for koe: String in ["maassa", "selälleen", "matala", "onnistuu"]:
		_botti = {"maassa": "", "selälleen": "pohjassa", "matala": "matala", "onnistuu": "aja"}[koe]
		lahtoon.call()
		await t._tf(12)
		if not game._hint.text.contains("Mopon keulinta"):
			t._vika("lähtövihje puuttuu ennen koetta %s ('%s')" % [koe, game._hint.text])
		Input.action_press("interact")
		await t._tf(3)
		Input.action_release("interact")
		await t._tf(2)
		if not t.kuvaamassa():
			t._aloita("t9")
			await t._tf(2)
			print("TEMPUT T9 %s: vuorovaikutusnäppäin ei aloittanut, aloitettu suoraan" % koe)
		if not t.kuvaamassa():
			t._vika("keulinta ei alkanut (%s)" % koe)
			break
		var kuski: Node3D = t._otto.hyppaaja
		var malli: Node3D = t._otto.malli
		if mp.visible:
			t._vika("pelaajan oma mopo jäi näkyviin oton ajaksi")
		if koe == "maassa":
			await t._tf(12)
			await t._kuva("_03_rec")
			await t._lahikuva("_04_mopo_sivulta", G.call(0.0, float(kuva.puoli) * 3.2, 1.0), G.call(0.0, 0.0, 0.8), 40.0)
			await t._lahikuva("_04b_mopo_edesta", G.call(3.2, 0.3, 1.2), G.call(0.0, 0.0, 0.9), 40.0)
			await t._lahikuva("_04c_mopo_ylhaalta", G.call(-0.2, 0.01, 3.6), G.call(-0.2, 0.0, 0.6), 40.0)
			await t._lahikuva("_04d_pyorat_maassa", G.call(-0.6, float(kuva.puoli) * 2.2, 0.25), G.call(-0.6, 0.0, 0.25), 35.0)
			await t._kolme("_05_kuvaaja", jani, 1.55, 1.6)
			t._kuvaaja_mittaa(jani, vl, "Tunturi-Jani (keulinta)")
			var lk: int = Asento.solids(kuski, vl, 2.0)
			print("TEMPUT T9 kuskin läpimenot lähdössä %d" % lk)
			if lk > 0:
				t._vika("kuskin läpimenoja lähdössä %d" % lk)
			t._otto.t = -0.8
		else:
			t._otto.t = -0.3
		var n := 0
		var kuvat := {}
		var kulma_max := 0.0
		var rako_min := INF
		var rako_max := -INF
		while t.kuvaamassa() and n < 6000:
			var o: Dictionary = t._otto
			var vaihe: String = o.get("vaihe", "")
			var kulma: float = o.get("kulma", 0.0)
			var lt: float = o.get("lt", 0.0)
			kulma_max = maxf(kulma_max, kulma)
			if vaihe != "kaatuu" and float(o.t) >= 0.0:
				# Takapyörän alin kohta maan pinnasta (akseli - säde): ei uppoa eikä leiju.
				var ak: Vector3 = vl.to_local(malli.to_global(AKSELI))
				var rako: float = ak.y - AKSELI.y - _piste(float(o.s)).y
				rako_min = minf(rako_min, rako)
				rako_max = maxf(rako_max, rako)
			var sk: float = o.get("s", 0.0)
			var pu: float = kuva.puoli
			if koe == "maassa" and not kuvat.has("ajo") and float(o.t) > 1.6:
				kuvat["ajo"] = 1
				await t._kuva("_06_keula_maassa")
			if koe == "selälleen" and not kuvat.has("ylos") and vaihe == "ajo" and kulma > deg_to_rad(42.0):
				kuvat["ylos"] = 1
				_tauko = true
				await t._kuva("_07_keula_ylhaalla")
				await t._lahikuva("_07b_keula_sivulta", G.call(sk - 0.2, pu * 3.6, 1.2), G.call(sk - 0.2, 0.0, 1.1), 40.0)
				await t._lahikuva("_07c_keula_edesta", G.call(sk + 3.4, pu * 0.6, 1.4), G.call(sk - 0.3, 0.0, 1.2), 40.0)
				await t._lahikuva("_07d_keula_ylhaalta", G.call(sk - 0.5, 0.01, 4.2), G.call(sk - 0.5, 0.0, 1.0), 40.0)
				await t._lahikuva("_07e_takapyora", G.call(sk, pu * 1.8, 0.25), G.call(sk, 0.0, 0.3), 35.0)
				await t._lahikuva("_07f_kadet", G.call(sk - 2.2, pu * 1.0, 2.3), malli.to_global(Vector3(0, 1.08, -0.46)), 30.0)
				var lk2: int = Asento.solids(kuski, vl, 2.0)
				print("TEMPUT T9 keulivan kuskin läpimenot %d (kulma %.0f°)" % [lk2, rad_to_deg(kulma)])
				if lk2 > 0:
					t._vika("keulivan kuskin läpimenoja %d" % lk2)
				_tauko = false
			if koe == "selälleen" and not kuvat.has("pysty") and vaihe == "kaatuu" and lt > 0.32:
				kuvat["pysty"] = 1
				_tauko = true
				await t._kuva("_08_selalleen")
				await t._lahikuva("_08b_selalleen_sivulta", G.call(sk - 0.8, pu * 5.0, 1.4), G.call(sk - 0.8, 0.0, 1.0), 45.0)
				_tauko = false
			if koe == "selälleen" and not kuvat.has("putoaa") and vaihe == "kaatuu" and lt > 0.75:
				kuvat["putoaa"] = 1
				_tauko = true
				await t._lahikuva("_09_putoaa_sivulta", G.call(sk - 2.0, pu * 6.5, 1.4), G.call(sk - 2.0, 0.0, 0.8), 45.0)
				_tauko = false
			if koe == "selälleen" and not kuvat.has("nurin") and vaihe == "kaatuu" and lt > 2.5:
				kuvat["nurin"] = 1
				_tauko = true
				await t._kuva("_10_nurin")
				var ks: float = o.k_s
				var lk3: int = Asento.solids(kuski, vl, 2.5)
				var vali: float = vl.to_local(kuski.global_position).distance_to(vl.to_local(malli.global_position))
				print("TEMPUT T9 kaatuneen kuskin läpimenot %d, kuski %.1f m mopon takana" % [lk3, vali])
				if lk3 > 0:
					t._vika("kaatuneen kuskin läpimenoja %d" % lk3)
				if vali < 2.2:
					t._vika("kaatunut kuski liian lähellä mopoa (%.1f m)" % vali)
				await t._lahikuva("_10b_kuski_sivulta", G.call(ks - 0.8, pu * 3.6, 1.3), G.call(ks - 0.8, 0.0, 0.3), 45.0)
				await t._lahikuva("_10c_kuski_ylhaalta", G.call(ks - 0.8, 0.01, 4.5), G.call(ks - 0.8, 0.0, 0.0), 45.0)
				await t._lahikuva("_10d_mopo_kyljellaan", G.call(sk + 0.5, pu * 3.4, 1.6), G.call(sk, pu * 0.5, 0.3), 45.0)
				await t._lahikuva("_10e_mopo_edesta_maassa", G.call(sk + 3.2, pu * 0.5, 0.35), G.call(sk, pu * 0.5, 0.3), 40.0)
				_tauko = false
			if koe == "matala" and not kuvat.has("matala") and float(o.get("s", 0.0)) > 40.0:
				kuvat["matala"] = 1
				await t._kuva("_11_matala_keula")
			if koe == "onnistuu" and not kuvat.has("k1") and float(o.get("keula", 0.0)) > 1.0:
				kuvat["k1"] = 1
				await t._kuva("_12_keula_1s")
			if koe == "onnistuu" and not kuvat.has("k4") and float(o.get("keula", 0.0)) > 4.0:
				kuvat["k4"] = 1
				await t._kuva("_13_keula_4s")
			if koe == "onnistuu" and not kuvat.has("maali") and vaihe == "maali" and float(o.get("v", 9.0)) < 2.0:
				kuvat["maali"] = 1
				await t._kuva("_14_maali")
			await t._tf(1)
			n += 1
		await t._tf(3)
		print("TEMPUT T9 %s: suurin kulma %.0f°, takapyörän rako maahan %.3f..%.3f m, kuvat %s, katsomassa %s, viesti '%s'" % [koe, rad_to_deg(kulma_max),
			rako_min, rako_max, kuvat.keys(), gw.katsomassa(), game._msg.text.left(90)])
		if rako_min < -0.02 or rako_max > 0.03:
			t._vika("takapyörä uppoaa tai leijuu (%s): %.3f..%.3f m" % [koe, rako_min, rako_max])
		if koe == "maassa" and not game._msg.text.contains("Keula pysyi maassa"):
			t._vika("ilman kaasua otto ei mennyt pieleen keulan pysyttyä maassa")
		if koe == "selälleen" and (not game._msg.text.contains("selälleen") or kuvat.size() < 4):
			t._vika("kaasu pohjassa mopo ei mennyt selälleen")
		if koe == "matala" and not game._msg.text.contains("Maalitötsät"):
			t._vika("matalalla keulalla matka ei loppunut kesken")
		if koe != "onnistuu" and (t.sovittu != "t9" or not mp.visible or mp.get("controls_enabled") != true or gw.katsomassa() or mt.on_foot != null):
			t._vika("pieleen menneen oton jälkeen sovittu tai oma mopo ei palannut (%s)" % koe)
		if koe == "onnistuu" and (not gw.katsomassa() or kuvat.size() < 3):
			t._vika("säätimen ajama keulinta ei onnistunut")
	_botti = ""
	_tauko = false
	game.get_tree().process_frame.disconnect(_botti_tick)
	Input.action_release("forward")
	if not gw.katsomassa():
		return
	var nay: Array = gw._toisto.nayttelijat
	print("TEMPUT T9 toiston näyttelijöitä %d" % nay.size())
	if nay.size() < 4:
		t._vika("mopo, kuski tai pyörät puuttuvat toistosta")
	var k2: Node3D = nay[1].node if nay.size() > 1 else null
	await t._testi_toisto("_15_t9", func() -> Vector3: return k2.to_global(k2.bone_position("Head")) if is_instance_valid(k2) else Vector3.ZERO, 5.5)
	# V-159 (f): toistossa kuski nojaa keulan mukana (kulma otosta), ei jää viimeisen ruudun nojaukseen.
	var tu := _toisto_tulos
	if tu.is_empty() or float(tu.kulma_max) < VIHREA_A or float(tu.min) > -0.3 or float(tu.max) - float(tu.min) < 0.1:
		t._vika("toistossa kuski ei nojaa keulinnan mukana (nojaus %s..%s, keula enintään %s rad)" % [tu.get("min"), tu.get("max"), tu.get("kulma_max")])
	else:
		print("TEMPUT T9 toiston nojaus %.2f..%.2f rad, keula enintään %.0f°" % [float(tu.min), float(tu.max), rad_to_deg(float(tu.kulma_max))])
	await t._tf(10)
	var autot := 0
	for car: Variant in mt._cars:
		if (car as Node3D).visible and (car as Node).process_mode != Node.PROCESS_MODE_DISABLED:
			autot += 1
	print("TEMPUT T9: tehdyt %s, kasetti %s, askel %d, oma mopo näkyy %s, ohjaus %s, sovittu '%s', lavastus näkyy %s, liikenne %d/%d, viesti '%s'" % [
		t.tehdyt.keys(), t.kasetti_vaala, t.askel, mp.visible, mp.get("controls_enabled"), t.sovittu, (_s.root as Node3D).visible, autot,
		(mt._cars as Array).size(), game._msg.text.left(200)])
	if not t.tehdyt.has("t9") or not t.kasetti_vaala or not mp.visible or mp.get("controls_enabled") != true:
		t._vika("keulinta: palkinto tai oman mopon paluu puuttuu")
	if not game._msg.text.contains("sarvet"):
		t._vika("sarvihatun lisärepliikki puuttuu")
	if t.sovittu != "" or (_s.root as Node3D).visible:
		t._vika("tempun jälkeen lavastus jäi näkyviin")
	if autot != (mt._cars as Array).size():
		t._vika("liikenne ei palannut tempun jälkeen")
	await t._kuva("_16_lopuksi")
