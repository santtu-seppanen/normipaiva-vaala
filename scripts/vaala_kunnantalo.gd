extends RefCounted
## Vaalan vanha kunnantalo, Vaalantie 14 (purettiin 2025 uuden kunnanviraston valmistuttua; 90-luvun asu).
## Esikuvat: Ylen kuva 29.8.2014 ("Vaalan kunnatalo": keltainen rappaus, punainen katto, valkoinen tasakatos ja punaiset
## ovet, lasiseinäinen alakerta, VAALA KUNNANTALO VAALANTIE 14 -kyltti) ja käyttäjän kuva koko talosta edestä (keltainen
## kaksikerroksinen etuosa ja siipi, päätykolmio ja kahden kerroksen lasierkkeri, keltainen torni antenneineen, punainen
## ullakkolappeen ikkuna, oikealla takana valkoinen viisikerroksinen osa harjakattoineen ja kahdella tiilipiipulla,
## edessä asfalttipiha). Pohja OSM:stä (way 225699563, v4 2021) ja osien korkeudet MML:n laserkeilauksesta 2022
## (Terratec Vaala kesä, ruutu R4334E3; maa 132,5 m): etuosa räystäs 7,2 / harja 11, siipi 7 / 10,4, korkea osa
## 15 / 18,2, torni n. 19 m. Ks. tools/kartta/LUEMINUT.md.
##
## Kehys: x = julkisivun suunta (Vaalantien suuntainen, OSM-pohjan länsikulmasta itään), z = syvyys tieltä poispäin,
## julkisivu z = 0 katsoo -z:aan (Vaalantielle ja Laskumieheen). Pohjan länsikulma ORIGIN.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Muoto := preload("res://scripts/muoto.gd")
const TorinTavarat := preload("res://scripts/torin_tavarat.gd")

const ORIGIN := Vector2(8171.3, -5918.9)  # OSM-pohjan länsikulma (pelin kehyksessä)
const AX := Vector2(0.8129, -0.5824)      # x: Vaalantien suunta
const AZ := Vector2(0.5824, 0.8129)       # z: tieltä poispäin

const YEL := Color(0.89, 0.74, 0.38)      # keltainen rappaus (kuvassa)
const WHITE := Color(0.93, 0.92, 0.87)    # korkean osan vaalea rappaus
const ROOF := Color(0.6, 0.16, 0.12)      # punainen katto
const PLINTH := Color(0.36, 0.35, 0.34)
const FRAME := Color(0.95, 0.95, 0.93)
const RED := Color(0.72, 0.12, 0.1)

## Osat: [x0, x1, z0, z1, räystäs, harja, väri, katto ("hip" = aumakatto, "gable_z" = harja z-suunnassa)].
## Etuosan länsipääty (x = 0) on harjakaton päätykolmio ja siinä lasierkkeri (käyttäjän kuva parkista: korkea osa
## ulottuu maahan päädyn oikealla puolella, joten etuosa on päädyssä 12,5 m syvä). Siipi jatkuu korkean osan itäpuolelta.
const PARTS := [
	[0.0, 28.0, 0.0, 12.5, 7.2, 11.0, YEL, "gable_x"],    # etuosa
	[16.0, 51.0, 5.6, 17.6, 7.0, 10.4, YEL, "hip"],       # siipi itään (myös etuosan takana)
	[0.5, 16.0, 12.5, 35.0, 15.0, 18.2, WHITE, "gable_z"],  # korkea osa (5 krs)
]


static func to_world(x: float, z: float) -> Vector2:
	return ORIGIN + AX * x + AZ * z


