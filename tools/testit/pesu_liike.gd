extends Node3D
## Toisen pesu (scripts/pesu.gd) liikkeenä vaatteet päällä, hahmot suihkupelin paikoilla: käsien hyppäys ruudusta toiseen, läpimeno
## päähän ja vartaloon ja kämmenen väli pinnasta jokaisessa kohdassa, molemmat pesijinä. Ajo:
## aja.sh --kiintea tscn tools/testit/pesu_liike.tscn. Rivit PL.

const Looks := preload("res://scripts/looks.gd")
const Cut := preload("res://scripts/cutscene.gd")
const Halaus := preload("res://scripts/halaus.gd")
const Pose := preload("res://scripts/pose.gd")
const Pesu := preload("res://scripts/pesu.gd")
const Suihku := preload("res://scripts/suihku_kaksin_game.gd")
const Kohtaukset := preload("res://scripts/helena_kohtaukset.gd")
const Mitta := preload("res://tools/testit/halaus_mitta.gd")

var out := "user://pesu_liike"
var vikoja := 0


func _ok(ehto: bool, t: String) -> void:
	print("%s %s" % ["PL OK" if ehto else "TESTI VIKA pesu_liike:", t])
	vikoja += int(not ehto)


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			out = x
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.58)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	add_child(sun)
	_aja.call_deferred()


func _aja() -> void:
	# Hengityksen vaihe arvotaan: sama siemen = sama ajo, eri siemenillä (--siemen=N) näkee vaihtelun.
	var siemen := 1
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--siemen="):
			siemen = int(x.get_slice("=", 1))
	seed(siemen)
	var he := Looks.make(self, Cut.HELENA)
	var me := Looks.make(self, Looks.player())
	he.name = "Helena"
	me.name = "Sankari"
	for c: Node3D in [he, me]:
		c.play("Idle", 0.0)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	for i in 4:
		await get_tree().process_frame
	var vain := ""  # --pesija=helena|sankari: vain toinen pesijänä (ajot rinnakkain)
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--pesija="):
			vain = x.get_slice("=", 1)
	for v: Array in [[he, me, "tukka"], [me, he, "tukka"], [he, me, "hartiat"], [me, he, "hartiat"], [he, me, "selka"], [me, he, "selka"]]:
		if vain == "" or vain == str(v[0].name).to_lower():
			await _kohta(v[0], v[1], v[2], cam)
	if vain in ["", "kiulu"]:
		await _kiulu(he, me, cam)
		await _kiulu(me, he, cam)
	print("PL valmis, vikoja %d" % vikoja)
	get_tree().quit()


func _kohta(pesija: Node3D, c: Node3D, osa: String, cam: Camera3D) -> void:
	var s := -1.0 if pesija.name == "Helena" else 1.0  # Helena vasemmalla kuten suihkussa
	pesija.position = Vector3(s * 0.25, 0, 0)
	c.position = Vector3(-s * 0.24, 0, 0)
	pesija.rotation.y = PI - s * Suihku.KULMA
	c.rotation.y = PI + s * Suihku.KULMA * (1.0 if osa != "selka" else -1.0)
	var nimi := "%s_%s" % [pesija.name.to_lower(), osa]
	cam.look_at_from_position(Vector3(0.25, 1.75, 2.0), Vector3(0, 1.45, 0), Vector3.UP)
	var pesu := Pesu.new()
	var edel := {}
	var hyppy := 0.0
	var syvin := 0.0
	var vali := 0.0
	for c2: Node3D in [pesija, c]:
		c2.clear_overrides()
	for n in 190:
		_liike(pesu, pesija, c, osa, n)
		await get_tree().process_frame
		pesija.refresh_pose()
		c.refresh_pose()
		for lr: String in ["_l", "_r"]:
			var p: Vector3 = pesija.bone_position("hand" + lr)
			if edel.has(lr):
				if p.distance_to(edel[lr]) > 0.05:
					print("PL hyppy %s%s ruutu %d: %.0f mm, paino %.2f" % [nimi, lr, n, p.distance_to(edel[lr]) * 1000, pesu.w])
				hyppy = maxf(hyppy, p.distance_to(edel[lr]))
			edel[lr] = p
		if n % 6 == 0 and n < 185:
			var sy := _syvin(pesija, c)
			if sy > 0.02:
				print("PL syvyys %s ruutu %d: %.0f mm" % [nimi, n, sy * 1000])
			syvin = maxf(syvin, sy)
			if n > 55 and n < 135:
				vali = maxf(vali, _vali(pesija, c))
		if n in [24, 70, 100]:
			await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s_%03d.png" % [out, nimi, n])
	print("PL %s: hyppy %.0f mm/ruutu, syvin %.0f mm, kämmenen väli %.0f mm" % [nimi, hyppy * 1000, syvin * 1000, vali * 1000])
	_ok(hyppy < 0.08, "%s: kädet eivät hyppää (%.0f mm)" % [nimi, hyppy * 1000])
	_ok(syvin < 0.035, "%s: kädet eivät mene läpi (%.0f mm)" % [nimi, syvin * 1000])
	_ok(vali < 0.025, "%s: kämmen pinnalla (%.0f mm)" % [nimi, vali * 1000])


