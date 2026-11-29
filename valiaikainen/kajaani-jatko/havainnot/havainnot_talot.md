# Commons-kuvat, ryhmä TALOT: havainnot ja ehdotukset (Kajaanin keskusta 90-luvulla)

Kuvat: `commons_kajaani/pieni/` (lista `lista_talot.txt`, 90 kuvaa). Talon tunnistus kartta.json:sta osoitteen/nimen
mukaan. Rakennusvuodet: Kajaanin kulttuuriympäristöselvitys 2017 (`scratchpad/dl/kake.txt`, jäljempänä KAKE) ja
fi.wikipedia Kajaani (`scratchpad/dl/wiki_Kajaani.txt`). Värit mitattu PIL:llä (mediaani aurinkoiselta, neutraalilta
seinäkohdalta), sRGB 0..1.

**Sääntö tässä tiedostossa (käyttäjän muutos): KUVA ENNEN LASERIA.** Kun kuva näyttää selvästi kerrosluvun tai
kattomuodon ja kuva vastaa 90-luvun tilaa, ehdotuksessa on `"levels"`, `"flat"` ja tarvittaessa `"hip": true`.
Huom. toteuttajalle: nykyinen `_build_buildings` ohittaa `levels`-avaimen laserilla (`if laser: levels = ...`) ja
`flat`-avaimen aina kun laser antaa kattotyypin, eikä `hip`-avainta lueta lainkaan. Jotta ehdotukset näkyvät, koodiin
tarvitaan: `lk.has("levels")` voittaa laserin kerrosluvun (laserin räystäs voi silti antaa seinän korkeuden), `lk.has("flat")`
voittaa `lroof`:n ja uusi `"hip"`-avain asettaa `hip = true` (`gable = true`).

Pelialue (grid): x −1280…844, z −1556…664 (talo leivotaan vain, jos kaikki kulmat ovat 6 m reunan sisällä).

### Kajaanin taidemuseo (entinen poliisitalo, Eino Pitkänen 1934), Linnankatu 14 (OSM 230941730)
- Kuvat: Kajaani_art_museum_2020-07-16.jpg (2020, aurinkoinen), Kajaani_Art_Museum_20210623.jpg (2021, pilvinen),
  Kajaanin_taidemuseo.jpg (2016, aurinkoinen syysilta, takapiha ja sisäänkäynti), Urhon_näyttely_Kajaani.jpg (2019, sisätila, ei hyötyä).
- Havainto: valkoinen sileä rappaus, funkis, tasakatto harmaalla peltireunalla (parapetti). Linnankadun puoleinen pitkä
  julkisivu on kaksikerroksinen korkein kerroksin (talon korkeus ~10 m): alhaalla pienet 2-ruutuiset ikkunat noin 1,5 m
  korkeudella, ylhäällä leveät 4-ruutuiset nauhamaiset ikkunat (valkoiset puitteet, vaalea lasi), niiden yllä umpinaista
  seinää. Tumma harmaa sokkelinauha (~0,6 m). Sisäänkäynti julkisivun koillispäässä (Raatihuoneen puolella):
  sisäänvedetty kehysportaali hiekanbeigestä kivestä (kapea pystyikkuna oven yllä), tumma puuovi, portaalin pielessä
  ruskea laatta "...MUSEO" vaalein kirjaimin ja talonnumero 14. Sisäänkäyntisiiven yläreunassa viiden pienen neliöikkunan
  rivi. Pihan puolella porrastuvat kuutiomaiset massat (takana kolmikerroksinen osa, pyöreä "laivaikkuna",
  kattotikkaat). Katolla lasikuutio-taideteos (2000-luvun, ei 90-luvulle).
- Mitattu: seinä Color(0.82, 0.82, 0.82) aurinkoisessa 2020 kuvassa (valkoinen, kamera alivalottaa), pilvisessä 0.77;
  sokkeli Color(0.29, 0.29, 0.31); portaali Color(0.82, 0.78, 0.71) auringossa / (0.71, 0.67, 0.62) pilvisessä.
- Ehdotus: `BUILDING_LOOKS` 230941730: `{"col": Color(0.92, 0.92, 0.9), "kind": PLASTER, "levels": 2, "win_levels": 2,
  "flat": true, "shop": false, "awn": -1}` (väri kuten muut valkoiset funkikset, Seurahuone 0.94). `FACADE_SIGNS`
  230941730: `[{"text": "KAJAANIN TAIDEMUSEO", "bg": Color(0.42, 0.3, 0.22), "fg": Color(0.95, 0.92, 0.84), "katu": "Linnankatu",
  "y": 2.4, "koko": 0.35, "font": 70}]` (pieni laatta oven pielessä, ei iso räystäskyltti). Jos portaalille on mekanismi:
  beige kehys Color(0.8, 0.76, 0.68) ovelle. Laser 9,9 m, lroof flat: sama kuin kuva.
- 90-luvulla: kyllä (poliisitalo 1934, taidemuseona KAKE:n mukaan 1985, fi.wikipedian mukaan museo toiminut 1993 alkaen;
  kyltti sopii 1993–97, julkisivu muuttumaton). Katon lasikuutio pois.
- Varmuus: korkea (ulkoasu), keski (kyltin teksti ja väri, laatta näkyy vain osin).

### Raatihuone (sivuhavainto taidemuseon kuvista), Linnankatu 14 (OSM 643058456, oma malli `_build_raatihuone`)
- Kuvat: Kajaani_art_museum_2020-07-16.jpg (2020, aurinkoinen; remontin aitaus edessä).
- Havainto: kellotornin runko on monikulmainen (kahdeksankulmainen) keltainen rumpu, jonka sivuilla valkopuitteiset
  6-ruutuiset ikkunat (ei kellotaulua tällä puolella); päällä tummanharmaa kellomainen kupoli (ei musta), sen päällä
  valkoinen avoin pylväslyhty ja pieni tummanharmaa huippukupoli, nuppi ja tuuliviiri. Päärakennuksen aumakatto
  tummanharmaa konesaumattu pelti, ikkunoissa valkoiset vuoratut kehykset ja pienet päätylistat.
- Mitattu: kupoli ja katto (auringossa) Color(0.27, 0.29, 0.35).
- Ehdotus: `_build_raatihuone`: kupolin ja kellokaton väri Color(0.08, 0.08, 0.09) -> Color(0.3, 0.31, 0.34);
  kupolin ja huippukupolin väliin valkoinen avoin lyhty (6–8 ohutta valkoista pylvästä r 0.05, korkeus 0.7, valkoinen
  kehä yllä ja alla, säde ~0.65) nykyisen mustan `cyl(0.6, 1.0, 0.8)`:n tilalle; tornirunko 8-kulmaiseksi (cyl 8 sivua)
  ja ikkuna jokaiselle pääilmansuunnalle. Kuulunee maamerkit-ryhmään: tarkista päällekkäisyys.
- 90-luvulla: kyllä (Engel 1831, muuttumaton).
- Varmuus: keski (vain yksi kuva, torni pieni kuvassa).

### Kainuun museo (1931), Asemakatu 4 (OSM 516817389; takana matala 643094590)
- Kuvat: Kainuun_museo.jpg (2017, pilvinen, keväällä), Kainuun_Museo.jpg ja Kainuun_Museo_(2).jpg (2020, aurinkoinen,
  julkisivu varjossa/vastavalossa), Kainuun_Museo_260523.jpg (2023, aurinkoinen), Kainuu_Museum_Asemakatu_4_Kajaani_20250409.jpg
  (2025, aurinkoinen). KainuunMuseo_Rauniolinna_ja_kaupunki.jpg ja KainuunMuseo_Tervahauta.jpg (2020) ovat näyttelyn
  pienoismalleja sisältä (ei talon ulkoasuun).
- Havainto: kaksikerroksinen (korkeat kerrokset) rapattu klassistinen-funkis talo, hiekanbeige / vaalea harmaanbeige
  rappaus, tummempi ruskeanharmaa sokkeli pienine kellari-ikkunoineen, matala aumakatto vaaleanharmaata
  konesaumapeltiä. Yläkerrassa tiheä rivi kapeita korkeita ikkunoita (lyhyellä julkisivulla 9), alakerrassa harvemmat
  leveämmät ikkunat, kaikissa tummanruskeat puitteet ja rappauskehyksettömät aukot, kerrosten välissä ohut vaakalista.
  Lyhyen (eteläisen, Pohjolankadun puoleisen) julkisivun keskellä ulkoneva sisäänkäyntikuisti: matala harjakatto ja
  klassinen päätykolmio (tympanon), nurkissa pilasterit, friisissä kohokirjaimet KAINUUN MUSEO tummanruskeina suoraan
  rappauksessa (ei laattaa), tummanruskea peiliovi (2017 ja 2020; 2023 alkaen uusi oranssi tammiovi). Edessä matala
  aita: harmaat puupaalut ja metalliputkikaiteet, pihalla vanha ankkuri. Pitkä sivu (Asemakadun puoli) jatkuu samalla
  ikkunarytmillä pohjoiseen.
