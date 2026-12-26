extends Node3D
## City Bingon sali (#111 idea 16): bingopeli (bingo_game.gd) pelataan täällä omalla paikalla. Esikuvina suomalaisten bingohallien kuvat
## 1980-luvulta (docs/tekijanoikeudet.md): valkoinen puhujanpönttö, jonka ikkunassa numeropallot pomppivat, mikrofoni varressa, pitkät
## pöydät hyllyineen, ruskeat muovituolit, ruutuverhot, loisteputket ja kahvipaketit palkintopöydällä. Itse City Bingosta on vain
## julkisivukuva, joten pohja ja värit ovat arvio.
## Paikallinen -Z = salin etuosa (kuuluttaja ja numerotaulu), pelaajan paikka (PAIKKA) toisessa rivissä keskikäytävän vieressä.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Osat := preload("res://scripts/elokuvasali.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Lippu := preload("res://scripts/bingo_lippu.gd")
const Taulu := preload("res://scripts/bingo_taulu.gd")
const PINTA := preload("res://shaders/bingopinta.gdshader")

const HALF := Vector2(5.2, 5.6)
const SISA := HALF - Vector2(0.1, 0.1)
const WALL_H := 3.3
const POYTA_Y := 0.73  # pöydän kansi
const POYTA_SYV := 0.52
const HYLLY_Y := 0.97  # pöydän takareunan hylly
const ISTUIN_Y := 0.44
const RIVIT := [-2.0, 0.0, 2.0]  # pöytärivien keskiviivat (z); takarivi on tyhjä arki-iltana
const LOHKOT := [[-4.7, -1.75], [-0.62, 3.5]]  # pöytien päät (x), väli = keskikäytävä
const TUOLI_Z := 0.50  # tuolin keskikohta pöydän keskiviivasta
const PAIKKA := Vector3(0.0, POYTA_Y, 0.03)  # pelaajan lipun keskikohta
const PONTTO := Vector3(-1.55, 0, -4.45)
const LAVA_H := 0.16
const KUULUTTAJA := Vector3(-1.62, LAVA_H, -5.02)
const TAULU_PAIKKA := Vector3(1.95, 2.18, -5.46)
const EMANNAN_PAIKKA := Vector3(-0.42, 0, -3.62)  # bingoemäntä odottaa pöntön ja palkintopöydän välissä, ei kenenkään näkölinjalla
const KAYTAVA := Vector3(-1.18, 0, -2.95)  # keskikäytävän suu
const EMANTA_LUONA := Vector3(-0.98, 0, 0.06)  # pelaajan pöydän päässä
const TAMMI := Color(0.36, 0.215, 0.12)
const PALLOJA := 75
const KIRJAIN_VARI := [Color(0.80, 0.12, 0.10), Color(0.95, 0.78, 0.10), Color(0.92, 0.92, 0.90), Color(0.10, 0.48, 0.25), Color(0.12, 0.25, 0.66)]

## Salin pelaajat: nimi -> [x, rivi, look, silmälasit]
const VAKI := {
	"Raili": [-3.45, 0, {"model": "female", "iakas": true, "hair": "Hair_Buns", "hair_color": Color(0.52, 0.42, 0.34), "mpfb_shirt": "long", "shirt": Color(0.62, 0.36, 0.42), "pants": Color(0.22, 0.2, 0.24), "height": 1.62}, Color(0, 0, 0, 0)],
	"Veikko": [-2.35, 0, {"iakas": true, "hair": "Hair_SimpleParted", "hair_color": Color(0.62, 0.61, 0.58), "flannel": true, "shirt": Color(0.42, 0.20, 0.16), "pants": Color(0.24, 0.22, 0.2), "height": 1.75, "belly": 0.45}, Color(0.16, 0.12, 0.1)],
	"Eila": [1.45, 0, {"model": "female", "iakas": true, "hair": "Hair_Buns", "hair_color": Color(0.74, 0.73, 0.71), "mpfb_shirt": "long", "shirt": Color(0.36, 0.42, 0.62), "pants": Color(0.2, 0.2, 0.24), "height": 1.58, "belly": 0.5}, Color(0.62, 0.45, 0.25)],
	"Aune": [2.6, 0, {"model": "female", "iakas": true, "hair": "Hair_Buns", "hair_color": Color(0.63, 0.30, 0.18), "shirt": Color(0.78, 0.66, 0.40), "pants": Color(0.26, 0.2, 0.18), "height": 1.6}, Color(0, 0, 0, 0)],
	"Martta": [1.02, 1, {"model": "female", "iakas": true, "hair": "Hair_Buns", "hair_color": Color(0.80, 0.79, 0.77), "shirt": Color(0.50, 0.60, 0.52), "pants": Color(0.24, 0.22, 0.26), "height": 1.6}, Color(0.55, 0.14, 0.18)],
}

var taulu: Control  # bingo_taulu.gd
var pelaajat := {}  # nimi -> hahmo
var kuuluttaja: Node3D
var emanta: Node3D
var poyta: Node3D  # pelin kehys: lipun keskikohta, +Z pelaajaan
var tussit := {}  # nimi -> bingotussi

var _pallot: MultiMesh
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _lepo := PackedVector3Array()
var _puhallus := 0.0
var puhaltaa := false
var _segmentit: Array = []
var _nousu := -1.0  # arvottu pallo putkessa ja kuuluttajan kädessä
var _nousija: Node3D
var _nousijan_teksti: Label3D
var _t := 0.0
var _leima := {}  # nimi -> {"t", "kohde"}
var _katse := {}  # nimi -> [kohde (sali), paino, tavoite]
var _nosto := {}  # nimi -> käsi ylhäällä 0..1 (voittaja)
var voittaja := ""
var _kulku: Array = []  # emännän reitti
var _kulku_valmis := Callable()
var _rng := RandomNumberGenerator.new()
var _valmis_ruutu := -1
var _ikkunat: Array = []


func _ready() -> void:
	_rng.seed = 21
	_huone()
	_etuosa()
	_pontto()
	_poydat()
	_tavarat()
	_kahvio()
	S.yhdista(self)
	poyta = Node3D.new()
	poyta.name = "Pelipaikka"
	poyta.position = PAIKKA
	add_child(poyta)
	_ihmiset()
	_valot()
	_valmis_ruutu = Engine.get_process_frames() + 3


func kello(minuutit: float) -> void:
	S.paivita_taivas(_ikkunat, minuutit)


# --- Huone ------------------------------------------------------------------------------------------------------------------------

func _huone() -> void:
	var seina := K.tapetti(Color(0.86, 0.82, 0.71), Color(0.86, 0.82, 0.71), Color(0.8, 0.76, 0.66), 3, 0.3, 0.45, 1.02, Color(0.50, 0.34, 0.20))
	S.huone(self, SISA, WALL_H, K.lattia(0, Color(0.38, 0.40, 0.39), Color(0.34, 0.36, 0.35), 0.6), seina,
		{"vasen": [[1.0, 2.2, 1.15, 2.6], [3.6, 4.8, 1.15, 2.6]]}, Color(0.20, 0.13, 0.08), WALL_H)
	S.katto(self, SISA, Vector3(0, WALL_H, 0), Color(0.80, 0.77, 0.69))
	# Vesikatto vain varjoa varten: aurinko ei paista saliin katon läpi
	var varjo := S.laatikko(self, Vector3(HALF.x * 2.0 + 0.4, 0.05, HALF.y * 2.0 + 0.4), Vector3(0, WALL_H + 0.08, 0), B.mat(Color.WHITE))
	varjo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	varjo.set_meta("erillinen", true)
	var ruutu := K.kangas(Color(0.88, 0.80, 0.62), 2, Color(0.55, 0.23, 0.12), Color.BLACK, 0.13)
	for z: float in [-SISA.y + 1.6, -SISA.y + 4.2]:
		_ikkunat.append(S.aseta(self, S.ikkuna(1.2, 1.45, 2, 1, Color(0.90, 0.88, 0.82)), Vector3(-SISA.x, 1.15, z), Vector3(1, 0, 0)))
		S.aseta(self, S.verhot(1.2, 1.45, ruutu, 0.1, 0.34), Vector3(-SISA.x, 1.15, z), Vector3(1, 0, 0))
		S.aseta(self, K.patteri(1.1), Vector3(-SISA.x, 0, z), Vector3(1, 0, 0))
	# Etuseinän yläosa: tumma palkki ja lautapaneeli
	S.puu(self, Vector3(SISA.x * 2.0, 0.09, 0.05), Vector3(0, 2.96, -SISA.y + 0.025), Color(0.17, 0.10, 0.06))
	# Ilmanpuhdistin katossa: tupakansavu oli bingohallin vakiovieras
	var c := K.emali(Color(0.83, 0.81, 0.74))
	var il := Node3D.new()
	il.position = Vector3(-3.0, WALL_H - 0.42, -1.4)
	add_child(il)
	S.laatikko(il, Vector3(0.78, 0.30, 0.46), Vector3.ZERO, c)
	S.laatikko(il, Vector3(0.66, 0.17, 0.012), Vector3(0, 0.02, 0.234), B.mat(Color(0.07, 0.07, 0.07)))
	for i in 7:
		S.laatikko(il, Vector3(0.66, 0.008, 0.016), Vector3(0, -0.055 + i * 0.025, 0.238), K.rosteri(), Vector3(-25, 0, 0))
	S.laatikko(il, Vector3(0.10, 0.02, 0.008), Vector3(0.29, -0.115, 0.233), B.mat(Color(0.55, 0.08, 0.06)))
	for sx: float in [-0.3, 0.3]:
		K.putki(il, Vector3(sx, 0.15, 0), Vector3(sx, 0.42, 0), 0.008, K.rosteri())
	S.aseta(self, S.kello(0.16, 1050.0), Vector3(-4.35, 2.45, -SISA.y))
	# Säännöt koneella kirjoitettuina arkkeina kuuluttajan takana
	Kyltit.lappu(self, "PELIAIKA\n17–22", {"fontti": "naytto", "font": 17, "lev": 0.60, "kork": 0.36}).position = Vector3(-3.35, 1.98, -SISA.y + 0.006)
	Kyltit.lappu(self, "HUUDA\nKUULUVASTI!", {"fontti": "naytto", "font": 15, "lev": 0.60, "kork": 0.30}).position = Vector3(-2.55, 2.05, -SISA.y + 0.006)
	Kyltit.lappu(self, "VOITOT\nTAVARANA", {"fontti": "naytto", "font": 15, "lev": 0.60, "kork": 0.32}).position = Vector3(-0.42, 1.92, -SISA.y + 0.006)


