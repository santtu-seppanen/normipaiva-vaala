extends RefCounted
## Naisen olohuone Vaalassa (rasvanappi_hall.gd _build_living): rasvanapin, lettukisan, räsytupin ja karaokeillan huone.
## Vanha punamullattu puutalo, sisältä remontoitu 80–90-luvun vaihteessa: pikkukukkainen raitatapetti ja boordi katonrajassa,
## lakattu lautalattia, valkoiset listat, peiliovi ja ikkunanpuitteet, hunajanvärinen mänty, itämainen matto, pitsiliinat,
## kuvaputkitelevisio ja jukkapalmu. Esikuvat: Wikimedia Commons "Christmas home decor 1993 (JOKASEK5D08B-2 ja -3)" (Seppo
## Konstig, JOKA, CC BY 4.0: kangassohva kukkatyynyin, itämainen matto lautaparketilla, kukkaverhot ja patteri ikkunan alla)
## ja Ylen juttu 80- ja 90-luvun sisustuksesta (yle.fi/a/20-92687). Sama tyyli keittiössä ja eteisessä (kolmio_kohtaus.gd).
##
## Kehys on hallin: x 0..room.x, z 0..room.y (z = 0 takaseinä, kamera katsoo +z:sta), lattia y = 0. Kalusteet rakennetaan
## pelin esteiden (rasvanappi_game.gd OBST) suorakaiteisiin: pohja ei saa kasvaa, koska konttaajat törmäävät suorakaiteisiin.
## Poikkeus: seinän ja suorakaiteen väliin jäävä 0,2 m:n rako on pelissä saavuttamaton (seinä pysäyttää konttaajan keskipisteen
## r + 0,15 m:n päähän), joten seinää vasten olevat kalusteet (TV-taso, kirjahylly, sohva, takka) ulottuvat seinään asti.
## Huone pimennetään pelissä: ei hehkuvia materiaaleja (lamput ovat kangasta ja messinkiä); ainoa varjostamaton pinta on
## ikkunan yötaivas. Ei törmäyskappaleita (pelit laskevat törmäykset itse).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Muoto := preload("res://scripts/muoto.gd")
const MATTO := preload("res://shaders/matto.gdshader")

const VALKO := Color(0.93, 0.92, 0.88)  # maalatut listat, ovi, ikkunalauta
const MANTY := Color(0.6, 0.44, 0.27)  # hunajamänty: TV-taso, kirjahylly, pöytä ja tuolit
const PAHKINA := Color(0.27, 0.13, 0.08)  # piano
const MESSINKI := Color(0.78, 0.6, 0.28)
const ST := 0.16  # seinän paksuus (sama kuin makasiinin takahuoneessa)
const ETU_H := 0.45  # matala etuseinä: kamera näkee yli
const OVI := Vector2(1.0, 2.1)  # eteisen oviaukko vasemmalla seinällä
const OVI_RAKO := 0.35  # ovi raollaan eteiseen päin (rad)
const IKKUNA_X := 7.9
const IKKUNA_Y := 0.875  # aukon alareuna
const IKKUNA := Vector2(1.7, 1.25)
const MATTO_KESKI := Vector3(6.0, 0.0, 3.6)
const MATTO_PUOLI := Vector2(2.7, 1.7)
const MATTO_H := 0.016  # yläpinta: lettukisan nainen seisoo matolla korkeudella 0,017 (lettu_game.gd)
const KIRJAT := [Color(0.45, 0.12, 0.12), Color(0.14, 0.2, 0.36), Color(0.15, 0.3, 0.2), Color(0.36, 0.24, 0.14), Color(0.78, 0.72, 0.58),
	Color(0.62, 0.5, 0.22), Color(0.12, 0.12, 0.13), Color(0.55, 0.3, 0.2), Color(0.3, 0.36, 0.42), Color(0.84, 0.82, 0.76)]


