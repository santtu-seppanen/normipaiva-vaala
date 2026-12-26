# Ääniefektit

Välianimaatioiden puheen tekotapa: `docs/aaninayttely.md`. Muut puheäänet: `docs/kehitys.md` (Puheäänet). Musiikki:
`docs/tekijanoikeudet.md`. Lähteet ja lisenssit: `assets/sounds/LICENSE.md` ja koneen kirjoittama
`assets/sounds/LICENSE_efektit.md`.

## Periaatteet

- Tavoite on hyvät kuulokkeet: 48 kHz, oikeita äänitteitä, ei leikkautumista (huippu enintään −1,2 dBTP).
- Ääni kuvaa sitä, mitä ruudulla tapahtuu. Vieraan äänen nopeuttaminen tai hidastaminen ei kelpaa korvikkeeksi:
  `pitch` on vain pientä vaihtelua (noin 0,9–1,1) tai saman esineen kokoa varten.
- Uusi ääni kuunnellaan ja hyväksytään ennen kuin se tulee peliin. Hyväksytyt ovat tiedostossa
  `tools/aanet/ehdokkaat.json`, ja `python3 tools/aanet/rakenna_efektit.py` tekee niistä pelin tiedostot (leikkaus,
  saumaton silmukka, taso, lisenssitaulukko).
- Tasot tiedostoissa: moottorit −18 LUFS, taustat −23 LUFS, kertaäänet −18 ja askeleet −22 (hetkellinen äänekkyys).
  Puheet ovat noin −21 LUFS. Kutsun dB asettaa voimakkuuden suhteessa näihin: iso tapahtuma 0…−4, esine kädessä −5…−8, käyttöliittymän pieni ääni
  −8…−14. Vanhat Kenneyn ja OpenGameArtin tiedostot ovat eri tasoilla (`door_close` on 8 dB kovempi kuin `autonovi`).

## Koodi

| Tiedosto | Tehtävä |
|---|---|
| `scripts/audio.gd` (autoload `Sfx`) | `FILES`: avain, tiedostot ja silmukka. `play` (ei paikkaa), `play_on`, `play_at`, `loop_on` (3D). Usean näytteen äänestä ei soi sama kahdesti peräkkäin. |
| `Sfx.palaute(tilanne, dB)` ja `Sfx.aika(s)` | Palauteäänet (tulokset, tarina, varoitukset): yksi kerrallaan, ks. Palauteäänet. |
| `Sfx.nappi(kohta, dB, pitch)` ja `Sfx.viesti()` | Käyttöliittymä ja poiminta, ks. Käyttöliittymän äänet. |
| `scripts/moottori.gd` | Ajoneuvojen moottorit kerroksina (tyhjäkäynti, ajo, veto), kierrokset ja vaihteet nopeudesta. |
| `scripts/alusta.gd` | Askelten ääni alustan mukaan ja alustan päättely mökillä ja Vaalassa. |
| `scripts/taustaaanet.gd` | Taustat paikan, kellon ja sateen mukaan väylällä "Ambience" (asetusten "Ympäristö"-säädin). |

## Mikä ääni mihinkin

**Moottorit.** `auto` (Lada 1500 S): Civic, muut autot, taksi, Roivainen, amikset ja Hiace (matalampi). Sama äänite antaa myös
käynnistyksen (`auto_kaynnistys`) ja lähdön (`auto_lahto`). `mopo`: mopot ja mopokilpailu. `vene` ja `muskelivene_kaynnistys`:
muskelivene. `bussi`: linja-autot ja kirjastoauto. `traktori`, `puimuri`, `paalain`: Kaisuan koneet (muut työkoneet `kone_*`,
syntetisoitu). `leikkuri` (kuorma nurmesta), `pumppu` (mökin ranta), `jaakone` (jäähalli), `juna`, `juna_sisalla`, `juna_torvi`.
`peramoottori`: vene kulkee kaukana järvellä (taustan tapahtuma). `torvi`: auton lyhyet töräykset; `torvi_ohi`, kun auto tulee
kohti yli 14 m/s. Mopon piippari on vanha `horn`.

**Askeleet** (`alusta.gd AANET`): sora, nurmi, metsä (välillä `oksa` katkeaa), vesi, laituri, puulattia ja laattalattia.
Asfaltilla ja linoleumilla on vanha `step_hard`, matolla vanha `step_grass`: uusia ehdokkaita ei hyväksytty. Sisätila asettaa
lattiansa kävelijälle (`walker.alusta`), oletus on puu.

