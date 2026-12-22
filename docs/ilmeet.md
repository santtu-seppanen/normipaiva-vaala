# Kasvojen ilmeet

Tehty 2026-12-22. Ilmeet ovat valmiina käytettäväksi, mutta niitä **ei ole vielä kytketty peliin**: hahmo saa ilmeet vain
kutsulla `Ilmeet.liita`. Avoimet puutteet ovat tiedostossa [avoimet-viat.md](avoimet-viat.md) (osio Kasvojen ilmeet).

## Miten se toimii

- Lähde on MakeHuman (CC0), joka tulee MPFB 2:n mukana: 34 käsin muotoiltua ilmeyksikköä
  (`data/targets/expression/units/caucasian`) sekä hampaat (`teeth_base`) ja kieli (`tongue01`) system assets -paketista.
  `tools/blender/ilmeet_data.py` (tavallinen Python, ei Blenderiä) pakkaa ne tiedostoon
  `assets/characters/mpfb/ilmeet.bin` (337 kt). Tekstuurit: `assets/characters/mpfb/tex/teeth.png`, `tongue01_diffuse.png`.
- **Hahmojen glb-tiedostoja ei muuteta.** `scripts/ilmeet.gd` lisää yksiköt rungon verkkoon Godotin muotoavaimiksi vasta,
  kun hahmolle pyydetään ilmeet. Rungon piste yhdistetään MakeHumanin perusverkon pisteeseen UV-koordinaatin mukaan, joten
  sama data käy kaikille ruumiintyypeille. Rungossa on viisi pintaa (iho ja erikseen mm. huulet): kaikki yhdistetään.
- Kulmakarvat ja ripset seuraavat rungon kolmea lähintä pistettä.
- Hampaat ja kieli ovat oma verkkonsa pääluussa (`IlmeSuu/Hampaat`). MakeHumanissa ne on sidottu perusverkon
  apugeometriaan; paikat ja yksikkösiirrot lasketaan valmiiksi `ilmeet_data.py`:ssä (vain `mouth-open` liikuttaa
  alahampaita ja kieltä), ja peli sovittaa ne hahmon suun seudun mittoihin. Verkko on piilossa, kun suu on levossa.
  Valo himmenee etuhampaista nielua kohti (`shaders/mpfb_suu.gdshader`), ja suuontelon iho tummennetaan
  (`mpfb_skin.gdshader`, CUSTOM1.a).
- Jos rungon verkko vaihdetaan (asu, `restyle`), ilmeet rakennetaan uudelle verkolle seuraavalla ruudulla.
- Muotoavaimet ovat normalisoidussa tilassa ja taulut absoluuttisia: suhteellisessa tilassa kasvot tummuivat, koska
  Godot pakkaa normaalit yksikkövektoreiksi eikä nollasiirtoa voi tallentaa.

## Käyttö

```gdscript
const Ilmeet := preload("res://scripts/ilmeet.gd")
var ilm := Ilmeet.liita(hahmo)   # null, jos hahmo ei ole MPFB-hahmo
ilm.aseta("nauru")               # neutraali, hymy, nauru, vihainen, yllattynyt, surullinen, tuska, epaluulo
ilm.aseta({"hymy": 0.5, "kulmat_ylos": 1.0})  # omat painot kanavittain (KANAVAT)
ilm.puhu(2.5)                    # suu liikkuu 2,5 s
```

Räpytys on päällä itsestään (`rapsytys`). Kanavia on 19 (`KANAVAT`), ilmeet ovat niiden yhdistelmiä (`ILMEET`).
Ensimmäinen `liita` runkotyyppiä kohden rakentaa verkot (noin 0,1 s pääsäikeessä); saman tyypin seuraavat hahmot saavat ne
välimuistista.

## Testi

`tools/testit/aja.sh tscn tools/testit/ilmeet.tscn [--hahmot=santtu,sinikka] [--iso=nauru,tuska]` tekee koontikuvat
`<hahmo>_ilmeet.png` (ilmeet edestä, vinosta ja sivulta) ja `<hahmo>_kanavat.png` (jokainen kanava yksin) ja tarkistaa
numeroina, että jokainen kanava liikuttaa kasvoja ja että ilmeet palaavat rungon verkon vaihdon jälkeen.
`tools/testit/aja.sh --video tscn tools/testit/ilmeet.tscn --esitys` tekee videon räpytyksestä, ilmeiden vaihdosta ja puheesta.
`--muunnelmat` on säätöapu: suun lähikuva usealla painoyhdistelmällä rinnakkain (`MUUNNELMAT` testissä), josta ilmeen painot
valitaan. Naurun ja tuskan painot valittiin näin: pelkkä hymy ja avoin suu näyttää vain alahampaat, joten naurussa
ylähuulta nostavat `suu_ylos` ja `suu_rako` ja tuskassa `huulet_auki`.

## Muut kokeillut tavat

Samana päivänä kokeiltiin kolmea muuta tapaa samoilla hahmoilla ja ilmeillä. Ne jäivät paikallisiin haaroihin eikä niitä viety:
samat yksiköt Blenderissä glb:hen (iho liikkuu samoin, mutta jokainen glb kasvaa noin 0,9 Mt ja kaikki tyypit pitää rakentaa
uudelleen; hampaiden ja kielen käyttö otettiin siitä tähän), koodilla lasketut siirrot (laimein, 1350 riviä koodia) ja
kasvoluut (kankein, 23 luuta lisää ja muutoksia nivelrajoihin ja läpimenotarkistukseen).
