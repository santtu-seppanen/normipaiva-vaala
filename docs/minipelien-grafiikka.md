# Minipelien grafiikka

Miten minipeleistä tehdään hyvännäköisiä: ensin esineet, pinnat, valo ja paikka, vasta sitten tehosteet. CLAUDE.md:n osio
"Minipelien grafiikka" kertoo vaatimukset, tämä tiedosto periaatteet ja valmiit työkalut.

## Periaatteet

1. **Yksityiskohdat ensin.** Tunnistettava esine, oikea materiaali (tuohi, kaarna, vuosirenkaat, kallio), paikkaan sopiva
   valo ja tausta, jossa on tavaraa. Ne näkyvät koko pelin ajan, tehoste vain hetken.
2. **Tehosteita saa olla, mutta ei liikaa, ja määrä riippuu pelistä ja tilanteesta.** Voimakkuus kertoo, kuinka vaikeaan
   ja merkittävään asiaan pelaaja ylsi:

   | Taso | Tilanne | Palaute |
   |---|---|---|
   | 0 | Tavallinen teko (veto, askel, lyönti) | esineestä irtoava pala (lastu, puru, roiske, pöly) ja ääni; ei muuta |
   | 1 | Osavaihe onnistui | hahmo nyökkää ja taputtaa pari kertaa, puhdas astia välähtää, kala nousee vedestä |
   | 2 | Hyvä tulos | yleisö taputtaa, aplodit |
   | 3 | Voitto, ennätys, täysi suoritus | kädet ylös tai nyrkki ilmaan, konfetti vain kisojen voitosta |
   | – | Virhe tai häviö | asento, ääni ja selitys tekstinä; häviäjä nyökkää voittajalle |

3. **Peli määrää sävyn.** Hiljaiset pelit (lintubongaus, kirjastoauto, vaalihuone, EU-lomake, elokuvat, kirkko) eivät juhli:
   palkinto on näkymä tai repliikki. Kisat, lava ja baari saavat elää.
4. **Palkinto on maailmassa, ei ruudun päällä.** Ensin hahmot ja esineet (kolikkokasa kasvaa voiton mukaan, kala roikkuu
   siimassa, moottori käynnistyy), vasta sitten hiukkaset. Ei leijuvia hippuja, reunahehkua tai isoja huudahdustekstejä.
5. **Tärinä ja välähdys vain syystä** (haulikon rekyyli, kameran salama, käsi pöytään), ja silloin vaimeana.
6. **Tehoste ei peitä luettavaa, eikä teksti peitä palkintoa.** Tähtäin ja mittari pysyvät näkyvissä, ja tuloslaatikko on
   alareunassa, jotta juhlijoiden kasvot ja kädet näkyvät. Tarvittaessa kamera leikkaa huippuhetkeksi hahmojen eteen.

Tausta:

- Kokeessa (n = 3 018) sama toimintaroolipeli tehtiin neljällä tehostetasolla: ei mitään ja äärimmäinen olivat molemmat
  huonompia kuin keskitaso ja runsas ([Kao 2020](https://www.sciencedirect.com/science/article/pii/S1875952118300879)).
- Onnistumisesta riippuva palaute lisää pätevyyden tunnetta, uteliaisuutta ja nautintoa. Pelkän teon palaute pidetään niin
  pienenä, ettei se syö onnistumisen palautetta, eikä satunnaista vaihtelua suositella
  ([Kao ym. 2024, CHI](https://publikationen.bibliothek.kit.edu/1000171104/152952099)).
- Tuntuman pitää sopia tilanteeseen, ja ruudun tärinä kuuluu merkittäviin iskuihin
  ([Pichlmair ja Johansen](https://arxiv.org/pdf/2011.09201)).
- Koko vastaa tärkeyttä, ja tehoste on lyhyt
  ([Riotin tehosteohjeet](https://www.vfxapprentice.com/blog/10-league-of-legends-vfx-design-tips)).
- Välkkymisen ja tärinän rajat:
  [Xboxin saavutettavuusohje 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117).

## Työkalut

- **`scripts/minilavastus.gd`**: 3D-lavastus 2D-pelin taustaksi. `_lava = Lavastus.luo(self, {...})` ennen pelin omaa
  piirtopintaa (taivaan värit, usva, aurinko, varjot, kuvakulma), esineet `_lava.stage`:n lapsiksi ja kamera `_lava.cam`.
  `ruutu(p)` antaa maailman pisteen paikan ruudulla (1280 × 720) mittareita ja nimiä varten. Valmiit palat: `pinta`,
  `maapinta`, `vesi`, `metsa` (kuusi, mänty, koivu), `ruoho`, `pilvet` ja `kallio`.
- **`scripts/puupinta.gd`**: pölkyn, tukin ja halon pinta. `koivu(sade, siemen)` ja `manty(sade, siemen)`: kuori, vuosirenkaat
  päädyissä ja halkaisupinta. Kappaleen Y-akselin on oltava pölkyn akseli.
- **`scripts/roiskeet.gd`**: irtoavat palat (`palat3d`, `polly3d`), jälki pinnassa (`tahra`), usva (`usva3d`), pehmeä valotäplä
  2D-piirtoon (`tapla`, myös `MG.glow`) ja voiton konfetti (`konfetti3d`).
- **`scripts/riemu.gd`**: hahmojen juhlinta. `Riemu.juhli(peli, hahmot, taso, kesto)`, taso 0–3 yllä olevan taulukon mukaan;
  parilliset nostavat kädet, parittomat nyrkin. Käsi, jossa on esine tai oma IK, jätetään rauhaan. Jatkuva taputus pelin
  tahtiin: `Riemu.taputus(hahmo, auki)` ja lopuksi `taputus_pois`. Kuvaus ja rajaus: ks. Testit.
- **`scripts/kala3d.gd`**: kahdeksan kalalajia omalla profiililla, värityksellä ja evillä (`Kala.luo(isa, laji, pituus)`).
- **`scripts/kolikkokasa.gd`**: pyörivät kolikot, jotka kimpoavat kouruun ja kasautuvat (pajatso ja hedelmäpeli).
- **`shaders/maalaus.gdshader`**: taidemuseon öljymaalaukset siveltimenvetoina (maisema, abstrakti, talvi, katu).
- **`scripts/baariseina.gd`**: Siitarin baarin seinä pajatson ja hedelmäpelin takana.
- **Varjostimet** (`shaders/`): `mini_vesi`, `mini_ruoho`, `kallio`, `tuohi`, `ampiaispesa`, `jalkapallo`.

## Mitä on tehty (2026-12-23)

- **2D-piirrosta 3D-lavastukseksi:** Hiidenportin kiipeily (`rotko_game.gd`), karhunkuvaus (`karhu_game.gd`), uintikilpailu
  (`uinti_game.gd`), rantajalkapallo (`rantapallo_game.gd`) ja räkäleima (`rakaleima_game.gd`). Pelien säännöt ja ohjaus
  ovat ennallaan. Rantajalkapallossa korjattiin samalla vika, jossa maali saatettiin laskea kahdesti.
- **Tarkemmat esineet ja pinnat:** halonhakkuu ja sahaus (tuohi, vuosirenkaat), rännit (lehdet, sammal), ampiaispesä ja
  myrkkypullo, kipinävuoron halot, lintubongauksen kiikarinäkymä, vessa ja huussi (koko ruudun huone tavaroineen), pajatso ja
  hedelmäpeli (baarin seinä) sekä Suvivirren kirkko (aamuaurinko ikkunanauhasta, lattialaudat, paneeli, koivunoksat).
- **Pieni irtoava pala osumasta:** halko, saha, rännit, ampiaiset, jahti, onki ja tikka.

- **Voittohetket:** 25 peliä käyttää `riemu.gd`:tä tuloksen mukaan. Kädenvääntöön tehtiin baari katsojineen, teatteriin
  loppukumarrus ja ruusut, taidemuseoon avajaiskuva ja cooperiin leikkaus juoksijan eteen. Soittokunnan loppukamera valitsee
  kohdan, jossa puu ei ole rivin edessä.
- **Esineen palkinto:** saaliskala nousee siimassa (soutuvene ja rantaonki), kolikot kasautuvat, puhdas astia välähtää.
- **Tarkoituksella ennallaan:** pihapingis ja torimyynti (tehty juuri uusiksi), laulupeli, löylykisa, tankotanssi ja
  kabinetin esitys, sekä Horizonin ja tynnyrisaunan korjaus, joiden palkinto näkyi jo (moottori käy ja savuttaa, kiuas
  syttyy).

## Kädenväännön ote

`bar_game.gd`, mallina oikeat kuvat ja säännöt (haettu 2026-12-23; kuvia ei ole pelissä):

- **Kourat:** kämmenet vastakkain samalla korkeudella, peukalohangat vastakkain ja ranteet suorina kyynärvarren jatkeena, joten
  kädet kohtaavat suorassa kulmassa. Neljä sormea kulkee rinnakkain toisen kämmenselän yli, ja peukalot ovat ristissä
  päällimmäisinä. Kädet ovat jäykkä pari (`_ote`): toinen on toisen puolen kierroksen kierto otteen keskilinjan ympäri, ja
  kulma kaataa koko paria. Voittajan ranne kääntyy päälle ja häviäjän taipuu taakse (`OTE_RULLA`).
- **Sormien kulmat** (`OTE_SORMET`, `OTE_PEUKALO`, `TAPPI_SORMET`, `TAPPI_PEUKALO`) on haettu laskemalla paistetusta verkosta:
  sormen akseli säteen (8,5 mm) päässä toisen käden pinnasta. Iho painuu sormien alla enintään noin sentin. Jos käsien väliä
  (`OTE_RANNE`) muuttaa, kulmat pitää hakea uudelleen; `vaanto`-testi kertoo, jos sormi on irti tai liian syvällä.
- **Vasen käsi** puristaa pöydän laidan metallitappia (`TAPPI`), ja kyynärpäät ovat omilla tyynyillään.
- **Etunoja:** voitolla pelaajan selkä suoristuu hieman, jotta lakin lippa ei jää kaatuvien kourien tielle (rako yli 5 cm).
- **Lähteet:** Wikimedia Commons
  ([lähtöasetelma](https://commons.wikimedia.org/wiki/File:K%C3%A4denv%C3%A4%C3%A4nn%C3%B6n_l%C3%A4ht%C3%B6asetelma.jpg),
  [ote sivulta](https://commons.wikimedia.org/wiki/File:Armwrestle.jpg),
  [pöytä ja tapit](https://commons.wikimedia.org/wiki/File:Arm_wrestling_table_ljb_05272026.jpg)),
  [CAWF:n säännöt](https://cawf.ca/rulessummarized) ja [Team Canadan pöydän mitat](https://teamcanadaarmwrestling.ca/rules-resources).

## Testit

`tools/testit/minipelit_3d.tscn`, `minipelit_pihatyot.tscn`, `riemu.tscn`, `kolikkokasa.tscn` ja `kalat_kuvat.tscn`, ks.
[kehitys.md](kehitys.md). Ympäristömuuttuja `RIEMU_KUVAT=<kansio>` ottaa missä tahansa kohtauksessa kuvan jokaisesta
juhlinnasta (0,7 s ja 1,5 s) ja tulostaa, missä kohdassa ruutua juhlijat ovat (`RIEMU rajaus`).