- Mitattu: seinä 2017 pilvinen Color(0.71, 0.64, 0.54), 2023 aurinko Color(0.68, 0.65, 0.58), 2025 aurinko
  Color(0.73, 0.69, 0.65); sokkeli Color(0.47, 0.40, 0.32) (2017) / (0.40, 0.37, 0.31) (2023); puitteet ja ovi
  Color(0.20, 0.16, 0.17).
- Ehdotus: `BUILDING_LOOKS` 516817389: `{"col": Color(0.76, 0.69, 0.58), "kind": PLASTER, "levels": 2, "win_levels": 2,
  "flat": false, "hip": true, "shop": false, "awn": -1}` (kuva voittaa: laser antaa 3 kerrosta ja satulakaton, kuvassa
  2 kerrosta ja aumakatto). Kyltti `SIGNS` -> `FACADE_SIGNS` 516817389: `[{"text": "KAINUUN MUSEO", "bg": Color(0.76, 0.69, 0.58),
  "fg": Color(0.22, 0.17, 0.13), "katu": "Pohjolankatu", "y": 3.3, "koko": 0.45, "font": 90}]` (laatta seinän värisenä
  kuten leipomossa, koska kirjaimet ovat suoraan rappauksessa; nykyinen tummanruskea laatta vaaleilla kirjaimilla on
  väärin päin). Uusi esine: sisäänkäyntikuisti Pohjolankadun julkisivun keskelle: 4,5 m leveä, 1,3 m ulkoneva, 3,8 m
  korkea beige laatikko, nurkissa 0,35 m pilasterit, päällä matala harjakatto (harja kohtisuoraan seinää vasten,
  vaaleanharmaa pelti Color(0.7, 0.72, 0.74)) ja päätykolmio reunalistoineen; tummanruskea pariovi Color(0.25, 0.17, 0.13).
- 90-luvulla: kyllä (1931, ulkoasu muuttumaton; ovi 90-luvulla tummanruskea).
- Varmuus: korkea.

### Sissilinna (suojeluskuntatalo 1925, myöh. teatterin pieni näyttämö), Asemakatu 6 (OSM 643094591)
- Kuvat: KajaaniSissilinna.jpg (2011, aurinkoinen mutta sinertävä, heikko laatu), Sissilinna_Asemakatu_6_Kajaani_20250409_01..03.jpg
  (2025, _01 aurinkoinen, _02 ja _03 pilvinen; talo korjattu 2020-luvulla).
- Havainto: puutalo, vaakaponttilaudoitus vaalean kermankeltaisena, valkoiset nurkkalaudat ja leveät
  pilasterilaudat (lisenat) julkisivun jakona, valkoiset ikkunanpuitteet ja -vuoret 2011 (2025 tummanpunaiset puitteet),
  korkeat kaksijakoiset ikkunat, harmaa betonisokkeli pienine kellariaukkoineen. Massa: kaksikerroksinen päärakennus
  aumakatolla (Asemakadun varressa, tiheä ikkunarivi, pitkä sivu ~40 m) ja eteläpäässä yksikerroksinen salisiipi omalla
  aumakatollaan. Sisäänkäynneillä pienet aumakattoiset katokset pylväillä, porttina kaksi harmaata kivipilaria.
  Kattopelti 2011 vaaleanharmaa (sinertävä) konesaumapelti, 2025 musta; 2025 katolla isot mustat ilmanvaihtohormit (uusia).
- Mitattu: seinä 2025 auringossa Color(0.90, 0.84, 0.73), 2025 pilvisessä Color(0.73, 0.62, 0.50); 2011 varjossa
  Color(0.64, 0.62, 0.58) (sinertävä kuva: 2011 sävy oli vaaleampi ja viileämpi keltainen kuin 2025); sokkeli
  Color(0.25, 0.24, 0.26) (2011 varjo).
- Ehdotus: `BUILDING_LOOKS` 643094591: `{"col": Color(0.88, 0.83, 0.66), "kind": WOOD, "levels": 2, "win_levels": 2,
  "flat": false, "hip": true, "shop": false, "awn": -1}` (kuva: aumakatot, laser antaa satulan). Katto: katot.json antaa
  korjauksen jälkeisen tumman sinimustan Color(0.14, 0.20, 0.32); 90-luvulla vaaleanharmaa pelti, esim.
  Color(0.5, 0.52, 0.55), jos katolle tulee ohitusavain. Puitteet valkoiset (ei 2025 punaisia). Valinnainen: sisäänkäynnin
  aumakattoinen katos kahdella pylväällä ja kaksi harmaata kivipilaria porttina Asemakadun/Koulukadun kulmaan. Ei kylttiä
  (90-luvun käyttäjää ei varmistettu).
- 90-luvulla: kyllä (1925; 2025 värit, mustat hormit ja katto ovat korjauksen jälkeisiä, käytä 2011 asua).
- Varmuus: keski (väri: 2011 kuva heikko).

### Kajaanin seminaarin päärakennus (1930), Seminaarinkatu 2 (OSM 643050656, type school)
- Kuvat: Kajaanin_seminaari_päärakennus_20210421_01..03.jpg (2021 huhtikuu, aurinkoinen; julkisivu osin varjossa),
  Kajaanin_seminaari_päärakennus_20210623.jpg (2021 kesäkuu, pilvinen, takakulma ja salisiipi),
  Kajaanin_yliopistokeskuksen_opettajankoulutusyksikön_päärakennus.JPG (2007, pilvinen), Old_main_building_of_University_campus_in_Kajaani.JPG
  (2014, aurinkoinen), Seminaarialue_ja_päärakennus_yöllä.jpg (2021, yö).
- Havainto: kolmikerroksinen klassistinen kivitalo, pitkä symmetrinen julkisivu (kolmannen ja toisen kerroksen
  ikkunat suorakaiteisia, valkopuitteisia 6-ruutuisia, ~15 akselia), lämmin luonnonvalkoinen / kerma rappaus.
  Pohjakerroksen ikkunat kaarevia, kaaren ympärillä lohenpunainen rappauskehys ja valkoinen otsalista/avainkivi
  jokaisen yllä. Pohjakerroksen alla leveä lohenpunainen sokkelivyö valkoisen vaakalistan alla, alimpana punertavan
  harmaa graniittisokkeli. Pääovi keskellä: kaksi valkoista pyöreää pylvästä kantavat palkiston (friisissä
  PÄÄRAKENNUS), kaari-ikkunallinen tumma puupariovi lohenpunaisessa kaarikehyksessä, graniittiportaat, toisen kerroksen
  keski-ikkunassa vaalea kehys ja sen yllä seminaarin vaakuna. Matala aumakatto vaaleaa konesaumapeltiä, etulappeella
  4 pientä kaarevaa (lunette-) kattoikkunaa, harjalla tasainen osa ja takana kattolyhty (iv-konehuone). Taka-/sivusiivessä
  (juhlasali) lohenpunaiset pystypilasterit ja korkeat ikkunaryhmät. Edessä koivukujainen puisto, soratie ja nurmikentät.
- Mitattu: seinä pilvisessä (2021-06) Color(0.75, 0.71, 0.67), auringossa (2021-04, ovi) Color(0.69, 0.68, 0.69) kun
  valkoinen vaakalista samassa kuvassa 0.87: seinä on lähes valkoinen lämmin kerma. Lohenpunainen vyö pilvisessä
  Color(0.67, 0.49, 0.41), auringossa Color(0.47, 0.33, 0.33) (valkoisen suhteen ~0.6, 0.43, 0.43); graniittisokkeli
  Color(0.53, 0.49, 0.45).
