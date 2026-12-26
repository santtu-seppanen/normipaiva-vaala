extends "res://scripts/kasipeli.gd"
## Baarin pelikoneiden yhteinen pohja (pajatso_game.gd, hedelmapeli_game.gd): rahat, vasemmalla kämmenellä pelaajan markan kolikot ja
## oikean käden sormissa kolikko. Peli on koneen lapsi. Muut kädet, kamera, huutelu ja äänet ovat kasipeli.gd:ssä, koneen oma peli
## aliluokassa. Lisäkoukut: _kammen_esilla, _kammen_siirto, _kourassa, _sormissa, _kolikon_koko ja _kolikon_luisto.

const Raha := preload("res://scripts/pajatso_kone.gd")  # markan kolikko
const Kasa := preload("res://scripts/kolikkokasa_3d.gd")

const VITONEN := 5.0  # vaihtokoneen kolikko

var kone: Dictionary  # koneen rakenna(): solmu ja liikkuvat osat
var money := 10.0
var coins := -1  # markan kolikot (kämmen ja kouru; osa rahoista); -1 = alussa rahoista

var _kadessa_k: MeshInstance3D  # oikean käden kolikko
var _kammen: Kasa
var _vasen := 0.0  # vasen kämmen esillä 0..1
var kammen_kierto := 0.8  # vasemman kämmenen sormien suunta (rad, katseesta oikealle)
var kammen_paikka := Vector3(-0.2, -0.2, -0.42)  # katseen kehyksessä
var kammen_kyynar := Vector3(0.1, -1.0, 0.1)


func _start() -> void:
	super()
	if coins < 0:
		coins = int(money) % int(VITONEN)  # taskun pikkuraha: loput ovat vitosia ja seteleitä
	_kadessa_k = _uusi_kolikko(true)
	_kammen = _uusi_kasa(Rect2(-0.018, -0.03, 0.05, 0.05), 0.0125, 24)  # kämmenen pinta: pajatso_kuvat --osa=hae --ote=kammen


# --- Koukut aliluokalle ---------------------------------------------------------------------------------------------------

func _kammen_esilla() -> bool:
	return false


## Kämmenen siirto (katseen kehyksessä) ja kierto (rad), kun oikea käsi noukkii siitä kolikon.
func _kammen_siirto() -> Array:
	return [Vector3.ZERO, 0.0]


func _kourassa() -> int:
	return coins


## Kolikon ote, jos oikean käden sormissa on nyt kolikko, muuten "".
func _sormissa(_avain: String) -> String:
	return ""


func _kolikon_koko() -> float:
	return 1.0


## Kolikon siirto sormien välissä koneen kehyksessä (rakoon luistava kolikko).
func _kolikon_luisto() -> Vector3:
	return Vector3.ZERO


func _lepo_ote() -> String:
	return "kolikko"


func _tilanne() -> String:
	return "Rahaa %s mk   ·   markan kolikoita %d" % [_eur(money), coins]


func _isannan_nimi() -> String:
	return str(isanta.get("nimi", "Isäntä"))


# --- Kolikot ja kämmen ------------------------------------------------------------------------------------------------------

func _uusi_kolikko(tarkka: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Raha.kolikko(tarkka)
	m.visible = false
	add_child(m)
	return m


func _uusi_kasa(a: Rect2, y: float, enint: int) -> Kasa:
	var k := Kasa.new()
	add_child(k)
	k.aseta(a, y, Raha.kolikko(true), Raha.KOLIKKO_R, Raha.KOLIKKO_T, enint)
	return k


## Vasen kämmen ylöspäin kolikot kourassa: ruudun vasemmassa alakulmassa koneen vieressä.
func _kammen_tf() -> Transform3D:
	var u := smoothstep(0.0, 1.0, _vasen)
	var k := _omat.katse()
	var s: Array = _kammen_siirto()
	return Transform3D(k * Basis(Vector3.UP, -kammen_kierto - float(s[1])), eye + k * (kammen_paikka + (s[0] as Vector3) + Vector3(-0.05, -0.24, 0.1) * (1.0 - u)))


## Vasemman käden ote: kämmenen pinnan kehys (+Y kämmenestä ylös, -Z sormien suunta).
func _kammenote() -> Dictionary:
	if not _otteet.has("kammen"):
		var g := Ote.pinch(_omat.hahmo, "_l", 0.02, {"etu": [0.32, 0.3, 0.15], "muut": {"middle": [0.36, 0.34, 0.15], "ring": [0.42, 0.36, 0.18], "pinky": [0.48, 0.4, 0.2]}})
		var fr := Ote.hand_frame(_omat.hahmo.skeleton, "_l")
		var n: Vector3 = fr.n
		var f: Vector3 = fr.f
		var s: float = g.scale
		var tf := Transform3D(Basis(n.cross(-f) / s, n / s, -f / s), f * float(fr.len) * 0.72 + n * (0.0155 / s))
		_otteet["kammen"] = {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, 0.25), "kyynar": kammen_kyynar, "kasi": tf.affine_inverse()}
	return _otteet["kammen"]


func _kadet_lisa(dict: Dictionary, delta: float) -> void:
	_vasen = move_toward(_vasen, 1.0 if _kammen_esilla() else 0.0, delta * 4.0)
	var kour := clampi(_kourassa(), 0, 20)
	_kammen.visible = _vasen > 0.02
	if _vasen > 0.02:
		var tf := _kammen_tf()
		dict["_l"] = [_kammenote(), tf]
		_kammen.transform = tf
		if _kammen.lepo() != kour:
			_kammen.tayta(kour)


## Kolikko oikean käden sormissa: seuraa todellista kättä.
func _kadet_valmis() -> void:
	var malli := _sormissa(_ka_avain)
	_kadessa_k.visible = malli != ""
	if malli != "":
		var e: Transform3D = _omat.kadessa("_r") * (_ote(malli).kasi as Transform3D).affine_inverse()
		_kadessa_k.transform = Transform3D(e.basis.orthonormalized() * Basis(Vector3.BACK, -PI / 2.0), e.origin).scaled_local(Vector3.ONE * _kolikon_koko())
		_kadessa_k.position += _kolikon_luisto()


func _hud_esteet(s: Vector2) -> Array:
	var e: Array = super(s)
	if _vasen > 0.4:
		e.append(Huutelu.este(_cam, [to_global(_kammen_tf().origin)], 90.0, s))
	return e
