extends RefCounted
## Savusaunan korjauspelien (lauteet_game.gd ja muut saunakorjauksen vaiheet) yhteiset osat: työvalona myrskylyhty.

const B := preload("res://scripts/build.gd")


## Myrskylyhty (öljylyhty, kuten mökeillä 90-luvulla): säiliö, poltin, lasikupu, sivuputket, hattu ja sanka. Kanta = origo.
## Valo (OmniLight3D) on metatietona "valo": lepata sitä kutsumalla lepatus joka ruutu.
static func lyhty(parent: Node3D, pos: Vector3) -> Node3D:
	var l := Node3D.new()
	l.position = pos
	parent.add_child(l)
	var pelti := StandardMaterial3D.new()
	pelti.albedo_color = Color(0.2, 0.3, 0.42)  # sininen maali, kulunut
	pelti.metallic = 0.35
	pelti.roughness = 0.55
	var osat: Array = []
	osat.append(B.mesh(l, B.cyl(0.05, 0.058, 0.042, 20), Vector3(0, 0.021, 0), Color.WHITE))  # säiliö
	osat.append(B.mesh(l, B.cyl(0.058, 0.058, 0.006, 20), Vector3(0, 0.003, 0), Color.WHITE))  # pohjan reunus
	osat.append(B.mesh(l, B.cyl(0.011, 0.011, 0.012, 10), Vector3(0.034, 0.047, 0.012), Color.WHITE))  # täyttökorkki
	osat.append(B.mesh(l, B.cyl(0.024, 0.034, 0.026, 16), Vector3(0, 0.055, 0), Color.WHITE))  # poltin
	osat.append(B.mesh(l, B.cyl(0.033, 0.033, 0.005, 16), Vector3(0, 0.07, 0), Color.WHITE))  # kuvun kannatin
	osat.append(B.mesh(l, B.cyl(0.012, 0.012, 0.004, 10), Vector3(0.036, 0.058, 0), Color.WHITE, Vector3(0, 0, 90)))  # sydämen säätöpyörä
	osat.append(B.mesh(l, B.cyl(0.018, 0.03, 0.03, 14), Vector3(0, 0.172, 0), Color.WHITE))  # kuvun yläkaulus
	osat.append(B.mesh(l, B.cyl(0.02, 0.02, 0.03, 14), Vector3(0, 0.2, 0), Color.WHITE))  # savutorvi
	osat.append(B.mesh(l, B.cyl(0.012, 0.034, 0.012, 14), Vector3(0, 0.221, 0), Color.WHITE))  # hattu
	for sx: float in [-1.0, 1.0]:  # sivuputket säiliöltä hattuun
		var pts := [Vector3(sx * 0.05, 0.04, 0), Vector3(sx * 0.062, 0.075, 0), Vector3(sx * 0.062, 0.165, 0), Vector3(sx * 0.03, 0.2, 0)]
		for k in pts.size() - 1:
			osat.append(B.tube(l, pts[k], pts[k + 1], 0.0055, Color.WHITE))
	for m in osat:
		(m as MeshInstance3D).material_override = pelti
	# Sanka: ohut lanka kaarena sivuputkien yläpäästä.
	var edel := Vector3(-0.062, 0.165, 0)
	for k in range(1, 11):
		var a := PI * k / 10.0
		var p := Vector3(-0.062 * cos(a), 0.165 + 0.095 * sin(a), 0)
		B.tube(l, edel, p, 0.0016, Color(0.32, 0.33, 0.35))
		edel = p
	# Kupu: päärynän muotoinen lasi, läpikuultava; suojalangat ristiin.
	var lasi := StandardMaterial3D.new()
	lasi.albedo_color = Color(1.0, 0.92, 0.75, 0.2)
	lasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lasi.roughness = 0.08
	lasi.emission_enabled = true
	lasi.emission = Color(1.0, 0.62, 0.25)
	lasi.emission_energy_multiplier = 0.5
	lasi.cull_mode = BaseMaterial3D.CULL_DISABLED
	var kupu := B.mesh(l, B.sphere(0.044, 18), Vector3(0, 0.118, 0), Color.WHITE)
	kupu.scale = Vector3(1.0, 1.22, 1.0)
	kupu.material_override = lasi
	kupu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for a: float in [0.0, PI / 2.0]:
		var rengas := B.mesh(l, _rengas(0.047, 0.0012), Vector3(0, 0.118, 0), Color(0.3, 0.31, 0.33), Vector3(90, rad_to_deg(a), 0))
		rengas.scale = Vector3(1.0, 1.0, 1.22)
		rengas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Liekki ja valo.
	var liekki := B.mesh(l, B.sphere(0.008, 10), Vector3(0, 0.094, 0), Color.WHITE)
	liekki.scale = Vector3(1.0, 2.4, 0.6)
	var hehku := StandardMaterial3D.new()
	hehku.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hehku.albedo_color = Color(1.0, 0.82, 0.45)
	hehku.emission_enabled = true
	hehku.emission = Color(1.0, 0.7, 0.3)
	hehku.emission_energy_multiplier = 3.0
	liekki.material_override = hehku
	liekki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var valo := OmniLight3D.new()
	valo.position = Vector3(0, 0.1, 0)
	valo.light_color = Color(1.0, 0.74, 0.44)
	valo.light_energy = 1.5
	valo.omni_range = 4.5
	valo.omni_attenuation = 1.3
	valo.shadow_enabled = true
	valo.shadow_bias = 0.03
	l.add_child(valo)
	l.set_meta("valo", valo)
	l.set_meta("liekki", liekki)
	return l


## Päivänvalo sisään: viileä, varjoton kajo oviaukosta ja ikkunasta (aurinko ei yllä sisään, ja ilman näitä sisätila olisi
## pelkän taustavalon varassa). Paikat pelin kehyksessä.
static func paivanvalo(parent: Node3D, ovi: Vector3, ikkuna: Vector3) -> void:
	for v: Array in [[ovi, 0.9, 3.4], [ikkuna, 0.55, 2.2]]:
		var valo := OmniLight3D.new()
		valo.position = v[0]
		valo.light_color = Color(0.74, 0.84, 1.0)
		valo.light_energy = v[1]
		valo.omni_range = v[2]
		valo.omni_attenuation = 1.4
		valo.light_specular = 0.2
		parent.add_child(valo)


## Liekki lepattaa hieman (t = pelin aika).
static func lepatus(l: Node3D, t: float) -> void:
	var k := 1.0 + 0.05 * sin(t * 9.0) + 0.03 * sin(t * 23.0 + 1.0)
	(l.get_meta("valo") as OmniLight3D).light_energy = 1.5 * k
	(l.get_meta("liekki") as MeshInstance3D).scale = Vector3(1.0, 2.4 * k, 0.6)


static func _rengas(r: float, paksuus: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - paksuus
	t.outer_radius = r + paksuus
	t.rings = 24
	t.ring_segments = 6
	return t
