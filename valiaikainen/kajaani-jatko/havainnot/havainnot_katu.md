# Havainnot: KATU-kuvaryhmä (Kauppakatu, kaupat, kadut, keskustan talot)

Lähde: Wikimedia Commons, 73 kuvaa (`lista_katu.txt`). Kuvat ovat 2007–2025; 90-luvun kuvia ryhmässä ei ole, joten
jokaisessa kohdassa arvioidaan, onko asu 90-luvun. Kehys: x itään, z etelään (kartta.json). Kauppakatu kulkee
kaakosta (asema) luoteeseen (Raatihuoneentori); parittomat numerot ovat kadun koillispuolella, parilliset lounaispuolella.

Sääntö (koordinaattorin viesti käyttäjältä): **kuva ennen laseria**, kun kuva näyttää selvästi kerrosluvun tai
kattomuodon ja talo ei ole muuttunut 90-luvun jälkeen; silloin ehdotuksessa on "levels"/"flat"/"hip". Koodi
(`kajaani.gd` _build_buildings) käyttää jo sääntöä: laserin seinäkorkeus pidetään, jos se on alle 1,6 kerroksen päässä
kuvan kerrosluvusta. Jokaisessa kohdassa on laserin korkeus maasta (ez − maaston keskikorkeus, kerroksina /3,1 m),
jotta näkee, hylkääkö koodi laserin. Huom: CLAUDE.md:n osio sanoo vielä "Laser voittaa".

Värit mitattu PIL:llä (`katu_tyo/vari.py`) aurinkoisesta tai tasaisesti valaistusta seinäkohdasta, keskiarvo
suorakaiteesta; valaistus kerrotaan. Värit ovat sRGB 0..1.

## Talot

### Kainuun Sanomien vanha talo, Kauppakatu 34 (230941731)
- Kuvat: Old_office_of_newspaper_Kainuun_Sanomat_in_Kajaani.JPG (25.7.2014), Pub_Hospoda_Koruna_in_Kajaani.JPG (taustalla,
  2014), Kajaani_Kauppakatu.jpg (kadun päässä, 2017); tunnistuksen tukena muun ryhmän Kainuun_Sanomat_20090116.JPG
  (2009, Commons-luokka "1930s architecture").
- Havainto: tunnistus: talo on Raatihuoneentorin luoteiskulmassa (2017-kuvassa Kauppakadun päätteenä Kirkkokadulta
  luoteeseen katsottaessa; kirjaimet näkyvät 2017 kuvassa lähes suoraan edestä, eli ne ovat torin puoleisella
  SE-seinällä, ja Koruna-kuvassa sama seinä näkyy Kauppakadun lounaispuolelta torin kaakkoispuolelta), viereinen talo
  Kauppakadun puolella on punakattoinen 3-kerroksinen rappaustalo (ks. seuraava kohta).
  1930-luvun vaaleankeltainen rapattu funkis, **4 kerrosta** (katutaso + 3 ikkunariviä), tasakatto, jonka reunassa
  tumma (mustanruskea) räystäsnauha. Katolla telineen varassa vapaasti seisovat valkoiset kirjaimet **KAINUUN SANOMAT**
  torin puoleisen julkisivun koko leveydeltä. Torin puolella (SE-seinä) neljä ikkunapystyriviä, Kauppakadun puolella
  (NE-seinä) kulmassa kolmisivuiset erkkerit 2.–4. kerroksessa. Ikkunat valkoiset, kaksiruutuiset, kapea tumma
  vuorilauta. Katutasossa yhtenäinen näyteikkunarivi, sen yllä kapeat punavalkoraitaiset markiisit (n. 2,9 m) ja
  kulmaoven päällä punainen kaarimarkiisi. Seinässä 2. kerroksen tasolla kulman lähellä punanumeroinen lämpömittari-
  /kellotaulu, jonka yllä valkoinen KAINUUN SANOMAT -laatta. Katutason liike (2009 "PAPERI JA LELU", 2014 lelukauppa)
  ja ALEXANDRIA-kyltti ovat 2000-luvun liikkeitä.
- Väri: torin puoleinen seinä 2014 pilvipoutainen iltapäivä Color(0.79, 0.78, 0.59), 2009 talvinen pilvisää
  Color(0.80, 0.69, 0.55) (lämmin valkotasapaino). Ehdotus väliltä.
- Ehdotus:
  - BUILDING_LOOKS: `230941731: {"col": Color(0.86, 0.79, 0.57), "kind": PLASTER, "levels": 4, "flat": true, "shop": true, "awn": 1, "awn_y": 2.9},`
    (kuva = 4 kerrosta ja tasakatto; laser 15,8 m maasta = 5,0 krs kaavalla, ero 1,0 → koodi pitää laserin
    seinäkorkeuden ja jakaa sen 4 korkeaan kerrokseen, mikä vastaa 1930-luvun korkeaa liikekerrosta).
  - FACADE_SIGNS: katon kirjaimet `{"text": "KAINUUN SANOMAT", "bg": Color(0.2, 0.17, 0.15), "fg": Color(0.97, 0.97, 0.95), "style": "katto", "katu": "Kauppakatu"}`
    — mieluummin kuitenkin uusi tyyli "kirjaimet" (irtokirjaimet ilman taustalevyä tumman putkitelineen päällä), koska
    taustalevy ei vastaa kuvaa; jos tyyliä ei tehdä, tumma kapea levy on lähin. Kyltti kuuluu torin puoleiselle
    SE-seinälle (19 m, (-499,-810)–(-513,-797)). `_edge_facing` valitsee "Kauppakatu"-arvolla NE-seinän (lähempänä
    katua), joten tarvitaan uusi kenttä, esim. `"suunta": "SE"` (seinän ulkonormaalin kompassisuunta), tai kyltti
    asetetaan SE-seinän keskelle koordinaatein.
  - Uusi esine: lämpömittaritaulu (musta laatikko 1,6 × 0,5 m, punaiset LED-numerot "+18°", yllä valkoinen
    KAINUUN SANOMAT -laatta) SE-seinään 2. kerroksen tasolle kulman viereen.
- 90-luvulla: kyllä talo ja väri (1930-luvun talo, ei uusittu); kattokirjaimet todennäköisesti (lehden vanha talo,
  kirjaimet vielä 2014); liikkeiden nimet ei.
- Varmuus: keski (tunnistus kahdesta kuvasta ja naapurin aumakatosta; väri korkea)

### KS-talon luoteisnaapuri Kauppakadulla: Kauppakatu 38 (580159368) tai 580159370:n katuosa
- Kuvat: Kainuun_Sanomat_20090116.JPG (2009, muun ryhmän kuva, oikea reuna), Kajaani_Kauppakatu.jpg (2017, kaukana).
- Havainto: KS-talon erkkerisivuun (Kauppakadun puoli) suoraan liittyy **3-kerroksinen** vaaleankeltainen
  rapattu talo, loiva punainen peltikatto (räystäs näkyy, auma tai harja) ja kaksi tiilipiippua; katutasossa
  kapeat korkeat pystyikkunat tummin karmein (ei näyteikkunoita), ylempänä kaksi riviä tavallisia ikkunoita
  valkoisin puittein. Sen takana tummempi punatiilinen nauhaikkunatalo. Kartassa KS-talon (230941731) luoteisseinän
  takana on ensin 580159370:n 40 m Kauppakadun osuus (laser ez 150) ja vasta sitten Kauppakatu 38 (laser hip,
  rz 158,4); kuvan talo sopii korkeudeltaan ja katoltaan paremmin Kauppakatu 38:aan, joten 580159370:n katuosa voi
  olla matala tai sisäänvedetty (ks. Bio Rex).
- Väri: varjossa Color(0.61, 0.59, 0.52) (talvi, pilvi); arvio Color(0.86, 0.8, 0.6).
- Ehdotus: `580159368: {"col": Color(0.86, 0.8, 0.6), "kind": PLASTER, "levels": 3, "hip": true, "flat": false, "shop": false},`
  katto punainen.
- 90-luvulla: todennäköisesti kyllä (vanha rappaustalo).
- Varmuus: matala–keski (kumpi pohja)

