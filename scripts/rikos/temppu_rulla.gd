extends RefCounted
## T10 Rullalautailu linnan raunioilla (#110, rikos/temput.gd:n temppu): Kajaanin Linnansillan itäisellä jalkakäytävällä
## linnan raunioiden kohdalla (kajaani.gd _build_linnansilta: silta kulkee raunioiden yli) rullataan suoraa linjaa etelään
## viiden esteen yli. Lauta rullaa itse; pelaaja painaa hyppynäppäintä oikealla hetkellä ennen estettä (ollie: lauta ja
## hahmo nousevat lasketussa kaaressa). Liian aikaisin tai myöhään = lauta osuu esteeseen ja hahmo kaatuu (otto pieleen).
## Video-Kainuun Kimmo kuvaa vastakkaiselta (läntiseltä) jalkakäytävältä sivusta: elävä kuva hänen etsimestään.
##
## Kehys: sillan kehys (kajaani.gd _ls_pt): x = metriä sillan pohjoispäästä etelään, s = metriä keskiviivasta itään,
## korkeus jalkakäytävän pinnasta (KAVELY_Y kannen pinnasta). Laudan kehys: -Z = nokka (kulkusuunta), +Y ylös, origo
## pyörien alapinnan tasolla laudan keskellä. Hahmo seisoo laudalla sivuttain kasvot länteen (Kimmoon päin), -Z = kasvot.
## Lauta on isäntä: jalat (IK) ja kädet lasketaan laudan asennosta (_asento), joten sama toimii toistossa nauhoitetusta
## laudan radasta (toisto_tick). Törmäys lasketaan laudan viidestä pisteestä (nokka..perä) lentoradalla (_osuu), ja
## ruudun ajoitusikkuna (vihreä alue) samasta funktiosta (_ikkuna): merkki ja osuma eivät voi olla eri mieltä.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Patsas := preload("res://scripts/rikos/temppu_patsas.gd")  # Kimmon ulkoasu (KIMMO)

const SIVU := 3.8  # linja sillan keskiviivasta itään (jalkakäytävä 3,46–4,53 m: kajaani.gd LS_ROAD, LS_HALF, LS_BEAM)
const KAVELY_Y := 0.15  # jalkakäytävän pinta kannen pinnasta (kajaani.gd "walk")
const X_ALKU := 56.0  # lähtö (m sillan pohjoispäästä); linnan tukiseinät ovat kohdissa 67,4 ja 81,4
const X_KIMMO := 76.0
const S_KIMMO := -3.95  # läntinen jalkakäytävä
const LAHTO_R := 6.0  # REC-vihje tämän säteen sisällä lähdöstä

const V := 4.2  # rullausvauhti (m/s)
const KIIHD := 1.2  # s: vauhtiin lähdöstä
const G := 15.6  # ollien putoamiskiihtyvyys (napakampi kuin 9,8: lento 0,66 s, lakikorkeus 0,85 m)
const VY := 5.15
const JARRU := 4.5  # m/s² viimeisen esteen jälkeen
const VOITTO_T := 1.3

## Rullalauta (90-luvun katulauta): pituus, leveys, kannen yläpinta maasta, kannen paksuus, päiden nousu.
const L_PIT := 0.80
const L_LEV := 0.20
const DECK_Y := 0.097
const DECK_T := 0.012
const KICK := 0.055
const PYORA_R := 0.027
const AKSELI_Z := 0.24  # trukit laudan keskeltä
const JALKA_Z := 0.20  # jalat laudan keskeltä (kannen tasaisella osalla, päät alkavat nousta 0,25:stä)
const KYYKKY := 0.13  # lantio alempana kuin suorin jaloin seisten (polvet hieman koukussa)
const KYYKKY_ILMA := 0.24  # lisäkyykky lakikorkeudella (polvet rintaa kohti)
const POHJA_VARA := 0.018  # nilkka näin paljon Pose.FOOT_H:ta ylemmäs: mitattuna (_jalkarako) pohja jäi muuten 1,5 cm kannen sisään
const MAKUU_NOSTO := 0.05  # Death01:n loppuasennossa lantio painuu 5,6 cm hahmon origon alle (mitattu Asento.solids): nosto kaatuessa

## Esteet järjestyksessä: nimi, korkeus h ja pituus l kulkusuunnassa (m), paikka x (m sillan pohjoispäästä).
const ESTEET := [
	{"id": "kori", "nimi": "kaljakori", "h": 0.27, "l": 0.30, "x": 64.5},
	{"id": "rengas", "nimi": "autonrengas", "h": 0.19, "l": 0.58, "x": 71.5},
	{"id": "puomi", "nimi": "sulkupuomi", "h": 0.37, "l": 0.30, "x": 78.5},
	{"id": "totsa", "nimi": "liikennetötsä", "h": 0.48, "l": 0.36, "x": 85.5},
	{"id": "korit2", "nimi": "kaksi kaljakoria", "h": 0.54, "l": 0.30, "x": 92.5},
]
const LAUTA_PISTEET := [-0.4, -0.2, 0.0, 0.2, 0.4]  # törmäyspisteet laudan pituusakselilla (nokka -, perä +)

const KIMMO_SOVITTU := "Kimmo: \"Linnansillalle, raunioiden kohdalle, itäpuolen jalkakäytävälle. Mää tuon veljen vanhan " + \
	"rullalaudan ja pari estettä. Hyppäät niiden yli, niin saadaan kunnon skeittivideo.\""

var t: RefCounted  # temput.gd
var _toisto := {}  # toiston ajan tila: {hy, lauta}
var _ikkunat := {}  # esteen indeksi -> Vector2(dmin, dmax): hypyn aloitus näin kaukana esteen keskeltä selvittää esteen
var jaadyta := false  # testi: otto seis kuvien ja mittausten ajaksi (nauha ei etene)
var viime_rako := Vector2.ZERO  # jalkapohjien pienin ja suurin etäisyys kannen pinnasta viime mittauksessa (m, testi)


func _init(temput: RefCounted) -> void:
	t = temput


# --- Paikka ------------------------------------------------------------------------------------------------------------

func paikka() -> bool:
	var k: Node3D = t.game.kajaani
	return k != null and k.built and k._ls_built and float(k._ls_len) > float(ESTEET[-1].x) + 12.0


## Sillan kehyksen piste maailmassa: x m pohjoispäästä, s m keskiviivasta itään, y jalkakäytävän pinnasta.
func _p(x: float, s: float, y := 0.0) -> Vector3:
	var k: Node3D = t.game.kajaani
	return k.to_global(k._ls_pt(x, s, KAVELY_Y + y))


## Kulkusuunta (etelään) ja länsi (Kimmon puoli) maailmassa.
func _suunta() -> Vector3:
	var k: Node3D = t.game.kajaani
	return (k.global_basis * Vector3(k._ls_d.x, 0, k._ls_d.y)).normalized()


func _lansi() -> Vector3:
	var k: Node3D = t.game.kajaani
	return -(k.global_basis * Vector3(k._ls_n.x, 0, k._ls_n.y)).normalized()


## Laudan kanta: -Z kulkusuuntaan.
func _kanta() -> Basis:
	return Basis.looking_at(_suunta(), Vector3.UP)


## Hahmon kierto laudan kehyksessä pystyakselin ympäri: kasvot (-Z) länteen.
func _kaanto() -> float:
	return PI / 2.0 if (_kanta() * Basis(Vector3.UP, PI / 2.0) * Vector3.FORWARD).dot(_lansi()) > 0.0 else -PI / 2.0


func lahella(wp: Vector3) -> bool:
	if not paikka():
		return false
	var k: Node3D = t.game.kajaani
	var a: Vector3 = k._ls_pt(X_ALKU, SIVU, KAVELY_Y)
	return Vector2(wp.x - a.x, wp.z - a.z).length() < LAHTO_R and absf(wp.y - a.y) < 2.0


# --- Lentorata ja törmäys ----------------------------------------------------------------------------------------------

static func lento_t() -> float:
	return 2.0 * VY / G


