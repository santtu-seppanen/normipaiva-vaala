extends Node3D
## Rasvanapin maistamiskohta 3D:nä (rasvanappi_game.gd, tila "nuolu"; rasvanappi_hall.gd). Kaksi muotoa:
## Väärä arvaus: taskulamppu syttyy pimeässä, ja arvaaja maistaa rasvan omasta sormestaan: katsoo sormea, epäröi, käsi käy suun
## edessä (MAISK, PLOP) ja ilme venähtää.
## Oikea arvaus (toisen): tökätty maistaa arvaajan sormesta. Sitä ei näytetä: on pilkkopimeää, vain äänet ja kerronta, ja lamppu
## syttyy vasta ilmeeseen.
## Kermavaahdosta jää nenään tötterö ja huulen päälle viikset, margariinista kokkare suupieleen.
## Kuva rajataan solisluista ylöspäin: vain kasvot, hartiat ja käsi. Muut ovat pimeässä piilossa ja nauravat.
##
## Solmu on hallin lapsi. aloita(konttaaja, tunnus, kerma) vie konttaajan takaseinän eteen polvilleen, askel(delta) joka
## ruutu, lopeta() palauttaa hallin entiselleen. Kaikki mitat hahmon avaruudessa (eteen -Z, oikea +X), metreinä.

const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")

## Vaiheet (s): lamppu syttyy, katse sormeen, käsi lähtee, sormi suussa, käsi pois, reaktio alkaa, valo sammuu.
const OMA := {"valo": 0.35, "epailys": 0.75, "lahto": 1.45, "suussa": 1.72, "pois": 2.12, "reaktio": 2.3, "loppu": 4.9}
const TOISEN := {"suussa": 0.9, "pois": 1.45, "valo": 1.95, "reaktio": 2.15, "loppu": 4.8}  # valo syttyy vasta maistamisen jälkeen
const PAIKKA := Vector3(8.0, 0.0, 0.8)  # takaseinän edessä: taskulampun kiila ja varjo näkyvät seinällä
const FOV := 30.0
const NYRKKI := {"middle": [1.25, 1.35, 0.7], "ring": [1.3, 1.4, 0.7], "pinky": [1.3, 1.4, 0.7]}
const SORMENPAA := 0.0095  # sormenpään keskikohta luun kärjestä (hedelmapeli_game.gd)

## Reaktio tunnuksen mukaan: [ilme säikähdyksen jälkeen, pään pudistus 0..1, pään kallistus (rad, + taakse)].
## Oletus on irvistys. Ilmeet kanavina (ilmeet.gd KANAVAT).
const IRVISTYS := {"kulmat_alas": 0.9, "kulmat_sisa": 0.5, "silma_v": 0.75, "silma_o": 0.6, "nena": 1.0, "suu_leve": 0.9, "suu_auki": 0.2,
	"huulet_auki": 0.6, "suu_alas": 0.4}
const REAKTIOT := {
	"pekka": [{"kulmat_alas": 1.0, "nena": 1.0, "silmat_viiru": 0.8, "suu_leve": 0.8, "suu_alas": 0.7, "huulet_auki": 0.5}, 1.0, -0.06],
	"arto": [{"kulmat_ulko": 0.9, "kulmat_ylos": 0.3, "silmat_viiru": 0.35, "suu_torvi": 0.35, "suu_ylos": 0.3}, 0.0, 0.14],
	"sinikka": [{"hymy": 0.9, "nena": 0.8, "silma_v": 0.8, "silma_o": 0.8, "suu_ylos": 0.5, "suu_rako": 0.4}, 0.45, 0.05],
	"raimo": [{"kulmat_sisa": 1.0, "suu_alas": 0.9, "silmat_viiru": 0.4, "nena": 0.4}, 0.2, -0.08],
	"katja": [{"hymy": 0.6, "kulmat_ulko": 0.7, "nena": 0.6, "silmat_viiru": 0.6}, 0.15, 0.04],
	"sari": [{"hymy": 0.95, "nena": 0.7, "silma_v": 0.85, "silma_o": 0.85, "suu_ylos": 0.5, "suu_rako": 0.4}, 0.45, 0.05],
	"tero": [{"kulmat_ylos": 0.8, "suu_torvi": 0.3, "suu_alas": 0.3}, 0.0, 0.08],
	"timo": [{"kulmat_ylos": 1.0, "silmat_auki": 1.0, "suu_torvi": 0.6, "suu_auki": 0.2}, 0.0, 0.06],
}

