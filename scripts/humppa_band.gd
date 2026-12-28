extends Node3D
## Humppabändi esiintymislavalla soittamassa: laulaja mikkitelineellä, harmonikka, kitara, basso ja rummut
## (juhannuksena lisäksi trumpetti, saksofoni ja kaksi taustalaulajaa). Soittimet on mallinnettu (palkeet, koskettimet,
## kielet, kalvot, symbaalit), ja kädet ovat soittimilla IK:lla tahdin mukaan: harmonikan palkeet aukeavat ja
## sulkeutuvat, kitaristi näppäilee iskujen välissä, rumpali lyö bassorumpua iskulla ja virveliä välissä, symbaalit
## heilahtavat. Päät nyökkäävät tahdissa.
## Paikallinen kehys: yleisö -Z:n suunnassa (hahmojen oletuskatse), lavan takaseinä +Z. Lavan pinta y = 0.
## Käyttö: vaala.gd (lava ulkoa, ikkunoista näkyy) ja lava_game.gd (tanssit). bpm ja playing ohjaavat soittoa.
## Ohjelmisto: vanhat iskelmät ja lavamusiikki äänitteinä (iskelmat.gd); jos tiedostoja ei ole, syntetisoitu humppa
## (humppa_synth.gd). Äänitteen loputtua bändi soittaa seuraavan.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Synth := preload("res://scripts/humppa_synth.gd")
const Iskelmat := preload("res://scripts/iskelmat.gd")
const Soittimet := preload("res://scripts/soittimet.gd")
const Keikka := preload("res://scripts/keikkakamat.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")

signal song_started(song: Dictionary, stream: AudioStream)

var bpm := 128.0
var playing := true
var juhannus := false
var band_name := "OULUJÄRVEN HUMPPAVEIKOT"
## Kamera kauempana kuin tämä: hahmot eivät päivity (animaatio ja IK maksavat).
var active_range := 110.0

var _t := 0.0
var _members: Array = []  # {ch, role, nodes...}
var _cymbals: Array = []  # [solmu, heilahdus]
var _built := false
## Kappale soi lavalta 3D-äänenä (kuuluu ulos pihalle); lava_game.gd soittaa saman kappaleen musiikkina ja
## hiljentää tämän.
var speaker := true
var current_song := {}
var _player: AudioStreamPlayer3D
var _pending := {}
var _tehtava := -1  # renderöinnin tunnus säievarannossa (-1 = ei käynnissä)
var _tila := {}  # sen keskeytyslippu
var _song_left := -1.0  # äänitteen jäljellä oleva aika (s); -1 = syntetisoitu silmukka


## Bändin ohjelmisto (toivelista): iskelmäaänitteet ja Saapasjalkojen lavabiisit, tai syntetisoitu humppa, jos
## tiedostoja ei ole.
static func repertoire() -> Array:
	var songs := Iskelmat.tunnari() + Iskelmat.available() + Iskelmat.saapasjalat(true)
	return songs if not songs.is_empty() else Synth.SONGS


## Kappaleen tunniste (Sfx.music_play vaihtaa soittimen sisällön, kun tunniste vaihtuu).
static func song_id(song: Dictionary) -> String:
	return song.path if song.has("path") else Synth.song_key(song)


## Seuraava kappale ohjelmistosta: jokin muu kuin juuri soinut.
func next_song() -> Dictionary:
	var songs := repertoire().filter(func(sg: Dictionary) -> bool: return sg.title != current_song.get("title", ""))
	return songs.pick_random() if not songs.is_empty() else repertoire()[0]


## Toivekappale (repertoire): äänite tai valmis syntetisoitu kappale alkaa heti, muuten se renderöidään
## taustasäikeessä.
func request(song: Dictionary) -> void:
	if song.has("path"):
		_pending = {}
		_start(song, Iskelmat.stream(song.path))
		return
	var wav := Synth.cached(song)
	if wav != null:
		_start(song, wav)
		return
	if not _pending.is_empty():
		_pending = song  # säie on jo käynnissä: uusin toive voittaa
		return
	_pending = song
	var tila := {"seis": false}
	_tila = tila
	_tehtava = WorkerThreadPool.add_task(func() -> void:
		var pcm := Synth.render_bytes(song, tila)
		_rendered.call_deferred(song, pcm))


## Pelistä poistuttaessa kesken oleva renderöinti keskeytetään ja odotetaan loppuun: muuten Godot jää lopetuksessa
## odottamaan säievarantoa eikä prosessi pääty.
func _exit_tree() -> void:
	if _tehtava >= 0:
		_tila.seis = true
		WorkerThreadPool.wait_for_task_completion(_tehtava)
		_tehtava = -1


