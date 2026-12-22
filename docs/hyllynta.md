# Hyllyntä

Pehmeät osat (rinnat, vatsa, pakarat) hyllyvät liikkeessä: jokaisella osalla on vaimennettu jousi
(`Character._update_jiggle`, arvot `Elastic.JIGGLE`), jota ajaa osan luun pisteen kiihtyvyys. Jousen siirtymä viedään
varjostimeen (`jiggle_<osa>`), joka siirtää verkon pisteitä painokentän (CUSTOM1) mukaan: iho, tiukka yläosa ja
nännilaput liikkuvat yhdessä, ja tupsut roikkuvat hyllyvästä ihosta (`tupsut.gd skin_point`, [tupsut.md](tupsut.md)).

| Arvo | Merkitys |
| --- | --- |
| `hz` | jousen ominaistaajuus pystysuunnassa |
| `hz_side` | ominaistaajuus vaakasuunnassa (sivu ja etu-taka); puuttuessaan sama kuin `hz` |
| `zeta` | vaimennussuhde |
| `side` | vaakakiihtyvyyden osuus (1 = yhtä vapaa kuin pystysuunta) |
| `max` | suurin siirto (m) kertoimella 1; hahmon raja = `max` × `Elastic.jiggle_gain` (pehmeä raja, tanh) |
| `iso_hz`, `iso_hz_side`, `iso_side`, `iso_zeta` | arvot isolle osalle (`Elastic.jiggle_koko` = 1), väliarvot lineaarisesti |
| `pari` | osalla on oma jousi vasemmalle ja oikealle puolelle; arvo = ajopisteen etäisyys keskiviivasta (m) |

Hahmon jouset lasketaan kerran (`Elastic.jiggle_params(osa, body_shape)`) ja ovat tallessa `Character._jig`:ssä.
Hyllyntä on päällä vain lähellä kameraa (LOD-väli 1) ja nollautuu teleportissa.

## Rinnat erikseen

Rinnoilla on kaksi jousta, yksi kummallekin (`pari`). Ajopiste on rinnan keskikohta (MPFB-hahmoilla mitattu verkosta,
`Character._mpfb_bust_geo` `cx`; muilla 8 cm keskiviivasta), joten rintakehän kierto ja sivutaivutus liikuttavat rintoja
eri tahtiin: hartioiden ravistuksessa toinen nousee ja työntyy eteen, kun toinen laskee ja jää taakse, ja juostessa
rinnat pomppivat hieman eri vaiheessa. Suora pystyliike (hyppy) liikuttaa molempia samoin.

Varjostimeen menee kaksi siirtoa: jousien keskiarvo `jiggle_rinta` ja puoliero `jiggle_rinta_ero` (vasen +, oikea −).
Pisteen puoli tulee tasosta rintojen välissä (`jiggle_rinta_taso`, liikkuu `spine_03`:n mukana): siirto on
`jiggle_rinta + jiggle_rinta_ero × puoli`, missä puoli on −1..1 ja vaihtuu pehmeästi 4 cm:n matkalla keskiviivan
kummallakin puolella (`Character.JIG_SAUMA`), jotta rintojen väli ei repeä. Tupsujen kiinnityspiste ja rintojen
törmäyspallot lasketaan samalla kaavalla (`tupsut.gd skin_point`, `Character.jig_taso`).

## Tupsujen törmäys hyllyvään rintaan

Tupsut törmäävät rintaan sovitettuun palloon (`tupsut.gd _collide`). Hyllyvä rinta ei siirry jäykkänä pallona: keskellä
iho siirtyy koko hyllynnän verran, reunalla painokentän mukaan vähemmän (tupsun ulottuvilla pienin paino on n. 0,6–0,7,
`geo.sides[].jw_min`), ja rintojen välissä puolensa mukaan. Jäykkä pallo jätti reunan ihon pallon ulkopuolelle ja
tupsu meni reunalla ihon sisään, sitä enemmän, mitä suurempi hyllyntä (mitattu `HY_TUPSUT=1`: vanhalla jousella −0,4 mm,
isommalla hyllynnällä −6,0 mm). Siksi törmäys lasketaan kapseliin: pallon keskus kulkee janalla lepokohdasta
`pienin paino × siirto` → `siirto`, ja siirto otetaan tupsun pisteen puolen mukaan kuten varjostimessa. Sama mittaus
kapselilla ja lopullisilla jousilla: pienin rako vanhalla jousella 0,4–1,4 mm ja rintakohtaisilla 0,7–1,2 mm kolmella
suuntaparilla ja −0,3 mm yhdellä (oikean rinnan ulkoreuna; tupsu on siinä 0,7 mm törmäyspallon ulkopuolella ja iho
1,9 mm pallon sisällä, joten luku on mittaustavan virhettä: rako mitataan lähimmän ihon pisteen normaalitasosta, joka
kuperalla pinnalla näyttää liian pientä, ks. V-394).

## Rintojen koko

