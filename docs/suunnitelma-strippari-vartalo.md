# Stripparin vartalo Blenderillä (`f_strippari`)

## Tila 2026-12-22: malli B käytössä

Titty Twisterin lavatanssijan (aikuinen, keksitty pelihahmo) runko on **malli B** (valittu 2026-12-22). Aiempi 45 %:n
karikatyyri (alla) näytti epäluonnolliselta: kapea vyötärö, hyllymäinen lonkka ja kaukana toisistaan olevat rinnat.
Mallissa B muoto veistetään laskemalla eikä MakeHuman-targeteilla, jotka vetävät mukanaan muutakin (rintatarget levittää
kylkeä, lantiotarget lonkkaa); pelkillä targeteilla tehty vaihtoehto A jäi käyttämättä. Esikuvista (90-luvun
glamour-kuvat, ei repossa) otettiin vain vartalon mittasuhteet; kasvoja ei mallinnettu.

![Vanha runko ylhäällä, malli B alhaalla: edestä, 3/4, sivulta, takaa ja ylhäältä (kuvat pelistä)](kuvat/strippari_malli_b.png)

### Menetelmä (`luo_hahmot.py veisto`)

Runko tulee makroista (`muscle` 0,45, `weight` 0,28, `height` 0,58, `cupsize`, `proportions` ja `firmness` 1,0), ja
targeteista jäivät vain huulet. `veisto` ajetaan T-asennon jälkeen, kun luut ja painot ovat valmiit, ja ennen ihoa,
vaatteita ja hiuksia. Se muuttaa vain pisteiden paikkoja: topologia, pistejärjestys, UV:t ja painot säilyvät. Pituus H = 1,
korkeudet h = korkeus / H. Funktio ajetaan vain, kun tyypillä on asetus `"veisto"` (nyt vain `f_strippari`).

1. **Profiili** (`leveys`, `syvyys`, `jalat`): rungon leveys ja syvyys mitataan poikkileikkauksista korkeuden funktiona ja
   siirretään kohti ohjauspisteiden tavoitetta (monotoninen kuutiollinen käyrä). Vain sivuilta tai erikseen edestä ja takaa,
   joten selkä ei kuroudu rangan päälle. Siirtokenttä tasoitetaan verkon yli (Taubin), käsivarret eivät liiku.
2. **Selkäuurre ja pakarapoimu** (`selkauurre`, `pakarapoimu`) tasoituksen jälkeen.
3. **Rinnat** (`rinnat`, `_breasts`): alkuperäinen rinta korvataan. Rintakehä täytetään ympäristönsä mukaan
   (biharmoninen kalvo), ja tavoitepinta on rintakehän ja kahden suunnasta riippuvan ellipsoidin pehmeä yhdiste (etäisyyskentät,
   kuutiollinen pehmeä minimi), joten keskiviivalle tai alapoimuun ei tule leikkausreunaa. Pisteet projisoidaan pinnalle ja
   jaetaan tasaisesti, ja siirto hiipuu kylkeä ja olkaa kohti (kainalo).
4. **Luut** siirretään samalla profiilikentällä, ja rangan niveliä viedään 0,25 % H eteen (`ranka_eteen`), jotta ne pysyvät
   vähintään 3 cm selän pinnasta. Koko siirto symmetrisoidaan peilipisteparien avulla.

Asetukset ja niiden merkitykset ovat `ARKKITYYPIT["f_strippari"]`:n yläpuolella kommentissa. Tärkeimmät: `leveys`
(vyötärö 0,1335 H kohdassa h 0,635, lantio 0,199 H), `rinnat.x`/`h`/`eteen` (kärjen paikka 0,051 / 0,727 / 0,125 H),
`rx_*`/`rz_*` (säteet), `k_ala`/`k_yla`/`k_sisa` (poimun, yläreunan ja välin pyöristys) ja `reuna_siirto` (hiipuma kainaloon).

### Mitat

| | vanha (45 %) | malli B |
|---|---|---|
| pituus (m) | 1,578 | 1,648 |
| haaran korkeus | 0,483 H | 0,480 H |
| vyötärö, kapein kohta: leveys / syvyys | 19,3 / 13,2 cm (h 0,645) | 22,6 / 15,8 cm (h 0,625) |
| lantio, levein kohta | 38,5 cm (h 0,53) | 32,8 cm (h 0,475) |
| vyötärö / lantio | 0,50 | 0,69 |
| rinnan kärkien väli | 23,5 cm | 16,8 cm |
| syvyys rinnan kohdalta / vyötäröltä | 27,6 / 13,2 cm (2,1) | 25,3 / 15,8 cm (1,6) |
| ympärys h 0,72 / vyötärö / lantio, 1,70 m:n pituudessa | 113 / 59 / 110 cm | 102 / 66 / 87 cm |
| `spine_02` / `spine_03` selän pinnasta | 3,4 / 4,1 cm | 3,4 / 3,5 cm |

Lähde: `glb_mitat.py` (pituus, kärki, ranka) ja verkon poikkileikkaukset T-asennossa (ympärys = kupera verho).

### Leivonta

