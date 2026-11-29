# Havainnot: maamerkit (Wikimedia Commons, 110 kuvaa)

Kuvat: `commons_kajaani/pieni/` (lista `lista_maamerkit.txt`). Värit mitattu PIL:llä (mediaani laatikosta), muodossa
Color(r, g, b) 0..1; valaistus kerrottu. Koordinaatit pelin kehyksessä (x itään, z etelään, origo asema).
Sääntö: kuva voittaa laserin, kun kuvassa näkyy kerrosluku tai kattomuoto ja kohde ei ole muuttunut 90-luvun jälkeen.

Kohteet kirjataan tähän sitä mukaa kuin ne valmistuvat.

### Raatihuone, Linnankatu 14 (OSM 643058456, `_build_raatihuone`)
- Kuvat: Kajaanin_raatihuone.jpg (2017, aurinko vasemmalta, etujulkisivu kevyessä varjossa),
  Raatihuone_Kajaani.jpg (2018, pilvinen ilta), Kajana_rådhus.jpg (2021), Clock_tower_Raatihuone_Kajaani_20210623.jpg
  (2021, tasainen pilvivalo, torni lähikuvassa), Town_Hall_Raatihuone_in_Kajaani.JPG ja
  Town_hall_Raatihuone_and_museum_in_Kajaani.JPG (2014, aurinko, vastavalo), Kajaani_Old_Town_Hall_2022-09-08.jpg.
- Havainto:
  - Yksikerroksinen keltainen vaakalaudoitettu puutalo matalalla harmaalla kivisokkelilla, aumakatto tumman harmaata
    konesaumapeltiä. Kuvissa ei näy ovea torin puoleisessa julkisivussa: siinä on 5 ikkunaa. Keskiosassa on kolme
    ikkunaa neljän valkoisen pilasterin välissä (pilastereissa kapiteelit). Keskimmäisen ikkunan yllä on pieni pyöreä
    kello (valkoinen taulu, musta numerointi, keltainen neliökehys). Reunoilla on yksi ikkuna kummallakin puolella.
    Sivujulkisivussa (aumapääty) on kolme ikkunaa tiheästi.
  - Keskiosan yllä on matala kolmiopääty (frontoni) räystään yli, ja siinä puoliympyrän muotoinen lunette-ikkuna
    säteittäisin puittein. Räystään alla kulkee leveä friisi: keltaisia kenttiä ja niiden välissä noin 1 m välein
    valkoisia pystykonsoleita (12 kpl etujulkisivulla), alla valkoinen vaakalista. Nurkissa valkoiset nurkkapilasterit.
  - Ikkunat: korkeat kaksiruutuiset, kummassakin puitteessa 3 ruutua (yhteensä 6), valkoiset leveät vuorilaudat ja
    yläpuolella koristeellinen otsalista (pieni lippa tai frontoni).
  - Kellotorni on **kahdeksankulmainen** (ei neliö): keltainen pystylaudoitus, alaosassa vino keltainen jalka katolle.
    Kellonumerot ja viisarit on maalattu suoraan keltaiselle laudoitukselle (EI valkoista kellotaulua), kello
    vuorottelevilla tahkoilla ja valkoinen 2×3-ruutuinen ikkuna välitahkoilla. Ylhäällä leveä valkoinen profiloitu
    räystäslista. Kupoli on **kahdeksantahkoinen sipulimainen tai kellomainen ogee-kupoli** (kupera, alareuna
    ulospäin taittuva), tumman harmaata peltiä vaakasaumoin. Sen päällä on valkoinen avoin kahdeksankulmainen
    lyhty: 8 valkoista pylvästä mustin jaloin ja sisällä tumma kello, yllä valkoinen räystäslista. Lyhdyn päällä on
    tumma kovera suippo, sen päällä musta pallo, sauva ja tuuliviiri (lippu ja tähti).
- Ehdotus:
  - Seinän väri: Color(0.93, 0.78, 0.38) on liian kylläinen ja keltainen. Mitattu tasaisessa pilvivalossa (tornin
    tahko 2021): Color(0.78, 0.65, 0.49); auringossa (2014): Color(0.88, 0.72, 0.51). **Ehdotus Color(0.88, 0.72,
    0.50)** (lämmin okrankeltainen). Valkoiset osat Color(0.95, 0.94, 0.9) ovat kunnossa.
  - Kupoli ja kattopelti: musta Color(0.08, 0.08, 0.09) on liian tumma. Pilvivalossa mitattu Color(0.29, 0.30, 0.33).
    **Ehdotus kupoliin ja tornin suippoon Color(0.30, 0.31, 0.34)**, pääkattoon Color(0.30, 0.31, 0.34) tai nykyinen
    Color(0.25, 0.25, 0.27).
  - Torni: vaihda `B.boxm(2.4, 2.6, 2.4)` kahdeksankulmaiseksi lieriöksi `B.cyl(1.3, 1.3, 2.6, 8)` (kierto 22,5°) ja
    lisää alle vino jalka `B.cyl(1.3, 1.5, 0.6, 8)` katon tasolle. Poista valkoinen kiekko `cyl(0.55…)`: piirrä 12
    pientä tummanharmaata numeromerkkiä tai pelkät viisarit (Color(0.25, 0.25, 0.27)) suoraan keltaiselle pinnalle
    neljällä tahkolla. Lisää valkoinen ikkuna (0,55 × 0,75 m, 2×3 ruutua) välitahkoille. Lisää tahkojen yläreunaan
    valkoinen räystäslista `cyl(1.55, 1.45, 0.3, 8)`.
  - Kupoli: korvaa `sphere(1.5)` kahdeksantahkoisella ogee-profiililla. Kierrä esimerkiksi kuusi rengasta
    `cyl(r_ala, r_ylä, 0.25, 8)`: säteet 1.5 → 1.55 → 1.45 → 1.2 → 0.85 → 0.55, korkeus noin 1,6 m.
  - Lyhty: 8 valkoista pylvästä `boxm(0.12, 0.8, 0.12)` säteellä 0,5 m, pylväiden alaosaan 0,15 m musta jalka,
    sisälle tumma kello `cyl(0.15, 0.3, 0.35, 10)`, ja päälle valkoinen kahdeksankulmainen räystäslaatta
    `cyl(0.7, 0.62, 0.15, 8)`. Sen päälle kovera tumma suippo `cyl(0.0, 0.45, 0.7, 8)`, musta pallo r 0,12, sauva ja
    viiri. Nykyinen kultainen viiri voi jäädä, mutta kuvassa se on tumma.
  - Etujulkisivu (torin puoli): **poista keskiovi** (`1.8 × 3.0` -laatikko) ja sijoita viisi ikkunaa: 2 reunoille ja
    3 keskelle. Lisää keskiosan reunoille 4 valkoista pilasteria (0,35 m leveät, koko seinän korkuiset) ja niiden yllä
    matala frontoni: kolmio noin 7 m leveä ja 1,3 m korkea, keltainen kenttä ja valkoinen reunalista, keskellä
    puoliympyrä-ikkuna (r 0,6 m, valkoinen kehys ja 4 säteittäistä puitetta). Keskimmäisen ikkunan yllä pieni kello:
    valkoinen kiekko r 0,2 m keltaisessa neliökehyksessä. Ovi kannattaa siirtää vastakkaiselle sivulle (takajulkisivu
    on kuvaamatta; oven paikka arvio). Huom: kehys `_frame(…, nearest_street)` voi kääntää +Z:n kadulle eikä torille,
    joten tarkista, että julkisivu osoittaa Raatihuoneentorille (2018 kuvassa Kauppakatu 30:n liiketalo, myöhempi
    S-market, on torin vasemmalla puolella samaan suuntaan katsoen).
  - Friisi: räystään alle 0,7 m korkea keltainen vyö ja siihen 1 m välein valkoiset pystykonsolit
    `boxm(0.18, 0.55, 0.08)`, alle valkoinen vaakalista `boxm(L, 0.12, 0.06)`.
  - Ikkunat: nykyiset 1,2 × 1,9 m kehykset ovat oikean kokoisia. Lisää jokaisen yläpuolelle valkoinen otsalista
    `boxm(1.5, 0.15, 0.15)` ja sen päälle matala kolmio tai lippa. Ruudutus 2 × 3 per puite (nyt vain keskipuite).
