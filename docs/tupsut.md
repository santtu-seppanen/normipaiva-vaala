# Nännilaput ja tupsut

Titty Twisterin strippari (`kajaani_baari_interior.gd`, docs/pelin-sisalto.md) riisuu käärmetanssin keskellä
bikinien yläosan. Alla on kultaiset paljettinännilaput, joiden kärjessä on helmi ja siitä roikkuva tupsu. Tupsut
pyörivät tupsuliikkeessä propelleina. Hahmo on aikuinen ja kuvitteellinen. Nännit ovat aina peitossa, eikä
esityksessä ole seksiä.

## Look-avain

`"tupsut": true` (tai `Color`, oletus kulta) MPFB-naishahmon lookissa (`mpfb_kind` alkaa `f_`): `character.gd
_setup_mpfb` luo `tupsut.gd`-solmun (`ch.tupsut`). `"tupsut_pituus"` (m, oletus 0,08) muuttaa tupsun pituutta.
Quaternius-hahmolle avain antaa varoituksen (V-360). Yläosa pois ja takaisin: `ch.set_top_visible(false/true)`, joka
palauttaa false eikä riisu, jos lappuja ei ole tai ne eivät näy (sisältövarmistin). `ch.top_visible()` kertoo tilan.

## Lappu (`tupsut.gd`, `shaders/nannilappu.gdshader`)

- Rakennetaan kerran hahmotyypille (`pasty_geo`, välimuisti) rungon nännipinnasta (`Human.nipple`): pihan reunasilmukka,
  pienin peittävä ympyrä ja lapun keskus sen keskellä. Säde = pihan säde + 1 cm (`MARGIN`), rajattu 2,8–4,0 cm:iin.
  f_strippari: säde 35,2 mm (todellisina metreinä), marginaali 10,0 mm.
- Muoto: ihon pinta (projisoitu tangenttitasoon, korkein osuma) ja nännin kohouma loivennettuna kartioksi (`SLOPE`),
  päällä pieni kupu ja reunassa 1 mm:n viiste. Väli ihoon vähintään 0,5 mm jokaisen ihon pisteen kohdalla.
- Skinnaus: samat luut, painot ja hyllyntäpaino (CUSTOM1) kuin rungossa lähimmästä ihon kohdasta, materiaali
  `ch.jig_mats`:ssa, joten lappu liikkuu ja hyllyy ihon mukana eikä irtoa eikä uppoa (`coverage`: pierce, loose).
- Paljetit: kuusikulmioruudukko, jokainen paljetti kallistettu satunnaisesti ±25° (normaalikartta), välissä tumma kangas,
  reunassa punottu nauha ja harvoin välähtävä paljetti. Keskellä helmi, josta tupsu lähtee.
- Lappu on sovitettu yläosan kuppien alle (`geo.under_cup`, `conflicts` 0), mutta kuppi peittää pihan ulkoyläreunassa
  vain 0–2 mm:llä, joten lappu, helmi ja tupsu piirretään vasta, kun yläosa lähtee (samassa ruudussa: `set_revealed`).
  Tanssijan mikrokupeilla (2026-12-22, docs/suunnitelma-strippari-vartalo.md) lapun ulkoreunasta 20 pistettä jää kokonaan
  kupin ulkopuolelle (`cup_miss` 20, vanhoilla kupeilla 4). Sekään ei näy, koska lappu piirretään vasta riisuttaessa.
  Jos kupit tai yläosan selkänauha muuttuvat, aja `scene kaarmetanssi` uudelleen (rivit `TUPSU peitto` ja `RIISU kädet`):
  lappu sovitetaan kuppien alle `Shirt_bikini`-verkosta, ja `kaarmetanssi.gd _find_knot` etsii solmun selkänauhan
  alimmista pisteistä (z < -0,05, x ±4 cm).

## Tupsu