- Ehdotus: `BUILDING_LOOKS` 643050656: `{"col": Color(0.9, 0.86, 0.8), "kind": PLASTER, "levels": 3, "win_levels": 3,
  "flat": false, "hip": true, "shop": false, "awn": -1}` (kuva: 3 kerrosta ja loiva aumakatto; laser antaa 16 m tasakaton,
  josta peli laskisi 5 kerrosta). Huom: pohja on 20-kulmainen (T/L), joten nykyinen koodi tekee siitä tasakaton
  (`rect_ok` epätosi): aumakatto vaatii joko pääsiiven erottamisen omaksi suorakaiteekseen tai kattoa ei muuteta.
  Uudet yksityiskohdat (valinnainen, iso näkyvä vaikutus): lohenpunainen sokkelivyö Color(0.78, 0.56, 0.48) koko
  kehälle 0,6–1,6 m korkeudelle (kapea `_prism`-nauha seinän ulkopuolelle), pohjakerroksen ikkunoille kaari ja
  lohenpunainen kehys, pääovelle kahden valkoisen pylvään (r 0,3 m, 3,5 m) portiikki ja palkisto. PÄÄRAKENNUS-teksti
  näkyy friisissä jo 2007 ja 2014 kuvissa (sama asu kuin 2021); 90-luvusta ei ole varmuutta, joten kyltti on valinnainen:
  `FACADE_SIGNS` 643050656 `[{"text": "PÄÄRAKENNUS", "bg": Color(0.95, 0.94, 0.9), "fg": Color(0.12, 0.12, 0.14),
  "y": 3.6, "koko": 0.3, "font": 60}]`.
- 90-luvulla: kyllä (päärakennus 1930, seminaarialue RKY; asu sama 2007, 2014 ja 2021). Vuoden 2021 Kaupunginteatterin
  "Seminaarin näyttämö" -banderolli ja katon iv-konehuone eivät kuulu 90-luvulle.
- Varmuus: korkea (muoto ja värit), keski (tarkka seinäsävy).

### Kajaanin lyseo (1924, laajennus 1969), Väinämöisenkatu 6 / OSM-osoite Urho Kekkosen katu 1 (OSM 1058190719, type school)
- Kuvat: Kajaani_Lyceum_1_(Koulukatu).jpg ja Kajaani_Lyceum_2_(Väinämöisenkatu).jpg (2025 talvi, aurinkoinen),
  Lyseo_Väinämöisenkatu_6_Kajaani_20250109_01..04.jpg (2025-01-09, aurinkoinen). Kaikki peruskorjauksen jälkeen.
- Havainto: 1920-luvun klassismia. Väinämöisenkadun puolella kaksi kolmikerroksista kuutiomaista päätysiipeä
  (aumakatot, leveät räystäät) ja niiden välissä keskiosa, jonka kadunpuoleisessa päädyssä klassinen päätykolmio
  valkoisin reunalistoin, puolipyöreä (lunette-) ikkuna kolmiossa ja kolmiosainen ikkunaryhmä, alhaalla pääovi
  tummalla lippakatoksella. Rappaus vaalea voinkeltainen, kaikilla nurkilla leveät valkoiset rustikoidut (vaakaurin)
  nurkkapilasterit, valkoiset ikkunanpuitteet (2-jakoiset, ylhäällä välipuitteet) ja valkoiset ikkunapellit/listat,
  matala harmaa graniittisokkeli kellari-ikkunoin. Koulukadun puolella pitkä (~18 ikkuna-akselia) julkisivu, jossa
  neljä ikkunariviä tasaisesti, molemmissa päissä valkoiset rustikoidut nurkat. Katot tummanharmaata/mustaa
  konesaumapeltiä, harjoilla 2020-luvun mustat iv-konehuoneet (uusia). Vasemmalla moderni lasiseinäinen
  lisärakennus (uusi, ei osa vanhaa koulua).
- Mitattu: seinä auringossa Color(0.88, 0.83, 0.73) (sivuseinä), toisella seinällä Color(0.73, 0.70, 0.62);
  valkoisen pilasterin suhteen tasapainotettuna Color(0.91, 0.86, 0.74).
- Ehdotus: `BUILDING_LOOKS` 1058190719: `{"col": Color(0.9, 0.85, 0.7), "kind": PLASTER, "levels": 4, "win_levels": 4,
  "shop": false, "awn": -1}` (kuva: 3 kerrosta + korotettu kellarikerros = 4 ikkunariviä; laser 14,7 m antaisi 5).
  Kattoa ei muuteta pohjan monimutkaisuuden takia (16-kulmainen H/U-pohja); jos pääsiivet erotetaan, niille `"hip": true`.
  Uusi yksityiskohta: valkoiset nurkkapilasterit (0,8 m leveä, 0,1 m ulkoneva valkoinen pystylaatta Color(0.93, 0.93, 0.92)
  jokaiseen ulkonurkkaan koko seinän korkeudelle) — sama mekanismi kävisi myös Sissilinnalle ja seminaarin salisiivelle.
  Katon iv-laatikoita ei 90-luvulle.
- 90-luvulla: kyllä (1924/1969). Epävarma: julkisivun väri ja kattopellin väri ennen 2020-luvun peruskorjausta (kuvat vain
  korjauksen jälkeen); muoto, pilasterit ja ikkunajako ovat alkuperäiset.
- Varmuus: keski.

### Kansanlähetyksen rukoushuone "Lähetyskoti" (1920), Sammonkatu 5 (OSM 532271490, place_of_worship)
- Kuvat: Lähetyskoti_Sammonkatu_5_Kajaani_20210623_01..03.jpg (2021 kesä, aurinkoinen).
- Havainto: yksikerroksinen korkea puinen salirakennus, satulakatto, pääty Sammonkadulle. Vaakaponttilaudoitus
  vaalean aprikoosinkeltainen, pitkillä sivuilla seinää jakavat saman väriset pilasterilaudat, nurkissa valkoiset
  nurkkalaudat ja valkoiset räystäslaudat. Ikkunat korkeita kaari-ikkunoita (pitkällä sivulla 6–7), kehykset ja
  vuoraukset tummanpunaiset (häränveri), ruudut valkoiset; päädyn yläosassa pieni suorakaideikkuna punaisin kehyksin.
  Päädyn keskellä sisäänkäyntikuisti: kaksi valkoista pyöreää pylvästä, matala päätykolmio punaisella räystäällä,
  friisissä vaalealla laudalla tummat kohokirjaimet KANSANLÄHETYS, pieni valkoinen risti kuistin harjalla ja iso
  valkoinen risti päädyn huipulla, punaruskeat paneloidut pariovet ja puuportaat. Katto haalistunut punainen
  konesaumapelti, kaksi punatiilistä savupiippua pitkän sivun harjalla.
- Mitattu (aurinko): seinä Color(0.84, 0.75, 0.65) (pääty) / Color(0.93, 0.85, 0.73) (sivu); ikkunakehys
  Color(0.62, 0.37, 0.32); katto Color(0.75, 0.51, 0.51) auringossa (haalistunut punainen); ovi Color(0.20, 0.13, 0.13) varjossa.
- Ehdotus: `BUILDING_LOOKS` 532271490: `{"col": Color(0.9, 0.8, 0.66), "kind": WOOD, "levels": 1, "win_levels": 1,
  "flat": false, "shop": false, "awn": -1}` (kuva: yksi korkea salikerros; laser 6,9 m antaisi 2 kerrosta). Ikkunat
  korkeiksi (kerroksen korkeus ~5 m: ikkuna ~1,0 × 2,6 m) ja kehykset tummanpunaisiksi Color(0.55, 0.24, 0.2), jos
  talokohtainen puiteväri on mahdollinen. Katto: katot.json antaa Color(0.90, 0.78, 0.71) (lähes beige), joka on liian
  vaalea; kuvassa selvä haalistunut punainen, esim. Color(0.62, 0.33, 0.31). `FACADE_SIGNS` 532271490:
  `[{"text": "KANSANLÄHETYS", "bg": Color(0.88, 0.82, 0.68), "fg": Color(0.35, 0.32, 0.28), "katu": "Sammonkatu", "y": 3.0,
  "koko": 0.35, "font": 70}]`. Uudet esineet: valkoinen risti päädyn huipulle (pysty 1,4 m, vaaka 0,8 m, 0,12 m
  paksu) ja pylväskuisti (2 valkoista pylvästä r 0,2 m, 2,8 m, päätykolmio).
- 90-luvulla: kyllä (1920, kansanlähetyksen käytössä; kyltin kirjaimet vanhaa tyyliä, ikää ei varmistettu).
- Varmuus: korkea (muoto, värit), keski (kyltti 90-luvulla).

### Koskikara (Eino Pitkänen 1940, Kajaani Oy), Brahenkatu 5 (OSM 243278927, type mansion)
- Kuvat: Kajaani_Koskikara.jpg (2016 syksy, aurinkoinen), Koskikara_-_Ravintola_Sirius.jpg (2007, pilvinen),
  Koskikara_Kajaani_20210421.jpg (2021 kevät, aurinkoinen).