- 90-luvulla: kyllä (Engel 1831). Tori kivettiin 1998–2000, joten kuvien noppakiveys, penkit seinustalla, kukka-amppelit
  ja suihkulähde ovat myöhempiä. Väri on ollut keltainen myös 90-luvulla (sävy epävarma).
- Varmuus: korkea (muoto, torni, frontoni), keski (värisävy).
- Lisäys, Raatihuoneen katon korkeus (kuva ja laser samaa mieltä): pelin aumakaton nousu `rise = D * 0.3` on noin 6 m, kun D on
  noin 20 m. Kuvassa Raatihuone_Kajaani.jpg (2018, maan tasolta noin 25 m päästä) räystään ja harjan väli on
  perspektiivi huomioiden noin 4 m: räystäs noin 5 m, harja ja tornin juuri noin 9 m. Laser antaa koko pohjan
  keskiarvona 149,3 m, ja maa on 142,0 m, eli keskikorkeus on 7,3 m, mikä sopii 5–9 m aumakattoon. **Ehdotus:
  `rise = D * 0.2` (noin 4 m, kaltevuus noin 20°).**

### Kajaanin kirkko, Kirkkokatu 19 (OSM 165054528, `_build_church`)
- Kuvat: **KajaaniKirche.jpg (heinäkuu 1998, Commons-sivun mukaan; paperikuvan skannaus, aurinko, lämmin ja haalistunut
  sävy, taivas mitattuna Color(0.83, 0.89, 0.87))**, Kajaani_kirkko_20090116b.JPG (2009), Kajaanin-kirkko-ulkoa.jpg
  (2011), Kajaanin_kirkko.jpg (2016, aurinko), Kajaanin_kirkko1/2.jpg (2018), Kajaani_Church_01/02.jpg (2020),
  Kajaani_-_Kajaani_Church_-_20200710103708.jpeg, Kajaani_Church_20210623.jpg, Kajaani_Church_2026-07-19.jpg,
  Καγιάανι_…_panoramio.jpg (2010).
- Havainto: Muoto vastaa pelin uutta mallia (torni pääovilta katsoen vasemmalla, kellokerroksen neljä koristepäätyä,
  avoin lyhty, rengasristi, alttaripäädyn matala monikulmainen sakaristo aumakatoin, sivulaivojen päädyt
  ruutukoristein). Ainoa selvä ero on **väritys 1998**: seinät ovat vaalean kermankeltaiset (beige) eivätkä valkoiset,
  ja listat, pilarit ja vyöt ovat keskiruskeat eivätkä lohenpunertavat. Mitattu 1998 kuvasta: tornin seinä suorassa
  auringossa Color(0.95, 0.82, 0.61), sivupäädyn seinä puolivarjossa Color(0.61, 0.48, 0.31), vaakavyö samassa
  valossa Color(0.48, 0.34, 0.20) ja otsalauta Color(0.40, 0.29, 0.15). Nykykuvissa (2016 aurinko) seinä on neutraali
  Color(0.64, 0.64, 0.64) varjossa ja listat vaaleanpunaruskeat Color(0.77, 0.66, 0.60). Pelin nykyiset värit
  (cream Color(0.95, 0.94, 0.9), trim Color(0.76, 0.55, 0.46)) ovat 2010–2020-lukujen asu.
- Ehdotus: 90-luvun asuun `cols.cream` → **Color(0.92, 0.84, 0.66)** (vaalea kermankeltainen; 1998 kuvan arvo
  korjattuna kuvan keltaisesta vivahteesta, sininen kanava +10 %) ja `cols.trim` → **Color(0.56, 0.40, 0.25)**
  (keskiruskea). Katto, lasi, ovi ja kivijalka pysyvät ennallaan. Muotoon ei muutoksia.
- 90-luvulla: kyllä (Ahrenberg 1896). Värityksen 1998 kuva on 90-luvulta, joten se voittaa nykykuvat. Seinien ja
  listojen välinen ero (vaalea seinä ja tummempi ruskea lista) näkyy selvästi skannauksen sävystä huolimatta.
- Varmuus: keski (värisävy, koska paperikuvan väri on haalistunut ja lämmin), korkea (sävyjärjestys: seinä
  kermankeltainen, listat ruskeat, ei valkoinen ja lohenpunainen).
### Kajaanin linnan rauniot, Linnansaari (OSM 711601524, `_build_ruins`)
- Kuvat: Kajaani_Castle_1–6.jpg (2010, aurinko), Kajaani_Castle_Ruins_20210421_01–07.jpg (2021, kevätaurinko),
  Kajaani_Castle_Ruins_Finland.JPG (2013), Kajaani_Castle_ruins_-_panoramio.jpg (2004), Kajaani_Castle_ruins_1–3.jpg
  (2013), Kajaanin_linna.jpg (2003), Kajaanin_linna2.jpg (2016), Kajaneborg.jpg (2021), Former_chapel_of_the_Kajaani_Castle.jpg
  (2022), Kainuu,_Finland_-_panoramio(1).jpg (2011, talvi), The_castle_ruins_of_Kajaani.JPG (2014),
  Kajaani_Castle_ruins_-_tower_remains.jpg (2018). Historialliset: Cajanaborg.jpg (pohjapiirros ja leikkaukset 1729),
  Kajana.jpg ja Kajana_illustrata_1.tif (puupiirrokset, linna ehjänä), Aleksander_Thesleff_Ruins…tif (1800-luvun
  piirros: rauniot ja puusilta kivipilarein). Re-enlistment-kuvat (2023) näyttävät vain muurin pintaa.
- Havainto:
  - **Pyöreä tykkitorni** (2021_06, 2018): halkaisija noin 10–11 m ja korkeus noin 6–7 m pihan tasosta. Ovi on 1,5 m
    korkea, ja sen yläpuolella on kivipalkki. Yläreuna on rikkonainen ja hammastettu. Seinässä on 2–3 pientä
    ampuma-aukkoa (noin 0,5 × 0,4 m) ja ylhäällä yksi isompi ikkuna-aukko (noin 0,8 × 1 m). Joelta katsottuna
    (2013 ja 2021_01) tornin yläreuna on lähes Linnansillan kannen tasalla. Pohjapiirroksessa 1729 tornit ovat
    pitkän akselin kummassakin päässä, kuten pelissä.
  - **Muurit** ovat 3–5 m korkeita ja paksuja. Raunioiden sisällä on paljon poikkimuureja, jotka jakavat ne
    kellarihuoneiksi (2003, 2011 talvi, 2013, 2016 ja 2021: huoneita noin 4 × 6 m). Muureissa on holvattuja
    kaari-aukkoja ja oviaukkoja (puoliympyräkaari, noin 1,2 m leveä) sekä syvennyksiä ja ikkuna-aukkoja. Muurien
    päällä on paksu turve tai nurmi, joka roikkuu reunoilla.
  - **Kivi**: sekaladottua luonnonkiveä, harmaata ja punertavaa graniittia vaalein saumoin. Auringossa koko
    seinäpinnan mediaani on Color(0.67, 0.62, 0.56) (2021_02 lähikuva) ja tornin Color(0.58, 0.55, 0.53).
    Saman kuvan punertavimmat 15 % pikseleistä ovat keskimäärin Color(0.75, 0.64, 0.54) ja harmaimmat
    15 % Color(0.58, 0.58, 0.57).
  - **Saaren reuna**: koko saarta kiertää matala, tasainen laiturimuuri hakatuista harmaista graniittilohkoista,
    noin 0,6–0,9 m vedenpinnan yläpuolella (2004, 2013, 2021_01 ja 2021_07). Mitattu auringossa
    Color(0.55, 0.53, 0.50). Muurin ja raunioiden välissä on nurmikkoa.
  - **Piha**: Linnansillan alla ja sisäpihalla mukulakiveys (2010: Kajaani_Castle_2, 4 ja 6), muualla hiekkaa,
    nurmea ja kalliota.
  - Raunioiden sisällä kasvaa iso hopeanharmaa paju tai salava (2004, 2013, 2014): latvus noin 8 m leveä ja vaalean
    harmaanvihreä.
  - Kaiteet: 2003 kuvassa mustat putkikaiteet sisämuurien päällä (sopii peliin). 2016 alkaen harmaat
    pystypinnakaiteet ja portit. Infotolpat (tummanharmaat lieriöt) ovat 2010-luvulta.
