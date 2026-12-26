extends Node3D
## Vaalan Veturitallin sali elokuvapäivinä (vaala_esitys.gd): vanha tiilinen veturitalli, johon on pystytetty valkokangas, asemalta tuodut
## penkit ja 16 mm projektori. Esikuvina Finnan kuvat veturitallien sisätiloista ja koteloprojektoreista (docs/tekijanoikeudet.md): tummat tiiliseinät,
## korkeat ruutuikkunat, puiset kattotuolit, emalilamput ja kuoppa kiskojen välissä. Itse Vaalan tallin sisältä ei ollut kuvaa, joten asu on arvio.
## Paikallinen -Z = valkokangas, +X = pihan vetoovi. Pelaajan pöytä (poyta) on vasemmalla katsojien vieressä, sen -Z osoittaa kankaaseen.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Pose := preload("res://scripts/pose.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Osat := preload("res://scripts/elokuvasali.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Filmi := preload("res://scripts/mykkafilmi.gd")
const PINTA := preload("res://shaders/veturitalli.gdshader")
const KANGASAINE := preload("res://shaders/valkokangas.gdshader")

signal valmistui  # katsojat istuvat paikoillaan

const HALF := Vector2(4.2, 8.6)
const SISA := HALF - Vector2(0.1, 0.1)
const WALL_H := 4.6
const HARJA := 0.62  # katon nousu keskelle
const KANGAS := Vector3(0.35, 2.44, -7.72)  # valkokankaan keskikohta
const KANGAS_KOKO := Vector2(3.0, 2.25)
const LINSSI := Vector3(0.95, 1.70, 1.22)
const TELINE := Vector3(0.95, 0, 1.55)
const TELINE_H := 1.40
const POYTA := Vector3(-2.55, 0, -2.0)
const POYTA_YAW := -0.467  # pöydän -Z kohti kangasta
const POYTA_H := 0.72
const POYTA_KOKO := Vector2(1.30, 0.62)
const POYDAN_Z := -0.145  # pöydän keskikohta pelin kehyksessä: etureuna z = 0,165 gramofonin veivin alla
const PENKKI_Y := 0.468
const PENKKI_X := [0.05, 2.25]
const PENKKI_LEV := 2.1
const RIVIT := [-4.7, -3.55, -2.4, -1.25]
const PUU := Color(0.36, 0.25, 0.15)
const VANHA := Color(0.22, 0.165, 0.115)
const NOJA := 0.24  # istujien nojaus eteen: kädet yltävät reisille
const SYLISSA := ["Kerttu", "Lahja", "Onni"]  # kädet sylissä, muilla reisillä
const VAS := Vector3(1, 0, 0)
const OIK := Vector3(-1, 0, 0)

## Yleisö: nimi -> [x, rivi, look, silmälasit?]
const VAKI := {
	"Kerttu": [-0.55, 0, {"model": "female", "iakas": true, "hair": "Hair_Buns", "hair_color": Color(0.76, 0.75, 0.72), "mpfb_shirt": "long", "shirt": Color(0.45, 0.24, 0.34), "pants": Color(0.2, 0.2, 0.24), "height": 1.60}],
	"Toivo": [0.10, 0, {"iakas": true, "hair": "Hair_SimpleParted", "hair_color": Color(0.70, 0.69, 0.66), "flannel": true, "shirt": Color(0.24, 0.32, 0.40), "pants": Color(0.24, 0.22, 0.2), "height": 1.74, "belly": 0.4}],
	"Mervi": [1.95, 0, {"model": "female", "hair": "Hair_Long", "kampaus": "permis", "hair_color": Color(0.42, 0.24, 0.13), "shirt": Color(0.80, 0.70, 0.48), "pants": Color(0.18, 0.22, 0.38), "jeans": true, "height": 1.66}],
	"Heikki": [-0.45, 1, {"hair": "Hair_SimpleParted", "hair_color": Color(0.30, 0.22, 0.15), "mpfb_shirt": "long", "shirt": Color(0.50, 0.44, 0.30), "pants": Color(0.20, 0.20, 0.23), "height": 1.80, "belly": 0.3}],
	"Lahja": [1.55, 1, {"model": "female", "iakas": true, "hair": "Hair_Buns", "hair_color": Color(0.84, 0.83, 0.81), "mpfb_shirt": "long", "shirt": Color(0.30, 0.44, 0.40), "pants": Color(0.22, 0.2, 0.22), "height": 1.57, "belly": 0.4}],
	"Pertti": [2.85, 1, {"hair": "Hair_Buzzed", "hair_color": Color(0.28, 0.22, 0.17), "shirt": Color(0.62, 0.22, 0.17), "pants": Color(0.16, 0.18, 0.26), "jeans": true, "height": 1.82}],
	"Ulla": [0.35, 2, {"model": "female", "hair": "Hair_Long", "hair_color": Color(0.70, 0.55, 0.33), "mpfb_shirt": "long", "shirt": Color(0.34, 0.42, 0.62), "pants": Color(0.2, 0.2, 0.22), "height": 1.69}],
	"Onni": [2.10, 2, {"iakas": true, "hair": "Hair_SimpleParted", "hair_color": Color(0.80, 0.79, 0.76), "mpfb_shirt": "long", "shirt": Color(0.66, 0.63, 0.55), "pants": Color(0.26, 0.24, 0.22), "height": 1.72}],
}

var poyta: Node3D  # pelin kehys: pöydän pinta gramofonin alla, -Z kankaaseen, +Z pelaajaan
var pelaajan_tuoli: Node3D
var yleiso := {}  # nimi -> hahmo
var koneenkayttaja: Node3D
var kangas: ShaderMaterial
var ymparisto: Environment  # pelin kameralle: pimeä sali, ei pihan taivasvaloa
var valmis := false  # katsojat luodaan yksi ruutua kohden: peli pitää kuvan pimeänä siihen asti
var filmi: Node  # mykkafilmi.gd, tehdään ensimmäisellä esityksellä (tee_filmi)
const KANGASKERROS := 1 << 10

var hehku := 0.0  # kankaan valon määrä salissa (peli asettaa kuvan kirkkaudesta)

var _lamput: Array = []  # [OmniLight3D, polttimon materiaali]
var _lamppu_u := 1.0
var _lamppu_kohde := 1.0
var _kangasvalo: OmniLight3D
var _keila: ShaderMaterial
var _kelat: Array = []
var _kone_valo: OmniLight3D
var _pyorii := 0.0
var _t := 0.0
var _katse := {}  # nimi -> [kohde, paino, tavoite]
var _nauru := {}  # nimi -> 0..1
var _nauru_kohde := {}
var _taputus := 0.0
var _keinu := [0.0, 0.0, 0.5, 0.0]  # voima, tavoite, tahti (heilahdusta/s), vaihe
var _taputtaa := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 26
	_mitta = Time.get_ticks_usec()
	_huone()
	_mittaa("_huone")
	_katto()
	_mittaa("_katto")
	_ikkunat()
	_mittaa("_ikkunat")
	_vetoovi()
	_mittaa("_vetoovi")
	_kiskot()
	_mittaa("_kiskot")
	_kangas()
	_mittaa("_kangas")
	_projektori()
	_mittaa("_projektori")
	_penkit()
	_mittaa("_penkit")
	_nurkat()
	_mittaa("_nurkat")
	_poyta()
	_mittaa("_poyta")
	S.yhdista(self)
	_mittaa("S.yhdista(self")
	_valot()
	_mittaa("_valot")
	_ihmiset()


var _mitta := 0


func _mittaa(nimi: String) -> void:
	if OS.get_environment("SALIAIKA") != "":
		print("KG aika %-14s %.0f ms" % [nimi, (Time.get_ticks_usec() - _mitta) / 1000.0])
	_mitta = Time.get_ticks_usec()