func _etuosa() -> void:
	# Numerotaulu alumiinikehyksessä
	taulu = Taulu.luo(self)
	var n := Node3D.new()
	n.position = TAULU_PAIKKA
	add_child(n)
	var alu := K.rosteri(Color(0.62, 0.63, 0.64))
	var w := Taulu.TAULU.x
	var h := Taulu.TAULU.y
	S.laatikko(n, Vector3(w + 0.10, h + 0.10, 0.07), Vector3(0, 0, -0.045), B.mat(Color(0.08, 0.08, 0.08)))
	for sy: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(w + 0.12, 0.05, 0.10), Vector3(0, sy * (h / 2.0 + 0.025), -0.03), alu)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.05, h + 0.10, 0.10), Vector3(sx * (w / 2.0 + 0.025), 0, -0.03), alu)
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.name = "Taulun lasi"
	mi.mesh = q
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("kuva", taulu.vp.get_texture())
	m.set_shader_parameter("hehku", 1.15)
	m.set_shader_parameter("karheus", 0.25)
	m.set_shader_parameter("paperi", 0.0)
	mi.material_override = m
	n.add_child(mi)
	# Palkintopöytä taulun alla
	var p := Node3D.new()
	p.position = Vector3(2.1, 0, -SISA.y + 0.36)
	add_child(p)
	S.puu(p, Vector3(2.7, 0.035, 0.6), Vector3(0, 0.72, 0), Color(0.62, 0.44, 0.24), Vector3.ZERO, 0.4)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.puu(p, Vector3(0.05, 0.70, 0.05), Vector3(sx * 1.28, 0.35, sz * 0.24), Color(0.56, 0.38, 0.2))
	S.laatikko(p, Vector3(2.72, 0.24, 0.006), Vector3(0, 0.615, 0.302), K.kangas(Color(0.55, 0.10, 0.10), 5))
	B.sign_plate(p, "ILLAN PALKINNOT", Color(0.95, 0.80, 0.18), Color(0.45, 0.05, 0.04), 0.13, 22, Color(0.45, 0.05, 0.04), "lihava", {"paksuus": 0.008}).position = Vector3(0, 0.615, 0.31)
	# Kahvipaketit pyramidina (Nurmeksen bingokuvan mukaan)
	for r in 3:
		for i in 6 - r:
			_paketti(p, Vector3(-1.05 + (i + r * 0.5) * 0.112, 0.7375 + r * 0.135, -0.05), 0.02 * float((i * 7 + r) % 3 - 1))
	_paahdin(p, Vector3(-0.12, 0.7375, 0.02))
	_kinkku(p, Vector3(0.30, 0.7375, 0.03))
	_radio(p, Vector3(0.78, 0.7375, -0.06))
	for i in 3:
		_makkara(p, Vector3(1.16, 0.7375 + 0.018, -0.12 + i * 0.13), 0.35 * i)


# --- Palkinnot ----------------------------------------------------------------------------------------------------------------------

