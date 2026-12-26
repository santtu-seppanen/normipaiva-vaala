extends RefCounted
## Paltaniemen kuvakirkon ylin osa: lautaholvi, päätyseinät, sidehirret, kattokruunu ja kirkon omat maalaukset (Emanuel Granberg) oikeilla
## paikoillaan. Pelin tavallinen kamera katsoo saliin ylhäältä, joten sali on leikattu auki; tämä osa näytetään, kun kirkkoa katsotaan sisältä
## (kuvakirkko_game.gd). Maalaukset ovat valokuvista suoristettuja (tools/kuvakirkko_kuvat.py, lisenssi docs/tekijanoikeudet.md).
## Huoneen mitat kuten retki_paltaniemi.gd: -Z = alttari, +Z = ovi, seinät x = ±sisa. Holvi on ympyrän kaari kattolistalta kattolistalle;
## matka s mitataan kaarta pitkin seinästä (vasen seinä s = 0). Esikuvat: Museoviraston kuvat 1974, 1981 ja 2001 (finna.fi).

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kirkko := preload("res://scripts/kirkkosali.gd")
const MAALI := preload("res://shaders/seinamaalaus.gdshader")
const KANSIO := "res://assets/paltaniemi/maalaukset/%s.jpg"

const SISA := 7.85  # sivuseinän sisäpinta
const ALTTARI_Z := -5.85  # alttariseinän sisäpinta
const OVI_Z := 6.0  # oviseinän sisäpinta
const H := 4.0  # seinän korkeus, holvin lähtö
const NOUSU := 3.4
const R := (SISA * SISA + NOUSU * NOUSU) / (2.0 * NOUSU)
const IRTI := 0.004  # maalaus irti laudasta

## Maalaus: suhde = kuvan leveys / korkeus. Paikat: "holvi" [sivu -1 vasen / 1 oikea, keskikohdan z, alareunan s, leveys],
## "laki" [keskikohdan z, leveys], "ovi" ja "alttari" [keskikohdan x, alareunan y, leveys]. nimi = suntion käyttämä nimi.
const MAALAUKSET := {
	"paratiisi": {"nimi": "Paratiisi", "suhde": 846.0 / 754.0, "paikka": "holvi", "mitat": [-1.0, -3.72, 0.16, 3.4]},
	"lankeemus": {"nimi": "Syntiinlankeemus", "suhde": 836.0 / 780.0, "paikka": "holvi", "mitat": [-1.0, 0.04, 0.16, 3.4]},
	"karkotus": {"nimi": "Paratiisista karkotus", "suhde": 844.0 / 756.0, "paikka": "holvi", "mitat": [-1.0, 3.8, 0.16, 3.4]},
	"vedenpaisumus": {"nimi": "Vedenpaisumus", "suhde": 842.0 / 708.0, "paikka": "holvi", "mitat": [1.0, -3.72, 0.16, 3.4]},
	"pensas": {"nimi": "Palava pensas", "suhde": 836.0 / 784.0, "paikka": "holvi", "mitat": [1.0, 0.04, 0.16, 3.4]},
	"kukko": {"nimi": "Pietarin kieltäminen", "suhde": 822.0 / 770.0, "paikka": "holvi", "mitat": [1.0, 3.8, 0.16, 3.4]},
	"matteus": {"nimi": "Matteus", "suhde": 822.0 / 938.0, "paikka": "holvi", "mitat": [-1.0, -1.84, 2.75, 3.1]},
	"markus": {"nimi": "Markus", "suhde": 828.0 / 1148.0, "paikka": "holvi", "mitat": [1.0, -1.84, 2.65, 2.62]},
	"luukas": {"nimi": "Luukas", "suhde": 854.0 / 1018.0, "paikka": "holvi", "mitat": [-1.0, 1.92, 2.75, 2.95]},
	"johannes": {"nimi": "Johannes", "suhde": 836.0 / 1202.0, "paikka": "holvi", "mitat": [1.0, 1.92, 2.6, 2.55]},
	"medaljonki": {"nimi": "Taivaan enkelit", "suhde": 1.0, "paikka": "laki", "mitat": [0.04, 3.7]},
	"tuomio": {"nimi": "Viimeinen tuomio", "suhde": 1.02, "paikka": "ovi", "mitat": [0.0, 1.98, 4.98]},
	"jaakob": {"nimi": "Jaakobin paini", "suhde": 836.0 / 780.0, "paikka": "alttari", "mitat": [0.0, 4.3, 2.9]},
}
const EHTOOLLINEN := Vector2(1.86, 1.6)  # alttaritaulun aukko

static var _maali := {}


static func kaari() -> float:
	return 2.0 * R * asin(SISA / R)


