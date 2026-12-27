# Kaarevat mallit (`scripts/muoto.gd`) ja mopot (`scripts/mopo_malli.gd`)

Laatikoista, lieriöistä ja palloista (`B.boxm`, `B.cyl`, `B.sphere`) koottu esine näyttää läheltä palikalta. `muoto.gd` laskee
kaarevat pinnat verkkona: osat lisätään yksi kerrallaan materiaaleineen, ja `solmu(parent)` tai `verkko()` tekee niistä yhden
verkon, jossa on yksi pinta materiaalia kohden (vähän piirtokutsuja).

| Funktio | Mitä tekee | Esimerkki |
|---|---|---|
| `runko(osat, mat)` | kappale sivukuvasta: `[z, ylä, ala, puolileveys]` peräkkäin | tankki, penkki, lyhtykotelo |
| `avoin(rivit, mat, ulos)` | avoin pinta pisteriveistä, `ulos` = näkyvä puoli | veneen kylki, pohja ja kansi, tuulilasi |
| `loft(renkaat, mat)` | kappale vapaista poikkileikkauksista (`soikio` tekee renkaan) | levyhaarukka, sylinterin rivat |
| `sorvi(a, suunta, profiili, mat)` | pyörähdyskappale: `Vector2(säde, matka)` | lyhty, kopat, kahva, vaimennin |
| `putki` / `putket(pts, r, mat)` | taivutettu putki pisteiden kautta (`putket` = molemmat puolet) | runko, ohjaustanko, teline |
| `levy(piiri, puolileveys, pyoristys, mat)` | silhuetti `(z, y)` paksuutena, reunat pyöristetty (`pyorista` nurkat) | levyrunko, ketjukotelo, kylkikilpi |
| `kouru(polku, lev, syv, mat)` | kaareva lokasuoja | lokasuojat, roiskeläpät |
| `tarra(ala, yla, w, mat)` | koriste kappaleen kyljen pintaa pitkin (`kylki` laskee pinnan, `kentta` muodon) | tankin raidat |
| `pyora(r, g, materiaalit)` | pinnapyörä: rengas, vanne, ristiin pinnatut pinnat ja napa | mopojen pyörät |
| `jousi(a, b, …)` | kierrejousi | iskarit |

- Verkon laskenta vie kymmeniä millisekunteja: pidä valmis verkko staattisessa välimuistissa (`Lukko`), kuten `mopo_malli.gd`.
- Vaihdettava väri annetaan `set_surface_override_material`:lla, jolloin sama verkko käy kaikille väreille.
- `levy`: nurkan säteen on oltava vähintään reunan pyöristys, muuten sisennetty reuna leikkaa itsensä. Silloin lokiin tulee
  "Muoto.kansi: reuna leikkaa itsensä", ja kylki jää auki.

## Mopot

`Mopo.build_model(parent, tyyli, väri, valinnat)` palauttaa pyörien kääntöpisteet `[etu, taka]`. Esikuvat ovat 70- ja 80-luvun
suomalaisia mopoja (kuvat: `docs/tekijanoikeudet.md`).

| Tyyli | Malli | Missä |
|---|---|---|
| `pappa` | levyrunko, harmaat suojukset, tavarateline | oma mopo, turnajaiset |
| `sportti` | putkirunko, kromilokasuojat, pitkä penkki, vilkut | mopopojat (Tunturi-Jani), pihanuoret, ratsian poika |
| `krossi` | korkea muovilokari, nappularenkaat, maski | mopopojat (Pakoputki-Pete), pihanuoret |

Valinnat: `tuki` (seisontatuki alhaalla, parkissa), `peilit` (oletus päällä, turnajaisissa irti), `kilpi` (rekisteriteksti) ja
`kori` (kaljakori papan tarakalla, kaksi kumihihnaa ja koukut sivuputkissa). Kori on omalla mopolla; `mopo.gd set_passenger`
piilottaa sen, kun kyydissä on joku. Kori itse on `scripts/kaljakori.gd` (24 pulloa, 0,40 × 0,27 × 0,30 m), ja samat korit ovat
Kaljakorikeinussa ja rullalautatempussa (`rikos/temput.gd _t5_kori`).