```
blender --background --python tools/blender/luo_hahmot.py -- f_strippari
blender --background --python tools/blender/luo_hahmot.py -- --lisat f_strippari
git checkout -- assets/characters/mpfb/tex
godot --headless --path . --import
```

Leivonta toistuu tavu tavulta samana (Blender 5.2.6, MPFB 2.0.18). Muut tyypit eivät muutu: `f_bust`, `f_bust --lisat` ja `m_slim`
leivottiin vanhalla ja uudella skriptillä, ja glb:t olivat tavu tavulta samat (2026-12-22).

### Pelissä

- `mpfb_rig.gd`: `HEIGHT` 1,578 → 1,648 ja `SOLE` mitattu uudelleen (`mpfb_hahmot.tscn maa`, korjauksen jälkeen 0–2 mm).
- Hyllyntä (`character.gd _mpfb_bust_geo`), käärmetanssi (`kaarmetanssi.gd`), pyyttoni (`pyyttoni.gd`) ja `Lapimenot` lukevat mitat
  luista ja verkosta, joten koodia ei tarvinnut muuttaa. Hyllynnän säde on nyt 10,0 cm.
- Bikinit: tanssijalla on omat mikrokupit ja stringi (`BIKINI_TYYLI`, kohta "Bikinit" alla); muiden naistyyppien bikinien
  puutteet ovat rivillä V-310. Rungon omat puutteet ovat riveillä V-370 ja V-371, käärmeen läpimenot V-303.

### Bikinit (`make_bikini`, `BIKINI_TYYLI`, 2026-12-22)

`BIKINI_TYYLI = {"f_strippari": {"ala": "string", "yla": "mikro"}}`; muut naistyypit saavat tavalliset bikinit.

- **Yläosa `mikro`** (`_bikini_mikro`): tasakylkinen kolmio, jonka sisäympyrän keskus on nännipihan keskus. Pihan ja nännin
  reunasta kupin reunaan on vähintään 8 mm (`MG`) edestä katsottuna, ja koko valitaan lähimmäs 50 %:a tavallisten kuppien
  pinta-alasta. Leivottuna 51 % (aiempi versio 61 %, `MG` 10,5 mm). Pienempi ei mahdu: 44 %:lla peittovara jäi 6,6 mm:iin.
  `bikini_mitat.py` mittaa nännimateriaalista kupin reunaan 3D:nä 8,0 mm. Nauhat 5,5 mm: kupin kärjestä niskaan, alakulmista
  selkään ja kuppien välissä.
- **Alaosa `string`** (`_bikini_string`): etulappu, haarakaistale häpyosan alla, kapeneminen stringiksi ja string
  pakaravaossa, sivunauhat solmuineen. Haarakaistaleen puolileveys on häpyosan puolileveys + 11 mm (`m_g`). Nivustaipeen
  kulma rajaa sen kuitenkin enintään 1 mm kulman yli, ja kapeneminen alkaa 10 mm häpyosan takapään jälkeen. String on 10 mm
  (`s2`). Leivottuna häpyosan peittovara kankaan reunaan on sivuilla 6,4 mm (aiemmin 5,1 mm) ja string pinnalla
  kapeimmillaan 9,9 mm (aiemmin 8,9 mm). Kokeiltu: kulman yli 3 mm antoi 6,2 mm ja koukut haaran kulmiin, ja 7 mm rikkoi verkon
  (piste z 1,31 m:iin), joten 10 mm:n sivuvara vaatisi haarakaistaleen uudelleen tekemisen. Käyttäjä hyväksyi
  6,3 mm:n sivuvaran (2026-12-22, V-391).
- **Haaran sileys** (2026-12-22, V-391): `_crotch_strip` järjestää etulapun ja stringin reunaketjut reunaa pitkin (ei x:n
  mukaan, joka antoi kulmaan ristikkäiset vetoketjukolmiot) ja yhdistää ketjun lähekkäiset pisteet (alle 0,8 mm). Kaistale
  tasoitetaan 3D:nä: Laplace x:n ja z:n suunnassa, ja pisteet työnnetään c_edge/c_min irti rungosta, jolloin reuna ei jää reiden
  sisäpinnalle. Kalvo pitää kaistaleen ja reunaketjut paikallaan. Etulapun alakulma ulottuu enintään nivustaipeen harjalle
  (`ridge`), koska harjan yli laskeutuva kulma taittui laskokseksi. Alakulmat ja kapeneminen tasoitetaan `_untangle`:lla
  (Laplace ja työntö etäisyyskentän gradientin suuntaan, ei pinnan normaalin suuntaan, joka kapeassa poimussa vie pisteen
  vastakkaista seinää kohti). Lopuksi `_unflip` kolmioi kulma-alueen ja tasoittaa nurin olevat kolmiot naapureineen. Jos
  tasoitus ei auta, se yhdistää nurin olevan kolmion lyhimmän särmän. Vaon ylitys alkaa liukuvasti, sillä portaana alkanut
  siirto käänsi kolmioita nurin, mikä näkyi alta vaaleana läikkänä. Mittari: yli 90°:n taitteita haara-alueella 36 → 0 ja
  nurin olevia kolmioita 32 → 0. Jäljelle jäi vasemman saumaan loiva 73°:n taite (V-391 b).