- Havainto: funkis, kaikki katot tasakattoja tummalla peltireunalla. Kaksi massaa: kaksikerroksinen päämassa
  (~8 m) ja yksikerroksinen siipi, jonka katolla kattoterassi; terassin kaiteena ruskeat puukehykset ja
  kellertävät/pronssinväriset lasilevyt. Seinät karkeaa roiskerappausta, vaalean harmaanbeige vihertävällä sävyllä.
  Ikkunat pieniä, puitteet ruskeaa puuta, siivessä tasainen rivi, päämassan päädyssä pystyikkunat. Sisäänkäynnin
  edessä laaja tasakattoinen katos ruskeilla pyöreillä puupylväillä, ruskea puupariovi kivikehyksessä ja katoksen
  yllä korkea lasitaideikkuna (lintu- ja kalakuvioinen etsattu lasi), tiilipiippu valkoisella rappauksella.
  Edessä soraympyrä, nurmi ja kivireunainen allas/kukkapenkki, lipputanko, pihapollarivalaisimet. Rinne joelle
  (Ämmäkoski) talon takana.
- Mitattu: seinä auringossa Color(0.80, 0.80, 0.73) (2021) / Color(0.83, 0.80, 0.75) (2016); terassilasit
  Color(0.60, 0.58, 0.43); Sirius-kyltti Color(0.67, 0.47, 0.39) (2016, ei 90-luvulle).
- Ehdotus: `BUILDING_LOOKS` 243278927: `{"col": Color(0.8, 0.79, 0.72), "kind": PLASTER, "levels": 2, "win_levels": 2,
  "flat": true, "shop": false, "awn": -1}` (kuva: tasakatot; laser antaa satulakaton, mutta 13-kulmainen pohja
  litistetään koodissa jo nyt). Uusi esine (valinnainen): sisäänkäyntikatos 10 × 3 m tasakatto 3 m korkeudella
  tummanharmaalla reunalla Color(0.25, 0.24, 0.22), 4–5 ruskeaa puupylvästä r 0,12 Color(0.45, 0.28, 0.18). Ei kylttiä:
  Ravintola Sirius on 2000-luvulta (2007 kuva), 90-luvun käyttö (Kajaani Oy:n edustustila?) ei varmistunut.
- 90-luvulla: kyllä (1940, RKY; terassin lasikaiteen ikä epävarma).
- Varmuus: korkea (väri ja muoto), matala (90-luvun käyttö).

### Ämmäkosken voimalaitos (1917/1941), Kalkkisillantie 2, linnan vieressä (OSM 828152690)
- Kuvat: Ämmäkoski_power_plant.JPG (2009, pilvinen, alavirran puoli), Ämmäkoski_power_plant_1..3.jpg (2020, puolipilvinen),
  Ämmäkoski_power_plant_Kajaani_20210421_01..02.jpg (2021 kevät, aurinkoinen, ylävirran puoli),
  Ämmäkoski_power_plant_Kajaani_20210623.jpg (2021 kesä, pilvinen).
- Havainto: klassistis-funktionalistinen konehallirakennus, porrastetut kuutiomaiset massat ja tasakatot, sileä
  hiekanbeige/okrankeltainen rappaus. Alavirran puolella (kosken alla) korkea konesali, jonka alaosa ja koko
  kosken puoleinen pääty on harmaata graniittilohkoverhousta (sama kivi kuin padon muuri), graniittikentässä viisi
  korkeaa kapeaa pystyikkunanauhaa; yläosassa rivi pieniä neliöikkunoita, päädyssä iso pyöreä ikkuna ristikkäisin
  puittein ja kolme kapeaa kaari-ikkunaa, matalassa sivuosassa rivi pyöreitä "laivaikkunoita". Talon edessä alavirtaan
  kivinen padon muuri (graniittilohkot) ja kalliopohjainen kuiva koskiuoma. Ylävirran puolella konesalin päädyssä
  graniittiverhottu syvennys ja matala siipi pyöreine ikkunoineen; padon päällä mustat teräksiset luukkujen
  nostokehikot (pystypalkit, vaakapalkki ja hammaspyörät/kampipyörät), valkoiset putkikaiteet kulkusillalla ja
  katolla teräsristikkoinen sähköaseman portaali. Ylävirran seinässä sininen K-V-tunnus (ajoitus tuntematon).
- Mitattu: rappaus auringossa Color(0.86, 0.81, 0.71) (2021), pilvisessä Color(0.65, 0.60, 0.48) (2009);
  graniittiverhous Color(0.41, 0.41, 0.41) (aurinko) / Color(0.38, 0.38, 0.34) (pilvi).
- Ehdotus: `BUILDING_LOOKS` 828152690: `{"col": Color(0.85, 0.79, 0.64), "kind": PLASTER, "flat": true, "levels": 3,
  "win_levels": 1, "shop": false, "awn": -1}` (tasakatto kuten laser; ikkunoiksi vain yläosan pieni rivi). Parempi:
  oma malli kuten Raatihuone (`_build_ammakoski`): (1) konesali 15 m korkea beige laatikko, alavirran julkisivun alaosa
  6 m ja kosken puoleinen pääty graniittiharmaa Color(0.42, 0.42, 0.4) `BRICK`/kivi-tekstuurilla, viisi 0,5 × 6 m
  tummaa pystyikkunaa graniitissa; (2) pyöreä ikkuna (cyl, r 1,0) ja kolme kaari-ikkunaa päädyn yläosaan; (3) matala
  siipi 5 pyöreällä ikkunalla r 0,35; (4) ylävirran puolelle padon päälle 3 mustaa nostokehikkoa Color(0.12, 0.12, 0.13):
  kaksi pystypalkkia 0,25 m, 5 m korkea, vaakapalkki päällä, 3–4 kampipyörää (torus r 0,35) palkin päällä,
  ja valkoinen putkikaide kulkusillalle; (5) graniittinen padon muuri talosta koskelle. Sininen K-V-tunnus pois (ikä
  tuntematon).
- 90-luvulla: kyllä (1917, laajennus 1941, RKY).
- Varmuus: korkea (muoto, värit), keski (tunnuksen ikä).

### Koivukosken voimalaitos (1943), Brahenkatu 1a (OSM 116907604)
- Kuvat: Koivukoski_power_plant.JPG (2009, pilvinen, talo rakennustelineissä ja muovissa), Καγιάανι_-_Υδροηλεκτρικός_σταθμός_στο_κέντρο_της_πόλης_-_panoramio.jpg
  (2010, aurinkoinen, kaukaa), Koivukoski_power_plant_on_a_winter_morning.jpg (2014, auringonnousu, vastavalo).
- Havainto: funkis-konesali, tasakatto, vaalea kermanvalkoinen / vaaleanharmaa rappaus (ei Ämmäkosken keltaista: 2009
  samana päivänä pilvisessä 0.63, 0.63, 0.57 vs. Ämmäkoski 0.65, 0.60, 0.48). Joelle päin julkisivussa kaksi
  ikkunariviä: ylhäällä ~10 pientä neliöikkunaa, alhaalla ~10 korkeaa kapeaa pystyikkunaa (tummat), välissä yksi tumma
  vaakasuora aukko; talon vieressä betoninen patorakenne luukkuineen (betonipilarit, luukkujen suojakatokset).
  2009 korjauksessa (rakennustelineet); näkyvä kohta jo silloin kermanvalkoinen. Rannassa sorapolku, nurmi ja penkit
  (Koivukosken puisto), voimalinjan ristikkopylväs.
- Mitattu: Color(0.63, 0.63, 0.57) pilvisessä 2009 (paljas osa telineiden välissä).
- Ehdotus: `BUILDING_LOOKS` 116907604: `{"col": Color(0.88, 0.87, 0.8), "kind": PLASTER, "flat": true, "levels": 2,
  "win_levels": 2, "shop": false, "awn": -1}` (kuva: tasakatto; laser antaa satulan 5 m nousulla, joka on luultavasti
  katon laitteita tai viereistä patoa). Padolle valinnainen: 3–4 betonipilaria Color(0.6, 0.6, 0.58) ja niiden päällä
  matalat harmaat luukkukopit.
- 90-luvulla: kyllä (1943, RKY). Väri ennen 2009 korjausta epävarma.
- Varmuus: keski (kuvat kaukaa tai telineissä).