var T := OMA
var t := 0.0
var toisen := false  # rasva tuli toisen sormesta: maistaminen pimeässä, käsi ei ole kuvassa
var paalla := false
var cam: Camera3D
var _hall: Node3D
var _c: Node3D  # konttaaja (crawler3d.gd)
var _ch: Node3D
var _reaktio: Array = []
var _kerma := false
var _valo: SpotLight3D  # taskulamppu
var _reuna: OmniLight3D  # himmeä sivuvalo: hartioiden ääriviiva
var _taytto: OmniLight3D
var _katse: Node3D  # katseen kohde
var _ote := {}
var _kasi := Transform3D()  # käden luu sormen kehyksessä
var _huuli := Vector3.ZERO  # huulten väli, pään luun avaruudessa
var _paa0 := Vector3.ZERO  # huulten paikka alkuasennossa (hahmon avaruus): kameran ja lampun tähtäys
var _nokare: Node3D  # rasva sormenpäässä
var _naamassa: Array = []  # rasva kasvoissa
var _roiske: CPUParticles3D
var _vanhat: Array = []
var _kirkkaus := 1.0
static var _maiskaus: AudioStreamWAV


func setup(hall: Node3D) -> void:
	_hall = hall
	cam = Camera3D.new()
	cam.fov = FOV
	cam.near = 0.05
	cam.cull_mask = hall.cam.cull_mask
	cam.environment = hall.cam.environment
	add_child(cam)
	_valo = SpotLight3D.new()
	_valo.light_color = Color(1.0, 0.9, 0.72)
	_valo.spot_range = 4.5
	_valo.spot_angle = 17.0
	_valo.spot_angle_attenuation = 0.55
	_valo.spot_attenuation = 0.7
	_valo.shadow_enabled = true
	_valo.shadow_bias = 0.02
	_valo.shadow_blur = 1.6
	_valo.light_energy = 0.0
	add_child(_valo)
	_reuna = OmniLight3D.new()
	_reuna.light_color = Color(0.45, 0.6, 1.0)
	_reuna.omni_range = 1.4
	_reuna.light_energy = 0.0
	add_child(_reuna)
	_taytto = OmniLight3D.new()  # seinästä ja käsistä heijastuva valo: silmäkuopat eivät jää mustiksi
	_taytto.light_color = Color(1.0, 0.82, 0.62)
	_taytto.omni_range = 1.6
	_taytto.light_energy = 0.0
	add_child(_taytto)
	_katse = Node3D.new()
	add_child(_katse)
	_roiske = CPUParticles3D.new()
	_roiske.emitting = false
	_roiske.one_shot = true
	_roiske.amount = 9
	_roiske.lifetime = 0.7
	_roiske.explosiveness = 1.0
	_roiske.spread = 55.0
	_roiske.initial_velocity_min = 0.5
	_roiske.initial_velocity_max = 1.1
	_roiske.gravity = Vector3(0, -5.0, 0)
	_roiske.scale_amount_min = 0.5
	_roiske.scale_amount_max = 1.2
	var pm := SphereMesh.new()
	pm.radius = 0.0035
	pm.height = 0.007
	pm.radial_segments = 8
	pm.rings = 4
	_roiske.mesh = pm
	add_child(_roiske)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_kirkkaus = 0.72  # selainversiossa sama lamppu palaisi puhki
	_hall._set_layers(self, true)