## Rakentaa talon v:n (vaala.gd) lapseksi. Palauttaa {"door": maailman piste oven edessä, "polys": pohjat}.
static func build(v: Node3D) -> Dictionary:
	# Lattia pääoven edustan maan tasoon (laser 2022, talo vielä pystyssä: maa oven edessä 133,0 m, katot etuosa
	# 143,2–143,4, siipi 143,8, korkea osa 150,5–151,4, torni 149,9 m). Ennen alimman kulman mukaan (131,2 m), jolloin
	# koko talo oli 1,3–2,3 m liian alhaalla. Seinät jatkuvat alimpaan kulmaan asti (y_lo < 0).
	var lo := INF
	for p: Array in PARTS:
		for c in [Vector2(p[0], p[2]), Vector2(p[1], p[2]), Vector2(p[0], p[3]), Vector2(p[1], p[3])]:
			var w := to_world(c.x, c.y)
			lo = minf(lo, v.h(w.x, w.y))
	var dw := to_world(9.0, -1.0)
	var base: float = v.h(dw.x, dw.y) - 0.2
	var y_lo: float = minf(0.0, lo - base - 0.3)
	var root := StaticBody3D.new()
	root.name = "Kunnantalo"
	root.transform = Transform3D(Basis(Vector3(AX.x, 0, AX.y), Vector3.UP, Vector3(AZ.x, 0, AZ.y)), Vector3(ORIGIN.x, base, ORIGIN.y))
	v.add_child(root)
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roofs := SurfaceTool.new()
	roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var polys: Array[PackedVector2Array] = []
	for p: Array in PARTS:
		_wall_box(walls, p[0], p[1], p[2], p[3], y_lo, p[4], p[6])
		if p[7] == "hip":
			_hip_roof(roofs, p[0], p[1], p[2], p[3], p[4], p[5], 0.6)
		elif p[7] == "gable_x":
			_gable_roof_x(roofs, walls, p[0], p[1], p[2], p[3], p[4], p[5], 0.5, p[6])
		else:
			_gable_roof_z(roofs, walls, p[0], p[1], p[2], p[3], p[4], p[5], 0.5, p[6])
		B.mesh(root, B.boxm(Vector3(p[1] - p[0] + 0.1, 0.7, p[3] - p[2] + 0.1)), Vector3((p[0] + p[1]) / 2.0, 0.35, (p[2] + p[3]) / 2.0), PLINTH)
		var cs := B.box_shape(Vector3(p[1] - p[0], p[4], p[3] - p[2]), Vector3((p[0] + p[1]) / 2.0, p[4] / 2.0, (p[2] + p[3]) / 2.0))
		root.add_child(cs)
		var poly := PackedVector2Array()
		for c in [Vector2(p[0], p[2]), Vector2(p[1], p[2]), Vector2(p[1], p[3]), Vector2(p[0], p[3])]:
			poly.append(to_world(c.x, c.y))
		polys.append(poly)
	# Torni (keltainen, pieni harjakatto, tumma säleikkö) ja antennit.
	# Kuvassa torni on kapea ja sen räystäs on korkean osan räystään tasolla (laserissa 16–17 m, 19 m antenneista).
	# Paikka laserista (2022): huippu 149,9 m kohdassa x 26–28, joten torni x 25,2–28,8 (ennen 23,2–26,8).
	_wall_box(walls, 25.2, 28.8, 12.7, 16.3, y_lo, 15.0, YEL)
	_gable_roof_z(roofs, walls, 25.2, 28.8, 12.7, 16.3, 15.0, 16.2, 0.3, YEL)
	var tc := B.box_shape(Vector3(3.6, 15.0, 3.6), Vector3(27.0, 7.5, 14.5))
	root.add_child(tc)
	B.mesh(root, B.boxm(Vector3(1.3, 0.9, 0.08)), Vector3(27.0, 13.8, 12.65), Color(0.15, 0.13, 0.12))
	for k in 4:
		B.mesh(root, B.boxm(Vector3(1.2, 0.05, 0.1)), Vector3(27.0, 13.45 + k * 0.22, 12.6), YEL.darkened(0.2))
	for ax: float in [26.0, 28.0]:
		B.tube(root, Vector3(ax, 15.9, 14.5), Vector3(ax, 19.5 if ax < 27.0 else 18.4, 14.5), 0.04, Color(0.6, 0.6, 0.62))
	B.tube(root, Vector3(25.2, 19.0, 14.5), Vector3(26.8, 19.0, 14.5), 0.02, Color(0.6, 0.6, 0.62))
	B.tube(root, Vector3(25.4, 18.3, 14.5), Vector3(26.6, 18.3, 14.5), 0.02, Color(0.6, 0.6, 0.62))
	B.tube(root, Vector3(27.4, 17.8, 14.5), Vector3(28.6, 17.8, 14.5), 0.02, Color(0.6, 0.6, 0.62))
	# Korkean osan tiilipiiput harjalla.
	for pz in [18.0, 28.5]:
		B.mesh(root, B.boxm(Vector3(0.8, 2.0, 1.1)), Vector3(8.5, 18.0, pz), Color(0.55, 0.2, 0.15))
		B.mesh(root, B.boxm(Vector3(0.95, 0.12, 1.25)), Vector3(8.5, 19.0, pz), Color(0.4, 0.38, 0.36))
	# Punainen ullakkolappeen ikkuna etulappeella sisäänkäynnin ja tornin välissä.
	_dormer(root, 8.5, 9.4)
	var mi := MeshInstance3D.new()
	mi.mesh = walls.commit()
	mi.material_override = B.shader_mat("res://shaders/facade.gdshader")
	root.add_child(mi)
	var mr := MeshInstance3D.new()
	mr.mesh = roofs.commit()
	mr.material_override = B.shader_mat("res://shaders/roof.gdshader")
	root.add_child(mr)
	_windows(root)
	var door := _entrance(root)
	_yard(v, root)
	return {"door": root.transform * door, "polys": polys, "root": root}