static func _aine(laji: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("laji", laji)
	return m


# --- Huone --------------------------------------------------------------------------------------------------------------------------------

const IKKUNAT := [[-1.0, -5.6], [-1.0, -2.3], [-1.0, 2.6], [-1.0, 5.9], [1.0, -5.0], [1.0, 5.0]]  # sivu, z
const IKKUNA := Vector2(1.55, 2.45)
const IKKUNA_Y := 1.35


func _huone() -> void:
	var au := {"vasen": [], "oikea": []}
	for i: Array in IKKUNAT:
		var u: float = float(i[1]) + SISA.y
		au["vasen" if i[0] < 0.0 else "oikea"].append([u - IKKUNA.x / 2.0, u + IKKUNA.x / 2.0, IKKUNA_Y, IKKUNA_Y + IKKUNA.y])
	S.huone(self, SISA, WALL_H, _aine(1), _aine(0), au, VANHA, WALL_H, 0.0)
	# Tiilipilarit seinissä ja päätykolmiot kattoon asti
	for z: float in [-7.0, -3.8, -0.6 - 1.6, 1.3 + 0.0, 4.2, 7.3]:
		S.pinta(self, Vector3(0.14, WALL_H, 0.46), Vector3(-SISA.x + 0.07, WALL_H / 2.0, z), _aine(0))
	for z: float in [-7.0, -3.1, 3.1, 7.0]:
		S.pinta(self, Vector3(0.14, WALL_H, 0.46), Vector3(SISA.x - 0.07, WALL_H / 2.0, z), _aine(0))
	for sz: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := sz * SISA.y
		var p := [Vector3(-SISA.x, WALL_H, z), Vector3(SISA.x, WALL_H, z), Vector3(0, WALL_H + HARJA, z)]
		for i: int in [0, 1, 2]:
			st.set_normal(Vector3(0, 0, -sz))
			st.add_vertex(p[i])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := _aine(0)
		m.render_priority = 0
		mi.material_override = m
		mi.name = "Paatykolmio"
		add_child(mi)
		# Takapuoli: kaksipuolinen varmuuden vuoksi ohuella laatikolla ulkona
		S.laatikko(self, Vector3(SISA.x * 2.0, HARJA, 0.05), Vector3(0, WALL_H + HARJA / 2.0, z + sz * 0.06), B.mat(Color(0.10, 0.05, 0.04)))


## Puiset kattotuolit: vaakahirsi, harjapystytuki, vinotuet ja orret; ponttilaudoitus nokinen.
func _katto() -> void:
	var kulma := atan2(HARJA, SISA.x)
	var lape := SISA.x / cos(kulma)
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * SISA.x / 2.0, WALL_H + HARJA / 2.0 + 0.10, 0)
		S.puu(self, Vector3(lape + 0.1, 0.04, SISA.y * 2.0), c, VANHA.darkened(0.35), Vector3(0, 0, -sx * rad_to_deg(kulma)), 0.85)
		for i in 24:  # ponttilautojen saumat
			var z := -SISA.y + 0.35 + i * 0.72
			S.laatikko(self, Vector3(lape, 0.006, 0.012), c + Vector3(0, -0.022, z).rotated(Vector3(0, 0, 1), 0.0), B.mat(Color(0.03, 0.024, 0.02)), Vector3(0, 0, -sx * rad_to_deg(kulma)))
		for k in 3:  # orret
			var x := sx * (0.6 + k * 1.35)
			S.puu(self, Vector3(0.10, 0.13, SISA.y * 2.0), Vector3(x, WALL_H + HARJA * (1.0 - absf(x) / SISA.x) + 0.005, 0), VANHA, Vector3(0, 0, -sx * rad_to_deg(kulma)), 0.8)
	for z: float in [-7.4, -4.5, -1.6, 1.3, 4.2, 7.1]:
		S.puu(self, Vector3(SISA.x * 2.0, 0.21, 0.16), Vector3(0, WALL_H - 0.12, z), VANHA, Vector3.ZERO, 0.8)
		S.puu(self, Vector3(0.15, HARJA, 0.14), Vector3(0, WALL_H + HARJA / 2.0 - 0.04, z), VANHA, Vector3.ZERO, 0.8)
		for sx: float in [-1.0, 1.0]:
			var a := Vector3(sx * 0.10, WALL_H + 0.02, z)
			var b := Vector3(sx * 1.75, WALL_H + HARJA * (1.0 - 1.75 / SISA.x) - 0.02, z)
			var d := b - a
			S.puu(self, Vector3(d.length(), 0.11, 0.11), (a + b) / 2.0, VANHA.lightened(0.04), Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))), 0.8)
			# Seinäkonsoli hirren alla
			var e := Vector3(sx * (SISA.x - 0.05), WALL_H - 0.95, z)
			var f := Vector3(sx * (SISA.x - 0.72), WALL_H - 0.24, z)
			var g := f - e
			S.puu(self, Vector3(g.length(), 0.10, 0.11), (e + f) / 2.0, VANHA.lightened(0.02), Vector3(0, 0, rad_to_deg(atan2(g.y, g.x))), 0.8)
			for kx: float in [0.35, 0.55]:  # pultit
				S.osa(self, B.cyl(0.016, 0.016, 0.02, 8), Vector3(sx * (SISA.x - kx), WALL_H - 0.10, z + 0.09), K.rosteri(Color(0.22, 0.20, 0.19)), Vector3(90, 0, 0))


