# Karttadata: mistä se tulee ja miten aluetta laajennetaan

Pelin mökki (Kaisuantie 62, Neittävä) ja Vaala on tehty oikeasta kartta-aineistosta. Kaikki lähteet
ovat avoimia; tällä sivulla kerrotaan, mistä data haetaan ja millä työkaluilla se muunnetaan peliin, jos aluetta
laajennetaan tai uusia alueita lisätään.

## Lähteet

| Mitä | Lähde | Lisenssi | Haku |
|------|-------|----------|------|
| Tiet, polut, rakennukset, metsät, pellot, suot, vedet, purot | OpenStreetMap | ODbL (© OpenStreetMap-tekijät) | `https://api.openstreetmap.org/api/0.6/map?bbox=<länsi>,<etelä>,<itä>,<pohjoinen>` (asteina, enintään 0,25 astetta² ja 50 000 solmua kerralla; isompi alue useana palana tai Overpass-rajapinnasta) |
| Maanpinnan korkeudet | Maanmittauslaitoksen korkeusmalli 2 m | CC BY 4.0 (© Maanmittauslaitos) | Kapsin peili `https://kartat.kapsi.fi/files/korkeusmalli/hila_2m/etrs-tm35fin-n2000/<R4>/<R41>/<R4132H>.tif` (6 × 6 km lehti, GeoTIFF, LZW-pakattu float32, n. 20–25 Mt) |
| Osoitteet ja paikat | OpenStreetMap / Nominatim | ODbL | `https://nominatim.openstreetmap.org/search?q=<osoite>&format=json` (Google Maps antaa tarkemman osoitepisteen, jos OSM:ssä on vain katu) |

Huomioita:
- Maanmittauslaitoksen omat rajapinnat vaativat API-avaimen; Kapsin peilistä saa samat lehdet ilman sitä.
- Muut korkeuslähteet ovat karkeampia: EU-DEM 25 m (OpenTopoData) ja Copernicus 90 m (Open-Meteo). SRTM ei kata
  tätä leveyttä.
- Lehden nimi ETRS-TM35FIN-koordinaateista (E, N): 1:200 000 -lehti = rivikirjain (K = N 6 570 000, 96 km välein:
  K L M N P Q R S T U V W X) ja sarake (4 = E 308 000–500 000, 192 km leveä). Jako neljään (numerot 1–4: 1 lounas,
  2 luode, 3 kaakko, 4 koillinen) kolmesti, lopuksi kahdeksaan 6 × 6 km lehteen (kirjaimet A–H sarakkeittain
  lännestä itään, kussakin ensin etelä, sitten pohjoinen). Esim. mökki E 484 018 N 7 153 382 = R4333D,
  kylä = R4132H, R4134B, R4141G, R4143A. Tarkista tulos lehden omasta sijaintitiedosta (GeoTIFF-tagi 33922),
  jonka `Tiff.Info()` tulostaa.

## Ajotavat: PowerShell tai Python

Jokaisesta ajoskriptistä on kaksi samaa tulosta tuottavaa versiota:

