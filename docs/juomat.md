# Pullot, tölkit ja juomalasit

`scripts/juomat.gd` tekee kaikki pelin juomapullot ja -tölkit ja `scripts/juomalasit.gd` juomalasit. Uusi pullo, tölkki tai lasi otetaan
aina täältä, ei omina lieriöinä.

```gdscript
const Juomat := preload("res://scripts/juomat.gd")
Juomat.tee("tolkki:kontio")                                  # yksi juoma: origo pohjassa, +Y ylös, etiketti +Z
Juomat.tee("pullo:koffi", {"auki": true, "taso": 0.6})       # avattu, juomaa 60 %
Ote.hold(ch, "_r", Juomat.tee(laji), Juomat.sade(laji), Juomat.ote(laji), {"pysty": 1.0})   # käteen (docs/ote.md)
Juomat.rivi(hylly, "tolkki:olvo", [Transform3D(...), ...])   # kylmäkaappi: samaa lajia monta (MultiMesh)
Juomat.hylly(hylly, lajit, paikat)                           # sekalainen hylly
Juomat.baaririvi(tiski, a, b, yaw, siemen)                   # baarin takahylly pisteestä a pisteeseen b
Juomat.tuoppi()                                              # olut tuopissa (sama kuin juomalasit.gd "tuoppi")
```

Laji on `muoto:merkki`.

| Muoto | Mitat (mm) | Merkit |
|---|---|---|
| `tolkki` 0,33 l | 66 × 115 | kontio, lapin_kuuma, koffi, erikoinen, olvo, karjula, uljas, sinertava, jaffis, kolaa, pantteri, lonkero |
| `pullo` 0,33 l ruskea | 66 × 194 | oluet ja sandeli |
| `limu` 0,33 l kirkas | 66 × 194 | jaffis, kolaa |
| `viina` 0,5 l | 65 × 226 | kossu, jallu, minttu, rommi, pontikka |
| `viski` 0,7 l | 75 × 291 | viski |
| `viini` 0,75 l | 75 × 300 | viini, kotiviini |
| `kuohu` 0,75 l | 89 × 312 | skumppa |
| `muovi` 1,5 l | 91 × 317 | jaffis, kolaa |

Asetukset (`tee`, osin myös riveissä): `auki`, `taso` (0–1), `tila` (tölkki: 0 pystyssä, 1 kyljellään, 2 rutattu, 3 litistetty),
`seg` (kehän tarkkuus, oletus 28), `etaisyys` (m, jonka päässä piiloon). `aseta_taso` muuttaa juoman määrää kesken pelin ja
`aseta_kallistettu` samoin, kun pullo kallistuu yli vaakatason (juoma valuu kaulaan).

## Miten ne on tehty

- **Muoto** on pyörähdyspinta oikean pullon mitoilla (`P_*`-profiilit). Lähteet: `docs/tekijanoikeudet.md`.
- **Lasi:** `shaders/juoma_lasi_tumma.gdshader` (ruskea ja vihreä) ja `juoma_lasi_kirkas.gdshader`. Varjostin laskee juoman pinnan
  maailman pystysuunnasta, joten pinta pysyy vaakasuorassa, kun pullo kallistuu.
- **Etiketit** ovat paperia pullon pinnalla (`juoma_etiketti.gdshader`): kirkkaan pullon läpi näkyy etiketin valkoinen takapuoli.
- **Tölkki:** painettu vaippa, alumiinikansi, avaamaton tai avattu suu. Kansi on sama kuin Sandels-tölkissä
  (`porukan_varusteet.gd _tolkki_metalli`).
- **Merkit** ovat pelin omia (sama lista kuin korkkikansiossa, `korkit.gd`). Painokuvat: `python3 tools/juomat_painatus.py`.

Sorvattava levy (kansi, pohja) pitää viedä keskelle hieman nousevana: tasainen tai alaspäin viettävä profiili kääntää pinnan nurin, ja
esineestä näkyy läpi. Kuvatesti tarkistaa tämän.

## Juomalasit