**Taustat** (`taustaaanet.gd tasot`): paikka päätellään kamerasta puolen sekunnin välein, joten se toimii myös välikuvissa.
Luonnossa kesäillan linnut aamusta iltaan ja yön hyönteiset klo 23–4, päälle metsä puuston mukaan ja ranta veden läheisyyden
mukaan. Vaalan keskustassa kylä, Kajaanissa kaupunki ja koskien kohina vaahdon paikoissa (`kajaani.gd`), kaupassa kylmäkoneet,
baareissa puheensorina, kirjastossa ja halleissa huminaa, mökissä ja kämpässä jääkaappi ja sateella katon rummutus.
Yksittäiset linnut (käki, korppi, kuikka, kaakkuri, lokki, tiira, sorsa) ja ukkonen tulevat eri suunnista harvakseltaan.
Laiturin luona vesi liplattaa venettä vasten ja vene hankaa laituria (`narina`).

**Esineet.** Tölkki `tolkki`, pullon korkki `korkki`, lasiin kaataminen `kaato`, pullot ja lasit vastakkain `kilahdus`; vanha
`glass` vain, kun lasi rikkoutuu. Sytytys `tulitikku`, nuotiot `nuotio`, liesi ja kamina `puuhella`, löylynheitto `loyly`.
Maalipurkki `spray`, sivun kääntö `paperi`, kartan taittelu `paperi_taitto`. Hana `hana_auki`, `hana_vesi`, `hana_kiinni`
(suihku, palju, tankkaus). Lankapuhelin `puhelin`, hälytysääni luurissa `linja_tuut`
(alkuvideon puhelinkoppi), kirjoituskone ja näppäily `kirjoituskone`, ovelle koputus `koputus`, auton
ovi `autonovi`. Hyppy veteen `molskahdus`, roiskeet `roiske`.

**Minipelit.** Naulaus `vasara_metalli`, osuma puuhun `vasara`, halko halkeaa `halko`, kala vie siimaa `kela`, airot, melat, uinti
ja kalan pyristely `airo` ja `airo_kova`, lyönti vartaloon `isku`, pingispallo `pingis`, aplodit pienessä tilassa `aplodit` ja
salissa `aplodit_sali`, radion jääkiekkoyleisö `yleiso`, kinojen kone `projektori`, Keisarintien kiesit `hevonen`, haulikko
`haulikko` ja `haulikko_lataus`, karhu omalla äänellään, susi hidastettuna koirana (V-502), ampiaispesä `ampiaiset` ja pisto `ampiainen`.

**Rasvanapin maistaminen** (`rasvanappi_game.gd _maisto_step`). Oma sormi `rasva_maisk`, arvaajan sormi pimeässä `rasva_maisk_pitka`,
sormi pois suusta `rasva_plop` (`tools/aanet/rakenna_maisku.py`, aidoista äänitteistä). Jokaisella pelaajalla on oma nauru
`nauru_<id>` kahtena versiona, lyhyt tirskahdus ja kunnon nauru: ne on tehty samalla puhekoneella ja samalla malliäänellä kuin hahmon
puhe, ja pienen hallin kaiku ja etäisyys ovat tiedostossa (`tools/aanet/rakenna_nauru.py`). Ruudun teksti (`NAURUT`) kertoo sen naurun,
joka soi. Maistajan repliikki on puhetta (`repliikit/rasvanappi.json`), ja ohitus (E) hiljentää kaiken (`_maisto_hiljaa`).
Olohuoneen kermamansikassa (`_kermamansikan_aanet`) samat äänet: sipaisu ja haukkaus `rasva_plop`, pureskelu `rasva_maisk` kolmesti.
Lattian mansikka litistyy äänillä `roiske` ja `rasva_plop` (matalampana), ja löytäjä syö äänellä `rasva_maisk`.

## Palauteäänet

Äänet, jotka eivät kuulu ympäristöstä: tulokset, tarina ja varoitukset. Tyyli on humppabändi (kotiurut,
toiset urut, haitari, sähköbasso, rummut ja HEI!/HEP!-huudot) ja 90-luvun tanssimusiikki. Ensimmäinen kierros (kantele,
huuliharppu, puukapulat) hylättiin, koska se kuulosti fantasiaseikkailulta: vältä helisevää näppäilyä, nousevia
arpeggioita ja pitkää kaikua. Äänet ovat kuivia, lyhyitä ja humoristisia.

- Kaikki on a-mollissa, koska lähes kaikki pelin biisit ovat: ääni sopii soivan musiikin päälle. Humpan komppi on sama kuin
  tunnarissa: basso vuorottelee pohjasävelen ja kvintin välillä, sointu tulee iskujen väliin.
