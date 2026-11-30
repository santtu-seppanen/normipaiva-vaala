# Avoimet viat ja puutteet

Tänne kirjataan kaikki tiedossa olevat, vielä korjaamattomat viat ja puutteet, jotta myöhemmät sessiot löytävät ne.
Sääntö on `CLAUDE.md`:ssä ("Avoimet löydökset"). Korjattu rivi poistetaan tästä ja kirjataan commit-viestiin tai
asianomaiseen docs-osioon. Rivi: tunnus, alue, oire, syy (tai arvaus), toisto (testi tai paikka), vakavuus ja lähde.

Vakavuus: **iso** = peli rikki tai väärä tulos, **keski** = näkyvä vika tai testi punaisella, **pieni** = ulkonäkö- tai
viimeistelypuute (hyväksytty toistaiseksi, ei estä mainiin vientiä).

Tila: kirjattu 2026-11-29, main `ad3b328`. Käynnissä oleva kranaatinheitinpelin, Uiton laiturin ja Kajaanin
ruudunpäivityksen työ voi poistaa rivejä (ks. V-40…V-44, V-14 ja V-30). V-14 korjattu 2026-11-29 (ajoalueen
yhden ruudun lovi, `vaala.gd _fill_notches`; `--ajo=kohteet` 0 ongelmaa), V-30 päivitetty mittauksella.

## Kaksi karttaa (Neittävä ja Vaala)