# --- Ikkunat -------------------------------------------------------------------------------------------------------

## Ikkuna seinässä: keskikohta (x tai z seinän suunnassa, y), koko, seinä ("z-" = julkisivu z = at, normaali -z;
## "z+", "x-", "x+"). Valkoinen karmi, tumma lasi ja välipuite (cross).
static func _win(root: Node3D, along: float, y: float, at: float, w: float, hh: float, face: String, cross := true) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.16, 0.22)
	glass.metallic = 0.6
	glass.roughness = 0.1
	var n := {"z-": Vector3(0, 0, -1), "z+": Vector3(0, 0, 1), "x-": Vector3(-1, 0, 0), "x+": Vector3(1, 0, 0)}[face] as Vector3
	var pos := Vector3(along, y, at) if face.begins_with("z") else Vector3(at, y, along)
	var size := Vector3(w, hh, 0.08) if face.begins_with("z") else Vector3(0.08, hh, w)
	B.mesh(root, B.boxm(size + Vector3(0.14, 0.14, 0.0) if face.begins_with("z") else size + Vector3(0.0, 0.14, 0.14)), pos + n * 0.03, FRAME)
	var g := B.mesh(root, B.boxm(size), pos + n * 0.06, Color.BLACK)
	g.material_override = glass
	if cross:
		var vert := Vector3(0.06, hh, 0.04) if face.begins_with("z") else Vector3(0.04, hh, 0.06)
		B.mesh(root, B.boxm(vert), pos + n * 0.11, FRAME)


static func _windows(root: Node3D) -> void:
	# Etuosan julkisivu (z = 0): ovi x = 9 (OSM:n polku), sen yllä pyöreä ikkuna (Ylen kuva); oikealla (länteen)
	# ikkunat kahdessa kerroksessa, vasemmalla alakerran lasiseinä ja yläkerran ikkunarivi.
	for wx in [2.6, 5.2]:
		_win(root, wx, 2.0, 0.0, 1.3, 1.25, "z-")
	_win(root, 4.0, 5.2, 0.0, 1.3, 1.25, "z-")
	var ring := B.mesh(root, B.cyl(0.45, 0.45, 0.08, 20), Vector3(8.2, 5.3, -0.04), FRAME, Vector3(90, 0, 0))
	B.mesh(ring, B.cyl(0.36, 0.36, 0.1, 20), Vector3(0, 0.02, 0), Color(0.12, 0.16, 0.22))
	for k in 7:
		_win(root, 12.6 + k * 2.3, 5.2, 0.0, 1.3, 1.25, "z-")
	_glass_band(root, 11.5, 28.0, 0.0, "z-")
	_glass_band(root, 28.0, 44.0, 5.6, "z-")
	for k in 7:
		_win(root, 29.2 + k * 2.3, 5.1, 5.6, 1.3, 1.25, "z-")
	for wx in [47.5, 49.7]:
		_win(root, wx, 2.0, 5.6, 1.1, 1.25, "z-")
		_win(root, wx, 5.1, 5.6, 1.1, 1.25, "z-")
	# Siiven pääty itään (x = 51) ja etuosan itäpääty (x = 28, z 0..5,6).
	for zz in [9.0, 14.0]:
		_win(root, zz, 2.0, 51.0, 1.3, 1.25, "x+")
		_win(root, zz, 5.1, 51.0, 1.3, 1.25, "x+")
	_win(root, 2.8, 2.0, 28.0, 1.2, 1.2, "x+")
	_win(root, 2.8, 5.1, 28.0, 1.2, 1.2, "x+")
	# Länsipääty (x = 0): vasemmalla ikkunat, oikealla kahden kerroksen lasierkkeri, päätykolmiossa pieni ikkuna.
	_win(root, 3.0, 2.0, 0.0, 1.3, 1.25, "x-")
	_win(root, 3.0, 5.1, 0.0, 1.3, 1.25, "x-")
	_bay(root, 8.2, 0.0)
	_win(root, 6.25, 8.6, 0.0, 0.8, 0.6, "x-", false)
	# Korkea osa: viisi kerrosta, pitkät sivut (x = 0,5 ja x = 16) ja päädyt (z = 12,5 etuosan katon yli, z = 35).
	for fl in 5:
		var y := 1.8 + fl * 3.0
		for k in 7:
			var zz := 14.2 + k * 3.1
			_win(root, zz, y, 0.5, 1.2, 1.35, "x-")
			if y > 7.6 or zz > 18.0:
				_win(root, zz, y, 16.0, 1.2, 1.35, "x+")
		for wx in [4.5, 8.5, 12.5]:
			_win(root, wx, y, 35.0, 1.2, 1.35, "z+")
			if y > 10.0:  # etuosan katto on z = 12,5:n kohdalla n. 7 m, harja 11 m
				_win(root, wx, y, 12.5, 1.2, 1.35, "z-")
	_win(root, 8.25, 16.4, 12.5, 0.8, 0.6, "z-", false)
	# Siiven takasivu (z = 17,6).
	for k in 9:
		_win(root, 18.5 + k * 3.6, 2.0, 17.6, 1.3, 1.25, "z+")
		_win(root, 18.5 + k * 3.6, 5.1, 17.6, 1.3, 1.25, "z+")


