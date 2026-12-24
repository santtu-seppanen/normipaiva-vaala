# Vanhat hahmot

Vanhat näyttävät vanhoilta: ryppyinen iho ja maksaläiskät, roikkuvat posket ja luomet, isot korvat, harveneva tukka,
haalistuneet silmät ja kumara ryhti. Kaikki tulee yhdestä lookin avaimesta.

| Avain | Kenelle | Mitä tekee |
|---|---|---|
| `"old": true` | noin 75 vuotta ja yli | Oma vartalo (`m_old`, `f_old`, tukevilla `m_heavy_old`, `f_heavy_old`), vanha iho, ohut tukka, haaleat silmät, harmaat kulmat, pitkät hihat ja liiketyyli `vanha`. |
| `"perm"` tai `"perm_col"` | mummot | Sama kuin `old`: permanentti riittää. |
| `"iakas": true` | noin 60 vuotta, työikäinen | Pelkkä ryppyinen iho. Vartalo, tukka ja ryhti ennallaan (Sulo, Aarne, Kalle, taksikuski, Eila, työnjohtaja Pöllänen, rallin järjestäjä). |
| `"old": false` | nuorempi, jolla on harmaa kampaus | Ei vanhuutta (teatterin Hilma). |

Lookin omat avaimet voittavat aina. `scripts/vanhuus.gd taydenna` täydentää lookin heti `Looks.make`n alussa, joten muualla ei
tarvitse tietää vanhuudesta mitään.

## Tukka

Miehen kaljuuntuminen on avain `kalju`: `"laki"` (kalju päälaki, tukkaa sivuilla ja niskassa), `"vetaytynyt"` (korkeat
ohimot, päälaki ohut), `"harva"` tai `""` (täysi tukka). Ilman avainta se valitaan lookin pysyvistä arvoista, joten sama hahmo on aina
samanlainen. `Vanhuus.harvenna` laskee tukan pisteille kaljuuden 0..1 (CUSTOM0.r), ja `mpfb_hair.gdshader` jättää suortuvia pois
sen mukaan. Harva tukka painetaan 2 mm:n päähän päänahasta (kallon säteet mitataan vartalon verkosta), jotta suortuvat eivät leiju.

Naisilla on permanentti (`mummo`) tai nuttura (`kampaus.gd valitse`).

## Vaatteet

Hihat ovat pitkät, ellei lookissa ole omaa asua (`Vanhuus.OMA_ASU`: sauna, uinti, univormu). Naisilla on kauluspaita tai
pusero, jonka pääntie ulottuu kaulan juureen (`Perusvaate.PAIDAT "mummo"`). Köyryn vartalon hartiat ovat kaulan luuhun
nähden korkeammalla, joten kauluksen juuri mitataan `*_old`-vartaloilla hartian pinnasta (`mpfb_kaulus.gd _tee`).
Kumarassa paidan pääntien reuna irtoaa hartialla kaarrokkeesta, joten sitä painetaan vanhoilla 12 mm alas (muilla 4 mm,
`reuna_alas`).

## Ryhti

Liiketyyli `vanha` ([liiketyyli.md](liiketyyli.md)): yläselkä kumarassa, polvet hieman koukussa, jalat lähekkäin, painonsiirto
harvoin ja käsien heilunta vaimeampi. Se toimii seistessä (`Idle`, `Idle_Talking`) ja kävellessä. `Looks.hunch` ei lisää
kumaruutta hahmolle, jolla tämä tyyli jo on.

Istuma-animaatiossa vanhojen vartaloiden takapuoli ja jalat jäävät muita alemmas. `mpfb_rig.gd SOLE` nostaa ne avaimella
`"Sitting"` samalle tasolle, joten istuinten korkeuksia ei tarvitse muuttaa.

Kumaran hartia on alempana ja edempänä kuin muilla. Jos hahmo tekee käsillään jotain, mitat lasketaan vartalosta:
rollaattorimummon keppi osuu päähän 1,25 metriin asti ja kauempaa kylkeen (`mummot.gd _place_cane`, pyyhkäisy kaarena olan
ympäri, joten tulos ei riipu ruutunopeudesta), ja Karolineburgin runonlaulajan paikka penkillä ja kantele sylissä sovitetaan
paistetusta verkosta (`karolineburg_game.gd _istuta_laulaja`).

## Mallit ja iho

1. `tools/blender/luo_hahmot.py -- m_old f_old m_heavy_old f_heavy_old` leipoo vartalot (`HAHMO_ULOS=<kansio>` kirjoittaa muualle).
   Kasvojen muodot ovat funktiossa, joka lisää MakeHumanin targetit: roikkuvat posket ja luomet, silmäpussit, iso nenä ja
   korvat, ohuet huulet ja leukapussi.
2. `python3 -I tools/blender/vanha_iho.py <MPFB:n data-kansio>` tekee ihot `skin_m_old.jpg` ja `skin_f_old.jpg` (2048 px):
   syvemmät rypyt, otsan ja silmänurkkien poimut, huulirypyt, maksaläiskät ja harmaa sänki. Aja aina vartaloiden jälkeen,
   koska `luo_hahmot.py` kirjoittaa samat tiedostot pienempinä.
3. `godot --headless --path . --import`. Ilman tuontia peli näyttää vanhat tiedostot.

Vartaloilla on sama topologia ja UV kuin muilla, joten vanha iho käy mille tahansa vartalolle (`look.mpfb_iho`).

## Testi

`tools/testit/aja.sh tscn tools/testit/vanhat.tscn [--osa=1|2|3] [--kavely] [--ennen]`: 12 hahmoa edestä, kasvot läheltä edestä ja
sivulta ja koko vartalo sivulta. Tarkistaa vartalon, tyylin ja sen, ettei tyyli mene nivelrajoihin. `--kavely` kuvaa kävelyn
kahdeksan vaihetta, `--osa=3` päähineet harvan tukan päällä, `--ennen` samat hahmot ilman vanhuutta vertailuun.