static func _paketti(p: Node3D, pos: Vector3, ry := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	p.add_child(n)
	var pun := K.pahvi(Color(0.74, 0.08, 0.07))
	var kel := K.pahvi(Color(0.95, 0.74, 0.12))
	S.osa(n, S.pehmuste(Vector3(0.098, 0.115, 0.062), 0.008, 0.0), Vector3(0, 0.0575, 0), pun)
	S.laatikko(n, Vector3(0.082, 0.014, 0.034), Vector3(0, 0.121, 0), pun)  # taitettu suu ja teippi
	S.laatikko(n, Vector3(0.026, 0.002, 0.037), Vector3(0, 0.1285, 0), kel)
	for s: float in [1.0, -1.0]:
		S.laatikko(n, Vector3(0.080, 0.036, 0.001), Vector3(0, 0.066, s * 0.0315), kel)
		var t := Kyltit.teksti(n, "KAHVI", Vector3(0, 0.066, s * 0.0325), 5.2, Color(0.30, 0.05, 0.03), Kyltit.fontti("lihava"))
		t.rotation.y = 0.0 if s > 0.0 else PI
		var t2 := Kyltit.teksti(n, "500 g", Vector3(0.026, 0.022, s * 0.0325), 2.4, Color(0.97, 0.93, 0.8), Kyltit.fontti())
		t2.rotation.y = 0.0 if s > 0.0 else PI
	return n


## Lenkkimakkara: rengas, solmut ja punainen kelmu
static func _makkara(p: Node3D, pos: Vector3, ry := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = ry
	p.add_child(n)
	var iho := StandardMaterial3D.new()
	iho.albedo_color = Color(0.70, 0.27, 0.13)
	iho.roughness = 0.22
	iho.clearcoat_enabled = true
	iho.clearcoat = 0.7
	iho.clearcoat_roughness = 0.12
	var pts: Array = []
	for i in 23:
		var a := 0.35 + (TAU - 0.7) * i / 22.0
		pts.append(Vector3(sin(a) * 0.088, 0, cos(a) * 0.075))
	for i in pts.size() - 1:
		K.putki(n, pts[i], pts[i + 1], 0.0185, iho, 14)
		S.osa(n, B.sphere(0.0185, 14), pts[i], iho)
	S.osa(n, B.sphere(0.0185, 14), pts[-1], iho)
	var naru := K.pahvi(Color(0.86, 0.82, 0.72))
	for k: int in [0, -1]:
		var d := (pts[k] as Vector3).normalized()
		S.osa(n, B.sphere(0.007, 10), (pts[k] as Vector3) + Vector3(-signf(d.x) * 0.021, 0, 0.004), iho)
	K.putki(n, (pts[0] as Vector3) + Vector3(-0.022, 0, 0.004), (pts[-1] as Vector3) + Vector3(0.022, 0, 0.004), 0.0022, naru)
	for o in n.get_children():  # makkara antaa periksi: suorat sormet painuvat kaarevaan renkaaseen reunoista noin sentin
		o.set_meta("pehmea", true)
	S.laatikko(n, Vector3(0.05, 0.001, 0.034), Vector3(0, 0.0192, -0.075), K.pahvi(Color(0.93, 0.90, 0.82)))
	S.laatikko(n, Vector3(0.05, 0.0012, 0.009), Vector3(0, 0.0195, -0.079), K.pahvi(Color(0.10, 0.28, 0.60)))
	return n


## Ostokortti kirjekuoressa: kuoren suusta pilkistää kortti
static func _ostokortti(p: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	S.laatikko(n, Vector3(0.162, 0.0016, 0.114), Vector3(0, 0.0008, 0), K.pahvi(Color(0.95, 0.94, 0.90)))
	S.laatikko(n, Vector3(0.142, 0.0012, 0.092), Vector3(0.0, 0.0023, -0.022), K.pahvi(Color(0.93, 0.45, 0.06)))
	S.laatikko(n, Vector3(0.162, 0.0010, 0.070), Vector3(0, 0.0036, 0.022), K.pahvi(Color(0.97, 0.96, 0.92)))
	var t := Kyltit.teksti(n, "OSTOKORTTI", Vector3(0, 0.0034, -0.044), 3.4, Color(1, 0.98, 0.92), Kyltit.fontti("lihava"))
	t.rotation.x = -PI / 2.0
	var t2 := Kyltit.teksti(n, "K-kauppaan 25 mk", Vector3(0, 0.0048, 0.022), 2.8, Color(0.12, 0.14, 0.3), Kyltit.fontti("kasin"))
	t2.rotation.x = -PI / 2.0
	return n


func _paahdin(p: Node3D, pos: Vector3) -> void:
	var k := K.kromi()
	S.osa(p, S.pehmuste(Vector3(0.27, 0.17, 0.15), 0.03, 0.0), pos + Vector3(0, 0.095, 0), k)
	S.laatikko(p, Vector3(0.28, 0.018, 0.16), pos + Vector3(0, 0.009, 0), B.mat(Color(0.05, 0.05, 0.05)))
	for sz: float in [-0.03, 0.03]:
		S.laatikko(p, Vector3(0.18, 0.004, 0.024), pos + Vector3(0, 0.1805, sz), B.mat(Color(0.03, 0.03, 0.03)))
	S.laatikko(p, Vector3(0.02, 0.02, 0.05), pos + Vector3(0.145, 0.12, 0), B.mat(Color(0.05, 0.05, 0.05)))


func _kinkku(p: Node3D, pos: Vector3) -> void:
	var iho := StandardMaterial3D.new()
	iho.albedo_color = Color(0.62, 0.27, 0.17)
	iho.roughness = 0.35
	S.laatikko(p, Vector3(0.34, 0.012, 0.24), pos + Vector3(0, 0.006, 0), K.pahvi(Color(0.92, 0.90, 0.84)))
	var m := S.osa(p, B.sphere(0.1, 20), pos + Vector3(-0.02, 0.088, 0), iho)
	m.scale = Vector3(1.4, 0.82, 1.0)
	S.osa(p, B.cyl(0.02, 0.035, 0.09, 14), pos + Vector3(0.145, 0.085, 0), iho, Vector3(0, 0, -78))
	var verkko := K.pahvi(Color(0.93, 0.88, 0.78))
	for i in 6:
		var t := TorusMesh.new()
		t.inner_radius = 0.985
		t.outer_radius = 1.012
		t.rings = 28
		t.ring_segments = 5
		var x := -0.11 + i * 0.038
		var r := 0.1 * sqrt(maxf(0.02, 1.0 - pow(x / 0.142, 2.0)))
		var mi := S.osa(p, t, pos + Vector3(-0.02 + x, 0.088, 0), verkko, Vector3(0, 0, 90))
		mi.scale = Vector3(r * 0.83, 0.12, r * 1.01)


func _radio(p: Node3D, pos: Vector3) -> void:
	var m := K.emali(Color(0.10, 0.10, 0.11))
	S.osa(p, S.pehmuste(Vector3(0.44, 0.17, 0.11), 0.014, 0.0), pos + Vector3(0, 0.086, 0), m)
	for sx: float in [-0.145, 0.145]:
		S.osa(p, B.cyl(0.058, 0.058, 0.008, 24), pos + Vector3(sx, 0.08, 0.055), B.mat(Color(0.16, 0.16, 0.17)), Vector3(90, 0, 0))
		S.osa(p, B.cyl(0.02, 0.05, 0.004, 20), pos + Vector3(sx, 0.08, 0.0605), B.mat(Color(0.05, 0.05, 0.05)), Vector3(90, 0, 0))
	S.laatikko(p, Vector3(0.115, 0.07, 0.004), pos + Vector3(0, 0.065, 0.056), B.mat(Color(0.22, 0.22, 0.24)))
	S.laatikko(p, Vector3(0.12, 0.024, 0.004), pos + Vector3(0, 0.128, 0.056), B.mat(Color(0.75, 0.72, 0.62)))
	K.putki(p, pos + Vector3(-0.17, 0.17, 0), pos + Vector3(-0.17, 0.205, 0), 0.006, m)
	K.putki(p, pos + Vector3(0.17, 0.17, 0), pos + Vector3(0.17, 0.205, 0), 0.006, m)
	K.putki(p, pos + Vector3(-0.17, 0.205, 0), pos + Vector3(0.17, 0.205, 0), 0.006, m)


# --- Kuuluttajan pönttö ja pallokone --------------------------------------------------------------------------------------------------

const PW := 1.02
const PD := 0.62
const PH := 1.10
const IKK := Rect2(-0.38, 0.50, 0.76, 0.32)  # ikkuna pöntön etulevyssä (x, y)

func _pontto() -> void:
	S.laatikko(self, Vector3(1.9, LAVA_H, 1.55), Vector3(PONTTO.x, LAVA_H / 2.0, PONTTO.z - 0.34), K.kangas(Color(0.30, 0.13, 0.11), 0, Color(0.36, 0.18, 0.15), Color(0.24, 0.1, 0.09)))
	S.laatikko(self, Vector3(1.92, 0.02, 1.57), Vector3(PONTTO.x, LAVA_H - 0.012, PONTTO.z - 0.34), K.rosteri(Color(0.5, 0.45, 0.35)))
	var n := Node3D.new()
	n.name = "Pontto"
	n.position = PONTTO + Vector3(0, LAVA_H, 0)
	add_child(n)
	var val := K.emali(Color(0.90, 0.89, 0.84))
	var r := Color(0.32, 0.20, 0.12)
	# Kyljet, takaosa auki kuuluttajaan, välipohja ja kansi; etulevy neljästä palasta ikkunan ympärillä
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.03, PH, PD), Vector3(sx * (PW / 2.0 - 0.015), PH / 2.0, 0), r)
	S.puu(n, Vector3(PW + 0.06, 0.035, PD + 0.06), Vector3(0, PH + 0.0175, 0), r, Vector3.ZERO, 0.35)
	var z := PD / 2.0
	var w := PW - 0.06
	S.laatikko(n, Vector3(w, IKK.position.y, 0.022), Vector3(0, IKK.position.y / 2.0, z - 0.011), val)
	S.laatikko(n, Vector3(w, PH - IKK.end.y, 0.022), Vector3(0, (PH + IKK.end.y) / 2.0, z - 0.011), val)
	for sx: float in [-1.0, 1.0]:
		var l := (w - IKK.size.x) / 2.0
		S.laatikko(n, Vector3(l, IKK.size.y, 0.022), Vector3(sx * (w - l) / 2.0, IKK.get_center().y, z - 0.011), val)
	# Kumitiiviste pyöristetyin kulmin
	var kumi := B.mat(Color(0.04, 0.04, 0.04))
	var kehys := Kyltit.keha(IKK.size + Vector2(0.004, 0.004), 0.06, 6)
	for i in kehys.size():
		var a := kehys[i] + IKK.get_center()
		var b := kehys[(i + 1) % kehys.size()] + IKK.get_center()
		K.putki(n, Vector3(a.x, a.y, z + 0.002), Vector3(b.x, b.y, z + 0.002), 0.009, kumi)
		S.osa(n, B.sphere(0.009, 8), Vector3(a.x, a.y, z + 0.002), kumi)
	# Kammio: taustalevy, kourun muotoinen pohja, imuputki ja puhaltimen suutin
	var tumma := K.emali(Color(0.20, 0.23, 0.26))
	S.laatikko(n, Vector3(w, 0.40, 0.012), Vector3(0, 0.66, -0.12), tumma)
	S.laatikko(n, Vector3(w, 0.012, 0.42), Vector3(0, 0.87, 0.08), K.emali(Color(0.55, 0.55, 0.52)))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.44, 0.012, 0.40), Vector3(sx * 0.20, 0.505, 0.08), K.emali(Color(0.62, 0.60, 0.54)), Vector3(0, 0, sx * 11.0))
		S.laatikko(n, Vector3(0.012, 0.40, 0.42), Vector3(sx * 0.40, 0.66, 0.08), tumma)
	S.osa(n, B.cyl(0.036, 0.036, 0.30, 20), Vector3(0.0, 0.74, 0.03), B.mat(Color(0.05, 0.05, 0.055)))
	S.osa(n, B.cyl(0.036, 0.05, 0.03, 20), Vector3(0.0, 0.58, 0.03), B.mat(Color(0.09, 0.09, 0.10)))
	# Kirkas nousuputki kannen läpi ja kuppi, josta kuuluttaja ottaa pallon
	var lasi := K.lasi(Color(0.85, 0.92, 0.95), 0.22)
	var putki := S.osa(n, B.cyl(0.030, 0.030, 0.14, 20), Vector3(0, PH + 0.105, 0.03), lasi)
	putki.set_meta("erillinen", true)
	S.osa(n, B.cyl(0.042, 0.034, 0.02, 20), Vector3(0, PH + 0.045, 0.03), K.rosteri())
	var mi := MultiMeshInstance3D.new()
	mi.name = "Pallot"
	_pallot = MultiMesh.new()
	_pallot.transform_format = MultiMesh.TRANSFORM_3D
	_pallot.use_colors = true
	_pallot.mesh = B.sphere(0.020, 12)
	_pallot.instance_count = PALLOJA
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.vertex_color_is_srgb = true
	pm.roughness = 0.35
	mi.multimesh = _pallot
	mi.material_override = pm
	n.add_child(mi)
	for i in PALLOJA:
		# Lepopaikka kasassa: pohjan kaltevuus vie pallot keskelle
		var x := _rng.randfn(0.0, 0.15)
		x = clampf(x, -0.34, 0.34)
		var ker := float(i % 4)
		var q := Vector3(x, 0.535 + absf(x) * 0.19 + ker * 0.030 * (1.0 - absf(x) / 0.36), _rng.randf_range(-0.07, 0.25))
		_lepo.append(q)
		_p.append(q)
		_v.append(Vector3.ZERO)
		_pallot.set_instance_color(i, (KIRJAIN_VARI[i / 15] as Color).lerp(Color(0.96, 0.95, 0.9), 0.45))
		_pallot.set_instance_transform(i, Transform3D(Basis(), q))
	_nousija = Node3D.new()
	_nousija.visible = false
	n.add_child(_nousija)
	S.osa(_nousija, B.sphere(0.024, 20), Vector3.ZERO, K.emali(Color(0.96, 0.95, 0.90)))
	_nousijan_teksti = Kyltit.teksti(_nousija, "0", Vector3(0, 0, 0.0245), 4.0, Color(0.08, 0.08, 0.1), Kyltit.fontti("lihava"))
	# Numeronäyttö tolpassa pöntön vieressä (Nurmeksen bingon pöytänäyttö)
	var d := Node3D.new()
	d.position = Vector3(-PW / 2.0 - 0.34, 0, -0.02)
	n.add_child(d)
	K.putki(d, Vector3(0, 0, 0), Vector3(0, 1.42, 0), 0.016, K.rosteri())
	S.osa(d, B.cyl(0.11, 0.13, 0.02, 20), Vector3(0, 0.01, 0), B.mat(Color(0.10, 0.10, 0.11)))
	S.osa(d, S.pehmuste(Vector3(0.44, 0.32, 0.09), 0.014, 0.0), Vector3(0, 1.56, 0), K.emali(Color(0.11, 0.11, 0.12)))
	S.laatikko(d, Vector3(0.39, 0.27, 0.002), Vector3(0, 1.56, 0.0455), B.mat(Color(0.05, 0.012, 0.012)))
	for i in 2:
		_segmentit.append(_numero7(d, Vector3(-0.092 + i * 0.184, 1.56, 0.048)))
	# Mikrofoni nivelvarressa ja lamppu, paperit ja kahvikuppi kannella
	var mu := K.emali(Color(0.07, 0.07, 0.08))
	var ms := [Vector3(0.45, PH + 0.035, -0.10), Vector3(0.42, PH + 0.30, -0.15), Vector3(0.10, PH + 0.235, -0.31)]
	for i in 2:
		K.putki(n, ms[i], ms[i + 1], 0.008, mu)
		S.osa(n, B.sphere(0.013, 10), ms[i + 1], mu)
	S.osa(n, B.cyl(0.04, 0.045, 0.02, 16), Vector3(0.45, PH + 0.045, -0.10), mu)
	var ka := S.osa(n, B.sphere(0.026, 16), Vector3(0.072, PH + 0.23, -0.325), B.mat(Color(0.05, 0.05, 0.055)))
	ka.scale = Vector3(1, 1, 1.35)
	var e := S.Era.new()
	Ravintola.kahvikuppi(e, Vector3(-0.42, PH + 0.035, 0.16), 200.0)
	e.laatikko(Vector3(0.21, 0.004, 0.297), Vector3(0.10, PH + 0.037, -0.13), Color(0.95, 0.94, 0.9), Vector3(0, 6, 0))
	e.laatikko(Vector3(0.012, 0.012, 0.15), Vector3(0.24, PH + 0.042, -0.10), Color(0.12, 0.2, 0.5), Vector3(0, 30, 0))
	e.valmis(n, "Pontontavarat")
	B.sign_plate(n, "CITY BINGO", Color(0.93, 0.76, 0.12), Color(0.10, 0.14, 0.42), 0.15, 26, Color(0.10, 0.14, 0.42), "lihava", {"paksuus": 0.01}).position = Vector3(0, 0.965, z + 0.008)
	# Musta saavi käytetyille lipuille
	var sa := Node3D.new()
	sa.position = PONTTO + Vector3(0.20, 0, PD / 2.0 + 0.72)
	add_child(sa)
	_saavi(sa, 0.23, 0.36, Color(0.045, 0.045, 0.05), 9)


