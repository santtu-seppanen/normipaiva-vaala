extends "res://tools/testit/laituri_peli.gd"
## Savusaunan lauteiden korjaus (scripts/lauteet_game.gd) savusaunassa ilman koko pihaa: laiturin korjauksen tarkistukset
## (laituri_peli.gd: vaiheet, naulauksen säännöt, käsien osuvuus) lauteilla ja lisäksi läpimenot (Asento.solids) joka kuvassa,
## jossa pelaajan kädet näkyvät, sekä saunan sisäkuvat ennen ja jälkeen.
## aja.sh tscn tools/testit/lauteet_peli.tscn [-- --osa=kadet]

const LauteetGame := preload("res://scripts/lauteet_game.gd")
const Looks := preload("res://scripts/looks.gd")
const Asento := preload("res://tools/testit/asento.gd")

var runko: Node3D  # savusaunan runko (mokki.gd _build_savusauna)
var isanta: Node3D


class SaunaIsanta extends Node3D:
	var hahmo: Node3D
	var kupla: Label3D

	func h(_x: float, _z: float) -> float:
		return 0.0

	func watcher_node(_who: String) -> Node3D:
		return hahmo

	func watcher_bubble(_who: String) -> Label3D:
		return kupla

	func watcher_say(_who: String, text: String, _s: float) -> void:
		kupla.text = text

	func sauna_katto_esiin() -> void:
		pass


func _init() -> void:
	out = "user://lauteet_peli"
	etuvara = 0.0
	kulmat = [["2vasen", Vector3(0.7, 0.3, 0.1)], ["3edesta", Vector3(0.05, 0.3, 0.7)], ["4ylhaalta", Vector3(0.0, 0.7, -0.05)], ["5takaa", Vector3(0.55, 0.45, -1.0)]]


func _ymparisto() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.72, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)  # iltapäivän aurinko järven puolelta: ovesta sisään
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(30, 0.1, 30)), Vector3(0, -0.35, 0), Color(0.36, 0.44, 0.26))


func _rakenna() -> void:
	_ymparisto()
	isanta = SaunaIsanta.new()
	add_child(isanta)
	var m: Node3D = Mokki.new()
	m._build_savusauna()
	runko = m._sauna_body
	m.remove_child(runko)
	runko.position = Vector3.ZERO
	isanta.add_child(runko)
	var patch: Node3D = m.sauna_patch
	m.free()
	isanta.hahmo = Looks.make(isanta, Mokki.SANTTU_LOOK)
	isanta.kupla = Label3D.new()
	isanta.add_child(isanta.kupla)
	g = LauteetGame.new()
	g.kota = isanta
	g.state = LauteetGame.new_state()
	g.patch = patch
	g.transform = Transform3D(Basis(Vector3.UP, PI), isanta.to_local(patch.global_position))
	isanta.add_child(g)


func _pelaa() -> void:
	await _saunakuvat("a")
	await super._pelaa()


func _kadet_testi() -> void:
	await super._kadet_testi()


## Kuva ja läpimenot aina, kun pelaajan kädet ovat näkyvissä.
func _snap(nimi: String) -> void:
	await super._snap(nimi)
	if nimi == "12_valmis":
		await _saunakuvat("b")
	if not is_instance_valid(g) or not g._hahmo.visible or nimi.begins_with("s_"):
		return
	if nimi.begins_with("k_") and not nimi.ends_with("1peli"):
		return  # lisäkulmat samasta asennosta
	var n := Asento.solids(g._hahmo, g, 1.2)
	_ok(n == 0, "%s: %d läpimenoa" % [nimi, n])


## Saunan sisäkuvat omalla kameralla: ovelta lauteille, lauteet läheltä, lattian kasa ja Santtu ovella.
func _saunakuvat(vaihe: String) -> void:
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.03
	add_child(cam)
	cam.current = true
	g._layer.visible = false
	var o: Vector3 = runko.global_position
	for v in [["1ovelta", Vector3(-0.8, 1.55, 1.25), Vector3(0.1, 0.95, -0.8)], ["2lauteet", Vector3(-0.95, 1.75, 0.1), Vector3(0.05, 1.0, -0.75)],
			["3oikealta", Vector3(1.3, 1.6, -0.15), Vector3(-0.2, 1.0, -0.75)], ["4lattia", Vector3(-0.3, 1.5, 1.0), Vector3(-1.2, 0.1, 0.55)],
			["5ovi", Vector3(0.3, 1.5, -0.6), Vector3(-0.8, 1.2, 1.9)]]:
		cam.look_at_from_position(o + v[1], o + v[2])
		await _frames(2)
		await _snap("s_%s_%s" % [vaihe, v[0]])
	g._cam.current = true
	cam.queue_free()
	g._layer.visible = true