### Kuvakeskus Hynnisen kulmatalo, Kauppakatu 17 / Kirkkokatu (37901307)
- Kuvat: A_view_to_the_corner_of_Kauppakatu_and_Kirkkokatu_in_Kajaani..JPG (2014), Kajaani_Kauppakatu.jpg (2017).
- Havainto: tunnistus: 2017-kuva on otettu Kirkkokadun risteyksestä luoteeseen (kadun päässä Kainuun Sanomien
  kattokirjaimet), talo on oikealla = Kauppakadun koillispuoli, Kirkkokadun pohjoiskulma. Valkoinen funkis,
  **5 kerrosta** (katutaso + 4 ikkunariviä) molemmilla kaduilla, tasakatto. Kulma pyöristetty: 2. kerroksessa
  kaareva lasierkkeri (ikkunanauha kiertää kulman), sen yllä kolmessa kerroksessa päällekkäiset kaarevat umpikaiteiset
  parvekkeet (valkoinen rappaus), kulman ylimmässä kerroksessa pieni kaareva parveke. Muut ikkunat yksittäisiä
  pystyikkunoita tummin karmein. Katutasossa koko kulman ympäri näyteikkunat (alla tumma sokkeli), kulmassa
  vaakakyltit, Kirkkokadun puolella viininpunainen markiisi. Kauppakadun puolella ovien edessä lasikatos.
- Väri: 2017 aurinko, Color(0.86, 0.86, 0.82); 2014 ilta-aurinko sivusta, Color(0.84, 0.85, 0.81), valoisampi
  seinä Color(0.92, 0.93, 0.91).
- Ehdotus: `37901307: {"col": Color(0.9, 0.9, 0.86), "kind": PLASTER, "levels": 5, "flat": true, "shop": true, "awn": -1},`
  HUOM: laser 6,7 m maasta (2,1 krs) on koko 1 950 m² pohjan arvo, jota pihan matala osa hallitsee; ero kuvaan on
  yli 1,6 kerrosta, joten koodi hylkää laserin ja tekee koko pohjasta 5-kerroksisen; kuvassa katujen
  varren siipi on 5-kerroksinen. Jos pohjan voi jakaa, Kauppakadun ja Kirkkokadun varteen n. 12 m syvä 5-kerroksinen
  siipi ja muu piha-osa laserin korkuisena (1–2 krs). Kulman kaarevat parvekkeet ja erkkeri ovat tämän talon tunnus:
  uusi esine (kolme puolilieriön muotoista umpikaidetta päällekkäin, säde n. 1,8 m, kulmassa).
  Kyltti KUVAKESKUS HYNNINEN (valkoinen levy, mustat kirjaimet, punainen Fuji/Canon-logo) vain, jos liike oli
  90-luvulla tässä (tarkistettava; nykyinen liike, joten muuten nimetön).
- 90-luvulla: kyllä (funkistalo, julkisivu alkuperäinen); katu oli 90-luvulla ajokatu (2017-kuvan punainen kiveys ja
  lehmusrivi ovat vuoden 2015 kävelykaturemontista).
- Varmuus: korkea (tunnistus), keski (kerrosten ulottuvuus pihan puolelle)

### Radio Kajauksen talo, Kauppakatu 21 (232773152)
- Kuvat: Kauppakatu_Kajaani_20090116.JPG (16.1.2009, talvi, pilvi), Raatihuoneentori_in_Kajaani.JPG (2014, ilta-aurinko
  takaviistosta, julkisivu varjossa).
- Havainto: Raatihuoneentorin itälaidan valkoinen funkis. Lyhyt sivu (n. 10–12 m) torille luoteeseen, pitkä sivu
  (12+ ikkunaväliä) Kauppakadulle lounaaseen. **4 kerrosta**: katutason liiketila (näyteikkunat koko pituudelta),
  2. kerros yhtenäisenä nauhaikkunana tummanruskein puittein ja välipeltein (tumma vaakavyö koko talon ympäri), 3.–4.
  kerroksessa erilliset pystyikkunat. Torin puoleisen sivun kulmassa 3. ja 4. kerroksessa ranskalaiset parvekkeet
  mustin takorautakaitein (ulkonevat n. 0,8 m, kaareutuvat kulman yli). Tasakatto, katolla kolme lipputankoa.
  Molemmilla sivuilla räystään alla siniset irtokirjaimet RADIO KAJAUS. 2009 torin puolella vihreät markiisit ja
  vihreä i-kyltti (matkailuneuvonta), pystykyltti ROSSO (ravintola), CANORAMA/Canon.
- Väri: seinä 2014 varjossa Color(0.76, 0.74, 0.70) (aurinkoinen naapuri samassa kuvassa Color(0.94, 0.91, 0.87)),
  joten nykyinen Color(0.93, 0.93, 0.9) on oikea. Nauhaikkunakerroksen puitteet/välipellit Color(0.2, 0.18, 0.16).
- Ehdotus: `232773152: {"col": Color(0.93, 0.93, 0.9), "kind": PLASTER, "levels": 4, "flat": true, "shop": true, "awn": 2, "awn_y": 2.9, "liput": 3},`
  (lisäys: levels 4, shop, vihreät markiisit, kolme lipputankoa; laser 16,8 m maasta = 5,3 krs, ero 1,3 → laserin
  seinäkorkeus säilyy, ylimmän kerroksen yllä korkea umpiotsa kirjaimille, kuten kuvassa). Toivottava lisä: 2. kerroksen tumma nauhaikkuna
  (uusi avain esim. `"nauha": 1` = n:nnen kerroksen ikkunat yhtenäisenä lasinauhana tummin välipeltein; sama piirre on
  myös Kauppakatu 11:n siivessä ja Kauppakatu 23:ssa). Kaksi mustaa takorautaparveketta torin puoleiseen kulmaan.
  Kyltti RADIO KAJAUS (`"style": "katto"`, bg valkoinen/läpinäkyvä, fg Color(0.15, 0.3, 0.65)) vain, jos se oli talossa
  90-luvulla: Radio Kajaus aloitti 1985, mutta kyltin vuosi ei selvinnyt (tarkistettava).
- 90-luvulla: kyllä talo (1939); markiisien värit ja kyltit epävarmoja. Torin noppakivi, suihkulähde ja lamput ovat
  2000-luvulta (peli tekee aukiosta 90-luvun parkin, oikein).
- Varmuus: korkea (tunnistus kartasta: lyhyt sivu torille, pitkä Kauppakadulle, matala naapuri 232773030 vasemmalla)

### Ravintolatalo Raatihuoneentorin koillislaidalla, Kauppakatu 21:n ja Linnankadun välissä (232773030)
- Kuvat: Raatihuoneentori_in_Kajaani.JPG (2014, aurinko).
- Havainto: Radio Kajauksen talon vasemmalla (Linnankadun puolella) matala **2-kerroksinen** valkoinen rapattu talo,
  loiva harmaa peltinen **aumakatto** (päätylappeet näkyvät), 2. kerroksessa leveät ruskeapuitteiset nauhaikkunat
  (6 isoa ruutua), katutasossa ravintola (ROSSO, vihreä markiisi kulmassa), torille avautuva terassi. Takana
  vaalea, korkeampi porrastorni (232773031 tai Kauppakatu 21:n siipi).
- Väri: aurinko Color(0.94, 0.91, 0.87); puitteet Color(0.25, 0.22, 0.19).
- Ehdotus: `232773030: {"col": Color(0.93, 0.91, 0.87), "kind": PLASTER, "levels": 2, "flat": false, "hip": true, "shop": true, "awn": 2, "awn_y": 2.9},`
  (laser sanoo gable; kuvassa aumakatto). Kattoväri harmaa pelti Color(0.45, 0.46, 0.47).
- 90-luvulla: epävarma (talo näyttää 1950–70-luvulta, ruskeat nauhaikkunat ovat 70–80-luvun; terassi ja ROSSO ovat
  2000-luvun). Talon muoto todennäköisesti sama.
- Varmuus: keski