func _numero7(p: Node3D, pos: Vector3) -> Array:
	var out: Array = []
	var w := 0.062
	var h := 0.092
	for s: Array in [[0, h, true], [1, h / 2.0, false], [1, -h / 2.0, false], [0, -h, true], [-1, -h / 2.0, false], [-1, h / 2.0, false], [0, 0, true]]:
		var koko := Vector3(w * 1.62, 0.019, 0.003) if s[2] else Vector3(0.019, h * 0.84, 0.003)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.12, 0.02, 0.02)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.10, 0.04)
		m.emission_energy_multiplier = 0.0
		var mi := S.laatikko(p, koko, pos + Vector3(float(s[0]) * w, s[1], 0), m)
		mi.set_meta("erillinen", true)
		out.append(m)
	return out


const SEGM := ["1111110", "0110000", "1101101", "1111001", "0110011", "1011011", "1011111", "1110000", "1111111", "1111011"]

func naytto(luku: int) -> void:
	for i in 2:
		var nro := luku / 10 if i == 0 else luku % 10
		for s in 7:
			var on: bool = luku > 0 and not (i == 0 and nro == 0) and SEGM[nro][s] == "1"
			(_segmentit[i][s] as StandardMaterial3D).emission_energy_multiplier = 2.6 if on else 0.0


## Muovisaavi: seinämä, sangat ja ryttyisiä lippuja
func _saavi(p: Node3D, r: float, h: float, c: Color, lappuja: int) -> void:
	var m := K.emali(c)
	S.osa(p, B.cyl(r, r * 0.80, h, 28), Vector3(0, h / 2.0, 0), m)
	var t := TorusMesh.new()
	t.inner_radius = r - 0.008
	t.outer_radius = r + 0.012
	S.osa(p, t, Vector3(0, h, 0), m)
	S.osa(p, B.cyl(r - 0.012, r - 0.012, 0.002, 28), Vector3(0, h + 0.001, 0), B.mat(c.darkened(0.5)))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(p, Vector3(0.05, 0.025, 0.12), Vector3(sx * (r + 0.02), h - 0.005, 0), m)
	for i in lappuja:
		var a := _rng.randf() * TAU
		var q := Vector3(cos(a), 0, sin(a)) * r * 0.55 * sqrt(_rng.randf())
		S.laatikko(p, Vector3(0.13, 0.002, 0.08), Vector3(q.x, h + 0.012 + i * 0.006, q.z), K.pahvi([Color(0.95, 0.93, 0.86), Color(0.86, 0.90, 0.97), Color(0.95, 0.86, 0.86)][i % 3]),
			Vector3(_rng.randf_range(-28, 28), _rng.randf_range(0, 180), _rng.randf_range(-28, 28)))


# --- Pöydät ja tavarat ------------------------------------------------------------------------------------------------------------------

func _poydat() -> void:
	var laminaatti := K.puu(Color(0.40, 0.25, 0.145), 0, 0.34)
	var val := K.emali(Color(0.86, 0.84, 0.77))
	var ter := K.emali(Color(0.10, 0.10, 0.11))
	var paikat: Array = []
	for z: float in RIVIT:
		for l: Array in LOHKOT:
			var w: float = l[1] - l[0]
			var x: float = (l[0] + l[1]) / 2.0
			var kansi := S.laatikko(self, Vector3(w, 0.03, POYTA_SYV), Vector3(x, POYTA_Y - 0.015, z), laminaatti)
			kansi.name = "Kansi"
			S.laatikko(self, Vector3(w + 0.004, 0.032, 0.006), Vector3(x, POYTA_Y - 0.016, z + POYTA_SYV / 2.0 + 0.002), B.mat(Color(0.13, 0.08, 0.05)))
			# Takareunan hylly: valkoinen levy ja tumma taso, jossa kupit ja tuhkakupit
			S.laatikko(self, Vector3(w - 0.004, HYLLY_Y - 0.024 - POYTA_Y + 0.28, 0.016), Vector3(x, (HYLLY_Y - 0.024 + POYTA_Y - 0.28) / 2.0, z - POYTA_SYV / 2.0 - 0.008), val)
			S.laatikko(self, Vector3(w, 0.024, 0.20), Vector3(x, HYLLY_Y - 0.012, z - POYTA_SYV / 2.0 - 0.06), laminaatti)
			var jalat := maxi(2, roundi(w / 1.5) + 1)
			for i in jalat:
				var jx: float = l[0] + 0.12 + (w - 0.24) * i / (jalat - 1)
				S.laatikko(self, Vector3(0.04, POYTA_Y - 0.03, 0.04), Vector3(jx, (POYTA_Y - 0.03) / 2.0, z - 0.17), ter)
				S.laatikko(self, Vector3(0.05, 0.03, 0.56), Vector3(jx, 0.015, z - 0.08), ter)
			var n := int(w / 0.72)
			for i in n:
				paikat.append(Vector2(l[0] + 0.36 + (w - 0.72) * i / (n - 1), z))
	# Pelaajien tuolit heidän kohdalleen, muut tasavälein niiden väliin
	var varatut: Array = [Vector2(PAIKKA.x, RIVIT[1])]
	for k: String in VAKI:
		varatut.append(Vector2(VAKI[k][0], RIVIT[VAKI[k][1]]))
	var xf: Array = []
	for q: Vector2 in varatut:
		if q.x != PAIKKA.x or q.y != RIVIT[1]:  # pelaajan oma tuoli on kameran takana
			xf.append(Transform3D(Basis(Vector3.UP, PI), Vector3(q.x, 0, q.y + TUOLI_Z)))
	for q: Vector2 in paikat:
		if varatut.all(func(v: Vector2) -> bool: return v.y != q.y or absf(v.x - q.x) > 0.55):
			xf.append(Transform3D(Basis(Vector3.UP, PI + _rng.randf_range(-0.16, 0.16)), Vector3(q.x, 0, q.y + TUOLI_Z + _rng.randf_range(-0.10, 0.06))))
	Osat.monta(self, S._tuolikuppi(), K.emali(Color(0.30, 0.145, 0.07)), xf, "Tuolikupit")
	var e := S.Era.new()
	var c := Color.WHITE
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Osat.putki(e, Vector3(sx * 0.15, 0.405, sz * 0.12), Vector3(sx * 0.215, 0.012, sz * 0.215), 0.0095, c, 10)
		Osat.putki(e, Vector3(sx * 0.215, 0.012, -0.215), Vector3(sx * 0.215, 0.012, 0.215), 0.0095, c, 10)
		Osat.putki(e, Vector3(sx * 0.15, 0.405, -0.12), Vector3(sx * 0.15, 0.405, 0.12), 0.0095, c, 10)
	Osat.putki(e, Vector3(-0.15, 0.405, 0.12), Vector3(0.15, 0.405, 0.12), 0.0095, c, 10)
	Osat.putki(e, Vector3(-0.15, 0.405, -0.12), Vector3(0.15, 0.405, -0.12), 0.0095, c, 10)
	Osat.monta(self, e.b.commit(), K.kromi(), xf, "Tuolien jalat")