## Holvin piste matkalla s vasemmasta seinästä (x, y) ja normaali sisäänpäin.
static func holvipiste(s: float, irti := 0.0) -> Array:
	var a := (s - kaari() / 2.0) / R
	var n := Vector2(-sin(a), -cos(a))
	return [Vector2(R * sin(a), H + NOUSU - R + R * cos(a)) + n * irti, n]


## Holvin korkeus kohdassa x.
static func holvi_y(x: float) -> float:
	return H + NOUSU - R + sqrt(R * R - x * x)


## Maalauksen kohta uv (0..1, v alas) huoneen mitoissa: [paikka, normaali].
static func kohta(id: String, uv: Vector2, irti := IRTI) -> Array:
	var m: Dictionary = MAALAUKSET[id]
	var q: Array = m.mitat
	match m.paikka:
		"holvi":
			var w: float = q[3]
			var s: float = q[2] + (1.0 - uv.y) * w / float(m.suhde)
			var p := holvipiste(s if q[0] < 0.0 else kaari() - s, irti)
			return [Vector3(p[0].x, p[0].y, float(q[1]) + (uv.x - 0.5) * w * float(q[0])), Vector3(p[1].x, p[1].y, 0)]
		"laki":  # alttaria kohti seisova ja ylös katsova näkee kuvan pystyssä: kuvan yläreuna ovelle päin
			var p := holvipiste(kaari() / 2.0 + (uv.x - 0.5) * float(q[1]), irti)
			return [Vector3(p[0].x, p[0].y, float(q[0]) + (0.5 - uv.y) * float(q[1])), Vector3(p[1].x, p[1].y, 0)]
		"ovi":
			return [Vector3(float(q[0]) - (uv.x - 0.5) * float(q[2]), float(q[1]) + (1.0 - uv.y) * float(q[2]) / float(m.suhde), OVI_Z - irti), Vector3(0, 0, -1)]
	return [Vector3(float(q[0]) + (uv.x - 0.5) * float(q[2]), float(q[1]) + (1.0 - uv.y) * float(q[2]) / float(m.suhde), ALTTARI_Z + irti), Vector3(0, 0, 1)]


## Maalaus, johon säde osuu: [id, uv] tai tyhjä.
static func osuma(a: Vector3, d: Vector3) -> Array:
	for id: String in MAALAUKSET:
		var uv := Vector2(0.5, 0.5)
		var ok := false
		for i in 6:  # Newton: uv, jossa säde kohtaa pinnan (holvi on lähes taso)
			var p := kohta(id, uv)
			var n: Vector3 = p[1]
			if d.dot(n) > -0.02:
				break
			var t := ((p[0] as Vector3) - a).dot(n) / d.dot(n)
			var e := a + d * t - (p[0] as Vector3)
			var du: Vector3 = (kohta(id, uv + Vector2(0.01, 0))[0] - p[0]) * 100.0
			var dv: Vector3 = (kohta(id, uv + Vector2(0, 0.01))[0] - p[0]) * 100.0
			uv += Vector2(e.dot(du) / du.length_squared(), e.dot(dv) / dv.length_squared())
			uv = uv.clamp(Vector2(-0.5, -0.5), Vector2(1.5, 1.5))
			ok = t > 0.0
		if ok and Rect2(0, 0, 1, 1).has_point(uv):
			return [id, uv]
	return []


static func aine(id: String) -> ShaderMaterial:
	if not _maali.has(id):
		var m := ShaderMaterial.new()
		m.shader = MAALI
		m.set_shader_parameter("kuva", load(KANSIO % id))
		_maali[id] = m
	return _maali[id]