- Ehdotus:
  - Tornit: `B.cyl(3.4, 3.8, 3.6, 14)` → **`B.cyl(5.0, 5.4, 6.5, 20)`**, keskikohta y + 3.0 (yläreuna noin 6,2 m maasta).
    Törmäyslieriön koko samaksi. Yläreunaan 8–10 satunnaista hammasta (`boxm(1.0, 0.4–0.9, 1.2)` kehällä), oviaukko
    (tumma `boxm(1.0, 1.5, 0.3)` ja vaalea kivipalkki `boxm(1.4, 0.3, 0.4)` päällä) ja 2–3 ampuma-aukkoa tummina
    laatikkoina.
  - Muurit: korkeus `1.2 + 1.8·|sin|` → **3.0 + 1.5·|sin| + satunnainen 0…0,6** (3–5 m). Lisää 4–6 poikkimuuria
    pitkän akselin poikki (`obb.ax`-suunnassa 5–7 m välein, paksuus 1,2 m, korkeus 2,5–3,5 m), ja jokaiseen yksi
    oviaukko. Lisää holvikaaret: puoliympyrä `cyl(0.6, 0.6, 1.3, 10)` kierrettynä muurin läpi tummana ja sen alle
    1,2 m korkea tumma aukko.
  - Väri: `stone` Color(0.5, 0.49, 0.46) → **Color(0.60, 0.56, 0.51)** (lämpimämpi ja vaaleampi). Vaihtele
    laatikoiden sävyä ±0,06 ja anna 20 %:lle punertava Color(0.68, 0.58, 0.49). Nurmi muurien päälle on jo
    pelissä; tee siitä 0,25 m paksu ja 0,2 m reunan yli roikkuva.
  - Laiturimuuri: kierrä saaren rantaviiva (ruudut, joissa `code_at` on vesi saaren ympärillä tai linnan pohjasta
    noin 6–10 m ulospäin) yhtenäisellä **0,8 m korkealla ja 1,0 m leveällä harmaalla lohkomuurilla**
    Color(0.55, 0.53, 0.50), lohkot 1,5–2 m pitkiä ja niiden välissä tumma sauma 0,03 m.
  - Lattia: mukulakivipinta (tumma harmaa, `paving`) Linnansillan alle ja tornien väliselle pihalle.
  - Puu: yksi iso hopeapaju raunioiden länsiosaan, latvus Color(0.62, 0.68, 0.62) ja halkaisija noin 8 m (vain jos
    `_tree_clear_spots` sallii).
- 90-luvulla: kyllä (rauniot 1600-luvulta, restaurointivuodet tarkistamatta). Laiturimuuri ja
  mukulakiveys ovat jo 2004 kuvassa ja vanhan näköisiä. Infotolpat ja harmaat pinnakaiteet ovat 2010-luvulta (ei
  90-luvulla). Pajun ikä on epävarma.
- Varmuus: korkea (tornin mittasuhteet, muurien korkeus, poikkimuurit, laiturimuuri), keski (tarkat mitat:
  laserin keskiarvo 134,6 m ja saaren maa 130,4 m eli 4,2 m on koko pohjan keskiarvo matalat sisäpihat mukaan
  lukien).

### Linnansilta eli Ämmäkosken silta, Ahontie linnansaaren yli (OSM-tie "Ahontie" bridge, `_bridge`)
- Kuvat: Ämmäkoski_Bridge_Kajaani_20210421_01.jpg ja _02.jpg (2021, aurinko), Kajaani_Castle_4.jpg (2010, alta),
  Kajaani_Castle_ruins_-_panoramio.jpg (2004), Kajaani_Castle_Ruins_Finland.JPG (2013, joelta),
  Kajaani_Castle_Ruins_20210421_05.jpg ja _07.jpg (2021), Kainuu,_Finland_-_panoramio.jpg (2011).
- Havainto:
  - **Pilarit**: pitkät seinämäiset pilarit hakatuista, rustikoiduista graniittilohkoista (lohkot noin 0,9 × 0,5 m),
    päät puoliympyrän muotoiset, päällä betoninen kansipalkki. Pilari on koko sillan levyinen (noin 12 m) ja noin
    2,5 m paksu. Joelta (2013) näkyy kaksi jänneväliä saaren kummallakin puolella, eli pilarit noin 25–30 m välein.
    Mitattu väri auringossa Color(0.83, 0.75, 0.68) (vaalea punertava graniitti, 2021_01; varjopuoli on lähes
    musta vastavalossa). Pohjoispäässä maatuki on betonia.
  - **Kansi**: ohut, noin 1 m korkea päällysrakenne (2021: harmaat teräspalkit, betonilaatta ulokkeena; 2010 kuvassa
    kannen alla betonipalkit ja paksu betoninen reunapalkki). Silta on matala ja suora: linnan tornin yläreuna on
    lähes kannen tasolla.
  - **Kaide**: 2004 ja 2010 kuvissa **betonipylväät** (noin 0,35 m leveät ja 1,1 m korkeat, välit 3–4 m) ja niiden
    välissä **siniseksi maalatut teräspinnakaidepaneelit** (pystypinnat noin 0,12 m välein, ylä- ja välijohde).
    Kaide on paksun betonisen reunapalkin päällä. 2021 kaide on vaihdettu harmaaseen teräskaiteeseen, jossa on
    teräspylväät noin 2,5 m välein.
  - **Valaisimet**: korkeat (noin 10–12 m) harmaat pylväät, joissa yksi kaareva varsi ja litteä valaisin, kaiteen
    linjassa toisella puolella (2004 ja 2021). Eteläpään rannassa useita valkoisia lipputankoja (2021; 90-luvusta ei
    tietoa).
- Ehdotus (`_bridge`, kun tie on Linnansilta, eli silta kulkee `LINNA_ID`:n yli; muille autosilloille sama sopii,
  jos niistä ei ole kuvaa):
  - Kaide: nykyinen umpinainen 0,4 m leveä ja 1,0 m korkea vaaleanharmaa laatikko → betonireunapalkki
    `boxm(0.5, 0.35, len)` Color(0.70, 0.70, 0.68), sen päälle 3,5 m välein betonipylväät `boxm(0.35, 1.1, 0.35)`
    samaa väriä ja pylväiden väliin **sininen pinnakaide**: ylä- ja välijohde `boxm(0.06, 0.06, väli)` sekä
    pystypinnat `boxm(0.03, 0.9, 0.03)` 0,12 m välein, väri **Color(0.30, 0.40, 0.60)** (2004 ja 2010 kuvissa
    keskisininen; mitattu 2010 kuvasta sinisten pikselien mediaanina kirkkaassa vastavalossa, joten sävy on arvio;
    betonipylväät ja reunapalkki samassa kuvassa Color(0.58, 0.58, 0.60)). Pinnat kannattaa tehdä
    MultiMeshillä. Törmäys pysyy laatikkona.
  - Pilarit: `boxm(half*2, ph, 1.2)` Color(0.55, 0.55, 0.53) → pilari `boxm(half*2 + 4.0, ph, 2.5)` ja kumpaankin
    päähän puolilieriö `cyl(1.25, 1.25, ph, 12)`, väri **Color(0.74, 0.66, 0.60)** (vaalea punertava graniitti), sekä
    lohkosaumat tummina vaakaviivoina 0,5 m välein. Pilareita vain 25–30 m välein (nyt joka toinen 2–5 m pätkä).
    Pilarin yläpäähän betonipalkki `boxm(half*2 + 4.2, 0.4, 2.7)` Color(0.70, 0.70, 0.68).
  - Kansi: kansilaatta on nyt 0,5 m. **Lisää sen alle 0,8 m korkeat harmaat palkit** Color(0.45, 0.48, 0.50)
    (2021) tai betonipalkit (2010), 3–4 kpl kannen leveydellä.
  - Jalkakäytävät: sillan OSM-jalkakäytävät (footway ±1 m Ahontiestä) jäävät nyt pois, koska ne ovat alle 90 m
    linnasta. Oikealla sillalla ne ovat ajoradan kummallakin puolella, eli koko leveys on noin 12 m. Kannattaa
    leventää Linnansillan kantta `half + 2.5`:llä ja siirtää kaiteet jalkakäytävien ulkoreunalle. Kävelysilta
    saarelle (footway, 45 m) on oikein pois.
