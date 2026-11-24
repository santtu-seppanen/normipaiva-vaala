# Pelin sisältö

> **Juonipaljastuksia.** Tämä opas kertoo pelin kaikki paikat, tehtävät, salasanat ja legendojen ratkaisut. Peli itse ei paljasta mitään etukäteen (päiväkirja näyttää vain sen, mistä on kuultu).

Kaikki, mitä Paapelin mökillä, Vaalassa ja Raahessa voi tehdä. Ohjaus: [ohjaus.md](ohjaus.md),
päivän tilat: [tilat.md](tilat.md), kehitys ja testit: [kehitys.md](kehitys.md).

## Mitä pelissä voi tehdä

- **Alku (normipaiva-vaala):** uusi peli alkaa Paapelin mökin kuistilta: Päivi ajoi pelaajan mökille asumaan
  (`main.gd ALKU_TEKSTI`, `_alku_mokki`). Testikohtaukset (`--scene=`, `--shot=`) alkavat kuten ennen.

- **Tarina "Paapeliin pääsee, kunhan…":** ohjaa naapurilta toiselle, mutta kaikki muu pysyy vapaana. Ensin
  kuutonen kotijemmoihin (eteinen, talli ja komposti yhteensä), sitten Pekka huikkaa pihalta ja antaa kolme tehtävää vapaassa järjestyksessä: 3 l sieniä
  Pekalle (Arto tietää paikat), 5 l puolukoita Artolle ja Sinikan takapihan nurmikko niin, ettei Päivi näe
  (jos näkee, Päivi suuttuu ja lähtee jahtiin, mutta leikkuuta voi jatkaa karkuun päästyä). Lopuksi Pekan
  autonavaimet ovat hukassa kodalla: Pekka kävi lintutornilla kaverin kyydillä niin kännissä, että ampui
  luvallisia ja luvattomia lintuja osumatta yhteenkään. Avaimet Pekalle, niin Pekan kyyti Paapeliin aukeaa.
  Tehtävät näkyvät repussa (R) sitä mukaa kuin niitä löytyy. Paapeliin ei pääse taksilla (taksi ajaa vain retkille ja
  Raahen baariin). Paapeli on välietappi: tarina jatkuu myöhemmin.

- **Koti sisältä:** etuovelta vasemmalla kaksi makuuhuonetta (kerrossänky ja parisänky), oikealla kylpyhuone
  (suihku, pönttö, peili) ja sauna, suoraan edessä tupakeittiö (kahvit, jääkaappi, telkkari, nokoset sohvalla),
  joka jatkuu vasemmalle nörtin huoneeseen (kolme näyttöä, raidi kesken). Tupakeittiöstä etuovea vastapäätä
  takaovi takapihalle. Päivä päättyy vasta, kun menee nukkumaan parisänkyyn.
  Kylän teillä on liikennettä: henkilöautoja ja pakettiautoja, maanteillä kovempaa kuin asuinkaduilla. Autot
  pysyvät pelaajan ympärillä, ajavat jonossa toistensa (ja Päivin) perässä ja jarruttavat pelaajalle, mutta
  pysähtymismatka on pitkä. Arto asuu heti kodin vasemmalla puolella ja Pekka Lehtikujan päässä.
  Leipähyllystä saa korvapuusteja ja lihapiirakoita evääksi: T syö ne (tai suklaan tai marjat ämpäristä) ja juo kannossa olevan kaljan.
- **Kaupan mummot:** K-Marketin edustan penkillä istuu kaksi permanenttipäistä mummoa, ja vieressä seisoo kolmas
  rollaattorinsa takana keppi kahvassa. Jos kurvaat pyörällä lujaa aivan vierestä tai soitat kelloa (Q), penkin
  mummot suuttuvat ja heittelevät kettukarkkeja: osuma heilauttaa pyörää tai horjauttaa. Maahan jääneet karkit voi
  poimia jalan (kunto +15). Rollaattorimummon eteen ei kannata mennä: hän nostaa kepin olan yli ja huitaisee.
  Ehdit perääntyä, kun keppi nousee. Osuma päähän on kuolema, ja Päivi motkottaa: "Älä kiusaa mummoja! Ne tappaa!"
  Testit `--scene=mummokeppi` ja `tools/testit/mummo_kuvat.tscn`.
- **Rasvanappi (vain aikuisille; piiloon asetuksella "K-18-sisältö pois", ks. docs/ohjaus.md):** aseman länsipuolella (noin 21 m) on rapistunut tavaramakasiini. Länsipäädyn takaovella palaa punainen
  lamppu häkissä: koputa (E), niin kurkistusluukku aukeaa ja portsari kysyy salasanan. Oikea on "Rasvanappi", ja
  väärästä luukku paukahtaa kiinni. Sisällä pelaajat (Pekka, Arto, Sinikka, Raimo ja Helena) esittäytyvät pyyhkeissään.
  Muista, kuka kiroilee, hyräilee, kikattaa, niiskuttaa tai huokailee, sillä pimeässä muut tunnistaa vain äänestä.
  Valojen sammuttua kontataan (WASD, Shift ripeästi mutta kolisten). Rasvanappi tökkää jotakuta takaapäin peppuun
  (E) ja huutaa nimen. Jos arvaus osuu, tökätty nuolee sormen ja on seuraava nappi. Jos ei, tökkääjä nuolee itse.
  Kun nappi on joku muu, se jahtaa pimeässä. V (kamera) vaihtaa omaan näkymään konttaajan silmistä: W/S konttaa
  eteen ja taakse, A/D kääntyy. Jos asetuksista on valittu hiiri ohjaa kulkusuuntaa (FPS-tyyli), hiiri lukitaan:
  sivuliike kääntää, pystyliike kallistaa katsetta, A/D konttaa sivuttain ja klikkaus tökkää. Valinta muistetaan seuraavaan kierrokseen ja lopussa palataan yleiskuvaan.
  Testit `--scene=rasvanappi` ja `tools/testit/rasvanappi_kuvat.tscn`.