- **Mittaus ja kuvat**: `blender --background --factory-startup --python tools/blender/bikini_mitat.py -- f_strippari.glb
  f_strippari_lisa.glb` (MITTA-rivit) ja `tools/blender/glb_lahikuva.py -- <ulos> 0,0,0.84 0.26 a.glb b.glb` (lähikuvat
  alaosasta; yläosa `0,0,1.24 0.42`). Leivonnan loki: `mikro: piha ... pihan reunasta`, `string: haara ...`.
- Leivonta Linuxissa (Blender 5.2.6 linux-x64, MPFB 2.0.18 `extension install-file`, assetit `MPFB_DATA`:aan, erillinen
  `BLENDER_USER_RESOURCES`) toistaa mainin `f_strippari.glb`:n: sama osien määrä, pistemäärät ja rajauslaatikot, vain pisteiden
  järjestys voi vaihdella. `--lisat f_strippari` ei muuttunut sisällöltään, joten `_lisa.glb` jätettiin ennalleen.

## Aiempi tila 2026-12-20: 45 %:n karikatyyri (korvattu)

Tila 2026-12-20: **toteutettu**. `f_strippari` on pelissä Titty Twisterin lavatanssijana, ja `luo_hahmot.py` sisältää
kohtien 4.1–4.5 muutokset. Poikkeamat suunnitelmasta:

- **Voimakkuus 45 %** (käyttäjä: "vähän liian karikatyyri"): kohdan 3 targetit ja vyötärön kavennus (`waist_x` 0,099)
  ovat 45 % suunnitelman arvoista, makrot ennallaan. Täysi karikatyyri (vyötärö 0,162 m, lantio leveämpi kuin hartiat)
  näkyy alla olevassa vertailukuvassa oikealla; käytössä oli toinen vasemmalta (malliin B asti). Pituus 1,578 m, vyötärö 0,214 → 0,193 m.

- **Oikeat bikinit** (käyttäjän toive: tuubitoppi ja hotpantsit eivät ole stripparin asu): `make_bikini` tekee kaikille
  naistyypeille `Shirt_bikini` (kolmiokupit, alapoimun nauha selän ympäri, olkaimet) ja `Pants_bikini` (matala alaosa,
  vinot lahjeaukot haarasta lanteille). `look.string_bikini` näyttää ne naisilla; miehillä tuubitoppi ja `Pants_brief`.
  Kohta 4.6 (string-alaosa) jäi tekemättä.
- **Tuubitoppi** muuttui vain naisilla: sivuleikkaus pois, yläreuna kainalon alle ja helma alapoimun alle. Miesten glb:itä ei
  leivottu uudelleen.
- **Alapoimu** etsitään etuprofiilista säteillä (`BVHTree`, säde edestä kärjen x:llä): verkon pisteviipaleet olivat liian
  harvoja. Riippuvan rinnan alla säde hyppää rinnasta rintakehän seinään, ja se tunnistetaan erikseen. Jos vyötärö on
  kärjen x:n sisäpuolella, säde ohittaa vartalon: poimu on viimeinen osuma ja seinä mitataan 0,6 × kärjen x:stä.
- **Kainalo** vain luiden painoryhmistä: MPFB:n lisäryhmissä (esim. `body`) paino on 1,0.
- **Kupit** rajataan kallistetun tason eteen (alapoimun seinä ja kupin kärjen etupinta, 1,2 cm sisempänä), muuten kolmion
  ulkokulma toi kyljen ihoa kuppiin. Pieni porras jää (V-310).
- **Haaran alapinta** keskiviivan pisteistä, joiden normaali ei osoita sivulle (kuten `make_vulva`): täyteläisillä reiden
  sisäpinnat koskettavat keskiviivaa.

![Voimakkuudet: f_bust, 45 % (käytössä malliin B asti), 65 % ja 100 % karikatyyri](kuvat/strippari_voimakkuus.png)

![Bikinit: f_slim, f_bust ja f_strippari edestä, sivulta ja takaa](kuvat/bikinit.png)

Leivonnan jälkeen muiden naistyyppien glb:issä muuttui vain `Shirt_tube`, ja uudet osat lisättiin (luut ja muut osat
pistemäärineen ja rajoineen samat). Alla alkuperäinen suunnitelma.

## Tavoite

Titty Twisterin lavatanssija (`kajaani_baari_interior.gd`, `stage_dancer`) saa oman MPFB-rungon, joka on karikatyyri:
hyvin isot ja korkealla olevat rinnat, ampiaisvyötärö (kapea sivuilta, ei selästä: selkäranka kulkee selän ihon alla),
leveät lanteet, isot pyöreät pakarat, pitkät sääret ja täyteläiset
huulet. Runko leivotaan samalla `tools/blender/luo_hahmot.py`-ketjulla kuin muut hahmot (MakeHuman-targetit ovat CC0),
joten luuranko, animaatiot, vaatteet, iho ja kengät toimivat kuten muillakin.