func _rendered(song: Dictionary, pcm: PackedByteArray) -> void:
	if _tehtava >= 0:
		WorkerThreadPool.wait_for_task_completion(_tehtava)
		_tehtava = -1
	if pcm.is_empty():  # keskeytetty
		_pending = {}
		return
	var wav := Synth.store(song, pcm)
	var want := _pending
	_pending = {}
	if not is_inside_tree():
		return
	if Synth.song_key(want) != Synth.song_key(song):
		request(want)
		return
	_start(song, wav)


func _start(song: Dictionary, wav: AudioStream) -> void:
	current_song = song
	bpm = float(song.bpm)
	_t = 0.0
	playing = true
	if _player == null:
		_player = AudioStreamPlayer3D.new()
		_player.bus = "Music"
		_player.unit_size = 8.0
		_player.max_distance = 160.0
		_player.position = Vector3(0, 2.0, -2.0)
		add_child(_player)
	_player.stream = wav
	_player.volume_db = -4.0
	_song_left = wav.get_length() if song.has("path") else -1.0
	if speaker:
		_player.play()
	else:
		_player.stop()
	song_started.emit(song, wav)


func set_speaker(on: bool) -> void:
	speaker = on
	if _player == null:
		return
	if on and not _player.playing and playing:
		_player.play()
	elif not on:
		_player.stop()


func stop_playing() -> void:
	playing = false
	if _player != null:
		_player.stop()


func build() -> void:
	for ch in get_children():
		if ch != _player:
			ch.queue_free()
	_members.clear()
	_cymbals.clear()
	var red := Color(0.72, 0.08, 0.1) if not juhannus else Color(0.95, 0.95, 0.92)
	var vest := {"shirt": Color(0.95, 0.95, 0.93), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.08, 0.08, 0.08), "shoe": "nauhakenka",
		"stripes": false, "height": 1.8, "belly": 0.45}
	var hairs := ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_SimpleParted", "Hair_Buzzed"]
	var hair_cols := [Color(0.3, 0.2, 0.12), Color(0.55, 0.55, 0.55), Color(0.2, 0.15, 0.1), Color(0.7, 0.6, 0.4), Color(0.15, 0.12, 0.1)]
	var look := func(k: int) -> Dictionary:
		var l := vest.duplicate()
		l.shirt = red
		l.hair = hairs[k % hairs.size()]
		l.hair_color = hair_cols[k % hair_cols.size()]
		l.beard = k == 2
		l.belly = [0.5, 0.7, 0.3, 0.6, 0.4][k % 5]
		return l
	_add_singer(Vector3(0, 0, -1.7), look.call(0))
	_add_accordion(Vector3(-2.3, 0, -0.9), look.call(1))
	_add_guitar(Vector3(2.3, 0, -0.9), look.call(2), false)
	_add_guitar(Vector3(3.9, 0, 0.5), look.call(3), true)
	_add_drums(Vector3(0, 0, 1.3), look.call(4))
	if juhannus:
		_add_horn(Vector3(-4.0, 0, 0.2), look.call(5), false)
		_add_horn(Vector3(-5.3, 0, -0.7), look.call(6), true)
		for k in 2:
			var bv := Looks.make(self, {"model": "female", "shirt": Color(0.85, 0.1, 0.35), "pants": Color(0.85, 0.1, 0.35),
				"hair": "Hair_Long", "hair_color": [Color(0.9, 0.75, 0.4), Color(0.35, 0.2, 0.1)][k], "height": 1.68, "shoe": "sandaali"})
			bv.position = Vector3(5.2 + k * 0.9, 0, -1.2 + k * 0.4)
			bv.play("Dance", 0.0, 0.55)
			_members.append({"ch": bv, "role": "taustat"})
	_build_lights()
	_built = true


# --- Soittajat --------------------------------------------------------------------------------------------------

func _chest(ch: Node3D) -> Vector3:
	return ch.bone_position("spine_03")


func _add_singer(at: Vector3, look: Dictionary) -> void:
	var ch := Looks.make(self, look)
	ch.position = at
	ch.play("Idle", 0.0)
	# Mikkiteline (keikkakamat.gd): mikki osoittaa laulajan suuhun, käsi tarttuu telineeseen mikin alta.
	var h: float = ch.bone_position("Head").y - 0.10
	var stand: Node3D = Keikka.mikki(h)
	stand.position = at + Vector3(0.0, 0, -0.30)
	add_child(stand)
	_members.append({"ch": ch, "role": "laulu", "mic": stand.position + Vector3(0, h - 0.13, 0)})


