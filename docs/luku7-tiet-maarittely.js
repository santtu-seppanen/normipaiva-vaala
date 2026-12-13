export const meta = {
  name: 'luku7-kajaani-tiet',
  description: 'Luku 7 Kajaani: neljä tietä (tehdas, koju, kuriiri, Helena) rinnakkain omissa työpuissaan, sitten riippumaton tarkistus',
  phases: [
    { title: 'Toteutus', detail: 'yksi agentti per tie omassa työpuussa' },
    { title: 'Tarkistus', detail: 'riippumaton tarkistus per tie' },
  ],
}

const S = '/private/tmp/claude-501/-Users-viliseppanen-projects-normipaiva-vaala/24130af1-f339-4b1c-b016-3af969a08bed/scratchpad'

const YHTEINEN = `Projekti: Godot 4.7 -peli Normipäivä (santtu-seppanen/normipaiva-vaala). Luku 7 Kajaani (issue #170, docs/tarinarunko.md "Luku 7: Kajaanissa käydään") on jaettu neljään tiehen, jotka tehdään RINNAKKAIN eri työpuissa. Runko on valmiina commitissa d086127 (haara luku7-kajaani):
- scripts/quests.gd luku_kajaani ("7. Kajaani", näytös 3): vaiheet k7_tehdas (done flag:tehdas_palkattu, progress "tehdas_suositukset"), k7_koju (done flag:koju_paikka, hint flag:serkku_vinkki|flag:serkku_tavattu, progress "koju_paivat"), k7_kuriiri (done flag:kuriiri_kamppa, hint flag:kuriiri_kuultu, progress "kuriiri"), k7_helena (done flag:helena_ilmoitus, progress "helena_illat"), k7_toimeentulo (done flag:tehdas_vuoro|flag:koju_paikka|flag:kuriiri_kamppa) ja k7_asunto (done flag:helena_ilmoitus|flag:kajaani_ilmoitus|flag:kuriiri_kamppa). ÄLÄ muokkaa quests.gd:tä; ehdota muutokset raportissa.
- Rikos-osat (scripts/rikos/osa.gd rajapinta: setup, tick, tick_kajaani, kajaani_acted, tavarat, hello, options, choose, on_event, aamu, riskit, progress, testi, save_to/load_from omaan ConfigFile-osioon "rikos_<nimi>"). Uudet tynkäosat paperitehdas.gd (talkers tero, tyonjohtaja), koju.gd (talkers [] eli vain tervehdyksiä ja valintoja muiden puhujille) ja kuriiri.gd (talkers pomo, lokeromies) ovat RIKOS_OSAT-listassa (koju ennen tempuja ja getawayta, paperitehdas ja kuriiri viimeisinä). helena.gd on olemassa (luku 5).
- Koukut main.gd:ssä: quest_progress kysyy ensin osien progress(key); kajaani_acted saa myös "taneli_<kohta>" (Pitkä Taneli: _on_taneli_acted kysyy osilta ensin, kohdat esim. tero, visa, tiski) ja "linja_<kohta>" (linja-autoasema, _on_linja_acted kysyy osilta ensin); Kajaanin kohde "linna" kysytään osilta ennen pelin omaa viestiä; isännän (isanta_kaisua) valintoihin osien options(who, o) ennen "Lopeta". Tapahtumat game._rikos_event: "pubivisa" {oikein} (main.gd _quiz_answer, visa laskettu), "runo" {ok, oikein, quit} (rikos/runoviikko.gd _lausuttu), yleinen "kuumuus" {d} (rikos/kuumuus.gd; d > 0 nostaa, d < 0 laskee). TALKERS-vakiossa on "tero", "tyonjohtaja", "pomo" ja "lokeromies".
- Testikohtaukset on rekisteröity main.gd:hen: tarina_kajaani, kajaani_tehdas, kajaani_koju, kajaani_kuriiri, kajaani_helena (tiedosto tools/testit/<nimi>.gd, jossa var main ja func run(); katso mallia tools/testit/tarina_kamppa.gd ja Kajaaniin menevät testit tools/testit/kajaus.gd, perho.gd ja jaahalli.gd: miten testi siirtää pelaajan Kajaaniin, kohteisiin ja sisätiloihin). Testiajossa Kajaani on auki (_kajaani_testi), ja testi voi asettaa tarinan liput ja mittarit suoraan (main.quests.tarina.aseta_lippu / muuta / naytos).
- Tarinan liput: main.quests.tarina.aseta_lippu(nimi, true) ja quest_flag lukee ne. Mittarit: tarina.muuta("helena"|"luottamus"|"kuumuus", d), arvo(nimi). Raha game.money, game.ansio(e, "rehellinen"|"harmaa"|"huume") kirjaa tien laskurin, kello game._advance_clock(min), game.clock_min, game.day, viikonpäivä kuten muualla pelissä.

Säännöt: CLAUDE.md on jo kontekstissasi; noudata sitä (preload eikä class_name; kyltit B.sign_plate; näkyvät hahmot oikeina 3D-hahmoina Looks.make; minipeli- ja välianimaatio-ohjeet; asentosäännöt: Asento.solids, NIVEL_LOKI=1 eikä NIVELRAJA-rivejä uusille hahmoille; ota kuvat jokaisesta vaiheesta ja katso ne suurennettuina ennen kuin sanot jonkin toimivan; kerro rehellisesti, mikä on vielä huonosti). Repliikit suomeksi Kainuun puhekielellä kuten muualla pelissä (mää, sää, ku, pittää, meiän). Lyhyet, luontevat repliikit.

Testaus työpuussa: "tools/testit/aja.sh kaantyy" ja "GODOT_AIKARAJA=900 tools/testit/aja.sh scene <testisi>" (myös NIVEL_LOKI=1, jos tiessä on hahmoja). Ajot jonottavat koneen yhteiseen Godot-jonoon ja muut agentit ajavat samaan aikaan: odota rauhassa, älä tapa muiden ajoja. Testin rivit "<LYH> OK ..." ja viat "TESTI VIKA ...", lopuksi "<LYH> valmis, vikoja N". aja.sh tulostaa yhteenvedon (OK/VIKA, kuvat, loki).

Tiedostot: muokkaa VAIN oman tiesi tiedostoja (lista alla). main.gd:hen vain listatut kohdat, pieninä erillisinä muutoksina omissa funktioissaan (muut agentit muokkaavat samaa tiedostoa muualta; yhdistäminen tehdään keskitetysti). ÄLÄ muokkaa docs/-tiedostoja: palauta raportissa ehdotettu docs-teksti (docs/pelin-sisalto.md, docs/kehitys.md testin kuvaus, docs/tarinarunko.md luvun 7 "Pelissä"-kappale) ja avoimet löydökset valmiina V-riveinä (tunnus "V-nn", vastaanottaja numeroi).

Commit: commitoi haaraasi, suomenkielinen viesti, EI Co-Authored-By- tai muita tekijärivejä, ei push. Godotin luomat .uid-tiedostot omille uusille skripteillesi saa commitoida; muiden skriptien .uid-tiedostoja ei.`