| Tunnus | Vak. | Oire | Syy tai arvaus | Toisto |
|---|---|---|---|---|
| V-01 | keski | `scene kaksikarttaa` jumittuu satunnaisesti aikarajaan (600 s) paperikarttaa avattaessa Vaalaan saapumisen jälkeen. Kolme ajoa meni OK (2026-11-29), mutta jumi esiintyi myös mainissa ennen INF-datan korjausta. Toistui kahdesti peräkkäin 2026-11-29 klo 11 pääkansiossa (siinä myös toisen agentin keskeneräinen heitinpeli): viimeinen rivi `KK vaala paperikartta: 3 ruutua piirretty`, eli jumi on kuvan otossa (`shot` odottaa `frame_post_draw`) paperikartan ollessa auki. Erillisessä työpuussa (ad3b328 + `_fill_notches`) ja ilman sitä sama testi meni OK, joten ajoalueen muutos ei ole syy; kolmas pääkansion ajo klo 15 meni OK. Sama jumi `scene kajaani_juna` -ajossa 2026-11-29 klo 19.52: aikaraja Kajaanin paperikartan kuvassa (`_kajaani_kartta`, `frame_post_draw`), uusinta klo 20.04 OK. | Juurisyy todistamatta. Paperikartan ääretön parkkidata (`_road_link`) on korjattu, mutta ei todistettu syyksi. | `aja.sh scene kaksikarttaa` toistuvasti; testi tulostaa paperikartan avauksen vaiheet. |
| V-02 | keski | `vaala_ajo --ajo=tiet`: kahdessa neljästä täydestä ajosta "reitti mökille" jäi pelin tilaan `cutscene` (noin 95 JUMIa, mopo ryömi). | Laukaisija tuntematon. Toistui 2026-11-29 (ajo 104015: tila `cutscene` 4,2 s reitin alusta kohdassa (8102, −5881), kesti 140 s, 97 JUMIa; seuraava ajo 0 ongelmaa). Tilan vaihdon rivi tulostaa nyt myös kellon, viestin ja `cutscene.busy`. | `aja.sh scene vaala_ajo --ajo=tiet` useita kertoja. |
| V-03 | pieni | Mopo, joka on jätetty toiselle kartalle, näkyy väärässä paikassa. | `mopo_trip` piilottaa vain aktiivisen kartan rakenteet; parkkimopoa ei siirretä. | Aja mopolla rajan yli ja jätä mopo; vaihda karttaa jalan. |
| V-04 | pieni | Rajan cutscenessa otsikko peittää kuskin yläkehon 2,5 s. | Otsikon sijoitus. | `scene kaksikarttaa`, kuvat `kuva_cutscene_*`. |
| V-06 | pieni | Vaalan datan järviseudun kuvaus (`mokki_map`) on yhä tiivistetty. | Neittävä sai oman 1:1-kuvauksen, Vaalan vanha jäi. Ei vaikuta, koska Vaalan kartta ei käytä sitä. | `assets/vaala/yksi/`; yhtenäistä tai poista. |
| V-07 | pieni | Katselmoinnin löydös 9: `world_at` voisi laskea Vaalan tien Neittäväksi (`REAL_RECTS[3]`). | Uusi 1:1-data ei mene päällekkäin (Vaala x 6600–9000, REAL_RECTS[3] x 120–720), varmaa laukaisijaa ei löytynyt. | Testi tulostaa ovet ja kisapaikat, jotka `world_at` luokittelisi Neittäväksi (nyt tyhjä). |
| V-56 | pieni | Mökin pihasta koilliseen poistetun vanhan tien kohdalla näkyy yhä vaalea, puuton kaista metsässä (tie, piennar ja tienvarren pelto on muutettu metsäksi). | Arvaus: leivotut puut (`assets/vaala/neittava/puut.bin`, `puut_teilta.py`) on poistettu vanhalta reitiltä, eikä `_mokki_yard_road` palauta niitä; mökin oma metsä ei täytä kaistaa. Pysyvä korjaus: reitin alku oikein leivontaan (`vaala_bake.py --neittava`) ja uusi leivonta. | `scene neittavan_tiet`, kuvat `kuva_piha_ita.png`, `kuva_piha_ylhaalta.png`. |
| V-57 | pieni | Neittäväntielle rajan B taakse pääsee Keskimmäisentien polkua (159, −521) pitkin tai metsän kautta ilman välianimaatiota. Silloin raja laukeaa vasta varaviivalla itäkäytävän päässä (600, −714). | Raja B on lyhyt viiva (±22 m), koska Keisarintie kulkee 30 m sivussa. Varaviiva estää jumin, mutta käytävä B:n takana on turha ajomatka. | Aja polkua Keskimmäisentieltä Neittäväntielle. Ei automaattista testiä. |
| V-58 | pieni | Vaalan 1:1-datan tien näytteiden `s` sisältää vanhan, 15 m lyhyemmän pihatien. HUD:n matka ja välianimaation matka (`mopo_matka`) heittävät noin 15 m. | `assets/vaala/yksi` leivottiin vanhalla reitin alulla. Neittävän `s` lasketaan uudelleen ajossa. | Vertaa `raja_s()` ja Vaalan `real_s`. |
| V-59 | keski | `vaala_ajo --ajo=yhteys` (2026-11-29 20:14): Vaalan kartalla nimetön service-tie, jonka kaksi pistettä (8256, −6112) ja (8257, −6104) eivät ole ajettavia. Neittävän kartta 0 ongelmaa. | Arvaus: Vaalan keskustan samanaikainen työ (matkakeskuksen ja Zabukin `_bld_polys`, `vaala.gd _build_matkakeskus`) poistaa ajoalueesta myös tien. Neittävän rajan ja mökin tien muutokset eivät koske Vaalan karttaa. | `aja.sh scene vaala_ajo --ajo=yhteys` |
| V-08 | keski | Latausaika kasvoi: Mökki-lataus 15 s → noin 20 s (kaksi karttaa), V2:n jälkeen työkopiossa 23–27 s (Vaalan rakennus ~13 s, Kyltit-vaihe 4,1 s, aiemmin 13 ms). | Molemmat kartat rakennetaan käynnistyksessä; Vaalan kyltit uudessa datassa. | `tools/testit/aja.sh --ei-kuvia --kiintea tscn tools/testit/lataus.tscn <kansio> --ajastus`. Idea: Vaalan rakennus laiskasti tai taustalle. |

## Vaalan 1:1-kartta (V2)

