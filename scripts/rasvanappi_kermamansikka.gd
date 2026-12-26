extends "res://scripts/rasvanappi_maisto.gd"
## Kermamansikka: Rasvanapin maistamiskohta naisen olohuoneessa (rasvanappi_game.gd, sääntö "kerma"). Kukaan ei maista sormea:
## häviäjä sipaisee kerman sormesta mansikkaan, haukkaa kermamansikan ja pureskelee. Väärä arvaus: kerma on omassa vasemmassa
## etusormessa. Oikea arvaus: arvaaja on vieressä ja ojentaa kermasormensa kuvaan (vain käsivarsi näkyy).
## Kamera, valot, mitat ja rajaus solisluista ylöspäin kuten rasvanappi_maisto.gd:ssä. Mansikka on mansikka.gd.

const Mansikka := preload("res://scripts/mansikka.gd")

## Vaiheet (s): lamppu, katse sormeen, kädet lähenevät, sipaisu alkaa ja loppuu, marja nousee, suussa, haukattu pois, reaktio, valo sammuu.
const VAIHEET := {"valo": 0.35, "epailys": 0.7, "lahto": 1.15, "sipaisu": 1.5, "irti": 1.9, "nosto": 2.15, "suussa": 2.5, "pois": 2.85,
	"reaktio": 3.95, "loppu": 6.5}

## Käsien asennot huulista: [kärjen paikka, kärjen suunta, kynnen puoli]. Marja oikeassa kädessä, kermasormi toisessa.
var marja_odottaa := [Vector3(0.050, -0.050, -0.135), Vector3(-0.80, -0.10, 0.10), Vector3(0.0, 0.75, -0.6)]
var marja_suussa := [Vector3(-0.004, 0.0, 0.016), Vector3(-0.66, -0.12, 0.74), Vector3(-0.2, 0.9, -0.1)]
var marja_lepo := [Vector3(0.075, -0.045, -0.170), Vector3(-0.195, -0.199, -0.961), Vector3(-0.04, 0.98, -0.195)]  # puraisupinta kameraan (--osa=haelepo)
var sormi_nayttaa := [Vector3(-0.078, -0.030, -0.135), Vector3(0.16, 0.97, 0.12), Vector3(-0.1, 0.0, -1.0)]
var marja_kyynar := Vector3(0.42, -0.62, -0.12)
## Arvaaja maistajan vasemmalla puolella (maistajan avaruus): vartalo jää kuvan ulkopuolelle ja käsi yltää (--osa=haeantaja).
## Korkeudessa 14 cm lisää, jotta polvillaan olevan sääret eivät ole lattian sisällä.
var antaja_paikka := Vector3(-0.58, 0.14, -0.42)
var antaja_kaanto := -0.35
var antaja_kyynar := Vector3(-0.50, -0.65, -0.10)
var sormi_antaa := [Vector3(-0.078, -0.030, -0.135), Vector3(0.748, 0.657, -0.100), Vector3(-0.406, 0.497, -0.767)]

var _antaja: Node3D  # arvaajan konttaaja oikeassa arvauksessa
var _sch: Node3D  # kermasormen omistaja
var _slr := "_l"
var _skasi := Transform3D()  # kermakäden luu sormen kehyksessä
var _mkasi := Transform3D()  # oikean käden luu marjan kehyksessä (origo kärjessä, -Z kärjen suunta)
var _marja: Node3D


func aloita(c: Node3D, tunnus: String, _kermaa: bool, toisen_sormi: bool, antaja: Node3D = null) -> void:
	t = 0.0
	toisen = toisen_sormi
	T = VAIHEET
	paalla = true
	_c = c
	_ch = c.ch
	_kerma = true
	_antaja = antaja if toisen else null
	_reaktio = REAKTIOT.get(tunnus, [IRVISTYS, 0.8, -0.04])
	for k: Node3D in _hall.crawlers:
		k.visible = k == c or (k == _antaja and _antaja != null)
		k.set_butter(false)
	c.disguise(false)
	c.position = PAIKKA
	c.rotation = Vector3(0, PI, 0)
	c.set_stance("polvi")
	var ilm: Node = _ch.get("ilmeet")
	if ilm != null:
		ilm.aseta("neutraali", 1.0, true)
		ilm.katso(_katse)
	_ch.refresh_pose()
	_mittaa()
	_sch = _ch
	_slr = "_l"
	if _antaja != null:
		_antaja.disguise(false)
		_antaja.rotation = Vector3(0, PI + antaja_kaanto, 0)
		_antaja.set_stance("polvi")
		_sch = _antaja.ch
		_slr = "_r"
		_sch.refresh_pose()
	_skasi = _sormiote(_sch, _slr)
	_marjaote()
	_rasva()
	_rajaa()
	_asento(0.0)
	_ch.refresh_pose()
	_sch.refresh_pose()
	cam.current = true