## Vartalon etupinta (z, etu -Z) korkeusvälillä y0–y1 hahmon avaruudessa: soitin asetetaan sen eteen. Ilman näyttöä arvio.
func _etupinta(ch: Node3D, y0: float, y1: float) -> float:
	var z := INF
	for q: Vector3 in Pose.limb_points(ch, ch, ["pelvis", "spine_01", "spine_02", "spine_03"], 1, null, null, true):
		if q.y > y0 and q.y < y1:
			z = minf(z, q.z)
	return z if z < INF else -0.20


func _add_accordion(at: Vector3, look: Dictionary) -> void:
	var ch := Looks.make(self, look)
	ch.position = at
	ch.play("Idle", 0.0)
	var chest := _chest(ch)
	var y := chest.y - 0.12
	var acc: Node3D = Soittimet.haitari()
	acc.position = at + Vector3(0, y, _etupinta(ch, y - 0.21, y + 0.21) - 0.112)
	add_child(acc)
	for s: float in [-1.0, 1.0]:  # olkahihnat
		Soittimet.hihna(ch, acc, Vector3(0.145 + s * 0.055 if s > 0.0 else 0.09, 0.20, 0.098), Vector3(0.145 + s * 0.055 if s > 0.0 else 0.09, -0.20, 0.098), "upperarm_r" if s > 0.0 else "upperarm_l", 0.62)
	_members.append({"ch": ch, "role": "harmonikka", "acc": acc, "bel": acc.get_node("palje"), "bass": acc.get_node("basso")})


## Sähkökitara tai -basso (soittimet.gd) olkahihnassa vatsan edessä: kaula soittajan vasemmalle (-X) ylös, kielet yleisöön (-Z).
func _add_guitar(at: Vector3, look: Dictionary, is_bass: bool) -> void:
	var ch := Looks.make(self, look)
	ch.position = at
	ch.play("Idle", 0.0)
	var chest := _chest(ch)
	var y := chest.y - 0.36
	var g := Node3D.new()
	g.position = at + Vector3(0.06, y, _etupinta(ch, y - 0.17, y + 0.17) - 0.030)
	g.rotation.z = -0.42
	add_child(g)
	var s: Node3D = Soittimet.sahkokitara(0 if is_bass else 1, Color(0.06, 0.06, 0.07) if is_bass else Color(0.66, 0.24, 0.05), is_bass, Color(0.93, 0.91, 0.85) if is_bass else Color(0.10, 0.08, 0.07))
	Keikka.tiivista(s)
	s.basis = Basis(Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1))
	g.add_child(s)
	Soittimet.hihna(ch, g)
	_members.append({"ch": ch, "role": "basso" if is_bass else "kitara", "g": g, "neck_x": -0.52 if is_bass else -0.41})


func _add_drums(at: Vector3, look: Dictionary) -> void:
	var kit := Node3D.new()
	kit.position = at
	add_child(kit)
	var snare := Vector3(-0.27, 0.62, -0.28)
	var hh := Vector3(-0.55, 0.9, -0.22)
	var ride_at := Vector3(0.62, 1.08, -0.48)
	var crash_at := Vector3(-0.42, 1.28, -0.66)
	kit.add_child(Soittimet.rumpusetti({"kick": Vector3(0, 0.3, -0.62), "virveli": snare, "tomi": Vector3(0.14, 0.78, -0.55), "lattiatomi": Vector3(0.46, 0.5, -0.12),
		"hihat": hh, "lautaset": [ride_at, crash_at], "jakkara": Vector3(0, 0.48, 0.18)}))
	var name_l := B.label(kit, band_name.replace(" ", "\n"), Vector3(0, 0.3, -0.823), 26, Color(0.7, 0.05, 0.08))  # painettu etukalvoon
	name_l.rotation.y = PI
	name_l.pixel_size = 0.0022
	# Lautaset (heiluvat lyötäessä): hi-hatin pari, ride ja crash.
	for c: Array in [[hh, 0.18, 0.0], [ride_at, 0.25, 0.10], [crash_at, 0.21, 0.22]]:
		var l := Node3D.new()
		l.position = c[0]
		kit.add_child(l)
		var v: Node3D = Soittimet.lautanen(c[1])
		v.rotation.x = c[2]
		l.add_child(v)
		_cymbals.append([l, 0.0])
	var ala: Node3D = Soittimet.lautanen(0.18)  # hi-hatin alalautanen ylösalaisin
	ala.position = hh + Vector3(0, -0.004, 0)
	ala.scale = Vector3(1, -1, 1)
	kit.add_child(ala)
	var ch := Looks.make(kit, look)
	ch.position = Vector3(0, 0.04, 0.12)
	ch.play("Sitting_Idle", 0.0)
	var sticks: Array = []
	for k in 2:
		var st := Node3D.new()
		kit.add_child(st)
		B.mesh(st, B.cyl(0.008, 0.006, 0.4, 6), Vector3(0, 0, -0.2), Color(0.85, 0.72, 0.5), Vector3(90, 0, 0))
		sticks.append(st)
	_members.append({"ch": ch, "role": "rummut", "kit": kit, "snare": snare + Vector3(0, 0.08, 0), "hh": hh + Vector3(0, 0.04, 0),
		"sticks": sticks})


