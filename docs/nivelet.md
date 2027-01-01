# Nivelrajat (`scripts/nivelet.gd`)

Hahmojen nivelet liikkuvat ihmisen normaaleissa liikelaajuuksissa. Polvi ei taivu taaksepäin eikä sivulle, kyynärpää ei
väänny väärin päin, pää ei käänny selän puolelle, ranne ei kierry kieroon eikä sormi taivu taaksepäin. Rajaus koskee
asentoja, joita koodi tekee animaation päälle:

- IK-ketjut (`set_ik`)
- otteet (`Ote.hold`, `set_grip`)
- ohitukset (`set_override`)

Animaatioita ei rajata joka ruudulla, sillä ne on mitattu erikseen (alla).

**Poikkeus:** kun hahmo jää jonkin alle, putoaa tai menee muuten muusiksi, raajat saavat olla miten vain. Silloin asetetaan
`hahmo.vapaat_nivelet = true`, ja rajaus jää pois, kunnes arvo palautetaan falseksi.

## Miten kulmat mitataan

Jokaisen rajatun luun paikallinen kierto puretaan lepoasennosta (T-asento, kämmenet alas) kolmeen kulmaan:

- **koukistus:** luun kärki liikkuu koukistussuuntaan, esim. polvi taakse, kyynärpää eteen, ranne kämmenen puolelle.
- **sivu:** kohtisuoraan koukistusta vastaan, esim. reisi ulos tai ranne peukalon puolelle.
- **kierto:** kierto luun oman akselin ympäri.

Kehykset johdetaan luiden lepopaikoista ja hahmon suunnista (malli katsoo -Z:aan), ei luiden akseleista, koska ne
eroavat Quaterniuksen ja MPFB:n välillä. Vasen ja oikea ovat peilikuvat: sivu on raajoilla aina "ulos" ja kierron
positiivinen suunta vie koukistussuunnan kohti sivusuuntaa.

Koukistus ja sivu mitataan luun omassa, kierretyssä kehyksessä. Näissä luurangoissa olkavarren ja reiden kierto on
tallennettu kyynärvarteen ja sääreen: animaatioissa olkavarren ja reiden oma kierto on 0°. Polven ja kyynärpään mutka
näkyy siksi puhtaana koukistuksena vasta, kun kierto on poistettu. Ilman poistoa lonkan kierto näkyisi polven sivutaivutuksena.

## Rajat

Pohjana ovat ihmisen normaalit liikelaajuudet (AAOS). Lepoasento ei kuitenkaan ole anatominen nolla-asento:

- kaula on levossa etukenossa
- nilkka on levossa koukussa
- Quaterniuksen sormet ovat levossa hieman koukussa

Rajaus ei myöskään saa nykäistä animaatiota, kun luuhun lisätään ohitus. Siksi rajat ovat AAOS-arvojen ja animaatioiden
mitattujen ääripäiden (+5°) yhdiste. Ranteen sivutaivutus on tästä poikkeus: se pidetään lähellä anatomista (ks. V-228).

| Nivel | Koukistus | Sivu | Kierto | Huom. |
|---|---|---|---|---|
| Selkäranka (spine_01–03) | −24…56 | ±24 | ±20, rinta ±70 | lanne + rinta 80/30, sivu 35, kierto 45 (tähtäys 68) |
| Kaula (neck_01), pää | −63…30, −38…59 | ±25 | ±45–50 | kaula + pää yhteensä n. 95° kierto |
| Solisluu | −39…35 | −34…40 | ±25 | |
| Olkavarsi | alue | alue | ±60 | taakse ≤ 60°, rinnan yli eteenpäin ≤ 45°, alhaalla vartalon edessä ≤ 25° |
| Kyynärpää | −8…150 | kantokulma 20° + kierto koukussa | −95…125 | kierto = olkavarren ja kyynärvarren kierto |
| Ranne | −92…85 | −40…30 | ±105 | kierto = kyynärvarren kierto, joka on animaatioissa osin kämmenluussa |
| Lonkka | −42…140 | −30…60 | ±45 | |
| Polvi | −10…155 | 8° + sääriluun kierto koukussa (35°) | −66…45 | kierto = lonkan kierto |
| Nilkka | −101…68 | −51…32 | −40…45 | |
| Sormet 01/02/03 | −31…111 / −17…112 / −28…92 | | | haritus 01: −46…29 |
| Peukalo 02/03 | −39…70 / −28…91 | | | tyvi (01) ei rajata |

Saranoissa (polvi, kyynärpää) sivutaivutus sallitaan vain koukistuksen mukana: sallittu sivu on kantokulma +
asin(sin(koukistus) · sin(kierto)). Kyynärvarren tai sääriluun kierto koukistetussa nivelessä näkyy juuri tällaisena sivuna.

## Miten rajataan

- **Ohitukset (`set_override`):** luu kääntyy animaation asennosta pyydettyä asentoa kohti vain niin pitkälle kuin nivel
  sallii, samaa reittiä (puolitushaku, `Nivelet.rajaa_kohti`). Esimerkiksi 180°:n pään kääntö pysähtyy n. 95°:een pää
  pystyssä. Jos kulmat rajattaisiin yksitellen, pää jäisi kallistumaan olkapäätä kohti.
- **Nivelkulmina annettu käsi (`character.gd set_joint_pose`, `Nivelet.rajaa_kulmina`):** jokainen luu rajataan erikseen eikä
  kyynärpäätä kierretä, joten pieni ylitys ei saa kättä hyppäämään (pihapingiksen mailakäsi). Saman ketjun IK saa olla päällä
  yhtä aikaa: se tarkentaa käden kosketuksissa painolla (`set_ik_weight`), ja rajaus on silti luukohtainen (kipinävuoron
  vahti, `kipina_vahti.gd`).