Nyt tanssija ei ole edes `f_bust`: look ratkeaa `Mpfb.kind_for`:ssa tyypiksi `f_norm`, koska `curves` ja `bust`
vaikuttavat vain vanhaan Quaternius-varjostimeen, eivät MPFB-runkoihin.

![Koeleivonta: f_bust, koe 3 ja koe 4 edestä ja sivulta](kuvat/strippari_koeleivonta.png)

Kuvassa vasemmalta `f_bust`, koe 3 (vyötärötarget 1,8) ja koe 4 (ehdotus, kohta 3), `tools/blender/glb_kuva.py` T-asennosta.
Koe 3:n vyötärö on sivulta ohut varsi, koska vyötärötarget litistää vartaloa edestä taakse ja selkä kuroutuu rangan
päälle. Koe 4 kaventaa vyötäröä vain sivuilta (kohta 4.4), joten selkä laskee suoraan pakaroihin. Tuubitopin kiinteä
sivuleikkaus jättää isojen rintojen kyljet paljaiksi (kohta 4.5).

## 1. Ympäristö (asennettu ja todennettu 2026-12-20)

- **Blender 5.2.6 LTS**: `brew install --cask blender@lts`, sovellus `/Applications/Blender.app`, komento `blender`
  (`/opt/homebrew/bin/blender`). Homebrew'ssa ei ole 4.5:tä, jolle skripti tehtiin.
- **MPFB 2.0.18** (sama kuin skriptissä): `blender --background --online-mode -c extension install -s -e mpfb`. Komento
  hakee uusimman version: tarkista `blender_manifest.toml`:n `version = "2.0.18"`, ennen kuin leivot repoon.
  Lisäosa on kansiossa `~/Library/Application Support/Blender/5.2/extensions/blender_org/mpfb`, ja targetit tulevat sen
  mukana (`data/targets/`).
- **MakeHuman system assets** (CC0, 267 Mt): `makehuman_system_assets_cc0.zip` MakeHuman-yhteisön sivulta
  (`static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html`), purettuna MPFB:n käyttäjädataan
  `~/Library/Application Support/Blender/5.2/extensions/.user/blender_org/mpfb/data/`. Kaikki skriptin tarvitsemat
  iho-, silmä-, kulma-, ripsi-, hius- ja kenkäassetit löytyvät.
- `luo_hahmot.py`:n `ASSET_ROOT`-oletus osoittaa 4.5:n kansioon. Joko oletus päivitetään 5.2:een tai ajossa annetaan
  `MPFB_DATA=...` (kohta 4.1).
- **Koeleivonta**: `f_bust` leivottuna Blender 5.2.6:lla on sama kuin repossa: samat 53 luuta, jokaisen osan pistemäärä ja
  rajauslaatikko samat, ja koko eroaa 316 tavua. `--lisat f_bust` toimii samoin (ero 172 tavua). Ketju toistuu siis
  sellaisenaan, eikä 5.2 vaadi koodimuutoksia.

Koeleivonnat tehdään kopioon, jotta repon glb:t eivät muutu: `luo_hahmot.py` kirjoittaa kansioon
`<skriptin kansio>/../../assets/characters/mpfb/`, joten kopio kansioon `<scratch>/tools/blender/` kirjoittaa
`<scratch>/assets/characters/mpfb/`.

## 2. Varmistetut havainnot

1. **Yli 1,0:n target-paino leikkautuu 1,0:aan.** `TargetService.load_target` asettaa vain `shape_key.value = weight`, ja
   Blender rajaa arvon muotoavaimen `slider_max`:iin (oletus 1,0). Koe: rintatargetit painolla 1,8 antoivat täsmälleen
   saman verkon kuin 1,0. Kun `slider_max` nostetaan ennen arvon asettamista, muoto jatkuu lineaarisesti (rinnan kylki
   0,179 → 0,197 m keskiviivasta). Makrot (cupsize, weight, muscle, proportions, firmness) ovat käytännössä 0..1:
   1,01:stä alkaen makro ei lataa yhtään tiedostoa.
2. **Jalkojen pituustargetit painavat jalat maan alle.** `create_human(feet_on_ground=True)` maadoittaa ennen targetteja, ja
   `upperlegs-height-incr`/`lowerlegs-height-incr` pidentävät jalkoja alaspäin: koeleivonnassa jalat olivat 7,1–7,6 cm
   maan alla (verkon alin piste −0,096 vs. `f_bust`in −0,026, eli 7,0 cm; `foot_l`-luu 7,6 cm). Korjaus (kohta 4.3)
   siirtää verkon ylös ennen rigin sovitusta; koe 3:ssa siirto oli 0,071 m ja alin piste −0,025.
3. **`firmness` on pakotettu 0,5:een** (`macro["firmness"] = 0.5`), joten arkkityyppi ei voi asettaa sitä. Karikatyyriin
   halutaan 1,0 (rinnat korkealla ja kiinteinä).