Kaikilla on samat mitat, koska ajoasento (`pose_rider`), keulintatemppu ja tavarateline nojaavat niihin: akselit
(0; 0,3; −0,58) ja (0; 0,3; 0,6), renkaan säde 0,3, kahvojen päät (±0,35; 1,08; −0,46), penkin pinta 0,89, jalkatapit
y 0,213 (kengänpohjan alla) ja papan telineen kansi 0,835.

**Kääntyvä etupää:** haarukka, etulokasuoja, lyhty, tanko, kahvat, peilit ja etupyörä ovat solmussa `Keula`, jonka origo on
ohjausakselilla (`MopoMalli.KEULA`, suunta `OHJAUS`). `MopoMalli.kaanna(parent, kulma)` kääntää (+ = vasemmalle), ja
`MopoMalli.etupaa(parent)` antaa asennon, jolla suoran tangon pisteestä saa käännetyn. Verkot ovat mopon kehyksessä, joten uusi
tankoon kiinnitettävä osa pannaan solmuun `Keula` paikkaan `p - KEULA` (esim. getaway-videon kamera, `mopo.gd set_kamera`).
Ajossa kulma lasketaan kaarteen jyrkkyydestä ja akselivälistä (enintään `OHJAUS_MAX` 21°): hiljaa ajettaessa tanko kääntyy
paljon, kovassa vauhdissa vain vähän. Seisontatuella etupää on kääntyneenä vasemmalle (`PARKKI`).

Testit:

- `tools/testit/aja.sh tscn tools/testit/mopo_kuvat.tscn [--tyyli=pappa]`: kuvat joka suunnasta, mittojen tarkistus ja verkon koko.
- `tools/testit/aja.sh tscn tools/testit/mopo_asento.tscn [--osa=pappa|sportti|krossi|kyyti|ritari|ajo]`: kuljettaja jokaisen mallin
  satulassa, kyytiläinen ja turnajaisten ritari: läpimenotarkistus, ote kahvoista (ranne tavoitteessa, sormet kahvan ympärillä) ja
  lähikuvat käsistä, sama tanko käännettynä 10° ja 21° kumpaankin suuntaan. `ajo`: pelin mopo tasaisella alustalla suoraan,
  hitaissa kaarteissa ja nopeassa kaarteessa (tangon suunta ja kulma, kädet kahvoilla).

### Ajoasento

`Mopo.istu(hahmo, tyyli)` asettaa lantion ja etunojan (`ISTUMA`), ja `Mopo.pose_rider(hahmo)` kädet ja jalat, kun hahmo on puussa.

- **Kädet:** `Mopo.tartu(hahmo, "_l" tai "_r")` laskee sylinteriotteen (`ote.gd`) kahvan akselille (`MopoMalli.OTE`, `OTE_R`): kämmen
  painaa päältä, sormet kiertyvät kumin ympäri. Käsivarsi on olkapäästä ranteeseen 0,53 m, joten lantio ja etunoja on valittu niin,
  että ranne yltää kahvaan. Kun tanko kääntyy, `pose_rider` kiertää hartioita (`spine_03`) ja lisää etunojaa
  (`spine_02`) sen mukana. Jos nojaa muutetaan (keulinta, osuma turnajaisissa), tarkista, että käsi yltää yhä.
- **Jalat:** kengänpohja vaakaan jalkatapin päälle; polvet tankin sivuille. Tankin takapää on reisien kohdalla kapea.

## Autojen yhteiset osat (`auto_osat.gd`)

Kaikki `vehicles.gd`:n autot, bussi (`linja_auto.gd`), kirjastoauto ja penkkarirekka käyttävät samoja osia. Osat ovat tavallisia
`MeshInstance3D`-solmuja, jotka `vehicles.gd _merge_parts` yhdistää yhdeksi verkoksi (pinta materiaalia kohden) ja jolle se tekee
LOD-tasot, joten kaukana ajava auto piirtyy kevyempänä.

