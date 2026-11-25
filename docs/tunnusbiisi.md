# Tunnusbiisi: Normipäivä (Vaala-power!)

Tunnusbiisin Suno-paketti (suno.com). Tyyli: 90-luvun girl-pop / Eurodance, Spice Girls -vaikutteet, suomenkieliset
sanat. Sanat perustuvat pelin oikeisiin paikkoihin ja hahmoihin (`pelin-sisalto.md`, `tilat.md`). Aikuissisällöt
(Rasvanappi, kolmiomittaus) ja huumeet on jätetty pois. Roll call -hahmot (Mopo-Mimmi, Sauna-Sanna, Korkki-Kaisa,
Pajatso-Paula) on keksitty laulua varten, eivät ole pelistä.

Muut nimivaihtoehdot: "Normipäivä", "Viis tähteä Santulta".

## Style prompt

```
```

Lyhyt versio:

```
90s Eurodance girl-pop, Spice Girls vibe, Finnish female group vocals, funky bass, gang shouts, upbeat
```

## Exclude styles

```
male lead vocals, heavy metal, trap, dubstep, autotune, sad ballad, slow tempo, lo-fi, country, opera
```

## Sanat

```
[
```

## Ääntämisvinkit Sunolle

- K-Market kirjoitetaan "Koo-Market", jotta Suno ei lausu sitä englanniksi.
- Numerot sanoina: "viis", "kakskymppiä", "kaheksantoista".
- Jos Zabuki lausutaan englantilaisittain, kirjoita "Tsabuki".
- Jos paino karkaa nimissä väärälle tavulle, tavuta: "Paa-pe-lin", "Sii-ta-rin", "Roi-vai-nen".
- Jos "Normipäivä" puuroutuu kuorossa, kokeile "Nor-mi-päi-vä".
- Jos pitkät vokaalit lyhenevät, kirjoita "Vaa-laan".
- Jos laulu kääntyy englanniksi, lisää style promptin alkuun "Finnish language vocals". Puheosuuden voi merkitä myös
  `[Spoken Word, female]`.
- Jos biisi venyy yli 3 minuutin, poista toinen `[Final Chorus]`.

## Missä biisit soivat

Kaksi valmista Suno-versiota ovat pelissä:

- **Normipäivä Vaala** (`assets/music/normipaiva.mp3`): päävalikko (`menu.gd open_main`), onnelliset loput ja mökin PA
  (`Sfx.music_stream`), sekä Vaalan lavan humppabändin ohjelmisto (`Iskelmat.tunnari`, `humppa_band.gd repertoire`),
  josta se näkyy myös lavan toivelistalla, jukeboksissa ja kännykän soittolistassa. Bändin bpm (120) on arvio, ei mitattu.
- **Normipäivä 90s** (`assets/music/kuulokkeet/00_Normipaiva_90s.mp3`): Oulujärven lavan diskopuoli (DJ soittaa
  oletuksena tämän), Siitarin hotellipuolen musiikki ja kasettisoittimet (`Headphones.random_90s`, `TUNNARI_90S`).
  Soi myös Valcon kuulokkeissa.