### Lussitupa (sulunvartijan mökki 1880, siirretty ja kunnostettu 1985), Ämmäkosken pohjoisranta (OSM 173780333)
- Kuvat: Lussitupa.JPG (2009 kesä, pilvinen), Lussitupa_Kajaani_20210421_01.jpg ja _03.jpg (2021 kevät, aurinkoinen).
- Havainto: pieni yksikerroksinen hirsi-/puutalo (~10 × 5 m) graniittilohkosokkelilla, satulakatto (kohtalainen
  kaltevuus, leveät räystäät), musta konesaumattu pelti, punatiilinen piippu harjalla. Vaakaponttilaudoitus,
  pitkällä sivulla kolme 6-ruutuista ikkunaa ja yksi pystylaudoituksen jako (pilasterilauta), koristeelliset
  ikkunalistat (kruunut), räystään alla sahatut koristekonsolit ja pitsimäinen räystäslauta, päädyssä pystylaudoitus,
  ristikkoikkuna ja sahattu koristevyö. Toisessa päässä pieni katettu kuisti valkoisin pinnakaitein ja portain.
  2009: haalistunut vaaleanharmaa maali (hilseilee), ikkunalistat ja nurkkalaudat siniharmaat; 2021: uudelleen
  maalattu, seinä vaaleanharmaa/valkoinen, listat vaalean salvianvihreät. Seinässä pieni messinkilaatta.
  Edessä alhaalla joki/kanava ja harmaa puinen kelluva laituri, rinteessä sorapolku ja puinen johdeaita.
- Mitattu: seinä 2021 aurinko Color(0.88, 0.89, 0.89), 2009 pilvi Color(0.76, 0.76, 0.75); listat 2021 Color(0.81, 0.86, 0.82),
  2009 Color(0.65, 0.70, 0.73); katto Color(0.25, 0.25, 0.27) (musta pelti auringossa).
- Ehdotus: `BUILDING_LOOKS` 173780333: `{"col": Color(0.84, 0.85, 0.84), "kind": WOOD, "levels": 1, "win_levels": 1,
  "flat": false, "shop": false, "awn": -1}` (kuva: satulakatto; laser antaa tasakaton, luultavasti liian pieni pohja tai
  puiden peitto; harja pitkän sivun suuntaan). Listat siniharmaiksi Color(0.6, 0.66, 0.7) (2009 asu lähempänä 90-lukua
  kuin 2021 vihreä), jos talokohtainen puiteväri on mahdollinen. Katto katot.json:ssa Color(0.06, 0.07, 0.10) on oikein
  (musta). Sokkeli graniittilohko Color(0.6, 0.58, 0.55).
- 90-luvulla: kyllä (KAKE B6: "tervakanava, möljät ja sulunvartijan mökki 1880/1985").
- Varmuus: korkea.

### Tervakanava (1846/1880, rakennettu uudelleen 1985) ja sulku, Ämmäkosken pohjoisranta (OSM-viiva 116908396 waterway=canal, ei pelissä)
- Kuvat: Kajaani_tar_boat_canal.JPG ja Kajaani_tar_boat_canal_2.JPG (2009, pilvinen), Ämmäkoski_tar_canal_01..03.jpg
  (2020, aurinkoinen), Tar_boat_in_Kajaani.JPG (2009, tervavene laiturissa linnan edessä).
- Havainto: noin 100 m pitkä (OSM (−367, −1112) -> (−457, −1149)), vain ~3 m leveä kanava, jonka pystysuorat seinät ovat
  harmaata lohkottua graniittia (2–3 m korkeat, sammaloituneet), vesi tummaa; yläpäässä puinen sulkukammio:
  tummaksi harmaantuneet lankkuseinät, puiset sulkuportit ja niiden päällä paksut tummat puiset vipupuomit,
  harmaa valurautainen hammastanko-vintturi (kampivivut, ketju) puomin päällä, kammion molemmin puolin
  lankkukulkusilta ja valkoiset puukaiteet (2009), 2020 yläpäässä myös mustat teräskaiteet. Kanavan vieressä
  sorapolku, toisella puolella louhekiviverhottu rinne ja harmaa putkikaide tien varressa. Taustalla linnan rauniot,
  vanha Linnansilta kivipilareineen ja Ämmäkosken padon mustat luukkukehikot. Linnan edessä harmaa kelluva
  puulaituri, jossa pitkä kapea musta tervavene täynnä tervatynnyreitä.
- Ehdotus: uusi rakenne (ei ole pelissä; kajaani.py leipoo vain vesialueet, ei `waterway=canal`-viivoja):
  OSM-viivan mukaan 3 m leveä kaivanto maastoon, vedenpinta 2 m maan alla, seinät graniittilohkoa Color(0.5, 0.5, 0.48)
  (B.box-ladonta), yläpään sulkukammio 15 m: tummat lankkuseinät Color(0.28, 0.26, 0.23), kaksi porttia vipupuomeineen
  (puomi 0,4 × 0,4 × 5 m) ja harmaa vintturi Color(0.6, 0.62, 0.62), kulkusilta ja valkoiset puukaiteet
  Color(0.92, 0.92, 0.9). Kävelijälle kaide ja törmäys, ettei pudota kanavaan. Myös OSM:n padot (Ämmäkoski
  116908395 ja alue 827706269, Koivukoski 116914790) puuttuvat: harmaa betoni-/graniittikansi ja luukkukehikot (ks.
  Ämmäkoski). Tervavene ja tynnyrit linnan laiturille vain, jos 90-luvun käyttö varmistuu (retki_kajaani.gd:ssä on jo
  tervavene: mallia voi käyttää).
- 90-luvulla: kyllä kanava ja sulku (uudelleen rakennettu 1985); mustat teräskaiteet 2020 ja tervaveneen näyttely
  epävarmoja.
- Varmuus: korkea (rakenne), keski (mitat arvioitu kuvista).

### Karolineburgin kartano (1836, myöh. kartanohotelli), Karoliinantie 8 (OSM 828268026; pihapiirin muut talot 828268030–828268034)
- Kuvat: Karolineburg.jpg ja Karolineburg_ja_puutarha.jpg (2019, drooni-ilmakuvat, pilvinen), Karolineburg_Manor_House_in_Kajaani.JPG
  (2014, aurinkoinen, pihan puoli), Karolineburg_Manor_Kajaani_20210421_01..03.jpg (2021 kevät, aurinkoinen, puutarhan puoli).
- Havainto: kaksikerroksinen puinen kartano, lämmin okrankeltainen vaakalaudoitus, valkoiset nurkkalaudat, vaakalistat
  ja ikkunanpuitteet, ikkunoissa uusrenessanssin valkoiset koristekehykset ja päätykolmiot (alakerrassa
  kolmiopäädyt, yläkerrassa suorat otsalistat). Aumakatto tummanharmaata peltiä, lappeilla pieniä satulakattoisia
  kattolyhtyjä (frontoneja), useita rapattuja piippuja. Puutarhan puolella keskellä kaksikerroksinen valkoinen
  avokuisti (verantta) parvekkeineen ja pitsimäisine kaiteineen, sen edessä leveät puuportaat. Talon edessä
  terassi, jota kiertää valkoinen ristikkokaide (säleikkö), ja sen alla 1,5 m korkea luonnonkivinen tukimuuri
  (harmaa graniitti) ja kiviportaat. Puutarha: nurmikentät, risteävät sorakäytävät, kaksi pyöreää kukkapenkkiä,
  isoja kuusia ja pihlajia, pallovalaisimet (kolme valkoista palloa mustassa pylväässä). Pihan puolella soraympyrä,
  pyöreä istutus ja 4 lipputankoa; yksikerroksinen okrankeltainen pytinki vaaleanharmaalla peltiaumakatolla ja kahdella
  päätykuistilla, päärakennuksen pihasivulla lasikuistit.
- Mitattu (2021 aurinko): seinä Color(0.91, 0.78, 0.58) / Color(0.92, 0.74, 0.46) (valkoinen lista samassa kuvassa 0.86–0.88),
  tukimuuri Color(0.55, 0.50, 0.47).
- Ehdotus: `BUILDING_LOOKS` 828268026: `{"col": Color(0.9, 0.75, 0.5), "kind": WOOD, "levels": 2, "win_levels": 2,
  "shop": false, "awn": -1}`; pihan pytingeille (828268030–34, jos puurakennuksia) sama okra `{"col": Color(0.9, 0.75, 0.5),
  "kind": WOOD, "levels": 1}`. Katto (aumakatto) ei toteudu 18-kulmaisella pohjalla; jos pääsiipi erotetaan:
  `"hip": true`. Uudet esineet (näkyvä vaikutus puistossa): luonnonkivinen tukimuuri (1,5 m) ja valkoinen ristikkokaide
  talon puutarhasivulle, kaksikerroksinen valkoinen kuisti portaineen keskelle, pallovalaisimet (3 valkoista palloa r 0,2
  mustan pylvään päässä) käytävien varteen. K-kirjaimiset kukkapenkit 2019 ovat hotellin tunnus (ei varmasti 90-luvulla).