const TIET = [
  {
    key: 'tehdas', lyh: 'KT', testi: 'kajaani_tehdas',
    tiedostot: 'scripts/rikos/paperitehdas.gd (pääosa), tools/testit/kajaani_tehdas.gd. main.gd: ei muutoksia odoteta (koukut ovat valmiina); jos jokin on aivan välttämätön, pieni lisäys ja kerro se raportissa. ÄLÄ muokkaa scripts/taneli_interior.gd:tä (Helenan agentti muokkaa sitä): Teron solmuun pääsee game.taneli_int._tero ja kohdan vihjeeseen ajonaikaisesti.',
    spec: `REHELLINEN TIE: paperitehtaan sijaisuus (scripts/rikos/paperitehdas.gd).
Nykytila (kartoitettu koodista): kajaani.gd:47 MILL (-2503, -1545) on pelkkää lavastetta kävelyalueen ulkopuolella; OSM:n Tehdaskatu päättyy kävelyalueen reunaan noin (-1208, -1072) (tarkista kajaani.gd:n tiedoista), joten portti tehdään sinne. Taneli-sisätilan kohta "tero" vie nyt suoraan kädenvääntöön (main.gd _on_taneli_acted -> _taneli_wrestle); voitto antaa first:tero_voitto. Työkkärin kortti on lippu tyokkari_kortti; kertausharjoituksen läpäisy kirjaa first:kranaatinheitin_johtaja tai first:kranaatinheitin_suuntaaja (läpäisy = vähintään Tyydyttävä). Santun luottamus on mittari "luottamus". Kaisuan luku 2 tehty: game._luku_tehty("luku7"). Mallit: rikos/kamppa.gd kamppa_kysy (Santun suositus, raja 60), rikos/tunneli.gd (rakentaa omat esineensä tick_kajaani:ssa), main.gd _kesaduuni (tekstityö, kello, ansio).
Toteuta:
1. Suositukset: (a) Santtu: valinta "Suosittelisitko mua paperitehtaalle?" Santun keskusteluun (options("santtu")) ja kämpän puhelimen Santulle, jos se onnistuu siististi (puhuja "puhelin_santtu", rikos/kamppa.gd); luottamus >= 70: "Suosittelen. Soitan sinne, että Paapelin Santtu takaa. Jos sössit, se on mun nimi." (lippu suositus_santtu), muuten "Vielä en. Näytä vähän aikaa, että sää jaksat." (b) Kaisuan isäntä (puhuja isanta_kaisua, options-koukku): luku 2 tehty: "Suosittelen. Sää teit talkoot ku omat työt. Kirjotan paperin." (suositus_isanta), muuten "Talkoot ensin loppuun, sitte puhutaan." (c) Kortti ja kertausharjoitus lasketaan suoraan lipuista. Kun suosituksia on >= 2: lippu tehdas_suositukset. Valinnat näkyvät vain näytöksessä 3 ja kunnes suositus on saatu.
2. Tero: "taneli_tero" siepataan vain, kun tehdas on ajankohtainen (näytös 3, ei vielä tehdas_tero); muuten palauta false (vanha kädenvääntö). Avaa puhe "tero" (solmu game.taneli_int._tero): tervehdys "Työasioita? Väännetään ensin.", valinnat "Väännetään kättä" (game._taneli_wrestle(), säilytä vanha polku), "Puhuisitko työnjohtajalle?" (harmaana syyllä "voita Tero ensin", ellei first:tero_voitto), "Lopeta". Alle kaksi suositusta: "Tuo pari suositusta. Tyhjän kanssa en mene." Kunnossa: "Kaks suositusta ja mut voitettu. Mää puhun Pölläselle. Aamulla portille, Tehdaskadun päähän. Portti aukee seittemältä." (lippu tehdas_tero). Taneli aukeaa vasta klo 11, joten repliikki ohjaa seuraavaan aamuun.
3. Portti Tehdaskadun päässä: rakenna tick_kajaani:ssa kerran (kuten tunneli.gd): porttitolpat ja puomi, vartijakoppi, kyltti B.sign_plate "KAJAANI OY · PAPERITEHDAS" (tai UPM-nimi, jos peli vaihtaa nimen päivästä: ks. taneli_interior.gd set_upm ja main.gd UPM_PAIVA), ja työnjohtaja Pöllänen Looks.make-hahmona kopin vieressä arkisin 6–16 (puhevihje game._talk_hint("tyonjohtaja", solmu) lähellä). Puhe ennen Teroa: "Sijaisia otetaan suosituksilla. Tunnetko ketään tehtaalta?". tehdas_tero jälkeen palkkaus: "Pöllänen. Tero sano, että sää oot se Vaalan vahva mies." ja suosittelijoiden mukaan esim. "Virkailijan kortti ja kertauksen paperit. Armeija opettaa ainakin ajoissa tulemaan." -> "Paperit kunnossa. Sijaisuus rullavarastoon, päivävuoro. Haalarit kopista." (lippu tehdas_palkattu).
4. Vuoro: valinta "Päivävuoro rullavarastolla (8 h, 60 €)" arkisin, aloitus klo 7–10, kerran päivässä, humala enintään noin 0,3 (katso pelin humala-arvo). Vaikutus: lyhyt häivytys tai viesti, game._advance_clock(480), game.ansio(60, "rehellinen"), game._rikos_event("kuumuus", {"d": -5}), ensimmäisestä lippu tehdas_vuoro, laskuri vuorot. Viesti: "Kahdeksan tuntia trukkia, punnitusta ja tarroja. Huomenna uudestaan." Trukkiminipeli on myöhempi työ: kirjaa se V-riviksi.
5. progress("tehdas_suositukset"): ennen palkkausta "suosituksia n / 2", sen jälkeen "vuoroja n".
6. Kirjaston tunnistus (V-254 (3)): Kajaanin pääkirjaston kirjastonhoitaja (puhuja "kirjastonhoitaja") tunnistaa sankarin kerran, kun lippu uusi_peli on tai näytös >= 3: "Hetkinen. Sää oot se Vaalan pelintekijä! Vaalan Seudun Lehdessä oli juttu sun pelistä." Maine +1, lippu kirjasto_tunnistus.
7. Tallennus osioon rikos_paperitehdas (vuorot, vuoro_day). Tavarat: "Haalarit" palkkauksen jälkeen, jos sopii.
8. Testi tools/testit/kajaani_tehdas.gd (lyhenne KT): suositukset jokaisesta lähteestä ja raja 2, Teron porttivahti (ei suosituksia / ei voitettu / kunnossa) ja kädenvääntö yhä saatavilla, portti oikeassa paikassa kylttineen ja Pöllänen (kuva), puheet ennen ja jälkeen Teron, palkkaus, vuoron ehdot (arkipäivä, kello, humala, kerran päivässä), kello +8 h, raha +60, kuumuus -5, edistymisrivit, kirjaston tunnistus kerran, tallennus ja lataus. Kuvat: portti ja kyltti, Pöllänen puheessa, Tero puheessa, kirjasto.`,
  },
  {
    key: 'koju', lyh: 'KK', testi: 'kajaani_koju',
    tiedostot: 'scripts/rikos/koju.gd (pääosa), scripts/rikos/getaway.gd (vain pieni Kimmon apu ja tarvittaessa kojun aukioloajat), scripts/rikos/pilluralli.gd (vain Jarnon valinta ja kannettavan osan näkyminen), tools/testit/kajaani_koju.gd. main.gd: ei muutoksia odoteta; jos jokin on aivan välttämätön, pieni lisäys ja kerro se raportissa.',
    spec: `HARMAA TIE: Korpi-Kallen serkun koju Kauppatorilla (scripts/rikos/koju.gd).
Nykytila: getaway.gd rakentaa Video-Kainuun kojun ja Kirppis-Ailin pöydän Kauppatorin itälaidalle (puhujat videokimmo ja kirppisaili, tervehdysvihjeet tick_kajaani:ssa). Kauppa kulkee nyt vain yhteen suuntaan (pelaaja ostaa). Korpi-Kallen puhuja on "kalle" (main.gd _talk_kalle, kalle_keikka.gd: serkku tuo sokerit yöllä Paapeliin; lippu kalle_keikka, first:korpikalle). Pilluralli: Jarno ja porukka Raatihuoneentorin parkissa klo 18–24 (puhuja pilluralli, rikos/pilluralli.gd; pilluralli.gd:314 kutsuu set_carrying(kassi) joka ruutu). Tien laskurit: game.ansio(x, "harmaa"). Kuumuus: game._rikos_event("kuumuus", {"d": n}); ÄLÄ käytä "myynti"-tapahtumaa (kamppa.gd laskee sen huumemyynniksi). Kello game._advance_clock ei vaihda päivää: kojupäivä alkaa vain 9–16.
Toteuta:
1. Kallen vinkki: hello("kalle") näytöksessä 3 ilman serkku_vinkki: "Kajaaniin menossa? Serkku pittää torilla kojua, Video-Kainuu. Sano, että Kalle lähetti." -> lippu serkku_vinkki.
2. Kimmo paljastaa (kerran): hello("videokimmo"), jos serkku_vinkki tai kalle_keikka tai first:korpikalle: "Kalle soitti. Sää oot se kantaja. Ne sokerit kulki mun pakulla." -> serkku_tavattu. Lisää getaway.gd:hen kimmo()-apu (kuten reiska()), jotta Kimmo puhuu Idle_Talking-animaatiolla myös silloin, kun kojun tervehdys voittaa.
3. Kimmon valinta "Pidä kojua pari tuntia" (aloitus 9–16, kerran päivässä): "Pidä kojua pari tuntia, ku mää haen tavaraa. Ei kuitteja, ei kysymyksiä." Häivytys, kello +2 h, game.ansio(30 €, oman pöydän jälkeen 45 €, "harmaa"), kuumuus +2. Joka kolmas kojupäivä asiakas tunnistaa tavaran: "Asiakas: \\"Hei, toi radio on mun! Se vietiin autosta viime viikolla.\\"" ja kaksi valintaa: "Anna radio takaisin" (-10 €, Kimmo: "No voi. Se oli hyvä radio.") tai "Torilta ostettu, kuitti on serkulla" (kuumuus +5, "Asiakas lähtee mutisten. Joku muistaa sun naaman."). Kolmannen päivän jälkeen: "Ota oma pöytä tosta viereen. Mää tuon tavaran, sää myyt. Puoliks." -> lippu koju_paikka. Mieluiten pelaaja näkyy kojun takana häivytyksen aikana (kävelijä kojun taakse), vähintään selkeä viesti.
4. Osat pilluralli-pojille: Kimmon valinta (serkku_tavattu jälkeen, kerran päivässä): "Pilluralli-pojille ois vahvistin. Kakssataa wattia, löytyny. Vie illalla parkkiin." -> tavarat() "Vahvistin (löytynyt)". Jarnon (puhuja pilluralli) valinta "Anna vahvistin": "Oma vahvistin! Nyt Mikon isoveli saa omansa takasin. Mistä tää on? ...Älä kerro." -> game.ansio(40, "harmaa"), kuumuus +5, lippu pilluralli_osat. Jos pelaaja kantaa vahvistinta näkyvästi, korjaa pilluralli.gd:n joka ruudun set_carrying niin, ettei se pyyhi sitä.
5. Kimmon ja Ailin aukioloajat (V-263 (4)): koju ja pöytä auki noin 9–18; muulloin myyjät poissa. Varmista, etteivät getawayn vanhat tehtävät (kamera, teline, valepuku, hatut) rikkoudu: aja myös vanha getaway-testi, jos sellainen on (etsi tools/testit/ ja riskit --riski=getaway).
6. progress("koju_paivat"): "kojupäiviä n / 3" (oman pöydän jälkeen "oma pöytä torilla").
7. Tallennus osioon rikos_koju (paivat, koju_day, osat, osat_day, ja mitä tarvitset).
8. Testi tools/testit/kajaani_koju.gd (lyhenne KK): Kallen vinkki vain näytöksessä 3, Kimmon paljastus kerran ja eri ehdoilla, kojupäivän ehdot (kello, kerran päivässä), raha ja kuumuus, asiakastapaus molemmilla valinnoilla, kolmas päivä ja oma pöytä (45 €), vahvistin Jarnolle illalla (raha, kuumuus, lippu), aukioloajat, getawayn vanhat ostot toimivat yhä, edistymisrivit, tallennus ja lataus. Kuvat: Kimmo puheessa, pelaaja kojun takana tai kojupäivän viesti, Jarno ja vahvistin.`,
  },
  {
    key: 'kuriiri', lyh: 'KU', testi: 'kajaani_kuriiri',
    tiedostot: 'scripts/rikos/kuriiri.gd (pääosa), scripts/linja_autoasema_interior.gd (säilytyslokeroiden kohta ja ulkonäkö), scripts/rikos/velka.gd (vain lisaa(e)-funktio), scripts/inventory.gd (vain paketin kuvake), tools/testit/kajaani_kuriiri.gd. main.gd: vain (1) _apteekki_taka avaa puheen "pomo", kun kuriiri sallii, ja _talk_end sulkee luukun myös pomolle; (2) ratsian kohdat (_ratsia_roll tai pakotus, ratsian puhe/valinnat paketin kanssa ja ohiajon haara); (3) Kajaani-turvallinen haara pidätykselle tai häviölle (_rikos_loppu/_lose) Kajaanissa ja sen sisätiloissa, mallina _pass_out_kajaani ja _kajaani_morning. Muihin main.gd:n kohtiin ei kosketa.',
    spec: `HUUMETIE: pomon kuriirikeikat (scripts/rikos/kuriiri.gd).
Nykytila (kartoitettu): mopopoikien pomoa ei ole hahmona; puhuja "mopopojat" (Vaalan ovi kiihdytys, main.gd _talk_open("mopopojat")). Vaalan apteekin takaovi (ovi apteekki_taka, main.gd _apteekki_taka, luukku, puhuja apteekki_taka, myy opiaattia ja perviä) on vain ostopaikka. Huumemyynti: ansio(x, "huume") ja _rikos_event("myynti"). Pidätys: main.gd _rikos_loppu("pidatys", syy) (takavarikko, rahat puoleen, maine, luottamus, kuumuus +15); Vaalan mopomatkalla _on_mopo_killed, muuten _lose, jossa EI ole Kajaani-haaraa (vrt. _pass_out_kajaani). Ratsia: Vaalassa vain alkoholiin (_ratsia_roll mopomatkan alussa, ratsia_force, ohiajo sakko 100 € ja maine -8, _ratsia_blow puhallus; _talk_end puhalluttaa suljettaessa). Valeostaja vain Vaalan torilla, mutta valeostaja.gd build_model(parent, true) ja VIHJEET ovat käytettävissä. Velka: rikos/velka.gd (luotto, korko, perintä), ei lisäysfunktiota. Linja-autoasema: Kajaanin kohteet linja_halli0/1 -> _enter_linja (auki 6–23), sisätilan kohdat tiski, taulu, kioski; säilytyslokerot (3x4 laatikkoa, SÄILYTYS-kyltti) ovat pelkkää geometriaa (linja_autoasema_interior.gd noin 310–323). Junat ja bussit Vaalasta Kajaaniin (_juna_kajaaniin, _bussi_kajaaniin), osien tila säilyy matkan yli.
Toteuta:
1. Tarjous: hello("mopopojat") näytöksessä 3 kerran: "Pomo kysy susta. Sillä ois keikka Kajaaniin, ja maksaa paremmin ku teinit. Koputa apteekin takaoveen." -> lippu kuriiri_kuultu.
2. Nouto: _apteekki_taka avaa puheen "pomo", kun kuriiri.luukulla() (kuriiri_kuultu, ei pakettia, kerran päivässä, klo 7–20). Pomo pysyy luukun takana (ei kasvoja). "Sää oot se mökkimies. Paketti Kajaanin linja-autoaseman lokeroon. Ei avata, ei kysellä." / "Tänään. Lokeron avain on teipattu pohjaan. Kuori odottaa lokerossa." / "Yks päivässä. Huomenna uudestaan." Valinta "Otan keikan." antaa paketin (tavarat() "Paketti" ja kuvake inventory.gd:hen; Riskit-rivi).
3. Toinen keikka: poliisin moporatsia Vaalan puolella matkalla asemalle (mieluiten pakotettu ratsia lähelle Vaalan asemaa/linja-autopysäkkiä; jos tien valinta osuu huonosti, varapolku: Roivainen jalan aseman ovella). Roivainen: "Iltaa. Roivainen. Puhalletaan. Ja mikäs paketti se tuossa tarakalla on?" Kuumuus >= 50 -> pidätys (_rikos_loppu("pidatys", ...), aseta ratsian tila ennen kuin puhe suljetaan). Muuten "\\"Synttärilahja vai?\\" Roivainen päästää menemään, mutta naama jäi mieleen." ja kuumuus +5. Ohiajo: kuumuus +10.
4. Toimitus: linja-autoaseman säilytyslokeroille kohta "lokero" (vihje "[E] Säilytyslokerot", näkyvä lokero 14, siistit kyltit B.sign_plate): "Lokero 14. Paketti sisään, kirjekuori ulos." -> game.ansio(150, "huume"), game._rikos_event("kuumuus", {"d": 6}), game._rikos_event("kuriiri", {"keikka": n}) (Helena voi reagoida), keikat++, ensimmäisestä lippu kuriiri_1.
5. Kolmas keikka: valeostaja lokeroilla (Valeostaja.build_model linja-autoaseman sisätilaan, puhuja lokeromies): "Sää oot se Vaalan kuski? Pomo lähetti mut vastaan. Anna se tänne, ei tarvi lokeroa." (korvanappi, hohtavat lenkkarit). Paketin antaminen -> pidätys Kajaanissa. Kieltäytyminen tai "Sää oot kyttä." (maine +2) -> "No, lokeroon sitten." (painaa korvanappia ja lähtee) -> toimitus -> kuoressa lappu: "Kajaanissa on kämppä valmiina, jos jatkat. –P" -> lippu kuriiri_kamppa.
6. Epäonnistuminen: pidätys tai toimittamaton paketti seuraavana aamuna (aamu()) -> paketti menetetty ja velka +300 € uudella velka.gd lisaa(e): "Paketti jäi viemättä. Pomo kirjasi sen velaksi: 300 €."
7. Pidätys Kajaanissa ja sen sisätiloissa (V-263 (1)): Kajaani-turvallinen haara _rikos_loppu/_lose:een (poistu sisätilasta ja Kajaanista siististi kuten _pass_out_kajaani, sitten herätys kuten muualla). Testaa, ettei Kajaanin kartta tai sisätila jää päälle.
8. progress("kuriiri"): "keikat n / 3".
9. Tallennus osioon rikos_kuriiri (keikat, paketti, keikka_day ym.).
10. Testi tools/testit/kajaani_kuriiri.gd (lyhenne KU): tarjous kerran ja vain näytöksessä 3, nouto (ehdot, kerran päivässä, aukioloaika), paketti repussa, toimitus lokeroon (raha, kuumuus, liput), ratsia toisella keikalla molemmilla kuumuuksilla (ja ohiajo, jos testattavissa), valeostaja kolmannella (antaminen = pidätys Kajaanissa ilman jäänteitä; kieltäytyminen = kämppätarjous), toimittamaton paketti -> velka 300, edistymisrivit, tallennus ja lataus. Kuvat: pomon luukku, lokerot, Roivainen ratsiassa, valeostaja lokeroilla, pidätys Kajaanissa.`,
  },
  {
    key: 'helena', lyh: 'KH', testi: 'kajaani_helena',
    tiedostot: 'scripts/rikos/helena.gd (pääosa), scripts/taneli_interior.gd (Helenan istumapaikka visapöydässä, set_helena kuten siitari_interior.gd), scripts/rikos/runoviikko.gd (vain Helena yleisössä), scripts/cutscene.gd (uusi helena_linna-välianimaatio OMAAN osioonsa tiedoston loppuun; älä muuta muita kohtauksia), tools/testit/kajaani_helena.gd. main.gd: vain Pitkän Tanelin kohdat (Helenan istutus sisään tultaessa ja per-ruutu-vihje kuten Siitarin _bar_prompt "helena") eikä muuta.',
    spec: `HELENA KAJAANISSA: kolme iltaa ja vuokrailmoitus (scripts/rikos/helena.gd).
Nykytila (kartoitettu): helena.gd hoitaa luvun 5 (mittari "helena", lupaa() asettaa helena_lupaus, jonka jälkeen siitarissa() on false eli Helena katoaa Vaalasta). Kajaani aukeaa kamppa.gd:n Helenan soitosta (lippu kajaani_auki, näytös 3). Kajaanissa tai taneli_interior.gd:ssä ei ole Helenaa. Siitarin istutus: siitari_interior.gd set_helena ja helena_lavalle (main.gd kutsuu joka ruutu ja acted-haarassa). Tanelissa on samanlaiset _seat/_sit ja visapöydän tuolit noin (-2.4,0,1.4) ja (-1.6,0,0.6) vapaina. Pubivisa: Taneliin kadulta tai taksilla, kohta "visa" (nyt osien koukku "taneli_visa" ensin), visa laskettu -> tapahtuma "pubivisa" {oikein}. Runoviikko: rikos/runoviikko.gd to–pe 17–21 Leinon patsaalla, Hilkka ja yleisö, lausunta -> tapahtuma "runo" {ok, oikein, quit}. Linna: Kajaanin kohde "linna" kysytään osilta ensin. helena.gd _huumetie palaa heti lupauksen jälkeen (huumemyynti ei enää vaikuta Helenaan). Kuriiriagentti lähettää tapahtuman "kuriiri" {keikka}. Välianimaatioiden runko cutscene.gd: _begin/_end, _farm_person/_say/_move/_title, _testikohta; Kajaanin maa kuten muissa Kajaanin kohtauksissa.
Toteuta:
1. Helena Kajaanissa: lupauksen ja kajaani_auki jälkeen illalla 18–23 Pitkän Tanelin visapöydässä (tanelissa()). Ensitapaaminen: "No siinähän sää! Mää jo luulin, että Vaala piti sut." -> lippu helena_kajaani. Istuma-asento Asento.solids-puhtaaksi (ei läpimenoja tuoliin tai pöytään), kuvat edestä, päädystä ja ylhäältä.
2. Ilta 1 pubivisa: Helenan valinta "Otetaanko visa yhdessä?" -> "Mää tiiän linnan ja Leinon. Sää loput." Kun visa lasketaan samana iltana Helenan kanssa ("pubivisa"): lippu helena_visa, helena +10 (alle 2 oikein +5): "Me ollaan Kajaanin paras joukkue. Melekein." / "Ens kerralla mää vastaan kaikkeen." Lopuksi vinkki: "Torstaina on Runoviikko Leinon patsaalla. Mää tuun kuunteleen, jos sää lausut."
3. Ilta 2 Runoviikko: helena_visa jälkeen Helena seisoo yleisössä Runoviikon aikaan (runoviikko.gd _rakenna tai vastaava, ei läpimenoja). Lausunta hänen läsnä ollessaan ("runo", ok): helena_runo, +10 (ei ok: +5): "Kukaan ei oo ennen lausunu mulle." / "Vähän nuotin vierestä, mut rohkee."
4. Ilta 3 linna: helena_runo jälkeen Helena (Tanelissa tai Runoviikon jälkeen): "Lähetäänkö illalla linnalle? Siellä ei oo ketään." -> kutsu (päivä ja kellonaika muistiin). Linnan kohde klo 20 jälkeen kutsun päivänä -> uusi cutscene.helena_linna: molemmat seisovat raunioilla iltavalossa (oikeat 3D-hahmot, Helenan Cutscene.HELENA-ulkonäkö), "Messenius istu tuolla vankina. Mää en jaksais viikkoakaan." ja Helena näyttää ilmoituksen: "Kato. Kaks huonetta ja keittiö. Tämä vois olla meiän." -> lippu helena_ilmoitus, helena +10, tavarat() "Vuokrailmoitus". Kamera rajataan laskemalla, kuvaa jokainen vaihe. Kutsu rikki (ei tultu samana iltana): helena -10 ja seuraavalla tapaamisella "Mää ootin tunnin." (uusi kutsu mahdollinen).
5. Huumetie Kajaanissa: avaa _huumetie myös lupauksen jälkeen (Kajaanin seurustelu): huumemyynti tai kuriirikeikka ("kuriiri") seurustelun aikana -> helena -10 kerran päivässä ja repliikki seuraavalla tapaamisella. Pidä suhteellisena; ei estä tietä kokonaan.
6. Varapolku ilman Helenaa (k7_asunto): Hotelli Valjuksen vastaanoton (puhuja "valjus") valinta "Onko ilmoitustaululla vuokra-asuntoja?", kun toimeentulo on (tehdas_vuoro, koju_paikka tai kuriiri_kamppa) eikä helena_ilmoitus: "Lehtikankaalla ois yksiö. Soita tuohon numeroon." -> lippu kajaani_ilmoitus.
7. progress("helena_illat"): "illat n / 3".
8. Tallennus helena.gd:n omaan osioon (uudet kentät; vanhat tallennukset latautuvat oletuksilla).
9. Testi tools/testit/kajaani_helena.gd (lyhenne KH): Helena näkyy vain lupauksen ja Kajaanin jälkeen ja vain illalla, ensitapaaminen, visa Helenan kanssa ja ilman, Runoviikko Helenan kanssa (ja ilman), kutsu linnalle, välianimaatio (kaikki vaiheet kuvina, done kerran, siivous), kutsu rikki, huumetien reaktio, Valjuksen varapolku, edistymisrivit, tallennus ja lataus, ja ettei luvun 5 Siitari-Helena palaa. Aja myös tools/testit/tarina_helena ja helena_vaala regressioina. Kuvat: Helena Tanelin visapöydässä (lähikuva ja asennon kulmakuvat), Helena Runoviikon yleisössä, linnan kohtauksen vaiheet.`,
  },
]

