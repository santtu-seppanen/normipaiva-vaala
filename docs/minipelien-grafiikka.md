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
- **`scripts/kolikkokasa_3d.gd`**: kolikot putoavat kaukaloon ja kasautuvat (pajatson ja hedelmäpelin kouru, vaihtokuppi ja kämmen).
- **`scripts/baarikone_game.gd`**: baarin koneiden pelien yhteinen runko (pajatso, hedelmäpeli): kamera koneen edessä, omat kädet ja
  kolikot kämmenellä, huutelijat, laskettujen äänten taulu ja rahojen palautus.
- **`scripts/kasipeli.gd`**: käsillä tehtävien lähikuvapelien yhteinen runko: kamera rajauksesta toiseen, otteet ja käsien liuku,
  isäntä ja huutelijat, laskettujen äänten taulu. Pohjana `baarikone_game.gd`:lle, `perhonsidonta_game.gd`:lle,
  `kino_liimaus_game.gd`:lle, `atk_game.gd`:lle, `bingo_game.gd`:lle, `eu_lomake_game.gd`:lle, `lotto_kuponki.gd`:lle ja `klaffipoyta.gd`:lle.
- **`scripts/tarkka_nayttamo.gd`**: lähikuva kaukana origosta. Kajaani on noin 5 km päässä origosta (ennen siirtoa 37 km), ja siellä paikka on tarkka
  noin 0,5 mm:iin (ennen 2 mm): kuidut, langat ja lähikuvan kamera nykivät ja raidoittuvat. Näyttämö siirtää pelin kohteen lähelle origoa ja
  piirtää oikean paikan taustaksi samalla valolla. Käytä, kun pelin kohde on senttien kokoinen ja paikka Kajaanissa tai Vaalassa.
  Tausta on kaukorajalla kummallakin piirrolla (`CLIP_SPACE_FAR`; testi `tarkka_nayttamo_testi.tscn` Vulkanilla ja OpenGL:llä).
  Maailman piste pelin kehykseen: `kaukaa * piste` (`siirto`). Hinta oli sidonnassa noin 5 ms näytönohjaimen aikaa.
  Varjo taustan maahan: läpinäkyvä varjotaso (`klaffipoyta.gd _tee_varjomaa`). Hahmon päivitystiheys (`character.gd
  _lod_interval`) lasketaan oman näkymän kamerasta: ennen korjausta kädet saattoivat päivittyä vain joka 8. ruudussa.
- **`shaders/maalaus.gdshader`**: taidemuseon öljymaalaukset siveltimenvetoina (maisema, abstrakti, talvi, katu).
- **Varjostimet** (`shaders/`): `mini_vesi`, `mini_ruoho`, `kallio`, `tuohi`, `ampiaispesa`, `jalkapallo`.

## Mitä on tehty (2026-12-23)

- **2D-piirrosta 3D-lavastukseksi:** Hiidenportin kiipeily (`rotko_game.gd`, sittemmin tehty uudelleen, ks. alla), uintikilpailu
  (`uinti_game.gd`, sittemmin tehty uudelleen, ks. alla), rantajalkapallo (`rantapallo_game.gd`, sittemmin tehty uudelleen, ks. alla) ja räkäleima
  (`rakaleima_game.gd`, sittemmin tehty uudelleen, ks. alla). Pelien säännöt ja ohjaus ovat ennallaan.
- **Tarkemmat esineet ja pinnat:** halonhakkuu ja sahaus (tuohi, vuosirenkaat), rännit (lehdet, sammal), ampiaispesä ja
  myrkkypullo, kipinävuoron halot, lintubongauksen kiikarinäkymä
  sekä Suvivirren kirkko (aamuaurinko ikkunanauhasta, lattialaudat, paneeli, koivunoksat).
- **Pieni irtoava pala osumasta:** halko, saha, rännit, ampiaiset, jahti, onki ja tikka.

- **Voittohetket:** 25 peliä käyttää `riemu.gd`:tä tuloksen mukaan. Kädenvääntöön tehtiin baari katsojineen, teatteriin
  loppukumarrus ja ruusut, taidemuseoon avajaiskuva ja cooperiin leikkaus juoksijan eteen. Soittokunnan loppukamera valitsee
  kohdan, jossa puu ei ole rivin edessä.
- **Esineen palkinto:** saaliskala nousee siimassa (soutuvene ja rantaonki), kolikot kasautuvat, puhdas astia välähtää.
- **Tarkoituksella ennallaan:** pihapingis ja torimyynti (tehty juuri uusiksi), laulupeli, löylykisa, tankotanssi ja
  kabinetin esitys, sekä Horizonin ja tynnyrisaunan korjaus, joiden palkinto näkyi jo (moottori käy ja savuttaa, kiuas
  syttyy).

## Vessa ja huussi pelimaailmassa (2026-12-24)

Ensimmäinen 2D-minipeli, joka muutettiin kokonaan 3D:ksi pelimaailmaan; sama malli on tarkoitus toistaa muille
2D-peleille yksi kerrallaan.

- **Paikka on kaluste, peli sen lapsi.** `wc_game.gd` lisätään pöntön (`pontto.gd`, `mokki_interior.gd wc_node`) tai
  huussin (`huussi.gd`, `mokki.gd huussi_node`) lapseksi ja lukee kaikki mitat kalusteen metasta `wc` (aukko, reunat,
  vedenpinta, nappi, kansi, kameran rajat, esteet). Sama koodi toimii kummassakin paikassa ja testihuoneessa.
