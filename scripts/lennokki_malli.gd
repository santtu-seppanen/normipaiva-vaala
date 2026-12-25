extends RefCounted
## Utajärvisten lennokki (kauko-ohjattava kone kerhon omalta lentokentältä, kaisua_lennokit.gd ja lennokki_game.gd).
## Muoto käyttäjän toisen kuvan (2026-12-25) mukaan, tarkennettu saman tyyppisen koneen kolmisivukuvasta ja lähikuvista
## (docs/pelin-sisalto.md): pitkä litteäpohjainen runko, kylkien taite, joka terävöityy nokkaan, pellin saumat,
## vatsan alta aukeavat taaksepäin kallistuvat siivet, porrastettu peräkartio, kolme evää ja perän alla suihkumoottori
## pylväässä. Runko on esikuvaa hieman paksumpi. Kyljissä on punainen tähti.
##
## Akselit: -Z = nokka, +X = oikea siipi, origo rungon keskellä. Mitat metreinä (pituus 4,0, kärkiväli 3,1).

const V := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")

const PITUUS := 4.0
const SIIPI := Vector3(0.85, -0.195, 0.0)  # oikean siiven keskikohta
const SUUTIN := Vector3(0.0, -0.35, 1.68)  # moottorin suihku (savuvana)
const SAUMA := -0.87  # keulan sauma (sarana, kun keula aukeaa)
const VALI := 32  # rungon kehän pisteitä
## Rungon asemat: [z, puolileveys, puolikorkeus, keskikohdan y, kylkitaite (0 = pyöreä kylki, 1 = terävä taite)].
const RUNKO := [[-2.0, 0.008, 0.006, -0.04, 1.0], [-1.97, 0.045, 0.028, -0.038, 1.0], [-1.9, 0.09, 0.062, -0.032, 1.0],
	[-1.78, 0.137, 0.106, -0.022, 0.95], [-1.62, 0.174, 0.148, -0.012, 0.85], [-1.42, 0.197, 0.18, -0.004, 0.7],
	[-1.15, 0.207, 0.198, 0.0, 0.5], [SAUMA, 0.21, 0.2, 0.0, 0.35], [-0.51, 0.21, 0.2, 0.0, 0.3], [0.38, 0.21, 0.2, 0.0, 0.3],
	[0.97, 0.203, 0.193, 0.002, 0.3], [1.3, 0.183, 0.174, 0.006, 0.25], [1.55, 0.158, 0.15, 0.01, 0.15], [1.8, 0.125, 0.12, 0.014, 0.0]]


