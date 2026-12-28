# Sylinteriote: tölkki, pullo ja muki kädessä

`scripts/ote.gd` ottaa minkä tahansa hahmon (Quaterniuksen tai MPFB:n luuranko, vasen tai oikea käsi) käteen
sylinterin muotoisen esineen: tölkin, pullon, mukin, kahvikupin tai pullonkaulan.

```gdscript
const Ote := preload("res://scripts/ote.gd")
# Tölkki: origo pohjassa, +Y ylös; kämmenen keskelle tölkin puoliväli.
Ote.hold(hahmo, "_r", tolkki, 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
Ote.release(hahmo, "_r")          # sormet vapaiksi, esine pois (keep = true: esine palautetaan)
```

Esineen akseli on sen oma +Y. `at` on esineen avaruudessa akselin kohta, joka tulee kämmenen keskelle. Pelaajan kädessä
kannettava esine otetaan samalla otteella `on_foot.set_held(esine, {"r": säde, "at": kohta})`.

## Miten ihmisen käsi pitää sylinteriä

Tölkkiä ja pulloa pidetään **voimaotteella** (cylindrical power grip). Lähteet: Cornellin ergonomia
(`ergo.human.cornell.edu/studentdownloads/DEA3250pdfs/grips.pdf`), Kenhubin *Anatomy of grip* ja OUHSC:n
*Biomechanics of the hand*.

- **Kämmen:** on sylinterin kylkeä vasten. Akseli kulkee poikittain kämmenen yli kämmenen poimun kohdalla, hieman vinossa:
  etusormen tyvestä pikkurillin puolelle kohti rannetta.
- **Sormet:** koukistuvat kaikki neljä akselin ympäri sylinterin pintaan.
- **Peukalo:** on vastakkain (oppositio). Se lähtee tenarista ja kiertää vastakkaiselta puolelta eteen, sormien päälle tai
  niitä kohti.
- **Ranne:** on luonteva (neutraali tai hieman kyynärluun puolelle taivutettu).

Otteessa peukalon ja etusormen puoli on esineen "ylöspäin" (+Y). Kun kyynärpää on koukussa ja peukalo ylhäällä, tölkki on
pystyssä.

## Toteutus

1. **Käden kehys** luiden paikoista käden luun lepoavaruudessa, ei luiden akseleista. Näin sama koodi toimii molemmille
   luurangoille ja käsille, vaikka luiden akselit (roll) eroavat.
   - Sormien suunta on ranteesta keskisormen tyveen.
   - Kämmenen normaali on T-asennon alaspäin.
   - Poikkisuunta on pikkurillin tyvestä etusormen tyveen.
2. **Esineen paikka:** akseli on rystysten linjasta 22 % käden pituudesta kohti rannetta, ja kämmenen pinnasta säteen
   verran irti. Akseli on 0,2 rad vinossa.
3. **Sormet**, kaksi mallia:
   - **Sivuava** (`"sivuava": true`; `Ote.hold`:n ja `Ote.tartu`:n oletus, suorassa `solve`- ja `fit`-kutsussa pyydettävä):
     jokainen sormen jaos on esineen pinnan tangentti. Sormi kiertää esineen ihoa myöten, ja jokaisella jaoksella on oma paksuutensa (tyvi paksu, kärki ohut). Sormet viedään yhteen
     (`haro` = harotuksesta jäävä osa, 0,25). Keski- ja kärkinivel ojentuvat enintään `SUORA` verran: jos jaos silti painuisi
     esineeseen, sitä edeltävä nivel väistää. Peukalo taipuu oman koukistusakselinsa ympäri (`Nivelet.frames`), kunnes jaos
     koskee pintaan, enintään `PEUKALO_KOUKKU`.
   - **Vanha** (suorat `solve`- ja `fit`-kutsut ilman valintaa): *nivelet* viedään kehälle. Jaoksen keskikohta
     painuisi silloin esineen sisään, joten sovitus työntää koko sormen irti: sormi jää suoraksi ja harottaa, ja kärki leijuu
     jopa sentin irti. Siirtämättä olevat paikat ja siirto-ohje: ks. "Muiden otteiden siirto".