- Pelissä on 13 tilannetta, 74 tiedostoa (`assets/sounds/palaute_*.ogg`): humppa, ysäri ja pätkä pelin omasta biisistä
  (pienissä äänissä biisin tilalla kolmas soitin). Peli arpoo niistä yhden, ei samaa kahdesti peräkkäin.
- Käyttöliittymään ja poimintaan soittimet eivät kelvanneet (viisi kohtaa hylättiin): ks. Käyttöliittymän äänet.

| Tilanne | Milloin |
|---|---|
| `onnistuminen` | hyvä heitto, osuma, myynti, homma tehty, kelvollinen tulos |
| `voitto` | pelin voitto, paras arvosana, pääpalkinto |
| `virhe` | ohi, väärä valinta, vino lauta, hylätty tunnusluku |
| `havio` | hävitty peli, jäi kiinni, rahat meni, häätö |
| `idea` | sivutehtävän ajatus ruudulla |
| `tehtava`, `luku` | päiväkirjan vaihe tai sivutehtävä tuli tehdyksi (ei erillistä ruututekstiä); tarinan luku täyttyi |
| `legenda` | uusi legendaarinen hetki tai onnellinen loppu; toistossa `onnistuminen` (ei lavastettu hetki, joka on tarkoituksella hillitty) |
| `paiva` | uusi aamu (`_new_day`) |
| `vaara` | susi, karhu, nimismies, tutka, ratsia, ampiaiset |
| `aika` | minipelin viimeiset sekunnit (`Sfx.aika(jäljellä)` joka ruudussa), paikan sulkeminen |
| `huono_olo` | liikaa kaljaa, väsymys, kova nälkä, purema |
| `mittari_ylos`, `mittari_alas` | maine muuttuu vähintään pisteen, tila ylittää palkinto- tai haittarajan |

- Vuorot (`audio.gd palaute`): yksi ääni kerrallaan. Yhtä tärkeä tai tärkeämpi katkaisee soivan, vähemmän tärkeä jää pois;
  tarinan äänet (`idea`, `tehtava`, `legenda`, `luku`) odottavat vuoroaan. Samalla hetkellä tulleista kuuluu tärkein, joten
  `onnistuminen` ja heti perään `_ending` soittaa vain legendan.
- Tasot ovat tiedostoissa. Kutsun dB on poikkeama (usein toistuva tai hiljainen paikka −3…−8), pitchiä ei ole, koska äänet
  ovat sävelmiä. Hahmon puhuessa ääni soi 5 dB hiljempaa.
- Väylä "Palaute" (sama säädin kuin tehosteilla). Musiikki väistyy sen ajaksi kompressorilla: voitto noin 7 dB,
  onnistuminen 5 ja virhe 3 (`settings.gd _vaisto`).
- Pillit, erän alut, laitteiden piippaukset ja kalan nykäisyt soittavat yhä `alert`-äänen: ne ovat ympäristön ääniä.
- Tasot ovat `ehdokas()`-kutsuissa: iso voitto −17 LUFS, valikossa liikkuminen −34 LUFS.
- `tools/aanet/erota_raidat.py` erottaa biiseistä laulun, basson, rummut ja muut (Demucs, kerran, muutama minuutti).
- `RAIDAT=... python3 tools/aanet/rakenna_humppa.py KANSIO [kohta ...]` tekee ehdokkaat (44,1 kHz, 24 bittiä, stereo; numpy,
  scipy, soundfile, ffmpeg). Kaikki 119 tiedostoa tulevat noin minuutissa, neljässä osassa rinnakkain noin 20 sekunnissa.
- `python3 tools/aanet/vie_palaute.py KANSIO` vie hyväksytyt peliin (Ogg Vorbis q7, stereo).
- `humppabandi.py` on soittimet ja miksaus (huone 0,35 s, ylätaajuuksien korostus biisien tasolle), `sovitin.py` komppi,
  johtoääni ja leikkaukset, `rakenna_humppa.py` kohdat.

Soitinten äänitteet (vain tekovaiheessa, eivät ole repossa; kirjattu myös tiedostoon `assets/sounds/LICENSE.md`):

