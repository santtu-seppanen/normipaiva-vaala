# Hahmojen perusvaatteet

Kaikki MPFB-hahmot, joilla ei ole omaa asua (`asu.gd`, `pentin_asu.gd`), saavat vaatteiden mallit ulkonäön (look) avaimista:
farkut, suorat housut tai työhousut, paidan mallin, varrelliset jalkineet, vyön ja henkselit. Koodi: `scripts/perusvaate.gd`,
`scripts/henkselit.gd`, `scripts/cloth_fit.gd`; varjostimet `mpfb_cloth.gdshader` (paidat), `mpfb_asu.gdshader` (housut),
`saapas.gdshader`, `henkselit.gdshader` ja yhteiset saumat, tikit ja laskokset `kangas.gdshaderinc`.

## Mallin valinta (`Perusvaate.malli`)

| Vaate | Milloin |
|---|---|
| Farkut | `jeans`, `denim` tai siniset housut ilman siistejä kenkiä |
| Työhousut (polvipaikat) | `workwear`, työhaalari, tai mies työ- tai kumisaappaissa |
| Suorat housut | muut; miehellä prässit, kun kengät ovat `nauhakenka` tai `kavelykenka` |
| T-paita, naisilla pusero | muut paidat |
| Kauluspaita | `kaulus`, siistit kengät tai paita housuissa (`tuck`) miehellä |
| Ruutupaita | `flannel` |
| Työtakki | samanvärinen paita ja housut miehellä (työhaalari) |
| Verkkatakki, hiihtohaalari, verkkopaita | `tracksuit`, `ski_suit`, `net_shirt` |
| Poliisin virkapaita (`virkapuku.gd`) | `virkapuku`: kangas ja kaulus; napit, taskut, merkit ja vyö ks. `docs/virkapuku.md` |
| Maastopuku (`sotilas.gd look`) | `paita: "maasto"`, `varsi: "maihari"`: maastokuvioinen kaulus, lahkeet maihareiden varressa |
| Pikee, eräflanelli, erähousut ja lapikkaat | `paita: "pikee"` / `"eraflanelli"`, `housut: "era"`, `varsi: "lapikas"`: laavun Joni ja Esa ([porukan-varusteet.md](porukan-varusteet.md)) |

Avaimilla `paita` ja `housut` mallin voi määrätä suoraan ja avaimella `varsi` varren (`kumi`, `nahka`, `maihari`, `kuu`, `lapikas`, `""` = ei
vartta). Värit: `strap_col` henkselit, `belt_col` vyö. Miehellä, jolla on paita housuissa ilman henkseleitä, on vyö.

## Lahkeet ja varret

MPFB:n housut loppuvat sukan suun kohdalle, joten väliin jäi rako. Lahje putoaa polven alla suorana ja jatkuu kengän päälle:
säteet mitataan hahmon omista housuista ja kengästä. Kumisaapas, nahkasaapas, maihari ja kuukenkä saavat varren, jonka sisällä
lahje on (`VARRET`).

Sandaalissa on vain pohja ja hihnat, joten lahkeen väljyys ja suun liike mitataan paljaasta nilkasta ja jalkaterästä (`Feet`).
Ennen lahkeisiin tuli rikkinäisiä pisteitä (NaN). `vaatteet_kuvat` ilmoittaa rikkinäiset pisteet vikana
(`--vain=sandaalit --rajaus=jalat --suunta=0,90,150,180,210`).

## Paidan istuvuus

`ClothFit.shirt` laskee paidan rinnalta alas suoraan (`KAVENNUS`: mitä pienempi, sitä väljempi). Helman reisipainot ja normaalit
pehmennetään, ettei takahelmaan tule porrasta. Housuihin työnnetty paita jää vyötärön reunan sisäpuolelle.

**Verkon kopio pitää CUSTOM-kanavat** (`ClothFit.KANAVAT`): lepoasennon paikka on niissä, ja ilman muotolippuja Godot hylkää koko
pinnan. Hameellisilta puuttui tästä syystä paita. `vaatteet_kuvat` ilmoittaa tällaisen vaatteen vikana.

Paita on ihon kopio 17 mm irti. Kun käsi nousee, kopio taittuu olkanivelessä ihon sisään, joten olkapään iho vedetään paidan
alla 2 cm sisään (`character.gd _paita_peitto`, `mpfb_skin.gdshader peitto_olka`). Alue on maskissa `tex/paita_peitto.png`, joka
lasketaan kaikista vartaloista komennolla `python3 tools/paita_peitto.py`: aja se, jos vartalot tai paidan leikkaus
(`luo_hahmot.py shirt`) muuttuvat. Ilman paitaa ja hihattomassa paidassa (`asu: "hevari"`) iho on paikallaan.

## Toppatakki ja kintaat

