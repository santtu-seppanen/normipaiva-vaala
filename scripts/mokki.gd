extends Node3D
## Mökki: Santtu-isännän vuokramökki Kaisuantie 62, Uutelanperä, Vaala, mallinnettu vuokrailmoituksen kuvien ja
## drone-kuvan mukaan. Erillinen tasku maailman ulkopuolella, tavoitettavissa vain naapurin Pekan kyydillä kotoa. Ympäristö
## 1,9 x 1,9 km oikean kartan mukaan (assets/mokki/kartta.json, tools/mokki_kartta.py: OpenStreetMap, MML:n 2 m
## korkeusmalli koko alueella, kauempana 8 m ruudukkona, tools/kartta/mokki.ps1): Likanen, Syväjärvi,
## Ahveroinen, Tervalampi, Kiiskeroinen,
## Penikka ja muut lammet omilla pinnoillaan, tiet nimineen, pellot, suo, purot, naapurirakennukset ja metsä.
## Kävelyalue on 800 x 800 m; sen ulkopuolinen maisema näkyy horisonttiin asti. Pelilogiikka main.gd:ssä.
##
## Koordinaatit: paikallinen kehys on mökin kehys (mökin pitkä sivu X-akselilla, kuisti +Z eli järvelle päin).
## Karttadata on osoitepisteen kehyksessä (x itään, z etelään); mökki on kiertynyt siihen nähden YARD_ROT_DEG.

const Puupinta := preload("res://scripts/puupinta.gd")
const Tupru := preload("res://scripts/tupru.gd")
const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Huussi := preload("res://scripts/huussi.gd")
const Savustin := preload("res://scripts/savustin.gd")
const Taustarakennus := preload("res://scripts/taustarakennus.gd")
const MeshBundle := preload("res://scripts/mesh_bundle.gd")
const Ajastus := preload("res://scripts/ajastus.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const Terrain := preload("res://scripts/terrain.gd")
const DroneGame := preload("res://scripts/drone_game.gd")
const Palju := preload("res://scripts/palju.gd")
const DartsGame := preload("res://scripts/darts_game.gd")
const TervahautaGame := preload("res://scripts/tervahauta_game.gd")
const Halkopino := preload("res://scripts/halkopino.gd")
const Kiuaskivi := preload("res://scripts/kiuaskivi.gd")
const Kiuas := preload("res://scripts/kiuas.gd")
const Hirsi := preload("res://scripts/hirsi.gd")
const Saunaovi := preload("res://scripts/saunaovi.gd")
const Tervakalvo := preload("res://scripts/tervakalvo.gd")
const Tervavalineet := preload("res://scripts/tervavalineet.gd")
const Kaivonrengas := preload("res://scripts/kaivonrengas.gd")
const Tuli := preload("res://scripts/tuli.gd")
const MetsanAntimet := preload("res://scripts/metsan_antimet.gd")
const Mopo := preload("res://scripts/mopo.gd")
const SanttuPuuhat := preload("res://scripts/santtu_puuhat.gd")
const SanttuTyo := preload("res://scripts/santtu_tyo.gd")
const Pihatyokalut := preload("res://scripts/pihatyokalut.gd")
const Pingiskentta := preload("res://scripts/pingiskentta.gd")
const PumppuMalli := preload("res://scripts/pumppu_malli.gd")
const Muoto := preload("res://scripts/muoto.gd")
const PingisPelaaja := preload("res://scripts/pingis_pelaaja.gd")
const Mokkikoti := preload("res://scripts/mokkikoti.gd")

const DATA_PATH := "res://assets/mokki/kartta.json"
const HEIGHTS_PATH := "res://assets/mokki/rakennukset.json"
const TREES_PATH := "res://assets/mokki/puut.bin"
const Forest := preload("res://scripts/forest.gd")
const Aluskasvit := preload("res://scripts/aluskasvit.gd")
const Kaisua := preload("res://scripts/kaisua.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const Soutuvene := preload("res://scripts/soutuvene.gd")
const MokkiUlko := preload("res://scripts/mokki_ulko.gd")
const Ikkunat := preload("res://scripts/ikkunat.gd")
const Raystaat := preload("res://scripts/raystaat.gd")
const Foliage := preload("res://scripts/foliage.gd")
## Mökin kehys karttakehyksessä: paikallisen origon paikka (m osoitepisteestä) ja kierto (OSM:n mökin mukaan).
const YARD_C := Vector2(1.0, 2.35)
const YARD_ROT_DEG := 17.6
## Kävelyalue karttakehyksessä (x itään, z etelään osoitepisteestä; näkymättömät seinät): 400 m mökin ympäri ja
## pohjoiseen Salmisille ja Keskimmäiselle (Salmisen uimaranta, Ranta-Rosvo, laavu ja tynnyrisauna) asti.
const AREA_MIN := Vector2(-400.0, -1750.0)
const AREA_MAX := Vector2(600.0, 400.0)
## Mökin kävelyalue yhteisessä maailmassa (Vaalan kehys, karttakehys): ympyrä, jonka sisällä Vaalan maasto on leivottu
## mökin omaan maastoon (vaala.gd _patch_mokki_ground). Kävelijä ei pääse sen ulkopuolelle (main.gd _mokki_zone_clamp);
## kauemmas pääsee mopolla (Salmiset, Vaala). Ks. AREA_MIN/MAX: karttadatan (map_data) ja maskin rajaus, ei kävelyalue.
const WALK_C := Vector2(0.0, 90.0)
const WALK_R := 210.0
## Kävelyalue = mökin ympyrä + Kaisuan tilan ympyrä (Kaisuantie 38, 200 m länteen: piha x -213, pellot x -568:aan asti).
## [keskipiste (karttakehys), säde]; ympyrät menevät päällekkäin, joten alue on yhtenäinen.
const KAISUA_HOUSE := "1074444651"  # Kaisuan päärakennus: oma malli (kaisua.gd _build_house)
## Kaisuan pihan sorakenttä paikallisessa kehyksessä (keskipiste, säde); kaisua.gd piirtää soran, Vaalan puut raivataan.
const KAISUA_YARD := [[Vector2(-213.0, 121.0), 25.0], [Vector2(-236.0, 104.0), 7.0], [Vector2(-186.0, 104.0), 10.0]]
## Kolmas ympyrä: Neittävän kylätie (Neittäväntie, asfaltti, kulkee poikittain Kaisuantien päässä 300 m Kaisuan takana, ja
## Mökkiperäntien alku). OSM:n tiet ovat siellä oikeilla paikoillaan; laserkeilattu metsä riittää tiheänä x -650:een asti.
const SHARED_ROADS_REV := 9  # nosta, kun _build_shared_roads:n nauhojen muoto (leveys, nosto, materiaali) muuttuu
## Tiepintojen järjestys jaetussa maailmassa (m maaston yllä). Kaksi eri pintaa samalla korkeudella välkkyy: puro 0,025 < polku 0,035 <
## Vaalan sora 0,04 (vaala.gd LIFT_GRAVEL, reitti kulkee samoja teitä) < mökin soratiet TIE_NOSTO + harja < asfaltti 0,045.
## Harja: tien keskikohta on TIE_HARJA metriä korkeammalla jokaista reunasta mitattua metriä kohti. Risteyksessä päällä on siis aina se
## tie, jonka keskellä ollaan, eikä toisen tien karikkeinen reuna. Leveimmän tien (2,72 m) keskikohta on 0,044:ssä.
## Testi: tools/testit/tievalke.tscn.
const TIE_NOSTO := 0.0415
const TIE_HARJA := 0.0009
const PURO_NOSTO := 0.025
const WALK_ZONES := [[Vector2(0.0, 90.0), 210.0], [Vector2(-370.0, 40.0), 260.0], [Vector2(-680.0, 100.0), 240.0]]
## Oikea Neittävä 1:1 karttaa vastaavana (maasto, metsä, tiet ja rakennukset leivotaan mökin aineistosta, mutta alue on
## Vaalan tilaa eikä kävelyaluetta): Uutelanperäntie ja Neittäväntie kunnes tie liittyy tiivistettyyn Vaalan reittiin kohdassa
## (362, -608), Nuojuankoskentie, Keskimmäisentie ja Taka-Salmisentie sekä Salmiset, Ranta-Rosvo ja Keskimmäisen laavu ja
## tynnyrisauna. Suorakulmiot (karttakehys: x itään, z etelään) ovat ympyröiden (WALK_ZONES) lisäksi "oikeaa aluetta".
## Neljäs suorakulmio on Neittäväntien itäkäytävä varaviivalle (600, -714) ja 100 m sen yli (vaala.gd RAJA_B_KAYTAVA; raja B on
## nyt käytävän länsipuolella Keisarintien risteyksen jälkeen, joten tie jatkuu näkyvissä rajan yli). Viides kattaa
## Keskimmäisentien lenkin Etu-Salmisen kaakkoispuolella: ilman sitä lenkki katkesi 400 m:n matkalta (2026-12-08). Viides
## ulottuu neljänteen asti (z -800): 10 m:n rako katkaisi paperikartalla metsätien (V-199).
const REAL_RECTS := [Rect2(-560.0, -1000.0, 680.0, 900.0), Rect2(-560.0, -2200.0, 1460.0, 1200.0), Rect2(-1200.0, -760.0, 640.0, 840.0),
	Rect2(120.0, -800.0, 600.0, 330.0),
	Rect2(80.0, -1070.0, 490.0, 270.0)]  # Keskimmäisentien lenkki Etu-Salmisen kaakkoispuolella (OSM-pisteet 19-30)


## Etumerkillinen etäisyys kävelyalueen reunaan (karttakehys): negatiivinen sisällä, positiivinen ulkona.
static func zone_sd(p: Vector2) -> float:
	var best := INF
	for z in WALK_ZONES:
		best = minf(best, p.distance_to(z[0]) - float(z[1]))
	return best


## Etumerkillinen etäisyys oikean alueen reunaan: kävelyalue (ympyrät) ja REAL_RECTS. Sisällä maasto, metsä, tiet ja talot
## ovat mökin aineistosta (vaala.gd _patch_mokki_ground); kävelyalue (zone_sd) ratkaisee vain mökin ja Vaalan tilan.
static func real_sd(p: Vector2) -> float:
	var best := zone_sd(p)
	for r: Rect2 in REAL_RECTS:
		var dx := maxf(r.position.x - p.x, p.x - r.end.x)
		var dz := maxf(r.position.y - p.y, p.y - r.end.y)
		best = minf(best, maxf(dx, dz) if dx < 0.0 and dz < 0.0 else Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length())
	return best


## Mökin paikallisen viivan pätkät oikean alueen (real_sd) sisältä: leikkauskohta on alueen reunassa (inset m sisässä), ei viimeisessä
## sisäpuolisessa pisteessä, joten tie ulottuu reunaan asti (puomi, kartat). Palauttaa paikallisen kehyksen pätkät.
static func zone_runs(pts: PackedVector2Array, inset := 0.5) -> Array:
	var runs: Array = []
	var cur := PackedVector2Array()
	for k in pts.size():
		var inside := real_sd(to_map2(pts[k])) < -inset
		if inside:
			if cur.is_empty() and k > 0:
				cur.append(_zone_edge(pts[k], pts[k - 1], inset))
			cur.append(pts[k])
			continue
		if not cur.is_empty():
			cur.append(_zone_edge(pts[k - 1], pts[k], inset))
		if cur.size() > 1:
			runs.append(cur)
		cur = PackedVector2Array()
	if cur.size() > 1:
		runs.append(cur)
	return runs


## Alueen reunan piste janalla sisäpisteestä a ulkopisteeseen b (puolitushaku, paikallinen kehys).
static func _zone_edge(a: Vector2, b: Vector2, inset: float) -> Vector2:
	var lo := 0.0  # sisällä
	var hi := 1.0  # ulkona (tai reunan sisäpuolella inset:n verran)
	for i in 14:
		var mid := (lo + hi) / 2.0
		if real_sd(to_map2(a.lerp(b, mid))) < -inset:
			lo = mid
		else:
			hi = mid
	return a.lerp(b, lo)


## Lähin piste kävelyalueen sisällä (reunasta inset m sisään), jos p on ulkona; muuten p.
static func zone_clamp(p: Vector2, inset := 1.0) -> Vector2:
	if zone_sd(p) <= -inset:
		return p
	var best := p
	var bd := INF
	for z in WALK_ZONES:
		var c: Vector2 = z[0]
		var q: Vector2 = c + (p - c).normalized() * (float(z[1]) - inset) if p != c else c
		if zone_sd(q) > -inset + 0.01:
			continue
		var d := p.distance_to(q)
		if d < bd:
			bd = d
			best = q
	return best
const VIEW_PAD := 550.0  # maasto, metsä ja kohteet näkyvät näin kauas kävelyalueen ulkopuolelle
const INNER_HALF := 144.0  # tarkka 2 m maastoverkko pihan ympärillä (2 m korkeusmallin alue)
const FAR_GRID := 8.0  # kauempana maastoverkon ruutu
const MASK_STEP := 4.0  # teiden ja pihojen hakuruudukko (ks. _mask)

# Pihan asettelu: mökki OSM:n rakennuksen kohdalla, sauna, palju ja laituri drone-kuvasta.
# Rannan puolella kuistilta katsottuna vasemmalta oikealle (+X -> -X): savusauna, palju ja kesäkeittiö.
const RIDE_LOCAL := Vector3(-7.0, 0, -29.0)    # Kaisuantien varressa mökin takana
## Savusauna: rungon keskipiste ja koko (x, z), ovi järvelle (+Z) ja oven edessä terassi saman harjakaton alla.
const SAUNA_C := Vector3(5.9, 0, 19.1)
const SAUNA_SIZE := Vector2(3.4, 2.9)
const SAUNA_TERRACE := 2.4
const SAUNA_DOOR_X := -0.8                     # oviaukon keskikohta etuseinässä (rungon kehys)
const SAUNA_BENCH_Y := 1.0                     # ylälauteen pinta
const SAUNA_LOCAL := Vector3(6.85, 0, 19.65)   # kiuas savusaunan sisällä oven oikealla puolella
const SAUNA_KIULU := Vector3(1.15, 0.65, -0.15)  # kiulu alalauteella kiukaan vieressä (rungon kehys, cutscene.gd)
const TUB_LOCAL := Vector3(-0.7, 0, 14.8)      # puulämmitteinen palju
const DART_LOCAL := Vector3(4.2, 0, 8.0)       # heittopiste tikkataulun edessä (taulu männyssä)
const DART_TREE := DART_LOCAL + Vector3(0, 0, 3.0)  # tikkataulun mänty
const TAULU_R := 1.6  # tikkakisan voi aloittaa näin läheltä taulun mäntyä (taulut ovat 3,2 m päässä toisistaan)
const DART_BOARD_UP := 1.5  # taulun keskusta maasta
const MTIKKA_TREE := DART_TREE + Vector3(3.2, 0, 0)  # mökkitikan mänty dartsin männyn vieressä
const MTIKKA_LOCAL := MTIKKA_TREE - Vector3(0, 0, 5.32)  # heittoviiva 5 m taulun etupinnasta (taulu 0,32 m männyn edessä)
const DOCK_LOCAL := Vector3(8.9, 0, 55.4)      # laiturin pää Likasella
const KITCHEN_LOCAL := Vector3(-12.6, 0, 16.2) # kesäkeittiön savustimen edessä (katoksen alla)
const SANTTU_LOCAL := Vector3(-1.5, 0, 6.5)    # pihatuolilla kuistin edessä
## Vieraan kanto Santun kannon oikealla (#161 kalja kannolla): 2,2 m sivuun, ei Santun puhesäteen (2 m) sisällä.
const GUEST_LOCAL := SANTTU_LOCAL + Vector3(2.2, 0, 0.3)
## Kuistin patja (mökin kehyksen x, z; penkin edessä: pää rungon z -3,0, jalkopää kaiteen sisäpuolella -4,8),
## penkin syvyys ja istuimen korkeus kannesta (#161).
const PORCH_MATTRESS := Vector2(-2.5, 2.9)
const PORCH_BENCH_DEPTH := 0.45
const PORCH_BENCH_GAP := 0.03  # penkin takareunan rako seinään
## Sitting_Idle: istuinpinta juuren yllä. Mitattu (tools/testit/arki_a_kuvat.gd, Asento.seat_report, pinta 0,53 m): lantio
## sohvalla 0,065 m ja vieraan kannolla 0,031 m pinnan sisässä. Väli, joka sopii molempiin; Santun oma kanto samoin
## (0,42 m juuren yllä lantio jäi istuma-asennon asetuttua 0,046 m pinnan yläpuolelle).
const SEAT_OVER_ROOT := 0.475
## Juuri istuimen etureunan edessä: polvet ovat 0,15 m juuren takana, sääret roikkuvat niistä (rako 0,04 m).
const SEAT_ROOT_FWD := 0.19
const GUEST_SEAT_FWD := 0.45  # vieraan kannon keskeltä juureen (kanto r 0,26 + SEAT_ROOT_FWD)
## Pihan nuotiopaikka paljun edessä (kaivonrengas, _build_nuotio): Santun ja vieraan kannolla istutaan kasvot sitä kohti.
const NUOTIO_LOCAL := TUB_LOCAL + Vector3(0.2, 0, -3.8)
const NUOTIO_PUTKI := Vector3(0.5, 0, 1.0)  # ritilän putki paljun puolella: ei kannoilta katsovan ja tulen välissä
const PORCH_DECK_TOP := 0.65  # kuistin kannen pinta maan (h) yllä: perustus 0,62 + laudan yläpinta 0,03
const PORCH_SEAT_H := 0.05 + SEAT_OVER_ROOT  # penkin istuin kannen yllä (juuri 5 cm kannen yllä kuten kannolla)
## Istuessa hahmon juuri kannon keskeltä: Sitting_Idlen lantio on 0,33 m juuren takana ja 0,54 m sen yläpuolella,
## joten juuri kannon eteen (kohti mökkiä, -Z) ja maan tasalle, niin takapuoli osuu kannon (SEAT_OVER_ROOT juuren yllä) päälle.
const SANTTU_SEAT := Vector3(0, 0.05, -0.33)  # y: Sitting_Idle:n jalkaterät ovat juurta 5 cm alempana, joten juuri 5 cm maan päälle (kanto +5 cm)
const HUNT_LOCAL := Vector3(-30.0, 0, 5.0)     # metsästyslava syvemmällä metsässä, tien ja polun ulkopuolella
## Metsästyslavan edessä (lännessä) oleva aukea, jolle riista tulee (hunt_game.gd): metsä ei kasva sille.
const HUNT_GLADE := Vector2(HUNT_LOCAL.x - 14.0, HUNT_LOCAL.z)
const HUNT_GLADE_R := 10.0
const PINGIS_KENTTA := Vector3(-5.9, 0, 8.65)  # pihapingiksen keskirajan köysi (pingiskentta.gd): kenttä mahtuu Santun kannon ja nuotion väliin
const PINGIS_LOCAL := PINGIS_KENTTA + Vector3(0, 0, -2.4)  # mailat kannolla köyden jatkeella mökin puolella: ottelun kamera on toisella puolella
const DRONE_LOCAL := Vector3(-14.2, 0, 7.8)    # RC-helikopterin lava etupihalla pingiskentän päätyrajan ja kompostin välissä: näkyy Santun luota, ei saapumisreitillä
const MOPO_LOCAL := Vector3(-1.2, 0, -8.0)     # Paapelin mopo parkissa mökin takana: E ajaa Vaalaan Siitariin
## Santun hommat (santun_hommat.gd, main.gd _hommat_*): puupaikka, halkopino, huussi, komposti, päädyn nurmikko,
## tikkaat räystääseen, ampiaispesä saunan terassilla, laiturin korjauskohta ja paljun pumppu rannassa.
const PUU_SAW_LOCAL := Vector3(-18.0, 0, 14.5)   # sahapukki kesäkeittiön takana
const PUU_CHOP_LOCAL := Vector3(-15.2, 0, 13.4)  # pilkkomispölkky
const PUU_CHOP_TOP := 0.52  # pölkyn yläpinta
const PUU_SAHAUS_Z := 0.50  # sahauskohta tukissa (sahapukin z)
const PUU_KARRY := Vector3(0.66, 0, -0.55)  # kottikärryt pölkyn vieressä: Santtu ottaa niistä halon vasemmalla kädellä
const HALKO_LOCAL := Vector3(-15.3, 0, 18.6)     # halkopinon edessä: syli halkoja savusaunaan
const HUUSSI_LOCAL := Vector3(-12.5, 0, -2.0)    # huussi pihan laidalla, ovi pihalle (+Z)
const HUUSSI_HATCH_LOCAL := Vector3(-12.5, 0, -3.3)  # takaluukku, josta sanko otetaan
const KOMPOSTI_LOCAL := Vector3(-18.5, 0, 5.5)
## Päädyn nurmikko (paikallinen x/z) ja Santun vanha leikkuri sen kulmassa.
const LAWN_RECT := Rect2(7.8, -3.5, 3.8, 9.0)
## Pihan hiekka: soikion keskipiste ja säteet, nosto näkyvän maaston yllä (pinta seuraa maaston ruudukkoa, joten 2 cm riittää).
const HIEKKA_KESKI := Vector2(-2.0, 6.0)
const HIEKKA_SADE := Vector2(19.0, 17.0)
const HIEKKA_NOSTO := 0.02
const LAWN_MOWER_LOCAL := Vector3(8.4, 0, -3.0)
## Tervahauta (tervahauta_game.gd) metsässä rannasta katsottuna mökin oikealla puolella, 73 m mökiltä: harjanteen tasainen kohta
## mäntykankaalla, tynnyrin puoli vähän alempana (etsitty korkeusmallista: ei vettä, suota, teitä eikä kätköjä lähellä). Pelaaja
## seisoo haudan +Z-puolella. TERVA_AUKIO = puista raivattu säde. Santtu merkkaa paikan karttaan (main.gd terva_kartalla).
const TERVA_LOCAL := Vector3(72.0, 0, -13.0)
const TERVA_AUKIO := 6.5
const LADDER_LOCAL := Vector3(0.4, 0, -4.6)      # tikkaat takaseinän räystääseen (räystäs z = -3.75)
const GUTTER_Z := -3.85                           # ränni takaräystään alla
const GUTTER_UP := 2.78                           # rännin korkeus mökin lattiatason maasta
const WASP_STAND_LOCAL := Vector3(5.2, 0, 21.35)  # ampiaispesän edessä saunan terassilla
const WASP_NEST_LOCAL := Vector3(4.6, 1.95, 22.75)  # pesä terassin katon alla järvenpuoleisessa kulmassa
const DOCK_FIX_LOCAL := Vector3(8.9, 0, 49.0)    # laiturin lahot laudat
const DOCK_WOOD := Color(0.5, 0.38, 0.24)  # laiturin lankut
## Savusaunan korjaus (Santun homma): rannan kivikasa, sisällä kiuas ja lauteet, itäseinä tervaukseen, takaseinällä
## räppänä ja terassilla ovi. Korjaamaton sauna lämpiää hitaasti ja savuttaa pitkään (sauna_fixed).
const KIVI_LOCAL := Vector3(5.0, 0, 42.0)
## Kivien keruupeli (kivet_game.gd): kyykkypaikka kasan maan puolella, katse kasaan ja järvelle (+Z), ja sinkkisanko oikealla edessä.
const KIVI_PELI_LOCAL := KIVI_LOCAL - Vector3(0, 0, 1.85)
const KIVISANKO_LOCAL := KIVI_PELI_LOCAL + Vector3(-0.4, 0, 0.36)
## Hiekkalaikku kivikasan alla (pinnan tekee vaala.gd _build_mokki_yard): keskipiste ja säde. Kattaa kasan, keruupelin kivet,
## pelaajan paikan ja katsojan (kivet_game.gd).
const KIVIHIEKKA_C := KIVI_LOCAL + Vector3(0.3, 0, -0.9)
const KIVIHIEKKA_R := 2.9


## Kivikasan hiekkalaikun reunan etäisyys keskeltä kulmassa a (z-suunnassa 0,9-kertaisena): vaala.gd _build_mokki_yard piirtää saman.
static func kivihiekan_reuna(a: float) -> float:
	return KIVIHIEKKA_R * (1.0 + 0.1 * sin(a * 3.0 + 0.8) + 0.06 * sin(a * 7.0 + 2.1) + 0.025 * sin(a * 17.0 + 0.4))


const KORJAUS_IN_LOCAL := Vector3(5.75, 0, 19.75)
const KORJAUS_TERVA_LOCAL := Vector3(9.45, 0, 19.1)
const KORJAUS_OVI_LOCAL := Vector3(5.1, 0, 21.3)
const RAPPANA := Vector2(0.9, 1.755)  # räppänän aukon keskikohta takaseinässä (rungon kehys: x ja korkeus lattiasta)
const KORJAUS_RAPPANA_LOCAL := Vector3(6.8, 0, 16.75)
const BROKEN_HEAT := 0.55
const BROKEN_SMOKE := 1.8
## Viinakätköt mökin ympäröivässä metsässä geokätköjen tapaan: kompassi ja HUD näyttävät lähimmän löytämättömän
## kätkön suunnan ja matkan (main.gd _viina_logic). Paikat arvotaan kiinteällä siemenellä (viina_positions);
## "at" = kohteen mukana (rosvo: viski patsaan takana; rosvo_metsa ja laavu_metsa: metsässä VIINA_KAUKO_R:n päässä
## Ranta-Rosvosta ja tynnyrisaunan laavusta), nämä listan lopussa, viski viimeisenä.
const VIINA := [
	{"id": "kossu", "desc": "Koskenkorva 0,5 l", "spot": "kivikasan alta"},
	{"id": "jallu", "desc": "Jaloviina 0,5 l", "spot": "kaatuneen kuusen juurakosta"},
	{"id": "minttu", "desc": "Minttu 0,35 l", "spot": "sammalmättään alta"},
	{"id": "salmari", "desc": "Salmiakkikossu 0,5 l", "spot": "kannon kolosta"},
	{"id": "lakka", "desc": "Lakkalikööri 0,5 l", "spot": "kiven kupeesta"},
	{"id": "pontikka", "desc": "Pontikkapullo 0,7 l", "spot": "risukasan alta"},
	{"id": "gini", "desc": "Gini 0,5 l", "spot": "kuusen juurelta Rosvon metsästä", "at": "rosvo_metsa"},
	{"id": "vodka", "desc": "Vodka 0,5 l", "spot": "sammalkiven alta Rosvon metsästä", "at": "rosvo_metsa"},
	{"id": "rommi", "desc": "Rommi 0,5 l", "spot": "varpujen seasta Rosvon metsästä", "at": "rosvo_metsa"},
	{"id": "konjakki", "desc": "Konjakki 0,5 l", "spot": "kiven kolosta tynnyrisaunan metsästä", "at": "laavu_metsa"},
	{"id": "likoori", "desc": "Mesimarjalikööri 0,5 l", "spot": "kivien alta tynnyrisaunan rannan tuntumasta", "at": "laavu_metsa"},
	{"id": "punssi", "desc": "Punssi 0,7 l", "spot": "kivikasasta tynnyrisaunan metsästä", "at": "laavu_metsa"},
	{"id": "viski", "desc": "Viskipullo 0,7 l", "spot": "Ranta-Rosvon takaa", "at": "rosvo"},
]
const VIINA_R := Vector2(45.0, 220.0)  # etäisyys mökistä (min, max)
const VIINA_GAP := 45.0                # kätköjen väli vähintään
const VIINA_KAUKO_R := Vector2(22.0, 85.0)  # Rosvon ja laavun metsäkätköt: etäisyys kohteesta
const VIINA_KAUKO_GAP := 28.0

# Karttageometria (ks. minimap.gd ja paper_map.gd: mökin piha piirretään Neittävä–Vaala-kartalle).
const YARD_CENTER := Vector2(-2.0, 10.0)
const YARD_R := Vector2(21.0, 19.0)
const GRID_STEP := 2.0   # maastoverkon ja törmäyksen ruutu (korkeusmallin tarkkuus)
const COTTAGE_LOCAL := Vector2(0.0, -1.0)
## Mopon avainten naula kuistin seinässä penkin yllä (#166): mökin kehyksessä x, z (seinän pinta z 1,5) ja y kivijalan
## päältä (rungon found_h). Kuistin kannelta käsin; ulko-ovelta (DOOR_LOCAL) 1,5 m, ettei E osu oveen.
const AVAIN_NAULA := Vector3(2.6, 1.55, 1.5)
var avaimet_node: Node3D  # naulan avaimet (main.gd piilottaa, kun mopo on auki)
## OSM-rakennukset, jotka mallinnetaan käsin (mökki) tai jätetään tyhjäksi tontiksi (käyttämätön vaja purettu).
const LAAVUN_MAJA := "1555231710"  # OSM: rakennus keskimmäisen laavun rannassa, 23 m nuotiolta
const OWN_BUILDINGS := ["1074462394", "1555232405"]
## Rakennusrekisterin mukaan pelin aikaa myöhemmät talot (talousrakennus 2015, loma-asunto 2017), pois myös Neittävän kartalta
## (vaala.gd MYOHEMMAT_IDS -100398 ja -100338).
const MYOHEMMAT := ["1074462411", "1555232595"]
const COTTAGE_SIZE := Vector2(9.4, 5.0)

const SAUNA_BURN := 260.0   # s sytytyksestä sammumiseen
## Savusaunan lämmitys: syli palaa SAUNA_FUEL_LOAD s, pesään mahtuu SAUNA_FUEL_MAX s, ja täyteen lämpöön menee
## noin 1 / SAUNA_HEAT_RATE s tulta. Savut tuulettuvat SAUNA_CLEAR s:ssa, ja lämmin kiuas jäähtyy hitaasti.
const SAUNA_FUEL_LOAD := 30.0
const SAUNA_FUEL_MAX := 60.0
const SAUNA_HEAT_RATE := 1.0 / 75.0
const SAUNA_CLEAR := 22.0
const SAUNA_COOL := 1.0 / 500.0
const TUB_HEAT := 30.0
const TUB_BURN := 320.0

## Santun jutut: vuokraisännän ylpeydet mökistä (sisältö oikean vuokrailmoituksen mukaan, sanat 90-luvulle).
const SANTTU_LINES := [
	"Oon ollu vuokraisäntänä kohta viis vuotta. Kukaan ei oo vielä valittanu kirjallisesti!",
	"Ilmotus oli Tervareitissä viime viikolla. Vieraskirja on vielä tyhjä.",
	"Muilla mökeillä on vieraskirjat täynnä kehuja. Kyllä tää meijänki vielä täyttyy.",
	"Parkkipaikka on ilmainen, harvinaista täällä päin.",
	"Suodatinkahvia on aina tarjolla. Se on listan kohokohtia, usko tai älä.",
	"Savusauna ja puulämmitteinen palju – kokeile molempia, ennen ku lähet.",
	"Pihalla on ulkokeittiö ja savustin. Kokkaa jotain, jos on aikaa.",
	"Lähin kauppa on Vaalassa, viistoista kilsaa. Täällä on rauhallista.",
	"Opiskelin Oulun yliopistossa. Sitä ei tästä äkkiä arvais.",
	"Vuokraisäntä vastaa aina puhelimeen. Paitsi kun oon saunassa.",
]
const SANTTU_AMBIENT := [
	"Löylyä riittää, älä säästele.", "Palju lämpiää hitaasti, mutta kunnolla.",
	"Kahvia on keittiössä, ota rohkeasti.", "Tikkaa saa heittää, puuta ei tarvi säästellä.",
	"Ilta on kaunis järvellä.", "Rauhallista täällä, ei naapureita lähelläkään.",
]
## Saaliit: nimi partitiivissa (sopii lauseeseen "Sait ...") ja tyypillinen paino kiloina.
const FISH := [
	{"name": "särjen", "nom": "särki", "kg": 0.25}, {"name": "ahvenen", "nom": "ahven", "kg": 0.35},
	{"name": "lahnan", "nom": "lahna", "kg": 0.9}, {"name": "hauen", "nom": "hauki", "kg": 1.6},
	{"name": "mateen", "nom": "made", "kg": 0.8},
]
const FISH_JUNK := ["vanhan kumisaappaan", "ruosteisen peltitölkin", "jonkun kadonneen lippiksen", "pelkän oksankappaleen"]
const FISH_MISS_LINES := ["Kala vei syötin.", "Onki jäi tyhjäksi.", "Siima venähti tyhjää.", "Ei tällä kertaa."]

var boat_parked: Node3D
var sauna_fire_on := false
var sauna_fire_time := 0.0
var tub_fire_on := false
var tub_fire_time := 0.0

var santtu: Node3D
## Santun puuhastelu pihalla (santtu_puuhat.gd), kahvikuppi ja puuhan esine kädessä.
var puuhat: Node
var _mug: Node3D
var tyo: RefCounted  # Santun käynnissä oleva työ (santtu_tyo.gd); santtu_puuhat.gd päivittää liikkeen
var _tyokalut := {}  # laji -> pihalla lojuvat solmut, jotka ovat piilossa, kun Santtu käyttää niitä
var _pingis_mailat: Array = []  # kannolla: mailat ja pallo
var _tyokalu_kaytossa: Array[Node3D] = []
var _nouto: Node3D  # kottikärryissä oleva halko, jonka Santtu nostaa pölkylle
var _bubble: Label3D
var _name_label: Label3D
var _bubble_t := 0.0
var _t := 0.0
var _sauna_fire: Node3D
const HEHKU_SUULLA := Vector3(-0.62, 0.38, 0.0)  # kiukaan tulesta (kiuas.gd: suu -X, ala 0,475): 0,2 m suun edessä
var _tub_fire: Node3D
## Offset-savustimen tulipesä ja piipun savu (main.gd säätää lämmön mukaan, set_smoker()).
var savustin: Node3D  # savustin.gd: malli, mittari ja paistinpannu
var _smoker_fire: Node3D
var _smoker_smoke: CPUParticles3D


## Rakennettu? Mökkialue (500 m maasto, metsä, rakennukset) rakennetaan vasta tarvittaessa (ensure_built),
## ettei pelin käynnistys hidastu noin 2 sekunnilla. Kartat ja sijaintilaskut (map_data, h, gpos) toimivat ilman.
var built := false
var _pa_out: AudioStreamPlayer3D

## Savusauna: lämpö (0–1), polttopuuta pesässä (s), savua saunassa (0–1). Täysi lämpö polttaa pesän loppuun,
## ja ennen löylyä savujen pitää tuulettua (häkä). Ks. main.gd _sauna_logic.
var sauna_heat := 0.0
var sauna_fuel := 0.0
var sauna_smoke := 0.0
var sauna_heated := false
var sauna_fixed := false  # savusauna korjattu (Santun homma): lämpiää ja tuulettuu normaalisti
## Savusaunan hirsien terva (hirsi.gdshader): korjattu sauna on tervattu joka puolelta. Korjauksen aikana Santtu on vetänyt muut
## seinät (terva_muut), ja itäseinä on pelaajan työ (terva_game.gd): kesken jäänyt kalvo näkyy seinässä, tehty = terva_tehty.
var terva_muut := false:
	set(v):
		if v != terva_muut:
			terva_muut = v
			terva_piirra()
var terva_tehty := false
var tervakalvo: Tervakalvo  # itäseinän kalvo tässä pelissä; null = ei aloitettu
var itahirret: Array = []  # itäseinän hirret [[y, säde, siemen], ...] rungon kehyksessä
var _hirsi_mat: ShaderMaterial
var _itahirsi_mat: ShaderMaterial
var _terva_teline: StaticBody3D  # lankut pukkien päällä seinän vieressä, kun tervaus odottaa
var _terva_valineet: Node3D  # sanko, harja ja kansi telineellä
var _sauna_roof: Array[MeshInstance3D] = []  # katto, päätykolmiot ja sisäkatto (piilotetaan, kun pelaaja on sisällä)
var _sauna_cut := false
var _sauna_door: Node3D
var ovi := {}  # saunan lautaovi (saunaovi.gd ovi): kehys, sarana, vino, koukku, ruuvit
var rappana := {}  # takaseinän räppänä (saunaovi.gd rappana)
var ovi_tehty := false  # korjauksen vaihe: ovi on nostettu suoraan ja ruuvattu, muu voi olla kesken
var rappana_auki := false  # räppänä on auki tukikepin varassa
var _sauna_body: StaticBody3D
signal sauna_event(kind: String)  # "sammui", "kuuma", "valmis"
var _sauna_smoke_fx: CPUParticles3D  # räppänästä
var _sauna_ovisavu: CPUParticles3D  # ovesta
## Palju: vettä (0–1), likaa (0–1) ja pumppu järvestä.
var palju_level := 1.0
var palju_dirt := 0.0
var pump_on := false
var _palju_hoyry: CPUParticles3D
var palju: Node3D  # allas, vesi, levät ja harjaus (palju.gd)
var _pump_sound: AudioStreamPlayer3D
var _hose: Node3D
## Hommien esineet: huussin kärpäset, kompostin pinta, ampiaispesä, laiturin paikkalaudat, tikkaat.
var huussi_flies: CPUParticles3D
const HALKOSYLI := 5  # halkoja sylissä (kanto.gd halot)
const HALOT_AAMULLA := 20  # Santtu täydentää aloitetun pinon yön aikana vähintään tähän
var halot_pinossa := 30  # aloitetun pinon halot (halkopino.gd aloitettu), talteen tallennukseen
var _halot_avoin: MeshInstance3D
var huussi_node: Node3D  # huussin malli (huussi.gd): meta "wc" vessapelille
var komposti_soil: MeshInstance3D
var wasp_nest: Node3D
## Mökin rungon ikkunalasit [mesh, seinä ("etu", "taka", "lovi")]: ikkunoista näkyy sisätila (mokki_ikkunat.gd).
var window_glass: Array = []
var cottage_body: Node3D
## Rungon ikkunaseinien viitepisteet (rungon kehys): vastaavat sisätilan PORTAL_REFS-pisteitä (mokki_interior.gd).
## Lattia (sisätilan y 0) on rungossa seinän alareunassa found_h = 0,62.
const PORTAL_REFS := {"etu": Vector3(-1.8, 0.62, -2.5), "pesu": Vector3(1.3, 0.62, -2.5), "taka": Vector3(2.7, 0.62, 2.5), "lovi": Vector3(-4.15, 0.62, -1.2)}
var terva_props: Node3D  # tervahaudan paikan rekvisiitta (piilotetaan pelin ajaksi)
var terva_jaannos: Node3D  # poltettu hauta ja tervatynnyri (näkyy poltetun päivän)
var dock_body: Node3D
var dock_patch: Node3D
var ladder: Node3D
var _forests: Array = []  # metsä ja pihan männyt (Santun reitinhaun esteet)
var cottage_base := 0.0  # mökin lattiatason maan korkeus (rännipelin kehys)
var _sauna_portaat := Vector2.ZERO  # terassin portaiden pituus (-X:ään) ja korkeus
var sauna_base := 0.0  # savusaunan ja terassin lattiataso (ampiaispelin kehys)
var kaisua: Node3D  # Kaisuan tila (kaisua.gd), rakennetaan mökin mukana


## Yhteinen maailma: Vaalan maailma (vaala.gd), jonka kehykseen mökki on sijoitettu (main.gd asettaa world_builder:in).
## Maasto, vedet, tiet, naapurit ja metsä tulevat Vaalasta (se leipoo maaston mökin omaksi, vaala.gd _patch_mokki_ground);
## mökki rakentaa vain oman pihansa, laiturin ja kohteensa. Salmisten ja Keskimmäisen kohteet ovat Vaalan järviseudulla.
var world_builder := Callable()
var _drone_y := NAN  # RC-helikopterin lavan korkeus (drone_pinta), kun piha on rakennettu
var shared: Node3D = null


## defer_farm: Kaisuan tila (1,2 s) jätetään rakentamatta (finish_farm), jotta käynnistys ei odota sitä; peli rakentaa sen
## heti päävalikon auettua. Kaikki Kaisuan käyttö tarkistaa kaisua.built.
func ensure_built(defer_farm := false) -> void:
	if built:
		return
	built = true
	for st: Callable in _rakennusvaiheet():
		st.call()
	_rakennus_loppuun(defer_farm)


## Sama vaiheittain (korutiini, käynnistyksen lataus ennakkovalikon tai alkuvideon takana): ruutu jokaisen vaiheen
## välissä, ja metsä (Forest.load_data, ~0,8 s) taustasäikeessä ennen puuhun liittämistä.
var _rakentuu := false  # ensure_built_vaiheittain kesken: piha on vasta osin rakennettu (_process odottaa)


func ensure_built_vaiheittain(defer_farm := false) -> void:
	if built:
		return
	built = true
	_rakentuu = true
	for st: Callable in _rakennusvaiheet():
		set_meta("vaihe", str(st.get_method()))
		Ajastus.alku()
		if st == _build_forest:
			var f := Forest.new()
			Taustarakennus.irti.append(f)
			# Raivausruudukko (~0,6 s) ja metsä samassa taustatehtävässä: kumpikaan ei käytä puuta (vain karttadataa).
			# Sidottu metodi, ei lambda: kesken jäänyt korutiini piti lambdan elossa skriptin jälkeen, ja Godot kaatui sulkiessa.
			if not await Taustarakennus.saie(get_tree(), _lataa_metsa.bind(f), "mökin metsä"):
				if is_instance_valid(f):  # pakotetussa lopetuksessa Taustarakennus.lopeta vapautti sen jo
					f.free()
				return  # peli suljettiin kesken
			Taustarakennus.irti.erase(f)
			add_child(f)
			_forests.append(f)
			Aluskasvit.lisaa(f, ground_h, _metsanpohjaa)
		else:
			st.call()
		Ajastus.osa("piha: %s" % st.get_method())
		await Taustarakennus.ruutu(get_tree())
		Ajastus.osa("piha: ruutu")
	_rakennus_loppuun(defer_farm)
	Ajastus.osa("piha: loppu")
	_rakentuu = false


func _rakennusvaiheet() -> Array[Callable]:
	if world_builder.is_valid():
		shared = world_builder.call()
	var v: Array[Callable] = []
	if shared == null:
		v.append(_build_ground)
	v.append(_build_lake_and_dock)
	# Yhteisessä maailmassa Vaalan maasto ja vedet ovat jo paikallaan; mökin omat tiet, naapurit ja metsä (laserkeilattu,
	# kuten ennen) rakennetaan kävelyalueelle, ja Vaalan puut raivataan sieltä pois (vaala.gd _clear_mokki_zone_trees).
	if shared == null:
		v.append(_build_neighbors)
	else:
		v.append(_build_shared_roads)
		v.append(_build_neighbors.bind(true))
	v.append_array([_build_forest, _build_cottage, _build_summer_kitchen, _build_savusauna, _build_hottub, _build_yard_extras,
		_build_hunt_spot, _build_viina_caches, _build_mopo, _build_pingis_spot, _build_trees, _build_santtu, _build_chore_spots,
		_build_terva_site])
	if shared == null:
		v.append(_build_north_sites)
	return v


func _rakennus_loppuun(defer_farm: bool) -> void:
	# Kaikki pihan rakennukset ja esineet maanpinnalle (maasto ja vesi ovat jo oikealla korkeudella).
	for c in get_children():
		if c is Node3D and not c.has_meta("ground"):
			c.position.y += h(c.position.x, c.position.z)
		if c.has_method("maahan"):  # Korpi-Kallen leiri näkyvän maan pintaan osa kerrallaan
			c.maahan(self)
	cottage_base = h(0.0, -1.0)
	sauna_base = _sauna_body.position.y + 0.15  # terassin kansi
	_pumppu_maahan()
	_build_hose()
	# Kaisuan tila (kaisua.gd) kaikkien jälkeen: maassa valmiiksi, ei siirretä.
	rebuild_kaisua(defer_farm)
	_nav_build()  # Santun reittiruudukko latauksessa, ettei ensimmäinen reitti nykäise peliä


# --- Pohjoiset kohteet: Salmisen uimaranta, Ranta-Rosvo ja Keskimmäisen laavu --------------------------------
## Karttakehyksessä (osoitepisteestä): Keskimmäisen laavu 64.520298 N 26.676739 E (tynnyrisauna, laituri, jolta
## uidaan ja kalastetaan, ja soutuvene). Ranta-Rosvo ja Salmisen uimaranta ovat asfaltoidun Nuojuankoskentien
## (8794) varrella: patsas tien itäpuolella Taka- ja Pikku-Salmisen välissä, uimaranta Taka-Salmisen länsirannalla
## tien vieressä (Google Mapsin kuvan mukaan). Paikat lasketaan järvien rantaviivasta (map_data), joten laituri
## osuu veteen.
const LAAVU_MAP := Vector2(456.0, -1653.0)
## Tiet, jotka puuttuvat OSM:stä mutta näkyvät ilmakuvassa (käyttäjän kuva 2026-12-08), karttakehyksessä: Etu-Salmisen
## eteläpuolella metsätiet 1074864350 (pää -147, -904) ja 662722419 (pää -33, -885) yhdistyvät, joten Etu- ja
## Taka-Salmisen ympäri pääsee ajamaan (testi mokkimopo_jarviseutu: salmiset).
const EXTRA_ROADS := [
	{"type": "track", "name": "", "pts": [Vector2(-147.0, -904.0), Vector2(-118.0, -899.0), Vector2(-88.0, -893.0),
		Vector2(-60.0, -888.0), Vector2(-33.0, -885.0)]},
]
const ROSVO_MAP := Vector2(-340.0, -1256.0)
const BEACH_MAP := Vector2(-315.0, -1450.0)
const BEACH_LAKE := "Taka-Salminen"
## Nuojuankoskentie Ranta-Rosvon kohdalla on patsaasta länteen (karttakehys); patsas katsoo Pikku-Salmiselle
## (rosvo_face), tämä on varasuunta.
const ROSVO_FACE_MAP := Vector2(-1.0, 0.0)
## Tynnyrimäki (#110, rikos/temppu_tynnyri.gd): vierityslinja Nuojuankoskentien ja Pikku-Salmisen välisessä rinteessä
## (karttakehys): [harjan piste, suunta alas (yksikkövektori), linjan pituus järveen asti (m), raivauksen puolileveys (m)].
## MML:n 2 m korkeusmallissa (kartta.json dem_far) harjalta Etu-Salmisentielle on n. 7 m pudotusta 25 m:n matkalla.
const TYNNYRIMAKI := [Vector2(-344.2, -1053.8), Vector2(0.70711, -0.70711), 50.0, 4.5]
var laavu_fire := Vector3.ZERO   # laavun nuotio (paikallinen, maan tasolla)
var barrel_door := Vector3.ZERO  # tynnyrisaunan oven edusta
var north_dock := Vector3.ZERO   # Keskimmäisen laiturin pää kannen tasolla
var north_dock_dir := Vector2(0, 1)  # laiturilta järvelle
var north_boat: Node3D           # soutuvene laiturin kyljessä (kalastus)
var rosvo_pos := Vector3.ZERO    # patsaan edusta
var beach_pos := Vector3.ZERO    # Salmisen uimarannan vesiraja
var _beach_dir := Vector2(0, 1)  # rannalta järvelle
var _beach_wl := 0.0             # Taka-Salmisen vedenpinta (paikallinen)
var _barrel_body: Node3D         # tynnyrisauna (välianimaation kehys)


## Rantaviivan lähin piste järvellä nimeltä name pisteestä p (paikallinen) ja suunta järvelle. [] jos ei järveä.
static func shore_near(name: String, p: Vector2) -> Array:
	var data := map_data()
	var best := INF
	var out := []
	for i in data.water.size():
		if data.water_names[i] != name:
			continue
		var poly: PackedVector2Array = data.water[i]
		for k in poly.size():
			var q := Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])
			if q.distance_to(p) < best:
				best = q.distance_to(p)
				var d := (q - p).normalized()
				if in_water(q.x + d.x * 3.0, q.y + d.y * 3.0) == false:
					d = (poly[(k + 1) % poly.size()] - poly[k]).normalized().orthogonal()
					if not in_water(q.x + d.x * 3.0, q.y + d.y * 3.0):
						d = -d
				out = [q, d, i]
	return out


func _build_north_sites() -> void:
	_build_salminen_beach()
	_build_rosvo()
	_build_keskimmainen()


## Salmisen uimaranta Taka-Salmisen länsirannalla: kyltti "maailman paras uimaranta" ja penkki tien puolella.
func _build_salminen_beach() -> void:
	var sh := shore_near(BEACH_LAKE, to_local2(BEACH_MAP))
	if sh.is_empty():
		return
	var q: Vector2 = sh[0]
	var d: Vector2 = sh[1]
	var side := d.orthogonal()
	beach_pos = Vector3(q.x, h(q.x, q.y), q.y)
	_beach_dir = d
	_beach_wl = water_level(sh[2])
	var sp := q - d * 7.0 + side * 4.0
	var sign := Node3D.new()
	sign.position = Vector3(sp.x, 0, sp.y)
	sign.rotation.y = atan2(-d.x, -d.y)  # teksti maalle päin
	add_child(sign)
	for x in [-1.3, 1.3]:
		B.mesh(sign, B.cyl(0.06, 0.06, 2.6, 8), Vector3(x * 1.36, 1.3, 0), Color(0.4, 0.3, 0.2))  # laudan päiden ulkopuolella (leveys 3,4 m)
	# Maalattu puukyltti pylväiden välissä, teksti myös järvelle päin: välianimaatio kuvaa rantaa vedestä.
	Kyltit.levy(sign, "SALMINEN\nmaailman paras uimaranta", Color(0.1, 0.3, 0.6), Color(0.97, 0.97, 0.94), {"laji": Kyltit.PUU,
		"fontti": "cooper", "font": 44, "lev": 3.2, "otsikko": true, "kuluma": 0.6, "paksuus": 0.06}).position = Vector3(0, 2.0, 0)
	# Penkki rannan reunalla.
	var bp := q - d * 4.0 - side * 1.0
	var bench := Node3D.new()
	bench.position = Vector3(bp.x, 0, bp.y)
	bench.rotation.y = atan2(d.x, d.y)
	add_child(bench)
	B.mesh(bench, B.boxm(Vector3(1.8, 0.06, 0.4)), Vector3(0, 0.45, 0), Color(0.55, 0.4, 0.25))
	for x in [-0.75, 0.75]:
		B.mesh(bench, B.boxm(Vector3(0.08, 0.45, 0.35)), Vector3(x, 0.22, 0), Color(0.35, 0.25, 0.15))


## Ranta-Rosvo (fi.wikipedia Rantarosvo, kuva Tiedosto:Rantarosvo_1990.jpg): Neittävän maanomistajien lokakuussa 1990
## kekrinä paljastama protestipatsas Holkerin hallituksen rantojensuojeluohjelmaa vastaan. Romuraudasta hitsattu
## noin 3,5 m:n peikko suoraan maassa (ei jalustaa, juurella kivi): painesäiliö vartalona, putket jaloina ja käsinä,
## puiset kasvot ja harmaa kesäparta (Holkeri), pyöreät suojalasit, korvat höröllä (pyöreät peltilevyt), pultattu
## silinterihattu. Toisessa kädessä kahvikuppi ("Minä juon nyt kahvia"), toisesta roikkuu silakan ruoto ("Eläkeläiset,
## syökää silakkaa"), rinnassa laatta. Peikko tähystää Pikku-Salmiselle (rosvo_face). Kehys: +Z = patsaan katse.
func _build_rosvo() -> void:
	var p := to_local2(ROSVO_MAP)
	var face := rosvo_face()
	var body := StaticBody3D.new()
	body.name = "RantaRosvo"
	body.position = Vector3(p.x, 0, p.y)
	body.rotation.y = atan2(face.x, face.y)
	add_child(body)
	body.add_child(B.box_shape(Vector3(1.2, 3.6, 1.2), Vector3(0, 1.8, 0)))
	var steel := Color(0.19, 0.2, 0.21)
	var steel2 := Color(0.25, 0.26, 0.27)
	var rust := Color(0.48, 0.26, 0.12)
	var wood := Color(0.86, 0.8, 0.66)
	var beard := Color(0.56, 0.54, 0.5)
	var black := Color(0.06, 0.06, 0.07)
	# Juuren kivi (katsojan vasemmalla edessä) ja jalat: katsojan vasen jalka paksumpaa putkea.
	B.mesh(body, B.sphere(0.32, 10), Vector3(-0.6, 0.12, 0.45), Color(0.5, 0.48, 0.46)).scale = Vector3(1.3, 0.75, 1.0)
	B.mesh(body, B.cyl(0.19, 0.19, 1.55, 14), Vector3(-0.3, 0.775, 0), steel)
	B.mesh(body, B.cyl(0.16, 0.16, 1.55, 14), Vector3(0.3, 0.775, 0), steel)
	B.mesh(body, B.cyl(0.2, 0.2, 0.06, 14), Vector3(-0.3, 1.0, 0), rust)  # hitsisauma
	# Vartalo: pystyssä oleva painesäiliö pyöreine päätyineen, ruostekaistaleet, kylkinippa.
	B.mesh(body, B.cyl(0.52, 0.52, 1.2, 20), Vector3(0, 2.05, 0), steel2)
	for y in [1.45, 2.65]:
		B.mesh(body, B.sphere(0.52, 18), Vector3(0, y, 0), steel2).scale = Vector3(1, 0.34, 1)
	B.mesh(body, B.cyl(0.525, 0.525, 0.05, 20), Vector3(0, 1.48, 0), rust)
	B.mesh(body, B.boxm(Vector3(0.08, 0.5, 0.06)), Vector3(0.38, 2.1, 0.36), rust, Vector3(0, 45, 0))
	B.mesh(body, B.cyl(0.05, 0.05, 0.12, 8), Vector3(0, 1.78, 0.55), steel, Vector3(90, 0, 0))
	# Rintalaatta: ruosteinen kehys, valkoinen peltilaatta; teksti kyltinä (B.sign_plate) ja pieni teksti alle.
	B.mesh(body, B.boxm(Vector3(0.74, 0.7, 0.03)), Vector3(0, 2.2, 0.53), rust)
	var plate := B.sign_plate(body, "RANTAROSVO\n1990", Color(0.9, 0.91, 0.9), Color(0.08, 0.08, 0.1), 0.1, 22,
		Color(0.9, 0.91, 0.9), "Helvetica Neue")
	Kyltit.skaalaa(plate, 0.68 / float(plate.get_meta("width")))  # ruosteisen kehyksen (0,74 m) sisään
	plate.position = Vector3(0, 2.34, 0.565)
	var small := Label3D.new()
	small.text = "Patsaan pystyttivät lokakuussa 1990\nyksityismaiden pakkokollektivisointia\nvastustavat vapaat talonpojat."
	small.font_size = 24
	small.pixel_size = 0.0011  # n. 0,55 m leveä kolmirivinen teksti levyn sisään
	small.modulate = Color(0.1, 0.1, 0.12)
	small.outline_size = 0
	small.double_sided = false
	small.position = Vector3(0, 2.0, 0.575)
	body.add_child(small)
	B.mesh(body, B.boxm(Vector3(0.64, 0.2, 0.02)), Vector3(0, 2.0, 0.555), Color(0.9, 0.91, 0.9))
	# Kädet putkista (kyynärpäissä pallonivel). Katsojan vasen (-X): kyynärvarsi ojossa, kädessä silakan ruoto;
	# katsojan oikea (+X): kyynärvarsi vatsan edessä, kädessä kahvikuppi.
	var arm := func(pts: Array, r: float) -> void:
		for k in pts.size() - 1:
			B.tube(body, pts[k], pts[k + 1], r, steel)
			B.mesh(body, B.sphere(r * 1.1, 8), pts[k + 1], steel)
	var sh_l := Vector3(-0.5, 2.5, 0.0)
	var hand_l := Vector3(-1.3, 2.25, 0.4)
	arm.call([sh_l, Vector3(-0.78, 2.02, 0.12), hand_l], 0.1)
	B.tube(body, hand_l, hand_l + Vector3(-0.22, 0.06, 0.08), 0.12, rust)  # ruostunut putkenpää (kämmen)
	var bone_top := hand_l + Vector3(-0.15, -0.05, 0.08)
	B.tube(body, bone_top, bone_top + Vector3(0.02, -0.55, 0.0), 0.012, Color(0.55, 0.3, 0.16))  # ruodon selkä
	for k in 7:
		var y := -0.1 - k * 0.065
		for s in [-1.0, 1.0]:
			B.tube(body, bone_top + Vector3(0.0, y, 0), bone_top + Vector3(s * (0.09 - k * 0.008), y - 0.05, 0.01), 0.006, Color(0.55, 0.3, 0.16))
	B.mesh(body, B.boxm(Vector3(0.05, 0.08, 0.02)), bone_top + Vector3(0.02, -0.6, 0), Color(0.55, 0.3, 0.16))  # pyrstö
	var sh_r := Vector3(0.5, 2.5, 0.0)
	var hand_r := Vector3(0.25, 1.82, 0.62)
	arm.call([sh_r, Vector3(0.66, 1.88, 0.12), hand_r], 0.1)
	for k in 3:  # kierukka kämmenenä
		B.mesh(body, B.cyl(0.11, 0.11, 0.025, 12), hand_r + Vector3(0, 0.05 - k * 0.04, 0), Color(0.35, 0.22, 0.14))
	var cup := hand_r + Vector3(-0.03, -0.12, 0.02)
	B.mesh(body, B.cyl(0.09, 0.075, 0.1, 14), cup, Color(0.92, 0.92, 0.9))
	B.mesh(body, B.cyl(0.092, 0.092, 0.012, 14), cup + Vector3(0, 0.05, 0), Color(0.15, 0.2, 0.4))  # emalikupin sininen reuna
	B.mesh(body, B.cyl(0.035, 0.035, 0.015, 8), cup + Vector3(0.1, 0, 0), Color(0.92, 0.92, 0.9), Vector3(90, 0, 0))  # korva
	# Kaula ja pää: puiset kasvot, nenä, harmaa parta, suojalasit, korvalevyt ja silinterihattu.
	B.mesh(body, B.cyl(0.09, 0.09, 0.42, 10), Vector3(0, 2.88, 0), steel)
	B.mesh(body, B.boxm(Vector3(0.34, 0.46, 0.28)), Vector3(0, 3.28, 0.02), wood)
	B.mesh(body, B.boxm(Vector3(0.07, 0.13, 0.08)), Vector3(0, 3.27, 0.19), wood.darkened(0.08))
	B.mesh(body, B.boxm(Vector3(0.12, 0.02, 0.02)), Vector3(0, 3.15, 0.165), Color(0.25, 0.2, 0.15))  # suu
	var bd := B.mesh(body, B.sphere(0.17, 10), Vector3(0, 3.07, 0.1), beard)
	bd.scale = Vector3(1.05, 0.7, 0.75)
	for s in [-1.0, 1.0]:
		B.mesh(body, B.cyl(0.075, 0.075, 0.03, 14), Vector3(s * 0.085, 3.38, 0.17), Color(0.35, 0.33, 0.3), Vector3(90, 0, 0))
		B.mesh(body, B.cyl(0.055, 0.055, 0.035, 14), Vector3(s * 0.085, 3.38, 0.175), Color(0.12, 0.13, 0.15), Vector3(90, 0, 0))
		var ear := B.mesh(body, B.cyl(0.13, 0.13, 0.03, 16), Vector3(s * 0.24, 3.36, 0.0), steel, Vector3(0, 0, 90))
		B.mesh(ear, B.cyl(0.05, 0.05, 0.035, 10), Vector3.ZERO, black)  # pultinreikä
		B.tube(body, Vector3(s * 0.17, 3.36, 0.0), Vector3(s * 0.23, 3.36, 0.0), 0.03, steel)
	B.mesh(body, B.cyl(0.3, 0.3, 0.04, 20), Vector3(0, 3.53, 0), black)
	B.mesh(body, B.cyl(0.21, 0.21, 0.42, 18), Vector3(0, 3.76, 0), black)
	for k in 8:
		var a := TAU * k / 8.0
		B.mesh(body, B.sphere(0.02, 6), Vector3(cos(a) * 0.26, 3.56, sin(a) * 0.26), Color(0.3, 0.3, 0.3))
	var fp := p + face * 1.8
	rosvo_pos = Vector3(fp.x, h(fp.x, fp.y), fp.y)
	# Viskikätkö patsaan takana (VIINA "viski").
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	_viina_box(rosvo_stash(), atan2(face.x, face.y), rng)


## Ranta-Rosvon katse (paikallinen yksikkövektori): lähimmälle Pikku-Salmisen rannalle (Wikipedia: peikko tähystää
## Pikku-Salmiselle), varalla tielle (ROSVO_FACE_MAP).
static func rosvo_face() -> Vector2:
	var p := to_local2(ROSVO_MAP)
	var sh := shore_near("Pikku-Salminen", p)
	if not sh.is_empty() and (sh[0] as Vector2).distance_to(p) > 1.0:
		return ((sh[0] as Vector2) - p).normalized()
	return (to_local2(ROSVO_FACE_MAP) - to_local2(Vector2.ZERO)).normalized()


## Keskimmäisen laavun asettelu paikallisessa kehyksessä (myös vaala.gd:n mopomaailma käyttää): rantapiste q ja
## suunta järvelle d, sivusuunta, laavun, tynnyrisaunan ja nuotion paikat sekä saunan oven edusta. {} jos ei järveä.
static func keskimmainen_layout() -> Dictionary:
	var sh := shore_near("Keskimmäinen", to_local2(LAAVU_MAP))
	if sh.is_empty():
		return {}
	var q: Vector2 = sh[0]
	var d: Vector2 = sh[1]
	var side := d.orthogonal()
	var lp := to_local2(LAAVU_MAP)
	if lp.distance_to(q) < 14.0:
		lp = q - d * 14.0
	var sp := lp + side * 5.2 + d * 0.6
	return {"q": q, "d": d, "side": side, "wi": sh[2], "laavu": lp, "fire": lp + d * 3.4, "sauna": sp, "door": sp + d * 2.9}


## Keskimmäisen laavu: laavu nuotioineen, tynnyrisauna rannassa, laituri järvelle (uinti ja kalastus) ja soutuvene.
func _build_keskimmainen() -> void:
	var lay := keskimmainen_layout()
	if lay.is_empty():
		return
	var q: Vector2 = lay.q
	var d: Vector2 = lay.d
	var wl := water_level(lay.wi)
	var side: Vector2 = lay.side
	var face := atan2(d.x, d.y)  # +Z kohti järveä
	var wood := Color(0.5, 0.36, 0.22)
	var logc := Color(0.42, 0.3, 0.18)
	# Laavu (kuten Keskimmäisellä): pyöröhirret nurkat salvoksilla, tummista laudoista vino katto, avoin puoli
	# järvelle; nuotio ja hirsipenkit edessä. Tynnyrisauna laavun vieressä perävaunun päällä.
	var lp: Vector2 = lay.laavu
	var laavu := StaticBody3D.new()
	laavu.position = Vector3(lp.x, 0, lp.y)
	laavu.rotation.y = face
	add_child(laavu)
	var board := Color(0.24, 0.22, 0.2)
	var laudat := MokkiUlko.new()
	laudat.laatikko(Vector3(0, 0.3, 0.1), Vector3(4.2, 0.12, 2.8), Color(0.5, 0.42, 0.32), 0.9, 0.14, 0.006, 0)  # lattia
	for k in 6:  # takaseinä
		Hirsi.hirsi(laavu, 4.8, Vector3(0, 0.14 + k * 0.27, -1.35), Vector3(0, 0, 90), 500 + k, 0.14)
	for sx in [-2.2, 2.2]:  # päätyseinät
		for k in 4:
			var ln := 2.9 - k * 0.3
			Hirsi.hirsi(laavu, ln, Vector3(sx, 0.27 + k * 0.27, -1.35 + ln / 2.0), Vector3(90, 0, 0), 520 + k + int(sx * 10.0), 0.13)
	# Katto: laudat matalalta takaseinältä korkeaan, järvelle avoimeen etureunaan.
	laudat.laatikko(Vector3(0, 2.23, -0.15), Vector3(4.98, 0.05, 3.6), board.lightened(0.08), 0.9, 0.165, 0.005, 2, Basis(Vector3.RIGHT, -0.42))
	laudat.valmis(laavu)
	laavu.add_child(B.box_shape(Vector3(4.6, 1.8, 0.3), Vector3(0, 0.9, -1.35)))
	for sx in [-2.2, 2.2]:
		laavu.add_child(B.box_shape(Vector3(0.3, 1.1, 2.9), Vector3(sx, 0.55, 0.1)))
	var fire: Vector2 = lay.fire
	laavu_fire = Vector3(fire.x, h(fire.x, fire.y), fire.y)
	var pit := Node3D.new()
	pit.position = Vector3(fire.x, 0, fire.y)
	add_child(pit)
	B.nuotiokivet(pit, Vector3.ZERO, 0.6)
	B.mesh(pit, B.cyl(0.05, 0.05, 0.7, 14), Vector3(0, 0.1, 0), Color(0.2, 0.15, 0.1), Vector3(0, 30, 90))
	for sgn: float in [-1.0, 1.0]:
		var bpos := fire + side * sgn * 1.8
		Hirsi.hirsi(self, 1.8, Vector3(bpos.x, 0.2, bpos.y), Vector3(90, rad_to_deg(face), 0), 540 + int(sgn), 0.18)
	# Tynnyrisauna laavun vieressä: harmaa laudoitus, yläpuoli bitumipaanua, ovi ja kuistilava päädyssä,
	# punainen perävaunu pyörineen ja tukijalkoineen, rosteripiippu takana. Ovi ja kuisti laavun etupuolelle.
	var sp: Vector2 = lay.sauna
	var sauna := StaticBody3D.new()
	sauna.position = Vector3(sp.x, 0, sp.y)
	sauna.rotation.y = face
	add_child(sauna)
	_barrel_body = sauna
	var r := BARREL_R
	var cy := BARREL_CY
	_build_barrel(sauna, false).name = "TynnyriEhja"
	_build_barrel(sauna, true).name = "TynnyriRikki"
	var stuff: Node3D = TynnyriSauna.tarvikkeet()
	stuff.name = "TynnyriTarvikkeet"
	stuff.position = Vector3(2.6, 0, 0.9)  # saunan +X-kyljessä (laavu ja lautalava ovat -X-puolella), kuistin vieressä
	sauna.add_child(stuff)
	set_barrel_state(sauna, true, false)  # oletus: ehjä (main.gd _tynnyri_nakyma asettaa tarinan mukaan)
	# Perävaunu: punaiset palkit, kaksi pyörää, vetoaisa ja tukijalat; kuistilava oven edessä.
	var red := Color(0.75, 0.12, 0.1)
	for x in [-0.75, 0.75]:
		B.mesh(sauna, B.boxm(Vector3(0.1, 0.12, 4.6)), Vector3(x, 0.42, 0.4), red)
	for x in [-1.05, 1.05]:
		B.mesh(sauna, B.cyl(0.3, 0.3, 0.18, 14), Vector3(x, 0.3, -0.3), Color(0.08, 0.08, 0.08), Vector3(0, 0, 90))
	for x in [-0.7, 0.7]:
		B.mesh(sauna, B.cyl(0.035, 0.035, 0.5, 6), Vector3(x, 0.25, 2.55), Color(0.8, 0.8, 0.82))  # tukijalat
	var kuisti := MokkiUlko.new()
	kuisti.laatikko(Vector3(0, 0.52, 2.2), Vector3(1.9, 0.07, 1.1), Color(0.52, 0.48, 0.42), 0.95, 0.135, 0.007, 0)
	kuisti.valmis(sauna)
	sauna.add_child(B.box_shape(Vector3(2.2, 2.2, 3.3), Vector3(0, cy, 0)))
	sauna.add_child(B.box_shape(Vector3(1.9, 0.5, 1.1), Vector3(0, 0.3, 2.2)))
	# Lautalava laavun ja saunan edessä.
	var deckp := lp + side * 2.6 + d * 2.6
	var platform := Node3D.new()
	platform.position = Vector3(deckp.x, 0, deckp.y)
	platform.rotation.y = face
	add_child(platform)
	for k in 8:
		B.mesh(platform, B.boxm(Vector3(2.4, 0.05, 0.14)), Vector3(0, 0.08, -0.6 + k * 0.17), Color(0.55, 0.5, 0.44).darkened(0.05 * (k % 2)))
	MokkiUlko.puuksi(platform, 0.95, true)
	var door: Vector2 = lay.door
	barrel_door = Vector3(door.x, h(door.x, door.y), door.y)
	# Laituri rannasta järvelle (kansi pinnan yläpuolella, pukit pohjaan), luiska rannasta kannelle.
	var start := q - d * 1.5
	var dock := StaticBody3D.new()
	dock.set_meta("ground", true)
	var deck := wl + 0.45
	dock.position = Vector3(start.x, deck, start.y)
	dock.rotation.y = face
	add_child(dock)
	var dl := 10.0
	var kansi := MokkiUlko.new()
	kansi.laatikko(Vector3(0, 0, dl / 2.0), Vector3(1.6, 0.08, dl), wood, 0.9, 0.145, 0.008, 0)
	kansi.valmis(dock)
	for i in int(dl / 1.2) + 1:
		for sx in [-0.7, 0.7]:
			B.mesh(dock, B.cyl(0.06, 0.06, 2.0, 8), Vector3(sx, -1.0, i * 1.2), Color(0.32, 0.24, 0.15, B.PINTA_PUU))
	dock.add_child(B.box_shape(Vector3(1.6, 0.3, dl), Vector3(0, -0.12, dl / 2.0)))
	var shore_y := h(start.x - d.x * 1.5, start.y - d.y * 1.5) - deck
	var rise := -shore_y + 0.4
	var run := maxf(1.6, absf(rise) * 1.8)
	var ramp := B.box_shape(Vector3(1.5, 0.1, Vector2(run, rise).length()), Vector3.ZERO)
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, -atan2(rise, run)), Vector3(0, 0.03 - rise / 2.0, -run / 2.0))
	dock.add_child(ramp)
	B.mesh(dock, B.boxm(Vector3(1.5, 0.06, run)), Vector3(0, -rise / 2.0 + 0.2 - 0.17, -run / 2.0), wood.darkened(0.1)).rotation.x = -atan2(rise - 0.4, run)
	# Uimaportaat laiturin päässä.
	for k in 4:
		B.mesh(dock, B.boxm(Vector3(0.5, 0.04, 0.2)), Vector3(0.55, -0.3 - k * 0.3, dl + 0.15), Color(0.7, 0.7, 0.72))
	var end := start + d * dl
	north_dock = Vector3(end.x, deck, end.y)
	north_dock_dir = d
	# Soutuvene laiturin kyljessä.
	var bpos := start + d * (dl - 2.0) + side * 1.75
	north_boat = Node3D.new()
	north_boat.set_meta("ground", true)
	north_boat.position = Vector3(bpos.x, wl + 0.12, bpos.y)
	north_boat.rotation.y = face + PI
	add_child(north_boat)
	Soutuvene.rakenna(north_boat, {"airot_sisalla": true})


const BARREL_R := 1.05
const BARREL_CY := 1.55  # tynnyrin keskiviiva (vaunun päällä)
const DOOR_WALL_Z := 1.6  # oven seinä tynnyrin +Z-päädyssä (ei terassia: pukuhuone alkaa heti ovesta)
const RIKKI_KIUAS_Z := 1.0  # rikkinäisen saunan kylmä kiuas heti oven takana (korjauspeli sytyttää sen)


## Tynnyrisaunan näkymä (#164): ehjä tai rikki (lahot laudat, löysät vanteet, kylmä kiuas), ja tarvikekasa rannassa
## kuljetuksen jälkeen. sauna = _barrel_body (myös vaala.gd:n järviseudun kopio).
static func set_barrel_state(sauna: Node3D, ehja: bool, tavarat: bool) -> void:
	if sauna == null:
		return
	for n in [["TynnyriEhja", ehja], ["TynnyriRikki", not ehja], ["TynnyriTarvikkeet", tavarat]]:
		var c := sauna.get_node_or_null(n[0])
		if c != null:
			c.visible = n[1]


## Tynnyrin kuori päätyineen, vanteineen, ovineen ja piippuineen. Rikki: harmaantuneet ja sammaloituneet laudat, kolme
## puuttuu ja kaksi on revennyt sisään, paanuja irti, vanteet löysällä (roikkuvat ja yksi maassa), ovi vinossa raollaan
## (sisällä kylmä, ruosteinen kiuas), piippu ruosteessa ja kallellaan.
func _build_barrel(sauna: Node3D, rikki: bool) -> Node3D:
	var root := Node3D.new()
	sauna.add_child(root)
	var r := BARREL_R
	var cy := BARREL_CY
	# Harmaa laudoitus ja päädyt (alkuperäinen väri) ja musta kattokaista; sisällä pukuhuone oven takana ja löylyhuone
	# takapäädyssä (tavallinen tynnyrisauna, tässä 3,2 m, ei terassia). Rikki: tummempi harmaa.
	var staves := Color(0.6, 0.58, 0.54) if not rikki else Color(0.47, 0.46, 0.43)
	var moss := Color(0.34, 0.4, 0.22)
	var shingle := Color(0.11, 0.11, 0.12)
	# Kulma a = k * 360° / 28 (0 = +X-kylki, 90° = katto): yläpuolen laudat k 3..11 ovat kattokaistan alla.
	# Rikki: kyljen (+X) lahot kohdat TynnyriSauna.PAIKAT (#165: korjauspeli irrottaa "laho"-palat nimellä
	# "Laho_k_i" ja naulaa uudet "puuttuu"-reikien päälle); toisella kyljellä yksi puuttuva ja yksi painunut lauta.
	var missing := [15]
	var sagged := [16]
	for k in 28:  # laudat ympäri, yläpuolella paanut
		if rikki and k in missing:
			continue
		var a := k * TAU / 28.0
		var up := sin(a) > 0.5
		var rr := r + (0.04 if up else 0.0) - (0.06 if rikki and k in sagged else 0.0)
		var col := shingle if up else staves.darkened(0.06 * (k % 3))
		if rikki and up and k % 4 == 1:
			col = staves.darkened(0.15)  # paanu irronnut, lauta näkyvissä
		var palat: Array = TynnyriSauna.lauta_palat(k) if rikki else [[-1.6, 1.6, ""]]
		for i in palat.size():
			var pl: Array = palat[i]
			if pl[2] == "puuttuu":
				continue
			var laho: bool = pl[2] == "laho"
			var len: float = pl[1] - pl[0]
			var zc: float = (pl[0] + pl[1]) / 2.0
			var rp := rr - (0.035 if laho else 0.0)  # laho pala on painunut sisään
			var pc := Color(0.27, 0.27, 0.2).lerp(moss, 0.3) if laho else col
			var st := B.mesh(root, B.boxm(Vector3(0.24, 0.05, len - (0.01 if laho else 0.0))), Vector3(cos(a) * rp, cy + sin(a) * rp, zc), pc)
			st.rotation.z = a + PI / 2.0
			if laho:
				st.name = "Laho_%d_%d" % [k, i]
				st.rotation.x = 0.04 * (1 if k % 2 == 0 else -1)
				var mo := B.mesh(st, B.boxm(Vector3(0.2, 0.012, len * 0.7)), Vector3(0, 0.03, 0.03), moss.darkened(0.1))
				mo.name = "Sammal"
			elif rikki and k in sagged:
				st.rotation.x = 0.06 * (1 if k % 2 == 0 else -1)
		if rikki and not up and k % 2 == 0 and not k in TynnyriSauna.KYLKI:  # sammalta ja lahoa lautojen alareunassa
			var m := B.mesh(root, B.boxm(Vector3(0.18, 0.012, 1.1 + 0.3 * (k % 3))), Vector3(cos(a) * (rr + 0.028), cy + sin(a) * (rr + 0.028),
				-0.6 + 0.4 * (k % 3)), moss.darkened(0.08 * (k % 3)))
			m.rotation.z = a + PI / 2.0
	if rikki:  # aukkojen takana pimeä sisus (ilman päätyjä: oviaukosta näkyy kiuas), ja irronnut lahonnut lauta maassa
		var inner := CylinderMesh.new()
		inner.top_radius = r - 0.12
		inner.bottom_radius = r - 0.12
		inner.height = 3.1
		inner.radial_segments = 16
		inner.rings = 0
		inner.cap_top = false
		inner.cap_bottom = false
		var im := B.mesh(root, inner, Vector3(0, cy, 0), Color(0.07, 0.06, 0.05), Vector3(90, 0, 0))
		var imat := StandardMaterial3D.new()
		imat.albedo_color = Color(0.07, 0.06, 0.05)
		imat.cull_mode = BaseMaterial3D.CULL_DISABLED  # sisäpinta näkyy oviaukosta
		im.material_override = imat
		for j in 2:
			var piece := B.mesh(root, B.boxm(Vector3(0.24, 0.05, 1.5 - 0.3 * j)), Vector3(r + 0.45 + 0.25 * j, 0.03 + 0.05 * j, 0.6 - 1.4 * j),
				staves.darkened(0.25))
			piece.rotation = Vector3(0, 0.35 - 0.8 * j, 0.06 * j)
	var steel := Color(0.1, 0.1, 0.11)
	# Päädyt pystylaudoista (leveys 0,124 = oven leveys / 5, saumat oven reunoilla) ja oviaukko +Z-päädyssä oven kohdalla
	# (ovi: sarana x -0,26, leveys 0,62, y cy - 0,95 .. cy + 0,65); kehä teräsrenkaana laitojen ympäri.
	var end_col := staves.darkened(0.1)
	var pw := 0.124
	for z in [-1.6, DOOR_WALL_Z]:
		# Laudan päät kaaren jänteinä säteellä r - 0,02 (B.plank_quad): reunalaudat ulottuvat kehään asti ilman porrasta.
		var re := r - 0.02
		for n in range(-12, 12):
			var x0 := maxf(-0.26 + n * pw + 0.003, -re)
			var x1 := minf(-0.26 + (n + 1) * pw - 0.003, re)
			if x1 - x0 < 0.01:
				continue
			var h0 := sqrt(maxf(re * re - x0 * x0, 0.0))
			var h1 := sqrt(maxf(re * re - x1 * x1, 0.0))
			var spans := [[cy - h0, cy - h1, cy + h0, cy + h1]]
			if z > 0.0 and n >= 0 and n <= 4:
				spans = [[cy - h0, cy - h1, cy - 0.95, cy - 0.95], [cy + 0.65, cy + 0.65, cy + h0, cy + h1]]
			for sp: Array in spans:
				if maxf(sp[2] - sp[0], sp[3] - sp[1]) < 0.02:
					continue
				B.plank_quad(root, x0, x1, sp[0], sp[1], sp[2], sp[3], z, 0.06, end_col.darkened(0.05 * (absi(n) % 3)))
		# Pyöreä tuuletusventtiili päädyn yläosassa (takana löylyhuoneen, edessä pukuhuoneen).
		var ve := B.mesh(root, B.cyl(0.075, 0.075, 0.03, 14), Vector3(0.05 if z > 0.0 else 0.0, cy + 0.8, z + signf(z) * 0.035),
			Color(0.16, 0.15, 0.14), Vector3(90, 0, 0))
		B.mesh(ve, B.cyl(0.055, 0.055, 0.032, 14), Vector3.ZERO, Color(0.05, 0.05, 0.05))
	for z in [-1.6, 1.6]:
		var rim := MeshInstance3D.new()
		var rt := TorusMesh.new()
		rt.inner_radius = r - 0.01
		rt.outer_radius = r + 0.07
		rt.rings = 32
		rt.ring_segments = 6
		rim.mesh = rt
		rim.material_override = B.mat(steel)
		rim.position = Vector3(0, cy, z * 1.01)
		rim.rotation.x = PI / 2.0
		root.add_child(rim)
	# Teräsvanteet kuoren ympäri: ehjässä tiukalla, rikkinäisessä yksi roikkuu löysänä ja toinen on pudonnut maahan.
	for i in 2:
		var hoop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r + 0.05
		tm.outer_radius = r + 0.085
		tm.rings = 32
		tm.ring_segments = 6
		hoop.mesh = tm
		hoop.material_override = B.mat(steel if not rikki else Color(0.36, 0.2, 0.1))
		hoop.name = ("Vanne_%d" % i) if not rikki else ("VanneLoysa" if i == 0 else "VannePudonnut")
		root.add_child(hoop)
		var z := -0.9 if i == 0 else 0.9
		if not rikki:
			hoop.position = Vector3(0, cy, z)
			hoop.rotation.x = PI / 2.0
		elif i == 0:
			tm.inner_radius = r + 0.16  # löysä: roikkuu kuoren alla
			tm.outer_radius = r + 0.195
			hoop.position = Vector3(0, cy - 0.14, z)
			hoop.rotation = Vector3(PI / 2.0 + 0.12, 0, 0.05)
		else:
			hoop.position = Vector3(0.3, 0.03, -3.3)  # pudonnut perävaunun taakse nurmikolle (tarvikekasa on +X-kyljessä)
			hoop.rotation = Vector3(0.0, 0.3, 0.04)
	# Ovi: ehjässä kiinni, rikkinäisessä vinossa raollaan, ja raosta näkyy kylmä kiuas. Kapea lasi-ikkuna ja kahva.
	var door := Node3D.new()
	door.name = "Ovi"  # sarana x -0,26 (korjauspeli avaa)
	door.position = Vector3(-0.26, cy - 0.15, DOOR_WALL_Z + 0.05)
	root.add_child(door)
	var door_col := Color(0.74, 0.56, 0.36) if not rikki else Color(0.5, 0.42, 0.32)
	B.mesh(door, B.boxm(Vector3(0.62, 1.6, 0.05)), Vector3(0.31, 0, 0), door_col)
	var glass := B.mesh(door, B.boxm(Vector3(0.2, 0.78, 0.054)), Vector3(0.24, 0.22, 0), Color.WHITE)
	glass.material_override = B.unshaded(Color(0.5, 0.62, 0.66) if not rikki else Color(0.2, 0.22, 0.22))
	for gx: float in [0.13, 0.35]:
		B.mesh(door, B.boxm(Vector3(0.03, 0.84, 0.06)), Vector3(gx, 0.22, 0), door_col.darkened(0.15))
	for gy: float in [-0.19, 0.63]:
		B.mesh(door, B.boxm(Vector3(0.25, 0.03, 0.06)), Vector3(0.24, gy, 0), door_col.darkened(0.15))
	B.mesh(door, B.boxm(Vector3(0.04, 0.14, 0.04)), Vector3(0.54, 0, 0.045), Color(0.62, 0.45, 0.25))  # puukahva
	if rikki:
		door.rotation = Vector3(0, -0.55, 0.04)
		var stove := Node3D.new()  # kylmä kiuas oven takana: ruosteinen pesä, harmaat kivet, ei hehkua
		stove.name = "Kiuas"
		stove.position = Vector3(0.1, cy - 0.75, RIKKI_KIUAS_Z)
		root.add_child(stove)
		B.mesh(stove, B.boxm(Vector3(0.42, 0.55, 0.42)), Vector3(0, 0.28, 0), Color(0.33, 0.2, 0.12))
		for j in 7:
			B.mesh(stove, B.sphere(0.07, 8), Vector3(-0.12 + (j % 3) * 0.12, 0.6, -0.1 + (j / 3) * 0.1), Color(0.45, 0.44, 0.42))
		B.mesh(stove, B.boxm(Vector3(0.18, 0.12, 0.02)), Vector3(0, 0.2, 0.22), Color(0.05, 0.05, 0.05))  # tyhjä tulipesän luukku
	B.mesh(root, B.boxm(Vector3(0.08, 1.7, 0.08)), Vector3(-0.32, cy - 0.15, DOOR_WALL_Z + 0.08), end_col.darkened(0.2))  # karmi
	B.mesh(root, B.boxm(Vector3(0.08, 1.7, 0.08)), Vector3(0.4, cy - 0.15, DOOR_WALL_Z + 0.08), end_col.darkened(0.2))
	B.mesh(root, B.boxm(Vector3(0.8, 0.08, 0.08)), Vector3(0.04, cy + 0.69, DOOR_WALL_Z + 0.08), end_col.darkened(0.2))
	B.mesh(root, B.boxm(Vector3(0.36, 0.06, 0.06)), Vector3(-0.62, cy + 0.65, DOOR_WALL_Z + 0.08), Color(0.55, 0.45, 0.32))  # naulakko
	# Takapäädyssä löylyhuoneen pieni ikkuna (sisältä cutscene.gd _barrel_room).
	var win := B.mesh(root, B.boxm(Vector3(0.42, 0.3, 0.02)), Vector3(0, 1.85, -1.64), Color.WHITE)
	win.material_override = B.unshaded(Color(0.34, 0.42, 0.46) if not rikki else Color(0.12, 0.12, 0.12))
	for wy: float in [1.69, 2.01]:
		B.mesh(root, B.boxm(Vector3(0.5, 0.04, 0.04)), Vector3(0, wy, -1.645), end_col.darkened(0.25))
	for wx: float in [-0.23, 0.23]:
		B.mesh(root, B.boxm(Vector3(0.04, 0.36, 0.04)), Vector3(wx, 1.85, -1.645), end_col.darkened(0.25))
	# Ruostumaton piippu hattuineen löylyhuoneen kiukaan kohdalla (sisällä kiuas x 0,45 z -1,2).
	var pipe_col := Color(0.78, 0.78, 0.8) if not rikki else Color(0.48, 0.3, 0.18)
	var pipe := B.mesh(root, B.cyl(0.08, 0.08, 1.4, 10), Vector3(0.45, cy + r + 0.5, -1.2), pipe_col)  # piippu
	pipe.name = "Piippu"
	B.mesh(pipe, B.cyl(0.11, 0.11, 0.05, 12), Vector3(0, -0.62, 0), pipe_col.darkened(0.15))  # läpivientikaulus
	B.mesh(pipe, B.cyl(0.02, 0.17, 0.09, 12), Vector3(0, 0.83, 0), pipe_col.darkened(0.08))  # sadehattu
	for hx: float in [-0.06, 0.06]:
		B.mesh(pipe, B.boxm(Vector3(0.012, 0.09, 0.012)), Vector3(hx, 0.74, 0), pipe_col.darkened(0.2))
	if rikki:
		pipe.rotation.z = -0.18
		pipe.position.x += 0.1
	else:
		MokkiUlko.puuksi(root, 0.95, true)  # ehjän kuoren laudat ja karmit yhdeksi verkoksi (rikkinäisen paloja irrotetaan pelissä)
	return root


## Mökkitikkataulun etupinnan keskipiste mökin koordinaateissa.
static func mtikka_board_center() -> Vector3:
	return MTIKKA_TREE + Vector3(0, h(MTIKKA_TREE.x, MTIKKA_TREE.z) + DART_BOARD_UP, -0.32)


## Tikkataulun etupinnan keskipiste mökin koordinaateissa (tikanheiton minipeli).
static func dart_board_center() -> Vector3:
	return DART_TREE + Vector3(0, h(DART_TREE.x, DART_TREE.z) + DART_BOARD_UP, -0.36)


## Savusaunan rungon kehys maailmassa (keskipiste lattiatasossa, +Z järvelle): välianimaatio rakentuu tähän.
func sauna_frame() -> Transform3D:
	return _sauna_body.global_transform


## Tynnyrisaunan kehys maailmassa (perävaunun keskipiste maan tasossa, +Z ovelle ja järvelle).
func barrel_frame() -> Transform3D:
	return _barrel_body.global_transform


## Salmisen uimarannan kehys maailmassa: vesirajassa, +Z järvelle. Uintivälianimaatio rakentuu tähän.
func beach_frame() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, atan2(_beach_dir.x, _beach_dir.y)), beach_pos)


## Salmisen vedenpinta maailmassa (y).
func beach_water_y() -> float:
	return (global_transform * Vector3(beach_pos.x, _beach_wl, beach_pos.z)).y


## Löylyihin: kiuas lämmitetty täyteen, pesä palanut loppuun ja savut tuulettuneet.
func sauna_ready() -> bool:
	return sauna_heated and not sauna_fire_on and sauna_smoke <= 0.05 and sauna_heat >= 0.6


func tub_ready() -> bool:
	return tub_fire_on and tub_fire_time <= TUB_BURN - TUB_HEAT


func set_sauna_fire(on: bool) -> void:
	sauna_fire_on = on
	if on:
		sauna_fire_time = SAUNA_BURN
		sauna_fuel = maxf(sauna_fuel, SAUNA_FUEL_LOAD)
	else:
		sauna_fuel = 0.0
		if _sauna_fire != null:
			_sauna_fire.visible = false


## Uusi päivä: savusauna kylmänä.
func reset_sauna() -> void:
	set_sauna_fire(false)
	sauna_heat = 0.0
	sauna_smoke = 0.0
	sauna_heated = false


## Syli halkoja pesään (sytyttää, jos tuli on sammunut). Palauttaa false, jos pesä on jo täynnä.
func sauna_add_wood() -> bool:
	if sauna_fire_on and sauna_fuel > SAUNA_FUEL_MAX - SAUNA_FUEL_LOAD * 0.5:
		return false
	if not sauna_fire_on:
		sauna_fire_on = true
		sauna_fire_time = SAUNA_BURN
	sauna_fuel = minf(sauna_fuel + SAUNA_FUEL_LOAD, SAUNA_FUEL_MAX)
	return true


func set_tub_fire(on: bool) -> void:
	tub_fire_on = on
	if on:
		tub_fire_time = TUB_BURN
	elif _tub_fire != null:
		_tub_fire.visible = false


## Savustimen tulipesä ja savu lämpötilan (°C) mukaan: kylmänä ei mitään, kuumana paksu savu.
func set_smoker(temp: float) -> void:
	if not built:
		return
	_smoker_fire.visible = temp > 45.0
	savustin.lampo(temp)
	_smoker_smoke.emitting = temp > 40.0
	# Kuumempi tulipesä = paksumpi savu (CPUParticles3D:llä ei ole amount_ratiota, joten koko kasvaa).
	var thick := clampf((temp - 40.0) / 120.0, 0.2, 1.0)
	_smoker_smoke.scale_amount_min = 0.5 + thick * 0.6
	_smoker_smoke.scale_amount_max = 1.0 + thick * 1.8


## Mökin PA:n tunnusmusiikki kuuluu pihalle seinien läpi vaimeana (sisällä soi mokki_interior.gd:n kaiuttimista).
func set_pa_level(v: float) -> void:
	if _pa_out == null:
		if v <= 0.01:
			return
		_pa_out = AudioStreamPlayer3D.new()
		_pa_out.bus = "Music"
		_pa_out.stream = Sfx.music_stream()
		_pa_out.position = Vector3(COTTAGE_LOCAL.x, h(COTTAGE_LOCAL.x, COTTAGE_LOCAL.y) + 1.8, COTTAGE_LOCAL.y)
		_pa_out.unit_size = 9.0
		_pa_out.max_distance = 90.0
		_pa_out.attenuation_filter_cutoff_hz = 900.0  # seinät vaimentavat diskantin
		_pa_out.attenuation_filter_db = -30.0
		add_child(_pa_out)
	if v <= 0.01:
		_pa_out.stop()
		return
	_pa_out.volume_db = -8.0 + linear_to_db(v)
	if not _pa_out.playing and _pa_out.stream != null:
		_pa_out.play()


func say(text: String, seconds := 3.2) -> void:
	if not built or santtu_poissa():
		return
	_bubble.text = text
	_bubble_t = seconds


func _process(delta: float) -> void:
	if not built or _rakentuu:
		return
	_t += delta
	_sauna_tick(delta)
	_palju_tick(delta)
	_pumppu_tick(delta)
	_santtu_tick(delta)
	_nuotio_tick(delta)
	_narina_tick(delta)
	if tub_fire_on:
		tub_fire_time -= delta
		if tub_fire_time <= 0.0:
			set_tub_fire(false)
		else:
			_tub_fire.visible = true
	if _nuotio_fire.visible:
		(_nuotio_fire.get_node("Hehku") as OmniLight3D).light_energy = nuotio_teho * (1.0 + 0.2 * sin(_t * 13.0) * sin(_t * 7.1))
	for f in [_sauna_fire, _tub_fire, _smoker_fire]:
		if f.visible:
			for k in 4:
				var fl: Node3D = f.get_node("Flame%d" % k)
				fl.scale = Vector3(1.0, 0.8 + 0.35 * absf(sin(_t * (5.0 + k) + k)), 1.0)
			(f.get_node("Glow") as OmniLight3D).light_energy = f.get_meta("teho", 2.0) * (1.0 + 0.3 * sin(_t * 13.0) * sin(_t * 7.1))
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.text = ""


# --- Kartta, maasto ja vesistöt ----------------------------------------------------

static var _map := {}


## Karttakehys (osoitepisteestä, x itään, z etelään) -> mökin paikallinen kehys.
static func to_local2(p: Vector2) -> Vector2:
	var b := deg_to_rad(YARD_ROT_DEG)
	var d := p - YARD_C
	return Vector2(d.x * cos(b) + d.y * sin(b), -d.x * sin(b) + d.y * cos(b))


## Mökin paikallinen kehys -> karttakehys.
static func to_map2(p: Vector2) -> Vector2:
	var b := deg_to_rad(YARD_ROT_DEG)
	return Vector2(p.x * cos(b) - p.y * sin(b), p.x * sin(b) + p.y * cos(b)) + YARD_C


## Karttadata paikallisessa kehyksessä: water/fields (monikulmiot), roads ({type, name, pts}), buildings
## ({id, type, poly}), streams, dem ja alueen kulmat (area). Ladataan kerran.
static func map_data() -> Dictionary:
	if not _map.is_empty():
		return _map
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	var out := {"water": [], "water_names": [], "water_levels": [], "water_bbox": [], "fields": [], "field_bbox": [], "field_ids": [],
		"bogs": [], "bog_bbox": [], "sands": [], "forests": [], "roads": [], "buildings": [], "streams": [], "dem": d.dem,
		"dem_far": d.get("dem_far", {})}
	var keep := Rect2(AREA_MIN, AREA_MAX - AREA_MIN).grow(VIEW_PAD + 400.0)
	for f in d.features:
		var pts := PackedVector2Array()
		var fb := Rect2(Vector2(f.pts[0][0], f.pts[0][1]), Vector2.ZERO)
		for p in f.pts:
			fb = fb.expand(Vector2(p[0], p[1]))
			pts.append(to_local2(Vector2(p[0], p[1])))
		if not keep.intersects(fb, true):
			continue  # alueen ulkopuolinen kohde (karttakehyksessä)
		if f.kind != "road" and f.kind != "stream" and pts.size() > 3 and pts[0].distance_to(pts[-1]) < 0.01:
			pts.remove_at(pts.size() - 1)  # OSM:n suljettu viiva toistaa alkupisteen
		var lb := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			lb = lb.expand(p)
		match f.kind:
			"water":
				out.water.append(pts)
				out.water_names.append(f.name)
				out.water_levels.append(float(f.get("level", d.dem.water)))
				out.water_bbox.append(lb)
			"field":
				out.fields.append(pts)
				out.field_bbox.append(lb)
				out.field_ids.append(str(f.id))  # OSM-tunniste: Kaisuan tilan pellot (kaisua.gd)
			"bog":
				out.bogs.append(pts)
				out.bog_bbox.append(lb)
			"forest":
				out.forests.append(pts)  # OSM:n metsät (vajaa kartoitus mökin ympärillä: maasto on metsää oletuksena)
			"sand":
				out.sands.append(pts)
			"road":
				var bb := Rect2(pts[0], Vector2.ZERO)
				for p in pts:
					bb = bb.expand(p)
				out.roads.append({"type": f.type, "name": f.name, "pts": pts, "bbox": bb.grow(6.0)})
			"building":
				out.buildings.append({"id": f.id, "type": f.type, "poly": pts})
			"stream":
				out.streams.append(pts)
	var area := PackedVector2Array()
	for c in [AREA_MIN, Vector2(AREA_MAX.x, AREA_MIN.y), AREA_MAX, Vector2(AREA_MIN.x, AREA_MAX.y)]:
		area.append(to_local2(c))
	out.area = area
	for er in EXTRA_ROADS:  # OSM:stä puuttuvat tienpätkät (karttakehyksessä)
		var ep := PackedVector2Array()
		for q: Vector2 in er.pts:
			ep.append(to_local2(q))
		var eb := Rect2(ep[0], Vector2.ZERO)
		for q in ep:
			eb = eb.expand(q)
		out.roads.append({"type": er.type, "name": er.name, "pts": ep, "bbox": eb.grow(6.0)})
	_add_site_tracks(out)
	_drop_buildings_on_roads(out)
	_map = out
	return _map


## Soratiet Salmisen uimarannalle, Ranta-Rosvolle sekä Keskimmäisen laavulle ja tynnyrisaunalle: lähimmästä
## tienkohdasta, josta suora linja ei kulje veden läpi, 5 m päähän kohteesta (OSM:ssä laavulle oli yli 100 m metsää).
static func _add_site_tracks(out: Dictionary) -> void:
	var wet := func(p: Vector2) -> bool:
		for w in out.water:
			if Geometry2D.is_point_in_polygon(p, w):
				return true
		return false
	for site in [BEACH_MAP, ROSVO_MAP, LAAVU_MAP]:
		var goal := to_local2(site)
		var best := Vector2.INF
		var bd := INF
		for r in out.roads:
			if r.type in ["path", "footway"]:
				continue
			var pts: PackedVector2Array = r.pts
			for k in pts.size() - 1:
				var segs := maxi(1, int(pts[k].distance_to(pts[k + 1]) / 4.0))
				for sgi in segs + 1:
					var q := pts[k].lerp(pts[k + 1], float(sgi) / segs)
					var d := q.distance_to(goal)
					if d >= bd or d > 400.0:
						continue
					var dry := true
					for t in range(1, int(d / 2.0)):
						if wet.call(q.lerp(goal, t * 2.0 / d)):
							dry = false
							break
					if dry:
						bd = d
						best = q
		if best == Vector2.INF or bd < 8.0:
			continue
		# Laavun rakenne (katos, tulisija) ulottuu ~10 m: raide päättyy sen eteen (13 m), ei jalanjäljen sisään.
		var end := goal + (best - goal).normalized() * (13.0 if site == LAAVU_MAP else 5.0)
		var line := PackedVector2Array([best, best.lerp(end, 0.5), end])
		var bb := Rect2(best, Vector2.ZERO).expand(end)
		out.roads.append({"type": "track", "name": "", "pts": line, "bbox": bb.grow(6.0)})


## OSM:n vaja tai talo, jonka päältä ajettava tie kulkee, poistuu (tie voittaa: muuten rakennuksen törmäyslaatikko
## tukkii tien). Polut ja jalkakäytävät eivät poista mitään.
static func _drop_buildings_on_roads(out: Dictionary) -> void:
	for bi in range(out.buildings.size() - 1, -1, -1):
		var poly: PackedVector2Array = out.buildings[bi].poly
		var bb := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			bb = bb.expand(q)
		var hit := false
		for r in out.roads:
			if hit or r.type in ["path", "footway", "steps"] or not (r.bbox as Rect2).intersects(bb):
				continue
			var pts: PackedVector2Array = r.pts
			for k in pts.size() - 1:
				var n := int(pts[k].distance_to(pts[k + 1]) / 2.0) + 1
				for st in n + 1:
					if Geometry2D.is_point_in_polygon(pts[k].lerp(pts[k + 1], float(st) / n), poly):
						hit = true
						break
				if hit:
					break
		if hit:
			out.buildings.remove_at(bi)


## Onko paikallinen piste järvessä (tai lammessa).
static func in_water(x: float, z: float) -> bool:
	return water_at(x, z) >= 0


## Vesistön indeksi (map_data().water) pisteessä, -1 = kuivaa maata.
static func water_at(x: float, z: float) -> int:
	var data := map_data()
	var p := Vector2(x, z)
	for i in data.water.size():
		if data.water_bbox[i].has_point(p) and Geometry2D.is_point_in_polygon(p, data.water[i]):
			return i
	return -1


## Vedenpinnan y pisteessä (golf_rata.gd), -INF = kuivaa maata.
static func vesi_y(x: float, z: float) -> float:
	var i := water_at(x, z)
	return water_level(i) if i >= 0 else -INF


## Onko piste pellolla.
static func in_field(p: Vector2) -> bool:
	var data := map_data()
	for i in data.fields.size():
		if data.field_bbox[i].has_point(p) and Geometry2D.is_point_in_polygon(p, data.fields[i]):
			return true
	return false


## Suo (OSM ja kävelyalueella MML:n maastotietokanta, tools/kartta/mokki_suot.py); järvi suon sisällä ei ole suota.
static func in_bog(p: Vector2) -> bool:
	var data := map_data()
	for i in data.bogs.size():
		if data.bog_bbox[i].has_point(p) and Geometry2D.is_point_in_polygon(p, data.bogs[i]):
			return not in_water(p.x, p.y)
	return false


## Näkyvä alue paikallisessa kehyksessä: kävelyalue + VIEW_PAD (karttakehyksen suorakaide kierrettynä) rajaavana
## suorakaiteena.
static func view_rect() -> Rect2:
	var r := Rect2(AREA_MIN, AREA_MAX - AREA_MIN).grow(VIEW_PAD)
	var out := Rect2(to_local2(r.position), Vector2.ZERO)
	for c in [Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		out = out.expand(to_local2(c))
	return out


static var _mask_data := PackedByteArray()
static var _mask_nx := 0
static var _mask_nz := 0
static var _mask_o := Vector2.ZERO


## Hakuruudukko (MASK_STEP m): bitti 1 = tie lähellä (puut eivät kasva), bitti 2 = rakennuksen piha.
static func _mask(p: Vector2) -> int:
	if _mask_data.is_empty():
		_build_mask()
	var i := int((p.x - _mask_o.x) / MASK_STEP)
	var j := int((p.y - _mask_o.y) / MASK_STEP)
	if i < 0 or j < 0 or i >= _mask_nx or j >= _mask_nz:
		return 0
	return _mask_data[j * _mask_nx + i]


static func _build_mask() -> void:
	var vr := view_rect()
	_mask_o = vr.position
	_mask_nx = int(vr.size.x / MASK_STEP) + 1
	_mask_nz = int(vr.size.y / MASK_STEP) + 1
	_mask_data.resize(_mask_nx * _mask_nz)
	var mark := func(p: Vector2, r: float, bit: int) -> void:
		var cr := int(ceil(r / MASK_STEP))
		var ci := int((p.x - _mask_o.x) / MASK_STEP)
		var cj := int((p.y - _mask_o.y) / MASK_STEP)
		for dj in range(-cr, cr + 1):
			for di in range(-cr, cr + 1):
				var i := ci + di
				var j := cj + dj
				if i < 0 or j < 0 or i >= _mask_nx or j >= _mask_nz or Vector2(di, dj).length() * MASK_STEP > r + MASK_STEP * 0.5:
					continue
				_mask_data[j * _mask_nx + i] |= bit
	var data := map_data()
	for r in data.roads:
		var pts: PackedVector2Array = r.pts
		for k in pts.size() - 1:
			var segs := maxi(1, int(pts[k].distance_to(pts[k + 1]) / 2.0))
			for s in segs + 1:
				mark.call(pts[k].lerp(pts[k + 1], float(s) / segs), 4.0, 1)
	for bd in data.buildings:
		var poly: PackedVector2Array = bd.poly
		if poly.size() > 0:
			var c := Vector2.ZERO
			for q in poly:
				c += q
			mark.call(c / poly.size(), 14.0, 2)


static var _viina_pos: Array[Vector2] = []
const VIINA_WALL_GAP := 6.0  # kätkö vähintään näin kauas rakennuksen seinästä (ei rakennuksen sisään)


## Onko piste rakennuksen sisällä tai alle margin m päässä sen seinästä (oikea pohjapiirros, ei vain keskipiste:
## pitkä rakennus ulottuu _maskin 14 m säteen yli).
static func _near_building(p: Vector2, margin: float) -> bool:
	for bd in map_data().buildings:
		var poly: PackedVector2Array = bd.poly
		if poly.size() < 3:
			continue
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		for k in poly.size():
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])) < margin:
				return true
	return false


## Viinakätköjen paikat (paikallinen x/z, VIINA-järjestyksessä): metsää, ei vettä, peltoa, suota, teitä eikä pihoja.
static func viina_positions() -> Array[Vector2]:
	if not _viina_pos.is_empty():
		return _viina_pos
	var data := map_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4062
	var avoid := [Vector2(HUNT_LOCAL.x, HUNT_LOCAL.z), HUNT_GLADE, Vector2(DOCK_LOCAL.x, DOCK_LOCAL.z),
		Vector2(RIDE_LOCAL.x, RIDE_LOCAL.z)]
	var tries := 0
	var fixed := VIINA.filter(func(c: Dictionary) -> bool: return c.has("at"))
	while _viina_pos.size() < VIINA.size() - fixed.size() and tries < 5000:
		tries += 1
		var a := rng.randf() * TAU
		var p := COTTAGE_LOCAL + Vector2(cos(a), sin(a)) * rng.randf_range(VIINA_R.x, VIINA_R.y)
		if _mask(p) != 0 or in_water(p.x, p.y) or in_field(p) or not in_area(p.x, p.y, 30.0):
			continue
		if pow((p.x - YARD_CENTER.x) / YARD_R.x, 2.0) + pow((p.y - YARD_CENTER.y) / YARD_R.y, 2.0) < 2.0:
			continue
		var ok := not _near_building(p, VIINA_WALL_GAP)
		for b in data.bogs:
			if Geometry2D.is_point_in_polygon(p, b):
				ok = false
		for q in avoid + _viina_pos:
			if p.distance_to(q) < VIINA_GAP:
				ok = false
		if ok:
			_viina_pos.append(p)
	for c in fixed:
		if c.at == "rosvo":
			_viina_pos.append(rosvo_stash())
		else:
			_viina_pos.append(_viina_kauko(rng, to_local2(ROSVO_MAP if c.at == "rosvo_metsa" else LAAVU_MAP)))
	return _viina_pos


## Metsäkätkön paikka kohteen c ympärillä: kuivaa metsää tasaisella maalla, ei tiellä, suolla, pellolla eikä rakennuksen vieressä.
static func _viina_kauko(rng: RandomNumberGenerator, c: Vector2) -> Vector2:
	for yritys in 4000:
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(VIINA_KAUKO_R.x, VIINA_KAUKO_R.y)
		if in_field(p) or in_bog(p) or _near_building(p, VIINA_WALL_GAP):
			continue
		var ok := _viina_pos.all(func(q: Vector2) -> bool: return p.distance_to(q) >= VIINA_KAUKO_GAP)
		for k in 8:  # vesi ja tie vähintään 5 m päässä, jyrkkä rinne pois
			var q := p + Vector2.from_angle(k * TAU / 8.0) * 5.0
			ok = ok and not in_water(q.x, q.y) and _mask(q) == 0 and absf(_dem(q.x, q.y) - _dem(p.x, p.y)) < 1.2
		if ok:
			return p
	push_warning("viinakätkölle ei löytynyt paikkaa")
	return c + Vector2(VIINA_KAUKO_R.x, 0.0)


## Kohteen metsäkätköjen laatikot (vaala.gd _build_north: Neittävän kartta). at = "rosvo_metsa" tai "laavu_metsa".
func build_viina_rosvo() -> void:
	_build_viina_kauko("rosvo_metsa")


func build_viina_laavu() -> void:
	_build_viina_kauko("laavu_metsa")


func _build_viina_kauko(at: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var pos := viina_positions()
	for i in pos.size():
		if VIINA[i].get("at", "") == at:
			_viina_box(pos[i], rng.randf() * TAU, rng)


## Ranta-Rosvon viskikätkö: patsaan takana (katseesta poispäin), vähän sivussa.
static func rosvo_stash() -> Vector2:
	var p := to_local2(ROSVO_MAP)
	var face := rosvo_face()
	return p - face * 1.7 + face.orthogonal() * 0.6


## Marja- ja sienipaikat mökin metsässä: [paikallinen x/z, laji]. Metsää kuten viinakätköillä, ei kätköjen eikä
## Korpi-Kallen pannun päällä. Santtu merkitsee ne karttaan (main.gd). Hillat kasvavat vain soilla, eikä Santtu kerro
## niiden paikkoja. Järjestys on tallennuksessa ("peli/poimitut" on indeksejä): uudet paikat vain listan loppuun.
const FORAGE_N := 12
const FORAGE_AUKIO := 5.0  # aukion säde (m): poimija 1,6 m paikasta ja kamera hänen takanaan
const FORAGE_WEIGHTS := {"puolukka": 0.35, "mustikka": 0.3, "kantarelli": 0.2, "herkkutatti": 0.15}
const FORAGE_COLORS := {"puolukka": Color(0.8, 0.08, 0.1), "mustikka": Color(0.15, 0.2, 0.55),
	"kantarelli": Color(0.95, 0.65, 0.1), "herkkutatti": Color(0.5, 0.3, 0.15), "hilla": Color(1.0, 0.55, 0.08)}
const TATTI_N := 3  # arvonnan päälle: siemenellä 5150 yksikään 12 paikasta ei ole herkkutatti
const HILLA_N := 4
static var _forage_pos: Array = []


static func forage_positions() -> Array:
	if not _forage_pos.is_empty():
		return _forage_pos
	var paikat: Array = []  # valmis lista kerralla: metsää raivataan myös taustasäikeessä
	var data := map_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var avoid: Array = [Vector2(HUNT_LOCAL.x, HUNT_LOCAL.z), Vector2(DOCK_LOCAL.x, DOCK_LOCAL.z), still_position()]
	avoid.append_array(viina_positions())
	var taken: Array = []
	for tries in 6000:
		if paikat.size() >= FORAGE_N:
			break
		var a := rng.randf() * TAU
		var p := COTTAGE_LOCAL + Vector2(cos(a), sin(a)) * rng.randf_range(35.0, 230.0)
		if _mask(p) != 0 or in_water(p.x, p.y) or in_field(p) or not in_area(p.x, p.y, 25.0):
			continue
		if pow((p.x - YARD_CENTER.x) / YARD_R.x, 2.0) + pow((p.y - YARD_CENTER.y) / YARD_R.y, 2.0) < 2.0 or _near_building(p, 8.0):
			continue
		var ok := true
		for bg in data.bogs:
			if Geometry2D.is_point_in_polygon(p, bg):
				ok = false
		for q in avoid + taken:
			if p.distance_to(q) < 28.0:
				ok = false
		if not ok:
			continue
		var r := rng.randf()
		var acc := 0.0
		var kind := "puolukka"
		for k in FORAGE_WEIGHTS:
			acc += FORAGE_WEIGHTS[k]
			if r <= acc:
				kind = k
				break
		taken.append(p)
		paikat.append([p, kind])
	_lisaa_paikkoja(paikat, "herkkutatti", TATTI_N, 5151, avoid + taken)
	_lisaa_paikkoja(paikat, "hilla", HILLA_N, 5152, avoid + taken)
	for f: Array in paikat:
		f[0] = _pois_tilan_pihasta(f[0])
	_forage_pos = paikat
	return paikat


## Kaisuan tila on rakennettu arvonnan jälkeen: sen pihaan osunut paikka (konevajan lattia) siirtyy lähimpään metsään 18 m pihan
## ulkopuolelle (välissä on niittyä). Muut paikat ja järjestys eivät muutu (tallennus viittaa niihin numerolla).
static func _pois_tilan_pihasta(p: Vector2) -> Vector2:
	var pihassa := func(q: Vector2, vara: float) -> bool:
		return KAISUA_YARD.any(func(y: Array) -> bool: return q.distance_to(y[0]) < float(y[1]) + vara)
	if not pihassa.call(p, 0.0):
		return p
	for k in range(2, 30):
		for a in 24:
			var q := p + Vector2.from_angle(TAU * a / 24.0) * k * 3.0
			if not pihassa.call(q, 18.0) and _mask(q) == 0 and not in_water(q.x, q.y) and not in_field(q) and not in_bog(q) \
					and in_area(q.x, q.y, 25.0) and not _near_building(q, 8.0):
				return q
	return p


## Lajin omat paikat: herkkutatit kankaalla lähempänä mökkiä, hillat suolla vähintään 4 m rannasta.
static func _lisaa_paikkoja(paikat: Array, kind: String, n: int, siemen: int, avoid: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var suolla := kind == "hilla"
	var varatut := avoid.duplicate()
	var loytyi := 0
	for tries in 12000:
		if loytyi >= n:
			return
		var a := rng.randf() * TAU
		var p := COTTAGE_LOCAL + Vector2(cos(a), sin(a)) * rng.randf_range(35.0, 330.0 if suolla else 170.0)
		if _mask(p) != 0 or in_field(p) or in_bog(p) != suolla or not in_area(p.x, p.y, 12.0) or _near_building(p, 8.0):
			continue
		if range(8).any(func(k: int) -> bool: return in_water(p.x + cos(k * PI / 4.0) * 4.0, p.y + sin(k * PI / 4.0) * 4.0)):
			continue
		if varatut.any(func(q: Vector2) -> bool: return p.distance_to(q) < (45.0 if suolla else 28.0)):
			continue
		varatut.append(p)
		paikat.append([p, kind])
		loytyi += 1


## Mättäs varpuineen ja marjoineen tai ryhmä sieniä paikallisessa pisteessä (Santun marja- ja sienipaikat).
func forage_visual(kind: String, local: Vector2) -> Node3D:
	var root := Node3D.new()
	# Valmiiksi maassa (meta "ground"): main.gd luo paikat mökin taustarakennuksen aikana, ja _rakennus_loppuun lisäsi
	# maan korkeuden toiseen kertaan, jolloin rinteen marjapaikat jäivät jopa 5 m maan alle (tools/testit/maan_alla.gd).
	root.position = Vector3(local.x, ground_h(local.x, local.y), local.y)
	root.set_meta("ground", true)
	add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(local.x * 31.0 + local.y * 17.0)
	# Varvikot, sienet sammaleen seassa (piilossa, kunnes löytyvät) ja hillamättäät suolla: metsan_antimet.gd.
	MetsanAntimet.paikka(root, kind, rng, func(x: float, z: float) -> float:
		return ground_h(local.x + x, local.y + z) - root.position.y,  # rinteessä jokainen mätäs omalle maalleen
		func(x: float, z: float) -> bool: return in_bog(local + Vector2(x, z)) and not in_water(local.x + x, local.y + z))
	return root


## Korpi-Kallen pannun paikka (paikallinen x/z): metsää kuten viinakätköillä, kauempana mökistä ja kätköistä.
static func still_position() -> Vector2:
	var data := map_data()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7121
	var avoid: Array = [Vector2(HUNT_LOCAL.x, HUNT_LOCAL.z), HUNT_GLADE, Vector2(DOCK_LOCAL.x, DOCK_LOCAL.z),
		Vector2(RIDE_LOCAL.x, RIDE_LOCAL.z)]
	avoid.append_array(viina_positions())
	for tries in 5000:
		var a := rng.randf() * TAU
		var p := COTTAGE_LOCAL + Vector2(cos(a), sin(a)) * rng.randf_range(120.0, 200.0)
		if _mask(p) != 0 or in_water(p.x, p.y) or in_field(p) or not in_area(p.x, p.y, 30.0):
			continue
		if _near_building(p, 12.0):
			continue
		var ok := true
		for bg in data.bogs:
			if Geometry2D.is_point_in_polygon(p, bg):
				ok = false
		for q in avoid:
			if p.distance_to(q) < 35.0:
				ok = false
		if ok:
			return p
	return COTTAGE_LOCAL + Vector2(150, 0)


## Onko paikallinen piste kävelyalueella (reunan sisäpuolella margin m).
static func in_area(x: float, z: float, margin := 0.0) -> bool:
	return zone_sd(to_map2(Vector2(x, z))) < -margin


## Korkeusmallin arvo (m merenpinnasta) paikallisessa pisteessä: pihan ympärillä MML:n 2 m malli 2 m ruudukkona,
## kauempana sama malli 8 m ruudukkona ("dem_far"), välissä pehmeä liuku.
static func _dem(x: float, z: float) -> float:
	var data := map_data()
	var m := to_map2(Vector2(x, z))
	var inner: Dictionary = data.dem
	var lim := -float(inner.x0) - 2.0
	var edge := maxf(absf(m.x), absf(m.y))
	if edge < lim - 16.0 or data.dem_far.is_empty():
		return _grid(inner, m)
	var far := _grid(data.dem_far, m)
	if edge >= lim:
		return far
	return lerpf(_grid(inner, m), far, (edge - (lim - 16.0)) / 16.0)


static func _grid(dem: Dictionary, m: Vector2) -> float:
	var n: int = dem.get("nx", dem.n)
	var nz: int = dem.get("nz", dem.n)
	var fx := clampf((m.x - dem.x0) / dem.step, 0.0, n - 1.001)
	var fz := clampf((m.y - dem.z0) / dem.step, 0.0, nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var vals: Array = dem["values"]
	var a: float = lerpf(vals[j * n + i], vals[j * n + i + 1], fx - i)
	var b: float = lerpf(vals[(j + 1) * n + i], vals[(j + 1) * n + i + 1], fx - i)
	return lerpf(a, b, fz - j)


## Mökin paikallinen maanpinnan korkeus (mökki = 0). Vesistöissä pohja on pinnan alla, rannalla maa pysyy
## hieman pinnan yläpuolella.
static func h(x: float, z: float) -> float:
	var wi := water_at(x, z)
	if wi >= 0:
		return water_level(wi) - 1.0
	return maxf(_dem(x, z) - _base(), water_y() + 0.12)


## Vesistön pinnan korkeus mökin tasoon nähden (jokaisella järvellä oma pinta, Likanen alimpana).
static func water_level(i: int) -> float:
	return float(map_data().water_levels[i]) - _base()


static var _base_cache := NAN


## Mökin paikallisen tason (y = 0) korkeus merenpinnasta (N2000): mökki-solmu sijoitetaan Vaalan kehykseen tälle korkeudelle.
static func base_y() -> float:
	return _base()


static func _base() -> float:
	if is_nan(_base_cache):
		_base_cache = _grid(map_data().dem, to_map2(COTTAGE_LOCAL))
	return _base_cache


## Järvien pinnan korkeus mökin tasoon nähden (Likanen 125,3 m N2000).
static func water_y() -> float:
	return float(map_data().dem.water) - _base()


## Paikallinen piste maanpinnalle (y = h + local.y) maailmakoordinaatteina.
func gpos(local: Vector3) -> Vector3:
	return to_global(Vector3(local.x, h(local.x, local.z) + local.y, local.z))


## RC-helikopterin lavan paikka mökin kehyksessä: levyn alapinta vaakasuorassa korkeimman maan yllä (kopterialusta.gd).
func drone_pinta() -> Vector3:
	if not is_nan(_drone_y):
		return Vector3(DRONE_LOCAL.x, _drone_y, DRONE_LOCAL.z)
	var y: float = DroneGame.Alusta.korkeus(DRONE_LOCAL, pinta_h)
	if built:
		_drone_y = y
	return Vector3(DRONE_LOCAL.x, y, DRONE_LOCAL.z)


## Kuistin kansi pesuhuoneen oven edessä (maailmassa).
func porch2_pos(out := 0.9) -> Vector3:
	var p := DOOR2_LOCAL + PORCH_DIR * out
	return to_global(Vector3(p.x, h(COTTAGE_LOCAL.x, COTTAGE_LOCAL.y) + 0.62 + 0.3, p.z))


## Kuistin kansi oven edessä (maailmassa): uloskäynnin ja aamun heräämisen paikka.
func porch_pos(out := 0.9) -> Vector3:
	var p := DOOR_LOCAL + PORCH_DIR * out
	return to_global(Vector3(p.x, h(COTTAGE_LOCAL.x, COTTAGE_LOCAL.y) + 0.62 + 0.3, p.z))


func _ground_mat(a: Color, b: Color, scale := 0.04, fine := 0.8) -> Material:
	return B.shader_mat("res://shaders/ground.gdshader", {
		"color_a": a, "color_b": b, "scale": scale, "fine_scale": fine, "bump": 0.7, "roughness_v": 0.95, "stripes": 0.0,
	})


## Onko piste jonkin rakennuksen pihalla (naapurit ja oma piha).
func _is_yard(p: Vector2) -> bool:
	if pow((p.x - YARD_CENTER.x) / YARD_R.x, 2.0) + pow((p.y - YARD_CENTER.y) / YARD_R.y, 2.0) < 1.0:
		return true
	return _mask(p) & 2 != 0


## Maasto korkeusmallin mukaan: pihan ympärillä 2 m verkko, kauempana 8 m verkko horisonttiin asti. Metsä,
## pihat, pellot, suo, hiekka ja järvien pohjat omilla materiaaleillaan, törmäys samoista ruudukoista
## (HeightMapShape3D kuten vaala.gd:ssä ja kajaani.gd:ssä). Karkean verkon sisäosa painetaan tarkan verkon alle.
func _build_ground() -> void:
	var mats := {
		"forest": _ground_mat(Color(0.28, 0.32, 0.17), Color(0.5, 0.48, 0.32), 0.03, 0.6),
		"yard": _ground_mat(Color(0.36, 0.3, 0.2), Color(0.55, 0.47, 0.32), 0.04, 0.9),
		"field": _ground_mat(Color(0.45, 0.5, 0.25), Color(0.6, 0.62, 0.32), 0.02, 0.4),
		"shore": _ground_mat(Color(0.3, 0.3, 0.22), Color(0.42, 0.4, 0.3), 0.05, 0.8),
		"bog": _ground_mat(Color(0.4, 0.38, 0.22), Color(0.55, 0.45, 0.3), 0.03, 0.5),
		"sand": _ground_mat(Color(0.72, 0.64, 0.46), Color(0.82, 0.75, 0.56), 0.06, 1.2),
	}
	# Maastoverkot ja törmäyksen korkeudet levyvälimuistista: ruutu kerrallaan GDScriptillä laskettuna ne veivät
	# mökin rakennuksesta 1,8 s. Avain karttadatasta (korkeudet, vedet, pellot, suot) ja verkon mitoista.
	var vr := view_rect()
	var key := "v%d/%s/%s/%s/%s/%d" % [GROUND_CACHE_VERSION, INNER_HALF, GRID_STEP, FAR_GRID, vr, hash(map_data())]
	var cached := MeshBundle.load_dict("mokki_maasto", key)
	if cached.is_empty():
		var sts := {}
		for k in mats:
			sts[k] = SurfaceTool.new()
			sts[k].begin(Mesh.PRIMITIVE_TRIANGLES)
		var grids := [_ground_grid(sts, Rect2(-Vector2.ONE * INNER_HALF, Vector2.ONE * INNER_HALF * 2.0), GRID_STEP, false)]
		# Kaukoverkko näkyvän alueen yli, ruudut tarkan verkon reunan kanssa samassa linjassa.
		var lo := Vector2(-INNER_HALF - ceilf((vr.position.x + INNER_HALF) / -FAR_GRID) * FAR_GRID,
			-INNER_HALF - ceilf((vr.position.y + INNER_HALF) / -FAR_GRID) * FAR_GRID)
		grids.append(_ground_grid(sts, Rect2(lo, (vr.end - lo).snappedf(FAR_GRID)), FAR_GRID, true))
		var meshes := {}
		for k in sts:
			var st: SurfaceTool = sts[k]
			st.generate_normals()
			meshes[k] = st.commit()
		cached = {"meshes": meshes, "grids": grids}
		MeshBundle.save_dict("mokki_maasto", key, cached)
	for k in cached.meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = cached.meshes[k]
		mi.material_override = mats[k]
		mi.set_meta("ground", true)
		add_child(mi)
	for g in cached.grids:
		_ground_body(g)
	# Horisontti: laaja metsänvärinen taso maaston alla, ettei reunan takana näy tyhjää.
	var far_vals: Array = map_data().dem_far.get("values", [0.0])
	var lowest := INF
	for v in far_vals:
		lowest = minf(lowest, v)
	# Taso (ei laatikko) näkyy vain yläpuolelta eikä heitä varjoa: huoneita ja lavasteita on 120 m sen alla (docs/kehitys.md
	# "Karttojen paikat").
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	var plane := B.mesh(self, pm, Vector3(0, lowest - _base() - 2.5, 0), Color(0.2, 0.25, 0.14))
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.set_meta("ground", true)
	# Kävelyalueen reunat: näkymättömät seinät.
	var area: PackedVector2Array = map_data().area
	for k in 4:
		var a := area[k]
		var b := area[(k + 1) % 4]
		var wall := StaticBody3D.new()
		var mid := (a + b) / 2.0
		wall.position = Vector3(mid.x, 0, mid.y)
		wall.rotation.y = -atan2(b.y - a.y, b.x - a.x)
		wall.add_child(B.box_shape(Vector3(a.distance_to(b), 80.0, 1.0), Vector3(0, 5.0, 0)))
		wall.set_meta("ground", true)
		add_child(wall)


## Yksi maastoverkko (suorakaide rect, ruutu step) materiaaleittain; palauttaa törmäyksen korkeusruudukon
## {hs, n, nz, lo, step} (_ground_body). hole = tarkan verkon alue ohitetaan (sen korkeudet painetaan syvälle, jotta
## karkea törmäys ei nouse tarkan maaston päälle).
const GROUND_CACHE_VERSION := 2  # nosta, kun maaston laskenta (_ground_grid, h, materiaalien valinta) muuttuu


func _ground_grid(sts: Dictionary, rect: Rect2, step: float, hole: bool) -> Dictionary:
	var data := map_data()
	var lo := rect.position
	var n := int(roundf(rect.size.x / step)) + 1
	var nz := int(roundf(rect.size.y / step)) + 1
	var hs := PackedFloat32Array()
	hs.resize(n * nz)
	var inside := func(q: Vector2) -> bool:
		return hole and absf(q.x) < INNER_HALF - 0.01 and absf(q.y) < INNER_HALF - 0.01
	for j in nz:
		for i in n:
			var p := lo + Vector2(i, j) * step
			hs[j * n + i] = -60.0 if inside.call(p) else h(p.x, p.y)
	for j in nz - 1:
		for i in n - 1:
			var c := lo + (Vector2(i, j) + Vector2(0.5, 0.5)) * step
			if inside.call(c):
				continue
			var kind := "forest"
			if in_water(c.x, c.y):
				kind = "shore"
			elif in_field(c):
				kind = "field"
			elif _is_yard(c):
				kind = "yard"
			else:
				for b in data.bogs:
					if Geometry2D.is_point_in_polygon(c, b):
						kind = "bog"
				for sd in data.sands:
					if Geometry2D.is_point_in_polygon(c, sd):
						kind = "sand"
			var st: SurfaceTool = sts[kind]
			var v := func(di: int, dj: int) -> Vector3:
				var q := lo + Vector2(i + di, j + dj) * step
				return Vector3(q.x, hs[(j + dj) * n + i + di], q.y)
			for corner in [v.call(0, 0), v.call(1, 0), v.call(1, 1), v.call(0, 0), v.call(1, 1), v.call(0, 1)]:
				st.add_vertex(corner)
	return {"hs": hs, "n": n, "nz": nz, "lo": lo, "step": step}


func _ground_body(g: Dictionary) -> void:
	var hs: PackedFloat32Array = g.hs
	var n: int = g.n
	var nz: int = g.nz
	var lo: Vector2 = g.lo
	var step: float = g.step
	var ground_body := Terrain.tormays(hs, n, nz, step, lo.x, lo.y)
	ground_body.set_meta("ground", true)
	add_child(ground_body)


## Maaston myötäinen nauha (tie, puro) murtoviivaa pitkin (mesh; _build_waters_and_roads tekee solmut).
func _strip_mesh(pts: PackedVector2Array, half_w: float, lift: float, on_world := false, rosoinen := false) -> ArrayMesh:
	if on_world and shared != null:
		return _strip_mesh_conform(pts, half_w, lift, rosoinen)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Maailmassa (Vaalan maasto) nauhaan tulee poikkisuuntaisia rivejä: maasto on 4 m ruuduissa, joten pelkkä reunapisteiden
	# korkeus jättäisi keskelle maastoa nauhan läpi, kun poikkileikkaus on kupera (rinteen taite).
	var lat: Array = [-1.0, -0.5, 0.0, 0.5, 1.0] if on_world else [-1.0, 1.0]
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		var segs := maxi(1, int(a.distance_to(b) / (1.5 if on_world else 3.0)))
		var nrm := (b - a).normalized().orthogonal() * half_w
		for s in segs:
			var p0 := a.lerp(b, float(s) / segs)
			var p1 := a.lerp(b, float(s + 1) / segs)
			for li in lat.size() - 1:
				var l0: float = lat[li]
				var l1: float = lat[li + 1]
				for v in [p0 + nrm * l1, p1 + nrm * l1, p1 + nrm * l0, p0 + nrm * l1, p1 + nrm * l0, p0 + nrm * l0]:
					st.add_vertex(Vector3(v.x, (ground_h(v.x, v.y) if on_world else h(v.x, v.y)) + lift, v.y))
	st.generate_normals()
	return st.commit()


## Nauha jaetun maailman maastoon sovitettuna kuten Vaalan _ribbon: kolmiot leikataan karttakehyksessä maastoruudukon
## viivoilla (Terrain.conform_tri), joten nauha on joka kohdassa tasan lift metriä maaston yllä. Pelkät pistekorkeudet
## (1,5 m välein) jättivät nauhan rinteen taitteissa jopa 6 cm maan alle.
## rosoinen: pisteväriin etäisyys nauhan reunasta (m), josta sora.gdshader tekee epätasaisen reunan; nauha jaetaan keskeltä.
func _strip_mesh_conform(pts: PackedVector2Array, half_w: float, lift: float, rosoinen := false) -> ArrayMesh:
	var org := Vector2(shared._x0, shared._z0)
	var cell: float = shared._cell
	var base := _base()
	var out := PackedVector3Array()
	var reuna := PackedFloat32Array()
	var kartta := PackedVector2Array()
	for p in pts:
		kartta.append(to_map2(p))
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		if a.distance_to(b) < 0.01:
			continue
		var nrm := (b - a).normalized().orthogonal() * half_w
		for kaista: Array in ([[1.0, 0.0], [0.0, -1.0]] if rosoinen else [[1.0, -1.0]]):
			var q := [to_map2(a + nrm * kaista[0]), to_map2(b + nrm * kaista[0]), to_map2(b + nrm * kaista[1]), to_map2(a + nrm * kaista[1])]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				Terrain.conform_tri(Vector3(q[tri[0]].x, 0, q[tri[0]].y), Vector3(q[tri[1]].x, 0, q[tri[1]].y),
					Vector3(q[tri[2]].x, 0, q[tri[2]].y), out, org, cell)
		if k > 0:
			# Mutkan ulkokulma: kiekko pisteen ympärille (kuten _ribbon), ettei kulmaan jää rakoa.
			var c := kartta[k]
			for i in 8:
				var a0 := TAU * i / 8.0
				var a1 := TAU * (i + 1) / 8.0
				Terrain.conform_tri(Vector3(c.x, 0, c.y), Vector3(c.x + cos(a1) * half_w, 0, c.y + sin(a1) * half_w),
					Vector3(c.x + cos(a0) * half_w, 0, c.y + sin(a0) * half_w), out, org, cell)
		if rosoinen:  # etäisyys lähimpään pätkään: tämä ja sen naapurit riittävät
			for i in range(reuna.size(), out.size()):
				var p := Vector2(out[i].x, out[i].z)
				var d := INF
				for s in range(maxi(k - 1, 0), mini(k + 2, pts.size() - 1)):
					d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, kartta[s], kartta[s + 1])))
				d = half_w - d
				if k == 0:  # tien päät häipyvät samoin kuin reunat
					d = minf(d, (p - kartta[0]).dot((kartta[1] - kartta[0]).normalized()))
				if k == pts.size() - 2:
					d = minf(d, (kartta[k + 1] - p).dot((kartta[k + 1] - kartta[k]).normalized()))
				reuna.append(maxf(d, 0.0))
	return _conform_mesh(out, base, lift, reuna)


## Kartan kehyksen kolmiot (Terrain.conform_tri) mökin kehykseen, lift metriä jaetun maailman maaston yllä. reuna: tien reunaetäisyys (harja).
func _conform_mesh(out: PackedVector3Array, base: float, lift: float, reuna := PackedFloat32Array()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for t in range(0, out.size() - 2, 3):
		# Kiertosuunta kuten _ribbon (ylhäältä myötäpäivään, ristitulon y < 0); kiekon kolmiot käännetään tarvittaessa.
		var p0 := out[t]
		var p1 := out[t + 1]
		var p2 := out[t + 2]
		if (p1 - p0).cross(p2 - p0).y > 0.0:
			var tmp := p1
			p1 = p2
			p2 = tmp
			if not reuna.is_empty():
				var r1 := reuna[t + 1]
				reuna[t + 1] = reuna[t + 2]
				reuna[t + 2] = r1
		var i := t
		for v in [p0, p1, p2]:
			var l := to_local2(Vector2(v.x, v.z))
			var harja := 0.0
			if not reuna.is_empty():
				st.set_color(Color(reuna[i], 0, 0))
				harja = reuna[i] * TIE_HARJA
			i += 1
			st.add_vertex(Vector3(l.x, shared.h(v.x, v.z) - base + lift + harja, l.y))
	return st.commit()


## Järvet ja lammet (OSM-monikulmiot) pinnan korkeudelle, puro ja tiet maaston myötäisinä, ruovikko rannoille.
func _build_waters_and_roads() -> void:
	var data := map_data()
	var water_mat := B.shader_mat("res://shaders/water.gdshader")
	for wi in data.water.size():
		var poly: PackedVector2Array = data.water[wi]
		var wy := water_level(wi)
		var idx := Geometry2D.triangulate_polygon(poly)
		if idx.is_empty():
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		for i in idx:
			st.add_vertex(Vector3(poly[i].x, wy, poly[i].y))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = water_mat
		mi.set_meta("ground", true)
		add_child(mi)
		# Ruovikko rantaviivalle (harvemmin kauempana mökistä).
		for k in poly.size() - 1:
			var a := poly[k]
			var b := poly[k + 1]
			if a.length() > 160.0:
				continue
			var cnt := int(a.distance_to(b) / 3.0)
			for c in cnt:
				var p := a.lerp(b, randf()) + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
				if absf(p.x - DOCK_LOCAL.x) < 2.5 and absf(p.y - DOCK_LOCAL.z) < 16.0:
					continue
				var reed := B.mesh(self, B.cyl(0.0, 0.02, 0.9 + randf() * 0.5, 5), Vector3(p.x, wy, p.y),
					Color(0.42, 0.5, 0.22).lightened(randf() * 0.15))
				reed.rotation.x = (randf() - 0.5) * 0.15
				reed.set_meta("ground", true)
	# Purot ja tiet maaston myötäisinä nauhoina, levyvälimuistista (maaston korkeus joka pisteessä vei 0,6 s).
	var mats := {"water": water_mat,
		"gravel": B.maa_mat("res://shaders/sora.gdshader", {"color_a": Color(0.53, 0.47, 0.37), "color_b": Color(0.64, 0.57, 0.45)}),
		"asphalt": _ground_mat(Color(0.2, 0.2, 0.21), Color(0.3, 0.3, 0.31), 0.1, 1.5)}
	var key := "v%d/%d" % [GROUND_CACHE_VERSION, hash(data)]
	var strips: Array = MeshBundle.load_dict("mokki_tiet", key).get("strips", [])
	if strips.is_empty():
		for st in data.streams:
			strips.append([_strip_mesh(st, 0.8, 0.02), "water"])
		for r in data.roads:
			match r.type:
				"tertiary", "secondary":
					strips.append([_strip_mesh(r.pts, 3.2, 0.06), "asphalt"])  # Neittäväntie ja Nuojuankoskentie päällystettyjä
				"path", "footway":
					strips.append([_strip_mesh(r.pts, 0.6, 0.04), "gravel"])
				_:
					strips.append([_strip_mesh(r.pts, 2.6 if r.type == "unclassified" else (1.4 if r.type == "service" else 1.8), 0.05),
						"gravel"])
		MeshBundle.save_dict("mokki_tiet", key, {"strips": strips})
	for e in strips:
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = mats[e[1]]
		mi.set_meta("ground", true)
		add_child(mi)
	Sfx.loop_on(self, "tausta_ranta_vene", -6.0).position = Vector3(DOCK_LOCAL.x, water_y(), DOCK_LOCAL.z - 4.0)


## Naapurit OSM-rakennuksina: seinät, harjakatto ja törmäys (oma mökki ja vaja mallinnetaan erikseen).
func _build_neighbors(only_zone := false) -> void:
	# Harjan korkeudet laserkeilauksesta (tools/kartta/mokki_puut.py -> assets/mokki/rakennukset.json).
	var heights := {}
	if FileAccess.file_exists(HEIGHTS_PATH):
		heights = JSON.parse_string(FileAccess.get_file_as_string(HEIGHTS_PATH)).get("height", {})
	var walls := [Color(0.6, 0.15, 0.11), Color(0.9, 0.8, 0.45), Color(0.86, 0.8, 0.66), Color(0.92, 0.91, 0.87),
		Color(0.45, 0.3, 0.2), Color(0.58, 0.7, 0.78)]
	var vaala_c: Array = _vaala_building_centers() if only_zone else []
	for bd in map_data().buildings:
		if bd.id in OWN_BUILDINGS or bd.id in MYOHEMMAT:
			continue
		var poly: PackedVector2Array = bd.poly
		if poly.size() < 4:
			continue
		if only_zone and not _neighbor_wanted(bd, vaala_c):
			continue
		# Suorakaide kahdesta ensimmäisestä sivusta; epäsäännöllisille rajaava laatikko samassa suunnassa.
		var e1 := poly[1] - poly[0]
		var ang := atan2(e1.y, e1.x)
		var ax := e1.normalized()
		var az := ax.orthogonal()
		var mn := Vector2(INF, INF)
		var mx := -mn
		for p in poly:
			var q := Vector2((p - poly[0]).dot(ax), (p - poly[0]).dot(az))
			mn = mn.min(q)
			mx = mx.max(q)
		var size := mx - mn
		var cen := poly[0] + ax * ((mn.x + mx.x) / 2.0) + az * ((mn.y + mx.y) / 2.0)
		var small: bool = bd.type in ["shed", "cabin", "yes"] and size.x * size.y < 60.0
		var wall_h := 2.3 if small else 3.0
		var rise := 1.0 if small else 1.6
		var ridge: float = heights.get(str(bd.id), 0.0)
		if ridge > 0.0:
			# Laserin harjakorkeus: katon nousu lyhyemmän sivun mukaan, seinät loput.
			rise = clampf(minf(size.x, size.y) * 0.3, 0.8, 3.0)
			wall_h = clampf(ridge - rise, 2.1, 6.0)
			rise = maxf(ridge - wall_h, 0.6)
		var body := StaticBody3D.new()
		body.position = Vector3(cen.x, h(cen.x, cen.y), cen.y)
		body.rotation.y = -ang
		body.set_meta("ground", true)
		add_child(body)
		var col: Color = walls[hash(bd.id) % walls.size()]
		_naapuritalo(body, size, wall_h, rise, col, small, bd.id == LAAVUN_MAJA, hash(bd.id))
		body.add_child(B.box_shape(Vector3(size.x, wall_h, size.y), Vector3(0, wall_h / 2.0, 0)))


## Naapurimökki yhtenä verkkona (talo.gdshader) samoista osista kuin Vaalan talot: lautaseinät, kivijalka, katto räystäineen ja
## kouruineen, nurkkalaudat, ikkunat ja ovi. Kehys: x = size.x (harja), seinän yläreuna wall_h - 0,2. maja = tervattu lautamaja leirin
## vieressä: ei kouruja eikä valkoisia listoja.
func _naapuritalo(body: Node3D, size: Vector2, wall_h: float, rise: float, col: Color, small: bool, maja: bool, arpa: int) -> void:
	var bt := B.Batch.new()
	var seina := Color(0.27, 0.19, 0.13, B.PINTA_PYSTY) if maja else Color(col, B.PINTA_PYSTY if small else B.PINTA_VAAKA)
	var lista := Color(0.5, 0.42, 0.32) if maja else Color(0.9, 0.89, 0.85)
	var y1 := wall_h - 0.2
	var y0 := 0.22
	bt.add(B.boxm(Vector3(size.x, y1 - y0, size.y)), Transform3D(Basis(), Vector3(0, (y1 + y0) / 2.0, 0)), seina)
	bt.add(B.boxm(Vector3(size.x - 0.06, 1.8, size.y - 0.06)), Transform3D(Basis(), Vector3(0, y0 - 0.9, 0)), Color(0.5, 0.49, 0.46, B.PINTA_BETONI))
	# Päätykolmio ja kaksi lapetta: räystäs jatkuu ov:n verran seinien yli samassa kulmassa (raystaat.gd harja).
	var ov := 0.4
	var paaty := PrismMesh.new()
	paaty.size = Vector3(size.y, rise, size.x)
	bt.add(paaty, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, y1 + rise / 2.0, 0)), seina)
	var katto := Color(0.2, 0.2, 0.22, B.PINTA_HUOPA) if small else [Color(0.24, 0.25, 0.27, B.PINTA_PELTIKATTO), Color(0.36, 0.17, 0.13, B.PINTA_TIILIKATTO),
		Color(0.22, 0.22, 0.24, B.PINTA_TIILIKATTO)][arpa % 3] as Color
	var hy := size.y / 2.0 + ov
	var lasku := rise / (size.y / 2.0) * ov
	var kulma := atan2(rise + lasku, hy)
	for sg: float in [-1.0, 1.0]:
		var bs := Basis(Vector3.RIGHT, sg * kulma)
		bt.add(B.boxm(Vector3(size.x + 2.0 * ov, 0.07, Vector2(hy, rise + lasku).length())),
			Transform3D(bs, Vector3(0, y1 + (rise - lasku) / 2.0, sg * hy / 2.0) + bs.y * 0.035), katto)
	var maa := func(x: float, z: float) -> float:
		var p := body.transform * Vector3(x, 0, z)
		return h(p.x, p.z) - body.position.y
	Raystaat.harja(bt, {"center": Vector2.ZERO, "ax": Vector2.RIGHT, "size": size}, y1, rise, ov, false, lista, not maja, maa, PackedVector2Array())
	if not maja:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				bt.add(B.boxm(Vector3(0.13, y1 - y0, 0.13)), Transform3D(Basis(), Vector3(sx * (size.x / 2.0 - 0.04), (y0 + y1) / 2.0, sz * (size.y / 2.0 - 0.04))), lista)
	# Ikkunat joka sivulle leveyden mukaan, ovi pitkän sivun keskivaiheille (majassa +X-sivulla kuten ennen).
	var iw := Vector2(0.8, 0.7) if small else Vector2(1.15, 1.2)
	iw.y = minf(iw.y, y1 - y0 - 0.95)  # matalassa rakennuksessa ikkuna mahtuu räystään alle
	var iy := minf(1.5 if small else 1.65, y1 - 0.18 - iw.y / 2.0)
	var kerrokset := 2 if y1 > 4.7 else 1
	var ovella := 2 if maja else 0
	for k in 4:
		var n: Vector3 = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT][k]
		var pit := size.x if k < 2 else size.y
		var et := (size.y if k < 2 else size.x) / 2.0
		var r := Vector3.UP.cross(n)
		var maara := clampi(int(pit / (2.4 if small else 2.9)), 1, 5)
		var kanta := Basis(r, Vector3.UP, n)
		for i in maara:
			var t := pit * ((i + 0.5) / maara - 0.5)
			var c := n * et + r * t
			if k == ovella and i == maara / 2:
				bt.add(B.boxm(Vector3(1.06, 2.16, 0.05)), Transform3D(kanta, c + n * 0.02 + Vector3.UP * (y0 + 1.06)), lista)
				bt.add(B.boxm(Vector3(0.88, 2.0, 0.06)), Transform3D(kanta, c + n * 0.025 + Vector3.UP * (y0 + 1.0)), Color(col.darkened(0.45), B.PINTA_PYSTY))
				bt.add(B.boxm(Vector3(1.3, 0.2, 0.7)), Transform3D(kanta, c + n * 0.35 + Vector3.UP * (y0 - 0.12)), Color(0.55, 0.54, 0.51, B.PINTA_BETONI))
				continue
			bt.add_verkko(Ikkunat.verkko(iw.x, iw.y, lista, 2, 1, 0.0, 0.0, snappedf(fposmod(arpa * 0.137 + k * 0.31 + i * 0.217, 1.0), 0.125)),
				Transform3D(kanta, c + Vector3.UP * iy))
		for i in maara if kerrokset > 1 else 0:
			bt.add_verkko(Ikkunat.verkko(iw.x, iw.y, lista, 2, 1, 0.0, 0.0, snappedf(fposmod(arpa * 0.171 + k * 0.41 + i * 0.317, 1.0), 0.125)),
				Transform3D(kanta, n * et + r * (pit * ((i + 0.5) / maara - 0.5)) + Vector3.UP * (iy + 2.7)))
	var mi := MeshInstance3D.new()
	mi.name = "Talo"
	mi.mesh = bt.commit()
	mi.material_override = B.talo_mat()
	body.add_child(mi)


## Yhteinen maailma: Vaalan talojen keskipisteet karttakehyksessä (mökin naapureista rakennetaan vain ne, joita Vaalalla ei ole).
func _vaala_building_centers() -> Array:
	var out: Array = []
	for bd in shared.data.buildings:
		var c := Vector2.ZERO
		for q in bd.pts:
			c += Vector2(q[0], q[1])
		out.append(c / maxf(1.0, bd.pts.size()))
	return out


## Naapuritalo kävelyalueella, jota Vaalan taloissa ei ole (8 m sisällä) eikä ole Kaisuan oma päärakennus tai piha.
func _neighbor_wanted(bd: Dictionary, vaala_c: Array) -> bool:
	if bd.id == KAISUA_HOUSE:
		return false
	var c := Vector2.ZERO
	for p in bd.poly:
		c += p
	c /= bd.poly.size()
	var m := to_map2(c)
	if real_sd(m) > -3.0:
		return false
	for y in KAISUA_YARD:
		if to_map2(y[0]).distance_to(m) < float(y[1]) + 25.0:
			return false
	for vc in vaala_c:
		if (vc as Vector2).distance_to(m) < 8.0:
			return false
	return true


## Metsä oikeista puista: MML:n laserkeilaus (paikka, pituus, latvus) ja Luken VMI (laji), forest.gd. Puut on
## jo leivottu pois vesistä, pelloilta, teiltä, rakennuksilta ja pelin aukoista (tools/kartta/mokki_puut.py).
func _build_forest() -> void:
	var f := Forest.new()
	add_child(f)
	_lataa_metsa(f)
	_forests.append(f)
	Aluskasvit.lisaa(f, ground_h, _metsanpohjaa)


## Kasvaako kohdassa metsän aluskasvillisuutta (aluskasvit.gd): ei pihoilla, teillä, pelloilla, suolla eikä vedessä.
func _metsanpohjaa(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	return _mask(p) == 0 and not _is_yard(p) and not in_water(x, z) and not in_field(p) and not in_bog(p)


## Mökin metsä puut.binistä raivattuna, selaimessa valmiina välimuistista. Kutsutaan myös taustasäikeestä: ei käytä puuta.
func _lataa_metsa(f: Node3D) -> void:
	if not MeshBundle.selaimelle():
		f.load_data(TREES_PATH, _forest_maa(_forest_clear() if shared != null else {}))
		return
	var osat: Array = [map_data().roads, KAISUA_YARD]
	if shared != null:
		osat.append_array([shared._h, shared.road, shared.data.side_roads, shared.data.get("branches", []), shared.north_roads, shared.north_areas])
	var avain := "%s/%s/%d" % [Forest.valmis_avain(TREES_PATH, ["res://scripts/mokki.gd", "res://scripts/vaala.gd"]), MeshBundle.lahde_md5(DATA_PATH), hash(osat)]
	if f.lataa_valmis("mokki", avain):
		return
	var raivaus := _forest_maa(_forest_clear() if shared != null else {})
	if f.load_data(TREES_PATH, raivaus):
		f.tallenna_valmis("mokki", avain, {}, raivaus.get("maa", Callable()))


## Yhteisessä maailmassa mökin metsä vain kävelyalueella (muualla Vaalan oma metsä) ja ilman Kaisuan pihan soraa: raivausruudukko
## mökin paikallisessa kehyksessä (5 m ruudut), 1 = puu pois.
## Metsän tyvet mökin maaston pintaan (V-247: maaston liukuma ja tiet muuttavat leivottua maanpintaa).
func _forest_maa(clear: Dictionary) -> Dictionary:
	clear["maa"] = ground_h
	clear["aukiot"] = [[Vector2(TERVA_LOCAL.x, TERVA_LOCAL.z), TERVA_AUKIO], [still_position(), 3.4]]  # tervahauta ja Korpi-Kallen leiri
	for f: Array in forage_positions():  # marja- ja sienipaikat ovat metsän aukoissa: poimijan kamera ei jää kuusen sisään (V-647)
		clear.aukiot.append([f[0], FORAGE_AUKIO])
	var vp := viina_positions()
	for i in vp.size():  # puu ei kasva Rosvon ja tynnyrisaunan viinakätkön päällä
		if str(VIINA[i].get("at", "")).ends_with("_metsa"):
			clear["aukiot"].append([vp[i], 1.2])
	return clear


func _forest_clear() -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := -lo
	var corners: Array = [AREA_MIN, Vector2(AREA_MAX.x, AREA_MIN.y), AREA_MAX, Vector2(AREA_MIN.x, AREA_MAX.y)]
	for z in WALK_ZONES:  # kävelyalueen ympyrät voivat ulottua suorakaiteen (AREA) ulkopuolelle
		for sg in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(z[0] + sg * float(z[1]))
	for r: Rect2 in REAL_RECTS:
		corners.append(r.position)
		corners.append(r.end)
	for c in corners:
		var l := to_local2(c)
		lo = lo.min(l)
		hi = hi.max(l)
	lo -= Vector2.ONE * 60.0
	hi += Vector2.ONE * 60.0
	var cell := 5.0
	var nx := int((hi.x - lo.x) / cell) + 1
	var nz := int((hi.y - lo.y) / cell) + 1
	var mask := PackedByteArray()
	mask.resize(nx * nz)
	for j in nz:
		for i in nx:
			var m := to_map2(lo + Vector2(i, j) * cell)
			var gone := real_sd(m) > 0.0
			if not gone:
				for y in KAISUA_YARD:
					if to_map2(y[0]).distance_to(m) < float(y[1]) + 1.0:
						gone = true
						break
			mask[j * nx + i] = 1 if gone else 0
	# Vaalan tiet (mopon reitti pihasta, pääreitti ja sivutiet) kävelyalueella: puuta ei saa jäädä ajouralle.
	var clear_at := func(m: Vector2, r: float) -> void:
		var l := to_local2(m)
		for j in range(maxi(0, int((l.y - r - lo.y) / cell)), mini(nz - 1, int((l.y + r - lo.y) / cell)) + 1):
			for i in range(maxi(0, int((l.x - r - lo.x) / cell)), mini(nx - 1, int((l.x + r - lo.x) / cell)) + 1):
				if (lo + Vector2(i, j) * cell).distance_to(l) < r:
					mask[j * nx + i] = 1
	var along := func(pts: Array, r: float) -> void:
		for k in pts.size():
			var a: Vector2 = pts[k]
			if real_sd(a) > 20.0 and (k == 0 or real_sd(pts[k - 1]) > 20.0):
				continue
			if k == 0:
				clear_at.call(a, r)
				continue
			var b: Vector2 = pts[k - 1]
			for st in maxi(1, int(a.distance_to(b) / 2.5)):
				clear_at.call(b.lerp(a, float(st + 1) / maxi(1, int(a.distance_to(b) / 2.5))), r)
	var rd: Array = []
	for r in shared.road:
		rd.append(Vector2(r[0], r[2]))
	along.call(rd, 8.0)  # 5 m:n ruutu raivataan kulmapisteen etäisyydellä: säde = tien puolileveys + ~4
	for r in shared.data.side_roads:
		if r.kind == "rail":
			continue
		var sp: Array = []
		for q in r.pts:
			sp.append(Vector2(q[0], q[1]))
		along.call(sp, 7.5)
	for br in shared.data.get("branches", []):
		var bp: Array = []
		for q in br.pts:
			bp.append(Vector2(q[0], q[2]))
		along.call(bp, 7.5)
	# Mökin kartan ajettavat tiet (myös ajonaikaiset sivuraiteet laavulle, rannalle ja Rosvolle): metsän puut on leivottu
	# pois vain tunnetuilta teiltä, joten raivataan ajoura erikseen (puun kapselikolari tien päällä).
	for r in map_data().roads:
		if r.type in ["path", "footway", "steps"]:
			continue
		var mp: Array = []
		for q in r.pts:
			mp.append(to_map2(q))
		along.call(mp, 6.0)
	# Pistotiet (Ranta-Rosvo, uimaranta, laavu): Vaalan pohjoistiet kulkevat mökin metsän läpi.
	for nr in shared.north_roads:
		along.call(Array(nr.pts), float(nr.half) + 5.0)  # ruutu raivataan kulmapisteen etäisyydellä (5 m ruutu): reuna-alan puut mukaan
	# Tynnyrimäen vierityslinja (TYNNYRIMAKI): hakattu kaista rinteessä harjalta järveen.
	var tm0: Vector2 = TYNNYRIMAKI[0]
	var tm_n := int(float(TYNNYRIMAKI[2]) / 2.5) + 3
	for k in tm_n:
		clear_at.call(tm0 + (TYNNYRIMAKI[1] as Vector2) * (k - 2) * 2.5, float(TYNNYRIMAKI[3]) + 4.0)
	# Pistoteiden päiden pihat ja rantaruudut (north_areas, karttakehys): puuton alue.
	for poly in shared.north_areas:
		var pp: PackedVector2Array = poly
		var bb := Rect2(pp[0], Vector2.ZERO)
		for q in pp:
			bb = bb.expand(q)
		for j in nz:
			for i in nx:
				var m := to_map2(lo + Vector2(i, j) * cell)
				if bb.has_point(m) and Geometry2D.is_point_in_polygon(m, pp):
					mask[j * nx + i] = 1
	return {"mask": mask, "x0": lo.x, "z0": lo.y, "cell": cell, "nx": nx, "nz": nz, "outside_gone": true}


## Mökin OSM-tiet ja purot kävelyalueella (yhteinen maailma): Vaala piirtää päällystetyt tiet (Neittäväntie) ja pääreitin,
## mutta sen siistitystä tieverkosta puuttuvat sora- ja metsätiet (Kaisuantie ja kauppa-auton reitti, pihatiet, polut).
## Nauhat maaston (Vaalan korkeus = mökin korkeus kävelyalueella) myötäisinä, pätkittäin vyöhykkeen sisältä.
## Viivan pätkät, jotka eivät ole Vaalan reitin (shared.road) päällä: reitti piirtää omat asfalttinsa ja keskiviivansa.
func _off_route(pts: PackedVector2Array) -> Array:
	var pieces: Array = []
	var cur := PackedVector2Array()
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		var segs := maxi(1, int(a.distance_to(b) / 2.0))
		for st in segs + 1:
			var p := a.lerp(b, float(st) / segs)
			if shared != null and shared.route_lahella(to_map2(p), 5.0):
				if cur.size() > 1:
					pieces.append(cur)
				cur = PackedVector2Array()
			elif cur.is_empty() or cur[cur.size() - 1].distance_to(p) > 0.01:
				cur.append(p)
	if cur.size() > 1:
		pieces.append(cur)
	return pieces


## Mökin teiden sora: kaikilla teillä sama materiaali, jolloin risteyksen kaksi pintaa ovat samanväriset samalla etäisyydellä reunasta.
var _tiesora_mat: Material


func _tiesora() -> Material:
	if _tiesora_mat == null:
		_tiesora_mat = B.maa_mat("res://shaders/sora.gdshader", {"color_a": Color(0.53, 0.47, 0.37), "color_b": Color(0.64, 0.57, 0.45), "karike": 0.35})
	return _tiesora_mat


func _build_shared_roads() -> void:
	var data := map_data()
	var mats := {"water": B.shader_mat("res://shaders/water.gdshader"),
		"gravel": _tiesora()}
	mats["asphalt"] = _ground_mat(Color(0.2, 0.2, 0.21), Color(0.3, 0.3, 0.31), 0.1, 1.5)
	# Avaimeen myös reitti (_off_route jättää reitin kohdat pois): Neittävän kartan päätie jatkuu rajalle B.
	var key := "z%d/%d/%d" % [GROUND_CACHE_VERSION, hash(data), hash([WALK_ZONES, REAL_RECTS, SHARED_ROADS_REV,
		hash(shared.road) if shared != null else 0, hash(shared._h) if shared != null else 0])]  # nauhat seuraavat maastoa
	var strips: Array = MeshBundle.load_dict("mokki_tiet_yhteinen", key).get("strips", [])
	if strips.is_empty():
		var lines: Array = []  # [pisteet (paikallinen), puoli leveys, nostoa, materiaali]
		for st in data.streams:
			lines.append([st, 0.8, PURO_NOSTO, "water"])
		for r in data.roads:
			match r.type:
				"tertiary", "secondary":
					for piece in _off_route(r.pts):  # Neittäväntie: asfalttia; reitti (Vaalan nauha) kulkee sen itäosaa
						lines.append([piece, 3.2, 0.08, "asphalt"])
				# Sora Vaalan soran päälle (TIE_NOSTO; reitti on piirretty samoille teille ilman kariketta) ja polku sen alle:
				# päätien asfaltti (LIFT_ASPHALT 0,045) jää risteyksissä päälle, eikä sora katkaise sitä.
				"path", "footway":
					lines.append([r.pts, 0.6, 0.035, "gravel"])
				_:
					lines.append([r.pts, 2.6 if r.type == "unclassified" else (1.4 if r.type == "service" else 1.8), TIE_NOSTO, "gravel"])
		for ln in lines:
			for run in zone_runs(ln[0]):
				var sora: bool = ln[3] == "gravel"
				strips.append([_strip_mesh(run, ln[1] + (0.12 if sora else 0.0), ln[2], true, sora), ln[3]])
		MeshBundle.save_dict("mokki_tiet_yhteinen", key, {"strips": strips})
	for e in strips:
		var mi := MeshInstance3D.new()
		mi.mesh = e[0]
		mi.material_override = mats[e[1]]
		mi.set_meta("ground", true)
		add_child(mi)


## Vene hankaa laituria silloin tällöin (kuuluu vain laiturin lähellä).
var _narina_t := 12.0
func _narina_tick(delta: float) -> void:
	_narina_t -= delta
	if _narina_t > 0.0:
		return
	_narina_t = randf_range(22.0, 60.0)
	var cam := get_viewport().get_camera_3d()
	var paikka := to_global(Vector3(DOCK_LOCAL.x, water_y() + 0.3, DOCK_LOCAL.z - 4.0))
	if cam != null and cam.global_position.distance_to(paikka) < 40.0:
		Sfx.play_at(paikka, "narina", -8.0, randf_range(0.93, 1.05))


func _build_lake_and_dock() -> void:
	if shared == null:
		_build_waters_and_roads()
	else:
		Sfx.loop_on(self, "tausta_ranta_vene", -6.0).position = Vector3(DOCK_LOCAL.x, water_y(), DOCK_LOCAL.z - 4.0)
	# Laituri: pukit ja lankut rannasta Likaselle (+Z). Rantapää maastoverkon kuivan maan pisteeseen: verkko
	# viettää rantaviivan ruudussa suoraan järven pohjaan, joten sen keskeltä alkava laituri leijuisi ilmassa.
	# Laituri nostetaan rantaan (ensure_built lisää y:hyn h:n); pukit ulottuvat järven pohjaan asti.
	var start_z := floorf((DOCK_LOCAL.z - 11.6) / GRID_STEP) * GRID_STEP
	while in_water(DOCK_LOCAL.x, start_z) and start_z > DOCK_LOCAL.z - 30.0:
		start_z -= GRID_STEP
	var dl := DOCK_LOCAL.z - start_z  # kannen pituus rannasta päähän
	var dock := StaticBody3D.new()
	dock.position = Vector3(DOCK_LOCAL.x, 0, start_z)
	add_child(dock)
	dock_body = dock
	# Paikkalaudat (laiturin korjaus, laituri_game.gd): lahot ja uudet laudat piirretään tämän alle.
	dock_patch = Node3D.new()
	dock_patch.name = "DockPatch"
	dock.add_child(dock_patch)
	var wi := water_at(DOCK_LOCAL.x, DOCK_LOCAL.z)
	var bed := (water_level(wi) if wi >= 0 else water_y()) - 1.0 - h(DOCK_LOCAL.x, start_z)  # pohja laiturin kehyksessä
	var wood := DOCK_WOOD
	var post_len := 0.22 - bed + 0.1
	for i in int(dl / 1.05) + 1:
		var z := i * 1.05
		for sx in [-0.65, 0.65]:
			B.mesh(dock, B.cyl(0.05, 0.06, post_len, 8), Vector3(sx, 0.22 - post_len / 2.0, z), Color(0.35, 0.26, 0.16, B.PINTA_PUU))
	# Kolme kantavaa palkkia ja niiden päällä lankut raoin: raoista ja korjauskohdan aukosta näkyy järvi.
	for jx in [-0.6, 0.0, 0.6]:
		B.mesh(dock, B.boxm(Vector3(0.12, 0.08, dl + 1.2)), Vector3(jx, 0.21, (dl + 0.4) / 2.0), wood.darkened(0.35))
	var fix_i := roundi((DOCK_FIX_LOCAL.z - start_z) / 0.55)  # korjauskohdan laudat (laituri_game.gd) piirtää dock_patch
	for i in int((dl + 0.8) / 0.55) + 1:
		if i >= fix_i and i < fix_i + 3:
			continue
		B.mesh(dock, B.boxm(Vector3(1.46, 0.02, 0.42)), Vector3(0, 0.26, i * 0.55), wood.lightened(0.06 * ((i * 7) % 3) - 0.03))  # puuksi kokoaa
	dock.add_child(B.box_shape(Vector3(1.5, 0.3, dl + 1.4), Vector3(0, 0.2, (dl + 0.4) / 2.0)))
	# Portaat rantapäähän: kansi on hieman maanpintaa korkeammalla, joten muutama askelma vie kannelta
	# rantaan (muuten CharacterBody ei nouse edes pienestä pystyreunasta).
	var shore_y := h(dock.position.x, dock.position.z - 2.2) - h(dock.position.x, dock.position.z)
	var deck_y := 0.25
	var stair_rise := deck_y - shore_y
	if stair_rise > 0.04:
		var stair_steps := maxi(2, ceili(stair_rise / 0.13))
		var stair_h := stair_rise / stair_steps
		for i in stair_steps:
			var sy := deck_y - (i + 0.5) * stair_h
			var sz := -0.5 - 0.16 - i * 0.32
			B.mesh(dock, B.boxm(Vector3(1.3, stair_h, 0.34)), Vector3(0, sy, sz), wood.darkened(0.06 * (i % 2)))
	MokkiUlko.puuksi(dock)
	# Askelmien päällä näkymätön luiska (CharacterBody ei nouse askelmia, ks. kuisti): alkaa maan alta ilman
	# reunaa ja päättyy kannen törmäyslaatikon yläpintaan.
	var top := 0.35
	var rise := top - shore_y + 0.4
	var run := maxf(1.2, rise * 1.6)
	var ramp := B.box_shape(Vector3(1.3, 0.1, Vector2(run, rise).length()), Vector3.ZERO)
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, -atan2(rise, run)), Vector3(0, top - rise / 2.0 - 0.05, -0.5 - run / 2.0))
	dock.add_child(ramp)
	# Onkivapa nojaa laiturin päässä (ks. Mokki.DOCK_LOCAL, kalastus main.gd:ssä).
	var rod := Node3D.new()
	rod.position = Vector3(0.55, 0.3, dl)
	rod.rotation = Vector3(0, 0.3, -0.35)
	dock.add_child(rod)
	B.mesh(rod, B.cyl(0.012, 0.02, 2.4, 6), Vector3(0, 1.2, 0), Color(0.15, 0.15, 0.16))
	B.mesh(rod, B.sphere(0.03, 6), Vector3(0, 2.35, 0.05), Color(0.85, 0.15, 0.1))
	B.mesh(dock, B.boxm(Vector3(0.3, 0.16, 0.2)), Vector3(-0.5, 0.32, dl - 0.2), Color(0.32, 0.28, 0.24))  # varustelaatikko
	# Soutuvene laiturin kyljessä köysissä (kalastus: fish_game.gd). Vedessä h() on pohja = pinta - 1.
	boat_parked = Node3D.new()
	boat_parked.position = Vector3(DOCK_LOCAL.x + 1.75, 1.12, DOCK_LOCAL.z - 1.6)
	boat_parked.rotation.y = PI
	add_child(boat_parked)
	Soutuvene.rakenna(boat_parked, {"airot_sisalla": true})


# --- Päärakennus ---------------------------------------------------------------

## Katon alla ei sada (V-634): pisara (kaisua.gd _rain) katoaa osuessaan laatikkoon. c ja koko rungon kehyksessä.
static func _sadesuoja(runko: Node3D, c: Vector3, koko: Vector3) -> void:
	var s := GPUParticlesCollisionBox3D.new()
	s.size = koko
	s.position = c
	runko.add_child(s)


func _build_cottage() -> void:
	var l := 9.4
	var d := 5.0
	var found_h := 0.62
	var wall_h := 2.3
	var rise := 1.0
	var porch_d := 2.4
	var deck_z := -d / 2.0 - porch_d / 2.0
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0, -1.0)
	body.rotation.y = PI  # kuisti (rungon -Z) järvelle päin (+Z), kuten kuvissa
	add_child(body)
	# Pohja on suorakaide, jonka kuistin puoleisesta länsinurkasta puuttuu lovi: ulko-ovi on loven sisänurkassa
	# (sisätilassa tuvan vasen nurkka, mokki_interior.gd). Tien puoleinen takaseinä on suora.
	var notch := Vector2(1.1, 1.3)
	var notch_x := -l / 2.0 + notch.x
	var full_h := wall_h + rise + found_h
	for part in [[Vector3(notch.x / 2.0, 0, 0), Vector3(l - notch.x, 0, d)],
			[Vector3(-l / 2.0 + notch.x / 2.0, 0, notch.y / 2.0), Vector3(notch.x, 0, d - notch.y)]]:
		var pc: Vector3 = part[0]
		var ps: Vector3 = part[1]
		body.add_child(B.box_shape(Vector3(ps.x, full_h, ps.z), Vector3(pc.x, full_h / 2.0 - found_h, pc.z)))
	_sadesuoja(body, Vector3(0, 0.95, -porch_d / 2.0), Vector3(l + 0.4, 4.0, d + porch_d + 0.7))
	# Ikkunat ja ovi julkisivussa (-Z, kuistin puolella).
	var glass := Color(0.1, 0.14, 0.2)
	# Vasemman ikkunan (leveys 1,0) reuna jää 0,1 m loven nurkasta (notch_x = -3,6); -3,4:ssä se ulottui 0,3 m nurkan yli.
	cottage_body = body
	window_glass.clear()
	for wx in [notch_x + 0.6, -0.6, 3.7]:
		window_glass.append([B.mesh(body, B.boxm(Vector3(0.85, 0.98, 0.02)), Vector3(wx, found_h + 1.35, -d / 2.0 - 0.015), glass),
			"pesu" if wx > 1.0 else "etu"])
	# Pesuhuoneen puinen ovi ikkunoineen kuistille ja pieni pesuhuoneen ikkuna (sisätilassa pesuhuoneen vasen seinä).
	var wash_x := -DOOR2_LOCAL.x
	window_glass.append([B.mesh(body, B.boxm(Vector3(0.46, 0.52, 0.02)), Vector3(wash_x, found_h + 1.5, -d / 2.0 - 0.025), glass), "pesu"])
	B.mesh(body, B.boxm(Vector3(0.12, 0.025, 0.03)), Vector3(wash_x - 0.30, found_h + 0.98, -d / 2.0 - 0.07), Color(0.75, 0.72, 0.6))
	window_glass.append([B.mesh(body, B.boxm(Vector3(0.45, 0.35, 0.02)), Vector3(wash_x + 0.95, found_h + 1.6, -d / 2.0 - 0.015), glass), "pesu"])
	# Ulko-ovi loven sisänurkassa kuistin puolella: lasiovi, edessä kuistin kansi, joka jatkuu loveen.
	var sx := -l / 2.0 + notch.x / 2.0
	var door := Node3D.new()
	door.position = Vector3(sx, found_h, -d / 2.0 + notch.y - 0.02)
	body.add_child(door)
	window_glass.append([B.mesh(door, B.boxm(Vector3(0.74, 1.74, 0.02)), Vector3(0, 1.09, 0), glass), "lovi"])
	B.mesh(door, B.boxm(Vector3(0.12, 0.025, 0.03)), Vector3(0.38, 1.02, -0.07), Color(0.75, 0.72, 0.6))
	# Tien puoleisessa takaseinässä vain makuuhuoneen ikkuna (sisätilassa makuuhuone oikealla tien puolella).
	window_glass.append([B.mesh(body, B.boxm(Vector3(0.85, 0.98, 0.02)), Vector3(2.7, found_h + 1.35, d / 2.0 + 0.015), glass), "taka"])
	# Maan korkeus rungon koordinaateissa mökin lattiatasoon nähden (rinne).
	var g := func(bx: float, bz: float) -> float:
		return h(-bx, -bz - 1.0) - h(0.0, -1.0)
	# Rinteessä (korkeusmalli: maa laskee järvelle päin) sokkeli ja kuistin alusta jatkuvat maahan asti.
	var low := 0.0
	for bx in [-l / 2.0 - 0.3, 0.0, l / 2.0 + 0.3]:
		for bz in [d / 2.0, 0.0, -d / 2.0, deck_z, -d / 2.0 - porch_d]:
			low = minf(low, g.call(bx, bz))
	low -= 0.15
	# Sokkeli jatkuu maasta seinän alareunaan (found_h, mokki_ulko.gd): muuten seinän alla olisi rako ja mökki leijuisi.
	body.add_child(B.box_shape(Vector3(l, -low, d), Vector3(0, low / 2.0, 0)))
	body.add_child(B.box_shape(Vector3(l, found_h - low, porch_d), Vector3(0, (found_h + low) / 2.0, deck_z)))
	# Portaat lännessä maahan (rinteessä askelmia on niin monta kuin maan tasoon tarvitaan).
	var foot := minf(g.call(-l / 2.0 - 1.0, deck_z + 0.5), 0.0)
	var steps := maxi(3, ceili((found_h - foot) / 0.21))
	var step_h := (found_h - foot) / steps
	# Kuistin lattia kiinteäksi (muuten kävellään maata pitkin ja kansi leikkaa polvista) ja portaiden kohdalle
	# loiva luiska: CharacterBody ei nouse porrasaskelmia, mutta kävelee alle 45° rinnettä ylös.
	body.add_child(B.box_shape(Vector3(l, found_h + 0.03, porch_d), Vector3(0, (found_h + 0.03) / 2.0, deck_z)))
	# Kansi jatkuu loveen oven eteen, alla umpinainen alusta maahan asti.
	var nz := -d / 2.0 + notch.y / 2.0
	var nlow := minf(minf(g.call(sx, -d / 2.0), g.call(sx, -d / 2.0 + notch.y)), 0.0) - 0.1
	# Näkyvä ulkokuori yhtenä verkkona: seinät, katto, kuisti, portaat, karmit, rännit ja piippu.
	var ulko := MokkiUlko.new()
	ulko.mokki(body, {"l": l, "d": d, "found_h": found_h, "wall_h": wall_h, "rise": rise, "porch_d": porch_d, "notch": notch, "low": low, "nlow": nlow,
		"wash_x": wash_x, "foot": foot, "steps": steps, "step_h": step_h, "gutter_up": GUTTER_UP})
	body.add_child(B.box_shape(Vector3(notch.x, found_h + 0.03 - nlow, notch.y), Vector3(sx, (found_h + 0.03 + nlow) / 2.0, nz)))
	# Luiska alkaa maan tason alta (-0,4), jotta rinteessä sen alapää ei jää askelmaksi.
	var ramp_rise := found_h - foot + 0.4
	var run := maxf(2.0, ramp_rise * 1.6)
	var ramp := B.box_shape(Vector3(Vector2(run, ramp_rise).length(), 0.1, 1.1), Vector3.ZERO)
	ramp.transform = Transform3D(Basis(Vector3.BACK, atan2(ramp_rise, run)),
		Vector3(-l / 2.0 - run / 2.0, found_h - ramp_rise / 2.0 - 0.05, deck_z + 0.5))
	body.add_child(ramp)
	# Pitkä selkänojaton lautapenkki seinää vasten koko julkisivun mitalta (loven nurkasta päätyyn), katkeaa vain
	# pesuhuoneen oven kohdalta. Istuimen yläpinta PORCH_SEAT_H kannen pinnan yllä ja syvyys PORCH_BENCH_DEPTH
	# (#161 kuisti_lay: istujat mitattu, SEAT_OVER_ROOT). Rungon -Z on ulospäin (kuistille), seinän pinta z = -d/2.
	var dt := found_h + PORCH_DECK_TOP - 0.62  # kannen pinta rungossa
	_build_porch_bench(body, ulko, dt, -d / 2.0, [[notch_x + 0.05, wash_x - 0.55], [wash_x + 0.55, l / 2.0 - 0.05]])
	ulko.valmis(body)
	body.add_child(B.box_shape(Vector3(0.6, 0.45, 0.6), Vector3(3.6, found_h + 0.22, deck_z + 0.4)))
	# Santun näyttämä patja (#161 esittely): kuistin itäpäässä penkin edessä poikittain, raidallinen päällinen ja tyyny
	# penkin puoleisessa päässä.
	var pz := -(PORCH_MATTRESS.y + 1.0)  # mökin kehyksen z -> rungon z (runko käännetty, siirretty -1 z)
	var px := -PORCH_MATTRESS.x
	var mat_y := found_h + 0.06
	B.mesh(body, B.boxm(Vector3(0.8, 0.12, 1.8)), Vector3(px, mat_y, pz), Color(0.86, 0.84, 0.78)).set_meta("pehmea", true)
	for i in 5:  # sinivalkoiset raidat päälle
		B.mesh(body, B.boxm(Vector3(0.08, 0.005, 1.78)), Vector3(px - 0.32 + i * 0.16, mat_y + 0.062, pz), Color(0.3, 0.42, 0.66))
	B.mesh(body, B.boxm(Vector3(0.6, 0.1, 0.36)), Vector3(px, mat_y + 0.11, pz + 0.65), Color(0.95, 0.95, 0.92)).set_meta("pehmea", true)  # tyyny penkin päässä
	# Pyöreä pöytä penkin edessä: levy (yläpinta 0,445 m kannesta), keskijalka ja ristijalusta kannella.
	var table := Vector3(3.6, found_h, deck_z + 0.4)
	var table_col := Color(0.55, 0.42, 0.28)
	B.mesh(body, B.cyl(0.28, 0.3, 0.05, 16), table + Vector3(0, 0.42, 0), table_col)
	B.mesh(body, B.cyl(0.035, 0.04, 0.37, 10), table + Vector3(0, 0.215, 0), table_col.darkened(0.15))
	for ya in [45.0, 135.0]:
		B.mesh(body, B.boxm(Vector3(0.5, 0.04, 0.06)), table + Vector3(0, 0.05, 0), table_col.darkened(0.2), Vector3(0, ya, 0))
	# Nimikyltti kuistin katoksen etureunassa kahden tolpan välissä: seinässä se jäi pihalta katsottuna rännin taakse.
	var plate := B.sign_plate(body, "MÖKKI PAAPELI", Color(0.36, 0.2, 0.1), Color(0.98, 0.95, 0.86), 0.2, 34,
		Color(0.3, 0.18, 0.1), "cooper", {"laji": Kyltit.PUU, "kuluma": 0.6})
	plate.position = Vector3(-l / 2.0 + 4.3, found_h + wall_h - 0.12 - float(plate.get_meta("height")) / 2.0, deck_z - porch_d / 2.0 - 0.07 - 0.02)
	plate.rotation.y = PI
	# Mopon avaimet kuistin seinän naulassa penkin yllä (#166: näytöksessä 1 yöllä varastettavissa, AVAIN_NAULA).
	var hook := Node3D.new()
	hook.position = Vector3(-AVAIN_NAULA.x, found_h + AVAIN_NAULA.y, -(AVAIN_NAULA.z + 1.0))
	body.add_child(hook)
	B.mesh(hook, B.cyl(0.006, 0.006, 0.07, 6), Vector3(0, 0, -0.035), Color(0.3, 0.3, 0.32), Vector3(90, 0, 0))  # naula
	avaimet_node = Node3D.new()
	avaimet_node.name = "MopoAvaimet"
	hook.add_child(avaimet_node)
	var ring := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.012
	rt.outer_radius = 0.016
	rt.rings = 12
	rt.ring_segments = 6
	ring.mesh = rt
	ring.material_override = B.mat(Color(0.78, 0.76, 0.7))
	ring.position = Vector3(0, -0.016, -0.06)
	ring.rotation.x = PI / 2.0
	avaimet_node.add_child(ring)
	for i in 2:  # kaksi avainta: kanta, varsi ja lovet
		var k := Node3D.new()
		k.position = Vector3(-0.008 + i * 0.016, -0.032, -0.06)
		k.rotation.z = -0.25 + i * 0.5
		avaimet_node.add_child(k)
		B.mesh(k, B.boxm(Vector3(0.022, 0.02, 0.004)), Vector3(0, -0.008, 0), Color(0.15, 0.15, 0.16) if i == 0 else Color(0.8, 0.66, 0.3))
		B.mesh(k, B.boxm(Vector3(0.007, 0.036, 0.003)), Vector3(0, -0.035, 0), Color(0.82, 0.8, 0.74))
		B.mesh(k, B.boxm(Vector3(0.005, 0.01, 0.003)), Vector3(0.005, -0.045, 0), Color(0.82, 0.8, 0.74))
	B.mesh(avaimet_node, B.boxm(Vector3(0.03, 0.045, 0.006)), Vector3(0.02, -0.05, -0.058), Color(0.75, 0.2, 0.15))  # nahkalätkä


## Kuistin penkki: pätkät [x0, x1] rungon X:llä, kannen pinta deck_y, seinä tasossa z = wall_z ja penkki sen -Z-puolella.
func _build_porch_bench(body: Node3D, ulko: MokkiUlko, deck_y: float, wall_z: float, parts: Array) -> void:
	var seat_h := PORCH_SEAT_H
	var depth := PORCH_BENCH_DEPTH
	var cz := wall_z - PORCH_BENCH_GAP - depth / 2.0
	var wood := Color(0.6, 0.45, 0.29)
	var leg_col := wood.darkened(0.25)
	for p in parts:
		var x0: float = p[0]
		var x1: float = p[1]
		var seg_l := x1 - x0
		var cx := (x0 + x1) / 2.0
		# Istuinlaudat pienin raoin, joka toinen hieman eri sävyä.
		var bw := (depth - 0.02) / 3.0
		for k in 3:
			var bz := cz - depth / 2.0 + bw / 2.0 + k * (bw + 0.01)
			ulko.laatikko(Vector3(cx, deck_y + seat_h - 0.02, bz), Vector3(seg_l, 0.04, bw), wood.lightened(0.05 * ((k * 5) % 3) - 0.03), 0.5)
		# Etureunan otsalauta laudan alla.
		ulko.laatikko(Vector3(cx, deck_y + seat_h - 0.08, cz - depth / 2.0 + 0.015), Vector3(seg_l, 0.08, 0.025), wood.darkened(0.1), 0.5)
		# Jalkapukit noin 1,2 m välein: kaksi jalkaa ja poikkipuu istuimen alla.
		var n := maxi(2, ceili(seg_l / 1.2) + 1)
		var leg_h := seat_h - 0.11
		for i in n:
			var lx := x0 + 0.08 + i * (seg_l - 0.16) / (n - 1)
			for zz in [cz - depth / 2.0 + 0.06, cz + depth / 2.0 - 0.06]:
				ulko.laatikko(Vector3(lx, deck_y + leg_h / 2.0, zz), Vector3(0.07, leg_h, 0.07), leg_col, 0.5)
			ulko.laatikko(Vector3(lx, deck_y + seat_h - 0.075, cz), Vector3(0.07, 0.07, depth - 0.04), leg_col, 0.5)
		# Pitkä sidelauta jalkojen välissä lähellä kantta.
		ulko.laatikko(Vector3(cx, deck_y + 0.12, cz), Vector3(seg_l - 0.16, 0.06, 0.025), leg_col, 0.5)
		body.add_child(B.box_shape(Vector3(seg_l, seat_h, depth), Vector3(cx, deck_y + seat_h / 2.0, cz)))


# --- Kesäkeittiö: avoin katos offset-savustimineen -------------------------------------

## Kuvien mukaan rannan puolella paljun oikealla (kuistilta katsottuna): avoin puukatos, jonka alla
## offset-savustin ja pöytä. Halkopino katoksen vieressä. (Vieressä ollut käyttämätön lautavaja purettu.)
func _build_summer_kitchen() -> void:
	var dark_roof := Color(0.24, 0.22, 0.2, B.PINTA_HUOPA)
	var post := Color(0.4, 0.3, 0.2, B.PINTA_PUU)
	# Avoin katos: tolpat, loiva katto, savustin, pöytä ja penkki.
	var katos := Node3D.new()
	katos.position = KITCHEN_LOCAL + Vector3(-0.2, 0, 2.0)
	add_child(katos)
	for px: float in [-1.6, 1.4]:
		for pz in [-1.4, 1.4]:
			# Tolppa katon alapintaan: katto on kallellaan (rotation.z 0,12), joten matalan puolen tolpat ovat lyhyempiä.
			var th: float = 2.25 + (px - 0.07 * signf(px) + 0.1) * tan(0.12) - 0.035 / cos(0.12)
			B.mesh(katos, B.cyl(0.07, 0.08, th, 12), Vector3(px, th / 2.0, pz), post)
	var kroof := B.mesh(katos, B.boxm(Vector3(3.6, 0.06, 3.4)), Vector3(-0.1, 2.25, 0), dark_roof)
	kroof.rotation.z = 0.12
	B.kamerakatto_verkosta(kroof)
	_sadesuoja(katos, Vector3(-0.1, 0.2, 0), Vector3(3.6, 4.0, 3.4))
	# Offset-savustin (savustin.gd): kammio, laatikkotulipesä pannuineen ja piippu katon läpi.
	savustin = Savustin.new()
	savustin.position = Vector3(0.2, 0, -0.9)
	katos.add_child(savustin)
	savustin.rakenna()
	var smoker: Node3D = savustin
	# Tulipesän hehku ja piipun savu näkyvät, kun savustin on käytössä.
	_smoker_fire = _make_fire(smoker, savustin.tulen_paikka(), 0.5)
	# Valo tulee luukun aukosta eikä pesän läpi: matala teho ja lyhyt kantama, ei kiiltoa pannun kylkeen.
	var pesan_valo: OmniLight3D = _smoker_fire.get_node("Glow")
	pesan_valo.position = Vector3(0, 0.02, -Savustin.PESA_Z - 0.1)
	pesan_valo.omni_range = 1.7
	pesan_valo.light_specular = 0.0
	_smoker_fire.set_meta("teho", 0.8)
	_smoker_smoke = CPUParticles3D.new()
	_smoker_smoke.position = Savustin.PIIPPU + Vector3(0, 0.06, 0)
	_smoker_smoke.emitting = false
	_smoker_smoke.amount = 40
	_smoker_smoke.lifetime = 3.5
	_smoker_smoke.direction = Vector3(0.15, 1, 0)
	_smoker_smoke.spread = 12.0
	_smoker_smoke.gravity = Vector3(0.25, 0.35, 0)
	_smoker_smoke.initial_velocity_min = 0.4
	_smoker_smoke.initial_velocity_max = 0.8
	_smoker_smoke.scale_amount_min = 0.8
	_smoker_smoke.scale_amount_max = 2.2
	Tupru.pue(_smoker_smoke, 0.4, Color(0.78, 0.78, 0.8, 0.42))
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.6))
	_smoker_smoke.scale_amount_curve = grow
	smoker.add_child(_smoker_smoke)
	var kbody := StaticBody3D.new()
	katos.add_child(kbody)
	# Savustimen törmäys osina, jotta kokki mahtuu pannun eteen: tulipesä, kammio ja etuhylly (savustin.gd).
	kbody.add_child(B.box_shape(Vector3(0.49, 1.0, 0.38), savustin.position + Vector3(-0.45, 0.5, 0)))  # matala: kokki seisoo lähellä
	kbody.add_child(B.box_shape(Vector3(0.95, 1.3, 0.54), savustin.position + Vector3(0.26, 0.65, 0)))
	kbody.add_child(B.box_shape(Vector3(0.6, 0.85, 0.25), savustin.position + Vector3(0.35, 0.42, -0.36)))
	kbody.add_child(B.box_shape(Vector3(1.6, 0.9, 0.7), Vector3(-0.3, 0.45, 0.8)))
	var taso := MokkiUlko.new()  # keittiötaso: lautakylki
	taso.laatikko(Vector3(-0.3, 0.45, 0.8), Vector3(1.6, 0.9, 0.6), Color(0.42, 0.33, 0.23), 0.85, 0.12, 0.006, 1)
	taso.valmis(katos)
	B.mesh(katos, B.boxm(Vector3(1.6, 0.05, 0.62)), Vector3(-0.3, 0.92, 0.8), Color(0.5, 0.5, 0.5))
	# Halkopino katoksen vieressä, kuten kuvassa: tiivis pino halkaistuja koivuhalkoja, päädyt ristiin (halkopino.gd). Peitetyn pinon
	# oikealla puolella (pelaajan ottopaikka HALKO_LOCAL) on aloitettu osa, joka vähenee otettaessa ja kasvaa halottaessa.
	var pino := Halkopino.pino(1.62, 1.25, {"siemen": 62})
	pino.position = Vector3(-16.34, 0, 19.6)  # aloitettu osa loppuu katoksen tolpan (-14,4) viereen, ei sen läpi
	add_child(pino)
	_halot_avoin = MeshInstance3D.new()
	_halot_avoin.position = Vector3(0.83, 0, 0)
	_halot_avoin.material_override = Halkopino.aine()
	pino.add_child(_halot_avoin)
	for z: float in [-0.12, 0.12]:  # aluspuut näkyvät, kun aloitettu osa on loppu
		B.mesh(pino, B.cyl(Halkopino.ALUSPUU / 2.0, Halkopino.ALUSPUU / 2.0, 0.8, 8), Vector3(1.28, Halkopino.ALUSPUU / 2.0, z), Halkopino.KAARNA.darkened(0.2), Vector3(0, 0, 90))
	aseta_halot(halot_pinossa)
	var pbody := StaticBody3D.new()
	pbody.add_child(B.box_shape(Vector3(1.66, 1.3, 0.4), Vector3(0, 0.65, 0)))
	pbody.add_child(B.box_shape(Vector3(0.86, 0.9, 0.4), Vector3(1.26, 0.45, 0)))
	pino.add_child(pbody)


## Halkoja aloitettuun pinoon tai pois (syli = HALKOSYLI). Tyhjästäkin saa ottaa: silloin syli tulee peitetystä pinosta.
func halkoja(n: int) -> void:
	aseta_halot(halot_pinossa + n)


func aseta_halot(n: int) -> void:
	halot_pinossa = clampi(n, 0, Halkopino.aloitettu_tilaa())
	if _halot_avoin != null:
		_halot_avoin.mesh = Halkopino.aloitettu(halot_pinossa)


# --- Savusauna ------------------------------------------------------------------

## Sims-tyylinen leikkaus: kun pelaaja on savusaunan sisällä (korjaamassa tai lämmittämässä), katto, päätykolmiot ja
## sisäkatto katoavat, jotta sisälle näkee ylhäältä ja valo pääsee sisään.
func sauna_cutaway(player_pos: Vector3) -> void:
	if _sauna_body == null:
		return
	var lp := _sauna_body.to_local(player_pos)
	_sauna_ovi(lp)
	var inside := absf(lp.x) < SAUNA_SIZE.x / 2.0 + 0.05 and absf(lp.z) < SAUNA_SIZE.y / 2.0 + 0.05 and lp.y < 2.0
	if inside == _sauna_cut:
		return
	_sauna_cut = inside
	for m in _sauna_roof:
		m.visible = not inside


## Ovi aukeaa terassille, kun pelaaja tulee oviaukolle tai on saunassa, ja sulkeutuu perässä (V-650: suljetusta ovesta käveltiin läpi).
var _ovi_auki := 0.0


func _sauna_ovi(lp: Vector3) -> void:
	if _sauna_door == null:
		return
	var ovelle := Vector2(lp.x - SAUNA_DOOR_X, lp.z - SAUNA_SIZE.y / 2.0).length()
	var sisalla := absf(lp.x) < SAUNA_SIZE.x / 2.0 and absf(lp.z) < SAUNA_SIZE.y / 2.0
	var auki := 1.0 if (ovelle < (2.0 if _ovi_auki > 0.0 else 1.7) or sisalla) and lp.y < 2.0 else 0.0
	if auki == _ovi_auki and is_equal_approx(_sauna_door.rotation.y, OVI_AUKI if auki > 0.0 else _ovi_kiinni()):
		return
	if auki != _ovi_auki:
		_ovi_auki = auki
		Sfx.play_on(_sauna_door, "door" if auki > 0.0 else "door_close", -10.0)
	_sauna_door.rotation.y = move_toward(_sauna_door.rotation.y, OVI_AUKI if auki > 0.0 else _ovi_kiinni(), get_process_delta_time() * 4.0)
	if not sauna_fixed and not ovi_tehty:  # irronnut yläkoukku riippuu ovessa ja liikkuu sen mukana
		Saunaovi.aseta_ovi(ovi, _sauna_door.rotation.y, Saunaovi.VINO, false)


const OVI_AUKI := 1.75


func _ovi_kiinni() -> float:
	return 0.0 if sauna_fixed or ovi_tehty else Saunaovi.RAOLLAAN


## Löylyjen välianimaatioon katto takaisin (V-239 a): sauna_cutaway ajetaan vain pihatilassa (main.gd _mokki_logic),
## joten sisältä aloitetut löylyt jäivät ilman kattoa. Välianimaation jälkeen _mokki_logic leikkaa taas, jos pelaaja on sisällä.
func sauna_katto_esiin() -> void:
	_sauna_cut = false
	for m in _sauna_roof:
		m.visible = true


func _build_savusauna() -> void:
	var w := SAUNA_SIZE.x
	var d := SAUNA_SIZE.y
	var wall_h := 2.0
	var rise := 1.0
	var ter := SAUNA_TERRACE
	var fz := d / 2.0  # etuseinä (ovi) järvelle päin
	var log_col := Color(0.42, 0.32, 0.2)
	var roof_col := Color(0.24, 0.22, 0.2, B.PINTA_HUOPA)
	var board := Color(0.5, 0.4, 0.28)
	var sauna := StaticBody3D.new()
	sauna.position = SAUNA_C  # akselinsuuntainen: ovi ja terassi +Z:ssa järvelle päin
	# Rinne laskee järvelle: lattia rinteen yläpään tasolle, alle kivijalka (pihan nosto lisää h(SAUNA_C)).
	var top_g := -INF
	for cx in [-w / 2.0, w / 2.0]:
		for cz in [-d / 2.0, d / 2.0]:
			top_g = maxf(top_g, h(SAUNA_C.x + cx, SAUNA_C.z + cz))
	sauna.position.y = top_g - h(SAUNA_C.x, SAUNA_C.z) + 0.05
	var gnd := func(x: float, z: float) -> float: return h(SAUNA_C.x + x, SAUNA_C.z + z) - top_g - 0.05
	add_child(sauna)
	_sauna_body = sauna
	var dx := SAUNA_DOOR_X
	var dw := 0.8
	var door_top := 1.7
	# Pyöröhirsiseinät (hirsi.gd), nurkat ristiin: päätyseinien ja sivuseinien hirret limittyvät puolen hirren verran. Etuseinässä
	# oviaukko (dx), muut umpinaiset. Itäseinällä (+X) on oma aine, jonka terva tulee kartasta (terva_game.gd).
	_hirsi_mat = B.shader_mat("res://shaders/hirsi.gdshader")
	_itahirsi_mat = B.shader_mat("res://shaders/hirsi.gdshader", {"kartan_koko": Tervakalvo.KOKO})
	var hirsi := func(pituus: float, paikka: Vector3, kierto: Vector3, siemen: int, r: float, m: Material, kartta := Callable()) -> void:
		Hirsi.hirsi(sauna, pituus, paikka, kierto, siemen, r, kartta).material_override = m
	# Savusaunan sisäpinta on noesta musta: tumma hirsi 12 mm sisempänä peittää hirren sisäpuoliskon (ulkoa se jää hirren sisään).
	var nokinen := func(pituus: float, r: float, paikka: Vector3, kierto: Vector3, k: int) -> void:
		var m := B.mesh(sauna, B.cyl(r - 0.002, r - 0.002, pituus, 8), paikka, Color(0.075, 0.066, 0.06).lightened(0.025 * (k % 3)), kierto)
		m.visibility_range_end = 15.0  # näkyy vain sisältä tai oviaukosta läheltä
	var x0 := -w / 2.0 - Hirsi.NURKKA
	var x1 := w / 2.0 + Hirsi.NURKKA
	var y := 0.14
	var rivi := 0
	while y < wall_h:
		# Takaseinä: räppänän aukko on sahattu kahden ylimmän hirren läpi (saunaovi.gd).
		var ra := RAPPANA.x - Saunaovi.AUKKO.x / 2.0
		var takana: Array = [[x0, ra], [ra + Saunaovi.AUKKO.x, x1]] if absf(y - RAPPANA.y) < Saunaovi.AUKKO.y / 2.0 else [[x0, x1]]
		for i in takana.size():
			var a: float = takana[i][0]
			var b: float = takana[i][1]
			hirsi.call(b - a, Vector3((a + b) / 2.0, y, -fz), Vector3(0, 0, 90), 300 + rivi + i * 40, Hirsi.R, _hirsi_mat)
			a = maxf(a, -w / 2.0)
			b = minf(b, w / 2.0)
			nokinen.call(b - a, Hirsi.R + 0.004, Vector3((a + b) / 2.0, y, -fz + 0.012), Vector3(0, 0, 90), rivi)
		var osat: Array = [[x0, dx - dw / 2.0], [dx + dw / 2.0, x1]] if y < door_top else [[x0, x1]]
		for i in osat.size():
			var a: float = osat[i][0]
			var b: float = osat[i][1]
			hirsi.call(b - a, Vector3((a + b) / 2.0, y, fz), Vector3(0, 0, 90), 400 + rivi * 2 + i, Hirsi.R, _hirsi_mat)
			a = maxf(a, -w / 2.0)
			b = minf(b, w / 2.0)
			nokinen.call(b - a, Hirsi.R + 0.004, Vector3((a + b) / 2.0, y, fz - 0.012), Vector3(0, 0, 90), rivi)
		y += Hirsi.JAKO
		rivi += 1
	itahirret = Hirsi.sivuhirret(wall_h, 100)
	for sx: float in [-1.0, 1.0]:
		var hirret: Array = itahirret if sx > 0.0 else Hirsi.sivuhirret(wall_h, 200)
		for k in hirret.size():
			var hy: float = hirret[k][0]
			var hr: float = hirret[k][1]
			var kartta := func(p: Vector3) -> Vector2: return Tervakalvo.uv(Vector2(p.y, hy - p.z))
			hirsi.call(Hirsi.SIVU_PITUUS, Vector3(sx * w / 2.0, hy, 0), Vector3(90, 0, 0), hirret[k][2], hr, _itahirsi_mat if sx > 0.0 else _hirsi_mat,
				kartta if sx > 0.0 else Callable())
			nokinen.call(d, hr + 0.004, Vector3(sx * (w / 2.0 - 0.012), hy, 0), Vector3(90, 0, 0), k)
	# Hirrenvälien nokinen tilke sisäpuolella: ilman sitä pyöreiden hirsien väleistä paistaa vaalea puu.
	var noki := Color(0.05, 0.045, 0.042)
	var tilke := func(a: float, b: float, y0: float, y1: float, z: float) -> void:
		B.mesh(sauna, B.boxm(Vector3(b - a, y1 - y0, 0.05)), Vector3((a + b) / 2.0, (y0 + y1) / 2.0, z - signf(z) * 0.03), noki).visibility_range_end = 15.0
	var rx := RAPPANA.x
	var rl := Saunaovi.AUKKO / 2.0
	for osa: Array in [[-w / 2.0, w / 2.0, 0.09, RAPPANA.y - rl.y], [-w / 2.0, rx - rl.x, RAPPANA.y - rl.y, 1.93], [rx + rl.x, w / 2.0, RAPPANA.y - rl.y, 1.93]]:
		tilke.call(osa[0], osa[1], osa[2], osa[3], -fz)
	for osa: Array in [[-w / 2.0, dx - dw / 2.0, 0.09, 1.93], [dx + dw / 2.0, w / 2.0, 0.09, 1.93], [dx - dw / 2.0, dx + dw / 2.0, 1.75, 1.93]]:
		tilke.call(osa[0], osa[1], osa[2], osa[3], fz)
	for sx: float in [-1.0, 1.0]:
		B.mesh(sauna, B.boxm(Vector3(0.05, 1.84, d)), Vector3(sx * (w / 2.0 - 0.03), 1.01, 0), noki).visibility_range_end = 15.0
	# Törmäys: taka- ja sivuseinät kokonaan, etuseinä oviaukon molemmin puolin; nurkkien hirrenpäät mukana.
	sauna.add_child(B.box_shape(Vector3(w + 2.0 * Hirsi.NURKKA, wall_h, 0.2), Vector3(0, wall_h / 2.0, -fz)))
	for sx in [-1.0, 1.0]:
		sauna.add_child(B.box_shape(Vector3(0.2, wall_h, Hirsi.SIVU_PITUUS), Vector3(sx * w / 2.0, wall_h / 2.0, 0)))
	var lw := dx - dw / 2.0 + w / 2.0
	sauna.add_child(B.box_shape(Vector3(lw + Hirsi.NURKKA, wall_h, 0.2), Vector3(-w / 2.0 + (lw - Hirsi.NURKKA) / 2.0, wall_h / 2.0, fz)))
	var rw := w / 2.0 - dx - dw / 2.0
	sauna.add_child(B.box_shape(Vector3(rw + Hirsi.NURKKA, wall_h, 0.2), Vector3(w / 2.0 - (rw - Hirsi.NURKKA) / 2.0, wall_h / 2.0, fz)))
	# Yhteinen harjakatto saunan ja terassin yllä: harja Z-suunnassa kohtisuoraan järvelle, päätykolmio järvelle.
	var lev2 := w / 2.0 + 0.5  # räystään etäisyys harjalta
	var pit2 := d + ter + 0.7
	var lape := Vector2(lev2, rise).length()
	for sx: float in [-1.0, 1.0]:
		var bs := Basis(Vector3.BACK, -sx * atan2(rise, lev2))
		var l := B.mesh(sauna, B.boxm(Vector3(lape, 0.05, pit2)), Vector3(sx * lev2 / 2.0, wall_h + rise / 2.0, ter / 2.0) - bs.y * 0.025, roof_col)
		l.basis = bs
		_sauna_roof.append(l)
		B.kamerakatto_verkosta(l)
	_sadesuoja(sauna, Vector3(0, 0.5, ter / 2.0), Vector3(w + 1.0, 4.0, d + ter + 0.7))
	# Päätykolmiot: saunan etuseinän yläpuolella (terassin puolelta näkyvä) ja järvenpuoleinen päätylauta.
	var paadyt := MokkiUlko.new()
	var px := w / 2.0 + 0.09
	var katto_y := func(x: float) -> float: return wall_h + rise * (1.0 - absf(x) / lev2) - 0.055
	for pz: float in [-fz - 0.05, fz, fz + ter + 0.1]:
		for sz: float in [-1.0, 1.0]:
			var ps: Array[Vector3] = [Vector3(-px, wall_h - 0.04, pz), Vector3(px, wall_h - 0.04, pz), Vector3(px, katto_y.call(px), pz), Vector3(0, katto_y.call(0.0), pz),
				Vector3(-px, katto_y.call(px), pz)]
			for k in ps.size():
				ps[k].z += sz * 0.02
			paadyt.taso(ps, Vector3(0, 0, sz), Vector3.RIGHT, Vector3.UP, Vector3(-px, wall_h, pz), Color(0.36, 0.27, 0.17, 0.15), 0.13, 0.8)
	for sx: float in [-1.0, 1.0]:  # räystäs- ja otsalaudat
		paadyt.laatikko(Vector3(sx * (lev2 - 0.02), wall_h - 0.045, ter / 2.0), Vector3(0.03, 0.1, pit2), Color(0.4, 0.31, 0.2), 0.8)
		for ez: float in [ter / 2.0 - pit2 / 2.0, ter / 2.0 + pit2 / 2.0]:
			paadyt.palkki(Vector3(0, wall_h + rise - 0.07, ez), Vector3(sx * lev2, wall_h - 0.07, ez), 0.03, 0.13, Vector3(sx * rise, lev2, 0).normalized(), Color(0.4, 0.31, 0.2), 0.8)
	_sauna_roof.append(paadyt.valmis(sauna))
	B.mesh(sauna, B.boxm(Vector3(w + 0.4, 0.16, 0.16)), Vector3(0, wall_h - 0.06, fz + ter + 0.1), log_col.darkened(0.15))  # päätyorsi
	for sx in [-1.0, 1.0]:
		B.mesh(sauna, B.boxm(Vector3(0.14, 0.14, ter + 0.2)), Vector3(sx * w / 2.0, wall_h - 0.06, fz + ter / 2.0), log_col.darkened(0.15))
	# Räppänä takaseinässä ja lautaovi (saranat oviaukon +X-reunassa), saunaovi.gd. Pieni ikkuna paljun puoleisessa sivuseinässä.
	rappana = Saunaovi.rappana(sauna, Transform3D(Basis(Vector3.UP, PI), Vector3(RAPPANA.x, RAPPANA.y, -fz - Hirsi.R)))
	ovi = Saunaovi.ovi(sauna, Vector3(dx + dw / 2.0 - Saunaovi.PIELI, 0, fz + 0.125), dw, 1.75)
	_sauna_door = ovi.sarana
	B.mesh(sauna, B.boxm(Vector3(0.04, 0.52, 0.62)), Vector3(-w / 2.0 - 0.1, 1.25, -0.3), Color(0.3, 0.22, 0.14))  # karmi
	B.mesh(sauna, B.boxm(Vector3(0.03, 0.4, 0.5)), Vector3(-w / 2.0 - 0.12, 1.25, -0.3), Ikkunat.julkilasi(0.5))
	# Sisäpuolelta: nokinen puite, päivänvaloa hohtava lasi ja ristipuitteet (aukkoa ei ole leikattu hirsiin).
	var ix := -w / 2.0 + 0.105
	var lasi := B.mesh(sauna, B.boxm(Vector3(0.012, 0.36, 0.46)), Vector3(ix, 1.25, -0.3), Color.WHITE)
	lasi.material_override = B.unshaded(Color(0.72, 0.82, 0.9))
	var puite := Color(0.16, 0.13, 0.11)
	for sz in [-1.0, 1.0]:
		B.mesh(sauna, B.boxm(Vector3(0.03, 0.46, 0.05)), Vector3(ix + 0.004, 1.25, -0.3 + sz * 0.255), puite)
		B.mesh(sauna, B.boxm(Vector3(0.03, 0.05, 0.56)), Vector3(ix + 0.004, 1.25 + sz * 0.205, -0.3), puite)
	B.mesh(sauna, B.boxm(Vector3(0.02, 0.36, 0.018)), Vector3(ix + 0.004, 1.25, -0.3), puite)
	B.mesh(sauna, B.boxm(Vector3(0.02, 0.018, 0.46)), Vector3(ix + 0.004, 1.25, -0.3), puite)
	# Kivijalka, lattia ja terassin lankkukansi (kiinteä, ettei kävellä maata pitkin kannen alla), tolpat ja
	# rinteen puolelle umpinainen lautahame. Portaat terassilta pihalle paljun puolelle (-X).
	var low := minf(minf(gnd.call(-w / 2.0, fz + ter), gnd.call(w / 2.0, fz + ter)), gnd.call(0.0, d / 2.0)) - 0.3
	B.mesh(sauna, B.boxm(Vector3(w + 0.1, -low, d + 0.1)), Vector3(0, low / 2.0, 0), Color(0.36, 0.35, 0.33, B.PINTA_BETONI))
	B.mesh(sauna, B.boxm(Vector3(w - 0.1, 0.06, d - 0.1)), Vector3(0, 0.06, 0), Color(0.3, 0.24, 0.17))
	sauna.add_child(B.box_shape(Vector3(w, 0.4 - low, d), Vector3(0, (low + 0.09) / 2.0 - 0.15, 0)))
	var deck_z := fz + ter / 2.0 + 0.05
	for k in int(ter / 0.15):
		B.mesh(sauna, B.boxm(Vector3(w + 0.3, 0.05, 0.13)), Vector3(0, 0.13, fz + 0.12 + k * 0.15), board.darkened(0.06 * (k % 3)))
	sauna.add_child(B.box_shape(Vector3(w + 0.3, 0.15 - low, ter + 0.1), Vector3(0, (0.15 + low) / 2.0, deck_z)))
	var skirt := board.darkened(0.4)
	B.mesh(sauna, B.boxm(Vector3(w + 0.3, 0.1 - low, 0.04)), Vector3(0, (0.1 + low) / 2.0, fz + ter + 0.08), skirt)
	for sx in [-1.0, 1.0]:
		B.mesh(sauna, B.boxm(Vector3(0.04, 0.1 - low, ter + 0.1)), Vector3(sx * (w / 2.0 + 0.15), (0.1 + low) / 2.0, deck_z), skirt)
		B.mesh(sauna, B.cyl(0.08, 0.08, wall_h, 8), Vector3(sx * w / 2.0, wall_h / 2.0, fz + ter), Color(log_col, B.PINTA_PUU))
		sauna.add_child(B.box_shape(Vector3(0.18, wall_h, 0.18), Vector3(sx * w / 2.0, wall_h / 2.0, fz + ter)))
	B.mesh(sauna, B.boxm(Vector3(w + 0.38, 0.06, 0.1)), Vector3(0, 0.15, fz + ter + 0.08), board.darkened(0.3))  # otsalauta
	var stx := -w / 2.0 - 0.17
	var stz := fz + 0.75
	var foot := minf(gnd.call(stx - 1.0, stz), 0.0)
	var steps := maxi(2, ceili((0.15 - foot) / 0.2))
	var step_h := (0.15 - foot) / steps
	_sauna_portaat = Vector2(steps * 0.3, step_h * steps)
	for i in steps:
		var sy := 0.15 - (i + 0.5) * step_h
		B.mesh(sauna, B.boxm(Vector3(0.3, step_h, 1.1)), Vector3(stx - 0.15 - i * 0.3, sy, stz), board.darkened(0.08 * (i % 2)))
		B.mesh(sauna, B.boxm(Vector3(0.3, sy - foot + step_h / 2.0, 0.05)), Vector3(stx - 0.15 - i * 0.3, (sy + step_h / 2.0 + foot) / 2.0, stz - 0.55),
			skirt)
	# Portaiden päällä näkymätön luiska (CharacterBody ei nouse askelmia, ks. kuisti), alapää maan alla.
	var ramp_rise := 0.15 - foot + 0.4
	var run := maxf(2.0, ramp_rise * 1.6)
	var ramp := B.box_shape(Vector3(Vector2(run, ramp_rise).length(), 0.1, 1.1), Vector3.ZERO)
	ramp.transform = Transform3D(Basis(Vector3.BACK, atan2(ramp_rise, run)), Vector3(stx - run / 2.0, 0.15 - ramp_rise / 2.0 - 0.05, stz))
	sauna.add_child(ramp)
	# Terassin penkki saunan seinustalla, jakkara ja saavit (kuten kuvassa).
	B.mesh(sauna, B.boxm(Vector3(1.3, 0.06, 0.4)), Vector3(0.85, 0.55, fz + 0.35), board)
	for bx in [0.35, 1.35]:
		B.mesh(sauna, B.boxm(Vector3(0.06, 0.42, 0.34)), Vector3(bx, 0.36, fz + 0.35), board.darkened(0.2))
	var jakkara := Pihatyokalut.polkky(0.42, 0.17, 0.18, 6, 0.0, 0.8)
	jakkara.position = Vector3(-1.1, 0.15, fz + ter - 0.5)
	sauna.add_child(jakkara)
	B.mesh(sauna, B.cyl(0.28, 0.3, 0.4, 16), Vector3(1.3, 0.35, fz + ter - 0.45), Color(0.34, 0.24, 0.15))
	B.mesh(sauna, B.cyl(0.2, 0.22, 0.35, 12), Vector3(0.65, 0.32, fz + ter - 0.35), Color(0.3, 0.22, 0.14))
	MokkiUlko.puuksi(sauna)  # terassi, portaat, penkki, orret ja karmit yhdeksi verkoksi
	# Sisätila: lauteet takaseinällä, kiviröykkiökiuas oven vieressä pesä sisäänpäin, kiulu ja kauha.
	_build_lauteet(sauna)
	var kl: Vector3 = SAUNA_LOCAL - SAUNA_C
	_kiuas_runko = Kiuas.rakenna(sauna, Vector3(kl.x, 0.09, kl.z))  # lattian pinnalla
	_kiuas_kivet = Node3D.new()
	_kiuas_kivet.name = "KiukaanKivet"
	_kiuas_runko.add_child(_kiuas_kivet)
	kiuas_piirra()
	_sauna_fire = _make_fire(sauna, Vector3(kl.x - 0.05, 0.11, kl.z), 0.55)  # pesässä kivien alla
	(_sauna_fire.get_node("Glow") as OmniLight3D).shadow_enabled = true  # valo pesän suusta, ei seinän läpi pihalle (V-651)
	# Varjot päällä hirret ja lattia pitävät hehkun saunassa (V-839: valo paistoi seinien läpi terassin rakoihin). Valo on
	# pesän suun edessä: pesän sisältä kiukaan kivet varjostaisivat koko huoneen. Liekit eivät varjosta omaa valoaan.
	var hehku: OmniLight3D = _sauna_fire.get_node("Glow")
	hehku.position = HEHKU_SUULLA
	hehku.shadow_enabled = true
	for fl in _sauna_fire.get_children():
		if fl is MeshInstance3D:
			(fl as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Kiulu: kimpiastia (16 kimpeä), kaksi vannetta ja korvakimpi; kiuaspelissä se on kuvassa lähellä.
	B.mesh(sauna, B.cyl(0.13, 0.1, 0.24, 16), SAUNA_KIULU, Color(0.55, 0.4, 0.25))
	for vy: float in [-0.075, 0.055]:
		var vr := lerpf(0.1, 0.13, (vy + 0.12) / 0.24) + 0.002
		B.mesh(sauna, B.cyl(vr + 0.001, vr - 0.001, 0.016, 16), SAUNA_KIULU + Vector3(0, vy, 0), Color(0.2, 0.17, 0.15))
	B.mesh(sauna, B.boxm(Vector3(0.036, 0.09, 0.014)), SAUNA_KIULU + Vector3(0, 0.16, -0.122), Color(0.5, 0.36, 0.22))  # korvakimpi
	B.mesh(sauna, B.cyl(0.118, 0.118, 0.01, 16), SAUNA_KIULU + Vector3(0, 0.1, 0), Color(0.3, 0.38, 0.42))  # vesi
	# Nokinen sisäkatto ylimmän hirren laella (hirren laki 1,93): seinän ja katon väliin ei jää rakoa, josta taivas näkyy sisään.
	_sauna_roof.append(B.mesh(sauna, B.boxm(Vector3(w + 0.1, 0.03, d + 0.1)), Vector3(0, 1.94, 0), Color(0.09, 0.08, 0.07)))
	# Savusaunan savu: lämmittäessä paksua savua ovesta ja räppänästä, tuulettuessa ohenee.
	# Katto on ehjä: räppänän savu kiertää takaräystään ja oven savu kulkee terassin katon alta päädystä ulos.
	_sauna_smoke_fx = _smoke_fx(Vector3(RAPPANA.x, RAPPANA.y, -fz - Hirsi.R - 0.12))
	_sauna_smoke_fx.direction = Vector3(0.1, 0.1, -1)
	_sauna_smoke_fx.initial_velocity_min = 0.5
	_sauna_smoke_fx.initial_velocity_max = 0.85
	_sauna_smoke_fx.gravity = Vector3(0.1, 0.5, 0.05)
	sauna.add_child(_sauna_smoke_fx)
	_sauna_ovisavu = _smoke_fx(Vector3(dx, 1.58, fz + 0.25))
	_sauna_ovisavu.direction = Vector3(0, 0.12, 1)
	_sauna_ovisavu.spread = 9.0
	_sauna_ovisavu.lifetime = 4.6
	_sauna_ovisavu.initial_velocity_min = 0.6
	_sauna_ovisavu.initial_velocity_max = 0.85
	_sauna_ovisavu.gravity = Vector3(0.03, 0.05, 0)
	_sauna_ovisavu.scale_amount_min = 0.5
	sauna.add_child(_sauna_ovisavu)
	# Ampiaispesä terassin katon alla järvenpuoleisessa kulmassa (Santun homma: ampiais_game.gd). Näkyy vain homman päivänä.
	wasp_nest = Node3D.new()
	wasp_nest.position = WASP_NEST_LOCAL - SAUNA_C
	wasp_nest.visible = false
	sauna.add_child(wasp_nest)
	make_wasp_nest(wasp_nest)
	# Rannan kivikasa (kiuaskivet) ja korjaamattoman saunan vino ovi.
	var pile := Node3D.new()
	pile.name = "Kiuaskivet"
	pile.position = Vector3(KIVI_LOCAL.x, kivimaa(KIVI_LOCAL.x, KIVI_LOCAL.z), KIVI_LOCAL.z)  # hiekkalaikun pinnalle
	pile.set_meta("ground", true)  # korkeus on jo oikea: _rakennus_loppuun ei nosta
	add_child(pile)
	# Keko veden pyöristämiä luonnonkiviä (tummaa diabaasia ja peridotiittia, seassa harmaata graniittia ja muutama liuskelaatta),
	# isoimmat pohjalla. Kiinteä siemen: sama keko joka kerta. Vieressä sinkkisanko, johon kiuaskivet kerätään (kivet_game.gd).
	Kiuaskivi.kasa(pile)
	_kivisanko = Kiuaskivi.sanko(false)
	_kivisanko.name = "Kivisanko"
	_kivisanko.position = Vector3(KIVISANKO_LOCAL.x, kivimaa(KIVISANKO_LOCAL.x, KIVISANKO_LOCAL.z), KIVISANKO_LOCAL.z)
	_kivisanko.set_meta("ground", true)
	_kivisanko.rotation.y = PI
	add_child(_kivisanko)
	set_kivisanko(_kivisanko_tila)
	set_sauna_fixed(sauna_fixed)


## Maan pinta rannan kivikasan hiekkalaikulla (mökin kehys): yhteisessä maailmassa hiekan pinta (maasto + HIEKKA_NOSTO, vaala.gd
## _build_mokki_yard), muuten h. Kasa, rannan sanko ja keruupelin kivet (kivet_game.gd ground_y) ovat tällä pinnalla.
func kivimaa(x: float, z: float) -> float:
	return seat_ground(x, z)


## Rannan kivisanko: tila = (isot, pienet) sankoon jo kerätyt kiuaskivet; x < 0 = sanko ei ole rannalla (kivet on haettu tai
## saunaa ei korjata). main.gd _saunakorjaus_logic pitää tilan ajan tasalla.
func set_kivisanko(tila: Vector2i) -> void:
	_kivisanko_tila = tila
	if _kivisanko == null:
		return
	_kivisanko.visible = tila.x >= 0 and not _kivisanko_piilossa
	var kivet := _kivisanko.get_node_or_null("Kivet") as Node3D
	if kivet == null:
		kivet = Node3D.new()
		kivet.name = "Kivet"
		_kivisanko.add_child(kivet)
	if kivet.get_meta("tila", Vector2i(-9, -9)) != tila:
		kivet.set_meta("tila", tila)
		for c in kivet.get_children():
			c.free()
		if tila.x >= 0:
			Kiuaskivi.sangon_kivet(kivet, tila.x, tila.y)


## Kiukaan vaihdettavat kivet tilan mukaan: rapautuneet, kunnes ne on vaihdettu (kiuas_game.gd) tai savusauna on korjattu. Kun
## vaihto on kesken, uudet kivet odottavat alalauteella ja murskasanko lattialla.
func kiuas_piirra() -> void:
	if _kiuas_kivet == null:
		return
	var tila: Array = kiuas if kiuas.size() == Kiuas.PAIKKOJA else (Kiuas.tila_valmis() if sauna_fixed else Kiuas.tila_alku())
	Kiuas.kivet(_kiuas_kivet, tila, kiuas.size() == Kiuas.PAIKKOJA and not Kiuas.valmis(kiuas))
	_kiuas_kivet.visible = not _kiuas_piilossa


## Kiuaspelin ajaksi nämä kivet piiloon (pelillä on omansa samoissa paikoissa).
func kiuas_piiloon(piiloon: bool) -> void:
	_kiuas_piilossa = piiloon
	kiuas_piirra()


## Kiukaan kehys (kiuas.gd) mökin kehyksessä: kiuas_game.gd asettuu tähän.
func kiukaan_kehys() -> Transform3D:
	return transform.affine_inverse() * _kiuas_runko.global_transform if _kiuas_runko.is_inside_tree() else Transform3D(Basis.IDENTITY,
		SAUNA_LOCAL + Vector3(0, _sauna_body.position.y + 0.09, 0))


## Keruupelin ajaksi pihan sanko piiloon (pelillä on oma sankonsa samassa paikassa).
func kivisanko_piiloon(piiloon: bool) -> void:
	_kivisanko_piilossa = piiloon
	set_kivisanko(_kivisanko_tila)


## Savusaunan lauteet (rungon kehys): 50 x 150 -lankut pitkittäin kolmessa jänteessä poikkipuiden päällä, kuten itse tehdyissä
## lauteissa (K-Rauta: lankut kulkevat edestä katsoen pitkittäin, ja kuusi kestää kosteutta parhaiten). Ylälauteen pinta ja
## ulkomitat ovat samat kuin ennen (istujat: cutscene.gd). Keskijänteen kolme etummaista lankkua piirtää lauteet_laudat
## tilan mukaan: lahot, kunnes ne on vaihdettu (lauteet_game.gd) tai savusauna on korjattu.
const LAUDE_PINTA := 1.035  # ylälauteen yläpinta
const LAUDE_ETU := -0.375  # ylälauteen etureuna (z)
const LAUDE_JAKO := 0.16
const LAUDE_LANKKU := Vector3(1.04, 0.045, 0.148)
const LAUDE_KESKI := -0.175  # korjattavan jänteen keskikohta (x): sivussa kiukaasta, ovea vastapäätä
## Jänteet [keskikohta x, lankun pituus]: poikkipuut x = -1,54, -0,70, 0,35 ja 1,54.
const LAUDE_JANTEET := [[-1.1375, 0.865], [LAUDE_KESKI, 1.04], [0.9625, 1.215]]
const LAUDE_NAULA_X := 0.49  # lankun pään naula jatkoskohdan poikkipuuhun
const LAUDE_ALA := 0.53  # alalauteen yläpinta
const LAUDE_VANHA := Color(0.44, 0.34, 0.23)
const LAUDE_UUSI := Color(0.88, 0.76, 0.54)
const LAUDE_LAHO := Color(0.27, 0.23, 0.19)
var _kivisanko: Node3D
var _kivisanko_tila := Vector2i(-1, 0)
var _kivisanko_piilossa := false
var _kiuas_runko: Node3D  # savusaunan kiuas (kiuas.gd), kehys = kiukaan kehys
var _kiuas_kivet: Node3D
var _kiuas_piilossa := false
## Kiukaan vaihdettavien kivien tila (kiuas.gd: paikan kivi VANHA / TYHJA / uuden kiven numero); tyhjä = sauna_fixed ratkaisee.
var kiuas: Array = []
var sauna_patch: Node3D  # korjattavat lankut pelin kehyksessä (lauteet_game.gd)
var lauteet: Array = []  # niiden tila (lauteet_game.gd state); tyhjä = sauna_fixed ratkaisee


func _build_lauteet(sauna: Node3D) -> void:
	var runko := LAUDE_VANHA.darkened(0.4)
	var osat := Node3D.new()
	osat.name = "Lauteet"
	sauna.add_child(osat)
	for jn in LAUDE_JANTEET.size():
		var jx: float = LAUDE_JANTEET[jn][0]
		var pit: float = LAUDE_JANTEET[jn][1]
		for j in 6:
			if jn == 1 and j < 3:
				continue  # korjattavat: sauna_patch
			_laudelankku(osat, Vector3(jx, LAUDE_PINTA - LAUDE_LANKKU.y / 2.0, LAUDE_ETU - LAUDE_LANKKU.z / 2.0 - j * LAUDE_JAKO),
				Vector3(pit, LAUDE_LANKKU.y, LAUDE_LANKKU.z), jn * 7 + j + 10)
		for j in 2:  # alalaude: kaksi leveämpää lankkua
			_laudelankku(osat, Vector3(jx, LAUDE_ALA - 0.0225, -0.25 + j * 0.2), Vector3(pit, 0.045, 0.19), 40 + jn * 3 + j)
	var ky := LAUDE_PINTA - LAUDE_LANKKU.y  # poikkipuiden yläpinta
	var lattia := 0.09
	for bx: float in [-1.54, -0.7, 0.35, 1.54]:
		var lev := 0.12 if absf(bx) < 1.0 else 0.07  # jatkoskohdassa leveämpi: kummankin lankun pää saa tuen ja naulan
		B.mesh(osat, B.boxm(Vector3(lev, 0.095, 0.95)), Vector3(bx, ky - 0.0475, LAUDE_ETU - 0.475), runko)  # ylälauteen poikkipuu
		for bz: float in [LAUDE_ETU - 0.045, LAUDE_ETU - 0.9]:
			B.mesh(osat, B.boxm(Vector3(0.07, ky - 0.095 - lattia, 0.07)), Vector3(bx, (ky - 0.095 + lattia) / 2.0, bz), runko)  # tolppa lattiasta
		var ay := LAUDE_ALA - 0.045
		B.mesh(osat, B.boxm(Vector3(0.07, 0.07, 0.47)), Vector3(bx, ay - 0.035, -0.185), runko.lightened(0.04))  # alalauteen poikkipuu ylätolppaan
		B.mesh(osat, B.boxm(Vector3(0.07, ay - 0.07 - lattia, 0.07)), Vector3(bx, (ay - 0.07 + lattia) / 2.0, 0.0), runko)
	for m in osat.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).visibility_range_end == 0.0:
			(m as MeshInstance3D).visibility_range_end = 30.0  # sisätilan osat pois kaukaa (pikkuosat jo 8 m:stä, _laudelankku)
	sauna_patch = Node3D.new()
	sauna_patch.name = "LaudePaikka"
	# Pelin kehys (lauteet_game.gd): origo etummaisen lankun keskellä 31 mm pinnan alla, +Z takaseinään päin.
	sauna_patch.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(LAUDE_KESKI, LAUDE_PINTA - 0.031, LAUDE_ETU - LAUDE_LANKKU.z / 2.0))
	sauna.add_child(sauna_patch)


## Vanha, kulunut laudelankku: tummemmat viisteet, pari syytä ja ruostuneet naulankannat päissä.
static func _laudelankku(parent: Node3D, pos: Vector3, size: Vector3, siemen: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 131 + 5
	var col := LAUDE_VANHA.darkened(rng.randf_range(0.0, 0.16))
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	B.mesh(p, B.boxm(size), Vector3.ZERO, col)
	var pikku: Array = []
	for side in [-1.0, 1.0]:
		pikku.append(B.mesh(p, B.boxm(Vector3(size.x, size.y * 0.7, 0.012)), Vector3(0, 0.002, side * (size.z / 2.0 - 0.004)), col.darkened(0.22)))
	for k in 2:
		var ln := size.x * rng.randf_range(0.4, 0.85)
		pikku.append(B.mesh(p, B.boxm(Vector3(ln, 0.001, rng.randf_range(0.003, 0.006))), Vector3(rng.randf_range(-(size.x - ln) / 2.0, (size.x - ln) / 2.0),
			size.y / 2.0 + 0.0005, rng.randf_range(-size.z / 2.0 + 0.025, size.z / 2.0 - 0.025)), col.darkened(rng.randf_range(0.15, 0.25))))
	for sx in [-1.0, 1.0]:
		pikku.append(B.mesh(p, B.cyl(0.006, 0.006, 0.002, 8), Vector3(sx * (size.x / 2.0 - 0.03), size.y / 2.0 + 0.0005, rng.randf_range(-0.03, 0.03)),
			Color(0.16, 0.12, 0.1)))
	for m in pikku:
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(m as GeometryInstance3D).visibility_range_end = 8.0  # syyt ja naulankannat näkyvät vain saunan sisältä
	return p


## Lauteiden korjattavat lankut pelin kehykseen (sauna_patch): tilan st mukaan (lauteet_game.gd: laho / tyhja / uusi / valmis,
## pry, nails, bent). Tyhjä st = kaikki lahoja tai, kun korjattu, uusia naulattuina.
static func lauteet_laudat(parent: Node3D, st: Array, korjattu: bool) -> void:
	for c in parent.get_children():
		c.free()
	for i in 3:
		var sl: Dictionary = st[i] if i < st.size() else {"s": "valmis" if korjattu else "laho", "pry": 0, "nails": [1.0, 1.0], "bent": [false, false]}
		var at := Vector3(0, 0.031 - LAUDE_LANKKU.y / 2.0, i * LAUDE_JAKO)
		match sl.s:
			"laho":
				laho_lankku(parent, at, i, sl.pry)
			"tyhja":
				pass  # aukko: poikkipuut ja lattia näkyvät
			_:
				deck_plank(parent, at, LAUDE_UUSI.darkened(0.03 * i), 200 + i, LAUDE_LANKKU)
				for k in 2:
					var nail := Node3D.new()
					nail.position = Vector3((-1 if k == 0 else 1) * LAUDE_NAULA_X, 0.031, i * LAUDE_JAKO)
					parent.add_child(nail)
					var up: float = (1.0 - sl.nails[k]) * 0.1  # laituri_game.gd NAULA_H
					if sl.bent[k]:
						nail.rotation.z = 1.1 * (-1 if k == 0 else 1)
					B.mesh(nail, B.cyl(0.0045, 0.0045, up + 0.002, 8), Vector3(0, up / 2.0, 0), Color(0.62, 0.62, 0.64))
					B.mesh(nail, B.cyl(0.013, 0.012, 0.004, 14), Vector3(0, up + 0.002, 0), Color(0.72, 0.72, 0.74))


## Laho laudelankku: nokinen ja tummunut, halkeamia, pehmenneitä kohtia ja tikkuja. Keskimmäinen (i = 1) on katkennut ja
## notkolla. pry (0–3) = sorkkaraudan vääntöjä: etureuna (pelaajan puoli, -Z) nousee.
static func laho_lankku(parent: Node3D, at: Vector3, i: int, pry: int) -> Node3D:
	var s := LAUDE_LANKKU
	var p := Node3D.new()
	p.position = at + Vector3(0, 0.012 * pry, 0)
	p.rotation.x = 0.1 * pry
	parent.add_child(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = 991 + i * 17
	var musta := Color(0.09, 0.08, 0.07)
	var pinta := s.y / 2.0 + 0.001
	if i == 1:
		for sx in [-1.0, 1.0]:
			var puoli := deck_plank(p, Vector3(sx * s.x / 4.0, -0.006, 0), LAUDE_LAHO.lightened(0.03), 110 + int(sx), Vector3(s.x / 2.0 - 0.006, s.y, s.z))
			puoli.rotation.z = sx * 0.026
		for k in 7:  # katkeamakohdan tikut
			var t := B.mesh(p, B.boxm(Vector3(rng.randf_range(0.02, 0.05), 0.004, 0.006)), Vector3(rng.randf_range(-0.012, 0.012), -0.012 + rng.randf_range(-0.012, 0.012),
				-s.z / 2.0 + 0.012 + k * 0.02), Color(0.5, 0.42, 0.3).darkened(rng.randf_range(0.0, 0.3)))
			t.rotation = Vector3(0, rng.randf_range(-0.4, 0.4), rng.randf_range(-0.5, 0.5))
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		deck_plank(p, Vector3.ZERO, LAUDE_LAHO, 100 + i, s)
		for k in 2 + i:  # pitkittäiset halkeamat
			var ln := rng.randf_range(0.2, 0.5)
			var hk := B.mesh(p, B.boxm(Vector3(ln, 0.003, rng.randf_range(0.004, 0.008))), Vector3(rng.randf_range(-0.25, 0.25), pinta,
				rng.randf_range(-0.045, 0.045)), musta)
			hk.rotation.y = rng.randf_range(-0.04, 0.04)
			hk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:  # vaalea home pehmenneen puun pinnassa
		var hm := B.mesh(p, B.cyl(0.02, 0.02, 0.0016, 9), Vector3(-0.33 + k * 0.3 + rng.randf_range(-0.06, 0.06), pinta - (0.006 if i == 1 else 0.0),
			rng.randf_range(-0.04, 0.04)), Color(0.6, 0.59, 0.5).darkened(rng.randf_range(0.0, 0.2)))
		hm.scale = Vector3(rng.randf_range(1.0, 2.4), 1.0, rng.randf_range(0.6, 1.2))
		hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:  # irronneet tikut pystyssä
		var tk := B.mesh(p, B.boxm(Vector3(rng.randf_range(0.03, 0.07), 0.003, 0.005)), Vector3(rng.randf_range(-0.45, 0.45), pinta + 0.004 - (0.006 if i == 1 else 0.0),
			rng.randf_range(-0.05, 0.05)), Color(0.42, 0.35, 0.26).darkened(rng.randf_range(0.0, 0.3)))
		tk.rotation = Vector3(0, rng.randf_range(-0.2, 0.2), rng.randf_range(0.1, 0.35) * (1.0 if k % 2 == 0 else -1.0))
		tk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 4:  # pehmenneet, tummat kohdat
		var lp := B.mesh(p, B.cyl(0.03, 0.03, 0.002, 10), Vector3(-0.4 + k * 0.26 + rng.randf_range(-0.05, 0.05), pinta - 0.0005 - (0.006 if i == 1 else 0.0),
			rng.randf_range(-0.03, 0.03)), musta.lightened(0.05))
		lp.scale = Vector3(rng.randf_range(1.2, 2.2), 1.0, rng.randf_range(0.7, 1.3))
		lp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Korjattavat laudelankut näkyviin tämänhetkisen tilan mukaan.
func lauteet_piirra() -> void:
	if sauna_patch != null:
		lauteet_laudat(sauna_patch, lauteet, sauna_fixed)


# --- Pihan nuotio ---------------------------------------------------------------

## Kaivonrengasnuotio (NUOTIO_LOCAL, malli kaivonrengas.gd): syli halkoja pinosta (main.gd _nuotio_logic) antaa NUOTIO_SYLI s paloaikaa, enintään
## NUOTIO_MAX. Palaessa liekit, hehku, savu ja rätinä; hiipuessa liekit pienenevät ja halot hiiltyvät. Tallentuu
## päivän tilanteeseen (main.gd _tilanne_nyt).
const NUOTIO_SYLI := 300.0
const NUOTIO_MAX := 900.0
var nuotio_aika := 0.0  # paloaikaa jäljellä (s)
var _nuotio: Node3D
var _nuotio_fire: Node3D
var nuotio_teho := 2.4  # tulen valon voimakkuus; main.gd laskee sitä päivänvalossa
var _nuotio_savu: CPUParticles3D
var _nuotio_halot: Array[MeshInstance3D] = []
var _nuotio_snd: AudioStreamPlayer3D


func _build_nuotio() -> void:
	_nuotio = Node3D.new()
	_nuotio.name = "Nuotio"
	_nuotio.position = NUOTIO_LOCAL
	add_child(_nuotio)
	var maa0 := seat_ground(NUOTIO_LOCAL.x, NUOTIO_LOCAL.z)
	var g := Node3D.new()  # hiekan pinta on 5 cm h:n yllä (seat_ground)
	g.position.y = maa0 - h(NUOTIO_LOCAL.x, NUOTIO_LOCAL.z)
	_nuotio.add_child(g)
	Kaivonrengas.sora(g, func(x: float, z: float) -> float: return seat_ground(NUOTIO_LOCAL.x + x, NUOTIO_LOCAL.z + z) - maa0)
	Kaivonrengas.rakenna(g, NUOTIO_PUTKI)
	_nuotio_halot = Kaivonrengas.halot(g)
	_nuotio_fire = Node3D.new()
	_nuotio_fire.position.y = Kaivonrengas.TUHKA
	_nuotio_fire.visible = false
	g.add_child(_nuotio_fire)
	for k in 9:  # hiillos halkojen juurella
		var a := TAU * k / 9.0
		B.mesh(_nuotio_fire, B.sphere(0.035, 8), Vector3(cos(a) * 0.15, 0.012, sin(a) * 0.15), Color.WHITE) \
			.material_override = B.unshaded(Color(1.6, 0.42 + (k % 3) * 0.14, 0.08))
	Tuli.liekit(_nuotio_fire, 1.7, 0.08)
	_nuotio_savu = _nuotio_fire.get_node("Savu")
	_nuotio_savu.emitting = false
	(_nuotio_fire.get_node("Hehku") as OmniLight3D).omni_range = 8.0


func nuotio_palaa() -> bool:
	return nuotio_aika > 0.0


## Syli halkoja nuotioon (main.gd): true = syttyi nyt (oli sammunut).
func nuotio_lisaa() -> bool:
	var syttyi := nuotio_aika <= 0.0
	nuotio_aika = minf(nuotio_aika + NUOTIO_SYLI, NUOTIO_MAX)
	_nuotio_paivita()
	return syttyi


func _nuotio_paivita() -> void:
	if _nuotio == null:
		return
	var on := nuotio_aika > 0.0
	_nuotio_fire.visible = on
	_nuotio_savu.emitting = on
	# Halot: määrä paloajan mukaan, hiiltyvät (tummuvat) kun aikaa on vähän.
	var n := clampi(ceili(nuotio_aika / NUOTIO_MAX * 5.0), 0, 5)
	for k in _nuotio_halot.size():
		_nuotio_halot[k].visible = k < maxi(n, 2 if on else 0)
	if on and _nuotio_snd == null:
		_nuotio_snd = Sfx.loop_on(_nuotio, "nuotio", -4.0)
	elif not on and _nuotio_snd != null:
		_nuotio_snd.queue_free()
		_nuotio_snd = null


func _nuotio_tick(delta: float) -> void:
	if nuotio_aika <= 0.0:
		return
	nuotio_aika = maxf(nuotio_aika - delta, 0.0)
	if nuotio_aika <= 0.0 or Engine.get_process_frames() % 30 == 0:
		_nuotio_paivita()
	# Hiipuva tuli: viimeisellä minuutilla liekit pienenevät.
	_nuotio_fire.scale = Vector3.ONE * clampf(0.35 + nuotio_aika / 60.0 * 0.65, 0.35, 1.0)


func _make_fire(parent: Node3D, pos: Vector3, sz: float) -> Node3D:
	var fire := Node3D.new()
	fire.position = pos
	fire.visible = false
	parent.add_child(fire)
	for k in 4:
		var fl := MeshInstance3D.new()
		fl.mesh = B.cyl(0.0, (0.12 - k * 0.02) * sz, (0.4 + k * 0.06) * sz, 6)
		fl.material_override = B.unshaded(Color(1.6, 0.6 + k * 0.1, 0.1))
		fl.position = Vector3(cos(k * 1.6) * 0.08 * sz, 0.15 * sz + k * 0.02, sin(k * 1.6) * 0.08 * sz)
		fl.name = "Flame%d" % k
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fire.add_child(fl)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.55, 0.2)
	glow.light_energy = 2.0
	glow.omni_range = 5.0
	glow.name = "Glow"
	fire.add_child(glow)
	return fire


# --- Puulämmitteinen palju -----------------------------------------------------

func _build_hottub() -> void:
	var tub := StaticBody3D.new()
	tub.position = TUB_LOCAL
	add_child(tub)
	tub.add_child(B.capsule_shape(0.95, 0.9))
	tub.add_child(B.box_shape(Vector3(0.5, 1.3, 0.5), Palju.KAMIINA + Vector3(0, 0.65, 0)))
	palju = Palju.new()
	tub.add_child(palju)
	palju.paivita(palju_level, palju_dirt)
	_palju_hoyry = Palju.hoyrya(palju)
	_palju_hoyry.position.y = Palju.VESI_YLA
	_palju_hoyry.visible = false
	_tub_fire = _make_fire(tub, Palju.KAMIINA + Vector3(0.05, 0.16, 0.05), 0.6)


# --- Piha: tikkataulu, savustin, Pekan auto --------------------------------------

## Tikkataulun männyn paksu tyvi: sama kaarna kuin metsän rungoissa (forest.gd), ja yläpää kapenee puun oman rungon paksuuteen.
func _taulumannyn_tyvi(puu: Node3D, k: float, siemen: int) -> void:
	var renkaat: Array[Vector2] = [Vector2(-0.35, 0.36 * k), Vector2(0.0, 0.34 * k), Vector2(0.28, 0.29 * k), Vector2(0.8, 0.27 * k), Vector2(1.9, 0.24 * k), Vector2(3.3, 0.17 * k)]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/puut/kaarna_manty.jpg")
	m.albedo_color = Color(0.80, 0.78, 0.76).linear_to_srgb()
	m.roughness = 0.95
	var mi := MeshInstance3D.new()
	mi.mesh = Foliage.runko(renkaat, 12, 4, 1.5, siemen)
	mi.material_override = m
	puu.add_child(mi)


func _build_yard_extras() -> void:
	# Tikkataulu männyn rungossa, kääntyneenä heittopistettä (etelää) kohti.
	var tree := StaticBody3D.new()
	tree.position = DART_TREE
	add_child(tree)
	# Paksu tyvi tikkataululle; männyn latvus ja runko ylempänä metsän mallista (_build_trees).
	_taulumannyn_tyvi(tree, 1.0, 3)
	var board := DartsGame.make_board(tree)  # oikea tikkataulu, etupinta heittopisteelle (-Z)
	board.position = Vector3(0, DART_BOARD_UP, -0.36)
	tree.add_child(B.capsule_shape(0.3, 6.0))
	# Mökkitikka toisessa männyssä: suomalainen vihreä-valkoinen rengastaulu (1–10) naulassa.
	var tree2 := StaticBody3D.new()
	tree2.position = MTIKKA_TREE
	add_child(tree2)
	_taulumannyn_tyvi(tree2, 0.9, 8)
	var mboard := DartsGame.make_mokki_board(tree2)
	mboard.position = Vector3(0, DART_BOARD_UP, -0.32)
	tree2.add_child(B.capsule_shape(0.28, 6.0))
	# Penkit ja nuotiopaikka paljun edessä (kuten kuistilta otetussa kuvassa).
	for bp in [TUB_LOCAL + Vector3(-2.2, 0, -2.4), TUB_LOCAL + Vector3(2.4, 0, -2.4), TUB_LOCAL + Vector3(-2.6, 0, 1.0)]:
		var penkki := Node3D.new()
		penkki.position = bp
		add_child(penkki)
		B.mesh(penkki, B.boxm(Vector3(1.6, 0.08, 0.35)), Vector3(0, 0.42, 0), Color(0.45, 0.34, 0.22))
		for lx in [-0.65, 0.65]:
			B.mesh(penkki, B.boxm(Vector3(0.1, 0.4, 0.3)), Vector3(lx, 0.2, 0), Color(0.38, 0.28, 0.18))
		MokkiUlko.puuksi(penkki)
	_build_nuotio()
	# Santun RC-helikopterin alusta.
	DroneGame.make_pad(self, DRONE_LOCAL, 0.0)
	# Pihatie Pekan autolta pihaan (sora).
	var road_mat := _tiesora()
	var a := Vector2(RIDE_LOCAL.x, RIDE_LOCAL.z)
	var b := Vector2(1.0, -4.5)  # mökin takaseinälle (pysäköinti mökin takana, kuten drone-kuvassa)
	var mi := MeshInstance3D.new()
	if shared != null:
		# Jaetun maailman maastoon sovitettuna (mökin oma h() poikkeaa leivotusta maastosta: sora oli 6 cm maan alla).
		mi.mesh = _strip_mesh(PackedVector2Array([a, b]), 1.75, TIE_NOSTO, true, true)  # rosoinen reuna vie keskimäärin 15 cm
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var n := (b - a).normalized().orthogonal() * 1.6
		var segs := 10
		for s in segs:
			var p0 := a.lerp(b, float(s) / segs)
			var p1 := a.lerp(b, float(s + 1) / segs)
			for v in [p0 + n, p1 + n, p1 - n, p0 + n, p1 - n, p0 - n]:
				st.add_vertex(Vector3(v.x, h(v.x, v.y) + 0.04, v.y))  # maaston myötäinen sora
		mi.mesh = st.commit()
	mi.material_override = road_mat
	mi.set_meta("ground", true)
	add_child(mi)


## Riistapolku: matala metsästyslava puuta vasten ja pieni kyltti, josta löytää paikan syvemmältä metsästä.
func _build_hunt_spot() -> void:
	var wood := Color(0.4, 0.3, 0.2)
	var tree := StaticBody3D.new()
	tree.position = HUNT_LOCAL + Vector3(0.6, 0, -0.4)
	add_child(tree)
	tree.add_child(B.capsule_shape(0.3, 6.5))  # mänty metsän mallista (_build_trees)
	var stand := Node3D.new()
	stand.position = HUNT_LOCAL
	add_child(stand)
	for lx in [-0.5, 0.5]:
		for lz in [-0.4, 0.4]:
			B.mesh(stand, B.cyl(0.04, 0.05, 1.1, 6), Vector3(lx, 0.55, lz), wood)
	B.mesh(stand, B.boxm(Vector3(1.1, 0.08, 0.9)), Vector3(0, 1.1, 0), wood.lightened(0.08))
	var sign := B.sign_pole(self, HUNT_LOCAL + Vector3(1.4, 0, 1.0), 1.5)
	var plate := B.sign_plate(sign, "RIISTAPOLKU", Color(0.32, 0.24, 0.14), Color(0.92, 0.88, 0.78), 0.18, 26,
		Color(0.3, 0.18, 0.1), "funkis", {"laji": Kyltit.PUU, "kuluma": 0.7})
	plate.position.y = 1.5 + float(plate.get_meta("height")) / 2.0  # tolpan päässä: luettava polun kummastakin suunnasta


## Paapelin mopo parkissa (sama malli kuin ajettava, mopo.gd); main.gd piilottaa sen matkan ajaksi.
var mopo_parked: Node3D


func _build_mopo() -> void:
	mopo_parked = Node3D.new()
	mopo_parked.position = MOPO_LOCAL
	mopo_parked.rotation.y = PI * 0.9
	add_child(mopo_parked)
	Mopo.build_model(mopo_parked, "pappa", Mopo.MopoMalli.PUNAINEN, {"tuki": true, "kori": true})


## Viinakätköt: ruosteinen ammuslaatikko puoliksi kivien ja sammalen alla (kuten geokätkö), vieressä kuivunut
## oksa merkkinä. Laatikko jää paikalleen, kun viina on otettu.
func _build_viina_caches() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var pos := viina_positions()
	for i in pos.size():
		if VIINA[i].has("at"):
			continue  # kiinteä kätkö kohteensa mukana (Ranta-Rosvo: _build_rosvo, myös mopomaailmassa)
		_viina_box(pos[i], rng.randf() * TAU, rng)


## Yksi viinakätkö: ruosteinen ammuslaatikko kivien ja sammalen alla, kuivunut oksa merkkinä.
func _viina_box(p: Vector2, yaw: float, rng: RandomNumberGenerator) -> void:
	var rust := Color(0.36, 0.3, 0.18)
	var moss := Color(0.2, 0.24, 0.1)
	var c := Node3D.new()
	c.position = Vector3(p.x, 0, p.y)
	c.rotation.y = yaw
	add_child(c)
	B.mesh(c, B.sphere(0.55, 10), Vector3(0, -0.3, 0), moss)
	B.mesh(c, B.boxm(Vector3(0.36, 0.2, 0.2)), Vector3(0, 0.12, 0), rust)
	B.mesh(c, B.boxm(Vector3(0.38, 0.04, 0.22)), Vector3(0, 0.23, 0), rust.darkened(0.25))
	B.mesh(c, B.boxm(Vector3(0.1, 0.03, 0.04)), Vector3(0, 0.26, 0), rust.darkened(0.45))
	for k in 4:
		var ang := k * TAU / 4.0 + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(0.14, 0.24)
		B.kivi(c, k + 2, r, Vector3(cos(ang) * 0.38, r * 0.4, sin(ang) * 0.3), Vector3.ONE, rng.randf_range(0.36, 0.46), 0.3)
	B.tube(c, Vector3(0.45, 0.0, 0.25), Vector3(0.55, 0.9, 0.35), 0.025, Color(0.5, 0.42, 0.32))


## Pihapingiksen paikka: kaksi isoa puumailaa ja pallo kannon päällä kentän vieressä, keskirajana köysi
## (E: pingistä Santtua vastaan, pingis_game.gd).
func _build_pingis_spot() -> void:
	var t := Node3D.new()
	t.position = PINGIS_LOCAL
	add_child(t)
	var kanto := Pihatyokalut.polkky(0.56, 0.25, 0.28, 5)
	kanto.position.y = -0.05
	t.add_child(kanto)
	# Mailat lappeellaan päällekkäin, varret pölkyn reunan yli (varsi on lapaa paksumpi). Päällimmäinen on Santun.
	var paksuus := PingisPelaaja.LAPA_PAKSUUS
	var omat := []
	for m: Array in [[PingisPelaaja.LAPA_PELAAJA, 25.0], [PingisPelaaja.LAPA_SANTTU, -50.0]]:
		var maila := PingisPelaaja.tee_maila(m[0])
		var kanta := Basis(Vector3.UP, deg_to_rad(m[1])) * Basis(Vector3.RIGHT, -PI / 2.0)  # varsi (-Y) +Z:aan
		maila.transform = Transform3D(kanta, Vector3(0, 0.511 + paksuus * (0.5 + omat.size()), 0) + kanta * Vector3(0, -PingisPelaaja.LAPA_KESKI - 0.055, 0))
		t.add_child(maila)
		omat.append(maila)
	var pallo := B.mesh(t, B.sphere(PingisPelaaja.PALLO_R, 16), Vector3(0.02, 0.511 + paksuus * 2.0 + PingisPelaaja.PALLO_R, -0.03), PingisPelaaja.PALLO_VARI)
	_tyokalut["maila"] = [omat[1], pallo]
	_pingis_mailat = omat + [pallo]
	var kentta := Pingiskentta.new()
	kentta.name = "Pingiskentta"
	kentta.position = PINGIS_KENTTA
	add_child(kentta)


# --- Männyt ympärillä --------------------------------------------------------------

## Isoja mäntyjä pihan reunoilla (ei rakennusten, kulkuväylien eikä laiturin polun päälle): mökki on
## metsän keskellä, joten piha rajautuu tiiviisti puihin joka suunnalta (harva metsä muualla _build_forest()).
## Samat mäntymallit kuin laserkeilatussa metsässä (forest.gd load_list); mukana tikkataulun ja metsästyslavan männyt.
const YARD_PINES := [Vector2(-10.0, 3.0), Vector2(12.0, 2.0), Vector2(-17.0, 10.0), Vector2(14.0, 12.0), Vector2(15.0, 26.0),
	Vector2(-4.0, 28.0), Vector2(-16.0, -6.0), Vector2(17.0, -8.0), Vector2(-19.0, 24.0), Vector2(18.0, 24.0),
	Vector2(2.0, 32.0), Vector2(-13.0, -18.0), Vector2(-6.0, -9.0), Vector2(9.0, -10.0)]


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1762
	var trees: Array = []
	for tp in YARD_PINES:
		trees.append({"pos": Vector3(tp.x, h(tp.x, tp.y), tp.y), "h": rng.randf_range(9.5, 13.5), "sp": Forest.PINE})
		# Rungon törmäys heti (metsän rungot törmäävät vasta kameran lähilohkoissa).
		var body := StaticBody3D.new()
		body.position = Vector3(tp.x, 0, tp.y)
		body.add_child(B.capsule_shape(0.25, 6.0))
		add_child(body)
	var dart := DART_TREE
	trees.append({"pos": Vector3(dart.x, h(dart.x, dart.z), dart.z), "h": 12.0, "sp": Forest.PINE})
	var mt := MTIKKA_TREE  # mökkitikan taulun puu: sama metsän mänty paksun tyven päällä
	trees.append({"pos": Vector3(mt.x, h(mt.x, mt.z), mt.z), "h": 11.0, "sp": Forest.PINE})
	var hunt := HUNT_LOCAL + Vector3(0.6, 0, -0.4)
	trees.append({"pos": Vector3(hunt.x, h(hunt.x, hunt.z), hunt.z), "h": 11.0, "sp": Forest.PINE})
	var f := Forest.new()
	f.name = "PihaMannyt"
	add_child(f)
	f.load_list(trees)
	_forests.append(f)


# --- Santtu, isäntä ------------------------------------------------------------

## Santun ulkonäkö (myös mökin sisällä, mokki_interior.gd).
const SANTTU_LOOK := {
	"kuka": "santtu",  # päähahmo: kasvot, joilla on ilmeet ja puhuva suu (character.gd _kasvot, docs/ilmeet.md)
	"shirt": Color(0.75, 0.55, 0.12), "pants": Color(0.25, 0.24, 0.26), "shoes": Color(0.13, 0.3, 0.14), "shoe": "kumisaapas",
	"hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.3, 0.18), "beard": true, "height": 1.78,
	"belly": 0.35, "bulk": -0.1,
}
## Mökin ulko-ovi länsinurkan lovessa kuistin puolella (paikallinen, oven edessä kannella): E vie sisään
## (main.gd _mokki_logic). PORCH_DIR = ovelta ulospäin kuistille.
const DOOR_LOCAL := Vector3(4.15, 0, 0.7)
const PORCH_DIR := Vector3(0, 0, 1)
## Pesuhuoneen ovi kuistille julkisivussa (paikallinen, oven edessä kannella): sisään pesuhuoneeseen.
const DOOR2_LOCAL := Vector3(-1.3, 0, 2.0)
const COTTAGE_DOOR_SPOT := DOOR_LOCAL  # PA-homma: Santtu tulee ovelle
const MUKI_R := 0.040  # kahvimuki (mokkikoti.gd muki) otteen korkeudella
const MUKI_KORVA := 200.0  # korva pois sormista (astetta mukin akselin ympäri)


func _build_santtu() -> void:
	var look := SANTTU_LOOK
	# Kanto: ensure_built lisää y:hyn h:n, joten korkeuteen lisätään vain istuinmaan ja h:n ero (hiekkapinta on h + HIEKKA_NOSTO)
	var stump_lift := seat_ground(SANTTU_LOCAL.x, SANTTU_LOCAL.z) - h(SANTTU_LOCAL.x, SANTTU_LOCAL.z)
	# Pinta SEAT_OVER_ROOT istujan juuren yllä kuten vieraan kannolla (0,47 m korkeana lantio jäi 4,6 cm pinnan yläpuolelle, #161).
	var s_top := SANTTU_SEAT.y + SEAT_OVER_ROOT
	var kanto := Pihatyokalut.polkky(s_top + 0.05, 0.22, 0.26, 1)  # pihatuoli, tyvi 5 cm maan sisään
	kanto.position = SANTTU_LOCAL + Vector3(0, stump_lift - 0.05, 0)
	add_child(kanto)
	# Vieraan kanto (#161): pinta istujan juuren yllä SEAT_OVER_ROOT, tyvi 5 cm maan sisään (y:hyn lisätään h rakennuksen lopussa).
	var g_top := guest_seat().y + SEAT_OVER_ROOT
	var g_base := seat_ground(GUEST_LOCAL.x, GUEST_LOCAL.z) - 0.05
	var vieraan := Pihatyokalut.polkky(g_top - g_base, 0.22, 0.26, 2)
	vieraan.position = Vector3(GUEST_LOCAL.x, g_base - h(GUEST_LOCAL.x, GUEST_LOCAL.z), GUEST_LOCAL.z)
	add_child(vieraan)
	santtu = Looks.make(self, look)
	santtu.position = santtu_seat()
	santtu.set_meta("ground", true)  # korkeus jo kannon maasta (_build ei lisää maata uudestaan)
	santtu.rotation.y = B.yaw_to(kanto_etu(SANTTU_LOCAL))  # kasvot kohti pihan nuotiopaikkaa
	santtu.play("Sitting_Idle", 0.0)
	# Kahvimuki sylinteriotteessa (Ote: sormet mukin ympärillä, ranne pitää sen pystyssä).
	_mug = Mokkikoti.muki(Color(0.80, 0.22, 0.16), MUKI_KORVA, true)
	Ote.hold(santtu, "_r", _mug, MUKI_R, Vector3(0, 0.045, 0), {"pysty": 1.0})
	puuhat = SanttuPuuhat.new()
	puuhat.mokki = self
	add_child(puuhat)
	_bubble = B.bubble(self, SANTTU_LOCAL + Vector3(0, 1.6, 0), Color.WHITE)
	_bubble.voice = "santtu"  # puheääni (#161, tools/aanet/puheaani.py ryhmä santtu)
	_name_label = B.guide(self, "Santtu, isäntä", SANTTU_LOCAL + Vector3(0, 1.3, 0), 12, Color(1, 0.9, 0.6), true)
	_name_label.no_depth_test = false


# --- Tervahauta (tervahauta_game.gd) -----------------------------------------------------------------

## Haudan paikka: tumma multapohja, vieressä pilkottujen kantojen pino, turvepino, lapio ja kaivettu tervatynnyri sekä
## kyltti. Peli piilottaa terva_props:n ajaksi ja rakentaa saman paikan uudelleen omassa kehyksessään. Poltetun päivän
## jälkeen terva_jaannos (musta, painunut kasa ja täysi tynnyri) on paikalla.
func _build_terva_site() -> void:
	var root := Node3D.new()
	root.name = "TervahautaPaikka"
	root.position = Vector3(TERVA_LOCAL.x, 0.0, TERVA_LOCAL.z)  # rakennuksen lopussa kaikki pihan esineet nostetaan maanpinnalle (h lisätään)
	add_child(root)
	var props := Node3D.new()
	props.name = "Rekvisiitta"
	root.add_child(props)
	terva_props = props
	var wood := Color(0.38, 0.27, 0.17)
	# Pohja maaston mukaan (root nostetaan keskikohdan maanpinnalle, joten korkeus suhteessa siihen).
	var h0 := h(TERVA_LOCAL.x, TERVA_LOCAL.z)
	var gy := func(q: Vector2) -> float: return h(TERVA_LOCAL.x + q.x, TERVA_LOCAL.z + q.y) - h0
	props.add_child(TervahautaGame.ground_disc(1.85, TervahautaGame.POHJA_LIFT, gy, Color(0.2, 0.15, 0.1)))
	props.add_child(TervahautaGame.ground_disc(1.45, TervahautaGame.POHJA_LIFT + 0.015, gy, Color(0.28, 0.22, 0.1)))
	var ty := {"kannot": gy.call(Vector2(-1.76, 0.4)), "turve": gy.call(Vector2(1.7, 1.5)), "lapio": gy.call(Vector2(2.2, 1.3)),
		"tynnyri": gy.call(Vector2(2.15, -0.1)), "kyltti": gy.call(Vector2(-2.4, 2.6))}  # rinteessä jokainen esine omalle maalleen
	for i in 9:  # kantopino: kolme pitkää riviä päällekkäin
		var st: Node3D = TervahautaGame.Pikku.tervaspuu(0.62, 0.094, i)
		st.position = Vector3(-2.0 + (i % 3) * 0.24, ty.kannot + 0.1 + (i / 3) * 0.18, 0.4 + 0.02 * sin(i * 2.4))
		st.rotation_degrees = Vector3(90, 0, 0)
		props.add_child(st)
	for i in 5:  # turvepino
		var tu: Node3D = TervahautaGame.Pikku.turve(Vector3(0.62, 0.105, 0.42), i % 2)
		tu.position = Vector3(1.7 + 0.02 * sin(i * 3.1), ty.turve + 0.06 + i * 0.1, 1.5 + 0.02 * cos(i * 2.3))
		tu.rotation.y = 0.05 * sin(i * 1.9) + PI * (i % 2)
		props.add_child(tu)
	var spade: Node3D = TervahautaGame.Tv.lapio()  # lapio nojaa turvepinoon, terä maassa
	spade.basis = Basis.from_euler(Vector3(0, deg_to_rad(20), deg_to_rad(14))) * Basis(Vector3.RIGHT, PI)
	spade.position = Vector3(2.2, ty.lapio - 0.06, 1.3) - spade.basis.y * TervahautaGame.Tv.LAPIO_PITUUS
	props.add_child(spade)
	# Kaivettu tervatynnyri (kuten pelissä: kasan +X-puolella).
	B.mesh(props, B.cyl(0.45, 0.5, 0.03, 16), Vector3(2.15, ty.tynnyri + 0.02, -0.1), Color(0.15, 0.1, 0.07))
	var tyn: Node3D = TervahautaGame.Tv.tynnyri()
	tyn.position = Vector3(2.15, ty.tynnyri, -0.1)
	props.add_child(tyn)
	var sign_post := B.sign_pole(props, Vector3(-2.4, ty.kyltti, 2.6), 1.3)
	var plate := B.sign_plate(sign_post, "TERVAHAUTA", Color(0.22, 0.16, 0.1), Color(0.95, 0.85, 0.6), 0.16, 32, Color(0.5, 0.36, 0.2), "funkis", {"laji": Kyltit.PUU, "kuluma": 0.8})
	plate.position = Vector3(0, 1.4, 0)  # tolpan nenässä: tolppa ei ole tekstin edessä kummastakaan suunnasta
	# Poltettu hauta: painunut musta kasa, hiiltyneitä kantoja ja täysi tynnyri kannella.
	var rest := Node3D.new()
	rest.name = "PoltettuHauta"
	rest.visible = false
	root.add_child(rest)
	terva_jaannos = rest
	rest.add_child(TervahautaGame.Tv.palanut_kasa())
	rest.add_child(TervahautaGame.ground_disc(1.9, TervahautaGame.POHJA_LIFT + 0.03, gy, Color(0.07, 0.06, 0.05)))  # havujen päällä
	var tayna: Node3D = TervahautaGame.Tv.tynnyri(0.215, true)
	tayna.position = Vector3(2.15, ty.tynnyri, -0.1)
	rest.add_child(tayna)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(0, 0.5, 0)
	smoke.amount = 10
	smoke.lifetime = 4.0
	smoke.direction = Vector3(0, 1, 0)
	smoke.spread = 10.0
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.6
	smoke.gravity = Vector3(0.05, 0.1, 0)
	smoke.mesh = TervahautaGame.Tv.savulaikka(0.55)
	smoke.color_ramp = TervahautaGame.savuramppi()
	smoke.color = Color(0.72, 0.71, 0.69, 0.5)
	smoke.scale_amount_curve = TervahautaGame._grow_curve()
	rest.add_child(smoke)
	var body := StaticBody3D.new()  # kantopino ja tynnyri estävät kulun
	body.position = Vector3(TERVA_LOCAL.x - 1.85, 0.4, TERVA_LOCAL.z + 0.4)
	body.add_child(B.box_shape(Vector3(0.8, 0.8, 0.7)))
	add_child(body)
	var tynnyri := StaticBody3D.new()
	tynnyri.position = Vector3(TERVA_LOCAL.x + 2.15, 0.15, TERVA_LOCAL.z - 0.1)
	tynnyri.add_child(B.box_shape(Vector3(0.5, 0.5, 0.5)))
	add_child(tynnyri)


# --- Santun hommat: puupaikka, huussi, komposti, tikkaat, pumppu ja letku ---------------------

## Ampiaisen paperipesä solmuun; origo pesän yläosassa, suuaukko y = -0,27 (ampiais_game.gd).
static func make_wasp_nest(solmu: Node3D) -> void:
	var paper := Color(0.62, 0.58, 0.5)
	var pesa := B.mesh(solmu, B.sphere(0.5, 28), Vector3(0, -0.1, 0), paper)  # paperipesä raitoineen
	pesa.scale = Vector3(0.27, 0.36, 0.27)
	pesa.material_override = ShaderMaterial.new()
	(pesa.material_override as ShaderMaterial).shader = preload("res://shaders/ampiaispesa.gdshader")
	B.mesh(solmu, B.cyl(0.042, 0.034, 0.03, 14), Vector3(0, -0.274, 0), paper.darkened(0.25))  # aukon kaulus
	B.mesh(solmu, B.sphere(0.03, 8), Vector3(0, -0.277, 0), Color(0.05, 0.04, 0.035))  # suuaukko
	B.mesh(solmu, B.cyl(0.015, 0.02, 0.12, 6), Vector3(0, 0.08, 0), paper.darkened(0.2))


## Puupaikka (sahapukki ja pilkkomispölkky kuten kodalla, solmujen nimet samat: saw_game.gd ja chop_game.gd
## piilottavat ne pelin ajaksi), huussi, komposti ja tikkaat takaseinällä.
func _build_chore_spots() -> void:
	var dark := Color(0.3, 0.22, 0.14)
	var saw := Node3D.new()
	saw.position = PUU_SAW_LOCAL
	add_child(saw)
	for z in [-0.4, 0.4]:
		for sgn in [-1.0, 1.0]:
			var leg := B.mesh(saw, B.boxm(Vector3(0.07, 1.0, 0.07)), Vector3(0, 0.45, z), dark)
			leg.rotation.z = sgn * 0.5
	B.mesh(saw, B.boxm(Vector3(0.08, 0.08, 1.0)), Vector3(0, 0.45, 0), dark)
	var sawlog := B.mesh(saw, B.cyl(0.13, 0.14, 1.6, 20), Vector3(0, 0.88, 0), Color(0.85, 0.83, 0.78))
	sawlog.material_override = Puupinta.koivu(0.135, 3)
	sawlog.rotation.x = PI / 2.0
	sawlog.name = "SawLog"
	var bow := Pihatyokalut.kaarisaha()  # terä 3 cm alkaneessa sahausurassa
	bow.position = Vector3(-Pihatyokalut.SAHA_TERA / 2.0, 0.997, PUU_SAHAUS_Z)
	bow.name = "Saw"
	saw.add_child(bow)
	_tyokalut["saha"] = [bow]
	var sb := StaticBody3D.new()
	sb.position = PUU_SAW_LOCAL + Vector3(0, 0.5, 0)
	sb.add_child(B.box_shape(Vector3(0.6, 1.0, 1.4)))
	add_child(sb)
	# Tukkipino sahapukin takana (sahaaja seisoo pukin -X-puolella).
	for i in 5:
		var l := B.mesh(self, B.cyl(0.14, 0.16, 3.0, 10), PUU_SAW_LOCAL + Vector3(-2.3 - (i % 3) * 0.3, 0.16 + (i / 3) * 0.26, 1.0),
			Color(0.85, 0.83, 0.78))
		l.material_override = Puupinta.koivu(0.15, i % 3)
		l.rotation.x = PI / 2.0
	var chop := Node3D.new()
	chop.position = PUU_CHOP_LOCAL
	add_child(chop)
	var alusta := Pihatyokalut.polkky(PUU_CHOP_TOP + 0.05, 0.3, 0.33, 7, 0.05, 0.65)
	alusta.position.y = -0.05
	chop.add_child(alusta)
	var axe := Pihatyokalut.kirves()  # terä pölkyssä, varsi viistosti ylös Santun paikasta poispäin
	var ak := Basis(Vector3.UP, 0.6) * SanttuTyo._isku_kanta(deg_to_rad(-28.0))
	axe.transform = Transform3D(ak, Vector3(0, PUU_CHOP_TOP - 0.025, 0) - ak * Vector3(0.131, Pihatyokalut.KIRVES_PAA, 0))
	axe.name = "Axe"
	chop.add_child(axe)
	# Kottikärryissä halottavaa: kolme pölkkyä makaa pohjalla ja kolme seisoo niiden päällä. Santtu nostaa pölkylle ensimmäisen (nouto).
	var karry := Pihatyokalut.kottikarryt()
	karry.position = PUU_CHOP_LOCAL + PUU_KARRY
	karry.rotation.y = PI
	add_child(karry)
	for i in 3:
		var l := Pihatyokalut.halko()
		l.basis = Basis(Vector3.BACK, -PI / 2.0) * Basis(Vector3.UP, 0.7 * i)  # makuulle poikittain (lavan pohja on 0,41 x 0,51 m), tuohi eri asennoissa
		l.position = Vector3(-0.15, Pihatyokalut.KARRY_POHJA + Pihatyokalut.HALKO_R + 0.001, -0.19 + i * 0.157)
		karry.add_child(l)
	for i in 3:
		var l := Pihatyokalut.halko()
		l.position = [Vector3(0.14, 0, -0.07), Vector3(-0.025, 0, -0.10), Vector3(0.06, 0, 0.08)][i] + Vector3(0, Pihatyokalut.KARRY_POHJA + 2.0 * Pihatyokalut.HALKO_R, 0)
		l.rotation.y = 1.9 * i
		karry.add_child(l)
		if i == 0:
			_nouto = l
	var kb := StaticBody3D.new()
	kb.position = karry.position + Vector3(0, 0.35, 0)
	kb.add_child(B.box_shape(Vector3(0.62, 0.7, 0.95)))
	add_child(kb)
	_tyokalut["kirves"] = [axe, _nouto]
	var cb := StaticBody3D.new()
	cb.position = PUU_CHOP_LOCAL + Vector3(0, 0.25, 0)
	cb.add_child(B.box_shape(Vector3(0.6, 0.5, 0.6)))
	add_child(cb)
	_build_huussi()
	_build_komposti()
	_build_ladder()
	_build_pump()


## Punainen lautahuussi sydämineen (huussi.gd): ovi pihalle (+Z), takana luukku, josta sanko otetaan.
func _build_huussi() -> void:
	var hu := Huussi.tee()  # malli sisustoineen: huussi.gd (vessapeli wc_game.gd lisätään huussi_node:n lapseksi)
	hu.position = HUUSSI_LOCAL
	add_child(hu)
	huussi_node = hu
	_sadesuoja(hu, Vector3(0, 0.5, 0), Vector3(1.6, 3.8, 1.6))
	huussi_flies = CPUParticles3D.new()
	huussi_flies.position = Vector3(0, 0.6, -0.9)
	huussi_flies.amount = 14
	huussi_flies.lifetime = 2.0
	huussi_flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	huussi_flies.emission_sphere_radius = 0.5
	huussi_flies.gravity = Vector3.ZERO
	huussi_flies.initial_velocity_min = 0.3
	huussi_flies.initial_velocity_max = 0.8
	huussi_flies.spread = 180.0
	var fly := SphereMesh.new()
	fly.radius = 0.012
	fly.height = 0.024
	fly.material = B.unshaded(Color(0.05, 0.05, 0.05))
	huussi_flies.mesh = fly
	huussi_flies.emitting = false
	hu.add_child(huussi_flies)


## Lautakehikkoinen komposti ja talikko kyljessä.
func _build_komposti() -> void:
	var wood := Color(0.48, 0.36, 0.22)
	var ko := StaticBody3D.new()
	ko.position = KOMPOSTI_LOCAL
	add_child(ko)
	for row in 4:
		for side in 4:
			var horiz := side % 2 == 0
			var off := 0.7 * (1.0 if side < 2 else -1.0)
			var plank := B.boxm(Vector3(1.45, 0.16, 0.04) if horiz else Vector3(0.04, 0.16, 1.45))
			B.mesh(ko, plank, Vector3(0 if horiz else off, 0.1 + row * 0.2, off if horiz else 0), wood.darkened(0.05 * (row % 2)))
	MokkiUlko.puuksi(ko)
	komposti_soil = B.mesh(ko, B.boxm(Vector3(1.36, 0.6, 1.36)), Vector3(0, 0.3, 0), Color(0.18, 0.14, 0.09))
	var fork := Pihatyokalut.talikko()  # piikit maassa, varsi nojaa ylimpään lautaan
	var fd := Vector3(0.228, -0.973, 0).normalized()
	var fz := Vector3.BACK.cross(fd)
	fork.transform = Transform3D(Basis(Vector3.BACK, fd, fz), Vector3(0.955, -0.03, 0.5) - fd * Pihatyokalut.TALIKKO_KARKI)
	ko.add_child(fork)
	_tyokalut["talikko"] = [fork]
	ko.add_child(B.box_shape(Vector3(1.45, 0.8, 1.45), Vector3(0, 0.4, 0)))


## Alumiinitikkaat takaseinää vasten räystääseen (ranni_game.gd piirtää omansa pelin ajaksi).
func _build_ladder() -> void:
	ladder = Node3D.new()
	ladder.name = "Ladder"
	ladder.position = LADDER_LOCAL
	add_child(ladder)
	make_ladder(ladder, 3.1)


## Tikkaat juuresta ylös nojaten +Z:aan (kaltevuus noin 15°).
static func make_ladder(parent: Node3D, length: float) -> void:
	var alu := Color(0.72, 0.74, 0.76)
	var lean := 0.26
	var leg := Node3D.new()
	leg.rotation.x = lean
	parent.add_child(leg)
	for sx in [-0.22, 0.22]:
		B.mesh(leg, B.boxm(Vector3(0.04, length, 0.06)), Vector3(sx, length / 2.0, 0), alu)
	for k in int(length / 0.3):
		B.mesh(leg, B.cyl(0.015, 0.015, 0.44, 6), Vector3(0, 0.25 + k * 0.3, 0), alu.darkened(0.1), Vector3(0, 0, 90))


## Paljun täyttöpumppu rannassa laiturin vieressä (bensamoottori ja imuletku järveen).
static func pump_local() -> Vector3:
	# Tasaisella hiekalla laiturin tyven vieressä: lähempänä vettä maasto viettää jyrkästi, ja kivikasan ja veden välissä seisoo
	# kivipelin katsoja (kivet_game.gd watcher_spots).
	var z := DOCK_LOCAL.z - 8.0
	while in_water(DOCK_LOCAL.x - 2.5, z) and z > 20.0:
		z -= 1.0
	return Vector3(DOCK_LOCAL.x - 2.2, 0, z - 5.7)


var pumppu: Node3D  # rannan pumppu (pumppu_malli.gd): imuaukko järvelle (+Z), lähtöyhde -X, moottorin pakoputki +X
var _pumpun_osat := {}
var _pumppu_kay := 0.0  # 0 = sammunut .. 1 = käy (pehmeä käynnistys ja sammutus)
var _pumppu_t := 0.0
var _suihku: Node3D  # vesi letkun päästä paljuun


## Pumpun paikka, törmäys ja ääni. Malli ja letkut (pumpun_malli) rakennetaan vasta valikon takana.
func _build_pump() -> void:
	pumppu = Node3D.new()
	pumppu.name = "Pumppu"
	pumppu.position = pump_local()
	pumppu.set_meta("ground", true)  # _pumppu_maahan
	add_child(pumppu)
	var runko := StaticBody3D.new()
	runko.position.y = 0.21
	runko.add_child(B.box_shape(Vector3(0.365, 0.42, 0.49)))
	pumppu.add_child(runko)
	_pump_sound = Sfx.loop_on(pumppu, "pumppu", -8.0)
	if _pump_sound != null:
		_pump_sound.stop()


## Pumppu näkyvän maan pinnalle rinteen mukaan kallistettuna.
func _pumppu_maahan() -> void:
	var c := pump_local()
	var k := Vector2(PumppuMalli.KEHIKKO.x, PumppuMalli.KEHIKKO.z)
	var x := Vector3(2.0 * k.x, pinta_h(c.x + k.x, c.z) - pinta_h(c.x - k.x, c.z), 0)
	var z := Vector3(0, pinta_h(c.x, c.z + k.y) - pinta_h(c.x, c.z - k.y), 2.0 * k.y)
	var y := z.cross(x).normalized()
	x = (x - y * x.dot(y)).normalized()
	pumppu.transform = Transform3D(Basis(x, y, x.cross(y)), Vector3(c.x, pinta_h(c.x, c.z), c.z))


## Pumpun malli ja letkut (n. 150 ms): käynnistyksessä vasta Kaisuan tilan perässä valikon takana (main.gd _kopterin_malli).
func pumpun_malli() -> void:
	if pumppu == null or not _pumpun_osat.is_empty():
		return
	_pumpun_osat = PumppuMalli.rakenna(pumppu)
	var t := pumppu.transform
	# Imuletku maata pitkin rantaan ja veden alle siivilään.
	var a := t * PumppuMalli.IMU
	var pts := [a, a + t.basis.z * 0.04, a + t.basis.z * 0.09]
	var o := t.origin
	var taso := -INF
	var reitti := Muoto.kaari([Vector3(a.x + 0.02, 0, o.z + 0.55), Vector3(o.x + 0.22, 0, o.z + 0.95), Vector3(o.x + 0.80, 0, o.z + 1.45), Vector3(o.x + 1.10, 0, o.z + 2.3),
		Vector3(o.x + 1.05, 0, o.z + 3.4), Vector3(o.x + 0.90, 0, o.z + 4.8), Vector3(o.x + 0.95, 0, o.z + 7.0)], 6)
	for q in reitti:
		var i := water_at(q.x, q.z)
		if i >= 0:
			taso = water_level(i)
		var maa := pinta_h(q.x, q.z)
		if taso > -INF and maa < taso - 0.75:  # riittävän syvää: siivilä irti pohjasta
			pts.append(Vector3(q.x, taso - 0.62, q.z))
			break
		pts.append(Vector3(q.x, maa + PumppuMalli.LETKU_R + 0.004, q.z))
	var imu := MeshInstance3D.new()
	imu.name = "Imuletku"
	imu.mesh = PumppuMalli.imuletku(pts, taso)
	imu.set_meta("ground", true)
	add_child(imu)
	_tayttoletku()


## Täyttöletku pumpulta paljulle maaston myötäisesti (näkyy, kun palju täytetään) ja vesisuihku sen päästä.
func _tayttoletku() -> void:
	var t := pumppu.transform
	var a := t * PumppuMalli.LAHTO
	var ulos := -t.basis.x
	var p0 := t.origin
	var pts := [a, a + ulos * 0.04, a + ulos * 0.09, a + ulos * 0.24 + Vector3(0, -0.045, 0), Vector3(a.x - 0.38, lerpf(a.y, p0.y, 0.55), a.z - 0.03)]
	var c := (palju.get_parent() as Node3D).position
	var suunta := Vector3(-0.10, 0, 1.0).normalized()
	var reitti := Muoto.kaari([Vector3(a.x - 0.47, 0, a.z - 0.20), Vector3(a.x - 0.40, 0, a.z - 0.9), Vector3(p0.x - 0.15, 0, p0.z - 2.6), Vector3(p0.x + 0.45, 0, p0.z - 8.0),
		Vector3(DOCK_LOCAL.x - 1.8, 0, 28.0), Vector3(4.4, 0, 25.6), Vector3(1.7, 0, 22.6), Vector3(0.7, 0, 19.0), c + suunta * 1.9 + Vector3(0.25, 0, 0), c + suunta * 1.16], 40)
	var matka := 0.0
	for i in reitti.size():
		if i > 0:
			matka += Vector2(reitti[i].x - reitti[i - 1].x, reitti[i].z - reitti[i - 1].z).length()
		if i > 0 and i < reitti.size() - 1 and matka < 0.3:
			continue
		matka = 0.0
		var q := reitti[i]
		q.x += 0.10 * sin(q.z * 1.1) * smoothstep(0.8, 3.0, q.distance_to(Vector3(a.x, q.y, a.z))) * smoothstep(1.5, 4.0, Vector2(q.x - c.x, q.z - c.z).length())
		pts.append(Vector3(q.x, pinta_h(q.x, q.z) + 0.017, q.z))
	for k: Vector2 in [Vector2(1.075, 0.35), Vector2(1.05, 0.78), Vector2(0.985, Palju.REUNA_Y + 0.035), Vector2(0.90, Palju.REUNA_Y + 0.040), Vector2(0.80, Palju.REUNA_Y - 0.02), Vector2(0.755, Palju.REUNA_Y - 0.09)]:
		pts.append(c + suunta * k.x + Vector3(0, k.y, 0))
	(_hose as MeshInstance3D).mesh = PumppuMalli.painejohto(pts, func(q: Vector3) -> float: return 1.0 - smoothstep(0.03, 0.20, q.y - pinta_h(q.x, q.z)))
	var paa: Vector3 = pts[-1]
	_suihku = Node3D.new()
	_suihku.position = paa
	_suihku.visible = false
	var vesi := StandardMaterial3D.new()
	vesi.albedo_color = Color(0.66, 0.80, 0.86, 0.34)
	vesi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vesi.roughness = 0.08
	var pylvas := CylinderMesh.new()
	pylvas.top_radius = 0.021
	pylvas.bottom_radius = 0.027
	pylvas.height = 1.0
	pylvas.radial_segments = 10
	pylvas.material = vesi
	var mi := MeshInstance3D.new()
	mi.name = "Vesi"
	mi.mesh = pylvas
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_suihku.add_child(mi)
	var kuohu := CPUParticles3D.new()  # roiske vedenpinnassa
	kuohu.name = "Kuohu"
	kuohu.amount = 26
	kuohu.lifetime = 0.34
	kuohu.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	kuohu.emission_sphere_radius = 0.022
	kuohu.direction = Vector3.UP
	kuohu.spread = 62.0
	kuohu.gravity = Vector3(0, -6.0, 0)
	kuohu.initial_velocity_min = 0.35
	kuohu.initial_velocity_max = 0.85
	kuohu.scale_amount_min = 0.5
	var pisara := SphereMesh.new()
	pisara.radius = 0.008
	pisara.height = 0.016
	pisara.radial_segments = 6
	pisara.rings = 3
	var pm := B.unshaded(Color(0.86, 0.93, 0.96, 0.55))
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pisara.material = pm
	kuohu.mesh = pisara
	_suihku.add_child(kuohu)
	_hose.add_child(_suihku)


## Pumppu käy: tärinä ja savu, letkun päästä tulee vettä paljuun.
func _pumppu_tick(delta: float) -> void:
	if _pumpun_osat.is_empty() or (not pump_on and _pumppu_kay == 0.0):
		return
	_pumppu_kay = move_toward(_pumppu_kay, 1.0 if pump_on else 0.0, delta / 0.5)
	_pumppu_t += delta * lerpf(0.4, 1.0, _pumppu_kay)
	PumppuMalli.tarina(_pumpun_osat, _pumppu_t, _pumppu_kay)
	(_pumpun_osat.savu as CPUParticles3D).emitting = pump_on
	_suihku.visible = _pumppu_kay > 0.5
	var pinta: float = (palju.get_parent() as Node3D).position.y + lerpf(Palju.POHJA_Y, Palju.VESI_YLA, clampf(palju_level, 0.0, 1.0))
	var pudotus := maxf(_suihku.position.y - pinta, 0.02)
	var vesi := _suihku.get_child(0) as Node3D
	vesi.scale = Vector3(1.0 + 0.06 * sin(_pumppu_t * 37.0), pudotus, 1.0 + 0.06 * sin(_pumppu_t * 31.0))
	vesi.position.y = -pudotus / 2.0
	(_suihku.get_child(1) as Node3D).position.y = -pudotus


## Kaisuan tila (uudelleen) Kaisua.mokki_tila:sta: mökin rakennuksessa ja testeissä (tallennuksesta ladattu tila).
func rebuild_kaisua(defer := false) -> void:
	if kaisua != null:
		remove_child(kaisua)
		kaisua.queue_free()
	kaisua = Kaisua.new()
	add_child(kaisua)
	if not defer:
		kaisua.build()


## Rakentaa lykätyn Kaisuan tilan (ensure_built defer_farm), jos se ei ole vielä valmis.
func finish_farm() -> void:
	if kaisua != null and not kaisua.built:
		kaisua.build()


## Sama vaiheittain (korutiini): päävalikon takana ruutu jokaisen vaiheen välissä.
func finish_farm_vaiheittain() -> void:
	if kaisua != null and not kaisua.built:
		await kaisua.build_vaiheittain()


## Maan korkeus mökin paikallisessa kehyksessä (suhteessa mökin tasoon): yhteisessä maailmassa Vaalan maasto (se on leivottu
## mökin omaksi kävelyalueella), muuten mökin oma. Kaisuan pellot ja koneet seuraavat tätä.
func ground_h(x: float, z: float) -> float:
	if shared == null:
		return h(x, z)
	var m := to_map2(Vector2(x, z))
	return shared.h(m.x, m.y) - _base()


## Neliöruutujen (vasen yläkulma, sivu s, mökin kehys) pinta lift metriä näkyvän maan yllä: leikataan jaetun maailman
## maastoruudukon viivoilla, joten maa ei tule pinnan läpi ruutujen välissä (Kaisuan pihan sora). null = oma maasto käytössä.
func conform_ruudut(ruudut: PackedVector2Array, s: float, lift: float) -> ArrayMesh:
	if shared == null:
		return null
	var org := Vector2(shared._x0, shared._z0)
	var out := PackedVector3Array()
	for r in ruudut:
		var q: Array[Vector3] = []
		for k: Vector2 in [Vector2.ZERO, Vector2(s, 0), Vector2(s, s), Vector2(0, s)]:
			var m := to_map2(r + k)
			q.append(Vector3(m.x, 0, m.y))
		Terrain.conform_tri(q[0], q[1], q[2], out, org, shared._cell)
		Terrain.conform_tri(q[0], q[2], q[3], out, org, shared._cell)
	return _conform_mesh(out, _base(), lift)


## Entinen maastoverkon pinta (Kaisuan oletusarvo): nyt sama kuin h.
static func mesh_h(x: float, z: float) -> float:
	return h(x, z)


func _build_hose() -> void:
	_hose = MeshInstance3D.new()  # verkko: _tayttoletku
	_hose.name = "Tayttoletku"
	_hose.visible = false
	add_child(_hose)


func _smoke_fx(pos: Vector3) -> CPUParticles3D:
	var fx := CPUParticles3D.new()
	fx.position = pos
	fx.emitting = false
	fx.amount = 36
	fx.lifetime = 4.0
	fx.direction = Vector3(-0.3, 1, 0)
	fx.spread = 18.0
	fx.gravity = Vector3(0.2, 0.4, 0)
	fx.initial_velocity_min = 0.3
	fx.initial_velocity_max = 0.7
	fx.scale_amount_min = 1.0
	fx.scale_amount_max = 2.6
	Tupru.pue(fx, 0.85, Color(0.46, 0.46, 0.475, 0.4))  # puunsavu on harmaata: vaaleampi palaisi auringossa valkoiseksi
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.4))
	grow.add_point(Vector2(1, 1.8))
	fx.scale_amount_curve = grow
	return fx


# --- Savusaunan lämmitys ja palju ------------------------------------------------------

## Korjattu savusauna: tervatut (tummemmat) hirret ja suora ovi; korjaamattomana ovi roikkuu vinossa.
func set_sauna_fixed(on: bool) -> void:
	sauna_fixed = on
	if on:
		tervakalvo = null
		terva_tehty = false
		terva_muut = false
	terva_piirra()
	if on:
		lauteet = []  # korjattu: uudet lankut pysyvästi
		kiuas = []  # ja uudet kiuaskivet
	lauteet_piirra()
	kiuas_piirra()
	ovi_tehty = false
	rappana_auki = on
	ovet_piirra()


## Räppänä ja ovi näkyviin tilan mukaan (rappana_auki, ovi_tehty, sauna_fixed).
func ovet_piirra() -> void:
	if ovi.is_empty():
		return
	var kunnossa := sauna_fixed or ovi_tehty
	Saunaovi.aseta_ovi(ovi, _ovi_kiinni(), 0.0 if kunnossa else Saunaovi.VINO, kunnossa)
	for r: Node3D in ovi.ruuvit:
		r.visible = kunnossa
	Saunaovi.aseta_rappana(rappana, Saunaovi.LUUKKU_AUKI if rappana_auki else 0.0, rappana_auki, rappana_auki)
	for i in 2:
		Saunaovi.aseta_ruoste(rappana.ruoste[i], 0.25 if rappana_auki or sauna_fixed else 1.0)


## Seinien terva näkyviin tilan mukaan (terva_muut, terva_tehty, tervakalvo, sauna_fixed).
func terva_piirra() -> void:
	if _hirsi_mat == null:
		return
	var muut := sauna_fixed or terva_muut
	_hirsi_mat.set_shader_parameter("tervattu", 1.0 if muut else 0.0)
	_hirsi_mat.set_shader_parameter("tuore", 0.0 if sauna_fixed else 0.4)
	if muut and not sauna_fixed and not terva_tehty and tervakalvo == null:
		tervakalvo = Tervakalvo.new()  # nurkat ja päädyt on tervattu, itäseinä odottaa paljaana
	var kartalla := tervakalvo != null and not sauna_fixed
	_itahirsi_mat.set_shader_parameter("kartalla", kartalla)
	if kartalla:
		_itahirsi_mat.set_shader_parameter("kartta", tervakalvo.tekstuuri)
	_itahirsi_mat.set_shader_parameter("umpeen", 1.0 if terva_tehty else 0.0)
	_itahirsi_mat.set_shader_parameter("tervattu", 1.0 if muut or terva_tehty else 0.0)
	_itahirsi_mat.set_shader_parameter("tuore", 0.0 if sauna_fixed else (1.0 if tervakalvo != null else 0.4))


## Itäseinä pelille (terva_game.gd): origo seinän uloimmassa pinnassa lattian tasossa, +Z seinään päin.
func tervaseinan_kehys() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI / 2.0), _sauna_body.position + Vector3(SAUNA_SIZE.x / 2.0 + Hirsi.R, 0, 0))


## Räppänän korjauksen kehys (rappana_game.gd): origo aukon kohdalla hirsien ulkopinnassa saunan lattian tasossa, +Z seinään.
func rappanan_kehys() -> Transform3D:
	return Transform3D(Basis.IDENTITY, _sauna_body.position + Vector3(RAPPANA.x, 0, -SAUNA_SIZE.y / 2.0 - Hirsi.R))


## Oven korjauksen kehys (ovi_game.gd): origo saranatapin akselilla saunan lattian tasossa, +Z seinään.
func oven_kehys() -> Transform3D:
	return _sauna_body.transform * Transform3D(Basis(Vector3.UP, PI), (ovi.kehys as Node3D).position)


## Itäseinän aine pelille: valmiin seinän viimeistely (umpeen) liukuu pelissä.
func tervaseinan_aine() -> ShaderMaterial:
	return _itahirsi_mat


## Teline (tervavalineet.gd) seinän vieressä, kun tervaus odottaa tekijää, ja sen päällä tervasanko, harja ja kansi. Pelin aikana
## teline on näkyvissä ja sanko ja harja ovat pelaajan käsissä.
func set_terva_valineet(on: bool, teline: bool) -> void:
	if _terva_teline == null:
		if not teline:
			return
		var k := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(SAUNA_SIZE.x / 2.0 + Hirsi.R, 0, 0))
		_terva_teline = Tervavalineet.teline(func(p: Vector2) -> float:
			var q := _sauna_body.position + k * Vector3(p.x, 0, p.y)
			return seat_ground(q.x, q.z) - _sauna_body.position.y)
		_terva_teline.transform = k
		_sauna_body.add_child(_terva_teline)
		_terva_valineet = Node3D.new()
		_terva_teline.add_child(_terva_valineet)
		var sanko := Tervavalineet.sanko()
		sanko.position = Vector3(-0.75, Tervavalineet.TELINE_Y, Tervavalineet.TELINE_Z)
		sanko.rotation.y = PI - 0.4  # etiketti pihalle päin
		_terva_valineet.add_child(sanko)
		var kansi := Tervavalineet.kansi()
		kansi.position = Vector3(-1.2, Tervavalineet.TELINE_Y, Tervavalineet.TELINE_Z + 0.03)
		_terva_valineet.add_child(kansi)
		# Harja sangossa: karvat tervassa, varsi nojaa reunaan.
		var harja := Tervavalineet.harja()
		(harja.get_meta("karvat") as ShaderMaterial).set_shader_parameter("terva", 1.0)
		var b := Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.FORWARD) * Tervavalineet.paa().basis.inverse()
		harja.transform = Transform3D(b, Vector3(0.0, 0.09, 0.0) - b * Tervavalineet.karki())
		sanko.add_child(harja)
	_terva_teline.visible = teline
	_terva_teline.collision_layer = 1 if teline else 0
	_terva_valineet.visible = on


func _sauna_tick(delta: float) -> void:
	if sauna_fire_on:
		sauna_fuel -= delta
		sauna_heat = minf(1.0, sauna_heat + SAUNA_HEAT_RATE * delta * (1.0 if sauna_fixed else BROKEN_HEAT))
		sauna_smoke = 1.0
		_sauna_fire.visible = true
		if sauna_heat >= 1.0 and not sauna_heated:
			sauna_heated = true
			sauna_fuel = minf(sauna_fuel, 4.0)  # pesä palaa loppuun
			sauna_event.emit("kuuma")
		if sauna_fuel <= 0.0:
			sauna_fire_on = false
			sauna_fuel = 0.0
			_sauna_fire.visible = false
			if not sauna_heated:
				sauna_event.emit("sammui")
	else:
		sauna_heat = maxf(0.0, sauna_heat - SAUNA_COOL * delta)
		if sauna_smoke > 0.0:
			sauna_smoke = maxf(0.0, sauna_smoke - delta / (SAUNA_CLEAR * (1.0 if sauna_fixed else BROKEN_SMOKE)))
			if sauna_smoke <= 0.0 and sauna_heated:
				sauna_event.emit("valmis")
	_sauna_smoke_fx.emitting = sauna_smoke > 0.08 and rappana_auki
	_sauna_ovisavu.emitting = sauna_smoke > 0.08
	_sauna_ovisavu.scale_amount_max = (0.5 if rappana_auki else 0.7) + 0.6 * clampf(sauna_smoke, 0.0, 1.0)  # kiinni oleva räppänä: kaikki ovesta
	# Tuulettuessa savu ohenee (CPUParticles3D:llä ei ole amount_ratiota, joten koko pienenee).
	_sauna_smoke_fx.scale_amount_max = 1.0 + 1.6 * clampf(sauna_smoke, 0.0, 1.0)


## Paljun vesi ja lika näkyviin, pumppu täyttää.
func _palju_tick(delta: float) -> void:
	if pump_on:
		palju_level = minf(palju_level + delta / PALJU_FILL, 1.25)  # yli 1 = tulvii yli
	palju.paivita(palju_level, palju_dirt)
	_palju_hoyry.visible = tub_fire_on and tub_ready()


const PALJU_FILL := 30.0  # s tyhjästä täyteen pumpulla
const PALJU_DRAIN := 8.0  # s täydestä tyhjäksi


func set_pump(on: bool) -> void:
	pump_on = on
	_hose.visible = on or (palju_level < 0.95 and palju_dirt <= 0.02)
	if _pump_sound != null:
		if on:
			_pump_sound.play()
		else:
			_pump_sound.stop()


func set_hose(v: bool) -> void:
	_hose.visible = v


# --- Santtu tulee katsomaan ---------------------------------------------------------

## Santun kävely: kohde ja reitti (kulmapisteet mökin ja saunan ohi), katse ja kotiinpaluu kannolle.
var _santtu_path: Array = []
var _santtu_look := Vector3.ZERO
var _santtu_away := false
var _santtu_walking := false
const SANTTU_WALK := 1.6
## Santun poissaolo (main.gd: arki.santtu_poissa, heippapäivänä asioilla Vaalassa klo 12 asti). Yksi lähde: Santtu,
## kupla ja nimi pysyvät piilossa joka ruutu (_santtu_tick), vaikka jokin kohta asettaisi santtu.visible = true.
var poissa_fn := Callable()
var _poissa := false


func santtu_poissa() -> bool:
	return poissa_fn.is_valid() and poissa_fn.call()


## Santtu nousee kannolta ja kävelee paikan spot viereen (noin 1,8 m päähän) katsomaan kohti look.
func santtu_visit(spot: Vector3, look := Vector3.INF) -> void:
	if not built or santtu_poissa():
		return
	var from := Vector2(santtu.position.x, santtu.position.z)
	var to2 := Vector2(spot.x, spot.z)
	var d := to2 - from
	if d.length() > 1.8:
		to2 -= d.normalized() * 1.8
	_santtu_look = look if look != Vector3.INF else spot
	_santtu_path = _route(from, to2)
	_santtu_away = true
	_start_walk()


## Santtu suoraan paikalle (esim. metsästyslavan viereen, kun peli on omassa näkymässään).
func santtu_teleport(spot: Vector3, look: Vector3) -> void:
	if not built:
		return
	santtu.position = Vector3(spot.x, walk_y(spot.x, spot.z), spot.z)  # näkyvä maa: karkea h() on paikoin 10 cm sen alla
	santtu.rotation.y = B.yaw_to(look - spot)
	santtu.play("Idle", 0.2)
	_santtu_path.clear()
	_santtu_away = true
	_santtu_walking = false


## Santtu ulos mökistä samalla oven avauksella kuin pelaaja (V-645): kuistin eteen pihalle, ja siitä kävellen kannolleen.
func santtu_ulos(toinen_ovi := false) -> void:
	if not built or santtu_poissa():
		return
	if _nav.is_empty():
		_nav_build()
	var o := DOOR2_LOCAL if toinen_ovi else DOOR_LOCAL
	var p := o + PORCH_DIR * 2.6
	while p.z < o.z + 6.0 and not _free(_cell(Vector2(p.x, p.z))):
		p.z += NAV_CELL
	santtu_teleport(p, p + PORCH_DIR)
	santtu_go_home()


## Pihan Santtu kuplineen (piiloon välianimaatiossa, jossa Santtu on mukana omana hahmonaan).
func santtu_nodes() -> Array:
	return [santtu, _bubble, _name_label]


## Santun paikka kannolla istuessa (mökin kehys).
## Maan korkeus, jolla pihassa seisotaan: yhteisessä maailmassa Vaalan hiekkapinta (vaala.gd _build_mokki_yard, maasto + HIEKKA_NOSTO),
## muuten h. Mökin h ja pelaajan jalkojen alla oleva pinta eroavat siis noston ja ruudukon eron verran.
func seat_ground(x: float, z: float) -> float:
	if shared == null:
		return h(x, z)
	var m := to_map2(Vector2(x, z))
	return shared.h(m.x, m.y) - base_y() + HIEKKA_NOSTO


## Kannolla istujan etusuunta (mökin kehys, vaakataso): kannon keskeltä kohti nuotiopaikkaa. Juuri on kannon edessä
## tähän suuntaan ja kasvot samaan (Santtu, vieras, arki.gd istu/nouse).
static func kanto_etu(kanto: Vector3) -> Vector3:
	return Vector3(NUOTIO_LOCAL.x - kanto.x, 0, NUOTIO_LOCAL.z - kanto.z).normalized()


func santtu_seat() -> Vector3:
	var r := SANTTU_LOCAL + kanto_etu(SANTTU_LOCAL) * absf(SANTTU_SEAT.z)
	return Vector3(r.x, seat_ground(SANTTU_LOCAL.x, SANTTU_LOCAL.z) + SANTTU_SEAT.y, r.z)


## Vieraan kannon istujan juuri (mökin kehys), kuten santtu_seat: kasvot kohti nuotiota (kanto_etu).
func guest_seat() -> Vector3:
	var r := GUEST_LOCAL + kanto_etu(GUEST_LOCAL) * GUEST_SEAT_FWD  # juuri kannon edessä kohti nuotiota
	return Vector3(r.x, seat_ground(r.x, r.z) + SANTTU_SEAT.y + 0.02, r.z)  # jalkaterät maahan (+2 cm: hiekan kumpu, mitattu 1,4 cm)


## Kuistin penkin istujat (#161 cutscene.kuisti_ilta), kaikki maailmassa: frame = mökin muunnos, hero/santtu = hahmon
## juuri (istuimen keskeltä x -/+ 0,42, etureunasta SEAT_ROOT_FWD eteen), face = kasvojen suunta (yksikkö, kohti pihaa,
## mökin +Z), deck_y = kuistin kansi, seat_y = istuimen yläpinta. Pelaaja Santun oikealla (Santun kuppikäsi).
func kuisti_lay() -> Dictionary:
	var deck := h(COTTAGE_LOCAL.x, COTTAGE_LOCAL.y) + PORCH_DECK_TOP
	var seat_z := 2.5 + PORCH_BENCH_GAP + PORCH_BENCH_DEPTH / 2.0 - 1.0  # istuimen keskusta: rungon z -(d/2 + rako + syvyys/2), runko käännetty ja -1 z
	var root_z := seat_z + PORCH_BENCH_DEPTH / 2.0 + SEAT_ROOT_FWD  # juuri istuimen etureunan edessä (pihalle, +Z)
	var face := (to_global(Vector3(0, 0, 1)) - to_global(Vector3.ZERO)).normalized()
	return {"frame": global_transform, "face": face,
		"hero": to_global(Vector3(1.5 - 0.42, deck + SANTTU_SEAT.y, root_z)),
		"santtu": to_global(Vector3(1.5 + 0.42, deck + SANTTU_SEAT.y, root_z)),
		"deck_y": to_global(Vector3(1.5, deck, seat_z)).y, "seat_y": to_global(Vector3(1.5, deck + PORCH_SEAT_H, seat_z)).y}


func santtu_go_home(via: Array = []) -> void:
	santtu.clear_ik()  # istumisen jalka-IK (laituri) pois, kun hän nousee
	if not built or not _santtu_away:
		return
	_santtu_away = false
	_santtu_look = Vector3.INF
	if santtu_poissa():  # asioilla: kannolle hiljaa, näkyviin vasta palatessa
		_santtu_path.clear()
		_santtu_walking = false
		santtu.position = santtu_seat()
		santtu.rotation.y = B.yaw_to(kanto_etu(SANTTU_LOCAL))
		santtu.play("Sitting_Idle", 0.0)
		return
	santtu.visible = true
	santtu_prop("")
	_santtu_path = _route_via(via + [Vector3(SANTTU_LOCAL.x, 0, SANTTU_LOCAL.z + 0.6)])
	_santtu_path.append(Vector2(SANTTU_LOCAL.x, SANTTU_LOCAL.z))
	_start_walk()


## Santtu kävelee tarkalleen pisteeseen (välipisteiden kautta, esim. laiturille) ja katsoo kohti look.
func santtu_walk(points: Array, look: Vector3) -> void:
	santtu.clear_ik()  # istumisen jalka-IK (laituri) pois, kun hän nousee
	if not built or points.is_empty() or santtu_poissa():
		return
	_santtu_look = look
	_santtu_path = _route_via(points)
	_santtu_away = true
	_start_walk()


func _route_via(points: Array) -> Array:
	var out: Array = []
	var from := Vector2(santtu.position.x, santtu.position.z)
	for q in points:
		var to2 := Vector2(q.x, q.z)
		out.append_array(_route(from, to2))
		from = to2
	return out


## Työ Santulle (SanttuTyo: työkalu käsiin ja työliike), "" = kahvikuppi takaisin. kohde = työn kohta Santun avaruudessa.
## Pihalla lojuva sama työkalu on piilossa sen ajan.
func santtu_prop(kind: String, kohde := Vector3.INF) -> void:
	if tyo != null:
		tyo.lopeta()
		tyo = null
	for n: Node3D in _tyokalu_kaytossa:
		n.visible = true
	_tyokalu_kaytossa = []
	if _mug != null:
		# Muki pois kädestä työkalun ajaksi (sormet vapaiksi), takaisin otteeseen, kun käsi on tyhjä.
		if kind == "" and not santtu.has_grip("_r"):
			_mug.visible = true
			Ote.hold(santtu, "_r", _mug, MUKI_R, Vector3(0, 0.045, 0), {"pysty": 1.0})
		elif kind != "" and santtu.has_grip("_r"):
			Ote.release(santtu, "_r", true)
			_mug.visible = false
			santtu.add_child(_mug)
	if kind == "":
		return
	tyo = SanttuTyo.tee(santtu, kind, kohde)
	if kind == "kirves":
		tyo.nouto = santtu.transform.affine_inverse() * (global_transform.affine_inverse() * _nouto.global_position)
	for n: Node3D in _tyokalut.get(kind, []):
		if n.visible:
			n.visible = false
			_tyokalu_kaytossa.append(n)


## Kävelykorkeus: laiturilla ja savusaunan terassilla kansi, vedessä pinta (ei pohja), muuten maa.
func walk_y(x: float, z: float) -> float:
	if dock_body != null and absf(x - DOCK_LOCAL.x) < 0.9 and z > dock_body.position.z - 0.6 and z < DOCK_LOCAL.z + 1.2:
		return dock_body.position.y + 0.27
	# Savusaunan terassi ja sen portaat (-X): kansi on maan yläpuolella.
	var sx := x - SAUNA_C.x
	var sz := z - SAUNA_C.z - SAUNA_SIZE.y / 2.0
	var reuna := -SAUNA_SIZE.x / 2.0 - 0.17
	if sauna_base != 0.0 and sz > 0.0 and sz < SAUNA_TERRACE + 0.1:
		if absf(sx) < -reuna:
			return sauna_base
		if absf(sz - 0.75) < 0.6 and sx < 0.0 and sx > reuna - _sauna_portaat.x:
			return maxf(sauna_base - _sauna_portaat.y * (reuna - sx) / _sauna_portaat.x, pinta_h(x, z))
	var wi := water_at(x, z)
	if wi >= 0:
		return water_level(wi)
	return pinta_h(x, z)


## Näkyvä maanpinta (mökin kehys): jaetun maailman maasto ja sen päällä pihan ja kivikasan hiekka (vaala.gd _build_mokki_yard),
## nurmikolla maa.
## h() on mökin oma karkea korkeusmalli, joka eroaa näkyvästä maasta paikoin 10 cm.
func pinta_h(x: float, z: float) -> float:
	var hiekalla := shared != null and ((Vector2(x, z) - HIEKKA_KESKI) / HIEKKA_SADE).length() < 1.0 and not LAWN_RECT.has_point(Vector2(x, z))
	if shared != null and not hiekalla:
		var k := Vector2(x - KIVIHIEKKA_C.x, (z - KIVIHIEKKA_C.z) / 0.9)
		hiekalla = k.length() < kivihiekan_reuna(k.angle())
	return ground_h(x, z) + (HIEKKA_NOSTO if hiekalla else 0.0)


## Onko Santtu poissa kannolta (kävelee tai katsoo jotain hommaa).
func santtu_out() -> bool:
	return _santtu_away or _santtu_walking


## Onko Santtu perillä katsomassa (ei kävele).
func santtu_arrived() -> bool:
	return _santtu_away and not _santtu_walking


## Kävelevä Santtu pysähtyy ottamaan kahvia, kun pelaaja (maailman piste p) tuo kupin lähelle (V-652). INF = ei kuppia.
const KAHVI_D := 6.0
var _santtu_kahvi := Vector3.INF


func santtu_odota(p: Vector3) -> void:
	_santtu_kahvi = Vector3.INF
	if p != Vector3.INF and built:
		var l := to_local(p)
		if Vector2(l.x - santtu.position.x, l.z - santtu.position.z).length() < KAHVI_D:
			_santtu_kahvi = l


func _start_walk() -> void:
	if _santtu_path.is_empty():
		return
	if not _santtu_walking:
		santtu.position.y = walk_y(santtu.position.x, santtu.position.z)
		santtu.play("Walk", 0.2)
	_santtu_walking = true


func _santtu_tick(delta: float) -> void:
	var pois := santtu_poissa()
	if pois != _poissa:
		_poissa = pois
		if not pois:  # palasi asioilta: näkyviin (nimi oppaiden asetuksen mukaan, kuten B.guide)
			santtu.visible = true
			_bubble.visible = true
			_name_label.visible = Settings.get_v("show_guides")
	if pois:
		santtu.visible = false
		_bubble.visible = false
		_name_label.visible = false
		_bubble.text = ""
		return
	if _santtu_walking and _santtu_kahvi != Vector3.INF:
		if santtu.current() != "Idle":
			santtu.play("Idle", 0.2)
		var kp := _santtu_kahvi - santtu.position
		santtu.rotation.y = lerp_angle(santtu.rotation.y, B.yaw_to(Vector3(kp.x, 0, kp.z)), minf(delta * 5.0, 1.0))
	elif _santtu_walking:
		if santtu.current() != "Walk":
			santtu.play("Walk", 0.2)
		var target: Vector2 = _santtu_path[0]
		var p := Vector2(santtu.position.x, santtu.position.z)
		var d := target - p
		var step := SANTTU_WALK * delta
		if d.length() <= step:
			p = target
			_santtu_path.pop_front()
		else:
			p += d.normalized() * step
		if d.length() > 0.01:
			santtu.rotation.y = B.yaw_to(Vector3(d.x, 0, d.y))
		santtu.position = Vector3(p.x, walk_y(p.x, p.y), p.y)
		if _santtu_path.is_empty():
			_santtu_walking = false
			if _santtu_away:
				santtu.rotation.y = B.yaw_to(_santtu_look - santtu.position)
				santtu.play("Idle", 0.3)
			else:
				santtu.position = santtu_seat()
				santtu.rotation.y = B.yaw_to(kanto_etu(SANTTU_LOCAL))
				santtu.play("Sitting_Idle", 0.3)
	# Puhekupla ja nimi seuraavat Santtua (istuessa matalammalla).
	var sitting: bool = santtu.current().begins_with("Sitting")
	_bubble.rest = santtu.position + Vector3(0, 1.4 if sitting else 2.05, 0)  # bubble.gd palauttaa paikan restiin
	_bubble.position = _bubble.rest
	_name_label.position = santtu.position + Vector3(0, 1.1 if sitting else 1.85, 0)


## Santtu Kaisuan pellolla apumiehenä (kaisua.gd helper_changed): mökin Santtu, kupla ja nimi piiloon ajon ajaksi.
func santtu_away(on: bool) -> void:
	if santtu == null:
		return
	santtu.visible = not on
	_bubble.visible = not on
	_name_label.visible = not on


## Pihapingis alkaa (on) tai loppuu: Santtu ja mailat ovat ottelussa (pingis_game.gd), joten pihalta ne ovat piilossa.
func pingis_kaynnissa(on: bool) -> void:
	if on and puuhat.working():  # kesken jäänyt puuha loppuun ennen piilotusta: työkalut takaisin paikoilleen
		puuhat.enabled = false
		puuhat._abort()
	santtu_away(on)
	for n: Node3D in _pingis_mailat:
		n.visible = not on


## Näkyvä maa pihapingiksen kentällä: x kentän pituus ja z leveys köyden keskeltä.
func pingis_maa(x: float, z: float) -> float:
	return pinta_h(PINGIS_KENTTA.x + x, PINGIS_KENTTA.z + z)


## Kävely seis (minipeli ottaa Santun katsojaksi).
func santtu_stop() -> void:
	_santtu_path.clear()
	_santtu_walking = false


# --- Santun reitinhaku ------------------------------------------------------------------------
# Esteruudukko (NAV_CELL m) pihan ja lähimetsän yltä (idässä tervahaudalle asti): rakennukset, pihan esineet, puut (metsä ja
# pihan männyt) ja vesi ovat esteitä, laituri on kulkukelpoinen. Reitti A*:lla (8 suuntaa) ja suoristetaan näköyhteyksillä.

const NAV_CELL := 0.5
const NAV_LO := Vector2(-62.0, -46.0)
const NAV_HI := Vector2(80.0, 64.0)
const NAV_BODY := 0.3  # Santun säde esteiden ympärillä
var _nav := PackedByteArray()  # 1 = este
var _nav_n := Vector2i.ZERO


func _nav_build() -> void:
	_nav_n = Vector2i(ceili((NAV_HI.x - NAV_LO.x) / NAV_CELL), ceili((NAV_HI.y - NAV_LO.y) / NAV_CELL))
	_nav.resize(_nav_n.x * _nav_n.y)
	_nav.fill(0)
	# Vesi esteeksi (laituria lukuun ottamatta).
	for j in _nav_n.y:
		for i in _nav_n.x:
			var c := NAV_LO + (Vector2(i, j) + Vector2(0.5, 0.5)) * NAV_CELL
			if in_water(c.x, c.y) and not _on_dock(c):
				_nav[j * _nav_n.x + i] = 1
	# Rakennukset ja pihan esineet (suorakaiteet: keskipiste, koko).
	var boxes := [
		[Vector2(0.4, -0.1), Vector2(12.4, 8.1)],  # mökki kuisteineen ja portaineen
		[Vector2(5.9, 19.1), Vector2(3.6, 3.1)],  # savusauna (terassi on kulkukelpoinen)
		[HUUSSI_LOCAL2(), Vector2(1.5, 1.5)], [Vector2(KOMPOSTI_LOCAL.x, KOMPOSTI_LOCAL.z), Vector2(1.6, 1.6)],
		[Vector2(-12.6, 17.3), Vector2(1.6, 1.0)], [Vector2(-13.1, 19.0), Vector2(1.8, 0.9)],  # savustin ja keittiötaso
		[Vector2(-15.9, 19.6), Vector2(2.6, 0.6)],  # halkopino
		[Vector2(PUU_SAW_LOCAL.x, PUU_SAW_LOCAL.z), Vector2(0.7, 1.5)],  # sahapukki
		[Vector2(PUU_SAW_LOCAL.x - 2.6, PUU_SAW_LOCAL.z + 1.0), Vector2(1.1, 3.1)],  # tukkipino
		[Vector2(HUNT_LOCAL.x, HUNT_LOCAL.z), Vector2(1.2, 1.0)],  # metsästyslava
		[Vector2(TUB_LOCAL.x - 2.2, TUB_LOCAL.z - 2.4), Vector2(1.7, 0.45)], [Vector2(TUB_LOCAL.x + 2.4, TUB_LOCAL.z - 2.4), Vector2(1.7, 0.45)],
		[Vector2(TUB_LOCAL.x - 2.6, TUB_LOCAL.z + 1.0), Vector2(1.7, 0.45)],  # penkit paljun ympärillä
	]
	for bx in boxes:
		_nav_rect(Rect2(bx[0] - bx[1] / 2.0, bx[1]).grow(NAV_BODY))
	# Pyöreät esteet: palju, nuotiopaikka, pölkky, pingiskanto, RC-helikopterin alusta ja kanisteri, tikkataulun mänty, mopo, pumppu, terassin tolpat.
	var circles := [[TUB_LOCAL, 1.25], [NUOTIO_LOCAL, 0.65], [PUU_CHOP_LOCAL, 0.4], [PUU_CHOP_LOCAL + PUU_KARRY, 0.28], [TERVA_LOCAL, 1.9], [PINGIS_LOCAL, 0.32], [DRONE_LOCAL + Vector3(0.35, 0, 0), 1.2],
		[DART_TREE, 0.35], [MOPO_LOCAL, 0.8], [pump_local(), 0.35], [Vector3(2.1, 0, 18.2), 0.15], [Vector3(2.1, 0, 20.0), 0.15],
		[KITCHEN_LOCAL + Vector3(-1.8, 0, 0.6), 0.1], [KITCHEN_LOCAL + Vector3(1.2, 0, 0.6), 0.1],
		[KITCHEN_LOCAL + Vector3(-1.8, 0, 3.4), 0.1], [KITCHEN_LOCAL + Vector3(1.2, 0, 3.4), 0.1]]
	for c in circles:
		_nav_circle(Vector2(c[0].x, c[0].z), c[1] + NAV_BODY)
	for b in map_data().buildings:  # itäpuolen naapurit (oman pihan rakennukset ovat yllä omilla mitoillaan)
		var mid := Vector2.ZERO
		for v in b.poly:
			mid += v / float(b.poly.size())
		if mid.x > 32.0 and mid.x < NAV_HI.x + 10.0 and mid.y > NAV_LO.y - 10.0 and mid.y < NAV_HI.y + 10.0:
			var r := Rect2(mid, Vector2.ZERO)
			for v in b.poly:
				r = r.expand(v)
			_nav_rect(r.grow(NAV_BODY))
	# Puut: metsä ja pihan männyt rungon säteellä.
	for f in _forests:
		var d: PackedFloat32Array = f.data_a
		for k in range(0, d.size(), 4):
			var x := d[k]
			var z := d[k + 2]
			if x < NAV_LO.x or z < NAV_LO.y or x > NAV_HI.x or z > NAV_HI.y or d[k + 3] < 1.5:
				continue
			_nav_circle(Vector2(x, z), 0.22 + NAV_BODY)


static func HUUSSI_LOCAL2() -> Vector2:
	return Vector2(HUUSSI_LOCAL.x, HUUSSI_LOCAL.z)


func _on_dock(p: Vector2) -> bool:
	return dock_body != null and absf(p.x - DOCK_LOCAL.x) < 0.7 and p.y > dock_body.position.z - 1.0 and p.y < DOCK_LOCAL.z + 0.6


func _nav_rect(r: Rect2) -> void:
	var i0 := maxi(0, floori((r.position.x - NAV_LO.x) / NAV_CELL))
	var j0 := maxi(0, floori((r.position.y - NAV_LO.y) / NAV_CELL))
	var i1 := mini(_nav_n.x - 1, floori((r.end.x - NAV_LO.x) / NAV_CELL))
	var j1 := mini(_nav_n.y - 1, floori((r.end.y - NAV_LO.y) / NAV_CELL))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			_nav[j * _nav_n.x + i] = 1


func _nav_circle(c: Vector2, r: float) -> void:
	var i0 := maxi(0, floori((c.x - r - NAV_LO.x) / NAV_CELL))
	var j0 := maxi(0, floori((c.y - r - NAV_LO.y) / NAV_CELL))
	var i1 := mini(_nav_n.x - 1, floori((c.x + r - NAV_LO.x) / NAV_CELL))
	var j1 := mini(_nav_n.y - 1, floori((c.y + r - NAV_LO.y) / NAV_CELL))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var q := NAV_LO + (Vector2(i, j) + Vector2(0.5, 0.5)) * NAV_CELL
			if q.distance_to(c) < r:
				_nav[j * _nav_n.x + i] = 1


## Kävelyminipelin (tervahauta_game.gd) askel: vapaa, jos esteruudukossa ei ole estettä. Haudan oma esteympyrä
## ohitetaan (pelin kävelyrengas rajaa sen).
func walk_free(x: float, z: float) -> bool:
	if _nav.is_empty() or Vector2(x, z).distance_to(Vector2(TERVA_LOCAL.x, TERVA_LOCAL.z)) < 2.7:
		return true
	return _free(_cell(Vector2(x, z)))


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - NAV_LO.x) / NAV_CELL), floori((p.y - NAV_LO.y) / NAV_CELL))


func _free(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _nav_n.x and c.y < _nav_n.y and _nav[c.y * _nav_n.x + c.x] == 0


func _center(c: Vector2i) -> Vector2:
	return NAV_LO + (Vector2(c) + Vector2(0.5, 0.5)) * NAV_CELL


## Lähin vapaa ruutu (alku- tai kohdepiste voi olla esteen vieressä tai sisällä, esim. kanto).
func _nearest_free(c: Vector2i) -> Vector2i:
	if _free(c):
		return c
	for r in range(1, 12):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if maxi(absi(di), absi(dj)) == r and _free(c + Vector2i(di, dj)):
					return c + Vector2i(di, dj)
	return c


## Näkyykö b a:sta esteiden yli (puolen ruudun askelin).
func _sight(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / (NAV_CELL * 0.2)))
	for k in range(1, n):
		if not _free(_cell(a.lerp(b, float(k) / n))):
			return false
	return true


## Reitti a -> b esteiden ohi (A*, 8 suuntaa, suoristus). Alueen ulkopuolella suora viiva.
func _route(a: Vector2, b: Vector2) -> Array:
	if _nav.is_empty():
		_nav_build()
	var inside := func(p: Vector2) -> bool:
		return p.x > NAV_LO.x and p.y > NAV_LO.y and p.x < NAV_HI.x and p.y < NAV_HI.y
	if not inside.call(a) or not inside.call(b):
		return [b]
	var sc := _nearest_free(_cell(a))
	var gc := _nearest_free(_cell(b))
	if _sight(a, b) and _free(_cell(a)) and _free(_cell(b)):
		return [b]
	var w := _nav_n.x
	var start := sc.y * w + sc.x
	var goal := gc.y * w + gc.x
	var g := {start: 0.0}
	var came := {}
	var heap: Array = [[0.0, start]]
	var closed := {}
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	var found := false
	var guard := 0
	while not heap.is_empty() and guard < 60000:
		guard += 1
		var cur: int = _heap_pop(heap)[1]
		if cur == goal:
			found = true
			break
		if closed.has(cur):
			continue
		closed[cur] = true
		var cc := Vector2i(cur % w, cur / w)
		for dv in dirs:
			var nc: Vector2i = cc + dv
			if not _free(nc):
				continue
			if dv.x != 0 and dv.y != 0 and (not _free(Vector2i(cc.x + dv.x, cc.y)) or not _free(Vector2i(cc.x, cc.y + dv.y))):
				continue  # ei kulmien yli
			var ni := nc.y * w + nc.x
			var ng: float = g[cur] + (1.4142 if dv.x != 0 and dv.y != 0 else 1.0)
			if ng < g.get(ni, INF):
				g[ni] = ng
				came[ni] = cur
				var dx := absi(nc.x - gc.x)
				var dy := absi(nc.y - gc.y)
				_heap_push(heap, [ng + maxi(dx, dy) + 0.4142 * mini(dx, dy), ni])
	if not found:
		return [b]
	var cells: Array = []
	var k := goal
	while k != start:
		cells.push_front(_center(Vector2i(k % w, k / w)))
		k = came[k]
	cells.append(b)
	# Suoristus: hypätään suoraan kauimpaan näkyvään pisteeseen.
	var out: Array = []
	var from := a
	var i := 0
	while i < cells.size():
		var j := cells.size() - 1
		while j > i and not _sight(from, cells[j]):
			j -= 1
		out.append(cells[j])
		from = cells[j]
		i = j + 1
	return out


func _heap_push(h: Array, item: Array) -> void:
	h.append(item)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if h[p][0] <= h[i][0]:
			break
		var t: Array = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


func _heap_pop(h: Array) -> Array:
	var top: Array = h[0]
	var last: Array = h.pop_back()
	if h.is_empty():
		return top
	h[0] = last
	var i := 0
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var m := i
		if l < h.size() and h[l][0] < h[m][0]:
			m = l
		if r < h.size() and h[r][0] < h[m][0]:
			m = r
		if m == i:
			break
		var t: Array = h[m]
		h[m] = h[i]
		h[i] = t
		i = m
	return top


# --- Katsojarajapinta kodan minipeleille (kota_minigame.gd): mökillä katsojana Santtu --------

func watcher_node(_who: String) -> Node3D:
	return santtu


func watcher_bubble(_who: String) -> Label3D:
	return _bubble


func watcher_say(_who: String, text: String, seconds: float) -> void:
	_bubble.text = "Santtu: " + text if text != "" else ""
	_bubble_t = seconds


## Laiturin lankku: viistetyt reunat, puun syyt ja oksankohta (seed pitää kuvion samana). Ohuet laudat eivät heitä
## varjoa: varjokartta piirtäisi niiden reunoihin sahalaidan.
static func deck_plank(parent: Node3D, pos: Vector3, col: Color, seed_i: int, size := Vector3(1.46, 0.02, 0.42)) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	MokkiUlko.lankku(p, size, col, seed_i).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