## Korkeat ruutuikkunat, joiden eteen on ripustettu mustat pimennysverhot: päivänvalo jää raoksi reunaan.
func _ikkunat() -> void:
	var musta := K.kangas(Color(0.030, 0.029, 0.033), 5)
	for k in IKKUNAT.size():
		var i: Array = IKKUNAT[k]
		var p := Vector3(i[0] * SISA.x, IKKUNA_Y, i[1])
		var etu := Vector3(-i[0], 0, 0)
		var n: Node3D = S.aseta(self, S.ikkuna(IKKUNA.x, IKKUNA.y, 3, 5, Color(0.70, 0.68, 0.60), {"lauta_c": Color(0.42, 0.40, 0.36)}), p, etu)
		for m: Variant in n.get_meta("taivas"):
			(m as StandardMaterial3D).albedo_color = (m as StandardMaterial3D).albedo_color.lightened(0.1)
		var v := Osat.verho(IKKUNA.x + 0.16, IKKUNA.y + 0.42, Color(0.030, 0.029, 0.033), 1.5)
		v.material_override = musta
		v.set_meta("pehmea", true)
		var ofs: float = [-0.05, 0.04, 0.0, -0.06, 0.05, 0.0][k]
		S.aseta(self, v, p + etu * 0.13 + Vector3(0, IKKUNA.y + 0.20, ofs), etu)
		var t := p + Vector3(etu.x * 0.13, IKKUNA.y + 0.22, 0)
		K.putki(self, t + Vector3(0, 0, -0.98), t + Vector3(0, 0, 0.98), 0.012, K.rosteri(Color(0.3, 0.29, 0.28)))
		# Valoraot verhon reunoissa
		for sz: float in [-1.0, 1.0]:
			var lev := 0.018 + 0.014 * ((k * 7 + int(sz)) % 3)
			S.laatikko(self, Vector3(0.004, IKKUNA.y * 0.86, lev), p + Vector3(etu.x * 0.035, IKKUNA.y * 0.5, sz * (IKKUNA.x / 2.0 - lev / 2.0 - 0.05)), B.unshaded(Color(0.62, 0.70, 0.80))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Iso puinen vetoovi pihalle: pystylaudat, X-tuet, kisko ja rullat; lehtien välistä ja alta näkyy päivä.
func _vetoovi() -> void:
	var x := SISA.x - 0.03
	var c := Color(0.27, 0.20, 0.13)
	S.laatikko(self, Vector3(0.02, 3.45, 3.9), Vector3(SISA.x - 0.004, 1.73, 0), B.unshaded(Color(0.75, 0.82, 0.90))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s: float in [-1.0, 1.0]:
		for i in 12:
			S.puu(self, Vector3(0.045, 3.42, 0.156), Vector3(x - 0.02, 1.745, s * (0.012 + 0.08 + i * 0.160)), c.lightened(0.05 * (i * 5 % 3)), Vector3.ZERO, 0.8)
		for y: float in [0.45, 1.75, 3.10]:
			S.puu(self, Vector3(0.05, 0.16, 1.92), Vector3(x - 0.065, y, s * 0.97), c.darkened(0.12), Vector3.ZERO, 0.8)
		for q: Array in [[0.45, 1.75], [1.75, 3.10]]:
			var a := Vector3(x - 0.065, q[0], s * 0.10)
			var b := Vector3(x - 0.065, q[1], s * 1.86)
			var d := b - a
			S.puu(self, Vector3(0.042, 0.13, d.length() - 0.12), (a + b) / 2.0, c.darkened(0.08), Vector3(-rad_to_deg(atan2(d.y, d.z)), 0, 0), 0.8)
		for zz: float in [0.35, 1.60]:
			S.laatikko(self, Vector3(0.02, 0.34, 0.07), Vector3(x - 0.10, 3.40, s * zz), K.rosteri(Color(0.17, 0.16, 0.16)))
			S.osa(self, B.cyl(0.06, 0.06, 0.03, 18), Vector3(x - 0.10, 3.585, s * zz), K.rosteri(Color(0.24, 0.23, 0.22)), Vector3(0, 0, 90))
	S.laatikko(self, Vector3(0.05, 0.07, 6.6), Vector3(x - 0.10, 3.52, 0), K.rosteri(Color(0.20, 0.19, 0.185)))
	S.laatikko(self, Vector3(0.06, 0.05, 0.62), Vector3(x - 0.11, 1.18, 0.02), K.rosteri(Color(0.26, 0.25, 0.24)))  # salpa
	S.puu(self, Vector3(0.16, 0.24, 4.4), Vector3(SISA.x - 0.08, 3.80, 0), VANHA, Vector3.ZERO, 0.8)  # ylityshirsi
	S.aseta(self, S.poistumiskyltti(), Vector3(SISA.x - 0.17, 4.10, 0), OIK)


## Kiskot ovelta tallin poikki; tarkastuskuoppa on peitetty lankuilla katsojien ja projektorin tieltä.
func _kiskot() -> void:
	var teras := K.rosteri(Color(0.36, 0.33, 0.31))
	var ruoste := B.mat(Color(0.20, 0.115, 0.075))
	for z: float in [-0.76, 0.76]:
		S.laatikko(self, Vector3(SISA.x * 2.0 - 0.6, 0.03, 0.066), Vector3(-0.3, 0.012, z), ruoste)
		S.laatikko(self, Vector3(SISA.x * 2.0 - 0.6, 0.012, 0.052), Vector3(-0.3, 0.032, z), teras)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 36:
		var x := -SISA.x + 0.62 + i * 0.202
		S.puu(self, Vector3(0.192, 0.035, 1.26), Vector3(x, 0.0175 + rng.randf_range(-0.002, 0.004), rng.randf_range(-0.015, 0.015)), Color(0.34, 0.27, 0.19).lightened(rng.randf_range(-0.10, 0.10)), Vector3(0, rng.randf_range(-0.5, 0.5), 0), 0.85)


# --- Kangas ja projektori ---------------------------------------------------------------------------------------------------------------------

func _kangas() -> void:
	var k := KANGAS_KOKO
	var q := QuadMesh.new()
	q.size = k
	kangas = ShaderMaterial.new()
	kangas.shader = KANGASAINE
	var mi := MeshInstance3D.new()
	mi.name = "Valkokangas"
	mi.mesh = q
	mi.position = KANGAS
	mi.material_override = kangas
	mi.layers = KANGASKERROS
	mi.set_meta("liikkuu", true)
	add_child(mi)
	# Musta reunus, puukehys, pingotusnarut ja jalat
	var musta := K.kangas(Color(0.022, 0.022, 0.025), 5)
	for s: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(k.x + 0.24, 0.12, 0.006), KANGAS + Vector3(0, s * (k.y / 2.0 + 0.06), -0.004), musta)
		S.laatikko(self, Vector3(0.12, k.y, 0.006), KANGAS + Vector3(s * (k.x / 2.0 + 0.06), 0, -0.004), musta)
		S.puu(self, Vector3(0.07, k.y + 1.62, 0.05), Vector3(KANGAS.x + s * (k.x / 2.0 + 0.23), (k.y + 1.62) / 2.0, KANGAS.z - 0.02), PUU.lightened(0.16))
		S.puu(self, Vector3(k.x + 0.53, 0.07, 0.05), KANGAS + Vector3(0, s * (k.y / 2.0 + 0.20), -0.02), PUU.lightened(0.12))
		S.puu(self, Vector3(0.08, 0.06, 1.0), Vector3(KANGAS.x + s * (k.x / 2.0 + 0.23), 0.03, KANGAS.z + 0.08), PUU.lightened(0.1))
		for sz: float in [-1.0, 1.0]:
			var a := Vector3(KANGAS.x + s * (k.x / 2.0 + 0.23), 0.05, KANGAS.z + 0.08 + sz * 0.45)
			var b := Vector3(KANGAS.x + s * (k.x / 2.0 + 0.23), 0.62, KANGAS.z)
			K.putki(self, a, b, 0.012, K.puu(PUU, 1))
		S.puu(self, Vector3(0.30, 0.16, 0.22), Vector3(KANGAS.x + s * (k.x / 2.0 + 0.23), 0.14, KANGAS.z + 0.34), Color(0.30, 0.13, 0.09))  # painona ratapölkyn pala
	var e := S.Era.new()
	for i in 13:
		var x := -k.x / 2.0 + i * k.x / 12.0
		for s: float in [-1.0, 1.0]:
			Osat.rima(e, KANGAS + Vector3(x, s * (k.y / 2.0 + 0.10), 0.002), KANGAS + Vector3(x + 0.03 * (1 if i % 2 == 0 else -1), s * (k.y / 2.0 + 0.19), 0.006), 0.004, 0.004, Color(0.82, 0.79, 0.70))
	for i in 9:
		var y := -k.y / 2.0 + i * k.y / 8.0
		for s: float in [-1.0, 1.0]:
			Osat.rima(e, KANGAS + Vector3(s * (k.x / 2.0 + 0.10), y, 0.002), KANGAS + Vector3(s * (k.x / 2.0 + 0.215), y + 0.02, 0.006), 0.004, 0.004, Color(0.82, 0.79, 0.70))
	e.valmis(self, "Pingotusnarut")
	var b := B.sign_plate(self, "VALENTIN VAALA -ELOKUVAPÄIVÄT", Color(0.93, 0.90, 0.80), Color(0.46, 0.08, 0.08), 0.30, 46, Color(0.46, 0.08, 0.08), "antiikva", {"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	b.position = Vector3(KANGAS.x, KANGAS.y + k.y / 2.0 + 0.50, KANGAS.z + 0.02)
	# Koivut maitotonkissa kankaan sivuilla
	for x: float in [KANGAS.x - 2.35, KANGAS.x + 2.40]:
		_koivu(Vector3(x, 0, KANGAS.z + 0.35), 2.35)


func _koivu(p: Vector3, h: float) -> void:
	var m := Muoto.new()
	m.sorvi(p, Vector3.UP, [Vector2(0, 0), Vector2(0.16, 0), Vector2(0.17, 0.02), Vector2(0.17, 0.40), Vector2(0.105, 0.50), Vector2(0.105, 0.56), Vector2(0.125, 0.58), Vector2(0.11, 0.58), Vector2(0.09, 0.50), Vector2(0, 0.48)], K.rosteri(Color(0.52, 0.53, 0.53)), 28)
	m.solmu(self, "Maitotonkka")
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p.x * 100.0)
	var lehti := S.Era.new()
	for i in 5:
		var a := TAU * i / 5.0 + rng.randf()
		var karki := p + Vector3(cos(a) * 0.30, h * rng.randf_range(0.72, 1.0), sin(a) * 0.22)
		var alku := p + Vector3(cos(a) * 0.04, 0.45, sin(a) * 0.04)
		Osat.rima(e, alku, karki, 0.018, 0.018, Color(0.82, 0.80, 0.74) if i < 3 else Color(0.35, 0.25, 0.18))
		for j in 9:
			var u := 0.38 + 0.62 * j / 8.0
			var q := alku.lerp(karki, u)
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 0.7), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.12, 0.26)
			Osat.rima(e, q, q + d, 0.004, 0.004, Color(0.30, 0.20, 0.14))
			for k in 9:
				var r := q + d * rng.randf_range(0.25, 1.1) + Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.07, 0.05), rng.randf_range(-0.06, 0.06))
				lehti.laatikko(Vector3(0.036, 0.002, 0.044), r, Color(0.20, 0.36, 0.11).lightened(rng.randf_range(0.0, 0.18)), Vector3(rng.randf_range(-70, 70), rng.randf_range(0, 360), rng.randf_range(-70, 70)))
	e.valmis(self, "Oksat")
	lehti.valmis(self, "Lehdet")