### Lindexin liiketalo Raatihuoneentorin pohjoislaidalla, Kauppakatu 23 (243279531)
- Kuvat: Raatihuoneentori_Kajaani.jpg (6.5.2017 klo 10.29, puolipilvinen; Commons-kuvaus: "Raatihuoneentori etelästä
  päin").
- Havainto: tunnistus: etelästä torin yli pohjoiseen; edessä matala liiketalo, jonka oikea kulma kääntyy Linnankadun
  varteen, takana Kauppakatu 25:n iso toimistotalo. **1-kerroksinen** liikeosa: yhtenäinen alumiinikehyksinen
  näyteikkunarivi lounais- ja kaakkoissivulla, sen yllä n. 1 m korkea tummanruskea (lähes musta) otsanauha;
  kulmissa vaaleankeltaista tiiltä. Keskellä sisäänvedetty **2. kerros**, vaaleankeltainen tiili ja nauhaikkunat
  ruskein puittein, edessä katoksellinen terassi/ikkunanauha. Tasakatto.
- Väri: tiili Color(0.76, 0.75, 0.68) (aurinko pilven läpi; varjossa Color(0.68, 0.64, 0.57)), otsanauha
  Color(0.16, 0.12, 0.11).
- Ehdotus: `243279531: {"col": Color(0.8, 0.77, 0.66), "kind": BRICK, "levels": 2, "flat": true, "shop": true, "awn": -1},`
  ja otsanauha tummana (sama kenttä kuin Kauppakatu 30:n otsanauhalle, mutta väri Color(0.18, 0.13, 0.12)). Laser
  8,3 m maasta sopii 2 kerrokseen; kuvassa reunat ovat 1-kerroksiset ja 2. kerros sisäänvedetty — jos pohjan voi
  porrastaa, 1-kerroksinen 4 m:n reunavyöhyke torin ja Linnankadun puolelle.
- 90-luvulla: todennäköisesti kyllä (1970-luvun liiketalo, ei merkkejä uusimisesta); LINDEX-kyltit 2000-luvun.
- Varmuus: keski (video-otos, epätarkka)

### Metsätalon toimistotalo, Kauppakatu 25 (232772371)
- Kuvat: Raatihuoneentori_Kajaani.jpg (2017).
- Havainto: Kauppakatu 23:n takana iso toimistotalo, kaakkoissivu (55,7 m) torin suuntaan. Neljä ikkunakerrosta
  katutason yllä: vaaleat (luonnonvalkoiset) betoninauhat ja ikkunoiden välissä tummanharmaat paneelit
  (ikkuna–paneeli–ikkuna-rytmi), katutaso sisäänvedetty pilarein. Ylimpänä sisäänvedetty kattokerros, jossa
  sahalaitainen rivi kolmisivuisia ikkunaerkkereitä (harmaa pelti), oikeassa päässä harmaa profiilipeltinen
  konehuone. Tasakatto. Kyltit MHY ja Metsäkeskus (2000-luku).
- Väri: vaalea nauha Color(0.89, 0.88, 0.84) (pilvipouta), paneelit Color(0.4, 0.37, 0.38).
- Ehdotus: `232772371: {"col": Color(0.88, 0.87, 0.83), "kind": CONCRETE, "levels": 5, "flat": true, "shop": false},`
  (kuvassa 5 kerrosta + sisäänvedetty kattokerros; laser 16,9 m maasta = 5,3 krs, joten 5 ja kattokerros
  erillisenä matalampana laatikkona, jos mallinnetaan). Ikkunat leveinä elementti-ikkunoina tummin välipaneelein.
- 90-luvulla: todennäköisesti kyllä (1970-luvun toimistotalo); kyltit ei.
- Varmuus: keski

### Punakattoinen kerrostalo Linnankadun koillispuolella, Välikatu 19 (243278931)
- Kuvat: Raatihuoneentori_Kajaani.jpg (2017, oikea reuna).
- Havainto: 4-kerroksinen, loiva punainen harjakatto ja tiilipiippu; julkisivu vaalea (beige) rappaus, jossa
  ikkunoiden välissä punaruskeat pystykentät, oikea pää tummempi punaruskea. Laser gable, sama.
- Väri: vaalea Color(0.82, 0.75, 0.72), punaruskea Color(0.5, 0.31, 0.33); katto punainen.
- Ehdotus: `243278931: {"col": Color(0.84, 0.78, 0.72), "kind": PLASTER, "levels": 4, "flat": false},`
- 90-luvulla: kyllä (vanha talo).
- Varmuus: matala–keski (kaukana, video-otos)

### Kauppakatu 11, pelissä "Seurahuone" (37901713)
- Kuvat: A_view_to_Kauppakatu,_the_main_street_of_Kajaani.JPG (2014, aurinko, katse luoteeseen Kauppakatua
  Koivukoskenkadun kohdalta); vertailuna muun ryhmän Kauppakatu_11_Kajaani_20210421.jpg (2021).
- Havainto: valkoinen funkis, Kauppakadun puoleisessa päässä pyöreä porrastorni vaakaurin, 2. kerroksessa yhtenäinen
  lasinauha (pelin kommentti sama). Seinässä 2.–5. kerroksen korkuinen **pystykyltti KAINUUN SANOMAT**: vihreät
  irtokirjaimet allekkain kapeassa valkoisessa kehyksessä (2014 ja 2021). 2021 kuvassa katutason kulmassa
  punaruskea klinkkerilaatoitus ja tummanvihreät markiisit; 2014 kuvassa vaalean turkoosit markiisit. Kumpikaan kuva
  ei näytä SEURAHUONE-kylttiä.
- Ehdotus: harkitse lisäystä FACADE_SIGNS[37901713]: `{"text": "KAINUUN SANOMAT", "bg": Color(0.96, 0.96, 0.94), "fg": Color(0.1, 0.45, 0.3), "style": "pysty", "katu": "Kauppakatu", "x": <porrastornin ja lasinauhan välinen kohta>}`
  — pystykyltin korkeus pitää sallia 4 kerroksen mittaiseksi (nyt "pysty" mitoittaa kirjaimet 0,32 m:n kokoon).
  Markiisit: `"awn": 2` (vihreä) — yhteensopiva 2021 kuvan kanssa.
- 90-luvulla: epävarma. Kainuun Sanomien pystykyltti on vanhaa mallia (irtokirjaimet), mutta kyltin vuosi ei
  selvinnyt; jos SEURAHUONE perustuu 90-luvun lähteeseen, kyltit voivat olla molemmat.
- Varmuus: korkea (talo ja kyltti), matala (vuosi)

### Kajaanin taidemuseo (90-luvulla poliisitalo?), Linnankatu 14 (230941730)
- Kuvat: Linnankatu_Kajaani_20090116.JPG (16.1.2009, talvi, pilvi).
- Havainto: Raatihuoneen lounaispuolella valkoinen 1930-luvun funkislaatikko, tasakatto. Linnankadun puolella
  kaksi kerrosta vaakasuuntaisia kolmiosaisia ikkunoita valkoisin puittein; kadun kulmassa korkeampi umpinainen
  kuutio, jossa syvä sisäänvedetty oviaukko (sisäseinä okra) ja ylhäällä kapea pystyikkunarivi (5 pientä ruutua).
  Katolla teräsjalkojen varassa kuutiomainen kotelo (vesisäiliö tai hälytin), n. 3 m katon yllä.
- Väri: talvi, pilvi, alivalottunut Color(0.75, 0.74, 0.72) → todellinen valkoinen n. Color(0.92, 0.91, 0.88).
- Ehdotus: `230941730: {"col": Color(0.92, 0.91, 0.88), "kind": PLASTER, "levels": 2, "flat": true},` ja katolle
  teräsjalkainen kotelo (4 putkijalkaa, 2 × 2 × 1,5 m vaaleanharmaa laatikko 3 m korkeudella). Ei kylttiä (museon
  90-luvun asemaa ei varmistettu).
- 90-luvulla: kyllä (funkistalo, julkisivu alkuperäisen näköinen).
- Varmuus: keski

### Kajaanin kaupungintalo, Pohjolankatu 13 (571430612)
- Kuvat: City_Hall_Pohjolankatu_13_Kajaani_20210623.jpg (2021, aurinko), KajaaniTownHall.jpg (2011, aurinko).
- Havainto: kaksi 3-kerroksista siipeä ja niiden välissä tummanruskeasta tiilestä muurattu porras-/sisäänkäyntitorni.
  Lähempi siipi: vaaleanharmaa betoniruudukko (pilarit ja kerroslaatat näkyvissä), ruutujen alaosassa punaruskea
  vaakaprofiloitu pelti (umpinainen kaidevyöhyke), ikkunat tummat, avattavat puitteet oranssinpunaisia. Kauempi siipi
  samaa sarjaa, mutta katutaso sisäänvedetty pilarikäytäväksi ja päätyseinät tummaa tiiltä. Sisäänkäynnin yllä
  punainen katos, jonka otsassa valkoiset kirjaimet KAUPUNGINTALO. Edessä 5 valkoista lipputankoa jalkakäytävän
  reunassa. Katto tumma, räystäs ulkoneva (loiva).
- Väri: punaruskea pelti aurinko Color(0.55, 0.43, 0.41), betonikehys Color(0.67, 0.67, 0.67), tiili varjossa
  lähes musta (todellinen tummanruskea n. Color(0.3, 0.2, 0.17)).
- Ehdotus: `571430612: {"col": Color(0.58, 0.45, 0.42), "kind": CONCRETE, "levels": 3, "flat": true, "shop": false, "liput": 5},`
  Kyltti: nykyinen SIGNS-kyltti (laivastonsininen, KAJAANIN KAUPUNGINTALO) → kuvan mukaan
  `{"text": "KAUPUNGINTALO", "bg": Color(0.75, 0.12, 0.12), "fg": Color(0.97, 0.97, 0.95), "katu": "Pohjolankatu", "y": 3.2, "koko": 0.45, "font": 90}`
  sisäänkäyntikatoksen otsaan (punainen katos 6 × 1,5 m uutena esineenä). Ikkunoiden oranssinpunaiset puitteet ovat
  tunnusomaiset (FRAME_COLS-väri tälle talolle, jos mahdollista).
- 90-luvulla: kyllä (1960–70-luvun talo, ei merkkejä julkisivun uusimisesta; 2011 ja 2021 samat). Kyltin 90-luvun
  asu epävarma.
- Varmuus: korkea

### Kalevankadun toimistotalo, Urho Kekkosen katu 2–4 (643092538)
- Kuvat: Kalevankatu_Kajaani_20210623.jpg (2021, aurinko), Tavarakirppis_Kalevankatu_1_Kajaani_20210623.jpg (vasen reuna).
- Havainto: Kalevankadun kaakkoispuolen pitkä 1970-luvun liike- ja toimistotalo, **3 kerrosta**, tasakatto:
  pronssinruskeat pystylamellit/pilasterit joka ikkunan välissä, ikkunoiden alla tumman petroolinvihreät
  lasi-/emalipaneelit, katutaso mustanruskea sokkeli ja näyteikkunat. Toinen pää (Tavarakirppis, 643092539) on
  matalampi: 2. kerros valkoista roiskerappausta petroolinvihrein ikkunanpuittein, katutason yllä harmaanruskea
  (taupe) paneelinauha.
- Väri: vihreä paneeli Color(0.04, 0.26, 0.24), lamellit Color(0.45, 0.38, 0.35) (aurinko); Tavarakirppiksen rappaus
  Color(0.95, 0.95, 0.93), paneelinauha Color(0.71, 0.64, 0.60).
- Ehdotus: `643092538: {"col": Color(0.12, 0.3, 0.28), "kind": CONCRETE, "levels": 3, "flat": true, "shop": true, "awn": -1},`
  `643092539: {"col": Color(0.94, 0.94, 0.92), "kind": PLASTER, "levels": 2, "flat": true, "shop": true, "awn": -1},`
  (yksivärisessä julkisivussa vihreä on tunnistettavin; jos varjostin tukee toista väriä, lamellit ruskeiksi).
- 90-luvulla: kyllä (1970-luvun julkisivu, kulunut, ei uusittu).
- Varmuus: keski (osoitteen ja kartan perusteella; kuvat itse eivät näytä katunumeroa)

### Kalevankadun luoteispuolen tavaratalolaatikko, Lönnrotinkatu 3 (243285134)
- Kuvat: Kalevankatu_Kajaani_20210623.jpg (2021, oikea reuna).
- Havainto: iso liiketalo: katutasossa yhtenäinen lasinauha tummin puittein, sen yllä umpinainen ikkunaton
  ylempi kerros vaaleasta pesubetonielementistä pystyurin, räystäällä kapea ulkoneva reunalista. Tasakatto.
- Väri: pesubetoni varjossa/hajavalossa Color(0.63, 0.61, 0.58) → todellinen n. Color(0.78, 0.76, 0.72).
- Ehdotus: `243285134: {"col": Color(0.78, 0.76, 0.72), "kind": CONCRETE, "levels": 2, "win_levels": 1, "flat": true, "shop": true, "awn": -1},`
  (sama keino kuin Anttilassa: ylempi kerros ilman ikkunoita).
- 90-luvulla: kyllä (1970-luvun tavaratalo).
- Varmuus: keski

### Hotelli Kajaani, Onnelantie 1 (825128390)
- Kuvat: Hotel_Kajaani_in_the_suburb_of_Onnela_in_Kajaani.JPG (2014, julkisivu varjossa).
- Havainto: pitkä 2-kerroksinen 1970-luvun hotellisiipi: alakerta vaalea kermanvalkoinen rappaus, tumma sokkeli;
  yläkerran ikkunoiden välissä tummanruskeat pystyrimapaneelit, joissa valkoinen kuunsirppi-/rengasaihe
  (pyöreä "kuu"-ikkuna); räystäällä tumma leveä otsa, jossa nauha pieniä ikkunoita. Sisäänkäynti: ruskea
  peltikatos pyöreine kattovaloineen, ruskeat puuportaat ja putkikaiteet; vasemmalla punatiilinen porrasosa. Katoksen
  päällä tolppien varassa kyltti: keltainen levy, vihreä reunus, mustat kirjaimet "Hotelli Kajaani" ja metsolintu-logo.
- Väri: varjossa, ei luotettava (kerma n. Color(0.9, 0.86, 0.76), paneelit Color(0.15, 0.14, 0.12)).
- Ehdotus: `825128390: {"col": Color(0.9, 0.86, 0.76), "kind": PLASTER, "levels": 2, "shop": false},` ja
  FACADE_SIGNS: `{"text": "Hotelli Kajaani", "bg": Color(0.95, 0.72, 0.1), "fg": Color(0.08, 0.08, 0.06), "style": "katto", "x": 0}`
  (nimi on hotellin oma, sama 90-luvulla todennäköisesti; vihreä reunus jos sign_plate tukee reunaväriä).
- 90-luvulla: todennäköisesti kyllä (talon tyyli 1970-luku; kyltin asu voi olla myöhempi).
- Varmuus: keski

### Kainuun Kansanpirtti, Linnankatu 2 (670307938) — värin tarkistus
- Kuvat: Kansanpirtti_Kajaani.jpg (2025, talvi, pilvi).
- Havainto: pitkä satulakattoinen talo (pelissä jo flat false, levels 2 — oikein). Seinä on vaalea hiekan-/
  keltaokra **roiskerappaus**, ikkunanpuitteet okrankeltaiset, rinteen puolella pitkällä sivulla n. 1,5 m korkea
  ruskea paneloitu sokkelikerros pienine ikkunoineen (kellari). Päätykolmion alaosa vaaleampi (paikkamaalaus).
  Nykyinen kyltti KANSANPIRTTI TANSSISALIT on 2000-luvun.
- Väri: pilvisää Color(0.64, 0.57, 0.48) → kirkastettuna n. Color(0.86, 0.77, 0.63); pelin Color(0.86, 0.76, 0.52)
  on hieman liian kylläinen/keltainen.
- Ehdotus: `670307938`: "col" → `Color(0.86, 0.77, 0.63)`; lisäksi ruskea sokkeli Color(0.36, 0.25, 0.18) rinteen
  puolelle, jos sokkeliväri on säädettävissä.
- 90-luvulla: kyllä talo; maalisävy voi olla vaihtunut (2025 kuva).
- Varmuus: keski

### Bio Rex (2007), ehdokas Pohjolankatu 35 (580159370) — 2000-luvun talo pelissä?
- Kuvat: BIO_REX_kajaani.jpg (2008), Bio_Rex_movie_theater_in_Kajaani.JPG (2007), Kauppakatu,_the_main_street_of_Kajaani.JPG
  (2014, oikea reuna).
- Havainto: Commons-luokka "2000s architecture in Kajaani": 3-kerroksinen elokuvateatteri, julkisivu
  läpikuultavaa lasilamellia punaruskean puurimoituksen päällä, katutasossa oranssinruskeat ovet. 2014 kuvassa
  kamera on Kauppakadulla Raatihuoneentorin luoteispuolella katse kaakkoon (Radio Kajauksen talon torin puoleinen
  pääty parvekkeineen vasemmalla, torin suihkulähde edessä), joten Bio Rex on Kauppakadun lounaispuolella torin
  luoteispuolella. 2007 kuvassa sama talo nurmipuiston yli (Pohjolankadun puoli?). Kartan ainoa sopiva pohja on
  580159370 (Pohjolankatu 35, laser ez 150 ≈ 6–7 m), jonka Kauppakadun puoleinen pätkä on Kainuun Sanomien talon
  (230941731) ja Kauppakatu 38:n välissä. MUTTA 2009 talvikuvassa (Kainuun_Sanomat_20090116) KS-talon luoteisnaapuri
  Kauppakadulla näyttää 4-kerroksiselta keltaiselta punakattoiselta talolta, joten Bio Rexin tarkka pohja jäi auki.
- Ehdotus: tarkista ortokuvista (Kajaanin WMS 1987/2001 vs. MML 2016–2023) ja laserkampanjoista 2011/2016, mikä
  580159370:n kohdalla oli ennen 2007. Jos se on Bio Rex, lisää `DROP_BUILDINGS`iin
  (580159370: "Bio Rex (Pohjolankatu 35), 2007") ja palauta 90-luvun talo vanhasta laserista. Nykyasua ei käytetä.
- 90-luvulla: ei (rakennettu 2000-luvulla).
- Varmuus: matala (tunnistus), korkea (vuosi)

## Aukiot, kadut ja kalusteet

### Kauppatori (OSM 571430614)
- Kuvat: A_price_list_in_the_central_marketplace_of_Kajaani.JPG, A_sign_in_the_central_marketplace_of_Kajaani.JPG,
  Strawberry_ad_at_the_main_marketplace_in_Kajaani.JPG (kaikki 2014, aurinko).
- Havainto: pelissä jo (SUKEVAN MANSIKKAA, vihreävalkoiset teltat, harmaat pukkipöydät, asfaltti, mastovalot).
  Uutta kuvissa: (1) **paistettujen muikkujen myyntikyltti**: keltainen vaneri, käsin maalatut mustat ja
  tummanvihreät kirjaimet "OULUJÄRVEN MUIKKUJA / VOISSA PAISTETTUJA / ISO RASIA 10,- / PIENI RASIA 7,-", roikkuu
  vihreävalkoisen teltan kehikosta kahdella narulla. (2) Torin reunan **sininen lisäkilpi-pino** valotolpassa:
  torin symbolimerkki (valkoinen kauppahalli-kuvake sinisellä), "Varattu torimyyjille", "Sallittu vain luvan
  lunastaneille", "8–14", nuoli (+ venäjänkielinen kilpi, 2000-lukua). (3) Asfaltissa tummat bitumisaumat (paikatut
  halkeamat) ja vanhat pysäköintiviivat; pyörätelineenä matala sinkitty aaltoputkiteline. (4) Torin laidalla
  vaaleanvihreä harjakattoinen puinen kahvilakioski ja tummakattoinen avoin katos (lava) sekä leikkipaikka (2014;
  90-luvun asu tuntematon).
