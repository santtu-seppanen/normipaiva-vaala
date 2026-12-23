# Pentin nahkaliivi ja muu asu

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

## Farkut, vyö, bootsit ja korut

Liivin kanssa kuuluu yhteen koko asu (ulkonäön `"asu": "pentti"`). Pelaaja saa vaatteet, mutta ei Pentin viiksiä eikä koruja.

- **Farkut:** tummat ja ehjät, lahkeet bootsien varsissa (`asu.gd`, `ASUT["pentti"]`).
- **Vyö:** ruskea nahka, jossa on sama painettu köynnös kuin liivissä, viisi farkkukankaista vyölenkkiä ja soikea kultasolki:
  köysireunus, lehtiseppele, kaksi tähteä ja P-kirjain. Solki kaartuu vatsan mukaan.
- **Lännenbootsit:** suippo siipikärki, vino korko, varressa köynnökset ja keltainen tikkaus, sivulla vetolenkki, suussa lovi
  edessä ja takana. Esikuva: Wikimedia Commonsin luokka Cowboy boots (vain katsottu, kuvia ei ole käytetty).
- **Korut (vain Pentti):** oikeista lenkeistä tehty kultaketju ja tähtiriipus rinnalla, kultakello vasemmassa ranteessa, paksu
  ranneketju oikeassa, oikeassa nimettömässä sinettisormus mustalla kivellä ja vasemmassa pikkusormessa kapea sormus.
- **Viikset:** mursunviikset ovat `mpfb_parta.gd`:n tyyli `mursu` ([ilmeet.md](ilmeet.md)).

`scripts/pentin_asu.gd` mittaa kaikki osat hahmon omista verkoista:

- Bootsin terä on kengän verkko suippona ja korotettuna, varsi tehdään sukan ja lahkeen poikkileikkausten ympärille. Terä jää
  varren päälle kuten oikeassa bootsissa. Kumisaappaat (`Looks.boots`) ja paljaat jalat menevät bootsien edelle.
- Vyön ylä- ja alareunalla on omat luupainot, jotta vyö seuraa housujen vyötäröä kyykyssäkin.
- Ketju lasketaan iholle seisoma-asennossa eikä lepoasennossa (kädet sivuilla): hartian iho liikkuu niiden välillä lähes sentin.
- Kuviot: `assets/characters/pentin_kuvio.png`, jonka piirtää `tools/liivi/pentin_kuvio.py` (yhteiset piirtofunktiot `piirto.py`).
  Varjostin `shaders/pentin_nahka.gdshader`: sama nahka, kultalanka ja patina kuin liivissä.
- Ensimmäinen rakennus noin 0,4 s, sen jälkeen osat tulevat välimuistista.

Esiintymisasun musta liivi (sama tiedosto, `docs/pelin-sisalto.md`) käyttää omaa leikkaustaan ja materiaaliaan.

## Testit

`tools/testit/aja.sh tscn tools/testit/nahkaliivi.tscn`: pelaaja ja Pentti 13 asennossa, ihon, raajojen ja housujen vyötärön
läpimenot numeroina sekä kuvat joka suunnasta ja yksityiskohdista (`yks_*`). Tunnetut syvän kumarruksen läpimenot: V-593.

`tools/testit/aja.sh tscn tools/testit/pentin_asu.tscn`: bootsien, vyön, soljen ja ketjun läpimenot 11 asennossa ja pohjan korkeus lattiasta numeroina
(negatiivinen = pienin rako, perässä mitattujen pisteiden määrä), vaihto kumisaappaisiin ja työvaatteisiin sekä lähikuvat ja
liikkeet. `PENTIN_OSA=lahi`, `liike` tai `mitat` ajaa vain yhden osan. Pelaaja mopon selässä samassa
asussa: `tools/testit/mopo_asento.tscn --asu=nahkaliivi`. Jäänteet: V-598.