func lopeta() -> void:
	if not paalla:
		return
	if is_instance_valid(_ch):
		_ch.clear_grip("_l")
	if is_instance_valid(_antaja):
		_sch.clear_grip("_r")
		_antaja.disguise(true)
		_antaja.set_stance("crawl")
	_antaja = null
	_marja = null
	super.lopeta()


func askel(delta: float) -> void:
	if not paalla:
		return
	var ennen := t
	t += delta
	_asento(delta)
	_valot()
	var ilm: Node = _ch.get("ilmeet")
	if ilm != null:
		_ilme(ilm, ennen)
	# Kerma siirtyy sormesta marjan kärkeen sipaisun aikana: sormi puhdistuu.
	var siirto := smoothstep(T.sipaisu + 0.08, T.irti - 0.08, t)
	_nokare.scale = Vector3.ONE * maxf(0.05, 1.0 - siirto)
	_nokare.visible = siirto < 0.75  # pienempi jäisi sormenpään sisään
	var huppu: Node3D = _marja.get_node("Kerma")
	var haukattu: bool = t >= T.suussa + 0.2
	huppu.visible = siirto > 0.02 and not haukattu
	huppu.scale = Vector3(lerpf(0.85, 1.0, siirto), 1.0, lerpf(0.85, 1.0, siirto))
	huppu.position.y = lerpf(-0.006, 0.0, siirto)
	if ennen < T.suussa + 0.2 and haukattu:
		(_marja.get_node("Karki") as Node3D).visible = false
		for n: Node3D in _naamassa:
			n.visible = true
		_roiske.position = to_local(_ch.to_global(_huuli_nyt() + Vector3(0.01, 0, -0.02)))
		_roiske.restart()
		_roiske.emitting = true


# --- Mitat -------------------------------------------------------------------------------------------------------------------

## Mansikka peukalon ja etusormen välissä verhiöstä, kärki sormien suuntaan.
func _marjaote() -> void:
	var g := Ote.pinch(_ch, "_r", 0.0045, {"etu": [0.70, 0.60, 0.25], "muut": {"middle": [0.95, 0.75, 0.35], "ring": [1.1, 0.9, 0.45],
		"pinky": [1.15, 0.95, 0.5]}, "kallistus": 0.0})
	_ch.set_grip("_r", g.rots)
	var s: float = g.scale
	var z := -(g.suunta as Vector3)
	var y := -(g.pehmea as Vector3)
	var karki: Vector3 = (g.center as Vector3) + (g.suunta as Vector3) * (Mansikka.OTE_Y - Mansikka.KARKI_Y) / s
	_mkasi = Transform3D(Basis(y.cross(z).normalized() / s, y / s, z / s), karki).affine_inverse()
	_marja = Mansikka.tee(11)
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand_r"
	_ch.skeleton.add_child(ba)
	ba.add_child(_marja)
	_marja.transform = _mkasi.affine_inverse() * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, 0, -Mansikka.KARKI_Y))
	_hall._set_layers(ba, true)
	_vanhat.append(ba)


# --- Liike -------------------------------------------------------------------------------------------------------------------

static func _kohta(h: Vector3, a: Array, siirto := Vector3.ZERO) -> Transform3D:
	return _kehys(h + (a[0] as Vector3) + siirto, a[1], a[2])


## Käsi kehykseen f (maistajan avaruudessa): ch = käden omistaja, kyynar = kyynärpään vihje maistajan avaruudessa.
func _vie_kasi(ch: Node3D, lr: String, f: Transform3D, kasi: Transform3D, kyynar: Vector3) -> void:
	var k := f * kasi
	if ch != _ch:
		k = ch.global_transform.affine_inverse() * _ch.global_transform * k
		kyynar = ch.to_local(_ch.to_global(kyynar))
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, k.origin, kyynar)
	ch.set_ik_orient("arm" + lr, k.basis.orthonormalized(), 1.0)