## c = konttaaja, tunnus = pelaajan id ("me" = pelaaja itse), kerma = kermavaahto margariinin tilalla, toisen_sormi = oikea arvaus.
func aloita(c: Node3D, tunnus: String, kerma: bool, toisen_sormi: bool) -> void:
	t = 0.0
	toisen = toisen_sormi
	T = TOISEN if toisen else OMA
	paalla = true
	_c = c
	_ch = c.ch
	_kerma = kerma
	_reaktio = REAKTIOT.get(tunnus, [IRVISTYS, 0.8, -0.04])
	for k: Node3D in _hall.crawlers:
		k.visible = k == c
		k.set_butter(false)
	c.disguise(false)
	c.position = PAIKKA
	c.rotation = Vector3(0, PI, 0)  # kasvot kameraan (+Z)
	c.set_stance("polvi")
	var ilm: Node = _ch.get("ilmeet")
	if ilm != null:
		ilm.aseta("neutraali", 1.0, true)
		ilm.katso(_katse)
	_ch.refresh_pose()
	_mittaa()
	if not toisen:
		_sormi()
	_rasva()
	_rajaa()
	_asento(0.0)
	_ch.refresh_pose()
	cam.current = true


func lopeta() -> void:
	if not paalla:
		return
	paalla = false
	_valo.light_energy = 0.0
	_reuna.light_energy = 0.0
	_taytto.light_energy = 0.0
	_roiske.emitting = false
	for n: Node in _vanhat:
		if is_instance_valid(n):
			n.queue_free()
	_vanhat.clear()
	_naamassa.clear()
	_nokare = null
	if is_instance_valid(_c):
		var ilm: Node = _ch.get("ilmeet")
		if ilm != null:
			ilm.aseta("neutraali", 1.0, true)
			ilm.katso(null)
		_ch.clear_grip("_r")
		_c.disguise(true)
		_c.set_stance("crawl")
	for k: Node3D in _hall.crawlers:
		k.visible = true
	_hall.set_fps(_hall.fps)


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
	if ennen < T.suussa + 0.15 and t >= T.suussa + 0.15:  # käsi peittää suun: rasva siirtyy sormesta naamaan
		if _nokare != null:
			_nokare.visible = false
		for n: Node3D in _naamassa:
			n.visible = true
	if not toisen and ennen < T.pois and t >= T.pois:
		_roiske.position = to_local(_ch.to_global(_huuli_nyt() + Vector3(0, 0, -0.02)))
		_roiske.restart()
		_roiske.emitting = true


## Onko aika juuri ylittänyt vaiheen (äänet ja tekstit pelissä).
func ohitti(vaihe: String, delta: float) -> bool:
	return t >= float(T[vaihe]) and t - delta < float(T[vaihe])


## Suun paikka maailmassa (puhekupla ja äänitekstit).
func suu() -> Vector3:
	return _ch.to_global(_huuli_nyt())


## Maiskaus laskettuna: imaisu (kohina, jonka sävel nousee ja lepattaa) ja lopuksi huulten naksahdus.
static func maiskaus() -> AudioStreamWAV:
	if _maiskaus != null:
		return _maiskaus
	var taajuus := 32000
	var n := int(0.5 * taajuus)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var data := PackedByteArray()
	data.resize(n * 2)
	var ala := 0.0  # tilasuodatin: kaista kulkee 450 -> 2100 Hz
	var kaista := 0.0
	for i in n:
		var ti := float(i) / taajuus
		var kohina := rng.randf_range(-1.0, 1.0)
		var u := clampf(ti / 0.32, 0.0, 1.0)
		var k := 2.0 * sin(PI * lerpf(450.0, 2100.0, u * u) / taajuus)
		ala += k * kaista
		kaista += k * (kohina - ala - 0.16 * kaista)
		var voima := smoothstep(0.0, 0.05, ti) * (1.0 - smoothstep(0.29, 0.33, ti)) * (0.65 + 0.35 * sin(TAU * 27.0 * ti))
		var ulos := kaista * voima * 0.5
		if ti > 0.34:  # huulet irti
			var q := ti - 0.34
			ulos += exp(-q * 75.0) * (0.55 * sin(TAU * (1250.0 - 3500.0 * q) * q) + 0.35 * kohina) * smoothstep(0.0, 0.0015, q)
		data.encode_s16(i * 2, int(clampf(ulos, -0.95, 0.95) * 32767.0))
	_maiskaus = AudioStreamWAV.new()
	_maiskaus.format = AudioStreamWAV.FORMAT_16_BITS
	_maiskaus.mix_rate = taajuus
	_maiskaus.data = data
	return _maiskaus