| Funktio | Tekee |
|---|---|
| `umpio(auto, keskipiste, koko, kierto)` | ajovalo: kupera lasi, jonka takana varjostin (`auto_umpio.gdshader`) piirtää syvän heijastinkupin, polttimon ja lasin urat |
| `kehys(auto, keskipiste, aukko, lev, syv, mat)` | valon tai kilven kehys neljästä listasta |
| `valolasi(vari)` | vilkun, takavalon ja peruutusvalon muovi (`PUNAINEN`, `ORANSSI`, `KIRKAS`), prismakuvio auton koordinaateista |
| `maali(vari, malli, akseli_z, sade)` | lakattu maali, jossa on kuraa helmoissa ja pyörien takana, pölyä vaakapinnoilla ja vanhoissa autoissa ruostetta (`auto_maali.gdshader`); mallin kunto taulukossa `KUNTO` [lika, ruoste, kulunut] |
| `lasi()`, `peili()` | ikkunalasi, joka heijastaa viistosta taivasta, ja peilin lasi |
| `likaiset(materiaalit)` | `_merge_parts` kutsuu tätä: ikkunat, puskurit, listat ja säleiköt (`LIKAANTUVAT`, `Vehicles._mat`-avain) likaantuvat yhtä paljon kuin auton maali, ja vanteisiin kertyy jarrupölyä (`PYORAN_LIKA`) |
| `Lasit.pyyhkimet(auto, ala, yla, musta, lasi)` | tuulilasin pyyhkimet (nivel, varsi, kannatin ja sulka) ja niiden pyyhkimät puhtaat kaaret lasin likakalvoon (`auto_lasi.gdshader`) |
| `aukot(profiili, [z…], r, y)` ja `kotelo(…)` | pyöränaukko korin sivuprofiiliin ja sen musta sisäpinta |
| `rengas`, `vanne`, `sorvi`, `reikarengas` | pyörä: renkaan kylki ja urat, syvä vanne ja oikeat reiät |

Pyörä tehdään `Vehicles.wheel`-funktiolla: uria (`slots`) = pölykapseli, `pelti` = peltivanne pyörein rei'in, muuten soikein rei'in, ja
säde yli 0,42 m = kuorma-auton syvä vanne. Kilpi on vuoden 1972 mallia (397 × 118 mm) ilman sinistä EU-tunnusta, joka tuli
Suomeen toukokuussa 2001. Kuvat: `tools/testit/aja.sh tscn tools/testit/autot_kuvat.tscn --jokainen [--auto=lada,saab]`.

### Korin kaarevuus (`auto_muoto.gd`)

Henkilöautot ja HiAce rakennetaan suorista levyistä ja laatikoista (mitat blueprinteista), ja valmis verkko taivutetaan lopuksi yhdellä
paikan funktiolla (`Muoto.taivuta`): ohjaamo kapenee kattoa kohti, kyljet ovat kuperat, keula ja perä kapenevat, konepelti, kansi ja
katto ovat holvatut ja tuuli- ja takalasi kaartuvat. Koska kaikki osat (kori, lasit, valot, listat, saumat, kilvet) taipuvat samalla
funktiolla, ne pysyvät toisissaan kiinni. `Muoto.pinta` jakaa isot kolmiot (`PISIN`), siirtää pisteet ja laskee normaalit pintojen
alalla painottaen (`silota`), joten 45° viisteet näyttävät pyöreiltä.

- Uusi auto: anna `_merge_parts`-kutsuun `Muoto.mitat({"avain": "malli", "kylki": …, "vyo": …, "katto": …, "lasi_x": …, …})`.
  Avaimessa on oltava kaikki, mikä muuttaa verkkoa (esim. `volvo/farmari`), mutta ei väriä: värit jakavat saman verkon.
- Korin pintaan myöhemmin lisätty osa (raita, valo): `Muoto.mukaan(mesh_instance, "malli")`; lisäosien oma `_merge_parts`:
  `Muoto.osan("malli", "osan avain")`. Muuten osa jää irti kaarevasta pinnasta.
- Taivutus vie noin 0,1–0,3 s mallia kohti kerran pelissä.

### Lasit, katto ja kulmavalot (`auto_lasit.gd`)

Tuuli- ja takalasi ovat korin pinnan tasalla niin kuin esikuvissa, eivät syvennyksessä pilarien välissä:

- `ikkuna(…)`: maalattu kehys (pilarit ja palkit yhtä levyä), pyöristetty aukko, kumitiiviste ja sen päällä halutessa kromilista
  (Lada, taksi) ja lasi. A-pilari on edestä 48 mm, takapilari 70–75 mm.
