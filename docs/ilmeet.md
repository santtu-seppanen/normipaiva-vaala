# Kasvojen ilmeet

Tehty 2026-12-22. Päähahmoilla (pelaaja, Santtu, Helena, Sinikka, Korpi-Kalle) on kasvot kaikkialla pelissä: silmät
räpyttävät, suu liikkuu, kun hahmo puhuu, ja ilme tulee repliikistä ja tapahtumista (ks. Pelissä). Muilla hahmoilla kasvot
ovat liikkumattomat. Avoimet puutteet ovat tiedostossa [avoimet-viat.md](avoimet-viat.md) (osio Kasvojen ilmeet).

## Pelissä

- **Kuka saa kasvot:** ulkonäön avain `"kuka"` (`Looks.PLAYER` "pelaaja", `Mokki.SANTTU_LOOK` "santtu", `Cutscene.HELENA`
  "helena", `Looks.SINIKKA` "sinikka", `korpikeittaja.gd KALLE` "kalle"). `character.gd setup` liittää kasvot
  (`_kasvot`), joten hahmo saa ne jokaisessa paikassa, jossa se luodaan tästä ulkonäöstä tai sen kopiosta (saunan asu,
  minipelit, välianimaatiot). Uusi päähahmo: lisää ulkonäköön `"kuka": "<tunnus>"`. Tunnus on sama kuin repliikkien
  ääniryhmä (`assets/aanet/<ryhmä>`), jos hahmolla on oma.
- **Puhe:** kaikki pelin puhe kulkee `Sfx.speak`:n kautta (puhekupla `bubble.gd`, keskusteluikkuna `dialogue_box.gd`,
  välianimaation tekstitys `cutscene.gd _repliikki`). Se lähettää signaalin `puhe_alkoi(ryhma, teksti, kesto, puhuja)`,
  ja `ilmeet.gd etsi` valitsee kasvot:
  1. puhuja on solmu (keskusteluikkuna: `main.gd _talk_open` antaa hahmon): sen kasvot;
  2. ääniryhmä on päähahmon tunnus (`_repliikki("santtu", ...)`, kuplan `voice`) tai repliikissä on etuliite
     `Santtu: `: se hahmo, kahdesta samasta kuplaa tai kameraa lähempi;
  3. puhuja on paikka (kupla): kuplaa lähin hahmo kaikista hahmoista (ryhmä `hahmot_3d`, säde 1 m). Jos lähin ei ole
     päähahmo, ei kukaan puhu: sivuhahmon repliikki ei liikuta vieressä seisovan päähahmon suuta.
- **Suun liike:** jos repliikillä on äänitiedosto, puhe kestää sen pituuden ja suun avaus seuraa äänen voimakkuutta
  (repliikit soivat omalla väylällään `Puhe`, joka lähettää `SFX`:ään; `Sfx.puhe_taso`). Ilman ääntä suu liikkuu omassa
  tavutahdissaan tekstin pituuden verran (`puheaika`, noin 16 merkkiä sekunnissa). Laulu (♪) liikuttaa suuta, äänitehoste
  (`*pirr*`) ei.
- **Ilme repliikistä:** `tunne(teksti)` tunnistaa selvät merkit (nauru "hah hah", kipu "auts", kirosanat, hämmästys "?!"
  ja "mitä ihmettä", pahoittelu, epäily, kiitos ja tervehdys) ja asettaa ilmeen repliikin ajaksi (`hetki`). Muuten kasvot
  pysyvät neutraaleina.
- **Ilme tapahtumasta:** hahmon animaatio kertoo tapahtuman (`ANIM_ILMEET`): osuma ja kaatuminen (`Hit_*`, `Death*`) =
  tuska, lyönti (`Punch*`) = vihainen, tanssi (`Dance`) = hymy. Koodista: `hahmo.ilmeet.hetki("tuska", 1.5)`.
- **Kerrokset:** hetkellinen ilme (`hetki`, repliikin sävy) peittää perusilmeen (`aseta`), ja perusilme peittää animaation
  ilmeen. Puhe ja räpytys tulevat aina päälle.
- **Ruudulle piirretyt kuplat** (iltakivat `ilta_room.gd bubble`) kutsuvat `Ilmeet.sano_hahmo(hahmo, teksti)`. Minipeli,
  joka piirtää kuplansa itse (`MG.bubble`), tekee saman, jos puhuja voi olla päähahmo.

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
var ilm := hahmo.ilmeet          # päähahmolla valmiina (look.kuka); muille: Ilmeet.liita(hahmo), null jos ei MPFB-hahmo
ilm.aseta("nauru")               # perusilme: neutraali, hymy, nauru, vihainen, yllattynyt, surullinen, tuska, epaluulo
ilm.aseta({"hymy": 0.5, "kulmat_ylos": 1.0})  # omat painot kanavittain (KANAVAT)
ilm.hetki("yllattynyt", 1.5)     # hetkellinen ilme, palaa perusilmeeseen
ilm.sano("Hah hah!")             # repliikki: suu liikkuu ja ilme tekstistä (peli kutsuu itse, kun hahmo puhuu)
ilm.puhu(2.5)                    # pelkkä suun liike 2,5 s
ilm.arvo("suu_auki")             # kanavan paino kasvoilla juuri nyt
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

`tools/testit/aja.sh tscn tools/testit/ilmeet_peli.tscn` testaa kytkennän pelin omilla ulkonäöillä: päähahmot saavat kasvot ja
sivuhahmo ei, kupla, keskusteluikkuna ja ääniryhmä saavat oikean hahmon puhumaan (ja vain sen), sävy tulee repliikistä,
äänitiedoston pituus rajaa puheen, laulu, kaksi samaa hahmoa, piilotettu hahmo, osuma-animaatio ja asun vaihto (`restyle`).
`tools/testit/aja.sh scene ilmeet_peli` ajaa saman oikeassa pelissä mökin pihalla (`tools/testit/ilmeet_pelissa.gd`): Santun
kupla, keskusteluikkuna ja pelaajan repliikki, kuvat pelin kamerasta ja lähikuvat kasvoista.

## Muut kokeillut tavat

Samana päivänä kokeiltiin kolmea muuta tapaa samoilla hahmoilla ja ilmeillä. Ne jäivät paikallisiin haaroihin eikä niitä viety:
samat yksiköt Blenderissä glb:hen (iho liikkuu samoin, mutta jokainen glb kasvaa noin 0,9 Mt ja kaikki tyypit pitää rakentaa
uudelleen; hampaiden ja kielen käyttö otettiin siitä tähän), koodilla lasketut siirrot (laimein, 1350 riviä koodia) ja
kasvoluut (kankein, 23 luuta lisää ja muutoksia nivelrajoihin ja läpimenotarkistukseen).