## Ollie: laudan keskikohdan korkeus ja nokan nousukulma (rad) lennon hetkellä tau. Nokka nousee ponnistuksessa
## (perä potkaistaan maahan), tasaantuu laella ja painuu hieman alas ennen laskua.
static func lento(tau: float) -> Vector2:
	var tl := lento_t()
	if tau <= 0.0 or tau >= tl:
		return Vector2.ZERO
	var u := tau / tl
	var y := VY * tau - 0.5 * G * tau * tau
	var kulma := 0.42 * sin(PI * clampf(u / 0.5, 0.0, 1.0)) - 0.12 * sin(PI * clampf((u - 0.5) / 0.5, 0.0, 1.0))
	y = maxf(y, 0.4 * absf(sin(kulma)))  # perä tai nokka ei maan alle
	return Vector2(y, kulma)


## Osuuko lauta esteeseen: laudan keskikohta kohdassa x, korkeus ja kulma yk (lento), este keskellä xo (korkeus h, pituus l).
static func osuu(x: float, yk: Vector2, xo: float, h: float, l: float) -> bool:
	for z: float in LAUTA_PISTEET:
		var px := x - z * cos(yk.y)
		var py := yk.x - z * sin(yk.y)
		if absf(px - xo) <= l / 2.0 and py < h + 0.015:
			return true
	return false


## Ajoitusikkuna esteelle i täydessä vauhdissa: hyppy aloitettu d metriä ennen esteen keskikohtaa selvittää esteen,
## kun dmin <= d <= dmax. Lasketaan samalla osumafunktiolla kuin itse otto.
func _ikkuna(i: int) -> Vector2:
	if _ikkunat.has(i):
		return _ikkunat[i]
	var e: Dictionary = ESTEET[i]
	var lo := INF
	var hi := -INF
	var d := 0.0
	while d < 5.0:
		var ok := true
		var x := -d - 0.5  # maassa ennen hyppyä
		while x < float(e.l) / 2.0 + 0.6:
			var tau := (x + d) / V
			if osuu(x, lento(tau), 0.0, float(e.h), float(e.l)):
				ok = false
				break
			x += 0.01
		if ok:
			lo = minf(lo, d)
			hi = maxf(hi, d)
		d += 0.01
	_ikkunat[i] = Vector2(lo, hi)
	return _ikkunat[i]


# --- Esineet -----------------------------------------------------------------------------------------------------------

