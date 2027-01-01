extends Node3D
## Puhekuplien vuorottelu (bubble.gd): kolme lähekkäistä hahmoa sanoo repliikkinsä yhtä aikaa. Lähekkäin (alle
## VUORO_R) saa näkyä vain yksi kupla kerrallaan (TESTI VIKA, jos kaksi), ja jokainen repliikki näytetään vuorollaan.
## Reunassa puhuvan kupla mahtuu ruudulle. Kaukana oleva neljäs hahmo puhuu samaan aikaan (saa näkyä yhtä aikaa). Puhujan tyhjennys poistaa kuplan heti.
## Kuvat _kupla_<n>. Ajo: tools/testit/aja.sh tscn tools/testit/kuplat.tscn

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Bubble := preload("res://scripts/bubble.gd")

var out := "user://kuplat"
var cam: Camera3D
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA kuplat: " + t)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(30, 0.1, 30)), Vector3(0, -0.05, 0), Color(0.4, 0.5, 0.35))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(1.5, 2.2, 7.5), Vector3(1.5, 1.6, 0))
	_run.call_deferred()


## Väistön laskenta (V-751): kupla ei osu yhteenkään esteeseen eikä karkaa ruudulta.
func _vaisto_testi() -> void:
	var ruutu := Rect2(0, 0, 1280, 720)
	var viesti := Rect2(200, 140, 900, 200)  # iso viesti ylhäällä
	var vihje := Rect2(500, 545, 300, 45)
	var kello := Rect2(20, 10, 210, 80)
	var taulu := Rect2(1036, 16, 226, 95)  # golfin tulokset oikeassa yläkulmassa
	for t: Array in [["viesti ja vihje", Rect2(350, 250, 300, 150), [viesti, vihje]], ["kello", Rect2(60, 30, 240, 90), [kello]],
			["tulostaulu", Rect2(1000, 40, 260, 80), [taulu]], ["vihje", Rect2(520, 500, 260, 70), [vihje]], ["vapaa", Rect2(600, 400, 200, 60), [kello, vihje]]]:
		var esteet: Array[Rect2] = []
		esteet.assign(t[2])
		var r: Rect2 = t[1]
		var osui := esteet.any(func(h: Rect2) -> bool: return r.intersects(h))
		var q := Rect2(r.position + (Bubble.vaisto(r, esteet, ruutu) if osui else Vector2.ZERO), r.size)
		if not ruutu.encloses(q) or esteet.any(func(h: Rect2) -> bool: return q.intersects(h)):
			_vika("väistö %s: kupla %s" % [t[0], q])
		else:
			print("KUPLAT väistö %s: siirto %s" % [t[0], q.position - r.position])


func _shot(name: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out + "/" + name + ".png")
	print("KUPLAT kuva " + out + "/" + name + ".png")


