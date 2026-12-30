extends Node
## Walkman ja puhelin kuuluvat ajaessa: mix tape soi pihalla, Kaisuan traktorissa, mopolla ja jalan Vaalassa, ja biisi on
## moottorin ääntä kovempi. Mittaa ääniväylien tehollisarvon oikeassa pelissä. Ajo: aja.sh scene traktori_musiikki (Kaisuan tila)
## ja aja.sh scene vaala_musiikki (matka, jalan ja kaupassa). Rivit TM.

const YLI_DB := 3.0  # biisi vähintään näin paljon moottoria kovempi
const NAUHA := ["ihan_normipaivaa", "kauppa_auto", "klonkku"]

var main
var vaala := false  # main.gd: kumpi osa
var vikoja := 0
var _kaappari := {}


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TM OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(a: String) -> void:
	Input.action_press(a)
	await _f(2)
	Input.action_release(a)
	await _f(3)


## Väylien teho (RMS, dB) s sekunnin ajalta. Teho lasketaan soittimen väylästä ennen master-väylää.
func _mittaa(s: float) -> Dictionary:
	for b: String in _kaappari:
		(_kaappari[b] as AudioEffectCapture).clear_buffer()
	var summa := {}
	var n := {}
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await get_tree().process_frame
		for b: String in _kaappari:
			var k: AudioEffectCapture = _kaappari[b]
			for v in k.get_buffer(k.get_frames_available()):
				summa[b] = summa.get(b, 0.0) + (v.x * v.x + v.y * v.y) * 0.5
				n[b] = n.get(b, 0) + 1
	var out := {}
	for b: String in _kaappari:
		var bi := AudioServer.get_bus_index(b)
		out[b] = linear_to_db(maxf(sqrt(summa.get(b, 0.0) / maxf(1.0, n.get(b, 0))), 0.00001)) + AudioServer.get_bus_volume_db(bi)
	return out


func _soi(soitin: Node) -> bool:
	return soitin.on and soitin._player.playing and not soitin._player.stream_paused


func _kohta(nimi: String, soitin: Node, moottori: bool) -> void:
	var m: Dictionary = await _mittaa(2.5)
	var pelin: AudioStreamPlayer = Sfx._music
	print("TM %s: %s, pelin musiikki soi %s, tauko %s" % [nimi, m, pelin != null and pelin.playing, soitin._player.stream_paused])
	_ok(_soi(soitin), "%s: soitin käy (%s)" % [nimi, soitin.title])
	_ok(m.Music > -45.0, "%s: biisi kuuluu (%.1f dB)" % [nimi, m.Music])
	if moottori:
		_ok(m.Music > m.SFX + YLI_DB, "%s: biisi moottorin yli (biisi %.1f dB, muut äänet %.1f dB)" % [nimi, m.Music, m.SFX])


func run() -> void:
	for b: String in ["Music", "SFX", "Ambience"]:
		var c := AudioEffectCapture.new()
		c.buffer_length = 1.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), c)
		_kaappari[b] = c
	var hp: Node = main.headphones
	for t: String in NAUHA:
		hp.aanita("res://assets/music/kasetit/%s.mp3" % t)
	_ok(hp.mix.size() == NAUHA.size(), "nauhalla %d biisiä" % hp.mix.size())
	hp.aseta_mix(hp.mix.duplicate(), 0)  # kuin tallennuksesta: nauha soittimessa, ei soi
	main.phone.found = true
	if vaala:
		await _vaalassa(hp)
	else:
		await _tilalla(hp)
	print("TM valmis, vikoja %d" % vikoja)


func _tilalla(hp: Node) -> void:
	main.mokki.ensure_built()
	for i in 3000:
		if main.mokki.kaisua != null and main.mokki.kaisua.built:
			break
		await get_tree().process_frame
	var k: Node3D = main.mokki.kaisua
	k.tila.talked = true
	for laite: String in ["headphones", "phone"]:
		var soitin: Node = hp if laite == "headphones" else main.phone
		var nimi := "mix tape" if laite == "headphones" else "puhelin"
		main.walker_out.global_position = k.traktori.to_global(Vector3(-1.3, 0.3, 0.3))
		await _f(20)
		await _tap(laite)
		await _kohta(nimi + ", tilalla jalan", soitin, false)
		await _tap("mount")
		await _f(20)
		_ok(main.player == k.traktori, "%s: traktorin ratissa" % nimi)
		await _kohta(nimi + ", traktori tyhjäkäynnillä", soitin, true)
		Input.action_press("forward")
		await _f(60)
		await _kohta(nimi + ", traktorilla ajossa", soitin, true)
		Input.action_release("forward")
		await _f(90)
		await _tap("mount")
		await _f(20)


func _vaalassa(hp: Node) -> void:
	await _tap("headphones")
	await _kohta("mix tape, mökin pihalla", hp, false)
	main._start_mopo(false)
	for i in 1200:
		if main._in_vaala and not main.cutscene.busy and main.state == "ulkona":
			break
		await get_tree().process_frame
	await _f(30)
	await _kohta("mix tape, mopolla Vaalan matkalla", hp, true)
	Input.action_press("forward")
	await _f(40)
	await _kohta("mix tape, mopolla vauhdissa", hp, true)
	Input.action_release("forward")
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	main.mopo_trip.mopo.speed = 0.0
	await _f(20)
	main.mopo_trip.stop()
	main._on_mopo_arrived()
	await _f(20)
	print("TM tila %s, kävelijä %s" % [main.state, main._active_walker()])
	await _kohta("mix tape, jalan Vaalassa", hp, false)
	await _tap("headphones")
	_ok(not hp.on, "mix tape, Vaalassa: H pysäyttää")
	await _tap("headphones")
	await _kohta("mix tape, Vaalassa uudelleen päälle", hp, false)
	await _tap("next_song")
	await _kohta("mix tape, Vaalassa seuraava biisi", hp, false)
	_ok(hp.mix_i == 1, "mix tape, Vaalassa: N vaihtaa nauhan seuraavaan")