## Trumpetti tai saksofoni (soittimet.gd), suukappale huulilla.
func _add_horn(at: Vector3, look: Dictionary, sax: bool) -> void:
	var ch := Looks.make(self, look)
	ch.position = at
	ch.play("Idle", 0.0)
	var mouth := Vector3(0, 1.585, -0.13) * float(look.get("height", 1.78)) / 1.78  # huulet (sama kohta kuin soittokunta_game.gd)
	var horn: Node3D = Soittimet.saksofoni() if sax else Soittimet.trumpetti()
	horn.position = at + mouth
	add_child(horn)
	if sax:
		_members.append({"ch": ch, "role": "saksofoni", "horn": horn, "grip_r": Soittimet.SAKSOFONI_OIKEA, "grip_l": Soittimet.SAKSOFONI_VASEN})
	else:
		_members.append({"ch": ch, "role": "trumpetti", "horn": horn, "grip_r": Soittimet.TRUMPETTI_OIKEA + Vector3(0.03, 0.0, 0.05), "grip_l": Soittimet.TRUMPETTI_VASEN})


func _build_lights() -> void:
	for k in 2:
		var sp := SpotLight3D.new()
		sp.position = Vector3(-3.5 + k * 7.0, 4.2, -4.5)
		sp.light_color = [Color(1.0, 0.75, 0.45), Color(0.85, 0.6, 1.0)][k]
		sp.light_energy = 6.0
		sp.spot_range = 12.0
		sp.spot_angle = 38.0
		add_child(sp)
		sp.look_at(to_global(Vector3(-1.5 + k * 3.0, 1.0, 0.0)), Vector3.UP)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 3.0, -2.5)
	fill.light_color = Color(1.0, 0.85, 0.65)
	fill.light_energy = 1.4
	fill.omni_range = 9.0
	add_child(fill)


