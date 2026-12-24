extends Node3D
## Ilmeet pelissä (scripts/ilmeet.gd, docs/ilmeet.md "Pelissä"): päähahmot saavat kasvot ulkonäön avaimesta "kuka", ja kun
## peli puhuu (puhekupla, keskusteluikkuna, Sfx.speak ääniryhmällä), puhujan suu liikkuu ja ilme tulee repliikistä.
## tools/testit/aja.sh tscn tools/testit/ilmeet_peli.tscn
## Tulostaa PELI-rivit; TESTI VIKA -rivi = testi epäonnistuu. Kuvat: jokaisen puhetavan lähikuva ja koontikuva.

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Kalle := preload("res://scripts/korpikeittaja.gd")
const DialogueBox := preload("res://scripts/dialogue_box.gd")
const Ratsia := preload("res://scripts/ratsia.gd")

const VALI := 1.7  # hahmojen väli rivissä (m): yli kuplan säteen (Ilmeet.KUPLA_SADE)
const AANI_REPLIIKKI := "No voi kiitos! Kippis!"  # assets/aanet/helena (hakemisto.json): äänitiedosto on olemassa

var out := "user://ilmeet_peli"
var cam: Camera3D
var vikoja := 0
var h := {}  # tunnus -> hahmo
var kuplat := {}  # tunnus -> Label3D
var kuvat: Array = []  # [otsikko, Image]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and not a[0].begins_with("--"):
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)
	add_child(sun)
	var s2 := DirectionalLight3D.new()
	s2.rotation_degrees = Vector3(-20, 140, 0)
	s2.light_energy = 0.5
	add_child(s2)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.6, 0.6, 0.6))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA ilmeet_peli: ", s)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _g(c: Node3D, b: String) -> Vector3:
	return c.to_global(c.bone_position(b))


func _kamera(c: Node3D, yaw_deg := 12.0, fov := 20.0, dist := 1.15, alas := 0.0) -> void:
	var target := _g(c, "Head") + Vector3(0, 0.005 - alas, 0)
	var fwd := _g(c, "ball_l") - _g(c, "foot_l")
	fwd.y = 0
	fwd = fwd.normalized()
	cam.fov = fov
	cam.global_position = target + fwd.rotated(Vector3.UP, deg_to_rad(yaw_deg)) * dist
	cam.look_at(target, Vector3.UP)


func _kuva(nimi: String, otsikko: String) -> void:
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	var img := get_viewport().get_texture().get_image()
	var k := img.get_height()
	img = img.get_region(Rect2i((img.get_width() - k) / 2, 0, k, k))
	img.save_png("%s/%s.png" % [out, nimi])
	kuvat.append([otsikko, img])


## Suun suurin ja pienin avaus (suu_auki) ja ilmekanavan suurin arvo näin monen sekunnin aikana.
func _seuraa(ilm: Node, sekuntia: float, kanava := "") -> Dictionary:
	var r := {"max": 0.0, "min": 1.0, "kan": 0.0, "hampaat": false}
	var t := 0.0
	while t < sekuntia:
		await get_tree().process_frame
		t += get_process_delta_time()
		var a: float = ilm.arvo("suu_auki")
		r.max = maxf(r.max, a)
		r.min = minf(r.min, a)
		if kanava != "":
			r.kan = maxf(r.kan, ilm.arvo(kanava))
		if ilm._suu != null and ilm._suu.visible:
			r.hampaat = true
	return r


func _hiljaa(paitsi: String) -> void:
	for n: String in h:
		var ilm: Node = h[n].get_node_or_null("Ilmeet")
		if n != paitsi and ilm != null and ilm.puhe_t > 0.0:
			_vika("%s puhuu, vaikka repliikki on hahmon %s" % [n, paitsi])