4. **`measure-waist-circ-decr` litistää vyötäröä edestä taakse eikä niinkään kavenna sitä.** Selkä kuroutuu rangan
   päälle, mikä on anatomisesti väärin: rangan okahaarakkeet ovat selän ihon alla ja nikamien rungot niiden edessä.
   Mitattu (`glb_mitat.py`, vyötärön leveys / syvyys metreinä):

   | vyötärötarget | 0 | 0,7 | 1,4 | 1,8 |
   |---|---|---|---|---|
   | leveys | 0,214 | 0,202 | 0,189 | 0,182 |
   | syvyys | 0,133 | 0,103 | 0,075 | 0,059 |

   `f_bust`in vyötärö on 0,239 / 0,180. Koe 3:ssa (1,8) `spine_02`-luu on 0,2 cm selän pinnasta (`f_bust` 3,4 cm).
   Siksi vyötärötarget pidetään pienenä (0,4) ja kapeus tehdään sivuilta (kohta 4.4).
5. **Osa targeteista toimii tavoitetta vastaan** (tutkimusagentin mittaukset MakeHumanin mittalenkeillä, ei toistettu):
   - `hip-scale-horiz-incr` leventää lanteita (+12 cm), mutta myös vyötäröä (+9 cm). Lanteisiin `measure-hips-circ-incr`
     (+19 cm, vyötärö vain +0,4 cm).
   - `measure-bust-circ-incr` kasvattaa rintoja (+16 cm), mutta leventää myös rintakehää (aliympärys +12 cm), joten pariksi
     `measure-underbust-circ-decr`.
   - `breast-volume-vert-up` ei muuta ympärysmittoja (vain rintojen pystyjakaumaa).
   - Huulitargetit liikuttavat pisteitä vain 3–5 mm painolla 1,0; karikatyyriin tarvitaan 2,0.
   - `weight` ja `muscle` liikuttavat vyötäröä ja lanteita yhtä paljon, joten tiimalasi tulee targeteista.
   - `proportions` 1,0: vyötärö −4,6 cm ja sääret +3,3 cm (0,5 ei lataa mitään).
6. **Tuubitoppi ei peitä isojen rintojen kylkiä.** `make_clothes.tube` leikkaa kiinteästi |x| ≤ 0,14 m ja kaulasta
   −0,30…−0,15 m. Koe 3:n rinnan kylki on 0,177 m keskiviivasta, joten kyljet jäävät paljaiksi (kuva). Alareuna on
   kohdallaan: koe 3:ssa helma on rinnan alapoimussa (rinta alimmillaan y 1,080, helma 1,071); vain kokeessa, jossa
   rintatargetit olivat 1,8, rinta ulottui 6 mm helman alle. Sama sivuvika on jo `f_bust`issa (V-304).
7. **Alaosa (`Pants_brief`) on hotpantsit**: helma on 4 cm haaran alla (`pel − 0,13`). Isommilla pakaroilla
   pakarapoimu laskee ja suora helma leikkaa pakaran alaosan.

Tarkat target-nimet on luettu asennetun MPFB:n `data/targets/`-kansiosta. Nimi annetaan ilman kansiota
(`target_full_path` vertaa vain tiedostonimeen).

## 3. Arkkityyppi (lähtöarvot)

Koe 4 (kuvassa oikealla) leivottiin näillä arvoilla. Koe 3:sta poiketen vyötärötarget on 0,4 (oli 1,8), vatsa 0,8 ja
vyötäröä kavennetaan sivuilta 22 % (`waist_x`, kohta 4.4). Lopulliset arvot säädetään pelin kuvista (kohta 6).

```python
"f_strippari": {"macro": {"gender": 0.0, "age": 0.45, "muscle": 0.35, "weight": 0.42, "height": 0.45, "cupsize": 1.0,
                          "proportions": 1.0, "firmness": 1.0}, "skin": "young_caucasian_female", "waist_x": 0.22,
                "targets": {"measure-waist-circ-decr": 0.4, "measure-hips-circ-incr": 1.2, "buttocks-volume-incr": 1.5,
                            "breast-point-incr": 1.0, "measure-bust-circ-incr": 1.5, "measure-underbust-circ-decr": 1.0,
                            "breast-trans-up": 0.4, "nipple-point-incr": 0.5, "stomach-pregnant-decr": 0.8,
                            "mouth-upperlip-volume-incr": 2.0, "mouth-lowerlip-volume-incr": 2.0,
                            "upperlegs-height-incr": 0.5, "lowerlegs-height-incr": 0.3}},
```

Koe 4:n mitat (`tools/blender/glb_mitat.py`, glTF y ylös, +z eteen; koe 3 ja `f_bust` suluissa):

| mitta | koe 4 | koe 3 | `f_bust` |
|---|---|---|---|
| pituus (m) | 1,616 | 1,616 | 1,604 |
| rinnan kärki edessä (m) | 0,229 | 0,228 | 0,204 |
| rinnan kylki keskiviivasta (m) | 0,175 | 0,177 | 0,157 |
| vyötärön leveys / syvyys (m) | 0,162 / 0,113 | 0,182 / 0,059 | 0,239 / 0,180 |
| lantion leveys (m) | 0,455 | 0,455 | 0,372 |
| pakarat takana (m) | 0,136 | 0,136 | 0,087 |
| `spine_02`: luusta selkään / syvyys (cm) | 3,3 / 15,0 | 0,2 / 9,6 | 3,4 / 17,6 |
| `spine_03`: luusta selkään / syvyys (cm) | 5,1 / 17,5 | 3,1 / 13,5 | 3,5 / 19,9 |