# --- Mitat -------------------------------------------------------------------------------------------------------------------

func _paa_tf() -> Transform3D:
	return (_ch.model.transform * _ch.skeleton.transform) * _ch.skeleton.get_bone_global_pose(_ch.skeleton.find_bone("Head"))


func _huuli_nyt() -> Vector3:
	return _paa_tf() * _huuli


## Sormi suussa: suunta, kynnen puoli ja kyynärpään vihje huulista (rasvanappi_maisto.tscn --osa=hae: ei nivelkorjauksia).
var suuasento := [Vector3(-0.088, -0.479, 0.873), Vector3(-0.432, 0.808, 0.400), Vector3(0.42, -0.62, -0.12)]
var _kasvot := PackedVector3Array()  # pään iho hahmon avaruudessa alkuasennossa
var _nena := Vector3.ZERO  # nenänpää alkuasennossa


## Huulet, nenänpää ja leuka paistetusta verkosta: hampaiden keskikohta antaa korkeuden, iho syvyyden.
func _mittaa() -> void:
	var inv := _paa_tf().affine_inverse()
	var paa: Vector3 = _ch.bone_position("Head")
	var suu := paa + Vector3(0, 0.02, -0.1)
	_kasvot = Pose.limb_points(_ch, _ch, ["Head"], 1)
	var hampaat: MeshInstance3D = _ch.ilmeet.get("_suu") if _ch.get("ilmeet") != null else null
	if hampaat != null:
		suu = _paa_tf() * (hampaat.transform * hampaat.mesh.get_aabb().get_center())
	suu.x = paa.x
	_nena = suu + Vector3(0, 0.035, -0.025)
	var eniten := INF
	for p in _kasvot:
		if absf(p.x - paa.x) < 0.012 and p.y > suu.y + 0.012 and p.y < suu.y + 0.075 and p.z < eniten:
			eniten = p.z
			_nena = p
	suu.z = pinta(suu.x, suu.y)
	_huuli = inv * suu
	_paa0 = suu


## Ihon syvyys (z) kasvojen etupuolella kohdassa x, y: lähimpien etummaisten pisteiden painotettu keskiarvo.
func pinta(x: float, y: float) -> float:
	var etu := INF
	for p in _kasvot:
		if absf(p.x - x) < 0.007 and absf(p.y - y) < 0.007:
			etu = minf(etu, p.z)
	if etu == INF:
		return _ch.bone_position("Head").z - 0.1
	var s := 0.0
	var w := 0.0
	for p in _kasvot:
		var d := Vector2(p.x - x, p.y - y).length()
		if d < 0.009 and p.z < etu + 0.012:
			var k := 1.0 / (d * d + 1e-6)
			s += p.z * k
			w += k
	return s / w if w > 0.0 else etu


## Osoittava etusormi: kehyksen -Z on sormen suunta, +Y kynnen puoli ja origo sormenpään keskellä.
func _sormi() -> void:
	_ote = Ote.pinch(_ch, "_r", 0.012, {"etu": [0.24, 0.2, 0.08], "muut": NYRKKI})
	var s: float = _ote.scale
	var z := -(_ote.suunta as Vector3)
	var y := -(_ote.pehmea as Vector3)
	var paa: Vector3 = (_ote.karki as Vector3) - (_ote.suunta as Vector3) * SORMENPAA / s
	_kasi = Transform3D(Basis(y.cross(z).normalized() / s, y / s, z / s), paa).affine_inverse()
	_ch.set_grip("_r", Ote.osittain(_ch, _ote.rots, 1.0, 0.55))


