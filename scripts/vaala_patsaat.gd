extends RefCounted
## Vaalan keskustan patsaat ja muistomerkit 1:1-kartalla (vaala.gd _build_patsaat). Paikat Wikidatasta ja OSM:stä
## (lat/lon -> pelin kehys kuten tools/vaala_lava.py to_xz), ulkoasu kuvista; lähteet docs/pelin-sisalto.md "Vaala".
## Vain ennen vuotta 2000 olleet: Laskumies (Tauno Seppänen 1984) ja muistomerkkiveturi Tk3 1112 kääntöpöydän luona.
## Ranta-Rosvo (1990) on Neittävän kartalla (mokki.gd _build_rosvo). Puuttuvat: docs/avoimet-viat.md.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")

const LAT0 := 64.5054523  # Kaisuantie 62 (sama origo kuin tie.json)
const LON0 := 26.6672225
const M_PER_DEG := 111320.0

## Laskumies, Wikidata Q136758712 (kunnantalon edustalla, Vaalantie 14).
const LASKUMIES_LL := Vector2(64.55889, 26.83820)
## Katse ja keula länteen Vaalantien suuntaisesti, kunnantalon sisäänkäyntiä kohti: vanhoissa kuvissa (Wikipedia 2022,
## hannuasikainen.fi) mies katsoo kameraan, takana idässä punainen matkustajakoti (OSM Vaalantie 16, pitkä sivu länteen)
## ja vasemmalla Vaalantie ja suojatie, eli kamera on patsaan länsipuolella. Paikka on sama kuin 90-luvulla (allas 1984,
## matkustajakoti ja männyt näkyvät myös laserissa 2022); vuonna 2025 aukio ja allas tehtiin uusiksi uuden viraston eteen.
const LASKUMIES_FACE := Vector2(-0.8129, 0.5824)
## Kääntöpöytä, OSM way 474340797 (disused:railway=turntable), keskipiste ja säde polygonista.
const KAANTOPOYTA_LL := Vector2(64.557527, 26.836696)
const KAANTOPOYTA_R := 10.1
## Vanha raide kääntöpöydältä itään (OSM way 692940279): veturi seisoo sillä keula kääntöpöytää kohti (vaunut.org-kuvat
## 2000–2020: "odottaa, että joku vääntäisi kääntöpöydän suoralle").
const RAIDE_ITA_LL := Vector2(64.557494, 26.837572)

const BRONZE := Color(0.3, 0.33, 0.27)  # vihertävä patinoitunut pronssi (kuvassa)
# Laskumiehen koskivene (veneen kehys: pohja y = 0, perä -Z).
const VENE_L := 4.3  # koko veneen pituus, josta patsaassa on peräosa
const VENE_KATKI := 0.24  # poikkileikkauksen kohta (-1 perä ... 1 keula)
const VENE_Y := 0.4  # pohja altaan pohjasta, veden pinta 0,43
const LATTIA_Y := 0.05  # sisälattia pohjan yllä
const TUHTO_Y := 0.42  # tuhdon yläpinta
const TUHTO_Z := -0.1  # miehen tuhto
const MELA_R := 0.02  # varren säde
const MELA_PAA := Vector3(-0.099, 0.868, 0.38)  # varren yläpää vatsan edessä
const MELA_LAPA := Vector3(1.105, 0.162, -0.423)  # varren alapää, josta lapa alkaa


static func to_xz(ll: Vector2) -> Vector2:
	return Vector2((ll.y - LON0) * cos(deg_to_rad(LAT0)) * M_PER_DEG, -(ll.x - LAT0) * M_PER_DEG)