func _liike(pesu: RefCounted, pesija: Node3D, c: Node3D, osa: String, n: int) -> void:
	pesu.aja(pesija, c, osa if n < 135 and n > 3 else "", 1.0 / 60.0)
	var v: Vector3 = pesu.paa(c)
	c.set_override("neck_01", v.normalized() if v.length() > 0.0001 else Vector3.RIGHT, v.length())


## Kiulun heitto (helena_kohtaukset.gd _heita): käsien hyppäys, kämmenet kiulun kyljillä ja kiulun väli pestävän päästä.
func _kiulu(c: Node3D, o: Node3D, cam: Camera3D) -> void:
	for h: Node3D in [c, o]:
		h.clear_overrides()
	var s := -1.0 if c.name == "Helena" else 1.0
	c.position = Vector3(s * 0.27, 0, 0)
	o.position = Vector3(-s * 0.27, 0, 0)
	c.rotation.y = s * PI / 2.0
	o.rotation.y = -s * PI / 2.0
	cam.look_at_from_position(Vector3(0.25, 1.78, 2.4), Vector3(0, 1.5, 0), Vector3.UP)
	var k := Kohtaukset.new(self)
	var valmis := [false]
	(func() -> void:
		await k._heita(self, c, o, "")
		valmis[0] = true).call()
	var edel := {}
	var hyppy := 0.0
	var irti := 0.0
	var paat := {o: INF, c: INF}
	var ruutu := {}
	var n := 0
	while not valmis[0] and n < 300:
		await get_tree().process_frame
		c.refresh_pose()
		o.refresh_pose()
		var kiulu: Node3D = find_child("Kiulu*", false, false)
		for lr: String in ["_l", "_r"]:
			var p: Vector3 = c.bone_position("hand" + lr)
			if edel.has(lr):
				hyppy = maxf(hyppy, p.distance_to(edel[lr]))
				if p.distance_to(edel[lr]) > 0.05:
					print("PL hyppy kiulu %s%s ruutu %d: %.0f mm" % [c.name, lr, n, p.distance_to(edel[lr]) * 1000])
			edel[lr] = p
			if kiulu != null and n > 40 and n < 180 and n % 6 == 0:
				var d := INF
				for q in Pose.limb_points(c, kiulu, ["hand" + lr]):
					d = minf(d, absf(Vector2(q.x, q.z).length() - lerpf(0.095, 0.11, clampf(q.y / 0.2, 0.0, 1.0))) if q.y > 0.0 and q.y < 0.2 else INF)
				irti = maxf(irti, d)
		if kiulu != null and n % 6 == 0:
			for h: Node3D in [o, c]:
				for q in Pose.limb_points(h, kiulu, ["Head"]):
					var ulos := Vector2(maxf(Vector2(q.x, q.z).length() - 0.11, 0.0), maxf(maxf(-q.y, q.y - 0.2), 0.0)).length()
					if ulos < float(paat[h]):
						paat[h] = ulos
						ruutu[h] = n
		if n in [20, 60, 84, 110, 130, 170]:
			await load("res://tools/testit/ruutu.gd").kuva(self, "%s/kiulu_%s_%03d.png" % [out, str(c.name).to_lower(), n])
		n += 1
	print("PL kiulu %s: hyppy %.0f mm/ruutu, kämmenen väli kiulusta %.0f mm, kiulun väli kastuvan päästä %.0f mm (ruutu %d) ja omasta %.0f mm (ruutu %d)" % [
		c.name, hyppy * 1000, irti * 1000, paat[o] * 1000, ruutu.get(o, -1), paat[c] * 1000, ruutu.get(c, -1)])
	_ok(hyppy < 0.08, "kiulu %s: kädet eivät hyppää (%.0f mm)" % [c.name, hyppy * 1000])
	_ok(irti < 0.025, "kiulu %s: kämmenet kiulun kyljillä (%.0f mm)" % [c.name, irti * 1000])
	_ok(is_finite(paat[o]) and paat[o] > 0.0 and paat[c] > 0.0, "kiulu %s: kiulu ei osu päihin" % c.name)
	for i in 3:
		await get_tree().process_frame


## _heita pysähtyy tähän cutscene.gd:n kuvakohdissa; tässä ei tarvita.
func _testikohta(_nimi: String) -> void:
	pass


## Käsien syvin kohta pestävän pään (ilman hiuksia) tai vartalon sisällä.
func _syvin(pesija: Node3D, c: Node3D) -> float:
	var paa := Pose.limb_points(c, c, ["Head"], 1)
	var kartta := Halaus.sadekartta(paa)
	var s: float = Mitta.kadet(pesija, c)[0]
	for p in Pose.limb_points(pesija, c, ["lowerarm_l", "hand_l", "lowerarm_r", "hand_r"]):
		var d := -Halaus.rako(kartta, p)
		if d <= s:
			continue
		for q in paa:
			d = minf(d, q.distance_to(p))
		s = maxf(s, d)
	return s


## Suurempi käsien väleistä pestävän näkyvään pintaan (hiukset mukana).
func _vali(pesija: Node3D, c: Node3D) -> float:
	var pinta := Pose.limb_points(c, c, ["Head", "neck_01", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "spine_03", "spine_02"])
	var pahin := 0.0
	for lr: String in ["_l", "_r"]:
		var d := INF
		for p in Pose.limb_points(pesija, c, ["hand" + lr]):
			for q in pinta:
				d = minf(d, p.distance_squared_to(q))
		pahin = maxf(pahin, sqrt(d))
	return pahin