4. **Peukalo:** tyvi (thumb_01) suunnataan sylinterin tangenttipisteeseen akselin suuntaisen osan verran litistettynä.
   Muut nivelet kiertävät myötäpäivään, eli sormia vastaan.
5. **Sovitus verkkoon** (`Ote.fit`): luut eivät kulje sormien keskellä. MPFB:n sormen kämmenpuoli on n. 9 mm paksumpi kuin
   Quaterniuksen. Siksi paistetusta verkosta mitataan jokaisen sormen ja kämmenen lähin piste. Kunkin sormen kiertosädettä
   ja kämmenen etäisyyttä korjataan, kunnes rako on 1 mm (enintään 7 kierrosta). Peukalon tyven lihas (tenari, thumb_01)
   on pehmeä ja saa painua 3 mm esinettä vasten. Jos se painuu syvemmälle, peukalon tyvi kääntyy loivemmin. Tenari ei
   ohjaa kämmenen eikä peukalon sädettä: niihin liitettynä se veti kämmenen 2 cm ja peukalon 3 cm irti. Tulos menee
   välimuistiin hahmon kontaktiprofiilin mukaan. Ilman näyttöä (headless) korjausta ei tehdä.
6. **Pinsettiote ohuesta tangosta** (`Ote.pinch`, `Ote.pinch_fit`): naula tai puikko peukalon ja etusormen päiden välissä,
   muut sormet löysästi koukussa. `kallistus` kääntää kämmentä tangon suhteen (0 = alas, PI / 2 = sivulle) ja `sivu` kiertää
   otteen etusormen kärjen ympäri. `pinch_fit` korjaa sormenpäät ihosta tangon pintaan. Tangon pitää kulkea sormien poikki:
   sormien suuntainen tanko on mitoiltaan oikein mutta näyttää nyrkiltä, ei pinsettiotteelta.
7. **Joka ruutu:** sormien kierrot asetetaan animaation päälle (`character.gd set_grip`).

## Muiden otteiden siirto sivuavaan malliin

Tölkkien ja pullojen ote korjattiin 2026-12-23 sivuavalla mallilla, ja samana päivänä sen saivat myös ohuet varret: airot,
mailat, vasara ja sorkkarauta, mummon keppi ja rollaattorin kahvat, ohjakset, peitsi, lipputanko, ratti, mopon kahvat, kauha ja
tankotanssin tanko. Vanhalla
mallilla ovat vielä sulkeisten kivääri ja kepit sekä käärmeen otteet (V-615). Siirto paikka kerrallaan:

1. Lisää asetuksiin `"sivuava": true` **sekä** `solve`- **että** `fit`-kutsuun (sama `opts`), esim.
   `const OTE := {"oblique": 0.45, "sivuava": true}`. `Ote.hold` ja `Ote.tartu` käyttävät sitä ilman valintaa.
2. `"spread"` ei vaikuta sivuavassa mallissa samoin: poista se ja säädä tarvittaessa `"haro"` (0 = sormet yhdessä).
3. Käden kanta (`Ote.kasi`) lasketaan samasta tuloksesta, joten esineen paikka ei siirry, mutta kämmenen etäisyys voi muuttua
   millejä. Tarkista kuvasta, ettei esine mene vartalon läpi.
4. Ohut varsi (säde alle 20 mm: kahva, ratti, maila): varsi on lähempänä sormien tyveä kuin tölkki (`GRIP_BACK_OHUT`, tölkillä
   `GRIP_BACK`; säteillä 20–30 mm paikka siirtyy tasaisesti). Kämmenen poimussa sormen tyvijaos ylettyisi juuri varren kohdalle,
   ja muu sormi roikkuisi suorana varren yli kärki 10–12 mm irti. Säteillä 9–20 mm ja vinouksilla 0–0,75 sormien jaokset ovat
   noin 1 mm pinnasta (vanhalla mallilla 5–7 mm), kärki enintään 4 mm.
   Köysi tai hihna (ohjas) ei saa loppua nyrkin eteen: vie se nyrkin läpi otteen akselia pitkin (`keisarin_kyyti_game.gd`).