## 16 mm koteloprojektori lankuista tehdyllä telineellä: kylki auki kuten esikuvassa, lamppukotelo ripoineen, objektiivi, hammasrattaat ja kelat
## varsissaan. Kelat pyörivät esityksen aikana, ja kotelon raoista vuotaa valoa.
func _projektori() -> void:
	var t := TELINE
	for sx: float in [-0.30, 0.30]:
		for sz: float in [-0.24, 0.24]:
			S.puu(self, Vector3(0.07, TELINE_H - 0.04, 0.07), t + Vector3(sx, (TELINE_H - 0.04) / 2.0, sz), PUU.lightened(0.14), Vector3.ZERO, 0.75)
		S.puu(self, Vector3(0.03, 0.10, 0.62), t + Vector3(sx, 0.42, 0), PUU.lightened(0.10), Vector3.ZERO, 0.75)
	for sz: float in [-0.24, 0.24]:
		var d := Vector3(0.56, 0.80, 0)
		S.puu(self, Vector3(d.length(), 0.08, 0.022), t + Vector3(0, 0.85, sz * 1.18), PUU.lightened(0.08), Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))), 0.75)
	S.puu(self, Vector3(0.78, 0.04, 0.64), t + Vector3(0, TELINE_H - 0.02, 0), PUU.lightened(0.18), Vector3.ZERO, 0.7)
	S.puu(self, Vector3(0.70, 0.03, 0.56), t + Vector3(0, 0.485, 0), PUU.lightened(0.12), Vector3.ZERO, 0.75)
	S.aseta(self, Osat.filmipurkit(5, 0.17, 8), t + Vector3(-0.10, 0.50, 0.02))
	S.este(self, Vector3(0.8, 1.6, 0.7), t + Vector3(0, 0.8, 0))
	var y0 := TELINE_H
	var z0 := t.z - 0.02
	var rypytys := B.mat(Color(0.105, 0.115, 0.125))
	var teras := K.rosteri(Color(0.68, 0.68, 0.66))
	var tumma := B.mat(Color(0.035, 0.035, 0.04))
	# Kotelo: pohja, selkä, päädyt ja katto; avoin kylki -X
	var kx := t.x + 0.02
	S.osa(self, S.pehmuste(Vector3(0.24, 0.075, 0.44), 0.012), Vector3(kx, y0 + 0.045, z0), rypytys)
	S.osa(self, S.pehmuste(Vector3(0.03, 0.34, 0.44), 0.010), Vector3(kx + 0.105, y0 + 0.25, z0), rypytys)
	S.osa(self, S.pehmuste(Vector3(0.24, 0.34, 0.03), 0.010), Vector3(kx, y0 + 0.25, z0 + 0.205), rypytys)
	S.osa(self, S.pehmuste(Vector3(0.24, 0.17, 0.03), 0.010), Vector3(kx, y0 + 0.165, z0 - 0.205), rypytys)
	S.osa(self, S.pehmuste(Vector3(0.24, 0.035, 0.44), 0.014), Vector3(kx, y0 + 0.425, z0), rypytys)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.osa(self, B.cyl(0.014, 0.016, 0.012, 12), Vector3(kx + sx * 0.09, y0 + 0.005, z0 + sz * 0.18), tumma)
			S.osa(self, S.pehmuste(Vector3(0.03, 0.03, 0.03), 0.008), Vector3(kx + sx * 0.108, y0 + 0.022, z0 + sz * 0.208), teras)
	var mo := Muoto.new()
	mo.putki([Vector3(kx, y0 + 0.44, z0 - 0.09), Vector3(kx, y0 + 0.475, z0 - 0.07), Vector3(kx, y0 + 0.48, z0), Vector3(kx, y0 + 0.475, z0 + 0.07), Vector3(kx, y0 + 0.44, z0 + 0.09)], 0.009, tumma, 10)
	# Koneisto avoimessa kyljessä: runkolevy, lamppukotelo ripoineen, portti, objektiivi, hammasrattaat, nupit
	var px := kx + 0.055
	S.laatikko(self, Vector3(0.02, 0.31, 0.38), Vector3(px, y0 + 0.24, z0), B.mat(Color(0.075, 0.08, 0.088)))
	var lamppu := Vector3(px - 0.055, y0 + 0.285, z0 + 0.085)
	mo.sorvi(lamppu - Vector3(0, 0.075, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.040, 0), Vector2(0.044, 0.01), Vector2(0.044, 0.15), Vector2(0.036, 0.165), Vector2(0, 0.168)], tumma, 24)
	for i in 9:
		mo.sorvi(lamppu + Vector3(0, -0.062 + i * 0.0155, 0), Vector3.UP, [Vector2(0.040, 0), Vector2(0.050, 0.001), Vector2(0.050, 0.004), Vector2(0.040, 0.005)], tumma, 24)
	var ly := LINSSI.y
	S.osa(self, S.pehmuste(Vector3(0.055, 0.075, 0.05), 0.008), Vector3(px - 0.055, ly, z0 - 0.02), teras)
	mo.tanko(Vector3(t.x, ly, z0 - 0.04), Vector3(t.x, ly, LINSSI.z + 0.06), 0.027, teras, -1.0, 26)
	mo.tanko(Vector3(t.x, ly, LINSSI.z + 0.06), Vector3(t.x, ly, LINSSI.z), 0.031, tumma, 0.029, 26)
	mo.tanko(Vector3(t.x, ly, LINSSI.z + 0.035), Vector3(t.x, ly, LINSSI.z + 0.05), 0.034, teras, -1.0, 26)
	for q: Vector2 in [Vector2(0.375, -0.10), Vector2(0.185, -0.085), Vector2(0.155, 0.045), Vector2(0.375, 0.155)]:
		mo.tanko(Vector3(px - 0.01, y0 + q.x, z0 + q.y), Vector3(px - 0.052, y0 + q.x, z0 + q.y), 0.021, teras, -1.0, 22)
		mo.tanko(Vector3(px - 0.05, y0 + q.x, z0 + q.y), Vector3(px - 0.054, y0 + q.x, z0 + q.y), 0.026, teras, -1.0, 22)
	for i in 3:
		mo.tanko(Vector3(px - 0.01, y0 + 0.115, z0 - 0.13 + i * 0.075), Vector3(px - 0.035, y0 + 0.115, z0 - 0.13 + i * 0.075), 0.013, B.mat(Color(0.75, 0.73, 0.66)) if i < 2 else B.mat(Color(0.62, 0.09, 0.07)), 0.011, 16)
	# Varret ja kelat: edessä täysi, takana kertyvä
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var a := Vector3(px - 0.005, y0 + 0.40, z0 + s * 0.15)
		var b := Vector3(px - 0.005, y0 + 0.66, z0 + s * 0.31)
		mo.tanko(a, b, 0.012, rypytys, 0.010, 12)
		mo.tanko(b + Vector3(0.012, 0, 0), b - Vector3(0.05, 0, 0), 0.010, teras, -1.0, 14)
		var kela := Osat.kela(0.155, 0.85 if k == 0 else 0.25, 0.022)
		kela.position = b - Vector3(0.036, 0, 0)
		kela.rotation_degrees.z = 90.0
		kela.set_meta("liikkuu", true)
		add_child(kela)
		_kelat.append(kela)
	mo.solmu(self, "Projektori")
	var e := S.Era.new()
	var fx := px - 0.036
	Osat.nauha(e, [Vector3(fx, y0 + 0.555, z0 - 0.215), Vector3(fx, y0 + 0.395, z0 - 0.115), Vector3(fx, y0 + 0.36, z0 - 0.078), Vector3(fx, ly + 0.05, z0 - 0.052), Vector3(fx, ly - 0.05, z0 - 0.052), Vector3(fx, y0 + 0.205, z0 - 0.095),
		Vector3(fx, y0 + 0.165, z0 - 0.075), Vector3(fx, y0 + 0.132, z0 + 0.045), Vector3(fx, y0 + 0.165, z0 + 0.068), Vector3(fx, y0 + 0.375, z0 + 0.178), Vector3(fx, y0 + 0.59, z0 + 0.275)], 0.016)
	e.valmis(self, "Filminauha")
	var lasi := S.osa(self, B.cyl(0.024, 0.024, 0.004, 24), Vector3(t.x, ly, LINSSI.z - 0.001), K.hehku(Color(1.0, 0.95, 0.82), 0.0), Vector3(90, 0, 0))
	lasi.name = "Linssi"
	lasi.set_meta("liikkuu", true)
	lasi.material_override = (lasi.material_override as StandardMaterial3D).duplicate()
	_linssi = lasi.material_override
	K.putkiketju(self, [Vector3(kx + 0.08, y0 + 0.05, z0 + 0.22), Vector3(kx + 0.08, y0 + 0.02, z0 + 0.31), Vector3(kx + 0.09, 0.9, z0 + 0.36), Vector3(kx + 0.12, 0.02, z0 + 0.42), Vector3(2.6, 0.012, 2.35), Vector3(SISA.x - 0.12, 0.012, 2.5), Vector3(SISA.x - 0.02, 0.30, 2.5)], 0.006, tumma)
	S.aseta(self, S.sahko(1), Vector3(SISA.x - 0.005, 0.32, 2.5), OIK)
	# Valokeila pölyineen
	var mi := Osat.keila(self, LINSSI, KANGAS, KANGAS_KOKO.length() / 2.0 * 0.80, 0.05)
	mi.set_meta("liikkuu", true)
	mi.set_meta("pehmea", true)  # valoa, ei esine: katsojan pää saa olla keilassa
	_keila = ShaderMaterial.new()
	_keila.shader = _keilavarjostin()
	mi.material_override = _keila
	mi.visible = true