## Maalaus tasolle (juuri kuvan keskellä, +Z katsojaan): leikatun salin seinille.
static func taulu(id: String, leveys: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Maalaus"
	var qm := QuadMesh.new()
	qm.size = Vector2(leveys, leveys / float(MAALAUKSET[id].suhde))
	mi.mesh = qm
	mi.material_override = aine(id)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Alttaritaulu (ehtoollinen) veistetyssä kehyksessään, juuri aukon keskellä.
static func alttaritaulu() -> Node3D:
	var n := Node3D.new()
	n.name = "Alttaritaulu"
	n.add_child(Kirkko.rokokookehys(EHTOOLLINEN.x, EHTOOLLINEN.y))
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = EHTOOLLINEN + Vector2(0.01, 0.01)
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(KANSIO % "ehtoollinen")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.5
	mi.material_override = m
	mi.position.z = 0.01
	n.add_child(mi)
	return n


# --- Osat -------------------------------------------------------------------------------------------------------------------

## Lautaholvi: laudat kulkevat kirkon pituussuuntaan (z), kuvio UV:stä (kirkkopuu.gdshader kaareva).
static func _holvi() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 56
	var l := kaari()
	for i in n + 1:
		var p := holvipiste(l * i / n)
		for z: float in [ALTTARI_Z - 0.05, OVI_Z + 0.05]:
			st.set_normal(Vector3(p[1].x, p[1].y, 0))
			st.set_uv(Vector2(l * i / n, z + 20.0))
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(p[0].x, p[0].y, z))
	for i in n:
		var a := i * 2
		for k: int in [a, a + 1, a + 2, a + 1, a + 3, a + 2]:
			st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.name = "Holvi"
	mi.mesh = st.commit()
	var m := Kirkko.puu(Kirkko.KALKKI, 2, {"pohja": Kirkko.HARMAAPUU, "lauta": 0.27, "rako": 0.007, "jatko": 5.6, "maali": 1.0, "kulu": 0.17, "halki": 0.35, "oksia": 0.2, "karheus": 0.75, "vaihtelu": 0.06}).duplicate() as ShaderMaterial
	m.set_shader_parameter("kaareva", true)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Päätykolmio seinän yläreunasta holviin, tasossa z, katsoo suuntaan suunta (±1).