5. Todennus: `NIVEL_LOKI=1` (ei `(ote)`-rivejä), paikan oma testi ja suurennettu kuva kädestä ylhäältä ja edestä. Mittaa jaokset
   kuten `tools/testit/ote.gd` (`JAOKSET`-rivit: tyvi/keski/kärki noin 1 mm pinnasta).

`attach("hand_r", ...)`-kiinnitykset (avaimet, viinilasit, spraypurkit) vaihdetaan suoraan `Ote.hold`:iin, jos esine on lieriö,
ja `Ote.pinch`:iin, jos se on ohut.

## Pysty: ranne, kyynärvarsi ja kyynärpää ihmisen rajoissa

`{"pysty": 1.0}` pitää esineen pystyssä niin kuin ihminen. `ch.set_grip_up(lr, suunta)` vaihtaa tavoitellun yläsuunnan (juominen: kallistettu kasvoja kohti; `Vector3.ZERO` = pysty). Liikelaajuudet (`character.gd`) ovat hieman AAOS:n
normaaleja pienemmät, jotta asento ei näytä ääriasennolta. Kulmat lasketaan animaation asennosta lähtien.

| Liike | Missä | Raja |
|---|---|---|
| kyynärvarren kierto (pronaatio/supinaatio) | kyynärvarren luu: värttinäluu kiertyy kyynärluun ympäri, käsi mukana | ±75° |
| ranteen koukistus / ojennus | ranne | 70° / 60° |
| ranteen taivutus peukalon / pikkurillin puolelle | ranne | 18° / 28° |
| kyynärpään koukistus eteen | kyynärpää | yhteensä enintään 140° |

Kyynärvarren kierto tehdään kyynärvarren luuhun eikä ranteeseen, joten ranne ei vääntyile. Järjestys:

1. Kierto, koukistus ja taivutus.
2. Jos esine on yhä yli 12° vinossa, ne perutaan, ja kyynärpää koukistuu ensin eteen (enintään 100° animaatiosta).
   Roikkuvalla kädellä tölkki on muuten vaakatasossa, eikä ranne taivu peukalon puolelle kuin parikymmentä astetta.
   Peukalo on eteen, joten noin 90° koukistus nostaa sen ylös ja tölkin pystyyn: juoma kädessä kyynärpää on koukussa.
   Kun kierto ajettiin ensin ja kyynärpää vasta sen jälkeen, käsi päätyi vatsan eteen ja tölkki vatsaa vasten.
3. Ranne tarkennetaan uudestaan.

Jos käsivarsi on asetettu IK:lla (`set_ik`), kyynärpäähän ei kosketa. `{"kyynarpaa": false}` estää koukistuksen muutenkin.

## Testi

`tools/testit/aja.sh tscn tools/testit/ote.tscn`: kolme hahmoa (Quaterniuksen mies, MPFB-mies ja -nainen) pitävät
tölkkiä oikeassa ja pulloa vasemmassa kädessä.

- **JAOKSET-rivit:** jokaisen sormen jaoksen rako erikseen (tyvi/keski/kärki, mm): sormenpää ei saa leijua, vaikka tyvi koskee.
  KIERTO-rivit: kuinka monta astetta sormi kiertää esineen ympäri ja millä korkeudella kärjet ovat.
- **OTE-rivit:** sormien, peukalon, kämmenen ja tenarin rako esineen kylkeen paistetusta verkosta. Vika, jos osa on yli
  4 mm sisällä (pehmeä tenari 8 mm), tai jos etusormi, keskisormi tai kämmen on yli 12 mm irti.
- **Lähikuvat:** jokaisesta kädestä viidestä suunnasta (`ote_<hahmo>_<esine>.png`).
- **Koko hahmot:** ilman pystyä, pystyssä kyynärpään kanssa (`ote_hahmot_pysty.png`) ja pelkällä ranteella
  (`ote_hahmot_ranne.png`). Tölkin jäävä kallistus tulostetaan.