Hyväksymisraja: rangan luut (`spine_02`, `spine_03`) vähintään 3 cm selän pinnasta ja vyötärön syvyys vähintään 0,11 m.
Kapeus haetaan leveydestä, ei syvyydestä. Nimen pitää alkaa `f_`:llä: `mpfb_rig.gd` ja `character.gd` haarautuvat
etuliitteen mukaan (naisen häpy, karvamaski, asusteiden siirto).

## 4. Muutokset `luo_hahmot.py`:hin

### 4.1 Ympäristö ja dokumentaatio

- `ASSET_ROOT`-oletus 5.2:n polkuun (tai etsi uusin `~/Library/Application Support/Blender/*/extensions/.user/blender_org/mpfb/data`).
- Docstringiin tyyppi `f_strippari` ja Blender 5.2.6 LTS.

### 4.2 Yli 1,0:n painot ja firmness (koeleivottu)

```python
    macro.setdefault("firmness", 0.5)  # oli: macro["firmness"] = 0.5
    ...
    for name, val in cfg["targets"].items():
        path = TargetService.target_full_path(name)
        TargetService.load_target(base, path, weight=val, name=name)
        kb = base.data.shape_keys.key_blocks.get(name) if base.data.shape_keys else None
        if kb is not None and val > kb.slider_max:
            kb.slider_max = val  # Blender rajaa arvon slider_max:iin (oletus 1,0)
            kb.value = val
```

Nykyisten tyyppien arvot (0,2 ja 0,55) eivät muutu, joten muut glb:t pysyvät samoina.

### 4.3 Maadoitus targettien jälkeen (koeleivottu)

```python
    dg = bpy.context.evaluated_depsgraph_get()
    z_ground = min(v.co.z for v in base.evaluated_get(dg).to_mesh().vertices)  # makrojen jälkeen, ennen targetteja
    base.evaluated_get(dg).to_mesh_clear()
    ... targetit ja shape_key_remove(apply_mix=True) ...
    dz = z_ground - min(v.co.z for v in base.data.vertices)
    log("maadoitus: siirto %.4f m" % dz)
    for v in base.data.vertices:
        v.co.z += dz  # rigi sovitetaan vasta tämän jälkeen, joten luut seuraavat
```

Ilman pituustargetteja `dz` on 0, joten muut tyypit eivät muutu (tarkistettu: `f_bust` ja `m_heavy` uudella koodilla
tavu tavulta samat kuin vanhalla). Tarkista: koe 3:ssa `foot_l` z 0,059 (`f_bust` 0,069). MPFB maadoittaa itse vain
perusverkon pisteillä (indeksi < 13380), tämä myös apugeometrialla, joten kenkien pohjat jäävät 2–4 mm alemmas
kuin `f_bust`illa; `SOLE`-mittaus (kohta 6) korjaa sen.

### 4.4 Vyötärö sivuilta (koeleivottu, koe 4)

Vyötärön leveys kerrotaan Gaussin käyrällä vyötärön korkeuden ympärillä; syvyys (z Blenderissä on ylös, y syvyys) ei
muutu, joten selkä pysyy rangan päällä ja vatsa ennallaan. Ajetaan T-asennon jälkeen, ennen vaatteita, joten luut ja
painot ovat valmiit ja vaatteet leikataan jo kavennetusta rungosta. Käsivarsien, olkien ja käsien pisteet eivät liiku.

```python
def narrow_waist(rig, base, k, sigma=0.07):
    s1 = bone_world(rig, "spine_01")[0].z
    s3 = bone_world(rig, "spine_03")[0].z
    arm = {vg.index for vg in base.vertex_groups if vg.name.startswith(("upperarm", "lowerarm", "hand", "thumb", "index",
                                                                         "middle", "ring", "pinky", "clavicle"))}
    torso = [v for v in base.data.vertices if abs(v.co.x) < 0.3 and sum(g.weight for g in v.groups if g.group in arm) < 0.05]

    def width(z):
        xs = [v.co.x for v in torso if abs(v.co.z - z) < 0.006]
        return max(xs) - min(xs) if xs else 9.0

    zw = min((s1 + (s3 + 0.06 - s1) * i / 40.0 for i in range(41)), key=width)  # kapein kohta rangan välillä
    w0 = width(zw)
    for v in torso:
        v.co.x *= 1.0 - k * math.exp(-((v.co.z - zw) / sigma) ** 2)
    log("vyötärö z %.3f leveys %.3f -> %.3f (vain sivuilta)" % (zw, w0, width(zw)))
...
    tpose(rig, base)
    if cfg.get("waist_x", 0.0) > 0.0:
        narrow_waist(rig, base, cfg["waist_x"])
```