## Kolmio niin päin, että se näkyy suunnasta n (Godotin etupuoli on myötäpäivään kierretty).
static func _kolmio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	var nn := (b - a).cross(c - a)
	if nn.length() < 1e-10:
		return
	if nn.dot(n) > 0.0:
		var tmp := b
		b = c
		c = tmp
		nn = -nn
	st.set_color(col)
	st.set_normal(-nn.normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## Kannen yläpinnan korkeus ja puolileveys kohdassa z (laudan kehys): tasainen keskiosa, päät kaartuvat ylös ja pyöristyvät.
static func kansi(z: float) -> Vector2:
	var a := absf(z)
	var k := smoothstep(0.25, L_PIT / 2.0, a)
	var e := clampf((a - (L_PIT / 2.0 - L_LEV / 2.0)) / (L_LEV / 2.0), 0.0, 1.0)
	return Vector2(DECK_Y + KICK * k * k, L_LEV / 2.0 * sqrt(maxf(1.0 - e * e, 0.0)))


## Rullalauta: vanerikansi kaarevin päin (umpinainen: ylä- ja alapinta ja reuna), musta grippi päällä (punainen
## leikkausraita), pohjassa 90-luvun sahalaitakuvio, kaksi trukkia (pohjalevy, riippuva akseli, kuningaspultti) ja neljä
## pientä vaaleaa pyörää. Origo pyörien alapinnan tasolla laudan keskellä, -Z = nokka.
func _lauta(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Rullalauta"
	parent.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := 44
	var nx := 6
	var grippi := Color(0.06, 0.06, 0.065)
	var vaneri := Color(0.8, 0.64, 0.42)
	var kuvio := [Color(0.05, 0.62, 0.66), Color(0.9, 0.12, 0.5), Color(0.98, 0.84, 0.1), Color(0.16, 0.1, 0.3)]
	for i in nz:
		var z0 := lerpf(-L_PIT / 2.0, L_PIT / 2.0, float(i) / nz)
		var z1 := lerpf(-L_PIT / 2.0, L_PIT / 2.0, float(i + 1) / nz)
		var k0 := kansi(z0)
		var k1 := kansi(z1)
		var zm := (z0 + z1) / 2.0
		for j in nx:
			var u0 := lerpf(-1.0, 1.0, float(j) / nx)
			var u1 := lerpf(-1.0, 1.0, float(j + 1) / nx)
			var a := Vector3(u0 * k0.y, k0.x, z0)
			var b := Vector3(u1 * k0.y, k0.x, z0)
			var c := Vector3(u1 * k1.y, k1.x, z1)
			var d := Vector3(u0 * k1.y, k1.x, z1)
			var um := (u0 + u1) / 2.0
			# Yläpinta: grippi, keskellä vino punainen raita (gripin leikkaus, josta näkyy kansi).
			var raita := absf(zm - 0.05 - 0.03 * um) < 0.012
			var yla := Color(0.82, 0.12, 0.1) if raita else grippi
			_kolmio(st, a, b, c, Vector3.UP, yla)
			_kolmio(st, a, c, d, Vector3.UP, yla)
			# Pohja: sahalaitaraidat neljällä värillä.
			var alas := Vector3(0, -DECK_T, 0)
			var kaista := int(floor((zm + L_PIT / 2.0 + 0.07 * absf(um)) / 0.075))
			var pohja: Color = kuvio[kaista % 4]
			_kolmio(st, a + alas, b + alas, c + alas, Vector3.DOWN, pohja)
			_kolmio(st, a + alas, c + alas, d + alas, Vector3.DOWN, pohja)
		# Reuna: vanerin kerrokset näkyvät vaaleana.
		for sx: float in [-1.0, 1.0]:
			var a := Vector3(sx * k0.y, k0.x, z0)
			var d := Vector3(sx * k1.y, k1.x, z1)
			var alas := Vector3(0, -DECK_T, 0)
			var ulos := Vector3(sx, 0, signf(zm) * 0.6 if absf(zm) > 0.3 else 0.0)
			_kolmio(st, a, d, d + alas, ulos, vaneri)
			_kolmio(st, a, d + alas, a + alas, ulos, vaneri)
	var mi := MeshInstance3D.new()
	mi.name = "Kansi"
	mi.mesh = st.commit()
	mi.material_override = B.vcol_srgb_mat()
	n.add_child(mi)
	var teras := Color(0.72, 0.73, 0.76)
	var pohja_y := DECK_Y - DECK_T
	for sz: float in [-1.0, 1.0]:
		var z := sz * AKSELI_Z
		B.mesh(n, B.boxm(Vector3(0.056, 0.008, 0.082)), Vector3(0, pohja_y - 0.004, z), teras.darkened(0.15))  # pohjalevy
		B.mesh(n, B.boxm(Vector3(0.07, 0.026, 0.034)), Vector3(0, PYORA_R + 0.016, z), teras)  # riipuke
		B.mesh(n, B.cyl(0.006, 0.006, 0.186, 8), Vector3(0, PYORA_R, z), teras.lightened(0.1), Vector3(0, 0, 90))  # akseli
		B.mesh(n, B.cyl(0.011, 0.013, pohja_y - 0.008 - PYORA_R - 0.012, 8), Vector3(0, (pohja_y - 0.008 + PYORA_R + 0.012) / 2.0, z - sz * 0.018),
			Color(0.75, 0.12, 0.1))  # puslat (punaiset kumit) kuningaspultin ympärillä
		B.mesh(n, B.cyl(0.007, 0.007, 0.006, 6), Vector3(0, PYORA_R - 0.004, z - sz * 0.018), teras.darkened(0.3))  # kuningaspultin mutteri
		for sx: float in [-1.0, 1.0]:
			B.mesh(n, B.cyl(PYORA_R, PYORA_R, 0.032, 16), Vector3(sx * 0.078, PYORA_R, z), Color(0.93, 0.9, 0.78), Vector3(0, 0, 90))  # pyörä
			B.mesh(n, B.cyl(0.012, 0.012, 0.034, 10), Vector3(sx * 0.078, PYORA_R, z), Color(0.2, 0.2, 0.22), Vector3(0, 0, 90))  # laakeri
			B.mesh(n, B.cyl(0.005, 0.005, 0.008, 6), Vector3(sx * 0.097, PYORA_R, z), teras, Vector3(0, 0, 90))  # akselin mutteri
			for bz: float in [-1.0, 1.0]:  # trukin pultit gripin läpi
				B.mesh(n, B.cyl(0.004, 0.004, 0.002, 6), Vector3(sx * 0.02, DECK_Y + 0.001, z + bz * 0.03), teras)
	return n


## Kaljakori (temput.gd _t5_kori, origo keskellä): pohja maahan.
func _kori(parent: Node3D, vari: Color, y: float) -> Node3D:
	var k: Node3D = t._t5_kori(parent, vari)
	k.position = Vector3(0, float(t.T5_KORI.y) / 2.0 + y, 0)  # korin x (0,4 m) poikittain, z (0,3 m) kulkusuunnassa
	return k


## Este i omaan solmuunsa (origo maassa esteen keskellä, -Z = kulkusuunta). Mitat ESTEET-taulukosta.
func _este(parent: Node3D, i: int) -> Node3D:
	var e: Dictionary = ESTEET[i]
	var n := Node3D.new()
	n.name = "Este_%s" % e.id
	parent.add_child(n)
	var h: float = e.h
	match e.id:
		"kori":
			_kori(n, Color(0.75, 0.12, 0.1), 0.0)
		"korit2":
			_kori(n, Color(0.12, 0.3, 0.6), 0.0)
			_kori(n, Color(0.75, 0.12, 0.1), float(t.T5_KORI.y)).rotation.y = 0.06
		"rengas":
			# Autonrengas lappeellaan: kulutuspinta, kyljen pyöristys, vanneaukko ja teräsvanne pultteineen.
			var r: float = float(e.l) / 2.0
			var musta := Color(0.07, 0.07, 0.075)
			B.mesh(n, B.cyl(r, r, h - 0.05, 24), Vector3(0, h / 2.0, 0), musta)
			B.mesh(n, B.cyl(r - 0.035, r, 0.025, 24), Vector3(0, h - 0.0125, 0), musta.lightened(0.06))
			B.mesh(n, B.cyl(r, r - 0.035, 0.025, 24), Vector3(0, 0.0125, 0), musta)
			B.mesh(n, B.cyl(0.165, 0.165, h - 0.04, 20), Vector3(0, h / 2.0 + 0.001, 0), Color(0.02, 0.02, 0.02))  # vanneaukon varjo
			B.mesh(n, B.cyl(0.16, 0.16, h - 0.08, 20), Vector3(0, h / 2.0, 0), Color(0.62, 0.63, 0.65))  # teräsvanne
			B.mesh(n, B.cyl(0.05, 0.05, h - 0.07, 12), Vector3(0, h / 2.0, 0), Color(0.3, 0.3, 0.32))  # napa
			for b in 4:
				var a := PI / 4.0 + b * PI / 2.0
				B.mesh(n, B.cyl(0.011, 0.011, h - 0.068, 6), Vector3(cos(a) * 0.09, h / 2.0, sin(a) * 0.09), Color(0.78, 0.78, 0.8))
			for b in 20:  # kulutuspinnan urat
				var a := TAU * b / 20.0
				B.mesh(n, B.boxm(Vector3(0.012, h - 0.06, 0.03)), Vector3(cos(a) * (r + 0.001), h / 2.0, sin(a) * (r + 0.001)), Color(0.03, 0.03, 0.03),
					Vector3(0, -rad_to_deg(a), 0))
		"puomi":
			# Katutyön sulkupuomi: punavalkoinen lauta kahden betonijalan tolpissa, poikittain jalkakäytävällä.
			var lev := 0.78
			for sx: float in [-1.0, 1.0]:
				B.mesh(n, B.boxm(Vector3(0.13, 0.07, float(e.l))), Vector3(sx * (lev / 2.0 - 0.07), 0.035, 0), Color(0.6, 0.6, 0.58))
				B.mesh(n, B.boxm(Vector3(0.04, h - 0.07, 0.04)), Vector3(sx * (lev / 2.0 - 0.07), 0.07 + (h - 0.07) / 2.0, 0), Color(0.8, 0.8, 0.78))
			var paloja := 6
			for b in paloja:
				var c := Color(0.82, 0.1, 0.08) if b % 2 == 0 else Color(0.95, 0.95, 0.92)
				B.mesh(n, B.boxm(Vector3(lev / paloja, 0.12, 0.022)), Vector3((b + 0.5) * lev / paloja - lev / 2.0, h - 0.06, 0.031), c)  # tulosuunnan puolella (+Z)
		"totsa":
			# Liikennetötsä pystyssä: oranssi kartio neliön jalkalevyn päällä, kaksi valkoista heijastinraitaa.
			var levy := 0.025
			var oranssi := Color(1.0, 0.42, 0.05)
			var r0 := 0.15
			var r1 := 0.03
			B.mesh(n, B.boxm(Vector3(float(e.l), levy, float(e.l))), Vector3(0, levy / 2.0, 0), oranssi.darkened(0.12))
			var hk := h - levy
			B.mesh(n, B.cyl(r1, r0, hk, 20), Vector3(0, levy + hk / 2.0, 0), oranssi)
			for band: Array in [[0.34, 0.5], [0.62, 0.74]]:
				var ra := lerpf(r0, r1, float(band[0])) + 0.003
				var rb := lerpf(r0, r1, float(band[1])) + 0.003
				B.mesh(n, B.cyl(rb, ra, (float(band[1]) - float(band[0])) * hk, 20), Vector3(0, levy + (float(band[0]) + float(band[1])) / 2.0 * hk, 0),
					Color(0.96, 0.96, 0.93))
			B.mesh(n, B.cyl(r1 + 0.004, r1 + 0.005, 0.02, 14), Vector3(0, h - 0.008, 0), Color(0.1, 0.09, 0.09))
	return n


# --- Asento: jalat ja kädet laudan mukaan ------------------------------------------------------------------------------

## Laudan asento maailmassa: keskikohta kohdassa x, korkeus ja nokan kulma yk.
func _lauta_tf(x: float, yk: Vector2) -> Transform3D:
	return Transform3D(_kanta() * Basis(Vector3.RIGHT, yk.y), _p(x, SIVU, yk.x))


## Hahmon asento laudalla: pystyssä (ei kallistu nokan mukana), sivuttain kasvot länteen, lantio kyykyn verran alempana
## kuin kannen pinnalla suorin jaloin seisten.
func _hahmo_tf(ltf: Transform3D, kyykky: float) -> Transform3D:
	return Transform3D(_kanta() * Basis(Vector3.UP, _kaanto()), ltf * Vector3(0, DECK_Y, 0) - Vector3(0, kyykky, 0))


## Jalat laudan kannelle (IK) ja kädet tasapainoon. Kaikki lasketaan hahmon ja laudan nykyisestä asennosta: sama
## elävässä otossa ja toistossa. Jalat: nilkka kannen pinnan yläpuolella jalkapohjan verran, jalkaterät poikittain
## lautaan (varpaat kasvojen suuntaan) ja pohjat kannen suuntaisiksi, polvet eteen ja hieman ulos. Etujalka nokan
## puolella, takajalka perän puolella. ilma 0..1 = kädet nousevat (lauta irti maasta).
func _asento(hy: Node3D, lauta: Node3D, ilma: float) -> void:
	var inv: Transform3D = hy.global_transform.affine_inverse() * lauta.global_transform
	var foot_h: float = Pose.FOOT_H + POHJA_VARA + float(hy.get("shoe_sole") if hy.get("shoe_sole") != null else 0.0)
	var kaanto := Basis(Vector3.UP, _kaanto())
	var xz: float = signf((kaanto * Vector3.RIGHT).z)  # hahmon +X laudan kehyksessä (±Z)
	var varpaat: float = signf((kaanto * Vector3.FORWARD).x)  # varpaiden suunta laudan kehyksessä (±X)
	for lr: String in ["_l", "_r"]:
		var sg := signf((hy.bone_position("thigh" + lr) as Vector3).x)
		# Nilkka on jalkaterän takaosassa: 3 cm kantapään puolelle laudan keskiviivasta, jolloin jalkaterä on keskellä.
		var kohde: Vector3 = inv * Vector3(-varpaat * 0.03, DECK_Y + foot_h, sg * xz * JALKA_Z)
		hy.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, kohde, kohde + Vector3(sg * 0.22, 0.45, -0.5))
		hy.set_ik_orient("leg" + lr, (inv.basis * kaanto * Pose.Contact.foot_basis(hy, lr, true)).orthonormalized(), 1.0)
		# Kädet sivuille tasapainoon: maassa viistosti alas, ilmassa vaakaan. Kämmen alas, sormet käsivarren jatkeena.
		var sh: Vector3 = hy.bone_position("upperarm" + lr)
		var kasi := sh + Vector3(sg * lerpf(0.4, 0.5, ilma), lerpf(-0.34, -0.12, ilma), -0.14)
		var f := (kasi - sh).normalized()
		var alas := (Vector3.DOWN - f * f.dot(Vector3.DOWN)).normalized()
		hy.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kasi, sh + Vector3(sg * 0.25, -0.5, 0.3))
		hy.set_ik_orient("arm" + lr, Pose.palm_on(f, alas, lr == "_l"), 1.0)
		hy.set_open_hand(lr, 0.7)