| Tunnus | Vak. | Oire | Syy tai arvaus | Toisto |
|---|---|---|---|---|
| V-10 | keski | `vaala_raja` löytää kävelylähdön vain lavalta ja kahdesta sivutien päästä, ei päätieltä. | Katuverkko ja vesi katkaisevat suorat linjat. | `aja.sh tscn tools/testit/vaala_raja.tscn`. |
| V-11 | pieni | Apteekki rakennettu ilman esikuvaa (kuvaa ei löytynyt), laserpuut peittävät julkisivun osin. Kirkon kirkkosalin paikka pohjan sisällä on arvio (OSM ei erottele). | Esikuva puuttuu. | `--scene=vaalakierros` (`*_julkisivu`). |
| V-12 | pieni | Uiton laituri ei ole OSM-kohde: lähimmässä loivassa rannassa 185 m Uitontien päästä. Satamaan (6 m) ja Uitolle (47 m) lisätty sorapätkät; Lavan parkki aidan ulkopuolella. | OSM:ssä ei kohdetta. | `docs/kehitys.md` "Vaalan kartta 1:1". |
| V-13 | pieni | Satamatestin autopilotti jumittuu 48 m laiturin päähän; testi ei kirjaa vikaa. | Autopilotin reitinhaku laiturilla. | `aja.sh scene satama`. |
| V-15 | pieni | Ajoalueen välimuistin avain (`vaala.gd _drive_key`) ei sisällä puiden paikkoja, vaikka `_fill_notches` jättää lovet puunrunkojen kohdalle: jos puut muuttuvat (raivaus, `puut.bin`), vanha maski jää käyttöön, kunnes `DRIVE_CACHE_VERSION` nostetaan. | Avaimeen ei lisätty puiden tiivistettä (hidas laskea joka käynnistyksessä). | Muuta puuaineistoa ja aja `--ajo=kohteet`; kehityksessä nosta versio. |
| V-53 | pieni | Matkakeskuksen malli on suora 46 m runko, OSM-pohja (508285476) on taittunut 54 m: kaakkoon kääntyvän siiven kärki jää mallin ulkopuolelle, ja julkisivun edustan bussipysäkin polku on leikattu pois (tilalle mallin oma kivetys; mallin pysäköidyt autot jätetty pois 1:1-datassa, koska OSM:n huoltotie kulkee julkisivun edessä). | Vanha malli (`_build_matkakeskus`) on mitoitettu suoralle 46 m:n rungolle. | `scene vaalakierros`, `kuva_matkakeskus*.png`. |
| V-54 | pieni | Vaalan taksi Kajaaniin lähtee K-Marketin taksitolpalta, vaikka OSM:n taksiasema (4977182671) on matkakeskuksella. Päätös: siirretäänkö tolppa (docs, retket, testit viittaavat K-Marketiin). | Pelin suunnittelu ennen 1:1-karttaa. | `scene kmarket_vaala`. |
| V-55 | pieni | Pelin Gasthaus on OSM 534430535 (merkinnätön talo matkakeskuksen lounaispuolella); OSM:n huomautuksen mukaan oikea Gasthaus Vaala oli Vaalantie 13:ssa (508285446, Siitarin länsipuolella). Päätös: siirretäänkö. | Vanhan tiivistetyn datan valinta. | `vaala.gd GASTHAUS_ID`. |

## Helena ja sauna

| Tunnus | Vak. | Oire | Syy tai arvaus | Toisto |
|---|---|---|---|---|
| V-20 | pieni | Helena ei näy jalan ollessa (kyytiläinen piilotetaan) eikä saunan jälkeen Uitolla. | Suunniteltu rajaus, ei viimeistelty. | `scene helena_vaala`. |
| V-21 | pieni | Vanhassa saunakohtauksessa Helenalla näyttää olevan sukat ja lenkkarit jalassa. | Vanha vika `cutscene.gd`-saunassa. | `scene sahanranta --helena`, kuva `sauna_*`. |
| V-22 | pieni | Mökin savusaunan kuvissa 18–21 etualan verkkarihahmo peittää istuvan Santun osin. | Vanha kameran rajaus. | mökin savusaunan testi (`scene mokkisauna` tms.). |
| V-23 | pieni | Pelaajan oma ajoasento mopolla: jalat 6,6 cm tangon sisällä. | Vanha asento. | `scene asennot` / mopokuvat. |