Koe 4: `vyötärö z 1.053 leveys 0.207 -> 0.162`. Käyrä kaventaa rintojen korkeudella vielä noin 6 % (rinnan kylki
0,177 → 0,175); jos se haittaa, käytä ylöspäin pienempää sigmaa. Vaihtoehto, jota ei ole kokeiltu: leveystargetit
(`torso-scale-horiz-decr`, `torso-vshape-incr`), mutta ne kaventavat koko vartaloa eivätkä vain vyötäröä.

### 4.5 Tuubitoppi rungon muodosta (ei vielä kokeiltu)

Kiinteät luvut korvataan rungosta lasketuilla:

- **Kyljet**: naisilla x-leikkaus jätetään pois. Topin korkeudella jokaisen pisteen painavin luu on `spine_02`/`spine_03`,
  ja `clavicle`/`upperarm`-pisteet alkavat vasta 0,4–2,2 cm topin yläreunan yläpuolelta (`f_heavy` 1,210 vs. 1,206),
  joten painoihin perustuva sääntö ei poistaisi mitään. Tarkista kainalo: siellä rako on vain 4 mm, kun paksunnus on 8 mm.
- **Alareuna**: rinnan alin piste ennen paksunnusta (sama tapa kuin `glb_mitat.py`:n "rinnan alareuna"), leikkaus 1 cm
  sen alle. Etuprofiili rinnan kärjen kohdalta ei käy: karikatyyrissä rinnan alla ei ole pintapisteitä kärjen x:llä.
- **Yläreuna**: nykyinen `neck − 0,15`, mutta enintään kainalon korkeus, ettei käsivarren alapinta tartu mukaan.
- **Paksuus**: 8 mm riittää; tarkista, ettei rintojen väliin jää rakoa tai kalvo.
- Sama korjaa `f_bust`in halkeaman (V-304). Kaikki tyypit leivotaan uudelleen; Blender 5.2 muuttaa jokaista glb:tä
  tavutasolla, joten vertaa osa kerrallaan (pistemäärät ja rajat, `glb_mitat.py`), että vain `Shirt_tube` muuttui.
  `*_lisa.glb`:t eivät sisällä vaatteita, joten niitä ei leivota uudelleen. Kuvat: Helena (`aja.sh scene helena`, tuubitoppi
  `tube_y`:llä) sekä galleriasta SINIKKA ja MINTTU (`looks.gd`:n ainoat tuubitopit); galleria ei näytä kaikkia tyyppejä.

### 4.6 Alaosa (valinnainen)

Bikinialaosa painoista: helma pinnoista, joiden painavin luu on `thigh_*` yli 0,6:lla, jolloin lahje seuraa nivustaivetta.
Halutessa oma `Pants_string` (kapea takakaistale) ja `look.mpfb_pants = "string"`; silloin myös `character.gd:291`
(`if pants_kind != "brief": fit_pants_mi = mi`) laajennetaan, ettei stringi saa ClothFit-sovitusta. Ratkaisee V-303 (3).

## 5. Pelin integraatio

| Tiedosto | Kohta | Muutos |
|---|---|---|
| `scripts/mpfb_rig.gd` | `KINDS` (r. 9), kommentti "Yhdeksän tyyppiä" | lisää `f_strippari` |
| `scripts/mpfb_rig.gd` | `HEIGHT` (r. 12) | lokin `pituus` (koe 3: 1,616); `character.gd` lukee suoraan, puuttuva avain kaatuu |
| `scripts/mpfb_rig.gd` | `SOLE` (r. 15–25) | ensin `f_norm`in rivi, sitten mittaus `maa` |
| `tools/testit/mpfb_hahmot.gd` | r. 68 | iteroi `Mpfb.KINDS` kiinteän listan sijaan (nyt puuttuu `f_bust`, V-306) |
| `scripts/kajaani_baari_interior.gd` | `stage_dancer = _stand({...})` | `"mpfb_kind": "f_strippari"`; `curves` pois, `bust` jää (se ei muuta MPFB-rungon muotoa, mutta `Elastic.part_limit("rinta")` käyttää sitä kosketuksessa) |
| `assets/characters/mpfb/` | uudet | `f_strippari.glb`, `f_strippari_lisa.glb`, `tex/skin_f_strippari.jpg` ja niiden `.import` (`godot --headless --path . --import`; älä kirjoita käsin). Asennettu Godot on 4.8 ja projekti 4.7, joten tuonti kirjoittaa muutkin `.import`-tiedostot uusilla avaimilla (V-309): palauta ne ja committaa vain uudet |
| `docs/kehitys.md` | MPFB-osio | tyyppi, arvot ja ajokomento; `pelin-sisalto.md` Titty Twister -kappale |