## Laudan korkeus jalkakäytävän pinnasta (maailman piste), toiston käsiä varten.
func _korkeus(g: Vector3) -> float:
	var k: Node3D = t.game.kajaani
	var l: Vector3 = k.to_local(g)
	var ts: Vector2 = k._ls_ts(Vector2(l.x, l.z))
	return l.y - (float(k._ls_top(ts.x)) + KAVELY_Y)


# --- Liikenne ----------------------------------------------------------------------------------------------------------

## Sillan liikenne seis oton ja toiston ajaksi (autot ajaisivat Kimmon ja laudan välistä): siltaa lähestyvä auto jää
## odottamaan 30 m:n päähän sillan päästä (prosessi pois), sillalla jo oleva ajaa pois. seis = false palauttaa kaikki.
## Palauttaa sillalla olevien autojen määrän.
func _liikenne(seis: bool) -> int:
	var k: Node3D = t.game.kajaani
	var n := 0
	var pit: float = k._ls_len
	for car: Node3D in k.cars:
		if not is_instance_valid(car):
			continue
		if not seis:
			car.process_mode = Node.PROCESS_MODE_INHERIT
			car.remove_meta("rulla_x")
			continue
		if car.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var l := k.to_local(car.global_position)
		var ts: Vector2 = k._ls_ts(Vector2(l.x, l.z))
		var ennen: float = car.get_meta("rulla_x", ts.x)
		car.set_meta("rulla_x", ts.x)
		if absf(ts.y) > 9.0:
			continue
		if ts.x > -4.0 and ts.x < pit + 4.0:
			n += 1
		elif ts.x > -30.0 and ts.x < pit + 30.0 and (ts.x - ennen) * (pit / 2.0 - ts.x) > 0.0:
			car.process_mode = Node.PROCESS_MODE_DISABLED
	return n


# --- Otto --------------------------------------------------------------------------------------------------------------

func alku() -> bool:
	var o: Dictionary = t._otto
	var k: Node3D = t.game.kajaani
	if not paikka() or k.riding or t._k.is_empty():
		return false
	var root: Node3D = t._k.root
	var w: Node3D = k.walker
	w.set("controls_enabled", false)
	w.set("velocity", Vector3.ZERO)
	w.visible = false
	var hy := Looks.make(root, Looks.player())
	Looks.add_cap(hy)
	hy.play("Idle", 0.0)
	var lauta := _lauta(root)
	var esteet: Array = []
	var vapauta: Array = [hy, lauta]
	for i in ESTEET.size():
		var en := _este(root, i)
		en.global_transform = Transform3D(_kanta(), _p(float(ESTEET[i].x), SIVU + (0.1 if ESTEET[i].id == "puomi" else 0.0)))
		esteet.append(en)
		vapauta.append(en)
	var kp := _p(X_KIMMO, S_KIMMO)
	var ku: Node3D = t._kuvaaja(root, Patsas.KIMMO, kp, _p(X_ALKU, SIVU) - kp)
	ku.set_meta("temppu_vain", true)
	o["kuvaaja"] = ku
	o["hyppaaja"] = hy
	o["lauta"] = lauta
	o["esteet"] = esteet
	o["vapauta"] = vapauta
	o["vaihe"] = "rullaa"
	o["x"] = X_ALKU
	o["v"] = 0.0
	o["ilmassa"] = false
	o["tau"] = 0.0
	o["hyppy_x"] = -INF  # viimeisen hypyn aloituskohta
	o["isku"] = 9.0  # s viime laskusta (jousto)
	o["seur"] = 0  # seuraavan esteen indeksi
	o["pohjassa"] = true  # näppäin on voinut jäädä pohjaan REC:stä: vaatii uuden painalluksen
	o["lt"] = 0.0
	o["syy"] = ""
	o["keski"] = _p(X_KIMMO, SIVU, 1.0)
	var a: Dictionary = t._nayttelija(hy, hy)
	a.anim = "Idle"
	o["hy_a"] = a
	t._nayttelija(lauta)
	_paikalleen(o)
	var live := Camera3D.new()
	live.far = 3000.0
	t.game.add_child(live)
	live.current = true
	o["live"] = live
	vapauta.append(live)
	_kohde(o, 1.0)
	o["info"] = "RULLALAUTAILU   este 1/%d: %s" % [ESTEET.size(), ESTEET[0].nimi]
	t.game._show_message("Kimmo: \"Kamera käy. Lauta rullaa itse: hyppää, kun este on vihreällä.\"", 3.5)
	return true


## Kameran kohde: hahmon keskivartalo, hieman edellä (tuleva este näkyy kuvassa).
func _kohde(o: Dictionary, w: float) -> void:
	var kohde := _p(float(o.x) + 0.9 * clampf(float(o.v) / V, 0.0, 1.0), SIVU, 0.95)
	o["kohde"] = kohde if w >= 1.0 or not o.has("kohde") else (o.kohde as Vector3).lerp(kohde, w)
	o["puoli"] = 1.75


## Lauta ja hahmo paikoilleen tilan mukaan (rullaus ja lento).
func _paikalleen(o: Dictionary) -> void:
	var hy: Node3D = o.hyppaaja
	var lauta: Node3D = o.lauta
	var yk := lento(float(o.tau)) if o.ilmassa else Vector2.ZERO
	var u := float(o.tau) / lento_t() if o.ilmassa else 0.0
	var ltf := _lauta_tf(float(o.x), yk)
	lauta.global_transform = ltf
	var kyykky := KYYKKY + KYYKKY_ILMA * sin(PI * u) + 0.1 * exp(-9.0 * float(o.isku)) * sin(minf(float(o.isku) * 14.0, PI))
	hy.global_transform = _hahmo_tf(ltf, kyykky)
	_asento(hy, lauta, clampf(yk.x / 0.3, 0.0, 1.0))