- Ehdotus: lisää signs-tauluun muikkukoju: `"muikku": "OULUJÄRVEN MUIKKUJA\nVOISSA PAISTETTUJA\nISO RASIA 30 mk\nPIENI RASIA 20 mk"`
  keltaisella pohjalla `Color(0.95, 0.85, 0.2)` ja tummanvihreällä tekstillä `Color(0.1, 0.3, 0.12)`, kyltti teltan
  kehikkoon roikkumaan (ei pöydän eteen); pöydälle sähkölevy ja iso valurautapannu muikkuineen. Torin reunaan
  valopylvääseen sininen kilpipino "Varattu torimyyjille / 8–14" (ilman venäjänkielistä). Asfalttiin tummia
  saumaviivoja (decal tai tumma nauha).
- 90-luvulla: kyllä (muikkukoju on Kainuun torin klassikko; hinnat muunnettu markoiksi arviona); kilpipino
  todennäköisesti (suomenkieliset osat).
- Varmuus: keski

### Raatihuoneentori 2009–2017 (ei 90-luvun asu)
- Kuvat: A_fountain_in_Raatihuoneentori_in_Kajaani.JPG (2014), Raatihuoneentori_in_Kajaani.JPG (2014),
  Raatihuoneentori_Kajaani.jpg (2017), Kauppakatu_Kajaani_20090116.JPG (2009), Raatihuone_Kajaani.jpg (2018, muu ryhmä).