## Kajaani ja varuskunta

| Tunnus | Vak. | Oire | Syy tai arvaus | Toisto |
|---|---|---|---|---|
| V-30 | pieni | Kajaanin keskusta mitattu (Keski, 1280 × 720, MacBook): ka 7,1–8,8 ms (ennen ikkuna-multimeshien ruutujakoa 6,9–10,3, mediaanit n. 8,5 vs. 7,3), piirtokutsut ka 605–645 (ennen 350–550, n. +40 %); yksittäiset 20–50 ms:n piikit sekä ennen että jälkeen. Heikolla koneella ja varuskunnassa mittaamatta. | 120 m:n ikkuna-, ovi- ja puiteruudut lisäävät piirtokutsuja; piikit ovat uusien kohteiden ensipiirtoja (arvaus). Korjausta ei tehty, koska keskiarvo on alle 16,7 ms; idea: isommat ruudut kauempana tai varjot pois ikkunoilta. | `aja.sh scene kajaani_fps` (luvut `docs/kehitys.md`). |
| V-31 | pieni | Varuskunnan vartiomies on värjätty perushahmo, ei M62-asu. | Asu puuttuu. | `scene varuskunta`. |
| V-32 | pieni | Jääkärimuistomerkin edessä seisoo puu. | Puun raivaus puuttuu. | `scene kajaani_kuvat`. |
| V-33 | pieni | Kasarmien nimet ovat 90-luvun arvioita; varuskunnan rakennuksista ei esikuvakuvaa. | Lähteet. | `tools/kartta/varuskunta.py`. |
| V-34 | pieni | Yöpyminen Kajaanissa: ei testikohtausta (kelloa ei voi asettaa argumentilla). | Testi puuttuu. | — |
| V-35 | pieni | `scene kajaani_kuvat` näytti VIKA kuvia=0, kun kuvakansio oli scratchpad (aja.sh ei laske muualle tallennettuja kuvia). Koodissa ei vikaa. | Testin ajotapa. | Aja oletuskansioon. |
| V-36 | pieni | Asemakadulla (paikallinen −25, −267) korkeusmallissa noin 4 m korkea, 8 m leveä harjanne (rinteet 52°): katu nousee kuin ramppi. Mopo pääsee yli vain, koska Kajaanin mopon `floor_max_angle` on 62°. | Arvaus: MML:n korkeusmallissa silta tai alikulun kansi, jota kadun leivonta ei tasoita. | `aja.sh scene kajaani_mopo` (rivi `KM jyrkin kohta`); kuva `kuva_katu`. |
| V-37 | pieni | Kajaanin mopo: kuuloetäisyyden, tutkan ja poliisin sääntöjä ei ole (Vaalan järjestelmät eivät ulotu Kajaaniin), eikä kännissä kaatumista, auton osumaa tai liikennettä ajeta testissä (`kajaani_mopo` pysäyttää autot). | Rajattu pois, oletus kirjattu `docs/pelin-sisalto.md`:hen. | Pelaa: Kajaanissa kännissä mopolla / autoa päin. |
| V-38 | pieni | Vaalan mopo ei siirry aseman eteen junaan noustessa: jos se jätettiin muualle Vaalassa, paluuviesti "Mopo odottaa aseman edessä" ei pidä paikkaansa, vaikka Kajaanissa mopo on aina aseman edessä. | Vaalan puolta (vaala.gd, laituri) ei muutettu yhteiskäytön takia. | Jätä mopo Vaalaan kauas asemasta, juna Kajaaniin ja takaisin. |
| V-39 | pieni | Lasien poiston jälkeen huomattu, ei lasien syytä: Pentin viikset näkyvät kasvokuvassa kahtena pystyrakona nenän alla (harja on enimmäkseen kasvojen sisällä), ja Kolmion mummon permanentti on rengas, jonka keskeltä paistaa kalju päälaki. | Arvaus: kiinnityspaikka ja mittasuhteet vanhat (`looks.gd add_pentti`, `add_perm`). | `aja.sh tscn tools/testit/lasit_kuvat.tscn`, kuvat `pentti_edesta`, `kolmio_mummo_vino`. |
| V-65 | pieni | Kaupunginteatterin (−611) uloketornin katto on kuvaa suorempi (kellomainen kaari loivempi), ja viisto kulmaseinä on kuvaa kapeampi (pelissä leikkaus 1,6 m kummastakin seinästä). | Katto kahdesta kartiosta; viiston leveys arvioitu kuvasta. | `kajaani_kuvat --vain=teatteri_vrt`, kuva `teatteri_torni`. |
| V-66 | pieni | Teatterin räystäältä puuttuvat leveä ulottuma ja konsolit, poikkipäädyltä pitsikoristeet; graniittijalka näyttää valaistuksessa liilalta (oikea ruskeanharmaa); seinä on suhteessa matalampi kuin kuvassa. | Yleinen talorakentaja (_gable/_hip_any) ei tee konsoleita; koristeet tekemättä. | `kajaani_kuvat --vain=teatteri_vrt`. |
| V-67 | pieni | Kaupungintalon pohjan (571430612) jaossa teatteriksi jäi pois 68 m²:n pala. | `split_buildings` säilyttää vain suurimman palan; pala on Pohjolankadun siiven ja kaupungintalon välinen lovi. | `tools/kartta/kajaani.py` SPLITS 571430612, tuloste `talojako: 68 m2 pala jää pois`. |
| V-68 | pieni | Ämmäkosken voimalaitos ja pato: massat laserista 2020 ja ulkoasu Commons-kuvista 2014–2021 (ja 1918), 90-luvun asu tarkistamatta (rappauksen sävy, kaiteet, kytkinkenttä voivat olla myöhempiä; 2000-luvun logo jätetty pois). Tulokanavan kansi ja portaalit ovat yksinkertaistettuja (kuvissa välppä, kopit ja kaksi portaaliriviä). Testikamera alajuoksun puolelta jää rantapenkan sisään (alajuoksun puoli näkyy kuvassa `pato_amma`). | 90-luvun kuvaa ei löytynyt. | `kajaani_kuvat --vain=voimala_amma,pato_amma`. |
| V-69 | pieni | Katukalusteita tarkistamatta suurennetusta kuvasta: parturitolpat (City Bingo −202) ja PEPSI-kiekko (−126) ovat kuvissa liian pieniä; A-telineet ovat Kauppakadun nurmikaistalla ja näkyvät testikuvissa vain sivulta. Brahen asento (käsi lanteella, toinen miekalla) kuvattu vain takaa. | Testikamerat liian kaukana tai väärällä puolella. | `kajaani_kuvat --vain=julkisivu_-202,julkisivu_-126,kalusteet,patsas_pietari`. |
| V-70 | pieni | Kioski puuttuu Kajaanin keskustasta (havainnot: 90-luvun kioski nimettömänä); paikasta ei ole lähdettä. | Lähde puuttuu. | — |
| V-71 | pieni | Commons-vertailu 2026 (`kajaani_kuvat --vrt`): Satamakatu 2 (643051581) puuttuu poikkipääty ja kattoikkunat; Kauppakatu 9 (230997611) puuttuvat pystynauhat ja tumma graniittinen liikekerros; Kauppakatu 15 (233174789) puuttuu ruskea ulkoneva räystäs; seminaarin (643050656) alimman kerroksen kaari-ikkunat ja lohenpunainen sokkeli puuttuvat; Lähetyskodin (532271490) kaari-ikkunat ja piiput puuttuvat; Koskikaran (243278927) iso ikkuna ja katos puuttuvat. | Yleinen talorakentaja ei tee näitä yksityiskohtia. | Kuvat `scratchpad/90luku` (ei repossa), vertailu `--vrt`. |
| V-72 | pieni | Commons-kuvien 90-luvun luokittelu (206 kuvaa) ja vertailu peliin on kesken: verrattu Karolineburg, seminaari, lyseo, Lussitupa, Lähetyskoti, Koskikara, Satamakatu 2, Kauppakatu 9/11/15, taidemuseo, Kansanpirtti, Kainuun museo; lyseon vertailukamera osuu yhä naapuritaloon. Epävarmat (48) ja Kaukametsä (16) tarkistamatta (rakennusvuosi). | Kesken. | `kajaani_kuvat --vrt=<json>`; luokittelu `scratchpad/arkit/tulos.json` (ei repossa). |
| V-73 | pieni | Kansanpirtin (670307938) KINO SISU -kyltti: elokuvateatteri toimi talossa 1981–2003 nimillä Bio Linna ja Kino Sisu (fi.wikipedia), mutta kumpi nimi oli käytössä 90-luvulla, ei selvinnyt; kyltin paikka ja ulkoasu on arvio (Commons-kuvissa 2011 ja 2025 vain KANSANPIRTTI TANSSISALIT). | Lähde puuttuu (Kainuun Sanomien arkisto, elokuvakerhon historiikki). | `kajaani_kuvat --vain=julkisivu_670307938`. |