var _linssi: StandardMaterial3D


static func _keilavarjostin() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Projektorin valokeila: kirkkaampi linssin luona, juovat kuvan mukaan ja leijuva pöly. Reunat häipyvät katsekulman mukaan.
uniform float teho = 0.0;
uniform float aika = 0.0;
varying vec3 p;
float h21(vec2 q) { q = fract(q * vec2(123.34, 456.21)); q += dot(q, q + 45.32); return fract(q.x * q.y); }
float koh(vec2 q) { vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() { p = VERTEX; }
void fragment() {
	float u = UV.y;  // 0 linssillä, 1 kankaalla
	float kulma = UV.x * 24.0;
	float juova = 0.55 + 0.9 * koh(vec2(kulma, aika * 0.35)) * koh(vec2(kulma * 2.7 + 5.0, aika * 0.22));
	float savu = 0.6 + 0.7 * koh(vec2(kulma * 0.35 + aika * 0.05, u * 7.0 - aika * 0.10));
	float reuna = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.4);
	float a = teho * juova * savu * reuna * mix(0.13, 0.010, smoothstep(0.0, 0.62, u)) * smoothstep(1.0, 0.97, u);
	ALBEDO = vec3(1.0, 0.94, 0.80);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
	return s


# --- Kalusteet ------------------------------------------------------------------------------------------------------------------------------------

func _penkit() -> void:
	for z: float in RIVIT:
		for x: float in PENKKI_X:
			S.aseta(self, S.rimapenkki(PENKKI_LEV, Color(0.46, 0.29, 0.15), Color(0.10, 0.13, 0.11), true), Vector3(x, 0, z), Vector3(0, 0, -1))
	# Takit ja kassi tyhjällä takarivillä, ohjelmalehtisiä penkeillä
	var e := S.Era.new()
	for q: Array in [[1.25, 2, 12.0], [2.75, 2, -20.0], [-0.30, 3, 25.0], [0.45, 3, -8.0], [1.70, 3, 14.0]]:
		var p := Vector3(q[0], PENKKI_Y + 0.016, float(RIVIT[q[1]]) + 0.02)
		e.laatikko(Vector3(0.105, 0.002, 0.148), p, Color(0.93, 0.90, 0.80), Vector3(0, q[2], 0))
		e.laatikko(Vector3(0.085, 0.0006, 0.020), p + Vector3(0, 0.0014, 0) + Basis(Vector3.UP, deg_to_rad(q[2])) * Vector3(0, 0, -0.05), Color(0.46, 0.08, 0.08), Vector3(0, q[2], 0))
		for r in 5:
			e.laatikko(Vector3(0.075 - 0.012 * (r % 3), 0.0006, 0.0035), p + Vector3(0, 0.0014, 0) + Basis(Vector3.UP, deg_to_rad(q[2])) * Vector3(0, 0, -0.02 + r * 0.014), Color(0.35, 0.33, 0.30), Vector3(0, q[2], 0))
	e.valmis(self, "Ohjelmalehtiset")


## Tallin omat tavarat reunoilla: työpöytä ruuvipenkkeineen, tynnyrit, signaalilyhdyt, ratapölkkypino ja kahvipöytä.
func _nurkat() -> void:
	# Vasen seinä kankaan ja pöydän välissä: signaalilyhdyt hyllyllä, avaimet seinällä
	var x := -SISA.x
	S.puu(self, Vector3(0.24, 0.03, 1.35), Vector3(x + 0.26, 1.62, -3.95), PUU, Vector3.ZERO, 0.75)
	for sz: float in [-0.5, 0.5]:
		S.puu(self, Vector3(0.22, 0.03, 0.03), Vector3(x + 0.25, 1.53, -3.95 + sz), VANHA)
	for i in 3:
		_lyhty(Vector3(x + 0.27, 1.635, -4.38 + i * 0.42), [Color(0.70, 0.08, 0.06), Color(0.10, 0.45, 0.22), Color(0.85, 0.80, 0.62)][i])
	var e := S.Era.new()
	var teras := Color(0.30, 0.30, 0.31)
	# Tynnyrit ja öljykannut vasemmassa etukulmassa
	for q: Array in [[Vector3(-3.55, 0, -7.75), Color(0.16, 0.22, 0.30)], [Vector3(-3.60, 0, -7.08), Color(0.26, 0.12, 0.08)]]:
		var p: Vector3 = q[0]
		e.lierio(0.29, 0.29, 0.88, p + Vector3(0, 0.44, 0), q[1], Vector3.ZERO, 30)
		for y: float in [0.02, 0.30, 0.58, 0.87]:
			e.lierio(0.302, 0.302, 0.02, p + Vector3(0, y, 0), (q[1] as Color).lightened(0.08), Vector3.ZERO, 30)
		e.lierio(0.03, 0.03, 0.02, p + Vector3(0.16, 0.89, 0.05), teras, Vector3.ZERO, 12)
	# Oikea etukulma: pölkkypino ja kiskopihdit
	for i in 7:
		var r := i / 3
		S.puu(self, Vector3(0.22, 0.16, 1.5), Vector3(3.20 + (i % 3) * 0.26 + r * 0.10 - (0.0 if i < 6 else -0.12), 0.08 + r * 0.165, -7.45), Color(0.17, 0.125, 0.09).lightened(0.04 * (i % 3)), Vector3(0, [2.0, -1.0, 1.0, -3.0, 2.0, 0.0, 4.0][i], 0), 0.9)
	for s: float in [-1.0, 1.0]:
		Osat.rima(e, Vector3(3.55 + s * 0.02, 0.55, -6.98), Vector3(3.55 + s * 0.16, 1.62, -7.95), 0.026, 0.026, teras.darkened(0.2))
	# Takaosa: työpöytä, ruuvipenkki ja työkalutaulu takaseinällä
	var bz := SISA.y
	S.puu(self, Vector3(2.6, 0.07, 0.62), Vector3(-1.6, 0.86, bz - 0.36), PUU, Vector3.ZERO, 0.8)
	for sx: float in [-2.75, -1.6, -0.45]:
		S.puu(self, Vector3(0.09, 0.83, 0.52), Vector3(sx, 0.415, bz - 0.36), VANHA, Vector3.ZERO, 0.85)
	S.puu(self, Vector3(2.4, 0.95, 0.025), Vector3(-1.6, 1.72, bz - 0.02), Color(0.42, 0.34, 0.23), Vector3.ZERO, 0.85)
	e.laatikko(Vector3(0.11, 0.10, 0.20), Vector3(-2.35, 0.95, bz - 0.50), Color(0.13, 0.22, 0.20))
	e.laatikko(Vector3(0.12, 0.09, 0.05), Vector3(-2.35, 1.03, bz - 0.55), Color(0.13, 0.22, 0.20).lightened(0.05))
	e.laatikko(Vector3(0.12, 0.09, 0.05), Vector3(-2.35, 1.03, bz - 0.66), Color(0.13, 0.22, 0.20).lightened(0.05))
	e.lierio(0.008, 0.008, 0.22, Vector3(-2.35, 0.96, bz - 0.74), teras, Vector3(0, 0, 90), 8)
	for i in 8:  # kiintoavaimet kokojärjestyksessä
		var l := 0.42 - i * 0.034
		var ax := -2.55 + i * 0.13
		e.laatikko(Vector3(0.024, l, 0.008), Vector3(ax, 1.98 - l / 2.0, bz - 0.045), teras.lightened(0.05 * (i % 2)))
		for yy: float in [1.98, 1.98 - l]:
			e.lierio(0.026, 0.026, 0.010, Vector3(ax, yy, bz - 0.045), teras.lightened(0.05), Vector3(90, 0, 0), 12)
	for i in 3:
		var hx := -1.30 + i * 0.24
		e.laatikko(Vector3(0.028, 0.40, 0.022), Vector3(hx, 1.75, bz - 0.05), Color(0.46, 0.33, 0.20))
		e.laatikko(Vector3(0.13, 0.05, 0.045), Vector3(hx, 1.97, bz - 0.055), teras.darkened(0.2))
	e.valmis(self, "Tallin tavarat")
	# Kahvipöytä oven vieressä: termoskannut, mukit, pullalautanen ja lipas
	var kp := Vector3(3.35, 0, 4.0)
	S.puu(self, Vector3(0.72, 0.03, 1.5), kp + Vector3(0, 0.73, 0), Color(0.55, 0.42, 0.27))
	S.laatikko(self, Vector3(0.76, 0.006, 1.54), kp + Vector3(0, 0.748, 0), K.kangas(Color(0.86, 0.84, 0.76), 5))
	for sz: float in [-0.65, 0.65]:
		for sx: float in [-0.3, 0.3]:
			K.putki(self, kp + Vector3(sx, 0, sz), kp + Vector3(sx, 0.715, sz), 0.014, K.kromi())
	var ke := S.Era.new()
	for i in 2:
		var tp := kp + Vector3(0.12, 0.752, -0.45 + i * 0.17)
		ke.lierio(0.055, 0.060, 0.23, tp + Vector3(0, 0.115, 0), [Color(0.62, 0.10, 0.08), Color(0.12, 0.24, 0.42)][i], Vector3.ZERO, 22)
		ke.lierio(0.035, 0.052, 0.045, tp + Vector3(0, 0.25, 0), Color(0.10, 0.10, 0.11), Vector3.ZERO, 20)
		ke.laatikko(Vector3(0.016, 0.13, 0.022), tp + Vector3(-0.08, 0.13, 0), Color(0.10, 0.10, 0.11))
	for i in 8:
		ke.lierio(0.036, 0.028, 0.075, kp + Vector3(-0.18 + (i % 2) * 0.09, 0.79, -0.05 + (i / 2) * 0.09), Color(0.94, 0.93, 0.89), Vector3.ZERO, 16)
	ke.lierio(0.13, 0.10, 0.012, kp + Vector3(0.02, 0.76, 0.48), Color(0.90, 0.89, 0.84), Vector3.ZERO, 28)
	for i in 6:
		var a := TAU * i / 6.0
		ke.pallo(0.042, kp + Vector3(0.02 + cos(a) * 0.07, 0.785, 0.48 + sin(a) * 0.07), Color(0.62, 0.36, 0.14), Vector3(1, 0.62, 1))
	ke.valmis(self, "Kahvitarjoilu")
	Kyltit.lappu(self, "KAHVI JA PULLA\n5 mk", {"fontti": "tussi", "font": 18}).transform = Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -0.2), kp + Vector3(-0.375, 0.60, 0.1))
	S.aseta(self, S.sammutin(), Vector3(SISA.x - 0.005, 0.55, 2.95 - 0.55), OIK)
	S.aseta(self, S.kello(0.17, 13.0 * 60.0), Vector3(KANGAS.x + 2.95, 3.0, -SISA.y), Vector3(0, 0, 1))