# --- Soitto --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _built:
		return
	if playing and _song_left > 0.0:
		_song_left -= delta
		if _song_left <= 0.0:
			request(next_song())  # äänite loppui: bändi soittaa seuraavan (myös kun lavapeli soittaa samaa sisällä)
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and cam.global_position.distance_to(global_position) < active_range and is_visible_in_tree()
	for m in _members:
		(m.ch as Node).process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	if not near:
		return
	if playing:
		_t += delta
	var beat := 60.0 / bpm
	var ph := fmod(_t, beat) / beat  # 0 = isku
	var half := fmod(_t + beat * 0.5, beat) / beat  # 0 = iskujen välissä (humpan "pa")
	var bar := int(_t / beat)
	var go := 1.0 if playing else 0.0
	for c in _cymbals:
		var n: Node3D = c[0]
		c[1] = maxf(c[1] - delta * 3.0, 0.0)
		n.rotation.x = sin(_t * 18.0) * 0.12 * c[1]
	for m in _members:
		var ch: Node3D = m.ch
		var inv := ch.transform.affine_inverse()
		ch.set_override("neck_01", Vector3.RIGHT, -0.09 * go * (1.0 - ph) * (1.0 - ph))  # nyökkäys iskulla
		match m.role:
			"laulu":
				var mic: Vector3 = m.mic
				Ote.tartu(ch, "_r", 0.0085, inv * mic, inv.basis * Vector3.UP, inv.basis * Vector3(-0.75, 0, -0.65).normalized(), inv.basis * Vector3(-0.55, 0.3, -0.78).normalized(), inv * (mic + Vector3(0.4, -0.5, 0.3)))
				ch.set_override("spine_01", Vector3.FORWARD, sin(_t * PI / beat * 0.5) * 0.05 * go)
				ch.play("Idle_Talking" if playing and bar % 8 < 6 else "Idle", 0.4)
			"harmonikka":
				# Palkeet: neljä iskua auki, neljä kiinni.
				var cyc := fmod(_t / (beat * 8.0), 1.0)
				var open := 0.75 + 0.5 * (cyc * 2.0 if cyc < 0.5 else 2.0 - cyc * 2.0) if playing else 0.75
				var bel: Node3D = m.bel
				bel.scale.x = open
				(m.bass as Node3D).position.x = 0.145 - 0.306 * open - 0.05
				var acc: Node3D = m.acc
				# Oikea käsi koskettimilla: ranne reunan ulkopuolella, kämmen koskettimia (+Z) ja sormet paljetta kohti. Vasen on
				# käsihihnan ja nappitaulun välissä.
				var rh := acc.position + Vector3(0.435, -0.03 - 0.06 * sin(_t * 9.0) * go * 0.3, -0.082)
				var lh := acc.position + Vector3((m.bass as Node3D).position.x - 0.085, -0.03, 0.10)
				ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", inv * rh, inv * (rh + Vector3(0.45, -0.3, 0.35)))
				ch.set_ik_orient("arm_r", Pose.palm_on(inv.basis * Vector3(-0.96, -0.12, 0.10), inv.basis * Vector3(0.1, 0, 1), false), 1.0)
				ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", inv * lh, inv * (lh + Vector3(-0.45, -0.3, 0.35)))
			"kitara", "basso":
				var g: Node3D = m.g
				var strum := (0.05 * cos(half * TAU) if m.role == "kitara" else 0.02 * cos(ph * TAU)) * go
				var k := inv * g.transform
				var p := k * Vector3(float(m.neck_x) + (0.06 if (bar / 2) % 2 == 1 else 0.0) * go, 0.0, -0.022)
				Ote.tartu(ch, "_l", 0.024, p, (k.basis * Vector3(-1, 0, 0)).normalized(), Vector3(0, 0.92, 0.38).normalized(), Vector3(0, 0.38, -0.92).normalized(), p + Vector3(-0.05, -0.4, 0.25))
				ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k * Vector3(0.11, 0.06 + strum, -0.075), k * Vector3(0.42, 0.1, 0.22))
			"rummut":
				var kit: Node3D = m.kit
				var lift_r := 0.13 * absf(sin(PI * fmod(_t * 2.0, beat) / beat)) * go
				var lift_l := 0.16 * absf(sin(PI * half)) * go
				var hh: Vector3 = m.hh
				var sn: Vector3 = m.snare
				var rt := hh + Vector3(0.1, 0.1 + lift_r, 0.24)
				var lt := sn + Vector3(0.0, 0.1 + lift_l, 0.26)
				var kinv := ch.transform.affine_inverse()  # rumpali on rumpusetin lapsi: kohteet setin kehyksessä
				# Ristikkäin: oikea käsi hi-hatilla vasemmalla, vasen virvelillä.
				ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kinv * rt, kinv * (rt + Vector3(0.45, -0.3, 0.3)))
				ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", kinv * lt, kinv * (lt + Vector3(-0.45, -0.3, 0.25)))
				var sticks: Array = m.sticks
				for k in 2:
					var st: Node3D = sticks[k]
					var hand: Vector3 = kit.to_local(ch.to_global(ch.bone_position("hand_r" if k == 0 else "hand_l")))
					var tip: Vector3 = (hh if k == 0 else sn) + Vector3(0, 0.02 + (lift_r if k == 0 else lift_l) * 0.6, 0)
					st.position = hand
					if hand.distance_to(tip) > 0.01:
						st.look_at(kit.to_global(tip), Vector3.UP)
				if playing and ph < delta / beat * 1.5:
					for c in _cymbals:
						if randf() < 0.35:
							c[1] = 1.0
			"trumpetti", "saksofoni":
				var horn: Node3D = m.horn
				var rh := horn.position + (m.grip_r as Vector3)
				var lh := horn.position + (m.grip_l as Vector3)
				ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", inv * rh, inv * (rh + Vector3(0.4, -0.4, 0.2)))
				if m.role == "trumpetti":  # vasen käsi mäntien pesien ympärillä
					Ote.tartu(ch, "_l", 0.021, inv * lh, inv.basis * Vector3.UP, inv.basis * Vector3(1, 0, 0), inv.basis * Vector3(0.5, 0.15, -0.85).normalized(), inv * (lh + Vector3(-0.4, -0.4, 0.2)))
				else:
					ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", inv * lh, inv * (lh + Vector3(-0.4, -0.4, 0.2)))