## Kranaatinheitinpeli (KH2: lataus, apukeppi, cutscene ja sanamuodot 2026-11-29)

| Tunnus | Vak. | Oire | Syy tai arvaus | Toisto |
|---|---|---|---|---|
| V-40 | pieni | Ampuma-alueen kyltin paikka lasketaan nyt projisoimalla (`_place_sign`), ja testi tarkistaa levyn kulmat kameroissa wide, johtaja ja lataus. Asennot-lähikuvissa kyltti näkyy heittimen vieressä isona (paikka on lähellä asemaa). Täyttä ajoa uuden koodin kanssa ei saatu tehtyä (ks. V-44), joten kulmatarkistuksen tulosta ei ole. | Paikka valitaan pelikameroille, ei lähikuville. | `scene kranaatinheitin` (`kyltti kokonaan kuvassa`). |
| V-41 | pieni | Suuntaajan kamera valitaan niin, ettei suuntaajan kypärä peitä ruuveja (`suuntaaja_blockers`), puhekuplat väistävät toisiaan ehdokaspaikoilla ja lentokamera seuraa kranaattia sivulta. Näitä ei ole katsottu kuvista uuden koodin kanssa (täysi ajo puuttuu, V-44). | Korjaukset palautettiin muistista, kun tiedosto palautui HEAD-versioon kesken työn. | sama, kuvat `_krh_10_lento`, `_krh_21`…`_krh_24`. |
| V-42 | pieni | Ruutuaika 6,9–8,3 ms on mitattu testi-ikkunassa, ei Keski-asetuksella; kollimaattorinäkymä (toinen SubViewport, 420 px) lisää yhden piirron suuntauksen ajaksi. Komentosanat ja suuntalaatan geometria ovat pelin keksimiä tai käyttäjän kuvauksesta, eivät lähteestä. Heitin on 81 KRH 71. | Speksin riskit. | `docs/pelin-sisalto.md`, `docs/kehitys.md` (tulkinnat). |
| V-43 | keski | Polvillaan olevan lataajan kädet kranaatissa: ulottuvuus korjattu (ranne 0–2 mm tavoitteesta, kun lataaja on kohdassa (0,6; −0,6) ja kranaatin pyrstö 14 cm putken suun sisällä), mutta `Asento.solids` löysi sormia kranaatin sisältä. Syyarvio: läpimenotarkistus mittasi SurfaceTool-kranaatin säteen pariteetilla (luut olivat 5–12 cm akselista). Kranaatti tehtiin uudelleen umpinaisista kartioista; uusinta-ajoa ei saatu tehtyä (V-44). | Arvaus: mittaustapa, ei todellinen läpimeno. | `scene kranaatinheitin --krh=asennot`. |
| V-44 | keski | Koko `scene kranaatinheitin` -ajoa (johtaja, suuntaaja, cutscene 1/2/3, osumalaskenta, rikkeet) ei ole ajettu uuden mekaniikan kanssa: muiden agenttien keskeneräiset muutokset (`kajaani.gd`, `vaala.gd`) estivät käännöksen 15.09 jälkeen. Myöskään `scene varuskunta` ja `scene asennot --asento=0` ovat ajamatta. | Työkopio jaettu muiden kanssa. | `aja.sh scene kranaatinheitin`, `scene varuskunta`, `scene asennot --asento=0`. |

