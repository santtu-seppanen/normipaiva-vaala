# Havainnot: HISTORIA-kuvaryhmä (Commons, Kajaani ennen ~1995)

Kuvat: `commons_kajaani/img/` (lista `lista_historia.txt`, 89 kuvaa). Suurin osa on 1890–1960-lukujen kuvia joesta,
uitosta, paperitehtaasta ja puutalokaduista, joita ei ollut enää 90-luvulla; ne on ohitettu. Kohteet kirjataan tähän
sitä mukaa kuin ne valmistuvat. Sääntö (koordinaattorin muutos): kun kuva näyttää selvästi kerrosluvun tai kattomuodon
ja kuvaa 90-luvun tilaa, ne kirjataan (kuva voittaa laserin). Värit mitattu PIL:llä (mediaani valoisasta, neutraalista
seinäkohdasta); 1989-kuvat ovat värinegatiivivedoksia, joissa on lämmin/punertava sävy, joten mittaukset on mainittu
"raakana" ja ehdotus on korjattu hieman neutraalimmaksi.

### Kauppakatu 26: Suutari-talo on väärässä talossa; OSM-talo on STS-pankin valkoinen nauhaikkunatalo (37901712 + uusi purettu talo)
- Kuvat: Suutari_Kajaani_1989.jpg, Wuoren_kirjakauppa_Kajaani_1989.jpg (1989, aurinkoinen kevätpäivä, haalistunut
  värinegatiivivedos); vertailuna Kajaanin WMS:n ilmakuvat 1987 ja 2001 ("Ilmakuva 1987", "Ilmakuva 2001 keskusta") ja
  MML:n laser 2011, 2016 ja 2020 (Q5223C3).
- Havainto: Kauppakadun järjestys 1989 (kaakosta luoteeseen): TEXMAN-tiilitalo – Wuoren kirjakauppa (talonumero "24"
  kulmassa) – kapea kerma rappauspätkä, jossa kyltti PEKKA PIETARIN TORI ja vihreä Millatuulia-markiisi – keltainen
  2-kerroksinen (VAPO, MATTO PEKKA, KIOSKI·GRILLI, SUUTARI) – **heti kiinni** valkoinen 4-kerroksinen talo
  vaakasuorin sinilasisin nauhaikkunoin, ylimmässä kerroksessa sisäänvedetyt parvekkeet, katutasossa punainen
  INSTRUMENTARIUM (+ silmälasilogo) ja katolla telineessä valkoinen kuutiokyltti, jossa punainen STS-logo (Wuoren
  kuvan oikea yläkulma). Laser 2011, 2016 ja 2020 antaa saman kuvan: Wuoren luoteispään ja 37901712:n välissä on
  14 m aukko (piha-ajo, ei taloa), ja 37901712:n Kauppakadun siipi on yhtenäisesti 13 m korkea (4 krs) – siis sama
  valkoinen nauhaikkunatalo kuin 1989 kuvassa (myös 2014 kuvassa kauppakatu_kirkkokatu_2014 näkyy taustalla valkoinen
  nauhaikkunatalo). 2001 ilmakuvassa aukon kohdalla on jo pysäköintipiha. Keltainen 2-kerroksinen talo seisoi siis
  nykyisen aukon kohdalla ja purettiin 1989–2001; pelissä sen kyltit ja keltainen väri ovat nyt STS-talon
  (37901712) päällä, jonka laser tekee 9,3 m tasakattoiseksi (koko U-pohjan mediaani).
