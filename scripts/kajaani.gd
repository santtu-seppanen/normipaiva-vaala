extends Node3D
## Kajaanin keskusta 1990-luvulla karttatarkkana: OpenStreetMapin kadut, rata, rakennukset ja vedet sekä MML:n 2 m
## korkeusmalli 1:1 (tools/kartta/kajaani.py -> assets/kajaani/kartta.json ja maasto.bin). Kehys: origo Kajaanin
## rautatieaseman keskellä, x itään, z etelään, metreinä (kuten mökin kartta.json). 90-luvun tila: leivonta jättää
## pois 2000-luvun rakennukset (Raatikeskus, Kaukavesi, Prisma), ja kylteissä on vain 90-luvun nimiä.
##
## Rakenne kuten Vaalan kartassa (vaala.gd): maasto lohkoina ground_blend-varjostimella ja HeightMapShape3D-törmäyksellä
## (Terrain.COLLISION_LAYER), Kajaaninjoki ja Kaupunginlampi korkeusmallin tasoitetulla pinnalla (koskissa ja padoilla
## porras), kadut ja polut maastoon sovitettuina nauhoina (Terrain.conform_tri), sillat kansina, talot yhdistettyinä
## meshinä (facade.gdshader, roof.gdshader) ja ikkunat MultiMesheinä. Maamerkit omilla malleillaan: rautatieasema
## (1904, harmaa-kerma puu), Kajaanin kirkko, Raatihuone kellotorneineen, linnan rauniot ja paperitehtaan piiput.
##
## Pelaaja kävelee on_foot.gd-kävelijällä (world = tämä solmu). Taskukohtausten tapaan: enter()/leave(), hint, spot,
## busy, signaalit exited(minne) ja acted(mitä). Junalla tullaan laiturille (arrive) ja lähdetään laiturilta (main.gd).

const B := preload("res://scripts/build.gd")
const Katuvalot := preload("res://scripts/katuvalot.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const OnFoot := preload("res://scripts/on_foot.gd")
const Forest := preload("res://scripts/forest.gd")
const Train := preload("res://scripts/train.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Merkit := preload("res://scripts/liikennemerkit.gd")
const MeshBundle := preload("res://scripts/mesh_bundle.gd")
const Atm := preload("res://scripts/atm.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const KeittoGame := preload("res://scripts/keitto_game.gd")
const TorimyyntiGame := preload("res://scripts/torimyynti_game.gd")
const SoittokuntaGame := preload("res://scripts/soittokunta_game.gd")
const LehdenjakoGame := preload("res://scripts/lehdenjako_game.gd")
const BusTraffic := preload("res://scripts/linja_autoliikenne.gd")
const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const Polkupyora := preload("res://scripts/polkupyora.gd")
const Matkamaisema := preload("res://scripts/matkamaisema.gd")
const Perhotarvikkeet := preload("res://scripts/perhotarvikkeet.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")
const Horisontti := preload("res://scripts/horisontti.gd")

const DATA := "res://assets/kajaani/kartta.json"
const MAASTO := "res://assets/kajaani/maasto.bin"
## Siltojen kannet ja Sotkamontien penger laserista (tools/kartta/kajaani_sillat.py).
const SILLAT := "res://assets/kajaani/sillat.json"

enum { FOREST, GRASS, YARD, PAVED, WATER, RAIL, GRAVEL }
const NO_WATER := -999.0
const PLAY_MARGIN := 70.0  # kävelyalue: ruudukon reunasta näin paljon sisään
const TORI := Vector2(-163.0, -500.0)  # Kauppatori (OSM 571430614)
const STATION_ID := 157295018
const CHURCH_ID := 165054528
const RAATIHUONE_ID := 643058456
const LINNA_ID := 711601524
const BUS_ID := -17  # vanha linja-autoasema, leivottu pohja (tools/kartta/kajaani.py bus_station)
const ORTODOKSI_ID := 643101568
const TOWNHALL_ID := 571430612
## Paperitehdas (UPM, suljettiin 2008; 90-luvulla käynnissä) on kartan länsipuolella Renforsin Rannassa: piiput
## horisonttiin oikeille paikoilleen (Nominatim "Renforsin Ranta" 64.2339 N 27.6868 E).
const MILL := Vector2(-2503.0, -1545.0)
const TEHDASKATU_PAA := Vector2(-1207.9, -1071.5)  # portti (paperitehdas.gd TEHDASKATU_LOPPU)

## Kyltit 90-luvun nimillä (OSM-tunniste tai osoite -> kyltti). Nykyiset liikkeet jätetään nimettömiksi.
const SIGNS := {
	571430612: ["KAJAANIN KAUPUNGINTALO", Color(0.15, 0.2, 0.35), Color(0.95, 0.95, 0.9)],
}
## Talokohtainen ulkoasu lähteiden mukaan (OSM-tunniste -> ohitukset): "col" seinän väri, "kind" materiaali (WOOD,
## BOARD, BRICK, PLASTER, CONCRETE), "levels" kerrokset, "flat" tasakatto, "shop" näyteikkunat, "awn" markiisin väri
## (AWNINGS-indeksi, -1 = ei markiiseja), "awn_y" markiisien korkeus, "win_levels" monessako alimmassa kerroksessa
## on ikkunat, "kellari" alarinteen kellaririvien kerroskorkeus (rinnetalo, jonka ylärinteen kerros on korkea sali; muuten
## kellaririvit ovat pääkerroksen korkuisia), "kellari_ikkuna" kellaririvien ikkunat matalina sokkeli-ikkunoina (korkeus
## kertoimena, yläreuna lattiatasossa; kuvan "sokkelin kellari-ikkunat eivät ole kerros"), "hip" aumakatto (flat false), "naytto" ilmansuunnat, joiden seinille näyteikkunat myös ilman katua. Kuvan kerrosluku ja katto voittavat laserin (_build_buildings). Lähteet docs/pelin-sisalto.md.
const BUILDING_LOOKS := {
	# Seurahuone, Kauppakatu 11 (Eino Pitkänen 1945): valkoinen funkis, tasakatto (kuva 2021): Kauppakadun siivessä
	# liikekerros, lasinauhakerros ja kaksi ikkunariviä, kulmaosassa liikekerros ja kolme ikkunariviä = 4 kerrosta
	# (Kauppakatu_11_Kajaani_20210421.jpg, rivit pystysuorilta seinäpätkiltä, käyttäjä hyväksynyt; laser 15,9 m).
	37901713: {"col": Color(0.94, 0.94, 0.91), "kind": PLASTER, "levels": 4, "flat": true, "shop": true, "awn_y": 2.85},
	# Hotelli Valjus, Kauppakatu 20 (kuva 1989): 2 kerrosta (käyttäjä, #124): katutason näyteikkunat ja yksi korkea
	# ikkunakerros (alaosassa mustat ROSIS CLUB -markiisit), niiden yllä korkea vaalea profiilipeltiotsa ilman ikkunoita
	# ("otsa": laserkorkeus 14,4 m pidetään).
	706391238: {"col": Color(0.84, 0.85, 0.84), "kind": BOARD, "levels": 2, "otsa": true, "flat": true, "shop": true, "awn": 0, "awn_y": 6.1},
	# Hotelli Kajanus, Koskikatu 3 (1986): beige tiili, 4 kerrosta, tasakatto (kuvat 2022 ja 2024).
	173780332: {"col": Color(0.9, 0.81, 0.62), "kind": BRICK, "levels": 4, "flat": true},
	# Kauppakatu 21 (Valde Aulanko 1939, hotelli-ravintola ja liiketalo): valkoinen funkis, tasakatto (kuva 2014).
	# Kauppakatu_Kajaani_20090116.jpg (2009) ja Raatihuoneentori_in_Kajaani.jpg (2014): liikekerros, tummapuitteinen
	# nauhaikkunakerros ja kaksi ikkunariviä = 4 kerrosta (laser 16,8 m: korkeat kerrokset), katolla kolme lipputankoa.
	232773152: {"col": Color(0.93, 0.93, 0.9), "kind": PLASTER, "levels": 4, "flat": true, "shop": true, "liput": 3, "frame": 2, "nauhavyo": [1, Color(0.2, 0.2, 0.22)], "kulmaparvekkeet": Color(0.08, 0.08, 0.09)},
	232773031: {"col": Color(0.93, 0.93, 0.9), "kind": PLASTER, "flat": true},
	# Kauppakatu 24, Wuoren kirjakauppa (kuva 1989): valkoinen klinkkerijulkisivu, näyteikkunat, 2 kerrosta (laser 7–8 m;
	# Koivukoskenkadun kulman Texman-talo on oma osansa -241).
	233176822: {"col": Color(0.92, 0.92, 0.89), "kind": BRICK, "levels": 2, "flat": true, "shop": true, "awn": -1},
	# Kauppakatu 26:n Kauppakadun siipi (kuvat Suutari ja Wuori 1989, laser 2011–2020 13 m): valkoinen 4-kerroksinen
	# nauhaikkunatalo, tasakatto, katutasossa Instrumentarium. Keltainen Suutari-talo oli sen ja Wuoren välissä (-26).
	37901712: {"col": Color(0.95, 0.95, 0.9), "kind": CONCRETE, "levels": 4, "flat": true, "shop": true, "awn": -1},
	# Anttila, Kauppakatu 5 (Heps 1978 -> Anttila -2016; kuvat 2008 ja 2014): 1 korkea myymäläkerros (käyttäjä, #124), harmaa metallikasetti,
	# katutasossa lasinauha.
	232553552: {"col": Color(0.82, 0.84, 0.86), "kind": CONCRETE, "levels": 1, "flat": true, "shop": true, "awn": -1, "liput": 3},
	# K-market, Kauppakatu 10 (ilmakuvat 1987 ja 2001: matala, laaja myymälä parkkeineen): kuten Anttila, näyteikkunat
	# katutasossa ja umpinainen yläosa. Väri ja julkisivu ovat arvauksia (kuvaa 90-luvulta ei löytynyt).
	571430607: {"col": Color(0.88, 0.87, 0.83), "kind": CONCRETE, "levels": 2, "win_levels": 1, "flat": true, "shop": true, "awn": -1},
	# Kajaanin jäähalli (1989, Kuntokatu 13): yksi korkea halli ilman ikkunarivejä, vaalea profiilipelti (kuvaa ei
	# löytynyt: 80-luvun jäähallin yleiskuva, V-rivi), räystäs laserin mukaan n. 11 m.
	828196483: {"col": Color(0.74, 0.77, 0.8), "kind": BOARD, "levels": 1, "win_levels": 0, "korkeus": 11.0, "flat": true, "shop": false, "awn": -1},
	# Kainuun Kansanpirtti, Linnankatu 2 (Kino Sisu 1981–2003): okra rappaus, satulakatto (kuva 2025). Rinnetalo (#124,
	# käyttäjän tarkistus): ylärinteen (itä, maa 145 m) puolella 1 korkea kerros, alarinteen (länsipääty, maa 138,7 m)
	# puolella 3 kerrosta = kaksi kellaririviä (_windows) 2,9 m:n välein pääkerroksen alla.
	670307938: {"col": Color(0.86, 0.76, 0.52), "kind": PLASTER, "levels": 1, "kellari": 2.9, "flat": false},
	# Puretut (tools/kartta/kajaani_puretut.py, pohja ja korkeus 2016 laserista):
	# Pekka Heikkisen leipomo, Välikatu 7 (1940-luvun loppu, paloi 2018, purettu 2021; Yle 2021 kuva): kaksikerroksinen
	# rapattu tiilitalo, vaalea harmaanbeige rappaus, katutasossa näyteikkunat ja tumma markiisi, katolla tiilipiippu.
	-7: {"col": Color(0.84, 0.82, 0.77), "kind": PLASTER, "levels": 2, "shop": true, "awn": 0, "awn_y": 2.85, "piippu": true},
	-107: {"col": Color(0.8, 0.78, 0.73), "kind": PLASTER, "levels": 1, "flat": true},
	# Kauppakatu 30: 1971 liiketalo Raatihuoneen vieressä (myöhemmin S-market, purettu 2020; Yle 2010, 2019, Commons 2018,
	# kuvat 2003 ja 2009): matala tasakattoinen laatikko, torin ja Linnankadun puolella yhtenäiset näyteikkunat, niiden
	# yllä vaalea profiilipeltinen otsanauha, kattoreunalla lipputangot; Pohjolankadun puoli umpinainen huoltopiha.
	# Domino-baari kellarissa (90-luvun loppu, suljettiin 2000; suomi24).
	-30: {"col": Color(0.86, 0.86, 0.84), "kind": BOARD, "levels": 1, "flat": true, "shop": true, "awn": -1, "liput": 10},
	# Pääkirjasto, Seminaarinkatu 15 (Seppo Valjus Ky 1985; kajaani.fi, Commons 2020): hiekanvärinen puhtaaksimuurattu tiili,
	# kirkkaanpunaiset ikkunapuitteet (Kajaani_main_library.jpg).
	121529266: {"col": Color(0.86, 0.76, 0.55), "kind": BRICK, "frame": 3, "shop": false, "awn": -1, "win": Vector2(1.7, 1.25), "gap": 0.75},
	# Laserin mukaan (kajaani.py SPLITS): 11 m keskisali ja sen eteläkulmassa korkea osa (12 m + pulpettikatto 15 m:iin
	# lounaisseinällä, _build_kirjasto_ovi), siivet 6 m. Käyttäjän kuvat: korkean osan lounaisseinä on umpinainen.
	-1215: {"col": Color(0.86, 0.76, 0.55), "kind": BRICK, "frame": 3, "shop": false, "awn": -1, "levels": 2, "flat": true,
		"korkeus": 11.0, "win": Vector2(1.7, 1.25), "gap": 0.75},
	-1217: {"col": Color(0.86, 0.76, 0.55), "kind": BRICK, "frame": 3, "shop": false, "awn": -1, "levels": 2, "win_levels": 0,
		"flat": true, "korkeus": 9.0},  # lasikaton alla oleva 9 m kaista (laser t 11–17,5)
	-1216: {"col": Color(0.86, 0.76, 0.55), "kind": BRICK, "frame": 3, "shop": false, "awn": -1, "levels": 3, "win_levels": 1,
		"flat": true, "korkeus": 12.0, "win": Vector2(1.7, 1.25), "gap": 0.75},
	# 90-luvun pohjat 2026 (tools/kartta/kajaani.py SPLITS ja kajaani_puretut.py GAPS, docs/pelin-sisalto.md):
	# Kauppakatu 26:n ja Wuoren välinen keltainen 2-kerroksinen liiketalo (kuvat Suutari ja Wuoren kirjakauppa 1989,
	# purettu 1989–2001): okrankeltainen rappaus, ruskeat puitteet, punavalkoinen markiisi; kaakkoispäässä kapea kerma
	# osa (Pekka Pietarin tori), vihreä Millatuulia-markiisi.
	-26: {"col": Color(0.86, 0.72, 0.42), "kind": PLASTER, "levels": 2, "flat": true, "shop": true, "awn": 1, "awn_y": 2.85},
	-126: {"col": Color(0.9, 0.86, 0.78), "kind": PLASTER, "levels": 2, "flat": true, "shop": true, "awn": 2, "awn_y": 2.85},
	# Texman, Kauppakadun ja Koivukoskenkadun kulma (kuvat Wuoren kirjakauppa ja Valjus 1989, laser aumakatto 9–11 m): 2 kerrosta (#124),
	# ruskeanbeige tiili, katutasossa sinivalkoiset markiisit. Kattomuoto laserista (ei "flat").
	-241: {"col": Color(0.62, 0.5, 0.38), "kind": BRICK, "levels": 2, "shop": true, "awn": 3, "awn_y": 2.85},
	# Suomen Yhdyspankki (kuva 1989, laser 14,4 m): katutaso ja 3 lasikerrosta = 4 kerrosta (käyttäjä, #124), tummat rintapellit ja leveät ikkunat
	# (päätyseinän valkoinen SYP-kenttä on kylttinä).
	-201: {"col": Color(0.25, 0.27, 0.27), "kind": CONCRETE, "levels": 4, "flat": true, "shop": true, "awn": -1},
	# City Bingo Lönnrotinkadun kulmassa (kuva 1989, laser 8 m): 2 kerrosta, vaalea betonirunko.
	-202: {"col": Color(0.72, 0.7, 0.66), "kind": CONCRETE, "levels": 2, "flat": true, "shop": true, "awn": -1, "win_levels": 1},
	# (yläkerta on ruskeaa lasia betoniruudukossa: FACADE_SIGNS "lasiruudukko", Yhdyspankki_Kajaani_1989.jpg)
	# Commons-kuvat 2026 (havainnot katu, talot ja historia): kuva ennen laseria. Lisäavaimet: "korkeus" räystään korkeus
	# maasta kuvasta (laser hylätään), "sokkeli" korkea sokkeli ikkunoiden alla, "rise" katon nousu, "lape" aumakaton
	# lappeen syvyys monikulmaisella pohjalla (_hip_any), "roof" 90-luvun kattoväri, "win" ikkunan koko (kertoimet), "gap"
	# ikkunaväli, "frame" puitteiden väri (FRAME_COLS: 0 valkoinen, 1 ruskea, 2 tumma) ja "kuisti" (_kuisti).
	# Kainuun museo, Asemakatu 4 (1931): Kainuun_museo.jpg (2017), Kainuu_Museum_Asemakatu_4_Kajaani_20250409.jpg (2025):
	# kaksi korkeaa kerrosta, beige rappaus, matala vaalean pellin aumakatto, tummanruskeat puitteet; Pohjolankadun
	# päädyssä hieman keskeltä länteen päätykolmiollinen sisäänkäyntikuisti.
	516817389: {"col": Color(0.79, 0.72, 0.6), "kind": PLASTER, "levels": 2, "flat": false, "hip": true, "rise": 3.0, "shop": false,
		"awn": -1, "frame": 1, "sokkeli": 1.2, "win": Vector2(0.75, 1.3), "gap": 0.75, "kuisti": {"katu": "Pohjolankatu", "x": -1.5, "w": 6.2, "d": 1.4, "h": 4.6, "rise": 1.4}},
	# Kajaanin taidemuseo (poliisitalo, Eino Pitkänen 1936; kajaani.fi "Poliisilaitoksesta taidemuseoksi"), Linnankatu 14: Kajaani_art_museum_2020-07-16.jpg (2020) ja
	# Linnankatu_Kajaani_20090116.jpg (2009): valkoinen funkis, kaksi korkeaa kerrosta leveine ikkunoineen, tasakatto.
	230941730: {"col": Color(0.93, 0.93, 0.91), "kind": PLASTER, "levels": 2, "flat": true, "shop": false, "awn": -1, "frame": 0,
		"win": Vector2(1.5, 0.9)},
	# Sissilinna (suojeluskuntatalo 1925), Asemakatu 6: KajaaniSissilinna.jpg (2011; 2025 kuvissa korjattu, musta katto):
	# vaaleankeltainen vaakalaudoitus, valkoiset listat ja puitteet, aumakatot vaaleaa peltiä.
	# Kaupunginteatteri (vanha puinen kaupungintalo, Kauppakatu 14; kaupungintalon pohjasta jaettu -611): kuvat 1961
	# (JOKAKAL3B-9658) ja 2019 (KajaaniTheatre01.jpg), ilmakuva 1987: kaksikerroksinen vaalea vaakalaudoitus korkealla
	# harmaakivijalalla, tummemmat oliivinvihreät listat, peltinen aumakatto; kulmatorni _build_teatteri_torni.
	# Kuva Kauppakadulta (käyttäjän kuva, talvi): yksi korkea kerros korkealla graniittijalalla, korkeat valkoiset
	# ikkunat, poikkipääty Kauppakadulle (suippokaari-ikkuna, harjatanko), oliivinvihreät pilasterit ja vaakalistat,
	# kulmatorni kaartuvalla katolla ja korkealla tangolla (_build_teatteri_torni).
	-611: {"col": Color(0.78, 0.77, 0.68), "kind": WOOD, "levels": 1, "flat": false, "hip": true, "korkeus": 6.8, "sokkeli": 1.3,
		"rise": 4.6, "lape": 4.5, "roof": Color(0.62, 0.64, 0.65), "shop": false, "awn": -1, "frame": 0, "win": Vector2(1.35, 2.6), "gap": 1.0,
		"ovet": false, "viisto": {"kulma": Vector2(-213.0, -498.7), "pituus": 1.6}, "kuisti": {"katu": "Kauppakatu", "x": -15.95, "w": 8.5, "d": 0.6, "h": 6.8, "rise": 4.2, "ovi": false},
		# Kulman poikkikadun (aineistossa Lönnrotinkatu) poikkipääty (KajaaniTheatre02.jpg): ikkunasarakkeista arvioituna n. 20-28 m kulmasta, sama korkeus.
		"kuisti2": {"katu": "Lönnrotinkatu", "x": 3.5, "w": 8.5, "d": 0.6, "h": 6.8, "rise": 4.2, "ovi": false}},
	643094591: {"col": Color(0.9, 0.85, 0.66), "kind": WOOD, "levels": 2, "flat": false, "hip": true, "rise": 4.0, "lape": 5.0,
		"roof": Color(0.55, 0.57, 0.6), "shop": false, "awn": -1, "frame": 0, "pilasterit": Color(0.97, 0.96, 0.92)},
	# Kajaanin seminaarin päärakennus (1930), Seminaarinkatu 2: Kajaanin_seminaari_p__rakennus_20210421_01.jpg ja _20210623.jpg
	# (2021; sama asu 2007 ja 2014): kolme korkeaa kerrosta korkealla lohenpunaisella sokkelilla, kerma rappaus, valkoiset
	# 6-ruutuiset ikkunat, loiva aumakatto (laserin 16 m on katon keskikorkeus, räystäs kuvasta n. 14,5 m).
	643050656: {"col": Color(0.9, 0.86, 0.8), "kind": PLASTER, "levels": 3, "flat": false, "hip": true, "korkeus": 14.5, "sokkeli": 2.0,
		"rise": 2.0, "lape": 6.0, "shop": false, "awn": -1, "frame": 0, "win": Vector2(1.05, 1.5),
		"sokkeli_col": Color(0.86, 0.6, 0.52), "kaaret": 1, "katos": {"suunta": "SE", "w": 3.6, "d": 2.2, "pylvaat": 2, "y": 3.4}},
	# Kajaanin lyseo (1924, laajennus 1969), Väinämöisenkatu 6: Kajaani_Lyceum_1__Koulukatu_.jpg ja
	# Lyseo_V_in_m_isenkatu_6_Kajaani_20250109_01.jpg (2025): voinkeltainen rappaus, valkoiset puitteet, neljä ikkunariviä
	# (kolme kerrosta ja korotettu kellari), aumakatot. Väri ennen 2020-luvun korjausta on arvio.
	# Vanha lyseo on kortteliin jaettu koillissiipi -191 (ilmakuvat 1974 ja 1987: aumakatto); muu kortteli on
	# tasakattoisia laajennuksia (väri arvio, kuvaa ei ole).
	-191: {"col": Color(0.92, 0.86, 0.68), "kind": PLASTER, "levels": 4, "flat": false, "hip": true, "korkeus": 13.5, "rise": 3.5,
		"lape": 6.0, "roof": Color(0.27, 0.28, 0.3), "shop": false, "awn": -1, "frame": 0, "pilasterit": Color(0.96, 0.96, 0.94)},
	1058190719: {"col": Color(0.88, 0.84, 0.72), "kind": PLASTER, "levels": 3, "flat": true, "shop": false, "awn": -1, "frame": 0},
	# Kansanlähetyksen rukoushuone Lähetyskoti (1920), Sammonkatu 5: L_hetyskoti_Sammonkatu_5_Kajaani_20210623_01.jpg ja _02.jpg
	# (2021): yksi korkea salikerros, aprikoosinkeltainen vaakalaudoitus, korkeat kaari-ikkunat tummanpunaisin kehyksin,
	# jyrkkä punainen peltikatto, Sammonkadun päädyssä kahden valkoisen pylvään kuisti (KANSANLÄHETYS friisissä).
	532271490: {"col": Color(0.92, 0.82, 0.66), "kind": WOOD, "levels": 1, "flat": false, "rise": 4.8, "roof": Color(0.62, 0.33, 0.31),
		"shop": false, "awn": -1, "frame": 4, "win": Vector2(1.15, 2.8), "gap": 1.4, "sokkeli": 1.0, "pilasteri_lev": 0.3,
		"kuisti": {"katu": "Sammonkatu", "w": 3.4, "d": 1.7, "h": 4.8, "rise": 1.4, "pylvaat": true}, "pilasterit": Color(0.97, 0.95, 0.9),
		"kaaret": 1, "paaty": {"katu": "Sammonkatu", "risti": true, "ikkuna": true, "piippu": true}},
	# Koskikara (Eino Pitkänen 1940), Brahenkatu 5: Kajaani_Koskikara.jpg (2016), Koskikara_Kajaani_20210421.jpg (2021):
	# funkis, harmaanbeige roiskerappaus, kaksikerroksinen päämassa ja kattoterassillinen siipi, tasakatot, ruskeat puitteet.
	243278927: {"col": Color(0.8, 0.79, 0.72), "kind": PLASTER, "levels": 2, "korkeus": 7.8, "flat": true, "shop": false, "awn": -1, "frame": 1, "katos": {"katu": "", "w": 7.0, "d": 3.0, "pylvaat": 3, "col": Color(0.85, 0.84, 0.8), "y": 3.0}},
	# Koivukosken voimalaitos (1943), Brahenkatu 1a: Koivukosken_voimalaitos.jpg ja Koivukoski_power_plant_on_a_winter_morning.jpg
	# (2014): kermanvalkoinen funkis-konesali, tasakatto (laserin harja on padon laitteita), tummat ikkunat.
	# Kuvakeskus Hynnisen kulmatalo, Kauppakatu 17 / Kirkkokatu (funkis): Kajaani_Kauppakatu.jpg (2017), käyttäjän kuva ja
	# A_view_to_the_corner_of_Kauppakatu_and_Kirkkokatu_in_Kajaani.JPG (2014): valkoinen 4-kerroksinen, tasakatto, kulma
	# pyöristetty (viisto + _build_hynninen: kaareva lasierkkeri ja kaksi päällekkäistä kaarevaa umpikaideparveketta,
	# ylimpänä räystään kaareva otsa). 4 kerrosta: liikekerros, erkkerikerros ja kaksi parvekekerrosta (käyttäjä ja kuvat).
	37901307: {"col": Color(0.9, 0.9, 0.86), "kind": PLASTER, "levels": 4, "flat": true, "shop": true, "awn": -1, "frame": 2,
		"viisto": {"kulma": Vector2(-390.7, -716.7), "pituus": 2.6}, "liikekerros": Color(0.3, 0.28, 0.27)},
	# Kerrokset (käyttäjä, #124): 3, ylin kerros kapeampi (takaosan korotus, nauha pieniä ikkunoita); porrastus tekemättä (V-171).
	116907604: {"col": Color(0.88, 0.87, 0.8), "kind": PLASTER, "levels": 3, "flat": true, "shop": false, "awn": -1, "frame": 2,
		"sokkeli": 3.0, "win": Vector2(0.8, 1.6)},
	# Lussitupa (sulunvartijan mökki 1880, kunnostettu 1985), Ämmäkosken pohjoisranta: Lussitupa.jpg (2009) ja
	# Lussitupa_Kajaani_20210421_01.jpg (2021): yksikerroksinen vaaleanharmaa puutalo graniittisokkelilla, satulakatto
	# mustaa peltiä (laser on puiden latvoista: korkeus kuvasta).
	173780333: {"col": Color(0.84, 0.85, 0.84), "kind": WOOD, "levels": 1, "flat": false, "korkeus": 3.6, "rise": 2.0, "shop": false,
		"awn": -1, "frame": 0},
	# Karolineburgin kartano (1836), Karoliinantie 8: Karolineburg_Manor_Kajaani_20210421_01.jpg (2021), Karolineburg.jpg
	# (2019): kaksikerroksinen okrankeltainen puukartano, valkoiset listat ja puitteet, tummanharmaa aumakatto.
	# Vertailu 2026 (Karolineburg_Manor_Kajaani_20210421_01.jpg): vaaleampi keltainen, tiheämmät korkeat ikkunat ja
	# lohkokivisokkeli; puutarhan (etelä)puolen länsipäässä kaksikerroksinen valkoinen kuisti ja edessä lohkokivinen
	# tukimuuri (_build_karolineburg). Ilmakuvat 1974 ja 1987: talo paikallaan.
	828268026: {"col": Color(0.93, 0.82, 0.56), "kind": WOOD, "levels": 2, "flat": false, "hip": true, "rise": 3.0, "lape": 4.0,
		"shop": false, "awn": -1, "frame": 0, "sokkeli": 1.1, "win": Vector2(0.95, 1.3), "gap": 0.72},
	# Kainuun Sanomien talo, Kauppakatu 34 (1930-l.): Kainuun_Sanomat_20090116.jpg (2009) ja
	# Old_office_of_newspaper_Kainuun_Sanomat_in_Kajaani.jpg (2014): vaaleankeltainen 4-kerroksinen funkis, tasakatto,
	# katutasossa näyteikkunat punavalkoisin markiisein, katolla KAINUUN SANOMAT torin puolella.
	# Vertailu 2026-12 (Old_office_...jpg): seinä vaaleampi (pelissä oliivinen), torin puolella näyteikkunat ja markiisit.
	230941731: {"col": Color(0.97, 0.93, 0.7), "kind": PLASTER, "levels": 4, "flat": true, "shop": true, "awn": 1, "awn_y": 2.9, "frame": 0,
		"naytto": ["SE"]},
	# Kauppakatu 9 (1950-l. liike- ja toimistotalo): Kauppakatu_9_Kajaani_20210421_01.jpg ja _02.jpg (2021): 4 kerrosta (liikekerros + 3 ikkunariviä, #124),
	# kermanvalkoiset pilasterit ja okrat rintapaneelit, pronssinruskeat puitteet, ulkoneva tasakaton lippa.
	230997611: {"col": Color(0.91, 0.86, 0.74), "kind": PLASTER, "levels": 4, "flat": true, "shop": true, "awn": -1, "frame": 1,
		"pystynauhat": Color(0.95, 0.92, 0.84), "liikekerros": Color(0.42, 0.33, 0.32)},
	# Kauppakatu 15 / Kirkkokatu 23 (1950-l.): Kauppakatu_15_Kajaani_20210421.jpg (2021): valkoinen 4-kerroksinen (kulmamassa, #124; kapea torniosa 5),
	# loiva aumakatto leveine räystäineen, katutasossa näyteikkunat.
	233174789: {"col": Color(0.92, 0.92, 0.9), "kind": PLASTER, "levels": 4, "flat": false, "hip": true, "rise": 3.2, "shop": true,
		"awn": -1, "frame": 0, "raystas": Color(0.45, 0.3, 0.2)},
	# Wanha Kerho, Kauppakatu 40 (1910-l.): Wanha_Kerho_Kauppakatu_40_Kajaani_20210421_01.jpg ja _02.jpg (2021): kaksi kerrosta,
	# persikka rappaus, korkea harmaa graniittisokkeli, jyrkkä ruskeanharmaa taitekatto (laserin 9,8 m on katon tasainen yläosa).
	643078092: {"col": Color(0.87, 0.7, 0.56), "kind": PLASTER, "levels": 2, "flat": false, "hip": true, "korkeus": 7.4, "sokkeli": 1.1,
		"rise": 2.4, "lape": 1.4, "shop": false, "awn": -1, "frame": 0,
		# Kulman lyhyt päätyseinä (Commons _01): umpinainen, alakerrassa kaksi isoa kaari-ikkunaa okrankeltaisin kaarin.
		"sokkeli_col": Color(0.6, 0.58, 0.55), "umpiseina": [Vector2(-638.2, -950.3)],
		"isot_kaaret": {"seina": Vector2(-638.2, -950.3), "n": 2, "col": Color(0.72, 0.55, 0.22)}},
	# Kauppakatu 1–3 (funkiskortteli, 1930-l.; ennallaan 1987 ja 2001 ilmakuvissa), KartaView 2017: Kauppakatu 1 valkoinen
	# kolmikerroksinen funkistalo, Pohjolankadun kulmassa pyöreä torni; Kauppakatu 3 vaalea kolmikerroksinen, ikkunarivien
	# välissä sinertävät paneelit ja koko julkisivun levyinen sininen profiilipeltikatos näyteikkunoiden yllä. Räystäs
	# 12 m laserista 2016 ja 2020 (OSM-pohjien oma laserkorkeus jäi katoksen tasolle).
	706819963: {"col": Color(0.92, 0.92, 0.89), "kind": PLASTER, "levels": 3, "korkeus": 12.0, "flat": true, "shop": true, "awn": -1, "frame": 0},
	# 706819964 on Kauppakadun puoleinen matala liikesiipi (laser 2016 ja 2020: 4 m), ei kolmikerroksinen.
	706819964: {"col": Color(0.92, 0.92, 0.89), "kind": PLASTER, "levels": 1, "korkeus": 4.0, "flat": true, "shop": true, "awn": -1, "frame": 0},
	580159365: {"col": Color(0.86, 0.86, 0.84), "kind": PLASTER, "levels": 3, "korkeus": 12.0, "flat": true, "shop": true, "awn": -1, "frame": 0,
},  # katos ja parvekkeet: _build_kauppakatu_funkis
	# Pohjolankadun lounaispuoli Koulukadulta Kauppakadulle, KartaView 2017 (alexletov, CC BY-SA; talot ennallaan
	# 1987 ja 2001 ilmakuvissa): Pohjolankatu 16 vaalea ruskeanbeige viisikerroksinen parvekkein ja edessä matala
	# lasiseinäinen liikesiipi; Pohjolankatu 14 harmaanbeige tiilitalo ja kulmassa ruskea tiilinen yksikerroksinen siipi
	# (Klubitalo Tönäri); Pohjolankatu 12 vaaleanharmaa rappaus, valkoiset puitteet.
	706819959: {"col": Color(0.8, 0.72, 0.58), "kind": PLASTER, "levels": 5, "flat": true, "shop": true, "awn": -1, "frame": 1},
	706819960: {"col": Color(0.55, 0.45, 0.36), "kind": BRICK, "levels": 1, "flat": true, "shop": true, "awn": -1, "frame": 2},
	643094603: {"col": Color(0.72, 0.68, 0.6), "kind": BRICK, "levels": 5, "flat": true, "shop": false, "awn": -1, "frame": 2},
	643094605: {"col": Color(0.45, 0.31, 0.24), "kind": BRICK, "levels": 1, "flat": true, "shop": true, "awn": -1, "frame": 1},
	37974577: {"col": Color(0.8, 0.8, 0.78), "kind": PLASTER, "levels": 5, "flat": true, "shop": false, "awn": -1, "frame": 0},
	# Satamakatu 2 (1910-l., sairaala-alue): Satamakatu_2_Kajaani_20210421.jpg (2021): punatiilinen 3-kerroksinen talo
	# (alin kerros graniittisokkelissa, tiilen kohdalla 2 riviä; käyttäjä, #124; sokkelin rivi sokkelin pinnassa)
	# korkealla vaaleanpunertavalla graniittisokkelilla, valkoiset puitteet, jyrkkä harmaa aumakatto, harjalla rivi piippuja.
	643051581: {"col": Color(0.8, 0.45, 0.34), "kind": BRICK, "levels": 3, "flat": false, "hip": true, "korkeus": 12.0, "sokkeli": 3.2,
		"sokkeli_ikkunat": true, "rise": 6.0, "shop": false, "awn": -1, "frame": 0, "sokkeli_col": Color(0.72, 0.64, 0.6), "harjapiiput": 5},
	# Satamakatu 2 C (1910-l.): Satamakatu_2_C_Kajaani_20210421.jpg (2021): valkoinen 2-kerroksinen, harmaa aumakatto.
	# Takalappeelta nouseva korkea punatiilipiippu (kuvassa harjaa n. 3 m ylempänä).
	643051579: {"col": Color(0.94, 0.93, 0.89), "kind": PLASTER, "levels": 2, "flat": false, "hip": true, "korkeus": 7.0, "rise": 4.0,
		"lape": 4.5, "shop": false, "awn": -1, "frame": 0, "savupiippu": {"paikka": Vector2(-928.0, -1098.0), "korkeus": 14.5, "leveys": 0.9},
		# Ilmakuvat 2001 ja 2021: pohjois–eteläsiiven keskellä poikkiharja, jonka jyrkkä pääty on itään Satamakadulle
		# (Commons-kuva Satamakadulta: pääty keskeltä oikealle). Risaliitti itäseinälle z = -1101 kohdalle (x seinän
		# keskeltä pohjoiseen).
		"kuisti": {"suunta": "E", "w": 8.0, "d": 0.6, "h": 7.0, "rise": 5.0, "x": 6.2, "ovi": false}},
	# Raatihuoneentorin koillislaidan matala liiketalo (Kauppakatu 21:n ja Linnankadun välissä): Raatihuoneentori_in_Kajaani.jpg
	# (2014): valkoinen 2-kerroksinen, loiva harmaa aumakatto, ruskeapuitteiset nauhaikkunat; markiisit ja terassi 2000-l.
	232773030: {"col": Color(0.93, 0.91, 0.87), "kind": PLASTER, "levels": 2, "flat": false, "hip": true, "shop": true, "awn": -1, "frame": 1},
	# Kauppakatu 25 (1970-l. toimistotalo): Raatihuoneentori_Kajaani.jpg (2017): vaaleat betoninauhat ja tummat ikkunavälit,
	# tasakatto; kyltit 2000-l.
	232772371: {"col": Color(0.88, 0.87, 0.83), "kind": CONCRETE, "levels": 5, "flat": true, "shop": false, "frame": 2},
	# Kauppakatu 23 (1970-l. liiketalo Raatihuoneentorin pohjoislaidalla): Raatihuoneentori_Kajaani.jpg (2017): vaaleankeltainen
	# tiili, näyteikkunat torin ja Linnankadun puolella tumman otsanauhan alla, sisäänvedetty 2. kerros ruskein puittein,
	# tasakatto; LINDEX-kyltit 2000-l.
	243279531: {"col": Color(0.8, 0.77, 0.66), "kind": BRICK, "levels": 2, "flat": true, "shop": true, "awn": -1, "frame": 1,
		"naytto": ["SW", "SE"], "liikekerros": Color(0.18, 0.13, 0.12)},
	# Välikatu 19 (vanha kerrostalo Linnankadun koillispuolella): Raatihuoneentori_Kajaani.jpg (2017, kaukana): 4 kerrosta,
	# vaalea beige rappaus, ikkunoiden välissä punaruskeat pystykentät, loiva punainen harjakatto.
	243278931: {"col": Color(0.9, 0.85, 0.79), "kind": PLASTER, "levels": 4, "flat": false, "shop": false, "awn": -1, "frame": 0,
		"roof": Color(0.62, 0.22, 0.18), "pystynauhat": Color(0.5, 0.31, 0.33)},
	# Kaupungintalo, Pohjolankatu 13 (1960–70-l.): KajaaniTownHall.jpg (2011): kolme kerrosta, vaalea betoniruudukko ja
	# kermanväriset kaidevyöhykkeet, punaiset puitteet, tummanruskeat tiilipäädyt ja porrastorni, tasakatto. 2021 kuvassa
	# (City_Hall_Pohjolankatu_13_Kajaani_20210623.jpg) kaidevyöhykkeet ovat punaruskeaa profiilipeltiä: korjaus 2011 jälkeen,
	# joten 90-luvulle 2011 asu. Jalkakäytävän viittä lipputankoa ei tehty ("liput" on kattoreunan tangoille).
	# Teatterin siipi on erikseen (-611).
	571430612: {"col": Color(0.84, 0.8, 0.68), "kind": CONCRETE, "levels": 3, "flat": true, "shop": false, "awn": -1, "frame": 3},
	# Kalevankadun liiketalot (1970-l.): Kalevankatu_Kajaani_20210623.jpg ja Tavarakirppis_Kalevankatu_1_Kajaani_20210623.jpg
	# (2021): Urho Kekkosen katu 2–4 kolmikerroksinen, tummanvihreät rintapaneelit ja ruskeat lamellit; Sammonkadun kulman
	# matalampi valkoinen; Lönnrotinkatu 3 tavaratalo, katutasossa lasinauha ja umpinainen pesubetoninen yläkerta.
	# Kerrokset (käyttäjä, #124): 2; tummanvihreät nauhat ovat rintapaneeleja ja ylin räystäsnauha.
	643092538: {"col": Color(0.22, 0.3, 0.28), "kind": CONCRETE, "levels": 2, "flat": true, "shop": true, "awn": -1, "frame": 1},
	643092539: {"col": Color(0.94, 0.94, 0.92), "kind": PLASTER, "levels": 2, "flat": true, "shop": true, "awn": -1},
	243285134: {"col": Color(0.78, 0.76, 0.72), "kind": CONCRETE, "levels": 2, "win_levels": 1, "flat": true, "shop": true, "awn": -1},
	# Hotelli Kajaani (1970-l.), Onnelantie 1: Hotel_Kajaani_in_the_suburb_of_Onnela_in_Kajaani.jpg (2014): kaksikerroksinen,
	# kermanvaalea rappaus ja tummanruskeat paneelit, ruskeat puitteet.
	# Ikkunaparien välissä tummat pystypaneelit pyöreine ikkunoineen ja ruskea tasakattoinen sisäänkäyntikatos.
	825128390: {"col": Color(0.88, 0.84, 0.74), "kind": PLASTER, "levels": 2, "shop": false, "awn": -1, "frame": 1,
		"pyoreat": Color(0.3, 0.25, 0.2), "katos": {"katu": "", "w": 8.0, "d": 4.0, "pylvaat": 2, "col": Color(0.5, 0.33, 0.24), "y": 2.6}},
	# Kajaanin keskuskoulu (1950), Väinämöisenkatu 28: Kajaanin_keskuskoulu.jpg (2020): kermanbeige 4-kerroksinen + sokkelin kellari-ikkunat (#124),
	# terrakotanpunaiset puitteet.
	344276331: {"col": Color(0.86, 0.78, 0.6), "kind": PLASTER, "levels": 4, "shop": false, "awn": -1, "frame": 1, "flat": false,
		"kellari_ikkuna": 0.5, "hip": true, "rise": 3.0, "roof": Color(0.5, 0.3, 0.24), "savupiippu": {"paikka": Vector2(-740.0, -684.0), "korkeus": 32.0}},
	# Teppanan koulu (1954), Eliaksentie: School_of_Teppana_in_Kajaani.jpg (2014): okrankeltainen roiskerappaus, kolme
	# kerrosta, valkoiset puitteet.
	826195063: {"col": Color(0.84, 0.66, 0.36), "kind": PLASTER, "levels": 3, "shop": false, "awn": -1, "frame": 0},
	# Kaukametsä, Koskikatu 4 (opisto 1985, konserttisali 1987): Kajaanin_kulttuurikeskus__15008667565_.jpg (2010) ja
	# A_view_to_Kaukamets__in_Kajaani.jpg (2014): salin korkea massa valkoinen ilman ikkunarivejä, opisto hiekanbeigeä
	# tiiltä (OSM-tyyppi apartments: ei arvottuja parvekkeita), maantasossa tumma harkko; tasakatot.
	1339100487: {"col": Color(0.9, 0.9, 0.9), "kind": PLASTER, "levels": 6, "win_levels": 0, "flat": true, "shop": false, "awn": -1},
	173780335: {"col": Color(0.88, 0.8, 0.68), "kind": BRICK, "flat": true, "shop": false, "awn": -1, "frame": 2},
	336866152: {"col": Color(0.3, 0.27, 0.26), "kind": CONCRETE, "flat": true, "win_levels": 1, "shop": false, "awn": -1},
}
## Julkisivun kyltit (OSM-tunniste -> lista): {"text", "bg", "fg", "style": "lauta" (oven tai näyteikkunoiden yllä),
## "pysty" (seinästä ulkoneva pystykyltti) tai "katto" (iso kyltti räystäällä), "katu": seinä, jonka edessä on tämä
## katu (muuten oven seinä), "x": siirto seinän suunnassa (m), "y": korkeus talon alareunasta (m), "maasta": true = "y"
## mitataan kyltin kohdan maanpinnasta (rinnetalo, jonka alareuna on katua alempana), "koko", "font", "spot" ja
## "spot_text": E-paikka (spots) kyltin alle 2 m seinästä ja ovi seinään (näyteikkuna poistuu oven kohdalta), "ovi_x":
## oven ja E-paikan siirto kyltistä seinän suunnassa (kyltti oven pielessä), "ovi_vari" ja "ovi_otsa" oven kehys ja nauha,
## "vapaa": true = siirtoa ei rajata 1,5 m:iin seinän päästä, tyylit "ovi" (pelkkä ovi, "leveys") ja "ikkuna"
## (näyteikkuna kohtaan x, "leveys") sekä "lasiruudukko" (yläkerran lasiseinä betoniruudukossa koko seinälle)}.
## "tyyppi" (docs/kyltit.md): "valo" valomainoskotelo, "irto" irtokirjaimet suoraan seinässä ("levy": true = pohjalevyn päällä),
## muuten kilpi, jonka pinta on "laji" (kyltit.gd PELTI, EMALI, PUU ...). "fontti" kyltit.gd FONTIT.
const FACADE_SIGNS := {
	# Kaupungintalo: punainen sisäänkäyntikatos, jonka otsassa valkoiset kirjaimet KAUPUNGINTALO (KajaaniTownHall.jpg 2011,
	# City_Hall_Pohjolankatu_13_Kajaani_20210623.jpg 2021).
	571430612: [{"text": "KAUPUNGINTALO", "tyyppi": "irto", "fontti": "funkis", "bg": Color(0.72, 0.12, 0.11), "fg": Color(0.97, 0.97, 0.95), "reuna": Color(0.72, 0.12, 0.11),
		"katu": "Pohjolankatu", "y": 3.3, "koko": 0.42, "font": 90, "katos": true}],
	37901713: [{"text": "SEURAHUONE", "tyyppi": "irto", "fontti": "antiikva", "levy": true, "bg": Color(0.55, 0.08, 0.1), "fg": Color(1.0, 0.92, 0.7), "katu": "Kauppakatu", "y": 3.72, "koko": 0.5, "font": 90}],
	# Valjus 1989 kuvan mukaan: sininen "hotelli VALJUS" räystäällä, pystykyltti APTEEKKI, otsalaudoissa punaiset
	# "Vaatehuone" ja "APTEEKKI", toisen kerroksen markiiseissa ROSIS CLUB.
	706391238: [
		{"text": "hotelli VALJUS", "tyyppi": "valo", "fontti": "funkis", "bg": Color(0.86, 0.87, 0.86), "fg": Color(0.12, 0.25, 0.62), "style": "katto", "katu": "Kauppakatu", "x": 7.0},
		{"text": "APTEEKKI", "tyyppi": "valo", "fontti": "funkis", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.8, 0.1, 0.1), "style": "pysty", "katu": "Kauppakatu", "x": 3.0},
		{"text": "Vaatehuone", "tyyppi": "irto", "fontti": "cooper", "levy": true, "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.8, 0.1, 0.1), "katu": "Kauppakatu", "x": -9.0, "y": 3.0, "koko": 0.6, "font": 130},
		{"text": "APTEEKKI", "tyyppi": "irto", "fontti": "funkis", "levy": true, "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.8, 0.1, 0.1), "katu": "Kauppakatu", "x": 5.0, "y": 3.0, "koko": 0.55, "font": 110},
		{"text": "ROSIS CLUB", "fg": Color(0.97, 0.97, 0.97), "style": "markiisi", "katu": "Kauppakatu", "x": -2.0, "leveys": 7.0},
	],
	233176822: [{"text": "WUOREN KIRJAKAUPPA", "tyyppi": "irto", "fontti": "antiikva", "levy": true, "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.08, 0.08, 0.1), "katu": "Kauppakatu", "y": 3.0, "koko": 0.6, "font": 120}],
	# Kauppakatu 26 (kuva Suutari 1989): INSTRUMENTARIUM-optiikan punaiset kirjaimet otsassa talon kaakkoispäässä.
	# Suutari-talon kyltit ovat sen naapurissa (-26).
	37901712: [
		{"text": "INSTRUMENTARIUM", "tyyppi": "valo", "fontti": "lihava", "bg": Color(0.95, 0.95, 0.93), "fg": Color(0.8, 0.12, 0.12), "katu": "Kauppakatu", "x": -12.0, "y": 3.4,
			"koko": 0.45, "font": 90},
	],
	# Anttila (kuvat 2008–2014): punaiset ANTTILA-kirjaimet torin puolella, A-logo katolla. Merkki 90-luvun asussa (Kesko 1996).
	232553552: [
		{"text": "ANTTILA", "tyyppi": "merkki", "merkki": "anttila", "katu": "Lönnrotinkatu", "y": 5.0, "koko": 0.95},
		{"text": "A", "tyyppi": "merkki", "merkki": "anttila_a", "style": "katto", "katu": "Lönnrotinkatu", "x": 12.0, "koko": 1.4},
	],
	# Pääkirjasto, jonka salissa toimi Kino Kalevala 1986–1998.
	121529266: [
		{"text": "KAJAANIN KAUPUNGINKIRJASTO", "tyyppi": "irto", "fontti": "funkis", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.15, 0.15, 0.18), "x": -4.6, "y": 2.05, "maasta": true, "koko": 0.4, "font": 74},  # tiiliseinään oven viereen (yllä oven lippa ja ikkunalaudat peittivät)
		{"text": "KINO KALEVALA", "tyyppi": "valo", "fontti": "funkis", "bg": Color(0.1, 0.1, 0.12), "fg": Color(0.98, 0.85, 0.3), "x": 6.5, "y": 2.52, "maasta": true, "koko": 0.4, "font": 74,
			"spot": "kino", "spot_text": "[E] Kino Kalevala: elokuvakerhon ilta (18–23)"},
	],
	# Kajaanin jäähalli (1989, Kuntokatu 13): kyltti oven yllä ja E-paikka (jäänhoitaja Hokin erätauolla, #109, jaahalli_game.gd).
	828196483: [{"text": "KAJAANIN JÄÄHALLI", "tyyppi": "irto", "fontti": "lihava", "levy": true, "bg": Color(0.12, 0.25, 0.6), "fg": Color(0.98, 0.98, 0.96), "y": 3.4, "maasta": true, "koko": 0.6,
		"font": 110, "spot": "jaahalli", "spot_text": "[E] Jäähalli: Hokin kotiottelu, Kauko etsii erätauolle apukuskia (18–22)"}],
	# Kansanpirtti on rinteessä: kyltti maanpinnasta (talon alareunasta mitattuna se jäi maan alle).
	670307938: [{"text": "KINO SISU", "tyyppi": "valo", "fontti": "funkis", "bg": Color(0.1, 0.1, 0.12), "fg": Color(0.98, 0.85, 0.3), "y": 2.72, "maasta": true, "koko": 0.6,
		"font": 120, "spot": "kino_sisu", "spot_text": "[E] Kino Sisu: iltanäytös (18–23)"}],
	# Leipomon kirjaimet markiisin yllä (Yle 2021 kuva: "PEKKA HEIKKINEN & KUMPP.").
	-7: [{"text": "PEKKA HEIKKINEN & KUMPP.", "tyyppi": "irto", "fontti": "antiikva", "bg": Color(0.84, 0.82, 0.77), "fg": Color(0.2, 0.15, 0.12), "katu": "Välikatu", "y": 3.75,
		"koko": 0.5, "font": 90}],
	# Domino kellarissa: kyltti kellarin oven yllä Kauppakadun puolella (oven paikka arvio).
	-30: [{"text": "DOMINO", "tyyppi": "valo", "fontti": "lihava", "bg": Color(0.08, 0.08, 0.1), "fg": Color(0.98, 0.85, 0.35), "katu": "Kauppakatu", "x": 6.0, "y": 3.4,  # ikkunarivin yläpuolella (V-94)
		"koko": 0.5, "font": 100}],
	# Kauppakatu 21:n yläkerran baari 1999 (Suomi24 2004–2009: Vanha Välskäri "nyk. Rosson yläpuolella, myöh Marilyn").
	# Kyltin asu ja paikka ovat arvauksia (kuvaa ei löytynyt): baarikerroksen (nauhaikkunat) ikkunoissa portaiden oven yllä.
	232773152: [
		{"text": "MARILYN", "tyyppi": "valo", "fontti": "neon", "bg": Color(0.1, 0.06, 0.1), "fg": Color(1.0, 0.45, 0.75), "katu": "Kauppakatu", "x": -6.0, "y": 6.5, "koko": 0.8, "font": 140},
		# Radio Kajaus (perustettu 1989, Yle 2016): siniset kirjaimet räystään alla kummallakin sivulla (Kauppakatu_Kajaani_20090116.jpg,
		# 2009; 90-luvun kyltti ei selvinnyt). Ovi studioon Kauppakadun puolella (paikka arvio; luoteisseinä on kiinni
		# naapuritalossa 232773030): E-paikka (aamun toivekonsertti, #109, kajaus_game.gd).
		{"text": "RADIO KAJAUS", "tyyppi": "irto", "fontti": "lihava", "bg": Color(0.93, 0.93, 0.9), "fg": Color(0.15, 0.3, 0.65), "reuna": Color(0.93, 0.93, 0.9), "katu": "Kauppakatu",
			"x": 4.0, "y": 15.4, "koko": 0.7, "font": 130},
		{"text": "RADIO KAJAUS", "tyyppi": "irto", "fontti": "lihava", "bg": Color(0.93, 0.93, 0.9), "fg": Color(0.15, 0.3, 0.65), "reuna": Color(0.93, 0.93, 0.9), "suunta": "NW",
			"y": 15.4, "koko": 0.7, "font": 130},
		{"text": "RADIO KAJAUS · STUDIO", "bg": Color(0.12, 0.3, 0.65), "fg": Color(1, 1, 1), "katu": "Kauppakatu", "x": 4.0, "y": 2.7, "koko": 0.25, "font": 60,
			"spot": "kajaus", "spot_text": "[E] Radio Kajaus: aamun toivekonsertti, juontaja puuttuu (7–11)"},
	],
	# Kaupungin laidan baarit Hoikankadun eteläpäässä (Lehtikankaan suunta): Kympin paikka (käyttäjän muisti: "kaupungin
	# laidalla", ei keskustassa; talo arvaus) ja Titty Twister (yrityshakemisto: Hoikankatu 35, Lehtikangas). Hoikankatu 35
	# on OSM way 825143728 Lehtikankaantien kulmassa (kartta laajennettiin etelään 2026-12; talo näkyy Kajaanin ilmakuvissa
	# 1974, 1987 ja 2001). Kylttien asu on arvaus.
	825143817: [{"text": "KYMPIN PAIKKA", "tyyppi": "valo", "fontti": "cooper", "bg": Color(0.96, 0.9, 0.55), "fg": Color(0.6, 0.08, 0.06), "katu": "Hoikankatu", "y": 2.6, "koko": 0.5, "font": 100}],
	825143728: [{"text": "TITTY TWISTER", "tyyppi": "valo", "fontti": "neon", "bg": Color(0.08, 0.02, 0.06), "fg": Color(1.0, 0.25, 0.45), "katu": "Hoikankatu", "y": 2.6, "koko": 0.55, "font": 110}],
	# K-kauppa Kauppakatu 10:ssä (iso myymälä jo 1987 ja 2001 ilmakuvissa, nyt K-Citymarket). Ketju ja kyltti 1999 ovat
	# arvauksia (pelissä K-market kuten Vaalassa), merkki on ketjun oma vuosilta 1993–2002 (Kyltit.kk_market).
	571430607: [{"text": "KK MARKET", "tyyppi": "kk", "bg": Kyltit.KK_KELTA, "fg": Kyltit.KK_PUNA, "katu": "Kauppakatu", "y": 5.2, "koko": 1.3}],
	# 90-luvun pohjat 2026: kyltit 1989 kuvien mukaan (paikat kuvista, x kaakosta luoteeseen kasvaa).
	# Suutari-talo (kuva Suutari 1989): VAPO-pystykyltti yläkerrassa kaakkoispäässä, Matto-Pekan kiekko ja grilli,
	# kioskin markiisi, Suutari-Eskon ikkuna ja SUUTARI-pystykyltti luoteispäässä.
	-26: [
		{"text": "SUUTARI", "tyyppi": "valo", "fontti": "lihava", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.08, 0.08, 0.1), "style": "pysty", "katu": "Kauppakatu", "x": 4.6, "y": 4.3},
		{"text": "VAPO", "tyyppi": "valo", "fontti": "lihava", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.1, 0.5, 0.25), "style": "pysty", "katu": "Kauppakatu", "x": -5.4, "y": 6.0},
		{"text": "SUUTARI-ESKO", "tyyppi": "irto", "fontti": "lihava", "levy": true, "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.08, 0.08, 0.1), "katu": "Kauppakatu", "x": 2.0, "y": 3.72, "koko": 0.5, "font": 80},
		{"text": "KIOSKI · GRILLI", "tyyppi": "valo", "fontti": "cooper", "bg": Color(0.78, 0.1, 0.1), "fg": Color(0.98, 0.98, 0.98), "katu": "Kauppakatu", "x": -3.2, "y": 3.72, "koko": 0.5, "font": 80},
		{"text": "MATTO\nPEKKA", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.08, 0.08, 0.1), "reuna": Color(0.8, 0.1, 0.1), "style": "kiekko",
			"katu": "Kauppakatu", "x": -2.4, "y": 4.9, "koko": 0.42, "font": 40},
	],
	-126: [{"text": "PEKKA\nPIETARIN TORI", "bg": Color(0.95, 0.95, 0.93), "fg": Color(0.08, 0.08, 0.1), "katu": "Kauppakatu", "y": 3.8, "koko": 0.3,
		"font": 48},
		{"text": "PEPSI", "bg": Color(0.95, 0.95, 0.95), "fg": Color(0.1, 0.2, 0.6), "reuna": Color(0.82, 0.1, 0.12), "style": "kiekko",
			"katu": "Kauppakatu", "x": 3.0, "y": 3.4, "koko": 0.38, "font": 46}],
	-241: [{"text": "TEXMAN", "tyyppi": "valo", "fontti": "lihava", "bg": Color(0.15, 0.3, 0.65), "fg": Color(0.97, 0.97, 0.97), "style": "pysty", "katu": "Kauppakatu", "x": 6.0, "y": 6.0}],
	# Yhdyspankki 1989: YHDYSPANKKI-pystykyltti päätyseinän kulmassa ja kirjaimet otsassa, kultainen SYP valkoisella
	# päätyseinällä City Bingon katon yllä (Lönnrotinkadun puoli).
	-201: [
		{"text": "YHDYSPANKKI", "tyyppi": "valo", "fontti": "funkis", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.1, 0.5, 0.25), "style": "pysty", "katu": "Kauppakatu", "x": -11.8, "y": 7.5},
		{"text": "YHDYSPANKKI", "tyyppi": "irto", "fontti": "funkis", "levy": true, "bg": Color(0.86, 0.84, 0.77), "reuna": Color(0.7, 0.69, 0.64), "fg": Color(0.07, 0.24, 0.17), "katu": "Kauppakatu", "x": -3.0, "y": 3.3, "koko": 0.5, "font": 90},  # tummanvihreät vaalealla otsalla (kuva 1989)
		{"text": "SYP", "tyyppi": "irto", "fontti": "antiikva", "bg": Color(0.93, 0.93, 0.89), "fg": Color(0.12, 0.33, 0.26), "kulta": Color(0.76, 0.6, 0.24), "merkki": "syp", "kisko": true, "katu": "Lönnrotinkatu", "x": 5.5, "y": 12.4, "koko": 0.9,
			"font": 170},
	],
	# City Bingo, Yhdyspankki_Kajaani_1989.jpg (Commons, katsottu 2026-12-19; kuvateksti "Viereisessä talossa Bingohalli").
	# Katutaso Yhdyspankin rajalta Lönnrotinkadulle päin: parturin ovi parturitolppien välissä aivan pankin vieressä,
	# näyteikkuna (PAPILLA), bingon lasiovi keltaisessa kehyksessä, oven oikealla puolella keltainen pystykyltti BINGO
	# sinisin kirjaimin ja oven yllä kelta-sininen nauha; sininen CITY BINGO -ulokekyltti oven yllä 2. kerroksen kohdalla.
	# Kuva rajautuu bingon oven vasempaan reunaan: siitä Lönnrotinkadun kulmaan ikkunat ovat arvio. Ikkunan yläpuolen
	# punatekstiset kyltit eivät ole luettavissa (PARTURI · KAMPAAMO on arvio tolpista). "vapaa": mitat seinän päähän asti.
	-202: [
		# Ovet ensin: ovi poistaa kohdaltaan tasajaon näyteikkunat, "ikkuna"-rivit lisäävät omansa vasta sen jälkeen.
		{"text": "", "style": "ovi", "katu": "Kauppakatu", "x": 5.2, "leveys": 0.95, "ovi_vari": Color(0.8, 0.8, 0.78), "vapaa": true},
		{"text": "CITY BINGO", "tyyppi": "valo", "fontti": "lihava", "bg": Color(0.2, 0.3, 0.7), "fg": Color(0.97, 0.97, 0.97), "style": "pysty", "katu": "Kauppakatu", "x": 0.35, "y": 4.3,
			"vapaa": true},
		{"text": "B\nI\nN\nG\nO", "bg": Color(0.95, 0.8, 0.15), "fg": Color(0.15, 0.2, 0.6), "reuna": Color(0.95, 0.8, 0.15), "katu": "Kauppakatu",
			"x": 1.98, "y": 1.2, "koko": 0.3, "font": 60, "vapaa": true, "ovi_x": -0.98, "ovi_vari": Color(0.95, 0.8, 0.15),
			"ovi_otsa": [Color(0.95, 0.8, 0.15), Color(0.2, 0.3, 0.7)], "spot": "bingo",
			"spot_text": "[E] City Bingo: bingoilta, kolme korttia 4 mk (17–22)"},
		{"text": "", "style": "ikkuna", "katu": "Kauppakatu", "x": 3.4, "leveys": 2.1, "vapaa": true},
		{"text": "PAPILLA", "bg": Color(0.9, 0.93, 0.92), "fg": Color(0.1, 0.45, 0.45), "irti": 0.1, "katu": "Kauppakatu", "x": 3.4, "y": 1.75, "koko": 0.17,
			"font": 44, "vapaa": true},
		{"text": "PARTURI · KAMPAAMO", "bg": Color(0.96, 0.96, 0.94), "fg": Color(0.75, 0.12, 0.1), "irti": 0.1, "katu": "Kauppakatu", "x": 3.4, "y": 3.0,
			"koko": 0.2, "font": 44, "vapaa": true},
		{"text": "", "style": "tolppa", "katu": "Kauppakatu", "x": 4.59, "y": 1.45, "vapaa": true},
		{"text": "", "style": "tolppa", "katu": "Kauppakatu", "x": 5.81, "y": 1.45, "vapaa": true},
		{"text": "", "style": "ikkuna", "katu": "Kauppakatu", "x": -1.25, "leveys": 2.2, "vapaa": true},
		# Yläkerta: ruskea lasi betoniruudukossa ja räystäslaatta (kuvassa kolme ruutua pankin puolelta; Lönnrotinkadun
		# sivu ei näy kuvassa, sama jako on arvio).
		{"text": "", "style": "lasiruudukko", "katu": "Kauppakatu", "bg": Color(0.36, 0.22, 0.14), "fg": Color(0.8, 0.79, 0.75)},
		{"text": "", "style": "lasiruudukko", "katu": "Lönnrotinkatu", "bg": Color(0.36, 0.22, 0.14), "fg": Color(0.8, 0.79, 0.75)},
	],
	# Commons-kuvat 2026. Lisäavaimet: "suunta" seinä ilmansuunnan mukaan (COMPASS), "ulos" siirto seinästä ulos (kuistin
	# friisi), "reuna" reunuksen väri (seinän värinen = kirjaimet suoraan rappauksessa); "katto"-kyltti käyttää "koko" ja "font".
	# Kainuun museo: tummat kohokirjaimet KAINUUN MUSEO kuistin friisissä (Kainuun_museo.jpg 2017, 2025 kuva).
	516817389: [{"text": "KAINUUN MUSEO", "tyyppi": "irto", "irti": 0.045, "fontti": "antiikva", "bg": Color(0.79, 0.72, 0.6), "fg": Color(0.24, 0.18, 0.13), "reuna": Color(0.79, 0.72, 0.6),
		"katu": "Pohjolankatu", "x": -1.5, "ulos": 1.32, "y": 4.15, "maasta": true, "koko": 0.3, "font": 66}],
	# Kajaanin taidemuseo (museona 1990-luvulta): ruskea laatta vaalein kirjaimin sisäänkäynnin pielessä
	# (Kajaani_art_museum_2020-07-16.jpg).
	230941730: [{"text": "KAJAANIN TAIDEMUSEO", "bg": Color(0.42, 0.3, 0.22), "fg": Color(0.95, 0.92, 0.84), "katu": "Linnankatu",
		"y": 3.0, "koko": 0.3, "font": 56, "spot": "taidemuseo", "spot_text": "[E] Kajaanin taidemuseo (11–18)"}],
	# Nurmikadun nuorisotila (#52): kaupungin bändikämppä noin kaksi vuosikymmentä (Yle 2012, Kainuun Sanomat 2006).
	# Talo ei selvinnyt: Nurmikatu 3 on arvaus (V-125). Kaupungin valkoinen kyltti sinisin kirjaimin, oven yllä.
	825143857: [{"text": "NUORISOTILA", "bg": Color(0.95, 0.95, 0.92), "fg": Color(0.1, 0.25, 0.55), "katu": "Nurmikatu",
		"y": 2.1, "koko": 0.22, "font": 52, "spot": "bandikamppa", "spot_text": "[E] Nurmikadun nuorisotila: bändikämppä (16–22)"}],
	# Lähetyskoti: KANSANLÄHETYS vaalealla laudalla kuistin friisissä (L_hetyskoti_Sammonkatu_5_Kajaani_20210623_02.jpg).
	532271490: [{"text": "KANSANLÄHETYS", "irti": 0.07, "laji": 2, "fontti": "funkis", "bg": Color(0.9, 0.86, 0.72), "fg": Color(0.3, 0.28, 0.25), "reuna": Color(0.92, 0.9, 0.84),
		"katu": "Sammonkatu", "ulos": 1.62, "y": 4.45, "maasta": true, "koko": 0.3, "font": 52}],
	# Kainuun Sanomat: valkoiset kirjaimet tummassa teräskehikossa katolla torin (kaakon) puolella koko julkisivun
	# levyisenä (Kainuun_Sanomat_20090116.jpg 2009, Old_office_of_newspaper_Kainuun_Sanomat_in_Kajaani.jpg 2014).
	230941731: [{"text": "KAINUUN SANOMAT", "bg": Color(0.18, 0.18, 0.19), "fg": Color(0.96, 0.96, 0.94), "reuna": Color(0.18, 0.18, 0.19),
		"style": "kirjaimet", "suunta": "SE", "font": 300},
		# Lämpömittaritaulu (punaiset numerot mustalla) ja sen yllä valkoinen KAINUUN SANOMAT -laatta 2. kerroksen tasolla
		# torin puoleisessa seinässä Kauppakadun kulman vieressä (2014).
		{"text": "+18°", "bg": Color(0.04, 0.04, 0.05), "fg": Color(1.0, 0.16, 0.1), "reuna": Color(0.2, 0.2, 0.22), "suunta": "SE",
			"x": 6.15, "y": 5.6, "koko": 0.45, "font": 110},
		{"text": "KAINUUN SANOMAT", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.1, 0.1, 0.12), "suunta": "SE", "x": 6.15, "y": 6.35,
			"koko": 0.26, "font": 50}],
	# Hotelli Kajaani: keltainen kyltti vihreällä reunuksella sisäänkäynnin katoksen etureunan päällä (Hotel_Kajaani_..._Kajaani.jpg
	# 2014). Katos on 4 m syvä ja sen yläpinta 2,9 m:ssä: seinässä kyltti jäi kadulta katsottuna katoksen taakse.
	825128390: [{"text": "Hotelli Kajaani", "tyyppi": "valo", "fontti": "cooper", "bg": Color(0.96, 0.78, 0.12), "fg": Color(0.08, 0.08, 0.06), "reuna": Color(0.15, 0.5, 0.2),
		"y": 3.4, "ulos": 3.75, "maasta": true, "koko": 0.7, "font": 120}],
}
const POI_SIGNS := {
	"Hotel Kajanus": ["HOTELLI KAJANUS", Color(0.1, 0.2, 0.4), Color(1.0, 1.0, 1.0)],
}
signal exited(where: String)
signal acted(kind: String)

var data := {}
var built := false  # rakennus aloitettu (taustarakennuksessa kesken, ks. valmis)
var valmis := false  # rakennus valmis ja Kajaani puussa
var tausta_valmis := false  # taustasäikeen osa valmis (junan ja bussin välianimaatio odottaa tätä), liitos viimeistele
var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var train: Node3D
var station_t := 0.0
var platform_board := Vector3.ZERO  # laiturilla junaan nousun kohta (paikallinen)
var laituri_pinta: Array = []  # laiturin 1 pinnan keskiviivan pisteet [[Vector3]] (testi)
var platform_dir := Vector3.FORWARD  # laiturilta radalle
var manta_jono: Array = []  # Mantan Grillin jonon jatko [paikka, yaw] (_grill_room)
var leino_root: Node3D  # Eino Leinon patsaan juuri (+Z = patsaan kasvot kadulle päin), _build_statues
const LUISKAT := [1.4, -6.0]  # m junaan nousun kohdasta laiturin suuntaan: aseman polun päässä ja pysäköintipihan puolella
var platform_seg: Array = []  # junaan nousun kohdan laiturilaatan keskiviivan päät [Vector3, Vector3] (paikallinen, y = pinta)
var arrive_pos := Vector3.ZERO
var arrive_yaw := 0.0
var spots := {}  # id -> [paikka, vihje, säde]
var bus_root: Node3D  # vanhan linja-autoaseman juuri (aseman paikallinen kehys, _build_bus_station)
var bus_traffic: Node3D  # pihan linja-autot (linja_autoliikenne.gd)
var water_level := 0.0

var _nx := 0
var _nz := 0
var _x0 := 0.0
var _z0 := 0.0
var _cell := 4.0
var _h := PackedFloat32Array()
var _wl := PackedFloat32Array()
var _codes := PackedByteArray()
var _paved := PackedByteArray()  # kadut ja polut rasterina (pinnat ja kartat): 0 maasto, 1 polku, 2 katu
var _road_grid := {}  # 25 m ruutu -> [[a, b, puolileveys, nimi], ...] (katujen janat)
var _bridges: Array = []  # [a: Vector3, b: Vector3, puolileveys] siltojen kannet (vesi ei estä niillä)
var _bld_polys: Array[PackedVector2Array] = []
var _bld_ids: Array[int] = []  # OSM-tunnisteet _bld_polys-järjestyksessä
var _bld_info := {}  # tunniste -> {pts, base, top, y0, storey, levels, win, gap, shop} (yksityiskohdat, _build_details)
var _walls: SurfaceTool
var _roofs: SurfaceTool
var _wall_faces := PackedVector3Array()
var _win_frames: Array[Transform3D] = []
var _skip_edges: Array = []  # BUILDING_LOOKS "umpiseina": seinien keskipisteet, joille ei tehdä tavallisia ikkunoita
var _shop_dirs: Array = []  # BUILDING_LOOKS "naytto": ilmansuunnat (COMPASS), joiden seinille näyteikkunat ilman katua (torin laita)
var _skip_win := PackedVector2Array()  # ikkunasarakkeet, joiden alin ikkuna jätetään pois (teatterin ovet)
var _win_glass: Array[Transform3D] = []
var _win_mull: Array[Transform3D] = []
## Talojen vaihtelu (#kajaani-testi K14): ikkunoiden puitteet, ovien värit ja parvekkeet tyyleittäin (FRAME_COLS,
## DOOR_COLS, BALCONY_COLS); _style ja _door_style asetetaan talo kerrallaan ennen _windows/_door_for-kutsuja.
var _frames_s: Array = [[], [], [], [], []]
var _mull_s: Array = [[], [], [], [], []]
var _doors_s: Array = [[], [], []]
var _balc_s: Array = [[], [], []]
var _style := 0
var _door_style := 0
var _shop_frames: Array[Transform3D] = []
var _shop_glass: Array[Transform3D] = []
var _lamps: Array[Transform3D] = []
var _lehti_kyltti := Vector2.INF  # lehdenjaon kyltti: kadunnimikyltti ei tule sen eteen
var _surf_mats := {}
var _strips := {}
var _people: Array = []  # [hahmo, reitti PackedVector2Array, matka, suunta, nopeus]
var _last_dry := Vector3.INF
var _enter_frame := -1
var _rng := RandomNumberGenerator.new()

const WOOD := 1.0
const BOARD := 0.75
const BRICK := 0.5
const PLASTER := 0.25
const CONCRETE := 0.0
const SEAM_ROOF := 1.0
const TILE_ROOF := 0.5
const FELT_ROOF := 0.0


func _init() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	# Liikuntapuiston poikki kulkeva pyörätie on myöhempi (1987 ilmakuvassa yhtenäinen kenttä, V-143).
	data.roads = (data.roads as Array).filter(func(r: Dictionary) -> bool: return int(r.id) != 706819973)
	_liita_kadut()
	_rantapolku_sillan_alta()
	var f := FileAccess.open(MAASTO, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "KAJ1":
		push_error("Kajaanin maasto puuttuu: aja tools/kartta/kajaani.py")
		return
	_nx = f.get_32()
	_nz = f.get_32()
	_x0 = f.get_float()
	_z0 = f.get_float()
	_cell = f.get_float()
	_h = f.get_buffer(_nx * _nz * 4).to_float32_array()
	_wl = f.get_buffer(_nx * _nz * 4).to_float32_array()
	_codes = f.get_buffer(_nx * _nz)
	_lue_sillat()
	_fix_dam_water()
	_tasaa_rannat()
	_dig_canal()
	_pave_downtown()


## Rantapolku (OSM 37898139) kulkee Linnansillan eteläpään alta. OSM:n viiva osuu kohtaan, jossa pelin maatuki ja tien
## penger ovat (LS_ABUT, 130,5 m pohjoispäästä): polku katkesi penkereeseen (V-742). Se siirretään maatuen ja viimeisen
## pilarin (115 m) väliin, 125 m pohjoispäästä. Sillan kehys: t = matka Ahontien sillan pohjoispäästä, s = itään.
const RANTAPOLKU := 37898139
const RANTAPOLKU_TS := [Vector2(131.5, 14.5), Vector2(126.0, 8.5), Vector2(124.8, 0.0), Vector2(126.0, -9.0), Vector2(131.5, -18.0)]


func _rantapolku_sillan_alta() -> void:
	var a := Vector2.INF
	var e := Vector2.INF
	for r: Dictionary in data.roads:
		if int(r.id) == 24691574:
			a = Vector2(r.pts[0][0], r.pts[0][1])
			e = Vector2(r.pts[-1][0], r.pts[-1][1])
	if a == Vector2.INF:
		return
	if a.y > e.y:
		var tmp := a
		a = e
		e = tmp
	var d := (e - a).normalized()
	var n := d.orthogonal()  # itään
	for r: Dictionary in data.roads:
		if int(r.id) != RANTAPOLKU:
			continue
		var uudet: Array = []
		var lisatty := false
		for p: Array in r.pts:
			var s := (Vector2(p[0], p[1]) - a).dot(n)
			if s > -20.0 and s < 12.0:
				if not lisatty:
					lisatty = true
					for ts: Vector2 in RANTAPOLKU_TS:
						var q := a + d * ts.x + n * ts.y
						uudet.append([snappedf(q.x, 0.1), snappedf(q.y, 0.1)])
				continue
			uudet.append(p)
		r.pts = uudet


## Rantakadut ja -polut kuivalle maalle (V-742). Maaston ruudukko on 4 m, joten kadun reunan viereinen ruutupiste on
## monin paikoin joen pohjassa: ajorata taittui jokeen, vesi peitti kaistan ja reunaan jäi V:n muotoisia kuoppia.
## Kadun ja polun alla ja RANTA_REUNA m sen reunasta ulospäin maa on vähintään kadun keskiviivan (liukuva keskiarvo) ja
## RANTA_VARA m vedenpinnan yläpuolella; nostettu jokiruutu on nurmea. Vain alle RANTA_M m päässä vedestä.
const RANTA_M := 8.0
const RANTA_VARA := 0.7
const RANTA_REUNA := 4.0


func _tasaa_rannat() -> void:
	var uusi := {}  # ruutupiste -> Vector2(etäisyys keskiviivasta, korkeus)
	var alue := Rect2(_x0, _z0, (_nx - 1) * _cell, (_nz - 1) * _cell).grow(-3.0 * _cell)
	for r: Dictionary in data.roads:
		if int(r.get("bridge", 0)) != 0:
			continue
		var ps := PackedVector2Array()
		for i in r.pts.size() - 1:
			var a := Vector2(r.pts[i][0], r.pts[i][1])
			var b := Vector2(r.pts[i + 1][0], r.pts[i + 1][1])
			var n := maxi(1, ceili(a.distance_to(b) / 2.0))
			for k in n + (1 if i == r.pts.size() - 2 else 0):
				var p := a.lerp(b, float(k) / n)
				if alue.has_point(p):
					ps.append(p)
		var vesi := PackedFloat32Array()
		var ranta := false
		for p in ps:
			var w := _vesi_lahella(p, RANTA_M)
			vesi.append(w)
			ranta = ranta or w > NO_WATER
		if not ranta:
			continue
		var ys := PackedFloat32Array()
		for k in ps.size():
			ys.append(maxf(h(ps[k].x, ps[k].y), vesi[k] + RANTA_VARA))
		var reach := float(r.w) / 2.0 + RANTA_REUNA
		for k in ps.size():
			if vesi[k] <= NO_WATER:
				continue
			var y := 0.0
			var m := 0
			for kk in range(maxi(0, k - 4), mini(ps.size(), k + 5)):
				y += ys[kk]
				m += 1
			y = maxf(y / m, vesi[k] + RANTA_VARA)
			for j in range(int((ps[k].y - reach - _z0) / _cell), int((ps[k].y + reach - _z0) / _cell) + 2):
				for i in range(int((ps[k].x - reach - _x0) / _cell), int((ps[k].x + reach - _x0) / _cell) + 2):
					var dq := ps[k].distance_to(Vector2(_x0 + i * _cell, _z0 + j * _cell))
					var q := j * _nx + i
					if dq <= reach and (not uusi.has(q) or dq < (uusi[q] as Vector2).x):
						uusi[q] = Vector2(dq, y)
	var nosto := 0
	for q: int in uusi:
		var y: float = (uusi[q] as Vector2).y
		if _h[q] < y - 0.1:
			_h[q] = y - 0.05
			nosto += 1
			if _codes[q] == WATER:
				_codes[q] = GRASS
	if B.diag():
		print("KAJAANI rantakatujen maapisteitä nostettu %d" % nosto)


## Lähimmän jokiruudun vedenpinta enintään etaisyys m päässä, muuten NO_WATER.
func _vesi_lahella(p: Vector2, etaisyys: float) -> float:
	var ci := int(roundf((p.x - _x0) / _cell))
	var cj := int(roundf((p.y - _z0) / _cell))
	var n := ceili(etaisyys / _cell)
	var best := etaisyys
	var y := NO_WATER
	for j in range(maxi(0, cj - n), mini(_nz, cj + n + 1)):
		for i in range(maxi(0, ci - n), mini(_nx, ci + n + 1)):
			var q := j * _nx + i
			if _codes[q] != WATER:
				continue
			var d := p.distance_to(Vector2(_x0 + i * _cell, _z0 + j * _cell))
			if d <= best:
				best = d
				y = _wl[q]
	return y


## Irralliset ajotien päät kadulle: OSM:ssä osa pihateistä (ja muutama katu) päättyy muutaman metrin päähän kadusta
## ilman liitosta, ja pelissä tie loppui pyöreään päähän nurmelle (V-252). Ajotien pää, joka ei kosketa toista ajotietä,
## jatketaan lähimmän ajotien keskiviivalle, kun se on alle KATU_LIITOS m, pää osoittaa sitä kohti (60°), kumpikaan ei
## ole silta eikä jatke kulje rakennuksen läpi. Kevyen liikenteen väylät eivät liity eivätkä ole kohteita.
const KATU_LIITOS := 12.0


func _liita_kadut() -> void:
	var ajo: Array = (data.roads as Array).filter(func(r: Dictionary) -> bool:
		return int(r.get("foot", 0)) == 0 and (r.pts as Array).size() >= 2)
	var ruudut := {}  # 25 m ruutu -> [[a, b, puolileveys, tie], ...]
	for r: Dictionary in ajo:
		for i in r.pts.size() - 1:
			var a := Vector2(r.pts[i][0], r.pts[i][1])
			var b := Vector2(r.pts[i + 1][0], r.pts[i + 1][1])
			var lo := a.min(b)
			var hi := a.max(b)
			for cx in range(floori(lo.x / 25.0) - 1, floori(hi.x / 25.0) + 2):
				for cz in range(floori(lo.y / 25.0) - 1, floori(hi.y / 25.0) + 2):
					var c := Vector2i(cx, cz)
					if not ruudut.has(c):
						ruudut[c] = []
					ruudut[c].append([a, b, float(r.w) / 2.0, r])
	var talot: Array = []
	for bd in data.buildings:
		var poly := PackedVector2Array()
		for q in bd.pts:
			poly.append(Vector2(q[0], q[1]))
		if poly.size() >= 3:
			var bb := Rect2(poly[0], Vector2.ZERO)
			for q in poly:
				bb = bb.expand(q)
			talot.append([bb, poly])
	var n := 0
	for r: Dictionary in ajo:
		if int(r.get("bridge", 0)) != 0:
			continue
		for loppu in [false, true]:
			var e := Vector2(r.pts[-1][0], r.pts[-1][1]) if loppu else Vector2(r.pts[0][0], r.pts[0][1])
			var e2 := Vector2(r.pts[-2][0], r.pts[-2][1]) if loppu else Vector2(r.pts[1][0], r.pts[1][1])
			var best := Vector2.INF
			var kosketus := false
			var silta := false
			for s: Array in ruudut.get(Vector2i(floori(e.x / 25.0), floori(e.y / 25.0)), []):
				if s[3] == r:
					continue
				var q := Geometry2D.get_closest_point_to_segment(e, s[0], s[1])
				var dq := q.distance_to(e)
				kosketus = kosketus or dq <= float(s[2]) + 0.3
				if dq <= KATU_LIITOS and (best == Vector2.INF or dq < best.distance_to(e)):
					best = q
					silta = int(s[3].get("bridge", 0)) != 0
			if kosketus or best == Vector2.INF or silta or absf(rad_to_deg((e - e2).angle_to(best - e))) > 60.0:
				continue
			var lapi := false
			var lohko := Rect2(e, Vector2.ZERO).expand(best).grow(2.0)
			for t in talot:
				if (t[0] as Rect2).intersects(lohko):
					for k2 in 9:
						if Geometry2D.is_point_in_polygon(e.lerp(best, (k2 + 1) / 10.0), t[1]):
							lapi = true
							break
				if lapi:
					break
			if lapi:
				continue
			var pt := [snappedf(best.x, 0.1), snappedf(best.y, 0.1)]
			if loppu:
				r.pts.append(pt)
			else:
				r.pts.insert(0, pt)
			n += 1
			if B.diag():
				print("KAJAANI liitos %s %s %s -> %s (%.1f m)" % [r.type, r.name, e, best, e.distance_to(best)])
	if B.diag():
		print("KAJAANI katujen päitä liitetty %d" % n)


# --- Kyselyt (paikallinen kehys) ------------------------------------------------------------------------------

func h(x: float, z: float) -> float:
	var fx := clampf((x - _x0) / _cell, 0.0, _nx - 1.001)
	var fz := clampf((z - _z0) / _cell, 0.0, _nz - 1.001)
	var i := mini(int(fx), _nx - 2)
	var j := mini(int(fz), _nz - 2)
	var u := fx - i
	var v := fz - j
	var q := j * _nx + i
	if u + v <= 1.0:
		return _h[q] + (_h[q + 1] - _h[q]) * u + (_h[q + _nx] - _h[q]) * v
	return _h[q + _nx + 1] + (_h[q + _nx] - _h[q + _nx + 1]) * (1.0 - u) + (_h[q + 1] - _h[q + _nx + 1]) * (1.0 - v)


func _q(x: float, z: float) -> int:
	var i := clampi(int(roundf((x - _x0) / _cell)), 0, _nx - 1)
	var j := clampi(int(roundf((z - _z0) / _cell)), 0, _nz - 1)
	return j * _nx + i


func code_at(x: float, z: float) -> int:
	return _codes[_q(x, z)]


## Vedenpinta kohdassa (NO_WATER, jos ei vettä lähellä).
func water_y(x: float, z: float) -> float:
	var v := _wl[_q(x, z)]
	return v if v > NO_WATER else NO_WATER


func is_water(x: float, z: float) -> bool:
	return code_at(x, z) == WATER


func on_bridge(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for br: Array in _bridges:
		var a: Vector3 = br[0]
		var b: Vector3 = br[1]
		var c := Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z))
		if c.distance_to(q) < float(br[2]) + 0.6:
			return true
	return false


## on_foot.gd: askelten ääni ja pinnan nopeus (globaali paikka).
func surface_at(gp: Vector3) -> String:
	var p := to_local(gp)
	if on_bridge(p):
		return "asphalt"
	var pv := _paved_at(p.x, p.z)
	if pv > 0:
		return "asphalt"
	var lp := _lp_surface(Vector2(p.x, p.z))
	if lp != "":
		return lp
	match code_at(p.x, p.z):
		FOREST:
			return "forest"
		GRASS, YARD:
			return "grass"
		WATER:
			return "water"
		RAIL, GRAVEL:
			return "gravel"
	return "asphalt"


func speed_factor(gp: Vector3, _who := "") -> float:
	return 0.85 if surface_at(gp) == "forest" else 1.0


func _paved_at(x: float, z: float) -> int:
	if _paved.is_empty():
		return 0
	var i := int((x - _x0) / 2.0)
	var j := int((z - _z0) / 2.0)
	var w := (_nx - 1) * 2
	if i < 0 or j < 0 or i >= w or j >= (_nz - 1) * 2:
		return 0
	return _paved[j * w + i]


func play_rect() -> Rect2:
	return Rect2(_x0 + PLAY_MARGIN, _z0 + PLAY_MARGIN, (_nx - 1) * _cell - 2.0 * PLAY_MARGIN, (_nz - 1) * _cell - 2.0 * PLAY_MARGIN)


func grid_rect() -> Rect2:
	return Rect2(_x0, _z0, (_nx - 1) * _cell, (_nz - 1) * _cell)


## Lähin katu [piste, nimi, etäisyys] (25 m ruudukko, hakee viereisistä ruuduista: 25–50 m säteellä).
func nearest_street(p: Vector2, cars_only := true) -> Array:
	var best := [p, "", INF]
	var c := Vector2i(floori(p.x / 25.0), floori(p.y / 25.0))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for s: Array in _road_grid.get(c + Vector2i(di, dj), []):
				if cars_only and not s[4]:
					continue
				var q := Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
				var d := q.distance_to(p)
				if d < best[2]:
					best = [q, s[3], d]
	return best


func street_name(gp: Vector3) -> String:
	var p := to_local(gp)
	var ns := nearest_street(Vector2(p.x, p.z), false)
	return ns[1] if float(ns[2]) < 14.0 else ""


# --- Rakennus --------------------------------------------------------------------------------------------------

func _rakennusvaiheet() -> Array:
	return [["maasto", _build_terrain], ["vesi", _build_water], ["kadut", _build_streets],
		["rata", _build_rail], ["talot", _build_buildings], ["maamerkit", _build_landmarks],
		["puut", _build_trees], ["kalusteet", _build_furniture], ["ihmiset", _build_people], ["liikenne", _build_traffic]]


func ensure_built() -> void:
	if built:
		if not valmis:
			if not tausta_valmis and not is_inside_tree():
				tausta_valmis = Taustarakennus.loppuun(self)  # taustarakennus kesken: loput vaiheet heti (V-630)
			if tausta_valmis:
				viimeistele()  # taustarakennus valmis mutta liittämättä: liitetään nyt
			else:
				push_warning("Kajaani: ensure_built kesken taustarakennuksen (odota tausta_valmis)")
		return
	built = true
	var t0 := Time.get_ticks_msec()
	var times: Array[String] = []
	_rng.seed = 1904
	for step: Array in _rakennusvaiheet():
		var ts := Time.get_ticks_msec()
		(step[1] as Callable).call()
		times.append("%s %d" % [step[0], Time.get_ticks_msec() - ts])
	_rakennus_loppuun()
	if B.diag():
		print("KAJAANI vaiheet (ms): ", ", ".join(times))
		print("KAJAANI rakennettu %d ms, taloja %d, ikkunoita %d" % [Time.get_ticks_msec() - t0, _bld_polys.size(), _win_frames.size()])


## Rakennus taustasäikeessä (taustarakennus.gd) junan tai bussin välianimaation aikana: animaatio ei tökki, ja se odottaa
## lopussa tausta_valmis-lippua ("Ladataan…"). Liitos, liikenne (to_global, global_position), kävelijä ja mopo
## viimeistele-kutsussa.
func rakenna_taustalla() -> void:
	if built:
		return
	if get_parent() == null:
		ensure_built()
		return
	if not Taustarakennus.kaytossa():  # selain: paloina pääsäikeessä, välianimaatio pyörii palojen välissä (V-800)
		await rakenna_vaiheittain(func(_teksti: String, _osuus: float) -> void: await get_tree().process_frame, HENKI_MATKA_MS)
		return
	built = true
	var t0 := Time.get_ticks_msec()
	_rng.seed = 1904
	var vaiheet := _rakennusvaiheet().filter(func(st: Array) -> bool: return st[1] != _build_traffic)
	if not await Taustarakennus.aja(self, vaiheet):
		return  # peli suljettiin kesken
	tausta_valmis = true
	if B.diag():
		print("KAJAANI rakennettu taustalla %d ms, taloja %d" % [Time.get_ticks_msec() - t0, _bld_polys.size()])


const HENKI_MATKA_MS := 30  # välianimaation aikana: ruutu piirtyy usein
const HENKI_LATAUS_MS := 200  # latausruudussa riittää, että sivu vastaa
var _henki_ms := 0  # 0 = rakennus kerralla tai taustasäikeessä: _henki ei pysähdy
var _henki_alku := 0  # nykyisen palan alku (ms)
var _henki_nyt := 0  # edellinen _henki-kutsu (ms)


## Rakennusvaiheen hengähdyspaikka (await _henki("nimi")): vaiheittaisessa rakennuksessa odottaa ruudun, kun pala on kestänyt
## _henki_ms. Muuten palaa heti, joten samat vaiheet toimivat myös kerralla ja säikeessä. nimi: mittausta varten.
func _henki(nimi := "") -> void:
	if _henki_ms <= 0:
		return
	var nyt := Time.get_ticks_msec()
	if B.diag() and nyt - _henki_nyt > 120:
		print("KAJAANI pitkä pala %d ms: %s" % [nyt - _henki_nyt, nimi])
	_henki_nyt = nyt
	if nyt - _henki_alku < _henki_ms or nimi.ends_with(" loppu"):
		return
	await get_tree().process_frame
	_henki_alku = Time.get_ticks_msec()
	_henki_nyt = _henki_alku


## Sama rakennus pääsäikeessä vaihe kerrallaan (korutiini): step_cb(teksti, osuus) odottaa ruudunpäivityksen ennen
## jokaista vaihetta. Tallennuksen jatko käynnistyksessä (main.gd _jatko_kajaani_valmiiksi): ennakkovalikko vastaa
## vaiheiden välissä, eikä taustasäiettä käytetä (V-267). Kajaani on puussa piilossa ja pysähdyksissä (_ensure_kajaani).
## Pitkä vaihe pätkitään henki_ms:n paloiksi (_henki), joiden välissä piirretään ruutu.
func rakenna_vaiheittain(step_cb: Callable, henki_ms := HENKI_LATAUS_MS) -> void:
	if built:
		ensure_built()
		return
	built = true
	var t0 := Time.get_ticks_msec()
	var times: Array[String] = []
	_rng.seed = 1904
	var vaiheet := _rakennusvaiheet()
	for i in vaiheet.size():
		await step_cb.call("Rakennetaan Kajaania: %s" % vaiheet[i][0], float(i) / vaiheet.size())
		var ts := Time.get_ticks_msec()
		_henki_ms = henki_ms
		_henki_alku = ts
		_henki_nyt = ts
		await (vaiheet[i][1] as Callable).call()
		_henki(str(vaiheet[i][0]) + " loppu")
		_henki_ms = 0
		times.append("%s %d" % [vaiheet[i][0], Time.get_ticks_msec() - ts])
	_rakennus_loppuun()
	if B.diag():
		print("KAJAANI vaiheet (ms): ", ", ".join(times))
		print("KAJAANI rakennettu vaiheittain %d ms, taloja %d" % [Time.get_ticks_msec() - t0, _bld_polys.size()])


## Taustarakennuksen loppu pääsäikeessä: Kajaani takaisin puuhun, liikenne (to_global), kävelijä ja mopo. Jumittaa
## ruutua noin 2 s, joten main.gd kutsuu tätä (ensure_built) välianimaation done-kutsussa mustassa ruudussa.
func viimeistele() -> void:
	if valmis or not tausta_valmis:
		return
	Taustarakennus.liita(self, [_build_traffic, _rakennus_loppuun])


func _rakennus_loppuun() -> void:
	walker = OnFoot.new()
	walker.world = self
	walker.controls_enabled = false
	walker.visible = false
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(walker)
	_build_mopo()
	valmis = true


func _ground_mat(a: Color, b: Color, scale := 0.04, fine := 0.8, bump := 0.7, rough := 0.95) -> Material:
	return B.shader_mat("res://shaders/ground.gdshader", {
		"color_a": a, "color_b": b, "scale": scale, "fine_scale": fine, "bump": bump, "roughness_v": rough, "stripes": 0.0,
	})


func _surf_mat(kind: String) -> Material:
	if not _surf_mats.has(kind):
		_surf_mats[kind] = {
			"asphalt": func() -> Material: return _ground_mat(Color(0.19, 0.19, 0.2), Color(0.29, 0.29, 0.3), 0.05, 2.5, 0.25, 0.8),
			"kerb": func() -> Material: return _ground_mat(Color(0.52, 0.52, 0.5), Color(0.62, 0.62, 0.6), 0.1, 2.0, 0.3, 0.9),
			"walk": func() -> Material: return _ground_mat(Color(0.42, 0.41, 0.4), Color(0.55, 0.53, 0.5), 0.12, 2.2, 0.35, 0.9),
			"gravel": func() -> Material: return _ground_mat(Color(0.53, 0.47, 0.37), Color(0.64, 0.57, 0.45), 0.08, 1.1),
			"paving": func() -> Material: return _ground_mat(Color(0.5, 0.44, 0.38), Color(0.62, 0.55, 0.47), 0.2, 3.0, 0.5, 0.9),
			"dash": func() -> Material: return B.mat(Color(0.9, 0.9, 0.84)),
			"ballast": func() -> Material: return _ground_mat(Color(0.36, 0.34, 0.31), Color(0.48, 0.45, 0.41), 0.1, 2.5, 0.8, 1.0),
			"platform": func() -> Material: return _ground_mat(Color(0.5, 0.5, 0.48), Color(0.6, 0.6, 0.58), 0.1, 2.0, 0.3, 0.9),
			"nurmi": func() -> Material: return _ground_mat(Color(0.25, 0.42, 0.15), Color(0.34, 0.51, 0.2), 0.03, 1.5, 0.4),
			"rata": func() -> Material: return _ground_mat(Color(0.6, 0.46, 0.35), Color(0.7, 0.56, 0.43), 0.1, 2.5, 0.4),
		}[kind].call()
	return _surf_mats[kind]


var _strip_cached := false  # kadut välimuistista: nauhoja ei lasketa


func _strip(kind: String) -> SurfaceTool:
	if not _strips.has(kind):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		_strips[kind] = st
	return _strips[kind]


func _commit_strips() -> Dictionary:
	var meshes := {}
	for kind: String in _strips:
		var st: SurfaceTool = _strips[kind]
		meshes[kind] = st.commit()
	_strips.clear()
	_add_strips(meshes)
	return meshes


func _add_strips(meshes: Dictionary) -> void:
	for kind: String in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[kind]
		mi.material_override = _surf_mat(kind)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


const TCHUNK := 32
const TLOD := 360.0
const HARVA_ALAS := 1.0  # m: enempää harvaa maastoa ei lasketa (jyrkissä rannoissa talot jäisivät kaukaa katsottuna ilmaan)
const CACHE_VERSION := 3  # 2: Tervakanavan ruudut pois verkosta (V-244), 3: harva maasto tarkan alla (V-144)


func _build_terrain() -> void:
	# Maankäytön värit kuten vaala.gd: [väri a, väri b, sorapintaisuus].
	var pal := {
		FOREST: [Color(0.27, 0.32, 0.17), Color(0.46, 0.45, 0.3), 0.0],
		GRASS: [Color(0.33, 0.47, 0.2), Color(0.45, 0.56, 0.26), 0.1],
		YARD: [Color(0.36, 0.44, 0.22), Color(0.5, 0.5, 0.36), 0.35],
		PAVED: [Color(0.42, 0.41, 0.39), Color(0.52, 0.51, 0.48), 1.0],
		WATER: [Color(0.3, 0.3, 0.22), Color(0.42, 0.4, 0.3), 0.3],
		RAIL: [Color(0.36, 0.34, 0.3), Color(0.5, 0.47, 0.42), 1.0],
		GRAVEL: [Color(0.55, 0.47, 0.36), Color(0.64, 0.56, 0.44), 1.0],
	}
	var lin := {}
	for c in pal:
		lin[c] = [(pal[c][0] as Color).srgb_to_linear(), (pal[c][1] as Color).srgb_to_linear(), pal[c][2]]
	var key := "k%d/%d/%d/%d/%d" % [CACHE_VERSION, _nx, _nz, hash(_h), hash(_codes)]
	var tc := MeshBundle.load_dict("kajaani_maasto", key)
	var chunks: Array = tc.get("chunks", [])
	if chunks.is_empty():
		chunks = await _terrain_chunks(lin)
		MeshBundle.save_dict("kajaani_maasto", key, {"chunks": chunks})
	var mat := B.shader_mat("res://shaders/ground_blend.gdshader")
	var half := TCHUNK * _cell * 0.71
	for k in chunks.size():
		await _henki("maastolohkot")
		var ch: Array = chunks[k]
		var mi := MeshInstance3D.new()
		mi.mesh = ch[0]
		mi.material_override = mat
		# Lohkon tarkka ja harva taso vaihtuvat samalla etäisyydellä: Godot mittaa sen laatikon keskipisteeseen, joten molemmilla on
		# sama laatikko. Ennen tasot piirtyivät päällekkäin 180 m:n matkalla (V-144).
		var pari: Array = chunks[k + 1 - 2 * int(ch[1])]
		mi.custom_aabb = (ch[0] as ArrayMesh).get_aabb().merge((pari[0] as ArrayMesh).get_aabb())
		if ch[1] == 0:
			mi.visibility_range_end = TLOD
		else:
			mi.visibility_range_begin = TLOD
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var patch := MeshInstance3D.new()
	patch.name = "Maasto kanavan kohdalla"
	patch.mesh = _canal_patch(lin)
	patch.material_override = mat
	patch.visibility_range_end = TLOD + half
	add_child(patch)
	var body := StaticBody3D.new()
	body.collision_layer = Terrain.COLLISION_LAYER
	body.collision_mask = 0
	var hm := HeightMapShape3D.new()
	hm.map_width = _nx
	hm.map_depth = _nz
	hm.map_data = _h
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3(_cell, 1.0, _cell)
	body.position = Vector3(_x0 + (_nx - 1) * _cell * 0.5, 0.0, _z0 + (_nz - 1) * _cell * 0.5)
	body.add_child(cs)
	add_child(body)
	# Kaukomaisema ruudukon ulkopuolelle: metsänvärinen laaja kenttä hieman alempana (ei näkyvää reunaa). Taso on
	# ruudukon matalimman maan alla: aiemmin 126 m peitti Ämmäkosken alajuoksun (vesi 122,9 m) ja matalat rannat (#49).
	var far := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	far.mesh = pm
	var low := 126.0
	for v in _h:
		low = minf(low, v)
	far.position = Vector3(_x0 + (_nx - 1) * _cell * 0.5, low - 0.3, _z0 + (_nz - 1) * _cell * 0.5)
	far.material_override = _ground_mat(Color(0.2, 0.27, 0.15), Color(0.3, 0.34, 0.2), 0.01)
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)
	_kaukotaso = far


func _terrain_chunks(lin: Dictionary) -> Array:
	var n := _nx * _nz
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var cust := PackedFloat32Array()
	verts.resize(n)
	norms.resize(n)
	cols.resize(n)
	cust.resize(n * 4)
	for q in n:
		if q % 1000 == 0:
			await _henki("maaston pisteet")
		var tv := _terrain_vertex(q, lin)
		verts[q] = tv[0]
		norms[q] = tv[1]
		cols[q] = tv[2]
		var cu: Array = tv[3]
		for m in 4:
			cust[q * 4 + m] = cu[m]
	var harva := _harva_maasto(verts, 4)
	var out: Array = []
	for cj in range(0, _nz - 1, TCHUNK):
		for ci in range(0, _nx - 1, TCHUNK):
			await _henki("maaston lohkot")
			for li in 2:
				out.append([_terrain_chunk(ci, cj, mini(ci + TCHUNK, _nx - 1), mini(cj + TCHUNK, _nz - 1), 1 + li * 3,
					harva if li == 1 else verts, norms, cols, cust), li])
	return out


## Harvan tason (joka st:s piste) pisteet niin alas, ettei harva pinta nouse tarkan yli: harva kolmio oikaisee kuoppien yli, ja
## maasto tuli laikkuina nurmen ja katujen läpi (V-144). Ylitys lasketaan ruuduittain tarkan ruudukon pisteissä (harvan kolmion lävistäjä kulkee niiden kautta), ja ruudun kulmat
## laskevat suurimman ylityksen verran.
func _harva_maasto(verts: PackedVector3Array, st: int) -> PackedVector3Array:
	var alas := PackedFloat32Array()
	alas.resize(verts.size())
	alas.fill(0.02)
	for j in range(0, _nz - 1, st):
		var j1 := mini(j + st, _nz - 1)
		for i in range(0, _nx - 1, st):
			var i1 := mini(i + st, _nx - 1)
			var h00 := _h[j * _nx + i]
			var h10 := _h[j * _nx + i1]
			var h01 := _h[j1 * _nx + i]
			var h11 := _h[j1 * _nx + i1]
			var yli := 0.0
			for b in range(j, j1 + 1):
				var fv := float(b - j) / (j1 - j)
				for a in range(i, i1 + 1):
					var fu := float(a - i) / (i1 - i)
					var y := h00 + (h10 - h00) * fu + (h01 - h00) * fv if fu + fv <= 1.0 else h11 + (h01 - h11) * (1.0 - fu) + (h10 - h11) * (1.0 - fv)
					yli = maxf(yli, y - _h[b * _nx + a])
			yli = minf(yli + 0.02, HARVA_ALAS)
			for q: int in [j * _nx + i, j * _nx + i1, j1 * _nx + i, j1 * _nx + i1]:
				alas[q] = maxf(alas[q], yli)
	var out := verts.duplicate()
	for q in out.size():
		out[q].y -= alas[q]
	return out


## Maastoverkon piste q: [paikka, normaali, väri, custom (b-väri ja sorapintaisuus)].
func _terrain_vertex(q: int, lin: Dictionary) -> Array:
	var i := q % _nx
	var j := q / _nx
	var hl := _h[q - 1] if i > 0 else _h[q]
	var hr := _h[q + 1] if i < _nx - 1 else _h[q]
	var hu := _h[q - _nx] if j > 0 else _h[q]
	var hd := _h[q + _nx] if j < _nz - 1 else _h[q]
	var e: Array = lin.get(_codes[q], lin[YARD])
	var b: Color = e[1]
	return [Vector3(_x0 + i * _cell, _h[q], _z0 + j * _cell), Vector3(hl - hr, 2.0 * _cell, hu - hd).normalized(), e[0],
		[b.r, b.g, b.b, float(e[2])]]


func _terrain_chunk(i0: int, j0: int, i1: int, j1: int, st: int, verts: PackedVector3Array, norms: PackedVector3Array,
		cols: PackedColorArray, cust: PackedFloat32Array) -> ArrayMesh:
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
			v.append(verts[q])
			n.append(norms[q])
			c.append(cols[q])
			u.append_array([cust[q * 4], cust[q * 4 + 1], cust[q * 4 + 2], cust[q * 4 + 3]])
	var ids := PackedInt32Array()
	for b in jj.size() - 1:
		for a in w - 1:
			if st == 1 and _canal_cells.has(int(jj[b]) * _nx + int(ii[a])):
				continue  # Tervakanavan kaivanto: paikkaverkko (_canal_patch)
			var q := b * w + a
			ids.append_array([q, q + 1, q + w, q + 1, q + w + 1, q + w])
	if st > 1:
		# Helma reunoille: harvan tason saumat eivät näy.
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
			v.append(v[q] - Vector3(0, 4.0, 0))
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


## Joki ja lampi: pinta jatkuvana verkkona vedenpinnan pisteistä (koskissa ja padoilla pinta laskee kuten mallissa).
func _build_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var lo := INF
	for j in _nz - 1:
		for i in _nx - 1:
			var q := j * _nx + i
			var qs := [q, q + 1, q + _nx, q + _nx + 1]
			var wet := false
			for k: int in qs:
				if _codes[k] == WATER:
					wet = true
			if not wet:
				continue
			var ys := []
			var ref := NO_WATER
			for k: int in qs:
				if _wl[k] > NO_WATER:
					ref = maxf(ref, _wl[k])
			for k: int in qs:
				ys.append(_wl[k] if _wl[k] > NO_WATER else ref)
			# Padon kohdalla ruutu ylittää vedenpinnan portaan: koko ruutu alatasoon (yläaltaan reuna on padon
			# yläjuoksun puolella omana kaistanaan, _build_dams), ettei vino pinta pistä patoseinän läpi.
			var ymin: float = ys.min()
			if float(ys.max()) - ymin > 2.5:
				ys = [ymin, ymin, ymin, ymin]
			lo = minf(lo, ref)
			var a := Vector3(_x0 + i * _cell, ys[0], _z0 + j * _cell)
			var b := Vector3(a.x + _cell, ys[1], a.z)
			var c := Vector3(a.x, ys[2], a.z + _cell)
			var d := Vector3(a.x + _cell, ys[3], a.z + _cell)
			for p in [a, b, c, b, d, c]:
				st.add_vertex(p)
	water_level = lo
	var wm := MeshInstance3D.new()
	wm.mesh = st.commit()
	wm.material_override = B.shader_mat("res://shaders/water.gdshader")
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wm)
	# Kosken kuohu: valkoiset vaahtolaikat, joissa pinta laskee jyrkästi (Ämmäkoski, Koivukoski).
	var foam := SurfaceTool.new()
	foam.begin(Mesh.PRIMITIVE_TRIANGLES)
	foam.set_normal(Vector3.UP)
	var any := false
	var kosket: Array[Vector3] = []  # kuohun ääni: yksi soitin 60 m:n välein
	for j in range(1, _nz - 1):
		for i in range(1, _nx - 1):
			var q := j * _nx + i
			if _codes[q] != WATER:
				continue
			var dl := absf(_wl[q + 1] - _wl[q - 1]) + absf(_wl[q + _nx] - _wl[q - _nx])
			if dl < 0.6 or _wl[q + 1] < NO_WATER or _wl[q - 1] < NO_WATER or _wl[q + _nx] < NO_WATER or _wl[q - _nx] < NO_WATER:
				continue
			var c := Vector3(_x0 + i * _cell, _wl[q] + 0.06, _z0 + j * _cell)
			if _dam_upper_near(Vector2(c.x, c.z)):
				continue  # padon yläpuolella allas on tyyni, kuohu vain padon alla
			if kosket.all(func(q0: Vector3) -> bool: return q0.distance_to(c) > 60.0):
				kosket.append(c)
			var r := _cell * _rng.randf_range(0.5, 0.8)
			for k in 6:
				var a0 := TAU * k / 6.0
				var a1 := TAU * (k + 1) / 6.0
				foam.add_vertex(c)
				foam.add_vertex(c + Vector3(cos(a1) * r, 0, sin(a1) * r))
				foam.add_vertex(c + Vector3(cos(a0) * r, 0, sin(a0) * r))
			any = true
	for c: Vector3 in kosket:
		var ks := Sfx.loop_on(self, "tausta_koski", 0.0)
		ks.bus = "Ambience"
		ks.position = c
		ks.max_distance = 160.0
	if any:
		var fm := MeshInstance3D.new()
		fm.mesh = foam.commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.92, 0.95, 0.96, 0.75)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.6
		fm.material_override = mat
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fm)


# --- Kadut, polut ja sillat --------------------------------------------------------------------------------------

func _conform(a: Vector3, b: Vector3, c: Vector3, out: PackedVector3Array) -> void:
	Terrain.conform_tri(a, b, c, out, Vector2(_x0, _z0), _cell)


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
			var d0 := pts[i] - pts[i - 1]
			var d1 := pts[i + 1] - pts[i]
			if d0.length() < 0.01 or d1.length() < 0.01 or absf(d0.angle_to(d1)) < 0.03:
				continue
		var p := pts[i]
		for k in 10:
			var a0 := TAU * k / 10.0
			var a1 := TAU * (k + 1) / 10.0
			tris.append(Vector3(p.x, 0.0, p.y))
			tris.append(Vector3(p.x + cos(a0) * half, 0.0, p.y + sin(a0) * half))
			tris.append(Vector3(p.x + cos(a1) * half, 0.0, p.y + sin(a1) * half))
	var out := PackedVector3Array()
	for t in range(0, tris.size() - 2, 3):
		_conform(tris[t], tris[t + 1], tris[t + 2], out)
	for v in out:
		st.add_vertex(Vector3(v.x, h(v.x, v.z) + lift, v.z))


func _dashes(st: SurfaceTool, pts: PackedVector2Array, lift: float, margin := 8.0) -> void:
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
			_ribbon(st, PackedVector2Array([a + d * (t - at), a + d * (t1 - at)]), 0.1, lift)
			t += 9.0
		at += seg


func _poly_surface(st: SurfaceTool, poly: PackedVector2Array, lift: float) -> void:
	var tri := Geometry2D.triangulate_polygon(poly)
	var out := PackedVector3Array()
	for t in range(0, tri.size() - 2, 3):
		_conform(Vector3(poly[tri[t]].x, 0, poly[tri[t]].y), Vector3(poly[tri[t + 1]].x, 0, poly[tri[t + 1]].y),
			Vector3(poly[tri[t + 2]].x, 0, poly[tri[t + 2]].y), out)
	for v in out:
		st.add_vertex(Vector3(v.x, h(v.x, v.z) + lift, v.z))


static func _pts(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in arr:
		out.append(Vector2(q[0], q[1]))
	return out


const CAR_TYPES := ["trunk", "trunk_link", "primary", "primary_link", "secondary", "secondary_link", "tertiary",
	"tertiary_link", "unclassified", "residential", "living_street", "service"]


func _build_streets() -> void:
	var w2 := (_nx - 1) * 2
	_paved.resize(w2 * (_nz - 1) * 2)
	var gr := grid_rect().grow(-2.0)
	# Nauhojen laskenta vie GDScriptillä sekunteja: valmiit meshit levyvälimuistista (avain: kartta ja maasto).
	var key := "k%d/%d/%d" % [CACHE_VERSION, hash(_h), hash(JSON.stringify(data.roads).length() + data.parkings.size())]
	var cached := MeshBundle.load_dict("kajaani_kadut", key)
	_strip_cached = not cached.is_empty()
	# Leveimmät ensin: kapeammat (sivukadut, polut) piirtyvät niiden päälle samassa nauhassa ilman z-taistelua.
	var roads: Array = data.roads.duplicate()
	roads.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.w) > float(b.w))
	for r: Dictionary in roads:
		await _henki("kadut")
		var pts := _pts(r.pts)
		var inside := PackedVector2Array()
		for q in pts:
			inside.append(Vector2(clampf(q.x, gr.position.x, gr.end.x), clampf(q.y, gr.position.y, gr.end.y)))
		pts = inside
		var half := float(r.w) / 2.0
		var car: bool = r.type in CAR_TYPES
		var pedestrian: bool = r.type == "pedestrian"
		for i in pts.size() - 1:
			# Jana jokaiseen 25 m ruutuun, jonka läpi se kulkee (pitkät janat eivät löytyisi keskipisteen ruudusta).
			var seg_e := [pts[i], pts[i + 1], half, r.name, car and r.type != "service", car]
			var steps := maxi(1, int(pts[i].distance_to(pts[i + 1]) / 8.0))
			var seen := {}
			for k in steps + 1:
				var q := pts[i].lerp(pts[i + 1], float(k) / steps)
				var gk := Vector2i(floori(q.x / 25.0), floori(q.y / 25.0))
				if seen.has(gk):
					continue
				seen[gk] = true
				if not _road_grid.has(gk):
					_road_grid[gk] = []
				_road_grid[gk].append(seg_e)
			_mark_paved(pts[i], pts[i + 1], half, 2 if car else 1)
		if int(r.bridge) == 1:
			var prof: Array = _kannet.get(str(int(r.id)), [])
			if prof.size() >= 2 and not _on_linnansilta(pts, car):
				_bridge_laser(pts, half, car, prof, int(r.id))
			else:
				_bridge(pts, half, car)
			continue
		if _strip_cached:
			continue
		if car:
			_ribbon(_strip("kerb"), pts, half + 0.35, 0.05, true)
			_ribbon(_strip("asphalt"), pts, half, 0.08, true)
			if r.type in ["trunk", "primary", "secondary", "tertiary"] and half > 3.5:
				_dashes(_strip("dash"), pts, 0.1)
		elif pedestrian:
			_ribbon(_strip("paving"), pts, half, 0.07, true)
		elif r.type in ["path", "track", "bridleway"]:
			_ribbon(_strip("gravel"), pts, half, 0.04, true)
		else:
			_ribbon(_strip("walk"), pts, half, 0.06, true)
	if _strip_cached:
		_add_strips(cached)
		return
	for pk: Dictionary in data.parkings:
		await _henki("parkkien pinnat")
		var poly := _pts(pk.pts)
		if poly.size() > 3 and poly[0].distance_to(poly[-1]) < 0.1:
			poly.remove_at(poly.size() - 1)
		if poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty():
			_poly_surface(_strip("asphalt"), poly, 0.07)
	for sq: Dictionary in data.squares:
		var poly := _pts(sq.pts)
		if poly.size() > 3:
			poly.remove_at(poly.size() - 1)
			_poly_surface(_strip("paving"), poly, 0.075)
	MeshBundle.save_dict("kajaani_kadut", key, _commit_strips())


func _mark_paved(a: Vector2, b: Vector2, half: float, val: int) -> void:
	var w2 := (_nx - 1) * 2
	var len := a.distance_to(b)
	var n := maxi(1, int(len / 1.0))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		var r := int(ceil(half / 2.0))
		var ci := int((p.x - _x0) / 2.0)
		var cj := int((p.y - _z0) / 2.0)
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				var i := ci + di
				var j := cj + dj
				if i < 0 or j < 0 or i >= w2 or j >= (_nz - 1) * 2:
					continue
				if Vector2(di, dj).length() * 2.0 <= half + 1.0:
					var q := j * w2 + i
					_paved[q] = maxi(_paved[q], val)


var _kannet := {}  # tien id -> [[kaarenpituus, kannen pinta], ...] laserista


## Siltojen kannet ja maaston korjaus laserista (sillat.json). Korkeusmallista sillat on poistettu, ja Sotkamontien
## eritasoliittymässä myös siltojen välinen penger puuttuu (malli 147 m, laser 153 m): tie kulki kuopassa radan ja
## alemman tien siltojen välissä. Solmut korvataan laserin maalla, ja kävelysiltojen välinen polku siltojen kansien
## välisellä suoralla (tools/kartta/kajaani_sillat_polut.py, V-766).
func _lue_sillat() -> void:
	if not FileAccess.file_exists(SILLAT):
		return
	var sd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SILLAT))
	_kannet = sd.get("kannet", {})
	for q: Array in sd.get("maa", []):
		var i := int(q[0])
		var j := int(q[1])
		if i >= 0 and j >= 0 and i < _nx and j < _nz:
			_h[j * _nx + i] = float(q[2])


## Silta, jonka kansi on mitattu laserista: kansi kulkee mitattuja korkeuksia pitkin 4 m paloina. Maalla (radan ja
## teiden yli) kannen alla on betonipalkki ja seinämäiset välitukipilarit, jotka eivät osu rataan tai tiehen.
func _bridge_laser(tie: PackedVector2Array, half: float, car: bool, prof: Array, oma_id: int) -> void:
	# Tien pää voi osua mallissa joenuoman pohjaan (Puutavarantie: 5 m kannen alla): kansi jatkuu penkan päälle.
	var pts := tie.duplicate()
	var jatko := _kannen_jatko(tie[0], (tie[0] - tie[1]).normalized(), half, float(prof[0][1]))
	var jatko_b := _kannen_jatko(tie[-1], (tie[-1] - tie[-2]).normalized(), half, float(prof[-1][1]))
	if jatko > 0.0:
		pts.insert(0, tie[0] + (tie[0] - tie[1]).normalized() * jatko)
	if jatko_b > 0.0:
		pts.append(tie[-1] + (tie[-1] - tie[-2]).normalized() * jatko_b)
	var acc := PackedFloat32Array([0.0])
	for i in pts.size() - 1:
		acc.append(acc[-1] + pts[i].distance_to(pts[i + 1]))
	var total := acc[-1]
	var at_s := func(sv: float) -> Vector2:
		for i in pts.size() - 1:
			if sv <= acc[i + 1] or i == pts.size() - 2:
				var t := clampf((sv - acc[i]) / maxf(acc[i + 1] - acc[i], 0.01), 0.0, 1.0)
				return pts[i].lerp(pts[i + 1], t)
		return pts[-1]
	var raw_y := func(matka: float) -> float:
		var sv := matka - jatko
		if sv <= float(prof[0][0]):
			return float(prof[0][1])
		for k in prof.size() - 1:
			if sv <= float(prof[k + 1][0]):
				var t := (sv - float(prof[k][0])) / maxf(float(prof[k + 1][0]) - float(prof[k][0]), 0.01)
				return lerpf(float(prof[k][1]), float(prof[k + 1][1]), t)
		return float(prof[-1][1])
	# Pää pelin maastoon (vesirannan solmu on mallissa uoman pohjassa, ja alle 0,3 m:n erokin pysäytti mopon, V-691): ero
	# loivennetaan 12 m matkalla, ettei tie nouse kannelle portaana. Kannen 0,25 m:n reuna loivennetaan tien puolella.
	var d0 := h(pts[0].x, pts[0].y) - float(raw_y.call(0.0))
	var d1 := h(pts[-1].x, pts[-1].y) - float(raw_y.call(total))
	var y_s := func(sv: float) -> float:
		return float(raw_y.call(sv)) + d0 * maxf(0.0, 1.0 - sv / 12.0) + d1 * maxf(0.0, 1.0 - (total - sv) / 12.0)
	# Palat: polun taitepisteet ja 4 m välein.
	var ss: Array[float] = []
	var n := maxi(1, int(round(total / 4.0)))
	for k in n + 1:
		ss.append(total * k / n)
	for i in range(1, pts.size() - 1):
		ss.append(acc[i])
	ss.sort()
	var body := StaticBody3D.new()
	add_child(body)
	var deck_col := Color(0.6, 0.6, 0.58)
	var beam_col := Color(0.66, 0.66, 0.63)
	var rail_col := Color(0.72, 0.72, 0.7) if car else Color(0.36, 0.4, 0.38)
	var rail_w := 0.4 if car else 0.08
	var beam_h := 1.3 if car else 0.9
	var lamp_next := 10.0
	var pier_next := 0.0
	_silta_ramppi(body, pts[1], pts[0], float(y_s.call(0.0)) + 0.25, half, car)
	_silta_ramppi(body, pts[-2], pts[-1], float(y_s.call(total)) + 0.25, half, car)
	for k in ss.size() - 1:
		var s0 := ss[k]
		var s1 := ss[k + 1]
		if s1 - s0 < 0.05:
			continue
		var a: Vector2 = at_s.call(s0)
		var b: Vector2 = at_s.call(s1)
		var a3 := Vector3(a.x, float(y_s.call(s0)) + 0.25, a.y)
		var b3 := Vector3(b.x, float(y_s.call(s1)) + 0.25, b.y)
		_bridges.append([a3, b3, half])
		var c := (a3 + b3) / 2.0
		var dir := b3 - a3
		var xf := Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), c)
		var ln := dir.length() + 0.1
		var m := (a + b) / 2.0
		var clear := c.y - h(m.x, m.y)
		# Kansi ja sen alla palkki (maan päällä vain siellä, missä kannen alla on tilaa).
		var bh := clampf(clear - 0.6, 0.5, beam_h)
		var deck := MeshInstance3D.new()
		deck.mesh = B.boxm(Vector3(half * 2.0 + 0.8, bh, ln))
		deck.material_override = B.mat(beam_col if clear > 2.0 else deck_col)
		deck.transform = xf.translated_local(Vector3(0, -bh / 2.0, 0))
		add_child(deck)
		var top := MeshInstance3D.new()
		top.mesh = B.boxm(Vector3(half * 2.0, 0.04, ln))
		top.material_override = _surf_mat("asphalt" if car else "walk")
		top.transform = xf.translated_local(Vector3(0, 0.01, 0))
		add_child(top)
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		(cs.shape as BoxShape3D).size = Vector3(half * 2.0 + 0.8, 0.5, ln)
		cs.transform = xf.translated_local(Vector3(0, -0.25, 0))
		body.add_child(cs)
		for sx: float in [-1.0, 1.0]:
			var rx := sx * (half + 0.3)
			var kaide := xf * Vector3(rx, 0.0, 0.0)
			if _viereisella_kannella(Vector2(kaide.x, kaide.z), (b - a).normalized(), oma_id):
				continue  # kaksiajorataisen tien keskikaide seisoisi toisen ajoradan kaistalla (Kajaanin ohitustie)
			var rail := MeshInstance3D.new()
			rail.mesh = B.boxm(Vector3(rail_w, 1.0 if car else 0.06, ln))
			rail.material_override = B.mat(rail_col)
			rail.transform = xf.translated_local(Vector3(rx, 0.5 if car else 1.05, 0))
			add_child(rail)
			if not car:
				# Kevyen liikenteen sillan teräskaide: käsijohde, alajohde ja pinnat.
				var low := MeshInstance3D.new()
				low.mesh = B.boxm(Vector3(0.06, 0.06, ln))
				low.material_override = B.mat(rail_col)
				low.transform = xf.translated_local(Vector3(rx, 0.12, 0))
				add_child(low)
				var nb := maxi(1, int(ln / 0.6))
				for q in nb:
					var pin := MeshInstance3D.new()
					pin.mesh = B.boxm(Vector3(0.03, 0.95, 0.03))
					pin.material_override = B.mat(rail_col)
					pin.transform = xf.translated_local(Vector3(rx, 0.57, -ln / 2.0 + (q + 0.5) * ln / nb))
					add_child(pin)
			var rcs := CollisionShape3D.new()
			rcs.shape = BoxShape3D.new()
			(rcs.shape as BoxShape3D).size = Vector3(0.12, 1.2, ln)
			rcs.transform = xf.translated_local(Vector3(rx, 0.6, 0))
			body.add_child(rcs)
		if car and s0 >= lamp_next:
			lamp_next = s0 + 25.0
			for sx: float in [-1.0, 1.0]:
				var tolppa := xf * Vector3(sx * (half + 0.3), 0.5, 0)
				if not _viereisella_kannella(Vector2(tolppa.x, tolppa.z), (b - a).normalized(), oma_id):
					_boom_lamp(body, tolppa, xf.basis * Vector3(-sx, 0, 0), 8.0)
		# Välitukipilari: kannen alla tilaa, ei vettä, ei radan eikä tien päällä, 18 m välein.
		if clear > 3.0 and s0 >= pier_next and not is_water(m.x, m.y) and _pilarin_paikka_vapaa(m, dir, half):
			pier_next = s0 + 18.0
			var bottom := h(m.x, m.y) - 0.3
			var ph := c.y - beam_h - bottom
			if ph > 0.5:
				var pier := MeshInstance3D.new()
				pier.mesh = B.boxm(Vector3(half * 1.6, ph, 0.9))
				pier.material_override = B.mat(Color(0.62, 0.62, 0.59))
				pier.transform = Transform3D(xf.basis, Vector3(c.x, bottom + ph / 2.0, c.z))
				add_child(pier)
				var pcs := CollisionShape3D.new()
				pcs.shape = BoxShape3D.new()
				(pcs.shape as BoxShape3D).size = Vector3(half * 1.6, ph, 0.9)
				pcs.transform = pier.transform
				body.add_child(pcs)


## Matka (m), jonka kansi jatkuu tien päästä suoraan eteenpäin: 0, jos maasto on päässä kannen tasalla; muuten lähin kohta,
## jossa maasto on koko leveydeltä kannen tasalla (enintään 12 m), tai 0, jos sellaista ei ole.
func _kannen_jatko(paa: Vector2, ulos: Vector2, half: float, kansi: float) -> float:
	var sivu := Vector2(-ulos.y, ulos.x)
	for m in range(0, 25):
		var alin := INF
		for k in 5:
			var q := paa + ulos * (m * 0.5) + sivu * half * (k / 2.0 - 1.0)
			alin = minf(alin, h(q.x, q.y))
		if alin > kansi - 0.6:
			return m * 0.5
	return 0.0


## Onko kohta toisen samansuuntaisen autosillan kannella (id = oma tie, jota ei lasketa).
func _viereisella_kannella(q: Vector2, suunta: Vector2, oma_id: int) -> bool:
	for r: Dictionary in data.roads:
		if int(r.get("bridge", 0)) != 1 or int(r.id) == oma_id or not r.type in CAR_TYPES:
			continue
		for i in r.pts.size() - 1:
			var a := Vector2(r.pts[i][0], r.pts[i][1])
			var b := Vector2(r.pts[i + 1][0], r.pts[i + 1][1])
			if absf((b - a).normalized().dot(suunta)) > 0.9 \
					and Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q) < float(r.w) / 2.0 - 0.1:
				return true
	return false


## Loiva nousu tieltä sillan kannelle: kansi on 0,25 m tien pinnan yläpuolella, ja mopo pysähtyi sen reunaan (V-691).
## sisa = kannen toiseksi viimeinen piste, paa = pää, y = kannen pinta päässä. Rampin ulkopää painuu tien pinnan alle
## koko leveydeltä, joten pinta jatkuu portaatta kaikilla kaistoilla myös kaltevassa maastossa.
## Kävelysillan ramppi seuraa sillan päästä jatkuvaa polkua: suora jatke osui penkan reunan yli
## (V-766). Kulman sisäreuna jatkuu kannen alle, ettei väliin jää rakoa.
func _silta_ramppi(body: StaticBody3D, sisa: Vector2, paa: Vector2, y: float, half: float, car: bool) -> void:
	var d := (paa - sisa).normalized()
	var limitys := 0.0
	if not car:
		var polku := polun_jatko(paa, d)
		limitys = half * tan(absf(d.angle_to(polku)))
		d = polku
	var ulos := paa + d * (7.0 if car else 4.0)
	var sivu := Vector2(-d.y, d.x)
	var alin := INF
	for k in 9:
		var q := ulos + sivu * half * (k / 4.0 - 1.0)
		alin = minf(alin, h(q.x, q.y))
	var a3 := Vector3(paa.x, y, paa.y)
	var b3 := Vector3(ulos.x, minf(alin - 0.08, y), ulos.y)
	_bridges.append([a3, b3, half])
	var dir := b3 - a3
	var xf := Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), (a3 + b3) / 2.0)
	xf = xf.translated_local(Vector3(0, 0, limitys / 2.0))  # paikallinen +Z = kannelle päin
	var ln := dir.length() + 0.06 + limitys
	var alus := MeshInstance3D.new()
	alus.mesh = B.boxm(Vector3(half * 2.0 + 0.1, 0.5, ln))
	alus.material_override = B.mat(Color(0.6, 0.6, 0.58))
	alus.transform = xf.translated_local(Vector3(0, -0.26, 0))
	add_child(alus)
	var top := MeshInstance3D.new()
	top.mesh = B.boxm(Vector3(half * 2.0, 0.04, ln))
	top.material_override = _surf_mat("asphalt" if car else "walk")
	top.transform = xf.translated_local(Vector3(0, 0.005, 0))
	add_child(top)
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(half * 2.0, 0.5, ln)
	cs.transform = xf.translated_local(Vector3(0, -0.25, 0))
	body.add_child(cs)


## Suunta, johon tie tai polku jatkuu pisteestä p (sillan pää), kun tullaan suuntaan d: loivimmin kääntyvä tie, enintään
## 45 astetta. Ellei jatkoa ole, d.
func polun_jatko(p: Vector2, d: Vector2) -> Vector2:
	var paras := d
	var kulma := PI / 4.0
	for r: Dictionary in data.roads:
		if int(r.get("bridge", 0)) == 1:
			continue
		for i in r.pts.size():
			if absf(float(r.pts[i][0]) - p.x) > 0.5 or absf(float(r.pts[i][1]) - p.y) > 0.5:
				continue
			for j: int in [i - 1, i + 1]:
				if j < 0 or j >= r.pts.size():
					continue
				var q := Vector2(r.pts[j][0], r.pts[j][1]) - p
				if q.length() > 0.5 and absf(d.angle_to(q)) < kulma:
					kulma = absf(d.angle_to(q))
					paras = q.normalized()
	return paras


## Pilari ei saa osua rataan eikä ajotiehen (kannen alla kulkeviin): vähintään 4 m raiteesta ja tien reunasta.
func _pilarin_paikka_vapaa(m: Vector2, dir: Vector3, half: float) -> bool:
	var across := Vector2(dir.z, -dir.x).normalized()
	var pa := m + across * half * 0.8
	var pb := m - across * half * 0.8
	for r: Dictionary in data.rails:
		for i in r.pts.size() - 1:
			var ra := Vector2(r.pts[i][0], r.pts[i][1])
			var rb := Vector2(r.pts[i + 1][0], r.pts[i + 1][1])
			if _seg_dist(pa, pb, ra, rb) < 4.0:
				return false
	for r: Dictionary in data.roads:
		if int(r.get("bridge", 0)) != 0:
			continue
		for i in r.pts.size() - 1:
			var ra := Vector2(r.pts[i][0], r.pts[i][1])
			var rb := Vector2(r.pts[i + 1][0], r.pts[i + 1][1])
			if absf(ra.x - m.x) > 80.0 or absf(ra.y - m.y) > 80.0:
				continue
			if _seg_dist(pa, pb, ra, rb) < float(r.w) / 2.0 + 2.0:
				return false
	return true


## Linnansilta ja linnasaaren kävelysilta tehdään _bridgessä (oma rakenne / jätetään pois), ei laserkannella.
func _on_linnansilta(pts: PackedVector2Array, car: bool) -> bool:
	var linna := _bld(LINNA_ID)
	if linna.is_empty():
		return false
	var lmid: Vector2 = _obb(_pts(linna.pts)).center
	if car:
		return Geometry2D.get_closest_point_to_segment(lmid, pts[0], pts[-1]).distance_to(lmid) < 25.0
	var lc := _pts(linna.pts)[0]
	return pts[0].distance_to(lc) < 90.0 or pts[-1].distance_to(lc) < 90.0


static func _seg_dist(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
		return 0.0
	return minf(minf(Geometry2D.get_closest_point_to_segment(a, c, d).distance_to(a),
		Geometry2D.get_closest_point_to_segment(b, c, d).distance_to(b)),
		minf(Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c),
		Geometry2D.get_closest_point_to_segment(d, a, b).distance_to(d)))


## Silta: kansi päiden maanpinnan välillä suorana (vähintään 3 m vedenpinnan yläpuolella), kaiteet, pilarit ja
## törmäys kannelle ja kaiteille.
func _bridge(pts: PackedVector2Array, half: float, car: bool) -> void:
	if pts.size() < 2:
		return
	var linna := _bld(LINNA_ID)
	if not linna.is_empty():
		# Linnansilta (Ahontie linnan yli) omana rakenteenaan; OSM:ssä se on kahtena samana tienä: tehdään kerran.
		var lmid: Vector2 = _obb(_pts(linna.pts)).center
		if car and Geometry2D.get_closest_point_to_segment(lmid, pts[0], pts[-1]).distance_to(lmid) < 25.0:
			if not _ls_built:
				_build_linnansilta(pts)
			return
		var lc := _pts(linna.pts)[0]
		if not car and (pts[0].distance_to(lc) < 90.0 or pts[-1].distance_to(lc) < 90.0):
			return  # kävelysilta linnasaarelle on 2000-luvulta; Linnansillan jalkakäytävät ovat _build_linnansillassa
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var ya := h(pts[0].x, pts[0].y)
	var yb := h(pts[-1].x, pts[-1].y)
	var body := StaticBody3D.new()
	add_child(body)
	var deck_col := Color(0.6, 0.6, 0.58)
	# Muut autosillat: umpinainen vaaleanharmaa betonikaide (Linnansillan kaide kuvista: _build_linnansilta).
	var rail_col := Color(0.72, 0.72, 0.7) if car else Color(0.45, 0.32, 0.22)
	var rail_w := 0.4 if car else 0.12
	_silta_ramppi(body, pts[1], pts[0], ya + 0.25, half, car)
	_silta_ramppi(body, pts[-2], pts[-1], yb + 0.25, half, car)
	var at := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		if seg < 0.05:
			continue
		var t0 := at / total
		var t1 := (at + seg) / total
		at += seg
		var y0 := lerpf(ya, yb, t0)
		var y1 := lerpf(ya, yb, t1)
		var m := (a + b) / 2.0
		var wy := water_y(m.x, m.y)
		var lift := 0.0
		if wy > NO_WATER:
			lift = maxf(0.0, wy + 3.0 - (y0 + y1) / 2.0)
		# Kansi nousee keskellä kaarena, ettei se ole vedessä (päät maan tasolla).
		y0 += lift * sin(PI * t0)
		y1 += lift * sin(PI * t1)
		# Taitepisteessä vähintään maan tasolla: päiden välinen suora jäi kumpareissa jopa 2 m maan alle
		# (tools/testit/maan_alla.gd). Piste on viereisillä osilla sama, joten kansi pysyy yhtenäisenä.
		y0 = maxf(y0, h(a.x, a.y))
		y1 = maxf(y1, h(b.x, b.y))
		var a3 := Vector3(a.x, y0 + 0.25, a.y)
		var b3 := Vector3(b.x, y1 + 0.25, b.y)
		_bridges.append([a3, b3, half])
		var c := (a3 + b3) / 2.0
		var dir := b3 - a3
		var xf := Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), c)
		var deck := MeshInstance3D.new()
		deck.mesh = B.boxm(Vector3(half * 2.0 + 0.8, 0.5, dir.length() + 0.1))
		deck.material_override = B.mat(deck_col)
		deck.transform = xf.translated_local(Vector3(0, -0.25, 0))
		add_child(deck)
		var top := MeshInstance3D.new()
		top.mesh = B.boxm(Vector3(half * 2.0, 0.04, dir.length() + 0.1))
		top.material_override = _surf_mat("asphalt" if car else "walk")
		top.transform = xf.translated_local(Vector3(0, 0.01, 0))
		add_child(top)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(half * 2.0 + 0.8, 0.5, dir.length() + 0.1)
		cs.shape = bs
		cs.transform = xf.translated_local(Vector3(0, -0.25, 0))
		body.add_child(cs)
		for sx: float in [-1.0, 1.0]:
			var rx := sx * (half + 0.3)
			var rail := MeshInstance3D.new()
			rail.mesh = B.boxm(Vector3(rail_w, 1.0, dir.length() + 0.1))
			rail.material_override = B.mat(rail_col)
			rail.transform = xf.translated_local(Vector3(rx, 0.5, 0))
			add_child(rail)
			var rcs := CollisionShape3D.new()
			var rbs := BoxShape3D.new()
			rbs.size = Vector3(0.12, 1.2, dir.length() + 0.1)
			rcs.shape = rbs
			rcs.transform = xf.translated_local(Vector3(rx, 0.6, 0))
			body.add_child(rcs)
		if car and i % 3 == 1:
			for sx: float in [-1.0, 1.0]:
				var lp := xf * Vector3(sx * (half + 0.3), 0.5, 0)
				_boom_lamp(body, lp, xf.basis * Vector3(-sx, 0, 0), 8.0)
		# Pilari vedessä joka toisella pätkällä.
		if wy > NO_WATER and i % 2 == 0 and is_water(m.x, m.y):
			var bottom := h(m.x, m.y) - 0.5
			var ph := (y0 + y1) / 2.0 - bottom
			B.mesh(self, B.boxm(Vector3(half * 2.0, ph, 1.2)), Vector3(m.x, bottom + ph / 2.0, m.y), Color(0.55, 0.55, 0.53),
				Vector3(0, rad_to_deg(atan2(dir.x, dir.z)), 0))


## Linnansilta eli Ämmäkosken silta (Ahontie linnasaaren yli) 90-luvun asussa. Esikuvat Wikimedia Commonsista:
## Kajaanin linna 1985 (HK19950323-4748, tervavene), Kajaani_Castle_ruins_-_panoramio (2004), Kajaani_Castle_4 (2010,
## sillan alta), Kajaani_Castle_Ruins_Finland (2013, joelta), The_castle_ruins_of_Kajaani (2014) ja
## Ämmäkoski_Bridge_Kajaani_20210421_01/02. Mitat laserkeilauksesta (MML 2011 ja 2016, ruutu Q5223C3): kannen pinta
## pohjoispäässä 136,3 m, saaren kohdalla 135,5 m ja etelärannalla 135,2 m (tie jatkuu samassa tasossa, joten kansi
## jatkuu 8 m rantatörmän yli); kaiteet noin ±4,6 m tien keskiviivasta; linnan itätornin yläreuna noin 2 m kantta ylempänä.
## - Pilarit: koko sillan levyiset seinämät hakatusta vaalean punertavasta graniitista (lohkot noin 0,9 × 0,5 m),
##   puoliympyräpäät, 2,5 m paksut, betonipalkki päällä; joessa kaksi saaren kummallakin puolella (joelta 2013) ja
##   saarella kaksi graniittista tukiseinää linnan sisäpihan päädyissä (2010 kuva sillan alta). Maatuet betonia.
## - Kansi: ohut betonilaatta teräspalkkien päällä (2021; 1985 kuvassa tumma palkki vaalean reunapalkin alla).
## - Kaide: betoninen reunapalkki, betonipylväät 3,5 m välein ja niiden välissä siniset teräspinnakaiteet (2004 ja
##   2010). Päätös: aiempi "umpinainen vaaleanharmaa betonikaide (1991 kuva)" hylättiin: lähdekuvaa ei löytynyt, ja jo
##   1985 kuvassa (HK19950323-4748, suurennettu) kaide on läpinäkyvä pinnakaide pylväineen, joten 90-luvun asu on
##   2004 ja 2010 kuvien kaltainen. 2021 harmaa teräskaide on myöhempi.
## - Jalkakäytävät ajoradan kummallakin puolella reunakivin (OSM:n jalkakäytävät ±4 m tiestä jäävät pois).
## - Korkeat valopylväät yhdellä reunalla (1985, 2004). Portaat länsireunalta saaren eteläiselle nurmelle: pelin kulku
##   saarelle (kävelysilta on 2000-luvulta); portaiden paikka on oletus, kuvaa 90-luvun portaista ei ole.
const LS_HALF := 4.95  # kannen puolileveys reunapalkin ulkopintaan
const LS_ROAD := 3.3  # ajoradan puolileveys; jalkakäytävä reunakivineen kummallakin puolella
const LS_BEAM := 0.42  # reunapalkin leveys
const LS_DEPTH := 1.15  # kannen pinnasta teräspalkkien alapintaan
const LS_PIERS := [34.0, 55.5, 97.0, 115.0]  # graniittipilarit joessa (m pohjoispäästä)
const LS_SUPPORTS := [67.4, 81.4]  # graniittiset tukiseinät saarella (linnan sisäpihan päädyt)
const LS_ABUT := [[3.0, 13.5], [130.5, 138.0]]  # betoniset maatuet
const LS_LAMPS := [17.0, 52.0, 88.0, 124.0]  # valopylväät länsireunalla
const LS_EXTEND := 8.0  # kansi jatkuu eteläpäässä OSM-sillan päästä
const LS_STAIR_V := Vector2(-14.8, -13.2)  # portaiden leveys linnan kehyksen v-välinä (S-muurin eteläpuolella)
const LS_STAIR_RUN := 9.4  # porrasvarren pituus (tasanteen jälkeen) länteen
const LS_LANDING := 1.2
const LS_BLUE := Color(0.26, 0.36, 0.58)  # pinnakaiteet (2004 ja 2010)
const LS_CONCRETE := Color(0.68, 0.68, 0.66)
var _ls_built := false
var _ls_a := Vector2.ZERO  # pohjoispää
var _ls_d := Vector2.ZERO  # suunta etelään
var _ls_n := Vector2.ZERO  # itään
var _ls_len := 0.0
var _ls_knots: Array = []  # [[t, kannen pinnan korkeus]]
var _ls_gap := Vector2.ZERO  # länsikaiteen aukko portaille (t-väli)


func _ls_top(t: float) -> float:
	if t <= float(_ls_knots[0][0]):
		return _ls_knots[0][1]
	for i in _ls_knots.size() - 1:
		var k1: Array = _ls_knots[i + 1]
		if t <= float(k1[0]):
			var k0: Array = _ls_knots[i]
			return lerpf(k0[1], k1[1], (t - float(k0[0])) / (float(k1[0]) - float(k0[0])))
	return _ls_knots[-1][1]


## Sillan kehyksestä maailmaan: t m pohjoispäästä, s m keskiviivasta itään (+) tai länteen (-), dy kannen pinnasta.
func _ls_pt(t: float, s: float, dy := 0.0) -> Vector3:
	var q := _ls_a + _ls_d * t + _ls_n * s
	return Vector3(q.x, _ls_top(t) + dy, q.y)


## Maailmasta sillan kehykseen: Vector2(t, s).
func _ls_ts(p: Vector2) -> Vector2:
	return Vector2((p - _ls_a).dot(_ls_d), (p - _ls_a).dot(_ls_n))


## Kannen suuntainen laatikko: t-väli, s-väli ja korkeusväli kannen pinnasta (kallistuu kannen mukana).
## Palauttaa [Transform3D, koko]; paikallinen X = itään, Z = etelään.
func _ls_box(t0: float, t1: float, s0: float, s1: float, y0: float, y1: float) -> Array:
	var p0 := _ls_pt(t0, (s0 + s1) / 2.0, (y0 + y1) / 2.0)
	var p1 := _ls_pt(t1, (s0 + s1) / 2.0, (y0 + y1) / 2.0)
	var z := (p1 - p0).normalized()
	var x := Vector3(_ls_n.x, 0, _ls_n.y)
	return [Transform3D(Basis(x, z.cross(x), z), (p0 + p1) / 2.0), Vector3(s1 - s0, y1 - y0, p0.distance_to(p1))]


## Vaakasuora laatikko sillan suunnassa (pilarit, portaat): keskipiste maailmassa, koko (s, y, t).
func _ls_flat(c: Vector3, size: Vector3) -> Array:
	return [Transform3D(Basis(Vector3(_ls_n.x, 0, _ls_n.y), Vector3.UP, Vector3(_ls_d.x, 0, _ls_d.y)), c), size]


## Linnan kehyksen v (s-reunalla) sillan t:ksi.
func _ls_t_at_v(v: float, s: float) -> float:
	var base := (_ls_a + _ls_n * s - LINNA_C).dot(LINNA_AY)
	return (v - base) / _ls_d.dot(LINNA_AY)


func _build_linnansilta(pts: PackedVector2Array) -> void:
	var a := pts[0]
	var e := pts[-1]
	if a.y > e.y:
		var tmp := a
		a = e
		e = tmp
	_ls_built = true
	_ls_a = a
	_ls_d = (e - a).normalized()
	_ls_n = _ls_d.orthogonal()
	_ls_len = a.distance_to(e) + LS_EXTEND
	var ee := a + _ls_d * _ls_len
	_ls_knots = [[0.0, h(a.x, a.y) + 0.08], [30.0, 135.82], [77.0, 135.52], [_ls_len, h(ee.x, ee.y) + 0.08]]
	var g0 := _ls_t_at_v(LS_STAIR_V.y, -LS_HALF)
	var g1 := _ls_t_at_v(LS_STAIR_V.x, -LS_HALF)
	_ls_gap = Vector2(minf(g0, g1), maxf(g0, g1))
	var root := Node3D.new()
	root.name = "Linnansilta"
	add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var sts := {}
	var add := func(key: String, bx: Array) -> void:
		if not sts.has(key):
			var s := SurfaceTool.new()
			s.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts[key] = s
		_lk_box(sts[key], bx[0], bx[1], Color.WHITE)
	var collide := func(bx: Array) -> void:
		var cs := B.box_shape(bx[1])
		cs.transform = bx[0]
		body.add_child(cs)
	# Kansi paloina (enintään 7 m) taitekohtien ja portaiden aukon välillä.
	var cuts: Array[float] = [0.0, 30.0, 77.0, _ls_gap.x, _ls_gap.y, _ls_len]
	cuts.sort()
	var ts: Array[float] = []
	for i in cuts.size() - 1:
		var n := ceili((cuts[i + 1] - cuts[i]) / 7.0)
		for k in n:
			ts.append(lerpf(cuts[i], cuts[i + 1], float(k) / n))
	ts.append(_ls_len)
	for i in ts.size() - 1:
		var t0 := ts[i]
		var t1 := ts[i + 1]
		if t1 - t0 < 0.01:
			continue
		var in_gap := t0 >= _ls_gap.x - 0.01 and t1 <= _ls_gap.y + 0.01
		add.call("deck", _ls_box(t0, t1, -LS_HALF, LS_HALF, -0.34, -0.04))
		add.call("asphalt", _ls_box(t0, t1, -LS_ROAD, LS_ROAD, -0.04, 0.0))
		for sd: float in [-1.0, 1.0]:
			var w0 := LS_ROAD
			var w1 := LS_HALF - LS_BEAM
			var wr := w0 + 0.12  # jalkakäytävä alkaa reunakiven sisältä: samassa tasossa sen kylki näkyi kivessä pystyraitoina
			add.call("walk", _ls_box(t0, t1, minf(sd * wr, sd * w1), maxf(sd * wr, sd * w1), -0.04, 0.15))
			add.call("kerb", _ls_box(t0, t1, minf(sd * w0, sd * (w0 + 0.16)), maxf(sd * w0, sd * (w0 + 0.16)), -0.04, 0.165))
			# Reunapalkki: alas kannen reunaksi ja jalkakäytävää 0,2 m ylemmäs (aukon kohdalla jalkakäytävän tasoon).
			var top := 0.15 if in_gap and sd < 0.0 else 0.38
			add.call("beam", _ls_box(t0, t1, minf(sd * (LS_HALF - LS_BEAM), sd * LS_HALF), maxf(sd * (LS_HALF - LS_BEAM), sd * LS_HALF), -0.78, top))
			# Teräspalkit kannen alla (reunimmaiset näkyvät reunapalkin alta).
			for gs: float in [1.3, 3.75]:
				add.call("steel", _ls_box(t0, t1, sd * gs - 0.2, sd * gs + 0.2, -LS_DEPTH, -0.34))
			# Jalkakäytävän korotus ja kaide törmäyksenä (aukossa ei kaidetta).
			collide.call(_ls_box(t0, t1, minf(sd * w0, sd * LS_HALF), maxf(sd * w0, sd * LS_HALF), -0.2, 0.15))
			if not (in_gap and sd < 0.0):
				collide.call(_ls_box(t0, t1, minf(sd * (LS_HALF - LS_BEAM), sd * LS_HALF), maxf(sd * (LS_HALF - LS_BEAM), sd * LS_HALF), 0.0, 1.35))
		collide.call(_ls_box(t0, t1, -LS_HALF, LS_HALF, -0.5, 0.0))
	# Autot ja kävely: kannen pinta taitekohtien välisinä suorina (drive_y, on_bridge).
	for i in _ls_knots.size() - 1:
		_bridges.append([_ls_pt(_ls_knots[i][0], 0.0), _ls_pt(_ls_knots[i + 1][0], 0.0), LS_HALF])
	# Kaide: betonipylväät 3,5 m välein, välissä siniset pinnakaiteet (ylä-, väli- ja alajohde, pinnat 0,11 m välein).
	var bars: Array[Transform3D] = []
	for sd: float in [-1.0, 1.0]:
		var posts: Array[float] = []
		var t := 0.4
		while t < _ls_len - 0.3:
			if sd > 0.0 or t < _ls_gap.x - 0.5 or t > _ls_gap.y + 0.5:
				posts.append(t)
			t += 3.5
		if sd < 0.0:
			posts.append(_ls_gap.x - 0.18)
			posts.append(_ls_gap.y + 0.18)
			posts.sort()
		var rs := sd * (LS_HALF - LS_BEAM / 2.0)
		for k in posts.size():
			var pt := posts[k]
			add.call("beam", _ls_box(pt - 0.17, pt + 0.17, rs - 0.17, rs + 0.17, 0.38, 1.3))
			if k == posts.size() - 1:
				break
			var q0 := pt + 0.17
			var q1 := posts[k + 1] - 0.17
			if q1 - q0 < 0.3 or (sd < 0.0 and q0 >= _ls_gap.x - 0.4 and q1 <= _ls_gap.y + 0.4):
				continue
			for ry: Vector2 in [Vector2(1.13, 1.19), Vector2(0.76, 0.8), Vector2(0.44, 0.48)]:
				add.call("blue", _ls_box(q0, q1, rs - 0.03, rs + 0.03, ry.x, ry.y))
			var nb := int((q1 - q0) / 0.11)
			for b in nb:
				var bt := q0 + (b + 0.5) * (q1 - q0) / nb
				bars.append(Transform3D(Basis.IDENTITY, _ls_pt(bt, rs, 0.81)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = B.boxm(Vector3(0.02, 0.66, 0.02))
	mm.instance_count = bars.size()
	for i in bars.size():
		mm.set_instance_transform(i, bars[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = B.mat(LS_BLUE)
	root.add_child(mmi)
	# Siipikaiteet eteläpäässä: jalkakäytävä on maalla leveämpi kuin kannella, joten kaide jatkuu viistosti sen
	# ulkoreunaan. Muuten jalkakäytävän reunaa kävellen päätyi kaiteen väärälle puolelle rantaan (V-742).
	for sd: float in [-1.0, 1.0]:
		var wa := _ls_pt(_ls_len - 0.25, sd * (LS_HALF - LS_BEAM / 2.0))
		var wb := _ls_pt(_ls_len + 2.6, sd * (LS_HALF + 2.4))
		wb.y = h(wb.x, wb.z)
		var wd := wb - wa
		var wyaw := atan2(wd.x, wd.z)
		for k in 3:
			var q := wa.lerp(wb, k / 2.0)
			if k > 0:
				var gy := minf(h(q.x, q.z), q.y) - 0.3
				add.call("beam", [Transform3D(Basis(Vector3.UP, wyaw), Vector3(q.x, (gy + q.y + 1.3) / 2.0, q.z)), Vector3(0.3, q.y + 1.3 - gy, 0.3)])
		var suunta := wd.normalized()
		var sx := Vector3(suunta.z, 0, -suunta.x).normalized()
		var kanta := Basis(sx, suunta.cross(sx), suunta)
		for ry: Vector2 in [Vector2(1.13, 1.19), Vector2(0.76, 0.8), Vector2(0.44, 0.48)]:
			add.call("blue", [Transform3D(kanta, (wa + wb) / 2.0 + Vector3.UP * (ry.x + ry.y) / 2.0), Vector3(0.06, ry.y - ry.x, wd.length())])
		collide.call([Transform3D(kanta, (wa + wb) / 2.0 + Vector3.UP * 0.6), Vector3(0.2, 1.6, wd.length())])
	# Valopylväät länsireunalla, puomi ajoradalle päin.
	for lt: float in LS_LAMPS:
		if lt > _ls_gap.x - 1.5 and lt < _ls_gap.y + 1.5:
			continue
		_boom_lamp(root, _ls_pt(lt, -(LS_HALF - LS_BEAM / 2.0), 0.38), Vector3(_ls_n.x, 0, _ls_n.y), 10.0)
	# Graniittipilarit joessa: seinämä koko kannen levyinen, puoliympyräpäät ja betonipalkki päällä.
	var granite := SurfaceTool.new()
	granite.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pt: float in LS_PIERS:
		var c := _ls_a + _ls_d * pt
		var bottom := h(c.x, c.y) - 0.6
		var cap_y := _ls_top(pt) - LS_DEPTH
		var sh: Array = _ls_stadium(c, _ls_n, LS_HALF, 1.25)
		_lk_prism(granite, sh[0], sh[1], bottom, cap_y - 0.45, Color.WHITE)
		var ch: Array = _ls_stadium(c, _ls_n, LS_HALF, 1.4)
		if not sts.has("cap"):
			var cs := SurfaceTool.new()
			cs.begin(Mesh.PRIMITIVE_TRIANGLES)
			sts["cap"] = cs
		_lk_prism(sts["cap"], ch[0], ch[1], cap_y - 0.45, cap_y, Color.WHITE)
	# Tukiseinät saarella: samaa graniittia, maasta palkkien alle, törmäyksellä.
	for pt: float in LS_SUPPORTS:
		var c := _ls_a + _ls_d * pt
		var g := INF
		for s: float in [-LS_HALF, 0.0, LS_HALF]:
			var q := c + _ls_n * s
			g = minf(g, h(q.x, q.y))
		var top := _ls_top(pt) - LS_DEPTH
		var bx := _ls_flat(Vector3(c.x, (g - 0.4 + top - 0.3) / 2.0, c.y), Vector3(LS_HALF * 2.0 + 0.5, top - 0.3 - (g - 0.4), 1.4))
		_lk_box(granite, bx[0], bx[1], Color.WHITE)
		collide.call(bx)
		add.call("beam", _ls_flat(Vector3(c.x, top - 0.15, c.y), Vector3(LS_HALF * 2.0 + 0.7, 0.3, 1.6)))
	var gmi := MeshInstance3D.new()
	gmi.mesh = granite.commit()
	gmi.material_override = B.shader_mat("res://shaders/linna_kivi.gdshader", {"stone_a": Color(0.78, 0.7, 0.63), "stone_b": Color(0.72, 0.63, 0.57),
		"stone_c": Color(0.7, 0.64, 0.6), "b_share": 0.45, "c_share": 0.2, "mortar": Color(0.6, 0.56, 0.52), "row_h": 0.5, "stone_len": 0.9,
		"irregular": 0.0, "joint_w": 0.016, "tone_var": 0.06, "rim": 0.07, "use_vcol": false})
	root.add_child(gmi)
	# Betoniset maatuet päissä (maan sisään upotettuina).
	for ab: Array in LS_ABUT:
		var tm := (float(ab[0]) + float(ab[1])) / 2.0
		var c := _ls_a + _ls_d * tm
		var g := INF
		for tt: float in [float(ab[0]), tm, float(ab[1])]:
			var q := _ls_a + _ls_d * tt
			g = minf(g, h(q.x, q.y))
		var top := minf(_ls_top(float(ab[0])), _ls_top(float(ab[1]))) - 0.34
		add.call("abut", _ls_flat(Vector3(c.x, (g - 1.0 + top) / 2.0, c.y), Vector3(LS_HALF * 2.0 + 0.6, top - g + 1.0, float(ab[1]) - float(ab[0]))))
	# Portaat: tasanne kaiteen aukosta ja porrasvarsi länteen (kohtisuoraan siltaa vastaan) nurmelle.
	var d3 := Vector3(_ls_d.x, 0, _ls_d.y)
	var gm := (_ls_gap.x + _ls_gap.y) / 2.0
	var gw := _ls_gap.y - _ls_gap.x
	var y_land := _ls_top(gm) + 0.15
	var s_start := -LS_HALF - LS_LANDING
	var s_end := s_start - LS_STAIR_RUN
	var bot := _ls_a + _ls_d * gm + _ls_n * (s_end - 0.5)
	var y_ground := h(bot.x, bot.y)
	var land_c := _ls_a + _ls_d * gm + _ls_n * ((s_start - LS_HALF + 0.1) / 2.0)
	var land := _ls_flat(Vector3(land_c.x, y_land - 0.15, land_c.y), Vector3(LS_LANDING + 0.1, 0.3, gw))
	add.call("stair", land)
	collide.call(land)
	var nsteps := ceili((y_land - y_ground) / 0.18)
	var rise := (y_land - y_ground) / nsteps
	var tread := LS_STAIR_RUN / nsteps
	for k in nsteps:
		var s_mid := s_start - (k + 0.5) * tread
		var top := y_land - (k + 1) * rise
		var sc := _ls_a + _ls_d * gm + _ls_n * s_mid
		add.call("stair", _ls_flat(Vector3(sc.x, top - 0.3, sc.y), Vector3(tread + 0.02, 0.6, gw)))
	# Kävely: luiska portaiden kärkien tasossa.
	var p_top := _ls_a + _ls_d * gm + _ls_n * s_start
	var p_bot := _ls_a + _ls_d * gm + _ls_n * s_end
	var A3 := Vector3(p_top.x, y_land, p_top.y)
	var B3 := Vector3(p_bot.x, y_ground, p_bot.y)
	var along := (B3 - A3).normalized()
	var ramp_up := along.cross(d3).normalized()  # Y = Z × X: oikeakätinen, osoittaa ylös
	var rcs := B.box_shape(Vector3(gw, 0.3, A3.distance_to(B3) + 0.4))
	rcs.transform = Transform3D(Basis(d3, ramp_up, along), (A3 + B3) / 2.0 - ramp_up * 0.15)
	body.add_child(rcs)
	# Tolpat tasanteen alla ja portaiden mustat putkikaiteet kummallakin sivulla.
	for tt: float in [_ls_gap.x + 0.25, _ls_gap.y - 0.25]:
		var pc := _ls_a + _ls_d * tt + _ls_n * (s_start + 0.2)
		var gy := h(pc.x, pc.y)
		add.call("abut", _ls_flat(Vector3(pc.x, (gy - 0.3 + y_land - 0.3) / 2.0, pc.y), Vector3(0.35, y_land - gy, 0.35)))
	var black := Color(0.06, 0.06, 0.06)
	for tt: float in [_ls_gap.x + 0.05, _ls_gap.y - 0.05]:
		var prev := Vector3.INF
		var s := -LS_HALF + 0.05
		var steps2 := ceili((s - s_end) / 1.5)
		for k in steps2 + 1:
			var sk := lerpf(s, s_end, float(k) / steps2)
			var yk := y_land if sk >= s_start else lerpf(y_land, y_ground, (s_start - sk) / LS_STAIR_RUN)
			var q := _ls_a + _ls_d * tt + _ls_n * sk
			var top := Vector3(q.x, yk + 1.0, q.y)
			B.tube(root, Vector3(q.x, yk, q.y), top, 0.025, black)
			if prev != Vector3.INF:
				B.tube(root, prev, top, 0.03, black)
				B.tube(root, prev - Vector3(0, 0.5, 0), top - Vector3(0, 0.5, 0), 0.02, black)
			prev = top
		var r0 := _ls_a + _ls_d * tt + _ls_n * (-LS_HALF)
		var r1 := _ls_a + _ls_d * tt + _ls_n * s_end
		var ra := Vector3(r0.x, y_land + 0.55, r0.y)
		var rb := Vector3(r1.x, y_ground + 0.55, r1.y)
		var rcs2 := B.box_shape(Vector3(0.1, 1.2, ra.distance_to(rb)))
		var rz := (rb - ra).normalized()
		var rx := rz.cross(Vector3.UP).normalized()
		rcs2.transform = Transform3D(Basis(rx, rz.cross(rx), rz), (ra + rb) / 2.0)
		body.add_child(rcs2)
	_tree_clear_spots.append([_ls_a + _ls_d * gm + _ls_n * ((s_start + s_end) / 2.0), 7.0])
	var mats := {
		"deck": B.mat(Color(0.6, 0.6, 0.58)), "asphalt": _surf_mat("asphalt"), "walk": _surf_mat("walk"),
		"kerb": B.shader_mat("res://shaders/kallio.gdshader", {"savy": Color(0.74, 0.73, 0.71), "sammal": -4.0}),  # graniitti ilman sammalta, kuvio myös pystykyljessä
		"beam": B.mat(LS_CONCRETE), "steel": B.mat(Color(0.36, 0.4, 0.42)), "blue": B.mat(LS_BLUE), "abut": B.mat(Color(0.6, 0.6, 0.57)),
		"stair": B.mat(Color(0.62, 0.61, 0.58)), "cap": B.mat(LS_CONCRETE),
	}
	for key: String in sts:
		var s: SurfaceTool = sts[key]
		var mi := MeshInstance3D.new()
		mi.mesh = s.commit()
		mi.material_override = mats[key]
		root.add_child(mi)


## Laatikko SurfaceTooliin (normaalit, väri ja UV metreinä), muunnos xf ja koko size (BoxMeshin kärkijärjestys).
## UV linna_kivi.gdshaderille: pystypinnoilla (vaakasuunta pinnan suuntaan, y), vaakapinnoilla (x, z), joten kivet
## jatkuvat samansuuntaisten laatikoiden yli.
var _lk_unit: Array = []


func _lk_box(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color) -> void:
	if _lk_unit.is_empty():
		var bm := BoxMesh.new()
		_lk_unit = bm.get_mesh_arrays()
	var vs: PackedVector3Array = _lk_unit[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = _lk_unit[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = _lk_unit[Mesh.ARRAY_INDEX]
	st.set_color(col)
	for i in ix:
		var nw := (xf.basis * ns[i]).normalized()
		var pw := xf * (vs[i] * size)
		st.set_normal(nw)
		st.set_uv(_lk_uv(pw, nw))
		st.add_vertex(pw)


func _lk_uv(pw: Vector3, nw: Vector3) -> Vector2:
	if absf(nw.y) > 0.7:
		return Vector2(pw.x, pw.z)
	var t := Vector2(-nw.z, nw.x).normalized()
	return Vector2(pw.x * t.x + pw.z * t.y, pw.y)


## Kolmio etupuoli normaalin n suuntaan (Godot: etupinta myötäpäivään katsojasta, eli ristitulo poispäin katsojasta).
func _lk_tri(st: SurfaceTool, v: Array, nv: Array, uv: Array) -> void:
	var order := [0, 1, 2]
	if ((v[1] as Vector3) - v[0]).cross((v[2] as Vector3) - v[0]).dot((nv[0] as Vector3) + nv[1] + nv[2]) > 0.0:
		order = [0, 2, 1]
	for k: int in order:
		st.set_normal(nv[k])
		st.set_uv(uv[k])
		st.add_vertex(v[k])


func _lk_quad(st: SurfaceTool, v: Array, nv: Array, uv: Array) -> void:
	_lk_tri(st, [v[0], v[1], v[2]], [nv[0], nv[1], nv[2]], [uv[0], uv[1], uv[2]])
	_lk_tri(st, [v[0], v[2], v[3]], [nv[0], nv[2], nv[3]], [uv[0], uv[2], uv[3]])


## Pystysuora särmiö ääriviivasta (suljettu monikulmio xz:ssä, vastapäivään tai myötäpäivään) korkeuksien yb..yt
## välille: kyljet pehmein normaalein kaarissa (smooth[i] = kärki i on kaarella) ja UV.x kehän pituutena, kansi
## keskipisteestä viuhkana.
func _lk_prism(st: SurfaceTool, outline: PackedVector2Array, smooth: Array, yb: float, yt: float, col: Color) -> void:
	st.set_color(col)
	var m := outline.size()
	var cen := Vector2.ZERO
	for q in outline:
		cen += q / m
	var area := 0.0
	for i in m:
		var a := outline[i]
		var b := outline[(i + 1) % m]
		area += a.x * b.y - b.x * a.y
	var sgn := 1.0 if area > 0.0 else -1.0
	var acc := 0.0
	var vn := PackedVector2Array()  # kärkien normaalit (kaarilla keskiarvo)
	for i in m:
		var e0 := outline[i] - outline[(i + m - 1) % m]
		var e1 := outline[(i + 1) % m] - outline[i]
		var n0 := Vector2(e0.y, -e0.x).normalized() * sgn
		var n1 := Vector2(e1.y, -e1.x).normalized() * sgn
		vn.append((n0 + n1).normalized())
	for i in m:
		var j := (i + 1) % m
		var a := outline[i]
		var b := outline[j]
		var e := b - a
		var fnv := Vector2(e.y, -e.x).normalized() * sgn
		var na: Vector2 = vn[i] if smooth[i] else fnv
		var nb: Vector2 = vn[j] if smooth[j] else fnv
		var l := e.length()
		var NA := Vector3(na.x, 0, na.y)
		var NB := Vector3(nb.x, 0, nb.y)
		_lk_quad(st, [Vector3(a.x, yb, a.y), Vector3(b.x, yb, b.y), Vector3(b.x, yt, b.y), Vector3(a.x, yt, a.y)], [NA, NB, NB, NA],
			[Vector2(acc, yb), Vector2(acc + l, yb), Vector2(acc + l, yt), Vector2(acc, yt)])
		acc += l
		_lk_tri(st, [Vector3(cen.x, yt, cen.y), Vector3(a.x, yt, a.y), Vector3(b.x, yt, b.y)], [Vector3.UP, Vector3.UP, Vector3.UP],
			[cen, a, b])


## Sillan pilarin ääriviiva: suora osa puolipituudella hl akselin ax suuntaan ja puoliympyräpäät säteellä r.
func _ls_stadium(c: Vector2, ax: Vector2, hl: float, r: float) -> Array:
	var pts := PackedVector2Array()
	var sm: Array = []
	var side := ax.orthogonal()
	for e: float in [1.0, -1.0]:
		for k in 13:
			var ang := PI * k / 12.0
			var d := side * cos(ang) * e + ax * sin(ang) * e
			pts.append(c + ax * hl * e + d * r)
			sm.append(k > 0 and k < 12)
	return [pts, sm]


# --- Rata ja laiturit --------------------------------------------------------------------------------------------

func _rail_y(p: Vector2) -> float:
	for br: Array in _rail_bridges:
		var a: Vector2 = br[0]
		var b: Vector2 = br[1]
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) < 2.0:
			var t := a.distance_to(c) / maxf(a.distance_to(b), 0.01)
			return lerpf(float(br[2]), float(br[3]), t)
	return h(p.x, p.y) + 0.35


var _rail_bridges: Array = []


func _build_rail() -> void:
	var sleepers: Array[Transform3D] = []
	var rails_st := SurfaceTool.new()
	rails_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Dictionary in data.rails:
		var pts := _pts(r.pts)
		if int(r.bridge) == 1:
			var ya := h(pts[0].x, pts[0].y) + 0.35
			var yb := h(pts[-1].x, pts[-1].y) + 0.35
			_rail_bridges.append([pts[0], pts[-1], ya, yb])
			Train.build_truss(self, Vector3(pts[0].x, ya, pts[0].y), Vector3(pts[-1].x, yb, pts[-1].y), water_y(pts[0].x, pts[0].y))
			var body := StaticBody3D.new()
			add_child(body)
			var d := Vector3(pts[-1].x - pts[0].x, yb - ya, pts[-1].y - pts[0].y)
			var cs := B.box_shape(Vector3(4.0, 0.4, d.length()))
			cs.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), Vector3((pts[0].x + pts[-1].x) / 2.0, (ya + yb) / 2.0 - 0.2, (pts[0].y + pts[-1].y) / 2.0))
			body.add_child(cs)
		else:
			_ribbon(_strip("ballast"), pts, 1.7, 0.12)
		# Ratapölkyt 0,6 m välein ja kiskot (1 524 mm raideleveys).
		var acc := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.05:
				continue
			var d2 := (b - a) / seg
			var yaw := atan2(d2.x, d2.y)
			var t := fposmod(-acc, 0.6)
			while t < seg:
				var p := a + d2 * t
				sleepers.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, _rail_y(p) - 0.12, p.y)))
				t += 0.6
			acc += seg
			var n := d2.orthogonal()
			for s: float in [-0.762, 0.762]:
				var pa := a + n * s
				var pb := b + n * s
				var ya2 := _rail_y(pa) + 0.02
				var yb2 := _rail_y(pb) + 0.02
				var o := Vector3(n.x, 0, n.y) * 0.035
				var A := Vector3(pa.x, ya2, pa.y)
				var Bv := Vector3(pb.x, yb2, pb.y)
				var up := Vector3(0, 0.15, 0)
				for v in [A - o, Bv - o, Bv - o + up, A - o, Bv - o + up, A - o + up, A + o, A + o + up, Bv + o + up, A + o, Bv + o + up, Bv + o,
						A - o + up, Bv - o + up, Bv + o + up, A - o + up, Bv + o + up, A + o + up]:
					rails_st.add_vertex(v)
	_commit_strips()
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.mesh = B.boxm(Vector3(2.6, 0.16, 0.24))
	sm.instance_count = sleepers.size()
	for i in sleepers.size():
		sm.set_instance_transform(i, sleepers[i])
	var smi := MultiMeshInstance3D.new()
	smi.multimesh = sm
	smi.material_override = B.mat(Color(0.3, 0.24, 0.2))
	smi.visibility_range_end = 220.0
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smi)
	rails_st.generate_normals()
	var rm := MeshInstance3D.new()
	rm.mesh = rails_st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.42, 0.38, 0.35)
	rmat.metallic = 0.6
	rmat.roughness = 0.4
	rm.material_override = rmat
	add_child(rm)
	_build_platforms()
	_build_train()


const LAITURIVALI := 1.75  # m raiteen keskilinjasta laiturin reunaan (juna on 1,6 m keskilinjasta)


## Matka pisteestä p suuntaan n lähimmän raiteen keskilinjalle (INF, jos raidetta ei ole 10 metrin sisällä).
func _raiteelle(p: Vector2, n: Vector2) -> float:
	var paras := INF
	for r: Dictionary in data.rails:
		var rp := _pts(r.pts)
		for i in rp.size() - 1:
			var x: Variant = Geometry2D.segment_intersects_segment(p, p + n * 10.0, rp[i], rp[i + 1])
			if x != null:
				paras = minf(paras, p.distance_to(x))
	return paras


## Laiturit: OSM:n laituriviiva on reunaviiva radan puolella. Laatta 0,55 m korkea, 3,5 m leveä aseman puolelle.
func _build_platforms() -> void:
	var st_c := _station_center()
	for p: Dictionary in data.platforms:
		var pts := _pts(p.pts)
		var ykkonen := str(p.ref) == "1"
		# Laituri 1 (aseman puoli): laatta OSM-viivasta aseman puolelle ja radan puolella raiteen viereen asti, sillä viiva on
		# 3,3–3,9 m raiteesta ja juna jäisi irti laiturista (V-900). Laituri 2: viiva kulkee laiturin keskellä,
		# mutta ei raiteiden puolivälissä, joten reunat rajataan raiteisiin (V-899: laatta ulottui junan alle).
		var wdt := 3.6 if ykkonen else 4.2
		# Pisteet enintään 8 m välein, pinnan korkeus kiskon yläpinnasta (55 cm) liukuvana keskiarvona. Laatta on yksi
		# yhtenäinen kappale: erilliset laatikot jättivät taitteisiin kiilamaisen raon ja portaan (V-742).
		var ps := PackedVector2Array()
		for i in pts.size() - 1:
			var n_osa := maxi(1, ceili(pts[i].distance_to(pts[i + 1]) / 8.0))
			for k in n_osa:
				ps.append(pts[i].lerp(pts[i + 1], float(k) / n_osa))
		ps.append(pts[-1])
		var raaka := PackedFloat32Array()
		for q in ps:
			raaka.append(_rail_y(q) + 0.17 + 0.55)
		var ys := PackedFloat32Array()
		for i in ps.size():
			var y := 0.0
			var m := 0
			for k in range(maxi(0, i - 2), mini(ps.size(), i + 3)):
				y += raaka[k]
				m += 1
			ys.append(y / m)
		# Poikkisuunta pisteissä: taitteessa vierekkäisten janojen keskisuunta, joten reunat jatkuvat katkeamatta.
		var reunat: Array = []  # [radan puolen reuna, toinen reuna] Vector2
		for i in ps.size():
			var d0 := (ps[i] - ps[maxi(i - 1, 0)]).normalized()
			var d1 := (ps[mini(i + 1, ps.size() - 1)] - ps[i]).normalized()
			var n := (d0 + d1).normalized().orthogonal()
			n /= maxf(0.5, n.dot((d1 if d0 == Vector2.ZERO else d0).orthogonal()))
			if n.dot(st_c - ps[i]) < 0.0:
				n = -n  # aseman puolelle
			if ykkonen:
				reunat.append([ps[i] - n * clampf(_raiteelle(ps[i], -n) - LAITURIVALI, 0.0, 2.5), ps[i] + n * wdt])
			else:
				var va := clampf(_raiteelle(ps[i], -n) - LAITURIVALI, 0.4, wdt / 2.0)
				var vb := clampf(_raiteelle(ps[i], n) - LAITURIVALI, 0.4, wdt / 2.0)
				reunat.append([ps[i] - n * va, ps[i] + n * vb])
		_laiturilaatta(reunat, ys, 0.35 if ykkonen else -0.35)
		if not ykkonen:
			continue
		for i in ps.size():
			var kp := ((reunat[i][0] as Vector2) + (reunat[i][1] as Vector2)) / 2.0
			laituri_pinta.append([Vector3(kp.x, ys[i], kp.y)])
		# Junaan nousun kohta aseman kohdalla (viimeinen jana, jonka keskikohta on alle 60 m asemasta).
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.5:
				continue
			var d := (b - a) / seg
			var off := d.orthogonal() * (wdt / 2.0)
			if off.dot(st_c - a) < 0.0:
				off = -off
			if ((a + b) / 2.0 + off).distance_to(st_c) >= 60.0:
				continue
			var bp := a + d * clampf((st_c - a).dot(d), 0.0, seg)
			var korkeus := func(q: Vector2) -> float:
				var best := INF
				var y := ys[0]
				for k in ps.size() - 1:
					var c := Geometry2D.get_closest_point_to_segment(q, ps[k], ps[k + 1])
					if c.distance_to(q) < best:
						best = c.distance_to(q)
						y = lerpf(ys[k], ys[k + 1], ps[k].distance_to(c) / maxf(ps[k].distance_to(ps[k + 1]), 0.01))
				return y
			platform_board = Vector3(bp.x + off.x, korkeus.call(bp), bp.y + off.y)
			platform_dir = Vector3(-off.x, 0, -off.y).normalized()
			platform_seg = [Vector3(a.x + off.x, korkeus.call(a), a.y + off.y), Vector3(b.x + off.x, korkeus.call(b), b.y + off.y)]
	if platform_board != Vector3.ZERO:
		# Laiturin pinta on 0,9 m aseman pihan yläpuolella: asfalttiluiskat pihalta junaan nousun kohdan kummallekin
		# puolelle (pelitesti 24.12.2026: paluujunaan pääsi vain hyppäämällä).
		var pois := Vector2(-platform_dir.x, -platform_dir.z)
		for du: float in LUISKAT:
			var q := Vector2(platform_board.x, platform_board.z) + pois.orthogonal() * du + pois * 1.75
			_laituriluiska(q, pois, platform_board.y, 2.4, 5.0)


## Laiturin yhtenäinen laatta: reunat[i] = [reuna 0, reuna 1], pinta ys[i], sivut maan sisään. Keltainen viiva
## viiva m reunasta 0 (radan puoli), negatiivinen = reunasta 1. Törmäys samasta verkosta. Asfalttilaituri (1983 kuva).
func _laiturilaatta(reunat: Array, ys: PackedFloat32Array, viiva: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vi := SurfaceTool.new()
	vi.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nelio := func(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		var vv := [a, b, c, a, c, d]
		if (b - a).cross(c - a).dot(n) > 0.0:  # etupuoli myötäpäivään normaalin suunnasta katsottuna
			vv = [a, c, b, a, d, c]
		for v: Vector3 in vv:
			t.set_normal(n)
			t.add_vertex(v)
	var pohja := PackedFloat32Array()
	for i in reunat.size():
		var g := INF
		for q: Vector2 in reunat[i]:
			g = minf(g, h(q.x, q.y))
		pohja.append(minf(g - 0.4, ys[i] - 0.6))
	for i in reunat.size() - 1:
		var a0: Vector2 = reunat[i][0]
		var a1: Vector2 = reunat[i][1]
		var b0: Vector2 = reunat[i + 1][0]
		var b1: Vector2 = reunat[i + 1][1]
		var yl := [Vector3(a0.x, ys[i], a0.y), Vector3(a1.x, ys[i], a1.y), Vector3(b1.x, ys[i + 1], b1.y), Vector3(b0.x, ys[i + 1], b0.y)]
		nelio.call(st, yl[0], yl[1], yl[2], yl[3], Vector3.UP)
		for sivu: Array in [[a0, b0, a0 - a1], [a1, b1, a1 - a0]]:
			var p: Vector2 = sivu[0]
			var q: Vector2 = sivu[1]
			var ulos := (sivu[2] as Vector2).normalized()
			nelio.call(st, Vector3(p.x, ys[i], p.y), Vector3(q.x, ys[i + 1], q.y), Vector3(q.x, pohja[i + 1], q.y), Vector3(p.x, pohja[i], p.y), Vector3(ulos.x, 0, ulos.y))
		var va := (a1 - a0).normalized()
		var vb := (b1 - b0).normalized()
		var ma := viiva if viiva >= 0.0 else a0.distance_to(a1) + viiva
		var mb := viiva if viiva >= 0.0 else b0.distance_to(b1) + viiva
		var v0 := a0 + va * (ma - 0.06)
		var v1 := a0 + va * (ma + 0.06)
		var v2 := b0 + vb * (mb + 0.06)
		var v3 := b0 + vb * (mb - 0.06)
		nelio.call(vi, Vector3(v0.x, ys[i] + 0.012, v0.y), Vector3(v1.x, ys[i] + 0.012, v1.y), Vector3(v2.x, ys[i + 1] + 0.012, v2.y), Vector3(v3.x, ys[i + 1] + 0.012, v3.y), Vector3.UP)
	for paa: Array in [[0, 1], [reunat.size() - 1, reunat.size() - 2]]:
		var i: int = paa[0]
		var p: Vector2 = reunat[i][0]
		var q: Vector2 = reunat[i][1]
		var ulos := (p - (reunat[paa[1]][0] as Vector2)).normalized()
		nelio.call(st, Vector3(p.x, ys[i], p.y), Vector3(q.x, ys[i], q.y), Vector3(q.x, pohja[i], q.y), Vector3(p.x, pohja[i], p.y), Vector3(ulos.x, 0, ulos.y))
	var mesh := st.commit()
	B.mesh(self, mesh, Vector3.ZERO, Color(0.34, 0.34, 0.35))
	B.mesh(self, vi.commit(), Vector3.ZERO, Color(0.95, 0.85, 0.2))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var muoto := mesh.create_trimesh_shape()
	muoto.backface_collision = true
	cs.shape = muoto
	body.add_child(cs)
	add_child(body)


## Umpinainen asfalttiluiska laiturin reunalta q suuntaan out (pihalle): yläpinta y1:stä maan tasalle, leveys w, pituus l.
func _laituriluiska(q: Vector2, out: Vector2, y1: float, w: float, l: float) -> void:
	var al := out.orthogonal() * (w / 2.0)
	var e := q + out * l
	var alas := minf(h(q.x, q.y), h(e.x, e.y)) - 0.4
	var yla: Array[Vector3] = []
	for sd: float in [-1.0, 1.0]:
		yla.append(Vector3(q.x + al.x * sd, y1, q.y + al.y * sd))
	for sd: float in [1.0, -1.0]:
		var p := e + al * sd
		yla.append(Vector3(p.x, h(p.x, p.y) + 0.01, p.y))
	var ala: Array[Vector3] = []
	for p in yla:
		ala.append(Vector3(p.x, alas, p.z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kesk: Vector3 = (yla[0] + yla[1] + yla[2] + yla[3] + ala[0] + ala[1] + ala[2] + ala[3]) / 8.0
	for t: Array in [yla, [yla[0], yla[1], ala[1], ala[0]], [yla[1], yla[2], ala[2], ala[1]], [yla[2], yla[3], ala[3], ala[2]],
			[yla[3], yla[0], ala[0], ala[3]]]:
		var t0: Vector3 = t[0]
		var t2: Vector3 = t[2]
		var n: Vector3 = ((t[1] as Vector3) - t0).cross(t2 - t0).normalized()
		var kierto := [0, 1, 2, 0, 2, 3]
		if n.dot((t0 + t2) / 2.0 - kesk) < 0.0:
			n = -n
		else:
			kierto = [0, 2, 1, 0, 3, 2]  # etupuoli ulospäin (Godot: myötäpäivään)
		for i: int in kierto:
			st.set_normal(n)
			st.add_vertex(t[i])
	var mi := B.mesh(self, st.commit(), Vector3.ZERO, Color(0.34, 0.34, 0.35))
	mi.name = "Laituriluiska"
	var body := StaticBody3D.new()
	add_child(body)
	var cs := CollisionShape3D.new()
	var cp := ConvexPolygonShape3D.new()
	cp.points = PackedVector3Array(yla + ala)
	cs.shape = cp
	body.add_child(cs)
	# Reunaviivat: luiska erottuu tasaisesta pihasta.
	for sd: float in [0.0, 1.0]:
		var a := yla[0].lerp(yla[1], 0.03 + sd * 0.94)
		var b := yla[3].lerp(yla[2], 0.03 + sd * 0.94)
		var z := (b - a).normalized()
		var x := Vector3.UP.cross(z).normalized()
		var viiva := B.mesh(self, B.boxm(Vector3(0.1, 0.012, a.distance_to(b))), Vector3.ZERO, Color(0.95, 0.85, 0.2))
		viiva.transform = Transform3D(Basis(x, z.cross(x), z), (a + b) / 2.0 + Vector3.UP * 0.004)


## Asemarakennuksen keskikohta (paikallinen): saapumiskuvan aseman puoli (matkakohtaus.gd).
func station_keski() -> Vector3:
	var c := _station_center()
	return Vector3(c.x, h(c.x, c.y), c.y)


func _station_center() -> Vector2:
	for b: Dictionary in data.buildings:
		if int(b.id) == STATION_ID:
			var c := Vector2.ZERO
			for q in b.pts:
				c += Vector2(q[0], q[1])
			return c / b.pts.size()
	return Vector2.ZERO


## Aseman ohitusraide laiturin 1 vieressä (OSM:n tunnukset lännestä itään): haarautuu pääraiteesta ja palaa siihen.
const ASEMARAIDE := [111318362, 404572949, 111318386, 404572956]


## Pääraide, jossa aseman kohta on vaihdettu laiturin 1 raiteeseen (V-900: juna pysähtyi laiturin 2 taakse).
func _asemaraiteelle(chain: PackedVector2Array) -> PackedVector2Array:
	var ohitus := PackedVector2Array()
	for id: int in ASEMARAIDE:
		for r: Dictionary in data.rails:
			if int(r.id) == id:
				var rp := _pts(r.pts)
				if not ohitus.is_empty() and rp[0].distance_to(ohitus[-1]) > 1.0:
					return chain
				ohitus.append_array(rp if ohitus.is_empty() else rp.slice(1))
	var alku := -1
	var loppu := -1
	for i in chain.size():
		if not ohitus.is_empty() and chain[i].distance_to(ohitus[0]) < 1.0:
			alku = i
		if not ohitus.is_empty() and chain[i].distance_to(ohitus[-1]) < 1.0:
			loppu = i
	if alku < 0 or loppu <= alku:
		return chain
	return chain.slice(0, alku) + ohitus + chain.slice(loppu + 1)


## Päärata (ei sivuraiteita): pätkät ketjutetaan päistään länsipäästä alkaen, ja asemalla mennään laiturin 1 raiteelle.
## Juna (train.gd) kulkee sitä.
func _build_train() -> void:
	var segs: Array = []
	for r: Dictionary in data.rails:
		if str(r.service) == "":
			var line := PackedVector2Array()
			for q in r.pts:
				line.append(Vector2(q[0], q[1]))
			segs.append(line)
	if segs.is_empty():
		return
	var start := 0
	for i in segs.size():
		if (segs[i] as PackedVector2Array)[0].x < (segs[start] as PackedVector2Array)[0].x:
			start = i
	var chain: PackedVector2Array = segs[start]
	segs.remove_at(start)
	var grew := true
	while grew:
		grew = false
		for i in segs.size():
			var s: PackedVector2Array = segs[i]
			if s[0].distance_to(chain[-1]) < 1.0:
				chain.append_array(s.slice(1))
			elif s[-1].distance_to(chain[-1]) < 1.0:
				var rv := s.duplicate()
				rv.reverse()
				chain.append_array(rv.slice(1))
			else:
				continue
			segs.remove_at(i)
			grew = true
			break
	chain = _asemaraiteelle(chain)
	var gr := grid_rect().grow(-10.0)
	var path := PackedVector3Array()
	for i in chain.size() - 1:
		var a := chain[i]
		var b := chain[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 4.0))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			if gr.has_point(p):
				path.append(Vector3(p.x, _rail_y(p), p.y))
	if path.size() < 10:
		return
	train = Train.new()
	train.name = "Juna"
	train.random = true
	add_child(train)
	train.setup(path)
	station_t = train.nearest_t(platform_board if platform_board != Vector3.ZERO else Vector3.ZERO)


# --- Rakennukset -------------------------------------------------------------------------------------------------

static func _poly_area(pts: PackedVector2Array) -> float:
	var a := 0.0
	for k in pts.size():
		var p := pts[k]
		var q := pts[(k + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return a / 2.0


static func _obb(pts: PackedVector2Array) -> Dictionary:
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


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)


func _prism(pts: PackedVector2Array, y0: float, y1: float, col: Color, kind: float, storey := 0.0, collide := true) -> void:
	_walls.set_color(Color(col.r, col.g, col.b, kind))
	_walls.set_uv(Vector2(y0, storey))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var A := Vector3(a.x, y0, a.y)
		var Bv := Vector3(b.x, y0, b.y)
		var C := Vector3(b.x, y1, b.y)
		var D := Vector3(a.x, y1, a.y)
		_quad(_walls, A, Bv, C, D)
		if collide:
			_wall_faces.append_array([A, Bv, C, A, C, D])


## Kattojen muoto talojen jälkeen tehtäville katon osille (piiput, kattolyhdyt): katon todellinen korkeus pisteessä,
## eikä oletettu räystäs + nousu (aumakaton lape voi kaventua _hip_any:ssä, jolloin oletuksella piiput leijuivat).
var _roof_shapes: Array = []  # {t: "f"/"g"/"h", r: Rect2, ...}


## Katon pinnan korkeus pisteessä p (korkein kattomuoto, joka kattaa p:n), tai fallback, jos kattoa ei ole.
func roof_y(p: Vector2, fallback: float) -> float:
	var best := -INF
	for sh: Dictionary in _roof_shapes:
		if not (sh.r as Rect2).has_point(p):
			continue
		var y := -INF
		match str(sh.t):
			"f":
				if Geometry2D.is_point_in_polygon(p, sh.pts):
					y = float(sh.y)
			"h":
				var pts: PackedVector2Array = sh.pts
				if Geometry2D.is_point_in_polygon(p, sh.inner):
					y = float(sh.ry)
				elif Geometry2D.is_point_in_polygon(p, pts):
					var dmin := INF
					for i in pts.size():
						var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])
						dmin = minf(dmin, q.distance_to(p))
					y = float(sh.y) + (float(sh.ry) - float(sh.y)) * clampf(dmin / float(sh.dd), 0.0, 1.0)
			"g":
				var rel: Vector2 = p - (sh.c as Vector2)
				var u: float = rel.dot(sh.ax)
				var v: float = rel.dot(sh.ay)
				var hx := float(sh.hx)
				var hy := float(sh.hy)
				if absf(u) <= hx and absf(v) <= hy:
					var lo := float(sh.y0)
					var top := float(sh.ridge)
					y = lo + (top - lo) * (1.0 - absf(v) / hy)
					var rx := float(sh.rx)
					if bool(sh.hip) and absf(u) > rx:
						y = minf(y, lo + (top - lo) * (hx - absf(u)) / maxf(hx - rx, 0.01))
		best = maxf(best, y)
	return best if best > -INF else fallback


func _roof_rect(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r.grow(0.5)


func _flat_roof(pts: PackedVector2Array, y: float, col: Color) -> void:
	if pts.size() >= 3:
		_roof_shapes.append({"t": "f", "r": _roof_rect(pts), "pts": pts, "y": y})
	var tris := Geometry2D.triangulate_polygon(pts)
	_roofs.set_color(Color(col.r, col.g, col.b, FELT_ROOF))
	for ix in tris:
		_roofs.add_vertex(Vector3(pts[ix].x, y, pts[ix].y))


func _parapet(pts: PackedVector2Array, y: float, col: Color, kind: float) -> void:
	_prism(pts, y - 0.1, y + 0.6, col.darkened(0.08), kind, 0.0, false)
	_walls.set_color(Color(0.4, 0.4, 0.42, CONCRETE))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := (b - a).normalized().orthogonal() * 0.25
		_quad(_walls, Vector3(a.x - n.x, y + 0.6, a.y - n.y), Vector3(b.x - n.x, y + 0.6, b.y - n.y),
			Vector3(b.x + n.x, y + 0.6, b.y + n.y), Vector3(a.x + n.x, y + 0.6, a.y + n.y))


## Harjakatto suunnatun laatikon päälle (harja pitkän sivun suuntaan), päätykolmiot seinän värillä.
func _gable(obb: Dictionary, y: float, rise: float, col: Color, wall_col: Color, wall_kind: float, roof_kind := SEAM_ROOF, hip := false) -> void:
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var c: Vector2 = obb.center
	var hx: float = obb.size.x / 2.0 + 0.45
	var hy: float = obb.size.y / 2.0 + 0.45
	var p := func(u: float, v: float, yy: float) -> Vector3:
		var q := c + ax * u + ay * v
		return Vector3(q.x, yy, q.y)
	var ridge := y + rise
	var drop := rise / maxf(obb.size.y / 2.0, 0.5) * 0.45
	var rx := hx - (hy if hip else 0.0)
	rx = maxf(rx, 0.3)
	var corners := PackedVector2Array([c - ax * hx - ay * hy, c + ax * hx - ay * hy, c + ax * hx + ay * hy, c - ax * hx + ay * hy])
	_roof_shapes.append({"t": "g", "r": _roof_rect(corners), "c": c, "ax": ax, "ay": ay, "hx": hx, "hy": hy, "rx": rx,
		"y0": y - drop, "ridge": ridge, "hip": hip})
	_roofs.set_color(Color(col.r, col.g, col.b, roof_kind))
	_quad(_roofs, p.call(-hx, -hy, y - drop), p.call(hx, -hy, y - drop), p.call(rx, 0, ridge), p.call(-rx, 0, ridge))
	_quad(_roofs, p.call(-hx, hy, y - drop), p.call(-rx, 0, ridge), p.call(rx, 0, ridge), p.call(hx, hy, y - drop))
	var ex: float = obb.size.x / 2.0
	var ey: float = obb.size.y / 2.0
	if hip:
		for s: float in [-1.0, 1.0]:
			for v in [p.call(s * hx, -hy, y - drop), p.call(s * hx, hy, y - drop), p.call(s * rx, 0, ridge)]:
				_roofs.add_vertex(v)
		return
	_walls.set_color(Color(wall_col.r, wall_col.g, wall_col.b, wall_kind))
	for s: float in [-1.0, 1.0]:
		for v in [p.call(s * ex, -ey, y), p.call(s * ex, ey, y), p.call(s * ex, 0, ridge)]:
			_walls.add_vertex(v)
	_walls.set_color(Color(0.95, 0.95, 0.93, PLASTER))
	for s: float in [-1.0, 1.0]:
		var u: float = s * (hx + 0.02)
		for sv: float in [-1.0, 1.0]:
			_quad(_walls, p.call(u, sv * hy, y - drop), p.call(u, 0, ridge), p.call(u, 0, ridge + 0.2), p.call(u, sv * hy, y - drop + 0.2))


var _awnings: Array = [[], [], [], [], []]  # markiisit väreittäin (AWNINGS-indeksi; 4 = raidan valkoinen)


## Sokkelin sisällä olevat ikkunarivit (BUILDING_LOOKS "sokkeli_ikkunat"): rivit, joiden keskikohta on alle tämän korkeuden,
## siirretään _win_push metriä ulos, sokkelilaatikon (_build_details, 0,14 m seinän edessä) pintaan.
var _win_push_below := -INF
var _win_push := 0.0
var _cellar_storey := 0.0  # BUILDING_LOOKS "kellari": kellaririvien kerroskorkeus (0 = sama kuin storey)
var _cellar_win := 0.0  # BUILDING_LOOKS "kellari_ikkuna": kellaririvin ikkunan korkeuskerroin (0 = tavallinen ikkuna)


func _windows(pts: PackedVector2Array, y0: float, levels: int, storey: float, shop: bool, door: Vector2, size := Vector2.ONE, awn := 0,
		awn_y := 3.05, gap := 1.0) -> void:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var L := a.distance_to(b)
		if L < 3.0:
			continue
		var dir := (b - a) / L
		var out := dir.orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
			out = -out
		var sy := minf(size.y, storey * 0.62 / 1.3)
		var wy := minf(1.5, storey * 0.55)
		if sy > 1.25:  # korkea ikkuna (BUILDING_LOOKS "win"): alareuna 0,7 m:iin, ei maahan
			wy = maxf(wy, 0.7 + 0.65 * sy)
		var basis := Basis(Vector3.UP, atan2(out.x, out.y)) * Basis.from_scale(Vector3(size.x, sy, 1.0))
		var cbasis := Basis(Vector3.UP, atan2(out.x, out.y)) * Basis.from_scale(Vector3(size.x, sy * _cellar_win, 1.0))
		var n := int(L / ((1.4 + 1.3 * size.x) * gap))
		for se: Vector2 in _skip_edges:
			if se.distance_to((a + b) / 2.0) < 1.5:
				n = 0
		# Rinteessä: seinän alin maa lattiatason alla -> kellaririvit (lv < 0), ja maan alle jäävät ikkunat pois.
		var g_lo := minf(h(a.x + out.x * 0.5, a.y + out.y * 0.5), h(b.x + out.x * 0.5, b.y + out.y * 0.5))
		var cst := _cellar_storey if _cellar_storey > 0.0 else storey
		var below := clampi(int(floor((y0 - g_lo - 0.4) / cst)), 0, 4)
		for lv in range(-below, levels):
			if shop and lv == 0 and L > 8.0 and (float(nearest_street((a + b) / 2.0 + out * 1.0, true)[2]) < 12.0 \
					or _shop_dirs.any(func(d: String) -> bool: return out.dot(COMPASS.get(d, Vector2.ZERO)) > 0.7)):
				var m := int(L / 3.2)
				for w in m:
					var q := a + dir * (L * (w + 0.5) / m) + out * 0.04
					if h(q.x + out.x * 0.5, q.y + out.y * 0.5) > y0 + 0.35:
						continue  # rinteessä maan alla
					# Markiisi näyteikkunan yllä (1989 kuvat): kalteva kangas 1,3 m ulos; raidallisessa joka toinen valkoinen.
					var ab := Basis(Vector3.UP, atan2(out.x, out.y)) * Basis(Vector3.RIGHT, deg_to_rad(22.0))
					var ap := Vector3(q.x, y0 + awn_y, q.y) + Vector3(out.x, 0, out.y) * 0.62
					if awn >= 0:
						(_awnings[4 if awn == 1 and w % 2 == 1 else awn] as Array).append(Transform3D(ab, ap))
					if q.distance_to(door) < 1.6:
						continue
					var sb := Basis(Vector3.UP, atan2(out.x, out.y))
					_shop_frames.append(Transform3D(sb, Vector3(q.x, y0 + 1.4, q.y)))
					_shop_glass.append(Transform3D(sb, Vector3(q.x, y0 + 1.4, q.y) + Vector3(out.x, 0, out.y) * 0.02))
				continue
			for w in n:
				var q := a + dir * (L * (w + 0.5) / n) + out * 0.04
				if lv == 0 and q.distance_to(door) < 1.4:
					continue
				var skip := false
				for sq in _skip_win:
					if lv == 0 and q.distance_to(sq) < 0.6:
						skip = true
				if skip:
					continue
				var cy := y0 + wy + (lv * storey if lv >= 0 else lv * cst)
				var wsy := sy
				var wb := basis
				if lv < 0 and _cellar_win > 0.0:  # matala sokkeli-ikkuna: yläreuna 0,2 m lattiatason yllä
					wsy = sy * _cellar_win
					wb = cbasis
					cy = y0 + 0.2 - 0.65 * wsy + (lv + 1) * cst
				if cy - 0.65 * wsy < h(q.x + out.x * 0.5, q.y + out.y * 0.5) + 0.15:
					continue  # alareuna maan alla (rinne)
				if cy < _win_push_below:
					q += out * _win_push  # sokkelin sisällä oleva rivi sokkelin pintaan (sokkeli_ikkunat)
				var xf := Transform3D(wb, Vector3(q.x, cy, q.y))
				_win_frames.append(xf)
				(_frames_s[_style] as Array).append(xf)
				_win_glass.append(xf.translated_local(Vector3(0, 0, 0.01)))
				(_mull_s[_style] as Array).append(xf.translated_local(Vector3(0, 0, 0.02)))


## Parvekkeet kerrostalon pisimmälle seinälle, joka ei ole ovi- tai katuseinä (pihan puoli), joka toiseen
## ikkunasarakkeeseen 2. kerroksesta ylös. door_out = oviseinän ulkonormaali.
func _balconies(pts: PackedVector2Array, y0: float, levels: int, storey: float, door_out: Vector2, style: int) -> void:
	var best := -1
	var bl := 0.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var L := a.distance_to(b)
		var out := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
			out = -out
		if out.dot(door_out) > 0.5 or L < 9.0:
			continue
		if float(nearest_street((a + b) / 2.0 + out * 2.0, true)[2]) < 15.0:  # ei katujulkisivuun (Kauppakatu)
			continue
		if L > bl:
			bl = L
			best = i
	if best < 0:
		return
	var a2 := pts[best]
	var b2 := pts[(best + 1) % pts.size()]
	var dir := (b2 - a2) / bl
	var out2 := dir.orthogonal()
	if Geometry2D.is_point_in_polygon((a2 + b2) / 2.0 + out2 * 0.3, pts):
		out2 = -out2
	var cols := int(bl / 6.0)
	var bas := Basis(Vector3.UP, atan2(out2.x, out2.y))
	for c in cols:
		var q := a2 + dir * (bl * (c + 0.5) / cols) + out2 * 0.02
		for lv in range(1, levels):
			(_balc_s[style] as Array).append(Transform3D(bas, Vector3(q.x, y0 + lv * storey - 0.05, q.y)))


## Ovi kadun puolelle: lähimmän kadun pisteen puoleinen pitkä seinä, ovi seinän keskelle.
## add = false: vain paikka (maamerkit ja legendat _finish_buildingsin jälkeen; talon ovi on jo samalla seinällä).
## on_ground: ovi maahan oven kohdalle (rinteessä lattiataso voi olla oven maata ylempänä tai alempana).
func _door_for(pts: PackedVector2Array, y0: float, add := true, on_ground := false) -> Array:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	# Ovi sille seinälle, jonka edessä katu on lähimpänä (autokadut etusijalla: 5 m sakko jalkakäytävälle).
	var best := -1
	var bd := INF
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if a.distance_to(b) < 2.5:
			continue
		var mid := (a + b) / 2.0
		var o := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(mid + o * 0.3, pts):
			o = -o
		var nc: Array = nearest_street(mid + o * 1.0, true)
		var nf: Array = nearest_street(mid + o * 1.0, false)
		var d := minf(float(nc[2]), float(nf[2]) + 5.0) - minf(a.distance_to(b), 20.0) * 0.05
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return [c, Vector2.UP]
	var a2 := pts[best]
	var b2 := pts[(best + 1) % pts.size()]
	var m := (a2 + b2) / 2.0
	var out := (b2 - a2).normalized().orthogonal()
	if Geometry2D.is_point_in_polygon(m + out * 0.3, pts):
		out = -out
	if add:
		var dy := h(m.x + out.x * 0.8, m.y + out.y * 0.8) if on_ground else y0
		(_doors_s[_door_style] as Array).append(Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(m.x, dy, m.y) + Vector3(out.x, 0, out.y) * 0.05))
	return [m, out]


func _hash01(id: int, salt: int) -> float:
	return float(absi(hash(id * 31 + salt)) % 1000) / 1000.0


const PLASTER_COLS := [Color(0.9, 0.87, 0.78), Color(0.86, 0.8, 0.64), Color(0.8, 0.82, 0.8), Color(0.93, 0.88, 0.74),
	Color(0.78, 0.68, 0.56), Color(0.85, 0.78, 0.7)]
const BRICK_COLS := [Color(0.6, 0.27, 0.18), Color(0.7, 0.42, 0.28), Color(0.55, 0.32, 0.24), Color(0.8, 0.68, 0.5)]
const WOOD_COLS := [Color(0.62, 0.17, 0.12), Color(0.88, 0.76, 0.44), Color(0.92, 0.91, 0.86), Color(0.5, 0.36, 0.24),
	Color(0.6, 0.68, 0.7), Color(0.82, 0.6, 0.34), Color(0.94, 0.9, 0.76)]
const AMMA_ID := 828152690  # Ämmäkosken voimalaitos (_build_amma_voimala)
const MANTA_ID := 706967894  # Mantan Grillin pääpiste, Sudenpolku 15 (_build_manta)
const CUSTOM := [STATION_ID, CHURCH_ID, RAATIHUONE_ID, LINNA_ID, BUS_ID, ORTODOKSI_ID, AMMA_ID, MANTA_ID]


## Kattojen värit ortokuvasta (tools/kartta/kajaani_katot.py -> katot.json: {"katot": {id: [r, g, b]}}); ilman
## tiedostoa arvottu väri kuten ennen.
const ROOFS_PATH := "res://assets/kajaani/katot.json"


func _load_roof_colors() -> Dictionary:
	if not FileAccess.file_exists(ROOFS_PATH):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOFS_PATH))
	return (d as Dictionary).get("katot", {}) if d is Dictionary else {}


func _build_buildings() -> void:
	var roof_cols := _load_roof_colors()
	_walls = SurfaceTool.new()
	_walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	_walls.set_smooth_group(-1)  # tasainen normaali: seinien kulmat eivät pyöristy
	_walls.set_uv(Vector2.ZERO)
	_roofs = SurfaceTool.new()
	_roofs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_roofs.set_smooth_group(-1)
	var gr := grid_rect().grow(-6.0)
	for bd: Dictionary in data.buildings:
		await _henki("talot")
		var id := int(bd.id)
		var pts := _pts(bd.pts)
		if pts.size() < 3 or id in CUSTOM:
			continue
		if BUILDING_LOOKS.get(id, {}).has("viisto"):
			pts = _chamfer(pts, BUILDING_LOOKS[id].viisto)
		var ok := true
		for q in pts:
			if not gr.has_point(q):
				ok = false
		if not ok:
			continue
		var area := absf(_poly_area(pts))
		if area < 6.0:
			continue
		var cen := Vector2.ZERO
		for q in pts:
			cen += q
		cen /= pts.size()
		var base := INF
		var hi := -INF
		for q in pts:
			var hq := h(q.x, q.y)
			base = minf(base, hq)
			hi = maxf(hi, hq)
		base -= 0.25
		var type: String = bd.type
		var core := cen.distance_to(TORI) < 520.0
		var sid := int(bd.get("tyyli", id))  # jaetun talon osa (kartta.json "tyyli"): väri ja tyyli koko talolta
		var r0 := _hash01(sid, 1)
		var r1 := _hash01(sid, 2)
		var levels := int(float(bd.levels))
		if levels <= 0:
			match type:
				"apartments", "residential":
					levels = 3 + int(r0 * 3.0) if core else 2 + int(r0 * 3.0)
				"detached", "house", "semidetached_house":
					levels = 1 + int(r0 * 1.6)
				"commercial", "retail", "office", "public", "civic":
					levels = 2 + int(r0 * 2.0) if core else 1 + int(r0 * 2.0)
				"school", "hospital", "university":
					levels = 2 + int(r0 * 2.0)
				"industrial", "warehouse", "sports_hall", "fire_station":
					levels = 1
				"garage", "garages", "shed", "roof", "carport", "kiosk":
					levels = 1
				_:
					if area < 90.0:
						levels = 1
					elif area < 260.0:
						levels = 1 + int(r0 * 1.8)
					elif core:
						levels = 3 + int(r0 * 2.5)
					else:
						levels = 2 + int(r0 * 2.0)
		levels = clampi(levels, 1, 9)
		var lk: Dictionary = BUILDING_LOOKS.get(id, {})
		levels = int(lk.get("levels", levels))
		# Laserkeilauksen räystäs- ja harjakorkeus (N2000, tools/kartta/kajaani.py laser_heights): seinä räystääseen,
		# kerrosluku ja kerroskorkeus siitä, kattotyyppi ja harjan suunta laserista. Kuva ennen laseria: kuvista tutkitulla
		# talolla (BUILDING_LOOKS) kerrosluku ja katto tulevat kuvasta; laserista vain seinän korkeus, jos se sopii kuvan
		# kerroksiin (alle 1,6 kerroksen ero; ylimääräinen korkeus on ikkunatonta otsaa, esim. Valjuksen profiilipelti).
		# Isompi ero = laser on toisesta osasta tai myöhemmästä talosta, ja korkeus lasketaan kuvan kerroksista.
		var ez := float(bd.get("ez", 0.0))
		var gmean := 0.0
		for q in pts:
			gmean += h(q.x, q.y)
		gmean /= pts.size()
		var laser := ez > gmean + 2.0
		if lk.has("korkeus"):  # räystään korkeus kuvasta: laser on puista, toisesta osasta tai myöhemmästä talosta
			laser = false
		var lv_f := (ez - gmean - 0.3) / 3.1
		# "otsa": kuvan kerrosten yllä korkea ikkunaton otsa (Valjuksen profiilipelti), joten laserkorkeus pidetään.
		if laser and lk.has("levels") and absf(lv_f - float(lk.levels)) > 1.6 and not bool(lk.get("otsa", false)):
			laser = false
		if laser and not lk.has("levels"):
			levels = clampi(int(round(lv_f)), 1, 12)
		var obb0 := _obb(pts)
		var osz: Vector2 = obb0.size
		var rect_ok := absf(area - osz.x * osz.y) < osz.x * osz.y * 0.18
		var lroof := str(bd.get("lroof", "flat")) if laser else ""
		var rise_l := clampf(float(bd.get("rz", ez)) - ez, 0.6, 9.0) if laser else 0.0
		var top_l := ez
		if laser and lroof == "flat":
			top_l = ez - 0.5  # tasakaton reunalista nousee 0,6 m seinän yli
		elif laser and not rect_ok and lroof != "unknown" and not lk.get("hip", false):  # kuvan auma: _hip_any räystäältä
			top_l = ez + rise_l * 0.5  # monimuotoinen pohja: harjakaton sijaan tasakatto puolivälin korkeudella
			lroof = "flat"
		var small := type in ["garage", "garages", "shed", "roof", "carport"] or area < 40.0
		var storey := 2.4 if small else (3.0 if levels > 1 else 3.2)
		if type in ["industrial", "warehouse", "sports_hall"]:
			storey = 6.0
		var wall_h := storey * levels + 0.3 + (hi - base - 0.25)
		var top := base + wall_h
		if laser:
			top = maxf(top_l, base + 2.2)
			wall_h = top - base
			storey = clampf((top - gmean - 0.4) / levels, 2.4, 4.2 if bool(lk.get("otsa", false)) else 6.0)
		# Kuvan mitat: "korkeus" räystään korkeus maasta, "sokkeli" korkea sokkeli alimpien ikkunoiden alla (m).
		var sokkeli := float(lk.get("sokkeli", 0.0))
		# "sokkeli_ikkunat": alin ikkunarivi on sokkelin sisällä (Satamakatu 2: kerros graniittisokkelissa); sokkelin
		# korkeus jää "sokkeli"-arvoksi, mutta ikkunat ja kerrokset alkavat 0,3 m lattiasta.
		var sok_top := sokkeli
		if bool(lk.get("sokkeli_ikkunat", false)):
			sokkeli = 0.3
		if lk.has("korkeus"):
			top = gmean + float(lk.korkeus)
			wall_h = top - base
		if lk.has("korkeus") or sokkeli > 0.0:
			storey = clampf((top - gmean - 0.4 - sokkeli) / levels, 2.4, 6.0)
		# Lattiataso rinteessä (laservertailu 2026: maasto on laserin maanpinnan mukainen, mutta 392 taloa näytti
		# hautautuneelta, koska ikkunarivit ja ovi alkoivat alimmasta nurkasta ja jäivät ylärinteen puolella maan alle).
		# Laserin tai kuvan räystäällä lattia ylimmän nurkan maahan, jos kerrokset (vähintään 2,6 m) mahtuvat räystään
		# alle, muuten niin ylös kuin mahtuu; arvotun korkeuden talo mitattiin jo ylimmästä nurkasta (top = hi + kerrokset).
		# Alarinteen paljas seinä saa kellaririvit ja maan alle jäävät ikkunat jäävät pois (_windows).
		var floor_y := hi
		if laser or lk.has("korkeus"):
			floor_y = clampf(minf(hi, top - 0.4 - sokkeli - levels * 2.6), base + 0.25, hi)
			storey = clampf((top - floor_y - 0.4 - sokkeli) / levels, 2.4, 6.0)
		var house := type in ["detached", "house", "semidetached_house"] or (type == "yes" and area < 260.0 and not core) \
				or (small and type != "roof")
		var gable := (house or (levels <= 2 and area < 350.0 and r1 < 0.55)) and not type in ["commercial", "retail"]
		var hip := levels >= 2 and r0 < 0.4
		if laser and lroof != "unknown":  # unknown: katto ei erottunut laserista, vain räystäs
			gable = lroof != "flat"
			hip = lroof == "hip"
		var col: Color
		var kind := PLASTER
		if house:
			col = WOOD_COLS[int(r1 * WOOD_COLS.size()) % WOOD_COLS.size()]
			kind = WOOD if not small else BOARD
		elif type in ["industrial", "warehouse"]:
			col = [Color(0.66, 0.66, 0.64), Color(0.55, 0.6, 0.62), Color(0.72, 0.68, 0.6)][int(r1 * 3.0) % 3]
			kind = CONCRETE
		elif r1 < 0.3:
			col = BRICK_COLS[int(r0 * BRICK_COLS.size()) % BRICK_COLS.size()]
			kind = BRICK
		elif r1 < 0.45 and levels >= 4:
			col = Color(0.78, 0.77, 0.74)
			kind = CONCRETE  # 60–70-luvun elementtitalo
		else:
			col = PLASTER_COLS[int(r0 * PLASTER_COLS.size()) % PLASTER_COLS.size()]
		if lk.has("col"):
			col = lk.col
		if lk.has("kind"):
			kind = lk.kind
		if lk.has("flat"):  # kuva ennen laseria
			gable = not bool(lk.flat)
			hip = gable and bool(lk.get("hip", false))
		if type == "roof":
			# Katos: pylväät ja kevyt kate.
			for q in pts:
				B.mesh(self, B.cyl(0.08, 0.08, 2.6, 6), Vector3(q.x, base + 1.55, q.y), Color(0.5, 0.5, 0.52))
			_flat_roof(pts, base + 2.85, Color(0.4, 0.42, 0.44))
			continue
		_bld_polys.append(pts)
		_bld_ids.append(id)
		_prism(pts, base, top, col, kind, storey if levels > 1 else 0.0)
		# Vaihtelu talon tunnisteesta (ei satunnaisesti: sama talo näyttää aina samalta): ikkunan muoto ja jako
		# rakennustavan mukaan, puitteiden ja oven väri, parvekkeet 60–70-luvun kerrostaloihin.
		var r2 := _hash01(sid, 3)
		var r3 := _hash01(sid, 4)
		var win := Vector2(0.7, 0.7) if small else Vector2(1.0, 1.0)
		var gap := 1.0
		if house:
			win = Vector2(0.85, 0.95) if not small else win
			gap = lerpf(1.0, 1.5, r2)
		elif kind == CONCRETE and levels >= 3:
			win = Vector2(1.55, 1.0)  # elementtitalon leveät ikkunat
			gap = lerpf(0.85, 1.05, r2)
		elif kind == BRICK:
			win = Vector2(1.0, 1.1)
			gap = lerpf(0.9, 1.3, r2)
		elif not small:
			win = Vector2(lerpf(0.85, 1.25, r2), lerpf(1.0, 1.2, r3))  # rapattu: kapeat korkeat tai leveät
			gap = lerpf(0.85, 1.35, r3)
		_style = 0 if r3 < 0.55 or house else (1 if r3 < 0.85 else 2)
		_door_style = int(r2 * 3.0) % 3
		# Kuvasta: "win" ikkunan koko (leveys, korkeus kertoimina), "gap" ikkunaväli, "frame" puitteiden väri (FRAME_COLS).
		win = lk.get("win", win)
		gap = float(lk.get("gap", gap))
		_style = int(lk.get("frame", _style))
		var door: Array = _door_for(pts, base + 0.25, bool(lk.get("ovet", true)), true)  # "ovet": false = omat ovet (teatteri)
		var dm: Vector2 = door[0]
		var dout: Vector2 = door[1]
		var shop: bool = core and not house and levels >= 2 and type in ["yes", "commercial", "retail", "apartments", "office"] \
				and float(nearest_street(dm + dout * 1.0, true)[2]) < 12.0
		shop = bool(lk.get("shop", shop))
		_skip_win = _teatteri_ovet(pts) if id == -611 else PackedVector2Array()
		_skip_edges = lk.get("umpiseina", [])
		_shop_dirs = lk.get("naytto", [])
		if not lk.is_empty():
			_bld_info[id] = {"pts": pts, "base": base, "top": top, "y0": floor_y + sokkeli, "sok_y": floor_y + sok_top, "storey": storey,
				"levels": mini(int(lk.get("win_levels", levels)), levels), "win": win, "gap": gap, "shop": shop, "door": door[0]}
		_win_push_below = floor_y + sok_top if bool(lk.get("sokkeli_ikkunat", false)) and lk.has("sokkeli_col") else -INF
		_win_push = 0.16
		_cellar_storey = float(lk.get("kellari", 0.0))
		_cellar_win = float(lk.get("kellari_ikkuna", 0.0))
		_windows(pts, floor_y + sokkeli, mini(int(lk.get("win_levels", levels)), levels), storey, shop, door[0], win, int(lk.get("awn", absi(sid) % 4)),
			float(lk.get("awn_y", 3.05)), gap)
		_win_push_below = -INF
		_cellar_storey = 0.0
		_cellar_win = 0.0
		_shop_dirs = []
		# Lähteiden mukaan mallinnetut talot (BUILDING_LOOKS) eivät saa arvottuja parvekkeita eikä aumakattoa.
		if lk.is_empty() and not house and not shop and not small and levels >= 3 and type in ["apartments", "residential", "yes"] and r2 < 0.6:
			_balconies(pts, floor_y, levels, storey, dout, int(r3 * 3.0) % 3)
		var roof_col: Color = [Color(0.2, 0.2, 0.22), Color(0.45, 0.15, 0.1), Color(0.3, 0.31, 0.33), Color(0.24, 0.3, 0.26),
			Color(0.55, 0.22, 0.13), Color(0.34, 0.22, 0.15)][int(r0 * 6.0) % 6]
		var flat_col := Color(0.24, 0.24, 0.25)
		if roof_cols.has(str(id)):
			var rc: Array = roof_cols[str(id)]
			roof_col = Color(float(rc[0]), float(rc[1]), float(rc[2]))
			# Ortokuvan taivaanvalo sinertää harmaat ja varjoiset katot (kajaani_katot.py): vähäkylläinen sininen harmaaksi,
			# selvä sininen pelti jää.
			if roof_col.h > 0.5 and roof_col.h < 0.72 and roof_col.s < 0.45:
				var lum := roof_col.get_luminance()
				roof_col = Color(lum, lum, lum).lerp(roof_col, 0.15)
			flat_col = roof_col
		if lk.has("roof"):  # kuvan 90-luvun katto (ortokuva on myöhemmästä uusitusta katosta)
			roof_col = lk.roof
			flat_col = lk.roof
		# Keskustan vanhemmat 3–4-kerroksiset (1920–50-l.) saavat loivan aumakaton tasakaton sijaan.
		# Ei laserin tasakatolle: arvonta vain, jos laser ei kerro kattoa.
		if lk.is_empty() and not gable and not shop and kind != CONCRETE and levels <= 4 and r1 > 0.6 and (not laser or lroof == "unknown"):
			var obb2 := _obb(pts)
			var sz2: Vector2 = obb2.size
			if absf(area - sz2.x * sz2.y) < sz2.x * sz2.y * 0.12 and sz2.y < 26.0:
				_gable(obb2, top, clampf(sz2.y * 0.22, 1.2, 3.5), roof_col, col, kind, SEAM_ROOF, true)
				if FACADE_SIGNS.has(id):
					for spec: Dictionary in FACADE_SIGNS[id]:
						_facade_sign(pts, door, floor_y - 0.25, top, spec)
				elif SIGNS.has(id):
					_sign_on(door, floor_y - 0.25, top, SIGNS[id])
				continue
		if gable:
			var obb := obb0
			var sz: Vector2 = obb.size
			var rise := clampf(sz.y * 0.32, 1.0, 4.5)
			if laser and lroof == "unknown":
				rise = clampf(rise_l, 1.0, 4.5)
			elif laser and lroof != "flat":
				rise = rise_l
				if int(bd.get("lridge", 0)) == 1:
					# Harja lyhyen sivun suuntaan: kehys käännetään 90° (kierto, ei peilaus, joten pinnat eivät käänny).
					obb = {"center": obb0.center, "size": Vector2(sz.y, sz.x), "angle": float(obb0.angle) + PI / 2.0,
						"ax": obb0.ay, "ay": -(obb0.ax as Vector2)}
			rise = float(lk.get("rise", rise))  # kuvan harjakorkeus (laserin lape mitataan räystään yläpuolelta)
			if rect_ok:
				_gable(obb, top, rise, roof_col, col, kind, SEAM_ROOF if r1 < 0.7 else TILE_ROOF, hip)
			elif not (hip and lk.has("hip") and _hip_any(pts, top, float(lk.get("lape", 4.0)), rise, roof_col)):
				_flat_roof(pts, top, roof_col.darkened(0.2))
		else:
			if Geometry2D.triangulate_polygon(pts).is_empty():
				continue
			_flat_roof(pts, top + 0.05, flat_col)
			_parapet(pts, top, col, kind)
		if lk.has("kuisti"):
			_kuisti(pts, base, lk.kuisti, col, kind, roof_col)
		if lk.has("kuisti2"):
			_kuisti(pts, base, lk.kuisti2, col, kind, roof_col)
		if int(lk.get("liput", 0)) > 0:
			# Lipputangot kattoreunalla kadun puoleisen pisimmän seinän mitalla (Kauppakatu 30:n kuvat 2003–2019).
			var le := _edge_facing(pts, "Kauppakatu")
			if not le.is_empty():
				var lm: Vector2 = le[0]
				var lo: Vector2 = le[1]
				var la := lo.orthogonal()
				var nl := int(lk.liput)
				for k in nl:
					var q := lm + la * ((k - (nl - 1) / 2.0) * float(le[2]) * 0.8 / maxf(nl - 1, 1)) - lo * 0.4
					B.mesh(self, B.cyl(0.04, 0.05, 6.0, 6), Vector3(q.x, top + 3.0, q.y), Color(0.92, 0.92, 0.9))
		if bool(lk.get("piippu", false)):
			# Tiilipiippu harjalla neljänneksen päässä päädystä (leipomon kuva).
			var ob: Dictionary = obb0
			var pc: Vector2 = (ob.center as Vector2) + (ob.ax as Vector2) * ((ob.size as Vector2).x * 0.22)
			var py := roof_y(pc, top + (rise_l if laser else 1.5)) + 1.0  # katon todellinen korkeus (ei leiju)
			B.mesh(self, B.boxm(Vector3(0.9, py - top + 0.5, 1.1)), Vector3(pc.x, (top - 0.5 + py) / 2.0, pc.y), Color(0.55, 0.3, 0.24),
				Vector3(0, rad_to_deg(-float(ob.angle)), 0))
			B.mesh(self, B.boxm(Vector3(1.05, 0.15, 1.25)), Vector3(pc.x, py, pc.y), Color(0.45, 0.44, 0.42), Vector3(0, rad_to_deg(-float(ob.angle)), 0))
		if FACADE_SIGNS.has(id):
			for spec: Dictionary in FACADE_SIGNS[id]:
				_facade_sign(pts, door, floor_y - 0.25, top, spec)
		elif SIGNS.has(id):
			_sign_on(door, floor_y - 0.25, top, SIGNS[id])
	_finish_buildings()
	_build_details()


## Liiketalojen markiisit (musta, punavalkoinen raita, vihreä, sininen) näyteikkunoiden yllä 1989 kuvien mukaan.
## Liikkeiden kyltit vain taloihin, joiden liike on lähteistä varmistettu (FACADE_SIGNS); arvattuja paikkoja ei ole.
const AWNINGS := [[Color(0.08, 0.08, 0.09), Color(0.08, 0.08, 0.09)], [Color(0.75, 0.1, 0.1), Color(0.96, 0.96, 0.94)],
	[Color(0.12, 0.4, 0.22), Color(0.12, 0.4, 0.22)], [Color(0.15, 0.25, 0.55), Color(0.92, 0.92, 0.9)]]
func _sign_on(door: Array, base: float, top: float, spec: Array) -> void:
	var plate := B.sign_plate(self, spec[0], spec[1], spec[2], 0.6, 110)  # luettava kadun toiselta puolelta
	var m: Vector2 = door[0]
	var out: Vector2 = door[1]
	plate.position = Vector3(m.x, minf(base + 3.6, top - 0.6), m.y) + Vector3(out.x, 0, out.y) * Kyltit.seinasta(plate)
	plate.rotation.y = atan2(out.x, out.y)
	_lift_over_awnings(plate, out, top)
	_vaista_ikkunat(plate, top)


## Seinäkyltti markiisin yläpuolelle: markiisi nousee seinällä noin 0,27 m keskikohtaansa ylemmäs ja kallistuu kadulle,
## joten samalla seinällä sen kohdalla oleva kyltti, jonka alareuna on markiisin yläreunan alapuolella, jäi osin sen taakse
## (Seurahuone ja Rosis Club; --scene=kajaani_mopovideo --mv=kyltit). Ei räystään yli.
func _lift_over_awnings(plate: Node3D, out: Vector2, top: float) -> void:
	var hh := float(plate.get_meta("height"))
	var ww := float(plate.get_meta("width"))
	var p := plate.position
	var need := -INF
	for arr: Array in _awnings:
		for xf: Transform3D in arr:
			var o3: Vector3 = xf.basis * Vector3(0, 0, 1)
			var ao := Vector2(o3.x, o3.z).normalized()
			if ao.dot(out) < 0.9:
				continue
			var rel := Vector2(p.x - xf.origin.x, p.z - xf.origin.z)
			var depth := rel.dot(ao)
			# Reilusti markiisin alla oleva kyltti (Valjuksen APTEEKKI 1. kerroksessa, markiisit 2. kerroksessa) jää paikalleen.
			if absf(rel.dot(ao.orthogonal())) < 1.5 + ww / 2.0 and depth < 0.0 and depth > -1.2 and p.y + hh / 2.0 > (xf * Vector3(0, -0.27, 0.68)).y:
				need = maxf(need, (xf * Vector3(0, 0.02, -0.675)).y + 0.1 + hh / 2.0)
	if need > p.y:
		plate.position.y = minf(need, maxf(top - hh / 2.0 - 0.05, p.y))


## Julkisivun kyltti pystysuunnassa irti ikkunoista, vesipelleistä ja ovilipasta (enintään 1,2 m kuvan mukaisesta paikasta): ikkunalauta
## kulki tekstin läpi (Kino Kalevala). Ei siirrä, jos vapaata kohtaa ei ole.
func _vaista_ikkunat(plate: Node3D, top: float, vara := Vector2(0.0, 1.2), sivut := Vector2(-50.0, 50.0)) -> bool:
	var e: Array[Rect2] = []
	Kyltit.esteet(plate, _win_frames, Rect2(-0.6, -0.72, 1.2, 1.38), e)
	Kyltit.esteet(plate, _shop_frames, Rect2(-1.55, -1.3, 3.1, 2.6), e)
	for tyyli: Array in _doors_s:
		var ovet: Array[Transform3D] = []
		ovet.assign(tyyli)
		Kyltit.esteet(plate, ovet, Rect2(-0.9, -0.3, 1.8, 3.05), e)
	# Markiisit helmasta seinän yläreunaan: ikkunaa väistävä kyltti ei saa painua takaisin markiisin taakse.
	for arr: Array in _awnings:
		var kankaat: Array[Transform3D] = []
		for xf: Transform3D in arr:
			var o3 := Vector3(xf.basis.z.x, 0, xf.basis.z.z).normalized()
			kankaat.append(Transform3D(Basis(Vector3.UP, atan2(o3.x, o3.z)), xf.origin - o3 * 0.62))
		Kyltit.esteet(plate, kankaat, Rect2(-1.5, -0.52, 3.0, 0.8), e)
	var y0 := plate.position.y
	var ok := false
	for k: float in [1.0, 0.9, 0.8, 0.7, 0.6]:  # liian korkea väliin: pienempi kyltti
		if k < 1.0:
			Kyltit.skaalaa(plate, k)
		ok = Kyltit.vaista(plate, e, Rect2(sivut.x, -10.0, sivut.y - sivut.x, 10.0 + top - 0.05 - y0), vara)
		if ok:
			break
	if not ok:
		Kyltit.skaalaa(plate, 1.0)
	if B.diag() and (not ok or absf(plate.position.y - y0) > 0.01):
		print("KYLTTI seinällä %s: %s, siirto %.2f" % [str(plate.get_meta("kyltti", "irtokirjaimet")).replace("\n", " / "), "ok" if ok else "EI VAPAATA KOHTAA", plate.position.y - y0])
		if not ok:
			print("  koko %.2f x %.2f, esteet %s" % [plate.get_meta("width"), plate.get_meta("height"), e.filter(func(q: Rect2) -> bool: return absf(q.get_center().x) < 4.0 and absf(q.get_center().y) < 3.0)])
	return ok


## Seinä, jonka edessä on katu nimeltä street (pisin sellainen): [keskipiste, ulos, pituus], tyhjä jos ei löydy.
## min_len: lyhyemmät seinät ohi (lovikkaassa pohjassa kadun puolen 2-3 m nurkkapätkä voi olla kadua lähinnä; Domino).
func _edge_facing(pts: PackedVector2Array, street: String, min_len := 3.0) -> Array:
	var best: Array = []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var L := a.distance_to(b)
		if L < min_len:
			continue
		var out := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
			out = -out
		var ns: Array = nearest_street((a + b) / 2.0 + out * 2.0, false)
		var ns_car: Array = nearest_street((a + b) / 2.0 + out * 2.0, true)
		if (ns[1] == street and float(ns[2]) < 25.0) or (ns_car[1] == street and float(ns_car[2]) < 25.0):
			# Lähin seinä (pituus painaa vähän): kapeassa talossa myös takaseinä on 25 m sisällä (Välikatu 7).
			var dist := minf(float(ns[2]) if ns[1] == street else INF, float(ns_car[2]) if ns_car[1] == street else INF)
			var score := dist - 0.15 * L
			if best.is_empty() or score < float(best[3]):
				best = [(a + b) / 2.0, out, L, score]
	return best


## Lasiovi puitteissa seinän pintaan (leveys puitteineen). otsa = [pohjaväri, raidan väri]: nauha oven yllä.
func _facade_door(at: Vector2, out: Vector2, w: float, kehys: Color, otsa: Array) -> void:
	var dy := h(at.x, at.y)
	var dyaw := rad_to_deg(atan2(out.x, out.y))
	var o3 := Vector3(out.x, 0, out.y)
	B.mesh(self, B.boxm(Vector3(w, 2.25, 0.08)), Vector3(at.x, dy + 1.125, at.y) + o3 * 0.05, kehys, Vector3(0, dyaw, 0))
	B.mesh(self, B.boxm(Vector3(w - 0.3, 1.9, 0.09)), Vector3(at.x, dy + 1.1, at.y) + o3 * 0.05, Color(0.2, 0.26, 0.3), Vector3(0, dyaw, 0))
	B.mesh(self, B.boxm(Vector3(0.04, 0.3, 0.05)), Vector3(at.x, dy + 1.1, at.y) + o3 * 0.12 + Vector3(out.y, 0, -out.x) * (w / 2.0 - 0.24),
		Color(0.75, 0.75, 0.72), Vector3(0, dyaw, 0))  # vedin
	if otsa.size() >= 2:
		B.mesh(self, B.boxm(Vector3(w + 0.5, 0.36, 0.1)), Vector3(at.x, dy + 2.45, at.y) + o3 * 0.05, otsa[0], Vector3(0, dyaw, 0))
		B.mesh(self, B.boxm(Vector3(w + 0.5, 0.1, 0.11)), Vector3(at.x, dy + 2.45, at.y) + o3 * 0.05, otsa[1], Vector3(0, dyaw, 0))


## Poistaa saman seinän näyteikkunat (kehys tai lasi), jotka osuisivat oven (1,3 m) päälle. Palauttaa poistettujen määrän.
func _drop_shop_window(arr: Array[Transform3D], door_at: Vector2, out: Vector2) -> int:
	var n := 0
	for k in range(arr.size() - 1, -1, -1):
		var o := arr[k].origin
		if arr[k].basis.z.dot(Vector3(out.x, 0, out.y)) > 0.9 and Vector2(o.x, o.z).distance_to(door_at) < 2.2:
			arr.remove_at(k)
			n += 1
	return n


## Julkisivun kyltti FACADE_SIGNS-määrityksen mukaan (ks. vakion kommentti).
func _facade_sign(pts: PackedVector2Array, door: Array, base: float, top: float, spec: Dictionary) -> void:
	var m: Vector2 = door[0]
	var out: Vector2 = door[1]
	var span := 3.0  # seinän pituus, jolle kyltti siirtoineen mahtuu
	if spec.has("katu"):
		var e := _edge_facing(pts, spec.katu, 2.0 * absf(float(spec.get("x", 0.0))) + 3.0)
		if e.is_empty():
			e = _edge_facing(pts, spec.katu)
		if not e.is_empty():
			m = e[0]
			out = e[1]
			span = float(e[2])
	if spec.has("suunta"):  # seinä ilmansuunnan mukaan, kun edessä ei ole katua (Kainuun Sanomien torin puoli)
		var es := _edge_toward(pts, spec.suunta)
		if not es.is_empty():
			m = es[0]
			out = es[1]
	var along := out.orthogonal()
	# Siirto seinän sisään (ennen kyltti saattoi jäädä lyhyen seinän ohi ilmaan).
	var shift := clampf(float(spec.get("x", 0.0)), -maxf(span / 2.0 - 1.5, 0.0), maxf(span / 2.0 - 1.5, 0.0)) \
		if spec.has("katu") and not bool(spec.get("vapaa", false)) else float(spec.get("x", 0.0))
	m += along * shift + out * float(spec.get("ulos", 0.0))  # "ulos": kuistin friisiin
	if spec.has("spot"):  # E-paikka kyltin alle kadulle (esim. Kino Kalevalan lippuluukku, main.gd _on_kajaani_acted)
		var dm := m + along * float(spec.get("ovi_x", 0.0))  # "ovi_x": ovi kyltin vieressä, ei alla (kyltti oven pielessä)
		var sq := dm + out * 2.0
		spots[spec.spot] = [Vector3(sq.x, h(sq.x, sq.y), sq.y), spec.get("spot_text", ""), 2.6]
		set_meta("spot_out_" + str(spec.spot), Vector3(out.x, 0, out.y))  # testikuvat: seinästä ulos
		# Näyteikkuna pois oven kohdalta: ovi on umpiseinässä ikkunoiden välissä, ei keskellä lasia.
		var pois := _drop_shop_window(_shop_frames, dm, out) + _drop_shop_window(_shop_glass, dm, out)
		if B.diag():
			print("KAJAANI ovi %s: näyteikkunan osia pois %d, seinä %.1f m, siirto %.2f" % [spec.spot, pois, span, shift])
		# Ovi (lasiovi puitteissa, oletus tumma; "ovi_vari" kehyksen väri, "ovi_otsa" [pohja, raita] nauha oven yllä).
		_facade_door(dm, out, 1.3, spec.get("ovi_vari", Color(0.18, 0.17, 0.16)), spec.get("ovi_otsa", []))
	match str(spec.get("style", "")):
		"ovi":  # pelkkä ovi ilman E-paikkaa (esim. parturin ovi): näyteikkuna pois kohdalta
			_drop_shop_window(_shop_frames, m, out)
			_drop_shop_window(_shop_glass, m, out)
			_facade_door(m, out, float(spec.get("leveys", 1.0)), spec.get("ovi_vari", Color(0.18, 0.17, 0.16)), spec.get("ovi_otsa", []))
			return
		"ikkuna":  # näyteikkuna määrättyyn kohtaan ("leveys" m), kun ovien väliin ei jää tasajaon ikkunaa
			var kb := Basis(Vector3.UP, atan2(out.x, out.y)) * Basis.from_scale(Vector3(float(spec.get("leveys", 2.2)) / 3.1, 1.0, 1.0))
			var kp := Vector3(m.x, base + 0.25 + 1.4, m.y) + Vector3(out.x, 0, out.y) * 0.04
			_shop_frames.append(Transform3D(kb, kp))
			_shop_glass.append(Transform3D(kb, kp + Vector3(out.x, 0, out.y) * 0.02))
			return
		"lasiruudukko":
			# Yläkerran lasiseinä betoniruudukossa koko seinän leveydeltä (City Bingo 1989): ruskeaksi sävytetty lasi
			# kolmena päällekkäisenä ruutuna, kapeat betonipilarit ruutujen välissä, palkit ala- ja yläreunassa ja
			# ohut ulkoneva räystäslaatta. "y" lasin alareuna, "ylavara" väli katon reunaan, "ruutu" pilarijako (m).
			var y0g := base + float(spec.get("y", 3.4))
			var y1g := top - float(spec.get("ylavara", 0.45))
			var nb := maxi(1, roundi(span / float(spec.get("ruutu", 2.4))))
			var bw := span / nb
			var o3 := Vector3(out.x, 0, out.y)
			var a3 := Vector3(along.x, 0, along.y)
			var gdeg := rad_to_deg(atan2(out.x, out.y))
			var gm := StandardMaterial3D.new()
			gm.albedo_color = spec.bg
			gm.roughness = 0.12
			gm.metallic = 0.55
			var c0 := Vector3(m.x, 0, m.y)
			var gh := y1g - y0g
			for k in nb:
				var cx := c0 + a3 * (-span / 2.0 + bw * (k + 0.5))
				var gl := B.mesh(self, B.boxm(Vector3(bw - 0.26, gh, 0.06)), cx + Vector3(0, y0g + gh / 2.0, 0) + o3 * 0.03, spec.bg, Vector3(0, gdeg, 0))
				gl.material_override = gm
				for t in [1, 2]:
					B.mesh(self, B.boxm(Vector3(bw - 0.26, 0.07, 0.1)), cx + Vector3(0, y0g + gh * t / 3.0, 0) + o3 * 0.04, spec.fg, Vector3(0, gdeg, 0))
			for k in nb + 1:
				var px := c0 + a3 * clampf(-span / 2.0 + bw * k, -span / 2.0 + 0.13, span / 2.0 - 0.13)
				B.mesh(self, B.boxm(Vector3(0.26, gh + 0.3, 0.16)), px + Vector3(0, y0g + gh / 2.0, 0) + o3 * 0.05, spec.fg, Vector3(0, gdeg, 0))
			for by: float in [y0g - 0.1, y1g + 0.1]:
				B.mesh(self, B.boxm(Vector3(span, 0.2, 0.16)), c0 + Vector3(0, by, 0) + o3 * 0.05, spec.fg, Vector3(0, gdeg, 0))
			B.mesh(self, B.boxm(Vector3(span + 0.5, 0.14, 0.7)), c0 + Vector3(0, top + 0.03, 0) + o3 * 0.15, Color(spec.fg).lightened(0.15), Vector3(0, gdeg, 0))
			return
	var yaw := atan2(out.x, out.y)
	var reuna: Color = spec.get("reuna", Color.WHITE)  # reunus; seinän värinen = kirjaimet suoraan friisissä
	match str(spec.get("style", "lauta")):
		"pysty":
			# Pystykyltti seinästä ulospäin: kirjaimet allekkain, molemmin puolin luettava, kiinnikkeet seinään.
			var vt := "\n".join(str(spec.text).split(""))
			var plate := _kyltti_tyyppi(vt, spec, 0.32, 56, reuna, true)
			var hgt: float = plate.get_meta("height")
			var y := clampf(base + float(spec.get("y", 3.0 + hgt / 2.0)), base + 2.6 + hgt / 2.0, top - hgt / 2.0 - 0.2)
			plate.position = Vector3(m.x, y, m.y) + Vector3(out.x, 0, out.y) * 0.55
			plate.rotation.y = yaw + PI / 2.0
			for dy: float in [-hgt * 0.35, hgt * 0.35]:
				B.mesh(self, B.boxm(Vector3(0.05, 0.05, 0.5)), Vector3(m.x, y + dy, m.y) + Vector3(out.x, 0, out.y) * 0.25, Color(0.3, 0.3, 0.32),
					Vector3(0, rad_to_deg(yaw), 0))
		"katto":
			# Iso kyltti räystäällä tukijaloilla (kuten 1989 kuvan VALJUS).
			var plate2 := _kyltti_tyyppi(spec.text, spec, float(spec.get("koko", 1.1)), int(spec.get("font", 190)), reuna, true)
			var h2: float = plate2.get_meta("height")
			# Tasakatolla on reunakaide (_parapet: 0,6 m, kansi 0,25 m seinälinjan molemmin puolin): kyltti jalkoineen sen päälle.
			var tasa: bool = _roof_shapes.any(func(r: Dictionary) -> bool: return r.t == "f" and r.pts == pts)
			var y2 := top + (0.6 if tasa else 0.0)
			plate2.position = Vector3(m.x, y2 + 0.3 + h2 / 2.0, m.y) + Vector3(out.x, 0, out.y) * 0.1
			plate2.rotation.y = yaw
			var w2: float = plate2.get_meta("width")
			for sx: float in [-0.4, 0.4]:
				var lp := m + along * (w2 * sx)
				B.mesh(self, B.boxm(Vector3(0.08, 0.5, 0.08)), Vector3(lp.x, y2 + 0.1, lp.y) + Vector3(out.x, 0, out.y) * 0.1, Color(0.3, 0.3, 0.32))  # suoraan mainoksen alla
		"markiisi":
			# Nimi painettuna markiisien etuhelmaan (Valjus 1989: toisen kerroksen markiisit). "leveys" = alue kohdan ympärillä (m).
			for arr: Array in _awnings:
				for xf: Transform3D in arr:
					var ao := Vector2(xf.basis.z.x, xf.basis.z.z).normalized()
					var rel := Vector2(xf.origin.x - m.x, xf.origin.z - m.y)
					if ao.dot(out) < 0.9 or absf(rel.dot(out)) > 1.2 or absf(rel.dot(along)) > float(spec.get("leveys", 3.0)) / 2.0:
						continue
					var helma := Node3D.new()
					helma.position = xf * Vector3(0, -0.12, 0.68) + Vector3(out.x, 0, out.y) * 0.015  # helma on pystyssä, 3 cm paksu
					helma.rotation.y = yaw
					helma.set_meta("kyltti", str(spec.text))
					helma.set_meta("width", 3.0)
					helma.set_meta("height", 0.3)
					add_child(helma)
					Kyltit.teksti(helma, spec.text, Vector3(0, 0, Kyltit.RAKO), 60.0, spec.fg, Kyltit.fontti(str(spec.get("fontti", "lihava"))), 2.0)
		"kiekko":
			# Pyöreä kaksipuolinen ulokekyltti (Suutari 1989: MATTO PEKKA, PEPSI): kiekko reunarenkaineen konsolissa
			# seinästä ulospäin, teksti kummallakin puolella.
			var r5 := float(spec.get("koko", 0.45))
			var y5 := base + float(spec.get("y", 3.5))
			var c5 := Vector3(m.x, y5, m.y) + Vector3(out.x, 0, out.y) * (0.35 + r5)
			var disc := Kyltit.kiekko(self, spec.text, r5, spec.bg, reuna, spec.fg, {"font": int(spec.get("font", 48)), "fontti": str(spec.get("fontti", "lihava"))})
			disc.position = c5
			disc.rotation.y = atan2(along.x, along.y)  # kiekon pinnat katsovat pitkin katua
			B.mesh(self, B.boxm(Vector3(0.05, 0.05, 0.4 + r5)), Vector3(m.x, y5 + r5 + 0.05, m.y) + Vector3(out.x, 0, out.y) * (0.2 + r5 / 2.0),
				Color(0.2, 0.2, 0.22), Vector3(0, rad_to_deg(yaw), 0))
			B.mesh(self, B.boxm(Vector3(0.03, r5 * 0.3, 0.03)), Vector3(m.x, y5 + r5 * 0.85, m.y) + Vector3(out.x, 0, out.y) * (0.35 + r5),
				Color(0.2, 0.2, 0.22))
		"tolppa":
			# Parturitolppa: puna-valko-sininen kierreraitainen lieriö lasikuvussa seinäkiinnikkeessä (City Bingon talo 1989).
			var y6 := base + float(spec.get("y", 1.7))
			var c6 := Vector3(m.x, y6, m.y) + Vector3(out.x, 0, out.y) * 0.25
			var pole6 := Node3D.new()
			pole6.position = c6
			pole6.rotation.y = yaw
			add_child(pole6)
			var cols6 := [Color(0.85, 0.1, 0.1), Color(0.97, 0.97, 0.97), Color(0.12, 0.25, 0.7), Color(0.97, 0.97, 0.97)]
			for k6 in 12:
				var ring := B.mesh(pole6, B.cyl(0.075, 0.075, 0.07, 12), Vector3(0, -0.38 + k6 * 0.07, 0), cols6[k6 % 4])
				ring.rotation.z = deg_to_rad(18.0)
			for yy6: float in [-0.46, 0.46]:
				B.mesh(pole6, B.cyl(0.1, 0.1, 0.08, 12), Vector3(0, yy6, 0), Color(0.75, 0.75, 0.72))
			B.mesh(pole6, B.boxm(Vector3(0.04, 0.04, 0.22)), Vector3(0, 0.3, -0.13), Color(0.3, 0.3, 0.32))
			B.mesh(pole6, B.boxm(Vector3(0.04, 0.04, 0.22)), Vector3(0, -0.3, -0.13), Color(0.3, 0.3, 0.32))
		"kirjaimet":
			# Irtokirjaimet katolla ilman taustalevyä tumman teräskehikon edessä (Kainuun Sanomat 2009 ja 2014):
			# kirjaimet kappaleina (kyltit.gd irtokirjaimet), kehikko vaakaputkin, pystytolpin ja vinotuin.
			var font4 := int(spec.get("font", 300))
			var h4 := font4 * Kyltit.PX * 0.72
			var base4 := top + 0.45
			var n4 := Kyltit.irtokirjaimet(self, spec.text, spec.fg, h4, {"fontti": str(spec.get("fontti", "lihava")), "syv": 0.12, "rako": 0.0, "kisko": false})
			var w4: float = n4.get_meta("width")
			n4.position = Vector3(m.x, base4 + h4 / 2.0, m.y) + Vector3(out.x, 0, out.y) * 0.003  # kehikon putken (r 5 cm, 5 cm takana) pintaan
			n4.rotation.y = yaw
			var steel: Color = spec.get("bg", Color(0.18, 0.18, 0.19))
			var back := Vector3(m.x, 0, m.y) - Vector3(out.x, 0, out.y) * 0.05
			var al := Vector3(along.x, 0, along.y)
			for hy: float in [base4 + 0.1, base4 + h4 * 0.85]:
				B.tube(self, back + al * (-w4 / 2.0) + Vector3(0, hy, 0), back + al * (w4 / 2.0) + Vector3(0, hy, 0), 0.05, steel)
			var nv := maxi(2, int(w4 / 1.4))
			for k4 in nv + 1:
				var px := back + al * (-w4 / 2.0 + w4 * k4 / nv)
				B.tube(self, px + Vector3(0, top - 0.1, 0), px + Vector3(0, base4 + h4 * 0.95, 0), 0.05, steel)
				if k4 < nv:
					var nx4 := back + al * (-w4 / 2.0 + w4 * (k4 + 1) / nv)
					B.tube(self, px + Vector3(0, base4 + 0.1, 0), nx4 + Vector3(0, base4 + h4 * 0.85, 0), 0.03, steel)
				# Takatuki katolle (kehikko ei kaadu): vino tolppa taaksepäin.
				B.tube(self, px + Vector3(0, base4 + h4 * 0.8, 0), px - Vector3(out.x, 0, out.y) * 1.6 + Vector3(0, top - 0.1, 0), 0.035, steel)
		_:
			var plate3 := _kyltti_tyyppi(spec.text, spec, float(spec.get("koko", 0.5)), int(spec.get("font", 80)), reuna, false)
			var ref := maxf(base, h(m.x + out.x * 0.5, m.y + out.y * 0.5)) if spec.get("maasta", false) else base
			plate3.position = Vector3(m.x, minf(ref + float(spec.get("y", 3.6)), top - 0.6), m.y) \
				+ Vector3(out.x, 0, out.y) * (Kyltit.seinasta(plate3) + float(spec.get("irti", 0.0)))  # irti: listan tai ikkunan edessä
			plate3.rotation.y = yaw
			if not spec.get("katos", false):
				_lift_over_awnings(plate3, out, top)
				if not spec.has("ulos"):
					_vaista_ikkunat(plate3, top)
			if spec.get("katos", false):
				# Sisäänkäyntikatos kyltin alla (kaupungintalo 2011 ja 2021: punainen katos, kirjaimet sen otsassa).
				var wk: float = float(plate3.get_meta("width")) + 1.2
				var cy := plate3.position.y - float(plate3.get_meta("height")) / 2.0 - 0.08
				var cpos := Vector3(m.x, cy, m.y) + Vector3(out.x, 0, out.y) * 0.8
				B.kamerakatto_verkosta(B.mesh(self, B.boxm(Vector3(wk, 0.16, 1.6)), cpos, spec.bg, Vector3(0, rad_to_deg(yaw), 0)))
				plate3.position += Vector3(out.x, 0, out.y) * 1.5
				plate3.position.y = cy + float(plate3.get_meta("height")) / 2.0 + 0.08
				for sx2: float in [-0.45, 0.45]:
					var tp := m + along * (wk * sx2) + out * 1.5
					B.mesh(self, B.cyl(0.05, 0.05, cy - ref, 8), Vector3(tp.x, ref + (cy - ref) / 2.0, tp.y), Color(0.25, 0.25, 0.27))


## Julkisivun kyltti "tyyppi"-avaimen mukaan (FACADE_SIGNS). kaksi = luettava molemmilta puolilta (ulokekyltti, kattokyltti: keskeltä paikallaan).
func _kyltti_tyyppi(t: String, spec: Dictionary, koko: float, font: int, reuna: Color, kaksi: bool) -> Node3D:
	var fo := str(spec.get("fontti", "virallinen"))
	match str(spec.get("tyyppi", "")):
		"kk":  # K-marketin merkki 1993–2002, koko = kotelon korkeus
			return Kyltit.kk_market(self, koko)
		"merkki":  # ketjun oma merkki (ketjumerkit.gd): seinällä kohokirjaimet (koko = korkeus), katolla kotelo
			return Ketjumerkit.kotelo(self, spec.merkki, koko, {"merkki": 0.92, "kaksi": true, "syv": 0.22}) if kaksi else Ketjumerkit.merkki(self, spec.merkki, koko, {"syv": 0.07})
		"valo":
			return Kyltit.valolaatikko(self, t, spec.bg, spec.fg, {"font": font, "fontti": fo, "kaksi": kaksi, "kork": 0.0 if kaksi else koko})
		"irto":
			var n := Node3D.new()
			add_child(n)
			var k := Kyltit.irtokirjaimet(n, t, spec.fg, font * Kyltit.PX * 0.72, {"fontti": fo, "kisko": spec.get("kisko", false), "kehys": spec.get("kulta", Color.TRANSPARENT)})
			var mitat := Vector2(k.get_meta("width"), k.get_meta("height"))
			if spec.get("levy", false):
				mitat = Vector2(mitat.x + 0.5, maxf(koko, font * Kyltit.PX * 1.25))
				Kyltit.pohjalevy(n, mitat, spec.bg, reuna)
				k.position.z = 0.05
			if spec.get("merkki", "") == "syp":  # merkki kirjainten yllä ja vaalea kenttä takana (kuvassa koko päätyseinä on valkoinen)
				var kh := mitat.y
				var mk := Kyltit.pankin_merkki(n, spec.fg, spec.kulta, kh * 1.35)
				mitat = Vector2(mitat.x + 0.7, kh * 2.5 + 0.4)
				k.position = Vector3(0, -kh * 0.75, 0.05)
				mk.position = Vector3(0, kh * 0.575, 0.05)
				Kyltit.pohjalevy(n, mitat, spec.bg, spec.bg)
			n.set_meta("width", mitat.x)
			n.set_meta("height", mitat.y)
			return n
	return B.sign_plate(self, t, spec.bg, spec.fg, koko, font, reuna, fo, {"laji": int(spec.get("laji", Kyltit.PELTI))})


const COMPASS := {"N": Vector2(0, -1), "NE": Vector2(0.707, -0.707), "E": Vector2(1, 0), "SE": Vector2(0.707, 0.707),
	"S": Vector2(0, 1), "SW": Vector2(-0.707, 0.707), "W": Vector2(-1, 0), "NW": Vector2(-0.707, -0.707)}


## Pisin seinä, jonka ulkonormaali osoittaa ilmansuuntaan suunta (COMPASS, x itään, z etelään): [keskipiste, ulos, pituus].
func _edge_toward(pts: PackedVector2Array, suunta: String) -> Array:
	var dir: Vector2 = COMPASS.get(suunta, Vector2.ZERO)
	var best: Array = []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var L := a.distance_to(b)
		var out := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
			out = -out
		if out.dot(dir) > 0.7 and (best.is_empty() or L > float(best[2])):
			best = [(a + b) / 2.0, out, L]
	return best


## Nelikulmio katon pinnaksi niin, että normaali osoittaa ylös (generate_normals: (C - A) x (B - A)).
func _up_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	if (b - a).cross(c - a).y > 0.0:
		_quad(_roofs, a, d, c, b)
	else:
		_quad(_roofs, a, b, c, d)


## Aumakatto monikulmaiselle pohjalle (kuvan auma, pohja ei ole suorakaide): lappeet räystäältä d m sisään ja rise m
## ylös, sisäpohjan päällä tasainen yläpinta (pieni d = taitekatto kuten Wanha Kerho, iso d = loiva auma). Kulmat
## siirtyvät sisään vierekkäisten seinien sisänormaalien summan suuntaan (myös sisäkulmat). Jos sisäpohja ei mahdu
## (kapea siipi), d pienenee samalla kaltevuudella; false, jos ei onnistu (kutsuja tekee tasakaton).
func _hip_any(pts: PackedVector2Array, y: float, d: float, rise: float, col: Color) -> bool:
	var n := pts.size()
	var sgn := 1.0 if _poly_area(pts) > 0.0 else -1.0
	var mit := PackedVector2Array()
	for i in n:
		var e1 := (pts[i] - pts[(i - 1 + n) % n]).normalized()
		var e2 := (pts[(i + 1) % n] - pts[i]).normalized()
		var n1 := Vector2(-e1.y, e1.x) * sgn
		var n2 := Vector2(-e2.y, e2.x) * sgn
		var den := 1.0 + n1.dot(n2)
		if den < 0.3:
			return false
		mit.append((n1 + n2) / den)
	for dd: float in [d, d * 0.65, d * 0.4]:
		var inner := PackedVector2Array()
		for i in n:
			inner.append(pts[i] + mit[i] * dd)
		var ok := absf(_poly_area(inner)) < absf(_poly_area(pts)) and _poly_area(inner) * sgn > 0.0
		for i in n:
			if not ok:
				break
			var j := (i + 1) % n
			ok = (inner[j] - inner[i]).dot(pts[j] - pts[i]) > 0.0 and Geometry2D.is_point_in_polygon(inner[i], pts)
		var tris := Geometry2D.triangulate_polygon(inner) if ok else PackedInt32Array()
		if tris.is_empty():
			continue
		var ry := y + rise * dd / d
		var drop := 0.35 * rise / d
		_roof_shapes.append({"t": "h", "r": _roof_rect(pts), "pts": pts, "inner": inner, "y": y, "ry": ry, "dd": dd})
		_roofs.set_color(Color(col.r, col.g, col.b, SEAM_ROOF))
		for i in n:
			var j := (i + 1) % n
			var oi := pts[i] - mit[i] * 0.35
			var oj := pts[j] - mit[j] * 0.35
			_up_quad(Vector3(oi.x, y - drop, oi.y), Vector3(oj.x, y - drop, oj.y), Vector3(inner[j].x, ry, inner[j].y),
				Vector3(inner[i].x, ry, inner[i].y))
		for t in range(0, tris.size(), 3):
			var A := Vector3(inner[tris[t]].x, ry, inner[tris[t]].y)
			var Bv := Vector3(inner[tris[t + 1]].x, ry, inner[tris[t + 1]].y)
			var C := Vector3(inner[tris[t + 2]].x, ry, inner[tris[t + 2]].y)
			for v in ([A, C, Bv] if (Bv - A).cross(C - A).y > 0.0 else [A, Bv, C]):
				_roofs.add_vertex(v)
		return true
	return false


## Sisäänkäyntikuisti kuvan mukaan (BUILDING_LOOKS "kuisti"): {"katu" tai "suunta": seinä, "x": siirto seinän
## suunnassa (m), "w" leveys, "d" syvyys, "h" räystään korkeus kuistin edustan maasta, "rise" päätykolmion korkeus,
## "pylvaat": true = avoin kuisti kahdella valkoisella pyöreällä pylväällä ja palkistolla (muuten umpinainen laatikko
## seinän värillä), "col", "katto"}. Harja kohtisuoraan seinää vasten: päätykolmio kadulle; ovi kuistin eteen.
func _kuisti(pts: PackedVector2Array, base: float, spec: Dictionary, wall_col: Color, wall_kind: float, roof_col: Color) -> void:
	var e: Array = _edge_toward(pts, spec.suunta) if spec.has("suunta") else _edge_facing(pts, str(spec.get("katu", "")))
	if e.is_empty():
		return
	var out: Vector2 = e[1]
	var along := out.orthogonal()
	var w := float(spec.get("w", 4.0))
	var d := float(spec.get("d", 1.5))
	var c: Vector2 = (e[0] as Vector2) + along * float(spec.get("x", 0.0)) - out * 0.1
	var front := c + out * (d + 0.1)
	var g := h(front.x, front.y)
	var y1 := g + float(spec.get("h", 3.5))
	var col: Color = spec.get("col", wall_col)
	var rect := PackedVector2Array([c - along * (w / 2.0), c + along * (w / 2.0), front + along * (w / 2.0), front - along * (w / 2.0)])
	var yaw := atan2(out.x, out.y)
	var out3 := Vector3(out.x, 0, out.y)
	if spec.get("pylvaat", false):
		_prism(rect, y1 - 0.65, y1, col, wall_kind, 0.0, false)  # palkisto kolmelle sivulle
		for sx: float in [-1.0, 1.0]:
			var q := front + along * (sx * (w / 2.0 - 0.3)) - out * 0.3
			var ph := y1 - 0.65 - g
			B.mesh(self, B.cyl(0.19, 0.22, ph, 14), Vector3(q.x, g + ph / 2.0, q.y), Color(0.95, 0.95, 0.93))
			B.mesh(self, B.boxm(Vector3(0.55, 0.12, 0.55)), Vector3(q.x, y1 - 0.71, q.y), Color(0.95, 0.95, 0.93), Vector3(0, rad_to_deg(yaw), 0))
		(_doors_s[_door_style] as Array).append(Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, h(c.x, c.y), c.y) + out3 * 0.15))
	else:
		_prism(rect, base, y1, col, wall_kind)
		if spec.get("ovi", true):  # "ovi": false = pelkkä pääty ilman ovea (teatterin poikkipääty)
			(_doors_s[_door_style] as Array).append(Transform3D(Basis(Vector3.UP, yaw), Vector3(front.x, g, front.y) + out3 * 0.05))
	var obb := {"center": c + out * ((d + 0.1) / 2.0), "size": Vector2(d + 0.1, w), "angle": atan2(out.y, out.x), "ax": out,
		"ay": out.orthogonal()}
	_gable(obb, y1, float(spec.get("rise", 1.2)), spec.get("katto", roof_col), col, wall_kind)


func _finish_buildings() -> void:
	for pair in [[_walls, "res://shaders/facade.gdshader"], [_roofs, "res://shaders/roof.gdshader"]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = B.shader_mat(pair[1])
		add_child(mi)
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_wall_faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	for k in FRAME_COLS.size():
		var fr: Array[Transform3D] = []
		fr.assign(_frames_s[k])
		_multimesh(B.boxm(Vector3(1.1, 1.3, 0.06)), fr, B.mat(FRAME_COLS[k]), 450.0)
		var mu: Array[Transform3D] = []
		mu.assign(_mull_s[k])
		_multimesh(_mullion_mesh(), mu, B.mat(FRAME_COLS[k]), 160.0)
		if k >= 3:
			continue
		var dr: Array[Transform3D] = []
		dr.assign(_doors_s[k])
		_multimesh(_door_mesh(DOOR_COLS[k]), dr, null, 220.0)
		var bl: Array[Transform3D] = []
		bl.assign(_balc_s[k])
		_multimesh(_balcony_mesh(BALCONY_COLS[k]), bl, null, 400.0)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.1, 0.14, 0.2)
	glass.metallic = 0.7
	glass.roughness = 0.08
	_multimesh(B.boxm(Vector3(0.94, 1.14, 0.07)), _win_glass, glass, 600.0)
	var shop_glass := StandardMaterial3D.new()
	shop_glass.albedo_color = Color(0.22, 0.32, 0.4)
	shop_glass.metallic = 0.5
	shop_glass.roughness = 0.05
	_multimesh(B.boxm(Vector3(3.1, 2.6, 0.05)), _shop_frames, B.mat(Color(0.85, 0.86, 0.85)), 400.0)
	_multimesh(B.boxm(Vector3(2.7, 2.2, 0.07)), _shop_glass, shop_glass, 400.0)
	var awn_cols := [AWNINGS[0][0], AWNINGS[1][0], AWNINGS[2][0], AWNINGS[3][0], AWNINGS[1][1]]
	for k in 5:
		var am := _parts_mesh([[B.boxm(Vector3(3.0, 0.04, 1.35)), Vector3.ZERO, awn_cols[k]],
			[B.boxm(Vector3(3.0, 0.3, 0.03)), Vector3(0, -0.12, 0.68), awn_cols[k], Vector3(deg_to_rad(-22.0), 0, 0)]])
		var xs: Array[Transform3D] = []
		xs.assign(_awnings[k])
		_multimesh(am, xs, null, 300.0)


const MM_CHUNK := 120.0  # multimeshit ruutuihin: näkyvyysetäisyys lasketaan ruudun keskeltä, ei koko kaupungin


func _multimesh(mesh: Mesh, xfs: Array[Transform3D], m: Material, vis := 0.0) -> void:
	if xfs.is_empty():
		return
	# Yksi koko kaupungin multimesh mittaisi visibility_rangen koko kaupungin keskeltä: keskustan ulkopuolella
	# (Hesburger 690 m, Seurahuone 290 m) ikkunat ja ovet eivät näkyneet koskaan. Ruutu kerrallaan näkyvyys on oikea.
	var cells := {}
	for xf in xfs:
		var k := Vector2i(floori(xf.origin.x / MM_CHUNK), floori(xf.origin.z / MM_CHUNK)) if vis > 0.0 else Vector2i.ZERO
		if not cells.has(k):
			cells[k] = []
		cells[k].append(xf)
	for k: Vector2i in cells:
		var arr: Array = cells[k]
		var o := Vector3((k.x + 0.5) * MM_CHUNK, 0, (k.y + 0.5) * MM_CHUNK) if vis > 0.0 else Vector3.ZERO
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i, (arr[i] as Transform3D).translated(-o))
		var mmi := MultiMeshInstance3D.new()
		mmi.position = o  # näkyvyysetäisyys mitataan solmun paikasta tai rajauslaatikon keskeltä: kumpikin ruudun keskellä
		mmi.multimesh = mm
		if m != null:
			mmi.material_override = m
		if vis > 0.0:
			mmi.visibility_range_end = vis + MM_CHUNK * 0.7
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _parts_mesh(parts: Array) -> ArrayMesh:
	var am := ArrayMesh.new()
	for part in parts:
		var st := SurfaceTool.new()
		st.append_from(B.Verkot.kuori(part[0]), 0, Transform3D(Basis.from_euler(part[3] if part.size() > 3 else Vector3.ZERO), part[1]))
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, B.mat(part[2]))
	return am


func _mullion_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(B.Verkot.kuori(B.boxm(Vector3(0.06, 1.14, 0.1))), 0, Transform3D(Basis(), Vector3.ZERO))
	st.append_from(B.Verkot.kuori(B.boxm(Vector3(0.94, 0.06, 0.1))), 0, Transform3D(Basis(), Vector3(0, 0.22, 0)))
	st.append_from(B.Verkot.kuori(B.boxm(Vector3(1.2, 0.05, 0.16))), 0, Transform3D(Basis(), Vector3(0, -0.68, 0.05)))
	return st.commit()


const FRAME_COLS := [Color(0.93, 0.93, 0.9), Color(0.4, 0.27, 0.16), Color(0.3, 0.32, 0.33), Color(0.72, 0.12, 0.1), Color(0.6, 0.28, 0.22)]  # valkoinen, ruskea (70-l.), tumma, punainen (pääkirjasto), punaruskea (Lähetyskoti)
const DOOR_COLS := [Color(0.36, 0.22, 0.12), Color(0.16, 0.3, 0.22), Color(0.22, 0.3, 0.45)]  # tammi, vihreä, sininen
const BALCONY_COLS := [Color(0.9, 0.9, 0.86), Color(0.8, 0.62, 0.32), Color(0.5, 0.3, 0.22)]  # valkoinen, okra, ruskea


## Parveke (60–70-luvun kerrostalo): betonilaatta, umpinainen kaidelevy ja sivulevyt; origo seinässä laatan alla.
func _balcony_mesh(col: Color) -> ArrayMesh:
	return _parts_mesh([
		[B.boxm(Vector3(2.6, 0.16, 1.25)), Vector3(0, 0.08, 0.62), Color(0.62, 0.62, 0.6)],
		[B.boxm(Vector3(2.6, 0.95, 0.07)), Vector3(0, 0.62, 1.22), col],
		[B.boxm(Vector3(0.07, 0.95, 1.2)), Vector3(-1.27, 0.62, 0.62), col],
		[B.boxm(Vector3(0.07, 0.95, 1.2)), Vector3(1.27, 0.62, 0.62), col],
		[B.boxm(Vector3(2.7, 0.05, 0.1)), Vector3(0, 1.12, 1.22), Color(0.2, 0.2, 0.21)],
	])


func _door_mesh(leaf := Color(0.36, 0.22, 0.12)) -> ArrayMesh:
	return _parts_mesh([
		[B.boxm(Vector3(1.2, 2.25, 0.08)), Vector3(0, 1.12, 0), Color(0.93, 0.93, 0.9)],
		[B.boxm(Vector3(1.0, 2.1, 0.1)), Vector3(0, 1.05, 0), leaf],
		[B.boxm(Vector3(0.25, 1.1, 0.11)), Vector3(0.22, 1.3, 0), Color(0.55, 0.7, 0.8)],
		[B.boxm(Vector3(1.6, 0.18, 1.0)), Vector3(0, -0.12, 0.45), Color(0.55, 0.55, 0.53)],
		[B.boxm(Vector3(1.8, 0.08, 1.2)), Vector3(0, 2.55, 0.5), Color(0.25, 0.25, 0.27)],
	])


# --- Maamerkit --------------------------------------------------------------------------------------------------

func _bld(id: int) -> Dictionary:
	for b: Dictionary in data.buildings:
		if int(b.id) == id:
			return b
	return {}


func _base_of(pts: PackedVector2Array) -> float:
	var base := INF
	for q in pts:
		base = minf(base, h(q.x, q.y))
	return base - 0.25


## Paikallinen kehys suunnatusta laatikosta: origo keskellä maan tasolla, +X pitkä sivu, +Z (julkisivu) kohti toward.
func _frame(obb: Dictionary, y: float, toward: Vector2) -> Transform3D:
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var c: Vector2 = obb.center
	if ay.dot(toward - c) < 0.0:
		ay = -ay
		ax = -ax
	var bx := Vector3(ax.x, 0, ax.y)
	var bz := Vector3(ay.x, 0, ay.y)
	return Transform3D(Basis(bx, Vector3.UP, bz), Vector3(c.x, y, c.y))


func _box_at(parent: Node3D, size: Vector3, pos: Vector3, col: Color, collide := true) -> void:
	B.mesh(parent, B.boxm(size), pos, col)
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		body.add_child(B.box_shape(size))
		parent.add_child(body)


func _build_landmarks() -> void:
	await _build_station()
	await _henki("_build_station")
	_build_church()
	await _henki("_build_church")
	_build_orthodox()
	await _henki("_build_orthodox")
	_build_raatihuone()
	await _henki("_build_raatihuone")
	_build_ruins()
	await _henki("_build_ruins")
	await _build_perho()
	await _henki("_build_perho")
	_build_mill()
	await _henki("_build_mill")
	_build_dams()
	await _henki("_build_dams")
	_build_amma_voimala()
	await _henki("_build_amma_voimala")
	_build_canal()
	await _henki("_build_canal")
	await _build_statues()
	await _henki("_build_statues")
	_build_prikaati_taksi()
	await _henki("_build_prikaati_taksi")
	_build_legends()
	await _henki("_build_legends")
	_build_kaj_paikat()
	await _henki("_build_kaj_paikat")
	_build_hupari()
	await _henki("_build_hupari")
	_build_liikuntapuisto()
	await _henki("_build_liikuntapuisto")
	_build_teatteri_torni()
	await _henki("_build_teatteri_torni")
	_build_karolineburg()
	await _henki("_build_karolineburg")
	_build_hynninen()
	await _henki("_build_hynninen")
	_build_pitka_taneli()
	await _henki("_build_pitka_taneli")
	_build_kirjasto_ovi()
	await _henki("_build_kirjasto_ovi")
	_build_kauppakatu_funkis()
	await _henki("_build_kauppakatu_funkis")
	await _build_bus_station()
	await _henki("_build_bus_station")
	await _build_manta()
	await _henki("_build_manta")
	await _build_tori()
	await _henki("_build_tori")
	var tr := find_child("Kauppatori", false, false)
	if tr != null:
		for c in tr.find_children("*", "Node3D", true, false):
			if c.has_method("play") and c.get("anim") != null:
				_crowd.append(c)
	for poi: Dictionary in data.pois:
		if POI_SIGNS.has(poi.name):
			# Sama talon valinta kuin legendoilla (lähin kulma, ei keskipiste): Valjuksen piste on Kauppakatu 20:n
			# kulmalla, ja keskipisteestä valittiin viereinen osoitteeton talo.
			var best := _legend_building({"poi": poi.name})
			if best >= 0:
				var poly2: PackedVector2Array = _bld_polys[best]
				var door := _door_for(poly2, _base_of(poly2) + 0.25, false)
				_sign_on(door, _base_of(poly2), _base_of(poly2) + 6.0, POI_SIGNS[poi.name])


## Kajaanin rautatieasema (G. Nyström 1904), Asemakatu 1 (OSM 157295018). Muoto Commons-kuvista (2006, 2016, 2017,
## 2018, 2023 ja 2026, ks. docs/pelin-sisalto.md) ja korkeudet MML:n laserkeilauksesta 2020: kaksikerroksinen
## jugend-puurakennus harjakatolla (päädyt itään ja länteen), keskellä jyrkkä poikkipääty kadulle ja laiturille
## (päätykolmion huipulla shakkiruutuikkuna ja harjan koristeristikko), laiturin puolella toinen pienempi pääty idempänä,
## kadun puolella monikulmainen erkkeri (puolikas kahdeksankulmio) matalalla kellomaisella telttakatolla, itäpäädyssä
## uloke, jonka yläkerta on konsolien varassa leveämpi kolmitahkoinen erkkeri omalla aumakatollaan, länsipäässä korkea
## yksikerroksinen siipi ja sen päässä matalampi lisäosa. Vaaleat syöksytorvet ja rännit, harjakaiteet, tiilipiiput,
## katon tuuletusikkunat, graniittisokkeli, betoniportaat ja laiturikello siiven nurkassa. Väritys on Rautatiemuseon
## 1978 ja 1983 kuvien kaksivärinen (tummanoliivinruskea laudoitus, keltaokrat suomupaanuvyöt kerrosten välissä ja
## räystään alla): 80–90-luvun kuvaa ei löytynyt, ja 2006 alkaen asema on kerma ja harmaansininen. Ei laiturikatosta:
## laituri on matala asfalttikenttä, jolla puomivalaisimet, penkit ja kukka-astiat.
const ST_DARK := Color(0.36, 0.33, 0.2)    # tummanoliivinruskea laudoitus
const ST_OCHRE := Color(0.86, 0.72, 0.4)   # keltaokra paanu
const ST_TRIM := Color(0.93, 0.89, 0.76)   # vaaleat listat ja puitteet
const ST_ROOF := Color(0.62, 0.17, 0.13)   # punainen pelti
const ST_DOOR := Color(0.62, 0.12, 0.1)
const ST_GLASS := Color(0.1, 0.13, 0.17)
const ST_STONE := Color(0.52, 0.46, 0.44)  # punertavanharmaa graniittisokkeli
const ST_STEP := Color(0.62, 0.6, 0.57)
const ST_PIPE := Color(0.93, 0.93, 0.9)    # syöksytorvet ja rännit
const ST_BRICK := Color(0.6, 0.26, 0.2)


func _build_station() -> void:
	var t0_dbg := Time.get_ticks_usec()
	var bd := _bld(STATION_ID)
	if bd.is_empty():
		return
	var pts := _pts(bd.pts)
	var obb := _obb(pts)
	var base := _base_of(pts)
	var plat := Vector2(platform_board.x, platform_board.z) if platform_board != Vector3.ZERO else (obb.center as Vector2) + Vector2(0, 20)
	# Oma kehys: +Z laiturille ja +X = UP × Z eli itään. _frame antaisi tälle talolle peilikuvakehyksen (pisin sivu
	# osoittaa länteen), jolloin itä ja länsi vaihtuisivat. Origo OSM-pohjan suunnatun laatikon keskellä maan alla.
	var cen: Vector2 = obb.center
	var ay: Vector2 = obb.ay
	if ay.dot(plat - cen) < 0.0:
		ay = -ay
	var bz := Vector3(ay.x, 0, ay.y)
	var root := Node3D.new()
	root.name = "Rautatieasema"
	root.transform = Transform3D(Basis(Vector3.UP.cross(bz), Vector3.UP, bz), Vector3(cen.x, base, cen.y))
	add_child(root)
	# Korkeudet N2000-metreinä MML:n laserkeilauksesta 2020 (ruutu Q5214D4, maa aseman ympärillä 148,4): päärungon
	# seinän yläreuna 157,2 ja harja 161,2 (lappeen kulma 27°), keskipäädyn harja 160,4, kadun erkkerin räystäs 156,1 ja
	# huippu 157,9 (seinän kohdalla; 0,6 m ulompana 157,4), itäpään erkkerin katon huippu 159,4, siiven seinä 154,6 ja harja 157,8, lisäosan seinä 154,4
	# (pohjoinen) ja 152,9 (etelä) ja harja 157,0. Lattia ja sokkelin yläpinta 5 askelmaa maan yläpuolella.
	# Pohja OSM:stä kehyksen koordinaatteina (u = x itään, v = z laiturille): päärunko u -6,3…12,9, v -6,6…9,0;
	# siipi u -12,5…-6,3 ja lisäosa -15,9…-12,5 (v -6,7…7,5); kadun erkkeri u -0,3…3,7; itäpään uloke u 12,9…15,8.
	var gmax := -INF
	for q in pts:
		gmax = maxf(gmax, h(q.x, q.y))
	var ny := func(n: float) -> float: return n - base
	var fl: float = maxf(149.25, gmax + 0.45) - base
	var top: float = ny.call(157.2)
	var ridge: float = ny.call(161.2)
	var band: Array = [ny.call(152.75), ny.call(154.1)]  # kerrosten välinen paanuvyö
	var frieze: Array = [ny.call(156.55), top]           # paanu räystään alla
	var gw: float = ny.call(150.25)  # alakerran ikkunoiden alareuna
	var uw: float = ny.call(154.45)  # yläkerran
	var sill: float = ny.call(150.1)  # lista pystylaudoitetun alaosan yllä
	var o_n := Vector3(0, 0, -1)
	var o_s := Vector3(0, 0, 1)
	var o_e := Vector3(1, 0, 0)
	var o_w := Vector3(-1, 0, 0)

	# --- Rungot: päärunko ja keskipäädyn matalat ulkonemat kummallekin puolelle, siipi ja lisäosa.
	_st_block(root, Vector2(-6.3, -6.6), Vector2(12.9, 9.0), fl, top, [band, frieze], [sill])
	_st_block(root, Vector2(-5.3, -6.9), Vector2(-0.3, -6.4), fl, top, [band, frieze], [sill])
	_st_block(root, Vector2(-5.3, 8.8), Vector2(-0.3, 9.3), fl, top, [band, frieze], [sill])
	var w_top: float = ny.call(154.6)
	var w_ridge: float = ny.call(157.8)
	var w_band: Array = [ny.call(153.0), w_top]
	_st_block(root, Vector2(-12.5, -6.7), Vector2(-6.25, 7.5), fl, w_top, [w_band], [sill])
	var a_s: float = ny.call(152.9)
	var a_n: float = ny.call(154.4)
	var a_ridge: float = ny.call(157.0)
	_st_block(root, Vector2(-15.9, -6.7), Vector2(-12.45, 7.5), fl, a_s, [], [sill])
	B.mesh(root, B.boxm(Vector3(3.45, a_n - a_s, 0.15)), Vector3(-14.175, (a_s + a_n) / 2.0, -6.625), ST_DARK)
	_st_poly(root, [Vector3(-15.9, a_s, -6.7), Vector3(-15.9, a_s, 7.5), Vector3(-15.9, a_ridge, -1.5), Vector3(-15.9, a_n, -6.7)], ST_DARK)

	# --- Katot: päärungon harjakatto päätyineen, keskipääty läpi rungon, laiturin itäpääty, siipi ja lisäosa.
	var k_m := (ridge - top) / 7.8
	var m_eave := top - 0.6 * k_m
	_st_gable(root, true, -6.8, 13.4, 1.2, ridge, -7.2, m_eave, 9.6, m_eave)
	for ue: float in [-6.3, 12.9]:
		var sg := signf(ue)
		_st_poly(root, [Vector3(ue, top, -6.6), Vector3(ue, top, 9.0), Vector3(ue, ridge, 1.2)], ST_DARK)
		var ub := ue + sg * 0.5
		_st_barge(root, Vector3(ub, m_eave, -7.2), Vector3(ub, ridge, 1.2), Vector3(ub, m_eave, 9.6), Vector3(sg, 0, 0))
	_st_lattice(root, Vector3(-6.3, top + 1.5, -0.6), o_w, 0.75, 0.55)
	_st_lattice(root, Vector3(-6.3, top + 1.5, 3.0), o_w, 0.75, 0.55)
	_st_lattice(root, Vector3(12.9, top + 2.75, 1.2), o_e, 0.75, 0.5)
	_ridge_rail(root, Vector3(-6.3, ridge + 0.03, 1.2), Vector3(12.9, ridge + 0.03, 1.2))
	var c_r: float = ny.call(160.4)
	var k_c := (c_r - top) / 2.5
	var c_eave := top - 0.4 * k_c
	_st_gable(root, false, -7.5, 9.9, -2.8, c_r, -5.7, c_eave, 0.1, c_eave)
	for sd: float in [-1.0, 1.0]:
		var gv := -6.9 if sd < 0.0 else 9.3
		var fv := gv + sd * 0.6
		var o3 := Vector3(0, 0, sd)
		_st_gable_face(root, Vector3(-5.3, top, gv), Vector3(-0.3, top, gv), Vector3(-2.8, c_r, gv), o3)
		_st_barge(root, Vector3(-5.7, c_eave, fv), Vector3(-2.8, c_r, fv), Vector3(0.1, c_eave, fv), o3)
		_st_chess(root, Vector3(-2.8, top + 0.95, gv), o3)
		_st_apex(root, Vector3(-2.8, c_r - 0.12, gv + sd * 0.4), o3, 1.0)
	var p2_r: float = ny.call(160.0)
	var k_p := (p2_r - top) / 2.3
	var p_eave := top - 0.4 * k_p
	_st_gable(root, false, 1.2, 9.6, 10.2, p2_r, 7.5, p_eave, 12.9, p_eave)
	_st_gable_face(root, Vector3(7.9, top, 9.0), Vector3(12.5, top, 9.0), Vector3(10.2, p2_r, 9.0), o_s)
	_st_barge(root, Vector3(7.5, p_eave, 9.6), Vector3(10.2, p2_r, 9.6), Vector3(12.9, p_eave, 9.6), o_s)
	_st_lattice(root, Vector3(10.2, top + 1.2, 9.0), o_s, 0.95, 0.55)
	_st_apex(root, Vector3(10.2, p2_r - 0.12, 9.4), o_s, 0.85)
	var k_w := (w_ridge - w_top) / 7.1
	var w_eave := w_top - 0.5 * k_w
	_st_gable(root, true, -13.0, -6.3, 0.4, w_ridge, -7.2, w_eave, 8.0, w_eave)
	_st_poly(root, [Vector3(-12.5, w_top, -6.7), Vector3(-12.5, w_top, 7.5), Vector3(-12.5, w_ridge, 0.4)], ST_DARK)
	_st_barge(root, Vector3(-13.0, w_eave, -7.2), Vector3(-13.0, w_ridge, 0.4), Vector3(-13.0, w_eave, 8.0), o_w)
	_st_lattice(root, Vector3(-12.5, w_top + 2.05, 0.5), o_w, 0.75, 0.5)
	_ridge_rail(root, Vector3(-12.6, w_ridge + 0.03, 0.4), Vector3(-6.4, w_ridge + 0.03, 0.4))
	var k_an := (a_ridge - a_n) / 5.2
	var k_as := (a_ridge - a_s) / 9.0
	_st_gable(root, true, -16.4, -12.5, -1.5, a_ridge, -7.2, a_n - 0.5 * k_an, 8.0, a_s - 0.5 * k_as)
	_st_barge(root, Vector3(-16.4, a_n - 0.5 * k_an, -7.2), Vector3(-16.4, a_ridge, -1.5), Vector3(-16.4, a_s - 0.5 * k_as, 8.0), o_w)
	_st_lattice(root, Vector3(-15.9, a_s + 2.3, -1.5), o_w, 0.6, 0.45)
	# Piiput (kadun puolella kaksi pääkatolla, yksi siiven harjalla) ja kaksi tuuletusikkunaa pohjoislappeella.
	_st_chimney(root, 6.6, -1.4, ridge - k_m * 2.6, ridge + 0.75)
	_st_chimney(root, 2.4, -0.2, ridge - k_m * 1.4, ridge + 0.4)
	_st_chimney(root, -9.4, 0.4, w_ridge - 0.2, w_ridge + 1.0)
	for vu: float in [8.1, 5.0]:
		_st_vent(root, vu, -3.4, ridge - k_m * 4.6, o_n)

	# --- Kadun erkkeri: puolikas kahdeksankulmio, alakerrassa umpinaiset kehystetyt paneelit, paanuvyö kerrosten
	# välissä, yläkerrassa kapea ikkuna joka tahkossa ja kellomainen matala telttakatto.
	var er: Array = [Vector2(-0.3, -6.6), Vector2(-0.3, -7.5), Vector2(0.7, -8.5), Vector2(2.7, -8.5), Vector2(3.7, -7.5), Vector2(3.7, -6.6)]
	var ec := Vector2(1.7, -6.6)
	var e_top: float = ny.call(156.1)
	_st_facets(root, er, ec, 0.0, fl, ST_STONE, 0.04)
	var ef := _st_facets(root, er, ec, fl, e_top, ST_DARK)
	_st_shingle_facets(root, er, ec, band[0], band[1])
	for f: Array in ef:
		var fm: Vector2 = f[0]
		var fn: Vector2 = f[1]
		var fd: Vector2 = f[2]
		var ln: float = f[3]
		var cnt := 2 if ln > 1.8 else 1
		for j in cnt:
			var p: Vector2 = fm + fd * ((j - (cnt - 1) / 2.0) * 0.95)
			_st_win(root, Vector3(p.x, uw, p.y), Vector3(fn.x, 0, fn.y), 0.45 if ln < 1.0 else 0.55, 1.4)
		_st_panel(root, fm, fn, ln - 0.3, fl + 0.4, band[0] - 0.3)
	_st_tent(root, er, ec, Vector3(1.7, ny.call(157.9), -6.6), [[0.55, ny.call(156.0)], [0.1, ny.call(156.18)]], false)
	_st_collider(root, Vector3(1.7, e_top / 2.0, -7.55), Vector3(4.0, e_top, 1.9))

	# --- Itäpään uloke: alakerta umpinainen (pieni ristikkoikkuna etelään), yläkerta konsolien varassa leveämpi
	# kolmitahkoinen erkkeri aumakatolla.
	var bay_b: float = ny.call(153.0)
	var gp: Array = [Vector2(12.9, 0.1), Vector2(15.3, 0.1), Vector2(15.8, 0.6), Vector2(15.8, 2.6), Vector2(15.3, 3.1), Vector2(12.9, 3.1)]
	var bp: Array = [Vector2(12.9, -0.9), Vector2(14.3, -0.9), Vector2(15.8, 0.6), Vector2(15.8, 2.6), Vector2(14.3, 4.1), Vector2(12.9, 4.1)]
	var bc := Vector2(12.9, 1.6)
	_st_facets(root, gp, bc, 0.0, fl, ST_STONE, 0.04)
	_st_facets(root, gp, bc, fl, bay_b, ST_DARK)
	_st_collider(root, Vector3(14.35, bay_b / 2.0, 1.6), Vector3(2.9, bay_b, 3.0))
	var bf := _st_facets(root, bp, bc, bay_b, top, ST_DARK)
	_st_shingle_facets(root, bp, bc, bay_b, band[1])
	_st_shingle_facets(root, bp, bc, frieze[0], top)
	var under: Array = []
	for q: Vector2 in bp:
		under.append(Vector3(q.x, bay_b, q.y))
	_st_poly(root, under, ST_DARK)
	for f: Array in bf:
		var fm: Vector2 = f[0]
		var fn: Vector2 = f[1]
		var fd: Vector2 = f[2]
		var ln: float = f[3]
		var chamfer := absf(fn.x) > 0.3 and absf(fn.y) > 0.3
		for j in (2 if chamfer else 1):
			var p: Vector2 = fm + fd * ((j - 0.5) * 0.7 if chamfer else 0.0)
			_st_win(root, Vector3(p.x, uw, p.y), Vector3(fn.x, 0, fn.y), 0.5 if chamfer else (0.8 if ln > 1.8 else 0.6), 1.85)
	for cv: float in [3.6, -0.4]:  # konsolit ulokkeen alla
		_st_beam(root, Vector3(12.95, bay_b - 1.2, cv), Vector3(14.1, bay_b - 0.08, cv), 0.16, 0.16, ST_TRIM, o_s)
		B.mesh(root, B.boxm(Vector3(1.35, 0.16, 0.18)), Vector3(13.6, bay_b - 0.08, cv), ST_TRIM)
	_st_tent(root, bp, bc, Vector3(13.8, ny.call(159.4), 1.6), [[0.45, top - 0.25]], true)
	_st_grid_win(root, Vector3(14.0, ny.call(151.2), 3.1), o_s, 0.95, 0.8, 5, 4)
	B.mesh(root, B.boxm(Vector3(1.4, 0.07, 0.45)), Vector3(14.0, ny.call(152.15), 3.3), ST_TRIM, Vector3(-12, 0, 0))

	# --- Ikkunat [u, v, ulos, leveys, alareuna, korkeus, pari]. Kadun puoli idästä (2023), laiturin puoli (2017, 2026).
	var wins: Array = [
		[11.4, -6.6, o_n, 1.0, gw, 2.1, false], [8.1, -6.6, o_n, 0.85, gw, 2.1, true], [5.2, -6.6, o_n, 0.85, gw, 2.1, true],
		[11.4, -6.6, o_n, 1.0, uw, 1.85, false], [8.1, -6.6, o_n, 0.85, uw, 1.85, true], [5.2, -6.6, o_n, 1.0, uw, 1.85, false],
		[1.6, 9.0, o_s, 0.85, gw, 2.1, true], [5.8, 9.0, o_s, 0.85, gw, 2.1, true], [10.2, 9.0, o_s, 0.85, gw, 2.1, true],
		[1.6, 9.0, o_s, 0.85, uw, 1.85, true], [5.8, 9.0, o_s, 0.85, uw, 1.85, true], [10.2, 9.0, o_s, 0.85, uw, 1.85, true],
	]
	for sd: float in [-1.0, 1.0]:  # keskipääty: ovi, kapeat sivuikkunat ja yläkerran kolmen ikkunan ryhmä
		var gv := -6.9 if sd < 0.0 else 9.3
		var o3 := Vector3(0, 0, sd)
		wins.append_array([[-4.2, gv, o3, 0.55, gw, 1.9, false], [-1.4, gv, o3, 0.55, gw, 1.9, false],
			[-2.8, gv, o3, 1.1, uw, 1.85, false], [-4.05, gv, o3, 0.6, uw, 1.85, false], [-1.55, gv, o3, 0.6, uw, 1.85, false]])
	for k in 6:  # siiven korkea ikkunarivi kummallakin puolella
		wins.append([-9.7 + (k - 2.5) * 0.72, -6.7, o_n, 0.48, ny.call(150.3), 2.45, false])
		wins.append([-9.3 + (k - 2.5) * 0.72, 7.5, o_s, 0.48, ny.call(150.3), 2.45, false])
	for wv: Array in wins:
		var at := Vector3(wv[0], wv[4], wv[1])
		var o3: Vector3 = wv[2]
		if wv[6]:
			var side := Vector3(-o3.z, 0, o3.x) * (float(wv[3]) / 2.0 + 0.06)
			_st_win(root, at + side, o3, wv[3], wv[5])
			_st_win(root, at - side, o3, wv[3], wv[5])
		else:
			_st_win(root, at, o3, wv[3], wv[5])
	for wy: Array in [[gw, 2.1], [uw, 1.85]]:  # itäseinä uloketta pohjoiseen, lisäosan länsipääty
		_st_win(root, Vector3(12.9, wy[0], -4.6), o_e, 0.9, wy[1])
	for av: float in [-3.6, 1.2]:
		_st_win(root, Vector3(-15.9, gw, av), o_w, 0.9, 2.1)

	# --- Ovet ja portaat: keskipäädyn pariovet ylälasein kadulle ja laiturille, itäpäädyn ovi lippakatoksineen.
	_st_door(root, Vector3(-2.8, fl, -6.9), o_n, 1.6, 2.3, true)
	_st_steps(root, Vector2(-2.8, -6.9), Vector2(0, -1), 3.4, fl, 1.2, 1.45)
	_st_door(root, Vector3(-2.8, fl, 9.3), o_s, 1.6, 2.3, true)
	_st_steps(root, Vector2(-2.8, 9.3), Vector2(0, 1), 4.6, fl, 1.2, 0.9)
	_st_door(root, Vector3(12.9, fl, -2.3), o_e, 1.0, 2.2, false)
	_st_steps(root, Vector2(12.9, -2.3), Vector2(1, 0), 1.8, fl, 1.0, 0.8)
	B.mesh(root, B.boxm(Vector3(1.0, 0.07, 1.7)), Vector3(13.45, fl + 2.75, -2.3), ST_ROOF, Vector3(0, 0, -14))
	for cz: float in [-3.05, -1.55]:
		_st_beam(root, Vector3(12.95, fl + 2.2, cz), Vector3(13.85, fl + 2.66, cz), 0.08, 0.08, ST_TRIM, o_s)

	# --- Syöksytorvet räystäältä maahan (alapää ulospäin) ja rännit.
	for pp: Array in [
			[12.75, -6.6, o_n, top], [6.7, -6.6, o_n, top], [3.85, -6.6, o_n, top], [-0.45, -6.9, o_n, top], [-5.15, -6.9, o_n, top],
			[12.75, 9.0, o_s, top], [7.75, 9.0, o_s, top], [3.7, 9.0, o_s, top], [-0.45, 9.3, o_s, top], [-5.15, 9.3, o_s, top],
			[-6.15, 9.0, o_s, top], [-6.45, 7.5, o_s, w_top], [-12.35, 7.5, o_s, w_top], [-12.35, -6.7, o_n, w_top],
			[-15.75, 7.5, o_s, a_s], [-15.75, -6.7, o_n, a_n],
			[14.3, 4.1, o_s, top], [15.8, 0.75, o_e, top], [15.8, 2.45, o_e, top], [14.3, -0.9, o_n, top]]:
		var po: Vector3 = pp[2]
		_st_pipe(root, Vector2(pp[0], pp[1]), Vector2(po.x, po.z), pp[3])
	for gt: Array in [[Vector3(4.3, m_eave - 0.08, -7.2), Vector3(13.4, m_eave - 0.08, -7.2)],
			[Vector3(0.15, m_eave - 0.08, 9.6), Vector3(7.45, m_eave - 0.08, 9.6)],
			[Vector3(-13.0, w_eave - 0.08, -7.2), Vector3(-6.3, w_eave - 0.08, -7.2)],
			[Vector3(-12.5, w_eave - 0.08, 8.0), Vector3(-6.3, w_eave - 0.08, 8.0)],
			[Vector3(-16.4, a_s - 0.5 * k_as - 0.08, 8.0), Vector3(-12.5, a_s - 0.5 * k_as - 0.08, 8.0)]]:
		B.tube(root, gt[0], gt[1], 0.07, ST_PIPE)

	# --- Kello ja kyltit: kadulle kello keskipäädyn paanuvyössä oven yllä vähän länteen (2023), laiturille KAJAANI
	# oven yllä (saapuessa katse aseman keskelle) ja kaksipuolinen laiturikello konsolissa siiven länsinurkassa.
	var by := (float(band[0]) + float(band[1])) / 2.0
	_st_clock(root, Vector3(-3.2, by, -6.9), o_n, 0.5, false)
	await _henki("asema")
	var plate := B.sign_plate(root, "KAJAANI", Color(0.95, 0.95, 0.92), Color(0.08, 0.1, 0.2), 0.7, 130, Color(0.08, 0.1, 0.2), "virallinen", {"laji": Kyltit.EMALI})
	plate.position = Vector3(-2.8, by, 9.3 + 0.055)
	await _henki("asema")
	var plate2 := B.sign_plate(root, "KAJAANI", Color(0.95, 0.95, 0.92), Color(0.08, 0.1, 0.2), 0.6, 110, Color(0.08, 0.1, 0.2), "virallinen", {"laji": Kyltit.EMALI})
	plate2.position = Vector3(-9.7, (float(w_band[0]) + w_top) / 2.0, -6.7 - 0.06)
	plate2.rotation.y = PI
	await _henki("asema")
	var bar := Kyltit.valolaatikko(root, "ASEMARAVINTOLA", Color(0.5, 0.12, 0.1), Color(1.0, 0.92, 0.7), {"font": 64, "fontti": "funkis", "syv": 0.14})
	bar.position = Vector3(-9.3, (float(w_band[0]) + w_top) / 2.0, 7.5 + 0.02)
	var cy: float = ny.call(153.0)
	B.tube(root, Vector3(-12.0, cy, 7.5), Vector3(-12.0, cy, 8.05), 0.045, Color(0.15, 0.15, 0.15))
	B.tube(root, Vector3(-12.0, cy - 0.55, 7.5), Vector3(-12.0, cy - 0.05, 7.95), 0.03, Color(0.15, 0.15, 0.15))
	_st_clock(root, Vector3(-12.0, cy, 8.5), o_e, 0.42, true)

	# --- Laiturin varusteet: puomivalaisimet, penkit, kukka-astiat, pyöräteline ja pieni laiturikoju. Kehyksen y = 0
	# on 0,25 m alimman pohjakulman alla, joten varusteet omalle maalleen (pyörät olivat 0,6 m maan sisällä).
	var maassa := func(u: float, v: float) -> Vector3:
		var w: Vector3 = root.transform * Vector3(u, 0, v)
		return Vector3(u, h(w.x, w.z) - base, v)
	for x: float in [-22.0, -7.0, 8.0, 23.0]:
		_boom_lamp(root, maassa.call(x, 14.5), Vector3(0, 0, 1), 8.0)
	for x: float in [-8.0, 3.0]:
		_bench(root, maassa.call(x, 10.6), 0.0)
		_flower_pot(root, maassa.call(x + (1.6 if x > 0.0 else -1.6), 10.3))
	for k in 6:
		_bicycle(root, maassa.call(17.4, -5.5 + k * 0.7), PI / 2.0, k)
	var kiosk := Node3D.new()
	kiosk.position = maassa.call(-24.0, 11.5)
	root.add_child(kiosk)
	_box_at(kiosk, Vector3(2.4, 2.4, 1.8), Vector3(0, 1.2, 0), ST_DARK)
	B.mesh(kiosk, B.boxm(Vector3(2.7, 0.15, 2.1)), Vector3(0, 2.5, 0), ST_ROOF)
	B.mesh(kiosk, B.boxm(Vector3(1.2, 0.8, 0.06)), Vector3(0, 1.4, 0.93), Color(0.12, 0.16, 0.2))
	# Kadun puolen piha: kaksihaarainen valaisinpylväs siiven edessä (ei oven ja kyltin edessä) ja kukka-astiat.
	_boom_lamp(root, maassa.call(-10.0, -19.5), Vector3(1, 0, 0), 9.0, true)
	for x: float in [-5.4, -0.2]:
		_flower_pot(root, maassa.call(x, -9.7))
	var t1_dbg := Time.get_ticks_usec()
	_st_merge(root)
	print("ASEMA_DBG rakennus %d us, yhdistys %d us, base %.2f, fl %.2f, gmax %.2f" % [t1_dbg - t0_dbg, Time.get_ticks_usec() - t1_dbg, base, fl, gmax])
	var katu_ovi: Vector3 = root.transform * Vector3(-2.8, 0, -9.8)
	katu_ovi.y = h(katu_ovi.x, katu_ovi.z)
	spots["asema"] = [katu_ovi, "Kajaanin rautatieasema (1904): Asemanbaari ja odotussali (junaliput laiturilta)", 3.0]
	spots["asema_laituri"] = [root.transform * Vector3(-2.8, fl, 10.1), "Asemanbaari ja odotussali", 1.8]  # oven tasanteella
	# Laiturikyltti KAJAANI kahdella tolpalla junasta tulijan edessä (saapumiskohta arrive(): laiturilla aseman
	# puolella), kasvot tulijaan: saapuessa pelikamera näkee sen heti. Sivussa, ei aseman ja kameran välissä.
	if platform_board != Vector3.ZERO:
		var ap := platform_board - platform_dir * 1.2
		var sc := _station_center()
		var to_st := Vector2(sc.x - ap.x, sc.y - ap.z).normalized()
		var at := Vector2(ap.x, ap.z) + to_st * 8.0 + to_st.orthogonal() * 4.5
		await _henki("asema")
		var ps := B.sign_plate(self, "KAJAANI", Color(0.97, 0.97, 0.95), Color(0.08, 0.1, 0.2), 0.8, 140, Color(0.08, 0.1, 0.2), "virallinen", {"laji": Kyltit.EMALI})
		var yaw := atan2(-to_st.x, -to_st.y)
		var w: float = float(ps.get_meta("width"))
		var y := maxf(h(at.x, at.y), platform_board.y - 0.1)
		for sd: float in [-1.0, 1.0]:
			var q := at + to_st.orthogonal() * sd * (w / 2.0 - 0.3)
			B.mesh(self, B.cyl(0.05, 0.05, 2.9, 8), Vector3(q.x, y + 1.45, q.y), Color(0.25, 0.27, 0.3))
		ps.position = Vector3(at.x, y + 2.5, at.y) - Vector3(to_st.x, 0, to_st.y) * 0.08
		ps.rotation = Vector3(-0.08, yaw, 0)


## Aseman seinälaatikko (a, b vastakkaiset kulmat kehyksen u, v -tasossa): graniittisokkeli lattiaan fl asti, tumma
## laudoitus y1:een, okrat suomupaanuvyöt (bands: [ala, ylä]) varjoviivoineen ja reunalistoineen, vaaleat vaakalistat
## (trims), nurkkalaudat ja alalista. Sokkeli ja seinä törmäävät.
func _st_block(root: Node3D, a: Vector2, b: Vector2, fl: float, y1: float, bands: Array, trims: Array) -> void:
	var c := (a + b) / 2.0
	var s := (b - a).abs()
	_box_at(root, Vector3(s.x + 0.1, fl + 0.3, s.y + 0.1), Vector3(c.x, (fl - 0.3) / 2.0, c.y), ST_STONE)
	_box_at(root, Vector3(s.x, y1 - fl, s.y), Vector3(c.x, (fl + y1) / 2.0, c.y), ST_DARK)
	for bnd: Array in bands:
		var y0: float = bnd[0]
		var yb: float = bnd[1]
		B.mesh(root, B.boxm(Vector3(s.x + 0.06, yb - y0, s.y + 0.06)), Vector3(c.x, (y0 + yb) / 2.0, c.y), ST_OCHRE)
		var k := 1
		while y0 + k * 0.2 < yb - 0.06:
			B.mesh(root, B.boxm(Vector3(s.x + 0.1, 0.035, s.y + 0.1)), Vector3(c.x, y0 + k * 0.2, c.y), ST_OCHRE.darkened(0.22))
			k += 1
		for yy: float in [y0, yb]:
			B.mesh(root, B.boxm(Vector3(s.x + 0.1, 0.07, s.y + 0.1)), Vector3(c.x, yy, c.y), ST_TRIM)
	for ty: float in trims:
		B.mesh(root, B.boxm(Vector3(s.x + 0.08, 0.07, s.y + 0.08)), Vector3(c.x, ty, c.y), ST_TRIM)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.2, y1 - fl, 0.2)), Vector3(c.x + sx * s.x / 2.0, (fl + y1) / 2.0, c.y + sz * s.y / 2.0), ST_TRIM)
	B.mesh(root, B.boxm(Vector3(s.x + 0.12, 0.14, s.y + 0.12)), Vector3(c.x, fl + 0.07, c.y), ST_TRIM)


## Kupera tasomonikulmio (pisteet kehän järjestyksessä) molemmin puolin näkyväksi: kolmiot kumpaankin kiertosuuntaan ja
## tasaiset normaalit, jolloin kumpikin puoli valaistaan oikein.
func _st_poly(root: Node3D, vs: Array, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(1, vs.size() - 1):
		for q in [vs[0], vs[i], vs[i + 1], vs[0], vs[i + 1], vs[i]]:
			st.add_vertex(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.mat(col)
	root.add_child(mi)


## Harjakatto kahtena lappeena: along_x = harja X:n suuntaan (a = x, c = z), muuten Z:n suuntaan (a = z, c = x). Harja
## kohdassa c = rc korkeudella ry, räystäät kohdissa e0 ja e1 korkeuksilla y0 ja y1, päät a0 ja a1.
func _st_gable(root: Node3D, along_x: bool, a0: float, a1: float, rc: float, ry: float, e0: float, y0: float, e1: float, y1: float) -> void:
	var p := func(a: float, c: float, y: float) -> Vector3: return Vector3(a, y, c) if along_x else Vector3(c, y, a)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in [[e0, y0], [e1, y1]]:
		_quad(st, p.call(a0, e[0], e[1]), p.call(a1, e[0], e[1]), p.call(a1, rc, ry), p.call(a0, rc, ry))
	_roof_mesh(root, st)


## Poikkipäädyn kolmio (p0, p1 alakulmat, apex huippu symmetrisesti keskellä) okrana suomupaanuna: vaakasuorat
## varjoviivat 0,2 m välein kolmion leveydeltä.
func _st_gable_face(root: Node3D, p0: Vector3, p1: Vector3, apex: Vector3, out: Vector3) -> void:
	_st_poly(root, [p0 + out * 0.02, p1 + out * 0.02, apex + out * 0.02], ST_OCHRE)
	var d := (p1 - p0).normalized()
	var hgt := apex.y - p0.y
	var hw := p0.distance_to(p1) / 2.0
	var mid := (p0 + p1) / 2.0
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var k := 1
	while k * 0.2 < hgt - 0.3:
		var half := hw * (1.0 - k * 0.2 / hgt) - 0.05
		B.mesh(root, B.boxm(Vector3(half * 2.0, 0.035, 0.03)), mid + Vector3(0, k * 0.2, 0) + out * 0.04, ST_OCHRE.darkened(0.22), Vector3(0, yaw, 0))
		k += 1


## Vaaleat otsalaudat päädyn räystäältä harjalle (e0 ja e1 räystäsnurkat, apex harja) katon reunan alle.
func _st_barge(root: Node3D, e0: Vector3, apex: Vector3, e1: Vector3, out: Vector3) -> void:
	for e: Vector3 in [e0, e1]:
		_st_beam(root, e - Vector3(0, 0.13, 0), apex - Vector3(0, 0.13, 0), 0.26, 0.06, ST_TRIM, out)


## Laatikkopalkki pisteestä a pisteeseen b: leveys w seinän tasossa ja paksuus t suuntaan out (kohtisuorassa palkkiin).
func _st_beam(root: Node3D, a: Vector3, b: Vector3, w: float, t: float, col: Color, out: Vector3) -> void:
	var x := (b - a).normalized()
	var z := (out - x * out.dot(x)).normalized()
	var mi := MeshInstance3D.new()
	mi.mesh = B.boxm(Vector3(a.distance_to(b), w, t))
	mi.material_override = B.mat(col)
	mi.transform = Transform3D(Basis(x, z.cross(x), z), (a + b) / 2.0)
	root.add_child(mi)


## Solmu seinän pintaan: origo at, paikallinen +Z ulos (out), +Y ylös.
func _st_node(root: Node3D, at: Vector3, out: Vector3) -> Node3D:
	var n := Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), at)
	root.add_child(n)
	return n


## Ikkuna: at = alareunan keskikohta seinän pinnassa, out ulos. Vaaleat vuorilaudat, vesipelti ja otsalauta;
## alapuitteissa yksi lasi, välipuitteen yllä pienet ruudut (leveässä 2 × 2 kummassakin puitteessa).
func _st_win(root: Node3D, at: Vector3, out: Vector3, w: float, hgt: float) -> void:
	var n := _st_node(root, at, out)
	var t := 0.1
	B.mesh(n, B.boxm(Vector3(w, hgt, 0.04)), Vector3(0, hgt / 2.0, 0.0), ST_GLASS)
	for sx: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(t, hgt + t, 0.07)), Vector3(sx * (w + t) / 2.0, (hgt + t) / 2.0, 0.035), ST_TRIM)
	B.mesh(n, B.boxm(Vector3(w + 2.0 * t, t, 0.07)), Vector3(0, hgt + t / 2.0, 0.035), ST_TRIM)
	B.mesh(n, B.boxm(Vector3(w + 2.0 * t + 0.1, 0.06, 0.16)), Vector3(0, -0.03, 0.07), ST_TRIM)
	B.mesh(n, B.boxm(Vector3(w + 2.0 * t + 0.14, 0.07, 0.13)), Vector3(0, hgt + t + 0.035, 0.06), ST_TRIM)
	B.mesh(n, B.boxm(Vector3(w, 0.06, 0.05)), Vector3(0, 0.03, 0.03), ST_TRIM)
	var ty := hgt * 0.7
	B.mesh(n, B.boxm(Vector3(w, 0.06, 0.05)), Vector3(0, ty, 0.03), ST_TRIM)
	var uy := (ty + hgt) / 2.0
	B.mesh(n, B.boxm(Vector3(w, 0.045, 0.04)), Vector3(0, uy, 0.03), ST_TRIM)
	if w >= 0.62:
		B.mesh(n, B.boxm(Vector3(0.06, hgt, 0.05)), Vector3(0, hgt / 2.0, 0.03), ST_TRIM)
		for sx: float in [-1.0, 1.0]:
			B.mesh(n, B.boxm(Vector3(0.045, hgt - ty, 0.04)), Vector3(sx * w / 4.0, uy, 0.03), ST_TRIM)
	else:
		B.mesh(n, B.boxm(Vector3(0.045, hgt - ty, 0.04)), Vector3(0, uy, 0.03), ST_TRIM)


## Pieni ristikkoikkuna (päätykolmiot, tuuletusikkunat): keskipiste c, ruudukko vaaleista puitteista tummalla.
func _st_lattice(root: Node3D, c: Vector3, out: Vector3, w: float, hgt: float) -> void:
	_st_grid_win(root, c - Vector3(0, hgt / 2.0, 0), out, w, hgt, 4, 3)


## Ristikkoikkuna alareunan keskeltä at: cols × rows ruutua, vaalea kehys ja otsalauta.
func _st_grid_win(root: Node3D, at: Vector3, out: Vector3, w: float, hgt: float, cols: int, rows: int) -> void:
	var n := _st_node(root, at, out)
	B.mesh(n, B.boxm(Vector3(w, hgt, 0.04)), Vector3(0, hgt / 2.0, 0.0), ST_GLASS)
	B.mesh(n, B.boxm(Vector3(w + 0.16, hgt + 0.16, 0.03)), Vector3(0, hgt / 2.0, -0.005), ST_TRIM)
	for i in range(1, cols):
		B.mesh(n, B.boxm(Vector3(0.035, hgt, 0.05)), Vector3(-w / 2.0 + i * w / cols, hgt / 2.0, 0.025), ST_TRIM)
	for j in range(1, rows):
		B.mesh(n, B.boxm(Vector3(w, 0.035, 0.05)), Vector3(0, j * hgt / rows, 0.025), ST_TRIM)
	for e: Array in [[Vector3(w + 0.16, 0.08, 0.07), Vector3(0, hgt + 0.04, 0.035)], [Vector3(w + 0.16, 0.08, 0.07), Vector3(0, -0.04, 0.035)],
			[Vector3(0.08, hgt, 0.07), Vector3(-w / 2.0 - 0.04, hgt / 2.0, 0.035)], [Vector3(0.08, hgt, 0.07), Vector3(w / 2.0 + 0.04, hgt / 2.0, 0.035)]]:
		B.mesh(n, B.boxm(e[0]), e[1], ST_TRIM)


## Keskipäädyn shakkiruutuikkuna (2023 kuva): kolme osaa, kussakin 4 riviä × 3 ruutua vuorotellen lasia ja vaaleaa
## levyä, kehys ja välipuitteet, yllä hammaslistarivi. at = keskipiste päätykolmion pinnassa.
func _st_chess(root: Node3D, at: Vector3, out: Vector3) -> void:
	var n := _st_node(root, at, out)
	var q := 0.22
	var sw := 3.0 * q
	var tot := 3.0 * sw + 0.16
	B.mesh(n, B.boxm(Vector3(tot + 0.2, 4.0 * q + 0.2, 0.05)), Vector3(0, 0, 0.025), ST_TRIM)
	for s in 3:
		var x0 := -tot / 2.0 + 0.04 + s * (sw + 0.04)
		for r in 4:
			for cc in 3:
				var col := ST_GLASS if (r + cc + s) % 2 == 0 else Color(0.96, 0.95, 0.9)
				B.mesh(n, B.boxm(Vector3(q - 0.025, q - 0.025, 0.03)), Vector3(x0 + (cc + 0.5) * q, (r - 1.5) * q, 0.06), col)
	for x: float in [-tot / 2.0, tot / 2.0]:
		B.mesh(n, B.boxm(Vector3(0.08, 4.0 * q + 0.2, 0.08)), Vector3(x, 0, 0.05), ST_TRIM)
	for y: float in [-2.0 * q - 0.06, 2.0 * q + 0.06]:
		B.mesh(n, B.boxm(Vector3(tot + 0.2, 0.08, 0.1)), Vector3(0, y, 0.05), ST_TRIM)
	for k in 7:
		B.mesh(n, B.boxm(Vector3(0.13, 0.13, 0.08)), Vector3((k - 3) * 0.3, 2.0 * q + 0.42, 0.04), ST_TRIM)


## Päädyn harjan koristeristikko (kuningaspylväs, vaakapuu ja vinotuet) ja harjan piikki. s = koko.
func _st_apex(root: Node3D, apex: Vector3, out: Vector3, s: float) -> void:
	var n := _st_node(root, apex, out)
	B.mesh(n, B.boxm(Vector3(0.11, 1.35 * s, 0.11)), Vector3(0, -0.62 * s, 0), ST_TRIM)
	B.mesh(n, B.boxm(Vector3(1.3 * s, 0.1, 0.09)), Vector3(0, -1.05 * s, 0), ST_TRIM)
	for sx: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(0.08, 0.78 * s, 0.08)), Vector3(sx * 0.27 * s, -0.78 * s, 0), ST_TRIM, Vector3(0, 0, sx * 42.0))
		B.mesh(n, B.boxm(Vector3(0.12, 0.12, 0.05)), Vector3(sx * 0.33 * s, -0.86 * s, -0.02), ST_GLASS)
	B.mesh(n, B.cyl(0.0, 0.05, 0.7, 6), Vector3(0, 0.45, -0.3), ST_TRIM)


## Tiilipiippu katolla (juuri y0 katon sisällä, yläpää y1): ulkoneva tiilivyö ja harmaa pelti.
func _st_chimney(root: Node3D, u: float, v: float, y0: float, y1: float) -> void:
	B.mesh(root, B.boxm(Vector3(0.75, y1 - y0 + 0.6, 0.75)), Vector3(u, (y0 - 0.6 + y1) / 2.0, v), ST_BRICK)
	B.mesh(root, B.boxm(Vector3(0.9, 0.16, 0.9)), Vector3(u, y1 - 0.3, v), ST_BRICK.darkened(0.08))
	B.mesh(root, B.boxm(Vector3(0.96, 0.08, 0.96)), Vector3(u, y1 + 0.04, v), Color(0.35, 0.34, 0.33))


## Matala tuuletusikkuna lappeella (2023: kaksi kadun puolella): laatikko, ristikko ulos ja oma peltikatto.
func _st_vent(root: Node3D, u: float, v: float, y: float, out: Vector3) -> void:
	B.mesh(root, B.boxm(Vector3(1.1, 0.75, 1.0)), Vector3(u, y + 0.05, v), ST_DARK)
	_st_lattice(root, Vector3(u, y + 0.2, v) + out * 0.5, out, 0.85, 0.32)
	B.mesh(root, B.boxm(Vector3(1.25, 0.06, 1.2)), Vector3(u, y + 0.45, v), ST_ROOF, Vector3(-8.0 * out.z, 0, 8.0 * out.x))


## Seinän ulkonormaali sivulle a–b (poispäin keskustasta c).
func _st_normal(a: Vector2, b: Vector2, c: Vector2) -> Vector2:
	var d := (b - a).normalized()
	var n := Vector2(d.y, -d.x)
	return n if n.dot((a + b) / 2.0 - c) >= 0.0 else -n


## Seinästä seinään kulkevan monikulmion (poly, keskusta c) sivut seinälaatikoina y0:sta y1:een, ulkopinta grow m
## monikulmion viivan ulkopuolella. Palauttaa sivut: [keskikohta, ulkonormaali, suunta, pituus].
func _st_facets(root: Node3D, poly: Array, c: Vector2, y0: float, y1: float, col: Color, grow := 0.0) -> Array:
	var res: Array = []
	var th := 0.12
	for i in poly.size() - 1:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[i + 1]
		var d := (b - a).normalized()
		var n := _st_normal(a, b, c)
		var ln := a.distance_to(b)
		var m := (a + b) / 2.0
		var p := m + n * (grow - th / 2.0)
		B.mesh(root, B.boxm(Vector3(ln + 0.06 + grow * 2.0, y1 - y0, th)), Vector3(p.x, (y0 + y1) / 2.0, p.y), col, Vector3(0, rad_to_deg(atan2(-d.y, d.x)), 0))
		res.append([m, n, d, ln])
	return res


## Suomupaanuvyö monikulmion sivuille (y0–y1): okra kaista, varjoviivat ja reunalistat.
func _st_shingle_facets(root: Node3D, poly: Array, c: Vector2, y0: float, y1: float) -> void:
	_st_facets(root, poly, c, y0, y1, ST_OCHRE, 0.03)
	var k := 1
	while y0 + k * 0.2 < y1 - 0.06:
		_st_facets(root, poly, c, y0 + k * 0.2 - 0.0175, y0 + k * 0.2 + 0.0175, ST_OCHRE.darkened(0.22), 0.05)
		k += 1
	for yy: float in [y0, y1]:
		_st_facets(root, poly, c, yy - 0.035, yy + 0.035, ST_TRIM, 0.05)


## Monikulmion siirto ulospäin d m (keskustasta c poispäin), kulmissa jiiri; päätepisteet siirtyvät seinää pitkin.
func _st_offset(poly: Array, c: Vector2, d: float) -> Array:
	var ns: Array = []
	for i in poly.size() - 1:
		ns.append(_st_normal(poly[i], poly[i + 1], c))
	var res: Array = []
	for i in poly.size():
		var nv: Vector2
		if i == 0:
			nv = ns[0]
		elif i == poly.size() - 1:
			nv = ns[ns.size() - 1]
		else:
			var a: Vector2 = ns[i - 1]
			var b: Vector2 = ns[i]
			nv = (a + b) / (1.0 + a.dot(b))
		res.append((poly[i] as Vector2) + nv * d)
	return res


## Monitahoinen telttakatto seinään liittyvän monikulmion päälle: rings = [[ulospäin m, korkeus], ...] ulkoreunasta
## sisään (kellomainen loivempi räystäs), sitten lappeet huippuun apex. close: myös seinän puoleinen lape.
func _st_tent(root: Node3D, poly: Array, c: Vector2, apex: Vector3, rings: Array, close: bool) -> void:
	var rs: Array = []
	for r: Array in rings:
		var ring: Array = []
		for q: Vector2 in _st_offset(poly, c, r[0]):
			ring.append(Vector3(q.x, r[1], q.y))
		rs.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rs.size() - 1:
		var ra: Array = rs[k]
		var rb: Array = rs[k + 1]
		for i in ra.size() - 1:
			_quad(st, ra[i], ra[i + 1], rb[i + 1], rb[i])
	var last: Array = rs[rs.size() - 1]
	for i in last.size() - 1:
		for q in [last[i], last[i + 1], apex]:
			st.add_vertex(q)
	if close:
		for q in [last[last.size() - 1], last[0], apex]:
			st.add_vertex(q)
	_roof_mesh(root, st)


## Umpinainen kehystetty paneeli (erkkerin alakerta): vaalea kehys sivun keskelle m, leveys w, korkeudet y0–y1.
func _st_panel(root: Node3D, m: Vector2, n: Vector2, w: float, y0: float, y1: float) -> void:
	var node := _st_node(root, Vector3(m.x, y0, m.y), Vector3(n.x, 0, n.y))
	var hh := y1 - y0
	for sx: float in [-1.0, 1.0]:
		B.mesh(node, B.boxm(Vector3(0.1, hh, 0.05)), Vector3(sx * (w / 2.0 - 0.05), hh / 2.0, 0.02), ST_TRIM)
	B.mesh(node, B.boxm(Vector3(w, 0.1, 0.05)), Vector3(0, 0.05, 0.02), ST_TRIM)
	B.mesh(node, B.boxm(Vector3(w, 0.1, 0.05)), Vector3(0, hh - 0.05, 0.02), ST_TRIM)


func _st_collider(root: Node3D, c: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = c
	body.add_child(B.box_shape(size))
	root.add_child(body)


## Punaiset pariovet (at = kynnyksen keskikohta seinän pinnassa): ovilehdissä kaksi lasiruutua ja peili, vaaleat
## vuorilaudat ja otsalauta, transom = yläikkuna 2 × 4 ruutua (2023 kuva).
func _st_door(root: Node3D, at: Vector3, out: Vector3, w: float, hgt: float, transom: bool) -> void:
	var n := _st_node(root, at, out)
	var t := 0.12
	var th := 0.6 if transom else 0.0
	var tot := hgt + th
	B.mesh(n, B.boxm(Vector3(w, tot, 0.04)), Vector3(0, tot / 2.0, -0.03), Color(0.06, 0.05, 0.05))
	for sx: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(t, tot + t, 0.08)), Vector3(sx * (w + t) / 2.0, (tot + t) / 2.0, 0.04), ST_TRIM)
		var lc := sx * w / 4.0
		var lw := w / 2.0 - 0.04
		B.mesh(n, B.boxm(Vector3(lw, hgt, 0.06)), Vector3(lc, hgt / 2.0, 0.0), ST_DOOR)
		B.mesh(n, B.boxm(Vector3(lw - 0.2, hgt * 0.4, 0.07)), Vector3(lc, hgt * 0.68, 0.0), ST_GLASS)
		B.mesh(n, B.boxm(Vector3(0.04, hgt * 0.4, 0.08)), Vector3(lc, hgt * 0.68, 0.0), ST_DOOR)
		B.mesh(n, B.boxm(Vector3(lw - 0.22, hgt * 0.3, 0.075)), Vector3(lc, hgt * 0.22, 0.0), ST_DOOR.darkened(0.25))
		B.mesh(n, B.boxm(Vector3(0.04, 0.22, 0.06)), Vector3(sx * 0.09, hgt * 0.46, 0.05), Color(0.78, 0.7, 0.45))
	B.mesh(n, B.boxm(Vector3(w + 2.0 * t, t, 0.08)), Vector3(0, tot + t / 2.0, 0.04), ST_TRIM)
	B.mesh(n, B.boxm(Vector3(w + 2.0 * t + 0.16, 0.08, 0.14)), Vector3(0, tot + t + 0.04, 0.06), ST_TRIM)
	if transom:
		B.mesh(n, B.boxm(Vector3(w, 0.09, 0.08)), Vector3(0, hgt + 0.045, 0.03), ST_TRIM)
		B.mesh(n, B.boxm(Vector3(w, th - 0.09, 0.04)), Vector3(0, hgt + 0.09 + (th - 0.09) / 2.0, 0.0), ST_GLASS)
		for i in range(1, 4):
			B.mesh(n, B.boxm(Vector3(0.035, th - 0.09, 0.05)), Vector3(-w / 2.0 + i * w / 4.0, hgt + 0.09 + (th - 0.09) / 2.0, 0.02), ST_TRIM)
		B.mesh(n, B.boxm(Vector3(w, 0.035, 0.05)), Vector3(0, hgt + 0.09 + (th - 0.09) / 2.0, 0.02), ST_TRIM)


## Paikallinen maan korkeus kehyksen pisteessä (u, v).
func _st_ground(root: Node3D, p: Vector2) -> float:
	var w := root.transform * Vector3(p.x, 0, p.y)
	return h(w.x, w.z) - root.transform.origin.y


## Betoniportaat ovelta (at seinässä, out2 ulos) maahan: yläpäässä tasanne land m, askelmat 0,32 m ja nousu enintään
## 0,17 m, putkikaiteet kohdissa ±rail sivulle.
func _st_steps(root: Node3D, at: Vector2, out2: Vector2, width: float, fl: float, land: float, rail: float) -> void:
	var g := _st_ground(root, at + out2 * (land + 1.5))
	var n := maxi(1, ceili((fl - g) / 0.17))
	var rise := (fl - g) / n
	var yaw := rad_to_deg(atan2(out2.x, out2.y))
	for k in n:
		var y := fl - k * rise
		var d := land + k * 0.32
		var c := at + out2 * (d / 2.0)
		B.mesh(root, B.boxm(Vector3(width, y + 0.3, d)), Vector3(c.x, (y - 0.3) / 2.0, c.y), ST_STEP, Vector3(0, yaw, 0))
	var side := Vector2(-out2.y, out2.x)
	# Törmäys: tasanne ja askelmien nokkien kautta kulkeva luiska, leveys koko portaalta.
	var luiska := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for sd: float in [-0.5, 0.5]:
		for q: Vector2 in [Vector2(0, fl), Vector2(land, fl), Vector2(land + n * 0.32, g), Vector2(land + n * 0.32, g - 0.3), Vector2(0, g - 0.3)]:
			var c := at + out2 * q.x + side * sd * width
			pts.append(Vector3(c.x, q.y, c.y))
	luiska.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = luiska
	var kappale := StaticBody3D.new()
	kappale.add_child(cs)
	root.add_child(kappale)
	var dark := Color(0.15, 0.15, 0.15)
	var d_end := land + (n - 1) * 0.32 + 0.16
	for sd: float in [-1.0, 1.0]:
		var p0 := at + out2 * (land - 0.15) + side * sd * rail
		var p1 := at + out2 * d_end + side * sd * rail
		var top0 := Vector3(p0.x, fl + 0.95, p0.y)
		var top1 := Vector3(p1.x, fl - (n - 1) * rise + 0.95, p1.y)
		B.tube(root, Vector3(p0.x, fl, p0.y), top0, 0.03, dark)
		B.tube(root, Vector3(p1.x, top1.y - 0.95, p1.y), top1, 0.03, dark)
		B.tube(root, top0, top1, 0.03, dark)
		B.tube(root, top0 - _st_v3(out2) * 0.9, top0, 0.03, dark)


func _st_v3(v: Vector2) -> Vector3:
	return Vector3(v.x, 0, v.y)


## Syöksytorvi seinän vierellä (at seinässä, out2 ulos) räystäältä y_top maahan: yläpäässä mutka rännille ja alapäässä
## ulospäin kääntyvä suu.
func _st_pipe(root: Node3D, at: Vector2, out2: Vector2, y_top: float) -> void:
	var p := at + out2 * 0.14
	var g := _st_ground(root, p)
	var y0 := g + 0.45
	var q := p + out2 * 0.4
	var r := 0.065
	B.tube(root, Vector3(p.x, y0, p.y), Vector3(p.x, y_top - 0.35, p.y), r, ST_PIPE)
	B.tube(root, Vector3(p.x, y_top - 0.38, p.y), Vector3(q.x, y_top - 0.1, q.y), r, ST_PIPE)
	B.mesh(root, B.cyl(0.11, 0.07, 0.22, 8), Vector3(q.x, y_top - 0.05, q.y), ST_PIPE)
	var e := p + out2 * 0.32
	B.tube(root, Vector3(p.x, y0 + 0.03, p.y), Vector3(e.x, g + 0.12, e.y), r + 0.01, ST_PIPE)
	for k in int((y_top - y0) / 1.6):
		B.mesh(root, B.cyl(r + 0.015, r + 0.015, 0.05, 8), Vector3(p.x, y0 + 0.8 + k * 1.6, p.y), Color(0.6, 0.6, 0.58))


## Pyöreä kello (at keskipiste, out kellotaulun suunta): valkoinen taulu, tunti- ja minuuttimerkit, viisarit ja musta
## kehys; both = kaksipuolinen laiturikello.
func _st_clock(root: Node3D, at: Vector3, out: Vector3, r: float, both: bool) -> void:
	var n := _st_node(root, at, out)
	var dark := Color(0.08, 0.08, 0.08)
	B.mesh(n, B.cyl(r + 0.05, r + 0.05, 0.14 if both else 0.07, 28), Vector3(0, 0, 0.0 if both else 0.035), Color(0.12, 0.12, 0.13), Vector3(90, 0, 0))
	for sd: float in ([1.0, -1.0] if both else [1.0]):
		var z := sd * (0.072 if both else 0.075)
		B.mesh(n, B.cyl(r, r, 0.02, 28), Vector3(0, 0, z), Color(0.97, 0.97, 0.95), Vector3(90, 0, 0))
		var zf := z + sd * 0.015
		for k in 12:
			var a := k * PI / 6.0
			var ln := r * (0.16 if k % 3 == 0 else 0.1)
			B.mesh(n, B.boxm(Vector3(r * 0.06, ln, 0.01)), Vector3(sin(a) * sd, cos(a), 0) * (r * 0.86 - ln / 2.0) + Vector3(0, 0, zf), dark, Vector3(0, 0, -rad_to_deg(a) * sd))
		for hd: Array in [[deg_to_rad(-60.0), 0.5, 0.06], [deg_to_rad(36.0), 0.78, 0.04]]:  # noin 10.06
			var a: float = hd[0]
			var ln: float = r * float(hd[1])
			B.mesh(n, B.boxm(Vector3(r * float(hd[2]) * 1.4, ln, 0.012)), Vector3(sin(a) * sd, cos(a), 0) * (ln / 2.0 - r * 0.08) + Vector3(0, 0, zf + sd * 0.01), dark, Vector3(0, 0, -rad_to_deg(a) * sd))


## Aseman staattiset laatikko-, sylinteri- ja palloosat yhdeksi verteksivärimeshiksi (noin 3 000 erillistä osaa olisi
## yhtä monta piirtokutsua). Kyltit (Label3D), katot (varjostin), valaisinten hehku ja törmäyskappaleet jäävät.
func _st_merge(root: Node3D) -> void:
	if "--ei-yhdistelya" in OS.get_cmdline_user_args():  # kylttien mittaus (kyltit_kuvat.gd --tarkista) tarvitsee osat erikseen
		return
	var batch := B.Batch.new()
	var done: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		if not (mi.mesh is PrimitiveMesh) or m == null or m.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL \
				or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.emission_enabled or m.cull_mode != BaseMaterial3D.CULL_BACK:
			continue
		var xf := mi.transform
		var p := mi.get_parent()
		while p != root:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		batch.add(mi.mesh, xf, m.albedo_color)
		done.append(mi)
	if done.is_empty():
		return
	var merged := MeshInstance3D.new()
	merged.name = "Osat"
	merged.mesh = batch.commit()
	merged.material_override = B.vcol_srgb_mat()
	root.add_child(merged)
	for mi in done:
		mi.get_parent().remove_child(mi)
		mi.free()


## Katto molemmin puolin näkyväksi (metal_roof.gdshader ei ohita taustapintoja): kolmiot myös käännettyinä.
func _roof_mesh(root: Node3D, st: SurfaceTool) -> void:
	var arr: Array = st.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var both := SurfaceTool.new()
	both.begin(Mesh.PRIMITIVE_TRIANGLES)
	both.set_smooth_group(-1)
	for t in range(0, v.size() - 2, 3):
		for q in [v[t], v[t + 1], v[t + 2], v[t], v[t + 2], v[t + 1]]:
			both.add_vertex(q)
	both.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = both.commit()
	mi.material_override = B.shader_mat("res://shaders/metal_roof.gdshader", {"color": ST_ROOF})
	root.add_child(mi)


## Harjan koristekaide (pienet pystypinnat ja kaksi johdetta).
func _ridge_rail(root: Node3D, a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.5)
	for k in n + 1:
		B.mesh(root, B.boxm(Vector3(0.06, 0.55, 0.06)), a.lerp(b, float(k) / n) + Vector3(0, 0.28, 0), ST_TRIM)
	B.tube(root, a + Vector3(0, 0.55, 0), b + Vector3(0, 0.55, 0), 0.04, ST_TRIM)
	B.tube(root, a + Vector3(0, 0.1, 0), b + Vector3(0, 0.1, 0), 0.04, ST_TRIM)


## 70–80-luvun puomivalaisin: korkea harmaa pylväs ja kaareva puomi, valaisinkupu puomin päässä. double = kaksihaarainen.
func _boom_lamp(parent: Node3D, at: Vector3, dir: Vector3, hgt: float, double := false) -> void:
	var y := 0.0
	if parent == self:
		y = h(at.x, at.z)
	var p := at + Vector3(0, y, 0)
	B.mesh(parent, B.cyl(0.08, 0.13, hgt, 8), p + Vector3(0, hgt / 2.0, 0), Color(0.6, 0.62, 0.62))
	for sd: float in ([-1.0, 1.0] if double else [1.0]):
		var d := dir * sd
		var prev := p + Vector3(0, hgt - 0.3, 0)
		for k in range(1, 6):
			var t := k / 5.0
			var q := p + Vector3(0, hgt - 0.3 + sin(t * PI * 0.5) * 0.6, 0) + d * (t * 1.8)
			B.tube(parent, prev, q, 0.045, Color(0.6, 0.62, 0.62))
			prev = q
		B.mesh(parent, B.boxm(Vector3(0.55, 0.16, 0.3)), prev + d * 0.2 + Vector3(0, -0.05, 0), Color(0.35, 0.36, 0.37), Vector3(0, rad_to_deg(atan2(d.x, d.z)), 0))
		var glow := B.mesh(parent, B.boxm(Vector3(0.45, 0.04, 0.24)), prev + d * 0.2 + Vector3(0, -0.14, 0), Color(1.0, 0.92, 0.7), Vector3(0, rad_to_deg(atan2(d.x, d.z)), 0))
		glow.material_override = B.unshaded(Color(1.0, 0.92, 0.7))


func _bench(parent: Node3D, at: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	for k in 3:
		B.mesh(n, B.boxm(Vector3(1.8, 0.05, 0.12)), Vector3(0, 0.45, -0.15 + k * 0.15), Color(0.85, 0.7, 0.2))
	for k in 2:
		B.mesh(n, B.boxm(Vector3(1.8, 0.1, 0.04)), Vector3(0, 0.65 + k * 0.16, -0.27), Color(0.85, 0.7, 0.2))
	for sx: float in [-0.8, 0.8]:
		B.mesh(n, B.boxm(Vector3(0.06, 0.45, 0.4)), Vector3(sx, 0.22, -0.05), Color(0.2, 0.2, 0.22))


func _flower_pot(parent: Node3D, at: Vector3) -> void:
	B.mesh(parent, B.cyl(0.55, 0.45, 0.5, 12), at + Vector3(0, 0.25, 0), Color(0.68, 0.67, 0.64))
	B.mesh(parent, B.cyl(0.5, 0.5, 0.05, 12), at + Vector3(0, 0.49, 0), Color(0.3, 0.22, 0.14))
	var cols := [Color(0.85, 0.1, 0.15), Color(0.95, 0.95, 0.95), Color(0.9, 0.3, 0.5)]
	for k in 9:
		var a := k * 2.4
		var r := 0.12 + (k % 3) * 0.12
		var f := B.mesh(parent, B.sphere(0.09, 6), at + Vector3(cos(a) * r, 0.58, sin(a) * r), cols[k % 3])
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	B.mesh(parent, B.sphere(0.36, 8), at + Vector3(0, 0.55, 0), Color(0.2, 0.42, 0.18)).scale = Vector3(1, 0.4, 1)


func _bicycle(parent: Node3D, at: Vector3, yaw: float, k: int) -> void:
	var laji: String = ["miesten", "naisten", "jopo", "naisten", "miesten", "jopo"][k % 6]
	var vari: Color = [Color(0.1, 0.22, 0.14), Color(0.55, 0.06, 0.08), Color(0.9, 0.62, 0.08), Color(0.1, 0.16, 0.38), Color(0.09, 0.09, 0.1), Color(0.12, 0.42, 0.62)][k % 6]
	var n := Polkupyora.rakenna(parent, laji, vari, {"tuki": true, "kori": k % 6 == 1})
	n.position = at
	n.rotation.y = yaw


## Harjakatto laatikon päälle (harja X:n suuntaan), räystäät 0,6 m, harjan koristepalkki.
func _roof_box(root: Node3D, s: Vector3, c: Vector3, col: Color, steep: float, gable_col := Color(0.56, 0.58, 0.58)) -> void:
	var hz := s.z / 2.0 + 0.6
	var hx := s.x / 2.0 + 0.6
	var y0 := c.y + s.y / 2.0
	var rise := s.z / 2.0 * steep
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := func(u: float, v: float, y: float) -> Vector3: return Vector3(c.x + u, y, c.z + v)
	for v in [p.call(-hx, -hz, y0 - 0.3), p.call(hx, -hz, y0 - 0.3), p.call(hx, 0, y0 + rise),
			p.call(-hx, -hz, y0 - 0.3), p.call(hx, 0, y0 + rise), p.call(-hx, 0, y0 + rise),
			p.call(-hx, hz, y0 - 0.3), p.call(-hx, 0, y0 + rise), p.call(hx, 0, y0 + rise),
			p.call(-hx, hz, y0 - 0.3), p.call(hx, 0, y0 + rise), p.call(hx, hz, y0 - 0.3)]:
		st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := B.mat(col)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root.add_child(mi)
	# Päätykolmiot seinän värillä.
	var gst := SurfaceTool.new()
	gst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-1.0, 1.0]:
		for v in [p.call(sx * s.x / 2.0, -s.z / 2.0, y0), p.call(sx * s.x / 2.0, s.z / 2.0, y0), p.call(sx * s.x / 2.0, 0, y0 + rise - 0.3)]:
			gst.add_vertex(v)
	gst.generate_normals()
	var gi := MeshInstance3D.new()
	gi.mesh = gst.commit()
	var gm := B.mat(gable_col)
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gi.material_override = gm
	root.add_child(gi)
	B.mesh(root, B.boxm(Vector3(s.x + 1.6, 0.18, 0.18)), Vector3(c.x, y0 + rise + 0.08, c.z), Color(0.93, 0.88, 0.72))


## Kajaanin kirkko (J. Ahrenberg 1896): päätytornillinen kolmilaivainen puinen pitkäkirkko, uusgotiikka (fi.wikipedia).
## Esikuvat Wikimedia Commons (Kajaani Church 01, Kajaanin kirkko 1994, Kajaani-Kirche 1975): kermanvalkea laudoitus ja
## punaruskeat listat ja pilarit, keskilaiva korkea ja jyrkkä tumma peltikatto, matalammat sivulaivat pulpettikatoin,
## jokaisen ikkunavälin päällä pieni koristepääty (wimperg), päätyseinässä iso suippokaari-ikkuna ja kolme pientä päätyä
## kolmen oven yllä, torni päätyseinän kulmassa: neliörunko, kellokerros neljällä päädyllä, kellolyhty ja suippo ristillä.
## Kehys: +X kirkon pituus (torni ja pääovet -X-päädyssä), +Z poispäin torista (oikeakätinen, torni toria kohti -Z).
## Tarkennettu Visit Kajaanin kuvista (2022, alttaripääty ja sivu): valkoinen laudoitus ja lohenpunertavan ruskeat listat,
## tumman ruskeanharmaa katto ja harjakaide, tuuliluutien koristehampaat ja ristit päätyjen huipuilla, pilarien päissä
## koristepiikit ja vinot tukipilarit, alttaripäädyssä kolmiosainen suippokaari-ikkuna ja ruutukoristeet sekä matala
## sakaristo aumakatoin ja pienin päädyin; torni hoikka ja noin kaksi kertaa harjan korkuinen, ei kelloa.
func _build_church() -> void:
	var bd := _bld(CHURCH_ID)
	if bd.is_empty():
		return
	var pts := _pts(bd.pts)
	var obb := _obb(pts)
	var base := _base_of(pts)
	var xf := _frame(obb, base, TORI)
	# _frame antaa peilatun kehyksen (X, Y, -Z): kaksipuolisessa materiaalissa ulkopinnat näkyivät takapintoina ja
	# Godot käänsi niiden normaalit sisään (seinät harmaina varjossa). Kirkolle oikeakätinen kehys: +Z poispäin torista,
	# torni toria kohti (-Z) kuten kuvissa.
	if xf.basis.determinant() < 0.0:
		xf.basis.z = -xf.basis.z
	var root := Node3D.new()
	root.name = "Kirkko"
	root.transform = xf
	add_child(root)
	var L: float = (obb.size as Vector2).x * 0.9
	var D: float = (obb.size as Vector2).y * 0.9
	# 90-luvun väritys (Commons KajaaniKirche.jpg, heinäkuu 1998): vaalea kermankeltainen seinä ja keskiruskeat listat;
	# nykyinen valkoinen ja lohenpunainen on 2010-luvun asu.
	var cols := {"cream": Color(0.92, 0.85, 0.68), "trim": Color(0.55, 0.4, 0.26), "roof": Color(0.29, 0.26, 0.25),
		"glass": Color(0.16, 0.2, 0.28), "door": Color(0.55, 0.37, 0.2), "stone": Color(0.5, 0.48, 0.45), "gold": Color(0.85, 0.7, 0.3),
		"iron": Color(0.17, 0.16, 0.16)}
	var sts := {}
	var tri_used := {}
	var tris := {}  # kolmiot omiin pintoihinsa: samaan SurfaceTooliin append_from:lla lisätyt laatikot hävittivät ne (katto puuttui)
	for k: String in cols:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts[k] = st
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		tris[k] = st2
	# Laatikko ja kolmio yhteisiin pintoihin (vähän piirtokutsuja): rot = Euler-asteet.
	var box := func(k: String, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
		(sts[k] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(size)), 0, Transform3D(Basis.from_euler(rot * PI / 180.0), pos))
	# Kolmion normaali ulospäin viitepisteestä (vaakatasossa; vaakapinnalla ylös): materiaali on kaksipuolinen, mutta
	# valaistus käyttää normaalia, ja kehys on peilattu (_frame), joten kiertosuunnasta laskettu normaali osoitti osassa
	# päätykolmioista sisään ja ne hehkuivat varjossa valkoisina.
	var tri_r := func(k: String, a: Vector3, b: Vector3, c: Vector3, ref: Vector3) -> void:
		var st: SurfaceTool = tris[k]
		tri_used[k] = true
		var n := (b - a).cross(c - a).normalized()
		var out := (a + b + c) / 3.0 - ref
		out.y = 0.0
		if out.length() < 0.01 or absf(n.y) > 0.9:
			out = Vector3.UP
		var vs := [a, b, c]
		if n.dot(out) < 0.0:
			n = -n
		else:
			vs = [a, c, b]  # Godot: etupinta myötäpäivään, eli ristitulo osoittaa normaalista poispäin
		for v in vs:
			st.set_normal(n)
			st.add_vertex(v)
	var tri := func(k: String, a: Vector3, b: Vector3, c: Vector3) -> void:
		tri_r.call(k, a, b, c, Vector3.ZERO)
	var quad := func(k: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		tri_r.call(k, a, b, c, Vector3.ZERO)
		tri_r.call(k, a, c, d, Vector3.ZERO)
	# Suippokaari-ikkuna: listakehys, lasi ja kärki (45° kierretty neliö), seinän normaali n (+X, -X, +Z tai -Z).
	var lancet := func(at: Vector3, n: Vector3, w: float, hgt: float) -> void:
		box.call("trim", Vector3(w + 0.3, hgt + 0.2, 0.08) if absf(n.z) > 0.5 else Vector3(0.08, hgt + 0.2, w + 0.3), at + n * 0.04)
		box.call("glass", Vector3(w, hgt, 0.1) if absf(n.z) > 0.5 else Vector3(0.1, hgt, w), at + n * 0.05)
		var tip := at + Vector3(0, hgt / 2.0, 0) + n * 0.05
		var zf := absf(n.z) > 0.5  # seinä Z- vai X-suuntaan: neliö kierretään seinän tasossa 45° (kärki ylös)
		var s1 := (w + 0.3) * 0.72
		var s2 := w * 0.72
		box.call("trim", Vector3(s1, s1, 0.08) if zf else Vector3(0.08, s1, s1), tip + n * -0.01, Vector3(0, 0, 45) if zf else Vector3(45, 0, 0))
		box.call("glass", Vector3(s2, s2, 0.1) if zf else Vector3(0.1, s2, s2), tip, Vector3(0, 0, 45) if zf else Vector3(45, 0, 0))
		box.call("trim", Vector3(0.06, hgt, 0.12) if absf(n.z) > 0.5 else Vector3(0.12, hgt, 0.06), at + n * 0.07)  # keskipuite
	var Wc := D * 0.5  # keskilaiva
	var wall_a := 7.0  # sivulaivojen räystäs: kaksi ikkunariviä (trip.com-kuvat)
	var wall_c := 10.2  # keskilaivan räystäs (kuvissa iso katto alkaa heti sivulaivan päätyjen yläpuolelta)
	var meet := 9.4  # sivulaivan katto keskilaivan seinässä
	# Sokkeli, sivulaivat ja keskilaiva (seinät), törmäys koko jalanjäljelle.
	box.call("stone", Vector3(L + 0.4, 0.6, D + 0.4), Vector3(0, 0.3, 0))
	box.call("cream", Vector3(L, wall_a, D), Vector3(0, 0.6 + wall_a / 2.0 - 0.3, 0))
	box.call("cream", Vector3(L, wall_c, Wc), Vector3(0, wall_c / 2.0 + 0.3, 0))
	var body := StaticBody3D.new()
	body.add_child(B.box_shape(Vector3(L, wall_c, D), Vector3(0, wall_c / 2.0, 0)))
	root.add_child(body)
	# Sivulaivojen pulpettikatot ja niiden päätykolmiot.
	for sz: float in [-1.0, 1.0]:
		var o := sz * (D / 2.0 + 0.5)
		var i := sz * Wc / 2.0
		quad.call("roof", Vector3(-L / 2.0 - 0.4, wall_a + 0.15, o), Vector3(L / 2.0 + 0.4, wall_a + 0.15, o),
			Vector3(L / 2.0 + 0.4, meet, i), Vector3(-L / 2.0 - 0.4, meet, i))
		for sx: float in [-1.0, 1.0]:
			tri.call("cream", Vector3(sx * L / 2.0, wall_a + 0.3, sz * D / 2.0), Vector3(sx * L / 2.0, wall_a + 0.3, i), Vector3(sx * L / 2.0, meet, i))
	# Keskilaivan jyrkkä harjakatto ja päätykolmiot.
	var rise := Wc / 2.0 * 1.7
	var ytop := wall_c + 0.3
	for sz: float in [-1.0, 1.0]:
		quad.call("roof", Vector3(-L / 2.0 - 0.5, ytop - 0.2, sz * (Wc / 2.0 + 0.6)), Vector3(L / 2.0 + 0.5, ytop - 0.2, sz * (Wc / 2.0 + 0.6)),
			Vector3(L / 2.0 + 0.5, ytop + rise, 0), Vector3(-L / 2.0 - 0.5, ytop + rise, 0))
	for sx: float in [-1.0, 1.0]:
		tri.call("cream", Vector3(sx * L / 2.0, ytop, -Wc / 2.0), Vector3(sx * L / 2.0, ytop, Wc / 2.0), Vector3(sx * L / 2.0, ytop + rise - 0.3, 0))
		# Päätylaudat (vaakalistat ja vinot räystäslaudat).
		for sz: float in [-1.0, 1.0]:
			var a := Vector3(sx * (L / 2.0 + 0.45), ytop - 0.2, sz * (Wc / 2.0 + 0.6))
			var b := Vector3(sx * (L / 2.0 + 0.45), ytop + rise, 0)
			var mid := (a + b) / 2.0
			box.call("trim", Vector3(0.12, 0.35, a.distance_to(b)), mid, Vector3(-rad_to_deg(atan2(b.y - a.y, b.z - a.z)), 0, 0))
			# Tuuliluudan koristehampaat (kuvan pitsimäinen räystäslauta): riippuvat lautapiikit 0,6 m välein.
			var nt := int(a.distance_to(b) / 0.6)
			for t in range(1, nt):
				var q := a.lerp(b, float(t) / nt)
				box.call("trim", Vector3(0.06, 0.55 if t % 2 == 0 else 0.35, 0.07), q + Vector3(sx * 0.02, -0.4, 0))
		box.call("trim", Vector3(0.12, 0.25, Wc + 0.4), Vector3(sx * (L / 2.0 + 0.06), ytop + 0.05, 0))
		# Risti päädyn huipussa.
		var cp := Vector3(sx * (L / 2.0 + 0.3), ytop + rise, 0)
		box.call("iron", Vector3(0.1, 1.9, 0.1), cp + Vector3(0, 0.95, 0))
		box.call("iron", Vector3(0.1, 0.1, 0.9), cp + Vector3(0, 1.35, 0))
	box.call("trim", Vector3(L + 1.2, 0.2, 0.2), Vector3(0, ytop + rise + 0.08, 0))  # harjalista
	# Harjakaide (kuva): pystypinnat 1,2 m välein ja johde.
	box.call("iron", Vector3(L, 0.05, 0.05), Vector3(0, ytop + rise + 0.6, 0))
	for k in int(L / 1.2) + 1:
		box.call("iron", Vector3(0.04, 0.5, 0.04), Vector3(-L / 2.0 + k * L / int(L / 1.2), ytop + rise + 0.38, 0))
	# Sivuseinät: ikkunavälit pilarein, kahdet suippokaari-ikkunat, pieni pääty (wimperg) välin yllä ja ylälaivan pyöröikkunat.
	var n := maxi(3, int(L / 4.4))
	for sz: float in [-1.0, 1.0]:
		var zw := sz * (D / 2.0)
		for k in n + 1:
			var x := -L / 2.0 + k * L / n
			box.call("trim", Vector3(0.35, wall_a + 1.6, 0.35), Vector3(x, (wall_a + 1.6) / 2.0 + 0.3, zw + sz * 0.12))
			# Koristepiikki pilarin päässä ja vino tukipilari sokkelista räystään alle (kuvat).
			B.mesh(root, B.cyl(0.0, 0.26, 1.4, 4), Vector3(x, wall_a + 1.9 + 0.7, zw + sz * 0.12), cols.roof, Vector3(0, 45, 0))
			var bp0 := Vector3(x, 0.6, zw + sz * 1.1)
			var bp1 := Vector3(x, wall_a - 0.6, zw + sz * 0.15)
			box.call("trim", Vector3(0.3, bp0.distance_to(bp1), 0.22), (bp0 + bp1) / 2.0, Vector3(rad_to_deg(atan2(bp1.z - bp0.z, bp1.y - bp0.y)), 0, 0))  # Y-akseli suuntaan (0, dy, dz)
		for k in n:
			var x := -L / 2.0 + (k + 0.5) * L / n
			# Ikkunavälissä kaksi riviä (kuvat): alhaalla kolme suippokaari-ikkunaa, ylhäällä kolmiosainen ikkuna päätyyn asti.
			for dx: float in [-0.8, 0.0, 0.8]:
				lancet.call(Vector3(x + dx, 2.4, zw), Vector3(0, 0, sz), 0.55, 1.8)
				lancet.call(Vector3(x + dx, 5.8 + (0.35 if dx == 0.0 else 0.0), zw), Vector3(0, 0, sz), 0.62 if dx == 0.0 else 0.55, 3.0 if dx == 0.0 else 2.4)
			box.call("trim", Vector3(3.2, 0.16, 0.1), Vector3(x, 3.75, zw + sz * 0.08))
			# Pääty (wimperg) räystään yli, punaruskeat reunalaudat ja risti huipussa.
			var g0 := Vector3(x - 1.75, wall_a - 0.1, zw + sz * 0.02)  # seinän tasossa: yläikkuna näkyy edessä
			var g1 := Vector3(x + 1.75, wall_a - 0.1, zw + sz * 0.02)
			var g2 := Vector3(x, wall_a + 3.0, zw + sz * 0.02)
			tri.call("cream", g0, g1, g2)
			for e: Array in [[g0, g2], [g1, g2]]:
				var a: Vector3 = e[0]
				var b: Vector3 = e[1]
				box.call("trim", Vector3(a.distance_to(b), 0.22, 0.1), (a + b) / 2.0 + Vector3(0, 0, sz * 0.03), Vector3(0, 0, rad_to_deg(atan2(b.y - a.y, b.x - a.x))))
			box.call("trim", Vector3(3.5, 0.2, 0.12), Vector3(x, wall_a - 0.1, zw + sz * 0.1))
			box.call("iron", Vector3(0.07, 0.9, 0.07), g2 + Vector3(0, 0.45, sz * 0.02))
			box.call("iron", Vector3(0.45, 0.07, 0.07), g2 + Vector3(0, 0.6, sz * 0.02))
		box.call("trim", Vector3(L + 0.2, 0.18, 0.12), Vector3(0, 0.75, zw + sz * 0.06))  # sokkelilista
		box.call("trim", Vector3(L + 0.2, 0.18, 0.12), Vector3(0, wall_a - 0.2, zw + sz * 0.06))
	# Pääty (-X): iso kolmiosainen suippokaari-ikkuna, ruusuke, kolme ovea pienine päätyineen ja portaat.
	var fx := -L / 2.0
	var fn := Vector3(-1, 0, 0)
	lancet.call(Vector3(fx, 7.6, 0), fn, 1.1, 4.2)
	for dz: float in [-1.3, 1.3]:
		lancet.call(Vector3(fx, 7.2, dz), fn, 0.7, 3.4)
	box.call("trim", Vector3(0.12, 0.25, D + 0.2), Vector3(fx - 0.06, 5.6, 0))  # vyölista ovien yllä
	# Kaarivyö räystään korkeudella (kuva: rivi pieniä kaaria listojen välissä).
	box.call("trim", Vector3(0.12, 0.18, D + 0.2), Vector3(fx - 0.06, wall_a - 0.55, 0))
	box.call("trim", Vector3(0.12, 0.18, D + 0.2), Vector3(fx - 0.06, wall_a + 0.15, 0))
	for k in int(D / 0.5):
		box.call("trim", Vector3(0.08, 0.32, 0.32), Vector3(fx - 0.06, wall_a - 0.2, -D / 2.0 + 0.25 + k * 0.5), Vector3(45, 0, 0))
	for k in 3:
		var dz := (k - 1) * 2.0
		box.call("trim", Vector3(0.1, 2.9, 1.5), Vector3(fx - 0.05, 1.95, dz))
		box.call("door", Vector3(0.12, 2.6, 1.2), Vector3(fx - 0.07, 1.85, dz))
		box.call("trim", Vector3(0.14, 2.6, 0.06), Vector3(fx - 0.08, 1.85, dz))
		var a := Vector3(fx - 0.12, 3.35, dz - 1.0)
		var b := Vector3(fx - 0.12, 3.35, dz + 1.0)
		var c := Vector3(fx - 0.12, 5.3, dz)
		tri.call("cream", a, b, c)
		for e: Array in [[a, c], [b, c]]:
			var p0: Vector3 = e[0]
			var p1: Vector3 = e[1]
			box.call("trim", Vector3(0.1, 0.2, p0.distance_to(p1)), (p0 + p1) / 2.0 + Vector3(-0.03, 0, 0), Vector3(-rad_to_deg(atan2(p1.y - p0.y, p1.z - p0.z)), 0, 0))
		box.call("gold", Vector3(0.05, 0.5, 0.05), c + Vector3(-0.04, 0.3, 0))
	for k in 4:
		box.call("stone", Vector3(1.4 - k * 0.3, 0.16, 6.8 - k * 0.2), Vector3(fx - 1.0 + k * 0.3, 0.08 + k * 0.16, 0))
	# Alttaripääty (+X) kuvan mukaan: iso kolmiosainen suippokaari-ikkuna, ruutukoristeet ja vyölista; edessä matala
	# sakaristo aumakatoin, edessä ja sivuilla pienet päädyt, ovi portaineen.
	var ex := L / 2.0
	var en := Vector3(1, 0, 0)
	lancet.call(Vector3(ex, 9.2, 0), en, 1.0, 4.8)
	for dz: float in [-1.25, 1.25]:
		lancet.call(Vector3(ex, 8.8, dz), en, 0.72, 4.0)
	for dz: float in [-3.3, 3.3]:
		box.call("trim", Vector3(0.08, 0.75, 0.75), Vector3(ex + 0.05, 9.4, dz), Vector3(45, 0, 0))  # ruutukoriste
		lancet.call(Vector3(ex, 2.6, signf(dz) * (Wc * 0.425 + 1.3)), en, 0.6, 2.0)  # sakariston sivuilla
	box.call("trim", Vector3(0.12, 0.22, D + 0.2), Vector3(ex + 0.06, 6.4, 0))
	var aw := Wc * 0.85  # sakariston leveys
	var ad := 3.8
	var ah := 4.0
	var ay := 0.3 + ah  # räystäs
	box.call("cream", Vector3(ad, ah, aw), Vector3(ex + ad / 2.0, 0.3 + ah / 2.0, 0))
	box.call("stone", Vector3(ad + 0.3, 0.6, aw + 0.3), Vector3(ex + ad / 2.0, 0.3, 0))
	var abody := StaticBody3D.new()
	abody.add_child(B.box_shape(Vector3(ad, ah + 0.3, aw), Vector3(ex + ad / 2.0, (ah + 0.3) / 2.0, 0)))
	root.add_child(abody)
	for cz: float in [-1.0, 1.0]:
		box.call("trim", Vector3(0.3, ah, 0.3), Vector3(ex + ad, 0.3 + ah / 2.0, cz * aw / 2.0))
	box.call("trim", Vector3(0.14, 0.2, aw + 0.3), Vector3(ex + ad + 0.06, ay - 0.15, 0))
	box.call("trim", Vector3(0.14, 0.2, aw + 0.3), Vector3(ex + ad + 0.06, 0.9, 0))
	lancet.call(Vector3(ex + ad, 2.4, -aw / 4.0), en, 0.6, 1.8)
	box.call("trim", Vector3(0.1, 2.5, 1.3), Vector3(ex + ad + 0.05, 1.55, aw / 4.0))
	box.call("door", Vector3(0.12, 2.2, 1.0), Vector3(ex + ad + 0.07, 1.4, aw / 4.0))
	for k in 3:
		box.call("stone", Vector3(1.0 - k * 0.3, 0.16, 1.6), Vector3(ex + ad + 0.5 - k * 0.15, 0.08 + k * 0.16, aw / 4.0))
	for sz: float in [-1.0, 1.0]:
		lancet.call(Vector3(ex + ad / 2.0, 2.4, sz * aw / 2.0), Vector3(0, 0, sz), 0.6, 1.8)
	# Aumakatto: etulape ja kaksi lonkkaa, harja kiinni pääty-seinässä.
	var ao := 0.35
	var ar := 1.7
	var fa := Vector3(ex + ad + ao, ay, -aw / 2.0 - ao)
	var fb := Vector3(ex + ad + ao, ay, aw / 2.0 + ao)
	var rta := Vector3(ex + 0.05, ay + ar, -aw / 2.0 + ad * 0.4)
	var rtb := Vector3(ex + 0.05, ay + ar, aw / 2.0 - ad * 0.4)
	quad.call("roof", fa, fb, rtb, rta)
	for sz: float in [-1.0, 1.0]:
		var e0 := Vector3(ex + 0.05, ay, sz * (aw / 2.0 + ao))
		var e1 := Vector3(ex + ad + ao, ay, sz * (aw / 2.0 + ao))
		quad.call("roof", e0, e1, fb if sz > 0.0 else fa, rtb if sz > 0.0 else rta)
	# Pienet päädyt räystään yli: edessä keskellä ja kummallakin sivulla, punaruskeat reunalaudat ja piikki.
	var gab := func(c0: Vector3, along: Vector3, out: Vector3, w: float, gh: float) -> void:
		var g0 := c0 - along * (w / 2.0) + out * 0.05
		var g1 := c0 + along * (w / 2.0) + out * 0.05
		var g2 := c0 + Vector3(0, gh, 0) + out * 0.05
		tri.call("cream", g0, g1, g2)
		for e: Array in [[g0, g2], [g1, g2]]:
			var p0: Vector3 = e[0]
			var p1: Vector3 = e[1]
			var dv := (p1 - p0)
			var tbasis := Basis(dv.normalized(), out.cross(dv.normalized()).normalized(), out)
			var bx := MeshInstance3D.new()
			bx.mesh = B.boxm(Vector3(dv.length() + 0.1, 0.2, 0.1))
			bx.material_override = B.mat(cols.trim)
			bx.transform = Transform3D(tbasis.orthonormalized(), (p0 + p1) / 2.0 + out * 0.04)
			root.add_child(bx)
		B.mesh(root, B.cyl(0.0, 0.14, 0.8, 4), g2 + Vector3(0, 0.4, 0), cols.roof, Vector3(0, 45, 0))
	gab.call(Vector3(ex + ad + ao * 0.5, ay - 0.1, 0), Vector3(0, 0, 1), en, 2.2, 1.6)
	for sz: float in [-1.0, 1.0]:
		gab.call(Vector3(ex + ad * 0.55, ay - 0.1, sz * (aw / 2.0 + ao * 0.5)), Vector3(1, 0, 0), Vector3(0, 0, sz), 1.8, 1.3)
	# Kulmatorni tornipäädyn toisessa kulmassa (-X, +Z): kahdeksankulmainen runko ja tumma suippokatto ristillä (trip.com
	# -kuvat). Harjalla ei ole kattoratsastajaa (Visit Kajaanin ja trip.comin kuvat 2022).
	var kt := Vector3(fx + 0.9, 0, D / 2.0 - 0.9)
	box.call("stone", Vector3(2.2, 0.6, 2.2), kt + Vector3(0, 0.3, 0))
	B.mesh(root, B.cyl(0.95, 0.95, wall_a + 1.2, 8), kt + Vector3(0, (wall_a + 1.2) / 2.0 + 0.3, 0), cols.cream, Vector3(0, 22.5, 0))
	for yy: float in [0.9, wall_a - 0.2, wall_a + 1.4]:
		B.mesh(root, B.cyl(1.05, 1.05, 0.2, 8), kt + Vector3(0, yy, 0), cols.trim, Vector3(0, 22.5, 0))
	B.mesh(root, B.cyl(0.0, 1.1, 6.8, 8), kt + Vector3(0, wall_a + 1.5 + 3.4, 0), cols.roof, Vector3(0, 22.5, 0))
	box.call("iron", Vector3(0.08, 1.2, 0.08), kt + Vector3(0, wall_a + 8.3 + 0.6, 0))
	box.call("iron", Vector3(0.08, 0.08, 0.6), kt + Vector3(0, wall_a + 8.3 + 0.85, 0))
	# Torni päätyseinän kulmassa (-X, -Z), kuvien mukaan hoikka ja noin kaksi kertaa harjan korkuinen: runko kahtena
	# kerroksena vyölistoin ja suippokaari-ikkunoin, kellokerros säleaukoin ja kulmapiikein, neljä koristepäätyä
	# ristikatoin, pieni kellolyhty kaari-aukoin ja kahdeksankulmainen tumma suippo ristillä. Ei kelloa (kuvat 2022).
	# -Z-kulma (toria kohti): pääovilta katsottuna vasemmalla kuten kuvissa.
	var tc := Vector3(fx + 1.0, 0, -D / 2.0 + 2.1)
	var tw := 4.2
	var ridge := ytop + rise
	var t1 := ridge * 0.97  # rungon yläreuna (kellokerroksen päädyt alkavat noin harjan korkeudelta)
	var tb := t1 + 4.2  # kellokerroksen yläreuna = päätyjen alareuna
	box.call("stone", Vector3(tw + 0.4, 0.6, tw + 0.4), tc + Vector3(0, 0.3, 0))
	box.call("cream", Vector3(tw, t1, tw), tc + Vector3(0, t1 / 2.0, 0))
	var tbody := StaticBody3D.new()
	tbody.add_child(B.box_shape(Vector3(tw, t1, tw), tc + Vector3(0, t1 / 2.0, 0)))
	root.add_child(tbody)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			box.call("trim", Vector3(0.36, t1, 0.36), tc + Vector3(cx * tw / 2.0, t1 / 2.0, cz * tw / 2.0))
	for yy: float in [5.6, t1 * 0.55, t1 - 0.15]:
		box.call("trim", Vector3(tw + 0.3, 0.25, tw + 0.3), tc + Vector3(0, yy, 0))
	var bw := tw - 0.2
	box.call("cream", Vector3(bw, tb - t1, bw), tc + Vector3(0, (t1 + tb) / 2.0, 0))
	box.call("trim", Vector3(bw + 0.35, 0.25, bw + 0.35), tc + Vector3(0, tb - 0.1, 0))
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			var cpos := tc + Vector3(cx * bw / 2.0, 0, cz * bw / 2.0)
			box.call("trim", Vector3(0.3, tb - t1 + 1.0, 0.3), cpos + Vector3(0, (t1 + tb + 1.0) / 2.0, 0))
			B.mesh(root, B.cyl(0.0, 0.22, 1.1, 4), cpos + Vector3(0, tb + 1.0 + 0.55, 0), cols.roof, Vector3(0, 45, 0))
	for dir: Vector3 in [Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var face := tc + dir * (tw / 2.0)
		lancet.call(face + Vector3(0, 3.0, 0), dir, 0.6, 1.8)
		# Ruusuike rungon keskivaiheilla ja sen yllä kolmiosainen suippokaariryhmä (tornipäädyn kuva).
		var rot := Vector3(0, 0, 90) if absf(dir.x) > 0.5 else Vector3(90, 0, 0)
		B.mesh(root, B.cyl(0.62, 0.62, 0.08, 16), face + dir * 0.05 + Vector3(0, ridge * 0.62, 0), cols.trim, rot)
		B.mesh(root, B.cyl(0.48, 0.48, 0.1, 16), face + dir * 0.06 + Vector3(0, ridge * 0.62, 0), cols.glass, rot)
		var side_t := Vector3(dir.z, 0, -dir.x)
		lancet.call(face + Vector3(0, ridge * 0.86, 0), dir, 0.55, 2.6)
		for sd: float in [-0.75, 0.75]:
			lancet.call(face + side_t * sd + Vector3(0, ridge * 0.86 - 0.3, 0), dir, 0.42, 2.0)
		# Kellokerroksen säleaukko: tumma suippokaari ja vaakasäleet.
		var fb2 := tc + dir * (bw / 2.0)
		lancet.call(fb2 + Vector3(0, t1 + 1.9, 0), dir, 1.0, 2.4)
		for k in 6:
			box.call("trim", Vector3(1.0, 0.07, 0.08) if absf(dir.z) > 0.5 else Vector3(0.08, 0.07, 1.0), fb2 + dir * 0.1 + Vector3(0, t1 + 0.9 + k * 0.4, 0))
		# Koristepääty kunkin sivun yllä, reunalaudat ja koristehampaat.
		var side := Vector3(dir.z, 0, -dir.x)
		var a := fb2 + side * (bw / 2.0 + 0.45) + Vector3(0, tb - 0.2, 0) + dir * 0.25
		var b := fb2 - side * (bw / 2.0 + 0.45) + Vector3(0, tb - 0.2, 0) + dir * 0.25
		var c := fb2 + Vector3(0, tb + 3.3, 0) + dir * 0.25
		tri_r.call("cream", a, b, c, tc)
		for e: Array in [[a, c], [b, c]]:
			var p0: Vector3 = e[0]
			var p1: Vector3 = e[1]
			for t in range(1, 6):
				box.call("trim", Vector3(0.06, 0.35, 0.06), p0.lerp(p1, t / 6.0) + dir * 0.08 + Vector3(0, -0.25, 0))
			var bx := MeshInstance3D.new()
			bx.mesh = B.boxm(Vector3(p0.distance_to(p1) + 0.1, 0.22, 0.1))
			bx.material_override = B.mat(cols.trim)
			var dv := (p1 - p0).normalized()
			bx.transform = Transform3D(Basis(dv, dir.cross(dv).normalized(), dir).orthonormalized(), (p0 + p1) / 2.0 + dir * 0.06)
			root.add_child(bx)
		lancet.call(fb2 + Vector3(0, tb + 0.95, 0), dir, 0.5, 1.1)
	# Ristikatto päätyjen yllä: kaksi harjakattoa ristiin.
	for ax: int in 2:
		for sg: float in [-1.0, 1.0]:
			var u := Vector3(1, 0, 0) if ax == 0 else Vector3(0, 0, 1)
			var v := Vector3(0, 0, 1) if ax == 0 else Vector3(1, 0, 0)
			var r0 := tc + u * (bw / 2.0 + 0.3) + v * sg * (bw / 2.0 + 0.3) + Vector3(0, tb - 0.1, 0)
			var r1 := tc - u * (bw / 2.0 + 0.3) + v * sg * (bw / 2.0 + 0.3) + Vector3(0, tb - 0.1, 0)
			var r2 := tc - u * (bw / 2.0 + 0.3) + Vector3(0, tb + 3.4, 0)
			var r3 := tc + u * (bw / 2.0 + 0.3) + Vector3(0, tb + 3.4, 0)
			tri_r.call("roof", r0, r1, r2, tc)
			tri_r.call("roof", r0, r2, r3, tc)
	# Kellolyhty kaari-aukoin, räystäslista ja pieni kattoliepeke, kahdeksankulmainen suippo ja risti.
	# Kellolyhty (tornin huipun kuva): avoimet kaari-aukot, levenevä katto syvin räystäin, lyhyt suippo ja rengasristi.
	var ly := tb + 3.2
	var lw := 2.0
	var lh := 3.2
	box.call("cream", Vector3(lw, lh, lw), tc + Vector3(0, ly + lh / 2.0, 0))
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			box.call("trim", Vector3(0.2, lh, 0.2), tc + Vector3(cx * lw / 2.0, ly + lh / 2.0, cz * lw / 2.0))
	for dir: Vector3 in [Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		lancet.call(tc + dir * (lw / 2.0) + Vector3(0, ly + 1.45, 0), dir, 0.75, 1.8)
	box.call("trim", Vector3(lw + 0.5, 0.25, lw + 0.5), tc + Vector3(0, ly + lh + 0.05, 0))
	B.mesh(root, B.cyl(0.6, 1.75, 0.8, 4), tc + Vector3(0, ly + lh + 0.55, 0), cols.roof, Vector3(0, 45, 0))
	B.mesh(root, B.cyl(0.0, 0.6, 3.2, 8), tc + Vector3(0, ly + lh + 0.95 + 1.6, 0), cols.roof)
	var sy := ly + lh + 0.95 + 3.2
	box.call("iron", Vector3(0.1, 2.0, 0.1), tc + Vector3(0, sy + 0.9, 0))
	box.call("iron", Vector3(0.1, 0.1, 1.1), tc + Vector3(0, sy + 1.3, 0))
	box.call("iron", Vector3(1.1, 0.1, 0.1), tc + Vector3(0, sy + 1.3, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.24
	ring.outer_radius = 0.31
	ring.rings = 16
	ring.ring_segments = 6
	B.mesh(root, ring, tc + Vector3(0, sy + 1.3, 0), cols.iron, Vector3(0, 0, 90))
	for k: String in sts:
		var am := ArrayMesh.new()
		(sts[k] as SurfaceTool).commit(am)
		if tri_used.has(k):
			(tris[k] as SurfaceTool).commit(am)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		var m := B.mat(cols[k])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if k == "glass":
			m.metallic = 0.5
			m.roughness = 0.15
		mi.material_override = m
		root.add_child(mi)
	spots["kirkko"] = [root.transform * Vector3(fx - 4.0, 0, 0), "Kajaanin kirkko (1896)", 4.0]


## Ortodoksinen Kristuksen kirkastumisen kirkko, Kirkkokatu 17 (vihitty 1958): punatiilikirkko, jonka salin päällä on
## matala punainen konesaumattu peltikupoli ja sen huipulla kahdeksankulmainen lasilyhty punaisella katolla ja
## kultaisella ortodoksisella ristillä. Edessä leveä matala harjakattoinen eteinen: keskellä valkoinen rapattu kenttä
## räystääseen asti, iso ruudutettu ikkuna, Kirkastumisen ikonimosaiikki, tumma lippakatos ja puiset lasitetut ovet;
## päädyn räystään alla valkoinen porrastettu nauha. Salin kyljissä kolmen kapean suippoikkunan ryhmä valkoisessa
## porrastetussa kehyksessä, takana matalampi alttariosa ja pyöreä apsis. Oikeassa takakulmassa (edestä katsoen) matala
## sakaristosiipi ja tiilinen kellotorni: säleiset kelloaukot, vihreä kuparinen aumakatto, tumma jalusta ja hyvin
## korkea musta neulasuippo ristillä. Esikuvat Wikimedia Commons (KajaaniOrthodoxChurch 2011, Kajaanin ortodoksinen
## kirkko 2016, Church of the Transfiguration of Christ Kajaani 2021).
## Massat ja korkeudet MML:n laserkeilauksesta (Kajaani 2011 ja 2016, Q5223C3; maasta): eteisen räystäs 6,4 ja harja
## 7,8 m, salin räystäs 8,3 m, kupolin laki 11,2 m, lyhty 13,5 m, alttariosa 6,8–8,0 m, sakaristo 3,9 m, tornin räystäs
## 8,6 m ja suippo yli 22,5 m. Laserissa kirkko on 3 m luoteeseen OSM-pohjasta (naapuritalot osuvat ilman siirtoa), ja
## torni ja sakaristo ovat OSM-pohjan ulkopuolella: kirkko rakennetaan laserin paikalle ja muotoon, OSM-pohjasta otetaan
## suunta ja kiintopisteet (etureuna ja lounaisseinä).
## Kehys (oikeakätinen): origo kupolin akselilla maan tasolla, +Z eteisen julkisivu (luoteeseen, Kirkkokadun sorapiha),
## +X oikealle edestä katsoen (lounaaseen, Sammonkadulle), torni +X/-Z-kulmassa.
func _build_orthodox() -> void:
	var bd := _bld(ORTODOKSI_ID)
	if bd.is_empty():
		return
	var pts := _pts(bd.pts)
	var obb := _obb(pts)
	# Pituusakseli ua osoittaa apsikseen (pyöristetyssä päässä on enemmän pisteitä), va lounaasta koilliseen.
	var ua: Vector2 = obb.ax
	var oc: Vector2 = obb.center
	var half_l: float = (obb.size as Vector2).x / 2.0
	var n_front := 0
	var n_rear := 0
	for q in pts:
		var t := (q - oc).dot(ua)
		if t > half_l * 0.5:
			n_rear += 1
		elif t < -half_l * 0.5:
			n_front += 1
	if n_front > n_rear:
		ua = -ua
	var va := Vector2(ua.y, -ua.x)
	var umin := INF
	var vmin := INF
	for q in pts:
		umin = minf(umin, (q - oc).dot(ua))
		vmin = minf(vmin, (q - oc).dot(va))
	# Kupolin akseli laserissa: 11,1 + 1,5 m OSM-pohjan etureunasta taaksepäin ja 6,2 m lounaisseinästä sisään, ja koko
	# kirkko 3,0 m luoteeseen (etureunan suuntaan).
	var o2 := oc + ua * (umin + 11.1 + 1.5 - 3.0) + va * (vmin + 6.2)
	var fwd := -ua
	var rgt := -va
	var xf := Transform3D(Basis(Vector3(rgt.x, 0, rgt.y), Vector3.UP, Vector3(fwd.x, 0, fwd.y)), Vector3(o2.x, 0, o2.y))
	# Maanpinta: matalin kohta seinien alla; seinät jatkuvat 0,8 m maan alle (loiva rinne).
	var base := INF
	var g_hi := -INF
	for q: Vector3 in [Vector3(-4.2, 0, 11.8), Vector3(4.5, 0, 11.8), Vector3(-5.6, 0, 5.4), Vector3(6.2, 0, 5.4), Vector3(-5.6, 0, -5.4),
			Vector3(6.2, 0, -5.4), Vector3(0, 0, -12.6), Vector3(12.8, 0, -8.4), Vector3(12.8, 0, -13.0), Vector3(4.1, 0, -13.0)]:
		var w := xf * q
		var gh := h(w.x, w.z)
		base = minf(base, gh)
		g_hi = maxf(g_hi, gh)
	base -= 0.1
	xf.origin.y = base
	var root := Node3D.new()
	root.name = "Ortodoksinen kirkko"
	root.transform = xf
	add_child(root)
	var gp := func(x: float, z: float) -> float:  # maanpinta kehyksen pisteessä (x, z) kehyksen korkeutena
		var w: Vector3 = xf * Vector3(x, 0, z)
		return h(w.x, w.z) - base
	if B.diag():
		print("KAJAANI ortodoksinen kirkko: maa %.2f..%.2f m, ovella %.2f" % [base + 0.1, g_hi, gp.call(0.15, 12.6)])

	const BRICK_C := Color(0.77, 0.47, 0.34)  # punatiili (kuvat 2011 ja 2016; varjostin lisää vaaleat saumat)
	const REND := Color(0.93, 0.93, 0.9)  # valkoinen rappaus
	var cols := {"white": Color(0.94, 0.94, 0.92), "glass": Color(0.12, 0.15, 0.2), "wood": Color(0.5, 0.31, 0.17),
		"gold": Color(0.88, 0.7, 0.32), "roof": Color(0.56, 0.2, 0.17), "dark": Color(0.2, 0.23, 0.22),
		"spire": Color(0.11, 0.12, 0.12), "seam": Color(0.2, 0.22, 0.21), "copper": Color(0.43, 0.56, 0.48),
		"slat": Color(0.22, 0.15, 0.1), "shadow": Color(0.04, 0.04, 0.04), "red": Color(0.6, 0.2, 0.16),
		"sill": Color(0.58, 0.3, 0.22), "stone": Color(0.56, 0.55, 0.53), "chimney": Color(0.56, 0.27, 0.2),
		"door": Color(0.78, 0.66, 0.46), "blue": Color(0.16, 0.3, 0.62), "icon_red": Color(0.66, 0.16, 0.12),
		"skin": Color(0.86, 0.7, 0.55), "halo": Color(0.98, 0.86, 0.45), "mandorla": Color(0.72, 0.84, 0.92)}
	const DOME_C := Color(0.66, 0.29, 0.26)  # punainen kupolipelti (2021; 2011 haalistunut, auringossa 0.82, 0.55, 0.53)

	# Seinät julkisivuvarjostimella (tiili ja rappaus); tumma sokkeli varjostimen vyöhykkeestä: 0,65 m kaista
	# alkaen zone.x:stä (maailman y), kerroskorkeus 100 m = ei kerroslistoja.
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	walls.set_smooth_group(-1)
	var zone := Vector2(base + 0.4 - 0.65, 100.0)
	var wq := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, col: Color, kind: float) -> void:
		walls.set_color(Color(col.r, col.g, col.b, kind))
		walls.set_uv(zone)
		_tri(walls, a, b, c, out)
		_tri(walls, a, c, d, out)
	var wpoly := func(poly: Array, out: Vector3, col: Color, kind: float) -> void:
		walls.set_color(Color(col.r, col.g, col.b, kind))
		walls.set_uv(zone)
		for i in range(1, poly.size() - 1):
			_tri(walls, poly[0], poly[i], poly[i + 1], out)
	var wbox := func(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
		var c := Vector3((x0 + x1) / 2.0, 0, (z0 + z1) / 2.0)
		var p := [Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)]
		for i in 4:
			var a: Vector3 = p[i]
			var b: Vector3 = p[(i + 1) % 4]
			var out := ((a + b) / 2.0 - c).normalized()
			wq.call(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0), out, BRICK_C, BRICK)

	# Yksityiskohdat väreittäin yhteisiin pintoihin: laatikot (append_from) ja monikulmiot omiin SurfaceTooleihinsa.
	var sts := {}
	var tris := {}
	var used := {}
	for k: String in cols:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts[k] = st
		var st2 := SurfaceTool.new()
		st2.begin(Mesh.PRIMITIVE_TRIANGLES)
		tris[k] = st2
	var box := func(k: String, size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
		(sts[k] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(size)), 0, Transform3D(Basis.from_euler(rot * PI / 180.0), pos))
	# Palkki pisteestä a pisteeseen b: leveys w pinnan tasossa, paksuus t normaalin n suuntaan.
	var bar := func(k: String, a: Vector3, b: Vector3, w: float, t: float, n: Vector3) -> void:
		var d := (b - a).normalized()
		var bs := Basis(d, n.cross(d).normalized(), n.normalized()).orthonormalized()
		(sts[k] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(Vector3(a.distance_to(b), w, t))), 0, Transform3D(bs, (a + b) / 2.0))
	# Kupera monikulmio normaalilla out: kierto valitaan normaalin mukaan (Godot: etupinta myötäpäivään).
	var face := func(k: String, poly: Array, out: Vector3) -> void:
		var st: SurfaceTool = tris[k]
		used[k] = true
		var n := out.normalized()
		for i in range(1, poly.size() - 1):
			var a: Vector3 = poly[0]
			var b: Vector3 = poly[i]
			var c: Vector3 = poly[i + 1]
			var vs := [a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]
			for v: Vector3 in vs:
				st.set_normal(n)
				st.add_vertex(v)
	# Kattolappe: normaali tason ristitulosta, suunnattuna viitesuuntaan ref (ylös ja ulos).
	var slab := func(k: String, poly: Array, ref: Vector3) -> void:
		var a: Vector3 = poly[0]
		var n := ((poly[1] as Vector3) - a).cross((poly[poly.size() - 1] as Vector3) - a).normalized()
		if n.dot(ref) < 0.0:
			n = -n
		face.call(k, poly, n)
	# Katkaistu neliöpyramidi keskipisteen c ympärille (puolileveys h0 korkeudella y0 -> h1 korkeudella y1).
	var frustum := func(k: String, c: Vector3, h0: float, y0: float, h1: float, y1: float) -> void:
		for d: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
			var t := Vector3(-d.z, 0, d.x)
			var n := (d * (y1 - y0) + Vector3.UP * (h0 - h1)).normalized()
			var p0 := c + d * h0 - t * h0 + Vector3(0, y0, 0)
			var p1 := c + d * h0 + t * h0 + Vector3(0, y0, 0)
			if h1 < 0.001:
				face.call(k, [p0, p1, c + Vector3(0, y1, 0)], n)
			else:
				face.call(k, [p0, p1, c + d * h1 + t * h1 + Vector3(0, y1, 0), c + d * h1 - t * h1 + Vector3(0, y1, 0)], n)
	# Kultainen ortodoksinen risti (kuvat): pystypuu, lyhyt ylin poikkipuu, pääpoikkipuu ja vino alin (edestä katsoen
	# vasen pää ylempänä), päissä nupit.
	var xcross := func(at: Vector3, hh: float) -> void:
		var w := hh * 0.05
		box.call("gold", Vector3(w, hh, w), at + Vector3(0, hh / 2.0, 0))
		box.call("gold", Vector3(hh * 0.3, w, w), at + Vector3(0, hh * 0.88, 0))
		box.call("gold", Vector3(hh * 0.62, w, w), at + Vector3(0, hh * 0.7, 0))
		box.call("gold", Vector3(hh * 0.4, w, w), at + Vector3(0, hh * 0.32, 0), Vector3(0, 0, -24))
		for e: Vector3 in [Vector3(0, hh, 0), Vector3(-hh * 0.31, hh * 0.7, 0), Vector3(hh * 0.31, hh * 0.7, 0)]:
			B.mesh(root, B.sphere(w * 1.1, 8), at + e, cols.gold)

	# --- Kirkkosali: 11,8 x 10,8 m (laserissa räystäät x -6,0..6,8, kupoli x 0), seinät 8,2 m, valkoinen otsalista ja
	# punainen pelti kupolin ympärillä.
	const SX0 := -5.6
	const SX1 := 6.2
	const SXC := (SX0 + SX1) / 2.0
	const SZ := 5.4
	const WH := 8.2
	wbox.call(SX0, SX1, -SZ, SZ, -0.8, WH)
	for s: float in [-1.0, 1.0]:
		box.call("white", Vector3(SX1 - SX0 + 0.5, 0.3, 0.25), Vector3(SXC, WH, s * (SZ + 0.12)))
		box.call("white", Vector3(0.25, 0.3, 2.0 * SZ + 0.5), Vector3(SXC + s * ((SX1 - SX0) / 2.0 + 0.12), WH, 0))
	box.call("roof", Vector3(SX1 - SX0 + 0.7, 0.1, 2.0 * SZ + 0.7), Vector3(SXC, WH + 0.2, 0))
	# Kyljissä kolmen kapean suippoikkunan ryhmä (kuva 2021): valkoinen rapattu kehys sokkelista porrastettuun yläreunaan,
	# keskimmäinen ikkuna korkein, ruudut 2 x 5, punatiilinen vesipelti alla.
	for s: float in [-1.0, 1.0]:
		var xw := SX1 if s > 0.0 else SX0
		var n := Vector3(s, 0, 0)
		var zc := 0.8
		for lv: Array in [[2.45, 0.0, 4.3], [2.0, 4.3, 4.5], [1.45, 4.5, 4.75], [0.9, 4.75, 5.0]]:
			var hw: float = lv[0]
			var fx := xw + s * 0.03
			wpoly.call([Vector3(fx, lv[1], zc - hw), Vector3(fx, lv[1], zc + hw), Vector3(fx, lv[2], zc + hw), Vector3(fx, lv[2], zc - hw)], n, REND, PLASTER)
		box.call("sill", Vector3(0.14, 0.12, 4.5), Vector3(xw + s * 0.08, 1.22, zc))
		for k in 3:
			var wz := zc + (k - 1) * 1.5
			var hw := 0.5 if k == 1 else 0.46
			var y0 := 1.3
			var y1 := 4.15 if k == 1 else 3.75
			var yp := y1 + 0.32
			var gx := xw + s * 0.06
			face.call("glass", [Vector3(gx, y0, wz - hw), Vector3(gx, y0, wz + hw), Vector3(gx, y1, wz + hw), Vector3(gx, yp, wz), Vector3(gx, y1, wz - hw)], n)
			var fx2 := xw + s * 0.08
			bar.call("white", Vector3(fx2, y0, wz), Vector3(fx2, yp, wz), 0.07, 0.04, n)
			for e: Array in [[Vector3(fx2, y0, wz - hw), Vector3(fx2, y1, wz - hw)], [Vector3(fx2, y0, wz + hw), Vector3(fx2, y1, wz + hw)],
					[Vector3(fx2, y1, wz - hw), Vector3(fx2, yp, wz)], [Vector3(fx2, y1, wz + hw), Vector3(fx2, yp, wz)],
					[Vector3(fx2, y0, wz - hw), Vector3(fx2, y0, wz + hw)]]:
				bar.call("white", e[0], e[1], 0.09, 0.05, n)
			var nr2 := 5 if k == 1 else 4
			for r in range(1, nr2 + 1):
				var yy := y0 + (y1 - y0) * r / (nr2 + 0.15)
				bar.call("white", Vector3(fx2, yy, wz - hw), Vector3(fx2, yy, wz + hw), 0.05, 0.04, n)

	# --- Kupoli: matala ellipsoidi (säde 5,0 m, nousu 2,75 m) 48 lohkona, 32 konesaumaa, sävy vaihtelee lohkoittain
	# (haalistunut maali). Lyhdyn kaula leikkaa kupolin säteellä 1,5 m.
	const DR := 5.0
	const DH := 2.75
	const DY := WH + 0.38
	B.mesh(root, B.cyl(DR + 0.06, DR + 0.06, 0.24, 48), Vector3(0, DY - 0.08, 0), DOME_C.darkened(0.08))
	var dome := SurfaceTool.new()
	dome.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NS := 48
	const NRINGS := 10
	const RN := 1.5
	var t_top := acos(RN / DR)
	var dnr := func(p: Vector3) -> Vector3:
		return Vector3(p.x / (DR * DR), (p.y - DY) / (DH * DH), p.z / (DR * DR)).normalized()
	var dpt := func(a: float, t: float, lift: float) -> Vector3:
		var p := Vector3(DR * cos(t) * cos(a), DY + DH * sin(t), DR * cos(t) * sin(a))
		return p + (dnr.call(p) as Vector3) * lift
	var dquad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		var out: Vector3 = dnr.call((a + b + c + d) / 4.0)
		for tri3: Array in [[a, b, c], [a, c, d]]:
			var p0: Vector3 = tri3[0]
			var p1: Vector3 = tri3[1]
			var p2: Vector3 = tri3[2]
			var vs := [p0, p1, p2] if (p1 - p0).cross(p2 - p0).dot(out) < 0.0 else [p0, p2, p1]
			for v: Vector3 in vs:
				dome.set_color(col)
				dome.set_normal(dnr.call(v))
				dome.add_vertex(v)
	for i in NS:
		var a0 := TAU * i / NS
		var a1 := TAU * (i + 1) / NS
		var col := DOME_C * (0.95 + 0.08 * _hash01(i, 958))
		col.a = 1.0
		for j in NRINGS:
			var t0 := t_top * j / NRINGS
			var t1 := t_top * (j + 1) / NRINGS
			dquad.call(dpt.call(a0, t0, 0.0), dpt.call(a1, t0, 0.0), dpt.call(a1, t1, 0.0), dpt.call(a0, t1, 0.0), col)
	for i in 32:
		var a := TAU * (i + 0.25) / 32.0
		for j in NRINGS:
			var t0 := t_top * j / NRINGS
			var t1 := t_top * (j + 1) / NRINGS
			var d0 := 0.035 / (DR * cos(t0))
			var d1 := 0.035 / (DR * cos(t1))
			dquad.call(dpt.call(a - d0, t0, 0.03), dpt.call(a + d0, t0, 0.03), dpt.call(a + d1, t1, 0.03), dpt.call(a - d1, t1, 0.03), DOME_C.darkened(0.25))
	var dmi := MeshInstance3D.new()
	dmi.mesh = dome.commit()
	var dm := StandardMaterial3D.new()
	dm.vertex_color_use_as_albedo = true
	dm.vertex_color_is_srgb = true
	dm.metallic = 0.15
	dm.roughness = 0.55
	dmi.material_override = dm
	root.add_child(dmi)
	# Lyhty: punainen kaula, valkoinen alalista, kahdeksan lasiruutua valkoisin pielin, valkoinen räystäslista,
	# punainen kahdeksankulmainen katto, kultainen nuppi ja risti. Kahdeksankulmio kierretty 22,5°: tahko eteen.
	var ly := DY + DH * sin(t_top) - 0.12
	B.mesh(root, B.cyl(RN, RN, 0.5, 24), Vector3(0, ly + 0.25, 0), DOME_C)
	var l0 := ly + 0.5
	const LR := 1.4
	const LH := 0.95
	B.mesh(root, B.cyl(LR + 0.2, LR + 0.2, 0.12, 8), Vector3(0, l0 + 0.06, 0), cols.white, Vector3(0, 22.5, 0))
	var lg := MeshInstance3D.new()
	lg.mesh = B.cyl(LR, LR, LH, 8)
	lg.position = Vector3(0, l0 + 0.12 + LH / 2.0, 0)
	lg.rotation_degrees = Vector3(0, 22.5, 0)
	var glm := StandardMaterial3D.new()
	glm.albedo_color = cols.glass
	glm.metallic = 0.6
	glm.roughness = 0.1
	lg.material_override = glm
	root.add_child(lg)
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		box.call("white", Vector3(0.11, LH, 0.11), Vector3(sin(a) * LR, l0 + 0.12 + LH / 2.0, cos(a) * LR), Vector3(0, rad_to_deg(a), 0))
	var lt := l0 + 0.12 + LH
	B.mesh(root, B.cyl(LR + 0.25, LR + 0.25, 0.16, 8), Vector3(0, lt + 0.08, 0), cols.white, Vector3(0, 22.5, 0))
	B.mesh(root, B.cyl(0.1, LR + 0.45, 0.72, 8), Vector3(0, lt + 0.16 + 0.36, 0), cols.roof, Vector3(0, 22.5, 0))
	B.mesh(root, B.sphere(0.13, 10), Vector3(0, lt + 0.95, 0), cols.gold)
	xcross.call(Vector3(0, lt + 1.0, 0), 1.45)

	# --- Eteinen: 8,7 x 6,4 m, räystäs 6,4 m ja harja 7,8 m (harja salia kohti), julkisivu +Z.
	const NX0 := -4.2
	const NX1 := 4.5
	const XC := (NX0 + NX1) / 2.0
	const NZ0 := SZ
	const NZ1 := 11.8
	const NE := 6.4
	const NRG := 7.8
	const SLOPE := (NRG - NE) / (XC - NX0)
	var rake := func(x: float) -> float:
		return NRG - absf(x - XC) * SLOPE
	wq.call(Vector3(NX0, -0.8, NZ0), Vector3(NX0, -0.8, NZ1), Vector3(NX0, NE, NZ1), Vector3(NX0, NE, NZ0), Vector3(-1, 0, 0), BRICK_C, BRICK)
	wq.call(Vector3(NX1, -0.8, NZ0), Vector3(NX1, -0.8, NZ1), Vector3(NX1, NE, NZ1), Vector3(NX1, NE, NZ0), Vector3(1, 0, 0), BRICK_C, BRICK)
	wpoly.call([Vector3(NX0, -0.8, NZ1), Vector3(NX1, -0.8, NZ1), Vector3(NX1, NE, NZ1), Vector3(XC, NRG, NZ1), Vector3(NX0, NE, NZ1)],
		Vector3(0, 0, 1), BRICK_C, BRICK)
	# Harjakatto, räystäät 0,45 m ja päätyräystäs 0,5 m; valkoiset otsalaudat ja räystään aluslaudat, punaiset rännit.
	const OV := 0.45
	const RT := 0.12
	var rf := NZ1 + 0.5
	for s: float in [-1.0, 1.0]:
		var xe := XC + s * (XC - NX0 + OV)
		var ye := NE - OV * SLOPE + RT
		slab.call("roof", [Vector3(xe, ye, NZ0), Vector3(xe, ye, rf), Vector3(XC, NRG + RT, rf), Vector3(XC, NRG + RT, NZ0)], Vector3(s, 3, 0))
		slab.call("white", [Vector3(xe, ye - RT - 0.02, NZ1), Vector3(xe, ye - RT - 0.02, rf), Vector3(XC, NRG - 0.02, rf), Vector3(XC, NRG - 0.02, NZ1)], Vector3(0, -1, 0))
		bar.call("white", Vector3(xe, ye - 0.08, rf + 0.03), Vector3(XC, NRG + RT - 0.08, rf + 0.03), 0.28, 0.06, Vector3(0, 0, 1))
		box.call("white", Vector3(0.06, 0.26, rf - NZ0), Vector3(xe + s * 0.03, ye - 0.1, (NZ0 + rf) / 2.0))
		box.call("white", Vector3(OV, 0.04, NZ1 - NZ0), Vector3(XC + s * (XC - NX0 + OV / 2.0), NE - 0.04, (NZ0 + NZ1) / 2.0))
		box.call("red", Vector3(0.14, 0.12, rf - NZ0 + 0.1), Vector3(xe + s * 0.1, ye - 0.14, (NZ0 + rf) / 2.0))
		# Syöksytorvet eteisen etukulmissa ja salin etukulmissa (kuvat).
		B.mesh(root, B.cyl(0.06, 0.06, NE, 8), Vector3(XC + s * (XC - NX0 + 0.12), NE / 2.0, NZ1 - 0.25), cols.red)
		B.mesh(root, B.cyl(0.06, 0.06, WH, 8), Vector3((SX1 + 0.12) if s > 0.0 else (SX0 - 0.12), WH / 2.0, SZ + 0.15), cols.red)
	# Päädyn räystään alla valkoinen porrastettu nauha nurkasta valkoiseen kenttään (kuvat 2011 ja 2016).
	const PW := 1.6
	var fz := NZ1 + 0.02
	const NSTEP := 9
	for s: float in [-1.0, 1.0]:
		var x_out := XC + s * (XC - NX0)
		var x_in := XC + s * PW
		for k in NSTEP:
			var xa := lerpf(x_out, x_in, float(k) / NSTEP)
			var xb := lerpf(x_out, x_in, float(k + 1) / NSTEP)
			var ya: float = rake.call(xa)
			var yb: float = rake.call(xb)
			wpoly.call([Vector3(xa, ya - 0.17, fz), Vector3(xb, ya - 0.17, fz), Vector3(xb, yb + 0.08, fz), Vector3(xa, ya + 0.08, fz)], Vector3(0, 0, 1), REND, PLASTER)
	# Valkoinen rapattu kenttä lippakatoksesta räystääseen, iso ikkuna (4 x 4 ruutua, yläreuna loivasti kärjellään) ja
	# sen alla Kirkastumisen ikonimosaiikki (1,37 x 0,8 m: kultapohja, keskellä valkopukuinen Kristus vaaleassa
	# mandorlassa, sivuilla sinipukuiset hahmot).
	var pz := NZ1 + 0.03
	wpoly.call([Vector3(XC - PW, 2.9, pz), Vector3(XC + PW, 2.9, pz), Vector3(XC + PW, rake.call(XC + PW) + 0.08, pz), Vector3(XC, NRG + 0.08, pz),
		Vector3(XC - PW, rake.call(XC - PW) + 0.08, pz)], Vector3(0, 0, 1), REND, PLASTER)
	var gz := NZ1 + 0.06
	const WW := 1.18
	const WY0 := 4.55
	const WY1 := 6.7
	const WAP := 7.0
	face.call("glass", [Vector3(XC - WW, WY0, gz), Vector3(XC + WW, WY0, gz), Vector3(XC + WW, WY1, gz), Vector3(XC, WAP, gz), Vector3(XC - WW, WY1, gz)], Vector3(0, 0, 1))
	var mz := NZ1 + 0.09
	for e: Array in [[Vector3(XC - WW, WY0, mz), Vector3(XC + WW, WY0, mz)], [Vector3(XC - WW, WY0, mz), Vector3(XC - WW, WY1, mz)],
			[Vector3(XC + WW, WY0, mz), Vector3(XC + WW, WY1, mz)], [Vector3(XC - WW, WY1, mz), Vector3(XC, WAP, mz)], [Vector3(XC + WW, WY1, mz), Vector3(XC, WAP, mz)]]:
		bar.call("white", e[0], e[1], 0.12, 0.05, Vector3(0, 0, 1))
	for i: int in [-1, 0, 1]:
		var x := XC + i * WW / 2.0
		bar.call("white", Vector3(x, WY0, mz), Vector3(x, WY1 + (WAP - WY1) * (1.0 - absf(x - XC) / WW), mz), 0.08, 0.05, Vector3(0, 0, 1))
	for yy: float in [5.1, 5.65, 6.2]:
		bar.call("white", Vector3(XC - WW, yy, mz), Vector3(XC + WW, yy, mz), 0.07, 0.05, Vector3(0, 0, 1))
	box.call("white", Vector3(2.0 * WW + 0.3, 0.08, 0.16), Vector3(XC, WY0 - 0.06, NZ1 + 0.08))
	var ic := Vector3(XC, 4.05, NZ1 + 0.06)
	box.call("icon_red", Vector3(1.45, 0.88, 0.03), ic)
	box.call("gold", Vector3(1.37, 0.8, 0.04), ic + Vector3(0, 0, 0.005))
	var mand := MeshInstance3D.new()
	mand.mesh = B.cyl(0.26, 0.26, 0.02, 20)
	mand.material_override = B.mat(cols.mandorla)
	mand.position = ic + Vector3(0, 0.02, 0.03)
	mand.rotation_degrees = Vector3(90, 0, 0)
	mand.scale = Vector3(1.0, 1.0, 1.4)
	root.add_child(mand)
	var disc := func(col: Color, r: float, at: Vector3) -> void:
		B.mesh(root, B.cyl(r, r, 0.015, 16), at, col, Vector3(90, 0, 0))
	box.call("white", Vector3(0.2, 0.5, 0.02), ic + Vector3(0, -0.02, 0.045))
	box.call("white", Vector3(0.42, 0.06, 0.02), ic + Vector3(0, 0.14, 0.05))  # kädet levällään
	disc.call(cols.halo, 0.09, ic + Vector3(0, 0.27, 0.045))
	disc.call(cols.skin, 0.055, ic + Vector3(0, 0.26, 0.055))
	for s: float in [-1.0, 1.0]:
		var lean := Vector3(0, 0, -s * 8.0)  # Mooses ja Elia kumartuvat Kristusta kohti
		box.call("blue", Vector3(0.2, 0.46, 0.02), ic + Vector3(s * 0.46, -0.1, 0.035), lean)
		box.call("icon_red" if s < 0.0 else "mandorla", Vector3(0.09, 0.4, 0.02), ic + Vector3(s * 0.5, -0.12, 0.045), lean)
		disc.call(cols.halo, 0.08, ic + Vector3(s * 0.43, 0.2, 0.04))
		disc.call(cols.skin, 0.05, ic + Vector3(s * 0.43, 0.19, 0.05))
	# Tumma lippakatos ja puiset lasitetut ovet (kolme kaaripäistä ruutua), kahvat ja kivirappuset.
	box.call("dark", Vector3(4.3, 0.3, 1.3), Vector3(XC, 2.66, NZ1 + 0.65))
	box.call("copper", Vector3(4.34, 0.06, 1.34), Vector3(XC, 2.84, NZ1 + 0.65))
	var gf: float = gp.call(XC, NZ1 + 1.2)
	var yd := maxf(0.4, gf + 0.3)
	box.call("wood", Vector3(3.2, 2.42 - yd + 0.1, 0.08), Vector3(XC, (yd + 2.42) / 2.0, NZ1 + 0.04))
	for i in 3:
		var x := XC + (i - 1) * 1.02
		box.call("glass", Vector3(0.62, 1.3, 0.05), Vector3(x, yd + 1.1, NZ1 + 0.07))
		var arc := MeshInstance3D.new()
		arc.mesh = B.cyl(0.31, 0.31, 0.05, 16)
		arc.material_override = glm
		arc.position = Vector3(x, yd + 1.75, NZ1 + 0.07)
		arc.rotation_degrees = Vector3(90, 0, 0)
		root.add_child(arc)
		box.call("gold", Vector3(0.03, 0.3, 0.04), Vector3(x + (0.38 if i < 2 else -0.38), yd + 1.0, NZ1 + 0.11))
	for i in 4:
		box.call("wood", Vector3(0.1, 2.42 - yd, 0.1), Vector3(XC + (i - 1.5) * 1.02, (yd + 2.42) / 2.0, NZ1 + 0.08))
	var nsteps := clampi(int(round((yd - gf) / 0.17)), 1, 5)
	for k in nsteps:
		var top := gf + (yd - gf) * (k + 1) / nsteps
		var dep := 0.35 * (nsteps - k) + 0.2
		box.call("stone", Vector3(3.8 - k * 0.2, top + 0.6, dep), Vector3(XC, (top - 0.6) / 2.0, NZ1 + dep / 2.0))
	# Pieni kultainen risti päädyn huipussa.
	xcross.call(Vector3(XC, NRG + RT, NZ1 + 0.3), 0.9)
	# Sorapiha eteisen edestä Kirkkokadulle päin (kuvat 2011 ja 2016), maaston mukaan 2 m ruuduin.
	var yard := SurfaceTool.new()
	yard.begin(Mesh.PRIMITIVE_TRIANGLES)
	yard.set_normal(Vector3.UP)
	const YX0 := -10.0
	const YX1 := 9.0
	const YZ0 := NZ1 - 0.5
	const YZ1 := 40.0
	var nxg := int((YX1 - YX0) / 2.0)
	var nzg := int((YZ1 - YZ0) / 2.0)
	var ypt := func(i: int, j: int) -> Vector3:
		var x := YX0 + (YX1 - YX0) * i / nxg
		var z := YZ0 + (YZ1 - YZ0) * j / nzg
		return Vector3(x, float(gp.call(x, z)) + 0.05, z)
	for i in nxg:
		for j in nzg:
			var a: Vector3 = ypt.call(i, j)
			var b: Vector3 = ypt.call(i + 1, j)
			var c: Vector3 = ypt.call(i + 1, j + 1)
			var d: Vector3 = ypt.call(i, j + 1)
			_tri(yard, a, b, c, Vector3.UP)
			_tri(yard, a, c, d, Vector3.UP)
	var ymi := MeshInstance3D.new()
	ymi.mesh = yard.commit()
	ymi.material_override = _surf_mat("gravel")
	root.add_child(ymi)

	# --- Alttariosa ja apsis: 8,2 m leveä, räystäs 6,8 m, matala harja 8,0 m; puolipyöreä apsis puolikartiokatoin.
	const RX := 4.1
	const RZ0 := -8.5
	const RE := 6.8
	const RRG := 8.0
	var rs := (RRG - RE) / RX
	for s: float in [-1.0, 1.0]:
		wq.call(Vector3(s * RX, -0.8, RZ0), Vector3(s * RX, -0.8, -SZ), Vector3(s * RX, RE, -SZ), Vector3(s * RX, RE, RZ0), Vector3(s, 0, 0), BRICK_C, BRICK)
		var xe := s * (RX + OV)
		var ye := RE - OV * rs + RT
		slab.call("roof", [Vector3(xe, ye, RZ0), Vector3(xe, ye, -SZ), Vector3(0, RRG + RT, -SZ), Vector3(0, RRG + RT, RZ0)], Vector3(s, 3, 0))
		box.call("white", Vector3(0.06, 0.24, -SZ - RZ0), Vector3(xe + s * 0.03, ye - 0.1, (RZ0 - SZ) / 2.0))
	const NA := 12
	for i in NA:
		var a0 := PI * i / NA
		var a1 := PI * (i + 1) / NA
		var p0 := Vector3(RX * cos(a0), 0, RZ0 - RX * sin(a0))
		var p1 := Vector3(RX * cos(a1), 0, RZ0 - RX * sin(a1))
		var out := Vector3(cos((a0 + a1) / 2.0), 0, -sin((a0 + a1) / 2.0))
		wq.call(p0 + Vector3(0, -0.8, 0), p1 + Vector3(0, -0.8, 0), p1 + Vector3(0, RE, 0), p0 + Vector3(0, RE, 0), out, BRICK_C, BRICK)
		var r0 := Vector3(cos(a0), 0, -sin(a0)) * (RX + OV) + Vector3(0, RE - OV * rs + RT, RZ0)
		var r1 := Vector3(cos(a1), 0, -sin(a1)) * (RX + OV) + Vector3(0, RE - OV * rs + RT, RZ0)
		slab.call("roof", [r0, r1, Vector3(0, RRG + RT, RZ0)], out + Vector3(0, 3, 0))
		bar.call("white", r0 + Vector3(0, -0.1, 0) + out * 0.03, r1 + Vector3(0, -0.1, 0) + out * 0.03, 0.24, 0.06, out)

	# --- Sakaristosiipi tornin ja alttariosan välissä: 3,9 m, tasakatto punaisin reunapellein, ikkuna, ovi ja piippu.
	# Siipi jatkuu apsiksen sisään (x 2,0), ettei apsiksen ja siiven väliin jää kattamatonta rakoa.
	const LX0 := 2.0
	const LX1 := 8.2
	const LZ0 := -13.0
	const LZ1 := -7.5
	const LWH := 3.9
	wbox.call(LX0, LX1, LZ0, LZ1, -0.8, LWH)
	box.call("red", Vector3(LX1 - LX0 + 0.2, 0.2, LZ1 - LZ0 + 0.2), Vector3((LX0 + LX1) / 2.0, LWH + 0.06, (LZ0 + LZ1) / 2.0))
	box.call("white", Vector3(0.8, 0.75, 0.06), Vector3(6.75, 1.9, LZ1 + 0.03))
	box.call("glass", Vector3(0.64, 0.58, 0.06), Vector3(6.75, 1.9, LZ1 + 0.05))
	box.call("wood", Vector3(0.9, 2.05, 0.08), Vector3(7.65, gp.call(7.65, LZ1 + 0.6) + 1.05, LZ1 + 0.04))
	box.call("glass", Vector3(0.45, 0.8, 0.04), Vector3(7.65, gp.call(7.65, LZ1 + 0.6) + 1.5, LZ1 + 0.09))
	box.call("chimney", Vector3(0.65, 1.5, 0.75), Vector3(4.9, LWH + 0.65, -9.4))
	box.call("dark", Vector3(0.8, 0.08, 0.9), Vector3(4.9, LWH + 1.42, -9.4))

	# --- Kellotorni 4,6 x 4,6 m: räystäs 8,5 m, kelloaukot (3,4 x 2,05 m) kaikilla sivuilla tummin pystysälein,
	# vihreä kuparinen aumakatto leveällä räystäällä, tumma jalusta, vihreä helma ja musta neliösuippo (22,5 m laserissa,
	# kuvissa n. 1,6 x tornin korkeus), saumat ja vaakasaumat, kultainen risti.
	const TX0 := LX1
	const TX1 := 12.8
	const TZ0 := LZ0
	const TZ1 := -8.4
	const TH := 8.5
	const OY0 := 5.8
	const OY1 := 7.85
	const OHW := 1.7
	var tc := Vector3((TX0 + TX1) / 2.0, 0, (TZ0 + TZ1) / 2.0)
	var tw := TX1 - TX0
	const NSL := 21
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		var t := Vector3(-d.z, 0, d.x)
		var fc := tc + d * (tw / 2.0)
		var hw := tw / 2.0
		var Y := func(p: Vector3, y: float) -> Vector3:
			return p + Vector3(0, y, 0)
		wq.call(Y.call(fc - t * hw, -0.8), Y.call(fc + t * hw, -0.8), Y.call(fc + t * hw, OY0), Y.call(fc - t * hw, OY0), d, BRICK_C, BRICK)
		wq.call(Y.call(fc - t * hw, OY1), Y.call(fc + t * hw, OY1), Y.call(fc + t * hw, TH), Y.call(fc - t * hw, TH), d, BRICK_C, BRICK)
		for sd: float in [-1.0, 1.0]:
			wq.call(Y.call(fc + t * sd * hw, OY0), Y.call(fc + t * sd * OHW, OY0), Y.call(fc + t * sd * OHW, OY1), Y.call(fc + t * sd * hw, OY1), d, BRICK_C, BRICK)
			# Aukon pieli (tiili, 0,35 m syvä).
			var pi0 := fc + t * sd * OHW
			wq.call(Y.call(pi0, OY0), Y.call(pi0 - d * 0.35, OY0), Y.call(pi0 - d * 0.35, OY1), Y.call(pi0, OY1), -t * sd, BRICK_C, BRICK)
		wq.call(Y.call(fc - t * OHW, OY1), Y.call(fc + t * OHW, OY1), Y.call(fc + t * OHW - d * 0.35, OY1), Y.call(fc - t * OHW - d * 0.35, OY1), Vector3.DOWN, BRICK_C, BRICK)
		box.call("sill", Vector3(2.0 * OHW, 0.1, 0.42) if absf(d.z) > 0.5 else Vector3(0.42, 0.1, 2.0 * OHW), Y.call(fc - d * 0.14, OY0 + 0.05))
		for i in NSL:
			var p := fc - d * 0.2 + t * (-OHW + (i + 0.5) * 2.0 * OHW / NSL)
			box.call("slat", Vector3(0.08, OY1 - OY0 - 0.1, 0.05) if absf(d.z) > 0.5 else Vector3(0.05, OY1 - OY0 - 0.1, 0.08), Y.call(p, (OY0 + OY1) / 2.0 + 0.05))
	box.call("shadow", Vector3(tw - 0.72, OY1 - OY0, tw - 0.72), tc + Vector3(0, (OY0 + OY1) / 2.0, 0))
	box.call("door", Vector3(0.95, 2.1, 0.06), Vector3(9.3, gp.call(9.3, TZ1 + 0.5) + 1.05, TZ1 + 0.03))
	box.call("wood", Vector3(1.05, 0.08, 0.08), Vector3(9.3, gp.call(9.3, TZ1 + 0.5) + 2.14, TZ1 + 0.04))
	# Aumakatto: räystään puolileveys 2,75 m, nousu jalustaan 0,85 m; paksu vihreä räystäsreuna.
	var re := tw / 2.0 + 0.45
	var ry1 := TH + 0.85
	frustum.call("copper", tc, re, TH + 0.12, 1.35, ry1)
	box.call("copper", Vector3(2.0 * re, 0.16, 2.0 * re), tc + Vector3(0, TH + 0.04, 0))
	box.call("spire", Vector3(2.6, 0.8, 2.6), tc + Vector3(0, ry1 + 0.32, 0))
	frustum.call("copper", tc, 1.58, ry1 + 0.7, 1.2, ry1 + 1.0)
	box.call("copper", Vector3(3.16, 0.06, 3.16), tc + Vector3(0, ry1 + 0.69, 0))
	const SPIRE_TOP := 23.8
	var sy0 := ry1 + 0.95
	const SB := 1.15
	frustum.call("spire", tc, SB, sy0, 0.0, SPIRE_TOP)
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
		var t := Vector3(-d.z, 0, d.x)
		var n := (d * (SPIRE_TOP - sy0) + Vector3.UP * SB).normalized()
		var apex := tc + Vector3(0, SPIRE_TOP, 0)
		for u: float in [-0.45, 0.45]:
			var b0 := tc + d * SB + t * (u * SB) + Vector3(0, sy0, 0)
			bar.call("seam", b0 + n * 0.02, apex.lerp(b0, 0.06) + n * 0.02, 0.05, 0.04, n)
		var yy := sy0 + 1.3
		while yy < SPIRE_TOP - 2.0:
			var hw2 := SB * (SPIRE_TOP - yy) / (SPIRE_TOP - sy0)
			bar.call("seam", tc + d * hw2 - t * hw2 + Vector3(0, yy, 0) + n * 0.02, tc + d * hw2 + t * hw2 + Vector3(0, yy, 0) + n * 0.02, 0.04, 0.03, n)
			yy += 1.3
	B.mesh(root, B.sphere(0.12, 10), tc + Vector3(0, SPIRE_TOP + 0.05, 0), cols.gold)
	xcross.call(tc + Vector3(0, SPIRE_TOP + 0.1, 0), 1.5)

	# Pinnat: julkisivuvarjostin seinille, värit yksityiskohdille (omat materiaalit: B.mat on jaettu välimuisti).
	walls.generate_normals()
	var wmi := MeshInstance3D.new()
	wmi.mesh = walls.commit()
	wmi.material_override = B.shader_mat("res://shaders/facade.gdshader")
	root.add_child(wmi)
	for k: String in cols:
		var am := ArrayMesh.new()
		(sts[k] as SurfaceTool).commit(am)
		if used.has(k):
			(tris[k] as SurfaceTool).commit(am)
		if am.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = am
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[k]
		m.roughness = 0.85
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		match k:
			"glass":
				m.metallic = 0.6
				m.roughness = 0.1
			"gold":
				m.metallic = 0.8
				m.roughness = 0.3
			"roof", "red", "copper":
				m.metallic = 0.1
				m.roughness = 0.6
			"spire", "seam":
				m.metallic = 0.15
				m.roughness = 0.55
		mi.material_override = m
		root.add_child(mi)
	# Törmäys: sali, eteinen, alttariosa ja apsis, sakaristo ja torni.
	var body := StaticBody3D.new()
	for bx: Array in [[Vector3(SX1 - SX0, WH, 2.0 * SZ), Vector3(SXC, WH / 2.0, 0)], [Vector3(NX1 - NX0, NE, NZ1 - NZ0), Vector3(XC, NE / 2.0, (NZ0 + NZ1) / 2.0)],
			[Vector3(2.0 * RX, RE, -SZ - RZ0), Vector3(0, RE / 2.0, (RZ0 - SZ) / 2.0)], [Vector3(LX1 - LX0, LWH, LZ1 - LZ0), Vector3((LX0 + LX1) / 2.0, LWH / 2.0, (LZ0 + LZ1) / 2.0)],
			[Vector3(tw, TH, tw), tc + Vector3(0, TH / 2.0, 0)]]:
		body.add_child(B.box_shape(bx[0], bx[1]))
	var acs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RX
	cyl.height = RE
	acs.shape = cyl
	acs.position = Vector3(0, RE / 2.0, RZ0)
	body.add_child(acs)
	root.add_child(body)


## Raatihuone (C. L. Engel 1831): yksikerroksinen keltainen puutalo, aumakatto ja kellotorni mustalla kellokatolla.
## Raatihuone (C. L. Engel 1831) Wikimedia Commonsin kuvien (1890-luku, 2009, 2014, 2017, 2018, 2021 ja 2022; ks.
## docs/pelin-sisalto.md) ja laserkeilauksen (MML 2011, 2016 ja 2020) mukaan. Yksikerroksinen okrankeltainen
## vaakalaudoitettu puutalo harmaalla kivisokkelilla, tumman harmaa saumapeltinen aumakatto (laser: räystäs 6,0 m ja
## harja 8,3 m maasta, lappeet n. 25°; katon ääriviiva n. 18,7 x 10,1 m, joten seinät 18 x 9,3 m: OSM-pohja on liian
## iso). Torin puolella ei ovea vaan viisi ikkunaa: keskiosassa kolme neljän valkoisen pilasterin välissä, yllä matala
## frontoni lunette-ikkunoineen ja räystäsfriisissä valkoiset pystykonsolit, keskimmäisen ikkunan yllä pieni kello.
## Ikkunoissa kaksi puitetta ja 2 x 3 ruutua, valkoiset vuorilaudat ja koristeelliset otsalistat. Päädyissä kolme
## ikkunaa ja friisissä kolme pientä ikkunaa. Harjan keskellä kahdeksankulmainen kellotorni (laser: räystäslista
## 11,0 m ja säde n. 2,3 m, lyhty 14,7 m): keltainen pystylaudoitus, kellon numerot ja viisarit maalattu laudalle
## pääsuuntien tahkoille, välitahkoilla ikkunat, tumma kahdeksantahkoinen kellokupoli, valkoinen avoin lyhty
## kelloineen, suippo, pallo ja tähtiviiri. Takasivu on kuvaamatta: ovi sinne (arvio).
## Kehys oikeakätinen: +Z torille (Raatihuoneentori), +X pitkä sivu, origo pohjan keskellä alimman maan alla.
const RH_TORI := Vector2(-474.0, -792.0)  # Raatihuoneentorin keskikohta (OSM 41674483)
const RH_YELLOW := Color(0.88, 0.72, 0.5)  # lämmin okra (2014 aurinko 0.88, 0.72, 0.51; 2021 pilvi 0.78, 0.65, 0.49)
const RH_WHITE := Color(0.95, 0.94, 0.9)
const RH_METAL := Color(0.3, 0.31, 0.34)


func _build_raatihuone() -> void:
	var bd := _bld(RAATIHUONE_ID)
	if bd.is_empty():
		return
	var pts := _pts(bd.pts)
	var obb := _obb(pts)
	var base := _base_of(pts)
	var xf := _frame(obb, base, RH_TORI)
	# _frame antaa peilatun kehyksen: X käännetään, jolloin +Z pysyy torilla ja kiertosuunnat ja normaalit ovat oikein.
	if xf.basis.determinant() < 0.0:
		xf.basis.x = -xf.basis.x
	var root := Node3D.new()
	root.name = "Raatihuone"
	root.transform = xf
	add_child(root)
	var oc: Vector2 = obb.center
	var g := maxf(h(oc.x, oc.y) - base, 0.25)  # maan pinta kehyksessä
	var L := 18.0
	var D := 9.3
	var cols := {"white": RH_WHITE, "glass": Color(0.12, 0.15, 0.19), "curtain": Color(0.74, 0.74, 0.72),
		"stone": Color(0.3, 0.3, 0.3), "paint": Color(0.27, 0.26, 0.25), "dark": Color(0.12, 0.12, 0.13),
		"door": Color(0.45, 0.3, 0.2), "metal": RH_METAL, "chimney": Color(0.88, 0.87, 0.83)}
	var bx := {}  # laatikot ja lieriöt väreittäin (append_from)
	var tr := {}  # kolmiot omiin pintoihinsa: samaan SurfaceTooliin append_from:lla lisätyt laatikot hävittivät ne (ks. kirkko)
	for k: String in cols:
		var s1 := SurfaceTool.new()
		s1.begin(Mesh.PRIMITIVE_TRIANGLES)
		bx[k] = s1
	for k: String in ["white", "glass", "metal"]:
		var s2 := SurfaceTool.new()
		s2.begin(Mesh.PRIMITIVE_TRIANGLES)
		tr[k] = s2
	var wall := SurfaceTool.new()  # laudoitus facade.gdshaderilla: väri verteksistä, alfa = laji (WOOD vaaka, BOARD pysty)
	wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	wall.set_uv(Vector2.ZERO)
	wall.set_color(Color(RH_YELLOW.r, RH_YELLOW.g, RH_YELLOW.b, WOOD))
	var roof := SurfaceTool.new()  # saumapelti roof.gdshaderilla
	roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	roof.set_color(Color(RH_METAL.r, RH_METAL.g, RH_METAL.b, SEAM_ROOF))
	var box := func(k: String, size: Vector3, pos: Vector3, rot := Basis()) -> void:
		(bx[k] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(size)), 0, Transform3D(rot, pos))
	var hl := L / 2.0
	var hd := D / 2.0
	var sok := g + 0.65  # sokkelin yläpinta
	var band := g + 4.62  # pilasterien kapiteelit, niiden päällä kiertävä vaakalista
	var fr := g + 5.6  # friisin yläreuna, räystäslista alkaa
	var eave := g + 5.92  # räystään yläpinta (laser 6,0 m kourun kanssa)
	var ridge := g + 8.3  # harja (laser 8,2–8,3 m)
	var ov := 0.45  # räystään ulottuma
	# Sokkeli, laudoitetut seinät ja törmäys rungolle.
	box.call("stone", Vector3(L + 0.12, sok, D + 0.12), Vector3(0, sok / 2.0, 0))
	var cn := [Vector3(-hl, 0, hd), Vector3(hl, 0, hd), Vector3(hl, 0, -hd), Vector3(-hl, 0, -hd)]
	for i in 4:
		var a: Vector3 = cn[i]
		var b: Vector3 = cn[(i + 1) % 4]
		_rh_quad(wall, a + Vector3(0, sok - 0.05, 0), b + Vector3(0, sok - 0.05, 0), b + Vector3(0, fr + 0.02, 0),
			a + Vector3(0, fr + 0.02, 0), (a + b) / 2.0)
	var body := StaticBody3D.new()
	body.add_child(B.box_shape(Vector3(L + 0.12, eave, D + 0.12), Vector3(0, eave / 2.0, 0)))
	root.add_child(body)
	# Nurkkapilasterit kapiteeleineen ja jalustoineen, kapiteelien päällä kiertävä vaakalista, friisin yläpuolella
	# profiloitu räystäslista ja tumma kouru.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * (hl - 0.185), 0, sz * (hd - 0.185))
			box.call("white", Vector3(0.53, band - sok, 0.53), p + Vector3(0, (band + sok) / 2.0, 0))
			box.call("white", Vector3(0.63, 0.14, 0.63), p + Vector3(0, band - 0.07, 0))
			box.call("white", Vector3(0.6, 0.22, 0.6), p + Vector3(0, sok + 0.11, 0))
	for sz: float in [-1.0, 1.0]:
		box.call("white", Vector3(L + 0.2, 0.18, 0.1), Vector3(0, band + 0.09, sz * (hd + 0.05)))
		box.call("white", Vector3(L + 0.3, 0.08, 0.16), Vector3(0, fr + 0.04, sz * (hd + 0.08)))
		box.call("white", Vector3(L + 2.0 * ov, 0.24, ov), Vector3(0, eave - 0.12, sz * (hd + ov / 2.0)))
		box.call("dark", Vector3(L + 2.0 * ov + 0.04, 0.09, 0.1), Vector3(0, eave + 0.04, sz * (hd + ov - 0.03)))
	for sx: float in [-1.0, 1.0]:
		box.call("white", Vector3(0.1, 0.18, D + 0.2), Vector3(sx * (hl + 0.05), band + 0.09, 0))
		box.call("white", Vector3(0.16, 0.08, D + 0.3), Vector3(sx * (hl + 0.08), fr + 0.04, 0))
		box.call("white", Vector3(ov, 0.24, D + 2.0 * ov), Vector3(sx * (hl + ov / 2.0), eave - 0.12, 0))
		box.call("dark", Vector3(0.1, 0.09, D + 2.0 * ov + 0.04), Vector3(sx * (hl + ov - 0.03), eave + 0.04, 0))
	# Aumakatto räystään ulkoreunalta harjalle (kaikki lappeet samassa kulmassa: harjan puolipituus = ex - ez).
	var ex := hl + ov
	var ez := hd + ov
	var rx := ex - ez
	var slope := (ridge - eave) / ez
	var e := [Vector3(-ex, eave, ez), Vector3(ex, eave, ez), Vector3(ex, eave, -ez), Vector3(-ex, eave, -ez)]
	var r0 := Vector3(-rx, ridge, 0)
	var r1 := Vector3(rx, ridge, 0)
	_rh_quad(roof, e[0], e[1], r1, r0, Vector3(0, 1, 1))
	_rh_quad(roof, e[2], e[3], r0, r1, Vector3(0, 1, -1))
	_rh_tri(roof, e[1], e[2], r1, Vector3(1, 1, 0))
	_rh_tri(roof, e[3], e[0], r0, Vector3(-1, 1, 0))
	box.call("metal", Vector3(2.0 * rx, 0.07, 0.14), Vector3(0, ridge + 0.02, 0))
	# Torin puoli: viisi ikkunaa (karmi 1,5 x 2,25 m, alareuna 1,65 m), keskiosassa neljä pilasteria, friisissä
	# kymmenen pystykonsolia ja keskimmäisen ikkunan otsalistan päällä kello.
	var wy := g + 2.775
	var ww := 1.5
	var wh := 2.25
	for x: float in [-6.5, -2.1, 0.0, 2.1, 6.5]:
		_rh_window(bx, tr, Vector3(x, wy, hd), Vector3(0, 0, 1), ww, wh, 3, 1 if x == 0.0 else 0)
	for x: float in [-3.85, -1.05, 1.05, 3.85]:
		box.call("white", Vector3(0.48, band - sok, 0.08), Vector3(x, (band + sok) / 2.0, hd + 0.04))
		box.call("white", Vector3(0.62, 0.14, 0.14), Vector3(x, band - 0.07, hd + 0.07))
		box.call("white", Vector3(0.56, 0.22, 0.12), Vector3(x, sok + 0.11, hd + 0.06))
	var c0 := band + 0.18
	for i in 10:
		var x := (i - 4.5) * 0.83
		box.call("white", Vector3(0.14, fr - c0, 0.08), Vector3(x, (fr + c0) / 2.0, hd + 0.04))
		box.call("white", Vector3(0.2, 0.08, 0.11), Vector3(x, c0 + 0.04, hd + 0.055))
	_rh_wall_clock(bx, Vector3(0, wy + wh / 2.0 + 0.23 + 0.24, hd), Vector3(0, 0, 1))
	# Frontoni: laudoitettu kolmio räystäslistan päällä, valkoiset vinot listat ja niiden päällä poikkikatto, joka
	# jatkuu harjaltaan pääkaton lappeeseen (laakso räystään kulmasta lappeen ja poikkiharjan leikkaukseen).
	var pw := 4.75
	var pt := eave + 1.65
	var zf := hd + 0.5
	_rh_tri(wall, Vector3(-pw, eave, hd), Vector3(pw, eave, hd), Vector3(0, pt - 0.1, hd), Vector3(0, 0, 1))
	var apex := Vector2(0, pt)
	for s: float in [-1.0, 1.0]:
		var foot := Vector2(s * (pw + 0.1), eave + 0.06)
		var d := apex - foot
		var dn := Vector2(-d.y, d.x).normalized()
		if dn.y > 0.0:
			dn = -dn
		var mid := (apex + foot) / 2.0 + dn * 0.12
		box.call("white", Vector3(d.length() + 0.1, 0.24, zf - hd), Vector3(mid.x, mid.y, hd + (zf - hd) / 2.0),
			Basis(Vector3.BACK, atan2(d.y, d.x)))
		var zq := ez - (pt - eave) / slope
		_rh_tri(roof, Vector3(foot.x, foot.y, zf), Vector3(0, pt, zf), Vector3(0, pt, zq), Vector3(s, 2.0, 0))
	_rh_lunette(bx, tr, Vector3(0, eave + 0.02, hd), 0.82)
	# Takasivu (kuvaamatta): neljä ikkunaa ja keskellä pariovi kiviportaineen (arvio).
	for x: float in [-6.5, -2.1, 2.1, 6.5]:
		_rh_window(bx, tr, Vector3(x, wy, -hd), Vector3(0, 0, -1), ww, wh, 3, 0)
	_rh_door(bx, tr, Vector3(0, sok, -hd), Vector3(0, 0, -1))
	for i in 3:
		var top := sok - 0.215 * i
		var dep := 0.55 + 0.35 * i
		var sz := Vector3(2.4 + 0.25 * i, top, dep)
		var sp := Vector3(0, top / 2.0, -hd - dep / 2.0)
		box.call("stone", sz, sp)
		body.add_child(B.box_shape(sz, sp))
	# Päädyt: kolme ikkunaa ja friisissä niiden yllä kolme pientä ikkunaa (2009 kuva ja 1890-luvun kuva).
	for sx: float in [-1.0, 1.0]:
		for z: float in [-2.4, 0.0, 2.4]:
			_rh_window(bx, tr, Vector3(sx * hl, wy, z), Vector3(sx, 0, 0), ww, wh, 3, 0)
			_rh_window(bx, tr, Vector3(sx * hl, (c0 + fr) / 2.0, z), Vector3(sx, 0, 0), 0.55, 0.6, 2, 2)
	# Syöksytorvet: torin puolella ulommilla pilastereilla ja nurkissa, takana nurkissa; yläpäässä mutka kouruun.
	for p: Vector2 in [Vector2(-3.85, 1), Vector2(3.85, 1), Vector2(-hl + 0.25, 1), Vector2(hl - 0.25, 1),
			Vector2(-hl + 0.25, -1), Vector2(hl - 0.25, -1)]:
		var zz := p.y * (hd + 0.2)
		_rh_tube(bx, "white", Vector3(p.x, g + 0.12, zz), Vector3(p.x, fr - 0.15, zz), 0.055)
		_rh_tube(bx, "white", Vector3(p.x, fr - 0.15, zz), Vector3(p.x, eave - 0.02, p.y * (hd + ov - 0.05)), 0.055)
	# Savupiippu takalappeella kaakkoispäädyn puolella (2009 ja 2017 kuvissa vasemmalla torilta katsoen).
	var se := Vector2(0.7, 0.7)  # kaakko pelin koordinaateissa (x itään, z etelään)
	var csx := signf(Vector2(xf.basis.x.x, xf.basis.x.z).dot(se))
	box.call("chimney", Vector3(0.6, 1.5, 0.6), Vector3(csx * (hl - 2.8), g + 7.75, -2.0))
	box.call("dark", Vector3(0.72, 0.08, 0.72), Vector3(csx * (hl - 2.8), g + 8.54, -2.0))
	# Kellotorni harjan keskellä: kahdeksankulmio, tahkon apoteemi 2 m (kuvissa leveys n. 4 m), alaosassa hieman
	# levenevä jalka ja valkoinen vesilista, pystylaudoitus. Kello pääsuuntien tahkoilla (edessä torille),
	# ikkunat välitahkoilla heti räystäslistan alla.
	var t0 := g + 7.0
	var t1 := g + 10.62
	wall.set_color(Color(RH_YELLOW.r, RH_YELLOW.g, RH_YELLOW.b, BOARD))
	_rh_lathe(wall, [Vector2(2.1, t0), Vector2(2.04, g + 8.47)])
	_rh_lathe(wall, [Vector2(2.0, g + 8.55), Vector2(2.0, t1)])
	_rh_lathe(tr["white"], [Vector2(2.07, g + 8.47), Vector2(2.07, g + 8.55)], true, true)
	for i in 8:
		var a := i * PI / 4.0
		var n := Vector3(sin(a), 0, cos(a))
		if i % 2 == 0:
			_rh_painted_clock(bx, n * 2.0 + Vector3(0, t1 - 0.92, 0), n, 0.43)
		else:
			_rh_window(bx, tr, n * 2.0 + Vector3(0, t1 - 0.5, 0), n, 0.7, 0.88, 3, 2)
	# Tornin räystäslista (laser 11,0 m, säde n. 2,3 m) ja kellomainen kahdeksantahkoinen kupoli (kuvista mitattu
	# profiili, laser: 12,3–12,5 m säteellä 1,4–2 m), kulmissa tummat saumat.
	var hc := g + 11.0
	_rh_lathe(tr["white"], [Vector2(2.0, t1), Vector2(2.07, t1), Vector2(2.07, t1 + 0.08), Vector2(2.32, hc - 0.12),
		Vector2(2.32, hc), Vector2(2.2, hc)])
	# Profiili 2021 kuvasta (pystykyljet ja pyöreä olka, alareunassa ulospäin taittuva lista).
	var cup := [Vector2(2.25, 0.0), Vector2(2.17, 0.08), Vector2(2.12, 0.25), Vector2(2.08, 0.55), Vector2(2.03, 0.85),
		Vector2(1.96, 1.1), Vector2(1.85, 1.35), Vector2(1.68, 1.58), Vector2(1.45, 1.78), Vector2(1.18, 1.93),
		Vector2(0.9, 2.02), Vector2(0.8, 2.05)]
	for j in cup.size():
		cup[j] = cup[j] + Vector2(0, hc)
	_rh_lathe(tr["metal"], cup, false, true)
	var kc := 1.0 / cos(PI / 8.0)
	for i in 8:
		var ac := (i + 0.5) * PI / 4.0
		var rad := Vector3(sin(ac), 0, cos(ac))
		for j in cup.size() - 1:
			var p: Vector2 = cup[j]
			var q: Vector2 = cup[j + 1]
			var A := rad * p.x * kc + Vector3(0, p.y, 0)
			var Bq := rad * q.x * kc + Vector3(0, q.y, 0)
			var yv := (Bq - A).normalized()
			var xv := yv.cross(rad).normalized()
			var zv := xv.cross(yv)
			box.call("dark", Vector3(0.05, A.distance_to(Bq) + 0.02, 0.04), (A + Bq) / 2.0 + zv * 0.01, Basis(xv, yv, zv))
	# Avoin lyhty: valkoinen lattia, kahdeksan valkoista pylvästä mustin jaloin, sisällä tumma kello, valkoinen
	# räystäslista (laser n. 14,7 m, kuvan mittasuhteilla 14,4 m), tumma kovera suippo, pallo, sauva, viiri ja tähti.
	var hl0 := hc + 2.05
	_rh_lathe(tr["white"], [Vector2(0.86, hl0), Vector2(0.86, hl0 + 0.08)], true, true)
	for i in 8:
		var ac := (i + 0.5) * PI / 4.0
		var p := Vector3(sin(ac), 0, cos(ac)) * 0.74
		box.call("dark", Vector3(0.14, 0.2, 0.14), p + Vector3(0, hl0 + 0.18, 0), Basis(Vector3.UP, ac))
		box.call("white", Vector3(0.13, 0.67, 0.13), p + Vector3(0, hl0 + 0.615, 0), Basis(Vector3.UP, ac))
	(bx["dark"] as SurfaceTool).append_from(B.Verkot.kuori(B.cyl(0.12, 0.24, 0.32, 12)), 0, Transform3D(Basis(), Vector3(0, hl0 + 0.55, 0)))
	(bx["dark"] as SurfaceTool).append_from(B.Verkot.kuori(B.cyl(0.05, 0.05, 0.25, 6)), 0, Transform3D(Basis(), Vector3(0, hl0 + 0.8, 0)))
	var hs := hl0 + 1.37
	_rh_lathe(tr["white"], [Vector2(0.8, hl0 + 0.95), Vector2(0.86, hl0 + 0.95), Vector2(0.86, hl0 + 1.02),
		Vector2(1.04, hl0 + 1.2), Vector2(1.04, hl0 + 1.32), Vector2(0.75, hs)], true)
	var spire := [Vector2(0.75, 0.0), Vector2(0.5, 0.07), Vector2(0.32, 0.2), Vector2(0.21, 0.38), Vector2(0.14, 0.6),
		Vector2(0.1, 0.82), Vector2(0.07, 0.98), Vector2(0.05, 1.03)]
	for j in spire.size():
		spire[j] = spire[j] + Vector2(0, hs)
	_rh_lathe(tr["metal"], spire, false, true)
	(bx["dark"] as SurfaceTool).append_from(B.Verkot.kuori(B.sphere(0.13, 12)), 0, Transform3D(Basis(), Vector3(0, hs + 1.15, 0)))
	_rh_tube(bx, "dark", Vector3(0, hs + 1.2, 0), Vector3(0, hs + 2.52, 0), 0.022)
	box.call("dark", Vector3(0.5, 0.2, 0.02), Vector3(0.27, hs + 2.05, 0))
	for i in 5:
		var a := i * TAU / 5.0
		var rb := Basis(Vector3.BACK, -a)
		box.call("dark", Vector3(0.05, 0.16, 0.02), Vector3(0, hs + 2.65, 0) + rb * Vector3(0, 0.08, 0), rb)
	# Pinnat väreittäin (vähän piirtokutsuja): laatikot ja kolmiot samaan meshiin omina pintoinaan.
	for k: String in cols:
		var am := ArrayMesh.new()
		(bx[k] as SurfaceTool).commit(am)
		if tr.has(k):
			(tr[k] as SurfaceTool).commit(am)
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[k]
		m.roughness = 0.85
		if k == "glass":
			m.metallic = 0.4
			m.roughness = 0.18
		elif k == "metal" or k == "dark":
			m.metallic = 0.15
			m.roughness = 0.55
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = m
		root.add_child(mi)
	for pair: Array in [[wall, "res://shaders/facade.gdshader"], [roof, "res://shaders/roof.gdshader"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (pair[0] as SurfaceTool).commit()
		mi.material_override = B.shader_mat(pair[1])
		root.add_child(mi)
	spots["raatihuone"] = [root.transform * Vector3(0, 0, D / 2.0 + 2.0), "Raatihuone (Engel 1831)", 3.0]


## Kolmio, jonka normaali osoittaa puolelle out (Godot: etupinta myötäpäivään, ks. kirkon tri_r).
func _rh_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	var vs := [a, b, c]
	if n.dot(out) < 0.0:
		n = -n
	else:
		vs = [a, c, b]
	for v: Vector3 in vs:
		st.set_normal(n)
		st.add_vertex(v)


func _rh_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_rh_tri(st, a, b, c, out)
	_rh_tri(st, a, c, d, out)


## Kahdeksankulmainen pyörähdyskappale profiilista [Vector2(tahkon apoteemi, y), ...] alhaalta ylös: tahko kohti +Z,
## tasainen normaali tahkoittain; cap_bot ja cap_top sulkevat päät.
func _rh_lathe(st: SurfaceTool, prof: Array, cap_bot := false, cap_top := false) -> void:
	var kc := 1.0 / cos(PI / 8.0)
	var first: Vector2 = prof[0]
	var last: Vector2 = prof[prof.size() - 1]
	for i in 8:
		var a0 := (i - 0.5) * PI / 4.0
		var a1 := (i + 0.5) * PI / 4.0
		var rad := Vector3(sin(i * PI / 4.0), 0, cos(i * PI / 4.0))
		var pt := func(r: float, y: float, a: float) -> Vector3: return Vector3(sin(a) * r * kc, y, cos(a) * r * kc)
		for j in prof.size() - 1:
			var p: Vector2 = prof[j]
			var q: Vector2 = prof[j + 1]
			var out := rad * (q.y - p.y) + Vector3.UP * (p.x - q.x)
			if out.length() < 1e-4:
				continue
			if q.x < 1e-3:
				_rh_tri(st, pt.call(p.x, p.y, a0), pt.call(p.x, p.y, a1), Vector3(0, q.y, 0), out)
			else:
				_rh_quad(st, pt.call(p.x, p.y, a0), pt.call(p.x, p.y, a1), pt.call(q.x, q.y, a1), pt.call(q.x, q.y, a0), out)
		if cap_bot and first.x > 1e-3:
			_rh_tri(st, Vector3(0, first.y, 0), pt.call(first.x, first.y, a0), pt.call(first.x, first.y, a1), Vector3.DOWN)
		if cap_top and last.x > 1e-3:
			_rh_tri(st, Vector3(0, last.y, 0), pt.call(last.x, last.y, a0), pt.call(last.x, last.y, a1), Vector3.UP)


## Lieriö kahden pisteen välille (syöksytorvet, sauva).
func _rh_tube(bx: Dictionary, k: String, a: Vector3, b: Vector3, r: float) -> void:
	var yv := (b - a).normalized()
	var ref := Vector3.FORWARD if absf(yv.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var xv := yv.cross(ref).normalized()
	var zv := xv.cross(yv)
	(bx[k] as SurfaceTool).append_from(B.Verkot.kuori(B.cyl(r, r, a.distance_to(b), 8)), 0, Transform3D(Basis(xv, yv, zv), (a + b) / 2.0))


## Ikkuna seinään: at = karmin keskikohta seinän pinnassa, n = ulkonormaali (vaaka), w x hh karmin ulkomitat, kaksi
## puitetta ja rows ruuturiviä. kind 0: otsalista ja matala koristekolmio (kuvissa leikattu koristelauta), 1: otsalista
## ilman kolmiota (julkisivukello yllä), 2: pieni ikkuna ilman otsalistaa, verhoja ja vesipeltiä (friisi, torni).
func _rh_window(bx: Dictionary, tr: Dictionary, at: Vector3, n: Vector3, w: float, hh: float, rows: int, kind: int) -> void:
	var b := Basis(Vector3.UP.cross(n), Vector3.UP, n)
	var put := func(k: String, size: Vector3, p: Vector3) -> void:
		(bx[k] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(size)), 0, Transform3D(b, at + b * p))
	var f := 0.12 if kind < 2 else 0.07
	var dz := 0.08 if kind < 2 else 0.05
	put.call("white", Vector3(w, f, dz), Vector3(0, hh / 2.0 - f / 2.0, dz / 2.0))
	put.call("white", Vector3(w, f, dz), Vector3(0, -hh / 2.0 + f / 2.0, dz / 2.0))
	for s: float in [-1.0, 1.0]:
		put.call("white", Vector3(f, hh - 2.0 * f, dz), Vector3(s * (w / 2.0 - f / 2.0), 0, dz / 2.0))
	var gw := w - 2.0 * f
	var gh := hh - 2.0 * f
	put.call("glass", Vector3(gw, gh, 0.02), Vector3.ZERO)
	if kind < 2:
		for s: float in [-1.0, 1.0]:
			put.call("curtain", Vector3(gw * 0.18, gh * 0.96, 0.01), Vector3(s * gw * 0.39, 0, 0.016))
	# Puitteet: keskipuite ja ruutujen vaakapienat.
	var mz := dz * 0.5
	put.call("white", Vector3(0.07 if kind < 2 else 0.045, gh, mz), Vector3(0, 0, mz / 2.0))
	for j in range(1, rows):
		put.call("white", Vector3(gw, 0.035 if kind < 2 else 0.025, mz * 0.8), Vector3(0, -gh / 2.0 + j * gh / rows, mz * 0.4))
	if kind == 2:
		return
	put.call("white", Vector3(w + 0.12, 0.06, 0.16), Vector3(0, -hh / 2.0 - 0.03, 0.08))
	put.call("white", Vector3(w, 0.16, 0.05), Vector3(0, hh / 2.0 + 0.08, 0.025))
	put.call("white", Vector3(w + 0.24, 0.07, 0.15), Vector3(0, hh / 2.0 + 0.195, 0.075))
	if kind == 1:
		return
	var hw := w / 2.0 + 0.06
	var y0 := hh / 2.0 + 0.23
	var q := func(x: float, y: float, z: float) -> Vector3: return at + b * Vector3(x, y, z)
	_rh_tri(tr["white"], q.call(-hw, y0, 0.12), q.call(hw, y0, 0.12), q.call(0, y0 + 0.2, 0.12), n)
	_rh_quad(tr["white"], q.call(-hw, y0, 0.12), q.call(0, y0 + 0.2, 0.12), q.call(0, y0 + 0.2, 0.0), q.call(-hw, y0, 0.0),
		b * Vector3(-0.2, 1, 0))
	_rh_quad(tr["white"], q.call(0, y0 + 0.2, 0.12), q.call(hw, y0, 0.12), q.call(hw, y0, 0.0), q.call(0, y0 + 0.2, 0.0),
		b * Vector3(0.2, 1, 0))


## Lunette-ikkuna frontonissa: puoliympyrä c:n päällä (c seinän pinnassa), lasi, valkoinen kehys ja puitteet
## (2021 kuva: kolme pystypuitetta ja vaakapuite puolivälissä).
func _rh_lunette(bx: Dictionary, tr: Dictionary, c: Vector3, r: float) -> void:
	var n := 18
	var fw := 0.13
	for i in n:
		var a0 := PI * i / n
		var a1 := PI * (i + 1) / n
		var p := func(a: float, rr: float, z: float) -> Vector3: return c + Vector3(cos(a) * rr, sin(a) * rr, z)
		_rh_tri(tr["glass"], c + Vector3(0, 0, 0.01), p.call(a0, r, 0.01), p.call(a1, r, 0.01), Vector3.BACK)
		_rh_quad(tr["white"], p.call(a0, r, 0.07), p.call(a1, r, 0.07), p.call(a1, r + fw, 0.07), p.call(a0, r + fw, 0.07), Vector3.BACK)
		var mid := (a0 + a1) / 2.0
		_rh_quad(tr["white"], p.call(a0, r + fw, 0.0), p.call(a1, r + fw, 0.0), p.call(a1, r + fw, 0.07), p.call(a0, r + fw, 0.07),
			Vector3(cos(mid), sin(mid), 0))
		_rh_quad(tr["white"], p.call(a0, r, 0.0), p.call(a1, r, 0.0), p.call(a1, r, 0.07), p.call(a0, r, 0.07),
			-Vector3(cos(mid), sin(mid), 0))
	var put := func(size: Vector3, pos: Vector3) -> void:
		(bx["white"] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(size)), 0, Transform3D(Basis(), c + pos))
	put.call(Vector3(2.0 * (r + fw) + 0.1, 0.08, 0.1), Vector3(0, 0.0, 0.05))
	put.call(Vector3(0.05, r, 0.04), Vector3(0, r / 2.0, 0.03))
	for s: float in [-1.0, 1.0]:
		var hgt := r * sqrt(0.75)
		put.call(Vector3(0.05, hgt, 0.04), Vector3(s * r * 0.5, hgt / 2.0, 0.03))
	put.call(Vector3(2.0 * r * sqrt(0.75), 0.05, 0.04), Vector3(0, r * 0.5, 0.03))


## Pariovi kuvaamattomalle takasivulle (arvio): at = kynnyksen keskikohta seinän pinnassa, n = ulkonormaali. Peiliovet,
## valkoinen vuorilauta, ylävalo ja otsalista kuten ikkunoissa.
func _rh_door(bx: Dictionary, tr: Dictionary, at: Vector3, n: Vector3) -> void:
	var b := Basis(Vector3.UP.cross(n), Vector3.UP, n)
	var put := func(k: String, size: Vector3, p: Vector3) -> void:
		(bx[k] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(size)), 0, Transform3D(b, at + b * p))
	var dw := 1.6
	var dh := 2.3
	put.call("door", Vector3(dw, dh, 0.04), Vector3(0, dh / 2.0, 0.02))
	for s: float in [-1.0, 1.0]:
		for pp: Vector2 in [Vector2(0.55, 0.62), Vector2(1.55, 0.95)]:
			put.call("door", Vector3(dw / 2.0 - 0.24, pp.y, 0.03), Vector3(s * dw / 4.0, pp.x, 0.045))
		put.call("dark", Vector3(0.03, 0.14, 0.04), Vector3(s * 0.08, 1.05, 0.07))
		put.call("white", Vector3(0.16, dh + 0.62, 0.09), Vector3(s * (dw / 2.0 + 0.08), (dh + 0.62) / 2.0, 0.045))
	put.call("dark", Vector3(0.02, dh, 0.05), Vector3(0, dh / 2.0, 0.03))
	put.call("white", Vector3(dw, 0.08, 0.07), Vector3(0, dh + 0.04, 0.035))
	put.call("glass", Vector3(dw, 0.42, 0.02), Vector3(0, dh + 0.29, 0.0))
	for x: float in [-0.4, 0.0, 0.4]:
		put.call("white", Vector3(0.04, 0.42, 0.04), Vector3(x, dh + 0.29, 0.02))
	put.call("white", Vector3(dw + 0.32, 0.12, 0.09), Vector3(0, dh + 0.56, 0.045))
	put.call("white", Vector3(dw + 0.32, 0.16, 0.05), Vector3(0, dh + 0.7, 0.025))
	put.call("white", Vector3(dw + 0.56, 0.07, 0.15), Vector3(0, dh + 0.815, 0.075))


## Julkisivun pieni kello: tumma kehys, valkoinen taulu, tuntimerkit ja viisarit (kymmentä yli kymmenen).
func _rh_wall_clock(bx: Dictionary, at: Vector3, n: Vector3) -> void:
	var b := Basis(Vector3.UP.cross(n), Vector3.UP, n)
	var rot := b * Basis(Vector3.RIGHT, PI / 2.0)  # lieriön akseli (Y) seinän normaaliksi
	(bx["paint"] as SurfaceTool).append_from(B.Verkot.kuori(B.cyl(0.24, 0.24, 0.05, 24)), 0, Transform3D(rot, at + b * Vector3(0, 0, 0.025)))
	(bx["white"] as SurfaceTool).append_from(B.Verkot.kuori(B.cyl(0.2, 0.2, 0.06, 24)), 0, Transform3D(rot, at + b * Vector3(0, 0, 0.03)))
	for i in 12:
		var rb := b * Basis(Vector3.BACK, -i * TAU / 12.0)
		(bx["dark"] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(Vector3(0.018, 0.045, 0.01))), 0,
			Transform3D(rb, at + rb * Vector3(0, 0.165, 0.062)))
	_rh_hands(bx, at + b * Vector3(0, 0, 0.065), b, 0.11, 0.16, 0.02)


## Viisarit: tunti ja minuutti (10.10), keskipiste at, kanta b (z = taulun normaali).
func _rh_hands(bx: Dictionary, at: Vector3, b: Basis, lh: float, lm: float, w: float) -> void:
	for hv: Vector2 in [Vector2((10.0 + 10.0 / 60.0) / 12.0, lh), Vector2(10.0 / 60.0, lm)]:
		var rb := b * Basis(Vector3.BACK, -hv.x * TAU)
		(bx["dark"] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(Vector3(w if hv.y == lm else w * 1.4, hv.y, 0.012))), 0,
			Transform3D(rb, at + rb * Vector3(0, hv.y / 2.0 - 0.03, 0.0)))


## Tornin kello maalattuna suoraan laudoitukselle (ei taulua): numeroiden paikalla tummat pystyvedot (kaksinumeroisissa
## kaksi) ja viisarit. at = keskikohta tahkon pinnassa, n = tahkon normaali, r = numerokehän säde.
func _rh_painted_clock(bx: Dictionary, at: Vector3, n: Vector3, r: float) -> void:
	var b := Basis(Vector3.UP.cross(n), Vector3.UP, n)
	for i in range(1, 13):
		var a := i * TAU / 12.0
		var digits := 2 if i >= 10 else 1
		for d in digits:
			var off := (d - (digits - 1) / 2.0) * 0.055
			var p := Vector3(sin(a) * r + off, cos(a) * r, 0.006)
			(bx["paint"] as SurfaceTool).append_from(B.Verkot.kuori(B.boxm(Vector3(0.028, 0.11, 0.012))), 0, Transform3D(b, at + b * p))
	_rh_hands(bx, at + b * Vector3(0, 0, 0.012), b, 0.24, 0.36, 0.03)


## Kajaanin linnan rauniot (OSM 711601524) Linnansaarella 90-luvun asussa. Pohjana laserkeilaus (MML 2011 ja 2016,
## ruutu Q5223C3: muurien ja tornien paikat ja korkeudet 0,5 m ruudukosta linnan kehyksessä) ja ortokuva 2023; asu
## Wikimedia Commonsin kuvista Kajaani_Castle_1–6 (2010), Kajaani_Castle_Ruins_20210421_01–07, Kajaani_Castle_ruins_-
## _panoramio (2004), Kajaanin_linna (2003) ja Kajaanin_linna2 (2016), Kajaani_Castle_ruins_-_tower_remains (2018) ja
## Kajaanin linna 1985 (HK19950323-4744 ja -4748).
## - Kaksi pyöreää tykkitornia pitkän akselin päissä (pohjapiirros 1729): itätorni ulkohalkaisijaltaan 11 m ja noin
##   7 m korkea (laser 137–138 m, piha 130,4 m), itäreuna korkeampi; länsitorni 12 m ja noin 5,5 m (laser
##   135–136,5 m). Rikkonainen yläreuna irtokivin, matala oviaukko vaalealla kivipalkilla, ampuma-aukot ja ylhäällä
##   ikkuna-aukko (2021_06 ja 2018).
## - Muurit 3–5 m korkeita ja paksuja; sisällä poikkimuurit kellarihuoneiksi ja holvikaariset aukot (puoliympyrä,
##   1,2 m leveä). Muurien päällä paksu turve, joka roikkuu reunoilla (ei sillan alla).
## - Kivi sekaladottua harmaata ja punertavaa graniittia vaalein saumoin (shaders/linna_kivi.gdshader): auringossa
##   seinän mediaani Color(0.67, 0.62, 0.56), punertavimmat Color(0.75, 0.64, 0.54), harmaimmat Color(0.58, 0.58, 0.57).
## - Saaren ympäri matala hakatun graniitin laiturimuuri (0,8 m vedestä) ja sillan alla mukulakivipiha (2010).
## - 90-luku: mustat putkikaiteet ja valkoinen lipputanko (1985); 2010-luvun infotolpat ja harmaat kaiteet puuttuvat.
## Linnansilta kulkee raunioiden yli (_build_linnansilta): kannen alle jäävät muurit leikataan palkkien alle, ja
## sillan portaat vievät saaren eteläiselle nurmelle, josta muurien oviaukoista pääsee sisään.
## Linnan kehys: u pitkää akselia kaakkoon, v koilliseen (sillan pohjoispäätä kohti), origo LINNA_C. Laserin
## sillankansi on 1,3 m OSM-tiestä länteen, joten kehys on siirretty niin, että muurit ovat oikein siltaan nähden.
const LINNA_C := Vector2(-279.9, -1030.3)
const LINNA_AX := Vector2(0.83612, 0.54854)
const LINNA_AY := Vector2(0.54854, -0.83612)
## Muurit [u0, v0, u1, v1, paksuus, korkeus maasta, aukot]; aukko [kohta 0..1, leveys, yläreuna, 1 = holvikaari /
## 0 = suora, alareuna] (korkeudet maasta).
const LINNA_WALLS := [
	[-27.6, 12.4, -16.0, 12.4, 1.7, 3.1, [[0.5, 1.2, 2.1, 1, 0.0]]],  # länsiosan pohjoismuuri
	[-16.0, 12.5, 8.5, 12.8, 1.8, 4.0, [[0.62, 1.0, 1.5, 0, 0.6]]],  # pohjoismuuri sillan ali, ikkuna-aukko
	[-27.0, 6.0, -27.0, 12.4, 1.6, 3.0, []],
	# Länsitornin poikkimuuri sivuaa tornin itäkylkeä (laser): tornin oven kohdalla sama aukko kivipalkkeineen.
	[-22.6, 12.4, -22.6, -10.3, 1.6, 3.3, [[0.28, 1.2, 2.1, 1, 0.0], [0.529, 1.0, 1.95, 0, 0.0], [0.83, 1.2, 2.1, 1, 0.0]]],
	[-23.3, -2.6, -15.0, -2.6, 1.5, 3.0, [[0.5, 1.2, 2.1, 1, 0.0]]],
	[-25.5, -10.3, 17.7, -10.3, 2.6, 4.4, [[0.106, 1.2, 2.2, 1, 0.0], [0.66, 1.2, 2.2, 1, 0.0]]],  # etelämuuri, ovet nurmelle
	[-25.5, -10.3, -27.4, -5.2, 2.0, 4.4, []],
	[-1.3, 5.0, 15.5, 5.0, 1.6, 4.0, [[0.29, 1.2, 2.1, 1, 0.0], [0.79, 1.2, 2.1, 1, 0.0]]],  # itäosan pitkät muurit
	[-1.5, -2.8, 15.5, -2.8, 1.6, 4.0, [[0.44, 1.2, 2.1, 1, 0.0]]],
	[8.5, 12.8, 8.5, -10.3, 1.7, 4.2, [[0.165, 1.2, 2.1, 1, 0.0], [0.51, 1.2, 2.1, 1, 0.0], [0.835, 1.2, 2.1, 1, 0.0]]],
	[15.5, 12.8, 15.5, -10.3, 1.7, 4.4, [[0.165, 1.2, 2.1, 1, 0.0], [0.51, 1.2, 2.1, 1, 0.0]]],
	[8.5, 12.8, 19.0, 12.8, 1.8, 5.4, [[0.45, 1.2, 2.1, 1, 0.0]]],  # koillisosan korkea rakennus (laser 6 m)
	[10.0, 18.0, 21.5, 18.0, 2.0, 5.9, [[0.4, 0.6, 1.6, 0, 1.0]]],
	[10.0, 12.8, 10.0, 18.0, 2.0, 5.6, []],
	[21.5, 12.8, 21.5, 18.0, 2.0, 5.6, []],
	[19.0, 12.8, 21.0, 6.8, 1.8, 4.6, []],  # yhdysmuurit itätorniin
	[17.7, -10.3, 21.0, -3.8, 1.8, 4.4, []],
]
## Tornit [u, v, ulkosäde, paksuus, korkeus, oven suunta (astetta u-akselilta v:hen), itäreunan lisäkorkeus].
const LINNA_TOWERS := [[-28.6, 0.4, 6.0, 2.2, 5.5, 0.0, 0.0], [23.7, 1.5, 5.6, 2.0, 6.7, 180.0, 0.6]]
var _lk_tupsut: Array[Transform3D] = []  # turpeen heinätupsut (_lk_turve)
const LINNA_RAILS := [4, 7]  # muurit, joiden päällä mustat putkikaiteet (1985)


func _lk_world(u: float, v: float) -> Vector2:
	return LINNA_C + LINNA_AX * u + LINNA_AY * v


func _build_ruins() -> void:
	var bd := _bld(LINNA_ID)
	if bd.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1604
	var root := Node3D.new()
	root.name = "LinnanRauniot"
	add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turf := SurfaceTool.new()
	turf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops: Array = []
	for w: Array in LINNA_WALLS:
		tops.append(_lk_wall(stone, turf, body, rng, _lk_world(w[0], w[1]), _lk_world(w[2], w[3]), w[4], w[5], w[6], true, 1.5))
	for tw: Array in LINNA_TOWERS:
		_lk_tower(stone, body, rng, tw)
	var smi := MeshInstance3D.new()
	smi.mesh = stone.commit()
	smi.material_override = B.shader_mat("res://shaders/linna_kivi.gdshader", {})
	root.add_child(smi)
	var tmi := MeshInstance3D.new()
	tmi.mesh = turf.commit()
	tmi.material_override = _ground_mat(Color(0.2, 0.27, 0.1), Color(0.37, 0.39, 0.17), 0.13, 1.4, 0.55)
	root.add_child(tmi)
	var ms: Node3D = Matkamaisema.new()
	ms._rng.seed = 1604
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ms._tupas_mesh()
	ms.free()
	mm.instance_count = _lk_tupsut.size()
	for i in _lk_tupsut.size():
		mm.set_instance_transform(i, _lk_tupsut[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.17, 0.23, 0.08), "karki": Color(0.42, 0.45, 0.2)})
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 160.0
	root.add_child(mmi)
	_lk_quay(root)
	_lk_cobbles(root)
	# Mustat putkikaiteet muurien päällä (1985 ja 2003): tolpat 2 m välein, ylä- ja välijohde.
	var black := Color(0.05, 0.05, 0.05)
	for wi: int in LINNA_RAILS:
		var w: Array = LINNA_WALLS[wi]
		var a := _lk_world(w[0], w[1])
		var b := _lk_world(w[2], w[3])
		var wt: Array = tops[wi]
		var prev := Vector3.INF
		var n := int(a.distance_to(b) / 2.0)
		for k in range(1, n):
			var x := float(k) / n
			var top := INF
			for pc: Array in wt:
				if absf(float(pc[0]) - x * a.distance_to(b)) < 1.0:
					top = minf(top, pc[1])
			if top == INF:
				prev = Vector3.INF
				continue
			var q := a.lerp(b, x)
			var p := Vector3(q.x, top + 0.05, q.y)
			B.tube(root, p - Vector3(0, 0.2, 0), p + Vector3(0, 1.0, 0), 0.025, black)
			if prev != Vector3.INF and absf(prev.y - p.y) < 0.6:
				B.tube(root, prev + Vector3(0, 1.0, 0), p + Vector3(0, 1.0, 0), 0.025, black)
				B.tube(root, prev + Vector3(0, 0.5, 0), p + Vector3(0, 0.5, 0), 0.02, black)
			prev = p
	# Valkoinen lipputanko itäosan huoneessa sillan vieressä (1985) ja Suomen lippu.
	var fc := _lk_world(2.5, 1.0)
	var fy := h(fc.x, fc.y)
	B.mesh(root, B.cyl(0.06, 0.08, 12.0, 8), Vector3(fc.x, fy + 6.0, fc.y), Color(0.95, 0.95, 0.95))
	var flag := B.mesh(root, B.boxm(Vector3(0.02, 1.1, 1.8)), Vector3(fc.x, fy + 11.3, fc.y + 0.95), Color(0.95, 0.95, 0.97))
	B.mesh(root, B.boxm(Vector3(0.025, 0.25, 1.8)), flag.position, Color(0.1, 0.25, 0.65))
	B.mesh(root, B.boxm(Vector3(0.025, 1.1, 0.25)), flag.position + Vector3(0, 0, -0.25), Color(0.1, 0.25, 0.65))
	# Kyltti sillan kaiteella portaiden vieressä ja kohde sisäpihalla sillan alla (näkyy myös sillalta).
	if _ls_built:
		var sp := _ls_pt(_ls_gap.y + 1.1, -(LS_HALF - LS_BEAM / 2.0), 0.38)
		var plate := B.sign_plate(root, "KAJAANIN LINNA\n1604–1716", Color(0.25, 0.2, 0.15), Color(0.95, 0.9, 0.75), 0.35, 50, Color(0.95, 0.9, 0.75), "antiikva", {"laji": Kyltit.PUU})
		plate.position = sp + Vector3(0, 1.95, 0)
		plate.rotation.y = atan2(_ls_n.x, _ls_n.y)
		B.mesh(root, B.cyl(0.04, 0.04, 2.1, 10), sp + Vector3(0, 1.05, 0) - Vector3(_ls_n.x, 0, _ls_n.y) * 0.058, Color(0.3, 0.3, 0.3))  # tolppa levyn takana
	var cp := _lk_world(-6.5, 0.5)
	spots["linna"] = [Vector3(cp.x, h(cp.x, cp.y), cp.y), "Kajaanin linnan rauniot", 4.5]
	_tree_clear_spots.append([_lk_world(-8.0, 1.0), 8.0])


## --- Linnanvirta: perhokalastajien pöytä (#109 idea 3) ------------------------------------------------------------------
## Kajaaninjoen pohjoisrannalla Ämmäkosken padon alapuolella (Linnanvirta, vedenpinta n. 122,9 m; padon yläpuolella 130 m):
## matala ranta noin 170 m linnasta länsiluoteeseen, josta linnan rauniot näkyvät ylävirtaan. Rantapiste etsitty maastosta
## (maata, 0,3–0,7 m veden yläpuolella, edessä vettä 3–18 m). Joki virtaa luoteeseen (kohti Oulujärveä).
## Rannalla retkipöytä, sidontapuristin ja perhorasia; leirituolissa Kajaanin perhokalastajien Reijo kahluuhousuissa.
## Esikuva: Maria Renfors opetti perhonsidontaa Kajaanissa 1800-luvulla; perhokalastajat pitävät Linnanvirralla kahvilaa.
## Keksittyä: Reijo, pöytä ja tehtävä.
const PERHO_SPOT := Vector2(-426.0, -1120.0)  # = LINNA_C + (-146, -90)
const PERHO_DIR := Vector2(0.3827, 0.9239)  # vedelle päin
const PERHO_CURRENT := Vector2(-0.845, -0.535) * 0.9  # m/s, alavirtaan


func perho_spot() -> Vector3:
	return Vector3(PERHO_SPOT.x, h(PERHO_SPOT.x, PERHO_SPOT.y), PERHO_SPOT.y)


func perho_dir() -> Vector3:
	return Vector3(PERHO_DIR.x, 0, PERHO_DIR.y)


func perho_current() -> Vector3:
	return Vector3(PERHO_CURRENT.x, 0, PERHO_CURRENT.y)


func _build_perho() -> void:
	var d := PERHO_DIR
	var side := Vector2(-d.y, d.x)
	var tp := PERHO_SPOT - d * 3.4 + side * 1.6
	var root := Node3D.new()
	root.name = "Perhokalastajat"
	add_child(root)
	var gy := h(tp.x, tp.y)
	root.position = Vector3(tp.x, gy, tp.y)
	root.rotation.y = atan2(-d.x, -d.y)  # paikallinen -Z = joelle päin
	var alu := Color(0.72, 0.74, 0.76)
	var top := Color(0.82, 0.7, 0.5)
	# Ranta viettää joelle: jokainen jalka maahan omalle korkeudelleen (gl = maan korkeus paikallisessa kehyksessä).
	var gl := func(lx: float, lz: float) -> float:
		var w := root.transform * Vector3(lx, 0, lz)
		return h(w.x, w.z) - gy
	var ty := maxf(maxf(gl.call(-0.38, -0.26), gl.call(0.38, -0.26)), maxf(gl.call(-0.38, 0.26), gl.call(0.38, 0.26)))
	# Retkipöytä: vaneri ja ristikkäiset alumiinijalat (pöytä vaakatasossa korkeimman jalan mukaan).
	for sx in [-0.38, 0.38]:
		B.tube(root, Vector3(sx, gl.call(sx, -0.26) - 0.03, -0.26), Vector3(sx, ty + 0.69, 0.26), 0.012, alu)
		B.tube(root, Vector3(sx, gl.call(sx, 0.26) - 0.03, 0.26), Vector3(sx, ty + 0.69, -0.26), 0.012, alu)
	# Sidontatarvikkeet (perhotarvikkeet.gd): puristin istujan reunassa (+Z), laatikko, työkalut, rasia ja termos. Peli
	# (perhonsidonta_game.gd) käyttää samoja esineitä: osat kohteen "Perhopoyta" metassa. Origo pöydän pinnan keskellä.
	var tbl := Node3D.new()
	tbl.name = "Perhopoyta"
	tbl.position.y = ty + 0.735
	root.add_child(tbl)
	B.mesh(tbl, B.boxm(Vector3(0.9, 0.03, 0.6)), Vector3(0, -0.015, 0), top).material_override = Kalusteet.puu(Color(0.78, 0.62, 0.42), 0)
	B.mesh(tbl, B.boxm(Vector3(0.92, 0.04, 0.62)), Vector3(0, -0.04, 0), top.darkened(0.25))
	tbl.set_meta("osat", Perhotarvikkeet.poyta(tbl))
	# Pöytä siirtyy sidonnan ajaksi tarkalle näyttämölle (tarkka_nayttamo.gd): varjo jää maahan.
	B.mesh(root, B.boxm(Vector3(0.88, 0.02, 0.58)), Vector3(0, ty + 0.7, 0), top).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for mi: GeometryInstance3D in tbl.find_children("*", "GeometryInstance3D", true, false):
		mi.visibility_range_end = 30.0
	# Sitojan retkijakkara pöydän maan puolella: ristikkäiset jalat ja kangasistuin 0,43 m.
	var jak := Vector3(0.1, 0, 0.88)
	jak.y = maxf(maxf(gl.call(jak.x - 0.17, jak.z - 0.15), gl.call(jak.x + 0.17, jak.z - 0.15)), maxf(gl.call(jak.x - 0.17, jak.z + 0.15), gl.call(jak.x + 0.17, jak.z + 0.15)))
	for sz: float in [-0.15, 0.15]:
		for sx: float in [-1.0, 1.0]:
			B.tube(root, Vector3(jak.x + sx * 0.17, gl.call(jak.x + sx * 0.17, jak.z + sz) - 0.02, jak.z + sz), jak + Vector3(-sx * 0.17, 0.43, sz), 0.011, alu)
	for sx: float in [-0.17, 0.17]:
		B.tube(root, jak + Vector3(sx, 0.43, -0.17), jak + Vector3(sx, 0.43, 0.17), 0.012, alu)
	B.mesh(root, B.boxm(Vector3(0.36, 0.006, 0.32)), jak + Vector3(0, 0.436, 0), Color(0.2, 0.35, 0.25))
	# Vapa nojaa pöytään.
	B.tube(root, Vector3(0.48, gl.call(0.48, 0.1), 0.1), Vector3(0.52, ty + 2.6, -0.9), 0.008, Color(0.25, 0.2, 0.15))
	# Leirituoli pöydän päässä (istuin 0,42 m): Reijo istuu kasvot sitojaan ja puristimeen päin. tuoli: -Z = tuolin etu.
	var etu := Vector3(0.947, 0, 0.32).normalized()
	var chair := Vector3(-1.12, 0, -0.12)
	var tuoli := Node3D.new()
	tuoli.transform = Transform3D(Basis.looking_at(etu), chair)
	chair.y = -INF
	for q: Vector3 in [Vector3(-0.22, 0, -0.2), Vector3(0.22, 0, -0.2), Vector3(-0.22, 0, 0.2), Vector3(0.22, 0, 0.2)]:
		var j := tuoli.transform * q
		chair.y = maxf(chair.y, gl.call(j.x, j.z))
	tuoli.position = chair
	root.add_child(tuoli)
	for sx: float in [-0.22, 0.22]:
		for sz: float in [-0.2, 0.2]:
			var jalka := tuoli.transform * Vector3(sx, 0, sz)
			B.tube(tuoli, Vector3(sx, gl.call(jalka.x, jalka.z) - 0.02 - chair.y, sz), Vector3(sx, 0.42, -sz), 0.01, alu)
		B.tube(tuoli, Vector3(sx, 0.42, 0.2), Vector3(sx, 0.85, 0.3), 0.01, alu)
	B.mesh(tuoli, B.boxm(Vector3(0.46, 0.02, 0.42)), Vector3(0, 0.42, 0), Color(0.2, 0.35, 0.25))  # pinta 0,43
	B.mesh(tuoli, B.boxm(Vector3(0.46, 0.4, 0.02)), Vector3(0, 0.66, 0.26), Color(0.2, 0.35, 0.25), Vector3(-14, 0, 0))
	await _henki("perho")
	var man := Looks.make(root, {"kuka": "perho_reijo", "shirt": Color(0.55, 0.5, 0.35), "pants": Color(0.22, 0.3, 0.2), "hair": "Hair_Buzzed",
		"iakas": true, "hair_color": Color(0.55, 0.55, 0.55), "height": 1.76, "belly": 0.4, "beard": true})
	Looks.add_cap(man)
	man.play("Sitting_Idle", 0.0)
	# Istutuspiste mitattu (Asento.seat_report): pakara lepää kankaalla, ei uppoa siihen eikä leiju.
	Pose.seat(man, etu, chair + Vector3(0, 0.43 + 0.012, 0))
	var floor_y := -INF  # rinteessä korkein kohta jalkaterien alla (kantapäästä varpaisiin)
	for fx: float in [-0.2, 0.0, 0.2]:
		for fz: float in [-0.3, -0.45, -0.6, -0.75]:
			var fp := tuoli.transform * Vector3(fx, 0, fz)
			floor_y = maxf(floor_y, gl.call(fp.x, fp.z))
	Pose.feet_to_floor(man, floor_y, etu)
	man.refresh_pose()  # jalkojen IK voimaan ennen kuin reisien pinta luetaan
	Pose.hands_on_thighs(man, root)
	# Reijon termos nurmella tuolin vieressä, rinteen suuntaan kallellaan.
	var te := Perhotarvikkeet.termos()
	var tk := tuoli.transform * Vector3(0.42, 0, -0.04)
	var tn := Vector3(gl.call(tk.x - 0.1, tk.z) - gl.call(tk.x + 0.1, tk.z), 0.2, gl.call(tk.x, tk.z - 0.1) - gl.call(tk.x, tk.z + 0.1)).normalized()
	te.transform = Transform3D(Basis(Quaternion(Vector3.UP, tn)), Vector3(tk.x, gl.call(tk.x, tk.z), tk.z))
	root.add_child(te)
	root.set_meta("perho_seat", chair + Vector3(0, 0.43, 0))  # istuimen pinta ja maa jalkojen kohdalla (testi)
	root.set_meta("perho_floor", floor_y)
	root.set_meta("perho_etu", etu)
	man.set_meta("perho_reijo", true)
	man.set_meta("nimi", "Reijo")
	# Kyltti seipäässä: KAJAANIN PERHOKALASTAJAT.
	var sg: float = gl.call(1.9, 0.6)
	B.mesh(root, B.cyl(0.03, 0.035, 1.7, 6), Vector3(1.9, sg + 0.55, 0.6), Color(0.45, 0.32, 0.18))
	await _henki("perho")
	var plate := B.sign_plate(root, "KAJAANIN PERHOKALASTAJAT
LINNANVIRTA", Color(0.15, 0.3, 0.22), Color(0.95, 0.92, 0.75), 0.17, 40, Color(0.95, 0.92, 0.75), "funkis", {"laji": Kyltit.PUU, "yksi": true})
	plate.position = Vector3(1.9, sg + 1.25, 0.6)
	Kyltit.tolppaan(plate, 0.035)
	var ep := PERHO_SPOT - d * 4.5 + side * 1.6  # jakkaran takana, pöydän maan puolella
	spots["perho"] = [Vector3(ep.x, h(ep.x, ep.y), ep.y), "[E] Perhokalastajat: sido perho ja heitä Linnanvirtaan (päivisin 8–22)", 1.8]
	_tree_clear_spots.append([tp, 4.5])
	_tree_clear_spots.append([PERHO_SPOT, 3.0])


## Muuri pisteestä a pisteeseen b (maailman xz) paloina (enintään seg m): rikkonainen yläreuna (rag), aukot
## holvikaarin tai suorina, turve päällä (grass). Kannen alle jäävät palat leikataan palkkien alle (ei turvetta);
## tornien sisään (paitsi oman, own) ja portaiden kohdalle ei muuria. Palauttaa [[kohta muurilla, yläreuna], ...].
func _lk_wall(stone: SurfaceTool, turf: SurfaceTool, body: StaticBody3D, rng: RandomNumberGenerator, a: Vector2, b: Vector2,
		thick: float, hgt: float, openings: Array, grass: bool, seg: float, rag := true, own := Vector2.INF) -> Array:
	var out: Array = []
	var L := a.distance_to(b)
	if L < 0.05:
		return out
	var dir := (b - a) / L
	var basis := Basis(Vector3.UP, atan2(dir.x, dir.y))  # paikallinen Z muurin suuntaan, X paksuus
	var ops := openings.duplicate()
	ops.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var pieces: Array = []  # [x0, x1, aukko tai []]
	var x := 0.0
	for o: Array in ops:
		var ox0 := float(o[0]) * L - float(o[1]) / 2.0
		var ox1 := float(o[0]) * L + float(o[1]) / 2.0
		_lk_split(pieces, x, ox0, seg)
		var ns := 6 if int(o[3]) == 1 else 1
		for k in ns:
			pieces.append([lerpf(ox0, ox1, float(k) / ns), lerpf(ox0, ox1, float(k + 1) / ns), o])
		x = ox1
	_lk_split(pieces, x, L, seg)
	var tint := rng.randf_range(0.82, 0.92)  # varjostimessa vcol_scale 1,12: kivipalkki (1,0) erottuu vaaleana
	var phase := rng.randf() * 10.0
	var turve := []  # yhtenäinen turvejakso [alku, loppu, yläpinta]
	for pc: Array in pieces:
		var x0: float = pc[0]
		var x1: float = pc[1]
		var xm := (x0 + x1) / 2.0
		var p := a + dir * xm
		var top_rel := hgt
		if rag:
			top_rel += 0.25 * sin(xm * 0.55 + phase) + 0.12 * sin(xm * 1.7 + phase * 2.0) + rng.randf_range(-0.1, 0.1)
			if rng.randf() < 0.05:
				top_rel -= rng.randf_range(0.4, 0.8)
		if _lk_skip(p, own):
			continue
		var g := h(p.x, p.y)
		var top := g + top_rel
		var under := false
		if _ls_built:
			var ts := _ls_ts(p)
			if ts.x > -1.0 and ts.x < _ls_len + 1.0 and absf(ts.y) < LS_HALF + 0.2 + thick / 2.0:
				var lim := _ls_top(ts.x) - LS_DEPTH - 0.06
				if top > lim:
					top = lim
					under = true
		var y0 := g - 0.4
		var lx := x1 - x0 + 0.03
		var col := Color(tint * rng.randf_range(0.96, 1.05), tint, tint * rng.randf_range(0.94, 1.02))
		var parts: Array = []  # [alareuna, yläreuna, törmäyksen alareuna]
		var o: Array = pc[2]
		if o.is_empty():
			parts.append([y0, top, y0])
		else:
			var o_top := g + float(o[2])
			var o_bot := g + float(o[4])
			if int(o[3]) == 1:
				var r := float(o[1]) / 2.0
				var xs := xm - float(o[0]) * L
				o_top = g + float(o[2]) - r + sqrt(maxf(r * r - xs * xs, 0.0))
			if float(o[4]) > 0.0:
				parts.append([y0, o_bot, y0])
			if not under and top < o_top + 0.35:
				top = o_top + 0.35
			if top > o_top + 0.05:
				parts.append([o_top, top, maxf(o_top, g + 2.05)])
			if int(o[3]) == 0 and float(o[4]) <= 0.0:
				# Suoran oviaukon kivipalkki (vaalea, aukkoa leveämpi; suoralla aukolla on yksi pala).
				var lc := a + dir * float(o[0]) * L
				_lk_box(stone, Transform3D(basis, Vector3(lc.x, o_top + 0.15, lc.y)), Vector3(thick + 0.06, 0.3, float(o[1]) + 0.5), Color(1.0, 0.97, 0.92))
		for pt: Array in parts:
			var yb: float = pt[0]
			var yt: float = pt[1]
			if yt - yb < 0.05:
				continue
			var xf := Transform3D(basis, Vector3(p.x, (yb + yt) / 2.0, p.y))
			_lk_box(stone, xf, Vector3(thick, yt - yb, lx), col)
			var cb: float = pt[2]
			if yt - cb > 0.1:
				var cs := B.box_shape(Vector3(thick, yt - cb, lx))
				cs.transform = Transform3D(basis, Vector3(p.x, (cb + yt) / 2.0, p.y))
				body.add_child(cs)
		out.append([xm, top])
		if grass and not under:
			turve.append(Vector3(x0, x1, top))
		elif not turve.is_empty():
			_lk_turve(turf, turve, a, dir, thick, phase)
			turve = []
	if not turve.is_empty():
		_lk_turve(turf, turve, a, dir, thick, phase)
	return out


## Muurin päällinen turve yhtenäisenä mättäänä (palat = [alku, loppu, yläpinta] muuria pitkin): peittää muurin koko leveydeltä,
## reunat roikkuvat kivien yli, ja pinnassa on kumpareita ja heinätupsuja. Ennen turve oli laatikko joka muurinpalan päällä.
func _lk_turve(turf: SurfaceTool, palat: Array, a: Vector2, dir: Vector2, thick: float, vaihe: float) -> void:
	var x0: float = palat[0].x - 0.08
	var x1: float = palat[-1].y + 0.08
	var n := maxi(4, ceili((x1 - x0) / 0.3))
	var yla := func(x: float) -> float:  # korkein pala 0,65 m:n sisällä: keskiarvokin peittää kivien kulmat
		var y := -INF
		for q: Vector3 in palat:
			if x > q.x - 0.65 and x < q.y + 0.65:
				y = maxf(y, q.z)
		return y
	var s := Vector2(-dir.y, dir.x)
	var w := thick / 2.0
	# Poikkileikkaus: [etäisyys keskeltä, korkeus kiven päältä].
	var prof := [[-w - 0.1, -0.3], [-w - 0.17, -0.12], [-w - 0.12, 0.08], [-w * 0.75, 0.19], [-w * 0.35, 0.24], [0.0, 0.26],
			[w * 0.35, 0.24], [w * 0.75, 0.19], [w + 0.12, 0.08], [w + 0.17, -0.12], [w + 0.1, -0.3]]
	var m := prof.size()
	var p := []
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / n)
		var y: float = (yla.call(maxf(x - 0.4, x0)) + yla.call(x) * 2.0 + yla.call(minf(x + 0.4, x1))) / 4.0
		var paa := i == 0 or i == n  # päädyt kääntyvät alas
		var rivi := PackedVector3Array()
		for j in m:
			var u: float = prof[j][0]
			var k := sin(x * 2.1 + vaihe + u * 1.7) * 0.05 + sin(x * 5.3 + u * 4.0 + vaihe * 3.0) * 0.03
			var reuna := j < 2 or j > m - 3
			var c := a + dir * x + s * (u + (k * 0.8 if reuna else 0.0))
			rivi.append(Vector3(c.x, y + (minf(prof[j][1], -0.1) if paa else float(prof[j][1]) + k * (1.0 if reuna else 0.8)), c.y))
		p.append(rivi)
	var nrm := func(i: int, j: int) -> Vector3:
		var d: Vector3 = p[mini(i + 1, n)][j] - p[maxi(i - 1, 0)][j]
		var e: Vector3 = p[i][mini(j + 1, m - 1)] - p[i][maxi(j - 1, 0)]
		var v := d.cross(e).normalized()
		return v if v.y >= -0.05 else -v
	for i in n:
		for j in m - 1:
			for t: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				turf.set_normal(nrm.call(i + t[0], j + t[1]))
				turf.set_color(Color.WHITE)
				turf.add_vertex(p[i + t[0]][j + t[1]])
	for i in range(1, n):  # heinätupsut: tiheimmin reunoilla
		for j: int in [2, 3, 5, 7, 8]:
			var r := fposmod(sin(i * 12.9898 + j * 78.233 + vaihe) * 43758.5453, 1.0)
			if r < 0.45:
				var kk := lerpf(0.22, 0.42, r / 0.45)
				_lk_tupsut.append(Transform3D(Basis(Vector3.UP, r * 40.0).scaled(Vector3(kk, kk, kk)), (p[i][j] as Vector3).lerp(p[i + 1][j], r) - Vector3(0, 0.02, 0)))


func _lk_split(pieces: Array, x0: float, x1: float, seg: float) -> void:
	if x1 - x0 < 0.02:
		return
	var n := maxi(1, ceili((x1 - x0) / seg))
	for k in n:
		pieces.append([lerpf(x0, x1, float(k) / n), lerpf(x0, x1, float(k + 1) / n), []])


## Ei muuria tornien sisällä (paitsi tornin omat palat) eikä sillan portaiden kohdalla.
func _lk_skip(p: Vector2, own: Vector2) -> bool:
	for tw: Array in LINNA_TOWERS:
		var c := _lk_world(tw[0], tw[1])
		if c.distance_to(own) > 0.1 and p.distance_to(c) < float(tw[2]) - 0.25:
			return true
	if _ls_built:
		var ts := _ls_ts(p)
		if ts.x > _ls_gap.x - 1.0 and ts.x < _ls_gap.y + 1.0 and ts.y < -LS_HALF + 0.2 and ts.y > -LS_HALF - LS_LANDING - LS_STAIR_RUN - 1.5:
			return true
	return false


## Pyöreä tykkitorni kehän sektoreina (pyöreä ulko- ja sisäpinta): oviaukko kivipalkkeineen, ampuma-aukot, ylhäällä
## ikkuna-aukko, rikkonainen yläreuna ja irtokiviä (hampaat). Törmäys sektoreittain, joten oviaukosta pääsee sisään.
func _lk_tower(stone: SurfaceTool, body: StaticBody3D, rng: RandomNumberGenerator, tw: Array) -> void:
	var c := _lk_world(tw[0], tw[1])
	var R: float = tw[2]
	var th: float = tw[3]
	var H: float = tw[4]
	var r0 := R - th
	var rm := R - th / 2.0
	var n := int(round(TAU * R / 1.4))
	var door := deg_to_rad(float(tw[5]))
	var win := door + deg_to_rad(35.0)
	var embr := [door + deg_to_rad(95.0), door + deg_to_rad(150.0), door - deg_to_rad(100.0)]
	var close := func(x: float, y: float) -> bool: return absf(wrapf(x - y, -PI, PI)) < PI / n
	var tint := rng.randf_range(0.82, 0.9)
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var am := (a0 + a1) / 2.0
		var dm := LINNA_AX * cos(am) + LINNA_AY * sin(am)
		var pm := c + dm * rm
		var g := h(pm.x, pm.y)
		var y0 := g - 0.4
		var hh := H + float(tw[6]) * cos(am) + rng.randf_range(-0.6, 0.1)
		var col := Color(tint * rng.randf_range(0.96, 1.05), tint, tint * rng.randf_range(0.94, 1.02))
		var ha := 0.0
		var o_top := 0.0
		var o_bot := 0.0
		var is_door: bool = close.call(am, door)
		if is_door:
			hh = maxf(hh, H - 0.2)
			ha = 0.5 / rm
			o_top = 1.95
		elif close.call(am, win):
			hh = maxf(hh, H + float(tw[6]) * cos(am))
			ha = 0.4 / rm
			o_top = hh - 0.5
			o_bot = hh - 1.5
		else:
			for e: float in embr:
				if close.call(am, e):
					ha = 0.225 / rm
					o_top = 1.5
					o_bot = 1.1
		if ha == 0.0:
			_lk_ring(stone, body, c, r0, R, a0, a1, y0, g + hh, y0, col)
		else:
			_lk_ring(stone, body, c, r0, R, a0, am - ha, y0, g + hh, y0, col)
			_lk_ring(stone, body, c, r0, R, am + ha, a1, y0, g + hh, y0, col)
			if o_bot > 0.0:
				_lk_ring(stone, body, c, r0, R, am - ha, am + ha, y0, g + o_bot, y0, col)
			_lk_ring(stone, body, c, r0, R, am - ha, am + ha, g + o_top, g + hh, maxf(g + o_top, g + 2.05), col)
			if is_door:
				# Oviaukon vaalea kivipalkki (2021_06 ja 2018).
				var tm := -LINNA_AX * sin(am) + LINNA_AY * cos(am)
				_lk_box(stone, Transform3D(Basis(Vector3.UP, atan2(tm.x, tm.y)), Vector3(pm.x, g + o_top + 0.15, pm.y)),
					Vector3(th + 0.06, 0.3, 2.0 * ha * rm + 0.5), Color(1.0, 0.97, 0.92))
		# Irtokiviä yläreunalla (hammastus).
		if rng.randf() < 0.45:
			var aq := am + rng.randf_range(-0.6, 0.6) * PI / n
			var q := c + (LINNA_AX * cos(aq) + LINNA_AY * sin(aq)) * (rm + rng.randf_range(-0.4, 0.4))
			var sz := Vector3(rng.randf_range(0.45, 0.8), rng.randf_range(0.3, 0.6), rng.randf_range(0.45, 0.8))
			_lk_box(stone, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(q.x, g + hh + sz.y / 2.0 - 0.05, q.y)), sz, Color(0.88, 0.86, 0.84))


## Tornin kehän sektori kulmien a0..a1 (linnan kehyksessä u-akselilta) ja säteiden r0..r1 välillä korkeuksille yb..yt:
## kyljet pehmein normaalein ja UV.x kaaren pituutena (kivet jatkuvat kaarella); törmäys jänteen suuntaisena
## laatikkona korkeudesta cb ylöspäin.
func _lk_ring(st: SurfaceTool, body: StaticBody3D, c: Vector2, r0: float, r1: float, a0: float, a1: float, yb: float, yt: float,
		cb: float, col: Color) -> void:
	if yt - yb < 0.05 or a1 - a0 < 0.001:
		return
	st.set_color(col)
	var m := maxi(1, ceili((a1 - a0) * r1 / 0.7))
	var U := Vector3.UP
	for k in m:
		var b0 := lerpf(a0, a1, float(k) / m)
		var b1 := lerpf(a0, a1, float(k + 1) / m)
		var d0 := LINNA_AX * cos(b0) + LINNA_AY * sin(b0)
		var d1 := LINNA_AX * cos(b1) + LINNA_AY * sin(b1)
		for side: int in [0, 1]:
			var r := r1 if side == 0 else r0
			var sg := 1.0 if side == 0 else -1.0
			var p0 := c + d0 * r
			var p1 := c + d1 * r
			var N0 := Vector3(d0.x, 0, d0.y) * sg
			var N1 := Vector3(d1.x, 0, d1.y) * sg
			_lk_quad(st, [Vector3(p0.x, yb, p0.y), Vector3(p1.x, yb, p1.y), Vector3(p1.x, yt, p1.y), Vector3(p0.x, yt, p0.y)], [N0, N1, N1, N0],
				[Vector2(r * b0, yb), Vector2(r * b1, yb), Vector2(r * b1, yt), Vector2(r * b0, yt)])
		var o0 := c + d0 * r1
		var o1 := c + d1 * r1
		var i0 := c + d0 * r0
		var i1 := c + d1 * r0
		_lk_quad(st, [Vector3(o0.x, yt, o0.y), Vector3(o1.x, yt, o1.y), Vector3(i1.x, yt, i1.y), Vector3(i0.x, yt, i0.y)], [U, U, U, U], [o0, o1, i1, i0])
	# Päätypinnat (näkyvät aukkojen reunoissa ja matalamman naapurin kohdalla).
	for e: int in [0, 1]:
		var a := a0 if e == 0 else a1
		var d := LINNA_AX * cos(a) + LINNA_AY * sin(a)
		var tg := -LINNA_AX * sin(a) + LINNA_AY * cos(a)
		var N := Vector3(tg.x, 0, tg.y) * (-1.0 if e == 0 else 1.0)
		var v: Array = []
		for q: Vector3 in [Vector3(r0, yb, 0), Vector3(r1, yb, 0), Vector3(r1, yt, 0), Vector3(r0, yt, 0)]:
			var pp := c + d * q.x
			v.append(Vector3(pp.x, q.y, pp.y))
		_lk_quad(st, v, [N, N, N, N], [_lk_uv(v[0], N), _lk_uv(v[1], N), _lk_uv(v[2], N), _lk_uv(v[3], N)])
	if yt - cb > 0.1:
		var am := (a0 + a1) / 2.0
		var dm := LINNA_AX * cos(am) + LINNA_AY * sin(am)
		var tm := -LINNA_AX * sin(am) + LINNA_AY * cos(am)
		var pc := c + dm * (r0 + r1) / 2.0 * cos((a1 - a0) / 2.0)
		var cs := B.box_shape(Vector3(r1 - r0, yt - cb, 2.0 * r1 * sin((a1 - a0) / 2.0) + 0.05))
		cs.transform = Transform3D(Basis(Vector3.UP, atan2(tm.x, tm.y)), Vector3(pc.x, (cb + yt) / 2.0, pc.y))
		body.add_child(cs)


## Hakatun graniitin laiturimuuri saaren ympäri (2004, 2013 ja 2021: tasainen, noin 0,8 m vedenpinnasta): rantaviiva
## säteittäin saaren keskeltä maaston korkeuskäyrästä (vesi + 0,1 m) ja tasoitettuna.
func _lk_quay(root: Node3D) -> void:
	var cen := _lk_world(0.0, -2.0)
	var wq := _lk_world(0.0, 26.0)
	var wl := water_y(wq.x, wq.y)
	if wl <= NO_WATER:
		wl = 129.7
	var n := 144
	var rad := PackedFloat32Array()
	for i in n:
		var dv := Vector2(cos(TAU * i / n), sin(TAU * i / n))
		var r := 4.0
		while r < 80.0:
			var p := cen + dv * r
			if is_water(p.x, p.y) or h(p.x, p.y) < wl + 0.1:
				break
			r += 0.25
		rad.append(r)
	for pass_i in 2:
		var sm := PackedFloat32Array()
		for i in n:
			sm.append((rad[(i + n - 1) % n] + 2.0 * rad[i] + rad[(i + 1) % n]) / 4.0)
		rad = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := wl + 0.78
	var bot := wl - 1.2
	for i in n:
		var j := (i + 1) % n
		var pa := cen + Vector2(cos(TAU * i / n), sin(TAU * i / n)) * (rad[i] - 0.3)
		var pb := cen + Vector2(cos(TAU * j / n), sin(TAU * j / n)) * (rad[j] - 0.3)
		var dv := pb - pa
		var m := (pa + pb) / 2.0
		_lk_box(st, Transform3D(Basis(Vector3.UP, atan2(dv.x, dv.y)), Vector3(m.x, (top + bot) / 2.0, m.y)), Vector3(1.0, top - bot, dv.length() + 0.08), Color.WHITE)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/linna_kivi.gdshader", {"stone_a": Color(0.5, 0.49, 0.47), "stone_b": Color(0.55, 0.53, 0.5),
		"stone_c": Color(0.44, 0.44, 0.43), "b_share": 0.35, "c_share": 0.25, "mortar": Color(0.34, 0.33, 0.31), "row_h": 0.42,
		"stone_len": 1.7, "irregular": 0.25, "joint_w": 0.022, "tone_var": 0.08, "rim": 0.1, "use_vcol": false})
	root.add_child(mi)


## Mukulakivipiha sillan alla ja sen itäpuolella (2010: Kajaani_Castle_2, 4 ja 6), maaston mukaan.
func _lk_cobbles(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var u0 := -15.0
	var v0 := -6.6
	var step := 0.8
	var nu := int(23.0 / step)
	var nv := int(15.0 / step)
	var at := func(i: int, j: int) -> Vector3:
		var q := _lk_world(u0 + i * step, v0 + j * step)
		return Vector3(q.x, h(q.x, q.y) + 0.05, q.y)
	for j in nv:
		for i in nu:
			var p00: Vector3 = at.call(i, j)
			var p10: Vector3 = at.call(i + 1, j)
			var p11: Vector3 = at.call(i + 1, j + 1)
			var p01: Vector3 = at.call(i, j + 1)
			# Etupinta ylös (Godot: myötäpäivään ylhäältä katsottuna).
			var tris := [p00, p10, p01, p10, p11, p01] if (p10 - p00).cross(p01 - p00).y < 0.0 else [p00, p01, p10, p10, p01, p11]
			for v: Vector3 in tris:
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/linna_kivi.gdshader", {"stone_a": Color(0.47, 0.46, 0.44), "stone_b": Color(0.55, 0.5, 0.45),
		"stone_c": Color(0.38, 0.38, 0.38), "b_share": 0.35, "c_share": 0.25, "mortar": Color(0.33, 0.31, 0.28), "row_h": 0.2,
		"stone_len": 0.22, "irregular": 1.0, "joint_w": 0.03, "tone_var": 0.15, "rim": 0.25, "use_vcol": false, "bump": 1.5})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## Kajaanin paperitehdas kartan länsipuolella oikealla paikallaan (Tihisenniemi): näkyy Tehdaskadun portilta, joen yli ja
## Linnansillalta. Esikuva: Lentokuva Vallaksen ilmakuva 28.7.2000 (Museovirasto, KY157:498.7-9, finna.fi): yksi korkea vaalea
## betonipiippu ja tumma voimalaitos joen puolella, kaksi pitkää valkoista paperikonehallia (etummaisen kyljessä punaiset
## pystyraidat ja ruskea katto), idässä kaupunkiin päin laaja matala varasto (punaruskea seinä valkoisin pilasterein, musta
## katto), lännessä punaiset siilot ja kartiokattoinen torni, kuljettimet, hakekasat ja höyryä katoilta.
## Osat ovat yhdessä meshissä: x = itä, z = etelä, y0 = tontin taso. Portilta on 1,4 km eli kameran kaukorajan ja usvan
## takana: kaukana.gdshader piirtää tehtaan silti, aina kaiken muun taakse, ja utu tulee ympäristön usvan väristä (_mill_utu).
## MILL_KOKO suurentaa tehdasta, jotta se hallitsee portin näkymää (oikea koko olisi portilta vain puomin mittainen).
const MILL_Y := 128.0
const MILL_KOKO := 1.7
var _mill: Node3D
var _kaukotaso: MeshInstance3D  # laaja taso maaston alla (_build_terrain)
var _mill_mat: ShaderMaterial
var _mill_savut: Array[ShaderMaterial] = []
var _mill_t := 0.0


func _build_mill() -> void:
	_mill = Node3D.new()
	_mill.name = "Paperitehdas_horisontissa"
	_mill.position = Vector3(MILL.x, MILL_Y, MILL.y)
	_mill.scale = Vector3.ONE * MILL_KOKO
	add_child(_mill)
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var osa := func(m: Mesh, xf: Transform3D, col: Color) -> void:
		var ar := m.surface_get_arrays(0)
		var p0 := pts.size()
		for q: Vector3 in ar[Mesh.ARRAY_VERTEX]:
			pts.append(xf * q)
			cols.append(col)
		for q: Vector3 in ar[Mesh.ARRAY_NORMAL]:
			nrm.append((xf.basis * q).normalized())
		for i: int in ar[Mesh.ARRAY_INDEX]:
			idx.append(p0 + i)
	var laatikko := func(koko: Vector3, paikka: Vector3, col: Color, kulma := Vector3.ZERO) -> void:
		osa.call(B.boxm(koko), Transform3D(Basis.from_euler(kulma), paikka), col)
	var lierio := func(r1: float, r0: float, h: float, paikka: Vector3, col: Color) -> void:
		osa.call(B.cyl(r1, r0, h, 16), Transform3D(Basis.IDENTITY, paikka + Vector3(0, h / 2.0, 0)), col)
	var valko := Color(0.9, 0.89, 0.85)
	var puna := Color(0.52, 0.16, 0.12)
	var musta := Color(0.13, 0.13, 0.15)
	var ruskea := Color(0.56, 0.48, 0.38)
	var tumma := Color(0.2, 0.22, 0.26)
	# Halli: seinät, katto räystäineen ja pystyraidat (pilasterit) etelä- ja itäseinillä.
	var halli := func(koko: Vector3, c: Vector3, seina: Color, katto: Color, raita: Color, vali: float, lev: float) -> void:
		laatikko.call(koko, c + Vector3(0, koko.y / 2.0, 0), seina)
		laatikko.call(Vector3(koko.x + 1.2, 1.2, koko.z + 1.2), c + Vector3(0, koko.y + 0.6, 0), katto)
		if vali <= 0.0:
			return
		var n := int(koko.x / vali)
		for i in n + 1:
			laatikko.call(Vector3(lev, koko.y - 1.0, 0.8), c + Vector3(-koko.x / 2.0 + koko.x * i / n, koko.y / 2.0, koko.z / 2.0), raita)
		n = maxi(int(koko.z / vali), 1)
		for i in n + 1:
			laatikko.call(Vector3(0.8, koko.y - 1.0, lev), c + Vector3(koko.x / 2.0, koko.y / 2.0, -koko.z / 2.0 + koko.z * i / n), raita)
	halli.call(Vector3(230, 13, 112), Vector3(165, 0, 8), puna, musta, valko, 9.0, 1.6)  # varasto
	for i in 5:  # lastauskatoksen kaaret varaston itäpäässä
		osa.call(B.cyl(5.0, 5.0, 16.0, 12), Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0), Vector3(286, 5.0, -28.0 + i * 10.0)), ruskea)
	for z: float in [-30.0, 25.0]:
		laatikko.call(Vector3(150, 2.6, 6), Vector3(170, 15.4, z), Color(0.32, 0.33, 0.35))  # kattolyhdyt
	laatikko.call(Vector3(34, 4.5, 22), Vector3(75, 16.2, -20), valko)  # ilmastointikonehuone katolla
	halli.call(Vector3(136, 23, 40), Vector3(-8, 0, -22), valko, musta, puna, 0.0, 0.0)  # paperikonehalli, musta katto
	laatikko.call(Vector3(0.8, 12, 12), Vector3(60.4, 8, -26), tumma)
	laatikko.call(Vector3(14, 20, 30), Vector3(66, 10, 6), puna)
	halli.call(Vector3(158, 27, 34), Vector3(-82, 0, 40), valko, ruskea, puna, 14.0, 3.2)  # etummainen halli, punaiset raidat
	for i in 14:  # ilmanvaihtohormit katolla
		laatikko.call(Vector3(4, 3.5, 4), Vector3(-150 + i * 11.0, 29.5, 36.0 + (i % 3) * 5.0), Color(0.45, 0.42, 0.38))
	halli.call(Vector3(66, 15, 40), Vector3(26, 0, 60), Color(0.82, 0.81, 0.78), ruskea, tumma, 11.0, 1.2)  # matala etuosa
	halli.call(Vector3(74, 18, 44), Vector3(-200, 0, 34), Color(0.8, 0.8, 0.8), ruskea, puna, 18.0, 3.0)  # hiomon pää
	halli.call(Vector3(60, 9, 24), Vector3(-130, 0, 92), puna, Color(0.45, 0.52, 0.58), valko, 0.0, 0.0)  # verstas
	# Voimalaitos ja piippu joen puolella.
	laatikko.call(Vector3(38, 50, 32), Vector3(20, 25, -104), tumma)
	laatikko.call(Vector3(38.6, 1.6, 32.6), Vector3(20, 40, -104), Color(0.42, 0.45, 0.5))
	laatikko.call(Vector3(24, 32, 24), Vector3(50, 16, -92), Color(0.27, 0.29, 0.33))
	laatikko.call(Vector3(30, 22, 24), Vector3(98, 11, -104), musta)
	lierio.call(3.1, 5.0, 118.0, Vector3(76, 0, -116), Color(0.86, 0.82, 0.76))
	lierio.call(3.3, 3.3, 1.6, Vector3(76, 117.0, -116), Color(0.4, 0.4, 0.42))
	# Siilot ja kartiokattoinen torni.
	lierio.call(9.0, 9.0, 30.0, Vector3(-172, 0, 70), puna)
	lierio.call(9.0, 9.0, 30.0, Vector3(-190, 0, 74), puna)
	lierio.call(9.0, 9.0, 26.0, Vector3(-152, 0, 66), Color(0.4, 0.45, 0.5))
	lierio.call(17.0, 17.0, 28.0, Vector3(-205, 0, -34), puna)
	lierio.call(2.0, 18.5, 14.0, Vector3(-205, 28, -34), Color(0.62, 0.22, 0.16))
	# Kuljettimet: vino hakekuljetin voimalaitokselle ja pitkä vaakasuora silta puukentälle, pukit alla.
	laatikko.call(Vector3(78, 4, 4), Vector3(-18, 26, -88), Color(0.5, 0.52, 0.54), Vector3(0, 0, deg_to_rad(28)))
	laatikko.call(Vector3(300, 3.6, 4), Vector3(210, 12, -84), ruskea)
	for i in 13:
		laatikko.call(Vector3(1.2, 11, 3.4), Vector3(66 + i * 24.0, 5.5, -84), Color(0.4, 0.36, 0.3))
	# Hake- ja purukasat, pyöreä säiliö ja puupinot.
	for k: Array in [[Vector3(230, 0, -118), 20.0, 11.0], [Vector3(262, 0, -106), 26.0, 13.0], [Vector3(-60, 0, -150), 22.0, 12.0]]:
		lierio.call(1.5, k[1], k[2], k[0], Color(0.8, 0.64, 0.36))
	lierio.call(15.0, 15.0, 17.0, Vector3(338, 0, -40), Color(0.93, 0.93, 0.92))
	for i in 6:
		laatikko.call(Vector3(50, 6, 9), Vector3(-270 + (i % 3) * 8.0, 3, -110 + i * 14.0), Color(0.42, 0.32, 0.22), Vector3(0, 0.25, 0))
	# Metsänreunat tehtaan edessä ja takana, poikittain kaupungista katsoen: kuusien latvat ja tyvi, joka häipyy usvaan.
	# Ilman niitä tehdas leijuu, koska maa katoaa usvaan jo 700 m:n päässä. [etäisyys kaupunkiin päin, latvan korkeus, väri]
	var kohti := (TEHDASKATU_PAA - MILL).normalized()
	var poikki := Vector2(-kohti.y, kohti.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1907
	for m: Array in [[330.0, 7.0, Color(0.14, 0.22, 0.12)], [-420.0, 24.0, Color(0.17, 0.25, 0.17)]]:
		var u := -620.0
		while u < 620.0:
			var lev := rng.randf_range(3.5, 7.0)
			var reuna := clampf((620.0 - absf(u)) / 160.0, 0.0, 1.0)  # metsä madaltuu ja harvenee päissä
			var lat := (float(m[1]) + rng.randf_range(-2.0, 3.0) + sin(u * 0.013) * 3.0) * reuna
			var c2: Vector2 = kohti * (float(m[0]) + rng.randf_range(-12.0, 12.0))
			var a2 := c2 + poikki * (u - lev * 0.35)
			var b2 := c2 + poikki * (u + lev * 1.35)
			var k2 := c2 + poikki * (u + lev * 0.5)
			var savy: Color = (m[2] as Color).lightened(rng.randf_range(0.0, 0.08))
			var p0 := pts.size()
			for q: Array in [[Vector3(a2.x, lat * 0.6, a2.y), reuna * 0.9], [Vector3(k2.x, lat, k2.y), reuna], [Vector3(b2.x, lat * 0.6, b2.y), reuna * 0.9],
					[Vector3(a2.x, -34.0, a2.y), 0.0], [Vector3(b2.x, -34.0, b2.y), 0.0]]:
				pts.append(q[0])
				nrm.append(Vector3(kohti.x, 0.6, kohti.y).normalized())
				cols.append(Color(savy, q[1]))
			idx.append_array(PackedInt32Array([p0, p0 + 1, p0 + 2, p0, p0 + 2, p0 + 4, p0, p0 + 4, p0 + 3]))
			u += lev
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = pts
	ar[Mesh.ARRAY_NORMAL] = nrm
	ar[Mesh.ARRAY_COLOR] = cols
	ar[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	_mill_mat = B.shader_mat("res://shaders/kaukana.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = _mill_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4000.0  # kaukorajan takana: karsinta ei saa pudottaa
	_mill.add_child(mi)
	# Savu piipusta ja höyry hallien katoilta: [paikka, hiukkasia, koko, elinaika, peittävyys].
	for h: Array in [[Vector3(76, 119, -116), 40, 1.0, 14.0, 0.4], [Vector3(-60, 28, -10), 16, 0.6, 7.0, 0.5],
			[Vector3(-22, 26, -14), 16, 0.7, 8.0, 0.5], [Vector3(-190, 30, 0), 14, 0.6, 7.0, 0.45]]:
		var smoke := CPUParticles3D.new()
		smoke.position = h[0]
		smoke.amount = h[1]
		smoke.lifetime = h[3]
		smoke.preprocess = h[3]
		smoke.extra_cull_margin = 4000.0
		smoke.direction = Vector3(0.4, 1, 0)
		smoke.spread = 12.0
		smoke.initial_velocity_min = 3.0
		smoke.initial_velocity_max = 5.0
		smoke.gravity = Vector3(1.2, 0.3, 0)
		smoke.scale_amount_min = 6.0 * float(h[2])
		smoke.scale_amount_max = 14.0 * float(h[2])
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var haipuu := Gradient.new()
		haipuu.set_color(0, Color(1, 1, 1, 1))
		haipuu.set_color(1, Color(1, 1, 1, 0))
		smoke.color_ramp = haipuu
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 8
		sm.rings = 4
		smoke.color = Color(0.94, 0.94, 0.95, h[4])
		var smat := B.shader_mat("res://shaders/kaukana_savu.gdshader")
		_mill_savut.append(smat)
		sm.material = smat
		smoke.mesh = sm
		_mill.add_child(smoke)
	# Taso ja tehdas vain kartalla: huoneet ovat 120 m niiden alla.
	add_child(Horisontti.new([_kaukotaso, _mill] as Array[Node3D], position.y + _kaukotaso.position.y))


## Tehtaan utu ympäristön usvan väristä ja savun kirkkaus päivänvalosta (kaksi kertaa sekunnissa).
func _mill_utu(delta: float) -> void:
	_mill_t -= delta
	if _mill_mat == null or _mill_t > 0.0:
		return
	_mill_t = 0.5
	var env := get_world_3d().environment
	if env == null:
		return
	_mill_mat.set_shader_parameter("utu_vari", env.fog_light_color)
	for m in _mill_savut:
		m.set_shader_parameter("valo", clampf(env.fog_light_color.get_luminance() * 1.25, 0.15, 1.0))


# --- Padot ja Tervakanava ---------------------------------------------------------------------------------------

## Kajaaninjoen padot OSM:stä (waterway=dam): Koivukoski (alue 116914790, voimalaitos 116907604, 1943) ja Ämmäkoski
## (viiva 116908395 ja alue 827706269, voimalaitos 828152690, 1917). Korkeusmallissa vedenpinta laskee porrasta pitkin
## 10–30 m vinona rinteenä; pato tekee siitä pystysuoran: yläallas tyyneksi padon harjaan asti ja alapuoli alakanavan
## tasoon (_fix_dam_water). Ulkoasu Koivukosken kuvista 2014 ja 2016 (Commons; havainnot ks. docs/pelin-sisalto.md):
## betoninen patoseinä, juoksutusaukot teräsluukkuineen, niiden päällä valkoiset tasakattoiset luukkukopit ruskein ovin
## ja ikkunanauhoin sekä musta putkikaide harjalla. Ämmäkosken padosta ei löytynyt kuvaa, joten se on samaa tyyppiä.
## line: padon akseli (x, z), upper: piste yläaltaan puolella, gates: luukkujen paikat akselilla (0..1).
const DAMS := [
	{"name": "Koivukoski", "line": [Vector2(-150, -727), Vector2(-122, -727), Vector2(-110, -706), Vector2(-100, -692),
		Vector2(-58, -689)], "upper": Vector2(-90, -670), "up": 137.5, "lo": 129.9, "gates": [0.62, 0.76, 0.9]},
	{"name": "Ämmäkoski", "line": [Vector2(-404, -1036), Vector2(-395, -1053), Vector2(-392, -1060), Vector2(-386, -1080),
		Vector2(-380, -1098), Vector2(-377, -1112)], "upper": Vector2(-360, -1070), "up": 130.0, "lo": 122.9,
		"gates": [0.42, 0.6, 0.78], "portaalit": true},
]
const DAM_CONCRETE := Color(0.6, 0.58, 0.55)
const DAM_DECK := Color(0.59, 0.53, 0.46)
const DAM_HUT := Color(0.93, 0.92, 0.88)
const DAM_DOOR := Color(0.42, 0.26, 0.16)
const DAM_STEEL := Color(0.24, 0.26, 0.27)
const DAM_RAIL := Color(0.08, 0.08, 0.09)

## Tervakanava (OSM 116908396, waterway=canal, historic): Ämmäkosken ohittava tervaveneiden kanava joen etelärannalla
## Kalkkisillantien vieressä. Matkailijakuvasta 1976 (Commons KK5575-12824): kapea syvä kaivanto suorin
## graniittilohkoseinin, pohjalla vähän vettä, puiset sulkuportit ja polku vartta pitkin. Kaksi osaa: yläpää (portit
## joen puolella) ja sulun jälkeen alaosa, joka on alajuoksun tasossa (vesi 122,9 m).
const CANAL_A := Vector2(-367.3, -1112.2)
const CANAL_B := Vector2(-456.8, -1149.2)
const CANAL_T0 := 0.1   # kaivanto alkaa rannalta (sitä ennen joki)
const CANAL_LOCK := 0.45  # sulkuportit ylä- ja alaosan välissä
const CANAL_HALF := 2.6  # puolileveys seinästä seinään
const CANAL_UP_BED := 124.6
const CANAL_UP_WATER := 125.1
const CANAL_LO_BED := 121.0
const CANAL_LO_WATER := 122.9
const CANAL_STONE := Color(0.5, 0.49, 0.47)
var _canal_bank: Array[PackedFloat32Array] = []  # reunan maa 4 m paloittain sivuittain [-nn (pohjoinen), +nn]: seinän yläreuna
var _canal_cells := {}  # maastoruudut (j * _nx + i), joiden kolmiot osuvat kaivantoon: pois maastoverkosta, tilalle _canal_patch
const CANAL_PATCH_N := 8  # kaivannon ruutujen tiheys paikkaverkossa (4 m / 8 = 0,5 m)


## Keskustan jalkakäytävät talojen seiniin asti (Commons-katukuvat 2009–2017: Kauppakadulla ja sen poikkikaduilla
## asfaltti ajoradan reunasta seinään, ei nurmikaistaa). Maankäytön ruudukossa ajoradan ja talojen välissä oli nurmea
## (OSM:ssä ei jalkakäytäviä): Kauppatorin ja Raatihuoneentorin välisen keskustan katujen ympäriltä nurmi ja piha
## päällysteeksi 8 m ajoradan reunasta. Puistot (kauempana kadusta) jäävät nurmeksi.
const DOWNTOWN_A := Vector2(-163.0, -500.0)  # Kauppatori
const DOWNTOWN_B := Vector2(-474.0, -792.0)  # Raatihuoneentori
const DOWNTOWN_R := 170.0


func _pave_downtown() -> void:
	for r: Dictionary in data.roads:
		if not str(r.type) in ["primary", "secondary", "tertiary", "residential", "pedestrian", "unclassified"]:
			continue
		var reach := float(r.w) / 2.0 + 8.0
		var pts: Array = r.pts
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var mid := (a + b) / 2.0
			if Geometry2D.get_closest_point_to_segment(mid, DOWNTOWN_A, DOWNTOWN_B).distance_to(mid) > DOWNTOWN_R:
				continue
			var i0 := maxi(0, int((minf(a.x, b.x) - reach - _x0) / _cell))
			var i1 := mini(_nx - 1, int((maxf(a.x, b.x) + reach - _x0) / _cell) + 1)
			var j0 := maxi(0, int((minf(a.y, b.y) - reach - _z0) / _cell))
			var j1 := mini(_nz - 1, int((maxf(a.y, b.y) + reach - _z0) / _cell) + 1)
			for j in range(j0, j1 + 1):
				for ii in range(i0, i1 + 1):
					var q := j * _nx + ii
					if _codes[q] != GRASS and _codes[q] != YARD:
						continue
					var c := Vector2(_x0 + ii * _cell, _z0 + j * _cell)
					if Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) <= reach:
						_codes[q] = PAVED


## Etumerkillinen etäisyys padon akselista (positiivinen yläaltaan puolella) ja lähin kohta akselilla (0..1).
func _dam_side(dam: Dictionary, p: Vector2) -> Vector2:
	var pts: Array = dam.line
	var best := INF
	var sd := 0.0
	var along := 0.0
	var total := 0.0
	var lens: Array[float] = []
	for i in pts.size() - 1:
		lens.append((pts[i + 1] as Vector2).distance_to(pts[i]))
		total += lens[i]
	var acc := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := p.distance_to(c)
		if d < best:
			best = d
			var n := (b - a).orthogonal().normalized()
			var up_sign := signf(((dam.upper as Vector2) - a).dot(n))
			sd = d * signf((p - a).dot(n)) * up_sign
			along = (acc + c.distance_to(a)) / total
		acc += lens[i]
	return Vector2(sd, along)


## Vedenpinnan porras padon kohdalle: rinteen solut (tasojen välissä) ja akselin lähisolut saavat ylä- tai alatason
## sen mukaan, kummalla puolella akselia ne ovat.
func _fix_dam_water() -> void:
	for dam: Dictionary in DAMS:
		var pts: Array = dam.line
		var lo_x := INF
		var hi_x := -INF
		var lo_z := INF
		var hi_z := -INF
		for p: Vector2 in pts:
			lo_x = minf(lo_x, p.x)
			hi_x = maxf(hi_x, p.x)
			lo_z = minf(lo_z, p.y)
			hi_z = maxf(hi_z, p.y)
		var up: float = dam.up
		var lo: float = dam.lo
		for j in range(maxi(0, int((lo_z - 30.0 - _z0) / _cell)), mini(_nz, int((hi_z + 30.0 - _z0) / _cell) + 1)):
			for i in range(maxi(0, int((lo_x - 30.0 - _x0) / _cell)), mini(_nx, int((hi_x + 30.0 - _x0) / _cell) + 1)):
				var q := j * _nx + i
				var v := _wl[q]
				if v <= NO_WATER:
					continue
				var s := _dam_side(dam, Vector2(_x0 + i * _cell, _z0 + j * _cell))
				if absf(s.x) > 26.0:
					continue
				var ramp := v > lo + 0.25 and v < up - 0.25
				if not ramp and absf(s.x) > 6.0:
					continue
				_wl[q] = up if s.x > 0.0 else lo


func _dam_upper_near(p: Vector2) -> bool:
	for dam: Dictionary in DAMS:
		var s := _dam_side(dam, p)
		if s.x > -1.0 and s.x < 30.0:
			return true
	return false


## Laatikko janan a-b suuntaisena (pituus janasta), poikkimitta t, korkeudet y0..y1.
func _seg_box(parent: Node3D, a: Vector2, b: Vector2, y0: float, y1: float, t: float, col: Color, collide := true) -> Node3D:
	var c := (a + b) / 2.0
	var d := b - a
	var n: Node3D = B.box(parent, Vector3(d.length(), y1 - y0, t), Vector3(c.x, (y0 + y1) / 2.0, c.y), col, collide)
	n.rotation.y = atan2(-d.y, d.x)
	return n


func _build_dams() -> void:
	for dam: Dictionary in DAMS:
		var root := Node3D.new()
		root.name = "Pato " + str(dam.name)
		add_child(root)
		var pts: Array = dam.line
		var up: float = dam.up
		var lo: float = dam.lo
		var crest := up + 1.2
		var thick := 4.6
		# Patoseinä: alakanavan pohjasta harjaan, ja harjalla vähän leveämpi kansi.
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var dir := (b - a).normalized()
			var ea := a - dir * (0.3 if i > 0 else 0.0)
			var eb := b + dir * (0.3 if i < pts.size() - 2 else 0.0)
			_seg_box(root, ea, eb, lo - 3.0, crest, thick, DAM_CONCRETE)
			_seg_box(root, ea, eb, crest, crest + 0.25, thick + 0.4, DAM_DECK, false)
			# Yläallas padon yläjuoksun puolelle 6 m kaistana (vesiruudukon portaan ruudut ovat alatasossa).
			var nu := (b - a).normalized().orthogonal()
			if ((dam.upper as Vector2) - a).dot(nu) < 0.0:
				nu = -nu
			var wa := ea + nu * (thick / 2.0 + 3.0)
			var wb := eb + nu * (thick / 2.0 + 3.0)
			var ws := _seg_box(root, wa, wb, up - 0.06, up, 6.2, Color(0.2, 0.3, 0.4), false) as MeshInstance3D
			ws.material_override = B.shader_mat("res://shaders/water.gdshader")
			ws.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Kaide kummallakin reunalla: tolpat 2 m välein ja kaksi putkea.
			var n := dir.orthogonal()
			var ln := a.distance_to(b)
			for side: float in [-1.0, 1.0]:
				var off: Vector2 = n * (thick / 2.0 + 0.05) * side
				for k in int(ln / 2.0) + 1:
					var p := a + dir * minf(k * 2.0, ln) + off
					B.mesh(root, B.cyl(0.03, 0.03, 1.05, 6), Vector3(p.x, crest + 0.25 + 0.52, p.y), DAM_RAIL)
				for hy: float in [0.55, 1.05]:
					B.tube(root, Vector3(a.x + off.x, crest + 0.25 + hy, a.y + off.y), Vector3(b.x + off.x, crest + 0.25 + hy, b.y + off.y), 0.03, DAM_RAIL)
		# Juoksutusaukot: tumma aukko patoseinän alajuoksun puolella, teräsluukku nostoruuvein ja valkoinen luukkukoppi
		# harjalla aukon kohdalla. Aukon alla kuohu.
		for g: float in dam.gates:
			var at := _dam_point(dam, g)
			var p: Vector2 = at[0]
			var dir: Vector2 = at[1]
			var n := dir.orthogonal()
			if (p + n * 5.0).distance_to(dam.upper) < (p - n * 5.0).distance_to(dam.upper):
				n = -n  # n osoittaa alajuoksulle
			var face := p + n * (thick / 2.0 + 0.02)
			var yaw := atan2(-dir.y, dir.x)
			var hole := B.mesh(root, B.boxm(Vector3(3.4, 3.2, 0.1)), Vector3(face.x, lo + 1.4, face.y), Color(0.07, 0.07, 0.08))
			hole.rotation.y = yaw
			var gate := B.mesh(root, B.boxm(Vector3(3.0, 2.2, 0.16)), Vector3(face.x + n.x * 0.1, lo + 2.3, face.y + n.y * 0.1), DAM_STEEL)
			gate.rotation.y = yaw
			for k in 4:
				var rib := B.mesh(root, B.boxm(Vector3(3.0, 0.12, 0.08)), Vector3(face.x + n.x * 0.2, lo + 1.4 + k * 0.6, face.y + n.y * 0.2), Color(0.18, 0.19, 0.2))
				rib.rotation.y = yaw
			for side: float in [-1.0, 1.0]:
				# Pilarit luukun sivuilla ja kuohu alla.
				var pp: Vector2 = face + dir * 1.85 * side + n * 0.35
				var pil := B.mesh(root, B.boxm(Vector3(0.5, crest - lo + 1.0, 0.8)), Vector3(pp.x, (lo - 1.0 + crest) / 2.0, pp.y), DAM_CONCRETE)
				pil.rotation.y = yaw
			if dam.get("portaalit", false):
				_hoist_portal(root, p, dir, crest + 0.25, 3.4)  # Ämmäkoski (kuvat 2014–2021): mustat nostoportaalit
			else:
				_hut(root, p, yaw, crest + 0.25)
			_spill(root, face + n * 1.5, n, dir, lo)


## Kohta padon akselilla (0..1): [paikka, suunta].
func _dam_point(dam: Dictionary, t: float) -> Array:
	var pts: Array = dam.line
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i + 1] as Vector2).distance_to(pts[i])
	var want := t * total
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ln := a.distance_to(b)
		if want <= ln or i == pts.size() - 2:
			return [a + (b - a).normalized() * minf(want, ln), (b - a).normalized()]
		want -= ln
	return [pts[0], Vector2.RIGHT]


## Nostoportaali (Ämmäkosken pato ja voimalan välppä, kuvat 2014–2021): kaksi mustaa teräspylvästä, ylhäällä palkki ja
## kaksi nostopyörää. p padon tai seinän suuntainen keskikohta, dir portaalin leveyssuunta, y jalkojen alapää.
func _hoist_portal(parent: Node3D, p: Vector2, dir: Vector2, y: float, w: float, h_ := 4.2) -> void:
	var blk := Color(0.09, 0.09, 0.1)
	for sx: float in [-1.0, 1.0]:
		var q := p + dir * sx * w / 2.0
		B.mesh(parent, B.boxm(Vector3(0.28, h_, 0.28)), Vector3(q.x, y + h_ / 2.0, q.y), blk)
	var a := p - dir * (w / 2.0 + 0.2)
	var b := p + dir * (w / 2.0 + 0.2)
	_seg_box(parent, a, b, y + h_, y + h_ + 0.35, 0.4, blk, false)
	for sx: float in [-0.25, 0.25]:
		var q := p + dir * sx * w
		var wh := B.mesh(parent, B.cyl(0.45, 0.45, 0.08, 16), Vector3(q.x, y + h_ + 0.85, q.y), blk)
		var ax := Vector3(dir.x, 0, dir.y)
		var bx := Vector3.UP.cross(ax).normalized()
		wh.basis = Basis(ax, bx, ax.cross(bx))  # pyörän akseli (paikallinen Y) vaakasuoraan portaalia vasten
		B.mesh(parent, B.cyl(0.05, 0.05, 0.6, 6), Vector3(q.x, y + h_ + 0.5, q.y), blk)


## Ämmäkosken voimalaitos (Onni Tarjanne 1917, OSM 828152690) omana kohteenaan. Massat MML:n laserkeilauksesta 2020
## (ruutu Q5223C3) ja suunnat Kajaanin WMS:n ilmakuvista 1987 ja 2021, ulkoasu Commons-kuvista (luokka "Ämmäkoski power
## plant", 1918 ja 2014–2021). Kehys: s pitkin lounaissivua länsikulmasta (OSM-solmu, −437,9, −1043,0) etelään, t koilliseen.
## Halli 141,7 m (s 0–22, t 0–11) lounaisreunalla, siipi 137,5 m (s 0–6, t 11–23) länsikulmassa, siipi 134,3 m
## (s 4–18, t 11–28,5) alajuoksun puolella ja koko kaakkoisreunalla tulokanavan kansi 130,7 m yläaltaan pinnan tasolla
## (s 18–34): sen reunalla mustat nostoportaalit. Alajuoksun (koillis)sivulla graniittijalusta, kapeat korkeat ikkunat ja
## pyöreät ikkunat; hallin kaakkoisseinässä tumma säleikkö ja yläreunassa pienten ikkunoiden rivi. Kytkinkentän masto
## maalla etelässä (laser 142–147 m). Kuvien 2000-luvun yhtiön logo jätetty pois (peli on 90-luvulla).
const AMMA_O := Vector2(-437.9, -1043.0)
const AMMA_E1 := Vector2(0.88855, 0.45879)  # s: lounaissivun suunta
const AMMA_E2 := Vector2(0.45879, -0.88855)  # t: koilliseen
const AMMA_PLASTER := Color(0.86, 0.8, 0.64)


func _amma_p(s: float, t: float) -> Vector2:
	return AMMA_O + AMMA_E1 * s + AMMA_E2 * t


## Laatikko voimalan kehyksessä (s0..s1, t0..t1, y0..y1), törmäyksellä.
func _amma_box(parent: Node3D, s0: float, s1: float, t0: float, t1: float, y0: float, y1: float, col: Color, collide := true) -> Node3D:
	var c := _amma_p((s0 + s1) / 2.0, (t0 + t1) / 2.0)
	var n: Node3D = B.box(parent, Vector3(s1 - s0, y1 - y0, t1 - t0), Vector3(c.x, (y0 + y1) / 2.0, c.y), col, collide)
	n.rotation.y = atan2(-AMMA_E1.y, AMMA_E1.x)
	return n


## Ikkuna voimalan seinään: kohta seinällä (s, t), ulkonormaali kehyksessä (ns, nt), koko w × h, keskikorkeus y.
func _amma_win(parent: Node3D, s: float, t: float, ns: float, nt: float, w: float, h_: float, y: float, round_ := false) -> void:
	var out := (AMMA_E1 * ns + AMMA_E2 * nt).normalized()
	var p := _amma_p(s, t) + out * 0.04
	var yaw := rad_to_deg(atan2(out.x, out.y))
	if round_:
		var f := B.mesh(parent, B.cyl(w / 2.0 + 0.08, w / 2.0 + 0.08, 0.06, 16), Vector3(p.x, y, p.y), Color(0.95, 0.94, 0.9))
		f.basis = Basis(Vector3.UP.cross(Vector3(out.x, 0, out.y)).normalized(), Vector3(out.x, 0, out.y), Vector3.UP)
		var g := B.mesh(parent, B.cyl(w / 2.0, w / 2.0, 0.08, 16), Vector3(p.x, y, p.y), Color(0.12, 0.14, 0.17))
		g.basis = f.basis
		return
	B.mesh(parent, B.boxm(Vector3(w + 0.14, h_ + 0.14, 0.06)), Vector3(p.x, y, p.y), Color(0.95, 0.94, 0.9), Vector3(0, yaw, 0))
	B.mesh(parent, B.boxm(Vector3(w, h_, 0.08)), Vector3(p.x, y, p.y) + Vector3(out.x, 0, out.y) * 0.01, Color(0.12, 0.14, 0.17), Vector3(0, yaw, 0))


func _build_amma_voimala() -> void:
	if _bld(AMMA_ID).is_empty():
		return
	var root := Node3D.new()
	root.name = "Ämmäkosken voimala"
	add_child(root)
	var granite := Color(0.5, 0.5, 0.49)
	var y0 := 121.5  # perustus joen pohjasta
	# Massat laserin mukaan.
	_amma_box(root, 0.0, 22.0, 0.0, 11.0, y0, 141.7, AMMA_PLASTER)
	_amma_box(root, 0.0, 6.0, 11.0, 23.0, y0, 137.5, AMMA_PLASTER)
	_amma_box(root, 6.0, 18.0, 11.0, 28.5, y0, 134.3, AMMA_PLASTER)
	_amma_box(root, 4.0, 6.0, 23.0, 28.5, y0, 134.3, AMMA_PLASTER)
	for r: Array in [[0.0, 22.0, 0.0, 11.0, 141.7], [0.0, 6.0, 11.0, 23.0, 137.5], [6.0, 18.0, 11.0, 28.5, 134.3]]:
		# Räystäslista ja tumma tasakate.
		_amma_box(root, r[0] - 0.15, r[1] + 0.15, r[2] - 0.15, r[3] + 0.15, r[4] - 0.35, r[4], Color(0.8, 0.74, 0.6), false)
		_amma_box(root, r[0] + 0.2, r[1] - 0.2, r[2] + 0.2, r[3] - 0.2, r[4], r[4] + 0.05, Color(0.32, 0.32, 0.33), false)
	# Alajuoksun (koillis)sivu: graniittijalusta vedestä 129 m:iin siiven ja länsikulman edessä, saumat.
	_amma_box(root, 3.8, 18.2, 28.4, 28.9, y0, 129.0, granite, false)
	_amma_box(root, -0.5, 4.2, 22.9, 23.4, y0, 129.0, granite, false)
	_amma_box(root, -0.5, 0.0, 0.0, 23.4, y0, 127.5, granite, false)
	var y := 123.8
	while y < 129.0:
		_amma_box(root, 3.8, 18.2, 28.9, 28.92, y, y + 0.05, Color(0.36, 0.36, 0.35), false)
		y += 0.9
	# Kapeat korkeat ikkunat graniittiosassa ja pyöreät ikkunat sen yllä (kuva luoteesta joen yli).
	for k in 6:
		var ws := 7.5 + k * 1.7
		_amma_win(root, ws, 28.9, 0.0, 1.0, 0.55, 4.2, 128.4)
	for k in 5:
		_amma_win(root, 8.0 + k * 2.3, 28.5, 0.0, 1.0, 0.7, 0.7, 132.6, true)
	# Hallin koillisseinä siiven yläpuolella: pienten ikkunoiden rivi ja pyöreä ikkuna (kuva).
	for k in 9:
		_amma_win(root, 7.5 + k * 1.6, 11.0, 0.0, 1.0, 0.55, 0.55, 139.8)
	_amma_win(root, 3.0, 23.0, 0.0, 1.0, 1.4, 1.4, 135.6, true)
	# Hallin kaakkoisseinä (kannelle päin): tumma säleikkö ja pienten ikkunoiden rivi yläreunassa.
	_amma_box(root, 22.0, 22.08, 1.5, 6.0, 131.0, 138.5, Color(0.22, 0.22, 0.23), false)
	for k in 18:
		_amma_box(root, 22.06, 22.14, 1.6, 5.9, 131.2 + k * 0.4, 131.26 + k * 0.4, Color(0.4, 0.4, 0.4), false)
	for k in 5:
		_amma_win(root, 22.0, 6.8 + k * 0.9, 1.0, 0.0, 0.5, 0.5, 139.6)
	for k in 12:
		_amma_win(root, 1.0 + k * 1.75, 0.0, 0.0, -1.0, 0.55, 0.55, 139.8)
	# Siiven kaakkoisseinä kannelle päin: ikkunarivi.
	for k in 8:
		_amma_win(root, 18.0, 12.5 + k * 2.0, 1.0, 0.0, 0.7, 1.2, 132.6)
	# Tulokanavan kansi yläaltaan pinnan tasolla ja nostoportaalit sen reunalla vedessä.
	_amma_box(root, 18.0, 34.0, 11.0, 28.5, 129.5, 130.75, Color(0.55, 0.54, 0.52))
	_amma_box(root, 22.0, 30.0, 0.0, 11.0, 129.5, 130.75, Color(0.55, 0.54, 0.52))
	for k in 9:
		var pt := 0.8 + k * 3.3
		var ps := 30.6 if pt < 11.0 else 34.6
		_hoist_portal(root, _amma_p(ps, pt), AMMA_E2, 129.0, 2.6, 5.0)
	for e: Array in [[30.0, 0.0, 30.0, 11.0], [34.0, 11.0, 34.0, 28.5]]:
		var a := _amma_p(e[0], e[1])
		var b := _amma_p(e[2], e[3])
		_seg_box(root, a + AMMA_E1 * 0.05, b + AMMA_E1 * 0.05, 131.8, 131.86, 0.05, Color(0.95, 0.95, 0.93), false)  # kaide
	# Kytkinkentän teräsristikkomasto maalla etelässä (laser 142–147 m).
	var tw := _amma_p(30.0, -5.0)
	var gy := h(tw.x, tw.y)
	var steel := Color(0.72, 0.73, 0.74)
	var hgt := 147.0 - gy
	for cx: float in [-1.6, 1.6]:
		for cz: float in [-1.6, 1.6]:
			B.tube(root, Vector3(tw.x + cx, gy, tw.y + cz), Vector3(tw.x + cx * 0.5, gy + hgt, tw.y + cz * 0.5), 0.06, steel)
	for k in 5:
		var ya := gy + k * hgt / 5.0
		var yb := gy + (k + 1) * hgt / 5.0
		var r0 := 1.6 - k * 0.16
		var r1 := 1.6 - (k + 1) * 0.16
		for sd: Array in [[Vector2(-1, -1), Vector2(1, -1)], [Vector2(1, -1), Vector2(1, 1)], [Vector2(1, 1), Vector2(-1, 1)], [Vector2(-1, 1), Vector2(-1, -1)]]:
			var p0: Vector2 = tw + (sd[0] as Vector2) * r0
			var p1: Vector2 = tw + (sd[1] as Vector2) * r1
			B.tube(root, Vector3(p0.x, ya, p0.y), Vector3(p1.x, yb, p1.y), 0.035, steel)
	for sx: float in [-1.0, 1.0]:
		B.tube(root, Vector3(tw.x - 3.5, gy + hgt - 0.6, tw.y + sx * 0.6), Vector3(tw.x + 3.5, gy + hgt - 0.6, tw.y + sx * 0.6), 0.05, steel)


## Luukkukoppi (noin 3 × 3 × 2,5 m): valkoinen rappaus, tasakatto pienellä räystäällä, ruskea ovi ja ikkunanauha.
func _hut(parent: Node3D, p: Vector2, yaw: float, y: float) -> void:
	var hut := Node3D.new()
	hut.position = Vector3(p.x, y, p.y)
	hut.rotation.y = yaw
	parent.add_child(hut)
	B.box(hut, Vector3(3.0, 2.5, 3.0), Vector3(0, 1.25, 0), DAM_HUT)
	B.mesh(hut, B.boxm(Vector3(3.4, 0.2, 3.4)), Vector3(0, 2.6, 0), Color(0.3, 0.3, 0.31))
	B.mesh(hut, B.boxm(Vector3(3.3, 0.12, 3.3)), Vector3(0, 2.46, 0), Color(0.85, 0.84, 0.8))
	B.mesh(hut, B.boxm(Vector3(0.9, 2.0, 0.06)), Vector3(-0.6, 1.0, 1.52), DAM_DOOR)
	B.mesh(hut, B.boxm(Vector3(0.05, 0.05, 0.08)), Vector3(-0.25, 1.0, 1.56), Color(0.75, 0.72, 0.6))
	for side: float in [-1.0, 1.0]:
		B.mesh(hut, B.boxm(Vector3(2.4, 0.5, 0.06)), Vector3(0, 1.9, -1.52 * side if side < 0.0 else -1.52), Color(0.16, 0.2, 0.24))
		B.mesh(hut, B.boxm(Vector3(0.06, 0.5, 2.2)), Vector3(1.52 * side, 1.9, 0), Color(0.16, 0.2, 0.24))
	B.mesh(hut, B.boxm(Vector3(0.5, 0.5, 0.06)), Vector3(0.7, 1.9, 1.52), Color(0.16, 0.2, 0.24))


## Kuohu luukun alla: valkoiset laikat ja roiske.
var pato_vaahto_pois := 0  # testi: padon alajuoksun vaahtokiekot, jotka jätettiin pois maan alta (V-245)


func _spill(parent: Node3D, p: Vector2, n: Vector2, dir: Vector2, lo: float) -> void:
	var mat := StandardMaterial3D.new()
	Taustarakennus.pida(mat)
	mat.albedo_color = Color(0.93, 0.96, 0.97, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for k in 7:
		var q := p + n * _rng.randf_range(0.0, 6.0) + dir * _rng.randf_range(-1.6, 1.6)
		var r1 := _rng.randf_range(0.8, 1.6)  # säteet arvotaan aina, ettei arvontajärjestys muutu (muu sisältö)
		var r2 := _rng.randf_range(0.8, 1.6)
		if h(q.x, q.y) > lo + 0.02:
			pato_vaahto_pois += 1  # kuiva maa padon juurella: kiekko jäisi maan alle (V-245)
			continue
		var f := B.mesh(parent, B.cyl(r1, r2, 0.05, 10), Vector3(q.x, lo + 0.07, q.y), Color.WHITE)
		f.material_override = mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.set_meta("pato_vaahto", true)
	var spray := CPUParticles3D.new()
	spray.position = Vector3(p.x, maxf(lo, h(p.x, p.y)) + 0.4, p.y)
	spray.amount = 24
	spray.lifetime = 1.6
	spray.direction = Vector3(n.x, 0.6, n.y)
	spray.spread = 25.0
	spray.initial_velocity_min = 1.5
	spray.initial_velocity_max = 3.0
	spray.gravity = Vector3(0, -3.0, 0)
	spray.scale_amount_min = 0.4
	spray.scale_amount_max = 0.9
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(1.3, 0.1, 1.3)
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.97, 0.98, 0.45)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	spray.mesh = sm
	parent.add_child(spray)


## Kanavan pohja kohdassa t (0..1 janalla A–B).
func _canal_bed(t: float) -> float:
	return CANAL_UP_BED if t < CANAL_LOCK else CANAL_LO_BED


## Kaivanto maastoon (V-244). 4 m maastoruudukko ei pysty esittämään 5,2 m leveää pystyseinäistä kaivantoa (kaivetun ja
## kaivamattoman ruudun välinen rinne täytti seinien välin, ja pohja, vesi ja seinät jäivät maan alle). Siksi maa jätetään
## kaivannon kohdalla reunan tasoon (törmäys ja h() kuten kadulla) ja kaivantoon osuvat ruudut jätetään maastoverkosta
## pois (_canal_cells); tilalle tulee tiheämpi paikkaverkko ilman seinien välistä aluetta (_canal_patch). Kävelijä ei
## putoa kaivantoon: seinien päällä näkymätön kaide (_build_canal).
func _dig_canal() -> void:
	var d := CANAL_B - CANAL_A
	var ln := d.length()
	var nn := (d / ln).orthogonal()
	var n_parts := int(ceilf(ln / 4.0))
	# Reunan maa sivuittain 5,5–7,5 m akselista (2 m korkeusmallissa kaivanto näkyy osin vielä 3 m:n päässä), ei
	# vedenpinnan alle (kanavan suulla joen puolella).
	_canal_bank = [PackedFloat32Array(), PackedFloat32Array()]
	for s_i in 2:
		_canal_bank[s_i].resize(n_parts)
	for k in n_parts:
		var t := (k + 0.5) / n_parts
		var c := CANAL_A + d * t
		var water := CANAL_UP_WATER if t < CANAL_LOCK else CANAL_LO_WATER
		for s_i in 2:
			var side := -1.0 if s_i == 0 else 1.0
			var top := water + 0.6
			for off: float in [5.5, 6.5, 7.5]:
				var g := c + nn * off * side
				if not is_water(g.x, g.y):
					top = maxf(top, h(g.x, g.y))
			_canal_bank[s_i][k] = top
	# Seinän yläreuna tasaisemmaksi: liukuva maksimi kolmen palan yli, ettei kansikivi porrastu joka palassa.
	for s_i in 2:
		var raw := _canal_bank[s_i].duplicate()
		for k in n_parts:
			_canal_bank[s_i][k] = maxf(raw[k], maxf(raw[maxi(k - 1, 0)], raw[mini(k + 1, n_parts - 1)]))
	var x_lo := minf(CANAL_A.x, CANAL_B.x) - 12.0
	var x_hi := maxf(CANAL_A.x, CANAL_B.x) + 12.0
	var z_lo := minf(CANAL_A.y, CANAL_B.y) - 12.0
	var z_hi := maxf(CANAL_A.y, CANAL_B.y) + 12.0
	var half_diag := _cell * 0.71
	for j in _nz:
		var z := _z0 + j * _cell
		if z < z_lo or z > z_hi:
			continue
		for i in _nx:
			var x := _x0 + i * _cell
			if x < x_lo or x > x_hi:
				continue
			# Kansikiven alla ja kaivannon kohdalla oleva maa reunan tasoon (kansikiven alapinnan alle).
			var q := j * _nx + i
			var e: Vector3 = _canal_local(Vector2(x, z))
			if e.x >= CANAL_T0 * ln - 0.5 and e.x <= ln and absf(e.y) <= CANAL_HALF + 2.9 and _codes[q] != WATER:
				_h[q] = _canal_bank_at(e.x / ln, signf(e.y) if e.y != 0.0 else 1.0) - 0.1
			# Ruutu verkosta pois, jos se ulottuu seinien väliin (ruudun keskipisteestä puolen lävistäjän päähän).
			if i < _nx - 1 and j < _nz - 1:
				var ce: Vector3 = _canal_local(Vector2(x + _cell * 0.5, z + _cell * 0.5))
				var da := maxf(CANAL_T0 * ln - ce.x, ce.x - ln)
				var dp := absf(ce.y) - CANAL_HALF
				if Vector2(maxf(da, 0.0), maxf(dp, 0.0)).length() < half_diag:
					_canal_cells[q] = true


## Piste kanavan kehyksessä: x = matka A:sta akselia pitkin (m), y = sivuttainen matka (+nn-puolelle positiivinen).
func _canal_local(p: Vector2) -> Vector3:
	var d := CANAL_B - CANAL_A
	var ln := d.length()
	var dir := d / ln
	var r := p - CANAL_A
	return Vector3(r.dot(dir), r.dot(dir.orthogonal()), 0.0)


## Reunan maa kohdassa t (0..1) puolella side (-1 = -nn, 1 = +nn).
func _canal_bank_at(t: float, side: float) -> float:
	var arr: PackedFloat32Array = _canal_bank[0 if side < 0.0 else 1]
	return arr[clampi(int(t * arr.size()), 0, arr.size() - 1)]


## Onko piste seinien välissä (kaivannon sisällä, maa puuttuu). pad 0,4: 0,5 m paikkakolmion kärki on enintään 0,37 m
## keskipisteestä, joten jäljelle jäävä maa pysyy seinän sisällä (seinä 2,6–3,4 m akselista).
func _in_canal(p: Vector2, pad := 0.4) -> bool:
	var e: Vector3 = _canal_local(p)
	var ln := (CANAL_B - CANAL_A).length()
	return e.x >= CANAL_T0 * ln and e.x <= ln and absf(e.y) < CANAL_HALF + pad


## Maaston paikkaverkko kaivannon ruuduille (_canal_cells): ruudun kolmiot tiheämmin (sama lävistäjä ja samat
## korkeudet kuin maastoverkossa, joten reunat osuvat naapuriruutuihin), seinien välinen alue pois.
func _canal_patch(lin: Dictionary) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedFloat32Array()
	var N := CANAL_PATCH_N
	for q: int in _canal_cells:
		var cv: Array = []  # kulmat 00, 10, 01, 11: [paikka, normaali, väri, custom]
		for qq: int in [q, q + 1, q + _nx, q + _nx + 1]:
			cv.append(_terrain_vertex(qq, lin))
		var grid: Array = []  # (N + 1)^2 pistettä [paikka, normaali, väri, custom]
		for b in N + 1:
			for a in N + 1:
				var fu := float(a) / N
				var fv := float(b) / N
				var w: Array
				if fu + fv <= 1.0:
					w = [1.0 - fu - fv, fu, fv, 0.0]
				else:
					w = [0.0, 1.0 - fv, 1.0 - fu, fu + fv - 1.0]
				var pos := Vector3.ZERO
				var nor := Vector3.ZERO
				var col := Color(0, 0, 0, 0)
				var cu := [0.0, 0.0, 0.0, 0.0]
				for k in 4:
					var wk: float = w[k]
					if wk == 0.0:
						continue
					pos += (cv[k][0] as Vector3) * wk
					nor += (cv[k][1] as Vector3) * wk
					col += (cv[k][2] as Color) * wk
					for m in 4:
						cu[m] += float(cv[k][3][m]) * wk
				grid.append([pos, nor.normalized(), col, cu])
		var tri := func(i0: int, i1: int, i2: int) -> void:
			var g0: Array = grid[i0]
			var g1: Array = grid[i1]
			var g2: Array = grid[i2]
			var m: Vector3 = ((g0[0] as Vector3) + (g1[0] as Vector3) + (g2[0] as Vector3)) / 3.0
			if _in_canal(Vector2(m.x, m.z)):
				return
			for g: Array in [g0, g1, g2]:
				v.append(g[0])
				n.append(g[1])
				c.append(g[2])
				u.append_array(g[3])
		var w1 := N + 1
		for b in N:
			for a in N:
				var k := b * w1 + a
				tri.call(k, k + 1, k + w1)
				tri.call(k + 1, k + w1 + 1, k + w1)
	var am := ArrayMesh.new()
	if v.is_empty():
		return am
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_CUSTOM0] = u
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return am


func _build_canal() -> void:
	var root := Node3D.new()
	root.name = "Tervakanava"
	add_child(root)
	var d := CANAL_B - CANAL_A
	var ln := d.length()
	var dir := d / ln
	var nn := dir.orthogonal()
	var yaw := atan2(-dir.y, dir.x)
	var n_parts := _canal_bank[0].size()
	# Kävelijä ei putoa kaivantoon: näkymätön kaide seinien päällä (maa ja sen törmäys ovat kaivannon kohdalla reunan
	# tasossa, _dig_canal). Joen puoleiset päät ovat vettä, jota kävelijä ei ylitä (_walker_logic).
	var kaide := StaticBody3D.new()
	kaide.name = "Kaide"
	root.add_child(kaide)
	# Graniittilohkoseinät 4 m paloina: pohjasta reunan maahan, päällä leveä kansikivi (seinän ja maan rajan päällä).
	for k in n_parts:
		var t0 := float(k) / n_parts
		var t1 := float(k + 1) / n_parts
		if t1 <= CANAL_T0:
			continue
		t0 = maxf(t0, CANAL_T0)
		var tm := (t0 + t1) / 2.0
		var bed := _canal_bed(tm)
		for side: float in [-1.0, 1.0]:
			var top: float = _canal_bank[0 if side < 0.0 else 1][k] + 0.15
			var a := CANAL_A + d * t0 + nn * (CANAL_HALF + 0.4) * side
			var b := CANAL_A + d * t1 + nn * (CANAL_HALF + 0.4) * side
			_seg_box(root, a, b, bed - 0.5, top, 0.8, CANAL_STONE)
			# Lohkojen saumat: tummat vaakaraidat seinän kanavan puoleisessa pinnassa.
			var face_a := CANAL_A + d * t0 + nn * (CANAL_HALF - 0.01) * side
			var face_b := CANAL_A + d * t1 + nn * (CANAL_HALF - 0.01) * side
			var y := bed + 0.55
			while y < top - 0.2:
				_seg_box(root, face_a, face_b, y, y + 0.05, 0.02, Color(0.34, 0.33, 0.31), false)
				y += 0.6
			var ca := CANAL_A + d * t0 + nn * (CANAL_HALF + 1.6) * side
			var cb := CANAL_A + d * t1 + nn * (CANAL_HALF + 1.6) * side
			_seg_box(root, ca, cb, top - 0.25, top, 2.6, Color(0.47, 0.46, 0.43))
			var km := (a + b) / 2.0
			# Kaiteessa aukko sulun kävelysillan kohdalla (_sulkusilta).
			for vali: Vector2 in _ilman_valia(Vector2(t0 * ln, t1 * ln), CANAL_LOCK * ln - SULKUSILTA_X, SULKUSILTA_W / 2.0):
				var kp := km + dir * ((vali.x + vali.y) / 2.0 - tm * ln)
				var ks := B.box_shape(Vector3(vali.y - vali.x + 0.05, 1.4, 0.4), Vector3(kp.x, top + 0.7, kp.y))
				ks.rotation.y = yaw
				kaide.add_child(ks)
		# Pohja ja vesi.
		var pa := CANAL_A + d * t0
		var pb := CANAL_A + d * t1
		_seg_box(root, pa, pb, bed - 0.3, bed, CANAL_HALF * 2.0, Color(0.32, 0.29, 0.24))
		var wy := CANAL_UP_WATER if tm < CANAL_LOCK else CANAL_LO_WATER
		var wm := _seg_box(root, pa, pb, wy - 0.05, wy, CANAL_HALF * 2.0, Color(0.16, 0.15, 0.12), false) as MeshInstance3D
		wm.material_override = B.shader_mat("res://shaders/water.gdshader")
	# Päätyihin poikittain: yläportin seinällä ja alapään suulla (maa jatkuu suun ohi rannalle).
	for t: float in [CANAL_T0, 1.0]:
		var kt := mini(int(t * n_parts), n_parts - 1)
		var kk := maxf(_canal_bank[0][kt], _canal_bank[1][kt]) + 0.15
		var kc := CANAL_A + d * t - dir * (0.0 if t < 0.5 else 0.25)
		var ks := B.box_shape(Vector3(0.4, 1.4, CANAL_HALF * 2.0 + 1.6), Vector3(kc.x, kk + 0.7, kc.y))
		ks.rotation.y = yaw
		kaide.add_child(ks)
	# Päätyseinät: rannan puoleinen pää (yläportin takana joki) ja sulun porras.
	for t: float in [CANAL_T0, CANAL_LOCK]:
		var c := CANAL_A + d * t
		var kt := mini(int(t * n_parts), n_parts - 1)
		var top: float = maxf(_canal_bank[0][kt], _canal_bank[1][kt]) + 0.15
		var low := CANAL_LO_BED if t == CANAL_LOCK else CANAL_UP_BED
		var wall := B.box(root, Vector3(0.8, top - low + 0.5, CANAL_HALF * 2.0 + 1.6), Vector3(c.x, (top + low - 0.5) / 2.0, c.y), CANAL_STONE)
		wall.rotation.y = yaw
		# Puiset sulkuportit (kaksi lehteä V:nä yläjuoksulle päin) seinän alajuoksun puolella.
		var gy0 := CANAL_LO_BED if t == CANAL_LOCK else CANAL_UP_BED
		for side: float in [-1.0, 1.0]:
			var hinge := c + dir * 0.6 + nn * CANAL_HALF * side
			var tip := c + dir * 1.4 + nn * 0.05 * side
			_seg_box(root, hinge, tip, gy0, top - 0.1, 0.3, Color(0.3, 0.22, 0.15))
			for k in 4:
				var yy := gy0 + 0.5 + k * (top - gy0 - 0.6) / 3.5
				_seg_box(root, hinge + dir * 0.02, tip + dir * 0.02, yy, yy + 0.12, 0.34, Color(0.18, 0.15, 0.12), false)
			# Kääntöpuomi (balance beam) portin yläpäästä rannalle.
			var beam_end := hinge + dir * 0.2 + nn * 3.2 * side
			_seg_box(root, hinge, beam_end, top + 0.1, top + 0.35, 0.28, Color(0.32, 0.24, 0.16), false)
	_sulkusilta(root, kaide, dir, nn, yaw)
	# Kyltti kanavan alkuun Kalkkisillantien puolelle (-nn: tie on kanavan pohjoispuolella), teksti tielle päin.
	var sp := CANAL_A + d * (CANAL_T0 + 0.06) - nn * (CANAL_HALF + 3.4)
	var gy := h(sp.x, sp.y)
	B.sign_pole(root, Vector3(sp.x, gy, sp.y), 1.6)
	var plate := B.sign_plate(root, "TERVAKANAVA", Color(0.36, 0.22, 0.12), Color(0.96, 0.92, 0.82), 0.34, 52, Color(0.96, 0.92, 0.82), "funkis", {"laji": Kyltit.PUU, "yksi": true})
	plate.position = Vector3(sp.x, gy + 1.75, sp.y)
	plate.rotation.y = atan2(-nn.x, -nn.y)
	Kyltit.tolppaan(plate)
	# Näytöksen kyltti saman tolpan alle ja E-paikka kyltin eteen tien puolelle (#111 idea 12, sulku_game.gd).
	var plate2 := B.sign_plate(root, "TERVANSOUTUNÄYTÖS KLO 12–16", Color(0.96, 0.92, 0.82), Color(0.2, 0.12, 0.08), 0.3, 44, Color(0.36, 0.22, 0.12), "funkis", {"laji": Kyltit.PUU, "yksi": true})
	Kyltit.skaalaa(plate2, 0.2 / float(plate2.get_meta("height")))
	plate2.position = Vector3(sp.x, gy + 1.42, sp.y)
	plate2.rotation.y = atan2(-nn.x, -nn.y)
	Kyltit.tolppaan(plate2)
	var ssp := sp - nn * 1.3
	spots["sulku"] = [Vector3(ssp.x, h(ssp.x, ssp.y), ssp.y), "[E] Tervakanava: auta sulkuvahtia sulutuksessa (12–16)", 3.0]


## Sulun kävelysilta kanavan yli saarekkeelle (V-742: portin yli ei päässyt, ja saarekkeelle joutui hyppimään päätymuurin ja
## padon välistä). Lankkukansi sulkuseinän päällä portin yläjuoksun puolella, puukaiteet ja loivat lankkuluiskat rannoille.
## Kävelytaso sulkuporttien kohdalla on tavallinen; tämän sulun sillasta ei löytynyt kuvaa, joten malli on oletus.
const SULKUSILTA_W := 1.5  # leveys kanavan suunnassa
const SULKUSILTA_X := 0.8  # keskilinja sulkuseinästä yläjuoksulle
const SULKUSILTA_LUISKA := 3.0


## Väli v ilman kohtaa c ± r (0–2 palaa).
func _ilman_valia(v: Vector2, c: float, r: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if v.x < c - r:
		out.append(Vector2(v.x, minf(v.y, c - r)))
	if v.y > c + r:
		out.append(Vector2(maxf(v.x, c + r), v.y))
	return out


func _sulkusilta(root: Node3D, kaide: StaticBody3D, dir: Vector2, nn: Vector2, yaw: float) -> void:
	var ln := (CANAL_B - CANAL_A).length()
	var c := CANAL_A + dir * (CANAL_LOCK * ln - SULKUSILTA_X)
	var kt := mini(int(CANAL_LOCK * _canal_bank[0].size()), _canal_bank[0].size() - 1)
	var y := maxf(_canal_bank[0][kt], _canal_bank[1][kt]) + 0.15 + 0.2  # kannen yläpinta sulkuseinän päällä
	var hl := CANAL_HALF + 1.4  # kannen puolikas
	var puu := Color(0.5, 0.41, 0.3)
	var tumma := Color(0.34, 0.27, 0.19)
	# Kannattimet ja poikittaiset lankut.
	for sx: float in [-0.5, 0.5]:
		var q := c + dir * sx
		_seg_box(root, q - nn * hl, q + nn * hl, y - 0.2, y - 0.05, 0.14, tumma, false)
	var lankkuja := int(hl * 2.0 / 0.2)
	for k in lankkuja:
		var q := c + nn * (-hl + (k + 0.5) * hl * 2.0 / lankkuja)
		var savy := puu.lightened(0.07 * float((k * 7) % 4) / 3.0)
		B.mesh(root, B.boxm(Vector3(SULKUSILTA_W, 0.05, hl * 2.0 / lankkuja - 0.015)), Vector3(q.x, y - 0.025, q.y), savy, Vector3(0, rad_to_deg(yaw), 0))
	var ks := B.box_shape(Vector3(SULKUSILTA_W, 0.2, hl * 2.0), Vector3(c.x, y - 0.1, c.y))
	ks.rotation.y = yaw
	kaide.add_child(ks)
	for side: float in [-1.0, 1.0]:
		# Luiska kannen päästä maahan.
		var p := c + nn * hl * side
		var e := c + nn * (hl + SULKUSILTA_LUISKA) * side
		var a3 := Vector3(p.x, y, p.y)
		var b3 := Vector3(e.x, h(e.x, e.y) + 0.03, e.y)
		var z := (b3 - a3).normalized()
		var x := Vector3(dir.x, 0, dir.y)
		if x.cross(z).y > 0.0:
			x = -x
		var kanta := Basis(x, z.cross(x), z)
		var pit := a3.distance_to(b3)
		var n_l := int(pit / 0.2)
		for k in n_l:
			var m := B.mesh(root, B.boxm(Vector3(SULKUSILTA_W, 0.05, pit / n_l - 0.015)), Vector3.ZERO, puu.lightened(0.07 * float((k * 5) % 4) / 3.0)) as MeshInstance3D
			m.transform = Transform3D(kanta, a3.lerp(b3, (k + 0.5) / n_l) - kanta.y * 0.025)
		var rs := B.box_shape(Vector3(SULKUSILTA_W, 0.2, pit + 0.1))
		rs.transform = Transform3D(kanta, (a3 + b3) / 2.0 - kanta.y * 0.1)
		kaide.add_child(rs)
	# Kaiteet kummallakin reunalla: tolpat, käsijohde ja välijohde.
	for sx: float in [-1.0, 1.0]:
		var r0 := c + dir * sx * (SULKUSILTA_W / 2.0 - 0.05)
		for k in 6:
			var q := r0 + nn * lerpf(-hl + 0.1, hl - 0.1, k / 5.0)
			B.mesh(root, B.boxm(Vector3(0.09, 1.1, 0.09)), Vector3(q.x, y + 0.45, q.y), tumma, Vector3(0, rad_to_deg(yaw), 0))
		_seg_box(root, r0 - nn * hl, r0 + nn * hl, y + 0.98, y + 1.04, 0.12, puu, false)
		_seg_box(root, r0 - nn * hl, r0 + nn * hl, y + 0.5, y + 0.58, 0.05, puu, false)
		var kk := B.box_shape(Vector3(0.1, 1.4, hl * 2.0), Vector3(r0.x, y + 0.7, r0.y))
		kk.rotation.y = yaw
		kaide.add_child(kk)


# --- Kauppatori 90-luvulla --------------------------------------------------------------------------------------

## Kauppatori (OSM 571430614) kesälauantaina. 90-luvun torikuvia ei löytynyt; tori kunnostettiin 1976 ja seuraavan
## kerran vasta 2025, joten asu on kaupungin yleissuunnitelman 2011 kuvista ja torikuvauksista (docs/pelin-sisalto.md):
## keskellä kulunut asfaltti valkoisin pysäköintiviivoin, reunoilla leveä nupukiveys, korkeat mastovalaisimet
## litteine kupuineen, vihreävalkoraitaiset harjakattoteltat kukkatelineineen, valkoinen vaateteltta, harmaaksi
## maalatut puiset pukkipöydät käsin maalatuin kyltein ("SUKEVAN MANSIKKAA SUORAAN TILALTA"), kauppiaiden
## pakettiautot kojujen vieressä, pieni harjakattoinen kahvikoju ja grillikioski. Rannan puolella iso lehtipuurivi
## ja kaksi isoa kuusta (toisessa jouluvalot talvella; Yle 2025). Kesälauantaina 14–16 myyntipaikkaa.
var keittokoju: Node3D  # muikkukeittokoju torin rannan puoleisella reunalla (keitto_game.gd, #111 idea 13)
const TORI_ASFALTTI := 0.095  # torin asfalttikeskustan korkeus maaston (h) yllä
var marjapoyta: Node3D  # pelaajan oma toripaikka rannan puoleisessa rivissä (torimyynti_game.gd); +Z = asiakkaiden puoli
var tori_people: Array = []  # [hahmo, x0, x1, matka, suunta, z, juuri, maa]
## Torikaupan osat (V-521): [solmu, paikan solmu, puolileveys]. Pöydät, teltat, pakettiautot ja myyjät ostajineen,
## kahvikojun jono ja osa käytävän kulkijoista ovat torilla vain torikaupan aikaan (set_torikauppa).
var tori_kauppa: Array = []
const TORI_ILTA_VAKI := 3  # käytävän kulkijoista jäävät myös torikaupan ulkopuolella
var _torikauppa_heti := true  # tultiin torille muualta (enter_at): vaihto kerralla, ei yksi kerrallaan


func _build_tori() -> void:
	var poly := PackedVector2Array()
	for sq: Dictionary in data.squares:
		if int(sq.get("market", 0)) == 1:
			poly = _pts(sq.pts)
	if poly.size() < 4:
		return
	if poly[0].distance_to(poly[-1]) < 0.1:
		poly.remove_at(poly.size() - 1)
	var obb := _obb(poly)
	var c: Vector2 = obb.center
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var sz: Vector2 = obb.size
	# Rannan puoli (+Z paikallisesti): kohti lähintä vettä.
	var to_water := Vector2.ZERO
	for k in 16:
		var d := Vector2(cos(TAU * k / 16.0), sin(TAU * k / 16.0))
		for r in range(10, 140, 6):
			if is_water(c.x + d.x * r, c.y + d.y * r):
				if to_water == Vector2.ZERO or r < to_water.length():
					to_water = d * r
				break
	if to_water != Vector2.ZERO and ay.dot(to_water) < 0.0:
		ay = -ay
		ax = -ax
	var root := Node3D.new()
	root.name = "Kauppatori"
	root.transform = Transform3D(Basis(Vector3(ax.x, 0, ax.y), Vector3.UP, Vector3(ay.x, 0, ay.y)), Vector3(c.x, 0, c.y))
	add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1651
	var ground := func(lx: float, lz: float) -> float:
		var g: Vector3 = root.transform * Vector3(lx, 0, lz)
		return h(g.x, g.z)
	var at := func(lx: float, lz: float) -> Vector3: return Vector3(lx, ground.call(lx, lz), lz)
	var hx := sz.x / 2.0
	var hz := sz.y / 2.0
	# Pinta: asfalttikeskusta (nupukiveys jää 4 m reunaksi) ja pysäköintiviivat.
	var inner := PackedVector2Array()
	for q: Vector2 in [Vector2(-hx + 4, -hz + 4), Vector2(hx - 4, -hz + 4), Vector2(hx - 4, hz - 4), Vector2(-hx + 4, hz - 4)]:
		var g: Vector3 = root.transform * Vector3(q.x, 0, q.y)
		inner.append(Vector2(g.x, g.z))
	_poly_surface(_strip("asphalt"), inner, TORI_ASFALTTI)
	for side: float in [-1.0, 1.0]:
		var lz := side * (hz - 9.5)
		var x := -hx + 6.0
		while x < hx - 6.0:
			var a: Vector3 = root.transform * Vector3(x, 0, lz)
			var b: Vector3 = root.transform * Vector3(x, 0, lz + side * 4.8)
			_ribbon(_strip("dash"), PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z)]), 0.06, 0.11)
			x += 2.6
	_add_strips(_commit_strips_only())
	# Mastovalaisimet: korkea sinertävänharmaa pylväs ja litteä kupu.
	for q: Vector2 in [Vector2(-hx * 0.5, -hz + 2.5), Vector2(hx * 0.5, -hz + 2.5), Vector2(-hx * 0.5, hz - 2.5), Vector2(hx * 0.5, hz - 2.5)]:
		var p: Vector3 = at.call(q.x, q.y)
		B.mesh(root, B.cyl(0.1, 0.16, 12.0, 10), p + Vector3(0, 6.0, 0), Color(0.55, 0.6, 0.66))
		B.mesh(root, B.cyl(0.7, 0.55, 0.22, 16), p + Vector3(0, 12.1, 0), Color(0.5, 0.55, 0.6))
		var lens := B.mesh(root, B.cyl(0.5, 0.5, 0.03, 16), p + Vector3(0, 11.98, 0), Color(1.0, 0.95, 0.8))
		lens.material_override = B.unshaded(Color(1.0, 0.95, 0.82))
	# Myyntipaikat: kaksi riviä torin pitkän akselin suuntaan, käytävä välissä.
	var used := 0
	# Kesälauantaina 14–16 myyntipaikkaa (torikuvaus 2011): kolme riviä, käytävät välissä.
	var rows := [-hz * 0.5, -hz * 0.05, hz * 0.4]
	var plan := [["teltta_kukat", 8.0], ["poyta", 3.2], ["poyta", 3.2], ["auto", 6.5], ["poyta", 3.2], ["teltta_vaatteet", 7.0],
		["poyta", 3.2], ["auto", 6.5], ["poyta", 3.2], ["poyta", 3.2], ["teltta_kukat", 8.0], ["poyta", 3.2], ["auto", 6.5],
		["poyta", 3.2], ["poyta", 3.2], ["teltta_vaatteet", 7.0], ["oma", 3.2], ["auto", 6.5], ["poyta", 3.2], ["poyta", 3.2]]
	var goods := ["mansikka", "peruna", "kala", "mustikka", "vihannes", "herne", "leipa", "mansikka", "kasityo", "puolukka"]
	var gi := 0
	var pi := 0
	for rz: float in rows:
		var x := -hx + 6.0
		while pi < plan.size():
			var item: Array = plan[pi]
			var w: float = item[1]
			if x + w > hx - 6.0:
				break
			var cx := x + w / 2.0
			var node := Node3D.new()
			node.position = at.call(cx, rz)
			node.rotation.y = 0.0 if rz < 0.0 else PI  # myyntipuoli käytävälle
			root.add_child(node)
			if item[0] != "oma":
				tori_kauppa.append([node, node, w / 2.0 + 1.0])
			if item[0] == "oma":
				_build_marjapoyta(root, cx, rz, ay)
			match item[0]:
				"teltta_kukat":
					_tori_tent(node, w, true, rng)
				"teltta_vaatteet":
					_tori_tent(node, w, false, rng)
				"auto":
					var vn := Node3D.new()
					vn.position = Vector3(0, 0, -2.6)
					vn.rotation.y = PI / 2.0
					node.add_child(vn)
					Vehicles.van(vn, [Color(0.92, 0.92, 0.9), Color(0.75, 0.15, 0.12), Color(0.2, 0.35, 0.6)][used % 3], "KAJ-%d" % (101 + used * 77))
					var tb := Node3D.new()
					node.add_child(tb)
					_market_stall(tb, ["kala", "peruna", "mansikka"][used % 3], rng)
					used += 1
				_:
					_market_stall(node, goods[gi % goods.size()], rng)
					gi += 1
			if item[0] != "teltta_vaatteet":
				await _henki("tori")
				var seller := Looks.make(node, _tori_look(rng, false))
				seller.position = Vector3(rng.randf_range(-0.6, 0.6), 0, -1.1)
				seller.rotation.y = PI  # hahmot katsovat oletuksena -Z:aan: kauppias asiakkaisiin päin
				seller.play("Idle_Talking" if rng.randf() < 0.5 else "Idle", 0.0)
				seller.anim.advance(rng.randf_range(0.0, 2.0))
			if rng.randf() < 0.6:
				await _henki("tori")
				var buyer := Looks.make(node, _tori_look(rng, true))
				buyer.position = Vector3(rng.randf_range(-1.0, 1.0), 0, 1.6)
				buyer.play("Interact" if rng.randf() < 0.3 else "Idle_Talking", 0.0)
				buyer.anim.advance(rng.randf_range(0.0, 2.0))
			if item[0] == "oma":
				# Oma toripaikka (pelaajan marjapöytä) on rakennettu kaupungin lapseksi; tämä tavallinen pöytä myyjineen
				# rakennetaan silti, ettei satunnaislukujen järjestys ja torin muu asu (autot, asiakkaat) muutu, ja poistetaan
				# puusta heti (ei torin väkeen, _crowd).
				root.remove_child(node)
				node.queue_free()
			x += w + 1.4
			pi += 1
	# Asiakkaiden autoja pysäköintiruuduissa torin laidoilla (90-luvun autot).
	var car_cols := [Color(0.6, 0.1, 0.1), Color(0.85, 0.85, 0.82), Color(0.15, 0.25, 0.45), Color(0.25, 0.35, 0.2), Color(0.55, 0.5, 0.42),
		Color(0.1, 0.1, 0.12), Color(0.7, 0.6, 0.2)]
	for side: float in [-1.0, 1.0]:
		var x2 := -hx + 7.3
		while x2 < hx - 7.0:
			if rng.randf() < 0.45:
				var cp: Vector3 = at.call(x2, side * (hz - 7.1))
				var cg: Vector3 = root.transform * cp
				var ccol: Color = car_cols[rng.randi() % car_cols.size()]
				if side < 0.0 or absf(x2) > 7.5:  # keittokojun edusta (rannan puoli) jää jonolle vapaaksi
					# Suunta torin akselista (juuren kehys voi olla peilattu); parked_car ottaa asteita.
					await _henki("tori")
					B.parked_car(self, cg, rad_to_deg(atan2(ay.x, ay.y)) + (180.0 if side > 0.0 else 0.0), ccol)
			x2 += 2.6
	# Kahvikoju ja grillikioski katujen puoleisissa kulmissa.
	for e: Array in [[-hx + 3.5, "kahvi"], [hx - 3.5, "grilli"]]:
		var kx: float = e[0]
		var kz := -hz + 6.0
		var kn := Node3D.new()
		kn.position = at.call(kx, kz)
		kn.rotation.y = -PI / 2.0 if kx < 0.0 else PI / 2.0  # luukku torille päin
		root.add_child(kn)
		await _tori_kiosk(kn, e[1])
		var jono := kn
		if e[1] == "kahvi":  # kahvikoju palvelee torikaupan aikaan, grilli myös illalla
			jono = Node3D.new()
			kn.add_child(jono)
			tori_kauppa.append([jono, kn, 3.0])
		for q in 3:
			await _henki("tori")
			var cu := Looks.make(jono, _tori_look(rng, true))
			cu.position = Vector3(-0.8 + q * 0.8, 0, 2.2 + q * 0.6)
			cu.play("Idle", 0.0)
			cu.anim.advance(rng.randf_range(0.0, 2.0))
	# Muikkukeittokoju rannan puoleisella reunalla keskimmäisten penkkien välissä (#111 idea 13, keitto_game.gd): keksitty
	# koju, myyntipuoli (kojun +Z) torin keskelle. E-paikka tiskin edessä.
	# Koju on kaupungin lapsi, ei torin juuren: torin kehys (ax, ay) voi olla peilattu, jolloin kylttien teksti kääntyy
	# peilikuvaksi ja pelin kamera (look_at) ylösalaisin.
	var keitto := Node3D.new()
	keitto.name = "Keittokoju"
	var kpos: Vector3 = root.transform * Vector3(0.0, 0, hz - 3.4)
	keitto.position = Vector3(kpos.x, h(kpos.x, kpos.z), kpos.z)
	keitto.rotation.y = atan2(-ay.x, -ay.y)  # kojun +Z torin keskelle
	add_child(keitto)
	await _henki("tori")
	KeittoGame.build_stall(keitto)
	keittokoju = keitto
	var ksp: Vector3 = root.transform * Vector3(0.0, 0, hz - 3.4 - 2.2)
	spots["keitto"] = [Vector3(ksp.x, h(ksp.x, ksp.z), ksp.z), "[E] Muikkukeittokoju: auta Aunea lounasruuhkassa (10–15)", 2.0]
	# Penkit ja roska-astiat rannan puoleiselle reunalle, juttelijat seisaaltaan.
	for k in 4:
		var bx := -hx * 0.6 + k * hx * 0.4
		var bn := Node3D.new()
		bn.position = at.call(bx, hz - 1.6)
		bn.rotation.y = PI  # penkin etupuoli (+Z) torin keskelle
		root.add_child(bn)
		_bench(bn, Vector3.ZERO, 0.0)
		B.mesh(bn, B.cyl(0.25, 0.22, 0.8, 10), Vector3(-1.4, 0.4, 0), Color(0.2, 0.32, 0.22))  # roska-astia
		B.mesh(bn, B.cyl(0.27, 0.27, 0.05, 10), Vector3(-1.4, 0.82, 0), Color(0.15, 0.15, 0.15))
		if k % 2 == 0:
			for q in 2:
				await _henki("tori")
				var tk := Looks.make(bn, _tori_look(rng, true))
				tk.position = Vector3(-0.5 + q * 1.0, 0, 1.3)
				tk.rotation.y = -PI / 2.0 if q == 0 else PI / 2.0
				tk.play("Idle_Talking", 0.0)
				tk.anim.advance(rng.randf_range(0.0, 2.0))
	# Rannan puolella iso lehtipuurivi ja kaksi isoa kuusta.
	var trees: Array = []
	for k in 9:
		var tx := -hx + k * sz.x / 8.0
		var tz := hz + 6.0 + rng.randf_range(-1.5, 1.5)
		var g: Vector3 = root.transform * Vector3(tx, 0, tz)
		# Puurivi osui torin laidan kevyen liikenteen väylälle (sotilassoittokunnan marssireitti): rungot väylän viereen.
		var gp := _off_parade_path(Vector2(g.x, g.z), 3.8, false)
		if not is_water(gp.x, gp.y):
			trees.append({"pos": Vector3(gp.x, h(gp.x, gp.y), gp.y), "h": rng.randf_range(14.0, 19.0), "sp": Forest.BIRCH if k % 3 else Forest.ASPEN})
	for tx: float in [-hx * 0.25, hx * 0.25]:
		var g2: Vector3 = root.transform * Vector3(tx, 0, hz + 3.0)
		# Ison kuusen alaoksat ulottuvat yli viiden metrin päähän: puiston puolelle, ettei väylä jää oksiston sisään.
		var gp2 := _off_parade_path(Vector2(g2.x, g2.z), 8.0, true)
		if not is_water(gp2.x, gp2.y):
			trees.append({"pos": Vector3(gp2.x, h(gp2.x, gp2.y), gp2.y), "h": 22.0, "sp": Forest.SPRUCE})
	var f := Forest.new()
	f.name = "TorinPuut"
	add_child(f)
	f.load_list(trees, 1976)
	# Kulkijoita käytävällä.
	for k in 10:
		var lz: float = -hz * 0.15 + rng.randf_range(-1.2, 1.2) if k % 2 == 0 else hz * 0.45 + rng.randf_range(-1.0, 1.0)
		var vaki := root
		if k >= TORI_ILTA_VAKI:
			vaki = Node3D.new()
			root.add_child(vaki)
		await _henki("tori")
		var ch := Looks.make(vaki, _tori_look(rng, true))
		if vaki != root:
			tori_kauppa.append([vaki, ch, 1.0])
		ch.play("Walk", 0.0)
		tori_people.append([ch, -hx + 5.0, hx - 5.0, rng.randf_range(0.0, sz.x - 10.0), 1.0 if k % 3 else -1.0, lz, root, ground])
	# Torin kehys (ax, ay) on peilattu, kun ranta on akselien "väärällä" puolella: tekstit (GRILLI, KAHVI, hintalaput,
	# kilvet) näkyivät peilikuvina. Käännetään tekstisolmut takaisin (`scene keitto`, kuva _grilli).
	if root.transform.basis.determinant() < 0.0:
		for l: Node in root.find_children("*", "Label3D", true, false):
			(l as Label3D).scale.x *= -1.0
	if B.diag():
		print("KAJAANI tori %.0f x %.0f m, pöytiä %d, autoja %d, peilattu %s" % [sz.x, sz.y, gi, used, root.transform.basis.determinant() < 0.0])
	_build_soittokunta_spot()
	_build_lehdenjako_spot()
	_build_karolineburg_spot()
	_build_penkkarit_spot()


## Pelaajan oma toripaikka (Marjat ja sienet, osa C; torimyynti_game.gd, main.gd _start_torimyynti): tyhjä harmaa
## pukkipöytä ja pahvikyltti TORIPAIKKA 17 · VAPAA rannan puoleisen rivin vapaassa ruudussa. Pöytä on kaupungin lapsi kuten
## keittokoju (torin kehys voi olla peilattu): +Z = asiakkaiden puoli torin keskelle. E-paikka pöydän edessä käytävällä.
func _build_marjapoyta(root: Node3D, cx: float, rz: float, ay: Vector2) -> void:
	var g: Vector3 = root.transform * Vector3(cx, 0, rz)
	var n := Node3D.new()
	n.name = "Marjapoyta"
	n.position = Vector3(g.x, h(g.x, g.z) + TORI_ASFALTTI, g.z)  # jalat ja pukit asfaltin päälle, ei sen sisään
	n.rotation.y = atan2(-ay.x, -ay.y) if rz > 0.0 else atan2(ay.x, ay.y)  # +Z torin keskelle
	add_child(n)
	# Pöytä ja kyltti omassa lapsessa: aukioloajan ulkopuolella (set_marjapoyta) ne viedään pois, ja ruudusta jää torin
	# asfaltti. Peli (torimyynti_game.gd) lisätään marjapoytaan, ei tähän lapseen, joten se ei piiloudu pöydän mukana.
	var poyta := Node3D.new()
	poyta.name = "Poyta"
	n.add_child(poyta)
	TorimyyntiGame.build_stall(poyta)
	n.set_meta("vapaa", poyta.get_meta("vapaa"))
	marjapoyta = n
	var sp: Vector3 = n.transform * Vector3(0, 0, 1.5)
	spots["torimyynti"] = [Vector3(sp.x, h(sp.x, sp.z) + TORI_ASFALTTI, sp.z), MARJAPOYTA_AUKI, 2.0]


## Pöytä ja pahvikyltti vain torikaupan aikaan (main.gd AUKIOLO "torimyynti", V-321); muulloin E-paikan vihje kertoo ajan.
const MARJAPOYTA_AUKI := "[E] Oma marjapöytä: myy marjat ja sienet torilla (8–14, torimaksu 15 mk)"
const MARJAPOYTA_KIINNI := "Toripaikka 17: torikauppa klo 8–14 (torimaksu 15 mk)"


func set_marjapoyta(auki: bool) -> void:
	var poyta: Node3D = marjapoyta.get_node_or_null("Poyta") if marjapoyta != null else null
	if poyta == null or poyta.visible == auki:
		return
	poyta.visible = auki
	poyta.process_mode = Node.PROCESS_MODE_INHERIT if auki else Node.PROCESS_MODE_DISABLED
	if spots.has("torimyynti"):
		spots["torimyynti"][1] = MARJAPOYTA_AUKI if auki else MARJAPOYTA_KIINNI


## Muu torikauppa samaan aikaan kuin oma pöytä (V-521, main.gd is_open "torimyynti"). Myyjät tulevat ja lähtevät yksi
## kerrallaan, kun pelaaja ei katso: osa vaihtuu vasta, kun se ei ole kuvassa tai on kaukana. Torille muualta tultaessa
## (_torikauppa_heti) kaikki vaihtuu kerralla. Kahvikoju, grilli, keittokoju, penkit ja parkkiautot ovat paikallaan aina.
const TORIKAUPPA_KAUKANA := 90.0


func set_torikauppa(auki: bool) -> void:
	var heti := _torikauppa_heti
	_torikauppa_heti = false
	var cam: Camera3D = null
	for osa: Array in tori_kauppa:
		var n: Node3D = osa[0]
		if n.visible == auki:
			continue
		if not heti:
			if cam == null:
				cam = get_viewport().get_camera_3d()
			if cam != null and _tori_osa_kuvassa(cam, osa[1], osa[2]):
				continue
		n.visible = auki
		n.process_mode = Node.PROCESS_MODE_INHERIT if auki else Node.PROCESS_MODE_DISABLED


## Näkyykö torin osa kamerassa: keskikohta tai jokin sen reunoista (puolileveys r, kolme korkeutta) kuvakulmassa.
func _tori_osa_kuvassa(cam: Camera3D, n: Node3D, r: float) -> bool:
	var c := n.global_position
	if c.distance_to(cam.global_position) > TORIKAUPPA_KAUKANA:
		return false
	for d: Vector3 in [Vector3.ZERO, Vector3(r, 0, 0), Vector3(-r, 0, 0), Vector3(0, 0, r), Vector3(0, 0, -r)]:
		for y: float in [0.1, 1.2, 2.8]:
			if cam.is_position_in_frustum(c + d + Vector3(0, y, 0)):
				return true
	return false


## Kainuun Sanomien jakelu (#111 idea 10, lehdenjako_game.gd): A-teline talon (Kauppakatu 34) seinustalla ja
## E-paikka oven edessä. Ovi on talon oma (LehdenjakoGame.site -> _door_for), kuten pelin luukut ja raput.
var karolineburg_yaw := 0.0
var penkkarit_yaw := 0.0
var lehdenjako_yaw := 0.0


func _build_lehdenjako_spot() -> void:
	var st := LehdenjakoGame.site(self, LehdenjakoGame.KS_ADDR)
	if st.is_empty():
		return
	var wall: Vector2 = st.wall
	var out: Vector2 = st.out
	var sp := wall + out * 0.9 + (st.tan as Vector2) * 1.7  # A-teline oven pielessä: tolppakyltti olisi näyteikkunan edessä
	_a_board(sp, atan2(out.x, out.y), "KAINUUN\nSANOMAT\nJAKAJIA\nOTETAAN\nKLO 21–")
	_lehti_kyltti = sp
	var ssp := wall + out * 2.4
	spots["lehdenjako"] = [Vector3(ssp.x, h(ssp.x, ssp.y), ssp.y), "[E] Kainuun Sanomat: yöksi lehdenjakoon (klo 21 jälkeen)", 3.0]
	lehdenjako_yaw = atan2(out.x, out.y)  # kävelijä kasvot oveen päin (kamera kadun puolella)


## Siirtää pisteen vähintään min_d metrin päähän sotilassoittokunnan marssireitin väylästä torin laidalla
## (soittokunta_game.gd ROUTE, PUISTO_I:stä loppuun). Piste pysyy omalla puolellaan; park = aina torilta poispäin.
func _off_parade_path(p: Vector2, min_d: float, park: bool) -> Vector2:
	var best := Vector2.INF
	var bn := Vector2.ZERO
	for i in range(SoittokuntaGame.PUISTO_I, SoittokuntaGame.ROUTE.size() - 1):
		var a: Vector2 = SoittokuntaGame.ROUTE[i]
		var b: Vector2 = SoittokuntaGame.ROUTE[i + 1]
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) < best.distance_to(p):
			best = c
			bn = (b - a).normalized().orthogonal()
	if best.distance_to(p) >= min_d:
		return p
	var n := (p - best).normalized() if best.distance_to(p) > 0.05 else bn
	if park and n.dot(TORI - best) > 0.0:
		n = -n
	return best + n * min_d


## Sotilassoittokunnan lähtöpaikka Kauppakadulla (#111 idea 14, soittokunta_game.gd ROUTE): kyltti tolpassa jalkakäytävän
## reunassa ja E-paikka sen edessä kadun puolella. Puoli valitaan niin, ettei tolppa jää talon sisään.
func _build_soittokunta_spot() -> void:
	var a: Vector2 = SoittokuntaGame.ROUTE[0]
	var d: Vector2 = (SoittokuntaGame.ROUTE[1] - a).normalized()
	var right := Vector2(-d.y, d.x)
	var sp := Vector2.INF
	var side := 1.0
	for sd: float in [1.0, -1.0]:
		var q: Vector2 = a + d * 3.0 + right * sd * 5.0
		if _no_building(q, 1.0):
			sp = q
			side = sd
			break
	if sp == Vector2.INF:
		return
	var gy := h(sp.x, sp.y)
	B.sign_pole(self, Vector3(sp.x, gy, sp.y), 2.0)
	var plate := B.sign_plate(self, "KAINUUN SOTILASSOITTOKUNTA\nMARSSI TORILLE LA KLO 12", Color(0.2, 0.3, 0.2), Color(0.96, 0.94, 0.86), 0.3, 44,
		Color(0.96, 0.94, 0.86), "sapluuna", {"yksi": true})
	Kyltit.skaalaa(plate, 0.66 / float(plate.get_meta("height")))
	plate.position = Vector3(sp.x, gy + 2.05, sp.y)
	var to_street := -right * side
	plate.rotation.y = atan2(to_street.x, to_street.y)  # teksti kadulle
	Kyltit.tolppaan(plate)
	var ssp := sp + to_street * 1.4
	spots["soittokunta"] = [Vector3(ssp.x, h(ssp.x, ssp.y), ssp.y), "[E] Sotilassoittokunta: rumpaliksi marssille torille (la klo 11–14)", 3.0]


## Nauhat meshiksi ilman välimuistiin tallennusta (torin pinta lisätään katujen jälkeen).
func _commit_strips_only() -> Dictionary:
	var meshes := {}
	for kind: String in _strips:
		meshes[kind] = (_strips[kind] as SurfaceTool).commit()
	_strips.clear()
	return meshes


## Harjakattoinen torikatos (+Z asiakkaan puoli): vihreävalkoraitainen kangas putkirungolla. kukat: alla
## metallitelineet ja kukkaruukut (taimikauppa); muuten valkoinen vaateteltta vaaterekkeineen.
func _tori_tent(n: Node3D, w: float, kukat: bool, rng: RandomNumberGenerator) -> void:
	var d := 4.0
	var eave := 2.2
	var ridge := 3.1
	var pipe := Color(0.75, 0.76, 0.78)
	for x: float in [-w / 2.0, 0.0, w / 2.0]:
		for z: float in [-d / 2.0, d / 2.0]:
			B.mesh(n, B.cyl(0.03, 0.03, eave, 6), Vector3(x, eave / 2.0, z), pipe)
	var cols: Array = [Color(0.12, 0.45, 0.3), Color(0.97, 0.97, 0.95)] if kukat else [Color(0.96, 0.96, 0.95), Color(0.85, 0.86, 0.88)]
	var stripes := int(w / 0.5)
	var slope := atan2(ridge - eave, d / 2.0)
	for sd: float in [-1.0, 1.0]:
		B.kamerakatto(n, Vector3(w, 0.05, d / 2.0 / cos(slope) + 0.1), Vector3(0, (eave + ridge) / 2.0, sd * d / 4.0), Vector3(sd * slope, 0, 0))
	for k in stripes:
		var x := -w / 2.0 + (k + 0.5) * w / stripes
		var col: Color = cols[k % 2]
		for sd: float in [-1.0, 1.0]:
			var m := B.mesh(n, B.boxm(Vector3(w / stripes, 0.03, d / 2.0 / cos(slope) + 0.1)), Vector3(x, (eave + ridge) / 2.0, sd * d / 4.0), col)
			m.rotation.x = sd * slope
			B.mesh(n, B.boxm(Vector3(w / stripes, 0.3, 0.02)), Vector3(x, eave - 0.1, sd * (d / 2.0 + 0.02)), col)  # helma
	for ex: float in [-w / 2.0, w / 2.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(ex, eave, -d / 2.0), Vector3(ex, eave, d / 2.0), Vector3(ex, ridge, 0)]:
			st.add_vertex(v)
		st.generate_normals()
		var gm_i := MeshInstance3D.new()
		gm_i.mesh = st.commit()
		var gm := B.mat(cols[0])
		gm.cull_mode = BaseMaterial3D.CULL_DISABLED
		gm_i.material_override = gm
		n.add_child(gm_i)
	if kukat:
		# Porrastetut metallitelineet ja ruukut: pelargonit, orvokit, petuniat, taimet.
		for row in 3:
			var y := 0.4 + row * 0.3
			var z := 0.6 - row * 0.5
			B.mesh(n, B.boxm(Vector3(w - 1.0, 0.04, 0.45)), Vector3(0, y, z), Color(0.5, 0.52, 0.55))
			var k := 0
			var x := -w / 2.0 + 0.8
			while x < w / 2.0 - 0.6:
				B.mesh(n, B.cyl(0.09, 0.07, 0.14, 8), Vector3(x, y + 0.09, z), Color(0.6, 0.3, 0.18))
				var fc: Color = [Color(0.92, 0.12, 0.2), Color(0.95, 0.85, 0.2), Color(0.85, 0.4, 0.75), Color(0.95, 0.95, 0.95), Color(0.3, 0.55, 0.25)][(k + row) % 5]
				B.mesh(n, B.sphere(0.12, 6), Vector3(x, y + 0.24, z), Color(0.2, 0.45, 0.2))
				var bl := B.mesh(n, B.sphere(0.08, 6), Vector3(x + 0.03, y + 0.3, z), fc)
				bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				x += 0.32
				k += 1
		for sx: float in [-w / 2.0 + 0.5, w / 2.0 - 0.5]:
			B.mesh(n, B.boxm(Vector3(0.05, 0.8, 1.6)), Vector3(sx, 0.4, 0.1), Color(0.5, 0.52, 0.55))
	else:
		# Vaaterekit: verryttelyasuja, collegepaitoja ja farkkutakkeja henkareissa.
		for z: float in [-0.8, 0.6]:
			B.mesh(n, B.boxm(Vector3(w - 1.4, 0.04, 0.04)), Vector3(0, 1.75, z), pipe)
			var x := -w / 2.0 + 1.0
			var k := 0
			while x < w / 2.0 - 1.0:
				var col: Color = [Color(0.15, 0.3, 0.7), Color(0.85, 0.2, 0.4), Color(0.2, 0.6, 0.5), Color(0.1, 0.1, 0.12), Color(0.3, 0.45, 0.7), Color(0.9, 0.8, 0.2)][(k * 7 + int(z * 10)) % 6]
				B.mesh(n, B.boxm(Vector3(0.05, 0.75, 0.45)), Vector3(x, 1.32, z), col)
				x += 0.14
				k += 1
		_market_stall(n, "kasityo", rng)
	var body := StaticBody3D.new()
	for x: float in [-w / 2.0, 0.0, w / 2.0]:
		for z: float in [-d / 2.0, d / 2.0]:
			body.add_child(B.box_shape(Vector3(0.1, eave, 0.1), Vector3(x, eave / 2.0, z)))
	n.add_child(body)


## Torin pukkipöytä (+Z asiakkaan puoli): harmaaksi maalattu puinen pöytälevy kahdella pukilla ja tavarat
## laatikoissa; marjapöydissä käsin maalattu kyltti pöydän edessä (vrt. "SUKEVAN MANSIKKAA SUORAAN TILALTA").
func _market_stall(st: Node3D, goods: String, rng: RandomNumberGenerator) -> void:
	var grey := Color(0.66, 0.68, 0.66)
	for k in 4:
		B.mesh(st, B.boxm(Vector3(2.6, 0.04, 0.24)), Vector3(0, 0.8, -0.36 + k * 0.24), grey.darkened(0.04 * (k % 2)))  # laudat
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := B.mesh(st, B.boxm(Vector3(0.06, 0.85, 0.06)), Vector3(sx * 0.95, 0.4, sz * 0.32), grey.darkened(0.15))
			leg.rotation.z = sx * 0.12
		B.mesh(st, B.boxm(Vector3(0.08, 0.06, 0.9)), Vector3(sx * 0.95, 0.75, 0), grey.darkened(0.1))
	var body := StaticBody3D.new()
	body.add_child(B.box_shape(Vector3(2.6, 0.85, 1.0), Vector3(0, 0.42, 0)))
	st.add_child(body)
	for k in 6:
		var gx := -1.0 + (k % 3) * 1.0
		var gz := -0.22 + (k / 3) * 0.44
		var p := Vector3(gx, 0.82, gz)
		match goods:
			"mansikka", "mustikka", "puolukka", "herne":
				var col: Color = {"mansikka": Color(0.85, 0.08, 0.1), "mustikka": Color(0.15, 0.16, 0.35),
					"puolukka": Color(0.75, 0.05, 0.08), "herne": Color(0.35, 0.6, 0.2)}[goods]
				B.mesh(st, B.boxm(Vector3(0.6, 0.12, 0.38)), p + Vector3(0, 0.06, 0), Color(0.9, 0.85, 0.7))  # pahvirasia
				B.mesh(st, B.boxm(Vector3(0.58, 0.06, 0.36)), p + Vector3(0, 0.12, 0), col.darkened(0.25))  # marjapinta
				for b in 10:
					var bp := p + Vector3(rng.randf_range(-0.24, 0.24), 0.16, rng.randf_range(-0.14, 0.14))
					var be := B.mesh(st, B.sphere(0.05 if goods == "mansikka" else 0.03, 6), bp, col)
					be.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			"peruna":
				B.mesh(st, B.cyl(0.24, 0.2, 0.32, 10), p + Vector3(0, 0.16, 0), Color(0.55, 0.42, 0.25))  # kori
				B.mesh(st, B.sphere(0.24, 10), p + Vector3(0, 0.3, 0), Color(0.78, 0.66, 0.42)).scale = Vector3(1, 0.4, 1)
				if k == 0:
					B.mesh(st, B.cyl(0.22, 0.25, 0.65, 10), Vector3(1.6, 0.33, 0.2), Color(0.68, 0.6, 0.44))  # perunasäkki maassa
			"kala":
				if k == 0:
					B.mesh(st, B.boxm(Vector3(2.4, 0.08, 0.9)), Vector3(0, 0.86, 0), Color(0.88, 0.92, 0.95))  # jäämurska
				for f in 3:
					var fish := B.mesh(st, B.sphere(0.06, 8), p + Vector3(-0.15 + f * 0.15, 0.12, 0), Color(0.6, 0.62, 0.6))
					fish.scale = Vector3(1.0, 0.6, 3.2)
					fish.rotation.y = rng.randf_range(-0.3, 0.3)
			"vihannes":
				var vc: Color = [Color(0.9, 0.45, 0.1), Color(0.4, 0.65, 0.25), Color(0.85, 0.15, 0.12)][k % 3]
				B.mesh(st, B.boxm(Vector3(0.6, 0.15, 0.38)), p + Vector3(0, 0.075, 0), Color(0.6, 0.45, 0.3))
				for b in 6:
					B.mesh(st, B.sphere(0.07, 6), p + Vector3(rng.randf_range(-0.22, 0.22), 0.19, rng.randf_range(-0.12, 0.12)), vc)
			"leipa":
				for b in 3:
					var lo := B.mesh(st, B.sphere(0.1, 8), p + Vector3(-0.2 + b * 0.2, 0.08, 0), Color(0.55, 0.35, 0.18))
					lo.scale = Vector3(1.4, 0.7, 1.0)
			_:
				# Käsityöt: villasukkia ja patalappuja pinossa.
				var kc: Color = [Color(0.85, 0.85, 0.8), Color(0.6, 0.12, 0.12), Color(0.2, 0.3, 0.55)][k % 3]
				B.mesh(st, B.boxm(Vector3(0.5, 0.12, 0.3)), p + Vector3(0, 0.06, 0), kc)
	var signs := {"mansikka": "SUKEVAN MANSIKKAA\nSUORAAN TILALTA", "mustikka": "MUSTIKKAA\n15 mk/l", "puolukka": "PUOLUKKAA",
		"peruna": "UUSIA PERUNOITA\n4 mk/kg", "kala": "TUORETTA MUIKKUA\nOulujärveltä", "herne": "HERNETTÄ"}
	if signs.has(goods):
		var txt: String = signs[goods]
		var pl := B.sign_plate(st, txt, Color(0.97, 0.96, 0.92), Color(0.85, 0.1, 0.12), 0.22, 38, Color(0.9, 0.9, 0.88), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
		pl.position = Vector3(0, 0.835 - float(pl.get_meta("height")) / 2.0, 0.56)  # yläreuna pöytälevyn etureunassa
		pl.rotation.x = -0.15
		if goods == "mansikka":
			# Pieni Suomen lippu kyltin kulmassa.
			var fx := -float(pl.get_meta("width")) / 2.0 + 0.16
			B.mesh(pl, B.boxm(Vector3(0.24, 0.16, 0.035)), Vector3(fx, 0.06, 0.0), Color(0.97, 0.97, 0.97))
			B.mesh(pl, B.boxm(Vector3(0.24, 0.035, 0.04)), Vector3(fx, 0.06, 0.0), Color(0.1, 0.25, 0.65))
			B.mesh(pl, B.boxm(Vector3(0.035, 0.16, 0.04)), Vector3(fx - 0.04, 0.06, 0.0), Color(0.1, 0.25, 0.65))


## Torin kioski: pieni harjakattoinen kahvikoju (2011 kuva) tai grilli (valkoinen koju punaisin reunoin, luukku).
func _tori_kiosk(kn: Node3D, kind: String, sign_text := "GRILLI\nmakkaraperunat · lihapiirakka · höyrynakit") -> void:
	if kind == "kahvi":
		_box_at(kn, Vector3(2.6, 2.3, 2.2), Vector3(0, 1.15, 0), Color(0.62, 0.18, 0.12))
		_roof_box(kn, Vector3(2.6, 2.3, 2.2), Vector3(0, 1.15, 0), Color(0.25, 0.25, 0.27), 0.7, Color(0.62, 0.18, 0.12))
		B.mesh(kn, B.boxm(Vector3(1.6, 0.9, 0.05)), Vector3(0, 1.45, 1.12), Color(0.12, 0.15, 0.18))
		B.mesh(kn, B.boxm(Vector3(1.8, 0.05, 0.45)), Vector3(0, 1.0, 1.3), Color(0.95, 0.95, 0.92))
		await _henki("kioski")
		var kp := B.sign_plate(kn, "KAHVI · PULLA · MUNKKI", Color(0.95, 0.95, 0.92), Color(0.55, 0.12, 0.08), 0.3, 40, Color(0.55, 0.12, 0.08), "cooper", {"laji": Kyltit.PUU})
		kp.position = Vector3(0, 2.0 + float(kp.get_meta("height")) / 2.0, 1.655)  # räystään (z 1,7, y 2,0) etureunan päällä: seinässä jäi katon taakse
		await _henki("kioski")
		var ks := Looks.make(kn, {"shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Long",
			"hair_color": Color(0.6, 0.45, 0.25), "model": "female", "height": 1.65})
		ks.position = Vector3(0, 0, 0.5)
		ks.rotation.y = PI
		ks.play("Idle_Talking", 0.0)
		return
	var body_col := Color(0.95, 0.95, 0.92)
	var trim := Color(0.8, 0.12, 0.1)
	_box_at(kn, Vector3(3.6, 2.5, 2.4), Vector3(0, 1.25, 0), body_col)
	B.mesh(kn, B.boxm(Vector3(3.7, 0.3, 2.5)), Vector3(0, 0.15, 0), trim)
	B.mesh(kn, B.boxm(Vector3(3.9, 0.15, 2.8)), Vector3(0, 2.6, 0.1), trim)
	B.mesh(kn, B.boxm(Vector3(2.4, 0.9, 0.05)), Vector3(0, 1.45, 1.22), Color(0.12, 0.15, 0.18))  # myyntiluukku
	B.mesh(kn, B.boxm(Vector3(2.6, 0.05, 0.5)), Vector3(0, 1.0, 1.42), Color(0.7, 0.7, 0.72))  # tiski
	B.kamerakatto_verkosta(B.mesh(kn, B.boxm(Vector3(2.6, 0.05, 0.7)), Vector3(0, 2.05, 1.55), trim, Vector3(-25, 0, 0)))  # luukun lippa
	await _henki("kioski")
	var pl := B.sign_plate(kn, sign_text, trim, Color(1, 1, 1), 0.35, 52, Color(1, 1, 1), "cooper", {"laji": Kyltit.EMALI, "otsikko": true})
	pl.position = Vector3(0, 2.675 + float(pl.get_meta("height")) / 2.0, 1.0)  # katon (yläpinta 2,675, etureuna z 1,5) päällä
	await _henki("kioski")
	var seller := Looks.make(kn, {"shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buzzed",
		"hair_color": Color(0.3, 0.22, 0.15), "height": 1.78, "belly": 0.6})
	seller.position = Vector3(0, 0, 0.6)
	seller.rotation.y = PI
	seller.play("Idle_Talking", 0.0)


## Torikansa: 90-luvun kesävaatteet (tuulipuvut, farkut, kukkamekot), satunnaisesti mies tai nainen.
func _tori_look(rng: RandomNumberGenerator, buyer: bool) -> Dictionary:
	var shirts := [Color(0.85, 0.2, 0.3), Color(0.2, 0.35, 0.7), Color(0.95, 0.95, 0.92), Color(0.3, 0.6, 0.55), Color(0.9, 0.7, 0.2),
		Color(0.55, 0.25, 0.6), Color(0.15, 0.15, 0.18), Color(0.82, 0.76, 0.6)]
	var pants := [Color(0.18, 0.25, 0.45), Color(0.25, 0.25, 0.28), Color(0.55, 0.5, 0.4), Color(0.12, 0.3, 0.5)]
	var look := {"shirt": shirts[rng.randi() % shirts.size()], "pants": pants[rng.randi() % pants.size()],
		"hair": ["Hair_Buzzed", "Hair_Long", "Hair_SimpleParted"][rng.randi() % 3],
		"hair_color": [Color(0.3, 0.2, 0.1), Color(0.75, 0.65, 0.4), Color(0.6, 0.6, 0.58), Color(0.15, 0.12, 0.1)][rng.randi() % 4],
		"height": rng.randf_range(1.58, 1.88), "belly": rng.randf_range(0.0, 0.8) if not buyer else rng.randf_range(0.0, 0.5)}
	if rng.randf() < 0.5:
		look["model"] = "female"
	if rng.randf() < 0.25:
		look["tracksuit"] = {"a": shirts[rng.randi() % shirts.size()], "b": Color(0.95, 0.95, 0.95)}
	return look


# --- Patsaat ja muistomerkit -------------------------------------------------------------------------------------
## Ennen vuotta 2000 pystytetyt teokset kuvien ja kuvausten mukaan (Visit Kajaani, Wikipedian luettelo Kajaanin
## julkisista taideteoksista, Commons; ks. docs/pelin-sisalto.md). Paikat OSM:n pisteistä tai Wikipedian
## koordinaateista. 2000-luvun teokset (Porapoika, Puunkaatoon, Sotilaspojat, Savolainen, Renfors, Fieandt,
## Aurinkokello, Kainuun Ukko) puuttuvat tarkoituksella.
const BRONZE := Color(0.32, 0.36, 0.26)  # patinoitunut pronssi
const BRONZE_DARK := Color(0.36, 0.25, 0.15)  # ruskea pronssi (Suuri aika)
const GRANITE := Color(0.58, 0.57, 0.55)
const RED_GRANITE := Color(0.55, 0.32, 0.28)
const BLACK_GRANITE := Color(0.1, 0.1, 0.11)


## Kaiverrettu teksti jalustaan: mahtuu leveyteen width (m), rivi enintään 0,14 m korkea.
func _engrave(parent: Node3D, text: String, pos: Vector3, width: float, col: Color) -> Label3D:
	# Kapiteelikirjaimet hakattuna kiveen: antiikva, sama valo kuin kivessä, ei ääriviivaa.
	return Kyltit.teksti(parent, text, pos, 24.0, col, Kyltit.fontti("antiikva"), width)


func _poi(name: String) -> Vector2:
	for poi: Dictionary in data.pois:
		if poi.name == name:
			return Vector2(poi.p[0], poi.p[1])
	return Vector2.INF


## Paikallinen kehys pisteessä p: +Z kohti lähintä katua tai polkua (katsojan puoli).
func _monument_root(p: Vector2, toward := Vector2.INF) -> StaticBody3D:
	_tree_clear_spots.append([p, 3.5])
	var face := (toward if toward != Vector2.INF else (nearest_street(p, false)[0] as Vector2)) - p
	if face.length() < 0.5:
		face = Vector2(0, 1)
	var body := StaticBody3D.new()
	body.position = Vector3(p.x, h(p.x, p.y), p.y)
	body.rotation.y = atan2(face.x, face.y)
	add_child(body)
	return body


func _bronze_mat(col := BRONZE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.55
	m.roughness = 0.45
	return m


func _bmesh(parent: Node3D, mesh: Mesh, pos: Vector3, col := BRONZE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := B.mesh(parent, mesh, pos, col, rot)
	mi.material_override = _bronze_mat(col)
	return mi


## Pronssihahmo (oikea 3D-hahmo pronssin värein, animaatio pysäytettynä) jalustan päälle; kasvot +Z.
func _bronze_figure(parent: Node3D, look: Dictionary, anim: String, pos: Vector3, yaw := 0.0, t := 0.4) -> Node3D:
	var l := {"shirt": BRONZE, "pants": BRONZE, "shoes": BRONZE, "hair_color": BRONZE, "skin": BRONZE, "shine": 0.6}
	l.merge(look, true)
	var fig := Looks.make(parent, l)
	fig.position = pos
	fig.rotation.y = PI + yaw  # hahmo katsoo oletuksena -Z:aan
	fig.play(anim, 0.0)
	fig.anim.advance(t)
	fig.anim.speed_scale = 0.0
	Looks.pronssiksi(fig, l.skin)
	return fig


## Patsaan käsi IK:lla (Character.set_ik) hahmon omassa kehyksessä: "lanne" (käsi lanteella, kyynärpää ulos),
## "kahva" (miekan kahva kupeella), "leuka" (käsi leualla) tai "rinta" (vihko rinnan edessä). Puoli ja etusuunta
## luista: hahmo katsoo omassa kehyksessään -Z:aan, ja puoli on olkaluun x:n etumerkki. Palauttaa käden kohteen.
func _statue_arm(fig: Node3D, lr: String, pose: String) -> Vector3:
	var sh: Vector3 = fig.bone_position("upperarm" + lr)
	var side := Vector3(signf(sh.x), 0, 0)
	var fwd := Vector3(0, 0, -1)
	var pv: Vector3 = fig.bone_position("pelvis")
	var head: Vector3 = fig.bone_position("Head")
	var tgt := Vector3.ZERO
	var pole := Vector3.ZERO
	match pose:
		"lanne":
			tgt = pv + side * 0.2 + Vector3(0, 0.1, 0) - fwd * 0.02
			pole = sh + side * 0.6 - fwd * 0.25 + Vector3(0, -0.2, 0)
		"kahva":
			tgt = pv + side * 0.24 + fwd * 0.08 + Vector3(0, 0.0, 0)
			pole = sh + side * 0.4 - fwd * 0.3 + Vector3(0, -0.3, 0)
		"leuka":
			tgt = head + fwd * 0.11 + Vector3(0, -0.12, 0) + side * 0.02
			pole = sh + Vector3(0, -0.45, 0) + fwd * 0.25 + side * 0.15
		_:
			tgt = Vector3(sh.x * 0.3, sh.y - 0.28, sh.z) + fwd * 0.32
			pole = sh + Vector3(0, -0.45, 0) + side * 0.25
	fig.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, tgt, pole)
	return tgt


func _plinth(parent: Node3D, size: Vector3, col: Color, text: String, text_col := Color(0.92, 0.9, 0.85), y0 := 0.0) -> void:
	B.mesh(parent, B.boxm(size), Vector3(0, y0 + size.y / 2.0, 0), col)
	parent.add_child(B.box_shape(size, Vector3(0, y0 + size.y / 2.0, 0)))
	if text != "":
		_engrave(parent, text, Vector3(0, y0 + size.y * 0.55, size.z / 2.0 + 0.01), size.x * 0.9, text_col)


func _paving_disc(parent: Node3D, r: float, col: Color, square := false) -> void:
	var m := B.mesh(parent, B.boxm(Vector3(r * 2.0, 0.08, r * 2.0)) if square else B.cyl(r, r, 0.08, 24), Vector3(0, 0.02, 0), col)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_statues() -> void:
	var made: Array[String] = []
	# Pietari Brahe (Yrjö Liipola 1954, torin rantaan 1976): leveälierinen hattu, pitkät kiharat, nuttu ja
	# olkavyö, vasen käsi miekan kahvalla; harmaa graniittijalusta kahtena lohkona ja yli-ihmiskokoinen hahmo (n. 1,5 ×
	# jalustan korkeus), tumman harmaa pronssi, edessä yksi pitkä matala kukkapenkki (Commons
	# The_statue_of_Per_Brahe_in_Kajaani.JPG).
	var p := _poi("Pietari Brahe")
	if p != Vector2.INF:
		var b := _monument_root(p, TORI)
		var bz := Color(0.24, 0.25, 0.23)  # tumman harmaa pronssi (kuvassa auringossa 0,4–0,5; kiilto vaalentaa)
		_paving_disc(b, 3.0, Color(0.5, 0.49, 0.47), true)
		B.mesh(b, B.boxm(Vector3(4.5, 0.25, 0.9)), Vector3(0, 0.12, 2.35), Color(0.62, 0.6, 0.57))  # betonireunus
		B.mesh(b, B.boxm(Vector3(4.3, 0.2, 0.7)), Vector3(0, 0.16, 2.35), Color(0.3, 0.22, 0.15))
		for k in 16:
			for q in 3:
				var fp := Vector3(-2.0 + k * 0.267, 0.32, 2.12 + q * 0.23)
				var fl := B.mesh(b, B.sphere(0.06, 6), fp, [Color(0.95, 0.55, 0.1), Color(0.95, 0.8, 0.15), Color(0.72, 0.75, 0.72)][(k + q) % 3])
				fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				B.mesh(b, B.sphere(0.09, 6), fp - Vector3(0, 0.05, 0), Color(0.2, 0.42, 0.18)).scale = Vector3(1, 0.5, 1)
		_plinth(b, Vector3(1.45, 0.7, 1.45), GRANITE.lightened(0.1), "")
		_plinth(b, Vector3(1.4, 0.95, 1.4), GRANITE.lightened(0.1), "PIETARI BRAHE", Color(0.2, 0.2, 0.2), 0.7)
		_bmesh(b, B.boxm(Vector3(1.0, 0.06, 0.8)), Vector3(0, 1.68, 0), bz)  # pronssilaatta hahmon alla
		await _henki("patsaat")
		var fig := _bronze_figure(b, {"hair": "Hair_Long", "beard": true, "height": 2.45, "bulk": 0.35, "belly": 0.3,
			"shirt": bz, "pants": bz, "shoes": bz, "hair_color": bz, "skin": bz}, "Idle", Vector3(0, 1.71, 0))
		var hp: Vector3 = fig.bone_position("Head")
		var hat := Node3D.new()
		hat.position = hp + Vector3(0, 0.2, 0)
		fig.add_child(hat)
		_bmesh(hat, B.cyl(0.38, 0.38, 0.03, 18), Vector3.ZERO, bz)
		_bmesh(hat, B.cyl(0.14, 0.15, 0.16, 14), Vector3(0, 0.09, 0), bz)
		# Polviin ulottuvat pöhöt housut ja lantiolle ulottuva nuttu (kuvassa): pullistumat reisiluun puoliväliin.
		for sd: String in ["_l", "_r"]:
			var th: Vector3 = fig.bone_position("thigh" + sd)
			var kn: Vector3 = fig.bone_position("calf" + sd)
			var pu := _bmesh(fig, B.sphere(0.13, 10), th.lerp(kn, 0.5), bz)
			pu.scale = Vector3(1.0, maxf(th.distance_to(kn) / 0.26, 1.0), 1.0)
		var pv: Vector3 = fig.bone_position("pelvis")
		_bmesh(fig, B.cyl(0.17, 0.21, 0.42, 14), pv + Vector3(0, 0.12, 0), bz)
		_bmesh(b, B.boxm(Vector3(0.06, 0.06, 1.13)), Vector3(-0.4, 1.71 + 1.19, -0.19), bz, Vector3(55, 0, 0))  # miekka
		# Asento kuvan mukaan: oikea käsi lanteella kyynärpää ulospäin, vasen miekan kahvalla vasemmalla kupeella.
		_statue_arm(fig, "_r", "lanne")
		_statue_arm(fig, "_l", "kahva")
		_bmesh(b, B.boxm(Vector3(0.78, 0.07, 0.1)), Vector3(0, 1.71 + 1.57, 0.06), bz, Vector3(0, 0, 40))  # olkavyö
		made.append("Brahe")
	# Eino Leino (Alpo ja Nina Sailo 1980, Rantapuisto): pitkätakkinen seisova hahmo lukee vihkoa; musta
	# kiillotettu graniittijalusta, punertava nupukiveys.
	p = _poi("Eino Leino")
	if p != Vector2.INF:
		var b := _monument_root(p)
		leino_root = b  # Runoviikon runoilta patsaan edessä (rikos/runoviikko.gd)
		_paving_disc(b, 2.4, Color(0.6, 0.42, 0.36))
		# Jalusta kaksiosainen (kuutio leveämmän laatan päällä), teksti kahdella rivillä vaalean harmaana, vihko
		# vasemmassa kädessä (Commons Eino_Leino_1878_-_1926_Statue_in_Kajaani.jpg).
		_plinth(b, Vector3(1.45, 0.3, 1.45), BLACK_GRANITE, "")
		_plinth(b, Vector3(1.0, 1.1, 1.0), BLACK_GRANITE, "EINO LEINO\n1878 – 1926", Color(0.78, 0.78, 0.75), 0.3)
		await _henki("patsaat")
		var fig := _bronze_figure(b, {"hair": "Hair_SimpleParted", "height": 1.85, "bulk": -0.1}, "Idle", Vector3(0, 1.4, 0), 0.0, 0.6)
		_bmesh(b, B.cyl(0.19, 0.3, 0.95, 12), Vector3(0, 1.4 + 0.3 + 0.48, 0))  # pitkä takki pohkeisiin, vartalo näkyy
		# Oikea käsi leualla (mietteliäs), vasemmassa kädessä avoin vihko rinnan korkeudella.
		_statue_arm(fig, "_r", "leuka")
		var hl: Vector3 = _statue_arm(fig, "_l", "rinta")
		var book := Node3D.new()
		book.position = hl
		fig.add_child(book)
		_bmesh(book, B.boxm(Vector3(0.2, 0.26, 0.025)), Vector3(0.0, 0.06, -0.06), BRONZE, Vector3(-55, 0, 0))
		made.append("Leino")
	# Elias Lönnrot (Mauno Oittinen 1942, Kajaanin ensimmäinen julkinen veistos): nuori mies istuu matalalla
	# jakkaralla, nojaa eteenpäin, kirja pystyssä polvea vasten; matala pronssilaattajalusta.
	p = _poi("Elias Lönnrot")
	if p != Vector2.INF:
		var b := _monument_root(p)
		_plinth(b, Vector3(1.8, 0.5, 1.8), GRANITE, "ELIAS LÖNNROT", Color(0.2, 0.2, 0.2))
		await _henki("patsaat")
		var fig := _bronze_figure(b, {"hair": "Hair_SimpleParted", "height": 1.78, "bulk": -0.3}, "Sitting_Idle", Vector3(0, 0.5, 0))
		# Istuma-asennon mitat (Sitting_Idle 0,4 s, pituus 1,78) vakioina hahmon kehyksessä: pelissä kaupunki rakennetaan ennen kuin
		# luut päivittyvät, ja luista luettuna istuin tuli seisovan lantion korkeudelle laatikoksi rinnan eteen.
		var istuin := Vector3(0, 0.425, 0.36)
		var polvi := Vector3(0.19, 0.6, -0.06)  # oikean polven päällys
		var y1 := 0.5 + istuin.y
		_bmesh(b, B.boxm(Vector3(0.5, 0.05, 0.4)), Vector3(0, y1 - 0.025, -istuin.z))
		for lx: float in [-1.0, 1.0]:
			for lz: float in [-1.0, 1.0]:
				var jalka := B.tube(b, Vector3(lx * 0.23, 0.5, -istuin.z + lz * 0.18), Vector3(lx * 0.19, y1 - 0.04, -istuin.z + lz * 0.14), 0.028, BRONZE)
				jalka.material_override = _bronze_mat(BRONZE)
			_bmesh(b, B.boxm(Vector3(0.03, 0.04, 0.3)), Vector3(lx * 0.21, 0.66, -istuin.z))
		b.add_child(B.box_shape(Vector3(0.8, 1.6, 0.8), Vector3(0, 1.3, 0)))
		# Kirja pystyssä oikean polven päällä käden edessä: kannet, selkä ja lehdet.
		var book := Node3D.new()
		book.position = polvi
		book.rotation.x = 0.16
		fig.add_child(book)
		for kz: float in [-0.017, 0.017]:
			_bmesh(book, B.boxm(Vector3(0.17, 0.25, 0.008)), Vector3(0, 0.125, kz))
		_bmesh(book, B.boxm(Vector3(0.155, 0.235, 0.028)), Vector3(0.004, 0.125, 0), BRONZE.lightened(0.18))
		_bmesh(book, B.boxm(Vector3(0.01, 0.25, 0.04)), Vector3(-0.085, 0.125, 0))
		made.append("Lönnrot")
	# Suuri aika, Urho Kekkosen muistomerkki (Pekka Kauhanen 1990, Kirkkopuisto, 8 m): ruskea pronssikartio, joka
	# kapenee kierteiseksi nauhaksi ja päättyy suppiloon; pyöreä tiilikiveys, penkit ja lipputanko.
	var ka := Vector2(-532.6, -501.7)  # Wikipedia 64.2245 N 27.7275 E
	if code_at(ka.x, ka.y) != WATER:
		var b := _monument_root(ka)
		_paving_disc(b, 5.0, Color(0.6, 0.34, 0.26))
		for k in 6:
			var a := TAU * k / 6.0
			B.mesh(b, B.boxm(Vector3(0.05, 0.02, 5.0)), Vector3(cos(a) * 2.5, 0.07, sin(a) * 2.5), Color(0.5, 0.48, 0.46), Vector3(0, -rad_to_deg(a) + 90, 0))
		_bmesh(b, B.cyl(0.55, 1.4, 2.2, 20), Vector3(0, 1.1, 0), BRONZE_DARK)
		# Laatta kartion kyljessä: suora 1,6 m:n teksti kulki kaarevan pinnan ohi molemmista päistä.
		B.mesh(b, B.boxm(Vector3(0.95, 0.36, 0.14)), Vector3(0, 0.55, 1.16), BRONZE_DARK, Vector3(rad_to_deg(-0.37), 0, 0))
		var lbl := _engrave(b, "U.K. KEKKONEN\n1900–1986", Vector3(0, 0.55, 1.16) + Vector3(0, sin(0.37), cos(0.37)) * (0.07 + Kyltit.RAKO), 0.85, Color(0.92, 0.85, 0.6))
		lbl.rotation.x = -0.37
		var prev := Vector3(0, 2.2, 0)
		for k in range(1, 25):
			var t := k / 24.0
			var q := Vector3(cos(t * TAU * 1.5) * 0.45 * (1.0 - t * 0.5), 2.2 + t * 4.8, sin(t * TAU * 1.5) * 0.45 * (1.0 - t * 0.5))
			var seg := B.tube(b, prev, q, 0.22 - t * 0.1, BRONZE_DARK)
			seg.material_override = _bronze_mat(BRONZE_DARK)
			prev = q
		_bmesh(b, B.cyl(0.75, 0.1, 1.0, 16), prev + Vector3(0, 0.5, 0), BRONZE_DARK)
		b.add_child(B.box_shape(Vector3(2.4, 8.0, 2.4), Vector3(0, 4.0, 0)))
		for k in 3:
			var a2 := PI * 0.75 + k * PI * 0.25
			var bn := Node3D.new()
			bn.position = Vector3(cos(a2) * 4.3, 0, sin(a2) * 4.3)
			bn.rotation.y = atan2(-cos(a2), -sin(a2))
			b.add_child(bn)
			_bench(bn, Vector3.ZERO, 0.0)
		B.mesh(b, B.cyl(0.05, 0.07, 10.0, 8), Vector3(4.4, 5.0, -2.0), Color(0.95, 0.95, 0.95))
		made.append("Suuri aika")
	# Vapaussodassa kaatuneiden muistomerkki (Graniitti Oy 1921, Kirkkopuisto): karkea vaalea graniittipaasi,
	# kohokuvana ristikkäiset kiväärit ja havuja.
	p = _poi("Vapaussodan muistomerkki")
	if p != Vector2.INF:
		var b := _monument_root(p)
		B.mesh(b, B.boxm(Vector3(2.0, 0.3, 1.2)), Vector3(0, 0.15, 0), GRANITE.darkened(0.1))
		B.mesh(b, B.boxm(Vector3(1.5, 2.6, 0.7)), Vector3(0, 1.6, 0), GRANITE.lightened(0.15))
		B.mesh(b, B.boxm(Vector3(1.2, 0.5, 0.6)), Vector3(0, 3.0, 0), GRANITE.lightened(0.1), Vector3(0, 0, 8))  # lohkottu yläreuna
		b.add_child(B.box_shape(Vector3(1.6, 3.2, 0.8), Vector3(0, 1.6, 0)))
		for sd: float in [-1.0, 1.0]:
			B.mesh(b, B.boxm(Vector3(0.06, 1.1, 0.05)), Vector3(0, 2.1, 0.37), GRANITE, Vector3(0, 0, sd * 35))
		for k in 5:
			B.mesh(b, B.boxm(Vector3(0.25, 0.08, 0.04)), Vector3(-0.5 + k * 0.25, 1.55, 0.37), GRANITE.darkened(0.12), Vector3(0, 0, 25 - k * 12))
		_engrave(b, "KUNNIA SANKAREILLE\nISÄNMAA MUISTOANNE\nSIUNAA!", Vector3(0, 1.0, 0.37), 1.3, Color(0.25, 0.25, 0.25))
		made.append("Vapaussota")
	# Hyvästijättö, sankarimuistomerkki (Jooseppi Manninen 1955, Kirkkopuisto): seisova pronssisotilas, käsi
	# vierellä polvistuvan nuoren olalla; punainen graniittiharkko. Vieressä Pirttijärven sankarimuistomerkki (1997)
	# ja Karjalaan jääneiden vainajien muistomerkki (1995) matalina laattoina.
	p = _poi("Sankaripatsas")
	if p != Vector2.INF:
		var b := _monument_root(p)
		_plinth(b, Vector3(2.0, 1.5, 1.3), RED_GRANITE, "ISÄNMAAN PUOLESTA 1939–1944")
		await _henki("patsaat")
		_bronze_figure(b, {"hair": "Hair_Buzzed", "height": 1.85, "army": true}, "Idle", Vector3(-0.35, 1.5, 0))
		await _henki("patsaat")
		_bronze_figure(b, {"hair": "Hair_Long", "height": 1.6, "model": "female"}, "Crouch_Idle", Vector3(0.45, 1.5, 0.15), -0.4)
		for k in 2:
			var sl := Node3D.new()
			sl.position = Vector3(-4.5 + k * 9.0, 0, 2.0)
			b.add_child(sl)
			B.mesh(sl, B.boxm(Vector3(1.4, 0.35, 0.9)), Vector3(0, 0.17, 0), GRANITE.lightened(0.2) if k == 0 else BLACK_GRANITE, Vector3(-12, 0, 0))
			var t2 := _engrave(sl, "SUOMEN VALTIO" if k == 0 else "KARJALAAN JÄÄNEET", Vector3(0, 0.37, 0.05), 1.2, Color(0.2, 0.2, 0.2) if k == 0 else Color(0.85, 0.72, 0.35))
			t2.rotation.x = -PI / 2.0 + 0.2
		made.append("Hyvästijättö")
	# Veteraanimuistomerkki (Erkki Vähämaa 1990, Veteraanipuisto): aaltoileva graniittilevy liehuvana lippuna,
	# siniristi tummempana nauhana, teräsjaloilla lohkotun graniittialustan päällä.
	p = _poi("Veteraanimuistomerkki")
	if p != Vector2.INF:
		var b := _monument_root(p)
		B.mesh(b, B.boxm(Vector3(3.2, 0.5, 1.4)), Vector3(0, 0.25, 0), GRANITE.darkened(0.15))
		b.add_child(B.box_shape(Vector3(3.2, 2.6, 1.4), Vector3(0, 1.3, 0)))
		for sx: float in [-1.0, 1.0]:
			B.mesh(b, B.cyl(0.05, 0.05, 0.9, 8), Vector3(sx * 1.0, 0.95, 0), Color(0.3, 0.3, 0.32))
		for k in 8:
			var x := -1.4 + k * 0.4
			var wave := sin(k * 0.9) * 0.18
			var col := GRANITE.lightened(0.2)
			B.mesh(b, B.boxm(Vector3(0.42, 1.2, 0.12)), Vector3(x, 1.95 + wave * 0.5, wave), col, Vector3(0, rad_to_deg(cos(k * 0.9) * 0.3), 0))
			if k == 2:
				B.mesh(b, B.boxm(Vector3(0.36, 1.2, 0.14)), Vector3(x, 1.95 + wave * 0.5, wave), Color(0.32, 0.38, 0.5))
			B.mesh(b, B.boxm(Vector3(0.42, 0.25, 0.14)), Vector3(x, 1.95 + wave * 0.5, wave), Color(0.32, 0.38, 0.5))
		made.append("Veteraanit")
	# Jääkärimuistomerkki (Ensio Seppänen 1983, Lussituvan luona, Kalkkisillantie 2), esikuva fi.wikipedia
	# "Jääkärimuistomerkki Kajaani by Ensio Seppänen.JPG": matala harmaa graniittijalusta, sen päällä kaksi
	# karkeaa punagraniittipaatta rinnakkain (hieman kapenevat ylöspäin, ketju kummassakin) ja niiden välissä
	# alaspäin osoittava kiillotettu harmaa kolmiolaatta (teksti ja jääkäriristi). Paasien päällä kaksi
	# pronssijääkäriä: vasen osoittaa ylös, oikealla kivääri olalla. Kehys: +Z = etupuoli (kadulle).
	p = _poi("Jääkärimuistomerkki")
	if p != Vector2.INF:
		var b := _monument_root(p)
		# Katsojan puoli (+Z) on auki: laserpuu muistomerkin edessä peitti sen (V-32, kuva jaakari_lahi).
		var jfront: Vector2 = (nearest_street(p, false)[0] as Vector2) - p
		_tree_clear_spots.append([p + (jfront.normalized() if jfront.length() > 0.5 else Vector2(0, 1)) * 5.0, 5.0])
		var grey := Color(0.46, 0.47, 0.48)
		# Jalusta: etureuna viistetty (kaksi laatikkoa), 0,55 m.
		B.mesh(b, B.boxm(Vector3(3.7, 0.3, 1.9)), Vector3(0, 0.15, 0), grey.darkened(0.1))
		B.mesh(b, B.boxm(Vector3(3.3, 0.25, 1.5)), Vector3(0, 0.42, -0.05), grey)
		var top := 0.55 + 2.45
		for sx: float in [-1.0, 1.0]:
			# Paasi: nelisivuinen kapeneva särmiö (CylinderMesh 4 sivua, kierretty 45°), litistetty syvyyssuunnassa.
			var blk := B.mesh(b, B.cyl(0.8, 0.98, 2.45, 4), Vector3(sx * 0.74, 0.55 + 1.225, 0), RED_GRANITE.lightened(0.18))
			blk.basis = Basis.from_scale(Vector3(1.0, 1.0, 0.72)) * Basis(Vector3.UP, PI / 4.0)  # litistys vasta kierron jälkeen: muuten paasi vinoutuu tekstilaatan eteen
			# Karkea yläpinta ja tummempi alareuna (sävytys).
			B.mesh(b, B.boxm(Vector3(1.08, 0.08, 0.7)), Vector3(sx * 0.74, top - 0.02, 0), RED_GRANITE.lightened(0.28), Vector3(0, 0, sx * 3.0))
			B.mesh(b, B.boxm(Vector3(1.36, 0.3, 0.98)), Vector3(sx * 0.74, 0.7, 0), RED_GRANITE.darkened(0.05))
			# Ketju: kuusi lenkkiä vuorotellen, ruostumaton teräs.
			for k in 6:
				var lk := B.mesh(b, B.boxm(Vector3(0.05 if k % 2 == 0 else 0.11, 0.13, 0.05 if k % 2 == 1 else 0.11)), Vector3(sx * 1.08, 2.0 - k * 0.11, 0.45), Color(0.78, 0.78, 0.8))
				lk.rotation_degrees.y = sx * 20.0
		b.add_child(B.box_shape(Vector3(3.0, top, 1.4), Vector3(0, top / 2.0, 0)))
		# Kolmiolaatta paasien edessä: kärki alas jalustaan, yläreuna paasien tasalla.
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var zf := 0.52
		var zb := 0.38
		var tl := Vector3(-0.78, top + 0.02, 0)
		var tr := Vector3(0.78, top + 0.02, 0)
		var bt := Vector3(0, 0.58, 0)
		for v in [tl + Vector3(0, 0, zf), bt + Vector3(0, 0, zf), tr + Vector3(0, 0, zf)]:
			st.add_vertex(v)
		for e: Array in [[tl, tr], [tr, bt], [bt, tl]]:
			var e0: Vector3 = e[0]
			var e1: Vector3 = e[1]
			for v in [e0 + Vector3(0, 0, zf), e1 + Vector3(0, 0, zf), e1 + Vector3(0, 0, zb), e0 + Vector3(0, 0, zf), e1 + Vector3(0, 0, zb), e0 + Vector3(0, 0, zb)]:
				st.add_vertex(v)
		st.generate_normals()
		var plate := MeshInstance3D.new()
		plate.mesh = st.commit()
		var pm := B.mat(Color(0.52, 0.54, 0.56))
		pm.roughness = 0.25
		pm.cull_mode = BaseMaterial3D.CULL_DISABLED
		plate.material_override = pm
		b.add_child(plate)
		var t1 := _engrave(b, "JÄÄKÄRILIIKE\n1915 – 1918", Vector3(0, top - 0.32, zf + 0.01), 1.15, Color(0.12, 0.12, 0.12))
		t1.modulate = Color(0.12, 0.12, 0.12)
		_engrave(b, "ITSENÄISEN\nSUOMEN\nPUOLESTA", Vector3(0, 1.75, zf + 0.01), 0.62, Color(0.12, 0.12, 0.12))
		# Jääkäriristi (pronssi) laatan keskellä.
		for r: float in [0.0, 90.0]:
			_bmesh(b, B.boxm(Vector3(0.36, 0.12, 0.04)), Vector3(0, 2.3, zf + 0.02), BRONZE, Vector3(0, 0, r))
		_bmesh(b, B.cyl(0.13, 0.13, 0.03, 12), Vector3(0, 2.3, zf + 0.03), BRONZE, Vector3(90, 0, 0))
		# Ei "army"-asua: sen punaiset kauluslaatat ja olkalaput eivät ole pronssia (ja asu on venäläinen).
		await _henki("patsaat")
		_bronze_figure(b, {"hair": "Hair_Buzzed", "height": 1.8}, "Interact", Vector3(-0.42, top, 0), 0.0, 0.5)
		await _henki("patsaat")
		_bronze_figure(b, {"hair": "Hair_Buzzed", "height": 1.82}, "Idle", Vector3(0.42, top, 0))
		_bmesh(b, B.cyl(0.02, 0.02, 1.15, 6), Vector3(0.62, top + 1.15, -0.08), BRONZE)  # kivääri olalla
		made.append("Jääkärit")
	# Saattue (Armas Hutri 1970-luku, Suvantoranta): seitsemän pitkäkaulaista pronssikurkea vihertävällä patinalla.
	p = _poi("Saattue")
	if p != Vector2.INF:
		var b := _monument_root(p)
		for k in 7:
			var bp := Vector3(-2.4 + k * 0.8 + sin(k * 1.7) * 0.3, 0, cos(k * 2.3) * 0.7)
			var hgt := 1.6 + (k % 3) * 0.25
			var cr := Node3D.new()
			cr.position = bp
			cr.rotation.y = 0.3 * sin(k)
			b.add_child(cr)
			for sx: float in [-0.07, 0.07]:
				_bmesh(cr, B.cyl(0.025, 0.02, hgt * 0.45, 6), Vector3(sx, hgt * 0.225, 0), Color(0.3, 0.42, 0.34))
			var body2 := _bmesh(cr, B.sphere(0.22, 10), Vector3(0, hgt * 0.5, -0.05), Color(0.3, 0.42, 0.34))
			body2.scale = Vector3(0.9, 0.8, 1.6)
			_bmesh(cr, B.cyl(0.03, 0.05, hgt * 0.5, 6), Vector3(0, hgt * 0.78, 0.12), Color(0.3, 0.42, 0.34), Vector3(12, 0, 0))
			_bmesh(cr, B.sphere(0.06, 8), Vector3(0, hgt * 1.03, 0.17), Color(0.3, 0.42, 0.34))
			_bmesh(cr, B.cyl(0.0, 0.025, 0.2, 6), Vector3(0, hgt * 1.03, 0.3), Color(0.3, 0.42, 0.34), Vector3(90, 0, 0))
		b.add_child(B.box_shape(Vector3(5.6, 2.0, 1.6), Vector3(0, 1.0, 0)))
		made.append("Saattue")
	# Konstruktio 92 (Matti Kujasalo 1992, Suvantoranta): kymmeniä mustia ja valkoisia nelikanttisia teräspalkkeja
	# kallellaan viuhkana nurmikolla.
	p = _poi("Konstruktio 92")
	if p != Vector2.INF:
		var b := _monument_root(p)
		for k in 24:
			var a := -0.7 + k * 1.4 / 23.0
			var bar := B.mesh(b, B.boxm(Vector3(0.12, 3.6 - absf(a) * 1.2, 0.12)), Vector3(sin(a) * 1.2 + (k - 12) * 0.12, 1.4, cos(a) * 0.3),
				Color(0.08, 0.08, 0.09) if k % 2 == 0 else Color(0.95, 0.95, 0.94), Vector3(0, 0, rad_to_deg(a) * 0.9))
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		b.add_child(B.box_shape(Vector3(4.0, 3.0, 0.8), Vector3(0, 1.5, 0)))
		made.append("Konstruktio 92")
	# Hiljaiset päivät II (Harry Kivijärvi 1985): 90-luvulla Kainuun museon pihalla; kaksi mustaa lohkopintaista
	# graniittipylvästä mustalla laatalla.
	p = _poi("Kainuun Museo")
	if p != Vector2.INF:
		var ns: Vector2 = nearest_street(p, false)[0]
		var q := p + (ns - p).normalized() * minf(ns.distance_to(p) * 0.6, 8.0)
		var b := _monument_root(q, ns)
		B.mesh(b, B.boxm(Vector3(2.2, 0.15, 1.4)), Vector3(0, 0.08, 0), BLACK_GRANITE)
		for sx: float in [-0.5, 0.5]:
			B.mesh(b, B.boxm(Vector3(0.55, 2.3 + sx * 0.4, 0.55)), Vector3(sx, 1.2 + sx * 0.2, 0), Color(0.14, 0.14, 0.15))
		b.add_child(B.box_shape(Vector3(2.2, 2.6, 1.4), Vector3(0, 1.3, 0)))
		made.append("Hiljaiset päivät II")
	# Unkarilaisten ääni (Antal Krupiczer 1991, Kaukametsä): kaksi 10 m kaiverrettua punaruskeaa tammipylvästä,
	# välissä pronssikello, jalustana ristikkäisten hirsien porraskehikko.
	p = _poi("Unkarilaisten ääni")
	if p != Vector2.INF:
		var b := _monument_root(p)
		var oak := Color(0.4, 0.22, 0.14)
		for k in 4:
			for d2 in 2:
				var ln := 3.4 - k * 0.6
				var lg := B.mesh(b, B.cyl(0.16, 0.16, ln, 8), Vector3(0 if d2 == 0 else (ln / 2.0 - 0.2) * (1 if k % 2 else -1) * 0.0, 0.16 + k * 0.3, 0), oak.darkened(0.2),
					Vector3(0, 90 * d2, 90))
				lg.position = Vector3((ln / 2.0 - 0.2) * (1.0 if d2 == 0 else 0.0) * 0.0, 0.16 + k * 0.3, 0)
				lg.position += Vector3(0, 0, (1.0 if d2 == 0 else -1.0) * (1.4 - k * 0.3)) if d2 == 0 else Vector3((1.4 - k * 0.3), 0, 0)
		for sx: float in [-0.9, 0.9]:
			B.mesh(b, B.cyl(0.32, 0.38, 10.0, 10), Vector3(sx, 6.2, 0), oak)
			for k in 8:
				B.mesh(b, B.cyl(0.4, 0.4, 0.12, 10), Vector3(sx, 2.0 + k * 1.1, 0), oak.darkened(0.25))  # kaiverrukset
		B.mesh(b, B.cyl(0.08, 0.08, 2.2, 8), Vector3(0, 10.0, 0), oak, Vector3(0, 0, 90))
		_bmesh(b, B.cyl(0.18, 0.45, 0.7, 14), Vector3(0, 9.4, 0), Color(0.55, 0.42, 0.2))
		b.add_child(B.box_shape(Vector3(2.6, 11.0, 0.9), Vector3(0, 5.5, 0)))
		made.append("Unkarilaisten ääni")
	# Kekkosreliefit (Matti Koskela 1975, Väinämöisenkatu 22; Matti Hynynen 1980, Kalliokatu 7): pronssilaatta,
	# profiili silmälaseissa, talon seinässä kadun puolella.
	for nm: String in ["Kekkosreliefi (koulu)", "Kekkosreliefi (koti)"]:
		p = _poi(nm)
		if p == Vector2.INF:
			continue
		var bi := -1
		var bd := INF
		for i in _bld_polys.size():
			for q: Vector2 in _bld_polys[i]:
				if q.distance_to(p) < bd:
					bd = q.distance_to(p)
					bi = i
		if bi < 0 or bd > 40.0:
			continue
		var poly: PackedVector2Array = _bld_polys[bi]
		var door := _door_for(poly, _base_of(poly) + 0.25, false)
		var m: Vector2 = (door[0] as Vector2) + ((door[0] as Vector2) - p).normalized() * 0.0
		var out: Vector2 = door[1]
		var sideways := out.orthogonal() * 2.2
		var wp := m + sideways + out * 0.03  # laatan (5 cm) takapinta 5 mm seinästä
		var plate := Node3D.new()
		plate.position = Vector3(wp.x, _base_of(poly) + 2.0, wp.y)
		plate.rotation.y = atan2(out.x, out.y)
		add_child(plate)
		_bmesh(plate, B.boxm(Vector3(0.7, 0.9, 0.05)), Vector3.ZERO, Color(0.4, 0.3, 0.18))
		_bmesh(plate, B.sphere(0.16, 10), Vector3(0, 0.15, 0.04), Color(0.4, 0.3, 0.18)).scale = Vector3(0.8, 1.1, 0.35)
		_engrave(plate, "URHO KALEVA KEKKONEN", Vector3(0, -0.25, 0.04), 0.6, Color(0.9, 0.82, 0.55))
		# Umpinainen kohta: ensin oviseinä, sitten talon muut seinät katua lähimmästä alkaen (katuseinä voi olla kokonaan näyteikkunaa).
		plate.set_meta("width", 0.7)
		plate.set_meta("height", 0.9)
		var seinat: Array = []  # [järjestys, alku, loppu, ulos]
		for k in poly.size():
			var e0 := poly[k]
			var e1 := poly[(k + 1) % poly.size()]
			if e0.distance_to(e1) < 1.6:
				continue
			var ulos := (e1 - e0).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((e0 + e1) / 2.0 + ulos * 0.3, poly):
				ulos = -ulos
			var ovi := ulos.dot(out) > 0.99 and Geometry2D.get_closest_point_to_segment(m, e0, e1).distance_to(m) < 0.3
			seinat.append([0.0 if ovi else float(nearest_street((e0 + e1) / 2.0 + ulos * 2.0, false)[2]) + 1.0, e0, e1, ulos])
		seinat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for se: Array in seinat:
			var ulos: Vector2 = se[3]
			var kohta := Geometry2D.get_closest_point_to_segment(wp, se[1], se[2]) + ulos * 0.03
			if not _no_building(kohta + ulos * 1.5, 0.5):
				continue  # talojen välissä kukaan ei näe laattaa
			plate.position = Vector3(kohta.x, maxf(_base_of(poly) + 2.0, h(kohta.x + ulos.x, kohta.y + ulos.y) + 1.8), kohta.y)  # rinteessä maasta
			plate.rotation.y = atan2(ulos.x, ulos.y)
			var bx := Vector2(plate.basis.x.x, plate.basis.x.z)
			var u0 := ((se[1] as Vector2) - kohta).dot(bx)
			var u1 := ((se[2] as Vector2) - kohta).dot(bx)
			if _vaista_ikkunat(plate, plate.position.y + 1.2, Vector2(12.0, 0.3), Vector2(minf(u0, u1) + 0.3, maxf(u0, u1) - 0.3)):
				var maa := h(plate.position.x + ulos.x, plate.position.z + ulos.y)
				plate.position.y = maxf(plate.position.y, maa + 1.4)  # sivulle siirretty laatta ylärinteessä
				break
		made.append(nm)
	# Evakkokivi (1991, ortodoksisen kirkon piha): punainen graniittikivi ja teksti.
	var ob := _bld(ORTODOKSI_ID)
	if not ob.is_empty():
		var opts := _pts(ob.pts)
		var oc := Vector2.ZERO
		for q in opts:
			oc += q
		oc /= opts.size()
		var ns2: Vector2 = nearest_street(oc, false)[0]
		var ep := ns2 + (oc - ns2).normalized() * 3.0
		if _no_building(ep, 1.0):
			var b := _monument_root(ep, ns2)
			var st := B.mesh(b, B.sphere(0.7, 9), Vector3(0, 0.5, 0), RED_GRANITE)
			st.scale = Vector3(1.2, 0.9, 0.7)
			b.add_child(B.box_shape(Vector3(1.6, 1.2, 1.0), Vector3(0, 0.6, 0)))
			# Pronssilaatta kiven kuperassa etupinnassa: takaosa kiven sisällä, jottei laatan kulma jää ilmaan.
			_bmesh(b, B.boxm(Vector3(0.64, 0.32, 0.1)), Vector3(0, 0.62, 0.45), BRONZE_DARK)
			_engrave(b, "EVAKKOTIE\n1939–1944", Vector3(0, 0.62, 0.5 + Kyltit.RAKO), 0.5, Color(0.95, 0.9, 0.8))
			made.append("Evakkokivi")
	# Louis Sparren muistokivi (1980, Kalkkisillantie Ämmäkosken rannassa; Commons Louis_Sparren_muistokivi_Kajaani.jpg,
	# paikka sivun koordinaateista): harmaa luonnonkivilohkare, etupinnassa pronssilaatta neljällä niitillä.
	var sp := Vector2(-412.4, -1119.1)
	if _no_building(sp, 1.0):
		var b := _monument_root(sp)
		var st := B.mesh(b, B.sphere(0.75, 9), Vector3(0, 0.55, 0), Color(0.55, 0.54, 0.5))
		st.scale = Vector3(0.95, 0.8, 0.42)
		b.add_child(B.box_shape(Vector3(1.4, 1.2, 0.6), Vector3(0, 0.6, 0)))
		_bmesh(b, B.boxm(Vector3(0.5, 0.4, 0.13)), Vector3(0, 0.757, 0.28), BRONZE_DARK, Vector3(-8, 0, 0))  # takaosa kiven sisällä
		_engrave(b, "LOUIS SPARRE\nKAINUUSSA\n1892–1894", Vector3(0, 0.76, 0.35), 0.42, Color(0.85, 0.78, 0.55)).rotation_degrees.x = -8.0
		made.append("Sparre")
	if B.diag():
		print("KAJAANI patsaat %d: %s" % [made.size(), ", ".join(made)])
	statues = made


var statues: Array[String] = []
var legend_places: Array = []  # [nimi ja kuvaus, paikka (paikallinen, maan taso), ulos] (esittelyvideo)


# --- Legendaariset paikat ----------------------------------------------------------------------------------------
## 80–90-luvun Kajaanin legendaariset paikat, joiden paikka ja toiminta 90-luvulla on lähteistä varma (Yle, Kaleva,
## Wikipedia, Commons-kuvat 1989, RKY ja kulttuuriympäristöselvitys 2017; ks. docs/pelin-sisalto.md). Ei tarinoita eikä
## E-kohteita. Julkisivut ja kyltit: BUILDING_LOOKS ja FACADE_SIGNS; tämä lista antaa esittelyvideolle paikat.
## Puretut Pekka Heikkisen leipomo (Välikatu 7) ja Kauppakatu 30 (Domino kellarissa) palautettu
## (tools/kartta/kajaani_puretut.py). Hupari: _build_hupari, vanha linja-autoasema: _build_bus_station, Pitkä Taneli:
## _build_pitka_taneli (pelin baari). Mantan Grilli: _build_manta (pääpiste Sudenpolulla) ja _grill_room
## (linja-autoasema). Pois (paikka tai 90-luvun toiminta epävarma): Monttu/Harlekiini, Black Horse, Brahen tupa,
## Puubaari, Kruunun Grilli, Hesburger (avausvuosi), Sokos (90-luvun paikka).
const LEGENDS := [
	{"id": "seurahuone", "bld": 37901713, "nimi": "Seurahuone"},
	{"id": "valjus", "poi": "Original Sokos Hotel Valjus", "nimi": "Hotelli Valjus", "kyltti": "HOTELLI VALJUS", "nosto": false, "y": 4.13, "bg": Color(0.07, 0.2, 0.5),
		"fg": Color(0.97, 0.97, 0.95)},
	{"id": "pekkis", "bld": -7, "nimi": "Pekka Heikkisen leipomo"},  # Välikatu 7 palautettu (puretut.json), kyltti FACADE_SIGNS
	{"id": "domino", "bld": -30, "nimi": "Domino"},
	{"id": "marilyn", "bld": 232773152, "nimi": "Marilyn"},
	{"id": "kympin_paikka", "bld": 825143817, "nimi": "Kympin paikka"},
	{"id": "titty_twister", "bld": 825143728, "nimi": "Titty Twister"},
	{"id": "kmarket", "bld": 571430607, "nimi": "K-market"},
	{"id": "anttila", "bld": 232553552, "nimi": "Anttila"},
	{"id": "kino_sisu", "bld": 670307938, "nimi": "Kino Sisu (Kansanpirtti)"},
]


func _legend_building(lg: Dictionary) -> int:
	var target := Vector2.INF
	if lg.has("bld"):
		for i in _bld_ids.size():
			if _bld_ids[i] == int(lg.bld):
				return i
		return -1
	if lg.has("poi"):
		target = _poi(lg.poi)
	elif lg.has("piste"):
		target = lg.piste
	if target == Vector2.INF:
		return -1
	var bi := -1
	var bd := INF
	for i in _bld_polys.size():
		if absf(_poly_area(_bld_polys[i])) < 120.0 or SIGNS.has(_bld_ids[i]):
			continue
		for q: Vector2 in _bld_polys[i]:
			if q.distance_to(target) < bd:
				bd = q.distance_to(target)
				bi = i
	return bi if bd < 45.0 else -1


## Kajaanin paikat 1999 (docs/pelin-sisalto.md "Baarit ja kauppa 1999", main.gd KAJ_TISKIT): E-kohteet kadun puoleiselle
## seinälle samalla siirrolla kuin FACADE_SIGNS-kyltti (_facade_sign), ja Otto K-marketin seinään.
## [id, talo, katu, siirto seinää pitkin, vihje]
const KAJ_PAIKAT := [
	["domino", -30, "Kauppakatu", 7.6, "[E] Domino: portaat alas kellaribaariin"],
	["marilyn", 232773152, "Kauppakatu", -6.0, "[E] Marilyn: portaat yläkertaan"],
	["kympin_paikka", 825143817, "Hoikankatu", 0.0, "[E] Kympin paikka: baariin"],
	["titty_twister", 825143728, "Hoikankatu", 0.0, "[E] Titty Twister: sisään"],
	["kmarket_kaj", 571430607, "Kauppakatu", 0.0, "[E] K-market: kauppa"],
]
const KMARKET_OTTO_X := 7.0  # Otto K-marketin seinällä oven vieressä (paikka arvio)


func _build_kaj_paikat() -> void:
	for kp: Array in KAJ_PAIKAT:
		var bd := _bld(int(kp[1]))
		if bd.is_empty():
			continue
		var pts := _pts(bd.pts)
		var e := _edge_facing(pts, kp[2], 2.0 * absf(float(kp[3])) + 3.0)
		if e.is_empty():
			e = _edge_facing(pts, kp[2])
		if e.is_empty():  # katu kaukana (Hoikankadun pihatalot): ovi lähimmän kadun puolelle kuten legendoissa
			var dr := _door_for(pts, _base_of(pts) + 0.25, false)
			e = [dr[0], dr[1], 4.0]
		var out: Vector2 = e[1]
		var along := out.orthogonal()
		var lim := maxf(float(e[2]) / 2.0 - 1.5, 0.0)
		var m: Vector2 = e[0] + along * clampf(float(kp[3]), -lim, lim)
		var p := m + out * 1.4
		spots[kp[0]] = [Vector3(p.x, h(p.x, p.y), p.y), kp[4], 1.6]
		# Ovi (porraskäytävä tai kaupan ovi) seinään kyltin alle; Dominossa portaat kellariin oven takana.
		var door := MeshInstance3D.new()
		door.mesh = _door_mesh(Color(0.55, 0.6, 0.62) if kp[0] == "kmarket_kaj" else Color(0.12, 0.1, 0.1))
		door.position = Vector3(m.x, h(m.x + out.x * 0.8, m.y + out.y * 0.8), m.y) + Vector3(out.x, 0, out.y) * 0.05
		door.rotation.y = atan2(out.x, out.y)
		add_child(door)
		if kp[0] == "kmarket_kaj":
			var q: Vector2 = e[0] + along * clampf(KMARKET_OTTO_X, -lim, lim)
			var gy := h(q.x, q.y)
			Atm.build(self, Vector3(q.x, gy, q.y) - Vector3(out.x, 0, out.y) * 0.25, atan2(-out.x, -out.y))  # näyttö (-Z) kadulle
			var ap := q + out * 1.3
			spots["kaj_otto"] = [Vector3(ap.x, h(ap.x, ap.y), ap.y), "[E] Otto.: nosta rahaa (20 mk päivässä)", 1.0]
		if B.diag():
			print("KAJAANI paikka %s (%.1f, %.1f) ulos (%.2f, %.2f)" % [kp[0], p.x, p.y, out.x, out.y])


func _build_legends() -> void:
	for lg: Dictionary in LEGENDS:
		var bi := _legend_building(lg)
		if bi < 0:
			continue
		var poly2: PackedVector2Array = _bld_polys[bi]
		var base := _base_of(poly2)
		var door := _door_for(poly2, base + 0.25, false)
		var m: Vector2 = door[0]
		var out: Vector2 = door[1]
		if lg.has("kyltti"):
			var plate := Kyltit.valolaatikko(self, lg.kyltti, lg.bg, lg.fg, {"font": 120, "kork": 0.8, "fontti": str(lg.get("fontti", "lihava"))})
			plate.position = Vector3(m.x, base + float(lg.get("y", 3.9)), m.y) + Vector3(out.x, 0, out.y) * Kyltit.seinasta(plate)
			if lg.get("nosto", true):
				_lift_over_awnings(plate, out, base + 30.0)
			plate.rotation.y = atan2(out.x, out.y)
		m = m + out * 1.8
		legend_places.append([str(lg.nimi), Vector3(m.x, 0, m.y), Vector3(out.x, 0, out.y)])
		if lg.id == "valjus":  # Hotelli Valjus: E ovella -> vastaanotto ja huone (main.gd _enter_valjus)
			spots["valjus"] = [Vector3(m.x, h(m.x, m.y), m.y), "[E] Hotelli Valjus: vastaanotto ja huoneet", 2.6]


## Hupari (Kajaanin Huvipuisto): työväenyhdistyksen tanssipaikka joen rannalla "nykyisen Onnelan alueella" (Yle 2014
## ja 2019); rakennukset "vanhoista junavaunuista kootut", tanssilava ja parkkipaikka kaupungin vuokratontilla (myyty
## 2010, purettu viimeistään 2019). 70-luvun lopulta Setti Vuorelan bändi-illat ja diskot. Tarkka paikka ei selvinnyt:
## Onnelantien ja joen välinen niitty. Ei kylttiä (ei tietoa).
const HUPARI_NEAR := Vector2(640.0, -330.0)


## Kuvista tunnistettavat yksityiskohdat BUILDING_LOOKS-avaimista (talon mitat _bld_info:sta):
## "sokkeli_col": sokkelin väri (graniitti, lohenpunainen) maasta ikkunoiden alle; "raystas": ulkoneva räystäs värillä
## ja kattotuolien päillä; "kaaret": alimman ikkunakerroksen ikkunat kaarevin yläosin (int: kerroksia alhaalta);
## "pystynauhat": väri ikkunasarakkeiden välisille pystynauhoille liikekerroksen yläpuolella; "liikekerros": väri
## katutason seinäkaistalle (tumma graniitti); "kadulle": rajaa nauhat ja liikekerroksen kadun puoleisiin seiniin.
func _build_details() -> void:
	var root := Node3D.new()
	root.name = "Yksityiskohdat"
	add_child(root)
	for id: int in _bld_info:
		var lk: Dictionary = BUILDING_LOOKS.get(id, {})
		if not (lk.has("sokkeli_col") or lk.has("raystas") or lk.has("kaaret") or lk.has("pystynauhat") or lk.has("liikekerros")
				or lk.has("pilasterit") or lk.has("katos") or lk.has("savupiippu") or lk.has("nauhavyo") or lk.has("kulmaparvekkeet") or lk.has("pyoreat") or lk.has("isot_kaaret") or lk.has("paaty") or lk.has("harjapiiput")):
			continue
		_details_extra(root, id, lk, _bld_info[id])
		var bi: Dictionary = _bld_info[id]
		var pts: PackedVector2Array = bi.pts
		var base: float = bi.base
		var top: float = bi.top
		var y0: float = bi.y0
		var storey: float = bi.storey
		var win: Vector2 = bi.win
		var gap: float = bi.gap
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var L := a.distance_to(b)
			if L < 2.0:
				continue
			var dir := (b - a) / L
			var out := dir.orthogonal()
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
				out = -out
			var yaw := rad_to_deg(atan2(out.x, out.y))
			var streetside := float(nearest_street((a + b) / 2.0 + out * 1.0, false)[2]) < 14.0
			if lk.has("sokkeli_col"):
				# Rinnetontilla seinän vierusmaa voi olla talon alimman kohdan (base) yläpuolella: sokkeli vähintään
				# 0,6 m seinän vierustan ylimmästä kohdasta (Wanha Kerho: maa 1,7 m alimman kulman yläpuolella).
				var g := minf(h(a.x, a.y), h(b.x, b.y)) - 0.3
				var gt := maxf(float(bi.get("sok_y", y0)) - 0.05, maxf(h(a.x, a.y), h(b.x, b.y)) + 0.6)
				_seg_box(root, a + out * 0.07 - dir * 0.07, b + out * 0.07 + dir * 0.07, g, gt, 0.14, lk.sokkeli_col, false)
			if lk.has("raystas"):
				var rc: Color = lk.raystas
				_seg_box(root, a + out * 0.55 - dir * 0.6, b + out * 0.55 + dir * 0.6, top - 0.18, top + 0.12, 1.2, rc, false)
				for k in int(L / 0.7):
					var q := a + dir * (0.35 + k * 0.7) + out * 0.55
					B.mesh(root, B.boxm(Vector3(0.12, 0.22, 1.1)), Vector3(q.x, top - 0.3, q.y), rc.darkened(0.25), Vector3(0, yaw, 0))
			if L < 3.0:
				continue
			var only_street := bool(lk.get("kadulle", true))
			var n := int(L / ((1.4 + 1.3 * win.x) * gap))
			if lk.has("liikekerros") and (streetside or not only_street) and bool(bi.shop):
				# Näyteikkunoiden (keskikohta y0 + 1,4, korkeus n. 2,3 m) ala- ja yläpuolelle, ei ikkunoiden eteen.
				_seg_box(root, a + out * 0.06, b + out * 0.06, base - 0.2, y0 + 0.2, 0.12, lk.liikekerros, false)
				_seg_box(root, a + out * 0.06, b + out * 0.06, y0 + 2.6, y0 + storey * 0.95, 0.12, lk.liikekerros, false)
			if lk.has("pystynauhat") and (streetside or not only_street) and n > 1:
				for k in range(1, n):
					var q := a + dir * (L * k / n) + out * 0.08
					var yb := y0 + (storey if bool(bi.shop) else 0.0)
					B.mesh(root, B.boxm(Vector3(0.35, top - yb - 0.3, 0.12)), Vector3(q.x, (yb + top - 0.3) / 2.0, q.y), lk.pystynauhat, Vector3(0, yaw, 0))
			if lk.has("kaaret") and n > 0:
				var sy := minf(win.y, storey * 0.62 / 1.3)
				var wy := minf(1.5, storey * 0.55)
				if sy > 1.25:
					wy = maxf(wy, 0.7 + 0.65 * sy)
				var ww := 1.1 * win.x
				for lv in int(lk.kaaret):
					for k in n:
						var q := a + dir * (L * (k + 0.5) / n) + out * 0.05
						if lv == 0 and q.distance_to(bi.door) < 1.4:
							continue
						var ty := y0 + wy + lv * storey + 0.65 * sy
						var arc := B.mesh(root, B.cyl(ww / 2.0, ww / 2.0, 0.07, 16), Vector3(q.x, ty, q.y), FRAME_COLS[int(lk.get("frame", 0))])
						var ax := Vector3(dir.x, 0, dir.y)
						var ay := Vector3(out.x, 0, out.y)  # lieriön akseli seinän normaalin suuntaan
						arc.basis = Basis(ax, ay, ax.cross(ay))
						var gl := B.mesh(root, B.cyl(ww / 2.0 - 0.07, ww / 2.0 - 0.07, 0.08, 16), Vector3(q.x, ty - 0.02, q.y) + Vector3(out.x, 0, out.y) * 0.01, Color(0.1, 0.14, 0.2))
						gl.basis = arc.basis


## Lisäyksityiskohdat (_build_details): "pilasterit": väri, nurkkien leveät pilasterit sokkelista räystääseen (lyseo,
## Sissilinna, Lähetyskoti); "katos": {"katu"/"suunta", "w", "d", "pylvaat", "col", "y"} tasakattoinen sisäänkäyntikatos
## pylväineen oven seinälle (seminaarin portiikki, Koskikara); "savupiippu": {"x", "korkeus"} korkea erillinen
## punatiilipiippu talon vieressä (koulujen lämpökeskukset); "nauhavyo": [kerros, väri] tumma nauha-ikkunavyö kadun
## puolelle (Radio Kajaus); "kulmaparvekkeet": väri, mustat takorautaparvekkeet kulman ikkunasarakkeisiin.
func _details_extra(root: Node3D, id: int, lk: Dictionary, bi: Dictionary) -> void:
	var pts: PackedVector2Array = bi.pts
	var base: float = bi.base
	var top: float = bi.top
	var y0: float = bi.y0
	var storey: float = bi.storey
	var cen := Vector2.ZERO
	for q in pts:
		cen += q
	cen /= pts.size()
	if lk.has("pilasterit"):
		for i in pts.size():
			var c := pts[i]
			var pv := pts[(i - 1 + pts.size()) % pts.size()]
			var nx := pts[(i + 1) % pts.size()]
			if c.distance_to(pv) < 2.0 or c.distance_to(nx) < 2.0:
				continue
			var turn := (c - pv).cross(nx - c) * (1.0 if _poly_area(pts) > 0.0 else -1.0)
			if turn <= 0.0:
				continue  # vain ulkonurkat
			for e: Vector2 in [(pv - c).normalized(), (nx - c).normalized()]:
				var out := e.orthogonal()
				if Geometry2D.is_point_in_polygon(c + e * 0.5 + out * 0.3, pts):
					out = -out
				var p0 := c + out * 0.05
				_seg_box(root, p0, p0 + e * float(lk.get("pilasteri_lev", 0.9)), y0 - 0.1, top - 0.1, 0.1, lk.pilasterit, false)
	if lk.has("katos"):
		var k: Dictionary = lk.katos
		var e: Array = _edge_toward(pts, k.suunta) if k.has("suunta") else _edge_facing(pts, str(k.get("katu", "")))
		if e.is_empty():
			e = [bi.door, (bi.door - cen).normalized(), 10.0]
		var m: Vector2 = e[0]
		var out: Vector2 = e[1]
		var al := out.orthogonal()
		m += al * float(k.get("x", 0.0))
		var w := float(k.get("w", 4.0))
		var d := float(k.get("d", 2.5))
		var col: Color = k.get("col", Color(0.93, 0.93, 0.9))
		var gy := h(m.x + out.x * d, m.y + out.y * d)
		var ky := maxf(gy, base) + float(k.get("y", 3.2))
		_seg_box(root, m + out * (d / 2.0) - al * (w / 2.0), m + out * (d / 2.0) + al * (w / 2.0), ky, ky + 0.3, d, col, false)
		B.kamerakatto(root, Vector3(w, 0.3, d), Vector3(m.x + out.x * d / 2.0, ky + 0.15, m.y + out.y * d / 2.0), Vector3(0, atan2(out.x, out.y), 0))
		var np := int(k.get("pylvaat", 2))
		for pi in np:
			var t := -w / 2.0 + 0.3 + (w - 0.6) * (pi / maxf(np - 1, 1))
			var q := m + out * (d - 0.3) + al * t
			var gq := h(q.x, q.y)
			B.mesh(root, B.cyl(0.18, 0.2, ky - gq, 12), Vector3(q.x, (ky + gq) / 2.0, q.y), col)
	if lk.has("savupiippu"):
		var sp: Dictionary = lk.savupiippu
		var q: Vector2 = sp.paikka
		var gy2 := h(q.x, q.y)
		var hh := float(sp.get("korkeus", 25.0))
		var sw := float(sp.get("leveys", 1.8))
		B.mesh(root, B.boxm(Vector3(sw, hh, sw)), Vector3(q.x, gy2 + hh / 2.0, q.y), Color(0.52, 0.27, 0.2))
		B.mesh(root, B.boxm(Vector3(sw + 0.2, 0.4, sw + 0.2)), Vector3(q.x, gy2 + hh - 0.2, q.y), Color(0.42, 0.22, 0.17))
	if lk.has("harjapiiput"):
		# Pisimmän sivun suuntainen harja talon keskellä räystään + rise korkeudella; piiput tasavälein harjan
		# keskiosalle (aumakatossa harja on lyhyempi kuin talo).
		var li := 0
		var ll := 0.0
		for i in pts.size():
			var dl := pts[i].distance_to(pts[(i + 1) % pts.size()])
			if dl > ll:
				ll = dl
				li = i
		var dd := (pts[(li + 1) % pts.size()] - pts[li]) / ll
		var np := int(lk.harjapiiput)
		var ridge := top + float(lk.get("rise", 3.0))
		for k in np:
			var q := cen + dd * ((k - (np - 1) / 2.0) * ll * 0.5 / maxf(np - 1, 1))
			var ry := roof_y(q, ridge)
			B.mesh(root, B.boxm(Vector3(0.7, 2.6, 0.9)), Vector3(q.x, ry - 0.4, q.y), Color(0.3, 0.3, 0.31))
			B.mesh(root, B.boxm(Vector3(0.85, 0.12, 1.05)), Vector3(q.x, ry + 0.9, q.y), Color(0.25, 0.25, 0.26))
	if lk.has("pyoreat"):
		_pyoreat(root, bi, lk.pyoreat)
	if lk.has("isot_kaaret"):
		_isot_kaaret(root, bi, lk.isot_kaaret)
	if lk.has("paaty"):
		_paaty(root, bi, lk, lk.paaty)
	if lk.has("nauhavyo") or lk.has("kulmaparvekkeet"):
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var L := a.distance_to(b)
			if L < 4.0:
				continue
			var dir := (b - a) / L
			var out := dir.orthogonal()
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
				out = -out
			# Kadun tai aukion puoli: Radio Kajauksen talon nauhavyö ja parvekkeet ovat Raatihuoneentorin puolella.
			var near_st := float(nearest_street((a + b) / 2.0 + out * 1.0, false)[2]) < 14.0
			var near_sq := (a + b).distance_to(RH_TORI * 2.0) < 160.0
			if not (near_st or near_sq):
				continue
			if lk.has("nauhavyo"):
				var nv: Array = lk.nauhavyo
				var ny := y0 + storey * float(nv[0])
				_seg_box(root, a + out * 0.06, b + out * 0.06, ny + 0.5, ny + storey - 0.4, 0.1, nv[1], false)
			if lk.has("kulmaparvekkeet"):
				for lv in range(2, int(bi.levels)):
					for end: float in [1.6, L - 1.6]:
						var q := a + dir * end + out * 0.55
						var py := y0 + storey * lv
						_seg_box(root, q - dir * 0.9 - out * 0.5, q + dir * 0.9 - out * 0.5, py - 0.08, py + 0.05, 1.1, Color(0.6, 0.6, 0.58), false)
						for kk in 10:
							var r := q + dir * (-0.9 + kk * 0.2)
							B.mesh(root, B.boxm(Vector3(0.025, 0.95, 0.025)), Vector3(r.x, py + 0.5, r.y), lk.kulmaparvekkeet)
						_seg_box(root, q - dir * 0.95, q + dir * 0.95, py + 0.95, py + 1.0, 0.05, lk.kulmaparvekkeet, false)


## "paaty": {"katu", "risti", "ikkuna", "piippu"}: harjakattoisen talon kadun puoleiseen päätyyn valkoinen risti harjalle,
## päätykolmioon pieni pystyikkuna ja vastakkaiseen päähän tiilipiippu harjalle (Lähetyskoti, Commons 2021).
## Harjan korkeus = räystäs (top) + "rise".
func _paaty(root: Node3D, bi: Dictionary, lk: Dictionary, spec: Dictionary) -> void:
	var pts: PackedVector2Array = bi.pts
	var e := _edge_facing(pts, str(spec.get("katu", "")))
	if e.is_empty():
		return
	var m: Vector2 = e[0]
	var out: Vector2 = e[1]
	var yaw := rad_to_deg(atan2(out.x, out.y))
	var top: float = bi.top
	var ridge := top + float(lk.get("rise", 3.0))
	var white := Color(0.95, 0.95, 0.93)
	if bool(spec.get("risti", false)):
		var q := m + out * 0.1
		B.mesh(root, B.boxm(Vector3(0.12, 1.7, 0.12)), Vector3(q.x, ridge + 0.85, q.y), white, Vector3(0, yaw, 0))
		B.mesh(root, B.boxm(Vector3(0.85, 0.12, 0.12)), Vector3(q.x, ridge + 1.2, q.y), white, Vector3(0, yaw, 0))
	if bool(spec.get("ikkuna", false)):
		var q := m + out * 0.06
		var fr: Color = FRAME_COLS[int(lk.get("frame", 0))]
		B.mesh(root, B.boxm(Vector3(0.7, 1.3, 0.06)), Vector3(q.x, top + 1.6, q.y), fr, Vector3(0, yaw, 0))
		var g := q + out * 0.02
		B.mesh(root, B.boxm(Vector3(0.5, 1.1, 0.06)), Vector3(g.x, top + 1.6, g.y), Color(0.1, 0.14, 0.2), Vector3(0, yaw, 0))
		B.mesh(root, B.boxm(Vector3(0.04, 1.1, 0.07)), Vector3(g.x, top + 1.6, g.y), white, Vector3(0, yaw, 0))
	if bool(spec.get("piippu", false)):
		# Takapää: kauimmainen polygonin piste etusuunnassa, piippu 2,5 m sisään harjalinjalle.
		var far := INF
		for p in pts:
			far = minf(far, (p - m).dot(out))
		var q := m + out * (far + 2.5)
		var bc := Color(0.6, 0.3, 0.22)
		var ry := roof_y(q, ridge)
		B.mesh(root, B.boxm(Vector3(0.6, 2.4, 0.6)), Vector3(q.x, ry - 0.6, q.y), bc)
		B.mesh(root, B.boxm(Vector3(0.75, 0.15, 0.75)), Vector3(q.x, ry + 0.6, q.y), bc.darkened(0.2))


## "isot_kaaret": {"seina": seinän keskipiste, "n", "col"}: seinän alakertaan n isoa kaari-ikkunaa (2,4 m leveä,
## suora osa 1,6 m ja puoliympyrä), ympärillä 0,4 m levyinen kaari sokkeliin asti (Wanha Kerho, Commons 2021).
func _isot_kaaret(root: Node3D, bi: Dictionary, spec: Dictionary) -> void:
	var pts: PackedVector2Array = bi.pts
	var target: Vector2 = spec.seina
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if target.distance_to((a + b) / 2.0) > 1.5:
			continue
		var L := a.distance_to(b)
		var dir := (b - a) / L
		var out := dir.orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
			out = -out
		var yaw := rad_to_deg(atan2(out.x, out.y))
		var ax := Vector3(dir.x, 0, dir.y)
		var ay := Vector3(out.x, 0, out.y)
		var cb := Basis(ax, ay, ax.cross(ay))
		var n := int(spec.get("n", 2))
		var col: Color = spec.get("col", Color(0.72, 0.55, 0.22))
		var R := 1.2
		var y0: float = bi.y0
		var rh := 1.6  # suoran osan korkeus: kaaren laki lähelle välipohjan listaa kuten kuvassa
		var yb := maxf(y0, maxf(h(a.x, a.y), h(b.x, b.y)) + 0.6) + 0.1  # sokkelin yläpinta rinteessä (_build_details)
		var ys := yb + rh  # jousiviiva: suoran osan yläreuna
		for k in n:
			var q := a + dir * (L * (k + 0.5) / n)
			var p1 := q + out * 0.17
			B.mesh(root, B.boxm(Vector3(2.0 * R + 0.8, ys - yb + 0.05, 0.08)), Vector3(p1.x, (yb - 0.05 + ys) / 2.0, p1.y), col, Vector3(0, yaw, 0))
			var d1 := B.mesh(root, B.cyl(R + 0.4, R + 0.4, 0.08, 28), Vector3(p1.x, ys, p1.y), col)
			d1.basis = cb
			var p2 := q + out * 0.22
			var glass := Color(0.12, 0.16, 0.22)
			B.mesh(root, B.boxm(Vector3(2.0 * R, rh, 0.06)), Vector3(p2.x, ys - rh / 2.0, p2.y), glass, Vector3(0, yaw, 0))
			var d2 := B.mesh(root, B.cyl(R, R, 0.06, 28), Vector3(p2.x, ys, p2.y), glass)
			d2.basis = cb
			# Valkoiset puitteet: kehys, poikkipuu jousiviivalla ja kolme pystypuuta.
			var p3 := q + out * 0.27
			var white := Color(0.95, 0.95, 0.93)
			B.mesh(root, B.boxm(Vector3(2.0 * R + 0.1, 0.1, 0.05)), Vector3(p3.x, ys, p3.y), white, Vector3(0, yaw, 0))
			B.mesh(root, B.boxm(Vector3(2.0 * R + 0.3, 0.12, 0.25)), Vector3(p3.x, ys - rh - 0.05, p3.y) + ay * 0.05, white, Vector3(0, yaw, 0))
			for side: float in [-R, R]:
				var r := p3 + dir * side
				B.mesh(root, B.boxm(Vector3(0.1, rh, 0.05)), Vector3(r.x, ys - rh / 2.0, r.y), white, Vector3(0, yaw, 0))
			for t: float in [-0.6, 0.0, 0.6]:
				var r := p3 + dir * t
				var hh := sqrt(R * R - t * t)
				B.mesh(root, B.boxm(Vector3(0.07, rh + hh, 0.05)), Vector3(r.x, ys - rh + (rh + hh) / 2.0, r.y), white, Vector3(0, yaw, 0))
			for j in 13:
				var ang := PI * j / 12.0
				# Paikka lasketaan kyltin omissa akseleissa, jotta kiertokulma ja paikka eivät peilaudu.
				var rb := Basis(Vector3.UP, deg_to_rad(yaw))
				var seg := B.mesh(root, B.boxm(Vector3(0.32, 0.08, 0.05)), Vector3(p3.x, ys, p3.y) + rb * (Vector3(cos(ang), sin(ang), 0) * (R - 0.04)), white)
				seg.basis = rb * Basis(Vector3(0, 0, 1), ang + PI / 2.0)


## "pyoreat": väri. Joka toisen ikkunavälin kohdalle alimpaan kerrokseen tumma pystypaneeli (pystyrimoin), jonka
## keskellä pyöreä ikkuna valkoisella kehällä ja ristikolla (Hotelli Kajaani, Commons 2014).
func _pyoreat(root: Node3D, bi: Dictionary, col: Color) -> void:
	var pts: PackedVector2Array = bi.pts
	var win: Vector2 = bi.win
	var y0: float = bi.y0
	var storey: float = bi.storey
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var L := a.distance_to(b)
		var dir := (b - a) / L
		var out := dir.orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
			out = -out
		var n := int(L / ((1.4 + 1.3 * win.x) * float(bi.gap)))
		if n < 3:
			continue
		var yaw := rad_to_deg(atan2(out.x, out.y))
		var ax := Vector3(dir.x, 0, dir.y)
		var ay := Vector3(out.x, 0, out.y)
		for k in range(1, n):
			if k % 2 == 0:
				continue
			var q := a + dir * (L * k / n)
			if q.distance_to(bi.door) < 2.5:
				continue
			var pw := minf(1.3, L / n * 0.5)
			var py0 := y0 - 0.2
			var py1 := y0 + storey - 0.2
			var pq := q + out * 0.07
			B.mesh(root, B.boxm(Vector3(pw, py1 - py0, 0.1)), Vector3(pq.x, (py0 + py1) / 2.0, pq.y), col, Vector3(0, yaw, 0))
			for r in int(pw / 0.16):
				var rq := pq + dir * (-pw / 2.0 + 0.08 + r * 0.16) + out * 0.055
				B.mesh(root, B.boxm(Vector3(0.03, py1 - py0, 0.02)), Vector3(rq.x, (py0 + py1) / 2.0, rq.y), col.darkened(0.3), Vector3(0, yaw, 0))
			var cy := (py0 + py1) / 2.0 + 0.1
			var cq := q + out * 0.15
			var ring := B.mesh(root, B.cyl(0.36, 0.36, 0.05, 20), Vector3(cq.x, cy, cq.y), Color(0.95, 0.94, 0.9))
			ring.basis = Basis(ax, ay, ax.cross(ay))
			var gl := B.mesh(root, B.cyl(0.27, 0.27, 0.05, 20), Vector3(cq.x, cy, cq.y) + ay * 0.02, Color(0.12, 0.14, 0.18))
			gl.basis = ring.basis
			B.mesh(root, B.boxm(Vector3(0.04, 0.54, 0.03)), Vector3(cq.x, cy, cq.y) + ay * 0.05, Color(0.95, 0.94, 0.9), Vector3(0, yaw, 0))


## Kauppakatu 1–3 (KartaView 2017): Kauppakatu 1:n ja 3:n rajalla Kauppakadun puolella valkoinen puolipyöreä
## porrastorni, kerroksen verran räystästä korkeampi, pystyikkunarivi; Kauppakatu 3:n ikkunarivien välissä sinertävät
## vaakapaneelit 2. ja 3. kerroksessa.
func _build_kauppakatu_funkis() -> void:
	var root := Node3D.new()
	root.name = "Kauppakadun funkis"
	add_child(root)
	var white := Color(0.93, 0.93, 0.9)
	if _bld_info.has(706819964):
		var bi: Dictionary = _bld_info[706819964]
		# Laser 2016 ja 2020: talojen välisessä nurkassa (-90…-89, -393) on vain 4–5 m katos, korkea 12–13 m massa
		# alkaa (-92…-89, -394,5) kohdalta. Torni sen kulmaan, katon tasalle + 0,8 m kaide (ei laserissa yli katon).
		var c := Vector2(-91.3, -395.2)
		var out := (Vector2(-128.9, -434.2) - Vector2(-91.1, -395.7)).normalized().orthogonal()
		if out.dot(Vector2(-1.0, 1.0)) < 0.0:
			out = -out
		var g := h(c.x, c.y) - 0.3
		var top := float(bi.top) + 0.8
		B.mesh(root, B.cyl(2.3, 2.3, top - g, 28), Vector3(c.x, (g + top) / 2.0, c.y), white)
		B.mesh(root, B.cyl(2.45, 2.45, 0.25, 28), Vector3(c.x, top + 0.1, c.y), Color(0.82, 0.82, 0.8))
		var y0: float = bi.y0
		var st: float = bi.storey
		for k in 4:
			var q := c + out * 2.28
			B.mesh(root, B.boxm(Vector3(0.7, st * 0.55, 0.06)), Vector3(q.x, y0 + st * (0.7 + k), q.y), Color(0.12, 0.15, 0.2),
				Vector3(0, rad_to_deg(atan2(out.x, out.y)), 0))
	if _bld_info.has(580159365):
		var bi3: Dictionary = _bld_info[580159365]
		var a3 := Vector2(-91.1, -395.7)
		var b3 := Vector2(-128.9, -434.2)
		var out3 := (b3 - a3).normalized().orthogonal()
		if out3.dot(Vector2(-1.0, 1.0)) < 0.0:
			out3 = -out3
		var y3: float = bi3.y0
		var s3: float = bi3.storey
		var blue := Color(0.5, 0.64, 0.78)
		var L3 := a3.distance_to(b3)
		var d3 := (b3 - a3) / L3
		var yaw3 := rad_to_deg(atan2(out3.x, out3.y))
		# Lasitetut parvekkeet Kauppakatu 1:n puoleisessa päässä (0–22 m), muualla siniset paneelinauhat.
		var bal := 22.0
		for lv: int in [1, 2]:
			var yb := y3 + s3 * lv - 0.15
			_seg_box(root, a3 + d3 * bal + out3 * 0.06, b3 + out3 * 0.06, yb, yb + 0.85, 0.08, blue, false)
			_seg_box(root, a3 + out3 * 0.45, a3 + d3 * bal + out3 * 0.45, yb, yb + 1.0, 0.12, blue, false)
			_seg_box(root, a3 + out3 * 0.45, a3 + d3 * bal + out3 * 0.45, yb + 1.0, yb + s3 - 0.2, 0.05, Color(0.2, 0.26, 0.32), false)
			_seg_box(root, a3 + out3 * 0.2, a3 + d3 * bal + out3 * 0.2, yb - 0.12, yb, 0.6, Color(0.8, 0.8, 0.78), false)
			for k in int(bal / 1.1) + 1:
				var q := a3 + d3 * (k * 1.1) + out3 * 0.48
				B.mesh(root, B.boxm(Vector3(0.05, s3 - 1.2, 0.05)), Vector3(q.x, yb + 1.0 + (s3 - 1.2) / 2.0, q.y), white, Vector3(0, yaw3, 0))
		# Vino sininen profiilipeltikatos näyteikkunoiden yllä koko julkisivulla: 1,2 m korkea, kallistuu ulos-alas.
		var cm := (a3 + b3) / 2.0 + out3 * 0.75
		var can := B.mesh(root, B.boxm(Vector3(L3, 1.3, 0.06)), Vector3(cm.x, y3 + 3.0, cm.y), Color(0.36, 0.5, 0.64))
		can.basis = Basis(Vector3.UP, deg_to_rad(yaw3)) * Basis(Vector3.RIGHT, deg_to_rad(-50.0))
		B.kamerakatto_verkosta(can)
		for k in int(L3 / 0.3):
			var q := a3 + d3 * (0.15 + k * 0.3) + out3 * 0.78
			var rib := B.mesh(root, B.boxm(Vector3(0.06, 1.3, 0.05)), Vector3(q.x, y3 + 3.0, q.y), Color(0.3, 0.42, 0.55))
			rib.basis = can.basis


## Pääkirjaston katot (käyttäjän kuva koillisesta, laser 2016): korkean osan (-1216) pulpettikatto 12 m -> 15 m
## lounaisseinällä, keskisalin kalteva sininen lasikatto punaisin puittein (laserin 13 m kaista) ja koillisseinän
## pohjoispäässä punakehyksinen lasilaajennus vinokatolla. Kehys: a = (-557.2, -1069.6) -> b = (-515.1, -1025.1), s pitkin,
## t sisään (laser SPLITS kuten kajaani.py).
func _kirjasto_katot(root: Node3D, gy: float) -> void:
	var red := Color(0.62, 0.14, 0.12)
	var brick := Color(0.86, 0.76, 0.55)
	# Pulpettikatto: kiila, korkea reuna lounaisseinällä.
	var lo := [Vector2(-547.2, -1021.2), Vector2(-537.7, -1011.1)]  # koillisreuna 12 m
	var hi := [Vector2(-556.3, -1012.6), Vector2(-546.9, -1002.6)]  # lounaisreuna 15 m (4 m julkisivusta, laser t 38)
	var y0 := gy + 12.0
	var y1 := gy + 15.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var A := Vector3(lo[0].x, y0, lo[0].y)
	var Bv := Vector3(lo[1].x, y0, lo[1].y)
	var C := Vector3(hi[1].x, y1, hi[1].y)
	var D := Vector3(hi[0].x, y1, hi[0].y)
	var A0 := Vector3(hi[0].x, y0, hi[0].y)
	var B0 := Vector3(hi[1].x, y0, hi[1].y)
	for tri in [[A, Bv, C], [A, C, D], [D, C, B0], [D, B0, A0], [A, D, A0], [Bv, B0, C]]:
		var nrm: Vector3 = ((tri[1] - tri[0]) as Vector3).cross(tri[2] - tri[0]).normalized()
		for v: Vector3 in tri:
			st.set_normal(nrm)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := B.mat(brick)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	root.add_child(mi)
	# Lasikatto: s 18–46, t 11–17, nousee koillissiiven puolelta 9 m -> 13 m (laser 2016 ja 2020).
	var a := Vector2(-557.2, -1069.6)
	var u := (Vector2(-515.1, -1025.1) - a).normalized()
	var n := Vector2(-u.y, u.x)
	if n.dot(Vector2(-550.0, -1034.0) - a) < 0.0:
		n = -n
	var ga := gy
	var c := a + u * 32.0 + n * 14.0
	var gl := B.mesh(root, B.boxm(Vector3(28.0, 0.08, 7.2)), Vector3(c.x, ga + 11.0, c.y), Color(0.18, 0.24, 0.5))
	var ax := Vector3(u.x, 0, u.y)
	var nz := Vector3(n.x, 0, n.y)
	var tilt := -atan2(4.0, 6.0)  # u x n = alas: negatiivinen kierto nostaa sisäreunaa
	gl.basis = Basis(ax, Vector3.UP.rotated(ax, tilt), nz.rotated(ax, tilt))
	for k in 9:
		var q := a + u * (18.0 + k * 3.5) + n * 14.0
		var fr := B.mesh(root, B.boxm(Vector3(0.12, 0.14, 7.2)), Vector3(q.x, ga + 11.05, q.y), red)
		fr.basis = gl.basis
	# Lasikaton päätykolmiot: pystylasi 11 m katolta lasin alapintaan, punainen kehys.
	for s0: float in [18.0, 46.0]:
		for j in 3:
			var tt := 13.0 + j * 1.5
			var hh := 9.0 + (tt - 11.0) * 4.0 / 6.0 - 11.0
			if hh <= 0.1:
				continue
			var q := a + u * s0 + n * tt
			B.mesh(root, B.boxm(Vector3(0.1, hh, 1.5)), Vector3(q.x, ga + 11.0 + hh / 2.0, q.y), Color(0.25, 0.3, 0.5), Vector3(0, rad_to_deg(atan2(u.x, u.y)), 0))
	# Lasilaajennus koillisseinän pohjoispäässä: s 3–11, 4 m ulos, korkeus 5,5 -> 7 m seinällä.
	var cc := a + u * 7.0 - n * 2.0
	var gc := h(cc.x, cc.y)
	var yawc := rad_to_deg(atan2(-n.x, -n.y))
	B.mesh(root, B.boxm(Vector3(8.0, 6.0, 4.0)), Vector3(cc.x, gc + 3.0, cc.y), Color(0.25, 0.18, 0.2), Vector3(0, yawc, 0))
	for k in 9:
		var q := a + u * (3.0 + k) - n * 4.05
		B.mesh(root, B.boxm(Vector3(0.08, 6.0, 0.08)), Vector3(q.x, gc + 3.0, q.y), red)
	for k in 5:
		var q := cc - n * 2.05
		B.mesh(root, B.boxm(Vector3(8.0, 0.08, 0.08)), Vector3(q.x, gc + 0.5 + k * 1.35, q.y), red, Vector3(0, yawc, 0))
	var top := B.mesh(root, B.boxm(Vector3(8.2, 0.1, 4.4)), Vector3(cc.x, gc + 6.5, cc.y), red)
	top.basis = Basis(ax, Vector3.UP.rotated(ax, -0.35), nz.rotated(ax, -0.35))


## Pääkirjaston sisäänkäynti (käyttäjän kuvat): lounaisseinällä korkean laatikon (-1216) vieressä lasinen porrashuone
## punaisin puittein, sen vieressä kaksi korkeaa poimutettua metallilieriötä ja niiden välissä kaareva katos, jonka
## otsassa KAUPUNGINKIRJASTO. Seinälinja kulkee kulmasta J (-559.2, -1009.9) luoteeseen.
func _build_kirjasto_ovi() -> void:
	var J := Vector2(-559.2, -1009.9)
	var u := (Vector2(-575.6, -1027.3) - J).normalized()  # seinää pitkin luoteeseen
	var out := Vector2(-u.y, u.x)
	if out.dot(Vector2(-1, 1)) < 0.0:
		out = -out  # lounaaseen, ulos talosta
	var yaw := rad_to_deg(atan2(out.x, out.y))
	var gy := h(J.x + out.x * 3.0, J.y + out.y * 3.0)
	var root := Node3D.new()
	root.name = "Kirjaston sisäänkäynti"
	add_child(root)
	var red := Color(0.62, 0.14, 0.12)
	var glass := Color(0.16, 0.2, 0.24)
	# Lasinen porrashuone 0,6–4,6 m kulmasta, maasta 10 m:iin.
	var gc := J + u * 2.6 + out * 0.12
	B.mesh(root, B.boxm(Vector3(4.0, 10.0, 0.1)), Vector3(gc.x, gy + 5.0, gc.y), glass, Vector3(0, yaw, 0))
	for k in 6:
		var q := J + u * (0.6 + k * 0.8) + out * 0.2
		B.mesh(root, B.boxm(Vector3(0.09, 10.0, 0.08)), Vector3(q.x, gy + 5.0, q.y), red, Vector3(0, yaw, 0))
	for k in 9:
		B.mesh(root, B.boxm(Vector3(4.0, 0.08, 0.08)), Vector3(gc.x, gy + 0.3 + k * 1.2, gc.y) + Vector3(out.x, 0, out.y) * 0.08, red, Vector3(0, yaw, 0))
	# Poimutetut metallilieriöt (pystyurat) 5,4 ja 11,6 m kulmasta, 1,1 m seinän edessä.
	var steel := Color(0.7, 0.71, 0.7)
	# Paikat ilmakuvasta 2021 (valkoiset renkaat, halkaisija n. 1,5 m).
	for sx: float in [6.8, 13.0]:
		var q := J + u * sx + out * 2.6
		var gq := h(q.x, q.y)
		var hh := 11.8 + gy - gq
		B.mesh(root, B.cyl(0.75, 0.75, hh, 24), Vector3(q.x, gq + hh / 2.0, q.y), steel)
		var runko := StaticBody3D.new()
		var lierio := CollisionShape3D.new()
		var ls := CylinderShape3D.new()
		ls.radius = 0.78
		ls.height = hh
		lierio.shape = ls
		runko.add_child(lierio)
		runko.position = Vector3(q.x, gq + hh / 2.0, q.y)
		root.add_child(runko)
		for r in 24:
			var a := TAU * r / 24.0
			var rq := q + Vector2(cos(a), sin(a)) * 0.76
			B.mesh(root, B.boxm(Vector3(0.05, hh, 0.05)), Vector3(rq.x, gq + hh / 2.0, rq.y), steel.darkened(0.25))
		B.mesh(root, B.cyl(0.8, 0.8, 0.12, 24), Vector3(q.x, gq + hh, q.y), steel.lightened(0.1))
	# Kaareva katos lieriöiden välissä: litistetty lieriö seinästä ulos 5 m (ilmakuva 2021).
	var cq := J + u * 9.9 + out * 2.6
	# Holvi lamelleista: puoliellipsi (puoliakselit 2,0 ja 1,1 m) seinän suuntaisessa pystytasossa, 5 m ulos.
	var ay := Vector3(out.x, 0, out.y)
	var rb := Basis(Vector3.UP, deg_to_rad(yaw))
	var cc := Vector3(cq.x, gy + 2.7, cq.y)
	for j in 16:
		var a0 := PI * (j + 0.5) / 16.0
		var lp := Vector3(cos(a0) * 2.0, sin(a0) * 1.1, 0.0)
		var seg := B.mesh(root, B.boxm(Vector3(0.45, 0.08, 5.0)), cc + rb * lp, Color(0.86, 0.8, 0.66))
		seg.basis = rb * Basis(Vector3(0, 0, 1), atan2(cos(a0) * 1.1, -sin(a0) * 2.0))
	B.kamerakatto(root, Vector3(4.2, 0.06, 5.0), cc, Vector3(0, deg_to_rad(yaw), 0))
	# Alapinnan reunapalkit ja valaisimet.
	for sx: float in [-2.0, 2.0]:
		B.mesh(root, B.boxm(Vector3(0.12, 0.25, 5.0)), cc + rb * Vector3(sx, 0.0, 0.0), Color(0.8, 0.74, 0.6), Vector3(0, yaw, 0))
	var sp := Node3D.new()  # katoksen otsalauta ja irtokirjaimet sen pinnassa
	root.add_child(sp)
	var nimi := Kyltit.irtokirjaimet(sp, "KAUPUNGINKIRJASTO", Color(0.35, 0.28, 0.2), 0.22, {"fontti": "funkis", "syv": 0.03, "rako": 0.0, "kisko": false})
	nimi.position.z = 0.05
	Kyltit.pohjalevy(sp, Vector2(float(nimi.get_meta("width")) + 0.4, 0.38), Color(0.86, 0.8, 0.66), Color(0.86, 0.8, 0.66))
	sp.position = Vector3(cq.x, gy + 3.3, cq.y) + ay * 2.51
	sp.rotation.y = deg_to_rad(yaw)
	_kirjasto_katot(root, gy)
	# Punaiset pariovet katoksen alla.
	var dq := J + u * 9.9 + out * 0.1
	var eq := J + u * 9.9 + out * 3.0  # katoksen alla oven edessä (main.gd _enter_kirjasto, #58)
	spots["kirjasto"] = [Vector3(eq.x, h(eq.x, eq.y), eq.y), "[E] Pääkirjasto: lainaus, hyllyt ja kotiseutuosasto", 2.6]
	B.mesh(root, B.boxm(Vector3(2.4, 2.4, 0.08)), Vector3(dq.x, gy + 1.2, dq.y), red, Vector3(0, yaw, 0))
	B.mesh(root, B.boxm(Vector3(2.1, 2.1, 0.09)), Vector3(dq.x, gy + 1.1, dq.y), glass, Vector3(0, yaw, 0))


## Pitkä Taneli (pubi 1968–2019, Kauppakatu 21:n korttelin kaksikerroksinen liiketalo 232773030 Linnankadun varrella; käyttäjä: Linnankadulla ja terassi
## jo 90-luvulla). Commons Pub_Pitka_Taneli_in_Kajaani.JPG: katutasossa lasiseinä, sen yllä tumma pystyprofiilipelti
## noin kerroksen korkuisena, musta markiisi, karhunpääkyltti ja pyöreät Sandels-kiekot, edessä puulattiaterassi
## metallikaitein, pöydät ja tuolit. Leveys ja paikka seinällä ovat arvio (seinän keskellä).
func _build_pitka_taneli() -> void:
	if not _bld_info.has(232773030):
		return
	var bi: Dictionary = _bld_info[232773030]
	var pts: PackedVector2Array = bi.pts
	var e := _edge_facing(pts, "Linnankatu")
	if e.is_empty():
		return
	var m: Vector2 = e[0]
	var out: Vector2 = e[1]
	var al := out.orthogonal()
	var gy := h(m.x + out.x * 2.0, m.y + out.y * 2.0)
	var yaw := rad_to_deg(atan2(out.x, out.y))
	var w := minf(12.0, float(e[2]) - 2.0)
	var ptop := minf(gy + 6.6, float(bi.top) - 0.3)
	var root := Node3D.new()
	root.name = "Pitkä Taneli"
	add_child(root)
	var dark := Color(0.16, 0.15, 0.14)
	# Talon omat ikkunalaudat ulottuvat n. 0,2 m seinästä: julkisivu 0,3 m ulommas, jotta ne jäävät pellin taakse.
	var f := m + out * 0.3
	_seg_box(root, f - al * (w / 2.0) - out * 0.3, f - al * (w / 2.0), gy, ptop, 0.1, dark, false)
	_seg_box(root, f + al * (w / 2.0) - out * 0.3, f + al * (w / 2.0), gy, ptop, 0.1, dark, false)
	# Lasiseinä karmeineen: lasin takana lämmin valaistu sali (kuvassa ruskea sisus), ovi tummempana.
	_seg_box(root, f - al * (w / 2.0), f + al * (w / 2.0), gy + 0.3, gy + 3.0, 0.06, Color(0.42, 0.3, 0.2), false)
	# Kamera ei jää lasiseinän ja talon rungon väliin (0,3 m).
	B.kamerakatto(root, Vector3(w, ptop - gy, 0.1), Vector3(f.x, (gy + ptop) / 2.0, f.y), Vector3(0, deg_to_rad(yaw), 0))
	var door_q := f + al * (w * 0.5 / 6.0) + out * 0.03  # sama kohta kuin etukaiteen aukko (gap)
	B.mesh(root, B.boxm(Vector3(1.0, 2.2, 0.04)), Vector3(door_q.x, gy + 1.4, door_q.y), Color(0.2, 0.17, 0.14), Vector3(0, yaw, 0))
	# Pelin Kajaanin baari (taneli_interior.gd): E oven edessä terassin aukossa vie sisälle (main.gd _kajaani_baari).
	var at := door_q + out * 1.3
	spots["taneli"] = [Vector3(at.x, h(at.x, at.y), at.y), "[E] Pitkä Taneli: pubi, karaoke ja visa", 2.0]
	for k in 7:
		var q := f - al * (w / 2.0) + al * (w * k / 6.0) + out * 0.04
		B.mesh(root, B.boxm(Vector3(0.1, 2.8, 0.1)), Vector3(q.x, gy + 1.65, q.y), dark, Vector3(0, yaw, 0))
	_seg_box(root, f - al * (w / 2.0), f + al * (w / 2.0), gy, gy + 0.3, 0.14, dark, false)
	# Tumma pystyprofiilipelti lasiseinän yllä.
	_seg_box(root, f - al * (w / 2.0), f + al * (w / 2.0), gy + 3.0, ptop, 0.08, dark, false)
	for k in int(w / 0.22):
		var q := f - al * (w / 2.0) + al * (0.11 + k * 0.22) + out * 0.05
		B.mesh(root, B.boxm(Vector3(0.05, ptop - gy - 3.0, 0.04)), Vector3(q.x, (gy + 3.0 + ptop) / 2.0, q.y), Color(0.24, 0.22, 0.2), Vector3(0, yaw, 0))
	# Musta markiisi kaltevana.
	var aw := B.mesh(root, B.boxm(Vector3(w - 1.0, 0.06, 1.6)), Vector3(f.x, gy + 3.05, f.y) + Vector3(out.x, 0, out.y) * 0.75, Color(0.08, 0.08, 0.09))
	aw.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(25.0))
	B.kamerakatto_verkosta(aw)
	# Markiisin otsa (kappa) ulkoreunassa, jotta markiisi erottuu kadulta.
	var vq := f + out * 1.48
	B.mesh(root, B.boxm(Vector3(w - 1.0, 0.3, 0.04)), Vector3(vq.x, gy + 2.58, vq.y), Color(0.08, 0.08, 0.09), Vector3(0, yaw, 0))
	# Nimikyltti markiisin otsaan, karhunpää ja Sandels-kiekot.
	var nm := Kyltit.valolaatikko(root, "Pitkä Taneli", Color(0.1, 0.09, 0.08), Color(0.93, 0.72, 0.3), {"font": 72, "fontti": "cooper", "syv": 0.14, "kehys": Color(0.2, 0.19, 0.18)})
	nm.position = Vector3(f.x, gy + 3.75, f.y) + Vector3(out.x, 0, out.y) * 0.04
	nm.rotation.y = deg_to_rad(yaw)
	var bear := Kyltit.karhukyltti(root, 0.46)
	bear.position = Vector3(f.x, minf(gy + 5.6, ptop - 0.6), f.y) + Vector3(out.x, 0, out.y) * 0.1
	bear.rotation.y = deg_to_rad(yaw)
	for sx: float in [-w / 2.0 + 0.6, w / 2.0 + 0.4]:
		var q := f + al * sx + out * 0.55
		var disc := Kyltit.kiekko(root, "Sandels", 0.42, Color(0.92, 0.88, 0.74), Color(0.45, 0.3, 0.12), Color(0.2, 0.15, 0.1), {"font": 38, "fontti": "antiikva"})
		disc.position = Vector3(q.x, gy + 3.9, q.y)
		disc.rotation.y = atan2(al.x, al.y)
		B.mesh(root, B.boxm(Vector3(0.04, 0.04, 0.16)), Vector3(q.x, gy + 3.9, q.y) - Vector3(out.x, 0, out.y) * 0.48, Color(0.2, 0.19, 0.18), Vector3(0, yaw, 0))  # varsi seinään
	# Terassi: puulattia 3,6 m syvä, metallikaide, pöydät ja tuolit.
	var tc := f + out * 2.0
	_seg_box(root, tc - al * (w / 2.0), tc + al * (w / 2.0), gy, gy + 0.18, 3.6, Color(0.42, 0.33, 0.24))
	var rail := Color(0.2, 0.21, 0.22)
	var rp := [f + out * 3.8 - al * (w / 2.0), f + out * 3.8 + al * (w / 2.0)]
	_seg_box(root, f + out * 0.2 - al * (w / 2.0), rp[0], gy + 1.0, gy + 1.05, 0.05, rail, false)
	_seg_box(root, f + out * 0.2 + al * (w / 2.0), rp[1], gy + 1.0, gy + 1.05, 0.05, rail, false)
	# Etukaiteessa 1,2 m aukko oven kohdalla (pelaaja kulkee terassin läpi ovelle; aukon paikka arvio).
	var gap := w * 0.5 / 6.0
	_luiska(root, f + out * 3.8 + al * gap, out, gy + 0.18, 1.2)
	var body := StaticBody3D.new()
	root.add_child(body)
	for part: Vector2 in [Vector2(-w / 2.0, gap - 0.6), Vector2(gap + 0.6, w / 2.0)]:
		var a0: Vector2 = f + out * 3.8 + al * part.x
		var a1: Vector2 = f + out * 3.8 + al * part.y
		_seg_box(root, a0, a1, gy + 1.0, gy + 1.05, 0.05, rail, false)
		for k in int((part.y - part.x) / 0.25) + 1:
			var q: Vector2 = a0 + al * (k * 0.25)
			B.mesh(root, B.boxm(Vector3(0.025, 0.85, 0.025)), Vector3(q.x, gy + 0.6, q.y), rail)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.1, 1.1, part.y - part.x)
		cs.shape = bs
		var rc: Vector2 = (a0 + a1) / 2.0
		cs.position = Vector3(rc.x, gy + 0.55, rc.y)
		cs.rotation.y = atan2(out.x, out.y) + PI / 2.0
		body.add_child(cs)
	for k in 4:
		var ta := -w / 2.0 + 1.3 + k * (w - 2.6) / 3.0
		if absf(ta - gap) < 1.3:
			continue  # kulkuväylä ovelle
		var q := f + out * 2.2 + al * ta
		B.mesh(root, B.cyl(0.4, 0.4, 0.04, 14), Vector3(q.x, gy + 0.92, q.y), Color(0.3, 0.3, 0.3))
		B.mesh(root, B.cyl(0.04, 0.04, 0.72, 6), Vector3(q.x, gy + 0.54, q.y), Color(0.25, 0.25, 0.25))
		for side: float in [-0.65, 0.65]:
			var c := q + al * side
			B.mesh(root, B.boxm(Vector3(0.42, 0.05, 0.42)), Vector3(c.x, gy + 0.62, c.y), Color(0.75, 0.45, 0.25), Vector3(0, yaw, 0))
			var bk := c + al * (0.2 * signf(side))
			B.mesh(root, B.boxm(Vector3(0.42, 0.45, 0.04)), Vector3(bk.x, gy + 0.86, bk.y), Color(0.75, 0.45, 0.25), Vector3(0, rad_to_deg(atan2(al.x, al.y)), 0))


## Puinen luiska kadulta korokkeen reunalle: kävelijä (on_foot.gd, kapseli 0,3 m) ei nouse yli noin 9 cm:n pystyreunaa.
## q = korokkeen reuna kulkuaukon keskellä, out = kadulle päin, y1 = korokkeen pinta, w = leveys.
func _luiska(parent: Node3D, q: Vector2, out: Vector2, y1: float, w: float, l := 0.9) -> void:
	var e := q + out * l
	var a := Vector3(q.x, y1, q.y)
	var b := Vector3(e.x, h(e.x, e.y) - 0.02, e.y)
	var z := (b - a).normalized()
	var x := Vector3.UP.cross(z).normalized()
	var bs := Basis(x, z.cross(x), z)
	var puu := Color(0.5, 0.4, 0.29)
	var lev := B.box(parent, Vector3(w, 0.05, a.distance_to(b)), Vector3.ZERO, puu)
	lev.transform = Transform3D(bs, (a + b) / 2.0 - bs.y * 0.025)
	for k in 4:  # liukuesterimat
		var r := B.mesh(parent, B.boxm(Vector3(w - 0.1, 0.012, 0.035)), Vector3.ZERO, puu.darkened(0.35))
		r.transform = Transform3D(bs, a.lerp(b, 0.16 + k * 0.22) + bs.y * 0.006)


## Kauppakatu 17:n pyöristetty kulma (Kauppakadun ja Kirkkokadun pohjoiskulma, OSM-solmu (-386,5, -793,3)): 2. kerroksessa
## kulman kiertävä kaareva lasierkkeri valkoisin listoin, sen yllä kolmessa kerroksessa kaarevat umpikaiteiset parvekkeet
## (valkoinen rappaus, laatta ja kaide), ylimmässä kerroksessa pieni parveke. Kaari puoliympyrää laajempi kulman
## ulkopuolelle; keskipiste kulmasta sisään puolittajaa pitkin (käyttäjän kuva ja Kajaani_Kauppakatu.jpg 2017).
func _build_hynninen() -> void:
	if not _bld_info.has(37901307):
		return
	var bi: Dictionary = _bld_info[37901307]
	var pts: PackedVector2Array = bi.pts
	# Kulma Kauppakadun ja Kirkkokadun risteyksessä (kuvat 2014 ja 2017), sama kuin BUILDING_LOOKS-rivin "viisto".
	var corner: Vector2 = (BUILDING_LOOKS[37901307].viisto as Dictionary).kulma
	var cen := Vector2.ZERO
	for q in pts:
		cen += q
	cen /= pts.size()
	var inward := (cen - corner).normalized()
	var r := 2.4
	var c := corner + inward * 1.6
	var face := atan2(-inward.y, -inward.x)  # kaaren keskisuunta ulospäin
	var y0: float = bi.y0
	var st: float = bi.storey
	var nlev: int = int(BUILDING_LOOKS[37901307].levels)  # kuvat 2014 ja 2017: liikekerros, erkkeri ja kaksi parvekekerrosta
	var white := Color(0.93, 0.93, 0.9)
	var root := Node3D.new()
	root.name = "Kauppakatu 17 kulma"
	add_child(root)
	var seg := 14
	var span := deg_to_rad(200.0)
	for k in seg:
		var a0 := face - span / 2.0 + span * k / seg
		var a1 := face - span / 2.0 + span * (k + 1) / seg
		var p0 := c + Vector2(cos(a0), sin(a0)) * r
		var p1 := c + Vector2(cos(a1), sin(a1)) * r
		# Erkkeri 2. kerroksessa: lasi, ala- ja ylälistat.
		var ey := y0 + st
		_seg_box(root, p0, p1, ey + 0.15, ey + st - 0.35, 0.08, Color(0.12, 0.15, 0.19), false)
		_seg_box(root, p0, p1, ey - 0.05, ey + 0.15, 0.22, white, false)
		_seg_box(root, p0, p1, ey + st - 0.35, ey + st, 0.22, white, false)
		# Parvekkeet erkkerin yläpuolisissa kerroksissa (4-kerroksisessa talossa 3. ja 4.): laatta ja 1,1 m umpikaide.
		for lv: int in range(2, nlev):
			var by := y0 + st * lv
			var rr := r + (0.0 if lv < 4 else -0.6)
			var q0 := c + Vector2(cos(a0), sin(a0)) * rr
			var q1 := c + Vector2(cos(a1), sin(a1)) * rr
			_seg_box(root, q0, q1, by - 0.1, by + 1.1, 0.2, white, false)
		if k % 2 == 0:
			B.mesh(root, B.boxm(Vector3(0.06, st - 0.5, 0.06)), Vector3(p0.x, ey + st / 2.0 - 0.1, p0.y), white)  # karmit
	# Laatat (kiekot) erkkerin ja parvekkeiden alle ja katokseksi.
	for lv: int in range(1, nlev + 1):
		var sy := y0 + st * lv - 0.12
		var disc := B.mesh(root, B.cyl(r + 0.1 if lv < 5 else r - 0.4, r + 0.1 if lv < 5 else r - 0.4, 0.2, 24), Vector3(c.x, sy, c.y), white)
		# Laatan alapinta jää varjoon ja näytti ruskealta: valkoinen rappaus heijastaa katua, joten heikko omavalo.
		var dm := B.mat(white)
		dm.emission_enabled = true
		dm.emission = white
		dm.emission_energy_multiplier = 0.35
		disc.material_override = dm


## Karolineburgin kartanon puutarhapuoli (Karolineburg_Manor_Kajaani_20210421_01.jpg): eteläseinän länsipäässä
## kaksikerroksinen avoin kuisti valkoisin pylväin ja ristikkokaitein sekä loiva kate, ja 7 m seinän edessä lohkokivinen
## tukimuuri puutarhaterassin reunana.
func _build_karolineburg() -> void:
	var bi := _bld_ids.find(828268026)
	if bi < 0:
		return
	var pts := _bld_polys[bi]
	var e := _edge_toward(pts, "S")
	if e.is_empty():
		return
	var m: Vector2 = e[0]
	var out: Vector2 = e[1]
	var ln: float = e[2]
	var along := out.orthogonal()
	if along.x > 0.0:
		along = -along  # länteen
	var base := _base_of(pts)
	var root := Node3D.new()
	root.name = "Karolineburg"
	add_child(root)
	var white := Color(0.95, 0.95, 0.92)
	var yaw := atan2(out.x, out.y)
	var c := m + along * (ln / 2.0 - 2.2) + out * 1.4
	for lv in 2:
		var y0 := base + 1.1 + lv * 3.0
		_seg_box(root, c - along * 2.0 - out * 1.4, c + along * 2.0 - out * 1.4, y0 - 0.15, y0, 2.8, Color(0.75, 0.72, 0.66))  # lattia
		for sx: float in [-1.9, -0.65, 0.65, 1.9]:
			var q := c + along * sx + out * 1.3
			B.mesh(root, B.boxm(Vector3(0.14, 3.0, 0.14)), Vector3(q.x, y0 + 1.5, q.y), white)
		# Ristikkokaide etu- ja sivureunoille.
		for k in 15:
			var q := c + along * (-1.9 + k * 0.27) + out * 1.3
			var r := B.mesh(root, B.boxm(Vector3(0.04, 0.95, 0.04)), Vector3(q.x, y0 + 0.5, q.y), white)
			r.rotation = Vector3(0, yaw, deg_to_rad(35.0 if k % 2 == 0 else -35.0))
		_seg_box(root, c - along * 2.0 + out * 1.3, c + along * 2.0 + out * 1.3, y0 + 0.95, y0 + 1.05, 0.1, white, false)
	_seg_box(root, c - along * 2.2 - out * 1.4, c + along * 2.2 - out * 1.4, base + 7.2, base + 7.4, 3.2, Color(0.42, 0.43, 0.45))  # kate
	# Tukimuuri lohkokivistä 7 m seinän edessä koko seinän mitalta.
	var wa := m - along * (ln / 2.0 + 1.0) + out * 7.0
	var wb := m + along * (ln / 2.0 + 1.0) + out * 7.0
	var wy := minf(h(wa.x, wa.y), h(wb.x, wb.y))
	_seg_box(root, wa, wb, wy - 0.4, base + 0.3, 0.9, Color(0.52, 0.51, 0.49))
	for k in int(wa.distance_to(wb) / 0.9):
		var q := wa + (wb - wa).normalized() * (0.45 + k * 0.9) + out * 0.46
		B.mesh(root, B.boxm(Vector3(0.05, base + 0.3 - wy, 0.04)), Vector3(q.x, (base + 0.3 + wy) / 2.0, q.y), Color(0.38, 0.37, 0.36))


## Karolineburgin infotaulu (#111 idea 15, karolineburg_game.gd): taulu kahdessa tolpassa kartanon pohjoispuolella
## ja E-paikka sen edessä. Paikka haetaan vapaasta maasta seinän edestä (ei talon sisään eikä veteen).
func _build_karolineburg_spot() -> void:
	var bi := _bld_ids.find(828268026)
	if bi < 0:
		return
	var e := _edge_toward(_bld_polys[bi], "N")
	if e.is_empty():
		return
	var m: Vector2 = e[0]
	var out: Vector2 = e[1]
	var along := out.orthogonal()
	var sp := Vector2.INF
	for d: float in [3.0, 4.0, 5.0]:  # lähellä seinää pihan puolella, ei tien reunassa; sivussa ovesta
		for a: float in [4.0, -4.0, 6.0, -6.0, 0.0]:
			var q := m + out * d + along * a
			if sp == Vector2.INF and _no_building(q, 1.4) and _no_building(q + out * 1.5, 0.8) and not is_water(q.x, q.y):
				sp = q
	if sp == Vector2.INF:
		return
	var gy := h(sp.x, sp.y)
	var wood := Color(0.3, 0.2, 0.12)
	for sx: float in [-0.62, 0.62]:
		var q := sp + along * sx
		B.mesh(self, B.boxm(Vector3(0.08, 2.35, 0.08)), Vector3(q.x, h(q.x, q.y) + 1.175, q.y), wood, Vector3(0, rad_to_deg(atan2(out.x, out.y)), 0))
	var plate := B.sign_plate(self, "KAROLINEBURG\nKainuun ainoa kartano, 1836\nKerrotaan, että isännän pöydässä\nistui myös tohtori Lönnrot", Color(0.95, 0.92, 0.82), Color(0.15, 0.12, 0.1),
		0.3, 44, Color(0.3, 0.2, 0.12), "antiikva", {"laji": Kyltit.PUU, "otsikko": true, "yksi": true})
	Kyltit.skaalaa(plate, 0.8 / float(plate.get_meta("height")))
	# Taulu pylväiden edessä kävelijän pään yläpuolella (1,45–2,25 m), jotta teksti näkyy seuraavasta kamerasta.
	plate.position = Vector3(sp.x, gy + 1.85, sp.y) + Vector3(out.x, 0, out.y) * 0.06
	plate.rotation.y = atan2(out.x, out.y)
	var ssp := sp + out * 1.8
	spots["karolineburg"] = [Vector3(ssp.x, h(ssp.x, ssp.y), ssp.y), "[E] Karolineburg: kuvittele kartanon illalliset", 2.6]
	karolineburg_yaw = atan2(out.x, out.y)  # kävelijä kasvot tauluun ja kartanoon päin (etusuunta = -out)


## Penkkarit Kauppakadulla (#111 idea 11, penkkarit_game.gd): Kajaanin lyseon (-191, Urho Kekkosen katu 1) koillisseinän
## edessä Väinämöisenkadun puolella koulun nimikyltti tolpissa ja sen alla abien ilmoitus (keksitty). Lyseo oli
## 1995 alkaen "Kajaanin lyseon yläaste ja lukio" (ennen Vuohengin lukio). E-paikka kyltin edessä, kävelijä kasvot kylttiin.
func _build_penkkarit_spot() -> void:
	var bi := _bld_ids.find(-191)
	if bi < 0:
		return
	var e := _edge_toward(_bld_polys[bi], "NE")
	if e.is_empty():
		return
	var m: Vector2 = e[0]
	var out: Vector2 = e[1]
	var along := out.orthogonal()
	var sp := Vector2.INF
	for d: float in [3.0, 4.0, 5.0]:
		for a: float in [4.0, -4.0, 6.0, -6.0, 0.0]:
			var q := m + out * d + along * a
			if sp == Vector2.INF and _no_building(q, 1.4) and _no_building(q + out * 1.5, 0.8) and not is_water(q.x, q.y):
				sp = q
	if sp == Vector2.INF:
		return
	var gy := h(sp.x, sp.y)
	var steel := Color(0.35, 0.37, 0.4)
	for sx: float in [-0.74, 0.74]:  # myös abien kyltin (1,7 m) takana
		var q := sp + along * sx
		B.mesh(self, B.boxm(Vector3(0.07, 2.35, 0.07)), Vector3(q.x, h(q.x, q.y) + 1.175, q.y), steel, Vector3(0, rad_to_deg(atan2(out.x, out.y)), 0))
	var plate := B.sign_plate(self, "KAJAANIN LYSEON\nYLÄASTE JA LUKIO", Color(0.12, 0.28, 0.55), Color(0.97, 0.97, 0.95), 0.3, 44, Color(0.97, 0.97, 0.95), "virallinen", {"yksi": true})
	Kyltit.skaalaa(plate, 0.55 / float(plate.get_meta("height")))
	plate.position = Vector3(sp.x, gy + 2.0, sp.y) + Vector3(out.x, 0, out.y) * 0.06
	plate.rotation.y = atan2(out.x, out.y)
	var note := B.sign_plate(self, "ABIT -96:\nPENKKARIT TO 15.2.\nREKKA LÄHTEE KAUPPATORILTA", Color(0.97, 0.95, 0.88), Color(0.6, 0.08, 0.08), 0.3, 44, Color(0.6, 0.08, 0.08),
		"tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0, "yksi": true})  # abien oma pahvikyltti
	Kyltit.skaalaa(note, 0.42 / float(note.get_meta("height")))
	note.position = Vector3(sp.x, gy + 1.45, sp.y) + Vector3(out.x, 0, out.y) * 0.055
	note.rotation.y = atan2(out.x, out.y)
	var ssp := sp + out * 1.8
	spots["penkkarit"] = [Vector3(ssp.x, h(ssp.x, ssp.y), ssp.y), "[E] Kajaanin lyseo: kuvittele helmikuun penkkarit", 2.6]
	penkkarit_yaw = atan2(out.x, out.y)  # kävelijä kasvot kylttiin ja kouluun päin (etusuunta = -out)


## Pohjan kulman viisto (BUILDING_LOOKS "viisto": {"kulma": lähin kulmapiste, "pituus": leikkaus kummastakin seinästä
## m}): kulmasolmu korvataan kahdella pisteellä seinillä, jolloin kulmaan tulee vino seinä (teatterin tornikulma).
func _chamfer(pts: PackedVector2Array, spec: Dictionary) -> PackedVector2Array:
	var want: Vector2 = spec.kulma
	var cut := float(spec.pituus)
	var bi := 0
	for i in pts.size():
		if pts[i].distance_to(want) < pts[bi].distance_to(want):
			bi = i
	if pts[bi].distance_to(want) > 2.0:
		return pts
	var n := pts.size()
	var c := pts[bi]
	var prev := pts[(bi - 1 + n) % n]
	var next := pts[(bi + 1) % n]
	var out := PackedVector2Array()
	for i in n:
		if i == bi:
			out.append(c + (prev - c).normalized() * cut)
			out.append(c + (next - c).normalized() * cut)
		else:
			out.append(pts[i])
	return out


## Teatterin ovien paikat seinällä: kuvan ovet (8,4 ja 19,4 m Kauppakadun julkisivun kauemmasta päästä) siirrettyinä
## lähimpään _windows-ikkunasarakkeeseen, jotta ovi on ikkunan alla kuten kuvassa.
func _teatteri_ovet(pts: PackedVector2Array) -> PackedVector2Array:
	var far := Vector2(-184.2, -467.4)
	var corner := Vector2(-213.0, -498.7)
	var fdir := (corner - far).normalized()
	var win: Vector2 = BUILDING_LOOKS[-611].win
	var cols: Array[Vector2] = []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var L := a.distance_to(b)
		if L < 3.0 or absf((b - a).normalized().dot(fdir)) < 0.97:
			continue
		if Geometry2D.get_closest_point_to_segment(a, far, corner).distance_to(a) > 1.0:
			continue
		var n := int(L / (1.4 + 1.3 * win.x))
		for w in n:
			cols.append(a + (b - a) * ((w + 0.5) / n))
	# Poikkipääty (kuisti) kahden oven välissä (KajaaniTheatre01.jpg: pääty n. 9-17,8 m, ovet sen kummallakin puolella).
	# Ennen ensimmäinen ovi napsahti 8,9 m:n sarakkeeseen päädyn sisään piiloon (pääty 8,6-17,1 m).
	var g0 := -INF
	var g1 := -INF
	var ef := _edge_facing(pts, "Kauppakatu")
	if not ef.is_empty():
		var kp: Dictionary = BUILDING_LOOKS[-611].kuisti
		var kc: Vector2 = (ef[0] as Vector2) + (ef[1] as Vector2).orthogonal() * float(kp.x)
		var kd := (kc - far).dot(fdir)
		g0 = kd - float(kp.w) / 2.0
		g1 = kd + float(kp.w) / 2.0
	var out := PackedVector2Array()
	for want: float in [8.4, 19.4]:
		var best := Vector2.INF
		for q in cols:
			var dq := q.distance_to(far)
			if dq > g0 - 0.85 and dq < g1 + 0.85:
				continue  # päädyn kohdalla: ovi jäisi sen sisään
			if best == Vector2.INF or absf(dq - want) < absf(best.distance_to(far) - want):
				best = q
		if best == Vector2.INF or absf(best.distance_to(far) - want) > 0.8:
			best = far + fdir * want  # ei sopivaa saraketta: kuvan paikka sellaisenaan
		out.append(best)
	return out


## Kaupunginteatterin koristeet ja kulmatorni (kuva Kauppakadulta): oliivinvihreät pilasterit 4,5 m välein, vaakalistat
## jalan päällä ja friisin rajoilla seinän kiertäen, poikkipäädyn harjatanko ja kulmatorni Kauppakadun ja Pohjolankadun
## kulmassa: kahdeksankulmainen runko räystään yli yhden ikkunakerroksen verran, kaartuva katto ja korkea tanko.
func _build_teatteri_torni() -> void:
	var bi := _bld_ids.find(-611)
	if bi < 0:
		return
	var pts := _bld_polys[bi]
	var lk: Dictionary = BUILDING_LOOKS[-611]
	var gmean := 0.0
	for q in pts:
		gmean += h(q.x, q.y)
	gmean /= pts.size()
	var eave := gmean + float(lk.korkeus)
	var sok := gmean + float(lk.sokkeli)
	var olive := Color(0.36, 0.38, 0.22)  # kuvassa tumma oliivinvihreä
	var wood := Color(0.66, 0.65, 0.57)  # tornin laudoitus (yksivärinen materiaali vaalenee valossa enemmän kuin julkisivu)
	var granite := Color(0.31, 0.29, 0.28)  # tumma punertavanharmaa graniittijalka (vaaleampi näytti lilalta)
	var white := Color(0.95, 0.95, 0.93)
	var root := Node3D.new()
	root.name = "Teatterin koristeet"
	add_child(root)
	var win: Vector2 = lk.win
	var storey := clampf((eave - gmean - 0.4 - float(lk.sokkeli)) / float(lk.levels), 2.4, 6.0)
	var wsy := minf(win.y, storey * 0.62 / 1.3)
	var wy0 := _base_of(pts) + 0.25 + float(lk.sokkeli)
	var wcy := wy0 + maxf(minf(1.5, storey * 0.55), 0.7 + 0.65 * wsy)  # ikkunan keskikohta kuten _windows
	var wh := 1.3 * wsy
	var ww := 1.1 * win.x
	var doors := _teatteri_ovet(pts)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var ln := a.distance_to(b)
		if ln < 1.0:
			continue
		var dir := (b - a) / ln
		var out := Vector2(dir.y, -dir.x)
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
			out = -out
		var yaw := rad_to_deg(atan2(out.x, out.y))
		# Graniittijalka seinän edessä maasta jalan yläreunaan (kuvassa selvästi tummempi kuin laudoitus). Ovien kohdalla
		# jalassa ja sen listassa on aukko (ovet ovat katutasossa jalan läpi, kuva), muuten jalka peittää oven.
		var glo := minf(h(a.x, a.y), h(b.x, b.y)) - 0.4
		var cuts: Array[Vector2] = []  # [alku, loppu] metreinä a:sta
		for dq in doors:
			var t := (dq - a).dot(dir)
			if t > 0.0 and t < ln and absf((dq - a).dot(out)) < 0.5:
				cuts.append(Vector2(t - 0.85, t + 0.85))
		var spans: Array[Vector2] = [Vector2(-0.12, ln + 0.12)]
		for cu in cuts:
			var nxt: Array[Vector2] = []
			for sp in spans:
				if cu.y <= sp.x or cu.x >= sp.y:
					nxt.append(sp)
					continue
				if cu.x > sp.x:
					nxt.append(Vector2(sp.x, cu.x))
				if cu.y < sp.y:
					nxt.append(Vector2(cu.y, sp.y))
			spans = nxt
		var oa := a + out * 0.08
		var ob := b + out * 0.08
		for sp in spans:
			_seg_box(root, a + out * 0.12 + dir * sp.x, a + out * 0.12 + dir * sp.y, glo, sok, 0.24, granite, false)
			_seg_box(root, oa + dir * maxf(sp.x, 0.0), oa + dir * minf(sp.y, ln), sok, sok + 0.18, 0.12, olive, false)
		for cu in cuts:  # aukon pielet graniitista
			for ex: float in [cu.x, cu.y]:
				var jp := a + dir * ex + out * 0.12
				_seg_box(root, jp - dir * 0.08, jp + dir * 0.08, glo, sok + 0.18, 0.3, granite, false)
		# Vaakalistat: ikkunoiden alareunassa, friisin alla ja räystäällä (jalan lista yllä).
		for band: Array in [[wcy - wh / 2.0 - 0.12, wcy - wh / 2.0], [eave - 1.25, eave - 1.07], [eave - 0.22, eave]]:
			_seg_box(root, oa, ob, band[0], band[1], 0.12, olive, false)
		# Friisin paneelit räystään alla: pystyrimat 1,1 m välein.
		var nf := maxi(1, int(ln / 1.1))
		for k in nf + 1:
			var q := oa + dir * (ln * k / nf)
			_seg_box(root, q - dir * 0.06, q + dir * 0.06, eave - 1.07, eave - 0.22, 0.12, olive, false)
		# Pilasterit 4,5 m välein jalasta friisiin.
		var npil := maxi(1, int(ln / 4.5))
		for k in npil + 1:
			var q := oa + dir * (ln * k / npil)
			_seg_box(root, q - dir * 0.2, q + dir * 0.2, sok, eave - 1.07, 0.16, olive, false)
		# Ikkunoiden koristeet samoihin sarakkeisiin kuin _windows: vihreä vuorilauta, lista yläpuolella, puolikaari
		# ikkunan alla ja yläosan ruudutus (kuva: yläruudut pieniä).
		if ln < 3.0:
			continue
		var n := int(ln / ((1.4 + 1.3 * win.x) * float(lk.get("gap", 1.0))))
		for w in n:
			var q := a + dir * (ln * (w + 0.5) / n) + out * 0.06
			var is_door := false
			for dq in doors:
				if dq.distance_to(q - out * 0.06) < 0.6:
					is_door = true
			var top := wcy + wh / 2.0
			B.mesh(root, B.boxm(Vector3(ww + 0.5, 0.16, 0.18)), Vector3(q.x, top + 0.2, q.y), olive, Vector3(0, yaw, 0))  # lista
			B.mesh(root, B.boxm(Vector3(ww + 0.3, 0.1, 0.14)), Vector3(q.x, top + 0.07, q.y), olive, Vector3(0, yaw, 0))
			if is_door:
				continue
			for sx: float in [-1.0, 1.0]:
				var sp := q + dir * sx * (ww / 2.0 + 0.08)
				B.mesh(root, B.boxm(Vector3(0.14, wh + 0.1, 0.1)), Vector3(sp.x, wcy, sp.y), olive, Vector3(0, yaw, 0))
			# Yläosan ruudutus: vaakapuite 72 %:n korkeudella ja kaksi pystypuitetta sen yläpuolella.
			var mq := q + out * 0.06
			B.mesh(root, B.boxm(Vector3(ww - 0.15, 0.06, 0.04)), Vector3(mq.x, wcy + wh * 0.22, mq.y), white, Vector3(0, yaw, 0))
			for sx: float in [-0.17, 0.17]:
				var gp := mq + dir * sx * ww
				B.mesh(root, B.boxm(Vector3(0.05, wh * 0.26, 0.04)), Vector3(gp.x, wcy + wh * 0.36, gp.y), white, Vector3(0, yaw, 0))
			B.mesh(root, B.boxm(Vector3(ww - 0.15, 0.05, 0.04)), Vector3(mq.x, wcy + wh * 0.36, mq.y), white, Vector3(0, yaw, 0))
			# Puolikaari ikkunan alla: kuusi lyhyttä lautaa kaarena jalan listasta ikkunan alalistaan.
			var r := minf(ww * 0.45, (wcy - wh / 2.0 - 0.12) - (sok + 0.18) - 0.05)
			var cy := sok + 0.18
			for k in 6:
				var t0 := PI * k / 6.0
				var t1 := PI * (k + 1) / 6.0
				var p0 := q + dir * cos(t0) * r
				var p1 := q + dir * cos(t1) * r
				B.tube(root, Vector3(p0.x, cy + sin(t0) * r, p0.y), Vector3(p1.x, cy + sin(t1) * r, p1.y), 0.05, olive)
	# Piiput ja kattolyhdyt (kuva: kuusi piippua harjan lähellä, kolmiolyhtyjä Kauppakadun lappeella).
	var far0 := Vector2(-184.2, -467.4)
	var cor0 := Vector2(-213.0, -498.7)
	var fd0 := (cor0 - far0).normalized()
	var fo0 := Vector2(fd0.y, -fd0.x)
	if Geometry2D.is_point_in_polygon((cor0 + far0) / 2.0 + fo0 * 0.3, pts):
		fo0 = -fo0
	var rise := float(lk.rise)
	var lape := float(lk.lape)
	for s0: float in [5.0, 14.0, 22.0, 30.0, 36.5]:
		var cp := far0 + fd0 * s0 - fo0 * 7.0
		if Geometry2D.is_point_in_polygon(cp, pts):
			var ry := roof_y(cp, eave + rise)  # katon todellinen korkeus (aumakaton lape voi kaventua)
			B.mesh(root, B.boxm(Vector3(0.7, 1.6, 0.9)), Vector3(cp.x, ry + 0.3, cp.y), Color(0.32, 0.33, 0.34), Vector3(0, rad_to_deg(atan2(fo0.x, fo0.y)), 0))
			B.mesh(root, B.boxm(Vector3(0.85, 0.12, 1.05)), Vector3(cp.x, ry + 1.12, cp.y), Color(0.25, 0.26, 0.27), Vector3(0, rad_to_deg(atan2(fo0.x, fo0.y)), 0))
	for s1: float in [4.0, 25.0, 33.5]:
		var inset := 2.2
		var dp := far0 + fd0 * s1 - fo0 * inset
		var ry := roof_y(dp, eave + rise * inset / lape)
		var dorm := Node3D.new()
		dorm.position = Vector3(dp.x, ry - 0.2, dp.y)
		dorm.rotation.y = atan2(fo0.x, fo0.y)
		root.add_child(dorm)
		B.mesh(dorm, B.boxm(Vector3(1.1, 0.9, 1.4)), Vector3(0, 0.45, 0), Color(0.62, 0.64, 0.65))
		B.mesh(dorm, B.boxm(Vector3(0.55, 0.45, 0.05)), Vector3(0, 0.55, 0.72), white)
		B.mesh(dorm, B.boxm(Vector3(0.42, 0.34, 0.05)), Vector3(0, 0.55, 0.74), Color(0.12, 0.14, 0.17))
		for sx: float in [-1.0, 1.0]:
			B.mesh(dorm, B.boxm(Vector3(0.85, 0.06, 1.55)), Vector3(sx * 0.3, 1.1, 0.0), Color(0.6, 0.62, 0.63), Vector3(0, 0, sx * -45.0))
	# Poikkipäädyn harjatanko (päädyn kärki: kuistin keskikohta seinän ulkopuolella, räystäs + nousu).
	# Kauppakadun ja Pohjolankadun poikkipäädyt (KajaaniTheatre01.jpg ja 02.jpg; Pohjolankadun pääty puuttui).
	for ks: Array in [["Kauppakatu", "kuisti"], ["Lönnrotinkatu", "kuisti2"]]:
		if not lk.has(ks[1]):
			continue
		var e := _edge_facing(pts, ks[0])
		if e.is_empty():
			continue
		var eo: Vector2 = e[1]
		var kp: Dictionary = lk[ks[1]]
		var c: Vector2 = (e[0] as Vector2) + eo.orthogonal() * float(kp.x) + eo * (float(kp.d) + 0.1)
		var apex := h(c.x, c.y) + float(kp.h) + float(kp.rise)
		B.mesh(root, B.cyl(0.03, 0.08, 3.2, 6), Vector3(c.x, apex + 1.5, c.y), Color(0.9, 0.9, 0.88))
		# Päädyn julkisivussa kaksi korkeaa ikkunaa (kuva) samaan korkeuteen kuin seinän ikkunat.
		var gw: Vector2 = lk.win
		var gst := clampf((eave - gmean - 0.4 - float(lk.sokkeli)) / float(lk.levels), 2.4, 6.0)
		var gsy := minf(gw.y, gst * 0.62 / 1.3)
		var gcy := _base_of(pts) + 0.25 + float(lk.sokkeli) + maxf(minf(1.5, gst * 0.55), 0.7 + 0.65 * gsy)
		for sx: float in [-1.9, 1.9]:
			var gp := c + eo.orthogonal() * sx + eo * 0.04
			B.mesh(root, B.boxm(Vector3(1.1 * gw.x, 1.3 * gsy, 0.06)), Vector3(gp.x, gcy, gp.y), Color(0.95, 0.95, 0.93), Vector3(0, rad_to_deg(atan2(eo.x, eo.y)), 0))
			B.mesh(root, B.boxm(Vector3(0.94 * gw.x, 1.14 * gsy, 0.06)), Vector3(gp.x, gcy, gp.y) + Vector3(eo.x, 0, eo.y) * 0.02, Color(0.1, 0.14, 0.2), Vector3(0, rad_to_deg(atan2(eo.x, eo.y)), 0))
		# Kolmiosainen suippokaari-ikkuna päätykolmioon ja vihreät otsalaudat päädyn reunoille (kuva).
		var gyaw := rad_to_deg(atan2(eo.x, eo.y))
		var ga := eo.orthogonal()
		for sx: float in [-0.5, 0.0, 0.5]:
			var wp := c + ga * sx + eo * 0.05
			B.mesh(root, B.boxm(Vector3(0.42, 1.3, 0.06)), Vector3(wp.x, apex - 2.3, wp.y), white, Vector3(0, gyaw, 0))
			B.mesh(root, B.boxm(Vector3(0.32, 1.15, 0.06)), Vector3(wp.x, apex - 2.33, wp.y) + Vector3(eo.x, 0, eo.y) * 0.02, Color(0.12, 0.14, 0.17), Vector3(0, gyaw, 0))
			for tip: float in [-1.0, 1.0]:  # suippokaaren kärki
				var tp := wp + ga * tip * 0.08
				B.mesh(root, B.boxm(Vector3(0.26, 0.06, 0.06)), Vector3(tp.x, apex - 1.55, tp.y), white, Vector3(0, gyaw, tip * 40.0))
		var gwid := float(kp.w)
		var gh := float(kp.rise)
		for sx: float in [-1.0, 1.0]:
			var p0 := c + ga * sx * (gwid / 2.0 + 0.3) + eo * 0.12
			var y0 := apex - gh - 0.15
			B.tube(root, Vector3(p0.x, y0, p0.y), Vector3(c.x + eo.x * 0.12, apex + 0.1, c.y + eo.y * 0.12), 0.11, olive)
		var lb := c + eo * 0.1
		_seg_box(root, lb - ga * (gwid / 2.0), lb + ga * (gwid / 2.0), apex - gh - 0.05, apex - gh + 0.15, 0.1, olive, false)
	var corner := Vector2(-213.0, -498.7)  # OSM-solmu 5491862882 (Kauppakadun ja Pohjolankadun kulma)
	# Ovet kuvan mukaan Kauppakadun julkisivulla: kahden ikkunasarakkeen kohdalla (_teatteri_ovet) katutasossa kivijalan
	# läpi valkoiset ruudutetut lasiovet muiden ikkunoiden alareunan korkeuteen, niiden yllä lyhyt ikkuna; vasemman yllä
	# peltikatos. Ikkunan mitat kuten _windows: kehys 1,1 × 1,3 kertoimilla "win" ja kerroskorkeuden mukaan.
	var far := Vector2(-184.2, -467.4)  # OSM-solmu 5491862883 (Kauppakadun julkisivun kauempi pää)
	var fdir := (corner - far).normalized()
	var fout := Vector2(fdir.y, -fdir.x)
	if Geometry2D.is_point_in_polygon((corner + far) / 2.0 + fout * 0.3, pts):
		fout = -fout
	var fyaw := atan2(fout.x, fout.y)
	var win_bot := wcy - wh / 2.0  # ikkunan mitat funktion alusta (kuten _windows)
	var win_top := wcy + wh / 2.0
	var wwid := ww
	var di := 0
	var door0 := Vector2.INF
	for dq: Vector2 in _teatteri_ovet(pts):
		if door0 == Vector2.INF:
			door0 = dq
		var dp := dq + fout * 0.1
		var dy := h(dp.x, dp.y)
		var dh := maxf(win_bot - dy, 2.4)  # kuvassa ovi on ihmistä korkeampi
		var dn := Node3D.new()
		dn.position = Vector3(dp.x, dy, dp.y)
		dn.rotation.y = fyaw
		root.add_child(dn)
		B.mesh(dn, B.boxm(Vector3(1.5, dh + 0.12, 0.14)), Vector3(0, (dh + 0.12) / 2.0, 0), white)  # karmi
		B.mesh(dn, B.boxm(Vector3(1.2, dh - 0.25, 0.05)), Vector3(0, dh / 2.0, 0.06), Color(0.11, 0.13, 0.16))  # lasi
		for k in 4:  # ruudutus: pystypuitteet ja vaakapuitteet
			B.mesh(dn, B.boxm(Vector3(0.05, dh - 0.25, 0.04)), Vector3(-0.6 + k * 0.4, dh / 2.0, 0.09), white)
		for k in 7:
			B.mesh(dn, B.boxm(Vector3(1.2, 0.05, 0.04)), Vector3(0, 0.12 + k * (dh - 0.25) / 6.0, 0.09), white)
		B.mesh(dn, B.boxm(Vector3(1.7, 0.08, 0.5)), Vector3(0, 0.04, 0.25), Color(0.5, 0.48, 0.46))  # kynnyskivi
		# Lyhyt ikkuna oven yllä muiden ikkunoiden yläreunaan asti.
		var sh := win_top - win_bot - 0.45
		B.mesh(dn, B.boxm(Vector3(wwid, sh, 0.06)), Vector3(0, dh + 0.45 + sh / 2.0, 0.0), white)
		B.mesh(dn, B.boxm(Vector3(wwid - 0.16, sh - 0.16, 0.06)), Vector3(0, dh + 0.45 + sh / 2.0, 0.02), Color(0.1, 0.14, 0.2))
		B.mesh(dn, B.boxm(Vector3(0.05, sh - 0.16, 0.05)), Vector3(0, dh + 0.45 + sh / 2.0, 0.05), white)
		if di == 0:
			B.mesh(dn, B.boxm(Vector3(1.9, 0.08, 0.95)), Vector3(0, dh + 0.2, 0.48), Color(0.62, 0.64, 0.65))  # peltikatos
			for sx: float in [-0.85, 0.85]:
				B.tube(dn, Vector3(sx, dh + 0.24, 0.9), Vector3(sx, dh + 0.95, 0.06), 0.015, Color(0.3, 0.3, 0.32))
		di += 1
	# Osoitekilpi tornin vieressä ikkunoiden alareunan tasolla: valkoinen "14" ja sen alla kadunnimikilpi (kuva).
	var ap: Vector2 = corner - fdir * 3.2 + fout * 0.02
	var num := B.sign_plate(root, "14", Color(0.97, 0.97, 0.95), Color(0.08, 0.08, 0.1), 0.22, 48, Color(0.2, 0.2, 0.22), "virallinen", {"laji": Kyltit.EMALI})
	num.position = Vector3(ap.x, h(ap.x, ap.y) + 1.98 + (float(num.get_meta("height")) + 0.31) / 2.0 + 0.02, ap.y)  # Kauppakatu-kilven (0,31 m) yläpuolelle
	num.rotation.y = fyaw
	var stn := B.sign_plate(root, "Kauppakatu", Color(0.97, 0.97, 0.95), Color(0.08, 0.08, 0.1), 0.14, 30, Color(0.2, 0.2, 0.22), "virallinen", {"laji": Kyltit.EMALI})
	stn.position = Vector3(ap.x, h(ap.x, ap.y) + 1.98, ap.y)
	stn.rotation.y = fyaw
	# Vitriini poikkipäädyn (8,6–17,1 m, 0,6 m ulkona seinästä) etupinnassa ikkunoiden alla; seinän tasossa se jäi päädyn sisään.
	var vp: Vector2 = far + fdir * 12.85 + fout * 0.72
	var vit := Node3D.new()
	vit.position = Vector3(vp.x, h(vp.x, vp.y) + 1.05, vp.y)
	vit.rotation.y = fyaw
	root.add_child(vit)
	B.mesh(vit, B.boxm(Vector3(3.1, 0.95, 0.12)), Vector3.ZERO, Color(0.45, 0.08, 0.08))
	for k in 3:
		B.mesh(vit, B.boxm(Vector3(0.85, 0.75, 0.02)), Vector3(-1.0 + k * 1.0, 0, 0.07), [Color(0.85, 0.2, 0.2), Color(0.9, 0.85, 0.75), Color(0.2, 0.2, 0.3)][k])
	# Ensi-illan juliste vitriinin yllä ja E-paikka katoksellisen oven eteen: lavatyöntekijä (#109 idea 2, teatteri_game.gd).
	var jul := B.sign_plate(vit, "ENSI-ILTA\nKAUPPANEUVOKSEN KOSINTA", Color(0.45, 0.08, 0.08), Color(1.0, 0.92, 0.7), 0.2, 34,
		Color(0.85, 0.7, 0.4))
	jul.position = Vector3(0, 0.5 + float(jul.get_meta("height")) / 2.0, 0.04)  # vitriinin yläreunan päälle
	if door0 != Vector2.INF:
		var tq := door0 + fout * 1.6
		spots["teatteri"] = [Vector3(tq.x, h(tq.x, tq.y), tq.y), "[E] Kaupunginteatteri: ensi-ilta, lavamies puuttuu (18–22)", 1.8]
		set_meta("spot_out_teatteri", Vector3(fout.x, 0, fout.y))
	var cen := Vector2.ZERO
	for q in pts:
		cen += q
	cen /= pts.size()
	# Viistetyn kulman (BUILDING_LOOKS "viisto") keskikohdan päällä; ulkonee viiston ja kummankin seinän yli (kuva).
	var tc := corner + (cen - corner).normalized() * 1.0
	# Torni kuvan mukaan (V-65): kahdeksankulmainen uloketorni viistetyn kulman yllä, ei maahan asti. Alapää päättyy
	# alaspäin suippenevaan kartiokannakkeeseen noin 2/3 seinän korkeudella; alaosa paneeleina räystään yli, yläosassa
	# kapea ikkuna joka tahkolla, ulkoneva räystäslista konsoleineen, kellomainen jyrkkä katto ja korkea ohut tanko.
	var tower := Node3D.new()
	tower.name = "Teatterin torni"
	tower.position = Vector3(tc.x, 0.0, tc.y)
	add_child(tower)
	var tr := 1.35  # rungon säde (leveys n. 2,7 m kuvan ikkunamitoista)
	var y_bot := eave - 2.3  # rungon alareuna, kannakkeen yläpinta
	var y_win := eave + 1.1  # ikkunakerroksen alareuna
	var y_top := eave + 2.9  # rungon yläreuna, räystäslista
	var roof_col := Color(0.62, 0.64, 0.65)
	var tw := Color(0.6, 0.59, 0.52)  # laudoitus tummempana kuin julkisivu (yksivärinen materiaali vaalenee valossa)
	B.mesh(tower, B.cyl(tr + 0.05, 0.08, 1.7, 8), Vector3(0, y_bot - 0.85, 0), tw)  # kartiokannake
	B.mesh(tower, B.cyl(tr + 0.12, tr + 0.12, 0.16, 8), Vector3(0, y_bot, 0), olive)
	B.mesh(tower, B.cyl(tr, tr, y_top - y_bot, 8), Vector3(0, (y_bot + y_top) / 2.0, 0), tw)
	for y: float in [y_bot + 1.1, eave + 0.15, y_win, y_top - 0.1]:
		B.mesh(tower, B.cyl(tr + 0.06, tr + 0.06, 0.14, 8), Vector3(0, y, 0), olive)
	for k in 8:
		var an := TAU * (k + 0.5) / 8.0  # tahkon keskikohta
		var dv := Vector3(sin(an), 0, cos(an))
		var fr := tr * cos(PI / 8.0)  # tahkon etäisyys keskeltä
		# Nurkkalauta tahkojen välissä koko rungon korkeudelta.
		var ca := an + PI / 8.0
		var nl := B.mesh(tower, B.boxm(Vector3(0.14, y_top - y_bot, 0.08)), Vector3(sin(ca), 0, cos(ca)) * (tr - 0.02) + Vector3(0, (y_bot + y_top) / 2.0, 0), olive)
		nl.rotation.y = ca
		# Alaosan paneeli (kehys) ja ikkuna yläosassa.
		var pn := B.mesh(tower, B.boxm(Vector3(0.62, 0.9, 0.04)), dv * (fr + 0.02) + Vector3(0, eave - 0.6, 0), olive)
		pn.rotation.y = an
		var pi2 := B.mesh(tower, B.boxm(Vector3(0.5, 0.78, 0.04)), dv * (fr + 0.03) + Vector3(0, eave - 0.6, 0), tw)
		pi2.rotation.y = an
		var wc := (y_win + y_top) / 2.0
		var wf := B.mesh(tower, B.boxm(Vector3(0.5, 1.3, 0.05)), dv * (fr + 0.02) + Vector3(0, wc, 0), Color(0.95, 0.95, 0.93))
		wf.rotation.y = an
		var wg := B.mesh(tower, B.boxm(Vector3(0.36, 1.15, 0.05)), dv * (fr + 0.04) + Vector3(0, wc, 0), Color(0.11, 0.13, 0.16))
		wg.rotation.y = an
		# Räystään konsoli nurkassa.
		var br := B.mesh(tower, B.boxm(Vector3(0.12, 0.35, 0.4)), Vector3(sin(ca), 0, cos(ca)) * (tr + 0.15) + Vector3(0, y_top - 0.15, 0), olive)
		br.rotation.y = ca
	B.mesh(tower, B.cyl(tr + 0.45, tr + 0.3, 0.2, 8), Vector3(0, y_top + 0.1, 0), olive)  # räystäslista
	# Kellomainen katto: leveä loiva alaosa ja jyrkkä yläosa, tanko.
	B.mesh(tower, B.cyl(tr - 0.05, tr + 0.5, 0.45, 8), Vector3(0, y_top + 0.42, 0), roof_col)
	B.mesh(tower, B.cyl(0.08, tr - 0.05, 2.4, 8), Vector3(0, y_top + 1.85, 0), roof_col)
	B.mesh(tower, B.cyl(0.03, 0.06, 4.5, 6), Vector3(0, y_top + 5.2, 0), Color(0.92, 0.92, 0.9))


## Liikuntapuisto (Lönnrotinkatu) 90-luvun asussa: Kajaanin 1987 ilmakuvassa (WMS "Ilmakuva 1987") aidattu noin
## 125 x 200 m alue, jolla yksi kenttä soikeine juoksuratoineen ja katsomo länsilaidalla (kartan talo 706889996,
## Lönnrotinkatu 1c). Leivottu maankäyttö on nykyisen OSM:n mukaan soraa (Keskuskenttä ja eteläosan tekonurmi, joka on
## myöhempi), joten alueen päälle piirretään nurmi, rata ja viivat. Kentän keskipiste 1987 kuvan keskiympyrästä (WMS-
## pikseli -> TM35 -> kehys), pituusakselin suunta OSM:n Keskuskentän ja stadionin reunoista (85,3° = 4,7° kallellaan,
## eteläpää itään). Arvauksia (ks. issue #51, V-143): pinta nurmi, rata hiekkaa (1987 kuvassa vaalea), 4 rataa,
## kenttä 100 x 64 m; Hakan kotiottelut pelattiin tällä kentällä.
const LP_C := Vector2(-536.0, -68.0)  # kentän keskipiste
const LP_U := Vector2(0.0817, 0.9967)  # pituusakseli etelään (+z); LP_U.orthogonal() = itään
const LP_KENTTA := Vector2(64.0, 100.0)  # leveys, pituus
const LP_SADE := 36.5  # radan sisäreunan kaarisäde (400 m rata: suora 84,39 m)
const LP_SUORA := 84.39
const LP_RADAT := 4
const LP_RATA_L := 1.22
const LP_NURMI := Rect2(-58.0, -100.0, 118.0, 228.0)  # aidattu alue ja eteläpään 1987 nurmikaista kehyksessä (v, u)


## Kehyksen piste (v itään, u etelään) kartan tasoon.
func _lp(v: float, u: float) -> Vector2:
	return LP_C + LP_U.orthogonal() * v + LP_U * u


## Radan reunaviiva säteellä r (suljettu, suorat pituusakselin suuntaisina, kaaret päissä).
func _lp_soikio(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var hs := LP_SUORA / 2.0
	for k in 25:  # eteläkaari: itäsivulta länteen
		var a := PI * k / 24.0
		out.append(_lp(r * cos(a), hs + r * sin(a)))
	for k in 25:  # pohjoiskaari: länsisivulta itään
		var a := PI + PI * k / 24.0
		out.append(_lp(r * cos(a), -hs + r * sin(a)))
	out.append(out[0])
	return out


## Pinta liikuntapuistossa ("" = ei puiston pintaa): rata soraa, muu aidattu alue nurmea.
func _lp_surface(p: Vector2) -> String:
	var d := p - LP_C
	var v := d.dot(LP_U.orthogonal())
	var u := d.dot(LP_U)
	if not LP_NURMI.has_point(Vector2(v, u)):
		return ""
	var uc := clampf(u, -LP_SUORA / 2.0, LP_SUORA / 2.0)
	var r := Vector2(v, u - uc).length()
	if r > LP_SADE - 0.1 and r < LP_SADE + LP_RADAT * LP_RATA_L + 0.3:
		return "gravel"
	return "grass"


func _build_liikuntapuisto() -> void:
	var root := Node3D.new()
	root.name = "Liikuntapuisto"
	add_child(root)
	# Nurmi koko aidatulle alueelle, rata sen päälle ja valkoiset viivat ylimmäksi.
	var n := LP_NURMI
	_poly_surface(_strip("nurmi"), PackedVector2Array([_lp(n.position.x, n.position.y), _lp(n.end.x, n.position.y),
		_lp(n.end.x, n.end.y), _lp(n.position.x, n.end.y)]), 0.08)
	var rw := LP_RADAT * LP_RATA_L
	_ribbon(_strip("rata"), _lp_soikio(LP_SADE + rw / 2.0), rw / 2.0 + 0.15, 0.1)
	for k in LP_RADAT + 1:
		_ribbon(_strip("dash"), _lp_soikio(LP_SADE + k * LP_RATA_L), 0.04, 0.115)
	# Jalkapallokenttä (sivut 64 m, päädyt 100 m): rajat, keskiviiva ja -ympyrä, rangaistus- ja maalialueet, pisteet.
	var w := LP_KENTTA.x / 2.0
	var l := LP_KENTTA.y / 2.0
	var lines: Array[PackedVector2Array] = [
		PackedVector2Array([_lp(-w, -l), _lp(w, -l), _lp(w, l), _lp(-w, l), _lp(-w, -l)]),
		PackedVector2Array([_lp(-w, 0.0), _lp(w, 0.0)])]
	for s: float in [-1.0, 1.0]:
		for box: Vector2 in [Vector2(20.16, 16.5), Vector2(9.16, 5.5)]:
			lines.append(PackedVector2Array([_lp(-box.x, s * l), _lp(-box.x, s * (l - box.y)), _lp(box.x, s * (l - box.y)),
				_lp(box.x, s * l)]))
		# Rangaistusalueen kaari: 9,15 m pisteestä (11 m maaliviivasta), vain alueen ulkopuolinen osa.
		var arc := PackedVector2Array()
		var a0 := acos(5.5 / 9.15)
		for k in 13:
			var a := -a0 + 2.0 * a0 * k / 12.0
			arc.append(_lp(9.15 * sin(a), s * (l - 11.0 - 9.15 * cos(a))))
		lines.append(arc)
		_ribbon(_strip("dash"), PackedVector2Array([_lp(0.0, s * (l - 11.0)), _lp(0.0, s * (l - 11.0))]), 0.15, 0.115, true)
	var ring := PackedVector2Array()
	for k in 37:
		ring.append(_lp(9.15 * cos(TAU * k / 36.0), 9.15 * sin(TAU * k / 36.0)))
	lines.append(ring)
	for ln in lines:
		_ribbon(_strip("dash"), ln, 0.06, 0.115)
	_ribbon(_strip("dash"), PackedVector2Array([LP_C, LP_C]), 0.15, 0.115, true)
	_add_strips(_commit_strips_only())
	# Maalit (7,32 x 2,44 m) päätyjen keskelle: valkoiset tolpat ja rima, taakse kehikko ja verkko.
	var white := Color(0.95, 0.95, 0.93)
	var net := StandardMaterial3D.new()
	net.albedo_color = Color(0.85, 0.86, 0.86, 0.16)
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s: float in [-1.0, 1.0]:
		var g := Node3D.new()
		var gp := _lp(0.0, s * l)
		g.position = Vector3(gp.x, h(gp.x, gp.y), gp.y)
		g.rotation.y = atan2(LP_U.x * s, LP_U.y * s)  # +Z ulospäin kentältä
		g.name = "Maali"
		root.add_child(g)
		for sx: float in [-1.0, 1.0]:
			B.mesh(g, B.boxm(Vector3(0.12, 2.44, 0.12)), Vector3(sx * 3.72, 1.22, 0.0), white)  # tolppa
			B.mesh(g, B.boxm(Vector3(0.05, 0.05, 2.0)), Vector3(sx * 3.72, 2.42, 1.0), white)  # yläkehikko taakse
			B.mesh(g, B.boxm(Vector3(0.05, 0.05, 2.0)), Vector3(sx * 3.72, 0.03, 1.0), white)  # maakehikko
			B.mesh(g, B.boxm(Vector3(0.05, 2.44, 0.05)), Vector3(sx * 3.72, 1.22, 2.0), white)
			var side := MeshInstance3D.new()  # sivuverkko
			side.mesh = B.boxm(Vector3(0.01, 2.4, 2.0))
			side.position = Vector3(sx * 3.72, 1.2, 1.0)
			side.material_override = net
			g.add_child(side)
		B.mesh(g, B.boxm(Vector3(7.56, 0.12, 0.12)), Vector3(0.0, 2.44, 0.0), white)  # rima
		B.mesh(g, B.boxm(Vector3(7.44, 0.05, 0.05)), Vector3(0.0, 2.42, 2.0), white)
		for part: Array in [[Vector3(7.44, 0.01, 2.0), Vector3(0.0, 2.43, 1.0)], [Vector3(7.44, 2.4, 0.01), Vector3(0.0, 1.2, 2.0)]]:
			var mi := MeshInstance3D.new()  # katto- ja takaverkko
			mi.mesh = B.boxm(part[0])
			mi.position = part[1]
			mi.material_override = net
			g.add_child(mi)
	# Kulmaliput.
	for sv: float in [-1.0, 1.0]:
		for su: float in [-1.0, 1.0]:
			var cp := _lp(sv * w, su * l)
			var y := h(cp.x, cp.y)
			B.mesh(root, B.boxm(Vector3(0.04, 1.5, 0.04)), Vector3(cp.x, y + 0.75, cp.y), Color(0.9, 0.85, 0.2))
			B.mesh(root, B.boxm(Vector3(0.02, 0.3, 0.4)), Vector3(cp.x, y + 1.35, cp.y + 0.2), Color(0.85, 0.15, 0.1))


func _build_hupari() -> void:
	# Vapaa paikka niityllä: ei taloa, ei vettä 30 m säteellä keskipisteestä.
	var c := Vector2.INF
	for r in range(0, 80, 6):
		for k in 12:
			var q := HUPARI_NEAR + Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0)) * r
			var ok := _no_building(q, 14.0) and _paved_at(q.x, q.y) == 0
			for kk in 8:
				var e := q + Vector2(cos(TAU * kk / 8.0), sin(TAU * kk / 8.0)) * 13.0
				if is_water(e.x, e.y) or _paved_at(e.x, e.y) == 2:
					ok = false
			if ok:
				c = q
				break
		if c != Vector2.INF:
			break
	if c == Vector2.INF:
		return
	var ns: Vector2 = nearest_street(c, true)[0]
	var face := (ns - c).normalized()  # +Z kadulle
	var root := Node3D.new()
	root.name = "Hupari"
	_tree_clear_spots.append([c + face * 4.0, 30.0])
	root.position = Vector3(c.x, h(c.x, c.y), c.y)
	root.rotation.y = atan2(face.x, face.y)
	add_child(root)
	var wood := Color(0.48, 0.3, 0.18)
	var red := Color(0.55, 0.16, 0.12)
	# Tanssilava: korotettu lattia, pylväät, matala kaide ja harjakatto; takaseinällä esiintymislava.
	var L := 16.0
	var D := 12.0
	var gy := func(lx: float, lz: float) -> float:
		var w: Vector3 = root.transform * Vector3(lx, 0, lz)
		return h(w.x, w.z) - root.position.y
	# Maa nousee kadulle päin: lava korkeimman kulman (ja etuportaiden) tasolle ja alusta alas matalimpaan kulmaan,
	# muuten etuportaat ja lattian etureuna jäivät maan alle (tools/testit/maan_alla.gd).
	var kulmat := [Vector2(-L / 2.0, -D / 2.0), Vector2(L / 2.0, -D / 2.0), Vector2(-L / 2.0, D / 2.0), Vector2(L / 2.0, D / 2.0),
		Vector2(-4.0, D / 2.0 + 1.3), Vector2(4.0, D / 2.0 + 1.3)]
	var ylin := 0.0
	for kq: Vector2 in kulmat:
		ylin = maxf(ylin, gy.call(kq.x, kq.y))
	root.position.y += ylin
	var alin := 0.0
	for kq: Vector2 in kulmat.slice(0, 4):
		alin = minf(alin, gy.call(kq.x, kq.y))
	_box_at(root, Vector3(L, 0.7 - alin, D), Vector3(0, (0.7 + alin) / 2.0, 0), wood.darkened(0.2))
	B.mesh(root, B.boxm(Vector3(L - 0.2, 0.06, D - 0.2)), Vector3(0, 0.73, 0), Color(0.72, 0.56, 0.36))  # lattialaudat
	for k in 9:
		for sz: float in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.22, 3.0, 0.22)), Vector3(-L / 2.0 + k * L / 8.0, 2.2, sz * D / 2.0), red)
	for k in 7:
		for sx: float in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.22, 3.0, 0.22)), Vector3(sx * L / 2.0, 2.2, -D / 2.0 + k * D / 6.0), red)
	for sz: float in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(L, 0.1, 0.08)), Vector3(0, 1.75, sz * D / 2.0), wood)  # kaide
		B.mesh(root, B.boxm(Vector3(L, 0.5, 0.06)), Vector3(0, 1.0, sz * D / 2.0), wood.lightened(0.1))
	_roof_box(root, Vector3(L, 3.0, D), Vector3(0, 2.2, 0), Color(0.3, 0.3, 0.32), 0.55, red)
	B.mesh(root, B.boxm(Vector3(5.0, 0.5, 3.0)), Vector3(0, 1.0, -D / 2.0 + 1.6), wood.darkened(0.1))  # esiintymislava
	for sx: float in [-2.0, 2.0]:
		B.mesh(root, B.boxm(Vector3(0.6, 1.1, 0.5)), Vector3(sx, 1.8, -D / 2.0 + 0.8), Color(0.08, 0.08, 0.09))  # kaiuttimet
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			B.mesh(root, B.boxm(Vector3(1.6, 0.18, 0.4)), Vector3(sx * 4.0, 0.1 + k * 0.18, D / 2.0 + 0.4 + (2 - k) * 0.35), Color(0.55, 0.54, 0.52))  # portaat
	# Vanhoista junavaunuista kootut rakennukset: punaruskeat puuvaunut ilman pyöriä kiviharkkojen päällä.
	for k in 3:
		var vn := Node3D.new()
		vn.position = Vector3(L / 2.0 + 6.0 + k * 4.2, 0, -2.0 + k * 1.5)
		vn.position.y = gy.call(vn.position.x, vn.position.z)  # lava nostettiin rinteen ylimpään kohtaan (yllä)
		vn.rotation.y = PI / 2.0 + 0.08 * (k - 1)
		root.add_child(vn)
		var vl := 15.0
		for z: float in [-vl * 0.35, 0.0, vl * 0.35]:
			for sx: float in [-0.9, 0.9]:
				B.mesh(vn, B.boxm(Vector3(0.4, 0.5, 0.4)), Vector3(sx, 0.25, z), Color(0.55, 0.55, 0.53))
		_box_at(vn, Vector3(2.9, 2.6, vl), Vector3(0, 1.8, 0), [red, Color(0.45, 0.28, 0.16), Color(0.32, 0.38, 0.3)][k])
		for j in int(vl / 1.2):
			B.mesh(vn, B.boxm(Vector3(2.95, 0.04, 0.05)), Vector3(0, 1.8, -vl / 2.0 + 0.6 + j * 1.2), Color(0.25, 0.15, 0.1))
		var roof := B.mesh(vn, B.cyl(1.55, 1.55, vl + 0.3, 16), Vector3(0, 3.1, 0), Color(0.28, 0.28, 0.3), Vector3(90, 0, 0))
		roof.scale = Vector3(1.0, 1.0, 0.3)
		for sx: float in [-1.0, 1.0]:
			for j in 6:
				B.mesh(vn, B.boxm(Vector3(0.06, 0.7, 0.8)), Vector3(sx * 1.47, 2.3, -vl / 2.0 + 1.6 + j * 2.3), Color(0.1, 0.12, 0.15))
		B.mesh(vn, B.boxm(Vector3(0.9, 1.9, 0.06)), Vector3(0, 1.45, vl / 2.0 + 0.02), Color(0.3, 0.18, 0.1))  # päätyovi
	# Hiekkaparkki lavan ja kadun väliin. Maa nousee kadulle päin (jopa 1,7 m lavan tasosta), joten parkki kallistetaan
	# kulmiensa maan mukaan ja autot omalle maalleen; lavan tasossa ne jäivät maan alle (tools/testit/maan_alla.gd).
	var pc := Vector2(4.0, D / 2.0 + 7.0)
	var ph := Vector2(13.0, 4.5)
	var y00: float = gy.call(pc.x - ph.x, pc.y - ph.y)
	var y10: float = gy.call(pc.x + ph.x, pc.y - ph.y)
	var y01: float = gy.call(pc.x - ph.x, pc.y + ph.y)
	var y11: float = gy.call(pc.x + ph.x, pc.y + ph.y)
	var ex := Vector3(ph.x * 2.0, (y10 + y11 - y00 - y01) * 0.5, 0).normalized()
	var ez := Vector3(0, (y01 + y11 - y00 - y10) * 0.5, ph.y * 2.0).normalized()
	var pk := B.mesh(root, B.boxm(Vector3(26.0, 0.06, 9.0)), Vector3(pc.x, (y00 + y10 + y01 + y11) * 0.25 + 0.03, pc.y), Color(0.62, 0.56, 0.46))
	pk.basis = Basis(ex, ez.cross(ex).normalized(), ez)
	pk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cols := [Color(0.6, 0.1, 0.1), Color(0.85, 0.85, 0.82), Color(0.15, 0.25, 0.45), Color(0.55, 0.5, 0.42)]
	for k in 4:
		var cx := -6.0 + k * 3.0
		var cz := D / 2.0 + 7.5
		B.parked_car(root, Vector3(cx, gy.call(cx, cz), cz), 0.0, cols[k])
	legend_places.append(["Hupari", Vector3(c.x, 0, c.y) + Vector3(face.x, 0, face.y) * 8.0, Vector3(face.x, 0, face.y)])
	if B.diag():
		print("KAJAANI Hupari %s" % c.round())


## Vanha linja-autoasema (arkkitehti Kauko Tiihonen 1968, purettiin 2018), Sammonkatu 14. Ulkoasu ilmakuvasta 2018
## (YouTube "Kajaanin linja-autoasema 2018"): pitkä yksikerroksinen halli, tasakatto, jonka poikittaiset matalat
## harjanteet tekevät räystäästä aaltoilevan; hallipään katolla korkeampia kattolyhtyjä, joiden päädyissä tummat
## kolmioikkunat; hallipäässä katos pylväineen ja lasiseinä ruskein puittein, toimistopäässä valkoiset paneelit ja
## ikkunat. Katolla LINJA-AUTOASEMA-kirjaimet ja Matkahuollon pyöreä merkki. Pohja ja piha leivotaan
## (tools/kartta/kajaani.py bus_station): pts[0] -> pts[1] pitkä sivu kaakkoon, pts[0] -> pts[3] lounaaseen.
## Paikallisesti +X kaakkoon (hallipää -X, toimistopää +X), +Z julkisivu ja laiturit, origo hallin keskellä.
func _build_bus_station() -> void:
	var bd := _bld(BUS_ID)
	if bd.is_empty():
		return
	var pts := _pts(bd.pts)
	var ex := pts[1] - pts[0]
	var ez := pts[3] - pts[0]
	var L := ex.length()
	var D := ez.length()
	ex /= L
	ez /= D
	var c := (pts[0] + pts[2]) / 2.0
	var base := _base_of(pts)
	var root := Node3D.new()
	root.name = "Linja-autoasema"
	root.transform = Transform3D(Basis(Vector3(ex.x, 0, ex.y), Vector3.UP, Vector3(ez.x, 0, ez.y)), Vector3(c.x, base, c.y))
	add_child(root)
	var gl := func(x: float, z: float) -> float:  # maan korkeus paikallisessa pisteessä hallin alareunasta
		var q := c + ex * x + ez * z
		return h(q.x, q.y) - base
	# Lattia ja laiturikäytävä samaan tasoon: korkein maa hallin ja katoksen alla + 0,15 m.
	var fy := 0.0
	for ix in 17:
		for iz in 6:
			fy = maxf(fy, gl.call(-L / 2.0 + ix * L / 16.0, -D / 2.0 + iz * (D + 4.2) / 5.0))
	fy += 0.15
	var H := 3.6  # seinän korkeus lattiasta räystään alle
	var yr := fy + H + 0.35  # katon pinta
	var white := Color(0.9, 0.9, 0.87)
	var brown := Color(0.26, 0.17, 0.11)
	var glass := Color(0.1, 0.13, 0.17)
	var fascia := Color(0.3, 0.31, 0.32)
	var felt := Color(0.34, 0.35, 0.36)  # bitumihuopa (ilmakuvassa keskiharmaa)
	var x_mid := 0.0  # hallin ja toimistopään raja (ilmakuva: puolivälissä)
	# Mantan Grillin toinen piste rakennuksen keskellä laitureille päin (muistitieto): grillihuone x gx0..gx1,
	# syvyys gd julkisivusta, myyntiluukku katoksen alle.
	var gx0 := -3.0
	var gx1 := 2.0
	var gd := 2.4
	var fz := D / 2.0
	# Sokkeli ja runko (törmäys) grillihuoneen kohdalta lovettuna; julkisivun osat runkoa vasten ilman omaa törmäystä.
	_box_at(root, Vector3(L, fy, D), Vector3(0, fy / 2.0, 0), Color(0.5, 0.5, 0.48))
	var ia := -L / 2.0 + 0.15
	var ib := L / 2.0 - 0.15
	_box_at(root, Vector3(gx0 - ia, H, D - 0.3), Vector3((ia + gx0) / 2.0, fy + H / 2.0, 0), white)
	_box_at(root, Vector3(ib - gx1, H, D - 0.3), Vector3((gx1 + ib) / 2.0, fy + H / 2.0, 0), white)
	var cz0 := -D / 2.0 + 0.15
	var cz1 := fz - gd
	_box_at(root, Vector3(gx1 - gx0, H, cz1 - cz0), Vector3((gx0 + gx1) / 2.0, fy + H / 2.0, (cz0 + cz1) / 2.0), white)
	# Hallipään lasiseinä: alareunan ja yläreunan ruskeat palkit, pystypuitteet 1,6 m välein, välipuite 2,5 m.
	var gw := gx0 + L / 2.0
	var gx := (-L / 2.0 + gx0) / 2.0
	B.mesh(root, B.boxm(Vector3(gw, 0.4, 0.14)), Vector3(gx, fy + 0.2, fz), brown)
	_glass_box(root, Vector3(gw, H - 0.9, 0.06), Vector3(gx, fy + 0.4 + (H - 0.9) / 2.0, fz), glass)
	B.kamerakatto(root, Vector3(gw, H, 0.16), Vector3(gx, fy + H / 2.0, fz))  # kamera ei jää lasin ja rungon väliin
	B.mesh(root, B.boxm(Vector3(gw, 0.5, 0.16)), Vector3(gx, fy + H - 0.25, fz), brown)
	B.mesh(root, B.boxm(Vector3(gw, 0.08, 0.16)), Vector3(gx, fy + 2.5, fz), brown)
	var nm := int(gw / 1.6)
	for k in nm + 1:
		B.mesh(root, B.boxm(Vector3(0.1, H, 0.16)), Vector3(-L / 2.0 + k * gw / nm, fy + H / 2.0, fz), brown)
	for dx: float in [-21.0, -9.0]:  # pariovet
		_glass_box(root, Vector3(1.8, 2.3, 0.08), Vector3(dx, fy + 1.15, fz + 0.06), Color(0.3, 0.38, 0.42))
		B.mesh(root, B.boxm(Vector3(0.06, 2.3, 0.12)), Vector3(dx, fy + 1.15, fz + 0.08), brown)
		for sx: float in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.06, 0.6, 0.06)), Vector3(dx + sx * 0.2, fy + 1.05, fz + 0.16), Color(0.75, 0.76, 0.78))
	# Toimistopää: valkoiset paneelit, ikkunat ruskein puittein, kaksi ovea; sama takaseinällä Sammonkadun puolella.
	for side: float in [1.0, -1.0]:
		var x0 := gx1 + 1.0 if side > 0.0 else -L / 2.0 + 1.5
		var x1 := L / 2.0 - 1.0
		var k := 0
		var x := x0
		while x < x1:
			var is_door := (side > 0.0 and k in [2, 11]) or (side < 0.0 and k in [5, 20])
			var zz := side * (D / 2.0 + 0.02)
			if is_door:
				B.mesh(root, B.boxm(Vector3(1.2, 2.3, 0.1)), Vector3(x, fy + 1.15, zz), brown)
				_glass_box(root, Vector3(0.8, 1.6, 0.12), Vector3(x, fy + 1.35, zz), Color(0.3, 0.38, 0.42))
			else:
				B.mesh(root, B.boxm(Vector3(1.6, 1.6, 0.1)), Vector3(x, fy + 1.75, zz), brown)
				_glass_box(root, Vector3(1.4, 1.4, 0.12), Vector3(x, fy + 1.75, zz), glass)
				B.mesh(root, B.boxm(Vector3(0.06, 1.4, 0.14)), Vector3(x, fy + 1.75, zz), brown)
			x += 2.1
			k += 1
	await _grill_room(root, gx0, gx1, gd, fz, fy, H, brown, white)
	for sx: float in [-1.0, 1.0]:  # päätyjen ikkunat
		for k in 4:
			var zz := -D / 2.0 + 2.0 + k * (D - 4.0) / 3.0
			B.mesh(root, B.boxm(Vector3(0.1, 1.6, 1.6)), Vector3(sx * (L / 2.0 + 0.02), fy + 1.75, zz), brown)
			_glass_box(root, Vector3(0.12, 1.4, 1.4), Vector3(sx * (L / 2.0 + 0.02), fy + 1.75, zz), glass)
	# Katto: laatta, hallipään katos 4 m laiturin puolelle, räystäslista ympäri.
	var cx0 := -L / 2.0 - 1.0
	var cx1 := x_mid + 0.5
	var zf := D / 2.0 + 1.0  # toimistopään räystäs
	var zc := D / 2.0 + 4.0  # katoksen räystäs
	B.mesh(root, B.boxm(Vector3(L + 2.0, 0.35, D + 2.0)), Vector3(0, yr - 0.175, 0), Color(0.72, 0.72, 0.7))
	B.kamerakatto_verkosta(B.mesh(root, B.boxm(Vector3(cx1 - cx0, 0.35, zc - zf)), Vector3((cx0 + cx1) / 2.0, yr - 0.175, (zf + zc) / 2.0), Color(0.72, 0.72, 0.7)))
	B.mesh(root, B.boxm(Vector3(L + 1.9, 0.03, D + 1.9)), Vector3(0, yr + 0.01, 0), felt)
	B.mesh(root, B.boxm(Vector3(cx1 - cx0 - 0.1, 0.03, zc - zf)), Vector3((cx0 + cx1) / 2.0, yr + 0.01, (zf + zc) / 2.0 - 0.05), felt)
	var fh := 0.6
	for seg: Array in [[Vector2(cx0, zc), Vector2(cx1, zc)], [Vector2(cx1, zc), Vector2(cx1, zf)], [Vector2(cx1, zf), Vector2(L / 2.0 + 1.0, zf)],
			[Vector2(L / 2.0 + 1.0, zf), Vector2(L / 2.0 + 1.0, -D / 2.0 - 1.0)], [Vector2(L / 2.0 + 1.0, -D / 2.0 - 1.0), Vector2(cx0, -D / 2.0 - 1.0)],
			[Vector2(cx0, -D / 2.0 - 1.0), Vector2(cx0, zc)]]:
		var a: Vector2 = seg[0]
		var b2: Vector2 = seg[1]
		var mid := (a + b2) / 2.0
		var sz := Vector3(absf(b2.x - a.x) + 0.12, fh, absf(b2.y - a.y) + 0.12)
		B.mesh(root, B.boxm(sz), Vector3(mid.x, yr - fh / 2.0 + 0.05, mid.y), fascia)
	# Matalat poikittaiset harjanteet koko katon syvyydeltä, lonkat molemmissa päissä (aaltoileva räystäslinja).
	var low := _trapezoid(3.6, 1.4, 0.65)
	var flat := _trapezoid(3.6, 1.4, 0.04)
	for k in 10:
		var x := -L / 2.0 + 2.2 + k * (L - 4.4) / 9.0
		var zfront := zc if x < cx1 else zf
		var zb := -D / 2.0 - 1.0
		var m := _loft(root, [flat, low, low, flat], [zb, zb + 1.1, zfront - 1.1, zfront], felt.lightened(0.06))
		m.position = Vector3(x, yr, 0)
	# Kattolyhdyt hallin päällä: kolmioharjat, etupäädyssä tumma lasi, takapää lonkka.
	var tri := _trapezoid(4.4, 0.1, 1.6)
	var tri0 := _trapezoid(4.4, 0.1, 0.04)
	var tri_g := _trapezoid(3.9, 0.08, 1.38)
	for k in 6:
		var x := -15.5 + k * 4.6
		var z0 := -D / 2.0 + 1.0
		var z1 := D / 2.0 - 1.6
		var m := _loft(root, [tri0, tri, tri], [z0, z0 + 1.6, z1], felt.lightened(0.03))
		m.position = Vector3(x, yr, 0)
		var g := _loft(root, [tri_g, tri_g], [z1, z1 + 0.05], glass)
		g.position = Vector3(x, yr + 0.08, 0)
		B.mesh(root, B.boxm(Vector3(0.06, 1.45, 0.07)), Vector3(x, yr + 0.75, z1 + 0.06), fascia)  # välipuite
	# Kirjaimet katolla kyltissä tukijaloilla (ilmakuva: hallipään etureunassa).
	await _henki("linja-autoasema")
	var lp := Kyltit.valolaatikko(root, "LINJA-AUTOASEMA", Color(0.22, 0.26, 0.32), Color(0.97, 0.97, 0.97), {"font": 230, "kork": 1.5, "kaksi": true, "syv": 0.3})
	var lh: float = lp.get_meta("height")
	var lw: float = lp.get_meta("width")
	lp.position = Vector3(-12.5, yr + 0.45 + lh / 2.0, D / 2.0 + 0.2)
	for sx: float in [-0.4, 0.0, 0.4]:
		B.mesh(root, B.boxm(Vector3(0.1, 0.5, 0.1)), Vector3(-12.5 + lw * sx, yr + 0.25, D / 2.0 + 0.1), fascia.darkened(0.3))
	# Matkahuollon pyöreä merkki toimistopään katolla: sininen rengas, valkoinen keskus, poikkipalkissa nimi.
	var mh := Node3D.new()
	mh.position = Vector3(10.0, yr + 1.55, D / 2.0 - 0.8)
	root.add_child(mh)
	B.mesh(mh, B.cyl(1.15, 1.15, 0.12, 32), Vector3.ZERO, Color(0.12, 0.25, 0.62), Vector3(90, 0, 0))
	B.mesh(mh, B.cyl(0.8, 0.8, 0.16, 32), Vector3.ZERO, Color(0.97, 0.97, 0.97), Vector3(90, 0, 0))
	for sz: float in [1.0, -1.0]:  # palkki kiekon kummallakin puolella: merkki luetaan myös pihalta
		await _henki("linja-autoasema")
		var mp := B.sign_plate(mh, "MATKAHUOLTO", Color(0.12, 0.25, 0.62), Color(0.97, 0.97, 0.97), 0.42, 66, Color(0.12, 0.25, 0.62), "lihava", {"laji": Kyltit.EMALI, "ruuvit": 0.0})
		mp.position = Vector3(0, 0, 0.1 * sz)
		mp.rotation.y = 0.0 if sz > 0.0 else PI
	for sx: float in [-0.5, 0.5]:
		B.mesh(root, B.boxm(Vector3(0.08, 1.0, 0.08)), Vector3(10.0 + sx, yr + 0.5, D / 2.0 - 0.8), fascia.darkened(0.3))
	# Katoksen pylväät ja laiturikäytävä (laatat, reunakivi pihan asfalttiin).
	for k in 6:
		var x := -L / 2.0 + 1.2 + k * (cx1 - 1.0 + L / 2.0 - 1.2) / 5.0
		_box_at(root, Vector3(0.16, yr - fy, 0.16), Vector3(x, fy + (yr - fy) / 2.0, zc - 0.5), brown)
	var walk := [[-L / 2.0, cx1, D / 2.0 + 4.2], [cx1, L / 2.0, D / 2.0 + 1.8]]
	for w: Array in walk:
		var wx0: float = w[0]
		var wx1: float = w[1]
		var wz1: float = w[2]
		var low_g := INF
		for k in 9:
			low_g = minf(low_g, gl.call(lerpf(wx0, wx1, k / 8.0), wz1 + 0.3))
		var th := fy - low_g + 0.1
		_box_at(root, Vector3(wx1 - wx0, th, wz1 - D / 2.0), Vector3((wx0 + wx1) / 2.0, fy - th / 2.0, (D / 2.0 + wz1) / 2.0), Color(0.42, 0.42, 0.41))
		B.mesh(root, B.boxm(Vector3(wx1 - wx0, th + 0.02, 0.25)), Vector3((wx0 + wx1) / 2.0, fy - th / 2.0 + 0.01, wz1 - 0.12), Color(0.58, 0.58, 0.56))
		var nseam := int((wx1 - wx0) / 1.5)
		for k in nseam:
			B.mesh(root, B.boxm(Vector3(0.03, 0.01, wz1 - D / 2.0 - 0.3)), Vector3(wx0 + (k + 0.5) * (wx1 - wx0) / nseam, fy + 0.005, (D / 2.0 + wz1) / 2.0 - 0.1), Color(0.42, 0.42, 0.4))
	# Penkit ja roska-astiat katoksen alla.
	for bx: float in [-26.0, -15.0, -6.5]:
		var bz := D / 2.0 + 0.9
		B.mesh(root, B.boxm(Vector3(1.8, 0.07, 0.42)), Vector3(bx, fy + 0.45, bz), Color(0.55, 0.36, 0.2))
		B.mesh(root, B.boxm(Vector3(1.8, 0.36, 0.05)), Vector3(bx, fy + 0.72, bz - 0.2), Color(0.55, 0.36, 0.2))
		for sx: float in [-0.75, 0.75]:
			B.mesh(root, B.boxm(Vector3(0.05, 0.45, 0.4)), Vector3(bx + sx, fy + 0.22, bz), Color(0.25, 0.25, 0.27))
		B.mesh(root, B.cyl(0.22, 0.2, 0.7, 12), Vector3(bx + 1.5, fy + 0.35, bz), Color(0.2, 0.32, 0.22))
	# Laiturit: numerot katoksen reunassa (1–4) ja pihan saarekkeella (5–8), saarekkeen reunakivet.
	var zw := D / 2.0 + 4.2
	var zi := zw + 13.0  # saarekkeen keskilinja
	var ig: float = gl.call(-6.0, zi)
	_box_at(root, Vector3(44.0, 0.38, 3.0), Vector3(-6.0, ig - 0.04, zi), Color(0.42, 0.42, 0.41))
	B.mesh(root, B.boxm(Vector3(44.2, 0.4, 3.2)), Vector3(-6.0, ig - 0.06, zi), Color(0.56, 0.56, 0.54))
	var posts := []
	for k in 4:
		posts.append([str(k + 1), Vector3(-28.0 + k * 8.0, fy, zw - 0.45)])
	for k in 4:
		posts.append([str(k + 5), Vector3(-24.0 + k * 10.0, ig + 0.15, zi)])
	for pp: Array in posts:
		var pole := B.sign_pole(root, pp[1], 2.4)
		await _henki("linja-autoasema")
		var pl := B.sign_plate(pole, str(pp[0]), Color(0.1, 0.25, 0.55), Color(0.97, 0.97, 0.97), 0.42, 70, Color(0.97, 0.97, 0.97), "lihava", {"laji": Kyltit.EMALI, "lev": 0.45})
		pl.position = Vector3(0, 2.4 + float(pl.get_meta("height")) / 2.0, 0)  # tolpan päässä: numero näkyy laiturille ja pihalle
	# Linja-autot ajavat pihalle, seisovat laitureissa ja lähtevät (linja_autoliikenne.gd): hallin laiturit ovet halliin
	# päin (bussi kohti -X), saarekkeen laiturit ovet saarekkeelle (kohti +X).
	bus_root = root
	await _henki("linja-autoasema")
	bus_traffic = BusTraffic.new()
	bus_traffic.name = "Bussiliikenne"
	root.add_child(bus_traffic)
	var inv := root.transform.affine_inverse()
	await bus_traffic.setup(zw + 1.6, zi - 3.0, func(x: float, z: float) -> float:
		var q := root.transform * Vector3(x, 0, z)
		return drive_y(q.x, q.z) - base,
		func() -> Vector3:
			return inv * walker.position if walker != null and walker.visible else Vector3.INF, _henki)
	# Toimintopisteet: hallin pariovet (odotushalli ja Matkahuolto), laituri 1 (Vaalan ja Oulun vuoro) ja grillin luukku.
	for k in 2:
		spots["linja_halli%d" % k] = [root.transform * Vector3([-21.0, -9.0][k], fy, fz + 0.9), "[E] Linja-autoasema: odotushalli ja Matkahuolto", 1.6]
	spots["linja_laituri1"] = [root.transform * Vector3(-28.0, fy, zw - 0.6), "[E] Laituri 1: linja-auto Vaalan kautta Ouluun", 2.6]
	# Taksit pihan perällä.
	for k in 3:
		var tp := Vector3(14.0 + k * 3.0, 0, zw + 30.0)
		tp.y = gl.call(tp.x, tp.z)
		await _henki("linja-autoasema")
		B.parked_car(root, tp, 0.0, [Color(0.1, 0.1, 0.12), Color(0.85, 0.85, 0.82), Color(0.55, 0.5, 0.42)][k])
	var front := Vector3(ez.x, 0, ez.y)
	legend_places.append(["Linja-autoasema", Vector3(c.x, 0, c.y) + front * 30.0, front])
	var gp := root.transform * Vector3((gx0 + gx1) / 2.0, 0, fz)
	legend_places.append(["Mantan Grilli (linja-autoasema)", Vector3(gp.x, 0, gp.z), front])
	if B.diag():
		print("KAJAANI linja-autoasema %s L %.1f D %.1f lattia %.2f" % [c.round(), L, D, fy])


## Mantan Grillin pääpiste Sudenpolku 15:ssä (Lehtikangas; käyttäjän muistitieto: 90-luvulla nykyisellä paikallaan).
## Kioski näkyy Kajaanin ilmakuvassa 2001 (pysäköintipaikka autoineen pohjoispuolella), ei vuoden 1987 kuvassa. Pohja OSM
## (way 706967894, 6,3 x 14 m), loiva harjakatto laserista 2020 (harja pitkää akselia pitkin, n. 1,3 m räystään yllä).
## Ulkoasu esikuvista (Sluurpy-kokoelman Google- ja Tripadvisor-kuvat 2010-l. talvi ja kesä, Kaleva 2006; eivät repossa):
## valkoinen pystylaudoitettu puukioski, pääty eteen pysäköintipaikalle päin, leveä räystäs ja päädyn katos kulmatolpilla,
## räystään alla punainen MANTAN-kyltti Coca-Cola-kylttien välissä, pienruutuinen ikkunarivi, myyntiluukku ja ovi, harmaa
## sokkeli ja alaosa, katolla punainen piippu kyltteineen. Kesäterassi puukaiteineen, pöydät, aurinkovarjo, A-teline ja
## penkki. Paikallisesti +Z = etupääty (luukku), X poikki; terassi kadusta poispäin olevalla sivulla (ts), sen
## etukulmassa vapaa tila pihapöydälle
## (manta_poyta, Mega Manta -haaste: megamanta_game.gd).
var manta_poyta := Vector3.INF  # Mantan haastepöydän keskikohta lattian tasolla (Kajaanin kehys), ks. _build_manta
var manta_frame := Transform3D()  # Mega Manta -haasteen kehys (Kajaanin kehyksessä): origo pöydässä, -Z kioskin kylkeen
var manta_ts := 1.0  # terassin puoli kioskin X-akselilla
var manta_root: Node3D  # kioskin juuri (+Z = etupääty)
var manta_board: Node3D  # ennätystaulu (B.sign_plate kioskin kyljessä)
var manta_seller: Node3D  # myyjä luukulla (haasteen ajaksi piiloon: myyjä tulee pöydän ääreen)
var manta_porukka: Node3D  # iltaporukka mopoineen (main.gd näyttää klo 18–23)
var manta_porukka_pos := Vector3.INF  # porukan keskipiste (Kajaanin kehys)


func _build_manta() -> void:
	var bd := _bld(MANTA_ID)
	if bd.is_empty():
		return
	var pts := _pts(bd.pts)
	if pts.size() < 4:
		return
	var o := _obb(pts)
	var oax: Vector2 = o.ax
	var oay: Vector2 = o.ay
	var osz: Vector2 = o.size
	var c: Vector2 = o.center
	var fwd := oax if osz.x >= osz.y else oay  # pitkä akseli
	var Lz := maxf(osz.x, osz.y)
	var W := minf(osz.x, osz.y)
	# Etupääty pysäköintipaikan (OSM 827706286) puolelle.
	var park := Vector2.INF
	for pk: Dictionary in data.parkings:
		if int(pk.id) == 827706286:
			park = _obb(_pts(pk.pts)).center
	if park != Vector2.INF and fwd.dot(park - c) < 0.0:
		fwd = -fwd
	var Z3 := Vector3(fwd.x, 0, fwd.y)
	var X3 := Vector3.UP.cross(Z3)  # oikeakätinen kanta: X = Y x Z
	var side := Vector2(X3.x, X3.z)
	# Terassi sille pitkälle sivulle, joka on kauempana ajokadusta (Sudenpolku kulkee kioskin vierestä).
	var ts := 1.0 if float(nearest_street(c + side * (W / 2.0 + 3.0))[2]) > float(nearest_street(c - side * (W / 2.0 + 3.0))[2]) else -1.0
	var base := _base_of(pts)
	var root := Node3D.new()
	root.name = "MantanGrilli"
	root.transform = Transform3D(Basis(X3, Vector3.UP, Z3), Vector3(c.x, base, c.y))
	add_child(root)
	var gl := func(x: float, z: float) -> float:
		var q := c + side * x + fwd * z
		return h(q.x, q.y) - base
	var fy := 0.0
	for ix in 3:
		for iz in 5:
			fy = maxf(fy, gl.call(-W / 2.0 + ix * W / 2.0, -Lz / 2.0 + iz * Lz / 4.0))
	fy += 0.1
	var H := 2.7
	if bd.has("ez"):
		H = clampf(float(bd.ez) - base - fy, 2.5, 3.2)
	var rise := 1.0
	if bd.has("rz") and bd.has("ez"):
		rise = clampf(float(bd.rz) - float(bd.ez), 0.6, 1.5)
	var white := Color(0.92, 0.92, 0.89)
	var grey := Color(0.62, 0.64, 0.65)
	var red := Color(0.78, 0.1, 0.1)
	var roofc := Color(0.3, 0.31, 0.33)  # konesaumattu pelti, ortokuvassa tumma
	var wood := Color(0.55, 0.42, 0.28)
	var steel := Color(0.74, 0.75, 0.77)
	var fz := Lz / 2.0
	var hw := W / 2.0
	# Runko: valkoinen laudoitus, harmaa sokkeli ja etupäädyn alaosa ikkunoiden alla.
	# Etuosa (1 m) on ontto myyntitila: luukusta näkyy sisään (myyjä, tiski, valo); muu runko umpinainen laatikko.
	var room := 1.0
	B.mesh(root, B.boxm(Vector3(W, H, Lz - room)), Vector3(0, fy + H / 2.0, -room / 2.0), white)
	B.mesh(root, B.boxm(Vector3(W - 0.2, 0.02, 0.02)), Vector3(0, fy + H - 0.01, fz - room), white)
	for sx: float in [-1.0, 1.0]:  # myyntitilan sivuseinät
		B.mesh(root, B.boxm(Vector3(0.1, H, room)), Vector3(sx * (hw - 0.05), fy + H / 2.0, fz - room / 2.0), white)
	B.mesh(root, B.boxm(Vector3(W, 0.1, room)), Vector3(0, fy + H - 0.05, fz - room / 2.0), white)  # sisäkatto
	B.mesh(root, B.boxm(Vector3(W, 0.1, room)), Vector3(0, fy + 0.05, fz - room / 2.0), Color(0.55, 0.5, 0.42))  # lattia
	B.mesh(root, B.boxm(Vector3(W - 0.3, 1.2, 0.04)), Vector3(0, fy + 1.6, fz - room + 0.03), Color(0.85, 0.86, 0.84))  # laattaseinä
	B.mesh(root, B.boxm(Vector3(W + 0.04, 0.45, Lz + 0.04)), Vector3(0, fy + 0.22, 0), grey.darkened(0.25))
	var wy0 := fy + 1.05
	var wy1 := fy + 2.1
	var door_x := hw - 0.75
	var hatch_x := -0.4
	var hh := 0.65  # luukun puolileveys
	# Etuseinä paloina luukun ympäriltä: harmaa alaosa, valkoinen yläosa ja ikkunoiden kohdat luukun sivuilla.
	B.mesh(root, B.boxm(Vector3(W, wy0 - fy - 0.45, 0.06)), Vector3(0, (fy + 0.45 + wy0) / 2.0, fz - 0.03), grey)
	B.mesh(root, B.boxm(Vector3(W, fy + H - wy1, 0.06)), Vector3(0, (wy1 + fy + H) / 2.0, fz - 0.03), white)
	var lx := hatch_x - hh + hw
	B.mesh(root, B.boxm(Vector3(lx, wy1 - wy0, 0.06)), Vector3(-hw + lx / 2.0, (wy0 + wy1) / 2.0, fz - 0.03), white)
	var rx := hw - (hatch_x + hh)
	B.mesh(root, B.boxm(Vector3(rx, wy1 - wy0, 0.06)), Vector3(hw - rx / 2.0, (wy0 + wy1) / 2.0, fz - 0.03), white)
	# Pystyrimat (laudoituksen saumat) etupäätyyn ja sivuille.
	var nr := int(W / 0.45)
	for k in nr + 1:
		var x := -hw + k * W / nr
		if absf(x - door_x) < 0.5:
			continue
		B.mesh(root, B.boxm(Vector3(0.05, wy0 - fy - 0.45, 0.03)), Vector3(x, (fy + 0.45 + wy0) / 2.0, fz + 0.015), white.darkened(0.06))
		B.mesh(root, B.boxm(Vector3(0.05, fy + H - wy1, 0.03)), Vector3(x, (wy1 + fy + H) / 2.0, fz + 0.015), white.darkened(0.06))
	for sx: float in [-1.0, 1.0]:
		var ns := int(Lz / 0.6)
		for k in ns + 1:
			var z := -fz + k * Lz / ns
			B.mesh(root, B.boxm(Vector3(0.03, H - 0.45, 0.05)), Vector3(sx * (hw + 0.015), fy + 0.45 + (H - 0.45) / 2.0, z), white.darkened(0.06))
	# Etupäädyn ikkunarivi: pienruutuiset ikkunat, keskellä myyntiluukku tiskeineen, oikealla ovi.
	var wx0 := -hw + 0.35
	var wx1 := door_x - 0.55
	var dark := Color(0.12, 0.11, 0.1)
	for seg: Vector2 in [Vector2(wx0, hatch_x - hh), Vector2(hatch_x + hh, wx1)]:  # lasit luukun sivuilla
		if seg.y - seg.x < 0.1:
			continue
		B.mesh(root, B.boxm(Vector3(seg.y - seg.x, wy1 - wy0, 0.04)), Vector3((seg.x + seg.y) / 2.0, (wy0 + wy1) / 2.0, fz + 0.02), dark)
		_glass_box(root, Vector3(seg.y - seg.x, wy1 - wy0, 0.02), Vector3((seg.x + seg.y) / 2.0, (wy0 + wy1) / 2.0, fz + 0.05), Color(0.42, 0.5, 0.54))
	var npane := 6
	for k in npane + 1:
		var x := wx0 + k * (wx1 - wx0) / npane
		if absf(x - hatch_x) < hh - 0.05:
			continue
		B.mesh(root, B.boxm(Vector3(0.07, wy1 - wy0 + 0.08, 0.06)), Vector3(x, (wy0 + wy1) / 2.0, fz + 0.07), white)
	for xx: float in [hatch_x - hh, hatch_x + hh]:  # luukun karmit
		B.mesh(root, B.boxm(Vector3(0.08, wy1 - wy0 + 0.08, 0.08)), Vector3(xx, (wy0 + wy1) / 2.0, fz + 0.07), white)
	for yy: float in [wy0, wy1]:
		B.mesh(root, B.boxm(Vector3(wx1 - wx0 + 0.08, 0.05, 0.06)), Vector3((wx0 + wx1) / 2.0, yy, fz + 0.07), white)
	for seg: Vector2 in [Vector2(wx0, hatch_x - hh), Vector2(hatch_x + hh, wx1)]:
		B.mesh(root, B.boxm(Vector3(seg.y - seg.x, 0.05, 0.06)), Vector3((seg.x + seg.y) / 2.0, (wy0 + wy1) / 2.0 + 0.1, fz + 0.07), white)
	B.mesh(root, B.boxm(Vector3(2.0 * hh + 0.1, 0.05, 0.45)), Vector3(hatch_x, wy0 - 0.02, fz + 0.18), steel)  # luukun tiski
	for sx: float in [-0.5, 0.5]:
		B.mesh(root, B.boxm(Vector3(0.04, 0.28, 0.3)), Vector3(hatch_x + sx, wy0 - 0.17, fz + 0.18), steel.darkened(0.3))
	B.mesh(root, B.boxm(Vector3(0.95, 2.05, 0.06)), Vector3(door_x, fy + 1.03, fz + 0.04), white.darkened(0.04))
	_glass_box(root, Vector3(0.5, 0.75, 0.02), Vector3(door_x, fy + 1.55, fz + 0.08), Color(0.42, 0.5, 0.54))
	B.mesh(root, B.boxm(Vector3(0.05, 0.05, 0.12)), Vector3(door_x - 0.35, fy + 1.0, fz + 0.12), steel)
	# Loiva harjakatto leveällä räystäällä; etupäädyssä katos, joka lepää kahden kulmatolpan varassa.
	var over := 0.55
	var front_over := 1.3
	var half := hw + over
	var ang := atan2(rise, hw)
	var slope := half / cos(ang)
	var rl := Lz + front_over + 0.4
	var rzc := (front_over - 0.4) / 2.0
	var ry := fy + H + rise - half * tan(ang) / 2.0
	for sxs: float in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(slope, 0.1, rl)), Vector3(sxs * half / 2.0, ry + 0.04, rzc), roofc, Vector3(0, 0, rad_to_deg(-sxs * ang)))
	var tri := SurfaceTool.new()
	tri.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zz: float in [fz, -fz]:
		var a := Vector3(-hw, fy + H, zz)
		var b := Vector3(hw, fy + H, zz)
		var t := Vector3(0, fy + H + rise, zz)
		for v: Vector3 in [a, b, t, a, t, b]:  # molemmat kiertosuunnat
			tri.set_normal(Vector3(0, 0, signf(zz)))
			tri.add_vertex(v)
	B.mesh(root, tri.commit(), Vector3.ZERO, white)
	# Katoksen otsalaudat ja kulmatolpat.
	var ez0 := fz + front_over
	for sxs: float in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(slope, 0.18, 0.04)), Vector3(sxs * half / 2.0, ry - 0.06, ez0 + 0.02), white, Vector3(0, 0, rad_to_deg(-sxs * ang)))
		B.mesh(root, B.boxm(Vector3(0.12, H, 0.12)), Vector3(sxs * (hw + 0.05), fy + H / 2.0, ez0 - 0.15), white)
	B.mesh(root, B.boxm(Vector3(W + 0.3, 0.16, 0.12)), Vector3(0, fy + H - 0.05, ez0 - 0.15), white)  # katoksen palkki
	# Kyltit räystään alla: Coca-Cola, MANTAN, Coca-Cola.
	await _henki("manta")
	var sp := Kyltit.valolaatikko(root, "MANTAN", red, Color(1.0, 0.98, 0.95), {"font": 90, "fontti": "cooper", "syv": 0.14})
	sp.position = Vector3(0, fy + H + 0.3, ez0 - 0.12)
	var mw: float = sp.get_meta("width")
	for sxs: float in [-1.0, 1.0]:
		await _henki("manta")
		var cc := Kyltit.valolaatikko(root, "Coca-Cola", red, Color(1.0, 1.0, 1.0), {"font": 58, "fontti": "sivellin", "syv": 0.14})
		var cw: float = cc.get_meta("width")
		var ch: float = cc.get_meta("height")
		# Pienennetään, kunnes ulompi yläkulma mahtuu kaltevan otsalaudan (0,18 m) alle.
		var ck := 1.0
		while ck > 0.5 and fy + H + 0.03 + ch * ck > ry - 0.06 - 0.09 / cos(ang) - (mw / 2.0 + 0.15 + cw * ck - half / 2.0) * tan(ang) - 0.03:
			ck -= 0.05
		Kyltit.skaalaa(cc, ck)
		cc.position = Vector3(sxs * (mw / 2.0 + 0.15 + cw * ck / 2.0), fy + H + 0.03 + ch * ck / 2.0, ez0 - 0.12)
	# Punainen piippu harjalla ja sen etupuolella kyltti.
	var cy := fy + H + rise
	B.mesh(root, B.boxm(Vector3(0.7, 0.9, 0.7)), Vector3(0, cy + 0.35, fz - 1.6), red.darkened(0.1))
	await _henki("manta")
	var sp2 := Kyltit.valolaatikko(root, "MANTAN", red, Color(1.0, 0.98, 0.95), {"font": 70, "fontti": "cooper", "syv": 0.14})
	sp2.position = Vector3(0, cy + 0.45, fz - 1.24)
	# Sisällä tiski ja lämmin valo; myyjä luukulla, asiakas luukun edessä.
	B.mesh(root, B.boxm(Vector3(W - 0.5, 0.95, 0.4)), Vector3(0, fy + 0.48, fz - 0.28), steel)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(hatch_x, fy + H - 0.4, fz - 0.5)
	lamp.light_color = Color(1.0, 0.85, 0.65)
	lamp.light_energy = 1.2
	lamp.omni_range = 4.0
	root.add_child(lamp)
	var body := StaticBody3D.new()
	body.position = Vector3(0, fy + H / 2.0, 0)
	body.add_child(B.box_shape(Vector3(W, H, Lz)))
	root.add_child(body)
	for sxs: float in [-1.0, 1.0]:  # tolppien törmäys
		var pb := StaticBody3D.new()
		pb.position = Vector3(sxs * (hw + 0.05), fy + H / 2.0, ez0 - 0.15)
		pb.add_child(B.box_shape(Vector3(0.14, H, 0.14)))
		root.add_child(pb)
	await _henki("manta")
	var seller := Looks.make(root, {"shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Long",
		"hair_color": Color(0.25, 0.17, 0.12), "height": 1.66})
	seller.position = Vector3(hatch_x, fy + 0.1, fz - 0.72)
	seller.rotation.y = PI
	seller.play("Idle_Talking", 0.0)
	_crowd.append(seller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1990
	await _henki("manta")
	var cu := Looks.make(root, _tori_look(rng, true))
	cu.position = Vector3(hatch_x - 0.9, gl.call(hatch_x - 0.9, fz + 0.9), fz + 0.9)
	cu.play("Idle", 0.0)
	_crowd.append(cu)
	# Roska-astia ja A-teline katoksen edessä.
	B.mesh(root, B.cyl(0.24, 0.22, 0.85), Vector3(-ts * (hw + 0.45), gl.call(-ts * (hw + 0.45), fz - 0.3) + 0.43, fz - 0.3), Color(0.18, 0.2, 0.22))
	var ap := Vector3(-ts * (hw - 0.6), 0, ez0 + 0.7)
	ap.y = gl.call(ap.x, ap.z)
	for s: float in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.6, 0.9, 0.03)), ap + Vector3(0, 0.44, s * 0.1), Color(0.15, 0.15, 0.16), Vector3(-s * 12.0, 0, 0))  # yläreunat yhdessä
	await _henki("manta")
	var at := B.sign_plate(root, "MEGA MANTA\nKEBAB\nTULINEN\nKASTIKE", Color(0.15, 0.15, 0.16), Color(1.0, 0.92, 0.5), 0.12, 26, Color(0.15, 0.15, 0.16), "tussi", {"ruuvit": 0.0, "paksuus": 0.012})
	at.position = ap + Vector3(0, 0.5, 0.13)
	at.rotation_degrees.x = -12.0
	# Kesäterassi ts-sivulla: puinen kaide, kaksi pöytää penkkeineen, aurinkovarjo. Etukulma jää tyhjäksi pihapöydälle.
	var tx0 := ts * (hw + 0.3)
	var tx1 := ts * (hw + 5.0)
	var tz0 := -fz + 2.0
	var tz1 := fz + 0.5
	var ty: float = maxf(gl.call((tx0 + tx1) / 2.0, (tz0 + tz1) / 2.0), fy - 0.1)
	B.mesh(root, B.boxm(Vector3(tx1 - tx0, 0.12, tz1 - tz0)), Vector3((tx0 + tx1) / 2.0, ty + 0.06, (tz0 + tz1) / 2.0), wood.lightened(0.15))
	var y0 := ty + 0.12
	var rail := func(a: Vector3, b: Vector3) -> void:
		var d := b - a
		var rlen := d.length()
		var yaw := rad_to_deg(atan2(d.x, d.z))
		for yy: float in [0.5, 0.95]:
			B.mesh(root, B.boxm(Vector3(0.05, 0.08, rlen)), (a + b) / 2.0 + Vector3(0, yy, 0), wood, Vector3(0, yaw, 0))
		var n := maxi(1, int(rlen / 1.2))
		for k in n + 1:
			B.mesh(root, B.boxm(Vector3(0.08, 1.0, 0.08)), a.lerp(b, float(k) / n) + Vector3(0, 0.5, 0), wood.darkened(0.15))
	rail.call(Vector3(tx1, y0, tz0), Vector3(tx1, y0, tz1))
	rail.call(Vector3(tx0, y0, tz0), Vector3(tx1, y0, tz0))
	rail.call(Vector3(tx0 + ts * 1.6, y0, tz1), Vector3(tx1, y0, tz1))  # kioskin puolella aukko kulkuun
	# Pihapöydät penkkeineen: kaksi terassin perällä (toisessa aurinkovarjo) ja kolmas etukulmassa (manta_poyta),
	# jossa Mega Manta -haaste syödään (megamanta_game.gd). Pöydän kansi y0 + 0.765, penkkien istuin y0 + 0.465.
	var px := (tx0 + tx1) / 2.0
	for k in 3:
		var pz := tz0 + 1.6 + k * 2.6 if k < 2 else tz1 - 1.2
		B.mesh(root, B.boxm(Vector3(0.8, 0.05, 1.7)), Vector3(px, y0 + 0.74, pz), wood.lightened(0.1))
		for sx: float in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.3, 0.05, 1.7)), Vector3(px + sx * 0.7, y0 + 0.44, pz), wood)
			for ez: float in [-0.7, 0.7]:
				B.mesh(root, B.boxm(Vector3(0.06, 0.74, 0.06)), Vector3(px + sx * 0.3, y0 + 0.37, pz + ez), wood.darkened(0.2))
				B.mesh(root, B.boxm(Vector3(0.06, 0.42, 0.06)), Vector3(px + sx * 0.7, y0 + 0.21, pz + ez), wood.darkened(0.2))  # penkin jalka
		if k == 0:  # aurinkovarjo
			B.mesh(root, B.cyl(0.025, 0.025, 2.3), Vector3(px, y0 + 1.15, pz), steel)
			B.mesh(root, B.cyl(0.05, 1.3, 0.35, 8), Vector3(px, y0 + 2.35, pz), red)
	manta_poyta = root.transform * Vector3(px, y0, tz1 - 1.2)
	# Haasteen kehys (megamanta_game.gd): origo pöydän keskellä terassin lattian tasolla, -Z kioskin kylkeä kohti
	# (pelaaja istuu ulommalla penkillä z = +0.7 ja katsoo seinään), X pöydän pituussuunta (kioskin etupääty -ts * X).
	manta_ts = ts
	manta_root = root
	manta_frame = root.transform * Transform3D(Basis(Vector3(0, 0, -ts), Vector3.UP, Vector3(ts, 0, 0)), Vector3(px, y0, tz1 - 1.2))
	# Ennätystaulu kioskin kyljessä pöydän kohdalla (kyltti levynä, main.gd _manta_update kirjoittaa tekstin).
	await _henki("manta")
	var bt := B.sign_plate(root, "MEGA MANTA -HAASTE\nENNÄTYS\nJääkäri Heikkinen\n2 Mega Mantaa", Color(0.98, 0.96, 0.9),
		Color(0.7, 0.08, 0.06), 0.16, 30, red)
	bt.transform = Transform3D(Basis(Vector3(0, 0, -ts), Vector3.UP, Vector3(ts, 0, 0)), Vector3(ts * (hw + 0.035), fy + 2.0, tz1 - 1.55))  # ennen taulu ulkoni seinän reunan yli
	manta_board = bt
	manta_seller = seller
	# Iltaporukka klo 18–23 (main.gd näyttää): mopot ja tuunattu auto katoksen sivulla, nuoret juttelemassa.
	manta_porukka = Node3D.new()
	manta_porukka.name = "MantanIltaporukka"
	root.add_child(manta_porukka)
	var gp := Vector3(-ts * (hw + 2.4), 0, fz + 2.6)
	gp.y = gl.call(gp.x, gp.z)
	var Mopo: GDScript = load("res://scripts/mopo.gd")
	for k in 2:
		var mo := Node3D.new()
		manta_porukka.add_child(mo)
		mo.position = gp + Vector3(-ts * (1.9 + k * 0.95), 0, -0.6 + k * 0.4)
		mo.position.y = gl.call(mo.position.x, mo.position.z)
		mo.rotation.y = PI * 0.5 + k * 0.25
		Mopo.build_model(mo, ["sportti", "krossi"][k], [Color(0.1, 0.3, 0.72), Color(0.88, 0.88, 0.85)][k], {"tuki": true})
	var car_p := gp + Vector3(ts * 0.6, 0, 3.4)
	await _henki("manta")
	B.parked_car(manta_porukka, Vector3(car_p.x, gl.call(car_p.x, car_p.z), car_p.z), 90.0 + ts * 8.0, Color(0.1, 0.1, 0.12))
	var trng := RandomNumberGenerator.new()
	trng.seed = 1994
	for k in 4:
		var tl: Dictionary = Looks.TEENS[k % Looks.TEENS.size()].duplicate()
		if k == 3:
			tl = _tori_look(trng, false)
			tl["height"] = 1.72
		await _henki("manta")
		var t := Looks.make(manta_porukka, tl)
		var a := TAU * k / 4.0 + 0.4
		t.position = gp + Vector3(cos(a) * 0.85, 0, sin(a) * 0.85)
		t.position.y = gl.call(t.position.x, t.position.z) + 0.06  # maaston kolmiot ovat paikoin h():n yllä
		t.rotation.y = B.yaw_to(gp - t.position)
		t.play("Idle_Talking" if k % 2 == 0 else "Idle", 0.0)
		t.anim.advance(k * 0.7)
	manta_porukka_pos = root.transform * gp
	# Ei laserpuita haastepöydän ja porukan päälle (puu seisoi pöydän päässä).
	var tq := root.transform * Vector3(px, 0, tz1 - 1.2)
	_tree_clear_spots.append([Vector2(tq.x, tq.z), 3.2])
	_tree_clear_spots.append([Vector2(manta_porukka_pos.x, manta_porukka_pos.z), 3.5])
	manta_porukka.visible = false
	# Penkki kioskin seinustalla (Google-arvostelut 2024–25: "ulkosalla penkki").
	var bq := root.transform * Vector3(-ts * (hw + 0.5), 0, 1.0)
	_bench(self, Vector3(bq.x, h(bq.x, bq.z), bq.z), root.rotation.y + PI / 2.0)
	# Pysäköintipaikka (OSM 827706286, ilmakuvassa 2001 autoja) lähes täynnä ("piha täysi", arvostelut 2024–25).
	var cols := [Color(0.6, 0.1, 0.1), Color(0.85, 0.85, 0.82), Color(0.15, 0.25, 0.45), Color(0.25, 0.35, 0.2),
		Color(0.55, 0.5, 0.42), Color(0.1, 0.1, 0.12), Color(0.7, 0.6, 0.2)]
	var crng := RandomNumberGenerator.new()
	crng.seed = 2005
	var ncar := 0
	for pk: Dictionary in data.parkings:
		if int(pk.id) != 827706286:
			continue
		var poly := _pts(pk.pts)
		var ob := _obb(poly)
		var psz: Vector2 = ob.size
		var nxp := int(psz.x / 2.7)
		for k in nxp:
			if crng.randf() < 0.15:
				continue
			var p: Vector2 = (ob.center as Vector2) + (ob.ax as Vector2) * (-psz.x / 2.0 + (k + 0.5) * psz.x / nxp)
			if not Geometry2D.is_point_in_polygon(p, poly) or not _no_building(p, 1.5) or _ajoradalla(p):
				continue
			if (p - c).dot(fwd) < Lz / 2.0 + front_over + 2.5 and absf((p - c).dot(side)) < hw + 3.0:
				continue  # katoksen eteen tilaa
			var pay: Vector2 = ob.ay
			await _henki("manta")
			B.parked_car(self, Vector3(p.x, h(p.x, p.y), p.y), rad_to_deg(atan2(pay.x, pay.y)), cols[crng.randi() % cols.size()])
			ncar += 1
	spots["manta_paa"] = [root.transform * Vector3(hatch_x + 0.4, fy, fz + 0.8), "[E] Mantan Grilli: luukulta syötävää", 1.3]
	legend_places.append(["Mantan Grilli (Sudenpolku)", Vector3(c.x, 0, c.y) + Z3 * 12.0, -Z3])
	if B.diag():
		print("KAJAANI Mantan Grilli %s %.1f x %.1f, seinä %.2f harja +%.2f, etupääty %s, autoja %d, pöytäpaikka %s" % [c.round(), W, Lz, H, rise, Z3.round(), ncar, manta_poyta.round()])


## Mantan Grillin piste linja-autoaseman keskellä: grillihuone hallin rungon lovessa (x0..x1, syvyys gd julkisivusta
## fz), myyntiluukku auki laitureille päin, ulkotiski, kyltti luukun yllä, sisällä tiski, grilli ja huuva valossa,
## myyjä luukulla ja kaksi asiakasta jonossa. Paikallisesti +Z laitureille (hahmot katsovat oletuksena -Z).
func _grill_room(root: Node3D, x0: float, x1: float, gd: float, fz: float, fy: float, H: float, brown: Color, white: Color) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) / 2.0
	var red := Color(0.72, 0.14, 0.1)
	var steel := Color(0.74, 0.75, 0.77)
	var ow := 2.8  # luukun aukko
	var oy0 := fy + 1.0
	var oy1 := fy + 2.15
	var side := (w - ow) / 2.0
	B.mesh(root, B.boxm(Vector3(w, 1.0, 0.1)), Vector3(cx, fy + 0.5, fz), red)
	for sx: float in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(side, oy1 - oy0, 0.1)), Vector3(cx + sx * (ow + side) / 2.0, (oy0 + oy1) / 2.0, fz), white)
	B.mesh(root, B.boxm(Vector3(w, fy + H - 0.5 - oy1, 0.1)), Vector3(cx, (oy1 + fy + H - 0.5) / 2.0, fz), white)
	B.mesh(root, B.boxm(Vector3(w, 0.5, 0.16)), Vector3(cx, fy + H - 0.25, fz), brown)
	for sx: float in [-1.0, 1.0]:  # nurkkapuitteet lasiseinän tapaan
		B.mesh(root, B.boxm(Vector3(0.1, H, 0.16)), Vector3(cx + sx * w / 2.0, fy + H / 2.0, fz), brown)
	# Luukun karmit, sivuun liu'utettu lasi ja ulkotiski kannattimineen.
	for yy: float in [oy0, oy1]:
		B.mesh(root, B.boxm(Vector3(ow + 0.12, 0.06, 0.14)), Vector3(cx, yy, fz), brown)
	for sx: float in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.06, oy1 - oy0, 0.14)), Vector3(cx + sx * ow / 2.0, (oy0 + oy1) / 2.0, fz), brown)
	_glass_box(root, Vector3(ow / 2.0, oy1 - oy0 - 0.08, 0.03), Vector3(cx + ow / 4.0, (oy0 + oy1) / 2.0, fz - 0.07), Color(0.4, 0.48, 0.52))
	B.mesh(root, B.boxm(Vector3(ow + 0.2, 0.05, 0.42)), Vector3(cx, oy0 + 0.03, fz + 0.22), steel)
	for sx: float in [-0.4, 0.4]:
		B.mesh(root, B.boxm(Vector3(0.04, 0.3, 0.3)), Vector3(cx + sx * ow, oy0 - 0.15, fz + 0.18), steel.darkened(0.3))
	await _henki("grilli")
	var sp := Kyltit.valolaatikko(root, "MANTAN GRILLI", red, Color(1.0, 0.97, 0.9), {"font": 100, "fontti": "cooper", "syv": 0.16})
	sp.position = Vector3(cx, (oy1 + fy + H - 0.5) / 2.0, fz + 0.01)
	# Sisällä: tiski luukun takana, grilli ja rasvakeitin takaseinällä, huuva, lämmin valo.
	B.mesh(root, B.boxm(Vector3(ow, 0.95, 0.5)), Vector3(cx, fy + 0.48, fz - 0.35), steel)
	B.mesh(root, B.boxm(Vector3(w - 0.6, 0.9, 0.65)), Vector3(cx, fy + 0.45, fz - gd + 0.35), steel.darkened(0.1))
	B.mesh(root, B.boxm(Vector3(1.2, 0.04, 0.55)), Vector3(cx - 0.6, fy + 0.92, fz - gd + 0.35), Color(0.15, 0.15, 0.16))  # paistolevy
	B.mesh(root, B.boxm(Vector3(w - 0.4, 0.45, 0.8)), Vector3(cx, fy + H - 0.7, fz - gd + 0.45), steel)  # huuva
	B.mesh(root, B.boxm(Vector3(w - 0.3, 0.04, gd)), Vector3(cx, fy + 0.02, fz - gd / 2.0), Color(0.55, 0.5, 0.42))  # lattia
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(cx, fy + H - 0.5, fz - gd / 2.0)
	lamp.light_color = Color(1.0, 0.85, 0.65)
	lamp.light_energy = 1.4
	lamp.omni_range = 3.5
	root.add_child(lamp)
	# Törmäys julkisivun tasoon (luukusta ei kävellä sisään).
	var body := StaticBody3D.new()
	body.position = Vector3(cx, fy + H / 2.0, fz - 0.05)
	body.add_child(B.box_shape(Vector3(w, H, 0.2)))
	root.add_child(body)
	# Myyjä luukulla ja jonossa kaksi asiakasta.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1968
	await _henki("grilli")
	var seller := Looks.make(root, {"shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buzzed",
		"hair_color": Color(0.3, 0.22, 0.15), "height": 1.76})
	seller.position = Vector3(cx - 0.3, fy, fz - 0.85)
	seller.rotation.y = PI
	seller.play("Idle_Talking", 0.0)
	_crowd.append(seller)
	# Luukun oikea puoli jää pelaajalle (spots "manta").
	spots["manta"] = [root.transform * Vector3(cx + 0.8, fy, fz + 0.8), "[E] Mantan Grilli: luukulta syötävää", 1.3]
	for q in [2, 3]:  # jonon jatko lauantain lomamiehille (rikos/lomamiehet.gd): paikka ja suunta Kajaanin kehyksessä
		manta_jono.append([root.transform * Vector3(cx - 0.9 - q * 0.15, fy, fz + 0.85 + q * 0.95), root.rotation.y])
	for q in 2:
		await _henki("grilli")
		var cu := Looks.make(root, _tori_look(rng, true))
		cu.position = Vector3(cx - 0.9 - q * 0.15, fy, fz + 0.85 + q * 0.95)
		cu.play("Idle", 0.0)
		cu.anim.advance(rng.randf_range(0.0, 2.0))
		_crowd.append(cu)


## Puolisuunnikas X-Y-tasossa (alaleveys, yläleveys, korkeus), vastapäivään +Z:sta katsottuna.
func _trapezoid(bw: float, tw: float, hh: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-bw / 2.0, 0), Vector2(bw / 2.0, 0), Vector2(tw / 2.0, hh), Vector2(-tw / 2.0, hh)])


## Umpinainen kappale X-Y-poikkileikkauksista (sama pistemäärä) Z-akselia pitkin, päädyt kiinni. Kolmioiden kierto
## valitaan ulospäin osoittavan normaalin mukaan (Godot: etupuoli myötäpäivään), joten peilaus ei käännä pintoja.
func _loft(parent: Node3D, secs: Array, zs: Array, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n: int = (secs[0] as PackedVector2Array).size()
	for k in secs.size() - 1:
		var sa: PackedVector2Array = secs[k]
		var sb: PackedVector2Array = secs[k + 1]
		var za: float = zs[k]
		var zb: float = zs[k + 1]
		var ca := Vector2.ZERO
		for q in sa:
			ca += q
		ca /= n
		for i in n:
			var j := (i + 1) % n
			var out2 := ((sa[i] + sa[j]) / 2.0 - ca).normalized()
			var out := Vector3(out2.x, out2.y, 0)
			var A := Vector3(sa[i].x, sa[i].y, za)
			var Bv := Vector3(sa[j].x, sa[j].y, za)
			var C := Vector3(sb[j].x, sb[j].y, zb)
			var Dv := Vector3(sb[i].x, sb[i].y, zb)
			_tri(st, A, Bv, C, out)
			_tri(st, A, C, Dv, out)
	for e in [[0, -1.0], [secs.size() - 1, 1.0]]:
		var sec: PackedVector2Array = secs[e[0]]
		var zz: float = zs[e[0]]
		var dir: float = e[1] * signf(float(zs[zs.size() - 1]) - float(zs[0]))
		var tris := Geometry2D.triangulate_polygon(sec)
		for t in range(0, tris.size(), 3):
			_tri(st, Vector3(sec[tris[t]].x, sec[tris[t]].y, zz), Vector3(sec[tris[t + 1]].x, sec[tris[t + 1]].y, zz),
				Vector3(sec[tris[t + 2]].x, sec[tris[t + 2]].y, zz), Vector3(0, 0, dir))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.mat(col)
	parent.add_child(mi)
	return mi


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)


func _glass_box(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := B.mesh(parent, B.boxm(size), pos, col)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.6
	m.roughness = 0.08
	mi.material_override = m
	return mi


## Taksitolppa aseman kadun puolella: E -> taksi Hoikankankaan varuskuntaan (main.gd _varuskunta_taksi,
## retki_varuskunta.gd). Tolppa ajoradan reunassa 14 m aseman ovesta sivuun, kyltti TAKSI ja Hoikankangas-lisäkilpi.
func _build_prikaati_taksi() -> void:
	if not spots.has("asema"):
		return
	var a: Vector3 = spots.asema[0]
	var ns: Array = nearest_street(Vector2(a.x, a.z), true)
	var q: Vector2 = ns[0]
	if float(ns[2]) > 60.0:
		return
	var to_st := (q - Vector2(a.x, a.z)).normalized()
	var along := to_st.orthogonal()
	var at := q - to_st * 3.0 + along * 14.0
	if not _no_building(at, 1.0):
		at = q - to_st * 3.0 - along * 14.0
	# Nurmelle jalkakäytävän viereen, ei kävelyreittien risteykseen: lähin päällystämätön kohta.
	var paras := INF
	var at0 := at
	for da in range(-16, 17):
		for dt in range(-6, 13):
			var c := at0 + along * da * 0.5 - to_st * dt * 0.5
			var hinta := c.distance_to(at0)
			if hinta < paras and _free_spot(c, 0.5):
				paras = hinta
				at = c
	var y := h(at.x, at.y)
	Merkit.tolpassa(self, Vector3(at.x, y, at.y), Vector3(-to_st.x, 0, -to_st.y), ["taksi"], 2.8)  # luettava jalkakäytävältä ja asemalta
	var sub := B.sign_plate(self, "Hoikankangas · Kainuun prikaati", Color(0.97, 0.97, 0.95), Color(0.1, 0.2, 0.12), 0.24, 40, Color(0.1, 0.2, 0.12), "virallinen", {"yksi": true})
	sub.position = Vector3(at.x, y + 2.05, at.y)
	sub.rotation.y = atan2(-to_st.x, -to_st.y)
	Kyltit.tolppaan(sub)
	var sp := at - to_st * 1.2
	spots["prikaati"] = [Vector3(sp.x, h(sp.x, sp.y), sp.y), "[E] Taksi Hoikankankaalle, Kainuun prikaatin portille (8 mk meno-paluu)", 2.2]


# --- Puut, kalusteet ja ihmiset ----------------------------------------------------------------------------------

func _free_spot(p: Vector2, r: float) -> bool:
	if _paved_at(p.x, p.y) > 0 or is_water(p.x, p.y) or code_at(p.x, p.y) == RAIL:
		return false
	for k in 4:
		var q := p + Vector2(cos(k * PI / 2.0), sin(k * PI / 2.0)) * r
		if _paved_at(q.x, q.y) > 0:
			return false
	return _no_building(p, r + 1.0)


var _bld_grid := {}


## Onko pysäköity auto ajoradalla (V-623): OSM:n parkkialue ulottuu paikoin kadun yli, jolloin auto jäi poikittain kadulle.
## Autokatujen janat 40 m:n ruudukossa, rakennetaan kerran.
var _katuruudut := {}


func _ajoradalla(p: Vector2) -> bool:
	if _katuruudut.is_empty():
		for r: Dictionary in data.roads:
			if not r.type in ["trunk", "trunk_link", "primary", "primary_link", "secondary", "secondary_link", "tertiary", "tertiary_link",
					"unclassified", "residential", "living_street"]:
				continue
			var pts := _pts(r.pts)
			for i in pts.size() - 1:
				var bb := Rect2(pts[i], Vector2.ZERO).expand(pts[i + 1]).grow(11.0)
				for gx in range(floori(bb.position.x / 40.0), floori(bb.end.x / 40.0) + 1):
					for gy in range(floori(bb.position.y / 40.0), floori(bb.end.y / 40.0) + 1):
						(_katuruudut.get_or_add(Vector2i(gx, gy), []) as Array).append([pts[i], pts[i + 1], float(r.get("w", 7.0)) / 2.0 + 3.9])
	for s: Array in _katuruudut.get(Vector2i(floori(p.x / 40.0), floori(p.y / 40.0)), []):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) < float(s[2]):  # ajoradan puolikas, auton keula 2,2 m ja vara
			return true
	return false


func _no_building(p: Vector2, r: float) -> bool:
	if _bld_grid.is_empty():
		for i in _bld_polys.size():
			var poly: PackedVector2Array = _bld_polys[i]
			var lo := Vector2(INF, INF)
			var hi := -lo
			for q in poly:
				lo = lo.min(q)
				hi = hi.max(q)
			for gj in range(floori(lo.y / 25.0), floori(hi.y / 25.0) + 1):
				for gi in range(floori(lo.x / 25.0), floori(hi.x / 25.0) + 1):
					var k := Vector2i(gi, gj)
					if not _bld_grid.has(k):
						_bld_grid[k] = []
					_bld_grid[k].append(i)
	var c := Vector2i(floori(p.x / 25.0), floori(p.y / 25.0))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for i: int in _bld_grid.get(c + Vector2i(di, dj), []):
				var poly: PackedVector2Array = _bld_polys[i]
				if Geometry2D.is_point_in_polygon(p, poly):
					return false
				for k in poly.size():
					if Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()]).distance_to(p) < r:
						return false
	return true


## Puut: OSM:n yksittäiset puut, puistoihin ja nurmille koivuja ja vaahteroita harvakseltaan, metsiköihin tiheämmin
## mäntyä ja kuusta (Kajaaninjoen rantametsät). Puistoissa puut eivät seiso polulla.
## Puut laserkeilauksesta (MML 2020) ja lajit VMI:stä: tools/kartta/kajaani_puut.py -> assets/kajaani/puut.bin
## (ONP3, kuten mökin ja Vaalan metsät). Leivonta rajaa talot, kadut, parkit ja aukiot; käsin sijoitetut kohteet
## (Hupari niityllä, patsaat) raivataan tässä _tree_clear_spots-ympyröistä. Ilman tiedostoa vanha arvonta.
const TREES_PATH := "res://assets/kajaani/puut.bin"
var _tree_clear_spots: Array = []  # [keskipiste Vector2, säde m]: ei laserpuita (maamerkit rakennetaan ennen puita)


## 2001 jälkeen metsään rakennettujen talojen (kartta.json dropped, syy "ilmakuvassa 2001") paikalle 90-luvun metsä:
## laserpuut ovat nykyisiltä pihoilta, joten pohjaan arvotaan mänty-kuusi-koivumetsä 5 m välein (ilmakuva 2001).
func _build_dropped_forest() -> void:
	var trees: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2001
	for e: Array in data.dropped:
		if str(e[2]).find("ilmakuvassa 2001") < 0 and str(e[2]).find("ilmakuva 2001: metsää") < 0:
			continue
		var pts := PackedVector2Array()
		for q: Array in e[3]:
			pts.append(Vector2(q[0], q[1]))
		var bb := Rect2(pts[0], Vector2.ZERO)
		for q in pts:
			bb = bb.expand(q)
		var z := bb.position.y + 2.0
		while z < bb.end.y:
			var x := bb.position.x + 2.0
			while x < bb.end.x:
				var p := Vector2(x + rng.randf_range(-1.8, 1.8), z + rng.randf_range(-1.8, 1.8))
				if Geometry2D.is_point_in_polygon(p, pts) and not is_water(p.x, p.y):
					var r := rng.randf()
					var sp := Forest.PINE if r < 0.45 else (Forest.SPRUCE if r < 0.8 else Forest.BIRCH)
					trees.append({"pos": Vector3(p.x, h(p.x, p.y), p.y), "h": rng.randf_range(11.0, 20.0), "sp": sp})
				x += 5.0
			z += 5.0
	if trees.is_empty():
		return
	var f := Forest.new()
	f.name = "PudotettujenTalojenMetsa"
	add_child(f)
	f.load_list(trees, 2001)


func _build_trees() -> void:
	if FileAccess.file_exists(TREES_PATH):
		var lf := Forest.new()
		lf.name = "KajaaninPuut"
		add_child(lf)
		var gr := grid_rect()
		var cell := 2.0
		var cnx := int(gr.size.x / cell) + 1
		var cnz := int(gr.size.y / cell) + 1
		var mask := PackedByteArray()
		mask.resize(cnx * cnz)
		# Kauppatori on avoin aukio: laserpuu torin keskellä jumitti mopon (V-93, `scene kajaani_mopo`).
		_tree_clear_spots.append([TORI, 22.0])
		for sp: Array in _tree_clear_spots:
			var c: Vector2 = sp[0]
			var r: float = sp[1]
			for j in range(maxi(0, int((c.y - r - gr.position.y) / cell)), mini(cnz, int((c.y + r - gr.position.y) / cell) + 1)):
				for i in range(maxi(0, int((c.x - r - gr.position.x) / cell)), mini(cnx, int((c.x + r - gr.position.x) / cell) + 1)):
					if (gr.position + Vector2(i + 0.5, j + 0.5) * cell).distance_to(c) < r:
						mask[j * cnx + i] = 1
		# Rakenteiden läpi kasvavat laserpuut pois (--scene=kajaani_mopovideo --mv=puut): leivonta (kajaani_puut.py) ei
		# rajaa siltoja (puu sillan alla kasvoi kannen läpi, mm. Linnansilta) eikä pelin omia rakenteita, ja kartan reunan
		# kadut jäivät maskin ulkopuolelle. Raivaus: ajoradat ja siltojen kannet (+0,6 m) sekä tervakanava seinineen.
		var segs: Array = []  # [a, b, puolileveys]
		var seen := {}
		for cell_segs: Array in _road_grid.values():  # samat ruudukkoon rajatut janat kuin piirretyssä kadussa
			for sg0: Array in cell_segs:
				if not sg0[5] or seen.has(sg0):
					continue
				seen[sg0] = true
				segs.append([sg0[0], sg0[1], float(sg0[2]) + 0.3])
		for br: Array in _bridges:
			segs.append([Vector2((br[0] as Vector3).x, (br[0] as Vector3).z), Vector2((br[1] as Vector3).x, (br[1] as Vector3).z), float(br[2]) + 0.6])
		segs.append([CANAL_A, CANAL_B, CANAL_HALF + 2.2])  # seinän reunus ulottuu CANAL_HALF + 1,6 m:iin
		for sg: Array in segs:
			await _henki("puiden raivaus")
			var sa: Vector2 = sg[0]
			var sb: Vector2 = sg[1]
			var hw: float = sg[2] + cell * 0.71  # ruudun keskipisteestä: koko ruutu, jonka osa on kaistalla
			var lo := Vector2(minf(sa.x, sb.x), minf(sa.y, sb.y)) - Vector2(hw, hw)
			var hi := Vector2(maxf(sa.x, sb.x), maxf(sa.y, sb.y)) + Vector2(hw, hw)
			for j in range(maxi(0, int((lo.y - gr.position.y) / cell)), mini(cnz, int((hi.y - gr.position.y) / cell) + 1)):
				for i in range(maxi(0, int((lo.x - gr.position.x) / cell)), mini(cnx, int((hi.x - gr.position.x) / cell) + 1)):
					var q := gr.position + Vector2(i + 0.5, j + 0.5) * cell
					if Geometry2D.get_closest_point_to_segment(q, sa, sb).distance_to(q) < sg[2] + 0.5 * cell:
						mask[j * cnx + i] = 1
		# Liikuntapuiston kenttä ja rata (V-143): latvusmallin puut ovat myöhemmältä ajalta tai kentän reunoilta.
		var lp_r := LP_SADE + LP_RADAT * LP_RATA_L + 2.0
		for j in range(maxi(0, int((LP_C.y - 100.0 - gr.position.y) / cell)), mini(cnz, int((LP_C.y + 100.0 - gr.position.y) / cell) + 1)):
			for i in range(maxi(0, int((LP_C.x - 60.0 - gr.position.x) / cell)), mini(cnx, int((LP_C.x + 60.0 - gr.position.x) / cell) + 1)):
				var d := gr.position + Vector2(i + 0.5, j + 0.5) * cell - LP_C
				var u := d.dot(LP_U)
				if Vector2(d.dot(LP_U.orthogonal()), u - clampf(u, -LP_SUORA / 2.0, LP_SUORA / 2.0)).length() < lp_r:
					mask[j * cnx + i] = 1
		var clear := {"mask": mask, "x0": gr.position.x, "z0": gr.position.y, "cell": cell, "nx": cnx, "nz": cnz, "maa": h}  # maa: V-247
		if lf.load_data(TREES_PATH, clear):
			if B.diag():
				print("KAJAANI puita laserista %d" % lf.count)
			_build_dropped_forest()
			return
		lf.queue_free()
	var trees: Array = []
	for t in data.trees:
		var p := Vector2(t[0], t[1])
		trees.append({"pos": Vector3(p.x, h(p.x, p.y), p.y), "h": _rng.randf_range(9.0, 15.0), "sp": Forest.BIRCH})
	var step := 7.0
	var pr := play_rect().grow(60.0)
	var z := pr.position.y
	while z < pr.end.y:
		var x := pr.position.x
		while x < pr.end.x:
			var p := Vector2(x + _rng.randf_range(-3.0, 3.0), z + _rng.randf_range(-3.0, 3.0))
			x += step
			var c := code_at(p.x, p.y)
			var chance := 0.0
			match c:
				FOREST:
					chance = 0.75
				GRASS:
					chance = 0.16
				YARD:
					chance = 0.07
			if _rng.randf() > chance or not _free_spot(p, 2.0):
				continue
			var r := _rng.randf()
			var sp: int
			if c == FOREST:
				sp = Forest.PINE if r < 0.4 else (Forest.SPRUCE if r < 0.7 else (Forest.BIRCH if r < 0.9 else Forest.BUSH))
			else:
				sp = Forest.BIRCH if r < 0.55 else (Forest.ASPEN if r < 0.7 else (Forest.SPRUCE if r < 0.8 else Forest.BUSH))
			var hh := _rng.randf_range(1.2, 2.8) if sp == Forest.BUSH else _rng.randf_range(8.0, 18.0)
			trees.append({"pos": Vector3(p.x, h(p.x, p.y), p.y), "h": hh, "sp": sp})
		z += step
	if trees.is_empty():
		return
	var f := Forest.new()
	f.name = "KajaaninPuut"
	add_child(f)
	f.load_list(trees, 1651)


## Onko p jonkin ajoradan (myös huoltotiet) päällä tai margin m lähempänä sen reunaa?
func _on_carriageway(p: Vector2, margin: float) -> bool:
	var c := Vector2i(floori(p.x / 25.0), floori(p.y / 25.0))
	for dj in range(-1, 2):
		for di in range(-1, 2):
			for sg: Array in _road_grid.get(c + Vector2i(di, dj), []):
				if not sg[5]:
					continue
				var q := Geometry2D.get_closest_point_to_segment(p, sg[0], sg[1])
				if q.distance_to(p) < float(sg[2]) + margin:
					return true
	return false


## Onko piste jonkin sisäänkäynnin (spots) edessä: pylväs siinä peittäisi oven ja olisi tiellä.
func _oven_edessa(p: Vector2) -> bool:
	for id: String in spots:
		var q: Vector3 = spots[id][0]
		if absf(q.x - p.x) < 2.6 and absf(q.z - p.y) < 2.6:
			return true
	return false


## Katuvalot (pylväs ja pitkä lyhty) autokatujen varteen 28 m välein, kadunnimikyltit risteyksiin ja parkkeihin
## 90-luvun autoja.
func _build_furniture() -> void:
	var placed_g := {}  # 10 m ruutu -> valot (vähintään 10 m väli)
	var signs := 0
	var named := {}
	# 70–80-luvun puomivalaisin (valokuvat 1978–1991): harmaa kartiopylväs ja ylöspäin kaartuva puomi.
	var grey := Color(0.6, 0.62, 0.62)
	var lamp_parts := [[B.cyl(0.07, 0.12, 8.0, 8), Vector3(0, 4.0, 0), grey]]
	for k in 5:
		var a0 := k / 5.0
		var a1 := (k + 1) / 5.0
		var p0 := Vector3(0, 7.8 + sin(a0 * PI * 0.5) * 0.6, a0 * 1.9)
		var p1 := Vector3(0, 7.8 + sin(a1 * PI * 0.5) * 0.6, a1 * 1.9)
		var mid := (p0 + p1) / 2.0
		var ang := rad_to_deg(atan2(p1.y - p0.y, p1.z - p0.z))
		lamp_parts.append([B.boxm(Vector3(0.08, 0.08, p0.distance_to(p1) + 0.04)), mid, grey, Vector3(deg_to_rad(-ang), 0, 0)])
	lamp_parts.append([B.boxm(Vector3(0.32, 0.16, 0.6)), Vector3(0, 8.3, 2.1), Color(0.35, 0.36, 0.37)])
	lamp_parts.append([B.boxm(Vector3(0.26, 0.04, 0.5)), Vector3(0, 8.2, 2.1), Color(1.0, 0.95, 0.8)])
	var lamp_mesh := _parts_mesh(lamp_parts)
	for r: Dictionary in data.roads:
		await _henki("valot ja kadunnimet")
		if not r.type in ["primary", "secondary", "tertiary", "residential", "trunk", "unclassified", "pedestrian"]:
			continue
		var pts := _pts(r.pts)
		var half := float(r.w) / 2.0 + 1.0
		var acc := 0.0
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var seg := a.distance_to(b)
			if seg < 0.1:
				continue
			var d := (b - a) / seg
			var n := d.orthogonal()
			var t := fposmod(-acc, 28.0)
			while t < seg:
				var p := a + d * t + n * half
				for siirto: float in [4.0, -4.0, 7.0]:  # oven edestä kadun suuntaan sivuun (V-650, Valjus)
					if not _oven_edessa(p):
						break
					p = a + d * clampf(t + siirto, 0.0, seg) + n * half
				# Ei toisen (tai saman kaartuvan) kadun ajoradalle: risteyksissä reunapiste osui poikkikadun keskelle.
				if play_rect().grow(80.0).has_point(p) and _no_building(p, 0.8) and not is_water(p.x, p.y) and not _on_carriageway(p, 0.5) and not _oven_edessa(p):
					var gk := Vector2i(floori(p.x / 10.0), floori(p.y / 10.0))
					var close := false
					for dj in range(-1, 2):
						for di in range(-1, 2):
							for q: Vector2 in placed_g.get(gk + Vector2i(di, dj), []):
								if q.distance_squared_to(p) < 100.0:
									close = true
					if not close:
						if not placed_g.has(gk):
							placed_g[gk] = []
						placed_g[gk].append(p)
						_lamps.append(Transform3D(Basis(Vector3.UP, atan2(-n.x, -n.y)), Vector3(p.x, h(p.x, p.y), p.y)))
				t += 28.0
			acc += seg
		# Kadunnimikyltti kadun alkuun (kerran nimeä kohti läheltä keskustaa).
		if r.name != "" and not named.has(r.name) and pts[0].distance_to(TORI) < 700.0 and signs < 60:
			var a2 := pts[0]
			var d2 := (pts[1] - pts[0]).normalized()
			var sp := a2 + d2 * 5.0 + d2.orthogonal() * (half + 0.6)
			if sp.distance_to(_lehti_kyltti) < 7.0:
				sp += d2 * 10.0
			for k in 8:  # Linnansillan kaiteen ja pylväiden ohi (Ahontie alkaa sillan päästä)
				if not _ls_built:
					break
				var lt := (sp - _ls_a).dot(_ls_d)
				if lt < -4.0 or lt > _ls_len + 4.0 or absf((sp - _ls_a).dot(_ls_n)) > 12.0:
					break
				sp += d2 * 4.0
			if _no_building(sp, 0.6) and not _on_carriageway(sp, 0.3):
				named[r.name] = true
				signs += 1
				B.street_sign(self, Vector3(sp.x, h(sp.x, sp.y), sp.y), r.name, atan2(d2.x, d2.y) - PI / 2.0)
	_multimesh(lamp_mesh, _lamps, null, 350.0)
	var paat := PackedVector3Array()
	for xf in _lamps:
		paat.append(xf * Vector3(0, 8.17, 2.1))
	Katuvalot.lisaa(self, paat)  # valo illalla ja yöllä
	await _henki("valojen verkko")
	_build_crossings()
	await _henki("suojatiet")
	# Parkkipaikoille autoja (90-luvun värit), osa paikoista tyhjinä.
	var cols := [Color(0.6, 0.1, 0.1), Color(0.85, 0.85, 0.82), Color(0.15, 0.25, 0.45), Color(0.25, 0.35, 0.2),
		Color(0.55, 0.5, 0.42), Color(0.1, 0.1, 0.12), Color(0.7, 0.6, 0.2)]
	var cars := 0
	# Lähimmät parkit ensin (Raatihuoneentorin 90-luvun parkki ja keskusta), ettei raja täyty laitamilla.
	var pks: Array = data.parkings.duplicate()
	var mid := Vector2(-330.0, -660.0)  # Kauppakadun puoliväli Kauppatorin ja Raatihuoneentorin välissä
	pks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := int(a.id) == 41674483  # Raatihuoneentori (90-luvun parkki) aina ensin
		var rb := int(b.id) == 41674483
		if ra != rb:
			return ra
		return Vector2(a.pts[0][0], a.pts[0][1]).distance_to(mid) < Vector2(b.pts[0][0], b.pts[0][1]).distance_to(mid))
	var raati := 0
	_plan_pilluralli()
	for pk: Dictionary in pks:
		await _henki("parkkiautot")
		var poly := _pts(pk.pts)
		if poly.size() < 4 or cars > 200 or int(pk.get("bus", 0)) == 1:
			continue
		var before := cars
		var c := Vector2.ZERO
		for q in poly:
			c += q
		c /= poly.size()
		if c.distance_to(TORI) > 900.0:
			continue
		var obb := _obb(poly)
		var ax: Vector2 = obb.ax
		var ay: Vector2 = obb.ay
		var sz: Vector2 = obb.size
		var nx := int(sz.x / 2.7)
		var row := 0.0 if sz.y < 11.0 else -sz.y / 4.0
		for rr in (1 if sz.y < 11.0 else 2):
			for k in nx:
				if _rng.randf() < 0.45:
					continue
				var p: Vector2 = (obb.center as Vector2) + ax * (-sz.x / 2.0 + (k + 0.5) * sz.x / nx) + ay * (row + rr * sz.y / 2.0)
				if not Geometry2D.is_point_in_polygon(p, poly) or not _no_building(p, 1.5) or _ajoradalla(p):
					continue
				if pilluralli_spot != Vector3.INF and p.distance_to(Vector2(pilluralli_spot.x, pilluralli_spot.z)) < PILLURALLI_VARAUS:
					continue  # pillurallin autoille ja porukalle tilaa (rikos/pilluralli.gd)
				var yaw := atan2(ay.x, ay.y) + (PI if rr == 1 else 0.0)
				B.parked_car(self, Vector3(p.x, h(p.x, p.y), p.y), rad_to_deg(yaw), cols[_rng.randi() % cols.size()])
				await _henki("parkkiauto")
				cars += 1
		if int(pk.id) == 41674483:
			raati = cars - before
	if B.diag():
		print("KAJAANI parkkiautoja %d, Raatihuoneentorilla %d" % [cars, raati])


# --- Pilluralli (#16, rikos/pilluralli.gd) ----------------------------------------------------------------------
## Nuoret ajelevat tuunatuilla autoilla keskustan kierrosta ja kokoontuvat Raatihuoneentorin parkkiin (90-luvun parkki,
## OSM 41674483) Kauppakatu 30:n liiketalon (1971, myöhemmin S-market) eteen. Muistitieto (suomi24 "Komiahom Teboil",
## "Ajanviettoa Kajaanin malliin"): Kauppakatua ajettiin edestakaisin, kierros Lönnrotinkadulta Kauppakadulle ja
## Pohjolankadun kautta takaisin, ja ilta päättyi jonoon S-marketin parkkiin. Kauppakadulta Pohjolankadulle käännytään
## Kirkkokatua: Linnankatu ei OSM:ssä yhdy autokatuna Kauppakatuun Raatihuoneentorin kohdalla. Paikallinen kehys: pilluralli_spot = autorivin keskikohta parkissa,
## pilluralli_out = suunta liiketalosta parkkiin (autojen keula), pilluralli_kauppa = liiketalon ovi parkin puolella.
const PILLURALLI_PARKKI := 41674483
const PILLURALLI_TALO := -30
const PILLURALLI_VARAUS := 13.0  # parkkiautot eivät tule tätä lähemmäs autorivin keskikohtaa
## Kierroksen kulmat (paikallinen xz): Lönnrotinkatu x Kauppakatu, Kauppakatu x Kirkkokatu, Kirkkokatu x Pohjolankatu,
## Pohjolankatu x Lönnrotinkatu (OSM-katujen yhteiset pisteet, kartta.json).
const PILLURALLI_KULMAT := [Vector2(-216.8, -517.8), Vector2(-393.4, -705.5), Vector2(-472.7, -634.1), Vector2(-296.8, -443.4)]
var pilluralli_spot := Vector3.INF
var pilluralli_out := Vector3(0, 0, 1)
var pilluralli_kauppa := Vector3.INF
var pilluralli_kauppa_out := Vector3(0, 0, 1)
var _pilluralli_reitti := PackedVector3Array()


## Autorivin paikka ja kaupan ovi: parkin se reuna (vähintään 8 m), joka on lähimpänä liiketaloa, ja sen sisäänpäin
## osoittava normaali (out). Ovi liiketalon seinään reunan keskikohtaa vastapäätä ja autorivi parkin sisään reunan
## suuntaisesti. Ovi ja kohde "pk_kauppa" (main.gd -> rikos/pilluralli.gd).
func _plan_pilluralli() -> void:
	var pk := {}
	for p0: Dictionary in data.parkings:
		if int(p0.id) == PILLURALLI_PARKKI:
			pk = p0
	var bd := _bld(PILLURALLI_TALO)
	if pk.is_empty() or bd.is_empty():
		return
	var poly := _pts(pk.pts)
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= poly.size()
	var kp := _pts(bd.pts)
	var near_k := func(q: Vector2) -> Vector2:
		var bq := q
		var bdist := INF
		for i in kp.size():
			var cq := Geometry2D.get_closest_point_to_segment(q, kp[i], kp[(i + 1) % kp.size()])
			if cq.distance_to(q) < bdist:
				bdist = cq.distance_to(q)
				bq = cq
		return bq
	var best := INF
	var ea := Vector2.ZERO
	var eb := Vector2.ZERO
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if a.distance_to(b) < 8.0:
			continue
		var m := (a + b) / 2.0
		var d: float = (near_k.call(m) as Vector2).distance_to(m)
		if d < best:
			best = d
			ea = a
			eb = b
	if best == INF:
		return
	var mid := (ea + eb) / 2.0
	var along := (eb - ea).normalized()
	var out := along.orthogonal()
	if out.dot(c - mid) < 0.0:
		out = -out
	var wall: Vector2 = near_k.call(mid)
	var door := wall + out * 0.05
	pilluralli_kauppa = Vector3(door.x, h(door.x, door.y), door.y)
	pilluralli_kauppa_out = Vector3(out.x, 0, out.y)
	spots["pk_kauppa"] = [pilluralli_kauppa + pilluralli_kauppa_out * 1.4, "[E] Kauppa: kymppikassi ja muuta", 1.8]
	# Ovi seinään: lasipariovi alumiinikarmein (liiketalon näyteikkunarivin keskellä).
	var dr := Node3D.new()
	dr.position = pilluralli_kauppa
	dr.rotation.y = atan2(out.x, out.y)  # +Z ulos parkkiin
	add_child(dr)
	B.mesh(dr, B.boxm(Vector3(2.0, 2.3, 0.08)), Vector3(0, 1.15, 0.02), Color(0.72, 0.74, 0.76))
	B.mesh(dr, B.boxm(Vector3(0.86, 2.08, 0.04)), Vector3(-0.45, 1.06, 0.06), Color(0.16, 0.2, 0.24))
	B.mesh(dr, B.boxm(Vector3(0.86, 2.08, 0.04)), Vector3(0.45, 1.06, 0.06), Color(0.16, 0.2, 0.24))
	for sx in [-1.0, 1.0]:
		B.mesh(dr, B.boxm(Vector3(0.03, 0.5, 0.04)), Vector3(sx * 0.1, 1.05, 0.1), Color(0.85, 0.86, 0.88))  # vetimet
	# Autorivi: reunan keskeltä parkin sisään niin, että rivi (±6 m) ja autojen keulat (4 m) ovat parkin sisällä;
	# perien taakse jää porukalle tilaa reunan puolelle.
	var row := mid + out * 10.0
	for k in 20:
		var q := mid + out * (9.5 + k * 0.5)
		if Geometry2D.is_point_in_polygon(q + out * 3.0, poly) and Geometry2D.is_point_in_polygon(q + along * 6.0, poly) \
				and Geometry2D.is_point_in_polygon(q - along * 6.0, poly) and Geometry2D.is_point_in_polygon(q - out * 2.5, poly):
			row = q
			break
	pilluralli_spot = Vector3(row.x, h(row.x, row.y), row.y)
	pilluralli_out = Vector3(out.x, 0, out.y)
	if B.diag():
		print("KAJAANI pilluralli: rivi %s, ovi %s, parkin reuna %.1f m, %.1f m talosta" % [pilluralli_spot.round(), pilluralli_kauppa.round(), ea.distance_to(eb), best])


## Kierros (maailman kehys, 2 m:n välein, kadun keskiviiva ja korkeus drive_y): liikenteen katuverkkoa kulmasta kulmaan
## (street_route). Ensimmäinen piste on kierroksen alku Lönnrotinkadun ja Kauppakadun kulmassa.
func pilluralli_reitti() -> PackedVector3Array:
	if not _pilluralli_reitti.is_empty() or _g_nodes.is_empty():
		return _pilluralli_reitti
	var raw := PackedVector2Array()
	for i in PILLURALLI_KULMAT.size():
		var seg := street_route(PILLURALLI_KULMAT[i], PILLURALLI_KULMAT[(i + 1) % PILLURALLI_KULMAT.size()])
		for q in seg:
			if raw.is_empty() or raw[raw.size() - 1].distance_to(q) > 0.5:
				raw.append(q)
	if raw.size() < 4:
		return _pilluralli_reitti
	raw.append(raw[0])
	var acc := 0.0
	var next := 0.0
	for i in raw.size() - 1:
		var a := raw[i]
		var b := raw[i + 1]
		var L := a.distance_to(b)
		while next <= acc + L:
			var q := a.lerp(b, (next - acc) / maxf(L, 0.001))
			_pilluralli_reitti.append(to_global(Vector3(q.x, drive_y(q.x, q.y), q.y)))
			next += 2.0
		acc += L
	if B.diag():
		print("KAJAANI pillurallin kierros %.0f m, %d pistettä" % [acc, _pilluralli_reitti.size()])
	return _pilluralli_reitti


# --- Suojatiet, suojatiemerkit ja liikennevalot -----------------------------------------------------------------

## Keskustan risteykset, joihin suojatiet maalataan (katukuvat 2009–2021: leveät valkoiset raidat ja siniset
## suojatiemerkit molemmin puolin; havainnot ks. docs/pelin-sisalto.md). Liikennevalot vain Anttilan kulmassa
## (Kauppakatu × Lönnrotinkatu, Anttila 2008 ja 2014: keltamustat opastinpylväät ja ulokepuomi), joka oli jo
## 90-luvulla keskustan vilkkain risteys.
const CROSSINGS := [["Kauppakatu", "Kirkkokatu"], ["Kauppakatu", "Koivukoskenkatu"], ["Kauppakatu", "Lönnrotinkatu"],
	["Kauppakatu", "Linnankatu"], ["Kauppakatu", "Pohjolankatu"], ["Kirkkokatu", "Pohjolankatu"]]
const SIGNAL_CROSSING := ["Kauppakatu", "Lönnrotinkatu"]
const SIGN_BLUE := Color(0.05, 0.3, 0.68)
var signal_heads: Array = []  # [punainen, keltainen, vihreä, suunta 0/1] valojen vaihtoon


## Nimettyjen katujen leikkauspisteet: [piste, suunta a, leveys a, suunta b, leveys b].
func _junctions(na: String, nb: String) -> Array:
	var out: Array = []
	for ra: Dictionary in data.roads:
		if ra.name != na:
			continue
		var pa := _pts(ra.pts)
		for rb: Dictionary in data.roads:
			if rb.name != nb:
				continue
			var pb := _pts(rb.pts)
			for i in pa.size() - 1:
				for j in pb.size() - 1:
					var x: Variant = Geometry2D.segment_intersects_segment(pa[i], pa[i + 1], pb[j], pb[j + 1])
					if x == null:
						continue
					var p: Vector2 = x
					var dup := false
					for o: Array in out:
						if (o[0] as Vector2).distance_to(p) < 20.0:
							dup = true
					if not dup:
						out.append([p, (pa[i + 1] - pa[i]).normalized(), float(ra.w), (pb[j + 1] - pb[j]).normalized(), float(rb.w)])
	return out


## Onko kadulla name ajorataa kohdassa p (keskiviivan etäisyys alle puolen leveyden).
func _on_named(p: Vector2, name: String) -> bool:
	for r: Dictionary in data.roads:
		if r.name != name:
			continue
		var pts := _pts(r.pts)
		for i in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p) < float(r.w) / 2.0:
				return true
	return false


func _build_crossings() -> void:
	var root := Node3D.new()
	root.name = "Suojatiet"
	add_child(root)
	var stripe_parts: Array[Transform3D] = []
	var sign_at: Array[Transform3D] = []
	var n_cross := 0
	for pair: Array in CROSSINGS:
		for jn: Array in _junctions(pair[0], pair[1]):
			var p: Vector2 = jn[0]
			# Kummankin kadun kummallekin haaralle suojatie toisen kadun reunan taakse.
			for arm: Array in [[jn[1], jn[2], jn[4], pair[0]], [jn[3], jn[4], jn[2], pair[1]]]:
				var d: Vector2 = arm[0]
				var w: float = arm[1]
				var other_w: float = arm[2]
				for s: float in [-1.0, 1.0]:
					var c: Vector2 = p + d * s * (other_w / 2.0 + 2.2)
					if not _on_named(c + d * s * 3.0, arm[3]):
						continue
					n_cross += 1
					var n := d.orthogonal()
					# Raidat ajosuunnan suuntaisina 0,5 m leveinä 1,0 m välein, suojatien leveys 3 m.
					var k := -w / 2.0 + 0.6
					while k < w / 2.0 - 0.5:
						# Maastoon sovitettu nauha asfaltin (nosto 0,08) päälle kuten torin pysäköintiviivat.
						var q := c + n * k
						_ribbon(_strip("dash"), PackedVector2Array([q - d * 1.5, q + d * 1.5]), 0.25, 0.11)
						stripe_parts.append(Transform3D())
						k += 1.0
					# Suojatiemerkit kummallekin reunalle, kuva tulevaa liikennettä kohti.
					for side: float in [-1.0, 1.0]:
						var sp := c + n * side * (w / 2.0 + 0.7)
						if not _no_building(sp, 0.4):
							continue
						sign_at.append(Transform3D(Basis(Vector3.UP, atan2(d.x * s, d.y * s)), Vector3(sp.x, h(sp.x, sp.y), sp.y)))
	if not stripe_parts.is_empty():
		_add_strips(_commit_strips_only())
	if not sign_at.is_empty():
		_multimesh(_crossing_sign_mesh(), sign_at, null, 200.0)
	_build_signals()
	_build_street_props()
	if B.diag():
		print("KAJAANI suojateitä %d, merkkejä %d" % [n_cross, sign_at.size()])


## Keskustan katukalusteet katukuvien mukaan (Kauppakatu 2012–2014, Suutari 1989, kaupungintalo 1961): pylväisiin
## kiinnitetyt mustat roska-astiat, A-mainostelineet liikkeiden edessä ja pyöreät julistepylväät torien laidalla.
## Aiheet 90-luvun mukaan (ei kuvista): LOUNAS, VEIKKAUS · LOTTO, KAHVIA + PULLA 8 mk.
const AD_TEXTS := ["LOUNAS\n35 mk", "VEIKKAUS\nLOTTO", "KAHVIA +\nPULLA 8 mk", "ALE\n-30 %", "AVOINNA\nARK 9–18\nLA 9–14"]
const KESKUSTA := Vector2(-330.0, -660.0)
var prop_spots: Array[Vector3] = []  # A-telineiden ja julistepylväiden paikat (testikuvat)


func _build_street_props() -> void:
	# Roska-astiat joka toiseen keskustan valopylvääseen jalkakäytävän puolelle (puomi osoittaa kadulle, astia taakse).
	var bin_mesh := _parts_mesh([[B.cyl(0.18, 0.17, 0.6, 12), Vector3(0, 1.0, -0.24), Color(0.08, 0.08, 0.09)],
		[B.cyl(0.19, 0.19, 0.04, 12), Vector3(0, 1.31, -0.24), Color(0.15, 0.15, 0.16)],
		[B.boxm(Vector3(0.06, 0.3, 0.12)), Vector3(0, 1.1, -0.08), Color(0.55, 0.57, 0.57)]])
	var bins: Array[Transform3D] = []
	var i := 0
	for xf: Transform3D in _lamps:
		if Vector2(xf.origin.x, xf.origin.z).distance_to(KESKUSTA) > 420.0:
			continue
		i += 1
		if i % 2 == 0:
			bins.append(xf)
	_multimesh(bin_mesh, bins, null, 160.0)
	# A-telineet Kauppakadulle Kauppatorin ja Raatihuoneentorin välille, 35 m välein vuoroin kummallekin puolelle.
	var n_ad := 0
	for r: Dictionary in data.roads:
		if r.name != "Kauppakatu":
			continue
		var pts := _pts(r.pts)
		var half := float(r.w) / 2.0
		var acc := 0.0
		for j in pts.size() - 1:
			var a := pts[j]
			var b := pts[j + 1]
			var seg := a.distance_to(b)
			if seg < 1.0:
				continue
			var d := (b - a) / seg
			var t := fposmod(-acc, 35.0) + 8.0
			while t < seg:
				var side := 1.0 if (n_ad % 2 == 0) else -1.0
				var p := a + d * t + d.orthogonal() * side * (half + 2.3)
				# Jalkakäytävällä liikkeen edessä: ei talon sisällä, mutta talo alle 4 m päässä ulospäin.
				if p.distance_to(KESKUSTA) < 330.0 and _no_building(p, 0.8) and not _no_building(p + d.orthogonal() * side * 3.0, 1.2) \
						and not _on_carriageway(p, 0.4):
					_a_board(p, atan2(d.x, d.y), AD_TEXTS[n_ad % AD_TEXTS.size()])
					prop_spots.append(Vector3(p.x, h(p.x, p.y), p.y))
				n_ad += 1
				t += 35.0
			acc += seg
	# Julistepylväät: Kauppatorin ja Raatihuoneentorin laidalle vapaaseen kohtaan.
	for c: Vector2 in [TORI + Vector2(22, 12), RH_TORI + Vector2(22, -14)]:  # Kauppatorin pylväs ei teatterin ovien eteen
		var best := Vector2.INF
		for k in 72:
			var q := c + Vector2.from_angle(TAU * k / 24.0) * (4.0 + k * 0.5)
			var parkissa: bool = data.parkings.any(func(pk: Dictionary) -> bool:  # ei pysäköityjen autojen väliin
				return Geometry2D.is_point_in_polygon(q, _pts(pk.pts)) or Geometry2D.is_point_in_polygon(q + (c - q).normalized(), _pts(pk.pts)))
			if _no_building(q, 1.5) and _paved_at(q.x, q.y) != 2 and not is_water(q.x, q.y) and not parkissa:
				best = q
				break
		if best != Vector2.INF:
			_poster_column(best)
			prop_spots.append(Vector3(best.x, h(best.x, best.y), best.y))
	if B.diag():
		print("KAJAANI A-telineitä ja julistepylväitä %d, roska-astioita %d" % [prop_spots.size(), bins.size()])


## A-mainosteline: kaksi kallistettua taulua kärjestään kiinni, kummassakin liitutaulu valkoisin kirjaimin.
func _a_board(p: Vector2, yaw: float, text: String) -> void:
	var root := Node3D.new()
	root.position = Vector3(p.x, h(p.x, p.y), p.y)
	root.rotation.y = yaw
	add_child(root)
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position = Vector3(0, 0.95, 0)
		leaf.rotation.x = deg_to_rad(-13.0) * s  # alareuna ulospäin: teksti on lehden ulkopinnassa ja kallistuu katsojaa kohti
		root.add_child(leaf)
		B.mesh(leaf, B.boxm(Vector3(0.62, 0.95, 0.04)), Vector3(0, -0.47, 0), Color(0.55, 0.12, 0.1))
		B.mesh(leaf, B.boxm(Vector3(0.52, 0.72, 0.01)), Vector3(0, -0.45, 0.025 * s), Color(0.1, 0.13, 0.11))
		var l := Kyltit.teksti(leaf, text, Vector3(0, -0.45, (0.030 + Kyltit.RAKO) * s), 30, Color(0.93, 0.93, 0.88), Kyltit.fontti("tussi"), 0.46)
		l.rotation.y = 0.0 if s > 0.0 else PI


## Pyöreä julistepylväs (kaupungintalon edessä 1961): tummanvihreä jalka ja kupukatto, kyljessä värikkäitä julisteita.
func _poster_column(p: Vector2) -> void:
	var root := Node3D.new()
	root.position = Vector3(p.x, h(p.x, p.y), p.y)
	add_child(root)
	var green := Color(0.15, 0.28, 0.2)
	B.box(root, Vector3(1.0, 2.9, 1.0), Vector3(0, 1.45, 0), Color(0, 0, 0, 0)).visible = false
	B.mesh(root, B.cyl(0.62, 0.66, 0.3, 20), Vector3(0, 0.15, 0), green)
	B.mesh(root, B.cyl(0.55, 0.55, 2.4, 20), Vector3(0, 1.5, 0), Color(0.92, 0.9, 0.84))
	B.mesh(root, B.cyl(0.7, 0.62, 0.18, 20), Vector3(0, 2.78, 0), green)
	B.mesh(root, B.sphere(0.5, 16), Vector3(0, 2.86, 0), green).scale = Vector3(1, 0.45, 1)
	B.mesh(root, B.sphere(0.07, 8), Vector3(0, 3.12, 0), Color(0.75, 0.62, 0.25))
	var posters := [["KESÄ-\nTEATTERI", Color(0.95, 0.8, 0.2)], ["RUNO-\nVIIKKO", Color(0.2, 0.35, 0.65)], ["TANSSIT\nLA 21–01", Color(0.8, 0.15, 0.15)],
		["KIRPPIS", Color(0.25, 0.55, 0.3)], ["SIRKUS", Color(0.95, 0.5, 0.15)], ["ELOKUVA", Color(0.15, 0.15, 0.18)]]
	for k in posters.size():
		var a := TAU * k / posters.size()
		var dir := Vector3(sin(a), 0, cos(a))
		var pc: Color = posters[k][1]
		var tc := Color(0.08, 0.08, 0.1) if pc.get_luminance() > 0.5 else Color(0.97, 0.97, 0.95)
		var pnl := Kyltit.juliste(root, str(posters[k][0]), pc, tc, Vector2(0.5, 0.75), {"fontti": ["cooper", "antiikva", "sivellin", "lihava", "cooper", "neon"][k], "siemen": k})
		pnl.position = Vector3(0, 1.55, 0) + dir * 0.56
		pnl.rotation.y = a


## Suojatiemerkki (E1, 90-luvun malli): harmaa pylväs ja sininen neliö, jossa valkoinen kolmio ja musta kävelijä.
## Kuva +Z:n suuntaan.
func _crossing_sign_mesh() -> ArrayMesh:
	var grey := Color(0.6, 0.62, 0.62)
	var parts := [[B.cyl(0.03, 0.03, 2.6, 8), Vector3(0, 1.3, 0), grey],
		[B.boxm(Vector3(0.62, 0.62, 0.03)), Vector3(0, 2.35, 0.05), Color(0.95, 0.95, 0.95)],
		[B.boxm(Vector3(0.58, 0.58, 0.035)), Vector3(0, 2.35, 0.055), SIGN_BLUE]]
	# Valkoinen kolmio kärki ylöspäin: kolme kapenevaa kaistaa.
	for k in 6:
		var wk := 0.46 * (1.0 - k / 6.0)
		parts.append([B.boxm(Vector3(wk, 0.07, 0.01)), Vector3(0, 2.14 + k * 0.07, 0.075), Color(0.97, 0.97, 0.97)])
	# Kävelijä: pää, vartalo, jalat haralla ja kädet.
	var blk := Color(0.06, 0.06, 0.07)
	parts.append([B.boxm(Vector3(0.05, 0.05, 0.01)), Vector3(0.0, 2.47, 0.082), blk])
	parts.append([B.boxm(Vector3(0.04, 0.11, 0.01)), Vector3(0.0, 2.38, 0.082), blk])
	parts.append([B.boxm(Vector3(0.03, 0.12, 0.01)), Vector3(-0.035, 2.28, 0.082), blk, Vector3(0, 0, deg_to_rad(-25))])
	parts.append([B.boxm(Vector3(0.03, 0.12, 0.01)), Vector3(0.035, 2.28, 0.082), blk, Vector3(0, 0, deg_to_rad(25))])
	parts.append([B.boxm(Vector3(0.025, 0.1, 0.01)), Vector3(-0.04, 2.39, 0.082), blk, Vector3(0, 0, deg_to_rad(-30))])
	parts.append([B.boxm(Vector3(0.025, 0.1, 0.01)), Vector3(0.04, 2.39, 0.082), blk, Vector3(0, 0, deg_to_rad(30))])
	return _parts_mesh(parts)


## Liikennevalot Anttilan kulmaan: neljä keltamustaa opastinpylvästä kulmissa, kussakin opastin tulevaa liikennettä
## kohti, ja ulokepuomi Lönnrotinkadun yli. Valot vaihtuvat (process: Kauppakatu ja Lönnrotinkatu vuorotellen).
func _build_signals() -> void:
	var js := _junctions(SIGNAL_CROSSING[0], SIGNAL_CROSSING[1])
	if js.is_empty():
		return
	var jn: Array = js[0]
	var p: Vector2 = jn[0]
	var da: Vector2 = jn[1]
	var db: Vector2 = jn[3]
	var wa: float = jn[2]
	var wb: float = jn[4]
	var root := Node3D.new()
	root.name = "Liikennevalot"
	add_child(root)
	for sa: float in [-1.0, 1.0]:
		for sb: float in [-1.0, 1.0]:
			# Kulma: Kauppakadun haara sa ja Lönnrotinkadun reuna sb (oikea puoli tulevalle liikenteelle).
			var cp := p + da * sa * (wb / 2.0 + 1.2) + db * sb * (wa / 2.0 + 1.2)
			if not _no_building(cp, 0.5):
				continue
			var gy := h(cp.x, cp.y)
			var pole := Node3D.new()
			pole.position = Vector3(cp.x, gy, cp.y)
			root.add_child(pole)
			for k in 6:  # keltamustat raidat
				B.mesh(pole, B.cyl(0.07, 0.07, 0.6, 8), Vector3(0, 0.3 + k * 0.6, 0), Color(0.95, 0.78, 0.1) if k % 2 == 0 else Color(0.08, 0.08, 0.08))
			# Opastin Kauppakadulta tulevaa liikennettä kohti (haaralta sa katsottuna) ja toinen Lönnrotinkadulle.
			_signal_head(pole, Vector3(0, 3.0, 0), da * sa, 0)
			_signal_head(pole, Vector3(0, 3.0, 0), db * sb, 1)
	# Ulokepuomi Lönnrotinkadun yli (Anttila 2008).
	var bp := p + da * (wb / 2.0 + 1.2) - db * (wa / 2.0 + 1.2)
	if _no_building(bp, 0.5):
		var gy2 := h(bp.x, bp.y)
		var arm := Node3D.new()
		arm.position = Vector3(bp.x, gy2, bp.y)
		root.add_child(arm)
		B.mesh(arm, B.cyl(0.1, 0.13, 6.0, 8), Vector3(0, 3.0, 0), Color(0.95, 0.78, 0.1))
		var reach := wa / 2.0 + 1.0
		var tip := Vector3(db.x, 0, db.y) * reach
		B.tube(arm, Vector3(0, 5.6, 0), tip + Vector3(0, 5.6, 0), 0.07, Color(0.08, 0.08, 0.08))
		_signal_head(arm, tip + Vector3(0, 5.0, 0), da, 1)


## Opastin: musta kotelo kolmella valolla ja häikäisysuojilla, kasvot suuntaan face (xz). Ryhmä 0 = Kauppakatu, 1 = Lönnrotinkatu.
func _signal_head(parent: Node3D, pos: Vector3, face: Vector2, group: int) -> void:
	var head := Node3D.new()
	head.position = pos + Vector3(face.x, 0, face.y) * 0.16
	head.rotation.y = atan2(face.x, face.y)
	parent.add_child(head)
	B.mesh(head, B.boxm(Vector3(0.32, 0.92, 0.22)), Vector3(0, 0.46, 0), Color(0.07, 0.07, 0.07))
	B.mesh(head, B.boxm(Vector3(0.5, 1.08, 0.02)), Vector3(0, 0.46, -0.11), Color(0.95, 0.78, 0.1))  # keltainen taustalevy
	var lamps: Array = []
	for k in 3:
		var col: Color = [Color(0.9, 0.1, 0.08), Color(0.95, 0.65, 0.05), Color(0.1, 0.85, 0.35)][k]
		var m := StandardMaterial3D.new()
		m.albedo_color = col.darkened(0.75)
		m.emission = col
		m.emission_energy_multiplier = 0.0
		m.emission_enabled = true
		var lamp := B.mesh(head, B.cyl(0.1, 0.1, 0.03, 12), Vector3(0, 0.76 - k * 0.3, 0.115), col, Vector3(90, 0, 0))
		lamp.material_override = m
		B.mesh(head, B.boxm(Vector3(0.26, 0.02, 0.14)), Vector3(0, 0.88 - k * 0.3, 0.18), Color(0.07, 0.07, 0.07))  # lippa
		lamps.append(m)
	signal_heads.append([lamps, group])
	_set_signal(signal_heads.size() - 1, 0.0)


## Valojen tila hetkellä t (s): Kauppakatu vihreä 20 s, keltainen 3 s, punainen 26 s; Lönnrotinkatu päinvastoin.
func _set_signal(i: int, t: float) -> void:
	var lamps: Array = signal_heads[i][0]
	var group: int = signal_heads[i][1]
	var cyc := fposmod(t + (0.0 if group == 0 else 26.0), 52.0)
	var on := 2 if cyc < 20.0 else (1 if cyc < 23.0 else 0)
	if cyc >= 49.0:
		on = 0
	for k in 3:
		(lamps[k] as StandardMaterial3D).emission_energy_multiplier = 2.5 if k == on else 0.0


var _signal_t := 0.0
var _signal_state := -1


func _update_signals(delta: float) -> void:
	if signal_heads.is_empty():
		return
	_signal_t += delta
	var st := int(_signal_t)
	if st == _signal_state:
		return
	_signal_state = st
	for i in signal_heads.size():
		_set_signal(i, _signal_t)


## Kävelijöitä keskustan jalkakäytävillä ja poluilla: oikeat 3D-hahmot kävelyanimaatiolla edestakaisin viivaa pitkin,
## osa pareittain. Keskustassa (torin ja aseman ympäristö) tiheämmin, kauempana harvemmin.
const PEOPLE_MAX := 70
const CULL_R := 170.0  # tätä kauempana olevat hahmot ja autot piiloon ja pois prosessista
var _crowd: Array[Node3D] = []  # paikallaan olevat hahmot (tori, kioskit): piilotetaan kaukana


func _build_people() -> void:
	var lines: Array = []
	for r: Dictionary in data.roads:
		if not r.type in ["footway", "cycleway", "pedestrian", "path"]:
			continue
		var pts := _pts(r.pts)
		var mid := pts[pts.size() / 2]
		var dc := minf(mid.distance_to(TORI), mid.length() + 150.0)
		if dc > 850.0 or not play_rect().has_point(mid):
			continue
		var len := 0.0
		for i in pts.size() - 1:
			len += pts[i].distance_to(pts[i + 1])
		if len < 40.0:
			continue
		# Painotus: keskustan viivat useammin (kaksi kertaa listassa).
		lines.append([pts, len])
		if dc < 400.0:
			lines.append([pts, len])
	lines.shuffle()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1990
	var n := 0
	var k := 0
	while n < PEOPLE_MAX and k < lines.size():
		await _henki("ihmiset")
		var ln: Array = lines[k]
		k += 1
		var group := 2 if rng.randf() < 0.3 else 1
		var s0 := rng.randf_range(0.0, float(ln[1]))
		var dir := 1.0 if rng.randf() < 0.5 else -1.0
		var spd := rng.randf_range(1.0, 1.45)
		for g in group:
			var look := _tori_look(rng, true)
			if rng.randf() < 0.12:
				look["height"] = rng.randf_range(1.25, 1.45)  # lapsi
			var ch := Looks.make(self, look)
			ch.play("Walk", 0.0)
			ch.anim.advance(rng.randf())
			_people.append([ch, ln[0], s0 - g * 0.3, dir, spd, float(ln[1]), 0.45 * (g * 2 - 1) if group == 2 else 0.0])
			_place_person(_people[-1])
			n += 1


# --- Autoliikenne -------------------------------------------------------------------------------------------------

## Liikenne katuverkossa (traffic_car.gd setup_graph): autokatujen OSM-pisteet solmuiksi (samat koordinaatit = risteys),
## autot valitsevat risteyksissä satunnaisen suunnan ja ajavat oikeaa kaistaa. 90-luvun autot ja pakettiautot.
## Autot ovat top_level: solmut maailmankoordinaateissa, korkeus drive_y:stä (sillan kansi tai maasto).
const TrafficCar := preload("res://scripts/traffic_car.gd")
const CARS := 22
var cars: Array = []
var _g_nodes: Array[Vector3] = []
var _g_adj: Array = []
var _g_fast: Array = []
signal car_hit


func drive_y(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var lahin := INF
	var y := 0.0
	for br: Array in _bridges:
		var a: Vector3 = br[0]
		var b: Vector3 = br[1]
		var a2 := Vector2(a.x, a.z)
		var b2 := Vector2(b.x, b.z)
		var c := Geometry2D.get_closest_point_to_segment(q, a2, b2)
		var d := c.distance_to(q)
		if d < float(br[2]) + 0.5 and d < lahin:
			lahin = d
			y = lerpf(a.y, b.y, a2.distance_to(c) / maxf(a2.distance_to(b2), 0.01))
	return maxf(y, h(x, z)) if lahin < INF else h(x, z)  # rampin ulkopää on tien pinnan alla (_silta_ramppi)


func _build_traffic() -> void:
	var idx := {}
	var nodes_l: Array[Vector2] = []
	var adj: Array = []
	var fast: Array = []
	var pr := play_rect().grow(40.0)
	var key := func(p: Vector2) -> Vector2i: return Vector2i(roundi(p.x * 2.0), roundi(p.y * 2.0))
	for r: Dictionary in data.roads:
		if not r.type in ["trunk", "trunk_link", "primary", "primary_link", "secondary", "secondary_link", "tertiary", "tertiary_link",
				"unclassified", "residential", "living_street"]:
			continue
		var pts := _pts(r.pts)
		var prev := -1
		var prev_p := Vector2.INF
		for q in pts:
			if not pr.has_point(q):
				prev = -1
				continue
			# Pitkät välit tihennetään 25 m:iin, jotta kääntyminen pysyy kaistalla.
			var seq: Array[Vector2] = []
			if prev >= 0 and prev_p.distance_to(q) > 25.0:
				var m := int(prev_p.distance_to(q) / 25.0)
				for t in range(1, m + 1):
					seq.append(prev_p.lerp(q, float(t) / (m + 1)))
			seq.append(q)
			for sq: Vector2 in seq:
				var kk: Vector2i = key.call(sq)
				var id: int
				if idx.has(kk):
					id = idx[kk]
				else:
					id = nodes_l.size()
					idx[kk] = id
					nodes_l.append(sq)
					adj.append([])
					fast.append(r.type in ["trunk", "primary", "secondary"])
				if prev >= 0 and prev != id and not id in adj[prev]:
					adj[prev].append(id)
					adj[id].append(prev)
				prev = id
			prev_p = q
	# Suurin yhtenäinen osa (pienet irralliset pätkät pois, ettei auto juutu).
	var comp := []
	comp.resize(nodes_l.size())
	comp.fill(-1)
	var best_c := -1
	var best_n := 0
	var cc := 0
	for s0 in nodes_l.size():
		if comp[s0] != -1:
			continue
		var stack := [s0]
		comp[s0] = cc
		var cnt := 0
		while not stack.is_empty():
			var v: int = stack.pop_back()
			cnt += 1
			for w: int in adj[v]:
				if comp[w] == -1:
					comp[w] = cc
					stack.append(w)
		if cnt > best_n:
			best_n = cnt
			best_c = cc
		cc += 1
	var remap := {}
	for v in nodes_l.size():
		if comp[v] == best_c:
			remap[v] = _g_nodes.size()
			var gp := to_global(Vector3(nodes_l[v].x, drive_y(nodes_l[v].x, nodes_l[v].y), nodes_l[v].y))
			_g_nodes.append(gp)
			_g_fast.append(fast[v])
	for v in nodes_l.size():
		if remap.has(v):
			var a2: Array = []
			for w: int in adj[v]:
				if remap.has(w):
					a2.append(remap[w])
			_g_adj.append(a2)
	if _g_nodes.size() < 10:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 1994
	for k in CARS:
		await _henki("liikenne")
		var car := TrafficCar.new()
		car.van = rng.randf() < 0.18
		car.cruise = rng.randf_range(10.0, 13.0)  # 36–47 km/h kaupungissa
		car.lane = 1.7
		car.top_level = true
		car.ground_fn = func(x: float, z: float) -> float:
			var l := to_local(Vector3(x, 0, z))
			return to_global(Vector3(l.x, drive_y(l.x, l.z), l.z)).y
		car.target_fn = func() -> Node3D:
			if riding:
				return mopo
			return walker if walker != null and walker.visible else null
		car.hit.connect(func() -> void:
			if riding and mopo.car:
				Sfx.play("punch_heavy", -4.0, 0.8)  # oma auto (rikos/oma_auto.gd): peltikolhu, ei kaatumista
				return
			if riding:
				_mopo_fall("car")  # kuski lentää selästä kadulle, main.gd stun ja viesti (car_hit)
			car_hit.emit())
		add_child(car)
		var start := rng.randi() % _g_nodes.size()
		# Alku lähelle keskustaa puolelle autoista.
		if k % 2 == 0:
			for tries in 40:
				var c2 := rng.randi() % _g_nodes.size()
				var lp := to_local(_g_nodes[c2])
				if Vector2(lp.x, lp.z).distance_to(TORI) < 450.0:
					start = c2
					break
		car.setup_graph(_g_nodes, _g_adj, start, _g_fast)
		car.global_position = _g_nodes[start]
		cars.append(car)
	if B.diag():
		print("KAJAANI liikenne: %d solmua, %d autoa" % [_g_nodes.size(), cars.size()])


## Kaukana olevat hahmot ja autot piiloon ja pois prosessista (animaatio ja liike vievät suoritinta).
var _cull_t := 0.0


func _cull(delta: float) -> void:
	_cull_t -= delta
	if _cull_t > 0.0:
		return
	_cull_t = 0.4
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cp := cam.global_position
	for pe: Array in _people:
		var ch: Node3D = pe[0]
		var on := ch.global_position.distance_to(cp) < CULL_R
		ch.visible = on
		ch.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for ch: Node3D in _crowd:
		var on2 := ch.global_position.distance_to(cp) < CULL_R
		ch.visible = on2
		ch.process_mode = Node.PROCESS_MODE_INHERIT if on2 else Node.PROCESS_MODE_DISABLED
	for car: Node3D in cars:
		car.visible = car.global_position.distance_to(cp) < CULL_R * 2.0  # ajaa myös piilossa (liikenne kiertää)


## Jalankulkija reitilleen matkan pe[2] kohtaan. Myös luodessa: piilotus (_cull) mittaa etäisyyden hahmon paikasta, ja
## hahmo siirtyy vain näkyvänä, joten kartan origoon (147 m maan alle) jäänyt hahmo ei tullut kaduille ennen kuin
## kamera kävi origon lähellä (tools/testit/maan_alla.gd).
func _place_person(pe: Array) -> void:
	var ch: Node3D = pe[0]
	var s: float = clampf(float(pe[2]), 0.0, float(pe[5]))
	var pts: PackedVector2Array = pe[1]
	var acc := 0.0
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if acc + seg >= s or i == pts.size() - 2:
			var d := (pts[i + 1] - pts[i]).normalized()
			var dirs: float = pe[3]
			var side: Vector2 = d.orthogonal() * float(pe[6]) * dirs
			var p: Vector2 = pts[i].lerp(pts[i + 1], clampf((s - acc) / maxf(seg, 0.01), 0.0, 1.0)) + side
			ch.position = Vector3(p.x, h(p.x, p.y), p.y)
			var dd: Vector2 = d * dirs
			ch.rotation.y = atan2(-dd.x, -dd.y)  # hahmon eteenpäin on -Z
			return
		acc += seg


func _process(delta: float) -> void:
	if not active:
		return
	_mill_utu(delta)
	_cull(delta)
	_update_signals(delta)
	for pe: Array in _people:
		if not (pe[0] as Node3D).visible:
			pe[2] = fposmod(float(pe[2]) + float(pe[3]) * float(pe[4]) * delta, float(pe[5]))
			continue
		var s: float = float(pe[2]) + float(pe[3]) * float(pe[4]) * delta
		if s < 0.0 or s > pe[5]:
			pe[3] = -pe[3]
			s = clampf(s, 0.0, pe[5])
		pe[2] = s
		_place_person(pe)
	for tp: Array in tori_people:
		var ch: Node3D = tp[0]
		var dist: float = tp[3] + tp[4] * 1.2 * delta
		var span: float = tp[2] - tp[1]
		if dist < 0.0 or dist > span:
			tp[4] = -tp[4]
			dist = clampf(dist, 0.0, span)
		tp[3] = dist
		var lx: float = tp[1] + dist
		var lz: float = tp[5]
		var rt: Node3D = tp[6]
		ch.position = Vector3(lx, (tp[7] as Callable).call(lx, lz) - rt.position.y, lz)
		ch.rotation.y = -PI / 2.0 if tp[4] > 0.0 else PI / 2.0  # hahmon eteenpäin on -Z
	_mopo_logic()
	_walker_logic()


# --- Kävely, rajat ja kohteet ------------------------------------------------------------------------------------

func enter_at(pos: Vector3, yaw: float) -> void:
	ensure_built()
	if riding:
		_mopo_off(false)
	active = true
	busy = false
	_torikauppa_heti = true
	_enter_frame = Engine.get_process_frames()
	walker.process_mode = Node.PROCESS_MODE_INHERIT
	walker.visible = true
	walker.position = pos + Vector3(0, 0.3, 0)
	walker.rotation.y = yaw
	walker.velocity = Vector3.ZERO
	walker.controls_enabled = true
	walker.activate_camera()
	_last_dry = walker.position


## Saavutaan junalla laiturille aseman kohdalle, kasvot asemaan päin.
func arrive() -> void:
	ensure_built()
	var p := platform_board - platform_dir * 1.2
	# Katse aseman keskelle (laiturin puolen KAJAANI-kyltti): kävelijän eteenpäin on -Z, joten yaw = atan2(-d.x, -d.z).
	var sc := _station_center()
	var d := Vector2(sc.x - p.x, sc.y - p.z)
	var yaw := atan2(-d.x, -d.y) if d.length() > 2.0 else atan2(platform_dir.x, platform_dir.z)
	enter_at(p, yaw)
	park_mopo()  # mopo tuli samalla junalla (tavaravaunussa): odottaa aseman edessä
	if train != null:
		train.random = false
		train.arrive_stopped(station_t, 10.0)


func leave() -> void:
	if riding:
		_mopo_off(false)
	active = false
	if walker != null:
		walker.controls_enabled = false
		walker.visible = false
		walker.process_mode = Node.PROCESS_MODE_DISABLED


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


## Onko kävelijä joessa: jokiruudulla veden rajassa tai rannan matalassa yli 0,35 m syvällä (siellä pystyi kahlaamaan
## rinta vedessä saareen, V-742). Sillan kannella ei, mutta sillan alla kyllä.
func _vedessa(p: Vector3) -> bool:
	var w := water_y(p.x, p.z)
	if w <= NO_WATER or p.y > w + 0.6 or _kannella(p):
		return false
	if is_water(p.x, p.z):
		return true
	return p.y < w - 0.35 and _vesi_lahella(Vector2(p.x, p.z), _cell * 1.42) > NO_WATER


## Sillan kannella (on_bridge katsoo vain kohtaa kartalla, ei korkeutta).
func _kannella(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	for br: Array in _bridges:
		var a: Vector3 = br[0]
		var b: Vector3 = br[1]
		var a2 := Vector2(a.x, a.z)
		var b2 := Vector2(b.x, b.z)
		var c := Geometry2D.get_closest_point_to_segment(q, a2, b2)
		if c.distance_to(q) < float(br[2]) + 0.6 and p.y > lerpf(a.y, b.y, a2.distance_to(c) / maxf(a2.distance_to(b2), 0.01)) - 1.0:
			return true
	return false


## Lähin ruutupiste, joka on selvästi vedenpinnan yläpuolella.
func _kuiva_ranta(p: Vector3) -> Vector3:
	var ci := int(roundf((p.x - _x0) / _cell))
	var cj := int(roundf((p.z - _z0) / _cell))
	for sade in range(1, 40):
		var best := INF
		var paikka := Vector3.INF
		for j in range(maxi(0, cj - sade), mini(_nz, cj + sade + 1)):
			for i in range(maxi(0, ci - sade), mini(_nx, ci + sade + 1)):
				var q := j * _nx + i
				if maxi(absi(i - ci), absi(j - cj)) != sade or _codes[q] == WATER or (_wl[q] > NO_WATER and _h[q] < _wl[q] + 0.5):
					continue
				var k := Vector3(_x0 + i * _cell, _h[q] + 0.3, _z0 + j * _cell)
				var d := Vector2(k.x - p.x, k.z - p.z).length()
				if d < best and _no_building(Vector2(k.x, k.z), 0.5):
					best = d
					paikka = k
		if paikka != Vector3.INF:
			return paikka
	return p


## Kohde on kävelijän tasolla: Linnansillalta ei saa vihjettä 5 m alempana olevista raunioista eikä teineistä (V-761).
const VIHJE_DY := 2.5


static func samassa_tasossa(p: Vector3, kohde: Vector3) -> bool:
	return absf(p.y - kohde.y) < VIHJE_DY


func _walker_logic() -> void:
	if walker == null or not walker.visible:
		return
	var p := walker.position
	# Kävelyalue: suorakulmio ruudukon sisällä; vesi ei kanna (paitsi sillalla).
	var pr := play_rect()
	var q := Vector2(clampf(p.x, pr.position.x, pr.end.x), clampf(p.z, pr.position.y, pr.end.y))
	var wet := _vedessa(p)
	if q != Vector2(p.x, p.z) or wet:
		if _last_dry != Vector3.INF:
			walker.position = _last_dry
			if wet and _vedessa(_last_dry):  # viimeisin paikka on itsekin joessa (siirto tai lataus): lähimmälle rannalle
				walker.position = _kuiva_ranta(p)
				_last_dry = walker.position
		walker.velocity = Vector3.ZERO
		if wet:
			hint = "Kajaaninjoki virtaa kovaa. Kierretään siltaa pitkin."
	elif walker.is_on_floor():
		_last_dry = p
	if p.y < h(p.x, p.z) - 3.0 and not on_bridge(p):
		walker.position = Vector3(p.x, h(p.x, p.z) + 0.5, p.z)  # pudonnut maan läpi (törmäyskerros puuttuu)
		walker.velocity = Vector3.ZERO  # muuten vanha putoamisvauhti vie heti uudelleen läpi (V-687)
	if busy:
		hint = ""
		spot = ""
		return
	hint = ""
	spot = ""
	var bd := INF
	for id: String in spots:
		var sp: Array = spots[id]
		var d := Vector2(p.x - (sp[0] as Vector3).x, p.z - (sp[0] as Vector3).z).length()
		if d < float(sp[2]) and d < bd and samassa_tasossa(p, sp[0]):
			bd = d
			spot = id
	if platform_board != Vector3.ZERO and Vector2(p.x - platform_board.x, p.z - platform_board.z).length() < 9.0 and p.y > platform_board.y - 0.3:
		spot = "laituri"
	# Mopon selkään F:llä myös oven tai muun kohdan vieressä (V-697); E kuuluu silloin kohdalle.
	var mopo_vieressa: bool = mopo != null and not walker.is_stunned() \
			and Vector2(p.x - mopo.position.x, p.z - mopo.position.z).length() < 2.2
	var mopo_vihje := "%s Mopon selkään" % Settings.cap("mount") if mopo_vieressa else ""
	if mopo_vieressa and (Input.is_action_just_pressed("mount") or (spot == "" and Input.is_action_just_pressed("interact"))) \
			and walker.controls_enabled and Engine.get_process_frames() != _enter_frame:
		hint = mopo_vihje
		spot = ""
		_mopo_on()
		return
	if spot == "":
		hint = mopo_vihje
		return
	var text: String = "[E] Laituri: juna Vaalaan" if spot == "laituri" else str(spots[spot][1])
	if not text.begins_with("["):
		text = "[E] " + text
	hint = text if mopo_vihje == "" else text + "   " + mopo_vihje
	if Input.is_action_just_pressed("interact") and Engine.get_process_frames() != _enter_frame:
		acted.emit(spot)


# --- Pelaajan mopo Kajaanissa ------------------------------------------------------------------------------------
## Paapelin mopo (mopo.gd) kulkee junan tavaravaunussa: saapuessa se odottaa aseman edessä kadun reunassa
## (park_mopo). F tai E mopon vieressä = selkään, F hiljaa ajaessa = pois. Mopo ajaa kaduilla, jalkakäytävillä,
## pysäköintialueilla ja torilla (drivable) sekä hitaammin nurmilla, pihoilla ja puistoissa (maasto_ok); talojen seinät ovat
## törmäyspintaa, eikä jokeen ajeta (mopo.gd _keep_on_road). Oma auto pysyy ajoalueella. Autot jarruttavat mopon edessä ja kovaa osuessaan kaatavat sen (car_hit),
## kännissä mopo kaatuu reunaan tai seinään (mopo.gd crashed). Selässä piilossa oleva kävelijä kulkee mopon
## mukana, joten tutka, paperikartta ja laiturin tarkistus (main.gd) lukevat edelleen kävelijän paikan.
signal mopo_fell(reason: String)  # main.gd: kaatuminen ("wall", "ditch"; auto: car_hit), kipu ja viesti
var mopo: CharacterBody3D
var riding := false
var mopo_park := Vector3.ZERO  # aseman edessä (paikallinen, maan taso)
var mopo_park_yaw := 0.0
var _mopo_dry := Vector3.INF  # viimeisin kuiva ajopaikka kartan sisällä
var _walker_layer := 1
## Vaalan pintakoodit (vaala.gd ROAD, FOREST…) ajon aikana: mopo.gd ja vaala.gd ladataan vasta mopoa luotaessa, ettei
## kajaani.gd:n preload-ketju kasva (main.gd -> kajaani.gd -> mopo.gd -> vaala.gd).
var _vc := {}


## Mopon pinta (mopo.gd: vauhti ja tärinä Vaala.SURF-taulusta): kadut, polut, aukiot ja sillat ovat asfalttia.
func drive_code(p: Vector3) -> int:
	if _paved_at(p.x, p.z) > 0 or on_bridge(p):
		return _vc.ROAD
	match code_at(p.x, p.z):
		PAVED:
			return _vc.ROAD
		FOREST:
			return _vc.FOREST
		WATER:
			return _vc.WATER
		RAIL:
			return _vc.RAIL
		GRAVEL:
			return _vc.SHOULDER
	return _vc.YARD


## Ajoalue (mopo.gd _keep_on_road): kadut ja jalkakäytävät (_paved), aukiot ja pysäköintialueet (PAVED) ja sillat.
func drivable(x: float, z: float) -> bool:
	return _paved_at(x, z) > 0 or code_at(x, z) == PAVED or on_bridge(Vector3(x, 0, z))


## Mopolla ajettava kohta kuten Vaalassa (vaala.gd maasto_ok): kadut ja myös nurmet, pihat ja puistot (vauhti pinnan mukaan,
## drive_code). Ennen mopo pysähtyi tasaisen nurmikon reunaan kuin seinään (V-623). Ei jokeen, taloihin eikä kartan yli.
func maasto_ok(x: float, z: float) -> bool:
	if drivable(x, z):
		return true
	var q := Vector2(x, z)
	return play_rect().has_point(q) and not is_water(x, z) and _no_building(q, 0.4)


func _build_mopo() -> void:
	_vc = (load("res://scripts/vaala.gd") as GDScript).get_script_constant_map()
	mopo = (load("res://scripts/mopo.gd") as GDScript).new()
	mopo.name = "Mopo"
	mopo.vaala = self  # pinta ja ajoalue: drive_code, drivable ja h kuten vaala.gd:ssä
	add_child(mopo)
	mopo.controls_enabled = false
	mopo.set_engine(false)
	mopo.set_rider_visible(false)
	mopo.crashed.connect(_mopo_fall)
	# Korkeusmallin 2 m:n ruuduissa kadun mäessä on paikoin yli 45° porras (rautatien alikulku Asemakadulla): lattiaksi
	# kelpaa jyrkempi pinta, ettei mopo pysähdy sitä vasten kuin seinään.
	mopo.floor_max_angle = deg_to_rad(62.0)
	_walker_layer = walker.collision_layer
	# Parkkipaikka: aseman edustan kadun reuna (kuten taksitolppa), ei talon, veden eikä taksitolpan kohdalla.
	var a: Vector3 = spots.asema[0] if spots.has("asema") else platform_board
	var ns: Array = nearest_street(Vector2(a.x, a.z), true)
	var q: Vector2 = ns[0]
	var to_st := (q - Vector2(a.x, a.z)).normalized() if float(ns[2]) < 60.0 and float(ns[2]) > 0.5 else Vector2(0, -1)
	var along := to_st.orthogonal()
	var at := Vector2(a.x, a.z) + to_st * 2.0
	var taxi: Vector3 = spots.prikaati[0] if spots.has("prikaati") else Vector3.INF
	for c: Vector2 in [q - to_st * 4.5 - along * 8.0, q - to_st * 4.5 + along * 6.0, q - to_st * 3.5 - along * 18.0,
			q - to_st * 3.5 + along * 22.0]:
		if _no_building(c, 1.5) and not is_water(c.x, c.y) and (taxi == Vector3.INF or c.distance_to(Vector2(taxi.x, taxi.z)) > 5.0):
			at = c
			break
	mopo_park = Vector3(at.x, h(at.x, at.y), at.y)
	mopo_park_yaw = atan2(-along.x, -along.y)  # nokka kadun suuntaan (mopon eteenpäin on -Z)
	park_mopo()


## Mopo parkkiin aseman eteen (junalla saavuttaessa): pystyyn, moottori sammuksissa.
func park_mopo() -> void:
	if mopo == null:
		return
	if riding:
		_mopo_off(false)
	mopo.position = mopo_park + Vector3(0, 0.05, 0)
	mopo.rotation = Vector3(0, mopo_park_yaw, 0)
	mopo.velocity = Vector3.ZERO
	mopo.speed = 0.0
	mopo.reset_drunk()
	_mopo_dry = mopo.position


func _mopo_on() -> void:
	riding = true
	walker.controls_enabled = false
	walker.visible = false
	walker.velocity = Vector3.ZERO
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	walker.collision_layer = 0  # piilossa mopon kohdalla: mopo ei saa törmätä omaan kuljettajaansa
	mopo.reset_drunk()  # kaatunut mopo nostetaan pystyyn
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	mopo.controls_enabled = true
	mopo.set_engine(true)
	mopo.set_rider_visible(true)
	mopo.activate_camera()
	_mopo_dry = mopo.position
	Sfx.play("cloth", -6.0)
	block_interact()


## Selästä pois: kävelijä mopon oikealle puolelle (seinän puolella vasemmalle). show = false: leave() piilottaa.
func _mopo_off(show := true) -> void:
	riding = false
	mopo.controls_enabled = false
	mopo.speed = 0.0
	mopo.velocity = Vector3.ZERO
	mopo.set_engine(false)
	mopo.set_rider_visible(false)
	walker.collision_layer = _walker_layer
	var side := mopo.transform.basis.x
	var sivu := 1.75 if mopo.car else 1.1  # autosta (rikos/oma_auto.gd) kuljettajan ovelle, ei auton sisään
	var p := mopo.position - side * sivu if mopo.car else mopo.position + side * sivu
	if not _no_building(Vector2(p.x, p.z), 0.5):
		p = mopo.position + side * sivu if mopo.car else mopo.position - side * sivu
	walker.position = Vector3(p.x, maxf(h(p.x, p.z), mopo.position.y) + 0.3, p.z)
	walker.rotation.y = mopo.rotation.y
	walker.velocity = Vector3.ZERO
	walker.process_mode = Node.PROCESS_MODE_INHERIT
	if show:
		walker.visible = true
		walker.controls_enabled = true
		walker.activate_camera()
	_last_dry = walker.position
	block_interact()


## Kumoon (auto, kännissä reuna tai seinä): kuski kadulle, mopo jää kyljelleen kunnes noustaan taas selkään.
func _mopo_fall(reason: String) -> void:
	if not riding:
		return
	Sfx.play("bike_fall", 0.0)
	_mopo_off(true)
	mopo.fallen = true
	mopo_fell.emit(reason)


## Selässä: kartan reuna ja joki palauttavat viimeiseen kuivaan ajopaikkaan, kävelijä kulkee mukana, F pois.
func _mopo_logic() -> void:
	if mopo == null or not riding:
		return
	hint = ""
	spot = ""
	var p := mopo.position
	var wet := is_water(p.x, p.z) and not on_bridge(p)
	if not play_rect().has_point(Vector2(p.x, p.z)) or wet:
		if _mopo_dry != Vector3.INF:
			mopo.position = _mopo_dry
		mopo.velocity = Vector3.ZERO
		mopo.speed = 0.0
		hint = "Kajaaninjoki virtaa kovaa. Kierretään siltaa pitkin." if wet else "Kaupunki loppuu tähän. Käännetään takaisin keskustaan."
	elif mopo.is_on_floor():
		_mopo_dry = p
	if p.y < h(p.x, p.z) - 3.0 and not on_bridge(p):
		mopo.position = Vector3(p.x, h(p.x, p.z) + 0.5, p.z)  # pudonnut maan läpi
		mopo.velocity = Vector3.ZERO
	walker.position = mopo.position + Vector3(0, 0.3, 0)
	walker.rotation.y = mopo.rotation.y
	if Input.is_action_just_pressed("mount") and Engine.get_process_frames() != _enter_frame and mopo.controls_enabled:
		if absf(mopo.speed) > 3.0:
			hint = "Hidasta ensin!"
		else:
			_mopo_off(true)


## Testit (main.gd kajaani_mopo): katuverkon reitti a -> b liikenteen solmuja pitkin (leveyshaku), paikalliset pisteet.
func street_route(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _g_nodes.is_empty():
		return out
	var near := func(p: Vector2) -> int:
		var best := 0
		var bd := INF
		for i in _g_nodes.size():
			var l := to_local(_g_nodes[i])
			var d := Vector2(l.x, l.z).distance_squared_to(p)
			if d < bd:
				bd = d
				best = i
		return best
	var s: int = near.call(a)
	var t: int = near.call(b)
	var prev := {s: -1}
	var queue := [s]
	var qi := 0
	while qi < queue.size():
		var v: int = queue[qi]
		qi += 1
		if v == t:
			break
		for w: int in _g_adj[v]:
			if not prev.has(w):
				prev[w] = v
				queue.append(w)
	if not prev.has(t):
		return out
	var v2 := t
	while v2 != -1:
		var l := to_local(_g_nodes[v2])
		out.append(Vector2(l.x, l.z))
		v2 = prev[v2]
	out.reverse()
	return out


## Kartan kuva (leivottu, tools/kartta/kajaani.py): 1 px = 1 m, vasen yläkulma grid_rect().position.
const MAP_PNG := "res://assets/kajaani/kartta.png"


var _map_tex: ImageTexture


func map_texture() -> Texture2D:
	if _map_tex == null:
		var src: Texture2D = load(MAP_PNG)
		_map_tex = ImageTexture.create_from_image(src.get_image())
	return _map_tex
