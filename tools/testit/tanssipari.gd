extends Node3D
## Tanssi Sinikan kanssa Siitarin tanssilattialla (siitari_interior.gd dance_with_sinikka) ilman peliä: pari on tanssiotteen
## päässä toisistaan, kasvokkain eikä toistensa sisällä (V-756). Kuvat edestä ja ylhäältä.
## Ajo: tools/testit/aja.sh tscn tools/testit/tanssipari.tscn

const Siitari := preload("res://scripts/siitari_interior.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://tanssipari"
var vikoja := 0


func _ok(ehto: bool, nimi: String) -> void:
	print("%s %s" % ["TANSSI OK" if ehto else "TESTI VIKA tanssi:", nimi])
	if not ehto:
		vikoja += 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.85, 0.8)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	_aja.call_deferred()


func _aja() -> void:
	var s: Node3D = Siitari.new()
	add_child(s)
	s.ensure_built()
	for k in 10:
		await get_tree().process_frame
	s.dance_with_sinikka(60.0)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	var c: Vector3 = Siitari.DANCE + Vector3(0, 1.0, 0)
	var pienin := INF
	for k in 3:
		for f in 25:
			await get_tree().process_frame
		var a: Vector3 = s.walker._body.global_transform * s.walker._body.bone_position("spine_01")
		var b: Vector3 = s._sinikka.global_transform * s._sinikka.bone_position("spine_01")
		pienin = minf(pienin, Vector2(a.x - b.x, a.z - b.z).length())
		_ok(Asento.solids(s._sinikka, self) == 0, "Sinikka ei mene pelaajan tai kalusteiden läpi (%d)" % k)
		cam.look_at_from_position(c + [Vector3(0, 0.4, 3.6), Vector3(2.6, 0.8, 2.6), Vector3(0, 4.2, 0.6)][k], c)
		cam.current = true
		await load("res://tools/testit/ruutu.gd").kuva(self, out + "/pari_%d.png" % k)
	var vali: float = s._sinikka.global_position.distance_to(s.walker.global_position)
	print("TANSSI väli %.2f m, vartalot lähimmillään %.2f m" % [vali, pienin])
	_ok(vali < 1.05, "pari on tanssiotteen päässä")
	var kohti: Vector3 = (s._sinikka.global_position - s.walker.global_position).normalized()
	_ok(-(s.walker.global_basis.z as Vector3).dot(kohti) > 0.95, "pelaaja katsoo Sinikkaan päin")
	_ok((s._sinikka.global_basis.z as Vector3).dot(kohti) > 0.95, "Sinikka katsoo pelaajaan päin")
	_ok(String(s.walker._body.current()).contains("Dance"), "pelaaja tanssii (%s)" % s.walker._body.current())
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit()