func tick(tt: float, dt: float) -> void:
	var o: Dictionary = t._otto
	var k: Node3D = t.game.kajaani
	if t.game.state != "in_kajaani" or k == null or k.riding or not paikka():
		t._pieleen("Kuvaus katkesi.")
		return
	if jaadyta:
		o.t = float(o.t) - dt
		return
	_kohde(o, minf(1.0, 4.0 * dt))
	if o.has("live") and is_instance_valid(o.live) and o.kuvaaja != null:
		var ct: Array = t._kuvaaja_kamera(o.kuvaaja, o.kohde, 0.0, float(o.puoli))
		(o.live as Camera3D).global_transform = ct[0]
		(o.live as Camera3D).fov = ct[1]
	var autoja := _liikenne(true)
	o["autoja"] = autoja
	if tt < 0.0:
		if autoja > 0:
			# Lähtö vasta, kun silta on tyhjä: laskenta jää viimeiseen sekuntiin.
			o.t = minf(float(o.t), -1.0)
			o.info = "RULLALAUTAILU   odotetaan, että auto ajaa sillalta"
		elif str(o.info).contains("odotetaan"):
			o.info = "RULLALAUTAILU   este 1/%d: %s" % [ESTEET.size(), ESTEET[0].nimi]
		_paikalleen(o)
		return
	match o.vaihe:
		"kaatuu":
			_kaatuu_tick(o, dt)
			return
		"voitto":
			o.lt = float(o.lt) + dt
			o.v = maxf(0.0, float(o.v) - JARRU * dt)
			o.x = float(o.x) + float(o.v) * dt
			o.isku = float(o.isku) + dt
			_paikalleen(o)
			if float(o.lt) > VOITTO_T and float(o.v) <= 0.0:
				_toisto = {"hy": o.hyppaaja, "lauta": o.lauta}
				t._valmis()
			return
	# Rullaus: vauhti nousee lähdössä, sitten tasainen.
	o.v = V * smoothstep(0.0, 1.0, clampf(tt / KIIHD, 0.0, 1.0)) if tt < KIIHD else V
	o.x = float(o.x) + float(o.v) * dt
	o.isku = float(o.isku) + dt
	var pohjassa := Input.is_action_pressed("jump")
	if o.ilmassa:
		o.tau = float(o.tau) + dt
		if float(o.tau) >= lento_t():
			o.ilmassa = false
			o.tau = 0.0
			o.isku = 0.0
			Sfx.play("step_wood", -4.0, 0.8)
			Sfx.play("rattle", -14.0, 1.4)
	elif pohjassa and not o.pohjassa:
		o.ilmassa = true
		o.tau = 0.0
		o.hyppy_x = float(o.x)
		Sfx.play("step_wood", -3.0, 1.5)  # perän napsaus
		Sfx.play("whoosh", -14.0, 1.3)
	o.pohjassa = pohjassa
	var i: int = o.seur
	if i < ESTEET.size():
		var e: Dictionary = ESTEET[i]
		var yk := lento(float(o.tau)) if o.ilmassa else Vector2.ZERO
		if osuu(float(o.x), yk, float(e.x), float(e.h), float(e.l)):
			_kaadu(o, i)
			return
		if float(o.x) - L_PIT / 2.0 > float(e.x) + float(e.l) / 2.0:
			o.seur = i + 1
			Sfx.play("pickup", -6.0, 1.0 + 0.1 * i)
			if i + 1 < ESTEET.size():
				o.info = "RULLALAUTAILU   este %d/%d: %s" % [i + 2, ESTEET.size(), ESTEET[i + 1].nimi]
			else:
				o.info = "RULLALAUTAILU   kaikki esteet yli!"
	elif not o.ilmassa:
		o.vaihe = "voitto"
		o.lt = 0.0
		Sfx.play("win_small", -6.0)
	_paikalleen(o)


## Lauta osui esteeseen i: lauta pysähtyy ja kierähtää ympäri, hahmo lentää esteen yli, laskeutuu jaloilleen kasvot
## tulosuuntaan ja kaatuu selälleen (Death01) kulkusuuntaan, esteen ja laudan taakse jäädessä.
func _kaadu(o: Dictionary, i: int) -> void:
	var e: Dictionary = ESTEET[i]
	var hy: Node3D = o.hyppaaja
	var syy := "Et hypännyt: lauta osui esteeseen (%s)." % e.nimi
	if float(o.hyppy_x) > float(e.x) - 8.0:
		var tl := lento_t()
		if o.ilmassa and float(o.tau) < tl * 0.5:
			syy = "Hyppäsit liian myöhään: lauta ei ehtinyt nousta esteen yli (%s)." % e.nimi
		else:
			syy = "Hyppäsit liian aikaisin: lauta tuli alas esteen päälle (%s)." % e.nimi
	o["syy"] = syy + " Hyppää, kun este on vihreällä alueella."
	o.vaihe = "kaatuu"
	o.lt = 0.0
	var yk := lento(float(o.tau)) if o.ilmassa else Vector2.ZERO
	o["k_x0"] = float(o.x)
	o["k_yk"] = yk
	o["k_y0"] = DECK_Y + yk.x - KYYKKY
	o["k_x1"] = maxf(float(o.x) + maxf(float(o.v), 2.0) * 0.5, float(e.x) + float(e.l) / 2.0 + 0.85)
	o["maassa"] = false
	hy.clear_ik()
	hy.play("Jump", 0.1)
	(o.hy_a as Dictionary).anim = "Jump"
	o.info = "RULLALAUTAILU   kaatui!"
	Sfx.play("bike_fall", -3.0, 1.2)
	Sfx.play("rattle_hard", -5.0, 1.0)


const KAATO_LENTO := 0.55  # s: hahmon lento esteen yli
const KAATO_T := 2.6


func _kaatuu_tick(o: Dictionary, dt: float) -> void:
	o.lt = float(o.lt) + dt
	var lt: float = o.lt
	var hy: Node3D = o.hyppaaja
	var lauta: Node3D = o.lauta
	# Lauta: kimpoaa esteestä taaksepäin, pomppaa ja kierähtää pituusakselinsa ympäri pyörät ylöspäin.
	var e := smoothstep(0.0, 1.0, clampf(lt / 0.5, 0.0, 1.0))
	var yk: Vector2 = o.k_yk
	var korkein := DECK_Y + KICK  # päiden kärjet: ympäri käännettynä ne ovat maassa
	var keski := _p(float(o.k_x0) - 0.35 * e, SIVU, lerpf(yk.x, 0.0, e) + 0.16 * sin(PI * e) + korkein / 2.0)
	lauta.global_transform = Transform3D(_kanta() * Basis(Vector3.UP, 0.5 * e) * Basis(Vector3.RIGHT, yk.y * (1.0 - e)) * Basis(Vector3.BACK, PI * e), keski) * \
		Transform3D(Basis.IDENTITY, Vector3(0, -korkein / 2.0, 0))
	if not bool(o.maassa):
		var u := clampf(lt / KAATO_LENTO, 0.0, 1.0)
		var x := lerpf(float(o.k_x0), float(o.k_x1), u)
		var y := float(o.k_y0) * (1.0 - u) + 0.5 * sin(PI * u)
		# Kasvot lännestä tulosuuntaan (selkä menosuuntaan): kaatuu selälleen menosuuntaan.
		var yaw := lerp_angle(_kaanto(), PI, smoothstep(0.0, 1.0, u))
		hy.global_transform = Transform3D(_kanta() * Basis(Vector3.UP, yaw), _p(x, SIVU, y))
		if u >= 1.0:
			o.maassa = true
			o["k_maa_t"] = lt
			hy.play("Death01", 0.1)
			(o.hy_a as Dictionary).anim = "Death01"
			Sfx.play("body_fall", -3.0)
	else:
		# Selälleen kaatuessa lantio painuisi jalkakäytävän sisään: nostetaan kaatumisen aikana (jalat irtoavat maasta samalla).
		var e2 := smoothstep(0.0, 1.0, clampf((lt - float(o.k_maa_t)) / 0.5, 0.0, 1.0))
		hy.global_transform = Transform3D(_kanta() * Basis(Vector3.UP, PI), _p(float(o.k_x1), SIVU, MAKUU_NOSTO * e2))
	if lt > KAATO_T:
		t._pieleen(str(o.syy))