- Hattu (pallonivel helmen etupinnassa) ja 12 nauhakorttia, kussakin 3 väliä (verlet, kiinteä aika-askel 1/240 s,
  enintään 16 askelta ruudussa), korttien pituudet ±12 %. Juuren paikka interpoloidaan kunkin askeleen todelliseen
  hetkeen (edellisen ruudun jäännösaika huomioiden), joten heilunta ei riipu ruudunpäivityksestä (30, 60 ja 144 Hz:
  4,9°, 4,9° ja 5,0° samassa pakotetussa heilunnassa; ennen korjausta kaoottisessa heilunnassa 37°, 41° ja 50°). Kortit piirretään kameraa kohti kääntyvinä nauhoina, joissa
  varjostin (`shaders/tupsu.gdshader`) piirtää viisi säiettä.
- Kiinnityspiste lasketaan CPU:lla kuten näytönohjain skinnaa (`skin_point`: luiden asennot x sidonta-asennot, painot ja
  hyllyntäsiirtymä `ch.jig_u`; rinnoilla on oma jousensa, ja puoli tulee samasta tasosta kuin varjostimessa,
  `ch.jig_taso`, ks. [hyllynta.md](hyllynta.md)), joten se seuraa lapun kärkeä tarkasti (`bake_check` n. 0,002 mm).
- Voimat: painovoima, ilmanvastus (`DRAG`), kiinnityspisteen liike (juuri liikkuu, kortit jäävät jälkeen) ja juuren
  viuhka: roikkuessa 12°, pyöriessä 32° (keskipakoisvoima levittää säikeet). Törmäys: lapun kartio, rintojen pallot
  (sovitettu verkosta; hyllyvä rinta on kapseli, joka kattaa ihon siirron keskeltä reunaan, ks.
  [hyllynta.md](hyllynta.md)), vatsan taso, olka- ja kyynärvarret ja kädet (`Lapimenot.parts`) sekä
  `extra_capsules` (käärmetanssi: pyyttonin runko).
- Pyöritys: `spin_hz` (kierrosta/s lapun normaalin ympäri, etumerkki = suunta) ja `assist_max` (m/s²). Pelkkä vakio
  vääntö ei pyöritä tupsua (painovoima vain kallistaa sen), joten apu pumppaa kuin keinua: kiihtyvyys kärjen liikkeen
  suuntaan (`drive_dir`), väärään suuntaan pyörivää jarrutetaan ja tavoitenopeuden yli hiljennetään. Pyörivää tupsua
(keskinopeus yli 1 kierros/s) työnnetään vähintään 35 %:n teholla, jotta se pääsee yläkohdan yli, jossa nopeus ja siten
pumppu ovat pienimmillään. Silmukka
  pystytasossa vaatii n. 3 kierrosta/s (yläkohdassa v² / r >= g), joten käärmetanssi käyttää 3 kierrosta/s ja apua
  enintään 7 m/s² (keskimäärin n. 3,5 m/s²; V-363).
- Ei laskentaa, kun hahmo on piilossa, LOD-välillä yli 1 (yli 35 m) tai molemmat kiinnityspisteet ovat kameran
  näkymän ulkopuolella yli 0,5 s. Herätessä tupsu roikkuu ja esilämpenee 0,25 s.
- Laskenta-aika n. 1 ms ruudussa (fysiikka ja piirto, `stats().ms`).

## Riisuminen ja tupsuliike (`kaarmetanssi.gd`, `bikini_rekvisiitta.gd`)

Esitys kestää `SHOW_T` 120 s. Riisuminen alkaa `strip_at` (oletus `STRIP_AT` 60 s; ympäristömuuttuja
`KAARME_RIISU=<s>`, testeissä `strip_now()`). Aikataulu riisumisen alusta:

| s | vaihe |
|---|---|
| 0–0,8 | käärmeen kierteet liukuvat kyynärvarsilta olkavarsille (`pyyttoni.gd slide_l/slide_r`) |
| 0,3–1,4 | kädet sivukautta selän taakse yläosan solmulle: kämmenet selkää vasten, sormet kohti selkärankaa (IK, `Pose.palm_basis`) |
| 1,4–2,5 | solmun avaus: sormet nykivät, kankaan ääni 1,6 ja 2,2 s, lopuksi päät erilleen |
| 2,5–3,0 | oikea käsi sivukautta rinnan eteen, vasen tanssiasentoon |
| 3,0 | yläosa pois (`set_top_visible(false)`) ja oikeaan käteen rekvisiitaksi (kaksi kuperaa kolmiota ja nauhat) |
| 3,0–4,6 | oikea käsi ylös sivulle pään korkeudelle ja yläosan pyöritys (pieni ympyrä 1,5 kierrosta/s; yläosa riippuu heilurina kädestä) |
| 4,6–5,1 | heitto eteen yläkautta, irrotus 4,85 s, lentää 0,75 s lavan reunalle 0,25 m sisäpuolelle ja jää sinne (lento 1/60 s:n osa-askelin, ei riipu ruudunpäivityksestä) |
| 5,1–6,6 | käsi takaisin, kierteet kyynärvarsille |
| 6,6– | tupsuohjelma iskuina (`kaarmetanssi.gd ohjelma_tupsut`, [tanssi.md](tanssi.md)): 3 iskua keinunta, 8 propellit (vastakkaiset suunnat), 2 tauko, 8 samaan suuntaan, välissä aalto ja kahdeksikko, propellit kädet ylhäällä ja samaan suuntaan eteen nojaten; toistuu |

Tupsuliikkeessä rinta shimmyää (spine_03:n kierto ja sivutaivutus, solisluut) tupsujen tahdissa. Samaan suuntaan
pyöritettäessä lantio kiertää ympyrää; propelleissa se heiluu vain sivuttain, koska ympyräliike auttaa vain yhteen
kiertosuuntaan ja jarruttaisi vastakkaiseen suuntaan pyörivää tupsua. Pyöritettäessä kädet ovat lanteilla tai ylhäällä
(käärme harteilla ja kyynärvarsilla), eivät rinnan edessä: käärmettä pitelevät kädet toivat sen rungon tupsujen silmukoihin. Yleisö huutaa (`vaihe`-signaali: "riisuu", "heitto",
"tupsut"; baarin istujat puhekuplin). Esityksen lopussa (`new_show`, myös baariin tultaessa ja amatööri-illan
alkaessa ja loppuessa) yläosa palaa ja heitetty yläosa katoaa lavalta.

Maken kuristus (docs/pelin-sisalto.md, `maken_kuristus.gd`) keskeyttää esityksen (`_keskeyta_show`, kun tila vaihtuu
"ennakko"- tai "kuristus"-tilaan): jos yläosa on vielä päällä, riisuminen perutaan. Kädet palaavat samaa reittiä
sivukautta tanssiin, kun riisumisen aikajana kulkee taaksepäin 1,25-kertaisella nopeudella (`_peru`, `PERU_NOPEUS`), ja
yläosa jää päälle. Kädessä oleva yläosa heitetään lavan reunalle, ja käsi palaa 0,8 s:ssa tanssiin (`_irti`). Riisuttu pysyy riisuttuna laput näkyvissä, ja tupsut
rauhoittuvat. Esitys ja riisuminen etenevät vain tilassa "tanssi". `palauta()` (uusi päivä) aloittaa esityksen alusta
yläosa päällä. Testi: `tools/testit/aja.sh scene kaarme_kuristus`, osa 8 (docs/kehitys.md).

## Testi

`tools/testit/aja.sh scene kaarmetanssi` (`tools/testit/tupsut_testi.gd`), ks. docs/kehitys.md. Video:
`KAARME_VIDEO=1 KAARME_RIISU=3 GODOT_AIKARAJA=1200 tools/testit/aja.sh --video scene kaarmetanssi`.