- `OTE_DEBUG=1` tulostaa sovituksen kierrokset.

`tools/testit/aja.sh tscn tools/testit/ote_varret.tscn [--sateet=12.5,16] [--mallit=vanha,sivuava] [--hahmot=mies,nainen]`: ohuet varret (säteet
millimetreinä) vanhalla ja sivuavalla mallilla; lähikuvat kämmenen, rystysten ja varren pään suunnasta, jaosten raot (VARSI) ja
nivelten koukistus (TAIVUTUS). Varteen painunut jaos tai yli 6 mm irti jäänyt sormenpää on TESTI VIKA.

## Kantaminen

`scripts/kanto.gd`: esine, jota animaation käsi veisi vartalon läpi. Esine on hahmon lapsi hahmon avaruudessa, ja kädet viedään siihen IK:lla.

- `Kanto.ota(hahmo, "sanko" | "halot", esine)` ja `Kanto.irti(hahmo)`; pelaajalla `on_foot.set_held(esine, {"kanto": laji})`. Sanko on
  sangon puukahvasta `Ote.tartu`-otteessa kyljen ulkopuolella. Halkosyli on avoimilla kämmenillä vatsan edessä: etäisyys mitataan vatsan
  pinnasta ja ranteen korkeus käden pinnasta. Halot ovat 33 cm, jotta ranteet mahtuvat niiden päiden ulkopuolelle.
- `"kanisteri"`: Kaisuan 20 litran dieselkanisteri (`Kanto.kanisteri()`) roikkuu kahvastaan vasemmassa kädessä, ja oikea jää vapaaksi. Jos toinen
  esine tai leikkurin aisa vapauttaa molemmat kädet, `on_foot.gd _kanisteri_ote` ottaa kanisterin uudelleen. Tyhjänä se seisoo säiliön vieressä (`kaisua.gd`).
- `"kalle_sakki"` ja `"kalle_tynnyri"` (`scripts/kalle_kuorma.gd`): kuorma olalla tai selässä seuraa rintarankaa, ja se päivittää kädet itse
  joka ruutu. Testi: `aja.sh tscn tools/testit/kalle_kuormat.tscn`.
- `Kanto.tyonna(hahmo, aisa)` joka ruutu: leikkurin työntöaisa kahdella kädellä (`lawn.gd push_mower`, `AISA`). Kahva pysyy samassa
  kohdassa pelaajaan nähden ja varret kääntyvät leikkurin kallistuessa rinteessä. Testi oikealla nurmella: `aja.sh scene nurmi_kuvat`.
- Testi: `tools/testit/aja.sh tscn tools/testit/kanto_kuvat.tscn [--vain=halot|kanisteri] [--asu=farkut]` (läpimenot seistessä ja neljässä kävelyn
  vaiheessa, kanisterin ote yhdessä ämpärin ja aisan kanssa, kuvat joka suunnasta ja käsistä).

## Omat kädet minipeleissä

`scripts/oma_kadet.gd` (kantaluokka `kota_minigame.gd`, `_omat`): FPS-minipelien työkaluissa näkyvät pelaajan oman hahmon kädet:
kirves (`chop_game.gd`, oikea käsi liukuu iskussa), saha (`saw_game.gd`), myrkkypurkki (`ampiais_game.gd`), harja (`ranni_game.gd`),
lapio ja soihtu (`tervahauta_game.gd`), tervaharja ja -sanko (`terva_game.gd`), vasara, öljykannu, räikkä, vetimet ja tukikeppi (`rappana_game.gd`, `ovi_game.gd`), sorkkarauta, vasara, jakoavain ja pensseli (`tynnyri_korjaus_game.gd`, `tyokalu()`). Rännillä vasen
käsi kouraisee lehdet. Runko on silmän alla (pää ja jalat piilossa), kädet viedään työkaluun IK:lla ja sormet
sovitetaan varteen. Laiturin korjauksella (`laituri_game.gd`) on oma toteutuksensa naulan pinsettiotteen takia.