func _run() -> void:
	var looks := [Looks.PEKKA, Looks.ARTO, Looks.SINIKKA, Looks.TAXI_DRIVER]
	var xs := [0.0, 1.1, 2.2, 14.0]  # kolme lähekkäin, neljäs kaukana
	var kuplat: Array = []
	for i in 4:
		var c := Looks.make(self, looks[i])
		c.position = Vector3(xs[i], 0, 0)
		c.play("Idle", 0.0)
		kuplat.append(B.bubble(c, Vector3(0, 2.1, 0)))
	for i in 10:
		await get_tree().process_frame
	var lines := ["Perkele, kuka vei mun kahvit?", "Hmm-hmm, mää vaan hyräilen tässä.", "Hihii! Mää en ainakaan!",
		"Taksi odottaa kulmalla."]
	for i in 4:
		kuplat[i].text = lines[i]
	var nahty := [false, false, false, false]
	var t0 := Time.get_ticks_msec()
	var kuva := 0
	var next_shot := 0.0
	while Time.get_ticks_msec() - t0 < 16000:
		await get_tree().process_frame
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		var naky: Array = []
		for i in 4:
			if kuplat[i].text != "":
				naky.append(i)
				nahty[i] = true
		var lahi := naky.filter(func(i: int) -> bool: return i < 3)
		if lahi.size() > 1:
			_vika("lähekkäin näkyy %d kuplaa yhtä aikaa (%.1f s): %s" % [lahi.size(), t, lahi])
			break
		if t >= next_shot and kuva < 4:
			await _shot("kupla_%d" % kuva)
			kuva += 1
			next_shot += 3.5
	for i in 4:
		if not nahty[i]:
			_vika("repliikki %d ei näkynyt koskaan" % i)
	print("KUPLAT kaikki näkyivät: %s" % [nahty])
	# Kaukainen kupla saa näkyä samaan aikaan: asetetaan uudet repliikit ja katsotaan heti.
	kuplat[0].text = "Vielä yks juttu."
	kuplat[3].text = "Mittari raksuttaa."
	for i in 3:
		await get_tree().process_frame
	if kuplat[0].text == "" or kuplat[3].text == "":
		_vika("kaukaiset kuplat eivät näkyneet yhtä aikaa")
	# Puhujan tyhjennys poistaa kuplan heti (ei vuoroaan odottanut).
	kuplat[0].text = ""
	for i in 2:
		await get_tree().process_frame
	if kuplat[0].text != "":
		_vika("tyhjennys ei poistanut kuplaa")
	# Reunat (V-756): puhuja kuvan vasemmassa ja oikeassa laidassa, kuplan on mahduttava kokonaan ruudulle.
	var vp := get_viewport().get_visible_rect()
	for px: float in [0.03, 0.97]:
		var kohta := cam.project_position(Vector2(vp.size.x * px, vp.size.y * 0.4), 7.0)
		var k := B.bubble(self, kohta, Color.WHITE)
		k.text = "Pitää paikkansa. Tämä on pitkä repliikki reunassa."
		for i in 3:  # vuorottelu ottaa tekstin jonoon vasta seuraavassa ruudussa
			await get_tree().process_frame
		var odotus := 0.0
		while k.text == "" and odotus < 8.0:  # edellinen kupla saa pitää vuoronsa loppuun
			await get_tree().process_frame
			odotus += get_process_delta_time()
		if k.text == "":
			_vika("reunan kupla ei tullut näkyviin (%.2f)" % px)
		for i in 4:
			await get_tree().process_frame
		var r: Rect2 = k._alue(cam, ceilf(k.text.length() / 17.0))
		print("KUPLAT reuna %.2f: x %.0f..%.0f / %.0f" % [px, r.position.x, r.end.x, vp.size.x])
		if r.position.x < 0.0 or r.end.x > vp.size.x:
			_vika("kupla leikkautuu reunaan (%.2f)" % px)
		await _shot("reuna_%d" % roundi(px * 100.0))
		k.queue_free()
	_vaisto_testi()
	# Kupla toimintovihjeen kohdalla oikeassa ruudussa: siirtyy vihjeen viereen tai päälle.
	var vihje := Rect2(vp.size.x * 0.4, vp.size.y * 0.72, vp.size.x * 0.2, 44.0)
	Bubble.hud_rects = [vihje]
	var v := B.bubble(self, cam.project_position(Vector2(vp.size.x * 0.5, vp.size.y * 0.8), 7.0), Color.WHITE)
	v.text = "Etsimeen kannattaa saada karhu keskelle."
	var odotti := 0.0
	while v.text == "" and odotti < 8.0:
		await get_tree().process_frame
		odotti += get_process_delta_time()
	for i in 5:
		await get_tree().process_frame
	var va: Rect2 = v._alue(cam, ceilf(v.text.length() / 17.0))
	print("KUPLAT vihje %s, kupla %s" % [vihje, va])
	if v.text == "" or va.intersects(vihje):
		_vika("kupla jäi toimintovihjeen päälle")
	v.queue_free()
	# Leveä ruutuviesti puhujan pään päällä (V-334): kupla menee hahmon viereen, ei vartalon päälle eikä jalkojen alle.
	var paa := cam.unproject_position(Vector3(0, 2.1, 0))
	Bubble.hud_rects = [Rect2(30.0, 20.0, vp.size.x - 60.0, paa.y)]
	kuplat[0].text = "Halot on kuistin päässä, hae sieltä."
	odotti = 0.0
	while kuplat[0].text == "" and odotti < 8.0:
		await get_tree().process_frame
		odotti += get_process_delta_time()
	for i in 5:
		await get_tree().process_frame
	var ka: Rect2 = kuplat[0]._alue(cam, ceilf(kuplat[0].text.length() / 17.0))
	var olka := absf(cam.unproject_position(Vector3(0.25, 1.4, 0)).x - paa.x)
	var lantio := cam.unproject_position(Vector3(0, 0.9, 0)).y
	print("KUPLAT leveä viesti: kupla %s, puhuja x %.0f, lantio y %.0f" % [ka, paa.x, lantio])
	if kuplat[0].text == "" or ka.intersects(Bubble.hud_rects[0]) or (ka.position.x < paa.x + olka and ka.end.x > paa.x - olka) or ka.position.y > lantio:
		_vika("leveän viestin alta siirtynyt kupla ei ole puhujan vieressä")
	await _shot("levea_viesti")
	Bubble.hud_rects = []
	print("KUPLAT valmis, %d vikaa" % vikoja)
	get_tree().quit()