## Rakentaa huoneen solmun juuri alle. obst = pelin esteet (Rect2, m), style = {floor, wall, sofa, rug} (kolmiomittaus.gd).
static func rakenna(juuri: Node3D, obst: Array, style: Dictionary, room: Vector2, door_y: float, wall_h: float) -> Node3D:
	var h := Node3D.new()
	h.name = "Olohuone"
	juuri.add_child(h)
	var lattia_v: Color = style.get("floor", Color(0.62, 0.46, 0.3))
	var seina_v: Color = style.get("wall", Color(0.8, 0.72, 0.6))
	var sohva_v: Color = style.get("sofa", Color(0.36, 0.42, 0.3))
	var matto_v: Color = style.get("rug", Color(0.6, 0.22, 0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lattia_m := K.lattia(6, lattia_v.darkened(0.12), lattia_v.lightened(0.15), 0.14)
	var verho_m := K.kangas(sohva_v.lightened(0.6), 4, Color(0.88, 0.66, 0.63), Color(0.76, 0.44, 0.46), 0.08)
	_kuori(h, room, door_y, wall_h, lattia_m, seina_v)
	_ovi(h, door_y, lattia_m)
	_ikkuna(h, verho_m)
	_matto(h, matto_v)
	_tv_taso(h, obst[0], rng)
	_piano(h, obst[1])
	_kirjahylly(h, obst[2], rng)
	_takka(h, obst[3])
	_ruokailu(h, obst[4])
	_sohva(h, obst[5], sohva_v, verho_m)
	_arkku(h, obst[6], matto_v)
	_jalkalamppu(h, _keski(obst[7]))
	# Jukkapalmu: ruukun aluslautanen (0,2 m) mahtuu esteen 0,3 m:n ruutuun, ja latvat ovat kontaajan yläpuolella (alimmat
	# lehdet noin 0,8 m). Lehdet ovat pehmeitä (taipuvat, jos joku hipaisee): ne saavat ulottua esteen yli.
	var jukka := S.lattiakasvi(1, 1.8, 3, Color(0.72, 0.42, 0.28))
	jukka.scale = Vector3.ONE * 0.75
	(jukka.get_node("Lehdet") as Node).set_meta("pehmea", true)
	S.aseta(h, jukka, _keski(obst[8]))
	_rahi(h, _keski(obst[9]), matto_v)
	_seinat(h, room, door_y)
	S.yhdista(h)
	return h


static func _keski(r: Rect2) -> Vector3:
	return Vector3(r.get_center().x, 0.0, r.get_center().y)


## Varjostinpinta (tapetti, lattia) nurkasta a nurkkaan b: kuvio jatkuu palasta toiseen (S.pinta).
static func _pala(p: Node3D, a: Vector3, b: Vector3, mat: ShaderMaterial) -> MeshInstance3D:
	return S.pinta(p, (b - a).abs(), (a + b) / 2.0, mat)


static func _laat(p: Node3D, a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	return S.laatikko(p, (b - a).abs(), (a + b) / 2.0, mat)


## Nauha seinän pinnassa viivalla a -> b (sisäpinta), korkeus y0..y1, syv = ulkonema huoneeseen (suunta sis).
static func _nauha(p: Node3D, a: Vector3, b: Vector3, sis: Vector3, y0: float, y1: float, syv: float, mat: Material) -> void:
	var lo := Vector3(minf(a.x, b.x), y0, minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), y1, maxf(a.z, b.z))
	var e0 := sis * syv
	var e1 := -sis * 0.01
	lo += Vector3(minf(e0.x, e1.x), 0, minf(e0.z, e1.z))
	hi += Vector3(maxf(e0.x, e1.x), 0, maxf(e0.z, e1.z))
	if mat is ShaderMaterial:
		_pala(p, lo, hi, mat as ShaderMaterial)
	else:
		_laat(p, lo, hi, mat)


# --- Kuori ----------------------------------------------------------------------------------------------------------

## Lattia, seinät (taka- ja sivuseinät korkeina, edessä matala), boordi, jalka- ja kattolistat. Tapetin leikkauspinta (seinän
## yläreuna yläkameralle) on tumma kuten muissa sisätiloissa.
static func _kuori(h: Node3D, room: Vector2, door_y: float, wh: float, lattia_m: ShaderMaterial, sv: Color) -> void:
	var tap := K.tapetti(sv.lightened(0.22), sv.lightened(0.8), sv.darkened(0.12).lerp(Color(0.4, 0.52, 0.4), 0.5), 1, 0.2, 0.05)
	_pala(h, Vector3(-0.2, -0.1, -0.2), Vector3(room.x + 0.2, 0.0, room.y + 0.2), lattia_m)
	var ix0 := IKKUNA_X - IKKUNA.x / 2.0
	var ix1 := IKKUNA_X + IKKUNA.x / 2.0
	var iy1 := IKKUNA_Y + IKKUNA.y
	_pala(h, Vector3(-ST, 0, -ST), Vector3(ix0, wh, 0), tap)
	_pala(h, Vector3(ix1, 0, -ST), Vector3(room.x + ST, wh, 0), tap)
	_pala(h, Vector3(ix0, 0, -ST), Vector3(ix1, IKKUNA_Y, 0), tap)
	_pala(h, Vector3(ix0, iy1, -ST), Vector3(ix1, wh, 0), tap)
	_pala(h, Vector3(room.x, 0, 0), Vector3(room.x + ST, wh, room.y), tap)
	_pala(h, Vector3(-ST, 0, room.y), Vector3(room.x + ST, ETU_H, room.y + ST), tap)
	var d0 := door_y - OVI.x / 2.0
	var d1 := door_y + OVI.x / 2.0
	_pala(h, Vector3(-ST, 0, 0), Vector3(0, wh, d0), tap)
	_pala(h, Vector3(-ST, 0, d1), Vector3(0, wh, room.y), tap)
	_pala(h, Vector3(-ST, OVI.y, d0), Vector3(0, wh, d1), tap)
	# Boordi: yksi kukkarivi (kuvion koko 0,16 m, rivin alareuna sen monikerta), roosat reunaraidat ja valkoinen kattolista.
	var boordi := K.tapetti(sv.darkened(0.25), Color(0.86, 0.6, 0.58), Color(0.5, 0.62, 0.48), 1, 0.16, 0.0)
	var raita := B.mat(Color(0.78, 0.5, 0.5))
	var lista := K.emali(VALKO)
	var b0 := floorf((wh - 0.195) / 0.16) * 0.16
	var vt := Vector3(0, 0, 0)
	var ot := Vector3(room.x, 0, 0)
	var oe := Vector3(room.x, 0, room.y)
	var ve := Vector3(0, 0, room.y)
	for s: Array in [[vt, ot, Vector3(0, 0, 1)], [ot, oe, Vector3(-1, 0, 0)], [vt, ve, Vector3(1, 0, 0)]]:
		_nauha(h, s[0], s[1], s[2], b0 + 0.003, b0 + 0.153, 0.008, boordi)
		_nauha(h, s[0], s[1], s[2], b0 - 0.009, b0 + 0.003, 0.014, raita)
		_nauha(h, s[0], s[1], s[2], b0 + 0.153, b0 + 0.165, 0.014, raita)
		_nauha(h, s[0], s[1], s[2], b0 + 0.165, wh, 0.03, lista)
	_nauha(h, vt, ot, Vector3(0, 0, 1), 0.0, 0.09, 0.016, lista)
	_nauha(h, ot, oe, Vector3(-1, 0, 0), 0.0, 0.09, 0.016, lista)
	_nauha(h, ve, oe, Vector3(0, 0, -1), 0.0, 0.09, 0.016, lista)
	_nauha(h, vt, Vector3(0, 0, d0 - 0.08), Vector3(1, 0, 0), 0.0, 0.09, 0.016, lista)
	_nauha(h, Vector3(0, 0, d1 + 0.08), ve, Vector3(1, 0, 0), 0.0, 0.09, 0.016, lista)
	# Matalan etuseinän kansilauta
	_laat(h, Vector3(-ST - 0.02, ETU_H, room.y - 0.02), Vector3(room.x + ST + 0.02, ETU_H + 0.025, room.y + ST + 0.02), lista)


## Eteisen ovi vasemmalla seinällä: karmit ja vuorilaudat kuten S.ovi (laji 1, peiliovi), mutta lehti on omalla saranallaan
## raollaan eteiseen päin (valo tulee raosta, rasvanappi_hall.gd crack). Oven kehys: +Z huoneeseen (hallin +X), +X takaseinää
## kohti (hallin -Z); sarana on etuseinän puoleisessa karmissa (-X).
static func _ovi(h: Node3D, door_y: float, lattia_m: ShaderMaterial) -> void:
	var n := Node3D.new()
	n.name = "Ovi"
	S.aseta(h, n, Vector3(0, 0, door_y), Vector3(1, 0, 0))
	var w := OVI.x
	var oh := OVI.y
	var km := K.emali(VALKO)
	# Karmi seinän paksuudelta ja vuorilauta sen päällä aukon reunaan asti: ei sentin porrasta, joka näkyisi katkoviivana.
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.05, oh, ST + 0.01), Vector3(sx * (w / 2.0 - 0.025), oh / 2.0, -(ST + 0.01) / 2.0), km)
		S.laatikko(n, Vector3(0.125, oh + 0.08, 0.02), Vector3(sx * (w / 2.0 + 0.0125), (oh + 0.08) / 2.0, 0.01), km)
	S.laatikko(n, Vector3(w, 0.05, ST + 0.01), Vector3(0, oh - 0.025, -(ST + 0.01) / 2.0), km)
	S.laatikko(n, Vector3(w + 0.15, 0.13, 0.02), Vector3(0, oh + 0.015, 0.01), km)
	S.puu(n, Vector3(w, 0.022, ST + 0.02), Vector3(0, 0.011, -ST / 2.0), Color(0.42, 0.28, 0.16))
	var lw := w - 0.11
	var lh := oh - 0.08
	var lehti := Node3D.new()
	lehti.name = "Lehti"
	lehti.position = Vector3(-lw / 2.0, 0, -0.07)
	lehti.rotation.y = OVI_RAKO  # vapaa reuna kääntyy -Z:aan = eteiseen
	n.add_child(lehti)
	var lm := K.emali(VALKO.darkened(0.03))
	S.laatikko(lehti, Vector3(lw, lh, 0.04), Vector3(lw / 2.0, lh / 2.0 + 0.025, 0.02), lm)
	for yy: Array in [[0.48, 0.62], [1.38, 0.86]]:  # peilit: upotus ja kohopeili
		S.laatikko(lehti, Vector3(lw - 0.24, yy[1], 0.006), Vector3(lw / 2.0, yy[0], 0.042), K.emali(VALKO.darkened(0.14)))
		S.laatikko(lehti, Vector3(lw - 0.31, yy[1] - 0.07, 0.014), Vector3(lw / 2.0, yy[0], 0.045), lm)
	S.laatikko(lehti, Vector3(0.035, 0.16, 0.006), Vector3(lw - 0.075, 1.02, 0.043), K.kromi())
	K.putkiketju(lehti, [Vector3(lw - 0.075, 1.05, 0.04), Vector3(lw - 0.075, 1.05, 0.085), Vector3(lw - 0.195, 1.05, 0.087)], 0.009, K.kromi())
	for yy: float in [0.25, oh - 0.3]:
		S.osa(lehti, B.cyl(0.009, 0.009, 0.1, 8), Vector3(-0.004, yy, 0.0), K.kromi())
	# Eteisen lattiaa kynnyksen takana: ovenraon valo osuu siihen.
	_pala(h, Vector3(-1.0, -0.1, door_y - 0.75), Vector3(-0.2, 0.0, door_y + 0.75), lattia_m)


