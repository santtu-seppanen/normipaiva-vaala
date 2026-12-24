# Kasvojen ilmeet

Tehty 2026-12-22. Päähahmoilla (pelaaja, Santtu, Helena, Sinikka, Korpi-Kalle) ja nimetyillä sivuhahmoilla (ks. Kenellä
on kasvot) on kasvot kaikkialla pelissä: silmät räpyttävät, suu liikkuu, kun hahmo puhuu, ja ilme tulee repliikistä ja
tapahtumista (ks. Pelissä). Muilla hahmoilla kasvot ovat liikkumattomat. Avoimet puutteet ovat tiedostossa
[avoimet-viat.md](avoimet-viat.md) (osio Kasvojen ilmeet).

## Kenellä on kasvot

Nimetyt hahmot käytiin läpi yksitellen 2026-12-22 (käyttäjä päätti jokaisesta), ja sen jälkeen lisättiin roolihahmot, jotka
näkyvät lähikuvissa. Kasvot on 77 hahmolla; tunnus suluissa.

- **Päähahmot:** pelaaja, Santtu, Helena, Sinikka, Korpi-Kalle.
- **Vaala:** Roivainen (`roivainen`, `Ratsia.COP`), Janttu, kauppa-auton Eila, marjanostaja Toivo, kirjastoauton Maire, vastaanoton Marjatta, Dingo-yhtye (neljä
  jäsentä, `dingo1`–`dingo4`), Aarne, Reiska, Kake, Jere, amikset Masa, Pertza, Make (`make_amis`) ja Jipe, mopopojat
  Tunturi-Jani ja Pakoputki-Pete, Salmisen Sepi, Hevari-Tero, Sivikki-Timo, Katja, Sari, Joni, Esa, Minttu, Verotoimiston
  Raimo (`vero_raimo`), Pannu-Sulo (`sulo`), Raimo, Arto, Pekka, Pentti.
- **Kajaani:** Tero, työnjohtaja Pöllänen (`pollanen`), kouluttaja Raija, Routasielun Pete, Jonna ja rumpali Make
  (`make_rumpali`), Video-Kainuun Kimmo, Kirppis-Aili, Hilma-mummo (`hilma`), teinit Jani ja Tiina-Mari, opettaja Hilkka,
  Jarno, Tiina ja Jussi, alokas Kemppainen, jäänhoitaja Kauko, muikkukeiton Aune, jääkäri Heikkinen, perhokalastajien
  Reijo (`perho_reijo`; vahtimestari Reijo, jota ei enää ole kartalla, on `reijo`), partion konstaapeli (`partio_kajaani`,
  `Ratsia.PARTIO`), teatterin Hilma
  (`hilma_teatteri`) ja Matti, Lönnrot (Karolineburg), reserviläiset Huotari, Pasanen ja Korhonen, Titty Twisterin
  tanssija Tiffany (`tiffany`, ks. Tanssijan ilmeet).
- **Lähikuvien roolihahmot:** Kaisuan isäntä ja emäntä (`isanta_kaisua`, `emanta_kaisua`; sadonkorjuun, kylvöjen ja
  talkoiden välianimaatiot), vääpeli Kyllönen (`kyllonen`, ammunnan loppuruotu), rasvanapin portsari (`rasva_portsari`,
  luukku: ilme seuraa katsetta `_eyes`), Megamantan myyjä (`manta_myyja`), paperimies ja opiskelija,
  sulkeisten kersantti ja luutnantti (`kersantti`, `luutnantti`) sekä valan komentaja ja esilukija (`komentaja`, `esilukija`).
- **Ei kasvoja (päätetty):** kirjastoauton Hilja, Anna-Liisa, Hannu-Matti sekä aseman odotussalin Rane, Make, Nisse ja Jonna.
  Nimettömiltä rooleilta (taksikuski, kauppias, baarimikot ja muut) ei kysytty.

## Pelissä

