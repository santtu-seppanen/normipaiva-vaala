extends Node3D
## Suihkupeli (scripts/suihku_game.gd) Paapelin mökin pesuhuoneessa ilman muuta peliä: pelin oma kamera, jokainen vaihe kuvana.
## Ajo: tools/testit/aja.sh tscn tools/testit/suihku.tscn [kansio]
## Kuvat: alku, sivussa, jokaisen kohdan hankaus (pesu_<kohta>), huuhtelu vaahdossa, kuuma, kylmä, huutokupla ja loppu.
## Lisäksi suurennokset hahmosta. Läpimenot (Asento.solids) jokaisessa hankausasennossa: rivi LAPIMENOT suihku.
## Kulku: botti pelaa pelin läpi (kaikki pestyt) ja toisen kerran pallit unohtaen: rivit SUIHKU kulku.

const Interior := preload("res://scripts/mokki_interior.gd")
const SuihkuGame := preload("res://scripts/suihku_game.gd")
const B := preload("res://scripts/build.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://suihku"
var _int: Node3D
var _g: Node3D
var _tulos: Dictionary = {}
var _huudot: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	_env()
	_int = Interior.new()
	add_child(_int)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	_aja.call_deferred()


func _env() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)


func _uusi(ohjattu: bool) -> Node3D:
	var g := SuihkuGame.new()
	g.testi_ohjaus = ohjattu
	g.autopilot = not ohjattu
	g.nayta = [_int.portal_extras]
	g.huutelijat = [{"nimi": "Santtu", "paikka": _int.to_global(Vector3(2.0, 1.6, 0.5)), "mista": "tuvasta"}]
	g.finished.connect(func(r: Dictionary) -> void: _tulos = r)
	g.huuto.connect(func(nimi: String, t: String) -> void: _huudot.append("%s: %s" % [nimi, t]))
	_int.suihku_node.add_child(g)
	_g = g
	return g


func _aja() -> void:
	for i in 10:
		await get_tree().process_frame
	var vikoja := 0
	var lapi := 0
	var g := _uusi(true)
	g._piikki_t = 999.0  # ei keittiön hanaa kuvien aikana
	await _odota(1.3)
	await _kuva("01_alku")
	await _odota(1.0)
	await _kuva("02_suihkun_alla")
	g._alla_kohde = 0.0
	await _odota(1.2)
	await _kuva("03_sivussa")
	for i in g.OSAT.size():
		g._valittu = i
		g._hankaa = true
		await _odota(1.3 if i != 0 else 1.6)
		var id: String = g.OSAT[i].id
		await _kuva("pesu_%02d_%s" % [i, id])
		await _lahikuva("lahi_%s" % id)
		_kadet_mitta(g, id)
		var n := Asento.solids(g._ch, _int, 1.5)
		print("LAPIMENOT suihku %s: %d" % [id, n])
		lapi += n
		if i == 1 or i == 4:  # parikohdat: toinen puoli
			await _odota(1.2)
			_kadet_mitta(g, id + "_2")
			await _kuva("pesu_%02d_%s_2" % [i, id])
			var n2 := Asento.solids(g._ch, _int, 1.5)
			print("LAPIMENOT suihku %s toinen puoli: %d" % [id, n2])
			lapi += n2
	g._hankaa = false
	await _odota(0.4)
	await _kuva("04_vaahdossa")
	g._alla_kohde = 1.0
	await _odota(0.8)
	await _kuva("05_huuhtelu")
	await _odota(2.0)
	print("SUIHKU pesty kuvien jälkeen %d/5" % g._pesty.count(true))
	g._saato = 1.0
	await _odota(4.0)
	await _kuva("06_kuuma")
	g._saato = 0.0
	await _odota(5.0)
	await _kuva("07_kylma")
	g._saato = 0.55
	g._huutelu.ika = 99.0
	g._huutelu.kesto = 0.0
	g._huuda("pallit", 1.0, true)
	await _odota(0.5)
	await _kuva("08_huuto")
	g._lopetus()
	await _odota(1.0)
	await _kuva("09_loppu")
	await _odota(1.6)
	# Kulku: botti pelaa kaikki, sitten unohtaa pallit.
	for unohda: String in ["", "pallit"]:
		_tulos = {}
		_huudot.clear()
		var b := _uusi(false)
		b.autopilot_unohda = unohda
		var t := 0.0
		while _tulos.is_empty() and t < 120.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		print("SUIHKU kulku unohda='%s': %s" % [unohda, _tulos])
		print("SUIHKU huudot: %s" % " | ".join(_huudot))
		if _tulos.is_empty():
			print("TESTI VIKA suihku: peli ei päättynyt")
			vikoja += 1
		elif unohda == "" and not _tulos.kaikki:
			print("TESTI VIKA suihku: botti ei saanut kaikkea pestyä")
			vikoja += 1
		elif unohda == "pallit" and _tulos.pallit:
			print("TESTI VIKA suihku: pallit pesty, vaikka unohdettiin")
			vikoja += 1
		if not _huudot.any(func(h: String) -> bool: return h.contains("pallien alta") or h.contains("Pallien alta")):
			print("TESTI VIKA suihku: Santtu ei muistuttanut palleista")
			vikoja += 1
	if lapi > 0:
		print("TESTI VIKA suihku: %d läpimenoa" % lapi)
	print("SUIHKU %d vikaa" % vikoja)
	get_tree().quit()


## Ranteen etäisyys IK:n kohteesta (cm): suuri ero = käsi ei ylety tai nivelrajat estävät.
func _kadet_mitta(g: Node3D, id: String) -> void:
	for lr: String in g.ik_kohteet:
		var k: Vector3 = g.ik_kohteet[lr]
		var h: Vector3 = g._ch.bone_position("hand_" + lr)
		print("KASI %s %s kohde %s ranne %s ero %.1f cm" % [id, lr, k, h, (h - k).length() * 100.0])


func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _kuva(nimi: String) -> void:
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


## Suurennos hahmon ympäriltä pelin kamerasta (pää ja jalat rajattu kuvaan).
func _lahikuva(nimi: String) -> void:
	for i in 2:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var cam := get_viewport().get_camera_3d()
	var ch: Node3D = _g._ch
	var p := cam.unproject_position(ch.to_global(ch.bone_position("spine_02")))
	var w := 360
	var r := Rect2i(int(p.x) - w / 2, int(p.y) - 260, w, 520).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(out.path_join(nimi + ".png"))
