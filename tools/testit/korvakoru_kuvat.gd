extends Node3D
## Korvakorut (scripts/korvakoru.gd, Looks.add_glam): rengas roikkuu suoraan alas, kun hahmo seisoo, heilahtaa juostessa ja käännöksissä,
## asettuu uudelleen ja jättää pään kallistuessa raon kaulaan. KORU-rivit: kulma levossa, suurin heilahdus, asettuminen ja vara ihoon.
## Ajo: tools/testit/aja.sh tscn tools/testit/korvakoru_kuvat.tscn

const Looks := preload("res://scripts/looks.gd")
const Korvakoru := preload("res://scripts/korvakoru.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var out := "user://korvakoru"
var cam: Camera3D
var vikoja := 0
var ch: Node3D
var korut := []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 20.0
	add_child(cam)
	cam.current = true
	for nimi: String in ["sinikka", "mies"]:
		var look: Dictionary = Looks.SINIKKA.duplicate() if nimi == "sinikka" else {"model": "male", "mpfb_kind": "m_norm", "hair": "Hair_Buzzed",
			"shirt": Color(0.3, 0.4, 0.6)}
		look.glam = true
		look.glam_hat = false
		look.hair = "Hair_Buzzed"  # lyhyt tukka: korut näkyvät
		ch = Looks.make(self, look)
		korut = ch.find_children("Korvakoru", "Node3D", true, false)
		if korut.size() != 2:
			_vika("%s: koruja %d, pitää olla 2" % [nimi, korut.size()])
			continue
		await _hahmo(nimi)
		ch.queue_free()
		await get_tree().process_frame
	print("TESTI valmis" if vikoja == 0 else "TESTI VIKA korvakoruissa %d vikaa" % vikoja)
	get_tree().quit()


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


## Korun kulma maailman pystysuorasta (asteina), suurempi kahdesta.
func _kulma() -> float:
	var k := 0.0
	for koru: Node3D in korut:
		k = maxf(k, rad_to_deg((-koru.global_basis.y).angle_to(Vector3.DOWN)))
	return k


func _aja(n: int, joka := Callable()) -> float:
	var suurin := 0.0
	for i in n:
		if joka.is_valid():
			joka.call(i)
		await get_tree().process_frame
		suurin = maxf(suurin, _kulma())
	return suurin


func _kuva(nimi: String) -> void:
	var paa: Vector3 = ch.skeleton.global_transform * ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("Head")).origin
	var f: Vector3 = -ch.global_basis.z
	cam.look_at_from_position(paa + (f * 0.9 + ch.global_basis.x * 0.75) + Vector3(0, 0.1, 0), paa + Vector3(0, 0.03, 0))
	await Ruutu.kuva(self, "%s/%s.png" % [out, nimi])


func _hahmo(nimi: String) -> void:
	ch.play("Idle", 0.0)
	await _aja(120)
	var lepo := _kulma()
	await _kuva(nimi + "_lepo")
	ch.play("Jog_Fwd", 0.1)
	var juoksu := await _aja(90, func(_i: int) -> void: ch.position.z -= 3.2 / 60.0)
	await _kuva(nimi + "_juoksu")
	ch.play("Idle", 0.1)
	var kaannos := await _aja(24, func(_i: int) -> void: ch.rotate_y(TAU / 48.0))
	await _kuva(nimi + "_kaannos")
	await _aja(150)
	var asettui := _kulma()
	print("KORU %s: levossa %.1f°, juostessa enintään %.1f°, käännöksessä %.1f°, 2,5 s myöhemmin %.1f°" % [nimi, lepo, juoksu, kaannos, asettui])
	if lepo > 12.0 or asettui > 12.0:
		_vika("%s: koru ei roiku alas levossa (%.1f° ja %.1f°)" % [nimi, lepo, asettui])
	if maxf(juoksu, kaannos) > 60.0:  # raja 30° pään suhteen, ja juoksussa pää on itse kumarassa
		_vika("%s: koru heilahtaa liikaa (%.1f°)" % [nimi, maxf(juoksu, kaannos)])
	if maxf(juoksu, kaannos) < 4.0:
		_vika("%s: koru ei heilu" % nimi)
	for puoli: float in [-1.0, 1.0]:
		var vara: Dictionary = Looks.koru_vara(ch, Looks.KORU_KULMA, Korvakoru.KAULAAN)
		if vara.has(puoli):
			print("KORU %s %s: vara ihoon kaulaa kohti heilahtaneena %.1f mm" % [nimi, "oikea" if puoli > 0.0 else "vasen", vara[puoli].vara * 1000.0])
			if vara[puoli].vara < 0.0:
				_vika("%s: koru painuu kaulaan" % nimi)