func _lyhty(p: Vector3, lasi: Color) -> void:
	var m := Muoto.new()
	var musta := B.mat(Color(0.055, 0.055, 0.06))
	m.sorvi(p, Vector3.UP, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.02), Vector2(0.066, 0.03), Vector2(0.066, 0.18), Vector2(0.050, 0.205), Vector2(0.030, 0.215), Vector2(0.030, 0.24), Vector2(0.042, 0.245), Vector2(0.020, 0.262), Vector2(0, 0.264)], musta, 22)
	m.tanko(p + Vector3(0.05, 0.105, 0), p + Vector3(0.088, 0.105, 0), 0.047, musta, -1.0, 24)
	m.putki([p + Vector3(0, 0.20, -0.068), p + Vector3(0, 0.29, -0.055), p + Vector3(0, 0.32, 0), p + Vector3(0, 0.29, 0.055), p + Vector3(0, 0.20, 0.068)], 0.0035, musta, 8)
	m.tanko(p + Vector3(0.086, 0.105, 0), p + Vector3(0.094, 0.105, 0), 0.040, K.emali(lasi), 0.030, 24)
	m.solmu(self, "Signaalilyhty")


## Pelaajan pöytä: lankkukansi pukeilla, lukulamppu ja jakkara.
func _poyta() -> void:
	poyta = Node3D.new()
	poyta.name = "Pelipaikka"
	poyta.position = POYTA + Vector3(0, POYTA_H, 0)
	poyta.rotation.y = POYTA_YAW
	add_child(poyta)
	var c := Color(0.40, 0.27, 0.16)
	for i in 3:
		S.puu(poyta, Vector3(POYTA_KOKO.x, 0.034, POYTA_KOKO.y / 3.0 - 0.004), Vector3(0, -0.017, POYDAN_Z + (i - 1) * POYTA_KOKO.y / 3.0), c.lightened(0.05 * (i % 2)), Vector3.ZERO, 0.65)
	for sx: float in [-0.48, 0.48]:
		S.puu(poyta, Vector3(0.07, 0.07, 0.56), Vector3(sx, -0.070, POYDAN_Z), PUU.lightened(0.1), Vector3.ZERO, 0.75)
		for sz: float in [-1.0, 1.0]:
			var a := Vector3(sx, -0.09, POYDAN_Z + sz * 0.10)
			var b := Vector3(sx, -POYTA_H + 0.01, POYDAN_Z + sz * 0.27)
			var d := a - b
			S.puu(poyta, Vector3(0.045, d.length(), 0.06), (a + b) / 2.0, PUU.lightened(0.08), Vector3(-rad_to_deg(atan2(d.z, d.y)) * -1.0, 0, 0), 0.75)
		S.puu(poyta, Vector3(0.03, 0.05, 0.42), Vector3(sx + 0.035, -0.42, POYDAN_Z), PUU, Vector3.ZERO, 0.75)
	var j := K.jakkara(PUU.lightened(0.12), false)
	j.position = Vector3(-0.05, -POYTA_H, 0.66)
	poyta.add_child(j)
	pelaajan_tuoli = j