- Ehdotus:
  1. 37901712 = STS:n talo: `{"col": Color(0.95, 0.95, 0.9), "kind": PLASTER, "levels": 4, "flat": true, "shop": true,
     "awn": -1}` (valkoinen, mitattu varjottomasta päätyseinästä Wuoren kuvassa 0.96, 0.95, 0.90). Ikkunat
     nauhoina, lasi sinertävä (mitattu 0.63, 0.65, 0.68). Kyltit: `{"text": "INSTRUMENTARIUM", "bg": Color(0.95,
     0.95, 0.93), "fg": Color(0.8, 0.12, 0.12), "katu": "Kauppakatu", "y": 3.4, "koko": 0.45, "font": 90}` ja
     katolle valkoinen kuutio (n. 1,6 m) teräsjaloilla, punainen STS-logo (ks. 90-luvulla). Laserin 9,3 m on U-pohjan
     mediaani; Kauppakadun siipi on 13 m (2011–2020), joten kerrosluku 4 kuvan mukaan.
  2. Uusi purettu talo (esim. id -26, "Kauppakatu 26, purettu 1989–2001") aukkoon Wuoren (233176822, kulma
     (-361,-653)) ja 37901712:n kaakkoispäädyn (-371,-667)/(-382,-657) väliin, syvyys arviolta 12 m: 2 kerrosta,
     tasakatto matalalla otsalla, räystäs n. 7,5 m (kuva: 2 krs + otsa; vrt. Wuoren 8,2 m osuus laserissa),
     `{"col": Color(0.84, 0.74, 0.54), "kind": PLASTER, "levels": 2, "flat": true, "shop": true, "awn": 1,
     "awn_y": 2.85}` (raaka mittaus 0.70, 0.63, 0.50 varjon reunalla; valkotasapainolla vaaleampi hiekankeltainen),
     ruskeat ikkunanpuitteet. Siirrä nykyiset 37901712:n SUUTARI-, SUUTARI-ESKO-, KIOSKI·GRILLI- ja MATTO-PEKKA-kyltit
     tähän taloon ja lisää VAPO-pystykyltti (`"style": "pysty"`, valkoinen, vihreä teksti "VAPO" + "KAJAANIN
     TOIMISTO") ylempään kerrokseen talon kaakkoispäähän. Kaakkoispäähän kapea kerma osuus (Color(0.9, 0.86, 0.78)),
     jossa kyltti `{"text": "PEKKA PIETARIN TORI", "bg": Color(0.95, 0.95, 0.93), "fg": Color(0.08, 0.08, 0.1)}`
     ja vihreä markiisi (AWNINGS 2) tekstillä "Millatuulia".
  3. Leivonnassa (kuten -7 ja -30) aukon nykyinen tyhjä piha jää talon alle; pikkurakennus 1426091753 aukon
     suulla on todennäköisesti myöhempi (muuntamo/katos), tarkista ja pudota, jos osuu taloon.
- 90-luvulla: keltainen talo epävarma (purkuvuosi 1990–2001 ei selvinnyt; 1989 se oli käytössä, 2001 poissa), STS-talo
  kyllä (sama runko 2011–2020). STS-kyltti vain 90-luvun alussa: STS-Pankki liitettiin KOP:hen 1990-luvun alussa,
  joten 1993 jälkeen katolla olisi ollut toinen pankki tai ei mitään (suosittelen: kuutioteline ilman logoa tai jätä
  pois). Instrumentarium-optiikka kyllä (ketju toimi koko 90-luvun).
- Varmuus: keski (järjestys ja talotyypit korkea; purkuvuosi ja pihan tarkka syvyys matala)

### TEXMAN-talo, Kauppakadun ja Koivukoskenkadun kulma (osa 233176822 "Kauppakatu 24")
- Kuvat: Wuoren_kirjakauppa_Kajaani_1989.jpg (vasen reuna), Hotelli_Valjus_Kajaani_1989.jpg (oikea reuna,
  Koivukoskenkadun toisella puolella), ilmakuva 2001, laser 2011–2020.
- Havainto: Wuoren kaakkoispuolella kiinni ruskea-beige tiilitalo (mitattu varjossa 0.35, 0.27, 0.19), ikkunat
  pystyrivissä, sininen pystykyltti TEXMAN (valkoinen teksti) ja punaiset isot kirjaimet "...KA" (alku rajautuu)
  katutason yllä; katutasossa sinivalkoraitaiset markiisit. Valjuksen kuvassa sama kulmatalo: oranssi tiilikatteinen
  aumakatto, iso kirjainkyltti "A..." ylhäällä. 2001 ilmakuvassa kulmassa punaruskea aumakatto; laserissa kulman
  12 m osuus on 11 m (muu Wuori 7–9 m). Pelissä koko 233176822 on Wuoren valkoista klinkkeriä ja tasakattoa.
- Ehdotus: erota polygonista 233176822 kulman noin 12 m leveä osa (Kauppakadun puolella s = 0–16 m kulmasta
  (-323,-616) luoteeseen) omaksi taloksi: `{"col": Color(0.62, 0.5, 0.38), "kind": BRICK, "levels": 3,
  "flat": false, "hip": true, "shop": true, "awn": 3, "awn_y": 2.85}` (tiilen sävy varjosta valkotasapainotettuna;
  katto punatiili). Kyltti: `{"text": "TEXMAN", "bg": Color(0.15, 0.3, 0.65), "fg": Color(0.97, 0.97, 0.97),
  "style": "pysty", "katu": "Kauppakatu"}`. Wuoren BUILDING_LOOKS jää muulle osalle.
- 90-luvulla: kyllä (talo ja katto näkyvät 2001 ilmakuvassa ja 2011 laserissa); Texman-liike 1989, 90-luvun loppu
  epävarma.
- Varmuus: keski

### Suomen Yhdyspankki (SYP) ja City Bingo, Kauppakatu Valjuksen kaakkoispuolella (osa 706391238 "Kauppakatu 20")
- Kuvat: Yhdyspankki_Kajaani_1989.jpg (1989, aurinkoinen, kuvaaja kadun puolella kaakossa katsoen luoteeseen);
  Commonsin kuvaus: "Viereisessä talossa Bingohalli". Laser 2011 ja 2020, ilmakuva 2001.
- Havainto: Kolme taloa rivissä: lähinnä 2-kerroksinen City Bingo (yläkerrassa koko seinän korkuiset ikkunat
  ruskeine verhoineen, harmaat alumiinipuitteet; katutasossa keltasinikehyksinen BINGO-ovi ja sininen pystykyltti
  CITY BINGO, parturin puna-valko-siniset parturitolpat oven molemmin puolin), sitten SYP: 5-kerroksinen (katutaso +
  4 lasikerrosta) lasiseinätalo, tummat sinivihreät rintamapellit (0.23, 0.22, 0.21) ja vaaleat ikkunat
  alumiinirangoissa, valkoinen umpinainen päätyseinä (0.93, 0.93, 0.89), jossa kullanväriset kirjaimet SYP ja
  maapallo-ankkurilogo; vihreä-valkoinen pystykyltti YHDYSPANKKI päätyseinän kulmassa ja katutason otsassa tummat
  kirjaimet YHDYSPANKKI. Kauimpana Valjus (profiilipelti, ikkunanauha ja musta markiisi näkyvät). Laser 2011:
  Valjus-polygonin Kauppakadun sivu (109 m, Koivukoskenkadun kulmasta (-315,-605) Lönnrotinkadun kulmaan (-241,-525))
  on s = 0–70 m 14,5 m, s = 72–96 m 14,3–15,7 m (SYP) ja s = 98–109 m 8 m (City Bingo, Lönnrotinkadun kulma). Pelissä
  koko polygoni on Valjuksen profiilipeltiä.
- Ehdotus: jaa 706391238 kolmeen (tai lisää kaksi negatiivista osaa): (a) Valjus s = 0–70 (nykyiset kyltit
  sopivat, ne ovat 1. seinän (-315,-605)→(-281,-569) keskellä); (b) SYP pisteiden (-267,-553) ja (-249,-534) välissä:
  `{"col": Color(0.93, 0.93, 0.89), "kind": CONCRETE, "levels": 5, "flat": true, "shop": true, "awn": -1}` ja
  Kauppakadun puolelle lasiseinä (tumma rintamapelti + vaalea ikkuna joka kerroksessa, ei erillisiä ikkunoita),
  valkoinen päätyseinä Lönnrotinkadun puolelle näkyvissä City Bingon yläpuolella. Kyltit: `{"text": "SYP",
  "bg": Color(0.93, 0.93, 0.89), "fg": Color(0.72, 0.58, 0.25), "style": "katto"}` (tai kirjaimet päätyseinään),
  `{"text": "YHDYSPANKKI", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.1, 0.5, 0.25), "style": "pysty",
  "katu": "Kauppakatu"}` ja otsaan `{"text": "YHDYSPANKKI", "bg": Color(0.75, 0.75, 0.73), "fg": Color(0.15, 0.15,
  0.15), "y": 3.3, "koko": 0.45}`; (c) City Bingo (-249,-534)→(-241,-525) kulmassa: `{"col": Color(0.72, 0.7, 0.66),
  "kind": CONCRETE, "levels": 2, "flat": true, "shop": true, "awn": -1}`, yläkerran ikkunat ruskein verhoin,
  pystykyltti `{"text": "CITY BINGO", "bg": Color(0.2, 0.3, 0.7), "fg": Color(0.97, 0.97, 0.97), "style": "pysty"}`
  ja ovenpieleen keltainen BINGO; parturitolpat (puna-valko-sininen kierreraita, lieriö 1,8 m) oven molemmin puolin.
  Huom. `_facade_sign` hakee pisimmän Kauppakadun puoleisen seinän (1. seinä), joten (b) ja (c) tarvitsevat oman
  polygonin tai uuden seinävalinnan; pelkkä x-siirto (n. -60 m) jäisi noin metrin irti seinästä.
- 90-luvulla: SYP kyllä 1990–1995 (SYP ja KOP yhdistyivät Meritaksi 1995, sen jälkeen MERITA); talo kyllä (laser
  2011 sama korkeus); City Bingo epävarma 90-luvun lopulla.
- Varmuus: keski (talojen järjestys korkea; jakopisteet laserin mukaan ±3 m)

### Kainuun Sanomien talo, Kauppakatu 34 Raatihuoneentorin laidalla (230941731)
- Kuvat: Kainuun_Sanomat_20090116.JPG (2009, pilvinen talvipäivä, lumi; Commons: "Kainuun Sanomien pääkonttori").
- Havainto: 4-kerroksinen vaalean hiekankeltainen rappaustalo (1930-luku) torin kulmassa, oikealla kaksi kerroksen
  korkuista kolmitahkoista erkkeriä päällekkäin, matala aumakatto (tummanruskea, pienet kattoikkunat), katolla
  teräsrungossa valkoiset/hopeiset irtokirjaimet KAINUUN SANOMAT (n. 1 m korkeat) koko torin puoleisen julkisivun
  levyisenä; katutasossa näyteikkunat ja puna-valkoraitaiset markiisit (myös kupera kaarimarkiisi oven päällä),
  punaiset kirjaimet "...RI JA LELU" (paperi- ja lelukauppa), seinään kiinnitetty pieni KAINUUN SANOMAT -kyltti ja
  digitaalinen lämpömittari. Talon oikealla puolella jatkuu matalampi keltainen 3-kerroksinen talo (580159370?).
  Tunnistus: kuvan lyhdyt ja kivikuutiot ovat samat kuin Raatihuoneentorin 2014 kuvassa, ja Raatihuoneentorin
  laidalla ainoa 4-kerroksinen (laser 15,9 m) talo on Kauppakatu 34. Pelissä talolla ei ole ulkoasua eikä kylttiä.
- Ehdotus: `230941731: {"col": Color(0.88, 0.78, 0.58), "kind": PLASTER, "levels": 4, "flat": false, "hip": true,
  "shop": true, "awn": 1, "awn_y": 2.85}` (mitattu pilvisessä valossa 0.80, 0.69, 0.55 kvartiiliväli ±0.02;
  lumen sinertävä valo korjattu lämpimämmäksi). Kattokirjaimet: `{"text": "KAINUUN SANOMAT", "bg": Color(0.88, 0.78,
  0.58), "fg": Color(0.92, 0.92, 0.9), "style": "katto", "katu": "<torin puoli>"}` – mieluiten ilman taustalevyä
  (irtokirjaimet teräsristikolla), jos sign_plate sallii läpinäkyvän taustan; muuten kapea harmaa ristikkolevy.
  Erkkerit: kaksi kolmitahkoista erkkeriä 2.–3. kerroksessa torin puoleisen julkisivun oikeassa päässä.
- 90-luvulla: kyllä (lehti toimi talossa 1930-luvulta ainakin vuoteen 2009; kattokirjaimet ovat vanhaa mallia).
  Torin lyhdyt ja kivikuutiot ovat 1998–2000 kunnostuksesta, ei 90-luvun alun asua. Lelukaupan nimi ei selvinnyt
  kokonaan, jätä pois.
- Varmuus: keski (talon tunnistus päättelyä: kuvan toriympäristö + laser; julkisivu korkea)

### Kauppakatu 9, 1950-luvun liike- ja toimistotalo Koivukoskenkadun kulmassa (230997611; osoite OSM:ssä pikkutalolla 233179195)
- Kuvat: Kauppakatu_9_Kajaani_20210421_01.jpg ja _02.jpg (2021, aurinkoinen kevät).
- Havainto: 5 kerrosta (katutaso + 4), Kauppakadun julkisivussa tiheä pystypilasterijako (pilasterit kerman
  valkoiset 0.95, 0.93, 0.88), ikkunoiden välissä okranbeiget rintapaneelit (0.87, 0.80, 0.65), pronssinruskeat
  ikkunanpuitteet, leveä ulkoneva tasakaton räystäslippa; päätyseinä Koivukoskenkadulle sileä kerma (varjossa 0.69,
  0.66, 0.61) neljällä ikkunapystyrivillä; katutaso punaruskeaa graniittilaattaa (varjossa 0.37, 0.31, 0.29) ja sen
  yllä tummanvihreä otsanauha (0.17, 0.18, 0.17) koko julkisivun mitalta. Pelissä talolla ei ole ulkoasua.
- Ehdotus: `230997611: {"col": Color(0.93, 0.89, 0.8), "kind": PLASTER, "levels": 5, "flat": true, "shop": true,
  "awn": -1}` (kuva: 5 kerrosta; laser 15,9 m sopii); jos julkisivuvarjostin sallii, pystypilasterit 1,6 m välein
  ja okrapaneelit (Color(0.87, 0.8, 0.65)) ikkunoiden väliin, katutasoon graniitti Color(0.5, 0.38, 0.34). Ei
  kylttiä (90-luvun pankkia ei tiedetä; Danske Bank on 2000-lukua).
- 90-luvulla: kyllä (1950-luvun talo, julkisivu alkuperäinen).
- Varmuus: korkea (talo ja julkisivu), kyltti ei

### Kauppakadun ja Kirkkokadun koillinen kulmatalo ("Kauppakatu 15", OSM 233174789 Kirkkokatu 23)
- Kuvat: Kauppakatu_15_Kajaani_20210421.jpg (2021, aurinkoinen).
- Havainto: valkoinen rappaustalo, 5 kerrosta (katutaso + 4), loiva aumakatto leveine räystäineen ja näkyvine
  ruskeine puuparruineen (räystäskannakkeet tiheässä rivissä), katutasossa punaruskeat tiilipilarit
  näyteikkunoiden välissä ja yhtenäinen otsa; talon jatkona Kauppakadulla matalampi valkoinen 4-kerroksinen
  (Seurahuone, 37901713) porrastorneineen. Seinä auringossa 0.90, 0.90, 0.89; räystäsparrut 0.36, 0.29, 0.26.
- Ehdotus: `233174789: {"col": Color(0.92, 0.92, 0.9), "kind": PLASTER, "levels": 5, "flat": false, "hip": true,
  "shop": true, "awn": -1}`; räystääseen 0,8 m ylitys ja ruskeat parrunpäät (Color(0.45, 0.33, 0.25)) 0,6 m välein,
  jos räystäsmalli sen sallii. Ei kylttiä (Silmäasema on nykyinen).
- 90-luvulla: kyllä (1950-luvun talo).
- Varmuus: korkea

### Seurahuone, Kauppakatu 11 (37901713): lisäyksiä nykyiseen
- Kuvat: Kauppakatu_11_Kajaani_20210421.jpg (2021, aurinkoinen).
- Havainto: pelin ulkoasu (valkoinen 4-kerroksinen funkis, tasakatto) on oikein. Lisättävää: Kauppakadun luoteispäässä
  5-kerroksinen porrastorni pyöristetyin kulmin ja vaakanauhoin; 2. kerroksessa luoteispäässä yhtenäinen
  lasinauha (koko kerroksen korkuiset ikkunat); katutason pilarit ja sokkeli tummaa punaruskeaa klinkkeriä (0.37, 0.29,
  0.27); Koivukoskenkadun puolella porraskäytävän korkea lasitiili-ikkuna. Vihreät markiisit, vihreä pystykyltti
  KAINUUN SANOMAT ja Koti-Kajaani ovat 2010-lukua (lehti muutti taloon Kauppakatu 34:stä myöhemmin) – ei peliin.
- Ehdotus: lisää porrastorni (n. 6 × 6 m, laserin räystäs + 3 m) Kauppakadun luoteispäähän ja klinkkerisokkeli
  (Color(0.4, 0.27, 0.24)) katutasoon. Markiisit: pelissä nyt `id % 4` = 1 (punavalkoinen raita); kuvan vihreät
  ovat nykyisiä eikä 90-luvun markiiseista ole kuvaa, joten jätä ennalleen tai `"awn": -1`.
- 90-luvulla: kyllä (talo 1945).
- Varmuus: keski (porrastornin tarkka paikka pohjalla arvio)

### Säästömarket 1989 (sijainti tuntematon; ei pelissä)
- Kuvat: Säästömarket_Kajaani_1989.jpg (1989, talvi, pilvinen; Commons: "Tarkempi sijainti puuttuu").
- Havainto: pitkä 2-kerroksinen harjakattoinen entinen teollisuus- tai varastorakennus (päädyssä ullakon kaksi
  ikkunaa), julkisivu kermanvalkoisia saumattuja levyjä (0.84–0.87, 0.83, 0.74–0.79), ikkunoiden välissä tummanruskeat
  paneelit (0.23, 0.13, 0.11) nauhamaisesti, musta-ruskea sokkeli (0.15, 0.07, 0.05), punaruskea ulko-ovi, päädyssä
  tummat irtokirjaimet SÄÄSTÖ(market), katolla neljä pellitettyä hormia ja talon takana korkea punatiilipiippu (0.55,
  0.29, 0.16). Taloa ei löytynyt kartta-alueelta (pohja n. 50 × 13 m + piippu): todennäköisesti purettu tai keskustan
  ulkopuolella.
- Ehdotus: ei talomuutosta. Jos 90-luvun Säästömarketin paikka löytyy (esim. Kainuun Sanomien vanhat ilmoitukset),
  talo voidaan palauttaa näillä tiedoilla: `{"col": Color(0.88, 0.86, 0.8), "kind": BOARD, "levels": 2, "flat":
  false, "shop": false}` + tummat ikkunavälipaneelit ja punatiilipiippu.
- 90-luvulla: epävarma (ketju Säästömarket toimi 90-luvun alkuun).
- Varmuus: matala (paikka)

### Matkustajakoti (Nevalainen?) 1989 (sijainti tuntematon; ei pelissä)
- Kuvat: Kajaani_matkustajakoti_1989.jpg (1989, talvi, pilvinen; Commons: "Onko tämä nimeltään Matkustajakoti
  Nevalainen?").
- Havainto: yksikerroksinen pitkä hirsi/puutalo kadun varressa (vasemmassa päädyssä korkeampi 2-kerroksinen osa),
  harmaanvioletti/sinertävän ruskea vaakavuoraus (0.40, 0.33, 0.29), valkoiset nurkka- ja vuorilaudat ja
  ikkunanpuitteet (6-ruutuiset), harjakatto, kolme punatiilipiippua; räystäslaudan alla valkoiset irtokirjaimet
  MATKUSTAJAKOTI, sinisellä neliökyltillä matkailun palvelumerkki (sängyn/majoituksen symboli) kahdessa kohdassa, valkoinen
  pystykyltti MATKUSTAJAKOTI ovien vieressä; ulko-ovi suoraan jalkakäytävältä. Naapurina 2-kerroksinen okranruskea
  puutalo. Taloa ei voi tunnistaa kartalta (keskustan vanhat puutalot on suurelta osin purettu).
- Ehdotus: ei talomuutosta. Tyyppinä hyvä malli aseman seudun 1-kerroksiselle puutalolle, jos peliin halutaan
  matkustajakoti: `{"col": Color(0.42, 0.37, 0.4), "kind": WOOD, "levels": 1, "flat": false}` + valkoiset listat,
  kyltti `{"text": "MATKUSTAJAKOTI", "bg": Color(0.42, 0.37, 0.4), "fg": Color(0.97, 0.97, 0.95)}` ja sininen
  palvelumerkkikyltti (Color(0.1, 0.25, 0.6)).
- 90-luvulla: epävarma (talon purkuvuosi ja paikka tuntematon).
- Varmuus: matala (paikka)

### Kainuun Kansanpirtti (työväentalo), Linnankatu 2 (670307938): lisäyksiä
- Kuvat: KajaaniWorkersHall.jpg (2011, kesä; julkisivu kuvassa vastavalossa/varjossa, joten värimittaus ei kelpaa:
  seinä raakana 0.42, 0.38, 0.31 – nykyinen Color(0.86, 0.76, 0.52) on uskottava).
- Havainto: rinnetalo: kadun puolella 2 kerrosta + rinteen alapäässä näkyvä kellarikerros, jonka seinä on
  oranssinruskeaa pystypaneelia (sokkelinauha koko pitkän sivun mitalta, nousee rinteen mukana); harjakatto
  (päädyssä selvä päätykolmio) punaruskeaa konesaumattua peltiä, toisessa päässä matalampi aumakattoinen siipi;
  valkoiset 2-ruutuiset ikkunat; päätyseinässä valkoinen levy, jossa mustalla vuokralaiset: KAINUUN KANSANPIRTTI /
  KAINUUN VASEMMISTO / SDP:N KAINUUN PIIRI / ... / KANSAN TAHTO; sisäänkäynti katoksineen ja kaiteineen rinteen
  alapäässä.
- Ehdotus: säilytä BUILDING_LOOKS; lisää kellarikerroksen paneelinauha (Color(0.72, 0.45, 0.22), korkeus
  maanpinnasta n. 1,2–2,5 m rinteen mukaan) ja punaruskea katto (Color(0.45, 0.2, 0.16)), jos kattoväriä voi
  ohittaa. Päätyyn pieni kyltti `{"text": "KAINUUN KANSANPIRTTI", "bg": Color(0.95, 0.95, 0.93), "fg": Color(0.1,
  0.1, 0.12), "koko": 0.35, "font": 60}` päätyseinän yläosaan (talon nimi oli sama 90-luvulla).
- 90-luvulla: kyllä (1950-luvun talo; Kino Sisu toimi siinä 1981–2003).
- Varmuus: keski

### Wanha Kerho, Kauppakatu 40 (643078092)
- Kuvat: Wanha_Kerho_Kauppakatu_40_Kajaani_20210421_01.jpg ja _02.jpg (2021, aurinkoinen kevät).
- Havainto: 2-kerroksinen 1910-luvun kivitalo kadunkulmassa: lohenpunertava/persikka rappaus (aurinkoinen seinä
  0.84–0.88, 0.67–0.73, 0.55–0.60; varjossa 0.36, 0.27, 0.23), korkea karkeaksi hakattu harmaa graniittisokkeli
  (0.76, 0.73, 0.69) kulmaosassa ikkunoiden alareunaan asti, kulmaosan 1. kerroksessa kaksi isoa kaari-ikkunaa okran-
  ruskein kaarikehyksin (0.74, 0.61, 0.42), kerrosten välissä okra vyölista; katto jyrkkä mansardimainen ruskea
  konesaumattu pelti (kuvassa n. 2,5 m korkea jyrkkä lape ja loiva yläosa). Sivusiivessä tiheä ikkunarivi ja
  sisäänkäynnin pieni harjakattoinen lippa. Nykyinen "Ravintola Wanha Kerho" -kyltti on soikea musta kilpi.
- Ehdotus: `643078092: {"col": Color(0.86, 0.7, 0.57), "kind": PLASTER, "levels": 2, "flat": false, "hip": true,
  "shop": false}` (kuva: jyrkkä taitekatto, ei tasakatto; laser 10,9 m tasakatto, koska lape on jyrkkä ja yläosa
  tasainen), sokkeli graniittia (Color(0.72, 0.7, 0.66)) ja kulmaosan kaari-ikkunat, jos ikkunamalli sallii. Ei
  kylttiä (ravintolan 90-luvun nimeä ei tiedetä).
- 90-luvulla: kyllä (1910-luvun talo, julkisivu alkuperäinen).
- Varmuus: korkea (ulkoasu), keski (katon tarkka muoto)

### Satamakatu 2 ja 2 C, sairaala-alueen 1910-luvun talot (643051581 ja 643051579)
- Kuvat: Satamakatu_2_Kajaani_20210421.jpg, Satamakatu_2_C_Kajaani_20210421.jpg (2021, aurinkoinen kevät, lumi).
- Havainto: Satamakatu 2: pitkä 3-kerroksinen lohenpunainen rappaustalo (aurinko 0.90, 0.65, 0.58), harmaa
  rustikoitu graniittisokkeli, valkoiset ikkunanpuitteet, harmaa konesaumattu aumakatto (0.53, 0.54, 0.55)
  monine piippuineen ja kattoikkunoineen, toisessa päässä jyrkkä kansallisromanttinen pääty. Satamakatu 2 C:
  valkoinen (0.94, 0.93, 0.89) 2-kerroksinen + ullakko, harmaa aumakatto (0.66, 0.67, 0.66), keskellä jyrkkä pääty
  aurinko-/viuhkareliefein, korkea punatiilipiippu, pienet harjakattoiset lipat ovien yllä. Pelissä molemmat ovat
  laserin mukaan tasakattoisia eikä niillä ole ulkoasua.
- Ehdotus: `643051581: {"col": Color(0.88, 0.62, 0.55), "kind": PLASTER, "levels": 3, "flat": false, "hip": true}`,
  `643051579: {"col": Color(0.94, 0.93, 0.89), "kind": PLASTER, "levels": 2, "flat": false, "hip": true}`. Huom.
  OSM-pohja 643051581 (24 × 33 m) on lyhyempi kuin kuvan talo; tarkista, kuuluuko loppuosa naapuripolygoniin
  (712227305 "Satamakatu 2a", sairaala) ja käytä samaa väriä sille osalle.
- 90-luvulla: kyllä (1910-luvun talot).
- Varmuus: keski (talot varmat, polygonien rajat epävarmat)

### Kajaanin linnan rauniot (711601524) ja Linnansilta: mittasuhteet 1966, 1985 ja 1990-luvun kuvista
- Kuvat: Kajaanin_linna_kaupunkimaisemassa_1966 (HK19950323-4746), Kajaanin_linna_1985 (-4744),
  Kajaanin_linna,_etualalla_tervavene_laiturissa_1985 (-4748), Kajaanin_linna_talvisessa_kaupunkimaisemassa_1985
  (-4743), Kajaani_castle_ruins.JPG ja Ruins_of_Kajaani_castle.JPG (1990-luku, värikuvat); laser 2020 (Q5223C3).
- Havainto: muurit ovat massiivisia, epäsäännöllisiä luonnonkivimuureja, joiden yläreuna on 4–6 m saaren
  nurmitason yläpuolella (laser 2020: polygonin mediaani 4,5 m maasta, 90 % alle 5,8 m, huiput 6,6 m). Saaren reunassa
  vedenrajassa matala (n. 0,6 m) lohkokivinen tukimuuri, jonka päällä tasainen nurmi; pyöreä tykkitorni on leveä
  (halkaisija noin 12 m) ja matala (n. 5 m), umpinainen; muureissa pieniä suorakaiteisia ampuma-aukkoja ja
  syvennyksiä, sisäpihalla puupenkki. 1990-luvun värikuvissa kivet ovat harmaita ja punaruskeita (graniitti, osin
  ruosteen- ja jäkälänsävyisiä), muurien päällä tallattu hiekkapolku nurmireunoin, sisäpiha vaaleaa soraa ja
  holvattu kaariaukko (portti) sisämuurin läpi; Linnansillan kävelytie mustine pystypinnakaiteineen kulkee aivan
  muurien yli. Pelissä muurit ovat 1,2–3,6 m korkeita yksivärisiä harmaita laatikoita (Color(0.5, 0.49, 0.46)) ja
  tornit säde 3,4–3,8 m, korkeus 3,6 m.
- Ehdotus: `_build_ruins`: muurin korkeus laserista (paikallinen nDSM, tai vähintään 3,5–6,0 m vaihtelu), tornien
  säde ~5,5–6 m ja korkeus ~5 m; kiville kaksi sävyä vuorotellen (Color(0.55, 0.54, 0.5) ja Color(0.5, 0.4, 0.34));
  saaren reunaan matala tukimuuri (0,6 m, Color(0.6, 0.58, 0.54)) ja sisäpihalle vaalea sorapinta (Color(0.78, 0.76,
  0.7)); yksi holvattu kaariaukko sisämuuriin ja muutama tumma 0,5 × 0,4 m ampuma-aukko muurin ulkosivulle.
- 90-luvulla: kyllä (rauniot ja silta samat; kävelysilta 2000-luvulta puuttuu pelistä oikein).
- Varmuus: korkea (korkeus laserista ja kuvista), keski (tornin mitat kuvasta arvioituna)

### Linnansilta ja voimalinjan ristikkomasto (Ämmäkoski, linnan pohjoisranta)
- Kuvat: Kajaanin_linna_1966 ja Kajaanin_linna,_etualalla_tervavene_laiturissa_1985.
- Havainto: Linnansilta on matala betonipalkkisilta ohuin suorakaiteisin betonipilarein, kaiteet valkoiset/
  vaaleat pystypinnakaiteet betonipäätytolpin (1966 ja 1985), sillalla hoikat suorat valomastot ja kaksi lipputankoa.
  Pohjoisrannalla sillan takana korkea teräsristikkoinen voimalinjan pylväs (n. 25 m, kapeneva, ylhäällä poikkiorret) –
  näkyy sekä 1966 että 1985 kuvassa.
- Ehdotus: (1) Ristiriita: pelissä (docs: "umpinainen vaaleanharmaa betonikaide, 1991 kuva") – jos 1991 kuva on
  varma, pidä se; muuten 1985 asu: 1,1 m vaalea pystypinnakaide betonireunuksella. (2) Lisää ristikkomasto
  pohjoisrannalle sillan itäpuolelle (paikka 1985 kuvasta: sillan pohjoispään takana, n. 30–40 m rannasta;
  tarkista MML:n maastotietokannan voimalinjasta): 4 kulmatolppaa, ristikko, kaksi poikkiorttaa, harmaa
  Color(0.6, 0.62, 0.64).
- 90-luvulla: silta kyllä; masto epävarma (1985 on viimeisin kuva).
- Varmuus: keski

### Tervavene laiturissa linnan vieressä (ei pääkartalla)
- Kuvat: Kajaanin_linna,_etualalla_tervavene_laiturissa_1985.
- Havainto: linnasaaren eteläpuolella joessa matala puinen kelluva laituri (n. 2 × 15 m, harmaat lankut, muutama
  pollari) ja sen kyljessä pitkä kapea musta tervavene (n. 12 m), jossa 7–8 puista tervatynnyriä rivissä keskellä.
- Ehdotus: lisää pääkarttaan (kajaani.gd) linnan kohdalle sama tervavene ja laituri kuin `retki_kajaani.gd`:ssä
  (kesänäyttely; pelin aika on kesä), laituri linnasaaren ja Linnansillan väliin rannan puolelle.
- 90-luvulla: todennäköisesti kyllä (matkailunäyttely jo 1985; kesäisin).
- Varmuus: keski

### Ämmäkosken kanava (tervakanava, 1846) linnan vieressä (ei pelissä)
- Kuvat: Matkailijoita_Ämmäkosken_kanavalla_1976 (KK5575-12824).
- Havainto: kapea, syvä lohkokivillä vuorattu kanava (seinät suorat, siistit graniittilohkot 2–3 m), pohjalla vähän
  vettä, kanavan päässä kiviholvi/tunneli puisine sulkuportteineen tien alla, rinteellä koivikko ja polku kanavan
  vartta, ylhäällä puutalo. Pelissä kanavaa ei ole.
- Ehdotus: lisää kanava Ämmäkosken rantaan (OSM waterway=canal "Ämmäkosken kanava", jos löytyy; muuten MML:n
  maastotietokanta) kivireunaisena kaivantona (leveys n. 5 m, syvyys 2,5 m), tunnelin suulle kaari ja puiset
  sulkuportit; polku kanavan reunalle ja kyltti `ÄMMÄKOSKEN KANAVA 1846` (sign_plate, ruskea pohja).
- 90-luvulla: kyllä (historiallinen kohde, 1976 jo matkailukohde).
- Varmuus: keski (paikka tarkistettava)

### Raatihuone (643058456): väri 1960–70-luvulla harmaanvihreä
- Kuvat: Kajaanin_Raatihuoneentorilla_1955 (KK5596-4.KP.7; Finnan aikahaarukka 1955–1974, autot ja vaatteet
  1960-luvun loppua), aurinkoinen kesäpäivä, haalistunut värikuva.
- Havainto: Raatihuone oli harmaanvihreä (seinä raakana 0.56, 0.58, 0.55, tornin runko 0.49, 0.52, 0.50) valkoisin
  nurkkalaudoin, pilastereineen ja ikkunanpielin, katto vaalea saumattu pelti, kellokatto lähes musta (0.19, 0.20,
  0.25), kellotaulu valkoinen, lyhty ja tuuliviiri. Edessä nupukivikatu viuhkakuvioin ja leveä laattakivinen
  jalkakäytävä; torilla pysäköityjä autoja jo silloin.
- Ehdotus: ei muutosta ilman 80–90-luvun kuvaa (pelissä keltainen, kuten nykyään). Kirjaa tarkistettavaksi: jos 1980–90-
  luvun kuva löytyy (Finna "Kajaanin raatihuone 198*"), väri voi olla harmaanvihreä Color(0.62, 0.66, 0.6).
- 90-luvulla: epävarma
- Varmuus: matala (90-luvun väri)

### Teatteritalo (vanha kaupungintalo) – 1961 kuva
- Kuvat: Kajaani_city_hall_1961 (JOKAKAL3B-9658); vertailuna KajaaniTheatre01.jpg (2019, eri kuvaryhmä).
- Havainto: 2-kerroksinen puinen kaupungintalo korkealla harmaakivijalalla, vaalea laudoitus tummemmin listoin,
  koristeelliset ristikkopäädyt (kaksi päätyä kadulle), peltikatto kattolyhtyineen ja piippuineen, oikeassa päässä
  kulmatorni suippokattoineen. Sama talo seisoo 2019 kuvassa (vaalea harmaanbeige, oliivinvihreät listat) – julkisivu
  on siis säilynyt 90-luvun yli. Edessä hiekkapintainen aukio, penkki ja mainospylväs.
- Ehdotus: tarkista, että pelissä teatteri on oma puutalonsa (nyt POI "Kajaanin kaupunginteatteri" osuu
  kaupungintalon polygoniin 571430612, joka on 1970-luvun ruskea tiilinauhaikkunatalo KajaaniTownHall.jpg:n
  mukaan). Jos teatteritalo puuttuu tai on samassa polygonissa, erota se: `{"col": Color(0.82, 0.8, 0.72),
  "kind": WOOD, "levels": 2, "flat": false}` + kulmatorni ja oliivinvihreät listat (Color(0.42, 0.44, 0.3)).
- 90-luvulla: kyllä
- Varmuus: keski

### Kajaanin kirkko talvi-iltana 1994
- Kuvat: Kajaanin_kirkko_1994.png (1994, talvi-ilta, lumi, valonheittimet).
- Havainto: kirkkoa valaisee illalla kaksi tai kolme korkeaa natriumvalonheitintä (kellertävä valo) puiston
  laidalta, puistossa pallovalaisimia (valkoinen pallo pylvään päässä) käytävien varrella, iso kuusi jouluvaloineen.
  Pääovet kolme punaruskeaa paneeliovea suippokaariportaalein ja leveät portaat (sama kuin pelissä).
- Ehdotus: jos pelissä on ilta/yö: 2–3 valonheitintä kirkkopuiston reunaan (pylväs 6 m, lämmin valo
  Color(1.0, 0.82, 0.5)), kohdistettu torniin ja pääpäätyyn; kirkkopuiston käytäville 3–4 m pallovalaisimia.
- 90-luvulla: kyllä (1994).
- Varmuus: korkea

### Eino Leinon patsas (Sailo 1980): asento ja jalusta
- Kuvat: Eino_Leino_1878_-_1926_Statue_in_Kajaani.jpg (2010-luku, aurinkoinen; patsas sama kuin 1980).
- Havainto: oikea käsi nostettu leualle (mietteliäs asento), **vasemmassa** kädessä rinnan korkeudella avoin vihko;
  pitkä auki oleva viitta/takki roikkuu pohkeisiin; jalkojen alla pronssilaatta. Jalusta kaksiosainen: musta
  kiillotettu graniittikuutio (n. 1,0 × 1,0 × 1,1 m) leveämmän mustan graniittilaatan (n. 1,4 × 1,4 × 0,3 m)
  päällä; kaiverrettu teksti kahdella rivillä "EINO LEINO" / "1878 – 1926" vaalean harmaana (ei kultaa). Ympärillä
  punertava nupukiveys ja hiekkakäytävät. Pelissä kirja on oikeassa kädessä, teksti yhdellä rivillä kullanvärisenä ja
  jalusta yksiosainen.
- Ehdotus: kirja vasempaan käteen (`hand_l`) rinnan korkeudelle, oikea käsi leualle (sopiva animaatio tai IK);
  `_plinth`-teksti kahdelle riville ja väri Color(0.78, 0.78, 0.75); lisää jalustan alle laatta
  Vector3(1.45, 0.3, 1.45) BLACK_GRANITE.
- 90-luvulla: kyllä
- Varmuus: korkea

### Wuoren kirjakauppa, Kauppakatu 24 (233176822): kerrosluku ja julkisivun ruudukko
- Kuvat: Wuoren_kirjakauppa_Kajaani_1989.jpg (1989, aurinkoinen); ilmakuva 2001; laser 2011.
- Havainto: Wuoren osa on kuvassa 2-kerroksinen: katutasossa yhtenäiset näyteikkunat ja valkoinen otsa
  (WUOREN KIRJAKAUPPA mustin kirjaimin, oikealla punaisella käsialalla toistuva "Hot' spot"), yläosassa yksi
  ikkunanauha, jonka ylä- ja alapuolella umpinaiset valkoiset laattakentät ruskeissa (0.33, 0.24, 0.17)
  laattakehyksissä – kehyksiä 2 riviä × 4 isoa ruutua, porrastettuina. Laatta vaalean harmaanvalkoinen (0.76 raakana,
  aurinko sivusta; pelin 0.92, 0.92, 0.89 on hyvä). Tasakatto, kapea tumma vesipelti. Laser 2011–2020 Wuoren osalla
  7–9 m (ei 3 kerrosta). Pelissä levels 3.
- Ehdotus: `233176822` (Wuoren osa, kun TEXMAN-kulma on erotettu): `"levels": 2, "win_levels": 2` ja muut ennallaan;
  lisää otsaan toinen kyltti `{"text": "Hot' spot", "bg": Color(0.97, 0.97, 0.95), "fg": Color(0.8, 0.1, 0.1),
  "katu": "Kauppakatu", "x": -8.0, "y": 3.0, "koko": 0.35, "font": 70}` (sijainti otsan luoteispäässä; etumerkki
  tarkistettava). Jos julkisivuvarjostin tukee, yläkerran ruskeat kehysruudut.
- 90-luvulla: kyllä (talo seisoo 2001 ilmakuvassa samanlaisena; kirjakauppa 1989).
- Varmuus: keski (kerrosluku), korkea (julkisivu)

### Muut ryhmän kuvat, joista ei tullut talomuutosta
- Kajaanin_huoltoasema.jpg (1950-luku): 2-kerroksinen vaalea tiilinen huoltoasema, kivetty sokkeli, kahdella
  pilarilla kantava ohut tasakatos pumppujen yllä. Paikka ei selvinnyt; 90-luvun huoltoasemia ei pelissä ole
  (ks. Puuttuu pelistä). Varmuus matala.
- 1972_Kajaani.jpg (1972): pitkä betonipato kävelysiltoineen ja kolme pientä kermanväristä aumakattoista
  luukkukoneistokojua, edessä uittopuomi; taustalla metsäinen harju ja 1960–70-lukujen kerrostaloja. Todennäköisesti
  Koivukosken säännöstelypato; paikka varmistettava ennen mallinnusta (pelissä ei patoja, vain vesipinnan porras).
- Teppanatalo_in_Kajaani.JPG (2014): keltainen 2-kerroksinen puutalo, punainen konesaumattu peltikatto, valkoiset
  listat ja lasikuisti, kyltti Teppanakeskus. Taloa ei löytynyt kartta-alueelta (Teppanantien 14–18 pohjat ovat
  pieniä). Ei muutosta.
- Presidentti_Kekkonen_kävi_oppikoulunsa_tässä_talossa (2022): pitkä yksikerroksinen kermanvaalea lautaverhottu
  puutalo, harmaanruskeat koristevuorilaudat, kivijalka, seinässä musta muistolaatta. Pelin "Kekkosreliefi (koulu)"
  -POI:n lähin talo (532271657, Tapionkatu 9) on 13 m korkea, joten ei vastaa tätä taloa; tunnistus jäi auki.
- Kainuun_synnytyslaitos_1_Osmonkatu.jpg: valkoinen 1940-luvun funkistalo (2 krs + korkeampi päätyosa, tasakatto,
  nauhamaiset ikkunat). Osoitetta Osmonkatu 1 ei ole OSM:ssä; jos talo löytyy, `{"col": Color(0.93, 0.93, 0.9),
  "kind": PLASTER, "flat": true}`.
- Kajaanin_jaahalli.jpg, Kajaani_main_library.jpg: jäähalli on kartta-alueen ulkopuolella; kirjasto on jo pelissä
  oikein (hiekanvärinen tiili, punaiset ikkunanpuitteet; kirjaston kadun puolen punainen kaarilyhty on 2000-lukua).
- 1890–1940-lukujen kuvat (joki, uitto, Ämmäkosken voimalan välppä 1936, paperitehdas 1920/1937, vanha kirkko
  ennen 1895, seminaarin raunio 1940-luvulla, Linnankatu 1898, kieltolakiäänestys 1931, postinkantajat 1947,
  postimerkit, kartat ja sisäkuvat): kohteita ei ollut 90-luvulla tai ne eivät näy, ei ehdotuksia.

## Puuttuu pelistä

- **STS-talon kattokyltti** (Kauppakatu 26 / 37901712): valkoinen kuutio (n. 1,6 m) teräsjalustalla katon
  Kauppakadun puoleisessa kulmassa, punainen logo (Wuoren kuva 1989). Vain 90-luvun alkuun.
- **Kainuun Sanomien kattokirjaimet** (Kauppakatu 34 / 230941731): irtokirjaimet KAINUUN SANOMAT teräsristikolla
  katolla torin puolella; talossa myös pieni KAINUUN SANOMAT -seinäkyltti ja lämpötilanäyttö.
- **SYP:n kultainen logo ja kirjaimet** valkoisessa päätyseinässä, YHDYSPANKKI-pystykyltti (vihreä teksti valkoisella)
  ja pieni vihreä aaltologo seinässä (Yhdyspankki 1989).
- **Parturitolpat**: puna-valko-siniset kierreraitaiset lieriöt oven molemmin puolin City Bingon talossa
  (Lönnrotinkadun kulma). Hyvä yleinen kadun esine muihinkin parturiliikkeisiin.
- **Pyöreät ulkonevat kyltit**: MATTO PEKKA on pyöreä kaksipuolinen kiekkokyltti (valkoinen, musta teksti, punainen
  reunus) ja sen alla laatikkokyltti GRILLI (punainen reunus), ei otsalauta; vasemmalla PEPSI-kiekko (puna-valko-sini)
  Pekka Pietarin torin seinässä; VAPO-pystykyltti (valkoinen, vihreä-keltainen kolmiologo). Kaikki Suutari 1989.
- **Mainoskyltit näyteikkunoissa ja A-telineet** (ALE-, AVOINNA ARK 9–18 LA 9–14 -lappuja, Suutari 1989).
- **Tervavene ja kelluva laituri** linnan vieressä pääkartalla (1985); retkikohtauksessa ne jo ovat.
- **Ämmäkosken kanava** kivireunuksineen, kiviholvi ja puiset sulkuportit (1976).
- **Voimalinjan teräsristikkomasto** Ämmäkosken pohjoisrannalla Linnansillan takana (1966, 1985; 90-luku
  tarkistettava).
- **Linnan saaren vedenrajan tukimuuri, sorapiha ja holvattu kaariaukko** (1985 ja 1990-luvun kuvat).
- **Kirkon valonheittimet ja pallovalaisimet** kirkkopuistossa (1994 ilta).
- **Huoltoasema**: keskustassa ei ole yhtään 90-luvun huoltoasemaa; 1950-luvun kuvan tiilinen katoksellinen asema
  (paikka tuntematon) ja docsin maininta linja-autoaseman Gulfista viittaavat, että keskustassa oli 2–3 asemaa.
- **Mainospylväs** (pyöreä julistepylväs) vanhan kaupungintalon/teatterin edessä (1961); 90-luvusta ei varmuutta.
- **Pato ja luukkukojut** (1972 kuva, todennäköisesti Koivukoski): kolme pientä aumakattoista koneistokojua ja
  kävelysilta padon harjalla.

## Ristiriidat

1. **Kauppakatu 26 (37901712)**: pelissä talo on keltainen 2-kerroksinen Suutari-talo, mutta OSM:n pohja on 1989
   kuvien valkoinen 4-kerroksinen STS-/Instrumentarium-talo (laser 2011–2020: Kauppakadun siipi 13 m). Keltainen talo
   seisoi Wuoren ja tämän talon välissä nykyisen piha-aukon kohdalla ja purettiin 1989–2001.
2. **Valjus (706391238)**: polygoni kattaa koko korttelinsivun Koivukoskenkadulta Lönnrotinkadulle (109 m).
   Kaakkoispään 38 m oli 1989 SYP:n 5-kerroksinen lasiseinätalo ja kulmassa 2-kerroksinen City Bingo; pelissä kaikki
   on Valjuksen profiilipeltiä.
3. **Kauppakatu 24 (233176822)**: Koivukoskenkadun kulman 12 m on erillinen aumakattoinen tiilitalo (TEXMAN), ei
   Wuoren valkoista klinkkeriä; Wuori itse on 2-kerroksinen (pelissä 3).
4. **docs/pelin-sisalto.md** sanoo, että SYP, Yhdyspankki, Texman, City Bingo ja Instrumentarium puuttuvat, koska
   taloja ei tunneta: nyt ne on paikannettu (kohdat yllä); vain Säästömarketin paikka on yhä tuntematon.
5. **Raatihuone**: 1960–70-luvun värikuvassa harmaanvihreä valkoisin listoin, pelissä keltainen (nykyinen); 90-luvun
   väristä ei ole kuvaa.
6. **Linnansillan kaide**: 1966 ja 1985 kuvissa avoin pystypinnakaide betonitolpin, pelissä umpinainen betonikaide
   (1991 kuvan mukaan). Jos 1991 kuva on luotettava, kaide uusittiin 1985–91 ja peli on oikein.
7. **Linnan muurit** ovat pelissä 1,2–3,6 m, kuvissa ja laserissa 4–6 m; tornit pelissä kapeat (säde 3,4–3,8 m),
   kuvissa leveät ja matalat (halkaisija n. 12 m).
8. **Eino Leinon patsas**: kirja on pelissä oikeassa kädessä ja teksti kultainen yhdellä rivillä; patsaassa vihko on
   vasemmassa kädessä, oikea käsi leualla, ja teksti on vaalea kahdella rivillä kaksiosaisessa jalustassa.
9. **Satamakatu 2 ja 2 C sekä Wanha Kerho** ovat laserin mukaan tasakattoisia, kuvissa aumakatto / jyrkkä taitekatto.
