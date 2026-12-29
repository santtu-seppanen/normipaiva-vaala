extends Node3D
## Humppabändi (scripts/humppa_band.gd) ja sotilassoittokunnan soittajat (scripts/soittokunta_game.gd _equip) studiossa ilman maailmaa:
## jokainen soittaja edestä, sivulta ja läheltä. Ajo: tools/testit/aja.sh tscn tools/testit/soittajat_kuvat.tscn [--osa=humppa|marssi]

const Humppa := preload("res://scripts/humppa_band.gd")
const Marssi := preload("res://scripts/soittokunta_game.gd")
const Looks := preload("res://scripts/looks.gd")
const Lakit := preload("res://scripts/lakit.gd")
const B := preload("res://scripts/build.gd")

var _out := "user://soittajat"
var _osa := ""
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			_osa = a.trim_prefix("--osa=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	var taivas := Sky.new()
	taivas.sky_material = ProceduralSkyMaterial.new()
	we.environment.sky = taivas
	we.environment.background_mode = Environment.BG_SKY
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -155, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.45, 0.38, 0.3))
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.current = true
	if _osa in ["", "humppa"]:
		await _humppa()
	if _osa in ["", "marssi"]:
		await _marssi()
	print("SOITTAJAT OK")
	get_tree().quit()


func _humppa() -> void:
	var b := Humppa.new()
	b.juhannus = true
	b.speaker = false
	add_child(b)
	b.build()
	b.playing = true
	_cam.look_at_from_position(Vector3(0.3, 2.0, -9.0), Vector3(0, 1.0, 0))
	await _odota(40)
	await _kuva("h_0_bandi")
	for m: Dictionary in b._members:
		if m.role == "taustat":
			continue
		var at: Vector3 = (m.ch as Node3D).global_position + Vector3(0, 1.2 if m.role != "rummut" else 0.85, -0.2)
		var r := 2.0 if m.role != "rummut" else 3.2
		for k: Array in [["edesta", Vector3(0.25, 0.25, -1)], ["oikea", Vector3(0.95, 0.25, -0.35)], ["vasen", Vector3(-0.95, 0.35, -0.35)]]:
			_cam.look_at_from_position(at + (k[1] as Vector3).normalized() * r, at)
			await _odota(2)
			await _kuva("h_%s_%s" % [m.role, k[0]])
	b.queue_free()
	await _odota(2)


func _marssi() -> void:
	var g := Marssi.new()
	var i := 0
	for instr: String in ["trumpetti", "klarinetti", "pasuuna", "baritoni", "tuuba", "bassorumpu", "rumpu"]:
		var ch := Looks.make(self, g._uniform({"hair": "Hair_Buzzed", "belly": 0.3}))
		Lakit.koppalakki(ch, "soittokunta")
		ch.position = Vector3((i - 3) * 1.6, 0, 0)
		ch.play("Idle", 0.0)
		var m := {"node": ch, "instr": instr, "seed": 1.0}
		g._equip(m)
		if instr == "pasuuna":
			(m.slide as Node3D).position.z = -0.1
			g._ote(ch, true, 0.006, Vector3(0, 1.585, -0.23) + Marssi.Soittimet.PASUUNA_OIKEA, -Marssi.Soittimet.PASUUNA_ALA, Vector3(-0.6, 0.5, -0.6))
		await _odota(12)
		var at := ch.global_position + Vector3(0, 1.3, -0.25)
		for k: Array in [["edesta", Vector3(0.25, 0.2, -1)], ["oikea", Vector3(0.95, 0.25, -0.35)], ["vasen", Vector3(-0.95, 0.35, -0.35)]]:
			_cam.look_at_from_position(at + (k[1] as Vector3).normalized() * 1.9, at)
			await _odota(2)
			await _kuva("m_%s_%s" % [instr, k[0]])
		i += 1
	_cam.look_at_from_position(Vector3(0.5, 2.0, -10.0), Vector3(0, 1.0, 0))
	await _odota(2)
	await _kuva("m_0_rivi")
	g.free()


func _odota(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, nimi])