- Havainto: noppakiveys (harmaa graniitti kaarikuvioin), matala musta graniittiallas, jossa 30–40 pientä
  suihkua, kukka-amppelit risuista tehdyillä tipi-telineillä, harmaat graniittikuutiot istuimina, mustat
  lautaskupuvalaisimet, terassit ja punaruskeapilarinen lava. Kaikki 1998–2000 kävelykatuuudistuksesta, joten peli
  tekee oikein, kun aukio on 90-luvulla asfalttiparkki.
- Ehdotus: ei muutosta aukioon. Kauppakatu 30:n (-30) asu 2018 kuvassa: matala vaalea laatikko, otsanauha sininen ja
  katolla S MARKET -kirjaimet ja kolme lipputankoa (2000-luvun S-market); pelin "liput": 10 → kuvassa vain 3–4
  tankoa torin puolella (tarkista 90-luvun lähteestä).
- 90-luvulla: ei (aukio), kyllä (talot ympärillä).
- Varmuus: korkea

### Kauppakatu: päällyste, liikenne ja kalusteet
- Kuvat: Kauppakatu,_Kajaani.jpg (2012, sade), A_view_to_Kauppakatu,_the_main_street_of_Kajaani.JPG (2014),
  A_street_view_to_Kauppakatu_in_Kajaani.JPG (2014), Old_Volkswagen_Beetle_in_the_city_center_of_Kajaani.jpg (2014),
  Kajaani_Kauppakatu.jpg (2017), A_view_to_the_corner_of_Kauppakatu_and_Kirkkokatu_in_Kajaani..JPG (2014).