## Bingotussi: runko, korkki pois, huopakärki. Origo kärjessä, +Y runkoa pitkin.
static func tussi(p: Node3D, muste := Color(0.80, 0.08, 0.20)) -> Node3D:
	var n := Node3D.new()
	n.name = "Bingotussi"
	p.add_child(n)
	var runko := K.emali(muste)
	var val := K.emali(Color(0.95, 0.94, 0.91))
	S.osa(n, B.cyl(0.0085, 0.0080, 0.006, 24), Vector3(0, 0.003, 0), B.mat(muste.darkened(0.25)))
	S.osa(n, B.cyl(0.0125, 0.0098, 0.010, 24), Vector3(0, 0.010, 0), val)
	S.osa(n, B.cyl(0.0150, 0.0140, 0.012, 24), Vector3(0, 0.020, 0), val)
	S.osa(n, B.cyl(0.0150, 0.0150, 0.078, 28), Vector3(0, 0.065, 0), runko)
	S.osa(n, B.cyl(0.0152, 0.0152, 0.036, 28), Vector3(0, 0.074, 0), val)
	S.osa(n, B.cyl(0.0154, 0.0154, 0.006, 28), Vector3(0, 0.088, 0), B.mat(Color(0.10, 0.14, 0.42)))
	S.osa(n, B.cyl(0.0110, 0.0150, 0.008, 28), Vector3(0, 0.108, 0), runko)
	return n


## Tussin korkki pöydällä
static func korkki(p: Node3D, pos: Vector3, c := Color(0.95, 0.94, 0.91)) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	S.osa(n, B.cyl(0.0150, 0.0160, 0.026, 24), Vector3(0, 0.013, 0), K.emali(c))
	for i in 12:
		var a := i * TAU / 12.0
		S.laatikko(n, Vector3(0.0016, 0.022, 0.0016), Vector3(cos(a) * 0.0157, 0.012, sin(a) * 0.0157), K.emali(c.darkened(0.06)))
	return n


## Onnenpeikko: 90-luvun tukkaa pystyssä
static func peikko(p: Node3D, pos: Vector3, tukka := Color(0.95, 0.25, 0.55)) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	var iho := K.emali(Color(0.80, 0.56, 0.40))
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.sphere(0.0085, 12), Vector3(sx * 0.0085, 0.0065, 0.003), iho).scale = Vector3(1, 0.75, 1.35)
		S.osa(n, B.cyl(0.0055, 0.0065, 0.016, 12), Vector3(sx * 0.0075, 0.016, 0), iho)
		S.osa(n, B.cyl(0.0042, 0.0048, 0.024, 10), Vector3(sx * 0.0195, 0.036, 0), iho, Vector3(0, 0, -sx * 62.0))
		S.osa(n, B.sphere(0.0050, 10), Vector3(sx * 0.0300, 0.0416, 0), iho)
		S.osa(n, B.sphere(0.0050, 10), Vector3(sx * 0.0165, 0.0565, 0), iho).scale = Vector3(0.6, 1.2, 1)
		S.osa(n, B.sphere(0.0042, 12), Vector3(sx * 0.0060, 0.0585, 0.0118), K.emali(Color(0.97, 0.96, 0.93)))
		S.osa(n, B.sphere(0.0026, 10), Vector3(sx * 0.0058, 0.0587, 0.0142), B.mat(Color(0.16, 0.08, 0.03)))
	S.osa(n, B.sphere(0.0145, 16), Vector3(0, 0.031, 0), iho).scale = Vector3(1, 1.1, 0.9)
	S.osa(n, B.sphere(0.0162, 18), Vector3(0, 0.055, 0), iho).scale = Vector3(1.05, 0.95, 0.95)
	S.osa(n, B.sphere(0.0044, 10), Vector3(0, 0.0525, 0.0162), iho)
	var suu := B.mat(Color(0.35, 0.08, 0.06))
	for i in 9:  # leveä hymy
		var a := (i - 4) / 4.0
		S.osa(n, B.sphere(0.0010, 8), Vector3(a * 0.0070, 0.0462 + a * a * 0.0026, 0.0150 - a * a * 0.0016), suu)
	S.osa(n, B.sphere(0.0034, 6), Vector3(0, 0.031, 0.0125), K.emali(Color(0.20, 0.45, 0.95)))  # onnenkivi vatsassa
	var tm := K.kangas(tukka, 0, tukka.lightened(0.25), tukka.darkened(0.2))
	for i in 26:
		var a := i * 2.399
		var r := 0.012 * sqrt(i / 26.0)
		var h := 0.044 - 0.010 * (r / 0.012)
		S.osa(n, B.cyl(0.0004, 0.0036, h, 6), Vector3(cos(a) * r * 1.25, 0.066 + h / 2.0 - r * 0.4, sin(a) * r * 1.1), tm, Vector3(rad_to_deg(sin(a) * r * 13.0), 0, -rad_to_deg(cos(a) * r * 13.0)))
	return n


func _tavarat() -> void:
	var e := S.Era.new()
	# Hyllyjen kupit ja tuhkakupit
	var hz := -POYTA_SYV / 2.0 - 0.06
	for q: Array in [[-3.9, 0, 0], [-2.05, 0, 1], [1.0, 0, 0], [2.15, 0, 1], [3.05, 0, 0], [0.62, 1, 1], [1.45, 1, 0], [2.6, 1, 1]]:
		var p := Vector3(q[0], HYLLY_Y, RIVIT[q[1]] + hz)
		if q[2] == 0:
			Ravintola.kahvikuppi(e, p, float(int(q[0] * 71.0) % 360))
		else:
			Ravintola.tuhkakuppi(e, p, int(q[0] * 13.0) + 60)
	e.valmis(self, "Kupit")
	# Naapurien liput: sama arkki kaikille, piirretään kerran
	var l: Control = Lippu.luo(self)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var k: Array = []
	for i in 3:
		var kortti: Array = []
		kortti.resize(25)
		for c in 5:
			var luvut := range(c * 15 + 1, c * 15 + 16)
			for r in 5:
				kortti[r * 5 + c] = luvut.pop_at(rng.randi() % luvut.size())
		k.append(kortti)
	l.uusi(k, 0)
	for i in 13:
		l.leimaa(Lippu.piste(i % 3, rng.randi() % 5, rng.randi() % 5) + Vector3(rng.randf_range(-0.002, 0.002), 0, rng.randf_range(-0.002, 0.002)), rng.randf())
	for d: Dictionary in l.leimat:
		d.ika = 1.0
	var m := lippuaine(l.vp.get_texture())
	for nimi: String in VAKI:
		var mi := MeshInstance3D.new()
		mi.mesh = lippuverkko()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(VAKI[nimi][0], POYTA_Y + 0.0012, RIVIT[VAKI[nimi][1]] + 0.02)
		mi.rotation.y = 0.05 * sin(float(VAKI[nimi][0]) * 9.0)
		add_child(mi)
	peikko(self, Vector3(1.32, POYTA_Y, 0.16), Color(0.25, 0.75, 0.35)).rotation.y = -0.4
	peikko(self, Vector3(1.78, POYTA_Y, RIVIT[0] + 0.1), Color(0.95, 0.55, 0.12)).rotation.y = 0.5


static func lippuverkko() -> Mesh:
	var p := PlaneMesh.new()
	p.size = Lippu.LIPPU
	p.subdivide_width = 24
	p.subdivide_depth = 4
	return p


static func lippuaine(t: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("kuva", t)
	m.set_shader_parameter("koko", Lippu.LIPPU)
	return m


func _kahvio() -> void:
	var p := Vector3(SISA.x - 0.34, 0, -2.6)
	S.aseta(self, S.tiski(2.2, 0.55, 0.95, Color(0.47, 0.30, 0.17), Color(0.80, 0.76, 0.66), 1), p, Vector3(-1, 0, 0))
	S.aseta(self, K.kahvinkeitin(), p + Vector3(0.05, 0.95, -0.55), Vector3(-1, 0, 0))
	S.aseta(self, K.kahvinkeitin(), p + Vector3(0.05, 0.95, -0.25), Vector3(-1, 0, 0))
	var e := S.Era.new()
	for i in 6:
		e.lierio(0.04, 0.028, 0.06, p + Vector3(-0.08 + 0.1 * (i % 2), 0.98 + 0.045 * int(i / 2), 0.12), Color(0.96, 0.95, 0.92), Vector3.ZERO, 18)
	e.lierio(0.15, 0.13, 0.012, p + Vector3(0, 0.956, 0.52), Color(0.94, 0.93, 0.9), Vector3.ZERO, 26)
	for i in 7:
		var a := i * TAU / 6.0
		var q := Vector3(cos(a) * 0.085, 0.982, sin(a) * 0.085) if i < 6 else Vector3(0, 1.0, 0)
		e.pallo(0.042, p + q + Vector3(0, 0, 0.52), Color(0.62, 0.36, 0.14), Vector3(1, 0.62, 1))
	e.valmis(self, "Kahvio")
	S.aseta(self, S.etuovi(1.0, Color(0.36, 0.215, 0.12), "ULOS"), Vector3(-1.2, 0, SISA.y), Vector3(0, 0, -1))
	B.sign_plate(self, "KAHVI 4 mk   PULLA 5 mk", Color(0.12, 0.13, 0.14), Color(0.95, 0.93, 0.84), 0.2, 26, Color(0.55, 0.36, 0.2), "kasin", {"paksuus": 0.015}).transform = \
		Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(SISA.x - 0.012, 1.9, -2.6))
	S.aseta(self, K.naulakko(5, Color(0.28, 0.22, 0.2), TAMMI), Vector3(-SISA.x, 1.7, 1.2), Vector3(1, 0, 0))