- 90-luvulla: kyllä (pilarit ovat vanhoja; 2004 kuvan betonipylväs- ja teräskaide on todennäköisesti 90-luvun asu).
  **Ristiriita** pelin nykyisen "umpinainen vaaleanharmaa betonikaide (1991 kuva)" kanssa, ks. Ristiriidat.
- Varmuus: korkea (pilarien muoto ja materiaali, kaiteen rakenne 2004–2010), keski (kaiteen väri 90-luvulla,
  jänneväli).

### Rautatieasema, Asemakatu 1 (OSM 157295018, `_build_station`)
- Kuvat: Kajaani_railway_station.jpg (2006, talvi, pilvinen: laiturin puoli ja itäpääty), Intercity_Kajaanin_asemalla.JPG
  (2007, laituri ylhäältä), Kajaanin_asema.jpg (2016, aurinko: laiturin puoli ja itäpääty), Kajaanin_rautatieasema_1.jpg
  (2018), Kajaani1.jpg (2023, talvi: kadun puoli edestä), Kajaani_railway_station_20260526.jpg (2026).
- Havainto (kartan mukaan katu on pohjoisessa ja laiturit etelässä):
  - **Erkkeri kadun puolella** (2023), keskipäädyn vasemmalla puolella kuten pelissä, on **monikulmainen** (puolikas
    kahdeksankulmio, 5 tahkoa näkyvissä) eikä pyöreä. Katto on matala kahdeksantahkoinen pyramidi, jossa on vähän
    kellomainen räystäs, eikä korkea kartio. Alakerran tahkot ovat umpinaisia pystylautapaneeleja harmaansinisin
    kehyksin (ikkunoita ei näy), ja kerrosten välissä on suomupaanuvyö. Yläkerrassa on jokaisessa tahkossa kapea
    2×3-ruutuinen ikkuna.
  - **Toinen erkkeri on itäpäädyssä** (2006, 2016): vain yläkerrassa, kolmitahkoinen ja konsolien varassa, oma
    punainen aumakatto. Sen alla ikkuna ja pieni lippakatos ovella.
  - **Siivet**: kadulta katsottuna oikeassa päässä (länsi) on **yksikerroksinen siipi** (pitkä ikkunarivi, kyltti
    "Rautatieasema"). Laiturin puolelta (2006, 2016) sama matala siipi on vasemmassa päässä, ja sen päätyseinässä on
    kaksipuolinen laiturikello konsolissa. Itäpää on **kaksikerroksinen päätyyn asti** (ei matalaa siipeä).
    Pelissä matalat 1,5-kerroksiset siivet ovat molemmissa päissä.
  - **Keskipääty kadulle**: päätykolmion huipulla on **shakkiruutukoriste** (4 riviä × 8 harmaata ja valkoista
    ruutua, noin 2,5 × 1,2 m), sen alla kolmen ikkunan ryhmä. Kello (valkoinen taulu ja musta reunus) on suomupaanuvyön
    kohdalla oven yläpuolella ja vähän oikealla. Pariovissa lasiruudut ja 8-ruutuinen ylä-ikkuna.
  - Laiturin puolella kaksi poikkipäätyä, kummankin huipulla pieni ruutuikkuna (2006, 2016), kuten pelissä.
  - **Valkoiset syöksytorvet** (halkaisija noin 0,15 m) kulkevat räystäältä maahan joka nurkassa ja päätyjen
    reunoilla, alhaalla ulospäin kääntyvät, ja ne ovat näkyvä pystyaihe. Katolla harjakaide ja 2–3 matalaa
    tuuletusikkunaa (kattolyhtyä) ritilöin sekä punatiiliset piiput (2023: kolme kadun puolella).
  - Väritys 2006–2026: vaalea kerma ja harmaansiniset listat, eikä 1978 kuvan kaksivärisyyttä. Mitattu 2006
    (pilvinen, taivas Color(0.76, 0.84, 0.91)): seinä Color(0.77, 0.76, 0.72), suomupaanu Color(0.66, 0.66, 0.62)
    ja listat Color(0.54, 0.56, 0.58). Auringossa 2016: seinä Color(0.95, 0.89, 0.84) ja punainen pelti
    Color(0.71, 0.45, 0.41).
- Ehdotus:
  - Erkkeri: `B.cyl(1.9, 1.9, main_h, 16)` → **`B.cyl(1.9, 1.9, main_h, 8)`** (kahdeksankulmio, ja seinän puolelle
    jäävä puolikas uppoaa runkoon). Katto `cyl(0.0, 2.3, 3.2, 16)` → **`cyl(0.0, 2.2, 1.3, 8)`** ja räystäs
    `cyl(2.2, 2.3, 0.15, 8)`. Alakerran ikkunat (`fl == 0`) pois erkkeristä. Yläkerran ikkunoita 5 (kulmat −72°…+72°),
    leveys 0.7.
  - Itäpäätyyn yläkerran kolmitahkoinen erkkeri: `cyl(1.4, 1.4, 3.0, 6)` puolikkaana 0,9 m ulos seinästä
    yläkerran korkeudella (y = plinth + 3.6 … 6.6), alla 2 konsolia ja päällä punainen `cyl(0, 1.6, 1.0, 6)`.
  - Siivet: tee **länsipäähän** (kadulta katsoen oikealle) yksikerroksinen siipi `wing_h = 4.6` ja **itäpää
    kaksikerroksiseksi** jatkamalla päärunkoa (`main_l = L * 0.75` ja yksi siipi `L * 0.25`). Laiturikello (kaksipuolinen,
    konsoli) matalan siiven laiturin puoleiseen nurkkaan noin 3 m korkeudelle.
  - Keskipäädyn huipulle shakkiruutulevy: 4 × 8 ruutua 0,3 m, vuorotellen ST_TRIM ja harmaansininen, 0,05 m
    seinän edessä.
  - Syöksytorvet: `B.cyl(0.07, 0.07, korkeus, 8)` valkoisena (Color(0.95, 0.95, 0.93)) päärungon kulmiin, erkkerin
    molemmin puolin ja siipien nurkkiin, ja alapäähän 0,4 m ulos kääntyvä pätkä.
  - Väritys: pidä 1978 kaksivärisyys, koska 90-luvun väri on edelleen tarkistamatta. Vanhin tämän ryhmän kuva (2006)
    on jo kerma ja harmaansininen: ST_DARK → Color(0.90, 0.87, 0.78), ST_OCHRE → Color(0.84, 0.81, 0.72),
    listat → Color(0.55, 0.60, 0.66). Jos 90-luvun kuva löytyy, valinta sen mukaan.
- 90-luvulla: kyllä (Nyström 1904; muoto ei ole muuttunut). Väritys 90-luvulla on epävarma (1978 kaksivärinen, 2006
  kerma). Kuvien VR-kyltti, linja-autokyltit ja syöksytorvien alapäät ovat uudempia.
- Varmuus: korkea (erkkerin monikulmaisuus ja matala katto, yksi matala siipi, shakkiruutu, syöksytorvet), keski
  (mittasuhteet), matala (90-luvun väri).

### Ortodoksinen kirkko (Kristuksen kirkastumisen kirkko), Kirkkokatu 17 (OSM 643101568, ei omaa funktiota: tavallinen talo `_build_buildings`; vain Evakkokivi käyttää `ORTODOKSI_ID`:tä)
- Kuvat: KajaaniOrthodoxChurch.jpg (2011, aurinko, edestä), Kajaanin_ortodoksinen_kirkko.jpg (2016, aurinko),
  Church_of_the_Transfiguration_of_Christ_Kajaani_20210421_01.jpg ja _02.jpg (2021, kevätaurinko: sivu ja
  kellotorni), …_20210623.jpg (2021).