- `katto(…)`: katon etu- ja takareuna alkavat lasin tasosta ja kääntyvät kaarella kattoon, joten lasin yllä ei ole lippaa.
- `kulmavalo(…)`: yksi linssi, joka kiertää korin kulman. Volvossa alaosa on vilkku ja yläosa kirkas parkkivalo.
- `vehicles.gd _ohjaamo(…)` kokoaa lasit ja katon: Lada, Volvo, taksi, Civic, Horizon ja Pony. Saabissa on oma kiertävä tuulilasi.
- Pyöränkaaren huuli on 12 mm korin ulkopuolella, ja renkaan kylki on 22 mm korin sisäpuolella (raide on lähellä oikeaa).
- Vilkkujen väri on `Osat.ORANSSI` (meripihka). Etu- ja takahelma viistoutuvat puskurien alla sisään.

Mallikohtaiset esikuvat (Wikimedia Commons) ja tuntomerkit, joista auton tunnistaa:

- **Taksi**, Mercedes W123: leveä kromimaski vaakasälein ja pystyssä seisova tähti, pyöreät kaksoisvalot, uritetut takavalot ja
  kromipuskurit kumikulmin (`Osat.rengaslista`, `Osat.tahti`, `Osat.kehyslevy`).
- **Saab** ja poliisin Saab, 900i vm 1987–93: kalteva keula, kolmiosainen maski, kulman kiertävät vilkut, joiden alla on kirkas parkkivalo.
  Poliisiauton katolla on kokosininen valopalkki.
- **HiAce** ja Pentin pakettiauto, vm 1989–: keula jatkaa tuulilasin kaarta (`_hiace_keula`), pyöreä katto, matala korin värinen maski,
  prässätyt kylkipaneelit (`_hiace_paneeli`) ja kylkilista pyöränkaarten korkeudella.
- **Civic** vm 1990: takana tumma valokaista laidasta laitaan ja sen päissä vilkku ja peruutusvalo, isot mustat puskurit, edessä kapea
  säleikkö vilkkujen välissä ja korkeat ajovalot, joiden kirkas kylkiosa kiertää kulman.
- **Horizon** 1983: vaakasäleinen maski ja pyöreä merkki, takavaloissa ylhäällä oranssi ja valkoinen, alhaalla punainen. Takalasi on
  luukun tasalla. Romu (`romu = true`) kootaan ohjaamosta, keulasta ja lokasuojista avoimen moottoritilan ympärille.
- **Volvo 240**: maskin vino palkki nousee edestä katsottuna vasemmalta oikealle, takavaloissa on kuusi ruutua, puskureissa kromilista
  ja takaoven lasissa pystyjako.
- **Lada 2105** ja **Pony**: konepellin takareunan ilmaraot (`_pellin_raot`), Ladassa myös keskiprässi (`_pellin_prassi`) ja Ponyssa
  pesusuuttimet.

### Rekka (`rekka.gd`)

`rakenna(parent, väri, teksti)` tekee nokattoman puoliperävaunurekan, esikuvana vuoden 1992 Scania 3-sarja (Wikimedia Commons,
`1992 Scania (K927 UWL)`), ilman merkkejä: makuuhytti sisustuksineen, vaakasäleinen maski, aurinkolippa, ilmanohjain, ilmanottokotelo,
portaat, peilit, tankki, vetopöytä ja umpikori lukkotankoineen, seisontatukineen ja alleajosuojineen. Hytti taivutetaan
`auto_muoto.gd`:llä, perävaunu ei. Kuljettaja: `Vehicles.kuski(auto, "rekka", …)`. Käyttö: `cutscene.gd taxi_ride(truck = true)`. Penkkarirekan ohjaamo on sama hytti: `veturi(parent, väri, kilpi, false)`.

### Bussi ja kirjastoauto (`linja_auto.gd`, `kirjastoauto.gd`)

Kyljet ovat profiileja, joihin pyöränaukot leikataan (`Osat.aukot`), ja raidat (`Osat.raita`) päättyvät pyöränkaaren muotoon. Keulan ja
perän kulmat pyöristyvät ja tuulilasi kaartuu `_merge_parts`-kutsussa; avain `suora` on z-väli, jota ei taivuteta eikä jaeta pieniin
kolmioihin. Bussin `merge = false` jättää osat erillisiksi ja suoriksi läpimenotarkistusta varten. Kirjastoauton etuakseli on oven takana.