```gdscript
const Juomalasit := preload("res://scripts/juomalasit.gd")
Juomalasit.tee("tuoppi", {"juoma": "olut"})                                   # origo pohjassa, painatus +Z, tuopin kahva -Z
Juomalasit.tee("kolalasi", {"juoma": "kola", "taso": 0.8, "jaita": 3, "pilli": true})
Juomalasit.aseta_taso(lasi, 0.4)                                              # juodaan: pinta laskee, vaahto ohenee ja jättää jäljet
Ote.hold(ch, "_r", lasi, Juomalasit.sade(laji), Juomalasit.ote(laji), {"pysty": 1.0})
Juomalasit.poytaan(i)                                                         # baarin pöytään: tuoppeja ja olutlaseja eri tasoilla
```

| Laji | Mitat (mm) | Missä |
|---|---|---|
| `tuoppi` 0,5 l, 12 särmää, kahva, Kontio | 83 × 190 | baarien pöydät, kädenvääntö |
| `olutlasi` kiertyvä uurre, Lapin Kuuma | 74 × 184 | tupari-illan pöytä (käsissä), baarit, tiskin puhtaat lasit |
| `viinilasi` | 76 × 190 | viinibileet, linnan maljatarjotin |
| `kuohulasi` | 57 × 146 | kabinetin kuohuviini |
| `kolalasi` kellomainen, Kolaa | 75 × 150 | pitsahaaste, Marilynin drinkit (ilman painatusta) |
| `juomalasi` rengaskuvio | 76 × 92 | tiskipeli, kylpyhuoneen hammasmuki |

Juomat: `olut`, `punaviini`, `valkoviini`, `kuohuviini`, `kola`, `vesi`; ilman juomaa lasi on tyhjä. `jaahdytin` on kuohuviinin jääämpäri.

- **Lasi** (`shaders/juomalasi.gdshader`): tyhjä seinämä taittaa taustaa vain reunoilta, juoma ja umpilasi (pohja, jalka, kahva) kuin linssi.
  Juoman pinta pysyy vaakasuorassa ja jää kallistettaessa huulen alle. Vaahto, kuplat, vaahdon jäljet ja painatuksen etupuoli ovat samassa.
- **Pinta** (`juomalasi_pinta.gdshader`) on peittävä levy, joka hakee reunansa sisäseinän profiilista, joten se ei tule seinästä läpi.
- **Lasi lukee ruudun kuvaa**, johon kuuluvat vain peittävät kappaleet. Siksi jää, juoman pinta ja painatuksen kääntöpuoli ovat peittäviä,
  lasin takana olevasta toisesta lasista näkyy vain sen juoma, ja varjon heittää oma verkko (`Varjo`).
- `ALPHA_ANTIALIASING_EDGE` siirtää materiaalin läpinäkyviin mutta jättää sen syvyyteen: lasin läpi näkyy reikä. Älä käytä sitä laseissa.

## Testit

- `tools/testit/aja.sh tscn tools/testit/juomalasit_kuvat.tscn` (`--vain=lajit,ylha,tyhjat,tasot,tasot2,kahva,kallista,hamara`): juomalasit
  läheltä; tarkistaa mitat, seinämän paksuuden, tilavuuden ja nurin kääntyneet pinnat.

- `tools/testit/aja.sh tscn tools/testit/juomat_kuvat.tscn` (`--vain=tolkit,tolkkitilat,oluet,limut,viinat,viinit,korkit,kallistus,rivi`):
  lähikuvat, mitat verkosta, ja nurin kääntyneet kannet ja pohjat.
- `tools/testit/aja.sh tscn tools/testit/juomat_paikat.tscn` (`--vain=domino,taneli,otteet,…`): juomat paikoillaan baareissa, kaupoissa,
  kohtauksissa ja käsissä; laskee juomat, tyhjä paikka on vika. `viinikadet` mittaa viinilasin välin vartaloon.
- `tools/testit/aja.sh tscn tools/testit/juomat_pelit.tscn` (`--vain=vaanto,lava,tuppi,darts,manta,tappelu,tiski`): juomat
  minipeleissä (kädenvääntö, lavan baari, tuppi, tikka, Mega Manta, tappelun tölkinheitto ja tiskipelin juomalasi).
