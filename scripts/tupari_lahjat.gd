extends RefCounted
## Tuparilahjat (rikos/porukka_tuparit.gd, kamppa_interior.gd set_lahjat): Esan hirvensarvet kilvessä ja Jonin lattialamppu,
## jonka jalka on Sandels-laatikko, varsi vanha rautaseiska ja varjostin Esan flanellipaidan hiha.
## Seinäesine: origo seinän pinnassa, +Z huoneeseen. Lattiaesine: origo lattiassa.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const Looks := preload("res://scripts/looks.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")

## Paikat kämpittäin: sarvet [paikka seinällä], lamppu [paikka lattialla].
const PAIKAT := {
	"kiertotie": {"sarvet": Vector3(-2.06, 1.98, -2.3), "lamppu": Vector3(-2.68, 0, 1.12)},
	"gasthaus": {"sarvet": Vector3(-1.5, 2.05, -2.0), "lamppu": Vector3(-2.12, 0, 0.42)},
	"asema": {"sarvet": Vector3(-1.16, 1.86, -2.6), "lamppu": Vector3(-2.3, 0, 0.62)},
	"talo": {"sarvet": Vector3(-3.1, 1.75, -2.8), "lamppu": Vector3(0.02, 0, 0.95)},
	"kerrostalo": {"sarvet": Vector3(-2.45, 2.0, -2.4), "lamppu": Vector3(-2.86, 0, 1.3)},
}


## Pahviin tai kylttiin painettu teksti ilman ääriviivaa (B.label tekee pienestä tekstistä puuroa). korkeus = rivin korkeus metreinä.
static func painatus(parent: Node3D, teksti: String, pos: Vector3, korkeus: float, vari: Color) -> Label3D:
	var l := Label3D.new()
	l.text = teksti
	l.font = B.sys_font(PackedStringArray(["Helvetica", "Arial", "Liberation Sans"]), 800)
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = korkeus / 64.0
	l.modulate = vari
	l.shaded = true
	l.double_sided = false
	l.position = pos
	parent.add_child(l)
	return l