- Havainto:
  - **Punatiilikirkko**, jonka keskellä on matala **monikulmainen (8- tai 12-tahkoinen) tiilirumpu** ja sen päällä
    **matala punainen peltikupoli** säteittäisin konesaumoin. Kupolin huipulla on kahdeksankulmainen lyhty, jossa
    on ikkuna joka tahkossa (valkoiset puitteet), punainen suippo katto ja kultainen ortodoksinen risti.
  - **Etuosa (eteinen)** on leveä, matala harjakattoinen tiilisiipi, jossa on valkoiset räystäslaudat ja risti
    päädyn huipulla. Keskellä on **valkoiseksi rapattu pystykenttä** räystäästä sisäänkäyntikatokseen asti. Siinä
    on iso ikkuna (4 saraketta × 4 riviä, yläreuna päädyn kaltevuuden mukaan porrastettu) ja sen alla
    **ikonimosaiikki** (Kirkastuminen, noin 1,4 × 0,8 m, kulta, sininen ja punainen). Sisäänkäynnillä on tasakattoinen
    tumma lippakatos ja puiset lasitetut pariovet.
  - Sivuilla on kolmen kapean suippokaari-ikkunan ryhmiä valkoisessa porrastetussa (pykälöidyssä) rappauskehyksessä
    ja punaiseksi maalatut ikkunapellit ja räystäät.
  - **Kellotorni** on kirkon oikealla takakulmassa (edestä katsoen) matalan välisiiven päässä. Neliön muotoinen
    tiilitorni (noin 5 × 5 m), ylhäällä iso kelloaukko tummin pystysälein, matala vihertävä (patinoitunut kupari)
    pyramidikatto leveällä räystäällä ja sen päällä **hyvin korkea ja hoikka musta neulamainen suippo** (noin 12 m)
    kultaisella ristillä. Suippo on korkeampi kuin kupoli.
  - Pihana sorakenttä edessä, mäntyjä ja kuusia ympärillä.
  - Mitattu (2011, aurinko edestä): tiili saumoineen Color(0.72, 0.52, 0.40), kupoli Color(0.82, 0.55, 0.53)
    (2021 auringossa Color(0.86, 0.56, 0.53)), valkoinen kenttä Color(0.90, 0.90, 0.91), suippo Color(0.42, 0.42,
    0.47) (vastavalossa tummempi), kellotornin räystäs vihertävä.
  - Laser: `ez = rz = 159,6`, `lroof = flat`, maa 150,2 m, eli keskikorkeus noin 9,4 m (kupoli ja lyhty
    keskiarvoistuvat).
- Ehdotus: oma `_build_orthodox()` `ORTODOKSI_ID`:lle (lisää `CUSTOM`-listaan), kehys +Z sorakentälle tai lähimmälle
  kadulle (edusta):
  - Rumpu: `B.cyl(r, r, 9.0, 12)` (r ≈ 0,4 × pohjan lyhyempi sivu, noin 8–9 m), tiili **Color(0.70, 0.45, 0.35)**
    (BRICK-materiaali ja vaaleat saumat, jos käytössä; keskiarvo saumoineen Color(0.72, 0.52, 0.40)). Yläreunaan
    punainen räystäslista.
  - Kupoli: puolipallo litistettynä `sphere(r + 0.3)` ja `scale.y = 0.35`, tai rengaspino. Väri **Color(0.78, 0.45,
    0.42)** (haalistunut punainen pelti), 12–16 tummempaa saumaviivaa.
  - Lyhty: `cyl(1.3, 1.3, 1.2, 8)` valkoinen runko, 8 tummaa ikkunaa `boxm(0.7, 0.8, 0.05)`, päällä punainen
    `cyl(0.0, 1.6, 0.8, 8)` ja kultainen risti (pystypuu ja kolme poikkipuuta, alin vino).
  - Eteinen: harjakattoinen laatikko pohjan etureunaan (leveys noin 14 m, syvyys 5 m, räystäs 7 m, harja 9 m),
    harja kohti rumpua, ja punainen tai tummanpunainen peltikatto. Keskelle valkoinen kenttä 3,5 m leveä
    räystäästä 3 m:n korkeudelle, siinä ikkuna 4 × 4 ruutua (2,6 × 3,0 m) ja sen alla mosaiikkilevy
    1,4 × 0,8 m (kultainen pohja ja kolme tummaa hahmoa). Lippakatos `boxm(4.5, 0.25, 1.5)` tumma 3 m:n korkeudelle
    ja puupariovet `boxm(2.6, 2.4, 0.1)` Color(0.45, 0.30, 0.18).
  - Kellotorni oikeaan takakulmaan: `boxm(5, 9, 5)` tiiltä, kelloaukko 3,5 × 1,6 m tummin säleinä yläosaan,
    vihertävä pyramidikatto `cyl(0, 3.8, 1.0, 4)` (45° kierto) Color(0.42, 0.52, 0.45) ja suippo
    **`cyl(0.0, 0.9, 12.0, 4)`** Color(0.15, 0.15, 0.17) sekä kultainen risti. Välisiipi tornin ja rummun väliin
    yksikerroksinen tasakattoinen tiililaatikko.
  - Evakkokivi on jo kirkon pihalla: jätä se edustan sorakentälle.
- 90-luvulla: kyllä (vihitty 1958, tiettävästi arkkitehti Ilmari Ahonen; tarkistettava). Kellotorni ja kupoli ovat
  alkuperäisiä. Kuvien autot ja pyörät ovat uudempia.
- Varmuus: korkea (muoto, materiaalit, kellotornin suippo), keski (mitat; laserin 9,4 m on keskiarvo).

### Pietari Brahen patsas, torin ranta (POI "Pietari Brahe", `_build_statues`)
- Kuvat: The_statue_of_Per_Brahe_in_Kajaani.JPG (vuosi ei tiedossa, 2010–2020-luku: taustalla työmaa-aita ja
  parakit; kirkas aurinko edestä vasemmalta).
- Havainto: Hahmon yläpuolinen mittasuhde: **hahmo (hattu mukaan lukien) on noin 1,5 kertaa jalustan korkuinen**, ja
  jalusta on noin 0,9 kertaa niin leveä kuin korkea. Jalusta on vaaleanharmaa graniitti, **kahdesta päällekkäisestä
  lohkosta** (vaakasauma noin 42 % korkeudesta alhaalta). Teksti PIETARI BRAHE on kaiverrettu yläreunan lähelle
  etusivulle, ja hahmon alla on ohut pronssilaatta. Hahmo: leveälierinen, toiselta puolelta ylös käännetty
  kavaljeerihattu, olkapäille ulottuvat kiharat, viikset ja pukinparta, leveäkauluksinen nuttu, vyö, **polviin
  ulottuvat pöhöt housut** ja sukat kenkineen. **Oikea käsi on lanteella kyynärpää ulospäin, ja vasen käsi lepää
  vasemmalla kupeella roikkuvan miekan kahvalla** (miekka vinosti taaksepäin). Pronssi on tumman harmaa, ja patina
  on vähäinen: auringossa nuttu Color(0.51, 0.52, 0.50), housut Color(0.44, 0.42, 0.37) ja sääri Color(0.40, 0.41,
  0.37). Jalusta auringossa Color(0.71, 0.68, 0.63). Edessä on **yksi pitkä matala kukkapenkki** (noin 4,5 × 0,9 m,
  0,25 m korkea harmaa betonireunus, oransseja ja keltaisia samettikukkia ja hopeanharmaita lehtikasveja). Ympärillä
  hiekka- ja kivetty kenttä.
- Ehdotus:
  - Jalusta `Vector3(1.5, 1.9, 1.5)` → kaksi lohkoa: alempi `boxm(1.45, 0.7, 1.45)` ja ylempi `boxm(1.4, 0.95, 1.4)`
    (yhteensä 1,65 m) väriä GRANITE.lightened(0.1). Hahmon korkeus `height: 1.95` → **2.45** (veistos on
    yli-ihmiskokoinen), ja sen alle pronssilaatta `boxm(1.0, 0.06, 0.8)`.
  - Asento: `Idle` → sellainen animaatio tai asento, jossa oikea käsi on lanteella. Jos sellaista ei ole, käännä
    oikeaa olkaa ja kyynärvartta luilla (pose.gd). Miekka vasemmalle kupeelle vinoon taaksepäin (nykyinen 55°
    kallistus on oikea suunta), ja vasen käsi miekan kahvalle.
  - Housut: lisää lantiolle ja reisille pronssinen pullistuma (litistetty pallo `sphere(0.22)` kummallekin reidelle,
    `scale(1.0, 1.3, 1.0)`, polviin asti).
  - Hattu: lieri `cyl(0.38…)` on hyvä. Käännä lierin toinen puoli ylös erillisellä puolikiekolla (kallistus noin 50°).
  - Kukkapenkit: kaksi sivupenkkiä (`sx * 2.0`, 0,8 × 3,0 m) → **yksi penkki jalustan eteen** (+Z, 1,2 m jalustasta),
    4,5 × 0,9 m, betonireunus Color(0.62, 0.60, 0.57) 0,25 m korkea, kukat oranssi Color(0.95, 0.55, 0.1) ja keltainen
    Color(0.95, 0.8, 0.15).
  - Pronssin väri: BRONZE Color(0.32, 0.36, 0.26) on vihertävämpi kuin kuvassa. Brahelle **Color(0.36, 0.37, 0.34)**
    (tumma harmaa pronssi).