## Ikkuna takaseinällä: S.ikkuna (karmi, puitteet, lasi, ikkunalauta, yömaisema), lyhyet sivuverhot, kappa valkoisen
## verholaudan alla, patteri ja ikkunalaudan kukat.
static func _ikkuna(h: Node3D, verho_m: Material) -> void:
	var paikka := Vector3(IKKUNA_X, IKKUNA_Y, 0)
	var ik := S.ikkuna(IKKUNA.x, IKKUNA.y, 2, 1, Color(0.95, 0.94, 0.9), {"lauta_c": VALKO})
	S.aseta(h, ik, paikka)
	# Yö: maisema on varjostamaton, joten se näkyy himmeänä myös valot sammutettuina (ikkuna erottuu pimeässä huoneessa).
	var tv: Array = ik.get_meta("taivas")
	(tv[0] as StandardMaterial3D).albedo_color = Color(0.07, 0.1, 0.22)
	(tv[1] as StandardMaterial3D).albedo_color = Color(0.02, 0.035, 0.045)
	(tv[3] as StandardMaterial3D).albedo_color = Color(0.045, 0.07, 0.12)
	S.aseta(h, S.verhot(IKKUNA.x, IKKUNA.y, verho_m, 0.14, 0.42, VALKO), paikka)
	var yla := IKKUNA_Y + IKKUNA.y + 0.14
	var kappa := MeshInstance3D.new()
	kappa.name = "Kappa"
	kappa.mesh = S._laskokset(IKKUNA.x + 0.66, 0.28)
	kappa.material_override = verho_m
	kappa.position = Vector3(IKKUNA_X, yla, 0.165)
	h.add_child(kappa)
	_laat(h, Vector3(IKKUNA_X - IKKUNA.x / 2.0 - 0.37, yla, 0.0), Vector3(IKKUNA_X + IKKUNA.x / 2.0 + 0.37, yla + 0.025, 0.2), K.emali(VALKO))
	S.aseta(h, K.patteri(1.5), Vector3(IKKUNA_X, 0, 0))
	S.aseta(h, K.kasvi(true), paikka + Vector3(-0.42, 0, 0.075))
	S.aseta(h, K.kasvi(false), paikka + Vector3(0.38, 0, 0.07))


