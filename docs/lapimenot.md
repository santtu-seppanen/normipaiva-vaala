# Kehon omat läpimenot (`scripts/lapimenot.gd`)

Hahmon kädet ja jalat eivät mene oman vartalon läpi: käsi ei uppoa reiteen, kyynärvarsi vatsaan eikä sääri toiseen
sääreen. Järjestelmä on yleinen: se ei tunne kohtauksia eikä istumapaikkoja, vaan tarkistaa jokaisen hahmon raajat joka
ruudulla ja korjaa läpimenot. Kohtausten ei tarvitse sovittaa käsiä erikseen.

Sallittuja ovat kosketukset, jotka ihminenkin voi tehdä:

- kädet päähän (sormet suuhun ja nenään)
- käsi pakaroihin (lantion takapuoli)
- nivelten juuret: olkavarren yläpää vartaloon, reisien yläpäät toisiinsa

## Miten

1. **Kappaleet** (kerran hahmoa kohti, `parts`): vartaloverkon pisteet ryhmitellään painavimman luun mukaan 18 kappaleeseen.
   - vartalo: lantio, kolme selkänikamaa, kaula ja pää
   - kädet: olkavarsi, kyynärvarsi ja käsi
   - jalat: reisi, sääri ja jalkaterä

   Sormet ja varpaat kuuluvat käteen ja jalkaterään. Jokaiselle kappaleelle lasketaan akseli pisteiden pääsuunnasta ja
   säde kahdeksaan suuntaan kolmessa kohdassa pituutta pitkin. Säde on pisteiden etäisyyksien 40 %:n kohta, joten
   kappale on lihan sisällä: pintojen kosketus ei ole läpimeno. Akselin päät ovat pisteiden 4 %:n ja 96 %:n kohdissa.

   **Päät** (`_este_sade`): kappaleen pää on pallo, jonka säde on kappaleen säde siihen suuntaan. Raajassa se on
   nivel (polvi, nilkka, ranne). Vartalon kappale on kuitenkin levy, ja kun sen pääsuunta on sivulle (`spine_02`
   kaikilla, `spine_01` esim. Sinikalla), pallo pullistui kyljestä ulos kappaleen paksuuden verran: Sinikan vyötäröllä
   malli ulottui 130 mm akselin päästä, iho 25 mm. Roikkuva tai heiluva käsi sai väärän hälytyksen ja siirtyi turhaan
   (liiketyylin lantion keinu, painavan vartalon `Dance`, `Swim_Fwd` ja `Walk`). **Kylkipää on siksi litteä**:
   akselin suuntaan pinta ulottuu vain pisteiden mitatun ylityksen verran pään yli (`e0`, `e1`: uloin piste miinus pää,
   1–24 mm) ja kohtisuoraan säteen verran, väliltä ellipsinä. Vartalon etu- ja takapäät (vatsa, rinta, selkä, kun
   pääsuunta on eteen) ovat yhä palloja (V-233).
2. **Tarkistus** (`_limb_pen`): raajan kolme osaa tarkistetaan esteitä vasten viidestä kohdasta akselia pitkin.
   - Kädellä esteinä ovat vartalo, molemmat reidet, sääret ja jalkaterät.
   - Jalalla esteinä on toinen jalka.

   Läpimeno on säteiden summa miinus akselien etäisyys. Alle 4 mm sallitaan.
3. **Korjaus** (`korjaa`), kuten ihminen sen tekisi. Vaiheita toistetaan enintään neljä kertaa:
   - **Käsi pinnalle:** ranne siirretään esteiden työntöjen summan verran. Siirto tehdään kahden luun IK:lla nykyisessä
     mutkan tasossa, ja kämmenen asento säilyy. Jos täysi askel vie toisen esteen sisään, askel puolitetaan.
   - **Kyynärpää tai polvi kiertyy** olkapää–ranne- (lonkka–nilkka-) akselin ympäri. Ensin haetaan karkeasti 15° välein
     ±90° asti, sitten hienosäädetään 7,5° ja 3,75°.

   Muutos hyväksytään vain, jos läpimenojen neliösumma pienenee. Näin käsi ei pakene reiden sisältä vatsaan.
   Neliösumma lasketaan **nivelrajauksen jälkeen** (`_rajattu_energia`): rajaus tehdään lopuksi joka tapauksessa, ja
   ennen tätä haku saattoi hyväksyä asennon, jonka rajaus siirsi takaisin esteen sisään (painava mies `Sitting_Enter`:
   haun oma tulos 16 mm, rajattuna kyynärvarsi 94 mm reidessä; nyt 7 mm).