- 90-luvulla: kyllä (Liipola 1954, torin rannassa 1976 alkaen). Kukkapenkin asu ja paikka ovat kuvan ajalta
  (vuosi epäselvä), joten 90-luvulla ne voivat olla erilaiset.
- Varmuus: korkea (jalustan ja hahmon mittasuhteet, asento, housut), keski (kukkapenkki 90-luvulla).

### Louis Sparren muistokivi, Kalkkisillantie (ei pelissä)
- Kuvat: Louis_Sparren_muistokivi_Kajaani.jpg (16.7.2020, pilvinen pouta). Commons-sivu: "pystytetty vuonna 1980",
  sijainti 64.230046 N 27.729987 E, pelin kehyksessä **(−412, −1119)**, piha- tai nurmikkoruutu (`code` 2, maa
  127,0 m) Ämmäkosken kohdalla joen rannassa (kuvassa joki näkyy kaiteen takana), noin 120 m Jääkärimuistomerkistä länteen.
- Havainto: karkea harmaa luonnonkivilohkare, noin 1,2 m korkea, 1,4 m leveä ja 0,6 m paksu, etupinta lähes
  tasainen, jäkälälaikkuja. Etupinnassa tumma pronssilaatta (noin 0,5 × 0,4 m, neljä niittiä kulmissa), teksti
  "LOUIS SPARRE / KAINUUSSA 1892–1894 / HÄN KUVASI KAINUUN KANSAN ELÄMÄÄ TERVAKULTTUURIN VIIMEKAUDELLA". Takana
  joen puolella musta teräspinnakaide (pinnat noin 0,12 m välein, 1,1 m korkea).
- Ehdotus: lisää `_build_statues`:iin `_monument_root(Vector2(-412.4, -1119.1))`: kivi `B.boxm(1.4, 1.2, 0.6)` tai
  litistetty `sphere(0.75)` (`scale(1.0, 0.85, 0.45)`), väri Color(0.55, 0.54, 0.50). Pronssilaatta `boxm(0.5, 0.4,
  0.03)` BRONZE_DARK 0,75 m korkeudelle etupintaan ja `_engrave` "LOUIS SPARRE\nKAINUUSSA 1892–1894". Kaide vain, jos
  se on 90-luvulta (ei tiedossa: jätä pois).
- 90-luvulla: kyllä (1980).
- Varmuus: korkea (paikka ja vuosi Commons-kuvauksesta), keski (mitat).

### Kaupunginteatteri ("Teatteritalo"), POI "Kajaanin kaupunginteatteri" talon 571430612 (Pohjolankatu 13) koillissiivessä Kauppakadun puolella (tavallinen talo, kyltti `POI_SIGNS`; talolle myös `SIGNS`-kyltti KAJAANIN KAUPUNGINTALO)
- Kuvat: KajaaniTheatre01.jpg ja KajaaniTheatre02.jpg (31.10.2019, Commons-kuvaus "Kajaanin kaupunginteatteri 2019";
  talvi, pilvinen ja hämärä: seinä mitattu Color(0.39, 0.40, 0.39), kun taivas on Color(0.85, 0.88, 0.88)).
- Havainto: iso **yksikerroksinen, korkea puutalo** liikennevaloristeyksen kulmassa, L-muotoinen: kaksi pitkää
  siipeä kadun suuntaisesti. **Jyrkät harja- ja aumakatot** (lumen alla), joissa pieniä kolmiomaisia kattolyhtyjä
  (noin 8 kpl), useita tiilipiippuja, **kaksi isoa koristepäätyä** (puupitsi- ja sveitsiläistyyli,
  suippokaari-ikkunat, tuuliluudissa koristeet ja huipuissa korkeat valkoiset tangot) sekä **kahdeksankulmainen
  kulmatorni** kahden siiven sisäkulmassa. Tornissa kapeat ikkunat ja suippo kattohattu, ja huipulla korkea tanko
  (yhteensä noin 2 kertaa räystään korkeus). Seinät vaalean kermanharmaat ja pystyrimat, **oliivinvihreät tai
  harmaanvihreät listat**: nurkkalaudat, ikkunoiden väliset pystylistat ja ikkunoiden alla kaarevat koristekaaret.
  Ikkunat korkeat ja ruudutetut (yläosassa pienruudut), valkoiset puitteet. Korkea tumma (punaruskea) kivisokkeli.
  Sivuovella teräsportaat (uudemmat).
- Ehdotus: kartan talo 571430612 on nyt tasakattoinen (laser `flat`, 153,2). Kuvan mukaan ainakin teatterin siipi
  (POI:n kohta ja kulma) on harja- tai aumakattoinen puutalo. Kuva voittaa laserin: `BUILDING_LOOKS`-rivi
  `571430612: {"col": Color(0.88, 0.87, 0.80), "kind": WOOD, "levels": 1, "flat": false}`, ja jos rakennus tehdään
  omalla funktiolla: räystäs noin 6 m, katon nousu noin 4 m, listat Color(0.45, 0.48, 0.38), sokkeli Color(0.35,
  0.25, 0.22) 0,9 m, kulmatorni `cyl(1.6, 1.6, 8.0, 8)` ja suippo `cyl(0, 2.0, 3.0, 8)` sekä 2 koristepäätyä
  pitkille sivuille. Seinän ja listan värit on johdettu hämärän kuvan suhteista, ja sävyt ovat arvioita.
- 90-luvulla: todennäköisesti kyllä (vanha puutalo), mutta **tunnistus on epävarma**: kuvissa ei ole koordinaatteja,
  ja on tarkistettava, onko kuvan talo juuri 571430612 (U-muotoinen 97 × 109 m pohja, jolle peli antaa kyltin
  KAJAANIN KAUPUNGINTALO) vai sen viereinen talo. Myös se, toimiko teatteri talossa 90-luvulla, on tarkistamatta.
- Varmuus: korkea (ulkonäkö), matala (mikä OSM-talo ja kyltin oikeellisuus).

### Koivukosken voimalaitos ja pato, Brahenkatu 1a (OSM 116907604, tavallinen talo; pato ei pelissä)
- Kuvat: Hydroelectric_plant_in_Kajaaninjoki.JPG (26.7.2014, aurinko, alavirran puolelta vedenpinnan tasolta),
  Kajaaninjoki.jpg (14.9.2016, aurinko, yläjuoksun puolelta altaan yli).
- Havainto: tunnistus: kuvan 2016 vasemmalla rannalla (etelä) keskustan kerrostalot, ja taustalla oikealla silta.
  Kartassa Koivukosken porras on kohdassa x −160…−80, z −760…−720 (vedenpinta 137,5 → 130,0 m) ja voimala on sen
  eteläpäässä. Valkoiseksi rapattu funkislaatikko, tasakatto ja suora räystäsreuna kaikilla näkyvillä sivuilla.
  Alavirran sivulla kolme ikkunariviä: ylhäällä 13 pientä neliöikkunaa ja alla kaksi riviä korkeita kapeita
  ikkunoita (9 kpl). Yläjuoksun sivulla korkeat ikkunat ruskeiden pilasterien välissä ja kaupungin vaakuna (sininen
  ja valkoinen). Toinen nurkka on korkeampi, tornimainen ja pystynauhaikkunoin. Talo seisoo tumman betonijalustan
  päällä. Vieressä **pato**: betoninen patoseinä, 2–3 juoksutusaukkoa ja niiden päällä **valkoiset tasakattoiset
  luukkukopit** (noin 3 × 3 × 2,5 m, ruskea ovi ja ikkunanauha), mustat teräskaiteet ja nostokoneistot. Padon yläpuolella
  tyyni allas, alapuolella kalliorannat ja kivetty rantamuuri.
  - Mitattu: seinä auringossa ylivalottunut Color(0.99, 1.0, 0.98); pilasterit Color(0.64, 0.49, 0.44); patokannen
    betoni Color(0.59, 0.53, 0.46); altaan vesi (taivaan heijastus) Color(0.19, 0.35, 0.53).