## Itämainen matto huoneen keskellä (shaders/matto.gdshader omin värein) ja hapsut päädyissä. Nukka on pehmeää (meta
## "pehmea": jalkapohja ja tuolinjalka painuvat siihen, läpimenotarkistus).
static func _matto(h: Node3D, rug: Color) -> void:
	var n := Node3D.new()
	n.name = "Matto"
	n.position = MATTO_KESKI
	h.add_child(n)
	var m := ShaderMaterial.new()
	m.shader = MATTO
	m.set_shader_parameter("puoli", MATTO_PUOLI)
	m.set_shader_parameter("pohja", rug)
	m.set_shader_parameter("reuna", rug.darkened(0.6))
	m.set_shader_parameter("kuvio", Color(0.8, 0.7, 0.5))
	m.set_shader_parameter("kuvio2", Color(0.5, 0.16, 0.18) if rug.b > rug.r else Color(0.16, 0.24, 0.36))
	var mi := S.laatikko(n, Vector3(MATTO_PUOLI.x * 2.0, MATTO_H, MATTO_PUOLI.y * 2.0), Vector3(0, MATTO_H / 2.0, 0), m)
	mi.set_meta("pehmea", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s: float in [-1.0, 1.0]:
		var hapsu := S.laatikko(n, Vector3(0.07, 0.006, MATTO_PUOLI.y * 1.98), Vector3(s * (MATTO_PUOLI.x + 0.035), 0.003, 0), K.pitsi(Color(0.82, 0.76, 0.62), 0.014))
		hapsu.set_meta("pehmea", true)
		hapsu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Kalusteet ------------------------------------------------------------------------------------------------------

## Kaapin ovi tai laatikon etulevy: levy, kohopeili ja messinkinuppi. Keskipiste c on levyn etupinnan takana (levy 14 mm).
static func _etulevy(p: Node3D, koko: Vector2, c: Vector3, puu: Color, nuppi := Vector2.ZERO) -> void:
	S.puu(p, Vector3(koko.x, koko.y, 0.014), c, puu)
	S.puu(p, Vector3(koko.x - 0.1, koko.y - 0.1, 0.008), c + Vector3(0, 0, 0.01), puu.lightened(0.05))
	S.osa(p, B.sphere(0.013, 10), c + Vector3(nuppi.x, nuppi.y, 0.026), K.rosteri(MESSINKI))


## TV-taso (este 0): matala hunajamäntysenkki seinää vasten: ovet, avohylly (viritin ja videonauhuri) ja laatikot. Päällä
## pitsiliina, kuvaputkitelevisio, kaiuttimet ja kolme taiteltua vaatepinoa (rasvanapin pelaajien vaatteet).
static func _tv_taso(h: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.name = "TvTaso"
	n.position = Vector3(r.position.x, 0, 0)  # paikallinen x 0..lev, z = hallin z
	h.add_child(n)
	var lev := r.size.x
	var zb := 0.03
	var zf := r.end.y - 0.05  # rungon etupinta: ovet ja nupit jäävät esteen etureunan sisään, kansi ulottuu reunaan
	var syv := zf - zb
	var zc := (zf + zb) / 2.0
	var yk := 0.5  # kannen alapinta
	S.puu(n, Vector3(lev - 0.08, 0.06, syv - 0.06), Vector3(lev / 2.0, 0.03, zc - 0.02), MANTY.darkened(0.35))
	S.puu(n, Vector3(lev, 0.025, syv), Vector3(lev / 2.0, 0.0725, zc), MANTY)
	S.puu(n, Vector3(lev, 0.03, r.end.y - zb), Vector3(lev / 2.0, yk + 0.015, (r.end.y + zb) / 2.0), MANTY.lightened(0.06))
	S.puu(n, Vector3(lev, yk - 0.085, 0.012), Vector3(lev / 2.0, (yk + 0.085) / 2.0, zb + 0.006), MANTY.darkened(0.3))
	for sx: float in [0.011, lev - 0.011]:
		S.puu(n, Vector3(0.022, yk - 0.085, syv), Vector3(sx, (yk + 0.085) / 2.0, zc), MANTY)
	var sw := lev / 4.0
	for k in range(1, 4):
		S.puu(n, Vector3(0.02, yk - 0.085, syv - 0.02), Vector3(sw * k, (yk + 0.085) / 2.0, zc), MANTY.darkened(0.1))
	var oy := (yk + 0.085) / 2.0
	var okork := yk - 0.085 - 0.012
	for k: int in [0, 3]:  # ovet pareittain
		for sx: float in [-1.0, 1.0]:
			_etulevy(n, Vector2(sw / 2.0 - 0.012, okork), Vector3(sw * (k + 0.5) + sx * sw / 4.0, oy, zf + 0.007), MANTY, Vector2(-sx * (sw / 4.0 - 0.045), 0.08))
	for j in 3:  # laatikot
		_etulevy(n, Vector2(sw - 0.02, okork / 3.0 - 0.008), Vector3(sw * 2.5, 0.085 + 0.006 + okork * (j + 0.5) / 3.0, zf + 0.007), MANTY)
	# Avohylly: välihylly, viritinvahvistin alla, videonauhuri ja kasetit yllä
	var ax := sw * 1.5
	S.puu(n, Vector3(sw - 0.02, 0.018, syv - 0.03), Vector3(ax, 0.29, zc), MANTY)
	var musta := K.emali(Color(0.08, 0.08, 0.09))
	var e := S.Era.new()
	S.laatikko(n, Vector3(0.43, 0.11, 0.3), Vector3(ax, 0.085 + 0.055, zf - 0.19), musta)
	S.laatikko(n, Vector3(0.4, 0.085, 0.3), Vector3(ax - 0.12, 0.299 + 0.0425, zf - 0.19), K.emali(Color(0.2, 0.2, 0.22)))
	var ez := zf - 0.04  # laitteiden etupinta
	e.laatikko(Vector3(0.16, 0.03, 0.002), Vector3(ax - 0.1, 0.16, ez + 0.001), Color(0.1, 0.22, 0.2))  # virittimen asteikko
	for i in 4:
		e.lierio(0.014, 0.014, 0.012, Vector3(ax + 0.05 + i * 0.045, 0.125, ez + 0.006), Color(0.7, 0.7, 0.72), Vector3(90, 0, 0), 12)
	e.lierio(0.022, 0.022, 0.014, Vector3(ax - 0.17, 0.125, ez + 0.007), Color(0.7, 0.7, 0.72), Vector3(90, 0, 0), 16)
	e.laatikko(Vector3(0.2, 0.022, 0.002), Vector3(ax - 0.19, 0.355, ez + 0.001), Color(0.04, 0.04, 0.05))  # kasettiluukku
	e.laatikko(Vector3(0.07, 0.018, 0.002), Vector3(ax - 0.01, 0.33, ez + 0.001), Color(0.12, 0.4, 0.3))  # näyttö
	for i in 3:
		e.laatikko(Vector3(0.016, 0.008, 0.004), Vector3(ax - 0.27 + i * 0.03, 0.322, ez + 0.002), Color(0.5, 0.5, 0.52))
	for i in 4:  # videokasetit pinossa nauhurin vieressä
		var kx := ax + 0.25 + rng.randf_range(-0.008, 0.008)
		e.laatikko(Vector3(0.11, 0.026, 0.19), Vector3(kx, 0.299 + 0.013 + i * 0.027, zf - 0.14), Color(0.07, 0.07, 0.08))
		e.laatikko(Vector3(0.09, 0.016, 0.002), Vector3(kx, 0.299 + 0.013 + i * 0.027, zf - 0.044), Color(0.9, 0.88, 0.8))
	e.valmis(n, "Laitteet")
	# Päällä
	var py := yk + 0.03
	S.laatikko(n, Vector3(1.8, 0.006, 0.4), Vector3(0.95, py + 0.003, 0.4), K.pitsi(Color(0.97, 0.96, 0.9), 0.045))
	S.aseta(n, S.televisio(), Vector3(0.95, py, 0.6))
	S.laatikko(n, Vector3(0.3, 0.006, 0.1), Vector3(0.95, py + 0.535, 0.55), K.pitsi(Color(0.97, 0.96, 0.9), 0.03))
	S.aseta(n, K.kasvi(true), Vector3(1.0, py + 0.538, 0.545))
	for sx: float in [-1.0, 1.0]:
		var kai := _kaiutin()
		S.aseta(n, kai, Vector3(0.95 + sx * 0.66, py, 0.34), Vector3(-sx * 0.2, 0, 1))
	var pinot := [Color(0.25, 0.32, 0.55), Color(0.8, 0.45, 0.6), Color(0.85, 0.82, 0.7)]
	for i in pinot.size():
		var c: Color = pinot[i]
		for j in 3:
			var cj := c.darkened(j * 0.08)
			var osa := S.osa(n, S.pehmuste(Vector3(0.34 - j * 0.03, 0.05, 0.3 - j * 0.03), 0.022), Vector3(2.15 + i * 0.4 + rng.randf_range(-0.015, 0.015), py + 0.025 + j * 0.05, 0.4),
				K.kangas(cj, 0, cj.lightened(0.25), cj.darkened(0.3)), Vector3(0, rng.randf_range(-5.0, 5.0), 0))
			osa.set_meta("pehmea", true)


## Hyllykaiutin: pähkinäviilukotelo, musta etukangas ja merkkilevy (ei tekstiä). Juuri pohjan keskellä, etu +Z.
static func _kaiutin() -> Node3D:
	var n := Node3D.new()
	n.name = "Kaiutin"
	S.puu(n, Vector3(0.2, 0.36, 0.2), Vector3(0, 0.18, 0), Color(0.24, 0.14, 0.09))
	S.laatikko(n, Vector3(0.176, 0.336, 0.01), Vector3(0, 0.18, 0.104), K.kangas(Color(0.06, 0.06, 0.07), 0, Color(0.16, 0.16, 0.17), Color(0.02, 0.02, 0.02)))
	S.laatikko(n, Vector3(0.03, 0.009, 0.006), Vector3(0, 0.04, 0.111), K.rosteri())
	return n


## Piano (este 1): pystypiano kiiltävää pähkinää ja pianojakkara. Paikallinen kehys: x keskeltä, z = 0 esteen takareuna.
static func _piano(h: Node3D, r: Rect2) -> void:
	var n := Node3D.new()
	n.name = "Piano"
	n.position = Vector3(r.get_center().x, 0, r.position.y)
	h.add_child(n)
	var puu := func(koko: Vector3, pos: Vector3, c := PAHKINA, rot := Vector3.ZERO) -> MeshInstance3D:
		return S.puu(n, koko, pos, c, rot, 0.22)
	puu.call(Vector3(1.46, 0.07, 0.36), Vector3(0, 0.035, 0.19))
	puu.call(Vector3(1.38, 1.15, 0.02), Vector3(0, 0.645, 0.02), PAHKINA.darkened(0.2))
	for sx: float in [-1.0, 1.0]:
		puu.call(Vector3(0.045, 1.15, 0.37), Vector3(sx * 0.7075, 0.645, 0.195))
		puu.call(Vector3(0.07, 0.11, 0.3), Vector3(sx * 0.695, 0.735, 0.52))  # koskettimiston päätypalat
		puu.call(Vector3(0.055, 0.63, 0.055), Vector3(sx * 0.69, 0.315, 0.62))  # etujalat
		puu.call(Vector3(0.075, 0.05, 0.13), Vector3(sx * 0.69, 0.025, 0.6))
		S.laatikko(n, Vector3(0.03, 0.01, 0.09), Vector3(sx * 0.055, 0.035, 0.415), K.rosteri(MESSINKI))  # polkimet
	puu.call(Vector3(1.37, 0.56, 0.022), Vector3(0, 0.35, 0.355))
	puu.call(Vector3(1.1, 0.4, 0.008), Vector3(0, 0.35, 0.368), PAHKINA.lightened(0.05))
	puu.call(Vector3(1.46, 0.05, 0.31), Vector3(0, 0.655, 0.52))  # koskettimiston pohja
	puu.call(Vector3(1.32, 0.13, 0.018), Vector3(0, 0.765, 0.5), PAHKINA, Vector3(-8, 0, 0))  # etulauta koskettimien takana
	puu.call(Vector3(1.37, 0.37, 0.022), Vector3(0, 1.02, 0.355))
	puu.call(Vector3(1.1, 0.24, 0.008), Vector3(0, 1.03, 0.368), PAHKINA.lightened(0.05))
	puu.call(Vector3(1.5, 0.03, 0.4), Vector3(0, 1.235, 0.195))  # kansi
	puu.call(Vector3(0.62, 0.018, 0.05), Vector3(0, 0.9, 0.39))  # nuottitelineen lista
	# Koskettimet: 36 valkoista ja mustat ryhmissä 2 + 3
	var e := S.Era.new()
	var kw := 1.32 / 36.0
	for i in 36:
		var x := -0.66 + (i + 0.5) * kw
		e.laatikko(Vector3(kw - 0.003, 0.022, 0.145), Vector3(x, 0.691, 0.585), Color(0.95, 0.93, 0.86))
		if i < 35 and i % 7 in [0, 1, 3, 4, 5]:
			e.laatikko(Vector3(0.02, 0.016, 0.09), Vector3(x + kw / 2.0, 0.71, 0.558), Color(0.05, 0.05, 0.06))
	e.valmis(n, "Koskettimet")
	# Nuotit: kaksi sivua nojaa etulevyyn
	var nuotit := Node3D.new()
	nuotit.name = "Nuotit"
	nuotit.position = Vector3(0, 0.909, 0.405)
	nuotit.rotation_degrees.x = -6.0  # yläreuna nojaa etulevyyn
	n.add_child(nuotit)
	var ne := S.Era.new()
	for sx: float in [-1.0, 1.0]:
		ne.laatikko(Vector3(0.21, 0.28, 0.004), Vector3(sx * 0.107, 0.14, 0.0), Color(0.95, 0.94, 0.9))
		for rivi in 4:  # nuottiviivastot
			for v in 5:
				ne.laatikko(Vector3(0.17, 0.0012, 0.001), Vector3(sx * 0.107, 0.24 - rivi * 0.058 - v * 0.0055, 0.0025), Color(0.38, 0.38, 0.4))
	ne.valmis(nuotit, "Sivut")
	# Kannen päällä: pitsiliina, kynttilä, kehystetty kuva ja metronomi
	var ky := 1.25
	S.laatikko(n, Vector3(0.8, 0.006, 0.24), Vector3(0, ky + 0.003, 0.2), K.pitsi(Color(0.97, 0.96, 0.9), 0.04))
	_kynttila(n, Vector3(0.52, ky, 0.2))
	var kuva := Ravintola.taulu(3, Vector2(0.16, 0.12), MESSINKI.darkened(0.2))
	S.aseta(n, kuva, Vector3(-0.42, ky + 0.094, 0.17))
	kuva.rotation_degrees.x = -12.0
	S.osa(n, B.cyl(0.006, 0.042, 0.13, 4), Vector3(-0.08, ky + 0.071, 0.2), K.puu(Color(0.3, 0.17, 0.1), 1), Vector3(0, 45, 0))
	# Pianojakkara esteen etureunassa: samettipäällinen
	var jz := r.size.y - 0.22
	puu.call(Vector3(0.56, 0.05, 0.3), Vector3(0, 0.435, jz))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			puu.call(Vector3(0.04, 0.41, 0.04), Vector3(sx * 0.25, 0.205, jz + sz * 0.12))
	S.osa(n, S.pehmuste(Vector3(0.56, 0.07, 0.3), 0.03, 0.01), Vector3(0, 0.495, jz), K.kangas(Color(0.42, 0.12, 0.14), 5))


## Messinkinen kynttilänjalka ja valkoinen kynttilä (ei liekkiä: huone pimennetään).
static func _kynttila(p: Node3D, pos: Vector3) -> void:
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.045, 0), Vector2(0.047, 0.006), Vector2(0.02, 0.014), Vector2(0.009, 0.03), Vector2(0.008, 0.075),
		Vector2(0.02, 0.085), Vector2(0.02, 0.095), Vector2(0, 0.095)], K.rosteri(MESSINKI), 16)
	m.solmu(p, "Kynttilanjalka").position = pos
	S.osa(p, B.cyl(0.011, 0.011, 0.16, 12), pos + Vector3(0, 0.175, 0), B.mat(Color(0.95, 0.93, 0.86)))
	S.osa(p, B.cyl(0.0015, 0.0015, 0.012, 6), pos + Vector3(0, 0.261, 0), B.mat(Color(0.1, 0.1, 0.1)))