Iso rinta on painavampi samalla kiinnityksellä, joten se pomppii pystysuunnassa hitaammin ja laajemmin ja pääsee
liikkumaan myös sivulle. Koko tulee lookin `bust`-arvosta: `jiggle_koko` on 0, kun `bust` ≤ 1,0, ja 1, kun `bust` ≥ 1,8
(Titty Twisterin tanssija 1,8, Sinikka 2,7). Koolla 1 jousi on pystysuunnassa 2,6 Hz ja vaakasuunnassa 3,6 Hz (pieni
3,5 Hz kumpaankin), vaakasuunnan osuus 0,85 (pieni 0,35) ja vaimennus 0,15 (pieni 0,12). Suurin siirto ei riipu koosta
muuten kuin `jiggle_gain`in kautta (tanssija 34,5 mm, Sinikka 37,5 mm). `bust` ≤ 1,0 käyttää vanhoja arvoja: rintojen
keskiarvo liikkuu kuten ennen, ja uutta on vain rintojen keskinäinen ero.

### Siirto vartalon suhteen ei ole sama kuin näkyvä liike

Jousen siirto on rinnan liike vartalon suhteen. Katsoja näkee rinnan liikkeen maailmassa, eli vartalon liikkeen ja
siirron summan, ja se riippuu vaiheesta. Hartioiden shimmy on 3 Hz (`kaarmetanssi.gd SPIN_HZ`):

- Jousi ravistusta pehmeämpi (alle 3 Hz): rinta jää liikkeestä jälkeen ja heiluu vastavaiheessa. Siirto vartalon suhteen
  on suuri, mutta rinta pysyy maailmassa lähes paikallaan ja vartalo ravistaa sen alla. Ensimmäinen sovitus (2,6 Hz
  kaikkiin suuntiin) kaksinkertaisti siirron (9,9 → 18,4 mm) mutta pienensi näkyvää sivuliikettä (25 → 16 mm): rinnat
  näyttivät jäykemmiltä kuin ennen.
- Jousi ravistusta jäykempi (yli 3 Hz): rinta heilahtaa vartalon mukana ja sen yli. 3,6 Hz ja osuus 0,85 antavat
  siirroksi 17 mm ja näkyväksi sivuliikkeeksi 32 mm (ennen 26 mm).
- 3,0–3,3 Hz osuisi resonanssiin: sivusiirto yli 26 mm, jolloin rinnan ulkoreuna taittuu painokentän reunalla (kenttä
  häipyy n. 4,7 cm:n matkalla).

Siksi vaakasuunnalla on oma taajuus. Pystysuunnassa 2,6 Hz on kävelyn ja hölkän askeltaajuuden (n. 2 Hz ja 2,7 Hz)
kohdalla tai yläpuolella, joten pomppu kasvaa sekä vartalon suhteen että näkyvästi. Vaimennus 0,15 pitää ravistuksen
jälkeisen soinnin alle 1,5 s:ssa.

Mitattu (`tools/testit/hyllynta.tscn`, mm, ennen → jälkeen; ennen = yksi yhteinen jousi vanhoilla arvoilla). Siirto on
suuremmin hyllyvän rinnan suurin siirto vartalon suhteen (sivu / pysty / etu-taka), näkyvä liike rintojen keskikohdan
radan laajuus maailmassa (puolet huipusta huippuun, sivu / pysty; mukana vartalon oma liike):

| Hahmo ja liike | Siirto ennen | Siirto jälkeen | Rintojen ero (vasen − oikea) | Näkyvä ennen | Näkyvä jälkeen |
| --- | --- | --- | --- | --- | --- |
| Tanssija, ravistus | 9,9 / 5,2 / 2,5 | 17,4 / 14,2 / 11,0 | 4,1 / 18,7 / 13,8 | 25,9 / 14,0 | 32,4 / 12,8 |
| Tanssija, kävely (viehkeä tyyli) | 1,2 / 8,9 / 1,1 | 2,5 / 14,7 / 3,1 | 0,6 / 2,7 / 2,3 | 43,2 / 26,5 | 44,5 / 31,1 |
| Tanssija, hölkkä | 13,1 / 34,3 / 4,6 | 18,4 / 34,0 / 11,7 | 7,9 / 26,3 / 19,1 | 123,9 / 135,1 | 126,1 / 144,0 |
| Tanssija, juoksu | 5,9 / 34,3 / 4,7 | 16,1 / 34,3 / 13,9 | 14,8 / 22,1 / 14,6 | 82,9 / 94,3 | 87,3 / 89,1 |
| Sinikka, ravistus | 13,2 / 6,1 / 3,1 | 22,9 / 17,4 / 13,7 | 5,5 / 24,0 / 17,7 | 33,4 / 16,4 | 41,7 / 14,8 |
| Sinikka, kävely | 1,3 / 6,4 / 1,3 | 2,8 / 12,5 / 3,3 | 0,4 / 1,4 / 2,5 | 44,2 / 30,3 | 45,6 / 35,9 |
| Sinikka, hölkkä | 13,7 / 37,2 / 6,5 | 19,6 / 37,1 / 23,3 | 16,2 / 42,7 / 32,4 | 149,5 / 134,5 | 153,3 / 144,1 |
| Sinikka, juoksu | 7,5 / 37,3 / 6,9 | 18,0 / 37,3 / 15,8 | 15,1 / 27,0 / 22,8 | 93,2 / 93,7 | 99,1 / 88,9 |
| `bust` 1,0, ravistus | 9,5 / 5,0 / 2,4 | 9,3 / 11,6 / 6,1 | 1,9 / 14,8 / 7,5 | 25,6 / 14,0 | 25,5 / 13,6 |
| `bust` 1,0, hölkkä | 11,7 / 22,3 / 3,2 | 13,4 / 22,3 / 7,6 | 5,8 / 18,6 / 13,5 | 124,3 / 130,7 | 124,5 / 130,1 |

