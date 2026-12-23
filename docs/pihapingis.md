# Pihapingis: pelaajien liikkeet

Ottelu Santtua vastaan mökin pihalla. Säännöt, pallo, kamera ja tekoäly ovat tiedostossa `scripts/pingis_game.gd` ja
kummankin pelaajan liikkeet tiedostossa `scripts/pingis_pelaaja.gd`. Näppäimet: [ohjaus.md](ohjaus.md).

Mitään ei toisteta valmiista animaatiosta. Asento lasketaan joka ruutu pallon oikeasta radasta, joten maila kohtaa pallon
siinä kohdassa, jossa pallo on. Esikuva on rantamailapeli (matkot, frescobol): polvet joustavat, kylki kääntyy palloon, lyönti
lähtee jaloista ja lantiosta, ja lapa saattaa pallon lentosuuntaan.

## Lyönti

1. **Pallon rata** lasketaan etukäteen 240 näytteellä sekunnissa (painovoima ja ilmanvastus).
2. **Suunnitelma** (`suunnittele`): radalta valitaan hetki, johon pelaaja ehtii luontevimmin. Samalla ratkeaa laji: kämmen
   (pallo oikealla), rysty (vasemmalla) tai ylälyönti (yli 1,72 m, smash-napilla yli 1,58 m). Vartalo ei saa siirtyä
   nopeammin kuin ihminen kiihtyy (`_vara`): myöhässä painettu lyönti menee ohi.
3. **Osuma-asento** (`_sovita`) otetaan taulukosta pallon korkeuden mukaan (`OSUMA`, `IHANNE`) ja sovitetaan hahmolla itsellään
   niin, että lapa on pallossa ja oikein päin. Siksi sama koodi toimii pelaajalla ja Santulla.
4. **Käyrä** kulkee nykyisestä asennosta taka-asentoon, osumaan, saattoon ja takaisin valmiusasentoon. Lantio kulkee 0,05 s
   ja hartiat 0,03 s kättä edellä. Mitä myöhemmin lyönti alkaa, sitä lyhyempi taakse vienti.

**Mailakäsi liikkuu nivelkulmina** (`character.gd set_joint_pose`), ei käden paikkana. Kun käsi vietiin paikasta toiseen IK:lla,
kyynärpää hyppäsi asennosta toiseen kesken lyönnin (käsi jopa 65 cm yhdessä ruudussa). Nivelkulmissa jokainen nivel kulkee
lyhintä reittiä. Samasta syystä osumalle valitaan se kyynärpään kulma, joka on lähinnä taka-asentoa, ja nivelrajat korjataan
nivel kerrallaan (`nivelet.gd rajaa_kulmina`).

## Jalat ja hyppy

- Jalka on joko maassa paikallaan tai askeleessa. Uusi askel lähtee siltä jalalta, joka on eniten jäljessä, ja askel pitenee
  vauhdin mukana. Lyöntiin astutaan etujalalla.
- Vastustajan osumasta tulee pieni hyppyaskel (split step).
- Hyppy: jousto 0,05 s, ponnistus 0,06 s, vapaa lento ja jousto alastulossa. Kesken askeleen ollut jalka jatkaa omaa
  vauhtiaan ilmaan.

## Taulukoiden sovitus

Osuma- ja avainasennot on haettu koneella (`tools/testit/pihapingis_sovitus.gd`): lapa oikein päin, nivelet kaukana rajoistaan
ja avainasennot lähellä osuma-asentoa. Kun muutat taulukkoa, aja ensin osumat, kopioi ne koodiin ja vasta sitten avaimet:

    tools/testit/aja.sh --headless --ei-kuvia tscn tools/testit/pihapingis_sovitus.tscn --osumat --osa=0/4
    tools/testit/aja.sh --headless --ei-kuvia tscn tools/testit/pihapingis_sovitus.tscn --avaimet --vain=kammen_taka

## Testit

- `tools/testit/aja.sh tscn tools/testit/pihapingis_vaiheet.tscn [--santtu] [--vain=kammen,rysty]`: jokainen lyönti, juoksu,
  hyppy, tuuletus ja harmitus vaiheittain sivulta ja edestä. Vika, jos maila tai käsi on vartalon sisällä tai jalka maassa.
- `tools/testit/aja.sh --headless --ei-kuvia --kiintea tscn tools/testit/pihapingis.tscn --ruutuja=6000 --siemen=43 --napit`:
  kokonainen ottelu, jossa pelaajaa ohjataan oikeilla näppäimillä ihmisen viiveellä. Mittaa lavan ja pallon eron, jalkojen
  luiston ja nykäykset (paikan toinen erotus ruutujen välillä; yli 20 cm on vika). Tavallinen tulos 2026-12-23: lapa
  3–4 cm pallosta, luisto alle 1 cm, käden nykäys 5–14 cm ja lantion 2–4 cm.
- Video 60 ruudulla: `AJO_KUVANOPEUS=60 tools/testit/aja.sh --video --ei-kuvia tscn tools/testit/pihapingis.tscn --ruutuja=1800 --siemen=45 --napit`.
- Oikeassa pelissä: `tools/testit/aja.sh scene mokkipingis` ja `mokkipingis_esc`.