## Kirjarivi hyllylle (paikallinen x0..x1, hyllyn pinta y, selkien taso z): pystyssä olevia kirjoja, osassa kultaraita tai
## nimilappu (ei tekstiä), viimeinen nojaa. sarja = samanlaiset niteet (tietosanakirja).
static func _kirjarivi(e: RefCounted, rng: RandomNumberGenerator, x0: float, x1: float, y: float, z: float, hmax: float, sarja := false) -> void:
	var x := x0
	var sarja_c := Color(0.13, 0.26, 0.2)
	while true:
		var bw := 0.046 if sarja else rng.randf_range(0.022, 0.055)
		if x + bw > x1:
			break
		var bh := hmax * (0.94 if sarja else rng.randf_range(0.62, 0.95))
		var bd := 0.23 if sarja else rng.randf_range(0.16, 0.24)
		var c: Color = sarja_c if sarja else (KIRJAT[rng.randi() % KIRJAT.size()] as Color).darkened(rng.randf_range(0.0, 0.2))
		var zs := z if sarja else z - rng.randf_range(0.0, 0.025)
		var kallistus := 0.0
		if not sarja and x + bw * 2.0 + 0.09 > x1 and x1 - x - bw > 0.07:
			kallistus = 12.0  # rivin viimeinen nojaa edellisiin: yläreuna -X:ään, alakulma hyllyn pinnassa
		var pos := Vector3(x + bw / 2.0, y + bh / 2.0, zs - bd / 2.0)
		if kallistus != 0.0:
			pos.x += bh * 0.104
			pos.y = y + bh * 0.489 + bw * 0.104
		e.laatikko(Vector3(bw - 0.002, bh, bd), pos, c, Vector3(0, 0, kallistus))
		if kallistus == 0.0:
			var arpa := rng.randf()
			if sarja or arpa < 0.3:
				e.laatikko(Vector3(bw - 0.002, 0.012, 0.002), Vector3(pos.x, y + bh * 0.8, zs + 0.001), Color(0.78, 0.64, 0.3))
				if sarja:
					e.laatikko(Vector3(bw - 0.002, 0.012, 0.002), Vector3(pos.x, y + bh * 0.2, zs + 0.001), Color(0.78, 0.64, 0.3))
					e.laatikko(Vector3(bw - 0.012, 0.05, 0.002), Vector3(pos.x, y + bh * 0.62, zs + 0.001), Color(0.5, 0.12, 0.1))
			elif arpa < 0.55:
				e.laatikko(Vector3(bw * 0.7, 0.045, 0.002), Vector3(pos.x, y + bh * 0.68, zs + 0.001), c.lightened(0.55))
		x += bw + (0.001 if kallistus == 0.0 else 1.0)


## Kirjahylly (este 2): hunajamäntyinen olohuoneen kalusto seinää vasten: alakaapit, avohyllyt kirjoineen ja koriste-esineitä.
## Paikallinen kehys: x 0..lev, z = 0 takalevy.
static func _kirjahylly(h: Node3D, r: Rect2, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.name = "Kirjahylly"
	n.position = Vector3(r.position.x, 0, 0.03)
	h.add_child(n)
	var lev := r.size.x
	var syv := 0.4
	var kork := 2.08
	var bay := lev / 2.0
	S.puu(n, Vector3(lev - 0.06, 0.07, syv - 0.05), Vector3(lev / 2.0, 0.035, syv / 2.0 - 0.015), MANTY.darkened(0.35))
	S.puu(n, Vector3(lev, kork - 0.07, 0.012), Vector3(lev / 2.0, (kork + 0.07) / 2.0, 0.006), MANTY.darkened(0.3))
	for sx: float in [0.015, lev - 0.015]:
		S.puu(n, Vector3(0.03, kork - 0.07, syv), Vector3(sx, (kork + 0.07) / 2.0, syv / 2.0), MANTY)
	S.puu(n, Vector3(0.025, kork - 0.07, syv - 0.01), Vector3(bay, (kork + 0.07) / 2.0, syv / 2.0 - 0.005), MANTY)
	S.puu(n, Vector3(lev, 0.035, syv + 0.03), Vector3(lev / 2.0, kork + 0.0175, syv / 2.0 + 0.015), MANTY.lightened(0.05))
	S.puu(n, Vector3(lev, 0.025, syv), Vector3(lev / 2.0, 0.0825, syv / 2.0), MANTY)
	S.puu(n, Vector3(lev, 0.025, syv), Vector3(lev / 2.0, 0.7325, syv / 2.0), MANTY.lightened(0.04))
	var tasot := [0.745, 1.091, 1.431, 1.771]  # lokeroiden pohjat (tasolevyn yläpinta)
	for k in range(1, 4):
		for b in 2:
			S.puu(n, Vector3(bay - 0.04, 0.022, syv - 0.03), Vector3(bay * (b + 0.5), tasot[k] - 0.011, syv / 2.0 - 0.01), MANTY)
	# Alakaappien ovet: neljä peiliovea
	var okork := 0.72 - 0.095 - 0.01
	for i in 4:
		var kx := bay / 2.0 * (i + 0.5) + (0.004 if i % 2 == 0 else -0.004)
		_etulevy(n, Vector2(bay / 2.0 - 0.02, okork), Vector3(kx, 0.095 + 0.005 + okork / 2.0, syv - 0.007), MANTY, Vector2((0.17 if i % 2 == 0 else -0.17), 0.14))
	# Kirjat ja esineet
	var e := S.Era.new()
	var zs := syv - 0.05  # selkien taso
	for b in 2:
		var x0 := b * bay + 0.04
		var x1 := (b + 1) * bay - 0.03
		for k in 4:
			var y: float = tasot[k]
			var hmax := (0.26 if k == 3 else 0.3)
			if b == 0 and k == 1:
				_kirjarivi(e, rng, x0, x0 + 0.57, y, zs, hmax, true)
				_kirjarivi(e, rng, x0 + 0.6, x1, y, zs, hmax)
			elif b == 0 and k == 2:
				_kirjarivi(e, rng, x0, x0 + 0.5, y, zs, hmax)
				var kuva := Ravintola.taulu(0, Vector2(0.16, 0.12), MESSINKI.darkened(0.2))
				S.aseta(n, kuva, Vector3(x0 + 0.72, y + 0.094, syv - 0.16))
				kuva.rotation_degrees.x = -10.0
			elif b == 0 and k == 0:
				_kirjarivi(e, rng, x0 + 0.34, x1, y, zs, hmax)
				for j in 4:  # vaakapino
					var c: Color = KIRJAT[(j * 3 + 1) % KIRJAT.size()]
					e.laatikko(Vector3(0.2 + 0.02 * (j % 2), 0.03, 0.15), Vector3(x0 + 0.14, y + 0.015 + j * 0.031, zs - 0.09), c, Vector3(0, rng.randf_range(-6.0, 6.0), 0))
			elif b == 0 and k == 3:
				_kirjarivi(e, rng, x0, x0 + 0.42, y, zs, hmax)
				S.aseta(n, K.kasvi(false), Vector3(x0 + 0.66, y, syv - 0.16))
			elif b == 1 and k == 3:
				_kirjarivi(e, rng, x0 + 0.3, x1, y, zs, hmax)
				_maljakko(n, Vector3(x0 + 0.13, y, syv - 0.16))
			else:
				_kirjarivi(e, rng, x0, x1 - rng.randf_range(0.0, 0.25), y, zs, hmax)
	e.valmis(n, "Kirjat")


## Sininen keramiikkamaljakko (ei kukkia).
static func _maljakko(p: Node3D, pos: Vector3) -> void:
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.035, 0), Vector2(0.06, 0.06), Vector2(0.055, 0.12), Vector2(0.025, 0.17), Vector2(0.03, 0.2), Vector2(0.022, 0.2),
		Vector2(0, 0.19)], K.emali(Color(0.2, 0.32, 0.55)), 18)
	m.solmu(p, "Maljakko").position = pos