func _asento(_delta: float) -> void:
	var h := _huuli_nyt()
	var lahelle := smoothstep(T.lahto, T.sipaisu, t)
	var sipaisu := smoothstep(T.sipaisu, T.irti, t)
	var nosto := smoothstep(T.irti, T.nosto, t)
	var suuhun := smoothstep(T.nosto, T.suussa, t) * (1.0 - smoothstep(T.pois, T.pois + 0.28, t))
	var lepo := smoothstep(T.pois + 0.05, T.pois + 0.6, t)
	var elo := Vector3(sin(t * 1.9) * 0.0015, sin(t * 2.3) * 0.002, 0)
	# Kermasormi: näyttää, tulee keskelle sipaistavaksi ja vetäytyy.
	var sormi: Vector3 = Vector3(0.030, -0.018, 0.0) * lahelle * (1.0 - nosto) + elo
	var pois := Vector3(-0.07, -0.13, 0.0) if _antaja == null else Vector3(-0.36, -0.10, 0.0)
	if _antaja != null:  # arvaaja vetäytyy kätensä mukana kuvasta
		_antaja.global_position = _c.to_global(antaja_paikka + Vector3(-0.30, 0.0, 0.0) * smoothstep(T.irti + 0.05, T.suussa, t))
	sormi += pois * smoothstep(T.irti + 0.05, T.suussa, t)
	var asento: Array = sormi_nayttaa if _antaja == null else sormi_antaa
	var fs := _kohta(h, asento, sormi)
	# Marja: kärki pyyhkäisee nokareen läpi oikealta vasemmalle ja nousee.
	var nokare: Vector3 = (asento[0] as Vector3) + Vector3(0.030, -0.018, 0.0) + (asento[1] as Vector3).normalized() * 0.012
	var alku: Vector3 = nokare + Vector3(0.022, 0.004, 0.0) - (marja_odottaa[0] as Vector3)
	var loppu: Vector3 = nokare + Vector3(-0.020, 0.016, 0.0) - (marja_odottaa[0] as Vector3)
	var siirto := (alku * lahelle).lerp(loppu, sipaisu).lerp(Vector3(-0.01, 0.02, 0.0), nosto)
	var fm := _kohta(h, marja_odottaa, siirto - elo)
	fm = fm.interpolate_with(_kohta(h, marja_lepo, elo), lepo)
	fm = fm.interpolate_with(_kohta(h, marja_suussa), suuhun)
	_vie_kasi(_ch, "_r", fm, _mkasi, h + marja_kyynar)
	_vie_kasi(_sch, _slr, fs, _skasi, h + (Vector3(-0.42, -0.62, -0.12) if _antaja == null else antaja_kyynar))
	var katse := h + Vector3(0.02, 0.05, -1.4)
	if t > T.valo + 0.2 and t < T.pois:
		katse = fs.origin if t < T.irti else fm.origin
	_paan_liike(h, katse, smoothstep(T.valo, T.epailys, t) * (1.0 - suuhun) * (1.0 - lepo))


