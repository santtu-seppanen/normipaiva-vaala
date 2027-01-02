# Tarina: elämä takaisin uomilleen

> **Suunnitelma, osin toteutettu.** Issuet: Paapeli #168 (#157–#167), Vaala #169, Kajaani #170. Tämä on pelin ainoa
> tarinadokumentti (vanha `docs/tarina.md` yhdistettiin tähän issuessa #157). Kuvaa koko tarinan kaaren, avautumisehdot,
> mittarit ja loput. Nykyinen peli ([pelin-sisalto.md](pelin-sisalto.md)) on sisällön pohja: tämä kertoo, missä
> järjestyksessä se koetaan ja mihin se johtaa. Tehty: tarinan tila ja lukujen järjestys (#157, ks. "Tila pelissä").
> Toteutuksen muutokset nykyiseen ovat lopussa ("Toteutus").

## Lähtötilanne

Sankari teki tietokonepelin, jossa vaimo näytti vaimon mielestä huonolta, ja sai potkut kotoa. Peli on GitHubista löytyvä
alkuperäinen Normipäivä (DesmondX80/normipaiva), joten tämä peli on sen jatko-osa ja asetelma on meta. Koti on
pelkkä koti (punatiilinen omakotitalo, paikkaa ei nimetä, päätetty 8.12.), ja vaimo on alkuperäisen pelin vaimo (punainen
Hyundai). Vaimoa ei mainita nimeltä eikä kodin osoitetta näytetä (päätetty 6.12.). Kaveri Santtu ottaa sankarin Paapelin
mökille Neittävälle. Mukana on yksi kassi ja levykelaatikko. Elämä pitää louhia takaisin uomilleen.

- **Avauskohtaus** (ennen `ALKU_TEKSTI`ä): alkuvideon lopussa taksi tuo Neittävälle ja jättää pihatien päähän illalla
  (`ALKU_TEKSTI` "Ilta Paapelissa. Taksi kaarsi takaisin soratielle, ja kassi jäi jalkoihin. Pihan puolelta kuuluu Santun
  ääni."). Santtu tulee vastaan takapihalle, ja ensimmäinen puhe kertoo illan askareet ja yösijan (ks. luku 1 alla).
  Levyke "PELI v0.9 (ÄLÄ NÄYTÄ)" on suunnitelma. Välianimaatio syystä on jo tehty (`scripts/alkukohtaus.gd`, alkuperäinen
  peli putkinäytöllä).
- **Teema:** arki kantaa. Jokainen paikka opettaa yhden asian (työ, luottamus, raha, rakkaus), ja loppu kertoo, millaiseksi
  sankari on itsensä louhinut.
- **Huumekauppa** on yksi kolmesta tiestä (päätetty 6.12.: "huunekauppa" = huumekauppa), ja rehellinen tie pidetään.
  Laittoman ja laillisen välillä taiteillaan: sama ihminen voi käydä työkkärissä aamulla ja viedä kuoren mopopojille illalla.
  Peli on K-18 (asetus poistettu), joten Helenan ja huumetien sisältö on kaikille pelaajille sama.

## Kolme näytöstä

| Näytös | Paikka | Luvut | Avautuu, kun | Pysyy pelattavana |
|---|---|---|---|---|
| I | Paapeli ja Neittävä (jalan) | 1 Arki, 2 Kaisua, 3 Tynnyrisauna | alusta | aina |
| II | Vaala (mopolla) | 4 Vaala, 5 Helena, 6 Oma kämppä | Santtu antaa mopon | aina |
| III | Kajaani (juna, linja-auto, mopo) | 7 Kajaani, 8 Muutto | Vaala pelattu, kämppä, Helena | loppuun asti |

Arvioitu kesto: I noin 5–7 pelipäivää (#167: pelkät luvut vievät 6–7), II 8–12, III 5–8. Järjestys pakotetaan (päätetty 8.12.: "ensin ollaan Paapelissa ja
toimitaan siinä ympäristössä, kunnes ehdot täyttyvät"). Lukitus (mopon avaimet, Vaala, retket, juna) on pelissä (#160, ks. "Tila pelissä").

## Mittarit

Tarina luetaan viidestä luvusta. Kaksi on jo pelissä, kolme on uusia. Kaikki tallentuvat. Suluissa tilan avain
(`tarina_tila.gd MITTARIT`).

| Mittari | Alue | Nousee | Laskee | Näkyy |
|---|---|---|---|---|
| **Santun luottamus** (`luottamus`, alkaa 0:sta) | 0–100 | hommien tähdet (3★ +3, 4★ +5, 5★ +8), savusaunan korjaus +5 kerran, tynnyrisaunan korjaus +5 ja ensilöylyt +8 kerran, Kaisuan ketju +3 kerran per ketju, totuus Kaisuan emännälle +3 kerran, tervahauta +2 ja mestarilitrat +1 kerran päivässä, rehellinen raha +2 kerran päivässä (`main.ansio`, >= 5 mk), Santun lisähomma listan ulkopuolelta +1,5 illan arviossa, kun listasta on tehty vähintään puolet (enintään kolme päivässä, `lisahomma`), kauppa-auton Eilan mustikkapiirakka (puolikas Santulle) +2 kerran päivässä | arvostelu 1★ −4 ja 2★ −2, häätö −4 (lisäksi 1★), Korpi-Kallen pontikka −2/päivä, Santtu huomaa Kallen kantokeikan −2/päivä, yliannos −8, pidätys −10, Santun korviin tullut juoru −5 (tulossa) | Santun tervehdys sävyn mukaan (alle 25 epäluuloinen, 25–49 lämpenevä, 50+ luottaa), rajan 50 ylitys kerran repliikki, päiväkirjan tarinarivi sanoin; määrät `scripts/luottamus.gd SYYT` |
| **Maine** (`main.gd maine`) | 0–100 | kuten nyt (turnajaiset, kertausharjoitus, Talbot) | kuten nyt | kuten nyt |
| **Velka** (`rikos/velka.gd`, tila vain lukee) | mk | luotto mopopojilta, korko | maksu, voitettu perintä | Riskit-sivu |
| **Kuumuus** (`kuumuus`, "riski", `rikos/kuumuus.gd`) | 0–100 | huumemyynti +4, pidätys +15; tulossa valeostajan läheltä piti, autovarkaus, kuriirikeikka, pontikan kuskaus | hiljainen päivä −3/aamu (ei myyntiä edellisenä päivänä); tulossa rehellinen työ näkyvästi | Riskit-sivu: mittari ja sanallinen taso ("Roivainen on alkanut katsoa perään") |
| **Helena** (`helena`) | 0–100 | Helenan kohtaukset, lupausten pito | rikki menneet lupaukset, huume Helenan nähden, velan perintä Helenan nähden | Helenan puheet, päiväkirjan etusivu |

**Tie** ei ole erillinen mittari vaan kolme laskuria (`tarina_tila.gd tie`), joihin jokainen ansaittu markka kirjataan
`main.ansio(markkaa, tie)`:n kautta (#159): **rehellinen** (muikkuverkot, kertausharjoitus, tankotanssin tipit, jäänjako, kajaus,
teatteri, Santun hommat, terva, kesäduuni, pullot, turnajaiset, Kaisuan maksut; työkkäri ja Talbotin korjaus eivät vielä maksa),
**harmaa** (pontikka, radanvarren kätkö, Korpi-Kallen kantokeikka, Kaisuan pimeä heinäkeikka ja emännän raha "leskelle"; tulossa kirppispöydän tiskin alta) ja **huume** (myynti teinille ja
valeostajalle; tulossa apteekin takaovi, kuriirikeikat). Uhkapelit, veto, nostot ja palautukset (myös kinon peruutettu ilta) eivät
ole ansioita (koodissa `# ei ansio: <syy>`). Rehellinen ansio (>= 5 mk) antaa Santun luottamusta +2 kerran päivässä, ja Santtu
kommentoi suuntaa kerran, kun osuus on ensi kertaa vähintään 0,15 ja ansaittu vähintään 100 mk. Laskureita ei näytetä pelaajalle; päiväkirjan etusivu kertoo suunnan sanoin ("Rahat: puhasta").
Tien osuus on `harmaa + 2 × huume` suhteessa kaikkeen ansaittuun. Raja-arvot loppuja varten:

- **Puhdas:** osuus < 0,15
- **Harmaa:** 0,15–0,5
- **Pimeä:** > 0,5, tai yksikin kuriirikeikka ja velka auki

Mustavalkoista valintaa ei kysytä koskaan: pelaaja vain tekee, ja mittarit liukuvat. Santtu, Helena ja amikset kommentoivat
suuntaa ("Sää haiset apteekille", "Mistä sulla on noin paljon rahaa?").

## Tila pelissä (#157)

- **`scripts/tarina_tila.gd`** (omistaja `quests.gd`, `quests.tarina`) muistaa näytöksen (1 Paapeli, 2 Vaala, 3 Kajaani),
  liput ja mittarit. Mittarit ovat rekisterissä `MITTARIT` (nimi, alue, alkuarvo, otsikko): uusi mittari on yksi rivi, eikä
  tallennusta tarvitse muuttaa. Arvo rajautuu alueelleen. Velkaa ei kopioida, vaan `arvo("velka")` lukee sen `rikos/velka.gd`:stä.
- **Tallennus:** oma osio `[tarina_tila]` (versio 1, näytös, liput, mittarit). Uusi peli alkaa näytöksestä 1 ilman lippuja ja
  luottamus 0:ssa. Näytös ei koskaan laske.
- **Vanhat tallennukset** (ei osiota) saavat näytöksen paikoista, joissa on jo käyty: `first:kajaani` = 3, `first:siitari`,
  `first:lava` tai `first:mopokisa_voitto` = 2. Sama päättely (`quests.sync`) ajetaan joka latauksessa. Kaikki jo avattu pysyy
  auki (päätetty 8.12.): Paapelin luku, jota ei ole tehty, kun peli on jo seuraavassa näytöksessä, näkyy päiväkirjassa
  "(ohitettu)", eikä pelaajaa pakoteta takaisin. "Ohitettu" ei ole tallennettu merkintä vaan johdettu.
- **Luvut** (`quests.gd CHAPTERS`, järjestys pakotettu: seuraava näkyy, kun edellinen on tehty, ohitettu tai tulossa):

| Luku | Id | Näytös | Tila |
|---|---|---|---|
| 1. Arki | `luku2` | I | tehty (#161): ensimmäinen ilta (prologi), heippalappu, kolme hommapäivää, savusauna, löylyjuttu, kuistin ilta |
| 2. Kaisua | `luku7` | I | tehty (#163): portti, pakolliset ketjut, talkooruoan valinta, pimeä keikka, vanteet |
| 3. Tynnyrisauna | `luku_tynnyri` | I | tehty: tarvikkeet ja kuljetus (#164), korjauspeli (#165), ensilöylyt ja avaimet (#166) |
| 4. Vaala | `luku3` | II | laajennettu (#169): kahdeksan vaihetta, Siitari ensin ja muut vapaassa järjestyksessä; työkkärin kortti, elokuvapäivien uusi peli ja akun valinta tehty, kirjasto tekemättä |
| 5. Helena | `luku_helena` | II | tehty (#169): laituri, Siitarin duetto, lavan valssi, Paapelin vierailu ja lupaus; huumetien varoitus, lähtö ja kirje |
| 6. Oma kämppä | `luku_kamppa` | II | tehty (#169): kolme kämppää, muuttopäivä, kalusteet, kämppä kotina, vuokra ja häätö, ratsia, soitot ja Kajaanin avaus |
| 7. Kajaani | `luku_kajaani` | III | tehty (#170): paperitehdas, serkun koju, kuriirikeikat ja Helenan kolme iltaa; toimeentulo ja asunto |
| 8. Muutto | `luku_muutto` | III | tehty (#170): muuttoraha, ovi Kajaanin kämpälle, muuttoaamun loppu ja seitsemän loppukohtausta |

- **Päiväkirjan etusivu** (Tilanne) näyttää mittarit sanoin, viimeisimmän syyn ja näytöksessä III lopun enteen
  ([tarinan-ohjaus.md](tarinan-ohjaus.md)). Syy on mittarin muutoksen kolmas argumentti, ja se tallentuu (`syyt`).
- **Päiväkirjan tarinarivi** (Tarina-sivun yläreuna): näytös, kesken oleva luku ja Santun luottamus, esim.
  "I Paapeli · 1. Arki · Santtu: epäluuloinen" (luottamus sanoin, ei lukua). Myöhempiä näytöksiä ja lukuja ei näytetä etukäteen.
- **Mopon lukko (#160): näytös on lukko.** Näytöksessä 1 mopoon ei nouse ("Mopo on mun. Ansaitse se."), Santun
  lavakyyti ei käynnisty, eivätkä taksiretket tai juna lähde ("Ilman mopoa ei pääse Paapelista mihinkään."). Häätö vie yöksi
  Kaisuan latoon (ei Gasthausiin), ja sammuminen ja WASTED herättävät mökin kuistilta. Päiväkirjassa "4. Vaala" näkyy vain
  rivillä "Mopon avaimet on Santulla. Ne saa, kun Arki, Kaisua ja tynnyrisauna on tehty.", eikä Santtu vihjaa Vaalasta.
- **Avainten ehto** on yksi funktio `quests.mopo_avaimet_ehto` (syy `"ok"` tai `"luvut"`): luvut 1. Arki ja
  2. Kaisua tehty, 3. Tynnyrisauna tehty. Luottamusta ei vaadita (2027-01-01: pihahommat eivät portita tarinaa luvun 1 jälkeen). Santtu laskee sen jutellessa: ehto
  täynnä -> avaimet kerran (lippu `mopo_avaimet`, näytös 2).
- **Luku 3 avaimiin (#166):** `quests.TYNNYRI_VALIAIKAINEN = false`: luku 3 on tehty vasta lipulla `tynnyrisauna_tehty`
  (ensilöylyt). Avainten jälkeen kerrotaan näytöksen vaihtuminen ("NÄYTÖS II VAALA") ja päiväkirjan uusi luku. Jos avaimet
  varastetaan kesken luvun 3 (Santun vihje kuultu), sen voi tehdä loppuun näytöksessä 2 (tarvikkeet, kuljetus, korjaus ja
  löylyt avautuvat samoin): päiväkirjassa se on kesken eikä ohitettu, eikä se estä lukua 4 (`quests.jatkuu`, V-242).
  Aloittamaton luku 3 näkyy ohitettuna, koska Santtu ei anna sen vihjettä näytöksessä 2.
- **Vanha tallennus** ilman Vaala-käyntiä (Arki ja Kaisua tehty) lukittuu näytökseen 1 ja luottamus alkaa 0:sta: avaimet
  ansaitaan kuten uudessa pelissä. Vaalassa käynyt tallennus saa näytöksen 2, ja mopo on auki.
- Testit: `tools/testit/aja.sh scene tarina_tila`, `scene luottamus` ja `scene tarina_mopo` ([kehitys.md](kehitys.md)).

---

## Näytös I: Paapeli

Kaikki tapahtuu jalan: mökin piha, Likanen, Kaisuan tila ja Neittävän kylätie (nykyinen kävelyalue). Mopo seisoo pihassa,
mutta avaimet ovat Santun taskussa ("Mopo on mun. Ansaitse se."). Vaala, retket ja Kajaani ovat kiinni. Kauppa-auto,
Korpi-Kalle ja kodan tarinat tuovat kylän pihaan.

### Luku 1: Arki (`luku2`, ennen "Paapelin isäntä")

Opetellaan elämään: syöminen, nukkuminen, halot, vesi, huussi. Pelissä jo: Santun hommat aamulapulta (tähdet 1–5, huono
työ → häätö Gasthausiin), savusaunan korjaus, sahaus, halonhakkuu, tervahauta (terva 1,5 mk/l Santulle), kalastus,
savustin, metsästys, kauppa-auto, pihapelit Santtua vastaan ja kiusaukset (kotiviini, viinakätköt, pontikka).

1. Ensimmäinen ilta (prologi): puhu Santulle, pari askaretta (halot nuotiolle, iltakahvit Santulle), kalja vieraan
   kannolla ja nukkumaan. Ohjaus vain tavoiterivinä ja tutkan merkkinä; vapaa maailma säilyy.
2. Aamulla heippalappu, josta lähdetään rakentaan: Santtu on Vaalassa puoleenpäivään, savusauna ensin. Sitten kolme
   päivää hommia, joista vähintään kaksi ≥ 3 tähteä.
3. Savusaunan korjaus ja ensimmäiset löylyt (nykyinen). Löylyissä Santtu kysyy, mitä oikein tapahtui. Sankari kertoo pelistä.
   Santtu nauraa ensin, sitten: "Ei se peli sitä tehny. Kyllä sää sen tiiät."
4. Ilta kuistilla: eräjorma-tyyppinen ensimmäinen oma ruoka (kala laiturilta tai kauppa-auton makkara).

**Pelissä (#161, `scripts/arki.gd`, `quests.gd` luku2):** uusi peli alkaa klo 19 (`main.gd ALKU_KELLO`), ja ensimmäinen
ilta on prologi (`arki.prologi()` = ei lippua `yo_1` eikä `arki_vanha`, näytös 1; tila tarina-lipuissa, ei
`hommat.nights`issä, joka nollautuu häädössä). Santtu kävelee kerran vastaan takapihalle (`VASTAAN_LOCAL`, lippu
`santtu_vastassa`) ja huikkaa. Ensimmäinen puhe (`arki.hello`, puheikkuna) asettaa `ilta_auki` ja `ilta_esitelty`, ja
sen jälkeen päiväkirjaan tulevat illan vaiheet: iltakahvit tuvan keittimellä (`arki_kahvi`, kuppi Santulle: `ilta_kahvi`),
halot nuotioon (`arki_halko`, kirjataan latoessa nuotioon tai saunan pesään), kalja vieraan kannolla Santun vieressä
(`arki_kalja`) ja yö mökillä (`yo_1`, kerrossänky tai sammuminen; vaihe kuittautuu myös hommapäivistä). HUD näyttää
tavoiterivin (`arki.tavoite_rivit`) ja tutka oranssit merkit (`arki.merkit`). Sääntökupla ja esittelykävely (patja, sauna,
huussi) poistettiin. Ensimmäisenä hommapäivänä aamulla heippalappu (lippu `heippalappu`, `arki.heippa_day`), ja Santtu
on Vaalassa klo 12 asti (`arki.santtu_poissa`, yksi lähde: mökki, tupa, hermot, juttelu, katsominen, puuhat, pihapelit
ja minipelien katsoja). Luvun 1 lopussa kuistin ilta. Hommavaihe on `quests.hommat_ehto`: eri päivien viimeisin arvio, vähintään 3
päivää ja 2 ≥ 3★ (häätö 1★ on päivä); päiväkirjassa "päivät x/3, hyviä (≥ 3★) y/2". Ensimmäisten korjatun
savusaunan löylyjen keskustelu (lippu `loylyt_juttu`) ei toistu. Kuistin ilta (lippu `ilta_kuisti`, vapaaehtoinen):
ensimmäinen oma ruoka (itse savustettu kala `arki.oma_kala`, tai savustimen makkara) syötynä klo 18–04 mökin lähellä,
kun Santtu on kotona; muulloin syöty ei kuluta lippua. Päiväkirjan rivi kertoo ajan (klo 18 jälkeen), ja liian
aikaisin tai Santun ollessa poissa syödystä tulee viesti (`arki.gd kuisti_este`, `ILTA_ALKAA`/`ILTA_LOPPUU`).
- **`ei_esta`-vaihe** (`quests.gd`): ei estä seuraavia vaiheita (ensikerrat, hommat, kuisti). `active_step` ohittaa sen;
  kun estävät on tehty, luku jatkuu pakollisesta `ei_esta`-vaiheesta (ei hypätä seuraavaan lukuun). `open_steps` antaa
  ne ennen aktiivista (hommavihje ennen saunavihjettä). Lippuvihjeinen vaihe ei näy päiväkirjassa ennen lippua.
- **Vanha tallennus** (siirto kerran `quests.sync`:ssä, kun lippu `arki_161` puuttuu; uusi peli asettaa sen): Santun
  tavannut saa `arki_vanha` ja `ilta_esitelty` (uudet rivit piiloon, ensikerrat eivät lukitse), tehty vanha luku
  `hommat_ok` (ei avaudu uudelleen) ja käydyt löylyt `loylyt_juttu` (keskustelua ei pelata jälkikäteen).
- **Prologin siirto** (kerran, kun lippu `prologi_iv` puuttuu; uusi peli asettaa sen, `quests.gd siirra_prologi`):
  Santun tavannut, `arki_vanha`, myöhempi päivä (päivä > 1) tai nukuttu yö (`hommat.nights` >= 1) saa `yo_1`,
  `heippalappu`, `ilta_auki` ja `ilta_esitelty` (ilta on jo eletty). `quests.sync` tekee Santun ja `arki_vanha`n osan,
  `main.gd _load_game` päivän ja öiden osan. Kesken ensimmäisen illan tallennettu peli (päivä 1, ei öitä, Santtua ei
  tavattu) jää uudelle polulle.

**Harmaa siemen:** Korpi-Kalle pyytää kantamaan pontikkapannun tavarat kuusikkoon 5 markalla. Ensimmäinen harmaa markka.
Santtu huomaa savusta: "Kallen hommiin ei kannata sotkeutua." (luottamus −2, ei muuta).

**Pelissä (#162, `scripts/kalle_keikka.gd`):** Kallen valikossa "Onko kantohommia?" kerran päivässä. Serkku on jättänyt
kaksi sokerisäkkiä ja sinisen muovitynnyrin Uutelanperäntien varteen kuusen alle (`PINO_LOCAL`, 79 m pannulta ja 109 m
Santun kannolta, pihan näköpiirin ulkopuolella; tutkassa Ta, kuorman kanssa pannu Pa). Kuormat kannetaan olalla yksi
kerrallaan (säkki, säkki, tynnyri; kävely ja juoksu 0,8-kertaiset, E pinon vieressä palauttaa kuorman). Viimeisestä kuormasta
Kalle maksaa käteen: `ansio(palkka, "harmaa")`, palkka 5 mk ja +2 mk joka keikalta (enintään 15 mk), lippu `kalle_keikka`.
Jokainen kuorma tarttuu savuna vaatteisiin. Santtu huomaa keikan, jos hän näkee kuorman (alle 22 m, +6 m joka tehdyltä
keikalta, enintään 46 m) tai haistaa savun puheetäisyydellä (haju kestää 45 pelin minuuttia viimeisestä kuormasta, +15 min
joka keikalta, enintään 120; uinti ja löylyt pesevät): repliikki ja luottamus −2 (`kalle_keikka`, kerran päivässä).
Ensimmäinen huomautus on yllä oleva repliikki, seuraavat kovenevat ("Mää en tykkää tästä", "Kohta tietää nimismieskin").
Testi `tools/testit/aja.sh scene kalle_keikka` (logiikka ja kuvat).

### Luku 2: Kaisua (`luku7`, ennen "Talkoissa", ei enää rinnakkainen)

Ensimmäiset omat rahat ja ensimmäinen ihminen Santun lisäksi, joka luottaa. Emännän talkooruoka ja isännän puheet ovat
aikuisen elämän malli. Raijan paalikauppa on ensimmäinen oma kauppa.

1. Santtu vinkkaa Kaisuan isännästä (nykyinen vihje).
2. Heinäketju: niitto, karhous, paalaus, paalit latoon (pakollinen).
3. Yksi muista ketjuista: vilja (puinti, kuivuri) tai kevättyöt.
4. Raijan paalikauppa.
5. Talkooruoka: emäntä kysyy perhettä. Valinta: kerro totuus (luottamus +, Helena-luvussa emäntä on puolestapuhuja) tai
   valehtele leskeksi (ei vaikutusta nyt, mutta emäntä kertoo myöhemmin Helenalle, harmaa +).

**Harmaa:** isäntä tarjoaa kerran pimeää keikkaa (aja naapurin heinät ilman kuittia, kaksinkertainen palkka). Ei vastaa
huumeelle mitään, mutta kirjataan harmaaksi.

**Pelissä (#163):** isäntä esittelee työt vasta, kun Santtu on vinkannut (tai luku 1 on tehty); sitä ennen hän käskee tehdä
Santun pihahommat, eikä koneisiin pääse. Pakolliset vaiheet ovat heinäketju (niitoksi riittää neljäsosa pellosta) ja Raijan
paalikauppa, muut ovat vapaaehtoisia. Muiden peltojen työt (`m_ketju` ym.) antavat lisäpalkkaa ja mainetta. Ensimmäisellä talkooruoalla emäntä kysyy perheestä (keskusteluikkuna, emäntä on
pirtissä): totuus antaa luottamusta +3 (`emanta_totuus`, kerran) ja lipun `emanta_totuus`; valhe ("oon leski") antaa 10 mk
harmaana ("leskelle") ja lipun `emanta_valhe`. Pimeä keikka on Ojanvarsi ("oikeesti Heikkisen pelto"): tarjous kerran heinätalkoiden
jälkeen, otettuna pellon heinätyöt ja paalit latoon tuplana harmaana, kunnes paalit ovat latossa (`kaisua_pimea_ota`, `_tehty`,
`_ei`). Isännän kuusi elämänohjetta (kerran päivässä) ja emännän repliikit ruoalla ovat aikuisen elämän malli. Kun luku 2 on
tehty, isäntä antaa konevajasta tynnyrinvanteet (`kaisua_vanteet`) luvun 3 tarvikkeiksi. Myöhemmät luvut lukevat liput
(emäntä puolustaa tai paljastaa, Helena-luku). Testi `tools/testit/aja.sh scene kaisua_luku2`.

### Luku 3: Tynnyrisauna (`luku_tynnyri`)

Keskimmäisen laavun tynnyrisauna on lahonnut. Santtu on luvannut sen kylälle kesäksi, mutta selkä ei kestä. Tämä on
näytöksen mestarinäyte: sankari tekee sen yksin, ja Santtu vain katsoo. Tynnyrisauna on tarinan tunteellinen keskikohta:
löylyissä Santtu puhuu suoraan ("Sää et tarvi vaimolta anteeks peliä vaan sitä, ettet nähny sitä ihmistä"), ja Ranta-Rosvon
viskikätkö on viimeinen kiusaus ennen kylille lähtöä.

1. **Tarvikkeet:** tervaa omasta tervahaudasta (vähintään 20 l), laudat sahaamalla (sahaus-minipeli) ja vanteet Kaisuan
   konevajasta (isäntä antaa, jos luku 2 on tehty).
2. **Kuljetus:** Kaisuan isäntä vie tavarat traktorin peräkärryllä laavulle, koska tie on mopon matka. (Alkuperäinen ajatus
   oli soutuvene, mutta mökin Likanen ja laavun Keskimmäinen eivät ole yhteydessä: valittu 11.12.)
3. **Korjaus:** uusi minipeli laavulla (kodan minipelien pohja): vanhat laudat irti, uudet tilalle, vanteet kiristys,
   tervaus, kiuas. Rakenne kuten savusaunan korjaus, mutta ilman Santun neuvoja (vihjeet vain kysyttäessä, ja jokainen
   kysymys laskee lopputähtiä).
4. **Ensimmäiset löylyt:** Santtu ja Korpi-Kalle tulevat paikalle. Löylyjen jälkeen Santtu ojentaa mopon avaimet:
   "Nyt sää oot valmis." Legendaarinen hetki **Tynnyrisauna**.

**Pelissä (#164, `tynnyrisauna.gd`):** luku 3 avautuu luvun 2 jälkeen Santun vihjeestä (`t_alku`). Keräysvaiheet ovat
rinnakkain: tervahaudan terva menee saunalle 20 litraan asti (ei rahaa, ylimenevä Santulle), mökin sahapukilla Q sahaa
lautoja (lauta-tila: 42–58 cm ja suora pää kelpaavat, 12 kpl) ja vanteet tulevat luvun 2 lopussa isännältä. Kun kaikki on
koossa, isäntä vie ne traktorilla (välianimaatio: lastaus mökin ajotiellä, Keskimmäisen laavulla rikkinäinen sauna ja purku
rantaan; lippu `tynnyri_kuljetettu`). Laavun tynnyrisauna on rikki (lahot ja puuttuvat laudat, löysät vanteet, raollaan oleva
ovi ja kylmä kiuas), eikä se lämpiä ennen korjausta (`tynnyrisauna_korjattu`, #165), myöskään näytöksessä 2.
Testi `tools/testit/aja.sh scene tynnyri_tarvikkeet`.

**Korjaus (#165, `tynnyri_korjaus_game.gd`):** kun tarvikkeet ovat laavulla, mökin Santulta valitaan "Lähdetään laavulle
korjaamaan tynnyrisauna": häivytys vie kameran laavulle (pelaajan hahmo jää mökille, koska laavulle ei näytöksessä 1 kävellä),
ja Santtu istuu kannolla kasan takana (`tynnyri_laavu.gd`). Peli on kodan minipelien FPS-pohja saunan kehyksessä, viisi
vaihetta: lahot palat irti sorkkaraudalla (neljä tummaa, sammaleista palaa; ehjän laudan vääntö on virhe), kuuteen reikään
kaksi lautaa kuhunkin ja jokaiseen kaksi naulaa (12 sahattua lautaa, 24 naulaa; ohi lyönti on virhe), kaksi vannetta kasasta
kuoreen ja pultin kiristys (liika kiristys katkaisee pultin, lukitus vihreällä), kyljen tervaus pensseli pohjassa (paikalleen
jäänyt pensseli valuttaa) ja oven päädyssä piippu suoraan, ovi auki, puut pesään ja tuli. Santtu ei neuvo ilman kysymystä:
hyppynäppäin kysyy vaiheen vihjeen, ja tähdet tulevat kysymyksistä (ei yhtään: kolme, yksi tai kaksi: kaksi, enemmän: yksi).
Keskeytys palauttaa saunan rikkinäiseksi. Valmiina lippu `tynnyrisauna_korjattu`, tähdet ja kysymykset tallennukseen
(`[tynnyrisauna]`), kello +2 h. Testi `tools/testit/aja.sh scene tynnyri_korjaus`.

**Ensilöylyt ja avaimet (#166, `main.gd _tynnyri_loylyt`, `cutscene.gd tynnyri_saapuminen`, `mopon_avaimet`):** korjauksen
jälkeen mökin Santulta "Lähdetään tynnyrisaunan ensilöylyihin laavulle". Välianimaatio laavulla: korjattu sauna savuaa,
sankari odottaa ovella, ja Santtu ja Korpi-Kalle tulevat metsätietä saunan kylkeä pitkin; Kalle vihjaa Ranta-Rosvon pullosta.
Sitten löylyt (`sauna_relax`, tynnyrisaunan asettelu) Santun kanssa, ja Santun suora puhe (`TynnyriSauna.LOYLY_JUTTU`). Lippu
`tynnyrisauna_tehty`, legendaarinen hetki **Tynnyrisauna** ja kello +2 h. Mökillä **viimeinen kiusaus**: Kalle kysyy,
lähdetäänkö Rosvon pullolle. Lähtö: lippu `tynnyri_rosvo`, luottamus −5 (kerran), Rosvon viskikätkö tyhjä (juotiin), humala ja
ilta kuluu; Santtu antaa avaimet aikaisintaan seuraavana päivänä jutellessa. Kieltäytyminen: jos ehto on täynnä, välianimaatio
mökin takana mopon luona: Santtu ojentaa avaimet ("Nyt sää oot valmis.") ja otsikko "NÄYTÖS II: VAALA"; muuten Santun syy
(luvut kesken). Testi `tools/testit/aja.sh scene tynnyri_loylyt`.

**Ehdot näytöksen loppuun (mopon avaimet):** luvut 1–3 tehty. Mopon voi myös **varastaa** (avaimet kuistin naulasta yöllä): Vaala aukeaa
heti, mutta luottamus putoaa 20 ja kuumuus nousee 10. Kenenkään ei ole pakko olla kiltti. Pelissä (#166) avaimet roikkuvat kuistin
seinän naulassa penkin yllä (`Mokki.AVAIN_NAULA`); päivällä "Santtu näkee pihalle", yöllä 22–05 E ottaa ne (liput
`mopo_varastettu`, `mopo_avaimet`, näytös 2). Santtu muistaa: tervehdys kolmena päivänä (`TynnyriSauna.SANTTU_VARKAUS`).

**Kesto ja luottamus (#167):** `tarina_paapeli` laskee tyypillisen pelin luottamuksen päivä päivältä (hommat 3–4★ joka
päivä, savusauna, kaksi Kaisuan ketjua, totuus emännälle, tervahauta kolmena päivänä, rehellinen ansio joka toinen päivä,
tynnyrisaunan korjaus +5 ja ensilöylyt +8): 0, 5, 17, 25, 35, 45, 58, ja avaimet tulevat päivänä 7, kun luvut ovat valmiit
(tavoite 5–7, testi tarkistaa). Ennen tynnyrisaunan luottamusta avaimet tulivat vasta päivänä 8.

**Rahat (#167, V-251):** näytöksessä I ei ole pakollisia menoja: Santtu majoittaa, nälkä on vain yksi päivän arvotuista
tiloista (aamulla −1, ei vaadi syömistä), ja tynnyrisaunan tarvikkeet tehdään itse. Raha kertyy siis tuloista miinus
vapaaehtoiset ostot (kauppa-auto, Kallen pontikka, kotiviinin aineet, Kaisuan apumies 15 mk). `tarina_paapeli` laskee
saman tyypillisen pelin markkoina pelin omista hinnoista ja Kaisuan peltojen oikeista pinta-aloista (Kotipelto 0,71 ha,
Tienvarsipelto 0,55, Isopelto 2,14, Ojanvarsi 0,97):

| Lähde | Määrä |
|---|---|
| Santun palkkio | 10 mk vain, kun kaikki hommat on tehty (5★); 3★-päivänä ei mitään |
| Tervahauta | 1,5 mk/l, täysi tynnyri 40 l = 60 mk kerran päivässä (luvun 3 aikana 20 l saunalle ilmaiseksi) |
| Kaisua | Kotipellon heinät 79 mk, Tienvarsipellon vilja 55 mk, Isopellon kevättyöt 238 mk, Raijan tilaus 24 mk |
| Harmaa | Kallen keikat 5–15 mk (kuusi keikkaa 60 mk), emännän "leskelle" 10 mk, Ojanvarren pimeä keikka 219 mk |

- **Tyypillinen** (palkkio joka toinen päivä, terva kolmena päivänä 3/4 tynnyristä, Kotipelto, Tienvarsipelto ja Raija,
  kaksi kuutosta ja makkarat): saldo päivittäin 20, 30, 60, 191, 285, 276, 276, 286 mk; ansaittu 303 mk rehellisesti,
  ostot 37 mk. Riittää näytöksen II alkuun (uusi akku 45 mk ja viikko Gasthausissa 40 mk) ja Kiertotien takuuseen ja
  kalusteisiin (255 mk), kun Santun suositus tulee.
- **Ahkera** (kaikki joka päivä: palkkio, täysi tynnyri, kaikki pellot, Kallen keikat, valhe ja pimeä keikka): 1 184 mk,
  josta harmaata 289 mk (tien osuus 0,25, siis harmaa jo näytöksessä I). Tämä on 1,8 kertaa halvin auto ja vie
  näytöksen II rahapaineen. Raja on laskettu vain markkoina: mahtuuko kaikki päiviin, ei tiedetä (V-251).

---

## Näytös II: Vaala

Mopolla Vaalaan (nykyinen mopomatka). Paapeli on edelleen koti: siellä nukutaan, Santun hommat jatkuvat (lappu tulee vain,
jos on yöpynyt mökillä), ja Kaisua maksaa. Vaala on paikka, jossa raha liikkuu ja valinnat alkavat.

### Luku 4: Vaala (`luku3`, laajennettu)

Vaiheet (kaikki olemassa olevaa sisältöä; kohdista 2, 6 ja 7 riittää kaksi, ja 8 on vapaaehtoinen):

1. **Siitari:** ensimmäinen kalja ja baarimikko, joka kertoo kylän (vihjeet lavalle, torille ja työkkärille).
2. **Tori ja Zabuki:** mopopojat ja kiihdytys. Voitto tuo kunnioituksen, ja pojat kertovat "lisäansioista" (huumetien ovi).
3. **Lava:** tanssit tai pummilla aidan ohi.
4. **Työkkäri:** jonoon kahdeksalta, kesäduuni (hanttihommat). Virkailija antaa kortin: "Kajaanissa on paperitehtaalla
   sijaisuuksia, jos sulla on suosituksia." Tämä on rehellisen tien punainen lanka Kajaaniin.
5. **Asema:** ensimmäinen kohtaaminen Helenan kanssa (luku 5).
6. **Amikset ja Talbot:** korjaus ja maalaus. Talbotin akku: Pertza tarjoaa "löytynyttä" akkua puoleen hintaan (harmaa)
   tai ostetaan K-Marketista (rehellinen). Valmis Talbot tuo maineen ja Masan, joka myöhemmin ajaa muuttokuorman.
7. **Turnajaiset:** Neittävän pelto ja Vaalan tori.
8. **Valentin Vaalan elokuvapäivät:** Veturitallilla arkistoelokuva Vaalasta. Sankari näkee filmillä, miltä kylä näytti
   ennen, ja alkaa tehdä uutta peliä Vaalasta (uusi levyke "NORMIPÄIVÄ v0.1"). Tästä alkaa loppujen kehys.

Tarinaan sopiva pieni lisä: kirjastossa joku on lukenut sankarin pelistä Vaalan Seudun Lehdestä ja tunnistaa hänet.

**Pelissä (#169, `quests.gd luku3`):** Siitari on ensimmäinen vaihe (Santun vihje). Sen jälkeen
päiväkirjaan tulevat ensin lava, työkkäri ja asema, ja kun ne on tehty, kiihdytys, Talbot, turnajaiset ja elokuvapäivät.
Kiihdytyksestä, Talbotista ja turnajaisista riittää kaksi ([tarinan-ohjaus.md](tarinan-ohjaus.md)). Osan sisällä järjestys on vapaa. Vaiheet
kuitataan olemassa olevilla ensikerroilla (`siitari`, `lava`, `mopokisa_voitto`, `helena_tavattu`, `talbot_maalattu`,
`turnajaiset`). Työkkärin ensimmäinen jonotus näytöksessä 2 antaa paperitehtaan kortin (lippu `tyokkari_kortti`,
`main.gd TYOKKARI_KORTTI`). Elokuvapäivien esitys näytöksessä 2 antaa uuden pelin idean ja levykkeen "NORMIPÄIVÄ v0.1"
(lippu `uusi_peli`, `VVAALA_UUSI_PELI`); vaihe on valinnainen, koska esitykset ovat vain 28 päivän jakson lopussa. Vanha
tallennus, jossa luvun kolme vanhaa vaihetta on tehty, jatkaa lukua uusilla vaiheilla. Talbotin akun valinta (#227) ja
Masa muuttokuskina (luku 6) on tehty. Tekemättä: kirjaston tunnistus (docs/avoimet-viat.md V-281). Testi `aja.sh scene tarina_vaala`.

### Kolme tietä Vaalassa

Kaikki ovat auki yhtä aikaa. Rahaa kämppään tarvitaan, ja jokainen tie tuo sen eri tahtiin. Huumekaupan osat ovat jo
pelissä (`scripts/rikos/`): apteekin takaovi, klaffipöydän jatkaminen, myynti lavan teineille ja torin mopopojille, velka
mopopojille (perintä), valeostaja (PIDÄTETTY) ja yliannos (Santtu elvyttää). Miksi sankari lähtee mukaan: rahaa takuuvuokraan
tarvitaan nopeasti, ja mopopojat tarjoavat ensimmäisen annoksen luotolla. Ristiriita on tarinan moottori: elämää louhitaan
uomilleen tavalla, joka vie sitä samalla kauemmas.

| | Rehellinen | Harmaa | Huume |
|---|---|---|---|
| Lähde | työkkäri, pullot, Kaisua, Santun hommat, terva, turnajaiset | Korpi-Kallen pontikan kuskaus Vaalaan (mopon tavaratelineellä, ratsiariski), "löytyneet" osat amiksille, kirppispöydän tiskin alta, pimeät heinäkeikat | apteekin takaovi, myynti teineille, mopopoikien luotto |
| Tahti | hidas (noin 30–50 mk/päivä) | keskinopea (50–90 mk) | nopea (100+ mk) |
| Riski | väsymys, ei muuta | kuumuus +5…10 keikalta, Santun luottamus, jos jää kiinni | kuumuus, velka, valeostaja, yliannos |
| Ovi Kajaaniin | työkkärin kortti, Kaisuan ja Santun suositus | Korpi-Kallen serkku Kajaanin torilla (kojupaikka) | kuriirikeikka Kajaanin linja-autoasemalle (näytös III) |

**Harmaan välitila:** kauppaa vain velan maksuun -sääntö. Jos velkaa on, mopopojat ottavat sen pontikkana tai osina
(harmaa, ei huumetta), mutta vain kerran viikossa. Näin huumetieltä voi palata kalliisti mutta ilman tappelua.

### Luku 5: Helena

Helena (nykyinen `rikos/helena.gd`) laajennetaan kertaillasta tarinaksi. Hän jäi Vaalaan, koska kyyti Kajaaniin jätti, ja
hän jää viikoksi serkun luo Sahanrantaan. Hän haluaa Kajaaniin: siellä on sisko ja työpaikka kampaamossa syksyllä.

1. **Laiturilla** (nykyinen): kylmät ja kyyti Uiton saunalle. Helena +15.
2. **Siitarin karaoke:** duetto. Hyvä suoritus Helena +10. Huono, mutta yritys, +5.
3. **Lavalla:** Kesäillan valssi (nykyinen onnellinen loppu) Helenan kanssa. Helena +15.
4. **Paapelissa:** Helena tulee mopon takana mökille. Santtu tarkastaa hänet, ja ilta tynnyrisaunalla. Santtu sanoo jälkeen:
   "Tuo on liian hyvä sulle. Älä sössi." Helena +10, luottamus +5.
5. **Lupaus:** Helena kertoo lähtevänsä Kajaaniin ja kysyy, tuleeko sankari perästä. "Tuu sitte ku sulla on jotaki." Tästä
   seurustelu on virallista, ja päiväkirjaan tulee "Helena odottaa Kajaanissa".

**Helena huomaa tien.** Jos huume > 0 ja Helena näkee myynnin, perinnän tai yliannoksen, hän antaa yhden varoituksen
(Helena −20). Toisesta kerrasta hän lähtee aikaisemmalla junalla, eikä luku 5 valmistu. Hänet voi voittaa takaisin vain
velattomana ja kahden viikon puhtaalla jaksolla (ei huumetuloja): kirje Kajaanista.

**Seurustelu on tehty:** vaiheet 1–5 ja Helena ≥ 45 (luvun 5 kertanousut 45–50; raja 60 olisi vaatinut Kiertotien vierailuja luvusta 6, 13.12.).

### Luku 6: Oma kämppä

Muutto pois mökiltä: sankari näyttää, että pärjää ilman Santun siipien suojaa. Kämppä on uusi aloituspaikka: aamu alkaa
sieltä (WASTED ja yön raja herättävät kotoa), ja Paapeliin ajetaan mopolla.

Kolme kämppää, yksi kerrallaan:

| Kämppä | Hinta | Ehto | Erikoista |
|---|---|---|---|
| **Kiertotie 3:n sivuasunto** (`vaala_kiertotie.gd`; talot ovat yksikerroksisia, joten "yläkerta" on päädyn oma asunto) | takuu 150 mk + vuokra 60 mk/viikko | Santun suositus (luottamus ≥ 60) tai Kaisuan emännän (talkooruoasta totta) | puhdas, Helena viihtyy (+5/vierailu) |
| **Matkustajakodin huone** (Vaalantie 16, punainen puutalo) | 40 mk/viikko käteisenä, ei takuuta | ei mitään | harmaa: emäntä ei kysele, mutta ei myöskään suosittele |
| **Aseman yläkerran kämppä** | ilmainen | mopopojat järjestää, jos velka on auki tai myyty ≥ 5 annosta | huume: kämppä on varasto, Roivainen ratsaa sen, jos kuumuus > 70 (PIDÄTETTY) |

Muuttopäivä: tavarat mopolla ja Talbotilla (Masa ajaa, jos Talbot on valmis), Santtu tuo vanhan nojatuolin. Legendaarinen
hetki **Oma kämppä**. Vuokra veloitetaan maanantaisin. Jos se jää maksamatta kahdesti, kämppä menee, ja ollaan taas Paapelissa.
Kalusteet (sänky Santun vintiltä, pöytä ja jääkaappi K-Marketin ilmoitustaululta) näkyvät kämpässä, kun ne on ostettu.

Santtu ja mökki muuttuvat: Santtu soittaa ja pyytää käymään ("Halot ei hakkaa ittiään"), ja lauantain saunavuoro Paapelissa
on toistuva tapahtuma (luottamus +2/kerta).

**Kajaani avautuu**, kun luku 4 on tehty, kämppä on hankittu ja luku 5 (seurustelu) on tehty. Ilmoitus: Helena soittaa
kämpän puhelimeen Kajaanista. Juna, linja-auto ja taksiretket Kajaaniin aukeavat samalla (muut retket ovat auki jo
näytöksessä II, kuten avainten välianimaatio lupaa).

### Sivujuoni: Laavun porukka (Joni ja Esa)

Päätetty 22.12.2026. Kun mopo on saatu, Neittävällä ei ole tarinassa muuta kuin Santun hommia ja Kaisuan töitä. Joni ja Esa
antavat syyn palata: korjattu tynnyrisauna saa vakioporukan, ja porukasta tulee sankarin ensimmäiset omat kaverit Santun
jälkeen. Juoni kulkee Vaalan lukujen rinnalla eikä estä niitä. Salaiseen loppuun 7 (Paapelin isäntä) vaaditaan pelattu
Neittävän Open (`rikos/muutto_kajaani.gd`). Kaikki neljä vaihetta on tehty (23.12.2026); sisältö: [pelin-sisalto.md](pelin-sisalto.md).

- **Joni** on golfari (hcp 26): mursunviikset, tweed-lätsä, valkoinen pikee, neuleliivi, prässihousut ja selässä Sandels-laatikosta
  tehty rinkka. Puhelias, haaveilee isoista, ahne kisoissa.
- **Esa** on erämies: vihreä flanelli, erähousut, parta, huopahattu ja lapikkaat. Vähäpuheinen ja tarkka, piirtää kartat käsin.

**Osa A: Neittävä** (avautuu, kun `tynnyrisauna_tehty`, näytös II ja ensilöylyistä on nukuttu yö):

1. **Kohtaaminen:** laavun nuotio palaa ja saunan piippu savuaa. Joni ja Esa ovat vallanneet saunan eivätkä usko, että sankari
   korjasi sen. Asia ratkaistaan löylykisalla tai helikopterikisalla laiturilla: kun kestää lauteilla kauemmin tai pyörittää
   paremmin kuin toinen heistä, pääsee porukkaan.
2. **Porukka näkyy Neittävällä:** laavu on heidän leirinsä. Iltaisin nuotiolla on makkaraa ja Sandelsia, päivällä Joni lyö
   palloja Kaisuan pellon laidassa ja Esa on metsästyslavalla.
3. **Jonin haave:** Neittävän golfkenttä. Kaisuan isäntä on vihainen, koska heinistä löytyy palloja. Sankari sovittelee
   (pallot pois pellolta ja talkooapua), Esa piirtää radan, ja kolme reikää rakennetaan.
4. **Esan yövahti:** susi liikkuu laavun ja Kaisuan lähellä. Vahtiyö nuotiolla, ja Esa opettaa, miten sutta ja karhua väistetään.
5. **Neittävän Open:** Joni, Esa, Santtu, Korpi-Kalle ja Kaisuan isäntä kisaavat, illalla saunotaan. Legendaarinen hetki.
6. **Kisojen jälkeen:** golf, löylykisa ja laavuillat jäävät toistettaviksi, ja molemmat tulevat mökkibileisiin.

**Osa B: Vaalan tuparit** (avautuu, kun kämppään on muutettu ja porukka on tuttu):

1. **Kutsu** kämpän puhelimesta tai laavulla; Joni haetaan mopolla rinkka selässä. *Muutos suunnitelmaan (23.12.2026): alun perin
   molemmat piti hakea yksi kerrallaan. Toinen samanlainen ajo olisi ollut toistoa, joten Esa ei istu moottorin päälle, vaan
   oikaisee suon yli ja on kämpän ovella ennen mopoa.*
2. **Ilta kämpässä** riippuu kämpästä: Kiertotiellä naapuri koputtaa seinään ja meteli syö takuuta, matkustajakodissa vieraat
   hiipivät emännän ohi, aseman kämpälle tulevat mopopojat kutsumatta ja Roivainen voi ratsata.
3. **Siitari:** kolmen miehen karaoke. Esa laulaa vasta kolmannen kaljan jälkeen.
4. **Vaalan yögolf:** Siitarilta torille keskellä yötä. Väylä on kylän raitti; ikkunat, autot ja Roivainen ovat esteitä. Sama
   golfpeli kuin Neittävällä.
5. **Aamu:** Joni nukkuu lattialla ja Esa ulkona ("sisällä on liian kuuma"). Lahjat jäävät kämppään näkyviin: hirvensarvet ja
   Sandels-laatikosta tehty lamppu. Sen jälkeen he soittavat silloin tällöin.

**Tekojärjestys:** (1) kohtaaminen ja porukka näkyviin, (2) golfpeli ja kolme reikää, (3) yövahti ja Neittävän Open, (4) tuparit ja
yögolf. Golf tehdään kunnolla heti, koska sitä käytetään kahdessa paikassa.

---

## Näytös III: Kajaani

Vaala ja Paapeli pysyvät pelattavina: kämppä on koti, ja Kajaaniin mennään päiväksi junalla tai linja-autolla (mopo
mukana junassa, nykyinen). Helena on Kajaanissa: hänet tapaa iltaisin siskon luona tai Pitkässä Tanelissa.

### Luku 7: Kajaanissa käydään

Tavoite: toimeentulo ja asunto Kajaanista. Kaikki kolme tietä jatkuvat isommin.

- **Rehellinen:** paperitehtaan sijaisuus. Tarvitaan kaksi suositusta kolmesta (Santtu ≥ 70, Kaisuan isäntä, työkkärin
  kortti + kertausharjoitus vähintään "Tyydyttävä"). Pitkän Tanelin Tero (kädenväännön voittaja) puhuu työnjohtajalle.
- **Harmaa:** Korpi-Kallen serkun koju Kauppatorilla (`getaway`-tehtävän torikoju): käytettyä tavaraa, josta osa on
  "löytynyttä". Pilluralli-pojille osia. Kumpikin tuo rahaa, ei kysymyksiä.
- **Huume:** mopopoikien pomo antaa kuriirikeikan: paketti Vaalan apteekin takaovelta Kajaanin linja-autoaseman
  säilytyslokeroon. Matkalla poliisin moporatsia tai valeostaja (nykyiset osat). Kolmas keikka tuo tarjouksen: "Kajaanissa
  on kämppä valmiina, jos jatkat."
- **Helena:** kolme iltaa (Pitkän Tanelin pubivisa, Runoviikko, Kajaanin linnan rauniot illalla). Viimeisenä iltana hän
  näyttää vuokrailmoituksen: "Tämä vois olla meiän."

**Pelissä (#170, `quests.gd luku_kajaani`):** vaiheet tehdas, koju, kuriiri ja Helena ovat valinnaisia ja rinnakkaisia;
luku on tehty toimeentulolla (`tehdas_vuoro`, `koju_paikka` tai `kuriiri_kamppa`) ja asunnolla (`helena_ilmoitus`,
`kajaani_ilmoitus` Hotelli Valjuksen ilmoitustaululta tai `kuriiri_kamppa`). Osat `rikos/paperitehdas.gd`, `koju.gd`,
`kuriiri.gd` ja `helena.gd`; tarkemmin [pelin-sisalto.md](pelin-sisalto.md) "Luku 7 Kajaani".

### Luku 8: Muutto

Muutto käynnistetään Kajaanin kämpän ovelta, kun toimeentulo on (työ tai koju tai keikat) ja muuttoraha 200 mk on koossa.
Ennen muuttoa peli kysyy kerran: "Muutetaanko? Tästä ei ole paluuta." Kaikki muu on jo päätetty teoilla. Loppu valitaan
mittareista muuttopäivän aamuna. Muutto ei lopeta peliä: Vaalan tilanne (velat, maine, kontaktit) kulkee mukana.

**Pelissä (#170, `quests.gd luku_muutto`, `rikos/muutto_kajaani.gd`):** kun luku 7 on tehty, asunnon talon kadun
puoleiseen seinään tulee ovi ja rapun kyltti (`B.sign_plate`): Helenan vuokrailmoitus vie keskustaan Pohjolankatu
12:een, Valjuksen ilmoitus ja kuriirin kämppä Lehtikankaalle Sudenpolku 4:ään (90-luvun kerrostalot OSM:stä). Ovi kysyy
kerran, kun 200 mk on koossa (vähemmällä se kertoo summan); suostuttua raha lähtee, yö on Valjuksessa ja muuttopäivän aamuna
loppukohtaus pelataan kämpän ovella (`cutscene.gd tarina_loppu`: muuttolaatikot, lopun hahmot 3D:nä, repliikit,
otsikko ja jälkikirjoitus, kamera rajataan laskemalla). Otsikon alla on lopun oma jälkikuva (`loppukuvat.gd`: putka, Paapelin piha,
kuriirin kämppä, kesken jääneet kahvit, katu, peli-ilta tai kanto). Loppu kirjataan päiväkirjaan LOPPU-merkinnäksi (`endings.gd
TARINA`). Loppujen 1–3 ja 7 jälkeen herätään Paapelin kuistilla (1–3: velka ja kuumuus nollaan), loppujen 4–6 jälkeen
jatketaan kämpän ovelta, ja ovi on koti. Jos peli suljetaan yön ja kohtauksen välissä, kohtaus alkaa aamulla alusta.
Liput `muuttoraha`, `muutettu`, `loppu_nahty` ja `loppu_<n>`.

---

## Loput

Tarkistetaan ylhäältä alas, ja ensimmäinen täyttyvä valitaan. Jokainen loppu on oma kohtaus ja päiväkirjan
**LOPPU**-merkintä. Lopun jälkeen voi jatkaa vapaasti pelaamista ("Normipäivä jatkuu"), ja muut loput jäävät haettaviksi.

| # | Loppu | Ehto | Kohtaus |
|---|---|---|---|
| 1 | **Pidätetty** | kuumuus ≥ 90 muuttoaamuna, tai kämppä ratsattu ja kuumuus yhä ≥ 50 | Roivainen odottaa muuttokuorman vieressä. Kajaanin putka, sitten Santtu hakee vankilan portilta vuoden päästä: "Patja on vielä kuistilla." |
| 2 | **Perintä** | velka auki muuttaessa (huumetie) | Uuden kämpän rapussa odottaa mopopoikien pomo. Kassi lentää ulos ikkunasta. Sankari seisoo Paapelin pihassa samalla repliikillä kuin alussa. Kehä sulkeutuu. |
| 3 | **Kuriiri** | tie pimeä, velka maksettu, ei pidätystä | Rahaa on, hieno kämppä (Lehtikangas tai keskusta asunnon mukaan), Helena ei vastaa puhelimeen, Santtu ei soita. Sankari pelaa yksin peliään. Loppuruutu: "HUUMEET ON VAARALLISIA. OIKEASTI." |
| 4 | **Harmaa mies** | tie harmaa, Helena ≥ 60 | Yhteinen kämppä, koju torilla. Helena katsoo kassalaatikkoa pitkään: "Mistä nää tavarat oikein tulee?" Elämä on uomissaan, melkein. Santtu tulee tupaantuliaisiin, mutta jättää kahvit kesken. |
| 5 | **Yksin Kajaanissa** | kaikki muu: Helena < 60 (tai lähti), tai puhdas tie ilman Santun luottamusta 70 | Yksiö, työvuoro tehtaalla, illalla puhelu Santulle. "Ens lauantaina saunaan?" Hiljainen, mutta toiveikas: Helena ohittaa kadulla ja hymyilee. |
| 6 | **Normipäivä** | tie puhdas, Helena ≥ 60, Santun luottamus ≥ 70 | Lauantai: muuttokuorma Talbotissa, Masa ajaa, Santtu tuo savukalaa. Illalla saunan jälkeen sankari näyttää Helenalle uuden pelinsä, jossa Helena on mukana. Helena: "No, ihan näytän ittelleni." Paras loppu. |
| 7 | **Paapelin isäntä** (salainen) | luottamus 100, tynnyrisauna, pelattu Neittävän Open ja kaikki Paapelin legendat (savusauna, tynnyrisauna, mökkibileet), Helena ≥ 80; tarkistetaan ennen 6:ta | Muuttoaamuna Santtu ilmoittaa lähtevänsä siskonsa luo Ouluun ja ojentaa mökin avaimet. Valinta: Kajaani (loppu 6) tai jäädä. Jäädessä Helena muuttaa Paapeliin, ja sankarista tulee se, joka istuu kannolla kahvikupin kanssa. |

Loppujen 1–3 jälkeen jatko alkaa Paapelista: velka on nollattu ja kuumuus 0, ja vain päiväkirja muistaa.
Salaisen lopun ehdot sisältävät 6:n ehdot, joten se tarkistetaan ennen 6:ta (Santun avaimet ensin, sitten valinta);
kaikki, mikä ei osu loppuihin 1–4, 6 tai 7, on loppu 5 (Päätökset 8).

**Vaimo** (päätetty 8.12.): vaimo on vain alussa (alkukohtaus) ja yhdessä puhelussa. Hän ei esiinny, mutta soittaa kerran
(luku 6:n jälkeen) kämpän puhelimeen. Hän on nähnyt Vaalan VHS-temput paikallistelevisiossa ja kysyy, onko sankari
kunnossa. Vastaus ("Ihan normipäivää") näkyy loppukohtauksissa 4–6 jälkikirjoituksena. *Soitto tehty (luku 6,
`rikos/kamppa.gd`, lippu `vaimo_normipaiva`): aikaisintaan päivä Helenan soiton jälkeen; jälkikirjoitus tulee loppujen
mukana.* Ei sovintoa eikä katkeruutta: hän on
vain osa sitä, mistä lähdettiin. Lapsia ei ole tarinassa.

---

## Toteutus

Mitä nykyiseen peliin pitää muuttaa:

1. **Mopon lukitus** *tehty (#160):* avaimet Santulla, kunnes luvut 1–3 on tehty (luku 3 väliaikaisesti
   tehdyksi vain ennen #166:ta). Häätö näytöksessä I vie yöksi Kaisuan latoon. Näytöksen nostavat Santun avaimet
   (`_anna_avaimet`), varastus naulasta yöllä (#166), vanha tallennus (`quests.sync`) ja huijauskoodit `vaala` ja `kajaani`
   (jälkimmäinen suoraan näytökseen III).
2. **Kajaanin lukitus** *tehty (luku 6, #169):* juna, linja-auto, taksiretket Kajaaniin ja Pitkän Tanelin taksi aukeavat Kajaanin ehdosta (taksin valikko näyttää lukon harmaana)
   (Helena soittaa kämppään, lippu `kajaani_auki`, `main.gd _kajaani_auki`). Vanhat tallennukset, joissa Kajaanissa on jo
   käyty (`first:kajaani`), saavat kaiken auki (tila päättelee näytöksen 3, #157).
3. **Uudet mittarit:** *tila tehty (#157):* Santun luottamus, kuumuus ja Helena ovat `tarina_tila.gd`:ssä ja tallentuvat;
   velka luetaan `rikos/velka.gd`:stä. Luottamuksen nousut ja laskut (#158) ja tien laskurit (#159) tehty. Kuumuuden
   nousut ja laskut sekä Riskit-sivun mittari tehty (`rikos/kuumuus.gd`, luku 6): myynti +4, pidätys +15, hiljainen päivä −3.
4. **Luvut `quests.gd`:hen:** *tehty (#157):* id:t säilyivät (`luku2` = 1 Arki, `luku7` = 2 Kaisua, `luku3` = 4 Vaala), uusi
   `luku_tynnyri` (vaiheet #164), lukujen järjestys ja näytös, Kaisua ei ole enää rinnakkainen. Myös `luku_helena`,
   `luku_kamppa`, `luku_kajaani` ja `luku_muutto` tehty.
5. **Uutta sisältöä:** avauskohtaus, tynnyrisaunan korjaus-minipeli, Helenan kohtaukset 2–5 ja Kajaanin illat, kolme
   kämppää ja aloituspaikka kämpästä, kuriirikeikka, Korpi-Kallen kuskaus, serkun koju, paperitehtaan työ ja seitsemän
   loppukohtausta.
6. **Testit:** `--scene=tarina_tila` (tila, tallennus, vanhat tallennukset, #157) ja `--scene=tarina_paapeli` (näytös I
   alusta avaimiin vaihe kerrallaan ja luottamuksen tasapaino, #167); `tarina_kajaani` tehty (luku 7) ja `tarina_muutto` (luku 8: jokainen
   loppu mittarit suoraan asettaen, kohtausten kuvat); tulossa `tarina_vaala`.

## Päätökset

1. **Huumekauppa (6.12.):** "huunekauppa" = huumekauppa; rehellinen tie pidetään, ja teiden välillä taiteillaan (mittarit ja
   tien laskurit, ei haaraumia).
2. **Vaimo (6.12. ja 8.12.):** ei nimeä, koti on pelkkä koti (paikkaa eikä osoitetta ei näytetä). Vain alkukohtauksessa ja yhdessä puhelussa.
   Vanhan rungon vaimo ja lapset Kajaanissa, sovintoloppu ja lasten tapaamiset on hylätty: Kajaanin avaa seurustelu Helenan
   kanssa (mittari `helena`).
3. **Lukujen numerointi (8.12.):** 1 Arki, 2 Kaisua, 3 Tynnyrisauna, 4 Vaala, 5 Helena, 6 Oma kämppä, 7 Kajaani, 8 Muutto.
   Vanhat id:t säilyvät (ks. "Tila pelissä").
4. **Pakotus (8.12.):** järjestys pakotetaan; Vaala avautuu tynnyrisaunan jälkeen (lukitus #160). Vanhoissa tallennuksissa
   jo avattu pysyy auki, ja tekemättömät Paapelin luvut näkyvät ohitettuina.
5. **Sankarin peli (6.12.):** alkuperäinen Normipäivä GitHubissa; tämä on jatko-osa. Näkyy alkuvälianimaatiossa (tehty),
   Vaalan levykkeessä "NORMIPÄIVÄ v0.1" ja lopussa 6.
6. **Santun luottamus alkaa 0:sta (8.12.)**. Mopon avaimiin sitä ei vaadita (1.1.2027): luvut 1–3 riittävät. Santun hommat ovat
   tarinaa vain luvussa 1, ja Kaisuan auettua ne ovat vapaaehtoisia (rahaa ja mainetta). Ruudulla on vain seuraava askel.
7. **Kämpän sisätila (12.12.):** Vaalan kämppään tulee oma sisätila (`kamppa_interior.gd`), kolmena versiona (Kiertotie,
   Gasthausin huone, aseman yläkerta).
8. **Loppujen järjestys ja aukot (13.12., V-263 (2) ja (5)):** järjestys 1, 2, 3, 7, 6, 4, 5: salainen ennen
   Normipäivää, ja loppu 5 ottaa kaiken muun (myös puhtaan tien, kun Helena ≥ 60 mutta luottamus < 70). Ratsattu kämppä
   vie pidätykseen vain, jos kuumuus on muuttoaamuna yhä ≥ 50 (ratsian jälkeen voi jäähdytellä). Kuumuusraja 90 on
   koodissa (`rikos/muutto_kajaani.gd valitse`). Paapelin legendat = savusauna, tynnyrisauna ja mökkibileet.
   Asunto: Helenan ilmoitus keskustaan (Pohjolankatu 12), muut Lehtikankaalle (Sudenpolku 4); kummassakin sama
   kerrostaloyksiön sisätila (14.12., `kamppa_interior.gd` "kerrostalo"), ja aamu alkaa kämpästä.

9. **Oma auto (14.12., #131):** sankarilla on ajokortti voimassa (ratti löytyy jo autovarkauksista ja Talbotista), joten
   auton saa ostaa Kajaanin Kettukallion vaihtoautoliikkeestä luvusta 7 alkaen, kun rahaa on (halvin 650 mk). Humalassa ei
   ajeta. Osamaksu vain tehtaan sijaisuuden saaneelle, ja huumerahalla ostettu auto takavarikoidaan pidätyksessä. Auto ei
   ole tarinan ehto eikä vaikuta loppuihin; se on rahan käyttökohde ja kulkuneuvo Kajaanin ja Vaalan välillä.

10. **Omakotitalo (14.12., #130):** kallein koti ja iso tavoite luvun 7 jälkeen: Hakakatu 14 Lehtikankaalla, 9 000 mk.
    Pankkilaina vaatii vakituisen työn (tehtaan sijaisuus), puhtaat paperit (ei velkaa, kuumuus alle 30) ja käsirahan;
    käteisellä huumerahalla ostettu talo takavarikoidaan pidätyksessä, ja rästit vievät talon pankille. Talo on sen
    jälkeen koti (sisätila, sänky ja aamut), ja ensimmäinen ilta on legendaarinen hetki "Oma talo". Talo ei muuta
    luvun 8 loppuja: muuttopäivän aamu valitsee lopun samoin mittarein.

## Avoimet

1. **Kajaanin koti:** kämpän sisätila ja aamun herätys on tehty (14.12.), samoin oma auto (päätös 9) ja omakotitalo
   (päätös 10); Vaalassa ja Paapelissa autolla ei vielä ajeta (V-274). Talo ei muuta loppua, mutta loput 1–3 ja 7
   vievät sen (aamun rivi) ja 4–6 jättävät (`muutto_kajaani.gd TALO_LOPPU`, 15.12.); loppukohtaukset eivät näytä taloa
   (V-277).