## Alakerran lasiseinä valkoisin pystypuittein ja yläpuitteella (kuvissa vasemmalla).
static func _glass_band(root: Node3D, x0: float, x1: float, z: float, face: String) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.18, 0.24, 0.3)
	glass.metallic = 0.6
	glass.roughness = 0.08
	var g := B.mesh(root, B.boxm(Vector3(x1 - x0 - 0.4, 2.4, 0.06)), Vector3((x0 + x1) / 2.0, 2.0, z - 0.04), Color.BLACK)
	g.material_override = glass
	for k in int((x1 - x0 - 0.4) / 1.5) + 1:
		B.mesh(root, B.boxm(Vector3(0.1, 2.5, 0.08)), Vector3(x0 + 0.2 + k * 1.5, 2.0, z - 0.08), FRAME)
	for y in [0.8, 2.55, 3.2]:
		B.mesh(root, B.boxm(Vector3(x1 - x0 - 0.3, 0.1, 0.09)), Vector3((x0 + x1) / 2.0, y, z - 0.08), FRAME)
	B.mesh(root, B.boxm(Vector3(x1 - x0 - 0.3, 0.12, 0.6)), Vector3((x0 + x1) / 2.0, 3.45, z - 0.3), ROOF)  # räystäslista


## Kahden kerroksen lasierkkeri länsipäädyssä (x = 0, kohta z), valkoiset puitteet ristikkona, ulkonema 0,9 m -x:ään.
static func _bay(root: Node3D, z: float, x: float) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.14, 0.2, 0.26)
	glass.metallic = 0.6
	glass.roughness = 0.08
	var w := 2.8
	var d := 0.9
	B.mesh(root, B.boxm(Vector3(d + 0.1, 0.25, w + 0.2)), Vector3(x - d / 2.0, 0.85, z), YEL.darkened(0.15))
	var g := B.mesh(root, B.boxm(Vector3(d, 5.8, w)), Vector3(x - d / 2.0, 3.9, z), Color.BLACK)
	g.material_override = glass
	for k in 4:
		B.mesh(root, B.boxm(Vector3(0.08, 5.8, 0.08)), Vector3(x - d - 0.02, 3.9, z - w / 2.0 + k * w / 3.0), FRAME)
	for y in [1.0, 2.5, 3.9, 5.4, 6.8]:
		B.mesh(root, B.boxm(Vector3(0.08, 0.08, w + 0.05)), Vector3(x - d - 0.02, y, z), FRAME)
		for s in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(d, 0.08, 0.08)), Vector3(x - d / 2.0, y, z + s * w / 2.0), FRAME)
	B.mesh(root, B.boxm(Vector3(d + 0.3, 0.2, w + 0.4)), Vector3(x - d / 2.0, 6.9, z), ROOF)