const IMPL_SCHEMA = {
  type: 'object',
  properties: {
    summary: { type: 'string' },
    files: { type: 'array', items: { type: 'string' } },
    commits: { type: 'array', items: { type: 'string' } },
    main_gd_changes: { type: 'string' },
    test_result: { type: 'string' },
    images: { type: 'array', items: { type: 'string' } },
    docs_proposal: { type: 'string' },
    quests_proposal: { type: 'string' },
    open_findings: { type: 'array', items: { type: 'string' } },
  },
  required: ['summary', 'files', 'commits', 'test_result', 'images', 'docs_proposal', 'open_findings'],
}

const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    pass: { type: 'boolean' },
    test_result: { type: 'string' },
    issues: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          severity: { type: 'string', enum: ['must', 'should', 'nit'] },
          what: { type: 'string' },
          where: { type: 'string' },
          fix: { type: 'string' },
        },
        required: ['severity', 'what', 'where', 'fix'],
      },
    },
  },
  required: ['pass', 'test_result', 'issues'],
}

const results = await pipeline(
  TIET,
  (t) => agent(
    `${YHTEINEN}\n\nSINUN TIESI: ${t.key}. Työpuu: ${S}/nv-k7-${t.key} (haara k7-${t.key}, pohjana d086127). Työskentele VAIN siinä hakemistossa (cd sinne ennen jokaista komentoa); älä koske päätyhakemistoon /Users/viliseppanen/projects/normipaiva-vaala äläkä muihin työpuihin.\nSallitut tiedostot: ${t.tiedostot}\nTestikohtauksesi: ${t.testi} (lyhenne ${t.lyh}).\n\n${t.spec}\n\nKun valmis: aja kaantyy ja oma testisi läpi (0 vikaa), katso kuvat suurennettuina, commitoi ja palauta raportti skeeman mukaan (summary suomeksi tai englanniksi tiiviisti; images = kuvien absoluuttiset polut; docs_proposal = valmis suomenkielinen teksti docs-tiedostoihin; quests_proposal = ehdotetut quests.gd-muutokset tai tyhjä; open_findings = valmiit V-rivit avoimista puutteista, myös siitä mitä jäi tekemättä).`,
    { label: `toteutus:${t.key}`, phase: 'Toteutus', schema: IMPL_SCHEMA },
  ),
  (impl, t) => agent(
    `${YHTEINEN}\n\nOLET RIIPPUMATON TARKISTAJA tielle ${t.key}. Toteuttaja on tehnyt työn työpuuhun ${S}/nv-k7-${t.key} (haara k7-${t.key}, pohja d086127). Älä muokkaa työpuun seurattuja tiedostoja (jos kokeilet jotain, tee se heittokopiossa, esim. cp -c -R työpuu ${S}/tark-${t.key}, ja poista kopio lopuksi). Lue muutokset (git diff d086127..HEAD), aja "tools/testit/aja.sh kaantyy" ja "NIVEL_LOKI=1 GODOT_AIKARAJA=900 tools/testit/aja.sh scene ${t.testi}" työpuussa, katso kaikki kuvat suurennettuina (rajaa ja suurenna hahmot ja kyltit), ja arvioi toteutus alla olevaa määrittelyä vasten: puuttuuko jokin kohta, toimiiko se pelin omalla polulla (ei vain testin suorilla kutsuilla), rikkooko se vanhaa toimintaa (aja tarvittaessa muita testejä), CLAUDE.md:n säännöt (kyltit, 3D-hahmot, asennot ja läpimenot, nivelrajat, kamera, kuvat), repliikit ja tallennus. Ole tarkka ja konkreettinen: jokaisesta ongelmasta mitä, missä (tiedosto:rivi) ja miten korjataan. severity must = rikki tai määrittelyn kohta puuttuu, should = näkyvä puute tai riski, nit = pieni.\n\nToteuttajan raportti: ${JSON.stringify(impl).slice(0, 12000)}\n\nMäärittely:\n${t.spec}`,
    { label: `tarkistus:${t.key}`, phase: 'Tarkistus', schema: VERIFY_SCHEMA },
  ).then((v) => ({ key: t.key, impl, verify: v }), (e) => ({ key: t.key, impl, verify: null, error: String(e) })),
)
return results
