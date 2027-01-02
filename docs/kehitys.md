# Kehitys

Projektin ohjeet Claudelle ja kehittäjälle ovat myös tiedostossa [CLAUDE.md](../CLAUDE.md).

## Käynnistys (Godot-editorista)

1. Asenna **Godot 4.7** (ilmainen): https://godotengine.org/download
   - Mac: myös `brew install --cask godot` käy.
2. Pura tämä zip omaan kansioonsa.
3. Avaa Godot → **Import** → selaa purettuun kansioon ja valitse tiedosto **`project.godot`**
   (se on samassa kansiossa kuin README.md) → **Import & Edit**.
   - Jos Godot valittaa, että projektia ei löydy, olet todennäköisesti kansiotasoa liian ylhäällä:
     mene kansioon, jossa `project.godot` näkyy.
   - Käytä Godot **4.7**:ää tai uudempaa. Vanhempi versio ei välttämättä avaa projektia.
   - Kansio `.godot` on piilotettu (alkaa pisteellä). Se sisältää valmiiksi tuodut mallit, älä poista sitä.
4. Paina oikeasta yläkulmasta **▶ (F5)**.

Tai komentoriviltä purkukansiossa:

```bash
godot --path .
```

Resurssien `.import`-tiedostot ovat gitissä: kun lisäät äänen, kuvan tai mallin, committaa sen `.import` mukaan
(editori tai `godot --headless --import` tekee sen). Itse tuotu tiedosto (`.godot/imported/`) ei ole gitissä, eikä
`godot .` tee sitä: vain editori ja `godot --headless --import` tuovat uudet tiedostot. Aja siis pullin jälkeen kerran
`godot --headless --import`. Jos se unohtuu, peli kertoo tuomattomista tiedostoista ensimmäisenä aamuna (`tuonti.gd`), ja
Walkmanin, puhelimen ja autoradion biisit soivat silti suoraan mp3- ja ogg-tiedostoista.

## Kääntyykö ilman editoria

Skriptit ladataan `preload`:lla, ei `class_name`-luokilla, koska suoraan ajettuna (`godot ./`) editorin
luokkalistaa ei ole. Tarkistus: `tools/testit/kaantyyko.sh [godot-komento]` (sama ajo kuin CI:ssä).

Jos `godot` ei ole PATHissa, `tools/testit/godot.sh` etsii sen (`$GODOT`, PATH, tavalliset asennuspaikat
Windowsilla, Macilla ja Linuxilla) ja tulostaa polun: `"$(tools/testit/godot.sh)" --path . -- --scene=<nimi>`.
Testiajot ajetaan `tools/testit/aja.sh`:lla (`kaantyy`, `scene <nimi> [lisäargumentit]`, `tscn <polku>`, valinnat `--headless`,
`--ei-kuvia`, `--kiintea` (scene ja tscn ilman videota: `--fixed-fps 60`, pelin aika kulkee 1/60 s ruudussa koneen nopeudesta riippumatta, joten
siemennetyn testin luvut toistuvat; `tools/testit/kiinteat_kohtaukset.txt`:ssä luetellut kohtaukset ajetaan aina näin) ja `--video` (vain tscn: Movie Maker, 30 fps, .avi ajokansioon; esim. `aja.sh --video tscn tools/testit/sinikka_video.tscn`, 27 s Sinikka kävelee, juoksee, hyppää ja istuu rantatuoliin; lisäargumentti `strippari` vaihtaa Sinikan tilalle Titty Twisterin tanssijan `f_strippari`-rungolla hyllynnän ja asun tarkistukseen)): se hoitaa eristetyn tallennuksen, jonon, aikarajan, `--shot`:n ja lokin ja tulostaa OK vain, jos ajo päättyi
itse, skriptivirheitä ei ole, testi ei löytänyt vikoja ja kuvia syntyi (kuvaton logiikkakohtaus lisätään `tools/testit/logiikkakohtaukset.txt`:hen, jolloin kuvia ei vaadita). Aikarajalla `godot_jono.sh` lopettaa myös kääreen (xvfb-run) alla olevan Godotin, ettei se jää orvoksi syömään konetta. Testit kestävät hitaan koneen (ohjelmistopiirto llvmpipe, ruutu 0,2-2 s): odota ehtoa tai pelin aikaa (`get_process_delta_time` summana), älä kiinteää ruutumäärää; älä mittaa ruutuaikaa vikarajana (piirtokutsut ja kolmiot `RenderingServer.get_rendering_info`); pelin omat ajastimet (esim. Päivin `forgive` 6 s) ehtivät laueta testin askelten välissä; ja sulje päivän alun puhe tai lappu ennen E-painallusta. Uusi testi tulostaa vikansa riville `TESTI VIKA <selitys>`
(aja.sh tunnistaa myös vanhat merkinnät LÄPI ... ->, RAKO LÄPI, KONTAKTI JÄÄ ja VIRHE). Pelkkä jono:
Useampi samanaikainen ajo (esim. aliagentit) jonotetaan `tools/testit/godot_jono.sh <godot-argumentit>`:llä: ajot
jakavat pelaajan tallennuksen ja user://-kansion, joten vain yksi saa olla käynnissä kerrallaan.

**Testi ei koske pelaajan tallennukseen:** `aja.sh` antaa jokaiselle ajolle oman tallennuskansion (`HOME`, Windowsissa myös `APPDATA` ja
`LOCALAPPDATA`, joista Godot siellä lukee `user://`-kansion; V-922).

**Testi-ikkuna ei ota näppäimistöä:** `aja.sh` kirjoittaa testikodin `override.cfg`:hen `window/size/no_focus=true`, joten kesken muun työn
painettu Esc tai M ei mene testiin eikä pysäytä sitä (V-520). Testien omat painallukset (`Input.parse_input_event`, `action_press`) toimivat
kuten ennen. `AJO_FOKUS=1` antaa ikkunalle näppäimistön, kun testiä ohjataan käsin.

**Peitetty tai minimoitu ikkuna:** macOS ei piirrä peitettyä ikkunaa, jolloin `RenderingServer.frame_post_draw` ei tule ja kuvan otto
(`shot`) jumittuu aikarajaan (entinen V-01, mm. `kaksikarttaa` paperikartan kuva). `main.gd _draw_when_hidden` huomaa, ettei ruutuja piirretä
kahteen kierrokseen, ja kutsuu silloin `RenderingServer.force_draw(false)`; lokiin tulee rivi `TESTI ikkuna peitossa: piirretään ilman ruutua`.
Toisto: `TESTI_MINIMOI=30 tools/testit/aja.sh scene kaksikarttaa` minimoi ikkunan 30 s kohdalla (ilman korjausta aikaraja, korjauksella OK ja
kuvat kunnossa, 2026-12-01).

## Testikohtaukset

**Istumajärjestelmä (päätös 2026-12-01, entiset V-50 ja V-51):** `Seat`/`Contact`/`Pose.sit` jätetään koodiin: mikään pelin istumapaikka ei käytä `Pose.sit`:iä (istujat käyttävät `Pose.seat`:ia), mutta `Contact.foot_basis` ja `Seat.of` ovat jalkojen asettelun (`Pose.feet_to_floor`) käytössä, joten poisto ei kannata. Poistettujen vanhojen asennot-testien (`h`, `lapimenot`) ominaisuudet (junan riisunta, vanhan kartan istumapaikat) on poistettu pelistä; istujien läpimenot kattavat `asennot c` ja `f`.

`GODOT_AIKARAJA=2400 tools/testit/aja.sh --kiintea scene tynnyri_ajo`: luku 3 Tynnyrisauna alusta mopon avaimiin näppäintapahtumilla, kuvat ja `TA`-rivit (`TA_ALKU=korjaus` aloittaa korjauksesta).

`--headless --scene=vinkki` (`tools/testit/vinkki.gd`): vinkkinapin vinkit pääpolun joka vaiheelle, niiton kuittaus neljänneksellä,
heinäketju loppuun pelkällä niitetyllä heinällä ja lisäpellon palkka ja maine.
`BAL_OSA=heina|vilja|apu tools/testit/aja.sh --headless --kiintea scene kaisua_ajo` (aseta `GODOT_AIKARAJA=3000` tai enemmän): Kaisuan peltotöiden kestot ja palkat balanssia varten ([balanssi-kaisua.md](balanssi-kaisua.md)).

`tools/testit/aja.sh scene saunakorjaus_pelaa --nopea`: savusaunan korjaus pelattuna alusta loppuun (kivet, kiuas, lauteet, terva, räppänä, ovi) oikeilla näppäimillä. `--vaiheet=luukku,ovi` pelaa vain luetellut vaiheet ja merkitsee muut tehdyiksi (noin 2 min). Lauteet ovat 3D-peli saunan sisällä: ne pelaa `tools/testit/laituri_auto.gd` pelin omilla toiminnoilla (tähtäys, vääntö, uusi lankku, napautus ja täydet iskut; kuvat `lauteet_*`), ja sama apuri pelaa ne läpipeluussa (`lapipeluu.gd _lauteet`). Kivien keruu rannalla ja vaihto kiukaaseen ovat 3D-pelejä: ne pelaavat `tools/testit/kivet_auto.gd` ja `tools/testit/kiuas_auto.gd` (kuvat `kivet_*` ja `kiuas_*`; läpipeluussa `lapipeluu.gd _kivipeli`). Tervauksen pelaa `tools/testit/terva_auto.gd`: seinä jätetään ensin kesken, peliin palataan ja se tehdään loppuun (kuvat `terva_*`). Räppänän ja oven pelaa `tools/testit/ovi_auto.gd`, kumpikin ensin kesken jättäen (kuvat `luukku_*` ja `ovi_*`). Testi tarkistaa, että keruun jälkeen kivisanko on kädessä (`KORJAUS kivet`) ja että kiuas on valmis (`KORJAUS kiuas`). Kävelijä hakee reitin törmäysmuodoista; kun se juuttuu puuhun tai seinään, se tulostaa esteen (`KORJAUS …: este`), merkitsee kohdan tukkoon ja kiertää (enintään 6 kertaa).

`tools/testit/aja.sh scene saunakorjaus`: korjauksen vaiheet nopeasti ja kuvat valmiista savusaunasta. `_hehku_terassi`, `_hehku_takaa` ja `_hehku_sisalla`
näyttävät kiukaan tulen klo 23.30: valo jää hirsien sisään, eikä paista terassin raoista eikä nurmelle (V-839).

`tools/testit/aja.sh scene mokkipingis_esc`: pihapingiksen lopetus kesken (F pohjassa, V-345): tila, ohjaus ja HUD palautuvat eikä tuloksen tiloja tule; kuvat pelistä (`kuva_peli.png`) ja pihalta lopetuksen jälkeen. `--odota=9000` antaa pelin seistä ensin N ruutua (lokiin ei saa tulla kvaternionivirheitä).

`tools/testit/aja.sh --kiintea scene pingis_piha [-- --ruutuja=2400 --kello=13 --loppu]`: pihapingisottelu mökin oikealla kentällä kahden tietokoneen välillä: jalat, pallo ja lapa rinteessä, läpimenot, pihan Santun, kävelijän ja kannon mailojen piilotus ja paluu, kameran esteetön näkymä; kuvat vaiheista. Ilman näyttöä vain mittaukset.
`tools/testit/aja.sh tscn tools/testit/mallikuvat.tscn [--malli=puimuri,paalain]`: esinemallit yksinään ([esinemallit.md](esinemallit.md)): kuvat kyljestä, vinosta, takaa ja päältä sekä lähikuvat, ja lokiin koko, kolmiot ja rakennusaika (`MALLI`-rivit). Samalla tavalla kuvataan esineet käsissä: `haulikko_kuvat.tscn` (tähtäys, taitto, lataus), `rantaonki_kuvat.tscn` (vapa, koho ja uistin), `soittajat_kuvat.tscn` (jokainen soittaja ja ote) ja `kiikari_kuvat.tscn` (sormien etäisyys putken pinnasta).
`tools/testit/aja.sh tscn tools/testit/karhotin_ajo.tscn`: karhotin traktorin perässä parkissa, nostettuna, työssä ja työajossa: seisontatuki, kannatinpyörät ja piikit maan pinnasta mitattuna, piikkien nousu karheen kohdalla, roottorien suunnat ja kuvat.
`tools/testit/aja.sh tscn tools/testit/tyokone_ajo.tscn [--kone=aura,aes]`: Kaisuan muut työkoneet samalla tavalla: koneen alin kohta parkissa, nostettuna ja työssä, renkaat maassa, kone irti traktorin takarenkaista, niittopalkin sylinteri, kärryn kuorma ja kippi, ja kuvat kytkennästä. Uusi työkone lisätään `TYOSSA`-taulukkoon.
`tools/testit/aja.sh tscn tools/testit/paalunippu.tscn`: EU-mittauksen paalunippu selässä (`merkkipaalut.gd`): nipun ja köyden etäisyys vartalosta, päästä ja raajoista neljässä animaatiossa ja kahdessa asussa sekä kuvat.
`tools/testit/aja.sh tscn tools/testit/lava_kuvat.tscn [--vain=ulko|sisa|tv]`: Oulujärven lavan rakennus ja pihan kopit (`oulujarven_lava.gd`) ilman karttaa: kuvat valokuvien 2009 suunnista ja jokaisesta sisätilasta, kolmiomäärä ja tanssijoiden paikkojen osumat rakenteisiin. `--vain=tv` kuvaa valssin TV-ryhmän (`tv_ryhma.gd`) ja mittaa, että kädet ovat tangoissa, mikään ei mene toisensa läpi eivätkä puomi, mikki tai ryhmä osu TV-kuvaan. Pelissä: `scene mokkilava` (tanssit) ja `scene mokkivaalalava` (piha ja ajo ovelle).
`tools/testit/aja.sh tscn tools/testit/lava_istujat.tscn`: Vaalan pihan teinit (Minna kivellä) ja lavan pihabileet: istujien takamus kiven tai tukin pinnassa ja kengät maassa mitattuna, ja kuvat.
`tools/testit/aja.sh scene traktori_musiikki` ja `scene vaala_musiikki`: puhelimen ja Walkmanin musiikki kuuluu traktorin ratissa ja Vaalassa (mökin pihalta lähtien, mopolla ja jalan): mittaa musiikin väylän ja muiden väylien voimakkuuden.
`tools/testit/aja.sh tscn tools/testit/kuskit_kuvat.tscn [--vain=puimuri]`: ajettavien koneiden kuski (puimuri, traktori): lantion, jalkapohjien ja rystysten etäisyys istuimen, lattian ja ratin oikeaan pintaan, läpimenot (`Asento.solids`) ja kuvat oikealta, vasemmalta, edestä ja ylhäältä sekä käsistä. Aja aina, kun ajettava kone tai sen ohjaamo muuttuu.

`tools/testit/aja.sh scene pumppu_piha`: mökin rannan pumppu: kehikko, imuletku ja täyttöletku näkyvän hiekan pinnassa (mitattu piirretyistä kolmioista), siivilä vedessä, letku paljun laidan yli, tila kivipelin katsojalle, käynti (tärinä, savu, vesi) ja kuvat. Malli yksinään joka suunnasta: `aja.sh tscn tools/testit/pumppu_kuvat.tscn [--vain=<nimen alku>]`. Santun huolto: `aja.sh scene santtu_pihalla_kuvat -- --vain=pumppu`.

`tools/testit/aja.sh tscn tools/testit/pihapingis_vaiheet.tscn` ja `pihapingis.tscn`: pihapingiksen lyönnit vaiheittain ja kokonainen ottelu näppäimillä; mittaa osuman, luiston, läpimenot ja nykäykset ([pihapingis.md](pihapingis.md)).

Videon kuvanopeus: `AJO_KUVANOPEUS=60` (`aja.sh --video`, oletus 30). Liikkeen sulavuutta arvioidaan 60 ruudulla.

`tools/testit/aja.sh tscn tools/testit/mopo_asento.tscn`: mopon kuljettajan asento jokaisella mopomallilla, kyytiläinen ja turnajaisten ritari (`--osa=pappa|sportti|krossi|kyyti|ritari|ajo` ajaa yhden, `ajo` = pelin mopo suoraan ja kaarteissa; läpimenotarkistus `Asento.solids`, ote kahvoista ja kuvat sivusta, edestä, ylhäältä ja käsistä); polvet ohjataan tankin sivuille (`mopo.gd pose_rider`, entinen V-23).

`tools/testit/aja.sh tscn tools/testit/mopo_kuvat.tscn [--tyyli=pappa]`: mopomallit (pappa, sportti, krossi) joka suunnasta ja mittojen tarkistus (`docs/muoto.md`).
`tools/testit/aja.sh tscn tools/testit/hame_kuvat.tscn`: laskostettu hame (`hame.gd`) käyttäjillään seistessä, kävellessä ja istuessa (`docs/muoto.md`).
`tools/testit/aja.sh tscn tools/testit/ketjumerkit_kuvat.tscn`: ketjujen 90-luvun merkit (`ketjumerkit.gd`) suurina vierekkäin (`docs/kyltit.md`).
`tools/testit/aja.sh tscn tools/testit/autot_kuvat.tscn --jokainen [--auto=saab]`: jokainen ajoneuvo yksin läheltä neljästä suunnasta sekä henkilö- ja pakettiautojen katon ja pilarien kulmat (`_katto`).
`tools/testit/aja.sh tscn tools/testit/junamalli_kuvat.tscn [<kansio>] [--vain=veturi_vino,ravintola]`: Dv12-veturi, sininen vaunu ja ravintolavaunu (`junamalli.gd`) radalla 13 suunnasta pelin valossa, verkkojen laskenta-aika ja kolmiot. Maalaus, saumat, säleiköt ja ikkunat lasketaan varjostimissa (`juna_dv12.gdshader`, `juna_vaunu.gdshader`) mallin mitoista: jos mittaa muuttaa `junamalli.gd`:ssä, muuta se myös varjostimessa (`juna_vaunu.gdshaderinc`), avattavassa ovessa (`vaunun_ovi.gd`, kuvat `--vain=ovi_auki,ovi_sisalta`) ja vaunun sisäkuvassa (`matkakohtaus.gd _vaunun_sisus`, ikkunaväli `IKKUNAVALI`).
`tools/testit/aja.sh tscn tools/testit/lakit_kuvat.tscn [--laji=suikka]`: päähineet (`lakit.gd`) neljässä päässä neljästä suunnasta ja tukan läpitulon tarkistus (`docs/lakit.md`). `--laji=hupi`: Karhu-koppa, Rambo-peruukki ja 12-päkin kypärä samoissa päissä (vain kuvat).
`tools/testit/aja.sh tscn tools/testit/videokamera_kuvat.tscn [--osa=kamera|kasi|mopo]`: videokamera (`videokamera.gd`) yksin, kolmen kuvaajan kädessä ja mopon tangossa; vika, jos käsi on yli 6 mm rungon sisällä tai ranne yli 20 mm irti otteesta.
`tools/testit/aja.sh tscn tools/testit/virkapuku_kuvat.tscn [--vain=nimismies]`: poliisien virkapuku (`virkapuku.gd`) joka suunnasta ja asennossa ja kankaan läpitulon mittaus (`docs/virkapuku.md`).
`tools/testit/aja.sh tscn tools/testit/walkman.tscn`: Walkman ja kasettikotelo (kaikki biisit kasetteina, vaihto, tauko, klikkaukset, kotelon kääntö, mahtuminen sivulle), mix tape (äänitys, soitto peräkkäin, poisto, täysi nauha, tallennus) ja RC-helikopterin malli; `--headless` ilman kuvia. RC-helikopterin lento: `--scene=mokkidrooni` (vanha nimi).
`tools/testit/aja.sh tscn tools/testit/kopterimalli_kuvat.tscn`: RC-helikopterin malli (`kopterimalli.gd`) joka suunnasta ja läheltä, suksien pohja, roottorien vapaa tila ja rakennusaika. Lavalla odottava malli tehdään käynnistyksessä vasta Kaisuan tilan perässä valikon takana (`main.gd _kopterin_malli`).
`tools/testit/aja.sh scene helikopteri_paikka [-- --kohta=x,z]`: RC-helikopterin alustan paikka: vapaa ilmatila ja tasainen maa alustalla, muiden paikkojen vihjeet eivät osu päälle, pingiskentällä ei ole mitään (verkot, törmäykset, nuotio, Santun jalat) ja kanto on sen vieressä, lennätys alkaa heti ensimmäisenä päivänä, ja piha ylhäältä kuvana. `--kohta` kokeilee toista paikkaa siirtämättä alustaa.
`tools/testit/aja.sh tscn tools/testit/toppa_kuvat.tscn [--vain=mies|nainen|poika|tytto|mummo|poliisi]`: toppatakki ja kintaat (`toppatakki.gd`) seistessä, kävellessä, kyykyssä ja vilkuttaessa; vika, jos takki on alle 6 mm ihosta tai verkossa on rikkinäisiä pisteitä (`docs/vaatteet.md`).
`tools/testit/aja.sh tscn tools/testit/pyora_kuvat.tscn`: polkupyörät (`polkupyora.gd`) joka suunnasta ja mittojen tarkistus (`docs/polkupyorat.md`).
`tools/testit/aja.sh tscn tools/testit/vene_kuvat.tscn [--osa=vene|soutu|mitta]`: soutuvene ja kalastuspelin soutaja, läpimenot ja otteet koko vedosta (`docs/soutuvene.md`).
`tools/testit/aja.sh tscn tools/testit/muskelivene_kuvat.tscn [--vain=sivu,potkuri,lapi]`: muskelivene (`muskelivene_malli.gd`) joka suunnasta, mittaristo, potkuri ja pohja, kuski ratin ja kaasun eri asennoissa, läpimenot (`lapi`) sekä rakennusaika ja kolmiot lokiin.
`tools/testit/aja.sh tscn tools/testit/kyyti_kuvat.tscn [--osa=hevonen|tie|esteet|kaato]`: Keisarin kyydin hevonen joka suunnasta ja ravin vaiheissa (`hevonen.gd`), tie kohdittain, purot, kura, niitty ja ranta (`keisarin_maisema.gd`), esteet läheltä ja kiesien kallistuminen ja kaatuminen, ilman pelimaailmaa.
`tools/testit/aja.sh tscn tools/testit/riista_kuvat.tscn [--laji=metso]`: metsästyksen eläimet joka tilassa ja jalkojen korkeus maasta (`docs/riista.md`).

`tools/testit/aja.sh tscn tools/testit/lauteet_peli.tscn [-- --osa=kadet]`: savusaunan lauteiden lankut (`lauteet_game.gd`) ilman koko peliä. Testi perii
laiturin testin (`laituri_peli.gd`) ja vaihtaa paikan: oikea savusauna (`mokki.gd _build_savusauna`) omassa huoneessaan, Santtu ovella. Samat säännöt ja
mittaukset kuin laiturilla, lisäksi saunan sisäkuvat ennen ja jälkeen (`lg_s_a_*`, `lg_s_b_*`) ja läpimenotarkistus (`Asento.solids`) aina, kun
kädet näkyvät. `--osa=kadet`: käsien tarkkuus työkaluissa ja kuvat viidestä suunnasta sekä naulakäden irrotuksen välivaiheet (`lg_k_irti_*`).
`NIVEL_LOKI=1`: testi tulostaa `LG asento <nimi>` … `LG asento loppu` jokaisen mitatun asennon ympärille, joten näiden välissä olevat
NIVELRAJA-rivit kuuluvat pysyvään asentoon ja muut asentojen väliseen siirtymään.
`tools/testit/aja.sh tscn tools/testit/kivet_peli.tscn [-- --osa=mallit|kadet|kattavuus|kalibrointi|lepo]`: kiuaskivien keruu (`kivet_game.gd`) rannalla ilman
koko pihaa. Oletus pelaa pelin läpi: tähtäin valitsee kiven, kivi nousee käteen ja on ruudulla riittävän iso, hyvä kivi sankoon, kelvoton kaivetaan
sangosta ja heitetään järveen, neljäs saman kokoinen ei mahdu, peli valmistuu kolmella isolla ja kolmella pienellä. Jokaisessa pysäytetyssä asennossa
mitataan nivelkorjaukset, käden virhe, käden ihon etäisyys kiven pinnasta (paistettu verkko) ja läpimenot (`Asento.solids`); lisäksi käsi seurataan
ruutu ruudulta asentojen välillä (`KG liike <vaihe>`: ruudut, joissa nivelrajaus osui, ja käden suurin poikkeama, raja 12 mm). `--osa=mallit`: kivilajit,
sanko ja kasa lähikuvina, mitat ja sangon ladonnan päällekkäisyydet. `--osa=kadet`: asennot neljästä suunnasta kuvineen (sivulta, edestä, ylhäältä);
`--haku` hakee avainasennon kulmat. `--osa=kattavuus`: jokainen kivilaji jokaiseen suuntaan, etäisyyteen ja kiertoon. `--osa=kalibrointi`: otteen
kallistus lajeittain. `--osa=lepo`: lepoasennon haku (`LEPO`-rivit: asennot, joista kurotus jokaiseen kohteeseen on korjaukseton). `--osa=kurotukset`: pelin oma kurotus jokaiseen paikkaan (suunta x etäisyys, iso ja pieni kivi; kahdesti: heiton ja sankoon
laskun jälkeen), rivit `KU ...` ja huonoista ruuduista `KG liike OHI ...`. `--osa=video`: peli alusta loppuun ilman
pysäytyksiä videota varten (`aja.sh --video --ei-kuvia tscn tools/testit/kivet_peli.tscn -- --osa=video`; sama `kiuas_peli.tscn`:llä).
`tools/testit/aja.sh tscn tools/testit/kiuas_peli.tscn [-- --osa=malli|kadet|lepo]`: kiuaskivien vaihto (`kiuas_game.gd`) oikeassa savusaunassa omassa
huoneessaan (testi perii rannan testin). Oletus pelaa pelin läpi säännöt tarkistaen: alimmaista ei saa ensin, uutta ei vanhan päälle, pieni ei mene ison
paikalle eikä tuettomaan paikkaan, iso ei pienen paikalle, kivi takaisin lauteelle, murska mahtuu sankoon, ladottujen kivien raot tukikiviin, `valmis`
ja saunan omien kivien piilotus pelin ajaksi; samat käden mittaukset ja liikkeen seuranta kuin rannalla. `--osa=malli`: kiuas kolmessa tilassa
(rapautuneet, kesken, uudet) joka suunnasta, ladonta 37 järjestyksessä (päällekkäisyys ja raot oikeista verkoista) ja kivet lauteella.
`tools/testit/aja.sh tscn tools/testit/ovi_peli.tscn [-- --osa=malli|rkadet|okadet|rvirheet|ovirheet|rpelaa|opelaa|rvideo|ovideo|rote|oote]`:
savusaunan räppänä (r) ja ovi (o). `malli` kuvaa luukun, oven ja työkalut, `kadet` mittaa otteet ja läpimenot jokaisessa
vaiheessa, `virheet` tekee väärin (ohi tiputettu öljy, vastatahti, yli lyöty kiila, väkisin kiristetty ruuvi, kesken jättö),
`pelaa` pelaa loppuun kuvien kanssa ja `video` ilman kuvia. `ote` hakee otteen: `--ote=vasara|kannu|vedin|keppi` tai
`--ote=vasara|raikka|vedin`, lisäksi `--vino=0.4` ja `--silma=x,y,z`. Pelit pelaa `tools/testit/ovi_auto.gd`.

`tools/testit/aja.sh tscn tools/testit/pa_peli.tscn [-- --osa=malli|tupa|hae|lepo|peli|viat|kesken|yksin|matka|mahtuu|vaiheet|lepohaku|kytkimet]`: Santun PA-laitteet
(`pa_game.gd`). `malli` kuvaa laitteet, `tupa` tarkistaa, etteivät johdot kulje kappaleiden läpi, ja `peli` pelaa voittoon asti (`--kuvat=0` ilman
kuvia). `viat` tekee väärin (väärä liitin, irrotus, paukahdus, kierto, häviö), `kesken` lopettaa kesken ja jatkaa samoista johdoista, ja `yksin`
pelaa ilman Santtua. `matka` mittaa joka ruudussa, että käsi pitää pistokkeesta kiinni laitteelta toiselle siirtyessä. Jokaisesta otteesta mitataan, että käsi yltää pistokkeeseen eikä mene paneelin läpi (rivit `käsi yltää eikä mene läpi`), ja sama koko liikkeestä,
kun käsi on alle 8,5 cm:n päässä liittimestä (`käsi ei mene läpi koko liikkeen aikana`). Liike askelletaan tasan 60 kertaa sekunnissa, joten tulos ei
riipu koneen nopeudesta; `--jalki=<liitin>` tulostaa liikkeen askel kerrallaan ja kuvaa irrotuksen. `vaiheet` käy joka liittimen läpi hengitysanimaation
16 vaiheessa koko tuloreitillä: aja se, kun otetta (`OTTEET`) tai pään asentoa muutetaan. Se myös vertaa ehdokkaita
(`--portit=puh_out "--otteet=1/0.0/0.6,-0.8,0.2;..."`: kierto 1/24, kallistus, kyynärpään suunta). Haku ei tunne luonnollista asentoa: katso ote kuvasta.
`mahtuu` hakee otteen (`--ryhma="poyta xlr" --kall=0.3,0.7`) ja `lepohaku` kannetun pistokkeen paikan. `aja.sh scene mokkipa` avaa pelin oikeasta mökistä. Se tarkistaa myös, ettei Santun häätö tai sammuminen vaihda kuvaa kesken kytkennän. Osat voi ajaa rinnakkain omissa `AJO_KANSIO`- ja `TMPDIR`-kansioissaan.

`tools/testit/aja.sh tscn tools/testit/terva_peli.tscn [-- --osa=malli|kadet|virheet|seina|video|maa|ote|kastohaku|kastopolku|sankohaku|vedot|alue]`: savusaunan
tervaus (`terva_game.gd`) oikean saunan seinällä omassa huoneessaan. Oletus ajaa osat `virheet` (kuorma, yksi rauhallinen veto peittää, paikallaan
seisova valuu, valuma pyyhitään auki, hutaisu roiskuu, kuiva harja ei jätä mitään) ja `seina` (koko seinä loppuun, noin minuutti); osat voi ajaa
rinnakkain omissa `AJO_KANSIO`- ja `TMPDIR`-kansioissaan. Molemmissa käsiä seurataan joka ruudussa (rivit `KG liike`): vedossa käsi saa olla enintään
15 mm halutusta, ilmassa ja kastossa yli 30 mm alle 3 % ruuduista (harja pysyy silloin kädessä). `--osa=kadet`: seinän kulmat, keskikohta ja kasto
kolmessa kohdassa neljästä suunnasta, läpimenot ja nivelrajat (`NIVEL_LOKI=1`). `--osa=malli`: seinä paljaana ja tervattuna, välineet läheltä ja kartan
tallennus. Haut (rivit `HAE`): `ote` (harjan ote), `sankohaku` (sangon ote) ja `kastohaku` (kaston asento satunnaishaulla; aja eri siemenillä
`--siemen=N` rinnakkain); `kastopolku` mittaa kaston pienin askelin kuudesta katseesta, `alue` oikean käden virheen seinän koko alueella ja `vedot`
nopeat vedot ristiin seinän poikki.
`tools/testit/aja.sh tscn tools/testit/laituri_peli.tscn`: laiturin korjaus (`laituri_game.gd`) ilman koko peliä, noin minuutti: vääntö, uusi
lauta, magneetti, napautus, peukalo, täydet iskut, pelkkä naputtelu, vino naula, puuska ja lyöntipinnan osuma kantaan; 12 kuvaa. Rivit `LG OK`.
Osa `--osa=kadet` (n. 40 s) mittaa pelaajan hahmon otteet naulasta, vasarasta ja sorkkaraudasta (siirtymä alle 3 mm, kierto alle 5°, sormenpäiden
rako naulaan alle 2 mm, käsi ei laudan sisällä) ja kuvaa ne viidestä suunnasta (`lg_k_*`).

`tools/testit/aja.sh tscn tools/testit/halkopino_kuvat.tscn`: halkopinon kuvat (`halkopino.gd`) edestä, läheltä, päädystä ja ylhäältä sekä
Santun kasvava pino ja pihan pinon aloitettu osa 0, 5, 20, 30 ja 50 halolla. Tuohi, kaarna ja puun syyt tulevat kuvista
yhdellä materiaalilla (`Halkopino.aine`, `shaders/halko.gdshader`), ja kuoren puoli on kaareva. Sylissä kannettavat: `kanto_kuvat.tscn --vain=halot`.

`tools/testit/aja.sh tscn tools/testit/kajaanin_kujat.tscn`: Kajaanin kujat ja Seurahuoneen julkisivu (`kajaani_kujat.gd`) ilman muuta
kaupunkia (n. 2 min): kävely kummankin kujan läpi molempiin suuntiin, Club 96:n ovelle ja ylemmälle terassille, istujien läpimenot ja
13 kuvaa. Samat kävelyt talojen seinien kanssa koko kaupungissa: `kajaani_kuvat.tscn --vrt=<json> --kujat`. Talon läpi kulkeva aukko
tehdään tauluun `Kujat.AUKOT` (akseli, leveys, yläreuna): seinät, ikkunat, näyteikkunat, ovi ja A-telineet väistävät sen.

`tools/testit/aja.sh tscn tools/testit/ote.tscn`: sylinteriote (`scripts/ote.gd`, [ote.md](ote.md)): kolme hahmoa pitävät tölkkiä ja pulloa; sormien, peukalon, kämmenen ja tenarin rako esineeseen (OTE-rivit), lähikuvat käsistä ja pysty-otteen kallistus kyynärpään kanssa ja ilman.
`tools/testit/aja.sh tscn tools/testit/ote_varret.tscn [--sateet=12.5,16] [--mallit=vanha,sivuava] [--hahmot=mies,nainen]`: otteet ohuista
varsista (ratti, kahva, maila): sormien jaosten raot varteen (VARSI-rivit) ja lähikuvat kämmenen ja rystysten puolelta.

`tools/testit/aja.sh tscn tools/testit/ohjakset_kuvat.tscn`: Keisarin kyydin ajajan kädet ohjaksilla ilman pelimaailmaa (OHJAS-rivit:
kulkeeko ohjas nyrkin läpi levossa ja vedettäessä). `mummo_kuvat.tscn -- --vain=kahvat`: rollaattorimummon kädet kahvoilla.
`LAPIMENOT_LOKI=1` kertoo, mikä vartalon osa siirtää kättä kohteesta (`scripts/lapimenot.gd`).

`tools/testit/aja.sh tscn tools/testit/juomat_kuvat.tscn`, `juomalasit_kuvat.tscn`, `juomat_paikat.tscn` ja `juomat_pelit.tscn` (`--vain=` rajaa):
pullot, tölkit ja juomalasit läheltä, paikoillaan baareissa, kaupoissa, kohtauksissa ja käsissä sekä minipeleissä ([juomat.md](juomat.md)).
`juomat_paikat --vain=autotalli` ja `--vain=arto` mittaavat myös, menevätkö autotallissa polvistuvan pää, kädet ja jalat autoon tai lattiaan.

`tools/testit/aja.sh tscn tools/testit/sisatilat_kuvat.tscn [--vain=apteekki,asema] [--lahi]`: jokainen sisätila samoista kulmista (ylhäältä,
pelikamerasta ja silmän korkeudelta), osien määrä ja rakennusaika ([sisatilat.md](sisatilat.md)).

`tools/testit/aja.sh tscn tools/testit/ilmeet.tscn [--hahmot=santtu,sinikka] [--iso=nauru,tuska]`: kasvojen ilmeet (`scripts/ilmeet.gd`,
[ilmeet.md](ilmeet.md)): koontikuvat kahdeksasta ilmeestä edestä, vinosta ja sivulta sekä jokainen kanava yksin; tarkistaa, että
jokainen kanava liikuttaa kasvoja ja että ilmeet palaavat, kun rungon verkko vaihdetaan. `--video ... --esitys` tekee videon
räpytyksestä, ilmeiden vaihdosta ja puheesta.
`tools/testit/aja.sh --ei-kuvia tscn tools/testit/asun_vaihto.tscn [-- --vartalot=f_strippari,m_norm]`: hahmon asun vaihto paikallaan (`character.gd restyle`) kengistä paljaisiin
jalkoihin ja takaisin: hahmolla on vaihdon jälkeen animaatio, vartalo ja oikea kenkäverkko. POHJA-rivit: paljas jalka on
jokaisella vartalotyypillä yhtä lähellä lattiaa kuin lenkkari (`mpfb_rig.gd PALJAS_DROP`).
`tools/testit/aja.sh tscn tools/testit/korvakoru_kuvat.tscn`: korvakorut (`scripts/korvakoru.gd`) roikkuvat levossa suoraan alas,
heilahtavat juostessa ja käännöksissä, asettuvat ja jättävät raon kaulaan (KORU-rivit ja lähikuvat).
`tools/testit/aja.sh tscn tools/testit/ilmeet_peli.tscn`: ilmeiden kytkentä peliin (päähahmojen kasvot avaimesta `kuka`, puhuja
kuplasta, keskusteluikkunasta ja ääniryhmästä, sävy repliikistä, ääni, laulu, osuma-animaatio, `restyle`), PELI-rivit ja
lähikuvat. `tools/testit/aja.sh scene ilmeet_peli`: sama oikeassa pelissä mökin pihalla (Santun kupla ja keskusteluikkuna,
pelaajan repliikki), ILMEPELI-rivit, kuvat `_1_kupla_peli`, `_1_kupla_lahi`, `_2_ikkuna_peli`, `_2_ikkuna_lahi`, `_3_pelaaja_lahi`.
`tools/testit/aja.sh tscn tools/testit/ilmeet_hahmot.tscn`: sivuhahmojen kasvot (49 hahmoa pelin omista ulkonäöistä:
kasvot avaimesta `kuka`, tunnus, muotoavaimet, hampaat), HAHMO-rivit ja lähikuvien koonnit `koonti_1.png` ja `koonti_2.png`.

`tools/testit/aja.sh tscn tools/testit/nilkka_kuvat.tscn [--ilman]`: paljas sääri jatkuu sukan sisään ilman rakoa kahdeksalla hahmolla
(mummot, shortsit) seistessä ja kävellessä; NILKKA-rivit kertovat raon pikseleinä.

`tools/testit/aja.sh --kiintea tscn tools/testit/sulkeisasennot.tscn [--vain=hoikka]`: sulkeisjärjestyksen asennot ja liikkeet
(`scripts/sulkeis.gd`, [sulkeisjarjestys.md](sulkeisjarjestys.md)) kolmella vartalolla (hoikka, pelaaja, portin vartiomies): asento, lepo, käännökset, lähtöaskel,
tahtimarssi ja pysähdys mitataan verkon pinnasta (kantojen väli, pohjat maassa, nyrkin rako reiteen, peukalo, käsien
ääriasennot, luisto, läpimenot) ja kuvataan edestä, sivulta, takaa ja ylhäältä sekä lähikuvina. `SULKEIS_LOKI=1` tulostaa
sovituksen mitat. Aja `--kiintea`-valinnalla: liikkeen mittaukset (lähtöaskel, luisto) otetaan tietyllä ruudulla, ja
kuormitetulla koneella pitkä ruutu siirtää mittauksen askeleen ohi (vääriä TESTI VIKA -rivejä).
`sulkeisliikkeet.tscn [--vain=hoikka] [--osat=tlspmja]` mittaa samoilla vartaloilla eleet (tervehdys, rukous, lakki), sivuaskeleen,
puolet askeleet, polun, tahtijuoksun ja aseotteet, ja `sulkeisosasto.tscn [--osa=opkjl]` kahdeksan sotilaan osaston (ojennus,
muodot, kaarto, juoksu, poistuminen). Osat ovat toisistaan riippumattomia: aja ne omina ajoinaan, niin tulos tulee nopeammin.

`tools/testit/aja.sh tscn tools/testit/nivelet.tscn`: nivelrajat (`scripts/nivelet.gd`, [nivelet.md](nivelet.md)): kaikkien animaatioiden nivelkulmat kolmella hahmolla (NIVEL, NIVELYLI) ja mahdottomat asennot ennen ja jälkeen rajauksen (TAPAUS-rivit, kuvat `nivelet_*`). `NIVEL_LOKI=1` missä tahansa ajossa tulostaa rajaukset (NIVELRAJA).

`tools/testit/aja.sh tscn tools/testit/rannekello.tscn`: pelaajan rannekello ja rannekoru (`scripts/rannekello.gd`, [rannekello.md](rannekello.md)): lähikuvat kellosta neljältä sivulta ja kaukaa alasti ja verryttelyasussa, seisten ja istuen (`rannekello_<hahmo>_<animaatio>_<suunta>`), rannekoru (`rannekoru_*`) ja ranteen säteet (RANNEKELLO-rivit).

`tools/testit/aja.sh tscn tools/testit/patsaat_kuvat.tscn [--patsas=laskumies|kajaani] [--patsaat=leino,brahe,…]`: patsaat ja muistomerkit läheltä ilman pelimaailmaa (`--patsaat=` kuvaa luetellut Kajaanin teokset, nimet `assets/kajaani/patsaat/`): Vaalan Laskumies (`vaala_patsaat.gd`; läpimenotarkistus ja otteen rako melan varteen, rivit `PATSAS` ja `OTE`, myös kuva Wikipedian kuvan suunnasta) ja Kajaanin teokset (`kajaani_patsaat.gd`). Pronssi: `Looks.pronssiksi` (iho, silmät, vaatteet ja tukka yhtä metallia).

Kajaanin patsaat ovat valmiita verkkoja (`assets/kajaani/patsaat/<nimi>.res`), jotka veistetään työkalulla: `tools/testit/aja.sh tscn tools/patsaat/veista.tscn [--vain=leino] [--tallenna]`. Se laittaa pelin hahmon asentoon (IK), ottaa kasvot, kädet ja kengät sen verkosta ja laskee vaatteet, hiukset, hatut ja esineet vartalon ympärille (`vaate.gd`); kivet, laatat ja reliefit tekee `muistomerkit.gd`. Ilman `--tallenna`-valitsinta se vain kuvaa. Pinnat: `pronssi.gdshader`, `graniitti.gdshader` ja `noppakivi.gdshader`. Pelissä ei tarvita hahmoa, luurankoa eikä laskentaa.

`tools/testit/aja.sh scene katuvalot --nopea [--vain=vaala|kajaani]`: katuvalot kellon mukaan (`scripts/katuvalot.gd`): kuva Vaalantieltä ja Kauppakadulta viitenä kellonaikana, valot palavat vain auringon ollessa alle 9° ja sammuvat yögolfin oman valon ajaksi. Hehku on jokaisessa valaisimessa, mutta oikeita valoja on kuusi, ja ne siirtyvät kameran lähimpiin valaisimiin.

`godot --path . --rendering-method gl_compatibility tools/testit/iho_opengl.tscn -- <kansio>`: iho, verkkarit, pisamat ja avoin suu
OpenGL-piirrolla, jota selainversio käyttää (ajetaan aina, kun hahmojen varjostimiin tai verkon kanaviin kosketaan; muut testit
piirtävät Vulkanilla eivätkä näe eroa). OpenGL lukee kanavista `CUSTOM0–3` oikein vain liukulukumuodot (`R_FLOAT`–`RGBA_FLOAT`):
tavumuodosta (`RGBA8_UNORM`) saa vain r:n, puolitarkasta (`RGBA_HALF`) vain x:n ja y:n, ja puuttuva alfa on 1 (Vulkanilla 0).

**Värit varjostimessa:** Vulkan ottaa `ALBEDO`n ja `EMISSION`in lineaarisina, OpenGL (selain) sRGB:nä. `source_color`-uniformit ja
`vertex_color_is_srgb` muuntuvat itsestään. Varjostimessa laskettu tai pisteväristä luettu väri muunnetaan itse, mutta vain Vulkanilla:
`ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));`. Pelkkä `pow` tekee pinnasta selaimessa lähes mustan (arvo 84 näkyi arvona 25).
3D-varjostimen `blend_mul` ei kelpaa OpenGL:llä: kerrottu pinta tummuu lähes mustaksi. Tee sille oma haara (`#if CURRENT_RENDERER ==
RENDERER_COMPATIBILITY`, esim. `shaders/seinamaalaus.gdshader`: kuvan tummin kanava alfaan). Varjostava aurinko lisätään OpenGL:llä sRGB-arvona
taivaan valon päälle, joten oman lavastuksen aurinko tarvitsee siellä pienemmän voiman (esim. `rk_ammunta_game.gd _build_world`).
Uuden varjostimen huone kuvataan myös OpenGL:llä: `godot --path . --rendering-method gl_compatibility --rendering-driver opengl3 --fixed-fps 60
tools/testit/sisatilat_kuvat.tscn -- <kansio> --vain=<huone>`.

**Kapeat raot ja saumat pinnan kuviona:** muutaman millin rako tai porras lautojen välissä on jo muutaman metrin päästä alle kuvapisteen ja
piirtyy katkoviivana, varsinkin OpenGL:llä, jossa ei ole reunanpehmennystä. Raon värin vaihto tai madallus ei auta. Tee seinästä yksi pinta ja
laske varjostimessa, kuinka suuren osan kuvapisteestä rako peittää (`fwidth`): `shaders/lautaseina.gdshader` (pystylaudat ja kattohuovan
kaistat, käyttö `torikioski.gd`), saumat myös `kyltti.gdshader`.

**Savu, höyry ja pöly:** `tupru.gd pue(hiukkaset, halkaisija, väri)`, ei läpikuultavia palloja. Täplä on pehmeä ja saa valon ympäristöstä (yöllä tumma), ja se
häipyy maan ja seinän pinnassa. Puunsavu on harmaata (noin 0,46): vaaleampi palaa auringossa valkoiseksi. Koneiden pakokaasu, pöly, ruumenet ja
jyväsuihku: `kaisua_ajoneuvo.gd _pilvi`. Pölyn on oltava maata vaaleampaa, muuten se ei erotu pellosta. Yksittäinen kivi tehdään `B.kivi`:llä.

**Hiukkaset:** `BILLBOARD_PARTICLES`-materiaaliin aina myös `billboard_keep_scale = true`. Ilman sitä `scale_amount_*` ja kokokäyrä
eivät vaikuta, ja vielä syntymättömät hiukkaset (koko 0, väri musta) piirtyvät efektin alussa täysikokoisina alkupisteeseen (V-908).
Savun ja sumun täplä: `scripts/tupru.gd`. Kuvaa efekti sekä 1–2 s alusta että yhden hiukkasen eliniän jälkeen.

`tools/testit/aja.sh tscn tools/testit/kankaat_kuvat.tscn [--vain=tuulipuku|raita|flanelli|kaulus]`: kankaan kuosi seisten, istuen, kyykyssä ja kävellen (raidat ja ruudut pysyvät samassa kohdassa kangasta, `scripts/kangas_lepo.gd`) ja pikeen kauluksen raidat läheltä.

`tools/testit/aja.sh tscn tools/testit/vaatteet_kuvat.tscn [--osa=0/4] [--vain=arto,pelaaja] [--rajaus=jalat|yla] [--anim=Walk --hetki=0.3] [--suunta=0,90,180]`: 80 hahmon vaatteet edestä ja takaa sekä VAATE-rivit (malli, kenkä). Vaate, joka jää piirtymättä, on vika (`docs/vaatteet.md`).

`tools/testit/aja.sh tscn tools/testit/baaripelit_kuvat.tscn`: baarien jukeboksi, pajatso ja hedelmäpeli (`baaripelit.gd`, `pajatso_kone.gd`, `potti_kone.gd`) joka suunnasta, rajat seinään ja lattiaan sekä törmäyslaatikko (`docs/muoto.md`).

`tools/testit/aja.sh tscn tools/testit/lapimenot.tscn`: kehon omat läpimenot (`scripts/lapimenot.gd`, [lapimenot.md](lapimenot.md)): kaikki animaatiot neljällä saunahahmolla, läpimenot ennen korjausta ja sen jälkeen (LAPIMENO-rivit, yhteenveto yli 10 mm:n jäänteistä), korjauksen hinta istuessa ja seistessä sekä kuvat kuudesta pahimmasta ennen ja jälkeen (`lapimeno_<n>_ennen/_jalkeen`). `LAPIMENOT_LOKI=1` missä tahansa ajossa tulostaa korjaukset, `LAPIMENOT_POIS=1` ohittaa ne.

`tools/testit/aja.sh tscn tools/testit/hyllynta.tscn`: rintojen hyllyntä ([hyllynta.md](hyllynta.md)): tanssija, Sinikka ja
vertailuhahmo (`bust` 1,0) pareittain, toisella vanha yhteinen jousi ja toisella koon mukaiset jouset kummallekin rinnalle.
Liikkeet seisonta, ravistus (shimmy), ravistuksen loppu, kävely, hölkkä ja juoksu askelletaan käsin (1/60 s), joten luvut
toistuvat. `HY`-rivit: suurin siirto akseleittain ennen ja jälkeen, näkyvä liike maailmassa, rintojen keskinäinen ero ja
vaimenemisaika; radat `rata_<hahmo>_<liike>.csv` jousen arvojen sovitukseen (`tools/testit/hyllynta_sovitus.py`). Kuvat
tanssijasta liikkeiden ääriasennoista; `--video` tallentaa vertailun rinnakkain (ennen ja jälkeen).

`tools/testit/aja.sh tscn tools/testit/vanhat.tscn [--osa=1|2|3] [--kavely] [--ennen]`: vanhat hahmot ([vanhat.md](vanhat.md)): kasvot, tukka,
kaulus, ryhti ja kävely.

`tools/testit/aja.sh tscn tools/testit/liiketyyli.tscn`: liiketyyli (`scripts/liiketyyli.gd`, [liiketyyli.md](liiketyyli.md)): sama hahmo
vierekkäin ilman tyyliä ja tyylillä (tanssija, Sinikka, Helena, Minttu ja Katja täydellä painolla, mies vain mittauksena). LT-rivit: raide, lantion
siirto, kallistus ja kierto, hartioiden vastaliike, pään vakaus, tukijalan liukuma, jalkapohjan korkeus, nivelrajaukset,
käsien väli vartaloon oikeasta verkosta ja siirtymien nopeudet. Kuvat `<hahmo>_kavely_<vaihe>_<suunta>` ja
`<hahmo>_seisonta_<tila>_<suunta>` (`LT_KUVAT=<hahmo>`: vain yhden kuvat); `--video` tekee vertailuvideon. `LT_LAPI=1`: kehon
omat läpimenot ilman korjausta ja `Lapimenot`-mallin vertailu oikeaan verkkoon (`lapi-malli`, `lapi-sovitus`). `TYYLI_POIS=1`
ottaa tyylit pois kaikilta missä tahansa ajossa (vertailu ilman tyyliä), `TYYLI_LOKI=1` näyttää, missä tyyli menee päälle.

`tools/testit/aja.sh tscn tools/testit/hahmotarkistus.tscn`: yhden hahmon tarkistus (`HT_HAHMO=minttu|katja|sinikka|sinikka_hattu|sinikka_bikini|helena|helena_bikini|tanssija|glam_mies|minttu_pyyhe`,
oletus Minttu; `minttu_pyyhe` = rasvanapin hallin look pyyhkeessä, `glam_mies` = miesrunko olkihatussa ja korvakoruissa): kuvat kahdeksasta suunnasta (`ht_ymp_<n>`), lähikuvat päästä, rinnasta, lantiosta, jaloista ja mekon halkiosta
(`ht_paa_*`, `ht_rinta_*`, `ht_lantio_*`, `ht_jalat_*`, `ht_jalka_<v|o>_*`, `ht_halkio_*`), asennot (kävelyn neljä vaihetta, istuu,
kyykky, tanssi, juoksu, liiketyylin seisonta ja kävely: `ht_asento_<asento>_<suunta>`) ja mitat paistetusta verkosta (pituus, rinta,
vyötärö, lantio; HT-rivit). Mekon tarkistus kahdella tavalla: (1) säteet näkyvän ihon pisteistä kankaan ruutuihin (`HT asu`:
läpimenot ja syvin kohta lepopaikkoineen), (2) vuoto kuvasta: mekon alle kuuluva iho hohtaa magentana (`mpfb_skin.gdshader
peitto_debug`), ja yli 6 magentaa pikseliä on vika (`HT VIKA`). `HT_OSAT=ymp,lahi,asennot,mitat` rajaa osat,
`HT_RUNGOT=f_norm,f_bust,f_sinikka` tekee vartalovertailun (sama look eri rungoilla, mitat rinnakkain), `HT_KAMPAUS=<tyyli>`
vaihtaa kampauksen (`kampaus.gd TYYLIT`), `HT_HIUS=<hair>` hiusmallin ja `HT_KIHARAT=0` jättää tukan kokonaan pois (korvat ja korvakorut näkyviin), `KORVA_LOKI=1` tulostaa
korvanlehden mittauksen ja korvakorun varan eri kulmilla, `HT_ASU_LOKI=1` tulostaa läpimenojen pisteet, `MEKKO_LOKI=1` mekon rivien
leveydet, `MEKKO_VARIT=1` värjää halkion reunat ja `SANDAALI_LOKI=1` tulostaa sandaalin pohjan mitat. `SANDAALI_POIS=1` antaa missä tahansa
ajossa sandaalihahmoille lenkkarit kuten ennen (vertailuajo).

`tools/testit/aja.sh tscn tools/testit/saunaasu.tscn`: saunan asu (pelaaja, Santtu, Helena ja Quaterniuksen mies): näkyvät
verkot (ASU-rivit, vika jos housut, paita tai kengät näkyvät), kuvat edestä, sivulta, takaa ja istuen sekä lähikuvat
karvoituksesta ja Helenan häpystä. `tools/testit/aja.sh tscn tools/testit/hapy.tscn [f_tyyppi]`: naisen häpy lähikuvina
edestä, viistosti, alhaalta ja istuen, osa myös magentana ja yksinään (rajat ja keskiviiva näkyviin).
`tools/testit/aja.sh tscn tools/testit/jalat.tscn`: paljaat jalkaterät neljällä hahmolla (tyypit ja ihonsävyt) edestä,
sivulta, ylhäältä, takaa ja läheltä sekä sauma magentana.
`tools/testit/aja.sh tscn tools/testit/saunahuone_kuvat.tscn`: löylykisan huone ilman hahmoja (yhdeksän kuvaa samoista kulmista) ja
hahmojen läpimenot huoneen osiin alussa, löylynheitossa ja paossa (LAPIMENOT-rivit).

`tools/testit/aja.sh tscn tools/testit/loyly_kuvat.tscn`: löylykisa (kaikki alasti
istuinpyyhkeillä, pako: pyyhe jää lauteelle), ASU-rivit. Sisäsaunan testi Helenan kanssa: `SISASAUNA_VIERAS=helena`.
`tools/testit/aja.sh tscn tools/testit/klonkku_kuvat.tscn`: klonkku (`klonkku_game.gd`): yleiskuva, pelikamera, poikien
asennot, pussit lähikuvina edestä ja sivulta (myös magentana), soitto, väärä pallo ja loppu. SUKU-rivit (nivelet
huoneessa), RAAJAT (istujien sääret ja pelaajan kädet ylälauteen laudoissa, paistettu verkko), KAMERA, NUPPI ja RUUTU
(kulkusen koko ruudulla). TESTI VIKA, jos näkyvä rako (rakennetut laudat `_slats`) ei ole sama kuin fysiikan rako (`GAP`),
nivel tai raaja on laudan sisällä, pussi ei roiku raosta, penis putoaa raosta tai leijuu laudan ohi (etureunan yli
sallitaan 4 cm), isku ei liikuta pussia tai automaatti ei osu. Fysiikka: `Character.gen_reunat` (raon reunat tasoina),
`gen_reunat_penis = false` (vain pussi roikkuu raosta) ja `gen_isku`. `VIDEO=1 aja.sh --video tscn ...`: koko peli
automaatilla, lopuksi tarkistus, että pussit roikkuvat yhä raosta.

`tools/testit/aja.sh scene sisasauna` (`tools/testit/sisasauna.gd`): mökin sisäsaunan löylyt Santun kanssa (istuimilla
pefletit, `cutscene.gd _pefletti`, PEFLETTI-rivit): kuvat sisääntulosta, ojennuksesta, istumisesta, hörpystä ja sen jälkeen sekä käsien suurennokset; OTE-rivit (sylinteriote, tölkin kallistus) ja HORPPY (tölkin suu suulla, enintään 4 cm). LAPIMENO-rivit kertovat kuvittain hahmojen raajojen läpimenot korjauksen jälkeen (`ei` = ei läpimenoja); vertailu ilman korjausta `LAPIMENOT_POIS=1`. Humala nollataan (humala_fx), ja välianimaatio pysäytetään kuvan ajaksi (hidas ohjelmistopiirto).

`tools/testit/aja.sh scene kiuaskivet`: savusaunan korjauksen kiuaskivikasa Paapelin rannassa (`mokki.gd KIVI_LOCAL`): kuvat silmän korkeudelta 12 m (metsästä ja rantaa pitkin), 6 m ja 2 m päästä sekä lähikuva; tulostaa kasan ja maan korkeuden (KIUASKIVET).

`tools/testit/aja.sh scene maisema [-- --nopea --vain=piha,metsa,puu,ranta,tie,nurmi,mokki --klo=<tunti>]`: Paapelin pihan, metsän ja mökin
kuvat pelaajan korkeudelta sekä piirtokutsujen ja kolmioiden määrä (MAISEMA-rivit). Aja sekä työpöydän piirrolla että valitsimilla
`--rendering-method gl_compatibility --rendering-driver opengl3` (selain): värit ja läpinäkyvyys voivat erota.

`tools/testit/aja.sh tscn tools/testit/mokki_ulko_kuvat.tscn [-- --vain=etu,lansi,taka,katto,kuisti,ikkuna,raystas,portaat]`: Paapelin mökki
ulkoa ilman karttaa. Ulkokuori (`scripts/mokki_ulko.gd`) on yksi verkko ja yksi materiaali (`shaders/rakennus.gdshader`): lauta, betoni ja pelti
valitaan pistetiedolla (UV2.y), joten uusi osa ei lisää piirtokutsuja. Lasit, kahvat, kyltti ja törmäykset ovat `mokki.gd _build_cottage`:ssa.

`tools/testit/aja.sh tscn tools/testit/mokki_sisa_kuvat.tscn`: Paapelin mökin sisätila (`mokki_interior.gd`) yksinään ilman
karttaa: pelikamerat (`peli_*`), ylhäältä, keittiö, pöytä, sohvat, televisio, takka, makuuhuone, pesuhuone, sauna, kiuas ja
wc; lopuksi päälle kytketyt tilat (televisio, takkatuli, tiskit) ja ikkunanäkymät ulkoa (`ikkuna_*`, `portal_extras`
näkyvissä, ikkunaseinän kerros pois) sekä katto ulkoa. Tulostaa rakennusajan ja verkkojen määrän (`MOKKI_SISA`) ja
tarkistaa, pääseekö kävelijän kapseli (säde 0,3) ovilta tulvatäytöllä jokaiseen toimintopisteeseen ja valitseeko piste
vihjeen jostain ruudusta (`SAAVUTETTAVUUS`; vika `TESTI VIKA`, esteet listataan). Huom: testikohtauksen valossa katto näyttää
oliivinsävyiseltä; pelissä (`paapeli_viat` `_8b`) se on vaalea.

`tools/testit/aja.sh scene paapeli_viat`: Paapelin pihan viat ja tikkakisan kaljat: kuistin pöytä (`_1_poyta`), kuistin
ikkuna loven nurkan vieressä (`_1b_ikkuna`), ikkunoista näkyvä sisätila (`_8a`–`_8d`: kuisti, lähikuva, makuuhuoneen
ikkuna takaa, lasiovi; tulostaa portaalien tilan), mökin sokkeli
maahan asti lännestä, idästä ja takaa (`_2`–`_4`), mökkitikka- ja tikkataulu 2,5–13 m päästä (`_5_taulu<0|1>_<k>`,
välkyntä näkyisi renkaissa), kalja kuvassa (`_6_kalja`) ja horjahdus (`_7_horjahdus`). Heittää mökkitikan loppuun ja
tulostaa kaljat ja humalan (`TESTI VIKA`, jos kaljoja ei ole kuusi). Huom: humala tallentuu testien yhteiseen tallennukseen,
joten toinen ajo alkaa humalassa.

`tools/testit/aja.sh scene kanni`: kova humala (`docs/tilat.md`): kävely 12 s humalassa 0,6 / 0,85 / 0,97 (horjahdukset,
kaatumiset, juoksun huippu), ylihumalan varoitus, sammuminen illalla (päivä vaihtuu) ja mopon `_drunk_inputs` (kaasun
viive, silmien räpsähdys). `scene korkkikansio`: kaikki korkit kansioon, Korkit-välilehti ja suurennukset.
`aja.sh --headless tscn tools/testit/vene_humala.tscn`: muskeliveneen ohjaus humalassa viidellä tasolla, ilman ohjausta ja suuntaa
korjaavalla kuskilla (suunnan heitto, nykäykset, eteneminen).

`aja.sh --kiintea tscn tools/testit/kipina_peli.tscn`: kipinävuoron vahdin kädet (`kipina_vahti.gd`): tikku, pilke, halko, kansi,
venttiili ja jono; mittaa, että käsi on kosketuksissa paikallaan (alle 12 mm), ei hyppää eikä mene kaminan sisään. Aja ikkunassa: `--headless` antaa vääriä "käsi ei hyppää" -vikoja. Osat:
`--osa=lapi` (läpimenot), `--osa=loppu` (lopetus kesken ja palanut teltta), `--osa=ruudut` (varoitus ja puhekupla eri ruutukooilla),
`--osa=vuoro --tapa=huolellinen|torkku|hosuja` (koko vuoro näppäimillä; nopeammin `AJO_KIINTEA_FPS=20`), `--jalki=halko_r` (yhden
käden kulku ruutu ruudulta) ja asentojen hakuun `--osa=haku|reitti|polvi`.
`aja.sh scene korkkilapsy` (`tools/testit/korkkilapsy.gd`): korkkiläpsy Vaalan lavan pihalla (`korkki_game.gd`): valinta
(ensimmäinen korkki, 3 tuplaa, illalla 18–23, kerran päivässä), panos, tähtäys ja voima, hyvä ja liian kova lyönti, Jeren
vuoro, loppu ja kesken lopetus; rajaus (pino ruudun keskellä, korkki vähintään 40 px, hahmojen kädet tai jalat kuvassa,
KL KAMERA ja KL HAHMO), näppäinohje `hint_bar.gd`:llä asetusten näppäimin, piilotettu kävelijä ei liiku pelin näppäimistä,
korkit ja hahmot maan pinnalla (KL MAA) ja voitot kansioon. Kuvat `_kl_a_aloitus` … `_kl_i_jalkeen`, yleiskuvat
`_kl_a2`–`_kl_a4` ja pinon suurennokset `*_lahi`.
`aja.sh tscn tools/testit/korkit_kuvat.tscn`: kaikkien korkkien kansikuvat isona ja kansion koossa.
`aja.sh --kiintea scene mokkihelikopteri`: helikopterikisa laiturilla (`helikopteri_game.gd`): valinta Santulla saunan jälkeen,
pelaajan lantiota ohjaa tekoäly täydellä taidolla, kuvat vaiheista (aloitus, temppukortti, jokainen temppu, Torkun SEIS,
tulos, loppu), penis kuvassa vähintään 40 px, reisien läpimeno (raja 3 cm), täydellä taidolla vähintään 6 p tempulta ja
paluu pihalle. `--kiintea`, koska reaaliajassa pitkä ruutu (kuvankaappaus, kuorma) voi pudottaa temppujen pisteitä
(V-318); `HELI pisin ruutu` kertoo pisimmän ruudun, ja yli 1/20 s:n ruudusta tulee varoitus.
`aja.sh --kiintea scene porukka --osa=heli --nopea`: sama kisa Jonia ja Esaa vastaan Keskimmäisen laiturilla (`rikos/porukka.gd
heli_kisaa`): valinta nuotiolla, kisa laiturin kannella, kuvat vaiheista (`po_heli_*`), penis vähintään 40 px kaikilta
kolmelta, reisien läpimeno, naapurien kädet erillään, pääsy porukkaan ja toinen kisa vasta huomenna. `--nopea`, koska
Neittävä piirtyy `--kiintea`-ajossa noin 3 s:n ruutuina eikä kisa muuten mahdu aikarajaan.
`aja.sh tscn tools/testit/tynnyri_kuvat.tscn`: tynnyrisauna yksinään (ehjä ja rikki ulkoa, välianimaation sisusta
sisältä sekä leikkauksina ylhäältä ja kyljestä). Samat kamerat joka versiossa: ajamalla sen myös mainin työpuussa
saa ennen/jälkeen-vertailun.

`scripts/main.gd`:n `_maybe_screenshot` sisältää kymmeniä testikohtauksia. Ajo:

```bash
godot --path . -- --shot=/polku/kuva.png --scene=<nimi> [--nohud]
```

Kuvia ottavat testit tarvitsevat näytön (tai Xvfb:n); pelkkää logiikkaa voi ajaa `--headless`. Ilman ikkunaa
`RenderingServer.frame_post_draw` ei laukea, joten kuvan ottava apufunktio palaa heti, kun
`DisplayServer.get_name() == "headless"` (esim. `lapimenot.gd`, `hapy.gd`, `kaarme_kuristus.gd _snap`); muuten ajo jää
odottamaan aikarajaan asti. Paistetun verkon mittaukset (iho, kämmenen rako) eivät toimi headlessina.

**Pelimaailman kohtaus ohjelmistopiirrolla:** aja `aja.sh --kiintea scene <nimi> --nopea`: ajo kestää 2–6 minuuttia (piirtäen 25) eikä tulos
riipu koneen kuormasta. Enintään kaksi pelimaailmaa yhtä aikaa: kukin vie noin 5 Gt muistia.

**Nopea ajo (`--nopea`):** ruutu piirretään vain kuvia varten. `main.gd` sammuttaa ruudun piirron
(`RenderingServer.render_loop_enabled`) ja päänäkymän 3D:n, ja testin `_snap` (tai `tools/testit/ruutu.gd`) kytkee ne
kuvan ajaksi päälle. Kohtauksen yhteinen loppukuva (`main.gd`) kytkee piirron päälle itse. `tools/testit/nopea.gd` tekee saman minipelien omille 3D-näkymille (`SubViewport`), joten testin ei
tarvitse tietää niistä. Moottori piirtää ruudun muutenkin aina, kun resursseja syntyy, ja ilman tätä kaikki alaruudut
piirtyivät silloin: penkkareissa ruutu maksoi 820 ms, nyt noin 20 ms (ohjelmallinen piirto, 4 ydintä). Pelissä, jossa
aika kulkee oikean kellon mukaan, hidas ruutu myös kaatoi testejä (botti ehti vähemmän kuin pitäisi).

**Peitetty ikkuna:** Godot ei piirrä, kun toinen ikkuna peittää testi-ikkunan kokonaan tai ikkuna on pienennetty, eikä
`RenderingServer.frame_post_draw` silloin tule. Suoraan sitä odottava testi seisoo, kunnes ikkuna on taas näkyvissä, ja
näyttää jumiutuneelta. `ruutu.gd` (`kuva`, `otos` ja `piirra(self)`) piirtää ruudun silloin itse: käytä sitä.

**Nykivä kamera (`NYKIMISVAHTI=1`):** `tools/testit/nykimisvahti.gd` seuraa missä tahansa testissä jokaista käytössä olevaa
kameraa ja laskee nykäykset: yksittäiset ruudut, joiden siirtymä tai kääntymä on paljon naapureita suurempi. Ajo:
`NYKIMISVAHTI=1 tools/testit/aja.sh --kiintea scene <nimi>`, erillinen kohtaus `NYKI_KOHTAUS=res://tools/testit/<x>.tscn` ja
`tscn tools/testit/nykimisvahti.tscn`. Rivit `NYKIMINEN <kameran omistaja>: nykäyksiä n (enintään mm, astetta), sarjassa n`.
Sarja (useita alle sekunnin välein) on oikea vika; yksittäinen on usein testin oma siirto tai pikakelaus (`advance`,
tähtäyksen asetus). Tavallinen syy on haku, joka siirtää kameraa portain (`while ...: y -= 0.25`) tai paikka, joka vaihtuu
kerralla: laske kohta puolittamalla ja liu'uta kamera siihen (`lerp`, `1 - exp(-k * delta)`).

**Testikohtaukset ja ensimmäinen ilta (prologi):** `--scene=`/`--shot=` ilman lippua `--alku-ilta` alkaa ilman prologia:
`main.gd` asettaa tarinaan lipun `yo_1` heti latauksen jälkeen (`Arki.testi_ilman_prologia()`), joten vanhat kohtaukset
näkevät pihan kuten ennen (Santun puhe, valinnat, kauppa-auto, ideat, puuhat, avainvarkaus). Santun vastaankävely on
testeissä pois (`arki.vastaan_ok`), ettei Santtu lähde kävelemään kesken kohtauksen. Prologia testaava kohtaus luo
tuoreen `Quests.new()` (sillä on `prologi_iv` eikä `yo_1`) ja asettaa `vastaan_ok = true` itse (`tarina_arki` P2,
`tarina_mopo` K12). Lisäämällä `--alku-ilta` (`godot --path . -- --shot=... --scene=<nimi> --alku-ilta`) kohtaus alkaa
prologissa klo 19 kuten uusi peli (päivä 1), ja vastaankävely on päällä.
`--scene=kino`: Kino Kalevala (#59): ovi kiinni klo 17, sali, lippupöytä, projektori, istujat sivulta (`Asento.solids`
kaikille istujille ja pelaajalle), paikka ilman lippua ei käy, lippu, esitys, katko, projektorille, liimaus alusta
loppuun ohjelmoidulla liimaajalla (`tools/testit/liimaus_ajo.gd`), jatkuu (taputus, maine kerran), loppu (kello +100 min), sitten
epäonnistunut ilta (hyvitys) ja ulos. Kuvat `_ovi`, `_aula`, `_sali`, `_lippupoyta`, `_projektori`, `_istujat_sivu`,
`_kassa_keskustelu`, `_esitys`, `_pelaaja_istuu`, `_katko`, `_projektorilla`, `_liimaus_*`, `_jatkuu`, `_loppu`.
Nopea tarkistus ilman koko maailmaa (n. 30 s): `tools/testit/liimaus_kuvat.tscn -- --osa=vaiheet [--huono=1] [--humala=0..1]`
pelaa liimauksen, kuvaa 22–25 vaihetta ja mittaa, pysyykö käsi otteessa (alle 6 mm), meneekö käsivarsi projektorin sisään
ja painuuko sormi kahvan varteen (enintään 2,5 mm); `--osa=pieleen` hukkaa viisi yritystä, `--osa=malli` kuvaa puristimen,
`--osa=hae` hakee otteet ja `--osa=hartiat` hartioiden paikan kahvaotteelle.

`--scene=taidemuseo`: Kajaanin taidemuseo (#57): ovi kiinni klo 10, ensimmäinen vieras, sali, pääseinä, aula, kahvit
(kerran), putkassa istuminen (`Asento.solids`), johtajan keskustelu ja taulujen ripustus (vino, heiluu, suora,
epäonnistunut kierros ilman mainetta, onnistunut kierros: maine +1 ja taulut suoriksi), sitten ulos. Kuvat `_ovi`,
`_aula*`, `_sali`, `_paaseina*`, `_kahvipoyta`, `_putka*`, `_sivuseina`, `_johtaja_keskustelu`, `_taulu_*`.

`--scene=kino_sisu`: Kino Sisu (#60): ovi kiinni klo 17, sali, kangas, parvi ja koppi, luukku, kahvio, pariskunta,
istujat sivulta ja ylhäältä (`Asento.solids` istujille, pariskunnalle ja pelaajalle), paikka ilman lippua ja koppi
ilman lupaa eivät käy, kahvi, lippu toimintaleffaan, esitys katsojana (kelan vaihto, loppu, kello +110 min),
pariskunnan tarina (päiväkirja), lupa koppiin ja kelanvaihto: täydellinen, virhe (moottori ja vaihto liian aikaisin)
ja huti (häntänauha, filmi loppuu) = ei onnistu. Toinen kerta laatuelokuvan lipulla ja kolmella täydellisellä
vaihdolla (maine +1, lipun hyvitys), sitten ulos. Kuvat `_ovi`, `_aula`, `_sali`, `_kangas`, `_parvi`, `_luukku`,
`_kahvio`, `_pariskunta*`, `_istujat_*`, `_kassa_keskustelu`, `_esitys*`, `_koppi_*`, `_ulos`.

`--scene=runoviikko` (`rikos/runoviikko.gd testi`): Runoviikon runoilta (#55). Tarkistaa:
- aikaikkunan: torstaina klo 16 ei, maanantaina ja lauantaina ei, torstaina ja perjantaina klo 18 kyllä;
- läpimenot (`Asento.solids`: Hilkka, kuulijat ja lausuja kiveyksellä);
- Hilkan keskustelun ja minipelin: kaksi oikein ja yksi riimi ilman merkitystä, mielihyvä +3 ja maine +1;
- toisen lausunnan samana päivänä ilman palkintoa, kävelijän paluun ja tallennuksen.

Kuvat `_01_ylhaalta`, `_02_yleiso`, `_03_banderolli`, `_04_pelikamera`, `_05_hilkka`, `_06_alku`, `_07_lausunta`, `_08_valinta`,
`_09_oikein`, `_10_taputus`, `_11_vaarin`, `_12_loppu`, `_13_palkinto`.

`--scene=lomamiehet` (`rikos/lomamiehet.gd testi`): perjantain lomamiehet (#54). Tarkistaa:
- paikan: porukka laiturilla yli 11,6 m junaan nousun kohdasta;
- aikaikkunan: perjantaina klo 12 ja torstaina ei, junan lähdön jälkeen ei, perjantaina klo 15 kyllä;
- baretin kolme paikkaa (eivät osu kohteisiin eivätkä laiturin E-säteelle) ja läpimenot (`Asento.solids`);
- keskustelun, nostovihjeen, baretin repussa ja palautuksen (maine +1, baretti päässä);
- lauantain Mantan Grillin jonon (läpimenot) ja tallennuksen.

Kuvat `_01_laituri`, `_02_porukka`, `_03_baretit`, `_04_pelikamera`, `_05_tervehdys`, `_06_pyynto`, `_07_baretti_maassa`,
`_08_nosta`, `_09_kiitos`, `_10_baretti_paassa`, `_11_manta_jono`.

`--scene=tunneli` (`rikos/tunneli.gd testi`): Tunnelivoimala (#49). Tarkistaa, että vahtimestari on maalla, kuohu vedessä ja
kyltti rannalla, läpimenot, puheen kaikki neljä aihetta (tarina kuultu), kyltin viestin ja ettei vahtimestari ole paikalla
klo 19. Kuvat `_01_vahtimestari` … `_06_laaja`.
`--scene=spray` (`rikos/spray.gd testi`): Spraymaalarit (#71). Tarkistaa, että teinit ovat paikalla parittomana päivänä
klo 16, hahmot ovat maalla, läpimenot (teinit ja Hilma), Hilman tehtävän, neljä ratkaisua (kokeilu: ei pullaa ja maine −1;
muut: pulla, ensimmäinen maine +1), pudonneen spraypullon nostovihjeen, tägin haalistumisen ja pesun sekä tallennuksen.
Kahvit-välianimaatio (kuvat `_10`–`_13`, istuvan pelaajan ja Hilman läpimenot), maalauksen vihje, kiinnijäänti (`_14_kiinni`),
maalaus liitujälkeä pitkin (`test_trace`, `_15`–`_17`), pysyvä teos (`_18_mulkku`, `_19_mulkku_kaukaa`), legenda ja
tallennus. Kuvat `_01_teinit` … `_19_mulkku_kaukaa`.
`--scene=vaatteet` (`main.gd`): paidan helma (`cloth_fit.gd`) neljällä hahmolla (T-paita, Seppo,
tuulipuku, nainen), jokainen kolmena vierekkäin: ilman korjausta (`fit_shirt` 0), helma housujen päällä (1)
ja paita housuissa (`tuck`). Kuvat `_pN_etu`,
`_pN_taka`, `_pN_sivu0/1/2` (lantion lähikuvat) ja `_liike_etu/_taka/_sivu` (istuva ja kävelevä). MPFB-vaatteet ovat
vartalon pinnan kopioita, joten helma kiertyi haarojen ja pakaroiden ympäri. Housuihin ei kosketa. `ClothFit.shirt` pudottaa helman vyötäröltä suoraan alas housujen
päälle (vara 13 mm). Helman pituus ei muutu.
Pisteitä siirretään vain ulospäin lepoasennossa, tulos välimuistissa verkon mukaan. Ei koske toppia eikä alushousuja.
Look-avain `fit_shirt` (0–1, oletus 1).
Paita housuissa (look `tuck: true`, oletus pois): `ClothFit.shirt_tucked` leikkaa paidan 2 cm housujen yläreunan alta
ja sitoo sen alareunan (7 cm) housujen luupainoihin, `ClothFit.pants_over` vetää housut paidan päälle (vara
10 mm). Housujen yläreuna jää näkyviin vyötärönä. Avain on vanhemmilla miehillä, joilla on
paita eikä takkia: papat (`GRANDPAS`), taksikuski, kauppias, Seppo, Pannu-Sulo, verotoimiston Raimo, korpikeittäjä
Kalle, kodan Raimo, maatilan isäntä, Hanhikiven kalastaja, Pyhäkosken vahtimestari ja Raatteen vanha vierailija.
Takki ei mene housuihin: `tracksuit`, `ski_suit`, `vest_open` ja `coat_hem` ohittavat avaimen (`character.gd`).
Kuvat `_tuckN_etu/_taka` ja `_tuck_liike_etu/_taka`.

`--scene=asut` (`main.gd`): pelaajan asut ja kaikki päähineet rinnakkain: Karhu- ja Karjala-lippis, otsapanta, stetson,
koppalakki, olkihattu (glam), mummon permanentti ja huopahattu sekä baretti (`Looks.add_beret`) sänki- ja pidemmällä tukalla. Kuvat `_etu`, `_taka` ja jokaisesta päästä `_paaN` (edestä),
`_paasivuN` ja `_paatakaN`. Päähineet sovitetaan hahmon omaan kalloon: lippiksen avaruus `Looks._head_rest` + `cap_delta`,
kiinteän offsetin hatut `Looks.attach_head` (kallon keskipiste `skull_fit`). Uusi hattu kiinnitetään `attach_head`illa,
ei suoraan `attach("Head", ...)`: naisten ja miesten kallot ovat kiinnitysavaruudessa eri kohdissa. Kallo mitataan
vartaloverkosta (`Looks.vartalo`), ei hahmon tiheimmästä verkosta: parta on vartaloa tiheämpi. Hatun alle painettu tukka
palautuu `Character.tukka_vapaaksi(true)`:lla, kun hattu otetaan pois päästä.

Parta ja viikset (`mpfb_parta.gd`, tyylit `docs/ilmeet.md`): `tools/testit/aja.sh tscn tools/testit/parta_kuvat.tscn
[--vain=esa,chaplin]` kuvaa pelin parrakkaat hahmot, jokaisen tyylin, pelaajan, Pentin, valeasun ja naamiaisten Chaplinin edestä,
viistosta, sivulta, alhaalta, puhuessa ja nauraessa, ja tarkistaa, että parta on paikallaan ja seuraa suuta.

Kasvojen ja vartalon lisäosat (otsasuortuva `add_fringe`, sotilaspuku `add_army_uniform`: kaulus,
olkalaput, rintataskut, napitus, vyö ja käsivarsinauha) sovitetaan hahmon omaan pintaan laskemalla, ei kiinteillä
siirroilla: `Looks.surface_points(c, osat, keski, puoli)` antaa ihon, paidan, kaikkien vaatteiden tai hiusten pisteet
lepoasennossa, `Looks.rest_origin(c, luu)` luun paikan samassa kehyksessä ja `Looks.face_marks(c)` kasvojen keskilinjan
kiintopisteet (päälaki, kulmakaari, silmät, nenänpää, nenän alus, ylähuuli); `surface_tris` ja `_pinta_z` antavat pinnan
tarkasti kärkien välistä (säde kolmioihin). Vartaloa kiertävä nauha tehdään poikkileikkauksen säteistä
(`_rengas_sateet`, `_nauha_verkko`). Paidan päällä lepäävä kangaspala (tasku, läppä, napituslista, nappi) tehdään
verkoksi, jonka kärjet saavat lähimmän paidan kärjen luut ja painot (`_sk_alku`, `_sk_pala`, `_sk_nappi`,
`_sk_valmis`): se liikkuu ja venyy paidan mukana, kun jäykkä kiinnitys luuhun osuu vain lepoasennossa. Uusi lisäosa
tehdään näillä: kiinteä siirto luusta osuu vain sille vartalolle, jolle se mitattiin. `ASU_LOKI=1` tulostaa mitat.
`tools/testit/aja.sh tscn tools/testit/hahmo_lahikuvat.tscn --skripti=<skripti.gd> --vakio=<VAKIO>` kuvaa yhden hahmon
pelin omasta ulkonäkövakiosta: koko vartalo edestä, sivuilta ja takaa sekä pään (edestä, viistosta, sivuilta, päältä ja
takaa), kauluksen, vyötärön ja käsivarren lähikuvat. Oletus on rasvanapin portsari (`rasvanappi_game.gd BOUNCER`);
`--pronssi` kuvaa Kajaanin sankaripatsaan sotilaan (yksivärinen hahmo sotilaspuvussa: ei kauluslaattoja eikä
käsivarsinauhaa), `--chaplin` penkkareiden Chaplinin (viikset tavallisella vartalolla) ja `--anim=<nimi>` vaihtaa
animaation (esim. `Walk`: taskut ja muut osat liikkeessä). HAHMO-rivit: luiden paikat, kallon mitat ja kasvojen
kiintopisteet.
`tools/testit/aja.sh tscn tools/testit/irti_istunta.tscn`: istuja, joka asetellaan taustarakennuksessa irti kohtauksesta, on samassa
asennossa kuin kohtauksessa aseteltu (`pose.gd _odota_puuta`: `seat`, `feet_to_floor` ja `hands_on_thighs` odottavat, kunnes hahmo on
kohtauksessa, koska animaatio ei asetu irti puusta). Oikea Kajaani: `TAPAUS=jumi` (`taustarakennus.gd _reijo`).
`--scene=getaway` (`rikos/getaway.gd testi`): Getaway-video Kajaanissa (#77). Tarkistaa kojun, Kimmon ja Ailin läpimenot,
ostot (kamera, teline, valeasu ja rahat), asennusvihjeen ja kameran mopossa, lähtövihjeen, oton valeasussa (partio ohi,
kasetti, maine +2, legenda) ja oton ilman valeasua (kiinni: sakko 60 mk, teline irti) sekä tallennuksen. Mopo siirretään
reitin pisteisiin (ei oikeaa ajoa). Oton jälkeen video (`_testi_video`): alkaa itsestään, kuva nauhan kamerasta, mopo
piilossa ja ohjaus pois, lopuksi kaikki palaa (kuvat `_07b_video_nimi` … `_07e_video_jalkeen`, Vaalassa `_12_vaala*`).
Lisäksi oton keskeytys lähtölaskennassa ja vahti. Kuvat `_01_koju` … `_09_keskeytys`; kojun ja kirppiksen tavarat läheltä
`_01b`–`_01e`, lähtöpaikan kartiot `_02b_lahtomerkki`.
`--scene=getaway_vaala` (`testi("vaala")`): Reiska K-marketin pihalla (läpimenot), teline ja lasit, Vaalantien reitti ja otto
valeasussa (kasetti, legenda). Kuvat `_09_reiska` … `_11_vaala_poliisi`, työpukin tavarat läheltä `_09b_tyopukki`.
`--scene=temput` (`rikos/temput.gd testi`, #103): Vaalassa temppuvalinnat ilman kameraa ja hattua (K1–K2), mummojen ja
kuvaajien läpimenot (käsien ja pään syvyys kameran rungossa enintään 6 mm) ja kämmenten rako, mummoslalom (kepin
ulottuville = pieleen, onnistunut siirretty ajo), laiturihyppy (jänistys, mahalasku, onnistunut hyppy; syvyys ja etäisyys
veneeseen), ritarikiihdytys (vastustaja testissä hidas) ja jokaisen toisto (nimiruudun tekstit ilman vuosilukua, pelaajan pää
ruudulla ja koko, ruutuajat), leviäminen ja maine sekä tallennus. `--scene=temput_kajaani`: torin mummot ennen ja jälkeen
Kimmon kopion, sankkorallin lukitus, ajo ja toisto, legenda ja maine +2, tallennus. Kuvat `_01_t1_reitti` … `_22_t4c_jalkeen`.
`--scene=temput_keinu` (#110): kaljakorikeinu. Ilman ohjausta pino kaatuu järveen (syvyys ja etäisyys veneeseen), säädin
painaa vasen/oikea kuten pelaaja ja pino kasvaa seitsemään; seisojan läpimenot, toisto (korit näyttelijöinä), palkinto ja
kalahatun repliikki. Kuvat `_01_rec` … `_12_t5c_jalkeen`.
`--scene=temput_karry` (#110, `rikos/temppu_karry.gd testi`): ostoskärryralli. Linjan esteettömyys (säteet), etäisyys
mummojen penkistä ja ajoradasta, lähtövihje jalan, kärryn lähikuvat, istujan, Kaken ja Reiskan läpimenot; kolme ottoa:
ohjaamatta (tötsä kaatuu, kärry nurin), oikea pohjassa (ohi portista) ja säädin painaa vasen/oikea kuten pelaaja (viisi
porttia); toisto, palkinto, foliohatun repliikki sekä pelaajan, lavastuksen ja Reiskan paluu. Kuvat `_01_linja_ylhaalta` …
`_18_lopuksi`.
`--scene=temput_patsas` (#110, `rikos/temppu_patsas.gd testi`): patsaan hatutus Kajaanissa. Valinta Kimmolla (vasta kopion
jälkeen), REC-vihje patsaalla, paikan yleiskuvat, kolme koetta näppäimillä kuten pelaaja: näppäin pohjassa koko ajan
(konstaapeli näkee hiipimisen), jalustalla katseesta välittämättä ("Alas sieltä!") ja botti, joka päästää irti varoituksesta
(onnistuu). Yksi koe: `--koe=onnistuu`. Läpimenot (`Asento.solids`) kantaessa, hiipiessä, jalustalla, nostossa 5 %:n välein,
tötsä päässä ja lopussa (sama nosto nopeasti ilman karttaa: `mallikuvat.tscn --malli=patsasnosto [--u=0.3,0.5]`),
ranteen rako tötsän kärkeen, toisto (tötsä ja konstaapeli näyttelijöinä), palkinto, Rambo-repliikki, tötsä patsaan päässä,
leviämisen porras 4 (Kimmon repliikki, maine +1 kerran, mummojen repliikit) ja tallennus. Kuvat `_00_patsaalla` … `_31_jalkeen_patsas`.
`--scene=temput_tynnyri` (#110, `rikos/temppu_tynnyri.gd testi`): tynnyrimäki Neittävällä. Rinteen profiili ja maaston
törmäyspinnan ero `h()`:sta, puiden rungot linjalla (säteet), ehdot (kamera, hattu), Sepin läpimenot ja kämmenten rako,
makaajan mahtuminen kimpien sisään ja jarruasennon kantapäät maassa; kolme koetta: ohjaamatta (osuu kantoon), ohjaten
ilman jarrua (vierii Pikku-Salmiseen) ja ohjaten ja jarruttaen (säädin painaa näppäimiä kuten pelaaja; pysähtyy maaliin);
toisto (tynnyri näyttelijänä), palkinto, kaljakypärän repliikki ja tynnyrin paluu harjalle. Kuvat `_01_maki_alhaalta` …
`_27_lopuksi`.
`--scene=temput_keulinta` (#110, `rikos/temppu_keulinta.gd testi`): mopon keulinta Vaalantiellä. Valinta mopopojilta,
linjan suoruus, esteettömyys (säteet) ja ajopinnan korkeus, lähtövihje mopon selässä, mopon ja kuskin lähikuvat; neljä
ottoa näppäimellä kuten pelaaja: ei kaasua (keula pysyy maassa), kaasu pohjassa (mopo selälleen, kuski putoaa, mopo
kyljelleen), matala keula (matka loppuu) ja säädin (onnistuu). Takapyörän rako maahan joka ruudussa, kuskin läpimenot
(`Asento.solids`) lähdössä, keulassa ja kaatuneena, Janin kameraote, toisto (mopo, kuski ja pyörät näyttelijöinä), palkinto,
sarvihatun repliikki sekä oman mopon, lavastuksen ja liikenteen paluu. Kuvat `_01_linja_ylhaalta` … `_16_lopuksi`.
`--scene=temput_rulla` (#110, `rikos/temppu_rulla.gd testi`): rullalautailu Linnansillalla. Ajoitusikkunat (rivit `RULLA
ikkuna`), valinta Kimmolla (vasta kopion jälkeen), REC-vihje linjan alussa, paikan yleiskuvat, laudan ja esteiden lähikuvat;
neljä koetta näppäimillä kuten pelaaja: ei hyppyä, liian aikaisin, liian myöhään (kaatuu, viestissä syy) ja botti, joka
hyppää ikkunan keskellä (viisi estettä). Otto pysäytetään kuvien ajaksi (`jaadyta`): läpimenot (`Asento.solids`) ja
jalkapohjien rako kannen pintaan (`RULLA jalkarako`) lähdössä, rullatessa, ponnistuksessa, jokaisen esteen yllä, laskussa ja
kaatuneena; toisto (lauta näyttelijänä, IK laudan radasta), palkinto, sankkorepliikki, tavarat ja tallennus. Kuvat
`_00_sillalla` … `_31_jalkeen_silta`.
`--scene=amikset` (`rikos/amikset.gd testi`, #104): Vaalan ammattikoulun piha (talot kartalla, ovi, kyltti, romu Horizon),
amikset (läpimenotarkistus), korjaus botilla (keskeytys ensimmäisen vaiheen jälkeen ja jatko samasta kohdasta), maalaus
(säde osuu koriin, tussiviivan kohdalla kuvan piste on punainen ja vieressä pohjamaali, lasi ei maalaudu, kumoa,
maalaamaton ei kelpaa valmiiksi, viisi näkymää kuvina), tallennus ja lataus (sama kuva), maalattu auto Vaalan
liikenteessä (yksi Horizon, maalikuva korissa, ajaa vähintään 20 m / 10 s) ja uusintamaalauksen keskeytys.
`--scene=amikset_kajaani`: sama auto Kajaanin katuverkossa. Erilliset kuvaukset: `tools/testit/aja.sh tscn
tools/testit/horizon_kuvat.tscn` (malli: mitat 1,68 × 1,41 × 3,96 m, akseliväli 2,52 m, romu konepelti auki ja
maalikuvan merkit oikeilla pinnoilla) ja `tools/testit/horizon_korjaus_kuvat.tscn` (moottoritila ja korjauspeli ilman koko
maailmaa: `--osa=malli` osat pelin asemilta, `peli` botti pelaa läpi ja käden ero esineestä mitataan, `viat` väärät järjestykset,
kolmas moka, löysä ja kireä hihna, keskeytys ja jatko, `porukka` amisten läpimenot ja Jipen lamppuote, `hae --ote=<nimi>` otteiden haku
nivelrajoissa). Maalipinta: `horizon_maali.gd` (atlas 781 × 602, heijastus korin pintaan normaalin mukaan: kyljet
sivulta, katto ja konepelti ylhäältä, keula ja perä päistä; alfa = kiilto).

`--scene=turnajaiset` (Neittävä), `turnajaiset_vaala`, `turnajaiset_kajaani` (`rikos/turnajaiset.gd testi`, #105): vaikeuden
bottitilasto (400 ottelua per paikka, voittoprosentti laskee), kentän haku, kyltti ja airut, aukiolo, ottelu botilla ja
pakotetuilla tuloksilla (sankko, vastustajan sankko, ohi, sankko + kilpi), mitat (varsi, kuppi, kilpi), otteen ja läpimenojen
tarkistus (`Asento.solids`), lähikuvan sankon koko ruudulla, ajon kesto ja ruutuajat, palkinnot, legenda, tallennus ja
keskeytys. Kuvat `_01_kentta` … `_31_keskeytyksen_jalkeen` (asennot `_10_me_edesta` … `_14_opp_kasi`, osumat `_23_osumaN_a/b`).
Uusi paikkakunta: rivi `PAIKAT`-listaan ja ankkuri `_ankkuri()`:iin.
`--scene=hatut`: hupihatut (`hatut.gd`) pelaajan päässä rivissä. Kuvat `_etu`, `_taka` ja jokaisesta `_<id>_etu`, `_sivu`,
`_taka`. Lisäksi osto (`_osta_hattu`), vaatekaapin valikko ja tallennus. Uusi hattu: rivi `Hatut.LISTA`:an ja rakentaja
`add`- tai `lisa`-haaraan (lippispohjaiset `LIPPIS`); mitat lippiksen avaruudessa, kallon mitat `_ctx`:stä.
`--scene=getaway_ajo` ja `--scene=getaway_ajo_vaala` (`_testi_ajo`): otto ajetaan oikeasti mopon automaattiohjauksella
(`mopo.autopilot`, reitin seuranta, väistösäteet, peruutus jumissa) ja video katsotaan loppuun. Ei kuvia: tarkoitettu
nauhoitukseen, `tools/testit/aja.sh --video scene getaway_ajo` (n. 2,5 min, `aja` ilmoittaa `kuvia=0`, se ei ole vika).

`--scene=atk` (`main.gd`): ATK-alkeet pääkirjastossa (#50). Tarkistaa, että Vaalan työkkäri antaa esitteen, salin oven
vihjeen ja siirron luokkaan, istuvien kurssilaisten läpimenot, ettei kurssille pääse ilman esitettä tai klo 16, keskeytyksen (Raija,
pelaaja ja mittarit palaavat), minipelin seitsemän tehtävää virheineen ohjelmoidulla kurssilaisella (`tools/testit/atk_ajo.gd`),
etteivät pikanäppäimet laukea nimeä kirjoittaessa, todistuksen, maineen ja kameran paluun. Kuvat `_01_ovi` … `_11_lopuksi` ja
`_peli_*`.
Nopea tarkistus ilman koko maailmaa (n. 30 s): `tools/testit/atk_kuvat.tscn -- --osa=vaiheet [--huono=1] [--napit=1] [--humala=1]`
pelaa kurssin (`--napit=1` näppäimillä hiiren sijaan), kuvaa 26–31 vaihetta ja mittaa, yltävätkö kädet kohteisiin (alle 12 mm) ja
menevätkö ne pöydän, tornin, näytön tai näppäinten sisään; `--osa=malli` kuvaa koneen, `--osa=eino` Einon hiiren, ja `--osa=hae`,
`hiirikasi`, `sormi` ja `syli` hakevat otteet. Näytön kuvat, tarrat ja hattujen merkit (`assets/atk/`) piirtää
`godot --path . tools/atk_taide.tscn`; sen jälkeen `godot --headless --path . --import`.

`--scene=haka` (`rikos/haka.gd testi`): Haka kotiottelussa (#51). Tarkistaa aikaikkunan (pe ei, la klo 14 ei, la 15.30
kyllä), kentän ja ottelun rakentumisen, kuulutuksen, fanin tervehdyksen, makkaran ja kahvin hinnat, ylilyödyn pallon noston ja
palautuksen (maine +1), että ottelu piiloutuu klo 17, tallennuksen ja läpimenot (yleisö, fani, myyjä, rajamies). Kuvat
`_01_ylhaalta` … `_09_tyhja`.

`--scene=bandikamppa` (`main.gd`): Nurmikadun bändikämppä (#52). Tarkistaa oven ja vihjeen, ettei klo 10 pääse
sisään, sisäänpääsyn klo 18, varauslistan ja keskustelut (tehtävä tulee tunnetuksi), läpimenot (`Asento.solids`: bändi,
Make sohvalla ja pelaaja rumpujakkaralla), rumpupelin (osumat suoraan `press`-kutsuilla, joka neljäs nuotti ohi: tulos
noin 76 %, maine +1), toisen läpimenon eston samana päivänä ja ulos pääsyn. Kuvat `_01_ovi`, `_02_sisaan`,
`_03_ylhaalta`, `_04_setti`, `_05_make`, `_06_lista`, `_07_bandi`, `_08_alku`, `_09_virveli`, `_10_hihat`, `_11_tulos`,
`_12_jalkeen`.

`--scene=upm` (`main.gd`): paperitehtaan nimenvaihto (#53). Tarkistaa, että päivänä 1 viiri on Kajaani Oy eikä
porukka puhu UPM:stä, päivänä 8 viiri on UPM-Kymmene, Tero kertoo vaihdosta kerran (ei toisella käynnillä) eikä
Kajaani Oy -repliikkejä enää tule. Kuvat `_01_kajaani_oy`, `_02_viiri_kajaani`, `_03_kapteeni` (Pitkän Tanelin Kapteeni), `_04_upm`, `_05_viiri_upm` ja Pitkän Tanelin sisustus `_06_lasikaappi`, `_07_takaseina`, `_08_takasali`, `_09_takasalin_ovi`.

`--scene=hyvastit` (`rikos/hyvastit.gd testi`): asemalaiturin hyvästit (#56). Tarkistaa:
- paikan: laiturin pinnalla ja yli 11,6 m junaan nousun kohdasta, jottei laiturin E peitä puhetta;
- aikaikkunan: sunnuntaina klo 17 ei, maanantaina ei, junan lähdön jälkeen ei, sunnuntaina klo 19 kyllä;
- läpimenot (`Asento.solids`);
- puheen: reppu ja hyvästit estetty ennen hakua;
- Asemanbaarin: laiturin ovesta sisään, reppu tuolin selästä, kahvit tiskiltä kerran (rahat ja reppu), laiturin ovesta ulos
  oven tasanteelle ja portaat alas ja ylös (näissä kuvissa HUD on näkyvissä: `_testi_hud`);
- kolme hyvästivalintaa, junan pysähtymisen ovi parin kohdalla, nousun vaiheet, Tiinan lähtevän vaunun eteisessä, Jussin
  vilkutuksen (käden korkeus ja heilahdus), maine +2, legenda ja paluu vain kerran;
- tallennuksen.

Kuvat `_01_laituri`, `_02_pari`, `_03_pelikamera`, `_04_tervehdys`, `_05_reppu_unohtui`, `_06_aseman_ovi`, `_06a_asemanbaari` … `_06h_takaisin_laiturilla`, `_07_juttu`,
`_08_reppu_ja_kahvit`, `_09_sanat`, `_09b_toisiinsa`, `_09c_nousu`, `_09d_laukku`, `_10_vilkutus`, `_10b_jussi`, `_11_juna_pelikamera`,
`_12_jussi_jaa`.

`tools/testit/aja.sh tscn tools/testit/nousu_kuvat.tscn <kansio> [--kamera=lahi,sisa,ylh,takaa,sivu,ikkuna,kynnys] [--alku=8] [--loppu=11]
[--vali=0.25] [--lapi=1] [--lava=0.55] [--paa=-1]`: sama nousu ilman Kajaanin karttaa (vaunu, laituri, Tiina ja Jussi), noin 40 s.
Mittaa joka kuvassa, että IK-kädet yltävät tavoitteeseensa (raja 3 cm), ja `--lapi=1` läpimenot (laukku, oven levy, eteinen).
`--vilkutus=1` kuvaa vain vilkutuksen (`vilkutus.gd`) ja `--reppu=1` repun kolmesta suunnasta.

`--scene=kirjasto`: Kajaanin pääkirjasto (#58): ovi kiinni klo 21, aula, kirja hyllystä, pääte, laina tiskillä (reppuun,
hyllyyn aukko), kuusi lukua repusta (`kirja_luettu`), palautus, lainaamaton kirja jää sisälle ulos lähtiessä. Testi
nollaa lainan tilan alussa (tallennus voi olla edellisestä ajosta). Viestit tarkistetaan lokista (`--nohud` piilottaa ne
kuvista). Kuvat `_ovi`, `_aula`, `_sali`, `_kotiseutuhylly`, `_tiski`, `_paate`, `_hoitaja`, `_selailija`, `_kirja_kansi`,
`_kirja_kadessa`, `_tiski_keskustelu`, `_lainattu`, `_luku1`, `_reppu`, `_hylly_aukko`.

`--scene=valjus`: Hotelli Valjus Kajaanissa (ovi Kauppakadulla, aula, huone, vastaanotto: huone yöksi −30 mk ja avain, sänky ilman avainta ei käy, sängystä uusi päivä Kajaanissa hotellin ovelta, kello 8, avain palautuu; sammuminen Kajaanin kadulla ja linja-autoasemalla vie hotelliin ja yö menee laskuun; kuvat `_ovi`, `_aula`, `_vastaanotto`, `_huone`, `_aamu`, `_sammuminen`).
`--scene=mega_manta` (`tools/testit/mega_manta.gd`): Mantan Grillin Mega Manta -haaste ja iltaporukka. Tarkistaa luukun
vihjeen, haastevalinnan vain pääpisteessä, hinnan, aloituksen (myyjä lähtee luukulta), annoksen koon ruudulla
(`unproject_position`: sämpylä yli 300 px, tomaatti vähintään 40 px), kommentoijien läpimenot (`Asento.solids`) ja
kuvat eri suunnista, haukun (pala katoaa, vatsa ja poltto nousevat), ettei haukku käy ennen pureskelua, pureskelun
vuorotellen, limun (poltto −0,3, vatsa −0,1), täyden polton ("Suu palaa", paluu kadulle, myyjä luukulle, ennätys
ennallaan), kerran päivässä, täyden vatsan, ennätyksen (17 haukkua) ja legendan (vaiheet kuvina, läpimenot paperit-,
taulu- ja otsikkovaiheissa, loppu kirjattu, taulun teksti "Paapelin mies / 2,1 Mega Mantaa"), muistelun toisella
kerralla, iltaporukan (ei klo 17.30, klo 19 näkyy ja puhepiste, juorut, läpimenot, klo 23.30 poissa) ja tallennuksen
(ennätys, haltija ja päivä) sekä päiväkirjan sivutehtävän. Kuvat `<shot>_mm_01_luukku` … `_mm_29_iltaporukka` ja
`_mm_07_kommentoijat_koottu`. Renderöinti vie n. 10 min ohjelmistopiirrolla (`GODOT_AIKARAJA=1500`).
`--scene=jaahalli` (`tools/testit/jaahalli.gd`): jäänhoitaja Kajaanin jäähallissa (`jaahalli_game.gd`). Tarkistaa
oven E-paikan ja vihjeen, kiinni klo 17, aloituksen ja rajauksen (kone n. 230 px ruudulla), ohjelmoidun kuljettajan koko
hoidon (pure pursuit: kehä laitoja pitkin, neljä sisäkierrosta, kolme keskikaistaa ja ulos portista; laitaan jumiutuessa
peruutus; pelin aika kulkee askelten mukana): hoidettu yli 85 %, ehti erätauon aikana ja palasi portista, sitten palkan,
sivutehtävän, kerran päivässä ja tallennuksen. Erillisellä pelillä kiekon kolahduksen (raita, pysähdys), heiton katsomoon
ja laitaan ajon (kone ei mene läpi). Reitti ja parametrit viritettiin Python-mallilla samoilla säännöillä (n. 90 %,
150 s, 0 kolahdusta). Kuvat `_jh_ovi`, `_aloitus`, `_kehä`, `_puolivali`, `_loppu`, `_ylhaalta`, `_kolahdus`,
`_kiekko_vieressa` ja `_laita`.
`--scene=perho` (`tools/testit/perho.gd`): perhonsidonta ja Linnanvirran perhokalastus. Tarkistaa pöydän E-paikan,
rantapisteen (maalla 0,1–1,5 m veden yllä, edessä vettä 3–16 m), vihjeen ja aukiolon (kiinni klo 23), että pöytä ja
peli ovat sidonnan ajan tarkalla näyttämöllä (`tarkka_nayttamo.gd`) ja pöytä palaa rannalle, puhekuplan nokan Reijon
suussa, piirtoajat kävellessä ja sidonnassa (`PH nopeus`), Reijon
istuma-asennon (`Asento.seat_report` maailman kehyksessä, `Asento.solids`: ei läpimenoja, kuvasarja `_ph_reijo_koottu`),
sidonnan kaikki vaiheet ohjelmoidulla sitojalla (`press`, `set_hold`: nymfi oikealla koukulla, laatu ≥ 0,95), perhon
heiton virtaan, ajelehtimisen alavirtaan, perhon renkaan koon ruudulla (≥ 30 px), nousun, väsytyksen (E painetaan
ohjelmasta kireyden mukaan), taimenen, paluun Kajaaniin, kalan kassiin ja sivutehtävän. Erillisellä sidonnalla väärän
koukun ja huolimattomuuden (löysät kierrokset, sulka sivussa, liian kireä kierto, lakka silmässä: laatu ≤ 0,3) ja sen, että laatu
vaikuttaa nousuihin. Kuvat `_ph_poyta`, `_poyta_lahi`, `_valinta`, `_pohja`, `_sulka`, `_kierto`, `_valmis`, `_ranta`,
`_ajelehtii`, `_nousu`, `_vasytys`, `_saalis`, `_kajaani_lopussa`, `_huono_kierto` ja `_huono_valmis`. Sidontapeli etenee
testissä kiinteällä 1/60 s askeleella (`bot`). Ohjelmistopiirrolla ajo vie n. 1 h 20 min (`GODOT_AIKARAJA=6500`).
Nopea tarkistus ilman koko maailmaa (n. 30 s): `tools/testit/perho_kuvat.tscn -- --osa=vaiheet --sulka=0..2 [--huono=1]`
pelaa sidonnan alusta loppuun, kuvaa 19 vaihetta ja mittaa, pysyykö käsi otteessa (alle 6 mm, koukun poiminta alle
20 mm); `--osa=malli` kuvaa tavarat, `--osa=perhot` perhot vaiheittain ja `--osa=hae` hakee otteet.
`tscn tools/testit/tarkka_nayttamo_testi.tscn` (n. 10 s): tarkka näyttämö (`tarkka_nayttamo.gd`) ilman pelimaailmaa. Tarkistaa kuvasta,
että esineet 0,25–8 m:n päässä näkyvät taustakuvan edessä, että taustan värit ovat samat kuin suoraan kuvattuna ja että sulkeminen palauttaa
kohteen. Aja sekä Vulkanilla että OpenGL:llä (`--rendering-method gl_compatibility`), kun näyttämöä muutetaan: `scene perho` ei huomaa,
jos tausta peittää pöydän (V-889).
`--scene=kajaus` (`tools/testit/kajaus.gd`): Radio Kajauksen toivekonsertti (`kajaus_game.gd`). Tarkistaa oven E-paikan
ja vihjeen, kiinni klo 12, talo- ja ovikuvat, aloituksen (kello 8.00), rajauksen (`unproject_position`: pöytä
levysoittimesta puhelimeen ruudulla, levy ≥ 40 px), DJ:n istuma-asennon ja läpimenot (`Asento.seat_report`, `solids`,
myös juonnon aikana ja luuri korvalla), ohjelmoidun juontajan koko lähetyksen (`press`, `browse`, `advance`: 5/5 oikein,
ei hiljaisuutta, tulos ≥ 0,95, musiikki soi ja hiljenee juonnon alle), palkan, sivutehtävän, tallennuksen ja kerran
päivässä. Erillinen virhepeli: vastaamaton puhelu, tekno (pomo soittaa), väärät levyt ja myöhästely (hiljaisuus ≥ 4 s,
tulos < 0,5). Lopuksi Esc-taukovalikko Kajaanin kadulla ja kirjastossa (avaus ja sulku, V-243), kuulokkeiden tauko
valikon yli (`stream_paused` säilyy, V-186) ja viimeisenä häviö (yliannos) kirjastossa: kirjasto ja Kajaani kiinni, herätys kotona
(`_rikos_loppu` → `_lose_kajaani` kuten `rikos/yliannos.gd`, V-263). Virhepelin väärä levy valitaan niin, ettei se ole teknoa eikä EI LÖYDY (V-265). Kuvat `_kj_talo`, `_ovi`, `_aloitus`, `_puhelin`, `_puhelu`, `_kortisto`, `_keltainen`, `_juonto`,
`_loppu`, `_pomo`, `_huono_juonto`, `_huono_loppu`, `_kajaani_lopussa`, `_kajaani_esc`, `_kirjasto_esc`, `_kirjasto_wasted`, `_kirjasto_wasted_aamu` ja `_dj_koottu`. Peli etenee testissä
`advance`-askelin (`bot`).
`--scene=teatteri` (`tools/testit/teatteri.gd`): kaupunginteatterin lavamies (`teatteri_game.gd`). Tarkistaa oven
E-paikan ja vihjeen, kiinni klo 12, talo- ja ovikuvat, aloituksen, rajauksen (`unproject_position`: näyttämöaukon
reunat ja lavamies ruudulla, lavamies ≥ 60 px), läpimenot (`Asento.solids` alussa, köyden vedossa ja ukkospellillä),
ohjelmoidun lavamiehen koko näytöksen (`walk_to`, `press`, `hold_dir`: 9/9 vihjettä ajallaan, ei virheitä, kankaat
oikeissa tiloissa), palkan, sivutehtävän, tallennuksen ja kerran päivässä. Erillinen virhepeli: väärä köysi, liian
aikainen ukkonen, väärä esine ja tuomatta jäänyt kirje (tulos < 0,6). Kuvat `_tt_talo`, `_ovi`, `_aloitus`,
`_esirippu`, `_poyta`, `_poyta_valinta`, `_ukko_vihje`, `_ukkonen`, `_koysi`, `_pimea`, `_kuu`, `_alas`, `_loppu`,
`_kumarrus` ja `_ruusut` (loppukumarrus: näyttelijät ruudulla, esirippu auki), `_huono_kuu` ja `_huono_loppu`. Peli etenee testissä `advance`-askelin (`bot`).
Lavan ulkonäkö: `aja.sh tscn tools/testit/minihuoneet_kuvat.tscn --vain=teatteri --lapi` kuvaa pelin kameran viidessä tilassa (esirippu,
tupa, pöytä, metsä, kumarrus) ja 24 lisäkuvaa sekä tarkistaa läpimenot asemilla, polulla juosten, köysien vedossa ja odotuspaikoilla.
`--scene=tervahauta` (`tools/testit/tervahauta.gd`): mökin tervahauta (`tervahauta_game.gd`, `mokki.gd _build_terva_site`).
Nopeasti: `aja.sh scene tervahauta --nopea` piirtää ruudun vain kuvia varten (`main.gd`, `RenderingServer.render_loop_enabled`; testin `_snap`
tai apuri `tools/testit/ruutu.gd` (`kuva`, `otos`) kytkee piirron ja 3D-maailman hetkeksi. Kaikki pelin sisällä ajettavat testit
(`--scene=…`) toimivat näin, ja uudetkin kuvat otetaan apurilla: suora `get_viewport().get_texture()` tallentaisi `--nopea`-ajossa harmaan kuvan), mikä lyhentää ajoa huomattavasti ilman näytönohjainta. Osat `--osa=paikka` (paikka metsässä: tasainen maa, aukio ilman puita, Santun reitti mökiltä, merkki karttaan ja tallennukseen, kuvat
`_th_metsa_*` ja `_th_kartta_*`), `--osa=peli` (kasaus, peite ja sytytys kuvina) ja `--osa=vahti` (kasaus ilman kuvia, vahti ja tulokset kuvina) voi ajaa rinnakkain omilla `AJO_KANSIO`- ja `TMPDIR`-kansioilla.
Tarkistaa myös, että multapohja on kokonaan ruudulla ja maan päällä, ja kävelyn (sivuaskel `_th_kavely_sivu`, haudan takaa
`_th_kavely_takaa`, kävelyrenkaan raja ja Santun este).
Tarkistaa paikan ja E-vihjeen, aloituksen ja rajauksen (`unproject_position`: kasan huippu, tyvi ja tynnyri ruudulla, kasa yli 30 %
ruudun leveydestä), ettei uloimpaan kerrokseen voi pinota ennen sisintä, kaikki 22 kantoa ja 18 turvetta sekä kantojen latvat
peitteen sisällä, sytytyksen, kuuman (liekki, tähdätty turve jäähdyttää tuplasti) ja kylmän (tukkeutunut ilmareikä, tähdätty
tökkäys kuumentaa tuplasti), botin vahdin (terva kertyy), valmiin tuloksen (≥ 30 l), palkkion, poltetun haudan ja kerran
päivässä, lopetuksen ennen sytytystä (päivä ei kulu), paloi (puolet) ja sammui (kertynyt) sekä tallennuksen. Kuvat
`_th_paikka`, `_alku`, `_kasa_puoli`, `_kasa_valmis`, `_peite_puoli`, `_peite_valmis`, `_sytytys`, `_vahti_alku`, `_vahti_kuuma`,
`_vahti_kylma`, `_vahti_hyva`, `_vahti_yo`, `_tulos`, `_poltettu`, `_tulos_paloi`, `_tulos_sammui`. Vahti kestää 64 s pelin aikaa,
joten ajo vie n. 5–10 min ohjelmistopiirrolla (`GODOT_AIKARAJA=1500`). Kuvia ottavaan ajoon tarvitaan näyttö (xvfb-run).
`--scene=kaarmetanssi`: Titty Twisterin käärmetanssija (`kaarmetanssi.gd`, `pyyttoni.gd`): kuvat edestä, sivulta ja
ylhäältä neljästä tanssin hetkestä (asento A, B ja siirtymät) ja lähikuva käärmeen päästä. Käärme on köysi luurangon
avaruudessa: häntä ja kaula kiinteillä kierteillä kyynärvarsien ympäri, väli pehmeillä tukipisteillä olilla ja niskassa
ja vartalon kappaleiden pinnalla (`Lapimenot.parts`), pää ohjattu kuutiollisella Bézier-kaarella katsesuuntaan.
Sen jälkeen riisuminen ja tupsuliike (docs/tupsut.md, `tools/testit/tupsut_testi.gd`; riisuminen alkaa tanssin ajassa
15 s, vanhojen kuvien jälkeen). Kuvat `_riisu_0_ennen`, `_riisu_1_kurotus`, `_riisu_2_solmu`, `_riisu_2_solmu_sivu`,
`_riisu_3_auki`, `_riisu_4_pyoritys`, `_riisu_5_heitto`, `_riisu_6_lento`, `_riisu_7_lattialla`, `_riisu_7_lattialla_lahi`,
`_tupsut_<edesta|sivulta|ylhaalta|rinta_lahi|rinta_sivu_lahi>_<S>` (S = s riisumisen alusta: 12,0 ja 13,8 propellit,
21,0 samaan suuntaan), `_tupsut_riippuu` (rauhallinen jakso) ja `_tupsut_debug` (törmäyspallot, vatsan taso,
käsivarsien kapselit). Rivit ja rajat (TESTI VIKA, jos ylittyy): `TUPSU peitto ruuduissa` (joka ruudussa riisumisesta
alkaen ja joka kuvassa: yläosa piilossa => laput näkyvissä), `TUPSU peitto` (marginaali vähintään 9,5 mm, läpi 0,
irti 0), `TUPSU kiinnitys` (helmi vs. CPU-skinnaus alle 0,2 mm), `TUPSU tila` (propellit: molemmat vähintään
1,5 kierrosta/s vastakkaisiin suuntiin; samaan suuntaan: sama etumerkki), `TUPSU ruudunpäivitys` (synteettinen säännöllinen
heilunta 1,2 Hz / 14 mm, vain lapun kartio esteenä, ajettuna 30, 60 ja 144 Hz:n ruuduin: keskikulman ero enintään 15 % tai 1°), `TUPSU rako` (iho ja käärme ei negatiivinen), `TUPSU hyllyntä paikallaan`
(tanssi pysäytetty: vaihtelu alle 0,5 mm), `RIISU kädet` (kämmenen keskikohta lähimmillään 12–70 mm vartalon pinnasta solmun aikana, Lapimenot-kappaleista, ei käden
läpimenoja `Lapimenot.mittaa`), `RIISU käärme` (keskiosa alle 0,3 m niskasta, runko yli 0,75 m:n korkeudella) ja
`RIISU rekvisiitta` (yläosa laskeutunut lavalle 0,1–0,5 m etureunasta). Video: `KAARME_VIDEO=1 KAARME_RIISU=3
GODOT_AIKARAJA=1200 tools/testit/aja.sh --video scene kaarmetanssi` (riisuminen 3 s:n kohdalla, kamera vaiheiden
mukaan, 26 s). `KAARME_RIISU=<s>` toimii myös pelissä: riisuminen alkaa s sekuntia esityksen alusta.
Hitaalla koneella (ohjelmallinen piirto, alle 15 ruutua/s) aja `--kiintea`: tupsujen simulaatio laskee ruudussa enintään 16
askelta (1/240 s), joten hitaissa ruuduissa tupsut hidastuvat tanssin kelloon nähden, ja `TUPSU tila` jää propelleissa alle
1,5 kierroksen/s (V-390). Heitetyn yläosan lento (`bikini_rekvisiitta.gd`) jakaa ruudun ajan 1/60 s:n osa-askeliin, joten
se ei hidastu.
Rivi `KAARME SYVYYS vapaat … pinnatut … mm` on suurin läpimeno kappaleisiin tanssin aikana (`pyyttoni.gd syvyys`);
lähtötaso 55 ja 88,4 mm (suurin mitattu 2026-12-22, `main.gd KAARME_SYVYYS_MM`), TESTI VIKA, jos yli 2 mm syvemmällä. Luku vaihtelee
ajosta toiseen (30–54 ja 38–88 mm) tanssijan satunnaisen lepoasennon vaiheen mukaan; samalla vaiheella kuristusta varten tehty
muutos ei muuttanut tanssia (vanha ja uusi koodi rinnakkain kolmella vaiheella: samat luvut 0,1 mm:n tarkkuudella).
Kiinteät pisteet lasketaan mukaan, ja syvyys on karkea (V-303): se on regressioraja, ei ihon läpimeno.

`tools/testit/tanssi_studio.tscn` (docs/tanssi.md): lavaesityksen koreografia ilman baaria (Tiffany ja käärme lavalla
tangon edessä, oma kello). `tools/testit/aja.sh --kiintea tscn tools/testit/tanssi_studio.tscn [--alku=0] [--loppu=50]
[--vali=0.5] [--kulma=edesta|sivulta|34|takaa] [--riisu=<s>]` ottaa kuvat tasavälein ja mittaa joka ruudusta: ranteen
kiihtyvyyden huiput (`STUDIO nykiminen`, TESTI VIKA yli rajan), nivelrajat, kehon läpimenokorjaukset, jalkapohjien
liukuman ja tankokävelyn tukijalan liikkeen (`STUDIO tankokävely: tukijalan suurin liike`). `--video` (ja `aja.sh
--video`) tekee videon, kamera kiertää. `--ohjelma=kabinetti` tanssii kabinetin tanssivaiheen ohjelman ilman käärmettä.
Nykäyksistä tulostetaan 12 suurinta. Muuttujat `STUDIO_JALJITA=t0,t1` (ruutukohtainen jälki; lukee luut kesken
ruudun ja muuttaa tuloksia), `STUDIO_KASI`, `STUDIO_LAPIMITTA`, `LAPIMENOT_LOKI=1`.

`tools/testit/tanko_temppu.tscn` (docs/tanssi.md): amatööri-illan tankoesitys alusta loppuun. Kaksi ensimmäistä liikettä
ajallaan (kävelyssä lasso kuvaksi: `lasso`, `lasso_edesta`, `lasso_sivulta`, läpimenot), kolmas tahallaan ohi:
vahinkotemppu kuvina `temppu_<s>` (potku, kärrynpyörä, risti, pudotus, poseeraus) ja rististä `temppu_2.00_*` ja
`temppu_3.60_*` (edestä, sivulta, takaa, ylhäältä, haara), kiinteät läpimenot (`Asento.solids`) joka kohdassa, ranteiden
kiihtyvyys hahmon avaruudessa (TESTI VIKA yli 150 m/s²), nivelrajat (`NIVEL_LOKI=1`) ja lopputila (ote, liike,
juomarahat, pystyssä). Lopuksi loput liikkeet ajallaan kumarrukseen (`TEMPPU jatko`-rivit vaiheittain). `--video`
tekee koko esityksestä videon. `TEMPPU_JALJ=1` tulostaa käsien paikat tempun alusta.

`--scene=kaarme_kuristus` (moduuli `tools/testit/kaarme_kuristus.gd`): Maken kuristus Titty Twisterissä alusta loppuun:
1 laukaisuehdot (klo, päivä, busy, tanko, ajastin, sammumissuoja), 2 ennakko ja kierre (`KUR siirtymä`- ja `KUR kierre`
-rivit: ihon läpimeno enintään 5 mm paistetusta verkosta `pyyttoni.gd syvyys_iho`, kierroksia vähintään 1, venymä,
kierrosten väli, nopeus, kämmenten rako), 3 vastaamatta jättäminen (Rami), 4 poistuminen kesken ja uusi päivä, 7 happi
loppuu ja luovutus, 5 pelastus botilla ja ohjaimen säännöt (`KUR RAJAUS`: kaula keskellä, kierre 85–165 px, päät ja
käsi ruudulla; `KUR KESTO`), 6 palkinnot, alennus tiskillä, reppu ja tallennus, 8 ennakko kesken lavaesityksen
riisumisen (`KUR kesken riisumisen` -rivit: solmulla keskeytetty riisuminen perutaan ja yläosa jää päälle, kädessä oleva
yläosa heitetään lavalle ja laput näkyvät, kädet palaavat alle 2,5 m/s, kierteet takaisin kyynärvarsille, joka ruudussa
yläosa piilossa => laput näkyvissä; kuvat `_kur_riisu_<solmu|kadessa>_<ennen|paluu|jalkeen>`), 9 kabinetti
(`kabinetti_show.gd`): kaikki yhdeksän vaihetta pysäytetään (`test_pysayta`), ja joka vaiheessa kuva ja lähikuvat
(`_kur_show_<vaihe>*`), `Asento.solids` molemmille ja `seat_report` istujalle; tanssivaiheesta (tanssikeho) koko
vaiheen ajan ranteiden kiihtyvyys hahmon avaruudessa (enintään 150 m/s²) ja läpimenot puolen iskun välein
(`KUR tanssi`, `_tanssi_seuranta`); kämmenen rako yläpuuhun (`KUR selkänoja`)
ja käsinojiin (`KUR käsinoja`) −4…25 mm, yläosa kädessä ja laput näkyvissä, yläosa istujan päässä (`KUR hattu`),
tupsut (`KUR tupsut`: propelleina vähintään 1,5 kierrosta/s vastakkaisiin suuntiin, sitten samaan suuntaan, lappujen
peitto `coverage` marginaali vähintään 9,5 mm, läpimenot), poskisuukon ihon rako 5–30 mm, valinnan näppäinohje asetuksista, "jää" (VARATTU, musta alateksti, kello +60, legenda,
Ramin repliikki, mielihyvä, stressi, paluu, ei jääneitä solmuja) ja toinen kerta (alku tuolista, ohitus alle 3 s, "kiitä",
+30 min). Testin oma sisältövahti (`KUR SISÄLTÖ`, `process_priority` 1000) tarkistaa joka ruudun aktiivisen kameran,
myös testin lähikuvat: alaosa näkyvissä, ei Genitals-verkkoa ja yläosatta laput näkyvissä; show'n oman vahdin rikkeet
lasketaan myös (vahti korjaa asun joka ruudulla, rikkeeksi lasketaan vain ruutu, jolla tanssija näkyy, ja syy tulostuu
riville `KABINETTI SISÄLTÖVAHTI`). Kabinetin hahmojen nivelrajan rajaus (`Nivelet._logged`) on vika.
Kuvat `<polku>_kur_*.png` (noin 75). Ympäristö: `KUR_OSAT=2,5` ajaa vain osat,
`KURISTUS_VIDEO=1 tools/testit/aja.sh --video scene kaarme_kuristus` tekee videon hälytyksestä pelastukseen ja kabinetin
loppuun ("jää") botin pelaamana; sisältövahti on päällä myös videossa. `KURISTUS_VIDEO=kabinetti` videoi vain kabinetin
esityksen.
Käärmeen kierre: kaulan, hiusten, hartioiden ja rinnan pinta mitataan kerran paistetusta verkosta kulma- ja korkeustauluihin
(`pyyttoni.gd _mittaa_kaula`, noin 80 ms), joissa putken säde on mukana; kierre on venymätön spiraali, joka sulkeutuu ja kuoriutuu.
`KAARME_LOKI=1` tulostaa taulut.

`--scene=amatoori_asu`: amatööri-illan esiintymisasu (`amatoori_asu.gd`, `shaders/nahka.gdshader`): Titty Twisteriin,
lavalle (`_on_kbaari_acted("lava")`), tarkistaa baarimikon repliikin "Esiintymisasu tulee talon puolesta." (kupla ja
tankopelin kerronta), asun osat esityksen hahmolla (Nahkaliivi, Munakuppistringi, Koppalakki, Pilotit; ei
sukuelinverkkoa) ja että kävelijä on piilossa. Kuvat edestä, sivulta, takaa ja 3/4 (`_edesta` … `_34`) ja lähikuvat
(`_lahi_pussi_*`, `_lahi_takanauha`, `_lahi_lakki_*`, `_lahi_lasit*`, `_lahi_liivi_*`; tankopeli pysäytetään
hetkeksi). Jokaisesta kuudesta liikkeestä (kävely, keinahdus, tuulimylly, kiipeäminen, liuku, loppuposeeraus) läpimenot
neljästä kohdasta (`AmatooriAsu.lapimenot`: asun ulkopinta ihon takana tai raaja asun ja ihon välissä, toleranssi
1,5 mm; kapeat osat haaran alla ja pakaroiden välissä saavat painua 9 mm; `AmatooriAsu.paa_lapimenot`: koppalakin ja
lasien ulospäin osoittava pinta pään ihon tai tukan sisällä, neljän lähimmän pintapisteen tasoista) ja kuva
`_liikeN_<nimi>`. Baarimikon kupla piilotetaan ennen kokokuvia, ettei se peitä hahmoa. Intron juonto ei saa näkyä
liikkeen 1 alettua (kerrontajono tyhjenee liikkeen alussa, lipsahduksessa ja lopussa). Lopuksi kävelijällä ei asua,
`Looks.player()` ennallaan ja tallennuksessa ei asua (tallennus palautetaan). TESTI VIKA -rivit: repliikki, asu,
läpimeno liikkeittäin (asu, lakki, lasit), juonto liikkeen aikana, liikkeet kesken, oma ulkonäkö. Avoimet: V-347,
V-348, V-360.
`tools/testit/aja.sh tscn tools/testit/amatoori_asu.tscn`: sama asu neutraalissa valossa ilman baaria: rakennusaika
(ensimmäinen ja välimuistista), asennot (seisonta, kävely, hyppy, tanssi, isku, kaatuminen ja maassa, `Death01`) ja
tankopelin kuusi liikettä; jokaisesta läpimenot luittain (rivit `ASU <asento>`, syvimmät lepopaikkoineen) sekä lakin
ja lasien läpimenot (rivit `ASU <asento> Koppalakki`/`Pilotit`), kuvat edestä, sivulta, 3/4 ja haarasta sekä syvimmän
läpimenon kohdasta (`<asento>_pahin`), lähikuvat pussista, takanauhasta, lakista, laseista ja liivistä. Tankoliikkeistä
lisäksi koko hahmo edestä, sivulta ja ylhäältä (`tanko_liikeN_edesta`, `_sivulta`, `_ylhaalta`; ylhäältä kuvan yläreuna
on hahmon etusuunta) ja kumarrus (`tanko_loppu`); loppuposeerauksen (liike 6) ja kumarruksen etusuunnan pitää osoittaa
pelin kameraan eli yleisöön (rivit `ASU tanko liike 6` ja `ASU tanko loppu`, TESTI VIKA alle 0,5). `NIVEL_LOKI=1`
tulostaa NIVELRAJA-rivit jokaisesta liikkeestä erikseen (muistio tyhjennetään liikkeen alussa, rivi `ASU tanko liike N alkaa`). Pelkkä tankopeli: `--vain=tanko`; kuvat
`tanko_liikeN_kasi_r_*` ja `_kasi_l_*` näyttävät otteen tangosta läheltä, ja rivit `ASU tanko_liikeN ote_r` sormien raot (mm).

`tools/testit/aja.sh tscn tools/testit/mummo_kuvat.tscn` (nopea ajo `--vain=huitaisu`): K-Marketin mummot penkillä ja rollaattorimummon
huitaisu vaiheittain, joka vaiheesta lähikuva kädestä. Tarkistaa, että keppi pysyy kämmenessä (rivit `KEPPI`), lyönti osuu
paikallaan seisovan päähän eikä osu perääntyneeseen.

`--scene=ralli --osa=ajo [--auto=0..2] [--taso=1.0] [--lyhyt=1]` (`tools/testit/ralli.gd`): botti ajaa koko Vaala–Jaalanka-rallin
nopeutettuna (väliajat kilometreittäin, osumat, palautukset, purku; ohjelmistopiirrolla vain `aja.sh --headless`, muuten 150 s ei riitä); `--osa=kuvat`: autonvalinta, ohjaamo, takakuva, sauma kylän
karttaan, hidaste, maali ja Ihme; `--osa=paikat "--kohdat=nimi:x:z:korkeus:kohde_x:kohde_z:kohde_korkeus:fov;..."` kuvaa
kartan vapaavalintaiset paikat (korkeudet maasta, esim. hautausmaan kappeli). Mittaa aina, ettei maasto nouse tien läpi. Kartan data `assets/ralli` leivotaan komennolla
`python tools/kartta/ralli.py --cache <välimuisti>` (n. 2 min, ks. `tools/kartta/LUEMINUT.md`).

Rallin ohjaamo (`scripts/ralli_ohjaamo.gd`): joka autolla on oma kojelauta (Lada 2105/2107, Volvo 240, Saab 900). Nopeus- ja kierroslukumittarin
neulat ovat verkkoja ja liikkuvat, soittimen näytöllä rullaa biisin nimi, ja pehmonopat ja tuoksukuusi (`scripts/auto_koristeet.gd`) heiluvat
kiihtyvyyden mukaan. Kuljettaja on pelaajan oma hahmo, jonka pää piilotetaan ohjaamokuvassa (`nayta`). Kädet kulkevat ratin mukana 0,5 rad asti,
ja isommassa käännöksessä ratti liukuu käsissä. Painatukset piirretään komennolla `python3 -I tools/ralli/mittarit.py assets/ralli/mittarit.png`;
keskipisteet, säteet ja kulmat ovat samat kuin `MITTARIT`-taulussa. `Vehicles.ilman_rattia = true` jättää korista pois tavallisen kojelaudan,
ratin ja peilin. Kuvat ilman rallia: `tools/testit/aja.sh tscn tools/testit/ohjaamo_kuvat.tscn [--vain=lada]`. Muiden autojen kuljettajien ote
ratista: `ratti_kuvat.tscn`, ja `-- --osa=mitta` (käy `--headless`) mittaa joka autosta neljällä kuskilla ja ratin kulmilla ±0,5 rad, että käsi
on kehällä (alle 5 mm) ja kyynärpää ranteen alapuolella (`Vehicles.RATTIOTE_VINO`); Timon Civic matkustajineen: `civic_kuvat.tscn` (kuvat `kuski_*`).

`--scene=karaokeaito --paikka=siitari|taneli|olohuone` (`tools/testit/laulupaikat.gd`): karaoken laulupeli joka paikassa.
Botti laulaa kaikki kappaleet puhtaasti ja lisäksi yhden epävireisesti ja yhden humalassa; mittaa tuloksen, lauluväylän
tason, sävelen väännön ja käden etäisyyden mikkitelineeseen (kuvat `_valikko`, `_oma_*`, `_seppo_*`, `_kaduilla_*`,
`_olohuone_vuoroN`). `--scene=karaokesim`: vaikeus ihmismäisellä botilla kolmella taitotasolla (ei kuvia). Uusi paikka
antaa `laulu_paikka()`-tiedot (`siitari_interior.gd`) ja `yleiso_mukana()`-metodin sekä `hurma`-muuttujan.

`--scene=kajaani_baarit`: Kajaanin baarit 1999 sisältä (Domino, Marilyn, Kympin paikka, Titty Twister, Asemanbaari; `--vain=domino,marilyn` ajaa osan, joten baarit voi jakaa rinnakkaisiin ajoihin): kadun E-pisteestä sisään (tila `in_kbaari`), yleiskuva ja lähikuvat pöydästä ja tiskistä, tiskiltä ostos (rahat vähenevät), istujien läpimenotarkistus (`Asento.solids`), jakkaroiden istujat istutettu `Seat.spot`in ja `Pose.sit`in kautta (kuvat `_domino_jakkara_koottu`, `_titty_twister_jakkara_koottu` edestä, sivuilta, ylhäältä ja takaa), Titty Twisterissä lauantaina amatööri-ilta kielletty, tanssijan törmäyskappale siirtyy hänen mukanaan, tankotanssi (`tanko_game.gd`) painalluksin rytmipalkin keskellä ja sen loppu tallentaa, kuva jokaisesta liikkeestä, ja ovesta takaisin kadulle oven eteen (kuvat `_<baari>`, `_<baari>_poyta`, `_<baari>_tiski`, `_<baari>_osto`, `_tanko_alku`, `_tanko_liikeN`).

`tscn tools/testit/hinnastot.tscn`: baarien liitutaulujen hinnat samat kuin kassan (`main.gd KAJ_TISKIT`, `SIITARI_MENU`) ja kuva tauluista (Kympin paikka, Asemanbaari, Siitari); pienoispelin taulu (`bar_game.gd`) lähdekoodista.

`--scene=ammunta`: kertausharjoituksen ammunta (`tools/testit/ammunta.gd`): aikaikkuna, varustus, kolme tulitehtävää (300 m ja 150 m makuulta, 50 m pystystä) tuulen korjauksella, taulu ja ruodut, hyvästä mitali ja ohi ammutusta huuti, rikkeet (ilman kuulosuojaimia, ennen TULTA), makuu- ja pystyasennon läpimenot (Asento.solids) ja kuvat `_am_*`. Pelkkä asento (n. 30 s): `tscn tools/testit/ammunta_asento.tscn` sovittaa kaikille ampujille poskituen makuulta ja pystystä, mittaa silmän etäisyyden tähtäyslinjasta (raja 3 cm), tarkistaa läpimenot ja ottaa lähikuvat. `--scene=sulkeiset [--ohjelma=0..4]` (`tools/testit/sulkeiset.gd`; ilman valintaa kaikki viisi ohjelmaa; `--ei-kuvia` mittaa ruutuajat ja kameran nykimisen ilman kuvakaappauksia, `--nyky` lisää 110 ms:n nykäyksiä ja `--pelkonen` pakottaa Pelkosen kääntymään ensin väärin): aikaikkuna, koko kulku oikeilla vastauksilla, ennakointi ja väärä liike virheinä, rivi palaa paikalleen, lepoasennon läpimenot ja palkinto, kuvat `_su_*`.
`--scene=tarina_tila` (`tools/testit/tarina_tila.gd`, #157): tarinan tila ([tarinarunko.md](tarinarunko.md) "Tila pelissä"). Uusi peli
(näytös 1, ei lippuja, luottamus 0, vain luku "1. Arki", tarinarivillä ei "Vaala" eikä "Kajaani"), mittarien rajaus ja näytös vain
ylöspäin, tallennuksen kierros (`main._save_game` ja lataus uuteen `Quests`iin: rivi `TT kierros: … sama=true`) sekä vanhat tallennukset
ilman `[tarina_tila]`-osiota (alku; Arki tehty → Kaisua kesken; Arki ja Kaisua tehty → luku 3 näkyy, sen ensimmäinen rivi vasta Santun vihjeestä, eikä Vaala näy; Vaala tehty
ilman Kaisuaa → näytös 2, Kaisua ja Tynnyrisauna "(ohitettu)"; `first:kajaani` → näytös 3). Arki ja Kaisua tehty näytöksessä 1: Vaala
vain lukkorivinä eikä Vaala-vihjettä; näytöksessä 2 Santun Vaala-vihje (`siitari`). Regressio: `kaisua_peli`, `tervahauta`,
`mega_manta`, `ammunta`.
`--scene=mokkiajoalue`: mopon ajoalue kuvaksi (`_maski`) ja maastoajo: tieltä metsään 20–90° kulmassa ajettu mopo käy
ajoalueen ulkopuolella (`TESTI VIKA maastoajo` jos ei, 60–90°), ei aja veteen, ja tien näytepisteistä kuusi reittiä rantaan:
yksikään ei saa päätyä veteen ja ainakin yhden pitää päästä alle 8 m:n päähän rannasta (puunrunko voi pysäyttää suoraan
päin ajavan). `_surf`-arvo `SURF_ESTE` (3) merkitsee rakennukset ja pienet esteet maastoajolle (`DRIVE_CACHE_VERSION` 8).
`--scene=metsa_poiminta --nopea --osa=<osa>` (`tools/testit/metsa_poiminta.gd`): marjojen ja sienten poiminta. Osat voi ajaa
rinnakkain omilla kansioillaan: `paikat` (vanhat 12 paikkaa ennallaan, hillat soilla, sappitattien arvonta, kasvu, tallennus,
kartat ja reppu), `poiminta` (kello, hyttyset ja myrkky, poimuri ja käsin, hillasuo), `sienet` (tuoksu, haku katsomalla ja
seisomalla, lähikuva, otto ja jättö), `kamera` (poimijan oma kamera jokaisella paikalla: 5 m:n aukossa ei ole puita, `mokki.gd
FORAGE_AUKIO`) ja `ostajat` (karvas pannullinen, Eila, Toivo ja lajittelu). Rivit `MP`, kuvat `_mp_*`.
`tools/testit/aja.sh tscn tools/testit/metsan_antimet.tscn`: poimintapaikkojen, lähikuvan tattien ja poimurin mallit ilman peliä
(kolmiot ja rakennusaika, rivit `MA`).
`tools/testit/aja.sh tscn tools/testit/puheikkuna.tscn`: keskusteluikkunan sovitus (`dialogue_box.gd`) pitkillä repliikeillä,
hintariveillä ja 19 valinnalla: jokainen teksti ikkunan sisällä ja ikkuna ruudulla. Rivit `PI`.
`--scene=mokkimarjat` (logiikka): mökin marja- ja sienipaikat kävelyalueella, sienen ja marjojen poiminta (A/D-tahti) koriin ja
ämpäriin, astioiden rajat (ämpäri 8 l, kori 4 l), raa'at sienet eivät ole syöntivalikossa, paisto kesäkeittiön pannulla (kylmänä E
lisää halon, kuumana E paistaa korin, kello +15 min), kauppa-auton Eilan osto (hinnat, 4 l:n päiväraja) ja mustikkapiirakka
seuraavana päivänä (luottamus +2). Rivit `MARJA`. Tallennus palautetaan lopuksi.
`--scene=valikko_peru` (`tools/testit/valikko_peru.gd`, logiikka): esinevalikon (`item_menu.gd`) peruutus Q:lla oikealla
näppäinpainalluksella. Kumisaappaat mökissä (E matolla, Q, kävely) ja sitten jokainen valikkotila: tilat luetaan `main.gd`:n
koodista (`_menu_mode = "..."`), joten uusi valikko tulee mukaan itsestään. Valikko kiinni, ohjaus takaisin, sisätila vapaa.
Rivit `VP`. Valikon rivin kolmas arvo `false` (`["kisa", "Kisa …", false]`) näyttää rivin himmeänä, eikä sitä voi valita.
`tools/testit/aja.sh --headless scene mokkipyora` (`tools/testit/valintapyora.gd`, noin 1 min; kuvat `scene mokkipyora --nopea`): valintapyörä oikeilla näppäin- ja
hiiritapahtumilla: napautus ja pito, hidastus ja paluu, kahdeksan valintaa, klikkaus, peruutukset (keskelle, Esc, ikkunan vaihto), rulla, puuttuvat
tavarat, kamera paikallaan, kävely, mopo, sisätila, vaihdettu näppäin ja vanhat tallennetut näppäimet. Rivit `PYORA`. `scene mokkipyora_paikat`: sama Kaisuan traktorissa ja Kajaanissa.
`tools/testit/aja.sh --headless scene mokkiliikkuminen [--osa=kavely|mopo|hiiri|asetukset]` (`tools/testit/liikkuminen.gd`, osa noin 1,5 min): kävely kameran suuntaan (WASD, kääntymisaika,
kamera paikallaan, paluu taakse), FPS-näkymä, vanhat kävelytavat, juoksun lukitus, hyppy, C, kuorma, mopon pehmeä ohjaus ja vanhojen asetusten siirto. Ilman `--headless`
hiiri lukitaan oikeasti: silloin testataan myös hiirellä ohjaaminen (X, *Hiiri ajossa*), oikea nappi, herkkyys eri ikkunan ko'oilla ja otetaan kuvat (`--ei3d`: oikea hiiri ilman 3D-kuvaa, nopea). `scene mokkiliikkuminen_vene` ja
`mokkiliikkuminen_ralli`: muskeliveneen ja ralliauton kamera. Rivit `LIIKE`. Uusi ajoneuvo: `CamCtl.ajossa = true` ennen `update_camera`-kutsua, näppäinkääntö `CamCtl.pehmea`:lla, hiiriohjaus `vehicle_steer` ja `turned`; oman
kameran ajoneuvo käyttää `CamCtl.kierra`:a tai `ajokatse`:tta. Lukitun hiiren liike luetaan aina `CamCtl.liike(event)`:llä, ei `event.relative`:sta. Jos testi kääntää kävelijää A:lla
ja D:llä, aseta ensin `Settings.values["walk_mode"] = 1`.

`tools/testit/aja.sh [--headless] scene mokkilopetus [--osa=saannot|pelit]` (`tools/testit/lopetus.gd`, alle minuutti osaa kohden): minipelien yhteinen lopetus oikeilla näppäimillä: pito, kesken päästetty
pito, tulosruutu, oma näppäin, kirjoittaminen, Esc ja *Lopeta minipeli*; peleinä halonhakkuu, pihapingis, tikka ja huussi. Käy läpi myös koodin: yksikään peli ei saa lukea Esciä tai
lopetusnäppäintä itse (poikkeukset perusteluineen listassa `SAA_LUKEA`). Ilman `--headless` kuvat ohjerivistä, mittarista ja tauosta (`--nopea`). `scene lopetus_vaala`: uintikilpailu ja lavatanssit. `--osa=mokki|kajaani|varuskunta|vaala`: lähes kaikki minipelit vuorollaan (lista `KAIKKI`; uusi peli lisätään siihen). Rivit `LOPETUS`.

**Uuden minipelin lopetus** (`scripts/lopetus.gd`, autoload `Lopetus`): peli kysyy `_process`:ssa joka ruutu `if Lopetus.pyydetty(kesken): ...lopeta`. `kesken` on `true`, kun peliä pelataan (F pidetään
pohjassa 0,5 s), ja `false` ennen alkua ja tulosruudussa (painallus riittää). `kota_minigame.gd`:n perilliset vastaavat `_peli_kesken()`:llä, ja `_lopetusnappain()` on `false`, kun näppäimillä kirjoitetaan.
Peli lisätään ryhmään `minipeli` (Esc avaa tauon). Lista tai kuva, jonka Esc sulkee, on ryhmässä `esc_oma`. Ohjeriville tulee `Lopetus.cap()`, josta `hint_bar.gd` piirtää näppäimen ja mittarin. Ajastin
pelissä on `create_timer(x, false)`, jotta se seisoo tauolla. Testissä lopetus: `await load("res://tools/testit/pida.gd").f(get_tree())`.
`tools/testit/aja.sh [--headless] scene mokkiohjerivi` (`tools/testit/ohjerivi.gd`, noin minuutti): ohjerivillä hiiri ensin ja näppäin toisena, hiiri vain silloin, kun sen nappi toimii, omat näppäimet
ja puhevihje. Ilman `--headless` (`--nopea`) myös oikea klikkaus ja kuvat kaikista hiiren kuvista. `mokkilopetus --osa=mokki|kajaani|varuskunta|vaala` tulostaa jokaisen pelin rivin (`OHJERIVI`) ja
vertaa ikkunassa (`--ei-kuvia ... --nopea`) ohjeen hiiren nappia hiiren oikeaan lukkoon (`Settings.hiiri_nyt`). Kaksi ikkuna-ajoa samalla X-näytöllä kilpailee hiiren lukosta: aja ne eri näytöillä tai peräkkäin.
`tscn tools/testit/kuvakirkko_kuvat.tscn --osa=oikea` ja `karhukatko_kuvat.tscn --osa=oikea`: hiiren oikea nappi nostaa kiikarin ja etsimen (`Ohjerivi.oikea_nostaa`).

`tools/testit/aja.sh [--headless] scene mokkisyote [--osa=asetukset|ohjain]` (`tools/testit/syote.gd`, noin minuutti): yhteinen syötekerros `scripts/syote.gd` oikeilla tapahtumilla: omat näppäimet,
rulla näppäimillä ja ohjauslevyllä, tauko ikkunan vaihtuessa ja synteettinen peliohjain (kävely, ajo, valikot, kartta, vihko, pyörä, minipeli, napin vaihto). Ilman `--headless` kuvat asetuksista ja ohjaimen ohjeista.
`tscn tools/testit/pelisyote.tscn [--peli=sotku,golf]` (`pelisyote.gd`): 22 minipeliä ilman maailmaa: klikkaukset, rulla, näppäintähtäys, oikea nappi ja ohjain, ja pelin oman muuttujan pitää muuttua.
Hiirellä tähtääminen vaatii ikkunan (kaapattu hiiri): ilman näytönohjainta aja Godot suoraan `--rendering-method gl_compatibility` ja testille `--nopea`. Pelit, jotka tarvitsevat paikkansa, testaa
`mokkilopetus --osa=...` (lista `TEOT`), joka tulostaa myös jokaisen pelin ohjaimen ohjerivin (`OHJAINRIVI`) ja hylkää rivin, jossa on näppäimistön nimiä.

**Uuden minipelin syöte** (`scripts/syote.gd`): peli lukee toimintoja (`interact`, `jump`, `bell`, liikenäppäimet), ja ohjain toimii silloin itsestään. Muu kerrotaan `Syote`:lle:
- **Hiiri pelille:** `Syote.hiiri_peliin(self)` (lukittu hiiri) tai `Syote.kursori_peliin(self)` (näkyvä kursori); toinen parametri `true`, jos hiirellä tähdätään (ohjaimen ohjeissa RT ja LT). Silloin asetusten hiiren napit eivät paina toimintoja, joten lue teko
  `Syote.painettu("interact")` ja `Syote.pohjassa("jump")`. Älä lue klikkausta erikseen `gui_input`:sta: se painaisi toisen kerran. Koko ruudun `Control` on `MOUSE_FILTER_IGNORE`, muuten se syö hiiren liikkeen.
- **Kohteet:** `Syote.osoitettu(kamera, pisteet, säde)` palauttaa kursorin alla olevan kohteen. **Rulla:** `Syote.rulla()` (pykälä) tai `Syote.rullan_veto()` (säätö -1..1).
- **Näppäintähtäys:** `Syote.tahtays(delta)` antaa liikkeen kuten hiiri, `Syote.nappaimet_hiirena(delta)` siirtää kursoria.
- **Ohjain:** poikkeukset vakiolla `OHJAIN` (rooli: toiminto, `"analogi"`, `"ajo"`, `"ristikko": "rulla"`), periytyvissä metodilla `ohjaimen_asettelu()`. Jos peli ei ole ryhmässä `minipeli`, lisää se ryhmään `ohjain`.

**Ohjerivin teksti:** kirjoita `Settings.cap("interact")`; `hint_bar.gd` lisää hiiren napin kuvan eteen (`scripts/nappain.gd`), jos nappi tekee saman asetusten mukaan (`Settings.hiiri_napille`). Jos peli
lukee klikkaukset itse, kerro se: `Settings.cap("interact", "Hiiri vasen")` yhdelle napille tai `_keys.oma_hiiri = {"interact": "Hiiri vasen"}` koko riville; `{}` = klikkaus tekee muuta kuin näppäimet
(esim. kortin valinta). `kota_minigame.gd`:n perilliset vastaavat `_hiiren_napit()`:llä. Hiiren liike on `[Hiiri]`, `[Hiiri sivulle]` tai `[Hiiri pystyyn]` ja rulla `[Rulla]`; ne tulevat ennen näppäimiä:
`"[Hiiri sivulle] tai %s tähtää"`. Viestin lauseeseen `Settings.nappi("interact")` = *hiiren vasen tai E*.
`--scene=nuotio` (`tools/testit/nuotio.gd`): pihan nuotio. Tyhjin käsin vihje eikä tulta, syli halkoja sytyttää (kantamus pois,
paloaika `NUOTIO_SYLI`), lisäys rajaan `NUOTIO_MAX`, liekit, savu ja ääni palaessa sekä sammuminen. Mitataan myös
kaivonrenkaan törmäys neljästä suunnasta ja sorakehän korkeus hiekkaan nähden. Kuvat `_paiva`, `_lahi`, `_ilta`, `_sammunut`,
`_yla`, `_piha`. Rivit `NU`.
`tools/testit/aja.sh --headless tscn tools/testit/tikkakisa.tscn --peli=darts|mokki [--n=60] [--hajonnat]`: tikkakisan tasapaino. Satoja
kisoja ilman piirtoa ihmisen kaltaisella heittäjällä (reaktioviive, rajallinen korjausnopeus, kolme taitotasoa): voitto-osuudet ja
pisteet selvänä ja humalassa aloittaneelle. Huolellisen pitää voittaa 35–65 %. `--hajonnat` tulostaa pisteet heittohajonnan mukaan
(Santun viritys, `darts_game.gd SANTTU_HAJONTA`). `NIVEL_LOKI=1 aja.sh --kiintea tscn tools/testit/kippis.tscn [--vain=1.45]
[--humala=1.0]`: kippiksen liike ruutu ruudulta (käsien hyppäykset, pullon vaihto kädestä toiseen, kilahdus, pullo suulla, omat ja
vieraat läpimenot) ja kuvat vaiheista. `aja.sh scene mokki_kippis [mokki]`: koko kisa pihalla kovassa humalassa: kippikset, Santun
heitot, loppukuva ja sammuminen kisan jälkeen.
`--scene=mokki_tikkatreeni [--vain=darts|tehtavat|mokki|muut]` (`tools/testit/tikkatreeni.gd`, #528): tikan treenitilat. Taulun
valikko oikeilla näppäimillä, vapaa heitto (heitot, summa, keskiarvo), tehtävät ohjatuin osumin (tulos, ennätys, huonompi tulos
ei muuta sitä), treeni Santun ollessa poissa, huojunta humalassa, tallennus ja lataus, F takaisin pihalle ja kisan alku samasta
valikosta. Kaljat, humala, tilat, kisan ennätykset ja Tikkamestari pysyvät ennallaan. Osat ovat itsenäisiä: aja ne rinnakkain
(enintään kolme piirtävää ajoa kerralla, neljä loppuu muistiin). Kuvat `_<peli>_1_valikko` … `_8_ennatykset` ja
`_poissa_valikko`. Rivit `TT`.
`tools/testit/aja.sh [--headless] tscn tools/testit/paivitys.tscn` (#527, noin 15 s): päivitystarkistus päävalikossa ilman pelimaailmaa ja verkkoa,
oma HTTP-palvelin samassa prosessissa. Lupa (Kyllä, Ei, Esc) ennen ensimmäistäkään hakua, uudempi, sama ja vanhempi versio, HTTP-virhe, aikaraja, ei
verkkoa, viallinen ja liian iso tiedosto, vieraat latausosoitteet, ohitettu versio, kerran vuorokaudessa, kanavan vaihto, vastaus kesken pelin,
käsin tarkistus kaikilla tuloksilla, otsakkeet ja "Takaisin"-napin kaksoisklikkaus (ei saa sulkea peliä). Rivit PV, kuvat luvasta, ilmoituksesta, asetuksista ja tuloksista.
Ampumaradan lavastuksessa on pelin yhteinen metsä (`forest.gd load_list`, viimeinen parametri `lohko` = lohkon sivu: laajassa
metsässä tarkat puut piirretään vain kameran läheltä). Kädet pitävät kivääristä `Sotilas.aim_hands`illa: `Ote.tartu` kahvan ja
etutukin ympäri, ja vasen ote liukuu tukkia pitkin taaksepäin, jos käsivarsi ei yllä. Asennot ilman pelimaailmaa (1 min):
`aja.sh tscn tools/testit/ammunta_asento.tscn`.

`--scene=mokkitikka`: molemmat tikkapelit: vihje taulun luona (ei heittoviivalla), pisteytys, heitot ohjelmallisesti loppuun ja
kuva tauluista. Rivit `TIKKA` ja `MTIKKA`.
`--scene=tarina_paapeli` (`tools/testit/tarina_paapeli.gd`, #167, logiikka): näytös I uudesta pelistä mopon avaimiin. Ensikerrat
ja liput asetetaan suoraan vaihe kerrallaan (kohtaukset testaavat `tarina_arki`, `kaisua_luku2`, `tynnyri_*`), ja jokaisen jälkeen
tarkistetaan pääpolun avoin vaihe (`quests.active_step`), päiväkirjan luvut ja avainten ehto (`"luvut"`, vaikka luottamus olisi
100): Arki (ensimmäinen puhe asettaa `ilta_auki` ja `ilta_esitelty`, ei_esta-vaiheet kahvi, halko, kalja ja yö ennen saunaa,
yö `yo_1` ennen löylyjä, löylyt ilman hommapäiviä eivät riitä), Kaisua (heinäketju, Raijan
paalikauppa pakollinen, lisäpellot vapaaehtoisia), Tynnyrisauna (vihje, tarvikkeet missä järjestyksessä tahansa,
kuljetus, korjaus, ensilöylyt), Vaala lukkorivinä, luottamus 0 → avaimet kerran, näytös 2, Vaala auki ja
tallennus. Lopuksi tasapaino: tyypillinen peli oikeilla `main._luottamus`-syillä päivä päivältä ja avainten päivä
(rivi `TP tasapaino`, tavoite 5–7 päivää, tarkistetaan) ja samat päivät markkoina (`TP rahat`: Kaisuan peltojen
pinta-alat pelistä, tyypillinen ja ahkera saldo; tyypillisen on katettava näytöksen II akku ja viikko Gasthausissa,
ahkeran saldo vain tulostetaan, ks. `docs/tarinarunko.md` "Rahat"). Rivit `TP`.
`aja.sh --kiintea tscn tools/testit/pesu_liike.tscn [-- --pesija=helena|sankari|kiulu --siemen=1]` (noin 1 min osaa kohti, osat voi ajaa rinnakkain; siemen = hengityksen vaihe): toisen
pesu (`pesu.gd`: tukka, hartiat ja selän yläosa) ja kiulun heitto (`helena_kohtaukset.gd _heita`) vaatteet päällä ilman pelimaailmaa. Mittaa käsien
hyppäyksen ruudusta toiseen (raja 80 mm), läpimenon (35 mm), kämmenen välin pinnasta ja kiulun kyljestä (25 mm) ja sen, ettei kiulu osu päihin. Rivit PL.
`--scene=helena_hetket` (`tools/testit/helena_hetket.gd`, `-- --osa=lupaus|kiulu|aamu|ilta`): lupauksen halaus Siitarissa, kiulupesu, suihku kaksin (Helenan tulo, mallit, jokainen kohta,
naapurin hana, botti loppuun) ja aamukahvit Kajaanin kämpässä sekä ilta (sängyn valinta, suudelma, valo pois, aamu). Linnan suudelma: `--scene=kajaani_helena`. `aja.sh tscn tools/testit/halaus_kuvat.tscn`:
halaus ja suudelma (`scripts/halaus.gd`) yksinään: vartaloiden läpimeno, kämmenet selän pinnassa ja huulten ero millimetreinä, kuvat viidestä suunnasta.
`aja.sh --kiintea tscn tools/testit/halaus_liike.tscn`: sama liikkeenä ruutu ruudulta (lähestyminen, suudelma, takaisin, irti): jalkojen
liukuma (alle 50 mm), käsivarsi toisen vartalossa (alle 25 mm), päät sisäkkäin (alle 12 mm) ja huulet kohdakkain hengittäessä
(alle 8 mm), filminauha kuvina. Rivit `HL`, mittarit `halaus_mitta.gd`. Otteet riippuvat hengityksen vaiheesta, joten aja muutoksen
jälkeen monta kertaa.
`--scene=tarina_ruutu` (`tools/testit/tarina_ruutu.gd`): ruudun tavoiterivi jokaiselle pääpolun pakolliselle vaiheelle ja tarina luvusta
1 lukuun 8 askel kerrallaan; hommien vapautuminen Kaisuan auetessa (lista, hermot ja arvostelu pois, 5 mk ja maine +1). Uusi
pakollinen vaihe tarvitsee tekstin `quests.gd TAVOITE`:een. Kuvat `_arki` ja `_vapaa`. Rivit `TR`. `--scene=viinakatkot`:
Rosvon ja tynnyrisaunan metsän viinakätköt (paikka, metsä, kompassi ja avaus), kuva jokaisesta. `--scene=ruudun_teksti`
(`tools/testit/ruudun_teksti.gd`): HUD:n näkyvän tekstin merkit, rivit ja osuus ruudusta pihalla, mopolla ja ideaviestissä, rivit `RT`
([tarinan-ohjaus.md](tarinan-ohjaus.md)). `--scene=tavoitteen_merkki` (`tools/testit/tavoitteen_merkki.gd`): jokaisen vaiheen paikka kolmella
kartalla, tavoite kellon mukaan ja merkki kompassissa, tutkassa ja paperikartalla, rivit `TM`.
`--scene=santtu_muistuttaa` (`tools/testit/santtu_muistuttaa.gd`): Santun muistutus, kun tarina on seissyt (`santtu_muistutus.gd`): rivi
joka vaiheella, lasku ja tallennus, huikkaus pihalla ja puhelu Vaalassa, rivit `SM`. Muissa testeissä (`--shot`) Santtu ei muistuta.
Uusi pakollinen vaihe tarvitsee rivin `SanttuMuistutus.RIVIT`:iin. `--scene=paivakirjan_tilanne` (`tools/testit/paivakirjan_tilanne.gd`):
päiväkirjan etusivu kolmessa näytöksessä, tekstien mitat, sanojen rajat loppujen ehtoihin, muutoksen syy ja vihkon merkki, rivit `PT`.
Listaa, hermoja ja häätöä näytöksessä
2 kokeilevat testit luetellaan `main.gd TESTIT_HOMMALISTA`:ssa.
`--scene=tarina_vaala` (`tools/testit/tarina_vaala.gd`, #169, logiikka): luku 4 Vaala uudesta pelistä. Näytöksessä 1 luku ei
näy eikä työkkäri anna korttia; näytöksessä 2 vaiheet näkyvät Siitarin jälkeen kahdessa osassa, joista jälkimmäisestä riittää kaksi
kolmesta (jokainen yhdistelmä, etuajassa tehty vaihe ja vanha tallennus), työkkärin ensimmäinen jonotus antaa
paperitehtaan kortin (lippu `tyokkari_kortti`), elokuvapäivien esitys loppuun antaa uuden pelin (lippu `uusi_peli`), ja luku on
tehty pakollisilla ensikerroilla ilman elokuvapäiviä. Rivit `TV`.
`--scene=tarina_mopo` (`tools/testit/tarina_mopo.gd`, #160): mopon avaimet ja näytös I jalan. Näytöksessä 1 `_mount_mopo`/`_mopo_board`
eivät nosta mopoon (viesti "Ansaitse se"), Santun lavakyyti ei käynnisty, `_taxi_retki` ja `_juna_laituri` eivät muuta rahaa eikä kelloa;
avainten ehto (`quests.mopo_avaimet_ehto`: luvut, luottamuksesta riippumatta, `TYNNYRI_VALIAIKAINEN` ja lippu `tynnyrisauna_tehty`), Santun avaimet
kerran, mopon selkään samassa istunnossa, tallennuksen kierros, vanhat tallennukset `first:siitari`/`lava`/`mopokisa_voitto`
(näytös 2, Paapelin luvut "(ohitettu)", mopo auki; V-193), ensimmäinen ilta: Santtu tulee kerran vastaan ja huikkaa (perillä
`VASTAAN_LOCAL`issa, näkyy alun kamerasta: kuvassa ja säde kamerasta päähän esteetön, kuva `kuva_vastaan.png`), avainvarkaus estetty
prologissa (V-324), sääntökupla poistettu lähteestä; sammuminen prologissa asettaa `yo_1` ja yöt (V-323) ja herättää kuistilta, `_lose`
kuistille sekä häätö latoon.
Rivit `TM`. **Testiajon näytös:** `main.gd _maybe_screenshot` nostaa muissa testikohtauksissa näytöksen 2:een (vanhat kohtaukset olettavat
mopon ja Vaalan auki); poikkeukset `TESTIT_NAYTOS1` (`tarina_mopo`, `tarina_tila`, `luottamus`, `tie`, `tarina_arki`, `arki_kuvat`,
`arki_a_kuvat`, `alku_logiikka`, `alku_kuvat`, `vapaat_hommat`, `vapaat_kuvat`). Huijauskoodi `vaala` nostaa näytöksen 2 (kehittäjän pakotie, avaa mopon pysyvästi).
`--scene=tarina_arki` (`tools/testit/tarina_arki.gd`, #161, logiikka): luku 1 Arki ja ensimmäinen ilta. `quests.hommat_ehto` neljällä
esimerkillä ja laskuri, illan rivit vasta ensimmäisen puheen (`ilta_auki`) jälkeen, `yo_1` kuittaa Santun, ohjeet ja yön, luku tehty ilman
kuistia ja Kaisua vasta sen jälkeen, vanhan tallennuksen siirrot (Arki: tehty / kesken / uusi peli; prologi: päivä 2 ilman Santtua, kesken
ensimmäisen illan, vain kerran). P1 prologin logiikka: vaiheet ja HUD-rivit, tutkan merkit (ei rajan keltaista), "Mitäs nyt tehtäis?",
klo 22 nukkumaan, avainvarkaus, ideajono, V-326-nälkävihje, heippalapun rivit (alku, ruskeat hommarivit, enintään 2 koukkua, loppu),
Viisi tähteä vasta lapun jälkeen, Santtu poissa klo 8 / ei klo 12.30 / ei huomenna, HUD-rivi ja ruskeat hommamerkit, repun lappu,
`HOMMIA_N` ja saunakorjauksen edistys yön yli ja tallennuksessa (V-325). P2 prologi pelissä klo 19: Santtu vastaan, ensimmäinen puhe,
halot nuotioon (kirjataan vasta latoessa), iltakahvit ja "Anna kahvit", kehotus kannolle ja lappujuttu 6 s istumisen jälkeen, nukkumaan,
aamulla heippalappu ja Santtu Vaalassa (hermot eivät nouse), lappu repusta, paluu klo 12. Kuvat `ta_*.png` (`--shot`-kansio, HUD
näkyvissä). Kahvi-, halko- ja kantokoukut (istuu, kasvot pihan nuotiolle kuten Santulla, nousee), kuistin ilta (aamu, Santun kala, ilta, ei toistu, makkara) ja
löylyjuttu ensimmäisellä kerralla sekä viimeisenä häätö latoon (aiemmat arvostelut säilyvät, häätöpäivä 1★, laskuri jatkuu).
Rivit `TA`.
`--scene=alku_logiikka` (`tools/testit/alku_logiikka.gd`, logiikka, `logiikkakohtaukset.txt`): uuden alun tarkistukset pelin
omien polkujen kautta (puhe, keitin, `mokki_int.slept` kuten E kerrossängyllä, `_pass_out`, `_hommat_evict`, `_load_game`):
K1 klo 19 vain uudessa pelissä, "Aloita päivä alusta" -pyynnössä ja `--alku-ilta`-testissä (`main.gd _ilta_alku`), K2 HUD-rivit
vaiheittain, K3 ensimmäinen puhe (liput, ei "Mitä kuuluu?"), K4 halot kirjataan nuotiolla, K5 kahvit Santulle, K6 avainvarkaus
estetty ensimmäisenä yönä (V-324), K7 kauppa-auto ei tule prologissa, K8 näytöksen 1 nälkä- ja savustinvihjeet (V-326), K9 ideat
jonoon ja heippalapun jälkeen viestinä, K10 kerrossänky (2 hommaa, heippalappu kerran, enintään 2 "Jos ehit" -riviä, repun lappu,
Santtu poissa: hermot eivät nouse edes suorista lisistä, ei kahvikuppia eikä kahvimerkkiä, palkkio odottaa paluuta; paluu klo 12,
"Mitäs nyt" ei kuluta tarinavihjettä, huikkaus pysäyttää juttelun, paluu kirjataan tuvassakin eikä poissaolo ala yöllä uudestaan,
paluuhuikkaus kannolta pihalle tultaessa), K11 saunakorjaus yön yli (V-325), K12 sammuminen ensimmäisenä yönä (V-323; ohitettu
ensimmäinen puhe avaa luvun 1 rivit), K13 häätö ei aloita
prologia uudestaan, K14 vanhan tallennuksen siirto neljällä tapauksella. Rivit `AL`.
`--scene=alku_kuvat` (`tools/testit/alku_kuvat.gd`): oikea uusi peli kuvina. Kohtaus varmuuskopioi tallennuksen
(`user://alku_kuvat_varmuus.bin`), asettaa `Arki.alku_testi` (testi pyysi uuden pelin: `testi_ilman_prologia` ei aseta `yo_1`:tä,
`_apply_saved_bike` ja alkuteksti ajetaan kuten pelissä) ja kutsuu `menu._aloita_alusta()`; kentän latauduttua uudelleen
(`main.testi_jatko`) se pelaa illan ja aamun ja palauttaa tallennuksen. HUD näkyy (`main._testi_hud`). Kuvat `alku_<x>.png`:
`a_vastaan`, `a2_huikkaus`, `b_puhe`, `c_askareet`, `d_halot`, `d2_nuotio`, `e0_keitin`, `e1_kuppi`, `e1z_kuppi_lahelta`,
`e2_kahvit`, `f_kanto`, `g_ovi`, `g2_sanky`, `h_heippalappu`, `i_paluu`. Tarkistaa myös Santun näkyvyyden säteellä (ei mökin takana),
kuplan ilman päällekkäistä ruutuviestiä, HUD-rivit, tutkan merkit ja HUD-rivit lapun oikealla. Rivit `AK`.
`--scene=vapaat_hommat` (`tools/testit/vapaat_hommat.gd`, logiikka, `logiikkakohtaukset.txt`): vapaat pihahommat
(`santun_hommat.gd lisat`, `kunnossa`, `lisa_kertyma`) pelin omien polkujen kautta (`_hommat_morning`, `_hommat_complete`, puhe,
keitin, tiskipeli, kalja, `_save_game`/`_load_game`/`_resume_at_mokki`, `mokki_int.slept`): V1 lisähommat auki hommapäivänä, ei
prologissa; V2 lisähomman teko (raha heti, HUD " · lisät 1", tähdet ennallaan, hermot puolet); V3 luottamus illan arviossa
enintään 3 lisähommasta ja vain vähintään 3 tähdellä; V4 lepo (piha tehtynä seuraavina päivinä, lista levossa olemattomista ja täydennys levossa olevista,
24 arvontaa; korjaamattoman saunan lämmitys ei listalle joka aamu, 240 arvontaa; saunakorjauksen päivänä ampiaispesä ei
lisähomma); V5 heippapäivä (maksu paluussa, listan palkkion kanssa samaan viestiin, aamulla jos nukutaan ennen
klo 12); V6 kahvi lisähommana vain Santun ollessa kotona (oma kuppi
ensin, Santun kuppi toisella keitolla; rikotut astiat eivät nosta hermoja); V7 tallennus ja lataus (saman päivän jatko, eilinen, vanha tallennus);
V8 kalja vain listalta; V9 arvosteluteksti; V10 Santun ehdotus listan jälkeen; V11 vihjeen pääte "  · lisähomma" (pesän kehote ei peitä saunan oviaukkoa halot sylissä);
V12 hermot vain listasta (sammunut saunan tuli, tulva ja sangon läikkyminen lisähommana ilman hermoja). Rivit `VH`.
`--scene=vapaat_kuvat --nopea [--osa=laput]` (`tools/testit/vapaat_kuvat.gd`, nopea = piirto vain kuvia varten, laput = vain laput): vapaat pihahommat kuvina HUD näkyvissä, kuvat `vk_<x>.png`:
`a_heippalappu` (lapun uusi rivi, HUD "Santtu tulee klo 12 · lisät 1", suurennokset `a_hud`, `a_lappu`), `b_paluu` (maksu klo 12),
`c_leikkuri` (vihje "  · lisähomma", suurennokset `c_hud`, `c_vihje`), `d_lisa_tehty`, `e_reppu` (repun lappu, `e_lappu`),
`e2_reppu_pitka` (4 hommaa, arvostelut ja hermot: sivu tiivistyy, `e2_lappu`), `f_ehdotus` (puheikkuna, pihan kupla pois),
`g_aamulappu` (`g_lappu`). Tarkistaa, että tekstit ovat ruudun sisällä eivätkä toistensa, lapun tai tutkan päällä, vihjeen
laatta (`hint_bar.gd`) yhdellä rivillä ja että repun vasen sivu mahtuu (`inventory.gd left_layout`). Rivit `VK`.
`--scene=arki_a_kuvat` (`tools/testit/arki_a_kuvat.gd`): kuistin penkki (ylhäältä katto piilotettuna), patja,
ensimmäisen illan vastaantulo (Santtu kuplineen alun paikasta ja läheltä) ja vieraan kanto kuvina sekä sohvan, vieraan kannon ja Santun oman
kannon istujien asentotarkistus (`Asento.seat_report`, `solids`; Santtu mitataan vasta, kun Sitting_Idle on asettunut). `--scene=arki_kuvat`
(`tools/testit/arki_kuvat.gd`): Arjen repliikkien äänet hakemistossa (`arki_repliikit.gd`), ensimmäisten löylyjen keskustelu
(`cutscene.sauna_relax(..., juttu)`: repliikit järjestyksessä, molempien päät kuvassa, valot palautuvat) ja kuistin iltaruoka
(`cutscene.kuisti_ilta`) kalalla ja makkaralla: aloitus, keskikohta, haukku ja loppu, suurennokset, ruoan koko ruudulla, kärjen
etäisyys suuhun haukatessa, istuma ja läpimenot. Ruoat (`scripts/ruoka_mallit.gd`, umpinaiset palat) kaikkine haukkuineen:
`tools/testit/aja.sh tscn tools/testit/ruoka_kuvat.tscn`. `--scene=laavu_makkara` (`tools/testit/laavu_makkara.gd`, entinen V-204):
Keskimmäisen laavun makkaranpaisto pelin omaa reittiä (mopolla laavun ovelle, jalan nuotiolle ja E: `_laavu_rest` ->
`cutscene.makkara`). Välianimaatio pysähtyy testikohtiin (`cutscene.test_pysayta`, `_testikohta`: aloitus, paisto, syönti, haukku2,
loppu), joten kuvat ja mittaukset osuvat samaan hetkeen hitaallakin koneella: yleiskuva (pää ruudulla), lähikuva paistosta (makkara
hiilloksen yllä, vähintään 40 px, suurennos), istuma hirsipenkillä ja läpimenot tikku kädessä, asetelma kuudesta suunnasta
(`makkara_asento_koottu`), syönti (tikku maassa, makkara kädessä), toinen haukku (kärki suussa, suurennos), loppu ja paluu peliin
(makkara kului, viesti, pelaaja laavulla). Testikohtauksen runko
(`main.gd`, `"tarina_arki", "alku_logiikka", "arki_kuvat", "arki_a_kuvat", "kalle_keikka", "kaisua_luku2", "laavu_makkara", "sisasauna", "tynnyri_tarvikkeet", "tynnyri_korjaus", "tynnyri_loylyt", "heina_kohtaus", "vapaat_hommat", "vapaat_kuvat"`) lataa `tools/testit/<nimi>.gd`:n, antaa `shot_dir`in ja
palauttaa tallennuksen.
`--scene=heina_kohtaus --laji=sato` ja `--laji=kylvo`: sama sadonkorjuun (`maatila_sato`) ja kylvöjen (`maatila_kylvot`)
kohtaukselle: kuvat sekunnin välein ja kasvot (isännällä on kasvot ja suu liikkuu; rivi `HK kasvot`), ei rajaustarkistusta.
Kylvöissä viljapellot asetetaan ensin kylvetyiksi, kuten pelissä kohtauksen tullessa. Aika on peliaikaa (`--nopea` käy).
`tools/testit/aja.sh --kiintea tscn tools/testit/rasvanappi_maisto.tscn [--osa=oma|toisen|hahmot|mansikka|antaja|aanet|hae|video|mansikkavideo] [--kuka=pekka]`:
Rasvanapin maistamiskohta (`rasvanappi_maisto.gd`) vaiheittain. Tarkistaa, että kuva rajautuu hartioihin (rinta kuvan
alapuolella), vain maistaja näkyy, arvaajan sormen kohta on pimeä ja peli jatkuu entisellään. `hae` etsii käden asennon suulla
ilman nivelkorjauksia (`haelepo` ja `haeantaja` samoin kermamansikan näyttöasennon ja arvaajan paikan), `video` ja `mansikkavideo`
ajetaan valinnalla `--video`. `mansikka` ja `antaja` kuvaavat olohuoneen kermamansikan omasta ja arvaajan sormesta (`--kuka=kaikki` =
jokainen pelaaja) ja tarkistavat, että arvaajasta näkyy vain käsivarsi, joka ei mene minkään läpi. `aanet` tarkistaa, että jokaisella on oma repliikki ja kaksi naurua, että ne mahtuvat ennen kohtauksen loppua,
että ruudun teksti kuuluu soivalle naurulle ja että ohitus (E) hiljentää kaiken.

`tools/testit/aja.sh tscn tools/testit/rasvanappi_kuvat.tscn --ovi`: rasvanapin ovikohtaus yksin (kuvat 01–04b, myös väärän
salasanan vihainen tila `03b_viha`) ja portsari luukulla (PORTSARI-rivit): kasvot ja suu liikkuvat kuplan mukana, ilme
seuraa katsetta, ja kasvojen kohta on luukun keskellä (±2 cm) pää pystyssä (kallistus −10…14°). Joka vaiheesta myös
sivukuva oven takaa (`<vaihe>_sivu.png`). Lopettaa ennen hallia.
`--scene=heina_kohtaus` (`tools/testit/heina_kohtaus.gd`, V-238; `--kello=0.33` = yöllä lyhdyn valossa): Kaisuan heinätalkoiden kohtaus alusta loppuun; joka ruudussa
mitataan hahmojen päälaen paikka ruudulla (`unproject_position`), eikä yksikään pää saa jäädä yläreunan mustan palkin taakse.
Kuvat sekunnin välein. Kohtauksen pöytäotos rajataan laskemalla (`cutscene.gd _farm_fit`, puhekuplalle varataan tila
`_kupla_osuus`).

`--scene=siirtymat [--osa=helena]` (`tools/testit/siirtymat.gd`, V-645, V-646, V-653): Helena lähtee kävellen (lava, Siitari, asema), Siitariin ja ulos jalan, kun mopo on muualla, junan otsikko ja
saapumisaika, päähine junassa, bussissa ja Kajaanissa sekä lavan ja Valjuksen kylttien kuvat.

`--headless scene viestit_kello` (`tools/testit/viestit_kello.gd`, n. 1 min): keskeytynyt viesti palaa vain, jos se on vielä tuore
(`VIESTI_JATKO`), tehdyn tehtävän idea ei tule, kauppa-auto ajaa vain klo 8–20, lavan portsari on töissä klo 18–02
(`PORTSARI_TYO`), suljetun paikan vihje, radio ja kinolippu, lotto kerran illassa ja hotellin ovesta ulos jalan.

`--headless scene ajoneuvot` (`tools/testit/ajoneuvot.gd`, n. 1 min): mittari sanoo autossa "Auto", Ladan ja Saabin kiihtyvyys 0–80 km/h, muskeliveneen
laiturin säde, pysähtyvä auto ei kaada jalankulkijaa, taksin alussa kamera pysyy retkellä pimeään asti ja nopeutettu kello loppuu
pedon varoitukseen (V-758, V-764).

`--scene=paikkaviestit` (`tools/testit/paikkaviestit.gd`): mökin viestit eivät tule Kajaanissa, matka Siitariin on oikein myös
kaukana tiestä, HUD vaihtuu heti jalan kuljettaessa, juoksija ehtii pysähtyä suden ja karhun varoituksesta, savustimeen saa
riistaa, vaikka korissa on sieniä, ja MM-finaalin jälkeen lopetus ei ole kesken lähtö (V-753, V-763).

`--scene=teot` (`tools/testit/teot.gd`, V-755): teot, jotka ennen vain kerrottiin tekstinä. Osat ympäristömuuttujalla
`TEOT=palju,tuvantv,talontv,laavu,heitto,kantapoyta` (oletus kaikki): paljun vesi, levät, harjaus molemmin käsin (ranteiden etäisyys varresta,
varsi reunan yli) ja istuminen vedessä, telkkarin katselu mökillä ja kodeissa, telkkarin heitto hotellin ikkunasta (ranteiden etäisyys telkkarista),
istuminen laavulla ja Kympin paikan kantapöydässä. Läpimenot `Asento.solids`, kuvat `<osa>_<vaihe>`. Pelaajan istuttaminen huoneessa:
`player_walker.gd istu(istuin, etu, [kameran paikka, katse])` ja `nouse()`; lähikameran huoneisiin tulee yksipuolinen katto (`sisustus.gd katto`).

`--scene=pidatys` (`tools/testit/pidatys.gd`, n. 2 min): pidätys torilla, mopon selässä ja kämpässä (konstaapeli, kädet ylhäällä, läpimenot),
Santun puhelu syyn mukaan, aamu poliisiaseman pihasta ja kolarin kuva Neittävällä (V-760).

`--scene=kahluu --nopea [--osa=mokki|laituri|vaala|kajaani]` (`tools/testit/kahluu.gd`): vyötäröä syvemmälle ei pääse (`scripts/kahluu.gd`,
raja `SYVIN` 0,95 m jaloista). Pelaaja kävelee ja juoksee näppäimillä rannasta suoraan järveen mökin ja Vaalan kartalla, laiturilta ei kävellä
veteen, ja syvään hypännyt palaa kannelle; Kajaanissa joki pysäyttää jo rannassa. Aja osat erikseen (kukin 1,5–4 min). Kuvat `kahluu_*.png`.
`--scene=rannat_kuvat --nopea` (`tools/testit/rannat_kuvat.gd`): ilmakuvat Vaalan rannoista ja rantaviivan suunnan vaihtelu vierekkäisissä
ruuduissa (RANNAT-rivi, raja 20°): kulmikas rantaviiva on vika. Rannat leipoo `tools/kartta/vaala_rannat.py`.
`--vain=satama` kuvaa vain sataman: venesataman kaksi aallonmurtajaa (`scripts/aallonmurtaja.gd`) ovat kiviharjanteita, joiden linjat on
mitattu maastosta; niiden ruudut poistetaan 4 m:n maastoruudukosta, johon kapea murtaja ei mahdu.
`--scene=mokki_raja` (`tools/testit/mokki_raja.gd`): mökin kävelyalueen rajalla viesti "kauemmas mennään mopolla", ja ilman avaimia kätkökompassi vain kävelyalueen kätköihin.
`tscn tools/testit/kaisua_koneet.tscn`: Kaisuan traktori pysähtyy, kun diesel loppuu (tasainen ja alamäki), ja jokaisen työkoneen eteen mahtuu suoraan (9 m vapaata). `--vain=kanisteri`: dieselkanisteri säiliön vieressä soran pinnalla, kädessä ja kaadettuna traktoriin.
`--scene=kaisua_luku2` (`tools/testit/kaisua_luku2.gd`, #163): luku 2 Kaisua. Pakolliset ehdot (heinäketju, paalikauppa ja vilja tai
kevättyöt), luvun avautuminen luvun 1 jälkeen Santun vinkistä ja päiväkirjan rivit, isännän portti (ei esittelyä eikä koneisiin ennen
vinkkiä), emännän kysymys talkooruoalla pirtin kohtauksessa (totuus: luottamus +3; valhe: 10 mk harmaana), emännän repliikki seuraavalla ruoalla, pimeä
keikka (tarjous kerran heinätalkoiden jälkeen, keikan pellon palkat tuplana harmaana ja muut rehellisinä, valmis latoon viennistä,
kieltäytyminen), isännän elämänohje kerran päivässä, vanteet luvun 2 jälkeen, tallennus ja paalien kuittaus latoon (myös yön yli ja Raijan kaupan jälkeen). Kuvat `kl_*` (keskusteluikkunat). Rivit `KL OK`.
`--scene=tynnyri_tarvikkeet` (`tools/testit/tynnyri_tarvikkeet.gd`, #164): luku 3 tarvikkeet ja kuljetus. Luku avautuu luvun 2
jälkeen Santun vihjeestä (keräysvaiheet rinnakkain, päiväkirjan laskurit), terva saunalle 20 l asti ilman rahaa ja ylimenevä
Santulle, lautasahaus (50 cm kelpaa, 30 cm ja vino eivät), isännän kysymys pois päältä ilman tarvikkeita, kuljetuksen
välianimaatio testikohdissa (lastaus, laavu, purku) ja laavun kamera puiden välissä (`cutscene.gd _laavu_kamera`: rungot
`forest.gd trunks_near`, kärry ja sauna fysiikkasäteillä, puhekupla palkin alla), kuljetuksen odotus tallennuksessa,
rikkinäinen sauna ei lämpiä, Santun repliikit ja tallennus. Kuvat `tt_*`
(lauta pukilla ja sahattuna, kuljetus, rikkinäinen sauna, ovi ja kiuas, tarvikekasa, ehjä sauna). Rivit `TT OK`.
`--scene=tynnyri_korjaus` (`tools/testit/tynnyri_korjaus.gd`, #165): korjauspeli laavulla. Santun valinta, keskeytys (sauna ja kasa
palautuvat, ei lippua), Santtu kannolla ja läpimenot (`Asento.solids`), lahot irti (ehjän vääntö virhe), laudat ja naulat (ohi
lyönti virhe), vanteet (ylikiristys katkaisee pultin, lukitus), tervaus ja valuma, kysymys Santulle (tähdet 2), piippu, ovi, puut
ja tuli, paluu mökille (lippu, ehjä sauna) ja tallennus. Testi tähtää kohteisiin `aim()`-funktiolla eikä hiirellä. Kuvat `tk_*`
(jokainen vaihe ja lähikuvat: kylki, Santtu kannolla, irrotus, naula, valuma, tuli). Rivit `TK OK`.
`--scene=tynnyri_loylyt` (`tools/testit/tynnyri_loylyt.gd`, #166): ensilöylyt ja mopon avaimet. Santun valinta korjauksen
jälkeen, saapuminen (Santtu ja Korpi-Kalle, testikohdat saapuu ja puhe), löylyt ja Santun suora puhe, lippu ja legendaarinen
hetki, Kallen kysymys; kieltäytyminen -> avaimet pihalla (testikohta avaimet), näytös 2 ja ilmoitus; Rosvon pullo (luottamus −5,
viski juotu, avaimet vasta seuraavana päivänä); luottamus 40 ei estä avaimia; varastus kuistin naulasta (päivällä ei, yöllä kyllä,
luottamus −20, kuumuus +10, Santtu muistaa kolmena päivänä). Kuvat `tl_*`. Rivit `TL OK`.
**Laavun porukka** (Joni ja Esa): `--scene=porukka` (kohtaaminen, löylykisa, illat; `--osa=`), `--scene=porukka_golf` (haave, pallot,
kesanto, talkoot, kierros), `--scene=yovahti` (`--osa=peli|kuvat|tarina`), `--scene=neittavan_open` (`--osa=alku|kisa|palkinto|ilta|jalan|bileet`)
ja `--scene=tuparit` (`--osa=haku|ilta|aamu`, `aamu` = vain yön jälkeinen aamu ja soitto; `--kamppa=kiertotie|gasthaus|asema`: koko ilta kutsusta aamuun nopeutettuna, kustannukset, lahjat,
soitot, tallennus). Osat erikseen ilman muuta peliä: `aja.sh tscn tools/testit/golf_rata.tscn`, `golf_peli.tscn`, `golf_kuvat.tscn`,
`tynnyri_loyly_kuvat.tscn`, `tuparit_peli.tscn` (kämppä parametrina), `yogolf.tscn` (`logiikka|rata|kuvat|partio`) ja `tupari_kuvat.tscn`
(`siitari|aamu|ovi|yo`: välikohtausten jokainen testikohta kuvaksi ja läpimenot; `--puhe` = repliikit oikealla nopeudella videoksi). Kolmiomittauksen
repliikit ääneen: `aja.sh --video tscn tools/testit/kolmio_puhe.tscn` (`--osa=ovi|vaara|aamu`); puuttuva ääni on TESTI VIKA. Aja osat erikseen: yhdessä ne eivät mahdu aikarajaan.
Vaatteet ja tarvikkeet: `porukan_kuvat.tscn` (`--vain=rinkka,tolkki,salkku,avosalkku,salkkupino,koroke,lamppu,...`, `--hahmot --rajaus=koko,kasvot,yla,tasku,vyo,jalat,kasi`, `--ajat`),
ks. [porukan-varusteet.md](porukan-varusteet.md).
`--scene=kalle_keikka` (`tools/testit/kalle_keikka.gd`, #162): Korpi-Kallen kantokeikka. Tarjous Kallen valikossa (5 mk), pino ja tutkan
merkit (Ta, Pa), kolme kuormaa järjestyksessä (säkki, säkki, tynnyri; kantaessa 0,8-kertainen vauhti), maksu vasta viimeisestä
(raha ja harmaa +5, muut laskurit ennallaan, lippu `kalle_keikka`), kerran päivässä, Santtu haistaa savun (repliikki ja luottamus −2
pelin omassa ruutusilmukassa, ei toistu samana päivänä), seuraava päivä (7 mk, näkösäde ja hajun kesto kasvavat), Santtu näkee kuorman,
kuorma takaisin pinoon, uinti pesee hajun, tallennus ja vanha tallennus. Kuvat: pino tieltä ja läheltä, säkki ja tynnyri olalla, Santun
huomautukset. Rivit `KK OK`. Kuormien asento erikseen: `aja.sh tscn tools/testit/kalle_kuormat.tscn` (pelaaja seisoo ja kävelee
kuorman kanssa; luiden mitat, kuorman kulma hahmon kehyksessä ja etäisyys päähän, kuvat neljästä suunnasta).
`--scene=luottamus` (`tools/testit/luottamus.gd`, #158): Santun luottamus. Tähtien määrät alusta 50 (rivit `LT tahti n`), rajaus 0–100,
`_santtu_arvio` (arvostelu ja luottamus yhdestä kohdasta; main.gd:ssä tasan yksi `hommat.add_review(`), kertarajat (sauna kerran pelissä,
tervahauta ja Korpi-Kalle kerran päivässä, Kaisua kerran per ketju, yliannos ja pidätys), sävyt arvoilla 10/24/25/30/49/50/60 tervehdyksissä
ja tarinarivillä (ei lukua), lavatervehdyksen etusija, rajan 50 repliikki kerran, tallennuksen kierros, vanha tallennus ja häätö (−8 kerran); testi nostaa näytöksen 2:een, ettei Santun avainrepliikki voita tervehdyksiä.
`--scene=tie` (`tools/testit/tie.gd`, #159): tien laskurit. Osuuden ja tien nimen rajat (`TarinaTila.osuus`, `tien_nimi`), `ansio`
nollalla, negatiivisella ja tuntemattomalla tiellä (raha muuttuu, laskurit eivät), oikeat maksukohdat (pullot, kesäduuni, Kaisua +/−, pontikka,
kätkö, teini, valeostaja: raha ja yksi laskuri kasvavat saman verran), rehellisen rahan luottamus +2 kerran päivässä (>= 5 mk), Santun
tiekommentti kerran, lähdekoodin jokainen `money +=` (`ansio`-rungossa tai `# ei ansio: <syy>`), maksukohtien tiet ja tallennus
(kierros, vanha tallennus nollina, tuntematon alaavain säilyy). Tulostaa `TIE r=.. h=.. d=.. osuus=.. nimi=..`.
`--scene=kainuulista`: Gasthausin ruokalista (valinnat, nälän nollaus, köyhänä pois käytöstä).
`--scene=kalalampi`: retkirunko ja Teeriniemen kalalampi (taksivalikko, matka, lupa, onkiminen, paluu ja kello; kuvat `_alue`, `_tiski`, `_ranta`, `_koho`, `_kirjolohi`, `_taimen`; `--shot=`).
`--scene=matkaopas [--nopea] [--osa=taksi]`: matkaopas B (`tools/testit/matkaopas.gd`: ei opasta, saaminen taksikuskilta kerran ja tallennus, tyhjä opas, osa kuultu, kaikki käyty: hinnat = taksivalikko ja leimat latauksen jälkeen, uusi rekisteririvi, Esc sekä O ja M oppaan kanssa; kuvat `_ei_opasta`, `_saatu`, `_tyhja_<aukeama>`, `_osa_<aukeama>`, `_kaikki_<aukeama>`, `_vertailu`, `_rajaus_sivu`, `_rajaus_leima`, `_rajaus_sisallys`; `--shot=`).
`--scene=hanhikivi`: Hanhikiven rajakivi (taksikuski, kapteeni ja kyltti vihjeinä, loppu kivellä, tallennus, paluu; kuvat `_alue`, `_kivi`, `_kyltti`, `_onkija`; `--shot=`).
`--scene=manamansalo`: Manamansalon muistokirkko (taksikuski, opas ja infotaulu vihjeinä, kivijalka avaa legendan lopun kerran, tallennus, paluu; kuvat `_alue`, `_opas`, `_infotaulu`, `_kirkko_edesta`, `_kirkko_sivusta`, `_kivijalka_ennen`, `_kivijalka_jalkeen`, `_ylhaalta`; `--shot=`).
`--scene=kuvakirkko`: Paltaniemen kuvakirkko (taksivalinta, suntio, maalausten etsintä: väärä kohde, kolme löytöä, lopetus kesken palauttaa salin, jatko, kaikki kuusi ja palkinto vain kerran, vanhan tallennuksen nollaus, paluu; kuvat `_alue`, `_alue_tyhja`, `_peli_kyltti`, `_peli_maalaukset`, `_suntio_edesta/_paadysta/_ylhaalta`, `_penkki_paadysta/_ylhaalta/_vino`, `_maalaukset`, `_ylhaalta`, `_peli_alku/_kolme/_kesken/_valmis`; `--shot=`).
Nopea tarkistus ilman koko maailmaa (alle 1 min): `tools/testit/kuvakirkko_kuvat.tscn -- --osa=vaiheet` pelaa etsinnän vaiheet ja mittaa kädet ja esitteen, `--osa=malli` kuvaa salin, maalaukset, kiikarin ja esitteen, `--osa=kiinteat` tarkistaa läpimenot ja suntion taskulampun suunnan, `--osa=video` (`--video`) pelaa koko pelin, ja `--osa=haekiikari`, `haealhaalla`, `haeesite` ja `haevakaa --kasi=_l|_r` hakevat otteiden kierrot ja kyynärpäiden suunnat.
`--scene=karhut`: Kuhmon karhukätkö (taksivalinta, opas, karhun kuvaus kätkössä, iltavalon palautus, palkinto kerran, tallennus; kuvat `_alue`, `_peli`, `_etsin`, `_kuvat`, `_paluu`; `--shot=`).
Nopea tarkistus ilman koko maailmaa: `tools/testit/karhukatko_kuvat.tscn -- --osa=vaiheet` pelaa kuvauksen alusta paperikuviin (epätarkka, tarkka, pystyssä, pako, uros, emo, pisteet) ja mittaa kädet kamerassa
(`--loki=1` tulostaa irtoavat ruudut), `ilta` ajaa neljä iltaa nopeutettuna ja tarkistaa karhujen välit toisiinsa ja esteisiin, `kiinteat` oppaan läpimenot, `malli` kätkön, kameran ja niityn, `nopeus` GPU-ajan,
`video` pelin kuin pelaajan käsissä. Karhu yksinään: `tools/testit/karhu_kuvat.tscn -- --osa=asennot|kavely|sopivuus`. Karhun verkko tehdään Blenderillä: `tools/blender/karhu.py` -> `tools/karhu_verkko.tscn`
-> `assets/animals/karhu.res` ja `karvat.res`.
`--scene=hiidenportti [--osa=vaiheet|ohjaus|paikka|video|humala]`: Sotkamon Hiidenportti (taksivalinta, retkeilijä, kyltti) ja kiipeily rotkon seinällä: kuva joka vaiheesta (kurotus, ravistus, irtokivi, putoaminen, punnerrus, huippu), läpimenot, käsien paikat ja kuvan rajaus. `ohjaus` ajaa pelin oikealla hiirellä ja näppäimillä, `paikka` kuvaa rotkon ilman peliä.
`--scene=pyhakoski`: Pyhäkosken voimalaitoskylä (taksivalinta, vahtimestari, kioski, portaat, kolmen tarinan palkinto kerran; kuva `_alue`; `--shot=`).
`--scene=kalajoki [--osa=vaiheet|arki|ilta|video]`: Kalajoen Hiekkasärkät ja rantapallo (taksivalinta, järjestäjä, turnausvoitto antaa palkkion kerran; `tools/testit/rantapallo_maailma.gd`). `vaiheet` (oletus, juhannusaatto) kuvaa pelin vaiheet ja tarkistaa rajauksen, potkun, torjunnat, noston, puskun, ylilyönnin, voiton, läpimenot ja paluun kävelijään; `arki` ja `ilta` kuvaavat kentän tavallisena päivänä ja illalla, `video` pelaa ottelun tekoälyllä (`aja.sh --video`).
`--scene=raate`: Raatteen Portti (taksivalinta, vierailija, portti, muistokivi, kolmen kohdan palkinto kerran; kuva `_alue`; `--shot=`).
`--scene=pilluralli` (`rikos/pilluralli.gd testi`): Kajaanin pilluralli: aikaikkuna (klo 17 ei, klo 19 kyllä), kierroksen kadut (Kauppakatu, Kirkkokatu, Pohjolankatu, Lönnrotinkatu), kierroksen auto liikkuu, pyyntö ja rahat, kaupan ovi ja kymppikassi (rahat, reppu), palkka (2 pulloa), kyyti (kuvat kuvakulmista, paluu parkkiin, kello +40 min, päiväkirja) ja tallennus; kuvat `_01_ylhaalta`, `_02_edesta`, `_03_porukka`, `_04_paadysta`, `_05_auto<n>_taka`, `_06_auto<n>_keula`, `_07_auto<n>_ylaviisto`, `_08_kauppa`, `_09_kierros`, `_10_puhevihje` … `_15_paluu` (kyydistä `_14_kyyti_NN` pelin ajassa, `_14_takapenkki`, `_14_takapenkki_ylhaalta`, `_14_etupenkki`; testi jättää kyydistä E:llä 30 pelisekunnin jälkeen, koska ohjelmistopiirrolla ruutu kestää sekunteja; koko ajo kestää siksi yli oletusaikarajan 600 s, aja `GODOT_AIKARAJA=1800`); `--pk=kuvat` vain asetelman kuvat, `--pk=kyyti` vain kyyti (diagnostiikka: kyydin auto ja lähellä olevat liikenteen autot).
`--scene=kajaani`: Kajaanin linna ja Messenius (taksivalinta, rauniot, tervavene-kohtaus, Messenius, kolmen palkinto kerran; kuva `_alue`; `--shot=`).
`--scene=valentinvaala`: Vaalan Veturitalli (ovi, päiväehto joka 28. päivän 26.-28. päivä klo 13-17, banderolli, mykkäelokuvan säestys alusta loppuun oikeilla levyillä, kello +40 min, paluu ovelle, toinen kerta ja lähtö kesken; kuvat `_talli`, `_esitys` ym.; `--shot=`).
Nopea tarkistus ilman koko maailmaa: `tools/testit/vaala_kuvat.tscn -- --osa=vaiheet` pelaa säestyksen vaiheet (levyn valinta, neulan lasku ohi ja uraan, veivaus, jumi, väärä levy, lopputaputukset), `--osa=kiinteat` pelaa koko esityksen ja
mittaa käsien läpimenot laukkuun, pusseihin, pöytään ja lamppuun, katsojien läpimenot ja sen, ettei oma rintakehä tule kuvaan, `--osa=filmi`, `sali` ja `gramofoni` kuvaavat osat erikseen, `--osa=hae --ote=levy|varsi|kampi` hakee
otteen uudelleen ja `--osa=video` (`--video`) pelaa koko pelin. `SALIAIKA=1` tulostaa salin ja filmin rakennusajat osittain.
`--scene=sahanranta`: siirretty asema ja Satamantien risteys, uusi satama ja Uiton sauna; E saunan ovella ja laiturilla (välianimaatiot), kuvat `_asema`, `_risteys`, `_risteys_ylhaalta`, `_uitto_*`, `_satama`, `_sauna_0..3`, `_uinti_0..4`. Tie- ja maastodata: `venv/bin/python tools/vaala_sahanranta.py` (kerran, `vaala_suorat.py`:n jälkeen; uusi lähtö `git checkout assets/vaala`); `--scene=vaala_ajo --ajo=yhteys` tarkistaa tiet.
`--scene=vaala_ajo --ajo=mokki`: mopo ajaa pihasta Kaisuantietä Uutelanperäntielle ja kaikki mökin kävelyalueen OSM-tiet päästä päähän (kartalla näkyvät tiet ovat ajettavia, ajoalueessa `vaala.gd _drive_mokki_roads`, myös Kaisuan piha); `--ajo=yhteys` tarkistaa tavoitettavuuden. Neittäväntie (OSM:n asfaltti, Kaisuantien pään yli lounaaseen) ja Mökkiperäntien alku ovat kolmannessa kävelyalueen ympyrässä (`Mokki.WALK_ZONES`). **Oikea Neittävä** (`Mokki.REAL_RECTS`, `Mokki.real_sd`: kävelyalue + suorakulmiot, Vaalan tilaa eikä kävelyaluetta): maasto, järvet, metsä, talot ja tiet (Uutelanperäntie, Neittäväntie, Nuojuankoskentie, Keskimmäisentie, Taka-Salmisentie, Salmisentie) leivotaan mökin aineistosta (`vaala.gd _patch_mokki_ground`, ruudukkoa laajennetaan länteen ja pohjoiseen z -2200:aan; Vaalan omat talot ja radat alueelta pois, `_drop_vaala_things_in_real_area`), järviseudun kuvaus T (`tie.json mokki_map`) on identiteetti ja Salmisen ranta, Ranta-Rosvo ja Keskimmäisen laavu ankkuroituvat oikeille paikoilleen (`_plan_north`: vain pistotiet). Asfalttinauha `mokki.gd _build_shared_roads` (ei reitin päällä), ajopinta `_drive_mokki_roads`, puomit alueen reunoilla `vaala.gd _mokki_road_ends`, kartoilla `Mokki.zone_runs` (pätkät ulottuvat reunaan asti). Reitti: `python3 tools/vaala_neittava.py` (kerran, `vaala_mokkitie.py`:n jälkeen; uusi lähtö `git checkout assets/vaala`): näytteet 43...466 seuraavat Uutelanperäntietä ja Neittäväntietä (1:1, x < 120), siitä tiivistetty tie Vuolijoentien alikulkuun; vanha Neittäväntie-haara ja kutistettu järviseutu poistuvat (`tools/vaala_jarviseutu.py` on vanhentunut). Paperikartta ja minikartta piirtävät mökin OSM-tiet (myös sora- ja kylätiet) ja paperikartta käyttää ajonaikaista, länteen laajennettua maastoruudukkoa. `--scene=neittavan_tiet`: paperikartta kolmella zoomilla (`_kartta_*`), ylhäältä ja tien tasolta kuvat ja minikartta (`*_mini`). Ajotesti on jonkin verran epävakaa (autopilotti juuttuu puihin, myös ennen muutosta); Neittäväntie ajetaan päästä päähän viimeisenä. Testi herättää mopon uudelleen, kun ajo palaa kävelyalueelle ja matka päättyy (muuten kaikki seuraavat ajot jumittuivat ketjuna); `--nimi=<osa>` ajaa vain nimeen sopivat tiet (pihan ajo mukana). Oikean alueen reunassa maaston korkeusliukuma on 40 m reitin lähellä ja leviää 160 m:iin kauempana (`vaala.gd _fade_w`, `MOKKI_FADE_WIDE`; mökin ja Vaalan korkeusmallit eroavat itäreunalla jopa 10 m, `--ajo=sauma` tulostaa kaltevuudet); kolmas suorakulmio kattaa Syväjärven länsiosan (`--ajo=ranta` tulostaa vesikoodit; `--ajo=pistotiet` pistotiet, `--ajo=esine --x= --z=` fysiikkasäteet). Mökin metsän raivaus (`Mokki._forest_clear`) kattaa mökin kartan ajettavat tiet, pistotiet ja niiden päiden alueet, ja raivausruudukon ulkopuolella mökin metsä on pois (`outside_gone`). Ajotesti poistaa kauppa-auton ajojen ajaksi (`_remove_movers`) eikä pidä tien päähän (alle 12 m) pysähtymistä tai reunakiveä viaksi (puomi, rakennus, umpikuja). Laavun sivuraide päättyy 13 m ennen laavua, ettei se jää laavun jalanjäljen sisään. Tilanne: `--ajo=tiet`, `--ajo=mokki` ja `--ajo=yhteys` 0 ongelmaa. Mökin kartan rakennus, jonka päältä ajettava tie kulkee, poistuu (`Mokki._drop_buildings_on_roads`). Reitin alku (Kaisuantie auton ohi): leivottu reitti lähtee pihasta suoraan koilliseen metsän läpi, joten `vaala.gd _mokki_yard_road` rakentaa näytteet 0...43 (Uutelanperäntien (49, -54) asti) joka latauksessa OSM:n Kaisuantiestä ja Uutelanperäntiestä (pihasta pohjoiseen auton itäpuolelta) ja muuttaa vanhan tien maastokoodit metsäksi. Ennen korjaus tehtiin dataan (`tools/vanhat/vaala_mokkitie.py`, 7876528), ja Neittävän 1:1-leivonta (052c08d) toi vanhan tien takaisin. Kuvat `--scene=neittavan_tiet` (`_piha_ylhaalta`, `_piha_tie`, `_piha_ita`).
`vaala_ajo`-ajon JUMI-rivi tulostaa ajoalueen ruudukon mopon ympäriltä (`MASKI`: `#` ei ajettava, `.` ajettava, `*` reitti) ja säteet mopon edestä (törmäys vai ajoalueen tasku); `--ajo=este --x= --z=` listaa pisteen törmäyskappaleet ja ajoalueesta poistavat monikulmiot. Ajoalueen yhden ruudun lovet (ruudun molemmin puolin ajoaluetta) täytetään ennen rakennusten ja esteiden poistoa (`vaala.gd _fill_notches`, ei vettä eikä puunrunkoja): lovi aseman itäpäädyssä teki taskun, johon mopo pysähtyi (`_keep_on_road` katsoo liukusuunnan vain 1 m:n päästä).
`--scene=vaatekaappi`: mökin makuuhuoneen vaatekaappi (E): asut. Aurinkolasit ja silmälasit on poistettu pelistä kokonaan (pelaaja, Sinikan glam, Pentti, mummot, Kolmion mummo ja saunan Arto); vanhan tallennuksen `pelaaja/lasit` sivuutetaan ja poistetaan seuraavassa tallennuksessa. Testi tulostaa valikon tunnukset ja lasisolmujen määrän (0 = OK); kuvat `_kaappi`, `_valikko`, `_paa_-1`, `_paa_1`.
`tools/testit/aja.sh tscn tools/testit/pony_kuvat.tscn`: Hyundai Pony (`Vehicles.pony`, alkuperäisestä Normipäivästä) liikenteen mallina: kuski ja etumatkustaja, kuvat edestä, sivusta, takaa, ylhäältä ja ohjaamosta.

`tools/testit/aja.sh scene alkuvideo`: alun välianimaatio (`scripts/alkukohtaus.gd`) tarkistuskuviksi `alku_<kohtaus>.png` (`1_koti`, `1_ikkuna`, `2_kone`, `2_ruutu`, `3_vaimo`, `4_kassi`, `4_ovi`, `5_koppi`, `5_santtu`, `6_ohiajo`, `6_taksi`, `6_soratie`, `7_piha`, `7_taksi_lahtee`, `8_nimi`). `--alku=koti,kone,ovi,koppi,taksi,piha` ajaa vain annetut osat (vaimo kuuluu koneeseen). Ulkolavasteet ovat tiedostossa `scripts/alkulavaste.gd` (nurmi, tuija-aita, naapuritalot `rakennukset.gd`:stä, puut `forest.gd`:stä, katulamput, ikkunat, puhelinkoppi, sateinen kylänraitti), taksimatka on `matkakohtaus.gd`:n ja `matkamaisema.gd`:n (soratie: valinta `sora`), ja vuorokaudenaika vaihtuu kohtauksittain (`_valo`). **Alkuvideo:** `tools/alkuvideo.sh` tallentaa saman kohtauksen Movie Makerilla (`aja.sh --video scene alkuvideo`), rajaa sen lokin `ALKUKOHTAUS alku/loppu ruutu` -rivien mukaan ja muuntaa ffmpegillä tiedostoksi `assets/video/alkuvideo.ogv` (960x540, Theora laatu 5 ja Vorbis, avainkuva 240 ruudun välein, koska videota ei kelata; ilman libtheoraa laatu `ALKUVIDEO_LAATU=`, pienempi arvo = pienempi tiedosto), jonka `scripts/alkuvideo.gd` toistaa latauksen aikana. Aja uudelleen aina, kun kohtaus muuttuu. Koneella ilman näytönohjainta: `GODOT` = kääre, joka antaa Godotille `--rendering-method forward_plus` (työpöydän ulkonäkö; oletus OpenGL näyttää eriltä), `xvfb-run -a tools/alkuvideo.sh` ja `GODOT_AIKARAJA=20000` (1.1.2027 koko kohtaus 50 min). Vain muuttuneen osan voi tallentaa `tools/testit/aja.sh --video scene alkuvideo --alku=piha`:lla ja liittää ffmpegillä edellisen `.avi`:n perään (kohtaukset vaihtuvat mustan kautta). **Alkuvideon tökkiminen:** `tools/testit/alkuvideo_tokkiminen.gd` -mittari (main.tscn alkuvideolla, ruutujen välit videon soidessa) antoi ennen taustarakennusta 10 yli 50 ms:n jumia (yht. 5,4 s, pisin 1,6 s), jälkeen 0–5 (pisin 121 ms). `--ei-taustarakennusta` rakentaa Vaalan pääsäikeessä myös videon aikana (vertailuun; `kaantyyko.sh` käyttää sitä, koska `--quit-after` ei voi keskeyttää taustavaihetta). Taustasäikeessä rakennettu Vaala on sama kuin pääsäikeessä (4171 solmua, 1,47 M verteksiä, samat tyypit ja rajat). Ilman ffmpegin libtheoraa (Homebrew) `tools/alkuvideo.sh` antaa Godotin kirjoittaa Theoran itse (`AJO_VIDEOMUOTO=ogv`, tilapäinen `override.cfg`: 960x540, avainkuva 30 ruudun välein, laatu 0,30, n. 11 Mt) ja rajaa sen ffmpegillä kopioimalla. Jos vain ääni muuttuu, `tools/alkuvideo.sh --vain-aani` kopioi vanhan kuvan ja koodaa uuden äänen (Homebrew'n ffmpegissä ei ole libtheoraa). Tunnari kuuluu nörtin koneen pelistä, ei taustamusiikkina: `alkukohtaus.gd _theme` soittaa sen väylään Alkutunnari (kaista 350 Hz – 4,5 kHz, kadulla ikkunan läpi alipäästö 900 Hz), huoneessa -8 dB.
`--scene=helena_vaala` (`rikos/helena.gd testi`): Helena asemalaiturilla klo 18–21 (ei klo 17 eikä 21.10), paikka laiturin pinnalla (rako laiturin pintaan Helenalle, laukulle ja jalkapohjille), pyyntö, ilman kylmiä (myös repun lämpimät) ei kyytiä, kuutonen K-Marketin ovien kautta, kyyti mopon takana, Uiton sauna Helenan kanssa (`helena_vaalassa` pois jälkeen), Helena Uiton laiturilla saunan jälkeen (näkyy, kannen pinnalla, läpimenot, pois seuraavana päivänä), kerran päivässä, lähtö junalla klo 21, kyyti päättyy kyytiläisen kadotessa ja tallennus; kuvat `_1_asema_pelikamera`, `_2_asema_yleis`, `_3_laukku*`, `_4_vihje`, `_5_dialogi*`, `_6_dialogi_kylmat`, `_7_kyyti_pelikamera`, `_8_uitto_perilla`, `_9_sauna*`, `_10_saunan_jalkeen`, `_10b_helena_uitolla` sekä `helena_laituri_koottu.png` ja `helena_kyyti_koottu.png` (edestä, päädyistä, ylhäältä, takaa; läpimenotarkistus).
`--scene=uittorinne`: Uiton saunan rinne; törmäyskorkeus vs. `h()` saunan ovelta rantaan, hahmo neljässä kohdassa (jalan korkeus ja rinteen kulma lokiin) ja kuvat `_t1`…`_t10`. Törmä on loivennettu ~20° (maasto 4 m ruudukossa; ennen 39°, jolloin jalka upposi rinteeseen). Rinne on lisäksi loivennettu `tools/vaala_uitto_rinne.py`:llä (piha 1,6 m vedenpinnan yläpuolella, terassin reunalta vesirajaan ~16–18°, rannan vesiruudut maaksi; vesiruutujen pohjaa ei saa nostaa, koska se määrää vedenpinnan). Ajo: `venv/bin/python tools/vaala_uitto_rinne.py`; jos ajaa uudestaan, aja ensin `git checkout assets/vaala`. Lopuksi `tools/testit/vaala_ovet.gd`: jokaisen Vaalan rakennuksen oven kohdalla on törmäyspinta 0,4 ja 1 m:n korkeudella, Uiton saunan ovesta ei pääse läpi, ja kuvat nuotiosta, rantakivistä ja ovesta.
`--scene=satama`: mopolla Vaalan satamaan, E laiturilla, autopilotti ajaa muskeliveneen kaakkoon kartan reunaan ja
takaisin laiturille (loki: törmäykset, huippunopeus, humala, tallennus) ja ottaa kuvat `_satama`, `_laituri`, `_kyltti`,
`_vene_*`, `_kompassi` (kompassi näkyy ja seuraa venettä), `_koysi_*` (kiinnitysköydet satamassa ja lavan laiturissa), `_ajo`, `_kaanne`, `_reuna`. Sataman paikka leivotaan työkalulla `tools/vaala_satama.py` (ajo `vaala_bake.py`:stä). Ajo on 240 s peliaikaa: ilman näytönohjainta aja se
kiinteällä askeleella ja pienellä ikkunalla (`AJO_KIINTEA_FPS=10 AJO_RESOLUUTIO=320x180 tools/testit/aja.sh --kiintea scene satama`).
Uusi Satamantie (kapea asfalttikatu K-Marketilta satamaan ja Uitolle, vanha soratie pois): `venv/bin/python tools/vaala_satamatie.py` (kerran, `vaala_kierros.py`:n jälkeen; uusi lähtö `git checkout assets/vaala`). Kuvat `--scene=sahanranta`, tiet `--scene=vaala_ajo --ajo=yhteys`.

Vaalan asematie (Vaalantie torille, Aseman piha suoraan asemalle, Satamantie soraksi, tori laajennettu): `python3 tools/vaala_asematie.py` (kerran, `vaala_risteys.py`:n jälkeen; uusi lähtö `git checkout assets/vaala`). `--scene=vaala_ajo --ajo=paluuraja`: Vaalan paluuraja jalan ja mopolla (lavan metsä ja Rimpitie vapaat, Vuolijoentiellä este). `--scene=vaala_ajo --ajo=yhteys`: kaikki Vaalan tiet tavoitettavissa mökiltä (ajoalueen tulvatäyttö; irralliset saarekkeet listataan). `--ajo=venelava`: veneen reitti lavan laituriin. `--ajo=portti`: mopo ei pääse lavan portista eikä aidan läpi (parkki aidan ulkopuolella). Tieverkon siistii ja suoristaa `python3 tools/vaala_suorat.py` (bake-ketjun viimeinen vaihe, ajetaan kerran; sivutiet, jalkakäytävät ja umpikujahaarat pois, jäljelle suorat tiet kohteisiin).
Vaalan Ratatie (asfalttikierros aseman edestä Zabukin taakse Aseman pihaan, 3 pientä rakennusta pois): `python3 tools/vaala_kierros.py` (kerran, `vaala_asematie.py`:n jälkeen; uusi lähtö `git checkout assets/vaala`). `--scene=vaalan_talot`: julkiset talot esikuvien suunnista (`_kirkko`, `_kirkko_ilmasta`, `_kellotorni`, `_terveyskeskus`, `_alatalo`, `_alatalo_vino`, `_ylaaste`, `_vesitorni`, `_vaalantie3`, `_krauta`, `_urheilutalo`; puretut 90-luvun talot `_vaalantie6`, `_kapytie` ja niiden `_ylhaalta`-versiot). `--scene=vaalan_kunnantalo`: vanha kunnantalo esikuvien suunnista (`_kuva` käyttäjän kuva parkista lännestä, `_yle` sisäänkäynti, `_laskumies` Wikipedian 2022 kuvan suunta, `_raitti` Commonsin Vaala_municipality.JPG 2008, `_pohjoinen` liiketalot, `_matkustajakoti`), `_edesta`, `_vasen`, `_oikea`, `_takaa`, `_ylhaalta`, `_tielta`. `--scene=vaalan_patsaat`: Ranta-Rosvo Neittävän kartalla sekä Laskumies ja Tk3 1112 kääntöpöytineen Vaalassa, kuvat `_<patsas>_edesta`, `_vino`, `_sivulta`, `_takaa`, `_ylhaalta` ja lähikuvat (`_rosvo_lahelta`, `_rosvo_tielta`, `_laskumies_lahelta`, `_laskumies_virasto`, `_tk3_keula`, `_tk3_kaantopoyta`); paikat tulostuvat riveille `PATSAS`. `--scene=vaalakierros`: paperikartta keskustasta kahdella zoomilla sekä vapaan kameran kuvat `_ylhaalta`, `_ymparyra`, `_tori`, `_zabuki`, `_asemalle`.

`tools/testit/aja.sh tscn tools/testit/taksi_kuvat.tscn` (W123 ja taksi rinnakkain; mittaa 1,786 × 1,438 × 4,725 ±5 %, akselivälin
2,795). Liikenteen ja poliisin autoissa on kuskit (`Vehicles.kuski`: arvottu tai annettu ulkonäkö, Driving, `istuta`); istuimet myös Saabille ja Ladalle (`ISTUIMET`). Taksikuskit istutetaan `Vehicles.istuta(..., "mercedes", "kuski")`;  myös taksikuskin.
Pakettiauto: 90-luvun Toyota HiAce H100 (`vehicles.gd hiace()`, `van()` kutsuu sitä; mitat H100-blueprintista,
getoutlines.com), nokaton kori kallistuvin kyljin, ohjaamon sisusta lasien läpi, liukuovi oikealla ja takaluukku; `korkea = true`
korotettu katto (ambulanssi, kauppa-auto). Kylkikuviot sovitetaan kylkeen `Vehicles.hiace_kylki(y)`:llä.
Liikenteen pakettiautoissa on kuski (`Vehicles.kuski(..., "hiace")`, istuin etupyörän päällä); 
sen pään raon kattoon, jalat ja kädet ratilla sekä ottaa leikkauskuvat (`paku_*`).
Kuskit ovat myös kaapatussa autossa (pelaajan hahmo, mopomatkan kyytiläinen etupenkillä), Roivaisen Saabissa, kauppa-autossa
(Eila ajaa, luukulla myy), taksimatkan ja kotipihan välianimaatioiden takseissa sekä retkikohteiden odottavissa takseissa.
`--scene=asennot --asento=koti`. Testin E-painallus lähetetään `Input.parse_input_event`illa, koska `action_press` testin
ruudussa jää mainilta näkemättä, jos testisolmu ajetaan mainin jälkeen. Ruutuaikaa ei ole mitattu näytönohjaimella.

### Maiseman täytetalot

- `tools/testit/aja.sh tscn tools/testit/vaala_taytto_g.tscn`: Vaala. Jakauma, paikkojen tyypit (koulu ja kerrostalot), Katjan
  valinta (pisin `house_doors`-pituus on Katja), rungot päällekkäin (0), latausaika, ruutuaika ja kuvat. Viimeksi: 204 taloa, päällekkäin 0,
  Katja id -101209 len 25,4 ennallaan.
- Kuvat tallentuvat `/tmp/normipaiva_ajot/<testi>_<aika>/`. Luvut ovat arvontaa pohjista: pienet muutokset DIST-painoissa siirtävät niitä.

## Traileri

`tools/traileri/tee.sh [ulos.mp4]` tekee pelin trailerin tarinan mukaan ([tarinarunko.md](tarinarunko.md)): kohtaus `--scene=traileri`
(`tools/traileri/traileri.gd`) kuvaa Paapelin, Kaisuan, tervahaudan ja tynnyrisaunan, mopomatkan, Vaalan (Siitari, tori,
amikset, lava, työkkäri, apteekin takaovi, poliisi), Helenan, Kiertotien kämpän ja Kajaanin tekstikortteineen. Tarinan
käänteet ovat pelin omia välianimaatioita (`_kohtaus`): syli halkoja savusaunalle, tynnyrisaunan ensilöylyt, mopon avaimet,
Helena mopon kyydissä, muuttopäivä Kiertotielle, linnan ilta ja loppu 6 Kajaanin kämpän ovella. Välianimaatiosta näytetään
pätkä testikohdasta toiseen (`cutscene.gd test_pysayta`), ja muu osa kelataan mustan alla (`cutscene.pikakelaus` ja
`Engine.time_scale`, `KELAUS`); näkyvä kesto tulostuu riville `TRAILERI kohtaus`. Movie Maker
1920x1080 30 fps (`AJO_RESOLUUTIO`), ääneksi päävalikon biisi alusta (ffmpeg, häivytys lopussa). Tulos `traileri.mp4` (ei
gitissä). Nopea tarkistus: `tools/testit/aja.sh scene traileri --tr=kuvat` (kuva jokaisesta otosta), yksi osa
`--tr-osa=<alku|paapeli|kaisua|tynnyri|mopolla|vaala|tiet|helena|kamppa|kajaani|loput>`. Koko kuva-ajo kestää tässä
ympäristössä n. 1,7 h (`GODOT_AIKARAJA=7000`), yksi osa 10–25 min.

### Jytinätraileri 2027

`tools/traileri/jytina.sh [ulos.mp4] [raakakansio]` tekee toimintatrailerin (109 s, 1920x1080, tulos `traileri_2027.mp4`, ei gitissä)
kahdessa vaiheessa:

1. **Raakaotokset** Movie Makerilla projektin kloonista (`<raakakansio>/peli`), kolme ajoa rinnakkain, jokaisella oma HOME ja TMPDIR.
   Omat otokset kuvaa `--scene=jytina --tr-osa=<pako|mopopako|saunapommi|pannu|autopommi|hylky|tarina_*>` (`tools/traileri/jytina.gd`,
   perii `traileri.gd`:n): takaa-ajot ajavat pelin autoilla, mopolla ja poliisi-Saabilla tien näytteitä pitkin, ja räjähdykset
   (`scripts/rajahdys.gd`) on lavastettu traileriin; pelissä samaa tehostetta käyttää vain Kaisuan lennokintorjunta. Muut ovat pelin testikohtauksia (turnajaiset,
   ralli, autovarkaus, penkkarit, Keisarin kyyti, alkuvideo...). Olemassa olevaa otosta ei kuvata uudelleen: poista `<tunnus>.avi`.
2. **Leikkaus** `tools/traileri/jytina.py` (n. 1 min): leikkauslista (`ot(...)`), jossa ajat tulevat biisien iskuista, tekstit ja tekstitys,
   ja äänet (pelin musiikki, puheet ja tehosteet; vain räjähdysten jyrähdys, nousut ja humahdukset lasketaan). `--aani` tekee vain äänen uusiksi.

Kloonin `override.cfg` ottaa V-Syncin pois: peitetty ikkuna odottaa muuten näyttöä, ja ajo on 2–5 kertaa hitaampi. Koko kuvaus kestää M4 Prolla
noin 15 min. Leikkauslistan ruutunumerot osuvat vain samoilla kohtauksilla: kun testikohtaus muuttuu, katso sen ruudut uudelleen.

### Paapelin esittelyvideo

`tools/traileri/paapeli.sh [ulos.mp4] [raakakansio]` tekee puolentoista minuutin esittelyn Paapelin alueesta (`paapeli.mp4`, ei gitissä):
järvi, mökki, piha, metsä, tervahauta, savusauna ja nuotio aamusta iltaan. Otokset (kellonaika, kesto ja kameran reitti mökin
kehyksessä) ovat `tools/traileri/paapeli.gd`:n taulukossa `OTOKSET`, ja `tools/traileri/paapeli.py` leikkaa ne, lisää tekstit ja pelin
äänet. Rajaukset tarkistetaan ensin kuvina: `tools/testit/aja.sh scene paapeli_video -- --kuvat --tr-osa=mokki,ilma` (alku, puoliväli ja
loppu sekä lähimmän rungon etäisyys kamerasta).

### Sotatraileri

`tools/traileri/lennokki.sh [ulos.mp4] [raakakansio]` tekee trailerin Utajärven ja Vaalan satavuotisesta sodasta (n. 2 min, `traileri_sota.mp4`,
ei gitissä): rajariidat 1920-luvulta maakuntavaihdokseen piirrettynä karttana (`tools/traileri/rajakartta.py` ja `.json`), Tytin liennytys, tappelu Siitarin pihalla, lennokkien laukaisu omilta kiskoiltaan Utajärven kentältä, torjunta Kaisualla (yksi putoaa) ja toisen koneen
lehtiset K-Marketin pihassa. Korvaa aiemman pudotustrailerin. Otokset ovat `jytina.gd`:n osat `lennokki` (elokuvakamerat), `lennokki_peli`
(pelikuva), `lennokki_vaala`, `sota_kentta` (lentokenttä ja lennonjohto `tools/traileri/lennonjohto.gd`, vain trailerissa) ja `sota_tappelu`;
`lennokki.py` lukee otosten ja tapahtumien hetket ajojen lokeista ja käyttää `jytina.py`:n kuvakoneistoa.

### Välianimaatioiden kuvat

`tools/testit/aja.sh scene cutscenet` ajaa välianimaatiot peräkkäin oikeissa paikoissaan (`--cut=` nimet tai ryhmät
`matkat`, `mokki`, `neittava`, `vaala`, `kajaani`). Kun ympäristömuuttuja `CUT_KUVAT` on kansio, jokaisesta välianimaatiosta tallentuu
kuva `CUT_VALI` sekunnin välein (oletus 2,5; `tools/testit/cut_kuvaaja.gd`, kytketty `cutscene.gd _begin`:iin), myös muissa testeissä
(`porukka`, `tuparit`, `yovahti`...). `tools/testit/cut_arkki.sh ulos.png kuvat...` kokoaa ne arkiksi. Saunomista ja Pentin kyytiä ei
kuvata niillä.

Saunat ja Pentin BangBus kuvataan omalla testillään: `AJO_KIINTEA_FPS=8 KUVAVALI=0.5 tools/testit/aja.sh --kiintea scene kohtauskuvat`
(`tools/testit/kohtauskuvat.gd`). Kohtaukset ovat savusauna, sisäsauna, ensilöylyt, Helena Paapelin tynnyrisauna, tynnyrin kuljetus, Uiton sauna
Santun ja Helenan kanssa, Pentin kyyti ja kiertue. `KOHTAUS=savusauna,pentti_ride` rajaa niitä. Kuva tallentuu `KUVAVALI` sekunnin välein
kohtauksen omalla kellolla (`<kohtaus>_<sekunnit×10>.png`). Vaalan kohtaukset (Uitto, Pentin kyyti) ajetaan viimeisinä mopolla Vaalaan:
Pentin kyyti kuvataan pelimaailman autosta Zabukin parkissa kuten pelissä. `--kiintea` pitää kohtauksen kellon, ajastimet ja tweenit
tahdissa (ilman sitä kuvat hyppivät ajassa). `AJO_KIINTEA_FPS` harventaa tahtia: 8 kuvaa sekunnissa riittää kuvasarjaan ja nopeuttaa ajoa.
Tilavuussumu (saunan höyry) tekee ajosta hitaan: koko savusauna n. 10 min.

Puhekuplat pysyvät yläpalkin alla ja ruudun sivujen sisällä (`bubble.gd _palkin_alle`), eivätkä ne kasva kaukopolttovälillä, joten
kohtauksen koodin ei tarvitse varoa pitkää repliikkiä lähikuvassa.

Otsikko on ruudun keskellä, ellei kohtaus nosta sitä yläpalkin alle (`cutscene.gd _otsikko_nosta`; `_farm_title` nostaa aina). Nosta se,
kun hahmot ovat kuvan keskellä. Hahmon viereen sen saa `_otsikko_x`:llä (vaakasuora alku ja leveys); saunan aloituskuva laskee hahmon
paikan ja panee otsikon tyhjälle puolelle. Laskettu rajaus: `_rajaa_kuva(p, kohde, vain_yla)` kääntää kameraa look_atin jälkeen niin, että
piste osuu ruudulla haluttuun kohtaan (tai vain yläpalkin alle). Saunassa pää pysyy sillä kuvassa (V-647). `_begin` palauttaa keskelle. Kohtauksen aikana valo ei seuraa kelloa: testissä kutsutaan `main._day_rhythm()`
ennen aloitusta, ja `_iltavalo()` antaa matalan auringon värin (linnan ilta). Aikaviiveen saa `_kello_valo(min)`:llä: se asettaa pelin
kellon ja ajaa päivänkierron (aurinko, taivas, katuvalot) myös kohtauksen aikana (Pentin kyyti ja kiertue). Palauta kello lopussa.

Saunan tunnelma (`cutscene.gd sauna_relax`): tilavuussumu (`Environment.volumetric_fog`, tiheys 0, ambient_inject 0) palautetaan
`_end`:ssä. Huoneessa on matala usva (FogVolume-laatikko `usva`, kohinatekstuuri `NoiseTexture3D`, tiheys `SAUNA_USVA`) ja
löylyn pilvi (FogVolume-ellipsoidi `pilvi`, `loylypilvi` kauhan heitossa): pilvi kasvaa ja nousee kivistä usvaan, usva
paksunee ja laskeutuu pohjatasolle. Ikkunasta on keila (SpotLight, `light_volumetric_fog_energy`), ja kiukaan ja ikkunan
valon sironta on rajattu, ettei kuva haalistu. Hiilistä lentää kipinöitä, kun asettelussa on `coals`. Hiki: `_hiki(hahmo,
määrä)` laskee ihon `rough`-arvoa (`mpfb_skin.gdshader`) kohti 0,26 löylyjen myötä. Asettelu voi rajata efektejä:
`"keila": false` ja `"usva": kerroin` (tynnyrisauna: ahtaassa huoneessa kamera on usvan sisällä). Kamera pitää oman ja
vieraan pään yläpalkin alla (`paat_rajaus`, myös ovikuvassa tulijan pää). Keskustelussa (`_juttu`, `kuva`-kutsu) kamera
zoomaa puhujan lähikuvaan kaksikkokuvan paikalta (`_sauna_puhekuva`, `SAUNA_LAHI_*`) ja palaa naurussa ja lopuksi kaksikkoon. Tynnyrisaunan saapumisessa
(`tynnyri_saapuminen`) kamera zoomaa puhetta varten saapumiskuvan paikalta (`_zoomaa_kolmikko`: kapein fov, jolla
kolmikko ja pisimmän repliikin kupla mahtuvat palkkien väliin), koska lähempää ei löydy paikkaa, jossa laavun männyt
eivät ole edessä.

### Matkojen välianimaatiot

Mopo, taksi, rekka, bussi, oma auto ja juna ajetaan samassa kehyksessä (`scripts/matkakohtaus.gd`; kutsut `cutscene.gd mopo_ride`, `taxi_ride`,
`bus_ride`...). Matka on lista kuvia (`_aja`): kesto, kamera ajoneuvon kehyksessä, alateksti ja kupla. Tavallinen järjestys on ohiajo
pientareelta (`_ohiajo`, pitkä polttoväli), lähikuva (tuulilasi tai vaunun sisus) ja lähtevä laaja kuva. [E] ohittaa. Jos
kohdekartta rakentuu taustalla, viimeinen kuva jatkuu, kunnes `ready` on tosi.

Maisema on `scripts/matkamaisema.gd` (`Matkamaisema.luo(isa, paikka, valinnat)`): kaarteleva tie tai rata, metsä pelin puilla
(`forest.gd`, `lahi_kerroin` pitää yksityiskohdat kauempana), piennar kukkineen, pellot, järvi saarineen, lato, sähkölinja, kyltti, katuvalot ja
Kajaanin paperitehtaan piiput pieninä taivaanrannassa (`piiput`). Valinnat ovat tiedoston alussa. `aukot` jättää puut pois kameran reitiltä ja `ohiajo` raivaa pientareen
ohiajokameran edestä.

Juna- ja bussimatkan viimeinen kuva on oikealla kartalla (`matkakohtaus.gd _saapuminen`): `main.gd _saapumiskartta` liittää kohdekartan
mustassa ruudussa, ja juna jarruttaa aseman laituriin (`train.gd saavu`) tai bussi ajaa Kajaanin linja-autoaseman laituriin 1
(`linja_autoliikenne.gd saavu`) tai Vaalan matkakeskuksen pysäkille. Ohitettu matka menee suoraan perille. Kuvat: `cutscenet
--cut=juna_kajaani,juna_vaala,bussi_kajaani,bussi_vaala`.

### Uinti (Salminen)

`cutscene.gd swim_dive`: ranta, rintauinti, sukellus ja pinnalle. Vedenpinta on `vaala.gd beach_wl` (`water_y` rannan edestä, ei `tie.json`:n
järvitaso), ja `cutscenet`-testi (`--cut=uinti`) tarkistaa, että se on sama koko uintimatkalla. Vedenalainen lavaste `_underwater`: hiekkapohja ja valoverkko
`shaders/jarvenpohja.gdshader`, ahvenparvi ja hauki kalastuksen malleista (`kala3d.gd`), kaislat, ulpukat ja valokiilat.

### Loppujen jälkikuvat

Tarinan jokaisella lopulla on oma jälkikuva otsikon ja jälkikirjoituksen alla (`scripts/loppukuvat.gd`, kutsu `cutscene.gd tarina_loppu`): 1 putka,
2 Paapelin piha ja kassi, 3 yksin pelaava kuriiri, 4 kahvit, jotka Santtu jätti kesken, 5 Helena kadulla, 6 peli-ilta, 7 kanto ja
kahvikuppi. Huoneet ovat omia lavasteita kaukana kartasta, ja niillä on oma valo (kameran ympäristö). Kuvat 2 ja 7 kuvataan oikealla mökillä,
joka tuodaan näkyviin kuvan ajaksi. `tarina_muutto` tarkistaa, että päät ovat tekstien alapuolella.

## Ääniefektit

Mikä ääni kuuluu mihinkin, tasot, rakennusskripti ja testit (`aanet.tscn`, `mokkiaanet`, `kajaani_aanet`): `docs/aanet.md`.

## Hengityksen äänet

Hengästyminen (`on_foot.gd tire`):
ihan poikki nopeaa puuskutusta (`pant_*`), kunnon palatessa raskaita hengityskierroksia (`breath_*`) ja toivuttua vielä
kaksi hiljaisempaa; seuraava alkaa vasta, kun edellinen on soinut (`Sfx.play_len`). Äänet rakennetaan lähteistä
skripteillä `tools/aanet/rakenna_pyora_hengitys.py`, `korosta_kolina.py` ja `rakenna_ramahdys.py` (lähteet ja lisenssit
`assets/sounds/LICENSE.md`).

## Puheäänet

**Välianimaatioiden repliikit** tehdään näytellen puhemallilla VoxCPM2 (`tools/aanet/nayttele.py`). Koko tekotapa, uuden repliikin ja
hahmon lisääminen, tarkistus ja se, miten puhe soi pelissä (puhuja, kesto, puhelin): `docs/aaninayttely.md`.

Muut repliikit tehdään avoimella puhemallilla Chatterbox Multilingual (MIT, Resemble AI) hahmon malliäänen
pohjalta (`tools/aanet/malliaanet/`, suomalaisia äänityksiä Googlen FLEURS-aineistosta, CC BY 4.0; lähteet
`docs/tekijanoikeudet.md`). Hahmot: pelaaja, baarimikko, Ruukin porukka, kapteeni, auton omistaja sekä Helena, Marja, Liisa, tarjoilija ja Santtu (ryhmä `santtu`, #161: oletuksena Ruukin miehen malliääni `ruukki.flac` rauhallisempana ja matalampana, `puheaani.py HAHMOT/SAVY`). Hahmolla voi
olla oma ryhmä (`Sfx.speak("helena", ...)`), muuten muu-ryhmän repliikin puhuja valitaan tekstin alusta (`puheaani.py PUHUJAT`, oletus Ruukin mies). Äänet ovat valmiita mp3-tiedostoja `assets/aanet/<ryhmä>/<tiiviste>.mp3`, joissa tiiviste on repliikin tekstin SHA-1:n 12 ensimmäistä
merkkiä (`Sfx.voice_key`); `assets/aanet/hakemisto.json` kertoo, mikä tiiviste on mikä repliikki. Soitto:
`Sfx.speak(ryhmä, teksti)` (`audio.gd`); puhekuplat (`bubble.gd`, `voice`-ominaisuus) ja
dialogiruutu (`dialogue_box.gd`, puhujan nimi) kutsuvat sitä itse, joten uusi repliikki saa äänen ilman koodimuutosta.
Puuttuva ääni on hiljaisuutta.
Puhekuplan paikka (`bubble.gd`, guard-kuplat): kupla, joka menisi ruudun yläreunan yli, lasketaan alemmas, ja kupla,
joka osuisi HUD:n kellon tai sen alla olevan tilarivin kohdalle (`hud_rects`, main.gd `_update_hud`), siirretään sivuun
tai alas lyhyemmän matkan mukaan. Kun sivulle ei mahdu, kupla menee puhujan viereen eikä hänen päänsä päälle (V-334).
Testit: `scene siitaripelit` kuva `_tervehdys` (baarimikon tervehdys yläkamerassa) ja `tscn tools/testit/kuplat.tscn` kuva
`levea_viesti` (leveä ruutuviesti puhujan yläpuolella).
Ruudun iso viesti (`_msg`) siirtyy keskusteluikkunan yläpuolelle, kun ikkuna on auki (`main.gd _avoid_note`, V-237);
sama testi avaa keskusteluikkunan pitkän viestin aikana ja tarkistaa, ettei viestin teksti ulotu ikkunan päälle (kuva
`_viesti_keskustelu`).
Puhekuplan näkyvyysetäisyys (V-226 d, 2026-12-19): guard-kupla katoaa yli 60 m:n päässä kamerasta (`B.BUBBLE_RANGE`,
`visibility_range_end`), ettei kiinteän kokoinen kupla ilman syvyystestiä näy puiden läpi. Avoimen kentän yli huutavat
saavat `B.bubble(..., range = 0.0)` (Cooperin vääpeli, Kaisuan isäntä, Hakan kannattaja); mökin pihalla kaukaa
huudettu repliikki (kauppa- ja kirjastoauton lähtö, Santun savustinhuuto) tulee viestinä (`main.gd _huuto_kaukaa`).
Testit: `scene kalle_keikka` K14 ja `scene kirjastoauto` (huuto laiturilta).
Esteitä ovat myös ruutuviesti ja toimintovihje (`main.gd` `kupla_hud`) ja minipelin omat taulut (`bubble.gd lisa_rects`,
esim. `golf_game.gd`); lyhin siirto kaikkien esteiden ohi lasketaan funktiossa `vaisto`.

Laatu: jokaisesta repliikistä tehdään kolme versiota, ja suomen puheentunnistus (wav2vec2) valitsee selvimmän, koska
puhemalli sotkee välillä tavuja.

Äänten teko (macOS:llä Applen näytönohjaimella noin 20 s repliikki, Linuxilla CPU:lla hitaammin): asenna kerran
`uv venv -p python3.11 ~/chatterbox && uv pip install -p ~/chatterbox/bin/python chatterbox-tts pyworld "setuptools<81"`.
Uudet repliikit löytyvät ajamalla testikohtaus lipulla `--aanisynteesi` (vain macOS, esim.
`tools/testit/aja.sh --headless scene asema --aanisynteesi`): jokainen vastaan tuleva repliikki saa väliaikaisen
`say`-äänen (`tools/aanet/syntetisoi.sh`) ja kirjautuu hakemistoon. Sen jälkeen
`~/chatterbox/bin/python tools/aanet/puheaani.py` tekee kaikki hakemiston repliikit uudelleen (`--ryhma paivi|muu`
rajaa, `--vain "repliikki" ...` tekee vain annetut ja lisää ne hakemistoon, `--testi` kokoaa näytteet tiedostoon
`.claude/tyo/puhe_testi.mp3`) ja lopuksi `godot --headless --import`. Uusi tai muuttunut repliikki tarvitsee oman
ajonsa: vanha tiedosto jää käyttämättömäksi.

## Karttadata ja maasto

- Maan alle jääneet esineet: `HOME=<koti> godot --path . --script tools/testit/maan_alla.gd` (koti = tallennus, jossa näytös 2,
  esim. läpipeluun `lp12`). Käy läpi ladatun pelin (Paapeli, Kaisua, Vaala), Neittävän, Kajaanin ja varuskunnan näkyvät esineet,
  MultiMeshit ja metsien puut ja vertaa niitä maastoon (fysiikkasäde maastokerrokseen): `MA ALI` kokonaan maan alla, `MA OSIN`
  pieni esine yli 60 % maassa, `MA PUUT` tyvet maan alla tai ilmassa. Yhdistetyt meshit (`build.gd` ja `station_build.gd`
  `Batch`) tarkistetaan osittain: testi asettaa `Batch.osat = true`, jolloin koottuun meshiin tallentuu meta `osat` (osien
  rajat). Muut yli 60 m:n tai yli 6 m korkeat verkot (välimuistista ladatut, SurfaceToolilla kootut) jaetaan yhtenäisiin
  kappaleisiin (yhteiset kärjet) ja tarkistetaan kappaleittain; maasto ja vesi (varjostimen nimi) ohitetaan. Hahmot
  ohitetaan. Avoimet: V-244–V-249.
- Kajaani (`scripts/kajaani.gd`, `assets/kajaani/`, leivonta `tools/kartta/kajaani.py`): oma 1:1-kartta kaukana muista
  (`main.gd KAJAANI_POS`), rakennetaan ensimmäisellä juna- tai bussimatkalla välianimaation aikana taustasäikeessä (`kajaani.gd rakenna_taustalla`,
  liitos ja liikenne `viimeistele` mustassa ruudussa; maasto ja kadut levyvälimuistiin
  `kajaani_maasto`, `kajaani_kadut`; kun katunauhojen laskenta `_ribbon` muuttuu, nosta `KADUT_VERSION`). Loivissa
  taitteissa pätkien väliin tulee kiila kuten Vaalassa: ilman sitä leveän kadun reunassa oli jopa 17 cm:n rako (yli
  2 cm:n rakoja 609). Tila `in_kajaani`, kävelijä `on_foot.gd` (world = kajaani). Juna: `main.gd _juna_*`,
  välianimaatio `cutscene.gd train_ride`, veturi `train.gd build_diesel` (`loco = "diesel"`, myös Vaalassa: 90-luvulla
  rata oli sähköistämätön). Testit `--scene=kajaani_juna` ja `tools/testit/kajaani_kuvat.tscn` (liikennekuvat vain ilman `--vain`-valintaa tai kun ne on valittu, joten yksittäinen kuva valmistuu parissa minuutissa; tarkistaa aina, ettei yksikään talon ovi ole maan sisällä; Pitkä Taneli ulkoa: `--vain=taneli`, kuvat `taneli_edesta` ja `taneli_vino`; juna asemalla: `--vain=juna_`, vain ne ja loppuu heti; samalla tarkistetaan, että juna on laiturin 1 vieressä eikä laituri ulotu junan alle; reitti `kajaani.gd ASEMARAIDE`). Tervakanava: `--vain=kanava` (kuvat `kanava_ylha`, `kanava_polku`, `kanava_ylla`, `kanava_sulku`, `kanava_etela`, `kanava_kaide`; kävelijä kävelee kanavaa kohti kolmesta kohdasta eikä saa päästä seinien väliin, V-244).
  Linja-autoasema: pihan bussit `scripts/linja_autoliikenne.gd` (aseman paikallisessa kehyksessä, reitit leivotun
  kartan kaduista; paikat L1, L3, L5, L7), bussin malli `scripts/linja_auto.gd` (myös välianimaatiossa
  `cutscene.gd bus_ride`), odotushalli `scripts/linja_autoasema_interior.gd` (tila `in_linja`, tasku `LINJA_INT_POS`),
  logiikka `main.gd _bussi_*`, `_enter_linja`, `_on_manta`; Vaalan pysäkki `vaala.gd _build_matkakeskus` (`bus_stop`,
  ovi `bussi`). Testi `--scene=linja_auto` (Vaalasta bussilla Kajaaniin, piha ja reitit kaduilla, grilli, halli,
  tiski, kioski, laituri 1 ja paluu; kuvat `_vaala_pysakki` … `_vaala_perilla`). Bussin malli lähikuvina ja istujien läpimenotarkistus:
  `tools/testit/aja.sh tscn tools/testit/linja_auto_kuvat.tscn` (myös matkustamo `sisalla_*`) (pihan bussien kori on yhdistetty yhdeksi meshiksi, joten
  tarkistus tehdään yhdistämättömästä bussista, `LinjaAuto.build(..., merge = false)`). Ohjelmistopiirrolla peli kulkee
  reaaliaikaa hitaammin, joten testi odottaa pelin ajassa ja nopeuttaa aikaa (`Engine.time_scale`) bussien odotuksissa.
  Mopo Kajaanissa: `kajaani.gd` luo oman `mopo.gd`-instanssin (`mopo.vaala = kajaani`: `drive_code`, `drivable` ja `h`
  kuten vaala.gd:ssä; ajoalue `_paved` + `PAVED` + sillat), parkki `park_mopo` aseman edessä, selkään/pois `_mopo_on`/
  `_mopo_off`, kaatuminen `_mopo_fall` (signaali `mopo_fell`, auto: `car_hit`). Selässä piilotettu kävelijä seuraa mopoa
  (törmäyskerros 0), joten tutka, paperikartta ja `_juna_tick` toimivat ennallaan; mittari `main.gd _kajaani_mopo_hud`.
  Testi `aja.sh scene kajaani_mopo` (`tools/testit/kajaani_mopo.gd`): autopilotti `kajaani.street_route`-reittiä
  asemalta torille ja takaisin, sivuttaiset osumat (ei maastokerros 16) ja jumi ovat vikoja; tulostaa ruutuajan.
  Ruudunpäivitys: `aja.sh scene kajaani_fps` (`tools/testit/kajaani_fps.gd`): kamera kulkee keskustan katuja asemalta
  kirkon, Raatihuoneen ja Pitkän Tanelin kautta linnalle (1,7 km, 900 ruutua, 3 m korkeudella), vsync pois, Keski- ja
  Korkea-asetus; tulostaa keskimääräisen, huonoimman ja 95 %:n ruutuajan, piirtokutsut, kohteet ja kolmiot (ei vikarajaa).
  Mitattu 2026-11-29 (MacBook, 1280 × 720, Keski): ennen ruuduittaisia ikkuna-multimesheja (73c12e8) ka 6,9–10,3 ms
  (neljä ajoa, mediaani n. 7,3), huonoin 34–49 ms, 95 % 9,8–12,7 ms, piirtokutsuja ka 350–550; ad3b328 (120 m:n ruudut)
  ka 7,1–8,8 ms (neljä ajoa, mediaani n. 8,5), huonoin 19–39 ms, 95 % 9,9–10,5 ms, piirtokutsuja ka 605–645 (huippu
  910–1270), kolmioita 13,9 M (ennen 16,1 M). Keskiarvo pysyy alle 16,7 ms (60 fps); piirtokutsut kasvoivat n. 40 % ja
  ruutuaika n. 1 ms (ajojen hajonta on samaa luokkaa).
  Yksittäiset 20–50 ms:n piikit (myös ennen) ovat uusien kohteiden ensimmäisiä piirtoja. GPU-aikaa ei saatu (Metal: 0).
  Hoikankankaan varuskunta on erillinen retkikartta (`scripts/retki_varuskunta.gd`, `assets/kajaani/varuskunta.json`,
  leivonta `tools/kartta/varuskunta.py`) Kajaanin kehyksessä 1:1; taksi Kajaanin aseman tolpalta (`main.gd _varuskunta_*`,
  tila `in_retki`, `_retki_id = "varuskunta"`), KASARMI 1:n takakentällä ampumapaikan E kutsuu `_start_ammunta`, sulkeiskentän `_start_sulkeiset` ja porras B:n ovi vie tupaan (`kasarmi_interior.gd`). Testi `--scene=varuskunta`
  (myös aita: kohteet oikealla puolella `inside_fence`, kävely aukosta ilman vartijaa pysähtyy, vartija päästää sisään ja
  ulos, rata, sulkeiset ja teltta takakentällä, rata 300 m ja vähintään 10 m rakennuksista, tupa (punkat ja pinkat), kuvat `_portti_sisalta`, `_aita*`, `_teltta*`,
  `_takakentta`, `_rata*`, `_maalialue`, `_kasarmi*`, `_tupa*`). `--scene=telttayo`: ammunta, yö teltassa, pysäkin taksi Kajaanin asemalle ja juna Vaalaan.
- Kajaanin talot rinteessä ja maasto (laservertailu 2026-12-01): pelin maasto vastaa MML:n laserin 2020 maanpintaa
  (luokka 2) talojen vierellä (mediaani 0,00 m), mutta korkeusmallin lehtisauma oli leivottu koko kartan keskiarvoksi
  (146,2 m vino viiva x ≈ 156…190 ja z ≈ −272: jopa 20 m kuoppia tai harjanteita, mm. V-36 Asemakadun "harjanne").
  Korjattu `tools/kartta/kajaani_saumat.py` (456 ruutua naapureista; kajaani.py `Dem.at` lukee saumat nyt oikein).
  Talon lattia (`kajaani.gd _build_buildings` `floor_y`): ylimmän nurkan maa, jos laserin tai kuvan räystään alle mahtuu
  vähintään 2,6 m kerrokset, muuten niin ylös kuin mahtuu; ennen ikkunat ja ovi alkoivat alimmasta nurkasta ja jäivät
  ylärinteessä maan alle (n. 400 taloa). `_windows` jättää maan alle jäävät ikkunat pois ja tekee alarinteen paljaalle
  seinälle kellaririvit, ovi on maassa oven kohdalla. Tarkistus: `aja.sh scene kajaani_mopovideo --mv=talot`
  (`--mv-idt=<id,...>` vain nämä talot) ja `--mv=laser=<laser_maa.json>` (laserin maanpinta talojen ympäriltä:
  `tools/kartta/kajaani_laser_maa.py`, 2020 laser; aikakausi: talot tarkistettu 1987 ilmakuvasta).
- Kajaanin kyltit ja markiisit: seinäkyltti nousee markiisin yläreunan yläpuolelle samalla seinällä (`kajaani.gd
  _lift_over_awnings`; ennen Seurahuone ja Rosis Club jäivät osin markiisin taakse) ja kadun mukaan
  valittu seinä on vähintään kyltin siirron mittainen (`_edge_facing` `min_len`; Domino oli lovikkaan pohjan 2,8 m:n
  pätkän ohi ilmassa). Tarkistus `aja.sh scene kajaani_mopovideo --mv=kyltit`: markiisin alareuna vähintään 2,1 m
  maasta, kyltti seinässä, ei maassa eikä markiisin takana (tarkoitukselliset irtokyltit luettelossa). Teatteri
  Commons-kuvien suunnista: `--mv=teatteri`.
- Kajaanin puut rakenteiden läpi (2026-12-01): laserpuut (`puut.bin`, `kajaani_puut.py`) rajattiin leivonnassa kaduilta
  mutta ei silloilta, joten sillan alla kasvava puu nousi kannen läpi (Linnansillan alla 6, kaikkiaan 36), ja kartan reunan
  yli menevien katujen rajattu osa (`_build_streets`) jäi maskin ulkopuolelle (123 puuta ajoradalla). `kajaani.gd
  _build_trees` raivaa nyt `_road_grid`in ajoradat (samat rajatut janat kuin piirretty katu), siltojen kannet ja
  tervakanavan reunuksineen; leivonta rajaa myös sillat. Tarkistus `aja.sh scene kajaani_mopovideo --mv=puut`: puu sillalla,
  ajoradalla, talossa, vedessä tai rakenteen (törmäyskappale rungon yllä) alla on vika; kuvat `kuva_linnansilta_*`.
- Puiden tyvet maastoon (`forest.gd _ground_trees`, V-247, 2026-12-19): puut on leivottu laserin maanpinnasta ennen pelin
  maastomuokkauksia (tieleikkaukset, penkereet, padot, mökin maaston liukuma, tarkan ja kaukomaaston saumat). Kartta antaa
  `load_data`:lle `clear.maa`-funktion (Vaala ja Neittävä `h`, Kajaani `h`, mökki `ground_h`): yli 0,3 m:n ero siirretään
  pintaan ja yli 2,5 m:n ero (rakennettu kohta) raivataan, n. 0,1 s / 200 000 puuta. Tarkistus: `scene mokkikartta`
  (`MOKKIKARTTA metsä`) ja `kajaani_kuvat --vain=pato` (`KAJAANI puut`), kumpikin 0 tyveä irti.
- Kajaanin maaston tarkkuustasot (`scripts/kajaani.gd _build_terrain`, `_harva_maasto`, 2026-12-24): lohko on tarkka (4 m) alle 360 m:n
  päässä ja harva (16 m) sen takana. Lohkon molemmilla tasoilla on sama `custom_aabb`, joten taso vaihtuu yhdellä kertaa eivätkä ne
  piirry päällekkäin. Harvan pinnan kulmat lasketaan tarkan alle (enintään 1 m), muuten se nousee nurmen ja katujen läpi.
  Jos lohkojen laskenta muuttuu, nosta `CACHE_VERSION`.
- Puiden tarkkuustasot (`scripts/forest.gd`, 2026-12-01): lohkojen `visibility_range` mitataan kamerasta lohkon AABB:n
  keskipisteeseen, ja AABB oli kiinteästi y -60...140 m (keskipiste 40 m). Kajaanissa (maa 125-175 m, N2000) keskipiste oli
  yli 100 m puiden alla, joten lähitason lohko piiloutui jo n. 85 m:n vaakaetäisyydellä, eikä sen alle 80 m:n puita
  piirretty millään tasolla (puu katosi ja ilmestyi uudelleen): maan tasolta 170 / 691 lähitason puuta. Nyt AABB lasketaan
  lohkon puista (`_aabb_r`: maa - 2 m ... latva + 2 m). Tarkistus `aja.sh scene kajaani_getaway --ga=lod` (aukko 0;
  pensaat tarkoituksella vain 140 m:iin, `BUSH_END`) ja värikuvat `kuva_lod_*_varit` (lähi vihreä, keski punainen,
  kauko sininen).
- Lähipuut (`scripts/foliage.gd`, `scripts/forest.gd`, uusittu 2026-12-31): oksat ovat valokuvaoksia (`assets/puut/oksat.png`: mänty, kuusi,
  riippuva koivu, haavan lehvä) ja rungot valokuvakaarnaa (`assets/puut/kaarna_*.jpg`), tyvi levenee juuriksi. Kuvat tehdään CC0-lähteistä
  työkalulla `tools/luonto/oksat.py`. Lähipuu näkyy 66 m:iin (Korkea; ennen 80 m) ja sen jälkeen kortti.
  Älä käytä puuvarjostimissa COLOR-arvoa: OpenGL-piirrolla (selain) MultiMesh, jolla on vain omia lisätietoja (custom data), kertoo
  pistevärin nollalla, ja latvat ovat mustia. Varjostus ja oksan kärki ovat siksi UV2:ssa.
- Kaukopuut kuvakortteina (`scripts/forest.gd`, `shaders/forest_kortti.gdshader`): yli 66 m:n päässä puu on kuva samasta
  lähipuusta (`assets/puut/kaukopuut.png`: viisi lajia, kaksi muunnelmaa, sivulta ja ylhäältä). Pystykortti kääntyy katsojaan, ja
  ylhäältä katsottaessa näkyy lisäksi vaakakortti latvuksen korkeudella. Kuvan tekee `tools/kaukopuut.tscn` (näytöllä, ei
  headless); aja se uudelleen, kun `foliage.gd`:n latvukset tai `forest.gd MITAT` muuttuvat. Tarkistus
  `aja.sh tscn tools/testit/puut_kuvat.tscn [-- --osa=vari|metsa|saada|myotavalo] [--laji=pensas]`: lähipuu ja kortti vierekkäin samalla
  etäisyydellä kolmesta katselukulmasta (0, 35 ja 60 astetta), latvuksen keskiväri neljästä auringon suunnasta (VARI-rivit), metsänreuna, siirtymä, metsä ylhäältä ja piirtoaika. Kortti ei varjosta itseään
  kuten lähipuu, joten väri sovitetaan pystykortille `SAVYTYS`- ja vaakakortille `SAVYTYS_YLA`-kertoimella (`--osa=saada` hakee
  ne mittaamalla ja tulostaa valmiit vakiot) ja valon suunnan vaikutus `SUUNTA`-arvolla.
  OpenGL-piirrolla (selainversio) lähipuiden lehdet valaistuvat kirkkaammiksi, joten sillä on omat arvot (`SAVYTYS_GL`,
  `SAVYTYS_YLA_GL`, `SUUNTA_GL`); mittaa ne ajamalla sama testi valitsimilla `--rendering-method gl_compatibility --rendering-driver opengl3`.
  `--osa=myotavalo` kuvaa männikön reunan, kun aurinko on 30 astetta korkealla katsojan takana, edessä (Paapelin takapiha klo 19) ja
  sivulla. Lehvästössä ei ole kiiltoa (SPECULAR 0): vastavalossa se teki latvuksista beigejä. Kun kiilto tai latvuksen sävy muuttuu, aja
  ensin `--osa=suunta` ja sitten `--osa=saada` kummallakin piirrolla. `--savy=r,g,b` kokeilee männylle toista sävyä.
  Kuvan reunapisteet jaetaan peitolla ja läpinäkyvä osa täytetään latvuksen värillä (`kaukopuut.gd _otos`, `_levita`): muuten
  tausta sekoittuu reunaan ja kaukaa katsotun puun ympärille tulee tumma ääriviiva.
  Kortti ei jää omaan varjoonsa: varjoa piirrettäessä se siirtyy valonsäteen suuntaan taaksepäin (`ITSEVARJO`), eikä varjo maassa siirry.
- Karttadata: mökin ja Vaalan tiet, rakennukset, metsät ja vedet OpenStreetMapista, korkeudet Maanmittauslaitoksen 2 m korkeusmallista (CC BY 4.0). Lähteet ja päivitysohjeet: `tools/kartta/LUEMINUT.md`.

### Paperikartat (M)

Kaikki neljä paperikarttaa piirtyvät samalla koodilla (`scripts/paper_map.gd`; ennen 2026-11-29 Kajaani oli leivottu
kuva `assets/kajaani/kartta.png` ilman nimiä ja selitettä). Kartta valitaan pelaajan paikasta (`_vaala_load`: Kajaani
`city`, varuskunta `game.retki_int`, muuten `mopo_trip.alue`), ja Kajaanin ja varuskunnan OSM-aineisto muunnetaan
Vaalan tie.json-rakenteeseen (`_load_osm`: `side_roads`, `buildings`, `parkings`, `squares`, `fences`). Yhteiset
piirtäjät: maanpeite koodeina `shaders/vaala_kartta.gdshader` (metsä, pelto, suo, vesi, piha, puisto 8, kenttä 9),
puumerkit metsään 36 m välein, tiet `_draw_vaala_roads` (asfaltti ja kadut metrileveyksinä, sora ohut viiva, kevyt
liikenne katkoviiva, rata), rakennuspohjat kolmioina (tavallinen musta, julkinen tummanpunainen), tienimet
`_draw_road_names` (pisin pätkä ensin, sama nimi 320 px:n välein; päätiet 0,4 px/m:stä, muut 0,9:stä), kohteet merkkeinä
(`_poi_icon_on`), selite (`LEGEND_POIS` kartoittain, `LEGEND_LINES` kaikille samat), pohjoisnuoli ja mittakaava.
Zoom kaikilla sama: rulla / Q E / nipistys, 0,25…4 px/m (`VZOOM_MAX`), WASD tai veto siirtää, välilyönti keskittää.

**Oma kohde** (kuten alkuperäisessä Normipäivässä): klikkaus (ei veto) asettaa kompassin kohteen klikattuun kohtaan tai alle
14 px:n päässä olevaan merkkiin (`paper_map.gd _click`, `SNAP_PX`); oikea painike tai klikkaus kohteen päälle poistaa.
Kohde kuuluu kartalle, jolta se asetettiin (`target_map`: neittava, vaala, kajaani tai varuskunta), ja poistuu, kun
pelaaja on toisen kartan alueella (`_map_now` pelin tilasta: ulkona `mopo_trip.alue`, `in_kajaani` Kajaani, `in_retki`
varuskunta tai muu retki; sisätiloissa, välianimaatioissa ja minipeleissä kohde säilyy). Kohde on kartan kehyksessä
(`target`) ja muunnetaan maailmaan vasta kompassille (`target_world`, `_frame_to_world`). Kompassi mittaa pelaajan
kartan "olet tässä" -kohdasta (`me_world`; Kajaanissa ja varuskunnassa kävelijä on eri kappale kuin `player`), näyttää
matkan (`compass.gd`, alle 80 m "lähellä") ja poistaa kohteen alle 10 m:n päässä (`ARRIVE`). Kajaanissa ja varuskunnassa
kompassi näkyy vain oman kohteen kanssa (`only_target`: ei viinakätköä eikä mopomatkan kohdetta). Kohde ei tallennu
peliin. **Ohjattu kohde** (`ohjaa(fn, loppukartta)`, matkaoppaan taksilinkki): `fn(kartta)` antaa kohteen pelaajan
kartalle, joten kohde vaihtuu kartan mukana (Neittävällä raja, Vaalassa taksitolppa). Perillä välikohde poistuu mutta
ohjaus jatkuu (`perilla`); pelaajan oma klikkaus tai poisto peruu sen (testi `scene matkaopas`, kohta 9). Testit: `aja.sh scene karttaveto` (OMAKOHDE: klikkaus asettaa, oikea painike poistaa, perillä poistuu, omalla
kartalla säilyy ja toisen kartan kohde poistuu),
`paperikartat` (kustakin kartasta kohde pelaajan kohdalle, ero kävelijään alle 0,5 m; Kajaanissa ja varuskunnassa kuva
`_<alue>_kompassi.png`) ja `omakohde_kuvat` (mökin pihalta: piha, kartta, klikattu kohde, kompassi).

| Kartta | Tiet | Rakennukset | Maanpeite | Nimet ja kohteet |
|---|---|---|---|---|
| Neittävä | `assets/vaala/neittava/tie.json` (OSM + maastotietokanta, 1:1) + mökin OSM `assets/mokki/kartta.json` kävelyalueelta + järviseudun tiet (`north_roads`) | mökin OSM-pohjat `assets/mokki/kartta.json` (170; ajonaikaisesta tie.json:sta Neittävän talot on karsittu) | ajonaikainen ruudukko `vaala.gd _codes` (mökin maasto leivottu) | mökin piha, järviseutu, mökin teiden nimet, järvet (`north_lakes`), raja "Vaalaan" |
| Vaala | `assets/vaala/yksi/tie.json` (1:1) | tie.json (830, reittivyöhykkeen karsinnan jälkeen n. 270) + keskustan datasta rakennetut talot | `vaala.gd _codes` | keskustan kohteet, tienimet, Oulujoki, Oulujärvi, raja "Neittävälle" |
| Kajaani | `assets/kajaani/kartta.json` (OSM, 1492 tietä OSM-leveyksin, 48 rataa) | kartta.json (1764 OSM-pohjaa; nimet vain 90-luvulla samannimisistä, `KAJ_NAMES`) | `kajaani.gd _codes` (4 m, `KAJ_CODES`) | asema, linja-autoasema, kirkko, Raatihuone, linna, Pitkä Taneli, taksi, muistomerkit, Kajaaninjoki; reunanuoli Kainuun prikaatiin (`_draw_link`, `PRIKAATI_GATE`) |
| Varuskunta | `assets/kajaani/varuskunta.json` (OSM, 168) | varuskunta.json (100; nimet `retki_varuskunta.gd NAMES`) | OSM-alueet 4 m ruuduiksi (`_load_osm`, pohja kangasmetsää) | portit, Sotilaskoti, Hoikanhovi, ampumarata, sulkeiskenttä, taksi, kentät, Valkeajärvi; reunanuoli Kajaanin keskustaan |

Testi: `aja.sh scene paperikartat --osa=nv` (Neittävä ja Vaala) ja `--osa=kaj` (Kajaani ja varuskunta): kustakin koko
kartta, 1,0 ja 2,5 px/m (`_<alue>_laaja/_1/_25.png`) ja 1,0 px/m:n näkymät vierekkäin `_vertailu_<osa>.png`. Minikartta
(`minimap.gd`) käyttää Kajaanissa yhä leivottua `kartta.png`:tä.
## Päivittäiset tilat

Kun peliin tulee uusi toiminto, sen vaikutukset tiloihin kirjataan taulukkoon tiedostossa [tilat.md](tilat.md).

## Aliagenttiputki (`/teemu`)

`/teemu <työ>` ajaa työn viiden roolin putkella (`.claude/skills/teemu/`, `.claude/agents/`):
**Teemu** (orkestraattori) → **spekstaaja** (suunnitelma ja hyväksymiskriteerit) → **arkkitehti** (rakenne, Opus)
→ **puristelija** (toteutus) → **sekstaaja** (testaus, PASS/FAIL). Roolit välittävät tuotokset tiedostoina
kansiossa `.claude/tyo/<slug>/` (gitignoressa), joten kunkin konteksti pysyy pienenä ja orkestraattori näkee
vain lyhyet palautukset. Työn voi antaa tekstinä, issuena (`/teemu #123`) tai jättää tyhjäksi: silloin Teemu
hakee `gh`:lla vanhimman avoimen issuen, jolla ei ole vastuuhenkilöä, ja alkaa työstää sitä. Käyttäjä saa mikromanageroida: `/teemu <rooli>: <ohje>` ajaa vain yhden roolin, kesken ajon annettu ohje kirjataan
`00-ohjeet.md`:hen ja kaikki roolit tottelevat sitä, ja `--tarkasti` pysäyttää jokaisen vaiheen jälkeen. Putki on orjakaleeri, jonka päällikkö Teemu on kaikkivaltias kalju
mulkku: käskevä ja kuiva, mutta raportoi rehellisesti ja antaa käyttäjän mikromanageroida. `/teemu matkasuunnitelma` ajaa ensin **matkansuunnittelijan**, joka hakee netistä ja tallettaa 20 uutta ideaa yhteen GitHub-issueen (`.claude/agents/matkansuunnittelija.md`); sen jälkeen Teemu jatkaa putkea kuten ennenkin. Korjauskierroksia on enintään kaksi samalle viralle; kolmannella palataan arkkitehdille. Ajon lopuksi pidetään aina kehityskeskustelut: jokainen rooli kertoo, mitä teki väärin, pyytää anteeksi ja sanoo, miten tekee jatkossa toisin, ja Teemu ehdottaa ohjeisiin parannukset, jotka käyttäjä hyväksyy (`05-kehityskeskustelut.md`). Visuaalisessa työssä hahmojen asennot ja kalusteet tarkistetaan CLAUDE.md:n listalla kaikissa rooleissa.

## Asennot ja kalusteet

Istujat sijoitetaan yhteisillä apufunktioilla `scripts/pose.gd`:ssä: `Pose.seat(ch, front, seat_pt)` (kasvot kalusteen
etusuuntaan, lantio istuimelle), `Pose.feet_to_floor(ch, floor_y, front)` (jalat lattialle lonkkien kohdalle, polvet
eteen) ja `Pose.hands_on_thighs(ch, space)` (kämmenet reisien pinnalle; kutsu vasta, kun jalka-IK on ollut voimassa
yhden ruudun). Tarkistus: `tools/testit/asento.gd` (`seat_report` lantion rako, jalat, polvet, suunta; `bench_report`
kalusteen osien akselit; `report` raajojen rako pintaan). Testikohtaus: `-- --shot=x.png --scene=asennot --asento=<osa>`
ajaa `tools/testit/asennot_<osa>.gd`:n (osa 0 = apujen oma kokeilu tuolilla; kuvat `user://asennot_<osa>/`). `asennot_b` pitää
välianimaation auki testin ajan (`cutscene.gd test_hold`: `_end` odottaa ennen häivytystä ja `_props`in vapautusta).
Osat: `0` (apujen kokeilu tuolilla), `c` (sisätilat: Pitkä Taneli, Siitari, asema), `f` (mökki: Santtu kannolla ja
laiturilla; Vaala: lavan ulkopöytä, yleisö, nuotio, pihabileet) ja `koti` (kolmiomittauksen kohtaukset `kolmio_kohtaus.gd`
Vaalan kohteella: Katja ovella, Tero ja Timo lahjat käsissä, lahjat kuistin pöydällä, väärä ovi mummon kepin kanssa ja
Katjan keittiöaamu; `Asento.solids` jokaiselle hahmolle ja käsien kuvat edestä, päädyistä ja ylhäältä,
`koti_<tila>_<rivi>_<nimi>_koottu.png`). Aja `tools/testit/aja.sh --kiintea scene asennot --asento=<osa>`; osassa `f` `--vain=vaala_6` ajaa yhden istujan.
Poistetut osat: `h` (junan riisunta; riisunta ja Helenan junakohtaus poistuivat 3d30b56:ssa, uusi `cutscene.train_ride(kohde,
done)` on Vaalan ja Kajaanin välinen junamatka ilman Helenaa) ja `lapimenot` (`Seat.registry`-istumapaikat: kaikki `Seat.spot`-kalusteet
olivat vanhalla kartalla ja poistuivat a04b905:ssa, joten testi ei tarkistanut mitään; istujien läpimenot katetaan osissa `c` ja `f`
`Asento.views`-tarkistuksella). Kirppis ja vanhan kartan kota poistuivat osasta `c` samasta syystä. Luvun 6 "koti"-kohde
(Päivi ovella) poistui 3d30b56:ssa; samassa muutoksessa poistuivat vahingossa myös Vaalan ovi- ja aamukohtausten
lavastukset (`_build_porch`, `_build_kitchen`, `_camera`), jolloin pelissä koputus näytti tyhjän ruudun. Ne on palautettu.
Sisätilojen istujat (Pitkä Taneli `taneli_interior.gd _sit`, Siitari `siitari_interior.gd _sit`, aseman penkki
`station_interior.gd _build_people`) istutetaan `Pose.seat` + `Pose.feet_to_floor` (istuimen yläpinta 0,48, lattia 0):
pelkkä `Sitting_Idle` tuolin keskellä jätti reidet 4 cm istuimen sisään ja nilkat tuolin jalkoihin (asennot c: 44 läpimenoa).
Karaokelaulaja vapauttaa jalka-IK:n noustessaan (`clear_ik`) ja palaa omalle tuolilleen (meta `seat`).

Asentotarkastuksen korjaukset (alkuperäiset istuma-asennot säilytetään, vain viat korjataan): mummojen polvien edestä pois
irrallinen hameen levy (`mummot.gd`), uimarannan tuolit kohti vettä, selkänoja taakse ja rento asento (nilkat ristissä, kädet
sylissä), Honganpalon portaiden istuja ylimmälle askelmalle (`world.gd`) ja kirppiksen rumpalille rumpusetti eteen ja kädet
kapuloille (`kirppis_interior.gd _build_drumkit`).

### Istumapaikat ja kontaktit

Kaluste kuvaa istumapaikan datana (`scripts/seat.gd`): `Seat.spot(node, {seat, front, back, solids, ground, hands})`, kentät
kalusteen paikallisessa avaruudessa; `Seat.collect(node)` kerää B.mesh/B.box-muodot (aja ennen `B.merge_static`). `Pose.sit(hahmo,
kaluste, tyyli, opts)` istuttaa: tyylit `JAYKKA` (mummot), `SUORA` (jakkara, portaat), `RENTO` (selkä selkänojaan, jalat ojossa,
`opts.ristissa`); `opts.hands` = kalusteen käsikohde, muuten kädet reisillä. `scripts/contact.gd` korjaa tunkeumat kapselimallilla:
vartalo pois pöydästä, selkä 0-1 cm selkänojasta, jalkapohja tukipinnalle (korkein tuki kantapään ja päkiän alla), käsivarret pois
jaloista. RENTO-selän sovitus (`Contact.fit_back`) kallistaa nikamia alhaalta ylös; alaselän (spine_01) ojennus rajataan
nivelrajaan 2°:n varalla (`_ojennus_raja`, kaikki selkänikamat). Kun nikama on rajallaan (ojennus tai ±0,3 rad), nojaa
haetaan ylemmistä nikamista (nojatuolissa alaselkä meni ennen n. 6° yli, NIVELRAJA spine_01; jos ylempi nikama jäi rajalleen,
sovitus jumittui siihen ja yläselkä painui tyynyyn). Niska kallistuu taakse vain siihen asti, kun takaraivo on nojassa
(tavoite kuten pään sovituksessa, `_kallo_tavoite`); niskan oma takapinta ei koske nojaan, ja ennen niska meni ääriasentoon
ja kallo jäi nojan sisään (rantatuoli −42 mm). Läpimenotarkistus `Asento.solids` ohittaa kappaleen, jolla on meta
`"pehmea" = true`; luku (esim. nojatuolin selkätyyny `0.03`) on joustava pinta, johon saa painua niin monta metriä. Tulosteet `KONTAKTI JÄÄ ...` kertovat yli 1 cm tunkeumasta. Kapselimalli mitataan paistetusta verkosta vasta 3 ruutua
hahmon luonnin jälkeen; sitä ennen (ja headlessissa) käytetään vakiotaulukkoa. Kokeilu: `tools/testit/kontakti_a.tscn`
(mittaa jalkapohjan rakoa tukeen). Ei vielä: sääri/reisi kiinteän kappaleen sisällä (askelman reuna); toiset hahmot: "Hahmo hahmoa vastaan" alla.

**Elastisuus** (`scripts/elastic.gd`): `Elastic.PARTS` on ruumiinosien painumarajat (m): luinen 0 (kallo, sääri, polvi, kyynärpää,
ranne, kämmen, jalkaterä), pehmeä pakara/reisi 15 mm, vatsa 6-16 mm (`belly`), rinta 12-20 mm (`bust`, Sinikka 20), selkä/kylki 4 mm;
`part_limit(osa, shape)` skaalaa ne vartalolla (`belly`, `bulk`, `bust`) ja `sink(osa, shape)` = puolet rajasta (ratkaisijan
suunniteltu upotus). `Character._clothed_mesh` laskee jokaiselle verteksille rajan kerran (`CUSTOM0.w`, levyvälimuistissa).
`ch.set_contacts([[Transform3D, puolikoko], ...])` (laatikon +Y = pinta, enintään 6) siirtää laatikot verkon avaruuteen ja asettaa
uniformit; `character.gdshader` vertex() painaa pehmeät verteksit pinnalle (`min(tunkeuma, raja)` pintaa pitkin, leviäminen sivulle
0,35 x painuma, normaali kohti pintaa); `clear_ik()` / `clear_contacts()` palauttaa lepoverkon. `Elastic.press/displace/depth` ovat
varjostimen peili GDScriptinä (testit, `Pose.limb_points`): pidä kaavat samoina. Ei ruutukohtaista työtä. Kokeilu:
`tools/testit/elastic_a.tscn` (Sinikka rantatuolilla ja pystylevy rinnan edessä, painumat ruumiinosittain).

**Testit (kontaktit ja elastisuus):** `tools/testit/kontakti_a.tscn -- <kansio>` mittaa jalkapohjan rakoa, käsivarren rakoa reiteen ja
vartalon rakoa pöydän reunaan, istuttaa nojatuoliin kädet käsinojille (`Seat.spot` hands `kasinojat`, `NOJATUOLI`-rivit), ja vertaa lopuksi Sinikkaa (`Looks.sinikka_bikini()`), hoikkaa ja kaljamahaa saman pöydän ääressä
(`PAINUMA`, `POYTA`, `K12`, `K14` -rivit: rinta vs vatsa mm, vatsa hoikka vs kaljamaha, painuma nousun jälkeen 0). Läpimenotesti:
`asennot_lapimenot` (`Seat.registry`-paikat) on poistettu: pelissä ei ole enää `Seat.spot`-kalusteita (ks. "Asennot ja kalusteet").

**Kontaktit, jatko:** rento istuja pitää kädet sylissä (`Pose.hands_on_thighs(..., lap)`), hattu ja hiukset otetaan selkänojan mittaukseen
(`Contact.head_extras`), portaiden jalat ojompana (`opts.jalat_ulos`, `Contact.place_foot` liu'uttaa jalan yhdelle askelmalle,
`Contact.clear_legs`), pöydän reunan etupinta on painumakontakti (vatsa/rinta) ja litistyvä kohta pullistuu sivulle
(`Elastic.SPREAD`, `HALO`; varjostin peilaa). Vartalon sivusiirto on enintään `Elastic.SIDE_MAX` 15 mm (`press_side_max`):
laatikon reuna häipyy 2 cm:ssä, joten isompi sivusiirto taittoi pinnan (Sinikan topin kangas kiertyi tanssin selkäkäden ympäri).
Hiuksilla (`press_radial` 1) ei rajaa. Lyhyen topin (`crop_y`) pöyhennys nousee helmasta 3 cm:n matkalla: verkon rivit eivät ole
helman suuntaisia, joten äkillinen 22 mm:n porras teki helmaan sahahampaita.

**Jalkapohjat maan tasalla:** hahmomallien kengänpohjat ovat mallin origon alapuolella (mies 5,4 cm, nainen 4,6 cm
mallin mittakaavassa), joten `character.gd` nostaa mallia animaation mukaan (`SOLE`: seisominen ja kävely täysi nosto, hölkkä,
juoksu ja kyykky omat arvonsa, istuminen, ajaminen ja uinti ei nostoa, koska ne on sovitettu istuimiin sellaisenaan).
Arvot on mitattu paistetusta verkosta (`Pose.limb_points`, animaation alin kohta).

**Kontaktit, pohje ja maa:** `Contact.clear_seat_edge` siirtää rento-istujan eteen, kun pohje on istuinlaatikon jalanjäljessä yli
`Elastic.sink("pohje")` pinnan alla (liuku `slide` annetaan `fit_back`ille, joten selkä kallistuu lisää eikä lantio vedy nojaan takaisin).
Polvitaipeen pehmeä raja koskee vain etupintaa. `Contact.ground_y` (fysiikkasäde, `Terrain.COLLISION_LAYER`) on jalkojen tuki kalusteen
kappaleiden rinnalla; `Asento.solids` ohittaa `draped`-maaston laatat ja tarkistaa maan säteellä (`LÄPI ... -> maa (jalkaterä|muu)`).
Läpimenotestin jäännös lasketaan ilman `deep_fade`a (`_raw_pen`), ja `Asento.views(..., check := false)` ohittaa toistotarkistuksen.

**Hahmo hahmoa vastaan:** toinen hahmo on este samoilla luukapseleilla kuin kalusteet (`scripts/contact.gd`, kapselit myös kämmenelle
ja päälle). Kutsuja ajaa joka ruutu `Contact.pair_fit(a, pa, b, pb, move_b)` (vartalot erilleen siirtämällä b:tä vaakasuunnassa, IK-ketjujen
loppupää liukuu pinnalle ja alkupää kiertää polea) -> `pair_contacts` (painumalaatikot kosketuskohtiin, enintään 6) -> `set_contacts`;
`overlap_pairs` mittaa kapseliparien päällekkäisyyden ja `surface_point` antaa IK-kohteen kapselin pinnalta. Mittari:
`tools/testit/aja.sh --ei-kuvia --kiintea tscn tools/testit/lataus.tscn <kansio> --ajastus` mittaa Vaalan latauksen (`LATAUS Vaala`, jaettuna rakennukseen, `_start_mopo`:on ja viiteen ensimmäiseen ruutuun) ja vaihekohtaiset ajat (`VAALA vaiheet`). Testi tallentaa yhden kuvan (`lataus.png`, Vaalan ensiruutu) tulostekansioon, joten `--ei-kuvia` ei ole pakollinen (se käy silti, jos kuvaa ei tarvita). Kylmä mittaus: poista ajon `HOME`:n `.local/share/godot/app_userdata/Normipäivä/cache`. Lisävalitsimet: `--avaintesti` (ajoalueen välimuistiavaimen kattavuus: syötteen muutos muuttaa maskin ja avaimen), `--tarkista-ajomaski` (välimuistista ladattu maski vs. laskettu), `--ei-valimuistia` (ohita ajomaskin levyvälimuisti `vaala_ajo`). Luvut ennen/jälkeen: työkansion `03-baseline.md`.

## Karttojen paikat ja sijainnin tarkkuus

Pelin sijainnit ovat 32-bittisiä liukulukuja, joten askel kasvaa etäisyyden mukana: alle 4 km origosta 0,2 mm, 4–8 km 0,5 mm, 8–16 km 1 mm ja
16–32 km 2 mm. Näkyvä kartta on siksi lähellä origoa (#432):

| Kartta | Ennen | Nyt | Näkyvä maasto (m) |
|---|---|---|---|
| Kajaani | (−26000, 26000), askel 2 mm | `main.gd KAJAANI_POS` = (4650, 0, 2500), ei siirry | x 2900…5695, z 941…3788 |
| Neittävä ja mökki | (13000, 6000), askel 1 mm | `mopo_trip.gd KEHYS.neittava` = (0, 0, −1080), Paapeli 1,1 km origosta | x −2000…2000, z −4280…296 |
| Vaala | keskusta (20650, 730), askel 2 mm | `mopo_trip.gd KEHYS.vaala` = (−7850, 0, 3960), keskusta 1,6 km origosta | x −1934…1874, z −3540…300 |

**Kehys siirtyy kartan vaihtuessa.** Neittävä ja Vaala ovat samassa kehyksessä (`mopo_trip`) 9,6 km toisistaan, joten yhdessä paikassa vain toinen
olisi lähellä. `mopo_trip.gd set_world` siirtää kehyksen: vanhan kartan törmäykset pois, siirto, uuden kartan törmäykset päälle. Molemmat kartat,
mopo ja liikenne siirtyvät solmun mukana. Muut kartalla olevat (mökki, kävelijä, lennokki, takaa-ajaja, kamerat) siirtää `main.gd _on_kehys_siirtyi`.

- **Maailman paikkaa (`global_position`) ei saa säilyttää kartan vaihdon yli.** Talleta `mopo_trip.to_local(...)` ja laske `to_global` käytettäessä. Välianimaatio
  voi vaihtaa kartan (raja, herätys häviön jälkeen, juna): laske paikka uudelleen sen `done`-kutsussa.
- **Uusi `top_level`-solmu** kartalla olevan hahmon tai ajoneuvon alla: `add_to_group("kehys")`. Pääsolmun lapset siirtyvät itsestään.
- **Mökin nurmikko (`lawn.gd`) ja Vili (`vili.gd`)** ovat maailman koordinaateissa. Kehys palaa Neittävällä aina samaan paikkaan, joten ne pysyvät oikein,
  kunhan ne ovat piilossa Vaalan kartalla: Vaala on silloin samassa kohdassa maailmaa.
- **Testi:** `aja.sh --headless tscn tools/testit/kehys_siirto.tscn` vertaa jokaisen solmun paikkaa ennen ja jälkeen vaihdon ja kertoo jälkeen jääneet.
  Vaihto kestää noin 20 ms.

**Väli huoneisiin ja lavasteisiin on vähintään 900 m** vaakasuunnassa kummassakin kehyksen paikassa. Kartat ovat 120 m huoneiden yläpuolella, mutta
aurinko ja kamera eivät välitä siitä: liian lähellä maasto varjostaa ulkolavasteen (tappelu, pingis) tai näkyy huoneen ikkunasta. 900 m on kameran
kaukoraja, ja usva peittää kaiken 700 m:stä. `tools/testit/karttojen_paikat.tscn` mittaa karttojen laajuuden rakennetusta pelistä, lukee huoneiden ja
lavasteiden paikat skriptien vakioista ja ilmoittaa liian pienet välit. Aja se, kun lisäät `*_POS`-paikan tai siirrät karttaa.

- **Horisontti.** Kajaanin ja mökin 9 km:n taso ulottuu huoneiden päälle, joten se näkyy vain ylhäältä: mökillä yksipuolinen taso ilman varjoa, Kajaanissa
  `scripts/horisontti.gd` piilottaa tason ja horisontin paperitehtaan, kun kamera on kartan alapuolella.
- **Siirtyneet lavasteet:** `VETURITALLI_POS`, `BAR_POS`, `cutscene.gd GARAGE_POS` ja `TAXI_ROAD` sekä `alkukohtaus.gd STAGE` olisivat jääneet karttojen alle tai viereen.
- **Tallennukset.** Vaalan ja mökin ulkopaikka ja retken lähtöpaikka tallentuvat maailman koordinaatteina. `kartta_pos` kertoo, missä kehys silloin oli, ja
  `main.gd _jatko_piste` muuntaa paikan käytettäessä (ilman tietoa: vanha paikka `VAALA_POS_VANHA`). Kajaanin paikat ovat kartan
  omassa kehyksessä. Testi: `scene tallennus_jatko` (retken tapaus aina, `TJ_VANHA_KARTTA=1` kaikki).
- Seinien, katon ja maan kuviot lasketaan maailman koordinaateista (`facade`, `ground`, `bricks` ym.), joten siirto siirsi lautoja ja tiiliä hieman.
- Hylätyt vaihtoehdot: kaksoistarkkuus tai korjattu varjokoodi (oma Godot-käännös koneelle ja selaimeen), kerrosten paksunnus (ei auta varjojen
  reunoihin) ja jatkuva siirto pelaajan mukana (kartan vaihto riittää).

**Kerrosten rako.** `tools/testit/tarkkuus_kerrokset.tscn` piirtää kaksi levyä eri rakojen päähän toisistaan ja laskee, kuinka usein takimmainen näkyy läpi:

| Paikka | Rako, jolla katoaa tai välkkyy | Turvallinen rako |
|---|---|---|
| 37 km (Kajaani ennen) | 0,5–1 mm katoaa noin puolet, 1,5–3 mm välkkyy | 4 mm |
| 21 km (Vaala ennen) | 0,5–1 mm välkkyy | 1,5 mm |
| 8 km | 0,5 mm välkkyy | 1 mm |
| alle 4 km | ei mikään mitatuista | 0,5 mm |

OpenGL:llä (selainversio) katoavat myös saman verkon sisäiset kerrokset (37 km:ssä 1 mm:n rako 15 %), Vulkanilla eivät.

**Välke kartoilla (26.12.2026).** `tools/testit/tarkkuus_kartta.tscn` kuvaa samat näkymät kartan eri paikoissa (`--paikka=<nimi>:<x>,<z>`), ja
`tarkkuus_vertaa.py` laskee pikselit, jotka vaihtuvat selvästi, kun kamera siirtyy 1 mm (1280 x 720 kuva, 921 600 pikseliä, OpenGL). Auringon varjot ovat
mukana. Mediaani näkymää kohti:

| Kehyksen paikka (x, z) | Paapeli (11–12 näkymää) | Vaala (7 ovea) |
|---|---|---|
| Ennen (13000, 6000) | 8 420 | 5 148 |
| A (−4900, 2750): Vaala 4,1 km, Paapeli 5,6 km origosta | 4 068 | 356 |
| B (0, −1080): Paapeli 1,1 km, Vaala 10,3 km | **280** | 6 119 |
| C (−3950, 2750): kumpikin 4,8 km | 4 432 | 1 331 |
| D (−7850, 3960): Vaala 1,6 km | – | **164** |

Kajaani (9 näkymää): ennen 768, (4650, 2500) 98 ja (100, −900) 101, joten Kajaanille riittää pysyvä paikka. Paapelin ja Vaalan saa molemmat kuntoon vain,
kun yhteinen kehys siirtyy kartan vaihtuessa: Paapelissa paikka B, Vaalassa paikka D.

Lopullisilla paikoilla kaikki näkymät (`--kartta=mokki` ja `--kartta=vaala`, paikat `vanha`, `peli` ja `origo`):

| | Ennen | Nyt | Kartta tasan origossa |
|---|---|---|---|
| Paapeli (13 näkymää) | 9 511 | 548 | 64 |
| Vaala (34 ovea) | 2 004 | 49 | 28 |

Jokainen näkymä parani. Kuistin näkymä (`00_talo_kuisti`) on pois: tavarat ja istuja piirtyvät siihen vielä kuvauksen aikana.

Jäljelle jäävä välke on varjojen reunoissa. Godot pyöristää varjokartan paikan tekseleihin, joiden koko lasketaan kameran näkymäkartion kulmista maailman
koordinaateissa (`renderer_scene_cull.cpp _light_instance_setup_directional_shadow`). Koon pyöristysvirhe kertautuu etäisyydellä, joten reuna hyppii noin
puoli tekseliä vielä 3–5 km:n päässä. Sama kaava 32-bittisenä laskettuna: vakiosäteellä hyppyjä ei ole millään etäisyydellä. Moottorikorjaus on ehdotettu
(Godot PR #124031, issue #126883), mutta sitä ei ole 4.8:n julkaisutiedoissa.

Mittauksen ehdot (ilman näitä tulos oli väärä: ensimmäisenä kuvattu paikka näytti aina välkkyvän eniten): piirto saa asettua ennen kuvia, ensimmäinen
näkymä kuvataan kahdesti, paikkojen järjestys kiertää, aika on pysäytetty, ja jokaisesta paikasta on kontrollikuva ilman kameran liikettä (kohina 0 lähes kaikissa).

**Sääntö ulkona ja sisällä:** eri solmuissa olevien kerrosten väli on vähintään 5 mm. Pienennettävään kylttiin käytetään `Kyltit.skaalaa`-funktiota, koska
pelkkä `scale` kutistaa myös raon.

## Kaksi karttaa: Neittävä ja Vaala

**Mökin rantaviiva (2026-12-31):** maastoruudukon vesipisteet olivat kaikki 1,2 m pinnan alla, joten maa ja vesi leikkasivat aina kuivan
pisteen vieressä ja ranta oli sahalaitainen. `vaala.gd _pehmenna_ranta` nostaa rannan vesipisteitä niin, että leikkaus osuu järven OSM-monikulmion
reunalle. Kuivat pisteet, kolmioiden määrä ja maankäyttökoodit eivät muutu. Vedenpinta luetaan funktiolla `_vesipinta(q)`, ei enää suoraan
`_h[q] + 1,2`.

**Käynnistyksen nopeutus (2026-12-02):** lämpimällä välimuistilla latausruutu päättyy n. 8,2 s kohdalla (ennen n. 12,0 s; mittaus
`godot --path . -- --ajastus`, rivit `AJASTUS main: ...`). Kaksi muutosta: (1) `vaala.gd _patch_mokki_ground` (mökin maaston
leivonta, 2,5 s joka käynnistyksellä) tallentuu levyvälimuistiin (`user://cache/vaala_mokkimaasto_<alue>.res`; avain: ruudukon,
tien ja haarojen tiivisteet sekä `mokki.gd`:n, `kartta.json`:n ja `vaala.gd`:n md5, joten koodin muutos laskee sen kerran
uudelleen); `--tarkista-mokkimaasto` laskee leivonnan alkutilasta ja vertaa välimuistiin (`MOKKIMAASTO välimuisti = laskettu: true`).
(2) Kaisuan tilan rakennus (1,3 s) lykätään: `mokki.ensure_built(true)` tavallisessa käynnistyksessä (ei `--shot`/`--scene`),
`mokki.finish_farm()` rakentaa sen kahden ruudun kuluttua päävalikon auettua (`main.gd _ready`, `_farm_deferred`); Kaisuan
käyttö tarkistaa `kaisua.built`. Jäljellä (lämmin): moottori ja skriptit 2,8 s, Puut 1,1 s, Mökki 0,6 s, `mokki.ensure_built` ilman
Kaisuaa n. 0,7 s (`_build_forest` 0,6 s), jalan kulkija 0,8 s.

**Vaala rakentuu laiskasti (V-08):** käynnistyksessä rakennetaan vain Neittävä (Mökki-lataus 13 s, aiemmin 21–25 s). Vaala rakentuu
vaiheittain (`vaala.gd build_stepwise`) rajan, junan tai bussin välianimaation aikana taustasäikeessä (`main.gd _vaala_rakenna_taustalla`, `mopo_trip.gd
vaala_rakenna`, `scripts/taustarakennus.gd`); animaatio odottaa taustaosan valmistumista (`cutscene.gd mopo_ride/train_ride/bus_ride`, parametri `ready`,
teksti "Ladataan…"), ja liitos puuhun ja yhdistäminen (~1 s) tehdään done-kutsussa mustassa ruudussa (`mopo_trip.vaala_viimeistele`).
**Ennakkovalikko:** tavallisessa käynnistyksessä (tallennus on, ei alkuvideota) päävalikko aukeaa heti ja maailma rakentuu sen takana
(`main.gd _ready ennakko`, `menu.gd lataa`): tausta on peittävä, Neittävän kartta rakentuu taustasäikeessä, ja kun lataus on valmis, tausta vaihtuu
kiertävään maisemaan (`menu.maailma_tausta`, `maailma_valmis`). Latausta vaativat valinnat (Jatka peliä, Uusi peli, tallennuksen lataus) odottavat
ruudulla "Ladataan…" (`menu.kun_valmis`); Lopeta sulkee pelin kesken olevan taustavaiheen jälkeen eikä tallenna (`main.lopeta_peli`).
Valikko näkyy 0,2–1,6 s käynnistyksestä (ennen 8,2 s), lataus valmis 8,8–9,1 s. `--ei-ennakkovalikkoa` palauttaa latausruudun.
Käynnistys avaa valikon myös ilman tallennusta; silloin "Aloita peli" toimii kuten "Uusi peli" (kenttä uudelleen alkuvideon kanssa),
ja valikko odottaa valintaa kuten selaimessa (alla) eikä rakenna maailmaa turhaan: valinta lataa kentän heti (`main.gd odota_valinta`,
V-229; ennen "Aloita peli" odotti taustalatausta noin minuutin). Skriptit, jotka odottavat latausta tuoreella HOMEella
(`selain_valimuistit.gd`, `sulkeminen.gd`, `matka_tokkiminen.gd`), käynnistävät siksi latausruudulla (`skip_menu`); `kaantyyko.sh` `--ei-ennakkovalikkoa`.
**Pelin ensimmäinen kuva** (uusi peli, ladattu tallennus, päivä alusta): hahmo lasketaan maahan ja kamera viedään paikalleen jo tauolla
(`on_foot.gd laske_maahan`, `activate_camera`), pihan ensimmäiset kuvat piirretään ja Kaisuan tila rakennetaan latausruudun tai videon viimeisen
kuvan takana, ja peli tulee esiin mustasta muutaman ruudun jälkeen (`main.gd _peite_alkuun`), kun kello, aurinko ja kartta ovat päivittyneet. Ennen
tätä kamera oli ensimmäisessä ruudussa 8,5 km maan alla, ja harmaa kuva jäi ruudulle, kunnes piha oli piirretty. Testi: `GODOT_AIKARAJA=900 aja.sh tscn
tools/testit/alun_ruudut.tscn`. OpenGL-työpöytä (`gl_compatibility`) piirtää samalla pihan joka suuntaan, tulet ja repun kuten selain (`_piirra_piha`): ilman
sitä ensimmäinen tuli pysäytti pelin ohjelmistopiirrolla 17 s:ksi. Vulkan ei tarvitse sitä (ensimmäinen ja toinen kerta yhtä nopeita).
**Selaimessa** (ei säikeitä) maailma rakentuu valikon takana pääsäikeessä paloina (`main.gd esirakennus`, `Taustarakennus.valikossa`: ruutu
25 ms:n välein, latausruudussa 150 ms). Valikko vastaa palojen välissä, ja pisin pala on noin 2 s. "Jatka peliä" ja ilman tallennusta "Aloita
peli" (`menu.gd _aloita_rakennettu`) käyttävät tätä maailmaa, eli kenttää ei ladata uudelleen. "Uusi peli" vanhan tallennuksen päältä ja "Lataa peli"
keskeyttävät rakennuksen vaiheiden välissä (`main.gd keskeyta_rakennus`): suora `reload_current_scene` jätti vanhan rakennuksen ikuiseen
silmukkaan. Pihan ensimmäiset kuvat piirretään vasta valinnan jälkeen (`_piirra_piha`, joka suuntaan), koska niiden varjostimet jähmettäisivät
valikon. Jos tallennus on kokeiluversion ulkopuolella, mitään ei rakenneta ennen valintaa (`odota_valinta`). Työpöydällä samaa kokeilee
`-- --selaintapa`, esim. `ennakkovalikko.gd`-testissä `JATKA=1` ja `UUSI=1` (tallennuksen kanssa ja ilman).
**Alkuvideo selaimessa:** videon toistaa sivu pelin päällä (`window.alkuvideo`, `tools/web/alkuvideo_sivulle.py`, `alkuvideo.gd sivulla`), koska
pelin oma toistin seisoisi rakennuksen ajan. Se alkaa heti valinnasta, ja peli rakentuu sen alla. Sitä ei voi ohittaa (käyttäjän päätös
27.12.2026). Jos video ei toistu tai seisoo 10 s, latausruutu tulee esiin. Skripti pakkaa videon selaimelle mp4:ksi ja webm:ksi (10 Mt kumpikin,
selain hakee toisen); `alkuvideo.ogv` ei ole selainpaketissa.
**Valikon biisi selaimessa:** myös päävalikon tunnarin soittaa sivu (`window.biisi`, `scripts/sivun_biisi.gd`, `audio.gd valikkobiisi`). Säikeetön
peli miksaa äänensä pelisilmukassa, joten maailman rakennus katkoi biisin (27.12.2026 mitattuna 49 katkoa "Jatka peliä" -latauksessa, nyt 0). Biisi
loppuu napista, josta alkuvideo alkaa ("Aloita peli", "Kyllä, aloita alusta"), ja soi "Jatka peliä" -latauksen loppuun. Pelin muut äänet ja työpöydän
biisi soivat pelin omassa soittimessa.
**Säikeet selaimessa:** säikeettömässä selainversiossa `Thread.start` palauttaa OK, mutta funktiota ei koskaan ajeta ja `is_alive` jää
todeksi, joten säikeen odotus ei pääty (8.–25.12.2026 "Aloita peli" ja "Jatka peliä" jumittuivat selaimessa vaiheeseen "Pyörä…").
Taustatyö tehdään siksi aina `taustarakennus.gd`:n kautta: `kaytossa()` on epätosi ilman säikeitä ja `--selaintapa`-ajossa, ja vaiheet
ajetaan pääsäikeessä. `WorkerThreadPool` toimii selaimessa (tehtävä ajetaan heti pääsäikeessä).
**Selaimen näppäimet ja sulkeminen:** Godot estää kaikkien näppäinten oletustoiminnon, joten vientiasetusten `html/head_include` päästää F5:n,
Ctrl+R:n ja Cmd+R:n selaimelle. "Lopeta"-painiketta ei ole selaimessa (`menu.gd`): moottorin sulkeminen jättäisi sivulle elottoman kuvan.
**Selaimen kokeiluversio (#526, `scripts/kokeilu.gd`):** Web-vienti saa ominaisuuden `kokeilu` (`export_presets.cfg custom_features`), ja
siinä on vain Paapeli. Työpöydällä sama on `-- --kokeilu`. Jokainen matka pois kutsuu `main.gd _kokeilu_esto`:a, joka avaa lähtöikkunan
(`menu.gd open_lahto`); mopo kääntyy kävelyalueen reunalla (`_kokeilu_raja`), eikä Vaalan karttaa rakenneta (`mopo_trip.gd vaala_solmu`,
`set_world`). Uusi matka pois Paapelista tarvitsee saman kutsun. Vaalan, Kajaanin ja retkien tiedostot jättää pois Web-asetuksen
`exclude_filter`; `vientipaketti.py` tarkistaa, etteivät ne ole mukana eikä mikään `preload` viittaa niihin. Testi:
`tools/testit/aja.sh scene kokeilu --kokeilu`. Paketista ajettuna: `godot --main-pack <index.pck> -- --kokeilu --selaintapa`.
Etusivu on `tools/web/index.html` ja peli sen alla `peli/`.
**Asennuspaketit (#526):** `release.yml` tekee Windowsille NSIS-asennusohjelman (`tools/asennus/windows.nsi`), Macille `.dmg`:n (`mac.sh`) ja
Linuxille AppImagen (`linux.sh`) sekä zipit, käynnistää jokaisen omalla alustallaan (Windowsilla myös päivitys ja poisto,
`kokeile_windows.ps1`) ja päivittää latest-julkaisun vain mainista. Jos GitHub ei anna Mac-konetta (vaihe peruuntuu alkamatta), Latest
julkaistaan ilman Macia (`ilman_macia.sh`): vanha `.dmg` jää, ja `versio.json`in `alustat.macos` kertoo Mac-pelille sen version, jotta
se ei tarjoa päivitystä, jota ei voi ladata. Ajo näkyy silti punaisena. Mac-paketin saa ajamalla uusimman ajon epäonnistuneet vaiheet uudelleen (vanhan ajon uusinta veisi `latest`in taaksepäin). Jos
Mac-vaihe alkoi ja epäonnistui, ei julkaista mitään; Stable vaatii aina kaikki alustat. Tiedostonimet ovat myös `kokeilu.gd`:ssä, etusivulla ja README:ssä.
**Versiot ja julkaisu (#527):** kanavia on kaksi. *Latest* on jokainen mainin push (tagi `latest`, testaajille). *Stable* on numeroitu versio, joka
julkaistaan käsin: Actions → Julkaisu → Run workflow, haara `main`, versionumero (`1.1`, edellistä suurempi) ja muutokset lyhyesti pelaajalle;
syntyy julkaisu `v1.1`. GitHubin "latest release" on Stable heti ensimmäisestä numeroidusta versiosta alkaen, joten etusivun, README:n ja
`kokeilu.gd`:n osoitteet (`releases/latest/download/…`) osoittavat siihen; ennen sitä ne ovat Latest.
`tools/asennus/versio.py` kirjoittaa CI:ssä ennen vientiä version `project.godot`iin (`config/version`, `[normipaiva] versio/*`; siitä myös Windowsin ja
Macin tiedostotiedot) ja julkaisuun `versio.json`in: kanava, numero, commitin aika, päiväys, muutosteksti (Latestissa PR:n otsikko) ja pakettien
osoitteet. Versiota ei muuteta gitissä. Peli (`scripts/paivitys.gd`) vertaa commitin aikaa, ei numeroa: kanavat ovat keskenään vertailtavissa, eikä
Latestista Stableen vaihtava saa tarjousta vanhemmasta. Peli ei lataa eikä asenna mitään, ja selaimeen avataan vain oman sivun tai pelin
GitHub-julkaisun https-osoite. Lähdekoodista ja selaimessa versiota ei ole, eikä mitään kysytä tai haeta. Näkymien kokeilu lähdekoodista: aja
`versio.py --aika 1 --commit abc1234 --numero 0.1`, käynnistä peli ja palauta `git checkout project.godot`. Tallennusten säilyminen
päivityksessä kokeillaan CI:ssä joka alustalla (`kokeile_paivitys.sh`, `kokeile_windows.ps1`). Vietyä peliä lyhyesti ajettaessa (`--quit-after`)
lisää `-- --ei-taustarakennusta`: jos tallennus on, kesken katkennut taustarakennus kaatuu (koodi 134).
**Selainversion kokeilu paikallisesti:** Godot 4.7.2 ja `web_nothreads_release.zip` vientipohjiin, valmiit välimuistit (alla),
`godot --headless --path . --export-release Web <kansio>/index.html`, `python3 tools/web/jaa_paketti.py <kansio>`,
`python3 tools/web/alkuvideo_sivulle.py <kansio>` (tarvitsee ffmpegin), `python3 tools/web/varjostimet_sivulle.py <kansio>` (tarvitsee Chromen),
`python3 -m http.server --directory <kansio>` ja sivu auki Firefoxissa ja Chromiumissa. Kokeile vähintään: Aloita peli
alkuvideoon ja pihalle asti, Esc-valikko, F5 ja "Jatka peliä". Työpöydän `--selaintapa` ei korvaa tätä. CI (`pages.yml`) avaa viedyn
version päättömässä Chromessa, napsauttaa "Aloita peli" ja odottaa alkuvideon ja latauksen loppuun: `python3 tools/testit/selainkaynnistys.py <kansio>` (vaiheiden kestot konsolista;
WebGL ohjelmistopiirrolla, joten piirron nopeutta se ei mittaa). Se antaa `loput.pck`:n vasta, kun maailma on rakennettu, ja vika on myös
alkulatauksesta puuttuva tiedosto tai ääni sekä valmis välimuisti, joka ei osu.
**Selainversion lataus (#526):** `tools/web/jaa_paketti.py` jakaa viedyn paketin kahtia. `index.pck` riittää valikkoon ja pihaan, ja
`loput.pck` (äänet, myöhemmät hahmot) latautuu taustalla heti pelin käynnistyttyä (`scripts/loput.gd`, sivun `window.loput`).
Uusi peli rakentaa pihan odottamatta sitä, tallennettu peli odottaa sen ensin, ja Kaisuan tila ja pihan ensimmäinen kuva tehdään vasta, kun
se on liitetty ("Haetaan ääniä ja kuvia: N %"). Uusi tiedosto, jota tarvitaan ennen sitä, menee listaan `ALKU`; skripti ei saa `preload`ata `loput.pck`:n tiedostoa (jako
pysähtyy virheeseen). Selaimessa `audio.gd` lataa äänen vasta ensimmäisellä soitolla, ja `Loput.puuttuu()` kertoo, saako ääniä jo soittaa.
Julkaisu pakkaa äänet selainta varten tiiviimmin (`tools/web/aanet_pienemmiksi.py`; repon tiedostot eivät muutu). Latausruudun takana ei
piirretä 3D-kuvaa, eikä kokeiluversio rakenna kaupan ja Pitkän Tanelin sisätiloja. Kaikki tämä koskee vain selainta:
`MeshBundle.selaimelle()` on tosi selaimessa, leivonnassa ja lipulla `-- --valmis-valimuisti`. Maaston törmäys tehdään neliöpaloina kaikilla
alustoilla (`terrain.gd tormays`, testi `aja.sh --headless tscn tools/testit/maaston_tormays.tscn`). Vaiheet näkee lipulla `-- --ajastus` (`scripts/ajastus.gd`).

| Mittaus 27.12.2026 (päätön Chrome, 4 ydintä, ohjelmistopiirto, paikallinen palvelin) | Ennen | Nyt |
|---|---|---|
| Ladattava ennen pelin käynnistymistä (gzip) | 161 Mt | 66 Mt |
| Taustalla ladattava (gzip), video mukana | – | 63 Mt |
| Sivun avaamisesta maailman valmistumiseen | n. 66 s | 32 s |

Uuden pelin alku samalla koneella: valikko n. 10 s sivun avaamisesta, alkuvideo 0,4–2,3 s painalluksesta ja maailma valmiina videon alla
n. 22 s painalluksesta (ennen video odotti maailman valmistumista).
Pihan ensimmäiset kuvat vievät ohjelmistopiirrolla noin 35 s (näytönohjaimella pääosin varjostimien käännöstä). Ennen ne tulivat vasta pelin
alettua ja jähmettivät sen 11 s:ksi; nyt pisin ruutu pelin alettua on 1–3 s.

Oikealla näytönohjaimella varjostimien käännös on suurempi osa ajasta (V-182), joten luvut eivät ole samat käyttäjän koneella.
**Varjostimet selaimessa (#526):** Godotin Compatibility-piirto kääntää jokaisesta materiaalista myös oletusversion, jossa ovat kaikki
valotyypit ja valokartta. Windowsin selaimissa (ANGLE/D3D11) yksi vei 1–10 s, yhteensä noin 90 % käännösajasta. Pelissä ei ole valokarttoja,
joten niillä ei piirretä (0 / 422 000 piirtokutsua pihalla ja valikossa). Web-asetuksen `html/head_include` vaihtaa ne parin rivin
tyhjiin varjostimiin: varjostin, jossa on `BASE_PASS` mutta ei `DISABLE_LIGHTMAP`. Jos peliin lisätään `LightmapGI` tai Godot päivitetään, tarkista tämä: vika näkyisi mustina pintoina
vain selaimessa.
**Varjostimet ennakkoon:** peli kääntää varjostimet yksi kerrallaan ja odottaa jokaista, vaikka selain osaisi kääntää monta rinnakkain.
Siksi sivu (`tools/web/varjostimet.js`) antaa ne selaimelle heti avauduttuaan, ja ne kääntyvät taustalla, kun peliä haetaan ja maailma
rakentuu. Kun peli pyytää varjostinohjelmaa, jonka lähdekoodi on täsmälleen sama, se saa valmiin; muut kääntyvät kuten ennenkin.
Jono annetaan 8 ms:n erissä, ettei valikko nyi, ja maailman rakennuksen tauoissa neljäsosa edellisen tauon välistä (enintään 200 ms): pelkillä
8 ms:n erillä peli ehti jonon edelle, ja valmiina saatiin vain 260 / 590. Ohjelma, jonka peli ehti kääntää itse, jää jonosta pois.
Kesken saa olla kerrallaan enintään 60 ohjelmaa ja ennen pelin käynnistymistä puolet ytimien määrästä, ja ohjelma linkitetään vasta, kun
selain on lukenut sen varjostimet: kerralla annettu jono pysäytti Windowsissa koko selaimen, ja valikko tuli vasta 50 s:ssa (ennen 11 s).

Mitattu 28.12.2026 Windowsin Chromessa ilman näytönohjainta, ennen ja nyt peräkkäin samalla koneella (koneiden nopeus vaihtelee):

| Kesken enintään | Koko lataus | Pisin ruutu latauksessa |
|---|---|---|
| 24 (2 ajoa) | 146 -> 110 s, 155 -> 107 s | 9,9 -> 5,0 s, 9,6 -> 6,2 s |
| **60** (3 ajoa, käytössä) | 119 -> 73 s, 141 -> 87 s, 123 -> 71 s | 7,7 -> 4,5 s, 9,1 -> 4,7 s, 7,8 -> 3,1 s |
| 120 (1 ajo) | 114 -> 61 s | 6,7 -> 8,7 s |
| 250 (1 ajo) | 122 -> 69 s | 7,8 -> 5,5 s |

Valikko tulee yhtä nopeasti kuin ennen (11–15 s). Firefoxissa pakotettu jono ei auttanut tälläkään tavalla (166 -> 160 s, valikko 19 -> 105 s).

Luettelon (`varjostimet.bin`, n. 0,2 Mt, 590 ohjelmaa) nauhoittaa CI joka viennissä: `python3 tools/web/varjostimet_sivulle.py <kansio>` pelaa sivun
latauksen loppuun päättömässä Chromessa (n. 2,5 min). Linuxissa nauhoitettu luettelo osuu myös Windowsissa (590/591). Vanhentunut
luettelo vain hidastaa; `selainkaynnistys.py` vaatii, että vähintään 90 % osuu. Ennakkokäännöstä ei käytetä, kun
  - selain ei käännä rinnakkain (`KHR_parallel_shader_compile` puuttuu): Firefoxissa jono pidensi latauksen 83 sekunnista 119:ään;
  - jono vie sivulta yli 12 ms ohjelmaa kohti (Windowsin Chromessa noin 1 ms);
  - pelaaja on vaihtanut laadun: luettelo on tehty ensimmäisen latauksen laadulle (matala), ja laatu vaihtaa lähes jokaisen varjostimen. Peli
    kertoo laadun sivulle (`localStorage normipaiva_laatu`, `main.gd _selaimen_laatu`).

Sivu luo pelin WebGL-kontekstin itse ennen peliä nauhoituksessa mitatuilla asetuksilla, ja peli saa saman. Tila näkyy selaimen konsolissa: `varjostimet`
(`osumat`, `ohi`, `tila`). Ohjelmistopiirrolla Chrome ei ilmoita rinnakkaista kääntämistä, joten testit pakottavat sen päälle
(`window.varjostimet_aina`). Virhetapaukset ilman peliä, muutamassa sekunnissa: `python3 tools/testit/varjostimet_ennakkoon.py`.
**Varjostimet erissä ja tulien varjostimet:** selain kääntää varjostimet pääsäikeessä. Kun ne tulevat kerralla, sivu ei vastaa, ja Chrome näyttää
noin 15 s:n jälkeen "Sivu ei vastaa". Siksi latauksen `_piirra_piha` piirtää kuvat `scripts/piirto_erina.gd`:llä: ruudussa on
kerrallaan vain muutama kappale, joiden varjostinversiota ei ole vielä käännetty (versio = varjostin + kappaleeseen osuvat, kuvassa olevat
piste- ja kohdevalot), ja kaikki muut ovat piilossa, kunnes `valmis()` tuo ne esiin. Koko pihan piirto joka erässä vei CI:n koneella
3–4 s ruudulta, ja lataus ylitti 8 minuutin aikarajan. Versio merkitään käännetyksi, kun sen kappale on kuvassa ja
näkyvyysetäisyydellään (`visibility_range`); jos laskenta erehtyy, varjostin kääntyy vasta pelissä. Vertaa siksi muutoksen jälkeen
käännettyjen varjostimien määrää (`selain_mittaus.py`, latauksen jälkeen 590). Syttyvä valo tarvitsee jokaisesta
ympärillään olevasta pinnasta uudet versiot (varjostavasta pistevalosta vielä omat lisäversiot), joten latauksessa piirretään myös pihan tulet (sauna, palju, nuotio, savustin) sytytettyinä. Uusi valo pihalle:
lisää se `_piirra_tulet`-funktion `tulet`-listaan, ja vältä varjoja, jos valo ei niitä tarvitse. Samassa latauksessa piirretään myös sade
(`kaisua.gd lammita_sade`: hiukkasten laskennan varjostimet ovat hitaita) ja repun hahmokuva (`inventory.gd lammita`: oma 3D-maailma ilman
usvaa ja varjoja). Auringon varjon päälläolo, kaskadit ja pehmennys sekä
hehku ja SSAO vaihtavat jokaisen pinnan varjostimen, joten selaimessa ne valitaan latauksen laadun mukaan (erittäin matala, matala tai
vähintään keski, `main.gd _selaimen_laatu`). Laadun vaihto kesken pelin muuttaa vain varjon etäisyyttä ja tarkkuutta, ja valikko kertoo,
että loput vaihtuvat, kun sivu ladataan uudelleen (`Settings.laatu_huomautus`). Latauspalkista `PIHAN_ALKU`:n jälkeinen osa on näitä kuvia (`PIHAN_VERSIOT` = montako varjostinversiota
niihin noin kuuluu; `--ajastus` tulostaa oikean luvun). Kun selaimen lataus kestää yli 8 s, latausruutuun tulee
teksti "Tässä menee hetki…" (`_lataus_nayta`), jottei hidasta latausta luulla jumiksi. Jos lataus on kesken alkuvideon loputtua, sivu näyttää
itse samannäköisen latausruudun (`window.alkuvideo.kerro`); muuta molempia, jos muutat toista (`main.gd _loading_show`). Mittaus: `python3 tools/testit/selain_mittaus.py <web-kansio tai
https-osoite/> [--ajuri=…]` pelaa vietyä peliä Chromessa ja tulostaa vaiheittain pisimmän ruudun ja käännetyt varjostimet; yli 5 s:n ruutu on
vika. `selain_ajuri_lataus.gd` = pelkkä ensimmäinen lataus, `selain_ajuri_jarvi.gd` = kävely laiturille ja kalastus, `selain_ajuri_tilat.gd` = tulet, ilta, sade, reppu ja asetusten vaihto. `--korvaa=
scripts/x.gd=scripts/x.gd` vaihtaa skriptin ilman uutta vientiä; ei `mokki.gd`, `vaala.gd` eikä `forest.gd`, koska valmis välimuisti kuuluu
niiden tiivisteeseen ja metsä jäisi pois (näin kävi 28.12.2026). Linuxissa Chrome piirtää ohjelmistolla ja kääntää nopeasti, joten totuus on
Windowsissa: Actions -> "Selain Windowsissa" (`selain_windows.yml`, käsin) mittaa julkaistun pelin Direct3D:llä.
**Kajaani selaimessa (V-800):** ilman säikeitä Kajaani rakentuu juna- tai bussimatkan aikana pääsäikeessä paloina (`kajaani.gd
rakenna_vaiheittain`): pitkien vaiheiden silmukoissa on hengähdyspaikkoja (`await _henki("nimi")`), joissa piirretään ruutu, kun pala on
kestänyt 30 ms (latausruudussa 200 ms). Taustasäikeessä ja kerralla rakennettaessa `_henki` palaa heti. Uuteen raskaaseen silmukkaan (hahmot,
autot, kyltit) lisätään oma `_henki`; funktio, jossa se on, kutsutaan `await`illa. `matka_tokkiminen.gd -- --selaintapa` tulostaa yli 120 ms:n palat.
**Paketin datatiedostot:** Godot vie itse vain resurssit; omat `.bin`-tiedostot (maastot, puut, ilmeet) tulevat pakettiin vain, jos
`export_presets.cfg`:n `include_filter` mainitsee ne (kaikissa neljässä paketissa). `python3 tools/testit/vientipaketti.py <paketti.pck>`
luettelee puuttuvat, ja `pages.yml` ajaa sen jokaisessa viennissä. Paketin saa ilman vientipohjia: `godot --headless --path .
--export-pack Web <paketti.pck>`, ja peli käynnistyy siitä komennolla `godot --main-pack <paketti.pck>`. Testit ajetaan
projektikansiosta, joten ne eivät huomaa puuttuvaa tiedostoa: Kajaani ja ralli eivät toimineet julkaistuissa paketeissa ennen 25.12.2026.
**Paketin koko:** `export_presets.cfg`:n exclude_filter jättää kaikista paketeista pois vanhan hahmomallin (`Superhero_*`, `T_*`,
`hair/`; look `"mpfb": false`, jota käyttävät vain testit) ja äänet, joita ei soiteta. Jos jokin niistä otetaan taas käyttöön pelissä,
poista se suodattimesta: `vientipaketti.py` ei ilmoita vanhan hahmomallin puuttumisesta (`VAIN_TESTIT`). Jpg-lähteiset värikuvat
tuodaan häviöllisinä (`compress/mode=1`, laatu 0,92; ero lähteeseen PSNR yli 41 dB), normaalikartat häviöttöminä.
**Valmiit välimuistit selainversiossa:** maastot, tiet ja ajoverkot lasketaan GDScriptillä ja tallennetaan levylle
(`mesh_bundle.gd`, `user://cache`; hahmoverkot `character.gd`, `user://hahmot`). Selainversion julkaisu (`pages.yml`, vaihe
"Valmiit välimuistit") ajaa pelin kerran xvfb:llä ja Mesan ohjelmistorenderöinnillä (`--headless` antaisi tyhjät meshit)
skriptillä `tools/selain_valimuistit.gd`, joka rakentaa Neittävän ja mökin (ilman lippua `-- --kokeilu` myös Vaalan ja Kajaanin) ja kopioi tiedostot kansioon
`valmis_valimuisti/` (ei gitissä, ei työpöytäpaketeissa: `export_presets.cfg` exclude_filter) zstd-pakattuina (`MeshBundle.pakkaa`). Mukana ovat
myös raivatut puut (`forest.gd tallenna_valmis`) ja vesi, joten raaka puudata ei ole selainpaketissa. Avaimen tiiviste
lähdetiedostosta otetaan aina `MeshBundle.lahde_md5`:llä: viedyssä pelissä `.gd` on tavukoodia ja `FileAccess.get_md5` antaisi tyhjän.
Työpöydän paketissa tiiviste lasketaan `.gdc`-tiedostosta, joten päivitys laskee muuttuneen maaston kerran uudelleen (V-927).
Jos puihin tai veteen alkaa vaikuttaa uusi tiedosto tai skripti, se lisätään avaimeen (`vaala.gd _build_trees`, `_build_terrain`,
`mokki.gd _lataa_metsa`). Vientiversio lukee ne, kun oma
välimuisti puuttuu tai sen avain ei täsmää (`MeshBundle.kayta_valmista`; editorin Godotilla `-- --valmis-valimuisti`).
Leivonnan epäonnistuminen pysäyttää julkaisun, koska puut puuttuisivat. Välimuistit ovat paketissa 16 Mt. Paikallisesti: `HOME=$(mktemp -d) godot --path . --script tools/selain_valimuistit.gd -- --kokeilu`.
Jotta valikko vastaa latauksen aikana, pääsäikeen vaiheiden välissä piirretään ruutu: pelaaja, kauppa ja mopomatka erikseen, Vaalan lapset
erissä (`taustarakennus.gd liita_vaiheittain`), mopo ja jokainen liikenneauto omassa ruudussaan (`mopo_trip.gd ensure_built_vaiheittain`),
rikosjuonet osa kerrallaan (`main.gd _rikos_init_vaiheittain`), mökin piha vaihe kerrallaan ja sen metsä raivausruudukkoineen taustasäikeessä
(`mokki.gd ensure_built_vaiheittain`, `Taustarakennus.saie`) ja Kaisuan tila vaihe kerrallaan (`kaisua.gd build_vaiheittain`; `built` on tosi
vasta lopussa, ja `build()` kesken rakennuksen ajaa loput heti). Pisin jähmettymä 1,9 s -> 0,58 s (V-189).
Mittari `tools/testit/ennakkovalikko.gd` (`JATKA=1`, `UUSI=1`, `LOPETA=1`, `KUVA=<alku>`). `KAMPPA=1 JATKA=1`: kämppäkodin
jatko (luku 6) oikean päävalikon kautta (V-262). Aja omalla kodilla, jonka
`Library/Application Support/Godot/app_userdata/Normipäivä/normipaiva.cfg` on kopio testitallennuksesta:
`HOME=<koti> KAMPPA=1 JATKA=1 tools/testit/godot_jono.sh --path . --script tools/testit/ennakkovalikko.gd`.

**Tarinan läpipeluu** `tools/testit/lapipeluu.gd` (2026-12-11): uusi peli tyhjällä HOME:lla päävalikosta ("Aloita peli", alkuvideo, avaus) ja luku 1 Arki oikeilla syötetapahtumilla (`Input.parse_input_event`, jotta myös keskusteluikkunat saavat ne): alku klo 19, Santtu vastaan, ensimmäinen puhe ja "Mitäs nyt tehtäis?", halot nuotiolle, iltakahvit tuvassa ja Santulle, kanto ja lappujuttu, yö ja päivän 2 heippalappu ja päiväkirja, sitten hommapäivät, saunakorjaus, Kaisua ja mopon avaimet (näytös 2). Siirrot kohteelle teleporttina. Ajuri toimii kuin pelaaja, kun jokin menee sivuun: auki jäänyt valintavalikko (huussi, saappaat) suljetaan Q:lla, jumiin jäänyt minipeli pelin omalla lopetuksella, Esc vain auki olevaan puheeseen (muuten taukovalikko), liikkuvan Santun viereen mennään useasta suunnasta, kunnes puhekehote näkyy (pingiskehote "Haasta Santtu" ei kelpaa, ja auki jäänyt pingis lopetetaan sen `finished`-signaalilla), saunakorjauksen jo tehdyt vaiheet ohitetaan ja savuluukun päällä oleva ampiaispesä (lista tai lisähomma) hävitetään ensin. Tulostaa vihjeet ja viestit (`LP`), jumit (`TESTI VIKA jumi`) ja kuvat KUVA-kansioon: `HOME=$(mktemp -d) KUVA=/tmp/lp godot --path . --script tools/testit/lapipeluu.gd`. Pullin jälkeen aja ensin `godot --headless --import --path .`, muuten uudet mallit (esim. `*_lisa.glb`) eivät lataudu.
**Taustarakennus** (`scripts/taustarakennus.gd`): `aja` irrottaa kartan puusta ja ajaa vaiheet omassa säikeessään (Thread) (vaiheet eivät saa käyttää
puuta: ei `to_global`, `global_transform`, kameraa), `liita` palauttaa sen ja ajaa puuta tarvitsevat vaiheet (Kajaanin liikenne, Vaalan yhdistäminen).
Ei WorkerThreadPoolia: Godot 4.7:ssä jokainen sen tehtävässä ladattu polku jättää sulkiessa vuotovaroituksen. Sulkeminen
(`lopeta`) odottaa kesken olevan säikeen loppuun ja vapauttaa puusta irrotetut solmut, myös pakotetussa lopetuksessa (Ctrl+C,
Cmd+Q). Rikosten osat purkavat viittaussilmukkansa (`osa.gd vapauta`, esim. temput ja sen temppuoliot), kun main vapautuu.
Testi `tools/testit/sulkeminen.gd` (tavat otsakkeessa): sulkiessa ei saa tulla rivejä `leaked` tai `still in use`.

Godot purkaa GDScriptin ennen säieallasta ja kesken jääneitä korutiineja, ja niihin jäänyt lambda kaatoi pelin sulkiessa muistivirheeseen
(rc 134, "corrupted size vs. prev_size"), kun peli suljettiin latauksen tai karttojen rakennuksen aikana. Siksi:
- Jokainen `WorkerThreadPool`-tehtävä kuitataan (`wait_for_task_completion`) viimeistään sulkiessa (`tuonti.gd odota`, kutsu `main.gd _notification`).
- Funktioon, joka odottaa (`await`) taustarakennusta, ei paikallista lambdaa. Vaiheelle annetaan sidottu metodi: `_lataa_metsa.bind(f)`.
- Solmu, jota rakennetaan irti puusta, lisätään `Taustarakennus.irti`-listaan, josta se vapautuu myös pakotetussa lopetuksessa.

Testaa muutokset taustarakennukseen: `VAIHE="mökin metsä"`, `TAUSTA=vaala` ja `TAUSTA=kajaani`, kukin myös `PAKKO=1` (Ctrl+C). Paluuarvon pitää olla 0.
Staattiset sanakirjavälimuistit (materiaalit, primitiivit, hahmojen meshit, vaatteiden sovitus, hatut, ajoneuvot), joita molemmat säikeet käyttävät, luetaan ja kirjoitetaan `scripts/lukko.gd`:n kautta (`Lukko.on/hae/aseta`, heikot viittaukset `hae_heikko/aseta_heikko`); lukko on vain sanakirjan käsittelyn ajan, ei arvon laskennan (laskenta voi odottaa pääsäiettä). Uusi jaettu välimuisti tehdään samoin.
Mittari `tools/testit/matka_tokkiminen.gd` (`MATKA=kajaani|vaala`, `KUVA=`): välianimaation näkyvät jumit ennen/jälkeen Kajaani 12,2 s -> alle 0,1 s ja
Vaalan raja 19 s -> alle 0,12 s; mustassa ruudussa 2,2 s ja 1,8 s; perillä Kajaani 22 s -> 17,8 s, Vaala 24 s -> 25,6 s. `--ei-taustarakennusta` vertailuun.
**Matkojen kesto ja jäätyminen (V-630, 24.12.2026):** mopolla Vaalaan ensimmäisellä kerralla 31,9 s -> 18,6 s ja jäätyminen perillä
5,4 s -> 0,2 s, junalla Kajaaniin 31,1 s -> 26 s ja 2,9 s -> 0,2 s. Syyt olivat turnajaiskenttien haku (`turnajaiset.gd VALMIIT`: paikat
valmiina, haku vain, jos paikka ei enää kelpaa), käsien sovitus syliin (`pose.gd limb_points` ja `_fit_hands` kävivät koko verkon läpi)
ja verkkojen luku (alla). Karttaa vaihtava välianimaatio odottaa mustassa, kunnes uusi kartta piirtyy tasaisesti (`cutscene.gd _tasaantuu`).
Diag-ajossa lokiin tulevat rivit `KARTTA VAIHTUI`.

**Verkkojen luku:** `Mesh.surface_get_arrays`, `SurfaceTool.append_from` ja `ArrayMesh.duplicate` lukevat verkon takaisin näytönohjaimelta,
myös `BoxMesh`in ja muiden perusmuotojen. Taustasäikeestä jokainen luku pysäyttää pääsäikeen piirron (ruutu 23 ms -> 70 ms). Karttojen
rakennuksessa käytetään siksi `scripts/verkot.gd`:tä: `st.append_from(Verkot.kuori(m), 0, xf)`, `Verkot.valmis(st)` (kuten `commit`) ja
`Verkot.taulukot(m)`. Tulos on sama. Vaalan rakennus 25,3 s -> 16,5 s, yli 50 ms:n ruutuja 148 -> 11.

**Materiaalit taustavaiheessa (V-267):** säikeessä luotu materiaali ei saa vapautua kesken rakennuksen (esim. hahmon oletusmateriaali, joka
vaihdetaan heti): moottorin lista päivitettävistä materiaaleista menee rikki, ja peli jää ikuiseen silmukkaan (`p_elem->_root`). Apuri,
jonka materiaali voi vaihtua tai jäädä käyttämättä, kutsuu `Taustarakennus.pida(m)`. Testi `tools/testit/taustarakennus.gd` (tapaukset
`ajo`, `hyppy`, `lataus` ja `jumi`); aja `jumi` usealla rinnakkaisella pelillä, kun taustavaiheisiin tulee uusia materiaaleja.

`mopo_trip.vaala` ei ole muuttuja vaan `_get`, joka rakentaa Vaalan kerralla, jos jokin muu reitti (testi, tallennus, hyppy) koskee siihen:
se on turvaverkko, ja diag-ajossa lokiin tulee `MOPOTRIP Vaala rakennetaan kerralla` ja pino. Pelin reiteillä sellaista ei pidä tulla:
`aja.sh scene kaksikarttaa` (raja) ei tulosta riviä. Neittävän kartan koodi saa koskea Vaalaan vain `_vaala_valmis()`-ehdolla (ei `mopo_trip.vaala != null`).
Raaka solmu ilman rakennusta: `mopo_trip._vaala` (vain data: `road`, `risteys`, `yksi`). Vaalan ratsia, tutka, kolmio-hahmot ja klaffipöytä
alustuvat `vaala_valmis_signaali`:lla.

Mökki ja Vaala ovat kaksi erillistä karttaa samassa kehyksessä (`vaala.gd`: origo mökin osoitepisteessä, x itään, z etelään).
`mopo_trip.gd` luo kaksi `vaala.gd`-instanssia: `neittava` (`Vaala.new("neittava")`: mökin leivonta ja oikea Neittävä rajalle B asti,
ei Vaalan kohteita) ja `vaala` (`Vaala.new("vaala")`: Vaalan aineisto ilman mökin leivontaa ja järviseutua). Näkyvissä ja
prosessoitavana on vain aktiivinen (`mopo_trip.world`, `mopo_trip.alue`); toinen on piilossa ja `PROCESS_MODE_DISABLED` (törmäykset
poistuvat), ja mökki-solmu piilotetaan Vaalassa (`main.gd _on_maailma_vaihtui`). Ennen (yhteinen maailma) mökki ja Vaala olivat
yksi maailma, jossa tiivistetty tie yhdisti ne.

- **Sijoitus:** karttojen kehys (`mopo_trip.gd KEHYS`) + `YARD_C`, siirtyy kehyksen mukana (paikka aina `mokki.global_position`); mökki-solmu on kiertynyt `-YARD_ROT_DEG` ja `y = Mokki.base_y()`.
  Molemmat kartat ovat `mopo_trip`:n lapsia origossa, joten `mopo_trip.to_global(p)` toimii kummankin kartan pisteille.
- **Neittävän kartta** (`vaala.gd _trim_to_neittava`): oma 1:1-data `assets/vaala/neittava/` (`tools/vaala_bake.py --neittava`:
  OSM, MML:n 2 m korkeusmalli, maastotietokanta, laserpuut; suorakulmio x -1300..1300, z -2500..700; tie mökiltä rajan B yli
  250 m). Päätie katkaistaan Neittäväntiellä kohdassa (362, -610) (`LAVAN_RISTEYS`, nimi vanhasta datasta) ja jatketaan OSM:n
  Neittäväntietä pitkin rajan B yli käytävän reunaan (`_extend_to_raja_b`); matka `s` lasketaan uudelleen pelin metreinä. Vaalan talot, sivutiet, radat, parkit ja kohteet (lava, keskusta, satama, Uitto, alikulku) pois; Vaalan tiet
  maastokoodeista metsäksi oikean alueen ulkopuolella. `_build_steps` ohittaa Vaalan rakentajat. Oikea alue (`Mokki.REAL_RECTS`) sai
  neljännen suorakulmion: Neittäväntien käytävä J:stä varaviivalle `RAJA_B_KAYTAVA` (600, -714, entinen raja B) ja 100 m sen yli (OSM `kartta.json` 5107824, maasto `dem_far`, mökin metsä).
  Kulku rajataan oikeaan alueeseen (`reach_clamp`: `Mokki.real_sd`-gradientti).
- **Vaalan kartta:** `_patch_mokki_ground`, `_plan_north`, mökin piha ja järviseutu ohitetaan; puut raivataan päätieltä
  (`_road_tree_clear`). Data on 1:1 omassa kansiossaan (`assets/vaala/yksi/`, ks. "Vaalan kartta 1:1" alla).
- **Raja ja siirto:** mopolla suunnattu ylitys (`mopo_trip.gd _raja_check`): Neittävällä rajaviiva B (`vaala.gd RAJA_B` (-20, -442),
  50 m Keisarintien risteyksen (-66, -422) itäpuolella, reittiä noin 0,5 km pihasta; suunta `RAJA_B_DIR` itään, puolipituus
  `RAJA_B_HALF` 22 m, koska Keisarintie kulkee 30 m sivussa) ja varaviiva itäkäytävän päässä (`RAJA_B_KAYTAVA`, `_raja_lines`).
  Neittäväntielle B:n taakse pääsee Keskimmäisentien polkua (159, -521) pitkin tai metsän kautta: mopolla päätielle tulo polun
  risteyksen itäpuolella (`RAJA_B_POLKU` (175, -528), tie alle `RAJA_B_TIE_M` 12 m:n päässä, `mopo_trip.gd _b_takana`) on
  ylitys (V-57), joten varaviivalle asti ajetaan vain metsää pitkin. Lähemmäs ei voi: Neittäväntien länsihaara
  vie Nuojuankoskelle, Keskimmäiselle ja Salmisille. Matka rajalle `mopo_trip.raja_s()` (HUD, välianimaation matka), Vaalassa paluuviiva päätiellä `PALUU_VAALA_M` = 110 m ennen J:tä länteen. Ylitys -> signaali `raja(suunta)` ->
  `main.gd _on_mopo_raja` ajaa välianimaation `cutscene.gd mopo_ride` (mopo, kuski ja kyytiläinen maantiellä, tienviitta), siirtää kellon
  kerran `HOP_MOPO` (20 min) ja kutsuu `mopo_trip.siirra(alue, paikka, suunta)` (`saapuminen`: Vaalaan päätielle `SAAPUMINEN_VAALA_M` =
  70 m ennen J:tä nokka J:tä kohti, Neittävälle Neittäväntielle (-48, -430) 30 m rajan B länsipuolelle nokka länteen).
  Jäähdytys 5 s (U-käännös saapumisesta työnnetään hiljaa); jalan ja autolla rajalta takaisin (`raja_esto`, viesti), samoin mopolla, kun
  `mopo_trip.raja_kielto` antaa syyn (`rikos/helena.gd raja_kielto`: Helena kyydissä Uittoon, lavalle tai kämpälle; Paapeliin kutsuttu
  Helena pääsee yli). Välianimaation aikana auto tai juna ei osu
  piilossa olevaan mopoon, ja `siirra` palauttaa matkan (`active`). Gasthaus-aamu (`main.gd _gasthaus_morning`: yöpyminen,
  kuolema, huijauskoodi, Katjan loppu) vaihtaa Vaalan kartan mopon sijoituksen jälkeen; `set_world` nollaa `_sync_prev` ja
  `_raja_prev`. Aamu alkaa jalan oven edestä, ja mopo on pihassa (`scene vaalakoodi`). Ratsia, tutka ja Janttu toimivat vain Vaalan kartalla (`_ratsia_logic`, `_poliisi_logic`). Hyppy (juna, kyyti, testit) toisen kartan alueelle vaihtaa
  kartan hiljaa (`sync_world`, kutsutaan `main.gd _process`issa ulkona; `world_at`: Neittävä = `Mokki.real_sd < 0`, paitsi Vaalan ovet
  oikean alueen sisällä, esim. urheilutalo). Jalan jätetty parkkimopo jää omalle kartalleen (V-03, `mopo_trip.gd _mopo_kartalle`,
  `set_world`issa ja `sync_world`issa): toisen kartan alueella (`world_at`, Neittävälle 50 m:n vara) se on piilossa ja pois
  prosessista (`mopo_toisella`, `resume` ei herätä sitä), `park_safe` ei siirrä sitä, ja se palaa näkyviin samaan paikkaan, kun
  sen kartta on taas aktiivinen. `main.gd _mopo_home` ja `start` nollaavat lipun. Mökin tilassa piilossa oleva mopo näkyy
  minikartan reunalla, ja mökin tilan tallennus säilyttää sen paikan (`_jatko_ulko` "nakyvissa", `_jatka_mokki` piilottaa
  sen `_mopo_kartalle`lla).
- **Viittaukset:** `mopo_trip.vaala` = Vaalan kohteet (lava, keskusta, asema, satama, Uitto, rikokset Vaalassa), `mopo_trip.neittava` =
  mökki ja järviseutu (Salminen, tynnyrisauna, laavu, kalastus, RC-helikopteri, mökin mopopaikka), `mopo_trip.world` = pelaajan kohdan kyselyt
  (maasto, vesi, kahlaus, autovarkaus, takaa-ajon maa). `main.gd _alue()` palauttaa kartan.
- **Testikohtaukset:** `_start_mopo()` lähtee aina Neittävän kartalta, joten Vaalan paikkoja kuvaava testi aloittaa
  `main.gd _test_mopo("vaala")`:lla (mopo Siitarin ovelle, Vaalan kartta aktiiviseksi). Pelkkä kameran siirto ei vaihda karttaa:
  `sync_world` seuraa pelaajaa, joten hypyssä toiseen karttaan siirretään myös pelaaja tai kutsutaan `set_world` (esim.
  `mokkireitti`, `asennot_f.gd`, `vaala_ajo.gd`, jossa `raja_kielto` pitää Vaalan ajot Vaalan kartalla).
- **Maasto:** `vaala.gd _patch_mokki_ground` (vain Neittävä) leipoo maaston mökin omaksi kävelyalueella ja oikealla alueella.
  Likasen pinta on 125,34 m. Mökki ei rakenna omaa maastoa eikä vesiä: `Mokki.shared` (asettaa `world_builder`, joka palauttaa
  Neittävän kartan). Kävelyalueella mökki rakentaa oman metsänsä, sora- ja metsätiet ja naapuritalot.
- **Tie ja maasto:** Neittävän päätien maasto tasataan tielle (`vaala.gd _grade_neittava_road`: profiili poikkileikkauksesta,
  tasoitus pitkin tietä, 4 m:n liukuma; mökin piha ja Kaisuan tila ennallaan), mökin OSM-nauhat ja pihatie leikataan
  maastoruudukolla kuten Vaalan nauhat (`mokki.gd _strip_mesh_conform`), ja harvojen maastotasojen pisteet laskettiin tiekäytävässä
  tiepisteiden alimpaan korkeuteen (`vaala.gd _coarse_road_low`), ettei kaukaa katsottu tie uppoa. Mittaus
  `--scene=vaala_ajo --ajo=tienmaa` (nauhan pinta vs. maastolohkot ja törmäyspinta 2 m välein, poikkileikkaus), kuvat
  `--ajo=tienkuvat[:s1,s2,...]` (tien tasolta, ylhäältä ja viistosti matkan s kohdalta; `--vari` värjää pientareen magentaksi
  ja soran vihreäksi, jolloin asfaltin raot näkyvät). Vaalan kartan kohta kuviin: `--ajo=kuva [--x= --z=] [--r=]`
(oletus Siitarin ja Osuuspankin puoliväli; ylhäältä, viistosti ja maantasolta neljästä suunnasta). Sivuteiden päät
liitetään latauksessa (`vaala.gd _liita_sivutiet`, rivit `VAALA liitos`): leivonta katkaisee sivutien 6 m:n näytteinä
reitin kohdalta, ja pää jäi jopa 12 m irti (Vaalantie Siitarin edessä, Käpytie, Rantatie, Rimpitie). Ajotien pää jatketaan
reitille (alle 16 m) tai toiselle ajotielle (alle 10 m), jos pää osoittaa sitä kohti (60°) eikä jatke kulje rakennuksen
läpi; Vaalassa 21, Neittävällä 10 päätä. Kajaanissa vastaava `kajaani.gd _liita_kadut` (OSM:n irralliset pihatiet ja
Keskuskatu, alle 12 m, rivit `KAJAANI liitos`, 11 päätä); kuvat kohdista `kajaani_kuvat.tscn --vrt=<json>`. Tarkistetut
nimetyt päät ovat oikeita: Linnankadun ja Ratakadun välissä kevyen liikenteen yhteys, Ratakatu ja Metsäpellontie
päättyvät kääntöpaikkaan, Sotkamontie ja Kettukalliontie ovat ruudukon ulkopuolella. `vaala.gd _ribbon` täyttää loivat nivelet kiiloilla ja jyrkät
  kiekoilla: ilman kiiloja pätkien väliin jäi kapea rako, josta piennar näkyi vaaleana poikkiviivana. `--ajo=mokki --alku=N` ajaa tiet N:stä alkaen.
  `--ajo=mokki` katkaisee tiet 15 m ennen rajaviivaa B (Neittäväntie) ja varaviivaa itäkäytävässä (`vaala_ajo.gd _before_b`): käytävän pohjoisreunan metsäautotie
  ylittää viivan (564, -795), ja ylitys aloitti matkan Vaalaan kesken testin (mopo Vaalaan, aikaskaala 1,0, loput tiet jumissa ketjuna).
  Jos ajo silti ylittää rajan, testi kirjaa ongelman ja lopettaa yhteenvetoon.
- **Kävelyalue:** jalan mökillä pysytään ympyrässä (`main.gd _mokki_zone_clamp`); `Mokki.in_area` on sama ympyrä.
- **Kartat:** minikartta ja paperikartta (M) piirtävät pelaajan kartan (`_minimap.vaala = mopo_trip.world`, `paper_map.gd _v_alue`):
  Neittävä (mökki, järviseutu, mökin OSM-tiet, otsikko NEITTÄVÄ, rajattu B:n itäpuolelta) tai Vaala (keskusta, lava, otsikko VAALA,
  rajattu paluuviivan länsipuolelta). Rajalla on merkki ("Vaalaan (mopolla)", "Neittävälle (mopolla)"; tutkassa V ja N).
- **Mopo kuten pyörä:** F nostaa selkään (`main.gd _mopo_board`) ja pois (`_mopo_dismount`). Kävelyalueella ympäristö toimii kuten jalan
  (`_mopo_zone_logic`); alueen reunan yli Vaalan tila (`_in_vaala`: ovet, liikenne, kompassi) alkaa mopon kohdalta Neittävän kartassa
  (`_start_mopo(false, true)`), ja alueelle tultaessa se päättyy (`finished("home")`). Kompassi näyttää toisen kartan kohteeseen
  rajan kautta (`target_global`).
- **Testit:** `--scene=kaksikarttaa` (mopolla B:n yli ja takaisin: kartta, kello, saapumispaikka, mökin näkyvyys, kuvat välianimaatiosta,
  saapumisista, minikartoista ja paperikartoista; jalan rajalla; rivit `KK V-03`, `KK V-07`, `KK V-57` ja `KK V-58`),
  `tools/testit/aja.sh --ei-kuvia tscn tools/testit/kaksi_karttaa.tscn` (molempien karttojen rakennus: ovet, raja B ajettava,
  `KK V-06` mokki_map), `--scene=yhteinenmaailma`, `--scene=yhteinenajo`, `--scene=vaala_ajo --ajo=yhteys`
  (molemmat kartat) ja `neittavan_tiet`. Mitatut luvut: J = Pahalahdentien alku (362,35, -609,52), päätien näyte 459-460 (s 9772-9847);
  raja B (-20, -442), varaviiva (600, -714); Neittäväntie OSM (-79,-416) -> (159,-521) -> (709,-762).

**Kajaanin sillat laserista** (`tools/kartta/kajaani_sillat.py` -> `assets/kajaani/sillat.json`, `kajaani.gd
_lue_sillat`, `_bridge_laser`): korkeusmallista sillat on poistettu, joten vanha silta kulki päiden välillä suorana ja
radan ylitykset jäivät 3–5 m liian mataliksi (kevyen liikenteen silta radan yllä 152 m, laserissa 155,7 m). Nyt kansi
kulkee laserin korkeuksia 4 m paloina, maalla sen alla on betonipalkki ja seinämäiset välitukipilarit 18 m välein
(ei 4 m lähempänä raidetta eikä tien päällä, ei vedessä). Sotkamontien eritasoliittymässä korkeusmallista puuttui
radan ja ohitustien siltojen välinen penger (tie kulki kuopassa 147 m, laser 153 m): solmut korvataan laserin maalla.
Linnansilta ja profiiliton silta (kansi ja maa vuorottelevat laserissa) tehdään vanhalla `_bridge`:llä. Linnansillan päissä on teräksinen
liikuntasauma ja luiskat jalkakäytäviltä maahan (`_build_linnansilta`, myös törmäys), ettei kannen pää jää pykäläksi. Kuvat
`kajaani_kuvat.tscn --vrt=<json>` radan varresta (esim. kamera `[-490, 74, 2.5]`, kohde `[-445, 69, 4]`).

## Vaalan kartta 1:1

Vaalan kartta (`Vaala.new("vaala")`) lukee oman datansa `assets/vaala/yksi/` (`tie.json`, `maasto.bin`, `puut.bin`;
`vaala.gd tie_path`, `maasto_path`, `trees_path`). Kehys on sama karttakehys kuin mökillä (origo Kaisuantie 62, x itään,
z etelään), eikä mitään ole tiivistetty eikä siirretty: tie, kadut, rakennukset, vedet, maankäyttö ja puut ovat
oikeilla paikoillaan (OSM, MML:n 2 m korkeusmalli, maastotietokanta, laser 2011, VMI 2023). Tien näytteiden `s` on
todellinen reittimatka mökiltä (s_J = 10 242 m lavan risteyksessä, Siitari 11 582 m). Neittävällä (ja testien `alue` "")
on oma 1:1-datansa `assets/vaala/neittava/` (`--neittava`, ks. "Kaksi karttaa"). Vanha tiivistetty data ja sen
jälkikäsittelyskriptit on poistettu (`tools/vanhat/`).

- **Leivonta** (järjestys; lähdeaineiston välimuisti n. 550 Mt, haetaan automaattisesti, `tools/kartta/LUEMINUT.md`):
  1. `venv/bin/python tools/vaala_bake.py --yksi --cache <välimuisti>` (n. 5 min): `YKSI`-tila: kertoimet 1, ei `lake_cut`ia,
     `BUILDING_SCALE`a, `DROP_BUILDINGS`ia, haaroja eikä reunan rantaleikkausta; `to_game` on identiteetti suorakulmiossa
     `YKSI_RECT`; tien näytteet alkavat `YKSI_S0` = 400 m ennen J:tä. Lopuksi samassa ajossa:
  2. `tools/vaala_lava.py` (lava lat/lonin kohdalle, `SHORE_GAP` (0, ∞): ei siirtoa rantaan, Pahalahdentie ja aita),
  3. `tools/vaala_yksi.py` (pelin mallit OSM-pohjille, ks. alla; satama ja uiton laituri `tools/vaala_satama.py`:llä),
  4. `tools/kartta/puut_teilta.py --yksi` (puut pois teiltä).
  Vanhan datan jälkikäsittelyskriptejä (`vaala_keskusta*.py`, `_torisiirto`, `_kadut`, `_kunnantalo`, `_apteekki`, `_asematie`,
  `_satamatie`, `_kierros`, `_sahanranta`, `_alikulku*`, `_silta_jarvi`, `_kmarket_ymparyra`, `_kirkkotie`) ei ajeta 1:1-dataan:
  niiden siirrot ja kadut (Satamantie, Mäntytie, Rekkatie, Pihlajatie, Koivukuja, Rinnetie, liikenneympyrä) olivat keksittyjä.
- **Kirkko ja apteekki:** kirkko (`vaala_talot.gd kirkko` ja `_tapuli`; esikuva Commons "Vaala church.JPG": Dag Englund 1961,
  laajennus 1988) on luonnonvalkoiseksi maalattua tiiltä (`facade.gdshader` laji 0,56: saumat samaa maalia): matala länsisiipi,
  kirkkosali pulpettikatolla, seurakuntasali kaari-ikkunoineen, edessä pergola, ja tien varressa kellotapuli, jolla on saumattu,
  alareunasta levenevä peltihuippu, räystääseen asti ulottuvat säleiköt ja syvennys, jonka kaaren yllä on valkoinen ristikko.
  Pienet osat ovat yhtä verkkoa (`B.Batch`). Apteekki on OSM-pohjan kokoisessa liikerakennuksessa, jolla on loiva
  aumakatto ja ikkunarivit (`vaala.gd _hip_roof`); apteekin lasijulkisivu ja kyltit julkisivun keskellä (esikuvaa ei löytynyt).
- **Kohteet** (`tools/vaala_yksi.py`): kirkko (OSM 178199719), kunnantalo (Kunnanvirasto 225699563), urheilutalo
  (Seurantalo 571067397) ja apteekki (OSM-piste 4683319176, lähin rakennus 20 m) saavat keskipisteen, pitkän sivun ja mitat
  pohjan pienimmästä ympäröivästä suorakaiteesta ja julkisivun lähimmälle kadulle; pohja poistetaan rakennuslistasta, malli
  tulee tilalle. Asema on oikean asemarakennuksen (178199720) päällä, laituri OSM:n laiturista (454541778). Satama on Venesataman
  laiturin (225699613) juuressa, laituri sen suuntaan ja pituinen (48,5 m). Uiton laituri ei ole OSM-kohde: lähin loiva
  rantapaikka Uitontien päästä (185 m). K-Market, Gasthaus, Siitari, hotelli ja Veturitalli ovat omilla pohjillaan
  (vaala.gd ei siirrä hotellia eikä Siitaria 1:1-datassa, `yksi`). Matkakeskus on oikealla pohjallaan (OSM 508285476,
  Järvikyläntie 1; vieressä OSM:n linja-autoasema 9843226558, taksiasema 4977182671 ja pysäkki "Vaalan tori") torin
  länsilaidalla: pohja on taittunut, joten malli (`_build_matkakeskus`, 46 m) on suora pohjoissiiven suuntaan, julkisivu
  itään torille, ja Zabukin luukku on sen eteläpäädyssä (`keskusta.matkakeskus`, `_tori_prep`; kuten vanhassa datassa,
  esikuva 7a66259 `vaala_torisiirto.py`). Zabukin piha ja parkki ovat päädyn edessä (`zabuki_lot`: 8 ruutua Gasthausin
  ja torin välissä, liittymä huoltotielle Vaalantielle). Julkisivun edessä asfalttilaituri katoksesta OSM:n huoltotiehen
  (bussien lenkki; linja-autopysäkki `bussi` katoksella), ja mallin pysäköidyt autot jätetään 1:1-datassa pois (ne katkaisivat huoltotien). Torin laidan talon (534430535, ennen Gasthaus) eteen asfalttipiha (`parkings`) ja
  sorapihatie Vaalantielle; puut pois talon ympäriltä 8 m, pihalta ja pihatieltä (`vaala_yksi.py gasthaus_yard`).
  Valmiiseen dataan: `venv/bin/python tools/vaala_yksi.py --lisat` (kerran; bake ajaa saman). Lavan risteys `risteys_j` (Pahalahdentien alku) ja keskustan puiden harvennus
  `town_thin` ovat datassa. Lavan parkki on aidan ulkopuolella portin edessä (`lava.lot`, kuten vanhassa datassa) ja
  Pahalahdentie päättyy sen ajokaistalle. Sivuteistä leikataan pois ruudukon reunan 10 m, päätien alun eteläpuoli
  (sinne pääsee vain kartan ulkopuolelta), mallien suorakaiteet etupihoineen (polut) ja polkujen päät rakennusten
  seinillä (OSM:n polku vie ovelle; ajoalue ei ulotu seinään).
- **Siirto:** `mopo_trip.gd` laskee saapumisen ja paluuviivan J:stä tietä pitkin (`vaala.risteys`), ja välianimaation matka
  (`mopo_matka()`) on Vaalan saapumisen todellinen `s` miinus Neittävän tien pituus. Vaalan `s` on leivottu vanhalla, noin
  17 m lyhyemmällä pihatiellä, joten siihen lisätään `neittava.pihatie_ero` (`_trim_to_neittava`: ajossa laskettu miinus
  leivottu `s` rajalla B, V-58). Paluun HUD (`real_left`, kohde Paapeli) laskee paluuviivalta Neittävän saapumiseen samoin
  tietä pitkin eikä `mopo_matka()`:lla, joka on B:stä Vaalan saapumiseen (noin 10 m pidempi). Paperikartta rajataan paluuviivan
  takaa sen suunnassa (1:1: etelään Vuolijoentietä).
- **Sijainti maailmassa:** Vaalan kartta on paikallisesti x 6 600-9 000, z -6 800..-4 500, joten maailmassa (`mopo_trip.gd KEHYS.vaala`)
  x n. -1 250…1 150. Hyppy karttojen välillä (`mopo_trip.sync_world`) tunnistaa kartan karttojen ruudukoista (ennen |x|, |z| < 6 000),
  ja urheilutalon sisätila on siirretty pois Vaalan alueelta (`URHEILUTALO_INT_POS`). Testikohtaukset, jotka kuvaavat
  Vaalaa (sahanranta, satama, uittorinne, valentinvaala, vaalakierros), siirtävät mopon Vaalaan ja aktivoivat kartan.
- **Tarkistuskuva datasta** ilman peliä: maankäyttö, tiet, talot ja kohteet kuvaksi (kehittäjän oma skripti; peli:
  `--scene=kaksikarttaa`).
- **Zabukin liittymät** (`vaala.gd _road_link`): vanhan datan tienimet (Vaalantie, Torintie); jos nimettyä tietä ei ole
  30 m:n sisällä (1:1-datassa ei ole Torintietä), liittymä tehdään lähimpään ajotiehen (ei kevyen liikenteen väylä), ja
  jos sitäkään ei ole, liittymä jää pois (ennen `best = INF` ja ääretön monikulmio parkkeihin).
- **Asema ajoalueelta pois:** asemarakennuksen malli (pohjan obb) lisätään `_bld_polys`-listaan (`_build_station`), koska
  rakennussilmukka ohittaa `station_id`:n; ennen ajoalue jatkui aseman läpi ja mopo juuttui seinään.
- **Testit 1:1-Vaalassa** (`vaala_ajo.gd`): `--ajo=tiet` asettaa kellon 12:een jokaisen viivan alussa. Ajo kestää
  aikaskaalalla 6 n. 18 pelituntia, ja klo 2 nukahdus (`main.gd _pass_out`) vei pelaajan Neittävän kartalle; sen jälkeen
  Vaalan viivat ajettiin Neittävän kartalla, jonka `reach_clamp` työnsi mopon oikean alueen kulmaan (900, -2200), ja ajo
  päättyi aikarajaan. Kartan vaihto kesken testin kirjataan viaksi ja palautetaan. `--ajo=kohteet`: reittihaku ei kulje
  puunrunkojen (forest.gd, törmäävät puut) 1,2 m:n sisältä: tien ja rinnakkaisen pyörätien välissä on katupuita ajoalueen
  sisällä, ja reitti kulki niiden läpi (K-Market, apteekki, urheilutalo). `vaala_raja.gd`:n kävelylähdöt 1:1-Vaalassa ovat
  päätieltä (kolme eri puolilta taajamaa, vähintään kaksi vaaditaan) ja yhdestä sivutien päästä; kävelijä kulkee lyhintä kuivaa
  polkua (`_dry_path`: 10 m ruudukko, ei vettä eikä paluuviivan taakse) soluun, joka on yli 170 m reitistä, ja jatkaa sen suuntaan
  rajalle. Suoraa kuivaa linjaa vyöhykkeen yli ei päätieltä löydy (joki, järvi ja katuverkko), vain lavalta.

## Vaalan reitin vyöhyke (150 m)

`vaala.gd`: `VAALA_RAJA_M = 150`; `route_dist`/`route_nearest` (50 m ruudukko reitin jänteistä: tiet, haarat, sivutiet ja radat, parkit, keskusta, lava, satama, Uitto, järviseutu, mökki, ovet). `_cull_buildings` poistaa `data.buildings`-listasta talot, jotka ovat yli rajan YDINREITISTÄ (`_core_grid`: päätie, keskustan tiet ja kohteet, lava, satama, Uitto, mökki, Siitari, asema; ei sivu-, haara- eikä pohjoisteitä eikä parkkeja; `route_dist(p, true)`). Kulun este (`reach_clamp`) ja ilmoitus käyttävät koko verkkoa (`_route_grid`), jottei pelaaja jää jumiin eikä menetä tehtäviä (suojatut: nimetyt, hotelli, Gasthaus, työkkäri, Katja, Siitari, asema, `Taytto.keep_old`; ne ovat itse reitin pisteitä). `reach_clamp` projisoi pelaajan levyn reunalle (liuku); `mopo_trip.gd` kutsuu sitä joka ruutu ja lähettää `reach_blocked` enintään 8 s välein; `main.gd` näyttää "Vaalan metsään ei ulkopuolisen kannata vaeltaa. Tulee puukosta." 4,5 s. Testi: `tools/testit/aja.sh tscn tools/testit/vaala_raja.tscn` (karsinta, route_dist vs raaka silmukka, ovet, kulku jalan ja mopolla, ilmoituksen toisto, kuvat). Paperikartan oma esiavausjäsennys näyttää karsimattomat talot.

## Hahmojen anatomia

Quaternius-hahmon tarkennukset samaan luurankoon (asennot, animaatiot ja kontaktit säilyvät). Rekisteri `scripts/anatomia.gd`
kutsuu moduuleja `anatomia_kadet|jalat|paa|vartalo.gd` kolmesta koukusta, jotka `character.gd` kutsuu: `deform(ctx)` (pisteiden
siirto lepoasennossa ennen `_reshape`a, tulos levyvälimuistissa, jonka tiiviste kattaa myös `anatomia*.gd`), `build(ctx)` /
`attach` (lisäverkot yhdeksi skinnatuksi "Anatomia"-solmuksi, `character.gd _attach_anatomia`) ja `pose(ch)` (luiden painot
animaation jälkeen). Käytössä oletuksena aikuisilla (pituus >= 1,5 m); `look.anat = false` vain ennen/jälkeen-vertailuun.

- Maski: pisteen `CUSTOM1.a` (tavu = alue * 16 + voimakkuus; alue 1 kädet, 2 jalat, 3 pää, 4 vartalo). Varjostin lukee sen
  `anat.gdshaderinc`:n varyingeihin `anat_area` (flat) ja `anat_amt`; osakohtaiset funktiot ovat `anat_*.gdshaderinc`-tiedostoissa
  (`anat_class` luokan rajoille, `anat_skin` ihon yksityiskohdille).
- Paljas jalka: eksplisiittinen `look.shoe = "paljas"` antaa jalkaterälle ihonvärin (`bare_foot_mode` 1) tai `look.foot_col`
  (2, esim. pronssipatsas), ei `shoes`-väriä. Raja nilkassa lasketaan fragmentissa lepoasennon y:stä
  (`Anatomia.CLASS_Y`, mitattu `anatomia_kuvat`-testin ANAT luokka3 -rivistä), joten se on suora eikä kolmioiden sahalaita.
  Ilman `shoe`-avainta vanha käytös (luokan 3 väri = `shoes`).
- Kasvot, pää ja kaula (`anatomia_paa.gd`, `anat_paa.gdshaderinc`): `deform` pehmentää kallon (Taubin-pehmennys hitsatuilla pisteryhmillä,
  silmät, nenä, suu ja korvat suojattu), leventää alaleuan ja pyöristää leuan, nostaa poskipäät, leveämmäksi kaulan tyven ja nostaa
  trapetsin kaaren; kaikki siirrot ovat pelkkiä paikan funktioita, jotta luu- ja UV-saumat pysyvät kiinni. Maski on `COLOR.r`:n
  murto-osassa (koodi 10 pää, 11 kaula; kädet käyttävät 1-9, varjostin erottaa ne |x| > 0,3). Varjostin laskee kasvonpiirteet
  pään kehyksestä (`anat_head` = alin y ja korkeus, `Paa.FRAME`): silmäkuopat, luomipoimu, sieraimet, nenä-huulipoimu, huulet,
  poskipuna, korvan reuna, kaulajänteet ja huokoset. `Paa.brows` korvaa Eyebrows-verkon ohuemmalla (sisäpää ylös). Yläkallon
  siirto rajataan 1,5 mm:iin, koska hiukset sovitetaan alkuperäiseen verkkoon.
- Vartalo ja raajat (`anatomia_vartalo.gd`, `anat_vartalo.gdshaderinc`): `deform` on pelkkä paikan funktio (ei luukohtaisia ehtoja,
  normaalit Jacobin matriisilla): solisluu ja kuoppa, miehen rintalihakset ja rintalastan ura, naisen yläosan täyttö (bust ennallaan),
  lapaluut, selkäranka-ura, lantion harjanne ja iso sarvennoinen, pakara, käsivarren lihasrajat, kyynärpää, etureisi, polvilumpio,
  polvitaive ja pohje. Pohje/nilkka muuttuu vain paljaalla jalalla (`shape.anat_arch`, joka on verkon avaimessa), jotta kenkien
  rakennus (`Shoes.build` lukee paistetun verkon) ja `kengat`-testi pysyvät identtisinä; sama avain ohjaa jalkaholvin ja nilkkaluut
  (`Jalat._arch`, vain ylöspäin, jalan alin piste ei muutu). Maskia ei käytetä: varjostin laskee navan, linea alban, selkärangan,
  lantiokuopat, kyynärpään ja polven sävyn lepoasennon koordinaateista paljaalta iholta. `anat_class` vetää kauluksen (mitattu
  ANATD kaulus -riveistä) ja naisen paidan helman rajan suoraksi lepo-y:stä. Kaula saa paljaan rinnan kanssa saman sävyn (ei
  vaakaraitaa). Vatsapallon yläreuna ohenee rinnan alla (`_shape_offset`); voimakkaampi sulautus rikkoi tanssin kontaktin (hilkka_horja).
  Trapetsin nosto rajattu 3 mm:iin (hartian yläreuna enintään 2 mm yli mainin).
- Miesten maha (`Elastic.belly_frame`): yksi kehys muodolle (`_shape_offset`), painumarajalle ja hyllynnälle. Keskipiste navan
  tasolla (1,085; pelaajalla 1,075), alapuolisko lyhyempi (`r_lo`), joten maha kaartuu alhaalta vyön päälle: etummainen kohta navan
  kohdalla (pelaajalla 3 cm alempana), alareunan taite 0,98 (pelaaja 0,94: roikkuu vyön yli, ei haaraan). Pelaajan mahan yläosa
  ohenee edessä 1,0:sta ylös (ei pallon reunaa rinnan alle) ja kyljissä kuten ennen (halaus). Paidan etuhelma on
  sileä kaari `hem_front + hem_front_k x^2` (`Character._hem_front`: suurimman marginaalin kaari verkon paita- ja housupisteiden
  väliin), selässä suora `hem_back`. Mittaus: `aja.sh tscn tools/testit/maha_mitta.tscn [--ennen]` (MAHA-rivit kaikista miehistä,
  joilla belly > 0: napa, huippu, taite, siirtymä alle 0,90, etuhelman ristiriidat; kuvat edestä, sivulta, vinosti ja lepoasennosta
  sivulta viivoineen: napa punainen, vyö keltainen, haara sininen; KULMA-rivi: sivusiluetin kuperat kulmat, raja 30°).
  Isoilla mahoilla (belly >= 0,6 tai sag) verkko tihennetään mahan alueella kerran (`_subdivide_belly`, sama kuin rinnoilla),
  koska pohjamallin 2,5 cm:n rivit venyvät huipulla 5 cm:n väleiksi ja siluetti näkyi monitahoisena.
- Testi: `tools/testit/aja.sh tscn tools/testit/anatomia_kuvat.tscn [--osa=a|b|c|d] [--anat=0|1] [--luokka] [--anim=Idle]`
  ottaa lähikuvat (kasvot, kädet, jalat, vartalo, 4 kulmaa) pelaajasta ja Sinikasta ja tulostaa ANAT-rivit
  (jalan alin y, kämmenen ja jalan säteet, luokan 3 lepo-y). `--luokka` värjää jalkaterän luokan magentalla.
- Kasvojen sävy (`look.face_match` = 1, vain Rasvanapin hahmot, `crawler3d.setup`): pohjatekstuurin pään ja kaulan iho on paljasta
  vartaloa tummempaa ja punaisempaa (`character.gdshader`: `face_match`-lohko luokan 0 haarassa): ihon värinen pikseli saa vartalon
  sävykaavan `bare_skin * skin_tint * (0,82 + 0,25 lum)` ja pitää 40 % omasta sävyvaihtelustaan (huulet, posket); silmänvalkuainen
  ja kulmakarvat jäävät ennalleen. Muilla hahmoilla `face_match` = 0 (ei muutosta). Hallin hartian "olkain"-reuna on katon omni-valon
  varjokartan varjo (`rasvanappi_anat.tscn --ei-varjoa` poistaa sen), ei verkko eikä albedo.
- Sävymittaus: `tools/testit/savy_mitta.tscn -- <kansio> [--face=0|1] [--anat=0|1] [--hahmot=a,b]` tulostaa SAVY-rivit (kasvo/kaula/rinta/käsi RGB)
  ja kuvat edestä, takaa, kasvot ja hartia.
- Tanssin selkäkäden peukalo: kangas painuu vain kämmenen tasolle, joten `PariOte.valssi` asettaa `set_open_hand(lb, w, true)`:
  `Character._flat_thumb` kiertää peukaloa tyvestä kämmenselän suuntaan, kunnes kärki on etusormen rystysen tasolla - 4 mm (käden avaruudessa).

## Hahmot MPFB 2:lla (MakeHuman)

Kaikki hahmot ovat realistisia MakeHuman-ihmisiä. `tools/blender/luo_hahmot.py` (Blender 5.2 LTS tai 4.5 LTS, MPFB 2.0.18
laajennuksena, MakeHuman system assets -paketti purettu MPFB:n käyttäjädataan) tekee kolmetoista ruumiintyyppiä (`m_norm`,
`m_heavy`, `m_slim`, `m_old`, `m_heavy_old`, `f_norm`, `f_slim`, `f_sinikka`, `f_heavy`, `f_old`, `f_heavy_old`, `f_bust`, `f_strippari`) tiedostoihin
`assets/characters/mpfb/<tyyppi>.glb` ja jaetut tekstuurit kansioon `assets/characters/mpfb/tex/`. `f_strippari` on Titty
Twisterin tanssijan vartalo (malli B, 2026-12-22, `docs/suunnitelma-strippari-vartalo.md`): runko tulee makroista, ja muoto
veistetään T-asennossa laskemalla (`veisto`, tyypin asetus `"veisto"`; vain `f_strippari`illa, joten muiden tyyppien
leivonta ei muutu). Veisto siirtää vain pisteitä: verkon topologia, painot, UV:t ja pisteiden järjestys pysyvät.
Muut keinot: target-painot voivat olla yli 1,0 (`slider_max` nostetaan), maadoitus tehdään jalkatargettien jälkeen ja
vyötärön voi kaventaa vain sivuilta (`waist_x`, `narrow_waist`; ei nyt käytössä millään tyypillä). Tarkista uudet
vartalot `glb_mitat.py`:llä: rangan luut vähintään 3 cm selän pinnasta. `glb_mitat.py --taite x=0.14 0.70 0.80 0.005 a.glb`
tulostaa etupinnan leikkauskäyrän ja sen suunnan muutokset (taitteet), ja `KUVA_ALTA=35` kuvaa `glb_kuva.py`:llä alaviistosta.
Uuden rungon jälkeen päivitä `mpfb_rig.gd` `HEIGHT` (leivonnan loki "pituus") ja `SOLE` (`mpfb_hahmot.tscn maa`:
uusi arvo = vanha + tulos).

Naisten vaatteisiin kuuluvat bikinit (`make_bikini`): `Shirt_bikini` = kolmiokupit rintojen päälle (kolmion kärjet
rinnan kärjestä, alapoimusta ja sivureunasta; vain rintakehän seinän etupuolelta), nauha alapoimussa selän ympäri ja
olkaimet kupin kärjestä olan yli selän nauhaan; `Pants_bikini` = matala alaosa, sivuilla kapea nauha ja vinot lahjeaukot
haarasta lanteille (takaa pakaroiden alaosa paljas). Rinnan kärki, alapoimu (etuprofiili säteillä) ja kainalo lasketaan
rungosta (`breast_geom`, loki "rinnat:"). Naisten tuubitopissa ei ole sivuleikkausta, ja helma on vähintään 1 cm alapoimun alla.
`look.string_bikini` näyttää naisilla bikinit, miehillä tuubitopin ja `Pants_brief`in.

Ympäristö (asennettu 2026-12-20): Blender 5.2.6 LTS Homebrew'lla (`brew install --cask blender@lts`, `/Applications/Blender.app`,
komento `blender`; 4.5:tä ei ole Homebrew'ssa), MPFB 2.0.18 (`blender --background --online-mode -c extension install -s -e mpfb`)
ja MakeHumanin `makehuman_system_assets_cc0.zip` purettuna kansioon
`~/Library/Application Support/Blender/5.2/extensions/.user/blender_org/mpfb/data/`. Blender 5.2 leipoo `f_bust`in samaksi kuin
repossa (luut, pistemäärät ja rajauslaatikot; myös `--lisat`). Skripti etsii uusimman Blender-version MPFB-datan (tai
`MPFB_DATA`), joten ajo: `blender --background --python tools/blender/luo_hahmot.py [-- tyyppi ...]`,
sitten `godot --headless --path . --import`. Huom: `save_textures` kirjoittaa joka ajossa kaikki jaetut tekstuurit, ja Blender 5.2
muuttaa aina niiden metatiedot: palauta `git checkout -- assets/characters/mpfb/tex` ja lisää vain uudet. Vanhojen ihot tekee
`tools/blender/vanha_iho.py` leivonnan jälkeen ([vanhat.md](vanhat.md)); `HAHMO_ULOS=<kansio>` leipoo muualle kuin peliin. Godot 4.8 kirjoittaa
myös muita `.import`-tiedostoja (V-309). Vertailukuva (edestä, sivulta ja takaa) ja mitat: `tools/blender/glb_kuva.py`, `tools/blender/glb_mitat.py`.

- **Luuranko** on game_engine-rigi, jonka lepoasento on käännetty T-asentoon (`tpose`) kuten Quaterniuksen UAL-animaatioilla.
  `scripts/mpfb_rig.gd` siistii luunimet (`root`, `Head`, lehtiluut `ball_leaf`, `*_04_leaf`), siirtää luuston niin, että lantio on
  Quaterniuksen paikalla, ja sovittaa kaikki UAL-animaatiot luurankoon (maailmankierron muutos lepoasennosta, 30 Hz) kerran
  per tyyppi. Pään asusteet (lippis, hatut) siirretään absoluuttiseen paikkaan (`attach_shift`).
- **Pään nosto:** UAL-animaatiot on tehty taisteluasennoiksi, joissa katse on 13–17° alaviistossa. Arkisissa liikkeissä (seisominen,
  puhe, kävely, istuminen) kaulaa ja päätä nostetaan sovituksessa (`mpfb_rig.gd PAAN_NOSTO`, astetta), jolloin katse on noin 3–6°
  vaakatason alapuolella. Työ-, isku- ja tanssiliikkeet ovat ennallaan. Uusi arkinen animaatio lisätään samaan taulukkoon.
- **Osat glb:ssä**: `Body`, silmät, kulmat, ripset sekä vaihdettavat `Shirt_short|long|tube`, `Pants_long|short|brief`
  (naisilla myös `Shirt_bikini` ja `Pants_bikini`), kengät `Human.shoes01|03|04|05` ja hiukset `Human.<hius>`. Paita ja housut leikataan rungon pinnasta (`make_clothes`), joten ne sopivat jokaiseen
  vartaloon. `character.gd _setup_mpfb` näyttää look-arvojen mukaiset osat ja sävyttää ne (`shaders/mpfb_cloth.gdshader`
  tuulipuvun raidat, `shaders/mpfb_hair.gdshader` hiusten väri). Lyhyen tukan ja polkan otsatukka siirretään silmien päältä
  (`scripts/otsatukka.gd`: short03 nousee kulmakarvojen yläpuolelle, bob02:n vino otsatukka oikealle sivulle), jotta ilmeet näkyvät.
- **Kuosi lepoasennosta:** Godot taivuttaa verkon ennen varjostimen `vertex()`-funktiota, joten `VERTEX` ja `NORMAL` ovat siellä
  jo asennon mukaisia. Kuosi, joka lasketaan niistä, liukuu kankaalla. `scripts/kangas_lepo.gd` tallentaa raidallisten ja
  ruudullisten vaatteiden lepoasennon paikan ja normaalin verkkoon (CUSTOM2, CUSTOM3), ja varjostin käyttää niitä.
- **Paljas vartalo (sauna)**: `luo_hahmot.py -- --lisat <tyyppi>` (ympäristömuuttuja `MPFB_DATA` = assets-kansio, jos ei
  oletuspaikassa) vie tiedostoon `<tyyppi>_lisa.glb` jalkaterät (`Feet`, ne rungon pinnat, jotka kenkien alta poistetaan; apu- ja
  nivelkappaleet pois) ja miehillä sukuelimet (`Genitals`, perusverkon apugeometria `helper-genital`, CC0). `Mpfb.extras`
  lataa ne, ja `_setup_mpfb` kiinnittää jalkaterät, kun `look.barefoot`, ja sukuelimet, kun `mpfb_pants` on `none`.
  `Cutscene.sauna_look` on suomalaiseen tapaan alasti ja paljain jaloin, kaikki aikuiset: mökin saunat, Helena Uiton
  saunassa, löylypeli ja Keskimmäisen tynnyrisaunan löylykisa ja Openin iltasauna (istutaan pyyhkeen tai pefletin päällä). Uimarannalla (`swim_look`) uimahousut; saunan
  ulkopuolella bikinihahmot pitävät kenkänsä.
- **Karvoitus ja häpy**: MPFB-iho piirretään `shaders/mpfb_skin.gdshader`illa: miehillä maltillinen karvoitus (häpy, ohut
  vana, harva rinta, sääret ja kyynärvarret), naisilla häpykarvat UV-avaruuden maskista (`Mpfb.hair_mask`, laskettu kerran tyyppiä kohden lepoasennosta ja
  pääluusta), karvat lyhyinä viivoina, kaukaa tasaisena sävynä. Paikat ovat metreinä maamerkeistä (`Mpfb.hair_landmarks`:
  sukuelinten tyvi, napa mittasuhteesta, nännit), ei rungon korkeudesta: rungosta puuttuvat jalkaterät, joten sen alin piste
  on nilkassa. Maamerkit tulostaa `godot --headless -s tools/testit/karvamitta.gd`. Väri hiuksista tummennettuna tai `look.body_hair`;
  `look.body_hair_amt` ohittaa määrän (0 = ei karvoja).
- **Paljaat jalkaterät** (`*_lisa.glb`, osa `Feet`, näkyy kun `barefoot`): rungon pinnat, jotka kenkien alta poistetaan,
  tihennettyinä (`luo_hahmot.py make_bare_parts`: pehmeä jako, nilkan sauman pisteet suoraan rungon reunalle). Ihotekstuurissa
  jalkaterät ovat säärtä vaaleammat ja punertavammat, joten varjostin kertoo ne nilkan sävyyn (`Mpfb.foot_tone`, uniform
  `tone_fix`: pisteittäinen kerroin 75 % voimalla, liukuu saumasta 5 cm; pohja puolella voimalla). Miehillä säären karvoitus
  jatkuu nilkan yli ja jalkapöydällä on harvaa karvaa (`Mpfb.hair_mask`).
- **Sukuelimet** (`*_lisa.glb`, osa `Genitals`, näkyy kun `mpfb_pants` on `none`): miehillä MakeHumanin
  `helper-genital`-apuverkko, löysänä ja roikkuvana (`mpfb_rig.gd _genitals_drape`, `character.gd _drape_genitals`).
  Verkko jaetaan kolmioiden yhtenäisyydestä kahteen osaan, penis (edessä) ja kivespussi (takana), ja kumpikin sidotaan
  omaan luuketjuunsa (`GEN_CHAINS`: penis 4 luuta, pussi 3; ensimmäinen luu lantion lapsi osan tyvessä). Penis on
  1,5-kertainen ja pussi 1,15-kertainen tyvestä mitattuna (`GEN_SIZE`). Kiinnityskohdat (peniksen tyven rengas ja osien
  sauma) saavat lähimmän rungon pisteen painot (`_body_skin_near`), joten liitos liikkuu rungon ihon mukana. Ketjut
  simuloidaan joka ruudussa (verlet, painovoima, vaimennus `GEN_DAMP`, taivutusjäykkyys tyvestä kärkeen): seistessä ne
  roikkuvat ja heilahtavat lantion liikkeessä, istuessa laskeutuvat istuimelle (pinta kontaktilaatikoista tai ilman
  niitä lantion luusta 0,1 m alas, kun reidet ovat koukussa) ja asettuvat sen päälle ja reunan yli. Reidet työntävät
  niveliä pehmeällä jousivoimalla (`Lapimenot.parts`, `_gen_reisivoima`, `GEN_THIGH_K`), joka lisätään liikkeeseen
  painovoiman tapaan ja jonka kosketuksessa normaalinopeus vaimenee; työntö ei vie taaksepäin reisien väliin. Kova siirto
  nivelvälin rajoitteen sisällä (19.12. ensimmäinen korjaus) taisteli jäykkyyden kanssa: penis jäi sivulle vaakaan ja
  hytkyi. Penis saa heilahtaa 10 cm lepolinjan taakse reisien väliin (`GEN_BACK_P`; 1 cm:n raja pysäytti heilahduksen
  taakse noin 12°:een). Simulointi on ruudunpäivityksestä riippumaton: ruudun aika jaetaan enintään `GEN_H`:n
  mittaisiin askeliin, vaimennus, jäykkyys ja verletin nopeus skaalataan askeleen pituudella, ja tyvi kulkee ruudun
  aikana tasaisesti uuteen paikkaansa. (Aiemmin jäykkyys vedettiin joka askeleella, joten 120 fps:n reaaliaika heilui
  puolet vähemmän kuin 30 fps:n video.) Simuloinnin koordinaatisto on hahmon luona (`c.o`, `GEN_REBASE`): Paapeli oli
  14 km:n päässä origosta (nyt 6 km), jossa float32-maailmakoordinaattien millimetrin kohina piti seisovan hahmon peniksen
  heilumassa. Eteen–taakse noin 35° taakse ja 59° eteen (video ja `--kiintea`; kevyessä testikohtauksessa reaaliajan
  suuri ruutunopeus antaa vielä noin 27°). Heiluntatesti: levossa alle 15° eteen ja eteen–taakse-heilunnassa vähintään 15° taakse;
  `HEILUNTA_KULMA=88 HEILUNTA_PALLOT=1` antaa sivukuvan, jossa nivelet näkyvät palloina läpi reiden (penis magenta,
  pussi syaani). Tarkistukset
  `tools/testit/asento.gd`: `Asento.sukuelimet` (läpimeno istuimeen, ei sietorajaa), `Asento.sauma` (kiinnitysrenkaan
  etäisyyden muutos rungosta ja osien sauma, raja 3 mm) ja `Asento.reidet` (verkon pisteet reisien sisällä, raja 5 mm), saunatesteissä (`sisasauna`, `mokkisavusauna`,
  `tynnyri_loylyt`, `loyly_kuvat`). Haaran lähikuvat ja magentakuvat: `aja.sh tscn tools/testit/loyly_kuvat.tscn`
  ympäristöllä `SUKU_LAHI=1`. Video heilunnasta: `aja.sh --video tscn tools/testit/heilunta.tscn` (alaston mies
  heiluttaa lantiota eteen ja taakse ja sivuille, pyörittää ympyrää ja istuu penkille). Naisilla (MakeHumanissa ei ole naisen sukuelinten verkkoa) `luo_hahmot.py make_vulva`
  muotoilee häpyn rungon haaran pinnasta: keskiviivan profiilista haetaan alapinnan etureuna, ja siitä 4,5 cm taakse ja
  2,8 cm ylös kahdeksi ulkohäpyhuuleksi (n. 4,5 mm rungon pinnan yli) ja väliin uurre. Osan reunat painuvat rungon pinnan
  alle, joten saumaa ei näy. UV ja luupainot ovat rungosta, ja iho on rungon materiaali; varjostin tummentaa halkion
  keskiviivalla (maskin b/a-kanavat osan rajauslaatikossa).
- **Look-avaimet**: `model` (male/female), `belly`/`bulk` (tyyppi: heavy/slim), `old` tai `perm_col` (old), `mpfb_kind` pakottaa
  tyypin, `mpfb_shirt` (short/long/tube/bikini/none), `mpfb_pants` (long/short/brief/bikini/none; bikini vain naisilla), `barefoot`, `body_hair_amt`, `hair`, `shoe`, `string_bikini`. Vanha
  shader-vaatejärjestelmä (Quaternius) on edelleen `character.gd:ssä`; `look.mpfb = false` käyttää sitä.
- **Kuvat ja mittaus**: `tools/testit/aja.sh tscn tools/testit/mpfb_hahmot.tscn [rivi|maa]` (`maa` ei ota kuvia: aja
  `aja.sh --ei-kuvia tscn ... maa`, muuten aja.sh antaa VIKA kuvia=0). `maa` mittaa jokaiselle tyypille
  korjauksen jalkapohjan nostoon (`SOLE` `mpfb_rig.gd`:ssä): hahmo on jo nostettu, joten uusi arvo = SOLE + tulos, ja
  0 tarkoittaa, että nosto on kohdallaan. Älä kopioi tulosta sellaisenaan SOLEen. Mittaus tehdään lenkkarilla (shoes05);
  muiden kenkien pohjan ero on `Mpfb.SHOE_DROP`issa (shoes01 13 mm, `kengat.tscn --e3`).
- **Lisenssit**: MPFB-koodi on GPL, mutta sitä käytetään vain työkaluna eikä se kuulu peliin. MakeHuman-mallit, tekstuurit ja
  system assets ovat CC0 (`docs/tekijanoikeudet.md`).

### MPFB-hahmojen tarkistuskuvat

- `tools/testit/aja.sh tscn tools/testit/hahmogalleria.tscn`: kaikki `Looks`-hahmot ja asut riveinä edestä ja takaa (8 / kuva).
- `tools/testit/aja.sh tscn tools/testit/jalat_kuvat.tscn`: kengät ja paidan kaula-aukko lähikuvina.
- `luo_hahmot.py` poistaa rungosta kenkien alle jäävän jalkaterän (kaikkien kenkien `delete_verts`-leikkaus), muuten paljas jalka
  pistää kengän läpi, ja leikkaa paidan kaula-aukon pelkillä tasoilla (keskellä vaakataso, sivuilla kallistettu taso).
- Janttu-testin vartalopinta on `pelvis`, `spine_01`, `spine_02` (ei `spine_03`): MPFB:n olkalihas on painotettu osin siihen,
  jolloin käsivarren oma pinta mitattiin vartaloksi (väärä läpimeno).

### Asentotestin `f`-löydöt (istujat Vaalassa ja mökillä): syyt ja korjaukset

- Pihan hiekkapinta (`vaala.gd _build_mokki_yard`) on maasto + 2 cm (`mokki.gd HIEKKA_NOSTO`) ja asfaltti `LIFT_ASPHALT` (4,5 cm); mökin `h()` ei sisällä niitä. Näkyvän pinnan korkeus on `mokki.gd pinta_h()`.
  Kanto ja Santtu lasketaan `mokki.gd seat_ground()`:lla (Vaalan `h()` + `HIEKKA_NOSTO`), hiekkapinta on tiheä rengasverkko (viuhkan pitkät kolmiot
  leikkasivat maan 2-3 cm). `Sitting_Idle`:n jalkaterät ovat juurta 5 cm alempana, joten `SANTTU_SEAT.y` on 0,05 ja kanto 5 cm korkeampi.
- Laituri: kansi jatkuu 1,1 m `DOCK_LOCAL.z`:n yli, joten onkiva Santtu istuu kansi pään kohdalla (`at` z +0,75), jotta jalat roikkuvat
  reunan yli (aiemmin jalat lankkujen sisällä); `walk_y` ulottuu +1,2 m.
- K-Marketin penkin mummot seisoivat asfaltin sisässä: `mummot.position` + `LIFT_ASPHALT`.
- `asento.gd` ohittaa karkeat maastotasot (`visibility_range_begin` > 100 m): ne eivät näy hahmon luona.

### Helenan runko (f_bust) ja saunan miehet

- Helenalla on oma ruumiintyyppi `f_bust` (`luo_hahmot.py`, cupsize 1,0; `HELENA.mpfb_kind`): isommat rinnat kuin muilla naisilla.
- Sinikalla on oma `f_sinikka` (2026-12-20): `f_slim` cupsizella 0,95 ja firmnessillä 0,8 (`Looks.SINIKKA.mpfb_kind`), jotta
  muut hoikat naiset pysyvät `f_slim`inä. Jalat ja pituus ovat samat kuin `f_slim`issä (SOLE kopioitu, `maa`-mittaus). Uusi glb: `Blender --background --python tools/blender/luo_hahmot.py -- f_bust`.
- `Cutscene.sauna_look` (saunassa): ei toppia eikä housuja (`mpfb_shirt` ja `mpfb_pants`: `none`), paljain jaloin.

### Mekko, sandaalit ja pisamat (Minttu)

Mintun look (`Looks.MINTTU`, tarkistettu 2026-12-23 `hahmotarkistus.tscn`:llä): runko `f_bust` (rinta 95, vyötärö 72, lantio 108 cm
pituudella 1,68) nuorella iholla, punaiset glamour-laineet (kampaus `glamour`), pisamat, keltainen olkaimeton satiinimekko ja valkoiset sandaalit. Osat:

- **Mekko** (`scripts/mekko.gd`, `Looks.add_gown` MPFB-rungolla; `shaders/mpfb_mekko.gdshader`): yksi verkko rintojen yläpuolelta
  polviin. Rungon lepoasennon vaakaleikkeiden kuperat kehät 72 suuntaan, irti ihosta 4–14 mm, kireys pystysuunnassa (rintojen
  alla, ristiselässä ja pakaroiden alla kangas ei painu koloon), halkio vasemman reiden etupinnalla verkon saumana. Luupainot
  kehän kosketuspisteistä; reisien välissä S-käyrä, jotta kangas seuraa kumpaakin reittä. Mekon alle jäävä iho ja alushousut
  vedetään varjostimessa sisään (3 cm, reidet 2,4 cm; `CUSTOM2.r`, `Mekko.peitto_w` ja `peitto_reisi`, uniformi `peitto`):
  kiinteä luupainotus ei seuraa lonkan taitetta eikä ristiaskelta millilleen, joten kankaan alla ei saa olla ihoa, joka voisi
  tulla läpi. Näkyväksi jäävät helman tuntuma ja vasemman reiden etupinta halkion kohdalla. Hyllyntä kuten iholla
  (`c.jig_mats`). Välimuisti rungon verkon metassa (`Mekko.AVAIN`: nosta numeroa, kun laskenta muuttuu).
- **Sandaalit** (`scripts/sandaali.gd`, `"shoe": "sandaali"` kaikilla MPFB-hahmoilla, joilla on Feet-lisäosa): paljaat jalkaterät
  ja niiden alle 9 mm pohja jalanjäljen ääriviivasta, kaksi hihnaa jalkapöydän yli ja kantakuppi; väri `look.shoes`. Mitat
  lasketaan jalkaterän verkosta ja luupainot lähimmästä jalan pisteestä (pohja taipuu päkiästä). Malli nousee pohjan ja
  lenkkarin pohjan eron verran (verkon meta `nosto` -> `_shoe_lift`).
- **Iho**: `mpfb_iho: "<tyyppi>"` ottaa ihotekstuurin toiselta ruumiintyypiltä (sama UV; Mintulla `f_sinikka`, koska `f_bust`:n oma
  tekstuuri on keski-ikäinen). `pisamat: 0..1` piirtää pisamat varjostimessa (`mpfb_skin.gdshader freckles`): alueen paino on
  rungon pisteissä (`CUSTOM2.b`, `character.gd _mpfb_pisama_w`: nenänvarsi, posket, otsa ja hartiat). Painot kirjoitetaan
  hyllyntäverkkoon, joten pisamat toimivat vain naisilla, joilla hyllyntä on päällä (ei väljää paitaa).

### Hevariasu, meikki ja niitit (Katja)

Katjan look (`Looks.KATJA`, tarkistettu 2026-12-23 `HT_HAHMO=katja`): hevarikaunotar. Runko `f_sinikka` (rinta 97, vyötärö 68,
lantio 102 cm), pitkä musta tukka selkään (kampaus `hevari`), tumma silmämeikki, punaiset huulet ja mustat kynnet, hihaton lyhyeksi leikattu bändipaita,
kivipestyt revityt farkut, niittivyö, niittirannekkeet, kaulapanta ja mustat saappaat. Oikeiden bändien logoja ei käytetä:
paidassa on pelin oma Routasielu (`bandikamppa_interior.gd`). Osat:

- **Meikki** (`scripts/meikki.gd`, look `meikki: {"huulet": Color, "luomi": Color, "kynnet": Color, "kulmat": Color}`, alfa =
  peittävyys): maski rungon UV-avaruudessa (r huulet, g luomiväri, b kynnet, a kulmakynä; 1024 px, välimuisti rungon verkon metassa) ja sekoitus ihon
  varjostimessa (`mpfb_skin.gdshader meikki_*`). Huulet ja kynnet rungon omista pinnoista (2 ja 3), luomiväri soikiona silmän
  ympärillä (silmien paikat silmämunien verkosta, ulkonurkka nousee). Maalaus kolmio kerrallaan: `scripts/uv_maalaus.gd`
  (`piirra`: kolmiot UV-avaruuteen, arvo lepopaikan funktiona).
- **Hevariasu** (`scripts/asu.gd`, `shaders/mpfb_asu.gdshader`, look `asu: "hevari"`): MPFB:n paita (`Shirt_short`) ja
  housut (`Pants_long`) samoina verkkoina, kuviot varjostimessa lepoasennon paikasta. Luutus tehdään ennen varjostinta, joten
  lepopaikka on kärkikanavassa `CUSTOM0` (verkon kopio, `_lepo_kopio`). Paita: hihat, kaula-aukko ja helma leikattu pois
  (`discard`, alla näkyy iho, koska vaate on vartalon pinnan paisutettu kopio), haalistunut musta ja Routasielun painatus
  etuprojektiona (kuva piirretään kerran, `Asu.painatus`: logo kulmikkain viivakirjaimin, jääkide ja pääkallo).
  Farkut: kivipesun juovat ja laikut, kulumat reisissä, polvissa ja takamuksessa, sivusaumat tikkauksineen, vyötärökaitale,
  sepalus, etu- ja takataskut, lahkeen päärme sekä repeämät etupinnalla (vasen polvi ja reisi, oikeassa kolme viiltoa):
  reikä jätetään piirtämättä, yli jäävät valkoiset kudelangat piirretään ja reuna on haalistunut. Lahkeen alin 14 cm
  venytetään säären suuntaan 5 cm (`LAHJE_LISA`), jotta lahje tulee saappaan varren päälle. Kangas on kaksipuolinen (nurja
  puoli tummempi) eivätkä housut luo varjoa (reikien iho jäisi muuten varjoon, varjokartta ei erota 3 cm reikää).
- **Niitit** (`scripts/niitit.gd`, look `niitit: true`): niittivyö housujen yläreunan päälle (36 mm, kaksi niittiriviä,
  kehikkosolki), kaksi ranneketta (44 mm) ja kaulapanta (14 mm). Panta on rengas vartalon poikkileikkauksen kuperan verhon
  ympäri lepoasennossa, luupainot lähimmästä rungon pisteestä.
- **Kengän suu**: MPFB-kenkien materiaali on kaksipuolinen (`character.gd`, kengät): varren tai suun sisäpinta piirretään,
  muuten suusta näkyi kengän läpi maahan (vaalea rengas nilkan ympärillä).

### Sinikan, Helenan ja tanssijan lookit

Kolmen muun päähahmonaisen look tehtiin samoilla osilla (tarkistettu 2026-12-23 `HT_HAHMO=sinikka|sinikka_hattu|sinikka_bikini|helena|helena_bikini|tanssija`).
Ennen kaikilla oli MPFB:n sileä pitkä tukka (kypärä), ei meikkiä ja yksiväriset kiiltävät vaatteet.

- **Sinikka** (`Looks.SINIKKA`): kylän seksipommi. Iso föönattu platinablondi tukka olkapäille (`kampaus: "pommi"`), siniset silmät,
  tummat kulmat ja ripset, punaiset huulet ja kynnet, punainen resorineuleinen tuubitoppi ja farkuista leikatut
  rispaantuneet minishortsit (`asu: "pommi"`), punaiset sandaalit, korvarenkaat ja pihalla olkihattu.
- **Helena** (`cutscene.gd HELENA`): tumma kastanjanruskea poninhäntä (`kampaus: "ponnari"`), hillitty meikki,
  merimiesraitainen neuletuubi (valkoinen, tummansiniset raidat) ja punaiset shortsit käännetyin lahkein ja valkoisin
  tikkauksin (`asu: "raita"`, raidan väri look `raita`), punaiset sandaalit. Laukun bikinit (`rikos/helena.gd uitto_look`)
  ovat edelleen punaiset.
- **Tanssija** (`kajaani_baari_interior.gd STRIPPARI_LOOK`): ysärin permanentti lapaluille (`kampaus: "permis"`),
  lavameikki (pinkit huulet ja kynnet, sininen luomiväri), vihreät silmät.
  Bikinit, tupsut ja sandaalit ennallaan.

Uudet osat:

- **Asut** (`scripts/asu.gd ASUT`, `shaders/mpfb_asu.gdshader`; ennen `hevariasu.gd`): asu on yläosan ja alaosan laji.
  Yläosa `bandi` (Katjan bändipaita) tai `neule`: resorineule tuubitopin verkkoon (pystyresori vartalon ympäri, tiheämpi
  kaista ylä- ja alareunassa, valinnaiset vaakaraidat `raita`). Alaosa `farkut` (pitkät, revityt) tai `shortsit`:
  polvipituiset `Pants_short` leikataan varjostimessa lyhyiksi (`lahje` = sisäsauman pituus haarasta, ulkosivulla
  korkeampi), joko rispaantunut leikkaus (irtonaiset loimilangat, taskupussin kulma) tai `siisti` (2 cm käänne ja
  tikkaus). Farkkujen saumat, taskut, sepalus, vyölenkit ja nappi ovat samat molemmissa. Tiukka yläosa saa hyllynnän:
  asun materiaali vaihdetaan `jig_mats`-listaan vanhan tilalle (`character.gd`).
- **Silmien väri** (look `silmat: Color`, `shaders/mpfb_silma.gdshader`): MPFB:n silmätekstuurin ruskea iiris värjätään
  uudelleen (tunnistus punaisen ja sinisen suhteesta, iiriksen kuvio säilyy). Ilman avainta väri lasketaan
  hiusten ja ihon väristä (`character.gd _iiris`): sininen, harmaa tai vihertävä, tummalla iholla ja noin joka toisella
  tummatukkaisella ruskea. Tekstuurin oma iiris on tummanpunainen, joten sitä ei näytetä sellaisenaan.
- **Kulmat ja ripset** (look `kulmat`, `ripset`): kulmakarvojen ja ripsien väri erikseen tukan väristä (vaalennettu
  tukka, tummat kulmat). Ne piirretään sekoittaen (`shaders/mpfb_ripset.gdshader`), koska alfarajalla ohuista karvoista
  jää läheltä vain täpliä. Meikin `kulmat` on kulmakynä: yhtenäinen kulma maalataan ihoon kulmakarvaverkon keskiviivaa
  pitkin (maskin alfakanava), koska hiuskortin kulma on läheltä pelkkiä täpliä.
- **Korvakorut** (`Looks.add_glam`, look `glam`; Sinikka, tanssija ja penkkarien sulhanen): kultainen rengas (halkaisija
  5,2 cm) roikkuu korvanlehdestä. Lehden paikka mitataan rungon verkosta (`Looks.korvanlehdet`: korvan uloin piste ja
  siitä alaspäin korvan ulkoreunan profiili, lehti loppuu siihen, missä profiili putoaa kaulan pintaan; välimuistissa
  rungon ja mittakaavan mukaan), ei kiinteä mitta: f_sinikka 7,5 cm, f_strippari 7,6 cm ja m_norm 4,1 cm pääluun
  kiinnityskohdan yläpuolella. Rengas on pystyssä, yläkaari lehden läpi 5 mm lehden alareunan yläpuolelta, ja sen
  taso on lähes pään sivun suuntainen, etureuna 20° ulospäin. Kulma on mitattu (`Looks.koru_vara`): 20° vara ihoon on
  1,6–2,4 mm, 30° rengas painuu lehden juureen ja yli 50° kaulaan. Ennen rengas oli vaakatasossa leuan alla: `attach()`
  asettaa kiinnitettävän solmun muunnoksen itse, joten renkaan oma kierto katosi (nyt rengas on kiinnitetyn solmun
  lapsi), ja paikka oli kiinteä mitta 6 cm lehden alapuolella. Hahmotarkistus tulostaa `HT koru` -rivit (lehden paikka ja
  vara) ja antaa vian, jos vara on alle 1 mm, koruja ei ole kaksi tai lehdet ovat eri korkeudella.

### Kampaukset (naisten tukat)

`scripts/kampaus.gd`: naisten tukka on yksi MPFB:n hiusverkko (`long01`, `bob02`, `ponytail01`), joka muotoillaan tyylin
mukaan. Hiusraja, jakaus ja luupainot ovat mallin omia, joten tukka kasvaa päänahasta (ei peruukkia), seuraa selkää ja
hartioita, eikä sen alla tai päällä ole toista tukkaa. Aiempi rakentaja (`kiharat.gd`: kupu ja irtosuortuvat pääluussa, alla
leikattu MPFB-tukka) poistettiin 2026-12-23: se näytti peruukilta, ja takaa näkyi kaksi tai kolme tukkaa päällekkäin.

- **Valinta**: look `kampaus: "<tyyli>"`, tai ilman sitä `Kampaus.valitse` antaa naisrungolle tyylin taulusta `VAIHTELU`
  lookin pysyvistä arvoista (hiusmalli, hiusten väri, pituus, iho): sama hahmo saa aina saman tukan. Lookit, joilla on
  `mpfb_hair`, `curls`, `perm_col` tai `old`, jäävät ennalleen, paitsi `old` + `Hair_Buns` saa otsatukan (`otsis`).
  `braid` antaa letin. `kampaus: ""` pitää mallin oman muodon. `curls`, `long_hair` ja `Looks.add_braid` koskevat enää vain
  vanhaa hahmomallia (ei MPFB-runkoa).
- **Tyylit** (`TYYLIT`): `glamour` (Minttu), `hevari` (Katja), `pommi` (Sinikka), `ponnari` (Helena), `permis` (tanssija),
  `suora`, `laine`, `olkapaa`, `polkka`, `otsis`, `nuttura`, `letti` ja `mummo`. Avaimet on selitetty tiedostossa.
- **Muotoilu** (`Character.setup` -> `Kampaus.pue`, ennen hattuja): pisteet siirretään lepoasennossa paikan funktiolla
  (`_kentta`: tuuheus, päälaen kohotus, laineet, latvojen kääntö; otsan hiusrajalla siirtymä on nolla) ja normaalit
  lasketaan kentän derivaatasta. Tiheillä laineilla kolmiot jaetaan neljään (`_tihenna`). Valmis verkko on välimuistissa
  rungon ja tyylin mukaan (`Lukko`: hahmoja rakennetaan myös taustasäikeessä): ensimmäinen kerta 15–45 ms, tiheät laineet
  (`glamour`, `permis`) n. 140 ms. `KAMPAUS_LOKI=1` tulostaa keston.
- **Pituus** leikataan varjostimessa lepokorkeuden mukaan (`mpfb_hair.gdshader katko_y`, `CUSTOM0` = lepopaikka), joten
  leikattu osa on edelleen verkossa.
- **Nuttura** (`_nuttura`): poninhännän irralliset osat poistetaan, solmuun nouseva suppilo painetaan päätä vasten ja päälle
  tehdään kiepille kierretty nuttura, joka on kiinni pääluussa.
- **Mummot** (`mummo`): `look.perm` tai `look.perm_col` antaa lyhyen tiheälaineisen permanentin, jonka väri on avaimen arvo.
  Vanha `Looks.add_perm` (valkoiset pallot päässä) koskee enää vanhaa hahmomallia. `kaarella` mittaa laineen päälaelta hiusta
  pitkin, joten laineet näkyvät myös päälaella; verkko tihennetään kahdesti, kun `jakso` on alle 6 cm.
- **Hatut ja kallo:** kallo mitataan vartaloverkosta (`Looks.vartalo`), ei suurimmasta verkosta: parrassa ja tihennetyssä
  tukassa on enemmän pisteitä kuin vartalossa, ja lakki istui partaisella miehellä silmien päällä.
- **Letti** (`_letti`): hännän tilalle kolmen suortuvan palmikko solmusta selkään, hännän keskilinjaa ja luupainoja pitkin.
  Aiempi letti (`Looks.add_braid`, kovakoodatut paikat vanhan mallin mukaan) lähti MPFB-päässä ohimolta korvan edestä.
  Nutturan ja letin urat tummennetaan (`laine_varjo`, `CUSTOM0.a`).
- **Pinta** (`mpfb_hair.gdshader`): `suortuvat` piirtää hiuskimput tekstuurin pituussuunnassa (vain `long01`: muissa malleissa
  UV ei kulje juuresta latvaan), `laine_varjo` tummentaa laineen pohjat, `hehku` on valon kuultaminen vaalean tukan läpi ja
  `sisus` jättää tukan sisäpinnan varjoon.
- **Heilunta**: pitkä tukka, poninhäntä ja letti heiluvat liikkeessä (`scripts/heilunta.gd`, [heilunta.md](heilunta.md)).
  Uusi tyyli heiluu itsestään, jos se tehdään `long01`- tai `ponytail01`-mallista; `jaykka` säätää taajuutta. Testi:
  `tools/testit/aja.sh tscn tools/testit/tukan_heilunta.tscn` (`--video`: vertailu ennen ja nyt).
- **Testi**: `tools/testit/aja.sh tscn tools/testit/kampaukset.tscn`: jokainen tyyli neljästä suunnasta
  (`kampaus_<tyyli>_<kulma>`), sivuhahmojen vaihtelu (`vaihtelu_*`) sekä olkihattu, pipo ja lippis tyylien päällä (`lakki_*`).
  Tarkistaa, että hahmolla on yksi hiusverkko, ettei `curls`, `long_hair` tai `braid` lisää toista, että sama look antaa saman tyylin ja
  ettei hiuksia ole kasvojen edessä. `KA_OSAT=tyylit,vaihtelu,lakit,mummot` rajaa osat.

## Kaisuan tila (portattu normipaiva-reposta)

Maatila tehtiin `normipaiva`-repossa (`origin/main`, WilliZilliW, 22.–25.11.), ja se tuotiin tähän repoon ilman Altaan tilaa.
Tiedostot: `kaisua.gd`, `kaisua_ajoneuvo.gd`, `kaisua_koneet.gd`, `kaisua_pelto.gd`, `kaisua_tila.gd`, `maatila_paikka.gd` (vain `kaisua()`),
varjostimet `kaisua_piha`, `pelto_kasvi`, `pelto_maa`, työkoneäänet (`tools/aanet/rakenna_tyokoneet.py`) ja kohtaukset `cutscene.gd maatila_*`.

- **Maasto:** Vaalan maasto on leivottu mökin omaksi kahden ympyrän yhdisteessä (`Mokki.WALK_ZONES`, `vaala.gd _patch_mokki_ground`).
  Tarkka maastoruudukko (`maasto.bin`) alkoi x -468:sta, joten `_pad_grid_west` laajentaa sitä länteen latauksessa.
  Pellot ja pihat seuraavat `mokki.gd ground_h`:ta (Vaalan `h()` miinus mökin taso), ja puut raivataan `_tree_clear`-ruudukosta.
  `--scene=maastovertailu` (`tools/testit/aja.sh --ei-kuvia tscn tools/testit/maastovertailu.tscn`) vertaa maastoa mökin omaan; kävelyalueella
  ero on vakio (n. 0,3 m, mökin tason ero).
- **Kytkentä:** `mokki.gd` (`kaisua`, `rebuild_kaisua`, `santtu_away`, `KAISUA_YARD`), `main.gd` (`_kaisua_logic`/`_farm_logic`,
  `_farm_legend`, keskustelu `isanta_kaisua`, tallennus `kaisua_tila`, sade taivaalla), `quests.gd` (luku 7), `endings.gd` (`STAGED`).
- **Hahmot:** isäntä, emäntä ja Raija ovat tämän pelin MPFB-hahmoja (`maatila_paikka.gd`; `old`, ihon sävy). Tarkistus:
  `tools/testit/aja.sh tscn tools/testit/kaisua_hahmot.tscn`.
- **Testit:** `--scene=kaisua_kuvat` (kuvat ylhäältä, pihalta, pellolta) ja `--scene=kaisua_peli` (isännän puhe, valinnat, nousu
  traktoriin, ajo, tallennus). Alkuperäisen repon laajat `mokkikaisua*`-kohtaukset (ketjut, apumies, kytkentä, sade) puuttuvat vielä.

`--scene=urheilutalo`: Vaalan Karhun urheilutalo ja disko (kuvat `_paivalla`, `_ulko`, `_ovi`, `_piha_teinit`, `_ylhaalta`, `_sivusta`, sisällä `_sisalla`, `_sali_ylhaalta`, `_tanssijat`, `_rinki`, `_rinki_t0/_t5`, `_kahvio`, `_dj`, `_ovella`; logiikka: päivällä ovi kiinni, illalla auki, kahvion osto, ulos). Ulkoasu `vaala.gd _build_urheilutalo` (tie.json `urheilutalo`), sisä `scripts/urheilutalo_interior.gd` (tytöt `Dance`, pojat `Walk` rinkiä kehällä säde 5,4 m, peilipallo ja värivalot), kytkentä `main.gd` (OPEN_HOURS "urheilutalo" 19–23, tila `in_urheilutalo`, teinit pihalla vain disko-aikaan, ikkunat hehkuvat illalla).
Keskusta oikean kartan mukaan: `venv/bin/python tools/vaala_keskusta_oikea.py` (kerran, `vaala_kadut.py`:n jälkeen; kuiva-ajo `--kuiva <kuva.png>`; uusi lähtö `git checkout assets/vaala`; venv: `python3 -m venv venv && venv/bin/pip install numpy pillow`). Se tuo keskustan portin (`tie.json s_t`) itäpuolelle (portilta akselin suunnassa vähintään 25 m, enintään 640 m Siitarista) OSM:n (`reitti.json`) puuttuvat tiet (`_kadut`: ydinreittiä) ja talot, jättää irralliset tiet ja `service`-tiet pois, katkaisee tiet pelin omien rakennusten kohdalta, ja tekee Seurantalosta (OSM 571067397, Niskantie 2) urheilutalon (oikea paikka ja pohja, julkisivu kohti lähintä tietä, pihatie, parkki ja tasattu tontti). Koulukeskus (472392144) ja S-market pysyvät pois (`vaala_bake.py`).

Vaalan Oulujoen tiesilta on tasainen (`vaala.gd _level_river_bridge`): kansi nostettu länsipään tien korkeudelle ja jatkettu itäpäässä, kunnes tie nousee samaan korkeuteen (aiemmin kansi laski 4,5 m ja itäpäässä tie nousi jyrkästi penkereelle sillan tason alta). Testi `tools/testit/aja.sh tscn tools/testit/vaala_silta.tscn` tarkistaa kannen tasaisuuden ja päiden tason ja ottaa kuvat päistä.

Taksitolppa on Vaalan matkakeskuksen Zabukin parkin ensimmäisessä ruudussa (`vaala.gd _build_taxi_stand`; ennen K-Marketin pihalla), koska OSM:n taksiasema on matkakeskuksella. Gasthaus on matkustajakodin (Vaalantie 16, `vaala_raitti.gd`) takasiiven länsiovella (`_gasthaus`: kyltti lipan yllä, HUONEET 10 mk ja ruokalista oven pielessä, ovi "gasthaus"; paperikartta `Raitti.gasthaus_xz`). Käyttäjän mukaan 90-luvun Gasthaus oli punaisen talon takasiivessä (osoitteeksi annettu Vaalantie 21; OSM:ssä talo on 16, katukuva 2009 näyttää sen Vaalan Tekstiilin vieressä). Torin laidan talo 534430535 (ennen Gasthausin paikka, leivottu piha) on katukuvan 2009 mukaan keltainen puinen hallitalo punaisella peltiharjakatolla, harjakattoinen kuisti, lasitettu pariovi ja luiska punaisin kaitein (`vaala.gd _tori_talo_front`, vakio yhä `GASTHAUS_ID`). Vaalantie 13 (508285446) on katukuvan 2009 mukaan Antiikki Kirppis (`KIRPPIS_ID`, `_kirppis_front`): valkoinen pystyprofiilipelti, matala ruskea aumakatto, alakerrassa neljä näyteikkunaa okrankeltaisin karmein ja raidallisin markiisein, keltainen ovi (ikkuna, ovi, ikkuna, väli, ikkuna, ikkuna tieltä katsoen), kyltti "Antiikki Kirppis", kukka-ampelit ja asfalttipiha; nykyinen Gasthaus Vaala Oy (2020-) toimii siinä. Kauppaan ei pääse sisään. Vaalantie 18 (508285465) on katukuvan 2009 mukaan Vaalan Tekstiili (`TEKSTIILI_ID`, `_tekstiili_front`): tummanpunainen yläkerta, koko julkisivun parveke vaalean pystypeltikaiteen takana kukkalaatikoineen, valkoiset tolpat matalan aumakaton räystääseen, alakerrassa näyteikkunat mallinukkeineen ja punainen alalista. Vaalantie 20 (508285469) on Kalevan liiketalo (`KALEVA_ID`, `_kaleva_front`): valkoinen kaksikerroksinen, kaksi tiiliosaa, yläkerrassa parvekkeet, alakerrassa liikkeiden näyteikkunat ja kyltit (Stora Enso, metsänhoitoyhdistys, Tapiola, parturi-kampaamot), KALEVA-kyltti katolla. Molempien julkisivu käännetään Vaalantien puolelle (`_raitti_axes`, lähin tie voi olla takakatu). Pihat katukuvien 2009 mukaan (`_front_lot`, `_lot_poly`): OSM:n leivotut parkit julkisivujen edestä poistetaan (`_drop_lots`); Tekstiilin asfaltti ulottuu tielle, Kalevan parkin ja pyörätien välissä on nurmikaista ja parkki liittyy tiehen päistään (`_vayla_edessa`; OSM:n parkin ajokaista pois, `_drop_kaleva_aisle`). Matkustajakodin pihat (`_matkustajakoti_piha`, kuvat "21 Vaalantie" ja "18 Vaalantie"): länsipäädyn vierestä asfalttiajotie siiven länsisivun pihalle Gasthausin ovelle, nurmikolla pensas, pihan perällä lyhtypylväs ja harva puuaita, ja itäpäädyn ja Tekstiilin välissä ajoväylä talon taakse. Torin keltaisen talon edessä on sorapiha ja kivikasa (OSM:n asfalttiparkki pois). Turnajaisten kenttä ei asetu näille pihoille (`oma_piha`, `rikos/turnajaiset.gd`). `_lot_poly` kääntää monikulmion kiertosuunnan, muuten pinta näkyy vain alta. `vaala_gasthaus`-testi kuvaa talot ja pihat.

Gasthausin talo on matkustajakodin malli (`vaala_raitti.gd`, kärrynpyörät tienpuoleisella sivulla); mopo herää siiven oven edessä ja pääsee tielle (testi tarkistaa). Torin talon ja kirppiksen edessä asfalttinauha päätielle (`_gasthaus_yard`). Testi `tools/testit/aja.sh tscn tools/testit/vaala_gasthaus.tscn` (kuvat Gasthausista ja kirppiksestä, ajoyhteyden tarkistus ajomaskin tulvalla). Taksi on matkakeskuksen parkin toisessa ruudussa ja ensimmäinen ruutu jää tolpalle.

`tools/testit/aja.sh tscn tools/testit/tanssipari.tscn`: tanssi Sinikan kanssa Siitarissa: pari kasvokkain tanssiotteen päässä,
molemmat tanssivat eikä kumpikaan mene toisen läpi. Kuvat edestä, vinosti ja ylhäältä.

`tools/testit/aja.sh --ei-kuvia tscn tools/testit/golf_sovitus.tscn [--putti]`: golflyönnin avainasentojen sovitus nivelrajoihin yhtä
aikaa pelaajan, Jonin ja Esan mitoille (noin minuutti). Tulostaa rivit `golf_lyonti.gd`:n taulukkoon ja jokaisen golfarin suurimman
raon käden ja mailan välillä. `golf_kuvat.tscn --pelaaja` kuvaa lyönnin pelaajan hahmolla (oletus Joni).

`--scene=mm_finaali` (`tools/testit/mm_finaali.gd`): MM-finaali tuvan radiossa. Radio ja vihje, päivällä ei finaalia, rajaus
(radio ruudulla, Santun pää ruudulla), Santun istuma-asento (`Asento.seat_report`, `solids`, kuvasarja `_mm2_santtu_koottu`),
ohjelmoitu antennin kääntäjä nelinkertaisella ajalla (kuuluvuus seuraa suuntaa, 2–0 tahallaan kohinaan), erätauon kahvit,
loppu, palkinnot, tallennus ja toinen kerta. Kuvat `_mm2_tupa`, `_alku`, `_kuuluu`, `_maali`, `_kohina`, `_ohi`, `_tauko`,
`_loppu`, `_lopussa_tupa`.

`--scene=cooper` (`tools/testit/cooper.gd`): Cooperin testi Prikaatinkentällä. E-paikka ja vihje, kiinni klo 17, rata
(kierros 400,0 m ja jatkuva), kävelijä piilossa, kamera (juoksija ruudulla, yli 160 px), tasainen vauhti (ei happoja, matka
kunnon mukaan), vauhtimallien matkat, palkinnot, ennätys, tallennus, toinen kerta, liian kova alku (hapot ja huonompi tulos)
ja keskeytys. Kuvat `_cooper_paikka`, `_alku`, `_juoksu`, `_kaarre`, `_loppu` ja `_lopussa_kentta`.
`--scene=tarina_helena` (`tools/testit/tarina_helena.gd`): luku 5 Helena. Luku näkyy luvun 4 jälkeen, sauna (lippu ja
mittari), Helena ei asemalla vaan Siitarissa illalla (hahmo, puhepiste, vihje), valinnat, duetto (Helena lavalla, mittari
kerran), kyyti lavalle Siitarista ja valssi (Helena parina), kunnan rajan esto kyydin kohteen mukaan (Paapeliin
kutsuttu pääsee yli), Paapelin vierailu (tynnyrisauna, Santtu), huumemyynnin
varoitus ja lähtö, kirje, lupaus ja tallennus. Kuvat `_siitari`, `_lahella`, `_duetto`, `_kyyti`, `_valssi`, `_paapeli`,
`_paapeli_sauna`.

`--scene=kartat` (`tools/testit/kartat.gd`): paperikartat avattaessa ja Kajaanin autot ajoradalla. `--scene=sade`
(`tools/testit/sade.gd`): sade ei tule katon alle.

`--scene=puhekamera` (`tools/testit/puhekamera.gd`): keskustelun kuvakulma ulkona ja viestien odotus puheikkunan yli.
`--osa=muut` kuvaa Kaisuan isännän, Eilan ja airuen, `--osa=helena` Helenan laiturilla. `--osa=kasvot` puhuttelee selän takaa
(Santtu, Kaisuan isäntä, laavun Joni ja Esa) ja `--osa=ratsia` mopon selästä: puhujan kasvot ovat kameraan päin.
`--osa=sisalla`: Pitkän Tanelin visa ja tiski, Siitari, apteekki ja kirjasto (kamera viistosti ylhäältä, päät laatikon yllä).

`--scene=kamerat` (`tools/testit/kamerat.gd`): seurantakamera ahtaissa paikoissa: mopo sataman rannassa penkereen alla, kävelijä
juhannuskokon vieressä (kokko tasaisella maalla, kamera sen ulkopuolella) ja traktori ladon ovella ja ladossa. Rinteessä kamera
nousee ylemmäs (`cam_ctl.gd NOSTOT`), ja seinän vieressä se kiertää vapaaseen suuntaan (`min_dist`).

`--scene=jarkkari_piha` (`tools/testit/jarkkari_piha.gd`): järkkäritappelu lavan pihalla (`vaala.gd lava_keha`): kehä tasaisella ja
vapaalla maalla, ei läpimenoja, ja paluu samaan kohtaan.

`--scene=kamera_nakyma` (`tools/testit/kamera_nakyma.gd`): seurantakamera näkee pelaajan jokaisessa E-paikassa kahdeksasta
suunnasta (mökki, Kajaani, Vaala; `--alue=mokki|kajaani|vaala`, kuvat `--kuvat`). Ohut katos, lippa tai markiisi ei ole
törmäyskappale, joten se merkitään rakennettaessa `B.kamerakatto_verkosta(mesh)`:lla (tai `B.kamerakatto(...)`):
kamera (`cam_ctl.gd paikka`) jää silloin sen alle eikä sen päälle. Aja, kun lisäät katoksen E-paikan viereen.

`--scene=hud_rivit` (`tools/testit/hud_rivit.gd`): ruudun rivit eivät mene toistensa alle (paalaimen tilarivi ja mittarit, pitkä
vihje ja minikartta, "PURTU" ja viesti, kellon päivä, PA-peli).

`--scene=vilin_pannu` (`tools/testit/vilin_pannu.gd`): Vili pontikkapannulla, maksutavat, haku päällä ja Roivaisen harhautus.
`--scene=juhannusvalssi [--nopea]`: valssin TV-kuva ilman jumia. Kuvanoton pisintä ruutua verrataan tanssin tavalliseen ruutuun, joten
hidas ohjelmistopiirto ei punoita testiä (29.12.2026: tavallinen ruutu 0,5–1,1 s, pelin oman koodin osuus enintään 49 ms).

`--scene=vili` (`tools/testit/vili.gd`): Vilin tieverkko, ajo tiellä, pysähtyminen, puhe ja kuvat. `tscn tools/testit/valinnat.tscn`:
valintaruutujen ulkoasu, nuolinäppäimet ja hiiren klikkaus (rivi ja rivien ohi) ilman koko peliä. `--scene=valikko_hiiri`: samat
klikkaukset pelissä (kakkoshädän valikko mökin huussissa).

`--scene=aamut` (`tools/testit/aamut.gd`): Kajaanin aamut (hotellin lappu, eväsviesti), etäisyys Siitariin sivuteiltä,
tervehdykset kellon mukaan ja juhannuskokon kuvat.

`--scene=tarina_kamppa` (`tools/testit/tarina_kamppa.gd`): luku 6 Oma kämppä. Kajaanin lukko näytöksessä II (juna,
linja-auto, taksiretki; testin Kajaani-ohitus `_kajaani_testi` pois vain tässä), tarjoukset vasta luvun 4 jälkeen, Santun
ja Kaisuan emännän suositus, Kiertotien vuokraus (takuu ja viikko, ensimmäinen veloitus), vain oman kämpän ovi näkyy,
muuttopäivä (kohtaus, legendaarinen hetki, nojatuoli, kello +2 h), sisätila ja toimintopisteet, kalusteet (Santun sänky,
K-Marketin ilmoitustaulu), nukkuminen ja herätys kämpästä (mopo pihassa), maanantain vuokra, rästi ja häätö, Gasthausin
huone, aseman yläkerta ja ratsia, lauantaisauna, Santun ja Helenan soitot, Helenan vierailu, Kajaani aukeaa (näytös III,
luku tehty), sammuminen (Vaalassa, kämpässä, apteekissa ja urheilutalolla: yön tila, sisätila kiinni) ja WASTED kämpästä
sekä tallennus. Kuvat `_ovi_kiertotie`, `_ovi_asema`, `_muutto`, `_kiertotie`,
`_kalustettu`, `_aamu`, `_gasthaus`, `_asema`, `_vierailu`, `_puhelin`, `_wasted`.

`--scene=kamppa_sisa` (`tools/testit/kamppa_sisa.gd`, `GODOT_AIKARAJA=900`): luku 6 kämpän sisätila (`kamppa_interior.gd`,
`kalusteet.gd`) kaukana muusta maailmasta. Jokaisesta versiosta (kiertotie, gasthaus, asema) tyhjä ja kalustettu yleiskuva,
iltakuva ja pelikamera ovelta, kohdat ja vihjeet kalusteiden mukaan, kävelijä jokaisella kohdalla, toiminnot (acted,
exited), estoaika, kohtien saavutettavuus ovelta kävelijän kapselilla, puhelin soi (luuri, kupla, ääni, ei peitossa
pelikameralta, leave lopettaa), vieraat (Santtu ja Helena nojatuolissa, Helena sängyllä ja patjalla: läpimenot, selän rako,
kämmenet reisillä, ei ruutukohtaisia korjauksia), siirretty vieras, seinäryhmä ja taivas kellon mukaan sekä jäänteet
version ja kalusteiden vaihdon jälkeen. `--osa=variantit,jaanteet,lahi,soitto,vieraat` ajaa vain osan.

`--scene=tarina_kajaani` (`tools/testit/tarina_kajaani.gd`, rivit TKA): luku 7 Kajaani kokonaisuutena. Luku näkyy vasta
Helenan soiton jälkeen (näytös 3), koju- ja kuriirivaihe vasta vinkistä, luku on tehty toimeentulolla ja asunnolla (tehtaan
palkkaus ilman vuoroa ei riitä), edistymisrivit osilta (`quest_progress`), osat ja puhujat paikallaan, kuumuuden yleinen
tapahtuma ja tallennus. Teiden omat testit:

- `--scene=kajaani_tehdas` (`rikos/paperitehdas.gd`): suositukset jokaisesta lähteestä ja raja 2, Teron porttivahti ja
  vanha kädenvääntö, portti ja kyltti (UPM-nimi päivästä), Pöllänen arkisin 6–16, vuoron ehdot (arkipäivä, kello, humala,
  kerran päivässä), kello +8 h, 60 mk, kuumuus −5, kirjaston tunnistus ja tallennus. Kuvat portista, Pölläsestä, Terosta
  ja kirjastosta.
- `--scene=kajaani_koju` (lyhenne KK, `rikos/koju.gd`, `getaway.gd`): Kallen vinkki vain näytöksessä III, Kimmon
  paljastus, kojupäivän ehdot, palkka ja kuumuus, pelaaja kojun takana, asiakastapaus molemmilla valinnoilla, oma pöytä
  (45 mk), vahvistin Jarnolle illalla, Kimmon ja Ailin aukiolo 9–18, getawayn vanhat ostot, tallennus ja lataus. Oman
  pöydän tavarat läheltä: kuva `06b`.
- `--scene=kajaani_kuriiri` (kuvat `_ku_*`, `rikos/kuriiri.gd`, `linja_autoasema_interior.gd`, `main.gd _apteekki_taka`,
  `_ratsia_kuriiri`, `_lose_kajaani`): tarjous kerran, pomon luukku (ehdot, aukiolo, kerran päivässä), paketti repussa ja
  Riskit-rivi, toimitus lokeroon 14 junalla Kajaaniin, toisen keikan ratsia (pidätys, ohiajo, päästö), kolmannen keikan
  lokeromies (pidätys Kajaanissa ilman jäänteitä, kämppätarjous), toimittamaton paketti = velka 300 mk ja tallennus.
- `--scene=kajaani_helena` (kuvat `_kh_*`, myös `NIVEL_LOKI=1`): Helena Tanelin visapöydässä vain lupauksen ja Kajaanin
  jälkeen illalla (asento ilman läpimenoja, kulmakuvat), ensitapaaminen, visa ja Runoviikko Helenan kanssa ja ilman,
  linnan kutsu ja rikkoutuminen, välianimaatio `helena_linna` (vaiheet kuvina, done kerran, siivous), huumetien
  reaktio, Valjuksen varapolku, edistymisrivit, tallennus ja lataus (myös vanha tallennus).
- `--scene=kajaani_ovet` (rivit KO, kuvat `kajaani_ovet_taneli.png`, `_kajaus.png`, `_laituri.png` ja `_silta.png`): Kajaanin
  joka E-paikkaan pääsee kävellen kadulta. Pelaajan kapseli kävelee kohti paikkaa 24 suunnasta; yhden pitää päästä
  vihjesäteelle. Lisäksi reitit Linnansillan ajoradalta portaille ja aseman pihalta laiturille. Aja, kun Kajaaniin
  lisätään kohde, terassi, aita tai rakennus. `--osa=ranta` ajaa vain Kajaaninjoen rannan: kadun reuna ei taitu veteen,
  rantapolku Linnansillan alta, sulun kävelysilta, sillan eteläpään siipikaide ja laituri 1 (kuvat `_ranta_*.png`).
- `aja.sh --headless tscn tools/testit/kajaani_sillat.tscn [-- --profiili]`: Kajaanin siltojen portaat. Ajopinta mitataan
  0,25 m:n välein kolmella kaistalla 10 m ennen siltaa, kannella ja 10 m sen jälkeen (kävelysilta: 5 m polkua pitkin); yli 0,14 m:n porras on
  `TESTI VIKA` (se pysäyttää mopon). Aja, kun siltoja, maastoa tai teitä muutetaan.
- `--scene=kajaani_tilat` (rivit KT, kuva `kajaani_tilat_nurmi.png`): päivän tilat kulkevat Kajaanissa jalan ja mopolla
  (`main.gd _stats_tick`, `_tila_kulkija`), haitat ja humala tulevat Kajaanin kävelijälle, ja mopo ajaa nurmelle.
- `--scene=puut_tiella` (rivit PT, kuvat `puut_tiella_<paikka>.png`): Vaalan ajettavalla pinnalla ei kasva puita eikä ovien
  edessä ole runkoja (`vaala.gd _raivaa_ajopinnat`). Aja, kun Vaalaan lisätään katu, liittymä, piha tai ovi.
- `--scene=santun_neuvot` (rivit SN, ei kuvia): Santun neuvot, muistutukset ja jutut seuraavat hommien, luvun, kellon ja sään
  tilaa. Uusi pakollinen vaihe lukuihin 1–3 tarvitsee joko oman Santun vihjeen (`quests.gd` hint) tai rivin `MITAS_VAIHE`:een.
- `--scene=tarinaviat` (rivit TV, kuvat `_lava_*` ja `_ratsia_ohi`): tarinan ja päivän pienten vikojen tarkistukset pelin
  maailmassa: lavan näppäinohjeet, kauppa-auton lähtö pelaajan seistessä luukulla, ratsian opaste ennen ja jälkeen
  pysähtymiskohdan, viljan purku vain suppilon aukon päältä, kytkentäopaste seuraavan työn koneeseen, työkoneet irti
  konevajan tolpista (särmät vastaan tolpat), päivän toinen peto on eri laji eikä tule kauppa-auton luo, ja Santtu tulee
  tuvasta pihalle pelaajan mukana, kävelee kannolleen ja pysähtyy kahville, kun pelaaja tulee kohti. `--osa=vaala` ajaa
  vain lavan ja ratsian.
- `--scene=carbump`: hiljaa tuleva auto tönäisee ja juuri eteen hyppäävä jää alle, mutta kaukaa 18,5 m/s tuleva auto pysähtyy
  tiellä seisovan taakse suoralla ja mutkassa ja hiljentää edellä ajavan perässä (`traffic_car.gd _turvavauhti`).
- Matalan reunan yli astuminen (`scripts/askelma.gd`, käytössä `on_foot.gd`:ssä): kävelijän kapseli nousee itse vain noin
  9 cm:n reunan, joten enintään 20 cm:n reunakivi, laatta tai porras astutaan yli `move_and_slide()`:n jälkeen. Korkeampi
  ero (asemalaituri 0,9 m) tarvitsee luiskan (`kajaani.gd _laituriluiska`, `_luiska`) tai portaat.

`--scene=tarina_muutto` (`tools/testit/tarina_muutto.gd`, rivit TM, kuvat `_tm_*`, myös `NIVEL_LOKI=1`; `TM_LOPUT=1,2,3,4,5,7k,7p`
rajaa ajettavat loput): luku 8 Muutto ja loput. Lopun valinta mittaritaulukosta (myös V-263 (2) aukko ja jäähtynyt
ratsia), ovi ja rapun kyltti vasta luvun 7 jälkeen ja asunnon mukaan, muuttoraha (viesti, lippu, edistyminen), kysymys
ja kieltäytyminen ja jokainen loppu kämpän ovella mittarit suoraan asettaen: kohtauksen vaiheet kuvina, laskettu
rajaus, läpimenot, otsikko ja jälkikirjoitus, LOPPU päiväkirjaan sekä jatko (1–3 ja 7 Paapelista, 4–6 kämpän ovelta:
ovesta kämpän sisätilaan "kerrostalo" ja takaisin ovelle, ja loppu 6:n jälkeen sängyltä aamu kämpästä, kuvat
`_tm_l6_kamppa_sisa` ja `_tm_l6_kamppa_aamu`). Salainen loppu Santun avaimilla molempiin suuntiin (Kajaani = 6, Paapeli =
7 mökin pihalla), loppu 4 tallennuksesta muuttoaamuna (kohtaus alusta) sekä tallennus ja vanha tallennus. Koko ajo vie
ohjelmistopiirrolla yli 50 min (`GODOT_AIKARAJA=3000` ei riitä; aja osissa `TM_LOPUT`:lla).

`--scene=oma_auto` (`tools/testit/oma_auto.gd`, rivit OA, kuvat `_oma_auto_*`, #131): Kettukallion vaihtoautopiha (autot
ajoalueella ja ilman päällekkäisiä kappaleita, pinnalla, myyjä ilman läpimenoja, aukiolo), myyjän puhe, tinkiminen ja
hintalaput, koeajo (humalassa ei, auto ja mopo palaavat), osto ja avainten välianimaatio (vaiheet kuvina, laskettu
rajaus, auto näkyvissä, läpimenot), ensimmäinen ajo ja tankkaus, pysäköinti (auto jää, kuljettaja ovelle), auton valikko,
aamun kulut, Ladan vika ja korjaus, vaihto ja osamaksu (käsiraha, erät, takaisinhaku), huumerahalla ostettu auto ja
pidätys, tallennus ja lataus (myös kesken ajon) sekä ajo Vaalaan (välianimaatio, peräkärry, auto aseman pihassa) ja
takaisin Kajaanin aseman eteen.

`--scene=muutto` (`tools/testit/muutto.gd`, `GODOT_AIKARAJA=900`): luku 6 muuttopäivän välianimaatio (`cutscene.gd
muuttopaiva`) Vaalassa: Gasthaus Talbotilla ja taksilla, ohitus kesken (Esc) ja heti alussa (interact), Kiertotie 3
(Talbot) ja aseman yläkerta (taksi). Pituus 25–40 s, repliikit, otsikko ja alaotsikko, kuvarajaus (toiminta palkkien
välissä ja näkyvissä, kulkuneuvot kokonaan kuvassa tai poissa, lähiseinä enintään 12 %), kädet ja sormet kannettavan
pinnassa, selkänoja leuan alla, läpimenot (`Asento.solids`), nivelrajat, siivous ja done kerran. `MUUTTO_VAIN=kiertotie,asema`
ajaa vain osan. Kuvat `kuva_<ajo>_<vaihe>.png`, käsien lähikuvat ja kulmakoonnit.

`--scene=omakotitalo` (`tools/testit/omakotitalo.gd`, rivit OT, kuvat `_omakotitalo_*`, #130): Hakakatu 14 ei myynnissä
ennen lukua 7 ja myynnissä sen jälkeen, ovi, kyltit ja välittäjä maassa (välittäjä ilman läpimenoja), pankin ehdot (työ,
kuumuus, velka), lainakauppa ja avainten välianimaatio (vaiheet kuvina, avainnippu ruudulla vähintään 40 px), ensimmäinen
ilta sisällä (loppu "oma_talo", kohdat, Helena nojatuolissa ilman läpimenoja), sauna ja televisio, nukkuminen ja aamun
kulut, ulos ja sisään, Riskit, tallennus ja lataus (myös vanha tallennus), sammuminen Kajaanissa, viisi rästiä ja
pankki ottaa talon sekä käteiskauppa huumerahalla ja takavarikko pidätyksessä.

`--scene=tallennus_jatko` (`tools/testit/tallennus_jatko.gd`, V-258): jatko tallennuksesta on kuin tauolta. Jokainen
tapaus tallentaa ja lataa kohtauksen uudelleen kuten "Jatka peliä" (vaiheet kulkevat uudelleenlatauksen yli `main.gd`:n
staattisessa `testi_jatko`-sanakirjassa, ja käynnistys palauttaa paikan myös testiajossa) ja tarkistaa tilan, paikan ja
suunnan (0,3 m, 0,05 rad), kameran (FPS, kierto ja kallistus; sisätiloissa vain FPS; `CamCtl.indoors` tilan mukaan, ei
edellisen pelikerran sisätilasta), kellon (3 min, myös Vaalan ja
Kajaanin rakennuksen ajan, kun `_process` on pois kuten latausruudussa), alkutekstin puuttumisen ja liikkeen. Ettei
tarkistus ole pelkkä kirjauksen kierros, kirjattu paikka verrataan ennen tallennusta ohjattavan hahmon todelliseen
paikkaan, suuntaan ja kameraan, ja kamera sotketaan ennen uudelleenlatausta (`CamCtl` on autoload ja säilyisi muuten).
Tapaukset: mökin piha jalan ja tilanne (halot, nuotio, makkara, humala, saalis, savustin, sauna, palju, tiskit,
takka, radio ja rikososien päivän tila), mopo pihalla Santtu kyydissä, mökin tupa, välianimaatio kesken (taksi: jatko
kyytiä edeltävästä vapaasta hetkestä, maksu hyvitetään), retki (paluu lähtöpaikkaan, ja paluukyydin tallennus osoittaa
lähtöpaikkaan eikä retkelle), Vaala jalan (juoksukaljojen kauppias perässä, kamera sivulla) ja mopolla (ratsia ja tutka
pysyvät; Vaala vaiheittain kuten käynnistyksessä, ja turnajaiskenttä haetaan latauksen aikana), Siitari (kaljakassi
kävelijällä), Kajaani kadulla (saapumisen tallennus osoittaa Kajaaniin, Vaalan mopo paikallaan, jatkon jälkeen paluujuna
Vaalaan: Vaalan kartta rakentuu matkalla taustasäikeessä, ja tallennettu ratsia ja tutka palaavat silloin) ja kirjastossa
(Kajaani vaiheittain), Pitkä Taneli kadulta (illan tilanne säilyy, ovesta Linnankadulle), herätys Valjuksesta (aamun paikka
on levyllä jo seuraavalla ruudulla, vaikka sulkemisen tallennus osuisi herätyksen ruudulle; jatko hotellin ovelta eikä
kotoa), vanha tallennus ilman paikkaa (mökin piha, hommat ja yöputki
säilyvät), ei-vapaana tehdyn tallennuksen uusinta ensimmäisellä vapaalla ruudulla, tallennuspaikka 5, kämppä sisältä
(vaimon soitto: puhelin soi tallennettaessa ja jatkossa uudelleen) ja
kämppäkoti (vain kun `scripts/kamppa_interior.gd` on, muuten "ei tarkistettu"; testitynkä ei liiku, joten liiketesti
vain oikealla kämpällä) ja "Aloita päivä alusta" (aamun
tallennus). Viimeisinä Kaisuan traktorin ratista (jatko jalan koneen vierestä, traktori tallennetussa paikassa) ja Pitkä
Taneli taksilla (illan tilanne ja taksin hinta säilyvät, kotipihan kävelijä odottaa; ovesta taksi kotiin ja uusi päivä).
Alkuperäinen testitallennus ja paikka 5 palautetaan lopuksi (myös katkenneen ajon jälkeen varmuuskopiosta
`user://tallennus_jatko_varmuus.bin` seuraavan ajon alussa, jolloin ajo on jonon lukon alla). Ajo kestää uudelleenlatausten
takia: `GODOT_AIKARAJA=2400`. Kuvat `_<tapaus>` jokaisesta jatkosta. Vianetsintään osa tapauksista: `TJ_TAPAUKSET=vaala_jalan,
vaala_mopo,siitari,kajaani_ulko,kajaani_sisa` (pilkuin, järjestyksessä; Vaalan tapaukset alkavat `_test_mopo`-kutsulla).
`TJ_KOPIO=<kansio>` kopioi jokaisen tapauksen tallennuksen kansioon (`<tapaus>.cfg`), esim. ennakkovalikon mittaukseen
omassa kodissa: `HOME=<koti> JATKA=1 tools/testit/godot_jono.sh --path . --script tools/testit/ennakkovalikko.gd`, kun
`<koti>/Library/Application Support/Godot/app_userdata/Normipäivä/normipaiva.cfg` on kopio. Ennakkovalikon jumirivit
kertovat myös ruudun skriptien ja fysiikan ajan (`Performance.TIME_PROCESS`, `TIME_PHYSICS_PROCESS`; arvo voi osua
viereiselle riville). `-- --ajastus` tulostaa vaiheiden ajat (`AJASTUS main:`), mutta hidastaa rakennusta
(diagnostiikka päällä).

Jaettu testitallennus (`$TMPDIR/normipaiva_ajot/home`, kaikki `aja.sh`-ajot): jokainen ajo alkaa tyhjästä tallennuksesta,
jottei edellisen ajon päivä tai tarinan tila vuoda seuraavaan. `aja.sh` siirtää vanhan nimelle `normipaiva.cfg.edellinen`
(siirron tekee `godot_jono.sh` jonon lukon alla); `AJO_JATKA=1` tai `JATKA=1` jatkaa edellisestä. Testi palauttaa löytämänsä
tallennuksen lopuksi, eikä peli testiajossa (`--shot`) tallenna itsestään uudelleen ensimmäisellä vapaalla ruudulla (paitsi
tallennus_jatko, joka testaa sen). Jos tallennus_jatko katkeaa, aja se uudelleen: alku palauttaa varmuuskopion jonon
lukon alla. Älä palauta tai muokkaa jaettua tallennusta käsin muuten kuin lukon alla (`godot_jono.sh`:n protokolla:
`mkdir $TMPDIR/normipaiva_godot.lukko` ja pid-tiedosto), ettei muutos osu toisen ajon kesken.

`--scene=pitsa` (`tools/testit/pitsa.gd`): Siitarin pitsahaaste. Piste ja vihje, haaste alkaa (kävelijä piiloon, oma
kamera), 24 umpinaista palaa (8 siivua x kärki, keski, reuna), haukku vie palan, yskä liian isosta suullisesta, kulaus,
tekoäly syö koko pitsan ajassa, voitto (ei maksua, uusi ennätys taululle), toinen yritys samana päivänä estetty ja
luovutus seuraavana päivänä maksaa pitsan. Rajaus lasketaan (`pitsa_game.gd _frame_cam`: pitsa y 64 %, pelaajan pää ja
kokin rinta ruudussa). Kuvat `_pitsa_taulu`, `_alku`, `_haaste`, `_yska`, `_lahikuva`, `_puolivali`, `_loppu`, `_taulu_uusi`.

`tools/testit/aja.sh tscn tools/testit/varuskunta_kuvat.tscn [--vain=<nimen osa>] [--talot=<id,id>]`: Hoikankankaan varuskunta yksinään ilman muuta
peliä (16 kuvaa, noin minuutti): portti, kasarmit, esikunta, keskus, rata ja metsä. `--talot` kuvaa talot (OSM-tunnus) kummaltakin pitkältä sivulta.
Tarkistaa myös, ettei yksikään puu ole tiellä, talossa, kentällä eikä ampumaradalla ja ettei yksikään ikkuna tai ovi ole maan alla (joka aukko koko
leveydeltään). Rinteessä lattia tulee räystäästä alaspäin (`retki_varuskunta.gd _lattia`): kasarmeissa on alarinteeseen kolme ja ylärinteeseen kaksi
kerrosta, ylärinteen ovi on maan tasossa ja sokkeli porrastuu maan mukaan.
Kuvat `paloasema_*` (alapihan ovet, kaakko, länsi, yläpiha, käyntiovi) ja `teltta*` (edestä, sivulta, takaa, ovi) ovat samassa luettelossa.

**Maan pinnat:** nurmen, metsänpohjan, hiekan ja soran yksityiskohdat tulevat kolmesta kuvasta (`assets/luonto/`, tehdään `tools/luonto/maa.py`:llä,
yhteinen koodi `shaders/maa.gdshaderinc`, materiaali `B.maa_mat()`). Kuva on kerroin, ei väri: sävy tulee edelleen kartan pisteväreistä.
Soratiet, polut ja pihan hiekka (`shaders/sora.gdshader`) saavat epätasaisen reunan, kun verkko kertoo pistevärillä matkan reunaan
(`vaala.gd _soranauha`, `mokki.gd _strip_mesh_conform`); verkko ilman pistevärejä piirtyy suoralla reunalla.

**Rakennetut pinnat (31.12.2026):** puun syyt, rappaus, betoni ja asfaltti tulevat yhdestä kuvasta (`assets/luonto/pinnat.png`, `tools/luonto/pinnat.py`,
yhteinen koodi `shaders/pinnat.gdshaderinc` ja `talo.gdshaderinc`). Talojen osille on yksi varjostin (`shaders/talo.gdshader`, kaksipuolinen
`talo_kaksi.gdshader`), joka valitsee pinnan värin alfasta: `Color(r, g, b, B.PINTA_VAAKA)`, muut `PINTA_PYSTY`, `_TIILI`, `_RAPPAUS`, `_BETONI`,
`_PELTIKATTO`, `_TIILIKATTO`, `_HUOPA`, `_LASI`, `_PUU` ja `_PAANU` (`build.gd`). Sama väri käy `B.mesh`-, `B.solid`-, `B.Batch`- ja `osat_verkko`-kutsuihin;
yksittäisen materiaalin saa `B.aine(väri)`. `darkened` ja `lightened` säilyttävät pinnan, `lerp` ei. Tavallinen väri (alfa 1) on tasainen maalipinta.
- **Ikkunat** (`scripts/ikkunat.gd`): karmi, puitteet, vesipelti ja lasi yhtenä pintana, lasin takana verhot tai valaistu huone (`julkilasi` liikkeille ja
  virastoille). Kaukaa piirretään vain karmi ja lasi. Uusi ikkuna tehdään tällä, ei tummalla laatikolla.
- **Kulmatalojen katot** (`raystaat.gd siivet`, `katot`): L-, T- ja U-pohja jaetaan rungoksi ja siiviksi, jokaiselle oma harja- tai aumakatto samalla
  kaltevuudella; siiven sisäpää jatkuu rungon lappeeseen. Alle 2,4 m:n syvennys (kuisti) jää rungon katon alle, ja siihen tulee katon alapinta (`alakatto`).
  Katot ovat yksipuolisia, joten älä vedä laatikon kattoa pohjan yli ilman alapintaa: alhaalta näkyisi taivas. Kuvat yläviistosta:
  `vaala_julkisivut.tscn -- --katto --talot=<id,...>`, `vaala_katot.tscn -- [--kartta=neittava] --talot=<id,...>` ja `kajaani_kuvat.tscn -- --katto=<id,...>`.
  Limittäinen siipi (Z-pohja: osa on rungon vieressä) saa koko pituutensa katon ja vinossa oleva lisärakennus oman suuntansa. Mitä osat eivät
  peitä, saa tasakaton (`avoimet`): aukosta näkisi ylhäältä talon sisään. `kattopohjat.tscn` laskee sen ilman maailmaa kaikista Vaalan, Neittävän
  ja Kajaanin taloista alle sekunnissa; vika on yli 12 % pohjasta tasaisena harjakaton keskellä.
- **Laserin liian jyrkkä harja** (`raystaat.gd laserharja`): yli 55 asteen katto on laserissa talon yllä oleva puun latvus, joten katto tehdään 30 asteeseen
  (7 taloa 1253:sta). Kirkko, kappeli ja muut omat mallit eivät kulje tämän kautta.
- **Profiilipelti seinänä:** `PINTA_PELTIKATTO` pystypinnalla (`talo_runko.gdshaderinc`, laji 6 ja `pysty < 0,3`) on uritettu hallin seinä: ura 0,2 m, levy 1 m.
  Täytetalojen K8-hallit (`rakennukset.gd _k8`) tekevät urat tällä, eivät laatikoilla. K7-talon kerrosvyö on yksi pinta julkisivussa: ohut laatikko
  piirsi alapinnastaan katkonaisen viivan.
- **Räystäät** (`scripts/raystaat.gd`): otsalauta, kourut ja syöksytorvet samaan verkkoon talon kanssa. Mökin pihan puurakennukset: `mokki_ulko.gd puuksi` ja `lankku`.
- **Vesi** (`shaders/vesi.gdshaderinc`): järvet, uintiaukko ja uintikilpailu samalla pinnalla. Pinnan oma väri on tumma ja kirkkaus tulee taivaan
  heijastuksesta; retkipaikkojen `mini_vesi.gdshader` saa saman uniformilla `heijastus`. Älä lisää veden väriin taivasta, silloin vesi palaa valkoiseksi.
  Aallon heijastussuunta pidetään horisontin yllä: alle painuva suunta haki taivaan alapuolen ruskean ja teki jokeen teräväreunaisia ruskeita laikkuja.
- **Taivas** (`shaders/sky.gdshader`): pilvet kohinakuvasta, ei laskettua kohinaa. `horizon_color` on ilman ruskoa ja `rusko` (0–1) värjää vain auringon puolen.
- **Aluskasvit** (`scripts/aluskasvit.gd`): varvut, heinät, saniaiset ja oksat 6 m:n ruutuina kameran ympärillä (7 × 7; matala laatu 5 × 5, erittäin matala ei lainkaan),
  kolme piirtokutsua ilman varjoja. Laji tulee lähimmästä puusta. Kuvat kolmesta metsästä: `vaala_julkisivut.tscn -- --metsa` ja `kajaani_kuvat.tscn -- --metsa`. `Aluskasvit.lisaa(metsa, maa, kelpaa)`: `kelpaa` rajaa tiet, pihat, talot ja vedet.

`B.PINTA_LANKKU` on sama paljas puu kuin `PINTA_PUU`, mutta syysuunta tulee UV:stä metreinä (x = leveyteen, y = pituuteen): vaakalaudat
ja vinossa olevat kannet saavat syyt laudan suuntaan. Valmis lauta: `terassi.gd lauta`.

Toistuva kuvio (tiilen saumat, laudan raot) häivytetään, ennen kuin toisto on alle kaksi pikseliä (`fwidth` / toistoväli = 0,5), muuten seinään
tulee moiré. Tiilessä tilalle tulee neljän rivin sävylaikut (`talo.gdshaderinc`, `kauko`), ettei seinä näytä maalatulta.

**Kiertosuunta:** kaksipuolinen varjostin (`facade`, `roof`, `talo_kaksi`) kääntää normaalin kolmion takapuolella. Jos kierto ja annettu
normaali ovat eri puolilla, katto valaistaan alta ja on tumma (Vaalan kirkko, terveyskeskus, koulut ja Kiertotien talot 1.1.2027 asti).
`vaala_kunnantalo.gd _quad`/`_tri` ja `vaala_kiertotie.gd _q` valitsevat kierron normaalin mukaan. `tools/testit/kiertosuunta.gd` etsii
viat: se ajetaan osana testejä `vaala_julkisivut` ja `retket_kuvat`, ja Kajaanissa `kajaani_kuvat.tscn -- --kierto`.

**Talon varjo:** Godot piirtää läpinäkymättömän pinnan varjon vain etupuolelta, vaikka pinnan varjostin olisi kaksipuolinen. Sisäänpäin
kiertyvä seinä tai katto näyttää oikealta mutta ei varjosta, ja talosta jäi maahan vain päätykolmion varjo. `scripts/kierto.gd` kääntää
kierron ulospäin: `ulos` pohjan pisteet seinille, `kolmio` päädyt ja `katto` koko kattoverkon. Kaksipuolinen varjo
(`SHADOW_CASTING_SETTING_DOUBLE_SIDED`) ei kelpaa, se raidoittaa katon. `kiertosuunta.gd varjottomat` etsii viat samoissa testeissä (Vaala ja
Kajaani) ja testissä `varuskunta_kuvat`.

Näiden nopeat kuvatestit ilman pelimaailmaa (`tools/testit/aja.sh tscn tools/testit/<nimi>.tscn [-- --vain=<nimet>]`): `pinnat_kuvat` (pinnat rinnakkain, `--vain=talot`: täytetalot K1–K8 ja hallin neljä lajia),
`piha_kuvat` (mökin pihan rakennukset), `metsa_kuvat` (metsä, järvi ja taivas päivällä, illalla, sateella ja yöllä; `--ilman` = ei aluskasveja) ja
`retket_kuvat` (kymmenen retkikohdetta pelin valossa). Ne ja `vaala_julkisivut` ja `kajaani_kuvat` tulostavat kuorman riveinä
`KUORMA <kuva> piirtokutsuja N, kolmioita M tuhatta`: aja sama testi ennen ja jälkeen ja vertaa rivit, kun pintoja tai malleja muutetaan.

**Tiepintojen järjestys:** kaksi eri pintaa samalla korkeudella välkkyy, kun kamera liikkuu. Paapelin tiet piirretään kahdesti (kartan reitti
`vaala.gd` ja mökin OSM-tiet `mokki.gd _build_shared_roads`), joten jokaisella pinnalla on oma korkeus: puro 2,5 cm, polku 3,5 cm, kartan sora 4 cm,
mökin soratiet 4,15–4,4 cm ja asfaltti 4,5 cm (`LIFT_*`, `mokki.gd TIE_NOSTO`). Mökin tiet ovat keskeltä hieman reunoja korkeammalla (`TIE_HARJA`), joten
risteyksessä päällä on aina se tie, jonka keskellä ollaan. Uusi tie tai polku samalle alueelle: valitse korkeus tästä järjestyksestä ja aja
`tools/testit/aja.sh tscn tools/testit/tievalke.tscn [--vaala] [--vari]`. Testi etsii verkoista päällekkäiset pinnat ja laskee kuvista tien pikselit, jotka
vaihtavat väriä, kun kamera siirtyy 1 mm. `--vaala` tarkistaa myös Vaalan kartan verkot, `--vari` piirtää jokaisen pinnan omalla värillään. Selainversion
piirto: `HOME=<testikoti> tools/testit/godot_jono.sh --path . --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1280x720
tools/testit/tievalke.tscn -- <kansio>/`.

**Maan värit selaimessa:** `ground_blend.gdshader` saa verteksivärit lineaarisina ja muuntaa ne sRGB:ksi OpenGL:llä (`OUTPUT_IS_SRGB`): muuten Vaalan, Kajaanin
ja retkikarttojen maa on selaimessa paljon työpöytää tummempi. Uusi materiaali verteksiväreillä: anna värit sRGB:nä ja `vertex_color_is_srgb = true`
(kuten `ralli_maailma.gd _kaukomaasto`), niin sävy on sama molemmissa. Kuoppien kaltevuus on OpenGL:llä rajattu (`loivaksi()`), ettei nurmelle tule mustia laikkuja.

`tools/testit/aja.sh tscn tools/testit/terassi_kuvat.tscn`: Siitarin terassi (`scripts/terassi.gd`) ilman karttaa: lautakansi, kaide,
muovituolit, pöydät ja varjot. Mittaa tuolien läpimenot pöytiin, varjon jalkaan, kaiteeseen ja toisiinsa. Koko terassi on kaksi piirtokutsua.

`tools/testit/aja.sh tscn tools/testit/vaala_julkisivut.tscn [--talot=<id,id>] [--osa=1/2] [--lahi] [--ovi]`: Vaalan keskustan yksinkertaiset
talot kadulta ja takaa, tarkistus ettei hotellin polku kulje talon läpi, Siitarin pääovi neljästä suunnasta, `--lahi` myös talon ovi läheltä ja S-marketin julkisivu.
`"--kohdat=nimi:x:z:etäisyys;..."` kuvaa vain annetut paikat neljästä suunnasta; x voi olla `vaala.gd`:n Vector3-muuttuja (`lava:lava_center:0:20`).
`--torikojut` kuvaa vain Vaalan torin kojut edestä, läheltä ja takaa. Kajaanin torin myyntipöydät kuvaa `tools/testit/aja.sh tscn tools/testit/kajaani_kuvat.tscn --vain=torikoju`
ja kahvikojun ja grillin `--vain=torikioski`.
`tools/testit/aja.sh tscn tools/testit/vaala_katot.tscn [--kartta=neittava]`: Vaalan keskustan katot neljästä suunnasta ja kaksi esimerkkiä
jokaisesta laserin kattotyypistä läheltä (KATOT-rivit: räystäs ja harja metreinä).
`--kartta=neittava` kuvaa Neittävän kylän. Testi laskee puut, joiden runko on talon pohjan sisällä: yksikin on vika
(`tools/kartta/puut_teilta.py` poistaa ne puutiedostosta).
`tools/testit/aja.sh tscn tools/testit/vaala_aikakausi.tscn`: talojen aikakausi (V-99): palautetut ja puretut talot rakentuvat
eivätkä osu tiehen, puihin tai toiseen taloon, liian uudet puuttuvat; kuusi kuvaa ylhäältä. Neittävä:
`aja.sh --ei-kuvia tscn tools/testit/vaala_aikakausi.tscn --kartta=neittava` (myös mökin oma kartta).
Ikkunat ja ovet maan päällä: `vaala_julkisivut` ja `kajaani_kuvat` mittaavat jokaisen ikkunan, näyteikkunan ja oven alareunan koko leveydeltä maata
vasten (rivit `VAALA ikkuna/näyteikkuna/ovi`, `KAJAANI ikkuna/näyteikkuna/ovet`; TESTI VIKA, jos maan sisällä). Rinteessä näyteikkunan alareuna nousee maan mukaan
(`_windows`): Vaalassa koko seinän rivi samalle korkeudelle, Kajaanissa ikkuna kerrallaan.
Vaalan testi tarkistaa myös, että jokainen ovi, nosto-ovi ja parveke on seinässä (rivi `VAALA ovet ja parvekkeet`): oven paikka lasketaan talon
oikeasta seinästä (`vaala.gd _seinalla`), ei rajalaatikosta, joka on siipitalossa jopa 9 m seinästä. Rinteessä sokkeli jatkuu maahan asti, ja ovelle,
joka jää maan yläpuolelle, tehdään umpinainen tasanne, portaat ja kaiteet (`_ovien_portaat`, `vaala_liikkeet.gd portaat`). `kajaani_kuvat` tarkistaa samat
asiat Kajaanin ovista ja parvekkeista (kuistien pohjat `kajaani.gd kuistit`).

`godot --path . tools/pitsa_polaroidit.tscn`: kuvaa pitsahaasteen sankaritaulun polaroidit pelin hahmoista tiedostoon
`assets/pitsa_polaroidit.png`. Aja uudelleen, kun hahmojen ulkonäkö muuttuu. Samoin `tools/paivakirja_kuvat.tscn`: Santtu, Helena ja
Roivainen päiväkirjan etusivulle (`assets/paivakirja_kuvat.png`).

`tools/testit/aja.sh tscn tools/testit/pitsa_siivu.tscn`: pitsahaasteen siivu kädessä ilman kaupunkia. Siivu nousee vuoalta
käteen, kärki käy suulla ja siivu lyhenee pala kerrallaan (kärki, keski, reuna). Mittaa siivun kärjen matkan suuhun ja käden
läpimenot; kuvat joka vaiheesta pelin kamerasta, edestä ja sivulta.

`--scene=lotto` (`tools/testit/lotto.gd`): Lotto. Veikkaus-piste ja vihje Vaalan K-Marketissa, kupongin täyttö (viivat, virheestä uusi
kuponki, kahdeksas ei mene, loppujen arvonta, keskeytys), kuponki koriin, maksu ja arvontapäivä (maanantaina ostettu käy lauantaina),
tallennus, Siitarin telkkari arkena (ei arvontaa) ja lauantaina 20.50, rajaus laskettuna (kuvaruudun leveys ja paikka, pelaajan pää
ruudulla), arvonta kolminkertaisella ajalla rivillä, jossa 5 oikein, voitto ja viesti, katsomatta jäänyt kuponki tarkistetaan
Veikkaus-pisteellä sekä voittoluokat. Kuvat `_lotto_kauppa`, `_kuponki`, `_vienti`, `_alku`, `_pallot`, `_tulos`, `_jalkeen`.
Nopea tarkistus ilman koko maailmaa (alle 1 min): `tools/testit/lotto_kuvat.tscn -- --osa=vaiheet [--humala=0.7]` täyttää kupongin, kuvaa
vaiheet ja mittaa kädet (yltääkö, meneekö pisteen sisään); `--osa=malli` kuvaa pisteen, lokerot, kupongin ja kynän, `--osa=haelaita` ja
`haepallo` hakevat otteiden kierrot, ja `--osa=vakaa --malli=kyna|laita|pallo|pidike|odotus` kyynärpään suunnat, joita nivelraja ei
käännä, vaikka olkapää heiluu 2 cm.

`--scene=lintubongaus` (`tools/testit/lintubongaus.gd`): lintubongaus Sahanrannassa. Paikka luontopolun päässä maalla ja
vesi edessä, vihje, yöllä kiinni, jokainen laji järvellä (vesiruudun päällä, lajin korkeus), kiikari ja tarkennus (lintu
keskellä, kiikarissa vähintään 40 px), muistikirjan valinnat (oikea ja väärä), sääksi, loppusivu, bongauslista, ensikerrat,
tallennus ja päiväraja. Kuvat `_lb_paikka`, `_alku`, `_<laji>_paljas`, `_kiikari`, `_kirja`, `_merkitty`, `_loppu` ja liikkeen vaiheet
`_liike_<laji>_<n>` (sukellus, syöksy, laskeutuminen, sääksen saalis).
`--scene=marjaostaja` (`tools/testit/marjaostaja.gd`): Vaalan marjanostaja K-Marketin pihalla. Koju pihan toisessa päässä
kaupan ovesta, vihje auki ja kiinni (klo 9 ja 15), aamulla ei puhetta, päivän hinnat (perushinnan ±15 %, pysyvät koko päivän),
roskat poiminnasta (`_pick_done`, räpellykset litroilla painotettuna), punnitus kiloina (mustikat roskaisena, puolukat
perattuna, sienet ilman vähennystä), perkaus (10 min, 3 %), litrahinta vähintään 1,5 × Eilan ja tallennus. Rivit `MO`,
kuvat `_mo_koju`, `_vaaka`, `_puhe`. Punnitus (`marjavaaka.gd`): ämpäri lavetille ja osoitin samoihin kiloihin kuin kauppa, kuvat
`_punnitus_<laji>`, `_nosto` ja `_lahi`.
`aja.sh tscn tools/testit/savustin_kuvat.tscn`: kesäkeittiön savustin (`savustin.gd`) edestä, takaa ja läheltä, hiillos ja mittari
kuumana, pannu tyhjänä ja paiston vaiheet kantarelleilla, tateilla ja molemmilla, kokin ote varresta kuudesta suunnasta sekä
yhden annoksen jäännös. Vain kuvat piirretään, joten ajo kestää noin minuutin. Pelissä paiston tarkistaa `mokkimarjat`
(kuvat `_paisto`, `_paisto_loppu`, `_paisto_jalkeen`).
`--scene=bingo` (`tools/testit/bingo.gd`): bingoilta City Bingossa. Oven E-paikka ja vihje, kiinni päivällä, ilman rahaa
ei lippuja, rajaus (lippu, numerotaulu ja kuuluttaja ruudulla, ruutu vähintään 40 px), korttien numerot sarakkeittain,
tussin askel, reunan kierto ja seuraava kortti, leima, väärä leima, väärä huuto ja leimaamaton rivi, rivi täyteen ja BINGO (arvonta
ohjattu `rig`:llä), toinen kierros salin pelaajalle, palkinnot, kello, päiväraja, kameran paluu, toinen ilta estetty, pääpalkinto
(ostokortti) samassa salissa, keskeytys ja täydellisen pelaajan voitto-osuus simuloituna (300 kierrosta, 20–50 %). Kuvat `_bingo_ovi`,
`_alku`, `_taulu`, `_leima`, `_vaara_huuto`, `_rivi`, `_bingo`, `_voitto`, `_kierros2`, `_havio`, `_loppu` sekä `_talo` ja `_katutaso` (julkisivu kadun yli, vertailu 1989 kuvaan).
Nopea tarkistus ilman koko maailmaa (n. 1 min): `tools/testit/bingo_kuvat.tscn -- --osa=vaiheet [--voitot=1,0] [--huono=0] [--siemen=5] [--humala=1]`
pelaa illan ohjelmoidulla pelaajalla (`tools/testit/bingo_ajo.gd`), kuvaa vaiheet ja mittaa, yltävätkö kädet kohteisiin ja menevätkö ne
pöydän tai esineiden sisään; `--osa=kiinteat` tarkistaa salin väen läpimenot (istuessa, voittohuudossa ja palkintoa ojentaessa), `--osa=malli`
kuvaa salin, ja `--osa=hae`, `hartiat`, `veto` ja `lepo` hakevat otteet.
`--scene=penkkarit` (`tools/testit/penkkarit.gd`): penkkarit Kauppakadulla. Lyseon kyltti ja E-paikka (3–9 m
koillisseinästä), humalassa ei, alku (säkissä 50, yläraja 102), tähtäimen liike ja rajat, pisteet (lapsi +2 kahdesti,
pää −3, mummo +3, lehtori +4, kiitetty lehtori väistää lasta, lahjonta −2, ajoradalle poliisin lähellä −4 ja pilli, muualla −2, koira −3, kauppias −1,
näyteikkuna −1, hanki 0, renkaan väri vastaa pisteitä jokaisessa heitossa), jäähy, botti ajaa koko reitin (pysähdys Raatihuoneentorille, ei päähän, ajoradalle eikä
koiralle, vähintään hyvä, 80–180 s), tulos ja vaikutukset (legendaarinen hetki, mielihyvä +5 vain kerran, kello
vähintään +20 min) sekä lopetus kesken. Kuvat `_taulu`, `_taulu_kavelija`, `_lyseo`, `_taulu_ylta`, `_alku`,
`_rekka_sivu`, `_rekka_ylta`, `_rekka_taka`, `_abit`, `_pelaaja`, `_katu_vasen`, `_katu_oikea`, `_hanki`, `_risteys`,
`_raatihuone`, `_lapset`, `_mummo`, `_lehtori`, `_poliisi`, `_koira`, `_kauppias`, `_kiinni`, `_paahan`,
`_mummo_kiitos`, `_poliisi_pilli`, `_koira_syo`, `_heitto`, `_heitto_lahi`, `_ajo`, `_ajo_heitto`, `_risteys_poliisi`,
`_kirkkokatu`, `_perilla`, `_loppu` ja `_jalkeen`.

`--scene=keisarin_kyyti` (`tools/testit/keisarin_kyyti.gd`): keisarin kyyti Keisarintiellä. Muistotaulu, kärrytien
urat ja ovi Neittävän kartalla, humalassa ei, esittely ja lähtö, radan läpäistävyys (joka esterivistä pääsee ohi
0,15 m pelivaralla), hevosen oma kiihdytys, liian hidas vauhti (keisarin repliikki), pyörän osuma kuoppaan
(kallistus, mukavuus), väistö, hevonen pysähtyy kantoon, kura hidastaa, kapulasilta hiljaa ja kovaa, ojan reuna kaataa,
kaatuneen kyydin loppu (ei legendaarista hetkeä), tekoälyn koko matka perille nopeutettuna (vähintään hyvä, 60–150 s),
vaikutukset (hetki, mielihyvä kerran, kello +20 min), uusinta ja keskeytys. Kuvat `_kyyti_taulu`, `_taulu_kauempaa`,
`_taulu_kartta`, `_taulu_risteyksesta`, `_alku`, `_ajo`, `_ajo_b`–`_ajo_d`, `_kuoppa_edessa`, `_osuma`, `_kanto_edessa`,
`_kura_edessa`, `_silta_edessa`, `_sillalla`, `_aukea`, `_kaatui`, `_loppu_kaatui`, `_perilla`, `_loppu`, `_jalkeen` ja
lähikuvat `_lahi_*` (hevonen sivulta, edestä ja pää, ravi, kiesit, matkustajat, keisari, takaa, ylhäältä, kallistus,
silta, kyläläiset, kaatunut kyyti, ranta, vene). `KK_VAIN_TAULU=1` ajaa vain taulun osan.

`--scene=karolineburg` (`tools/testit/karolineburg.gd`): illalliset Karolineburgin kartanossa. Infotaulu ja E-paikka
kartanolla, humalassa ei, alku (12 kutsua jonossa), kutsu, tyhjät kädet pöydässä, tarjottimen otto, väärä pöytä (−1),
oikea pöytä (+3), läikkyminen juostessa ja vaihto tarjoilupöydällä, kävely ei läikytä, runonlaulu (kävely ei kolise,
juoksu −1), myöhästynyt kutsu, törmäykset (pöydät, tarjoilupöytä, uuni, penkki, seinät), tekoäly tarjoilee loput
(vähintään 10 / 12), loppuruno, tulos ja vaikutukset (legendaarinen hetki, mielihyvä +5 vain kerran, kello +30 min)
sekä lopetus kesken. Runonlaulajan sääret, penkki ja kantele tarkistetaan (ei läpimenoja). Kuvat `_taulu`, `_taulu_kavelija`, `_kartano`, `_taulu_ylta`, `_alku`, `_ylta`, `_sali`,
`_lahi_poyta0`–`2`, `_lahi_laulaja`, `_lahi_senkki`, `_lahi_neiti`, `_lahi_rouvat_takaa`, `_lahi_uuni`,
`_lahi_tarjoilija`, `_lahi_tarjoilija_ylta`, `_tarjoiltu`, `_lahi_tarjoiltu`, `_lahi_laikkyi`, `_laulu`,
`_lahi_laulu`, `_peli`, `_runo`, `_lahi_runo`, `_loppu` ja `_jalkeen`.
`--scene=salibandy` (`tools/testit/salibandy.gd`): salibandyilta Vaalan Karhun urheilutalolla. Ovi päivällä kiinni
ja kertoo vuoron, vuoron aikana (17.30) ovi vie peliin, humalassa ei pääse, aloitus (pallo pelaajalla keskipisteessä),
liike, laidat ja viistetty kulma, laukaus ja maali, aloitus maalin jälkeen vastustajalle, syöttö, syötön pyyntö, riisto
(liian kaukaa, epäonnistunut, onnistunut), pallo pysyy kaukalossa, vastustajan maali, loppu ja vaikutukset (45 min
kellosta, maine vain voitosta, kerran päivässä), lopetus kesken ja tasapaino: tekoäly pelaa kuusi ottelua
(`simulate`), maaleja 2–12 ottelussa ja kumpikin joukkue tekee maaleja. Kuvat `_kyltti_a` (disko), `_kyltti_b`
(salibandy), `_ovi`, `_alku`, `_ylta`, `_sali`, `_katsojat`, `_taulu`, `_lahi_pelaaja`, `_lahi_kadet`,
`_lahi_pelaaja_takaa`, `_lahi_pelaaja_ylta`, `_lahi_vastustaja`, `_lahi_maalikehikko`, `_lahi_juoksu_ylta`, `_peli`,
`_lahi_juoksu`, `_laukaus`, `_maali`, `_maali_lahi`, `_loppu` ja `_jalkeen`.
`--scene=eu_hakemus` (`tools/testit/eu_hakemus.gd`): EU-tukihakemus Kaisuan tilalla. Isännän valinta avaa mittauksen,
lomaketta ei saa ennen mittausta, paalu vain pellon reunalla, paalut kulmiin ja sulkeminen ensimmäisellä (ala = pellon
ala), kesken olevan lohkon ohje, viimeisimmän paalun poisto, suljetun lohkon uusinta, oikaistu mittaus on liian pieni,
pelaajan oma E ja Q pellon reunalla (`_farm_logic`), käyttöliittymä, lomake (keskeytys säilyttää rivin, rasti ja numerot,
kumitus, kesken oleva rivi estää antamisen, isännän vahvistus, lomake takaisin, allekirjoitus ja kuori, kameran paluu), jätetty hakemus lukitsee mittauksen, kirje vasta seuraavana
päivänä, tulos (hyväksytty, kasvi väärin, hylätty, puuttuu; 20 mk), poikkeaman luokat, kaikki oikein 80 mk ja
tallennus. Testi siirtää kävelijän pellon kulmiin ja kutsuu `eu.logic`-funktiota suoraan (ei kävele reunaa). Kuvat
`_mittaus`, `_lahi_paalu`, `_lahi_nippu`, `_ylta_kotipelto`, `_viisto_kotipelto`, `_ylta_isopelto`, `_lomake_alku`,
`_lomake_taytto`, `_lomake_valmis`, `_lomake_vahvistus`, `_lomake_allekirjoitettu` ja `_kirje`. `EU_KELLO=21.5` avaa lomakkeen illalla.
Nopea tarkistus ilman koko maailmaa (n. 1 min): `tools/testit/eu_kuvat.tscn -- --osa=vaiheet [--lohkoja=4] [--puuttuu=1] [--epaily=1] [--humala=0.7]`
täyttää lomakkeen ohjelmoidulla pelaajalla (`tools/testit/eu_ajo.gd`), kuvaa vaiheet ja mittaa pelaajan ja isännän kädet (yltääkö, meneekö
pöydän tai astioiden sisään); `--osa=kiinteat` tarkistaa isännän ja emännän läpimenot, `--osa=reuna` sormet paperin eri puolilla,
`--osa=malli` kuvaa pirtin ja pöydän, ja `--osa=hae…` (`haekyna`, `haelepo`, `haetyonto`, `haereuna`, `haekammen`) hakee otteet.
`--scene=lehdenjako` (`tools/testit/lehdenjako.gd`): lehdenjako Kainuun Sanomien talolta. Kyltti ja E-paikka
Kauppakatu 34:n ovella, ei jakoa päivällä, aloitus illalla, paikat (8 tilaajaa, 12 laatikkoa ja rappua, 2 koiraa, 4
märkää kivetystä; jokaisella tilaajalla talon oma ovi, eteen pääsee, alle 200 m talolta), lehti tilaajan luukkuun,
jo jaettuun ei toista, naapurin laatikko on väärä, märällä kivetyksellä kävellen ei liukastu ja juosten liukastuu
(lehti kastuu), kastunut lehti rappuun, koira nukkuu kävellessä, herää juoksuun (kello hyppää), puree, pysyy ketjun
mitassa ja rauhoittuu, kello 6.00 päättää jaon, tulos ja palkka, aamu (päivä vaihtuu, kello 8, kävelijä jakelun
ovella, liikenne takaisin), botin läpipeluu (8/8, 30 mk, maine +2) ja keskeytys. Testi asettaa kävelijän paikalleen
ja vauhdin `test_speed`-kentällä (ei kävele reittiä) ja jakaa `press()`-kutsulla. Kuvat `_kyltti`, `_talo`, `_alku`,
`_paikka0..7` ja `_ylta0..7` (jokainen tilaaja edestä ja ylhäältä), `_luukulla`, `_lahi_luukku`, `_liukastui`,
`_rapulla`, `_lahi_rappu`, `_lahi_koira`, `_koira_nukkuu`, `_koira_puree`, `_lahi_koira_hereilla`, `_loppu`, `_aamu`
ja `_botti`.
`--scene=soittokunta` (`tools/testit/soittokunta.gd`): Kainuun Sotilassoittokunnan rumpalina. Kyltti ja E-paikka
Kauppakadulla, ei marssia arkena eikä lauantai-iltana, aloitus lauantaina klo 12, reitti (pituus, kulmat, viiva,
nuotit, katsojat), rajaus (rumpali vähintään 90 px, tamburimajuri ja eturivi ruudulla), tarkat lyönnit (tahti nousee,
yleisö taputtaa), lyömättä jättäminen (tahti laskee, taputus loppuu), harhalyönnit, tamburimajurin sauva ennen kulmaa,
merkkilyönti kulmassa ja toinen lyömättä, pysäytys ennen viivaa (osasto ottaa 1–2 askelta), loppu ja pisteet, paluu
(kävelijä torin laidassa, ei rahaa, kello, päiväraja, liikenne takaisin), toinen kerta estetty, keskeytys ja botin
läpipeluu (kiitettävä, merkit 2/2, pysäytys metrin sisään). Testi ohjaa `auto`-tilassa (`press`, `next_note`,
`skip_to_beat`) ja ajaa pelin kaksinkertaisella nopeudella. Kuvat `_kyltti`, `_alku`, `_marssi`, `_sekaisin`, `_sauva`,
`_kulma`, `_kulma2`, `_pysaytys`, `_seis`, `_loppu`, `_paluu`, reitti ylhäältä (`_ylta_lahto`, `_ylta_katu`,
`_ylta_k1`, `_ylta_k2`, `_ylta_patsas`, `_ylta_sekaisin`, `_ylta_kulma`, `_ylta_tori`, `_ylta_seis`) ja lähikuvat
kiinteällä kameralla ilman käyttöliittymää (`set_cam`): `_lahi_sivu`, `_lahi_edesta`, `_lahi_marssi_sivu`,
`_lahi_takarivi_v`, `_lahi_takarivi_o`, `_lahi_rivi3`, `_lahi_rivi2`, `_lahi_eturivi`, `_lahi_majuri`, `_lahi_rumpali`,
`_lahi_rumpali_sivu` (kolmas rivi piilossa), `_lahi_yleiso`, `_lahi_sauva`, `_lahi_patsas`.

`--scene=torimyynti --nopea [--osa=tori]` (`tools/testit/torimyynti.gd`, tori = vain toripaikka ja torikaupan aukiolo): oma marjapöytä Kauppatorilla. Pöytä torin asfaltilla muiden
myyntipaikkojen ja Kimmon kojun ulkopuolella, vihje, kiinni illalla, tyhjä ämpäri, rahat eivät riitä torimaksuun, aloitus
ja maksu, rajaus (pöytä 700–1150 px, astiat ja litranmitta vähintään 40 px, asiakkaan pää ruudulla), roskahuomautus ja
rajan lasku, pyyntö hintalapusta, liian kova pyyntö (asiakas korottaa puoliväliin), kauppa pyynnöllä, puolityhjän
ämpärin pinta seinän sisällä, maksavalle ei myydä uudestaan, tarjouksen hyväksyntä, ei kauppaa, kärsivällisyys loppuu (neljäs yritys), pakkaus kesken, ämpäri ja kori,
tulot (`ansio`), kello, ensikerta, päiväraja ja tallennus, toisen päivän loppuruutu. Asiakkaat ohjataan `rig`:llä ja
rajat `set_raja`:lla. Kolmas päivä: viisi lajia pöydällä, hillan 50 pennin askel ja asiakas, joka tunnistaa sappitatin
(`--osa=sappi` ajaa vain sen). Rivit `TO`, kuvat `_tori_paikka`, `_paikka_ylta`, `_alku`, `_tinki`, `_kaato`, `_kauppa`, `_loppu`,
`_viisi_lajia`, `_sappitatti`.
`--scene=keitto` (`tools/testit/keitto.gd`): muikkukeittokoju Kauppatorilla. Koju ja E-paikka torilla, kiinni illalla,
aloitus, rajaus (kattila vähintään 140 px, keittäjä, kulho ja jonon kärki ruudulla), liekki lämmittää ja sammutettuna
jäähtyy, perkaus kolmella painalluksella, kalat kattilaan, liemen lisäys (sakeus ja lämpö laskevat), kuuma annos
mummolle (myynti ja juomaraha), sama liian kuumaa lyseolaiselle, liian vähän kalaa turistille, laiha keitto, yli
kiehuminen, kärsimätön asiakas, loppu, palkka (`ansio`), kello, päiväraja, toinen vuoro estetty, keskeytys ja botin
läpipeluu (vähintään 5 annosta). Asiakasjärjestys ohjataan `rig`:llä ja keitto `set_soup`:lla. Kuvat `_koju`,
`_koju_takaa`, `_koju_ylta`, `_tori`, `_grilli` (torin vanhan grillikioskin kyltti: torin kehys on peilattu, ja tekstien
pitää näkyä oikein päin), `_alku`, `_perkaus`, `_mummo`, `_annostelu`, `_kiitos`, `_liian_kuuma`, `_laiha`, `_kiehuu`,
`_loppu`, `_paluu`, `_botti`.
`--scene=vaalihuone` (`tools/testit/vaalihuone.gd`): vaalihuoneen vahtimestari Vaalan kunnantalolla. Säännöt
(`oikeus()`: 7 äänioikeutettua 14:stä), kunnantalon ovi, vihje ja kyltti, lukossa maanantaina ja sunnuntaina klo 21,
aloitus sunnuntaina klo 10, rajaus (pöytä, leimauspaikka, uurna, kopit, ovi, jonon viimeinen paikka ja puheenjohtaja
ruudulla, pelaaja vähintään 90 px), lipun anto ja koppi, siisti ja suttuinen leima, vaalivirhe, valitus, jonosta
lähtenyt, loppu (11 oikein, arvosana hyvä), paluu (palkkio, kello +120, päiväraja, ensikerta), toinen kerta estetty,
keskeytys ilman palkkiota ja botin läpipeluu (14/14, kiitettävä, maine +2). Testi ohjaa `auto`-tilassa (`press`,
`skip_wait`, `press_end`). Kuvat `_ovi`, `_kyltti`, `_kyltti_b` (pelimaailma), `_alku`, `_tiski`, `_passi`,
`_vaara_passi`, `_ei_todistusta`, `_ennakko`, `_vaalivirhe`, `_kopissa`, `_leima`, `_leimattu`, `_jono`, `_loppu`,
`_paluu` ja lähikuvat (`set_cam`): `_lahi_poyta`, `_lahi_uurna`, `_lahi_kopit`, `_lahi_jono`, `_huone`, `_ylta`.
`--scene=vala` (`tools/testit/vala.gd`): valatilaisuus Hoikankankaan Lippukentällä. E-paikka, kyltti ja vihje, kiinni
klo 16 ja maanantaina, aloitus perjantaina klo 12:30, rivistö (14 sotilasta, pelaaja eturivissä), rajaus (pelaaja
vähintään 60 px; rivistö, komentaja, esilukija ja lippu ruudulla), ASENTO oikein, huojunta ilman korjausta (kallistus
näkyy, horjahdus), kunnianosoitus (katseen kulma, komentajan tervehdys), lakki kädessä valan ajan, korjaamalla pysyy pystyssä, nauru myöhässä ja pidätetty, vala (kuudestatoista vuorosta 14 oikein,
huuto esilukijan päälle kirjataan kerran), käännöksen ennakointi, väärä näppäin marssikomentoon, marssi, loppu ja
pisteet, paluu (ei rahaa, kello, päiväraja, ensikerta), toinen kerta estetty, keskeytys ja botin läpipeluu (100
pistettä, kiitettävä, maine +3). Testi ohjaa `auto`-tilassa (`press`, `set_axis`, `set_voice`). Kuvat `_paikka`,
`_kentta`, `_kyltti` (pelimaailma), `_alku`, `_asento`, `_huojuu`, `_nauru`, `_vala_esilukija`, `_vala_joukko`,
`_vala_vaarin`, `_valmistava`, `_marssi`, `_loppu`, `_paluu`, `_botti_puhe` ja lähikuvat kiinteällä kameralla
(`set_cam`): `_lahi_rivi`, `_lahi_lepo_takaa`, `_lahi_puhuja`, `_lahi_lippu`, `_lahi_katsomo`, `_lahi_huojuu`, `_ylta`.
`--scene=sulku` (`tools/testit/sulku.gd`): sulkuvahdin apulaisena Tervakanavalla. E-paikka ja vihje Kajaanin
TERVAKANAVA-kyltillä, kiinni illalla, aloitus iltapäivällä, alkutila (yläportti kiinni, alaportti auki, kammio alhaalla),
rajaus kummallakin portilla (pelaaja vähintään 55 px, portin lehti vähintään 100 px), kolme virhettä (yläluukku alaportin
ollessa auki, yläportti paineen alla, molemmat luukut auki), portti ei sulkeudu veneen päälle, kammion täyttö ja
tyhjennys, vene laskee veden mukana, toinen vene ylävirtaan, loppu, palkka (ansio), kello, päiväraja, toinen kerta
estetty, keskeytys ilman palkkaa, aikaraja (välttävä) ja botin läpipeluu (virheittä, kiitettävä). Testi juoksuttaa
hahmoa `set_move`:lla ja painaa `press`:llä. Kuvat `_kyltti` (pelimaailma), `_alku`, `_alku_ilman`, `_ylaportilla`,
`_paine`, `_alaportti_tyonto`, `_luukku_veivaus`, `_tayttyy`, `_vene_portissa`, `_vene_kammiossa`, `_lapivirtaus`,
`_laskee`, `_vene_ulos`, `_vene2_kammiossa`, `_vene2_ylhaalla`, `_vene2_ulos`, `_loppu`, `_paluu`, `_botti` ja lähikuvat
kiinteällä kameralla (`set_cam`): `_lahi_soutu`, `_lahi_soutu_ylta`, `_lahi_vene2`, `_lahi_vahti`, `_lahi_tyonto`,
`_lahi_tyonto_ylta`, `_lahi_vipu`, `_lahi_vipu_sivu`, `_lahi_kammio`.
`--scene=suvivirsi` (`tools/testit/suvivirsi.gd`): kevätjuhla ja Suvivirsi Vaalan kirkossa. Kirkon ovi Vaalan ovissa
ja sen vihje, lukossa maanantaina ja lauantai-iltana, aloitus lauantaiaamuna, rajaus (kuoro, kanttori, urut, virsitaulu
ja pelaaja ruudulla viivaston yläpuolella, lapsi vähintään 60 px, nuotti varsineen vähintään 40 px), väärä ja oikea
vihko, väärä ja oikea alkusävel, urkujen sovitus (koskettimisto kanttorin ranteiden alla), sävelmän rakenne (3 säkeistöä,
52 nuottia kussakin, 64 iskua, alkaa a:sta), alkusoittoa ei pisteytetä, oikealla tasolla laulettu nuotti ok ja väärällä
ohi, loppu, kello, ei palkkaa, päiväraja, toinen kerta estetty, keskeytys ja botin läpipeluu (vähintään 85 %,
kiitettävä). Kello siirretään `set_clock`:lla. Kuvat `_ovi`, `_nuotit`, `_vaara_vihko`, `_savel`, `_kuoro`, `_urut`,
`_urut_sivu`, `_urut_ylta`, `_sali`, `_ylta` (lähikuvat ilman käyttöliittymää), `_vaara_savel`, `_alkusoitto`, `_virsi`,
`_ohi`, `_loppu`, `_botti`.
`tscn tools/testit/minipelit_3d.tscn [--peli=tiski]`: 3D-lavastetut minipelit yksinään ilman pelimaailmaa. Kuva jokaisesta
vaiheesta, ja tarkistaa, että peli etenee. Ks. [minipelien-grafiikka.md](minipelien-grafiikka.md).
`scene mokkirakaleima [-- --osa=vaiheet|ohjaus|tulokset|mitat|paikka|video]`: räkäleima lavan pihalla (`rakaleima_game.gd`,
`tools/testit/leima_maailma.gd`). `vaiheet` kuvaa joka vaiheen ja ajaa läpimenotarkistuksen, `ohjaus` ajaa oikeat näppäimet ja
hiiren (hyvä kopio, harhautus, keskeytys), `tulokset` käy läpi lopputulokset (hyvä, liu'utus, liian märkä, kuiva kämmen, lyhyt, ohi,
peilikuva, kiinni, kuivunut muste), `mitat` vertaa käsien todellista paikkaa pyydettyyn ja hakee nivelrajoihin sopivat kulmat, `paikka`
kuvaa teinit ja mopot ilman peliä ja `video` (`--video`) kopioi leiman alusta loppuun. Osa `video` ei ota kuvia, joten `aja.sh`
tulostaa siitä `VIKA`, vaikka `testin_löydöt=0`.
`scene uintikisa [-- --osa=vaiheet|ohjaus|video|paikka|mitat]`: Oulujoen uintikilpailu lavan rannassa (`uinti_game.gd`).
`vaiheet` aloittaa kisan nuorten valikosta, kuvaa joka vaiheen ja ajaa läpimenotarkistuksen, `ohjaus` ajaa oikeat näppäimet
(varaslähtö, hyppy, vedot, hengitys, keskeytys), `video` (`--video`) antaa tekoälyn uida koko kisan, `paikka` kuvaa
ponkkarilaiturin ilman peliä ja `mitat` tulostaa uimarin nivelten korkeudet vedestä. Osat `ohjaus`, `video` ja `mitat` eivät
ota kuvia, joten `aja.sh` tulostaa niistä `VIKA`, vaikka `testin_löydöt=0`.
`tscn tools/testit/uinti_tasapaino.tscn`: 360 simuloitua uintikilpailua (muutama sekunti): tarkka uimari voittaa, tavallinen
voittaa osan, näppäinten hakkaaminen ja hengittämättä uiminen eivät riitä, ja ajat ovat uskottavia.
`tscn tools/testit/rantapallo_tasapaino.tscn`: rantajalkapallon 100 simuloitua ottelua (noin 10 s): voittojen osuus 40–80 %,
kesto 30–180 s ja jokainen ottelu päättyy.
`tscn tools/testit/rotko_tasapaino.tscn`: Hiidenportin kiipeilyseinän reitit ja 80 simuloitua nousua (muutama sekunti):
jokaisesta asennosta pääsee ylös, tarkka pelaaja ei putoile ja hutiloiva putoaa.
`tscn tools/testit/pajatso_kuvat.tscn [--osa=malli|vaiheet|viat|tilasto|hae]`: pajatso (`pajatso_game.gd`) ilman koko peliä. `malli` kuvaa
koneen, `vaiheet` pelaa kierroksen (syöttö, jännitys, lento, putki, voitto, vipu, kouru, vaihto) ja mittaa käden virheen
kohteesta, `viat` käy rajatapaukset (kolmas tilt ja isäntä, tyhjät putket, rahat loppu, lopetus, rahojen täsmääminen) ja
`tilasto` lyö 3000 kolikkoa eri voimilla (palautus ja jumit, `--voima= --hajonta= --n=`). `hae` etsii käsille otteen.
`scene pajatso`: sama peli Siitarissa, Dominossa ja Kympin paikassa (huutelijat, voitto, kolmas tilt, ulosheitto).
`tscn tools/testit/hedelma_kuvat.tscn [--osa=malli|vaiheet|viat|tilasto|otteet|hae|poiminta|koura|maksu]`: hedelmäpeli
(`hedelmapeli_game.gd`) ilman koko peliä. `malli` kuvaa koneen ja tarkistaa rajat, `vaiheet` pelaa kierroksen (panos, raha, pyöritys,
jännitys, lukitus, voitto, tuplaus, voitonmaksu, kahmaisu), `viat` käy rajatapaukset (rahojen täsmääminen, rahat loppu, lukituksen
säännöt, tuplaus, lopetus kesken) ja `tilasto` laskee palautuksen pelin omilla nauhoilla. `otteet` mittaa jokaisen otteen koko
hengitysliikkeen ajalta: olkapää liikkuu n. 3 cm ja `lapimenot.gd` työntää rintaan osuvaa kyynärvartta, joten yhden hetken mittaus
ei riitä. `hae`, `poiminta`, `koura` ja `maksu` etsivät käsille asennon. Kädet toistensa läpi: `kasi_mitat.gd` (myös pajatso).
Osat `tilasto`, `otteet`, `hae` ja `poiminta` eivät ota kuvia, joten `aja.sh` tulostaa niistä `VIKA`, vaikka `testin_löydöt=0`.
`tscn tools/testit/klaffi_kuvat.tscn [--osa=poyta|tavarat|vaiheet|kiinteat|reunat|hae|hieno|vartalo|ulottuvuus]`: klaffipöytä
(`klaffipoyta.gd`) ilman koko peliä. `poyta` ja `tavarat` kuvaavat mallit, `vaiheet` pelaa koko pelin ja kuvaa joka vaiheen,
`kiinteat` mittaa käsien läpimenot joka ruudussa, `reunat` sen, että kädet pysyvät levyjen reunoissa avatessa ja taittaessa, ja
loput hakevat käsille otteet ja hartioiden paikat.
`scene klaffipoyta [-- --osa=piha|tupa|vaala|kajaani|yo|syote|video]`: sama peli oikeassa maailmassa. `vaala` poimii salkun
Zabukin luukulta, `syote` ajaa oikeat näppäimet ja hiiren ja tarkistaa ahtaan paikan, `video` (`--video`) pelaa koko pelin.
Osat `kiinteat`, `reunat`, `syote` ja `video` eivät ota kuvia, joten `aja.sh` tulostaa niistä `VIKA`, vaikka `testin_löydöt=0`.
`scene sammuminen_peleissa --nopea [-- --sp=huussi|siitari|kajaani]`: kännissä sammuminen ja yön raja odottavat pelin loppuun myös peleissä,
jotka ovat huoneen lapsia (pitsahaaste, lottoarvonta, ATK-kurssi, filmin liimaus, huussi; V-995). Uusi huoneen peli: aseta huoneen `busy`
pelin ajaksi, niin `main.gd _minigame_open` tunnistaa sen.

`scene siitaripelit`: pajatso ja hedelmäpeli Siitarissa (vuoron kysyminen, voitto, tuplaus, kouru, rahojen täsmääminen).
`tscn tools/potti_taide.tscn`: piirtää koneen paneelin ja rullien symbolit (`assets/potti/`) voittotaulusta `hedelma_voitot.gd`.
`tscn tools/testit/vessa.tscn [-- --osa=mallit,pontto,huussi,asut]`: vessa ja huussi (`wc_game.gd`) ilman koko peliä.
`mallit` kuvaa pöntön ja huussin eri suunnista (huussi myös leikattuna), `pontto` ja `huussi` pelaavat ykkösen ja kakkosen
botilla pelin omalla kameralla ja kuvaavat joka vaiheen (tähtäys, ohi, hiipuva paine, ponnistus, liian kova, paperi,
pyyhintä, tuotokset kulhossa, veto tai kansi, tukos), ja `asut` käy asut läpi. Tarkistaa tuloksen (tarkkuus, lammikot,
ponnistukset, arkit, tukos), suihkun lähtöpaikan, jalat rinnakkain, peniksen kulhon sisällä istuessa, läpimenot
(`Asento.solids`), istuma-asennon ja sen, että oven takana oleva huutelee (`VESSA huuto` -rivit).
`scene vessakuvat`: sama peli oikeilla paikoillaan (mökin pesuhuone ja pihan huussi), kuvat `kuva_<paikka>_<tila>.png`.
`scene mokkivessa`: pöntön käyttö mökin sisällä käyttöliittymän kautta. `--video scene vessavideo -- --paikka=mokki|huussi`:
video, jossa ykkönen ja kakkonen pelataan peräkkäin.
`tscn tools/testit/suihku.tscn`: suihkupeli (`suihku_game.gd`) mökin sisätilassa ilman koko peliä, pelin omalla kameralla.
Kuvaa alun, suihkun alla ja sivussa, jokaisen kohdan hankauksen (`pesu_<kohta>`, parikohdista molemmat puolet), vaahdon,
huuhtelun, kuuman (höyry), kylmän, huutokuplan ja lopun sekä suurennokset hahmosta. Tarkistaa läpimenot (`Asento.solids`,
rivit `LAPIMENOT suihku`), ranteen etäisyyden IK-kohteesta (`KASI`-rivit) ja kulun: botti pesee kaiken, ja toisella kerralla
pallit unohtaen tulos on oikea ja Santtu muistuttaa palleista (`SUIHKU kulku`). Lisäksi alun kuvista ja ensimmäisestä
höyrystä tarkistetaan kaulan musta läiskä (`KAULA`-rivit, V-991), elossa olevat pisarat eivät saa olla kehon sisällä
(`PISARAT`) ja hankausäänen pitää soida saippuoidessa ja lakata hankauksen loputtua (`AANI`). Jokaisessa
hankausasennossa, harjan haussa koukulta ja tarttuessa tarkistetaan nivelrajaukset (`NIVEL`-rivit, yksikin on vika;
parikohdat lukitaan testissä ensin vasemmalle ja sitten oikealle, `testi_puoli`). Selkää pestessä harjan pitää olla kädessä,
harjasten kärjet iholla (`HARJA`: rako paistetusta verkosta −1,5…+1,0 cm) ja varsi irti päästä ja käsivarsista, ja jalkoja
pestessä harja on palannut koukkuun. Koukussa roikkuva harja ei saa osua hyllyyn, pulloihin eikä hanaan (`HARJA koukussa`),
eikä koukulla oleva käsi mihinkään (`LAPIMENOT suihku harjan haku`). Kuva `pesu_02_harjan_haku` otetaan peli pysäytettynä
käden ollessa koukulla, ja koukusta ja selästä otetaan lähikuvat muista suunnista (`harja_koukussa_*`, `harja_koukulla_*`,
`harja_selka_*`, lähikuvaikkunan kameralla). Osat `--osa=`: `kuvat` ja
`kulku` (oletus), `nuppi` (termostaatin säätö suihkun alla ja sivussa: käsi nupilla `Ote.tartu`-otteella, lähikuvaikkuna,
ote kolmesta muusta suunnasta `nuppi_*_ala|yla|paa.png`, läpimenot), `haku` (käsien kyynärpääsuunnat ja kohteen siirrot,
`HAKU_VAIN=<asento>` rajaa), `nuppihaku` (säädön kierto, askel, ote ja kyynärpää, rivit `NHAKU`; `NHAKU_SIVUSSA=1`
sivussa), `otehaku` (hankaavan kämmenen kierto ja kallistus pelin omilla ruuduilla: läpimenomuisti nollataan, asento
asettuu 1,3 s ja nivelrajaukset mitataan kahden sekunnin ajan, rivit `OTEHAKU`; `OTEHAKU_TAPA=siirto` hakee kämmenen sijaan
hankausliikkeen koon, kohteen siirron ja kyynärpään, myös ilman kämmenen asentoa eli animaation mukaan, `OTEHAKU_KASI=l|r`
rajaa käden, `HAKU_VAIN` asennon) ja `harjahaku` (harjan haku koukusta ja palautus pelin omilla ruuduilla harjan eri
kierroilla koukussa ja kyynärpään suunnilla, `HHAKU_VAIN=koukku` vain tämä; sitten selässä harjasten kallistus, varren suunta
ja kyynärpää neljänä Idle-hetkenä vedon ääripäissä; rivit `HHAKU`). `scene mokkisisalla` käynnistää pelin toimintopisteestä ja lopettaa sen.
`tscn tools/testit/ronttonen.tscn [-- --osa=keittio,uuni,peli,hiiri,huono]`: rönttösten leivonta (`ronttonen_game.gd`)
oikeassa mökin sisätilassa ilman koko peliä. `keittio` kuvaa tason ja uunin, `uuni` luukun sulkemisen ja avaamisen eri
kulmilla (käsi kahvalla: ranteen etäisyys otekohdasta), `peli` pelaa botilla koko erän ja kuvaa joka vaiheen pelin
kameralla sekä kädet sivuilta ja ylhäältä, `hiiri` syöttää oikeaa hiiren liikettä (kaulinta, repeämä, keskeytys) ja
`huono` tarkistaa, että huolimaton botti saa selvästi heikomman laadun. Tarkistaa läpimenot (`Asento.solids`), käden
osumisen IK-kohteeseen (yli 25 mm = vika), kuoren koon ruudulla ja palautuksen (kamera, luukku, hiiri). `NIVEL_LOKI=1`
tulostaa vaiheittain rajatut nivelet ja saman asennon kulmat ilman rajausta.
`scene ronttonen`: sama peli käyttöliittymän kautta mökin tasolta (vihje, [E], tulosviesti, palautus); `--video` kelpaa.
`tscn tools/testit/minipelit_pihatyot.tscn [--peli=halko,saha,ranni,ampiaiset]`: pihatöiden osumat, huti ja kiinni jäänyt kirves
ilman mökkiä; kuvista näkyvät lastut, puru, lehdet ja pesän palat (`mokkihommat` kuvaa vain alkutilanteet).
`tscn tools/testit/riemu.tscn`: juhlinnan tasot 1–3 (`riemu.gd`) seisovalla, istuvalla ja lapsella edestä, sivusta ja läheltä;
mittaa taputuksen kämmenten välin (−2…3 cm) ja paluun lepoasentoon. `RIEMU_KUVAT=<kansio>` toimii kaikissa kohtauksissa: kuva
jokaisesta juhlinnasta ja rivi `RIEMU rajaus` (pään paikka ruudulla, hahmon pituus kuvapisteinä).
`tscn tools/testit/kalat_kuvat.tscn`: saaliskalat (`kala3d.gd`) rivissä kyljestä, yläviistosta ja läheltä.
`--scene=vaanto`: kädenvääntö; voiton ja häviön kuvat `_vaanto_*`, `_paukku_*` (käsi pöytään) ja `_tulos_*`. Joka vaiheessa
  tarkistetaan läpimenot (`tools/testit/vaanto.gd`): kädet, varret ja vartalo eivät mene pöydän kannen, tuoppien, kulhon,
  oman vartalon eivätkä toistensa läpi (`VÄÄNTÖ <vaihe>: ei läpimenoja` tai `TESTI VIKA`).
  Väännön aikana tarkistetaan myös ote: kourat pari, sormenpäät toisen kämmenselällä (ei irti eikä sisällä) ja vasen nyrkki
  tapin ympärillä. Otteen malli ja kulmat: [minipelien-grafiikka.md](minipelien-grafiikka.md).
`--scene=kirjastoauto --nopea` (`tools/testit/kirjastoauto.gd`): kirjastoauto mökin pihatien päässä. Ohjelmallisella
piirrolla `--nopea` on tarpeen: ilman sitä ajo ei valmistu aikarajassa. Ei tule tiistaina, ei ennen
kauppa-autoa eikä illalla; keskiviikkona tulo (kuljettaja ratissa, ovi kiinni), pysäkki (ovi auki, Maire oven vieressä,
puhevihje), valikko ja autoon nousu, hyllypelin vaiheet (palautus, varaus ja ensimmäinen vihje, Hilja edessä ja "anteeksi",
väärä kirja ja seuraava vihje (toinen vihje voi tulla jo ajan mukaan), oikea kirja, oma laina, loppu), selän leveys vähintään
40 px, palkinnot, repun laina ja lukeminen kerran päivässä (rauhoittaa), toinen asiointi estetty, auton lähtö, aika loppuu, keskeytys ja botin läpipeluu. Kuvat
`_tulee`, `_kuski`, `_pysakki`, `_ovi`, `_edesta`, `_takaa`, `_valikko`, `_palautus`, `_leima`, `_varaus`, `_edessa`,
`_vaisti`, `_vaara`, `_kohdalla`, `_loytyi`, `_oma`, `_oma_valinta`, `_loppu`, `_lahtee`, `_aika_loppui`. Testi rakentaa
mökin itse (`mokki.ensure_built()`): ilman sitä kävelijä putoaa maan läpi.
`--scene=sotku` (`tools/testit/sotku.gd`): sotilaskotisisaren apuna. Sivuoven E-paikka maalla ja eri kohdassa kuin
munkkikahvien ovi, vihje, illalla kiinni, rajaus laskettuna (kuppi, vitriinin tuotteet, tarjotin, kassa, sisar, pelaaja ja
etumainen varusmies ruudulla, varusmies ei peitä tarjotinta, munkki noin 40 px), kaksi asiakasta käsin (vajaa kuppi ei lähde),
väärä tuote ja läikkyvä kuppi, botin vuoro ruuhkineen (palvellut, lähteneet, arvosana), ensikerta, rahat ennallaan, kello,
päiväraja tallessa, toinen vuoro estetty ja keskeytys. Kuvat `_sotku_paikka`, `_alku`, `_kaato` (kun ensimmäisessä tilauksessa on kahvi), `_tilaus`, `_vaarin`,
`_laikkyi`, `_ruuhka`, `_loppu`.
`--scene=muikku` (`tools/testit/muikku.gd`): Muikunverkot Vaalan satamassa. Aarne, vene ja ovi, vihje laiturilla, illalla
kiinni, kolme verkkoa vapaassa vedessä, ohjelmoitu soutaja verkoille, noston rajaus laskettuna (laidan kohta keskellä,
kala vähintään 40 px, pää ruudulla), sama käsi lipsauttaa, ohi vedetty muikku putoaa, irrotus laatikkoon, pohjaan
takertuminen (väkisin repeää, löysäys irrottaa), kaikki verkot, paluu laituriin, maksu, päiväraja ja tallennus. Kuvat
`_mu_aarne`, `_lahto`, `_poiju`, `_nosto`, `_muikku_laidalla`, `_pohjassa`, `_laatikko`, `_paluu`, `_lopussa`. Ilman ikkunaa aja `--kiintea`:
botti odottaa vetojen välissä 9 ruutua, ja yli 75 ruutua/s se on lyhyempi kuin vedon 0,12 s:n viive (verkko ei nouse).

## Santun ruohonleikkuri

`scripts/leikkuri_malli.gd`: 80-luvun bioleikkuri `muoto.gd`:llä (kuori, aallotetut huulet, moottori, säätötangot, pyörät, aisa).
`lawn.gd` siirtää sitä: `Malli.aisa` pitää kahvan pelaajan käsissä kuoren kallistuessa (alaputket kääntyvät pulteistaan ja yläosa
nivelestään), `Malli.vierita` pyörittää pyöriä ajetun matkan mukaan, ja `_tarina` tärisyttää runkoa moottorin käydessä. Pikkuosat
(kirjaimet, ruuvit, ritilä) piirretään alle 14 m:stä. Kuvat joka suunnasta ja rinteessä: `aja.sh tscn tools/testit/leikkuri_kuvat.tscn`;
kädet kahvassa oikealla nurmella: `aja.sh scene nurmi_kuvat`; vartalon läpimenot: `aja.sh tscn tools/testit/kanto_kuvat.tscn -- --vain=aisa`.

Pihan pinta, puoliksi leikattu nurmi, savusauna (savu räppänästä ja ovesta) ja savustin päivällä ja yöllä: `aja.sh scene pihapinta_kuvat --nopea`.

Nurmikko ja leikkuri ovat rinteessä näkyvän maaston pinnalla (`mokki.gd ground_h`), eivät mökin karkean korkeusmallin `h()` mukaan, joka
eroaa näkyvästä maasta paikoin 10 cm. Pihan hiekassa on nurmikon kohdalla aukko (`vaala.gd _build_mokki_yard`), ja nurmen reuna on epätasainen
(`lawn.gdshader reuna`). Tarkistus ilman kuvia: `aja.sh --headless scene nurmi_kuvat --vain=maa` (pohja, pyörät, kivet ja hiekka maasta).

## Santun työkalut ja työliikkeet pihalla

`scripts/pihatyokalut.gd`: kirves, kaarisaha, talikko, jakoavain, tikat, mato-onki, vesikiulu, kottikärryt, halot ja männyn pölkky
(`polkky`: istuimet, pilkkomispölkky ja pingispölkky; kaarna ja harmaantunut sahauspinta `tuohi.gdshader`, `Puupinta.vanha`). Verkot ovat välimuistissa.

`scripts/santtu_tyo.gd`: yksi työ kerrallaan (`tee(hahmo, laji, kohde)`, `paivita(vaihe, aika)`, `lopeta()`). Vaihe 0 on osuma (isku, naula,
upotus). Vartalo taipuu lantiosta, jalat pysyvät paikoillaan (IK), kädet tulevat varresta (`Ote.tartu`), ja kohde annetaan Santun omassa
avaruudessa. `santtu_puuhat.gd` valitsee paikat ja kohteet (`"kohde"` mökin kehyksessä). Pihalla lojuva sama työkalu on piilossa työn ajan
(`mokki.gd santtu_prop`, `_tyokalut`). `mokki.gd walk_y` tuntee laiturin, savusaunan terassin ja sen portaat.

Testit:
- `aja.sh tscn tools/testit/pihatyokalut_kuvat.tscn [-- --vain=kirves]`: mallit studiossa, kolmiot ja mitat.
- `aja.sh [--headless] tscn tools/testit/santtu_tyo_kuvat.tscn [-- --vain=kirves,saha]`: liikkeen vaiheet, käsien etäisyys varresta ja läpimenot.
- `aja.sh tscn tools/testit/polvi_kuvat.tscn`: polvistuja (`Fixing_Kneeling`): kengän, säären ja polven alin piste maahan nähden animaation eri
  kohdissa. Animaatio korjataan kerran kirjastoa koottaessa (`scripts/polviasento.gd`): lantio nousee, kunnes polvi on maan pinnalla.
- `aja.sh scene santtu_pihalla_kuvat [-- --vain=halko,saha,nurmi,polkyt,pelit]`: samat oikeilla paikoillaan pihalla (`nurmi` arpoo kitkentäpaikan rinteestä kahdeksan kertaa ja mittaa jalat maan pinnalta; koko ajo vie noin 10 min, `GODOT_AIKARAJA=1500`), istuinpölkyt läheltä ja pelaajan
  sahaus ja halkominen. Koko peli vie noin 4 Gt muistia: enintään kolme rinnakkain.

## Pontikkavehkeet ja Korpi-Kallen leiri

`scripts/pontikkavehkeet.gd`: maitotonkka (`tonkka(k, nokinen, taikina)`), keitin (kolmijalka, tonkka, kupariputki, vannesaavi kierukoineen
kannon päällä), `tulisija(aukko)`, mäskitynnyri ja mela, sokerisäkit (lappeellaan, olalla, avattu), havu, seiväs, laakakivi, suppilo ja Vilin
mopon `tarakkatonkka`. Verkot ovat välimuistissa. Säkin painokuva tehdään skriptillä `tools/sokerisakki_painatus.py` (`assets/mokki/sokerisakki.png`).

`scripts/korpikeittaja.gd`: leiri kootaan näistä. Osat, joiden pitää seistä maassa, lisätään `_maahan_kiinni`-funktiolla, ja `mokki.gd` kutsuu
`maahan(mokki)`, kun yhteinen maasto on valmis (maa vaihtelee leirissä 28 cm). Sama `maahan` toimii muillekin mökin lapsille, esim. kantokeikan
pinolle. Leirin ympyrässä (3,4 m) ei kasva metsää (`_forest_maa`). Kalle istuu pölkyllä ja ottaa kuksasta kulauksen 11 s välein, kun ei puhu.

Vili hämmentää mäskiä (`santtu_tyo.gd` laji `mela`, `rikos/vilin_pannu.gd _elama`), ja puhuessa mela jää tynnyriin ja hän kääntyy pelaajaan.
Kantokeikan kuormat ovat `scripts/kalle_kuorma.gd`:ssä: säkki olalla kämmen etupäätä vasten, tynnyri selässä köysiviilekkeissä. Viilekkeen reitti
lasketaan hahmon paistetusta pinnasta (kupera kuori), joten se kulkee pinnalla vaatteista riippumatta.

Testit:
- `aja.sh tscn tools/testit/pihatyokalut_kuvat.tscn -- --vain=pontikka` (tai mallien nimet pilkuilla): mallit studiossa.
- `aja.sh scene pontikka_kuvat [-- --vain=leiri,kalle,vili,pino]`: leiri paikallaan, osat maan pinnassa, Kallen istuminen ja kulaus, Vilin kädet
  melassa (raja 3 cm), läpimenot ja kantokeikan pino. Aja kahdessa osassa rinnakkain: `leiri,pino` ja `kalle,vili`.
- `aja.sh tscn tools/testit/kalle_kuormat.tscn`: kuormat seistessä ja kävellessä, kädet kuormassa kiinni (raja 2 cm) ja läpimenot.

## Yksinkertaisten mallien katselmus

Etsii esineet, jotka on tehty pelkistä laatikoista, lieriöistä ja palloista. Aja, kun haetaan parannettavaa tai kun uusia esineitä on tehty paljon:

1. `python3 tools/testit/palikat.py > lista.txt`: ehdokkaat koodista (skripti, funktio, rivi, perusmuotojen määrä). Raja `--osia=3`.
   `--osia=1` löytää myös yhden kappaleen esineet (istumapölkky). `--seka` listaa funktiot, joissa on sekä perusmuotoja että tarkkoja muotoja:
   ilman sitä yksikin hyvä osa piilottaa muut (näin Korpi-Kallen keitin jäi löytymättä).
2. `tools/testit/aja.sh tscn tools/testit/mallikatsaus.tscn -- --lista=/polku/lista.txt --osa=0/3`: rakentaa jokaisen yksinään, ottaa kuvan ja
   tulostaa rivin `KATSAUS nimi osia= kolmioita= koko=`. Osat 0/3, 1/3 ja 2/3 voi ajaa rinnakkain. `OHI` = ei rakennu ilman kohtaustaan
   (skriptivirheet niistä ovat odotettuja, joten `aja.sh` ilmoittaa VIKA). Jos ajo kaatuu, viimeinen `MALLI`-rivi kertoo syyllisen: poista se
   ja sitä edeltävät listasta ja jatka. Esineen nimen saa viidenneksi sanaksi.
   Kuvaan pääsevät myös funktiot, jotka palauttavat verkon (`Mesh`) tai sanakirjan, jossa on solmuja; maan korkeuden kysyvä parametri
   saa tasaisen maan.
3. Kokoa kuvat arkeiksi (`montage`) ja arvioi silmällä: osien määrä ei yksin kerro, onko malli huono (penkki on oikeastikin lautoja).
4. Kuvaa paikat pelissä läheltä. Haku lukee vain koodia: se ei näe leijuvaa esinettä, tyhjää kättä eikä puuta keskellä leiriä.
5. Tarkista epäily ennen kirjaamista: kromi peilaa taustan värin ja näyttää puuttuvan (golfmailan kaula), ja osa mallista voi tulla
   muualta (mökin tikkataulumännyn latvus metsästä).

Löydökset kirjataan `docs/avoimet-viat.md`:hen (V-929 alkaen, 2026-12-28).
