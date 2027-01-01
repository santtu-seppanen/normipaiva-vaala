extends Node3D
## Mopomatkan maailma Paapelista Vaalan keskustaan Hotelli-Ravintola Siitarille (erillinen tasku kuten mökki).
## Data: tools/vaala_reitti.py (OSM, OSRM-reitti) -> tools/vaala_bake.py --yksi/--neittava -> assets/vaala/yksi|neittava/
## (tie.json, maasto.bin, puut.bin). Kaksi karttaa, molemmat 1:1: Neittävä (mökiltä rajan B yli) ja Vaala (lavan risteyksen
## eteläpuolelta Siitarille); välimatka ajetaan välianimaationa. Tien näytteissä on todellinen matka mökiltä.
## Paikallinen kehys = leivonnan kehys: origo mökin osoitepisteessä (Kaisuantie 62), x itään, z etelään, y mpy.

const B := preload("res://scripts/build.gd")
const Tupru := preload("res://scripts/tupru.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ikkunat := preload("res://scripts/ikkunat.gd")
const Raystaat := preload("res://scripts/raystaat.gd")
const Kierto := preload("res://scripts/kierto.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Merkit := preload("res://scripts/liikennemerkit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Marjavaaka := preload("res://scripts/marjavaaka.gd")
const Terrain := preload("res://scripts/terrain.gd")
const MeshBundle := preload("res://scripts/mesh_bundle.gd")
const Ajastus := preload("res://scripts/ajastus.gd")
const Pose := preload("res://scripts/pose.gd")
const Atm := preload("res://scripts/atm.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
## Neittävän kartta 1:1 (alue "neittava" ja testien "", docs/kehitys.md "Kaksi karttaa"): tools/vaala_bake.py --neittava.
## Vanha tiivistetty mopomatkan data (assets/vaala/tie.json ym.) on poistettu.
const TIE := "res://assets/vaala/neittava/tie.json"
const MAASTO := "res://assets/vaala/neittava/maasto.bin"
const TREES := "res://assets/vaala/neittava/puut.bin"
## Vaalan kartta 1:1 (alue "vaala", docs/kehitys.md "Vaalan kartta 1:1"): oma leivonta oikeassa karttakehyksessä
## (tools/vaala_bake.py --yksi, tools/vaala_yksi.py).
const YKSI_DIR := "res://assets/vaala/yksi/"
const Forest := preload("res://scripts/forest.gd")
const Aluskasvit := preload("res://scripts/aluskasvit.gd")
const Train := preload("res://scripts/train.gd")
const StationBuild := preload("res://scripts/station_build.gd")
const Makasiini := preload("res://scripts/makasiini.gd")
const Looks := preload("res://scripts/looks.gd")
const Shoes := preload("res://scripts/shoes.gd")
const Mummot := preload("res://scripts/mummot.gd")
const HumppaBand := preload("res://scripts/humppa_band.gd")
const Janttu := preload("res://scripts/janttu.gd")
const VaalaAmis := preload("res://scripts/vaala_amis.gd")
const Patsaat := preload("res://scripts/vaala_patsaat.gd")
const Kunnantalo := preload("res://scripts/vaala_kunnantalo.gd")
const Raitti := preload("res://scripts/vaala_raitti.gd")
const Katuvalot := preload("res://scripts/katuvalot.gd")
const Talot := preload("res://scripts/vaala_talot.gd")
const Kiertotie := preload("res://scripts/vaala_kiertotie.gd")
const Ahmala := preload("res://scripts/vaala_ahmala.gd")
const Ponkkari := preload("res://scripts/ponkkari.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pihaesineet := preload("res://scripts/pihaesineet.gd")
const Pihatyokalut := preload("res://scripts/pihatyokalut.gd")
const Mankka := preload("res://scripts/mankka.gd")
const Muskelivene := preload("res://scripts/muskelivene.gd")
const Aallonmurtaja := preload("res://scripts/aallonmurtaja.gd")
const Rakennukset := preload("res://scripts/rakennukset.gd")
const Taytto := preload("res://scripts/taytto.gd")
const Liikkeet := preload("res://scripts/vaala_liikkeet.gd")
const LavanTalo := preload("res://scripts/oulujarven_lava.gd")
const Retki := preload("res://scripts/retki_esineet.gd")
const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const Polkupyora := preload("res://scripts/polkupyora.gd")
const Soutuvene := preload("res://scripts/soutuvene.gd")
const TorinTavarat := preload("res://scripts/torin_tavarat.gd")
const Terassi := preload("res://scripts/terassi.gd")
## Mökin pihapiiri Vaalan maailman alussa (mopomatkan lähtö näyttää samalta kuin mökillä): rakennukset tehdään
## mökin omilla rakennusfunktioilla (mokki.gd ladataan ajonaikaisesti: mokki.gd -> mopo.gd -> vaala.gd).
const MOKKI_PATH := "res://scripts/mokki.gd"
const VAALA_RAJA_M := 150.0  # reitin vyöhyke: yli tämän reitistä ei taloja eikä pelaaja pääse (route_dist, reach_clamp)
const MOKKI_CLEAR_R := 45.0  # tämän säteen OSM-rakennukset jätetään pois mökin kohdalta

enum { FOREST, FIELD, BOG, WATER, YARD, SHOULDER, ROAD, RAIL }
const OUTSIDE := 255
## Siitarin rakennukset (OSM): ravintola Vaalantie 12 ja hotellisiipi.
const SIITARI_ID := 225699578
const VETURITALLI_ID := 692940281  # OSM:n "Vanha veturitalli": Veturitalli (elokuvapäivät) rakennetaan sen paikalle
## Pelin aikaa (noin 1990–2010) myöhemmät talot pois kartalta (V-99, V-103). Peruste joka talolle on rakennusrekisterin
## valmistumispäivä (Ryhti, SYKE: avoimet rakennukset) ja se, ettei taloa näy ortokuvassa 2010, laserissa 2011 eikä
## kartoissa 1996 ja 2012. Pelkkä puuttuminen 1996 kartalta ei riitä: siitä puuttuu mm. 1970-luvun rivi- ja kerrostaloja
## (rekisterin mukaan 1970–1998), joten 16 aiemmin pudotettua taloa on palautettu 2026-12. Vuosiluvut ja lähteet talo
## kerrallaan: tools/kartta/LUEMINUT.md "Rakennusrekisteri".
const MYOHEMMAT_IDS := {
	"vaala": [1555230365,  # iso halli urheilukentällä 2024
		827456015,  # halli radan vieressä: ortokuvassa 2010 metsää, laserissa 2011 uusi
		827476058,  # halli 2018
		827476059,  # sen vieressä oleva vaja: ortokuvassa 2010 metsää
		-101668,  # 2024
		827456077,  # 2021
		-101693,  # 2016, paikalla oli vuoden 1947 talo (PURETUT -900103)
		827456091,  # 2014
		-101854,  # sauna 2022
		1009304921,  # vuoden 2012 koulun katos
		-101191,  # torin vaja: ortokuvassa 2010 ja laserissa 2011 pelkkää asfalttia
		-101698,  # ei näy missään lähteessä 1996–2012
		827456032, 827456095,  # 2008, uudet omakotitalot Vaalantien pohjoispuolella
		474357983],  # Vaalan Rengas ja Tarvike 12/2008: paikalla 1996 kartan vanha talo (PURETUT -900101)
	"neittava": [-100398, -100338, -100186, -100339, -100340, -100232, -100089, -100095, -100202, -100183],  # 2015–2025
}
## Talot, jotka on sittemmin purettu ja jotka siksi puuttuvat OSM:stä (V-105, V-99). Lisätään data.buildingsiin (_init),
## joten ne rakentuvat kuten muut talot. Kaksi ensimmäistä ovat vain MML:n kartalla 1996 (lehti 342310, siirto +5/-8 m;
## suorakaide kartan tumman täytön momenteista): niiden ulkoasu on arvio. Muut näkyvät ortokuvassa 2010 ja laserissa 2011:
## pohja, räystäs (ez), harja (rz), kattomuoto ja harjan suunta ovat laserista ja katon väri (rc) ortokuvasta kuten
## tie.jsonin taloilla (tools/kartta/LUEMINUT.md "Rakennusrekisteri").
const PURETUT := [
	# Vaalantie 6:n vanha talo (n. 20 × 16 m), Vaalan Rengas ja Tarvikkeen (OSM 474357983) länsipuolella ja osin alla.
	{"id": -900101, "type": "commercial", "kind": "big", "levels": 1, "name": "", "h": 0.0,
		"pts": [[7947.0, -5762.5], [7965.7, -5769.7], [7971.6, -5754.3], [7952.9, -5747.1]]},
	# Pieni omakotitalo (n. 10 × 10 m) Käpytien mutkassa, nykyään metsää.
	{"id": -900102, "type": "house", "kind": "house", "levels": 1, "name": "", "h": 0.0,
		"pts": [[7989.4, -5954.0], [7996.1, -5946.1], [7988.8, -5939.8], [7982.1, -5947.7]]},
	# Vuoden 1947 talo (rekisteri: 2 kerrosta, 60 m²), punertava harjakatto; kartat 1996 ja 2012.
	{"id": -900103, "type": "house", "kind": "house", "levels": 1, "name": "", "h": 7.1, "ez": 130.6, "rz": 133.5,
		"lroof": "gable", "lrd": [0.454, 0.891], "rc": [0.592, 0.363, 0.289],
		"pts": [[7598.8, -5541.8], [7607.0, -5546.0], [7610.8, -5538.6], [7602.5, -5534.4]]},
	# Koulukeskuksen toinen talo (V-83), purettu vuoden 2012 koulun tieltä: kaksikerroksinen pohjoissiipi ja matala
	# eteläsiipi, vaaleat peltiset harjakatot; kartat 1996 ja 2012 (julkinen rakennus).
	{"id": -900104, "type": "school", "kind": "big", "levels": 2, "name": "", "h": 7.3, "ez": 136.7, "rz": 137.5,
		"lroof": "gable", "lrd": [-0.113, 0.994], "rc": [0.67, 0.738, 0.78],
		"pts": [[8009.9, -6305.6], [8022.8, -6304.2], [8019.5, -6275.2], [8006.6, -6276.6]]},
	{"id": -900105, "type": "school", "kind": "big", "levels": 1, "name": "", "h": 5.2, "ez": 134.2, "rz": 135.4,
		"lroof": "gable", "lrd": [-0.113, 0.994], "rc": [0.344, 0.425, 0.476],
		"pts": [[8002.1, -6288.4], [8014.9, -6287.0], [8010.2, -6246.3], [7997.4, -6247.8]]},
	# Ammattikoulun pihan varasto (L-muoto) ja sen pohjoispuolen vaja; kartta 1996 (ontto symboli = talousrakennus).
	{"id": -900106, "type": "warehouse", "kind": "big", "levels": 1, "name": "", "h": 3.9, "ez": 135.3, "rz": 136.4,
		"lroof": "gable", "lrd": [0.438, 0.899], "rc": [0.183, 0.205, 0.173],
		"pts": [[8759.9, -6145.6], [8767.9, -6149.5], [8775.8, -6133.3], [8767.8, -6129.4]]},
	{"id": -900107, "type": "warehouse", "kind": "big", "levels": 1, "name": "", "h": 4.9, "ez": 135.5, "rz": 137.4,
		"lroof": "gable", "lrd": [0.899, -0.438], "rc": [0.246, 0.285, 0.272],
		"pts": [[8771.3, -6142.4], [8793.0, -6153.0], [8797.0, -6144.7], [8775.4, -6134.2]]},
	{"id": -900108, "type": "shed", "kind": "shed", "levels": 1, "name": "", "h": 3.2, "ez": 134.9, "rz": 135.5,
		"lroof": "gable", "lrd": [0.899, -0.438], "rc": [0.255, 0.311, 0.216],
		"pts": [[8782.6, -6163.2], [8793.4, -6168.4], [8796.0, -6163.0], [8785.2, -6157.8]]},
	# Rantavaja Uiton lahden itärannalla; kartat 1996 ja 2012 (ontto symboli).
	{"id": -900109, "type": "shed", "kind": "shed", "levels": 1, "name": "", "h": 5.3, "ez": 127.2, "rz": 129.7,
		"lroof": "gable", "lrd": [0.891, -0.454], "rc": [0.186, 0.259, 0.229],
		"pts": [[7554.4, -5511.9], [7562.6, -5516.1], [7566.0, -5509.3], [7557.8, -5505.2]]},
	# Iso vanha talo mäntyjen keskellä torin eteläpuolella, tumma harjakatto; kartta 2012 (liike- tai julkinen rakennus).
	{"id": -900110, "type": "house", "kind": "house", "levels": 2, "name": "", "h": 8.0, "ez": 137.6, "rz": 140.3,
		"lroof": "gable", "lrd": [0.819, -0.574], "rc": [0.165, 0.137, 0.091],
		"pts": [[8143.0, -6044.1], [8156.9, -6053.8], [8163.1, -6044.7], [8149.2, -6035.0]]},
]
## OSM:n talo 827456101 on enää eteläosa: pohjoisosa (20 m) näkyy ortokuvassa 2010, laserissa 2011 ja kartoissa 1996 ja 2012
## (2012: harmaa = tuotanto- tai varastorakennus). Pohja jatketaan pohjoiseen samassa linjassa (V-99).
const TALO_101 := 827456101
const TALO_101_PTS := [[8143.74, -6244.4], [8157.18, -6243.0], [8151.83, -6191.41], [8138.38, -6192.8]]
const HOTEL_ID := 225699572
## Pinnat ajettaessa: nopeuskerroin ja töyssyt.
const SURF := {
	FOREST: {"speed": 0.35, "bump": 0.08}, FIELD: {"speed": 0.55, "bump": 0.05}, BOG: {"speed": 0.25, "bump": 0.06},
	WATER: {"speed": 0.15, "bump": 0.0}, YARD: {"speed": 0.8, "bump": 0.02}, SHOULDER: {"speed": 0.85, "bump": 0.03},
	ROAD: {"speed": 1.0, "bump": 0.0}, RAIL: {"speed": 0.6, "bump": 0.1},
}

var data := {}
var road: Array = []        # [x, y, z, s_real, half_w, gravel, bridge]
var road_names: Array = []
var k := 6.0
var real_total := 11583.0
## V-58: Neittävän ajossa laskettu s (uusi pihatie, _mokki_yard_road) miinus leivottu s rajalla B (noin 16 m). Leivottu s on
## sama reittimatka kuin Vaalan 1:1-datassa (vanha pihatie), joten Vaalan s + pihatie_ero = matka mökiltä (mopo_trip.gd).
var pihatie_ero := 0.0
var _lava_kyltti: Node3D  # testikuva
var siitari := Vector2.ZERO  # ravintolan keskipiste (paikallinen)
var siitari_door := Vector3.ZERO
var siitari_park := Vector3.ZERO
var siitari_yaw := 0.0       # ovelta ulos
var water_level := 118.0
var built := false
## Mopo parkissa mökin takana kuten mökillä (paikallinen) ja sen suunta: mopomatka alkaa tästä.
var mokki_mopo := Vector3.ZERO
var mokki_mopo_yaw := 0.0

var _nx := 0
var _nz := 0
var _x0 := 0.0
var _z0 := 0.0
var _cell := 4.0
var _h := PackedFloat32Array()
var _codes := PackedByteArray()
var _fnx := 0
var _fnz := 0
var _fx0 := 0.0
var _fz0 := 0.0
var _fcell := 32.0
var _far := PackedFloat32Array()
var kauko: Array = []  # kaukomaaston verkot: ralli piilottaa ne, kun kartan jatko on näkyvissä (ralli_maailma.gd)
var _road_grid := {}  # ruutu (20 m) -> näytteiden indeksit
## Rakennukset yhdistettyinä meshinä (verteksiväreillä) ja ikkunat MultiMeshinä: satoja taloja vähin piirroin.
var _walls: SurfaceTool
var _roofs: SurfaceTool
var _win_frames: Array[Transform3D] = []
var _bld_polys: Array[PackedVector2Array] = []  # rakennusten pohjat (törmäys): ajoalueesta pois (_build_drive_mask)


## Kaksi karttaa (docs/kehitys.md "Kaksi karttaa: Neittävä ja Vaala"): sama kehys, kaksi instanssia (mopo_trip.gd).
## "neittava" = mökin leivonta ja oikea Neittävä rajalle B asti, ei Vaalan sisältöä; "vaala" = Vaalan aineisto ilman
## mökin leivontaa ja järviseutua; "" = vanha yhteinen maailma (testit, jotka luovat Vaalan suoraan).
var alue := ""
## Neittävän itäraja B Neittäväntiellä (karttakehys) ja ylityksen suunta itään (mitattu OSM:stä: kartta.json 5107824).
## B on 50 m Keisarintien risteyksen (-66, -422) itäpuolella eli noin 65 m Uutelanperäntien risteyksestä (-79, -416): ensimmäinen
## kohta, jossa mökiltä tullut on kääntynyt Vaalaan päin (Neittäväntien länsihaara vie Nuojuankoskelle, Keskimmäiselle ja
## Salmisille). Viiva on lyhyt (RAJA_B_HALF), koska Keisarintie kulkee 36 m etelämpänä ja ylittäisi pidemmän viivan.
const RAJA_B := Vector2(-20.0, -442.0)
const RAJA_B_DIR := Vector2(0.915, -0.403)
const RAJA_B_HALF := 22.0
## Varaviiva itäkäytävässä (entinen B): Neittäväntielle B:n itäpuolelle pääsee myös Keskimmäisentieltä polkua (159, -521)
## pitkin tai metsän kautta; käytävän päässä ylitys vie silti Vaalaan. Data (vaala_bake.py NEITTAVA_B) on leivottu tänne asti.
const RAJA_B_KAYTAVA := Vector2(600.0, -714.0)
## V-57: polun risteyksen (159, -521) itäpuoli Neittäväntiellä. Tästä itään päätielle (RAJA_B_TIE_M:n päähän) mopolla tulo
## laukaisee rajan heti (mopo_trip.gd _b_takana): polulta, metsästä ja käytävän metsäteiltä ei ajeta varaviivalle asti.
const RAJA_B_POLKU := Vector2(175.0, -528.0)
const RAJA_B_TIE_M := 12.0
## Neittävän päätien katkaisukohta Neittäväntiellä (OSM 5107824 kulkee tästä; vanhassa tiivistetyssä datassa lavan risteys J):
## _trim_to_neittava jatkaa tien tästä OSM-viivaa pitkin rajan B yli.
const LAVAN_RISTEYS := Vector2(362.35, -609.52)
## Tämän kartan lavan risteys J: 1:1-datassa tie.json "risteys_j" (OSM 178199687), muuten LAVAN_RISTEYS.
var risteys := LAVAN_RISTEYS
## Datatiedostot (alue "vaala": 1:1-kartta YKSI_DIR:ssä).
var tie_path := TIE
var maasto_path := MAASTO
var trees_path := TREES
var forest: Node3D  # laserpuut (forest.gd, _build_trees): välianimaatioiden rajaus kysyy rungot (trunks_near)
## 1:1-data (Vaalan kartta): ei keksittyjä siirtoja (hotelli, Siitari) eikä isojen pohjien kutistusta.
var yksi := false
var _omat_pihat: Array = []  # kuvien mukaan tehdyt pihat (_lot_poly), _drop_lots ei poista niitä
var _sora_parkit: Array = []  # data.parkings-monikulmiot, jotka piirretään sorana (amiksen piha)
var amis := {}  # ammattikoulun auto-osaston piha: {root, gy} (vaala_amis.gd build), tyhjä muilla alueilla


func _init(p_alue := "") -> void:
	Ajastus.alku()
	alue = p_alue
	if alue == "vaala":
		tie_path = YKSI_DIR + "tie.json"
		maasto_path = YKSI_DIR + "maasto.bin"
		trees_path = YKSI_DIR + "puut.bin"
	data = JSON.parse_string(FileAccess.get_file_as_string(tie_path))
	Ajastus.osa("kartta %s: tie.json" % alue)
	yksi = data.get("yksi_kohteet", false)
	if MYOHEMMAT_IDS.has(alue):  # pois datasta, jotta ne puuttuvat myös minikartalta
		var pois: Array = MYOHEMMAT_IDS[alue]
		data.buildings = data.buildings.filter(func(bd: Dictionary) -> bool: return not int(bd.id) in pois)
	if yksi:
		_drop_ylaaste_paths()
		_drop_kaleva_aisle()
		for pb: Dictionary in PURETUT:
			data.buildings.append(pb.duplicate(true))
	if yksi and alue == "vaala":
		# Ammattikoulun auto-osaston piha (#104, vaala_amis.gd): Teollisuustien pätkä ja sorakenttä pajan edessä.
		VaalaAmis.lisaa_tie(data)
		for bd in data.buildings:
			if int(bd.id) == TALO_101:
				bd.pts = TALO_101_PTS.duplicate(true)
				bd.type = "industrial"
		for bd in data.buildings:  # paja on laserissa 2011 ja 2022 harjakattoinen (räystäs 3,9 m, harja 5,4 m), tie.json sanoi tasakatto (V-154)
			if int(bd.id) == VaalaAmis.TALO_B:
				bd.lroof = "gable"
				bd.ez = 138.1
				bd.rz = 139.4
		_sora_parkit.append(VaalaAmis.piha_poly(data))
		data.parkings.append(_sora_parkit[-1])
		_level_river_bridge()
	if data.has("risteys_j"):
		risteys = Vector2(data.risteys_j[0], data.risteys_j[1])
	road = data.road
	Ajastus.osa("kartta %s: korjaukset" % alue)
	_liita_sivutiet()
	Ajastus.osa("kartta %s: sivuteiden liitos" % alue)
	road_names = data.road_names
	k = data.k
	real_total = data.real_total
	siitari = Vector2(data.siitari[0], data.siitari[1])
	water_level = data.water_level
	var ast0 = data.get("keskusta", {}).get("asema")
	if ast0 != null and ast0.get("id") != null:
		station_id = int(ast0.id)
	var f := FileAccess.open(maasto_path, FileAccess.READ)
	_nx = f.get_32()
	_nz = f.get_32()
	_x0 = f.get_float()
	_z0 = f.get_float()
	_cell = f.get_float()
	_h = f.get_buffer(_nx * _nz * 4).to_float32_array()
	_codes = f.get_buffer(_nx * _nz)
	if yksi and alue == "vaala":
		_drop_vesipolut()
	_fnx = f.get_32()
	_fnz = f.get_32()
	_fx0 = f.get_float()
	_fz0 = f.get_float()
	_fcell = f.get_float()
	_far = f.get_buffer(_fnx * _fnz * 4).to_float32_array()
	if f.get_buffer(4) == "RAN1".to_ascii_buffer():
		_lue_rannat(f)
	if yksi and alue == "vaala":
		Aallonmurtaja.maasto_pois(self, WATER)
	for i in road.size():
		var key := Vector2i(floori(road[i][0] / 20.0), floori(road[i][2] / 20.0))
		if not _road_grid.has(key):
			_road_grid[key] = []
		_road_grid[key].append(i)
	Ajastus.osa("kartta %s: maasto.bin" % alue)
	if not yksi:
		_move_hotel()
	if alue != "vaala":
		_mokki_yard_road()
		Ajastus.osa("kartta %s: mökin pihatie" % alue)
		_patch_mokki_ground()
		Ajastus.osa("kartta %s: mökin maasto" % alue)
	if alue == "neittava":
		_trim_to_neittava()
		Ajastus.osa("kartta %s: rajaus" % alue)
		_grade_neittava_road()
		Ajastus.osa("kartta %s: päätien tasaus" % alue)


## Mökin pihasta lähtevä tie: leivottu reitti (vaala_bake.py --neittava, reitin lähde) lähtee pihasta suoraan koilliseen
## metsän läpi Uutelanperäntielle, mutta oikea tie kulkee pihasta pohjoiseen Pekan auton itäpuolelta OSM:n Kaisuantielle
## (656000119) ja sitä itään Uutelanperäntien risteykseen. Tämä korjattiin ennen dataan (tools/vanhat/vaala_mokkitie.py,
## commit 7876528), ja 1:1-uudelleenleivonta (052c08d) toi vanhan tien takaisin; siksi alku rakennetaan nyt tässä OSM-viivoista
## joka latauksessa. Näytteet 0...j-1 korvataan (määrä säilyy, välimatka ~2,7 m), j = reitin näyte Uutelanperäntiellä
## (49, -54), ja vanhan tien maastokoodit (tie, piennar) metsäksi, paitsi pihassa ja mökin OSM-teillä.
const MOKKITIE_JOIN := Vector2(49.0, -54.0)
const KAISUA_JOIN := Vector2(59.0, -26.0)  # OSM: Kaisuantien ja Uutelanperäntien risteys
const MOKKITIE_CORNER := 10.0  # risteyksen pyöristys kumpaakin tietä pitkin


func _mokki_yard_road() -> void:
	var M: GDScript = load(MOKKI_PATH)
	var j := 0
	for i in road.size():
		if Vector2(road[i][0], road[i][2]).distance_to(MOKKITIE_JOIN) < Vector2(road[j][0], road[j][2]).distance_to(MOKKITIE_JOIN):
			j = i
	if j < 4 or Vector2(road[j][0], road[j][2]).distance_to(MOKKITIE_JOIN) > 3.0:
		return
	var kaisua := PackedVector2Array()
	var uutela := PackedVector2Array()
	var others: Array[PackedVector2Array] = []
	for r in M.map_data().roads:
		var pts := PackedVector2Array()
		for q: Vector2 in r.pts:
			pts.append(M.to_map2(q))
		var near := INF
		for q in pts:
			near = minf(near, q.distance_to(KAISUA_JOIN))
		if r.name == "Kaisuantie" and near < 2.0:
			kaisua = pts
		elif r.name == "Uutelanperäntie" and near < 2.0:
			uutela = pts
		others.append(pts)
	if kaisua.size() < 2 or uutela.size() < 2:
		push_warning("Mökin tie: Kaisuantie tai Uutelanperäntie puuttuu mökin kartasta")
		return
	if kaisua[0].distance_to(KAISUA_JOIN) < kaisua[kaisua.size() - 1].distance_to(KAISUA_JOIN):
		kaisua.reverse()  # lännestä risteykseen
	var ju := 0
	for k in uutela.size():
		if uutela[k].distance_to(KAISUA_JOIN) < uutela[ju].distance_to(KAISUA_JOIN):
			ju = k
	var north := PackedVector2Array([uutela[ju]])  # risteyksestä pohjoiseen (z pienenee)
	var step := -1 if ju > 0 and uutela[ju - 1].y < uutela[ju].y else 1
	var k2 := ju + step
	while k2 >= 0 and k2 < uutela.size():
		north.append(uutela[k2])
		k2 += step
	# Pihatie: mopon paikalta pohjoiseen auton itäpuolelta (auto paikallisessa (-9,6; -28)) Kaisuantielle.
	var path := PackedVector2Array()
	for q in [Vector2(-1.2, -8.0), Vector2(-1.5, -14.0), Vector2(-2.5, -22.0), Vector2(-3.5, -29.0)]:
		path.append(M.to_map2(q))
	var end := path[path.size() - 1]
	var seg := 0
	var meet := kaisua[0]
	for k in kaisua.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(end, kaisua[k], kaisua[k + 1])
		if q.distance_to(end) < meet.distance_to(end):
			meet = q
			seg = k
	var east := PackedVector2Array([meet])
	for k in range(seg + 1, kaisua.size()):
		east.append(kaisua[k])
	var p_in := _poly_at(east, _poly_len(east) - MOKKITIE_CORNER)
	var p_out := _poly_at(north, MOKKITIE_CORNER)
	var east_len := _poly_len(east) - MOKKITIE_CORNER
	var acc := 0.0
	for k in east.size():
		if k > 0:
			acc += east[k - 1].distance_to(east[k])
		if acc < east_len:
			path.append(east[k])
	path.append(p_in)
	for c in range(1, 9):
		var t := c / 8.0
		path.append(p_in * (1 - t) * (1 - t) + KAISUA_JOIN * 2.0 * (1 - t) * t + p_out * t * t)
	path.append(Vector2(road[j][0], road[j][2]))
	var clean := PackedVector2Array([path[0]])
	for q in path:
		if q.distance_to(clean[clean.size() - 1]) > 0.3:
			clean.append(q)
	var total := _poly_len(clean)
	var old: Array = road.slice(0, j)
	var jn_i := 0
	for i in j:
		var p := _poly_at(clean, total * i / j)
		var row: Array = (road[mini(i, j - 1)] as Array).duplicate()
		row[0] = p.x
		row[2] = p.y
		road[i] = row
		if p.distance_to(KAISUA_JOIN) < Vector2(road[jn_i][0], road[jn_i][2]).distance_to(KAISUA_JOIN):
			jn_i = i
	for i in j:
		road_names[i] = "Kaisuantie" if i < jn_i else "Uutelanperäntie"
		road[i][4] = 2.2 if i < jn_i else road[j][4]
	data.road = road
	data.road_names = road_names
	# Vanhan tien maastokoodit (tie, piennar ja leivonnan avoin tienvarsi FIELD) metsäksi; pihan soikio ja mökin OSM-tiet
	# ennallaan, mökin oikeat pellot palauttaa _patch_mokki_ground.
	var yard_c: Vector2 = M.to_map2(Vector2(-2.0, 6.0))
	var cleared := 0
	for jj in range(maxi(0, floori((-130.0 - _z0) / _cell)), mini(_nz, ceili((30.0 - _z0) / _cell))):
		for ii in range(maxi(0, floori((-30.0 - _x0) / _cell)), mini(_nx, ceili((100.0 - _x0) / _cell))):
			var q := jj * _nx + ii
			if _codes[q] != ROAD and _codes[q] != SHOULDER and _codes[q] != FIELD:
				continue
			var p := Vector2(_x0 + ii * _cell, _z0 + jj * _cell)
			var dg := INF
			for row in old:
				dg = minf(dg, p.distance_to(Vector2(row[0], row[2])))
			if dg > 9.0 or p.distance_to(yard_c) < 16.0:
				continue
			var keep := false
			for i in j + 12:
				if p.distance_to(Vector2(road[i][0], road[i][2])) < 6.5:
					keep = true
					break
			if not keep:
				for pts in others:
					for k in pts.size() - 1:
						if p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1])) < 5.0:
							keep = true
							break
					if keep:
						break
			if not keep:
				_codes[q] = FOREST
				cleared += 1
	_road_grid.clear()
	for i in road.size():
		var key := Vector2i(floori(road[i][0] / 20.0), floori(road[i][2] / 20.0))
		if not _road_grid.has(key):
			_road_grid[key] = []
		_road_grid[key].append(i)


static func _poly_len(pts: PackedVector2Array) -> float:
	var l := 0.0
	for k in pts.size() - 1:
		l += pts[k].distance_to(pts[k + 1])
	return l


## Piste polyviivalla kaarenpituudella t.
static func _poly_at(pts: PackedVector2Array, t: float) -> Vector2:
	for k in pts.size() - 1:
		var d := pts[k].distance_to(pts[k + 1])
		if t <= d or k == pts.size() - 2:
			return pts[k].lerp(pts[k + 1], clampf(t / d, 0.0, 1.0) if d > 0.0 else 0.0)
		t -= d
	return pts[pts.size() - 1]


## Neittävän päätie J:stä rajalle B: tie katkaistaan siihen, missä se vielä seuraa OSM:n Neittäväntietä (J:n edellä on
## liittymäkaari alikulkuun), ja jatketaan OSM-viivaa pitkin 2 m näyttein oikean alueen reunaan asti (B:n yli). Pääreitin
## nauha, nimet, ajoalue ja liikenne kulkevat siis rajalle asti (mökin OSM-nauha jää pois reitin kohdalta, mokki.gd _off_route).
func _extend_to_raja_b(M: GDScript, jn: int) -> int:
	var line := PackedVector2Array()
	for r in M.map_data().roads:
		if r.name != "Neittäväntie" or r.type not in ["tertiary", "secondary"]:
			continue
		var pts := PackedVector2Array()
		for q: Vector2 in r.pts:
			pts.append(M.to_map2(q))
		var near := INF
		for k in pts.size() - 1:
			near = minf(near, LAVAN_RISTEYS.distance_to(Geometry2D.get_closest_point_to_segment(LAVAN_RISTEYS, pts[k], pts[k + 1])))
		if near < 20.0:
			line = pts
			break
	if line.size() < 2:
		road = road.slice(0, jn)
		road_names = road_names.slice(0, jn)
		return jn
	if line[0].x > line[line.size() - 1].x:
		line.reverse()  # lännestä itään
	var dist := func(p: Vector2) -> float:
		var best := INF
		for k in line.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])))
		return best
	var cut := jn
	while cut > 1 and dist.call(Vector2(road[cut][0], road[cut][2])) > 1.0:
		cut -= 1
	var last: Array = road[cut]
	var a := Vector2(last[0], last[2])
	# Projektio viivalle: jana ja paikka, josta jatketaan itään.
	var seg := 0
	var bestd := INF
	var proj := a
	for k in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(a, line[k], line[k + 1])
		if a.distance_to(q) < bestd:
			bestd = a.distance_to(q)
			seg = k
			proj = q
	road = road.slice(0, cut + 1)
	road_names = road_names.slice(0, cut + 1)
	var pts := PackedVector2Array([proj])
	for k in range(seg + 1, line.size()):
		pts.append(line[k])
	var sv: float = last[3]
	var prev := a
	var carry := 2.0
	for k in pts.size() - 1:
		var p0 := pts[k]
		var p1 := pts[k + 1]
		var l := p0.distance_to(p1)
		var t := carry
		while t <= l:
			var p := p0.lerp(p1, t / l)
			if M.real_sd(p) > -2.0:
				return cut + 1  # oikean alueen reuna (B:n itäpuolella); vanhat näytteet < cut + 1
			sv += p.distance_to(prev)
			prev = p
			road.append([p.x, h(p.x, p.y), p.y, sv, last[4], 0, 0])
			road_names.append("Neittäväntie")
			t += 2.0
		carry = t - l
	return cut + 1


## Neittävän päätien maasto tasataan tielle: mökin korkeusmalli (2 m, ruudukossa 4 m) on tien kohdalla epätasainen,
## ja OSM-viiva kulkee paikoin metrin pari maaston tiepenkereen sivussa, joten maastoon sovitettu nauha kallistui
## (jopa 0,5 m reunasta reunaan) ja kulki kuopissa, joiden reunat olivat pientareen takana jopa 0,8 m tien yllä:
## tie näytti painuvan maan sisään. Tien profiili = poikkileikkauksen keskiarvon ja huipun keskiarvo, tasoitettuna
## pitkin tietä (±5 näytettä); maasto tien ja pientareen leveydeltä profiiliin ja siitä 4 m:n liukumalla omaansa.
## Mökin pihan ja Kaisuan tilan ympäristö jää ennalleen (mökin rakennukset ja auto ovat mökin omalla maastolla).
const GRADE_BLEND := 4.0


func _grade_neittava_road() -> void:
	var M: GDScript = load(MOKKI_PATH)
	var n := road.size()
	if n < 2:
		return
	var keep: Array = [[M.to_map2(M.COTTAGE_LOCAL), 45.0], [M.to_map2(Vector2(M.RIDE_LOCAL.x, M.RIDE_LOCAL.z)), 15.0]]
	for yd in M.KAISUA_YARD:
		keep.append([M.to_map2(yd[0]), float(yd[1]) + 12.0])
	var raw := PackedFloat32Array()
	for i in n:
		var c := Vector2(road[i][0], road[i][2])
		var d := Vector2(road[mini(i + 1, n - 1)][0] - road[maxi(i - 1, 0)][0], road[mini(i + 1, n - 1)][2] - road[maxi(i - 1, 0)][2])
		var nrm := d.normalized().orthogonal()
		var hw: float = float(road[i][4]) + 1.0
		var sum := 0.0
		var top := -INF
		var cnt := 0
		var off := -hw
		while off <= hw + 0.01:
			var y := h(c.x + nrm.x * off, c.y + nrm.y * off)
			sum += y
			top = maxf(top, y)
			cnt += 1
			off += 1.0
		raw.append(0.5 * (sum / cnt + top))
	var prof := PackedFloat32Array()
	for i in n:
		var s := 0.0
		var c := 0
		for k in range(maxi(i - 5, 0), mini(i + 6, n)):
			s += raw[k]
			c += 1
		prof.append(s / c)
	# Lähin tiejana jokaiselle käytävän ruudukkopisteelle: [etäisyys, profiilin korkeus, puolileveys].
	var best := {}
	for i in n - 1:
		var a := Vector2(road[i][0], road[i][2])
		var b := Vector2(road[i + 1][0], road[i + 1][2])
		var half: float = float(road[i][4]) + ROAD_SHOULDER
		var reach := half + GRADE_BLEND
		for j in range(maxi(floori((minf(a.y, b.y) - reach - _z0) / _cell), 0), mini(ceili((maxf(a.y, b.y) + reach - _z0) / _cell), _nz - 1) + 1):
			for ii in range(maxi(floori((minf(a.x, b.x) - reach - _x0) / _cell), 0), mini(ceili((maxf(a.x, b.x) + reach - _x0) / _cell), _nx - 1) + 1):
				var p := Vector2(_x0 + ii * _cell, _z0 + j * _cell)
				var cp := Geometry2D.get_closest_point_to_segment(p, a, b)
				var dist := p.distance_to(cp)
				if dist > reach:
					continue
				var q := j * _nx + ii
				if best.has(q) and best[q][0] <= dist:
					continue
				var t := clampf(cp.distance_to(a) / maxf(a.distance_to(b), 0.01), 0.0, 1.0)
				best[q] = [dist, lerpf(prof[i], prof[i + 1], t), half]
	for q: int in best:
		if _codes[q] == WATER:
			continue
		var e: Array = best[q]
		var p := Vector2(_x0 + (q % _nx) * _cell, _z0 + (q / _nx) * _cell)
		var w := 1.0 - smoothstep(float(e[2]), float(e[2]) + GRADE_BLEND, float(e[0]))
		for k in keep:
			w *= smoothstep(float(k[1]), float(k[1]) + 15.0, p.distance_to(k[0]))
		_h[q] = lerpf(_h[q], float(e[1]), w)
	for i in n:
		road[i][1] = h(road[i][0], road[i][2])


## Neittävän kartta: päätie katkaistaan lavan risteykseen J (siihen asti se kulkee oikeaa Neittäväntietä), ja Vaalan
## omat kohteet, talot, sivutiet, radat ja parkit oikean alueen ulkopuolelta pois. Vaalan tiet ja radat maastokoodeista
## metsäksi oikean alueen ulkopuolella ja itäkäytävässä (J:n itäpuolella tie on mökin OSM-tie, mokki.gd _build_shared_roads).
func _trim_to_neittava() -> void:
	var M: GDScript = load(MOKKI_PATH)
	var jn := 0
	var best := INF
	for i in road.size():
		var d := Vector2(road[i][0], road[i][2]).distance_to(LAVAN_RISTEYS)
		if d < best:
			best = d
			jn = i
	var cut := _extend_to_raja_b(M, jn)
	var ib := 0  # V-58: leivottu s rajalla B talteen ennen uudelleenlaskua (B:n kohdalla näytteet ennallaan)
	for i in road.size():
		if Vector2(road[i][0], road[i][2]).distance_squared_to(RAJA_B) < Vector2(road[ib][0], road[ib][2]).distance_squared_to(RAJA_B):
			ib = i
	var s_b0: float = road[ib][3]
	# Neittävän päätie on kokonaan 1:1 (mökki -> Uutelanperäntie -> Neittäväntie -> B): matka = pelin metrit.
	var acc := 0.0
	for i in road.size():
		if i > 0:
			acc += Vector2(road[i][0] - road[i - 1][0], road[i][2] - road[i - 1][2]).length()
		road[i][3] = acc
	real_total = acc
	pihatie_ero = float(road[ib][3]) - s_b0
	data.road = road
	data.road_names = road_names
	_road_grid.clear()
	for i in road.size():
		var key := Vector2i(floori(road[i][0] / 20.0), floori(road[i][2] / 20.0))
		if not _road_grid.has(key):
			_road_grid[key] = []
		_road_grid[key].append(i)
	var inside := func(pts: Array) -> bool:
		for q in pts:
			if M.real_sd(Vector2(q[0], q[1])) >= 0.0:
				return false
		return true
	data.buildings = data.buildings.filter(func(bd: Dictionary) -> bool: return inside.call(bd.pts))
	data.side_roads = []
	data.branches = []
	data.parkings = data.parkings.filter(func(p: Array) -> bool: return inside.call(p))
	data.bridges = data.bridges.filter(func(br: Array) -> bool: return int(br[1]) < cut)
	# Vuolijoentie on Vaalan kartassa: Neittävän päätie on J:hin asti Neittäväntietä (nimet ja kyltit).
	for i in road_names.size():
		if road_names[i] == "Vuolijoentie":
			road_names[i] = "Neittäväntie"
	data.signs = data.signs.filter(func(sg: Dictionary) -> bool: return int(sg.i) < cut and sg.kind == "street" and str(sg.get("text", "")) != "Vuolijoentie")  # km-kyltit olivat tiivistetyn tien
	data.s_b = INF  # ei Vaalan taajamamerkkiä eikä katuvaloja
	for key in ["lava", "satama", "uitto", "keskusta", "underpass", "underpass2", "alikulku2", "urheilutalo", "apteekki",
			"kunnantalo", "kmarket_ymparyra", "kirkkotie", "kadut", "torisiirto", "sahanranta"]:
		data.erase(key)
	siitari = Vector2(1e6, 1e6)  # ei Siitaria Neittävällä
	for j in _nz:
		for i in _nx:
			var q := j * _nx + i
			if _codes[q] != ROAD and _codes[q] != SHOULDER and _codes[q] != RAIL and _codes[q] != YARD:
				continue
			var p := Vector2(_x0 + i * _cell, _z0 + j * _cell)
			if M.real_sd(p) < 0.0 and p.x < 120.0:
				continue  # vanha oikea alue: mökin aineisto sellaisenaan
			if _codes[q] == YARD and M.real_sd(p) >= 0.0:
				continue  # pihat vain itäkäytävästä (Vaalan talot poistettu sieltä)
			var ni := nearest(Vector3(p.x, 0.0, p.y))
			if ni[0] >= 0 and ni[1] < float(road[ni[0]][4]) + 4.0:
				continue
			_codes[q] = FOREST


## Mökin ympäristö yhteisessä maailmassa: Vaalan maasto leivotaan mökin omaksi (MML:n 2 m korkeusmalli ja OSM:n
## järvet mokki.gd:stä) mökin kävelyalueella (WALK_R) ja liu'utetaan Vaalan omaan maastoon FADE metrin matkalla, jotta
## pihan rakennukset, laituri ja Likasen pinta (125,3 m) ovat oikealla korkeudella ja kävelijän maapinta täsmää niihin.
## Järven pohja on 1,2 m pinnan alla (_build_water piirtää pinnan pohja + 1,2), maankäyttökoodit seuraavat mökin vesiä.
const MOKKI_FADE := 40.0
## Rannan vesipisteet ovat tätä matalammassa (piste q -> nosto pohjasta, m), jotta maan ja veden leikkaus seuraa järven oikeaa
## rantaviivaa (_pehmenna_ranta). Vedenpinta kohdassa q = _h[q] + 1,2 - nosto (_vesipinta).
var _ranta_nosto := {}
var _murtaja_ruudut := {}  # ruutu -> maankäyttö ennen kuin aallonmurtaja.gd muutti sen vedeksi
var _nosto_ruudukko: Array = []  # ruudukko, jossa tiedoston nostot on annettu: [_nx, _x0, _z0] (ennen laajennusta)
## Maaston korkeusliukuma levenee tähän, kun reitti on kauempana (oikean alueen reunassa mökin korkeusmalli ja Vaalan
## maasto eroavat jopa 10 m: 40 m:n liukumasta tuli jyrkänne). Koodit (vesi, pelto) käyttävät silti MOKKI_FADE:a.
const MOKKI_FADE_WIDE := 160.0


## Mökin maaston leivonta vie GDScriptillä 2,5 s joka käynnistyksellä, mutta tulos riippuu vain syötteistä: maastoruudukko
## (_h, _codes), tiet ja haarat sekä mökin ja tämän skriptin lähteet. Tulos (ruudukko, mitat ja tien korkeudet) tallennetaan
## levyvälimuistiin (user://cache) ja ladataan, kun avain täsmää; muuten lasketaan ja tallennetaan.
func _patch_mokki_ground() -> void:
	var M: GDScript = load(MOKKI_PATH)
	_drop_vaala_things_in_real_area(M)
	var branches: Array = data.get("branches", [])
	var ckey := "v3/%d/%d/%d/%d/%d/%d/%d/%s/%s/%s" % [_nx, _nz, hash(_h), hash(_codes), hash(_ranta_nosto), hash(road), hash(branches),
		MeshBundle.lahde_md5(MOKKI_PATH), FileAccess.get_md5(M.DATA_PATH), MeshBundle.lahde_md5("res://scripts/vaala.gd")]
	var cname := "vaala_mokkimaasto_" + alue
	var c := MeshBundle.load_dict(cname, ckey)
	var road_y: PackedFloat32Array = c.get("road_y", PackedFloat32Array())
	var branch_y: PackedFloat32Array = c.get("branch_y", PackedFloat32Array())
	var n_branch := 0
	for br in branches:
		n_branch += (br.pts as Array).size()
	if not c.is_empty() and road_y.size() == road.size() and branch_y.size() == n_branch:
		if "--tarkista-mokkimaasto" in OS.get_cmdline_user_args():
			_tarkista_mokkimaasto(M, c)  # testi: välimuistin tulos = laskettu tulos
			return
		_h = c.h
		_codes = c.codes
		_nx = c.nx
		_nz = c.nz
		_x0 = c.x0
		_z0 = c.z0
		_ranta_nosto = c.nosto
		for i in road.size():
			road[i][1] = road_y[i]
		var bi := 0
		for br in branches:
			for pt in br.pts:
				pt[1] = branch_y[bi]
				bi += 1
		return
	_patch_mokki_ground_compute(M)
	road_y = PackedFloat32Array()
	for r in road:
		road_y.append(r[1])
	branch_y = PackedFloat32Array()
	for br in branches:
		for pt in br.pts:
			branch_y.append(pt[1])
	MeshBundle.save_dict(cname, ckey, {"h": _h, "codes": _codes, "nx": _nx, "nz": _nz, "x0": _x0, "z0": _z0,
		"road_y": road_y, "branch_y": branch_y, "nosto": _ranta_nosto})


## --tarkista-mokkimaasto: laskee leivonnan alkutilasta ja vertaa välimuistista ladattuun (ruudukko, mitat, tien ja haarojen korkeudet).
func _tarkista_mokkimaasto(M: GDScript, c: Dictionary) -> void:
	_patch_mokki_ground_compute(M)
	var same: bool = _h == c.h and _codes == c.codes and _nx == c.nx and _nz == c.nz and is_equal_approx(_x0, c.x0) and is_equal_approx(_z0, c.z0)
	var ry: PackedFloat32Array = c.road_y
	for i in road.size():
		if not is_equal_approx(float(road[i][1]), ry[i]):
			same = false
	var by: PackedFloat32Array = c.branch_y
	var bi := 0
	for br in data.get("branches", []):
		for pt in br.pts:
			if not is_equal_approx(float(pt[1]), by[bi]):
				same = false
			bi += 1
	print("MOKKIMAASTO välimuisti = laskettu: %s" % same)
	if not same:
		print("TESTI VIKA mökin maaston välimuisti ei vastaa laskettua")


func _patch_mokki_ground_compute(M: GDScript) -> void:
	var base: float = M._base()
	# Leivonta-alue: kävelyalueen ympyröiden yhteinen laatikko + liukuma.
	var lo := Vector2(INF, INF)
	var hi := -lo
	for z in M.WALK_ZONES:
		lo = lo.min(z[0] - Vector2.ONE * (float(z[1]) + MOKKI_FADE_WIDE))
		hi = hi.max(z[0] + Vector2.ONE * (float(z[1]) + MOKKI_FADE_WIDE))
	for r: Rect2 in M.REAL_RECTS:
		lo = lo.min(r.position - Vector2.ONE * MOKKI_FADE_WIDE)
		hi = hi.max(r.end + Vector2.ONE * MOKKI_FADE_WIDE)
	_pad_grid_west(lo.x)
	_pad_grid_north(lo.y)
	var i0 := maxi(0, floori((lo.x - _x0) / _cell))
	var i1 := mini(_nx - 1, ceili((hi.x - _x0) / _cell))
	var j0 := maxi(0, floori((lo.y - _z0) / _cell))
	var j1 := mini(_nz - 1, ceili((hi.y - _z0) / _cell))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var p := Vector2(_x0 + i * _cell, _z0 + j * _cell)
			var sd: float = M.real_sd(p)
			if sd >= MOKKI_FADE_WIDE:
				continue
			var wh := _fade_w(p, sd)
			var w := 1.0 - smoothstep(0.0, MOKKI_FADE, sd)
			var lp: Vector2 = M.to_local2(p)
			var wet: bool = M.water_at(lp.x, lp.y) >= 0 and sd < MOKKI_FADE
			var y: float = base + M.h(lp.x, lp.y) - (0.2 if wet else 0.0)
			var q := j * _nx + i
			_h[q] = lerpf(_h[q], y, wh)
			if w > 0.5:
				if wet:
					_codes[q] = WATER
				elif M.in_field(lp):
					_codes[q] = FIELD  # mökin OSM-pellot (Kaisuan tila): ei puita, pellon maankäyttö
				elif _codes[q] in [WATER, FOREST] and M.in_bog(lp):
					_codes[q] = BOG  # kävelyalueen suot (MML): hillamaat Likasen rannalla
				elif _codes[q] == WATER:
					_codes[q] = FOREST
	# Haarat (Neittäväntie) kulkevat mökin järvien ja lampien poikki: tie nostetaan penkereelle (korkeus = tien oma, koodi
	# piennar), muuten se hautautuu veden alle eikä ole ajettava. Ennen tien korkeuden sovitusta alla (se seuraa maastoa).
	for br in data.get("branches", []):
		var bpts: Array = br.pts
		for k in bpts.size() - 1:
			var a: Array = bpts[k]
			var b: Array = bpts[k + 1]
			if M.real_sd(Vector2(a[0], a[2])) >= MOKKI_FADE:
				continue
			for st in 2:
				var f := st / 2.0
				var cx: float = lerpf(a[0], b[0], f)
				var cz: float = lerpf(a[2], b[2], f)
				var cy: float = lerpf(a[1], b[1], f) - 0.12
				for dj in range(-2, 3):
					for di in range(-2, 3):
						var ci := roundi((cx - _x0) / _cell) + di
						var cj := roundi((cz - _z0) / _cell) + dj
						if ci < 0 or cj < 0 or ci >= _nx or cj >= _nz:
							continue
						var d := Vector2(_x0 + ci * _cell - cx, _z0 + cj * _cell - cz).length()
						if d > float(br.hw) + 3.0:
							continue
						var q := cj * _nx + ci
						if _h[q] < cy:
							_h[q] = lerpf(cy, _h[q], smoothstep(float(br.hw), float(br.hw) + 3.0, d))
							if d <= float(br.hw) + 1.0 and _codes[q] in [WATER, FOREST, BOG, FIELD]:
								_codes[q] = SHOULDER
	_pehmenna_ranta(M, Rect2i(i0, j0, i1 - i0 + 1, j1 - j0 + 1))
	# Tiet maastoon: tien korkeus seuraa leivottua maastoa samalla liu'ulla (muuten tie hautautuu tai leijuu).
	var fix := func(pt: Array) -> void:
		var q := Vector2(pt[0], pt[2])
		var sd: float = M.real_sd(q)
		if sd >= MOKKI_FADE_WIDE:
			return
		pt[1] = lerpf(float(pt[1]), h(q.x, q.y), _fade_w(q, sd))
	for r in road:
		fix.call(r)
	for br in data.get("branches", []):
		for pt in br.pts:
			fix.call(pt)


## Rantaviivan valmiiksi lasketut korkeudet (tools/kartta/vaala_rannat.py): vesipisteen pohjan nosto ja rantatöyrään lasku. Neittävän kartalla ruudukko laajenee
## ja mökin alue leivotaan uusiksi, joten siellä nostot lisätään vasta _pehmenna_rannassa.
func _lue_rannat(f: FileAccess) -> void:
	var n := f.get_32()
	var ind := f.get_buffer(n * 4).to_int32_array()
	var nosto := f.get_buffer(n * 4).to_float32_array()
	for i in n:
		if alue == "vaala":
			_h[ind[i]] += nosto[i]
		if alue != "vaala" or _codes[ind[i]] == WATER:
			_ranta_nosto[ind[i]] = nosto[i]
	_nosto_ruudukko = [_nx, _x0, _z0]


## Mökin järvien rantaviiva monikulmion mukaan: kun kaikki vesipisteet olivat 1,2 m syvällä, maa ja vesi leikkasivat aina kuivan pisteen
## vieressä ja ranta taittui sahalaitana ruudukon kulmissa. Rannan vesipiste nostetaan niin, että suora siitä kuivaan naapuriin
## leikkaa vedenpinnan monikulmion reunalla (keskiarvo naapureista). Kuivaan maahan ei kosketa: rannan esineet pysyvät maassa.
func _pehmenna_ranta(M: GDScript, alue_r: Rect2i) -> void:
	var valmiit := _ranta_nosto
	_ranta_nosto = {}
	for v: int in valmiit:  # muut järvet: nostot tiedostosta laajennettuun ruudukkoon
		var i := v % int(_nosto_ruudukko[0]) + roundi((float(_nosto_ruudukko[1]) - _x0) / _cell)
		var j := v / int(_nosto_ruudukko[0]) + roundi((float(_nosto_ruudukko[2]) - _z0) / _cell)
		var vp := Vector2(_x0 + i * _cell, _z0 + j * _cell)
		if M.real_sd(vp) <= 0.0:
			continue
		if _codes[j * _nx + i] == WATER:
			_ranta_nosto[j * _nx + i] = maxf(valmiit[v], 0.0)
		elif valmiit[v] < 0.0:  # rantatöyräs luiskaksi; mökin maastoon liukuvalla kaistalla vastaava osa
			_h[j * _nx + i] += float(valmiit[v]) * (1.0 - _fade_w(vp, M.real_sd(vp)))
	var naapurit := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 1)]  # kolmioiden sivut
	for j in range(maxi(alue_r.position.y, 1), mini(alue_r.end.y, _nz - 1)):
		for i in range(maxi(alue_r.position.x, 1), mini(alue_r.end.x, _nx - 1)):
			var q := j * _nx + i
			var p := Vector2(_x0 + i * _cell, _z0 + j * _cell)
			if _codes[q] != WATER or M.real_sd(p) > 0.0:
				continue
			var pinta := _h[q] + 1.2
			var summa := 0.0
			var n := 0
			for d: Vector2i in naapurit:
				var k := (j + d.y) * _nx + i + d.x
				if _codes[k] == WATER:
					continue
				var ala := 0.0  # vedessä
				var yla := 1.0  # kuivalla
				for _i in 7:
					var t := (ala + yla) / 2.0
					var lp: Vector2 = M.to_local2(p + Vector2(d) * _cell * t)
					if M.water_at(lp.x, lp.y) >= 0:
						ala = t
					else:
						yla = t
				summa += maxf(_h[k] - pinta, 0.05) * ala / maxf(1.0 - ala, 0.05)
				n += 1
			if n > 0:
				_ranta_nosto[q] = 1.2 - clampf(summa / n, 0.06, 1.2)
	for q: int in _ranta_nosto:
		_h[q] += _ranta_nosto[q]


## Vedenpinnan korkeus vesipisteessä q.
func _vesipinta(q: int) -> float:
	return _h[q] + 1.2 - float(_ranta_nosto.get(q, 0.0))


## Maaston liukuman paino reunan ulkopuolella (sd > 0): reitin lähellä 40 m (tien korkeudet on leivottu siihen), kauempana
## MOKKI_FADE_WIDE m, jotta korkeusmallien ero ei muodosta jyrkännettä.
var _fade_route_d := {}


func _fade_w(p: Vector2, sd: float) -> float:
	if sd <= 0.0:
		return 1.0
	var ck := Vector2i(floori(p.x / 20.0), floori(p.y / 20.0))
	if not _fade_route_d.has(ck):
		# Etäisyys reitin näytteisiin 20 m:n ruuduittain (reittiruudukkoa ei voi rakentaa vielä: pohjoistiet puuttuvat).
		var best := 1e9
		for dj in range(-9, 10):
			for di in range(-9, 10):
				for ri in _road_grid.get(Vector2i(ck.x + di, ck.y + dj), []):
					best = minf(best, Vector2(road[ri][0], road[ri][2]).distance_to(p))
		_fade_route_d[ck] = best
	var dr: float = _fade_route_d[ck]
	var f := lerpf(MOKKI_FADE, MOKKI_FADE_WIDE, smoothstep(40.0, 160.0, dr))
	return 1.0 - smoothstep(0.0, f, sd)


## 90-luvun yläaste (vaala_talot.gd _ylaaste, purettu 2012) seisoo paikalla, jossa OSM:ssä on nykyisen leikkipaikan
## kävelyteitä: ne kulkisivat koulun läpi (`aja.sh scene vaala_ajo --ajo=yhteys`). Kävelytiet katkaistaan koulun pohjan
## (osat u0, u1, v0, v1 kehyksessä x = 8020 + u, z = -6215 + v, sama kuin _ylaaste) ja 9 m:n reunan kohdalta (OSM:n leikkipaikan polut); alle 25 m pitkät jäännöspätkät pudotetaan (ne jäisivät irrallisiksi saarekkeiksi).
const YLAASTE_PARTS := [[36.5, 53.5, 5.0, 59.0], [6.0, 66.0, 33.5, 44.5], [52.5, 67.5, 15.0, 25.0], [34.6, 40.0, 17.0, 23.0]]
const YLAASTE_O := Vector2(8025.0, -6223.0)  # sama kuin vaala_talot.gd _ylaaste o (oli vanha 8020 / -6215: leikkaus 5 / 8 m sivussa)
const YLAASTE_PATHS := ["footway", "cycleway", "path", "pedestrian", "steps", "service"]  # service: leikkipaikan huoltotie kulki itäsiiven seinää pitkin (V-108)


## Oulujoen tiesilta (pisin silta) tasaiseksi: kansi laski länsipäästä itäpäähän 4,5 m ja itäpäässä tie nousi heti
## jyrkästi penkereelle, joten silta oli tien tason alla. Kansi nostetaan tasaiseksi länsipään tien korkeudelle
## (bake-aineiston länsipään ensimmäinen kansinäyte, 1,5 m ennen sillan alkua) ja jatketaan itäpäässä, kunnes
## tie itse nousee samalle tasolle (siltapilarit ja reunapalkit seuraavat data.bridgesin väliä).
const BRIDGE_LEAD := 2

func _level_river_bridge() -> void:
	var rd: Array = data.road
	var bi := -1
	var best := 0
	for q in data.bridges.size():
		var len_q := int(data.bridges[q][1]) - int(data.bridges[q][0])
		if len_q > best:
			best = len_q
			bi = q
	if bi < 0 or best < 20:
		return
	var i0 := int(data.bridges[bi][0]) - BRIDGE_LEAD
	var i1 := int(data.bridges[bi][1])
	var y0: float = rd[i0][1]
	var j := i1
	while j < rd.size() - 1 and float(rd[j][1]) < y0 - 0.1:
		j += 1
	for k2 in range(i0, j + 1):
		rd[k2][1] = y0
		rd[k2][6] = 1
	data.bridges[bi] = [i0, j]


## Kalevan liiketalon (Vaalantie 20) edessä OSM:ssä kulkee parkin ajokaista (service), joka piirtyisi omana katunaan
## parkin ja Vaalantien väliin. Katukuvassa 2009 siinä on parkin asfaltti ja nurmikaista (_kaleva_front): kaista pois.
const KALEVA_KAISTA := Vector2(8282.0, -6011.0)


func _drop_kaleva_aisle() -> void:
	data.side_roads = data.side_roads.filter(func(r: Dictionary) -> bool:
		if str(r.get("hw", "")) != "service" or r.pts.size() < 2:
			return true
		var c := Vector2.ZERO
		for q in r.pts:
			c += Vector2(q[0], q[1])
		return (c / float(r.pts.size())).distance_to(KALEVA_KAISTA) > 12.0)


func _drop_ylaaste_paths() -> void:
	var rects: Array[PackedVector2Array] = []
	for p: Array in YLAASTE_PARTS:
		var x0: float = YLAASTE_O.x + p[0] - 9.0
		var x1: float = YLAASTE_O.x + p[1] + 9.0
		var z0: float = YLAASTE_O.y + p[2] - 9.0
		var z1: float = YLAASTE_O.y + p[3] + 9.0
		rects.append(PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]))
	# Vuoden 2012 koulun pihatie kulkee koulukeskuksen toisen talon (PURETUT -900104 ja -900105) läpi: huoltotie poikki, ja
	# talon nurkkaa hipova kävelytie väistää 3 m:n päähän seinästä.
	var huolto: Array[PackedVector2Array] = []
	for pb: Dictionary in PURETUT:
		if pb.type == "school":
			huolto.append(Geometry2D.offset_polygon(PackedVector2Array(_pts_v2(pb.pts)), 3.0)[0])
	var out: Array = []
	var palat: Array = []
	for r in data.side_roads:
		if r.get("kind", "") != "road" or not str(r.get("hw", "")) in YLAASTE_PATHS:
			out.append(r)
			continue
		if r.hw != "service":
			for hp in huolto:
				for i in r.pts.size():
					var q := Vector2(r.pts[i][0], r.pts[i][1])
					if Geometry2D.is_point_in_polygon(q, hp):
						var paras := Vector2.INF
						for k in hp.size():
							var e := Geometry2D.get_closest_point_to_segment(q, hp[k], hp[(k + 1) % hp.size()])
							if e.distance_to(q) < paras.distance_to(q):
								paras = e
						r.pts[i][0] = paras.x
						r.pts[i][1] = paras.y
		var pieces: Array = [PackedVector2Array(_pts_v2(r.pts))]
		for rc: PackedVector2Array in rects + (huolto if r.hw == "service" else ([] as Array[PackedVector2Array])):
			var next: Array = []
			for pl: PackedVector2Array in pieces:
				next.append_array(Geometry2D.clip_polyline_with_polygon(pl, rc))
			pieces = next
		if pieces.size() == 1 and pieces[0].size() == r.pts.size():
			out.append(r)  # ei osunut pohjaan
			continue
		for pl: PackedVector2Array in pieces:
			if pl.size() < 2 or _polyline_len(pl) < 25.0:
				continue
			var nr: Dictionary = (r as Dictionary).duplicate()
			var arr: Array = []
			for q in pl:
				arr.append([snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
			nr.pts = arr
			out.append(nr)
			palat.append(nr)
	# Molemmat päät irti muista teistä (nekin jo leikattuina): polku näkyisi kartalla, mutta sille ei pääsisi mopolla (V-769).
	for pala: Dictionary in palat:
		if _irrallaan(pala, out):
			out.erase(pala)
	data.side_roads = out


## Metsätiet ja polut, joista yli puolet on järvessä tai joessa ilman siltaa (OSM:n talviura saareen, (7161, -5754) –
## (7156, -5908)): mopo pysähtyi rantaan ja kartalla tie kulki veden päällä (V-840).
func _drop_vesipolut() -> void:
	data.side_roads = data.side_roads.filter(func(r: Dictionary) -> bool:
		if r.get("kind", "") != "road" or not str(r.get("hw", "")) in ["track", "path", "footway"]:
			return true
		var n := 0
		for q: Array in r.pts:
			if code_at(q[0], q[1]) == WATER:
				n += 1
		return n * 2 < r.pts.size())


## Katkaistun tien pala ei kosketa kummastakaan päästä reittiä eikä muita teitä (tiet = sivutiet leikkauksen jälkeen).
func _irrallaan(pala: Dictionary, tiet: Array) -> bool:
	const LIITOS := 4.0
	for paa: Array in [pala.pts[0], pala.pts[-1]]:
		var q := Vector2(paa[0], paa[1])
		for i in range(1, data.road.size()):
			if Geometry2D.get_closest_point_to_segment(q, Vector2(data.road[i - 1][0], data.road[i - 1][2]), Vector2(data.road[i][0], data.road[i][2])).distance_to(q) < LIITOS + float(data.road[i][4]):
				return false
		for r: Dictionary in tiet:
			if is_same(r, pala) or r.get("kind", "") != "road":
				continue
			for i in range(1, r.pts.size()):
				if Geometry2D.get_closest_point_to_segment(q, Vector2(r.pts[i - 1][0], r.pts[i - 1][1]), Vector2(r.pts[i][0], r.pts[i][1])).distance_to(q) < LIITOS:
					return false
	return true


func _polyline_len(pl: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, pl.size()):
		l += pl[i].distance_to(pl[i - 1])
	return l


func _pts_v2(pts: Array) -> Array[Vector2]:
	var o: Array[Vector2] = []
	for q in pts:
		o.append(Vector2(q[0], q[1]))
	return o


## Oikealla alueella (REAL_RECTS, ei kävelyalueen ympyröissä) mökin aineisto on totuus: Vaalan aineiston loivennetut talot
## poistetaan (mokki.gd _build_neighbors(true) rakentaa oikeat) ja ratapätkät, jotka alkavat alueelta, katkaistaan.
func _drop_vaala_things_in_real_area(M: GDScript) -> void:
	var keep: Array = []
	for bd in data.buildings:
		var c := Vector2.ZERO
		for q in bd.pts:
			c += Vector2(q[0], q[1])
		c /= maxf(1.0, bd.pts.size())
		if M.real_sd(c) < 0.0 and M.zone_sd(c) >= 0.0:
			continue
		keep.append(bd)
	data.buildings = keep
	var roads: Array = []
	for r in data.side_roads:
		if r.kind == "rail" and r.pts.size() > 0 and M.real_sd(Vector2(r.pts[0][0], r.pts[0][1])) < 0.0 and M.zone_sd(Vector2(r.pts[0][0], r.pts[0][1])) >= 0.0:
			continue
		roads.append(r)
	data.side_roads = roads


## Tarkka maastoruudukko (maasto.bin) alkaa x -468:sta, mutta Kaisuan tilan pellot ulottuvat x -568:aan: ruudukkoa laajennetaan
## länteen min_x:ään asti. Uudet ruudut saavat korkeuden kaukoruudukosta (_far_h) ja koodin FOREST; _patch_mokki_ground
## leipoo ne sitten mökin omasta maastosta ja pelloista.
func _pad_grid_west(min_x: float) -> void:
	var k := ceili((_x0 - min_x) / _cell)
	if k <= 0:
		return
	var nx2 := _nx + k
	var x2 := _x0 - k * _cell
	var h2 := PackedFloat32Array()
	var c2 := PackedByteArray()
	for j in _nz:
		var row_h := PackedFloat32Array()
		row_h.resize(k)
		for i in k:
			row_h[i] = _far_h(x2 + i * _cell, _z0 + j * _cell)
		h2.append_array(row_h)
		h2.append_array(_h.slice(j * _nx, (j + 1) * _nx))
		var row_c := PackedByteArray()
		row_c.resize(k)
		row_c.fill(FOREST)
		c2.append_array(row_c)
		c2.append_array(_codes.slice(j * _nx, (j + 1) * _nx))
	_h = h2
	_codes = c2
	_nx = nx2
	_x0 = x2


## Maastoruudukko alkaa z -1756:sta, mutta oikea Neittävä (Keskimmäinen, laavu) ulottuu z -2200:aan: ruudukkoon lisätään rivejä
## pohjoiseen min_z:ään asti (korkeus kaukoruudukosta, koodi FOREST; _patch_mokki_ground leipoo ne mökin maastoksi).
func _pad_grid_north(min_z: float) -> void:
	var k := ceili((_z0 - min_z) / _cell)
	if k <= 0:
		return
	var h2 := PackedFloat32Array()
	h2.resize(k * _nx)
	for j in k:
		for i in _nx:
			h2[j * _nx + i] = _far_h(_x0 + i * _cell, _z0 - (k - j) * _cell)
	h2.append_array(_h)
	var c2 := PackedByteArray()
	c2.resize(k * _nx)
	c2.fill(FOREST)
	c2.append_array(_codes)
	_h = h2
	_codes = c2
	_nz += k
	_z0 -= k * _cell


## OSM:n ravintolan pohja koskettaa tietä (seinä 0–0,3 m kaistasta ja terassi tiellä): rakennus siirretään SIITARI_SHIFT metriä
## tiestä poispäin (tien vastakkaiselle sivulle ei). Hotelli johdetaan ravintolan pohjasta, joten se seuraa mukana.
const SIITARI_SHIFT := 6.0


func _move_siitari_back() -> void:
	var so := _siitari_obb()
	if so.is_empty():
		return
	var off: Vector2 = -(so.front as Vector2) * SIITARI_SHIFT
	for bd in data.buildings:
		if bd.id == SIITARI_ID:
			bd.pts = Array(bd.pts).map(func(q: Array) -> Array: return [q[0] + off.x, q[1] + off.y])
	_siitari_obb_cache = {}


## Hotelli Siitari omaksi rakennuksekseen ravintolan taakse (_hotel_pts) jo aineistossa, jotta kartat (minimap.gd,
## paper_map.gd) näyttävät sen samassa paikassa. Uuden pohjan alle jäävät OSM-talot pois.
func _move_hotel() -> void:
	_move_siitari_back()
	var hp := _hotel_pts()
	if hp.is_empty():
		return
	var grown := _hotel_pts(4.0)
	var keep := []
	for bd in data.buildings:
		if bd.id == HOTEL_ID:
			bd.pts = Array(hp).map(func(q: Vector2) -> Array: return [q.x, q.y])
		elif bd.id != SIITARI_ID:
			var cen := Vector2.ZERO
			for q in bd.pts:
				cen += Vector2(q[0], q[1]) / bd.pts.size()
			if Geometry2D.is_point_in_polygon(cen, grown):
				continue
		keep.append(bd)
	data.buildings = keep


# --- Kyselyt (paikallinen kehys) --------------------------------------------------------------------------------

## Maan korkeus (tarkka ruudukko, sen ulkopuolella kaukomaasto).
func h(x: float, z: float) -> float:
	var fx := (x - _x0) / _cell
	var fz := (z - _z0) / _cell
	if fx < 0.0 or fz < 0.0 or fx > _nx - 1 or fz > _nz - 1:
		return _far_h(x, z)
	var i := mini(int(fx), _nx - 2)
	var j := mini(int(fz), _nz - 2)
	var u := fx - i
	var v := fz - j
	var q := j * _nx + i
	if u + v <= 1.0:
		return _h[q] + (_h[q + 1] - _h[q]) * u + (_h[q + _nx] - _h[q]) * v
	return _h[q + _nx + 1] + (_h[q + _nx] - _h[q + _nx + 1]) * (1.0 - u) + (_h[q + 1] - _h[q + _nx + 1]) * (1.0 - v)


func _far_h(x: float, z: float) -> float:
	var fx := clampf((x - _fx0) / _fcell, 0.0, _fnx - 1.001)
	var fz := clampf((z - _fz0) / _fcell, 0.0, _fnz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var q := j * _fnx + i
	return lerpf(lerpf(_far[q], _far[q + 1], u), lerpf(_far[q + _fnx], _far[q + _fnx + 1], u), v)


## Näkyvän veden pinta kohdassa (kartan kehys; _water_mesh: pinta ulottuu ruudun verran vesipisteistä), -INF = ei vettä. Sillan alla
## ruutu on kartassa tietä, vaikka maa on joen pohjassa: silloin lähimmän vesipisteen pinta 12 m:n säteeltä.
func vesi_pinta(x: float, z: float) -> float:
	var i := int(floorf((x - _x0) / _cell))
	var j := int(floorf((z - _z0) / _cell))
	if i < 3 or j < 3 or i >= _nx - 4 or j >= _nz - 4:
		return -INF
	var best := -INF
	for q: int in [j * _nx + i, j * _nx + i + 1, (j + 1) * _nx + i, (j + 1) * _nx + i + 1]:
		if _codes[q] == WATER:
			best = maxf(best, _vesipinta(q))
	if best > -INF or h(x, z) > water_level - 0.3:
		return best
	for dj in range(-3, 5):
		for di in range(-3, 5):
			var q := (j + dj) * _nx + i + di
			if _codes[q] == WATER:
				best = maxf(best, _vesipinta(q))
	return best


## Maankäyttö kohdassa (FOREST ... RAIL, OUTSIDE tarkan alueen ulkopuolella).
func code_at(x: float, z: float) -> int:
	var i := int(roundf((x - _x0) / _cell))
	var j := int(roundf((z - _z0) / _cell))
	if i < 0 or j < 0 or i >= _nx or j >= _nz:
		return OUTSIDE
	return _codes[j * _nx + i]


## Ajopinta kohdassa p: sillan kannella tie (maankäyttö kannen alla on vettä tai rantaa), asfaltoiduilla
## sivukaduilla, ympyrässä, torilla ja parkeissa tie, soraisilla sivuteillä piennar, muuten code_at.
func drive_code(p: Vector3) -> int:
	var ni := nearest(p)
	if ni[0] >= 0:
		var r: Array = road[ni[0]]
		if int(r[6]) == 1 and ni[1] < float(r[4]) + 1.7 and absf(p.y - float(r[1])) < 2.0:
			return ROAD
	var c := code_at(p.x, p.z)
	if c != ROAD and not _surf.is_empty():
		var i := int((p.x - _x0) / DRIVE_CELL)
		var j := int((p.z - _z0) / DRIVE_CELL)
		if i >= 0 and j >= 0 and i < _dnx and j < _dnz:
			match _surf[j * _dnx + i]:
				2:
					return ROAD
				1:
					return SHOULDER if c != WATER else c
	return c


## Järviseudun järven pinta kohdassa (lähimmän järven taso), -INF jos järveä ei ole lähellä.
func lake_level_at(x: float, z: float) -> float:
	var M: GDScript = load(MOKKI_PATH)
	if M.real_sd(Vector2(x, z)) < 0.0:
		var lp: Vector2 = M.to_local2(Vector2(x, z))
		var wi: int = M.water_at(lp.x, lp.y)
		if wi >= 0:
			return M.water_level(wi) + M._base()  # oikean alueen järvi: mökin aineiston pinta
	var best := INF
	var lvl := -INF
	for nl in data.get("north_lakes", []):
		var d := Vector2(x - float(nl.c[0]), z - float(nl.c[1])).length()
		if d < best and d < 250.0:
			best = d
			lvl = float(nl.level)
	return lvl


## Vedessä: maankäyttö vettä tai järviseudulla rannan matalikko järven pinnan alla (pinta piirtyy vesiruutujen
## päälle ruudun verran rannan yli, _build_water). Pelkkä pinnan alla oleva maa ei ole vettä: tiivistetyllä
## järviseudulla tiet kulkevat soiden ja notkojen kautta lähimmän järven pintaa alempana.
func wet(x: float, z: float, margin := 0.05) -> bool:
	if code_at(x, z) == WATER:
		return true
	if h(x, z) >= lake_level_at(x, z) + margin:
		return false
	for dz in [-_cell, 0.0, _cell]:
		for dx in [-_cell, 0.0, _cell]:
			if code_at(x + dx, z + dz) == WATER:
				return true
	return false


## Sivuteiden pinta ajoalueen ruudukossa: 0 = maasto, 1 = sora, 2 = asfaltti tai kiveys (_build_drive_mask).
var _surf := PackedByteArray()
var _surf_val := 0  # _drive_seg / _drive_poly merkitsevät myös pinnan, kun > 0


## Mopolla ajettava alue (DRIVE_CELL m ruudukko tarkan maaston päällä): reitti pientareineen, risteysten haarat,
## sivutiet ja polut, parkit, tori, lavan ajotie ja niitty, mökin piha ja ovien edustat. Mopo ei aja tämän
## ulkopuolella mopo ajaa maastossa (maasto_ok, pinnan mukainen vauhti SURF); auto pysyy tällä alueella.
const DRIVE_CELL := 2.0
const SURF_ESTE := 3  # _surf: rakennuksen pohja tai pieni este, maastossakaan ei ajeta (maasto_ok)
var _drive := PackedByteArray()
var _dnx := 0
var _dnz := 0


func drivable(x: float, z: float) -> bool:
	if _drive.is_empty():
		return true
	var i := int((x - _x0) / DRIVE_CELL)
	var j := int((z - _z0) / DRIVE_CELL)
	if i < 0 or j < 0 or i >= _dnx or j >= _dnz:
		return false
	return _drive[j * _dnx + i] != 0


## Mopolla ajettava kohta: ajoalue tai maasto (metsä, pelto, suo, piha), ei vesi, rakennus, pieni este (SURF_ESTE)
## eikä lavan aidattu piha. Kartan reunan yli ei ajeta.
func maasto_ok(x: float, z: float) -> bool:
	if _drive.is_empty():
		return true
	var i := int((x - _x0) / DRIVE_CELL)
	var j := int((z - _z0) / DRIVE_CELL)
	if i < 0 or j < 0 or i >= _dnx or j >= _dnz:
		return false
	var c := j * _dnx + i
	if _drive[c] != 0:
		return true
	if _surf[c] == SURF_ESTE or wet(x, z, 0.25):
		return false
	return not in_lava_yard(Vector3(x, 0, z))


func _drive_seg(a: Vector2, b: Vector2, r: float) -> void:
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(r, r)
	var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(r, r)
	var i0 := maxi(int((lo.x - _x0) / DRIVE_CELL), 0)
	var j0 := maxi(int((lo.y - _z0) / DRIVE_CELL), 0)
	var i1 := mini(int((hi.x - _x0) / DRIVE_CELL), _dnx - 1)
	var j1 := mini(int((hi.y - _z0) / DRIVE_CELL), _dnz - 1)
	var r2 := (r + DRIVE_CELL * 0.5) * (r + DRIVE_CELL * 0.5)
	for j in range(j0, j1 + 1):
		var cz := _z0 + (j + 0.5) * DRIVE_CELL
		for i in range(i0, i1 + 1):
			var c := Vector2(_x0 + (i + 0.5) * DRIVE_CELL, cz)
			if c.distance_squared_to(Geometry2D.get_closest_point_to_segment(c, a, b)) <= r2:
				_drive[j * _dnx + i] = 1
				if _surf_val > 0 and _surf_val > _surf[j * _dnx + i]:
					_surf[j * _dnx + i] = _surf_val


func _drive_poly(pts: PackedVector2Array, grow: float) -> void:
	if pts.size() < 3:
		return
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	for j in range(maxi(int((lo.y - _z0) / DRIVE_CELL), 0), mini(int((hi.y - _z0) / DRIVE_CELL), _dnz - 1) + 1):
		for i in range(maxi(int((lo.x - _x0) / DRIVE_CELL), 0), mini(int((hi.x - _x0) / DRIVE_CELL), _dnx - 1) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(_x0 + (i + 0.5) * DRIVE_CELL, _z0 + (j + 0.5) * DRIVE_CELL), pts):
				_drive[j * _dnx + i] = 1
				if _surf_val > 0 and _surf_val > _surf[j * _dnx + i]:
					_surf[j * _dnx + i] = _surf_val
	for k in pts.size():
		_drive_seg(pts[k], pts[(k + 1) % pts.size()], grow)


func _drive_ellipse(c: Vector2, rx: float, rz: float) -> void:
	var pts := PackedVector2Array()
	for k in 24:
		pts.append(c + Vector2(cos(TAU * k / 24) * rx, sin(TAU * k / 24) * rz))
	_drive_poly(pts, 0.0)


## Saman istunnon uudelleenrakennukset (kohtauksen uudelleenlataus: päävalikko, uusi peli, lataus): kartan rakennus on
## siemennettyä ja siis joka kerta sama, joten ajoalue (0,23 s) ja makasiinin paikka lasketaan vain kerran.
static var _memo := {}


const DRIVE_CACHE_VERSION := 10  # nosta, kun _build_drive_mask_calc:n laskentatapa muuttuu


func _build_drive_mask() -> void:
	if _memo.has(alue + "/drive"):
		var m: Array = _memo[alue + "/drive"]
		_dnx = m[0]
		_dnz = m[1]
		_drive = (m[2] as PackedByteArray).duplicate()
		_surf = (m[3] as PackedByteArray).duplicate()
		return
	var args := OS.get_cmdline_user_args()
	var use_cache := not "--ei-valimuistia" in args
	var key := _drive_key()
	var t0 := Time.get_ticks_msec()
	var dc := MeshBundle.load_dict("vaala_ajo_" + alue, key) if use_cache else {}
	if dc.has("m"):
		var cm: Array = dc.m
		_dnx = cm[0]
		_dnz = cm[1]
		_drive = (cm[2] as PackedByteArray).duplicate()
		_surf = (cm[3] as PackedByteArray).duplicate()
		if B.diag():  # vain testiajoissa
			print("VAALA ajoalue välimuistista %d ms, tiiviste %d/%d" % [Time.get_ticks_msec() - t0, hash(_drive), hash(_surf)])
		if "--tarkista-ajomaski" in args:  # testi: välimuistin maski = laskettu maski (avain kattaa kaikki syötteet)
			var cd := _drive.duplicate()
			var cs := _surf.duplicate()
			_build_drive_mask_calc()
			if cd != _drive or cs != _surf:
				print("TESTI VIKA ajomaski: välimuistin maski poikkeaa lasketusta (avain ei kata jotain syötettä)")
	else:
		_build_drive_mask_calc()
		if use_cache:
			MeshBundle.save_dict("vaala_ajo_" + alue, key, {"m": [_dnx, _dnz, _drive, _surf]})
	_memo[alue + "/drive"] = [_dnx, _dnz, _drive.duplicate(), _surf.duplicate()]


## Ajomaskin välimuistiavain: kaikki syötteet, joista _build_drive_mask_calc riippuu (tiet, ovet, pysäkit, rakennusten
## pohjat, pihan viivat, mökin kehys, maasto ja rakennetun maailman laatikkoesteet). Puuttuva syöte = vanhentunut maski
## (mopo ajaa seinään), joten testi (lataus.gd) muuttaa syötteitä ja vertaa maskia ja avainta.
func _drive_key() -> String:
	var dkeys: Array = []
	for d: Dictionary in doors:
		dkeys.append([d.pos, d.get("walk", false)])
	var MokkiScript: GDScript = load(MOKKI_PATH)
	var ks: Dictionary = data.get("keskusta", {})
	var parts: Array = [
		[_nx, _nz, _x0, _z0, _cell, hash(_h), hash(_codes), water_level], hash(road),
		[hash(data.branches), hash(data.side_roads), hash(data.parkings), hash(ks.get("parking")), hash(ks.get("asema")),
			hash(data.get("lava")), hash(data.get("satama")), [] if data.get("lava", {}).is_empty() else [lavan_pohja(LAVA_PIHA), lava_piha(), LavanTalo.KOJUT]],
		[hash(north_roads), hash(north_areas), hash(dkeys), hash(_bld_polys), hash(_yard_lines)],
		[siitari_park, siitari_door, kmarket_door, atm_pos, lava_park, mokki_mopo],
		[MokkiScript.to_map2(Vector2(0, 0)), MokkiScript.to_map2(Vector2(1, 0)), MokkiScript.to_map2(Vector2(0, 1))],
		hash(_obstacle_polys()), hash(MokkiScript.map_data().roads), hash(MokkiScript.WALK_ZONES), hash(MokkiScript.REAL_RECTS), hash(road),
		# Puiden aineisto (_fill_notches jättää lovet runkojen kohdalle, V-15): tiedoston tiiviste vaihtaa avaimen, kun puut muuttuvat.
		MeshBundle.lahde_md5(trees_path),
		[Forest.TYVI_SIIRTO, Forest.TYVI_RAIVAUS],  # tyvien sovitus maastoon raivaa puita (forest.gd _ground_trees, V-247)
	]
	return "v%d/%d/%d" % [DRIVE_CACHE_VERSION, hash(parts), hash(str(parts))]


func _build_drive_mask_calc() -> void:
	var t0 := Time.get_ticks_msec()
	_dnx = int(_nx * _cell / DRIVE_CELL) + 1
	_dnz = int(_nz * _cell / DRIVE_CELL) + 1
	_drive.resize(_dnx * _dnz)
	_drive.fill(0)
	_surf.resize(_dnx * _dnz)
	_surf.fill(0)
	var MokkiScript: GDScript = load(MOKKI_PATH)
	for i in road.size() - 1:
		# Mökin kävelyalueella reitti on soratietä (Kaisuantie): ajopinta tie eikä metsä, vaikka maaston väri olisi muuta.
		_surf_val = 2 if MokkiScript.real_sd(Vector2(road[i][0], road[i][2])) < 0.0 else 0
		_drive_seg(Vector2(road[i][0], road[i][2]), Vector2(road[i + 1][0], road[i + 1][2]), float(road[i][4]) + 1.5)
	_surf_val = 0
	# Jyrkät mutkat ja risteysten käännökset leveämmiksi (kulman ulkopuolelle ei jää taskua, johon mopo juuttuu).
	for i in range(4, road.size() - 4):
		var turn := road_dir(i - 4).angle_to(road_dir(i + 4))
		if turn > 0.5:
			_drive_seg(Vector2(road[i][0], road[i][2]), Vector2(road[i][0], road[i][2]), float(road[i][4]) + 1.5 + minf(turn, 1.6) * 4.0)
	for br in data.branches:
		for k in br.pts.size() - 1:
			_drive_seg(Vector2(br.pts[k][0], br.pts[k][2]), Vector2(br.pts[k + 1][0], br.pts[k + 1][2]), float(br.hw) + 1.0)
	for r in data.side_roads:
		if r.kind == "rail" or r.pts.size() < 2:
			continue
		var style := _side_style(r)
		var half: float = style[1]
		# Pinta kuten piirrossa (_build_side_roads): asfaltti täyttä vauhtia, sora ja polut pientareen vauhtia.
		var paved: bool = style[0] in ["asphalt", "street"]
		_surf_val = 2 if paved else 1
		if r.name == "Vaalan tori":
			var tp := PackedVector2Array()
			for q in r.pts:
				tp.append(Vector2(q[0], q[1]))
			_surf_val = 2
			_drive_poly(tp, 1.0)
			_surf_val = 0
			continue
		for k in r.pts.size() - 1:
			# Reunan yli 0,6 m: tienvarren puut ovat vähintään 0,8 m reunasta (puut_teilta.py), runkoon ei ajeta.
			_drive_seg(Vector2(r.pts[k][0], r.pts[k][1]), Vector2(r.pts[k + 1][0], r.pts[k + 1][1]), half + 0.6)
		_surf_val = 0
	_drive_mokki_roads()
	_surf_val = 2  # parkit ja liikenneympyrä
	var polys: Array = data.parkings.duplicate()
	var ks: Dictionary = data.get("keskusta", {})
	if ks.get("parking") != null:
		polys.append(ks.parking)
	for poly in polys:
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(Vector2(q[0], q[1]))
		_drive_poly(pts, 1.0)
	var ast = data.get("keskusta", {}).get("asema")
	if ast != null and float(ast.roundabout.r) > 0.0:
		var rcen := Vector2(ast.roundabout.c[0], ast.roundabout.c[1])
		for k in 24:
			_drive_seg(rcen + Vector2.from_angle(TAU * k / 24) * (float(ast.roundabout.r) - 3.2),
				rcen + Vector2.from_angle(TAU * (k + 1) / 24) * (float(ast.roundabout.r) - 3.2), 4.2)
	_surf_val = 0
	if data.has("lava"):
		var lr: Array = data.lava.road
		for k in lr.size() - 1:
			_drive_seg(Vector2(lr[k][0], lr[k][1]), Vector2(lr[k + 1][0], lr[k + 1][1]), 3.5)
	if data.has("satama"):
		# Sataman parkki ja laiturin juuri (ovi "satama"): suorakaide parkin takaosasta laiturin juureen, sora.
		var sd: Dictionary = data.satama
		var sdir := Vector2(sd.dir[0], sd.dir[1])
		var ss := Vector2(sdir.y, -sdir.x)
		var sc := Vector2(sd.park[0], sd.park[1])
		var s0 := sc - sdir * float(sd.park_r[1])
		var s1 := Vector2(sd.x, sd.z) + sdir * 1.0
		var sw := float(sd.park_r[0]) * 0.8
		_surf_val = 2  # parkki asfalttia
		_drive_ellipse(sc, float(sd.park_r[0]), float(sd.park_r[1]))
		_surf_val = 1
		_drive_poly(PackedVector2Array([s0 - ss * sw, s0 + ss * sw, s1 + ss * 1.6, s1 - ss * 1.6]), 0.0)
		_surf_val = 0
	# Järviseudun tiet: Nuojuankoskentie Ranta-Rosvolle ja Salmiselle, soratie laavun ja tynnyrisaunan pihaan.
	var nbox := Rect2()
	for r in north_roads:
		var pts: PackedVector2Array = r.pts
		_surf_val = 2 if r.asphalt else 1
		for i in pts.size() - 1:
			_drive_seg(pts[i], pts[i + 1], float(r.half) + 0.6)
			nbox = Rect2(pts[i], Vector2.ZERO) if nbox.size == Vector2.ZERO and nbox.position == Vector2.ZERO else nbox.expand(pts[i])
	_surf_val = 0
	for poly in north_areas:
		_drive_poly(poly, 0.5)
		# Rantapihoista vesi pois: mopolla ei ajeta järveen.
		var bb := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			bb = bb.expand(v)
		bb = bb.grow(2.0)
		for j in range(maxi(int((bb.position.y - _z0) / DRIVE_CELL), 0), mini(int((bb.end.y - _z0) / DRIVE_CELL), _dnz - 1) + 1):
			for i in range(maxi(int((bb.position.x - _x0) / DRIVE_CELL), 0), mini(int((bb.end.x - _x0) / DRIVE_CELL), _dnx - 1) + 1):
				if code_at(_x0 + (i + 0.5) * DRIVE_CELL, _z0 + (j + 0.5) * DRIVE_CELL) == WATER:
					_drive[j * _dnx + i] = 0
	# Järviseudun järviin ei ajeta (tien levennys rannassa ulottuisi veteen): vesi ja pinnan alle jäävä matalikko
	# pois ajoalueesta.
	if nbox.size != Vector2.ZERO:
		nbox = nbox.grow(60.0)
		for j in range(maxi(int((nbox.position.y - _z0) / DRIVE_CELL), 0), mini(int((nbox.end.y - _z0) / DRIVE_CELL), _dnz - 1) + 1):
			for i in range(maxi(int((nbox.position.x - _x0) / DRIVE_CELL), 0), mini(int((nbox.end.x - _x0) / DRIVE_CELL), _dnx - 1) + 1):
				var cx := _x0 + (i + 0.5) * DRIVE_CELL
				var cz := _z0 + (j + 0.5) * DRIVE_CELL
				if wet(cx, cz, 0.35) and nearest(Vector3(cx, 0, cz))[1] > 12.0:
					_drive[j * _dnx + i] = 0
	# Mökin piha (hiekkasoikio) ja mopon parkkipaikka tielle asti.
	var yard := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24
		yard.append(MokkiScript.to_map2(Vector2(-2.0 + cos(a) * 19.0, 6.0 + sin(a) * 17.0)))
	_drive_poly(yard, 0.0)
	var mm := Vector2(mokki_mopo.x, mokki_mopo.z)
	_drive_seg(mm, mm, 4.0)
	_drive_seg(mm, Vector2(road[0][0], road[0][2]), 2.5)
	_fill_notches()
	_clear_buildings()
	# Ovien ja pysäköintipaikkojen edustat: ovelle ja sieltä lähimmälle tielle.
	var stops: Array[Vector3] = [siitari_park, siitari_door, kmarket_door, atm_pos, lava_park]
	for d in doors:
		if not d.get("walk", false) and not in_lava_yard(d.pos):  # rannoilla ja laiturilla ei ajeta veteen, lavan piha on kävelyaluetta
			stops.append(d.pos)
	for sp in stops:
		if sp == Vector3.ZERO:
			continue
		var p := Vector2(sp.x, sp.z)
		var near_drive := drivable(p.x, p.y)
		for k in 8:
			var q := p + Vector2.from_angle(TAU * k / 8) * 6.0
			near_drive = near_drive or drivable(q.x, q.y)
		if not near_drive:
			var ni := nearest(sp)
			if ni[0] >= 0 and ni[1] < 40.0:
				_drive_seg(p, Vector2(road[ni[0]][0], road[ni[0]][2]), 2.5)
		_drive_seg(p, p, 5.0)
	_carve_obstacles()
	_connect_stops(stops)
	_clear_buildings()  # ovien edustat eivät ulotu seinien sisään
	_clear_lava_yard()
	if B.diag():  # vain testiajoissa
		print("VAALA ajoalue %d ms, %.0f %% ruuduista, tiiviste %d/%d" % [Time.get_ticks_msec() - t0, 100.0 * _drive.count(1) / _drive.size(), hash(_drive), hash(_surf)])


## Mökin OSM-tiet kävelyalueella (kartalla ja maastossa näkyvät sora- ja metsätiet, pihatiet ja polut, mokki.gd
## _build_shared_roads) ovat kaikki ajettavia: Vaalan siistitty tieverkko ei sisällä niitä, joten ne merkitään tässä.
## Neittäväntie (asfaltti) mukana: se kulkee Kaisuantien päässä poikittain kävelyalueen länsiosassa (kolmas ympyrä). Vedessä ei ajeta.
func _drive_mokki_roads() -> void:
	var M: GDScript = load(MOKKI_PATH)
	for r in M.map_data().roads:  # _drive_seg vain korottaa pintaa, joten risteyksessä soratie ei peitä asfalttia
		var asphalt: bool = r.type in ["tertiary", "secondary"]  # Neittäväntie kävelyalueen länsiosassa: ajopinta tie
		_surf_val = 2 if asphalt else 1
		var half := 3.2 if asphalt else (2.6 if r.type == "unclassified" else (1.3 if r.type in ["path", "footway"] else 1.8))
		var pts: PackedVector2Array = r.pts
		for k in pts.size() - 1:
			var a: Vector2 = M.to_map2(pts[k])
			var b: Vector2 = M.to_map2(pts[k + 1])
			var segs := maxi(1, int(a.distance_to(b) / 2.0))
			for st in segs + 1:
				var p := a.lerp(b, float(st) / segs)
				if M.real_sd(p) < 0.0 and not wet(p.x, p.y, 0.2):
					_drive_seg(p, p, half + 0.6)
	# Kaisuan tilan piha (sorakenttä): mopolla pihaan asti.
	for yd in M.KAISUA_YARD:
		var yc: Vector2 = M.to_map2(yd[0])
		_drive_seg(yc, yc, float(yd[1]))
	_surf_val = 0


## Yhden ruudun lovet ajoalueen reunassa umpeen: ruutu, jonka molemmin puolin (pohjoinen ja etelä tai itä ja länsi) on
## ajoaluetta. Maalattujen teiden (_drive_seg) reunat jäävät rosoisiksi, ja lovi teki taskun, johon mopo pysähtyi nokka
## edellä: _keep_on_road katsoo liukusuunnan 1 m:n päästä, eikä se yllä naapuriruutuun (vaala_ajo kohde laituri,
## JUMI aseman itäpäädyssä, 1:1-data). Ajetaan ennen rakennusten ja esteiden poistoa, joten seinät ja esteet jäävät
## ajoalueen ulkopuolelle; vesi ja puunrungot (katupuut tien ja pyörätien välissä, mopo törmäsi) eivät täyty.
## Vain ajettavat ruudut käydään läpi (n. 1 % ruudukosta, PackedByteArray.find).
func _fill_notches() -> void:
	var fill := {}
	var n := _drive.size()
	var c := _drive.find(1)
	while c >= 0:
		for step in [1, _dnx]:
			var a: int = c + step
			var b: int = c + 2 * step
			if b < n and _drive[a] == 0 and _drive[b] == 1 and (step != 1 or b % _dnx > c % _dnx):
				var cx := _x0 + (a % _dnx + 0.5) * DRIVE_CELL
				var cz := _z0 + (a / _dnx + 0.5) * DRIVE_CELL
				if not wet(cx, cz, 0.2):
					fill[a] = true
		c = _drive.find(1, c + 1)
	# Runko (forest.gd: törmäyskapseli, kun puu on vähintään MIN_COLLIDE_H) alle 1,6 m ruudun keskeltä: lovi jää.
	for f in get_children():
		if f.get_script() != Forest:
			continue
		var fa: PackedFloat32Array = f.data_a
		for t in fa.size() / 4:
			if fa[t * 4 + 3] < Forest.MIN_COLLIDE_H or fa[t * 4 + 1] < -500.0:
				continue
			var tp := Vector2(fa[t * 4], fa[t * 4 + 2])
			var tc := _dcell(tp)
			if tc < 0:
				continue
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					var id: int = tc + dj * _dnx + di
					if fill.has(id) and Vector2(_x0 + (id % _dnx + 0.5) * DRIVE_CELL, _z0 + (id / _dnx + 0.5) * DRIVE_CELL).distance_to(tp) < 1.6:
						fill.erase(id)
	for a: int in fill:
		_drive[a] = 1


## Lavan aidan sisäpuoli on kävelyaluetta: autoja ja mopoja ei päästetä portista (parkki on aidan ulkopuolella, lava_park).
## in_lava_yard on aidan kahden viivan kulma, joten rajataan lavan niemelle (aidan kaakkoispuoli, x < lava.x + 83 m;
## vanhassa datassa x < 760).
func _clear_lava_yard() -> void:
	if _yard_lines.is_empty():
		return
	var x_max: float = float(data.get("lava", {}).get("x", 676.6)) + 83.4
	for j in range(maxi(int((_yard_lines[0][0].y - _z0) / DRIVE_CELL), 0), _dnz):
		for i in range(0, mini(int((x_max - _x0) / DRIVE_CELL), _dnx)):
			if _drive[j * _dnx + i] == 0:
				continue  # jo pois (ajoalue on ~1 % ruuduista): tulos sama, mutta in_lava_yard-kutsut jäävät väliin
			# Myös aidan päälle jäävät ruudut pois (jokin kulma pihalla): mopo pysähtyy aidan ulkopuolelle, ei portin suuhun.
			for o in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0)]:
				if in_lava_yard(Vector3(_x0 + (i + o.x) * DRIVE_CELL, 0, _z0 + (j + o.y) * DRIVE_CELL)):
					_drive[j * _dnx + i] = 0
					break


## Rakennusten sisään ei ajeta: pohja pois ajoalueesta, ettei mopo juutu seinään (reunaa vasten se liukuu).
func _clear_buildings() -> void:
	for poly in _bld_polys:
		var lo := poly[0]
		var hi := poly[0]
		for q in poly:
			lo = lo.min(q)
			hi = hi.max(q)
		for j in range(maxi(int((lo.y - _z0) / DRIVE_CELL), 0), mini(int((hi.y - _z0) / DRIVE_CELL), _dnz - 1) + 1):
			for i in range(maxi(int((lo.x - _x0) / DRIVE_CELL), 0), mini(int((hi.x - _x0) / DRIVE_CELL), _dnx - 1) + 1):
				if Geometry2D.is_point_in_polygon(Vector2(_x0 + (i + 0.5) * DRIVE_CELL, _z0 + (j + 0.5) * DRIVE_CELL), poly):
					_drive[j * _dnx + i] = 0
					_surf[j * _dnx + i] = SURF_ESTE  # maastoajossakaan ei sisään (maasto_ok)


## Pienet esteet (kojut, penkit, laavu, kyltit ja aidanpätkät) pois ajoalueelta: mopo liukuu niiden ohi reunaa
## pitkin eikä juutu niihin. Isot laatikot (rakennukset, lattiat, sillankannet) ja lavan portti jäävät.
func _carve_obstacles() -> void:
	for poly in _obstacle_polys():
		var lo := poly[0]
		var hi := poly[0]
		for q in poly:
			lo = lo.min(q)
			hi = hi.max(q)
		for j in range(maxi(int((lo.y - _z0) / DRIVE_CELL), 0), mini(int((hi.y - _z0) / DRIVE_CELL), _dnz - 1) + 1):
			for i in range(maxi(int((lo.x - _x0) / DRIVE_CELL), 0), mini(int((hi.x - _x0) / DRIVE_CELL), _dnx - 1) + 1):
				if Geometry2D.is_point_in_polygon(Vector2(_x0 + (i + 0.5) * DRIVE_CELL, _z0 + (j + 0.5) * DRIVE_CELL), poly):
					_drive[j * _dnx + i] = 0
					_surf[j * _dnx + i] = SURF_ESTE  # maastoajossakaan ei sisään (maasto_ok)


## Rakennetun maailman laatikkoesteiden (max 12 m, maan päällä) pohjat kasvatettuna: ajoalueesta pois.
func _obstacle_polys() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for body in find_children("*", "StaticBody3D", true, false):
		for cs in (body as Node).get_children():
			if not (cs is CollisionShape3D) or cs == _gate_block or not ((cs as CollisionShape3D).shape is BoxShape3D):
				continue
			var size: Vector3 = ((cs as CollisionShape3D).shape as BoxShape3D).size
			if maxf(size.x, size.z) > 12.0 or size.y < 0.5:
				continue
			var xf := Transform3D()
			var n: Node = cs
			while n != self and n != null:
				xf = (n as Node3D).transform * xf
				n = n.get_parent()
			if n == null:
				continue
			var gy := h(xf.origin.x, xf.origin.z)
			if xf.origin.y - size.y / 2.0 > gy + 1.2 or xf.origin.y + size.y / 2.0 < gy + 0.3:
				continue  # maan alla tai yläpuolella (kansi, katos)
			var poly := PackedVector2Array()
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				# Kasvatus puolella ruudulla: ohuetkin esteet (penkki, aidanpätkä) osuvat ruutujen keskipisteisiin.
				var q := xf * Vector3(c.x * (size.x / 2.0 + 0.4 + DRIVE_CELL * 0.5), 0, c.y * (size.z / 2.0 + 0.4 + DRIVE_CELL * 0.5))
				poly.append(Vector2(q.x, q.z))
			out.append(poly)
	return out


## Ovien edustat, joihin ei pääse tieverkosta (ajoalueen saareke rakennusten välissä): kapea ajoura lähimpään
## tieverkon ruutuun, jonka suora ei kulje rakennuksen läpi.
func _connect_stops(stops: Array) -> void:
	var mid: Array = road[road.size() / 2]  # reitin keskikohta on varmasti ajoaluetta (alku on mökin pihassa)
	var reach := _drive_flood(Vector2(mid[0], mid[2]))
	for sp in stops:
		if sp == Vector3.ZERO:
			continue
		var p := Vector2(sp.x, sp.z)
		var c := _dcell(p)
		if c >= 0 and reach[c] == 1:
			continue
		var best := Vector2.INF
		var steps := int(60.0 / DRIVE_CELL)
		var ci := c % _dnx
		var cj := c / _dnx
		for dj in range(-steps, steps + 1):
			for di in range(-steps, steps + 1):
				var i := ci + di
				var j := cj + dj
				if i < 0 or j < 0 or i >= _dnx or j >= _dnz or reach[j * _dnx + i] == 0:
					continue
				var q := Vector2(_x0 + (i + 0.5) * DRIVE_CELL, _z0 + (j + 0.5) * DRIVE_CELL)
				if q.distance_squared_to(p) < best.distance_squared_to(p) and not _hits_building(p, q):
					best = q
		if best != Vector2.INF:
			_drive_seg(p, best, 2.5)
		if best == Vector2.INF:
			push_warning("VAALA: ovelta %s ei löytynyt yhteyttä tieverkkoon" % p.round())


func _dcell(p: Vector2) -> int:
	var i := int((p.x - _x0) / DRIVE_CELL)
	var j := int((p.y - _z0) / DRIVE_CELL)
	return j * _dnx + i if i >= 0 and j >= 0 and i < _dnx and j < _dnz else -1


## Ajoalueen ruudut, joihin pääsee pisteestä (1 = tavoitettava).
func _drive_flood(from: Vector2) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(_drive.size())
	var c := _dcell(from)
	if c < 0 or _drive[c] == 0:
		return seen
	var stack := PackedInt32Array([c])
	seen[c] = 1
	while not stack.is_empty():
		var id := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		var i := id % _dnx
		for nb in [id - 1 if i > 0 else -1, id + 1 if i < _dnx - 1 else -1, id - _dnx, id + _dnx]:
			if nb >= 0 and nb < _drive.size() and _drive[nb] == 1 and seen[nb] == 0:
				seen[nb] = 1
				stack.append(nb)
	return seen


func _hits_building(a: Vector2, b: Vector2) -> bool:
	for poly in _bld_polys:
		if not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), poly).is_empty():
			return true
	return false


## Lähin tien näyte ja etäisyys siitä (vaakatasossa). [-1, INF], jos tie on yli 60 m päässä.
func nearest(p: Vector3) -> Array:
	var ci := floori(p.x / 20.0)
	var cj := floori(p.z / 20.0)
	var best := -1
	var bd := INF
	for dj in range(-3, 4):
		for di in range(-3, 4):
			for i in _road_grid.get(Vector2i(ci + di, cj + dj), []):
				var r: Array = road[i]
				var d := Vector2(p.x - r[0], p.z - r[2]).length()
				if d < bd:
					bd = d
					best = i
	return [best, bd]


func road_pos(i: int) -> Vector3:
	var r: Array = road[clampi(i, 0, road.size() - 1)]
	return Vector3(r[0], r[1], r[2])


func road_dir(i: int) -> Vector3:
	var a := road_pos(i - 1)
	var b := road_pos(i + 1)
	return Vector3(b.x - a.x, 0, b.z - a.z).normalized()


## Todellinen matka (m) tien alusta näytteen kohdalla.
func real_s(i: int) -> float:
	return road[clampi(i, 0, road.size() - 1)][3]


# --- Rakentaminen ---------------------------------------------------------------------------------------------

## Rakennusvaiheet [nimi latausruudulle, funktio] järjestyksessä.
func _build_steps() -> Array:
	var steps := _all_build_steps()
	if alue == "neittava":
		var skip := [_build_underpass, _tori_prep, _build_tori, _build_kunnantalo, _build_raitti, _build_talot, _build_amis, _build_patsaat, _build_kirkko, _build_apteekki,
			_build_urheilutalo, _build_station, _build_poliisi, _build_atm, _build_kmarket_yard, _build_lava, _build_satama,
			_build_uitto, _build_lintupaikka, _build_lava_pier, _build_ponkkari, _build_lava_grounds, _build_lamps, _build_street_details]
		return steps.filter(func(st: Array) -> bool: return not skip.has(st[1]))
	if alue == "vaala":
		var skip2 := [_plan_north, _build_mokki_yard, _build_north, _build_salminen_trees, _build_keisarintie]
		steps = steps.filter(func(st: Array) -> bool: return not skip2.has(st[1]))
		steps.push_front(["Maasto", _road_tree_clear])
		return steps
	return steps


func _all_build_steps() -> Array:
	return [["Maasto", _plan_north], ["Maasto", _build_terrain], ["Horisontti", _build_far], ["Tiet", _build_road],
		["Sillat", _build_bridges], ["Sivutiet", _build_side_roads], ["Alikulku", _build_underpass], ["Tori", _tori_prep],
		["Talot", _build_buildings], ["Parkit", _build_parkings], ["Tori", _build_tori], ["Tori", _build_ralli], ["Kunnantalo", _build_kunnantalo], ["Kylänraitti", _build_raitti], ["Julkiset talot", _build_talot], ["Amis", _build_amis], ["Patsaat", _build_patsaat],
		["Kirkko", _build_kirkko], ["Apteekki", _build_apteekki], ["Urheilutalo", _build_urheilutalo], ["Asema", _build_station], ["Poliisi", _build_poliisi],
		["Kyltit", _build_signs], ["Puut", _build_trees], ["Katuvalot", _build_lamps], ["Kadun varusteet", _build_street_details],
		["Pankkiautomaatti", _build_atm], ["K-Market", _build_kmarket_yard], ["Lava", _build_lava], ["Satama", _build_satama],
		["Uitto", _build_uitto], ["Lintupaikka", _build_lintupaikka], ["Keisarintie", _build_keisarintie], ["Lavan laituri", _build_lava_pier], ["Ponkkari", _build_ponkkari], ["Mökin piha", _build_mokki_yard],
		["Järviseutu", _build_north], ["Salmisen puut", _build_salminen_trees], ["Ajoalue", _build_drive_mask],
		["Puut", _raivaa_ajoalue], ["Lavan pihat", _build_lava_grounds], ["Yhdistetään", _merge_static_meshes]]


func ensure_built() -> void:
	if built:
		return
	built = true
	var t0 := Time.get_ticks_msec()
	var times: Array[String] = []
	for st: Array in _build_steps():
		var ts := Time.get_ticks_msec()
		(st[1] as Callable).call()
		if Time.get_ticks_msec() - ts > 60:
			times.append("%s %d" % [(st[1] as Callable).get_method().trim_prefix("_build_"), Time.get_ticks_msec() - ts])
	_finish_build(t0, times)


## Sama rakennus vaiheittain: step_cb(teksti, osuus) odottaa ruudunpäivityksen ennen jokaista vaihetta. tausta:
## vaiheet taustasäikeessä (taustarakennus.gd: alkuvideo, rajan ja junan välianimaatiot pyörivät sujuvasti), jonka jälkeen
## tausta_valmis; liitos puuhun ja yhdistäminen (B.merge_static käy koko puun läpi, ~1 s) tehdään viimeistele-kutsussa,
## kun odota on valmis (alkuvideo: video päättyi; välianimaatio: done-kutsu mustassa ruudussa kutsuu viimeistele).
## Ilman taustaa (pelkkä latausruutu) pääsäikeessä: taustasäikeessä vaiheet ovat hitaampia.
var tausta_valmis := false


func build_stepwise(step_cb: Callable, from_frac: float, to_frac: float, tausta := false, odota := Callable()) -> void:
	if built:
		return
	built = true
	var t0 := Time.get_ticks_msec()
	var steps := _build_steps()
	if tausta and get_parent() != null and Taustarakennus.kaytossa():
		var vaiheet := steps.filter(func(st: Array) -> bool: return st[1] != _merge_static_meshes)
		if not await Taustarakennus.aja(self, vaiheet, _vaihe_alkaa.bind(step_cb, from_frac, to_frac)):  # ei lambdaa (taustarakennus.gd)
			return  # peli suljettiin kesken
		tausta_valmis = true
		if odota.is_valid():
			await odota.call()
		if not tausta_valmis or is_inside_tree():
			return
		# Liitos ja yhdistäminen eri ruuduissa: kumpikin jumittaa pääsäiettä (ennakkovalikko pysyy vasteisena).
		var puu: SceneTree = get_meta("tausta_par").get_tree()
		await Taustarakennus.liita_vaiheittain(self, puu)  # lapset erissä: liitos ei jähmetä ruutua kerralla
		await puu.process_frame
		_merge_static_meshes()
		_finish_build(Time.get_ticks_msec(), [])
		return
	for i in steps.size():
		await step_cb.call("Rakennetaan Vaalaa: %s" % steps[i][0], lerpf(from_frac, to_frac, float(i) / steps.size()))
		(steps[i][1] as Callable).call()
	_finish_build(t0, [])


func _vaihe_alkaa(nimi: String, osuus: float, step_cb: Callable, from_frac: float, to_frac: float) -> void:
	await step_cb.call("Rakennetaan Vaalaa: %s" % nimi, lerpf(from_frac, to_frac, osuus))


## Taustarakennuksen loppu pääsäikeessä: Vaala takaisin puuhun ja yhdistäminen (jumittaa ruutua noin sekunnin).
## Ei tee mitään, jos taustaosa ei ole valmis tai liitos on jo tehty.
func viimeistele() -> void:
	if not tausta_valmis or is_inside_tree():
		return
	var t0 := Time.get_ticks_msec()
	Taustarakennus.liita(self)
	var t1 := Time.get_ticks_msec()
	_merge_static_meshes()
	if B.diag():
		print("VAALA liitos puuhun %d ms, yhdistäminen %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])
	_finish_build(Time.get_ticks_msec(), [])


## Kesken oleva taustarakennus valmiiksi heti (jumittaa): kartta pyydettiin, ennen kuin rakennus ehti (V-630).
func tausta_loppuun() -> void:
	if tausta_valmis or is_inside_tree():
		return
	if B.diag():
		print("VAALA taustarakennus loppuun pääsäikeessä")
	tausta_valmis = Taustarakennus.loppuun(self)


func _finish_build(t0: int, times: Array[String]) -> void:
	route_add_doors()
	if B.diag():  # vain testiajoissa
		print("VAALA vaiheet (ms): ", ", ".join(times))
		print("VAALA rakennettu %d ms" % (Time.get_ticks_msec() - t0))


## Kylttien, kojujen, aitojen ja pihojen staattiset osat lohkoittain erämesheiksi (B.merge_static): Vaalan
## keskustassa ~3 400 erillistä meshiä teki 700-900 piirtokutsua.
func _merge_static_meshes() -> void:
	if "--ei-yhdistelya" in OS.get_cmdline_user_args():
		return
	var r := B.merge_static(self, 150.0)
	if B.diag():  # vain testiajoissa
		print("VAALA yhdistetty %d meshiä %d erään" % r)


func _ground_mat(a: Color, b: Color, scale := 0.04, fine := 0.8, bump := 0.7, rough := 0.95) -> Material:
	return B.shader_mat("res://shaders/ground.gdshader", {
		"color_a": a, "color_b": b, "scale": scale, "fine_scale": fine, "bump": bump, "roughness_v": rough, "stripes": 0.0,
	})


func _build_terrain() -> void:
	# Maankäyttö verteksiväreinä yhteen meshiin (ground_blend.gdshader): [väri a, väri b, sorapintaisuus].
	# Rajat liukuvat ruudun matkalla, joten pihat, pientareet ja metsänpohja eivät näy 4 m portaina.
	var pal := {
		FOREST: [Color(0.28, 0.32, 0.17), Color(0.5, 0.48, 0.32), 0.0],
		FIELD: [Color(0.45, 0.5, 0.25), Color(0.6, 0.62, 0.32), 0.0],
		BOG: [Color(0.3, 0.33, 0.14), Color(0.48, 0.45, 0.21), 0.0],  # rahkaa ja saraa: kellanvihreää ja ruosteista
		WATER: [Color(0.3, 0.3, 0.22), Color(0.42, 0.4, 0.3), 0.3],
		YARD: [Color(0.27, 0.33, 0.16), Color(0.39, 0.44, 0.24), 0.2],
		SHOULDER: [Color(0.5, 0.46, 0.38), Color(0.62, 0.58, 0.48), 1.0],
		RAIL: [Color(0.35, 0.33, 0.3), Color(0.5, 0.47, 0.42), 1.0],
	}
	pal[ROAD] = pal[SHOULDER]
	var lin := {}
	for c in pal:
		lin[c] = [(pal[c][0] as Color).srgb_to_linear(), (pal[c][1] as Color).srgb_to_linear(), pal[c][2]]
	var mat := B.maa_mat("res://shaders/ground_blend.gdshader")
	var lods := [[1, 0.0, TLOD[0]], [2, TLOD[0], TLOD[1]], [4, TLOD[1], 0.0]]
	var half := TCHUNK * _cell * 0.71
	# Lohkot levyvälimuistista (laskenta vie GDScriptillä puoli sekuntia): avain korkeuksista ja maankäytöstä.
	var tt0 := Time.get_ticks_msec()
	var tkey := "v%d/%d/%d/%d/%d/%d" % [TERRAIN_CACHE_VERSION, _nx, _nz, hash(_h), hash(_codes), hash([road, north_roads])]
	var selaimelle := MeshBundle.selaimelle()  # selaimessa myös vesi: silmukka vie siellä pari sekuntia
	if selaimelle:
		tkey += "/vesi/" + MeshBundle.lahde_md5("res://scripts/vaala.gd")
	var tc := MeshBundle.load_dict("vaala_maasto_" + alue, tkey)  # tiedosto kartoittain: yksi avain/tiedosto
	var chunks: Array = tc.get("chunks", [])
	if chunks.is_empty():
		chunks = _terrain_chunks(lin, lods)
		tc = {"chunks": chunks}
		if selaimelle:
			tc["vesi"] = _water_mesh()
		MeshBundle.save_dict("vaala_maasto_" + alue, tkey, tc)
	for ch in chunks:
		var lod: Array = lods[ch[1]]
		var mi := MeshInstance3D.new()
		mi.mesh = ch[0]
		mi.material_override = mat
		mi.visibility_range_begin = maxf(lod[1] - half, 0.0) if lod[1] > 0.0 else 0.0
		mi.visibility_range_end = lod[2] + half if lod[2] > 0.0 else 0.0
		if lod[0] > 1:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var tt1 := Time.get_ticks_msec()
	_build_water(tc.vesi if selaimelle else _water_mesh())
	var tt2 := Time.get_ticks_msec()
	# Törmäys koko tarkalle ruudukolle (tarkan alueen ulkopuoli kaukomaaston korkeudella).
	add_child(Terrain.tormays(_h, _nx, _nz, _cell, _x0, _z0))
	# Näkymättömät seinät tarkan ruudukon reunoille (kaukomaastoon ei ajeta).
	for side in [[Vector3(_x0, 0, _z0 + _nz * _cell / 2.0), Vector3(1, 400, _nz * _cell)],
			[Vector3(_x0 + (_nx - 1) * _cell, 0, _z0 + _nz * _cell / 2.0), Vector3(1, 400, _nz * _cell)],
			[Vector3(_x0 + _nx * _cell / 2.0, 0, _z0), Vector3(_nx * _cell, 400, 1)],
			[Vector3(_x0 + _nx * _cell / 2.0, 0, _z0 + (_nz - 1) * _cell), Vector3(_nx * _cell, 400, 1)]]:
		var wall := StaticBody3D.new()
		wall.position = side[0]
		wall.add_child(B.box_shape(side[1], Vector3(0, 120, 0)))
		add_child(wall)
	if B.diag():  # vain testiajoissa
		print("VAALA maasto: lohkot %d ms, vesi %d ms, törmäys ja seinät %d ms" % [tt1 - tt0, tt2 - tt1, Time.get_ticks_msec() - tt2])


## Maaston lohkot [mesh, tarkkuustaso] (MeshBundle-välimuistin laskenta).
func _terrain_chunks(lin: Dictionary, lods: Array) -> Array:
	var n := _nx * _nz
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var cust := PackedFloat32Array()
	verts.resize(n)
	norms.resize(n)
	cols.resize(n)
	cust.resize(n * 4)
	for j in _nz:
		for i in _nx:
			var q := j * _nx + i
			verts[q] = Vector3(_x0 + i * _cell, _h[q], _z0 + j * _cell)
			var hl := _h[q - 1] if i > 0 else _h[q]
			var hr := _h[q + 1] if i < _nx - 1 else _h[q]
			var hu := _h[q - _nx] if j > 0 else _h[q]
			var hd := _h[q + _nx] if j < _nz - 1 else _h[q]
			norms[q] = Vector3(hl - hr, 2.0 * _cell, hu - hd).normalized()
			var e: Array = lin.get(_codes[q], lin[FOREST])
			cols[q] = e[0]
			var b: Color = e[1]
			cust[q * 4] = b.r
			cust[q * 4 + 1] = b.g
			cust[q * 4 + 2] = b.b
			cust[q * 4 + 3] = e[2]
	# Lohkot (TCHUNK ruutua) kolmella tarkkuudella: lähellä joka ruutu, kauempana joka toinen ja neljäs piste.
	# Harvempien tasojen reunoilla helma alaspäin peittää saumat. Lohkot karsitaan näkymästä erikseen, ja vain
	# lähin taso heittää varjoja.
	var low := _coarse_road_low(lods)
	var out: Array = []
	for cj in range(0, _nz - 1, TCHUNK):
		for ci in range(0, _nx - 1, TCHUNK):
			for li in lods.size():
				var am := _terrain_chunk(ci, cj, mini(ci + TCHUNK, _nx - 1), mini(cj + TCHUNK, _nz - 1), lods[li][0], verts, norms, cols, cust,
					low.get(lods[li][0], {}))
				if am != null:
					out.append([am, li])
	return out


## Harvojen tasojen (askel 2 ja 4) pisteet tiekäytävän kohdalla: tarkan ruudukon tiepisteiden pienin korkeus
## (askel + 1) ruudun säteellä, q -> y. Harva kolmio interpoloi tarkan pinnan yli kuopissa ja notkoissa (Neittäväntiellä
## jopa 0,2-0,65 m), jolloin tie näyttää kaukaa uppoavan maahan; kun kolmion kulmat ovat korkeintaan sen alueen
## tiepisteiden korkeudella, harva pinta jää aina tien alle. Muualla harva taso on ennallaan.
func _coarse_road_low(lods: Array) -> Dictionary:
	var mark := PackedByteArray()
	mark.resize(_nx * _nz)
	var put := func(a: Vector2, b: Vector2, r: float) -> void:
		var rr := r + _cell * 1.5  # tien pinnan koskettaman ruudun kaikki kulmat
		for j in range(maxi(floori((minf(a.y, b.y) - rr - _z0) / _cell), 0), mini(ceili((maxf(a.y, b.y) + rr - _z0) / _cell), _nz - 1) + 1):
			for i in range(maxi(floori((minf(a.x, b.x) - rr - _x0) / _cell), 0), mini(ceili((maxf(a.x, b.x) + rr - _x0) / _cell), _nx - 1) + 1):
				var c := Vector2(_x0 + i * _cell, _z0 + j * _cell)
				if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) <= rr:
					mark[j * _nx + i] = 1
	for k in road.size() - 1:
		if road[k][6] != 1 or road[k + 1][6] != 1:  # sillan alla maasto on joen pohjaa: ei kaivantoa sillan ympärille
			put.call(Vector2(road[k][0], road[k][2]), Vector2(road[k + 1][0], road[k + 1][2]), float(road[k][4]) + ROAD_SHOULDER)
	for r in data.get("side_roads", []):
		var half: float = _side_style(r)[1] + ROAD_SHOULDER
		for k in r.pts.size() - 1:
			put.call(Vector2(r.pts[k][0], r.pts[k][1]), Vector2(r.pts[k + 1][0], r.pts[k + 1][1]), half)
	for br in data.get("branches", []):
		for k in br.pts.size() - 1:
			put.call(Vector2(br.pts[k][0], br.pts[k][2]), Vector2(br.pts[k + 1][0], br.pts[k + 1][2]), float(br.hw) + ROAD_SHOULDER)
	for r in north_roads:
		for k in r.pts.size() - 1:
			put.call(r.pts[k], r.pts[k + 1], float(r.half) + ROAD_SHOULDER)
	if alue != "vaala":
		var M: GDScript = load(MOKKI_PATH)
		for r in M.map_data().roads:  # mökin OSM-tiet (mokki.gd _build_shared_roads), leveimmän mukaan
			for k in r.pts.size() - 1:
				put.call(M.to_map2(r.pts[k]), M.to_map2(r.pts[k + 1]), 3.2 + ROAD_SHOULDER)
	var out := {}
	for lod in lods:
		var st: int = lod[0]
		if st > 1:
			out[st] = {}
	for q in mark.size():
		if mark[q] == 0 or _codes[q] == WATER:
			continue
		var i := q % _nx
		var j := q / _nx
		var y := _h[q]
		for st: int in out:
			var lo: Dictionary = out[st]
			var rr := st + 1
			var cis := []
			for ci in range(ceili(float(i - rr) / st) * st, i + rr + 1, st):
				if ci >= 0 and ci < _nx:
					cis.append(ci)
			if i + rr >= _nx - 1:
				cis.append(_nx - 1)  # lohkon viimeinen sarake (ei askeleen monikerta)
			for cj in range(ceili(float(j - rr) / st) * st, j + rr + 1, st):
				if cj < 0 or cj >= _nz:
					continue
				for ci: int in cis:
					var p := cj * _nx + ci
					if y < float(lo.get(p, _h[p])):
						lo[p] = y
			if j + rr >= _nz - 1:
				for ci: int in cis:
					var p := (_nz - 1) * _nx + ci
					if y < float(lo.get(p, _h[p])):
						lo[p] = y
	return out


## Maaston lohko ruuduista [i0, i1] x [j0, j1] askeleella st (1, 2 tai 4); harvoilla tasoilla helma reunoille.
const TCHUNK := 32
const TERRAIN_CACHE_VERSION := 4  # nosta, kun lohkojen laskenta muuttuu
const TLOD := [320.0, 700.0]


func _terrain_chunk(i0: int, j0: int, i1: int, j1: int, st: int, verts: PackedVector3Array, norms: PackedVector3Array,
		cols: PackedColorArray, cust: PackedFloat32Array, low := {}) -> ArrayMesh:
	var ii := []
	var jj := []
	for i in range(i0, i1, st):
		ii.append(i)
	ii.append(i1)
	for j in range(j0, j1, st):
		jj.append(j)
	jj.append(j1)
	var w := ii.size()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedFloat32Array()
	for j in jj:
		for i in ii:
			var q: int = j * _nx + i
			v.append(Vector3(verts[q].x, low[q], verts[q].z) if low.has(q) else verts[q])  # tiekäytävä (_coarse_road_low)
			n.append(norms[q])
			c.append(cols[q])
			u.append_array([cust[q * 4], cust[q * 4 + 1], cust[q * 4 + 2], cust[q * 4 + 3]])
	var ids := PackedInt32Array()
	for b in jj.size() - 1:
		for a in w - 1:
			var q := b * w + a
			ids.append_array([q, q + 1, q + w, q + 1, q + w + 1, q + w])
	if st > 1:
		# Helma: reunan pisteet 3 m alas, kolmiot molemmin puolin (kumpi tahansa puoli näkyy).
		var ring := []
		for a in w:
			ring.append(a)
		for b in range(1, jj.size()):
			ring.append(b * w + w - 1)
		for a in range(w - 2, -1, -1):
			ring.append((jj.size() - 1) * w + a)
		for b in range(jj.size() - 2, -1, -1):
			ring.append(b * w)
		var base := v.size()
		for k in ring.size():
			var q: int = ring[k]
			v.append(v[q] - Vector3(0, 3.0, 0))
			n.append(n[q])
			c.append(c[q])
			u.append_array([u[q * 4], u[q * 4 + 1], u[q * 4 + 2], u[q * 4 + 3]])
		for k in ring.size() - 1:
			var a0: int = ring[k]
			var a1: int = ring[k + 1]
			var b0 := base + k
			var b1 := base + k + 1
			ids.append_array([a0, b0, a1, a1, b0, b1, a0, a1, b0, a1, b1, b0])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_CUSTOM0] = u
	arr[Mesh.ARRAY_INDEX] = ids
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return am


## Vedet tarkalla alueella: jokaisella järvellä oma pintansa (pohja on 1,2 m pinnan alla, vaala_bake.py). Rivin
## peräkkäiset vesiruudut samalla pinnalla yhdeksi suorakaiteeksi, ruudun verran laajennettuna rantojen yli.
var vesi: MeshInstance3D  # järvien ja joen pinta (uinti_game.gd avaa siihen aukon oman lähivetensä kohdalle)


func _build_water(verkko: ArrayMesh) -> void:
	if verkko == null:
		return
	var wm := MeshInstance3D.new()
	wm.mesh = verkko
	wm.material_override = B.shader_mat("res://shaders/water.gdshader")
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wm)
	vesi = wm


## Vesipinnan verkko maastoruudukosta (selaimessa valmiina maaston lohkojen välimuistissa).
func _water_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var any := false
	for j in _nz:
		var run := -1
		var lv := 0.0
		for i in _nx + 1:
			var q := j * _nx + i
			var wet := i < _nx and _codes[q] == WATER
			var l := _vesipinta(q) if wet else 0.0
			if run >= 0 and (not wet or absf(l - lv) > 0.05):
				var a := Vector3(_x0 + (run - 1) * _cell, lv, _z0 + (j - 1) * _cell)
				var b := Vector3(_x0 + i * _cell, lv, _z0 + (j + 1) * _cell)
				for p in [a, Vector3(b.x, lv, a.z), Vector3(a.x, lv, b.z), Vector3(b.x, lv, a.z), b, Vector3(a.x, lv, b.z)]:
					st.add_vertex(p)
				any = true
				run = -1
			if wet and run < 0:
				run = i
				lv = l
	return st.commit() if any else null


## Kaukomaasto (32 m) metsänvärisenä ja harvana kaukometsänä horisonttiin.
func _build_far() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tynnyrimäki (mokki.gd TYNNYRIMAKI): karkea kaukomaasto nousi koverassa rinteessä tarkan maaston läpi (jopa 0,5 m),
	# joten sen kärjet painetaan linjan ympäriltä tarkan maaston alle.
	var paina := {}
	if alue == "neittava":
		var tm: Array = load(MOKKI_PATH).TYNNYRIMAKI
		var ta: Vector2 = tm[0]
		var tb: Vector2 = ta + (tm[1] as Vector2) * float(tm[2])
		for j in _fnz:
			for i in _fnx:
				var fp := Vector2(_fx0 + i * _fcell, _fz0 + j * _fcell)
				if Geometry2D.get_closest_point_to_segment(fp, ta, tb).distance_to(fp) > 2.0 * _fcell + 12.0:
					continue
				# Vain kärjet, joiden ympäristö on kokonaan tarkan maaston alla (muuten reunaan jäisi porras).
				var sisalla := true
				for dc: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:
					if code_at(fp.x + dc.x * _fcell, fp.y + dc.y * _fcell) == OUTSIDE:
						sisalla = false
				if sisalla:
					paina[j * _fnx + i] = true
	for j in _fnz - 1:
		for i in _fnx - 1:
			var q := j * _fnx + i
			var v := func(di: int, dj: int) -> Vector3:
				var qi := q + dj * _fnx + di
				return Vector3(_fx0 + (i + di) * _fcell, _far[qi] - (3.0 if paina.has(qi) else 0.0), _fz0 + (j + dj) * _fcell)
			for corner in [v.call(0, 0), v.call(1, 0), v.call(0, 1), v.call(1, 0), v.call(1, 1), v.call(0, 1)]:
				st.add_vertex(corner)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _ground_mat(Color(0.22, 0.27, 0.15), Color(0.34, 0.36, 0.22), 0.01, 0.3)
	add_child(mi)
	kauko = [mi]
	# Oulujärvi ja Oulujoki kaukomaastossa: pohja painettu vedenpinnan alle (tools/vaala_lava.py), vesi ruutuihin,
	# joiden jokin kulma on pohjaa. Tarkan maaston kokonaan peittämät ruudut ohitetaan (tarkka piirtää oman vetensä).
	var water_v := PackedVector3Array()
	for j in _fnz - 1:
		for i in _fnx - 1:
			var q := j * _fnx + i
			if minf(minf(_far[q], _far[q + 1]), minf(_far[q + _fnx], _far[q + _fnx + 1])) > water_level - 1.9:
				continue
			var a := Vector3(_fx0 + i * _fcell, water_level, _fz0 + j * _fcell)
			var covered := true
			for dc: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				if code_at(a.x + dc.x * _fcell, a.z + dc.y * _fcell) == OUTSIDE:
					covered = false
			if covered:
				continue
			var e := _fcell
			for w in [Vector3.ZERO, Vector3(e, 0, 0), Vector3(0, 0, e), Vector3(e, 0, 0), Vector3(e, 0, e), Vector3(0, 0, e)]:
				water_v.append(a + w)
	if not water_v.is_empty():
		var ws := SurfaceTool.new()
		ws.begin(Mesh.PRIMITIVE_TRIANGLES)
		ws.set_normal(Vector3.UP)
		for v in water_v:
			ws.add_vertex(v)
		var wm := MeshInstance3D.new()
		wm.mesh = ws.commit()
		wm.material_override = B.shader_mat("res://shaders/water.gdshader")
		add_child(wm)
		kauko.append(wm)
	# Kaukomaaston metsä tulee laserpuista (forest.gd, _build_trees).


func _multimesh(mesh: Mesh, xfs: Array[Transform3D], col := Color.TRANSPARENT) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if col.a > 0.0:
		mmi.material_override = B.mat(col)
	add_child(mmi)


## Tiet: reitti ja risteysten haarat. Asfaltti kaksikaistaisena (keltainen katkoviiva keskellä ja valkoiset
## reunaviivat kuten Suomen maanteillä), sora vaaleana ja karkeana kahden tummemman ajouran kera.
func _build_road() -> void:
	_road_mats()
	var pts: Array[Vector3] = []
	var hws: Array[float] = []
	var grav: Array[bool] = []
	var bridge: Array[bool] = []
	for i in road.size():
		pts.append(road_pos(i))
		hws.append(road[i][4])
		grav.append(road[i][5] == 1)
		bridge.append(road[i][6] == 1)
	_road_strip(pts, hws, grav, bridge)
	for br in data.branches:
		var bp: Array[Vector3] = []
		var bh: Array[float] = []
		var bg: Array[bool] = []
		var bb: Array[bool] = []
		for q in br.pts:
			bp.append(Vector3(q[0], h(q[0], q[2]), q[2]))
			bh.append(br.hw)
			bg.append(br.gravel == 1)
			bb.append(false)
		# Risteyksen pää tien reunaan asti: haara alkaa reitin keskeltä, joten ensimmäiset metrit jätetään pois.
		var skip := 0
		while skip < bp.size() - 2 and Vector2(bp[skip].x - bp[0].x, bp[skip].z - bp[0].z).length() < 3.0:
			skip += 1
		_road_strip(bp.slice(skip), bh.slice(skip), bg.slice(skip), bb.slice(skip))
		if br.name == "Neittäväntie" and not north_roads.is_empty():
			continue  # haara jatkuu Nuojuankoskentienä Ranta-Rosvolle ja Salmiselle (_plan_north): ei puomia
		_dead_end(bp[-1], (bp[-1] - bp[-2]).normalized(), br.hw)
	_mokki_road_ends()
	for key in _strips:
		var st: SurfaceTool = _strips[key]
		if _st_empty(st):
			continue
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _surf_mat(key)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


var _strips := {}


func _road_mats() -> void:
	for k2 in ["asphalt", "shoulder", "dash", "gravel"]:
		_strips[k2] = SurfaceTool.new()
		_strips[k2].begin(Mesh.PRIMITIVE_TRIANGLES)
		_strips[k2].set_normal(Vector3.UP)  # sillan kansi (_quad, ei normaalia) voi olla nauhan ensimmäinen pala (1:1-Vaala alkaa purosillalta)


## Tien jaksot pintalajeittain: sora, asfaltti ja silta (kansi leivotulla korkeudella). Sora ja asfaltti piirretään
## maastoon sovitettuna kuten kaikki muutkin tiet (_ribbon): asfaltti piennarineen ja katkoviivoineen.
func _road_strip(pts: Array, hws: Array, grav: Array, bridge: Array) -> void:
	var kind := func(k: int) -> String:
		if bridge[k] and bridge[k + 1]:
			return "bridge"
		return "gravel" if grav[k] else "asphalt"
	var i := 0
	while i < pts.size() - 1:
		var kd: String = kind.call(i)
		var j := i
		while j < pts.size() - 1 and kind.call(j) == kd:
			j += 1
		var run: Array = pts.slice(i, j + 1)
		var half: float = hws[i]
		if kd == "bridge":
			_bridge_surface(run, half)
		else:
			var line := PackedVector2Array()
			for q: Vector3 in run:
				line.append(Vector2(q.x, q.z))
			if kd == "gravel":
				_soranauha(_strips.gravel, line, GRAVEL_HALF, LIFT_GRAVEL, false)
			else:
				_ribbon(_strips.shoulder, line, half + ROAD_SHOULDER, LIFT_SHOULDER)
				_ribbon(_strips.asphalt, line, half, LIFT_ASPHALT)
				_dashes(_strips.dash, line, LIFT_DASH, 0.0)
		i = j


## Sillan kansi: asfaltti ja keskiviiva kannen korkeudella (ei maastoa sen alla).
func _bridge_surface(run: Array, half: float) -> void:
	var dist := 0.0
	for i in run.size() - 1:
		var a: Vector3 = run[i]
		var b: Vector3 = run[i + 1]
		var a0 := run[maxi(i - 1, 0)] as Vector3
		var b1 := run[mini(i + 2, run.size() - 1)] as Vector3
		var na := Vector3(b.x - a0.x, 0, b.z - a0.z).normalized().cross(Vector3.UP)
		var nb := Vector3(b1.x - a.x, 0, b1.z - a.z).normalized().cross(Vector3.UP)
		var lift := Vector3(0, LIFT_ASPHALT, 0)
		_quad(_strips.asphalt, a - na * half + lift, b - nb * half + lift, b + nb * half + lift, a + na * half + lift)
		if fmod(dist, 9.0) < 3.0:
			var up := Vector3(0, LIFT_DASH, 0)
			_quad(_strips.dash, a - na * 0.12 + up, b - nb * 0.12 + up, b + nb * 0.12 + up, a + na * 0.12 + up)
		dist += a.distance_to(b)


## Umpitie: puna-valkoinen puomi tolppineen ja liikennemerkki "Umpitie"; puomille törmäys.
## Mökin kävelyalueen asfalttitiet (Neittäväntie) päättyvät alueen reunaan: tien päähän puomi, kuten umpiteillä.
## Puomi pätkän leikkauskohtaan (mokki.gd zone_runs, sama kuin nauhoilla ja kartoilla), ei tien oikeaan päähän.
func _mokki_road_ends() -> void:
	var M: GDScript = load(MOKKI_PATH)
	for r in M.map_data().roads:
		if r.type not in ["tertiary", "secondary"]:
			continue
		var pts: PackedVector2Array = r.pts
		for run in M.zone_runs(pts):
			for e in [[0, 1, pts[0]], [run.size() - 1, run.size() - 2, pts[pts.size() - 1]]]:
				var a: Vector2 = M.to_map2(run[e[0]])
				if run[e[0]].is_equal_approx(e[2]) or route_lahella(a, 8.0):
					continue  # tien oikea pää alueen sisällä tai reitti jatkaa tietä
				var b: Vector2 = M.to_map2(run[e[1]])
				var dir := Vector3(a.x - b.x, 0, a.y - b.y).normalized()
				_dead_end(Vector3(a.x, h(a.x, a.y), a.y), dir, 3.2)


func _dead_end(at: Vector3, dir: Vector3, hw: float) -> void:
	var right := dir.cross(Vector3.UP)
	var root := Node3D.new()
	root.position = at
	root.rotation.y = atan2(-dir.x, -dir.z)
	add_child(root)
	for s: float in [-1.0, 1.0]:
		B.mesh(root, B.cyl(0.06, 0.06, 1.1, 8), Vector3(s * (hw + 0.4), 0.55, 0), Color(0.9, 0.9, 0.9))
	for k2 in 8:
		var w := (hw * 2.0 + 0.8) / 8.0
		B.mesh(root, B.boxm(Vector3(w, 0.18, 0.08)), Vector3(-(hw + 0.4) + w * (k2 + 0.5), 1.0, 0),
			Color(0.85, 0.08, 0.08) if k2 % 2 == 0 else Color(0.95, 0.95, 0.95))
	var body := StaticBody3D.new()
	root.add_child(body)
	body.add_child(B.box_shape(Vector3(hw * 2.0 + 1.0, 1.4, 0.4), Vector3(0, 0.7, 0)))
	Merkit.tolpassa(self, at - dir * 3.0 + right * (hw + 1.2), -dir, ["umpitie"], 2.6)


## Pankkiautomaatti K-Market Tervaportin seinällä (tai, jos kauppaa ei ole datassa, Siitaria vastapäätä omassa kioskissa).
var atm_pos := Vector3.ZERO
var atm_extra: Array = []  # muut automaatit (osuuspankin Otto, vaala_raitti.gd): sama päiväraja
## K-Market Tervaportin oven edusta (tyhjä, jos kauppaa ei löytynyt datasta), ulospäin ja julkisivun suunta.
var kmarket_door := Vector3.ZERO
var kmarket_out := Vector3.ZERO
var kmarket_along := Vector3.ZERO
var kmarket_center := Vector3.ZERO  # rakennuksen keskipiste maan tasossa
var kmarket_half := Vector2.ZERO  # puolikkaat: x = julkisivun suunta (kmarket_along), y = syvyys (kmarket_face)
var kmarket_face := Vector3.ZERO  # julkisivun normaali kadulle (kmarket_out on vino: ovi ei ole keskellä)
## Keskustan ovet, joista mennään sisään E:llä (mopo_trip.gd door-signaali): {id, pos = oven edusta, out = ulospäin,
## hint}. K-Market Tervaportti, torin Zabuki ja Gasthaus.
var doors: Array = []
## Asuinrakennusten ovet (kolmiomittaus #255: Katjan rivitalo ja väärät ovet): {pos, out (Vector3), type, len, id}.
var house_doors: Array = []


func door_pos(id: String) -> Vector3:
	for d in doors:
		if d.id == id:
			return d.pos
	return Vector3.ZERO


## Pankkiautomaatti omaan kioskiinsa K-Market Tervaportin päätyyn Siitarin puolelle: julkisivu on näyteikkunaa
## päästä päähän, joten seinään se peittäisi ikkunan. Kioski on julkisivun linjassa, näyttö kadulle päin. Kauppa
## on pelissä Siitarin vieressä Vaalantien varressa (tools/vaala_keskusta.py).
func _build_atm() -> void:
	if kmarket_door != Vector3.ZERO:
		var to_siitari := Vector3(siitari.x, 0, siitari.y) - kmarket_center
		var side := 1.0 if kmarket_along.dot(to_siitari) >= 0.0 else -1.0
		var at := kmarket_center + kmarket_along * side * (kmarket_half.x + 1.6) + kmarket_face * (kmarket_half.y - 0.9)
		at.y = h(at.x, at.z)
		atm_pos = at + kmarket_face * 1.2
		Atm.build(self, at, atan2(-kmarket_face.x, -kmarket_face.z), true)  # näyttö (-Z) kadulle
		return
	var sc := Vector3(siitari.x, 0, siitari.y)
	var ni: Array = nearest(sc)
	var rp := road_pos(ni[0])
	var away := Vector3(rp.x - sc.x, 0, rp.z - sc.z).normalized()
	var at: Vector3 = rp + away * (float(road[ni[0]][4]) + 5.0)
	at.y = h(at.x, at.z)
	atm_pos = at
	Atm.build(self, at, atan2(away.x, away.z), true)


# --- Oulujärven lava ------------------------------------------------------------------------------------------
## Oulujärven lava (1977-2010) niemen kärjessä, jossa Oulujoki alkaa Oulujärvestä (64.55047 N, 26.82250 E: ortokuva 2010 ja
## kartta 1996, tools/vaala_lavan_paikka.py). Rakennus ja pihan kopit: scripts/oulujarven_lava.gd (valokuvat 2009, issue 440).
## Tässä paikka kartalla (tie.json "lava": x, z), sorapiha, kävelytie, puut, pihan väki, aita, portti ja parkki.
## Tansseissa käydään mopolla (mopo_trip.gd, lava_game.gd).
var lava_center := Vector3.ZERO  # lattian keskipiste (lattian korkeudella)
var lava_door := Vector3.ZERO    # oven edusta ulkona (mopon pysäköinti)
var lava_out := Vector3.ZERO     # ovelta ulospäin


var lava_band: Node3D  # humppa_band.gd
var _lava_crowd: Node3D
var _lava_root: Node3D
var _lava_ovet: Array = []  # pariovien saranat: auki tanssien aikaan
var _lava_dancers: Node3D
var _lava_live := false
var _lava_cars: Array[Vector2] = []
var lava_kiosk := Vector3.INF  # grillikioskin paikka (testikuvat)
var _kiosk: Node3D
var _kiosk_table: Node3D
var _smoke_c := Vector2.INF
var _lava_outside: Node3D  # pihan väki (grillikioski, tupakkapaikka) tanssien aikaan


## Tanssit käynnissä (main.gd aukioloaika): bändi soittaa ja väki tanssii. in_game = pelaaja on sisällä
## (lava_game.gd tuo omat tanssijansa ja soittaa kappaleen musiikkina): ulkoyleisö pois ja kaiutin hiljaiseksi.
func set_lava_live(on: bool, in_game := false) -> void:
	if lava_band == null:
		return
	LavanTalo.ovet_auki(_lava_ovet, on or in_game)
	if (on or in_game) and _lava_crowd == null:
		# Ensimmäinen kerta tanssien aikaan: bändi, väki ja pihan väki (hahmojen luonti vie sekunnin).
		lava_band.build()
		_build_lava_crowd(_lava_root)
		_build_lava_kiosk_people()
	if _lava_crowd == null:
		return
	lava_band.visible = on or in_game
	_lava_crowd.visible = on or in_game
	if _lava_outside != null:
		_lava_outside.visible = on or in_game
	_lava_dancers.visible = on and not in_game  # sisällä lava_game.gd tuo omat tanssijansa
	# Piilossa tai kaukana väki ei animoi (hahmojen luustot ovat kalliita).
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and cam.global_position.distance_to(to_global(lava_center)) < 120.0
	_lava_crowd.process_mode = Node.PROCESS_MODE_INHERIT if _lava_crowd.visible and near else Node.PROCESS_MODE_DISABLED
	if _lava_outside != null:
		_lava_outside.process_mode = _lava_crowd.process_mode
	lava_band.set_speaker(not in_game)
	if on == _lava_live and not (in_game and lava_band.speaker):
		return
	_lava_live = on
	if on and lava_band.current_song.is_empty():
		lava_band.request(HumppaBand.repertoire().pick_random())
	elif not on and not in_game:
		lava_band.stop_playing()


## Lavan piha pienemmäksi ja eläväksi: niityn paljaat laidat koivikoksi, katajiksi ja männiköksi (aukio jää
## vain lavan ympärille, ajoteille ja kohteiden ympärille), grillikioski parkin laitaan ja tupakkapaikka oven
## pieleen. Puut kasvavat vain ajoalueen ulkopuolelle (ajetaan _build_drive_maskin jälkeen).
const LAVA_PIHA := 6.0  # puuton reuna seinistä


## Lavan pohja (karttakehys), reunat grow metriä ulompana.
func lavan_pohja(grow := 0.0) -> PackedVector2Array:
	return LavanTalo.pohja(data.lava, grow)


## Lavan kehys (x, z ja kierto; y = lattia, kun lava on rakennettu): lava_game.gd ja testit käyttävät sen koordinaatteja.
func lava_kehys() -> Transform3D:
	return LavanTalo.kehys(data.lava, lava_center.y)


## Kohta lavan kehyksestä kartalle.
func lava_kartalle(x: float, z: float) -> Vector2:
	var q := LavanTalo.kehys(data.lava) * Vector3(x, 0, z)
	return Vector2(q.x, q.z)


## Lavan edustan sorapiha (ortokuva 2010) kartalla, kulmat pyöristettyinä.
func lava_piha() -> PackedVector2Array:
	var pts := PackedVector2Array(LavanTalo.PIHA)
	for s: float in [-2.2, 4.4, -2.2]:
		var g := Geometry2D.offset_polygon(pts, s, Geometry2D.JOIN_ROUND)
		if g.is_empty():
			return PackedVector2Array(LavanTalo.PIHA)
		pts = g[0]
	return pts


## Kävelytie portilta niemen kärkeen koppien välistä lavan ovelle.
func lava_polku() -> PackedVector2Array:
	var lv: Dictionary = data.get("lava", {})
	if lv.is_empty() or lv.get("gate") == null:
		return PackedVector2Array()
	var g := Vector2(lv.gate[0], lv.gate[1])
	var vali := (LavanTalo.KOJUT[0] + LavanTalo.KOJUT[1]) / 2.0
	var ennen := vali + Vector2(0, -6.0)
	var ovi := lava_kartalle(LavanTalo.OVI.x, LavanTalo.OVI.y - 1.5)
	var pts := PackedVector2Array([g + (g - ennen).normalized() * 3.5])  # parkin reunasta
	for k in 9:  # loiva mutka
		var t := k / 8.0
		var m := g.lerp(ennen, 0.5) + Vector2(3.0, 0)
		pts.append(g.lerp(m, t).lerp(m.lerp(ennen, t), t))
	pts.append(vali)
	pts.append(vali + Vector2(0.3, 5.0))
	pts.append(vali.lerp(ovi, 0.72))
	pts.append(ovi)
	return pts


## Kävelytien sorapinta (ei ajoaluetta: piha on kävelyaluetta).
func _lava_polku_nauha(polku: PackedVector2Array) -> void:
	if polku.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_soranauha(st, polku, 1.7, LIFT_PATH, false)
	_sorapinta(st, lava_piha(), LIFT_GRAVEL - 0.012)
	var mi := MeshInstance3D.new()
	mi.name = "LavanPolku"
	mi.mesh = st.commit()
	mi.material_override = _surf_mat("path")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ground", true)
	add_child(mi)


func _build_lava_grounds() -> void:
	var lv: Dictionary = data.get("lava", {})
	if lv.is_empty():
		return
	var polku := lava_polku()
	_lava_polku_nauha(polku)
	var c := Vector2(lv.x, lv.z)
	var pohja := lavan_pohja()
	var piha := lava_piha()
	var fence: Array[Vector2] = []
	for q in lv.get("fence", []):
		fence.append(Vector2(q[0], q[1]))
	var keep_out: Array = []  # [piste, säde]
	for d in doors:
		keep_out.append([Vector2(d.pos.x, d.pos.z), 9.0])
	for q in [pummi_in, pummi_out, kokko_pos, party_pos, yard_teens_pos, gate_out, gate_in, race_spot]:
		if q != Vector3.ZERO and q != Vector3.INF:
			keep_out.append([Vector2(q.x, q.z), 10.0])
	keep_out.append([Vector2(lava_door.x, lava_door.z), 16.0])
	for q: Vector2 in LavanTalo.KOJUT:
		keep_out.append([q, 6.0])
	for cp in _lava_cars:
		keep_out.append([cp, 5.0])
	if _wade_c != Vector2.INF:
		keep_out.append([_wade_c, _wade_r])
	var rng := RandomNumberGenerator.new()
	rng.seed = 9031
	var trees: Array = []
	var step := 4.0
	var reach := Vector2(124.0, 128.0)
	var why := {}
	var x := -reach.x
	while x <= reach.x:
		var z := -reach.y
		while z <= reach.y:
			var p := c + Vector2(x, z) + Vector2(rng.randf_range(-1.6, 1.6), rng.randf_range(-1.6, 1.6))
			z += step
			var rect_d := LavanTalo.etaisyys(pohja, p)
			if rect_d < 9.0 or LavanTalo.etaisyys(piha, p) < 2.5 or code_at(p.x, p.y) in [ROAD, SHOULDER, WATER, RAIL, OUTSIDE] or wet(p.x, p.y, 0.12):
				var wk := "lähellä" if rect_d < 9.0 else ("märkä" if wet(p.x, p.y, 0.12) else "koodi%d" % code_at(p.x, p.y))
				why[wk] = why.get(wk, 0) + 1
				continue
			if code_at(p.x, p.y) == FOREST and rng.randf() < 0.45:
				why["metsä"] = why.get("metsä", 0) + 1
				continue  # metsämaalla on jo puita (siirretyn lavan alta puut on raivattu): harvemmin lisää
			if rng.randf() > clampf((rect_d - 9.0) / 18.0, 0.3, 0.9):
				continue
			var blocked := false
			for o in [Vector2.ZERO, Vector2(3.5, 0), Vector2(-3.5, 0), Vector2(0, 3.5), Vector2(0, -3.5)]:
				if drivable(p.x + o.x, p.y + o.y):
					blocked = true
					break
			for ko in keep_out:
				if blocked or p.distance_to(ko[0]) < ko[1]:
					blocked = true
					break
			for k in fence.size() - 1:
				if blocked or Geometry2D.get_closest_point_to_segment(p, fence[k], fence[k + 1]).distance_to(p) < 3.0:
					blocked = true
					break
			for k in polku.size() - 1:
				if blocked or Geometry2D.get_closest_point_to_segment(p, polku[k], polku[k + 1]).distance_to(p) < 4.5:
					blocked = true
					break
			if blocked:
				why["este"] = why.get("este", 0) + 1
				continue
			var r := rng.randf()
			var sp := Forest.BIRCH if r < 0.5 else (Forest.PINE if r < 0.68 else (Forest.SPRUCE if r < 0.8 else Forest.BUSH))
			if rect_d < 18.0 and rng.randf() < 0.6:
				sp = Forest.BUSH  # aukion reunassa katajaa ja pajua
			var hh := rng.randf_range(1.2, 2.6) if sp == Forest.BUSH else rng.randf_range(8.0, 15.0)
			if _ponkkarin_tiella(p):  # vasta arvonnan jälkeen: muut puut pysyvät paikoillaan
				continue
			trees.append({"pos": Vector3(p.x, h(p.x, p.y), p.y), "h": hh, "sp": sp})
		x += step
	trees.append_array(_bileiden_kuuset)
	if not trees.is_empty():
		var f := Forest.new()
		f.name = "LavanLehto"
		add_child(f)
		f.load_list(trees, 77)
	_build_lava_kiosk()
	if B.diag():  # vain testiajoissa
		print("VAALA lavan piha: %d puuta ja pensasta, karsittu %s" % [trees.size(), why])


## Pihan kaksi koppia portin ja lavan välissä (ortokuva 2010): käymälä ja grillikioski luukku lavalle päin, pöytä sen vieressä ja
## tupakkapaikka lavan koilliskulmalla.
func _build_lava_kiosk() -> void:
	_lava_outside = Node3D.new()
	_lava_outside.visible = false
	add_child(_lava_outside)
	for i in LavanTalo.KOJUT.size():
		var p: Vector2 = LavanTalo.KOJUT[i]
		var y := -INF
		for o: Vector2 in [Vector2(-2.9, -1.9), Vector2(2.9, -1.9), Vector2(-2.9, 1.9), Vector2(2.9, 1.9), Vector2.ZERO]:
			y = maxf(y, h(p.x + o.x, p.y + o.y))
		var k := Node3D.new()
		k.name = ["LavanKaymala", "LavanGrilli"][i]
		k.position = Vector3(p.x, y + 0.02, p.y)
		k.rotation.y = PI  # etuseinä (-Z) etelään lavaa kohti
		add_child(k)  # koppi näkyy aina, väki vain tanssien aikaan
		LavanTalo.koju(k, i == 1)
		if i == 1:
			_kiosk = k
			lava_kiosk = k.position
	# Retkipöytä kioskin vieressä ja kaksi annosta.
	var tp := _kiosk.transform * Vector3(-4.6, 0, -3.2)
	tp.y = h(tp.x, tp.z)
	_kiosk_table = Retki.piknikpoyta(self, tp, 0.12)
	var ruoat := Muoto.new()
	for s: float in [-1.0, 1.0]:
		LavanTalo.annos(ruoat, Vector3(s * 0.42, 0.762, s * 0.17), 5 + int(s))
	ruoat.solmu(_kiosk_table)
	# Tupakkapaikka: tuhkakuppi tolpassa.
	_smoke_c = lava_kartalle(18.2, -20.4)
	var tuhka := Muoto.new()
	var ty := h(_smoke_c.x, _smoke_c.y)
	var teras := B.mat(Color(0.42, 0.43, 0.45))
	tuhka.tanko(Vector3(_smoke_c.x, ty - 0.1, _smoke_c.y), Vector3(_smoke_c.x, ty + 0.95, _smoke_c.y), 0.024, teras, -1.0, 10)
	tuhka.sorvi(Vector3(_smoke_c.x, ty + 0.93, _smoke_c.y), Vector3.UP, [Vector2(0, 0), Vector2(0.09, 0.0), Vector2(0.11, 0.10), Vector2(0.10, 0.10), Vector2(0.085, 0.03), Vector2(0, 0.03)], teras, 18)
	tuhka.solmu(_lava_outside)


## Järkkäritappelun kehä lavan pihalla (V-749): 15 x 4 m tasaisin vapaa kaistale lavan oven puoleisen seinän edessä. Palauttaa
## paikan tämän solmun koordinaateissa: X = kehän suunta seinää pitkin, +Z = lavasta poispäin (kameran puoli). Kehä kallistuu
## maan mukaan, jotta jalat eivät jää ilmaan eivätkä maan alle.
const KEHA_ETAISYYS := [4.5, 5.5, 6.5]
const KEHA_SEINA := 25.7  # eteissiiven etuseinä lavan keskeltä
func lava_keha() -> Transform3D:
	var ulos := lava_out
	var pitkin := Vector3.UP.cross(ulos)  # X, jolla Z = ulos
	var esteet: Array = [[lava_kiosk, 3.4], [yard_teens_pos, 3.0]]
	for q: Vector2 in LavanTalo.KOJUT:
		esteet.append([Vector3(q.x, 0, q.y), 3.4])
	if _smoke_c != Vector2.INF:
		esteet.append([Vector3(_smoke_c.x, 0, _smoke_c.y), 2.4])
	if _kiosk_table != null:
		esteet.append([_kiosk_table.position, 2.4])
	var paras := INF
	var tulos := Transform3D(Basis(pitkin, Vector3.UP, ulos), lava_door)
	for d: float in KEHA_ETAISYYS:
		for k in 37:
			var sivu := k - 18.0 + LavanTalo.OVI.x  # oven kohdalta kumpaankin suuntaan
			var c := lava_center + ulos * (KEHA_SEINA + d) - pitkin * sivu
			# Esteet kaistaleen (puolikkaat 7,5 x 2 m) ja kameran (6,5–9,5 m ulospäin) tiellä.
			var tukossa := false
			for e: Array in esteet:
				if (e[0] as Vector3) == Vector3.INF or (e[0] as Vector3) == Vector3.ZERO:
					continue
				var v: Vector3 = e[0] - c
				var u := Vector2(maxf(absf(v.dot(pitkin)) - 7.5, 0.0), maxf(maxf(v.dot(ulos) - 9.0, -2.0 - v.dot(ulos)), 0.0))
				if u.length() < e[1]:
					tukossa = true
			if tukossa:
				continue
			# Taso maan läpi (pienin neliösumma), virhe = suurin poikkeama.
			var n := 0
			var sh := 0.0
			var sxh := 0.0
			var szh := 0.0
			var sxx := 0.0
			var szz := 0.0
			for ix in range(-7, 8):
				for iz in range(-2, 3):
					var p := c + pitkin * ix + ulos * iz
					var y := h(p.x, p.z)
					n += 1
					sh += y
					sxh += ix * y
					szh += iz * y
					sxx += ix * ix
					szz += iz * iz
			var y0 := sh / n
			var kx := sxh / sxx
			var kz := szh / szz
			var virhe := 0.0
			for ix in range(-7, 8):
				for iz in range(-2, 3):
					var p := c + pitkin * ix + ulos * iz
					virhe = maxf(virhe, absf(h(p.x, p.z) - (y0 + kx * ix + kz * iz)))
			var hinta := virhe + 0.4 * (absf(kx) + absf(kz)) + 0.004 * absf(k - 18.0)
			if hinta < paras:
				paras = hinta
				var x := (pitkin + Vector3.UP * kx).normalized()
				var z := (ulos + Vector3.UP * kz)
				z = (z - x * z.dot(x)).normalized()
				tulos = Transform3D(Basis(x, z.cross(x), z), Vector3(c.x, y0, c.z))
				if B.diag():
					print("LAVAN KEHÄ %s etäisyys %.1f, virhe %.3f m, kallistus %.3f %.3f" % [tulos.origin, d, virhe, kx, kz])
	return tulos


## Kioskin ja tupakkapaikan väki (rakennetaan tanssien alkaessa, set_lava_live).
func _build_lava_kiosk_people() -> void:
	if _kiosk == null:
		return
	var k := _kiosk
	var tbl := _kiosk_table
	# Grillaaja luukulla ja jono.
	var cook := Looks.make(_lava_outside, {"shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.2, 0.2, 0.22), "hair": "Hair_Buzzed",
		"hair_color": Color(0.3, 0.25, 0.2), "height": 1.76, "belly": 0.6, "shoe": "tyokenka"})
	cook.position = k.transform * Vector3(0.2, 0.04, -1.25)
	cook.rotation.y = k.rotation.y
	cook.play("Idle_Talking", 0.0)
	var looks := [
		{"shirt": Color(0.2, 0.35, 0.7), "pants": Color(0.25, 0.3, 0.45), "hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.4, 0.3), "height": 1.82, "belly": 0.5,
			"shoe": "lenkkari"},
		{"model": "female", "shirt": Color(0.85, 0.3, 0.45), "pants": Color(0.2, 0.2, 0.3), "hair": "Hair_Long", "hair_color": Color(0.85, 0.7, 0.4), "height": 1.65,
			"shoe": "sandaali"},
		{"shirt": Color(0.3, 0.45, 0.25), "pants": Color(0.15, 0.15, 0.17), "hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.6, 0.6, 0.6), "height": 1.75, "belly": 0.7,
			"shoe": "tyokenka"},
	]
	for i in looks.size():
		var q := Looks.make(_lava_outside, looks[i])
		q.position = k.transform * Vector3(-0.3 + i * 0.25, 0, -2.75 - i * 0.9)
		q.position.y = h(q.position.x, q.position.z)
		q.rotation.y = k.rotation.y + PI
		q.play("Idle_Talking" if i == 0 else "Idle", 0.0)
	for s: float in [-1.0, 1.0]:  # syöjät pöydän penkeillä vastakkain, istuma mitataan penkin pinnasta
		var e := Looks.make(_lava_outside, looks[1 if s < 0 else 2])
		e.play("Sitting_Talking" if s < 0 else "Sitting_Idle", 0.0)
		var p := tbl.transform * Vector3(s * 0.42, 0, s * 0.72)
		var eteen := tbl.basis * Vector3(0, 0, -s)
		Pose.istu_pinnalle(e, tbl, Vector2(p.x, p.z), eteen, h(p.x + eteen.x * 0.35, p.z + eteen.z * 0.35))
	if _smoke_c == Vector2.INF:
		return
	var smoke_c := _smoke_c
	var smokers := [
		{"shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.25, 0.3, 0.45), "hair": "Hair_Long", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.84,
			"shoe": "lenkkari"},
		{"model": "female", "shirt": Color(0.95, 0.85, 0.3), "pants": Color(0.12, 0.12, 0.2), "hair": "Hair_Buns", "hair_color": Color(0.35, 0.2, 0.1), "height": 1.64,
			"shoe": "lenkkari"},
		{"shirt": Color(0.6, 0.15, 0.12), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.7, 0.7, 0.7), "height": 1.78, "belly": 0.8,
			"shoe": "tyokenka"},
	]
	for i in smokers.size():
		var a := TAU * i / 3.0 + 0.3
		var q := Looks.make(_lava_outside, smokers[i])
		q.position = Vector3(smoke_c.x + cos(a) * 0.9, 0, smoke_c.y + sin(a) * 0.9)
		q.position.y = h(q.position.x, q.position.z)
		q.rotation.y = B.yaw_to(Vector3(smoke_c.x, 0, smoke_c.y) - Vector3(q.position.x, 0, q.position.z))
		q.play("Idle_Talking" if i != 1 else "Idle", 0.0)


## Lavan väki tanssien aikaan: pareja tanssilattialla ja penkeillä seinien vierillä istujia ja juttelijoita.
func _build_lava_crowd(root: Node3D) -> void:
	_lava_crowd = Node3D.new()
	_lava_crowd.visible = false
	root.add_child(_lava_crowd)
	_lava_dancers = Node3D.new()
	_lava_crowd.add_child(_lava_dancers)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var shirts := [Color(0.85, 0.2, 0.3), Color(0.2, 0.35, 0.75), Color(0.95, 0.85, 0.3), Color(0.25, 0.55, 0.3),
		Color(0.95, 0.95, 0.95), Color(0.5, 0.2, 0.55), Color(0.15, 0.15, 0.17), Color(0.85, 0.5, 0.2)]
	var Tanssit: GDScript = load("res://scripts/lava_game.gd")
	var hairs := ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_Buns"]
	var person := func(female: bool) -> Dictionary:
		var p := {"model": "female" if female else "male", "shirt": shirts[rng.randi() % shirts.size()],
			"pants": Color(0.15, 0.15, 0.25) if not female else Tanssit.HOUSUT[rng.randi() % Tanssit.HOUSUT.size()],
			"hair": hairs[rng.randi() % hairs.size()] if female else hairs[rng.randi() % 2],
			"hair_color": Tanssit.HIUKSET[rng.randi() % Tanssit.HIUKSET.size()],
			"height": 1.66 if female else 1.8, "belly": rng.randf_range(0.0, 0.6) if not female else 0.0}
		p["shoe"] = Shoes.random_type(rng, "aikuinen" if p.belly > 0.3 else "nuori", female)  # vatsakas = aikuinen
		return p
	for k in 9:
		var at := LavanTalo.tanssipaikka(rng, false, 0.0)
		for s2 in 2:
			var d := Looks.make(_lava_dancers, person.call(s2 == 1))
			d.position = at + Vector3(0, 0, 0.45 if s2 == 0 else -0.45)
			d.rotation.y = 0.0 if s2 == 0 else PI
			d.play("Dance", 0.0, rng.randf_range(0.8, 1.1))
	# Istujat salin lankkupenkeillä (oulujarven_lava.gd PENKIT).
	for k: int in [0, 1, 3, 5, 6, 8]:
		var penkki: Array = LavanTalo.PENKIT[k]
		var f: Vector2 = penkki[2]
		var eteen := Vector3(f.x, 0, f.y)
		var pitkin := Vector2(-f.y, f.x)
		for p in 2:
			var c := Looks.make(_lava_crowd, person.call(rng.randf() < 0.5))
			c.play("Sitting_Talking" if p == 0 else "Sitting_Idle", 0.0)
			# Lantio lankun päälle ja reidet vaakaan jalka-IK:lla. Kasvot salin keskelle.
			var q: Vector2 = penkki[0] + pitkin * (-0.7 + p * 1.3) + f * 0.04
			Pose.seat(c, eteen, Vector3(q.x, LavanTalo.PENKKI_Y, q.y))
			Pose.feet_to_floor(c, LavanTalo.LATTIA_Y, eteen)


func _build_lava() -> void:
	var lv: Dictionary = data.get("lava", {})
	if lv.is_empty():
		return
	# Lattia maan ylimmän kohdan päälle: piha on tasainen, itäpäässä sokkelia näkyy vähän enemmän.
	var hi := -INF
	for x in range(-23, 24, 2):
		for z in range(-25, 22, 2):
			if Geometry2D.is_point_in_polygon(Vector2(x, z), PackedVector2Array(LavanTalo.POHJA)):
				var q := lava_kartalle(x, z)
				hi = maxf(hi, h(q.x, q.y))
	var root := Node3D.new()
	root.name = "OulujarvenLava"
	root.transform = LavanTalo.kehys(lv, hi + 0.12)
	add_child(root)
	lava_center = root.position
	lava_out = root.basis * Vector3(0, 0, -1)
	lava_door = root.transform * Vector3(LavanTalo.OVI.x, 0, LavanTalo.OVI.y - 3.5)
	lava_door.y = h(lava_door.x, lava_door.z)
	_lava_ovet = LavanTalo.rakenna(root, func(x: float, z: float) -> float:
		var q := lava_kartalle(x, z)
		return h(q.x, q.y) - root.position.y).ovet
	# Bändi soittaa lavalla (näkyy ikkunoista, humppa kuuluu pihalle), kun tanssit ovat käynnissä (set_lava_live).
	lava_band = HumppaBand.new()
	lava_band.position = LavanTalo.LAVA_ST + Vector3(0, 1.0, 0)
	lava_band.rotation.y = PI  # yleisö (bändin -Z) tanssilattialle
	root.add_child(lava_band)
	lava_band.visible = false
	_lava_root = root  # bändi ja väki rakennetaan vasta tanssien alkaessa (hahmot ovat raskaita)
	_build_lava_lot(lv)
	_build_lava_fence(lv)
	_build_lava_youth(lv)
	_build_lava_gate(lv)


## Lavan parkkipaikka aidan ulkopuolella portin edessä: Pahalahdentie (sora) päättyy tähän, ja autot jäävät tänne. Aidan
## sisäpuoli (piha, lavan ovi) on kävelyaluetta: mopon ajoalue ei ulotu portin läpi (_build_drive_mask_calc). Parkin paikka
## ja mitat ovat tie.json:n kohdassa lava.lot (tools/vaala_asematie.py); mopo jää portin viereiseen ruutuun (lava_park).
var lava_park := Vector3.ZERO  # mopon paikka parkissa portin vieressä
func _build_lava_lot(lv: Dictionary) -> void:
	var lot: Dictionary = lv.get("lot", {})
	if lot.is_empty():
		return
	var c := Vector2(lot.c[0], lot.c[1])
	var ax := Vector2(lot.ax[0], lot.ax[1])
	var front := Vector2(lot.front[0], lot.front[1])
	var ua: float = lot.ua
	var nb: int = lot.nb
	var v0: float = lot.v0
	var g := Vector2(lv.gate[0], lv.gate[1])
	var bay := clampi(int(floorf((((g - c).dot(ax)) - ua) / LOT_BAY_W)), 0, nb - 1)
	var pp := c + ax * (ua + (bay + 0.5) * LOT_BAY_W) + front * (v0 + LOT_BAY_D / 2.0)
	lava_park = Vector3(pp.x, h(pp.x, pp.y), pp.y)
	_lava_cars.clear()
	for cp: Vector2 in _lot_build(c, ax, front, ua, nb, v0, float(lot.aisle), [pp], true):
		_lava_cars.append(cp)


## 90-luvun nuorison lavahommat: aidan järvenpuoleisen pään ympäri kahlataan pummilla sisään (pummi_out maalla aidan
## ulkopuolella, pummi_in sisäpuolella), ja aidan takana metsässä porukka ryyppää nuotiolla mopot puiden välissä
## ja kasettisoitin soimassa (party_pos). main.gd: ovet "pummi" ja "bileet".
var pummi_out := Vector3.ZERO
var pummi_in := Vector3.ZERO
## Kahlausalue aidan vesipään ympärillä: pohja on vyötäröä myöten (tools/kartta/vaala_rannat.py), joten aidan pään voi kiertää.
var _wade_c := Vector2.INF
var _wade_r := 0.0
## Juhannuskokko lavan niemen rannassa aidan ulkopuolella (main.gd: pino juhannuksena, palaa KOKKO_AIKA).
var kokko_pos := Vector3.INF
var _kokko: Node3D
var _kokko_este: StaticBody3D
var _kokko_fire: Node3D
var _kokko_people: Node3D
var party_pos := Vector3.ZERO
var _bileiden_kuuset: Array = []  # nuotiopaikan kuusikko: samaan metsäsolmuun lavan lehdon kanssa (_build_lava_grounds)
var party_people: Array[Node3D] = []


func _build_lava_youth(lv: Dictionary) -> void:
	var pts: Array = lv.get("fence", [])
	if pts.size() < 2:
		return
	var lc := Vector2(lv.x, lv.z)
	# Pummireitti: aidan viimeisen pätkän vesipäästä kohti kulmaa, ensimmäinen kuiva kohta rannassa.
	var a := Vector2(pts[-1][0], pts[-1][1])
	var b := Vector2(pts[-2][0], pts[-2][1])
	var dir := (b - a).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	if nrm.dot(lc - a) > 0.0:
		nrm = -nrm  # nrm osoittaa aidan ulkopuolelle
	var shore := Vector2.INF
	for k in int(a.distance_to(b)):
		var q := a + dir * k
		if not wet(q.x, q.y, 0.3) and not wet(q.x + nrm.x * 3.0, q.y + nrm.y * 3.0, 0.3) and not wet(q.x - nrm.x * 3.0, q.y - nrm.y * 3.0, 0.3):
			shore = q + dir * 2.0
			break
	_wade_c = a
	_wade_r = (a.distance_to(shore) if shore != Vector2.INF else 10.0) + 9.0
	if shore != Vector2.INF:
		var po := shore + nrm * 2.5
		var pn := shore - nrm * 2.5
		pummi_out = Vector3(po.x, h(po.x, po.y), po.y)
		pummi_in = Vector3(pn.x, h(pn.x, pn.y), pn.y)
		doors.append({"id": "pummi", "pos": pummi_out, "out": Vector3(nrm.x, 0, nrm.y), "r": 4.0, "walk": true, "hint": "pummilla",
			"text": "Pummilla lavan pihalle järven kautta (kahlaa aidan pään ympäri)"})
		var kq := _kokon_paikka(shore, dir, nrm)
		if kq != Vector2.INF:
			_build_kokko(kq, -dir)
			doors.append({"id": "kokko", "pos": kokko_pos + Vector3(nrm.x, 0, nrm.y) * 3.5, "out": Vector3(nrm.x, 0, nrm.y), "r": 5.0,
				"walk": true, "hint": "kokolle", "text": "Juhannuskokko rannalla"})
		# Polku on tallattu rannan kaislikkoon: muutama lankku märkään kohtaan.
		for k in 3:
			var q := shore + dir * (-1.5 - k * 1.2) + nrm * 0.8
			var pl := B.mesh(self, B.boxm(Vector3(1.6, 0.06, 0.3)), Vector3(q.x, maxf(h(q.x, q.y), water_level) + 0.04, q.y), Color(0.45, 0.35, 0.22))
			pl.rotation.y = atan2(dir.x, dir.y) + 0.2 * (k - 1)
	# Bileet aidan takana: metsässä aidan pitkän sivun ulkopuolella, lavan kohdalla.
	var fa := Vector2(pts[1][0], pts[1][1])
	var fb := Vector2(pts[2][0], pts[2][1])
	var fd := (fb - fa).normalized()
	var fn := Vector2(-fd.y, fd.x)
	if fn.dot(lc - fa) > 0.0:
		fn = -fn
	var along := clampf((lc - fa).dot(fd), 10.0, fa.distance_to(fb) - 10.0)
	var spot := Vector2.INF
	for off: float in [14.0, 18.0, 11.0, 22.0]:
		for sl: float in [0.0, -10.0, 10.0, -20.0]:
			var q := fa + fd * (along + sl) + fn * off
			if not wet(q.x, q.y, 1.0) and spot == Vector2.INF:
				spot = q
	if spot == Vector2.INF:
		return
	party_pos = Vector3(spot.x, h(spot.x, spot.y), spot.y)
	doors.append({"id": "bileet", "pos": party_pos, "out": Vector3(-fn.x, 0, -fn.y), "r": 6.0, "walk": true, "hint": "bileisiin",
		"text": "Porukka aidan takana metsässä: liity seuraan"})
	_build_party(spot, fn)


## Nuotio kivirenkaineen, kaatuneet tukit penkkeinä, porukka (tuulitakit ja farkut, pipot ja lippikset), kaksi mopoa,
## kasettisoitin (lavan humppa kuuluu aidan takaa) ja tyhjiä pulloja.
func _build_party(c: Vector2, away: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(c.x, h(c.x, c.y), c.y)
	add_child(root)
	B.nuotiokivet(root, Vector3.ZERO, 0.55, 10)
	load("res://scripts/cutscene.gd").nuotio(root)
	var fl := OmniLight3D.new()
	fl.position = Vector3(0, 0.8, 0)
	fl.light_color = Color(1.0, 0.6, 0.3)
	fl.omni_range = 7.0
	fl.light_energy = 1.2
	root.add_child(fl)
	var tukit: Array[Node3D] = []
	var logs := [[Vector3(0, 0, 1.9), 0.0], [Vector3(1.8, 0, -0.6), 1.25], [Vector3(-1.8, 0, -0.6), -1.25]]
	for lgd in logs:
		# Kaatunut mänty maan suunnassa: kaarnan ja sahauspinnan malli sama kuin pihan pölkyillä.
		var lg: Node3D = Pihatyokalut.polkky(2.2, 0.19, 0.21, tukit.size() + 3, 0.0, 0.7)
		var suunta := Vector3(cos(lgd[1]), 0, -sin(lgd[1]))
		var paa0: Vector3 = lgd[0] - suunta * 1.1
		var paa1: Vector3 = lgd[0] + suunta * 1.1
		paa0.y = _maa_y(root, paa0) + 0.18
		paa1.y = _maa_y(root, paa1) + 0.18
		var ylos := (paa1 - paa0).normalized()
		var sivu := ylos.cross(Vector3.UP).normalized()
		lg.transform = Transform3D(Basis(sivu, ylos, sivu.cross(ylos)), paa0)
		root.add_child(lg)
		tukit.append(lg)
	var looks := [
		{"shirt": Color(0.1, 0.35, 0.6), "pants": Color(0.25, 0.32, 0.5), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari", "hair": "Hair_Buzzed",
			"hair_color": Color(0.7, 0.55, 0.3), "height": 1.76, "bulk": -0.6, "shoulders": -0.5, "tracksuit": {"a": Color(0.9, 0.2, 0.3), "b": Color(0.1, 0.35, 0.6)}},
		{"model": "female", "shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.3, 0.38, 0.55), "shoes": Color(0.15, 0.15, 0.15), "shoe": "sandaali", "hair": "Hair_Long",
			"hair_color": Color(0.85, 0.75, 0.5), "height": 1.66, "bulk": -0.5},
		{"shirt": Color(0.2, 0.45, 0.2), "pants": Color(0.15, 0.15, 0.17), "shoes": Color(0.2, 0.2, 0.2), "shoe": "lenkkari", "hair": "Hair_Long",
			"hair_color": Color(0.15, 0.1, 0.08), "height": 1.82, "bulk": -0.7, "shoulders": -0.6},
		{"model": "female", "shirt": Color(0.6, 0.1, 0.45), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari", "hair": "Hair_Buns",
			"hair_color": Color(0.35, 0.2, 0.1), "height": 1.62, "bulk": -0.6},
	]
	var seats := [[Vector3(-0.5, 0.0, 1.9), "Sitting_Idle"], [Vector3(0.5, 0.0, 1.9), "Sitting_Talking"], [Vector3(1.75, 0.0, -0.6), "Sitting_Idle"],
		[Vector3(-1.2, 0.0, -1.6), "Idle_Talking"]]
	for i in looks.size():
		var ch := Looks.make(root, looks[i])
		ch.position = seats[i][0]
		ch.rotation.y = B.yaw_to(-seats[i][0])
		ch.play(seats[i][1], 0.0)
		ch.set_meta("nimi", "bileet %d" % (i + 1))
		if seats[i][1].begins_with("Sitting"):  # tukin päällä kasvot nuotioon, kengät maassa
			var eteen := -Vector3(seats[i][0]).normalized()
			if i < 2:
				eteen = Vector3(0, 0, -1)
			Pose.istu_pinnalle(ch, tukit[mini(i, 2) - (1 if i > 0 else 0)], Vector2(ch.position.x, ch.position.z), eteen, _maa_y(root, ch.position + eteen * 0.5))
		else:
			ch.position.y = _maa_y(root, ch.position)
		party_people.append(ch)
		if i == 2:
			Looks.add_cap(ch)
	# Pullot ja tölkit.
	_porukan_juomat(root, [["pullo:lapin_kuuma", Vector2(-0.9, 1.4)], ["pullo:koffi", Vector2(0.9, 1.3)], ["pullo:lapin_kuuma", Vector2(1.3, -0.2)],
		["viina:kossu", Vector2(-1.5, 0.6), true], ["tolkki:lonkero", Vector2(0.2, 1.45)]])
	# Kasettisoitin tukilla ja musiikki (aidan takaa kuuluva humppa).
	var bb := Mankka.mankka()
	bb.position = Vector3(-0.98, 0, 1.9)
	bb.position.y = _maa_y(root, bb.position) + 0.37
	bb.rotation.y = PI - 0.15
	root.add_child(bb)
	var mus := AudioStreamPlayer3D.new()
	var st90: AudioStream = load("res://scripts/headphones.gd").random_90s()
	mus.stream = st90 if st90 != null else Sfx.music_stream()  # kasetilla 90-luvun eurodancea
	mus.bus = "Music"
	mus.volume_db = -14.0
	mus.unit_size = 3.0
	mus.max_distance = 30.0
	mus.autoplay = true
	bb.add_child(mus)
	# Mopot puiden välissä.
	for k in 2:
		var mp := Node3D.new()
		var q := Vector3(away.x, 0, away.y) * (3.6 + k * 1.2) + Vector3(-away.y, 0, away.x) * (k * 1.6 - 0.8)
		mp.position = q
		mp.rotation.y = atan2(away.y, -away.x) + k * 0.4
		root.add_child(mp)
		mp.position.y = _maa_y(root, q)
		load("res://scripts/mopo.gd").build_model(mp, ["krossi", "sportti"][k], [Color(0.85, 0.72, 0.08), Color(0.72, 0.09, 0.07)][k], {"tuki": true})
	var body := StaticBody3D.new()
	root.add_child(body)
	body.add_child(B.box_shape(Vector3(1.2, 0.6, 1.2), Vector3(0, 0.3, 0)))  # nuotiota ei kävellä läpi
	# Kuusikko ympärillä (aidan puolelle aukko, josta lavan valot näkyvät).
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var dirv := Vector2.from_angle(a)
		if dirv.dot(-away) > 0.6:
			continue
		var r := 5.5 + float(k % 3) * 1.6
		var tp := Vector3(dirv.x * r, 0, dirv.y * r)
		var th := 6.0 + float((k * 7) % 4)
		var gy := h(c.x + tp.x, c.y + tp.z) - root.position.y
		_bileiden_kuuset.append({"pos": Vector3(c.x + tp.x, root.position.y + gy, c.y + tp.z), "h": th + 1.5, "sp": Forest.SPRUCE})
		body.add_child(B.box_shape(Vector3(0.4, 2.0, 0.4), tp + Vector3(0, gy + 1.0, 0)))


## Lavan aita: 2 m lautatarha punamullattuna, tolpat 2,4 m välein; päät vedessä (tolpat pohjaan asti), portti
## Pahalahdentiellä auki (portinpielet ja aukaistut lehdet). Törmäys aidalle, ei portille.
func _build_lava_fence(lv: Dictionary) -> void:
	var pts: Array = lv.get("fence", [])
	if pts.size() < 2:
		return
	var gate := Vector2.INF
	if lv.get("gate") != null:
		gate = Vector2(lv.gate[0], lv.gate[1])
	var gw: float = lv.get("gate_w", 6.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	add_child(body)
	var red := Color(0.44, 0.125, 0.085, B.PINTA_PYSTY)  # punamullattu pystylauta
	var post := B.boxm(Vector3(0.14, 1.0, 0.14))
	# Aita kahtena pätkänä portin molemmin puolin (portti on ensimmäisellä, joen puoleisella sivulla).
	var line: Array[Vector2] = []
	for q in pts:
		line.append(Vector2(q[0], q[1]))
	var runs: Array = [line]
	if gate != Vector2.INF:
		var gd0 := (line[1] - line[0]).normalized()
		var g0 := gate - gd0 * gw / 2.0
		var g1 := gate + gd0 * gw / 2.0
		runs = [[line[0], g0], [g1] + line.slice(1)]
	for run: Array in runs:
		for s in run.size() - 1:
			_fence_run(st, body, run[s], run[s + 1], post)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.aine(red)
	add_child(mi)
	if gate == Vector2.INF:
		return
	# Portinpielet ja lehdet auki sisäänpäin (etelään).
	var a0 := Vector2(pts[0][0], pts[0][1])
	var a1 := Vector2(pts[1][0], pts[1][1])
	var gd := (a1 - a0).normalized()
	for sg in [-1.0, 1.0]:
		var gp: Vector2 = gate + gd * sg * gw / 2.0
		var gy: float = h(gp.x, gp.y)
		B.mesh(self, B.boxm(Vector3(0.25, 2.6, 0.25)), Vector3(gp.x, gy + 1.3, gp.y), red.darkened(0.2))
		var leaf := B.mesh(self, B.boxm(Vector3(0.05, 1.8, gw / 2.0 - 0.2)), Vector3.ZERO, red)
		var inward := Vector2(-gd.y, gd.x) if (Vector2(lv.x, lv.z) - gate).dot(Vector2(-gd.y, gd.x)) > 0.0 else Vector2(gd.y, -gd.x)
		var lc: Vector2 = gp + inward * (gw / 4.0)
		leaf.position = Vector3(lc.x, gy + 1.05, lc.y)
		leaf.rotation.y = atan2(inward.x, inward.y)
	var plate := B.sign_plate(self, "OULUJÄRVEN LAVA", Color(0.95, 0.92, 0.82), Color(0.5, 0.1, 0.08), 0.45, 64, Color(0.5, 0.1, 0.08), "funkis", {"laji": Kyltit.PUU, "kuluma": 0.6})
	var outward := (gate - Vector2(lv.x, lv.z)).normalized()
	# Kyltti aidan ulkopinnassa: suunta on aidan normaali, ei lavan keskeltä portille (vinossa kyltti jäi aidan sisään, V-650).
	var normaali := Vector2(-gd.y, gd.x) if Vector2(-gd.y, gd.x).dot(outward) > 0.0 else Vector2(gd.y, -gd.x)
	var sp: Vector2 = gate + gd * (gw / 2.0 + 1.6) + normaali * 0.145
	plate.position = Vector3(sp.x, h(sp.x, sp.y) + 1.6, sp.y)
	plate.rotation.y = atan2(normaali.x, normaali.y)
	_lava_kyltti = plate



## Aidan suora pätkä a -> b: tolpat 2,4 m välein, lautaseinä ja johteet tolppien välissä, törmäys seinälle. Maalla
## seinä seuraa maata, vedessä se ulottuu pinnan alle ja tolpat pohjaan.
func _fence_run(st: SurfaceTool, body: StaticBody3D, a: Vector2, b: Vector2, post: Mesh) -> void:
	var top := func(p: Vector2) -> float: return maxf(h(p.x, p.y), water_level) + 2.0
	var dir := (b - a).normalized()
	var n := maxi(1, int(ceil(a.distance_to(b) / 2.4)))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		var y0 := h(p.x, p.y) - 0.3
		var y1: float = top.call(p) + 0.1
		st.append_from(B.Verkot.kuori(post), 0, Transform3D(Basis().scaled(Vector3(1, y1 - y0, 1)), Vector3(p.x, (y0 + y1) / 2.0, p.y)))
	for k in n:
		var p0 := a.lerp(b, float(k) / n)
		var p1 := a.lerp(b, float(k + 1) / n)
		var m := (p0 + p1) / 2.0
		var y0 := minf(h(p0.x, p0.y), h(p1.x, p1.y)) + 0.08
		if y0 < water_level:
			y0 = water_level - 0.3  # vedessä lauta ulottuu pinnan alle
		var y1: float = minf(top.call(p0), top.call(p1))
		var seg_len := p0.distance_to(p1)
		var xf := Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(m.x, (y0 + y1) / 2.0, m.y))
		st.append_from(B.Verkot.kuori(B.boxm(Vector3(0.04, y1 - y0, seg_len))), 0, xf)
		# Johteet aidan toisella puolella ylhäällä ja alhaalla.
		for jy in [y0 + 0.25, y1 - 0.25]:
			st.append_from(B.Verkot.kuori(B.boxm(Vector3(0.05, 0.1, seg_len))), 0, Transform3D(xf.basis, Vector3(m.x, jy, m.y) + Vector3(dir.y, 0, -dir.x) * 0.045))
		var cs := B.box_shape(Vector3(0.2, y1 - y0 + 1.0, seg_len), Vector3(m.x, (y0 + y1) / 2.0, m.y))
		cs.rotation.y = atan2(dir.x, dir.y)
		body.add_child(cs)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


## Tienpinta maastoon sovitettuna (_conform, Terrain.conform_tri): nauha murtoviivaa pitkin, nivelet
## täytetään kiekoilla (ei kiiloja mutkiin), ja kolmiot leikataan maastoruudukon viivoilla, jolloin jokainen pala on
## täsmälleen yhden maastokolmion tasossa eikä maa pistä läpi eikä pinta roiku ilmassa. lift = korkeus maanpinnasta.
## Päät ovat suorat (risteyksessä toisen tien päälle ei jää pyöristystä); round_ends pyöristää ne.
func _ribbon(st: SurfaceTool, pts: PackedVector2Array, half: float, lift: float, round_ends := false) -> void:
	var tris := PackedVector3Array()
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if a.distance_to(b) < 0.01:
			continue
		var n := (b - a).normalized().orthogonal() * half
		for v in [a + n, b + n, b - n, a + n, b - n, a - n]:
			tris.append(Vector3(v.x, 0.0, v.y))
	for i in pts.size():
		var is_end := i == 0 or i == pts.size() - 1
		if is_end and not round_ends:
			continue
		if not is_end:
			# Suorilla pätkillä (tiheä näytteistys) kiekkoa ei tarvita, vain mutkissa.
			var d0 := pts[i] - pts[i - 1]
			var d1 := pts[i + 1] - pts[i]
			if d0.length() < 0.01 or d1.length() < 0.01:
				continue
			if absf(d0.angle_to(d1)) < 0.03:
				# Loiva nivel: kiila molemmin puolin (pätkien kulmien väliin jäi muuten kapea rako, josta piennar tai
				# maasto pilkotti vaaleana poikkiviivana). Kiertosuunta kuten nauhassa (ristitulon y < 0).
				var n0 := d0.normalized().orthogonal() * half
				var n1 := d1.normalized().orthogonal() * half
				for sg in [1.0, -1.0]:
					var w0: Vector2 = pts[i] + n0 * sg
					var w1: Vector2 = pts[i] + n1 * sg
					if (w0 - pts[i]).cross(w1 - pts[i]) < 0.0:
						var tmp := w0
						w0 = w1
						w1 = tmp
					for v in [pts[i], w0, w1]:
						tris.append(Vector3(v.x, 0.0, v.y))
				continue
		var p := pts[i]
		for k in 12:
			var a0 := TAU * k / 12.0
			var a1 := TAU * (k + 1) / 12.0
			tris.append(Vector3(p.x, 0.0, p.y))
			tris.append(Vector3(p.x + cos(a0) * half, 0.0, p.y + sin(a0) * half))
			tris.append(Vector3(p.x + cos(a1) * half, 0.0, p.y + sin(a1) * half))
	var out := PackedVector3Array()
	for t in range(0, tris.size() - 2, 3):
		_conform(tris[t], tris[t + 1], tris[t + 2], out)
	st.set_normal(Vector3.UP)
	for v in out:
		st.add_vertex(Vector3(v.x, h(v.x, v.z) + lift, v.z))


## Soranauha, jonka pisteväri kertoo paikan nauhan poikkisuunnassa: sora.gdshader tekee siitä epätasaisen reunan. Kolmioita on yhtä monta kuin
## tavallisessa nauhassa (_ribbon). COLOR: r = poikkisuunta -l..l (0..1), g = puolileveys l / 8 m, b = matka tien päästä / 8 m.
## paat: myös tien päät häipyvät.
func _soranauha(st: SurfaceTool, pts: PackedVector2Array, half: float, lift: float, paat := true) -> void:
	var l := half + 0.12  # rosoinen reuna vie keskimäärin saman verran
	var viimeinen := pts.size() - 2
	var out := PackedVector3Array()
	st.set_normal(Vector3.UP)
	for i in viimeinen + 1:
		var a := pts[i]
		var b := pts[i + 1]
		if a.distance_to(b) < 0.01:
			continue
		var d := (b - a).normalized()
		var n := d.orthogonal()
		var e := n * l
		out.clear()
		for q: Array in [[a + e, b + e, b - e], [a + e, b - e, a - e]]:
			_conform(Vector3(q[0].x, 0, q[0].y), Vector3(q[1].x, 0, q[1].y), Vector3(q[2].x, 0, q[2].y), out)
		for v in out:
			var p := Vector2(v.x, v.z)
			var paa := 8.0
			if paat and i == 0:
				paa = (p - a).dot(d)
			if paat and i == viimeinen:
				paa = minf(paa, (b - p).dot(d))
			st.set_color(Color(0.5 + (p - a).dot(n) * 0.5 / l, l / 8.0, clampf(paa / 8.0, 0.0, 1.0)))
			st.add_vertex(Vector3(v.x, h(v.x, v.z) + lift, v.z))
		if i == 0:
			continue
		var d0 := a - pts[i - 1]
		if d0.length() < 0.01:
			continue
		out.clear()
		var kulma := d0.angle_to(d)
		if absf(kulma) < 0.03:  # loiva nivel: kiila kuten _ribbon
			for sg: float in [1.0, -1.0]:
				var w0 := a + d0.normalized().orthogonal() * l * sg
				var w1 := a + e * sg
				if (w0 - a).cross(w1 - a) < 0.0:
					var tmp := w0
					w0 = w1
					w1 = tmp
				_conform(Vector3(a.x, 0, a.y), Vector3(w0.x, 0, w0.y), Vector3(w1.x, 0, w1.y), out)
		else:
			for k in 12:
				var a0 := TAU * k / 12.0
				var a1 := TAU * (k + 1) / 12.0
				_conform(Vector3(a.x, 0, a.y), Vector3(a.x + cos(a0) * l, 0, a.y + sin(a0) * l), Vector3(a.x + cos(a1) * l, 0, a.y + sin(a1) * l), out)
		for v in out:
			st.set_color(Color(0.5 + Vector2(v.x, v.z).distance_to(a) * 0.5 / l, l / 8.0, 1.0))
			st.add_vertex(Vector3(v.x, h(v.x, v.z) + lift, v.z))


## Leikkaa kolmion maastoruudukon viivoilla (x, z ja lävistäjä x + z kuten h():n kolmioinnissa).
func _conform(a: Vector3, b: Vector3, c: Vector3, out: PackedVector3Array) -> void:
	Terrain.conform_tri(a, b, c, out, Vector2(_x0, _z0), _cell)


## Keskiviivan katkoviiva (3 m viiva / 6 m väli, leveys 0,24 m) tien päälle, päistä marginaali
## (risteyksessä ei viivaa toisen tien päällä).
func _dashes(st: SurfaceTool, pts: PackedVector2Array, lift: float, margin := 6.0) -> void:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var at := 0.0
	var t := margin
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		if seg < 0.01:
			continue
		var d := (b - a) / seg
		while t < at + seg and t + 3.0 < total - margin:
			var t1 := minf(t + 3.0, at + seg)
			_ribbon(st, PackedVector2Array([a + d * (t - at), a + d * (t1 - at)]), 0.12, lift)
			t += 9.0
		at += seg


# --- Vaalan satama (Venesatama, tools/vaala_satama.py) -----------------------------------------------------------

const SATAMA_DECK := 0.7     # laiturin kansi vedenpinnan yläpuolella
const SATAMA_PIER_W := 2.2
const SATAMA_HEAD := Vector2(7.0, 2.4)  # T-pään leveys ja syvyys
const SATAMA_FINGER := Vector2(5.0, 1.4)  # sormilaituri: pituus sivuun, leveys
const SATAMA_BOAT_X := 2.6   # muskelivene laiturin kyljessä (laiturin keskiviivalta)
var satama_door := Vector3.ZERO  # laiturin juuri kannella (ovi "satama")
var satama_dock := Vector3.ZERO  # laiturin kärki kannen tasolla
var satama_dir := Vector2.ZERO   # laiturilta järvelle
var satama_park := Vector3.ZERO  # parkkipaikan keskus
var satama_boat: Node3D          # parkissa oleva muskelivene (main.gd piilottaa ajon ajaksi)
var satama_boat_tf := Transform3D.IDENTITY  # veneen paikka parkissa (Vaalan kehyksessä)
var satama_rowboat: Node3D       # Aarnen soutuvene pääsillan vasemmalla kyljellä (muikku_game.gd)
var satama_rowboat_tf := Transform3D.IDENTITY
var muikku_door := Vector3.ZERO   # Aarnen kohta pääsillalla (ovi "muikku")
var aarne: Node3D
var _sat_xf := Transform3D.IDENTITY  # laiturin kehys: origo juurella kannen korkeudella, +Z järvelle, +X sivulle


## Keskimmäisen pinta laavun rannassa piirretyn veden mukaan (water_y): datan north_lakes-taso (122,74) on Oulujärven,
## ja sillä laituri ja soutuvene jäivät 13 m maan alle (tools/testit/maan_alla.gd).
func _keskimmainen_wl() -> float:
	var lay: Dictionary = load(MOKKI_PATH).keskimmainen_layout()
	var g := _site_pt(_north_anchor.laavu[0], _north_anchor.laavu[1], (lay.q as Vector2) + (lay.d as Vector2) * 4.0)
	return water_y(g.x, g.y)


## Vedenpinnan korkeus kohdassa: lähimmän vesiruudun pohja + 1,2 (kuten _build_water), muuten järven taso.
func water_y(x: float, z: float) -> float:
	var i0 := int(roundf((x - _x0) / _cell))
	var j0 := int(roundf((z - _z0) / _cell))
	for r in 6:
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if maxi(absi(di), absi(dj)) != r:
					continue
				var i := i0 + di
				var j := j0 + dj
				if i >= 0 and j >= 0 and i < _nx and j < _nz and _codes[j * _nx + i] == WATER:
					return _vesipinta(j * _nx + i)
	return water_level


## Sataman laiturien ja moottoriveneen (T-pää, sormilaituri) suorakaiteet laiturin kehyksessä [x0, z0, x1, z1].
func _sat_rects() -> Array:
	var sd: Dictionary = data.satama
	var dl: float = sd.dock_len
	return [Rect2(-SATAMA_PIER_W / 2.0, -0.5, SATAMA_PIER_W, dl + 0.5),
		Rect2(-SATAMA_HEAD.x / 2.0, dl - SATAMA_HEAD.y / 2.0, SATAMA_HEAD.x, SATAMA_HEAD.y),
		Rect2(SATAMA_PIER_W / 2.0, dl - 10.1, SATAMA_FINGER.x, SATAMA_FINGER.y)]


## Voiko vene olla kohdassa (x, z): vedessä, avovedessä (ei rannan vieressä), ei laiturien, lavan aidan eikä sillan
## kohdalla, ja yhteydessä satamaan (maski lasketaan kerran, _boat_mask). Tarkan ruudukon ulkopuoli on aina false.
func boat_free(x: float, z: float) -> bool:
	if not data.has("satama"):
		return false
	var m: PackedByteArray = _boat_mask()
	var i := int(roundf((x - _x0) / _cell))
	var j := int(roundf((z - _z0) / _cell))
	if i < 0 or j < 0 or i >= _nx or j >= _nz or m[j * _nx + i] == 0:
		return false
	var sd: Dictionary = data.satama
	var d := Vector2(sd.dir[0], sd.dir[1])
	var rel := Vector2(x - sd.x, z - sd.z)
	var lp := Vector2(rel.dot(Vector2(d.y, -d.x)), rel.dot(d))  # laiturin kehys: x sivulle, y järvelle
	for r: Rect2 in _sat_rects():
		if r.grow(0.2).has_point(lp):
			return false
	if _lp_dir != Vector2.ZERO:
		var lrel := Vector2(x, z) - _lp_root
		var llp := Vector2(lrel.dot(Vector2(_lp_dir.y, -_lp_dir.x)), lrel.dot(_lp_dir))
		for r: Rect2 in _lp_rects():
			if r.grow(0.2).has_point(llp):
				return false
	if ponkkari_tf != Transform3D.IDENTITY:
		var pq := ponkkari_tf.affine_inverse() * Vector3(x, ponkkari_tf.origin.y, z)
		if Rect2(-4.5, -12.0, 4.7, 14.4).has_point(Vector2(pq.x, pq.z)):
			return false
	return true


## Maankäytön ruudukko karttoja varten (tutka ja paperikartta): aallonmurtajat ovat maata, vaikka maastossa niiden ruudut ovat vettä.
func kartan_koodit() -> PackedByteArray:
	if _murtaja_ruudut.is_empty():
		return _codes
	var c := _codes.duplicate()
	for q: int in _murtaja_ruudut:
		c[q] = _murtaja_ruudut[q]
	return c


## Veneen alue: vesiruudut, joihin pääsee laiturilta 4-naapuruudun täytöllä, kun rannan ja kaikkien ei-vesiruutujen
## viereiset ruudut, lavan aidan (3 m) ja Oulujoen sillan (20 m) ja satama-altaan aallonmurtajien (6 m) ympäristö on jätetty pois.
func _boat_mask() -> PackedByteArray:
	if _memo.has(alue + "/boat"):
		return _memo[alue + "/boat"]
	var sd: Dictionary = data.satama
	var near := PackedByteArray()
	near.resize(_nx * _nz)
	var blocked := PackedByteArray()
	blocked.resize(_nx * _nz)
	var fence: Array = data.get("lava", {}).get("fence", [])
	for k in fence.size() - 1:
		var a := Vector2(fence[k][0], fence[k][1])
		var b := Vector2(fence[k + 1][0], fence[k + 1][1])
		var steps := ceili(a.distance_to(b) / 2.0)
		for s in steps + 1:
			_sat_block(blocked, a.lerp(b, float(s) / steps), 3.0 + _cell * 0.5)
	for br in data.bridges:
		for q in range(int(br[0]), int(br[1]) + 1):
			_sat_block(blocked, Vector2(road[q][0], road[q][2]), 20.0)
	if not _murtaja_ruudut.is_empty():
		Aallonmurtaja.venelta_pois(func(p: Vector2, r: float) -> void: _sat_block(blocked, p, r))
	var mask := PackedByteArray()
	mask.resize(_nx * _nz)
	var d := Vector2(sd.dir[0], sd.dir[1])
	var tip := Vector2(sd.x, sd.z) + d * (float(sd.dock_len) + 3.0)
	var start := Vector2i(int(roundf((tip.x - _x0) / _cell)), int(roundf((tip.y - _z0) / _cell)))
	var stack: Array[Vector2i] = [start]
	var ok := func(i: int, j: int) -> bool:
		if i < 1 or j < 1 or i >= _nx - 1 or j >= _nz - 1:
			return false
		for dj in [-1, 0, 1]:
			for di in [-1, 0, 1]:
				if _codes[(j + dj) * _nx + i + di] != WATER:
					return false
		return blocked[j * _nx + i] == 0
	var count := 0
	var edge := false
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		var q := c.y * _nx + c.x
		if mask[q] != 0 or not ok.call(c.x, c.y):
			continue
		mask[q] = 1
		count += 1
		if c.x >= _nx - 3 or c.y >= _nz - 3:
			edge = true
		stack.append_array([Vector2i(c.x + 1, c.y), Vector2i(c.x - 1, c.y), Vector2i(c.x, c.y + 1), Vector2i(c.x, c.y - 1)])
	if B.diag():  # vain testiajoissa
		print("VAALA venemaski %d ruutua, saavuttaa tarkan alueen kaakkoisreunan: %s" % [count, edge])
	_memo[alue + "/boat"] = mask
	return mask


func _sat_block(blocked: PackedByteArray, p: Vector2, r: float) -> void:
	var rc := ceili(r / _cell)
	var i0 := int(roundf((p.x - _x0) / _cell))
	var j0 := int(roundf((p.y - _z0) / _cell))
	for j in range(maxi(j0 - rc, 0), mini(j0 + rc, _nz - 1) + 1):
		for i in range(maxi(i0 - rc, 0), mini(i0 + rc, _nx - 1) + 1):
			if Vector2(_x0 + i * _cell, _z0 + j * _cell).distance_to(p) <= r:
				blocked[j * _nx + i] = 1


## Satama: pääsiltalaituri T-päällä ja sormilaituri (pukit pohjaan, kansi vedenpinnan yläpuolella), rantakivetys,
## pollarit, kaksi soutuvenettä, muskelivene laiturin kyljessä, sorapihan parkki, auto ja kyltti. Ovi "satama"
## laiturin juuressa: E käynnistää ajon (main.gd).
func _build_satama() -> void:
	if not data.has("satama"):
		return
	var sd: Dictionary = data.satama
	var d := Vector2(sd.dir[0], sd.dir[1])
	var side := Vector2(d.y, -d.x)  # laiturin +X
	var dl: float = sd.dock_len
	var root := Vector2(sd.x, sd.z)
	var wy := water_y(root.x + d.x * dl, root.y + d.y * dl)
	var dy := wy + SATAMA_DECK
	var yaw := atan2(d.x, d.y)
	_sat_xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(root.x, dy, root.y))
	satama_dir = d
	satama_door = _sat_xf * Vector3(0, 0, 2.0)
	satama_dock = _sat_xf * Vector3(0, 0, dl)
	var wood := Color(0.6, 0.45, 0.3)
	var dark := Color(0.33, 0.24, 0.16)
	var pile_c := Color(0.27, 0.2, 0.14)
	var dock := StaticBody3D.new()
	dock.set_meta("ground", true)
	dock.transform = _sat_xf
	add_child(dock)
	var pw := SATAMA_PIER_W
	# Pääsilta: kansilaudat poikittain (saumat), reunapalkit ja alapalkit.
	B.mesh(dock, B.boxm(Vector3(pw, 0.1, dl)), Vector3(0, -0.05, dl / 2.0), wood)
	var hd := SATAMA_HEAD
	B.mesh(dock, B.boxm(Vector3(hd.x, 0.1, hd.y)), Vector3(0, -0.05, dl), wood)
	var fg := SATAMA_FINGER
	var fz := dl - 9.4
	B.mesh(dock, B.boxm(Vector3(fg.x, 0.1, fg.y)), Vector3(pw / 2.0 + fg.x / 2.0, -0.05, fz), wood.darkened(0.06))
	for k in int(dl / 0.8):
		B.mesh(dock, B.boxm(Vector3(pw, 0.012, 0.025)), Vector3(0, 0.002, 0.4 + k * 0.8), dark)
	for k in int(hd.y / 0.8):
		B.mesh(dock, B.boxm(Vector3(hd.x, 0.012, 0.025)), Vector3(0, 0.002, dl - hd.y / 2.0 + 0.4 + k * 0.8), dark)
	for k in int(fg.x / 0.8):
		B.mesh(dock, B.boxm(Vector3(0.025, 0.012, fg.y)), Vector3(pw / 2.0 + 0.4 + k * 0.8, 0.002, fz), dark)
	for sx in [-1.0, 1.0]:
		B.mesh(dock, B.boxm(Vector3(0.14, 0.2, dl)), Vector3(sx * (pw / 2.0 - 0.07), -0.2, dl / 2.0), dark)
	B.mesh(dock, B.boxm(Vector3(hd.x, 0.2, 0.14)), Vector3(0, -0.2, dl + hd.y / 2.0 - 0.07), dark)
	B.mesh(dock, B.boxm(Vector3(0.14, 0.2, fg.x)), Vector3(pw / 2.0 + fg.x / 2.0, -0.2, fz + fg.y / 2.0 - 0.07), dark).rotation.y = PI / 2.0
	# Törmäys kansille.
	dock.add_child(B.box_shape(Vector3(pw, 0.3, dl), Vector3(0, -0.15, dl / 2.0)))
	dock.add_child(B.box_shape(Vector3(hd.x, 0.3, hd.y), Vector3(0, -0.15, dl)))
	dock.add_child(B.box_shape(Vector3(fg.x, 0.3, fg.y), Vector3(pw / 2.0 + fg.x / 2.0, -0.15, fz)))
	# Luiska rannasta kannelle (maa on kantta korkeammalla).
	var rise := maxf(h(root.x, root.y) - dy, 0.0) + 0.06
	var run := maxf(1.4, rise * 2.2)
	var ramp := B.box_shape(Vector3(pw, 0.1, Vector2(run, rise).length()), Vector3.ZERO)
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, atan2(rise, run)), Vector3(0, -0.05 + rise / 2.0, -run / 2.0))
	dock.add_child(ramp)
	B.mesh(dock, B.boxm(Vector3(pw, 0.08, Vector2(run, rise).length())), Vector3(0, -0.05 + rise / 2.0 - 0.03, -run / 2.0), wood.darkened(0.1)).rotation.x = atan2(rise, run)
	# Pukit pohjaan (pohjan korkeus h() kunkin pukin kohdalla); rannalla maan sisään jäävät jätetään pois.
	var piles: Array[Vector3] = []
	for k in int(dl / 2.4) + 1:
		for sx in [-1.0, 1.0]:
			piles.append(Vector3(sx * (pw / 2.0 - 0.1), 0, minf(1.6 + k * 2.4, dl)))
	for sx in [-1.0, 1.0]:
		piles.append(Vector3(sx * (hd.x / 2.0 - 0.15), 0, dl + hd.y / 2.0 - 0.15))
		piles.append(Vector3(sx * (hd.x / 2.0 - 0.15), 0, dl - hd.y / 2.0 + 0.15))
	for k in 3:
		piles.append(Vector3(pw / 2.0 + 1.2 + k * 2.0, 0, fz + fg.y / 2.0 - 0.1))
		piles.append(Vector3(pw / 2.0 + 1.2 + k * 2.0, 0, fz - fg.y / 2.0 + 0.1))
	for pl in piles:
		var gp := _sat_xf * pl
		var bottom := h(gp.x, gp.z)
		if bottom > dy - 0.4:
			continue
		var top := 0.3 if int(pl.z * 10.0) % 3 == 0 else -0.02
		var ph := top - (bottom - dy) + 0.1
		B.mesh(dock, B.cyl(0.1, 0.1, ph, 8), Vector3(pl.x, top - ph / 2.0, pl.z), pile_c)
	# Pollarit pääsillan reunoilla ja T-pään kulmissa.
	var bollards: Array[Vector3] = []
	for k in 4:
		for sx in [-1.0, 1.0]:
			bollards.append(Vector3(sx * (pw / 2.0 - 0.18), 0.0, 3.0 + k * 3.2))
	for sx in [-1.0, 1.0]:
		bollards.append(Vector3(sx * (hd.x / 2.0 - 0.3), 0.0, dl + hd.y / 2.0 - 0.25))
	for bp in bollards:
		_pollari(dock, bp)
	# Lyhty T-päässä.
	B.mesh(dock, B.cyl(0.05, 0.06, 2.6, 8), Vector3(hd.x / 2.0 - 0.4, 1.3, dl + 0.2), Color(0.18, 0.18, 0.2))
	B.mesh(dock, B.boxm(Vector3(0.26, 0.3, 0.26)), Vector3(hd.x / 2.0 - 0.4, 2.7, dl + 0.2), Color(1.0, 0.92, 0.6))
	B.mesh(dock, B.boxm(Vector3(0.36, 0.06, 0.36)), Vector3(hd.x / 2.0 - 0.4, 2.89, dl + 0.2), Color(0.18, 0.18, 0.2))
	# Soutuveneet pääsillan toisella kyljellä köysissä pollareihin.
	for k in 2:
		var bz := dl - 4.5 - k * 4.2
		var rb := Node3D.new()
		rb.transform = _sat_xf * Transform3D(Basis(Vector3.UP, PI + (0.06 if k == 0 else -0.05)), Vector3(-2.0, wy - dy + Soutuvene.KELLUU, bz))
		add_child(rb)
		Soutuvene.rakenna(rb, {"airot_sisalla": true, "vari": Soutuvene.VIHREA if k == 0 else Color(0.4, 0.12, 0.09)})
		if k == 0:  # Aarnen vene: muikunverkoille (main.gd _start_muikku)
			satama_rowboat = rb
			satama_rowboat_tf = rb.transform
		_soutuveneen_koysi(rb, dock)
	# Muskelivene pääsillan kyljessä (peräpää sormilaituria vasten); main.gd käyttää satama_boat_tf:ää ajon alkuun ja loppuun.
	satama_boat_tf = _sat_xf * Transform3D(Basis(Vector3.UP, PI), Vector3(SATAMA_BOAT_X, wy - dy, dl - 4.9))
	satama_boat = Node3D.new()
	add_child(satama_boat)
	satama_boat.transform = satama_boat_tf
	Muskelivene.build(satama_boat)
	_veneen_koydet(satama_boat, dock, satama_boat_tf)
	_sat_shore(d, root, wy)
	Aallonmurtaja.rakenna(self)
	_sat_park(sd, d, side, yaw)
	# Kyltti kahdella tolpalla pihan ja laiturin rajalla.
	var sp := root - d * 4.0 + side * 5.6
	var sy := h(sp.x, sp.y)
	var plate := B.sign_plate(self, "VAALAN SATAMA\nSahanranta · Vierasvenepaikat", Color(0.1, 0.3, 0.5), Color(0.97, 0.97, 0.92), 0.34, 52, Color(0.95, 0.95, 0.9), "funkis", {"laji": Kyltit.PUU, "otsikko": true, "kuluma": 0.6})
	var pwid: float = plate.get_meta("width")
	plate.position = Vector3(sp.x, sy + 2.3, sp.y)
	plate.rotation.y = yaw
	for sx in [-1.0, 1.0]:
		var pp: Vector2 = sp + side * sx * (pwid / 2.0 + 0.06)
		B.mesh(self, B.cyl(0.05, 0.06, 2.7, 8), Vector3(pp.x, h(pp.x, pp.y) + 1.35, pp.y), Color(0.3, 0.22, 0.15))
	doors.append({"id": "satama", "pos": satama_door, "out": Vector3(-d.x, 0, -d.y), "r": dl * 0.8, "walk": true,
		"text": "Muskeliveneellä Oulujärvelle"})
	# Aarne, sataman muikkukalastaja, seisoo pääsillalla verkkokasan vieressä oman soutuveneensä kohdalla (ovi "muikku").
	aarne = Looks.make(self, Looks.AARNE)
	aarne.transform = _sat_xf * Transform3D(Basis(Vector3.UP, B.yaw_to(Vector3(-1, 0, 0))), Vector3(-0.45, 0, dl - 6.3))  # kasvot veneeseen (-X)
	aarne.play("Idle", 0.0)
	# Verkkokasa: litistettyjä vyyhtejä ja oranssit kohot päällä.
	for i in 3:
		var heap := B.mesh(dock, B.sphere(0.5, 10), Vector3(-0.4 + i * 0.12, 0.05 + i * 0.02, dl - 7.3 + i * 0.1), Color(0.72, 0.74, 0.64).darkened(i * 0.06))
		heap.scale = Vector3(0.7 - i * 0.15, 0.14, 0.55 - i * 0.1)
	for i in 5:
		B.mesh(dock, B.cyl(0.04, 0.04, 0.1, 8), Vector3(-0.55 + i * 0.09, 0.13, dl - 7.45 + (i % 2) * 0.22), Color(0.95, 0.55, 0.15), Vector3(0, i * 37.0, 90))
	# Kalalaatikko (sininen muovilaatikko, jäitä pohjalla).
	var crate := Vector3(0.35, 0.0, dl - 7.0)
	var blue := Color(0.2, 0.4, 0.62)
	B.mesh(dock, B.boxm(Vector3(0.5, 0.03, 0.34)), crate + Vector3(0, 0.015, 0), blue.darkened(0.2))
	for sx in [-1.0, 1.0]:
		B.mesh(dock, B.boxm(Vector3(0.5, 0.24, 0.025)), crate + Vector3(0, 0.12, sx * 0.16), blue)
		B.mesh(dock, B.boxm(Vector3(0.025, 0.24, 0.34)), crate + Vector3(sx * 0.24, 0.12, 0), blue)
	B.mesh(dock, B.boxm(Vector3(0.45, 0.05, 0.3)), crate + Vector3(0, 0.06, 0), Color(0.9, 0.95, 1.0))
	muikku_door = _sat_xf * Vector3(0.4, 0, dl - 4.7)  # Aarnesta n. 1,8 m, ettei paluu osu häneen
	doors.append({"id": "muikku", "pos": muikku_door, "out": Vector3(-d.x, 0, -d.y), "r": 3.5, "walk": true,
		"text": "Aarnen kanssa muikkuverkoille (aamupäivällä 8–12)"})


# --- Lintubongaus (Sahanrannan luontopolun pää, #111 idea 7) -----------------------------------------------------
## Polun (OSM "Sahanrannan luontopolku") eteläpäästä lähimmälle rannalle: seisomapaikka 4 m vesirajasta, katse järvelle.
## Paikalla luontopolun kyltti tolpassa (ovi "lintu", main.gd _start_lintu, lintu_game.gd). Paikka ja kyltti ovat
## pelin keksimiä: lintutornia Sahanrannassa ei löytynyt.
var lintu_spot := Vector3.ZERO
var lintu_dir := Vector3(0, 0, 1)


func _build_lintupaikka() -> void:
	var pts: Array = []
	for r in data.side_roads:
		if r.get("name", "") == "Sahanrannan luontopolku":
			pts = r.pts
	if pts.is_empty():
		return
	# Polun pää, joka on lähempänä vettä.
	var best := Vector3.INF
	var from := Vector3.ZERO
	for e in [pts[0], pts[pts.size() - 1]]:
		var p := Vector3(e[0], 0, e[1])
		for a in 32:
			var d := Vector3(cos(a * TAU / 32.0), 0, sin(a * TAU / 32.0))
			for st in range(2, 160, 2):
				var w := p + d * st
				if code_at(w.x, w.z) == WATER:
					if best == Vector3.INF or w.distance_to(p) < best.distance_to(from):
						best = w
						from = p
					break
	if best == Vector3.INF:
		return
	var dir := (best - from).normalized()
	var sp := best - dir * 4.0
	while code_at(sp.x, sp.z) == WATER and sp.distance_to(from) > 2.0:
		sp -= dir
	sp.y = h(sp.x, sp.z)
	lintu_spot = sp
	lintu_dir = dir
	# Kyltti tolpassa seisomapaikan vieressä, kasvot polulle päin.
	var side := Vector3(dir.z, 0, -dir.x)
	var post_p := sp - dir * 1.2 + side * 1.6
	post_p.y = h(post_p.x, post_p.z)
	var post := Node3D.new()
	post.position = post_p
	post.rotation.y = B.yaw_to(-dir)
	add_child(post)
	var plate := B.sign_plate(post, "SAHANRANNAN LUONTOPOLKU\nLintujen tarkkailupaikka", Color(0.12, 0.3, 0.18),
		Color(0.96, 0.94, 0.82), 0.36, 40, Color(0.85, 0.8, 0.6), "funkis", {"laji": Kyltit.PUU, "otsikko": true, "yksi": true})
	Kyltit.skaalaa(plate, 0.5)  # ennen 4,6 m leveä taulu yhden kepin nenässä
	plate.position = Vector3(0, 1.35, 0.06)
	Kyltit.jaloille(plate, -0.15)
	# Matala kivi, jolle voi nousta (kivikkoista rantaa).
	B.kivi(self, 5, 0.5, sp + side * -1.4 + Vector3(0, 0.05, 0), Vector3(1.1, 0.5, 0.95), 0.45, 0.3)
	doors.append({"id": "lintu", "pos": sp, "out": -dir, "r": 2.5, "walk": true,
		"text": "Bongaa lintuja kiikarilla (Oulujärvi)"})


# --- Keisarintien muistotaulu (Neittävä, #111 idea 1) ---------------------------------------------------------------
## Keisarintien (OSM "Keisarintie", polku länteen Neittäväntien risteyksestä noin (-66, -422), 50 m rajan B länsipuolella)
## varressa on muistotaulu kahdessa tolpassa vähintään 12 m risteyksestä ja 3,4 m polun sivussa (ovi "keisarintie",
## main.gd _start_keisarin_kyyti, keisarin_kyyti_game.gd). Pelin kartassa Keisarintietä ei ole piirretty, joten tässä
## piirretään myös vanhan kärrytien urat risteyksestä 90 m länteen. Taulu on pelin keksimä.
var keisari_spot := Vector3.ZERO
var keisari_dir := Vector3(0, 0, 1)  # katsojasta tauluun


func _build_keisarintie() -> void:
	if alue == "vaala":
		return
	# Neittävän kartassa tiet ovat mökin karttadatassa (M.map_data().roads, mökin kehys -> M.to_map2): lähin
	# Keisarintien piste risteyksen länsipuolella ja siitä 10 m polkua länteen (länsihaara on metsäpolku).
	var M: GDScript = load(MOKKI_PATH)
	var risteys := Vector2(-66.0, -422.0)
	var pts := PackedVector2Array()
	var bi := -1
	var bd := 60.0
	for r in M.map_data().roads:
		if String(r.get("name", "")) != "Keisarintie":
			continue
		var rp := PackedVector2Array()
		for q: Vector2 in r.pts:
			rp.append(M.to_map2(q))
		for k in rp.size():
			var d := rp[k].distance_to(risteys)
			if d < bd and rp[k].x <= risteys.x:
				bd = d
				bi = k
				pts = rp
	if bi < 0 or pts.size() < 2:
		return
	var step := 1 if (bi + 1 < pts.size() and pts[bi + 1].x < pts[bi].x) or bi == 0 else -1
	# Kaikkien teiden janat (taulu ei saa jäädä tielle): etäisyys lasketaan janoihin, ei pisteisiin.
	var segs: Array = []
	for r in M.map_data().roads:
		for k in r.pts.size() - 1:
			segs.append([M.to_map2(r.pts[k]), M.to_map2(r.pts[k + 1]), String(r.get("name", "")) == "Keisarintie"])
	var p := pts[bi]
	var dir := Vector2(-1, 0)
	var bp := Vector2.INF
	var out := Vector2.ZERO
	for want: float in [12.0, 16.0, 20.0, 26.0]:
		var along := want
		var a := pts[bi]
		p = a
		var k2 := bi + step
		while k2 >= 0 and k2 < pts.size():
			var b := pts[k2]
			var seg := a.distance_to(b)
			dir = (b - a).normalized() if seg > 0.01 else dir
			if along <= seg:
				p = a + dir * along
				break
			along -= seg
			a = b
			p = b
			k2 += step
		for sd: float in [1.0, -1.0]:
			var side := dir.orthogonal() * sd
			var cand := p + side * 3.4
			var okk := true
			for sg: Array in segs:
				var d := Geometry2D.get_closest_point_to_segment(cand, sg[0], sg[1]).distance_to(cand)
				var d2 := Geometry2D.get_closest_point_to_segment(cand - side * 1.9, sg[0], sg[1]).distance_to(cand - side * 1.9)
				if (bool(sg[2]) and d < 2.8) or (not bool(sg[2]) and (d < 6.5 or d2 < 5.0)):
					okk = false
			if okk and bp == Vector2.INF and code_at(cand.x, cand.y) != WATER:
				bp = cand
				out = -side  # taulun kasvot polulle
	if bp == Vector2.INF:
		return
	# Vanha kärrytie näkyviin: pelin kartassa Keisarintietä ei ole piirretty, joten risteyksestä 90 m länteen kaksi
	# pyöränuraa ja kulunut keskikaista maastoon sovitettuna (_ribbon), loppu häipyy peltoon (urat lyhenevät katkoiksi).
	var line := PackedVector2Array()
	var want_d := 4.5  # päätien pientareen reunasta
	var acc := 0.0
	var ka := pts[bi]
	var kk := bi + step
	while kk >= 0 and kk < pts.size() and want_d <= 90.0:
		var kb := pts[kk]
		var kd := ka.distance_to(kb)
		while want_d <= acc + kd and want_d <= 90.0:
			line.append(ka.lerp(kb, (want_d - acc) / maxf(kd, 0.01)))
			want_d += 3.0
		acc += kd
		ka = kb
		kk += step
	if line.size() >= 3:
		var cols := {"ura": Color(0.45, 0.4, 0.32), "keski": Color(0.42, 0.45, 0.29)}
		var sts := {}
		for key: String in cols:
			sts[key] = SurfaceTool.new()
			(sts[key] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		var solid := mini(line.size(), 21)  # 60 m yhtenäistä, sitten katkoja
		for off: float in [-0.68, 0.0, 0.68]:
			var rut := PackedVector2Array()
			for q in line.size():
				var tg := (line[mini(q + 1, line.size() - 1)] - line[maxi(q - 1, 0)]).normalized()
				rut.append(line[q] + tg.orthogonal() * off)
			var st: SurfaceTool = sts["keski" if off == 0.0 else "ura"]
			var hw := 0.4 if off == 0.0 else 0.27
			_ribbon(st, rut.slice(0, solid), hw, 0.03 if off == 0.0 else 0.04)
			var q2 := solid
			while q2 + 1 < rut.size():
				if off != 0.0:
					_ribbon(st, rut.slice(q2, q2 + 2), hw * 0.8, 0.04)
				q2 += 3
		for key: String in cols:
			var tm := MeshInstance3D.new()
			tm.mesh = (sts[key] as SurfaceTool).commit()
			tm.material_override = B.mat(cols[key])
			tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tm.set_meta("ground", true)
			add_child(tm)
	var gy := h(bp.x, bp.y)
	var post := Node3D.new()
	post.position = Vector3(bp.x, gy, bp.y)
	post.rotation.y = atan2(out.x, out.y)
	add_child(post)
	var wood := Color(0.36, 0.26, 0.16)
	for sx: float in [-0.66, 0.66]:
		B.mesh(post, B.boxm(Vector3(0.09, 2.3, 0.09)), Vector3(sx, 1.15, 0), wood)
	B.mesh(post, B.boxm(Vector3(1.6, 0.06, 0.22)), Vector3(0, 2.33, 0), wood.darkened(0.15))  # katos
	var plate := B.sign_plate(post, "KEISARINTIE\nVanha yhteystie Oulujärven rantaan\nKerrotaan, että keisari Aleksanteri I\nkulki tätä tietä vuonna 1819", Color(0.93, 0.9, 0.8),
		Color(0.14, 0.11, 0.09), 0.3, 44, Color(0.36, 0.26, 0.16), "antiikva", {"otsikko": true, "yksi": true, "laji": Kyltit.PUU})
	Kyltit.skaalaa(plate, 0.8 / float(plate.get_meta("height")))
	plate.position = Vector3(0, 1.8, 0.07)  # pylväiden edessä, takana paljas puu
	var sp := bp + out * 1.9
	keisari_spot = Vector3(sp.x, h(sp.x, sp.y), sp.y)
	keisari_dir = Vector3(-out.x, 0, -out.y)
	doors.append({"id": "keisarintie", "pos": keisari_spot, "out": Vector3(out.x, 0, out.y), "r": 2.6, "walk": true,
		"text": "Keisarintie: kuvittele keisarin kyyti 1819"})


# --- Uiton sauna (Sahanranta, tools/vaala_sahanranta.py "uitto") ---------------------------------------------------
## Oulujoen uiton jäljiltä rannassa on hirsisauna, makasiini (nykyään kanoottitalli), laituri ja nuotiopaikka (Vaalan
## Sahanranta, Uitontie). Sauna on mitoiltaan savusaunan kaltainen (cutscene.gd SAUNA_SAVU: sisätila samoissa
## koordinaateissa), joten Cutscene.sauna_relax toimii sen rungon kehyksessä. Laiturin tikkailta uidaan Oulujärveen
## (Cutscene.swim_dive saunan viereiseltä rannalta). Ovet "uittosauna" ja "uittouinti" (main.gd _on_vaala_door).
const UITTO_W := 3.4          # sauna: leveys x syvyys (samat kuin mokki.gd SAUNA_SIZE)
const UITTO_D := 2.9
const UITTO_TER := 2.4        # terassi järven puolella
const UITTO_DOOR_X := -0.8
const UITTO_PIER_W := 1.7
var uitto_door := Vector3.ZERO       # saunan oven edusta terassilla
var uitto_pier_door := Vector3.ZERO  # laiturin päässä, tikkaiden luona
var uitto_pier_end := Vector3.ZERO   # laiturin pää kannen pinnalla keskiviivalla (rikos/helena.gd _tick_uitto)
var uitto_ranta: Array[Vector3] = []  # laiturin keskiviiva päästä rantaan: pollarien väli, luiskan alku ja yläpää, maa
var uitto_dir := Vector2.ZERO        # rannalta järvelle
var uitto_wl := 0.0                  # vedenpinta laiturin kohdalla
var uitto_beach_tf := Transform3D()  # uimaranta saunan vieressä (vesiraja, +Z järvelle), Vaalan kehyksessä
var _uitto_body: StaticBody3D


func uitto_sauna_frame() -> Transform3D:
	return _uitto_body.global_transform


func uitto_beach_frame() -> Transform3D:
	return global_transform * uitto_beach_tf


func _build_uitto() -> void:
	if not data.has("uitto"):
		return
	var ud: Dictionary = data.uitto
	var d := Vector2(ud.dir[0], ud.dir[1])
	var side := Vector2(d.y, -d.x)
	var root := Vector2(ud.x, ud.z)
	var dl: float = ud.dock_len
	var yaw := atan2(d.x, d.y)
	var at := func(u: float, v: float) -> Vector2: return root + side * u + d * v  # rannan kehys: u sivulle, v järvelle
	var pc := Vector2(ud.park[0], ud.park[1])
	var gy := h(pc.x, pc.y)  # piha on tasoitettu
	uitto_dir = d
	uitto_wl = water_y(root.x + d.x * dl, root.y + d.y * dl)
	var wy := uitto_wl
	var dy := wy + 0.5
	var log_col := Color(0.4, 0.29, 0.18)
	var board := Color(0.5, 0.4, 0.28)
	var roof_col := Color(0.2, 0.19, 0.18)
	# --- Laituri: lankkukansi, reunapalkit, pukit, luiska, tikkaat, pelastusrengas ja penkki päässä. ---
	var pier_xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(root.x, dy, root.y))
	var dock := StaticBody3D.new()
	dock.set_meta("ground", true)
	dock.transform = pier_xf
	add_child(dock)
	var pw := UITTO_PIER_W
	var wood := Color(0.6, 0.45, 0.3)
	var dark := Color(0.33, 0.24, 0.16)
	B.mesh(dock, B.boxm(Vector3(pw, 0.1, dl)), Vector3(0, -0.05, dl / 2.0), wood)
	for k in int(dl / 0.5):
		B.mesh(dock, B.boxm(Vector3(pw, 0.012, 0.025)), Vector3(0, 0.002, 0.3 + k * 0.5), dark)
	for sx in [-1.0, 1.0]:
		B.mesh(dock, B.boxm(Vector3(0.12, 0.2, dl)), Vector3(sx * (pw / 2.0 - 0.06), -0.2, dl / 2.0), dark)
	dock.add_child(B.box_shape(Vector3(pw, 0.3, dl), Vector3(0, -0.15, dl / 2.0)))
	var prise := maxf(h(root.x, root.y) - dy, 0.0) + 0.06
	var prun := maxf(1.4, prise * 2.2)
	var pramp := B.box_shape(Vector3(pw, 0.1, Vector2(prun, prise).length()), Vector3.ZERO)
	pramp.transform = Transform3D(Basis(Vector3.RIGHT, atan2(prise, prun)), Vector3(0, -0.05 + prise / 2.0, -prun / 2.0))
	dock.add_child(pramp)
	B.mesh(dock, B.boxm(Vector3(pw, 0.08, Vector2(prun, prise).length())), Vector3(0, -0.05 + prise / 2.0 - 0.03, -prun / 2.0), wood.darkened(0.1)).rotation.x = atan2(prise, prun)
	for k in int(dl / 2.4) + 1:
		for sx in [-1.0, 1.0]:
			var pz := minf(1.4 + k * 2.4, dl - 0.1)
			var gp := pier_xf * Vector3(sx * (pw / 2.0 - 0.1), 0, pz)
			var bottom := h(gp.x, gp.z)
			if bottom > dy - 0.4:
				continue
			var ph := 0.12 - (bottom - dy) + 0.1
			B.mesh(dock, B.cyl(0.1, 0.1, ph, 8), Vector3(sx * (pw / 2.0 - 0.1), 0.12 - ph / 2.0, pz), Color(0.27, 0.2, 0.14))
	# Penkki laiturin päässä, pollarit ja pelastusrengas pylvään päällä.
	B.mesh(dock, B.boxm(Vector3(1.3, 0.06, 0.38)), Vector3(-0.1, 0.46, dl - 0.5), board)
	for bx in [-0.6, 0.4]:
		B.mesh(dock, B.boxm(Vector3(0.06, 0.4, 0.34)), Vector3(bx, 0.23, dl - 0.5), board.darkened(0.25))
	for bz in [2.0, dl - 1.3]:
		for sx in [-1.0, 1.0]:
			B.mesh(dock, B.cyl(0.08, 0.1, 0.3, 8), Vector3(sx * (pw / 2.0 - 0.14), 0.15, bz), Color(0.15, 0.2, 0.17))
	B.mesh(dock, B.cyl(0.04, 0.05, 1.5, 8), Vector3(-pw / 2.0 + 0.12, 0.75, dl - 2.4), Color(0.3, 0.22, 0.15))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.17
	ring.outer_radius = 0.3
	B.mesh(dock, ring, Vector3(-pw / 2.0 + 0.2, 1.3, dl - 2.4), Color(0.85, 0.15, 0.12), Vector3(90, 0, 0))
	# Uimatikkaat laiturin päässä (ruostumaton teräs): kaksi pystyputkea ja askelmat veden alle, kaari kannen yli.
	var lx := pw / 2.0 + 0.05
	var steel := Color(0.78, 0.8, 0.82)
	for sz in [-0.24, 0.24]:
		B.tube(dock, Vector3(lx - 0.28, 0.75, dl - 0.7 + sz), Vector3(lx, 0.9, dl - 0.7 + sz), 0.022, steel)
		B.tube(dock, Vector3(lx, 0.9, dl - 0.7 + sz), Vector3(lx, -0.95, dl - 0.7 + sz), 0.022, steel)
	for k in 5:
		B.tube(dock, Vector3(lx, 0.4 - k * 0.3, dl - 0.94), Vector3(lx, 0.4 - k * 0.3, dl - 0.46), 0.017, steel)
	# Soutuvene köydellä pollareihin laiturin toisella kyljellä.
	var rb := Node3D.new()
	rb.transform = pier_xf * Transform3D(Basis(Vector3.UP, PI + 0.05), Vector3(-1.9, wy - dy + Soutuvene.KELLUU, dl - 3.5))
	add_child(rb)
	Soutuvene.rakenna(rb, {"airot_sisalla": true, "vari": Color(0.16, 0.27, 0.36)})
	B.tube(dock, Vector3(-pw / 2.0 + 0.14, 0.3, 2.0), Vector3(-1.3, wy - dy + Soutuvene.KELLUU + 0.34, dl - 2.9), 0.02, Color(0.75, 0.68, 0.5))
	var keep_park := satama_park
	_sat_park(ud, d, side, yaw)
	satama_park = keep_park
	uitto_pier_door = pier_xf * Vector3(0, 0, dl - 2.2)
	uitto_pier_end = pier_xf * Vector3(0, 0, dl)
	var maalla: Vector3 = pier_xf * Vector3(0, 0, -prun - 1.5)
	maalla.y = h(maalla.x, maalla.z)
	uitto_ranta = [pier_xf * Vector3(0, 0, 2.6), pier_xf * Vector3.ZERO, pier_xf * Vector3(0, prise, -prun), maalla]
	doors.append({"id": "uittouinti", "pos": uitto_pier_door, "out": Vector3(-d.x, 0, -d.y), "r": 6.0, "walk": true,
		"text": "Uimaan Oulujärveen Uiton laiturilta"})
	# Uimaranta laiturin vieressä: vesirajan kohta u = -5 (alkaa maalta, kahlaus, sukellus).
	var bq: Vector2 = at.call(-5.0, 0.0)
	for t in range(0, 24):
		var q: Vector2 = bq + d * float(t)
		if wet(q.x, q.y, 0.0):
			bq = q
			break
	uitto_beach_tf = Transform3D(Basis(Vector3.UP, yaw), Vector3(bq.x, h(bq.x, bq.y), bq.y))
	_sat_shore(d, root, wy, [[bq - d * 3.0, 11.0]])  # rantakivet pois uimarannan edestä
	# --- Hirsisauna (mitat ja sisätila kuten mokki.gd _build_savusauna, jotta sauna_relax sopii) ---
	var w := UITTO_W
	var dd := UITTO_D
	var fz := dd / 2.0
	var ter := UITTO_TER
	var wall_h := 2.0
	var rise := 1.0
	var sc: Vector2 = at.call(7.0, -6.2)
	var sbody := StaticBody3D.new()
	sbody.position = Vector3(sc.x, gy + 0.2, sc.y)
	sbody.rotation.y = yaw
	add_child(sbody)
	_uitto_body = sbody
	var dxs := UITTO_DOOR_X
	var dw := 0.8
	var door_top := 1.7
	var y := 0.14
	while y < wall_h:
		var col := log_col if int(y * 10) % 2 else log_col.darkened(0.12)
		B.mesh(sbody, B.cyl(0.09, 0.09, w + 0.18, 8), Vector3(0, y, -fz), col, Vector3(0, 0, 90))
		for sx in [-1.0, 1.0]:
			B.mesh(sbody, B.cyl(0.09, 0.09, dd + 0.18, 8), Vector3(sx * w / 2.0, y, 0), col, Vector3(90, 0, 0))
		if y < door_top:
			for seg in [[-w / 2.0 - 0.09, dxs - dw / 2.0], [dxs + dw / 2.0, w / 2.0 + 0.09]]:
				B.mesh(sbody, B.cyl(0.09, 0.09, seg[1] - seg[0], 8), Vector3((seg[0] + seg[1]) / 2.0, y, fz), col, Vector3(0, 0, 90))
		else:
			B.mesh(sbody, B.cyl(0.09, 0.09, w + 0.18, 8), Vector3(0, y, fz), col, Vector3(0, 0, 90))
		y += 0.17
	sbody.add_child(B.box_shape(Vector3(w + 0.2, wall_h, 0.2), Vector3(0, wall_h / 2.0, -fz)))
	for sx in [-1.0, 1.0]:
		sbody.add_child(B.box_shape(Vector3(0.2, wall_h, dd + 0.2), Vector3(sx * w / 2.0, wall_h / 2.0, 0)))
	var lw := dxs - dw / 2.0 + w / 2.0
	sbody.add_child(B.box_shape(Vector3(lw, wall_h, 0.2), Vector3(-w / 2.0 + lw / 2.0, wall_h / 2.0, fz)))
	var rw := w / 2.0 - dxs - dw / 2.0
	sbody.add_child(B.box_shape(Vector3(rw, wall_h, 0.2), Vector3(w / 2.0 - rw / 2.0, wall_h / 2.0, fz)))
	var roof := PrismMesh.new()
	roof.size = Vector3(w + 1.0, rise, dd + ter + 0.7)
	B.mesh(sbody, roof, Vector3(0, wall_h + rise / 2.0, ter / 2.0), roof_col)
	B.kamerakatto(sbody, Vector3(w + 1.0, rise + 0.14, dd + ter + 0.7), Vector3(0, wall_h + rise / 2.0 - 0.07, ter / 2.0))  # myös etupalkki
	var gable := PrismMesh.new()
	gable.size = Vector3(w + 0.18, rise - 0.05, 0.14)
	B.mesh(sbody, gable, Vector3(0, wall_h + (rise - 0.05) / 2.0, fz), log_col.darkened(0.2))
	var gable2 := PrismMesh.new()
	gable2.size = Vector3(w + 0.3, rise - 0.05, 0.08)
	B.mesh(sbody, gable2, Vector3(0, wall_h + (rise - 0.05) / 2.0, fz + ter + 0.1), Color(0.3, 0.22, 0.14))
	B.mesh(sbody, B.boxm(Vector3(w + 0.4, 0.16, 0.16)), Vector3(0, wall_h - 0.06, fz + ter + 0.1), log_col.darkened(0.15))
	for sx in [-1.0, 1.0]:
		B.mesh(sbody, B.boxm(Vector3(0.14, 0.14, ter + 0.2)), Vector3(sx * w / 2.0, wall_h - 0.06, fz + ter / 2.0), log_col.darkened(0.15))
		B.mesh(sbody, B.cyl(0.08, 0.08, wall_h, 8), Vector3(sx * w / 2.0, wall_h / 2.0, fz + ter), log_col)
		sbody.add_child(B.box_shape(Vector3(0.18, wall_h, 0.18), Vector3(sx * w / 2.0, wall_h / 2.0, fz + ter)))
	# Ovi, ikkuna sivuseinässä ja nurkkahirsien päät.
	B.mesh(sbody, B.boxm(Vector3(dw - 0.06, door_top - 0.1, 0.06)), Vector3(dxs, 0.08 + (door_top - 0.1) / 2.0, fz + 0.04), Color(0.35, 0.24, 0.14))
	B.mesh(sbody, B.boxm(Vector3(0.04, 0.04, 0.08)), Vector3(dxs + 0.28, 1.0, fz + 0.09), Color(0.2, 0.2, 0.2))
	sbody.add_child(B.box_shape(Vector3(dw, wall_h, 0.2), Vector3(dxs, wall_h / 2.0, fz)))  # kiinni oleva ovi: pelaaja ja kamera eivät mene läpi
	B.mesh(sbody, B.boxm(Vector3(0.04, 0.52, 0.62)), Vector3(-w / 2.0 - 0.1, 1.25, -0.3), Color(0.3, 0.22, 0.14))
	B.mesh(sbody, B.boxm(Vector3(0.03, 0.4, 0.5)), Vector3(-w / 2.0 - 0.12, 1.25, -0.3), Color(0.62, 0.7, 0.74))
	# Kivijalka, lattia, terassin kansi ja portaat; luiska portaille (CharacterBody ei nouse askelmia).
	var low := -0.55
	B.mesh(sbody, B.boxm(Vector3(w + 0.1, -low, dd + 0.1)), Vector3(0, low / 2.0, 0), Color(0.36, 0.35, 0.33))
	B.mesh(sbody, B.boxm(Vector3(w - 0.1, 0.06, dd - 0.1)), Vector3(0, 0.06, 0), Color(0.3, 0.24, 0.17))
	sbody.add_child(B.box_shape(Vector3(w, 0.4 - low, dd), Vector3(0, (low + 0.09) / 2.0 - 0.15, 0)))
	for k in int(ter / 0.15):
		B.mesh(sbody, B.boxm(Vector3(w + 0.3, 0.05, 0.13)), Vector3(0, 0.13, fz + 0.12 + k * 0.15), board.darkened(0.06 * (k % 3)))
	sbody.add_child(B.box_shape(Vector3(w + 0.3, 0.15 - low, ter + 0.1), Vector3(0, (0.15 + low) / 2.0, fz + ter / 2.0 + 0.05)))
	B.mesh(sbody, B.boxm(Vector3(w + 0.3, 0.1 - low, 0.04)), Vector3(0, (0.1 + low) / 2.0, fz + ter + 0.08), board.darkened(0.4))
	var steps := 2
	for i in steps:
		B.mesh(sbody, B.boxm(Vector3(1.4, 0.2, 0.3)), Vector3(0.4, 0.05 - i * 0.2, fz + ter + 0.28 + i * 0.3), board.darkened(0.08 * (i % 2)))
	var rr := B.box_shape(Vector3(1.4, 0.1, 1.1), Vector3.ZERO)
	rr.transform = Transform3D(Basis(Vector3.RIGHT, -0.32), Vector3(0.4, -0.12, fz + ter + 0.4))
	sbody.add_child(rr)
	# Terassin penkki, kiulu ja vihtapata sekä pyyhe kaiteella.
	B.mesh(sbody, B.boxm(Vector3(1.3, 0.06, 0.4)), Vector3(0.85, 0.55, fz + 0.35), board)
	for bx in [0.35, 1.35]:
		B.mesh(sbody, B.boxm(Vector3(0.06, 0.42, 0.34)), Vector3(bx, 0.36, fz + 0.35), board.darkened(0.2))
	B.mesh(sbody, B.cyl(0.28, 0.3, 0.4, 16), Vector3(-1.1, 0.35, fz + ter - 0.5), Color(0.34, 0.24, 0.15))
	# Sisätila (cutscene.gd SAUNA_SAVU): lauteet takaseinällä, kivikiuas oven vieressä, kiulu.
	var lt := Color(0.5, 0.38, 0.24)
	B.mesh(sbody, B.boxm(Vector3(w - 0.25, 0.07, 0.95)), Vector3(0, 1.0, -fz + 0.6), lt)
	B.mesh(sbody, B.boxm(Vector3(w - 0.25, 0.06, 0.4)), Vector3(0, 0.5, -fz + 1.3), lt.darkened(0.08))
	for bx in [-1.2, 0.0, 1.2]:
		B.mesh(sbody, B.boxm(Vector3(0.08, 1.0, 0.08)), Vector3(bx, 0.5, -fz + 1.03), lt.darkened(0.3))
		B.mesh(sbody, B.boxm(Vector3(0.08, 0.5, 0.08)), Vector3(bx, 0.25, -fz + 1.45), lt.darkened(0.3))
	var kl := Vector3(0.9, 0.0, 0.5)
	var stone := Color(0.3, 0.29, 0.28)
	B.mesh(sbody, B.boxm(Vector3(0.95, 0.6, 0.18)), Vector3(kl.x, 0.3, kl.z - 0.36), stone)
	B.mesh(sbody, B.boxm(Vector3(0.95, 0.6, 0.18)), Vector3(kl.x, 0.3, kl.z + 0.36), stone)
	B.mesh(sbody, B.boxm(Vector3(0.18, 0.6, 0.9)), Vector3(kl.x + 0.38, 0.3, kl.z), stone)
	B.mesh(sbody, B.boxm(Vector3(0.95, 0.12, 0.9)), Vector3(kl.x, 0.66, kl.z), stone.darkened(0.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2811
	for k in 22:
		var r := rng.randf_range(0.09, 0.15)
		B.mesh(sbody, B.sphere(r, 8), Vector3(kl.x + rng.randf_range(-0.38, 0.38), 0.74 + r * 0.6 + (k / 9) * 0.07, kl.z + rng.randf_range(-0.36, 0.36)),
			Color(0.24, 0.23, 0.22).lerp(Color(0.42, 0.4, 0.38), rng.randf())).scale = Vector3(1.0, 0.75, 1.0)
	B.mesh(sbody, B.cyl(0.13, 0.1, 0.24, 10), Vector3(1.15, 0.65, -0.15), Color(0.55, 0.4, 0.25))
	B.mesh(sbody, B.boxm(Vector3(w - 0.1, 0.03, dd - 0.1)), Vector3(0, wall_h - 0.02, 0), Color(0.09, 0.08, 0.07))
	# Piippu katolla ja savu.
	B.mesh(sbody, B.cyl(0.17, 0.2, 1.4, 8), Vector3(0.9, wall_h + 0.75, -0.2), Color(0.3, 0.28, 0.27))
	var smoke := CPUParticles3D.new()
	smoke.position = sbody.position + Basis(Vector3.UP, yaw) * Vector3(0.9, wall_h + 1.5, -0.2)
	smoke.amount = 24
	smoke.lifetime = 3.2
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.initial_velocity_min = 0.5
	smoke.initial_velocity_max = 0.9
	smoke.gravity = Vector3(0.25, 0.1, 0.0)
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.6))
	smoke.scale_amount_curve = grow
	Tupru.pue(smoke, 0.8, Color(0.82, 0.82, 0.84, 0.5))
	add_child(smoke)
	# Kyltti saunan terassin päädyssä.
	var plate := B.sign_plate(sbody, "UITON SAUNA\nHirsisauna · uinti Oulujärveen", Color(0.2, 0.14, 0.09), Color(0.97, 0.9, 0.7), 0.3, 40, Color(0.8, 0.65, 0.3), "cooper", {"laji": Kyltit.PUU, "otsikko": true})
	plate.position = Vector3(0, wall_h + 0.42, ter / 2.0 + (dd + ter + 0.7) / 2.0 + 0.018)  # katon etureunan päälle: katto peitti kyltin
	uitto_door = sbody.position + Basis(Vector3.UP, yaw) * Vector3(UITTO_DOOR_X + 0.4, 0, fz + ter + 1.3)
	uitto_door.y = h(uitto_door.x, uitto_door.z)
	doors.append({"id": "uittosauna", "pos": uitto_door, "out": Vector3(-d.x, 0, -d.y), "r": 6.0, "walk": true,
		"text": "Uiton saunan löylyt ja pulahdus Oulujärveen"})
	# --- Makasiini (entinen uiton venevaja, nykyään kanoottitalli) ja kanoottiteline ---
	var mc: Vector2 = at.call(-8.0, -9.0)
	var mk := Node3D.new()
	mk.position = Vector3(mc.x, gy, mc.y)
	mk.rotation.y = yaw
	add_child(mk)
	var mw := 8.0
	var md := 5.0
	var mh := 3.0
	var ochre := Color(0.52, 0.15, 0.1)
	B.box(mk, Vector3(mw, mh, md), Vector3(0, mh / 2.0, 0), ochre)
	for k in int(mw / 0.4):
		B.mesh(mk, B.boxm(Vector3(0.03, mh, 0.03)), Vector3(-mw / 2.0 + 0.2 + k * 0.4, mh / 2.0, md / 2.0 + 0.02), ochre.darkened(0.15))
	for sx in [-1.0, 1.0]:
		B.mesh(mk, B.boxm(Vector3(0.18, mh + 0.05, 0.18)), Vector3(sx * (mw / 2.0), mh / 2.0, md / 2.0), Color(0.92, 0.9, 0.84))
	var mroof := PrismMesh.new()
	mroof.size = Vector3(md + 0.8, 1.7, mw + 0.8)  # harja leveyssuunnassa (päätykolmio ei tielle), prisman harja on Z-akselilla
	B.mesh(mk, mroof, Vector3(0, mh + 0.85, 0), Color(0.22, 0.2, 0.19)).rotation.y = PI / 2.0
	B.mesh(mk, B.boxm(Vector3(3.0, 2.3, 0.08)), Vector3(0, 1.15, md / 2.0 + 0.05), Color(0.3, 0.2, 0.12))
	B.mesh(mk, B.boxm(Vector3(0.08, 2.3, 0.1)), Vector3(0, 1.15, md / 2.0 + 0.1), Color(0.14, 0.1, 0.07))
	B.mesh(mk, B.boxm(Vector3(3.2, 0.1, 0.12)), Vector3(0, 2.35, md / 2.0 + 0.1), Color(0.92, 0.9, 0.84))
	for sx in [-3.0, 3.0]:
		B.mesh(mk, B.boxm(Vector3(0.9, 0.7, 0.06)), Vector3(sx, 1.9, md / 2.0 + 0.04), Color(0.7, 0.78, 0.8))
	# Kanoottiteline makasiinin vieressä: kolme kajakkia telineellä.
	var rack := Node3D.new()
	var rc: Vector2 = at.call(-1.5, -9.0)
	rack.position = Vector3(rc.x, gy, rc.y)
	rack.rotation.y = yaw
	add_child(rack)
	for sx in [-1.8, 1.8]:
		B.mesh(rack, B.boxm(Vector3(0.1, 1.5, 0.1)), Vector3(sx, 0.75, 0), Color(0.4, 0.3, 0.2))
		B.mesh(rack, B.boxm(Vector3(0.1, 0.1, 1.6)), Vector3(sx, 0.8, 0), Color(0.4, 0.3, 0.2))
		B.mesh(rack, B.boxm(Vector3(0.1, 0.1, 1.6)), Vector3(sx, 1.4, 0), Color(0.4, 0.3, 0.2))
	var kcols := [Color(0.85, 0.2, 0.12), Color(0.95, 0.78, 0.15), Color(0.15, 0.45, 0.75)]
	for k in 3:
		var kz := -0.5 + k * 0.5
		var ky := 0.95 if k < 2 else 1.55
		var kx := -0.4 if k < 2 else 0.0
		var kc := B.mesh(rack, B.capsule(0.19, 3.8), Vector3(0, ky, kz if k < 2 else 0.0), kcols[k], Vector3(0, 0, 90))
		kc.scale = Vector3(1.0, 1.0, 0.8)
	# Tukkipino (uiton muisto) ja nuotiopaikka kivirenkaineen ja kantopenkkeineen.
	var lc: Vector2 = at.call(4.0, -13.5)
	var pile := Node3D.new()
	pile.position = Vector3(lc.x, gy, lc.y)
	pile.rotation.y = yaw
	add_child(pile)
	for row in 4:
		for k in 5 - row:
			B.mesh(pile, B.cyl(0.17, 0.17, 3.2, 8), Vector3((k - (4 - row) / 2.0) * 0.34, 0.17 + row * 0.3, 0), Color(0.55, 0.42, 0.28).darkened(0.06 * ((k + row) % 3)), Vector3(90, 0, 0))
	pile.add_child(B.box_shape(Vector3(1.9, 1.3, 3.2), Vector3(0, 0.65, 0)))
	var fc: Vector2 = at.call(-1.5, -13.5)
	var fire := Node3D.new()
	fire.name = "UittoNuotio"
	fire.position = Vector3(fc.x, gy, fc.y)
	fire.rotation.y = yaw
	add_child(fire)
	B.nuotiokivet(fire, Vector3.ZERO, 0.58, 11)
	load("res://scripts/cutscene.gd").nuotio(fire)
	for bx in [-1.7, 1.7]:
		B.mesh(fire, B.cyl(0.17, 0.17, 1.5, 8), Vector3(bx, 0.2, 0), Color(0.5, 0.38, 0.26), Vector3(90, 0, 0))
	if B.diag():  # vain testiajoissa; taustarakennuksessa Vaala on irti puusta (ei global_positionia)
		print("VAALA uiton sauna ", sbody.global_position if sbody.is_inside_tree() else sbody.position, " laituri ", uitto_pier_door)


## Metallipollari laiturin kannelle (dock-kehyksen piste kannen pinnassa).
func _pollari(dock: Node3D, p: Vector3) -> void:
	B.mesh(dock, B.cyl(0.09, 0.11, 0.34, 10), p + Vector3(0, 0.17, 0), Color(0.12, 0.2, 0.16))
	B.mesh(dock, B.cyl(0.13, 0.13, 0.06, 10), p + Vector3(0, 0.36, 0), Color(0.16, 0.26, 0.2))


## Muskeliveneen kiinnitysköydet laiturin reunapollareista keulan ja perän knaappeihin; köysi roikkuu hieman. Pollarit ovat 3,0 + 3,2 k
## metrin kohdalla (k = 0..3); jos lähellä ei ole valmista, tehdään uusi paalujen (1,6 + 2,4 k) väliin.
## Köydet ovat veneen lapsia, joten ne katoavat laiturilta, kun vene on ajossa.
func _veneen_koydet(boat: Node3D, dock: Node3D, vene: Transform3D) -> void:
	var m := Muoto.new()
	m.tf = vene.affine_inverse() * dock.transform
	for k in 2:
		var b: Vector3 = dock.transform.affine_inverse() * vene * Muskelivene.knaapi(k)
		_kiinnitys(m, dock, 1.0, b, b.z + (1.1 if k == 0 else -1.1))
	m.solmu(boat, "Kiinnitysköydet").visibility_range_end = 90.0


## Soutuveneen keulaköysi laiturin vasemman reunan pollariin (V-904), samoin kuin muskeliveneen köydet.
func _soutuveneen_koysi(boat: Node3D, dock: Node3D) -> void:
	var m := Muoto.new()
	m.tf = boat.transform.affine_inverse() * dock.transform
	var b: Vector3 = dock.transform.affine_inverse() * boat.transform * Vector3(0, 0.345, -2.305)  # vantaan kiinnitysrengas
	var eteen := signf((dock.transform.basis.inverse() * boat.transform.basis * Vector3(0, 0, -1)).z)
	_kiinnitys(m, dock, -1.0, b, b.z + eteen * 0.7, 0.75)  # pollari keulan edessä: köysi ei kulje laidan yli
	m.solmu(boat, "Kiinnitysköysi").visibility_range_end = 90.0


## Köysi laiturin reunan (sx = 1 oikea, -1 vasen) pollarista kohdalta z veneen pisteeseen b (laiturin kehys), lenkki pollarin
## ympärillä. Valmis pollari kelpaa, jos se on enintään lahella metriä kohdasta z, muuten tehdään uusi.
func _kiinnitys(m: Muoto, dock: Node3D, sx: float, b: Vector3, z: float, lahella := 1.0) -> void:
	var vari := B.mat(Color(0.88, 0.87, 0.8))
	var valmis := 3.0 + 3.2 * clampf(roundf((z - 3.0) / 3.2), 0.0, 3.0)
	var c := Vector3(sx * (SATAMA_PIER_W / 2.0 - 0.18), 0.0, valmis)
	if absf(valmis - z) > lahella:
		var paalu := 1.6 + 2.4 * roundf((z - 1.6) / 2.4)
		if absf(z - paalu) < 0.35:
			z = paalu + (0.35 if z >= paalu else -0.35)
		c.z = z
		_pollari(dock, c)
	var lenkki := []
	for i in 14:
		var a := TAU * i / 14.0
		lenkki.append(c + Vector3(cos(a) * 0.115, 0.27 + 0.012 * sin(a * 2.0), sin(a) * 0.115))
	m.putki(lenkki, 0.011, vari, 6, 1, true)
	var a0 := c + (Vector3(b.x, 0, b.z) - c).normalized() * 0.115 + Vector3(0, 0.27, 0)
	m.putki([a0, a0.lerp(b, 0.35) - Vector3(0, 0.05, 0), a0.lerp(b, 0.7) - Vector3(0, 0.04, 0), b + Vector3(0, 0.012, 0)], 0.011, vari, 6, 5)


# --- Lavan venelaituri (muskeliveneellä lavalle) --------------------------------------------------------------------

const LPIER_LEN := 16.0
var lava_boat: Node3D                  # lavan laiturissa odottava muskelivene (main.gd piilottaa ajon ajaksi)
var lava_boat_tf := Transform3D.IDENTITY
var lava_dock := Vector3.ZERO          # laiturin kärki kannen tasolla (kävelijän paikka veneestä noustessa)
var _lp_root := Vector2.ZERO           # laiturin juuri rannalla
var _lp_dir := Vector2.ZERO            # rannalta järvelle


## Laituri lavan pihan järvenpuoleiselle rannalle: lavan keskeltä lähin avovesi, jonne aidan linja ei kulje.
## Ovi "lavalaituri": E käynnistää veneajelun siitä (main.gd _start_boat_vaala).
func _build_lava_pier() -> void:
	var lv: Dictionary = data.get("lava", {})
	if lv.is_empty() or not data.has("satama"):
		return
	var c := Vector2(lv.x, lv.z)
	var fence: Array = lv.get("fence", [])
	var best := INF
	var bd := Vector2.ZERO
	var bs := Vector2.ZERO
	for k in 32:
		var d := Vector2.from_angle(TAU * k / 32)
		var shore := Vector2.INF
		var crosses := false
		for t in range(8, 90):
			var q := c + d * t
			for m in fence.size() - 1:
				if Geometry2D.segment_intersects_segment(c + d * (t - 1), q, Vector2(fence[m][0], fence[m][1]), Vector2(fence[m + 1][0], fence[m + 1][1])) != null:
					crosses = true
			if crosses:
				break
			if code_at(q.x, q.y) == WATER:
				shore = q - d * 1.5
				break
		if crosses or shore == Vector2.INF:
			continue
		var open := true
		for t in range(3, int(LPIER_LEN) + 8, 2):
			var q := shore + d * t
			if code_at(q.x, q.y) != WATER:
				open = false
		if open and shore.distance_to(c) < best:
			best = shore.distance_to(c)
			bd = d
			bs = shore
	if bd == Vector2.ZERO:
		return
	_lp_root = bs
	_lp_dir = bd
	var side := Vector2(bd.y, -bd.x)
	var dl := LPIER_LEN
	var wy := water_y(bs.x + bd.x * dl, bs.y + bd.y * dl)
	var dy := wy + SATAMA_DECK
	var yaw := atan2(bd.x, bd.y)
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(bs.x, dy, bs.y))
	lava_dock = xf * Vector3(0, 0, dl)
	var door_pos: Vector3 = xf * Vector3(0, 0, 2.0)
	var wood := Color(0.6, 0.45, 0.3)
	var dark := Color(0.33, 0.24, 0.16)
	var dock := StaticBody3D.new()
	dock.set_meta("ground", true)
	dock.transform = xf
	add_child(dock)
	var pw := SATAMA_PIER_W
	var hd := SATAMA_HEAD
	B.mesh(dock, B.boxm(Vector3(pw, 0.1, dl)), Vector3(0, -0.05, dl / 2.0), wood)
	B.mesh(dock, B.boxm(Vector3(hd.x, 0.1, hd.y)), Vector3(0, -0.05, dl), wood)
	for k in int(dl / 0.8):
		B.mesh(dock, B.boxm(Vector3(pw, 0.012, 0.025)), Vector3(0, 0.002, 0.4 + k * 0.8), dark)
	for sx in [-1.0, 1.0]:
		B.mesh(dock, B.boxm(Vector3(0.14, 0.2, dl)), Vector3(sx * (pw / 2.0 - 0.07), -0.2, dl / 2.0), dark)
	B.mesh(dock, B.boxm(Vector3(hd.x, 0.2, 0.14)), Vector3(0, -0.2, dl + hd.y / 2.0 - 0.07), dark)
	dock.add_child(B.box_shape(Vector3(pw, 0.3, dl), Vector3(0, -0.15, dl / 2.0)))
	dock.add_child(B.box_shape(Vector3(hd.x, 0.3, hd.y), Vector3(0, -0.15, dl)))
	var rise := maxf(h(bs.x, bs.y) - dy, 0.0) + 0.06
	var run := maxf(1.4, rise * 2.2)
	var ramp := B.box_shape(Vector3(pw, 0.1, Vector2(run, rise).length()), Vector3.ZERO)
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, atan2(rise, run)), Vector3(0, -0.05 + rise / 2.0, -run / 2.0))
	dock.add_child(ramp)
	B.mesh(dock, B.boxm(Vector3(pw, 0.08, Vector2(run, rise).length())), Vector3(0, -0.05 + rise / 2.0 - 0.03, -run / 2.0), wood.darkened(0.1)).rotation.x = atan2(rise, run)
	var piles: Array[Vector3] = []
	for k in int(dl / 2.4) + 1:
		for sx in [-1.0, 1.0]:
			piles.append(Vector3(sx * (pw / 2.0 - 0.1), 0, minf(1.6 + k * 2.4, dl)))
	for sx in [-1.0, 1.0]:
		piles.append(Vector3(sx * (hd.x / 2.0 - 0.15), 0, dl + hd.y / 2.0 - 0.15))
	for pl in piles:
		var gp := xf * pl
		var bottom := h(gp.x, gp.z)
		if bottom > dy - 0.4:
			continue
		var top := 0.3 if int(pl.z * 10.0) % 3 == 0 else -0.02
		var ph := top - (bottom - dy) + 0.1
		B.mesh(dock, B.cyl(0.1, 0.1, ph, 8), Vector3(pl.x, top - ph / 2.0, pl.z), Color(0.27, 0.2, 0.14))
	for k in 4:
		for sx in [-1.0, 1.0]:
			var bp := Vector3(sx * (pw / 2.0 - 0.18), 0.0, 3.0 + k * 3.2)
			_pollari(dock, bp)
	B.mesh(dock, B.cyl(0.05, 0.06, 2.6, 8), Vector3(hd.x / 2.0 - 0.4, 1.3, dl + 0.2), Color(0.18, 0.18, 0.2))
	B.mesh(dock, B.boxm(Vector3(0.26, 0.3, 0.26)), Vector3(hd.x / 2.0 - 0.4, 2.7, dl + 0.2), Color(1.0, 0.92, 0.6))
	lava_boat_tf = xf * Transform3D(Basis(Vector3.UP, PI), Vector3(SATAMA_BOAT_X, wy - dy, dl - 4.9))
	lava_boat = Node3D.new()
	add_child(lava_boat)
	lava_boat.transform = lava_boat_tf
	Muskelivene.build(lava_boat)
	_veneen_koydet(lava_boat, dock, lava_boat_tf)
	var sp := bs - bd * 4.0 + side * 3.6
	var plate := B.sign_plate(self, "OULUJÄRVEN LAVA\nVenelaituri", Color(0.1, 0.3, 0.5), Color(0.97, 0.97, 0.92), 0.34, 52, Color(0.95, 0.95, 0.9), "funkis", {"laji": Kyltit.PUU, "otsikko": true, "kuluma": 0.6})
	var pwid: float = plate.get_meta("width")
	plate.position = Vector3(sp.x, h(sp.x, sp.y) + 2.3, sp.y)
	plate.rotation.y = yaw
	for sx in [-1.0, 1.0]:
		var pp: Vector2 = sp + side * sx * (pwid / 2.0 + 0.06)
		B.mesh(self, B.cyl(0.05, 0.06, 2.7, 8), Vector3(pp.x, h(pp.x, pp.y) + 1.35, pp.y), Color(0.3, 0.22, 0.15))
	doors.append({"id": "lavalaituri", "pos": door_pos, "out": Vector3(-bd.x, 0, -bd.y), "r": dl * 0.8, "walk": true,
		"text": "Muskeliveneellä Oulujärvelle"})


# --- Ponkkarilaituri lavan niemen itärannassa (uintikilpailu, uinti_game.gd) ------------------------------------------

const PONKKARI_SUUNTA := Vector2(-0.24, -0.97)  # uintisuunta: Oulujoen niskalta myötävirtaan, rannan suuntaisesti
const PONKKARI_LAHTO := Vector2(38.0, -31.0)  # lavan keskeltä: tästä kohti jokea etsitään vesiraja
const PONKKARI_ULOS := 9.0  # pelaajan rata vesirajasta (m)
var ponkkari_tf := Transform3D.IDENTITY  # radan lähtö vedenpinnan tasossa: +X uintisuunta, +Z joelle (ponkkari.gd)
var ponkkari_rappu := Vector3.ZERO  # rappusten yläpää törmällä


## Radan kehys, tai IDENTITY, jos lavaa tai vettä ei ole.
func ponkkari_kehys() -> Transform3D:
	var lv: Dictionary = data.get("lava", {})
	if lv.is_empty():
		return Transform3D.IDENTITY
	var d := PONKKARI_SUUNTA.normalized()
	var ulos := Vector2(-d.y, d.x)
	var p := Vector2(lv.x, lv.z) + PONKKARI_LAHTO
	var t := 0.0
	while t < 60.0 and code_at(p.x + ulos.x * t, p.y + ulos.y * t) != WATER:
		t += 0.25
	if t >= 60.0:
		return Transform3D.IDENTITY
	var o := p + ulos * (t + PONKKARI_ULOS)
	return Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(ulos.x, 0, ulos.y)), Vector3(o.x, water_y(o.x, o.y), o.y))


func _build_ponkkari() -> void:
	ponkkari_tf = ponkkari_kehys()
	if ponkkari_tf == Transform3D.IDENTITY:
		return
	var tf := ponkkari_tf
	var r: Dictionary = Ponkkari.rakenna(self, tf, func(x: float, z: float) -> float:
		var q := tf * Vector3(x, 0, z)
		return h(q.x, q.z) - tf.origin.y)
	ponkkari_rappu = tf * (r.rappu as Vector3)


## Onko puun tyvi ponkkarin rappusten tai polun päällä?
func _ponkkarin_tiella(p: Vector2, vara := 2.4) -> bool:
	if ponkkari_rappu == Vector3.ZERO:
		return false
	var a := Vector2(ponkkari_rappu.x, ponkkari_rappu.z)
	var ulos := Vector2(ponkkari_tf.basis.z.x, ponkkari_tf.basis.z.z)
	return Geometry2D.get_closest_point_to_segment(p, a - ulos * 5.0, a + ulos * 6.0).distance_to(p) < vara


## Lavan laiturin suorakaiteet laiturin kehyksessä (x sivulle, y järvelle), veneen törmäyksiin.
func _lp_rects() -> Array:
	return [Rect2(-SATAMA_PIER_W / 2.0, -0.5, SATAMA_PIER_W, LPIER_LEN + 0.5),
		Rect2(-SATAMA_HEAD.x / 2.0, LPIER_LEN - SATAMA_HEAD.y / 2.0, SATAMA_HEAD.x, SATAMA_HEAD.y)]


## Rantakivetys: kiviä vesirajan kuivilla reunaruuduilla laiturin molemmin puolin (ei laiturin kohdalle).
func _sat_shore(d: Vector2, root: Vector2, wy: float, skip := []) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7117
	var kivet := [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]  # neljä muotoa, kaksi sävyä
	var ci := int(roundf((root.x - _x0) / _cell))
	var cj := int(roundf((root.y - _z0) / _cell))
	var span := 14
	for j in range(cj - span, cj + span + 1):
		for i in range(ci - span, ci + span + 1):
			if i < 1 or j < 1 or i >= _nx - 1 or j >= _nz - 1 or _codes[j * _nx + i] == WATER:
				continue
			var toward := Vector2.ZERO
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					if _codes[(j + dj) * _nx + i + di] == WATER:
						toward += Vector2(di, dj)
			if toward == Vector2.ZERO:
				continue
			toward = toward.normalized()
			var c := Vector2(_x0 + i * _cell, _z0 + j * _cell)
			for n in 3:
				var p := c + toward * (_cell * 0.5 + rng.randf_range(-0.4, 1.2)) + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.8, 1.8))
				var rel := p - root
				if skip.any(func(sk: Array) -> bool: return p.distance_to(sk[0]) < sk[1]):
					continue
				if absf(rel.dot(Vector2(d.y, -d.x))) < 2.6 and rel.dot(d) > -2.0 and rel.dot(d) < 20.0:
					continue
				var sc := rng.randf_range(0.35, 0.8)
				var y := maxf(h(p.x, p.y), wy) + 0.02
				var bs := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc * rng.randf_range(1.0, 1.5), sc * 0.55, sc * rng.randf_range(0.9, 1.3)))
				(kivet[(i + j + n) % 2 + (0 if rng.randf() < 0.6 else 2)] as Array[Transform3D]).append(Transform3D(bs, Vector3(p.x, y, p.y)))
	for k in kivet.size():  # luonnonkiviä harmaana ja ruskehtavana graniittina, sammalta päällä
		_multimesh_mat(B.kivi_mesh(k * 3 + 1, 1.0), kivet[k], B.shader_mat("res://shaders/kallio.gdshader",
			{"savy": Color(0.47, 0.46, 0.44) if k < 2 else Color(0.45, 0.39, 0.34), "sammal": 0.15}))


## Sataman asfalttiparkki (tasainen, tools/vaala_satama.py tasoittaa), auto ja pihan reunakivet.
func _sat_park(sd: Dictionary, d: Vector2, side: Vector2, yaw: float) -> void:
	var pc := Vector2(sd.park[0], sd.park[1])
	var pr := Vector2(sd.park_r[0], sd.park_r[1])
	var py := h(pc.x, pc.y)
	satama_park = Vector3(pc.x, py, pc.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var n := 24
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p0 := pc + side * cos(a0) * pr.x * 0.97 + d * sin(a0) * pr.y * 0.97
		var p1 := pc + side * cos(a1) * pr.x * 0.97 + d * sin(a1) * pr.y * 0.97
		for p in [pc, p0, p1]:
			st.add_vertex(Vector3(p.x, py + 0.035, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _surf_mat("asphalt")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var car_p := pc + side * (pr.x * 0.62) - d * 1.0
	B.parked_car(self, Vector3(car_p.x, py, car_p.y), rad_to_deg(yaw) + 90.0, Color(0.22, 0.36, 0.5))
	# Pyöreitä reunakiviä parkin rannan puolella.
	for k in 7:
		var q := pc + side * (-pr.x * 0.9 + k * pr.x * 0.3) + d * pr.y * 1.02
		if wet(q.x, q.y, 0.3):
			continue
		B.kivi(self, k, 0.3, Vector3(q.x, h(q.x, q.y) + 0.05, q.y), Vector3(1.25, 0.85, 1.0), 0.42 + 0.03 * (k % 3))


## Oulujoen silta: betonikansi, reunapalkit, kaiteet ja pilarit veteen; törmäys kannelle ja kaiteille.
func _build_bridges() -> void:
	var conc := Color(0.62, 0.62, 0.6)
	for br in data.bridges:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var body := StaticBody3D.new()
		add_child(body)
		for i in range(int(br[0]), int(br[1])):
			var a := road_pos(i)
			var b := road_pos(i + 1)
			var na := road_dir(i).cross(Vector3.UP)
			var nb := road_dir(i + 1).cross(Vector3.UP)
			var w: float = road[i][4] + 1.6
			var down := Vector3(0, -0.8, 0)
			_quad(st, a - na * w + down, b - nb * w + down, b + nb * w + down, a + na * w + down)
			for s in [-1.0, 1.0]:
				_quad(st, a + na * s * w + down, b + nb * s * w + down, b + nb * s * w, a + na * s * w)
				_quad(st, a + na * s * w, b + nb * s * w, b + nb * s * (w - 0.5) + Vector3(0, 0.25, 0), a + na * s * (w - 0.5) + Vector3(0, 0.25, 0))
			var mid := (a + b) / 2.0
			if i % 2 == 0:
				for s in [-1.0, 1.0]:
					var rp: Vector3 = mid + na * s * (w - 0.25)
					B.mesh(self, B.boxm(Vector3(0.08, 1.0, 0.08)), rp + Vector3(0, 0.7, 0), Color(0.35, 0.4, 0.42))
			for s in [-1.0, 1.0]:
				var ra: Vector3 = a + na * s * (w - 0.25) + Vector3(0, 1.15, 0)
				var rb: Vector3 = b + nb * s * (w - 0.25) + Vector3(0, 1.15, 0)
				B.tube(self, ra, rb, 0.05, Color(0.35, 0.4, 0.42))
				var wall := B.box_shape(Vector3(0.3, 1.4, a.distance_to(b) + 0.1), Vector3.ZERO)
				wall.transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), (ra + rb) / 2.0 + Vector3(0, -0.4, 0))
				body.add_child(wall)
			if (i - int(br[0])) % 12 == 6:
				B.mesh(self, B.boxm(Vector3(w * 1.6, mid.y - water_level + 2.0, 1.2)), Vector3(mid.x, (mid.y + water_level) / 2.0 - 1.5, mid.z),
					conc, Vector3(0, rad_to_deg(atan2(-road_dir(i).x, -road_dir(i).z)), 0))
		_bridge_deck(body, int(br[0]), int(br[1]))
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = B.mat(conc)
		mi.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		add_child(mi)


## Sillan kannen törmäys yhtenä ohuena pintana (tien pinta + 5 cm). Päissä pinta jatkuu 6 m luiskana 0,5 m maan
## alle: laatikon etureuna jäi tien päähän 10-20 cm kynnykseksi, johon mopo pysähtyi kuin seinään.
const DECK_RAMP := 6.0
const DECK_DROP := 0.5


func _bridge_deck(body: StaticBody3D, i0: int, i1: int) -> void:
	var rows: Array = []  # [keskipiste, sivuvektori * puolileveys]
	var first := road_pos(i0)
	var d0 := road_dir(i0)
	var last := road_pos(i1)
	var d1 := road_dir(i1)
	for k in [DECK_RAMP, DECK_RAMP / 2.0]:
		rows.append([first - d0 * k + Vector3(0, 0.05 - DECK_DROP * k / DECK_RAMP, 0), d0.cross(Vector3.UP) * (float(road[i0][4]) + 1.6)])
	for i in range(i0, i1 + 1):
		rows.append([road_pos(i) + Vector3(0, 0.05, 0), road_dir(i).cross(Vector3.UP) * (float(road[i][4]) + 1.6)])
	for k in [DECK_RAMP / 2.0, DECK_RAMP]:
		rows.append([last + d1 * k + Vector3(0, 0.05 - DECK_DROP * k / DECK_RAMP, 0), d1.cross(Vector3.UP) * (float(road[i1][4]) + 1.6)])
	var faces := PackedVector3Array()
	for r in rows.size() - 1:
		var a: Vector3 = rows[r][0]
		var b: Vector3 = rows[r + 1][0]
		var na: Vector3 = rows[r][1]
		var nb: Vector3 = rows[r + 1][1]
		faces.append_array([a - na, b - nb, b + nb, a - na, b + nb, a + na])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)


## Sivutiet, pihatiet, kevyen liikenteen väylät ja rautatie (OSM, tien mukana siirrettyinä).
## Sivutien pinta ja puolileveys: [kind, half]. Piirto (_build_side_roads) ja ajoalue (_build_drive_mask_calc) käyttävät
## samaa, jotta mopo ajaa täsmälleen tien pinnalla. Asfaltti kaksikaistaisena maantienä (ROAD_HALF,
## leveys 8 m); sora kuten Keskimmäisentie ja Paapelin soratiet: 2,6 m (service 1,8 m).
func _side_style(r: Dictionary) -> Array:
	var hw: String = r.hw
	if r.kind == "rail":
		return ["rail", 1.6]
	if hw in ["footway", "cycleway", "path", "pedestrian", "steps"]:
		return ["path" if r.surface != "asphalt" else "asphalt", 1.3]
	if r.get("street", 0) == 1:  # kapea asfalttikatu (STREET_HALF): ei piennarta eikä keskiviivaa
		return ["street", STREET_HALF]
	if hw in ["secondary", "tertiary", "residential"] or r.surface in ["asphalt", "paved"]:
		return ["asphalt", ROAD_HALF]
	return ["gravel", 1.8 if hw == "service" else GRAVEL_HALF]


var _surf_mats := {}


func _st_empty(st: SurfaceTool) -> bool:
	var va = st.commit_to_arrays()[Mesh.ARRAY_VERTEX]  # tyhjällä SurfaceToolilla null
	return va == null or (va as PackedVector3Array).is_empty()


## Tienpintojen materiaalit pintalajeittain; sora kuten Paapelin soratiet (mokki.gd).
func _surf_mat(kind: String) -> Material:
	if not _surf_mats.has(kind):
		_surf_mats[kind] = {
			"asphalt": func() -> Material: return _ground_mat(Color(0.17, 0.17, 0.18), Color(0.27, 0.27, 0.28), 0.05, 2.5, 0.25, 0.8),
			"shoulder": func() -> Material: return B.maa_mat("res://shaders/sora.gdshader", {"color_a": Color(0.47, 0.46, 0.42), "color_b": Color(0.56, 0.55, 0.5)}),
			"gravel": func() -> Material: return B.maa_mat("res://shaders/sora.gdshader", {"color_a": Color(0.53, 0.47, 0.37), "color_b": Color(0.64, 0.57, 0.45)}),
			"path": func() -> Material: return B.maa_mat("res://shaders/sora.gdshader", {"color_a": Color(0.5, 0.45, 0.36), "color_b": Color(0.6, 0.55, 0.45), "karike": 0.5}),
			"dash": func() -> Material: return B.mat(Color(0.9, 0.9, 0.84)),
			"rail": func() -> Material: return B.mat(Color(0.38, 0.35, 0.32)),
		}[kind].call()
	return _surf_mats[kind]


## Monikulmio (esim. parkki) maastoon sovitettuna pintana: kolmioitu ja leikattu maastoruudukolla kuten _ribbon.
func _poly_surface(st: SurfaceTool, poly: PackedVector2Array, lift: float) -> void:
	var idx := _kolmioi(poly)
	var out := PackedVector3Array()
	for t in range(0, idx.size() - 2, 3):
		_conform(Vector3(poly[idx[t]].x, 0, poly[idx[t]].y), Vector3(poly[idx[t + 1]].x, 0, poly[idx[t + 1]].y),
			Vector3(poly[idx[t + 2]].x, 0, poly[idx[t + 2]].y), out)
	st.set_normal(Vector3.UP)
	for v in out:
		st.add_vertex(Vector3(v.x, h(v.x, v.z) + lift, v.z))


## Soran peittämä alue (parkki, piha): kuten _poly_surface, mutta pisteväri kertoo matkan alueen reunaan (sora.gdshader: epätasainen reuna).
func _sorapinta(st: SurfaceTool, poly: PackedVector2Array, lift: float) -> void:
	var iso := Geometry2D.offset_polygon(poly, 0.3)  # rosoinen reuna vie keskimäärin saman verran
	if iso.size() == 1:
		poly = iso[0]
	var idx := _kolmioi(poly)
	var out := PackedVector3Array()
	for t in range(0, idx.size() - 2, 3):
		_conform(Vector3(poly[idx[t]].x, 0, poly[idx[t]].y), Vector3(poly[idx[t + 1]].x, 0, poly[idx[t + 1]].y),
			Vector3(poly[idx[t + 2]].x, 0, poly[idx[t + 2]].y), out)
	st.set_normal(Vector3.UP)
	for v in out:
		var p := Vector2(v.x, v.z)
		var d := 1.0
		for i in poly.size():
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
		st.set_color(Color(d, 0, 0))
		st.add_vertex(Vector3(v.x, h(v.x, v.z) + lift, v.z))


const ROAD_HALF := 4.0  # asfaltin puolileveys (kaksikaistainen maantie, 8 m)
const STREET_HALF := 2.75  # asfalttikadun puolileveys ("street", 5,5 m)
const GRAVEL_HALF := 2.6  # soratien puolileveys (Paapelin ja Keskimmäisentien sora)
const ROAD_SHOULDER := 1.2  # asfaltin piennar ("shoulder"-pinta, _surf_mat) molemmin puolin
const LIFT_SHOULDER := 0.03
const LIFT_ASPHALT := 0.045
const LIFT_DASH := 0.06
const LIFT_GRAVEL := 0.04
const LIFT_PATH := 0.035  # polku karikkeineen soratien alla: samalla korkeudella kaksi eri pintaa välkkyi risteyksissä (tievalke.tscn)


## Sivuteiden päät kiinni: leivonta (tools/vaala_bake.py on_route, 6 m näytteet) katkaisee sivutien siitä, missä se
## osuu reittiin, joten pää jää jopa 12 m irti ja väliin jää maastoa (Vaalantie Siitarin edessä, Käpytie, Rantatie);
## samoin osa sivuteistä jää irti toisesta sivutiestä (Pintatie, Sahanrannantie satamassa, pihatiet). Ajotien pää (ei
## kevyen liikenteen väylä eikä rata), joka ei jo kosketa toista tietä, jatketaan lähimmän tien keskiviivalle, kun se on
## reitistä alle LIITOS_MAX m tai toisesta ajotiestä alle LIITOS_SIVU m, pää osoittaa sitä kohti (LIITOS_KULMA) eikä
## jatke kulje rakennuksen läpi. Sillan kohdalle ei liitetä. Rivit VAALA liitos (testiajoissa).
const LIITOS_MAX := 16.0
const LIITOS_SIVU := 10.0
const LIITOS_KULMA := 60.0
const LIITOS_FOOT := ["footway", "path", "cycleway", "pedestrian", "steps", "bridleway"]


func _ajotie(r: Dictionary) -> bool:
	return r.kind == "road" and not str(r.get("hw", "")) in LIITOS_FOOT and r.name != "Vaalan tori" and r.pts.size() >= 2


func _liita_sivutiet() -> void:
	var n := 0
	var talot: Array = []  # [bbox, monikulmio]
	for bd in data.buildings:
		var poly := PackedVector2Array()
		for q in bd.pts:
			poly.append(Vector2(q[0], q[1]))
		if poly.size() >= 3:
			var bb := Rect2(poly[0], Vector2.ZERO)
			for q in poly:
				bb = bb.expand(q)
			talot.append([bb, poly])
	var teilla: Array = data.side_roads.filter(_ajotie)
	# Rajauslaatikot: vain tien pään lähellä olevat tiet ja reitin pätkät mitataan (kaikki kaikkia vastaan vei selaimessa
	# kummallakin kartalla noin 12 s, #526). Laatikon ulkopuolella etäisyys ylittää aina kosketuksen ja liitoksen rajan.
	var laatikot: Array[Rect2] = []
	for o: Dictionary in teilla:
		var lb := Rect2(o.pts[0][0], o.pts[0][1], 0, 0)
		for q in o.pts:
			lb = lb.expand(Vector2(q[0], q[1]))
		laatikot.append(lb.grow(maxf(LIITOS_SIVU, _side_style(o)[1]) + 0.1))
	const PATKA := 32
	var patkat: Array[Rect2] = []
	for a in range(0, road.size() - 1, PATKA):
		var lb := Rect2(road[a][0], road[a][2], 0, 0)
		var leveys := 0.0
		for i in range(a, mini(a + PATKA, road.size() - 1) + 1):
			lb = lb.expand(Vector2(road[i][0], road[i][2]))
			leveys = maxf(leveys, float(road[i][4]))
		patkat.append(lb.grow(maxf(LIITOS_MAX, leveys) + 0.1))
	for ri in teilla.size():
		var r: Dictionary = teilla[ri]
		var half: float = _side_style(r)[1]
		for loppu in [false, true]:
			var e := Vector2(r.pts[-1][0], r.pts[-1][1]) if loppu else Vector2(r.pts[0][0], r.pts[0][1])
			var e2 := Vector2(r.pts[-2][0], r.pts[-2][1]) if loppu else Vector2(r.pts[1][0], r.pts[1][1])
			# Lähin tie: reitti (silta-tieto) ja muut ajotiet; kosketus = pää jo toisen tien pinnalla.
			var best := Vector2.INF
			var raja := 0.0
			var silta := false
			var kosketus := false
			for a in patkat.size():
				if not patkat[a].has_point(e):
					continue
				for i in range(a * PATKA, mini((a + 1) * PATKA, road.size() - 1)):
					var q := Geometry2D.get_closest_point_to_segment(e, Vector2(road[i][0], road[i][2]), Vector2(road[i + 1][0], road[i + 1][2]))
					var dq := q.distance_to(e)
					kosketus = kosketus or dq <= float(road[i][4])
					if dq <= LIITOS_MAX and (best == Vector2.INF or dq < best.distance_to(e)):
						best = q
						raja = LIITOS_MAX
						silta = int(road[i][6]) == 1 or int(road[i + 1][6]) == 1
			for oi in teilla.size():
				if not laatikot[oi].has_point(e):
					continue
				var o: Dictionary = teilla[oi]
				if o == r:
					continue
				var oh: float = _side_style(o)[1]
				for j in o.pts.size() - 1:
					var q := Geometry2D.get_closest_point_to_segment(e, Vector2(o.pts[j][0], o.pts[j][1]), Vector2(o.pts[j + 1][0], o.pts[j + 1][1]))
					var dq := q.distance_to(e)
					kosketus = kosketus or dq <= oh
					if dq <= LIITOS_SIVU and (best == Vector2.INF or dq < best.distance_to(e)):
						best = q
						raja = LIITOS_SIVU
						silta = false
			if kosketus or best == Vector2.INF or silta:
				continue
			if absf(rad_to_deg((e - e2).angle_to(best - e))) > LIITOS_KULMA:
				continue  # pää ei osoita tietä kohti (kulkee sen vieressä tai kääntyy pois)
			var lapi := false
			var lohko := Rect2(e, Vector2.ZERO).expand(best).grow(half)
			for t in talot:
				if (t[0] as Rect2).intersects(lohko):
					for k in 9:
						if Geometry2D.is_point_in_polygon(e.lerp(best, (k + 1) / 10.0), t[1]):
							lapi = true
							break
				if lapi:
					break
			if lapi:
				continue
			var pt := [snappedf(best.x, 0.01), snappedf(best.y, 0.01)]
			if loppu:
				r.pts.append(pt)
			else:
				r.pts.insert(0, pt)
			laatikot[ri] = laatikot[ri].merge(Rect2(best, Vector2.ZERO).grow(maxf(LIITOS_SIVU, half) + 0.2))  # jatkettu tie
			n += 1
			if B.diag():
				print("VAALA liitos %s %s %s %s -> %s (%.1f m, %s)" % [alue, r.name, str(r.get("hw", "")), e, best, e.distance_to(best),
					"reitti" if raja == LIITOS_MAX else "sivutie"])
	if B.diag():
		print("VAALA sivuteiden päitä liitetty %d (%s)" % [n, alue])


func _build_side_roads() -> void:
	var sts := {}
	for kind in ["asphalt", "shoulder", "dash", "gravel", "path", "rail"]:
		sts[kind] = SurfaceTool.new()
		sts[kind].begin(Mesh.PRIMITIVE_TRIANGLES)
	var sleepers: Array[Transform3D] = []
	var rail_bridge: Array = []  # [a, b] kiskojen tasossa joen yli
	for r in data.side_roads:
		var pts: Array = r.pts
		if r.name == "Vaalan tori":
			continue  # kävelyalue, piirretään kivetyksenä (_build_tori)
		var style := _side_style(r)
		var kind: String = style[0]
		var half: float = style[1]
		if kind != "rail":
			var line := PackedVector2Array()
			for q in pts:
				line.append(Vector2(q[0], q[1]))
			match kind:
				"asphalt":
					_ribbon(sts.shoulder, line, half + ROAD_SHOULDER, LIFT_SHOULDER)
					_ribbon(sts.asphalt, line, half, LIFT_ASPHALT)
					_dashes(sts.dash, line, LIFT_DASH)
				"street":
					_ribbon(sts.asphalt, line, half, LIFT_ASPHALT)
				"gravel":
					_soranauha(sts.gravel, line, half, LIFT_GRAVEL)
				_:
					_soranauha(sts.path, line, half, LIFT_PATH)
			continue
		var st: SurfaceTool = sts[kind]
		for j in pts.size() - 1:
			var a := Vector2(pts[j][0], pts[j][1])
			var b := Vector2(pts[j + 1][0], pts[j + 1][1])
			var n := (b - a).normalized().orthogonal() * half
			var lift := 0.05
			# Rata: leivottu korkeus (penger ja alikulun ratasilta), Oulujoen ratasillalla kiskot vähintään 3 m
			# vedenpinnan yläpuolella.
			var ya := h(a.x, a.y)
			var yb := h(b.x, b.y)
			if kind == "rail":
				ya = maxf(maxf(ya, pts[j][2] if pts[j].size() > 2 else ya), water_level + 3.0)
				yb = maxf(maxf(yb, pts[j + 1][2] if pts[j + 1].size() > 2 else yb), water_level + 3.0)
			var gy := func(p: Vector2) -> float:
				return lerpf(ya, yb, clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.01), 0.0, 1.0))
			var v := func(p: Vector2) -> Vector3: return Vector3(p.x, gy.call(p) + lift, p.y)
			_quad(st, v.call(a + n), v.call(b + n), v.call(b - n), v.call(a - n))
			# Sepeliluiskat sivuille (ei rakoa maastoon).
			var skirt := Vector3(0, -0.7, 0)
			for sn: float in [-1.0, 1.0]:
				var e := n * sn
				var e2 := n * sn * 1.6
				_quad(st, v.call(a + e), v.call(b + e), v.call(b + e2) + skirt, v.call(a + e2) + skirt)
			var dir := (b - a).normalized()
			var steps := int(a.distance_to(b) / 0.8)
			for s in steps:
				var p := a.lerp(b, float(s) / steps)
				sleepers.append(Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.y)), Vector3(p.x, gy.call(p) + 0.1, p.y)))
			for off in [-0.72, 0.72]:
				var o: Vector2 = dir.orthogonal() * off
				B.tube(self, Vector3(a.x + o.x, ya + 0.22, a.y + o.y), Vector3(b.x + o.x, yb + 0.22, b.y + o.y),
					0.04, Color(0.5, 0.45, 0.4))
			var up = data.get("underpass")
			var up2 = data.get("underpass2")
			var at_under: bool = (up != null and a.distance_to(Vector2(up.at[0], up.at[1])) < 60.0) \
				or (up2 != null and a.distance_to(Vector2(up2.at[0], up2.at[1])) < 60.0)
			# Joen yli (kiskot reilusti maan yläpuolella): teräsristikkosilta (_build_truss) koko jaksolle.
			if not at_under and minf(ya, yb) - maxf(h(a.x, a.y), h(b.x, b.y)) > 2.0:
				rail_bridge.append([Vector3(a.x, ya, a.y), Vector3(b.x, yb, b.y)])
	for kind in sts:
		var st: SurfaceTool = sts[kind]
		if _st_empty(st):
			continue
		if kind == "rail":
			st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _surf_mat(kind)
		if kind != "rail":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	if not sleepers.is_empty():
		_multimesh(B.boxm(Vector3(2.4, 0.16, 0.24)), sleepers, Color(0.4, 0.38, 0.35))
	# Peräkkäiset siltapätkät yhdeksi jaksoksi, kullekin oma ristikkosilta.
	var runs: Array = []
	for sg in rail_bridge:
		if not runs.is_empty() and (runs[-1][1] as Vector3).distance_to(sg[0]) < 1.0:
			runs[-1][1] = sg[1]
		else:
			runs.append([sg[0], sg[1]])
	for rn in runs:
		if (rn[0] as Vector3).distance_to(rn[1]) > 8.0:
			Train.build_truss(self, rn[0], rn[1], water_level)
	_build_train()


## Satunnainen juna (train.gd) pääradalle: radan OSM-pätkät ketjutetaan läntisimmästä päästä eteenpäin (seuraava
## pätkä alkaa edellisen päästä ja jatkaa samaan suuntaan), korkeus kuten kiskoilla.
var train: Node3D
const TRAIN_WEST_MARGIN := 40.0  # reitti alkaa näin paljon ratasillan itäpään jälkeen


func _build_train() -> void:
	var lines: Array = []
	for r in data.side_roads:
		if r.kind != "rail" or r.pts.size() < 2 or r.name == "Asemaraide":
			continue
		var pl := PackedVector3Array()
		for q in r.pts:
			var y := maxf(maxf(h(q[0], q[1]), q[2] if q.size() > 2 else -INF), water_level + 3.0)
			pl.append(Vector3(q[0], y, q[1]))
		lines.append(pl)
	if lines.is_empty():
		return
	var start := -1
	var rev := false
	for li in lines.size():
		var pl: PackedVector3Array = lines[li]
		for e in 2:
			var q: Vector3 = pl[0] if e == 0 else pl[pl.size() - 1]
			if start < 0 or q.x < (lines[start][0] if not rev else lines[start][lines[start].size() - 1]).x:
				start = li
				rev = e == 1
	var path := PackedVector3Array()
	var used := {start: true}
	var cur: PackedVector3Array = lines[start].duplicate()
	if rev:
		cur.reverse()
	path.append_array(cur)
	while true:
		var end := path[path.size() - 1]
		var d := (end - path[maxi(path.size() - 3, 0)])
		d.y = 0.0
		d = d.normalized()
		var best := -1
		var best_dot := 0.7
		var best_rev := false
		for li in lines.size():
			if used.has(li):
				continue
			var pl: PackedVector3Array = lines[li]
			for e in 2:
				var a: Vector3 = pl[0] if e == 0 else pl[pl.size() - 1]
				var b: Vector3 = pl[mini(2, pl.size() - 1)] if e == 0 else pl[maxi(pl.size() - 3, 0)]
				if Vector2(a.x - end.x, a.z - end.z).length() > 1.5:
					continue
				var nd := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
				if nd.dot(d) > best_dot:
					best_dot = nd.dot(d)
					best = li
					best_rev = e == 1
		if best < 0:
			break
		used[best] = true
		var nxt: PackedVector3Array = lines[best].duplicate()
		if best_rev:
			nxt.reverse()
		path.append_array(nxt.slice(1))
	# Junat eivät aja Oulujoen ratasillalle: reitti alkaa TRAIN_WEST_MARGIN m sillan itäpään (kiskot reilusti maan
	# yläpuolella tai veden päällä) jälkeen. Asema on lähellä radan länsipäätä, ja muuten saapuva juna ilmestyisi
	# ja lähtevä katoaisi sillalla tien vieressä.
	var ast = data.get("keskusta", {}).get("asema")
	if ast != null:
		var west := INF
		for q in ast.platform:
			west = minf(west, float(q[0]))
		var last := -1
		for i in path.size():
			var q: Vector3 = path[i]
			if q.x >= west:
				break
			if code_at(q.x, q.z) == WATER or q.y - h(q.x, q.z) > 2.0:
				last = i
		if last >= 0:
			var cut := last
			while cut < path.size() - 2 and path[cut].distance_to(path[last]) < TRAIN_WEST_MARGIN and path[cut + 1].x < west:
				cut += 1
			path = path.slice(cut)
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	if total < 300.0:
		return
	train = load("res://scripts/train.gd").new()
	train.name = "Juna"
	add_child(train)
	train.setup(path)
	if station_plat != Vector3.ZERO:
		station_t = train.nearest_t(station_plat)
	if B.diag():  # vain testiajoissa
		print("VAALA juna: rata %.0f m, %d pätkää, laituri %.0f m radan alusta" % [total, used.size(), station_t])


## Radan alikulku (Vuolijoentie radan ali juuri ennen Oulujokea) ohikulkuvideon mukaan: harmaa betonikansi ohuine
## reunapalkkeineen ja teräskaiteineen, tien molemmin puolin hoikka pilaripari poikkipalkin kanssa, ja kannen päät
## maatukien varassa ratapenkereen luiskien päällä (ei pystymuureja: penger laskee luiskana tien tasoon). Alikulku-
## korkeuden kilpi kannen reunoissa. Penger, luiskat ja kiskot ovat leivonnassa (vaala_bake.py UNDER_OPEN, UNDER_SLOPE).
var underpass_i := -1
const UNDER_PIER := 2.4  # pilarit vähintään näin kauas ajoradan reunasta
const DECK_W := 6.4      # kannen leveys radan poikki
const PIER_R := 0.42     # pyöreä pilari


func _build_underpass() -> void:
	var u = data.get("underpass")
	if u != null:
		var i: int = u.i
		underpass_i = i
		var at := road_pos(i)
		at.y = float(u.road_y)
		var road_dist := func(q: Vector3) -> float:
			var best := INF
			for k in range(maxi(i - 40, 0), mini(i + 40, road.size() - 1)):
				var pa := road_pos(k)
				var pb := road_pos(k + 1)
				var c := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), Vector2(pa.x, pa.z), Vector2(pb.x, pb.z))
				best = minf(best, c.distance_to(Vector2(q.x, q.z)))
			return best
		_under_structure(u, at, road_dir(i), road_dist, DECK_W)
	# Satamantien alikulku (tools/vaala_alikulku.py): tie kulkee leikkauksessa asemaradan alla, kiskot kannen päällä.
	var u2 = data.get("underpass2")
	if u2 != null:
		var line := PackedVector2Array()
		for r in data.side_roads:
			if r.name == u2.road:
				for q in r.pts:
					line.append(Vector2(q[0], q[1]))
		var at2 := Vector3(u2.at[0], float(u2.road_y), u2.at[1])
		var fd2 := Vector3(u2.road_dir[0], 0, u2.road_dir[1]).normalized()
		var road_dist2 := func(q: Vector3) -> float:
			var best := INF
			for k in line.size() - 1:
				var c := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), line[k], line[k + 1])
				best = minf(best, c.distance_to(Vector2(q.x, q.z)))
			return best
		_under_structure(u2, at2, fd2, road_dist2, float(u2.deck_w))


## Alikulun rakenne: kansi radan suuntaan, reunapalkit ja kaiteet, pilaririvit tien molemmin puolin, maatuet ja kilvet.
## at = tien keskilinjan piste alikulun kohdalla (y = tien pinta), fd = tien suunta, deck_w = kannen leveys radan poikki.
func _under_structure(u: Dictionary, at: Vector3, fd: Vector3, road_dist: Callable, deck_w: float) -> void:
	var rd := Vector3(u.dir[0], 0, u.dir[1]).normalized()
	var sin_a := maxf(absf(rd.cross(fd).y), 0.35)
	var hw: float = u.hw
	var deck: float = u.deck
	var H := deck - 0.1 - at.y
	var conc := Color(0.7, 0.69, 0.66)
	var under := Color(0.5, 0.5, 0.48)
	var steel := Color(0.42, 0.44, 0.45)
	# Kansi radan suuntaan luiskan yläpäähän asti (tien keskilinjasta aukko + luiska).
	var reach: float = hw + float(u.get("open", 13.0)) + H / float(u.get("slope", 0.55)) + 1.5
	var dl := reach / sin_a * 2.0
	var basis := Basis(Vector3.UP, atan2(rd.x, rd.z))
	var deck_c := Vector3(at.x, deck - 0.45, at.z)
	var slab := B.mesh(self, B.boxm(Vector3(deck_w - 0.6, 0.7, dl)), deck_c, under)
	slab.basis = basis
	# Reunapalkit: vaalea betoni kannen pinnan yläpuolelle, alareuna laatan alle.
	for e: float in [-1.0, 1.0]:
		var em := B.mesh(self, B.boxm(Vector3(0.36, 1.25, dl)), deck_c + basis.x * e * (deck_w / 2.0 - 0.18) + Vector3(0, 0.12, 0), conc)
		em.basis = basis
		# Kaide: tolpat 1,6 m välein, käsijohde ja välijohde.
		var gp := deck_c + basis.x * e * (deck_w / 2.0 - 0.18) + Vector3(0, 0.75, 0)
		for k2 in int(dl / 1.6) + 1:
			var pp: Vector3 = gp - basis.z * dl / 2.0 + basis.z * k2 * 1.6 + Vector3(0, 0.55, 0)
			B.mesh(self, B.boxm(Vector3(0.07, 1.1, 0.07)), pp, steel)
		for ry: float in [1.1, 0.55]:
			var rt := gp + Vector3(0, ry, 0)
			B.tube(self, rt - basis.z * dl / 2.0, rt + basis.z * dl / 2.0, 0.035, steel)
	# Pilaririvit tien molemmin puolin: kaksi pyöreää pilaria kannen leveydellä ja poikkipalkki. Paikka haetaan radan
	# akselilta mittaamalla todellinen etäisyys tien keskilinjaan (tie kaartaa alikulussa): kumpikaan pilari ei osu
	# kaistalle eikä pientareelle.
	var pier_body := StaticBody3D.new()
	add_child(pier_body)
	var cols_x: Array[float] = [-(deck_w / 2.0 - 1.0), deck_w / 2.0 - 1.0]
	if deck_w > 9.0:
		cols_x = [-(deck_w / 2.0 - 1.0), 0.0, deck_w / 2.0 - 1.0]
	for s: float in [-1.0, 1.0]:
		var along := 0.0
		while along < 40.0:
			var ok := true
			for w: float in cols_x:
				var q := Vector3(at.x, 0, at.z) + basis.z * along * s + basis.x * w
				if road_dist.call(q) < hw + UNDER_PIER + PIER_R:
					ok = false
			if ok:
				break
			along += 0.25
		var row := Vector3(at.x, 0, at.z) + basis.z * along * s
		for w: float in cols_x:
			var pp := row + basis.x * w
			var gy := minf(h(pp.x, pp.z), at.y) - 0.3
			var ph := deck - 1.45 - gy
			B.mesh(self, B.cyl(PIER_R, PIER_R, ph, 14), Vector3(pp.x, gy + ph / 2.0, pp.z), conc)
			var pcs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new()
			cyl.radius = PIER_R
			cyl.height = ph
			pcs.shape = cyl
			pcs.position = Vector3(pp.x, gy + ph / 2.0, pp.z)
			pier_body.add_child(pcs)
		var bm := B.mesh(self, B.boxm(Vector3(deck_w - 0.4, 0.6, 1.1)), Vector3(row.x, deck - 1.15, row.z), conc)
		bm.basis = basis
	# Maatuet kannen päissä luiskan päällä (osin maan sisällä).
	for s: float in [-1.0, 1.0]:
		var ab := Vector3(at.x, deck - 1.5, at.z) + basis.z * s * (dl / 2.0 - 0.7)
		var am := B.mesh(self, B.boxm(Vector3(deck_w + 0.6, 2.2, 1.4)), ab, conc.darkened(0.08))
		am.basis = basis
	# Alikulkukorkeus kannen reunaan molempiin ajosuuntiin.
	for s: float in [-1.0, 1.0]:
		var plate := Merkit.merkki(self, "korkeus", {"arvo": "4,6 m", "koko": 1.25})
		plate.position = at - fd * s * (deck_w / 2.0 / sin_a + 0.1) + Vector3(0, H - 1.05, 0)
		plate.rotation.y = atan2(-fd.x * s, -fd.z * s)


## Rakennukset OSM:n pohjista: omakotitalot vaakapaneelilla ja harjakatolla, vajat pystylaudoituksella, isot
## tiilestä, rappauksesta tai betonielementeistä tasakatolla. Seinä- ja kattokuviot shadereista (facade, roof),
## materiaali verteksivärin alfassa. Nimetyille kyltti tien puolelle, kirkolle torni, asemalle laituri.
const WOOD := 1.0
const BOARD := 0.75
const BRICK := 0.5
const PLASTER := 0.25
const CONCRETE := 0.0
const SEAM_ROOF := 1.0
const TILE_ROOF := 0.5
const FELT_ROOF := 0.0

var _doors: Array[Transform3D] = []
var _raystaat := Raystaat.Erat.new()  # räystäät, kourut, syöksytorvet ja nurkkalaudat ruuduittain
var _doors_katos: Array[Transform3D] = []  # ovet ison katoksen alla (_flat_details): ei omaa lippaa
var _shop_doors: Array[Transform3D] = []  # liikkeiden lasipariovet
var _chimneys: Array[Transform3D] = []
var _balconies: Array[Transform3D] = []
var _shop_glass: Array[Transform3D] = []
var _shop_frames: Array[Transform3D] = []
var _garage_doors: Array[Transform3D] = []
var _seinakyltit: Array = []  # [kyltti, talon pohja, katon reuna]: talojen nimikyltit, jotka väistävät ikkunoita ja ovikatoksia (_sovita_kyltit)


func _build_buildings() -> void:
	_walls = SurfaceTool.new()
	_walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	_walls.set_smooth_group(-1)  # tasainen normaali kuten Kajaanissa: talojen kulmat ja harjat eivät varjostu pyöreinä
	_walls.set_uv(Vector2.ZERO)  # UV = (sokkelin korkeus, kerroskorkeus) julkisivun vyöhykkeille (facade.gdshader)
	var path_grid := _side_road_grid()
	_roofs = SurfaceTool.new()
	_roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_roofs.set_smooth_group(-1)
	var body := StaticBody3D.new()
	add_child(body)
	var house_cols := [Color(0.62, 0.16, 0.12), Color(0.86, 0.74, 0.42), Color(0.92, 0.91, 0.86), Color(0.45, 0.3, 0.2),
		Color(0.55, 0.62, 0.66), Color(0.8, 0.55, 0.3), Color(0.93, 0.9, 0.78), Color(0.7, 0.72, 0.62)]
	var brick_cols := [Color(0.6, 0.26, 0.17), Color(0.72, 0.42, 0.28), Color(0.52, 0.3, 0.22), Color(0.82, 0.7, 0.5)]
	var plaster_cols := [Color(0.9, 0.88, 0.82), Color(0.86, 0.8, 0.66), Color(0.78, 0.8, 0.8), Color(0.92, 0.86, 0.74)]
	_cull_buildings()
	fill_log.clear()
	_fill_others.clear()
	for bd in data.buildings:
		var op := PackedVector2Array()
		for q in bd.pts:
			op.append(Vector2(q[0], q[1]))
		if op.size() >= 3:
			_fill_others.append([int(bd.id), op, _bbox(op)])
	for bd in data.buildings:
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		if pts.size() < 3:
			continue
		var id: int = bd.id
		var cen := Vector2.ZERO
		for q in pts:
			cen += q
		if (cen / pts.size()).distance_to(_mokki_c()) < MOKKI_CLEAR_R:
			continue  # mökin pihapiiri tehdään mökin malleilla (_build_mokki_yard)
		if bd.kind == "shed" and _zabuki != Vector3.INF and (cen / pts.size()).distance_to(Vector2(_zabuki.x, _zabuki.z)) < 5.0:
			continue  # torin kioskin paikalla on Zabuki (_build_tori)
		if id == SIITARI_ID:
			_build_siitari(pts, body)
			continue
		if id == station_id:
			continue  # asemarakennus omalla mallillaan (_build_station)
		if id == VETURITALLI_ID:
			continue  # Veturitalli omalla mallillaan (_build_veturitalli)
		if yksi and id in Raitti.IDS:
			continue  # kylänraitin liiketalot kuvan mukaan (_build_raitti, vaala_raitti.gd)
		if yksi and id in Ahmala.IDS:
			continue  # Ahmalan pihapiiri omalla mallillaan (vaala_ahmala.gd)
		if yksi and id in Talot.IDS:
			continue
		if yksi and Kiertotie.IDS.has(id):
			continue  # Kiertotien 70-luvun talot kuvan ja laserin mukaan (vaala_kiertotie.gd)  # terveyskeskus ja Alatalo omilla malleillaan, vuoden 2012 koulu ei 90-luvulla (vaala_talot.gd)
		if bd.kind == "shed" and _on_side_road(pts, path_grid):
			continue  # OSM:n vaja polun tai pihatien päällä (kartat eivät täsmää): tie jää ajettavaksi

		# Isot laatikot pienemmiksi: laajat yksiväriset seinät näyttävät pelin mittakaavassa autioilta.
		if not yksi and not id in [HOTEL_ID, GASTHAUS_ID, TYOKKARI_ID, KIRPPIS_ID, TEKSTIILI_ID, KALEVA_ID] and not str(bd.name).contains("kirkko"):
			var area0 := absf(_poly_area(pts))
			if area0 > BIG_AREA:
				var f := clampf(pow(BIG_AREA / area0, 0.25), 0.72, 1.0)
				var cc := cen / pts.size()
				for k in pts.size():
					pts[k] = cc + (pts[k] - cc) * f
		# Tie tai polku kulkee pohjan läpi tai aivan seinän vierestä (aineistot eivät täsmää): rakennusta kutistetaan,
		# kunnes tielle jää tilaa, tai se jätetään pois.
		if not id in [HOTEL_ID, GASTHAUS_ID, TYOKKARI_ID, KIRPPIS_ID, TEKSTIILI_ID, KALEVA_ID] and not str(bd.name).contains("Market"):
			var cc2 := Vector2.ZERO
			for q in pts:
				cc2 += q
			cc2 /= pts.size()
			var fit := false
			for f2: float in [1.0, 0.9, 0.8, 0.7]:
				var test := PackedVector2Array()
				for q in pts:
					test.append(cc2 + (q - cc2) * f2)
				var grown := Geometry2D.offset_polygon(test, 1.8)
				if grown.is_empty() or not _crossed_by_road(grown[0], path_grid):
					pts = test
					fit = true
					break
			if not fit:
				continue
		if _fill_ok(bd, id, pts):
			_fill_house(bd, id, pts, path_grid, body)  # nimetön talo: maiseman täytetalo K1–K5
			continue
		var name: String = bd.name
		var type: String = bd.type
		var levels: int = bd.levels
		var obb := _obb(pts)
		# Lattia: rinteessä (pohjan reunan maanpinnassa yli 0,6 m eroa) korkeimman maan mukaan (90. persentiili 1 m
		# välein), seinä jatkuu alimpaan kohtaan sokkeliksi. Ennen alimman kulman mukaan, jolloin ylärinteen puolella
		# ovet ja ikkunat jäivät maan sisään (laservertailu 2022: osuuspankki 1,8 m, ~50 taloa yli 1 m).
		var g_samp: Array = []
		for g_i in pts.size():
			var g_pa := pts[g_i]
			var g_pb := pts[(g_i + 1) % pts.size()]
			var g_ns := maxi(1, int(g_pa.distance_to(g_pb)))
			for g_k in g_ns:
				var g_q := g_pa.lerp(g_pb, float(g_k) / g_ns)
				g_samp.append(h(g_q.x, g_q.y))
		g_samp.sort()
		var g_lo: float = g_samp[0]
		var g_hi: float = g_samp[mini(g_samp.size() - 1, int(g_samp.size() * 0.9))]
		var wall0 := g_lo - 0.3  # seinän alareuna
		var base := wall0 if g_hi - g_lo <= 0.6 else g_hi - 0.35  # lattia - 0,3 (ovet ja ikkunat base + 0,3)
		var hsh := absi(id)
		var kind: String = bd.kind
		var col: Color
		var mat := WOOD
		var roof_col: Color = [Color(0.18, 0.18, 0.2), Color(0.45, 0.14, 0.1), Color(0.3, 0.3, 0.32), Color(0.22, 0.28, 0.24)][(hsh / 7) % 4]
		var roof_mat := SEAM_ROOF if (hsh / 3) % 3 != 0 else TILE_ROOF
		var wall_h := 2.8 * levels + 0.4
		var flat := false
		if kind == "shed":
			wall_h = 2.4
			col = [Color(0.55, 0.14, 0.1), Color(0.4, 0.3, 0.22), Color(0.6, 0.6, 0.58), Color(0.72, 0.6, 0.35)][hsh % 4]
			mat = BOARD
			roof_mat = SEAM_ROOF
		elif kind == "house" or type in ["terrace", "house", "detached", "residential"]:
			col = house_cols[hsh % house_cols.size()]
		else:
			flat = true
			roof_mat = FELT_ROOF
			roof_col = Color(0.24, 0.24, 0.26)
			match hsh % 3:
				0:
					mat = BRICK
					col = brick_cols[(hsh / 3) % brick_cols.size()]
				1:
					mat = PLASTER
					col = plaster_cols[(hsh / 3) % plaster_cols.size()]
				_:
					mat = CONCRETE
					col = Color(0.74, 0.72, 0.68)
			if levels <= 1:
				wall_h = 4.6  # liikerakennus: korkea kerros
		if type in ["roof", "service"]:
			wall_h = 3.2
		# Pohjapiirros ei ole suorakaide (siivet, L- ja U-muodot): laserin harjakatto siivittäin (raystaat.gd siivet), muuten tasakatto.
		var laser_harja: bool = str(bd.get("lroof", "unknown")) in ["gable", "hip"]
		var area := absf(_poly_area(pts))
		var boxy: bool = area > 0.75 * obb.size.x * obb.size.y or (laser_harja and not Raystaat.siivet(pts, obb).is_empty())  # kulmatalo saa siipikatot
		if not boxy:
			flat = true
		# Korkeus laserkeilauksesta (tools/kartta/vaala_tarkka.py): harjakatossa seinät harjasta katon nousun verran
		# alempana, tasakatossa katon taso.
		var ridge: float = bd.get("h", 0.0)
		# Laser 2011 (tools/vaala_katot.py): räystäs ez ja harja rz (N2000), kattotyyppi lroof ja harjan suunta lrd;
		# katon väri rc ortokuvasta 2010 (tools/vaala_katot_varit.py). Kuvalla tehdyt talot (kirkko, asema, hotelli)
		# ohittavat nämä alla.
		var laser: bool = bd.has("ez") and bd.has("lroof") and bd.lroof != "unknown"
		var l_rise := 0.0
		var l_hip := false
		if bd.has("rc"):
			roof_col = Color(float(bd.rc[0]), float(bd.rc[1]), float(bd.rc[2]))
		if laser:
			wall_h = clampf(float(bd.ez) - base - 0.3, 2.2, 30.0)
			flat = bd.lroof == "flat" or not boxy
			l_hip = bd.lroof == "hip"
			var rd := Vector2(float(bd.lrd[0]), float(bd.lrd[1]))
			if absf(rd.dot(obb.ax)) < 0.7:  # harja lyhyen sivun suuntaan: akselit ristiin (_gable vetää harjan X:n suuntaan)
				obb = {"center": obb.center, "size": Vector2(obb.size.y, obb.size.x), "angle": float(obb.angle) + PI / 2.0,
					"ax": obb.ay, "ay": -(obb.ax as Vector2)}
			l_rise = clampf(Raystaat.laserharja(float(bd.rz) - float(bd.ez), obb.size.y), 0.4, 8.0)
		elif ridge > 2.0:
			if flat:
				wall_h = clampf(ridge - 0.3, 2.2, 30.0)
			else:
				wall_h = clampf(ridge - clampf(obb.size.y * 0.32, 0.8, 3.2) - 0.3, 2.2, 12.0)
		var church := name.contains("kirkko")
		var station := type == "train_station"
		if church:
			col = Color(0.95, 0.94, 0.9)
			mat = PLASTER
			wall_h = 6.5
			flat = false
			roof_mat = SEAM_ROOF
			roof_col = Color(0.3, 0.3, 0.33)
		elif station:
			col = Color(0.88, 0.72, 0.36)  # keltainen puuasema
			mat = WOOD
			flat = false
			roof_mat = SEAM_ROOF
			roof_col = Color(0.5, 0.14, 0.1)
		elif type == "church":
			flat = false
			mat = WOOD
			col = Color(0.93, 0.92, 0.88)
		if id == HOTEL_ID:
			col = Color(0.78, 0.62, 0.46)
			mat = BRICK
			wall_h = 6.2  # kaksi kerrosta (3,1 m kukin)
			flat = false
		elif id == GASTHAUS_ID:
			# Torin laidan keltainen puinen hallitalo (katukuva heinäkuu 2009): yksi korkea kerros, punainen peltiharjakatto.
			col = Color(0.88, 0.72, 0.36)
			mat = WOOD
			flat = false
			levels = 1
			roof_col = Color(0.62, 0.22, 0.22)
			roof_mat = SEAM_ROOF
		elif id == KIRPPIS_ID:
			col = Color(0.9, 0.9, 0.86)  # valkoinen pystyprofiilipelti (BOARD = pystyuritus)
			mat = BOARD
			flat = false
			levels = 2
			wall_h = 6.0  # kauppakerros 3,2 m ja asuinkerros 2,8 m (kuva)
			roof_col = Color(0.36, 0.26, 0.22)  # ruskea huopakatto
			roof_mat = FELT_ROOF
		elif id == TEKSTIILI_ID:
			col = Color(0.42, 0.11, 0.09)  # tummanpunainen puu (yläkerta)
			mat = WOOD
			flat = false
			levels = 2
			wall_h = 6.0
			roof_col = Color(0.22, 0.22, 0.24)
			roof_mat = FELT_ROOF
		elif id == KALEVA_ID:
			col = Color(0.92, 0.92, 0.9)
			mat = PLASTER
			flat = false
			levels = 2
			wall_h = 6.2
			roof_col = Color(0.2, 0.2, 0.22)
			roof_mat = FELT_ROOF
		elif id == SMARKET_ID:
			col = Color(0.93, 0.92, 0.89)
			mat = PLASTER
			levels = 1
		if flat and wall_h > 9.0 and not laser and not id in [HOTEL_ID, GASTHAUS_ID] + RAITTI_KUVAT:
			levels = mini(maxi(levels, 1), 3)
			wall_h = minf(wall_h, 2.9 * maxi(levels, 2) + 0.6)  # matalammiksi: Vaalan liikerakennukset ovat 1-3-kerroksisia
		var top := base + wall_h + 0.3
		obb.pts = pts  # ovien paikat oikealta seinältä (_seinalla)
		_prism(pts, wall0, top, col, mat, wall_h / maxi(levels, 1) if kind != "shed" else 0.0, base)
		if mat == WOOD or mat == BOARD:
			Raystaat.nurkat(_raystaat.era(obb.center), pts, base + (0.66 if kind != "shed" else 0.1), top - (0.0 if flat else 0.05), Raystaat.VALKO)
		if flat:
			_flat_roof(pts, top, roof_col)
			_parapet(pts, top, col, mat)
		else:
			var rise := clampf(obb.size.y * 0.32, 0.8, 3.2)
			var runko := obb  # katon runko: piipun paikka
			if id == KIRPPIS_ID:
				rise = obb.size.y * 0.5 * tan(deg_to_rad(16.0))  # matala aumakatto
			var custom: bool = church or station or id in [HOTEL_ID] + RAITTI_KUVAT
			if laser and not custom:
				rise = l_rise
			if church:
				rise = obb.size.y * 0.5
			if id in RAITTI_KUVAT:  # räystäs (m; Tekstiilitalossa parvekkeen yli) ja kattokulma kuvista
				var kulma: Array = {KIRPPIS_ID: [0.8, 16.0], TEKSTIILI_ID: [1.5, 14.0], KALEVA_ID: [1.1, 14.0]}[id]
				for osa: Dictionary in Raystaat.katot(_raystaat.era(obb.center), pts, obb, top, Raystaat.VALKO, true):
					_hip_roof(osa.center, osa.ay, osa.ax, osa.size.x, osa.size.y, top, kulma[0], deg_to_rad(kulma[1]), roof_col, B.PINTA_HUOPA, osa.get("siipi", false), pts)
			elif l_hip and laser and not custom and obb.size.x >= obb.size.y:
				# Aumakatto: kulma laserin harjan noususta (räystään ulottuma 0,5 m kuten _gable).
				for osa: Dictionary in Raystaat.katot(_raystaat.era(obb.center), pts, obb, top, Raystaat.VALKO, true):
					runko = osa if not osa.get("siipi", false) and not osa.get("lisa", false) else runko
					var nousu := rise * float(osa.get("nousu", 1.0))
					if osa.size.x >= osa.size.y or osa.get("siipi", false):
						_hip_roof(osa.center, osa.ay, osa.ax, osa.size.x, osa.size.y, top, 0.5, atan2(nousu, osa.size.y / 2.0 + 0.5), roof_col, B.PINTA_PELTIKATTO,
							osa.get("siipi", false), pts)
					else:
						_gable(osa, top, nousu, roof_col, col, mat, roof_mat)
			else:
				for osa: Dictionary in Raystaat.katot(_raystaat.era(obb.center), pts, obb, top, Raystaat.VALKO, false, custom):
					runko = osa if not osa.get("siipi", false) and not osa.get("lisa", false) else runko
					_gable(osa, top, rise * float(osa.get("nousu", 1.0)), roof_col, col, mat, roof_mat, kind != "shed")
			if kind == "house" and not station and (hsh / 5) % 4 != 0:
				# Piippu harjan viereen.
				var cq: Vector2 = runko.center + (runko.ax as Vector2) * runko.size.x * 0.2 + (runko.ay as Vector2) * 0.6
				_chimneys.append(Transform3D(Basis(Vector3.UP, -obb.angle), Vector3(cq.x, top + rise - 0.2, cq.y)))
		# Ikkunat kaikille sivuille, ovi tien puolelle, isoissa kerrostaloissa parvekkeet.
		if kind == "shed" and area > 70.0:
			# Iso varasto tai halli: rivi ikkunoita ja nosto-ovi tien puolelle (muuten laaja umpiseinä).
			var pd := _door(obb, base + 0.3)
			var gay: Vector2 = obb.ay
			var gout := gay if gay.dot(pd - (obb.center as Vector2)) > 0.0 else -gay
			var gd := _seinalla(obb, gout, -(obb.size as Vector2).x * 0.18, pd)  # nosto-ovi keskeltä toiselle puolelle
			var gn := gout
			if not Geometry2D.is_point_in_polygon(gd - gout * 0.2, pts):  # pyöreä halli: sivun suuntaista seinää ei ole
				var gp := -INF
				for g_i in pts.size():
					var ga := pts[g_i]
					var gb := pts[(g_i + 1) % pts.size()]
					var no := (gb - ga).normalized().orthogonal()
					if Geometry2D.is_point_in_polygon((ga + gb) / 2.0 + no * 0.2, pts):
						no = -no
					var pist := no.dot(gout) * 10.0 - ((ga + gb) / 2.0).distance_to(gd) * 0.2
					if ga.distance_to(gb) > 3.4 and ((ga + gb) / 2.0).distance_to(pd) > 5.0 and pist > gp:
						gp = pist
						gd = (ga + gb) / 2.0 + no * 0.05
						gn = no
			_windows(pts, base + 0.3, 1, wall_h, false, gd, Vector2(1.1, 0.8), 2.6, pd)
			var gs := minf(1.0, (wall_h - 0.2) / 3.0)
			_garage_doors.append(Transform3D(Basis(Vector3.UP, atan2(gn.x, gn.y)) * Basis.from_scale(Vector3(1.0, gs, 1.0)),
				Vector3(gd.x, base + 0.3, gd.y) + Vector3(gn.x, 0, gn.y) * 0.05))
		if id == SMARKET_ID:
			_smarket(pts, obb, base + 0.3, wall_h)
			name = ""  # kyltit julkisivussa
		elif kind != "shed":
			var shop: bool = id != TYOKKARI_ID and (type in ["retail", "commercial"] or name.contains("market") or name.contains("Market"))
			var door := _hotel_door_q(obb, base + 0.3) if id == HOTEL_ID else (_door(obb, base + 0.3) if not id in [GASTHAUS_ID] + RAITTI_KUVAT else \
				((obb.center as Vector2) + _gasthaus_side(obb) * ((obb.size as Vector2).y / 2.0 + 0.05) if id == GASTHAUS_ID else \
				(_kirppis_door(obb) if id == KIRPPIS_ID else (_raitti_axes(obb)[2] as Vector2))))
			if (kind == "house" or type in ["terrace", "house", "detached", "residential"]) and not id in [HOTEL_ID, GASTHAUS_ID] + RAITTI_KUVAT \
					and not shop and not church and not station:
				var hay: Vector2 = obb.ay
				var hout := hay if hay.dot(door - (obb.center as Vector2)) > 0.0 else -hay
				house_doors.append({"pos": Vector3(door.x, h(door.x, door.y), door.y), "out": Vector3(hout.x, 0, hout.y), "type": type,
					"len": maxf((obb.size as Vector2).x, (obb.size as Vector2).y), "id": id})
			# Oven malli: liikkeessä lasipariovi, ja kun _flat_details tekee ison katoksen, oma lippa jää pois.
			var iso_katos: bool = flat and area > 120.0 and not id in [HOTEL_ID, GASTHAUS_ID] + RAITTI_KUVAT and not church and not station and type != "roof"
			if not _doors.is_empty() and Vector2(_doors[-1].origin.x, _doors[-1].origin.z).distance_to(door) < 0.1:
				if shop and not id in RAITTI_KUVAT:
					_shop_doors.append(_doors.pop_back())
				elif iso_katos:
					_doors_katos.append(_doors.pop_back())
			if id == KIRPPIS_ID:  # alakerran julkisivu näyteikkunoineen _kirppis_front:issa
				_windows(pts, base + 0.3, 2, wall_h, false, door, Vector2(1.25, 1.2), 1.4, Vector2(INF, INF), _road_side(obb))
			elif id in [TEKSTIILI_ID, KALEVA_ID]:  # julkisivu (Kalevassa molemmat kerrokset) omalla funktiollaan
				_windows(pts, base + 0.3, 2, wall_h, false, door, Vector2(1.25, 1.2), 1.4, Vector2(INF, INF), _raitti_axes(obb)[0],
					2 if id == KALEVA_ID else 1)
			else:
				_windows(pts, base + 0.3, maxi(levels, 1) if id != HOTEL_ID else 2, wall_h, shop, door,
					Vector2(1.25, 1.2) if not flat else Vector2(1.5, 1.3))
			if type == "apartments":
				_balcony_rows(pts, base + 0.3, levels, obb)
			if iso_katos:
				_flat_details(pts, base + 0.3, top, obb, door, hsh)
		_bld_polys.append(pts)
		if area > 0.96 * obb.size.x * obb.size.y:  # suorakaide: yksi laatikko (muuten laatikko ulottuisi pohjan yli)
			var cs := B.box_shape(Vector3(obb.size.x, wall_h + 2.0, obb.size.y), Vector3.ZERO)
			cs.transform = Transform3D(Basis(Vector3.UP, -obb.angle), Vector3(obb.center.x, base + wall_h / 2.0, obb.center.y))
			body.add_child(cs)
		else:
			# Seinä kerrallaan: siipien väliset pihat jäävät vapaiksi.
			for k in pts.size():
				var a := pts[k]
				var b2 := pts[(k + 1) % pts.size()]
				var cs := B.box_shape(Vector3(a.distance_to(b2) + 0.4, wall_h + 2.0, 0.6), Vector3.ZERO)
				cs.transform = Transform3D(Basis(Vector3.UP, -atan2(b2.y - a.y, b2.x - a.x)),
					Vector3((a.x + b2.x) / 2.0, base + wall_h / 2.0, (a.y + b2.y) / 2.0))
				body.add_child(cs)
		if church:
			_church_tower(obb, base, body)
		if id == GASTHAUS_ID:
			_tori_talo_front(obb, base, top)
		if id == KIRPPIS_ID:
			_kirppis_front(obb, base, top)
		elif id == TEKSTIILI_ID:
			_tekstiili_front(obb, base)
		elif id == KALEVA_ID:
			_kaleva_front(obb, base, top)
		if id == HOTEL_ID:
			# Hotellin ovi pysäköinnin puoleisessa päädyssä (+ax) kuten ravintolan: vastaanotto ja huone 12, jossa Dingo
			# riehuu (main.gd "hotelli"). Kyltit _hotel_signs.
			var hd := _hotel_door_q(obb, base + 0.3, false)
			var hout := (hd - (obb.center as Vector2)).normalized()
			hotel_door = Vector3(hd.x, h(hd.x, hd.y), hd.y) + Vector3(hout.x, 0, hout.y) * 2.5
			_hotel_signs(obb, base, top, hd, hout)
			doors.append({"id": "hotelli", "pos": hotel_door, "out": Vector3(hout.x, 0, hout.y), "r": 4.0, "walk": true,
				"hint": "Hotelli Siitarin vastaanottoon"})
		if id == TYOKKARI_ID:
			name = "TYÖVOIMATOIMISTO"
			var td := _door(obb, base + 0.3)
			_doors.pop_back()  # vain paikka: ovi on jo tehty yllä
			var tay: Vector2 = obb.ay
			var tout := tay if tay.dot(td - (obb.center as Vector2)) > 0.0 else -tay  # seinän normaali ulos
			tyokkari_door = Vector3(td.x, h(td.x, td.y), td.y)
			_build_tyokkari_queue(td, tout, base + 0.2, obb)
			doors.append({"id": "tyokkari", "pos": tyokkari_door + Vector3(tout.x, 0, tout.y) * 2.5,
				"out": Vector3(tout.x, 0, tout.y), "r": 6.0, "walk": true, "hint": "jonoon",
				"text": "Työvoimatoimiston jono: juttele"})
		elif name == "" and type in ["retail", "commercial"] and kind != "shed":
			var lap := B.sign_plate(self, LAMA_SIGNS[hsh % LAMA_SIGNS.size()], Color(0.97, 0.96, 0.92), Color(0.75, 0.08, 0.06),
				0.3, 40, Color(0.97, 0.96, 0.92), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
			lap.position.y = base + 1.6
			_face_road(lap, obb)
			_seinakyltit.append([lap, pts, top, true])  # seinälle tai ikkunan pystypuitteen eteen (puite peitti kirjaimen)
		if name.contains("K-Market"):
			# K-Market Tervaportti: ovi kadun puolella, pankkiautomaatti oven viereen (_build_atm), mopolla E kauppaan.
			name = "K-MARKET TERVAPORTTI"
			var kto := Vector2(bd.door_to[0], bd.door_to[1]) if bd.has("door_to") else Vector2.INF
			var kd := _door(obb, base + 0.3, kto)
			var kovi: Transform3D = _doors.pop_back()
			if _shop_doors.is_empty() or _shop_doors[-1].origin.distance_to(kovi.origin) > 0.1:
				_shop_doors.append(kovi)
			var out := (kd - (obb.center as Vector2)).normalized()
			kmarket_door = Vector3(kd.x, h(kd.x, kd.y), kd.y) + Vector3(out.x, 0, out.y) * 2.5
			kmarket_out = Vector3(out.x, 0, out.y)
			kmarket_along = Vector3((obb.ax as Vector2).x, 0, (obb.ax as Vector2).y)
			kmarket_center = Vector3((obb.center as Vector2).x, 0, (obb.center as Vector2).y)
			kmarket_half = (obb.size as Vector2) / 2.0
			var ay: Vector2 = obb.ay
			var face: Vector2 = ay if ay.dot(kd - (obb.center as Vector2)) >= 0.0 else -ay
			kmarket_face = Vector3(face.x, 0, face.y)
			doors.append({"id": "kmarket", "pos": kmarket_door, "out": kmarket_out, "hint": "K-Market Tervaporttiin (myös Alko)"})
		if name != "" and not church:
			var fg := Color(0.98, 0.95, 0.85)
			var bg := Color(0.12, 0.2, 0.35)
			if station:
				name = "VAALA"
				bg = Color(0.95, 0.95, 0.95)
				fg = Color(0.1, 0.1, 0.1)
			var big_sign := kind == "big" or station or name == "K-MARKET TERVAPORTTI"
			var plate: Node3D
			if name == "K-MARKET TERVAPORTTI":
				plate = Kyltit.kk_market(self, 0.85, "TERVAPORTTI")
			elif station:  # aseman nimikilpi: valkoinen emali, mustat kirjaimet
				plate = B.sign_plate(self, name, bg, fg, 0.5, 60, fg, "funkis", {"laji": Kyltit.EMALI, "lev": 1.9})
			else:
				plate = B.sign_plate(self, name, bg, fg, 0.5 if big_sign else 0.35, 60 if big_sign else 44, Color(0.1, 0.12, 0.2), "virallinen")
			plate.position.y = minf(top - 0.9, base + (4.3 if id == TYOKKARI_ID else 3.4))  # työkkäri: ovikatoksen yläpuolelle
			_face_road(plate, obb, Vector2(bd.door_to[0], bd.door_to[1]) if bd.has("door_to") else Vector2.INF)
			_seinakyltit.append([plate, pts, top])
	if yksi:
		Kiertotie.build(self, path_grid, body)
		for hd in house_doors:  # luku 6 (#169): Kiertotie 3:n sivuasunto (vaala_kiertotie.gd IDS: -101578 = numero 3)
			if int(hd.get("id", 0)) == -101578:
				doors.append({"id": "kamppa_kiertotie", "pos": (hd.pos as Vector3) + (hd.out as Vector3) * 1.6, "out": hd.out,
					"hint": "kämppään (Kiertotie 3)", "text": "Mene kämppään (Kiertotie 3)"})
	_fill_commit()
	_raystaat.valmis(self)
	_sovita_kyltit()
	_ovien_portaat()
	_hotel_yard()
	for pair in [[_walls, "res://shaders/facade.gdshader"], [_roofs, "res://shaders/roof.gdshader"]]:
		var st: SurfaceTool = pair[0]
		var mi := MeshInstance3D.new()
		if st == _roofs:
			mi.mesh = Kierto.katto(st)
		else:
			st.generate_normals()
			mi.mesh = st.commit()
		mi.material_override = B.shader_mat(pair[1])
		add_child(mi)
	_multimesh_mat(Ikkunat.perus(Color(0.93, 0.93, 0.9)), _win_frames, B.talo_mat())  # karmi, puitteet, vesipelti ja lasi yhtenä
	_multimesh_mat(Liikkeet.ikkunakarmi(), _shop_frames, B.talo_mat())
	_multimesh_mat(B.boxm(Vector3(2.7, 2.2, 0.05)), _shop_glass, Liikkeet.lasi())
	_multimesh(_garage_door_mesh(), _garage_doors)
	_multimesh_mat(Liikkeet.ovi(), _doors, B.talo_mat())
	_multimesh_mat(Liikkeet.ovi(false), _doors_katos, B.talo_mat())
	_multimesh_mat(Liikkeet.kaupan_ovi(), _shop_doors, B.talo_mat())
	_multimesh(_chimney_mesh(), _chimneys)
	_multimesh(_balcony_mesh(), _balconies)


# --- Maiseman täytetalot: K1–K5 (scripts/rakennukset.gd), valinta scripts/taytto.gd ----------------------------
## Katjan rivitalo (main.gd _kolmio_vaala_setup valitsee pisimmän asuinrakennuksen 80–350 m asemalta; mainissa ovi
## (1055.8, -956.2) ennen täytettä): oma mallinsa, jotta tarinan talo ("Katjan rivitalo", endings.gd) ei vaihdu.
const KATJA_ID := -101209
const FILL_CHUNK := 150.0  # lohkoerien koko (m)
const FILL_NEAR := 200.0  # lähiyksityiskohtien (rimat, kannattajat, puitteiden välipuut) näkyvyys
const FILL_SIDE_HW := 2.5  # sivutien puolileveys (tie.json ei kerro)
var fill_log: Array = []  # Taytto.entry + id jokaisesta täytetalosta (testit: jakaumat, päällekkäisyydet)
var _fill_batches := {}  # Vector2i lohko -> [runko, pienet]
var _fill_others: Array = []  # [id, pohja, rajaus]: kaikki pohjat ja hyväksytyt katokset ja aidat (törmäystesti)


## Täytetäänkö pohja K1–K5:llä: nimettömät, paitsi hotelli, Gasthaus, työkkäri, Katja, kirkko, asema, katokset
## (type roof), lama-lapulliset liiketilat (#58, oletus: ne pysyvät) sekä Taytto.keep_old (koulu, kirjasto, lv >= 4,
## L- tai U-muotoinen iso pohja: r = pohjan ala / suunnatun laatikon ala).
func _fill_ok(bd: Dictionary, id: int, pts: PackedVector2Array) -> bool:
	if str(bd.name) != "" or id in [HOTEL_ID, GASTHAUS_ID, TYOKKARI_ID, KATJA_ID, SIITARI_ID, KIRPPIS_ID, TEKSTIILI_ID, KALEVA_ID, station_id]:
		return false
	if bd.type in ["church", "train_station", "roof"]:
		return false
	var ob := _obb(pts)
	var box: float = ob.size.x * ob.size.y
	var keep_b := {"l": maxf(ob.size.x, ob.size.y), "d": minf(ob.size.x, ob.size.y), "t": bd.type, "lv": bd.levels,
		"r": absf(_poly_area(pts)) / maxf(box, 0.01)}
	if Taytto.keep_old(keep_b):
		return false
	return not (bd.type in ["retail", "commercial"] and bd.kind != "shed")


## Yksi pohja täytetaloiksi: kehys pohjan suunnatusta laatikosta (X = pitkä sivu, -Z = julkisivu tielle tai rantamökissä
## veteen), tyyppi ja mitat Taytto.planista, osat lohkoeriin. Katos ja aita vain, jos ne eivät osu tiehen, veteen,
## kiskoon tai toiseen pohjaan.
func _fill_house(bd: Dictionary, id: int, pts: PackedVector2Array, grid: Dictionary, body: StaticBody3D) -> void:
	var obb := _obb(pts)
	var c: Vector2 = obb.center
	var ay: Vector2 = obb.ay
	var sz: Vector2 = obb.size
	if sz.y > sz.x:
		ay = obb.ax
		sz = Vector2(sz.y, sz.x)
	var area := absf(_poly_area(pts))
	var t: String = bd.type
	if t == "cabin":
		pass  # mökki (kind shed): classify rivi 3 (K3, rannalla K3_ranta, >= 60 m² K1), ei latoa
	elif bd.kind == "shed":
		t = "farm_auxiliary" if area >= 45.0 else "shed"  # iso vaja tai halli ladoksi (K4/K8), pieni aitaksi (K3)
	elif not (t in Taytto.RESIDENTIAL_T or t in Taytto.INDUSTRY_T or t in Taytto.BARN_T or t in Taytto.COMMERCE_T):
		t = "yes"  # muu tuntematon tyyppi asuinpohjana (koulut ym. jäävät keep_old:lle jo _fill_ok:ssa)
	var rd := _fill_road(c, grid)
	var to_road: Vector2 = rd[0]
	var gap := -1.0
	var side := ay
	if to_road != Vector2.ZERO:
		side = ay if ay.dot(to_road) >= 0.0 else -ay
		gap = maxf(float(rd[1]) - sz.y / 2.0, 0.0)
	var wdir := _fill_water(c)
	var ranta := wdir != Vector2.ZERO and area < 80.0
	if ranta:
		side = ay if ay.dot(wdir) >= 0.0 else -ay  # rantamökin ovi rantaan
	var pelto := false
	for k in 12:
		var dv := Vector2.from_angle(TAU * k / 12.0)
		for rr: float in [sz.x / 2.0 + 4.0, sz.x / 2.0 + 12.0]:
			if code_at(c.x + dv.x * rr, c.y + dv.y * rr) == FIELD:
				pelto = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	# Kerrokset laserin räystäästä (tools/vaala_katot.py: ez N2000, 2,8 m kerros), muuten OSM:n building:levels.
	var lv: int = bd.levels
	if bd.has("ez"):
		var g := INF
		for q in pts:
			g = minf(g, h(q.x, q.y))
		lv = clampi(roundi((float(bd.ez) - g - 0.6) / 2.8), 1, 6)
	var plan := Taytto.plan("vaala", {"l": sz.x, "d": sz.y, "t": t, "lv": lv, "r": area / maxf(sz.x * sz.y, 0.01)}, {"pelto": pelto, "ranta": ranta, "gap": gap}, rng)
	for o: Dictionary in plan:
		# Kattomuoto laserista (tasakatto vain tyypeillä, joilla se on mahdollinen: K2, K6–K8) ja väri ortokuvasta.
		if bd.has("lroof") and bd.lroof in ["flat", "gable", "hip"]:
			o.flat = bd.lroof == "flat"
		if bd.has("rc"):
			o.roof = Color(float(bd.rc[0]), float(bd.rc[1]), float(bd.rc[2]))
	var yaw := atan2(-side.x, -side.y)  # Basis(UP, yaw) vie paikallisen -Z:n julkisivun suuntaan side
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, 0, c.y))
	var grown := Geometry2D.offset_polygon(pts, 0.6)
	var key := Vector2i(floori(c.x / FILL_CHUNK), floori(c.y / FILL_CHUNK))
	if not _fill_batches.has(key):
		_fill_batches[key] = [B.Batch.new(), B.Batch.new()]
	var bt: Array = _fill_batches[key]
	for o: Dictionary in plan:
		var xt := xf * Taytto.local_xf(o)
		var runko := _fill_rect(xt, o.l, o.d)
		var span := _fill_span(runko)
		if o.tyyppi == "K8" and span.y - span.x > FILL_DROP_MAX:
			# Iso halli rinteessä: lyhennetään, ettei sokkeli veny yli FILL_DROP_MAX:n.
			for k3 in 14:
				o.l = maxf(12.0, o.l * 0.85)
				o.d = maxf(5.0, o.d * 0.92)
				o.n = maxi(2, roundi(o.l / 6.0))
				runko = _fill_rect(xt, o.l, o.d)
				span = _fill_span(runko)
				if span.y - span.x <= FILL_DROP_MAX or (o.l <= 12.0 and o.d <= 5.0):
					break
		var lo: float = span.x
		var hi: float = span.y
		if o.tyyppi == "K8" and hi - lo > FILL_DROP_MAX:
			hi = lo + FILL_DROP_MAX  # ylärinteen puoli uppoaa maahan
		# Runko pohjan sisään (L-muotoinen pohja: laatikko voi ulottua loven yli); muuten vapaaksi tarkistettu paikka.
		var inside := grown.size() == 1 and Geometry2D.clip_polygons(runko, grown[0]).is_empty()
		if not inside and not _fill_free(runko, id, grid):
			continue
		xt.origin.y = hi  # y = 0 pohjan korkein maanpinta, sokkeli alimpaan kulmaan
		o.drop = hi - lo + 0.2
		# Katos ja aita pohjan ulkopuolella: koekoonti hukkaeriin, ja jos ne osuvat johonkin, ne jätetään pois.
		if o.carport != 0 or o.gate_gap > 0.0:
			var dry: Dictionary = Rakennukset.build(o.tyyppi, o, B.Batch.new(), B.Batch.new(), xt)
			for k2: String in ["katos", "aita"]:
				if dry.foot.has(k2) and not _fill_free(_xf_poly(xt, dry.foot[k2]), id, grid):
					o.carport = 0 if k2 == "katos" else o.carport
					o.gate_gap = 0.0 if k2 == "aita" else o.gate_gap
		var res: Dictionary = Rakennukset.build(o.tyyppi, o, bt[0], bt[1], xt)
		for k2: String in res.foot:
			var wp := _xf_poly(xt, res.foot[k2])
			_bld_polys.append(wp)
			if k2 != "runko":
				_fill_others.append([id, wp, _bbox(wp)])
		for sh: Array in res.shapes:
			var koko: Vector3 = sh[0]
			var kohta: Vector3 = sh[1]
			if kohta.y - koko.y / 2.0 < 0.05:  # rinteessä törmäys ulottuu sokkelin alareunaan, ei vain lattian korkeudelle
				koko.y += o.drop
				kohta.y -= o.drop / 2.0
			var cs := B.box_shape(koko)
			cs.transform = xt * Transform3D(Basis(), kohta)
			body.add_child(cs)
		var out := xt.basis * Vector3.FORWARD
		if o.tyyppi in ["K1", "K2", "K5"]:
			var dp: Vector3 = xt * (res.door as Vector3) - out  # main.gd lisää out * 1,0 (oven edusta)
			house_doors.append({"pos": Vector3(dp.x, h(dp.x, dp.z), dp.z), "out": out, "type": bd.type, "len": o.l, "id": id})
		elif o.tyyppi in ["K6", "K7"]:
			# Yksi alkio kutakin asuntoa/porrasta kohden; len = moduulin leveys, ettei 36 m:n rivi syrjäytä Katjan taloa
			# (main.gd valitsee pisimmän len:n). K8:lle ei ovia.
			for dr: Vector3 in res.doors:
				var dq: Vector3 = xt * dr - out
				house_doors.append({"pos": Vector3(dq.x, h(dq.x, dq.z), dq.z), "out": out, "type": bd.type, "len": float(res.mitat.moduuli), "id": id})
		var hc := xt.origin
		var e := Taytto.entry(o.tyyppi, Vector2(hc.x, hc.z), yaw + o.rot, o.l, o.d, o.wall, runko, o.get("v", ""))
		e.id = id
		fill_log.append(e)


const FILL_DROP_MAX := 1.5  # ison hallin (K8) rinteen korkeusero rungon alla enintään (m)


static func _fill_rect(xt: Transform3D, l: float, d: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var w := xt * Vector3(q.x * l / 2.0, 0, q.y * d / 2.0)
		r.append(Vector2(w.x, w.z))
	return r


## Maaston alin (x) ja ylin (y) korkeus rungon alla: nurkat, sivujen keskikohdat ja yli 200 m²:n rungolle 8 m:n ruudukko.
func _fill_span(foot: PackedVector2Array) -> Vector2:
	var lo := INF
	var hi := -INF
	var pts: Array[Vector2] = []
	for i in foot.size():
		pts.append(foot[i])
		pts.append((foot[i] + foot[(i + 1) % foot.size()]) / 2.0)
	var area := 0.0
	for i in foot.size():
		area += foot[i].cross(foot[(i + 1) % foot.size()])
	if absf(area) / 2.0 > 200.0:
		var r := _bbox(foot)
		for gx in range(int(ceilf(r.size.x / 8.0)) + 1):
			for gz in range(int(ceilf(r.size.y / 8.0)) + 1):
				var p2 := r.position + Vector2(gx, gz) * 8.0
				if Geometry2D.is_point_in_polygon(p2, foot):
					pts.append(p2)
	for q in pts:
		var y := h(q.x, q.y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return Vector2(lo, hi)


static func _xf_poly(xt: Transform3D, poly: PackedVector2Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for q in poly:
		var w := xt * Vector3(q.x, 0, q.y)
		r.append(Vector2(w.x, w.z))
	return r


static func _bbox(poly: PackedVector2Array) -> Rect2:
	var bb := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		bb = bb.expand(q)
	return bb


## Lähin tie (päätie tai sivutie/polku): [suunta pohjan keskeltä tielle (yksikkö) tai ZERO, matka tien reunaan].
func _fill_road(c: Vector2, grid: Dictionary) -> Array:
	var best := INF
	var at := Vector2.INF
	var ni: Array = nearest(Vector3(c.x, 0, c.y))
	if ni[0] >= 0:
		var rp := road_pos(ni[0])
		best = float(ni[1]) - float(road[ni[0]][4])
		at = Vector2(rp.x, rp.z)
	var gi := Vector2i(floori(c.x / 20.0), floori(c.y / 20.0))
	for j in range(gi.y - 2, gi.y + 3):
		for i in range(gi.x - 2, gi.x + 3):
			for sg in grid.get(Vector2i(i, j), []):
				var q := Geometry2D.get_closest_point_to_segment(c, sg[0], sg[1])
				var dd := q.distance_to(c) - FILL_SIDE_HW
				if dd < best:
					best = dd
					at = q
	if at == Vector2.INF or at.distance_to(c) < 0.01:
		return [Vector2.ZERO, -1.0]
	return [(at - c).normalized(), best]


## Veden suunta pohjan keskeltä (enintään 40 m), ZERO = ei rantaa.
func _fill_water(c: Vector2) -> Vector2:
	for rr: float in [8.0, 16.0, 24.0, 32.0, 40.0]:
		for k in 16:
			var dv := Vector2.from_angle(TAU * k / 16.0)
			if code_at(c.x + dv.x * rr, c.y + dv.y * rr) == WATER:
				return dv
	return Vector2.ZERO


## Onko pohja vapaa: ei vettä, tietä, piennarta tai kiskoa, ei päätien eikä sivutien päällä eikä toisen pohjan sisällä.
func _fill_free(poly: PackedVector2Array, own: int, grid: Dictionary) -> bool:
	var c := Vector2.ZERO
	for q in poly:
		c += q / poly.size()
	for q in Array(poly) + [c]:
		if code_at(q.x, q.y) in [WATER, ROAD, RAIL, SHOULDER]:
			return false
		var ni: Array = nearest(Vector3(q.x, 0, q.y))
		if ni[0] >= 0 and float(ni[1]) < float(road[ni[0]][4]) + 1.0:
			return false
	if _on_side_road(poly, grid) or _crossed_by_road(poly, grid) or _near_rail(c, 8.0):
		return false
	var bb := _bbox(poly)
	for o: Array in _fill_others:
		if o[0] != own and (o[2] as Rect2).intersects(bb) and not Geometry2D.intersect_polygons(poly, o[1]).is_empty():
			return false
	return true


func _fill_commit() -> void:
	for key in _fill_batches:
		var pair: Array = _fill_batches[key]
		for k in 2:
			var bt: B.Batch = pair[k]
			if bt.is_empty():
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = bt.commit()
			mi.material_override = B.talo_mat()
			if k == 1:
				mi.visibility_range_end = FILL_NEAR
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
	_fill_batches.clear()
	if B.diag():  # vain testiajoissa
		var cnt := {}
		for e: Dictionary in fill_log:
			cnt[e.t] = cnt.get(e.t, 0) + 1
		print("VAALA täyte %d taloa %s" % [fill_log.size(), cnt])


func _multimesh_mat(mesh: Mesh, xfs: Array[Transform3D], m: Material) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = m
	add_child(mmi)


func _parts_mesh(parts: Array) -> ArrayMesh:
	return B.osat_verkko(parts)


## Hallin nosto-ovi: valkoinen karmi, vaakalamellit ja tumma alalista.
func _garage_door_mesh() -> ArrayMesh:
	var parts := [[B.boxm(Vector3(3.4, 3.0, 0.08)), Vector3(0, 1.5, 0), Color(0.9, 0.9, 0.88)]]
	for k in 6:
		parts.append([B.boxm(Vector3(3.0, 0.42, 0.1)), Vector3(0, 0.27 + k * 0.45, 0.02), Color(0.62, 0.64, 0.66).lightened(0.04 * (k % 2))])
	parts.append([B.boxm(Vector3(3.0, 0.06, 0.12)), Vector3(0, 0.05, 0.03), Color(0.15, 0.15, 0.15)])
	return _parts_mesh(parts)


func _chimney_mesh() -> ArrayMesh:
	return _parts_mesh([
		[B.boxm(Vector3(0.6, 1.6, 0.6)), Vector3(0, 0.8, 0), Color(0.55, 0.25, 0.18, B.PINTA_TIILI)],
		[B.boxm(Vector3(0.75, 0.1, 0.75)), Vector3(0, 1.62, 0), Color(0.3, 0.3, 0.32)],
		[B.boxm(Vector3(0.5, 0.18, 0.5)), Vector3(0, 1.8, 0), Color(0.15, 0.15, 0.16)],
	])


func _balcony_mesh() -> ArrayMesh:
	return _parts_mesh([
		[B.boxm(Vector3(2.8, 0.16, 1.3)), Vector3(0, 0, 0.65), Color(0.7, 0.7, 0.68, B.PINTA_BETONI)],
		[B.boxm(Vector3(2.8, 1.0, 0.06)), Vector3(0, 0.55, 1.28), Color(0.85, 0.85, 0.82)],
		[B.boxm(Vector3(0.06, 1.0, 1.3)), Vector3(-1.37, 0.55, 0.65), Color(0.85, 0.85, 0.82)],
		[B.boxm(Vector3(0.06, 1.0, 1.3)), Vector3(1.37, 0.55, 0.65), Color(0.85, 0.85, 0.82)],
	])


## Ovi pitkälle sivulle tien puolelle. Palauttaa oven paikan (ikkunat väistävät sitä).
## toward: pisteen suunta, jonne ovi katsoo (tie.json door_to), kun pääreitti ei ole lähellä (nearest hakee vain 60 m:ä).
func _door(obb: Dictionary, y0: float, toward := Vector2.INF) -> Vector2:
	var ni: Array = nearest(Vector3(obb.center.x, 0, obb.center.y))
	var ay: Vector2 = obb.ay
	var side := ay
	if toward != Vector2.INF:
		if ay.dot(toward - (obb.center as Vector2)) < 0.0:
			side = -ay
	elif ni[0] >= 0:
		var rp := road_pos(ni[0])
		if ay.dot(Vector2(rp.x, rp.z) - (obb.center as Vector2)) < 0.0:
			side = -ay
	var ax: Vector2 = obb.ax
	var q := _seinalla(obb, side, (obb.size as Vector2).x * 0.18)
	var y := h(q.x, q.y) + 0.1
	_doors.append(Transform3D(Basis(Vector3.UP, atan2(side.x, side.y)), Vector3(q.x, maxf(y, y0 - 0.1), q.y)))
	return q


# --- Vaalan tori: Zabuki ja Gasthaus ------------------------------------------------------------------------
const PORRAS_KATOS := 1.65  # katoksen alla olevan ovitasanteen syvyys (_flat_details, _ovien_portaat)


## Työvoimatoimiston jono oven edestä ulospäin: kuusi ihmistä tuulitakeissa ja verkkareissa odottaa, osa tupakalla.
func _build_tyokkari_queue(door: Vector2, out: Vector2, lattia: float, obb: Dictionary) -> void:
	var side := Vector2(-out.y, out.x)
	var looks := [
		{"shirt": Color(0.3, 0.35, 0.3), "pants": Color(0.2, 0.22, 0.3), "hair": "Hair_Buzzed", "hair_color": Color(0.4, 0.35, 0.3),
			"height": 1.78, "belly": 0.3, "shoe": "kavelykenka"},
		{"model": "female", "shirt": Color(0.6, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.2), "hair": "Hair_Long",
			"hair_color": Color(0.35, 0.25, 0.15), "height": 1.64, "shoe": "kavelykenka"},
		{"shirt": Color(0.15, 0.2, 0.45), "pants": Color(0.25, 0.25, 0.28), "hair": "Hair_SimpleParted",
			"hair_color": Color(0.15, 0.12, 0.1), "height": 1.82, "tracksuit": {"a": Color(0.15, 0.2, 0.55), "b": Color(0.9, 0.9, 0.9)}, "shoe": "lenkkari"},
		{"shirt": Color(0.5, 0.45, 0.35), "pants": Color(0.3, 0.28, 0.22), "hair": "Hair_Buzzed", "beard": true, "iakas": true, "hair_color": Color(0.55, 0.5, 0.45),
			"height": 1.72, "belly": 0.5, "shoe": "kavelykenka"},
		{"model": "female", "shirt": Color(0.75, 0.7, 0.55), "pants": Color(0.2, 0.25, 0.4), "hair": "Hair_Buns",
			"iakas": true, "hair_color": Color(0.6, 0.58, 0.55), "height": 1.6, "belly": 0.2, "shoe": "kavelykenka"},
		{"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.3, 0.35, 0.5), "hair": "Hair_Buzzed", "hair_color": Color(0.8, 0.7, 0.45),
			"height": 1.76, "bulk": -0.5, "shoe": "lenkkari"},
	]
	var anims := ["Idle", "Idle_Talking", "Idle", "Idle", "Idle_Talking", "Idle"]
	# Rinteessä ensimmäinen seisoo oven tasanteella ja muut portaiden (_ovien_portaat) alapäästä alkaen.
	var ovi := Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(door.x, maxf(h(door.x, door.y) + 0.1, lattia), door.y))
	var askelmia := Liikkeet.porrasmaara(self, ovi, PORRAS_KATOS)
	for i in looks.size():
		var etaisyys := 1.6 + i * 0.95
		if askelmia > 0:
			etaisyys = 1.15 if i == 0 else PORRAS_KATOS + askelmia * Liikkeet.ETENEMA + 0.5 + (i - 1) * 0.95
		var q := door + out * etaisyys + side * (0.25 if i % 2 == 0 else -0.2)
		var ch := Looks.make(self, looks[i])
		ch.position = Vector3(q.x, ovi.origin.y - 0.02 if askelmia > 0 and i == 0 else h(q.x, q.y), q.y)
		ch.rotation.y = B.yaw_to(Vector3(-out.x, 0, -out.y)) + (0.6 if anims[i] == "Idle_Talking" else 0.0)  # kohti ovea, juttelijat sivuttain
		ch.play(anims[i], 0.0)
		if i == 2:
			Looks.add_cap(ch)
	# Ilmoitustaulu oven vieressä: tyhjä paikkalista.
	var board := B.sign_plate(self, "AVOIMET TYÖPAIKAT\n–", Color(0.95, 0.95, 0.9), Color(0.1, 0.1, 0.12), 0.35, 36,
		Color(0.4, 0.3, 0.2))
	var bp := door + side * 2.2 - out * 0.05  # seinän pinta (ovi on 5 cm sen edessä, _door)
	board.position = Vector3(bp.x, maxf(h(bp.x, bp.y) + 0.1, lattia) + 1.45, bp.y)  # oven tasosta: terassi oven edessä peitti alareunan
	board.rotation.y = atan2(out.x, out.y)
	# Umpiseinälle ikkunoiden väliin, ei lasin päälle; tarvittaessa pienempänä.
	var e: Array[Rect2] = []
	Kyltit.esteet(board, _win_frames, Rect2(-0.6, -0.72, 1.2, 1.38), e)
	Kyltit.esteet(board, _doors, Rect2(-0.9, -0.3, 1.8, 3.05), e)
	Kyltit.esteet(board, _doors_katos, Rect2(-0.9, -0.3, 1.8, 3.05), e)
	var bx := Vector2(board.basis.x.x, board.basis.x.z)
	var bu := (bp - (obb.center as Vector2)).dot(bx)
	var puoli: float = obb.size.x / 2.0 - 0.15
	for k: float in [1.0, 0.85, 0.7, 0.55]:
		Kyltit.skaalaa(board, k)
		if Kyltit.vaista(board, e, Rect2(-puoli - bu, -0.65, puoli * 2.0, 1.4), Vector2(6.0, 0.4)):
			break
	board.position += Vector3(out.x, 0, out.y) * Kyltit.seinasta(board)


## Gasthaus (huone yöksi kympillä, main.gd "gasthaus") on matkustajakodin takasiivessä kunnantalon vieressä
## (vaala_raitti.gd _gasthaus; käyttäjän tieto 90-luvusta). Nykyinen Gasthaus Vaala Oy (2020-) on Vaalantie 13:ssa, jossa
## 2009 oli Antiikki Kirppis (KIRPPIS_ID). Zabuki (baaritiski luukulla, olutta ja hampurilaisia, main.gd "zabuki") on matkakeskuksessa. Tori ("Vaalan tori") on niiden takana, ja sinne vie asfalttitie Zabukin vierestä
## (tools/vaala_keskusta.py; paikat ja julkisivut tie.json:n "keskusta"-osassa). Tori kivetään ja sille tulee kojuja.
## Torin laidan talo (OSM 534430535): tie.json:n leivottu piha ja julkisivun suunta (tools/vaala_yksi.py VL_GASTHAUS, ennen
## Gasthausin paikka). Ei enää Gasthaus; ulkoasu katukuvan 2009 mukaan (_tori_talo).
const GASTHAUS_ID := 534430535
## Vaalantie 13 (OSM 508285446) Googlen katukuvan (heinäkuu 2009) mukaan: Antiikki Kirppis, valkoinen pystyprofiilipelti,
## kaksi kerrosta, matala ruskea aumakatto leveine räystäineen, alakerrassa neljä näyteikkunaa raidallisine markiiseineen ja
## keltainen puuovi, yläkerrassa neljä puukarmista ikkunaa, kukkaampelit seinällä ja asfalttipiha edessä. Myöhemmin (2020-)
## talossa Gasthaus Vaala ja Majatalo Varis.
const KIRPPIS_ID := 508285446
## Vaalantie 18 (OSM 508285465) katukuvan heinäkuu 2009 mukaan: Vaalan Tekstiili. Kaksi kerrosta, matala tumma aumakatto
## syvin räystäin valkoisten tolppien varassa, yläkerta tummanpunaista puuta, koko julkisivun levyinen parveke vaalean
## pystyprofiilipellin takana kukkalaatikoineen ja kylttinä "VAALAN TEKSTIILI", alakerrassa sisäänvedetyt näyteikkunat
## (mallinuket) ruskeiden pilarien välissä ja punainen alalista. Laserin tasakatto on väärin (kuva ennen laseria).
const TEKSTIILI_ID := 508285465
## Vaalantie 20 (OSM 508285469) katukuvan heinäkuu 2009 mukaan: pitkä kaksikerroksinen liiketalo, matala tumma
## aumakatto, katolla KALEVA-kyltti, kaksi täyskorkeaa tiiliosaa, muualla valkoinen: yläkerrassa sisäänvedetyt parvekkeet
## valkoisin kaitein, alakerrassa liikkeiden näyteikkunat ja lasiovet, kyltit (Stora Enso, metsänhoitoyhdistys, Tapiola,
## parturi-kampaamo) ja edessä asfalttiparkki.
const KALEVA_ID := 508285469
const RAITTI_KUVAT := [KIRPPIS_ID, TEKSTIILI_ID, KALEVA_ID]  # julkisivu omalla funktiollaan
## S-marketin julkisivu on pohjan pisin sivu Vaalantien (parkkipaikan) puolella.
func _smarket(pts: PackedVector2Array, obb: Dictionary, base: float, hh: float) -> void:
	var c: Vector2 = obb.center
	var ni: Array = nearest(Vector3(c.x, 0, c.y))
	var rp := road_pos(ni[0]) if ni[0] >= 0 else Vector3(c.x, 0, c.y + 10.0)
	var kohti := (Vector2(rp.x, rp.z) - c).normalized()
	var paras := 0.0
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for i in pts.size():
		var p := pts[i]
		var q := pts[(i + 1) % pts.size()]
		var n := (q - p).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((p + q) / 2.0 + n * 0.3, pts):
			n = -n
		if n.dot(kohti) > 0.5 and p.distance_to(q) > paras:
			paras = p.distance_to(q)
			a = p
			b = q
			if Vector2(-(q - p).y, (q - p).x).dot(n) < 0.0:  # vasemmalta oikealle ulkoa katsottuna
				a = q
				b = p
	Liikkeet.smarket(self, a, b, base, hh)


## Lama (#58): työvoimatoimisto Siitarin lounaispuolella (OSM:n nimetön liikerakennus) jonoineen, ja muiden nimettömien
## liikerakennusten ikkunoissa lopettaneiden liikkeiden laput (main.gd: ovi "tyokkari").
const TYOKKARI_ID := 1555230428
const SMARKET_ID := 225699565  # Kolehmaisentie 1: julkisivu kuvan mukaan (vaala_liikkeet.gd smarket)
const LAMA_SIGNS := ["LIIKE LOPETTAA\nKAIKKI -50 %", "LOPPUUNMYYNTI", "TILA VUOKRATTAVANA\npuh. 981-23 112", "SULJETTU\nKonkurssipesä"]
var tyokkari_door := Vector3.ZERO
var hotel_door := Vector3.ZERO  # Hotelli Siitarin oven edusta


## Hotelli Siitari omana rakennuksenaan suoraan ravintolan takana (OSM:n hotellisiipi on kauempana): sama suunta
## kuin ravintolalla, 5 m väli takaseinään, pituus 0,75 ravintolan pituudesta ja syvyys 10,5 m. grow kasvattaa
## pohjaa (hotellin alle jäävät OSM-talot jätetään pois).
func _hotel_pts(grow := 0.0) -> PackedVector2Array:
	var so := _siitari_obb()
	if so.is_empty():
		return PackedVector2Array()
	var front: Vector2 = so.front
	var ax: Vector2 = so.ax
	var depth := 10.5
	var c: Vector2 = (so.center as Vector2) - front * ((so.size as Vector2).y / 2.0 + 5.0 + depth / 2.0)
	var hx: float = (so.size as Vector2).x * 0.75 / 2.0 + grow
	var hy := depth / 2.0 + grow
	return PackedVector2Array([c - ax * hx - front * hy, c + ax * hx - front * hy, c + ax * hx + front * hy, c - ax * hx + front * hy])


## Ravintolan pohja (_build_siitari): keskipiste, koko, akselit ja front = tien puoleinen pitkä sivu.
var _siitari_obb_cache := {}


func _siitari_obb() -> Dictionary:
	if _siitari_obb_cache.is_empty():
		for bd in data.buildings:
			if bd.id == SIITARI_ID:
				var sp := PackedVector2Array()
				for q in bd.pts:
					sp.append(Vector2(q[0], q[1]))
				var obb := _obb(sp)
				var rp := road_pos(nearest(Vector3(obb.center.x, 0, obb.center.y))[0])
				var ay: Vector2 = obb.ay
				obb.front = ay if ay.dot(Vector2(rp.x, rp.z) - (obb.center as Vector2)) > 0.0 else -ay
				_siitari_obb_cache = obb
	return _siitari_obb_cache


## Hotellin ovi samaan päätyyn (+ax) kuin ravintolan ovi: sisällä (siitari_interior.gd) vastaanotto ja ulko-ovi ovat
## samassa päädyssä kuin baarin ulko-ovi, ja ulkoa tiehen päin katsoen +ax on oikea.
func _hotel_door_q(obb: Dictionary, y0: float, mesh := true) -> Vector2:
	var ax: Vector2 = obb.ax
	var sd := ax.dot(_siitari_obb().ax)
	if absf(sd) < 0.7:  # oikea kartta: hotelli on poikittain ravintolaan nähden, ovi ravintolan ja asfalttipihan päätyyn
		sd = ax.dot((_siitari_obb().center as Vector2) - (obb.center as Vector2))
	var side := ax if sd > 0.0 else -ax
	var q: Vector2 = (obb.center as Vector2) + side * ((obb.size as Vector2).x / 2.0 + 0.05)
	if mesh:
		var y := h(q.x, q.y) + 0.1
		_doors.append(Transform3D(Basis(Vector3.UP, atan2(side.x, side.y)), Vector3(q.x, maxf(y, y0 - 0.1), q.y)))
	return q


## HOTELLI SIITARI valomainoksena katon harjalle (näkyy tielle ravintolan katon yli) ja vastaanoton kyltti oven
## yläpuolelle.
func _hotel_signs(obb: Dictionary, base: float, top: float, door: Vector2, out: Vector2) -> void:
	# Mainos harjan suuntaisena ravintolan puolelle (oikeassa kartassa hotelli on eri kulmassa kuin ravintola).
	var to_bar: Vector2 = obb.ay
	if to_bar.dot((_siitari_obb().center as Vector2) - (obb.center as Vector2)) < 0.0:
		to_bar = -to_bar
	# Valomainos harjalla tolppien päällä (harja _gable: nousu 0,32 x syvyys, enintään 3,2 m).
	var ridge := top + clampf((obb.size as Vector2).y * 0.32, 0.8, 3.2)
	var big := Kyltit.valolaatikko(self, "HOTELLI SIITARI", Color(0.55, 0.05, 0.06), Color(1.0, 0.92, 0.6), {"font": 150, "fontti": "funkis", "kaksi": true,
		"kork": 1.4, "syv": 0.24, "kehys": Color(0.3, 0.02, 0.03)})
	var bq: Vector2 = (obb.center as Vector2) + to_bar * 0.3
	big.position = Vector3(bq.x, ridge + 1.3, bq.y)
	big.rotation.y = atan2(to_bar.x, to_bar.y)
	var ax: Vector2 = obb.ax
	var ala := ridge + 1.3 - float(big.get_meta("height")) / 2.0
	for k: float in [-0.38, 0.0, 0.38]:  # mainoksen alla: ennen tolpat olivat mainoksen päiden ulkopuolella ja mainos leijui
		var pq: Vector2 = bq + ax * k * float(big.get_meta("width"))
		B.mesh(self, B.cyl(0.08, 0.08, ala - ridge + 0.61, 8), Vector3(pq.x, (ala + ridge - 0.6) / 2.0, pq.y), Color(0.2, 0.2, 0.22))
	var small := B.sign_plate(self, "HOTELLI SIITARI\nVASTAANOTTO", Color(0.12, 0.1, 0.08), Color(0.98, 0.95, 0.85), 0.35, 48,
		Color(0.55, 0.05, 0.06), "funkis", {"laji": Kyltit.EMALI, "otsikko": true})
	# Lipan etureunan päällä: seinällä lippa (2,55 m, 1,1 m ulos) peitti ylärivin. Pienennetty, ettei yläkerran ikkuna jää taakse.
	Kyltit.skaalaa(small, 0.78)
	small.position = Vector3(door.x, maxf(h(door.x, door.y) + 0.1, base + 0.2) + 2.6 + float(small.get_meta("height")) * small.scale.y / 2.0, door.y) + Vector3(out.x, 0, out.y) * 1.05
	small.rotation.y = atan2(out.x, out.y)


## Hotellin piha: puut pois pohjan ympäriltä ja polulta, ja asfalttipolku lähimmän parkkipihan reunalta hotellin ovelle
## (kutsutaan rakennusten jälkeen, kun hotel_door ja parkkipaikat tunnetaan).
var hotel_polku := PackedVector2Array()  # parkkipihan reuna, oven edusta, ovi


func _hotel_yard() -> void:
	if hotel_door == Vector3.ZERO:
		return
	var pohja := PackedVector2Array()
	for bd in data.buildings:
		if bd.id == HOTEL_ID:
			for q in bd.pts:
				pohja.append(Vector2(q[0], q[1]))
	var ovi := _hotel_door_q(_obb(pohja), 0.0, false)
	var b := Vector2(hotel_door.x, hotel_door.z)
	var a := Vector2.INF
	for pk in data.parkings:
		for k in pk.size():
			var q := Geometry2D.get_closest_point_to_segment(b, Vector2(pk[k][0], pk[k][1]),
				Vector2(pk[(k + 1) % pk.size()][0], pk[(k + 1) % pk.size()][1]))
			if q.distance_to(b) < a.distance_to(b):
				a = q
	if a == Vector2.INF:
		return
	hotel_polku = PackedVector2Array([a + (a - b).normalized() * 0.4, b, ovi])  # vähän pihan asfaltin alle
	if not _tree_clear.is_empty():
		var keep := _drive
		_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
		_drive_poly(pohja, 4.0)
		_drive_seg(a, b, 4.0)
		_tree_clear = _drive
		_drive = keep
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ribbon(st, hotel_polku, 1.1, LIFT_PATH)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _surf_mat("asphalt")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


var _tori := PackedVector2Array()
var _tori_c := Vector2.ZERO
var _zabuki := Vector3.INF  # Zabukin keskipiste maan tasossa; INF = toria ei ole datassa
var pentti_spot := Vector3.INF  # Pentin pakettiauto Zabukin parkissa (#299); INF = ei paikkaa
var pentti_yaw := 0.0
var _zabuki_face := Vector2.ZERO  # julkisivu (tiski) torille päin


func _tori_prep() -> void:
	for r in data.side_roads:
		if r.name == "Vaalan tori":
			for q in r.pts:
				_tori.append(Vector2(q[0], q[1]))
	if _tori.size() < 3:
		return
	if _tori[0].distance_to(_tori[_tori.size() - 1]) < 0.01:
		_tori.remove_at(_tori.size() - 1)
	for q in _tori:
		_tori_c += q
	_tori_c /= _tori.size()
	var mk = data.get("keskusta", {}).get("matkakeskus")
	if mk != null:
		# Zabuki on matkakeskuksen sisällä: tiskiluukku rakennuksen +u-päädyssä (_build_zabuki), luukun kohta seinässä.
		var mf := Vector2(mk.face[0], mk.face[1]).normalized()
		var wall := Vector2(mk.c[0], mk.c[1]) + Vector2(-mf.y, mf.x) * (float(mk.len) / 2.0)
		_zabuki = Vector3(wall.x, h(wall.x, wall.y), wall.y)
		_zabuki_face = Vector2(-mf.y, mf.x)
		return
	var kz = data.get("keskusta", {}).get("zabuki")
	if kz != null:
		_zabuki = Vector3(kz.c[0], h(kz.c[0], kz.c[1]), kz.c[1])
		_zabuki_face = Vector2(kz.face[0], kz.face[1]).normalized()
		return
	var at := Vector2.INF
	for bd in data.buildings:
		if bd.kind != "shed":
			continue
		var c := Vector2.ZERO
		for q in bd.pts:
			c += Vector2(q[0], q[1])
		c /= bd.pts.size()
		if c.distance_to(_tori_c) < 30.0 and c.distance_to(_tori_c) < at.distance_to(_tori_c):
			at = c
	if at == Vector2.INF:
		at = _tori_c + Vector2(0, -12.0)  # ei kioskia: torin pohjoislaidalle
	_zabuki = Vector3(at.x, h(at.x, at.y), at.y)
	_zabuki_face = (_tori_c - at).normalized()


## Rautatieasema radan varressa Siitarin kaakkoispuolella, liikenneympyrästä oikealle Ratatietä ja aseman ajotietä
## (vaala_keskusta.py place_station; oikea asema jää piirtämättä): keltainen puinen asemarakennus valkoisine
## nurkkalautoineen ja ikkunanpuitteineen, punainen harjakatto, laiturin puolella katos, VAALA-kyltti, betonilaituri
## valkoisella reunaviivalla, penkit ja valaisimet sekä asemaraiteen puskimet. Ovi päädyssä (E: laiturille, junat Kajaaniin).
## Lisäksi Vaalantien liikenneympyrä: asfalttirengas ja reunakivetty nurmisaareke.
var station_door := Vector3.ZERO
var bus_stop := Vector3.ZERO  # matkakeskuksen linja-autopysäkki (maan taso), _build_matkakeskus
var bus_stop_out := Vector3.FORWARD  # pysäkiltä torille päin
var station_plat := Vector3.ZERO  # laiturin keskikohta (aikataulun juna pysähtyy tähän)
var station_t := 0.0  # laiturin kohta junan reitillä (train.nearest_t)
var station_back := Vector3.ZERO  # odotussalin laiturin puoleisen oven edusta
var station_ulos := Vector3.ZERO  # tähän tullaan ovesta laiturille
var station_board := Vector3.ZERO  # laiturilla junaan nousun kohta
var cache_pos := Vector3.INF  # narkkarin rahakätkö radan varressa (odotussalin juopot kertovat paikan)
var veturitalli_banner: Node3D = null
var veturitalli_door := Vector3.ZERO
var station_id: int = -1  # keskusta.asema.id: tämän rakennuksen paikalle asema (yleinen piirto ohittaa)


func _build_roundabout(rb: Dictionary) -> void:
	var rc := Vector2(rb.c[0], rb.c[1])
	var rr: float = rb.r
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	var isle := SurfaceTool.new()
	isle.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kerb := SurfaceTool.new()
	kerb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var inner := rr - 6.5
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p := func(r: float, a: float, lift: float) -> Vector3:
			var q := rc + Vector2.from_angle(a) * r
			return Vector3(q.x, h(q.x, q.y) + lift, q.y)
		_quad(ring, p.call(inner, a0, 0.06), p.call(rr, a0, 0.06), p.call(rr, a1, 0.06), p.call(inner, a1, 0.06))
		for v in [p.call(0.0, 0.0, 0.25), p.call(inner - 0.2, a0, 0.2), p.call(inner - 0.2, a1, 0.2)]:
			isle.add_vertex(v)
		_quad(kerb, p.call(inner - 0.2, a0, 0.2), p.call(inner, a0, 0.06), p.call(inner, a1, 0.06), p.call(inner - 0.2, a1, 0.2))
	ring.generate_normals()
	var rm := MeshInstance3D.new()
	rm.mesh = ring.commit()
	rm.material_override = _surf_mat("asphalt")
	add_child(rm)
	kerb.generate_normals()
	var km := MeshInstance3D.new()
	km.mesh = kerb.commit()
	var kmat := B.mat(Color(0.7, 0.7, 0.68)).duplicate() as StandardMaterial3D
	kmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	km.material_override = kmat
	add_child(km)
	isle.generate_normals()
	var im := MeshInstance3D.new()
	im.mesh = isle.commit()
	im.material_override = B.mat(Color(0.32, 0.46, 0.2))
	add_child(im)
	# Kiertoliittymämerkit saarekkeen reunalla jokaiseen tulosuuntaan (neljä, kuva ulospäin).
	for k in 4:
		var ulos := Vector2.from_angle(TAU * k / 4.0 + 0.4)
		var mp := rc + ulos * maxf(inner - 1.2, 0.0)
		Merkit.tolpassa(self, Vector3(mp.x, h(mp.x, mp.y) + 0.18, mp.y), Vector3(ulos.x, 0, ulos.y), ["kiertoliittyma"], 1.7)


## Vaalan pysäkin aikataulu samoista ajoista kuin pelin bussit (main.gd BUSSIT): Kajaaniin ja Kajaanin vuoron jatko Ouluun.
func _bussiajat() -> Array:
	var m: GDScript = load("res://scripts/main.gd")
	var oulu: Array = (m.BUSSIT.vaala as Array).map(func(t: float) -> float: return t + m.BUSSI_MIN)
	return [["KAJAANI", m.BUSSIT.kajaani], ["OULU", oulu]]


## Asemarakennuksen keskikohta (paikallinen): saapumiskuvan aseman puoli (matkakohtaus.gd).
func station_keski() -> Vector3:
	return (station_door + station_back) / 2.0


func _build_station() -> void:
	var st = data.get("keskusta", {}).get("asema")
	if st == null:
		return
	# Liikenneympyrä (r = 0: tavallinen risteys, ei piirrettävää).
	var rb: Dictionary = st.roundabout
	if float(rb.r) > 0.0:
		_build_roundabout(rb)
	# Asemarakennus.
	var pts := PackedVector2Array()
	for q in st.pts:
		pts.append(Vector2(q[0], q[1]))
	var obb := _obb(pts)
	var c: Vector2 = obb.center
	var along := Vector2(st.along[0], st.along[1])
	# Laiturin keskipiste suorakaiteesta (_obb) kuten laatta alla: OSM:n laiturissa (1:1-data) kärkipisteet ovat kasautuneet
	# päihin, joten kärkien keskiarvo ei ole laatan keskellä ja sen maanpinta poikkesi laatan pinnasta (Helena 0,24 m ilmassa).
	var pp0 := PackedVector2Array()
	for q in st.platform:
		pp0.append(Vector2(q[0], q[1]))
	var plat_c: Vector2 = _obb(pp0).center
	station_plat = Vector3(plat_c.x, h(plat_c.x, plat_c.y), plat_c.y)
	if train != null:  # juna rakennetaan jo raiteiden kanssa (_build_side_roads)
		station_t = train.nearest_t(station_plat)
		if B.diag():  # vain testiajoissa
			print("VAALA laituri %.0f m radan alusta" % station_t)
	# Laiturin puoli: kohtisuoraan raiteelle (asema.out = raiteelta pois). Ennen laiturin keskipisteen suunta, joka 1:1-datassa
	# (190 m:n OSM-laituri, asema sen itäpäässä) kiersi aseman ja laatan vinoon.
	var back := -Vector2(st.out[0], st.out[1]).normalized() if st.has("out") else (plat_c - c).normalized()
	var L: float = (obb.size as Vector2).x if absf((obb.ax as Vector2).dot(along)) > 0.7 else (obb.size as Vector2).y
	var D: float = (obb.size as Vector2).y if absf((obb.ax as Vector2).dot(along)) > 0.7 else (obb.size as Vector2).x
	var base := INF
	for q in pts:
		base = minf(base, h(q.x, q.y))
	var root := Node3D.new()
	root.position = Vector3(c.x, base, c.y)
	root.basis = Basis.looking_at(Vector3(back.x, 0, back.y), Vector3.UP)  # -Z laiturille, X radan suuntaan
	add_child(root)
	var sdoors: Dictionary = StationBuild.build(root, L, D, 4.0, "Vaala", 0.0, 0.0)
	# Pohja ajoalueen ulkopuolelle (_clear_buildings): rakennussilmukka ohittaa aseman (station_id), joten ilman tätä
	# ajoalue jatkui asemarakennuksen läpi ja mopo juuttui sen seinään (vaala_ajo kohde laituri, 1:1-data). Malli on
	# pohjan ympäröivän suorakaiteen (obb) kokoinen, joten pois otetaan suorakaide.
	var sq := PackedVector2Array()
	for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		sq.append(c + (obb.ax as Vector2) * k.x * ((obb.size as Vector2).x / 2.0 + 0.1) + (obb.ay as Vector2) * k.y * ((obb.size as Vector2).y / 2.0 + 0.1))
	_bld_polys.append(sq)
	var white := Color(0.95, 0.94, 0.9)
	var dp := Vector2(st.door[0], st.door[1])
	var dout := Vector3(st.out[0], 0, st.out[1])
	station_door = Vector3(dp.x, h(dp.x, dp.y), dp.y) + dout * 2.2
	doors.append({"id": "asema", "pos": station_door, "out": dout, "hint": "asemalle (odotussali)"})
	# Luku 6 (#169): aseman yläkerran kämppä (rikos/kamppa.gd "asema"), sisäänkäynti päädyn (+X) palveluovesta
	# (station_build.gd, ovi z = D/4). main.gd piilottaa oven, kun se ei ole pelaajan kämppä (door_hidden).
	var kp: Vector3 = root.transform * Vector3(L / 2.0 + 1.6, 0, D / 4.0)
	doors.append({"id": "kamppa_asema", "pos": Vector3(kp.x, h(kp.x, kp.z), kp.z), "out": root.basis.x.normalized(),
		"hint": "aseman yläkertaan (päätyovi)", "text": "Mene kämppään (aseman yläkerta)"})
	_build_veturitalli()
	station_back = root.transform * (sdoors.plat_door as Vector3)
	station_ulos = root.transform * (sdoors.plat_out as Vector3)
	# Laituri: betonilaatta reunaviivoineen, penkit ja valaisimet.
	var ppts := PackedVector2Array()
	for q in st.platform:
		ppts.append(Vector2(q[0], q[1]))
	var pob := _obb(ppts)
	var pc: Vector2 = pob.center
	var ph := h(pc.x, pc.y)
	var proot := Node3D.new()
	proot.position = Vector3(pc.x, ph, pc.y)
	proot.basis = root.basis
	add_child(proot)
	var PL: float = maxf((pob.size as Vector2).x, (pob.size as Vector2).y)
	var PW: float = minf((pob.size as Vector2).x, (pob.size as Vector2).y)
	B.mesh(proot, B.boxm(Vector3(PL, 0.55, PW)), Vector3(0, 0.0, 0), Color(0.62, 0.61, 0.58))
	B.mesh(proot, B.boxm(Vector3(PL, 0.02, 0.15)), Vector3(0, 0.29, -PW / 2.0 + 0.35), white)
	# Junaan noustaan laiturilta: kohta aseman takaoven kohdalla laiturin keskiviivalla (main.gd päivittää tekstin).
	var pax := proot.basis.x
	var u := clampf(Vector2(station_back.x - pc.x, station_back.z - pc.y).dot(Vector2(pax.x, pax.z)), -PL / 2.0 + 3.0, PL / 2.0 - 3.0)
	var bp := Vector2(pc.x, pc.y) + Vector2(pax.x, pax.z) * u
	station_board = Vector3(bp.x, h(bp.x, bp.y) + 0.3, bp.y)
	doors.append({"id": "laituri", "pos": station_board, "out": -dout, "r": 7.0, "walk": true, "hint": "laiturille", "text": "Laituri: juna Kajaaniin"})
	# Narkkarin rahakätkö ratapölkkypinon alla radan varressa, kuivalla maalla (main.gd piilottaa oven, kunnes paikka
	# on kuultu odotussalissa).
	if train != null:
		cache_pos = StationBuild.pick_cache(train, station_t, func(q: Vector3) -> bool:
			return not wet(q.x, q.z, 1.5) and h(q.x, q.z) > water_level + 1.0 and Vector2(q.x - c.x, q.z - c.y).length() > 25.0 \
				and not _near_rail(Vector2(q.x, q.z), 4.0))
		if st.has("katko"):  # kätkö on tie.json:ssa (Kätkötie vie sinne; vaala_sahanranta.py)
			cache_pos = Vector3(st.katko[0], 0.0, st.katko[1])
		if cache_pos != Vector3.INF:
			cache_pos.y = h(cache_pos.x, cache_pos.z)
			var cd: Vector3 = train.dir_t(train.nearest_t(cache_pos))
			StationBuild.cache_prop(self, cache_pos, atan2(cd.x, cd.z))
			doors.append({"id": "katko", "pos": cache_pos, "out": Vector3.FORWARD, "r": 3.0, "walk": true, "hint": "kätkölle",
				"text": "Kaiva narkkarin rahakätkö ratapölkkyjen alta"})
	_build_makasiini(root, L, Vector2(c.x, c.y))
	var pbody := StaticBody3D.new()
	proot.add_child(pbody)
	pbody.add_child(B.box_shape(Vector3(PL, 0.55, PW), Vector3.ZERO))
	for k in int(PL / 14.0):
		var bx := -PL / 2.0 + 7.0 + k * 14.0
		B.mesh(proot, B.boxm(Vector3(1.8, 0.08, 0.45)), Vector3(bx, 0.72, PW / 2.0 - 0.6), Color(0.45, 0.3, 0.18))
		B.mesh(proot, B.boxm(Vector3(1.8, 0.45, 0.06)), Vector3(bx, 0.98, PW / 2.0 - 0.38), Color(0.45, 0.3, 0.18))
		B.mesh(proot, B.cyl(0.06, 0.06, 4.0, 8), Vector3(bx + 3.5, 2.27, 0.2), Color(0.3, 0.3, 0.32))
		var lamp := B.mesh(proot, B.boxm(Vector3(0.5, 0.15, 0.3)), Vector3(bx + 3.5, 4.25, 0.2), Color(1.0, 0.92, 0.7))
		lamp.material_override = B.unshaded(Color(1.0, 0.92, 0.7))
	# Puskimet asemaraiteen päihin (jos asemalla on oma pistoraide).
	var tr: Array = st.track
	if tr.size() < 2:
		return
	var t0 := Vector2(tr[0][0], tr[0][1])
	var t1 := Vector2(tr[1][0], tr[1][1])
	for e in 2:
		var at := t0 if e == 0 else t1
		var inward := (t1 - t0).normalized() * (1.0 if e == 0 else -1.0)
		var bs := Node3D.new()
		var y := maxf(h(at.x, at.y), water_level + 3.0)
		bs.position = Vector3(at.x, y, at.y) + Vector3(inward.x, 0, inward.y) * 1.0
		bs.basis = Basis.looking_at(Vector3(inward.x, 0, inward.y), Vector3.UP)
		add_child(bs)
		B.mesh(bs, B.boxm(Vector3(2.6, 0.5, 0.4)), Vector3(0, 1.0, 0), Color(0.8, 0.1, 0.08))
		for sx: float in [-0.75, 0.75]:
			B.mesh(bs, B.boxm(Vector3(0.18, 1.1, 0.18)), Vector3(sx, 0.55, 0), Color(0.25, 0.25, 0.25))
			B.mesh(bs, B.cyl(0.18, 0.18, 0.3, 12), Vector3(sx, 1.0, -0.3), Color(0.3, 0.3, 0.3), Vector3(90, 0, 0))
		for k in 4:
			B.mesh(bs, B.boxm(Vector3(0.3, 0.5, 0.42)), Vector3(-1.05 + k * 0.7, 1.0, 0.01), Color(0.95, 0.95, 0.95) if k % 2 == 0 else Color(0.8, 0.1, 0.08))


var makasiini_door := Vector3.ZERO  # rasvanappimakasiinin takaoven edusta (main.gd: ovi "makasiini")
var makasiini_root: Node3D
const Retkipoyta := preload("res://scripts/retkipoyta.gd")
const KLAFFI_NOJA := 0.19  # taitetun pöydän kallistus seinää vasten (rad)
var klaffi_prop: Node3D  # taitettava klaffipöytä Zabukin luukun vieressä (piiloon, kun poimittu)
var apteekki_back: Node3D  # apteekin takaovi (main.gd _taka_hatch liikuttaa luukkua)


## Rasvanappimakasiini (makasiini.gd) aseman viereen: aseman kehyksessä (X radan suuntaan, -Z
## laiturille) radan suuntaan aseman päätyjen ohi, ensimmäiseen kuivaan ja tasaiseen kohtaan, jossa ei ole
## rakennuksia, teitä, raiteita eikä rahakätköä. Pihan puut raivataan ja pohja jää ajoalueen ulkopuolelle.
func _build_makasiini(station: Node3D, station_l: float, c: Vector2) -> void:
	var fp := Makasiini.FOOTPRINT
	var best := Transform3D()
	var best_base := INF
	if _memo.has(alue + "/makasiini"):
		best = _memo[alue + "/makasiini"][0]
		best_base = _memo[alue + "/makasiini"][1]
	for gap in ([] if best_base != INF else [6.0, 10.0, 15.0, 22.0, 30.0, 40.0]):
		for side in [-1.0, 1.0]:
			for dz in [0.0, 3.0, 6.0, -3.0]:
				var x: float = side * (station_l / 2.0 + gap + Makasiini.L / 2.0 + 1.0)
				var xf := Transform3D(station.basis, Vector3(c.x, 0, c.y) + station.basis * Vector3(x, 0, dz))
				var lo := INF
				var hi := -INF
				var ok := true
				for i in 9:
					for j in 6:
						var q := xf * Vector3(fp.position.x + fp.size.x * i / 8.0, 0, fp.position.y + fp.size.y * j / 5.0)
						var p := Vector2(q.x, q.z)
						var near_road: Array = nearest(q)
						if wet(q.x, q.z, 1.5) or _near_rail(p, 4.5) or _in_building(p, 2.0) or _near_side_road(p, 3.0) \
								or (near_road[0] >= 0 and near_road[1] < float(road[near_road[0]][4]) + 3.0) \
								or (cache_pos != Vector3.INF and p.distance_to(Vector2(cache_pos.x, cache_pos.z)) < 6.0):
							ok = false
							break
						var y := h(q.x, q.z)
						lo = minf(lo, y)
						hi = maxf(hi, y)
					if not ok:
						break
				if ok and hi - lo < 1.0:
					best = xf
					best_base = lo
					break
			if best_base != INF:
				break
		if best_base != INF:
			break
	if best_base == INF:
		push_warning("Vaalan makasiinille ei löytynyt paikkaa aseman vierestä")
		return
	_memo[alue + "/makasiini"] = [best, best_base]
	var root := Node3D.new()
	root.transform = Transform3D(best.basis, Vector3(best.origin.x, best_base + 0.05, best.origin.z))
	add_child(root)
	Makasiini.build(root)
	makasiini_root = root
	makasiini_door = root.transform * Makasiini.DOOR
	makasiini_door.y = h(makasiini_door.x, makasiini_door.z)
	doors.append({"id": "makasiini", "pos": makasiini_door, "out": -root.basis.x, "r": 2.2, "walk": true,
		"hint": "makasiinin takaovelle", "text": "Koputa takaoveen (punainen lamppu palaa)"})
	# Pohja ajoalueen ulkopuolelle (_clear_buildings) ja puut pois ympäriltä (raivaus tehty jo _plan_northissa).
	var poly := PackedVector2Array()
	for k in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var q := root.transform * Vector3(-Makasiini.L / 2.0 - 0.1 + k.x * (Makasiini.L + 0.2), 0, -Makasiini.D / 2.0 - 0.1 + k.y * (Makasiini.D + 0.2))
		poly.append(Vector2(q.x, q.z))
	_bld_polys.append(poly)
	if not _tree_clear.is_empty():
		var yard := PackedVector2Array()
		for k in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var q := root.transform * Vector3(fp.position.x + k.x * fp.size.x, 0, fp.position.y + k.y * fp.size.y)
			yard.append(Vector2(q.x, q.z))
		var keep := _drive
		_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
		_drive_poly(yard, 4.0)
		_tree_clear = _drive
		_drive = keep


## Vaalan poliisiasema Oulujoen sillan keskustan puoleisessa päässä, Vaalasta lähtiessä tien oikealla puolella:
## 70-luvun yksikerroksinen tiilitalo tasakatolla, nauhaikkunat, lasiovi katoksineen ja sininen POLIISI-kyltti,
## nimikyltti, lipputanko ja poliisiauto pihassa. Kohta haetaan vähintään POLIISI_FROM_BRIDGE metrin päästä sillan
## päästä keskustaan päin (heti sillan päässä oikealla lähtee tie narkkitaloille) ensimmäisestä vapaasta paikasta
## (ei OSM-taloa, sivutietä, rataa eikä vettä). Vastapäätä penkillä makaa Janttu (janttu.gd).
const POLIISI_SIZE := Vector2(16.0, 9.0)  # pituus tien suuntaan, syvyys
const POLIISI_YARD := 7.0  # piha tien reunasta julkisivuun
const POLIISI_FROM_BRIDGE := 100.0  # vähintään näin pitkä matka (m) sillan päästä tietä pitkin
var poliisi_front := Vector3.INF  # pääoven edusta
## Roivaisen paikat (main.gd _poliisi_*): pihalla auton vieressä ja tutkan kanssa tien reunassa; out = kohti tietä.
var poliisi_yard := Vector3.INF
var poliisi_roadside := Vector3.INF
var poliisi_out := Vector3.ZERO
var janttu: Node3D


func _build_poliisi() -> void:
	if data.bridges.size() < 2:
		return
	var i_end := int(data.bridges[1][1])
	var hl := POLIISI_SIZE.x / 2.0
	var hd := POLIISI_SIZE.y / 2.0
	var along := 0.0
	for i in range(i_end + 1, road.size() - 2):
		along += Vector2(road[i][0] - road[i - 1][0], road[i][2] - road[i - 1][2]).length()
		if along < POLIISI_FROM_BRIDGE:
			continue
		if along > POLIISI_FROM_BRIDGE + 250.0:
			break
		var p := road_pos(i)
		var n := road_dir(i).cross(Vector3.UP)
		var side := Vector2(-n.x, -n.z)  # Vaalasta pois ajettaessa (näytteet laskevat) oikea puoli
		var ax := Vector2(road_dir(i).x, road_dir(i).z)
		var hw: float = road[i][4]
		var c := Vector2(p.x, p.z) + side * (hw + POLIISI_YARD + hd)
		var ok := true
		# 1:1-Vaalassa kadut ovat tiheässä (Rantatie sillan päässä): tontti tarkistetaan 3 m:n ruudukolla.
		var us: Array = [-hl - 1.0, 0.0, hl + 1.0]
		var vs: Array = [-hd - POLIISI_YARD + 1.5, 0.0, hd + 1.0]
		if yksi:
			us = range(int(-hl - 1.0), int(hl + 2.0), 3)
			vs = range(int(-hd - POLIISI_YARD), int(hd + 2.0), 3)
		for u in us:
			for v in vs:
				var q: Vector2 = c + ax * u + side * v
				if _in_building(q, 1.5) or _near_side_road(q, 4.0) or _near_rail(q, 6.0) or wet(q.x, q.y):
					ok = false
		if not ok:
			continue
		var jp := _janttu_spot(Vector2(p.x, p.z), -side, ax, hw)
		_poliisi_building(c, -side, ax)
		janttu = Janttu.new()
		janttu.position = Vector3(jp.x, h(jp.x, jp.y), jp.y)
		janttu.rotation.y = B.yaw_to(Vector3(side.x, 0, side.y))  # penkin etupuoli tielle ja asemalle päin
		add_child(janttu)
		if B.diag():  # vain testiajoissa
			print("VAALA poliisiasema näytteen %d kohdalla (%.0f m sillalta)" % [i, along])
		return
	push_warning("Vaalan poliisiasemalle ei löytynyt paikkaa sillan päästä")


## Jantun penkki tien toisella puolella nurmella tien vieressä aseman kohdalla (ei talon, sivutien eikä parkkipaikan päällä).
func _janttu_spot(r: Vector2, out: Vector2, ax: Vector2, hw: float) -> Vector2:
	for du in [0.0, 3.0, -3.0, 6.0, -6.0, 9.0, -9.0, 12.0, -12.0]:
		for dv in [3.2, 4.5, 6.0]:
			var q: Vector2 = r + out * (hw + dv) + ax * du
			if not _on_parking(q) and not _in_building(q, 1.5) and not _near_side_road(q, 2.5) and not wet(q.x, q.y):
				return q
	return r + out * (hw + 3.2)


func _on_parking(p: Vector2) -> bool:
	for poly in data.parkings:
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(Vector2(q[0], q[1]))
		if Geometry2D.is_point_in_polygon(p, pts):
			return true
	return false


## Rakennus: c = pohjan keskipiste, f = julkisivun suunta (tielle), ax = pituussuunta.
func _poliisi_building(c: Vector2, f: Vector2, ax: Vector2) -> void:
	var hl := POLIISI_SIZE.x / 2.0
	var hd := POLIISI_SIZE.y / 2.0
	# Lattia julkisivun maanpinnan tasolle (tien puoli); rinteen alapuolelle sokkeli jatkuu syvälle.
	var base := INF
	for u in [-hl, 0.0, hl]:
		var q: Vector2 = c + ax * u + f * (hd + 1.0)
		base = minf(base, h(q.x, q.y))
	base -= 0.15
	var yaw := atan2(f.x, f.y)
	var deg := rad_to_deg(yaw)
	ax = Vector2(-f.y, f.x)  # sama kätisyys kuin laatikoiden yaw-kierrossa
	var at := func(u: float, v: float, y: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, base + y, q.y)
	var box := func(size: Vector3, u: float, v: float, y: float, col: Color) -> MeshInstance3D:
		return B.mesh(self, B.boxm(size), at.call(u, v, y), col, Vector3(0, deg, 0))
	var brick := Color(0.6, 0.3, 0.22, B.PINTA_TIILI)
	var white := Color(0.92, 0.92, 0.89)
	var blue := Color(0.05, 0.2, 0.58)
	var conc := Color(0.6, 0.6, 0.58, B.PINTA_BETONI)
	# Sokkeli, tiiliseinät, valkoinen räystäsnauha ja tumma katon reuna.
	box.call(Vector3(POLIISI_SIZE.x + 0.2, 4.8, POLIISI_SIZE.y + 0.2), 0.0, 0.0, -1.6, conc)
	box.call(Vector3(POLIISI_SIZE.x, 3.3, POLIISI_SIZE.y), 0.0, 0.0, 0.8 + 1.65, brick)
	box.call(Vector3(POLIISI_SIZE.x + 0.3, 0.6, POLIISI_SIZE.y + 0.3), 0.0, 0.0, 4.35, white)
	box.call(Vector3(POLIISI_SIZE.x + 0.4, 0.12, POLIISI_SIZE.y + 0.4), 0.0, 0.0, 4.7, Color(0.15, 0.15, 0.16))
	# Nauhaikkunat oven molemmin puolin: tumma lasi, valkoiset karmit ja välipuitteet, ikkunapellit.
	for su in [-1.0, 1.0]:
		var wu: float = su * 4.9
		box.call(Vector3(5.6, 1.15, 0.06), wu, hd + 0.03, 2.2, Ikkunat.julkilasi(5.6, 0.4 + 0.1 * su))
		box.call(Vector3(5.8, 0.08, 0.1), wu, hd + 0.05, 2.8, white)
		box.call(Vector3(5.8, 0.1, 0.22), wu, hd + 0.1, 1.6, white)
		for m in 5:
			box.call(Vector3(0.07, 1.15, 0.08), wu - 2.8 + m * 1.4, hd + 0.05, 2.2, white)
		for m in 4:  # sälekaihtimet puoliksi alhaalla
			box.call(Vector3(5.5, 0.03, 0.02), wu, hd + 0.065, 2.7 - m * 0.09, Color(0.85, 0.85, 0.82))
	# Sivuseinien ikkunat.
	for sv in [-1.0, 1.0]:
		for wv in [-2.0, 2.0]:
			Ikkunat.laita(self, at.call(sv * hl, wv, 2.2), Vector3(ax.x, 0, ax.y) * sv, 2.4, 1.15, white, 2, 1, 0.0, true)
	# Sisäänkäynti: lasiovi karmeineen, betoniporras ja katos kahdella tolpalla.
	box.call(Vector3(2.0, 2.4, 0.06), 0.0, hd + 0.03, 0.8 + 1.2, Ikkunat.julkilasi(2.0))
	box.call(Vector3(2.2, 0.1, 0.1), 0.0, hd + 0.06, 3.25, white)
	for du in [-1.05, 0.0, 1.05]:
		box.call(Vector3(0.08, 2.4, 0.1), du, hd + 0.06, 2.0, white)
	box.call(Vector3(0.04, 0.4, 0.06), 0.35, hd + 0.12, 2.0, Color(0.75, 0.76, 0.8))  # vetokahva
	box.call(Vector3(3.2, 0.3, 1.4), 0.0, hd + 0.7, 0.65, conc)
	box.call(Vector3(4.2, 0.28, 2.6), 0.0, hd + 1.3, 3.45, white)
	box.call(Vector3(4.25, 0.06, 2.65), 0.0, hd + 1.3, 3.62, Color(0.15, 0.15, 0.16))
	for pu in [-1.9, 1.9]:
		box.call(Vector3(0.14, 3.3, 0.14), pu, hd + 2.45, 1.95, Color(0.3, 0.3, 0.32))
	# Kyltit: POLIISI katoksen otsassa, nimikyltti ikkunanauhan yllä, aukioloajat oven vieressä.
	var pol := Kyltit.valolaatikko(self, "POLIISI", blue, Color.WHITE, {"font": 62, "fontti": "lihava", "syv": 0.12})
	pol.position = at.call(0.0, hd + 2.6, 3.62 + float(pol.get_meta("height")) / 2.0 + 0.03)
	pol.rotation.y = yaw
	var nimi := B.sign_plate(self, "VAALAN POLIISIASEMA", white, blue, 0.32, 52, blue, "virallinen", {"laji": Kyltit.EMALI})
	nimi.position = at.call(-4.9, hd + 0.02, 3.45)
	nimi.rotation.y = yaw
	var raivaa := PackedVector2Array()  # kuusi peitti nimen, ja toinen kasvoi portaalla oven edessä
	for q: Array in [[-7.2, 0.0], [2.4, 0.0], [2.4, 6.0], [-7.2, 6.0]]:
		var v: Vector3 = at.call(q[0], hd + q[1], 0.0)
		raivaa.append(Vector2(v.x, v.z))
	clear_trees_poly(raivaa)
	var auki := B.sign_plate(self, "Lupapalvelut\nma–pe 9–15", white, Color(0.1, 0.1, 0.12), 0.14, 22, blue)
	Kyltit.skaalaa(auki, 0.78)
	auki.position = at.call(1.59, hd + 0.015, 2.3)  # ikkunan karmin ja oven väliin
	auki.rotation.y = yaw
	# Lipputanko ja Suomen lippu (valkoinen kangas, sininen risti).
	var fp: Vector3 = at.call(hl - 1.0, hd + POLIISI_YARD - 1.5, 0.0)
	fp.y = h(fp.x, fp.z)
	B.mesh(self, B.cyl(0.05, 0.07, 9.0, 8), fp + Vector3(0, 4.5, 0), white)
	B.mesh(self, B.sphere(0.1, 8), fp + Vector3(0, 9.05, 0), Color(0.85, 0.7, 0.3))
	var flag := Node3D.new()
	add_child(flag)
	flag.position = fp + Vector3(0, 8.3, 0)
	flag.rotation.y = yaw + PI / 2.0
	B.mesh(flag, B.boxm(Vector3(0.02, 1.1, 1.8)), Vector3(0, 0, -0.95), Color(0.97, 0.97, 0.97))
	B.mesh(flag, B.boxm(Vector3(0.03, 0.3, 1.8)), Vector3(0, 0, -0.95), Color(0.0, 0.21, 0.5))
	B.mesh(flag, B.boxm(Vector3(0.03, 1.1, 0.3)), Vector3(0, 0, -0.65), Color(0.0, 0.21, 0.5))
	# Poliisiauto pihassa nokka asemalle: poliisi-Saab (vehicles.gd saab, police).
	var car := Node3D.new()
	add_child(car)
	var cp: Vector3 = at.call(-5.5, hd + 4.2, 0.0)
	cp.y = h(cp.x, cp.z)
	car.position = cp
	car.rotation.y = yaw
	Vehicles.saab(car, Color.WHITE, "PSS-112", true, true)
	# Törmäys ja pohja ajoalueesta pois.
	var body := StaticBody3D.new()
	add_child(body)
	var cs := B.box_shape(Vector3(POLIISI_SIZE.x, 5.0, POLIISI_SIZE.y), Vector3.ZERO)
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), at.call(0.0, 0.0, 2.5))
	body.add_child(cs)
	var ccs := B.box_shape(Vector3(1.9, 1.5, 4.4), Vector3.ZERO)
	ccs.transform = Transform3D(Basis(Vector3.UP, yaw), cp + Vector3(0, 0.75, 0))
	body.add_child(ccs)
	var poly := PackedVector2Array()
	for cu in [[-hl, -hd], [hl, -hd], [hl, hd], [-hl, hd]]:
		poly.append(c + ax * cu[0] + f * cu[1])
	_bld_polys.append(poly)
	poliisi_front = at.call(0.0, hd + 2.0, 0.0)
	poliisi_front.y = h(poliisi_front.x, poliisi_front.z)
	poliisi_yard = at.call(-3.4, hd + 4.6, 0.0)
	poliisi_yard.y = h(poliisi_yard.x, poliisi_yard.z)
	poliisi_roadside = at.call(2.5, hd + POLIISI_YARD - 1.2, 0.0)
	poliisi_roadside.y = h(poliisi_roadside.x, poliisi_roadside.z)
	poliisi_out = Vector3(f.x, 0, f.y)

func _in_building(p: Vector2, margin: float) -> bool:
	for poly in _bld_polys:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		for k in poly.size():
			if Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()]).distance_to(p) < margin:
				return true
	return false


func _near_side_road(p: Vector2, d: float) -> bool:
	for r in data.side_roads:
		if r.kind == "rail":
			continue
		for k in r.pts.size() - 1:
			var a := Vector2(r.pts[k][0], r.pts[k][1])
			var b := Vector2(r.pts[k + 1][0], r.pts[k + 1][1])
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < d:
				return true
	return false


## Onko kohta lähempänä kuin d mitä tahansa raidetta (asemalla rinnakkaisia raiteita ja pistoraide).
func _near_rail(p: Vector2, d: float) -> bool:
	for r in data.side_roads:
		if r.kind != "rail":
			continue
		for k in r.pts.size() - 1:
			var a := Vector2(r.pts[k][0], r.pts[k][1])
			var b := Vector2(r.pts[k + 1][0], r.pts[k + 1][1])
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < d:
				return true
	return false


## Vaala–Jaalanka-rallin ilmoittautuminen (ralli_piste.gd), vain Vaalan kartalla.
func _build_ralli() -> void:
	if alue == "vaala":
		load("res://scripts/ralli_piste.gd").rakenna(self)


func _build_tori() -> void:
	if _zabuki == Vector3.INF:
		return
	# Kiveys: harmaa noppakivi kävelyalueen muodossa.
	var tris := Geometry2D.triangulate_polygon(_tori)
	if tris.is_empty():
		push_warning("Vaalan torin monikulmio ei kolmioidu")
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_poly_surface(st, _tori, LIFT_ASPHALT + 0.015)  # parkkien ja tien yläpuolelle
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _surf_mat("asphalt")  # torin kenttä on asfalttia (Vaalan matkakeskuksen piha)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_build_bus_stop()
	_build_stalls()
	_build_zabuki()
	_build_zabuki_lot()
	_build_matkakeskus()


## Linja-autopysäkki Vaalantien varressa torin kohdalla (90-luvulla Kajaanin ja Oulun väliset vuorot pysähtyivät
## keskustassa torin laidalla; matkakeskus on vasta 2019): lähin päätien kohta torin keskeltä, pysäkki tien torin
## puoleisella reunalla. Sininen PYSÄKKI-kyltti tolpassa ja 90-luvun katos (teräsrunko, lasiseinät, penkki) selkä torille.
## E pysäkillä (doors "bussi") -> main.gd _bussi_pysakki. Matkakeskusdatan kanssa pysäkki on matkakeskuksen katoksella.
func _build_bus_stop() -> void:
	if data.get("keskusta", {}).get("matkakeskus") != null:
		return
	var tc := Vector3(_tori_c.x, 0, _tori_c.y)
	var ni := nearest(tc)
	var rp := Vector2.INF
	var rd := Vector2.ZERO
	var hw := 4.0
	if ni[0] >= 0:
		var i: int = ni[0]
		rp = Vector2(road[i][0], road[i][2])
		var d3 := road_dir(i)
		rd = Vector2(d3.x, d3.z)
		hw = float(road[i][4])
	else:
		for r in data.side_roads:
			if r.name != "Vaalantie":
				continue
			for k in r.pts.size() - 1:
				var a := Vector2(r.pts[k][0], r.pts[k][1])
				var b := Vector2(r.pts[k + 1][0], r.pts[k + 1][1])
				var q := Geometry2D.get_closest_point_to_segment(_tori_c, a, b)
				if rp == Vector2.INF or q.distance_to(_tori_c) < rp.distance_to(_tori_c):
					rp = q
					rd = (b - a).normalized()
	if rp == Vector2.INF:
		return
	var side := rd.orthogonal()
	if side.dot(_tori_c - rp) < 0.0:
		side = -side
	var sp := rp + side * (hw + 1.6)
	bus_stop = Vector3(sp.x, h(sp.x, sp.y), sp.y)
	bus_stop_out = Vector3(-side.x, 0, -side.y)
	var pole := rp + side * (hw + 0.7) + rd * 3.0
	var py := h(pole.x, pole.y)
	Merkit.pysakki(self, Vector3(pole.x, py, pole.y), Vector3(rd.x, 0, rd.y), "Kajaani · Oulu")
	Merkit.aikataulu(self, Vector3(pole.x, py + 1.45, pole.y), Vector3(rd.x, 0, rd.y), _bussiajat())
	# Katos: avoin puoli tielle (paikallinen +Z = tielle), takaseinä ja päädyt lasia, katto ja penkki.
	var sh := StaticBody3D.new()
	var shp := rp + side * (hw + 3.0) - rd * 1.5
	sh.position = Vector3(shp.x, h(shp.x, shp.y), shp.y)
	sh.rotation.y = atan2(-side.x, -side.y)
	add_child(sh)
	var steel := Color(0.25, 0.32, 0.4)
	var lasi := StandardMaterial3D.new()  # kirkas turvalasi: näkyy läpi ja kiiltää
	lasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lasi.albedo_color = Color(0.6, 0.72, 0.72, 0.2)
	lasi.roughness = 0.06
	lasi.metallic_specular = 0.7
	B.kamerakatto_verkosta(B.mesh(sh, B.boxm(Vector3(3.4, 0.08, 1.7)), Vector3(0, 2.35, 0.05), steel))
	B.mesh(sh, B.boxm(Vector3(3.3, 0.02, 1.6)), Vector3(0, 2.4, 0.05), Color(0.85, 0.88, 0.9))
	for sx: float in [-1.65, 1.65]:
		for sz: float in [-0.75, 0.75]:
			B.mesh(sh, B.boxm(Vector3(0.07, 2.35, 0.07)), Vector3(sx, 1.17, sz), steel)
		var gm := B.mesh(sh, B.boxm(Vector3(0.03, 1.9, 1.4)), Vector3(sx, 1.2, 0), Color.WHITE)
		gm.material_override = lasi
	var back := B.mesh(sh, B.boxm(Vector3(3.2, 1.9, 0.03)), Vector3(0, 1.2, -0.75), Color.WHITE)
	back.material_override = lasi
	B.mesh(sh, B.boxm(Vector3(3.2, 0.06, 0.07)), Vector3(0, 2.18, -0.75), steel)
	B.mesh(sh, B.boxm(Vector3(2.4, 0.05, 0.38)), Vector3(0, 0.48, -0.5), Color(0.5, 0.33, 0.18, B.PINTA_VAAKA))
	B.mesh(sh, B.boxm(Vector3(2.4, 0.3, 0.04)), Vector3(0, 0.72, -0.7), Color(0.5, 0.33, 0.18))
	for sx: float in [-1.0, 1.0]:
		B.mesh(sh, B.boxm(Vector3(0.05, 0.46, 0.3)), Vector3(sx, 0.23, -0.5), steel)
	sh.add_child(B.box_shape(Vector3(3.4, 2.3, 0.15), Vector3(0, 1.15, -0.75)))
	for sx: float in [-1.65, 1.65]:
		sh.add_child(B.box_shape(Vector3(0.15, 2.3, 1.6), Vector3(sx, 1.15, 0)))
	doors.append({"id": "bussi", "pos": bus_stop, "out": bus_stop_out, "r": 5.0, "walk": true, "hint": "pysäkille",
		"text": "Linja-autopysäkki: bussi Kajaaniin"})


## Vaalan matkakeskus torin takana (tie.json keskusta.matkakeskus; tools/vaala_torisiirto.py): pitkä matala rakennus, jonka
## julkisivu on torille päin. Alaosa punatiiltä, yläosa vaalea rappaus, kattona tasakatto; sisäänkäynnin torni ("VAALA") ja
## sinitolppainen katos. Paikallinen kehys: +u = katsojasta torilta vasemmalle (Zabuki on tässä päässä), +v = torille päin.
func _build_matkakeskus() -> void:
	var mk = data.get("keskusta", {}).get("matkakeskus")
	if mk == null:
		return
	var f := Vector2(mk.face[0], mk.face[1]).normalized()
	var ax := Vector2(-f.y, f.x)
	var c := Vector2(mk.c[0], mk.c[1])
	var bl: float = mk.len
	var bd: float = mk.depth
	var base := INF
	for u in [-bl / 2.0, bl / 2.0]:
		for v in [-bd / 2.0, bd / 2.0]:
			var q: Vector2 = c + ax * u + f * v
			base = minf(base, h(q.x, q.y))
	base -= 0.1
	var yaw := atan2(f.x, f.y)
	var deg := rad_to_deg(yaw)
	var rot := Vector3(0, deg, 0)
	var at := func(u: float, v: float, y: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, base + y, q.y)
	var brick := Color(0.55, 0.26, 0.2, B.PINTA_TIILI)
	var cream := Color(0.9, 0.88, 0.82, B.PINTA_RAPPAUS)
	var blue := Color(0.12, 0.26, 0.52)
	var front := bd / 2.0
	# Runko: tiilisokkeli, vaalea yläosa, vaakareunus ja tasakatto.
	B.mesh(self, B.boxm(Vector3(bl, 2.3, bd)), at.call(0, 0, 1.15), brick, rot)
	B.mesh(self, B.boxm(Vector3(bl + 0.1, 1.8, bd + 0.1)), at.call(0, 0, 3.2), cream, rot)
	B.mesh(self, B.boxm(Vector3(bl + 0.14, 0.14, bd + 0.14)), at.call(0, 0, 2.32), Color(0.78, 0.76, 0.7), rot)
	B.mesh(self, B.boxm(Vector3(bl + 0.7, 0.3, bd + 0.7)), at.call(0, 0, 4.25), Color(0.36, 0.37, 0.4), rot)
	B.mesh(self, B.cyl(0.35, 0.35, 1.4, 10), at.call(-14.0, -2.0, 5.0), Color(0.62, 0.64, 0.66))
	# Ikkunat tiilisokkelissa (sininen karmi, tumma lasi, vaalea pielilauta) torilta katsoen oikeassa osassa.
	var wu := -20.0
	while wu <= 1.0:
		Ikkunat.laita(self, at.call(wu, front, 1.35), Vector3(f.x, 0, f.y), 1.75, 1.25, blue, 2, 1, 0.0, true)
		wu += 3.4
	# Sisäänkäyntitorni: lasiseinä ristikoineen, ovi ja VAALA-kyltti torin katolla.
	var tu := 5.0
	B.mesh(self, B.boxm(Vector3(5.2, 6.3, 3.0)), at.call(tu, front + 1.2, 3.15), cream, rot)
	B.mesh(self, B.boxm(Vector3(3.8, 4.6, 0.08)), at.call(tu, front + 2.72, 2.4), Ikkunat.julkilasi(3.8), rot)
	for k in 5:
		B.mesh(self, B.boxm(Vector3(0.07, 4.6, 0.1)), at.call(tu - 1.6 + k * 0.8, front + 2.76, 2.4), blue, rot)
	for y in [1.2, 2.4, 3.6]:
		B.mesh(self, B.boxm(Vector3(3.8, 0.07, 0.1)), at.call(tu, front + 2.76, y), blue, rot)
	B.mesh(self, B.boxm(Vector3(1.6, 2.3, 0.12)), at.call(tu, front + 2.8, 1.15), Ikkunat.julkilasi(1.4), rot)
	B.mesh(self, B.boxm(Vector3(5.6, 0.3, 3.4)), at.call(tu, front + 1.2, 6.45), Color(0.36, 0.37, 0.4), rot)
	var vaala := Kyltit.valolaatikko(self, "VAALA", blue, Color.WHITE, {"font": 110, "fontti": "lihava", "syv": 0.16, "kork": 0.8})
	vaala.position = at.call(tu, front + 2.705, 5.2)
	vaala.rotation.y = yaw
	var mks := Kyltit.valolaatikko(self, "MATKAKESKUS", blue, Color.WHITE, {"font": 66, "fontti": "lihava", "syv": 0.14})
	mks.position = at.call(-12.0, front + 0.06, 3.65)
	mks.rotation.y = yaw
	# Katos tornista oikealle: valkoinen aaltopelti ja siniset tolpat.
	var cl := 24.5
	var cu := tu - 3.0 - cl / 2.0
	B.kamerakatto_verkosta(B.mesh(self, B.boxm(Vector3(cl, 0.14, 2.6)), at.call(cu, front + 1.3, 3.1), Color(0.88, 0.92, 0.96), rot))
	B.kamerakatto_verkosta(B.mesh(self, B.boxm(Vector3(cl, 0.22, 0.08)), at.call(cu, front + 2.6, 3.04), blue, rot))
	var pu := tu - 3.0
	while pu > tu - 3.0 - cl:
		B.mesh(self, B.cyl(0.07, 0.07, 3.1, 8), at.call(pu, front + 2.5, 1.55), blue)
		pu -= 4.2
	# Linja-autopysäkki katoksen edessä (Kajaani–Vaala–Oulu-vuorot, main.gd _bussi_*): sininen PYSÄKKI-kyltti tolpassa
	# ja aikataulukotelo; E pysäkin kohdalla (doors "bussi").
	var sp_pole: Vector3 = at.call(-1.2, front + 3.1, 0.0)
	sp_pole.y = h(sp_pole.x, sp_pole.z)
	Merkit.pysakki(self, sp_pole, Vector3(f.x, 0, f.y), "Kajaani · Oulu")
	Merkit.aikataulu(self, sp_pole + Vector3(0, 1.45, 0), Vector3(f.x, 0, f.y), _bussiajat())
	bus_stop = at.call(-6.0, front + 3.4, 0.0)
	bus_stop.y = h(bus_stop.x, bus_stop.z)
	bus_stop_out = Vector3(f.x, 0, f.y)
	doors.append({"id": "bussi", "pos": bus_stop, "out": bus_stop_out, "r": 5.0, "walk": true, "hint": "pysäkille",
		"text": "Linja-autopysäkki: bussi Kajaaniin"})
	# Vasen pää: pieni katos Zabukin viereen ja valkoinen kaide (kuten kuvassa).
	B.kamerakatto_verkosta(B.mesh(self, B.boxm(Vector3(4.0, 0.12, 1.8)), at.call(bl / 2.0 - 1.0, front + 0.9, 3.0), Color(0.88, 0.92, 0.96), rot))
	var body := StaticBody3D.new()
	add_child(body)
	var cs := B.box_shape(Vector3(bl, 4.4, bd), Vector3.ZERO)
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), at.call(0, 0, 2.2))
	body.add_child(cs)
	var ct := B.box_shape(Vector3(5.2, 6.3, 3.0), Vector3.ZERO)
	ct.transform = Transform3D(Basis(Vector3.UP, yaw), at.call(tu, front + 1.2, 3.15))
	body.add_child(ct)
	# Runko ja torni ajoalueen ulkopuolelle (_clear_buildings): 1:1-datassa Zabukin piha ja parkki ovat päädyn vieressä.
	var mpoly := PackedVector2Array()
	for kq: Vector2 in [Vector2(-bl / 2.0, -bd / 2.0), Vector2(bl / 2.0, -bd / 2.0), Vector2(bl / 2.0, bd / 2.0), Vector2(-bl / 2.0, bd / 2.0)]:
		mpoly.append(c + ax * kq.x + f * kq.y)
	_bld_polys.append(mpoly)
	var tpoly := PackedVector2Array()
	for kq: Vector2 in [Vector2(tu - 2.6, front - 0.3), Vector2(tu + 2.6, front - 0.3), Vector2(tu + 2.6, front + 2.7), Vector2(tu - 2.6, front + 2.7)]:
		tpoly.append(c + ax * kq.x + f * kq.y)
	_bld_polys.append(tpoly)
	# Pihan kalusteet: kivetty kävelyreitti tornin eteen, kukkapenkki, valaisin ja pysäköityjä autoja.
	var walk := B.mesh(self, B.boxm(Vector3(3.4, 0.03, 9.0)), at.call(tu, front + 2.9 + 4.5, 0.0), Color(0.64, 0.62, 0.58), rot)
	walk.position.y = h(walk.position.x, walk.position.z) + 0.07
	for side in [-1.7, 1.7]:
		var kb := B.mesh(self, B.boxm(Vector3(0.12, 0.06, 9.0)), at.call(tu + side, front + 2.9 + 4.5, 0.0), Color(0.78, 0.77, 0.74), rot)
		kb.position.y = h(kb.position.x, kb.position.z) + 0.09
	var bu := tu - 3.4
	var bed := B.mesh(self, B.boxm(Vector3(2.8, 0.3, 6.0)), at.call(bu, front + 6.5, 0.0), Color(0.3, 0.2, 0.12), rot)
	bed.position.y = h(bed.position.x, bed.position.z) + 0.15
	var rng := RandomNumberGenerator.new()
	rng.seed = 5309
	for k in 9:
		var bp: Vector3 = at.call(bu + rng.randf_range(-0.9, 0.9), front + 3.9 + k * 0.62, 0.0)
		bp.y = h(bp.x, bp.z) + 0.45
		B.mesh(self, B.sphere(0.55, 8), bp, Color(0.2, 0.42, 0.18)).scale = Vector3(1.3, 0.75, 1.1)
		var fp: Vector3 = bp + Vector3(rng.randf_range(-0.3, 0.3), 0.32, rng.randf_range(-0.3, 0.3))
		B.mesh(self, B.sphere(0.16, 6), fp, Color(0.85, 0.12, 0.1))
	var lp: Vector3 = at.call(tu + 2.6, front + 4.0, 0.0)
	lp.y = h(lp.x, lp.z)
	B.mesh(self, B.cyl(0.05, 0.06, 3.8, 8), lp + Vector3(0, 1.9, 0), Color(0.3, 0.32, 0.34))
	B.mesh(self, B.sphere(0.3, 10), lp + Vector3(0, 3.95, 0), Color(1, 1, 1)).material_override = B.unshaded(Color(1.0, 0.98, 0.9))
	# Autot rinnakkain 3,2 m välein nokka rakennukseen päin (pituus v-suuntaan): +90° käänsi ne rivin suuntaisiksi,
	# jolloin 4,2 m autot olivat toistensa sisässä (tools/testit/parkit.gd).
	# 1:1-datassa (mk.id = OSM-pohja) julkisivun edessä kulkee OSM:n huoltotie (bussien lenkki): autot jäisivät tielle.
	for cu2 in ([] if mk.has("id") else [-5.0, -8.2, -11.4]):
		var cp: Vector3 = at.call(cu2, front + 6.0, 0.0)
		cp.y = h(cp.x, cp.z)
		B.parked_car(self, cp, deg, [Color(0.15, 0.3, 0.7), Color(0.7, 0.12, 0.1), Color(0.75, 0.75, 0.78)][int(absf(cu2)) % 3])


## Vaalan vanha kunnantalo (Vaalantie 14, 90-luvun asu; malli ja lähteet vaala_kunnantalo.gd): OSM-pohja ja laserin
## korkeudet, julkisivu Vaalantielle ja Laskumieheen päin. Pohjat ajoalueesta pois (_bld_polys).
var kunnantalo_door := Vector3.ZERO  # pääoven edusta


func _build_kunnantalo() -> void:
	if data.get("keskusta", {}).get("kunnantalo") == null:
		return
	var kt: Dictionary = Kunnantalo.build(self)
	kunnantalo_door = kt.door
	# Vaalihuone (#111 idea 5, main.gd _start_vaalihuone): pääovesta vaalisunnuntaina vahtimestariksi. Pihalla portaiden
	# vieressä vaalikyltti kahdella jalalla (talon kehys: julkisivu katsoo -z:aan, pääovi x = 9).
	var kroot: Node3D = kt.root
	var kout: Vector3 = (kroot.transform.basis * Vector3(0, 0, -1)).normalized()
	doors.append({"id": "vaalihuone", "pos": kunnantalo_door, "out": kout, "r": 3.0, "walk": true,
		"text": "Kunnantalo: vaalihuoneen vahtimestariksi (sunnuntaisin klo 9–20)"})
	var vw := Kunnantalo.to_world(4.6, -3.6)
	var vy: float = h(vw.x, vw.y) - kroot.position.y
	var vplate := B.sign_plate(kroot, "VAALIHUONE\nEU-KANSANÄÄNESTYS\nSUNNUNTAINA KLO 9–20", Color(0.97, 0.97, 0.95), Color(0.1, 0.14, 0.35), 0.17, 46,
		Color(0.1, 0.14, 0.35), "kapea", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	var vph: float = vplate.get_meta("height")
	var vpw: float = vplate.get_meta("width")
	vplate.position = Vector3(4.6, vy + 0.75 + vph / 2.0, -3.6)
	vplate.rotation.y = PI  # teksti pihalle ja tielle (-z)
	for s: float in [-1.0, 1.0]:
		B.mesh(kroot, B.cyl(0.03, 0.03, 0.75 + vph, 8), Vector3(4.6 + s * (vpw / 2.0 - 0.06), vy + (0.75 + vph) / 2.0, -3.56), Color(0.5, 0.5, 0.52))
	for poly: PackedVector2Array in kt.polys:
		_bld_polys.append(poly)


## Kylänraitti (vaala_raitti.gd): matkustajakoti, Osuuspankki, posti ja liiketalo kuvien mukaan.
var terveys_door := Vector3.ZERO  # terveyskeskuksen pääovi (maan tasolla)
var terveys_out := Vector2(1, 0)  # oven ulkonormaali


func _build_talot() -> void:
	if not yksi:
		return
	for poly: PackedVector2Array in Talot.build(self):
		_bld_polys.append(poly)
	# Puretut talot (PURETUT): paikalla kasvaa nyt laserin puustoa, puut pois talon ja pihan kohdalta.
	var pur_ids := PURETUT.map(func(pb: Dictionary) -> int: return int(pb.id))
	pur_ids.append(TALO_101)  # jatkettu pohjoisosa
	for bd in data.buildings:
		if int(bd.id) in pur_ids:
			var poly := PackedVector2Array()
			for q in bd.pts:
				poly.append(Vector2(q[0], q[1]))
			clear_trees_poly(Geometry2D.offset_polygon(poly, 3.0)[0])


func _build_raitti() -> void:
	if not yksi:
		return
	for poly: PackedVector2Array in Raitti.build(self):
		_bld_polys.append(poly)


## Patsaat ja muistomerkit (vaala_patsaat.gd): Laskumies ja Tk3 1112 kääntöpöytineen. Luettelo testeille.
var patsaat: Array = []


func _build_patsaat() -> void:
	patsaat = Patsaat.build(self)
	if yksi:
		for poly: PackedVector2Array in Ahmala.build(self):
			_bld_polys.append(poly)
	if B.diag():
		for pt: Dictionary in patsaat:
			print("VAALA patsas %s %s katse %s" % [pt.name, (pt.pos as Vector3).round(), (pt.face as Vector2).snapped(Vector2(0.01, 0.01))])


## Puut pois monikulmion alueelta (_tree_clear, ennen _build_trees).
func clear_trees_poly(poly: PackedVector2Array) -> void:
	if _tree_clear.is_empty():
		return
	var keep := _drive
	_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
	_drive_poly(poly, 0.0)
	_tree_clear = _drive
	_drive = keep


## Ammattikoulun auto-osaston piha Teollisuustiellä (#104, vaala_amis.gd): ovi, kyltti ja pihan tavarat.
func _build_amis() -> void:
	if yksi and alue == "vaala":
		amis = VaalaAmis.build(self)
		for bd in data.buildings:  # puut pois pihapiirin talojen kohdalta (latvus kasvoi pajan katon läpi)
			if int(bd.id) in [-101016, VaalaAmis.TALO_B, -101240]:
				var poly := PackedVector2Array()
				for q in bd.pts:
					poly.append(Vector2(q[0], q[1]))
				clear_trees_poly(Geometry2D.offset_polygon(poly, 2.5)[0])


## Vaalan kirkko (tie.json keskusta.kirkko; malli vaala_talot.gd kirkko).
var kirkko_door := Vector3.ZERO  # pääoven edusta


func _build_kirkko() -> void:
	var kd = data.get("keskusta", {}).get("kirkko")
	if kd != null:
		kirkko_door = Talot.kirkko(self)
		# Kirkon ovi (#111 idea 20, main.gd _start_suvivirsi): lauantaiaamuna koulun kevätjuhla, muulloin ovi on lukossa.
		var kc := Vector2(kd.c[0], kd.c[1]) if kd.has("c") else Vector2(kirkko_door.x, kirkko_door.z)
		var kout := Vector3(kirkko_door.x - kc.x, 0, kirkko_door.z - kc.y)
		if yksi:
			kout = Vector3(Talot.KIRKKO_AX.y, 0, -Talot.KIRKKO_AX.x)  # v < 0 = Järvikyläntien puoli, pääovi sillä sivulla
		if kirkko_door != Vector3.ZERO:
			doors.append({"id": "kirkko", "pos": kirkko_door, "out": kout.normalized() if kout.length() > 0.01 else Vector3(0, 0, 1), "r": 3.0,
				"walk": true, "text": "Vaalan kirkko: koulun kevätjuhla lauantaisin klo 9–12"})


## Apteekki Satamantien varressa radan alikulun jälkeen oikealla (tie.json keskusta.apteekki; tools/vaala_apteekki.py):
## matala vaalea liikerakennus, jonka julkisivu on lasia ja ovi katoksen alla. Vihreä APTEEKKI-kyltti ja vihreä risti,
## edessä asfalttiparkki (data.parkings) ruutuviivoin, P-kyltti ja autoja. Paikallinen kehys: +u = katsojasta vasemmalle,
## +v = tielle päin (julkisivu). Rakennuksessa ei ole sisätilaa.
func _build_apteekki() -> void:
	var ap = data.get("keskusta", {}).get("apteekki")
	if ap == null:
		return
	var f := Vector2(ap.face[0], ap.face[1]).normalized()
	var ax := Vector2(-f.y, f.x)
	var c := Vector2(ap.c[0], ap.c[1])
	var bl: float = ap.len
	var bd: float = ap.depth
	var pd: float = ap.park_depth
	var base := INF
	for u in [-bl / 2.0, bl / 2.0]:
		for v in [-bd / 2.0, bd / 2.0]:
			var q: Vector2 = c + ax * u + f * v
			base = minf(base, h(q.x, q.y))
	base -= 0.1
	var yaw := atan2(f.x, f.y)
	var deg := rad_to_deg(yaw)
	var rot := Vector3(0, deg, 0)
	var at := func(u: float, v: float, y: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, base + y, q.y)
	var ground := func(u: float, v: float, up: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, h(q.x, q.y) + up, q.y)
	var wall := Color(0.93, 0.93, 0.89, B.PINTA_RAPPAUS)
	var green := Color(0.05, 0.5, 0.28)
	var frame := Color(0.3, 0.33, 0.34)
	var front := bd / 2.0
	# Runko: vaalea seinä, tumma sokkeli, tasakatto ja kattoreunus.
	B.mesh(self, B.boxm(Vector3(bl, 4.2, bd)), at.call(0, 0, 2.1), wall, rot)
	B.mesh(self, B.boxm(Vector3(bl + 0.1, 0.5, bd + 0.1)), at.call(0, 0, 0.25), Color(0.35, 0.35, 0.37), rot)
	if bl > 25.0:
		# 1:1-Vaala: apteekki on ison liikerakennuksen (OSM-pohja n. 60 x 37 m) päädyssä: koko rakennukselle loiva aumakatto
		# räystäineen ja ikkunarivit muille seinille; apteekin lasijulkisivu ja kyltit julkisivun keskellä kuten ennen.
		_hip_roof(c, f, ax, bl, bd, base + 4.2, 0.7, deg_to_rad(14.0), Color(0.34, 0.33, 0.35), B.PINTA_HUOPA)
		_raystaat.valmis(self)
		for side in 4:
			var sn: Vector2 = [f, -f, ax, -ax][side]
			var span: float = bl if side < 2 else bd
			var dist: float = (bd if side < 2 else bl) / 2.0
			var along: Vector2 = Vector2(-sn.y, sn.x)
			var cnt := int((span - 2.0) / 3.6)
			for i in cnt:
				var t := -span / 2.0 + 1.0 + (i + 0.5) * (span - 2.0) / cnt
				if side == 0 and absf(t) < 10.5:
					continue  # apteekin lasijulkisivu
				if side == 1 and absf(t) < 2.0:
					continue  # takaovi
				var wp := c + sn * dist + along * t
				Ikkunat.laita(self, Vector3(wp.x, base + 2.3, wp.y), Vector3(sn.x, 0, sn.y), 1.83, 1.43, Color(0.95, 0.95, 0.93), 2, 1, 0.0, true)
	else:
		B.mesh(self, B.boxm(Vector3(bl + 0.5, 0.35, bd + 0.5)), at.call(0, 0, 4.35), Color(0.36, 0.37, 0.4), rot)
		B.mesh(self, B.boxm(Vector3(2.0, 0.9, 1.4)), at.call(-5.0, -2.5, 5.0), Color(0.62, 0.64, 0.66), rot)
	# Lasijulkisivu: kaksi näyteikkunaa ja lasiovi keskellä, tummat karmit.
	for wu in [-5.4, 5.4]:
		B.mesh(self, B.boxm(Vector3(6.2, 2.7, 0.08)), at.call(wu, front + 0.03, 1.8), frame, rot)
		B.mesh(self, B.boxm(Vector3(5.9, 2.4, 0.09)), at.call(wu, front + 0.04, 1.8), Ikkunat.julkilasi(5.9, 0.4 + 0.02 * wu), rot)
		for k in 3:
			B.mesh(self, B.boxm(Vector3(0.07, 2.4, 0.1)), at.call(wu - 2.0 + k * 2.0, front + 0.06, 1.8), frame, rot)
	B.mesh(self, B.boxm(Vector3(2.4, 2.5, 0.09)), at.call(0, front + 0.04, 1.35), frame, rot)
	B.mesh(self, B.boxm(Vector3(2.1, 2.3, 0.1)), at.call(0, front + 0.05, 1.3), Ikkunat.julkilasi(2.1), rot)
	B.mesh(self, B.boxm(Vector3(0.06, 2.3, 0.11)), at.call(0, front + 0.06, 1.3), frame, rot)
	# Sisäänkäynnin katos ja kynnys.
	B.kamerakatto_verkosta(B.mesh(self, B.boxm(Vector3(5.0, 0.16, 1.8)), at.call(0, front + 0.9, 3.05), green, rot))
	B.mesh(self, B.boxm(Vector3(3.0, 0.12, 1.2)), at.call(0, front + 0.6, 0.06), Color(0.6, 0.6, 0.6), rot)
	# Kyltit: APTEEKKI kattoreunuksen yläpuolella ja vihreä risti seinässä.
	var sign_p := Kyltit.valolaatikko(self, "APTEEKKI", green, Color.WHITE, {"font": 104, "fontti": "funkis", "syv": 0.16})
	sign_p.position = at.call(0, front + 0.01, 3.62)
	sign_p.rotation.y = yaw
	for arm in [Vector3(0.95, 0.3, 0.1), Vector3(0.3, 0.95, 0.1)]:
		B.mesh(self, B.boxm(arm), at.call(-8.0, front + 0.08, 3.2), green, rot).material_override = B.unshaded(Color(0.1, 0.8, 0.4))
	var hours := B.sign_plate(self, "AVOINNA\nma-pe 9-18", Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.18, 28, Color(0.5, 0.5, 0.5), "Helvetica Neue")
	Kyltit.skaalaa(hours, 0.85)
	hours.position = at.call(1.8, front + 0.018, 1.35)  # ikkunan ja oven väliin
	hours.rotation.y = yaw
	var body := StaticBody3D.new()
	add_child(body)
	var cs := B.box_shape(Vector3(bl, 4.4, bd), Vector3.ZERO)
	cs.transform = Transform3D(Basis(Vector3.UP, yaw), at.call(0, 0, 2.2))
	body.add_child(cs)
	# Parkki: ruutuviivat (6 ruutua), P-kyltti ja kaksi autoa; asfaltti piirtyy data.parkings-listasta.
	var pv := front + pd / 2.0 + 0.2
	for k in 7:
		var ln := B.mesh(self, B.boxm(Vector3(0.12, 0.012, pd - 1.0)), ground.call(-bl / 2.0 - 1.0 + k * 3.0, pv, 0.07), Color(0.95, 0.95, 0.95), rot)
		ln.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for pu in [-7.5, -1.5]:
		B.parked_car(self, ground.call(pu, pv, 0.0), deg, [Color(0.2, 0.32, 0.6), Color(0.78, 0.78, 0.8)][int(absf(pu)) % 2])
	var pp: Vector3 = ground.call(bl / 2.0 + 1.5, front + 1.0, 0.0)
	B.mesh(self, B.cyl(0.04, 0.04, 2.2, 8), pp + Vector3(0, 1.1, 0), Color(0.5, 0.5, 0.52))
	var pplate := Merkit.merkki(self, "pysakointi")
	pplate.position = pp + Vector3(0, 2.3 - 0.32, 0) + Vector3(f.x, 0, f.y) * 0.047
	pplate.rotation.y = yaw
	# Pensaita ja kukkaruukut seinän vierellä.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4421
	var door_at: Vector3 = ground.call(0.0, front + 2.2, 0.0)
	doors.append({"id": "apteekki", "pos": door_at, "out": Vector3(f.x, 0, f.y), "hint": "Apteekkiin (käsikauppa ja reseptilääkkeet)"})
	# Takaovi kurkistusluukkuineen (makasiini.gd _build_door, kuten rasvanapin ovi): rakennuksen takaseinässä (-v = taka),
	# betoniporras edessä. Farmaseutti myy luukulta ilman reseptiä (main.gd _apteekki_taka). Vihreä lamppu punaisen sijaan.
	var back := front + 0.05
	B.box(self, Vector3(1.8, 1.0, 0.9), at.call(0, -back - 0.45, 0.0), Color(0.55, 0.55, 0.53), true).rotation_degrees = rot
	var bdoor: Node3D = Makasiini._build_door()
	bdoor.position = at.call(0, -back, 0.5)
	bdoor.rotation.y = yaw + PI  # oven +Z = ulos = rakennuksen taakse (-f)
	add_child(bdoor)
	(bdoor.get_node("Lamppu") as OmniLight3D).light_color = Color(0.3, 1.0, 0.45)
	apteekki_back = bdoor
	var staff := B.sign_plate(self, "HENKILÖKUNTA", Color(0.88, 0.88, 0.84), Color(0.1, 0.35, 0.2), 0.14, 26, Color(0.4, 0.45, 0.42), "Helvetica Neue")
	staff.position = at.call(0, -back + 0.035, 3.55)
	staff.rotation.y = yaw + PI
	doors.append({"id": "apteekki_taka", "pos": ground.call(0.0, -front - 1.7, 0.0), "out": Vector3(-f.x, 0, -f.y), "r": 2.2, "walk": true,
		"hint": "apteekin takaovelle", "text": "Koputa apteekin takaoveen"})
	for k in 6:
		var bp: Vector3 = ground.call(bl / 2.0 - 1.0 - k * 0.9, front + 0.5, 0.0)
		B.mesh(self, B.sphere(0.4, 8), bp + Vector3(0, 0.3, 0), Color(0.2 + rng.randf() * 0.08, 0.42, 0.18)).scale = Vector3(1.2, 0.8, 1.0)


## Aumakatto suorakaiteelle (keskipiste c, julkisivu f, pituus bl akselilla ax, syvyys bd): räystäs korkeudella y0, ulottuma over,
## kattokulma ang; harja pitkän sivun suuntaan (bl >= bd). pinta = B.PINTA_* (pelti, huopa).
func _hip_roof(c: Vector2, f: Vector2, ax: Vector2, bl: float, bd: float, y0: float, over: float, ang: float, col: Color, pinta := B.PINTA_PELTIKATTO,
		siipi := false, pohja := PackedVector2Array()) -> void:
	var hl := bl / 2.0 + over
	var hd := bd / 2.0 + over
	var rise := hd * tan(ang)
	Raystaat.harja(_raystaat.era(c), {"center": c, "ax": ax, "size": Vector2(bl, bd), "siipi": siipi}, y0, rise, over, true, Raystaat.VALKO, true, h, pohja, true)
	var p := func(u: float, v: float, y: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, y, q.y)
	var sisa := -bl / 2.0 if siipi else -hl  # siiven sisäpää jää rungon katon sisään: ei räystästä eikä aumaa
	var e0: Vector3 = p.call(sisa, -hd, y0)
	var e1: Vector3 = p.call(hl, -hd, y0)
	var e2: Vector3 = p.call(hl, hd, y0)
	var e3: Vector3 = p.call(sisa, hd, y0)
	var r0: Vector3 = p.call(sisa if siipi else -hl + hd, 0.0, y0 + rise)
	var r1: Vector3 = p.call(maxf(hl - hd, sisa + 0.2) if siipi else hl - hd, 0.0, y0 + rise)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(B.verteksivari(B.pinta(col, pinta)))
	for tri in [[e0, e1, r1], [e0, r1, r0], [e2, e3, r0], [e2, r0, r1], [e1, e2, r1], [e3, e0, r0]]:
		var nrm: Vector3 = ((tri[1] - tri[0]) as Vector3).cross(tri[2] - tri[0]).normalized()
		if nrm.y > 0.0:  # etupinta ylöspäin: Godotissa myötäpäivään ylhäältä katsottuna (risti alaspäin)
			tri = [tri[0], tri[2], tri[1]]
			nrm = -nrm
		st.set_normal(-nrm)
		for q in tri:
			st.add_vertex(q)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = B.talo_mat()
	add_child(m)
	# Räystäslauta ja seinän ja katon väli (päätyräystään alla tumma reunus).
	for side in (3 if siipi else 4):
		var sn: Vector2 = [f, -f, ax, -ax][side]
		var span: float = (bl if side < 2 else bd) + over * (1.0 if siipi and side < 2 else 2.0)
		var dist: float = (bd if side < 2 else bl) / 2.0 + over
		var q := c + sn * dist + (ax * over / 2.0 if siipi and side < 2 else Vector2.ZERO)
		B.mesh(self, B.boxm(Vector3(span, 0.28, 0.12)), Vector3(q.x, y0 - 0.1, q.y), Color(0.9, 0.9, 0.88),
			Vector3(0, rad_to_deg(atan2(sn.x, sn.y)), 0))


## Vaalan Karhun urheilutalo (Niskantie 2 / Kolehmaisentie 12; OSM:ssä "Seurantalo", tie.json urheilutalo, tools/vaala_keskusta_oikea.py):
## iso vaalea saliosa (sisäliikuntasali, katolla ikkunakaista) ja matalampi sisäänkäyntisiipi, jonka lasiovet ovat katoksen alla.
## Julkisivun suunta f on kohti lähintä tietä; paikallinen +u = katsojasta vasemmalle, +v = tielle päin. Ovi (id "urheilutalo")
## vie diskoon (urheilutalo_interior.gd) iltaisin. Pihalla iltaisin teinejä (urheilutalo_yard, main.gd näyttää vain ilta-aikaan).
## Ulkoasu käyttäjän kuvista (parkista ja talvella) ja muoto MML:n laserkeilauksesta 2022: korkea beige peltisali loivalla
## harjakatolla, matala etuosa ja itäsiipi punaisin räystäslistoin, punapilarinen katos.
var urheilutalo_yard: Node3D
var urheilutalo_door := Vector3.INF
var urheilutalo_ovi := {}  # oven sanakirja (doors): main.gd vaihtaa tekstin salibandyvuoron ajaksi (_urheilutalo_yard_tick)
var urheilutalo_lights: Array[OmniLight3D] = []
var urheilutalo_win: ShaderMaterial  # ikkunat: päivällä tummaa lasia, illalla hehkuvat (main.gd _urheilutalo_yard_tick)


func _build_urheilutalo() -> void:
	var ut = data.get("urheilutalo")
	if ut == null:
		return
	var f := Vector2(ut.face[0], ut.face[1]).normalized()
	var ax := Vector2(-f.y, f.x)
	var c := Vector2(ut.c[0], ut.c[1])
	var bl: float = ut.len
	var bd: float = ut.depth
	var base := INF
	for u in [-bl / 2.0, bl / 2.0]:
		for v in [-bd / 2.0, bd / 2.0]:
			var q: Vector2 = c + ax * u + f * v
			base = minf(base, h(q.x, q.y))
	base -= 0.1
	var yaw := atan2(f.x, f.y)
	var deg := rad_to_deg(yaw)
	var rot := Vector3(0, deg, 0)
	var at := func(u: float, v: float, y: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, base + y, q.y)
	var ground := func(u: float, v: float, up: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, h(q.x, q.y) + up, q.y)
	# Muoto laserista (MML 2022) ja kuvista (käyttäjän kuvat parkista ja talvella): korkea sali (u −7…19, v −11,4…6,6,
	# räystäs 8,6, loiva harjakatto 10,8 m), matala etuosa sisäänkäynteineen (v 6,6…front, 6,2 m) ja matala itäsiipi
	# (u −21…−7, 4,4 m). Seinät beigeä profiilipeltiä, punaiset räystäslistat, salin päädyssä korkea lasinauha.
	var wall := Color(0.9, 0.86, 0.7)          # beige profiilipelti
	var red := Color(0.6, 0.16, 0.12)          # räystäslistat ja katoksen pilarit
	var dark := Color(0.22, 0.23, 0.26)
	var front := bd / 2.0
	var hall_u := 6.0
	var hall_l := 26.0
	var hall_v := -2.4
	var hall_d := 18.0
	var hall_h := 8.6
	var wing_h := 4.4
	var low_h := 6.2
	var parts := [[hall_u, hall_l, hall_v, hall_d, hall_h], [hall_u, hall_l, (6.6 + front) / 2.0, front - 6.6, low_h],
		[-14.0, 14.0, 0.1, 19.0, wing_h]]
	for p in parts:
		B.mesh(self, B.boxm(Vector3(p[1], p[4], p[3])), at.call(p[0], p[2], p[4] / 2.0), wall, rot)
		B.mesh(self, B.boxm(Vector3(p[1] + 0.1, 0.6, p[3] + 0.1)), at.call(p[0], p[2], 0.3), Color(0.42, 0.42, 0.44), rot)
		B.mesh(self, B.boxm(Vector3(p[1] + 0.5, 0.35, p[3] + 0.5)), at.call(p[0], p[2], p[4] + 0.12), red, rot)
	# Salin loiva harjakatto (harja u-suunnassa), päätykolmiot ja punaiset otsalaudat.
	var rise := 10.8 - hall_h
	var half := hall_d / 2.0 + 0.4
	var slope := sqrt(half * half + rise * rise)
	var ang := atan2(rise, half)
	for sd in [-1.0, 1.0]:
		var r := B.mesh(self, B.boxm(Vector3(hall_l + 0.8, 0.16, slope)), at.call(hall_u, hall_v + sd * half / 2.0, hall_h + rise / 2.0 + 0.2), Color(0.3, 0.3, 0.32))
		r.rotation = Vector3(-sd * ang, yaw, 0)
		r.rotation_order = EULER_ORDER_YXZ
	for su in [-1.0, 1.0]:
		var gp := PrismMesh.new()
		gp.size = Vector3(hall_d, rise, 0.2)
		var gm := B.mesh(self, gp, at.call(hall_u + su * hall_l / 2.0, hall_v, hall_h + rise / 2.0), wall)
		gm.rotation.y = yaw + PI / 2.0
	# Salin länsipäädyn korkea lasinauha (pystysuora) ja pitkän sivun ikkunarivi; ikkunat hehkuvat illalla.
	var lasi := Ikkunat.julkilasi(2.4)
	var win_glow := B.aine(lasi).duplicate() as ShaderMaterial  # oma kopio: hehku säädetään illalla
	urheilutalo_win = win_glow
	var tall := B.mesh(self, B.boxm(Vector3(0.12, 6.0, 2.2)), at.call(hall_u + hall_l / 2.0 + 0.03, hall_v + 3.0, 4.6), lasi, rot)
	tall.material_override = win_glow
	for k in 3:
		B.mesh(self, B.boxm(Vector3(0.14, 0.08, 2.3)), at.call(hall_u + hall_l / 2.0 + 0.05, hall_v + 3.0, 2.6 + k * 2.0), dark, rot)
	var back_win := B.mesh(self, B.boxm(Vector3(hall_l * 0.7, 1.2, 0.12)), at.call(hall_u, hall_v - hall_d / 2.0 - 0.02, 6.8), lasi, rot)
	back_win.material_override = win_glow
	# Itäsiiven ikkunarivi (punaiset karmit) ja seinätikkaat salin seinällä.
	for k in 4:
		var wu := -19.5 + k * 3.2
		B.mesh(self, B.boxm(Vector3(2.4, 1.2, 0.1)), at.call(wu, 9.65, 2.4), red, rot)
		B.mesh(self, B.boxm(Vector3(2.2, 1.0, 0.12)), at.call(wu, 9.66, 2.4), lasi, rot).material_override = win_glow
	for k in 2:
		var lu := -5.6 + k * 9.0
		for sx in [-0.25, 0.25]:
			B.mesh(self, B.boxm(Vector3(0.05, hall_h - low_h + 2.0, 0.05)), at.call(lu + sx, hall_v + hall_d / 2.0 + 0.15, low_h + (hall_h - low_h + 2.0) / 2.0 - 0.6), Color(0.6, 0.6, 0.62), rot)
		for r2 in 7:
			B.mesh(self, B.boxm(Vector3(0.5, 0.04, 0.04)), at.call(lu, hall_v + hall_d / 2.0 + 0.15, low_h + r2 * 0.4), Color(0.6, 0.6, 0.62), rot)
	# Katos sisäänkäyntien edessä punaisin pilarein (kuvissa).
	B.kamerakatto_verkosta(B.mesh(self, B.boxm(Vector3(16.0, 0.25, 2.4)), at.call(6.0, front + 1.2, 3.2), red, rot))
	for k in 5:
		B.mesh(self, B.boxm(Vector3(0.14, 3.1, 0.14)), at.call(-1.5 + k * 3.75, front + 2.3, 1.55), red, rot)
	# Julkisivu: lasiovet katoksen alla ja kaksi ikkunaa kummallakin puolella, tummat karmit.
	B.mesh(self, B.boxm(Vector3(3.6, 3.0, 0.1)), at.call(0, front + 0.03, 1.55), dark, rot)
	B.mesh(self, B.boxm(Vector3(3.3, 2.8, 0.11)), at.call(0, front + 0.04, 1.5), lasi, rot).material_override = win_glow
	B.mesh(self, B.boxm(Vector3(0.08, 2.8, 0.13)), at.call(0, front + 0.06, 1.5), dark, rot)
	for wu in [-1.0, 1.0]:
		for k in 2:
			var wx: float = wu * (4.6 + k * 3.2)
			if absf(wx) > bl / 2.0 - 1.5:
				continue
			B.mesh(self, B.boxm(Vector3(2.7, 1.7, 0.1)), at.call(wx, front + 0.03, 2.5), dark, rot)
			B.mesh(self, B.boxm(Vector3(2.5, 1.5, 0.11)), at.call(wx, front + 0.04, 2.5), lasi, rot).material_override = win_glow
	B.mesh(self, B.boxm(Vector3(4.6, 0.12, 2.0)), at.call(0, front + 1.0, 0.06), Color(0.6, 0.6, 0.6), rot)  # kynnys
	# Kyltit: VAALAN URHEILUTALO salin etuseinällä, VAALAN KARHU ry ovella ja diskojuliste oven vieressä.
	var plate := Kyltit.irtokirjaimet(self, "VAALAN URHEILUTALO", Color(0.62, 0.1, 0.1), 0.62, {"fontti": "lihava", "syv": 0.06, "rako": 0.03})
	plate.position = at.call(hall_u, hall_v + hall_d / 2.0 + 0.01, 7.6)
	plate.rotation.y = yaw
	var club := B.sign_plate(self, "VAALAN KARHU ry", Color(0.1, 0.25, 0.5), Color.WHITE, 0.4, 56, Color(0.95, 0.95, 0.95), "lihava", {"laji": Kyltit.EMALI})
	club.position = at.call(0, front + 0.018, 3.95)
	club.rotation.y = yaw
	var poster := B.sign_plate(self, "DISKO\niltaisin klo 19-23\nnuorille 13-17 v", Color(0.12, 0.1, 0.22), Color(1.0, 0.45, 0.85), 0.22, 36, Color(0.95, 0.85, 0.2), "cooper", {"laji": Kyltit.PAPERI, "otsikko": true, "ruuvit": 0.0})
	# Oven ja ikkunan välissä (u 1,8–3,25): ennen u -3,9, jolloin ikkunan karmi peitti julisteen yläosan.
	Kyltit.skaalaa(poster, minf(1.0, 1.2 / float(poster.get_meta("width"))))
	poster.position = at.call(-2.52, front + 0.018, 1.75)
	poster.rotation.y = yaw
	# Salibandyvuoron ilmoitus oven lasissa (#111 idea 8; vuoro ja ajat keksittyjä). Ei seinälle oven toiselle puolelle:
	# katoksen pilari (u 2,25) jäisi sen eteen.
	var sali := B.sign_plate(self, "SALIBANDY\nKarhun vuoro klo 17-19\nkaikki mukaan", Color(0.97, 0.95, 0.88), Color(0.1, 0.25, 0.5), 0.16, 30, Color(0.1, 0.25, 0.5), "tussi", {"laji": Kyltit.PAPERI, "otsikko": true, "ruuvit": 0.0})
	Kyltit.skaalaa(sali, minf(1.0, 0.95 / float(sali.get_meta("width"))))
	sali.position = at.call(0.82, front + 0.11, 1.55)
	sali.rotation.y = yaw
	# Törmäys: saliosa ja sisäänkäyntisiipi.
	var body := StaticBody3D.new()
	add_child(body)
	for p in parts:
		var cs := B.box_shape(Vector3(p[1], p[4], p[3]), Vector3.ZERO)
		cs.transform = Transform3D(Basis(Vector3.UP, yaw), at.call(p[0], p[2], p[4] / 2.0))
		body.add_child(cs)
	# Ovi: oven eteen parkin puolelle, mopolla ajetaan lähelle.
	urheilutalo_door = ground.call(0.0, front + 2.4, 0.0)
	urheilutalo_ovi = {"id": "urheilutalo", "pos": urheilutalo_door, "out": Vector3(f.x, 0, f.y), "hint": "Urheilutalolle (salibandy klo 17–19, disko klo 19–23)"}
	doors.append(urheilutalo_ovi)
	# Parkki: ruutuviivat, pyörätelineessä pyöriä ja parkissa pari autoa (asfaltti piirtyy data.parkings-listasta).
	var pv := front + 9.0
	for k in 8:
		var ln := B.mesh(self, B.boxm(Vector3(0.12, 0.012, 5.0)), ground.call(-bl / 2.0 - 1.0 + k * 3.8, pv, 0.07), Color(0.95, 0.95, 0.95), rot)
		ln.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	B.parked_car(self, ground.call(-9.0, pv, 0.0), deg, Color(0.25, 0.3, 0.5))
	B.parked_car(self, ground.call(8.0, pv, 0.0), deg, Color(0.75, 0.75, 0.78))
	var rack_at: Vector2 = Vector2(5.6, front + 3.2)
	B.mesh(self, B.boxm(Vector3(4.0, 0.06, 0.06)), ground.call(rack_at.x, rack_at.y, 0.45), Color(0.4, 0.4, 0.43), rot)
	for k in 6:
		B.mesh(self, B.boxm(Vector3(0.05, 0.45, 0.05)), ground.call(rack_at.x - 1.8 + k * 0.72, rack_at.y, 0.22), Color(0.4, 0.4, 0.43), rot)
	for k in 4:
		# Paikallinen +Z = ulospäin (f): etupyörä telineen puomin yli tolppien välissä.
		var bike := Polkupyora.rakenna(self, ["jopo", "miesten", "naisten", "jopo"][k], [Color(0.8, 0.15, 0.15), Color(0.2, 0.4, 0.8), Color(0.2, 0.6, 0.3), Color(0.9, 0.8, 0.2)][k], {"tuki": true, "kori": k == 2})
		bike.position = ground.call(rack_at.x - 1.44 + k * 0.72, rack_at.y + 0.5, 0.0)
		bike.rotation.y = yaw
	# Valot: kaksi pihavaloa ja ovelta värivalo, joka vaihtaa väriä (main.gd ei tarvitse ohjata: _process ei ole, joten pysyvä sävy).
	for lu in [-bl / 2.0 + 1.5, bl / 2.0 - 1.5]:
		var post := ground.call(lu, front + 6.0, 0.0) as Vector3
		B.mesh(self, B.cyl(0.07, 0.09, 5.0, 8), post + Vector3(0, 2.5, 0), Color(0.3, 0.3, 0.33))
		B.mesh(self, B.sphere(0.25, 8), post + Vector3(0, 5.1, 0), Color(1, 0.9, 0.6)).material_override = B.unshaded(Color(1.0, 0.9, 0.6))
		var lamp := OmniLight3D.new()
		lamp.position = post + Vector3(0, 5.0, 0)
		lamp.omni_range = 16.0
		lamp.light_energy = 0.9
		lamp.light_color = Color(1.0, 0.88, 0.62)
		add_child(lamp)
		urheilutalo_lights.append(lamp)
	var spill := OmniLight3D.new()
	spill.position = at.call(0, front + 2.0, 2.4)
	spill.omni_range = 12.0
	spill.light_energy = 1.1
	spill.light_color = Color(0.95, 0.4, 0.85)
	add_child(spill)
	urheilutalo_lights.append(spill)
	# Teinit pihalla iltaisin.
	urheilutalo_yard = Node3D.new()
	urheilutalo_yard.name = "UrheilutalonPiha"
	var Tanssit: GDScript = load("res://scripts/lava_game.gd")
	urheilutalo_yard.visible = false
	add_child(urheilutalo_yard)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	var shirts := [Color(0.85, 0.2, 0.3), Color(0.2, 0.35, 0.75), Color(0.95, 0.85, 0.3), Color(0.25, 0.55, 0.3), Color(0.95, 0.95, 0.95),
		Color(0.5, 0.2, 0.55), Color(0.12, 0.12, 0.14), Color(0.85, 0.5, 0.2), Color(0.9, 0.45, 0.65)]
	var hairs := ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_Buns"]
	# Ryhmät: [u, v, joukon koko, tyttöjä] (ovensuussa tytöt vasemmalla, pojat oikealla, pari erillään pyörätelineellä).
	# Poikien ryhmä (säde 1 m) pyörien takana: pyörät ulottuvat telineestä kohtaan front + 4,6 ja auto alkaa kohdasta u 7,1.
	var groups := [[-5.5, front + 4.0, 4, 4], [5.4, front + 6.1, 4, 0], [-1.0, front + 6.4, 2, 1], [9.2, front + 2.0, 2, 1]]
	for g in groups:
		var n: int = g[2]
		for k in n:
			var female: bool = k < int(g[3])
			var a := TAU * k / n + rng.randf() * 0.3
			var look := {"model": "female" if female else "male", "shirt": shirts[rng.randi() % shirts.size()],
				"pants": Color(0.16, 0.18, 0.3) if rng.randf() < 0.7 else Color(0.12, 0.12, 0.14),
				"hair": hairs[rng.randi() % hairs.size()] if female else hairs[rng.randi() % 2],
				"hair_color": Tanssit.HIUKSET[rng.randi() % Tanssit.HIUKSET.size()],  # luonnolliset sävyt (V-651)
				"height": rng.randf_range(1.55, 1.66) if female else rng.randf_range(1.62, 1.78), "belly": 0.0}
			look["shoe"] = Shoes.random_type(rng, "nuori", female)
			var tp := Looks.make(urheilutalo_yard, look)
			var gp: Vector3 = ground.call(g[0] + cos(a) * 1.0, g[1] + sin(a) * 1.0, 0.0)
			tp.position = gp
			tp.rotation.y = B.yaw_to(ground.call(g[0], g[1], 0.0) - gp)
			tp.play("Idle_Talking" if k % 3 != 2 else "Idle", 0.0, rng.randf_range(0.9, 1.1))


## Torikojut torin keskelle riviin: pöytä, neljä tolppaa ja raidallinen katos, kojuittain eri värit.
func _build_stalls() -> void:
	var ax := (_tori[1] - _tori[0]).normalized()
	var ay := ax.orthogonal()
	var yaw := atan2(ax.y, ax.x)
	var deg := -rad_to_deg(yaw)
	var cols := [Color(0.75, 0.1, 0.1), Color(0.1, 0.35, 0.7), Color(0.15, 0.5, 0.2), Color(0.9, 0.6, 0.1)]
	var body := StaticBody3D.new()
	add_child(body)
	# Kojut riviin torin pituussuunnassa 6 m välein: tien pihalenkki kulkee torin halki, joten kojut väistävät
	# ajorataa (3,5 m reunasta) ja Zabukin edustaa.
	var spots: Array[Vector2] = []
	for side: float in [2.0, -4.0, 8.0]:
		var off := -30.0
		while off <= 30.0 and spots.size() < 4:
			var c := _tori_c + ax * off + ay * side
			var ni := nearest(Vector3(c.x, 0, c.y))
			var clear: bool = ni[0] < 0 or ni[1] > float(road[ni[0]][4]) + 3.5
			if clear and _zabuki != Vector3.INF:
				clear = c.distance_to(Vector2(_zabuki.x, _zabuki.z)) > 9.0
			if clear and bus_stop != Vector3.ZERO:
				clear = c.distance_to(Vector2(bus_stop.x, bus_stop.z)) > 8.0  # linja-autopysäkin katos
			for o in spots:
				clear = clear and (absf((c - o).dot(ax)) >= 4.0 or absf((c - o).dot(ay)) >= 5.0)
			for q in [ax * 2.0, -ax * 2.0, ay * 1.5, -ay * 1.5]:
				clear = clear and Geometry2D.is_point_in_polygon(c + q, _tori)
			for k in _tori.size():  # kojut irti torin reunasta (reunan ajoalue ei saa katketa kojuun)
				clear = clear and Geometry2D.get_closest_point_to_segment(c, _tori[k], _tori[(k + 1) % _tori.size()]).distance_to(c) > 4.5
			if clear:
				spots.append(c)
			off += 0.5
	for k in spots.size():
		var c := spots[k]
		var y := h(c.x, c.y)
		var at := func(u: float, v: float, up: float) -> Vector3:
			var q: Vector2 = c + ax * u + ay * v
			return Vector3(q.x, y + up, q.y)
		var koju := Node3D.new()  # +X = torin pituussuunta, +Z = asiakkaan puoli
		koju.name = "Torikoju%d" % k
		koju.transform = Transform3D(Basis(Vector3.UP, -yaw), at.call(0, 0, 0))
		add_child(koju)
		koju.add_child(TorinTavarat.myyntipoyta(3.0, 1.4, 0.89, true))
		for u: float in [-1.42, 1.42]:
			for z: float in [-0.74, 0.74]:
				var t := TorinTavarat.tolppa(2.29)
				t.position = Vector3(u, 0, z)
				koju.add_child(t)
		B.kamerakatto(self, Vector3(3.12, 0.05, 1.7), at.call(0, 0, 2.32), Vector3(0, deg_to_rad(deg), 0))
		var katos := TorinTavarat.raitakatos(3.12, 1.7, cols[k])
		katos.position.y = 2.33
		koju.add_child(katos)
		for i in 8:  # tavarat kahdessa rivissä
			var t := TorinTavarat.tavara(["mansikka", "vihannes", "kala", "leipa"][k], i)
			t.position = Vector3(-1.05 + (i % 4) * 0.70, 0.89, 0.42 - (i / 4) * 0.46)
			koju.add_child(t)
		var cs := B.box_shape(Vector3(3.0, 1.0, 1.4), Vector3.ZERO)
		cs.transform = Transform3D(Basis(Vector3.UP, -yaw), at.call(0, 0, 0.5))
		body.add_child(cs)


## Zabukin edusta: asfalttipiha torin eteläpäästä tiskin eteen, merkitty asiakasparkki pihan eteen ja liittymät: kaksi
## Vaalantieltä parkkiin ja kaksi Torintieltä toriin ja pihaan. Paikallinen kehys: c = Zabukin päätyseinä, v = ulospäin
## seinästä (_zabuki_face; tiski, parkki ja Vaalantie), u = sivuun (ax); tori on -v-suunnassa ja Torintie -u-puolella (u -36).
## Liittymät ovat tienpintaa tien reunasta (ROAD_HALF) sisäpuolelle; kaikki lisätään data.parkings-listaan (mopon ajoalue).
const ZABUKI_LOT_V0 := 9.0  # parkkirivin alku (tiskin edustalle jää tilaa seisomapöydille ja mopoille)
const ZABUKI_LOT_AISLE := 5.5


func _build_zabuki_lot() -> void:
	var f := _zabuki_face
	var ax := Vector2(-f.y, f.x)
	var c := Vector2(_zabuki.x, _zabuki.z)
	var q := func(u: float, v: float) -> Vector2: return c + ax * u + f * v
	var rects: Array[PackedVector2Array] = []
	# 1:1-data (tools/vaala_yksi.py ZABUKI_LOT): parkin alku, ruutujen määrä ja liittymät [u, v, leveys] lähimpään ajotiehen
	# (Gasthaus on parkin länsipuolella ja tori idässä); vanhassa datassa 12 ruutua u -11:stä ja nimettyjen teiden liittymät.
	var zl: Dictionary = data.get("keskusta", {}).get("matkakeskus", {}).get("zabuki_lot", {})
	var lot_u0 := float(zl.get("u0", -11.0))
	var lot_nb := int(zl.get("nb", 12))
	var links: Array = [[Vector2(-6.0, 17.0), "Vaalantie", 6.5], [Vector2(15.0, 17.0), "Vaalantie", 6.5],
		[Vector2(-24.0, -23.0), "Torintie", 7.0], [Vector2(-24.0, 5.0), "Torintie", 7.0]]
	if zl.has("links"):
		links = []
		for l in zl.links:
			links.append([Vector2(l[0], l[1]), "-", float(l[2])])  # "-": ei nimettyä tietä, lähin ajotie
	# Piha: torin eteläpäästä tiskin eteen ja parkkirivin alkuun (sama kierto kuin _lot_build).
	var yard := PackedVector2Array([q.call(-27.0, 0.0), q.call(8.0, 0.0), q.call(8.0, ZABUKI_LOT_V0 + 1.0), q.call(-27.0, ZABUKI_LOT_V0 + 1.0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_poly_surface(st, yard, LIFT_ASPHALT)
	rects.append(yard)
	# Liittymät: [paikka (u, v) pihalla, tie, leveys].
	for l: Array in links:
		var link := _road_link(st, q.call(l[0].x, l[0].y), l[1], l[2])
		if not link.is_empty():
			rects.append(link)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _surf_mat("asphalt")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Asiakasparkki pihan eteen (ruutuviivat, P-kyltti ja pari autoa: _lot_build).
	# Taksi parkin toisessa ruudussa, ensimmäinen ruutu jää tyhjäksi tolpalle (P-kyltti on rivin päässä).
	var taxi_c: Vector2 = q.call(lot_u0 + 1.5 * LOT_BAY_W, ZABUKI_LOT_V0 + LOT_BAY_D / 2.0)
	var pole_c: Vector2 = q.call(lot_u0 + 0.5 * LOT_BAY_W, ZABUKI_LOT_V0 + LOT_BAY_D / 2.0)
	_lot_build(c, ax, f, lot_u0, lot_nb, ZABUKI_LOT_V0, ZABUKI_LOT_AISLE, [taxi_c, pole_c])
	_build_taxi_stand(taxi_c, ax, f)
	# Pentin pakettiauton paikka (#299, rikos/pentti.gd): parkin toiseksi kaukaisin ruutu (_lot_build jättää 4. ruudusta
	# alkaen tyhjiksi), nokka ajokaistalle (+f). pentti_yaw = auton rotation.y (keula -Z).
	var pq: Vector2 = q.call(lot_u0 + (lot_nb - 1.5) * LOT_BAY_W, ZABUKI_LOT_V0 + LOT_BAY_D / 2.0)
	pentti_spot = Vector3(pq.x, h(pq.x, pq.y), pq.y)
	pentti_yaw = atan2(-f.x, -f.y)
	var lot_u1 := lot_u0 + lot_nb * LOT_BAY_W
	var lot := PackedVector2Array([q.call(lot_u0, ZABUKI_LOT_V0), q.call(lot_u1, ZABUKI_LOT_V0),
		q.call(lot_u1, ZABUKI_LOT_V0 + LOT_BAY_D + ZABUKI_LOT_AISLE), q.call(lot_u0, ZABUKI_LOT_V0 + LOT_BAY_D + ZABUKI_LOT_AISLE)])
	for poly in rects:
		var arr: Array = []
		for pt in poly:
			arr.append([pt.x, pt.y])
		data.parkings.append(arr)
	# Puut pois pihan, parkin ja liittymien ympäriltä.
	if not _tree_clear.is_empty():
		var keep := _drive
		_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
		for poly in rects + [lot]:
			_drive_poly(poly, 2.0)
		_tree_clear = _drive
		_drive = keep


## Liittymä: asfalttikaista pisteestä a (pihalla) lähimmän tien (nimi) asfaltin reunaan, leveys w. Palauttaa kaistan
## nelikulmion (ajoalue). Kaista päättyy asfaltin reunan sisäpuolelle (0,3 m limitys), joten saumaa ei jää.
## Nimetty tie yli ROAD_LINK_MAX m päässä tai puuttuu (1:1-datassa ei ole Torintietä): lähin ajotie (ei kevyen liikenteen
## väylä); jos sitäkään ei ole, liittymää ei tehdä (tyhjä).
const ROAD_LINK_MAX := 30.0
const ROAD_LINK_FOOT := ["footway", "path", "cycleway", "pedestrian", "steps", "bridleway"]


func _road_link(st: SurfaceTool, a: Vector2, road_name: String, w: float) -> PackedVector2Array:
	var best := Vector2.INF
	for any in [false, true]:
		for r in data.side_roads:
			if r.kind == "rail" or (r.name != road_name if not any else str(r.get("hw", "")) in ROAD_LINK_FOOT):
				continue
			for k in r.pts.size() - 1:
				var p := Geometry2D.get_closest_point_to_segment(a, Vector2(r.pts[k][0], r.pts[k][1]), Vector2(r.pts[k + 1][0], r.pts[k + 1][1]))
				if best == Vector2.INF or p.distance_to(a) < best.distance_to(a):
					best = p
		if best != Vector2.INF and best.distance_to(a) <= ROAD_LINK_MAX:
			break
		best = Vector2.INF
	if best == Vector2.INF or best.distance_to(a) < 0.5:
		return PackedVector2Array()
	var n := (a - best).normalized()
	var b := best + n * (ROAD_HALF - 0.3)
	_ribbon(st, PackedVector2Array([a, b]), w / 2.0, LIFT_ASPHALT)
	var s := n.orthogonal() * (w / 2.0)
	return PackedVector2Array([a + s, b + s, b - s, a - s])


## Zabuki on matkakeskuksen sisällä, tiskiluukku rakennuksen päätyseinässä (+u-pää, ulospäin _zabuki_face): valoisa luukku,
## teräksinen tiski, punakeltainen markiisi, kyltit ja baarijakkarat luukun edessä. Rakennuksen oma törmäys riittää.
## Paikallinen kehys: c = päätyseinän pinta luukun kohdalla, v = ulospäin seinästä (vanhan kioskin edusta oli v 2, joten luvut ovat v - 2).
func _build_zabuki() -> void:
	var f := _zabuki_face
	var ax := Vector2(-f.y, f.x)
	var c := Vector2(_zabuki.x, _zabuki.z) - f * 2.0  # vanhan kioskin keskipiste: sen etuseinä (v 2) osuu matkakeskuksen päätyyn
	var base := INF
	for u in [-4.5, 4.5]:
		for v in [-3.0, 3.0]:
			var q: Vector2 = c + ax * u + f * v
			base = minf(base, h(q.x, q.y))
	base -= 0.2
	var yaw := atan2(f.x, f.y)
	var deg := rad_to_deg(yaw)
	var at := func(u: float, v: float, y: float) -> Vector3:
		var q := c + ax * u + f * v
		return Vector3(q.x, base + y, q.y)
	var wall := Color(0.14, 0.14, 0.16)
	var red := Color(0.72, 0.08, 0.06)
	var yel := Color(1.0, 0.78, 0.1)
	var steel := Color(0.7, 0.72, 0.74)
	# Tummennettu luukun kehys seinässä ja valokyltti sen yläpuolella (runko on matkakeskus).
	B.mesh(self, B.boxm(Vector3(6.6, 2.0, 0.05)), at.call(-0.6, 2.01, 1.85), wall, Vector3(0, deg, 0))
	var logo := Kyltit.valolaatikko(self, "ZABUKI", red, yel, {"font": 104, "fontti": "cooper", "syv": 0.16, "kehys": Color(0.3, 0.02, 0.02)})
	Kyltit.skaalaa(logo, 0.9)
	logo.position = at.call(0, 2.08, 3.62)  # markiisin (3,2 m) ja katon otsalaudan (4,1 m) väliin
	logo.rotation.y = yaw
	# Tiskiluukku: valoisa aukko, teräksinen tiski ja markiisi.
	B.mesh(self, B.boxm(Vector3(5.6, 1.3, 0.06)), at.call(-0.6, 2.0, 1.85), Color(1.0, 0.86, 0.55), Vector3(0, deg, 0)).material_override = 		B.unshaded(Color(1.0, 0.86, 0.55))
	B.mesh(self, B.boxm(Vector3(6.0, 0.08, 0.7)), at.call(-0.6, 2.25, 1.12), steel, Vector3(0, deg, 0))
	B.mesh(self, B.boxm(Vector3(6.0, 1.08, 0.12)), at.call(-0.6, 2.05, 0.54), Color(0.2, 0.2, 0.22), Vector3(0, deg, 0))
	for k in 6:
		B.mesh(self, B.boxm(Vector3(1.0, 0.08, 1.4)), at.call(-3.1 + k, 2.7, 2.9), red if k % 2 == 0 else yel,
			Vector3(-18.0, deg, 0))
	B.kamerakatto(self, Vector3(6.0, 0.08, 1.4), at.call(-0.6, 2.7, 2.9), Vector3(deg_to_rad(-18.0), deg_to_rad(deg), 0))
	var menu := B.sign_plate(self, "BURGERIT · OLUT", Color(0.08, 0.08, 0.08), yel, 0.32, 40, Color(0.9, 0.7, 0.1), "cooper", {"yksi": true})
	menu.position = at.call(3.82, 2.09, 2.1)
	menu.rotation.y = yaw
	# Hampurilainen kyltissä: sämpylä, pihvi ja juusto.
	var bun := Color(0.85, 0.55, 0.22)
	B.mesh(self, B.cyl(0.32, 0.36, 0.16, 16), at.call(3.82, 2.15, 2.85), bun)
	B.mesh(self, B.cyl(0.37, 0.37, 0.08, 16), at.call(3.82, 2.15, 2.73), Color(0.35, 0.18, 0.1))
	B.mesh(self, B.boxm(Vector3(0.62, 0.03, 0.62)), at.call(3.82, 2.15, 2.78), yel, Vector3(0, deg + 45.0, 0))
	B.mesh(self, B.cyl(0.36, 0.33, 0.12, 16), at.call(3.82, 2.15, 2.63), bun)
	# Baarijakkarat tiskin edessä ja kaksi seisomapöytää.
	for k in 5:
		var sp: Vector3 = at.call(-3.0 + k * 1.2, 2.85, 0.0)
		B.mesh(self, B.cyl(0.03, 0.03, 0.75, 6), sp + Vector3(0, 0.37, 0), steel)
		B.mesh(self, B.cyl(0.2, 0.2, 0.07, 12), sp + Vector3(0, 0.78, 0), red)
	for u in [-5.2, 4.2]:  # seisomapöydät luukun sivuilla, mopolle jää tilaa luukun eteen
		var tp: Vector3 = at.call(u, 6.0, 0.0)
		B.mesh(self, B.cyl(0.05, 0.05, 1.05, 8), tp + Vector3(0, 0.52, 0), steel)
		B.mesh(self, B.cyl(0.4, 0.4, 0.04, 14), tp + Vector3(0, 1.06, 0), Color(0.85, 0.85, 0.82))
	var front: Vector3 = at.call(-0.6, 6.0, 0.0)  # 4 m seinästä: mopo mahtuu kääntymään rakennuksen kulman ympäri
	front.y = h(front.x, front.z)
	# Taitettava klaffipöytä nojaa matkakeskuksen päätyseinään luukun vieressä, näkyvillä (main.gd _klaffi_found poimii; huumeiden jatkaminen, klaffipoyta.gd).
	var kq := c + ax * -4.6 + f * 2.35  # luukun itäpuolella (tulosuunnasta), seinää vasten
	klaffi_prop = Node3D.new()
	klaffi_prop.position = Vector3(kq.x, h(kq.x, kq.y), kq.y)
	klaffi_prop.rotation.y = yaw
	add_child(klaffi_prop)
	# Sama retkipöytä kuin pelissä, salkuksi taitettuna: pystyssä pitkällä sivullaan kahva ylhäällä, yläreuna seinässä.
	var salkku := Node3D.new()
	salkku.position = Vector3(0, 0.0, -0.35 + 0.425 * sin(KLAFFI_NOJA) + 0.004)  # seinä on 0,35 m paikan takana
	salkku.rotation.x = -KLAFFI_NOJA
	klaffi_prop.add_child(salkku)
	var poyta := Retkipoyta.rakenna(salkku)
	Retkipoyta.avaa(poyta, 0.0)
	(poyta.juuri as Node3D).transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(1, 0, 0)), Vector3(0, -Retkipoyta.KOKO.y, Retkipoyta.KOKO.y + 0.001))
	# Pahvilappu ulommassa levyssä: salkku erottuu varjoisasta seinästä.
	var lappu := B.sign_plate(salkku, "SAA OTTAA", Color(0.80, 0.68, 0.48), Color(0.10, 0.09, 0.10), 0.2, 40, Color(0.62, 0.50, 0.33), "tussi",
		{"yksi": true, "laji": Kyltit.PAPERI, "ruuvit": 0.0, "paksuus": 0.016, "kuluma": 0.5})
	Kyltit.skaalaa(lappu, 0.25)
	lappu.position = Vector3(-0.10, 0.115, Retkipoyta.KOKO.y * 2.0 + 0.003)
	lappu.rotation.z = 0.06
	doors.append({"id": "klaffipoyta", "pos": Vector3(kq.x, h(kq.x, kq.y), kq.y) + Vector3(f.x, 0, f.y) * 3.8, "out": Vector3(f.x, 0, f.y), "r": 3.5,
		"walk": true, "hint": "klaffipöydälle", "text": "Poimi taitettava klaffipöytä Zabukin luukun vierestä"})
	doors.append({"id": "zabuki", "pos": front, "out": Vector3(f.x, 0, f.y), "hint": "Zabukin tiskille (olut ja hampurilaiset)"})
	_build_race_crew(front, Vector3(f.x, 0, f.y))


## Lavan portti: lippu ostetaan portilla (main.gd ovi "portti"), portsari kiertää pihaa (portsari.gd) ja portin
## aukossa on näkymätön este, joka avataan leimalla (open_gate). Pihan teinit ryyppäävät parkkipaikan laidalla.
var gate_out := Vector3.ZERO  # portin edusta ulkona (lipunosto, ulos heitetty)
var gate_in := Vector3.ZERO
var portsari_path: Array[Vector3] = []
var yard_teens_pos := Vector3.ZERO
var yard_teens: Array[Node3D] = []  # pihan kolme teiniä (uintikilpailussa rannalla ja laiturilla)
var yard_root: Node3D  # teinien paikka pihalla: räkäleima (rakaleima_game.gd) pelataan tämän lapsena
var _gate_block: CollisionShape3D
var _yard_lines: Array = []  # [rajaviivan piste, sisäänpäin osoittava normaali] aidan pätkittäin


func _build_lava_gate(lv: Dictionary) -> void:
	var pts: Array = lv.get("fence", [])
	if pts.size() < 2 or lv.get("gate") == null:
		return
	var lc := Vector2(lv.x, lv.z)
	for k in pts.size() - 1:
		var a := Vector2(pts[k][0], pts[k][1])
		var b := Vector2(pts[k + 1][0], pts[k + 1][1])
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		if n.dot(lc - a) < 0.0:
			n = -n
		_yard_lines.append([a, n])
	var g := Vector2(lv.gate[0], lv.gate[1])
	var gd := (Vector2(pts[1][0], pts[1][1]) - Vector2(pts[0][0], pts[0][1])).normalized()
	var inward: Vector2 = _yard_lines[0][1]
	var go := g - inward * 3.0
	var gi := g + inward * 3.0
	gate_out = Vector3(go.x, h(go.x, go.y), go.y)
	gate_in = Vector3(gi.x, h(gi.x, gi.y), gi.y)
	var body := StaticBody3D.new()
	body.position = Vector3(g.x, h(g.x, g.y), g.y)
	body.rotation.y = atan2(gd.x, gd.y)
	add_child(body)
	_gate_block = B.box_shape(Vector3(0.4, 3.0, float(lv.get("gate_w", 6.0))), Vector3(0, 1.5, 0))
	body.add_child(_gate_block)
	doors.append({"id": "portti", "pos": gate_out, "out": Vector3(-inward.x, 0, -inward.y), "r": 5.5, "hint": "portille",
		"text": "Oulujärven lava: lippu portilla"})
	# Portsarin kierros: portilta koppien välistä lavan ovelle, pihan länsipäähän ja takaisin.
	var vali: Vector2 = (LavanTalo.KOJUT[0] + LavanTalo.KOJUT[1]) / 2.0
	var ovi := lava_kartalle(LavanTalo.OVI.x, LavanTalo.OVI.y - 5.0)
	var route: Array[Vector2] = [gi + inward * 2.0, vali + Vector2(0, -6.0), vali + Vector2(0, 5.0), ovi, lava_kartalle(-9.0, -31.0),
		lava_kartalle(3.0, -33.0), vali + Vector2(0, 5.0), vali + Vector2(0, -6.0)]
	for q in route:
		if in_lava_yard(Vector3(q.x, 0, q.y)) and not wet(q.x, q.y, 0.3):
			portsari_path.append(Vector3(q.x, h(q.x, q.y), q.y))
	# Teinit sorapihan länsilaidalla: mopot, pullot ja kasettisoitin, nojailevat ja istuvat kivellä.
	var tp := lava_kartalle(-17.5, -34.5)
	var lavalle := (lc - tp).normalized()
	yard_teens_pos = Vector3(tp.x, h(tp.x, tp.y), tp.y)
	_build_yard_teens(tp, lavalle)
	doors.append({"id": "pihanuoret", "pos": yard_teens_pos, "out": Vector3(lavalle.x, 0, lavalle.y), "r": 5.0, "walk": true, "hint": "teineille",
		"text": "Teinit lavan pihalla: juttele"})


## Kokon paikka aidan ulkopuolen rannassa: tasaisin kuiva kohta, jossa ei ole puita kokon eikä juhlaväen kohdalla ja josta
## on lyhyt matka veteen (V-750: kiinteä paikka oli rantatörmän reunalla, ja puolet tolpista roikkui ilmassa).
func _kokon_paikka(shore: Vector2, dir: Vector2, nrm: Vector2) -> Vector2:
	var paras := INF
	var tulos := Vector2.INF
	for o in range(8, 31):
		for s in range(1, 21):
			var c := shore + nrm * o + dir * s
			var alin := INF
			var ylin := -INF
			var kuiva := true
			for k in 12:
				var u := Vector2.from_angle(TAU * k / 12.0)
				if wet(c.x + u.x * 4.6, c.y + u.y * 4.6, 0.2):
					kuiva = false
					break
				for r: float in [1.6, 4.4]:
					var y := h(c.x + u.x * r, c.y + u.y * r)
					alin = minf(alin, y)
					ylin = maxf(ylin, y)
			if not kuiva:
				continue
			var hinta := (ylin - alin) * 10.0 + absf(o - 14.0) * 0.12 + s * 0.12
			if forest != null:
				hinta += 3.0 * forest.trunks_local(forest.transform.affine_inverse() * Vector3(c.x, ylin, c.y), 5.0).size()
			if hinta < paras:
				paras = hinta
				tulos = c
	return tulos


## Kokko: koivuhalkojen ja risujen pino kartioksi, liekit, valo ja kipinät sekä juhlaväki ympärillä (piilossa, kunnes
## main.gd sytyttää). face = kohti järveä.
func _build_kokko(c: Vector2, face: Vector2) -> void:
	kokko_pos = Vector3(c.x, h(c.x, c.y), c.y)
	_kokko = Node3D.new()
	_kokko.position = kokko_pos
	add_child(_kokko)
	_kokko.visible = false
	preload("res://scripts/pihaesineet.gd").kokko(_kokko, func(a: float, r: float) -> float: return h(c.x + cos(a) * r, c.y + sin(a) * r) - kokko_pos.y)
	# Törmäys vain, kun kokko on koossa (set_kokko): kävellä ei pääse tolppien läpi, ja kamera jää kokon tälle puolelle (V-750).
	_kokko_este = StaticBody3D.new()
	_kokko.add_child(_kokko_este)
	var kartio := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.45
	cy.height = 9.0  # korkea: myös liekkien ja savun yläpuoli on kameralta kielletty
	kartio.shape = cy
	kartio.position.y = 4.5
	kartio.disabled = true
	_kokko_este.add_child(kartio)
	_kokko_fire = Node3D.new()
	_kokko.add_child(_kokko_fire)
	# Liekki hiukkasista: iso punaoranssi lieska ja kirkas keltainen ydin, pehmeät täplät summautuvat toisiinsa.
	for o: Array in [[110, 0.85, 1.5, 3.4, Color(1.0, 0.42, 0.08, 0.5), 0.6], [70, 0.45, 1.05, 2.6, Color(1.0, 0.78, 0.3, 0.55), 0.9]]:
		var fl := CPUParticles3D.new()
		fl.amount = o[0]
		fl.lifetime = 1.15
		fl.preprocess = 1.2
		fl.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		fl.emission_sphere_radius = o[1]
		fl.position = Vector3(0, o[5], 0)
		fl.direction = Vector3.UP
		fl.spread = 6.0
		fl.initial_velocity_min = float(o[3]) * 0.6
		fl.initial_velocity_max = o[3]
		fl.gravity = Vector3(0, 1.2, 0)
		fl.linear_accel_min = 0.0
		fl.radial_accel_min = -1.6  # lieska suippenee ylöspäin
		fl.radial_accel_max = -0.8
		var koko := Curve.new()
		koko.add_point(Vector2(0.0, 0.55))
		koko.add_point(Vector2(0.2, 1.0))
		koko.add_point(Vector2(1.0, 0.12))
		fl.scale_amount_curve = koko
		fl.scale_amount_min = 0.6
		fl.scale_amount_max = 1.1
		var savy := Gradient.new()
		savy.set_color(0, Color(1.0, 0.9, 0.7, 0.0))
		savy.add_point(0.12, Color(1, 1, 1, 1))
		savy.add_point(0.6, Color(1.0, 0.55, 0.4, 0.8))
		savy.set_color(savy.get_point_count() - 1, Color(0.7, 0.12, 0.05, 0.0))
		fl.color_ramp = savy
		var q := QuadMesh.new()
		q.size = Vector2(o[2], float(o[2]) * 1.35)
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		fm.billboard_keep_scale = true
		fm.vertex_color_use_as_albedo = true
		fm.albedo_color = o[4]
		var gt := GradientTexture2D.new()
		gt.gradient = Gradient.new()
		gt.gradient.set_color(0, Color.WHITE)
		gt.gradient.set_color(1, Color(1, 1, 1, 0))
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		fm.albedo_texture = gt
		q.material = fm
		fl.mesh = q
		_kokko_fire.add_child(fl)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.55, 0.2)
	li.light_energy = 4.0
	li.omni_range = 22.0
	li.position = Vector3(0, 3.0, 0)
	_kokko_fire.add_child(li)
	var sparks := CPUParticles3D.new()
	sparks.amount = 60
	sparks.lifetime = 2.5
	sparks.position = Vector3(0, 3.0, 0)
	sparks.direction = Vector3.UP
	sparks.spread = 25.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 4.5
	sparks.gravity = Vector3(0, 0.5, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	sm.material = B.unshaded(Color(1.0, 0.7, 0.2))
	sparks.mesh = sm
	_kokko_fire.add_child(sparks)
	_kokko_people = Node3D.new()
	_kokko.add_child(_kokko_people)
	var looks := [
		{"shirt": Color(0.9, 0.9, 0.85), "pants": Color(0.25, 0.3, 0.45), "hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.4, 0.3), "height": 1.8,
			"shoe": "lenkkari"},
		{"model": "female", "shirt": Color(0.95, 0.85, 0.9), "pants": Color(0.3, 0.5, 0.35), "hair": "Hair_Long", "hair_color": Color(0.85, 0.7, 0.4),
			"height": 1.66, "shoe": "sandaali"},
		{"shirt": Color(0.2, 0.4, 0.25), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buzzed", "beard": true, "hair_color": Color(0.4, 0.3, 0.2),
			"height": 1.76, "belly": 0.4, "shoe": "kavelykenka"},
		{"model": "female", "shirt": Color(0.7, 0.2, 0.25), "pants": Color(0.15, 0.15, 0.2), "hair": "Hair_Buns", "hair_color": Color(0.6, 0.55, 0.5),
			"height": 1.62, "shoe": "kavelykenka"},
	]
	for i in looks.size():
		var a := PI * 0.25 + i * 0.5 + atan2(-face.y, -face.x)  # rannan puolelle, kasvot kokolle
		var ch := Looks.make(_kokko_people, looks[i])
		ch.position = Vector3(cos(a) * 4.2, 0, sin(a) * 4.2)
		ch.position.y = h(c.x + ch.position.x, c.y + ch.position.z) - kokko_pos.y
		ch.rotation.y = B.yaw_to(-Vector3(cos(a), 0, sin(a)))
		ch.play("Idle_Talking" if i % 2 == 0 else "Idle", 0.0)


## Kokko näkyviin juhannuksena (pile) ja tuleen (lit).
## Veturitallin elokuvapäivien banderolli näkyviin, kun Valentin Vaala -päivät ovat (main.gd _vvaala_paiva).
func set_festari(on: bool) -> void:
	if veturitalli_banner != null:
		veturitalli_banner.visible = on


func set_kokko(pile: bool, lit: bool) -> void:
	if _kokko == null:
		return
	_kokko.visible = pile
	(_kokko_este.get_child(0) as CollisionShape3D).disabled = not pile
	_kokko_fire.visible = lit
	_kokko_people.visible = lit


## Saako kohdassa kahlata (lavan aidan vesipään ympäri pummilla).
func can_wade(x: float, z: float) -> bool:
	return _wade_c != Vector2.INF and Vector2(x, z).distance_to(_wade_c) < _wade_r


## Onko kohta lavan aidan sisäpuolella (kaikkien aidan pätkien lavan puolella).
func in_lava_yard(p: Vector3) -> bool:
	if _yard_lines.is_empty():
		return false
	for ln in _yard_lines:
		if (Vector2(p.x, p.z) - (ln[0] as Vector2)).dot(ln[1]) < 0.0:
			return false
	return true


## Portin este pois (leima tai pummi pihalla) tai takaisin (heitetty ulos, uusi päivä).
func open_gate(on: bool) -> void:
	if _gate_block != null:
		_gate_block.set_deferred("disabled", on)


## Porukan juomat maassa: [laji, paikka root-avaruudessa (x, z), kyljellään]. Pohja on maan pinnalla (h), ei rootin tasolla.
func _porukan_juomat(root: Node3D, lista: Array) -> void:
	for i in lista.size():
		var q: Array = lista[i]
		var kaatunut: bool = q.size() > 2
		var n := Juomat.tee(q[0], {"auki": true, "taso": 0.0 if kaatunut else 0.7 - 0.15 * (i % 4), "seg": 20, "etaisyys": 45.0})
		var w: Vector3 = root.position + root.basis * Vector3(q[1].x, 0, q[1].y)
		var p := Vector3(q[1].x, h(w.x, w.z) - root.position.y, q[1].y)
		n.transform = Juomat.maassa(Juomat.muoto(q[0]), p, 0.6 + i * 1.7, 1.5) if kaatunut else Juomat.pysty(p, 0.4 + i * 1.3)
		root.add_child(n)


## Maan korkeus pystyssä olevan solmun (tämän solmun lapsi) omissa koordinaateissa paikan p kohdalla.
func _maa_y(solmu: Node3D, p: Vector3) -> float:
	var w := solmu.position + solmu.basis * Vector3(p.x, 0, p.z)
	return h(w.x, w.z) - solmu.position.y


func _build_yard_teens(c: Vector2, face: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(c.x, h(c.x, c.y), c.y)
	root.rotation.y = atan2(face.x, face.y)
	add_child(root)
	yard_root = root
	var Mopo := load("res://scripts/mopo.gd")
	var mopot: Array[Node3D] = []
	for k in 2:
		var mp := Node3D.new()
		mopot.append(mp)
		mp.position = Vector3(-1.6 + k * 3.4, 0, -1.4)
		mp.rotation.y = 0.4 - k * 0.9
		root.add_child(mp)
		Mopo.build_model(mp, ["sportti", "krossi"][k], [Color(0.12, 0.3, 0.72), Color(0.32, 0.66, 0.12)][k], {"tuki": true})
	var kivi := Node3D.new()  # istumakivi maan pinnalla (piha viettää)
	kivi.position = Vector3(0.4, 0, 0.6)
	kivi.position.y = _maa_y(root, kivi.position) - 0.04
	kivi.rotation.y = 0.5
	Pihaesineet.luonnonkivi(kivi, 0.52, 4, 0.35)
	root.add_child(kivi)
	var looks := [
		{"shirt": Color(0.75, 0.75, 0.78), "pants": Color(0.25, 0.32, 0.5), "shoes": Color(0.9, 0.9, 0.9), "hair": "Hair_Buzzed",
			"hair_color": Color(0.85, 0.75, 0.5), "height": 1.74, "bulk": -0.6, "tracksuit": {"a": Color(0.1, 0.5, 0.3), "b": Color(0.85, 0.85, 0.85)}},
		{"model": "female", "shirt": Color(0.9, 0.85, 0.3), "pants": Color(0.12, 0.12, 0.15), "shoes": Color(0.15, 0.15, 0.15), "shoe": "lenkkari", "hair": "Hair_Long",
			"hair_color": Color(0.3, 0.18, 0.1), "height": 1.63, "bulk": -0.6},
		{"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.3, 0.3, 0.33), "shoes": Color(0.2, 0.2, 0.2), "shoe": "lenkkari", "hair": "Hair_SimpleParted",
			"hair_color": Color(0.12, 0.1, 0.08), "height": 1.8, "bulk": -0.7},
	]
	# Sami seisoo vihreän mopon oikealla puolella juttelemassa Markolle, Minna istuu kivellä heihin päin.
	var spots := [[Vector3(2.85, 0, -1.0), "Idle_Talking", Vector3(-1, 0, -0.5)], [Vector3(0.4, 0, 0.6), "Sitting_Talking", Vector3(0.55, 0, -1)]]
	for i in looks.size():
		var ch: Node3D
		if i == 2:  # Marko istuu vihreän mopon selässä kädet tangolla: hänen kädestään kopioidaan leima
			ch = Looks.make(mopot[1], looks[i])
			Looks.add_cap(ch)
			Mopo.istu(ch, "krossi", 0.36)
			load("res://scripts/mopo_malli.gd").kaanna(mopot[1], 0.0)  # tanko suorassa: kumpikin käsi yltää kahvaan
			ch.set_override("neck_01", Vector3.UP, -0.6)  # katsoo Samia
			Mopo.pose_rider.call_deferred(ch)
		else:
			ch = Looks.make(root, looks[i])
			ch.position = spots[i][0]
			ch.rotation.y = B.yaw_to(spots[i][2])
			ch.play(spots[i][1], 0.0)
			if i == 1:  # Minna istuu kiven etureunalla, kengät maassa
				var eteen: Vector3 = (spots[i][2] as Vector3).normalized()
				var jalat := _maa_y(root, kivi.position + eteen * 0.55)
				Pose.istu_pinnalle(ch, kivi, Vector2(kivi.position.x + eteen.x * 0.1, kivi.position.z + eteen.z * 0.1), eteen, jalat)
			else:
				ch.position.y = _maa_y(root, ch.position)
		ch.set_meta("nimi", ["Sami", "Minna", "Marko"][i])
		party_people.append(ch)
		yard_teens.append(ch)
	_porukan_juomat(root, [["pullo:koffi", Vector2(-0.5, 1.0)], ["pullo:kontio", Vector2(0.9, 1.1)], ["viina:kossu", Vector2(1.8, 0.7), true],
		["tolkki:lonkero", Vector2(-1.3, 0.9), true]])
	var bb := Mankka.mankka()  # maassa kiven vieressä, etu porukkaan päin
	bb.position = Vector3(-0.45, 0, 0.35)
	bb.position.y = _maa_y(root, bb.position)
	bb.rotation.y = PI - 0.5
	root.add_child(bb)
	var mus := AudioStreamPlayer3D.new()
	var st90: AudioStream = load("res://scripts/headphones.gd").random_90s()
	if st90 != null:
		mus.stream = st90
		mus.bus = "Music"
		mus.volume_db = -14.0
		mus.unit_size = 3.0
		mus.max_distance = 28.0
		mus.autoplay = true
		bb.add_child(mus)
	var body := StaticBody3D.new()
	root.add_child(body)
	body.add_child(B.box_shape(Vector3(1.0, 0.5, 1.0), Vector3(0.4, 0.25, 0.6)))


## Mopopojat Zabukin pihassa (kiihdytyskisan haastajat, mopo_race.gd): kaksi mopoa ja kaksi poikaa nojailemassa.
var race_spot := Vector3.ZERO


func _build_race_crew(front: Vector3, out: Vector3) -> void:
	var side := out.cross(Vector3.UP)
	var c := front + side * 7.0 + out * 1.5
	c.y = h(c.x, c.z)
	race_spot = c
	var Mopo := load("res://scripts/mopo.gd")
	for k in 2:
		var mp := Node3D.new()
		mp.position = c + side * (k * 1.6 - 0.8) + out * 1.2
		mp.position.y = h(mp.position.x, mp.position.z)
		mp.rotation.y = atan2(-out.x, -out.z) + 0.25 - k * 0.5
		add_child(mp)
		Mopo.build_model(mp, ["sportti", "krossi"][k], [Color(0.75, 0.1, 0.07), Color(0.85, 0.72, 0.08)][k], {"tuki": true})  # samat kuin kisassa (main.gd)
	var looks: Array = (load("res://scripts/mopo_race.gd").VASTUSTAJAT as Dictionary).values()  # Tunturi-Jani, Pakoputki-Pete
	for k in 2:
		var ch := Looks.make(self, looks[k])
		ch.position = c + side * (k * 2.4 - 1.2) - out * 0.4
		ch.position.y = h(ch.position.x, ch.position.z)
		ch.rotation.y = B.yaw_to(out + side * (0.4 - k * 0.8))
		ch.play("Idle_Talking" if k == 0 else "Idle", 0.0)
		if k == 1:
			Looks.add_cap(ch)
	doors.append({"id": "kiihdytys", "pos": c, "out": out, "r": 5.0, "hint": "kiihdytykseen",
		"text": "Mopopojat: kiihdytyskisa Vaalantiellä"})


## Kiihdytysrata: Vaalantien suorin 170 m pätkä Zabukin lähellä (ei siltaa eikä soraa), keskiviiva maastossa.
func race_track(length := 170.0) -> Array[Vector3]:
	var best: Array[Vector3] = []
	var best_dev := INF
	var near := Vector2(race_spot.x, race_spot.z)
	for i in range(1, road.size() - 2, 2):
		if Vector2(road[i][0], road[i][2]).distance_to(near) > 700.0:
			continue
		var pts: Array[Vector3] = [road_pos(i)]
		var dist := 0.0
		var ok := true
		var j := i
		while dist < length and j < road.size() - 1:
			j += 1
			if road[j][5] or road[j][6]:
				ok = false
				break
			dist += road_pos(j - 1).distance_to(road_pos(j))
			pts.append(road_pos(j))
		if not ok or dist < length:
			continue
		var a := Vector2(pts[0].x, pts[0].z)
		var b := Vector2(pts[-1].x, pts[-1].z)
		var dev := 0.0
		for q in pts:
			dev = maxf(dev, Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), a, b).distance_to(Vector2(q.x, q.z)))
		dev += Vector2(pts[0].x, pts[0].z).distance_to(near) * 0.004  # lähempää parempi
		if dev < best_dev:
			best_dev = dev
			best = pts
	return best


## Torin laidan keltainen talo (GASTHAUS_ID, katukuva heinäkuu 2009): pihan puoleisen pitkän sivun keskellä
## harjakattoinen kuisti (punainen peltikatto, valkoiset pilarit ja räystäslauta), lasitettu pariovi sivuikkunoineen,
## portaat ja vasemmalla luiska punaisin putkikaitein. Piha leivottu (tie.json), ajoyhteys _gasthaus_yard.
func _tori_talo_front(obb: Dictionary, base: float, top: float) -> void:
	var c: Vector2 = obb.center
	var side := _gasthaus_side(obb)
	var hy: float = (obb.size as Vector2).y / 2.0
	var yaw := atan2(side.x, side.y)
	var dx := Vector2(cos(yaw), -sin(yaw))  # tieltä katsoen vasemmalle
	var rot := Vector3(0, rad_to_deg(yaw), 0)
	var sp := c + side * hy
	var y0 := base + 0.3
	var at := func(u: float, y: float, v: float) -> Vector3:
		var q := sp + dx * u + side * v
		return Vector3(q.x, y0 + y, q.y)
	var white := Color(0.95, 0.95, 0.92)
	var yellow := Color(0.88, 0.72, 0.36)
	var red := Color(0.62, 0.22, 0.22)
	var pu := -1.0  # kuisti hieman keskeltä oikealle tieltä katsoen (kuva): u < 0 = oikealle
	# kuisti: lattia, sivuseinät (keltaiset), pilarit ja harjakatto 2,6 m leveä, 1,8 m syvä
	B.mesh(self, B.boxm(Vector3(2.8, 0.25, 1.9)), at.call(pu, -0.15, 0.95), Color(0.6, 0.59, 0.56), rot)
	for e in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.12, 2.6, 1.8)), at.call(pu + e * 1.3, 1.3, 0.9), yellow, rot)
		B.mesh(self, B.boxm(Vector3(0.14, 2.6, 0.14)), at.call(pu + e * 1.3, 1.3, 1.8), white, rot)
	for e in [-1.0, 1.0]:  # harjakatto kahtena lappeena (harja kohtisuoraan seinään)
		var r := Vector3(0, rad_to_deg(yaw), e * 28.0)
		B.mesh(self, B.boxm(Vector3(1.75, 0.08, 2.3)), at.call(pu + e * 0.75, 3.02, 1.05), red, r)
	# päätykolmio: kolmisivuinen lieriö (kärki ylös), leveys 2,6 m, nousu 0,7 m, kuistin syvyys 1,8 m
	var tri := CylinderMesh.new()
	tri.top_radius = 1.0
	tri.bottom_radius = 1.0
	tri.height = 1.0
	tri.radial_segments = 3
	tri.rings = 0
	var gable := B.mesh(self, tri, at.call(pu, 2.6 + 0.233, 0.95), yellow, rot + Vector3(-90.0, 0, 0))
	gable.scale = Vector3(1.5, 1.8, 0.467)
	B.mesh(self, B.boxm(Vector3(2.9, 0.12, 0.08)), at.call(pu, 2.6, 1.86), white, rot)  # räystäslauta
	# pariovi lasiruutuineen ja sivuikkunat
	B.mesh(self, B.boxm(Vector3(1.7, 2.2, 0.06)), at.call(pu, 1.1, 0.04), white, rot)
	for e in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.62, 1.2, 0.04)), at.call(pu + e * 0.36, 1.35, 0.08), Color(0.3, 0.36, 0.4), rot)
		B.mesh(self, B.boxm(Vector3(0.35, 1.1, 0.04)), at.call(pu + e * 1.05, 1.5, 0.06), Color(0.3, 0.36, 0.4), rot)
	# portaat ja luiska vasemmalle (tieltä katsoen) punaisin kaitein
	for st in 2:
		B.mesh(self, B.boxm(Vector3(1.8, 0.17, 0.4)), at.call(pu, -0.3 - st * 0.17, 1.95 + st * 0.4), Color(0.62, 0.61, 0.58), rot)
	var ramp_u := pu + 4.4
	var ramp := B.mesh(self, B.boxm(Vector3(5.0, 0.1, 1.2)), at.call(ramp_u, -0.35, 1.0), Color(0.5, 0.45, 0.38), rot + Vector3(0, 0, -4.0))
	ramp.name = "Luiska"
	for e in [-0.6, 0.6]:  # luiska seinän vieressä (kuva), kaiteet molemmin puolin
		B.mesh(self, B.boxm(Vector3(5.2, 0.05, 0.05)), at.call(ramp_u, 0.55, 1.0 + e), red, rot + Vector3(0, 0, -4.0))
		for k in 6:
			B.mesh(self, B.boxm(Vector3(0.05, 0.9, 0.05)), at.call(ramp_u - 2.5 + k * 1.0, 0.1 + k * 0.07, 1.0 + e), red, rot)
	var dq := sp + dx * pu + side * 0.05
	# Piha (kuva): sorapiha julkisivun levyltä ja soratie tielle, pihan reunassa kivikasa.
	var Lt: float = (obb.size as Vector2).x
	_drop_lots(sp, dx, side, -Lt / 2.0 - 5.0, Lt / 2.0 + 5.0, 25.0)  # OSM:n asfalttiparkki pois: kuvassa sorapiha
	_lot_poly(_lot_rect(sp, dx, side, -Lt / 2.0, Lt / 2.0, 0.3, 9.0), true)
	_gasthaus_yard(dq, side, true)
	for k in 9:
		var ku := -Lt / 2.0 + 2.0 + float(k % 3) * 0.7 + (0.3 if k >= 6 else 0.0)
		var kv := 9.6 + float(k / 3) * 0.5
		var r := 0.45 - float(k / 6) * 0.1
		var q := sp + dx * ku + side * kv
		B.kivi(self, k, r, Vector3(q.x, h(q.x, q.y) + r * 0.6 + (0.5 if k >= 6 else 0.0), q.y), Vector3(1.2, 0.85, 1.05), 0.5 - 0.05 * (k % 3))


## Talon piha: asfalttinauha oven edestä päätielle (ajoalue), puut pois pihalta ja oven edestä (torin talo, kirppis).
func _gasthaus_yard(dq: Vector2, side: Vector2, sora := false) -> void:
	var ni: Array = nearest(Vector3(dq.x, 0, dq.y))
	if ni[0] < 0:
		return
	var rp := road_pos(ni[0])
	var r2 := Vector2(rp.x, rp.z)
	var u := (r2 - dq).normalized()
	if u.dot(side) < 0.7:
		u = side
	var a := dq + side * 0.4
	var hw: float = float(road[ni[0]][4])
	var b := r2 - u * (hw - 0.3)
	if a.distance_to(b) < 2.0:
		return
	var n := u.orthogonal() * 3.5
	_lot_poly(PackedVector2Array([a + n, b + n, b - n, a - n]), sora)


## Gasthausin julkisivun suunta (pitkän sivun normaali): tielle päin (tie.json), vanhassa datassa torille.
func _gasthaus_side(obb: Dictionary) -> Vector2:
	var ay: Vector2 = obb.ay
	var gf = data.get("keskusta", {}).get("gasthaus_face")
	var to_front: Vector2 = Vector2(gf[0], gf[1]) if gf != null else ((_tori_c - (obb.center as Vector2)) if _tori.size() >= 3 else ay)
	if yksi and gf == null:  # gasthaus_face (tools/vaala_yksi.py) on tämän talon; ilman sitä päätietä kohti
		var ni: Array = nearest(Vector3((obb.center as Vector2).x, 0, (obb.center as Vector2).y))
		var rp := Vector2(road[ni[0]][0], road[ni[0]][2])
		to_front = rp - (obb.center as Vector2)
	return ay if ay.dot(to_front) >= 0.0 else -ay


## Talon pitkän sivun normaali lähintä tietä kohti (obb.ay tai -obb.ay).
func _road_side(obb: Dictionary) -> Vector2:
	var ay: Vector2 = obb.ay
	var ni: Array = nearest(Vector3((obb.center as Vector2).x, 0, (obb.center as Vector2).y))
	if ni[0] < 0:
		return ay
	var rp := Vector2(road[ni[0]][0], road[ni[0]][2])
	return ay if ay.dot(rp - (obb.center as Vector2)) >= 0.0 else -ay


## Antiikki Kirppiksen julkisivun jako (katukuva 2009): ikkunat ja ovi suhteessa julkisivun pituuteen, vasemmalta
## (tieltä katsoen) ikkuna, ovi, ikkuna, väli, ikkuna, ikkuna.
const KIRPPIS_IKKUNAT := [-0.36, -0.12, 0.14, 0.36]
const KIRPPIS_OVI := -0.24


## Julkisivun suunta tieltä katsoen vasemmalta oikealle (dx) ja seinäpinnan keskipiste.
func _kirppis_axes(obb: Dictionary) -> Array:
	var side := _road_side(obb)
	var yaw := atan2(side.x, side.y)
	var dx := Vector2(cos(yaw), -sin(yaw))  # oven paikallinen +X (Basis(UP, yaw).x)
	var sp: Vector2 = (obb.center as Vector2) + side * ((obb.size as Vector2).y / 2.0)
	return [side, dx, sp, yaw]


func _kirppis_door(obb: Dictionary) -> Vector2:
	var a := _kirppis_axes(obb)
	return (a[2] as Vector2) + (a[1] as Vector2) * KIRPPIS_OVI * (obb.size as Vector2).x + (a[0] as Vector2) * 0.05


## Antiikki Kirppis (KIRPPIS_ID, katukuva heinäkuu 2009): alakerran näyteikkunat okrankeltaisin karmein ja punaisin
## alalistoin, verhot, sinivalkoraidalliset markiisit, keltainen puuovi betoniportain, kerrosvälin harmaa lista, sokkeli,
## kyltti "Antiikki Kirppis" kerrosten välissä ja kukka-ampelit ikkunoiden välissä. Asfalttipiha tielle (_gasthaus_yard).
func _kirppis_front(obb: Dictionary, base: float, top: float) -> void:
	var ax := _kirppis_axes(obb)
	var side: Vector2 = ax[0]
	var dx: Vector2 = ax[1]
	var sp: Vector2 = ax[2]
	var yaw: float = ax[3]
	var L: float = (obb.size as Vector2).x
	var rot := Vector3(0, rad_to_deg(yaw), 0)
	var y0 := base + 0.3  # lattia
	# u kasvaa tieltä katsoen oikealle (kuvan suunta; tarkistettu kuvasta kirppis_lahelta).
	var at := func(u: float, y: float, v: float) -> Vector3:
		var q := sp + dx * u + side * v
		return Vector3(q.x, y0 + y, q.y)
	var ochre := Color(0.86, 0.6, 0.18)
	var grey := Color(0.55, 0.55, 0.53)
	B.mesh(self, B.boxm(Vector3(L + 0.1, 0.14, 0.1)), at.call(0.0, 3.2, 0.05), grey, rot)  # kerrosvälin lista
	B.mesh(self, B.boxm(Vector3(L + 0.1, 0.4, 0.08)), at.call(0.0, -0.1, 0.04), Color(0.36, 0.34, 0.32), rot)  # sokkeli
	var stripes := [Color(0.14, 0.17, 0.32), Color(0.95, 0.95, 0.92)]
	var tilt := Vector3(-25.0, 0, 0)
	for i in KIRPPIS_IKKUNAT.size():
		var u: float = KIRPPIS_IKKUNAT[i] * L
		B.mesh(self, B.boxm(Vector3(2.5, 1.95, 0.07)), at.call(u, 1.55, 0.04), ochre, rot)  # karmi
		B.mesh(self, B.boxm(Vector3(2.2, 1.65, 0.05)), at.call(u, 1.6, 0.07), Color(0.3, 0.36, 0.4), rot)  # lasi (heijastaa taivasta)
		var trim := Color(0.75, 0.15, 0.1) if i < 3 else Color(0.15, 0.35, 0.75)  # oikean ikkunan alalista sininen (kuva)
		B.mesh(self, B.boxm(Vector3(2.5, 0.14, 0.09)), at.call(u, 0.62, 0.06), trim, rot)
		for e in [-1.0, 1.0]:  # verhot reunoilla
			B.mesh(self, B.boxm(Vector3(0.42, 1.5, 0.03)), at.call(u + e * 0.86, 1.62, 0.1), Color(0.86, 0.76, 0.5), rot)
		# hyllyn tavarat ikkunassa: posliinia ja lamppuja
		for k in 5:
			var cu := u - 0.8 + k * 0.4
			B.mesh(self, B.cyl(0.07, 0.09, 0.22, 8), at.call(cu, 1.25 + (k % 2) * 0.5, 0.11), [Color(0.95, 0.95, 0.97), Color(0.35, 0.45, 0.8), Color(0.9, 0.85, 0.75)][k % 3])
		# markiisi: raidat 0,15 m, kallistettu ulos
		var n := 18
		for k in n:
			var su := u - 1.35 + (k + 0.5) * 2.7 / n
			B.mesh(self, B.boxm(Vector3(2.7 / n, 0.03, 0.62)), at.call(su, 2.78, 0.3), stripes[k % 2], rot + tilt)
		B.mesh(self, B.boxm(Vector3(2.7, 0.14, 0.03)), at.call(u, 2.6, 0.6), stripes[0], rot)  # etureunan kappa
	# ovi: keltainen puuovi, ikkunaruutu ylhäällä, kahva ja kaksi betoniporrasta
	var du := KIRPPIS_OVI * L
	B.mesh(self, B.boxm(Vector3(1.2, 2.25, 0.06)), at.call(du, 1.12, 0.03), Color(0.95, 0.93, 0.88), rot)
	B.mesh(self, B.boxm(Vector3(1.0, 2.1, 0.07)), at.call(du, 1.07, 0.05), Color(0.88, 0.66, 0.26), rot)
	for r in 4:
		B.mesh(self, B.boxm(Vector3(0.86, 0.03, 0.02)), at.call(du, 0.3 + r * 0.45, 0.09), Color(0.7, 0.5, 0.18), rot)
	B.mesh(self, B.boxm(Vector3(0.05, 0.05, 0.12)), at.call(du - 0.36, 1.0, 0.12), Color(0.75, 0.75, 0.72), rot)
	for st in 2:
		var dy := -0.15 - st * 0.17
		B.mesh(self, B.boxm(Vector3(1.7, 0.17, 0.45 + st * 0.35)), at.call(du, dy, 0.25 + st * 0.17), Color(0.66, 0.65, 0.62), rot)
	# kyltti kerrosten välissä ikkunan 2 yläpuolella
	var plate := B.sign_plate(self, "Antiikki\nKirppis", Color(0.97, 0.96, 0.94), Color(0.45, 0.07, 0.16), 0.42, 44,
		Color(0.45, 0.07, 0.16), "antiikva", {"laji": Kyltit.PUU})
	plate.position = at.call(KIRPPIS_IKKUNAT[1] * L + 0.2, 3.85, 0.018)
	plate.rotation.y = yaw
	# kukka-ampelit ikkunoiden välissä
	for fu: float in [-0.47, 0.01, 0.25, 0.47]:
		var c: Vector3 = at.call(fu * L, 2.05, 0.28)
		B.mesh(self, B.boxm(Vector3(0.03, 0.5, 0.03)), c + Vector3(0, 0.35, 0), Color(0.2, 0.2, 0.2), rot)
		B.mesh(self, B.cyl(0.16, 0.11, 0.16, 10), c, Color(0.55, 0.3, 0.18))
		for k in 7:
			var a := TAU * k / 7.0
			B.mesh(self, B.sphere(0.07, 6), c + Vector3(cos(a) * 0.13, 0.1 + (k % 2) * 0.05, sin(a) * 0.13), Color(0.85, 0.08, 0.12) if k % 3 != 2 else Color(0.2, 0.5, 0.15))
	var dq := sp + dx * du + side * 0.05
	_gasthaus_yard(dq, side)


## Vaalantien keskiviivan (vaala_raitti.gd ROAD) lähin piste.
## Piirretty päätie (road-näytteet) ensin; sen puolileveys jää muuttujaan _vaalantie_hw. Muuten tie.json:n Vaalantie
## (sivutie) tai raitin likimääräinen linja.
var _vaalantie_hw := ROAD_HALF + ROAD_SHOULDER


func _vaalantie_piste(c: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in road.size() - 1:
		var p0 := Vector2(road[i][0], road[i][2])
		if p0.distance_to(c) > 60.0:
			continue
		var q := Geometry2D.get_closest_point_to_segment(c, p0, Vector2(road[i + 1][0], road[i + 1][2]))
		if q.distance_to(c) < best.distance_to(c):
			best = q
			_vaalantie_hw = float(road[i][4])
	if best.distance_to(c) < 50.0:
		return best
	_vaalantie_hw = ROAD_HALF + ROAD_SHOULDER  # sivutie piirretään asfalttina pientareineen
	for r in data.get("side_roads", []):
		if str(r.get("name", "")) != "Vaalantie":
			continue
		var pts: Array = r.pts
		for i in pts.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(c, Vector2(pts[i][0], pts[i][1]), Vector2(pts[i + 1][0], pts[i + 1][1]))
			if q.distance_to(c) < best.distance_to(c):
				best = q
	if best.distance_to(c) < 80.0:
		return best
	for i in Raitti.ROAD.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(c, Raitti.ROAD[i], Raitti.ROAD[i + 1])
		if q.distance_to(c) < best.distance_to(c):
			best = q
	return best


## Raitin liiketalon julkisivu Vaalantien puolelle (lähin tie voi olla takakatu): [ulos, dx, seinän keskipiste, yaw,
## julkisivun pituus, syvyys]. Akseli valitaan tien suunnan mukaan (lähes neliön pohja).
func _raitti_axes(obb: Dictionary) -> Array:
	var c: Vector2 = obb.center
	var t := (_vaalantie_piste(c) - c).normalized()
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var side := ay
	var L: float = (obb.size as Vector2).x
	var D: float = (obb.size as Vector2).y
	if absf(ax.dot(t)) > absf(ay.dot(t)):
		side = ax
		L = (obb.size as Vector2).y
		D = (obb.size as Vector2).x
	if side.dot(t) < 0.0:
		side = -side
	var yaw := atan2(side.x, side.y)
	var dx := Vector2(cos(yaw), -sin(yaw))
	return [side, dx, c + side * D / 2.0, yaw, L, D]


## Liiketalon edustan asfalttiparkki koko julkisivun levyltä tielle asti (katukuvat 2009) ja puut pois.
## Paikallinen suorakaide u0..u1 (dx), v0..v1 (side) seinän keskipisteestä sp.
func _lot_rect(sp: Vector2, dx: Vector2, side: Vector2, u0: float, u1: float, v0: float, v1: float) -> PackedVector2Array:
	return PackedVector2Array([sp + dx * u0 + side * v0, sp + dx * u1 + side * v0, sp + dx * u1 + side * v1, sp + dx * u0 + side * v1])


## Piha-alue data.parkings-listaan (asfaltti tai sora) ja puut pois sen päältä.
func _lot_poly(poly: PackedVector2Array, sora := false) -> void:
	# Kiertosuunta kuten _gasthaus_yardissa (pinta näkyy ylhäältä): väärin päin piirretty jää näkymättömiin.
	if Geometry2D.is_polygon_clockwise(poly) != Geometry2D.is_polygon_clockwise(
			PackedVector2Array([Vector2(0, -1), Vector2(1, -1), Vector2(1, 1), Vector2(0, 1)])):
		poly.reverse()
	var arr: Array = []
	for pt in poly:
		arr.append([pt.x, pt.y])
	data.parkings.append(arr)
	_omat_pihat.append(arr)
	if sora:
		_sora_parkit.append(arr)
	if not _tree_clear.is_empty():
		var keep := _drive
		_drive = _tree_clear
		_drive_poly(poly, 2.5)
		_tree_clear = _drive
		_drive = keep


## Matkustajakodin (vaala_raitti.gd, Vaalantie 16) pihat katukuvien 2009 mukaan, matkustajakodin kehyksessä
## (x itään tien suuntaan, z tieltä poispäin; päärakennus x -6,2..11,3, z -0,3..7,3, siipi x 0..11,3, z 7,3..22,2):
## - länsipäädyn vierestä asfalttiajotie tieltä siiven länsisivun pihalle, jossa Gasthausin ovi (kuva "21 Vaalantie":
##   ajotie kaartaa pihalle, tien ja pihan välissä nurmikko ja pensas, pihan perällä lyhtypylväs ja aita);
## - itäpäädyn ja Tekstiilin välissä ajoväylä talon taakse (kuva "18 Vaalantie"), nurmikaista seinän vieressä.
func _matkustajakoti_piha() -> void:
	var f: Array = Raitti._mk_frame()
	var o: Vector2 = f[0]
	var a: Vector2 = f[1]
	var b: Vector2 = f[2]
	var L := func(x: float, z: float) -> Vector2:
		return o + a * x + b * z
	var tie_z := (_vaalantie_piste(o) - o).dot(b)
	tie_z += _vaalantie_hw  # tien reuna paikallisena z:nä (tie on -z:ssa)
	var rect := func(x0: float, x1: float, z0: float, z1: float) -> PackedVector2Array:
		return PackedVector2Array([L.call(x0, z0), L.call(x1, z0), L.call(x1, z1), L.call(x0, z1)])
	_lot_poly(rect.call(-12.5, -6.6, tie_z, 8.0))  # länsiajotie
	_lot_poly(rect.call(-15.0, -0.3, 6.0, 23.5))  # piha siiven länsisivulla
	_lot_poly(rect.call(13.0, 18.5, tie_z, 25.0))  # itäinen ajoväylä
	var place := func(x: float, z: float, y: float) -> Vector3:
		var q: Vector2 = L.call(x, z)
		return Vector3(q.x, h(q.x, q.y) + y, q.y)
	var yaw := atan2(b.x, b.y)
	# pensas nurmikolla tien ja pihan välissä
	for k in 5:
		var bu := B.mesh(self, B.sphere(0.8 - k * 0.08, 10), place.call(-16.0 + float(k % 3) * 0.9, -2.0 + float(k / 3) * 0.8, 0.55),
			Color(0.2, 0.36, 0.14).lightened(0.05 * k))
		bu.scale = Vector3(1.0, 0.8, 1.0)
	# lyhtypylväs pihan perällä
	B.mesh(self, B.cyl(0.06, 0.08, 4.0, 8), place.call(-12.0, 24.5, 2.0), Color(0.6, 0.6, 0.62))
	var lamppu := B.mesh(self, B.sphere(0.22, 10), place.call(-12.0, 24.5, 4.15), Color.WHITE)
	lamppu.material_override = B.unshaded(Color(0.95, 0.95, 0.9))
	# matala harva puuaita pihan takareunassa
	for k in 31:
		B.mesh(self, B.boxm(Vector3(0.08, 1.0, 0.03)), place.call(-17.0 + k * 0.55, 26.0, 0.5), Color(0.86, 0.85, 0.8), Vector3(0, rad_to_deg(yaw), 0))
	for y in [0.3, 0.8]:
		B.mesh(self, B.boxm(Vector3(16.6, 0.07, 0.05)), place.call(-8.75, 26.05, y), Color(0.8, 0.79, 0.74), Vector3(0, rad_to_deg(yaw), 0))


## Lähimmän kevyen liikenteen väylän reuna julkisivun edessä (u0..u1) julkisivusta mitattuna; INF, jos ei ole.
## Kalevan edessä pyörätie kulkee parkin ja Vaalantien välissä: parkki päättyy sen reunaan.
func _vayla_edessa(sp: Vector2, dx: Vector2, side: Vector2, u0: float, u1: float) -> float:
	var best := INF
	for r in data.get("side_roads", []):
		if not str(r.get("hw", "")) in ["cycleway", "footway", "path"]:
			continue
		for q in r.pts:
			var w := Vector2(q[0], q[1]) - sp
			var u := w.dot(dx)
			var v := w.dot(side)
			if u > u0 and u < u1 and v > 2.0:
				best = minf(best, v - 1.5)
	return best


## Onko piste kuvien mukaan tehdyllä pihalla (_lot_poly): turnajaisten kenttä ei asetu niille.
func oma_piha(p: Vector2) -> bool:
	for poly in _omat_pihat:
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(Vector2(q[0], q[1]))
		if Geometry2D.is_point_in_polygon(p, pts):
			return true
	return false


## Poistaa leivotut parkit (OSM), joiden keskipiste on julkisivun edessä (u0..u1, 0..v1): piha tehdään kuvan mukaan.
func _drop_lots(sp: Vector2, dx: Vector2, side: Vector2, u0: float, u1: float, v1: float) -> void:
	data.parkings = data.parkings.filter(func(poly: Array) -> bool:
		if poly in _sora_parkit or poly in _omat_pihat:
			return true
		var c := Vector2.ZERO
		for q in poly:
			c += Vector2(q[0], q[1])
		c = c / float(poly.size()) - sp
		var u := c.dot(dx)
		var v := c.dot(side)
		return not (u > u0 and u < u1 and v > 0.0 and v < v1))


## Liiketalon etupiha. nurmi > 0: parkin ja tien väliin jää nurmikaista (Kalevan kuva), ja parkki liittyy tiehen
## päistään leveydellä liittyma. u0/u1 = parkin reunat julkisivun keskeltä (oletus julkisivun levyinen).
func _front_lot(sp: Vector2, dx: Vector2, side: Vector2, L: float, nurmi := 0.0, liittyma := 7.0, u0 := NAN, u1 := NAN,
		sora := false) -> void:
	var tie := clampf((_vaalantie_piste(sp) - sp).dot(side) - _vaalantie_hw, 4.0, 30.0)  # tien reunaan
	tie = minf(tie, _vayla_edessa(sp, dx, side, (-L / 2.0 if is_nan(u0) else u0) - 3.0, (L / 2.0 if is_nan(u1) else u1) + 3.0))
	var a := 0.3
	var ua := -L / 2.0 if is_nan(u0) else u0
	var ub := L / 2.0 if is_nan(u1) else u1
	if nurmi <= 0.0:
		_drop_lots(sp, dx, side, ua - 5.0, ub + 5.0, tie + 3.0)
		_lot_poly(_lot_rect(sp, dx, side, ua, ub, a, tie), sora)
		return
	_drop_lots(sp, dx, side, ua - 5.0, ub + 5.0, tie + 3.0)
	var d := maxf(tie - nurmi, 4.0)
	_lot_poly(_lot_rect(sp, dx, side, ua, ub, a, d), sora)
	_lot_poly(_lot_rect(sp, dx, side, ua, ua + liittyma, d - 0.5, tie), sora)
	_lot_poly(_lot_rect(sp, dx, side, ub - liittyma, ub, d - 0.5, tie), sora)


## Vaalan Tekstiili (TEKSTIILI_ID, katukuva 2009). u kasvaa tieltä katsoen oikealle.
func _tekstiili_front(obb: Dictionary, base: float) -> void:
	var ax := _raitti_axes(obb)
	var side: Vector2 = ax[0]
	var dx: Vector2 = ax[1]
	var sp: Vector2 = ax[2]
	var rot := Vector3(0, rad_to_deg(float(ax[3])), 0)
	var L: float = ax[4]
	var y0 := base + 0.3
	var at := func(u: float, y: float, v: float) -> Vector3:
		var q := sp + dx * u + side * v
		return Vector3(q.x, y0 + y, q.y)
	var brown := Color(0.34, 0.24, 0.18)
	var white := Color(0.95, 0.95, 0.93)
	var panel := Color(0.82, 0.82, 0.78)
	# alakerta: ruskea kehys ja seitsemän näyteikkunaa, ovi kuudennen kohdalla (kuvassa keskeltä oikealle)
	B.mesh(self, B.boxm(Vector3(L, 3.0, 0.08)), at.call(0.0, 1.5, 0.04), brown, rot)
	var n := 7
	var bay := (L - 1.0) / n
	for i in n:
		var u := -L / 2.0 + 0.5 + bay * (i + 0.5)
		if i == 4:  # ovi: tumma aukko ja porras
			B.mesh(self, B.boxm(Vector3(1.2, 2.3, 0.06)), at.call(u, 1.15, 0.09), Color(0.08, 0.08, 0.09), rot)
			B.mesh(self, B.boxm(Vector3(1.8, 0.15, 0.6)), at.call(u, -0.1, 0.35), Color(0.6, 0.59, 0.56), rot)
			continue
		B.mesh(self, B.boxm(Vector3(bay - 0.5, 2.0, 0.06)), at.call(u, 1.45, 0.09), Color(0.36, 0.42, 0.46), rot)
		B.mesh(self, B.boxm(Vector3(bay - 0.4, 0.14, 0.12)), at.call(u, 0.4, 0.1), Color(0.8, 0.12, 0.2), rot)  # punainen alalista
		for k in 3:  # mallinuket ja vaaterekit ikkunassa
			var mu := u - (bay - 0.5) / 2.0 + (k + 0.5) * (bay - 0.5) / 3.0
			var cc: Color = [Color(0.95, 0.85, 0.2), Color(0.85, 0.3, 0.5), Color(0.3, 0.45, 0.85), Color(0.95, 0.95, 0.95)][(i + k) % 4]
			B.mesh(self, B.boxm(Vector3(0.36, 0.9, 0.12)), at.call(mu, 1.3, 0.13), cc, rot)
			B.mesh(self, B.sphere(0.11, 8), at.call(mu, 1.9, 0.13), Color(0.92, 0.85, 0.78))
	# parveke: laatta, vaalea pystyprofiilipeltinen kaide, kukkalaatikot, valkoiset tolpat räystääseen
	B.mesh(self, B.boxm(Vector3(L + 0.4, 0.25, 1.5)), at.call(0.0, 3.05, 0.75), Color(0.6, 0.58, 0.55), rot)
	B.mesh(self, B.boxm(Vector3(L + 0.4, 1.1, 0.08)), at.call(0.0, 3.7, 1.5), panel, rot)
	for k in int(L / 0.35):
		B.mesh(self, B.boxm(Vector3(0.05, 1.08, 0.03)), at.call(-L / 2.0 + 0.2 + k * 0.35, 3.7, 1.55), Color(0.7, 0.7, 0.66), rot)
	for k in 6:
		var fu := -L / 2.0 + L * (k + 0.5) / 6.0
		B.mesh(self, B.boxm(Vector3(0.8, 0.2, 0.25)), at.call(fu, 4.35, 1.5), Color(0.55, 0.3, 0.18), rot)
		for f in 5:
			B.mesh(self, B.sphere(0.08, 6), at.call(fu - 0.3 + f * 0.15, 4.5, 1.5), Color(0.9, 0.2, 0.35) if f % 2 == 0 else Color(0.95, 0.95, 0.95))
	for k in 8:
		var pu := -L / 2.0 + 0.15 + (L - 0.3) * k / 7.0
		B.mesh(self, B.boxm(Vector3(0.16, 6.3, 0.16)), at.call(pu, 3.0, 1.6), white, rot)
	var plate := B.sign_plate(self, "VAALAN  TEKSTIILI", Color(0.97, 0.96, 0.95), Color(0.82, 0.1, 0.2), 0.55, 60,
		Color(0.82, 0.1, 0.2), "sivellin")
	plate.position = at.call(-0.6, 3.65, 1.7)  # pilarien (v 1,6, 16 cm) etupinnassa: pilari peitti kirjaimen
	plate.rotation = rot * PI / 180.0
	# Piha (kuva): asfaltti julkisivun levyltä tielle asti; matkustajakodin puolen ajoväylä ja piha _matkustajakoti_piha.
	_front_lot(sp, dx, side, L)
	_matkustajakoti_piha()


## Kalevan liiketalo (KALEVA_ID, katukuva 2009). Osat vasemmalta (tieltä katsoen) julkisivun pituuden osuuksina:
## valkoinen, tiili 0,15–0,24, valkoinen, tiili 0,75–0,84, valkoinen.
const KALEVA_TIILI := [[0.15, 0.24], [0.75, 0.84]]
const KALEVA_KYLTIT := [[0.07, "enso"],  # Stora Enso syntyi vasta 1998: 90-luvulla Enso
	[0.3, "METSÄNHOITOYHDISTYS", Color(1, 1, 1), Color(0.1, 0.5, 0.2), "virallinen"],
	[0.44, "VAALAN VIESTINTÄ JA OMPELIMO", Color(0.15, 0.55, 0.3), Color(1, 1, 1), "virallinen"],
	[0.585, "tapiola_vaaka"],
	[0.69, "PARTURI-KAMPAAMO", Color(1, 1, 1), Color(0.75, 0.1, 0.15), "sivellin"],
	[0.92, "PARTURI-KAMPAAMO SEIJA", Color(1, 1, 1), Color(0.15, 0.25, 0.6), "sivellin"]]


func _kaleva_front(obb: Dictionary, base: float, top: float) -> void:
	var ax := _raitti_axes(obb)
	var side: Vector2 = ax[0]
	var dx: Vector2 = ax[1]
	var sp: Vector2 = ax[2]
	var yaw: float = ax[3]
	var rot := Vector3(0, rad_to_deg(yaw), 0)
	var L: float = ax[4]
	var D: float = ax[5]
	var y0 := base + 0.3
	var at := func(f: float, y: float, v: float) -> Vector3:  # f = osuus vasemmalta 0..1
		var q := sp + dx * (L * (f - 0.5)) + side * v
		return Vector3(q.x, y0 + y, q.y)
	var white := Color(0.94, 0.94, 0.92)
	var brick := Color(0.55, 0.27, 0.2, B.PINTA_TIILI)
	var parts: Array = [[0.0, 0.15], [0.24, 0.75], [0.84, 1.0]]
	for t: Array in KALEVA_TIILI:
		var w: float = (t[1] - t[0]) * L
		B.mesh(self, B.boxm(Vector3(w, 5.9, 0.3)), at.call((t[0] + t[1]) / 2.0, 2.65, 0.15), brick, rot)
	for pr: Array in parts:
		var f0: float = pr[0]
		var f1: float = pr[1]
		var fm := (f0 + f1) / 2.0
		var w := (f1 - f0) * L
		# alakerta: näyteikkunat ja lasiovet valkoisin karmein
		B.mesh(self, B.boxm(Vector3(w - 0.3, 2.3, 0.06)), at.call(fm, 1.35, 0.05), Ikkunat.julkilasi(w, f0), rot)
		var nm := int(w / 1.6)
		for k in nm + 1:
			B.mesh(self, B.boxm(Vector3(0.1, 2.3, 0.1)), at.call(f0 + (f1 - f0) * k / float(nm), 1.35, 0.1), white, rot)
		B.mesh(self, B.boxm(Vector3(w, 0.12, 0.12)), at.call(fm, 2.55, 0.1), white, rot)
		B.mesh(self, B.boxm(Vector3(w, 0.35, 0.12)), at.call(fm, 0.05, 0.08), Color(0.6, 0.6, 0.58), rot)  # sokkeli
		# yläkerta (kuva): parvekkeet seinän edessä (seinä on umpinainen prisma), tumma ikkunanauha seinässä, valkoinen
		# umpikaide, laatta ja väliseinät; räystäslista ylhäällä.
		B.mesh(self, B.boxm(Vector3(w, 0.4, 0.12)), at.call(fm, 2.95, 0.12), white, rot)
		B.mesh(self, B.boxm(Vector3(w - 0.3, 1.6, 0.05)), at.call(fm, 4.55, 0.04), Ikkunat.julkilasi(w, f1), rot)  # ikkunat
		var nw := int(w / 1.4)
		for k in nw + 1:  # ikkunoiden karmit
			B.mesh(self, B.boxm(Vector3(0.08, 1.6, 0.08)), at.call(f0 + (f1 - f0) * k / float(nw), 4.55, 0.07), white, rot)
		B.mesh(self, B.boxm(Vector3(w, 0.15, 0.8)), at.call(fm, 3.2, 0.4), Color(0.75, 0.75, 0.73), rot)  # laatta
		B.mesh(self, B.boxm(Vector3(w, 0.95, 0.1)), at.call(fm, 3.75, 0.8), white, rot)  # kaide
		B.mesh(self, B.boxm(Vector3(w, 0.4, 0.12)), at.call(fm, 5.75, 0.08), white, rot)  # räystäslista
		var nb := maxi(int(w / 6.0), 1)
		for k in nb + 1:  # parvekkeiden väliseinät
			B.mesh(self, B.boxm(Vector3(0.15, 2.5, 0.85)), at.call(f0 + (f1 - f0) * k / float(nb), 4.4, 0.42), white, rot)
	# ovet (lasiovet valkoisin karmein) kuvan kohdille
	for f: float in [0.28, 0.42, 0.5, 0.88]:
		B.mesh(self, B.boxm(Vector3(1.0, 2.2, 0.08)), at.call(f, 1.1, 0.12), white, rot)
		B.mesh(self, B.boxm(Vector3(0.75, 1.9, 0.06)), at.call(f, 1.15, 0.16), Ikkunat.julkilasi(0.75), rot)
	for ky: Array in KALEVA_KYLTIT:
		var pl := Ketjumerkit.kotelo(self, ky[1], 0.32, {"merkki": 0.68, "syv": 0.1}) if ky.size() == 2 \
			else Kyltit.valolaatikko(self, ky[1], ky[2], ky[3], {"font": 44, "fontti": ky[4], "syv": 0.1, "kork": 0.32})
		pl.position = at.call(ky[0], 3.115 - float(pl.get_meta("height")) / 2.0, 0.183)  # valkoisen nauhan pintaan, parvekelaatan (alapinta 3,125 m) alle
		pl.rotation.y = yaw
	# KALEVA katolla: kaksi tolppaa etulappeella harjan alla
	var kp := Kyltit.valolaatikko(self, "KALEVA", Color(0.97, 0.97, 0.97), Color(0.1, 0.15, 0.45), {"font": 110, "fontti": "antiikva", "kaksi": true, "syv": 0.2})
	var kv := -D * 0.3  # etulappeella 30 % syvyydestä seinän takana
	var ky0 := top - y0 + (1.1 - kv) * tan(deg_to_rad(14.0))  # katon pinta kohdassa kv (räystäs 1,1 m seinän edessä)
	kp.position = at.call(0.5, ky0 + 0.75, kv)
	kp.rotation.y = yaw
	for e: float in [-0.7, 0.7]:
		var q := sp + side * kv + dx * e
		var kala := 0.75 - float(kp.get_meta("height")) / 2.0  # mainoksen alareuna
		B.mesh(self, B.boxm(Vector3(0.06, kala + 0.15, 0.06)), Vector3(q.x, y0 + ky0 + (kala - 0.15) / 2.0, q.y), Color(0.3, 0.3, 0.3))
	# Piha (kuva): leveä asfalttiparkki, jonka ja tien välissä nurmikaista; liittymät parkin päissä. Parkki jatkuu
	# talon ohi oikealle (kuvan oikea reuna).
	_front_lot(sp, dx, side, L, 2.5, 7.0, -L / 2.0 - 2.0, L / 2.0 + 6.0)


## Parvekkeet kerrostalon pitkille sivuille (toinen kerros ylöspäin), 6 m välein.
func _balcony_rows(pts: PackedVector2Array, y0: float, levels: int, obb: Dictionary) -> void:
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var n := int((obb.size as Vector2).x / 6.0)
	for s in [-1.0, 1.0]:
		var out: Vector2 = ay * s
		for lv in range(1, levels):
			for w in n:
				var u := 6.0 * (w + 0.5) - n * 3.0
				var sv := _seina_kohdassa(obb, out, u)
				if sv.y < 1.4:  # siiven kulma: ei puoliksi ilmaan
					continue
				var q: Vector2 = obb.center + out * sv.x + ax * u
				_balconies.append(Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(q.x, y0 + lv * 2.8 - 0.1, q.y)))


## Kirkon kellotapuli: valkoinen torni rakennuksen päätyyn, kellokerroksen aukot, kapea kattoterävä ja risti.
func _church_tower(obb: Dictionary, base: float, body: StaticBody3D) -> void:
	var ax: Vector2 = obb.ax
	var q: Vector2 = obb.center + ax * ((obb.size as Vector2).x / 2.0 + 2.4)
	var p := Vector3(q.x, base, q.y)
	var rot := Vector3(0, rad_to_deg(-obb.angle), 0)
	var white := Color(0.95, 0.94, 0.9)
	B.mesh(self, B.boxm(Vector3(4.4, 17.0, 4.4)), p + Vector3(0, 8.5, 0), white, rot)
	for k2 in 4:
		var a: float = -float(obb.angle) + k2 * PI / 2.0
		var o := Vector3(sin(a), 0, cos(a)) * 2.22
		B.mesh(self, B.boxm(Vector3(1.4, 2.4, 0.06)), p + o + Vector3(0, 14.2, 0), Color(0.12, 0.12, 0.14), Vector3(0, rad_to_deg(a), 0))
	var spire := CylinderMesh.new()
	spire.top_radius = 0.02
	spire.bottom_radius = 3.3
	spire.height = 9.0
	spire.radial_segments = 4
	spire.rings = 0
	B.mesh(self, spire, p + Vector3(0, 21.5, 0), Color(0.3, 0.3, 0.33), Vector3(0, rad_to_deg(-obb.angle) + 45.0, 0))
	B.mesh(self, B.boxm(Vector3(0.12, 2.0, 0.12)), p + Vector3(0, 27.0, 0), Color(0.85, 0.72, 0.3))
	B.mesh(self, B.boxm(Vector3(1.0, 0.12, 0.12)), p + Vector3(0, 27.4, 0), Color(0.85, 0.72, 0.3), rot)
	var cs := B.box_shape(Vector3(4.4, 17.0, 4.4), Vector3.ZERO)
	cs.transform = Transform3D(Basis(Vector3.UP, -obb.angle), p + Vector3(0, 8.5, 0))
	body.add_child(cs)


## Suunnattu rajauslaatikko: keskipiste, koko (pitkä sivu x), kulma (pitkän sivun suunta).
static func _poly_area(pts: PackedVector2Array) -> float:
	var a := 0.0
	for k in pts.size():
		var p := pts[k]
		var q := pts[(k + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return a / 2.0


func _obb(pts: PackedVector2Array) -> Dictionary:
	var best := 0.0
	var ang := 0.0
	for i in pts.size():
		var e := pts[(i + 1) % pts.size()] - pts[i]
		if e.length() > best:
			best = e.length()
			ang = atan2(e.y, e.x)
	var ax := Vector2(cos(ang), sin(ang))
	var ay := ax.orthogonal()
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for p in pts:
		var q := Vector2(p.dot(ax), p.dot(ay))
		mn = mn.min(q)
		mx = mx.max(q)
	var c := (mn + mx) / 2.0
	return {"center": ax * c.x + ay * c.y, "size": mx - mn, "angle": ang, "ax": ax, "ay": ay}


## Talon uloin seinä sivun `side` puolella kohdassa u (ax-suunnassa keskipisteestä): x = etäisyys keskipisteestä, y = matka seinän päähän
## (0, jos seinä on vinossa sivuun nähden).
func _seina_kohdassa(obb: Dictionary, side: Vector2, u: float) -> Vector2:
	var pts: PackedVector2Array = obb.get("pts", PackedVector2Array())
	var ax: Vector2 = obb.ax
	var tulos := Vector2(-INF, 0.0)
	for i in pts.size():
		var a := pts[i] - (obb.center as Vector2)
		var b := pts[(i + 1) % pts.size()] - (obb.center as Vector2)
		var au := a.dot(ax)
		var bu := b.dot(ax)
		if absf(bu - au) < 0.01 or (u - au) * (u - bu) > 0.0:
			continue
		var v := lerpf(a.dot(side), b.dot(side), (u - au) / (bu - au))
		if v > tulos.x:
			tulos = Vector2(v, minf(absf(u - au), absf(u - bu)) if absf((b - a).normalized().dot(side)) < 0.08 else 0.0)
	return tulos


## Paras kohta ovelle talon oikealla seinällä sivun `side` puolella (0,05 m ulkona): u0 = toivottu paikka ax-suunnassa keskipisteestä.
## Siipi- ja L-taloissa rajalaatikon sivu voi olla monta metriä seinästä. pois = kohta, jonka viereen (alle 2,8 m) ei panna.
func _seinalla(obb: Dictionary, side: Vector2, u0: float, pois := Vector2(INF, INF)) -> Vector2:
	var c: Vector2 = obb.center
	var ax: Vector2 = obb.ax
	var sz: Vector2 = obb.size
	var paras := c + side * (sz.y / 2.0 + 0.05) + ax * u0
	var hinta := INF
	for k in range(-1, 46):
		var u := u0 if k < 0 else sz.x * (float(k) / 45.0 - 0.5)
		var sv := _seina_kohdassa(obb, side, u)
		var v := sv.x
		var reuna := sv.y
		var q := c + ax * u + side * (v + 0.05)
		if reuna < 1.0 or q.distance_to(pois) < 2.8:
			continue
		var h0 := (sz.y / 2.0 - v) + absf(u - u0) * 0.5 + (3.0 if reuna < 1.9 else 0.0)
		if h0 < hinta - 0.001:
			hinta = h0
			paras = q
	return paras


## storey > 0: julkisivuun sokkeli ja kerrosvälien listat (facade.gdshader UV:stä). pohja = korkeus, josta sokkeli ja kerrokset
## lasketaan: rinteessä seinä jatkuu sen alle maahan asti sokkelina.
func _prism(pts: PackedVector2Array, y0: float, y1: float, col: Color, kind := WOOD, storey := 0.0, pohja := -INF) -> void:
	_walls.set_color(Color(col.r, col.g, col.b, kind))
	_walls.set_uv(Vector2(maxf(y0, pohja), storey))
	pts = Kierto.ulos(pts)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		_quad(_walls, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y))


const BIG_AREA := 450.0  # tätä suuremmat pohjat kutistetaan (_build_buildings)


## Sivuteiden ja polkujen janat 20 m ruudukossa (vajojen karsinta).
func _side_road_grid() -> Dictionary:
	var g := {}
	for r in data.side_roads:
		if r.kind == "rail" or r.pts.size() < 2:
			continue
		for k in r.pts.size() - 1:
			var a := Vector2(r.pts[k][0], r.pts[k][1])
			var b := Vector2(r.pts[k + 1][0], r.pts[k + 1][1])
			var lo := Vector2i(floori(minf(a.x, b.x) / 20.0), floori(minf(a.y, b.y) / 20.0))
			var hi := Vector2i(floori(maxf(a.x, b.x) / 20.0), floori(maxf(a.y, b.y) / 20.0))
			for j in range(lo.y, hi.y + 1):
				for i in range(lo.x, hi.x + 1):
					if not g.has(Vector2i(i, j)):
						g[Vector2i(i, j)] = []
					g[Vector2i(i, j)].append([a, b])
	return g


# --- Reitin vyöhyke (VAALA_RAJA_M): taloja ei ole reitistä yli rajan, eikä pelaaja pääse sinne (reach_clamp) ---

const ROUTE_CELL := 50.0
const KARSINTA_HAKU := 300.0  # talojen karsinta: kauempana reitistä olevien tarkkaa etäisyyttä ei tarvita
var _route_grid: Dictionary = {}  # Vector2i -> Array [a0, b0, a1, b1, ...] (Vector2); piste = a == b
var _core_grid: Dictionary = {}  # sama muoto, vain ydinreitti (karsinnan peruste): päätie, keskusta, lava, satama, Uitto, mökki, asema (suojatut talot eivät ole ydinreitin pisteitä: ne säilyvät, mutta eivät pidä naapureitaan)
var _route_ready := false
var _route_extra: Array = []  # ensure_built:n jälkeen lisätyt ovet (pisteet)
var cull_stats := {}  # {ennen, jalkeen, poistettu, suojattu, jakauma}


func _route_seg(a: Vector2, b: Vector2, core := false) -> void:
	if core:
		_seg_into(_core_grid, a, b)
	_seg_into(_route_grid, a, b)


func _seg_into(g: Dictionary, a: Vector2, b: Vector2) -> void:
	var lo := Vector2i(floori(minf(a.x, b.x) / ROUTE_CELL), floori(minf(a.y, b.y) / ROUTE_CELL))
	var hi := Vector2i(floori(maxf(a.x, b.x) / ROUTE_CELL), floori(maxf(a.y, b.y) / ROUTE_CELL))
	for j in range(lo.y, hi.y + 1):
		for i in range(lo.x, hi.x + 1):
			var k := Vector2i(i, j)
			if not g.has(k):
				g[k] = []
			g[k].append(a)
			g[k].append(b)


func _route_line(pts: Array, ix: int, iz: int, closed := false, core := false) -> void:
	for k in pts.size():
		var a := Vector2(pts[k][ix], pts[k][iz])
		if k + 1 < pts.size():
			_route_seg(a, Vector2(pts[k + 1][ix], pts[k + 1][iz]), core)
		elif closed and pts.size() > 2:
			_route_seg(a, Vector2(pts[0][ix], pts[0][iz]), core)
		else:
			_route_seg(a, a, core)


## Reitin jänteet datasta (ei riipu rakennuksista): päätie, haarat, sivutiet ja radat, parkit, keskusta, lava, satama,
## Uitto, järviseudun tiet ja alueet, mökki. Kohdepisteet ovat nollapituisia jänteitä.
func _route_build() -> void:
	_route_grid.clear()
	_core_grid.clear()
	_route_line(road, 0, 2, false, true)
	for br in data.branches:
		_route_line(br.pts, 0, 2)
	for r in data.side_roads:
		_route_line(r.pts, 0, 1, false, r.has("_kadut"))  # Katjan asuinalueen kadut (vaala_kadut.py) ovat ydinreittiä: talot säilyvät
	for poly in data.parkings:
		_route_line(poly, 0, 1, true)
	var ks: Dictionary = data.get("keskusta", {})
	if ks.get("parking") != null:
		_route_line(ks.parking, 0, 1, true)
	for sr in ks.get("side_roads", []):
		_route_line(sr[1], 0, 1, false, true)
	if ks.has("kmarket_pts"):
		_route_line(ks.kmarket_pts, 0, 1, true)  # ei ydinreittiä: reunalla, sen ympäristö karsitaan
	if ks.has("tori"):
		_route_line(ks.tori.gasthaus_pts, 0, 1, true)
	for key in ["zabuki", "matkakeskus", "kunnantalo", "apteekki", "kirkko"]:
		if ks.has(key):
			var c: Array = ks[key].c
			_route_seg(Vector2(c[0], c[1]), Vector2(c[0], c[1]), true)
	if ks.get("asema") != null:
		_route_line(ks.asema.pts, 0, 1, true, true)
	if yksi and alue == "vaala":
		_route_seg(VaalaAmis.PIHA, VaalaAmis.PIHA, true)  # amiksen piha: pihapiirin talot säilyvät ja pelaaja pääsee pihalle
	var lv: Dictionary = data.get("lava", {})
	if not lv.is_empty():
		_route_seg(Vector2(lv.x, lv.z), Vector2(lv.x, lv.z), true)
		_route_line(lv.road, 0, 1, false, true)
		_route_line(lv.get("fence", []), 0, 1)  # myös pummireitti (_wade_c = aidan pää)
	for key in ["satama", "uitto"]:
		var sd: Dictionary = data.get(key, {})
		if sd.is_empty():
			continue
		_route_seg(Vector2(sd.x, sd.z), Vector2(sd.x, sd.z), true)
		_route_seg(Vector2(sd.park[0], sd.park[1]), Vector2(sd.park[0], sd.park[1]))
		_route_line(sd.road, 0, 1, false, true)
	for r in north_roads:
		var pp: PackedVector2Array = r.pts
		for k in pp.size():
			_route_seg(pp[k], pp[mini(k + 1, pp.size() - 1)])
	for poly in north_areas:
		var pp: PackedVector2Array = poly
		for k in pp.size():
			_route_seg(pp[k], pp[(k + 1) % pp.size()])
	_route_seg(_mokki_c(), _mokki_c(), true)
	_route_seg(siitari, siitari, true)
	for q in _route_extra:
		_route_seg(q, q)
	_route_ready = true


## Lisää kohdepisteet (ovet) reitille rakennuksen jälkeen: ovet ovat vyöhykkeellä aina.
func route_add_doors() -> void:
	for d: Dictionary in doors:
		var q := Vector2(d.pos.x, d.pos.z)
		if not _route_extra.has(q):
			_route_extra.append(q)
			_route_seg(q, q)


## Lähin reitin piste (tai Vector2.INF, jos reittiä ei ole 4 km:n sisällä). enint = kauempaa ei etsitä: kun kysytään vain, onko
## reitti lähellä, haku kilometrien päästä veisi 25 000 ruutua pistettä kohti (V-740: ensimmäinen käynnistys seisoi 47 s).
func route_nearest(p: Vector2, core := false, enint := INF) -> Vector2:
	if not _route_ready:
		_route_build()
	var grid: Dictionary = _core_grid if core else _route_grid
	var ci := Vector2i(floori(p.x / ROUTE_CELL), floori(p.y / ROUTE_CELL))
	var best := INF
	var bq := Vector2.INF
	for r in 80:
		if best <= (r - 1) * ROUTE_CELL:
			break  # renkaan r solut ovat vähintään (r - 1) * ROUTE_CELL päässä
		if (r - 1) * ROUTE_CELL > enint:
			break
		for j in range(ci.y - r, ci.y + r + 1):
			var edge := j == ci.y - r or j == ci.y + r
			for i in range(ci.x - r, ci.x + r + 1, 1 if edge else 2 * r):
				var sg: Array = grid.get(Vector2i(i, j), [])
				for k in range(0, sg.size(), 2):
					var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, sg[k], sg[k + 1])
					var d := p.distance_squared_to(q)
					if d < best * best or bq == Vector2.INF:
						best = sqrt(d)
						bq = q
	return bq


func route_dist(p: Vector2, core := false, enint := INF) -> float:
	var q := route_nearest(p, core, enint)
	return INF if q == Vector2.INF else p.distance_to(q)


## Onko reitti alle m metrin päässä (nopea myös kaukana reitistä).
func route_lahella(p: Vector2, m: float) -> bool:
	var q := route_nearest(p, false, m)
	return q != Vector2.INF and p.distance_to(q) < m


## Pehmeä seinä: reitin vyöhykkeen (VAALA_RAJA_M) ulkopuolelta paikka projisoidaan lähimmän reittipisteen
## ympärille piirretyn levyn reunalle (tangentiaalinen liike säilyy: liukuu reunaa pitkin). p: Vaalan kehys.
func reach_clamp(p: Vector3) -> Vector3:
	var xz := Vector2(p.x, p.z)
	var M: GDScript = load(MOKKI_PATH)
	if alue == "neittava":
		# Neittävän kartta päättyy oikean alueen reunaan (ulos vain rajalta B mopolla, mopo_trip.gd): reunalle takaisin
		# etäisyyskentän gradienttia pitkin.
		var sd: float = M.real_sd(xz)
		if sd <= 0.0:
			return p
		var e := 0.5
		var g := Vector2(M.real_sd(xz + Vector2(e, 0)) - M.real_sd(xz - Vector2(e, 0)),
			M.real_sd(xz + Vector2(0, e)) - M.real_sd(xz - Vector2(0, e))).normalized()
		var qn := xz - g * (sd + 0.5)
		return Vector3(qn.x, h(qn.x, qn.y) + maxf(p.y - h(p.x, p.z), 0.0), qn.y)
	if alue != "vaala" and M.real_sd(xz) < 0.0:
		return p  # mökin kävelyalue (Paapeli, Kaisua) ja sen tiet ovat vapaasti ajettavia, vaikka reitti on yli rajan päässä
	var n := route_nearest(xz)
	if n == Vector2.INF:
		return p
	var d := xz.distance_to(n)
	if d <= VAALA_RAJA_M:
		return p
	var q := n + (xz - n) / d * VAALA_RAJA_M
	return Vector3(q.x, h(q.x, q.y) + maxf(p.y - h(p.x, p.z), 0.0), q.y)


## Suojattu rakennus ei poistu koskaan: nimetyt, hotelli, Gasthaus, työkkäri, Katja, Siitari, asema ja keep_old.
func _cull_protected(bd: Dictionary, id: int, pts: PackedVector2Array) -> bool:
	if str(bd.name) != "" or id in [HOTEL_ID, GASTHAUS_ID, TYOKKARI_ID, KATJA_ID, SIITARI_ID, station_id]:
		return true
	var ob := _obb(pts)
	return Taytto.keep_old({"l": maxf(ob.size.x, ob.size.y), "d": minf(ob.size.x, ob.size.y), "t": bd.type, "lv": bd.levels,
		"r": absf(_poly_area(pts)) / maxf(ob.size.x * ob.size.y, 0.01)})


## Poistaa data.buildings-listasta talot, jotka ovat yli VAALA_RAJA_M ydinreitistä (_core_grid; sivu- ja pohjoisteet eivät laske) (etäisyys = min keskipiste ja pohjan kärjet).
## Suojatut ovat itse reitin pisteitä (vyöhyke niiden ympärillä). Lista suodatetaan itse: täyttö, kartat ja minimap seuraavat.
func _cull_buildings() -> void:
	var prot: Array = []
	var items: Array = []
	for bd in data.buildings:
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		var protected := pts.size() >= 3 and _cull_protected(bd, int(bd.id), pts)
		items.append([bd, pts, protected])
		if protected:
			var c := Vector2.ZERO
			for q in pts:
				c += q
			prot.append(c / pts.size())
	_route_extra.append_array(prot)
	_route_build()
	var keep: Array = []
	var bins := [0, 0, 0, 0]
	var nprot := 0
	for it in items:
		var pts: PackedVector2Array = it[1]
		var dmin := INF
		if pts.size() >= 3:
			var c := Vector2.ZERO
			for q in pts:
				c += q
			dmin = route_dist(c / pts.size(), true, KARSINTA_HAKU)
			if dmin > VAALA_RAJA_M:
				for q in pts:
					dmin = minf(dmin, route_dist(q, true, KARSINTA_HAKU))
		else:
			dmin = 0.0
		bins[0 if dmin < 75.0 else (1 if dmin < 150.0 else (2 if dmin < 300.0 else 3))] += 1
		if it[2]:
			nprot += 1
		if dmin <= VAALA_RAJA_M or it[2]:
			keep.append(it[0])
	cull_stats = {"ennen": items.size(), "jalkeen": keep.size(), "poistettu": items.size() - keep.size(), "suojattu": nprot, "jakauma": bins}
	data.buildings = keep
	if B.diag():  # vain testiajoissa
		print("VAALA karsinta: ennen %d, jalkeen %d, poistettu %d, suojattu %d, etaisyysjakauma 0-75/75-150/150-300/300+ %s" % [
			items.size(), keep.size(), items.size() - keep.size(), nprot, "/".join(bins.map(func(v: int) -> String: return str(v)))])


func _on_side_road(pts: PackedVector2Array, grid: Dictionary) -> bool:
	for q in pts:
		for sg in grid.get(Vector2i(floori(q.x / 20.0), floori(q.y / 20.0)), []):
			if Geometry2D.get_closest_point_to_segment(q, sg[0], sg[1]).distance_to(q) < 1.6:
				return true
	# Polku voi kulkea myös vajan läpi ilman kulmaa lähellä: keskipiste.
	var c := Vector2.ZERO
	for q in pts:
		c += q
	c /= pts.size()
	for sg in grid.get(Vector2i(floori(c.x / 20.0), floori(c.y / 20.0)), []):
		if Geometry2D.get_closest_point_to_segment(c, sg[0], sg[1]).distance_to(c) < 3.0:
			return true
	return false


## Kulkeeko jokin sivutie tai polku pohjan läpi (yli 3 m pohjan sisällä)?
func _crossed_by_road(pts: PackedVector2Array, grid: Dictionary) -> bool:
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	var seen := {}
	for j in range(floori(lo.y / 20.0), floori(hi.y / 20.0) + 1):
		for i in range(floori(lo.x / 20.0), floori(hi.x / 20.0) + 1):
			for sg in grid.get(Vector2i(i, j), []):
				var key := str(sg)
				if seen.has(key):
					continue
				seen[key] = true
				var inside := 0.0
				for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([sg[0], sg[1]]), pts):
					for k in part.size() - 1:
						inside += part[k].distance_to(part[k + 1])
				if inside > 3.0:
					return true
	return false


## Kolmiointi ensimmäisen pisteen suhteen: Godot laskee alan 32-bittisillä luvuilla, ja kartan luvuilla (8000, −6000) alle
## muutaman neliön monikulmio jäi kolmioimatta.
static func _kolmioi(pts: PackedVector2Array) -> PackedInt32Array:
	var lahella := PackedVector2Array()
	for p in pts:
		lahella.append(p - pts[0])
	return Geometry2D.triangulate_polygon(lahella)


func _flat_roof(pts: PackedVector2Array, y: float, col: Color) -> void:
	var tris := _kolmioi(pts)
	_roofs.set_color(Color(col.r, col.g, col.b, FELT_ROOF))
	for ix in tris:
		_roofs.add_vertex(Vector3(pts[ix].x, y, pts[ix].y))


## Tasakattoisen ison talon (kauppa, halli, kerrostalo) yksityiskohdat, ettei se ole yksivärinen laatikko: värillinen
## otsapelti räystäällä, tumma sokkeli, syöksytorvet, sisäänkäynnin katos portaineen ja pylväineen sekä katolla
## ilmanvaihtokoneet ja hormit. Kaikki pohjan reunoista ja ovesta laskettuna, joten sopii siipi- ja L-pohjiin.
func _flat_details(pts: PackedVector2Array, y0: float, top: float, obb: Dictionary, door: Vector2, hsh: int) -> void:
	var bands := [Color(0.16, 0.34, 0.3), Color(0.55, 0.14, 0.12), Color(0.2, 0.3, 0.5), Color(0.34, 0.34, 0.37)]
	var band: Color = bands[(hsh / 11) % bands.size()]
	var plinth := Color(0.36, 0.36, 0.38, B.PINTA_BETONI)
	var bt := _raystaat.era(obb.center)
	var osa := func(m: PrimitiveMesh, p: Vector3, vari: Color, yaw := 0.0) -> void:
		bt.add(m, Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p), vari)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var d := b - a
		var len := d.length()
		if len < 1.0:
			continue
		d /= len
		var n := d.orthogonal()
		var m := (a + b) / 2.0
		if Geometry2D.is_point_in_polygon(m + n * 0.3, pts):
			n = -n
		var yaw := rad_to_deg(atan2(-d.y, d.x))
		var mq := m + n * 0.12
		osa.call(B.boxm(Vector3(len, 0.55, 0.1)), Vector3(mq.x, top - 0.15, mq.y), band, yaw)  # otsapelti
		var maa := y0  # rinteessä sokkeli ulottuu seinän alimpaan maahan, ei nauhana keskellä seinää
		for k in int(len) + 2:
			var g := a + d * minf(k, len) + n * 0.3
			maa = minf(maa, h(g.x, g.y))
		var sk := y0 + 0.475 - minf(y0 - 0.075, maa - 0.15)
		osa.call(B.boxm(Vector3(len, sk, 0.1)), Vector3(mq.x, y0 + 0.475 - sk / 2.0, mq.y), plinth, yaw)  # sokkeli
	if pts.size() <= 10:
		for q in pts:  # syöksytorvet kulmiin
			var dir := ((obb.center as Vector2) - q).normalized()
			var pq := q + dir * 0.1
			osa.call(B.cyl(0.05, 0.05, top - y0 - 0.2, 8), Vector3(pq.x, (top + y0) / 2.0 - 0.1, pq.y), Color(0.55, 0.56, 0.58))
	# Sisäänkäynti: katos, pylväät ja portaat oven eteen (ulos = pohjan pitkän sivun normaali oven puolelle).
	var ay: Vector2 = obb.ay
	var out := ay if ay.dot(door - (obb.center as Vector2)) > 0.0 else -ay
	var yaw_o := rad_to_deg(atan2(out.x, out.y))
	var cq := door + out * 1.0
	B.kamerakatto_verkosta(B.mesh(self, B.boxm(Vector3(3.6, 0.18, 2.0)), Vector3(cq.x, y0 + 3.0, cq.y), band, Vector3(0, yaw_o, 0)))
	var sd := Vector2(-out.y, out.x)
	for sx: float in [-1.5, 1.5]:
		var pp := door + out * 1.85 + sd * sx
		var pm := h(pp.x, pp.y) - 0.15  # tolppa maahan asti rinteessäkin
		osa.call(B.cyl(0.06, 0.06, y0 + 2.95 - pm, 8), Vector3(pp.x, (y0 + 2.95 + pm) / 2.0, pp.y), Color(0.85, 0.85, 0.82))
	var st := door + out * 0.9
	var oy := maxf(h(door.x, door.y) + 0.1, y0 - 0.1)  # oven alareuna (_door)
	osa.call(B.boxm(Vector3(3.2, 0.16, 1.5)), Vector3(st.x, oy - 0.1, st.y), Color(0.55, 0.54, 0.52), yaw_o)
	# Katolla ilmanvaihtokoneita ja hormeja pohjan sisällä.
	var ax: Vector2 = obb.ax
	var sz: Vector2 = obb.size
	var k := 0
	for off: Vector2 in [Vector2(-0.28, 0.1), Vector2(0.05, -0.15), Vector2(0.3, 0.12), Vector2(-0.05, 0.2)]:
		var rq: Vector2 = obb.center + ax * sz.x * off.x + ay * sz.y * off.y
		if not Geometry2D.is_point_in_polygon(rq, pts) or not Geometry2D.is_point_in_polygon(rq + ax * 1.4, pts) \
				or not Geometry2D.is_point_in_polygon(rq - ax * 1.4, pts):
			continue
		var ryaw := rad_to_deg(-obb.angle)
		if k % 2 == 0:
			osa.call(B.boxm(Vector3(2.4, 1.1, 1.3)), Vector3(rq.x, top + 0.55, rq.y), Color(0.7, 0.71, 0.72), ryaw)
			osa.call(B.boxm(Vector3(2.5, 0.1, 1.4)), Vector3(rq.x, top + 1.15, rq.y), Color(0.45, 0.46, 0.48), ryaw)
		else:
			osa.call(B.cyl(0.3, 0.3, 1.6, 10), Vector3(rq.x, top + 0.8, rq.y), Color(0.5, 0.5, 0.52))
			osa.call(B.cyl(0.45, 0.3, 0.2, 10), Vector3(rq.x, top + 1.7, rq.y), Color(0.35, 0.35, 0.37))
		k += 1


## Portaat oville, jotka jäävät rinteessä maan yläpuolelle (vaala_liikkeet.gd portaat).
func _ovien_portaat() -> void:
	var n := 0
	for laji: Array in [[_doors, 2.1, 1.55], [_doors_katos, 3.2, PORRAS_KATOS], [_shop_doors, 3.2, PORRAS_KATOS]]:
		for o: Transform3D in laji[0]:
			var u := Vector2(o.basis.z.x, o.basis.z.z).normalized()
			var s := u.orthogonal() * (float(laji[1]) / 2.0 + 0.5)
			var a := Vector2(o.origin.x, o.origin.z)
			var b := a + u * (float(laji[2]) + Liikkeet.porrasmaara(self, o, laji[2]) * Liikkeet.ETENEMA + 2.0)
			clear_trees_poly(PackedVector2Array([a - s, a + s, b + s, b - s]))  # puu ei oven edessä
			if Liikkeet.portaat(self, o, laji[1], laji[2]):
				n += 1
				if B.diag():
					print("VAALA ovitasanne (%.1f, %.1f): %d askelmaa" % [a.x, a.y, Liikkeet.porrasmaara(self, o, laji[2])])
	print("VAALA ovia maan yläpuolella: %d (tasanne ja portaat)" % n)


## Tasakaton räystäskaide (0,5 m) seinän materiaalilla.
func _parapet(pts: PackedVector2Array, y: float, col: Color, kind: float) -> void:
	_prism(pts, y - 0.1, y + 0.5, col.darkened(0.08), kind)
	Raystaat.reunapelti(_raystaat.era(pts[0]), pts, y + 0.5, Color(0.31, 0.32, 0.34))
	_walls.set_color(Color(0.4, 0.4, 0.42, CONCRETE))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := (b - a).normalized().orthogonal() * 0.25
		_quad(_walls, Vector3(a.x - n.x, y + 0.5, a.y - n.y), Vector3(b.x - n.x, y + 0.5, b.y - n.y),
			Vector3(b.x + n.x, y + 0.5, b.y + n.y), Vector3(a.x + n.x, y + 0.5, a.y + n.y))


## Harjakatto suunnatun laatikon päälle: harja pitkän sivun suuntaan, päätykolmiot seinän värillä, räystäät 0,5 m
## ja otsalaudat.
func _gable(obb: Dictionary, y: float, rise: float, col: Color, wall_col := Color(0.93, 0.92, 0.88), wall_kind := WOOD,
		roof_kind := SEAM_ROOF, kourut := true) -> void:
	Raystaat.harja(_raystaat.era(obb.center), obb, y, rise, 0.5, false, Raystaat.VALKO, kourut, h, obb.get("pts", PackedVector2Array()))
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var c: Vector2 = obb.center
	var hx: float = obb.size.x / 2.0 + 0.5
	var hy: float = obb.size.y / 2.0 + 0.5
	var siipi: bool = obb.get("siipi", false)  # -x-pää jää rungon katon sisään (raystaat.gd siivet)
	var hs: float = -obb.size.x / 2.0 if siipi else -hx
	var p := func(u: float, v: float, yy: float) -> Vector3:
		var q := c + ax * u + ay * v
		return Vector3(q.x, yy, q.y)
	var ridge := y + rise
	var drop := rise / maxf(obb.size.y / 2.0, 0.5) * 0.5
	_roofs.set_color(Color(col.r, col.g, col.b, roof_kind))
	_quad(_roofs, p.call(hs, -hy, y - drop), p.call(hx, -hy, y - drop), p.call(hx, 0, ridge), p.call(hs, 0, ridge))
	_quad(_roofs, p.call(hs, hy, y - drop), p.call(hs, 0, ridge), p.call(hx, 0, ridge), p.call(hx, hy, y - drop))
	# Harjapelti.
	_roofs.set_color(Color(col.r * 0.8, col.g * 0.8, col.b * 0.8, FELT_ROOF))
	_quad(_roofs, p.call(hs, -0.15, ridge - 0.05), p.call(hx, -0.15, ridge - 0.05), p.call(hx, 0, ridge + 0.08), p.call(hs, 0, ridge + 0.08))
	_quad(_roofs, p.call(hs, 0.15, ridge - 0.05), p.call(hs, 0, ridge + 0.08), p.call(hx, 0, ridge + 0.08), p.call(hx, 0.15, ridge - 0.05))
	var paadyt: Array = [1.0] if siipi else [-1.0, 1.0]
	var ex: float = obb.size.x / 2.0
	var ey: float = obb.size.y / 2.0
	_walls.set_color(Color(wall_col.r, wall_col.g, wall_col.b, wall_kind))
	for s: float in paadyt:
		Kierto.kolmio(_walls, p.call(s * ex, -ey, y), p.call(s * ex, ey, y), p.call(s * ex, 0, ridge), Vector3(ax.x, 0, ax.y) * s)
	# Otsalaudat valkoisina päätyihin.
	_walls.set_color(Color(0.95, 0.95, 0.93, PLASTER))
	for s: float in paadyt:
		var u: float = s * (hx + 0.02)
		for sv in [-1.0, 1.0]:
			_quad(_walls, p.call(u, sv * hy, y - drop), p.call(u, 0, ridge), p.call(u, 0, ridge + 0.22), p.call(u, sv * hy, y - drop + 0.22))


## Ikkunat seinille kerroksittain (tummat heijastavat lasit, valkoiset karmit, puitteet ja vesipelti). Liiketiloissa
## maantasoon leveät näyteikkunat.
## size = ikkunan koko suhteessa perusikkunaan (1,1 x 1,3 m): isot ikkunat rikkovat laajat seinäpinnat.
## skip_out: alimmista skip_lv kerroksesta jätetään pois sivu, jonka ulkonormaali on tämä (oma julkisivu, esim. _kirppis_front).
func _windows(pts: PackedVector2Array, y0: float, levels: int, wall_h := 3.2, shop := false, door := Vector2(INF, INF),
		size := Vector2.ONE, door_r := 1.4, door2 := Vector2(INF, INF), skip_out := Vector2.ZERO, skip_lv := 1) -> void:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var storey := wall_h / maxf(levels, 1)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var L := a.distance_to(b)
		if L < 3.0:
			continue
		var dir := (b - a) / L
		var out := dir.orthogonal()
		if out.dot((a + b) / 2.0 - c) < 0.0:
			out = -out
		var sy := minf(size.y, storey * 0.62 / 1.3)
		var basis := Basis(Vector3.UP, atan2(out.x, out.y)) * Basis.from_scale(Vector3(size.x, sy, 1.0))
		var n := int(L / (1.4 + 1.3 * size.x))
		for lv in levels:
			if shop and lv == 0 and L > 8.0:
				var m := int(L / 3.2)
				# Rinteessä alareuna nousee maan päälle (karmi 3,1 × 2,6 m, yläreuna y0 + 2,7): koko seinällä sama korkeus.
				var kork := 2.6
				for w in m * 2 + 1:
					var g := a + dir * (L * w / (m * 2.0)) + out * 0.54
					kork = minf(kork, y0 + 2.7 - h(g.x, g.y) - 0.08)
				if kork < 0.9:
					continue
				for w in m:
					var q := a + dir * (L * (w + 0.5) / m) + out * 0.04
					if q.distance_to(door) < 2.75:  # ikkuna (3 m) ei oven (2,1 m) päälle
						continue
					var sb := Basis(Vector3.UP, atan2(out.x, out.y)) * Basis.from_scale(Vector3(1.0, kork / 2.6, 1.0))
					var sp := Vector3(q.x, y0 + 2.7 - kork / 2.0, q.y)
					_shop_frames.append(Transform3D(sb, sp))
					_shop_glass.append(Transform3D(sb, sp + Vector3(out.x, 0, out.y) * 0.02))
				continue
			if lv < skip_lv and out.dot(skip_out) > 0.9:
				continue
			for w in n:
				var q := a + dir * (L * (w + 0.5) / n) + out * 0.04
				if lv == 0 and (q.distance_to(door) < door_r or q.distance_to(door2) < 1.4):
					continue
				var xf := Transform3D(basis, Vector3(q.x, y0 + minf(1.5, storey * 0.55) + lv * storey + 0.1 * (sy - 1.0), q.y))
				_win_frames.append(xf)


## toward: tie.json door_to (kauppatie), kun päätie on yli 60 m:n päässä (nearest ei löydä sitä) ja kyltti jäisi origoon.
func _face_road(node: Node3D, obb: Dictionary, toward := Vector2.INF) -> void:
	var to_road := toward - (obb.center as Vector2)
	var ay: Vector2 = obb.ay
	if toward == Vector2.INF:
		var ni: Array = nearest(Vector3(obb.center.x, 0, obb.center.y))
		if ni[0] < 0:
			to_road = ay  # pääreitti yli 60 m:n päässä: samalle sivulle kuin ovi (_door). Ennen kyltti jäi kartan nollapisteeseen.
		else:
			var rp := road_pos(ni[0])
			to_road = Vector2(rp.x, rp.z) - (obb.center as Vector2)
	var side := ay if ay.dot(to_road) > 0.0 else -ay
	var c: Vector2 = obb.center + side * ((obb.size as Vector2).y / 2.0 + 0.08)
	node.position.x = c.x
	node.position.z = c.y
	node.rotation.y = atan2(side.x, side.y)


## Talojen nimikyltit oikealle seinälle ja vapaaseen kohtaan: pohjan suorakaide ulottuu L-talossa seinän yli, ja ikkunat, vesipellit
## ja ovikatokset kulkivat tekstin läpi. Kutsutaan, kun kaikki ikkunat ja ovet on kerätty.
func _sovita_kyltit() -> void:
	for sk: Array in _seinakyltit:
		var n: Node3D = sk[0]
		var pts: PackedVector2Array = sk[1]
		var ulos := Vector2(n.basis.z.x, n.basis.z.z).normalized()
		var sivu := Vector2(n.basis.x.x, n.basis.x.z).normalized()
		var p := Vector2(n.position.x, n.position.z)
		var paras := INF
		var vali := Vector2.ZERO  # seinän päät kyltin leveyssuunnassa
		var syv := 0.0
		for i in pts.size():
			var a := pts[i] - p
			var b := pts[(i + 1) % pts.size()] - p
			if a.distance_to(b) < 2.0 or absf((b - a).normalized().dot(ulos)) > 0.1:
				continue
			var keski := (a + b) / 2.0
			if Geometry2D.is_point_in_polygon(p + keski + ulos * 0.3, pts):
				continue  # takaseinä
			var x0 := minf(a.dot(sivu), b.dot(sivu))
			var x1 := maxf(a.dot(sivu), b.dot(sivu))
			var ohi := maxf(maxf(x0, -x1), 0.0) + maxf(float(n.get_meta("width")) + 0.3 - (x1 - x0), 0.0) + absf(keski.dot(ulos)) * 0.5
			if ohi < paras:
				paras = ohi
				vali = Vector2(x0, x1)
				syv = keski.dot(ulos)
		if paras == INF:
			continue
		n.position += Vector3(ulos.x, 0, ulos.y) * (syv + Kyltit.seinasta(n))
		var w: float = n.get_meta("width")
		if w > vali.y - vali.x - 0.3:
			Kyltit.skaalaa(n, maxf((vali.y - vali.x - 0.3) / w, 0.5))
			w *= n.scale.x
		var x := clampf(0.0, vali.x + w / 2.0 + 0.1, maxf(vali.y - w / 2.0 - 0.1, vali.x + w / 2.0 + 0.1))
		n.position += Vector3(sivu.x, 0, sivu.y) * x
		vali -= Vector2(x, x)
		var e: Array[Rect2] = []
		Kyltit.esteet(n, _win_frames, Rect2(-0.6, -0.72, 1.2, 1.38), e)
		Kyltit.esteet(n, _shop_frames, Rect2(-1.55, -1.3, 3.1, 2.6), e)
		Kyltit.esteet(n, _doors, Rect2(-0.9, -0.3, 1.8, 3.05), e)  # lippa 2,59 m:ssä, sen yllä katsojan kulmaa varten 15 cm
		Kyltit.esteet(n, _garage_doors, Rect2(-1.7, 0.0, 3.4, 3.0), e)
		Kyltit.esteet(n, _balconies, Rect2(-1.4, -0.1, 2.8, 1.2), e)
		if sk.size() > 3:  # lappu silmän korkeudella: ikkunassa puitteen edessä, muuten seinässä
			var oma := Rect2(-w / 2.0, -float(n.get_meta("height")) / 2.0, w, n.get_meta("height"))
			var ikk: Array[Rect2] = []
			Kyltit.esteet(n, _win_frames, Rect2(-0.5, -0.6, 1.0, 1.2), ikk)
			ikk = ikk.filter(func(q: Rect2) -> bool: return q.intersects(oma))
			if not ikk.is_empty():  # tavallinen ikkuna: lappu sen levyiseksi ja keskelle ruutua, ei ikkunan reunan yli seinälle
				Kyltit.skaalaa(n, minf(0.92 / float(n.get_meta("width")), 1.0))
				var q := ikk[0].get_center()
				n.position += Vector3(sivu.x, 0, sivu.y) * q.x + Vector3(0, q.y, 0)
			else:  # näyteikkuna: kokonaan yhden ruudun eteen, ei puoliksi seinälle tai kahden ikkunan väliin
				var nayte: Array[Rect2] = []
				Kyltit.esteet(n, _shop_frames, Rect2(-1.34, -1.2, 2.68, 2.4), nayte)  # lasi, ei karmin päälle
				for q: Rect2 in nayte:
					if q.intersects(oma):
						n.position += Vector3(sivu.x, 0, sivu.y) * clampf(0.0, minf(q.position.x + w / 2.0, q.get_center().x), maxf(q.end.x - w / 2.0, q.get_center().x))
						break
			if e.any(func(q: Rect2) -> bool: return q.intersects(oma)):
				n.position += Vector3(ulos.x, 0, ulos.y) * 0.12
			continue
		var ala := h(n.position.x, n.position.z) + 2.2 - n.position.y
		var alue := Rect2(vali.x + 0.1, ala, vali.y - vali.x - 0.2, float(sk[2]) - 0.1 - n.position.y - ala)
		var ok := Kyltit.vaista(n, e, alue, Vector2(6.0, 2.5))
		if not ok:  # kapea väli: pienempi kyltti
			Kyltit.skaalaa(n, n.scale.x * 0.7)
			ok = Kyltit.vaista(n, e, alue, Vector2(6.0, 2.5))
		var pc := Vector2(n.position.x, n.position.z)
		var lev := sivu * (float(n.get_meta("width")) * n.scale.x / 2.0 + 0.8)
		clear_trees_poly(PackedVector2Array([pc - lev, pc + lev, pc + lev + ulos * 5.0, pc - lev + ulos * 5.0]))  # puu ei peitä nimeä
		if B.diag():
			print("KYLTTI seinällä %s: %s, korkeus maasta %.1f, koko x%.2f" % [n.get_meta("kyltti"), "ok" if ok else "EI VAPAATA KOHTAA",
				n.position.y - h(n.position.x, n.position.z), n.scale.x])


## Hotelli-Ravintola Siitari (Vaalantie 12): OSM:n pohja 25,3 x 17,2 m. Tumma puuverhous, isot ikkunat tielle,
## lasiovi ja katos pysäköintipaikan puolella, terassi kaiteineen, valomainos "SIITARI" katolla.
func _build_siitari(pts: PackedVector2Array, body: StaticBody3D) -> void:
	var obb := _obb(pts)
	var base := INF
	for p in pts:
		base = minf(base, h(p.x, p.y))
	base -= 0.2
	var wall_h := 4.2
	var wood := Color(0.36, 0.22, 0.13)
	_prism(pts, base, base + wall_h, wood, WOOD, wall_h)
	_gable(obb, base + wall_h, 2.4, Color(0.2, 0.2, 0.22), wood, WOOD, SEAM_ROOF)
	var cs := B.box_shape(Vector3(obb.size.x, wall_h + 3.0, obb.size.y), Vector3.ZERO)
	cs.transform = Transform3D(Basis(Vector3.UP, -obb.angle), Vector3(obb.center.x, base + wall_h / 2.0, obb.center.y))
	body.add_child(cs)
	_bld_polys.append(pts)  # pohja ajoalueen ulkopuolelle (_clear_buildings)
	# Pääty ja pitkä sivu tien puolella: kumpi pitkä sivu on lähempänä Vaalantietä.
	var ni: Array = nearest(Vector3(obb.center.x, 0, obb.center.y))
	var rp := road_pos(ni[0])
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var front: Vector2 = ay if ay.dot(Vector2(rp.x, rp.z) - obb.center) > 0.0 else -ay
	var c: Vector2 = obb.center
	var hx: float = obb.size.x / 2.0
	var hy: float = obb.size.y / 2.0
	var yaw := atan2(front.x, front.y)
	var at := func(u: float, v: float, y: float) -> Vector3:
		var q := c + ax * u + front * v
		return Vector3(q.x, base + y, q.y)
	# Isot ravintolaikkunat tien puolelle.
	for u in [-8.5, -4.5, -0.5, 3.5]:
		B.mesh(self, B.boxm(Vector3(3.0, 1.9, 0.08)), at.call(u, hy + 0.04, 1.9), Color(0.9, 0.88, 0.8), Vector3(0, rad_to_deg(yaw), 0))
		B.mesh(self, B.boxm(Vector3(2.8, 1.7, 0.09)), at.call(u, hy + 0.05, 1.9), Color(0.95, 0.8, 0.45), Vector3(0, rad_to_deg(yaw), 0))
	# Takasivulle (pysäköinti) keittiön ja salin ikkunat ja takapäätyyn kaksi: ei umpiseinää.
	var wb := Basis(Vector3.UP, atan2(-front.x, -front.y)) * Basis.from_scale(Vector3(1.4, 1.2, 1.0))
	var nu := int((hx * 2.0 - 3.0) / 3.4)
	for k in nu:
		var u := -hx + 1.5 + (k + 0.5) * (hx * 2.0 - 3.0) / nu
		var xf := Transform3D(wb, at.call(u, -hy - 0.04, 1.9))
		_win_frames.append(xf)
	var eb := Basis(Vector3.UP, atan2(-ax.x, -ax.y)) * Basis.from_scale(Vector3(1.3, 1.2, 1.0))
	for v in [-hy * 0.5, hy * 0.5]:
		var q2: Vector2 = c - ax * (hx + 0.04) + front * v
		var xf := Transform3D(eb, Vector3(q2.x, base + 1.9, q2.y))
		_win_frames.append(xf)
	# Valomainos katon lappeella.
	var logo := Kyltit.valolaatikko(self, "SIITARI", Color(0.55, 0.05, 0.06), Color(1.0, 0.92, 0.6), {"font": 170, "fontti": "funkis", "kork": 1.3,
		"syv": 0.22, "kehys": Color(0.3, 0.02, 0.03)})
	logo.position = at.call(-2.5, hy + 0.455, wall_h + 0.1)  # räystään etupuolelle (räystäs 0,5 m, _gable): räystäs kulki tekstin yli
	logo.rotation.y = yaw
	var sub := Kyltit.irtokirjaimet(self, "HOTELLI-RAVINTOLA", Color(0.98, 0.95, 0.85), 0.3, {"fontti": "funkis"})
	sub.position = at.call(-2.5, hy + 0.005, wall_h - 0.95)
	sub.rotation.y = yaw
	# Ovi päädyssä (pysäköinnin puolella, +x) ja lippakatos.
	var door_u := hx
	var dq := c + ax * (door_u + 0.05) + front * (hy - 3.0)
	siitari_door = Vector3(dq.x, base + 0.2, dq.y)
	siitari_yaw = atan2(ax.x, ax.y)
	Liikkeet.siitari(self, siitari_door, siitari_yaw)
	# Päätyseinän loppuosa: salin ikkunat, ettei seinä ole umpinainen.
	var pb := Basis(Vector3.UP, siitari_yaw) * Basis.from_scale(Vector3(1.5, 1.1, 1.0))
	var pv := hy - 3.0 - 5.2
	while pv > -hy + 1.4:
		var pq2: Vector2 = c + ax * (hx + 0.04) + front * pv
		var pxf := Transform3D(pb, Vector3(pq2.x, base + 2.1, pq2.y))
		_win_frames.append(pxf)
		pv -= 3.6
	# Terassi tien puolella (terassi.gd): lautakansi, kaide, muovikalusteet ja punaiset aurinkovarjot; kulkuaukko oven puolella.
	var deck_c := c + front * (hy + 2.3) + ax * (-2.5)
	var ter_yaw := atan2(front.x, front.y)
	var ter_x := Vector2(front.y, -front.x)  # terassin +X
	var deck_y := -INF
	for u: float in [-7.0, 0.0, 7.0]:
		for w: float in [-2.3, 2.3]:
			var kq := deck_c + ter_x * u + front * w
			deck_y = maxf(deck_y, h(kq.x, kq.y) + 0.16)
	var maa := func(q: Vector2) -> float:
		var mq := deck_c + ter_x * q.x + front * q.y
		return h(mq.x, mq.y) - deck_y
	var ter := Terassi.rakenna(Vector2(14.0, 4.6), maa, 1.0 if ter_x.dot(ax) > 0.0 else -1.0)
	ter.position = Vector3(deck_c.x, deck_y, deck_c.y)
	ter.rotation.y = ter_yaw
	add_child(ter)
	# Mopon paikka oven edessä pysäköintipaikan reunassa.
	var pq := c + ax * (hx + 5.0) + front * (hy - 1.0)
	siitari_park = Vector3(pq.x, h(pq.x, pq.y), pq.y)
	_siitari_lot(c, ax, front, hx, hy)


## Parkkipaikka Siitarin eteen, terassin ja Vaalantien väliin: autopaikkarivi (nokka rakennukseen päin) ja ajokaista,
## valkoiset ruutuviivat, P-kyltti ja muutaman asiakkaan auto. Syvyys sovitetaan terassin ja tien väliin (nearest).
## Polygoni lisätään data.parkings-listaan, jotta ajoalue (mopo) kattaa sen; mopon paikka (siitari_park) on päädyssä.
const LOT_BAY_W := 2.6
const LOT_BAY_D := 5.0
const LOT_MAX_CARS := 3  # Siitarin ja K-Marketin pihoilla vain muutama auto


func _siitari_lot(c: Vector2, ax: Vector2, front: Vector2, hx: float, hy: float) -> void:
	var v0 := hy + 5.6  # terassin kaiteen takaa
	var fw := c + front * (hy + 8.0)
	var ni: Array = nearest(Vector3(fw.x, 0, fw.y))
	var road_hw: float = road[ni[0]][4]
	# ni[1] = etäisyys tien keskiviivaan pisteestä hy + 8; tilaa v0:sta tien reunaan:
	var avail: float = (ni[1] as float) - road_hw - 1.2 + (hy + 8.0 - v0)
	var aisle := clampf(avail - LOT_BAY_D, 0.0, 6.0)
	var ua := -hx - 1.0
	var nb := int((hx * 2.0 + 5.0) / LOT_BAY_W)
	_lot_build(c, ax, front, ua, nb, v0, aisle, [])


## Merkitty parkkipaikka: asfaltti, ruutuviivat, autot (ohita = paikat, jotka jätetään tyhjiksi, [Vector2]) ja P-kyltti.
## Paikallinen kehys: u = ax-suunta, v = front-suunta (rakennuksesta pois); rivi alkaa v0:sta ja ajokaista on rivin takana.
func _lot_build(c: Vector2, ax: Vector2, front: Vector2, ua: float, nb: int, v0: float, aisle: float, skip: Array,
		gravel := false) -> Array[Vector2]:
	var ub := ua + nb * LOT_BAY_W
	var v1 := v0 + LOT_BAY_D + aisle
	var q := func(u: float, v: float) -> Vector2: return c + ax * u + front * v
	var poly := PackedVector2Array([q.call(ua, v0), q.call(ub, v0), q.call(ub, v1), q.call(ua, v1)])
	var arr: Array = []
	for pt in poly:
		arr.append([pt.x, pt.y])
	data.parkings.append(arr)
	var asph := SurfaceTool.new()
	asph.begin(Mesh.PRIMITIVE_TRIANGLES)
	if gravel:
		_sorapinta(asph, poly, LIFT_GRAVEL)  # asfalttitien reunan alle
	else:
		_poly_surface(asph, poly, LIFT_ASPHALT)
	var mi := MeshInstance3D.new()
	mi.mesh = asph.commit()
	mi.material_override = _surf_mat("gravel" if gravel else "asphalt")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := func(a: Vector2, b: Vector2) -> void: _ribbon(lines, PackedVector2Array([a, b]), 0.06, LIFT_DASH)
	for k in nb + 1:
		seg.call(q.call(ua + k * LOT_BAY_W, v0), q.call(ua + k * LOT_BAY_W, v0 + LOT_BAY_D))
	seg.call(q.call(ua, v0 + LOT_BAY_D), q.call(ub, v0 + LOT_BAY_D))
	if not gravel:  # soralla ei ruutuviivoja
		var lm := MeshInstance3D.new()
		lm.mesh = lines.commit()
		lm.material_override = _surf_mat("dash")
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lm)
	var cols := [Color(0.5, 0.12, 0.1), Color(0.2, 0.3, 0.45), Color(0.75, 0.75, 0.72), Color(0.18, 0.2, 0.2), Color(0.55, 0.5, 0.3)]
	var yaw := rad_to_deg(atan2(front.x, front.y))
	var n := 0
	var placed: Array[Vector2] = []
	for k in nb:
		if n >= LOT_MAX_CARS:
			break
		if (k * 7 + 3) % 5 < 2:
			continue  # jokin paikka vapaa
		var cp: Vector2 = q.call(ua + (k + 0.5) * LOT_BAY_W, v0 + LOT_BAY_D / 2.0)
		if skip.any(func(sp: Vector2) -> bool: return sp.distance_to(cp) < 2.0):
			continue
		B.parked_car(self, Vector3(cp.x, h(cp.x, cp.y) + 0.1, cp.y), yaw + 180.0 + (3.0 if k % 2 == 0 else -2.0), cols[n % cols.size()])
		placed.append(cp)
		n += 1
	var pp: Vector2 = q.call(ua - 0.8, v0 + 0.5)
	var pole := B.sign_pole(self, Vector3(pp.x, h(pp.x, pp.y), pp.y), 2.3)
	var plate := Merkit.merkki(pole, "pysakointi")
	plate.position = Vector3(front.x, 0, front.y).normalized() * 0.037 + Vector3(0, 1.95, 0)
	plate.rotation.y = atan2(front.x, front.y)
	if B.diag():  # vain testiajoissa
		print("VAALA parkki: %d paikkaa, %d autoa, kaista %.1f m" % [nb, n, aisle])
	return placed


## Taksitolppa matkakeskuksen Zabukin parkin päässä (OSM:n taksiasema on matkakeskuksella): taksi parkin ensimmäisessä
## ruudussa, tolppa ja TAKSI-kyltti ruudun ulkopuolella, kuski ratissa ja radio. Ovi "vtaksi": taksivalikko (main.gd).
## tp = ruudun keskipiste, ax = rivin suunta (tolppa -ax-puolella), front = ajokaistalle päin.
var vtaxi_face := Vector3.ZERO


func _build_taxi_stand(tp: Vector2, ax: Vector2, front: Vector2) -> void:
	var yaw := atan2(front.x, front.y)
	var tpos := Vector3(tp.x, h(tp.x, tp.y) + 0.1, tp.y)
	Merkit.tolpassa(self, tpos - Vector3(ax.x, 0, ax.y) * 1.9, Vector3(front.x, 0, front.y), ["taksi"], 2.55)  # ennen merkki oli irti tolpan sivussa
	var body := StaticBody3D.new()
	body.position = tpos
	body.rotation.y = yaw + PI
	add_child(body)
	body.add_child(B.box_shape(Vector3(1.8, 1.4, 4.2), Vector3(0, 0.8, 0)))
	load("res://scripts/vehicles.gd").taxi(body, "TXI-808")
	var driver := Looks.make(body, Looks.TAXI_DRIVER)
	driver.play("Driving", 0.0)
	load("res://scripts/vehicles.gd").istuta(driver, "mercedes", "kuski")  # lantio istuimelle, jalat lattialle, kädet ratille
	for f in Sfx.MUSIC_FILES:
		if ResourceLoader.exists(f):
			var st: AudioStream = load(f).duplicate()
			Sfx._set_loop(st)
			var radio := AudioStreamPlayer3D.new()
			radio.stream = st
			radio.bus = "Music"
			radio.volume_db = -14.0
			radio.unit_size = 2.5
			radio.max_distance = 16.0
			radio.position = Vector3(0, 1.0, 0)
			radio.autoplay = true
			body.add_child(radio)
			break
	# Ovi taksin viereen (kuljettajan puolelle, parkin ajokaistalle päin).
	var dp := tp + front * (LOT_BAY_D / 2.0 + 1.2)
	vtaxi_pos = Vector3(dp.x, h(dp.x, dp.y), dp.y)
	vtaxi_face = Vector3(front.x, 0, front.y)
	doors.append({"id": "vtaksi", "pos": vtaxi_pos, "out": Vector3(-front.x, 0, -front.y), "r": 6.0, "walk": true,
		"text": "Taksille: retket"})


## K-Marketin piha: merkitty parkkipaikka kadun puolella, penkin mummot ja rollaattorimummo oven vieressä
## sekä rollaattorimummo. Taksitolppa on matkakeskuksen parkissa (_build_taxi_stand).
var vtaxi_pos := Vector3.ZERO
var mummot: Node3D


func _build_kmarket_yard() -> void:
	if kmarket_door == Vector3.ZERO:
		return
	var c := Vector2(kmarket_center.x, kmarket_center.z)
	var ax := Vector2(kmarket_along.x, kmarket_along.z)
	var front := Vector2(kmarket_face.x, kmarket_face.z)
	var hx := kmarket_half.x
	var hy := kmarket_half.y
	var v0 := hy + 2.4
	var probe := c + front * (hy + 8.0)
	var ni: Array = nearest(Vector3(probe.x, 0, probe.y))
	var avail: float = (ni[1] as float) - float(road[ni[0]][4]) - 1.2 + (hy + 8.0 - v0)
	var aisle := clampf(avail - LOT_BAY_D, 0.0, 6.0)
	var ua := -hx - 1.0
	var nb := int((hx * 2.0 + 2.0) / LOT_BAY_W)
	# Marjanostajan ruudut parkin siitä päästä, joka on kauempana ovesta (mummot ovat oven vieressä).
	var door_u0 := (Vector2(kmarket_door.x, kmarket_door.z) - c).dot(ax)
	var ostaja_k := [nb - 1, nb - 2] if door_u0 < 0.0 else [0, 1]  # [auto, pöytä]
	var bay := func(k: int) -> Vector2: return c + ax * (ua + (k + 0.5) * LOT_BAY_W) + front * (v0 + LOT_BAY_D / 2.0)
	_lot_build(c, ax, front, ua, nb, v0, aisle, [bay.call(ostaja_k[0]), bay.call(ostaja_k[1])])
	_build_marjaostaja(bay.call(ostaja_k[0]), bay.call(ostaja_k[1]), ax * (1.0 if ostaja_k[0] > ostaja_k[1] else -1.0), front)
	var yaw := atan2(front.x, front.y)
	# Mummot penkillä ja rollaattorin kanssa seinustalla, oven vieressä.
	var door_u := (Vector2(kmarket_door.x, kmarket_door.z) - c).dot(ax)
	var mu := clampf(door_u + (-7.0 if door_u > 0.0 else 7.0), -hx + 4.0, hx - 4.0)
	var mq := c + ax * mu + front * (hy + 0.7)
	mummot = Mummot.new()
	mummot.position = Vector3(mq.x, h(mq.x, mq.y) + LIFT_ASPHALT, mq.y)  # pihan asfaltti on maan päällä LIFT_ASPHALT
	mummot.rotation.y = yaw
	add_child(mummot)


## Marjanostaja K-Market Tervaportin pihalla (main.gd _ostaja_*, ovi "marjaostaja"): valkoinen pakettiauto keula kauppaa
## kohti omassa ruudussaan, viereisessä ruudussa kokoontaitettava pöytä, lattiavaaka kellotauluineen, muoviset
## marjalaatikot pinossa (päällimmäisissä mustikoita ja puolukoita) ja kyltti OSTETAAN MARJOJA JA SIENIÄ. Ostaja seisoo
## pöydän takana kasvot ajokaistalle; pelaaja tulee ajokaistalta. Keksitty: auto, ostaja (Toivo), varusteet ja kyltti.
## van_c ja table_c = ruutujen keskipisteet, to_van = rivin suunta pöydältä autolle, front = kaupasta pois.
var marja_ostaja: Node3D
var marja_ostaja_door := Vector3.ZERO
var marja_punnitus: Node3D  # marjavaaka.gd
var marja_vaaka := Vector3.ZERO  # vaa'an kellotaulun keskipiste (testikuvat)
const OSTAJA_LOOK := {"kuka": "toivo",
	"shirt": Color(0.28, 0.4, 0.62), "pants": Color(0.22, 0.24, 0.26), "shoes": Color(0.08, 0.1, 0.08), "shoe": "kumisaapas",
	"hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.42, 0.38), "beard": true, "height": 1.8, "skin": Color(0.96, 0.8, 0.7),
	"belly": 0.45,
}


## Aukioloajan ulkopuolella (main.gd OSTAJA_AUKI, set_marjaostaja) auto, pöytä, vaaka, laatikot ja Toivo ovat poissa
## (_marja_koju piilossa ja törmäykset pois); tolpan kyltti aukioloaikoineen jää ruutuun.
var _marja_koju: Node3D


func set_marjaostaja(auki: bool) -> void:
	if _marja_koju == null or _marja_koju.visible == auki:
		return
	_marja_koju.visible = auki
	_marja_koju.process_mode = Node.PROCESS_MODE_INHERIT if auki else Node.PROCESS_MODE_DISABLED


func _build_marjaostaja(van_c: Vector2, table_c: Vector2, to_van: Vector2, front: Vector2) -> void:
	var yaw := atan2(front.x, front.y)
	var g := func(q: Vector2) -> Vector3: return Vector3(q.x, h(q.x, q.y) + LIFT_ASPHALT, q.y)
	_marja_koju = Node3D.new()
	_marja_koju.name = "MarjaKoju"
	add_child(_marja_koju)
	# Auto keula kauppaa kohti (Hiacen keula -Z: rotation.y = yaw kääntää +Z:n ajokaistalle).
	var van := Node3D.new()
	van.position = g.call(van_c)
	van.rotation.y = yaw
	_marja_koju.add_child(van)
	Vehicles.van(van, Color(0.93, 0.93, 0.9), "MRJ-118")
	var vb := StaticBody3D.new()
	van.add_child(vb)
	vb.add_child(B.box_shape(Vector3(1.75, 2.0, 4.7), Vector3(0, 1.0, 0)))
	# Pöydän ruudun paikallinen kehys: x = rivin suunta (sx = auton puoli), z = ajokaistalle.
	var st := Node3D.new()
	st.position = g.call(table_c)
	st.rotation.y = yaw
	_marja_koju.add_child(st)
	var kst := Node3D.new()  # sama kehys kyltille, joka jää paikalleen myös kiinni ollessa
	kst.transform = st.transform
	add_child(kst)
	var side := to_van.dot(Vector2(cos(yaw), -sin(yaw)))  # paikallinen +X maailmassa (cos, -sin)
	var sx := signf(side) if side != 0.0 else 1.0  # paikallinen x auton puolelle
	# Kokoontaitettava pöytä: vaalea levy alumiinireunalla ja ristijalat.
	var tz := 0.55
	var top := Color(0.9, 0.88, 0.82)
	var alu := Color(0.72, 0.74, 0.76)
	B.mesh(st, B.boxm(Vector3(1.25, 0.03, 0.62)), Vector3(0, 0.735, tz), top)
	B.mesh(st, B.boxm(Vector3(1.27, 0.035, 0.015)), Vector3(0, 0.735, tz + 0.31), alu)
	B.mesh(st, B.boxm(Vector3(1.27, 0.035, 0.015)), Vector3(0, 0.735, tz - 0.31), alu)
	for lx in [-0.5, 0.5]:
		for d in [-1.0, 1.0]:
			B.mesh(st, B.boxm(Vector3(0.025, 0.8, 0.025)), Vector3(lx, 0.36, tz), alu, Vector3(d * 32.0, 0, 0))
	# Pöydällä: muistivihko, kynä ja rahakukkaro (metallilaatikko).
	B.mesh(st, B.boxm(Vector3(0.22, 0.012, 0.3)), Vector3(-0.3, 0.757, tz + 0.05), Color(0.95, 0.95, 0.9), Vector3(0, 8.0, 0))
	B.mesh(st, B.boxm(Vector3(0.012, 0.01, 0.14)), Vector3(-0.15, 0.758, tz + 0.06), Color(0.1, 0.2, 0.6), Vector3(0, -20.0, 0))
	B.mesh(st, B.boxm(Vector3(0.3, 0.1, 0.2)), Vector3(0.3, 0.8, tz - 0.12), Color(0.2, 0.32, 0.25))
	B.mesh(st, B.boxm(Vector3(0.06, 0.015, 0.03)), Vector3(0.3, 0.855, tz - 0.01), Color(0.75, 0.75, 0.72))
	# Lattiavaaka pöydän ajokaistan puoleisella kulmalla: lavetti, pylväs ja kellotaulu ajokaistalle.
	var vx := sx * -0.95
	var vz := tz + 0.55
	marja_punnitus = Marjavaaka.new()  # ämpäri ja osoitin kaupassa (main.gd _ostaja_osta)
	marja_punnitus.position = Vector3(vx, 0, vz)
	st.add_child(marja_punnitus)
	marja_punnitus.rakenna()
	var dial: Vector3 = marja_punnitus.position + Marjavaaka.TAULU
	marja_vaaka = st.transform * dial
	# Marjalaatikot pinoissa pöydän takana auton puolella: muovilaatikot, päällimmäisissä marjoja.
	var laatikko := func(at: Vector3, col: Color, marja: Color) -> void:
		B.mesh(st, B.boxm(Vector3(0.6, 0.02, 0.4)), at + Vector3(0, 0.01, 0), col.darkened(0.2))
		for sz in [-1.0, 1.0]:
			B.mesh(st, B.boxm(Vector3(0.6, 0.22, 0.02)), at + Vector3(0, 0.11, sz * 0.19), col)
			B.mesh(st, B.boxm(Vector3(0.02, 0.22, 0.4)), at + Vector3(sz * 0.29, 0.11, 0), col)
		if marja.a > 0.0:
			B.mesh(st, B.boxm(Vector3(0.56, 0.16, 0.36)), at + Vector3(0, 0.09, 0), marja.darkened(0.15))
			for j in 18:
				var bp := Vector3(-0.25 + (j % 6) * 0.1, 0.18, -0.14 + floori(j / 6.0) * 0.14)
				B.mesh(st, B.sphere(0.022, 6), at + bp, marja)
	var px := sx * 0.75
	for i in 3:
		laatikko.call(Vector3(px, i * 0.23, -1.25), [Color(0.2, 0.45, 0.75), Color(0.85, 0.3, 0.15), Color(0.2, 0.55, 0.3)][i],
			Color(0.18, 0.2, 0.5) if i == 2 else Color(0, 0, 0, 0))
	for i in 2:
		laatikko.call(Vector3(px - sx * 0.65, i * 0.23, -1.25), [Color(0.2, 0.55, 0.3), Color(0.2, 0.45, 0.75)][i],
			Color(0.75, 0.08, 0.1) if i == 1 else Color(0, 0, 0, 0))
	# Kyltti tolpassa ostajan takana vaa'an puolella, levy pään yläpuolella (alareuna n. 1,9 m), ettei se peitä pöytää.
	var pole := B.sign_pole(kst, Vector3(-sx * 0.65, 0, -0.95), 2.55)
	var plate := B.sign_plate(pole, "OSTETAAN\nMARJOJA JA SIENIÄ\nklo 14–20", Color(0.97, 0.95, 0.85), Color(0.12, 0.3, 0.6), 0.16, 26,
		Color(0.12, 0.3, 0.6), "tussi", {"laji": Kyltit.PUU, "otsikko": true, "yksi": true})
	plate.position.y = 2.55 - float(plate.get_meta("height")) / 2.0 - 0.04
	Kyltit.tolppaan(plate)
	# Ostaja pöydän takana kasvot ajokaistalle (+Z paikallisesti; hahmon etu on -Z, joten PI).
	marja_ostaja = Looks.make(st, OSTAJA_LOOK)
	marja_ostaja.position = Vector3(0.1, 0, tz - 0.6)
	marja_ostaja.rotation.y = PI
	marja_ostaja.play.call_deferred("Idle", 0.0)
	var tb := StaticBody3D.new()
	st.add_child(tb)
	tb.add_child(B.box_shape(Vector3(1.3, 0.8, 0.7), Vector3(0, 0.4, tz)))
	tb.add_child(B.box_shape(Vector3(1.4, 0.7, 0.5), Vector3(px - sx * 0.3, 0.35, -1.25)))
	marja_ostaja_door = st.transform * Vector3(0, 0, tz + 1.3)
	doors.append({"id": "marjaostaja", "pos": marja_ostaja_door, "out": Vector3(front.x, 0, front.y), "r": 2.2, "walk": true,
		"text": "Marjanostaja: punnitus ja päivän hinta (14–20)"})


func _build_parkings() -> void:
	for poly in data.parkings:
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(Vector2(q[0], q[1]))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if poly in _sora_parkit:
			_sorapinta(st, pts, LIFT_GRAVEL)
		else:
			_poly_surface(st, pts, LIFT_ASPHALT)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _surf_mat("gravel" if poly in _sora_parkit else "asphalt")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Kyltit: tienviitat risteyksiin, kilometritaulut Vaalaan ja joen nimi sillalle.
func _build_signs() -> void:
	for sg in data.signs:
		var i: int = sg.i
		var p := road_pos(i)
		var dir := road_dir(i)
		var right := dir.cross(Vector3.UP)
		var hw: float = road[i][4]
		var at := p + right * (hw + 1.6)
		at.y = h(at.x, at.z)
		match sg.kind:
			"street":
				B.street_sign(self, at, sg.text, atan2(-right.x, -right.z) + PI / 2.0)
			"km":
				var pole := B.sign_pole(self, at, 2.2)
				var plate := B.sign_plate(pole, sg.text, Color(0.0, 0.3, 0.6), Color.WHITE, 0.3, 40, Color(0.95, 0.95, 0.95), "virallinen", {"yksi": true})
				plate.position.y = 1.95
				plate.rotation.y = atan2(-dir.x, -dir.z)  # Vaalaan ajavalle päin
				Kyltit.tolppaan(plate)
			"river":
				var plate := B.sign_plate(self, sg.text, Color(0.0, 0.3, 0.6), Color.WHITE, 0.26, 36, Color(0.95, 0.95, 0.95), "virallinen", {"yksi": true})
				var jp := p + right * (hw + 1.4)
				plate.position = jp + Vector3(0, 1.6, 0)
				plate.rotation.y = atan2(-dir.x, -dir.z)  # Vaalaan ajavalle päin
				Kyltit.jaloille(plate, minf(h(jp.x, jp.z), p.y) - 0.1, false)
	# Vaalan taajamamerkki keskustan alkuun (S_B).
	for i in road.size():
		if road[i][3] >= data.s_b:
			var p := road_pos(i)
			var dir := road_dir(i)
			var right := dir.cross(Vector3.UP)
			var at: Vector3 = p + right * (road[i][4] + 1.8)
			at.y = h(at.x, at.z)
			var pole := B.sign_pole(self, at, 2.4)
			var plate := B.sign_plate(pole, "Vaala", Color(0.0, 0.3, 0.6), Color.WHITE, 0.45, 60, Color(0.95, 0.95, 0.95), "virallinen", {"yksi": true})
			plate.position.y = 2.1
			plate.rotation.y = atan2(-dir.x, -dir.z)  # keskustaan ajavalle päin
			Kyltit.tolppaan(plate)
			break


## Vaalan keskusta harvemmaksi (Siitarin, torin, kunnanviraston ja kirkon seutu): laserkeilauksen pihapuut ja
## metsiköt peittivät taajaman, joten keskellä puista jää TOWN_THIN_KEEP ja reunaa kohti enemmän.
const TOWN_THIN_C := Vector2(800.0, -960.0)
const TOWN_THIN_R := 300.0
const TOWN_THIN_KEEP := 0.15
## Mäntymetsä metsäruuduille (ei tien, pihojen eikä radan viereen), koivuja pihoille; puille törmäys tien lähellä.
## Metsä oikeista puista: MML:n laserkeilaus (paikka, pituus, latvus) ja Luken VMI (laji) tien suhteen pelin
## kehykseen, tiivistetyllä välillä harvennettuna (tools/vaala_bake.py -> assets/vaala/puut.bin, forest.gd).
func _build_trees() -> void:
	var f := Forest.new()
	add_child(f)
	forest = f
	# Selaimessa valmiit puut välimuistista: tulos riippuu maastosta, raivausruudukosta, teistä ja mökin kävelyalueesta.
	var selaimelle := MeshBundle.selaimelle()
	var avain := ""
	if selaimelle:
		avain = "%s/%s/%d/%d/%d" % [Forest.valmis_avain(trees_path, ["res://scripts/vaala.gd", MOKKI_PATH]), MeshBundle.lahde_md5(tie_path),
			hash(_h), hash(_tree_clear), hash([data.branches, data.side_roads, data.parkings, data.get("keskusta"), data.get("lava")])]
		if f.lataa_valmis(alue, avain):
			_tree_clear = f.valmis_lisa.raivaus  # Salmisten puut (_build_salminen_trees) väistävät samoja kohtia
			Aluskasvit.lisaa(f, h, _metsanpohjaa)
			return
	var tt: Dictionary = data.get("town_thin", {"c": [TOWN_THIN_C.x, TOWN_THIN_C.y], "r": TOWN_THIN_R})
	var clear := {"thin": {"c": Vector2(tt.c[0], tt.c[1]), "r": float(tt.r), "keep": TOWN_THIN_KEEP}}
	_clear_mokki_zone_trees()
	_raivaa_ajopinnat()
	if not _tree_clear.is_empty():
		clear.merge({"mask": _tree_clear, "x0": _x0, "z0": _z0, "cell": DRIVE_CELL, "nx": _dnx, "nz": _dnz})
	clear["maa"] = h  # tyvet maaston pintaan (V-247)
	if f.load_data(trees_path, clear) and selaimelle:
		f.tallenna_valmis(alue, avain, {"raivaus": _tree_clear}, h)
	Aluskasvit.lisaa(f, h, _metsanpohjaa)


## Kasvaako kohdassa metsän aluskasvillisuutta (aluskasvit.gd): maankäyttö on metsää eikä kohta ole raivattu (tie, talo, piha).
func _metsanpohjaa(x: float, z: float) -> bool:
	if code_at(x, z) != FOREST:
		return false
	var i := int((x - _x0) / DRIVE_CELL)
	var j := int((z - _z0) / DRIVE_CELL)
	if i < 0 or j < 0 or i >= _dnx or j >= _dnz:
		return true
	var q := j * _dnx + i
	return (_tree_clear.is_empty() or _tree_clear[q] == 0) and (_surf.is_empty() or _surf[q] == 0)


## Katuvalot keskustan tien varteen (30 m välein).
func _build_lamps() -> void:
	var paat := PackedVector3Array()  # valaisimien lasit (katuvalot.gd: valo illalla ja yöllä)
	if yksi and alue == "vaala":
		Raitti.rakenna_lyhdyt(self)
		for l: Dictionary in get_meta("raitin_lyhdyt", []):
			paat.append((l["pää"] as Vector3) + Vector3(0, -0.05, 0))
	var last := -INF
	for i in road.size():
		var s: float = road[i][3]
		if s < data.s_b or s - last < 30.0 or road[i][6] == 1:
			continue
		last = s
		var p := road_pos(i)
		var right := road_dir(i).cross(Vector3.UP)
		var at: Vector3 = p - right * (road[i][4] + 2.2)
		at.y = h(at.x, at.z)
		B.mesh(self, B.cyl(0.07, 0.1, 7.5, 8), at + Vector3(0, 3.75, 0), Color(0.5, 0.52, 0.55))
		var head: Vector3 = at + Vector3(0, 7.4, 0) + right * 1.2
		B.tube(self, at + Vector3(0, 7.4, 0), head, 0.05, Color(0.5, 0.52, 0.55))
		B.mesh(self, B.boxm(Vector3(0.6, 0.12, 0.3)), head, Color(0.85, 0.85, 0.8))
		paat.append(head + Vector3(0, -0.06, 0))
	Katuvalot.lisaa(self, paat)


## Katujen ja asuintalojen lähikuva: katuvalot ja kadunnimikyltit asfalttikaduille (street 1), ja jokaiselle ovelle
## sorapolku lähimmälle tielle ja postilaatikko tien reunaan (ovi katsoo tielle päin, _fill_house). Pelkkää koristetta:
## ei törmäyksiä, ja polku jää pois, jos se osuisi rakennukseen, tiehen tai veteen.
const STREET_LAMP_GAP := 36.0
const PATH_MAX := 30.0
func _build_street_details() -> void:
	var metal := Color(0.5, 0.52, 0.55)
	for r in data.side_roads:
		if int(r.get("street", 0)) != 1 or r.pts.size() < 2:
			continue
		var carry := STREET_LAMP_GAP / 2.0
		var side := 1.0
		for k in r.pts.size() - 1:
			var a := Vector2(r.pts[k][0], r.pts[k][1])
			var b := Vector2(r.pts[k + 1][0], r.pts[k + 1][1])
			var d := (b - a).normalized()
			var right := Vector2(-d.y, d.x)
			var t := carry
			while t < a.distance_to(b):
				var q := a + d * t + right * side * (STREET_HALF + 1.6)
				if not _in_building(q, 2.0) and not wet(q.x, q.y, 1.0) and code_at(q.x, q.y) != ROAD:
					var at := Vector3(q.x, h(q.x, q.y), q.y)
					B.mesh(self, B.cyl(0.06, 0.09, 6.0, 8), at + Vector3(0, 3.0, 0), metal)
					var head := at + Vector3(0, 5.95, 0) - Vector3(right.x, 0, right.y) * side * 1.1
					B.tube(self, at + Vector3(0, 5.95, 0), head, 0.045, metal)
					B.mesh(self, B.boxm(Vector3(0.55, 0.1, 0.28)), head, Color(0.85, 0.85, 0.8), Vector3(0, rad_to_deg(atan2(-d.y, d.x)), 0))
					side = -side
				t += STREET_LAMP_GAP
			carry = t - a.distance_to(b)
		if r.has("_kadut"):  # nimikyltti kadun alkuun, tien oikealle puolelle
			var a0 := Vector2(r.pts[0][0], r.pts[0][1])
			var d0 := (Vector2(r.pts[1][0], r.pts[1][1]) - a0).normalized()
			var q0 := a0 - d0 * 1.0 + Vector2(-d0.y, d0.x) * (STREET_HALF + 1.4)
			if not _in_building(q0, 1.5):
				B.street_sign(self, Vector3(q0.x, h(q0.x, q0.y), q0.y), String(r.name), atan2(-d0.y, d0.x) + PI / 2.0)
	var grid := _side_road_grid()
	var path_col := Color(0.62, 0.56, 0.45)
	var box_cols := [Color(0.75, 0.15, 0.12), Color(0.15, 0.3, 0.6), Color(0.2, 0.2, 0.22), Color(0.85, 0.8, 0.7)]
	for hd: Dictionary in house_doors:
		var dp := Vector2(hd.pos.x, hd.pos.z)
		var out := Vector2((hd.out as Vector3).x, (hd.out as Vector3).z)
		var rd := _fill_road(dp, grid)
		var gap: float = rd[1]
		var dir: Vector2 = rd[0]
		if gap <= PATH_MAX:
			gap = _parkkiin(dp, out, gap)
		if dir == Vector2.ZERO or gap < 2.0 or gap > PATH_MAX or dir.dot(out) < 0.5:
			continue
		var n := int(gap / 2.0)
		var ok := true
		for i in n + 1:
			var q := dp + out * (0.3 + float(i) * (gap - 0.8) / maxf(float(n), 1.0))
			if _in_building(q, 0.3) or wet(q.x, q.y, 0.3) or code_at(q.x, q.y) in [ROAD, SHOULDER]:
				ok = false
				break
		if not ok:
			continue
		for i in n:
			var q := dp + out * (0.3 + (float(i) + 0.5) * (gap - 0.8) / float(n))
			var seg := B.mesh(self, B.boxm(Vector3(1.3, 0.05, (gap - 0.8) / float(n) + 0.05)), Vector3(q.x, h(q.x, q.y) + 0.02, q.y), path_col)
			seg.rotation.y = atan2(out.x, out.y)
		var m := dp + out * (gap - 0.4) + Vector2(-out.y, out.x) * 1.5  # postilaatikko tien reunaan polun viereen
		if not _in_building(m, 0.5) and not wet(m.x, m.y, 0.3) and code_at(m.x, m.y) != ROAD:
			var mp := Vector3(m.x, h(m.x, m.y), m.y)
			B.mesh(self, B.boxm(Vector3(0.07, 1.0, 0.07)), mp + Vector3(0, 0.5, 0), Color(0.4, 0.28, 0.16))
			var mb := B.mesh(self, B.boxm(Vector3(0.22, 0.2, 0.42)), mp + Vector3(0, 1.08, 0), box_cols[absi(int(hd.id)) % box_cols.size()])
			mb.rotation.y = atan2(out.x, out.y)


## Pihapolun pituus ovelta dp suuntaan out: loppuu parkkipihan reunaan, jos se on ennen tietä (ennen laatat jatkuivat asfaltin alle).
func _parkkiin(dp: Vector2, out: Vector2, gap: float) -> float:
	for pk in data.parkings:
		for k in pk.size():
			var x = Geometry2D.segment_intersects_segment(dp, dp + out * gap, Vector2(pk[k][0], pk[k][1]),
				Vector2(pk[(k + 1) % pk.size()][0], pk[(k + 1) % pk.size()][1]))
			if x != null:
				gap = minf(gap, dp.distance_to(x) + 0.5)  # polku päättyy 0,5 m ennen matkan loppua
	return gap


# --- Neittävän järviseutu mopolla: Ranta-Rosvo, Salminen ja Keskimmäisen laavu ----------------------------------

## Neittävä on tässä maailmassa oikealla paikallaan (Mokki.REAL_RECTS, kuvaus T eli tie.json mokki_map on identiteetti):
## maasto, järvet, metsä ja tiet (Nuojuankoskentie, Keskimmäisentie, Taka-Salmisentie, Salmisentie) ovat mökin OSM- ja
## korkeusaineistoa. Kohteet tehdään mökin rakennusfunktioilla 1:1 ankkuripisteen ympärille, ja niiden pistotiet (Ranta-Rosvo,
## uimaranta, Keskimmäisen laavu ja tynnyrisauna) tulevat lähimmältä OSM-tieltä (north_roads); piha tasoitetaan maastoon,
## metsä raivataan ja pinta on ajettavaa (drive_code, drivable). Tiivistetty on vain tie Vaalaan (tie.json road).
const NORTH_ASPHALT_HALF := 4.0
const NORTH_GRAVEL_HALF := 2.6
const NORTH_SPUR_HALF := 2.6
var north_roads: Array = []  # {pts: PackedVector2Array (n. 4 m välein), half, asphalt: bool, name}
var north_areas: Array = []  # ajettavat ja raivatut pihat: PackedVector2Array-monikulmiot
var rosvo_pos := Vector3.ZERO
var beach_pos := Vector3.ZERO
var laavu_fire := Vector3.ZERO
var barrel_door := Vector3.ZERO
var _north_anchor := {}  # kohde -> [mökin paikallinen ankkuri, pelin piste]
var _tree_clear := PackedByteArray()  # DRIVE_CELL-ruudukko: 1 = puu pois (tiet ja pihat)


## Järviseudun tien nimi, jos p on sen päällä (mopomatkan HUD), muuten "".
func north_road_name(p: Vector3) -> String:
	for r in north_roads:
		var pts: PackedVector2Array = r.pts
		var q := Vector2(p.x, p.z)
		for i in pts.size() - 1:
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1])) < float(r.half) + 3.0:
				return r.name
	# Oikean alueen OSM-tiet (Nuojuankoskentie, Neittäväntie, Salmisentie...): nimet mökin aineistosta.
	var M: GDScript = load(MOKKI_PATH)
	if M.real_sd(Vector2(p.x, p.z)) >= 0.0:
		return ""
	if _osm_named.is_empty():
		for r in M.map_data().roads:
			if r.name == "":
				continue
			var pts := PackedVector2Array()
			for lp in r.pts:
				pts.append(M.to_map2(lp))
			_osm_named.append({"name": r.name, "pts": pts, "half": 2.6 if r.type in ["unclassified", "tertiary", "secondary"] else 1.8})
	var q2 := Vector2(p.x, p.z)
	for r in _osm_named:
		var pts: PackedVector2Array = r.pts
		for i in pts.size() - 1:
			if q2.distance_to(Geometry2D.get_closest_point_to_segment(q2, pts[i], pts[i + 1])) < float(r.half) + 3.0:
				return r.name
	return ""


var _osm_named: Array = []  # mökin nimetyt OSM-tiet Vaalan kehyksessä (north_road_name)


## Todellinen karttapiste mopomaailmaan järviseudun kuvauksella T.
func nl_t(p: Vector2) -> Vector2:
	var mm: Dictionary = data.mokki_map
	return Vector2(mm.c[0] + (p.x - mm.ref[0]) * mm.s[0], mm.c[1] + (p.y - mm.ref[1]) * mm.s[1])


## Mökin paikallinen piste p mopomaailmaan, kun kohde on ankkuroitu: mökin piste a on pelissä g (T:n kuva tai
## pelin rantaviivalle kohdistettu) ja kohteen osat siitä 1:1 (karttakehyksen suunnissa).
func _site_pt(a: Vector2, g: Vector2, p: Vector2) -> Vector2:
	var M: GDScript = load(MOKKI_PATH)
	return g + M.to_map2(p) - M.to_map2(a)


## Rantakohteen ankkuri pelin rantaviivalle: mökin rantapiste q (suunta järvelle d) kuvataan T:llä ja siitä
## kuljetaan järven suuntaan, kunnes vastaan tulee pelin vesi (tiivistetyn järven ranta ei osu T:n pisteeseen).
func _shore_anchor(q: Vector2, d: Vector2) -> Vector2:
	var M: GDScript = load(MOKKI_PATH)
	var dm := _site_dir(d).normalized()
	var start := nl_t(M.to_map2(q)) - dm * 40.0
	for k in 120:
		var p := start + dm * k
		if code_at(p.x, p.y) == WATER:
			return p - dm * 0.5
	return nl_t(M.to_map2(q))


## Mökin paikallinen suunta karttakehykseen.
func _site_dir(v: Vector2) -> Vector2:
	var M: GDScript = load(MOKKI_PATH)
	return M.to_map2(v) - M.to_map2(Vector2.ZERO)


## Polyline pehmeäksi (Chaikin) ja tasavälein näytteiksi.
static func _smooth_line(raw: Array, step := 4.0, rounds := 2) -> PackedVector2Array:
	var pts := PackedVector2Array(raw)
	for _r in rounds:
		var o := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			o.append(pts[i].lerp(pts[i + 1], 0.25))
			o.append(pts[i].lerp(pts[i + 1], 0.75))
		o.append(pts[-1])
		pts = o
	var out := PackedVector2Array([pts[0]])
	var carry := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var L := a.distance_to(b)
		var t := step - carry
		while t <= L:
			out.append(a.lerp(b, t / L))
			t += step
		carry = L - (t - step)
	if out[-1].distance_to(pts[-1]) > 0.5:
		out.append(pts[-1])
	return out


## Tiet ja kohteiden ankkurit ennen maaston rakentamista: maasto tasoitetaan teiden kohdalta ja pinta merkitään
## tieksi (asfaltti ROAD, sora SHOULDER), puut raivataan teiltä ja pihoilta.
func _plan_north() -> void:
	var M: GDScript = load(MOKKI_PATH)
	# Oikea Neittävä (Mokki.REAL_RECTS): tiet ovat OSM:n omat (mokki.gd _build_shared_roads, vaala.gd _drive_mokki_roads) ja
	# kuvaus T on identiteetti (tie.json mokki_map). Tässä vain kohteet ja niiden pistotiet OSM-tielle.
	var asphalt := PackedVector2Array()  # Nuojuankoskentie, Ranta-Rosvon ja uimarannan kohdalta
	for r in M.map_data().roads:
		for lp in r.pts:
			var mp: Vector2 = M.to_map2(lp)
			if M.real_sd(mp) >= 0.0:
				continue
			if r.name == "Nuojuankoskentie":
				asphalt.append(mp)
	# Ranta-Rosvo tien varressa: levike patsaan eteen.
	var ra: Vector2 = M.to_local2(M.ROSVO_MAP)
	var rg := nl_t(M.ROSVO_MAP)
	_north_anchor.rosvo = [ra, rg]
	var rface: Vector2 = M.to_local2(M.ROSVO_FACE_MAP) - M.to_local2(Vector2.ZERO)
	var rfront := _site_pt(ra, rg, ra + rface.normalized() * 2.5)
	north_roads.append({"pts": _smooth_line([_closest_pt(asphalt, rfront), rfront], 2.0, 0), "half": NORTH_SPUR_HALF, "asphalt": false,
		"name": "Ranta-Rosvo"})
	north_areas.append(_circle(rfront, 4.0))
	# Uimaranta: rantapiste ankkurina, levike rannan puolelle.
	var bsh: Array = M.shore_near(M.BEACH_LAKE, M.to_local2(M.BEACH_MAP))
	if not bsh.is_empty():
		var q: Vector2 = bsh[0]
		var d: Vector2 = bsh[1]
		var bg := _shore_anchor(q, d)
		_north_anchor.beach = [q, bg]
		var bc := _site_pt(q, bg, q - d * 7.0)
		north_roads.append({"pts": _smooth_line([_closest_pt(asphalt, bc), bc], 2.0, 0), "half": NORTH_SPUR_HALF, "asphalt": false,
			"name": "Salmisen uimaranta"})
		var ring := PackedVector2Array()
		for k in 16:
			var lp: Vector2 = q - d * 6.0 + d * cos(TAU * k / 16) * 6.0 + d.orthogonal() * sin(TAU * k / 16) * 9.0
			ring.append(_site_pt(q, bg, lp))
		north_areas.append(ring)
	# Keskimmäisen laavu ja tynnyrisauna: pistotie lähimmältä OSM-soratieltä pihaan.
	var lay: Dictionary = M.keskimmainen_layout()
	if not lay.is_empty():
		var q: Vector2 = lay.q
		var d: Vector2 = lay.d
		var side: Vector2 = lay.side
		var lp: Vector2 = lay.laavu
		var lg := _shore_anchor(q, d)
		_north_anchor.laavu = [q, lg]
		var end := _site_pt(q, lg, lp - d * 6.0 + side * 2.6)
		north_roads.append({"pts": _laavu_road(M, end), "half": NORTH_GRAVEL_HALF, "asphalt": false,
			"name": "Keskimmäisentie"})
		# Piha laavun takaa saunan ovelle ja rantaan: laavun ja saunan ympäri.
		var yard := PackedVector2Array()
		for c in [Vector2(-4.5, -7.0), Vector2(9.5, -7.0), Vector2(9.5, 11.0), Vector2(-4.5, 11.0)]:
			yard.append(_site_pt(q, lg, lp + side * c.x + d * c.y))
		north_areas.append(yard)
	_north_ground()


## Laavun pistotie: lähin kuiva kohta oikealla OSM-tiellä (Taka-Salmisentie, kuten kartassa ja mokki.gd
## _add_site_tracks) laavun pihaan. Laavulle tullaan lännestä Taka-Salmisentietä ja idästä Neittäväntien lenkkiä, joka
## yhtyy Taka-Salmisentiehen järven kaakkoispuolella (testi mokkimopo_jarviseutu: sauna_lansi, sauna_ita). Ennen (korjattu
## 2026-12-08) pistotie haettiin kaikkien sorateiden pisteistä yhtenä viivana, ja lähin "jana" oli kahden eri
## tien välinen haamuviiva: tie alkoi järven rannasta tyhjästä.
func _laavu_road(M: GDScript, end: Vector2) -> PackedVector2Array:
	var water: Array = M.map_data().water
	var dry := func(a: Vector2, b: Vector2) -> bool:  # suora a -> b ei kulje järven läpi (karttadatan järvet)
		var n := maxi(1, int(a.distance_to(b) / 2.0))
		for k in n + 1:
			var ql: Vector2 = M.to_local2(a.lerp(b, float(k) / n))
			for w in water:
				if Geometry2D.is_point_in_polygon(ql, w):
					return false
		return true
	var best := Vector2.INF
	for r in M.map_data().roads:
		if r.type in ["path", "footway"]:
			continue
		var line := PackedVector2Array()
		for lp in r.pts:
			line.append(M.to_map2(lp))
		# Laavulle päättyvä _add_site_tracks-ura (pää alle 20 m) ei ole lähtötie.
		if line[0].distance_to(end) < 20.0 or line[line.size() - 1].distance_to(end) < 20.0:
			continue
		var c := _closest_on(line, end)
		if M.real_sd(c) < 0.0 and c.distance_to(end) < best.distance_to(end) and dry.call(c, end):
			best = c
	if best == Vector2.INF:
		return _smooth_line([end, end], 2.0, 0)
	return _smooth_line([best, end], 2.0, 0)


## Lyhin reitti Neittävän teitä pitkin (testit): OSM-tiet (map_data, ei polkuja) oikean alueen sisältä ja pistotiet
## (north_roads) verkkona 4 m välein; alle 3 m päässä toisistaan olevat pisteet ovat sama solmu (risteykset). Rajaus
## a:n ja b:n ympäri (+600 m). Palauttaa tyhjän, jos reittiä ei ole (tie katkeaa).
func neittava_reitti(a: Vector2, b: Vector2) -> PackedVector2Array:
	var M: GDScript = load(MOKKI_PATH)
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(600.0)
	var lines: Array = []
	for r in M.map_data().roads:
		if r.type in ["path", "footway"]:
			continue
		var l := PackedVector2Array()
		for lp in r.pts:
			var mp: Vector2 = M.to_map2(lp)
			if M.real_sd(mp) < 0.0 and box.has_point(mp):
				l.append(mp)
			else:
				if l.size() > 1:
					lines.append(l)
				l = PackedVector2Array()
		if l.size() > 1:
			lines.append(l)
	for r in north_roads:
		lines.append(r.pts)
	var pts := PackedVector2Array()
	var grid := {}
	var adj: Array = []
	var node := func(p: Vector2) -> int:
		var g := Vector2i((p / 3.0).floor())
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for i: int in grid.get(g + Vector2i(dx, dz), []):
					if pts[i].distance_to(p) < 3.0:
						return i
		pts.append(p)
		adj.append([])
		if not grid.has(g):
			grid[g] = []
		grid[g].append(pts.size() - 1)
		return pts.size() - 1
	for l: PackedVector2Array in lines:
		var prev := -1
		for k in l.size() - 1:
			var n := maxi(1, int(l[k].distance_to(l[k + 1]) / 4.0))
			for st in (n + 1):
				if k > 0 and st == 0:
					continue
				var cur: int = node.call(l[k].lerp(l[k + 1], float(st) / n))
				if prev >= 0 and cur != prev:
					adj[prev].append(cur)
					adj[cur].append(prev)
				prev = cur
	var ia: int = node.call(a)
	var ib: int = node.call(b)
	# Dijkstra (lista; solmuja muutama tuhat).
	var dist := PackedFloat32Array()
	dist.resize(pts.size())
	dist.fill(INF)
	var from := PackedInt32Array()
	from.resize(pts.size())
	from.fill(-1)
	dist[ia] = 0.0
	var open := {ia: true}
	while not open.is_empty():
		var u := -1
		for k: int in open:
			if u < 0 or dist[k] < dist[u]:
				u = k
		open.erase(u)
		if u == ib:
			break
		for v: int in adj[u]:
			var nd := dist[u] + pts[u].distance_to(pts[v])
			if nd < dist[v]:
				dist[v] = nd
				from[v] = u
				open[v] = true
	if dist[ib] == INF:
		return PackedVector2Array()
	var out := PackedVector2Array()
	var c := ib
	while c >= 0:
		out.insert(0, pts[c])
		c = from[c]
	return out


## Viivan (kehyksen pisteet) lähin piste p:hen (pisteiden välillä janoina); p, jos viiva on tyhjä.
func _closest_pt(line: PackedVector2Array, p: Vector2) -> Vector2:
	if line.size() < 2:
		return p
	return _closest_on(line, p)


func _closest_on(line: PackedVector2Array, p: Vector2) -> Vector2:
	var best := line[0]
	for i in line.size() - 1:
		var c := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
		if c.distance_squared_to(p) < best.distance_squared_to(p):
			best = c
	return best


static func _circle(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 16:
		out.append(c + Vector2.from_angle(TAU * k / 16) * r)
	return out


## Teiden kohdalla maasto tasoitetaan tien suuntaan pehmennettyyn korkeuteen (poikkisuunnassa tasainen) ja pinta
## tieksi; raivausruudukko teille ja pihoille. Vesi, reitti ja sen pientareet jätetään ennalleen.
func _north_ground() -> void:
	var best := {}  # maastoruutu -> [etäisyys, tien korkeus, puolileveys, asfaltti]
	for r in north_roads:
		var pts: PackedVector2Array = r.pts
		var raw := PackedFloat32Array()
		for p in pts:
			raw.append(h(p.x, p.y))
		var ys := PackedFloat32Array()
		for i in pts.size():
			var s := 0.0
			var n := 0
			for k in range(maxi(i - 6, 0), mini(i + 7, pts.size())):
				s += raw[k]
				n += 1
			ys.append(s / n)
		var half: float = r.half
		var reach := half + 6.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(reach, reach)
			var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(reach, reach)
			for j in range(maxi(int((lo.y - _z0) / _cell), 0), mini(int(ceil((hi.y - _z0) / _cell)), _nz - 1) + 1):
				for ii in range(maxi(int((lo.x - _x0) / _cell), 0), mini(int(ceil((hi.x - _x0) / _cell)), _nx - 1) + 1):
					var c := Vector2(_x0 + ii * _cell, _z0 + j * _cell)
					var cp := Geometry2D.get_closest_point_to_segment(c, a, b)
					var dist := c.distance_to(cp)
					if dist > reach:
						continue
					var q := j * _nx + ii
					if best.has(q) and best[q][0] <= dist:
						continue
					var t := clampf(cp.distance_to(a) / maxf(a.distance_to(b), 0.01), 0.0, 1.0)
					best[q] = [dist, lerpf(ys[i], ys[i + 1], t), half, r.asphalt]
	for q in best:
		var code: int = _codes[q]
		if code in [WATER, ROAD, SHOULDER, RAIL]:
			continue
		var e: Array = best[q]
		var w := 1.0 - smoothstep(float(e[2]) + 1.0, float(e[2]) + 6.0, float(e[0]))
		_h[q] = lerpf(_h[q], float(e[1]) - 0.05, w)
		if float(e[0]) < float(e[2]) + 2.5:
			_codes[q] = ROAD if e[3] and float(e[0]) < float(e[2]) + 0.5 else SHOULDER
	# Pihat (patsaan levike, uimaranta, laavun ja saunan piha) sorapinnaksi.
	for poly in north_areas:
		var bb := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			bb = bb.expand(v)
		for j in range(maxi(int((bb.position.y - _z0) / _cell), 0), mini(int(ceil((bb.end.y - _z0) / _cell)), _nz - 1) + 1):
			for ii in range(maxi(int((bb.position.x - _x0) / _cell), 0), mini(int(ceil((bb.end.x - _x0) / _cell)), _nx - 1) + 1):
				var q := j * _nx + ii
				if _codes[q] != WATER and Geometry2D.is_point_in_polygon(Vector2(_x0 + ii * _cell, _z0 + j * _cell), poly):
					_codes[q] = SHOULDER
	# Raivaus: tiet reunoineen ja pihat.
	_dnx = int(_nx * _cell / DRIVE_CELL) + 1
	_dnz = int(_nz * _cell / DRIVE_CELL) + 1
	_tree_clear.resize(_dnx * _dnz)
	_tree_clear.fill(0)
	var keep := _drive
	_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
	for r in north_roads:
		var pts: PackedVector2Array = r.pts
		for i in pts.size() - 1:
			_drive_seg(pts[i], pts[i + 1], float(r.half) + 2.0)
	for poly in north_areas:
		_drive_poly(poly, 2.0)
	for i in road.size() - 1:  # reitti: puut pois myös uudelta (oikean Neittäväntien jälkeiseltä) osuudelta
		_drive_seg(Vector2(road[i][0], road[i][2]), Vector2(road[i + 1][0], road[i + 1][2]), float(road[i][4]) + 2.0)
	_tree_clear = _drive
	_drive = keep
	_clear_farm_trees()


## Vaalan kartta (ei järviseutua, _plan_north): puiden raivausruudukko vain päätielle (tie.json:n puut ovat vanhan reitin
## mukaan, vaala_neittava.py siirsi reitin oikealle Neittäväntielle).
func _road_tree_clear() -> void:
	_dnx = int(_nx * _cell / DRIVE_CELL) + 1
	_dnz = int(_nz * _cell / DRIVE_CELL) + 1
	_tree_clear.resize(_dnx * _dnz)
	_tree_clear.fill(0)
	var keep := _drive
	_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
	for i in road.size() - 1:
		_drive_seg(Vector2(road[i][0], road[i][2]), Vector2(road[i + 1][0], road[i + 1][2]), float(road[i][4]) + 2.0)
	_tree_clear = _drive
	_drive = keep


## Puut pois sivuteiltä, haaroista ja parkeista reunoineen (V-620, #375): samat pinnat ja leveydet kuin ajoalueessa
## (_build_drive_mask_calc), koska puut.bin on karsittu teiltä kapeammilla leveyksillä (tools/kartta/puut_teilta.py) eivätkä
## pelissä lisätyt liittymät ja pihat ole siinä lainkaan. Mopo törmäsi ajoradalla kasvaviin runkoihin. RAIVAUS_VARA on ajoalueen
## reunan (0,6 m) yli jäävä vara: ruudukon ruutu on 2 m, joten kapeampi raivaus jättäisi puita vinon tien reunaruutuihin.
const RAIVAUS_VARA := 1.0
const OVI_RAIVAUS := 4.0  # ovi ja sen kyltti näkyviin edestä
const JULKISET_OVET := ["tyokkari", "hotelli"]  # jalan käytettävät ovet, joiden leveä kyltti pitää näkyä


func _raivaa_ajopinnat() -> void:
	if _tree_clear.is_empty():
		return
	var keep := _drive
	_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
	_surf_val = 0
	for br in data.branches:
		for k in br.pts.size() - 1:
			_drive_seg(Vector2(br.pts[k][0], br.pts[k][2]), Vector2(br.pts[k + 1][0], br.pts[k + 1][2]), float(br.hw) + 1.0 + RAIVAUS_VARA)
	for r in data.side_roads:
		if r.kind == "rail" or r.pts.size() < 2:
			continue
		var half: float = float(_side_style(r)[1]) + RAIVAUS_VARA
		var pts := PackedVector2Array()
		for q in r.pts:
			pts.append(Vector2(q[0], q[1]))
		if r.name == "Vaalan tori":
			_drive_poly(pts, RAIVAUS_VARA)
			continue
		for k in pts.size() - 1:
			_drive_seg(pts[k], pts[k + 1], half)
	var polys: Array = data.parkings.duplicate()
	var ks: Dictionary = data.get("keskusta", {})
	if ks.get("parking") != null:
		polys.append(ks.parking)
	for poly in polys:
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(Vector2(q[0], q[1]))
		_drive_poly(pts, 1.0 + RAIVAUS_VARA)
	var ast = ks.get("asema")
	if ast != null and float(ast.roundabout.r) > 0.0:
		_drive_ellipse(Vector2(ast.roundabout.c[0], ast.roundabout.c[1]), float(ast.roundabout.r) + 2.0, float(ast.roundabout.r) + 2.0)
	if data.has("lava"):
		var lr: Array = data.lava.road
		for k in lr.size() - 1:
			_drive_seg(Vector2(lr[k][0], lr[k][1]), Vector2(lr[k + 1][0], lr[k + 1][1]), 3.5 + RAIVAUS_VARA)
		# Lava pihoineen niemen kärjessä: puut.binissä on siellä metsää (V-104).
		_drive_poly(lavan_pohja(LAVA_PIHA), 0.0)
		_drive_poly(lava_piha(), 1.5)
		for q: Vector2 in LavanTalo.KOJUT:
			_drive_ellipse(q, 5.5, 4.5)
		var polku := lava_polku()
		for k in polku.size() - 1:
			_drive_seg(polku[k], polku[k + 1], 3.0)
		var pk := ponkkari_kehys()
		if pk != Transform3D.IDENTITY:  # ponkkarin rappuset ja polku törmällä
			var pa := pk * Vector3(-2.4, 0, -8.0)
			var pb := pk * Vector3(-2.4, 0, -17.0)
			_drive_seg(Vector2(pa.x, pa.z), Vector2(pb.x, pb.z), 2.4)
	if data.has("satama"):
		var sd: Dictionary = data.satama
		_drive_ellipse(Vector2(sd.park[0], sd.park[1]), float(sd.park_r[0]) + RAIVAUS_VARA, float(sd.park_r[1]) + RAIVAUS_VARA)
	_tree_clear = _drive
	_drive = keep


## Jälkiraivaus valmiin ajoalueen mukaan (V-620): osa pihoista ja ovista syntyy vasta puiden istutuksen jälkeen (K-Marketin
## piha, lava, marjanostaja, ovien ajourat). Ajettavalta ruudulta ja ovien edustoilta rungot pois.
func _raivaa_ajoalue() -> void:
	if forest == null or _drive.is_empty():
		return
	var keep := _drive
	_drive = _drive.duplicate()
	_surf_val = 0
	for poly in data.parkings:  # koko parkkiruudukko: pysäköityjen autojen kohta ei ole ajoaluetta
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(Vector2(q[0], q[1]))
		_drive_poly(pts, 0.5)
	for d: Dictionary in doors:
		var julkinen: bool = d.id in JULKISET_OVET
		if julkinen or not d.get("walk", false):
			var p := Vector2(d.pos.x, d.pos.z)
			var o: Vector3 = d.get("out", Vector3.ZERO)
			_drive_seg(p, p + Vector2(o.x, o.z) * (9.0 if julkinen else 5.0), OVI_RAIVAUS + (1.5 if julkinen else 0.0))
	forest.raivaa(_drive, _x0, _z0, DRIVE_CELL, _dnx, _dnz)
	_drive = keep


## Mökin kävelyalueella metsä on mökin oma (mokki.gd _build_forest, MML:n laserkeilaus mökin kartta-aineiston mukaan: oikeat
## tiet, pellot ja pihat auki): Vaalan puut raivataan sieltä, ettei puita ole kahteen kertaan.
func _clear_mokki_zone_trees() -> void:
	if _tree_clear.is_empty() or alue == "vaala":
		return
	var M: GDScript = load(MOKKI_PATH)
	var boxes: Array[Rect2] = []
	for z in M.WALK_ZONES:
		var c: Vector2 = z[0]
		boxes.append(Rect2(c - Vector2.ONE * float(z[1]), Vector2.ONE * float(z[1]) * 2.0))
	boxes.append_array(M.REAL_RECTS)
	for bx in boxes:
		for j in range(maxi(0, int((bx.position.y - _z0) / DRIVE_CELL)), mini(_dnz - 1, int((bx.end.y - _z0) / DRIVE_CELL)) + 1):
			for i in range(maxi(0, int((bx.position.x - _x0) / DRIVE_CELL)), mini(_dnx - 1, int((bx.end.x - _x0) / DRIVE_CELL)) + 1):
				if M.real_sd(Vector2(_x0 + i * DRIVE_CELL, _z0 + j * DRIVE_CELL)) <= 0.0:
					_tree_clear[j * _dnx + i] = 1


## Kaisuan tilan pellot (mökin OSM-pellot) ja pihan sorakentät puuttomiksi (kaisua.gd piirtää ne): Vaalan puut raivataan
## _tree_clear-ruudukosta pellon ja pihan ympyröiden kohdalta.
func _clear_farm_trees() -> void:
	var M: GDScript = load(MOKKI_PATH)
	var data_m: Dictionary = M.map_data()
	var polys: Array = []  # karttakehyksessä [monikulmio, laatikko]
	for i in data_m.fields.size():
		var ids: String = data_m.field_ids[i]
		if ids in ["1074444652", "1074444653", "1074444678", "1074444679"]:
			var pm := PackedVector2Array()
			for q: Vector2 in data_m.fields[i]:
				pm.append(M.to_map2(q))
			var bb := Rect2(pm[0], Vector2.ZERO)
			for q in pm:
				bb = bb.expand(q)
			polys.append([pm, bb.grow(3.0)])
	var circles: Array = []
	for y in M.KAISUA_YARD:
		circles.append([M.to_map2(y[0]), float(y[1]) + 1.0])
	var lo := Vector2(-720.0, -250.0)
	var hi := Vector2(-80.0, 420.0)
	for j in range(maxi(0, int((lo.y - _z0) / DRIVE_CELL)), mini(_dnz - 1, int((hi.y - _z0) / DRIVE_CELL)) + 1):
		for i in range(maxi(0, int((lo.x - _x0) / DRIVE_CELL)), mini(_dnx - 1, int((hi.x - _x0) / DRIVE_CELL)) + 1):
			var p := Vector2(_x0 + i * DRIVE_CELL, _z0 + j * DRIVE_CELL)
			var clear := false
			for c in circles:
				if p.distance_to(c[0]) < c[1]:
					clear = true
					break
			if not clear:
				for pl in polys:
					if (pl[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, pl[0]):
						clear = true
						break
			if clear:
				_tree_clear[j * _dnx + i] = 1


## Lisää puita Salmisten (Etu- ja Taka-Salminen sekä niiden lähin lampi) ympärille: rantaviivan jokaisesta ruudusta kasvaa
## ulospäin (poispäin järvestä) koivuja, mäntyjä, kuusia ja pensaita; rannassa matalampaa (pajua, koivua), kauempana
## havupuita. Teiden, raivattujen pihojen (_tree_clear) ja veden päälle ei istuteta. Siemen kiinteä: sama metsä joka kerta.
const SALMINEN_LAKES := ["Etu-Salminen", "Taka-Salminen", "Pyöriäinen"]
const SALMINEN_PER_SHORE := 9
const SALMINEN_REACH := Vector2(3.0, 48.0)  # etäisyys rannasta (m)


func _build_salminen_trees() -> void:
	var centres: Array = []
	for nl in data.get("north_lakes", []):
		if nl.name in SALMINEN_LAKES:
			centres.append(Vector2(nl.c[0], nl.c[1]))
	if centres.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 5171
	var trees: Array = []
	for c: Vector2 in centres:
		# Rantaruudut: vesiruutu, jonka vieressä on maata, järven keskipisteen ympäriltä (kolme tiheää jaksoa).
		var shore: Array[Vector2] = []
		var r := 110.0
		for j in range(maxi(int((c.y - r - _z0) / _cell), 0), mini(int((c.y + r - _z0) / _cell), _nz - 1) + 1):
			for i in range(maxi(int((c.x - r - _x0) / _cell), 0), mini(int((c.x + r - _x0) / _cell), _nx - 1) + 1):
				var q := j * _nx + i
				if _codes[q] != WATER:
					continue
				var edge := false
				for o in [-1, 1]:
					if _codes[q + o] != WATER or _codes[q + o * _nx] != WATER:
						edge = true
				if edge:
					shore.append(Vector2(_x0 + i * _cell, _z0 + j * _cell))
		for sp: Vector2 in shore:
			var out := (sp - c).normalized()
			for k in SALMINEN_PER_SHORE:
				var d := out.rotated(rng.randf_range(-1.1, 1.1)) * rng.randf_range(SALMINEN_REACH.x, SALMINEN_REACH.y)
				var p := sp + d
				if code_at(p.x, p.y) in [WATER, ROAD, SHOULDER, RAIL, OUTSIDE] or wet(p.x, p.y, 0.15):
					continue
				var ci := _dcell(p)
				if ci >= 0 and not _tree_clear.is_empty() and _tree_clear[ci] == 1:
					continue
				var near_road := false
				for rd in north_roads:
					var pts: PackedVector2Array = rd.pts
					for m in range(0, pts.size() - 1):
						if Geometry2D.get_closest_point_to_segment(p, pts[m], pts[m + 1]).distance_to(p) < float(rd.half) + 4.0:
							near_road = true
							break
					if near_road:
						break
				if near_road:
					continue
				var shore_d := d.length()
				var roll := rng.randf()
				var kind: int
				if shore_d < 9.0:
					kind = Forest.BUSH if roll < 0.45 else Forest.BIRCH
				else:
					kind = Forest.BIRCH if roll < 0.3 else (Forest.PINE if roll < 0.65 else (Forest.SPRUCE if roll < 0.9 else Forest.BUSH))
				var hh := rng.randf_range(1.2, 2.6) if kind == Forest.BUSH else rng.randf_range(8.0, 15.0) * (0.75 if shore_d < 9.0 else 1.0)
				trees.append({"pos": Vector3(p.x, h(p.x, p.y), p.y), "h": hh, "sp": kind})
	if trees.is_empty():
		return
	var f := Forest.new()
	f.name = "SalmisenPuut"
	add_child(f)
	f.load_list(trees, 91)
	if B.diag():  # vain testiajoissa
		print("VAALA Salmisen puut: %d" % trees.size())


## Tienpinnat, opaste ja kohteet (mökin rakennusfunktioilla, ankkuroituna T:n kuvaamaan pisteeseen).
func _build_north() -> void:
	if north_roads.is_empty():
		return
	var M: GDScript = load(MOKKI_PATH)
	var sts := {}
	for kind in ["asphalt", "shoulder", "dash", "gravel"]:
		sts[kind] = SurfaceTool.new()
		sts[kind].begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in north_roads:
		var pts: PackedVector2Array = r.pts
		var half: float = r.half
		if r.asphalt:
			_ribbon(sts.shoulder, pts, half + ROAD_SHOULDER, LIFT_SHOULDER)
			_ribbon(sts.asphalt, pts, half, LIFT_ASPHALT)
			_dashes(sts.dash, pts, LIFT_DASH)
		else:
			_soranauha(sts.gravel, pts, half, LIFT_GRAVEL)
	for kind in sts:
		var st: SurfaceTool = sts[kind]
		if _st_empty(st):
			continue
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.name = "JarviseudunTiet"
		mi.mesh = st.commit()
		mi.material_override = _surf_mat(kind)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# Opaste soratien alkuun: laavu.
	var grs := north_roads.filter(func(r: Dictionary) -> bool: return r.name == "Keskimmäisentie")
	if not grs.is_empty() and grs[0].pts.size() > 6:
		var gr: Dictionary = grs[0]
		var p0: Vector2 = gr.pts[3]
		var dir: Vector2 = (gr.pts[6] - gr.pts[3]).normalized()
		var at: Vector2 = p0 + dir.orthogonal() * (NORTH_GRAVEL_HALF + 1.0)
		B.trail_sign(self, Vector3(at.x, h(at.x, at.y), at.y), "Keskimmäisen laavu", atan2(-dir.y, dir.x))
	# Kohteet.
	var rep: Node3D = M.new()
	rep.name = "Jarviseutu"
	rep.set_process(false)
	add_child(rep)
	var put := func(fn: String, key: String, wl_mokki: float, wl_game: float) -> void:
		var a: Vector2 = _north_anchor[key][0]
		var n0 := rep.get_child_count()
		rep.call(fn)
		for ch in rep.get_children().slice(n0):
			if not ch is Node3D:
				continue
			var n3 := ch as Node3D
			var g := _site_pt(a, _north_anchor[key][1], Vector2(n3.position.x, n3.position.z))
			var y := n3.position.y + (wl_game - wl_mokki if n3.has_meta("ground") else h(g.x, g.y))
			n3.position = Vector3(g.x, y, g.y)
			n3.rotation.y -= deg_to_rad(M.YARD_ROT_DEG)
	var to_game := func(key: String, lp: Vector3) -> Vector3:
		var g := _site_pt(_north_anchor[key][0], _north_anchor[key][1], Vector2(lp.x, lp.z))
		return Vector3(g.x, h(g.x, g.y), g.y)
	if _north_anchor.has("rosvo"):
		put.call("_build_rosvo", "rosvo", 0.0, 0.0)
		rosvo_pos = to_game.call("rosvo", rep.rosvo_pos)
	if _north_anchor.has("beach"):
		put.call("_build_salminen_beach", "beach", 0.0, 0.0)
		beach_pos = to_game.call("beach", rep.beach_pos)
	if _north_anchor.has("laavu"):
		var lay: Dictionary = M.keskimmainen_layout()
		put.call("_build_keskimmainen", "laavu", M.water_level(lay.wi), _keskimmainen_wl())
		laavu_fire = to_game.call("laavu", rep.laavu_fire)
		barrel_door = to_game.call("laavu", rep.barrel_door)
	for av: String in ["rosvo", "laavu"]:  # viinakätköt Rosvon ja tynnyrisaunan metsässä (mokki.gd VIINA)
		if not _north_anchor.has(av):
			continue
		put.call("build_viina_" + av, av, 0.0, 0.0)
		var vp: Array = M.viina_positions()
		for i in vp.size():
			if M.VIINA[i].get("at", "") == av + "_metsa":
				doors.append({"id": "viina_" + str(M.VIINA[i].id), "pos": to_game.call(av, Vector3(vp[i].x, 0, vp[i].y)), "out": Vector3.ZERO,
					"text": "Avaa viinakätkö", "hint": "viinakätkölle", "walk": true, "r": 2.2})
	_north_rep = rep
	# Mopomatkan E-kohteet (mopo_trip.gd ovet, main.gd _on_vaala_door): samat kuin mökillä jalan.
	if _north_anchor.has("rosvo"):
		var vs: Vector2 = M.rosvo_stash()
		var stash: Vector3 = to_game.call("rosvo", Vector3(vs.x, 0, vs.y))
		doors.append({"id": "viski", "pos": stash, "out": Vector3.ZERO, "text": "Avaa viinakätkö (Ranta-Rosvon takana)",
			"walk": true})
		doors.append({"id": "rosvo", "pos": rosvo_pos, "out": Vector3.ZERO, "text": "Lue Ranta-Rosvon laatta", "walk": true})
	if _north_anchor.has("beach"):
		var bd: Vector2 = _site_dir(rep._beach_dir).normalized()
		beach_tf = Transform3D(Basis(Vector3.UP, atan2(bd.x, bd.y)), beach_pos)
		# Pinta maastosta kuten Keskimmäisellä: tie.json:n järvitaso (122,74) on Taka-Salmisella 11 m liian matala, ja uimari
		# ui pohjan alla (välianimaatio swim_dive).
		beach_wl = water_y(beach_pos.x + bd.x * 6.0, beach_pos.z + bd.y * 6.0)
		doors.append({"id": "salminen", "pos": beach_pos - Vector3(bd.x, 0, bd.y) * 2.0, "out": Vector3.ZERO,
			"text": "Uimaan: Salminen, maailman paras uimaranta", "walk": true, "r": 7.0})
	if _north_anchor.has("laavu"):
		var lay: Dictionary = M.keskimmainen_layout()
		var dy: float = _keskimmainen_wl() - M.water_level(lay.wi)
		# Mökin paikallisesta kehyksestä pelin kehykseen (kalastuksen minipeli toimii mökin koordinaateissa).
		var a: Vector2 = _north_anchor.laavu[0]
		var o := _site_pt(a, _north_anchor.laavu[1], Vector2.ZERO)
		north_frame = Transform3D(Basis(Vector3.UP, -deg_to_rad(M.YARD_ROT_DEG)), Vector3(o.x, dy, o.y))
		laavu_lake = _site_dir(lay.d).normalized()
		var dock0: Vector3 = to_game.call("laavu", rep.north_dock - Vector3(rep.north_dock_dir.x, 0, rep.north_dock_dir.y) * 9.0)
		doors.append({"id": "tynnyrisauna", "pos": barrel_door, "out": Vector3.ZERO, "text": "Tynnyrisaunan löylyt", "walk": true})
		doors.append({"id": "laavu", "pos": laavu_fire, "out": Vector3.ZERO, "text": "Laavun nuotiolle (makkaranpaisto)", "walk": true})
		doors.append({"id": "kalastus", "pos": dock0, "out": Vector3.ZERO, "text": "Laiturilta soutuveneellä kalaan Keskimmäiselle",
			"walk": true})
	if B.diag():  # vain testiajoissa
		print("VAALA järviseutu: rosvo %s ranta %s laavu %s sauna %s" % [rosvo_pos, beach_pos, laavu_fire, barrel_door])


## Järviseudun mökkikohteet (mokki.gd-instanssi, lapset pelin kehyksessä): tynnyrisauna, vene ja laituri.
var _north_rep: Node3D
var beach_tf := Transform3D()  # Salmisen ranta pelin kehyksessä: vesiraja, +Z järvelle
var beach_wl := 0.0            # Taka-Salmisen vedenpinta
var north_frame := Transform3D()  # Keskimmäisen mökkikehys -> pelin kehys (kalastus)
var laavu_lake := Vector2(0, 1)  # laavulta järvelle


func barrel_frame() -> Transform3D:
	return _north_rep.barrel_frame()


## Tynnyrisaunan runko (mokki.gd set_barrel_state, #164); null, jos järviseutua ei ole rakennettu.
func barrel_body() -> Node3D:
	return _north_rep._barrel_body if _north_rep != null else null


func beach_frame() -> Transform3D:
	return global_transform * beach_tf


func north_boat() -> Node3D:
	return _north_rep.north_boat


func north_dock_local() -> Array:
	return [_north_rep.north_dock, _north_rep.north_dock_dir]


# --- Mökin pihapiiri (mopomatkan lähtö) -----------------------------------------------------------------------

## Mökin paikallisen kehyksen origo Vaalan kehyksessä (molemmat mitataan mökin osoitepisteestä, x itään, z etelään).
func _mokki_c() -> Vector2:
	return load(MOKKI_PATH).YARD_C


## Mökin pihan hiekka. Metsä ympärillä on mökin oma laserkeilattu metsä (mokki.gd _build_forest), ei tehty täällä. Rakennukset tekee mökki
## itse (mokki.gd), joka on sijoitettu tähän kehykseen (YARD_C, YARD_ROT_DEG). Mopo lähtee mökin takaa samasta paikasta.
func _build_mokki_yard() -> void:
	var MokkiScript: GDScript = load(MOKKI_PATH)
	var yard := Node3D.new()
	yard.name = "MokinPiha"
	var c: Vector2 = MokkiScript.YARD_C
	var rot := -deg_to_rad(MokkiScript.YARD_ROT_DEG)
	yard.position = Vector3(c.x, 0, c.y)
	yard.rotation.y = rot
	add_child(yard)
	var to_vaala := func(lp: Vector3) -> Vector3:
		var m: Vector2 = MokkiScript.to_map2(Vector2(lp.x, lp.z))
		return Vector3(m.x, h(m.x, m.y), m.y)
	# Hiekkapiha mökin, saunan ja kesäkeittiön ympärillä: soikio HIEKKA_NOSTO maaston yllä. Kolmiot leikataan maaston ruudukkoon, ja nurmikon
	# (lawn.gd) kohdalla on aukko: muuten hiekka peittää nurmen ja leikkurin pyörät. Aukon reuna jää nurmen reunan alle (lawn.gd REUNA).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nurmi: Rect2 = (MokkiScript.LAWN_RECT as Rect2).grow(-0.24)
	var aukko := PackedVector2Array([nurmi.position, Vector2(nurmi.end.x, nurmi.position.y), nurmi.end, Vector2(nurmi.position.x, nurmi.end.y)])
	var mid: Vector2 = MokkiScript.HIEKKA_KESKI
	var sateet: Vector2 = MokkiScript.HIEKKA_SADE
	var hiekka := func(a: Vector3, b: Vector3, d: Vector3) -> void:
		var palat: Array[PackedVector2Array] = [PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(d.x, d.z)])]
		if Geometry2D.intersect_polygons(palat[0], aukko).size() > 0:
			palat = Geometry2D.clip_polygons(palat[0], aukko)
		for pala in palat:
			var idx := Geometry2D.triangulate_polygon(pala)
			var osat := PackedVector3Array()
			for k in range(0, idx.size(), 3):
				var q: Array[Vector3] = []
				for s in 3:
					var m: Vector2 = MokkiScript.to_map2(pala[idx[k + s]])
					q.append(Vector3(m.x, 0, m.y))
				Terrain.conform_tri(q[0], q[1], q[2], osat, Vector2(_x0, _z0), _cell)
			for t in range(0, osat.size() - 2, 3):
				var kolmio: Array[Vector3] = []
				for s in 3:
					var l: Vector2 = MokkiScript.to_local2(Vector2(osat[t + s].x, osat[t + s].z))
					kolmio.append(Vector3(l.x, h(osat[t + s].x, osat[t + s].z) + MokkiScript.HIEKKA_NOSTO, l.y))
				var ristitulo := (kolmio[1] - kolmio[0]).cross(kolmio[2] - kolmio[0])
				if ristitulo.length() < 1e-5:
					continue  # leikkauksen nollakolmio: normaali olisi satunnainen
				if ristitulo.y > 0.0:  # etupuoli ylöspäin (myötäpäivään ylhäältä)
					kolmio.reverse()
				for v in kolmio:
					# Etäisyys soikion tai nurmikon aukon reunasta (m): sora.gdshader tekee reunasta rosoisen.
					var lp := Vector2(v.x, v.z)
					var reuna := (1.0 - ((lp - mid) / sateet).length()) * minf(sateet.x, sateet.y)
					reuna = minf(reuna, lp.distance_to(lp.clamp(nurmi.position, nurmi.end)))
					st.set_color(Color(maxf(reuna, 0.0), 0, 0))
					st.add_vertex(v)
	var n := 28
	var rings := 12
	for ri in rings:
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var f0 := float(ri) / rings
			var f1 := float(ri + 1) / rings
			var pt := func(f: float, a: float) -> Vector3:
				return Vector3(mid.x + cos(a) * sateet.x * f, 0, mid.y + sin(a) * sateet.y * f)
			var tri: Array = [pt.call(f0, a0), pt.call(f1, a0), pt.call(f1, a1)]
			if ri > 0:
				tri.append_array([pt.call(f0, a0), pt.call(f1, a1), pt.call(f0, a1)])
			for k in range(0, tri.size(), 3):
				hiekka.call(tri[k], tri[k + 1], tri[k + 2])
	st.generate_normals()
	var sand := MeshInstance3D.new()
	sand.name = "Hiekka"
	sand.mesh = st.commit()
	sand.material_override = B.maa_mat("res://shaders/sora.gdshader", {"color_a": Color(0.56, 0.51, 0.41), "color_b": Color(0.67, 0.62, 0.51), "karike": 1.0})
	yard.add_child(sand)
	# Hiekkalaikku rannan kiuaskivikasan alla (mokki.gd KIVIHIEKKA_C, kivet_game.gd): rannan kirjavalla pohjalla tummat kivet
	# eivät erottuisi. Leikataan maaston ruudukon viivoilla kuten pihan hiekka, joten korkeus on sama (maasto + HIEKKA_NOSTO,
	# mokki.gd kivimaa ja pinta_h) eivätkä esineet uppoa siihen; reuna on epäsäännöllinen (mokki.gd kivihiekan_reuna). Pinta on pihan hiekkaa tasaisempi (kuoppaisuus 0,2): pihan hiekan kuoppien varjot
	# ovat kiven kokoisia tummia laikkuja, joista pientä kiveä ei erota.
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kc: Vector3 = MokkiScript.KIVIHIEKKA_C
	var n2 := 48
	var rings2 := 7
	var laikku := func(f: float, a: float) -> Vector3:
		var r: float = MokkiScript.kivihiekan_reuna(a) * f
		var m: Vector2 = MokkiScript.to_map2(Vector2(kc.x + cos(a) * r, kc.z + sin(a) * r * 0.9))
		return Vector3(m.x, 0, m.y)
	for ri in rings2:
		for i in n2:
			var a0 := TAU * i / n2
			var a1 := TAU * (i + 1) / n2
			var f0 := float(ri) / rings2
			var f1 := float(ri + 1) / rings2
			var tri: Array = [laikku.call(f0, a0), laikku.call(f1, a0), laikku.call(f1, a1)]
			if ri > 0:
				tri.append_array([laikku.call(f0, a0), laikku.call(f1, a1), laikku.call(f0, a1)])
			for k in range(0, tri.size(), 3):
				var osat := PackedVector3Array()
				Terrain.conform_tri(tri[k], tri[k + 1], tri[k + 2], osat, Vector2(_x0, _z0), _cell)
				for t in range(0, osat.size() - 2, 3):
					var kolmio: Array[Vector3] = []
					for s in 3:
						var l: Vector2 = MokkiScript.to_local2(Vector2(osat[t + s].x, osat[t + s].z))
						kolmio.append(Vector3(l.x, h(osat[t + s].x, osat[t + s].z) + MokkiScript.HIEKKA_NOSTO, l.y))
					var suunta := (kolmio[1] - kolmio[0]).cross(kolmio[2] - kolmio[0])
					if suunta.length() < 1e-5:
						continue
					if suunta.y > 0.0:  # etupuoli ylöspäin
						kolmio.reverse()
					for v in kolmio:
						st2.add_vertex(v)
	st2.generate_normals()
	var kivihiekka := MeshInstance3D.new()
	kivihiekka.name = "Kivihiekka"
	kivihiekka.mesh = st2.commit()
	kivihiekka.material_override = B.maa_mat("res://shaders/sora.gdshader", {"color_a": Color(0.55, 0.49, 0.37), "color_b": Color(0.66, 0.6, 0.46), "bump": 0.4})
	yard.add_child(kivihiekka)
	# Rakennukset, laituri ja pihan esineet tekee mökki itse (mokki.gd, sijoitettu tähän kehykseen): ei kopiota.
	# Mopon lähtöpaikka: sama kuin mökin parkkipaikka (mokki.gd _build_mopo: kierto PI * 0.9 mökin kehyksessä).
	mokki_mopo = to_vaala.call(MokkiScript.MOPO_LOCAL)
	mokki_mopo_yaw = PI * 0.9 + rot



## Vaalan Veturitalli (#250 P14): punatiilinen vaja OSM:n "Vanhan veturitallin" (VETURITALLI_ID) paikalla radan ja
## Satamantien välisellä aukiolla, kaukana makasiinista. Paikallinen +Z = vajan etupuoli (lähimmälle tielle), ovi
## etuseinässä. Harjakaton molemmat lappeet lasketaan samasta kaltevuudesta. Valentin Vaala -päivinä ovella banderolli.
func _build_veturitalli() -> void:
	var old := PackedVector2Array()
	for bd in data.buildings:
		if int(bd.id) == VETURITALLI_ID:
			for pt in bd.pts:
				old.append(Vector2(pt[0], pt[1]))
	if old.size() < 3:
		push_warning("Vaalan veturitallin pohjaa (VETURITALLI_ID) ei löydy")
		return
	var ob := _obb(old)
	var q: Vector2 = ob.center
	# Etupuoli: pohjan pitkän sivun normaali (ay) siihen suuntaan, jossa lähin tie on (pääsy ovelle).
	var nearest_road := Vector2.INF
	var best := INF
	for r in road:
		var rp := Vector2(r[0], r[2])
		if rp.distance_to(q) < best:
			best = rp.distance_to(q)
			nearest_road = rp
	for sr in data.side_roads:
		if sr.kind != "road":
			continue
		for pt in sr.pts:
			var rp := Vector2(pt[0], pt[1])
			if rp.distance_to(q) < best:
				best = rp.distance_to(q)
				nearest_road = rp
	var out2: Vector2 = ob.ay
	if out2.dot(nearest_road - q) < 0.0:
		out2 = -out2
	var yaw := atan2(out2.x, out2.y)
	var W := minf(20.0, (ob.size as Vector2).x)
	var Dp := minf(9.0, (ob.size as Vector2).y)
	var root := Node3D.new()
	var base := INF  # perustus alimman kulman mukaan, jottei rinteen puolella vaja leiju
	for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var cp := q + (ob.ax as Vector2) * k.x * W / 2.0 + (ob.ay as Vector2) * k.y * Dp / 2.0
		base = minf(base, h(cp.x, cp.y))
	root.position = Vector3(q.x, base, q.y)
	root.rotation.y = yaw
	add_child(root)
	var wall := 4.8
	var brick := Color(0.55, 0.22, 0.16)
	var brick_mat := B.shader_mat("res://shaders/bricks.gdshader", {"brick": Color(0.5, 0.2, 0.14), "mortar": Color(0.74, 0.71, 0.66)})
	var roof_mat := B.shader_mat("res://shaders/metal_roof.gdshader", {"color": Color(0.2, 0.2, 0.22)})
	var trim := Color(0.9, 0.87, 0.78)
	var stone := Color(0.5, 0.49, 0.46)
	var body := B.box(root, Vector3(W, wall, Dp), Vector3(0, wall / 2.0, 0), brick)
	body.name = "Veturitalli"
	(body.get_child(1) as MeshInstance3D).material_override = brick_mat  # tiilipinta (lapsina 0 = törmäysmuoto, 1 = verkko)
	B.mesh(root, B.boxm(Vector3(W + 0.3, 0.7, Dp + 0.3)), Vector3(0, 0.35, 0), stone)  # graniittisokkeli
	# Loiva peltikatto ja leveä vaalea otsapelti (Commonsin kuvat Vaala_engine_shed_20210421_*: lape tuskin näkyy
	# maasta, räystäällä valkoinen peltinauha).
	var a := deg_to_rad(8.0)
	var hw := Dp / 2.0 + 0.5
	var slope := hw / cos(a)
	var fascia := Color(0.88, 0.88, 0.86)
	for s2 in [1.0, -1.0]:
		var r := B.mesh(root, B.boxm(Vector3(W + 0.8, 0.14, slope)), Vector3(0, wall + 0.25 + hw * tan(a) / 2.0, s2 * hw / 2.0), Color(0.45, 0.46, 0.47))
		r.material_override = roof_mat
		r.rotation.x = a * s2
		B.mesh(root, B.boxm(Vector3(W + 0.85, 0.5, 0.08)), Vector3(0, wall + 0.05, s2 * (Dp / 2.0 + 0.5)), fascia)  # otsapelti
		B.mesh(root, B.boxm(Vector3(W + 0.85, 0.06, 0.5)), Vector3(0, wall - 0.18, s2 * (Dp / 2.0 + 0.25)), fascia.darkened(0.2))  # räystään alapinta
	for sx in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.08, 0.5, Dp + 1.0)), Vector3(sx * (W / 2.0 + 0.42), wall + 0.05, 0), fascia)
		var gable := B.mesh(root, PrismMesh.new(), Vector3(sx * (W / 2.0 - 0.1), wall + 0.25 + hw * tan(a) / 2.0, 0), brick)
		gable.scale = Vector3(Dp + 1.0, hw * tan(a), 0.2)
		gable.rotation.y = PI / 2.0
		gable.material_override = brick_mat
	# Tiilipilasterit (ulkonevat 0,15 m) nurkissa ja ikkunoiden välissä sekä tiilinen hammaslista räystään alla.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cp := B.mesh(root, B.boxm(Vector3(0.6, wall - 0.7, 0.6)), Vector3(sx * (W / 2.0 - 0.2), (wall + 0.7) / 2.0, sz * (Dp / 2.0 - 0.2)), brick)
			cp.material_override = brick_mat
	for px in [-5.9, -2.7, 2.7, 5.9]:
		if absf(px) < W / 2.0 - 0.6:
			for sz in [-1.0, 1.0]:
				var pl := B.mesh(root, B.boxm(Vector3(0.45, wall - 0.9, 0.15)), Vector3(px, (wall + 0.5) / 2.0, sz * (Dp / 2.0 + 0.07)), brick)
				pl.material_override = brick_mat
				B.mesh(root, B.boxm(Vector3(0.55, 0.12, 0.25)), Vector3(px, wall - 0.4, sz * (Dp / 2.0 + 0.1)), stone)  # kivinen hattu
	for sz in [-1.0, 1.0]:
		var band := B.mesh(root, B.boxm(Vector3(W, 0.22, 0.1)), Vector3(0, wall - 0.5, sz * (Dp / 2.0 + 0.04)), brick)
		band.material_override = brick_mat
	# Suuri vetoovi etuseinässä: kaksi puista liukulehteä, X-ristikot, ripustuskisko ja saranapellit; kehys valkoinen.
	var front := Dp / 2.0 + 0.04
	B.mesh(root, B.boxm(Vector3(4.4, 3.8, 0.1)), Vector3(0, 1.9, front - 0.02), trim)  # ovikehys
	for dxs in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(1.95, 3.5, 0.1)), Vector3(dxs * 1.0, 1.75, front + 0.04), Color(0.26, 0.2, 0.15))
		for brace in [-1.0, 1.0]:
			var br := B.mesh(root, B.boxm(Vector3(0.12, 3.9, 0.06)), Vector3(dxs * 1.0, 1.75, front + 0.1), Color(0.34, 0.26, 0.18))
			br.rotation.z = brace * 0.5
		for hy in [0.7, 2.8]:
			B.mesh(root, B.boxm(Vector3(1.9, 0.12, 0.05)), Vector3(dxs * 1.0, hy, front + 0.11), Color(0.1, 0.1, 0.11))  # saranapelti
	B.mesh(root, B.boxm(Vector3(4.6, 0.12, 0.12)), Vector3(0, 3.7, front + 0.12), Color(0.12, 0.12, 0.13))  # ripustuskisko
	B.mesh(root, B.boxm(Vector3(0.08, 3.5, 0.08)), Vector3(0, 1.75, front + 0.1), Color(0.12, 0.1, 0.08))
	B.mesh(root, B.boxm(Vector3(4.6, 0.12, 1.4)), Vector3(0, 0.05, front + 0.7), stone)  # kynnyksen kivilaatta
	# Isot ruutuikkunat molemmilla pitkillä sivuilla (kuvat): valkoiset puitteet 3 × 4 ruutua, alla harmaa peltilevy
	# (90-luvun tila ei tiedossa, ks. avoimet-viat), kivinen ikkunalauta.
	for sz in [-1.0, 1.0]:
		var fz: float = sz * (Dp / 2.0 + 0.04)
		for sx in [-4.2, 4.2, -7.6, 7.6, 0.0]:
			if absf(sx) > W / 2.0 - 1.4 or (sz > 0.0 and absf(sx) < 2.0):
				continue
			B.mesh(root, B.boxm(Vector3(2.0, 1.75, 0.08)), Vector3(sx, 3.25, fz - 0.01 * sz), trim)
			B.mesh(root, B.boxm(Vector3(1.8, 1.55, 0.09)), Vector3(sx, 3.25, fz + 0.01 * sz), Ikkunat.julkilasi(1.45))
			for k in 2:
				B.mesh(root, B.boxm(Vector3(0.05, 1.55, 0.1)), Vector3(sx - 0.3 + k * 0.6, 3.25, fz + 0.03 * sz), trim)
			for k in 3:
				B.mesh(root, B.boxm(Vector3(1.8, 0.05, 0.1)), Vector3(sx, 2.86 + k * 0.39, fz + 0.03 * sz), trim)
			B.mesh(root, B.boxm(Vector3(1.9, 1.75, 0.06)), Vector3(sx, 1.5, fz + 0.01 * sz), Color(0.62, 0.63, 0.64))  # peltilevy
			B.mesh(root, B.boxm(Vector3(2.1, 0.12, 0.3)), Vector3(sx, 0.58, fz + 0.1 * sz), stone)
	# Seinälamppu oven yllä ja pari laatikkoa ja tynnyri oven vieressä; radan pätkä oven edessä (veturitalli).
	B.mesh(root, B.boxm(Vector3(0.3, 0.25, 0.3)), Vector3(2.9, 3.4, front + 0.2), Color(0.95, 0.9, 0.6))
	B.mesh(root, B.boxm(Vector3(1.0, 0.8, 0.8)), Vector3(-3.6, 0.4, front + 0.8), Color(0.45, 0.32, 0.2))
	B.mesh(root, B.boxm(Vector3(0.9, 0.6, 0.7)), Vector3(-3.5, 1.1, front + 0.8), Color(0.5, 0.36, 0.22))
	B.mesh(root, B.cyl(0.35, 0.35, 0.95, 12), Vector3(-4.8, 0.48, front + 0.9), Color(0.25, 0.3, 0.36))
	for rx in [-0.72, 0.72]:
		B.mesh(root, B.boxm(Vector3(0.1, 0.12, 6.0)), Vector3(rx, 0.1, front + 3.6), Color(0.35, 0.33, 0.32))  # kiskot
	for k in 7:
		B.mesh(root, B.boxm(Vector3(2.0, 0.1, 0.22)), Vector3(0, 0.04, front + 1.0 + k * 0.85), Color(0.3, 0.2, 0.12))  # pölkyt
	var plate := B.sign_plate(root, "VAALAN VETURITALLI", Color(0.16, 0.12, 0.1), Color(0.97, 0.9, 0.7), 0.85, 100,
		Color(0.8, 0.65, 0.3), "antiikva", {"laji": Kyltit.PUU})
	plate.position = Vector3(0, wall - 0.77, front + 0.21)  # pilasterien ja ripustuskiskon edessä, suorassa: kallistettuna yläreuna meni seinän sisään
	var banner := B.sign_plate(root, "VALENTIN VAALA -ELOKUVAPÄIVÄT\nEsityksiä klo 13-17", Color(0.95, 0.93, 0.86), Color(0.5, 0.1, 0.1), 0.5, 60,
		Color(0.5, 0.1, 0.1), "antiikva", {"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	# Banderolli seisoo kahden tolpan välissä vajan vieressä, jottei ovi peity.
	var bw: float = banner.get_meta("width")
	banner.position = Vector3(W / 2.0 + 1.0 + bw / 2.0, 2.4, front + 1.5)
	for sx in [-1.0, 1.0]:
		B.mesh(banner, B.boxm(Vector3(0.12, 2.4, 0.12)), Vector3(sx * (bw / 2.0 - 0.1), -1.2, 0), Color(0.3, 0.22, 0.14))
	banner.visible = false
	veturitalli_banner = banner
	# Puut pois vajan edestä (kyltti ja ovi näkyvät pelikameralle 14 m päästä): piha vajasta 16 m ulospäin.
	if not _tree_clear.is_empty():
		var yard := PackedVector2Array()
		for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var yq := root.transform * Vector3(k.x * (W / 2.0 + 3.0), 0, -Dp / 2.0 if k.y < 0 else Dp / 2.0 + 16.0)
			yard.append(Vector2(yq.x, yq.z))
		var keep := _drive
		_drive = _tree_clear  # piirtoapurit kirjoittavat _driveen
		_drive_poly(yard, 2.0)
		_tree_clear = _drive
		_drive = keep
	var out := Vector3(out2.x, 0, out2.y)
	var dq := q + out2 * (Dp / 2.0 + 2.2)
	veturitalli_door = Vector3(dq.x, h(dq.x, dq.y), dq.y)
	doors.append({"id": "veturitalli", "pos": veturitalli_door, "out": out, "hint": "Veturitalliin", "text": "Veturitalli: elokuvaesitys"})