- **IK-ketjut ja otteet (`Nivelet.rajaa_ketju`):** järjestys on ylin luu (olkapään alue tai lonkka), sitten sarana ja
  lopuksi kärkiluu.
  - Sarana korjataan ensin kiertämällä luuta sen oman akselin ympäri, kunnes mutkan taso osuu saranaan. Käden tai jalan
    paikka ei tällöin muutu, ja väärin päin taipunut kyynärpää kääntyy oikein olkavarren kierrolla.
  - **Peilaus.** Jos saranan korjaus kääntäisi kyynärvartta tai säärtä yli 10° (mutka väärään suuntaan, esim. IK:n
    vihje väärällä puolella), kyynärpää tai polvi peilataan ensin olkapää–ranne- (lonkka–nilkka-) suoran toiselle
    puolelle (`_mirror_hinge`). Käsi tai jalka pysyy kohteessa, ja nivel taipuu oikeaan suuntaan: taaksepäin taipunut
    polvi nousee eteen, taaksepäin taipunut kyynärpää kääntyy sivulle kuten käsi lanteella. Peilaus pidetään vain, jos
    se pienentää korjausta.
  - Käden tai jalkaterän asento maailmassa säilyy saranan korjauksen yli. Liika kyynärvarren kierto kämmenluussa
    siirretään kyynärvarteen, jos se mahtuu siellä rajoihin.
  - **Kiertokulma.** Jos ranne tai olkapää on yhä yli, kyynärpää (polvi) kiertyy olkapää–ranne-akselin ympäri, ja haetaan
    kulma, jolla ylitys on pienin (`_swivel`). Näin ihminenkin tekee: käsi pysyy samassa paikassa ja asennossa, ja
    kyynärpää nousee tai laskee. Kyynärpään nosto vaakatason yläpuolelle maksaa haussa 0,5 astetta asteelta
    (`SWIVEL_LIFT`), joten kyynärpää pysyy alhaalla, ellei nosto selvästi vähennä ranteen taivutusta. Ilman tätä
    haukkaava hahmo nosti kyynärpään pään yläpuolelle.
  - Olkavarren ja reiden oma kierto lasketaan yhteen kyynärvarren ja säären kierron kanssa (`_sum_twist`): olkapään ja
    lonkan kierto on näiden summa, ja vain summa on rajattu.
- **Sormet otteessa:** kierrot rajataan kerran otteen asettamisen yhteydessä (`set_grip`, `Nivelet.rajaa_kierto`).
- **Koukistus ohituksella:** `Nivelet.flex_axis(hahmo, luu)` antaa luun koukistusakselin hahmon avaruudessa, jolloin
  `set_override(luu, akseli, kulma)` koukistaa nivelen sivuttamatta. Akseli on oikein molemmissa luurangoissa ja kummassakin
  kädessä (esim. `cutscene._nyrkki`). Käden luun omat akselit taivuttivat MPFB-hahmon sormia sivulle (V-205).

Rajaus ajetaan `character.gd _update_pose`:ssa IK:n ja otteiden jälkeen (`_rajaa_nivelet`). `nivel_korjaukset` kertoo
viimeisen asennon rajattujen luiden määrän.

## Testit

- `tools/testit/aja.sh tscn tools/testit/nivelet.tscn` käy läpi kaksi asiaa:
  - Kaikki animaatiot 0,1 s välein Quaterniuksella, MPFB-miehellä ja -naisella (NIVEL-rivit: luun ääripäät ja
    animaatio, josta ne tulivat; NIVELYLI: anatomisten rajojen ylitykset).
  - Mahdottomat asennot ennen ja jälkeen rajauksen: kyynärpää väärin päin, polvi taaksepäin ja sivulle, pää ympäri,
    ranne kieroon ja sormi taaksepäin (TAPAUS-rivit, kuvat `nivelet_<hahmo>_<tapaus>.png`; vasen pari ennen, oikea
    jälkeen, edestä ja sivulta).
  - Kuistin iltaruoan haukku samoilla kaavoilla kuin `cutscene.kuisti_ilta` (SYÖNTI-rivit, kuvat
    `nivelet_<hahmo>_syonti_<ruoka>_<vaihe>.png`): ranne pysyy kohteessa (0,0–0,1 cm), eikä ylityksiä jää.
  - Rajauksen hinta (NIVELAIKA): yksittäinen luu n. 5 µs, ketju kiertokulman haun kanssa 300–400 µs.
- `NIVEL_LOKI=1 tools/testit/aja.sh ...` tulostaa missä tahansa ajossa jokaisen rajauksen kerran hahmoa ja luuta kohti
  (NIVELRAJA-rivit, mukana animaatio). Näin löytyy koodi, joka vie nivelen yli.
- Haku voi laskea rajaukset hiljaa: `Nivelet.loki = true` ja `Nivelet.hiljaa = true` kirjaavat rajaukset `Nivelet._logged`-
  sanakirjaan (avain `hahmo|luu` tai `hahmo|kk|luun indeksi` kiertokulmalle) tulostamatta (esim. `tools/testit/suihku.gd
  _rajat`).

## Lähteet

- American Academy of Orthopaedic Surgeons (AAOS): *Joint Motion: Method of Measuring and Recording* (normaalit
  liikelaajuudet).
- Kyynärvarren kierto ja ranteen liikkeet kuten otteessa: [ote.md](ote.md).