## Palauttaa {"root", "keula"}. keula = true: nokka on oma osansa saranalla ja moottori on irronnut (lennokit_vaalassa.gd avaa
## nokan). siivet = false: oikea siipi puuttuu (irtosiipi lentää erikseen).
static func luo(isa: Node, _nro := 1, merkit := true, siivet := true, keula := false) -> Dictionary:
	var root := Node3D.new()
	isa.add_child(root)
	var harmaa := _harmaa()
	var tumma := V._mat("lennokki_tumma", Color(0.4, 0.43, 0.46), 0.15, 0.6)
	var ala := V._mat("lennokki_ala", Color(0.5, 0.53, 0.56), 0.1, 0.6)
	var musta := V._mat("lennokki_musta", Color(0.05, 0.05, 0.055), 0.1, 0.6)
	var puna := V._mat("lennokki_puna", Color(0.72, 0.12, 0.1), 0.0, 0.6)
	_loft(root, _valille(SAUMA if keula else -2.0, 1.8), harmaa)
	if keula:
		V.part(root, B.boxm(Vector3(0.33, 0.3, 0.02)), Vector3(0, 0, SAUMA - 0.008), musta)  # tyhjä lasti
	# Pellin saumat: vyöt rungon ympäri, kaksoissauma keulassa ja perässä.
	for z: float in ([] if keula else [SAUMA - 0.012]) + [SAUMA + 0.03, -0.51, 0.38, 0.95, 0.985, 1.55]:
		_vyo(root, z, 0.007, 0.0025, musta if z < -0.6 or (z > 0.9 and z < 1.0) else tumma)
	for sx: float in [-1.0, 1.0]:
		V.part(root, B.boxm(Vector3(0.004, 0.035, 0.05)), Vector3(sx * 0.2115, 0.05, -0.55), puna)
		V.part(root, B.boxm(Vector3(0.02, 0.012, 0.04)), Vector3(sx * 0.05, 0.182, 1.22), V._mat("lennokki_anturi", Color(0.9, 0.9, 0.88), 0.0, 0.5))
	# Vatsa: levy, siipien kaukalo ja kamerasilmä.
	V.part(root, B.boxm(Vector3(0.24, 0.01, 0.7)), Vector3(0, -0.2, 0.62), ala)
	V.part(root, B.boxm(Vector3(0.3, 0.02, 0.62)), Vector3(0, -0.197, -0.12), tumma)
	V.part(root, B.cyl(0.045, 0.045, 0.03, 18), Vector3(0, -0.2, -0.62), musta)
	for sx: float in ([-1.0, 1.0] if siivet else [-1.0]):
		_kapea(root, sx, harmaa)
	# Evät: ylös ja viistoon alas, peräsimen sauma takareunassa.
	for a: float in [0.0, TAU / 3.0, -TAU / 3.0]:
		_eva(root, a, harmaa, tumma)
	# Porrastettu peräkartio.
	for q: Array in [[0.102, 0.112, 1.83, tumma], [0.082, 0.096, 1.88, harmaa], [0.06, 0.076, 1.93, tumma], [0.03, 0.054, 1.975, harmaa]]:
		V.part(root, B.cyl(q[0], q[1], 0.05, 22), Vector3(0, 0.014, q[2]), q[3], Vector3(PI / 2.0, 0, 0))
	if not keula:
		_moottorikotelo(root, tumma, ala, musta)
	if merkit:
		for sx: float in [-1.0, 1.0]:
			_tahti(root, sx, 0.67, 0.02, 0.13, puna)
	V._merge_parts(root, 0, "lennokki5/%s/%s/%s" % [siivet, keula, merkit])
	var nokka: Node3D = null
	if keula:
		nokka = Node3D.new()
		nokka.position = Vector3(0, 0.2, SAUMA)
		root.add_child(nokka)
		var osat: Array = []
		for kr: PackedVector3Array in _valille(-2.0, SAUMA):
			var o := PackedVector3Array()
			for q: Vector3 in kr:
				o.append(q - nokka.position)
			osat.append(o)
		_loft(nokka, osat, harmaa)
	return {"root": root, "keula": nokka}


static func _harmaa() -> StandardMaterial3D:
	return V._mat("lennokki_harmaa", Color(0.62, 0.65, 0.68), 0.12, 0.5)


## Irronnut oikea siipi (räjähdyksessä): origo siiven keskellä (SIIPI).
static func irtosiipi(isa: Node) -> Node3D:
	var n := Node3D.new()
	isa.add_child(n)
	var sisus := Node3D.new()
	sisus.position = -SIIPI
	n.add_child(sisus)
	_kapea(sisus, 1.0, _harmaa())
	return n


## Hylystä irti lentänyt moottori (vierii pellolla), akseli X.
static func moottori(isa: Node3D) -> void:
	var musta := V._mat("lennokki_moottori", Color(0.12, 0.11, 0.1), 0.4, 0.6)
	V.part(isa, B.cyl(0.14, 0.14, 0.42, 16), Vector3.ZERO, musta, Vector3(0, 0, PI / 2.0))
	for x: float in [-0.16, 0.0, 0.16]:
		V.part(isa, B.cyl(0.155, 0.155, 0.035, 16), Vector3(x, 0, 0), V._mat("lennokki_rengas", Color(0.35, 0.3, 0.26), 0.6, 0.5), Vector3(0, 0, PI / 2.0))


## Palanut kone: noki kaikkien osien päälle.
static func nokea(root: Node3D, vahvuus := 0.8) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.025, 0.022, 0.02, vahvuus)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	for q: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		q.material_overlay = m


# --- Muodot ----------------------------------------------------------------------------------------------------------