## Oton jälkeen (temput.gd _siivoa): pelaajan kävelijä takaisin näkyviin ja ohjaus päälle.
func siivoa(_o: Dictionary, paikalla: bool) -> void:
	_toisto = {}
	jaadyta = false
	var k: Node3D = t.game.kajaani
	if k != null and k.built:
		_liikenne(false)
	if k == null or not paikalla or k.riding or t.game.state != "in_kajaani":
		return
	k.walker.visible = true
	k.walker.set("controls_enabled", true)


## Toiston aikana (temput.gd _toisto_tick): jalkojen ja käsien IK ei ole nauhalla, lasketaan laudan nauhoitetusta asennosta.
func toisto_tick(_u: float) -> void:
	if _toisto.is_empty():
		return
	var hy: Node3D = _toisto.hy
	var lauta: Node3D = _toisto.lauta
	if not is_instance_valid(hy) or not is_instance_valid(lauta) or not paikka():
		return
	_liikenne(true)
	_asento(hy, lauta, clampf(_korkeus(lauta.global_position) / 0.3, 0.0, 1.0))


# --- Käyttöliittymä (temput.gd _ui_draw) -------------------------------------------------------------------------------

func nappaimet() -> String:
	return "%s Ollie: paina, kun este on vihreällä alueella" % Settings.cap("jump")


## Ajoitusmittari alhaalla keskellä: vasemmalla lauta, oikealta lähestyy seuraava este; vihreä alue on kohta, jossa
## hyppy selvittää esteen (_ikkuna). Yläpuolella esteiden tilanne (selvitetyt vihreinä).
func ui_draw(ci: Control, s: Vector2, m: float) -> void:
	var o: Dictionary = t._otto
	if not o.has("seur") or float(o.t) < 0.0:
		return
	var f := ThemeDB.fallback_font
	var white := Color(1, 1, 1, 0.95)
	var mw := 560.0
	var ala := 7.0  # mittarin pituus metreinä
	var x0 := s.x / 2.0 - mw / 2.0
	var y := s.y - m - 142.0
	ci.draw_rect(Rect2(x0 - 3, y - 3, mw + 6, 32), Color(0, 0, 0, 0.55))
	ci.draw_rect(Rect2(x0, y, mw, 26), Color(0.2, 0.2, 0.22, 0.92))
	var i: int = o.seur
	var px := mw / ala
	var lx := x0 + 0.6 * px  # laudan keskikohta mittarilla
	if i < ESTEET.size() and o.vaihe == "rullaa":
		var e: Dictionary = ESTEET[i]
		var ik := _ikkuna(i)
		var d := float(e.x) - float(o.x)
		var ex := lx + d * px
		# Vihreä alue kulkee esteen mukana: hyppää, kun lauta (valkoinen merkki) on sen sisällä.
		var g0 := clampf(ex - ik.y * px, x0, x0 + mw)
		var g1 := clampf(ex - ik.x * px, x0, x0 + mw)
		var sisalla := d >= ik.x and d <= ik.y
		if g1 > g0:
			ci.draw_rect(Rect2(g0, y, g1 - g0, 26), Color(0.3, 0.85, 0.3, 0.95) if sisalla else Color(0.22, 0.6, 0.25, 0.9))
		if ex > x0 and ex < x0 + mw:
			var eh := 10.0 + 30.0 * float(e.h)
			var ew := maxf(float(e.l) * px, 10.0)
			ci.draw_rect(Rect2(ex - ew / 2.0, y + 26 - eh, ew, eh), Color(0.95, 0.5, 0.1))
			ci.draw_rect(Rect2(ex - ew / 2.0, y + 26 - eh, ew, eh), Color(0, 0, 0, 0.85), false, 2.0)
		if sisalla and not o.ilmassa:
			ci.draw_string(f, Vector2(x0, y - 34.0), "NYT!", HORIZONTAL_ALIGNMENT_CENTER, mw, 26, Color(0.5, 1.0, 0.5))
	# Lauta: pieni sivukuva (kansi kaarevin päin ja pyörät), nousee mittarilla hypyn mukana.
	var ly := y + 18.0 - (lento(float(o.tau)).x * 30.0 if o.ilmassa else 0.0)
	var lp := PackedVector2Array([Vector2(lx - 26, ly - 6), Vector2(lx - 18, ly), Vector2(lx + 18, ly), Vector2(lx + 26, ly - 6)])
	ci.draw_polyline(lp, Color(0, 0, 0, 0.9), 6.0)
	ci.draw_polyline(lp, white, 3.0)
	for wx: float in [-13.0, 13.0]:
		ci.draw_circle(Vector2(lx + wx, ly + 6.0), 4.5, Color(0, 0, 0, 0.9))
		ci.draw_circle(Vector2(lx + wx, ly + 6.0), 3.5, white)
	# Esteiden tilanne.
	var n := ESTEET.size()
	for j in n:
		var c := Vector2(s.x / 2.0 + (j - (n - 1) / 2.0) * 34.0, y - 16.0)
		var selvitetty := j < i
		ci.draw_rect(Rect2(c.x - 12, c.y - 8, 24, 16), Color(0, 0, 0, 0.55))
		ci.draw_rect(Rect2(c.x - 10, c.y - 6, 20, 12), Color(0.25, 0.7, 0.25, 0.95) if selvitetty else
			(Color(0.95, 0.5, 0.1, 0.95) if j == i else Color(0.35, 0.35, 0.38, 0.9)))


# --- Testi: --scene=temput_rulla ---------------------------------------------------------------------------------------

var _botti := ""  # "" = ei paina, "osuu" = hyppää ikkunan keskellä, "aikaisin"/"myohaan" = ikkunan ulkopuolella
var _botti_irti := false


## Testin pelaaja: painaa hyppynäppäintä kuten pelaaja (Input.action_press) seuraavan esteen ikkunan mukaan.
func _botti_tick() -> void:
	var o: Dictionary = t._otto
	if _botti_irti:
		Input.action_release("jump")
		_botti_irti = false
		return
	if _botti == "" or o.is_empty() or not o.has("seur") or float(o.t) < 0.0 or o.vaihe != "rullaa" or o.ilmassa or jaadyta:
		return
	var i: int = o.seur
	if i >= ESTEET.size():
		return
	var ik := _ikkuna(i)
	var d := float(ESTEET[i].x) - float(o.x)
	var raja := (ik.x + ik.y) / 2.0
	if _botti == "aikaisin":
		raja = ik.y + 0.7
	elif _botti == "myohaan":
		raja = ik.x - 0.04  # juuri ikkunan jälkeen: lauta on vielä maassa esteen edessä (nokka osuisi vasta 0,15 m myöhemmin)
	if d <= raja and d > raja - 0.3:
		Input.action_press("jump")
		_botti_irti = true


func _lapi(Asento: GDScript, ch: Node3D, nimi: String) -> void:
	var n: int = Asento.solids(ch, t.game.kajaani, 2.0)
	print("RULLA läpimenot %s: %d" % [nimi, n])
	if n > 0:
		t._vika("rulla: läpimenoja (%s) %d" % [nimi, n])


## Jalkapohjien etäisyys kannen pinnasta (paistetun verkon alimmat pisteet laudan kehyksessä): ei leiju, ei mene läpi.
func _jalkarako(hy: Node3D, lauta: Node3D, nimi: String) -> void:
	hy.refresh_pose()
	var lo := INF
	var hi := -INF
	for lr: String in ["_l", "_r"]:
		var pts: PackedVector3Array = Pose.limb_points(hy, lauta, ["foot" + lr, "ball" + lr])
		if pts.size() < 10:
			print("RULLA jalkarako %s: ei pintaa (headless?), ei tarkistettu" % nimi)
			return
		var alin := INF
		for q in pts:
			alin = minf(alin, q.y - kansi(q.z).x)
		lo = minf(lo, alin)
		hi = maxf(hi, alin)
	viime_rako = Vector2(lo, hi)
	print("RULLA jalkarako %s: jalkapohjien alin piste kannen pinnasta %.3f .. %.3f m" % [nimi, lo, hi])
	if lo < -0.02 or hi > 0.03:
		t._vika("rulla: jalka leijuu tai menee kannen läpi (%s, %.3f .. %.3f m)" % [nimi, lo, hi])