Automaattisesti toimivat (tarkistettu koodista): `Mpfb.kind_for` päästää `mpfb_kind`in läpi, `texture_for` lataa
`skin_<tyyppi>.jpg`, `Lapimenot`-kappaleet sovitetaan verkosta, `Asento.solids` käyttää verkkoa, välimuistit
täyttyvät tyypeittäin. `tools/testit/karvamitta.gd` iteroi `Mpfb.KINDS`, joten uuden tyypin glb:n ja `_lisa.glb`:n pitää
olla olemassa ennen sitä. `save_textures` kirjoittaa joka ajossa kaikki jaetut tekstuurit, ja Blender 5.2 muuttaa aina
niiden metatiedot (png +73 t, jpg +13 t): `git checkout -- assets/characters/mpfb/tex` ja lisää vain `skin_f_strippari.jpg`.

## 6. Testit ja kuvat

1. Leivonta: `MPFB_DATA=... blender --background --python tools/blender/luo_hahmot.py -- f_strippari` ja `-- --lisat f_strippari`;
   lokista `maadoitus`, `vyötärö`, `mitat`, `kaula z`, `pituus`.
2. Nopea kuva ennen peliä: `blender --background --factory-startup --python tools/blender/glb_kuva.py -- <ulos> a.glb b.glb`
   (Workbench edestä ja sivulta, vain runko, toppi, alaosa ja hius) ja mitat `python3 -I tools/blender/glb_mitat.py a.glb`,
   myös selkärangan rivit (hyväksymisraja kohdassa 3).
3. `godot --headless --path . --import` (palauta muut `.import`-tiedostot), `godot --headless -s tools/testit/karvamitta.gd`,
   sitten `tools/testit/aja.sh kaantyy`.
4. Jalkapohja: `tools/testit/aja.sh --ei-kuvia tscn tools/testit/mpfb_hahmot.tscn maa` → `SOLE`.
5. Häpy (naisen `Genitals` haaran pinnasta): `tools/testit/aja.sh tscn tools/testit/hapy.tscn f_strippari`.
6. Kehon läpimenot: lisää tanssija `tools/testit/lapimenot.gd`:n hahmoihin ja aja `aja.sh tscn tools/testit/lapimenot.tscn`;
   lisäksi `LAPIMENOT_LOKI=1` ja tarkista `spine_03`-kappaleen akseli ja säde.
7. Käärmetanssi: `aja.sh scene kaarmetanssi` (kuvat edestä, sivulta, ylhäältä, lähikuvat) ja video
   `KAARME_VIDEO=1 aja.sh --video scene kaarmetanssi`. Katso suurennettuna: rinnat topin sisällä, kyynärvarret ja käärme
   eivät rintojen läpi, vyötärö ja lanteet animaatiossa ehjinä.
8. Tuubitopin muutos (koskee kaikkia tyyppejä): `aja.sh scene helena` ja `aja.sh tscn tools/testit/hahmogalleria.tscn`
   (SINIKKA, MINTTU) sekä `glb_kuva.py` kaikista glb:istä.

## 7. Riskit

- **Läpimenot rintoihin.** `Lapimenot`-kappaleen säde on pisteiden 40. persentiili: jo `f_bust`issa noin 5 cm rinnasta jää
  törmäyskappaleen ulkopuolelle, ja karikatyyrillä enemmän. Kädet (`Lapimenot.korjaa`) ja käärme (`pyyttoni._push_out`)
  voivat upota rintoihin. Isot rinnat voivat myös kääntää `spine_03`-kappaleen akselin sivusuunnasta etu–takasuuntaan.
  Ratkaisuehdotus: rinnoille omat pallokappaleet (paikka rinnan kärjestä, säde verkosta) `Lapimenot.parts`iin naisilla.
- **Rinnoilla ei ole luita**, joten ne liikkuvat jäykästi `spine_03`:n mukana, ja hyllyntä on vain
  varjostimessa: rintojen painot (CUSTOM1) leivotaan MPFB-runkoon ja tiukkaan yläosaan (`character.gd _mpfb_jiggle_mesh`,
  `jiggle_*` `mpfb_skin`- ja `mpfb_cloth`-varjostimissa). Väljän paidan kanssa ei hyllyntää, ks. V-307.
- **T-asennon painot**: isojen rintojen ulkoreunalla voi olla olkavarren painoa, jolloin käsi alhaalla venyttää rintaa
  tai olkavarsi menee sen sisään. Tarkista kuvista käärmetanssin asennoissa.
- **Kaula-aukko ja paita**: muut vaatteet (`Shirt_short`, `Shirt_long`) leikataan samasta rungosta, joten ne seuraavat
  muotoa, mutta ClothFit-sovitus on tehty normaalivartaloille. Strippari käyttää vain toppia ja alaosaa.
- **Blender 5.2 vs. 4.5**: todennettu samaksi `f_bust`illa (kohta 1). Uusi koodi (`slider_max`, maadoitus, vyötärö) on
  kokeiltu 5.2:lla. Blender varoittaa, että `Material.use_nodes` poistuu 6.0:ssa (`luo_hahmot.py` materiaalit), joten 6.0
  vaatii skriptiin muutoksen.
- **Vyötärön kavennus ja liike**: kavennus muuttaa vain lepoasennon verkkoa, painot pysyvät. Taivutuksessa ja lantion
  pyörityksessä kapea vyötärö voi rypistyä tai venyä; katso käärmetanssin video suurennettuna.