## Ullakkolappeen ikkuna: punainen pieni harjakattoinen lape, tumma säleikkö (kuvissa katon keskellä).
static func _dormer(root: Node3D, x: float, y: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(x, y, 3.2)
	root.add_child(n)
	B.mesh(n, B.boxm(Vector3(2.4, 1.4, 2.4)), Vector3(0, 0, 0), RED.darkened(0.1))
	B.mesh(n, B.boxm(Vector3(1.6, 0.9, 0.06)), Vector3(0, -0.05, -1.22), Color(0.12, 0.11, 0.1))
	for k in 4:
		B.mesh(n, B.boxm(Vector3(1.5, 0.05, 0.08)), Vector3(0, -0.4 + k * 0.25, -1.26), RED.darkened(0.3))
	var pm := PrismMesh.new()
	pm.size = Vector3(2.9, 0.9, 2.8)
	B.mesh(n, pm, Vector3(0, 1.15, 0.1), ROOF)


# --- Sisäänkäynti ja piha ------------------------------------------------------------------------------------------

## Valkoinen tasakatos kahdella pilarilla, punaiset lasiovet, portaat ja punakaiteinen luiska. Palauttaa oven edustan.
static func _entrance(root: Node3D) -> Vector3:
	var dx := 9.0
	B.mesh(root, B.boxm(Vector3(6.0, 0.28, 3.2)), Vector3(dx, 3.25, -1.6), FRAME)
	for s in [-1.0, 1.0]:
		B.mesh(root, B.cyl(0.1, 0.1, 3.1, 10), Vector3(dx + s * 2.7, 1.6, -3.0), FRAME)
	B.mesh(root, B.boxm(Vector3(2.6, 2.6, 0.1)), Vector3(dx, 1.95, -0.05), FRAME)
	for s in [-1.0, 1.0]:
		var leaf := B.mesh(root, B.boxm(Vector3(1.1, 2.3, 0.08)), Vector3(dx + s * 0.6, 1.85, -0.1), RED)
		var gl := B.mesh(leaf, B.boxm(Vector3(0.75, 1.7, 0.04)), Vector3(0, 0.1, -0.03), Color(0.15, 0.2, 0.26))
		gl.material_override = B.mat(Color(0.15, 0.2, 0.26))
		B.mesh(leaf, B.boxm(Vector3(0.06, 0.4, 0.06)), Vector3(-s * 0.4, 0.0, -0.08), Color(0.8, 0.8, 0.8))
	for k in 3:  # portaat
		B.mesh(root, B.boxm(Vector3(3.2, 0.2, 0.4)), Vector3(dx, 0.1 + k * 0.2, -1.4 + k * 0.4), Color(0.6, 0.59, 0.57))
	B.mesh(root, B.boxm(Vector3(3.4, 0.62, 1.0)), Vector3(dx, 0.31, -0.5), Color(0.6, 0.59, 0.57))
	# Luiska vasemmalle seinän viertä (punainen kaide).
	var ramp := B.mesh(root, B.boxm(Vector3(7.0, 0.15, 1.4)), Vector3(dx + 5.3, 0.33, -0.8), Color(0.58, 0.57, 0.55))
	ramp.rotation.z = atan2(-0.6, 7.0)
	for k in 8:
		var px := dx + 1.9 + k * 1.0
		var py := 0.62 - (px - dx - 1.8) * 0.6 / 7.0
		B.mesh(root, B.cyl(0.03, 0.03, 0.9, 6), Vector3(px, py + 0.45, -1.5), RED)
	B.tube(root, Vector3(dx + 1.8, 1.52, -1.5), Vector3(dx + 8.8, 0.92, -1.5), 0.035, RED)
	return Vector3(dx, 0.0, -2.6)


## Asfalttialue r (talon kehyksessä) maanpintaan sovitettuna, reunoissa helma maan sisään. gy(x, z) = maan korkeus talon kehyksessä.
static func _asfaltti(v: Node3D, root: Node3D, r: Rect2, gy: Callable) -> void:
	var nx := ceili(r.size.x)
	var nz := ceili(r.size.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var piste := func(i: int, j: int) -> Vector3:
		var x := r.position.x + r.size.x * clampi(i, 0, nx) / nx
		var z := r.position.y + r.size.y * clampi(j, 0, nz) / nz
		return Vector3(x, float(gy.call(x, z)) + (0.05 if i == clampi(i, 0, nx) and j == clampi(j, 0, nz) else -0.25), z)
	for i in range(-1, nx + 1):
		for j in range(-1, nz + 1):
			var a: Vector3 = piste.call(i, j)
			var c: Vector3 = piste.call(i + 1, j + 1)
			for q: Vector3 in [a, piste.call(i + 1, j), c, a, c, piste.call(i, j + 1)]:
				st.add_vertex(q)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Asfaltti"
	mi.mesh = st.commit()
	mi.material_override = v.call("_surf_mat", "asphalt")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Piha: asfaltti kääntöympyrineen edessä, kyltti, palloreunaiset valaisimet, lipputanko, pensaat ja parkki korkean osan
## edessä (käyttäjän kuva). Puut pois pohjan ja pihan kohdalta.
static func _yard(v: Node3D, root: Node3D) -> void:
	var gy := func(x: float, z: float) -> float:
		var w := to_world(x, z)
		return v.h(w.x, w.y) - root.position.y
	# Asfaltti: yksi pinta kumpaakin aluetta kohden, metrin ruuduissa maata seuraten (tasaisissa laatoissa oli rakoja ja portaita).
	for r: Rect2 in [Rect2(-1.0, -11.5, 29.0, 9.3), Rect2(6.9, -2.2, 4.2, 0.7), Rect2(-13.5, 9.0, 13.2, 24.5)]:
		_asfaltti(v, root, r, gy)
	# Kääntöympyrän saareke: betoninen reunakivi, kupera nurmi ja kesäkukat.
	var keski := Vector3(6.0, gy.call(6.0, -7.0) + 0.02, -7.0)
	var reuna := Muoto.new()
	reuna.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(2.66, -0.3), Vector2(2.66, 0.13), Vector2(2.64, 0.155), Vector2(2.61, 0.165), Vector2(2.52, 0.165), Vector2(2.52, -0.1)], B.mat(Color(0.56, 0.555, 0.53)), 64, 30.0)
	reuna.solmu(root, "Reunakivi").position = keski
	var nurmi := Muoto.new()
	nurmi.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(2.53, 0.12), Vector2(2.2, 0.17), Vector2(1.6, 0.225), Vector2(0.9, 0.25), Vector2(0.0, 0.26)], v.call("_ground_mat", Color(0.26, 0.4, 0.14), Color(0.38, 0.5, 0.2), 0.3, 1.2), 48, 60.0)
	var nm := nurmi.solmu(root, "Saareke")
	nm.position = keski
	nm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kukat := TorinTavarat.kukkapenkki(Vector2(2.2, 1.1), "puna")
	kukat.position = keski + Vector3(0, 0.16, 0)
	root.add_child(kukat)
	# Kyltti VAALA KUNNANTALO VAALANTIE 14 kunnanvaakunoin (Ylen kuva): valkoinen levy kahdella tolpalla.
	var sp := Vector3(24.0, gy.call(24.0, -12.5), -12.5)
	var sign := B.sign_plate(root, "VAALA\nKUNNANTALO\nVAALANTIE 14", Color(0.95, 0.95, 0.93), Color(0.08, 0.08, 0.15), 0.32, 46,
		Color(0.6, 0.6, 0.62), "antiikva", {"laji": Kyltit.EMALI, "otsikko": true})
	sign.position = sp + Vector3(0, 1.6, 0)
	sign.rotation.y = PI  # teksti tielle (-z)
	var sw: float = sign.get_meta("width")
	for s in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.08, 2.3, 0.08)), sp + Vector3(s * (sw / 2.0 + 0.05), 1.15, 0), Color(0.6, 0.6, 0.62))
	# Vaakuna ylärivin VAALA-sanan vasemmalle (tieltä katsoen).
	var crest := B.mesh(sign, B.boxm(Vector3(0.26, 0.32, 0.03)), Vector3(-0.8, 0.33, 0.035), Color(0.8, 0.1, 0.12))
	B.mesh(crest, B.boxm(Vector3(0.12, 0.15, 0.02)), Vector3(0, 0.04, 0.02), Color(0.95, 0.95, 0.95))
	for k in 2:
		B.mesh(root, B.boxm(Vector3(1.0, 0.4, 0.6)), sp + Vector3(-1.2 + k * 2.4, 0.2, 0.6), Color(0.25, 0.4, 0.2))
	# Pallovalaisimet ja lipputanko.
	for lp: Vector2 in [Vector2(1.0, -11.0), Vector2(13.0, -12.0), Vector2(30.0, -3.0)]:
		var y0: float = gy.call(lp.x, lp.y)
		B.mesh(root, B.cyl(0.05, 0.07, 3.8, 8), Vector3(lp.x, y0 + 1.9, lp.y), Color(0.25, 0.25, 0.27))
		B.mesh(root, B.sphere(0.25, 10), Vector3(lp.x, y0 + 3.95, lp.y), Color.WHITE).material_override = B.unshaded(Color(1.0, 0.97, 0.88))
	B.mesh(root, B.cyl(0.06, 0.09, 10.0, 8), Vector3(-1.5, gy.call(-1.5, -3.0) + 5.0, -3.0), Color(0.88, 0.88, 0.88))
	# Pensasrivi julkisivun edessä (kuvassa matala aidanne erkkerin edessä).
	for k in 6:
		var bx := 0.6 + k * 1.1
		var b := B.mesh(root, B.sphere(0.55, 8), Vector3(bx, gy.call(bx, -1.5) + 0.35, -1.6), Color(0.22, 0.32, 0.17))
		b.scale = Vector3(1.2, 0.75, 0.9)
	# Parkissa muutama auto korkean osan edessä.
	var cols := [Color(0.75, 0.75, 0.78), Color(0.12, 0.16, 0.3), Color(0.55, 0.1, 0.1)]
	for k in 3:
		var cz := 16.0 + k * 3.0
		B.parked_car(root, Vector3(-4.0, gy.call(-4.0, cz), cz), 90.0, cols[k])
	# Puut pois.
	var clear := PackedVector2Array()
	for c in [Vector2(-14.0, -13.0), Vector2(53.0, -13.0), Vector2(53.0, 37.0), Vector2(-14.0, 37.0)]:
		clear.append(to_world(c.x, c.y))
	v.call("clear_trees_poly", clear)