func _valot() -> void:
	for q: Vector3 in [Vector3(-2.7, WALL_H, -3.6), Vector3(1.7, WALL_H, -3.6), Vector3(-2.7, WALL_H, -0.9), Vector3(1.7, WALL_H, -0.9), Vector3(-2.7, WALL_H, 2.6), Vector3(1.7, WALL_H, 2.6)]:
		var l := S.loisteputki(1.5, Color(1.0, 0.96, 0.88))
		l.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), q)
		add_child(l)
	for q: Array in [[Vector3(-2.4, 2.75, -3.3), 1.0, 6.0], [Vector3(2.2, 2.75, -3.2), 0.95, 6.0], [Vector3(-2.4, 2.75, -0.4), 0.8, 5.5], [Vector3(0.6, 2.7, 2.6), 1.0, 7.0]]:
		S.valo(self, q[0], Color(1.0, 0.94, 0.84), q[1], q[2])
	# Oman pöydän valo loisteputkesta edestä ylhäältä: käden ja tussin varjo lipulle
	var s := SpotLight3D.new()
	s.position = Vector3(0.75, WALL_H - 0.15, -0.75)
	s.light_color = Color(1.0, 0.95, 0.86)
	s.light_energy = 3.2
	s.light_size = 0.12
	s.light_specular = 0.25
	s.spot_range = 5.0
	s.spot_angle = 46.0
	s.spot_attenuation = 0.7
	s.shadow_enabled = true
	s.shadow_blur = 1.6
	add_child(s)
	s.look_at_from_position(to_global(s.position), to_global(PAIKKA + Vector3(0.1, 0, 0)))


# --- Ihmiset ------------------------------------------------------------------------------------------------------------------------------

## Kirkkaat silmälasit isoilla sangoilla
## tuuheaan = sangat katoavat tuuheaan tukkaan (add_pilotit vie ne tukan pinnan ulkopuolelle, mikä sopii vain sileään päähän).
static func lasit(c: Node3D, kehys: Color, tuuheaan := false) -> void:
	var ba := Looks.add_pilotit(c, kehys, Color(0.75, 0.8, 0.85))
	if tuuheaan:
		for mi: MeshInstance3D in ba.find_children("*", "MeshInstance3D", true, false):
			var bb := mi.mesh.get_aabb()
			if bb.size.z > 0.08:
				var s := signf(bb.get_center().x)
				var h := Vector3(s * minf(absf(bb.position.x), absf(bb.end.x)), bb.end.y - 0.004, bb.end.z)
				K.putki(mi.get_parent(), h, h + Vector3(s * 0.004, 0.001, -0.07), 0.0012, mi.material_override)
				mi.free()
	for mi: MeshInstance3D in ba.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as StandardMaterial3D
		if m != null and m.vertex_color_use_as_albedo:
			m.vertex_color_use_as_albedo = false
			m.albedo_color = Color(0.86, 0.90, 0.94, 0.16)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		elif m != null:
			m.metallic = 0.1
			m.roughness = 0.3


func _ihmiset() -> void:
	kuuluttaja = Looks.make(self, {"model": "female", "hair": "Hair_Long", "kampaus": "permis", "hair_color": Color(0.20, 0.13, 0.09), "mpfb_shirt": "long", "paita": "kaulus", "shirt": Color(0.90, 0.88, 0.82), "pants": Color(0.18, 0.2, 0.3), "height": 1.66})
	kuuluttaja.position = KUULUTTAJA
	kuuluttaja.rotation.y = B.yaw_to(Vector3(0.12, 0, 1))
	kuuluttaja.play("Idle", 0.0)
	kuuluttaja.set_meta("nimi", "Kuuluttaja")
	lasit(kuuluttaja, Color(0.45, 0.28, 0.14), true)
	emanta = Looks.make(self, {"model": "female", "hair": "Hair_Long", "hair_color": Color(0.62, 0.45, 0.24), "shirt": Color(0.90, 0.72, 0.16), "pants": Color(0.16, 0.22, 0.42), "jeans": true, "height": 1.68})
	emanta.position = EMANNAN_PAIKKA
	emanta.rotation.y = B.yaw_to(Vector3(0.1, 0, 1))
	emanta.set_tyyli("rento", 0.8)
	emanta.play("Idle", 0.0)
	emanta.set_meta("nimi", "Bingoemäntä")
	for nimi: String in VAKI:
		var v: Array = VAKI[nimi]
		var o := Looks.make(self, v[2])
		o.set_meta("nimi", nimi)
		o.play("Sitting_Idle", 0.0)
		o.anim.advance(float(v[0]) * 0.7 + 4.0)
		var z: float = RIVIT[v[1]]
		Pose.seat(o, Vector3(0, 0, -1), Vector3(v[0], ISTUIN_Y, z + TUOLI_Z - 0.02))
		Pose.feet_to_floor(o, 0.0, Vector3(0, 0, -1))
		Pose.nojaa_eteen(o, 0.30)
		if (v[3] as Color).a > 0.0:
			lasit(o, v[3])
		pelaajat[nimi] = o
		tussit[nimi] = tussi(self, [Color(0.12, 0.26, 0.70), Color(0.10, 0.50, 0.24), Color(0.52, 0.16, 0.62), Color(0.86, 0.36, 0.08), Color(0.10, 0.45, 0.62)][pelaajat.size() - 1])
		_leima[nimi] = {"t": 9.0, "kohde": Vector3(0.05, 0, 0.0), "ennen": Vector3(0.05, 0, 0.0)}
		_katse[nimi] = [Vector3.ZERO, 0.0, 0.0]
		_nosto[nimi] = 0.0


## Naapuri leimaa lippuunsa (peli kutsuu, kun hänen kortillaan on huudettu numero).
func leimaa(nimi: String) -> void:
	var l: Dictionary = _leima[nimi]
	l.ennen = l.kohde
	l.t = -_rng.randf_range(0.2, 1.1)
	l.kohde = Vector3(_rng.randf_range(-0.12, 0.17), 0, _rng.randf_range(-0.05, 0.06))


## Kaikkien päät kääntyvät kohteeseen (salin piste) tai takaisin omaan lippuun (paino 0).
func katsokaa(kohde: Vector3, paino: float, paitsi := "") -> void:
	for nimi: String in _katse:
		if nimi == paitsi:  # voittaja itse katsoo kuuluttajaan
			_katse[nimi][0] = KUULUTTAJA + Vector3(0, 1.5, 0)
		elif paino > 0.0:
			_katse[nimi][0] = kohde
		_katse[nimi][2] = paino


func _kasi(o: Node3D, nimi: String) -> void:
	var x: float = VAKI[nimi][0]
	var z: float = RIVIT[VAKI[nimi][1]]
	var inv: Transform3D = o.transform.affine_inverse()
	var gb: Basis = inv.basis
	var l: Dictionary = _leima[nimi]
	var u := smoothstep(0.0, 1.0, clampf(float(l.t) / 0.45, 0.0, 1.0))
	var lyonti := exp(-pow((float(l.t) - 0.56) / 0.06, 2.0))
	var karki := Vector3(x, POYTA_Y + 0.004, z + 0.02) + (l.ennen as Vector3).lerp(l.kohde, u) + Vector3(0, 0.032 * (1.0 - lyonti) + 0.02 * sin(PI * u), 0)
	var n: float = smoothstep(0.0, 1.0, _nosto[nimi])
	var ylos := Vector3(x + 0.27, 1.37, z + 0.36)  # käsi ja tussi ylös huudettaessa
	var akseli := Vector3(0.34, 1.0, 0.42).normalized().lerp(Vector3(0.12, 1, 0.1), n).normalized()
	karki = karki.lerp(ylos, n) + Vector3(0.08, 0, -0.18) * sin(PI * n)  # kaaressa pöydän yltä, ei kasvojen edestä
	var t: Node3D = tussit[nimi]
	var ax := Vector3(0, 0, 1) - akseli * akseli.z
	t.transform = Transform3D(Basis(akseli.cross(ax.normalized()), akseli, ax.normalized()), karki)
	var p := karki + akseli * 0.070
	Ote.tartu(o, "_r", 0.0152, inv * p, gb * akseli, gb * Vector3(-0.75, -0.25, -0.3).lerp(Vector3(-0.6, 0.0, -0.7), n), gb * Vector3(-0.7, -0.1, -0.6).lerp(Vector3(0, 0.4, -1), n),
		inv * (p + Vector3(0.24, -0.10, 0.25).lerp(Vector3(0.18, -0.35, 0.05), n)))
	if n > 0.01:  # ilmassa tussi kulkee kädessä: paikka oikeasta käden luusta, ei tavoitteesta
		var g: Dictionary = o.get_meta("tanko_ote_r_152")
		var sk: Skeleton3D = o.skeleton
		var h: Transform3D = o.transform * (o.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).orthonormalized()
		var tavoite: Transform3D = o.transform * Ote.kasi(g, inv * p, gb * akseli, gb * Vector3(-0.75, -0.25, -0.3).lerp(Vector3(-0.6, 0.0, -0.7), n), gb * Vector3(-0.7, -0.1, -0.6).lerp(Vector3(0, 0.4, -1), n))
		t.transform = t.transform.interpolate_with(h * tavoite.orthonormalized().affine_inverse() * t.transform, smoothstep(0.0, 0.25, n))
	# Vasen käsi pitää lipun reunasta
	var v := Vector3(x - 0.235, POYTA_Y + 0.030, z + 0.10)
	var sormet := Vector3(0.45, 0, -1).normalized()
	o.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", inv * v, inv * (v + Vector3(-0.20, 0.02, 0.22)))
	o.set_ik_orient("arm_l", Pose.palm_basis(o, "_l", gb * sormet, gb * Vector3.DOWN), 1.0)