## Kamera ja lamput laskettuna: kuvan alareuna solisluissa, päälaen yllä vähän ilmaa.
func _rajaa() -> void:
	var olka: float = minf(_ch.bone_position("upperarm_r").y, _ch.bone_position("upperarm_l").y)
	var ala := olka - 0.005
	var yla := _paa0.y + 0.275  # kerronta mahtuu pään yläpuolelle
	var korkeus := yla - ala
	var d := korkeus * 0.5 / tan(deg_to_rad(FOV) * 0.5)
	var kohde := Vector3(_paa0.x, (yla + ala) * 0.5, _paa0.z + 0.06)
	var silma := kohde + Vector3(-0.14, 0.0, -d).normalized() * d
	cam.global_transform = Transform3D(Basis.looking_at(_ch.to_global(kohde) - _ch.to_global(silma), Vector3.UP), _ch.to_global(silma))
	_reuna.global_position = _ch.to_global(_paa0 + Vector3(-0.45, 0.12, 0.42))
	_taytto.global_position = _ch.to_global(_paa0 + Vector3(-0.35, -0.25, -0.6))


# --- Liike -------------------------------------------------------------------------------------------------------------------

## Sormenpään kehys: sormi suuntaan d, kynsi suuntaan kynsi.
static func _kehys(p: Vector3, d: Vector3, kynsi: Vector3) -> Transform3D:
	var z := -d.normalized()
	var y := (kynsi - z * kynsi.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), p)


func _asento(_delta: float) -> void:
	var h := _huuli_nyt()
	if toisen:
		_paan_liike(h, h + Vector3(0.0, 0.05, -1.4), 0.0)
		return
	# Katselu: sormi pystyssä suun edessä sivulla. Suussa: sormi osoittaa huuliin, rystyset peittävät suun kameralta.
	var u := smoothstep(T.lahto, T.suussa, t) * (1.0 - smoothstep(T.pois, T.pois + 0.22, t))
	var alas := smoothstep(T.pois + 0.1, T.pois + 0.7, t)
	var varina := sin(t * 21.0) * 0.0016 * (1.0 - u)
	var katselu := _kehys(h + Vector3(0.085 + varina, -0.005 + sin(t * 2.2) * 0.003, -0.135), Vector3(-0.16, 0.97, 0.12), Vector3(0.1, 0.0, -1.0))
	var suussa := _kehys(h + Vector3(0.002, -0.002, -0.003), suuasento[0], suuasento[1])
	var lepo := _kehys(h + Vector3(0.115, -0.045, -0.13), Vector3(-0.05, 0.99, 0.1), Vector3(0.1, 0.0, -1.0))  # puhdas sormi jää pystyyn
	var a := katselu.interpolate_with(lepo, alas)
	var f := a.interpolate_with(suussa, u)
	var k := f * _kasi
	_ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k.origin, h + Vector3(0.42, -0.62, -0.12).lerp(suuasento[2], u))
	_ch.set_ik_orient("arm_r", k.basis.orthonormalized(), 1.0)
	var sormeen: bool = t > T.valo + 0.2 and t < T.pois + 0.1
	_paan_liike(h, f.origin if sormeen else h + Vector3(0.02, 0.05, -1.4), smoothstep(T.valo, T.epailys, t) * (1.0 - u))


## Pää: katse sormeen (alas 0..1), reaktiossa pudistus ja kallistus. kohde = katseen kohde hahmon avaruudessa.
func _paan_liike(h: Vector3, kohde: Vector3, alas: float) -> void:
	var r := smoothstep(T.reaktio + 0.25, T.reaktio + 0.6, t)
	var hidas := maxf(0.0, 1.0 - (t - T.reaktio - 0.4) / 1.5)
	var pudistus: float = sin((t - T.reaktio) * 17.0) * 0.16 * float(_reaktio[1]) * r * hidas
	var nyokkays := -0.10 * alas * (1.0 - r) + 0.07 * sin(clampf((t - T.pois) / 0.3, 0.0, 1.0) * PI) \
		+ float(_reaktio[2]) * r
	_ch.set_override("neck_01", Vector3.RIGHT, nyokkays * 0.5)
	_ch.set_override("Head", Vector3(1, 0, 0) if absf(pudistus) < 1e-4 else Vector3(nyokkays * 0.5, pudistus, 0).normalized(),
		nyokkays * 0.5 if absf(pudistus) < 1e-4 else Vector3(nyokkays * 0.5, pudistus, 0).length())
	if t >= T.reaktio + 0.5 and float(_reaktio[2]) > 0.1:
		kohde = h + Vector3(-0.5, 0.6, -1.2)  # miettii: katse yläviistoon
	_katse.global_position = _ch.to_global(kohde)