# --- Valot ja ihmiset ---------------------------------------------------------------------------------------------------------------------------------

func _valot() -> void:
	for q: Vector2 in [Vector2(-1.7, -5.9), Vector2(1.9, -5.9), Vector2(-1.7, -0.2), Vector2(1.9, -0.2), Vector2(-1.7, 5.4), Vector2(1.9, 5.4)]:
		_emalilamppu(Vector3(q.x, 3.35, q.y))
	_kangasvalo = OmniLight3D.new()
	_kangasvalo.position = KANGAS + Vector3(0, -0.1, 1.15)
	_kangasvalo.light_color = Color(1.0, 0.95, 0.85)
	_kangasvalo.light_energy = 0.0
	_kangasvalo.light_cull_mask = 0xFFFFF & ~KANGASKERROS  # kankaasta lähtevä valo ei valaise kangasta itseään
	_kangasvalo.light_size = 0.5
	_kangasvalo.light_specular = 0.35
	_kangasvalo.omni_range = 11.0
	_kangasvalo.omni_attenuation = 0.75
	_kangasvalo.shadow_enabled = true
	_kangasvalo.shadow_blur = 2.0
	add_child(_kangasvalo)
	_kone_valo = S.valo(self, TELINE + Vector3(-0.35, TELINE_H + 0.32, 0.05), Color(1.0, 0.82, 0.55), 0.0, 1.9)
	ymparisto = Environment.new()
	ymparisto.background_mode = Environment.BG_COLOR
	ymparisto.background_color = Color(0.02, 0.02, 0.022)
	ymparisto.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ymparisto.ambient_light_color = Color(0.72, 0.74, 0.82)
	ymparisto.ambient_light_energy = 0.30
	ymparisto.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ymparisto.tonemap_exposure = 1.15
	ymparisto.glow_enabled = true
	ymparisto.glow_intensity = 0.35
	ymparisto.glow_bloom = 0.03
	ymparisto.glow_hdr_threshold = 1.05
	ymparisto.ssao_enabled = true
	ymparisto.ssao_radius = 0.6
	ymparisto.ssao_intensity = 1.6
	var t := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.10, 0.09, 0.08)
	sm.sky_horizon_color = Color(0.46, 0.41, 0.34)
	sm.ground_horizon_color = Color(0.22, 0.17, 0.12)
	sm.ground_bottom_color = Color(0.05, 0.04, 0.03)
	t.sky_material = sm
	ymparisto.sky = t
	ymparisto.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_aseta_valot()


func _emalilamppu(p: Vector3) -> void:
	var m := Muoto.new()
	var vihrea := K.emali(Color(0.07, 0.17, 0.12))
	m.sorvi(p, Vector3.UP, [Vector2(0.200, 0.0), Vector2(0.195, 0.012), Vector2(0.150, 0.060), Vector2(0.080, 0.110), Vector2(0.045, 0.130), Vector2(0.040, 0.19), Vector2(0.018, 0.205), Vector2(0, 0.206)], vihrea, 32)
	m.sorvi(p, Vector3.UP, [Vector2(0.035, 0.118), Vector2(0.075, 0.103), Vector2(0.146, 0.054), Vector2(0.192, 0.006), Vector2(0.200, 0.0)], K.emali(Color(0.90, 0.88, 0.80)), 32)
	m.tanko(p + Vector3(0, 0.20, 0), Vector3(p.x, WALL_H - 0.1, p.z), 0.0045, B.mat(Color(0.05, 0.05, 0.05)))
	m.solmu(self, "Emalilamppu")
	var h := K.hehku(Color(1.0, 0.86, 0.62), 3.0).duplicate() as StandardMaterial3D
	var poltin := S.osa(self, B.sphere(0.042, 16), p + Vector3(0, 0.035, 0), h)
	poltin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := S.valo(self, p + Vector3(0, -0.06, 0), Color(1.0, 0.85, 0.63), 1.0, 7.5)
	l.omni_attenuation = 0.9
	_lamput.append([l, h])


## Katsojat penkeissä, kasvot kankaaseen, ja koneenkäyttäjä projektorin vieressä: yksi hahmo ruutua kohden, ettei peli pysähdy. Kädet
## sovitetaan reisien pintaan vasta, kun hahmo on ollut ruudulla kolme ruutua (limb_points lukee paistetun verkon).
func _ihmiset() -> void:
	_koneenkayttaja()
	for nimi: String in VAKI:
		await get_tree().process_frame
		var v: Array = VAKI[nimi]
		var o := Looks.make(self, v[2])
		o.set_meta("nimi", nimi)
		o.play("Sitting_Idle", 0.0)
		o.anim.advance(float(v[0]) * 0.9 + 3.0)
		Pose.seat(o, Vector3(0, 0, -1), Vector3(v[0], PENKKI_Y, float(RIVIT[v[1]]) + 0.02))
		Pose.feet_to_floor(o, 0.0, Vector3(0, 0, -1))
		yleiso[nimi] = o
		_katse[nimi] = [KANGAS, 0.0, 0.0]
		_nauru[nimi] = 0.0
		_nauru_kohde[nimi] = 0.0
		_taputtaa[nimi] = 0.0
		Pose.nojaa_eteen(o, NOJA)
	for i in 3:
		await get_tree().process_frame
	for nimi: String in VAKI:
		await get_tree().process_frame
		var o: Node3D = yleiso[nimi]
		Pose.hands_on_thighs(o, self, nimi in SYLISSA)
		Pose._fit_hands(o)
	valmis = true
	valmistui.emit()