Näkyvä pystyliike on rintojen keskiarvo: ravistuksessa rinnat liikkuvat pystysuunnassa vastakkain (toinen ylös, toinen
alas, ero 19–24 mm), joten keskiarvo ei kasva, vaikka kumpikin rinta liikkuu enemmän. Juoksussa (askeltaajuus yli
2,6 Hz ja pystysiirto rajassa) näkyvä pystyliike on 5 % pienempi kuin ennen.

Tanssijan kävelyssä on mukana viehkeä liiketyyli ([liiketyyli.md](liiketyyli.md)); ilman sitä pystysiirto on 6,2 → 12,2 mm
kuten Sinikalla. Ravistuksen jälkeen hyllyntä vaimenee alle 3 mm:n tanssijalla 0,70 s:ssa (ennen 0,58 s) ja Sinikalla
0,97 s:ssa (0,60 s).
Hölkässä ja juoksussa pystysiirto on rajassa (34,5 ja 37,5 mm) sekä ennen että jälkeen.

Oikeassa käärmetanssissa (`aja.sh scene kaarmetanssi`, kolme ajoa) tupsuliikkeen hyllyntä on enintään 27,3 mm (ennen
17,7 mm), ja tupsut pyörivät: propellit 1,9–3,1 kierrosta/s ja samaan suuntaan 2,2–3,1 (raja 1,5), tupsun pienin rako
ihoon 2,2–2,7 mm (ennen 1,7 mm).

## Arvojen sovitus

Arvoja ei haeta kokeilemalla pelissä. `hyllynta.tscn` tallentaa rintojen keskipisteen radan jokaisesta liikkeestä
(`rata_<hahmo>_<liike>.csv`), ja `tools/testit/hyllynta_sovitus.py` laskee saman jousen eri arvoilla
(`hz:side[:zeta[:hz_side]]`):

```bash
python3 tools/testit/hyllynta_sovitus.py <ajokansio> tanssija 34.5 3.5:0.35 2.6:0.85:0.15:3.6
```

Tuloste liikkeittäin: suurin siirto vartalon suhteen (sivu / pysty / etu-taka) ja näkyvä liike maailmassa (sivu / pysty,
suluissa jäykkä rinta) jousien keskiarvolle (rintojen keskinäinen ero ei ole mukana). Laskenta vastaa peliä 0,5 mm:n
tarkkuudella. Katso aina näkyvää liikettä, älä pelkkää siirtoa.

## Testi

`tools/testit/aja.sh tscn tools/testit/hyllynta.tscn`: tanssija, Sinikka ja vertailuhahmo (`bust` 1,0) pareittain, toisella
vanha yhteinen jousi ja toisella uudet. Liikkeet: seisonta, ravistus (shimmy), ravistuksen loppu, kävely, hölkkä ja juoksu.
Asento askelletaan käsin (1/60 s), joten luvut toistuvat. Tarkistaa (`TESTI VIKA`): paikallaan vain hengityksen liike,
siirto pysyy rajassa, `bust` 1,0:n keskiarvo on kuten ennen, iso rinta hyllyy ravistuksessa sivulle vähintään
1,6-kertaisesti ja enintään 26 mm, näkyvä liike kasvaa (ravistuksen sivuliike vähintään 1,2-kertaiseksi ja kävelyn
pystyliike 1,1-kertaiseksi), hyllyntä vaimenee 1,5 s:ssa, kävelyssä siirto on enintään 60 % rajasta. Kuvat
tanssijasta jokaisen liikkeen ääriasennoista (`tanssija_<liike>_<suunta>_pari|ennen|jalkeen.png`). `--video` tallentaa
vertailun rinnakkain (ravistus yläosa päällä ja ilman, kävely, hölkkä; sitten Sinikka).

`HY_TUPSUT=1 aja.sh tscn tools/testit/hyllynta.tscn`: tupsujen pyöriminen ravistuksessa kolmella jousella (vanha, yksi
yhteinen uusilla arvoilla, pari) ja neljällä suuntaparilla, käsin askellettuna 13 s (`HY tupsut` -rivit: kierrokset/s
3 s:n ikkunoissa, avun keskiarvo, hyllynnän huippu ja kiinnityspisteen radan kiertosuunta).

Oikea koreografia: `aja.sh scene kaarmetanssi` tulostaa rivit `TUPSU hyllyntä tilassa <n>` (suurin siirto ja kummankin
rinnan radan kiertosuunta tupsuliikkeen aikana) ja tarkistaa tupsujen pyörimisen hyllyvästä ihosta.