static func _paaty(z: float, suunta: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 48
	st.set_normal(Vector3(0, 0, suunta))
	st.set_color(Color.WHITE)
	for i in n + 1:
		var x := lerpf(-SISA, SISA, float(i) / n)
		st.add_vertex(Vector3(x, H - 0.001, z))
		st.add_vertex(Vector3(x, holvi_y(x), z))
	for i in n:
		var a := i * 2
		for k: int in ([a, a + 2, a + 1, a + 1, a + 2, a + 3] if suunta < 0.0 else [a, a + 1, a + 2, a + 1, a + 3, a + 2]):
			st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.name = "Paaty"
	mi.mesh = st.commit()
	mi.material_override = Kirkko.hirsipinta(0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _maalaus(id: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var holvissa: bool = MAALAUKSET[id].paikka in ["holvi", "laki"]
	var nx := 12 if MAALAUKSET[id].paikka == "laki" else 1
	var ny := 14 if holvissa else 1
	for j in ny + 1:
		for i in nx + 1:
			var uv := Vector2(float(i) / nx, float(j) / ny)
			var p := kohta(id, uv)
			st.set_normal(p[1])
			st.set_uv(uv)
			st.add_vertex(p[0])
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.name = "Maalaus_" + id
	mi.mesh = st.commit()
	mi.material_override = aine(id)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Messinkikruunu helminauhan varassa (juuri kiinnityskohdassa katossa, pituus alas kruunun alimpaan nuppiin).
static func kattokruunu(pituus: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Kattokruunu"
	var m := Muoto.new()
	var me := Kirkko.messinki()
	var helmi := Kirkko.matta(Color(0.34, 0.24, 0.14), 0.5)
	var y0 := -pituus
	m.sorvi(Vector3(0, y0, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.014, 0.008), Vector2(0.02, 0.026), Vector2(0.012, 0.045), Vector2(0.03, 0.06), Vector2(0.085, 0.1), Vector2(0.105, 0.155),
		Vector2(0.085, 0.21), Vector2(0.035, 0.245), Vector2(0.026, 0.27), Vector2(0.05, 0.29), Vector2(0.05, 0.315), Vector2(0.024, 0.33), Vector2(0.02, 0.41), Vector2(0.045, 0.44),
		Vector2(0.05, 0.47), Vector2(0.02, 0.51), Vector2(0.014, 0.58), Vector2(0.03, 0.6), Vector2(0.014, 0.63), Vector2(0, 0.64)], me, 24)
	var yv := y0 + 0.3
	for i in 8:
		var a := i * TAU / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var o := Vector3(0, yv, 0)
		m.putki([o + d * 0.045, o + d * 0.12 + Vector3(0, 0.05, 0), o + d * 0.2 + Vector3(0, 0.02, 0), o + d * 0.27 + Vector3(0, -0.08, 0), o + d * 0.35 + Vector3(0, -0.1, 0), o + d * 0.42 + Vector3(0, -0.03, 0),
			o + d * 0.42 + Vector3(0, 0.03, 0)], 0.0075, me, 8, 5)
		m.sorvi(o + d * 0.42 + Vector3(0, 0.03, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.03, 0.002), Vector2(0.058, 0.014), Vector2(0.056, 0.018), Vector2(0.02, 0.01), Vector2(0.016, 0.02), Vector2(0.016, 0.045), Vector2(0, 0.045)], me, 16)
		Kirkko.kynttila(n, o + d * 0.42 + Vector3(0, 0.07, 0), 0.15, 0.012)
	# Helminauha: puuhelmet narussa kattoon asti
	var y := y0 + 0.64
	while y < -0.02:
		m.sorvi(Vector3(0, y, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.013, 0.007), Vector2(0.017, 0.019), Vector2(0.013, 0.031), Vector2(0, 0.038)], helmi, 8, 70.0)
		y += 0.04
	m.solmu(n, "Kruunu")
	return n


## Koko yläosa. Palauttaa uudet ikkunat (S.paivita_taivas).
static func rakenna(p: Node3D) -> Array:
	var ikkunat := []
	p.add_child(_holvi())
	p.add_child(_paaty(ALTTARI_Z, 1.0))
	p.add_child(_paaty(OVI_Z, -1.0))
	var hx := Kirkko.hirsipinta(0)
	var t := 0.3
	# Alttariseinän keskiosa ikkunaosien välissä
	S.pinta(p, Vector3(11.84, H, t), Vector3(0, H / 2.0, ALTTARI_Z - t / 2.0), hx)
	# Oviseinä: ovi keskellä ja kaari-ikkuna kummallakin puolella
	var oz := OVI_Z + t / 2.0
	var iw := 1.15
	var ih := 2.05
	var iy := 1.25
	var ix := 5.0
	for sx: float in [-1.0, 1.0]:
		S.pinta(p, Vector3(ix - iw / 2.0, H, t), Vector3(sx * (ix - iw / 2.0) / 2.0, H / 2.0, oz), hx)
		S.pinta(p, Vector3(SISA + 0.1 - ix - iw / 2.0, H, t), Vector3(sx * (SISA + 0.1 + ix + iw / 2.0) / 2.0, H / 2.0, oz), hx)
		S.pinta(p, Vector3(iw, iy, t), Vector3(sx * ix, iy / 2.0, oz), hx)
		S.pinta(p, Vector3(iw, H - iy - ih - 0.06, t), Vector3(sx * ix, (H + iy + ih + 0.06) / 2.0, oz), hx)
		var ik := Kirkko.kaari_ikkuna(iw, ih, t, hx, iy)
		S.aseta(p, ik, Vector3(sx * ix, iy, OVI_Z), Vector3(0, 0, -1))
		ikkunat.append(ik)
	S.aseta(p, Kirkko.lankkuovi(1.3, 2.0), Vector3(0, 0, OVI_Z), Vector3(0, 0, -1))
	# Okralista: alttariseinällä yhtenäinen, oviseinällä Viimeisen tuomion kohdalla katkaistu (kuten kirkossa)
	var ok := Kirkko.maalattu(Kirkko.OKRA, 0, 0.16)
	var k := Kirkko.Kooste.new()
	var tuomio: float = float(MAALAUKSET.tuomio.mitat[2]) / 2.0 - 0.1
	for q: Array in [[0.0, 0.1, 0.17], [0.1, 0.07, 0.13], [0.17, 0.09, 0.09], [0.26, 0.05, 0.055], [0.31, 0.06, 0.03]]:
		var y := H - 0.02 - float(q[0]) - float(q[1]) / 2.0
		var s := 1.0 - 0.09 * fmod(float(q[0]) * 10.0, 2.0)
		k.laatikko(Vector3(11.8, q[1], q[2]), Vector3(0, y, ALTTARI_Z + float(q[2]) / 2.0), ok, s)
		for sx: float in [-1.0, 1.0]:
			k.laatikko(Vector3(SISA - tuomio, q[1], q[2]), Vector3(sx * (SISA + tuomio) / 2.0, y, OVI_Z - float(q[2]) / 2.0), ok, s)
	# Sidehirret kattolistalta kattolistalle, päissä vinotuet
	var hirsi := Kirkko.maalattu(Color(0.85, 0.84, 0.79), 0, 0.3)
	for z: float in [-1.84, 1.92]:
		k.laatikko(Vector3(SISA * 2.0, 0.22, 0.2), Vector3(0, H + 0.1, z), hirsi)
		for sx: float in [-1.0, 1.0]:
			k.tanko(Vector3(sx * (SISA - 0.06), H - 0.62, z), Vector3(sx * (SISA - 0.72), H + 0.02, z), 0.13, Kirkko.maalattu(Color(0.83, 0.82, 0.77), 0, 0.3), 0.96)
	k.valmis(p, "Lista ja hirret")
	var taulu_n := alttaritaulu()
	taulu_n.position = Vector3(0, 2.28, ALTTARI_Z + 0.05)
	p.add_child(taulu_n)
	var kr := kattokruunu(holvi_y(0.0) - 2.75)
	kr.position = Vector3(0, holvi_y(0.0), -3.05)
	p.add_child(kr)
	for id: String in MAALAUKSET:
		p.add_child(_maalaus(id))
	return ikkunat