static func bronze_mat(col := BRONZE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = Looks.PATSAS_METALLI
	m.roughness = Looks.PATSAS_KARHEUS
	return m


static func _bm(parent: Node3D, mesh: Mesh, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := B.mesh(parent, mesh, pos, BRONZE, rot)
	mi.material_override = bronze_mat()
	return mi


## Rakentaa patsaat vaala.gd:n kehykseen v ja palauttaa luettelon [{name, pos (Vector3), face (Vector2), r}] testeille.
static func build(v: Node3D) -> Array:
	var out: Array = []
	out.append(laskumies(v))
	out.append(tk3(v))
	out.append(ahmala(v))
	return out


# --- Ahmalan matkailuhotellin muistomerkki ----------------------------------------------------------------------------
## Ahmalan matkailuhotelli tuhoutui talvisodan pommituksessa 1940. Muistomerkki (Commons Ahmalan_matkailuhotellin_mmerkki.jpg,
## CC BY-SA 4.0, 64.556498 N 26.816854 E, Jylhämöntie / Lummantien varsi): ruosteiset lentopommin jäänteet matalan,
## osin sammaloituneen graniittilohkareen päällä: revennyt pyrstöputki repeytyneine siivekkeineen ja vinosti ylös nouseva
## kaareva kuoren kappale. Kehys: +Z = katse lähimmälle tielle (Lummantie, laskettu 2026-12: (-0,465, 0,885)).
const AHMALA_LL := Vector2(64.556498, 26.816854)
const AHMALA_FACE := Vector2(-0.4647, 0.8854)
const RUST := Color(0.42, 0.2, 0.09)


static func ahmala(v: Node3D) -> Dictionary:
	var p := to_xz(AHMALA_LL)
	var g: float = v.h(p.x, p.y)
	var root := StaticBody3D.new()
	root.name = "AhmalaMuistomerkki"
	root.position = Vector3(p.x, g, p.y)
	root.rotation.y = atan2(AHMALA_FACE.x, AHMALA_FACE.y)
	v.add_child(root)
	# Lohkare: kolme litistettyä palloa yhdessä (harmaa graniitti, jäkälälaikut), toisessa päässä sammalta.
	var stone := Color(0.36, 0.36, 0.34)  # harmaa graniitti, jäkälää (kuvassa)
	for s: Array in [[Vector3(0, 0.25, 0), Vector3(2.4, 0.95, 1.5)], [Vector3(0.7, 0.2, 0.2), Vector3(1.4, 0.75, 1.2)], [Vector3(-0.8, 0.18, -0.1), Vector3(1.3, 0.7, 1.3)]]:
		var st := B.mesh(root, B.sphere(0.5, 14), s[0], stone)
		st.scale = s[1]
	for m: Array in [[Vector3(0.9, 0.45, 0.35), Vector3(0.9, 0.35, 0.7)], [Vector3(1.1, 0.25, 0.55), Vector3(0.6, 0.4, 0.5)]]:
		var ms := B.mesh(root, B.sphere(0.5, 10), m[0], Color(0.33, 0.42, 0.12))  # sammal
		ms.scale = m[1]
	for k in 6:
		var spot := B.mesh(root, B.cyl(0.06 + 0.03 * (k % 3), 0.06 + 0.03 * (k % 3), 0.02, 8), Vector3(-0.9 + k * 0.28, 0.71 - absf(k - 2.5) * 0.03, -0.2 + 0.15 * (k % 2)), Color(0.24, 0.25, 0.23))  # jäkälälaikku
		spot.rotation.x = 0.05
	root.add_child(B.box_shape(Vector3(2.2, 0.72, 1.3), Vector3(0, 0.36, 0)))
	# Pommin jäänteet tapin päällä kiven keskellä (y 0,72 = kiven yläpinta).
	var top := 0.72
	var rust := StandardMaterial3D.new()
	rust.albedo_color = RUST
	rust.roughness = 0.95
	rust.cull_mode = BaseMaterial3D.CULL_DISABLED  # revenneet pellit näkyvät molemmin puolin
	var dark := rust.duplicate() as StandardMaterial3D
	dark.albedo_color = RUST.darkened(0.35)
	var rm := func(mesh: Mesh, pos: Vector3, rot: Vector3, mat: Material) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = pos
		mi.rotation = rot
		mi.material_override = mat
		root.add_child(mi)
		return mi
	rm.call(B.cyl(0.025, 0.025, 0.12, 8), Vector3(-0.05, top + 0.06, 0), Vector3.ZERO, dark)  # tappi
	# Pyrstöputki vaakasuorassa (akseli X), avoin pää oikealle, revennyt reuna.
	var tube := CylinderMesh.new()
	tube.top_radius = 0.16
	tube.bottom_radius = 0.19
	tube.height = 0.42
	tube.radial_segments = 16
	tube.cap_top = false
	rm.call(tube, Vector3(0.0, top + 0.3, 0), Vector3(0, 0, deg_to_rad(90)), rust)
	rm.call(B.cyl(0.13, 0.13, 0.02, 14), Vector3(0.2, top + 0.3, 0), Vector3(0, 0, deg_to_rad(90)), dark)  # sisus tumma
	# Repeytyneet siivekkeet: neljä vinoa peltiä putken ympärillä, eri kulmissa (kuvassa vääntyneet).
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var fin: MeshInstance3D = rm.call(B.boxm(Vector3(0.36, 0.3, 0.012)), Vector3(0.12, top + 0.3 + sin(a) * 0.24, cos(a) * 0.24),
			Vector3(a + 0.25 * (k % 2), 0.3 - 0.2 * k, 0.15 * (k - 1.5)), rust)
		fin.rotation.x = a
	# Kärkiosan revennyt kuori: vinosti ylös nouseva kaareva puolisylinteri (kuvassa oikealle ylös).
	var shell := CylinderMesh.new()
	shell.top_radius = 0.2
	shell.bottom_radius = 0.22
	shell.height = 0.7
	shell.radial_segments = 10
	shell.cap_top = false
	shell.cap_bottom = false
	var sh: MeshInstance3D = rm.call(shell, Vector3(-0.45, top + 0.5, 0.05), Vector3(0, 0.0, deg_to_rad(-55)), rust)
	sh.scale = Vector3(0.6, 0.7, 0.3)  # litistynyt, revennyt kuori (kuvassa n. puolet kiven pituudesta)
	rm.call(B.boxm(Vector3(0.3, 0.012, 0.22)), Vector3(-0.22, top + 0.38, 0.02), Vector3(0, 0, deg_to_rad(-30)), dark)  # liitospelti
	_clear_trees(v, p, 3.0)
	return {"name": "Ahmala", "pos": Vector3(p.x, g, p.y), "face": AHMALA_FACE, "r": 2.0}


# --- Laskumies -----------------------------------------------------------------------------------------------------
## Laskumies (Tauno Seppänen 1984): pronssinen koskenlaskija lätsässä istuu koskiveneen perätuhdolla melo kainalossa,
## vene pyöreässä kuivakiviseinäisessä altaassa (halk. n. 5,4 m, seinä n. 0,7 m), jossa on vettä. Kehys: +Z = veneen
## keula ja miehen katse (kunnanvirastolle päin).
static func laskumies(v: Node3D) -> Dictionary:
	var p := to_xz(LASKUMIES_LL)
	var face := LASKUMIES_FACE
	var g: float = v.h(p.x, p.y)
	var root := StaticBody3D.new()
	root.name = "Laskumies"
	root.position = Vector3(p.x, g, p.y)
	root.rotation.y = atan2(face.x, face.y)
	v.add_child(root)
	var r_out := 2.7
	root.add_child(B.box_shape(Vector3(r_out * 2.0, 0.8, r_out * 2.0), Vector3(0, 0.4, 0)))
	# Allas: kaksi kerrosta epäsäännöllisiä graniittilohkareita ja litteät kannet, harmaa-punertava vaihtelu.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	for course in 3:
		var n := 22 if course < 2 else 26
		var y0 := 0.0 if course == 0 else (0.3 if course == 1 else 0.58)
		var hgt := 0.32 if course < 2 else 0.16
		for k in n:
			var a := TAU * (k + (0.5 if course == 1 else 0.0) + rng.randf_range(-0.12, 0.12)) / n
			var rr := r_out - 0.28 + rng.randf_range(-0.06, 0.06)
			var len := TAU * rr / n * rng.randf_range(0.9, 1.08)
			var sz := Vector3(len, hgt * rng.randf_range(0.85, 1.15), 0.5 * rng.randf_range(0.85, 1.1))
			var shade := rng.randf_range(-0.07, 0.07)
			var col := Color(0.56 + shade + rng.randf_range(0.0, 0.05), 0.52 + shade, 0.5 + shade)
			B.mesh(root, B.boxm(sz), Vector3(cos(a) * rr, y0 + sz.y / 2.0, sin(a) * rr), col,
				Vector3(rng.randf_range(-4, 4), -rad_to_deg(a) + 90.0, rng.randf_range(-5, 5)))
	# Sammal lohkareiden saumoissa (kuvassa vihreää): pieniä litteitä läikkiä yläreunalla.
	for k in 18:
		var a := rng.randf() * TAU
		var moss := B.mesh(root, B.sphere(0.12, 6), Vector3(cos(a) * (r_out - 0.3), 0.74, sin(a) * (r_out - 0.3)), Color(0.33, 0.4, 0.18))
		moss.scale = Vector3(1.4, 0.25, 1.0)
	# Vesi (tumma, kiiltävä) ja pohja.
	B.mesh(root, B.cyl(r_out - 0.5, r_out - 0.5, 0.04, 28), Vector3(0, 0.06, 0), Color(0.2, 0.18, 0.15))
	var water := B.mesh(root, B.cyl(r_out - 0.48, r_out - 0.48, 0.02, 28), Vector3(0, 0.42, 0), Color(0.12, 0.16, 0.16))
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.1, 0.14, 0.15)
	wm.metallic = 0.3
	wm.roughness = 0.05
	water.material_override = wm
	# Vene hieman vinossa altaassa: patsaassa on vain veneen peräosa, poikki miehen jalkojen edestä, ja pohja on vedenpinnassa.
	var boat := Node3D.new()
	boat.name = "Koskivene"
	boat.rotation.y = deg_to_rad(-18.0)
	boat.position = Vector3(0, VENE_Y, 0) + boat.basis * Vector3(-0.2, 0, 0.8)
	root.add_child(boat)
	var hull := MeshInstance3D.new()
	hull.mesh = _boat_hull(VENE_L, VENE_KATKI)
	var hm := bronze_mat()
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull.material_override = hm
	boat.add_child(hull)
	# Tuhdot, laitojen reunalistat ja pystyyn nouseva perätappi.
	for tz: float in [-1.3, TUHTO_Z]:
		_bm(boat, B.boxm(Vector3(_boat_half(tz / (VENE_L / 2.0)).x * 2.0 - 0.03, 0.04, 0.26)), Vector3(0, TUHTO_Y - 0.02, tz))
	for sx: float in [-1.0, 1.0]:
		var ed := Vector3.INF
		for k in 13:
			var tt := lerpf(-1.0, VENE_KATKI, k / 12.0)
			var c := Vector3(sx * _boat_half(tt).x, _boat_top(tt), tt * VENE_L / 2.0)
			if ed != Vector3.INF:
				B.tube(boat, ed, c, 0.018, BRONZE).material_override = bronze_mat()
			ed = c
	_bm(boat, B.boxm(Vector3(0.05, 0.42, 0.07)), Vector3(0, _boat_top(-1.0) + 0.02, -VENE_L / 2.0), Vector3(-14, 0, 0))
	# Laskumies: oikea 3D-hahmo pronssina tuhdolla, katse veneen katkaistuun päähän (+Z), koppalakki päässä.
	var fig := Looks.make(boat, {"shirt": BRONZE, "pants": BRONZE, "shoes": BRONZE, "hair_color": BRONZE, "skin": BRONZE,
		"mpfb_shirt": "long", "fit_shirt": 1.6, "shoe": "kumisaapas", "hair": "Hair_Buzzed", "height": 1.8, "bulk": 0.25})
	fig.play("Sitting_Idle", 0.0)
	Pose.seat(fig, Vector3(0, 0, 1), Vector3(0, TUHTO_Y, TUHTO_Z))
	fig.anim.advance(0.4)
	fig.anim.speed_scale = 0.0
	Lakit.koppalakki(fig, "laskumies", 0.09)
	fig.set_override("spine_02", Vector3.RIGHT, 0.1)  # selkä suoremmaksi ja katse eteen koskeen, ei syliin
	fig.set_override("Head", Vector3.RIGHT, 0.3)
	# Mela: varsi vatsan edestä vasemman kyljen ohi laidan yli viistosti taakse, lapa vedessä (kuvassa).
	var suunta := (MELA_LAPA - MELA_PAA).normalized()
	var vasen := MELA_PAA + suunta * 0.36
	var paa := MELA_PAA
	var lapa := MELA_LAPA
	B.tube(boat, paa, lapa, MELA_R, BRONZE).material_override = bronze_mat()
	var levy := MeshInstance3D.new()
	levy.mesh = B.boxm(Vector3(0.17, 0.022, 0.6))
	levy.material_override = bronze_mat()
	levy.transform = Transform3D(Basis.looking_at(suunta, Vector3.UP), lapa + suunta * 0.24)
	boat.add_child(levy)
	Looks.pronssiksi(fig, BRONZE)
	_laskumies_asento(fig, vasen, suunta, LATTIA_Y)
	# Asento vasta, kun luusto on päivittynyt puussa (kuten linja_auto.gd): pakarat tuhdon pintaan, jalat pohjaan, kädet varrelle.
	var settle := func() -> void:
		for i in 3:
			await fig.get_tree().process_frame
		if is_instance_valid(fig):
			fig.refresh_pose()
			Pose.pakarat_pintaan(fig, boat, TUHTO_Y)
			_laskumies_asento(fig, vasen, suunta, LATTIA_Y)
			fig.refresh_pose()
			# Pohjan paksuus vaihtelee kengittäin: jalat nostetaan mitatun verran niin, että alin kohta on lattian pinnassa.
			var alin := INF
			for q in Pose.limb_points(fig, boat, ["foot_l", "ball_l", "foot_r", "ball_r"]):
				alin = minf(alin, q.y)
			if alin < INF:
				_laskumies_asento(fig, vasen, suunta, LATTIA_Y + (LATTIA_Y + 0.004 - alin))
				fig.refresh_pose()
	if fig.is_inside_tree():
		settle.call()
	else:
		fig.tree_entered.connect(settle, CONNECT_ONE_SHOT)
	_clear_trees(v, p, r_out + 2.5)
	return {"name": "Laskumies", "pos": Vector3(p.x, g, p.y), "face": face, "r": r_out}


## Koskiveneen puolileveys (x = laidan yläreuna, y = pohja) suhteellisessa kohdassa t (-1 perä .. 1 keula).
static func _boat_half(t: float) -> Vector2:
	var e := absf(t)
	return Vector2(maxf(0.55 * (1.0 - pow(e, 2.4)), 0.03), maxf(0.3 * (1.0 - pow(e, 1.8)), 0.02))


## Laidan yläreunan korkeus (t = -1 perä, 0 keskellä).
static func _boat_top(t: float) -> float:
	return 0.42 + 0.32 * pow(absf(t), 3.0)


## Kapea koskivene (laidat leviävät ylös, perä nousee), pohja y = 0 keskellä. loppu < 1: vene on poikki kohdasta t = loppu.
## Neljäs kaista on sisälattia 5 cm pohjan yllä.
static func _boat_hull(L: float, loppu := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var rows: Array = []
	for k in n + 1:
		var t := lerpf(-1.0, loppu, float(k) / n)
		var z := t * L / 2.0
		var hw := _boat_half(t)
		var top := _boat_top(t)
		var bot := 0.12 * t * t
		var lat := lerpf(hw.y, hw.x, LATTIA_Y / (top - bot))
		rows.append([Vector3(-hw.x, top, z), Vector3(-hw.y, bot, z), Vector3(hw.y, bot, z), Vector3(hw.x, top, z),
			Vector3(-lat, bot + LATTIA_Y, z), Vector3(lat, bot + LATTIA_Y, z)])
	for k in n:
		var a: Array = rows[k]
		var b: Array = rows[k + 1]
		for s: Array in [[0, 1], [1, 2], [2, 3], [4, 5]]:  # vasen laita, pohja, oikea laita, lattia
			st.add_vertex(a[s[0]])
			st.add_vertex(b[s[0]])
			st.add_vertex(b[s[1]])
			st.add_vertex(a[s[0]])
			st.add_vertex(b[s[1]])
			st.add_vertex(a[s[1]])
	st.generate_normals()
	return st.commit()


## Jalat veneen lattialle ja kummankin käden ote melan varresta: vasen kohdassa vasen, oikea 27 cm lähempänä varren päätä,
## kämmenet päältä. Kaikki veneen kehyksessä (hahmo katsoo +Z:aan, sen vasen on +X).
static func _laskumies_asento(fig: Node3D, vasen: Vector3, suunta: Vector3, lattia: float) -> void:
	Pose.feet_to_floor(fig, lattia, Vector3(0, 0, 1))
	var inv := fig.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		var sx := 1.0 if lr == "_l" else -1.0
		var p := vasen if lr == "_l" else vasen - suunta * 0.27
		var olka: Vector3 = fig.transform * fig.bone_position("upperarm" + lr)
		var kyynar := olka + Vector3(sx * 0.22, -0.3, -0.02)
		Ote.tartu(fig, lr, MELA_R, inv * p, inv.basis * suunta, inv.basis * Vector3(0, -0.85, -0.5), inv.basis * (p - kyynar).normalized(), inv * kyynar)


# --- Tk3 1112 ja kääntöpöytä --------------------------------------------------------------------------------------
## Muistomerkkiveturi Tk3 nro 1112 (Lokomo 1944, viimeksi ajossa 1971 Lieksassa; kylätoimikunnan omistama, kuvattu
## paikalla 14.7.2000, vaunut.org): 1D-tenderiveturi ("Pikku-Jumbo"). 2000-luvun alun asu: musta kattila ja savukaappi,
## harmaat domet, kipinänsieppaajapiippu, punainen puskinpalkki, tummanharmaa ohjaamo ja tenderi korkeine
## halkohäkkeineen. Seisoo vanhalla raiteella keula kivireunaista kääntöpöytämonttua kohti; pöydän silta (ruosteiset
## I-palkit ja A-ristikot, toisessa "seis"-levy) on vinossa. Kehys: +Z = veturin keula, z = 0 etupuskimien pinta.
static func tk3(v: Node3D) -> Dictionary:
	var tc := to_xz(KAANTOPOYTA_LL)
	var east := (to_xz(RAIDE_ITA_LL) - tc).normalized()  # raide kääntöpöydältä itään
	var front := tc + east * (KAANTOPOYTA_R + 0.6)
	var fwd := -east
	_turntable(v, tc, east)
	var mid := front - fwd * 8.0
	var g := minf(v.h(front.x, front.y), v.h(mid.x, mid.y))
	g = minf(g, v.h((front - fwd * 16.0).x, (front - fwd * 16.0).y))
	var root := StaticBody3D.new()
	root.name = "Tk3_1112"
	root.position = Vector3(front.x, g, front.y)
	root.rotation.y = atan2(fwd.x, fwd.y)
	v.add_child(root)
	root.add_child(B.box_shape(Vector3(3.0, 4.2, 10.2), Vector3(0, 2.1, -5.2)))
	root.add_child(B.box_shape(Vector3(3.0, 3.8, 6.2), Vector3(0, 1.9, -12.7)))
	var black := Color(0.07, 0.07, 0.075)
	var grey := Color(0.42, 0.43, 0.44)
	var cabc := Color(0.15, 0.17, 0.18)
	var red := Color(0.62, 0.14, 0.1)
	var white := Color(0.88, 0.88, 0.85)
	var steel := Color(0.3, 0.3, 0.31)
	# Raide: ruostuneet kiskot ja ratapölkyt sorassa.
	# Raide päättyy tenderin taakse (16 m); takapää on maassa (rinne laskee, ks. g = alin kohta).
	for x in [-0.76, 0.76]:
		B.mesh(root, B.boxm(Vector3(0.08, 0.14, 16.6)), Vector3(x, 0.17, -7.6), Color(0.36, 0.24, 0.16))
	for k in 21:
		B.mesh(root, B.boxm(Vector3(2.4, 0.12, 0.24)), Vector3(0, 0.06, 0.6 - k * 0.78), Color(0.27, 0.2, 0.14))
	var bal := B.mesh(root, B.boxm(Vector3(3.2, 0.3, 16.8)), Vector3(0, -0.12, -7.6), Color(0.42, 0.4, 0.37))
	bal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Etupää: puskinpalkki, puskimet, aura, kytkin.
	B.mesh(root, B.boxm(Vector3(2.9, 0.45, 0.16)), Vector3(0, 1.05, -0.3), red)
	for x in [-0.87, 0.87]:
		B.mesh(root, B.cyl(0.13, 0.13, 0.32, 12), Vector3(x, 1.05, -0.12), steel, Vector3(90, 0, 0))
		B.mesh(root, B.cyl(0.22, 0.22, 0.05, 16), Vector3(x, 1.05, 0.0), steel, Vector3(90, 0, 0))
	B.mesh(root, B.boxm(Vector3(0.2, 0.2, 0.3)), Vector3(0, 1.05, -0.12), black)
	var plow := B.mesh(root, B.boxm(Vector3(2.0, 0.55, 0.08)), Vector3(0, 0.55, -0.55), black)
	plow.rotation.x = deg_to_rad(-30)
	# Runko ja kävelytasot valkoisine reunoineen.
	B.mesh(root, B.boxm(Vector3(1.2, 0.55, 9.8)), Vector3(0, 0.9, -5.3), black)
	for x in [-1.2, 1.2]:
		B.mesh(root, B.boxm(Vector3(0.55, 0.05, 6.4)), Vector3(x, 1.5, -4.3), black)
		B.mesh(root, B.boxm(Vector3(0.03, 0.06, 6.4)), Vector3(x * 1.23, 1.48, -4.3), white)
	# Höyrysylinterit ja luistikotelot.
	for x in [-1.05, 1.05]:
		B.mesh(root, B.cyl(0.32, 0.32, 1.1, 14), Vector3(x, 1.05, -1.7), black, Vector3(90, 0, 0))
		B.mesh(root, B.boxm(Vector3(0.4, 0.4, 0.9)), Vector3(x, 1.5, -1.7), black)
	# Pyörät: johtava akseli ja neljä vetoakselia (valkoiset renkaat), kiertokanget ja kytkintangot.
	var wheel := func(z: float, r: float) -> void:
		for x in [-0.8, 0.8]:
			B.mesh(root, B.cyl(r, r, 0.11, 22), Vector3(x, r, z), white, Vector3(0, 0, 90))
			B.mesh(root, B.cyl(r - 0.07, r - 0.07, 0.14, 22), Vector3(x, r, z), black, Vector3(0, 0, 90))
			B.mesh(root, B.cyl(0.09, 0.09, 0.18, 10), Vector3(x * 1.05, r, z), steel, Vector3(0, 0, 90))
		B.mesh(root, B.cyl(0.07, 0.07, 1.6, 8), Vector3(0, r, z), steel, Vector3(0, 0, 90))
	wheel.call(-1.05, 0.43)
	var drivers := [-2.95, -4.3, -5.65, -7.0]
	for z in drivers:
		wheel.call(z, 0.64)
	for x in [-0.96, 0.96]:
		B.mesh(root, B.boxm(Vector3(0.06, 0.11, 4.2)), Vector3(x, 0.52, -4.97), white.darkened(0.25))
		B.tube(root, Vector3(x * 1.06, 1.05, -2.2), Vector3(x * 1.0, 0.78, -4.3), 0.05, white.darkened(0.25))
	# Kattila ja savukaappi; kaiteet; numerokilpi.
	B.mesh(root, B.cyl(0.8, 0.8, 1.5, 22), Vector3(0, 2.25, -1.25), black, Vector3(90, 0, 0))
	B.mesh(root, B.cyl(0.72, 0.72, 0.06, 22), Vector3(0, 2.25, -0.48), Color(0.12, 0.12, 0.12), Vector3(90, 0, 0))
	B.mesh(root, B.cyl(0.76, 0.76, 5.6, 22), Vector3(0, 2.3, -4.8), black, Vector3(90, 0, 0))
	for z in [-2.6, -4.2, -5.8, -7.2]:
		B.mesh(root, B.cyl(0.78, 0.78, 0.05, 22), Vector3(0, 2.3, z), Color(0.2, 0.2, 0.2), Vector3(90, 0, 0))
	for x in [-0.86, 0.86]:
		B.tube(root, Vector3(x, 2.62, -0.7), Vector3(x, 2.62, -7.4), 0.025, white)
	B.tube(root, Vector3(-0.5, 2.6, -0.43), Vector3(0.5, 2.6, -0.43), 0.025, white)
	var num := B.sign_plate(root, "1112", Color(0.05, 0.05, 0.05), Color(0.85, 0.72, 0.4), 0.16, 40, Color(0.75, 0.62, 0.35))
	num.position = Vector3(0, 2.35, -0.428)  # savukaapin luukun pintaan
	# Kipinänsieppaajapiippu (pallopiippu), domet, varoventtiilit, pilli ja otsalyhdyt.
	B.mesh(root, B.cyl(0.24, 0.27, 0.45, 14), Vector3(0, 3.25, -1.25), black)
	B.mesh(root, B.cyl(0.56, 0.25, 0.6, 18), Vector3(0, 3.77, -1.25), black)
	B.mesh(root, B.cyl(0.56, 0.56, 0.25, 18), Vector3(0, 4.19, -1.25), black)
	B.mesh(root, B.cyl(0.42, 0.56, 0.14, 18), Vector3(0, 4.38, -1.25), black)
	for dz in [-3.5, -4.75]:
		B.mesh(root, B.cyl(0.34, 0.38, 0.5, 16), Vector3(0, 3.18, dz), grey)
		B.mesh(root, B.sphere(0.34, 14), Vector3(0, 3.43, dz), grey).scale = Vector3(1, 0.45, 1)
	for x in [-0.12, 0.12]:
		B.mesh(root, B.cyl(0.06, 0.06, 0.35, 8), Vector3(x, 3.2, -6.6), Color(0.65, 0.55, 0.3))
	B.mesh(root, B.cyl(0.04, 0.04, 0.4, 8), Vector3(0, 3.25, -7.1), Color(0.65, 0.55, 0.3))
	for lx: Vector3 in [Vector3(-0.55, 1.55, -0.45), Vector3(0.55, 1.55, -0.45), Vector3(0, 3.15, -0.6)]:
		B.mesh(root, B.boxm(Vector3(0.28, 0.32, 0.25)), lx, black)
		B.mesh(root, B.cyl(0.09, 0.09, 0.03, 10), lx + Vector3(0, 0, 0.13), Color(0.85, 0.85, 0.75), Vector3(90, 0, 0))
	# Ohjaamo: tummanharmaa, sivuikkunat ja oviaukko, kaareva katto ulkonemineen; numero kyljessä.
	var cz := -8.25
	B.mesh(root, B.boxm(Vector3(2.8, 2.4, 1.9)), Vector3(0, 2.7, cz), cabc)
	var roof := B.mesh(root, B.cyl(1.7, 1.7, 2.3, 24), Vector3(0, 2.6, cz), cabc, Vector3(90, 0, 0))
	roof.scale = Vector3(0.95, 1.0, 0.32)
	roof.position.y = 3.85
	for x in [-1.41, 1.41]:
		B.mesh(root, B.boxm(Vector3(0.03, 0.75, 0.6)), Vector3(x, 3.2, cz + 0.45), Color(0.09, 0.1, 0.11))
		B.mesh(root, B.boxm(Vector3(0.03, 1.5, 0.55)), Vector3(x, 2.35, cz - 0.55), Color(0.05, 0.05, 0.06))
		var cn := B.sign_plate(root, "1112", Color(0.05, 0.05, 0.05), Color(0.85, 0.72, 0.4), 0.12, 32, Color(0.75, 0.62, 0.35))
		cn.position = Vector3(x * 1.015, 2.6, cz + 0.45)
		cn.rotation.y = PI / 2.0 * signf(x)
	for x in [-0.6, 0.6]:
		B.mesh(root, B.boxm(Vector3(0.5, 0.5, 0.03)), Vector3(x, 3.25, cz + 0.96), Color(0.09, 0.1, 0.11))
	# Tenderi: kori, korkea halkohäkki (pystyrimat ja vaakajohteet), halkokuorma, kolme akselia ja takapuskimet.
	var tz0 := -9.5
	var tl := 6.0
	B.mesh(root, B.boxm(Vector3(2.8, 1.7, tl)), Vector3(0, 2.05, tz0 - tl / 2.0), cabc)
	B.mesh(root, B.boxm(Vector3(2.9, 0.1, tl + 0.1)), Vector3(0, 2.92, tz0 - tl / 2.0), cabc.lightened(0.05))
	B.mesh(root, B.boxm(Vector3(2.5, 0.5, tl - 0.4)), Vector3(0, 3.15, tz0 - tl / 2.0), Color(0.45, 0.34, 0.22))
	for x in [-1.38, 1.38]:
		for k in 11:
			B.mesh(root, B.boxm(Vector3(0.05, 0.9, 0.06)), Vector3(x, 3.4, tz0 - 0.2 - k * (tl - 0.4) / 10.0), cabc)
		for y in [3.2, 3.5, 3.82]:
			B.mesh(root, B.boxm(Vector3(0.05, 0.05, tl - 0.3)), Vector3(x, y, tz0 - tl / 2.0), cabc)
	for k in 5:
		B.mesh(root, B.boxm(Vector3(2.8, 0.05, 0.05)), Vector3(0, 3.82, tz0 - 0.2 - k * (tl - 0.4) / 4.0), cabc)
	B.mesh(root, B.boxm(Vector3(1.2, 0.5, tl)), Vector3(0, 0.95, tz0 - tl / 2.0), black)
	for z in [tz0 - 1.0, tz0 - 3.0, tz0 - 5.0]:
		wheel.call(z, 0.45)
	B.mesh(root, B.boxm(Vector3(2.9, 0.4, 0.16)), Vector3(0, 1.05, tz0 - tl - 0.1), red)
	for x in [-0.87, 0.87]:
		B.mesh(root, B.cyl(0.2, 0.2, 0.05, 14), Vector3(x, 1.05, tz0 - tl - 0.35), steel, Vector3(90, 0, 0))
		B.mesh(root, B.cyl(0.12, 0.12, 0.3, 10), Vector3(x, 1.05, tz0 - tl - 0.2), steel, Vector3(90, 0, 0))
	var poly := PackedVector2Array()
	for c in [Vector2(-3.5, 1.5), Vector2(3.5, 1.5), Vector2(3.5, -18.0), Vector2(-3.5, -18.0)]:
		var q: Vector3 = root.transform * Vector3(c.x, 0, c.y)
		poly.append(Vector2(q.x, q.z))
	_clear_poly(v, poly)
	var mid3: Vector3 = root.transform * Vector3(0, 0, -8.0)
	return {"name": "Tk3 1112", "pos": mid3, "face": fwd, "r": 9.0, "turntable": Vector3(tc.x, v.h(tc.x, tc.y), tc.y)}


## Kääntöpöytä: kivireunainen pyöreä monttu (reunus maan yllä, pohja tummaa soraa ja heinää), keskitappi, kehäkisko
## ja vinoon jäänyt silta: kaksi ruosteista I-palkkia, lankkukansi, kiskot ja kummallakin sivulla korkea A-ristikko;
## toisen ristikon huipussa pyöreä seis-levy (vaunut.org 2004).
static func _turntable(v: Node3D, tc: Vector2, east: Vector2) -> void:
	var R := KAANTOPOYTA_R
	var root := StaticBody3D.new()
	root.name = "Kaantopoyta"
	var g: float = v.h(tc.x, tc.y)
	root.position = Vector3(tc.x, g, tc.y)
	var yaw := atan2(east.x, east.y)
	root.rotation.y = yaw
	v.add_child(root)
	var rust := Color(0.46, 0.25, 0.13)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1112
	var n := 40
	for k in n:
		var a := TAU * (k + 0.5) / n
		var q := Vector2(cos(a), sin(a)) * (R - 0.25)
		var wq: Vector3 = root.transform * Vector3(q.x, 0, q.y)
		var gy: float = v.h(wq.x, wq.z) - g
		var shade := rng.randf_range(-0.06, 0.06)
		var sz := Vector3(TAU * R / n * 0.98, 0.65, 0.5)
		var blk := B.mesh(root, B.boxm(sz), Vector3(q.x, gy + 0.05, q.y), Color(0.55 + shade, 0.53 + shade, 0.5 + shade),
			Vector3(0, -rad_to_deg(a) + 90.0, 0))
		var cs := B.box_shape(sz, Vector3.ZERO)
		cs.transform = blk.transform
		root.add_child(cs)
	var floor := B.mesh(root, B.cyl(R - 0.45, R - 0.45, 0.05, 40), Vector3(0, 0.08, 0), Color(0.36, 0.35, 0.28))
	floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 30:  # heinätupsut montun pohjalla
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * (R - 1.0)
		B.mesh(root, B.sphere(0.25, 6), Vector3(cos(a) * rr, 0.12, sin(a) * rr), Color(0.32, 0.42, 0.2)).scale = Vector3(1.4, 0.4, 1.4)
	for k in 48:
		var a := TAU * k / 48.0
		B.mesh(root, B.boxm(Vector3(TAU * (R - 0.9) / 48.0, 0.08, 0.08)), Vector3(cos(a) * (R - 0.9), 0.14, sin(a) * (R - 0.9)), rust,
			Vector3(0, -rad_to_deg(a) + 90.0, 0))
	B.mesh(root, B.cyl(0.6, 0.7, 0.35, 16), Vector3(0, 0.25, 0), Color(0.4, 0.38, 0.35))
	# Silta 35° vinossa raiteeseen nähden.
	var br := Node3D.new()
	br.rotation.y = deg_to_rad(35.0)
	root.add_child(br)
	var L := 2.0 * R - 1.2
	for x in [-0.85, 0.85]:
		B.mesh(br, B.boxm(Vector3(0.3, 0.6, L)), Vector3(x, 0.45, 0), rust)
		B.mesh(br, B.boxm(Vector3(0.5, 0.05, L)), Vector3(x, 0.76, 0), rust.darkened(0.1))
		B.mesh(br, B.boxm(Vector3(0.08, 0.13, L)), Vector3(x * 0.9, 0.85, 0), Color(0.4, 0.26, 0.15))  # kisko
	for k in int(L / 0.6):
		B.mesh(br, B.boxm(Vector3(2.4, 0.06, 0.22)), Vector3(0, 0.78, -L / 2.0 + 0.3 + k * 0.6), Color(0.32, 0.26, 0.18))
	for zz in [-L / 2.0 + 0.3, L / 2.0 - 0.3]:
		B.mesh(br, B.boxm(Vector3(2.6, 0.35, 0.4)), Vector3(0, 0.35, zz), rust)
		for x in [-0.9, 0.9]:
			B.mesh(br, B.cyl(0.22, 0.22, 0.12, 12), Vector3(x, 0.22, zz), rust.darkened(0.2), Vector3(0, 0, 90))
	var apex_y := 3.6
	for x in [-1.25, 1.25]:
		var foot_a := Vector3(x, 0.8, -L / 2.0 + 1.0)
		var foot_b := Vector3(x, 0.8, L / 2.0 - 1.0)
		var apex := Vector3(x * 0.95, apex_y, 0)
		B.tube(br, foot_a, apex, 0.12, rust)
		B.tube(br, foot_b, apex, 0.12, rust)
		B.tube(br, Vector3(x, 0.8, -1.2), apex, 0.06, rust.darkened(0.15))
		B.tube(br, Vector3(x, 0.8, 1.2), apex, 0.06, rust.darkened(0.15))
		var cs := B.box_shape(Vector3(0.4, apex_y, 2.0), Vector3(x, apex_y / 2.0, 0))
		br.add_child(cs)
	var disc := B.mesh(br, B.cyl(0.32, 0.32, 0.04, 18), Vector3(1.2, apex_y + 0.45, 0), Color(0.55, 0.12, 0.1), Vector3(90, 90, 0))
	B.mesh(disc, B.cyl(0.36, 0.36, 0.03, 18), Vector3(0, -0.01, 0), Color(0.85, 0.85, 0.82))
	B.tube(br, Vector3(1.2, apex_y, 0), Vector3(1.2, apex_y + 0.15, 0), 0.03, rust)
	_clear_trees(v, tc, R + 2.5)


## Puut pois patsaan kohdalta: vaala.gd:n _tree_clear-ruudukkoon (puut rakennetaan myöhemmin, _build_trees).
static func _clear_trees(v: Node3D, c: Vector2, r: float) -> void:
	var poly := PackedVector2Array()
	for k in 20:
		poly.append(c + Vector2(cos(TAU * k / 20.0), sin(TAU * k / 20.0)) * r)
	_clear_poly(v, poly)


static func _clear_poly(v: Node3D, poly: PackedVector2Array) -> void:
	v.call("clear_trees_poly", poly)