# --- Seinät ja katot (SurfaceTool, julkisivu- ja kattovarjostin) ---------------------------------------------------

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color, kind: float) -> void:
	for p in [a, b, c, a, c, d]:
		st.set_color(Color(col.r, col.g, col.b, kind))
		st.set_normal(n)
		st.set_uv(Vector2(0.7, 3.0))  # sokkeli 0,7 m, kerroskorkeus 3 m (facade.gdshader)
		st.add_vertex(p)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, kind: float) -> void:
	for p in [a, b, c]:
		st.set_color(Color(col.r, col.g, col.b, kind))
		st.set_normal(n)
		st.set_uv(Vector2(0.7, 3.0))
		st.add_vertex(p)


## kind: julkisivuvarjostimen materiaali (0,25 rappaus, 0,5 tiili, 1,0 vaakapaneeli).
static func _wall_box(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, col: Color, kind := 0.25) -> void:
	_quad(st, Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y1, z0), Vector3(0, 0, -1), col, kind)
	_quad(st, Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(0, 0, 1), col, kind)
	_quad(st, Vector3(x0, y0, z1), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(-1, 0, 0), col, kind)
	_quad(st, Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(1, 0, 0), col, kind)


## Aumakatto: harja pitkän sivun suuntaan, räystäät o:n verran ulkona.
static func _hip_roof(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, ye: float, yr: float, o: float) -> void:
	var a := Vector3(x0 - o, ye, z0 - o)
	var b := Vector3(x1 + o, ye, z0 - o)
	var c := Vector3(x1 + o, ye, z1 + o)
	var d := Vector3(x0 - o, ye, z1 + o)
	var along_x := (x1 - x0) >= (z1 - z0)
	var half := ((z1 - z0) if along_x else (x1 - x0)) / 2.0 + o
	var r0: Vector3
	var r1: Vector3
	if along_x:
		r0 = Vector3(x0 - o + half, yr, (z0 + z1) / 2.0)
		r1 = Vector3(x1 + o - half, yr, (z0 + z1) / 2.0)
		var s := Vector3(0, half, -(yr - ye)).normalized()
		_quad(st, a, b, r1, r0, s, ROOF, 0.5)
		_quad(st, c, d, r0, r1, Vector3(0, s.y, -s.z), ROOF, 0.5)
		var e := Vector3(-(yr - ye), half, 0).normalized()
		_tri(st, d, a, r0, e, ROOF, 0.5)
		_tri(st, b, c, r1, Vector3(-e.x, e.y, 0), ROOF, 0.5)
	else:
		r0 = Vector3((x0 + x1) / 2.0, yr, z0 - o + half)
		r1 = Vector3((x0 + x1) / 2.0, yr, z1 + o - half)
		var s := Vector3(-(yr - ye), half, 0).normalized()
		_quad(st, d, a, r0, r1, s, ROOF, 0.5)
		_quad(st, b, c, r1, r0, Vector3(-s.x, s.y, 0), ROOF, 0.5)
		var e := Vector3(0, half, -(yr - ye)).normalized()
		_tri(st, a, b, r0, e, ROOF, 0.5)
		_tri(st, c, d, r1, Vector3(0, e.y, -e.z), ROOF, 0.5)
	_quad(st, a, d, c, b, Vector3.DOWN, ROOF.darkened(0.5), 0.0)  # räystään alapinta