## Paperikartat (yhteinen piirto 2026-11-29, `paper_map.gd`)

| Tunnus | Vak. | Oire | Syy tai arvaus | Toisto |
|---|---|---|---|---|
| V-60 | keski | `scene paperikartat --osa=kaj` jäi kerran aikarajaan varuskunnan kartan ensimmäisessä kuvassa (Kajaanin kolme kuvaa ehti; viimeinen rivi `PK varuskunta`). Samalla koodilla edellinen ja seuraava ajo kävivät, ks. raportti. | Arvaus: sama kuin V-01 (kuvan otto jää odottamaan `frame_post_draw`:ia paperikartan ollessa auki, kone kuormitettu muiden agenttien ajoista). Ei todistettu. | `aja.sh scene paperikartat --osa=kaj`. |
| V-61 | pieni | Neittävän ja Vaalan maanpeite on porrasteinen lähellä (3–4 px/m): ajonaikainen ruudukko on karkeampi kuin Kajaanin 4 m, ja OSM-pohjat ovat vain mökin aineistossa. Kajaanin ja varuskunnan maanpeite on 4 m. | Neittävä–Vaala-ruudukon solukoko (`vaala.gd _cell`). Korjaus: tarkempi koodiruudukko vain kartalle tai alueet monikulmioina. | `scene neittavan_tiet`, `kuva_kartta_risteys.png`. |
| V-62 | pieni | Vaalan 1:1-kartalla näkyy 270 taloa 830:sta: reittivyöhykkeen karsinta (`vaala.gd _cull_buildings`) poistaa talot myös paperikartalta. Kajaanissa kaikki 1759 OSM-pohjaa. | Paperikartta käyttää ajonaikaista dataa. Korjaus: lue pohjat tie.json:sta erikseen kartalle. | `scene paperikartat --osa=nv`, `PK vaala` rivi. |
| V-63 | pieni | Sora- ja metsätiet ovat 1:1-zoomissa 5 px:n tummia viivoja (Vaalan vanha tyyli), Kajaanissa ja varuskunnassa samat tiet ovat ohuempia katuja OSM-leveyden mukaan; tienimet voivat tulla kahdesti Neittäväntiellä (mökin OSM ja Vaalan sivutie). | Neittävän tiet tulevat mökin aineistosta (`_draw_mokki_tracks`), ei yhteisestä tielistasta. | `scene paperikartat --osa=nv`. |
| V-64 | pieni | Kajaanin minikartta (`minimap.gd`) käyttää yhä leivottua `kartta.png`:tä (ei nimiä, ei varuskunnan suuntaa); paperikartta on vektoripiirto. | Rajattu pois (minikartan muutos ei ollut välttämätön). | Kajaanissa tutka. |

## Siivous ja päätettävät

| Tunnus | Vak. | Asia |
|---|---|---|
| V-50 | pieni | `Seat`/`Contact`/`Pose.sit`-istumajärjestelmää ei enää käytä mikään pelin istumapaikka (Saloiset poistettu, istujat käyttävät `Pose.seat`). Päätös: poista vai ota käyttöön. |
| V-51 | pieni | Poistetut vanhat asennot-testit (`h`, `lapimenot`): niiden ominaisuudet (junan riisunta, Saloisten istumapaikat) on poistettu pelistä. Istujien läpimenot kattavat `asennot c` ja `f`. |
| V-52 | pieni | `aja.sh`: worktree-ajoissa "valikko ja aamu" -vaihe kestää 37 s (worktreen välimuisti), joten latausaikoja ei voi verrata worktreen ja pääkansion välillä. |