- **Kuka saa kasvot:** ulkonäön avain `"kuka"` (`Looks.PLAYER` "pelaaja", `Mokki.SANTTU_LOOK` "santtu", `Cutscene.HELENA`
  "helena", `Looks.SINIKKA` "sinikka", `korpikeittaja.gd KALLE` "kalle", `Looks.TERO` "tero" ja niin edelleen).
  `character.gd setup` liittää kasvot (`_kasvot`), joten hahmo saa ne jokaisessa paikassa, jossa se luodaan tästä
  ulkonäöstä tai sen kopiosta (saunan asu, minipelit, välianimaatiot). Uusi hahmo: lisää ulkonäköön `"kuka": "<tunnus>"`
  ja tunnus tauluihin `ilmeet.gd NIMET` (repliikin `Nimi: `) ja `PUHUJAT` (keskusteluavain). Tunnus on sama kuin
  repliikkien ääniryhmä (`assets/aanet/<ryhmä>`), jos hahmolla on oma. Rasvanapin pyyhehalli kopioi avaimen
  (`rasvanappi_game.gd BODY_KEYS`), ja sen oman hahmon (Sari) tunnus on pelaajarivin `"kuka"`.
- **Puhe:** kaikki pelin puhe kulkee `Sfx.speak`:n kautta (puhekupla `bubble.gd`, keskusteluikkuna `dialogue_box.gd`,
  välianimaation tekstitys `cutscene.gd _repliikki`). Se lähettää signaalin `puhe_alkoi(ryhma, teksti, kesto, puhuja)`,
  ja `ilmeet.gd etsi` valitsee kasvot:
  1. puhuja on solmu: sen kasvot;
  2. puhuja on paikka (kupla): kuplaa lähin hahmo kaikista hahmoista (ryhmä `hahmot_3d`, säde 1 m). Jos sillä ei ole
     kasvoja, ei kukaan puhu: kasvottoman repliikki ei liikuta vieressä seisovan suuta. Paikka ratkaisee ennen
     ääniryhmää, koska ääniryhmää lainataan (Hevari-Teron kuplilla on Pekan ääni, `villager.gd voice`);
  3. ääniryhmä on hahmon tunnus (`_repliikki("santtu", ...)`) tai repliikissä on etuliite `Santtu: `: se hahmo. Nimi
     haetaan taulusta `NIMET` (koko nimi, viimeinen sana ja väliviivan osat: "Alokas Kemppainen", "Kirppis-Aili"). Sama
     etunimi voi olla usealla (Tero, Make, Raimo, Hilma, Jani, Pete): se, joka on ruudulla; kahdesta kameraa lähempi.
- **Keskusteluikkuna:** `main.gd _talk_open` antaa ikkunalle hahmon (`puhuja`) ja keskusteluavaimen (`avain`), ja
  `Ilmeet.keskustelija` valitsee puhujan riveittäin: repliikin `Nimi: ` (ryhmäkeskustelut: "Timo: Moro!"), muuten hahmon
  omat kasvot, muuten avaimen hahmo taulusta `PUHUJAT`. Avainta tarvitaan, koska moni keskustelu avataan ilman hahmoa
  (hotellin vastaanotto, kurssiluokka, tutka, mopopojat). Ryhmän rivi ilman nimeä kuuluu rivin mukaan
  jollekin paikalla olevista, sama rivi aina samalle. Nimi voi olla vasta kerrontarivin jälkeen, ja keskusteluissa, joissa
  kaikki puhe on nimetty (`NIMETYT`: Tiinan ja Jussin hyvästit), rivi ilman nimeä on kerrontaa eikä liikuta kenenkään suuta. Pelaajan
  kasvot eivät koskaan puhu ikkunan rivejä.
- **HUD-viesti:** `main.gd _show_message` kutsuu `Ilmeet.viesti`: viesti muotoa `Reijo: "Ei se mitään."` liikuttaa sen
  hahmon suuta, jos hahmo on ruudulla. Muut viestit eivät tee mitään.