- 90-luvulla: kyllä (1836, RKY). Kartanohotelli-käytön alkuvuosi ei selvinnyt: ei kylttiä.
- Varmuus: korkea (ulkoasu).

### Kaukametsä: opisto (1985) ja konserttisali (1987), Koskikatu 4 A–B (OSM 1339100487 sali, 173780335 opisto, 336866152 matala osa; 1339100488 musiikkiopisto 1998)
- Kuvat: Kajaanin_kulttuurikeskus_(15008667565).jpg (2010, puolipilvinen, sisäänajo), Kajaanin_kulttuurikeskus_(15008635615).jpg
  (2010, valkoinen seinä ja lasitiilikenttä), (14822160267), (15008290922), (15008309612) (2010, sisätilat), Kaukametsan_opisto_läheltä.jpg
  ja Kaukametsän_opiston_aula.jpg (2011, sisäänkäynti ja aula), A_view_to_Kaukametsä_in_Kajaani.JPG (2014, aurinkoinen, joelta).
- Havainto: 1980-luvun postmodernia, tasakatot. Salin korkea massa ylhäältä valkoista (valkoiset levyt ja pystylistat,
  vaakasuuntaiset lasitiilinauhat vihreine marmorijuovineen), alaosa ja opistosiipi vaaleaa hiekanbeigeä tiiltä,
  maantasossa tummanruskeat/harmaat betoniharkkoseinät. Sisäänajon varressa pitkä tasakattoinen katos ohuilla
  valkoisilla pylväillä (mustat alaosat) ja katoksen päällä lasiset harjakattoiset kattolyhdyt (aulan ylävalot).
  Opiston sisäänkäynnillä valkoinen marmorilaatta, jossa harmaat kirjaimet KAUKAMETSÄN OPISTO, vaaleat tiiliseinät ja
  valkoiset teräsovet. Joelta näkyy valkoinen salimassa puiden yllä ja sen vieressä hoikka torni (kiiltävä
  laatoitus; ikä epävarma, voi kuulua 1998 musiikkiopistoon). Salin julkisivun värikkäät KAUKAMETSÄ-banderollit ovat
  2010-luvun.
- Mitattu: beige tiili pilvisessä Color(0.68, 0.61, 0.57), auringossa (vasen siipi) Color(0.99, 0.95, 0.88); valkoiset
  levyt Color(0.80, 0.82, 0.86) (pilvi); tumma harkko Color(0.23, 0.21, 0.21).
- Ehdotus: `BUILDING_LOOKS`: 1339100487 (sali) `{"col": Color(0.9, 0.91, 0.92), "kind": PLASTER, "levels": 3, "win_levels": 0,
  "flat": true, "shop": false, "awn": -1}` (konserttisalissa ei ikkunarivejä: laser 18 m antaisi 6 ikkunakerrosta);
  173780335 (opisto, OSM-tyyppi `apartments` antaa nyt arvotut parvekkeet!) `{"col": Color(0.88, 0.8, 0.68), "kind": BRICK,
  "flat": true, "shop": false, "awn": -1}`; 336866152 (matala osa) `{"col": Color(0.3, 0.27, 0.26), "kind": CONCRETE,
  "flat": true, "win_levels": 1}`. `FACADE_SIGNS` 173780335: `[{"text": "KAUKAMETSÄN OPISTO", "bg": Color(0.92, 0.92, 0.9),
  "fg": Color(0.3, 0.3, 0.32), "y": 1.6, "koko": 0.4, "font": 70}]` (marmorilaatta oven vieressä). Uusi esine: sisäänajon
  katos (~40 × 4 m, 3,2 m korkea, tumma reuna Color(0.2, 0.2, 0.22), pylväät r 0,08 valkoiset, alaosa musta) ja 4–5
  lasista kattolyhtyä katoksen takareunalle.
- 90-luvulla: kyllä opisto ja sali (KAKE G3: 1985 ja 1987). Musiikkiopisto (KAKE H5: 1998) on rajalla: peli kuvaa
  1990–97 asua (docs), joten 1339100488 kuuluisi `DROP_BUILDINGS`-listaan, jos vuosi pitää (ks. Ristiriidat).
- Varmuus: keski (polygonien ja kuvien vastaavuus arvioitu).

### Kajaanin keskuskoulu (1950, peruskorjaus ja laajennus 2014), Väinämöisenkatu 28 (OSM 344276331, type school)
- Kuvat: Kajaanin_keskuskoulu.jpg (2020, aurinkoinen, sisäpiha).
- Havainto: jälleenrakennuskauden koulu: viisikerroksinen pääsiipi (+ kellarin ikkunarivi graniittisokkelissa), vaalea
  kermanbeige rappaus, ruosteenpunaiset/terrakotan väriset ikkunanpuitteet (2- ja 3-ruutuiset, välipuitteet), matalat
  aumakatot ruosteenpunaista peltiä tai tiiltä. Pihalla kapea kolmikerroksinen porrastorni satulakatolla, kaksi pyöreää
  kelloa (päädyssä ja sivulla), ja sen takana korkea punatiilinen savupiippu (lämpökeskus). Siipiä yhdistää
  lasiseinäinen yksikerroksinen käytävä tasakatolla ja vasemmalla lasikäytävä — nämä ovat 2014 laajennusta.
- Mitattu: seinä auringossa Color(0.84, 0.82, 0.76); savupiippu (varjossa) Color(0.25, 0.15, 0.15).
- Ehdotus: `BUILDING_LOOKS` 344276331: `{"col": Color(0.88, 0.85, 0.76), "kind": PLASTER, "levels": 5, "win_levels": 5,
  "shop": false, "awn": -1}` (kuvan 5 kerrosta = laser). Ikkunanpuitteet tummanpunaisiksi Color(0.55, 0.25, 0.18), jos
  talokohtainen puiteväri on mahdollinen. Uusi esine (valinnainen, näkyy kauas): punatiilinen savupiippu
  1,6 × 1,6 × 25 m Color(0.5, 0.25, 0.2) koulun lämpökeskuksen kohdalle (`piippu`-avainta voisi laajentaa korkeudella).
  Pohja (26-kulmainen): 2011 laserissa (Q5223C3_2011) 93 % pohjan pisteistä on yli 2,5 m maan yllä, joten pohja on
  pääosin ennen 2014 laajennusta; lasikäytävät ovat pieni osa.
- 90-luvulla: kyllä (1950); 2014 laajennus (lasikäytävät) ei, julkisivun väri ennen 2014 korjausta epävarma.
- Varmuus: keski.

### Teppanan koulu (1954), Eliaksentie 4 (todennäköisesti OSM 826195063 "Eliaksentie 1 B", type school)
- Kuvat: School_of_Teppana_in_Kajaani.JPG (2014-07-26, aurinkoinen mutta julkisivu vastavalossa/varjossa).
- Havainto: 1950-luvun koulu: kolmikerroksinen pääsiipi + kellarikerros, okrankeltainen roiskerappaus, valkoiset
  ikkunanpuitteet (ylimmässä kerroksessa pienet vaakaikkunat, muissa 2-ruutuiset), kellarikerroksen seinä
  tummanruskea; satulakatot tumman punaruskeaa tiiltä/peltiä; korkea punatiilinen savupiippu; porrashuoneessa
  päätykolmio ja pystysuora ikkunanauha. Vasemmalla matalampi siipi (liikuntasali, korkeat kapeat ikkunat), edessä
  sorakenttä maaleineen ja pieni keltainen puuvaja harmaalla katolla. Taustalla valkoisia matalia rakennuksia.
  Tunnistus: katot.json antaa 826195063:lle punaruskean katon Color(0.46, 0.35, 0.36), mikä sopii kuvaan (OSM-osoite
  1 B vs. KAKE Eliaksentie 4).
- Mitattu: seinä varjossa Color(0.37, 0.28, 0.16) (vastavalo: todellinen okra selvästi vaaleampi), katto varjossa
  Color(0.35, 0.21, 0.12).