## Taskulamppu: naksahtaa päälle, räpsähtää kerran ja heiluu kädessä; lopussa sammuu.
func _valot() -> void:
	var e := 0.0
	if t > T.valo:
		e = 1.0 if t < T.valo + 0.07 or t > T.valo + 0.13 else 0.25
	e *= 1.0 - smoothstep(T.loppu - 0.12, T.loppu - 0.04, t)
	e *= _kirkkaus
	_valo.light_energy = 2.5 * e
	_reuna.light_energy = 0.4 * e
	_taytto.light_energy = 0.16 * e
	var tulo := maxf(0.0, 1.0 - (t - T.valo) / 0.35)  # keila hakee kasvot
	var heilu := Vector3(sin(t * 1.7) * 0.012 + 0.16 * tulo * tulo, sin(t * 2.3 + 1.0) * 0.010 - 0.1 * tulo * tulo, 0)
	var mista := _ch.to_global(_paa0 + Vector3(-0.42, 0.34, -1.45))
	var mihin := _ch.to_global(_paa0 + Vector3(0.0, 0.02, 0.0) + heilu)
	_valo.global_transform = Transform3D(Basis.looking_at(mihin - mista, Vector3.UP), mista)


func _ilme(ilm: Node, ennen: float) -> void:
	var yli := func(v: float) -> bool: return ennen < v and t >= v
	if toisen:
		if yli.call(T.suussa):  # valmiina, kun lamppu syttyy: silmät kiinni ja suu viivana
			ilm.aseta({"silma_v": 1.0, "silma_o": 1.0, "kulmat_alas": 0.8, "suu_tiukka": 0.8, "nena": 0.8}, 1.0, true)
		elif yli.call(T.reaktio):  # häikäistyy ja tajuaa
			ilm.aseta({"kulmat_ylos": 0.9, "silmat_auki": 1.0, "suu_tiukka": 0.6})
		elif yli.call(T.reaktio + 0.45):
			ilm.aseta(_reaktio[0])
		return
	if yli.call(T.valo + 0.02):  # häikäistyy
		ilm.aseta({"silmat_viiru": 1.0, "silma_v": 0.55, "silma_o": 0.65, "kulmat_alas": 0.7, "nena": 0.3})
	elif yli.call(T.epailys):
		ilm.aseta({"kulmat_alas": 0.6, "kulmat_ulko": 0.5, "silmat_viiru": 0.3, "suu_tiukka": 0.5, "suu_alas": 0.4, "nena": 0.3})
	elif yli.call(T.lahto):  # henkeä vetäen: nyt se on tehtävä
		ilm.aseta({"silma_v": 0.9, "silma_o": 0.9, "kulmat_sisa": 0.8, "suu_auki": 0.22, "nena": 0.3})
	elif yli.call(T.suussa + 0.05):
		ilm.aseta({"silma_v": 1.0, "silma_o": 1.0, "kulmat_alas": 0.6, "suu_tiukka": 0.5, "nena": 0.5})
	elif yli.call(T.pois):  # hetken hiljaisuus: silmät selällään
		ilm.aseta({"kulmat_ylos": 0.9, "silmat_auki": 1.0, "suu_tiukka": 0.6})
	elif yli.call(T.reaktio + 0.35):
		ilm.aseta(_reaktio[0])


# --- Rasva -------------------------------------------------------------------------------------------------------------------

func _aine() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if _kerma:
		m.albedo_color = Color(0.99, 0.96, 0.88)
		m.roughness = 0.62
	else:
		m.albedo_color = Color(0.95, 0.82, 0.42)
		m.roughness = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _kiinni(luu: String, mesh: Mesh, tf: Transform3D) -> Node3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = luu
	_ch.skeleton.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _aine()
	mi.transform = tf
	ba.add_child(mi)
	_hall._set_layers(ba, true)
	_vanhat.append(ba)
	return mi