- **Suun liike:** jos repliikillä on äänitiedosto, puhe kestää sen pituuden ja suun avaus seuraa äänen voimakkuutta
  (repliikit soivat omalla väylällään `Puhe`, joka lähettää `SFX`:ään; `Sfx.puhe_taso`). Ilman ääntä suu liikkuu omassa
  tavutahdissaan tekstin pituuden verran (`puheaika`, noin 16 merkkiä sekunnissa). Laulu (♪) liikuttaa suuta, äänitehoste
  (`*pirr*`) ei.
- **Ilme repliikistä:** `tunne(teksti)` tunnistaa selvät merkit (nauru "hah hah", kipu "auts", kirosanat, hämmästys "?!"
  ja "mitä ihmettä", pahoittelu, epäily, kiitos ja tervehdys) ja asettaa ilmeen repliikin ajaksi (`hetki`). Muuten kasvot
  pysyvät neutraaleina.
- **Ilme tapahtumasta:** hahmon animaatio kertoo tapahtuman (`ANIM_ILMEET`): osuma ja kaatuminen (`Hit_*`, `Death*`) =
  tuska, lyönti (`Punch*`) = vihainen, tanssi (`Dance`) = hymy. Koodista: `hahmo.ilmeet.hetki("tuska", 1.5)`.
- **Kerrokset:** hetkellinen ilme (`hetki`, repliikin sävy) peittää perusilmeen (`aseta`), ja perusilme peittää animaation
  ilmeen. Puhe ja räpytys tulevat aina päälle.
- **Ruudulle piirretyt kuplat** (iltakivat `ilta_room.gd bubble`: myös Megamanta, disko, lettukestit, löylykisa, klonkku)
  kutsuvat joka ruudulla `Ilmeet.sano_hahmo(hahmo, teksti)`. Minipeli, joka asettaa oman kuplansa kerran (`_say`), kutsuu
  `Ilmeet.repliikki(hahmo, teksti)`: kirjastoauto (Maire), muikkukeitto (Aune), ammunta (vääpeli ja reserviläiset),
  tuppi, pitsahaaste (kokki), helikopterikisa ja sotilaskoti (sisar). Rasvanapissa luukun kupla menee portsarille
  (`rasvanappi_game.gd _door_step`) ja esittelyrivin tunnuslauseet sanojalleen (`_draw_lineup_tags`). Loput: V-558.

## Katse

Silmät kääntyvät (`scripts/katse.gd`): hahmo katsoo puhujaa tai lähintä hahmoa, joka on enintään 3,5 m päässä ja enintään 42°
sivussa pään suunnasta. Välillä katse käväisee sivussa, ja jos ketään ei ole edessä, se vaeltaa. Iso katseen siirto
räpäyttää silmät joka toinen kerta, ja yläluomi laskeutuu, kun hahmo katsoo alas. Pää ei käänny, joten silmä rajataan
26° sivulle, 14° ylös ja 20° alas. Yli 12 m päässä kamerasta suuntaa ei lasketa.

Silmämunan verkko ei pyöri: `shaders/mpfb_silma.gdshader` siirtää iiristä tekstuurissa (`katse`), jossa silmät on kuvattu
suoraan edestä. Ohjaus koodista: `hahmo.ilmeet.katso(kohde)` (hahmo, solmu tai paikka), `katso(null)` palauttaa oman valinnan.

## Tanssijan ilmeet

Titty Twisterin tanssijalla (`kajaani_baari_interior.gd STRIPPARI_LOOK`, sama ulkonäkö kabinetissa) on viisi omaa ilmettä
(`vietteleva`, `silmanisku`, `pusu`, `kauhu`, `helpotus`), ja ne vaihtuvat kohtauksen mukaan:

- **Lavalla** (`kaarmetanssi.gd _ilme`): tanssissa viettelevä, riisuessa hymy, heiton jälkeen silmänisku yleisölle ja
  tupsuissa nauru. Amatööri-illan esityksen ajan (tanssija seisoo sivussa) neutraali.
- **Maken kuristus:** ennakossa epäluulo käärmettä kohtaan, kuristuksessa kauhu, joka muuttuu tuskaksi hapen loppuessa,
  toipuessa ensin tuska (yskii, 2,5 s) ja sitten helpotus, loppuillan tanssissa hymy. Kiitos ja kutsu kabinettiin
  liikuttavat suuta (`kajaani_baari_interior.gd say`).