- Ehdotus: `BUILDING_LOOKS` 826195063: `{"col": Color(0.82, 0.64, 0.36), "kind": PLASTER, "levels": 3, "win_levels": 3,
  "shop": false, "awn": -1}` (laser 10,5 m = 3 kerrosta; katto pysyy laserin tasakattona, koska pohja on 14-kulmainen —
  kuvassa satulakatot). Uusi esine (valinnainen): punatiilinen piippu kuten keskuskoulussa.
- 90-luvulla: kyllä (1954).
- Varmuus: keski (talo varmasti Teppanan koulu, OSM-polygonin vastaavuus ja väri keskitasoa).

### Kajaanin paperitehdas, Renforsin Ranta (kartan ulkopuolella, horisonttimalli `_build_mill`, MILL (−2503, −1545))
- Kuvat: Old_paper_mill_in_Kajaani.JPG (2014, iltapäivä, vastavalo: kaikki pinnat varjossa).
- Havainto: joen yli näkyy kaksi piippua ja vaalea funkistalo. Vasemmalla/kauempana sileä vaaleanharmaa
  betonipiippu ilman näkyviä puna-valkoisia lentoestemerkintöjä, oikealla/lähempänä hoikka punatiilinen piippu
  (1926), jossa vaalea betonirengas noin neljänneksen korkeudella ja tumma kaulus huipulla; piippujen huippukorkeudet
  kuvassa lähes samat (tiilipiippu lähempänä). Edessä 2–3-kerroksinen vaalea tasakattoinen funkistalo nauhamaisin
  ikkunarivein ja pystysuoralla porrashuoneen ikkunanauhalla (todennäköisesti portti-/paloasemarakennus 1939 tai
  pääkonttori 1938), takana tumma tiilinen hallirakennus. Edessä joen yli kulkeva silta harmaine teräskaiteineen.
- Mitattu: ei luotettavaa (vastavalo); tiilipiippu varjossa Color(0.22, 0.17, 0.19), betonipiippu Color(0.32, 0.35, 0.38).
- Ehdotus: `_build_mill`: punatiilipiippuun vaalea rengas `cyl(r+0.15, r+0.15, 1.2)` Color(0.8, 0.79, 0.75) noin 16 m
  korkeudelle ja tumma kaulus Color(0.2, 0.18, 0.17) huipulle; betonipiippujen puna-valkoiset raidat ovat arvio (2014
  kuvassa niitä ei näy) — pidä vain, jos 90-luvun lähde (Lusto 1985) näyttää ne. Vaalea 3-kerroksinen funkistalo
  (n. 45 × 15 × 10 m, Color(0.85, 0.84, 0.8), tasakatto, nauhaikkunat) piippujen eteen joen puolelle.
- 90-luvulla: kyllä (tehdas toiminnassa 2008 asti; piiput ja funkistalo vanhoja).
- Varmuus: keski (sijainnit horisontissa arvioita).

### Kainuun keskussairaala (vanha 1965–69), Sotkamontie 13 (OSM 398676290, 684955924, 824870998, 824871000; kartan eteläreuna)
- Kuvat: Central_hospital_of_Kainuu.jpg (2010 talvi, hämärä), A_guidepost_in_Central_Hospital_of_Kainuu_in_Kajaani.JPG ja
  Central_Hospital_of_Kainuu_in_Kajaani.JPG (2014 kesä, aurinkoinen) = vanha sairaala; Kainuu_Central_Hospital*.jpg (6 kuvaa, 2023
  talvi) = uusi sairaala (valmistui 2021), ei 90-luvulle.
- Havainto (vanha): 9–10-kerroksinen, noin 80 m pitkä laattatalo kallioisella mäellä, julkisivu vaakanauhoina:
  vaaleanharmaat betoni-/levynauhat ja yhtenäiset ikkunanauhat, päädyssä valkoinen porrastorni loggia-aukkoineen,
  tasakatto konehuoneineen; alempana 2-kerroksiset vaaleat siivet. Uusi (2023): valkoisia, harmaita ja
  tummanharmaita laatikoita, vihreä lasiaula, oranssi sisäänkäyntikatos, F1/F2-tunnukset.
- Mitattu (vanha, 2014 aurinko): päätytorni Color(0.60, 0.64, 0.69) (sininen taivas heijastuu), julkisivu vaaleanharmaa.
- Ehdotus: kartta.json:n Sotkamontie 13 -pohjat ovat nykyisen OSM:n eli todennäköisesti 2021 uuden sairaalan
  (824870998: 114 × 118 m, 29 m, jää jo nyt pois ruudukon reunan takia). Tarkista 2016 laserista
  (`kajaani_puretut.py --laser-vanha`), onko vanha 1960-luvun laattatalo purettu; jos on, palauta se: pitkä 9–10
  kerroksen laatta `{"col": Color(0.78, 0.79, 0.78), "kind": CONCRETE, "flat": true, "levels": 9, "win_levels": 9}`
  ja uudet 2020-luvun osat `DROP_BUILDINGS`:iin. Alue on kävelyalueen ulkopuolella (z > 594), mutta korkea laatta näkyy
  keskustaan.
- 90-luvulla: vanha kyllä, uusi ei (2021).
- Varmuus: matala (polygonien ikä ja vanhan talon purku varmistamatta).

### Kajaanin paloasema ja kaupungin varikko, Kuntokatu 7 (OSM 1323522356, type fire_station)
- Kuvat: Kajaanin_paloasema_ja_kaupungin_varikko_Kuntokatu_7_Kajaani.jpg (2025-07-24, aurinkoinen).
- Havainto: moderni yksikerroksinen korkea halli: musta peltikasettiosa ja hiekanbeige profiilipeltiosa, valkoinen
  otsalevy "KAINUUN PELASTUSLAITOS" + vaakuna ja "KAJAANIN VARIKKO", kuusi lasitettua nosto-ovea, katolla
  radiomastot. Talo on selvästi 2010–2020-luvun uudisrakennus (Kainuun pelastuslaitos -nimi 2000-luvulta, OSM-tunniste
  1323522356 on lisätty vasta 2020-luvulla).
- Ehdotus: lisää `DROP_BUILDINGS`: `1323522356: "Kajaanin paloasema ja varikko (Kuntokatu 7), 2010–2020-luku"`, kun
  valmistumisvuosi on varmistettu (esim. 2016 laser: tiili Q5223E-alueella; 2011/2016-tiedostoja ei ollut tälle
  ruudulle scratchpadissa). 90-luvun paloasema oli keskustassa (OSM 705583070 "Vanha paloasema ja palotorni",
  Kalliokatu 6) — sille ei ole kuvaa tässä ryhmässä.
- 90-luvulla: ei (luultavasti).
- Varmuus: keski (ikä ulkoasun perusteella).

### KAMK Taito 1, Kuntokatu 5 (OSM 264290907, school/university)
- Kuvat: KAMK_Taito_1.jpg (2025-07-24, aurinkoinen).
- Havainto: kolmikerroksinen tummanruskea tiilitalo, ylimmässä kerroksessa turkoosit/petroolinvihreät
  peltikasetit, punaisin puittein kehystetty lasinen porrashuone, tasakatto. Tyyli 1990-luvun loppu–2000-luku;
  KAMK perustettiin 1992, rakennusvuosi ei selvinnyt. Taustalla musta matala halli (Kajaanin pallohalli?).
- Ehdotus: ei muutosta ennen kuin vuosi varmistuu. Jos ≥ 1998: `DROP_BUILDINGS`. Jos 90-luvulla:
  `BUILDING_LOOKS` 264290907 `{"col": Color(0.36, 0.22, 0.2), "kind": BRICK, "flat": true, "levels": 3, "shop": false,
  "awn": -1}` (turkoosi yläkerta ei mahdu nykyiseen malliin).
- 90-luvulla: epävarma.
- Varmuus: matala.

### Onnela (asuntomessut 2001), Onnelantie (kartan itäreuna, x > 790)
- Kuvat: The_suburb_of_Onnela_in_Kajaani.JPG (2014, aurinkoinen).
- Havainto: 2001 asuntomessualueen uusia "vanhan tyylin" puutaloja: harmaanvihreä vaakalaudoitus, valkoiset
  koristelistat ja ikkunakehykset, tummat palahuopakatot frontoneineen; taustalla valkoinen moderni talo. Kaikki
  2001 jälkeen.
- Ehdotus: Onnelan messualue jää pääosin kartan ulkopuolelle (Onnelantie living_street alkaa x 803, ruudukon reuna
  x 844). Tarkista, ovatko kartan itäreunan talot 825128413 ja 825128414 (Onnelanpolku 2, x 782–800) tai
  825128394/825128404 (Onnelantie 2 ja 4) messutaloja; jos ovat (2001), lisää `DROP_BUILDINGS`:iin. docs mainitsee
  Huparin Onnelassa: alue oli 90-luvulla tanssilavan ja metsän aluetta.