- **PowerShell** (Windows PowerShell 5.1, C# käännetään `Add-Type`llä): `mokki.ps1`.
- **Python 3** (vain standardikirjasto, ei numpyä eikä GDALia): `mokki.py`
  (yhteinen kirjasto `kartta.py`). Python-versiot tuottavat samat tiedostot tavu tavulta; LZW-purku puhtaalla
  Pythonilla on hitaampi (kylän korkeusmalli muutamia minuutteja).

## Mökki (scripts/mokki.gd, assets/mokki/kartta.json)

Mökin ympäristö (kävelyalue `AREA_MIN..AREA_MAX` mokki.gd:ssä: 400 m mökin ympäri ja pohjoiseen Salmisille ja
Keskimmäiselle, n. 1 × 2,15 km; näkyvä alue 550 m laajempi) on osoitepisteen kehyksessä (x itään, z etelään, metreinä;
origo 64.5054523 N, 26.6672225 E; lon × 111 320 × cos(lat), lat × 111 320). `kartta.json` tehdään kokonaan samoilla
työkaluilla kuin kylä: OSM-kohteet (myös metsät) samalla muuntimella, pihan tarkka ruudukko "dem" (300 × 300 m, 2 m)
ja kaukoalue "dem_far" (2 × 2 km, 8 m = mökin kaukomaaston ruutu) MML:n 2 m mallista (lehti R4333D kattaa koko
alueen) ja vesistöjen pinnat ("level") mallin tasoitetusta vedenpinnasta.

1. **OSM-ote**: `https://api.openstreetmap.org/api/0.6/map?bbox=26.6440,64.4955,26.6950,64.5280` (kaukoalue `FAR`
   mokki.py:ssä; PowerShell-versiot tekevät vielä vanhan 2 × 2 km alueen)
2. **Kartta**:
   - `powershell -File tools\kartta\mokki.ps1 -Lehdet <kansio> [-Osm <map.osm>]`
   - `python tools/kartta/mokki.py --lehdet <kansio> [--osm <map.osm>] [--out <tiedosto>]`

   Ilman OSM-otetta nykyiset kohteet säilyvät ja vain korkeudet ja pinnat lasketaan uudelleen.
3. **Suot**: `python mokki_suot.py --valimuisti <kansio>` (tässä kansiossa) lisää kävelyalueen kolme suota
   MML:n maastotietokannasta (lehti R4333L, kohdeluokat 35411 ja 35412) kohteiksi "bog". OSM:ssä niitä ei ole. Aja uudestaan,
   jos vaihe 2 tehdään uudella OSM-otteella: se korvaa kohteet. Hillapaikat (`mokki.gd forage_positions`) ovat näillä soilla.

Mökin ympäristössä OSM:n metsäkartoitus on vajaa (kävelyalue lähes kartoittamatta), joten `mokki.gd` pitää maaston
metsänä kaikkialla, missä ei ole peltoa, vettä, suota, tietä tai pihaa; metsäalueet ovat datassa tallessa.
Vanha `tools/mokki_kartta.py` (Overpass ja EU-DEM 25 m) on vielä repossa, mutta nämä työkalut korvaavat sen.

## Työkalut tässä kansiossa

| C# / PowerShell | Python | Tehtävä |
|---|---|---|
| `tm35.cs` | `kartta.py: tm35()` | WGS84/ETRS89 → ETRS-TM35FIN (JHS 197) |
| `tiff.cs` | `kartta.py: Tiff` | GeoTIFF-lukija (LZW, laatat) ilman GDALia |
| `mosaic.cs` | `kartta.py: Mosaic` | lehtien mosaiikki ja näytteistys |
| `osm.cs` | `kartta.py: Osm` | OSM-XML → kylän GDScript-vakiot tai mökin kartta.json-kohteet |
| `mokki_dem.cs` | `kartta.py: MokkiDem` | mökin korkeusruudukot ja vesistöjen pinnat |
| `mokki.ps1` | `mokki.py` | ajoskriptit |
| `tarkista_alueet.gd` | | aluemonikulmioiden kolmioituvuus (Godot) |

## Tarkka mallinnus: mökin metsä ja Vaalan mopomatka (tarkka.py)

Mökin ympäristö ja Vaalan mopomatka käyttävät samaa aineistoa kuin Oulujärven norpat:

| Mitä | Lähde |
|------|-------|
| Puut: paikka, pituus, latvuksen säde | MML:n laserkeilaus 2011 (Funet, `mml/laserkeilaus/2008_latest/2011/`): latvusmallin paikalliset maksimit; latvuston aukot täydennetään vain laserin näkemään latvustoon |
| Puulajit | Luken monilähteinen VMI 2023 (16 m), HTTP-aluepyynnöillä vain tarvittavat laatat |
| Rakennusten korkeudet | laserpisteet pohjapiirroksen sisältä (pienissä harja, isoissa katon taso) |
| Vaalan korkeudet | MML:n 2 m korkeusmalli (tie, sivut, keskusta ja kaukomaasto; ennen EU-DEM 25 m) |
| Vaalan pellot, suot, vedet ja rakennukset | maastotietokanta; keskustan rakennuksille OSM:n nimet, tyypit ja tunnisteet |

Python-riippuvuudet: `python3 -m venv venv && venv/bin/pip install -r tools/kartta/requirements.txt`.

- **Mökki**: `venv/bin/python tools/kartta/mokki_puut.py --cache <välimuisti>` → `assets/mokki/puut.bin`
  (puut mökin paikallisessa kehyksessä, maanpinta kuten `mokki.gd`:n `h()`) ja `assets/mokki/rakennukset.json`
  (naapurirakennusten harjakorkeudet OSM-tunnisteittain).
- **Vaala (vanha tiivistetty yhteinen maailma, poistettu; alla historiaa, skriptit `tools/vanhat/`)**: `venv/bin/python tools/vaala_bake.py --cache <välimuisti>` (tarkka aineisto `tools/kartta/vaala_tarkka.py`)
  → `assets/vaala/tie.json`, `maasto.bin` ja `puut.bin`. Puut siirretään tien suhteen pelin kehykseen kuten muutkin
  kohteet, tiivistetyllä välillä harvennettuna tiivistyksen suhteessa (metsän tiheys säilyy). Kaukomaaston metsä
  (650 m tiestä) on laserin valtapuita. Soratie mökiltä Neittäväntielle on tiivistetty `GRAVEL_K`-kertaisesti.
  Alikululta keskustaan Oulujoen ylitys (`TOWN_K`) ja itärannan pätkä keskustan portille (`EAST_K`, `TOWN_GATE`, ei
  taloja) on lineaarinen kaista: joki kapenee ja keskusta alkaa heti sillan jälkeen; lavan niemi (`vaala_lava.AREA_REAL`)
  ja keskusta ovat kumpikin 1:1 omalla siirrollaan (`lava_off`, `town_off`). Oulujärven lounainen lahti mökin
  puolella on maata (`lake_cut`, `LAKE_CUT_X`, `LAKE_CUT_Z`), järven selkä jatkuu niemeltä kaakkoon.
  Radan alikulku on leveä (`UNDER_OPEN` 13 m ajoradan reunasta) ja penger nousee aukon reunasta luiskana
  (`UNDER_SLOPE`) kannen alle; kansi pilareilla ja maatuet luiskien päällä (vaala.gd). Oulujoen ylityksessä rata
  nostetaan tiesillan tasoon (`RIVER_RAIL_RAMP` m nousut penkereellä, sillan alla vesi ja saaret ennallaan), ja
  vaala.gd tekee siihen teräsristikkosillan; juna (`scripts/train.gd`) ajaa radan OSM-pätkistä ketjutettua reittiä
  (`--scene=mokkijuna`, sillan kuvat `--scene=mokkiratasilta`). S-Market on jätetty pois (`DROP_BUILDINGS`). Liian isot rakennukset
  pienennetään `BUILDING_SCALE`-taulukolla. Sivuteiden päälle jääneet talot
  ja sillan päihin liittyvät sivutiet karsitaan, tiivistetyllä välillä reitin poikki menevät metsätiet harvennetaan
  (`THIN_CROSS`) ja rakennuksettomat pihamaat muutetaan metsäksi.
  Eteenpäin-kuvaus (`vaala_warp.Forward`: todellinen piste -> lähin pelin ruutu, jonka käänteiskuvaus osuu siihen)
  jatkaa risteysten haarat OSM-linjaansa pitkin tarkan alueen reunaan ja kuvaa mökin kävelyalueen mopomatkan
  kehykseen (tie.json "mokki_warp", paperikartta). Tiivistyksessä mökin pohjoiset järvet puristuisivat 22-kertaisesti
  sadan metrin läikäksi, joten Neittävän järviseutu (`NORTH_LAKES`: Salmiset, Pyöriäinen, Keskimmäinen mökin
  kartta.json:sta) piirretään Neittäväntien luoteeseen loivalla kuvauksella `NL_C + (p - NL_REF) * NL_S`; alueen
  muut pikkujärvet muuttuvat suoksi. Paperikartta käyttää samaa kuvausta mökin kohteille ("mokki_map").
  Ajettavuus: `godot --path . --disable-vsync -- --shot=<kansio>/t.png --scene=mokkivaalatiet` (mopon kapseli
  kaikkia teitä pitkin), `--scene=mokkimopo_koko` ja `--scene=mokkimopo_paluu` (koko reitti ajaen kumpaankin suuntaan),
  `--scene=mokkiajoalue` (mopon ajoalue kuvaksi, tieltä metsään ajo) ja `--scene=mokkireitti` (reitti ajajan silmin
  60 näytteen välein, `--step=N`). `--disable-vsync` nopeuttaa kuvien ottoa, kun ikkuna on taustalla.
  Lopuksi `tools/vaala_lava.py` tekee Oulujärven lavan niemen 1:1-maastoksi:
  Pahalahdentien risteys on 1:1-alueella, mutta niemen kaukomaasto tuli tiivistetyn tien suhteen (muualta), joten
  niemellä ei ollut vettä. Skripti tekee alueelle tarkan maaston korkeusmallista (vesi = korkeusmallin tasoitettu
  vedenpinta, Oulujoki ja Oulujärvi samassa 122,74 m:ssä), painaa järven kaukomaastoon (vaala.gd piirtää vedet),
  sijoittaa lavan rantaan (`SHORE_GAP` m vedestä, lähin paikka todellisesta), asfaltoi Pahalahdentien lavalle (ajotie
  kiertää lavan kulman oven eteen), tekee aidan rannasta rantaan ja siistii puut. Korkeusmalli on tallessa
  reitti.json:ssa ("lava_dem", `--cache` hakee sen kerran); muuten ajo ei tarvitse välimuistia ja on toistettavissa.
  Tarkistuskuvat: `godot --path . -- --shot=<kansio>/v.png --scene=mokkivaalalava` (myös mopolla portista ovelle)
  ja `--scene=mokkivaalajalan` (moposta jalan, ovelle, rantaan ja takaisin selkään).
  Pelin 1:1-kartalla lavan paikan antaa `tools/vaala_lavan_paikka.py` (V-104): MML:n ortokuva 2010 (R4334E) ja peruskartta 1996
  (342310) näyttävät rakennuksen 50 m etelämpänä kuin niemen merkintä, (7440, −5011). Aita, portti, parkki ja tie olivat jo oikein;
  portilta ovelle kulkee sorapolku (`vaala.gd lava_polku`).
  Sen jälkeen `tools/vaala_silta_jarvi.py` suoristaa Oulujoen sillan (tiivistyskaistan sauma taittoi sen keskeltä)
  ja tasaa sen korkeuden penkereineen sekä täyttää Oulujärven kaukomaaston luoteiskulmaan, ja
  `tools/vaala_keskusta.py` siirtää K-Marketin ja Gasthausin Siitarin ympärille ja torin tien päähän Siitarin
  pihalenkin kohdalle (`TORI_U`, `TORI_V`), Zabuki torin itäpäätyyn, sekä liikenneympyrän Vaalantielle Zabukin
  jälkeen (`RB_U`, `RB_R`) ja rautatieaseman todellisen asemarakennuksen paikalle (`STATION_ID`): laituri radan ja
  aseman väliin radan suuntaisesti, ovi kadun puolelle ja asfaltoitu ajotie Ratatieltä/Asematieltä
  (`--scene=mokkiasema`, junamatka `--scene=junamatka`).
  Molemmat ovat toistettavia ilman välimuistia (alkuarvot tie.json:ssa). Tarkistuskuvat:
  `--scene=mokkitori` (tori, Zabuki, Gasthaus) ja `--scene=mokkivaala` (silta `_silta*`, alikulku, keskusta).
- **Neittävän kartta 1:1**: `venv/bin/python tools/vaala_bake.py --neittava --cache <välimuisti>` → `assets/vaala/neittava/`
  (sama koodi kuin Vaalan kartalla; mökiltä tietä pitkin rajan B yli, suorakulmio `NEITTAVA_RECT`), lopuksi `puut_teilta.py`.
  Ilman `--yksi`/`--neittava` bake lopettaa: vanha tiivistetty leivonta ja sen skriptit ovat `tools/vanhat/`:ssa.
- **Vaalan ja Neittävän rantaviivat**: `python3 tools/kartta/vaala_rannat.py` (vain numpy ja scipy, sekunteja; `vaala_bake.py` ajaa sen
  itse, ja sen voi ajaa uudelleen valmiille `maasto.bin`:lle). Vesi on ruudukossa 4 m:n tarkkuudella ja pohja joka pisteessä 1,2 m pinnan
  alla, joten rantaviiva seurasi ruutujen kulmia. Skripti laskee sumennetusta vesimaskista rantaviivan, nostaa sen mukaan vesipisteiden
  pohjaa ja laskee ensimmäisen kuivan pisteen rinteeseen (enintään 3 m). Teiden, talojen, satamien ja puistojen pisteisiin ei kosketa, ja
  kapeat niemet ja aallonmurtajat säilyvät. Venesataman kaksi murtajaa tekee silti `scripts/aallonmurtaja.gd` omana verkkonaan, koska
  1–2 ruudun levyinen murtaja oli ruudukossa helminauha. Muutokset ovat tiedoston lopussa osassa `RAN1` (`vaala.gd _lue_rannat`). Lavan aidan
  vesipään ympärillä pohja on 0,8 m pinnan alla, jotta aidan pään voi kiertää kahlaamalla (`kahluu.gd`).
- **Vaalan kartta 1:1** (kaksi karttaa: Vaalan kartta erikseen, docs/kehitys.md "Vaalan kartta 1:1"):
  `venv/bin/python tools/vaala_bake.py --yksi --cache <välimuisti>` → `assets/vaala/yksi/` (tie.json, maasto.bin, puut.bin).
  Sama aineisto ja koodi kuin yllä, mutta ilman tiivistystä ja siirtoja: kehys on karttakehys, tien näytteet alkavat
  400 m ennen lavan risteystä ja kohteet ovat suorakulmiossa `YKSI_RECT`. Ajo jatkaa samassa prosessissa:
  `vaala_lava.py` (lava lat/lonissa), `tools/vaala_yksi.py` (kirkko, kunnantalo, apteekki, urheilutalo, asema ja matkakeskus Zabukeineen OSM-pohjille, Gasthausin piha,
  satama Venesataman laiturille, uiton laituri lähimpään loivaan rantaan Uitontien päästä) ja `puut_teilta.py --yksi`.
  Välimuisti (n. 550 Mt: korkeusmallilehdet, 9 laserlehteä, maastotietokanta, VMI) haetaan ajossa itsestään
  Kapsista, Funetista ja Luken palvelusta. OSM-pisteet, joita reitti.json ei sisällä (apteekki, laiturit, aseman laituri),
  ovat `vaala_yksi.py`:ssä lat/lon-vakioina OSM-tunnisteineen. Lopuksi `vaala_rannat.py` loiventaa rannat (ks. alla). Uusi lähtö: aja bake uudelleen (`vaala_yksi.py` ei ole toistettava).
  Lopuksi talojen katot (tie.json "buildings"; ajetaan jokaisen leivonnan jälkeen, koska bake kirjoittaa talot uudelleen):
  `venv/bin/python tools/vaala_katot.py --cache <välimuisti>` (laser 2011, ruudut R4334E1, R4334E3, R4333F2 ja R4333F4:
  räystäs `ez`, harja `rz` N2000-metreinä, kattotyyppi `lroof` flat/gable/hip/unknown ja harjan suunta `lrd`;
  menetelmä `kajaani.py laser_heights`; 2026-12: 704 / 829 talolle, katot flat 336, gable 341, hip 12, unknown 15) ja
  `venv/bin/python tools/vaala_katot_varit.py --orto <kansio> --cache <välimuisti>` (ortokuva 2010, Vaalan vanhin
  värikuva Kapsissa (seuraava on 2025), lehdet R4334E ja R4333F `.../mara_v_25000_50/2010/R43/10m/1/<lehti>.jp2`,
  n. 160 Mt: katon väri `rc` [r, g, b], menetelmä `kajaani_katot.py`; 829 / 829 talolle). Neittävälle sama ortokuva 2010,
  lehti R4333D (98 Mt), ja korkeusmallilehti R4333D: `--kartta neittava` (400 / 400 talolle, 2026-12-23).
- **Laservertailu ja aikakausi** (`tools/kartta/vaala_laservertailu/`, ks. sen LUEMINUT): laser 2022 (Terratec Vaala,
  Harvennettu: R4334E1, R4334E3, R4333F2, R4333F4) ja maastokartta 1996 (342310; georeferointi n. +5 / −8 m sivussa,
  korjataan vertailussa). Tuloksesta: vuoden 1996 jälkeen rakennettuja taloja pois (`vaala.gd MYOHEMMAT_IDS`; luettelo
  tarkistettu myöhemmin rekisteristä, ks. "Rakennusrekisteri"),
  rinnetalojen lattia ylimmän maan mukaan, kunnantalon korkeus ja torni, yläasteen paikka (+5 / −8 m).
- **Kiertotie** (OSM way 178199671) ei ole reitin OSM-otteessa: `venv/bin/python tools/vaala_kiertotie.py` lisää sen
  `assets/vaala/yksi/tie.json`:n sivuteihin (`_kadut`) ja ajaa `puut_teilta.py --yksi`:n. Aja uuden leivonnan jälkeen.
- **Puut pois teiltä**: molemmat leivonnat ajavat lopuksi `tools/kartta/puut_teilta.py`:n, joka poistaa valmiista
  `puut.bin`:stä puut piirretyiltä teiltä, kaduilta, poluilta, radoilta ja parkkipaikoilta (rungon etäisyys tien reunasta
  vähintään 0,8 m) ja Vaalan ja Neittävän taloista (runko pohjan sisällä tai alle 1 m seinästä: laserin kattokaikuja oli
  luokiteltu puiksi, 2026-12-23 pois Vaalasta 8433 ja Neittävältä 1231). Ajettavissa myös erikseen ilman välimuistia: `venv/bin/python tools/kartta/puut_teilta.py`.

Lähdeaineisto ladataan välimuistiin (n. 600 Mt: 9 laserlehteä, korkeusmallilehdet, maastotietokanta R4333L, R4333R,
R4334R). Korkeusmallin lehtijako alkaa idässä 308 000:sta (lehdet 2000 mod 6000), pohjoisessa 6 570 000:sta.
Puut piirtää `scripts/forest.gd` (kolme tarkkuustasoa, paikat varjostimessa datatekstuurista, rungot törmäävät
kameran lähellä). Tarkistuskuvat: `godot --path . -s tools/testit/tarkka_kuvat.gd -- <kansio>` (mökki) ja
`godot --path . -- --shot=<kansio>/v.png --scene=mokkivaala` (Vaala).

## Kajaani (scripts/kajaani.gd, assets/kajaani/)

Kajaanin keskusta on oma karttansa 1:1 (ei tiivistyksiä kuten Vaalan mopomatkalla): kehyksen origo on Kajaanin
rautatieaseman keskellä (64.2199934 N, 27.7385040 E; OSM 157295018), x itään, z etelään, metreinä kuten mökin
kartta.json. Ajo (Python 3, numpy, pillow, tifffile, imagecodecs):

1. OSM-ote ja vesialueiden relaatiot kokonaisina (kartan API palauttaa relaatiosta vain otteen sisäiset jäsenet;
   Kajaaninjoen uoma kuuluu Oulujärven relaatioon):
   `https://api.openstreetmap.org/api/0.6/map?bbox=27.712,64.214,27.756,64.234` (haettu 2026-11-28),
   `.../api/0.6/relation/444013/full` ja `.../api/0.6/relation/18103441/full`; eteläkaistat (laajennus 2026-12-05,
   `--osm-lisa`): `.../map?bbox=27.712,64.2115,27.756,64.2142` ja `.../map?bbox=27.712,64.2080,27.756,64.2122`.
2. Korkeusmallilehdet Q5214D, Q5214F, Q5223C, Q5223E Kapsin peilistä (`.../etrs-tm35fin-n2000/Q5/Q52/<lehti>.tif`).
3. Laserkeilauksen ruudut (talojen korkeudet, valinnainen): Kapsin peilistä
   `.../files/laser/automaattinen/2020/20200103_Swissphoto_Kajaani_kesa/Harvennettu/<ruutu>.laz`, ruudut Q5214D4,
   Q5214F2, Q5223C3 ja Q5223E1 (yhteensä noin 160 Mt; lukemiseen `pip install "laspy[lazrs]"`).
4. `python3 tools/kartta/kajaani.py --lehdet <kansio> --osm kajaani.osm --osm-lisa etela.osm etela2.osm rel_444013.osm rel_18103441.osm --laser <laz-kansio> --laser-vanha <2016-kansio> [--sailyta <edellinen leivos>]`
5. Puretut 90-luvun talot (ennen vaihetta 4): `python3 tools/kartta/kajaani_puretut.py --osm kajaani.osm --laser-vanha
   <kansio>` purkuja edeltävästä laserista (Kajaani 2016: `.../laser/automaattinen/2016/20160009_MML_Kajaani_Finavia_kesa/1/
   Q5223C3.laz`) -> `puretut.json` (pohja suorakulmaisena monikulmiona, kaksi korkeustasoa omiksi osikseen); vaihe 4
   lukee sen ja laskee korkeudet ja katot `--laser-vanha`-kansiosta. Tontit `SITES`: nykyinen OSM-kohde rajaa haun,
   pystyssä olevat talot (paitsi `DROP_BUILDINGS` ja tontin oma nykyinen talo) pois; `"pohja": "osm"`, kun vanha talo
   täytti nykyisen OSM-pohjan (tarkistettu tiheämmästä 2011 laserista). Purun jälkeiset parkit `DROP_PARKINGS`.
   Ennen vanhinta laseria puretut (`GAPS`): pohja naapuritalojen OSM-kulmasolmuista ja päätyseinistä, syvyys Kajaanin
   WMS:n ilmakuvasta 1987, räystään korkeus 1989 kuvista (`"laser": "ei"`, `"korkeus"`); osat kadun suunnassa.
   Kajaani.py jakaa nykyisen OSM-pohjan 90-luvun taloiksi taulukolla `SPLITS` (shapely): suorakaiteet seinän kehyksessä
   (s pitkin seinää OSM-solmusta a solmuun b, t sisään), jakopaikat vanhan laserin korkeusprofiileista. Jaetut osat
   ja puretut talot saavat negatiivisen tunnisteen (`kajaani.gd` `BUILDING_LOOKS`, `FACADE_SIGNS`).
6b. Sillat: `python3 tools/kartta/kajaani_sillat.py <laz-kansio>` (vaiheen 4 jälkeen, sama laser 2020) ->
   `sillat.json`: siltojen kansien korkeudet keskiviivalta (MML luokittelee kannen maaksi) ja maaston korjaus radan
   ylittävien siltojen ympärillä (Sotkamontien penger puuttui korkeusmallista, 5–6 m) ja siltojen päissä. Kolme radan
   ylittävää siltaa (Sotkamontie, kevyen liikenteen silta aseman länsipuolella, Varistie) tarkistettu Kajaanin WMS:n
   ilmakuvista 1987 ja 2021: samat jo 1987.
   Sen jälkeen `python3 tools/kartta/kajaani_sillat_polut.py` (ei tarvitse laseria): kahden sillan välinen kävelytie
   nostetaan siltojen laserista mitattujen kansien väliselle suoralle, jos maasto on sen alla kuopassa (OSM 120533658:
   syvin kohta 5,8 m, V-766).
6. Puut: `python3 tools/kartta/kajaani_puut.py --lehdet <kansio> --laser <laz-kansio> --cache <välimuisti>` (vaiheen 4
   jälkeen; riippuvuudet `tools/kartta/requirements.txt`). Tuotos `puut.bin` (ONP3, `scripts/forest.gd`): latvusmallin
   valtapuut ja metsissä aukkojen täydennys `tarkka.py`:n tapaan, lajit VMI 2023:sta (haetaan Funetista välimuistiin),
   pihapuille ilman VMI-tietoa koivuvaltainen jakauma. Talot (1,5 m levennettynä), pudotetut 90-luvun jälkeiset talot
   (`kartta.json` `dropped`: laserissa niiden katto näyttäisi puulta), kadut, parkit, aukiot, laiturit, rata ja vedet
   rajataan pois, ja kaduilta `KATUTILA_90S` (kävelykatujen 1998–2015 istutukset) koko katutila seinästä seinään.
7. Kattojen värit: `python3 tools/kartta/kajaani_katot.py --orto <2023-lehdet> --orto-vanha <2015-lehdet>` MML:n
   värillisestä ortokuvasta (`.../orto/etrs-tm35fin/mara_v_25000_50/2023/Q52/02m/1/<lehti>.jp2`, lehdet Q5214D, Q5214F,
   Q5223C, Q5223E; puretuille taloille 2015) -> `katot.json`. Katon kallistussiirtymä ja kuvan utu korjataan (ks.
   työkalun alku). Pelissä vähäkylläinen sininen (taivaanvalo varjossa) muutetaan harmaaksi.

Laajennus etelään (2026-12-05): `BBOX` etelä 64.214 -> 64.2084, eli ruudukko z −1556…1284 (ennen …660) ja x ennallaan
(−1280…840), jotta Hoikankatu 35 (Titty Twister, OSM 825143728, z n. 740) ja Mantan Grilli (Sudenpolku 15, OSM 706967894,
z n. 1135) ovat kävelyalueella ja Mantasta on n. 140 m ruudukon reunaan. Korkeusmallin lehdet (Q5214D, Q5214F), laserruudut
2020 (Q5214D4, Q5214F2) ja ortokuvat 2023 kattoivat jo laajennuksen; vanhempaa laseria (2011, 2016) Kapsissa ei ole
ruuduille Q5214D4 ja Q5214F2, joten 90-luvun tila tarkistettiin Kajaanin WMS-ilmakuvista ("Ilmakuva 1987",
"Ilmakuva 2001 keskusta", "Ilmakuva2021"; EPSG:3067, 0,5 m/px, E 534540…536720, N 7120280…7121140): 37 uutta taloa,
joiden kohdalla 2001 oli puita tai nurmea, ovat `DROP_BUILDINGS`-listalla (mm. uuden keskussairaalan osat ja
pysäköintitalo, päiväkoti Hoikankatu 38, Hunajakujan ja Kaarnakadun uudet talot). Pienet piharakennukset (alle n. 30 m²)
tarkistettiin vain kontaktiarkeilta. Vanhan alueen talot, maasto, puut ja kattovärit pidettiin edellisestä leivoksesta
(`kajaani.py --sailyta <kansio>` kartta.json + maasto.bin, `kajaani_puut.py --sailyta <puut.bin> --sailyta-z 660`,
`kajaani_katot.py --sailyta <katot.json>`), koska nykyiset skriptit eivät toista vanhaa leivosta tarkalleen (lehtisaumat,
jaettujen talojen laserkorkeudet, puiden täydennys ja kattovärien tasapaino riippuvat alueesta). Uusi alue: 633 taloa,
n. 42 000 puuta; kartassa 2 332 taloa ja 90 500 puuta.

Harjukuja (Puistola, 2026-12-14): Kajaanin WMS-ilmakuvien "Ilmakuva 2001 keskusta" ja "Ilmakuva2021" vertailussa
Harjukujan pientaloalueen 20 taloa (OSM 708908032–708908041 sekä 708515421–424 ja 708515436–441) puuttuvat 2001 (pohjalla
niittyä), joten ne ovat 2010-luvun taloja ja `DROP_BUILDINGS`-listalla (syyteksti ei sisällä sanoja "ilmakuvassa 2001", jottei
niiden kohdalle tehdä metsää). Talot 708515428, 429, 434 ja 435 näkyvät jo 2001 ja jäivät.

### Omakotitalo: Hakakatu 14 (scripts/rikos/omakotitalo.gd, #130)

Talo on Hakakatu 14 Lehtikankaalla (OSM way 825143739, omakotitalo, harjakatto ja korkeudet laserista 2020 kuten muutkin
laajennuksen talot). Lehtikankaan pientaloalue on sama ilmakuvissa 1987, 2001 ja 2021 (Kajaanin WMS), joten talo on
90-luvulla paikallaan. Talon rakennusvuotta, väriä ja sisätilaa ei löytynyt: sisätila on keksitty 70-luvun tupakeittiö
(`kamppa_interior.gd` "talo"), ja välittäjä ja hinta ovat keksittyjä. Kuvia ei ole repossa.

Tuotos: `maasto.bin` (4 m ruudukko: maanpinta, vedenpinta ja maankäyttö; vesiruuduissa pohja 1,2 m pinnan alla,
vedenpinta mallin tasoitetusta pinnasta, joten Ämmäkosken ja Koivukosken portaat ovat oikein), `kartta.json` (tiet,
radat, rakennukset, laiturit, parkit, aukiot ja kauppatori (`squares`, `market`), aidat, puut, nimetyt paikat ja pois jätetyt) ja `kartta.png` (tutka ja
paperikartta, 1 px = 1 m). 90-luvun tila: `DROP_BUILDINGS` (OSM-tunniste: syy) ja `start_date` >= 2000 pois.

90-luvun pohjien tarkistusaineisto (2026; ei leivonnan syötettä, vain päätösten pohjana, luvut kirjattu koodin
kommentteihin):
- MML:n laserkeilaus 2011 (`.../laser/automaattinen/2011/20110025_BLOM_kajaani_pohj/1/Q5223C3.laz`, 1,4 p/m², kartan
  luoteisneljännes x < 166, z < -261) ja 2016 (vaihe 5): talot, jotka puuttuvat 2011 aineistosta mutta ovat 2020
  aineistossa, ja talot, joita 2020 aineistossa ei ole lainkaan (kaikki kaiut, yli 2,5 m:n pintaa alle 2 % pohjasta),
  ovat 90-luvun jälkeisiä (`DROP_BUILDINGS`). Korkeusprofiilit seinien suuntaan (`SPLITS`, Valjuksen kortteli,
  Kauppakatu 24 ja 26).
- Kajaanin kaupungin WMS (`https://kartta.kajaani.fi/TeklaOGCWeb/WMS.ashx`, EPSG:3067, tasot "Ilmakuva 1974",
  "Ilmakuva 1987" ja "Ilmakuva 2001 keskusta"; 2001 ei kata Onnelaa eikä varuskuntaa): talo 1987 ja pysäköinti 2001
  = purettu 1987–2001 (Kauppakatu 26:n aukko, Kauppakatu 38:n vanha talo), pysäköinti 2001 = myöhempi talo (BioRex).
- Wikimedia Commonsin kuvat 1989 (Kospo75: Suutari, Wuoren kirjakauppa, Yhdyspankki, Hotelli Valjus): talojen
  järjestys, kerrosluvut, värit ja kyltit.
- Kajaanin WMS "Ilmakuva2021" (2026): koko kartta-alue 0,5 m/px tiiliksi yhdessä 1987 ja 2001 kanssa; talon pohjan alla
  kasvillisuus 2001 ja katto 2021 = 2001 jälkeen rakennettu (62 taloa `DROP_BUILDINGS`, silmämääräisesti tarkistettu).
- KartaView (`api.kartaview.org`, 1.0/list/nearby-photos; kuvat `cdn.kartaview.org`), CC BY-SA 4.0: 306 kuvaa
  heinäkuulta 2017 (käyttäjä alexletov, ajot 496381, 496383 ja 498075; keskusta Kauppakatu, Pohjolankatu, Lönnrotinkatu).
  Vain taloihin, jotka ovat ennallaan 1987 ja 2001 ilmakuvissa: värit, materiaalit ja kerrosluvut (Pohjolankatu 12–16).
  Kuvia ei ole repossa.
Luotikujan ja City-käytävän korttelit (Kauppakatu 11, 13 ja 26, Kirkkokatu 23; `kajaani_kujat.py`, `kajaani.py` kutsuu sen; voi ajaa
yksinkin): OSM:n yhtenäisten pohjien tilalla oikeat siivet, pihat ja kujat. Pohjat Kajaanin kaupungin kantakartasta
(`kajaani.asiointi.fi`, WMS-taso "Kantakartta", katsottu 2027-01; sovitus pelin kehykseen alle 0,9 m), räystäät, harjat, silta ja pihan
porras (1,5 m) laserista 2016 ja 2020 (ruutu Q5223C3), tilanne sama ilmakuvissa 1987 (Kauppakatu 26) ja 2001. Julkisivut, portaat ja
kalusteet `scripts/kajaani_kujat.gd` Commons-kuvista; Seurahuoneen erkkerin, lasinauhan ja tornin mitat kuvasta
Kauppakatu_11_Kajaani_20210421.jpg (projektiivinen sovitus 12 ikkunasarakkeeseen, jäännös alle 1,5 px).
Vanha linja-autoasema (purettu 2018) ei ole OSM:ssä: `bus_station()` laskee hallin pohjan (rakennus `-17`,
`bus_station`) ja asfalttipihan (`parkings`, `"bus": 1`) Sammonkadun vinosta osuudesta ja tasoittaa pihan maaston
korkeusmallin uudisrakennuskaivannon yli sovitettuun tasoon.
Laserista (`laser_heights`): talon pisteet OSM-pohjan sisältä (0,75 m kavennettu, vain yksikaikuiset pulssit, jolloin
puiden latvukset jäävät pois) TM35:stä paikalliseen kehykseen toisen asteen sovituksella. Rakennukselle `ez` (räystäs) ja
`rz` (harja) N2000-korkeuksina, `lroof` (`flat`, `gable`, `hip` tai `unknown`, jos katto ei erotu: silloin vain
räystäs laserista), `lridge` (harja 0 = pisimmän seinän suunta, 1 = poikki)
ja `ln` (pisteitä). Harjakatto vaatii, että molemmat lappeet laskevat harjalta yhtä korkealta (porrastettu talo jää
tasakatoksi).
Tarkistuskuvat: `tools/testit/aja.sh tscn tools/testit/kajaani_kuvat.tscn` (`--vain=linja,julkisivu` rajaa kuvat).
Ortodoksinen kirkko (`_build_orthodox`, OSM 643101568): massat ja korkeudet mitattu käsin laserkeilauksesta Kajaani
2011 (`.../laser/automaattinen/2011/20110025_BLOM_kajaani_pohj/1/Q5223C3.laz`) ja 2016 (ruutu Q5223C3, ks. vaihe 5):
pisteet kirkon kehykseen ja 1 m ruutujen maksimit (eteinen 6,4/7,8 m, sali 8,3 m, kupoli 11,2 m, lyhty 13,5 m, torni
8,6 m ja suippo yli 22,5 m maasta). Kirkko on laserissa 3 m luoteeseen OSM-pohjasta (naapuritalot osuvat ilman siirtoa),
ja kellotorni ja sakaristo ovat pohjan ulkopuolella; malli on laserin paikalla.
Raatihuone (`_build_raatihuone`) on mitattu käsin ruudun Q5223C3 laserpisteistä (2020 harvennettu, 2016 Kajaani Finavia
ja 2011 Funetista `mml/laserkeilaus/2008_latest/2011/`): räystään ulkoreuna 6,0 m ja harja 8,2–8,3 m maasta, lappeet
n. 25°, katon ääriviiva n. 18,7 x 10,1 m (OSM-pohja 19,6 x 11 m on liian iso), tornin räystäslista 11,0 m (säde n.
2,3 m) ja lyhty n. 14,7 m. Muodot, ikkunat ja värit Wikimedia Commonsin kuvista (1890-luku ja 2009–2022).
Kajaanin linnan rauniot ja Linnansilta (`scripts/kajaani.gd` `LINNA_WALLS`, `LINNA_TOWERS`, `_build_linnansilta`) on
mitattu käsin laserkeilauksesta 2011 ja 2016 (ruutu Q5223C3; muurit, tornit ja sillan kannen korkeus 0,5 m
maksimikorkeusruudukosta linnan kehyksessä) ja ortokuvasta 2023; ei leivontaa.

### Hoikankankaan varuskunta (assets/kajaani/varuskunta.json)

Kainuun prikaatin varuskunta (Prikaatintie 97, OSM way 26309074) on Kajaanin kartan eteläpuolella, joten se on oma
retkikartta samassa kehyksessä (origo Kajaanin asema). Ajo (venv, numpy ja tifffile):

1. OSM-ote `https://api.openstreetmap.org/api/0.6/map?bbox=27.690,64.184,27.735,64.207`.
2. Korkeusmallilehti Q5214D (E 530000–536000, N 7116000–7122000) Kapsin peilistä.
3. `venv/bin/python tools/kartta/varuskunta.py --lehdet <kansio> --osm hoikka.osm`

90-luvun tila (2026-12-03): Kajaanin WMS siirtyi osoitteeseen `https://kajaani.asiointi.fi/TeklaOGCWeb/WMS.ashx` (vanha osoite
ohjaa sinne), taso "Ilmakuva 1987" kattaa varuskunnan (bbox 534100,7118800,535150,7119900, EPSG:3067, 0,75 m/px). Talojen pohjat
piirrettiin kuvalle (TM35-sovitus kuten `kajaani.laser_heights`) ja silmämääräisesti: 15 taloa ei ole 1987 kuvassa
(`varuskunta.py` `DROP`).

Laserparannus (2026-12-03): `varuskunta_laser.py` ja `varuskunta_puut.py` (laserkeilaus 2020, Swissphoto Kajaani, harvennettu,
ruudut Q5214D4 ja Q5214D3: `https://kartat.kapsi.fi/files/laser/automaattinen/2020/20200103_Swissphoto_Kajaani_kesa/Harvennettu/<ruutu>.laz`;
D3 kattaa alueen eteläiset n. 140 m (z > 2728), jotka jäivät ensin ilman puita, kun vain D4 oli haettu (korjattu 2026-12-04);
D1 ja D2 eivät kata aluetta, 2011 BLOM -kampanja ei kata ruutua D4) antavat talojen räystään (`ez`), harjan (`rz`), kattotyypin
(`lroof`: flat/gable/hip/unknown) ja puut (`trees`: x, z, pituus, latvuksen säde, laji 0 mänty / 1 kuusi / 2 lehti).
Skriptit kestävät uusinta-ajon: `varuskunta.py` säilyttää puut ja laserkentät (jos pohjataso ei muutu), `varuskunta_laser.py`
tyhjentää vanhat laserkentät ennen ajoa ja kumpikin laserskripti varoittaa, jos alueelta puuttuu pisteitä (tyhjä kaista =
puuttuva ruutu). Aineisto on harvaa (0,3 pistettä/m²): 73 / 85 talolle löytyi korkeus (2026-12-04; aiemmin 69 / 100 ennen pudotuksia) (loput pieniä ja saavat tyyppikorkeuden), yksittäisiä
latvoja ei voi tunnistaa, joten puut sijoitetaan 6 m lohkoittain latvusmallin korkeudella ja tiheydellä (siemen kiinteä) ja
laji arvioidaan pituudesta (Luken VMI-lajiaineistoa ei haettu). Laser kuvaa vuotta 2020: 2000-luvun talot on pudotettu
OSM:n `start_date`-tiedolla (`DROP`), mutta 90-luvun jälkeisiä lisäosia ei voi erottaa laserista.

Paloasema (OSM 150785257, 2026-12-29): laserpisteistä (Q5214D4) kaksi tasoa, matala pääosa 32,4 m ja korkea takaosa 35,9 m kartan
nollasta (N2000 − 155 m); alapiha 15,5 m ja yläpiha 25,5 m. 2020 pääosan päällä on loiva pulpettikatto (32,3–34,1 m), jota ilmakuvissa
1974 ja 1987 ei ole, joten pelissä on tasakatto. Tasot ja alapihan monikulmio (`Ilmakuva 1987`, `Ilmakuva2021`) ovat `scripts/paloasema.gd`:ssä.

Tuotos: maanpinta 4 m ruudukkona (`h`, metrejä alueen alimmasta kohdasta, N2000-taso `base_n2000`), tiet, rakennukset,
alueet (kentät, nurmet, metsät), aidat ja portit. 90-luvun tila: `DROP` (Kasarmi 5, 1998) ja `start_date` > 1999 pois.

### Oma auto: Kettukallion vaihtoautopiha (scripts/rikos/oma_auto.gd, #131)

Vaihtoautoliike on Kettukalliontie 11:n liikerakennuksessa (OSM way 265236810, Kajaanin kehyksessä x -1157...-1090,
z 193...234, TM35 n. E 534680-534747, N 7121490-7121531) ja sen pohjoispuolen asfalttipihalla. Lähteet (2026-12-14):
Kajaanin WMS (`https://kajaani.asiointi.fi/TeklaOGCWeb/WMS.ashx`, EPSG:3067) taso "Ilmakuva 1987": Kettukalliontie 11:n ja
13:n pihoilla autorivejä; "Ilmakuva 2001 keskusta": talon 11 pohjoispuolella n. 20 m syvä asfalttikenttä radan suuntaan
(`PIHA_SYVYYS` 21 m). 90-luvun liikkeen nimeä ei löytynyt: Korpi-Auto Oy oli Lönnrotinkatu 3:ssa vuodesta 1971
(kainuunmobilistit.fi, keskustan kortteli ilman pihaa) ja No-Pan Auto Kajaanissa vuodesta 1988 (nykyisin Kettukalliontie
13, fonecta.fi), joten kyltti on yleinen "VAIHTOAUTOT" ja myyjä keksitty. Talo 13 on osin pelialueen länsireunan (x -1210)
ulkopuolella, joten piha tehtiin talolle 11. Kuvia ei ole repossa, vain nämä mitat.

## Vaalan patsaat (scripts/vaala_patsaat.gd, mokki.gd _build_rosvo)

Paikat lat/lonina koodissa (muunnos kuten `vaala_lava.py to_xz`): Laskumies Wikidatasta (Q136758712, 64.55889 N
26.83820 E), kunnanvirasto (OSM way 225699563), kääntöpöytä (OSM way 474340797, säde 10,1 m) ja vanha raide
(OSM way 692940279) OpenStreetMapista (haettu 2026-11-30, `api/0.6/map`). Ranta-Rosvo pysyy mökin kartan
paikallaan (`ROSVO_MAP`; Wikidatan piste on 30 m tiestä, pelin 16 m), katse lasketaan Pikku-Salmisen rannasta.
Ulkoasu kuvista (docs/tekijanoikeudet.md); laseria tai ortokuvaa ei tarvittu.

## Vaalan vanha kunnantalo (scripts/vaala_kunnantalo.gd)

Pohja OSM:stä (way 225699563, versio 4, 2021: vanha talo ennen vuoden 2025 uutta virastoa). Korkeudet MML:n
laserkeilauksesta 2022 (`laser/automaattinen/2022/20220307_Terratec_Vaala_kesa/Harvennettu/R4334E3.laz`, 2016 ja 2018
kampanjoissa ei ole tätä ruutua): maa 132,5 m, ei-maapisteiden mediaani 2 m:n ruuduissa talon kehyksessä. Etuosa
(x 0–28, z 0–17) räystäs 7,2 / harja 11, siipi (x 28–51, z 5,6–17,6) 7 / 10,4, korkea osa (x 1–16, z 12–35) 15 / 18,2,
torni (x 23–27, z 12,7–16,3): runko 15 m ja harja 16,2 m (laser 16–17 m, 19 m antenneista; kuvassa räystäs korkean osan räystään tasolla). Laserin mukaan etuosa on OSM-pohjaa syvempi (OSM: 16 m), siipi OSM:n mukainen.

## Vaalan keskustan talot (scripts/vaala_raitti.gd, vaala_talot.gd)

Korkeudet MML:n laserkeilauksesta 2022 (sama ruutu R4334E3): koko keskustan ruudukko 1 m (x 7500–8600, z −6600…−5200),
ei-maapisteiden maksimi miinus maan minimi, ja talokohtaiset ruudukot OSM-pohjan pisimmän sivun kehyksessä (työkalut
scratchpadissa, eivät repossa; tulokset koodin kommenteissa). Kirkko: länsisiipi 3,6 m, kirkkosali 5→7,4 m, sali 5,6 m,
kellotorni n. 20 m. Terveyskeskus 3–5 m (pohja OSM way 508411673, haettu 2026-12-29: sama ääriviiva kuin maastokartassa 1996, lehti 342310, joten koko
talo on 90-luvulta; maa laskee pohjan matkalla lounaaseen 2,8 m). Alatalo räystäs 10 / harja 13 m. Urheilutalo sali 9–11 m, matalat osat 4–7 m.
Vesitorni 17–18 m (keskipiste 8062,5 / −5808). Vaalantie 3: räystäs 4,6 / harja 7,8, torni 8–9 m. K-Rauta (ei OSM:ssä):
halli tien suuntaisessa kehyksessä (O 7800 / −5730, ax 0,897 / −0,441) u 7–49, v 24–48, 6–7 m. Paikat: Commons-kuvien
{{Location}}-kamerapisteet (Vaalantie 3 ja 4, 19, Kolehmaisentie 1) ja OSM:n osoitteet.

## Vaalan ammattikoulun piha (scripts/vaala_amis.gd, #104)

Teollisuustien länsipuolen pihapiiri heti Vaalantien eteläpuolella (peli 8763 / −6229). Haettu 2026-12-04.
- **Talot** A (id −101016), B (−101058, paja) ja C (−101240) ovat jo `assets/vaala/yksi/tie.json`:ssa (MTK-pohjat,
  lehti R4334R; korkeudet laserista 2011): pihan keskus on lisätty ydinreitin pisteeksi, joten ne eivät karsiudu.
- **Laserkeilaus** 2011 (kampanja 20110023_BLOM_geopark_etela, ruutu R4334E3, Funet `mml/laserkeilaus/2008_latest/
  2011/R433/1/`) ja 2022 (20220307_Terratec_Vaala_kesa, R4334E3, Kapsi): räystäs- ja harjakorkeudet yhtenevät ±0,3 m.
  B on laserissa harjakattoinen (räystäs 3,9–4,0 m, harja 5,4 m), tie.json sanoo tasakatto: korjaamatta.
- **Ortokuva** 2010 (MML, R4334E, 0,5 m): tummat katot, sorakenttä B:n ja kadun välissä.
- **Vanhat kartat** 342310: peruskartta 1980 (teksti "Ammattikoulu" tontin kohdalla) ja maastokartta 1996: samat talot
  molemmissa, mitään ei pudoteta. Laserissa 2011 näkyvä, sittemmin purettu L-talo C:n eteläpuolella (keskus
  8779 / −6144) on palautettu varastona (`vaala.gd PURETUT` −900106 ja −900107).
- **Teollisuustie**: OSM way 125555562 (haettu 2026-12-04), pätkä Vaalantien risteyksestä Yrittäjäntien haaraan
  `vaala_amis.gd TEOLLISUUSTIE`; koko katua ei ole leivottu karttaan.
- Rakennuksista ei löytynyt valokuvia: nosto-ovi, käyntiovi, kyltti ja pihan tavarat ovat keksittyjä.

## Vanhat kartat 90-luvun tilaan (maastokartta 1996)

MML:n vanhat painetut kartat (CC BY 4.0) Paitulin/Funetin peilistä, löydetty vanhatkartat.fi:n rajapinnasta
(`https://vanhatkartat.fi/api/maps?area=<GeoJSON-polygoni>&scale=20k`): Vaalan lehti 342310 vuosilta 1921, 1951, 1963,
1980, 1996 ja 2012. Georeferoidut tiedostot (ETRS-TM35FIN, 1,7 m/px):
`https://www.nic.funet.fi/index/geodata/mml/topografinen_kartta_20k/1993_2006_maastokartta/reunaton/map-42305667_502-20000-342310_maastokartta_1996_karttalehti_342310_vaala_v2.tif`
ja `.../topografinen_kartta_20k/1980-1997/reunaton/peruskartta/k-2107410_20000-342310_peruskartta_1980_karttalehti_342310_v2.tif`.
Rakennukset luetaan tummista täytöistä ja verrataan OSM-pohjiin: 38 kartan taloa ilman OSM-vastinetta (puretut; mm.
yläaste 8060 / −6183 ja koulukeskuksen alla oleva talo 8005 / −6272). Apteekin kulmatalo (Vaalankurkuntie 1) puuttuu
1980-kartalta ja on 1996-kartalla. Kartta ei ole repossa.

Puretut talot (V-105, `vaala.gd PURETUT`, 2026-12): 1996 kartan talot ilman pelin pohjaa tarkistettu laserista 2011
(`laser/automaattinen/2011/20110023_BLOM_geopark_etela/1/R4334E3.laz`, Kapsi), laserista 2022 (R4334E3) ja ortokuvasta
2010 (R4334E). Vaalantie 6:n talo (kartan tumman täytön momenteista 20,1 × 16,4 m, keskipiste 7959 / −5758) ja
Käpytien omakotitalo (10,4 × 9,6 m, 7989 / −5947): laserissa 2011 paikalla maata tai puustoa, joten purettu ennen 2010;
korkeudet arvioita. Vaalan Rengas ja Tarvike (OSM 474357983, eri paikka ja suunta, laserissa 2011 jo musta tasakatto ilman
paluupulsseja) puuttuu 1996 kartalta: pudotettu (`MYOHEMMAT_IDS`). Matkakeskuksen itäpuolen punainen viivoitus (n.
4000 m², `kartta96.py` lukee sen julkiseksi rakennukseksi) on aluemerkintä: 1980 kartalla tyhjää, ortokuvassa 2010
asfalttikenttä autoineen, 2012 peruskartalla (r4334) sama alue oranssina aukiona. Länsireunan tumma osa on nykyinen
matkakeskuksen runko. 1980 peruskartan ja 2012 peruskartan (`topografinen_kartta_25k/2006-2017_peruskartta/reunaton/
map-32866430_551-25000-r4334_peruskartta_2012_karttalehti_r4334_v2.tif`) avulla vertailtu.

## Rakennusrekisteri: talojen iät (V-99, 2026-12-25)

Talon ikä otetaan rakennusrekisteristä, ei kartan puutteesta. **1996 maastokartta on epätäydellinen:** siitä puuttuu mm.
rekisterin mukaan vuosina 1970 (kerrostalo 534430533), 1976 (rivitalo) ja 1990–1993 valmistuneita taloja, joten tyhjä
kohta kartalla ei todista, että talo on myöhempi. Pelin aika on sekoitus 90-lukua ja 2000-luvun alkua: talo jää pois
vasta, kun se on valmistunut noin 2008 tai myöhemmin.

| Aineisto | Mistä | Mihin |
|---|---|---|
| Ryhti, avoimet rakennukset (SYKE, CC BY 4.0) | `paikkatiedot.ymparisto.fi/geoserver/ryhti_building/ogc/features/v1/collections/avoimet_rakennukset/items` (GeoJSON, bbox): Vaala 770 ja Neittävä 203 rakennusta | valmistumisvuosi, julkisivu, kerrokset, käyttö |
| Ortokuva 2010, R4334E ja R4333F (0,5 m) | Kapsi `mara_v_25000_50/2010/R43/10m/1/` | onko talo pystyssä 2010, katon väri |
| Laser 2011, R4334E1, R4334E3, R4333F2, R4333F4 | Funet/Kapsi | pohja, räystäs, harja, kattomuoto |
| Maastokartta 1996 (342310, siirto +5 / −8 m) ja peruskartta 2012 (r4334, n. 4 m sivussa) | Funet | käyttö: tumma = asuin, punainen = liike- tai julkinen, harmaa = tuotanto tai varasto, ontto = talousrakennus |

Rekisteristä puuttuvat puretut talot. Rekisterin ja pelin vertailu: `vaala_laservertailu/rekisteri.py`.

**Palautettu 16 aiemmin turhaan pudotettua taloa** (tunnus: rekisterin vuosi): 534430533: 1970 (kerrostalo, tiili),
−101506: 1972, −101534: 1976 (rivitalo), −101518: 1976, −101539: 1978, −101722: 1990 (tiili), 827476057: 1993 (tiili),
−101689: 1998 (tiili), −101787: 1998 (rivitalo, tiili), −101789: 1998. Ilman rekisteririviä, mutta ortokuvassa 2010,
laserissa 2011 ja kartalla 2012: −101691, −101690, −101788, −101687, −101576, −101519.

**Pois** (`MYOHEMMAT_IDS`): 1555230365: 2024, −101668: 2024, −101854: 2022, 827456077: 2021, 827476058: 2018,
−101693: 2016, 827456091: 2014, 474357983: 12/2008, 827456032: 3/2008, 827456095: 1/2008. Ilman rekisteririviä:
827456015 (ortokuvassa 2010 metsää, laserissa 2011 jo halli), 827476059 (ortokuvassa metsää), 1009304921 (vuoden 2012
koulun katos), −101191 (torin asfalttia 2010) ja −101698 (ei missään lähteessä). Neittävältä kymmenen vuosina 2015–2025
valmistunutta, joista laserissa 2011 ei ole kattoa.

**Lisätty kuvista ja laserista** (`PURETUT` −900103…−900110, mitat laserista 2011, katon väri ortokuvasta 2010): vuoden 1947
talo (7605 / −5540), koulukeskuksen toinen talo (8009 / −6276), ammattikoulun pihan L-varasto ja vaja (8780 / −6142),
rantavaja (7560 / −5510) ja iso vanha talo torin eteläpuolella (8153 / −6045). Talon 827456101 pohja jatkettiin 20 m pohjoiseen
(`TALO_101_PTS`). Seinien värit ja julkisivut ovat edelleen arvioita: näistä taloista ei löytynyt valokuvia.

**Matkakeskus** (OSM 508285476) on rekisterin mukaan valmistunut 1.6.1994 (betoni, 678 m²) ja on 1996 kartalla, joten se on pelin
ajan linja-autoasema.

## Ralli: Vaala–Jaalanka (ralli.py, assets/ralli)

Kartan jatko Vaalasta Jaalankaan (Ravintola Ihme, OSM 178321884) Vaalan 1:1-kartan kehyksessä. `ralli.py --cache <kansio>` hakee ja
leipoo kaiken:

| Mitä | Lähde |
|---|---|
| Reitti (Asematie, Vaalantie, valtatie 22) | OSM API, bbox 26,82–27,14 E, 64,52–64,60 N; lyhin reitti, 4 m näytteet pyöristettynä |
| Maasto 5 m (300 m tien ympäriltä) ja 64 m kauko | MML korkeusmalli 2 m, lehdet R4334E, R4334G, R5111B, R5111D, R5112A, R5112C |
| Pellot, suot, vedet, pihat, rakennukset, sivutiet | MML maastotietokanta R4334R, R5111L, R5112L (shp) |
| Puut ja talojen korkeudet | MML laserkeilaus 2022 (Terratec Vaala, harvennettu): R4334E3, R4334G1, R4334G3, R5111B4, R5112A1, R5112A3 |
| Puulajit | Luke VMI 2023 |

Vaalan hautausmaan kappeli (`ralli_kappeli.gd`, OSM 178199668, alue 178199718): harja 7,98 m, lappeen kaltevuus 52,2° ja kuistin harja
6,98 m sovitettu laserista 2022 (R4334G1, jäännöksen mediaani 7 cm), siipi noin 3,5 m; hautakivirivit, hiekkapiha, ajotie ja
parkkipaikka luettu ortokuvasta 2010 (`orto/etrs-tm35fin/mara_v_25000_50/2010/R43/10m/1/R4334G.jp2`, Kapsi).

`maasto.bin`: otsikko RAL1 ja viisi zlib-osaa (korkeudet 2 cm:n eroina, maankäyttö, tarkan alueen maski, kaukokorkeudet ja -maankäyttö).
Pelin Vaalantie päättyy reitin näytteeseen 157 (`ralli_maailma.gd VAALAN_TIE_LOPPU`): jos Vaalan kartta leivotaan uudelleen, tarkista se.