func _lopeta() -> void:
	for n: String in kuplat:
		kuplat[n].text = ""
	for n: String in h:
		var ilm: Node = h[n].get_node_or_null("Ilmeet")
		if ilm != null:
			ilm.puhe_t = 0.0
			ilm._hetki_t = 0.0
			ilm._sanottu = ""
	Sfx.stop_speech()
	await _odota(0.9)  # Sfx.speak ei toista samaa repliikkiä 800 ms sisällä, ja kasvot ehtivät lepoon


func _run() -> void:
	# 1) Päähahmot pelin omilla ulkonäöillä: kasvot tulevat avaimesta "kuka", nimettömälle sivuhahmolle (taksikuski) ei.
	var lookit := {"pelaaja": Looks.player(), "santtu": Mokki.SANTTU_LOOK, "helena": Cutscene.HELENA, "sinikka": Looks.SINIKKA,
		"kalle": Kalle.KALLE, "taksi": Looks.TAXI_DRIVER}
	var i := 0
	for n: String in lookit:
		var t0 := Time.get_ticks_usec()
		# Kääre kuten pelissä (villager.gd): hahmo ja kupla ovat saman solmun lapsia, kupla pään yllä.
		var kaare := Node3D.new()
		kaare.position = Vector3((i - 2.5) * VALI, 0, 0)
		add_child(kaare)
		var c: Node3D = Looks.make(kaare, lookit[n])
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		c.restart("Idle", 0.0, 0.0)
		h[n] = c
		kuplat[n] = B.bubble(kaare, Vector3(0, 2.3, 0), Color.WHITE, 0.6)
		var ilm := c.get_node_or_null("Ilmeet")
		print("PELI luonti %s: %.0f ms, kasvot %s, kuka '%s'" % [n, ms, ilm != null, ilm.kuka if ilm != null else ""])
		if n == "taksi":
			if ilm != null or c.ilmeet != null:
				_vika("sivuhahmo sai kasvot")
		elif ilm == null or c.ilmeet != ilm or ilm.kuka != n:
			_vika("%s: kasvot puuttuvat tai tunnus väärä" % n)
		i += 1
	# Toinen samaa ruumiintyyppiä: verkko tulee välimuistista (V-530: ensimmäinen luonti on hidas).
	var t1 := Time.get_ticks_usec()
	var toinen: Node3D = Looks.make(self, Mokki.SANTTU_LOOK)
	print("PELI luonti santtu uudelleen: %.0f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
	toinen.queue_free()
	for k in 8:
		await get_tree().process_frame
	await _odota(0.3)

	# 2) Puhekupla hahmon yllä: vain se hahmo puhuu, suu aukeaa ja sulkeutuu, ilme repliikistä (nauru).
	kuplat.santtu.text = "Hah hah hah! No sehän meni hyvin, perkele sentään kun nauratti."
	_kamera(h.santtu)
	await _odota(0.25)
	var ilm_s: Node = h.santtu.ilmeet
	if ilm_s.puhe_t <= 0.0:
		_vika("kupla ei saanut Santtua puhumaan")
	_hiljaa("santtu")
	var r: Dictionary = await _seuraa(ilm_s, 1.2, "hymy")
	print("PELI kupla santtu: suu %.2f..%.2f, hymy %.2f, hampaat %s" % [r.min, r.max, r.kan, r.hampaat])
	if r.max - r.min < 0.12:
		_vika("Santun suu ei liiku kuplan aikana (%.2f..%.2f)" % [r.min, r.max])
	if r.kan < 0.4:
		_vika("naururepliikki ei tuonut hymyä (%.2f)" % r.kan)
	if not r.hampaat:
		_vika("hampaat eivät tulleet näkyviin puheessa")
	ilm_s.rapsytys = false
	await _kuva("1_kupla_santtu", "Kupla: Santtu nauraa")
	ilm_s.rapsytys = true
	# puhe loppuu itsestään tekstin pituuden mukaan, ja ilme palaa lepoon
	await _odota(Ilmeet.puheaika(kuplat.santtu.text) + Ilmeet.HETKI_HANTA + 0.8)
	if ilm_s.puhe_t > 0.0 or ilm_s.arvo("suu_auki") > 0.03 or ilm_s.arvo("hymy") > 0.05:
		_vika("Santun kasvot eivät palanneet lepoon (puhe %.2f, suu %.2f, hymy %.2f)" % [ilm_s.puhe_t, ilm_s.arvo("suu_auki"), ilm_s.arvo("hymy")])
	if ilm_s._suu != null and ilm_s._suu.visible:
		_vika("hampaat jäivät näkyviin levossa")
	await _lopeta()

	# 3) Sivuhahmon kupla ei liikuta päähahmon suuta, vaikka päähahmo seisoo vieressä (0,6 m).
	var taksi_x: float = h.taksi.get_parent().position.x
	h.taksi.get_parent().position.x = h.kalle.get_parent().position.x + 0.6
	await get_tree().process_frame
	kuplat.taksi.text = "No johan on, kuka tämän on tänne jättänyt?"
	await _odota(0.3)
	_hiljaa("taksi")
	h.taksi.get_parent().position.x = taksi_x
	await _lopeta()

	# 4) Keskusteluikkuna: puhuja annetaan solmuna (main.gd _talk_open), ilme repliikistä (hämmästys).
	var box = DialogueBox.new()
	add_child(box)
	box.puhuja = h.sinikka.get_parent()  # kääre kuten pelissä: kasvot löytyvät sen alta
	box.open("Sinikka", Color(1.0, 0.6, 0.7), "Mitä ihmettä?! Ihanko totta sinä tulit tänne asti?", [])
	_kamera(h.sinikka)
	await _odota(0.2)
	var ilm_si: Node = h.sinikka.ilmeet
	if ilm_si.puhe_t <= 0.0:
		_vika("keskusteluikkuna ei saanut Sinikkaa puhumaan")
	_hiljaa("sinikka")
	r = await _seuraa(ilm_si, 1.0, "kulmat_ylos")
	print("PELI ikkuna sinikka: suu %.2f..%.2f, kulmat_ylos %.2f" % [r.min, r.max, r.kan])
	if r.max - r.min < 0.12 or r.kan < 0.5:
		_vika("Sinikan suu tai hämmästys puuttuu (suu %.2f..%.2f, kulmat %.2f)" % [r.min, r.max, r.kan])
	ilm_si.rapsytys = false
	await _kuva("2_ikkuna_sinikka", "Keskusteluikkuna: Sinikka hämmästyy")
	ilm_si.rapsytys = true
	box.close()
	await get_tree().process_frame
	if ilm_si.puhe_t > 0.0:
		_vika("Sinikan puhe jatkuu, vaikka keskusteluikkuna suljettiin (%.2f)" % ilm_si.puhe_t)
	box.puhuja = null
	await _lopeta()

	# 5) Ääniryhmä (välianimaation tekstitys, cutscene.gd _repliikki): ryhmä = hahmon tunnus. Repliikillä on
	#    äänitiedosto: puhe kestää äänen pituuden ja loppuu, kun ääni loppuu.
	var pituus: float = Sfx.voice_length("helena", AANI_REPLIIKKI)
	Sfx.speak("helena", AANI_REPLIIKKI)
	_kamera(h.helena)
	await _odota(0.15)
	var ilm_h: Node = h.helena.ilmeet
	print("PELI ääni helena: tiedoston pituus %.2f s, puhe_t %.2f, ääni %s" % [pituus, ilm_h.puhe_t, ilm_h._aani])
	if pituus <= 0.0:
		_vika("äänitiedostoa ei löytynyt repliikille")
	elif not ilm_h._aani or absf(ilm_h.puhe_t - pituus) > 0.5:
		_vika("Helenan puhe ei kestä äänen pituutta (puhe_t %.2f, ääni %.2f)" % [ilm_h.puhe_t, pituus])
	_hiljaa("helena")
	r = await _seuraa(ilm_h, minf(1.0, maxf(0.4, pituus - 0.4)), "hymy")
	print("PELI ääni helena: suu %.2f..%.2f, hymy %.2f, taso huippu %.2f (0 = äänilaite ei miksaa, suu liikkuu omalla tahdilla)" % [
		r.min, r.max, r.kan, ilm_h._aani_max])
	if r.max < 0.08:
		_vika("Helenan suu ei liiku äänen aikana (%.2f)" % r.max)
	ilm_h.rapsytys = false
	await _kuva("3_aani_helena", "Ääni: Helena kiittää")
	ilm_h.rapsytys = true
	await _odota(maxf(0.0, pituus - 1.3) + 1.6)
	if ilm_h.puhe_t > 0.0:
		_vika("Helenan puhe jatkuu äänen loputtua (%.2f)" % ilm_h.puhe_t)
	await _lopeta()

	# 6) Pelaaja ääniryhmällä ilman äänitiedostoa, kipu repliikistä.
	Sfx.speak("pelaaja", "Auts! Nyt sattuu ihan oikeasti.")
	_kamera(h.pelaaja)
	await _odota(0.15)
	var ilm_p: Node = h.pelaaja.ilmeet
	if ilm_p.puhe_t <= 0.0:
		_vika("ääniryhmä pelaaja ei saanut pelaajaa puhumaan")
	_hiljaa("pelaaja")
	r = await _seuraa(ilm_p, 0.8, "silma_v")
	print("PELI ryhmä pelaaja: suu %.2f..%.2f, silmät kiinni %.2f" % [r.min, r.max, r.kan])
	if r.kan < 0.5:
		_vika("kipurepliikki ei tuonut tuskaa (%.2f)" % r.kan)
	ilm_p.rapsytys = false
	await _kuva("4_ryhma_pelaaja", "Tekstitys: pelaajaan sattuu")
	ilm_p.rapsytys = true
	await _lopeta()

	# 7) Sama tunnus kahdesti (välianimaation kopio): kameraa lähempi puhuu. Piilotettu hahmo ei puhu.
	var kopio: Node3D = Looks.make(self, Looks.player())
	kopio.position = Vector3(0, 0, 6.0)
	kopio.restart("Idle", 0.0, 0.0)
	for k in 6:
		await get_tree().process_frame
	_kamera(h.pelaaja)
	Sfx.speak("pelaaja", "Kumpi meistä tässä nyt puhuu?")
	await _odota(0.15)
	if h.pelaaja.ilmeet.puhe_t <= 0.0 or kopio.ilmeet.puhe_t > 0.0:
		_vika("kahdesta pelaajasta puhui väärä (lähi %.2f, kauko %.2f)" % [h.pelaaja.ilmeet.puhe_t, kopio.ilmeet.puhe_t])
	await _lopeta()
	h.pelaaja.visible = false
	Sfx.speak("pelaaja", "Entä nyt, kun toinen on piilossa?")
	await _odota(0.15)
	if kopio.ilmeet.puhe_t <= 0.0 or h.pelaaja.ilmeet.puhe_t > 0.0:
		_vika("piilotettu pelaaja puhui tai näkyvä ei puhunut")
	h.pelaaja.visible = true
	kopio.queue_free()
	await _lopeta()

	# 8) Laulu (♪) liikuttaa suuta, vaikka sitä ei lueta ääneen; äänitehoste (*) ei.
	kuplat.kalle.text = "♪ Korven kutsu käy, ei tietä näy ♪"
	await _odota(0.25)
	if h.kalle.ilmeet.puhe_t <= 0.0:
		_vika("laulu ei liikuta Kallen suuta")
	await _lopeta()
	kuplat.kalle.text = "*röyh*"
	await _odota(0.25)
	if h.kalle.ilmeet.puhe_t > 0.0:
		_vika("äänitehoste liikuttaa Kallen suuta")
	await _lopeta()

	# 9) Animaatio kertoo tapahtuman: osuma = tuska, ja paluu lepoon.
	h.kalle.restart("Hit_Head", 0.05)
	_kamera(h.kalle)
	await _odota(0.45)
	var tuska: float = h.kalle.ilmeet.arvo("kulmat_alas")
	print("PELI animaatio Hit_Head kalle: kulmat_alas %.2f" % tuska)
	if tuska < 0.4:
		_vika("osuma-animaatio ei tuonut tuskaa (%.2f)" % tuska)
	h.kalle.ilmeet.rapsytys = false
	await _kuva("5_osuma_kalle", "Animaatio: Kalle saa osuman")
	h.kalle.ilmeet.rapsytys = true
	h.kalle.restart("Idle", 0.1)
	await _odota(0.9)
	if h.kalle.ilmeet.arvo("kulmat_alas") > 0.05:
		_vika("tuska jäi kasvoille osuman jälkeen (%.2f)" % h.kalle.ilmeet.arvo("kulmat_alas"))

	# 10) Asun vaihto (restyle, saunan asu): kasvot rakennetaan uudelle rungolle ja puhe toimii.
	h.santtu.restyle(Cutscene.sauna_look(Mokki.SANTTU_LOOK))
	h.santtu.restart("Idle", 0.0, 0.0)
	for k in 8:
		await get_tree().process_frame
	var ilm_s2: Node = h.santtu.get_node_or_null("Ilmeet")
	var runko: MeshInstance3D = h.santtu.body_mi
	var avaimia: int = runko.mesh.get_blend_shape_count() if runko != null and runko.mesh != null else 0
	print("PELI restyle santtu (sauna): kasvot %s, sama solmu %s, muotoavaimia %d" % [ilm_s2 != null, ilm_s2 == ilm_s, avaimia])
	if ilm_s2 == null or h.santtu.ilmeet != ilm_s2 or avaimia < 10:
		_vika("kasvot eivät säilyneet asun vaihdossa")
	else:
		kuplat.santtu.text = "Santtu: Kyllä löyly tekee hyvää, kiitos vaan."
		_kamera(h.santtu)
		await _odota(0.25)
		r = await _seuraa(ilm_s2, 0.9, "hymy")
		print("PELI restyle santtu: suu %.2f..%.2f, hymy %.2f" % [r.min, r.max, r.kan])
		if r.max - r.min < 0.12:
			_vika("Santun suu ei liiku asun vaihdon jälkeen")
		ilm_s2.rapsytys = false
		await _kuva("6_sauna_santtu", "Asun vaihdon jälkeen: Santtu saunassa")
		ilm_s2.rapsytys = true
	await _lopeta()

	# 11) Repliikin sävyn tunnistus tekstistä.
	for t: Array in [["Hah hah, hyvä juttu!", "nauru"], ["Hahaa, niin sitä pitää.", "nauru"], ["Auts!", "tuska"],
			["Ei noin kovaa, perkele!", "vihainen"], ["Mitä ihmettä?!", "yllattynyt"], ["Missä sää oot?! ...VAALASSA?!", "yllattynyt"],
			["Voi ei, anteeksi.", "surullinen"], ["Harmi, kauppa meni jo kiinni.", "surullinen"], ["Kiitos paljon!", "hymy"],
			["No terve! Istu hetkeksi.", "hymy"], ["Terve terve, saatana.", "hymy"], ["Vai niin. Enpä tiedä.", "epaluulo"],
			# ei sävyä: tavallinen puhe, kirosana ilman huutoa, sanan osa (hahmo, kohokuvio), anteeksi antaminen, "Ai" = vai niin
			["Halot on liiterissä.", ""], ["Saatanan lattia.", ""], ["Perkele, sää oot vahva! Mää tarjoan.", ""],
			["Se hahmo on kohokuvio hihnassa, hiha repesi.", ""], ["Moderni taide antaa anteeksi.", ""], ["Ai, sinäkö se olit.", ""],
			["Se koskee meitä kaikkia, ja niin sattuu joskus.", ""]]:
		var tn: Array = Ilmeet.tunne(t[0])
		var sai: String = tn[0] if not tn.is_empty() else ""
		if sai != t[1]:
			_vika("sävy '%s': odotettu '%s', tuli '%s'" % [t[0], t[1], sai])

	await _nimetyt()
	_koonti()
	print("PELI valmis ", out, " vikoja ", vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## 12–17) Nimetyt sivuhahmot (kysytty yksitellen, docs/ilmeet.md): kasvot ulkonäön avaimesta, puhuja nimestä,
## keskusteluavaimesta ja kuplan paikasta.
func _nimetyt() -> void:
	# 12) Toinen rivi kauempana (yli kuplan säteen ensimmäisestä): kasvot ja tunnus ulkonäöstä.
	var lookit := {"tero": Looks.TERO, "hevari_tero": Looks.HEVARI_TERO, "sivikki_timo": Looks.SIVIKKI_TIMO, "pekka": Looks.PEKKA,
		"roivainen": Ratsia.COP}
	var i := 0
	for n: String in lookit:
		var kaare := Node3D.new()
		kaare.position = Vector3((i - 2.0) * VALI, 0, -5.0)
		add_child(kaare)
		var c: Node3D = Looks.make(kaare, lookit[n])
		c.restart("Idle", 0.0, 0.0)
		h[n] = c
		kuplat[n] = B.bubble(kaare, Vector3(0, 2.3, 0), Color.WHITE, 0.6)
		var ilm := c.get_node_or_null("Ilmeet")
		print("PELI nimetty %s: kasvot %s, kuka '%s', tyyppi %s" % [n, ilm != null, ilm.kuka if ilm != null else "", c.get("_mpfb_kind")])
		if ilm == null or ilm.kuka != n:
			_vika("%s: kasvot puuttuvat tai tunnus väärä" % n)
			return
		i += 1
	for k in 6:
		await get_tree().process_frame
	await _odota(0.3)

	# 13) Repliikin "Nimi: " ilman muuta vihjettä: sama etunimi kahdella (Tero ja Hevari-Tero) -> listan ensimmäinen;
	#     kun se ei ole ruudulla, toinen. Moniosainen nimi ("Konstaapeli Roivainen") löytyy viimeisestä sanasta.
	Sfx.speak("muu", "Tero: Terve. Valtio vei taas jotain, en tiiä vielä mitä.")
	await _odota(0.15)
	if h.tero.ilmeet.puhe_t <= 0.0:
		_vika("'Tero: ' ei saanut Teroa puhumaan")
	_hiljaa("tero")
	await _lopeta()
	h.tero.get_parent().visible = false
	Sfx.speak("muu", "Tero: Kuuntele tätä kitarasooloa.")
	await _odota(0.15)
	if h.hevari_tero.ilmeet.puhe_t <= 0.0:
		_vika("'Tero: ' ei saanut Hevari-Teroa puhumaan, kun Tero ei ole ruudulla")
	_hiljaa("hevari_tero")
	h.tero.get_parent().visible = true
	await _lopeta()
	Sfx.speak("muu", "Konstaapeli Roivainen: Ajokortti ja rekisteriote, olkaa hyvä.")
	await _odota(0.15)
	if h.roivainen.ilmeet.puhe_t <= 0.0:
		_vika("'Konstaapeli Roivainen: ' ei saanut Roivaista puhumaan")
	_hiljaa("roivainen")
	await _lopeta()

	# 14) Lainattu ääniryhmä: Hevari-Teron kuplalla on Pekan ääniryhmä (villager.gd voice), ja Pekka on itse ruudulla.
	#     Kuplan paikka ratkaisee: Hevari-Tero puhuu, Pekka ei.
	kuplat.hevari_tero.voice = "pekka"
	kuplat.hevari_tero.text = "Hah hah, hyvä juttu! Tää on sitä oikeeta heviä."
	_kamera(h.hevari_tero)
	await _odota(0.2)
	if h.hevari_tero.ilmeet.puhe_t <= 0.0:
		_vika("Hevari-Tero ei puhu omaa kuplaansa (ääniryhmä pekka)")
	_hiljaa("hevari_tero")
	var r: Dictionary = await _seuraa(h.hevari_tero.ilmeet, 0.8, "hymy")
	print("PELI lainattu ääni hevari_tero: suu %.2f..%.2f, hymy %.2f" % [r.min, r.max, r.kan])
	h.hevari_tero.ilmeet.rapsytys = false
	await _kuva("7_kupla_hevari_tero", "Sivuhahmon kupla: Hevari-Tero nauraa")
	h.hevari_tero.ilmeet.rapsytys = true
	kuplat.hevari_tero.voice = ""
	await _lopeta()

	# 15) Keskusteluikkuna ilman hahmoa (sisätilan tiski, tutka): kasvot keskusteluavaimesta (Ilmeet.PUHUJAT).
	var box = DialogueBox.new()
	add_child(box)
	box.puhuja = null
	box.avain = "poliisi"
	box.open("Ratsupoliisi Roivainen", Color(0.55, 0.7, 1.0), "Iltaa. Rutiinitarkastus. Puhaltakaa tähän, olkaa hyvä.", [])
	_kamera(h.roivainen, 12.0, 20.0, 1.5, 0.16)
	await _odota(0.2)
	if h.roivainen.ilmeet.puhe_t <= 0.0:
		_vika("keskusteluavain poliisi ei saanut Roivaista puhumaan")
	_hiljaa("roivainen")
	h.roivainen.ilmeet.rapsytys = false
	await _odota(0.25)
	await _kuva("8_ikkuna_roivainen", "Ikkuna ilman hahmoa: Roivainen")
	h.roivainen.ilmeet.rapsytys = true
	box.close()
	await get_tree().process_frame
	if h.roivainen.ilmeet.puhe_t > 0.0:
		_vika("Roivaisen puhe jatkuu, vaikka ikkuna suljettiin")
	await _lopeta()
	# Ryhmän avain: nimellinen rivi sille, jonka nimi on rivissä; nimettömät rivit vuorotellen.
	box.avain = "kolmio_vaala"
	box.open("Hevari-Tero ja Sivikki-Timo", Color(1.0, 0.55, 0.45), "Timo: Moro! Kuuntele tätä tyhjäkäyntiä.", [])
	await _odota(0.2)
	if h.sivikki_timo.ilmeet.puhe_t <= 0.0:
		_vika("ryhmän rivi 'Timo: ' ei saanut Sivikki-Timoa puhumaan")
	_hiljaa("sivikki_timo")
	box.close()
	await _lopeta()
	box.open("Hevari-Tero ja Sivikki-Timo", Color(1.0, 0.55, 0.45), "Lahjat on hankittu. Mennään jo.", [])
	await _odota(0.2)
	var puhuva := "hevari_tero" if h.hevari_tero.ilmeet.puhe_t > 0.0 else "sivikki_timo"
	if h[puhuva].ilmeet.puhe_t <= 0.0:
		_vika("ryhmän nimetön rivi ei saanut ketään ryhmästä puhumaan")
	_hiljaa(puhuva)
	box.close()
	await _lopeta()
	_vuorot("kolmio_vaala", [h.hevari_tero, h.sivikki_timo])
	var bandi: Array = []
	for id: String in Ilmeet.DINGO:
		var c := Looks.make(self, {"kuka": id, "hair": "Hair_Long", "bulk": -0.4})
		c.position = Vector3(20.0 + bandi.size(), 0.0, 0.0)
		bandi.append(c)
	_vuorot("dingo", bandi)
	for c: Node in bandi:
		c.free()
	# Kerrontarivi ei ole kenenkään puhetta; nimi löytyy myös kerrontarivin jälkeen.
	if Ilmeet.keskustelija("hyvastit", h.sivikki_timo, "Kaksi pahvimukia höyryää laiturin viileässä.") != null:
		_vika("hyvastit: kerrontarivi liikuttaa jonkun suuta")
	if Ilmeet.keskustelija("hyvastit", h.hevari_tero, "Timo avaa laukun ja sulkee sen.\nTimo: \"Voi ei. Reppu.\"") != h.sivikki_timo:
		_vika("hyvastit: toisen rivin nimi ei löydy")
	# Avain, jolla ei ole kasvoja (taksikuski): kukaan ei puhu, ei myöskään pelaaja.
	box.avain = "taksi"
	box.open("Taksikuski", Color(1.0, 0.85, 0.2), "No mihinkäs lähetään? Mittari käy jo.", [])
	await _odota(0.2)
	_hiljaa("")
	box.close()
	box.avain = ""
	await _lopeta()

	# 16) HUD-viesti, jossa nimetty hahmo puhuu; muu viesti ei liikuta ketään.
	Ilmeet.viesti("Roivainen: \"Tällä kertaa selvisit varoituksella.\"")
	await get_tree().process_frame
	if h.roivainen.ilmeet.puhe_t <= 0.0:
		_vika("HUD-viesti 'Roivainen: ' ei saanut Roivaista puhumaan")
	_hiljaa("roivainen")
	await _lopeta()
	Ilmeet.viesti("Rahaa: 5 mk. Kauppa on kiinni.")
	Ilmeet.viesti("Tiskit tehty!")
	await get_tree().process_frame
	_hiljaa("")

	# 17) Nimien haku: moniosaiset ja väliviivalliset nimet.
	for t: Array in [["Alokas Kemppainen", "kemppainen"], ["Kirppis-Aili", "aili"], ["Hilma-mummo", "hilma"], ["Video-Kainuun Kimmo", "kimmo"],
			["Työnjohtaja Pöllänen", "pollanen"], ["Salmisen Sepi", "sepi"], ["Pakoputki-Pete", "pakoputki_pete"], ["Make", "make_amis"],
			["Taksikuski", ""], ["Rahaa", ""], ["Sinä", ""]]:
		var tn: Array = Ilmeet.tunnukset(t[0])
		var sai: String = tn[0] if not tn.is_empty() else ""
		if sai != t[1]:
			_vika("nimi '%s': odotettu '%s', tuli '%s'" % [t[0], t[1], sai])


func _koonti() -> void:
	if kuvat.is_empty():
		return
	var k := 480
	var sar := 3
	var riv := ceili(kuvat.size() / float(sar))
	var img := Image.create(sar * k, riv * k, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.1, 0.1, 0.12))
	for i in kuvat.size():
		var p: Image = kuvat[i][1].duplicate()
		p.convert(Image.FORMAT_RGBA8)
		p.resize(k, k, Image.INTERPOLATE_LANCZOS)
		img.blit_rect(p, Rect2i(0, 0, k, k), Vector2i((i % sar) * k, (i / sar) * k))
	img.save_png(out + "/koonti.png")


## Ryhmäkeskustelun nimettömät rivit: jokainen jäsen saa rivejä, eikä kukaan muu; sama rivi kuuluu aina samalle.
func _vuorot(avain: String, jasenet: Array) -> void:
	var saanut := {}
	for i in 24:
		var rivi := "Tämä on ryhmän rivi numero %d." % i
		var c: Node = Ilmeet.keskustelija(avain, null, rivi)
		if not c in jasenet or Ilmeet.keskustelija(avain, null, rivi) != c:
			_vika("%s: rivi '%s' meni väärälle hahmolle" % [avain, rivi])
			return
		saanut[c] = true
	print("PELI vuorot %s: %d / %d jäsentä puhui" % [avain, saanut.size(), jasenet.size()])
	if saanut.size() < jasenet.size():
		_vika("%s: vain %d jäsentä %d:sta puhuu" % [avain, saanut.size(), jasenet.size()])