- 90-luvulla: ei (messutalot 2001).
- Varmuus: matala (polygonien ikä tarkistamatta).

### Teppana, Uitontie / Kuurnantie (katunäkymä)
- Kuvat: The_suburb_of_Teppana_in_Kajaani.JPG (2014, aurinkoinen).
- Havainto: koivurivistö kevyen liikenteen väylän varressa, liikennemerkkejä, oikealla tummanpunainen
  (häränveri) vaakalaudoitettu puutalo tummanpunaisin ikkunaluukuin/kehyksin ja valkoisella kuistilla. Talo ei
  tunnistu varmasti (Uitontie-kyltti näkyy; ehdolla Uiton talo, KAKE C42 Kuurnatie 6, 1920).
- Ehdotus: ei talokohtaista muutosta. `WOOD_COLS` sisältää jo punamullan Color(0.62, 0.17, 0.12) ja keltaisen, mikä
  sopii kuvaan; ei muutosta.
- 90-luvulla: kyllä (vanha Teppana).
- Varmuus: matala.

### Pelialueen ulkopuolella (ohitettu lyhyesti)
- Paltaniemi_kylätalo.JPG (2015): Paltaniemen vanha koulu, keltainen puutalo — Paltaniemi ~8 km, ei kartalla.
- Vanahis_-_a_front_view... ja Vanahis_-_a_village_center_of_Nakertaja_in_Kajaani.JPG (2014): Nakertajan vanha koulu (1924,
  Haukitie 1), punamullattu 2-kerroksinen puutalo valkoisin ikkunoin — Haukitie ei ole kartta-alueella.
- Old_boat_in_farm_Pyorre_in_Kajaani.JPG (2014): lahonnut puuvene Pyörteen tilalla — ei kartalla.
- Yhdystie_8807_Kajaani.jpg (2017): Sipisen virran silta Lohtajalla — ei kartalla.
- Central_hospital_of_Kainuu.jpg, Kainuu_Central_Hospital*.jpg: ks. sairaala yllä.
- Kajaani_mobile_library.jpg (2009): keltainen kirjastoauto "Kirjasto" (2000-luvun bussi, ei 90-luvun).
- Klima_kajaani.png: ilmastokaavio, ei kuvaa.
- Urhon_näyttely_Kajaani.jpg, Kajaanin_kulttuurikeskus (14822160267), (15008290922), (15008309612), Kaukametsän_opiston_aula.jpg,
  KainuunMuseo_Rauniolinna_ja_kaupunki.jpg, KainuunMuseo_Tervahauta.jpg: sisätiloja tai museon pienoismalleja. Rauniolinna-
  pienoismalli näyttää linnan, vanhan Linnansillan ja jokirannan puurivit, mutta kuvaa vanhaa aikaa (ei 90-luku).

## Puuttuu pelistä

1. **Tervakanava ja puinen sulku** (Ämmäkosken pohjoisranta, OSM 116908396, ~100 m, 3 m leveä graniittiseinäinen
   kanava, puinen sulkukammio vipupuomeineen ja vintturi, valkoiset puukaiteet): `waterway=canal`-viivoja ei leivota.
   Näkyy Linnansillalta ja linnan raunioilta.
2. **Padot**: Ämmäkosken pato (OSM 116908395 ja alue 827706269) ja Koivukosken pato (116914790): graniittinen
   padon muuri, betonipilarit ja mustat teräksiset luukkujen nostokehikot kampipyörineen, valkoiset putkikaiteet.
   Nyt koskessa on vain vedenpinnan porras ja vaahto.
3. **Voimalaitosten omat muodot**: Ämmäkosken graniittiverhottu konesali pyöreine ikkunoineen ja katon
   sähköaseman teräsportaali; nyt yleistalo.
4. **Sisäänkäyntiaiheet**, jotka tekevät julkisista taloista tunnistettavia: Kainuun museon päätykolmiollinen kuisti,
   seminaarin kahden pylvään portiikki, Lähetyskodin pylväskuisti ja ristit, Koskikaran ja Kaukametsän tasakattoiset
   pylväskatokset, Sissilinnan aumakattoiset katokset.
5. **Julkisivujen jäsentely**: valkoiset rustikoidut nurkkapilasterit (lyseo), lohenpunainen sokkelivyö ja
   kaari-ikkunat (seminaari), pilasterilaudat (Sissilinna, Lähetyskoti). Yleinen "nurkkapilasteri"- ja
   "sokkelivyö"-avain `BUILDING_LOOKS`:iin hyödyttäisi monta taloa.
6. **Karolineburgin puutarha**: luonnonkivinen tukimuuri, valkoinen ristikkokaide, kaksikerroksinen kuisti, sorakäytävät
   ja pallovalaisimet; nyt kartano on yleinen talo.
7. **Koulujen punatiilipiiput** (keskuskoulu, Teppanan koulu) ja paperitehtaan tiilipiipun vaalea rengas.
8. **Kyltit**: KAJAANIN TAIDEMUSEO (1993–), KANSANLÄHETYS, KAUKAMETSÄN OPISTO; Kainuun museon kyltti oikeassa
   asussa (tummat kohokirjaimet beigessä friisissä).
9. Tervavene tervatynnyreineen ja kelluva laituri linnan edessä (vain jos 90-luvun näyttely varmistuu;
   `retki_kajaani.gd`:ssä on jo malli).

## Ristiriidat

1. **Kainuun museon kyltti** (`SIGNS` 516817389): pelissä tummanruskea laatta vaaleilla kirjaimilla oven kohdalla;
   kuvissa (2017–2025) tummat kirjaimet suoraan beigessä friisissä Pohjolankadun puoleisen kuistin päätykolmion alla.
2. **Kaukametsän opisto** (173780335) on OSM:ssä `apartments`, joten se saa nyt arvotut kerrostaloparvekkeet ja
   asuintalon ikkunarivit; kuvissa beige tiili ja konserttisali ilman ikkunarivejä. Laserin 18 m antaa salille 6
   ikkunakerrosta.
3. **Musiikkiopisto** (1339100488, KAKE H5: 1998) on kartalla, vaikka peli kuvaa 1990–97 tilaa (docs/pelin-sisalto.md):
   kandidaatti `DROP_BUILDINGS`:iin.
4. **Kajaanin paloasema, Kuntokatu 7** (1323522356): 2010–2020-luvun uudisrakennus kartalla; kandidaatti
   `DROP_BUILDINGS`:iin (vuosi varmistettava).
5. **Laser vs. kuva, kerrokset ja katot** (sääntö "kuva voittaa"): Kainuun museo laser 3 krs + satula / kuva 2 krs +
   aumakatto; Sissilinna laser satula / kuva aumakatto; Lähetyskoti laser 2 krs / kuva 1 korkea salikerros; Lussitupa
   laser tasakatto / kuva satulakatto; Koivukosken voimala laser satula / kuva tasakatto; seminaari laser 16 m = 5 krs
   / kuva 3 krs + aumakatto; lyseo laser 5 krs / kuva 3 krs + korotettu kellari (4 ikkunariviä). Nykyinen koodi ohittaa
   `levels`- ja `flat`-avaimet laserilla eikä lue `hip`-avainta (ks. tiedoston alku): ilman koodimuutosta ehdotukset
   eivät näy.
6. **Kattojen värit (katot.json)**: Lähetyskoti Color(0.90, 0.78, 0.71) on liian vaalea (kuvassa haalistunut punainen
   pelti ~Color(0.62, 0.33, 0.31)); Sissilinna Color(0.14, 0.20, 0.32) on korjauksen jälkeinen musta (2011:
   vaaleanharmaa pelti); seminaari Color(0.74, 0.79, 0.84) ja Kainuun museo Color(0.77, 0.80, 0.82) vastaavat
   vaaleaa peltiä (ok); Lussitupa musta (ok).
7. **Raatihuoneen kellokatto** on pelissä musta pallo + kartio; kuvassa (2020) tummanharmaa kupoli, valkoinen avoin
   lyhty ja pieni huippukupoli, tornirunko monikulmainen.
8. **Sairaala**: Sotkamontie 13:n pohjat ovat todennäköisesti 2021 uuden keskussairaalan; 90-luvun 1960-luvun
   laattatalo puuttuu tai on väärän muotoinen (tarkistettava 2016 laserista).