func _ilme(ilm: Node, ennen: float) -> void:
	var yli := func(v: float) -> bool: return ennen < v and t >= v
	if yli.call(T.valo + 0.02):  # häikäistyy
		ilm.aseta({"silmat_viiru": 1.0, "silma_v": 0.55, "silma_o": 0.65, "kulmat_alas": 0.7, "nena": 0.3})
	elif yli.call(T.epailys):
		ilm.aseta({"kulmat_alas": 0.5, "kulmat_ulko": 0.6, "silmat_viiru": 0.25, "suu_tiukka": 0.5})
	elif yli.call(T.sipaisu):  # tarkkaa työtä
		ilm.aseta({"kulmat_alas": 0.3, "silmat_viiru": 0.35, "suu_torvi": 0.5})
	elif yli.call(T.nosto - 0.05):
		ilm.aseta({"kulmat_ylos": 0.5, "suu_auki": 0.62, "suu_ylos": 0.3})
	elif yli.call(T.suussa + 0.1):  # haukkaus
		ilm.aseta({"silma_v": 0.9, "silma_o": 0.9, "suu_auki": 0.16, "suu_rako": 0.3})
	elif t > T.pois + 0.1 and t < T.reaktio:  # pureskelu, huulet kiinni
		var isku := int((t - T.pois) / 0.17)
		if isku != int((ennen - T.pois) / 0.17):
			var auki := isku % 2 == 0
			var herkku := smoothstep(T.pois + 0.3, T.pois + 0.7, t)
			ilm.aseta({"suu_tiukka": 0.55 if not auki else 0.2, "suu_auki": 0.13 if auki else 0.0, "suu_torvi": 0.2 if not auki else 0.0, "hymy": 0.35 * herkku,
				"kulmat_ylos": 0.6 * herkku, "silma_v": 0.25, "silma_o": 0.25})
	elif yli.call(T.reaktio):  # hetken hiljaisuus: silmät selällään
		ilm.aseta({"kulmat_ylos": 0.9, "silmat_auki": 1.0, "suu_tiukka": 0.6})
	elif yli.call(T.reaktio + 0.35):
		ilm.aseta(_reaktio[0])


# --- Kerma -------------------------------------------------------------------------------------------------------------------

func _rasva() -> void:
	var pysty := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  # nokareen +Y sormen suuntaan
	_nokare = _kiinni("hand" + _slr, tottero(0.0135, 0.025, true), _skasi.affine_inverse() * Transform3D(pysty, Vector3(0, 0, -0.001)), _sch)
	var inv := _paa_tf().affine_inverse()
	var ulos := Basis(Vector3(1, 0, 0), Vector3(0, 0.34, -0.94), Vector3(0, 0.94, 0.34).normalized()).orthonormalized()
	_naamassa.append(_kiinni("Head", tottero(0.0085, 0.010, false), inv * Transform3D(ulos, _nena + Vector3(0, 0.0, 0.0025))))
	for puoli: float in [1.0, -1.0]:
		_naamassa.append(_kiinni("Head", _viiksi(puoli, 0.72), inv))
	for n: Node3D in _naamassa:
		n.visible = false
	var mehu := StandardMaterial3D.new()
	mehu.albedo_color = Color(0.85, 0.1, 0.12)
	mehu.roughness = 0.3
	_roiske.material_override = mehu
	_roiske.direction = Vector3(0.3, 0.6, 1.0)


## Kermaviiksen puolikas ylähuulen päälle ihoa pitkin: paksu keskeltä, kärki kihartuu ylös irti poskesta.
func _viiksi(puoli: float, paksuus := 1.0) -> ArrayMesh:
	var y0 := lerpf(_paa0.y, _nena.y, 0.36)
	var pts: Array[Vector3] = []
	var n := 26
	for i in n + 1:
		var u := float(i) / n
		var x := _paa0.x + puoli * (0.0015 + 0.05 * sin(u * 1.45) / sin(1.45))
		var y := y0 - 0.0075 * sin(minf(u / 0.62, 1.0) * PI) + 0.021 * pow(maxf(0.0, (u - 0.5) / 0.5), 1.7)
		var irti := 0.0035 + 0.007 * smoothstep(0.55, 1.0, u)
		pts.append(Vector3(x, y, pinta(clampf(x, _paa0.x - 0.04, _paa0.x + 0.04), y) - irti))
	for kierros in 3:  # iho on kolmioina: silotetaan käyrä
		var s := pts.duplicate()
		for i in range(1, n):
			s[i] = (pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25
		pts = s
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := 40
	for i in n + 1:
		var u := float(i) / n
		var d := (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var ulos := (Vector3(0, 0, -1) - d * d.dot(Vector3(0, 0, -1))).normalized()
		var yla := d.cross(ulos).normalized()
		var r := 0.0082 * paksuus * pow(maxf(0.0, 1.0 - u), 0.55) * (0.75 + 0.25 * smoothstep(0.0, 0.12, u))
		for j in m:
			var a := TAU * j / m
			var har := 1.0 + 0.16 * cos(6.0 * a + u * 14.0 * puoli)
			st.set_smooth_group(0)
			st.add_vertex(pts[i] + (ulos * cos(a) + yla * sin(a)) * r * har)
	_sivut(st, n, m)
	st.generate_normals()
	return st.commit()