- **Esikuva:** pönttö on IDO:n halvin lattiamalli IDO Basic (korkeus 860, leveys 355, syvyys 650, istuinkorkeus 420 mm;
  mitat [Netraudan](https://www.netrauta.fi/wc-istuin-ido-basic-piilo-s-lukko-2-huuhtelu-istuinkannella) tuotetiedoista,
  vertailuna [IDO Seven D 10](https://www.k-rauta.fi/tuote/wc-istuin-ido-seven-d-10-1-t-ilman-kantta-3531001101/6416129164495)
  ja [IDO Standard](https://www.netrauta.fi/wc-istuin-ido-standard-piilo-s-lukko-2-huuhtelu-istuinkannella)). Huussi on
  punamullattu lautahuussi: styroksirengas, puukansi, kuivikeämpäri, lehtipino, kalenteri ja kärpäspaperi.
- **Hahmo:** pelaajan oma look (`Looks.make`), housut ja kalsarit nilkoissa (`_rakenna_housut`: laskospino nilkoissa,
  vyötärölenkki nilkkojen ympäri, kalsarit pingotettuna säärien väliin; yksiosainen hiihtohaalari on nilkoissa kokonaan
  ja päälle jää aluspaita). Seistessä jalat rinnakkain jalka-IK:lla (pelin Idle on haara-asento), istuessa `Pose.sit` ja
  4 cm aukon keskikohdan takana. Kädet: varren ote `Ote.tartu`, muut kämmenet `_kammen`illa (sormet kyynärvarren
  jatkeena, käden akselit `Pose.palm_basis`ista, ei `palm_on`: MPFB-käden kämmenen normaali ei ole luun -X).
- **Kamera lasketaan** (`_rajaa`, `_rajaa_loppu`): ehdokaspaikoista valitaan se, jossa kulho, pää ja jalat osuvat
  tavoitekohtiin ruudulla (`unproject_position`), eikä seinä jää väliin. Kameran ja hahmon välissä olevat seinät ja nurkat
  piilotetaan pelin ajaksi (meta `edessa`, `seinat`): ykkösessä ja lopun lähikuvassa oikea sivuseinä, kakkosessa vain
  etuseinä ja ovi, jolloin huussiin katsotaan oviaukosta ja molemmat sivuseinät näkyvät (`kamera_istuen_x` pitää kameran
  aukon kohdalla). Mökin matalien seinien yläosat näytetään (meta `nayta`).
- **Ruudulla vain käyttöliittymä:** tila ja mittari, kerronta laatikossa, näppäimet `hint_bar.gd`:llä. Puhekupla on vain
  huutelijalle (`huutelijat`, `_huuda`; yhteinen `huutelu.gd`, ks. alla). Huudot ovat taulukossa `HUUDOT` tilanteittain
  (huussille omat rivit avaimella `<tilanne>_huussi`).
- **Tehosteet maltilla:** suihku ja roiskeet, lammikot, pyörre vedossa (`shaders/pontto_vesi.gdshader`), hikipisarat
  ponnistaessa. Ei ruudun tärinää eikä välähdyksiä.

## Huutelu minipeleissä

`huutelu.gd` on yhteinen 3D-minipeleille (mm. `wc_game.gd`, `ronttonen_game.gd`, `pajatso_game.gd`): lähellä oleva ihminen huutelee ohjeita, eikä
hänen tarvitse näkyä kuvassa (ääni kuuluu oven tai seinän takaa).

- **Kuka:** kuka tahansa kuulolla oleva, ei tiettyä henkilöä. `main.gd _huutelijat(kohta, sisalla)` antaa enintään kolme:
  Santtu, kun ei ole asioilla (sisällä tuvasta tai pihalta oven läpi), ja muut 25 m säteellä näkyvät hahmot (ryhmä
  `hahmot`, nimi metasta `nimi` tai "Joku"). Peli saa listan muuttujaan `huutelijat` (`{nimi, paikka, mista}`).
- **Mitä:** pelin oma taulukko `HUUDOT` tilanteittain; `Huutelu.huuda(laji, todennäköisyys, tärkeä)` valitsee rivin ja
  puhujan, ei toista samaa riviä peräkkäin eikä puhu edellisen päälle (tärkeä rivi saa keskeyttää).
- **Kupla:** `Huutelu.piirra(ci, cam, esteet, avain)`. Paikka lasketaan ehdokasruudukosta: se, joka peittää esteitä
  (pelin kohde ja mittarit, `Huutelu.este` projisoi maailman pisteet ruudulle) vähiten ja on lähinnä äänen suuntaa. Jos
  kamera liikkuu vaiheen aikana ja kupla jää kohteen päälle, paikka lasketaan uudelleen. Nokka osoittaa puhujaan; kun
  puhuja ei ole kuvassa, nokka on lyhyt (52 px) ja lähtee siltä reunalta, jonka suunnassa ääni on, eikä kuplan tarvitse
  olla äänen puolella ruutua (pitkä nokka kulkisi pelin kohteen yli).

## Rönttöset

`ronttonen_game.gd` pelataan pelimaailmassa mökin keittiön työtasolla (`mokki_interior.gd LEIVONTA`), minäkuvassa omilla
käsillä. Mallina oikeat kuvat ja ohjeet (haettu 2026-12-24; kuvia ei ole pelissä):
[Wikipedia: Rönttönen](https://fi.wikipedia.org/wiki/Rönttönen),
[MTV: Koko Suomi leipoo rönttöset](https://www.mtvuutiset.fi/makuja/reseptit/resepti/koko-suomi-leipoo-ronttoset/8823468),
[Yle](https://yle.fi/a/3-8224576) ja [Cookipedia](https://www.cookipedia.co.uk/recipes_wiki/Kainuun_rönttönen_(Kainuu_potato_pie)).

- **Esikuva:** pyöreä, avoin, kämmenen kokoinen piirakka. Ruiskuori kaulitaan ohueksi (12–14 cm), täyte on perunasosetta,
  ruisjauhoa ja survottua puolukkaa (punertava sileä sose), reunaan jää noin sentti, reuna nostetaan ja rypytetään
  sormin, paistetaan kuumassa uunissa (250 °C) ja voidellaan voisulalla.
- **Vaiheet** (kolme rönttöstä): kaulinta pulikalla (paksuusmittari, liian ohut repeää), kolme lusikallista täytettä
  kulhosta ja levitys lusikan selällä, 14 nipistystä reunan ympäri, siirto pellille kämmenten välissä, pelti uuniin,
  luukku kiinni, paisto, luukku auki ja voitelu sudilla. Laatu (pyöreys, paksuus, täytteen tasaisuus, rypyt) ratkaisee
  loppuviestin.
- **Paikka:** oikea keittiö. Liesi sai tätä varten uunin (`_build_stove`: pesä, kannakkeet, ritilä, alasaranoitu luukku
  `uuni.luukku`, kromikahva), ja tason etuosa on vapaa (mukit takarivissä). Laudan, kulhon, pellin ja kasarin paikat ovat
  pelin vakioita tason pinnasta.
- **Kädet:** pelaajan oma look (`Looks.make`) silmän alla, pää ja reidet piilossa (kuten `laituri_game.gd`). Käsien
  tavoitteet annetaan pelin avaruudessa ja `_sovita_kadet` hoitaa pehmennyksen, rungon kurotuksen ja IK:n (kyynärpää
  saranan tasossa, `ik_sarana`). Pulikalla kämmenet sovitetaan pintaan paistetusta verkosta (`_sovita_pintaan`).
- **Pinsettiote** (lusikka, suti, nipistys; `Ote.pinch_fit`): käden suunta ratkaistaan kyynärvarresta samalla kahden luun
  kaavalla kuin IK:ssa (`_ratkaise_ote`, `_kyynarvarsi`), joten ranne ei taivu sivulle, kun käsi käy kulholla tai
  pellillä. Työkalun varsi kääntyy sormenpäiden välissä kuin kynä (`kaanto`), eikä käsi kallistu varren mukana: kun käsi
  kallistui, ranne ojentui 100° ja nivelrajoitin vei käden 6–12 cm ohi kohteesta.
- **Uunin luukku:** alaote kahvan tangosta (`Ote.solve` + `Ote.kasi`), sama käden asento koko liikkeen ajan (tanko kiertyy
  otteessa). Käsi irrottaa, kun luukku on 0,55 rad raollaan, ja luukku heilahtaa kiinni; avaus alkaa raolta. Kyynärpään
  paikka (`KYYNAR_UUNI`) on mitattu: vara nivelrajoihin on kapea.
- **Kamera:** silmä tason yllä, katse laudalle; vaiheittain siirtyy kulhon, pellin tai uunin puoleen ja nojaa rungon
  kurotuksen mukana. Kuori on kaulittaessa noin 190 px leveä.
- **Ruudulla vain käyttöliittymä:** tila (valmiit, vaiheen mittari), kerronta laatikossa, paksuusmittari, rypytyksen
  kohdat renkaina, voitelun edistyminen ja näppäimet `hint_bar.gd`:llä. Huutelu: ks. yllä.
- **Tehosteet maltilla:** jauhopöly kaulittaessa, höyry uunista (pehmeät läpikuultavat levyt), ei tärinää.

## Savusaunan lauteet (2026-12-25)

Savusaunan korjauksen vaiheet olivat ennen 2D-pelejä, ja ne muutettiin 3D:ksi yksi kerrallaan (muut: alla). Ensimmäisenä lauteet:
`lauteet_game.gd` pelataan oikeassa savusaunassa. Esikuvat ja mitat (haettu 2026-12-25; kuvia ei ole pelissä):
[K-Rauta: saunan lauteiden rakentaminen ja mitoitus](https://www.k-rauta.fi/inspiraatio-ja-ohjeet/kylpyhuoneremontti/saunan-lauteiden-rakentaminen-ja-mitoitus),
[Netrauta: laudelauta, kuusi, "savusauna"](https://www.netrauta.fi/laudelauta-aureskoski-aure-phl-28x145x2400mm-ok-kuusi-saunasuojattu-harjattu-savusauna)
ja [Wikipedia: Smoke sauna](https://wikipedia.com/wiki/Smoke_sauna).

- **Esikuva:** savusaunassa ei ole piippua, joten seinät, katto ja lauteet nokeentuvat mustiksi. Laudelankut kulkevat
  lauteen pituussuuntaan, ovat 28–45 mm paksuja ja 90–160 mm leveitä, ja kuusi kestää kosteutta parhaiten. Uusi lankku
  on vaalea ja erottuu vanhoista selvästi.
- **Sama peli kuin laiturilla:** `lauteet_game.gd` perii `laituri_game.gd`:n. Laiturin mitat, värit, silmän paikat ja
  sanat ovat nyt muuttujia (`jako`, `lauta`, `naula_x`, `polvi`, `kumarrus`, `perus_y`, `rauta_kulma`, `sanat`) ja
  lautojen piirto on koukku (`_piirra_laudat`, `_uusi_lauta`), joten säännöt, kädet, magneetti ja voimakaari ovat yhteiset.
- **Paikka:** `mokki.gd _build_lauteet` rakentaa lauteet erillisistä lankuista (ylälaude 6 lankkua kolmessa jänteessä,
  alalaude, kannattajat, tolpat). Korjattava kohta on keskijänteen kolme etummaista lankkua (`sauna_patch`,
  `lauteet_laudat`, `laho_lankku`): nokiset, homeläikät ja tikut, keskimmäinen katkennut. Keskijänne on siirretty
  kiukaasta sivuun (`LAUDE_KESKI`), ettei pelaaja kumarru kiukaan päälle. Sisäseinät saivat nokivuorauksen, sisäkatto
  ulottuu seinästä seinään (ennen rako näytti taivaan) ja ikkunassa on puitteet ja ristikko.
- **Valo:** sisällä tuuli ei käy (`kota_minigame.gd tuuli = false`). Lämmin valo tulee myrskylyhdystä lauteilla
  (`savusauna_tyo.gd lyhty`, liekki lepattaa) ja viileä kajo oviaukosta ja ikkunasta (`paivanvalo`). Katto on pelin ajan
  paikallaan (`sauna_katto_esiin`).
- **Rekvisiitta:** uusien lankkujen pino viereisellä jänteellä (pienenee, kun lankku otetaan), kahvipurkki nauloineen,
  ja irti väännetyt lahot lankut lentävät olan yli kasaan lattialle ja jäävät sinne pelin ajaksi.
- **Kädet:** väännössä seistään lattialla alalauteen edessä ja rauta on loivemmassa kulmassa kuin laiturilla
  (`rauta_kulma`), jotta kahva jää hartioiden alle ja ranteet pysyvät rajoissa. Tyhjä käsi päästetään lepoon rungon
  viereen (`_kasi_lepoon`; ennen se pakotettiin silmän alle, mikä väänsi olkapään ja ranteen yli rajojen), naulaa pitävä
  käsi häipyy lepoon ja tulee takaisin IK-painolla, ja se tulee naulalle vasta, kun on kumarruttu naulan luo
  (`_naulan_luona`). Muutokset koskevat myös laituria. Pysyvissä asennoissa NIVELRAJA-rivejä on 0 kummassakin pelissä.
- **Huutelu:** Santtu seisoo terassilla oviaukossa ja neuvoo sieltä (`RIVIT`), jos hän on paikalla.

## Kiuaskivet ja kiuas (2026-12-25)

Savusaunan korjauksen toinen ja kolmas vaihe 3D:nä: kivien keruu rannalla (`kivet_game.gd`) ja vaihto kiukaaseen
(`kiuas_game.gd`). Esikuvat (haettu 2026-12-25; kuvia ei ole pelissä):
[K-Rauta: Narvi, kiuaskivi savusaunaan](https://www.k-rauta.fi/tuote/kiuaskivi-savusaunaan-narvi-992072/6418530920721)
(savusaunan kivet ovat isoja, yli 15 cm, oliviinidiabaasia) ja
[Sampsa Lehto: savusaunan rakentaminen, opinnäytetyö (Theseus)](https://www.theseus.fi/bitstream/handle/10024/116311/Lehto_Sampsa.pdf?sequence=1),
luvut 9.1–9.3 (kiviä noin 10 l saunan kuutiota kohti, pesä 700–800 mm korkea, kivet valurautakiskojen päällä, pyöreät
kivet, koko pienenee ylöspäin, katto ja seinät noesta mustat).

- **Kivet** (`kiuaskivi.gd`, varjostin `shaders/kiuaskivi.gdshader`): jokainen kivi on oma umpinainen verkkonsa siemenestä.
  Lajit: pyöreä tumma kiuaskivi (kelpaa), kerroksinen liuske (laatat päällekkäin, kerrosraidat), haljennut (rako ja
  vaalea murtopinta) ja rapautunut (vaalea, halkeillut, palat irtoavat). Rapautunut kivi on koottu paloista, joilla on
  omat murtopintansa, joten se murenee käteen näkyvästi eikä leikkaudu ontoksi.
- **Sanko:** sinkitty peltisanko (`Kiuaskivi.sanko`, `shaders/sinkki.gdshader`: sinkin kukkakuvio, saumat, vanteet,
  sanka korvissa). Kivet ladotaan sankoon laskemalla, ei kiinteillä paikoilla (`sangon_kivet`); testi mittaa, etteivät
  ne mene toistensa eivätkä pellin läpi.
- **Kiuas** (`kiuas.gd`): muuri on ladottu kivi kiveltä (`_muuraa`), suun yllä on otsakivi ja edessä lattialla tulisijan
  laatta, pesässä tuhkaa ja hiiltyneitä halkoja. Kivet lepäävät kuudella valurautakiskolla. Takana on pysyvä nokinen
  röykkiö ja edessä kuuden vaihdettavan kiven rivi: kolme isoa kiskoilla, kaksi pientä niiden päällä ja yksi ylimpänä.
  Uusi kivi istutetaan paikkaansa oikeista verkoista (`Kiuas.istuta`): se lasketaan alas, kunnes se koskettaa kiskoja tai
  alla olevia kiviä, joten kivet eivät leiju eivätkä mene sisäkkäin, olivatpa ne missä järjestyksessä tahansa.
- **Paikka ja valo:** rannalla peli on kivikasan edessä oikeassa kohdassa (järvi edessä, heitetty kivi molskahtaa veteen
  tai jää hiekalle, jos vettä ei ole edessä). Kasan alla on hiekkalaikku (`vaala.gd _build_mokki_yard` "Kivihiekka",
  `mokki.gd KIVIHIEKKA_C` ja `kivimaa`): rannan kirjavalla pohjalla tummat kivet eivät erottuneet. Kasa, sanko ja pelin
  kivet ovat hiekan pinnalla (maasto + 5 cm, kuten pihan hiekka); pinta on pihan hiekkaa tasaisempi, ettei kuoppien
  varjoja sekoita kiviin. Hiekalla kivet ovat pelaajan edessä kaarella 0,42–0,84 m päässä; pienet kivet arvotaan
  enintään 0,68 m päähän (`kivet_game.gd PIENI_SADE`), koska kauempana pieni kivi jäisi ruudulla alle 40 px.
  Saunassa valo tulee myrskylyhdystä alalauteella ja
  oviaukosta; sisällä on hämärää kuten savusaunassa kuuluu. Lyhty on reunamuurin takana, joten kiukaan päällä on lisäksi
  heikko varjoton kajo (lauteista heijastuva valo), ettei eturivi jää muurin varjoon. Lauteella on myös kiulu (kimmet,
  vanteet, korva).
- **Omat kädet** (`kivikasi.gd`, yhteinen pohja molemmille peleille): kivi on pelaajan oman hahmon kädessä. Ote sovitetaan
  jokaisen kiven verkkoon (kiven pisin akseli kämmenen poikki, sormet leveyden ympäri), vartalo nojaa niin, että käsi
  yltää, ja katse seuraa kättä. Kädessä kivi lepää avoimella kämmenellä silmän edessä, jotta sen laadun näkee.
  Avainasennot (lepo, tartunta, nosto, tutkiminen, sanko, heitto) on haettu testillä niin, että nivelet pysyvät rajoissa
  (`--osa=kadet --haku`, `--osa=kattavuus`, `--osa=kalibrointi`, `--osa=lepo`), ja testi seuraa kättä myös asentojen
  välillä ruutu ruudulta (`liike`-rivit).
- **Ruudulla vain käyttöliittymä:** laskuri (isot ja pienet, tai pois otetut ja paikalleen ladotut), kerronta laatikossa
  ja näppäimet `hint_bar.gd`:llä asetusten mukaan. Tähtäimen alla oleva kivi korostuu; kiukaassa tyhjän paikan näyttää
  haamukivi (`shaders/haamukivi.gdshader` ja `haamukivi_reuna.gdshader`: läpikuultava kivi, jolla on valoisa ja varjoisa
  puoli ja ääriviiva; punertava, jos kivi ei siihen käy).
- **Tehosteet maltilla:** hiekkapöly nostaessa, molskahdus ja renkaat vedessä, kivipöly ja lohkot murenevasta kivestä,
  kolahdus sankoon ja kiskoille. Ei tärinää.
- **Huutelu:** Santtu neuvoo rannalla kasan vierestä ja saunassa ovelta (`RIVIT`), jos hän on paikalla; muuten ohjeet
  tulevat kerrontana (`KERRONTA`).

## Savusaunan tervaus (2026-12-25)

Savusaunan korjauksen neljäs vaihe 3D:nä oikealla seinällä (`terva_game.gd`). Esikuvat (haettu 2026-12-25; kuvia ei ole
pelissä): [K-Rauta: tervaharja 200 x 100](https://www.k-rauta.fi/tuote/tervaharja-sokeva-32015017-200x100-valkofiiberi/6414860150173),
[Prisma: tervasivellin](https://www.prisma.fi/tuotteet/100060641/cel-tervasivellin-100060641) ja
[Virtasen terva, tuoteseloste](https://www.virtasenmaalitehdas.fi/app/uploads/2025/10/Tuoteseloste_Virtasen-TERVA.pdf)
(ohut kerros, puun syiden suuntaan). Sangon etiketti on keksitty, ei oikea merkki.

- **Hirret** (`hirsi.gd`, `shaders/hirsi.gdshader`): savusaunan seinät on ladottu oikeista pyöröhirsistä (ennen lieriöitä
  seinän pinnassa). Jokaisella hirrellä on oma siemenensä: mutkat, oksat, kuivumishalkeamat ja harmaantuneet laikut;
  päissä vuosirenkaat ja säteittäiset halkeamat, nurkissa ristikkäiset päät. Sama varjostin piirtää tervan: puun syyt
  kuultavat läpi, tuore kalvo kiiltää, ja paksu kohta on lähes musta. Pikseliä kapeampi halkeama haalenee eikä kohoa
  (muuten kiiltävä terva välkkyi pisteinä sen kohdalla).
- **Tervakalvo** (`tervakalvo.gd`): seinällä on oma karttansa, johon harja jättää kalvon paksuuden, vedon suuntaiset
  raidat, reunat, läiskät ja valumat. Kartta talletetaan (`terva_kartta`), joten kesken jäänyt seinä näyttää pelin
  ulkopuolellakin siltä, miltä se jäi. Terva ei enää piirry hirrenpäiden ulkopuolelle.
- **Välineet** (`tervavalineet.gd`, `shaders/tervaharja.gdshader`): leveä harja, jonka karvat painuvat hirren muotoon ja
  taipuvat vetoa vastaan (kuiva karva on vaalea, kastettu tumma ja märkä), 9 litran peltisanko etiketteineen, sanka
  puurullalla, kylkeen valunutta tervaa ja reunalla pyyhkäisyn jälki; kansi telineellä. Teline seuraa rinnettä: pukkien
  jalat ja pölkky ulottuvat maahan.
- **Omat kädet:** harjan runko on vinossa varressa (`VINO`), jotta karvat ovat seinää vasten ilman, että ranne vääntyy.
  Vartalo nojaa katseen suuntaan juuri sen verran, että käsi yltää. Nopeassa liikkeessä harja pysyy kädessä
  (`oma_kadet.gd kadessa`), vaikka käsi jäisi tähtäyksestä. Kasto on haettu testillä koko liikkeen matkalta
  (`--osa=kastohaku`): harjan kärki, molemmat kädet, sangan ja sangon läpimenot, oma vartalo ja hengitys. Kyykyssä sanko
  lasketaan telineelle.
- **Ruudulla vain käyttöliittymä:** edistyminen ja valumien määrä, harjan kuormamittari (harjan kuva, jonka karvat ovat
  tervassa) ja näppäimet `hint_bar.gd`:llä asetusten mukaan.
- **Tehosteet maltilla:** valuman kärjessä roikkuu pisara, hutaisusta lentää muutama pisara, tervan pinta sangossa
  heilahtaa kastettaessa. Ei tärinää.
- **Huutelu:** Santtu seisoo ylärinteessä ja neuvoo sieltä (`RIVIT`), jos hän on paikalla.

## Savusaunan räppänä ja ovi (2026-12-25)

Savusaunan korjauksen viimeiset vaiheet 3D:nä: takaseinän savuluukku (`rappana_game.gd`) ja terassin ovi (`ovi_game.gd`).
Osat ovat `saunaovi.gd`:ssä ja työkalut `tyokalut.gd`:ssä. Esikuvat (haettu 2026-12-25; kuvia ei ole pelissä):
[Habo: koukkusarana 214](https://habo.com/fi/valikoima/saranat/koukkusaranat/koukkusarana-55632),
[Pisla: takosarana 7030/400](https://www.pisla.fi/tuotteet/heloitukset/saranat/takosaranat/takosarana-7030-400-musta-10906050),
[Sampsa Lehto: savusaunan rakentaminen (Theseus)](https://www.theseus.fi/bitstream/handle/10024/116311/Lehto_Sampsa.pdf?sequence=1),
[Matthew O'Loughlin, opinnäytetyö (Theseus)](https://www.theseus.fi/bitstream/handle/10024/169269/Oloughlin_Matthew.pdf?sequence=2&isAllowed=y),
[Hirsiperinne: savusauna](https://hirsiperinne.com/savusauna/) ja
[Saunologia: Suvikallion sauna](https://saunologia.fi/suvikallion-sauna-esittelyssa/). Lähteissä ei kerrottu räppänän saranoinnista
eikä tuennasta, joten luukun yläsaranat, kääntösalpa ja tukikeppi ovat omaa suunnittelua.

- **Räppänä:** aukko on sahattu kahden ylimmän hirren läpi (`mokki.gd RAPPANA`), ja siinä on karmi, vesilauta, lautaluukku
  takosaranoilla, kääntösalpa, vedin ja naulassa riippuva tukikeppi. Avoimesta luukusta näkyy nokinen sauna.
- **Ovi:** lautaovi, jossa on vaakapienat, vinotuki, puuvedin ja kaksi koukkusaranaa: silmä istuu tapissa, ja koukun levy on
  kolmella kansiruuvilla pielessä. Rikkinäisenä yläkoukku riippuu silmän varassa ja oven vapaa nurkka lepää kannella.
  Sama kallistus tulee kiilan paksuudesta (`ovi_game.gd kallistus`), joten ovi, kupla ja kiila sopivat aina yhteen.
- **Lauta** (`shaders/lauta.gdshader`, `siemen`): jokaisella laudalla on omat syynsä. Ruoste on saranan aineen säätö
  (`aseta_ruoste`): öljytty sarana tummuu ja kiiltää himmeästi.
- **Työkalut** (`tyokalut.gd`): vasara (sama kuin laiturilla), räikkä, öljykannu, vatupassi (kupla liikkuu oikean kallistuksen
  mukaan) ja koivukiila.
- **Omat kädet:** vartalo nojaa juuri sen verran, että käsi yltää työkaluun (`oma_kadet.gd nojaa`), joten käsi ei jää irti
  vetimestä, kun luukku tai ovi liikkuu. Kiilaa lyödessä vartalo pysyy iskun ääriasennossa, ettei se nytkähdä vasaran mukana.
- **Ruudulla vain käyttöliittymä:** vatupassin lasi suurena ja iskun voima, ruuvin kireys ja kolme kantaa, öljytipat,
  heilunnan tahti ja näppäimet `hint_bar.gd`:llä asetusten mukaan.
- **Tehosteet maltilla:** nokea tuprahtaa räppänästä, kiilasta lentää muutama tikku, kova isku tärähtää hieman.
- **Huutelu:** Santtu neuvoo räppänällä pihalta ja ovella terassilta (`RIVIT`), jos hän on paikalla.

## Santun PA-laitteet (2026-12-25)

Kytkentä on 3D-peli tuvassa ensimmäisestä persoonasta (`pa_game.gd`): mikseri ja Walkman ruokapöydällä, pääte lattialla
kamalaatikossaan, kaiuttimet tolpissaan ja mikki jalassa. Laitteet ovat `keikkakamat.gd`:ssä ja johdot `pa_johto.gd`:ssä,
ja samat laitteet näkyvät tuvassa myös pelin ulkopuolella. Esikuvat (haettu 2026-12-25; kuvia ei ole pelissä, eikä
laitteissa ole oikeita merkkejä):
[Soundcraft Spirit Folio (Sound On Sound 1993)](https://www.muzines.co.uk/articles/soundcraft-spirit-folio/5496),
[sama mikseri, Music Technology 1993](https://www.muzines.co.uk/articles/small-but-perfectly-formed/10492),
[Peavey CS 800S:n ohjekirja](https://www.manualslib.com/manual/259884/Peavey-800s.html?page=3),
[Electro-Voice T52 -kaiutin](https://reverb.com/item/98160478-electro-voice-t52-90s-cloth) ja
[Speakon-liitin](https://en.wikipedia.org/wiki/Speakon).

- **Liittimet ovat oikeita:** XLR, jakki, minijakki, Speakon, laitevirta ja sukopistoke. Pistoke sopii vain omaan reikäänsä.
- **Johdot** kulkevat reittiverkkoa pitkin (`SOLMUT`, `VALIT`): pöydän takareunan yli, lattiaa pitkin ja jalkojen ohi, eivät
  kappaleiden läpi. Johto tulee pistokkeesta suoraan ulos, seuraa kättä viiveellä ja taipuu käden yli (`askel(delta, vaisto)`).
- **Omat kädet:** jokaisella liittimellä ja kytkimellä on oma otteensa (`OTTEET`), joka on haettu testillä niin, että käsi
  yltää eikä mikään sormi mene paneelin läpi (`pa_peli.gd --osa=mahtuu`). Vartalo nojaa kohteen mukaan.
- **Ruudulla vain käyttöliittymä:** kohteen nimi ja rengas, vaihe, hermot, tasomittari ja näppäimet `hint_bar.gd`:llä.
- **Huutelu:** Santtu istuu sohvalla ja neuvoo (`HUUDOT`), samoin muut lähellä olevat. Jos ketään ei ole, sama tieto tulee
  laatikkoon (`KERRONTA`), ja hermojen tilalla ovat sulakkeet.

## Talbot Horizonin korjaus (2026-12-25)

Korjaus on 3D-peli ammattikoulun pihalla ensimmäisestä persoonasta (`horizon_korjaus_game.gd`): sama romu, joka seisoo pihassa.
Moottoritila on `horizon_moottori.gd`:ssä, ja sen näkee myös pelin ulkopuolella (osat piirretään alle 30 metristä). Esikuvat
(haettu 2026-12-25; kuvia ei ole pelissä):
[Horizonin konetila (News d'Anciennes)](https://newsdanciennes.com/content/uploads/2022/11/Talbot-Horizon-par-News-dAnciennes-34.jpg),
[Horizon 1984](https://img.ukcardata.co.uk/w:1200/h:1200/q:85/ae/99/396125627448/396125627448-2.jpg),
[Horizon GL](https://www.clicacoches.com/wp-content/uploads/2018/12/talbot-motor-1-1024x681.jpg),
[Talbot Solara SX 1981](https://www.balsanencheres.com/uploads/auctions/311/1646131919-6.jpg) ja
[Simcan Poissy-moottori](https://en.wikipedia.org/wiki/Simca_Poissy_engine).

- **Osat oikeilla paikoillaan:** poikittainen moottori taaksepäin kallellaan, tulpat ja jakaja keulan puolella, hihna ja laturi
  ruudun vasemmalla, akku oikealla, pyöreä ilmanputsari takana ja jäähdytin edessä. Sytytysjärjestys 1-3-4-2 on oikea; se, että
  ykkönen on vauhtipyörän päässä, on oletus.
- **Osat liikkuvat oikeasti:** kengät ja johdot ovat taipuvia kaapeleita, laturi kääntyy nivelensä ympäri ja hihna oikenee
  kireyden mukaan (`kireys`), ja käydessä hihna pyörii.
- **Omat kädet:** räikkä, harja, akun kahva, kaapelikenkä, tulpanhattu ja kanki ovat kukin oma otteensa (`TANGOT`, `PINSETIT`), haettu
  testillä nivelrajoissa. Vartalo nojaa työkalun ääriasentojen mukaan, ja selkä suoristuu akkua nostettaessa.
- **Ruudulla vain käyttöliittymä:** vaiheet, mokat, tehtävä, osan nimi ja rengas, kireysmittari ja näppäimet `hint_bar.gd`:llä.
- **Huutelu:** Masa, Pertza, Make ja Jipe seisovat auton ympärillä ja neuvovat (`HUUDOT`). Jipe valaisee hallilampulla.

## Perhonsidonta (2026-12-26)

Perhonsidonta on 3D-peli Linnanvirran rannan omassa pöydässä ensimmäisestä persoonasta (`perhonsidonta_game.gd`, pöydän tavarat
`perhotarvikkeet.gd`, perho `perho_malli.gd`). Esikuvat ovat Suomen Metsästysmuseon kuvia perhonsitojista ja puristimesta (ks.
`tekijanoikeudet.md`).

- **Perho syntyy kuitu kuidulta:** lanka on kierroksia varren ympärillä, häkilä, kehrä ja marabou ovat kuituja
  (`perho_kuitu.gdshader`). Löysä kierros, sivuun jäänyt sulka, katkenneet kuidut ja tukkeutunut silmä näkyvät valmiissa perhossa,
  ja rannalla heitetään sama perho.
- **Omat kädet ja oikeat työkalut:** koukku haetaan lokerosta, puristin kiristetään, lankapidin, sulkapihdit, sakset ja lakkaneula
  otetaan huovalta ja palautetaan siihen. Otteet on haettu testillä nivelrajoissa (`OTTEET`, `--osa=hae`).
- **Kamera** (`_kuvakulma`): pöytä ja Reijo, laatikko, puristin, perho lähellä ja lopuksi perho profiilissa Reijo taustalla.
  Syväterävyys pehmentää joen vain lähikuvissa.
- **Tarkkuus:** peli ja pöytä ovat sidonnan ajan tarkalla näyttämöllä (`tarkka_nayttamo.gd`), ranta ja Reijo piirretään taustaksi.
- **Reijo** katsoo ensin sitojaan ja sitten perhoa, neuvoo joka vaiheessa ja antaa tuomion. Muutkin lähellä olevat huutelevat.

## ATK-alkeet (2026-12-26)

ATK-kurssi on 3D-peli pääkirjaston ATK-luokassa saman koneen ääressä, jolle pelaaja istuu (`atk_game.gd`, kone `mikro386.gd`, näyttö
`atk_ruutu.gd`). Luokan muut koneet ovat samaa mallia. Esikuvat ks. `tekijanoikeudet.md`.

- **Näyttö on oikea ruutu:** 640 × 480 -virtuaalinäyttö (SubViewport) piirtyy kuvaputken lasiin (`kuvaputki.gdshader`): BIOS, latauskuva,
  ikkunat, valikot, tiimalasi ja DOS-kehote. Tehtävät tehdään siinä samalla hiirellä ja näppäimistöllä, jotka ovat pöydällä.
- **Kaikki liikkuu oikeasti:** hiiri matolla johtoineen, hiiren napit, näppäinten hatut (`nappaimet.gdshader`), virtakytkin, aseman luukku
  ja levyke, joka on aluksi väärin päin.
- **Kädet:** etusormi osuu painettuun näppäimeen, ja toinen käsi väistää, etteivät kädet mene ristiin (`KASIVALI`). Otteet ja sormien
  kulmat on haettu testillä niin, ettei käsi mene pöydän, tornin tai näppäinten sisään.
- **Luokka mukana:** Eino osoittaa hiirellään näyttöä, Raija neuvoo joka tehtävässä ja antaa lopuksi paperitodistuksen, jossa on
  kirjoitettu nimi.
- **Kupla ei peitä työtä:** näytön, näppäimistön, hiiren ja kasvojen paikat ruudulla lasketaan (`_hud_esteet`).

## Lottokuponki (2026-12-26)

Lottokuponki täytetään 3D-pelinä K-Marketin Veikkaus-pisteellä ensimmäisestä persoonasta (`lotto_kuponki.gd`, painatus `lotto_paperi.gd`,
esineet `lotto_esineet.gd`, teline `myymala.gd kuponkipiste`). Esikuvana on lottokuponki vuodelta 1993 (ks. `tekijanoikeudet.md`).

- **Kuponki on oikean kokoinen** (22,0 x 10,7 cm): kaksitoista ruudukkoa, ajastusmerkit, Jokeri ja pikapeli. Kamera tarkentaa ruudukkoon A,
  jolloin numerot ovat ruudulla yli 40 px välein.
- **Säännöt tulevat kupongista:** merkki on pystyviiva sinisellä kuulakärkikynällä, ja virheestä otetaan uusi kuponki. Vanha rypistyy
  kourassa palloksi (`kuponki.gdshader`) ja jää tason laitaan muiden viereen.
- **Kynä on kuulaketjussa**, joka roikkuu painovoimasta, laahaa tasoa ja seuraa kynää (`lotto_esineet.gd ripusta`).

## EU-lomake (2026-12-26)

EU-tukihakemus täytetään 3D-pelinä Kaisuan pirtin pöydän ääressä ensimmäisestä persoonasta (`eu_lomake_game.gd`, paperit
`eu_paperit.gd`, esineet `eu_poyta.gd`, isäntä ja emäntä `eu_vaki.gd`, huone `pirtti.gd`). Esikuvina ovat pohjoispohjalaiset tuvat ja
Lamminahon talo Vaalassa (ks. `tekijanoikeudet.md`).

- **Kynä jättää lyijyä** (`lyijykyna.gdshader`): käsiala piirtyy viiva kerrallaan kärjen mukana paperin karheuteen, ja kumi haalistaa
  viivan ja jättää tahran. Kumi on kynän päässä: käsi pyöräyttää kynän sormissaan ympäri.
- **Luvut ovat paperilla, eivät ruudulla.** Mittaukset luetaan ruutuvihkosta ja lomake täytetään sen viereen. Ruudulla on vain
  rivien tilanne ja näppäimet.
- **Isäntä on pelin tuomari:** ottaa lomakkeen peukalon ja sormien väliin, siirtää sitä kauemmas tarkentaakseen, saa lasit otsalta nenälle,
  epäilee väärää kertaluokkaa, allekirjoittaa ja panee paperin kuoreen. Tulos tulee vasta kirjeessä, joten peli ei juhli.
- **Kädet kiertävät pöydän reunan:** isännän kyynärpäät on haettu testillä niin, että varsi kulkee reunan yli eikä pöytälevyn läpi.

## Bingo (2026-12-26)

Bingoilta on 3D-peli City Bingon salissa ensimmäisestä persoonasta (`bingo_game.gd`, sali `bingohalli.gd`, säännöt `bingo_arvonta.gd`,
lippu `bingo_lippu.gd`, numerotaulu `bingo_taulu.gd`). Esikuvina ovat 1980-luvun suomalaiset bingohallit (ks. `tekijanoikeudet.md`).

- **Lippu on paperia ja leima mustetta** (`bingopinta.gdshader`, `bingomuste.gdshader`): läikikäs läpikuultava jälki jää siihen, mihin kärki
  osui, myös vinoon ja väärään ruutuun. Käytetty lippu vedetään syliin, ja alta paljastuu toisen kierroksen vihreä lippu.
- **Sali pelaa mukana:** viisi pelaajaa leimaa omia lippujaan, kuuluttaja nostaa pallon pöntöstä, ja numero syttyy seinän tauluun ja
  jalustan näyttöön. Voittaja nostaa kätensä, ja väärä huuto kääntää kaikkien päät.
- **Emäntä tuo palkinnon** kävellen palkintopöydältä ja laskee sen pöytään: kahvipaketti ja lenkkimakkara tai ostokortti.
- **Kädet:** tussiotteen kiertymä, hartioiden paikka ja kyynärpää on haettu testillä niin, että kärki yltää joka ruutuun kärki paperissa
  ja koholla, eikä käsi peitä kohderuutua. Oma vartalo pysyy paikallaan, vaikka katse nousee saliin (`_omat.kaanto = 0`).
- **Katse kulkee ihmisen tavoin:** emännästä salin eteen ja siitä lippuun, koska suora kääntö pyyhkäisisi oman olkapään läpi.

## Filmin liimaus (2026-12-26)

Filmin liimaus on 3D-peli Kino Kalevalan projektorikärryllä ensimmäisestä persoonasta (`kino_liimaus_game.gd`, puristin, filmi,
teippi ja työvalo `filmipuristin.gd`). Esikuva on italialainen teippipuristin, jollaisia oli elokuvakerhoilla (ks.
`tekijanoikeudet.md`).

- **Oikea työ:** palanut pää terän yli ja reiät tappeihin, leikkaus, teippi sauman yli, kahva alas (leikkaa ja rei'ittää teipin),
  filmi nurin ja sama toiselta puolelta, lopuksi sauma kangasta vasten. Ohjeet ovat esineissä: renkaat tappien kohdalla, viiva
  terän kohdalla ja vihreä alue teipin pään kohdalla.
- **Filmi** (`filmi16.gdshader`): 16 mm:n reiät, ruudut, palanut reuna ja taipuma. Leikatut ja hukatut ruudut näkyvät valmiissa
  saumassa, samoin vino teippi (`liimausteippi.gdshader`).
- **Kädet:** otteet haettu testillä nivelrajoissa (`OTTEET`, `kahvaote`). Lähikuvassa hartiat eivät seuraa kameraa vaan ovat
  omassa paikassaan joka rajaukselle (`SIIRTO`, `_hartiat`), muuten käsi ei yletä kahvaan. Kärryn kansi ulottuu projektorin
  oikealle puolelle, jotta vasen käsivarsi mahtuu projektorin viereen.
- **Huutelu:** kerholainen seisoo projektorin vieressä ja neuvoo, ja yleisö huutelee katsomosta.

## Hedelmäpeli (2026-12-26)

Hedelmäpeli on 3D-peli Siitarin omassa koneessa ensimmäisestä persoonasta (`hedelmapeli_game.gd`, kone `potti_kone.gd`, mitat
`potti_mitat.gd`, säännöt `hedelma_voitot.gd`). Esikuva on RAY:n Potti, joita oli kauppojen ja baarien nurkissa 1990-luvun alussa
(ks. `tekijanoikeudet.md`).

- **Rullat ovat rullia:** kolme lieriötä, joilla on 25 symbolin nauhat. Tulos luetaan siitä, mikä nauhalla näkyy, ja voittotaulu
  paneelissa on piirretty samasta taulukosta, josta peli laskee voiton.
- **Kone kertoo tilanteen:** voittolinjat, taulun rivi, napit ja numeronäytöt palavat koneessa. Ruudulla on vain raharivi ja näppäimet.
- **Omat kädet:** kämmenellä on pelaajan markat, oikea käsi noukkii kolikon ja työntää sen rakoon, painaa oikeaa nappia ja
  kahmaisee voiton kourusta. Etusormi odottaa sen napin päällä, jota viimeksi painettiin.
- **Kamera** (`RAJAUS`): koko kone, raha, rullat, jännitys (kaksi samaa, kolmas pyörii), tuplaus, voitonmaksu ja kouru. Hartiat
  siirtyvät kuvakulman mukaan (`HARTIAT`), jotta käsi yltää ja kyynärvarsi mahtuu rinnan editse.
- **Säännöt ovat oletus:** panosten määrää, voittosummia, lukituksen ja tuplauksen sääntöjä ei löytynyt lähteistä (V-872).

## Pajatso (2026-12-26)

Pajatso on 3D-peli baarin omassa koneessa ensimmäisestä persoonasta (`pajatso_game.gd`, kone `pajatso_kone.gd`): sama kone, joka
seisoo Siitarin, Dominon ja Kympin paikan seinällä. Esikuvat ovat museoiden koneita (Finna, ks. `tekijanoikeudet.md`), tärkein
Satakunnan Museon RAY:n markan pajatso vuodelta 1982.

- **Kolikko on oikea:** rata lasketaan laudan omilla nastoilla, porteilla ja ohjureilla (`Kone.janat`), kolikko putoaa siihen putkeen,
  johon se näkyy putoavan, ja putkien kolikot ovat koneen varanto. Voitto otetaan voittaneen raon putkista, kolikot putoavat kouruun
  (`kolikkokasa_3d.gd`), ja tyhjä putki ei maksa.
- **Omat kädet:** kämmenellä on pelaajan markat, oikea käsi syöttää kolikon, jännittää tapin, vääntää vaihtokoneen nupin ja vetää
  vivusta. Otteet on haettu testillä nivelrajoissa (`OTTEET`, `--osa=hae`).
- **Kamera** (`RAJAUS`): koko kone, syöttö, lyönti, vaihto ja maksu; pudotessa se seuraa kolikkoa.
- **Isäntä vahtii:** kolmannesta tiltistä isäntä on tullut koneen viereen
  (`_isanta_viereen`: ensimmäinen vapaa paikka, johon näkee).
- **Huutelu:** lähellä olevat asiakkaat neuvovat ja kommentoivat (`HUUDOT`), isäntä puhuu vain omia rivejään.
- **Palautus** mitattiin 3000 kolikolla: satunnainen voima palauttaa noin 73 %, keskirakoon tähtäävä tarkka lyönti (voima 0,62)
  hieman yli panoksen.

## Kuvakirkon maalaukset (2026-12-26)

Yksityiskohtien etsintä on 3D-peli kirkkosalissa (`kuvakirkko_game.gd`, holvi ja maalaukset `kuvakirkon_holvi.gd`, `kiikari.gd`,
`kuvakirkko_esite.gd`). Kävelyn kamera katsoo ylhäältä leikattuun saliin; peliin vaihtuvat ehjä holvi, alttariseinä ja oviseinä
(`retki_paltaniemi.gd sisalta`).

- **Maalaukset** ovat oikean kirkon. Tekstuuri on maalin heijastavuus valkoiseen lautaan nähden, ja `seinamaalaus.gdshader` kertoo
  sillä valaistun lautapinnan: lautojen saumat, varjot ja taskulampun valo näkyvät maalauksen läpi.
- **Kädet:** esite on pinsettiotteessa ja kiikari `Ote`-otteessa. Kyynärpäiden suunnat on haettu niin, ettei nivelkorjaus käännä niitä
  (`--osa=haevakaa`), kun katse nousee ja kiikari liikkuu.
- **Kiikari** nousee silmille 0,45 sekunnissa; kuva käy mustana, kun okulaarit ohittavat kameran, joten malli ei leikkaudu ruudulla.
- **Suntio** seuraa pelaajaa katseellaan, tuntee väärätkin eläimet ja osoittaa viimeisellä vihjeellä kohteen oikealla valokeilalla.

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

`tools/testit/minipelit_3d.tscn`, `minipelit_pihatyot.tscn`, `riemu.tscn` ja `kalat_kuvat.tscn`, ks.
[kehitys.md](kehitys.md). Ympäristömuuttuja `RIEMU_KUVAT=<kansio>` ottaa missä tahansa kohtauksessa kuvan jokaisesta
juhlinnasta (0,7 s ja 1,5 s) ja tulostaa, missä kohdassa ruutua juhlijat ovat (`RIEMU rajaus`).

## Lavastuksista pelimaailmaan (2026-12-26)

Neljä peliä oli 3D:nä omassa lavastuksessaan (`minilavastus.gd`). Ne siirrettiin oikeille paikoilleen yksi kerrallaan.

- **Rantajalkapallo Kalajoen kentällä** (`rantapallo_game.gd`, `retki_kalajoki.gd`): peli on rannan lapsi ja käyttää samaa
  palloa, maaleja, vastustajaa, maalivahteja ja katsojia, jotka kentällä näkyvät ennen peliä. Mitat (`KENTTA`, `PUOLI`,
  `MAALI_*`) ovat rannan vakioita, ja peli lukee ne sieltä. Sivukuvan sijaan kentällä liikutaan vapaasti, ja kameran etäisyys
  lasketaan niin, että pallo on vähintään 40 px ja lähin maali kokonaan kuvassa.
- **Tasapaino simuloimalla:** `rantapallo_game.gd simuloi(n, siemen)` pelaa otteluita ilman piirtoa. Ilman maalivahteja
  ottelu kesti 25 s; vahtien kanssa noin kaksi minuuttia, ja pelaajan paikalla oleva tekoäly voittaa kaksi kolmesta.
- **Hahmojen väli** (`VALI`, 0,78 m) mitoitettiin juoksuasennon käsien ja polvien mukaan, ja testi ajaa läpimenotarkistuksen
  kaikille kahdelletoista näkyvälle hahmolle alussa, vahdin otteessa ja voittohetkellä.
- **Hiidenportin kiipeily rotkon seinällä** (`rotko_game.gd`, `hiidenportti_seina.gd`, `retki_hiidenportti.gd`): seinä on
  osa paikkaa ja näkyy portilta ennen peliä. Pinta lasketaan yhdestä funktiosta (`pinta_z`), jota käyttävät sekä verkko että
  kiipeäjän jalat, joten varpaat osuvat kallioon ilman läpimenoa. Seinän lohkaretahot ovat aina etutason takana, ja otteet
  ovat omia kiviään tasossa.
- **Kädet ja jalat:** ranne tulee otteen paikasta, jalka pysyy paikallaan ja astuu vasta, kun vartalo on noussut. Köysi
  taittuu hyllyjen reunojen yli eikä kulje kallion läpi.
- **Reitit ja vaikeus laskemalla:** `rotko_tasapaino.gd` käy läpi kaikki käsiparit, joihin seinällä voi päätyä, ja vaatii
  jokaisesta reitin ylös. Simuloitu tarkka pelaaja ei putoa, hutiloiva putoaa keskimäärin 0,7 kertaa nousussa.
- **Uintikilpailu Oulujoessa** (`uinti_game.gd`, `uinti_malli.gd`, `krooli.gd`, `ponkkari.gd`): ponkkarilaituri torneineen on
  pysyvä osa lavan niemen rantaa (`vaala.gd _build_ponkkari`), esikuvina Finnan valokuvat 1950-luvun uimalaitureista. Peli on
  Vaalan lapsi laiturin kehyksessä (`ponkkari_tf`): +X on uintisuunta. Köydet, maalilautta ja lakanat tulevat kisan ajaksi.
- **Läpikuultava lähivesi** (`uinti_vesi.gdshader`): joen pintaan leikataan pelin ajaksi aukko (`water_aukko.gdshader`), jonka
  täyttää tarkempi vesi: uimari näkyy pinnan alta ruskeaan humukseen himmentyen, ja pinnassa ovat vanavesi, vaahto ja renkaat.
  Reunoilla kuvio muuttuu ympäröiväksi vedeksi, joten sauma ei näy. Ruudun syvyys luetaan eri tavalla Vulkanilla (0–1) ja
  OpenGL:llä (muunnos välille -1–1, `CURRENT_RENDERER`); ilman muunnosta selaimessa näkyi suora sauma ja vesi oli lasia.
- **Kuvaa myös selaimen piirrolla:** uusi varjostin tai paikka ajetaan kerran OpenGL:llä. `aja.sh` käyttää komentoa `$GODOT`, joten
  pieni käynnistin (`exec godot --rendering-method gl_compatibility --rendering-driver opengl3 "$@"`) riittää.
- **Krooli laskemalla:** käden rata on taulukko vaiheen mukaan, ja veto alkaa näppäimestä, joten kädet liikkuvat pelaajan
  tahdissa. Vartalo kiertyy, pää kääntyy hengittäessä ja jalat potkivat. Pään korkeus vedestä mitataan testissä; edellisen
  vaiheen selän taivutus (`set_override`) on nollattava, muuten pää jää veden alle.
- **Räkäleima lavan pihalla** (`rakaleima_game.gd`, `ihokuva.gd`, `leima_iho.gdshader`): Marko istuu vihreän mopon selässä kädet
  tangolla, Sami seisoo vieressä ja Minna istuu kivellä myös ennen peliä (`vaala.gd _build_yard_teens`). Peli on heidän
  paikkansa (`yard_root`) lapsi. Kamera on pelaajan silmissä: ensin lähikuva leimasta, sitten Markon kasvot ja käsi samassa
  kuvassa, ja painettaessa lähempää, mutta vain kun Marko katsoo muualle.
- **Leima on ihossa, ei tarrana sen päällä:** `ihokuva.gd` tekee palan hahmon oman käden verkosta samoilla luupainoilla, joten
  kuva taipuu käden mukana. Varjostin jättää huokoset vaaleiksi, suttaa liikkeen suuntaan ja levittää liian märän.
- **Peilikuva syntyy geometriasta:** jäljen kuvakoordinaatit lasketaan kahden käden kehyksistä kosketuksen hetkellä
  (`siirra`). Kämmeneen tulee peilikuva ja toiseen käteen oikein päin oleva leima ilman erikoistapausta, ja hutiin painettu
  leima jää vinoon tai vajaaksi.
- **Käsi käden päällä laskemalla:** nosto lasketaan kummankin käden paistetuista verkoista (`_valys`), ja vartalon kierto,
  kyynärpään suunta ja sormien kulmat on haettu niin, että nivelet pysyvät rajoissa (testin osa `mitat`). Osoittimen säde
  lasketaan aina samasta rajauksesta, ettei kameran zoomaus liu'uta kättä painalluksen aikana.
- **Rasvanapin maistaminen** (`rasvanappi_maisto.gd`): sarjan viimeinen 2D-kuva on nyt 3D:nä hallissa. Häviäjän oma hahmo on
  polvillaan takaseinän edessä, ja taskulampun kiila on ainoa valo. Rajaus lasketaan olkapäistä ja huulista: kuvassa ovat vain
  kasvot, hartiat ja käsi. Huulten, nenän ja posken paikat mitataan paistetusta verkosta, joten rasva osuu jokaisen kasvoihin.
- **Vain se näytetään, mikä on hauskaa:** oma sormi näkyy, mutta arvaajan sormen maistaminen on pilkkopimeässä pelkkinä ääninä,
  ja lamppu syttyy ilmeeseen. Reaktio on jokaisella oma (`REAKTIOT`), ja muut nauravat pimeästä.
- **Kermamansikka** (`rasvanappi_kermamansikka.gd`, `mansikka.gd`): marja on kahdesta umpinaisesta palasta, joten puraisu paljastaa oikean
  päätypinnan (vaalea ydin, punainen reuna). Marjan ja kermasormen paikat lasketaan huulista, ja otteiden asennot on haettu niin, ettei
  nivelrajoja tarvitse korjata (`--osa=haelepo`, `haeantaja`). Arvaajasta näkyy vain käsivarsi, ja testi laskee sen.
- **Ruskeat jäljet** kermassa ja margariinissa (`rasva_aine.gd`, `rasvajaljet.gdshader`): raidat ja pisteet lasketaan kappaleen omista
  koordinaateista, joten kuvio pysyy rasvassa käden liikkuessa. Raidan pitää olla vähintään noin 2 kuvapistettä leveä, muuten se katoaa pelin koossa.
- **Pieni esine, iso merkitys:** lattian mansikka on ylhäältä kuvattuna 6,5-kertainen ja hehkuu himmeästi, konttaajan silmistä 1,7-kertainen.