static func _luu(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	return m


## Hirven lapiosarvet tammikilvessä: molemmin puolin varsi, kourumainen lapio ja piikit, keskellä kallonluu. Jonin lisäys: hohtava
## golfpallo oikeassa lapiossa.
static func sarvet() -> Node3D:
	var n := Node3D.new()
	n.name = "Sarvet"
	var tammi := K.puu(Color(0.36, 0.22, 0.12), 1)
	var kilpi := MeshInstance3D.new()
	kilpi.mesh = B.boxm(Vector3(0.2, 0.2, 0.024))
	kilpi.material_override = tammi
	kilpi.position = Vector3(0, 0.0, 0.012)
	n.add_child(kilpi)
	var karki := MeshInstance3D.new()  # kilven suippo alaosa
	karki.mesh = B.boxm(Vector3(0.142, 0.142, 0.0236))
	karki.material_override = tammi
	karki.rotation_degrees.z = 45.0
	karki.position = Vector3(0, -0.1, 0.012)
	n.add_child(karki)
	var luu := _luu(Color(0.83, 0.76, 0.62))
	var sarvi := _luu(Color(0.56, 0.42, 0.28))
	var kallo := MeshInstance3D.new()
	kallo.mesh = B.sphere(0.5, 16)
	kallo.scale = Vector3(0.1, 0.13, 0.07)
	kallo.material_override = luu
	kallo.position = Vector3(0, 0.0, 0.04)
	n.add_child(kallo)
	var laatta := B.mesh(n, B.boxm(Vector3(0.075, 0.022, 0.003)), Vector3(0, -0.125, 0.025), Color(0.8, 0.65, 0.3))
	laatta.name = "Laatta"
	for s: float in [-1.0, 1.0]:
		var p0 := Vector3(s * 0.035, 0.04, 0.055)
		var p1 := Vector3(s * 0.13, 0.055, 0.1)
		var p2 := Vector3(s * 0.2, 0.1, 0.12)
		K.putki(n, p0, p1, 0.019, sarvi, 10)
		K.putki(n, p1, p2, 0.0175, sarvi, 10)
		for q: Vector3 in [p1, p2]:
			var niv := MeshInstance3D.new()
			niv.mesh = B.sphere(0.019, 10)
			niv.material_override = sarvi
			niv.position = q
			n.add_child(niv)
		var lapio := MeshInstance3D.new()
		lapio.mesh = _lapio(s)
		lapio.material_override = sarvi
		lapio.position = p2
		n.add_child(lapio)
		# Piikit lapion ulkoreunasta: kaartuvat ylös ja eteen, kärjet kuluneet vaaleiksi.
		for k in 6:
			var u: float = [0.16, 0.34, 0.52, 0.7, 0.86, 1.0][k]
			var juuri := p2 + _lapio_piste(s, u, 0.93)
			var ulos := (_lapio_piste(s, u, 1.0) - _lapio_piste(s, u, 0.6)).normalized()
			if k == 5:  # ylin piikki jatkaa lapion akselia
				juuri = p2 + _lapio_piste(s, 0.97, 0.0)
				ulos = (_lapio_piste(s, 1.0, 0.0) - _lapio_piste(s, 0.88, 0.0)).normalized()
			var pit: float = [0.09, 0.125, 0.14, 0.13, 0.115, 0.085][k]
			_kaaripiikki(n, juuri - ulos * 0.012, ulos, pit, 0.0145, sarvi, luu)
		_kaaripiikki(n, p1 + Vector3(0, -0.004, 0.006), Vector3(s * 0.2, -0.12, 1.0).normalized(), 0.13, 0.014, sarvi, luu)  # silmäpiikki eteen
	var pallo: Node3D = Mallit.pallo(1.0)
	pallo.position = Vector3(0.2, 0.1, 0.12) + _lapio_piste(1.0, 0.42, 0.0) + _lapio_normaali(1.0, 0.42) * 0.03
	n.add_child(pallo)
	return n


## Lapion pinnan piste: u = tyvestä kärkeen 0..1, v = sisäreunasta ulkoreunaan -1..1. Akseli kaartuu ulos ja ylös, ja lapio on
## kourumainen (reunat eteen). s = puoli (-1 vasen, 1 oikea).
static func _lapio_piste(s: float, u: float, v: float) -> Vector3:
	var akseli := Vector2(0.115 * sin(u * 1.25), 0.235 * u + 0.02 * u * u)
	var suunta := Vector2(0.115 * 1.25 * cos(u * 1.25), 0.235 + 0.04 * u).normalized()
	var lev := lerpf(0.016, 0.082, smoothstep(0.0, 0.42, u)) * (1.0 - 0.62 * smoothstep(0.62, 1.0, u) * smoothstep(0.62, 1.0, u))
	var sivu := Vector2(suunta.y, -suunta.x) * (v * lev + 0.014 * sin(u * PI))
	var p := akseli + sivu
	return Vector3(s * p.x, p.y, 0.05 * u + 0.034 * v * v * smoothstep(0.1, 0.5, u))


static func _lapio_normaali(s: float, u: float) -> Vector3:
	var du := _lapio_piste(s, u + 0.02, 0.0) - _lapio_piste(s, u - 0.02, 0.0)
	var dv := _lapio_piste(s, u, 0.1) - _lapio_piste(s, u, -0.1)
	var no := du.cross(dv).normalized()
	return no if no.z > 0.0 else -no


## Yksi yhtenäinen lapio: etu- ja takapinta samasta hilasta, paksuus ohenee reunoihin; pinnassa matalat pitkittäisurat.
static func _lapio(s: float) -> ArrayMesh:
	const NU := 22
	const NV := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for puoli: float in [1.0, -1.0]:
		for i in NU + 1:
			for j in NV + 1:
				var u := i / float(NU)
				var v := j / float(NV) * 2.0 - 1.0
				var p := _lapio_piste(s, u, v)
				var paks := 0.013 * sqrt(maxf(0.0, 1.0 - v * v)) * (1.0 - 0.5 * u) + 0.0014 * sin(v * 11.0 + u * 3.0) * (1.0 - v * v)
				if i == NU:
					paks *= 0.2
				st.set_smooth_group(0)
				st.add_vertex(p + _lapio_normaali(s, clampf(u, 0.02, 0.98)) * puoli * paks)
	for puoli in 2:
		var alku := puoli * (NU + 1) * (NV + 1)
		for i in NU:
			for j in NV:
				var a := alku + i * (NV + 1) + j
				var q := [a, a + 1, a + NV + 1, a + NV + 1, a + 1, a + NV + 2]
				if (puoli == 0) == (s > 0.0):
					q = [a, a + NV + 1, a + 1, a + 1, a + NV + 1, a + NV + 2]
				for t: int in q:
					st.add_index(t)
	st.generate_normals()
	return st.commit()


## Kaareva piikki: neljä ohenevaa pätkää, suunta kääntyy ylös ja eteen; viimeinen pätkä on vaalea kärki.
static func _kaaripiikki(n: Node3D, a: Vector3, d: Vector3, pit: float, r: float, m: Material, karki: Material) -> void:
	var p := a
	var suunta := d
	const OSIA := 5
	for k in OSIA:
		var r0 := r * pow(1.0 - k / float(OSIA), 0.8)
		var r1 := maxf(0.0012, r * pow(1.0 - (k + 1) / float(OSIA), 0.8))
		var mi := MeshInstance3D.new()
		mi.mesh = B.cyl(r1, r0, pit / OSIA, 12)
		mi.material_override = karki if k == OSIA - 1 else m
		var ax := Vector3.UP.cross(suunta)
		mi.basis = Basis(ax.normalized(), Vector3.UP.angle_to(suunta)) if ax.length() > 0.001 else Basis()
		mi.position = p + suunta * pit / OSIA * 0.5
		n.add_child(mi)
		p += suunta * pit / OSIA * 0.985
		suunta = (suunta + Vector3(0, 0.13, 0.07)).normalized()


## Lattialamppu 1,32 m. Valo palaa aina: juhlavalo yöllä, lukuvalo päivällä.
static func lamppu() -> Node3D:
	var n := Node3D.new()
	n.name = "Sandelslamppu"
	var h := 0.27
	B.mesh(n, B.boxm(Vector3(0.38, h, 0.27)), Vector3(0, h / 2.0, 0), Looks.SANDELS_BOX)
	B.mesh(n, B.boxm(Vector3(0.384, 0.05, 0.274)), Vector3(0, h * 0.72, 0), Looks.SANDELS_GOLD)
	for s: float in [-1.0, 1.0]:
		painatus(n, "SANDELS", Vector3(0, h * 0.36, s * 0.1365), 0.075, Looks.SANDELS_INK).rotation.y = 0.0 if s > 0.0 else PI
		B.mesh(n, B.boxm(Vector3(0.003, 0.03, 0.09)), Vector3(s * 0.1905, h * 0.86, 0), Color(0.12, 0.08, 0.05))  # kantokahvan aukko
	B.mesh(n, B.boxm(Vector3(0.05, 0.004, 0.274)), Vector3(0, h + 0.001, 0), Color(0.72, 0.56, 0.36))  # teippisauma
	# Varsi: rautaseiska ylösalaisin, ote laatikon sisällä ja lapa varjostimen yllä.
	var maila: Node3D = Mallit.maila("rauta")
	n.add_child(maila)
	var ala: float = Mallit.MAILAT.rauta.ala
	maila.rotation = Vector3(PI, 0, 0)
	maila.position = Vector3(0, h + 0.10, 0)
	maila.scale = Vector3(1, 1.18, 1)
	var y := h + 0.1 + ala * 1.18 - 0.16  # varjostimen keskikohta
	var hiha := MeshInstance3D.new()
	hiha.mesh = B.cyl(0.085, 0.165, 0.23, 28)
	hiha.material_override = _ruutu()
	hiha.position = Vector3(0, y, 0)
	n.add_child(hiha)
	B.mesh(n, B.cyl(0.0875, 0.0875, 0.018, 28), Vector3(0, y + 0.108, 0), Color(0.16, 0.25, 0.14))  # kalvosin
	for k in 2:
		B.mesh(n, B.cyl(0.006, 0.006, 0.004, 10), Vector3(0.0, y + 0.108, 0.0885) + Vector3(0.016 * k - 0.008, 0, 0), Color(0.92, 0.9, 0.84), Vector3(90, 0, 0))
	var pohja := B.mesh(n, B.cyl(0.158, 0.158, 0.003, 28), Vector3(0, y - 0.113, 0), Color.WHITE)
	pohja.material_override = K.hehku(Color(1.0, 0.84, 0.56), 1.5)
	var johto := B.mat(Color(0.12, 0.11, 0.1))
	K.putkiketju(n, [Vector3(0.02, h, -0.06), Vector3(0.05, h * 0.5, -0.142), Vector3(0.09, 0.008, -0.2), Vector3(0.3, 0.006, -0.26)], 0.004, johto, 6)
	var v := OmniLight3D.new()
	v.light_color = Color(1.0, 0.78, 0.46)
	v.light_energy = 0.55
	v.omni_range = 3.2
	v.position = Vector3(0, y - 0.18, 0)
	n.add_child(v)
	n.set_meta("korkeus", h + 0.1 + ala * 1.18)
	return n


## Esan flanellin ruutukuvio hihan pinnalle, valo kuultaa läpi.
static func _ruutu() -> StandardMaterial3D:
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var c := Color(0.24, 0.36, 0.2)
			if x % 32 < 12:
				c = c.darkened(0.38)
			if y % 32 < 12:
				c = c.darkened(0.38)
			if x % 32 == 22 or y % 32 == 22:
				c = Color(0.78, 0.74, 0.42)
			im.set_pixel(x, y, c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.uv1_scale = Vector3(5, 1.6, 1)
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission = Color(1.0, 0.8, 0.5)
	m.emission_energy_multiplier = 0.55
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Lahjat paikoilleen huoneeseen (kamppa_interior.gd _rebuild_furniture): {"sarvet", "lamppu"}.
static func aseta(parent: Node3D, variantti: String) -> Dictionary:
	var p: Dictionary = PAIKAT[variantti]
	var s := sarvet()
	s.position = p.sarvet
	parent.add_child(s)
	var l := lamppu()
	l.position = p.lamppu
	l.rotation.y = 0.35
	parent.add_child(l)
	var body := StaticBody3D.new()
	body.position = p.lamppu
	body.add_child(B.box_shape(Vector3(0.36, 1.0, 0.27), Vector3(0, 0.5, 0)))
	parent.add_child(body)
	return {"sarvet": s, "lamppu": l}
