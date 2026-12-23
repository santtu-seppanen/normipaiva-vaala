# Pullot ja tölkit

`scripts/juomat.gd` tekee kaikki pelin juomapullot ja -tölkit. Uusi pullo tai tölkki otetaan aina täältä, ei omina lieriöinä.

```gdscript
const Juomat := preload("res://scripts/juomat.gd")
Juomat.tee("tolkki:kontio")                                  # yksi juoma: origo pohjassa, +Y ylös, etiketti +Z
Juomat.tee("pullo:koffi", {"auki": true, "taso": 0.6})       # avattu, juomaa 60 %
Ote.hold(ch, "_r", Juomat.tee(laji), Juomat.sade(laji), Juomat.ote(laji), {"pysty": 1.0})   # käteen (docs/ote.md)
Juomat.rivi(hylly, "tolkki:olvo", [Transform3D(...), ...])   # kylmäkaappi: samaa lajia monta (MultiMesh)
Juomat.hylly(hylly, lajit, paikat)                           # sekalainen hylly
Juomat.baaririvi(tiski, a, b, yaw, siemen)                   # baarin takahylly pisteestä a pisteeseen b
Juomat.tuoppi()                                              # olut lasituopissa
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

## Testit

- `tools/testit/aja.sh tscn tools/testit/juomat_kuvat.tscn` (`--vain=tolkit,tolkkitilat,oluet,limut,viinat,viinit,korkit,kallistus,rivi`):
  lähikuvat, mitat verkosta, ja nurin kääntyneet kannet ja pohjat.
- `tools/testit/aja.sh tscn tools/testit/juomat_paikat.tscn` (`--vain=domino,taneli,otteet,…`): juomat paikoillaan baareissa, kaupoissa,
  kohtauksissa ja käsissä; laskee juomat, tyhjä paikka on vika.
- `tools/testit/aja.sh tscn tools/testit/juomat_pelit.tscn` (`--vain=vaanto,lava,tuppi,darts,manta,tappelu`): juomat minipeleissä
  (kädenvääntö, lavan baari, tuppi, tikka, Mega Manta ja tappelun tölkinheitto).