- **Kabinetissa** (`kabinetti_show.gd ILME`): sisään tullessa hymy, tanssissa, tuolin kierroksessa, kumarruksessa ja
  riisuessa viettelevä, kumarruksen pohjalla silmänisku, heitossa nauru ("Sopii sulle."), tupsuissa hymy, poskisuukossa
  pusu ja lähtiessä silmänisku repliikin perään. Repliikit liikuttavat tanssijan suuta (`Sfx.speak` puhujana tanssija).

`aja.sh scene kaarme_kuristus` tarkistaa ilmeet kanavien painoista (`KUR ilme` -rivit) ja ottaa kasvoista lähikuvat
(`_kur_ilme_*`).

## Miten se toimii

- Lähde on MakeHuman (CC0), joka tulee MPFB 2:n mukana: 34 käsin muotoiltua ilmeyksikköä
  (`data/targets/expression/units/caucasian`) sekä hampaat (`teeth_base`) ja kieli (`tongue01`) system assets -paketista.
  `tools/blender/ilmeet_data.py` (tavallinen Python, ei Blenderiä) pakkaa ne tiedostoon
  `assets/characters/mpfb/ilmeet.bin` (337 kt). Tekstuurit: `assets/characters/mpfb/tex/teeth.png`, `tongue01_diffuse.png`.
- **Hahmojen glb-tiedostoja ei muuteta.** `scripts/ilmeet.gd` lisää yksiköt rungon verkkoon Godotin muotoavaimiksi vasta,
  kun hahmolle pyydetään ilmeet. Rungon piste yhdistetään MakeHumanin perusverkon pisteeseen UV-koordinaatin mukaan, joten
  sama data käy kaikille ruumiintyypeille. Rungossa on viisi pintaa (iho ja erikseen mm. huulet): kaikki yhdistetään.
- Kulmakarvat ja ripset seuraavat rungon kolmea lähintä pistettä.
- Hampaat ja kieli ovat oma verkkonsa pääluussa (`IlmeSuu/Hampaat`). MakeHumanissa ne on sidottu perusverkon
  apugeometriaan; paikat ja yksikkösiirrot lasketaan valmiiksi `ilmeet_data.py`:ssä (vain `mouth-open` liikuttaa
  alahampaita ja kieltä), ja peli sovittaa ne hahmon suun seudun mittoihin. Verkko on piilossa, kun suu on levossa.
  Valo himmenee etuhampaista nielua kohti (`shaders/mpfb_suu.gdshader`), ja suuontelon iho tummennetaan
  (`mpfb_skin.gdshader`, CUSTOM3.r). Sama maski siirtää suuontelon ihon 12 mm taaemmas katselusuunnassa (`SUU_TAKSE`), joten
  se ei tule ohuen posken läpi, kun hymy, irvistys ja puheen avaus summautuvat.
  Vanhoilla vartaloilla huulet ovat ohuemmat ja taaempana, joten ylä- ja alahampaat siirtyvät taaksepäin mitatun eron
  verran (`_suun_verkko`, `taakse`), ja alaikenen piilossa oleva alareuna vedetään 6 mm taaemmas, ettei se tule leuan läpi.
- Jos rungon verkko vaihdetaan (asu, `restyle`), ilmeet rakennetaan uudelle verkolle seuraavalla ruudulla.
- Muotoavaimet ovat normalisoidussa tilassa ja taulut absoluuttisia: suhteellisessa tilassa kasvot tummuivat, koska
  Godot pakkaa normaalit yksikkövektoreiksi eikä nollasiirtoa voi tallentaa.

## Käyttö