func _paa(o: Node3D, nimi: String, delta: float) -> void:
	var k: Array = _katse[nimi]
	k[1] = move_toward(k[1], k[2], delta * 2.4)
	var u: float = smoothstep(0.0, 1.0, k[1])
	var suunta: Vector3 = (k[0] as Vector3) - (o.position + Vector3(0, 0.75, 0))
	var y := clampf(wrapf(atan2(-suunta.x, -suunta.z) - o.rotation.y, -PI, PI), -1.15, 1.15) * u
	var ala := -0.42 * (1.0 - u) + 0.05 * sin(_t * 0.7 + float(VAKI[nimi][0]))  # katse lipussa
	o.set_override("neck_01", Vector3.UP, y * 0.45)
	o.set_override("Head", (Vector3.UP * (y * 0.55) + Vector3.RIGHT * (0.28 + ala)).normalized() if absf(y) + absf(0.28 + ala) > 0.001 else Vector3.UP,
		(Vector3.UP * (y * 0.55) + Vector3.RIGHT * (0.28 + ala)).length())


# --- Emännän kulku ja palkinnot ---------------------------------------------------------------------------------------------------------

const KANTO := {"_r": Vector3(0.17, 1.04, -0.27), "_l": Vector3(-0.27, 0.80, -0.08)}  # esineen otekohta hahmon avaruudessa (-Z eteen)
const OTTEEN_SADE := {"kahvi": 0.034, "makkara": 0.0185, "kortti": 0.006}
var _kuorma := {}  # käsi -> {"laji", "solmu", "paikka": Transform3D salissa}
var _kanto_u := 0.0  # 0 = kädet animaatiossa, 1 = kannossa
var _ojennus := -1.0  # esineet pöytään (s)
var _lepokadet := {}


## Emäntä kävelee pisteestä toiseen (salin lattialla) ja kääntyy lopuksi pisteeseen kohti.
func emanta_kavelee(reitti: Array, kohti: Vector3, valmis := Callable()) -> void:
	_kulku = reitti.duplicate()
	_kulku.append(kohti)
	_kulku_valmis = valmis
	emanta.play("Walk", 0.2)


func emanta_perilla() -> bool:
	return _kulku.is_empty()


## Reitti odotuspaikalta voittajan luo: [pisteet, katseen kohde]. "" = pelaaja.
func reitti(nimi: String) -> Array:
	if nimi == "":
		return [[KAYTAVA, Vector3(-1.18, 0, -0.25), EMANTA_LUONA], PAIKKA + Vector3(0.1, 0, 0.12)]
	var x: float = VAKI[nimi][0]
	if VAKI[nimi][1] == 1:
		return [[KAYTAVA, Vector3(-1.18, 0, -0.82), Vector3(x, 0, -0.82)], Vector3(x, 0, 0.5)]
	var p := Vector3(x + 0.05, 0, RIVIT[0] - 0.80)
	return [[Vector3(-1.0, 0, -2.85), p] if x < -1.0 else [p], Vector3(x + 0.05, 0, RIVIT[0] + 0.5)]


## Palkinto emännän käsiin ja voittajan pöytään: laji "kahvi" (paketti ja lenkkimakkara) tai "kortti" (ostokortti kuoressa).
func tuo_palkinto(laji: String, nimi: String, valmis := Callable()) -> void:
	var paikat: Dictionary
	if nimi == "":
		paikat = {"_r": Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.50, POYTA_Y + 0.0005, 0.02)), "_l": Transform3D(Basis(Vector3.UP, PI - 0.12), Vector3(-0.42, POYTA_Y + 0.0190, -0.255))}
	else:
		var h := Vector3(VAKI[nimi][0], HYLLY_Y, RIVIT[VAKI[nimi][1]] - POYTA_SYV / 2.0 - 0.06)
		paikat = {"_r": Transform3D(Basis(Vector3.UP, PI), h + Vector3(-0.12, 0.0005, 0)), "_l": Transform3D(Basis(Vector3.UP, PI / 2.0), h + Vector3(0.20, 0.0190, 0.01))}
	_kuorma.clear()
	for lr: String in (["_r", "_l"] if laji == "kahvi" else ["_r"]):
		var l: String = "kortti" if laji == "kortti" else ("kahvi" if lr == "_r" else "makkara")
		var n: Node3D = _paketti(self, Vector3.ZERO) if l == "kahvi" else _makkara(self, Vector3.ZERO) if l == "makkara" else _ostokortti(self, Vector3.ZERO)
		n.visible = false
		S.vain_lahelta(n)
		_kuorma[lr] = {"laji": l, "solmu": n, "paikka": paikat[lr]}
		_tuodut.append(n)
		_lepokadet[lr] = emanta.bone_position("hand" + lr)
	_kanto_u = 0.0
	_ojennus = -1.0
	var r := reitti(nimi)
	emanta_kavelee(r[0], r[1], func() -> void:
		_ojennus = 0.0
		_ojennus_valmis = valmis)


var _tuodut: Array = []
var _ojennus_valmis := Callable()


func siivoa_palkinnot() -> void:
	for n: Node3D in _tuodut:
		if is_instance_valid(n):
			n.queue_free()
	_tuodut.clear()
	_kuorma.clear()
	for lr: String in ["_r", "_l"]:
		emanta.clear_ik_chain("arm" + lr)
		emanta.clear_grip(lr)
	Pose.nojaa_eteen(emanta, 0.0)


func emanta_takaisin(nimi: String) -> void:
	var p: Array = (reitti(nimi)[0] as Array).duplicate()
	p.reverse()
	p.append(EMANNAN_PAIKKA)
	emanta_kavelee(p, EMANNAN_PAIKKA + Vector3(0.1, 0, 1))


## Emäntä heti odotuspaikalle (uusi ilta tai kuvakulma, jossa häntä ei näy).
func emanta_kotiin() -> void:
	siivoa_palkinnot()
	_kulku.clear()
	_kulku_valmis = Callable()
	emanta.position = EMANNAN_PAIKKA
	emanta.rotation.y = B.yaw_to(Vector3(0.1, 0, 1))
	emanta.play("Idle", 0.0)


## Esineen asento otteessa hahmon avaruudessa: p = otekohta, akseli = otteen akseli.
static func _kuorman_kehys(laji: String, p: Vector3) -> Transform3D:
	match laji:
		"kahvi":  # kämmen paketin leveällä kyljellä, sormet etureunan ympäri: etureuna otteen säteen päässä
			return Transform3D(Basis(Vector3.UP, PI / 2.0), p + Vector3(0, -0.060, 0.017))
		"makkara":  # rengas riippuu sormista, solmut taakse
			return Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), p - Vector3(0, 0.088, 0))
	return Transform3D(Basis(Vector3.RIGHT, 0.9) * Basis(Vector3.UP, PI / 2.0), p + Vector3(-0.02, 0, -0.05))