func _koneenkayttaja() -> void:
	koneenkayttaja = Looks.make(self, {"iakas": true, "hair": "Hair_SimpleParted", "hair_color": Color(0.55, 0.53, 0.50), "mpfb_shirt": "long", "shirt": Color(0.20, 0.27, 0.36), "pants": Color(0.18, 0.17, 0.17), "height": 1.77, "belly": 0.35})
	koneenkayttaja.position = TELINE + Vector3(-0.80, 0, 0.28)
	koneenkayttaja.rotation.y = B.yaw_to(Vector3(0.75, 0, -1))
	koneenkayttaja.play("Idle", 0.0)
	koneenkayttaja.set_meta("nimi", "Koneenkäyttäjä")
	Lakit.latsa(koneenkayttaja)


# --- Ohjaus pelistä ---------------------------------------------------------------------------------------------------------------------------------------

## Salin lamput: 1 = palavat, 0 = pimeä. heti = ilman himmennystä.
func lamput(u: float, heti := false) -> void:
	_lamppu_kohde = u
	if heti:
		_lamppu_u = u
		_aseta_valot()


## Projektori: 0 = seis, 1 = käy; kelat pyörivät ja kotelo hohtaa.
func kone(u: float) -> void:
	_pyorii = u


## Kuva kankaalle: tekstuuri, lampun teho, onko filmiä portissa ja filmin ruudun numero. kirkkaus = kuvan keskikirkkaus 0..1 salin valoksi.
func kuva(t: Texture2D, teho: float, filmi: float, ruutu: int, kirkkaus: float) -> void:
	kangas.set_shader_parameter("kuva", t)
	kangas.set_shader_parameter("paalla", teho)
	kangas.set_shader_parameter("filmi", filmi)
	kangas.set_shader_parameter("ruutu", float(ruutu % 4096))
	hehku = teho * kirkkaus


## Päät kääntyvät salin pisteeseen kohde (paino 1) tai takaisin kankaaseen (0). osuus = kuinka moni kääntyy.
func katsokaa(kohde: Vector3, paino: float, osuus := 1.0) -> void:
	for nimi: String in _katse:
		if paino > 0.0:
			_katse[nimi][0] = kohde
			_katse[nimi][2] = paino if _rng.randf() < osuus else 0.0
		else:
			_katse[nimi][2] = 0.0


func naurakaa(voima: float) -> void:
	for nimi: String in _nauru_kohde:
		_nauru_kohde[nimi] = voima * _rng.randf_range(0.55, 1.0) if _rng.randf() < 0.35 + 0.65 * voima else 0.0


func taputtakaa(on: bool) -> void:
	_taputus = 1.0 if on else 0.0


## Yleisö keinuu istuallaan musiikin mukana (voima 0..1, tahti heilahdusta sekunnissa).
func keinukaa(voima: float, tahti: float) -> void:
	_keinu[1] = voima
	if voima > 0.0:
		_keinu[2] = tahti


## Mykkäelokuva rakennetaan pala kerrallaan (mykkafilmi.gd rakenna) ja jää salin mukana odottamaan seuraavaa esitystä.
func tee_filmi() -> void:
	filmi = Filmi.new()
	add_child(filmi)
	filmi.rakenna()


func nollaa() -> void:
	keinukaa(0.0, 0.5)
	katsokaa(Vector3.ZERO, 0.0)
	naurakaa(0.0)
	taputtakaa(false)
	for nimi: String in yleiso:
		_katse[nimi][1] = 0.0
		_nauru[nimi] = 0.0


func _aseta_valot() -> void:
	for l: Array in _lamput:
		(l[0] as OmniLight3D).light_energy = 1.05 * _lamppu_u
		(l[0] as OmniLight3D).visible = _lamppu_u > 0.01
		(l[1] as StandardMaterial3D).emission_energy_multiplier = 0.02 + 3.0 * _lamppu_u
		(l[1] as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.62) * (0.15 + 0.85 * _lamppu_u)
	ymparisto.ambient_light_energy = lerpf(0.13, 0.34, _lamppu_u)


func _process(delta: float) -> void:
	_t += delta
	if absf(_lamppu_u - _lamppu_kohde) > 0.001:
		_lamppu_u = move_toward(_lamppu_u, _lamppu_kohde, delta * 0.9)
		_aseta_valot()
	_kangasvalo.light_energy = lerpf(_kangasvalo.light_energy, 2.6 * hehku, 1.0 - exp(-20.0 * delta))
	_kangasvalo.visible = _kangasvalo.light_energy > 0.01
	_keila.set_shader_parameter("teho", hehku * 1.4 + (0.25 if hehku > 0.0 else 0.0))
	_keila.set_shader_parameter("aika", fmod(_t, 600.0))
	_linssi.emission_energy_multiplier = 7.0 * clampf(hehku * 2.0, 0.0, 1.0)
	_kone_valo.light_energy = 0.9 * _pyorii * (0.9 + 0.1 * sin(_t * 113.0))
	for i in _kelat.size():
		(_kelat[i] as Node3D).rotate_object_local(Vector3.UP, -delta * _pyorii * [2.6, 5.2][i])
	_keinu[0] = move_toward(_keinu[0], _keinu[1], delta * 0.5)
	_keinu[3] = fmod(float(_keinu[3]) + delta * float(_keinu[2]), 1000.0)
	for nimi: String in yleiso:
		_elehdi(yleiso[nimi], nimi, delta)


func _elehdi(o: Node3D, nimi: String, delta: float) -> void:
	var k: Array = _katse[nimi]
	k[1] = move_toward(k[1], k[2], delta * 1.9)
	var u: float = smoothstep(0.0, 1.0, k[1])
	var paa := o.position + Vector3(0, 0.78, 0)
	var vaihe := float(VAKI[nimi][0]) * 2.3
	# Oletuksena katse kankaan keskelle
	var y0 := _suunta(o, KANGAS - paa)
	var y1 := _suunta(o, (k[0] as Vector3) - paa)
	var y := lerpf(y0, clampf(y1, -1.35, 1.35), u) + 0.03 * sin(_t * 0.4 + vaihe)
	_nauru[nimi] = move_toward(_nauru[nimi], _nauru_kohde[nimi], delta * 2.0)
	var n: float = _nauru[nimi]
	var hyts := n * sin(_t * 17.0 + vaihe)
	var selka := Vector3.RIGHT * (-NOJA * 0.45 + 0.05 * n + 0.022 * hyts) + Vector3.BACK * (0.045 * float(_keinu[0]) * sin(float(_keinu[3]) * TAU + 0.35 * sin(vaihe)))
	o.set_override("spine_02", selka.normalized(), selka.length())
	o.set_override("neck_01", Vector3.UP, y * 0.45)
	var nyokky := NOJA * 0.9 + 0.10 * (1.0 - u) + 0.10 * n + 0.03 * hyts + 0.02 * sin(_t * 0.6 + vaihe)
	var v := Vector3.UP * (y * 0.55) + Vector3.RIGHT * nyokky
	o.set_override("Head", v.normalized() if v.length() > 0.001 else Vector3.UP, v.length())
	var t0: float = _taputtaa[nimi]
	var viive := 0.4 * absf(sin(vaihe * 3.1))
	_taputtaa[nimi] = move_toward(t0, _taputus, delta / (0.3 + viive))
	if _taputtaa[nimi] > 0.5:
		Riemu.taputus(o, 0.5 + 0.5 * sin(_t * (19.0 + 3.0 * sin(vaihe)) + vaihe))
		o.set_meta("taputtaa", true)
	elif o.has_meta("taputtaa"):
		o.remove_meta("taputtaa")
		Riemu.taputus_pois(o)


static func _suunta(o: Node3D, d: Vector3) -> float:
	return wrapf(atan2(-d.x, -d.z) - o.rotation.y, -PI, PI)