- **Päivin kauppalista:** aamulla ruudun laidassa on Päivin heippalappu (kauppalista ja Päivin omin sanoin
  kirjoittamat muistutukset; mökillä lapun kirjoittaa Santtu). Pelin tiedot, kuten jemmojen tilanne ja varoitukset,
  tulevat ruudun viesteinä. Kauppalistan neljä tuotetta on kirjoitettu kukin omanvärisellä kynällä ("vihreä tamponi,
  punainen maito..."), mutta lappu näkyy vain hetken, ja repun kauppalistassa on pelkät tuotteet. Kaupan oikealla seinällä on Päivin hylly, jossa jokaisesta tuotteesta
  on viisi väriä: Q vaihtaa väriä, E ottaa, vaihtaa tai palauttaa. Päivin ostokset maksetaan Päivin rahoilla.
  Kotona Päivi tarkistaa ostokset: kaikki oikein = kaljarauha (Päivi ei etsi jemmoja seuraavana aamuna), muuten
  motkotus jokaisesta virheestä.
- **Laavu Antinsuonkankaalla:** sytytä nuotio, paista makkara ja avaa kalja, jos pääset laavun
  valtaajien (vittumainen akka tai teinijengi) ohi. Tästä tulee "LEGENDAARINEN NORMIPÄIVÄ". Laavu oikean
  Tarpion laavun valokuvien mukaan: haalistuneet hirret nurkkasalvoksineen, "TARPION LAAVU" -kyltti etupalkissa,
  teräksinen tulirengas ja kääntyvä grilliritilä, halkopenkit sivuilla ja lautapenkki edessä, pölkyt ja hirsinen
  puuvaja lankkuovineen. Testi `--scene=tarpio`.
- **Metsän antimet:** poimi puolukoita, mustikoita, kantarelleja ja herkkutatteja. Naapurin Arto
  (lähekkö puolukkaan?) merkitsee paikat karttaan ja ostaa marjat, ja Pekka (14 kyyhkyä!) ostaa sienet.
  Marjoja poimitaan kyykkyyn (A) ja ylös (D) vuorotellen tasaiseen tahtiin: räpellys ja väärä nappi pudottavat
  marjoja, ja pitkä kyykkiminen käy selkään (kunto): ähinä tihenee, ja lopulta pitää pitää tauko. W/S lopettaa poiminnan.
- **Kaljajemma:** kotiinpaluun saalis piilotetaan itse jemmaan (jalan E), joka säilyy pelikerrasta toiseen.
  Kotiovi ei aukea kaljat tai kanisteri kädessä. Jos jemma kasvaa isoksi, Päivi saattaa löytää sen...
- **Taksi Raahen baariin:** K-Marketin taksitolpalla odottaa taksi (4 € meno-paluu, 10 min suuntaansa, jalan E) Kapteenin Kulmaan
  ja Kellariin (Kirkkokatu 32, Kirkkokadun ja kävelykadun kulma). Ylhäällä Kulmassa merihenkinen pubi
  (ruori, pelastusrengas, laivataulu Raahen purjelaivojen ajoilta, kuva Pekkatorin Brahen patsaasta) ja
  kesäterassi kävelykadulla: tiskiltä tuoppi, kossu tai kaffet, ikkunapöydässä vanha kapteeni muistelee
  retarien aikoja, ja terästehtaan porukka yövuoron jälkeen: Tero haastaa kädenvääntöön (häviäjä tarjoaa
  kierroksen). Illan pubivisassa kolme kysymystä Raahesta (kaikki oikein: visajuoma talon piikkiin).
  Portaat alas Kellariin (ent. Kajuutta): karaoke "Ruukin valot". Puhe on raahelaista (räknätä, skooli, kööki,
  retari, seeli). Ulko-ovelta taksi kotiin: Päivi odottaa, eikä seuraavana aamuna tule rahaa kauppaan.
  Pyörä jää kaupan pihaan.
- **Retket (retkirunko):** taksikuski vie Raahen lisäksi muihinkin kohteisiin (taksivalikko generoidaan rekisteristä
  `scripts/retket.gd`: nimi, lähtöpaikka, matkan kesto, meno-paluu-hinta ja kohtaus). Kohde on oma taskukohtaus (`retki_*.gd`), jossa
  kävellään kuten Raahen baarissa. Ovelta (taksille) E vie takaisin **lähtöpaikkaan** samaan paikkaan, josta lähdettiin: päivä ei vaihdu,
  paluumatka on jo maksettu ja kello siirtyy matkan keston verran sekä menossa että tullessa. Yöllä sammutaan kuten muuallakin
  (herätys kotona). Uusi kohde = yksi rivi rekisteriin ja yksi tiedosto; Vaalan aseman matkavalikko (`lahto: "vaala_asema"`)
  generoidaan samasta rekisteristä, kun ensimmäinen Vaalan kohde tulee.
- **Matkaopas (B):** taksikuskilta saa kerran pehmeäkantisen taskuoppaan (taksivalikon valinta "Onko sulla mitään esitettä näistä
  retkipaikoista?"; tallentuu ensikertana `matkaopas`, näkyy repussa). Opas on aukeama (`scripts/matkaopas.gd`): kansilehti ja
  sisällys (käydyt rastitettu, klikkaus vie sivulle), sitten sivu jokaisesta rekisterin kohteesta. Nimi, lähtöpaikka, kesto ja
  meno-paluuhinta näkyvät heti, samat luvut kuin taksivalikossa. Kuvaus (rekisterin `opas`, puuttuessa `sub`) näkyy vasta, kun
  kohteessa on käyty (`retki_<id>`) tai siitä on kuultu (rekisterin `kuultu`-ehto: taksikuskin legendat Hanhikivi, Pakkahuone,
  peruskivi ja Manamansalo); muuten "???". Käydyllä sivulla on KÄYTY-kumileima. Kuvaukset eivät paljasta legendojen ratkaisuja.
  "→ taksitolppa kartalle" asettaa kompassin taksitolpalle. Selaus A/D, nuolet, rulla ja sivunkulmat; peli on tauolla, Esc tai B sulkee.
- **Teeriniemen kalalampi (retki):** taksilla 16 € (meno-paluu, 25 min suuntaansa) Teeriniemen leirintäalueelle: tukkimökin tiskiltä
  ostetaan kalalupa (8 €, kerran, tallentuu; hintaan kuuluu vuokraonki ja 8 matoa, jotka eivät kuluta omia matoja). Ilman lupaa lammella
  ei onkea. Istutetussa lammessa (kalat kiertävät näkyvissä) onkiminen on pelin onkimekaniikka (`shore_fish_game.gd`, tila `stocked`):
  istutettu kala syö nopeasti (tärppi 1-3 s), ei roskaa eikä parvirenkaita (toisin kuin soutuveneessä). Saalis on kirjolohi
  (vaaleanharmaa, punertava kylkiraita, mustat pilkut) tai harvinaisempi ja väkevämpi taimen (ruskea, punaiset pilkut vaaleissa
  renkaissa), ja se menee reppuun kuten muukin saalis. Testi `--scene=kalalampi`.
- **Väinö karkuteillä:** joskus Pekan koira Väinö karkaa ("VÄINÖ PERKELE!"). Se nuuhkii ja pakenee: juoksijan
  ja pyöräilijän se kuulee kaukaa, joten nuuhkivan Väinön viereen hiivitään kävellen ja se otetaan kiinni E:llä.
  Grillimakkara houkuttelee sen luo. Palautuksesta Pekka antaa vitosen ja kaljan.
- **Vieras koira:** metsänreunassa kuljeskelee tumma vieras koira, joka murisee ja puree liian lähelle tulevaa.
  Purtu jalka ontuu, pyöräily on raskasta ja kunto palautuu hitaasti. Haava hoidetaan kotikonstein: Pekka sitoo
  sen ja kaataa päälle koskenkorvaa (kalja tai 3 €), tai Päivi kotona laittaa laastarin ja motkottaa. Hoitamaton
  haava paranee yön aikana.
- **Pontikka:** jossain metsässä Pannu-Sulo keittää pontikkaa. Paikka ei näy kartalla, mutta kodan tarinoista
  saattaa kuulla vihjeen. Sulo myy päivässä yhden kanisterin (20 €), joka vastaa kotijemmassa 24 kaljaa.
- **Reppu:** 4 × 4 taskua (`inventory.gd`, 16); tavarat, eväät, lääkkeet, huumeet (myös jatketut annokset), klaffipöytä ja lääkelaukku ovat samassa ruudukossa. Klikkaus ottaa annoksen, T-valikko toimii ennallaan.
- **Legenda: Kuninkaan tapuli (#126):** oikea tausta (Visit Raahe): kellotapuli on vuodelta 1783 ja "sanotaan" Kustaa III:n
  suunnittelemaksi (varmistamaton; OSM antaa 1786). Legenda keksitty ja pelissä totta: kuninkaan sinetöity piirustus
  muurattiin rakenteisiin, minkä vuoksi tapuli säästyi kirkon palossa. Kello kumahtaa yöllä, koska kylän teinit pitävät
  tapulissa bileitä. Ketju: suntio kertoo -> yöllä kello kumahtaa (22–4, ei ennen kuin legenda on kuultu) -> tapulin juurella
  teinit pakenevat ja pudottavat avaimen kopion (tai suntio antaa avaimen, kun kirkon palon legenda #125 on selvitetty) ->
  Pirtin rakennusasiakirja "G. R." tai droonin ilmakuva räystään kruunusta -> lyijykotelo ylimmän palkin kolosta.
  Valinta: Pirtin oppaalle (70 €, maine +12, loppu "Kuninkaan tapuli", Arton ja Pekan repliikit vaihtuvat) tai takaisin
  koloon suntion luona (maine +4, avain pysyvästi): tapuli on silloin jemma (24 kaljaa) ja kello varoittaa, kun poliisi
  on liikkeellä. Teinien bileiden jatkuminen tai loppuminen ei ole mukana. Testi `--scene=kuninkaantapuli` (headless).
- **Pieneläintuhkaamo Lemmikki Enkelit (#148):** kylän länsiosassa (OSM office=company) lämminhenkinen, rauhallinen paikka
  (pastellikyltti enkelinsiipineen, piippu, valkoinen aita). Rakennuksen edessä muistolehto: sorapolku, penkki, kynttilälyhdyt
  ja lemmikkien nimikyltit (Misu, Rekku, Nalle). Penkillä E: stressi laskee kerran päivässä (20 min), kaljaa ei avata. Iltaisin
  (16–19) portilla käy Pekka "vaan katsomassa": ensin kömpelö vitsi piipusta (luuli yleiseksi saunaksi), sitten lämmin hetki
  vanhan Väinön pelosta. Sivutehtävä (jalkapallopojat, vain jos pojat ovat kentällä): pojat kertovat pikkuveljen hamsteri Pörrön
  kuolleen, ja pelaaja maalaa lehtoon muistokyltin pienellä minipelillä (muistokyltti_game.gd: kirjaimet P, Ö, R, R, Ö
  näppäimillä, sydän, käpälä ja lauta tolppaan; ei aikapainetta). Valmistuttua Pörrön kyltti näkyy lehdossa, pojat eivät heitä
  enää koskaan kiviä ("Setä on ihan ok") ja maine +5. Sävy on kunnioittava: ei vitsejä kuolleista lemmikeistä. Testi
  `--scene=lemmikkienkelit`.
- **Legenda: Hanhikiven rajakivi (#250 P4, tarkistettava):** Pyhäjoen Hanhikivi, Koskipuisto ja Hourunkosken kosket ovat
  oikeita paikkoja; rajakiviteoria ("kivi oli ennen rajamerkki ja joku siirsi sen") on epävarma ja esitetään vain huhuna
  ("sanotaan", "kuulemma"), kukaan ei tiedä kuka. Ketju: taksikuski kertoo (valinta "Mikä se Hanhikivi oikein on?") ->
  vihje 1: Kapteenin Kulman kapteeni Raahessa -> vihje 2: Koskipuiston opaskyltti Pyhäjoella (retki taksilla 20 €, 35 min,
  `retki_hanhikivi.gd`: puisto, kosket, kivi ja laatta, kalastaja, penkki) -> kiveä tutkimalla, kun molemmat vihjeet on kuultu,
  loppu "Hanhikiven rajakivi" (maine +3, ei rahaa, kerran). Näkyy päiväkirjassa. Tila `hanhikivi_legenda.gd`. Testi `--scene=hanhikivi`.
- **Legenda: Pakkahuoneen veistos (#250 P5, tarkistettava):** Raahen Pakkahuone on museona, sanotaan Suomen vanhin paikallismuseo,
  ja siellä on 1600-luvun uskonnollisia veistoksia (esitetään "sanotaan"-muodossa). Kadonnut veistos on keksitty. Ketju: taksikuski kertoo
  (valinta "Mikä se Pakkahuone oikein on?") -> veistos katoaa jalustaltaan museossa (retki taksilla 12 €, 20 min, `retki_pakkahuone.gd`) ->
  kuraattori ja vierailijakirja vihjeinä -> kellarin luukku, kun molemmat on kuultu: veistos löytyy ja palaa jalustalle, loppu
  "Pakkahuoneen veistos" (maine +3, ei rahaa, kerran). Näkyy päiväkirjassa. Tila `pakkahuone_legenda.gd`. Testi `--scene=pakkahuone`.
- **Legenda: Manamansalon muistokirkko (#250 P7, tarkistettava):** Oulujärven suurin saari Vaalassa; sen sanotaan olleen metsästäjien hautausmaasaari ja
  Kainuun ensimmäisen kirkon sanotaan rakennetun sinne 1559. Nimen "kuolemansaari" tulkinta on epävarma, ja peli esittää sen vain taksikuskin ja oppaan
  tulkintana. Ketju: taksikuski kertoo (valinta "Mikä se Manamansalon kuolemansaari oikein on?") -> vihje 1: opas kirkon edessä (retki taksilla 30 €, 60 min,
  `retki_manamansalo.gd`: muistokirkko, hautausmaa, laituri) -> vihje 2: hautausmaan infotaulu -> kirkon kivijalka mäellä: legendan loppu, kynttilä
  syttyy, maine +3 (ei rahaa). Näkyy päiväkirjassa. Tila `manamansalo_legenda.gd`. Testi `--scene=manamansalo`.
- **Retki: Wanha Raahe, kävelykierros (#250 P8, tarkistettava):** taksilla Raahen vanhaan puutalokaupunkiin (valinta "Raahen Wanhaan kaupunkiin", 12 €, 20 min,
  `retki_wanharaahe.gd`). Viisi pysähdystä järjestyksessä: Brahen patsas Pekkatorilla (sanotaan 1888, Raahen perustaja 1649), vanhat ovet, kauppiaan kaksikerroksinen talo,
  rantakuja ja katulyhty sekä punamullattu makasiini. Pysähdyspaikalla E ottaa valokuvan, jos hahmo katsoo kohdetta kohti (sama kulma- ja etäisyystarkistus kuin
  dronen kuvissa, `PHOTO_RANGE`/`PHOTO_CONE`); väärä järjestys tai suunta ei ota kuvaa. Ovien kuva tulee reppuun ja viedään kotiin Päiville (kerran, mielihyvä +8);
  kaikki viisi kuvaa: maine +2. Näkyy päiväkirjassa. Patsas ja talot ovat tyylitelty, ei tarkka kopio esikuvasta. Tila `wanharaahe_legenda.gd`. Testi `--scene=wanharaahe`.
- **Retki: Paltaniemen kuvakirkko, piilokuvaetsintä (#250 P9, tarkistettava):** taksilla Kajaanin Paltaniemen kuvakirkkoon (valinta "Paltaniemen kuvakirkkoon", 28 €, 55 min,
  `retki_paltaniemi.gd`). Kirkon sisällä on penkkirivit, alttari, saarnastuoli ja takaseinällä kolme maalausta; suntio kertoo kirkosta (sanotaan: seinät maalattu 1700-luvulla).
  Maalauksille E avaa minipelin `kuvakirkko_game.gd`: taivas ja maa, arkki ja puutarha -maalauksissa on kuusi piilokuvaa (tähti, kala, kissa, lintu, avain, etana). Hiirellä
  (suurennuslasi) klikataan löydetty, alareunan lokerikko ja laskuri n/6 näyttävät tilan, huti värähdyttää ja 20 s ilman löytöä kimaltaa lähin. Löydöt säilyvät käyntien välillä
  (Esc kesken); kaikki kuusi: maine +2 (kerran). Näkyy päiväkirjassa. Kirkon 3D-seinämaalaukset piirretään samalla koodilla kuin minipeli (SubViewport-tekstuuri, `painting_viewport`); suntion kupla on maailmassa vasemmalla (ei maalauksen päällä). Maalaukset ovat tyyliteltyjä, eivät kopioita kirkon maalauksista. Tila `kuvakirkko_legenda.gd`. Testi `--scene=kuvakirkko`.
- **Retki: Raahen satama, Vanha herra ja sukellus (#250 P11, tarkistettava):** taksilla Raahen satamaan (valinta "Raahen satamaan", 12 €, 20 min, `retki_vanhaherra.gd`).
  Kruununmakasiinin vitriinissä on "Vanha herra" (kuparikypärä, kangaspuku, lyijykengät; sanotaan maailman vanhimmaksi säilyneeksi sukelluspuvuksi, tarkistettava museon kuvasta).
  Laiturilla pumppaaja (kädet pumpun vivussa) ja sukeltaja kuparikypärässä puhekuplineen. Pumpusta alkaa minipeli `sukellus_game.gd`: A ja D vuorotellen pumppaavat ilmaa
  (tahdissa bonus, sama näppäin kahdesti ei anna), ilmamittari tyhjenee pohjalla; E/Väli kaivaa. Pohjalla on saapas, ämpäri, pullo ja ankkuri, ja kapteenin taskukello puuarkun alla.
  Löytyessä mielihyvä +6 ja maine +1 (kerran, `vanhaherra_legenda.gd`); Esc keskeyttää, uusi yritys käy aina. Näkyy päiväkirjassa pumppaajan kanssa puhumisen jälkeen. Testi `--scene=vanhaherra`.
- **Retki: Kuhmon karhukätkö (#250 P12, tarkistettava):** taksilla Kuhmoon (valinta "Kuhmon karhukätköön", 45 €, 90 min, `retki_kuhmo.gd`). Puinen kätkö, penkki, infokyltti ja opas puhekuplineen
  (paikka ja aikataulut "sanotaan"). Ikkunasta alkaa minipeli `karhu_game.gd`: hämärä niitty, odotus, karhu kävelee tai nousee pystyyn; etsin hiirellä, kuva klikkauksella/Välilyönnillä,
  kuusi ruutua. Karhu keskellä, iso ja pystyssä = paras kuva. Humala (`tilat` humala) heiluttaa etsintä. Hyvä kuva (60+/100): mielihyvä +6 ja maine +1 kerran (`karhut_legenda.gd`),
  paras tulos tallentuu. Näkyy päiväkirjassa oppaan puheen jälkeen. Testi `--scene=karhut`.
- **Retki: Sotkamon Hiidenportti (#250 P13, tarkistettava):** taksilla Sotkamoon (valinta "Sotkamon Hiidenporttiin", 38 €, 70 min, `retki_hiidenportti.gd`). Kalliorotko (kerroksittain porrastetut, vaaleahuuliset kalliot halkeamineen ja sammalineen, puro pohjalla, havupuita reunalla; esikuva Porttijoen rotko), lepolavat, infokyltti ja
  retkeilijä puhekuplineen (tiedot "sanotaan"). Seinältä alkaa minipeli `rotko_game.gd`: klikkaa ote käden ulottuvilta, ote ja roikkuminen kuluttavat voimia, lepolavalla ne palautuvat;
  punertava ote murtuu, humala lisää lipsumista. Putoaminen palauttaa viimeiselle lavalle. Ylälavalle päästyä mielihyvä +6 ja maine +1 kerran (`hiidenportti_legenda.gd`).
  Näkyy päiväkirjassa kyltin lukemisen jälkeen. Testi `--scene=hiidenportti`.
- **Retki: Pyhäkosken voimalaitoskylä (#250 P16, tarkistettava):** taksilla Oulujoen varteen (valinta "Pyhäkosken voimalaitoskylään", 24 €, 45 min, `retki_pyhakoski.gd`). Voimalaitos,
  punainen kioski, tanssipaikan portaat, rivitalot ja vahtimestari puhekuplineen (kyltit fontti 60-72). Kolme tarinaa: vahtimestari (voimalaitos), kioski ja portaat; kaikki "sanotaan"-muodossa,
  hiljainen sävy, ei minipeliä. Kun kaikki kolme on kuultu: mielihyvä +4 ja maine +1 kerran (`pyhakoski_legenda.gd`). Näkyy päiväkirjassa ensimmäisen tarinan jälkeen. Testi `--scene=pyhakoski`.
- **Retki: Kajaanin linna ja Messenius (#250 P17-P18, tarkistettava):** taksilla Kajaaniin (valinta "Kajaanin linnan raunioille", 30 €, 60 min, `retki_kajaani.gd`). Joen saaren harmaakiviset rauniot, tervavene laiturissa ja Messeniuksen muistotaulu
  (kyltit fontti 60-72), tervamies puhekuplineen. Kolme asiaa: rauniot, tervavene (kohtaus: vene lipuu joen poikki ja tervamies kertoo) ja Messeniuksen vankeus (1616-1636, sanotaan); kaikki "sanotaan"-muodossa, ei minipeliä.
  Kun kaikki kolme on koettu: mielihyvä +5 ja maine +1 kerran (`messenius_legenda.gd`). Näkyy päiväkirjassa ensimmäisen jälkeen. Testi `--scene=kajaani`.
- **Retki: Kalajoen Hiekkasärkät, rantajalkapallo (#250 P19, tarkistettava):** taksilla Kalajoelle (valinta "Kalajoen Hiekkasärkille", 42 €, 80 min, `retki_kalajoki.gd`). Ranta, meri, dyynit, kenttä maaleineen, Hiekkasärkät-kyltti ja turnauksen järjestäjä puhekuplineen (kyltit fontti 60-72).
  Kentällä E käynnistää minipelin `rantapallo_game.gd`: sivukuvan rantajalkapallo (A/D liike, W hyppy, Väli potku), kone vastustajana, ensin kolmeen maaliin; pallo pomppii hiekasta ja rimasta, maalit verkolla.
  Juhannusaattona (perjantai, `_juhannus()`) voitto on turnausvoitto: mielihyvä +6 ja maine +1 kerran (`kalajoki_legenda.gd`), ja kentälle ilmestyvät koivut ja siimalippu. Muina päivinä saa harjoitella ilman palkkiota. Turnauksen koko ja tiedot "sanotaan"-muodossa, tarkistettava. Testi `--scene=kalajoki`.
- **Retki: Raatteen Portti, Suomussalmi (#250 P20, tarkistettava):** taksilla itään (valinta "Raatteen Portille", 30 €, 100 min, `retki_raate.gd`). Kunnioittava tarinaetappi talvisodan muistopaikalle: ei minipeliä eikä vitsejä. Kivipylväsportti Raatteentien päällä, muistokivi soihtuineen ja vanha vierailija puhekuplineen (kyltit fontti 60-72).
  Kolme kohtaa (vierailija/tie, portti, muistokivi), kaikki "sanotaan"-muodossa; aukioloa tai museota ei esitetä varmana. Kun kaikki on käyty: mielihyvä +3 ja maine +1 kerran (`raate_legenda.gd`). Näkyy päiväkirjassa ensimmäisen kohdan jälkeen. Testi `--scene=raate`.
- **Valentin Vaala -elokuvapäivät (#250 P14, ohjelma ja päivät tarkistettava):** Vaalan Veturitalli (punatiilinen vaja OSM:n "Vanhan veturitallin" paikalla radan ja Satamantien välisellä aukiolla, etuseinä lähimmälle tielle päin, kyltti "VAALAN VETURITALLI") on auki esityksiin kolmena viimeisenä päivänä 28 päivän jaksossa (päivät 26-28) klo 13-17; muulloin ovella kerrotaan syy. Ovella banderolli. E ovella: mykkäelokuvan tyylinen sepiaesitys (ohjelma yleinen, ei väitettyjä elokuvanimiä) ja 78-levyn iskelmä (`iskelmat.gd`); kello +40 min, stressi -0,1, mielihyvä +4. Esc poistuu kesken. Hotelli Siitarin ulko-ovi on samassa päädyssä kuin baarin ulko-ovi (ulkona +ax, sisänäkymässä +X, z 3,4; hotellin sisätilat peilattu `siitari_interior.gd _hp`). Tiedostot `vaala.gd _build_veturitalli`, `vaala_esitys.gd`. Testi `--scene=valentinvaala`.
- **Etelän erämaa:** Viitajärven laavu kartan lounaiskulmassa: tulitikuilla nuotio, makkara ja kalja tuovat
  onnellisen lopun "Erämaan laavu" (18 loppua), ja Viitajärvessä voi uida. Kaitasaaren kärjestä auringonlasku
  tekojärvellä (19–23), luonnonsuojelualueen kyltit (maastopyöräily paheksutaan) ja metson soidin aamuisin (8–10),
  Puntarimäeltä maisema.
- **Oravajärven uimaranta:** hiekkaranta, laituri, pukukoppi (uusi kaljajemma penkin alla), rantagrilli, penkki,
  huussi ja rantakyltti. Uinti kuten Salmisessa, ja joka päivä pohjasta voi löytyä jotain (aurinkolasit, vanha
  Nokia, kultasormus Sinikalle 20 €:lla). Aamuisin mummot, iltapäivisin perheet: kalja penkillä perheiden edessä
  maksaa mainetta. Aamuisin (8–10) Sinikka käy uimassa pienissä punaisissa lappubikineissä: hänen näkemisensä piristää kerran
  päivässä (moraali, vireys, stressi), rannalla voi jutella ja antaa sormuksen, mutta jos jäät tuijottamaan mummojen
  nähden, Päivi kuulee siitä aamulla. Iltapäivisin (12–17) Sinikka ottaa samalla rannalla aurinkoa selällään
  pyyhkeellä (aurinkolasit silmillä; lähestyessä lasit nousevat otsalle ja hän kääntää päänsä). Juttelu avaa
  kaksimielisiä repliikkejä (`ranta_flirtti.gd`, eivät toistu samalla kerralla) ja kolme vastausta: rasvan levitys
  (flirtti), vitsi tai torjunta. Vastaus nostaa moraalia, vireyttä tai stressiä kerran päivässä. Jos flirttaat perheiden
  nähden (15 m), perhe kertoo siitä Päiville noin joka toisella kerralla (arpa kerran päivässä), ja Päivi ottaa asian
  puheeksi aamulla. Pihalla Sinikkaa ei iltapäivällä näy. Testi `--scene=sinikkaranta`.
  Kun Sinikka on poissa, hänen ulko-ovessaan on teipattu käsinkirjoitettu lappu (aamulla uinti, iltapäivällä
  aurinko, kaksimielisesti ja päivän mukaan vaihtuen). E lukee lapun; ensimmäinen luku merkitsee Sinikan sydämen
  paperikartalle Oravajärven rannalle (M). Kuistin portaalla on pajukori: kun mustikkatehtävä on auki, E koriin jättää
  ämpäristä 2 l mustikoita (tehtävä sulkeutuu). Kun Sinikka on käynyt kotona ja olet ollut poissa kuistilta (yli 20 m),
  korin vieressä odottaa vadilla mustikkapiirakka; E ottaa sen (sama palkka kuin puheluovutuksessa, kerran
  päivässä). Kun korissa on marjoja tai piirakka odottaa, Sinikalta ei voi pyytää uutta tehtävää (`sinikan_kuisti.gd`).
  Testi `--scene=sinikanlappu`.
- **Reppu (I tai Tab):** sama nahkakantinen kierrevihko kuin Normipäiväkirja (`mg_draw.gd notebook`: kansi, viivapaperi,
  marginaali, kierrerenkaat, tahrat, otsikkokyltti, välilehti ja käsiala). Oikealla sivulla on **9 taskua** 3 x 3 -ruudukossa:
  tavarat, kaljat, ostokset, sienet, kalat, saaliit ja eväät (T, klikkaus syö tai juo) pikselikuvakkeina ja pinoina. Täyden repun
  viimeisessä taskussa näkyy "+N"-lappu, ja sen selitys kertoo, mitä repun pohjalla on; hiiren alla olevan tavaran nimi ja kuvaus
  kirjoitetaan ruudukon alle. Vasemmalla sivulla ovat rahat, päivän tilanne, kauppalista, jemmat ja tehtävät käsin kirjoitettuina
  sekä polaroid pelaajan omasta 3D-hahmosta, joka kääntyy katsomaan hiirtä. Päänäkymän HUD:ssa näkyvät enää aika ja alusta (sekä varoitus, jos kotijemma on
  vaarassa).
- **Vaatekaapit ja asut:** pelaaja on vaaleahiuksinen ja pukinpartainen, ja hänellä on kello, rannekoru ja tatuointi
  vasemmassa olkavarressa. Oletuksena tuulipuku, Karhu-lippis ja peililasiset pilottilasit. Kodin makuuhuoneen
  vaatekaapista vaihdetaan repaleiseen verkkopaitaan, ruskeisiin henkseleihin ja tummiin työhousuihin (rispaantuneet
  repeämät, vyö, nokiset tahrat iholla ja tuprukka vaalea tukka, viitteenä Uuno kyntämässä; `character.gdshader` net_shirt, grime), Paapelin makuuhuoneen kaapista työhousuihin, flanelliin ja Karjala-lippikseen. Kodin
  kaapista saa myös Stetson-cowboyhatun lippiksen tilalle (ruskea huopa, keskiura, kaareva lieri, nauha ja hopeinen
  koristelaatta); se pysyy päässä asusta riippumatta, kunnes lippis vaihdetaan takaisin. Kirppikseltä ostettu
  hiihtohaalari tulee kodin kaappiin neljänneksi asuksi. Pentin kiertueen jälkeen aamulla kassissa on Pentin nahkaliivi
  lapun kanssa ("Pidä tää. Sää oot nyt kiertuemiehiä."), ja se tulee kodin kaappiin asuksi **Nahkaliivi ja farkut**:
  avonainen ruskea nahkaliivi paljaan karvaisen rinnan päällä, farkut mustalla vyöllä ja cowboybootsit, kuten Pentillä
  mutta ilman viiksiä ja ketjua (`looks.gd OUTFITS`, main.gd has_liivi). Kaikki asut rinnakkain:
  `tools/testit/aja.sh tscn tools/testit/pelaaja_asut.tscn`. Ensimmäisestä kaupasta ostetusta kutosesta (K-Market,
  Vaalan K-Market tai kauppa-auto, ei juoksukaljoista) jää Karhu-kutosen pahvikoppa, ja pää pujotetaan heti sen sivun
  aukosta: koppa seisoo pystyssä päässä, edessä kansi pullonkaulojen rei'illä, sivuilla tuima karhu kyljellään
  päälaki eteenpäin ja takana pohja. Alareuna sovitetaan pään muotoon (ylimäärä pullistuu eteen ja taakse). Painatus on oma
  piirros (`tools/karhu_koppa.gd` -> `assets/karhu_koppa.png`). Koppa vaihdetaan kodin kaapilla, ja Päivi
  ihmettelee sitä kotiovella. Asu ja hattu vaihtuvat
  kaikkiin pelaajan malleihin paikallaan (pyörä, kävely, mopo, sisätilat) ja säilyvät tallennuksessa. Vaatteet
  piirretään varjostimessa pikseleinä (`shaders/character.gdshader`), asusteet ovat muutama pieni mesh luissa
  (`looks.gd`, testit `--scene=asut`, `--scene=vaatekaappi`, `--scene=stetson`, `--scene=haalari` ja `--scene=koppa`).
  Aikuisilla hahmoilla on nännit: nännipiha ja oikeasti pinnasta kohoava nuppi (tiheä pintapala vartalon verkon päällä,
  `character.gd _nipple_patch`). Naisella ne ovat rinnan etupinnan keskellä, miehellä rintalihaksen alareunassa, ja
  nännipiha pysyy pyöreänä rinnan muotoilusta huolimatta. Näkyvät paljaalla rinnalla (sauna, bikinit ilman yläosaa,
  verkkopaidan silmukat, avoin liivi), ja kohouma erottuu myös ohuen ja tiukan kankaan läpi (bikinit, tuubitoppi;
  `nipple_cloth`). Lapsilla ja nuorilla niitä ei ole (pituus alle 1,5 m tai lookin `nipples: false`).
### Kota, sahaus ja halonhakkuu

- **Haapajärven tekoaltaan kota** (sijainti OpenStreetMapista) on n. 2 km laavulta etelään Kotapolkua pitkin.
  Sahaa tukki pölkyiksi pokasahalla ja halko pölkyt kirveellä (jalan, E), sytytä tuli kotaan ja kuuntele
  vakiovieraiden Raimon ja Veikon tarinoita (12 kpl, kuullut tallentuvat). Kota on täynnä kieltokylttejä.
  Vieressä lintutorni: kävele portaat ylös ja katsele lintuja tekojärvellä.
- **Sahaus** on FPS-minipeli: tähtää tukkiin ja merkkaa katkaisukohta (pölkyn mitta näkyy, pukin välistä ei
  sahata), sitten sahaa hiiren eteen-taakse-liikkeellä. Kädet ja tuulenpuuskat kallistavat sahaa: pidä se suorassa
  hiiren sivuliikkeellä, muuten saha kiilaa. Liian kiivas riuhtominen saa sahan hyppäämään uralta. Raimo ja
  Veikko arvioivat mitan ja suoruuden.
- **Halonhakkuu** on FPS-minipeli: nosta pölkky läjästä, käännä se oikein päin ja aseta keskelle halkaisupölliä.
  Pölkky pysyy pystyssä vain tasainen pää alaspäin (toinen pää on vino ja runko pyöreä): väärin päin tai
  reunalle asetettu pölkky pyörähtää pois. Sitten tähtää kirveellä hiirellä ja iske. Kädet huojuvat ja
  tuulenpuuskat heittävät tähtäystä. Keskelle osunut isku halkaisee pölkyn neljäksi haloksi, vähän sivuun
  osunut jää kiinni ja reunaan osunut lennättää pölkyn pölliltä. Raimo ja Veikko tulevat ulos kommentoimaan.
- Kartan reunalla hahmo kommentoi, miksi pidemmälle ei kannata lähteä.

### Mökin esikuva

- **Mökki** on mallinnettu oikean Airbnb-vuokramökin ("The warmth of a smoke sauna and cottage life",
  Neittävä) valokuvien mukaan. Se on erillinen alue, jonne pääsee naapurin Pekan kyydillä tai kaupan taksilla.

## Maiseman täyttö: talot (K1–K8)

Vaalan nimettömät OSM-rakennukset saavat oman mallin (`scripts/rakennukset.gd`), jonka tyypin, värit ja mitat
valitsee `scripts/taytto.gd` pohjasta. Täyttö on vain Vaalassa (`vaala.gd`), ei Raahessa:
Wanha Raahe -retken talot ovat ennallaan. Keltainen Raahen puutalo (K5) esiintyy silti pienenä osuutena kummassakin kylässä.

- **K1** rintamamiestalo (1½ krs, avoräystäät) | **K2** matala omakotitalo (70-80-luku, osa tasakattoisia, peiterima- tai tiilenvärinen)
  | **K3** aitta, myös rantamökki (suurennettu) | **K4** lato | **K5** Raahen vanha puutalo (aita, kun tietä on)
  | **K6** rivitalo (asuntomoduuli toistuu, oma ovi ja katos asuntoa kohden) | **K7** kerrostalo (2-3 krs, parvekkeet, liikevariantti)
  | **K8** halli: kone, teollisuus, liike tai suoja (neljä varianttia).
- **Tyypitys** (`Taytto.classify`, ensimmäinen osuva sääntö): OSM-tyyppi (`t`), pohjan pinta-ala, kerrosluku (`lv`), pellon ja tien
  läheisyys. Pieni pohja (alle 45 m²) on K3, pellolla K4; ladot ja varastot K4 tai K8 koon mukaan; apartments ja usean kerroksen
  isot pohjat K7; terrace/semidetached tai pitkä kapea iso pohja K6; iso teollisuus- ja liikepohja K8; muut isot asuinpohjat jaetaan.
- **Jako:** pohja, joka on 260 m² tai isompi eikä sovi K6-K8:aan, jaetaan enintään 3 taloon pitkää akselia pitkin (väli vähintään
  5 m, talo vähintään 9 m). Jaetuissa taloissa on pieni heitto kulmassa ja paikassa, ja vierekkäisillä eri tyyppi tai väri.
- **Sokkeli:** rinteessä K8:n rungon alla korkeusero saa olla enintään 1,5 m (`FILL_DROP_MAX`): halli lyhennetään, ja jos ei vielä
  riitä, ylärinteen puoli uppoaa maahan.

## Pullonkorkit (#290)

- Jokaisesta juodusta kaljasta jää korkki (`korkit.gd`, `main.gd _korkki`). Merkit ovat parodioita: Kontio, Lapin Kuuma ja
  Koffi (kalja) sekä Jaffis, Kolaa ja Pantteri-limu (limu). Tasot: tavallinen, kesäkorkki (n. 1/15) ja virhepainos
  (n. 1/150). Ensimmäinen korkki aloittaa kansion, ja uusi harvinainen kerrotaan. Päiväkirjan tehtävä "Korkkikansio"
  (kansiossa X / 18, tuplia). Tallennus `[korkit]`. Testi `scene korkit` (kuva kansiosta).
- **Korkkikansio:** päiväkirjan Korkit-välilehti (5): vasemmalla kaljat, oikealla limut, merkin rivillä tavallinen,
  kesäkorkki (aurinkorengas) ja virhepainos (logo ylösalaisin, väärä väri). Puuttuva: katkoviiva ja vihje. Täysi
  merkki palkitaan kerran (moraali, maine +2, tähti).
- **Limukorkit ja muut lähteet:** pullonkeräyksestä (Vaala) jää talteen 1–3 korkkia, kaljoja ja limuja. Kirppiksellä
  Veksin korkkilaatikosta saa satunnaisen korkin 0,10 €:lla (kun kansio on aloitettu). Pelissä ei juoda limua, joten
  limukorkit tulevat näistä.
- **Korkki-Raimo** (kirppiksen salissa, keltainen paita): vaihtaa kaksi tuplaa puuttuvaan korkkiin (ei virhepainoksia),
  ostaa tupla-virhepainoksen 15 €:lla (kansion korkkeja ei koskaan viedä) ja kertoo kultaisen MM-korkin legendan
  (`mmkorkki_legenda`). Testi `scene korkit` (vaihto, kuva Raimosta).
- **Legenda: kultainen MM-korkki (1995):** Korkki-Raimo kertoo juhlaerästä. Pekalta kysytään ("Joitko sää
  kultakorkkisen kaljan?"): hän heitti korkin saunan jälkeen talonsa päädyn kivikkoon (`neighbor_yards.pekka[3]`).
  Siellä [E] nostaa korkin kerran: maine +3, kansion kansilehteen kultainen korkki. Raimo ostaa sen 200 €:lla, jos
  haluaa. Päiväkirjassa "Kultainen MM-korkki" (karttalinkki Pekan pihaan, kun Pekka on kertonut).
- **Korkkiläpsy** (`korkki_game.gd`): pelataan pelimaailmassa 3D:nä Vaalan lavan pihalla teinien vieressä illalla
  18–23 kerran päivässä (kansio aloitettu, 3 tuplaa). Pino oikeita 3D-korkkeja (rihlattu kylki, kannessa kansion logo
  tekstuurina, nurjalla puolella tiiviste), vastassa teini Jere kyykyssä ja pelaajan oma hahmo pinon vieressä
  (Looks-hahmot), tinanappi-lyöjä. Kamera rajataan laskemalla (pino alakolmannekseen, Jeren pää yläosaan). Tähtäys A/D
  tai hiiri, voima ajoituksella; kääntyneet korkit lentävät pyörien lyöjän eteen, liian kova lyönti lennättää ne
  maahan. Ruudun päällä voimamittari, tilanne ja näppäinhatut asetusten näppäimistä. Testi `scene korkit` (Vaala ladataan,
  kuvat tähtäyksestä ja lyönnistä).
- **Juhannuskorkit** (ennen kesäkorkki) arpoutuvat vain juhannuksena (`_juhannus()`); muulloin arpa antaa tavallisen.
- **Voittokorkki:** joka 25. kaljakorkin alla lukee "VOITIT PULLON", ja kassalla se vaihdetaan: kalja +1.
- **Kiiltävät korkit maastosta:** uimarannan penkin vierestä, Antinsuon laavulta ja Viitajärven laavulta "[E] Jokin
  kiiltää maassa", kerran päivässä paikkaa kohden.
- **Korkki-Raimo** on kirppiksellä vain lauantaisin. **Kansio kotijemmaan:** Korkit-välilehden linkki piilottaa kansion,
  jolloin Päivi ei näe sitä. **MM-korkin lappu:** kun legenda on kuultu, korkkilaatikon pohjalta löytyy Raimon lappu
  ("KYSY PEKALTA"). Ensimmäinen kampanjakorkki voi olla "UUSI YRITYS".
- **Päivi ja kansio:** kotiin tullessa kerran päivässä, jos kansiossa on kuusi tai enemmän kaljakorkkia, Päivi laskee ne
  ääneen ("Montako kaljaa tässä kansiossa on, häh?"); moraali laskee kaljakorkkien suhteessa limukorkkeihin.
  kultainen MM-korkki.

## Normipäiväkirja: tarina, tehtävät, onnelliset loput ja legendaariset hetket (O)

- **Jemmat**-välilehti: kaikki löydetyt jemmapaikat täyttöpalkkeineen (kaljat / tila), kotijemma tavoitteeseen
  nähden tölkkiriveinä, ulkojemmat ja yhteensä sekä riskit: Päivi voi löytää liian täyden
  kotijemman, ja teinit voivat pölliä ulkojemmasta. Reppu (I) näyttää myös tyhjät löydetyt jemmat. Testi `--scene=jemmat`.
- **Päiväkirja (O)** ei paljasta mitään etukäteen: luku näkyy, kun siihen päästään, vaihe, kun siitä on kuultu, ja
  sivutehtävä, kun siitä on kerrottu. Uusista vihjeistä tulee ilmoitus "Päiväkirjaan tuli uutta".
- Päiväkirjan Loput-välilehdellä onnelliset loput vasemmalla (X / 10, kerrat yhteensä; matalat kortit tiiviinä riveinä) ja legendaariset hetket oikealla
  (X / 16, tähtirivi), löytämättömät ???. Testi `--scene=paivakirja`.

## Jalan vai pyörällä?

- **Vain jalan:** kauppaan meno, marjojen ja sienten poiminta, laavun toiminnot, kaupat naapureiden kanssa
  ja kotiin meno. Nouse pyörän selästä F:llä.
- **Pyörä** on asfaltilla nopea, mutta metsässä ja pellolla pääset jalan nopeammin.
- **Lukitsematon pyörä:** jos jätät sen pitkäksi aikaa kauas (ei kotipihaan), teini voi pölliä sen. Varas ajaa
  pyörällä oikeasti teitä ja polkuja pitkin: ensin kohti sinua ja 100 m:n päästä sinne tänne enintään 100 m:n
  päässä, kunnes hylkää pyörän (sieltä sen voi taas pölliä). Kartta (M) näyttää pyörän koko ajan; kun ehdit
  pyörän viereen, teini hyppää selästä ja juoksee karkuun.
- **Kunto:** juoksu ja pyörän spurtti (Shift) kuluttavat kuntoa. Tyhjänä pitää kävellä tai polkea rauhassa,
  kunnes kunto palautuu. Spurtin alussa saattaa päästä miehekäs pieru.

## Päivät, turvapaikat ja välianimaatiot

- Peli jatkuu päivästä toiseen. Kun jäät kiinni, tulee **WASTED** ja Päivin motkotus, ja uusi päivä alkaa
  lähimmästä turvapaikasta: kotoa, laavulta (kun olet vallannut sen) tai Viitajärven laavulta (kun olet saanut
  erämaan laavun lopun).
- **Kantoraja:** jalan jaksaa kantaa 12 kaljaa, pyörän kyytiin mahtuu 6. Liian täysin käsin ei pääse pyörän
  selkään, ja kalja kädessä ei pääse kauppaan (kauppias kieltää).
- **Turvapaikat Päiviltä:** Kiilinlammen grillikatos, Viitajärven laavu ja länsilaidan rauniot. Niihin Päivi ei tule
  Hyundailla perään. Testi `--scene=turvapaikat`.
- Esc avaa valikon: asetukset (grafiikan laatu, koko näyttö, V-Sync, renderöintiskaala, FOV, FPS-näyttö,
  leijuvat opasteet eli paikkojen ja hahmojen nimet (oletuksena pois), äänenvoimakkuudet, hiiren herkkyys, käänteinen Y, kameran automaattikeskitys), ohjaimet ja tekijät.