## Harjakatto harja x-suunnassa, päätykolmiot molemmissa päissä seinämeshiin.
static func _gable_roof_x(st: SurfaceTool, walls: SurfaceTool, x0: float, x1: float, z0: float, z1: float, ye: float, yr: float,
		o: float, wall_col: Color, roof_col := ROOF, roof_kind := 0.5, wall_kind := 0.25) -> void:
	var zm := (z0 + z1) / 2.0
	var hd := (z1 - z0) / 2.0
	var rise := (yr - ye) * (hd + o) / hd
	var yl := yr - rise
	var nf := Vector3(0, hd, -(yr - ye)).normalized()
	_quad(st, Vector3(x0 - o, yl, z0 - o), Vector3(x1 + o, yl, z0 - o), Vector3(x1 + o, yr, zm), Vector3(x0 - o, yr, zm), nf, roof_col, roof_kind)
	_quad(st, Vector3(x1 + o, yl, z1 + o), Vector3(x0 - o, yl, z1 + o), Vector3(x0 - o, yr, zm), Vector3(x1 + o, yr, zm), Vector3(0, nf.y, -nf.z), roof_col, roof_kind)
	_tri(walls, Vector3(x0, ye, z1), Vector3(x0, ye, z0), Vector3(x0, yr, zm), Vector3(-1, 0, 0), wall_col, wall_kind)
	_tri(walls, Vector3(x1, ye, z0), Vector3(x1, ye, z1), Vector3(x1, yr, zm), Vector3(1, 0, 0), wall_col, wall_kind)