## Kaakelipinta: ruudukko alkaa kappaleen nurkasta, joten laatat menevät tasan, kun mitat ovat ruudun monikertoja.
static func _kaakeli(p: Node3D, koko: Vector3, pos: Vector3, ruutu: float) -> MeshInstance3D:
	var m := K.tapetti(VALKO, VALKO, Color(0.72, 0.71, 0.68), 7, ruutu, 0.0)
	m.set_shader_parameter("ofs", koko / 2.0)
	m.set_shader_parameter("leikkaus", VALKO.darkened(0.08))
	return S.laatikko(p, koko, pos, m)


## Varaava takka (este 3) oikeassa takanurkassa: valkoinen kaakelirunko, tummanharmaa sokkeli, lista ja kapeampi yläosa,
## musta valurautaluukku lasilla, tuhkaluukku, savupellin nupit ja kipinäpelti. Luukku on +Z:aan (kameraan päin). Esteen
## vasemmassa reunassa puukori koivuhalkoineen.
static func _takka(h: Node3D, r: Rect2) -> void:
	var n := Node3D.new()
	n.name = "Takka"
	h.add_child(n)
	var x1 := r.end.x
	var x0 := x1 - 0.95
	var xc := (x0 + x1) / 2.0
	var z0 := r.position.y
	var zf := z0 + 0.76  # etupinta
	var rauta := K.emali(Color(0.07, 0.07, 0.08))
	_laat(n, Vector3(x0 - 0.03, 0, z0), Vector3(x1, 0.12, zf + 0.03), K.emali(Color(0.25, 0.25, 0.27)))
	_kaakeli(n, Vector3(0.95, 1.52, 0.76), Vector3(xc, 0.12 + 0.76, z0 + 0.38), 0.19)
	_laat(n, Vector3(x0 - 0.025, 1.64, z0), Vector3(x1 + 0.025, 1.69, zf + 0.025), K.emali(VALKO))
	_kaakeli(n, Vector3(0.85, 0.34, 0.68), Vector3(xc, 1.69 + 0.17, z0 + 0.02 + 0.34), 0.17)
	_laat(n, Vector3(xc - 0.455, 2.03, z0), Vector3(xc + 0.455, 2.07, z0 + 0.74), K.emali(VALKO))
	# Luukku: valurautakehys, tumma lasi, vedin ja saranat
	_laat(n, Vector3(xc - 0.24, 0.52, zf), Vector3(xc + 0.24, 0.96, zf + 0.03), rauta)
	_laat(n, Vector3(xc - 0.17, 0.6, zf + 0.03), Vector3(xc + 0.17, 0.88, zf + 0.036), K.emali(Color(0.3, 0.12, 0.05)))
	K.putkiketju(n, [Vector3(xc + 0.205, 0.66, zf + 0.03), Vector3(xc + 0.205, 0.66, zf + 0.06), Vector3(xc + 0.205, 0.82, zf + 0.06), Vector3(xc + 0.205, 0.82, zf + 0.03)], 0.008,
		K.rosteri())
	for yy: float in [0.58, 0.9]:
		S.osa(n, B.cyl(0.012, 0.012, 0.05, 8), Vector3(xc - 0.245, yy, zf + 0.02), rauta)
	_laat(n, Vector3(xc - 0.15, 0.3, zf), Vector3(xc + 0.15, 0.41, zf + 0.025), rauta)  # tuhkaluukku
	S.osa(n, B.sphere(0.014, 10), Vector3(xc, 0.355, zf + 0.035), K.rosteri(MESSINKI))
	for sx: float in [-1.0, 1.0]:  # savupellit
		K.putki(n, Vector3(xc + sx * 0.14, 1.88, z0 + 0.7), Vector3(xc + sx * 0.14, 1.88, z0 + 0.75), 0.006, rauta)
		S.osa(n, B.sphere(0.016, 10), Vector3(xc + sx * 0.14, 1.88, z0 + 0.755), rauta)
	_laat(n, Vector3(x0 + 0.03, 0, zf + 0.03), Vector3(x1 - 0.03, 0.01, zf + 0.4), K.rosteri(Color(0.4, 0.4, 0.42)))  # kipinäpelti
	# Puukori: punottu kori ja koivuhalot pystyssä
	var kc := Vector3(r.position.x + 0.175, 0, z0 + 0.56)
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.125, 0), Vector2(0.165, 0.27), Vector2(0.17, 0.29), Vector2(0.15, 0.29), Vector2(0.115, 0.02), Vector2(0, 0.02)],
		K.kangas(Color(0.62, 0.48, 0.3), 1, Color(0.5, 0.37, 0.22), Color(0.36, 0.26, 0.15), 0.03), 20)
	m.solmu(n, "Puukori").position = kc
	var e := S.Era.new()
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		var d := 0.075 if i < 5 else 0.0
		var p := kc + Vector3(cos(a) * d, 0.02 + 0.19, sin(a) * d)
		var kall := Vector3(sin(a) * 7.0, 0.0, -cos(a) * 7.0) if i < 5 else Vector3.ZERO  # latva ulospäin korin reunaa vasten
		e.lierio(0.042, 0.045, 0.38, p, Color(0.9, 0.88, 0.83), kall, 10)
		e.lierio(0.036, 0.036, 0.384, p, Color(0.82, 0.68, 0.45), kall, 10)
	e.valmis(n, "Halot")