`look.toppa` (`scripts/toppatakki.gd`) tekee pitkähihaisesta paidasta 90-luvun toppatakin: pinta siirtyy täytteen verran ulos
(kainalossa vähemmän, että käsi mahtuu kyljen viereen), helmassa ja hihansuissa on kireä resori, jonka yli täyte pullistuu, ja
vaakatikkaus kuristaa täytteen kanaviin. Pystykaulus on oma täytetty rengas. Kaarrokkeen, raidan, vetoketjun, rypyt ja vinot
taskut piirtää `mpfb_cloth.gdshader` (paita 11). Avaimet (kaikki vapaaehtoisia, `"toppa": {}` = yksivärinen takki):

| Avain | Merkitys |
|---|---|
| `paksuus` | täyte (m), oletus 0,024; lapsilla 0,030 |
| `tikki` | tikkausväli (m), 0 = sileä takki (poliisi) |
| `kaarroke`, `raita` | hartioiden väri ja sen reunaraita |
| `kaulus` | pystykauluksen korkeus (m), 0 = ei |

`look.kintaat` = neulesormikkaiden väri: käden oma pinta neuloksen verran ulompana, ranne hihan resorin alla. Käyttäjät: penkkarien
yleisö (`penkkarit_game.gd _look_for`) ja poliisin talviasu (`Ratsia.talviasu`, paidan kaulus ja virkapuvun osat takin päällä).
Mummon villakangastakki on työtakin malli ja `Hame.takki(c, vari, true)` (helma polveen). `look.huivi` = neulehuivin väri: rengas
kaulan ympärillä, päät takin alla. Testi `toppa_kuvat`, ks. `docs/kehitys.md`.

## Henkselit

Esikuva: vanhat nappihenkselit (Wikimedia Commons, luokka Suspenders). Osat ovat 3D:tä: 34 mm leveä kudottu kuminauha,
säätösolki, jonka alla nauha on kaksinkertainen, metallilenkki, kaksi nahkakielekettä nappeineen ja selässä nahkainen vinoneliö,
josta lähtee yksi nauha alas. Kulku mitataan säteillä paidan, kaarrokkeen ja housujen pinnasta ja vedetään kireälle (kupera verho),
joten nauha ei seuraa rinnan ja ristiselän kuoppia; olkapäällä se on pintaa vasten. `suspenders` pukee paidan housujen sisään.

## Sukat ja varpaankynnet

- **Sukat** (`scripts/sukka.gd`, `shaders/mpfb_sukka.gdshader`): `look.sukat` = väri, `look.sukka_raidat` = kahden raidan väri
  varren resorissa (alfa 0 = ei raitoja), ja `"shoe": "paljas"`. MakeHumanissa ei ole sukkaa, joten verkko lasketaan jalkaterästä:
  kantapää, jalkapöytä ja varsi ovat 1,6 mm ihon pinnasta, ja varpaat ovat yhdessä kärkipussissa, joka on varpaiden kupera
  verho (kuin kireä kangas) ja sulautuu jalkapöytään. Neulos, resori ja kärjen sauma tulevat varjostimesta.
  Käytössä Tuppi-pelin sukkasillaan-vaiheessa ja Sivikki-Timolla löylykilpailussa.
- **Mallin oma sukka ja paljas sääri** (`scripts/nilkka.gd`): MakeHumanin kengissä on musta sukka, ja rungosta on poistettu jalkaterä
  kenkien alta. Ihon reuna jää 5–13 mm sukan suun yläpuolelle, joten hameen ja shortsien kanssa väliin lisätään jalkaterän
  lisäosasta (Feet) ihokaista, joka jatkaa säären 5 cm sukan sisään ja painuu sukan alla 2,5 mm sisään. Pitkien housujen kanssa
  kaistaa ei tehdä. Tarkistus `aja.sh tscn tools/testit/nilkka_kuvat.tscn` (`--ilman`: kaista piilossa, testin pitää löytää rako).
- **Varpaankynnet** (`scripts/varpaankynnet.gd`): kaikilla, joiden paljas jalkaterä näkyy (paljain jaloin tai sandaaleissa). Lakan
  väri on `look.nails` tai meikin `kynnet`; muuten kynsi on luonnonvärinen. `look.nails` lakkaa myös sormenkynnet, jos meikki ei
  määrää niitä. Kynsi leikataan jalkaterän kolmioista, ja sen raja on merkitty kerran UV-avaruudessa (`RAJAT`), joten sama raja käy
  kaikille rungoille.

## Testi

`tools/testit/aja.sh tscn tools/testit/vaatteet_kuvat.tscn`, ks. `docs/kehitys.md`. Jäänteet: V-600.

`tools/testit/aja.sh tscn tools/testit/jalkaterat.tscn`: varpaankynsien määrä ja alat viidellä hahmolla, sukan kärjen peitto (yksikään
varpaan piste ei saa olla sukan ulkopuolella) ja lähikuvat ylhäältä, edestä, sivulta ja kävelyssä.