- Havainto: Kauppatorin ja Koivukoskenkadun välillä (2012–2014) asfalttikatu, **yksisuuntainen luoteeseen**
  (ajosuuntanuoli ulokepuomissa), pysäköintiruudut valkoisin viivoin kadun molemmin puolin, leveät
  asfalttijalkakäytävät ja harmaat graniittireunakivet. Kalusteet: sinkityt harmaat pylväät, joihin kiinnitetty
  mustat lieriömäiset roska-astiat ja keltamustat julistekehykset; A-mainostelineet liikkeiden edessä; kadun yli
  vaijereihin ripustetut **kangasbanderollit** (2014: "Leipomo- ja konditorialiike PEKKA HEIKKINEN & KUMPP. 100
  vuotta"); näyteikkunoissa turkoosit, siniset ja vihreät markiisit, apteekin vihreä ristikyltti ulokkeena. Puita ei
  ole tällä osuudella (2012–2014). Kirkkokadulta Raatihuoneentorille kävelyalue (2014: penkit ja nuoret puut;
  2017: punaruskea betonikiveys, lehmusrivi, mustat lyhtypylväät — 2015 uudistus).
- Ehdotus: (1) Kauppakadulle (Kauppatori–Kirkkokatu) yksisuuntaisuus luoteeseen liikenteeseen, jos 90-luvun tilanne
  varmistuu (2012 kuvan perusteella todennäköinen). (2) Kalusteiksi pylväisiin kiinnitetyt mustat roska-astiat
  (lieriö 0,35 × 0,6 m, 1,0 m korkeudella) ja keltamustat julistekehykset. (3) Banderolli kankaana kadun yli
  (CLAUDE.md:n kylttiohje: banderolli kankaana): 90-luvun aiheeksi esim. "KAJAANIN RUNOVIIKKO" (järjestetty
  1960-luvulta asti) — aihe on ehdotus, ei kuvasta. (4) Ei puita Kauppakadulle Kauppatorin ja Raatihuoneentorin
  välille (ks. Ristiriidat).
- 90-luvulla: kyllä (asfaltti, reunakivet, pysäköinti, pylväsroskikset), epävarma (yksisuuntaisuus, banderollin aihe).
- Varmuus: keski

### Kirkkokatu Kauppakadulta koilliseen
- Kuvat: Street_Kirkkokatu_in_Kajaani.JPG (2014, aurinko).
- Havainto: asfaltti, graniittireunakivet, asfalttijalkakäytävä; kapeat tummanvihreät (petrooli) valaisinpylväät
  yksivartisin lampuin (uudempaa mallia); talot: 1-kerroksinen liiketalo harmain peltiotsin ja isoin ikkunoin, 2-
  kerroksinen vaalea roiskerappaus nauhaikkunoin ja portaat kadulta myymälöihin, valkoinen pystykyltti
  HAUTAUSTOIMISTO, musta PARTURI-kyltti valkoisin kirjaimin. Kadun päässä alamäki puistoon (joenranta).
- Ehdotus: yleiskyltit ilman liikkeen nimeä sopivat 90-luvulle: pystykyltti "HAUTAUSTOIMISTO" (valkoinen,
  mustat kirjaimet) ja lauta "PARTURI" (musta, valkoinen teksti) jollekin Kirkkokadun liiketalolle (esim. 37901311,
  1-kerroksinen, Kirkkokadun puolella). Ne ovat ammattinimiä, eivät nykyliikkeitä.
- 90-luvulla: todennäköisesti (talot 60–70-luvulta); kylttien vuosi tuntematon.
- Varmuus: matala (talojen tarkka tunnistus)

## Muita taloja kartta-alueella

### Koskikara, Brahenkatu 5 (243278927)
- Kuvat: Kainuu,_Finland_-_panoramio_(2).jpg (3.4.2011, pilvi; Commons-kameran paikka 64.228805 N 27.731616 E =
  kartassa (-333, -981), katse länteen talon itäkulmaan).
- Havainto: 1-kerroksinen keltaokra **puutalo** (vaakalaudoitus), valkoiset nurkkalaudat pilasterimaisina,
  valkoiset ikkunanpuitteet ja vuorilaudat, korkea luonnonkivijalka (rinteessä). Ristipäätyinen
  **satulakatto** (päädyt näkyvät kahteen suuntaan, laser gable — sama), katto vaaleanharmaa pelti. Päädyssä
  umpiovi/luukku, jossa kaksi pyöreää reikää.
- Väri: pilvisää Color(0.63, 0.42, 0.18) → kirkastettuna Color(0.86, 0.62, 0.3).
- Ehdotus: `243278927: {"col": Color(0.86, 0.62, 0.3), "kind": WOOD, "levels": 1, "flat": false},` ja kivijalka
  harmaana luonnonkivenä (rinteen puolella n. 1 m).
- 90-luvulla: kyllä (vanha kartano/huvila).
- Varmuus: korkea (kameran koordinaatit + kartta)

### Tapionkadun puutalot, Tapionkatu 9–11 (643101569, 643101570, 532271659 — ehdokkaat)
- Kuvat: Tapionkatu_Kajaani_20210623.jpg (2021, aurinko).
- Havainto: vaalea kermanvärinen 1,5-kerroksinen lautaverhottu puutalo (päätyräystäässä koristeelliset kannattimet,
  pystylautaiset vyöt), alla korkea luonnonkivijalka; viereen kadulle päin punamullattu (tummanpunainen)
  lautaverhoiltu matala talo mustalla harjakatolla, valkoiset ikkunanpuitteet; tonttien edessä kermanvalkoinen
  umpinainen lauta-aita ja valkoinen säleportti. Kadun päässä punakattoinen tiilinen koulu (Väinämöisenkatu 28?).
- Väri: kermatalo Color(0.93, 0.9, 0.8) (arvio, aurinko), punamulta n. Color(0.5, 0.16, 0.14).
- Ehdotus: punamultatalolle `{"col": Color(0.5, 0.16, 0.14), "kind": WOOD, "flat": false}` ja kermatalolle
  `{"col": Color(0.93, 0.9, 0.8), "kind": WOOD, "flat": false}`; uusi kaluste: umpinainen lauta-aita + säleportti
  tonttien katureunaan (sama aita sopii muihinkin vanhan puu-Kajaanin tontteihin).
- 90-luvulla: kyllä (vanhoja puutaloja).
- Varmuus: matala (kumpi tunniste on kumpi talo, ei varmistettu)

### Väinämöisenkadun kerrostalot
- Kuvat: Väinämöisenkatu_Kajaani_20210623.jpg (2021, pilvipouta).
- Havainto: kadun varressa 5-kerroksinen **keltainen** rapattu kerrostalo (tasakatto) ja sen vieressä valkoinen
  5-kerroksinen, jonka ikkunoiden ylä- ja alapuolella punaiset vaakanauhat (punaiset ikkunapellit); katutasossa
  liike. Kadulla korkeat petroolinväriset kaarevat valaisinpylväät (uudempaa mallia), graniittireunakivi.
- Ehdotus: tunnistus kesken (kadun kumpi pää), siksi yleisohje: keskustan 50–60-luvun kerrostaloille sävyjä
  keltainen Color(0.92, 0.78, 0.35) ja valkoinen + punaiset ikkunapellit.
- 90-luvulla: kyllä (talot vanhoja).
- Varmuus: matala

### Lehtikankaan Sivukatu (825963697–825963832)
- Kuvat: Road_Sivukatu_in_Lehtikangas,_Kajaani.JPG (2014, aurinko).
- Havainto: rintamamiestalojen rivi: 1,5-kerroksiset puutalot jyrkin harjakatoin (kermanvalkoinen, keltainen,
  vaaleanvihreä katto, tummanruskea katto), pensasaidat ja nurmikaistat. Katu 2014 uudelleenpäällystetty asfaltiksi,
  reunaviivat ja pyörätie, korkeat yksivartiset valaisinpylväät.
- Ehdotus: talot WOOD, ei liikettä; 90-luvulla katu kapeampi ja ilman reunaviivoja/pyörätietä.
- 90-luvulla: talot kyllä, katujärjestely ei.
- Varmuus: keski

### Kajaanin seminaarin entinen harjoituskoulu, Seminaarinkatu 2 (643050657 tai 643050662)
- Kuvat: Entinen_Kajaanin_seminaarin_harjoituskoulu.jpg (2025, aurinko).
- Havainto: vaalean lohenpunainen rapattu 2-kerroksinen koulu, valkoiset listat, nurkat ja ikkunanpuitteet,
  vaaleanharmaa peltinen **aumakatto** ja 1-kerroksinen siipi; edessä nurmikenttä ja hiekkapiha.
- Ehdotus: `{"col": Color(0.95, 0.82, 0.74), "kind": PLASTER, "levels": 2, "flat": false, "hip": true}` sille
  Seminaarinkatu 2:n rakennukselle, joka on 2-kerroksinen (ez 150 → 643050657 todennäköisin).
- 90-luvulla: kyllä (vanha seminaarirakennus); väri voi olla vaihtunut.
- Varmuus: matala

### Karolineburgin kartano, Karoliinantie 8 (828268026)
- Kuvat: Karolineburgin_kartano.jpg (2019, ilmakuva).
- Havainto: keltainen 2-kerroksinen puinen päärakennus valkoisin listoin ja vaaleanharmaalla peltisellä
  moniosaisella aumakatolla (ulkoneva keskirisaliitti omalla aumakatolla, kaksikerroksiset lasikuistit, pieni
  kattolyhty), pihapiirissä keltainen 1-kerroksinen siipi, valkoinen 2-kerroksinen rakennus, punamultaiset
  piharakennukset tummin katoin; keskellä pyöreä istutus lipputankoineen ja hiekkapiha.
- Ehdotus: päärakennus `{"col": Color(0.93, 0.8, 0.4), "kind": WOOD, "levels": 2, "flat": false, "hip": true}`,
  pihan pyöreä nurmi pensasreunuksin ja sen ympärillä 5 valkoista lipputankoa. Ulkorakennukset punamulta Color(0.55, 0.18, 0.15).
- 90-luvulla: kyllä (kartano, 90-luvulla hotelli-ravintola).
- Varmuus: keski

## Tunnistamattomat tai 2000-luvun liikkeet (yleisaineistoksi)

### Kauppakadun kaakkoispää: Anttilan naapurit ja Valjuksen kortteli (ei varma tunniste)
- Kuvat: Kauppakatu,_Kajaani.jpg (2012, sade), A_view_to_Kauppakatu,_the_main_street_of_Kajaani.JPG (2014),
  Old_Volkswagen_Beetle_in_the_city_center_of_Kajaani.jpg (2014).
- Havainto: lounaispuoli Kauppatorilta luoteeseen: kulmassa vaaleankeltainen 4-kerroksinen toimistotalo
  tummin nauhaikkunoin (2012 Sampo Pankki), sitten harmaa graniitti-/kivilevyverhoiltu 3–4-kerroksinen liiketalo,
  jonka katutaso on sisäänvedetty pilarikäytäväksi (arkadi), ja pystysuora vuokralaistaulupino; Valjuksen osa
  (pystykyltti SOKOS HOTEL VALJUS, 2012) vaalea, 3 ikkunakerrosta ja katolla lipputangot. Koillispuoli: Anttila,
  sen vieressä kapea liiketalo, jonka sisäänkäynnin yllä harmaa peltikatos, kello ja kerrosopastaulu "KAAKINEN
  2. KERROS / 1. KERROS", sitten korkea beige pystyuritettu (rivoitettu) talo; Kauppakatu 7–9:n kohdalla
  katutasossa punaruskea kiillotettu graniitti pilareissa, siniset ja turkoosit markiisit, vihreä APTEEKKI-kirjain-
  kyltti ja ulokkeena vihreä apteekkiristi, NISSEN-kenkäkauppa (turkoosi).
- Ehdotus: (1) Apteekki: vihreä risti-ulokekyltti + APTEEKKI-kirjaimet koillispuolelle Kauppakatu 7–9:n kohdalle
  — apteekkeja on ollut keskustassa 90-luvullakin, mutta tarkka talo tarkistettava (pelissä APTEEKKI on jo
  Valjuksessa 1989 kuvan mukaan; älä tuplaa ilman lähdettä). (2) "KAAKINEN" (Kajaanin tavaratalo) on mahdollinen
  90-luvun nimi, jos lähteestä varmistuu, että liike oli talossa jo 90-luvulla. (3) Graniittiarkadi
  Valjuksen viereen vain, jos rakennusvuosi on ennen 1995 (julkisivu näyttää 80–90-luvulta).
- 90-luvulla: epävarma (julkisivut voivat olla 90-luvun lopun tai 2000-luvun remonteista).
- Varmuus: matala

### Muut kuvien liikkeet (2007–2021), ei 90-luvun kylttejä
- Sokos/KappAhl (Sokos_department_store_in_Kajaani.JPG 2014): sininen riippukyltti SOKOS lasikatoksen yllä,
  julkisivussa ruskeat pystysälöt; Kauppakadun koillispuolella Hynnisen kulman ja Radio Kajauksen välissä
  (2014 kulmakuvassa vasemmalla LähiTapiola ja Kappahl). Pelin päätös jättää Sokos pois (90-luvun paikka
  tuntematon) on oikea. Kadulla punaruskea puupenkki betonijaloilla.
- Lehtimeri (Erotic_store_Lehtimeri_in_Kajaani.JPG 2014): 2-kerroksinen harmaa betonitalo, yläkerrassa leveät
  nauhaikkunat, katutasossa vihreävalkoraitainen markiisi ja punainen ikkunanauha. Paikka tuntematon.
- ADA Pizza, Välikatu (Valikatu_in_Kajaani.JPG 2014): 1-kerroksinen valkoinen tasakattoinen kulmaliiketalo,
  tumma otsalevy, korkeat harmaat yksivartiset katuvalot. ADA on 2000-luvun.
- Generaattori (Visual_art_center_Generaattori_in_Kajaani.JPG 2014): vaaleankeltainen 2-kerroksinen rappaustalo,
  katutasossa ristikkoportti ja näyteikkuna; viereen keltaiseksi maalattu vaakalauta-aita valkoisin tolpin
  (lautakattein) — hyvä aitamalli vanhan puu-Kajaanin pihoille.
- Onnela, Pitkä Taneli, Hospoda Koruna (2007), Club 96, City-passage, Imago (2007): 2000-luvun nimiä. City-passagessa
  1970-luvun betonikansi: pilarikatos, leveät betoniportaat kannelle, harmaa betonikaide ja kansiterassi (kirkon
  torni näkyy taustalla), joten se on kirkon itä-/kaakkoispuolen korttelissa; kansi ja portaat ovat todennäköisesti
  90-luvullakin (rakenne), nimet eivät.
- Ravintola Jussila (Restaurant_Jussila_in_Kajaani.JPG 2014): 2-kerroksinen puutalo, yläkerta vaaleankeltainen
  vaakalaudoitus, alakerta valkoista levyverhousta, vihreä peltinen aumakatto ja vihreä peltipiippu, valkoiset
  ikkunanpuitteet. Paikka ei selvinnyt (leveä nurmipiennar kadun toisella puolella).
- Varmuus: matala (paikat)

## Puuttuu pelistä

Kuvissa näkyvää, mitä `scripts/kajaani.gd` ei vielä tee (grep: ei liikennemerkkejä, suojateitä, liikennevaloja,
aitoja, mainostelineitä, pylväsroskiksia eikä banderolleja; katuvaloja on yksi malli).

1. **Suojatiet ja liikennemerkit** (kaikissa katukuvissa 2009–2021): valkoiset leveät suojatieraidat asfaltissa
   risteyksissä, siniset neliönmalliset suojatiemerkit (valkoinen kävelijä) molemmin puolin, punasiniset
   pysäköintikieltomerkit lisäkilpineen ("6 m", "30 min 8–17"), Kauppakadulla ulokepuomissa yksisuuntaisuuden nuoli.
   Ehdotus: suojatiet ja merkit keskustan risteyksiin (Kauppakatu × Kirkkokatu, × Koivukoskenkatu, × Lönnrotinkatu,
   Linnankatu × Kauppakatu), pysäköintikiellot Kauppakadulle.
2. **Liikennevalot** Anttilan kulmassa (Kauppakatu × Lönnrotinkatu; Department_store_Anttila 2014 ja Kajaani_Anttila
   2008): keltamustat opastinpylväät ja ulokepuomi ajoradan yli. Todennäköisesti jo 90-luvulla (vilkkain risteys).
3. **Pylväisiin kiinnitetyt mustat roska-astiat ja keltamustat julistekehykset** (Kauppakatu 2012–2014).
4. **A-mainostelineet** (kaksipuoliset taulut) liikkeiden edessä: kioskin, pizzerian ja Veikkauksen telineet
   (A_street_view_to_Kauppakatu 2014). 90-luvun aiheet: "VEIKKAUS · LOTTO", "KAHVIA + PULLA 8 mk", "LOUNAS".
5. **Kioski**: keltainen julkisivu sinivalkoisin raidoin ja kioskin kaariteline (R-kioski 2014). 90-luvun
   kioskiketjun asu oli eri, joten nimettömänä "KIOSKI"-lautana tai pelin olemassa olevan KIOSKI · GRILLI -kyltin
   tyyliin.
6. **Banderollit kadun yli** vaijereissa (Kauppakatu 2014). Kankaana, ei levynä (CLAUDE.md). Aihe 90-luvun mukaan.
7. **Pysäköintimittari** (harmaa laatikko pylväässä) Anttilan edessä (2008); 90-luvulla kolikkomittarit
   pysäköintiruutujen vieressä Kauppakadulla ja Raatihuoneentorin parkissa.
8. **Kaupungintalon 5 lipputankoa** ja **Anttilan 3 lipputankoa** katolla valkoisin liputuksin (Anttila 2008 ja
   2014) — `"liput"`-avain on jo olemassa (Kauppakatu 30).
9. **Kainuun Sanomien kattokirjaimet ja lämpömittaritaulu** (Kauppakatu 34, ks. yllä) sekä Kauppakatu 11:n
   pystykyltti KAINUUN SANOMAT. Vaatii "irtokirjaimet"-tyylin (ei taustalevyä) ja korkean pystykyltin.
10. **Tutkapallo ristikkomastossa** keskustan siluetissa kirkon tornin takana (A_view_to_the_downtown_of_Kajaani 2014,
    valkoinen pallo n. 25–30 m korkean ristikkomaston päässä) ja Koskikadun suunnasta punatiilinen torni sekä
    katolla kaksi isoa valkoista lautasantennia (panoramio (3) 2011, kamera kartassa (203, −839)). Paikat ja vuodet
    tarkistettava (laserista korkea kapea pistejoukko; maston ikä).
11. **Aidat**: vanhan puu-Kajaanin tonteille umpinainen kermanvalkoinen lauta-aita ja säleportti (Tapionkatu 2021),
    keltainen vaakalauta-aita valkoisin tolpin ja tolppahatuin (Generaattori 2014, Raatihuoneen piha 2014 muun ryhmän
    kuvassa).
12. **Puistopenkit ja kukka-astiat Kauppatorin–Anttilan puistikossa**: punaiseksi maalatut puupenkit
    putkijaloin ja pyöreät betoniset kukkaruukut petunioineen (Department_store_Anttila 2014).
13. **Kaupungintalon punainen sisäänkäyntikatos** kirjaimin KAUPUNGINTALO (2011 ja 2021).
14. **Kuvakeskus Hynnisen kulman kaarevat parvekkeet ja kaareva lasierkkeri** (Kauppakatu 17) — tunnistettavin
    yksittäinen funkisdetalji Kauppakadulla.
15. **Radio Kajauksen talon mustat takorautaparvekkeet** torin puoleisessa kulmassa ja 2. kerroksen tumma
    nauhaikkunavyö.

## Ristiriidat

1. **Kauppakadun puut Kirkkokadun ja Raatihuoneentorin välillä:** `puut.bin`issä on 20 laserpuuta (4–7,5 m)
   Kauppakadun keskilinjan 9 m sisällä välillä x −402…−459, z −722…−768 (esim. (−445, −768), (−402, −722)).
   Ne ovat kävelykadun istutuksia: 2009 talvikuvassa (Kauppakatu_Kajaani_20090116) Radio Kajauksen edessä on
   ohuita nuoria puita ja kadulla mustat lautasvalaisimet, eli puut tulivat 1998–2000 kävelyalueen mukana. Peli
   kuvaa vuosia 1990–97, jolloin Kauppakatu oli tässä ajokatu → poista nämä puut leivonnassa (kuten Kauppatorin
   puurivit hoidettiin käsin).
2. **580159369 (Raatihuoneentorin länsilaita, KS-talon lounaispuolella):** OSM sanoo 7-kerroksinen asuintalo,
   mutta laser 2020 on vain 4,2 m maasta → talo on rakennettu laserin jälkeen (työmaa 2020). Peli tekee siitä nyt
   1-kerroksisen. 90-luvulla paikalla oli jotain muuta: ota korkeus 2016/2011 laserista (`kajaani_puretut.py`) ja
   lisää uudistalo `DROP_BUILDINGS`iin. 2009 kuvan perusteella KS-talon vieressä seisoi 3-kerroksinen
   keltainen punakattoinen rappaustalo (kumman seinän takana, ks. kohta "KS-talon luoteisnaapuri").
3. **Bio Rex (2007)** on Commonsin mukaan 2000-luvun talo Raatihuoneentorin luoteispuolella; ehdokas 580159370
   (Pohjolankatu 35) on pelissä. Tarkistettava ja tarvittaessa pudotettava (ks. kohta Bio Rex).
4. **Kauppakatu 11:n kyltti:** pelissä punainen SEURAHUONE; 2014 ja 2021 kuvissa talossa on vihreä pystykyltti
   KAINUUN SANOMAT eikä Seurahuone-kylttiä. Jos SEURAHUONE perustuu vain talon alkuperäiseen käyttöön, harkitse
   kyltin vaihtoa tai lisäystä (90-luvun tilanne tarkistettava).
5. **Kaupungintalon kyltti:** pelissä laivastonsininen levy "KAJAANIN KAUPUNGINTALO"; kuvissa (2011, 2021) punainen
   katoksen otsa ja valkoiset kirjaimet "KAUPUNGINTALO".
6. **Kuvakeskus Hynnisen talo (37901307):** laser 6,7 m vs. kuvassa 5 kerrosta katujen varressa; pohja sisältää
   matalan pihaosan. BUILDING_LOOKS-kerrosluku 5 nostaa koko pohjan — pohjan jako tai pihaosan erotus olisi oikein.
7. **Kansanpirtin väri** on pelissä liian kylläinen keltaokra; 2025 kuvassa vaaleampi hiekan sävy (ks. kohta).
8. **Raatihuone (muun ryhmän kuva Raatihuone_Kajaani.jpg 2018, tarkistukseen):** pääjulkisivun keskellä on
   päätykolmio puoliympyräikkunoin; pelin `_build_raatihuone` tekee pelkän aumakaton ilman keskipäätyä. Kellotornin
   kupoli ja lyhdyn katto ovat tummanharmaata peltiä (pelin "musta" on lähellä), lyhty valkoinen pylväin.

## Ryhmän muut kuvat (lyhyesti)

- **Kainuun prikaatin portti** (The_gate_of_Kainuu_Brigade.JPG, 2014): portin vieressä nurmella **kolme vanhaa
  kenttätykkiä** isoin puupyörin (pyörät oranssinruskeat, putket oliivinvihreät), edessä luonnonkivimuuri ja
  pensasistutus, tummanharmaa-puupaneelinen vartiorakennus KAINUUN PRIKAATI -logolla (2000-luvun asu).
  Ehdotus `retki_varuskunta.gd`: tykit portin viereen, jos ne olivat paikalla 90-luvulla (tarkistettava; vartiorakennuksen
  nykyasua ei käytetä). Varmuus: matala (vuosi).
- **Ulkona kartta-alueelta tai ilman hyötyä keskustalle:** Petäisenniskan opaste ja Kaukokiidon/Teknologiapuiston
  liittymä (2014), Tornitien liittymä (2012), Imagon pääkonttori yöllä (2007), Teppanan vanha ostoskeskus (2014:
  betoniportaat ja punaruskeat puukäsijohteet, harmaa profiilipeltiotsa — 70-luvun lähiökeskus, sijainti
  tarkistamatta), Teppanan vanha talo, Hetteenmäen Sale ja Lehtikankaan S-market (2014, 2000-luvun liikeasut),
  Pyörteen tila (4 kuvaa: punamultainen lato luonnonkivijalalla), Hövelö (2009: punamullattu pitkä hirsitalo
  valkoisin kuistein ja vihreät puiset Adirondack-tuolit), Kainula, synnytyslaitos (2025), Hoikankankaan kerrostalo 8
  (2011, punatiili, valkoiset parvekkeet), Kesäniemen uimarannan hyppytorni (sininen teräsristikko), Itellisten
  logo, vanha hautausmaa, Otanmäki (Mainari-baari, vaunutehdas), Kajaanin pienoismalli ja moottorisahat
  (museoesineitä), Hesburgerin sisätila (2014), lumiset kevyen liikenteen väylät (panoramio 5).