## Ruokapöytä ja neljä pinnatuolia (este 4): mäntypöytä, kaitaliina, pitsiliina, omenakulho ja kynttilä. Tuolit mahtuvat
## esteen sisään selkänojia myöten.
static func _ruokailu(h: Node3D, r: Rect2) -> void:
	var c := _keski(r)
	var koko := Vector2(1.5, 0.85)
	S.aseta(h, K.poyta(koko, 0, MANTY, false), c)
	var py := K.PY_KORKEUS
	var pellava := K.kangas(Color(0.9, 0.87, 0.78), 5)
	S.laatikko(h, Vector3(0.42, 0.006, koko.y + 0.012), c + Vector3(0, py + 0.003, 0), pellava)
	for sz: float in [-1.0, 1.0]:
		S.laatikko(h, Vector3(0.42, 0.12, 0.006), c + Vector3(0, py - 0.054, sz * (koko.y / 2.0 + 0.006)), pellava)
	S.laatikko(h, Vector3(0.36, 0.006, 0.36), c + Vector3(0, py + 0.009, 0), K.pitsi(Color(0.97, 0.96, 0.9), 0.045), Vector3(0, 45, 0))
	var kulho := Muoto.new()
	kulho.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.06, 0), Vector2(0.12, 0.06), Vector2(0.112, 0.06), Vector2(0.055, 0.01), Vector2(0, 0.01)],
		K.emali(Color(0.86, 0.88, 0.92)), 20)
	kulho.solmu(h, "Kulho").position = c + Vector3(0, py + 0.012, 0)
	var e := S.Era.new()
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		var d := 0.05 if i < 3 else 0.0
		e.pallo(0.036, c + Vector3(cos(a) * d, py + 0.055 + (0.03 if i == 3 else 0.0), sin(a) * d), Color(0.72, 0.12, 0.1) if i % 2 == 0 else Color(0.55, 0.62, 0.2))
	e.valmis(h, "Omenat")
	_kynttila(h, c + Vector3(0.5, py, 0.08))
	# [paikka pöydän keskeltä, etusuunta]: päädyissä ja pitkillä sivuilla vuorotellen
	for t: Array in [[Vector3(-0.9, 0, 0.05), Vector3(1, 0, 0)], [Vector3(0.9, 0, -0.05), Vector3(-1, 0, 0)], [Vector3(0.35, 0, -0.5), Vector3(0, 0, 1)],
			[Vector3(-0.35, 0, 0.5), Vector3(0, 0, -1)]]:
		S.aseta(h, K.tuoli(MANTY, false), c + (t[0] as Vector3), t[1])


## Sohva (este 5) etuseinää vasten, katsoo televisioon (-Z): tweedpäällinen kolmen istuttava, kukkatyynyt ja ruutuviltti.
static func _sohva(h: Node3D, r: Rect2, kangas: Color, tyyny_m: Material) -> void:
	var paall := K.kangas(kangas, 0, kangas.lightened(0.3), kangas.darkened(0.35))
	var runko := K.kangas(kangas.darkened(0.18), 0, kangas, kangas.darkened(0.45))
	var s := Ravintola.nahkasohva(r.size.x, 3, kangas, false, paall, runko)
	s.name = "Sohva"
	S.aseta(h, s, Vector3(r.get_center().x, 0, r.position.y + 0.84), Vector3(0, 0, -1))  # sohvan kehys: takapinta z = 0, etu +Z
	for t: Array in [[-0.72, 10.0], [0.1, -6.0]]:
		var tyyny := S.osa(s, S.pehmuste(Vector3(0.4, 0.38, 0.13), 0.06, 0.012), Vector3(t[0], 0.43 + 0.185, 0.37), tyyny_m, Vector3(-14, 0, t[1]))
		tyyny.set_meta("pehmea", true)
	var viltti := S.osa(s, S.pehmuste(Vector3(0.42, 0.07, 0.36), 0.03), Vector3(0.66, 0.43 + 0.03, 0.56),
		K.kangas(Color(0.84, 0.76, 0.58), 2, Color(0.6, 0.25, 0.2), Color.WHITE, 0.07), Vector3(0, 8, 0))
	viltti.set_meta("pehmea", true)


## Puuarkku (este 6): matala, ettei peitä esittelyriviä (kamera edestä). Rautavanteet, messinkilukko ja raanu kannella.
static func _arkku(h: Node3D, r: Rect2, rug: Color) -> void:
	var n := Node3D.new()
	n.name = "Arkku"
	n.position = _keski(r)
	h.add_child(n)
	var lev := r.size.x
	var syv := r.size.y - 0.12
	var puu := MANTY.darkened(0.22)
	var rauta := K.emali(Color(0.14, 0.13, 0.13))
	S.puu(n, Vector3(lev - 0.04, 0.38, syv), Vector3(0, 0.19, 0), puu)
	S.puu(n, Vector3(lev, 0.06, syv + 0.03), Vector3(0, 0.03, 0), puu.darkened(0.15))
	S.puu(n, Vector3(lev, 0.05, syv + 0.03), Vector3(0, 0.405, 0), puu.lightened(0.06))
	for sx: float in [-1.0, 1.0]:
		var x := sx * lev * 0.33
		S.laatikko(n, Vector3(0.05, 0.43, 0.006), Vector3(x, 0.215, -syv / 2.0 - 0.018), rauta)
		S.laatikko(n, Vector3(0.05, 0.43, 0.006), Vector3(x, 0.215, syv / 2.0 + 0.018), rauta)
		S.laatikko(n, Vector3(0.05, 0.006, syv + 0.042), Vector3(x, 0.433, 0), rauta)
		# Kantokahvat päädyissä
		K.putkiketju(n, [Vector3(sx * (lev / 2.0 - 0.02), 0.27, -0.08), Vector3(sx * (lev / 2.0 - 0.008), 0.22, -0.07), Vector3(sx * (lev / 2.0 - 0.008), 0.22, 0.07),
			Vector3(sx * (lev / 2.0 - 0.02), 0.27, 0.08)], 0.008, rauta)
	S.laatikko(n, Vector3(0.09, 0.11, 0.008), Vector3(0, 0.33, -syv / 2.0 - 0.019), K.rosteri(MESSINKI))
	S.laatikko(n, Vector3(0.012, 0.03, 0.004), Vector3(0, 0.32, -syv / 2.0 - 0.025), B.mat(Color(0.05, 0.05, 0.05)))
	var raanu := S.osa(n, S.pehmuste(Vector3(0.6, 0.04, syv - 0.08), 0.02), Vector3(0.12, 0.456, 0),
		K.kangas(rug.lightened(0.25), 3, Color(0.86, 0.8, 0.66), rug.darkened(0.25), 0.05))
	raanu.set_meta("pehmea", true)


## Jalkalamppu (este 7): messinkijalka ja -varsi, kangasvarjostin, vetonaru. Ei hehkua (huone pimennetään).
static func _jalkalamppu(h: Node3D, pos: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Jalkalamppu"
	n.position = pos
	h.add_child(n)
	var mes := K.rosteri(MESSINKI)
	var kangas := K.kangas(Color(0.93, 0.87, 0.72), 5)
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.14, 0), Vector2(0.145, 0.012), Vector2(0.07, 0.03), Vector2(0.022, 0.05), Vector2(0.012, 0.08), Vector2(0.012, 0.62),
		Vector2(0.02, 0.63), Vector2(0.02, 0.65), Vector2(0.012, 0.66), Vector2(0.012, 1.36), Vector2(0.022, 1.375), Vector2(0.022, 1.4), Vector2(0, 1.4)], mes, 20)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 1.3), Vector2(0.2, 1.3), Vector2(0.13, 1.58), Vector2(0, 1.58)], kangas, 28)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.2, 1.3), Vector2(0.204, 1.3), Vector2(0.2, 1.318), Vector2(0.196, 1.318)], K.kangas(Color(0.7, 0.62, 0.45), 5), 28)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.128, 1.566), Vector2(0.137, 1.566), Vector2(0.134, 1.584), Vector2(0, 1.588)], K.kangas(Color(0.7, 0.62, 0.45), 5), 28)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 1.58), Vector2(0.012, 1.58), Vector2(0.016, 1.6), Vector2(0, 1.615)], mes, 12)
	m.solmu(n, "Lamppu")
	K.putki(n, Vector3(0.06, 1.3, 0.03), Vector3(0.06, 1.16, 0.03), 0.002, B.mat(Color(0.8, 0.76, 0.6)))
	S.osa(n, B.sphere(0.008, 8), Vector3(0.06, 1.155, 0.03), mes)