## Pinta peräkkäisten kehien välille ja päät umpeen. Kylki sileä (normaali kehän ja pituussuunnan naapureista), päät tasaiset.
static func _loft(isa: Node3D, kaaret: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kesk: Array = []
	for k: PackedVector3Array in kaaret:
		var s := Vector3.ZERO
		for q in k:
			s += q
		kesk.append(s / k.size())
	var n: int = kaaret[0].size()
	var normaalit: Array = []
	for i in kaaret.size():
		var o := PackedVector3Array()
		for j in n:
			var keha: Vector3 = kaaret[i][(j + 1) % n] - kaaret[i][(j + n - 1) % n]
			var pit: Vector3 = kaaret[mini(i + 1, kaaret.size() - 1)][j] - kaaret[maxi(i - 1, 0)][j]
			var v := keha.cross(pit).normalized()
			o.append(v if v.dot(kaaret[i][j] - kesk[i]) >= 0.0 else -v)
		normaalit.append(o)
	for i in kaaret.size() - 1:
		for j in n:
			var j1 := (j + 1) % n
			_sivu(st, [kaaret[i][j], kaaret[i][j1], kaaret[i + 1][j1]], [normaalit[i][j], normaalit[i][j1], normaalit[i + 1][j1]])
			_sivu(st, [kaaret[i][j], kaaret[i + 1][j1], kaaret[i + 1][j]], [normaalit[i][j], normaalit[i + 1][j1], normaalit[i + 1][j]])
	for paa: Array in [[0, 1], [-1, -2]]:
		var k: PackedVector3Array = kaaret[paa[0]]
		var ulos: Vector3 = (kesk[paa[0]] - kesk[paa[1]]).normalized()
		for j in range(1, n - 1):
			_sivu(st, [k[0], k[j], k[j + 1]], [ulos, ulos, ulos])
	var mi := MeshInstance3D.new()
	st.index()  # V._merge_parts yhdistää nämä indeksoitujen lieriöiden kanssa: ilman indeksejä pinta katoaisi
	mi.mesh = st.commit()
	mi.material_override = mat
	isa.add_child(mi)
	return mi


## Kolmio, jonka kiertosuunta valitaan normaalien mukaan (Godotin etupuoli on myötäpäivään).
static func _sivu(st: SurfaceTool, p: Array, n: Array) -> void:
	var t: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if t.length() < 1e-10:
		return
	for i: int in ([0, 2, 1] if t.dot(n[0] + n[1] + n[2]) > 0.0 else [0, 1, 2]):
		st.set_normal(n[i])
		st.add_vertex(p[i])


## Rungon aseman mitat kohdassa z (väliarvot RUNKO-taulukosta).
static func _asema(z: float) -> Array:
	for i in RUNKO.size() - 1:
		if z <= RUNKO[i + 1][0]:
			var u := clampf(inverse_lerp(RUNKO[i][0], RUNKO[i + 1][0], z), 0.0, 1.0)
			var o := [z]
			for k in range(1, 5):
				o.append(lerpf(RUNKO[i][k], RUNKO[i + 1][k], u))
			return o
	return RUNKO[-1]


## Rungon kehät väliltä z0..z1.
static func _valille(z0: float, z1: float) -> Array:
	var o: Array = [_poikki(z0)]
	for k: Array in RUNKO:
		if k[0] > z0 + 0.001 and k[0] < z1 - 0.001:
			o.append(_poikki(k[0]))
	o.append(_poikki(z1))
	return o


## Poikkileikkauksen piste kulmassa a: superellipsi, pohja litteämpi kuin selkä. Taite pienentää eksponenttia, jolloin
## kyljen keskelle tulee särmä. lisa = irti pinnasta.
static func _keha(q: Array, a: float, lisa := 0.0) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	var e: float = lerpf(2.5 if s > 0.0 else 3.6, 1.55 if s > 0.0 else 1.9, q[4])
	var r := pow(pow(absf(c), e) + pow(absf(s), e), -1.0 / e)
	return Vector3(c * r * (q[1] + lisa), q[3] + s * r * (q[2] + lisa), q[0])


static func _poikki(z: float, lisa := 0.0) -> PackedVector3Array:
	var q := _asema(z)
	var o := PackedVector3Array()
	for i in VALI:
		o.append(_keha(q, TAU * i / VALI, lisa))
	return o


## Sauma: ohut vyö rungon ympäri.
static func _vyo(isa: Node3D, z: float, puoli: float, lisa: float, mat: Material) -> void:
	_loft(isa, [_poikki(z - puoli, lisa), _poikki(z + puoli, lisa)], mat)


## Viisisakarainen tähti kyljessä sx, keskikohta (z, y) ja säde r. Pisteet painetaan rungon kaarevaan pintaan (1,5 mm irti).
static func _tahti(isa: Node3D, sx: float, z: float, y: float, r: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3(sx, 0, 0)
	var piste := func(kulma: int, u: float) -> Vector3:
		var a := PI / 2.0 + PI * kulma / 5.0
		var s := (r if kulma % 2 == 0 else r * 0.382) * u
		var q := _asema(z + cos(a) * s)
		var py := y + sin(a) * s
		var e := lerpf(2.5 if py > q[3] else 3.6, 1.55 if py > q[3] else 1.9, q[4])
		var x: float = q[1] * pow(maxf(0.0, 1.0 - pow(absf(py - q[3]) / q[2], e)), 1.0 / e)
		return Vector3(sx * (x + 0.0025), py, q[0])
	for k in 10:
		for m in 6:
			var p: Array = [piste.call(k, m / 6.0), piste.call(k, (m + 1) / 6.0), piste.call(k + 1, (m + 1) / 6.0), piste.call(k + 1, m / 6.0)]
			_sivu(st, [p[0], p[1], p[2]], [n, n, n])
			_sivu(st, [p[0], p[2], p[3]], [n, n, n])
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	isa.add_child(mi)


## Suihkumoottori perän alla pylväässä: ilmanotto edessä, vyöt ja suutin takana (SUUTIN).
static func _moottorikotelo(isa: Node3D, tumma: Material, ala: Material, musta: Material) -> void:
	var y := SUUTIN.y
	var x90 := Vector3(PI / 2.0, 0, 0)  # lieriön yläpää osoittaa +Z:aan (taakse)
	V.part(isa, B.boxm(Vector3(0.05, 0.12, 0.34)), Vector3(0, -0.21, 1.33), tumma)
	V.part(isa, B.cyl(0.1, 0.1, 0.36, 24), Vector3(0, y, 1.32), ala, x90)
	V.part(isa, B.cyl(0.1, 0.086, 0.06, 24), Vector3(0, y, 1.11), ala, x90)
	V.part(isa, B.cyl(0.074, 0.074, 0.01, 24), Vector3(0, y, 1.079), musta, x90)
	V.part(isa, B.cyl(0.026, 0.004, 0.05, 14), Vector3(0, y, 1.065), tumma, x90)
	for z: float in [1.17, 1.33, 1.47]:
		V.part(isa, B.cyl(0.1025, 0.1025, 0.012, 24), Vector3(0, y, z), tumma, x90)
	V.part(isa, B.cyl(0.062, 0.1, 0.1, 24), Vector3(0, y, 1.55), tumma, x90)
	V.part(isa, B.cyl(0.05, 0.056, 0.08, 20), Vector3(0, y, 1.63), musta, x90)


## Kapea levy-osa kahden akselin tasossa: kohdat [matka tyvestä, etureuna z, takareuna z, paksuus]; kehys = tyvi ja akselit
## (x = pituus, y = paksuus, z = jänne).
static func _lapa(isa: Node3D, kehys: Transform3D, kohdat: Array, mat: Material) -> void:
	var kaaret: Array = []
	for k: Array in kohdat:
		var o := PackedVector3Array()
		var j: float = k[2] - k[1]
		var t: float = k[3]
		for q: Array in [[0.0, 0.0], [0.12, 0.42], [0.38, 0.5], [0.72, 0.32], [1.0, 0.03], [1.0, -0.03], [0.72, -0.3], [0.38, -0.42], [0.12, -0.36]]:
			o.append(kehys * Vector3(k[0], q[1] * t, k[1] + q[0] * j))
		kaaret.append(o)
	_loft(isa, kaaret, mat)


## Siipi: kapea, vatsan alta aukeava ja taaksepäin kallistuva, kärki suoraan leikattu.
static func _kapea(isa: Node3D, sx: float, mat: Material) -> void:
	var kehys := Transform3D(Basis(Vector3(sx, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3(0, SIIPI.y, 0))
	_lapa(isa, kehys, [[0.06, -0.4, -0.18, 0.034], [0.25, -0.33, -0.12, 0.034], [0.85, -0.1, 0.08, 0.026], [1.5, 0.15, 0.3, 0.017], [1.55, 0.175, 0.312, 0.01]], mat)


## Evä: suora takareuna, viisto etureuna; peräsimen sauma ohuena raitana.
static func _eva(isa: Node3D, kulma: float, mat: Material, sauma: Material) -> void:
	var b := Basis(Vector3.BACK, kulma) * Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK)
	var t := Transform3D(b, Vector3(0, 0.014, 0))
	_lapa(isa, t, [[0.08, 1.5, 1.82, 0.03], [0.16, 1.55, 1.82, 0.028], [0.42, 1.68, 1.82, 0.016], [0.44, 1.695, 1.815, 0.008]], mat)
	V.part(isa, B.boxm(Vector3(0.24, 0.026, 0.006)), t * Vector3(0.28, 0, 1.755), sauma, b.get_euler())