- Ehdotus: `BUILDING_LOOKS`: `116907604: {"col": Color(0.93, 0.92, 0.88), "kind": PLASTER, "flat": true}`.
  Kahdessa kuvassa ei näy päätykolmiota, vaikka laser antaa `gable` (143,1 / 148,3): laserin harjaero on luultavasti
  korkeampi nurkkatorni. Pilasterit Color(0.50, 0.36, 0.30) yläjuoksun sivulle. **Pato**: vedenpinnan portaan
  kohdalle (z ≈ −740, x −160…−80) pystysuora betoniseinä Color(0.60, 0.58, 0.55) alakanavan pohjasta altaan
  pinnan yläpuolelle +1,2 m, kannella musta putkikaide ja 2 valkoista luukkukoppia. Silloin vaahtolaikat vain
  padon alapuolelle (nyt koko vinossa pinnassa).
- 90-luvulla: todennäköisesti kyllä (rakennusvuosi tarkistamatta; funkistyyli viittaa 1940–50-lukuun). Rannan
  mustat kaiteet ja oikean rannan kerrostalot voivat olla uudempia.
- Varmuus: keski (tunnistus ja vuosi), korkea (ulkonäkö).

### Kajaaninjoki ja Ämmäkoski (vedet `_build_water`; Ämmäkosken pato ja voimala, OSM 828152690, tavallinen talo)
- Kuvat: Kajaaninjoki_at_Ämmäkoski.JPG (21.7.2009, Commons: "Ämmäkosken tervakanavan päätepisteen kohdalta alavirtaan
  Jauhokallion (oikealla) ja Lamminniemen (vasemmalla) suuntaan"), Kajaani_Castle_6.jpg (2010), Kajaani_Castle_Ruins_Finland.JPG
  (2013), A_pier_in_farm_Pyorre_towards_Kajaaninjoki.JPG (laituri, Pyörre), Ämmäkoski_vid_Kajana_-_Lennart_Forstén
  (1800-luvun piirros koskesta ja linnasta), Kajaani_I_Kajaanijoella.jpg (vanha mustavalkoinen kuva:
  höyryhinaaja tai tervavene joella).
- Havainto: Ämmäkosken alapuolella (2009) joki on tyyni ja leveä, ja rannoilla on lohkareita, kalliota ja
  sekametsää. Oikealla rannalla on louhittu kallioseinämä (kanavan pää) sekä punainen puurakennus ja laituri
  (Jauhokallio). Kaukana näkyy paperitehtaan hoikka vaalea betonipiippu. Veden väri on tumman ruskea humusvesi
  varjon puolella Color(0.20, 0.18, 0.15), ja taivasta heijastavalla pinnalla Color(0.19, 0.35, 0.53). Linnan kohdalla
  (2010, 2013) vesi on tyyni ja tumma, ja virta näkyy vain sillan pilarien ympärillä. Kartan Ämmäkosken porras on
  x −400, z −1120…−1080 (129,9 → 123,2 m) eli linnan alapuolella voimalaitoksen kohdalla.
- Ehdotus: `shaders/water.gdshader` syvän veden väri lähemmäs ruskeaa Color(0.20, 0.18, 0.15) (heijastus tuo sinisen).
  Ämmäkosken portaaseen sama käsittely kuin Koivukoskeen: pystysuora betonipato tai voimalan seinä, eikä 40 m
  vino vesirinne vaahtolaikkuineen. Pato- ja voimalakuvia ei ole tässä joukossa, joten ulkonäkö on tarkistettava
  (esim. Commons-luokka "Ämmäkoski" tai kunnan kuvat). **Tervakanava** ei näy kuvissa (vain sen alapää 2009).
- 90-luvulla: joki ja kosket kyllä; tervakanavan 90-luvun kunto ja Ämmäkosken voimalan vuosi tarkistamatta.
- Varmuus: keski.

### Paltaniemen kuvakirkko, sisätila (retki, `scripts/retki_paltaniemi.gd`; ei Kajaanin keskustan kartalla)
- Kuvat: Paltaniemi_Church_-_panoramio.jpg (2004, alttari), Paltaniemi_church_2–5.JPG (2009: kellotapuli, sakaristo,
  saarnatuoli ja virsitaulu, ulkoa), Paltaniemi_church_01.jpg ja interior_01–03.jpg (2019),
  Paltamo_-_Paltaniemi_Church_-_20200710110438.jpeg (2020).
- Havainto: seinät ovat **harmaanvalkoisiksi kalkittuja hirsiä** (sisävalossa Color(0.67, 0.65, 0.59)), alaosassa
  ja räystäslistan kohdalla **keltaokra vyö** (Color(0.60, 0.51, 0.29); katon rajassa Color(0.53, 0.37, 0.15)), eikä
  ruskeaa puulambria. Ikkunat ovat **kaarevayläreunaisia** (puoliympyrä), ruudutettuja ja valkopuitteisia. Katto
  on tynnyriholvi, ja vaakapalkit ovat maalattu täyteen kuvia (enkeleitä, raamatun kohtauksia, ruskeita ja kultaisia
  kehyskiehkuroita). Alttarin edessä valkoinen monikulmainen alttarikaide. Alttaritaulu on isossa kullatussa
  veistetyssä kehyksessä, ja alttarin kummallakin puolella on korkea musta ja punainen veistetty obeliski
  kultakoristein. Kristallikruunuissa punaisia lasiosia. Penkit ovat harmaita ja niiden päädyissä veistokset.
  Saarnatuoli on monivärinen (sininen, kulta ja punainen) ja siinä katos. Lisäksi valkoinen virsitaulu mustin
  numeroin ja punainen käytävämatto (pelissä on). Ulkoa (2009, 2019): keltaokra hirsikirkko tummin paanukatoin
  ja erillinen keltainen kaksikerroksinen kellotapuli lyhtyineen.
- Ehdotus: `wall_c` Color(0.9, 0.86, 0.74) → Color(0.82, 0.80, 0.74) (harmaanvalkoinen hirsi). Ruskea lambri
  `Color(0.45, 0.3, 0.17)` 1,1 m → keltaokra vyö Color(0.72, 0.60, 0.32) 0,5 m ja toinen kapea vyö katon rajaan.
  Ikkunat: suorakaide → kaari-ikkuna (`boxm(0.9, 1.6)` ja sen päälle puolikiekko `cyl(0.45, 0.45, 0.05, 12)`)
  ja valkoiset puitteet 3 × 4 ruutua. Alttarin viereen 2 obeliskia (`cyl(0.05, 0.25, 2.6, 4)` musta Color(0.12, 0.1,
  0.1), punainen jalka ja kultaiset kiehkurat). Alttaritaulu kultaiseen kehykseen. Saarnatuolille sininen
  Color(0.25, 0.4, 0.6) ja kultaiset listat. Katon palkkeihin vaalea Color(0.85, 0.83, 0.78).
- 90-luvulla: kyllä (maalaukset 1700-luvulta). Kuvien sammutin, köysipuomit ja infotaulut ovat uudempia.
- Varmuus: korkea.

### Muut ryhmän kuvat (kartan ulkopuolella, myöhempiä tai ei maamerkkejä)
- **Sotilaspoikien muistomerkki** (Sotilaspoikien_mm_Kajaani.jpg, 2019): laatassa lukee "28.8.2004". Pelin
  pois jättäminen on oikein.
- **Puunkaatoon** (Emil Cedercreutz, Puunkaatoon_by_Emil_Cedercreutz.JPG, 2020): pronssinen metsuri kirves olalla
  graniittijalustalla okrankeltaisen rapatun talon edessä. Seinässä on kyltti, jossa on Kajaani Oy:n vanha merkki ja
  teksti "KAJAANI(N) PUUTAVARA-O(SAKEYHTIÖ)". Peli jättää teoksen pois 2000-luvun teoksena, mutta
  Cedercreutz kuoli 1949 ja patsas seisoo vanhan puutavarayhtiön talon edessä: **pystytysvuosi on tarkistettava**
  (POI (−619, −905)). Jos se on ennen vuotta 2000: noin 1,9 m metsuri (Looks, kirves oikealla olalla,
  lippalakki tai huopahattu) ja vaalea graniittijalusta noin 0,9 × 0,5 × 0,9 m. Varmuus: matala.
- **Johan Henrik Fieandtin muistomerkki** (2020): iso harmaa lohkare ja musta pronssilaatta nupukivialustalla
  nurmikolla. Pystytysvuosi ei näy kuvasta. Peli jättää sen pois 2000-luvun teoksena (ei ristiriitaa kuvan kanssa).
- **Rajajääkäripataljoona 8:n muistokivi** (2025): korkea (noin 2,5 m) harmaa lohkare, huipulla pronssinen
  tammenlehti ja kaksi pronssilaattaa, ympärillä ketjuaita teräspylväin kivetyllä aukiolla. Taustalla kasarmeja ja
  parkkipaikka, eli todennäköisesti Hoikankankaan varuskunnassa (`retki_varuskunta.gd`?). Paikka ja vuosi ovat
  tarkistamatta.
- **Sutelan perinnekivi** (2025), **Kalevala-muistomerkki Paltaniemellä**, **Paltaniementie** (2014),
  **Murtomäen asema** (2006, vihreä peltikatto ja valkoinen puuasema, rata sähköistetty) ja **Vuolijoen kirkko**
  (2011, sisä- ja ulkokuvat) ovat kartta-alueen ulkopuolella.
- **Uitonsalmen alikulkusilta** (6 kuvaa 2022, Commons: kiviholvisilta 1920, 64.296 N 28.001 E eli 12,7 km itään):
  radan alittava kaksiaukkoinen kiviholvisilta tummanruskeista lohkareista vaaleine saumoineen. Se on Kajaani–
  Kontiomäki-radalla, joten sitä voi käyttää junamatkan välianimaatiossa. Ei keskustan kartalla.
- **Ponttoonisilta paperitehtaan vieressä** (2014) ja **Ponttoonipolku** (kevät, vuosi ei tiedossa): avattava
  ponttoonisilta (teräsportaalit, nostovaijerit, liikennevalot ja puomit). Se on Renforsin Rannassa kartan
  länsipuolella ja todennäköisesti 2000-luvulta, joten ei pelissä.
- **Kajaanin asema, Intercity 2007**: laiturilla ajojohtopylväät (rata sähköistettiin 2006), A-sektorikyltit ja
  2000-luvun valaisimet. Pelin 90-luvun laituri ilman ajojohtoja on oikein.
- **Tsasouna (Pyhän Lasarus Muromilaisen)**: hirsinen tsasouna sipulikupolein mäntykankaalla. Paikka ei selviä
  (ei kuvausta), joten ei toimenpiteitä.
- St1-huoltoasema (2010), taksiasema ja grilli (2014: K-Citymarket taustalla) ja laituri Pyörteen tilalla: eivät
  maamerkkejä ja ovat 2010-luvun asussa.
- Historialliset kuvat (Cajanaborg 1729, Kajana, Kajana illustrata, Thesleff, Fieandt-piirros, Forstén): linna
  ehjänä tai 1800-luvun raunioina. Ne ovat hyödyllisiä vain pohjan ja tornien sijainnin tarkistukseen (tornit pitkän
  akselin päissä, kuten pelissä).

## Puuttuu pelistä
1. **Linnan raunioiden sisärakenne**: poikkimuurit kellarihuoneineen, holvikaaret, mukulakivipiha sillan alla ja
   saaren ympäri kiertävä matala graniittinen laiturimuuri (0,8 m).
2. **Koivukosken pato** luukkukoppeineen (valkoiset tasakattoiset kopit, musta kaide, betoninen patoseinä) ja
   voimalaitoksen ulkoasu. Nyt vedenpinta laskee vinona rinteenä vaahtolaikkuineen. Samoin Ämmäkosken pato tai
   voimala (kuvia ei tässä joukossa).
3. **Ortodoksisen kirkon oma malli**: tiilirumpu, punainen kupoli ja lyhty, valkoinen etukenttä mosaiikkeineen ja
   erillinen kellotorni korkeine mustine suippoineen. Nyt kirkko on tavallinen tasakattoinen talo.
4. **Louis Sparren muistokivi** (1980), Kalkkisillantie (−412, −1119).
5. **Linnansillan jalkakäytävät** sillalla (OSM-jalkakäytävät jäävät pois 90 m linnasäännön takia) ja
   graniittipilarien oikea muoto.
6. **Aseman** itäpäädyn yläkerran kulmaerkkeri, shakkiruutukoriste keskipäädyssä, valkoiset syöksytorvet ja
   laiturikello matalan siiven nurkassa.
7. **Raatihuoneen** frontoni ja lunette-ikkuna, räystäsfriisin pystykonsolit, ikkunoiden otsalistat, pieni
   julkisivukello ja tornin avoin lyhty.
8. **Teatteritalon** puupitsi-ilme (koristepäädyt, kulmatorni, kattolyhdyt) tunnistuksen tarkistamisen jälkeen.
9. Linnansaaren iso hopeapaju (ikä epävarma) ja joen tumma humusvärinen vesi.
10. Paltaniemen kuvakirkon obeliskit, kaari-ikkunat, keltaokravyö ja maalattu holvikatto (retki).

## Ristiriidat
1. **Linnansillan kaide**: pelissä "umpinainen vaaleanharmaa betonikaide (1991 kuva)". Kuvissa 2004 ja 2010 on
   betoninen reunapalkki, betonipylväät noin 3,5 m välein ja niiden välissä siniset teräspinnakaiteet (2021 harmaa
   teräskaide). Jos 1991 kuva on kaukaa otettu, kaide voi näyttää umpinaiselta, joten 1991 kuva kannattaa katsoa
   uudelleen. Muuten 2004 asu on lähin 90-lukua.
2. **Kajaanin kirkon värit**: peli on 2010–2020-lukujen asussa (valkoinen ja lohenpunertavat listat). Heinäkuun
   1998 kuvassa seinät ovat vaalean kermankeltaiset ja listat ruskeat.
3. **Aseman erkkeri**: pelissä pyöreä lieriö ja korkea kartiokatto, kuvissa 2006–2023 monikulmainen ja matala
   monitahoinen katto. Matalia siipiä on vain yksi (länsipää, kadulta katsoen oikealla), ja itäpää on
   kaksikerroksinen. Väritys 2006 jo kerma ja harmaansininen (90-luvun väri edelleen auki).
4. **Raatihuoneen torni**: pelissä neliö, valkoinen kellotaulu ja musta pallokupoli, kuvissa kahdeksankulmio,
   numerot suoraan keltaisella laudalla, tumman harmaa kahdeksantahkoinen ogee-kupoli ja valkoinen avoin lyhty.
   Torin puoleisessa julkisivussa ei ovea, vaan viisi ikkunaa. Pelin katto on noin 2 m liian korkea (nousu 6 m, kuvan
   ja laserin mukaan noin 4 m).
5. **Linnan pyöreät tornit**: pelissä halkaisija 7,6 m ja korkeus 3,3 m maasta, kuvissa noin 10–11 m ja 6–7 m. Myös
   muurit ovat pelissä matalia (1,2–3,6 m), kuvissa 3–5 m.
6. **Talo 571430612 (Pohjolankatu 13)**: peli tekee siitä tasakattoisen ja antaa kyltin KAJAANIN KAUPUNGINTALO.
   Teatterin POI on sen sisällä, ja Commonsin "Kajaanin kaupunginteatteri 2019" -kuvissa teatteritalo on jyrkkäkattoinen
   koristeellinen puutalo kulmatorneineen. Tarkistettava, mikä talo on mikä.
7. **Koivukosken voimala**: laser `gable`, mutta kahden kuvan (2014, 2016) kaikilla näkyvillä sivuilla on suora
   tasakaton räystäsreuna.
8. **Ortodoksinen kirkko**: laser `flat` (keskiarvo 9,4 m), kuvissa kupoli, lyhty ja korkea kellotornin suippo.
9. **Brahen kukkapenkit**: pelissä kaksi sivupenkkiä, kuvassa yksi pitkä penkki jalustan edessä (kuvan vuosi
   epäselvä). Jalusta pelissä 1,9 m ja hahmo 1,95 m, kuvassa hahmo on noin 1,5 kertaa jalustan korkuinen.
10. **Puunkaatoon**: peli olettaa 2000-luvun teokseksi. Teos on Cedercreutzin (k. 1949) ja seisoo vanhan
    puutavarayhtiön talon edessä, joten pystytysvuosi on tarkistettava.