- `ote(käsi, säde, kohta varrella, kierto, kyynär)`: kierto on käden kiertymä varren ympäri. Älä arvaa sitä: lisää työkalun asennot
  `minipelit_pihatyot.gd _hae`-funktioon ja aja `tools/testit/aja.sh tscn tools/testit/minipelit_pihatyot.tscn --hae --peli=halko`.
  Haku kokeilee kulmat oikealla hahmolla nivelrajoineen ja tulostaa parhaan `HAKU`-rivinä (hinta 0 = ranne ja paikka tarkalleen).
- `nojaa(silmä, kumarrus, kädet)` siirtää silmää ja vartaloa sen verran, että kädet yltävät työkaluihin 88 %:lla käsivarren
  mitasta. Kun peli asettaa silmän sen mukaan, käsi pysyy liikkuvassakin vetimessä ja otteen haku onnistuu (`ovi_game.gd _silma_nyt`).
- Rungon paikkaa siirtää `siirto` (sahatessa taaemmas, koska kahva käy vatsan edessä).
- `kadessa(käsi)` antaa työkalun paikan todellisessa kädessä. Peli, jonka työkalu liikkuu nopeasti ilmassa, asettaa työkalun siihen
  eikä pyydettyyn paikkaan, joten se ei irtoa kädestä, kun nivelraja tai käsivarren mitta tulee vastaan (`terva_game.gd` harja).
- Kahden käden asento (toinen pitää esinettä, toinen työkalua) haetaan **molemmat kädet mukana**: kurottava käsi siirtää vartaloa, ja
  yhdellä kädellä haettu asento ei pidä. Mukaan myös liikkeen välivaiheet, oma vartalo (`lapimeno_korjaukset`) ja hengitys
  (animaation eri kohdat): malli `tools/testit/terva_peli.gd _kaston_hinta`.
- Testi: sama kohtaus ilman `--hae`: käsi saa olla enintään 25 mm otteen paikasta (`KADET`-rivit).

- `pinsetti(käsi, puolikas paksuus, kierto, kyynär, asetukset)`: levyn reuna (lautanen) peukalon ja etusormen välissä, muut sormet alla.
  Työkalun +Y on reunan suunta ja +Z levyn keskelle. Tiskipeli (`tiski_game.gd`): oikea käsi pitää harjaa, vasen lautasen reunaa, mukin
  tai lasin kylkeä tai kattilan vartta ja vie astian kuivauskaappiin; kierrot on haettu altaan ja kaapin asennoille yhtä aikaa.

**Kivi kädessä** (`scripts/kivikasi.gd`, pelit `kivet_game.gd` ja `kiuas_game.gd`): ei työkalua, vaan käsi viedään avainasentoihin
(`avaimet`: paikka silmästä katseen kehyksessä, kolme kulmaa, perusasento `B_ALAS`/`B_PYSTY`/`B_YLOS`/`B_ROIKKUU` ja kyynärpään
suunta) ja kivi seuraa otteen kehystä. Ote sovitetaan kiven verkkoon (`_sovita_ote`: sylinterin säde ja akselin korkeus kiven
leveimmästä kohdasta). Tätä varten `oma_kadet.gd`:ssä on `lepo` (vapaan käden paikka), `kaanto` ja `kallistus_max` (vartalon
kääntö ja nojaus käden perään) ja `olka()`, ja `character.gd`:ssä `ik_sarana` (kyynärpään suunta saranana). Asentojen välit
lasketaan joka ruutu nykyisestä katseen suunnasta (`_avain`), ei vaiheen alussa talteen otetusta asennosta: vartalo kääntyy
katseen mukana, ja vanhaan suuntaan jäänyt lähtöasento veisi käden nivelrajoihin. Uusi avainasento haetaan testillä
(`tools/testit/kivet_peli.tscn --osa=kadet --haku`, lepoasento `--osa=lepo`), ei arvaamalla.

## Käytössä

- Kiuaskivet (`kivikasi.gd`): rannan keruupeli ja kiukaan kivien vaihto, ks. yllä "Kivi kädessä". Kivisanko kannetaan
  kahvasta kuten huussin sanko (`santun_hommat.gd held_grip("kivet")` → `kanto.gd`).

