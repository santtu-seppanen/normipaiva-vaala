# Pentin nahkaliivi

Avonainen ruskea nahkaliivi paljaan rinnan päällä on Pentin tavaramerkki. Kiertueen jälkeen Pentti antaa samanlaisen
pelaajalle ("nahkaliivi" vaatekaapissa, `Looks.OUTFITS`), joten molemmilla on sama liivi (`vest_open` ulkonäössä).

## Ulkonäkö

- Ruskea kulunut nahka, tumma nahkapunos kaikissa reunoissa, kullanvärinen tikkaus ja viininpunainen satiinivuori.
- Etureunoissa neljä kultanappia puolellaan: köysireunus, tumma pohja, viisisakarainen tähti ja helmet. Pienempi samanlainen
  nappi kummassakin läppätaskussa. Napit ovat oikeaa geometriaa, eivät kuvaa.
- Kaarrokkeissa painettuja köynnöksiä ja kukkia, taskuissa lehtikuvio.
- Selässä kullalla PENTTI ja KIERTUE, niiden välissä tähti ja lehtiseppele, alla kiristysremmi ja kultasolki.

## Miten se tehdään

- `scripts/amatoori_asu.gd liivi(hahmo, väri)`: kuori hahmon omasta ihoverkosta (sama luupainotus), leikkaus `_avoliivi_f`.
  Helma sovitetaan laskemalla housujen vyötärön päälle (`loysaa`) ja selän helma pingotetaan suoraksi (`pingota`). Rakennus
  noin 0,6 s ensimmäisellä kerralla, sen jälkeen välimuistista alle 10 ms.
- Napit (`_kultanapit`, `add_nappi`): paikka haetaan etuaukon reunasta, pohja nostetaan alla olevan nahan korkeimman kohdan
  tasalle, ja luupainot muuttuvat napin yli samalla tavalla kuin nahassa. Yhden pisteen painoilla nahka nousi seistessä napin yli.
- `shaders/nahkaliivi.gdshader`: nahka, punos, tikkaus ja saumat. Kuviot tulevat kartasta
  `assets/characters/nahkaliivi_kuvio.png` (punainen = korkeus, vihreä = kulta, sininen = tumma nahka).
- `tools/liivi/kuvio.py` piirtää kartan (pelkkä Python, ei kirjastoja): kaikki kuviot ja kirjaimet ovat omia. Kun kuviota
  muutetaan, aja skripti ja tuo kuva uudelleen Godotissa. `--esikatselu <png>` tallettaa korkeuskartan katsottavaksi.

Esiintymisasun musta liivi (sama tiedosto, `docs/pelin-sisalto.md`) käyttää omaa leikkaustaan ja materiaaliaan.

## Testi

`tools/testit/aja.sh tscn tools/testit/nahkaliivi.tscn`: pelaaja ja Pentti 13 asennossa, ihon, raajojen ja housujen vyötärön
läpimenot numeroina sekä kuvat joka suunnasta ja yksityiskohdista (`yks_*`). Tunnetut syvän kumarruksen läpimenot: V-593.