### Traktori ja työkoneet (`kaisua_koneet.gd`)

`Vehicles.wheel(…, lugs > 0)` tekee kuviopyörän: pyöreä renkaan kylki, syvä umpivanne pultteineen ja V-harjanteet (traktori, puimuri,
paalain, kärry). Lokasuojat ovat `Osat.kaaripelti`-peltejä. `Muoto.pehmea("avain")` pehmentää viisteet taivuttamatta muotoa.

## Univormun osat hahmon pintaan (`univormu.gd`)

`Univormu.keisari(hahmo, takin_vari)` tekee keisarin kyydin tsaarille pystykauluksen, kaksi nappiriviä, olkanauhan koko vartalon ympäri,
epoletit ja rintatähden. Paikat mitataan paidan pinnasta (`Pose.limb_points`, `_sade` = pinnan etäisyys pisteestä suuntaan), joten osat
eivät leiju eivätkä uppoa, vaikka hahmon koko muuttuu. Kutsu vasta, kun hahmo on asennossaan (`Pose.sit`) ja yksi ruutu on kulunut.

## Laskostettu hame (`hame.gd`)

`Hame.lisaa(hahmo, vari)` (kutsuja `looks.gd add_skirt`, ulkoasun avain `skirt`) laskee polvihameen hahmon omasta vartalosta ja
sitoo sen luustoon, joten hame seuraa lantiota ja reisiä kävellessä ja istuessa. Joka korkeudella mitataan vartalon ympäri kupera
kehä, siitä alas helma levenee (`LEVENEE`), ja laskokset (`LASKOS`, 22 kpl) avautuvat vyötärönauhasta helmaan. Paita leikataan
nauhan alta (`cloth_fit.gd shirt_in_skirt`). `skirt_long: true` = nilkkapituinen (keisarin kyydin kyläläiset). `skirt_sit: true` = istujan
hame: takahelma seuraa reisiä eikä mene istuimen läpi (kaupan penkin mummo). `Hame.takki` tekee
samasta mitasta kävelytakin helman (`mummot.gd`, avain `coat_hem`). Valmis verkko jaetaan samanlaisten hahmojen kesken.
Käyttäjät: K-Marketin mummoista kaksi, sotilaskotisisar, Hilma, asunnonvälittäjä ja keisarin kyydin naiset. Testi: `tools/testit/aja.sh tscn tools/testit/hame_kuvat.tscn [--hahmo=mummo]`
(mittaa, tuleeko lantio tai reisi kankaan läpi seistessä, kävellessä ja istuessa).

## Baarien jukeboksi ja pajatso (`baaripelit.gd`, `pajatso_kone.gd`)

`Baaripelit.jukeboksi(parent, nimi)` ja `Baaripelit.pajatso(parent, nimi, opts)` tekevät koneen törmäyksineen.
Origo on lattiassa seinän vieressä: selkä z = 0, etupuoli +Z, joten kutsuja antaa vain paikan seinän sisäpinnassa ja
kierron. Pajatso on sama joka paikassa: Siitari, Domino, Kympin paikka, kädenväännön baari ja sotilaskoti. Siitarissa on oma
jukeboksinsa (`siitari_interior.gd _build_jukeboksi`).

- **Jukeboksi:** 80-luvun singlelevyautomaatti. Valokehys on yksi polku (`KEHYS`, x ja y) ja sen syvyys korkeuden mukaan
  (`SYVYYS`); kotelo, lasi, nimilaput ja näppäimet lasketaan samoista taulukoista, joten ne seuraavat kehystä, kun sitä
  säädetään. Valot ovat hehkuvia materiaaleja, oikean valon lisää huone.
- **Pajatso:** `pajatso_kone.gd rakenna(isa, opts)` tekee kaapin, laudan (raot, nastat, ohjurit, 18 kolikkoputkea), tapin, syöttöraon,
  vaihtokoneen, maksuvivun ja kourun, ja palauttaa liikkuvat osat sanakirjana (solmun meta "kone"). Laudan mitat ovat samassa
  tiedostossa (`SLOTS`, `BAND_Y`, `p()` muuttaa laudan pisteen koneen koordinaateiksi), ja peli lukee ne sieltä, joten
  kolikko osuu siihen, mikä näkyy. `opts.lauta` vaihtaa laudan värin (Kympin paikassa ruskea).