| Soitin | Lähde | Lisenssi |
|---|---|---|
| Piano, toiset urut | FreePats General MIDI 2022-10-26 (`FREEPATS_SF2`): roberto@zenvoid.org, Strix SoundFont Team | CC0 (kokoelma GPLv3+, sävellyspoikkeus) |
| Sähköbasso | FreePats General MIDI: FlameStudios (Gary Campion) | GPLv3+, sävellyspoikkeus |
| Haitari, orkesteri-isku | MuseScore General 0.2.1 (Debian `musescore-general-soundfont-lossless`, `MUSESCORE_SF2`): Frank Wen, Michael Cowgill, S. Christian Collins | MIT |
| Rummut | Hydrogen ColomboAcousticDrumkit (Debian `hydrogen-drumkits`, `HYDROGEN_KITS`): Marcos Guglielmetti | GPLv2+, sävellyspoikkeus |
| Lehmänkello, taputus | Hydrogen rumpf_kit_z01_h2: Emanuel Rumpf | CC BY 3.0 |
| Kotiurut, syntikat, konerummut, rave-torvi, kännykkä | laskettu `humppabandi.py`:ssä | oma |
| HEI!, HEP! ja biisien pätkät | pelin omat kappaleet | kuten kappaleilla |

## Käyttöliittymän äänet

Aitoja äänitteitä 90-luvun esineistä, ei säveliä: nämä kuuluvat koko ajan, joten ne ovat lyhyitä, kuivia ja hiljaisia
(−29…−39 LUFS). 18 tiedostoa, `assets/sounds/nappi_*.ogg`, 3–4 muunnelmaa kohtaa kohti (hyväksytty 2026-12-22).

| Kohta | Ääni | Milloin |
|---|---|---|
| `liike` | kasettinauhurin pikkunaksu | kohdistin siirtyy: valikko, asetusten liuku, keskustelun rivi, repun ruutu, minipelin valikko tai kohdistin; keskustelun sivu vaihtuu; estetty vastaus |
| `valinta` | raskas näppäin | valikon rivi tai nappi, asetuksen vaihto, esineen käyttö repusta, puhelin, kameran tai nauhurin nappi, vipu ja lukitus minipelissä |
| `puhe` | kirjoituskoneen lyönti | vastaus keskustelussa; pistelaskun naksu minipelissä |
| `poiminta` | kangas kahahtaa ja tavara kolahtaa taskuun | tavara käteen, koriin tai reppuun, ruoka tiskiltä |
| `viesti` | kirjoituskoneen kolme lyöntiä | ruutuviesti (`main.gd _show_message`) |

- Yhdestä tapahtumasta kuuluu yksi ääni (`audio.gd nappi`): samalla hetkellä tulleista tärkein, `poiminta` > `valinta` ja
  `puhe` > `liike` > `viesti`. Äänet soivat myös tauolla (Esc-valikko).
- Viesti on hiljaa, jos samalla tapahtumalla on jo palauteääni, poiminta tai valinta. Se naputtaa korkeintaan 1,5 s:n
  välein, ja koko ajan päivittyvä viesti (laskuri) naputtaa vain alussa.
- Kartta, päiväkirja ja matkaopas käyttävät paperin ääniä. Minipelien omat kommenttirivit eivät naputa.
- Esineen oma ääni menee edelle: lauta `step_wood`, pallo `isku`, astia `kilahdus`, paperi `paperi`. Haukulla ja hörpyllä
  ei ole omaa ääntä (V-502).
- `LAHTEET=... python3 tools/aanet/rakenna_kayttoliittyma.py KANSIO` hakee äänitteet ja tekee kaikki ehdokkaat (myös
  hylätyt), `python3 tools/aanet/vie_palaute.py KANSIO --napit` vie hyväksytyt peliin.

## Testit

- `tools/testit/aja.sh --headless tscn tools/testit/aanet.tscn` (noin 20 s): jokainen kutsuttu nimi löytyy ja tiedosto latautuu,
  moottorien kierrokset ja vaihteet, kerrosten tasainen teho, taustat paikoittain ja kellonajoittain, askelten äänet,
  palauteäänten kutsut, vuorot, odotus, viimeiset sekunnit ja tehtävien valmistuminen sekä musiikin väistö (dB).
- `aja.sh --headless scene mokkiaanet` ja `scene kajaani_aanet` (noin 1 min): kävelijä mökin pihalla, kuistilla, laiturilla,
  Vaalan maastoissa, Kajaanissa ja kaupassa; oikea alusta, oikeat askeläänet ja oikeat taustat soivat.
- `scene mokkiaanet_pelit`: puhelinten soitto, aplodit, haulikko, kela, auton torvet, laiturin narina ja järven perämoottori
  soivat, kun pelin omat funktiot kutsuvat niitä.
- `AJO_RESOLUUTIO=320x180 aja.sh --video scene mokkiaanet_nayte` äänittää pelin oman miksauksen (piha, laituri, mopo, metsä,
  yö) .avi-tiedostoon ilman kuvaa; ajat ovat lokin NAYTE-riveillä. Ohjelmistopiirrolla noin 10 min.

Testit eivät kuuntele: äänten sopivuus ja tasapaino arvioidaan kuulokkeilla pelissä.