## Rahi ovensuussa (este 9) ja sen päällä messinkitarjotin: kermavaahtopullo ja mansikkakulho (lettukisan ja rasvanapin
## rekvisiitta; pullossa ei merkkiä).
static func _rahi(h: Node3D, pos: Vector3, rug: Color) -> void:
	var n := Node3D.new()
	n.name = "Rahi"
	n.position = pos
	h.add_child(n)
	var c := rug.darkened(0.1)
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.215, 0), Vector2(0.252, 0.035), Vector2(0.262, 0.19), Vector2(0.252, 0.345), Vector2(0.215, 0.38), Vector2(0, 0.38)],
		K.kangas(c, 0, c.lightened(0.25), c.darkened(0.4)), 28)
	m.sorvi(Vector3(0, 0.181, 0), Vector3.UP, [Vector2(0.262, 0), Vector2(0.267, 0.004), Vector2(0.267, 0.014), Vector2(0.262, 0.018)], K.kangas(c.darkened(0.35), 5), 28)
	m.solmu(n, "Runko").set_meta("pehmea", true)
	var ty := 0.38
	var t := Muoto.new()
	t.sorvi(Vector3(0, ty, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.172, 0), Vector2(0.18, 0.022), Vector2(0.17, 0.022), Vector2(0.164, 0.008), Vector2(0, 0.008)], K.rosteri(MESSINKI), 24)
	# Kermavaahtopullo: valkoinen painepullo, sininen vyö, punainen suutin
	var pk := Vector3(0.055, ty + 0.008, -0.01)
	var valk := K.emali(Color(0.95, 0.95, 0.96))
	t.sorvi(pk, Vector3.UP, [Vector2(0, 0), Vector2(0.031, 0), Vector2(0.033, 0.006), Vector2(0.033, 0.04)], valk, 16)
	t.sorvi(pk, Vector3.UP, [Vector2(0.033, 0.04), Vector2(0.033, 0.115)], K.emali(Color(0.16, 0.36, 0.72)), 16)
	t.sorvi(pk, Vector3.UP, [Vector2(0.033, 0.115), Vector2(0.033, 0.155), Vector2(0.028, 0.168), Vector2(0.014, 0.176), Vector2(0.014, 0.184), Vector2(0, 0.184)], valk, 16)
	t.sorvi(pk, Vector3.UP, [Vector2(0, 0.184), Vector2(0.012, 0.184), Vector2(0.012, 0.2), Vector2(0.006, 0.215), Vector2(0.005, 0.24), Vector2(0, 0.24)], K.emali(Color(0.8, 0.12, 0.1)), 12)
	# Mansikkakulho
	var mk := Vector3(-0.07, ty + 0.008, 0.05)
	t.sorvi(mk, Vector3.UP, [Vector2(0, 0), Vector2(0.04, 0), Vector2(0.078, 0.045), Vector2(0.071, 0.045), Vector2(0.036, 0.008), Vector2(0, 0.008)], K.emali(Color(0.93, 0.93, 0.9)), 18)
	t.solmu(n, "Tarjotin")
	var e := S.Era.new()
	for i in 9:
		var a := i * 2.399
		var d := 0.045 * sqrt((i + 0.5) / 9.0) if i < 7 else 0.015
		var p := mk + Vector3(cos(a) * d, (0.034 if i < 7 else 0.054), sin(a) * d)
		e.pallo(0.017, p, Color(0.82, 0.1, 0.14).darkened(0.12 * (i % 3)), Vector3(1.0, 1.2, 1.0))
		e.pallo(0.008, p + Vector3(0, 0.019, 0), Color(0.2, 0.45, 0.16), Vector3(1.3, 0.4, 1.3))
	e.valmis(n, "Mansikat")


# --- Seinien esineet ------------------------------------------------------------------------------------------------

## Ryijy seinälle (seinän pinta z = 0, juuri keskellä): tumma pohja, sisäkkäiset hehkuvan väriset nukkakentät ja hapsut.
static func _ryijy(koko := Vector2(0.7, 1.0)) -> Node3D:
	var n := Node3D.new()
	n.name = "Ryijy"
	var w := koko.x
	var kh := koko.y
	K.putki(n, Vector3(-w / 2.0 - 0.05, kh / 2.0 + 0.012, 0.022), Vector3(w / 2.0 + 0.05, kh / 2.0 + 0.012, 0.022), 0.011, K.puu(MANTY.darkened(0.3), 0))
	var varit := [Color(0.26, 0.13, 0.09), Color(0.52, 0.16, 0.1), Color(0.78, 0.38, 0.12), Color(0.9, 0.7, 0.3)]
	for i in varit.size():
		var c: Color = varit[i]
		var kerros := S.osa(n, S.pehmuste(Vector3(w - 0.17 * i, kh - 0.24 * i, 0.016), 0.03 + 0.05 * i), Vector3(0, -0.03 * i, 0.008 + 0.007 * i),
			K.kangas(c, 0, c.lightened(0.25), c.darkened(0.35)))
		kerros.set_meta("pehmea", true)
	S.laatikko(n, Vector3(w - 0.02, 0.08, 0.006), Vector3(0, -kh / 2.0 - 0.035, 0.008), K.pitsi(Color(0.26, 0.13, 0.09), 0.012))
	return n


## Kolme koristelautasta seinällä (seinän pinta z = 0): valkoinen posliini, sininen reunus ja keskikuvio.
static func _lautaset() -> Node3D:
	var n := Node3D.new()
	n.name = "Lautaset"
	var e := S.Era.new()
	for t: Array in [[Vector2(0, 0), 0.12], [Vector2(-0.27, 0.16), 0.09], [Vector2(0.26, 0.13), 0.085]]:
		var p: Vector2 = t[0]
		var r: float = t[1]
		var sin_c := Color(0.2, 0.32, 0.6)
		e.lierio(r, r * 0.9, 0.014, Vector3(p.x, p.y, 0.007), Color(0.95, 0.95, 0.93), Vector3(90, 0, 0), 24)
		e.lierio(r * 0.96, r * 0.96, 0.002, Vector3(p.x, p.y, 0.015), sin_c, Vector3(90, 0, 0), 24)
		e.lierio(r * 0.8, r * 0.8, 0.002, Vector3(p.x, p.y, 0.016), Color(0.95, 0.95, 0.93), Vector3(90, 0, 0), 24)
		e.lierio(r * 0.34, r * 0.34, 0.002, Vector3(p.x, p.y, 0.017), sin_c.lightened(0.2), Vector3(90, 0, 0), 12)
	e.valmis(n, "Posliini")
	return n


## Taulut, ryijy, kello, koristelautaset, katkaisija ja pistorasia. Esineet ovat seinän pinnassa (syvyys alle 5 cm).
static func _seinat(h: Node3D, room: Vector2, door_y: float) -> void:
	var kulta := Color(0.6, 0.46, 0.2)
	var taka := Vector3(0, 0, 1)
	var oikea := Vector3(-1, 0, 0)
	var vasen := Vector3(1, 0, 0)
	S.aseta(h, Ravintola.taulu(0, Vector2(0.9, 0.6), kulta), Vector3(5.3, 1.8, 0), taka)  # järvimaisema pianon yllä
	S.aseta(h, _ryijy(), Vector3(2.75, 1.52, 0), taka)
	S.aseta(h, S.sahko(0), Vector3(3.95, 0.25, 0), taka)
	S.aseta(h, Ravintola.taulu(3, Vector2(0.8, 0.56), kulta), Vector3(room.x, 1.6, 3.7), oikea)  # joutsenet
	S.aseta(h, _lautaset(), Vector3(room.x, 1.55, 5.75), oikea)
	S.aseta(h, S.kello(0.15, 22.0 * 60.0 + 35.0, Color(0.36, 0.22, 0.12)), Vector3(0, 1.85, 1.75), vasen)
	S.aseta(h, S.sahko(1), Vector3(0, 1.05, door_y - OVI.x / 2.0 - 0.2), vasen)
	S.aseta(h, Ravintola.taulu(0, Vector2(0.6, 0.44), Color(0.3, 0.2, 0.12)), Vector3(0, 1.6, 5.6), vasen)