## Harjakatto harja z-suunnassa ja päätykolmiot seinämeshiin. front_only: vain etupääty (päätyosa etuosan katolla).
static func _gable_roof_z(st: SurfaceTool, walls: SurfaceTool, x0: float, x1: float, z0: float, z1: float, ye: float, yr: float,
		o: float, wall_col: Color, front_only := false, roof_col := ROOF, roof_kind := 0.5, wall_kind := 0.25) -> void:
	var xm := (x0 + x1) / 2.0
	var hw := (x1 - x0) / 2.0 + o
	var rise := (yr - ye) * hw / ((x1 - x0) / 2.0)
	var ze0 := z0 - o
	var ze1 := z1 + o
	var yl := yr - rise  # räystään korkeus ulkonemassa
	var nl := Vector3(-(yr - ye), (x1 - x0) / 2.0, 0).normalized()
	_quad(st, Vector3(x0 - o, yl, ze1), Vector3(x0 - o, yl, ze0), Vector3(xm, yr, ze0), Vector3(xm, yr, ze1), nl, roof_col, roof_kind)
	_quad(st, Vector3(x1 + o, yl, ze0), Vector3(x1 + o, yl, ze1), Vector3(xm, yr, ze1), Vector3(xm, yr, ze0), Vector3(-nl.x, nl.y, 0), roof_col, roof_kind)
	_tri(walls, Vector3(x0, ye, z0), Vector3(x1, ye, z0), Vector3(xm, yr, z0), Vector3(0, 0, -1), wall_col, wall_kind)
	if front_only:
		_quad(walls, Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(x1, ye, z0), Vector3(x0, ye, z0), Vector3(0, 0, -1), wall_col, 0.25)
		_quad(walls, Vector3(x0, 0.0, z1), Vector3(x0, 0.0, z0), Vector3(x0, ye, z0), Vector3(x0, ye, z1), Vector3(-1, 0, 0), wall_col, 0.25)
		_quad(walls, Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(x1, ye, z1), Vector3(x1, ye, z0), Vector3(1, 0, 0), wall_col, 0.25)
	else:
		_tri(walls, Vector3(x1, ye, z1), Vector3(x0, ye, z1), Vector3(xm, yr, z1), Vector3(0, 0, 1), wall_col, wall_kind)