func _rasva() -> void:
	if not toisen:  # sormenpäässä nokare kynnen kärjen päällä (kehyksessä sormen suunta -Z)
		var pysty := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  # nokareen +Y sormen suuntaan
		var mitta := Vector2(0.0135, 0.027) if _kerma else Vector2(0.0125, 0.017)
		_nokare = _kiinni("hand_r", tottero(mitta.x, mitta.y, _kerma), _kasi.affine_inverse() * Transform3D(pysty, Vector3(0, 0, -0.001)))
	# Kasvoissa: paikat ihosta alkuasennossa, kiinni pään luussa.
	var inv := _paa_tf().affine_inverse()
	if _kerma:
		var ulos := Basis(Vector3(1, 0, 0), Vector3(0, 0.34, -0.94), Vector3(0, 0.94, 0.34).normalized()).orthonormalized()
		_naamassa.append(_kiinni("Head", tottero(0.0125, 0.021, true), inv * Transform3D(ulos, _nena + Vector3(0, 0.001, 0.0035))))
		for puoli: float in [1.0, -1.0]:
			_naamassa.append(_kiinni("Head", _viiksi(puoli), inv))
	else:
		var x := _paa0.x + 0.027
		var y := _paa0.y - 0.004
		var kohta := Vector3(x, y, pinta(x, y))
		var n := Vector3((pinta(x + 0.006, y) - pinta(x - 0.006, y)) / 0.012, (pinta(x, y + 0.006) - pinta(x, y - 0.006)) / 0.012, -1.0).normalized()
		var b := Basis(Quaternion(Vector3.UP, n))
		_naamassa.append(_kiinni("Head", tottero(0.0075, 0.0075, false), inv * Transform3D(b, kohta - n * 0.001)))
	for n: Node3D in _naamassa:
		n.visible = false
	_roiske.material_override = _aine()
	_roiske.direction = Vector3(0.3, 0.6, 1.0)


## Pursotettu nokare: pyöreä tyvi, joka suippenee ylös kippuraksi. Kermalla kahdeksan kierteistä harjannetta (tähtityllä), margariinilla
## epätasainen lusikallinen.
static func tottero(sade: float, korkeus: float, kerma: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	var m := 48
	for i in n + 1:
		var u := float(i) / n
		var tyvi := sqrt(maxf(0.0, 1.0 - pow(1.0 - minf(u / 0.22, 1.0), 2.0))) * 0.35 + 0.65
		var r := sade * tyvi * (pow(1.0 - maxf(0.0, u - 0.22) / 0.78, 0.8) if kerma else sqrt(1.0 - pow(maxf(0.0, u - 0.1) / 0.9, 2.2)))
		if i == n:
			r = 0.0
		var kippura := Vector3(0.5, 0, 0.2) * sade * pow(u, 3.0) * (1.0 if kerma else 0.7)
		for j in m:
			var a := TAU * j / m
			var har := 1.0 + (0.17 * cos(8.0 * a + u * 5.0) if kerma else 0.09 * sin(3.0 * a + 1.0 + u * 2.0) + 0.05 * sin(5.0 * a + u * 7.0))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a), 0, sin(a)) * r * har + Vector3(0, korkeus * u, 0) + kippura)
	_sivut(st, n, m)
	st.generate_normals()
	return st.commit()


static func _sivut(st: SurfaceTool, n: int, m: int) -> void:
	for i in n:
		for j in m:
			var a := i * m + j
			var b := i * m + (j + 1) % m
			for ix in [a, a + m, b, b, a + m, b + m]:
				st.add_index(ix)


## Kermaviiksen puolikas ylähuulen päälle ihoa pitkin: paksu keskeltä, kärki kihartuu ylös irti poskesta.
func _viiksi(puoli: float) -> ArrayMesh:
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
		var r := 0.0082 * pow(maxf(0.0, 1.0 - u), 0.55) * (0.75 + 0.25 * smoothstep(0.0, 0.12, u))
		for j in m:
			var a := TAU * j / m
			var har := 1.0 + 0.16 * cos(6.0 * a + u * 14.0 * puoli)
			st.set_smooth_group(0)
			st.add_vertex(pts[i] + (ulos * cos(a) + yla * sin(a)) * r * har)
	_sivut(st, n, m)
	st.generate_normals()
	return st.commit()