4. **Nivelrajat** (`Nivelet.rajaa_ketju`) ajetaan korjatulle ketjulle.
5. **Muisti:** korjaus talletetaan luiden kiertoina animaation suhteen (`lapimeno_muisti`-meta). Seuraavalla ruudulla
   kokeillaan ensin samaa korjausta (kyynär- ja olkavarren tai reiden ja säären kierrot; käsi pitää asentonsa). Jos se poistaa
   läpimenon, hakua ei tarvita, kuten istuessa yleensä; muuten haetaan animaation asennosta. Kun läpimenoa ei enää ole, muisti
   tyhjenee.

Korjaus ajetaan `character.gd _update_pose`:ssa animaation, IK:n, otteiden ja nivelrajojen jälkeen, ennen hiusten heiluntaa.

## Käyttö

- `hahmo.lapimenot = false` ohittaa korjauksen yhdeltä hahmolta.
- `vapaat_nivelet = true` (muusiksi mennyt hahmo) ohittaa korjauksen myös.
- `LAPIMENOT_POIS=1` ohittaa korjauksen kaikilta, esimerkiksi vertailukuvia varten.
- `LAPIMENOT_LOKI=1` tulostaa korjaukset (LAPIMENOT-rivit) ja kappaleiden mitat.
- `Lapimenot.mittaa(hahmo)` palauttaa nykyasennon läpimenot ilman korjausta, esim. `"hand_l thigh_l 12 mm"`.

## Testit

- `tools/testit/aja.sh tscn tools/testit/lapimenot.tscn` ajaa kaikki animaatiot viidellä saunahahmolla (Santtu, Helena
  `f_bust`, `m_heavy`, `f_heavy`, `f_strippari`), kustakin kuusi kohtaa, ja mittaa läpimenot ennen korjausta ja sen
  jälkeen (LAPIMENO-rivit). Yhteenveto kertoo animaatiot, joihin jää yli 10 mm. Testi mittaa myös hinnan istuessa ja
  seistessä ja ottaa kuvat kuudesta pahimmasta ennen ja jälkeen. Hahmoilta otetaan liiketyyli pois (asento lasketaan
  ajan kulumatta, jolloin tyyli jäisi päälle kaikkiin animaatioihin). `LM_VAIN=<hahmon nro>:<animaatio>` ajaa vain
  yhden ja tulostaa jokaisen hetken erikseen (`LAPIMENOT_LOKI=1` näyttää lisäksi haun oman tuloksen).
- `LT_LAPI=1 tools/testit/aja.sh tscn tools/testit/liiketyyli.tscn` vertaa mallia oikeaan verkkoon: `lapi-malli` (mallin
  pahin kohta: mallin säde ja ihon ulottuma samaan suuntaan) ja `lapi-sovitus` (vartalon kappaleiden yhdiste ihon
  pisteitä vasten: kuinka paljon malli ulottuu ihon ulkopuolelle ja iho mallin ulkopuolelle).
- `tools/testit/aja.sh scene sisasauna` on esimerkki ja testialusta: istujien kädet reisillä ja tölkki kädessä.
  Kuvakohtaiset LAPIMENO-rivit kertovat, mitä korjauksen jälkeen jää. Vertailukuvat saa ajamalla saman
  `LAPIMENOT_POIS=1`:llä.

Avoimet puutteet: `docs/avoimet-viat.md` V-233.