func _emannan_kadet(delta: float) -> void:
	if _kuorma.is_empty():
		return
	var ojennus := 0.0
	if _ojennus >= 0.0:
		_ojennus += delta
		ojennus = smoothstep(0.0, 0.75, _ojennus) * (1.0 - smoothstep(1.0, 1.7, _ojennus))
		if _ojennus > 1.0 and _kanto_u > 0.0:
			_kanto_u = 1.0 - smoothstep(1.0, 1.9, _ojennus)
	else:
		_kanto_u = move_toward(_kanto_u, 1.0, delta * 2.5)
	Pose.nojaa_eteen(emanta, 0.62 * ojennus)
	var xf := emanta.transform
	var inv := xf.affine_inverse()
	var u := smoothstep(0.0, 1.0, _kanto_u)
	for lr: String in _kuorma:
		var k: Dictionary = _kuorma[lr]
		var s := 1.0 if lr == "_r" else -1.0
		var n: Node3D = k.solmu
		var kanto: Vector3 = (_lepokadet[lr] as Vector3).lerp(KANTO[lr], u)
		var kehys := _kuorman_kehys(k.laji, KANTO[lr])
		var kohde: Transform3D = inv * (k.paikka as Transform3D)
		# Otekohta pöydässä: sama kohta esineestä kuin kannossa
		var ote_kohta: Vector3 = kohde * (kehys.affine_inverse() * (KANTO[lr] as Vector3))
		var p := kanto.lerp(ote_kohta, ojennus)
		var akseli := Vector3.UP if k.laji == "kahvi" else Vector3(0, 0, 1).slerp(Vector3(1, 0, 0), ojennus) if k.laji == "makkara" else Vector3(1, 0, 0)
		var sisaan := Vector3(-s, 0, 0) if k.laji == "kahvi" else Vector3(-s, 0, 0).slerp(Vector3(0, -0.90, 0.42).normalized(), ojennus) if k.laji == "makkara" else Vector3(0, -0.6, -0.8)
		var sormet := Vector3(0, -0.15, -1) if k.laji != "makkara" else Vector3(0, -1, 0).lerp(Vector3(0.1, -0.45, -0.9), ojennus)
		Ote.tartu(emanta, lr, OTTEEN_SADE[k.laji], p, akseli, sisaan.normalized(), sormet.normalized(), p + Vector3(0.14 * s, 0.02, 0.30) * (1.0 if k.laji != "makkara" else 0.6) + Vector3(0, 0.2 if k.laji == "makkara" else -0.1, 0))
		emanta.set_ik_orient("arm" + lr, Ote.kasi(emanta.get_meta("tanko_ote%s_%d" % [lr, roundi(float(OTTEEN_SADE[k.laji]) * 10000.0)]), p, akseli, sisaan.normalized(), sormet.normalized()).basis, u)
		if _ojennus < 0.85:
			var kadessa := xf * Transform3D(kehys.basis, kehys.origin + p - (KANTO[lr] as Vector3))
			var alas := smoothstep(0.35, 0.80, _ojennus)
			n.transform = Transform3D(Basis(kadessa.basis.get_rotation_quaternion().slerp((k.paikka as Transform3D).basis.get_rotation_quaternion(), alas)), kadessa.origin.lerp((k.paikka as Transform3D).origin, alas))
			n.visible = _kanto_u > 0.55
		else:
			n.transform = k.paikka
	if _ojennus > 1.95:
		_kuorma.clear()
		_ojennus = -1.0
		for lr: String in ["_r", "_l"]:
			emanta.clear_ik_chain("arm" + lr)
			emanta.clear_grip(lr)
		Pose.nojaa_eteen(emanta, 0.0)
		if _ojennus_valmis.is_valid():
			var c := _ojennus_valmis
			_ojennus_valmis = Callable()
			c.call()


func _emannan_askel(delta: float) -> void:
	if _kulku.is_empty():
		return
	if _kulku.size() > 1:
		var d: Vector3 = (_kulku[0] as Vector3) - emanta.position
		d.y = 0.0
		var s := 1.45 * delta
		if d.length() <= s:
			emanta.position = Vector3(_kulku[0].x, 0, _kulku[0].z)
			_kulku.pop_front()
			if _kulku.size() == 1:
				emanta.play("Idle", 0.25)
		else:
			emanta.position += d.normalized() * s
			emanta.rotation.y = lerp_angle(emanta.rotation.y, B.yaw_to(d.normalized()), 1.0 - exp(-9.0 * delta))
		return
	var ty := B.yaw_to(((_kulku[0] as Vector3) - emanta.position).normalized() * Vector3(1, 0, 1))
	emanta.rotation.y = lerp_angle(emanta.rotation.y, ty, 1.0 - exp(-8.0 * delta))
	if absf(wrapf(ty - emanta.rotation.y, -PI, PI)) < 0.05:
		_kulku.clear()
		if _kulku_valmis.is_valid():
			var c := _kulku_valmis
			_kulku_valmis = Callable()
			c.call()


# --- Joka ruutu -------------------------------------------------------------------------------------------------------------------------------

## Uusi numero: pallo nousee putkea pitkin kuppiin ja kuuluttaja näyttää sitä.
func nosta(n: int) -> void:
	_nousu = 0.0
	_nousija.visible = true
	_nousijan_teksti.text = str(n)


func _process(delta: float) -> void:
	_t += delta
	taulu.askel(delta)
	_pallokone(minf(delta, 1.0 / 30.0))
	_emannan_askel(delta)
	_emannan_kadet(delta)
	if Engine.get_process_frames() < _valmis_ruutu:
		return
	for nimi: String in pelaajat:
		var o: Node3D = pelaajat[nimi]
		var l: Dictionary = _leima[nimi]
		l.t += delta
		_nosto[nimi] = move_toward(_nosto[nimi], 1.0 if voittaja == nimi else 0.0, delta * 3.0)
		_paa(o, nimi, delta)
		_kasi(o, nimi)
	_kuuluttaja_askel(delta)


func _pallokone(delta: float) -> void:
	_puhallus = move_toward(_puhallus, 1.0 if puhaltaa else 0.0, delta * 1.5)
	for i in PALLOJA:
		var p := _p[i]
		var v := _v[i]
		v.y -= 9.8 * delta
		if p.y <= _lepo[i].y + 0.001:
			p.y = _lepo[i].y
			if _puhallus > 0.05 and _rng.randf() < 7.0 * _puhallus * delta:  # puhallus heittää pallon ilmaan
				v = Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.8, 2.3) * sqrt(_puhallus), _rng.randf_range(-0.35, 0.35))
			else:
				v = Vector3(0, 0, 0)
				p = p.lerp(_lepo[i], 1.0 - exp(-6.0 * delta))
		p += v * delta
		if absf(p.x) > 0.365:
			p.x = 0.365 * signf(p.x)
			v.x *= -0.6
		if p.z > 0.265 or p.z < -0.09:
			p.z = clampf(p.z, -0.09, 0.265)
			v.z *= -0.6
		if p.y > 0.84:
			p.y = 0.84
			v.y *= -0.4
		_p[i] = p
		_v[i] = v
		_pallot.set_instance_transform(i, Transform3D(Basis(), p))


const KUPPI := Vector3(0, PH + 0.185, 0.03)
const NAYTTO := Vector3(-0.27, PH + 0.42, -0.06)  # kuuluttajan oikealla, ei kasvojen edessä

func _kuuluttaja_askel(delta: float) -> void:
	var pn := PONTTO + Vector3(0, LAVA_H, 0)
	var inv: Transform3D = kuuluttaja.transform.affine_inverse()
	# Vasen käsi pöntön kannella papereilla
	var v := pn + Vector3(0.12, PH + 0.062, -0.24)
	kuuluttaja.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", inv * v, inv * (v + Vector3(0.25, -0.12, -0.2)))
	kuuluttaja.set_ik_orient("arm_l", Pose.palm_basis(kuuluttaja, "_l", inv.basis * Vector3(-0.35, 0, 1), inv.basis * Vector3.DOWN), 1.0)
	if not kuuluttaja.has_meta("pallo_ote"):
		var opts := {"oblique": 0.12, "sivuava": true}
		var g0: Dictionary = Ote.solve(kuuluttaja, "_r", 0.024, opts, Ote.fit(kuuluttaja, "_r", 0.024, opts))
		kuuluttaja.set_meta("pallo_ote", g0)
		if not g0.is_empty():
			kuuluttaja.set_grip("_r", Ote.osittain(kuuluttaja, g0.rots, 0.6, 0.85))
	# Oikea käsi lepää kannella, poimii pallon kupista ja nostaa sen näkyviin kämmen saliin päin
	var lepo := Transform3D(Pose.palm_basis(kuuluttaja, "_r", inv.basis * Vector3(0.2, 0, 1), inv.basis * Vector3.DOWN), inv * (pn + Vector3(-0.24, PH + 0.075, -0.24)))
	var u := 0.0
	if _nousu >= 0.0:
		_nousu += delta
		var t := _nousu
		var esille := smoothstep(0.5, 0.95, t)
		var pallo := Vector3(0, lerpf(0.62, KUPPI.y, smoothstep(0.0, 0.35, t)), 0.03) if t < 0.5 else KUPPI.lerp(NAYTTO, esille)
		u = smoothstep(0.05, 0.45, t) * (1.0 - smoothstep(1.75, 2.1, t))
		_nousija.position = pallo
		_nousija.visible = t < 1.8
		var g: Dictionary = kuuluttaja.get_meta("pallo_ote")
		if not g.is_empty():
			if t > 0.5:  # pallo kulkee kädessä: paikka otteen keskeltä, ei tavoitteesta
				var sk: Skeleton3D = kuuluttaja.skeleton
				var h: Transform3D = kuuluttaja.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))
				_nousija.position = kuuluttaja.transform * (h.origin + h.basis.orthonormalized() * (g.center as Vector3) * float(g.scale)) - pn
			var kohta := pallo if t > 0.5 else KUPPI
			var k: Transform3D = Ote.kasi(g, inv * (pn + kohta), inv.basis * Vector3(1, 0.0, 0.0), inv.basis * Vector3(0, -0.75, 0.65).lerp(Vector3(0.25, -0.2, 1), esille).normalized(),
				inv.basis * Vector3(0, 0.5, 0.8).lerp(Vector3(0.1, 1, 0.1), esille))
			lepo = Transform3D(Basis(lepo.basis.get_rotation_quaternion().slerp(k.basis.get_rotation_quaternion(), u)), lepo.origin.lerp(k.origin, u))
		if t > 2.2:
			_nousu = -1.0
	var kohta_s := kuuluttaja.transform * lepo.origin
	kuuluttaja.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", lepo.origin, inv * (kohta_s + Vector3(-0.28, -0.25, -0.15)))
	kuuluttaja.set_ik_orient("arm_r", lepo.basis, 1.0)
	kuuluttaja.set_override("Head", Vector3.RIGHT, -0.16 * (1.0 - u))
