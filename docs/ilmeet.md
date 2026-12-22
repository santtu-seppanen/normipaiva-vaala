# Kasvojen ilmeet (kokeilu)

Kokeilu 2026-12-22, haara `ilmeet`. Ei vielä käytössä pelissä: ilmeet saa hahmolle vain kutsumalla `Ilmeet.liita`.

## Miten se toimii

- Lähde on MakeHumanin 34 ilmeyksikköä (CC0), jotka tulevat MPFB 2:n mukana (`data/targets/expression/units/caucasian`).
  `tools/blender/ilmeet_data.py` (tavallinen Python) pakkaa ne tiedostoon `assets/characters/mpfb/ilmeet.bin` (172 kt).
- Hahmojen glb-tiedostoja ei muuteta. `scripts/ilmeet.gd` lisää yksiköt rungon verkkoon Godotin muotoavaimiksi vasta, kun
  hahmolle pyydetään ilmeet. Rungon piste yhdistetään MakeHumanin perusverkon pisteeseen UV-koordinaatin mukaan, joten sama
  data käy kaikille ruumiintyypeille. Rungossa on viisi pintaa (iho ja erikseen mm. huulet): kaikki yhdistetään.
- Kulmakarvat ja ripset seuraavat rungon kolmea lähintä pistettä. Hampaat ja kieli rakennetaan MakeHumanin
  apugeometriasta (pelin glb:ssä niitä ei ole) ja kiinnitetään pääluuhun. Suuontelon pinta tummennetaan
  (`mpfb_skin.gdshader`, CUSTOM1.a).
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

Räpytys on päällä itsestään (`rapsytys`). Kanavia on 18 (`KANAVAT`), ilmeet ovat niiden yhdistelmiä (`ILMEET`).

## Testi

`tools/testit/aja.sh tscn tools/testit/ilmeet.tscn [--hahmot=santtu,sinikka] [--iso=nauru,tuska]` tekee koontikuvat
`<hahmo>_ilmeet.png` (ilmeet edestä, vinosta ja sivulta) ja `<hahmo>_kanavat.png` (jokainen kanava yksin).
`tools/testit/aja.sh --video tscn tools/testit/ilmeet.tscn --esitys` tekee videon räpytyksestä, ilmeiden vaihdosta ja puheesta.

## Tiedossa olevat puutteet

- Hampaat ovat karkea kaari ja näkyvät vain ohuena viivana; vinosta ne näyttävät sinertäviltä.
- Hahmoa kohden rakennus kestää n. 90 ms ja verkko saa 18 muotoavainta (muisti mittaamatta). Verkot jäävät välimuistiin
  eikä niitä vapauteta. Kokeiltu vain kahdella hahmolla lähikuvassa, ei kymmenillä hahmoilla.
- Katseen suuntaa ei ole. Puhe ei seuraa ääntä, vaan suu liikkuu tasaista tavutahtia.
- Ilmeitä ei ole kytketty repliikkeihin, tiloihin eikä minipeleihin.
- Parrat, lasit ja hatut eivät seuraa kasvoja (MPFB-hahmoilla ei ole partaverkkoa; lasit ja hatut eivät liiku ilmeissä).
- Vanha Quaternius-malli (`look.mpfb = false`) ei saa ilmeitä.