## Kolme kuvaa laudasta ja hahmosta: sivulta (Kimmon puolelta), edestä (kulkusuunnasta) ja ylhäältä.
func _kuvat3(nimi: String, o: Dictionary) -> void:
	var x: float = o.x
	var y: float = (o.lauta as Node3D).global_position.y - _p(x, SIVU).y
	var c := _p(x, SIVU, 0.85 + y * 0.7)
	await t._lahikuva(nimi + "_sivulta", c + _lansi() * 3.6 + Vector3(0, 0.25, 0), c, 40.0)
	await t._lahikuva(nimi + "_edesta", c + _suunta() * 3.4 + Vector3(0, 0.25, 0), c, 40.0)
	await t._lahikuva(nimi + "_ylhaalta", c + Vector3(0, 3.6, 0) + _lansi() * 0.05, c, 40.0)
	await t._lahikuva(nimi + "_jalat", _p(x, SIVU, y + 0.25) + _lansi() * 1.1 + _suunta() * 0.5, _p(x, SIVU, y + 0.12), 40.0)


func testi() -> void:
	var gw: Object = t._gw()
	var game: Node = t.game
	gw.kamera = true
	gw.asennettu = true
	t.kasetti_vaala = true
	t.tehdyt = {"t1": game.day}
	t.askel = 2
	game.hatut_omat = ["sankko_puuilo"]
	game._set_hat("sankko_puuilo")
	game.money = 100.0
	game._ensure_kajaani()
	game.kajaani.ensure_built()
	game._enter_kajaani()
	await t._tf(40)
	t._eristys()
	var k: Node3D = game.kajaani
	if t._k.is_empty() or gw._k.is_empty():
		t._vika("Kajaanin osaa ei rakennettu")
		return
	if not paikka():
		t._vika("rulla: Linnansiltaa ei ole rakennettu tai se on liian lyhyt")
		return
	print("RULLA silta: pituus %.1f m, linja x %.1f..%.1f s %.2f, kannen korkeus %.2f..%.2f, portaiden aukko %s" % [float(k._ls_len), X_ALKU,
		float(ESTEET[-1].x) + 8.0, SIVU, float(k._ls_top(X_ALKU)), float(k._ls_top(float(ESTEET[-1].x))), k._ls_gap])
	for i in ESTEET.size():
		var ik := _ikkuna(i)
		print("RULLA ikkuna %d %s: h %.2f l %.2f, hyppy %.2f..%.2f m ennen estettä (%.2f s)" % [i + 1, ESTEET[i].id, float(ESTEET[i].h),
			float(ESTEET[i].l), ik.x, ik.y, (ik.y - ik.x) / V])
		if ik.y - ik.x < 0.12 * V:
			t._vika("rulla: esteen %d ajoitusikkuna on alle 0,12 s" % (i + 1))
	# Valinta: vasta Kimmon kopion jälkeen.
	var ennen: Dictionary = t._valinta("videokimmo", "temput_t10")
	t.kimmo_kopio = true
	var jalkeen: Dictionary = t._valinta("videokimmo", "temput_t10")
	print("RULLA valinta ennen kopiota %s, kopion jälkeen %s (enabled %s)" % [not ennen.is_empty(), not jalkeen.is_empty(), jalkeen.get("enabled")])
	if not ennen.is_empty() or not jalkeen.get("enabled", false):
		t._vika("rulla: valinta väärin (ennen kopiota näkyy tai kopion jälkeen ei auki)")
	var kimmo: Node3D = gw._k.kimmo
	var kf := -kimmo.global_basis.z
	k.walker.position = kimmo.position + Vector3(kf.x, 0, kf.z) * 1.6 + Vector3(0, 0.3, 0)
	await t._tf(6)
	game._talk_open("videokimmo", kimmo)
	await t._tf(3)
	game._talk_choose("temput_t10")
	await t._tf(3)
	if t.sovittu != "t10":
		t._vika("rulla: temppua ei sovittu")
		return
	# Sillalle: kävelijä linjan alkuun.
	k.walker.position = k._ls_pt(X_ALKU - 1.2, SIVU, KAVELY_Y + 0.4)
	k.walker.rotation.y = B.yaw_to(Vector3(k._ls_d.x, 0, k._ls_d.y))
	await t._tf(30)
	print("RULLA vihje '%s', kävelijä %s, linjan alku %s" % [game._hint.text, k.walker.position.snapped(Vector3.ONE * 0.01),
		(k._ls_pt(X_ALKU, SIVU, KAVELY_Y) as Vector3).snapped(Vector3.ONE * 0.01)])
	if not game._hint.text.contains("Rullalautailu"):
		t._vika("rulla: REC-vihje puuttuu sillalla")
	if absf(k.walker.position.y - (k._ls_pt(X_ALKU - 1.2, SIVU, KAVELY_Y) as Vector3).y) > 0.25:
		t._vika("rulla: kävelijä ei seiso jalkakäytävällä (y %.2f)" % k.walker.position.y)
	await t._kuva("_00_sillalla")
	var mid := _p(X_KIMMO, 0.0)
	await t._lahikuva("_01_paikka_ylhaalta", mid + Vector3(0.01, 42.0, 0.0), mid, 55.0)
	await t._lahikuva("_02_paikka_lannesta", mid + _lansi() * 34.0 + Vector3(0, 9.0, 0), mid, 55.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	game.get_tree().process_frame.connect(_botti_tick)
	var w: Node3D = k.walker
	for koe: String in ["ei_hyppaa", "aikaisin", "myohaan", "onnistuu"]:
		_botti = ""
		jaadyta = false
		t._aloita("t10")
		await t._tf(8)
		if not t.kuvaamassa():
			t._vika("rullalautailu ei alkanut (%s)" % koe)
			break
		var o: Dictionary = t._otto
		var hy: Node3D = o.hyppaaja
		var lauta: Node3D = o.lauta
		if koe == "ei_hyppaa":
			jaadyta = true  # lähtölaskenta seis lähtökuvien ajaksi
			var ku: Node3D = o.kuvaaja
			await t._kuva("_03_rec")
			await _kuvat3("_04_lahto", o)
			var lp := lauta.global_position
			await t._lahikuva("_05_lauta_paalta", lp + Vector3(0, 1.1, 0) + _lansi() * 0.9 - _suunta() * 0.5, lp, 40.0)
			_lapi(Asento, hy, "laudalla lähdössä")
			_jalkarako(hy, lauta, "lähdössä")
			_lapi(Asento, ku, "Kimmo")
			await t._kuvaaja_mittaa(ku, k, "Kimmo")
			await t._lahikuva("_06_kimmo", ku.global_position - _lansi() * 2.6 + Vector3(0, 1.6, 0), ku.global_position + Vector3(0, 1.3, 0), 40.0)
			# Lauta erikseen ilman hahmoa: pohjan kuvio ja trukit.
			var malli := _lauta(t._k.root as Node3D)
			var mp := _p(X_ALKU - 3.0, SIVU, 0.6)
			malli.global_transform = Transform3D(_kanta() * Basis(Vector3.BACK, 1.9), mp)
			await t._lahikuva("_07_lauta_pohja", mp + _lansi() * 1.0 + Vector3(0, 0.15, 0), mp, 40.0)
			malli.global_transform = Transform3D(_kanta() * Basis(Vector3.BACK, -0.5) * Basis(Vector3.UP, 0.4), mp)
			await t._lahikuva("_08_lauta_paalta_irti", mp + _lansi() * 1.0 + Vector3(0, 0.35, 0), mp, 40.0)
			malli.queue_free()
			for i in ESTEET.size():
				var ep := _p(float(ESTEET[i].x), SIVU, float(ESTEET[i].h) / 2.0)
				await t._lahikuva("_09_este_%d_%s" % [i + 1, ESTEET[i].id], ep + _lansi() * 2.0 - _suunta() * 1.3 + Vector3(0, 0.9, 0), ep, 40.0)
		jaadyta = false
		o.t = -0.3
		_botti = "osuu" if koe == "onnistuu" else ("" if koe == "ei_hyppaa" else koe)
		var n := 0
		var kuvat := {}
		var autoja_otossa := 0
		while t.kuvaamassa() and n < 6000:
			o = t._otto
			var vaihe: String = o.vaihe
			if float(o.t) >= 0.0:
				autoja_otossa = maxi(autoja_otossa, int(o.get("autoja", 0)))
			if koe == "ei_hyppaa" and not kuvat.has("rullaa") and float(o.x) > X_ALKU + 5.0:
				kuvat["rullaa"] = 1
				jaadyta = true
				await t._tf(2)
				await t._kuva("_10_rullaa")
				await _kuvat3("_11_rullaa", o)
				_lapi(Asento, hy, "rullaa")
				_jalkarako(hy, lauta, "rullaa")
				jaadyta = false
			if vaihe == "kaatuu" and not kuvat.has("lento") and float(o.lt) > KAATO_LENTO * 0.5:
				kuvat["lento"] = 1
				await t._kuva("_12_kaatuu_lento_%s" % koe)
			if vaihe == "kaatuu" and not kuvat.has("maassa") and float(o.lt) > 1.3:
				kuvat["maassa"] = 1
				jaadyta = true
				await t._tf(70)  # Death01 loppuun: lopputila
				await t._kuva("_13_kaatui_%s" % koe)
				var hp := hy.global_position + _suunta() * 0.8
				await t._lahikuva("_14_kaatui_%s_sivulta" % koe, hp + _lansi() * 3.4 + Vector3(0, 1.2, 0), hp + Vector3(0, 0.2, 0), 45.0)
				await t._lahikuva("_15_kaatui_%s_ylhaalta" % koe, hp + Vector3(0, 4.2, 0) + _lansi() * 0.05, hp, 45.0)
				_lapi(Asento, hy, "kaatunut (%s)" % koe)
				jaadyta = false
			if koe == "onnistuu" and o.ilmassa:
				var i: int = o.seur
				var u := float(o.tau) / lento_t()
				if i < ESTEET.size() and not kuvat.has("nousu") and i == 0 and u > 0.14:
					kuvat["nousu"] = 1
					jaadyta = true
					await t._tf(2)
					await t._kuva("_16_ponnistus")
					await _kuvat3("_17_ponnistus", o)
					_lapi(Asento, hy, "ponnistus")
					_jalkarako(hy, lauta, "ponnistus")
					jaadyta = false
				if i < ESTEET.size() and not kuvat.has("laki%d" % i) and float(o.x) >= float(ESTEET[i].x) - 0.05:
					kuvat["laki%d" % i] = 1
					jaadyta = true
					await t._tf(2)
					await t._kuva("_18_este_%d_ylla" % (i + 1))
					if i == 0 or i == 2 or i == 4:
						await _kuvat3("_19_este_%d_ylla" % (i + 1), o)
					_lapi(Asento, hy, "esteen %d yllä" % (i + 1))
					_jalkarako(hy, lauta, "esteen %d yllä" % (i + 1))
					var vara: float = lento(float(o.tau)).x - float(ESTEET[i].h)
					print("RULLA este %d: lauta %.2f m esteen yläpinnan yllä, hyppy aloitettu %.2f m ennen" % [i + 1, vara,
						float(ESTEET[i].x) - float(o.hyppy_x)])
					jaadyta = false
			if koe == "onnistuu" and not kuvat.has("lasku") and int(o.seur) == 1 and not o.ilmassa and float(o.isku) > 0.06 and float(o.isku) < 0.4:
				kuvat["lasku"] = 1
				jaadyta = true
				await t._tf(2)
				await _kuvat3("_20_lasku", o)
				_lapi(Asento, hy, "lasku")
				_jalkarako(hy, lauta, "lasku")
				jaadyta = false
			if koe == "onnistuu" and vaihe == "voitto" and not kuvat.has("voitto") and float(o.v) <= 0.0:
				kuvat["voitto"] = 1
				_lapi(Asento, hy, "voitto")
				await t._kuva("_21_voitto")
			await t._tf(1)
			n += 1
		_botti = ""
		var odottaa := 0
		for car: Node3D in k.cars:
			if car.process_mode == Node.PROCESS_MODE_DISABLED:
				odottaa += 1
		print("RULLA %s: autoja sillalla oton aikana %d, odottamassa lopussa %d" % [koe, autoja_otossa, odottaa])
		if autoja_otossa > 0:
			t._vika("rulla: auto sillalla oton aikana (%s)" % koe)
		print("RULLA %s: kuvat %s, katsomassa %s, viesti '%s'" % [koe, kuvat.keys(), gw.katsomassa(), game._msg.text.left(110)])
		if koe != "onnistuu":
			var sana: String = {"ei_hyppaa": "Et hypännyt", "aikaisin": "liian aikaisin", "myohaan": "liian myöhään"}[koe]
			if not game._msg.text.contains(sana) or not kuvat.has("maassa"):
				t._vika("rulla: koe %s ei kaatunut odotetusti (viesti '%s')" % [koe, game._msg.text.left(80)])
			if t.sovittu != "t10" or not w.visible or w.get("controls_enabled") != true:
				t._vika("rulla: kaatumisen jälkeen sovittu tai pelaaja ei palannut (%s)" % koe)
			await t._tf(20)
		elif not gw.katsomassa() or kuvat.size() < 8:
			t._vika("rulla: botin otto ei onnistunut (kuvat %s)" % [kuvat.keys()])
	_botti = ""
	game.get_tree().process_frame.disconnect(_botti_tick)
	Input.action_release("jump")
	if not gw.katsomassa():
		return
	var nay: Array = gw._toisto.nayttelijat
	var hy2: Node3D = _toisto.get("hy")
	var lauta2: Node3D = _toisto.get("lauta")
	print("RULLA toiston näyttelijöitä %d, nauhan kesto %.1f s" % [nay.size(), float(gw._toisto.kesto)])
	if nay.size() < 2:
		t._vika("rulla: lauta puuttuu toistosta")
	# Toiston kuva kolmannen esteen yllä (nauhan kohta: matka / vauhti + kiihdytyksen viive).
	var kuva_u := (float(ESTEET[2].x) - X_ALKU) / V + KIIHD * 0.5
	await t._testi_toisto("_30_t10", func() -> Vector3: return hy2.global_position + Vector3(0, 1.6, 0) if is_instance_valid(hy2) else Vector3.ZERO, kuva_u)
	print("RULLA: tehdyt %s, kasetti Kajaani %s, pelaaja näkyy %s, viesti '%s'" % [t.tehdyt.keys(), t.kasetti_kajaani, w.visible, game._msg.text.left(200)])
	if not t.tehdyt.has("t10") or not t.kasetti_kajaani or not w.visible or w.get("controls_enabled") != true:
		t._vika("rulla: palkinto tai pelaajan paluu puuttuu")
	if not game._msg.text.contains("Sankko"):
		t._vika("rulla: sankkokypärän lisärepliikki puuttuu")
	if is_instance_valid(lauta2) and not lauta2.is_queued_for_deletion():
		t._vika("rulla: lauta jäi sillalle oton jälkeen")
	var jumissa := 0
	for car: Node3D in k.cars:
		if car.process_mode == Node.PROCESS_MODE_DISABLED:
			jumissa += 1
	if jumissa > 0:
		t._vika("rulla: %d autoa jäi seisomaan oton jälkeen" % jumissa)
	var tav: Array = t.tavarat()
	print("RULLA tavarat: %s" % [tav])
	var cfg := ConfigFile.new()
	t.save_to(cfg)
	t._nollaa()
	t.load_from(cfg)
	print("RULLA tallennus: tehdyt %s, kasetti %s" % [t.tehdyt.keys(), t.kasetti_kajaani])
	if not t.tehdyt.has("t10") or not t.kasetti_kajaani:
		t._vika("rulla: tallennus ei säilynyt")
	await t._lahikuva("_31_jalkeen_silta", _p(X_ALKU - 4.0, SIVU - 1.5, 2.2), _p(X_ALKU + 12.0, SIVU, 0.5), 55.0)