```gdscript
const Ilmeet := preload("res://scripts/ilmeet.gd")
var ilm := hahmo.ilmeet          # päähahmolla valmiina (look.kuka); muille: Ilmeet.liita(hahmo), null jos ei MPFB-hahmo
ilm.aseta("nauru")               # perusilme: neutraali, hymy, nauru, vihainen, yllattynyt, surullinen, tuska, epaluulo,
                                 # vietteleva, silmanisku, pusu, kauhu, helpotus
ilm.aseta({"hymy": 0.5, "kulmat_ylos": 1.0})  # omat painot kanavittain (KANAVAT)
ilm.hetki("yllattynyt", 1.5)     # hetkellinen ilme, palaa perusilmeeseen
ilm.sano("Hah hah!")             # repliikki: suu liikkuu ja ilme tekstistä (peli kutsuu itse, kun hahmo puhuu)
ilm.puhu(2.5)                    # pelkkä suun liike 2,5 s
ilm.arvo("suu_auki")             # kanavan paino kasvoilla juuri nyt
```

Räpytys on päällä itsestään (`rapsytys`). Kanavia on 19 (`KANAVAT`), ilmeet ovat niiden yhdistelmiä (`ILMEET`).
Ensimmäinen `liita` runkotyyppiä kohden rakentaa verkot (noin 0,1 s); saman tyypin seuraavat hahmot saavat ne
välimuistista. Vaalan ja Kajaanin hahmot rakennetaan taustasäikeessä (`taustarakennus.gd`), joten välimuisteja käsitellään
vain `Lukko`:n kautta (`lukko.gd`).

## Testi

`tools/testit/aja.sh tscn tools/testit/ilmeet.tscn [--hahmot=santtu,sinikka] [--iso=nauru,tuska]` tekee koontikuvat
`<hahmo>_ilmeet.png` (ilmeet edestä, vinosta ja sivulta) ja `<hahmo>_kanavat.png` (jokainen kanava yksin) ja tarkistaa
numeroina, että jokainen kanava liikuttaa kasvoja ja että ilmeet palaavat rungon verkon vaihdon jälkeen.
`tools/testit/aja.sh --video tscn tools/testit/ilmeet.tscn --esitys` tekee videon räpytyksestä, ilmeiden vaihdosta ja puheesta.
`--muunnelmat` on säätöapu: suun lähikuva usealla painoyhdistelmällä rinnakkain (`MUUNNELMAT` testissä), josta ilmeen painot
valitaan. Naurun ja tuskan painot valittiin näin: pelkkä hymy ja avoin suu näyttää vain alahampaat, joten naurussa
ylähuulta nostavat `suu_ylos` ja `suu_rako` ja tuskassa `huulet_auki`.

`tools/testit/aja.sh tscn tools/testit/ilmeet_peli.tscn` testaa kytkennän pelin omilla ulkonäöillä: päähahmot saavat kasvot ja
nimetön sivuhahmo (taksikuski) ei, kupla, keskusteluikkuna ja ääniryhmä saavat oikean hahmon puhumaan (ja vain sen), sävy
tulee repliikistä, äänitiedoston pituus rajaa puheen, laulu, kaksi samaa hahmoa, piilotettu hahmo, osuma-animaatio ja asun
vaihto (`restyle`). Nimetyistä sivuhahmoista: sama etunimi kahdella, lainattu ääniryhmä, keskusteluikkuna ilman hahmoa
(avain), ryhmän rivit, HUD-viesti ja nimien haku.
`tools/testit/aja.sh tscn tools/testit/ilmeet_hahmot.tscn` rakentaa 49 sivuhahmoa pelin omista ulkonäöistä,
tarkistaa jokaiselta kasvot, tunnuksen, muotoavaimet ja hampaat ja tekee lähikuvien koonnit `koonti_1.png` ja
`koonti_2.png` (ilmeet vuorotellen). Hahmot, joiden ulkonäkö on kirjoitettu suoraan rakentajaan, eivät ole mukana (V-541).
`tools/testit/aja.sh scene ilmeet_peli` ajaa saman oikeassa pelissä mökin pihalla (`tools/testit/ilmeet_pelissa.gd`): Santun
kupla, keskusteluikkuna ja pelaajan repliikki, kuvat pelin kamerasta ja lähikuvat kasvoista.
`tools/testit/aja.sh tscn tools/testit/pelien_suu.tscn [--peli=tuppi|sotku|helikopteri|pitsa]` avaa minipelit yksin ja mittaa,
että puhujan suu aukeaa pelin oman kuplan aikana. Rasvanapin esittelyrivin suut mittaa `rasvanappi_kuvat.tscn`.