- Pelaajan kalja kannolla (`arki.gd istu`) ja kahvikuppi (`santun_hommat.gd held_grip`).
- Santun kahvimuki (`mokki.gd`).
- Laiturin korjaus (`laituri_game.gd`): pelaajan omat kädet vasaran kahvassa ja sorkkaraudassa (`Ote.solve`) ja naulassa
  (`Ote.pinch_fit`). Käsi seuraa esinettä IK:lla ja `set_ik_orient`:lla (`_kasi_esineeseen`).
- Talkoiden maljapullot (`cutscene.gd`) ja tallin kalja (`cutscene.gd`, vasen käsi).
- Pilluralliporukan pullot (`rikos/pilluralli.gd`).
- Kiinteä tanko: `Ote.tartu(hahmo, lr, sade, p, akseli, sisaan, sormet, vihje)` joka ruutu (sormet sovitetaan kerran, käsivarren IK tuo
  käden tangolle). Mopon kahvat (`mopo.gd tartu`: kaikki mopokuskit) ja tankotanssin tanko (`tanko_game.gd _tartu`); irrotus
  `clear_ik` ja `clear_grip`. Turnajaisten peitsi (`turnajaiset_game.gd`) käyttää samoja osia suoraan (`Ote.solve` + `Ote.kasi`).
- Auton ratti (`vehicles.gd kadet_rattiin`, kaikki kuljettajat `kuski`/`istuta` ja bussi): kädet kello 9 ja 3, sormet eteen ja kehän
  ympäri. Kutsutaan kerran, koska kuljettaja ei liiku autossa. Testi: `tools/testit/aja.sh tscn tools/testit/ratti_kuvat.tscn`
  (kuljettajat ilman koria kolmesta suunnasta, `--malli=lada,rekka` rajaa).
- Väärän oven mummon keppi (`kolmio_kohtaus.gd _pida_keppi`): sama keppi (`Mummot.keppi`) ja vasaraote. Mummo osoittaa kepillä
  tulijaa ja nostaa sen päänsä yläpuolelle; ote ei vaihdu nostossa. Kuvat: `--scene=asennot --asento=koti`.
- Rollaattorimummon keppi (`mummot.gd`): vasaraote varresta (`flip`, varsi peukalon puolella). Käden kanta lasketaan `Ote.kasi`:lla kepin
  suunnasta, joten keppi seuraa kättä ilman viivettä ja osumat luetaan kepin todellisesta paikasta. Vasaraotteessa varsi on kulmassa
  kyynärvarteen, joten lyönti yltää päähän vasta, kun selkä nojaa mukaan (`NOJA`).
- Saunan löylyt (`cutscene.sauna_relax`, savusauna ja mökin sisäsauna): Santun kaksi kaljaa, ojennus pelaajalle (pelaajan
  käsi IK:lla kaljaan, ote siirtyy) ja pelaajan kalja. Levossa tölkin pohja on reiden pinnalla (`_thigh_top`, paistettu
  verkko), hörpyssä tölkin suu suulla ja tölkki kallistuu kasvoja kohti (`character.set_grip_up`). Käden paikka haetaan
  kolmella kierroksella samassa ruudussa tölkin luun avaruuden paikasta (BoneAttachment3D päivittyy vasta ruudun
  lopussa). Levossa IK:n vihje on alas ja hieman taakse: kyynärpää riippuu vartalon vieressä ja kyynärvarsi on reiden
  suuntainen. Sivulle nostettu kyynärpää käänsi kyynärvarren jyrkästi alas, eikä ranne jaksanut nostaa tölkkiä pystyyn
  (IK:n käsivarressa pysty ei koukista kyynärpäätä, ja otteen akseli on 0,2 rad vinossa sormia kohti). Testi
  `aja.sh scene sisasauna`.

Vanhat kiinnitykset (`attach("hand_r", ...)` ilman otetta) ovat yhä mm. spraypurkeissa, viinilaseissa ja tappelupelin
tölkissä; ks. `docs/avoimet-viat.md`.