`tools/testit/aja.sh tscn tools/testit/katse.tscn` mittaa iiriksen paikan kuvasta kuudessa suunnassa (KATSE-rivit, mm) ja
tarkistaa, että puhujaa katsotaan yli puolet ajasta eikä koskaan selän takana olevaa.

## Parta ja viikset

`scripts/mpfb_parta.gd`, varjostimet `shaders/mpfb_parta.gdshader` ja `mpfb_sanki.gdshader`. Hahmolle `look.parta = "<tyyli>"`;
pelkkä `look.beard = true` saa tyylin `lyhyt` tai `taysi` ulkonäön mukaan. Väri on hiusten väri tai `look.parta_vari`.

| Tyyli | Mikä | Kenellä |
|---|---|---|
| `sanki` | parin päivän sänki: väri ihossa, ei karvoja | Janttu, valeostaja, Jemmari |
| `lyhyt`, `taysi`, `pitka` | poskiparta, leuka ja viikset; leuan karva 1,2, 3,2 ja 9,5 cm | sivuhahmot; `pitka` Kallella |
| `pukinparta`, `leukaparta` | leuka ja viikset suupielistä yhdistettynä; `leukaparta` ilman viiksiä | pelaaja (`leukaparta` valeasun alla) |
| `viikset`, `mursu` | viikset suupielten yli; `mursu` peittää ylähuulen | valeasu, Pentti |
| `tuuhea mursu` | pidempi ja tiheämpi mursu, päät roikkuvat suupielten ohi | laavun Joni |
| `chaplin` | kapea tiheä harja nenän alla, suora alareuna huulen yläpuolella | rasvanapin portsari, penkkareiden Chaplin |

- **Paikka mitataan kasvoista** (`_mitat`): huulet ja korvat ovat ihoverkossa omia pintojaan, joten suupielet, huulten reunat,
  nenän alus, leuan kärki ja korvan etureuna saadaan tarkasti jokaisesta runkotyypistä. Ei kiinteitä siirtoja pääluusta.
- **Kaksi kerrosta:** umpinainen pohja (kopio ihosta, nostettu karvan pituuden mukaan, reunoilla ohenee ihoon) ja sen pinnasta
  kasvavat suortuvat (kapenevia nauhoja kasvusuuntaan, taipuvat alas). Pohja estää ihon näkymisen karvojen läpi.
- **Seuraa ilmeitä:** jokaisella pisteellä on ihossa juuri (verkon metatiedot `juuri`, `iho`, `iho_w`), jonka luupainot ja
  muotoavaimet se saa (`ilmeet.gd _parran_verkko`). Myös viikset nousevat huulen mukana hymyssä.
- **Valmiille hahmolle** (tekoviikset, naamiaisasu): `MpfbParta.hahmolle(c, tyyli, vari)`; valeasu pois `Looks.poista_valeasu`.
- Verkko tehdään kerran runkotyyppiä ja tyyliä kohden (välimuisti), ja kaukana se harvenee (`lods`).

Uusi tyyli on yksi rivi `TYYLIT`-taulussa; katso se `parta_kuvat.tscn`:llä kaikista suunnista ja suu auki.

## Muut kokeillut tavat

Samana päivänä kokeiltiin kolmea muuta tapaa samoilla hahmoilla ja ilmeillä. Ne jäivät paikallisiin haaroihin eikä niitä viety:
samat yksiköt Blenderissä glb:hen (iho liikkuu samoin, mutta jokainen glb kasvaa noin 0,9 Mt ja kaikki tyypit pitää rakentaa
uudelleen; hampaiden ja kielen käyttö otettiin siitä tähän), koodilla lasketut siirrot (laimein, 1350 riviä koodia) ja
kasvoluut (kankein, 23 luuta lisää ja muutoksia nivelrajoihin ja läpimenotarkistukseen).
