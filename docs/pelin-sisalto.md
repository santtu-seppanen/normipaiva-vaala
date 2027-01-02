# Pelin sisältö

> **Juonipaljastuksia.** Tämä opas kertoo pelin paikat, tehtävät ja legendojen ratkaisut. Peli itse ei paljasta mitään etukäteen (päiväkirja näyttää vain sen, mistä on kuultu).

Normipäivä Vaalassa: Paapelin mökki Neittävällä, Vaalan keskusta ja taksiretket muualle. Ohjaus: [ohjaus.md](ohjaus.md),
päivän tilat: [tilat.md](tilat.md), kehitys ja testit: [kehitys.md](kehitys.md).

Raha on markkoja (mk), koska peli sijoittuu 90-luvulle. Luvut ovat euroajan tasolla (tuoppi 4,50 mk, kahvi 1 mk);
maailman kyltit (lounas 35 mk, mustikat 15 mk/l) ovat oikean 90-luvun tasolla (V-282).

## Pelin kulku

- **Alkuvideo:** vain pelin aloituksesta: päävalikon "Uusi peli" tai ilman tallennusta "Aloita peli" lataa pelin
  alkuvideon aikana. Käynnistys avaa aina ensin päävalikon, myös ensimmäisellä kerralla. Selaimessa videota ei voi ohittaa, koska peli
  latautuu sen alla (`scripts/alkuvideo.gd`):
  videoksi tallennettu 3D-välianimaatio alkutilanteesta (`scripts/alkukohtaus.gd`, video
  `assets/video/alkuvideo.ogv`): "Olipa kerran..." kesällä 1996 alkuperäisen Normipäivän kodilla, sankari tekee pelin
  nörtin huoneessa, vaimo tunnistaa itsensä pelistä, kassi lentää etuovelta pihalle, puhelinkoppi ja Santtu, taksi
  Neittävälle, Paapelin piha, nimiruutu. Video alkaa, kun pelaaja ja mopomatka on luotu (latausruutu n. 1,5 s); Vaala
  rakennetaan videon aikana taustasäikeessä (`vaala.gd build_stepwise`), ja pääsäiettä jumittavat vaiheet (Vaalan liitos
  puuhun, mökki, sisätilat, tarinat, pyörä) ajetaan vasta, kun video on päättynyt nimiruutuun tai ohitettu, joten video ei
  tökki. Videon aikana latausta ei näytetä; jos video on loppunut tai ohitettu ennen latauksen valmistumista, videon
  viimeinen ruutu jää näkyviin ja 0,6 s:n kuluttua oikeaan alakulmaan tulee hillitty "Ladataan..." ja ohut palkki
  (latauksen loppuosa vie noin 3 s). Ikkunan sulkeminen latauksen aikana odottaa kesken olevan taustavaiheen
  (enintään muutama sekunti) eikä tallenna. Latauksen jälkeen interact, Esc, välilyönti, hiiri tai
  kosketus ohittaa videon (ennen latausta ohitus hyppää nimiruutuun). Tallennuksen lataus ja päivän aloitus alusta
  näyttävät tavallisen latausruudun. Tarina: [tarinarunko.md](tarinarunko.md).
- **Alku:** uusi peli alkaa illalla klo 19 (`main.gd ALKU_KELLO`) pihatien päästä mökin takaa, katse pihalle
  (`alku_suunta`), alkutekstinä "Ilta Paapelissa. Taksi kaarsi takaisin soratielle, ja kassi jäi jalkoihin. Pihan puolelta
  kuuluu Santun ääni." Myös "Aloita päivä alusta" päivänä 1 ensimmäisen illan aikana alkaa klo 19. Jatko tallennuksesta on
  kuin tauolta: peli jatkuu tallennetusta paikasta ja tilanteesta, alkuteksti vain uudessa pelissä (`main.gd ALKU_TEKSTI`,
  `_alku_mokki`, `_apply_saved_bike`; [ohjaus.md](ohjaus.md) "Tallennus"). Testikohtaukset (`--scene=`, `--shot=`) alkavat
  mökiltä aamusta ilman ensimmäistä iltaa (paitsi `tallennus_jatko`; lippu `--alku-ilta`, ks. [kehitys.md](kehitys.md)).
- **Ensimmäinen ilta (prologi, `scripts/arki.gd`):** lyhyt ohjattu alku kolmessa tahdissa. Ohjaus on vain HUD:n
  tavoiterivi ja tutkan oranssi "!"-merkki: mikään ei lukitu eikä ajastu, ja kaiken voi ohittaa. Prologi päättyy aina
  ensimmäiseen yöhön (kerrossänky tai sammuminen mökillä), ja silloin tarinaan tulee lippu `yo_1` (`arki.yo_nukuttu`).
  Jos pelaaja ohitti ensimmäisen puheen, yö asettaa myös sen liput (`ilta_auki`, `ilta_esitelty`): luvun 1 rivit
  näkyvät päiväkirjassa, ja kanto-kalja ja kuistin ilta aukeavat.
  1. **Puhu Santulle:** Santtu nousee kannolta ja kävelee kerran vastaan takapihalle pihatien varteen
     (`VASTAAN_LOCAL`, näkyy alun paikasta) ja huikkaa "No sieltähän se tulla tupsahtaa! Tuu tänne, ei täällä purra."
     (kupla; ruutuviesti "Santtu: ..." vain, jos kupla ei näy ruudulla, `main.gd santtu_huikkaa`, sama kannolle
     kehotuksessa, lappujutussa ja klo 12 paluussa; Santun juttelu ja hommakommentit odottavat huikkauksen yli, etteivät
     ne korvaa sitä kesken). Ensimmäinen puhe (puheikkuna) kertoo illan: halot nuotiolle, iltakahvit tuvan keittimellä ja
     ylempi punkka tuvan kerrossängystä (liput `ilta_auki` ja `ilta_esitelty`). Prologissa Santun valinnoissa ei ole
     "Mitä kuuluu?" -juttuja eikä harmaita valintoja.
  2. **Illan askareet** (vapaa järjestys, HUD:ssa yksi kerrallaan: "Tavoite: Kanna halot nuotiolle", sitten "Keitä iltakahvit ja vie Santulle"): halot pinosta nuotioon (tai saunan
     pesään; ensikerta `arki_halko` kirjataan latoessa) ja iltakahvit: tuvan keitin, kuppi käteen ulos mennessä ("Iltakahvit!
     Vie kuppi Santulle kannolle.") ja Santun valikosta "Anna kahvit" ("Ahh. Musta ja kuuma, niinku pittää.", lippu
     `ilta_kahvi`). Merkit: halkopino tai nuotio (halot sylissä) ja tuvan ovi tai Santtu (kuppi kädessä). Kun molemmat
     on tehty, Santtu kehottaa vieraan kannolle (kalja kannolla on vapaaehtoinen palkinto), ja 6 s istumisen jälkeen kertoo
     lähtevänsä aamulla asioille ja jättävänsä lapun.
  3. **Nukkumaan:** HUD "Tavoite: Mene nukkumaan (kerrossänky tuvassa)" ja merkki tuvan ovella, kun askareet on tehty tai
     kello on 22. Klo 22 ruutuviesti mökillä mainitsee kerrossängyn.
  HUD: tavoiterivit ovat kellon alla; rivistön (tavoite ja "Kädessä") kohdalle osuva ruutuviesti siirtyy
  rivistön oikealle puolelle, ja puhekuplat väistävät kelloa, rivistöä, oikean yläkulman tilapalkkeja ja ruutuviestiä
  (`bubble.gd hud_rects`). Tutkassa tavoitemerkit piirretään muiden merkkien päälle valkoisella reunalla.
  Prologin aikana kauppa-auto ei tule (kannon, nälän ja savustimen vihjeet sanovat "huomenna"), sivutehtävien ideaviestit odottavat jonossa (`arki.idea_jono`) heippalappuun asti
  ja tulevat sitten yksi kerrallaan noin 20 s välein, Santun puuhastelu on pois ja avaimia ei voi varastaa ensimmäisenä
  yönä (Santtu valvoo). Santun valinta "Mitäs nyt tehtäis?" (näytös 1, mökillä) kertoo vaiheen mukaan, mitä seuraavaksi;
  heippapäivänä "Kato lappua. Savusauna ennen kaikkea.", kunnes sauna on korjattu. Myöhemmin neuvo on ensimmäinen näistä:
  tarinavihje, luvun avoin pakollinen työ (`arki.tarina_neuvo`, `arki_repliikit.gd MITAS_VAIHE`: Kaisuan työt ja tynnyrisauna;
  perään "Ja lapun hommat kans.", jos lista on kesken), listan ensimmäinen tekemätön homma, lisähomma tai "Tee mitä huvittaa."
  Tarinavihje merkitään kuulluksi vain, kun se myös sanotaan (`arki.mitas_vihje`).
  Santun muistutukset (`main.gd _santtu_huuto`) koskevat vain sitä osaa hommasta, joka on vielä tekemättä: "Tiskit odottaa!" loppuu,
  kun tiskit on tiskattu, eikä palavasta savusaunasta huudeta. Huuto kuuluu 60 m päähän (`HUUTO_M`). Iltajuttu tulee vasta klo 18
  jälkeen poudalla ja paljujuttu vain, kun palju lämpiää.
- **Aamu 2: heippalappu:** ensimmäisenä hommapäivänä aamun lappu on Santun heippalappu (25 s): "Heippa! Lähin aamusta
  Vaalaan asioille. Tuun puolilta päivin. Tänään aletaan rakentaan:", ruskealla kynällä savusaunan korjaus (kiuaskivet
  rannan kivikasasta, kiuas, lauteet, terva, räppänä, ovi; saa jatkaa huomenna) ja helppo homma (saunapuut, nurmi, kahvi tai
  palju), "Jos ehit:" enintään kaksi tekemätöntä koukkua (soutuvene ja savustin, marjapaikat, kauppa-auto, tervahauta,
  Korpi-Kalle) ja "Ku tuun, kahon mitä on tehty." Lapun saa luettua uudelleen repusta ("Santun lappu", koko päivän).
  Lapun ollessa ruudulla kellon alla olevat HUD-rivit siirtyvät lapun oikealle puolelle.
  Santtu on Vaalassa klo 12 asti (`arki.santtu_poissa`): ei näy pihalla, ei katso eikä kommentoi hommia, pihapelit häntä vastaan
  odottavat (tikkaa voi silti treenata yksin), ja hermot eivät kiristy mistään (myös paljun tulva, rikotut astiat ja läikkyminen: `santun_hommat.gd
  poissa_fn`; HUD "Tavoite: Santun pihahommat 0 / 2"). Kahvihomman kuppia ei keitetä tyhjälle kannolle
  ("Santtu on Vaalassa klo 12 asti: keitä hänen kuppinsa, kun hän on kotona.", ei kahvimerkkiä), tervahaudan terva menee
  Santun tynnyriin lapun hinnalla, avainvihje käskee kysymään Santulta, ja ennen klo 12 nukutunkin yön hommat Santtu arvostelee palattuaan (päivä lasketaan luvun 1 hommapäiviin).
  Jos kaikki hommat tehdään poissaolon aikana, Santtu maksaa palkkion palatessaan (`arki.palkkio`, viimeistään aamulla).
  Poissaolon aikana tehdyistä lisähommista ("Lisähomma tehty: X! Santtu maksaa, kun tulee Vaalasta klo 12.") palkka
  tulee samoin palatessa tai aamulla (`hommat.lisa_kertyma`, main.gd `_paluu_maksut`, sama viesti kuin
  palkkiolla). Kahvia ei tarjota lisähommaksi Santun ollessa Vaalassa (sama keittimen viesti kuin listan kahvissa).
  Klo 12 hän kävelee pihatien päästä kannolle ("No niin, Vaalasta tultiin. Kahotaas, mitä täällä on saatu aikaan."),
  jos pelaaja on pihalla puolen tunnin sisällä; muuten hän on kannolla ja huikkaa saman, kun pelaaja tulee pihalle.
  Paluu kirjataan joka ruutu missä tahansa (`arki.paluu_tick` `_process`issa), joten poissaolo ei ala uudestaan yöllä.
  Hermot alkavat klo 12. Hommapäivinä
  tutkassa on ruskeat "H"-merkit tekemättömien hommien aloituspaikoissa (saunakorjauksessa ensin rannan kivikasa).
  Mökin pihalla jalan tutka lähentyy (säde 60 m, muualla ja mopolla 220 m; `minimap.gd PIHA_RANGE`), jotta pihan merkit
  erottuvat toisistaan.
  Hommia on päivässä 2, 3 ja sitten 4 (`santun_hommat.gd HOMMIA_N`), ja kesken jäänyt saunakorjaus jatkuu seuraavana
  päivänä (`sauna_edistys`, tallennetaan).
- **Mopo Santulla (näytös I, #160):** alussa mopo seisoo pihassa, mutta avaimet ovat Santulla ("Mopo on mun. Ansaitse se.").
  Vaala, taksiretket ja juna ovat kiinni. Santtu antaa avaimet, kun Arki, Kaisua ja Tynnyrisauna on tehty; luottamusta ei vaadita (tynnyrisaunan ensilöylyjen
  jälkeen pihalla: "Nyt sää oot valmis.", muuten jutellessa). Avaimet voi myös
  varastaa kuistin naulasta yöllä (22–05, ei ensimmäisenä yönä): Vaala aukeaa heti, mutta luottamus putoaa 20, kuumuus nousee 10 ja Santtu muistaa
  sen kolmena päivänä. Avainten jälkeen ilmoitus "NÄYTÖS II VAALA" ja päiväkirjaan uusi luku. Häätö vie yöksi Kaisuan latoon, ja sammuminen ja WASTED
  herättävät mökin kuistilta. Ks. [tarinarunko.md](tarinarunko.md) "Tila pelissä".
- **Luku 1 Arki (#161):** ensimmäinen ilta (yllä) on luvun alku: Santulle puhuminen, ohjeet, iltakahvit, halot nuotiolle,
  kalja vieraan kannolla ja yö mökillä ovat päiväkirjan vaiheita (vieraan kanto Santun
  vieressä, molemmat kasvot pihan nuotiolle, E istuu ja avaa kaljan, E nousee; ilman omaa kaljaa kannon lähellä oleva Santtu ojentaa ensimmäisen, muuten vihje neuvoo kauppa-autoon). Hommia kolme päivää, joista kaksi vähintään 3 tähteä. Ensimmäisissä
  savusaunan löylyissä Santtu kysyy, mitä tapahtui. Kun ensimmäisen oman ruoan (itse savustettu kala tai savustimen
  makkara) syö illalla (18–04) mökillä, välikohtaus kuistin penkillä Santun kanssa. Ks. [tarinarunko.md](tarinarunko.md).
- **Päivä:** kello kulkee, ja päivän tilat (stressi, nälkä, humala ym.) vaikuttavat pelaamiseen (ks. [tilat.md](tilat.md)).
  Yön raja sammuttaa pelaajan siihen, missä hän on: mökillä tuvan penkille, Vaalassa herätään Gasthausista tai mökiltä
  (Santtu hakee). Gasthausissa voi yöpyä kympillä, ja muuten nukutaan mökillä. Oman kämpän (luku 6) jälkeen Vaalassa ja
  retkillä herätään kämpästä.
- **WASTED:** jos kuolet (auto, juna, tappelu), uusi päivä alkaa lähimmästä turvapaikasta: Vaalassa Gasthausista tai
  mökiltä, oman kämpän jälkeen kämpästä. Santtu soittaa aamulla, ja pelaaja vastaa kännykkään pää painuksissa.
- **Kantaminen:** jalan jaksaa kantaa 12 kaljaa. Kalja kädessä kauppaan ei pääse (kauppias kieltää).
- **Tavoitteen merkki:** oranssi "!" näyttää tarinan seuraavan askeleen paikan kompassissa, tutkassa ja paperikartalla, ja tavoite
  vaihtuu kellon mukaan sen mukaan, mikä on auki ([tarinan-ohjaus.md](tarinan-ohjaus.md)).
- **Santtu muistuttaa:** kun tarina on seissyt pelivuorokauden, Santtu huikkaa mökin pihalla tai soittaa kännykkään ja kertoo,
  miksi kannattaa jatkaa. Enintään kaksi kertaa samasta asiasta ([tarinan-ohjaus.md](tarinan-ohjaus.md)).
- **Oma kohde:** paperikartalla (M) klikkaus merkitsee oman kohteen, ja kompassi näyttää sen suunnan ja matkan. Merkki
  poistuu perillä ja kun kartalta poistutaan (esim. Neittävältä Vaalaan tai junalla Kajaaniin), ja oikea painike poistaa
  sen (ks. [kehitys.md](kehitys.md) "Paperikartat").
- Esc avaa valikon: asetukset (grafiikan laatu, koko näyttö, V-Sync, renderöintiskaala, FOV, FPS-näyttö, leijuvat opasteet
  eli paikkojen ja hahmojen nimet (oletuksena pois), äänenvoimakkuudet, hiiri, kävely, juoksu ja ajo
  (ks. [ohjaus.md](ohjaus.md)), näppäimet), ohjaimet ja tekijät.

## Paapelin mökki

- **Mökki** on mallinnettu oikean paikan mukaan (Kaisuantie 62, Neittävä): tumma pystylautarakennus metsän keskellä,
  kuisti järven puolella (seinän mittainen selkänojaton lautapenkki), savusauna, puulämmitteinen palju, kesäkeittiö (avoin katos offset-savustimineen), tikanheittotaulu,
  laituri soutuveneineen sekä isäntä Santtu kahvikuppeineen. Maisema, tiet, vedet ja rakennukset ovat OpenStreetMapista ja
  korkeudet Maanmittauslaitoksen 2 m korkeusmallista; puut perustuvat laserkeilaukseen. Data: `tools/kartta/mokki.ps1`,
  `mokki.py`. Neittävä ja Vaala ovat **kaksi erillistä karttaa** (kumpikin `vaala.gd`, sama kehys): Neittävän kartassa ovat mökin
  piha, Likanen, Kaisua, Neittäväntie rajalle asti sekä Salmiset, Ranta-Rosvo ja Keskimmäinen oikeilla paikoillaan (Neittävä on 1:1 kartan mukaan: Nuojuankoskentie kulkee noin
  2 km pohjoiseen Salmisten ja Ranta-Rosvon ohi Keskimmäisen laavulle). Jalan mökillä kävelyalue on 210 m mökin ympärillä (Kaisuantie,
  piha, Likanen ja metsä) sekä Kaisuan tila ja Neittävän kylätie: Neittäväntie (asfaltti) kulkee poikittain Kaisuantien
  päässä 300 m Kaisuan takana, ja siitä lähtee Mökkiperäntie; kauemmas mennään mopolla. Maisema jatkuu horisonttiin.
- **Palju** (`palju.gd`): likainen vesi on vihreää, ja tyhjässä altaassa näkyvät levät ja lehdet, jotka pelaaja harjaa pois pitkävartisella
  allasharjalla. Kun kamiina on lämmittänyt veden, pelaaja istuu paljussa oikeasti (`cutscene.gd palju_lepo`). Samoin istuminen näkyy
  telkkarin ääressä mökillä ja kodeissa (`tv_kuva.gd`: ohjelma kellonajan mukaan), laavulla ja Kympin paikan kantapöydässä, ja Dingon telkkari
  heitetään ikkunasta kaksin (`telkkarin_heitto.gd`).
- **Rannan pumppu** (`pumppu_malli.gd`, `mokki.gd _build_pump`): 90-luvun bensakäyttöinen vesipumppu laiturin tyven vieressä. Vihreä
  imuletku menee siivilöineen järveen, ja sininen täyttöletku vedetään pihan poikki paljun laidan yli, kun palju on harjattu. Käydessä
  pumppu tärisee ja savuttaa ja letkun päästä tulee vettä paljuun. Santtu kiristää välillä äänenvaimentimen suojan pulttia.
- **Pihan nuotio** (`mokki.gd _build_nuotio`, `main.gd _nuotio_logic`): paljun edessä kaivonrengasnuotio, jota Santun ja vieraan
  kannot katsovat: betoninen kaivonrengas (0,98 m leveä, 0,38 m korkea; nokinen, lohkeillut ja halkeillut reuna), ympärillä
  harmaa sorakehä, kyljessä kääntöritilä puukahvalla ja sisällä tuhkaa ja hiiliä (`kaivonrengas.gd`,
  `betonirengas.gdshader`, `nuotiosora.gdshader`). Liekit ovat yhteiset laavun nuotion kanssa (`tuli.gd`). Syli halkoja pinosta nuotioon (E) sytyttää tulen tai lisää puita: syli palaa 5 min, enintään 15 min.
  Liekit, hehku, savu ja rätinä; hiipuessa liekit pienenevät. Ensimmäinen tuli päivässä laskee stressiä, ja kotona istuva
  Santtu sanoo "No niin, nuotio. Tästä sitä istutaan." Tuli ei tallennu.
- **Ikkunoista näkyy sisätila** (`mokki_ikkunat.gd`, 2026-12-09): mökin ikkunoista ja lasiovesta näkyy oikea sisätila
  (`mokki_interior.gd`, oma tasku). Neljä portaalia (keittiön ikkunat, pesuhuoneen ovi ja ikkunat, makuuhuoneen ikkuna,
  lasiovi): kukin kamera on sisätilassa samassa kohdassa seinän viitepisteeseen nähden kuin pelin kamera rungon
  viitepisteeseen (`PORTAL_REFS`), ja lasi näyttää kuvan ruutukoordinaateilla, joten perspektiivi on oikea. Ikkunaseinä on
  omalla näkyvyyskerroksellaan (15–17), jonka portaali jättää pois. Ulkona ollessa sisätilalla on katto ja täyskorkeat
  väliseinät (`portal_extras`; sisällä ylhäältä kuvattaessa piilossa), eikä pelaajan sisähahmoa näy. Kuva piirretään
  puolella tarkkuudella vain 40 m:n sisällä seinän edestä, kun lasi on ruudulla.
- **Mökin sisätila** (`mokki_interior.gd`, kalusteet `kalusteet.gd`, 2026-12-13): vaaleat mäntypaneeliseinät, maalattu
  lautalattia ja paneelikatto riippuvalaisimineen. Keittiössä punaiset kaapit vetimineen, puinen työtaso, laattavälitila,
  astiankuivauskaappi tiskipöydän yllä (kuten tiskipelissä), emaliliesi uuneineen ja liesikupuineen, teräksinen tiskiallas
  hanoineen, kahvinkeitin, leipälaatikko, mikro, jääkaappi kauppalistoineen ja räsymatto; ikkunoissa karmit, verhot ja
  kappaverho. Tuvassa mäntypöytä penkkeineen ja tuoleineen (kiikku, termos, kupit, kynttilänjalka), kaksi sohvasänkyä
  tyynyineen ja nojatuoli, punainen kaakeliuuni, putkitelevisio antenneineen ja video, CD-torni, kivetty takka halkokorineen,
  lipasto, taulut, ryijy, seinäkello ja naulakko. Makuuhuoneessa kerrossängyt tikkaineen, vaatekaappi, pöytä
  kasettiradioineen ja seinävalaisin. Pesuhuoneessa laatat, klinkkerilattia, suihku, allas, peili, wc, pyyhenaulakko ja
  lasiseinä; saunassa lauteet saumoineen, kiuas kivineen, kiulu, kauha, saunavalo ja lämpömittari. Liikkumattomat
  osat yhdistetään rakennuksen lopuksi muutamaksi verkoksi (`_yhdista`, 3 m ruudut). Kuvat: `aja.sh tscn
  tools/testit/mokki_sisa_kuvat.tscn`.
- **Suihku** (`suihku_game.gd`, K-18): pesuhuoneen suihkussa pelimaailmassa, pelaaja alasti 3D-hahmona ja vesi oikeasta
  käsisuihkusta. Viisi kohtaa pestään: hiukset, kainalot, selkä, pallien alta sekä jalat ja varpaat. Valitse kohta [W/S] ja
  saippuoi [E] pohjassa suihkun sivussa (suihkun alla saippua huuhtoutuu heti); [välilyönti] astuu suihkun alle ja sivuun, ja
  kohta on pesty, kun kunnon vaahto on huuhdeltu pois. Kädet hankaavat valittua kohtaa (jalkoja ja palleja pestessä
  kumarrutaan pesuhuoneeseen päin, ja vaahtopilvi peittää haaran; kainalovaahto on kainalokuopassa), ja saippuoivista
  käsistä kuuluu hankaus. Selkään käsi ei ylety, joten sekoittajan vieressä kromikoukussa roikkuu pitkävartinen koivuinen
  selkäharja puuvillanarusta (esikuvana saunakauppojen 40 cm:n puuharjat): selkä valittuna hahmo astuu koukulle, ottaa
  harjan ja harjaa alaselän takaa ylös lapaluiden väliin, ja muuta kohtaa tai termostaattia varten harja viedään takaisin
  koukkuun. Santtu neuvoo: "Selkä! Ota se harja koukusta, kyllä sillä yletät." Vesi on oma pisarasimulaationsa: pisarat päättyvät hahmon pintaan (pää, kaula, vartalo, kädet ja
  reidet kapseleina), osa kimpoaa roiskeeksi ja osa valuu vartaloa pitkin. Termostaatti [A/D]: hahmo kääntyy hanaa kohti
  (sivusta astuu sen eteen), tarttuu nuppiin oikealla kädellä (`Ote.tartu`) ja nuppi kääntyy punaisine turvanappeineen;
  käsi jää vartalon taakse, joten säädön ajaksi tilalaatikon alle tulee lähikuvaikkuna hanan takaa. Lämpö reagoi viiveellä, mökin pieni varaaja
  tyhjenee sitä nopeammin, mitä kuumempaa laskee, ja keittiön hana heittää lämpöä hetkeksi. Sivussa palelee, liian kuuma
  polttaa ja kylmä hytisyttää; ilme seuraa tuntumaa, kuumalla nousee höyryä. Santtu huutelee tuvasta: tietenkin "Muista
  pestä pallien alta!", ja muistuttaa uudestaan, jos pallit jäävät pesemättä. Tulos: virkistys kerran päivässä pestyjen
  kohtien mukaan, Kallen savun haju lähtee (vähintään 3/5), ja pesemättä jääneet pallit Santtu kyllä haistaa (moraali −).
- **Vessa ja huussi** (`wc_game.gd`, K-18): hätä hoidetaan pelimaailmassa oikealla paikalla, mökin pesuhuoneen pöntöllä
  (`pontto.gd`, esikuvana IDO Basic) tai pihan punamullatussa huussissa (`huussi.gd`). Pelaaja on oma 3D-hahmonsa omassa
  asussaan housut ja kalsarit nilkoissa, ja lopuksi taas pukeissa.
  - **Ykkönen:** hahmo seisoo ja tähtää, suihku lentää heittoliikkeenä. Suunta ja kaari näppäimillä tai hiirellä; tähtäys
    vaeltaa (humalassa enemmän) ja paine hiipuu loppua kohti, joten kaarta nostetaan. Ohi menneestä jää lammikko
    lattialle, renkaalle tai penkille. Pöntössä kelluu tumppi, jonka voi upottaa.
  - **Kakkonen:** hahmo istuu (riittävän takana, penis taittuu kulhon sisään). Ponnistus pidetään pohjassa ja päästetään
    vihreällä kolme kertaa: liian aikaisin ei tule mitään, punaiselle puskeminen sattuu. Olemus kertoo tilanteen (nojaus,
    tärinä, hiki, ilme). Sitten paperia: arkki kerrallaan rullasta ja repäisy. 3–7 arkkia on sopiva, 10 tukkii pöntön
    (huussi ei tukkeudu).
  - **Loppu:** tuotokset näkyvät kulhossa hetken, sitten vedetään (pyörre; tukkeutunut pönttö jää paperimytyille) tai
    huussissa lasketaan kansi.
  - **Huutelu:** jos kuulolla on joku (Santtu tuvassa tai pihalla, tai kuka tahansa lähellä oleva hahmo), hän huutelee
    ohjeita ja kommentteja oven tai seinän takaa tilanteen mukaan (ohi menee, ponnistat liikaa, paperia liikaa, muista
    vetää, kansi kiinni) ja koputtaa, jos istunto venyy. Puhekuplan nokka osoittaa äänen suuntaan. Kun ketään ei ole
    lähellä (Santtu asioilla), on hiljaista.
  - Tulos: helpotus kerran päivässä, lattialle lorottelu ja tukos laskevat moraalia ja kuluttavat Santun hermoja, liian
    kova ponnistus lisää kipua.
- **Santun hommat:** kun mökillä on oltu yksi yö, Santtu kirjoittaa aamulappuun päivän hommat (savusaunan korjaus,
  nurmikko, halot, huussin sanko, kahvit ym.). Santtu seuraa työtä ja kommentoi, hermot kuluvat huonosta työstä, ja päivän
  lopuksi hän arvostelee hommat (1–5 tähteä: kaikki tehty 5, vähintään kolme neljäsosaa 4, puolet 3, jotain 2,
  ei mitään 1). Liian huono arvostelu tai pettymys saa Santun häätämään pelaajan:
  silloin yö vietetään Vaalan Gasthausissa. Täydet tähdet ovat päiväkirjan tehtävä "Viisi tähteä Santulta".
  **Luvun 1 jälkeen vapaaehtoisia:** lista, hermot, häätö ja tähdet kuuluvat vain lukuun 1 Arki. Kun Kaisua aukeaa (tai
  Vaalassa on käyty), pihahommat eivät enää edistä tarinaa (`santun_hommat.gd vapaa`, `main.gd _hommat_vapaus`): niitä voi
  tehdä milloin vain, ja jokaisesta saa 5 mk (`VAPAA_PALKKA`) ja mainetta +1 (`VAPAA_MAINE`), ei luottamusta. Lepo on sama
  kuin lisähommilla. "Viisi tähteä Santulta" kuittautuu silloin, kun jokainen pihahomma on tehty kerran.
  **Ruudulla** on vain tarinan seuraava askel hetken ("Tavoite: ...", `quests.gd TAVOITE` ja `tavoite`, ks.
  [tarinan-ohjaus.md](tarinan-ohjaus.md)) ja itse aloitettu kantotyö. Lähin viinakätkö on kompassissa. Hommalista, hermot ja lisähommat ovat repussa, sivutehtävät päiväkirjassa.
  **Vapaat pihahommat (luku 1):** lista tarkoittaa "vähintään nämä" ("Muutki pihahommat käy, niistä maksan erikseen." aamulapussa
  ja heippalapussa). Hommapäivänä muut pihahommat (lisähommat, `santun_hommat.gd lisat`) saa tehdä milloin vain samoin
  kuin listahommat: piha on niiden osalta tekemättä (pesä räystäässä, pitkä nurmi, likainen palju, tiskit, PA sekaisin,
  `avoin`), vihjeen perässä lukee "· lisähomma", ja Santtu tulee katsomaan. Saunakorjaus on vain listalla ja savusaunan
  lämmitys lisähommana vasta korjatussa saunassa. Ampiaispesä ei ole lisähomma niinä päivinä, kun saunakorjaus on
  listalla (pesä on korjattavan oven vieressä, joten listan tarinahomma ei saa riippua vapaaehtoisesta): silloin pesä näkyy vain,
  jos ampiaiset on listalla. Kahvi lisähommana: ensimmäinen keitto on pelaajan oma (vireys, "Keitä toinen kupillinen, niin
  voit viedä Santullekin"), ja Santun kuppi tulee käteen vasta toisella keitolla. Lisähommasta Santtu maksaa heti 3 mk
  (`LISA_PALKKA`), hermot laskevat puolet listahomman verran, ja illan arviossa luottamus nousee 1,5 lisähommaa kohden
  (`luottamus.gd lisahomma`, enintään kolme päivässä, +4,5), mutta vain jos listasta on tehty vähintään puolet
  (3 tähteä): listan ohittamista ei paikata lisähommilla. Hermot nousevat yhä vain listasta: lisähommana sammunut saunan tuli, tulviva palju,
  läikkynyt sanko ja rikotut astiat tuovat Santun moitteen mutta eivät hermoja.
  Lisähommat eivät nosta tähtiä eivätkä näy HUD:ssa: repun Santun hommien alle oma
  otsikko "Lisähommat (Santtu maksaa 3,00 mk/kpl):" auki olevista ja tehdyistä (✔), ja arvostelun perään "Teki vielä kaksi
  lisähommaa pyytämättä." (päivä, jona tehtiin vain lisähommia ja lista jäi, saa oman yhden tähden tekstin:
  "Teki kaksi lisähommaa, mutta lapun hommat jäi.") Kun lista on tehty, Santtu ehdottaa kysyttäessä ("Mitä hommia vielä on?", näytöksessä 1 myös "Mitäs nyt
  tehtäis?") yhtä lisähommaa ("Lista on tehty. Jos vielä jaksat, … – maksan erikseen.") tai sanoo "Piha on kunnossa. Ota
  rennosti." Kalja Santulle tekee vain listahomman. **Lepo:** tehty homma (listalta, lisänä tai kaljalla) pysyy tehtynä
  päivät d+1 … d+LEPO (`LEPO`: kahvi 0, puut, savustus, metsästys ja savusauna 1, nurmi, huussi, palju ja PA 2, rännit 3,
  ampiaispesä ja laituri 4; `kunnossa`, tallennetaan). Levossa oleva homma ei ole auki lisähommana, ja aamun lista arvotaan
  ensisijaisesti levossa olemattomista; jos niitä ei riitä, levossa olevia otetaan listalle (ne ovat taas tekemättä).
  Korjaamattoman saunan lämmitys pysyy lepojärjestyksen ulkopuolella arvotussa paikassaan (se ei voi levätä, koska se ei
  ole lisähommana auki), joten sen todennäköisyys listalle on sama kuin ennen lepoa eikä se nouse listalle joka aamu.
- **Savusauna:** korjataan Santun neuvoilla (kivet rannalta, kiuas, lauteet, terva, räppänä ja ovi, kaikki 3D:nä
  omalla paikallaan, ks. alla), jonka jälkeen se
  lämmitetään halkopinosta tuoduilla halolla. Löylyt ovat välianimaatio, jossa Santtu tulee kylmien kaljojen kanssa
  (omia kaljoja ei kulu). Korjattu sauna ja löylyt ovat tarinan vaiheita ja onnellinen loppu. Kaikissa löylyissä
  (savusauna, mökin sisäsauna, tynnyrisauna, Uiton sauna) ilmassa leijuu höyryä, heitetty löyly nousee kivistä pilvenä ja
  laskeutuu lauteille, savusaunan hiilistä lentää kipinöitä, ikkunasta paistaa valokeila ja iho kiiltää hiestä
  löylyjen myötä.
- **Kahluu:** jalan pääsee veteen vain vyötäröä myöten (`kahluu.gd`): kävely hidastuu syvemmällä, ja rajalla hahmo pysähtyy tai
  liukuu rannan suuntaan. Laiturin reunalta ei kävellä veteen; syvään hypännyt kiipeää takaisin kuivalle. Kajaaninjoen virta
  käännyttää jo rannassa.
- **Tiskit** (`tiski_game.gd`): likaiset astiat ovat pinossa altaan vasemmalla puolella. Harjataan lautasen läiskät, mukin sisus ja
  lasin tahrat yksi kerrallaan, huuhdellaan hanan alla ja nostetaan kuivauskaappiin.
- **Palju, laituri ja uinti:** palju lämmitetään ja täytetään (vesi voi vuotaa yli), laiturilta hypätään Keskimmäiseen.
  Salmisen uimaranta (kahlaus, uinti, sukellus ahvenparven joukkoon), Ranta-Rosvo ja Keskimmäisen laavu tynnyrisaunoineen
  ovat järviseudulla mopolla tai jalan mopon luota (E-kohteet); laavun nuotiolla paistetaan makkara (K-Marketin
  grillimakkara mukana): välianimaatiossa istutaan hirsipenkillä, makkara ruskistuu tikun nokassa hiilloksen yllä ja syödään
  sinapin kanssa kolmella haukulla (nälkä, moraali, stressi). Ilman makkaraa laavulla vain istahdetaan. Laavulle ajetaan
  kartan mukaan kahta tietä: lännestä Taka-Salmisentietä Taka-Salmisen pohjoispuolelta ja idästä Neittäväntieltä lähtevää
  Keskimmäisentien lenkkiä, joka yhtyy Taka-Salmisentiehen järven kaakkoispuolella (Keskimmäisen itärannan haara on umpiperä). Etu- ja
  Taka-Salmisen ympäri ajetaan: lenkki on kokonaan oikeaa aluetta (`mokki.gd REAL_RECTS` viides suorakulmio), ja
  Etu-Salmisen eteläpuolen metsätiet yhdistää OSM:stä puuttuva pätkä (`EXTRA_ROADS`, ilmakuvan mukaan). Ranta-Rosvon laatan
  lukeminen on E:llä patsaan edessä. Ranta-Rosvon takana on viskikätkö. Patsas (1990) on Neittävän maanomistajien
  protesti Holkerin hallituksen rantojensuojeluohjelmaa vastaan (fi.wikipedia Rantarosvo): romuraudasta hitsattu peikko
  (painesäiliövartalo, putkijalat, puukasvot ja kesäparta, suojalasit, korvalevyt, silinterihattu), kädessä kahvikuppi ja
  silakan ruoto, rinnassa laatta "RANTAROSVO 1990". Se katsoo Pikku-Salmiselle (`mokki.gd rosvo_face`).
- **Savusaunan lauteet** (savusaunan korjauksen vaihe, `lauteet_game.gd`): pelataan saunan sisällä 3D:nä, minäkuvassa
  omin käsin, samoilla säännöillä kuin laiturin korjaus (alla). Ylälauteen keskijänteen kolme etummaista lankkua ovat
  lahot (nokiset, homeläikkäiset, keskimmäinen katkennut): ne väännetään sorkkaraudalla irti lattialta käsin ja
  lentävät olan yli kasaan lattialle, uudet kuusilankut otetaan pinosta viereiseltä jänteeltä ja naulataan kahdella
  naulalla (naulat kahvipurkissa). Sisällä on hämärää: valo tulee myrskylyhdystä lauteilla, ikkunasta ja oviaukosta. Santtu
  neuvoo ovelta. Lahot lankut ja korjatut vaaleat lankut näkyvät saunassa myös pelin ulkopuolella, ja kesken jäänyt työ
  jatkuu samasta kohdasta. Sauna sai samalla lauteet erillisistä lankuista (kannattajat, tolpat, alalaude), nokiset
  sisäseinät ja ristikkoikkunan.
- **Kiuaskivien keruu** (savusaunan korjauksen vaihe, `kivet_game.gd`): pelataan 3D:nä Paapelin rannan kivikasalla
  (kasan alla hiekkalaikku), minäkuvassa polvillaan ja omin käsin. Hiekalla on kerrallaan kahdeksan kiveä. Tähtää kiveen ja nosta se käteen: kädessä
  sen näkee läheltä. Pyöreä, tumma ja tiivis kivi kelpaa sinkkisankoon; kerroksinen liuskekivi ja haljennut kivi
  halkeaisivat kiukaassa ja heitetään järveen. Sankoon tarvitaan kolme isoa (kiukaan alarivi) ja kolme pientä. Kelvoton
  kivi sangossa: Santtu huomauttaa, ja kivi kaivetaan pois ja heitetään. Santtu neuvoo kasan vierestä, jos on paikalla;
  muuten sama tulee kerrontana. Kesken jäänyt keruu näkyy rannan sangossa ja jatkuu siitä. Täysi sanko lähtee käteen
  (HUD: "Kädessä: sanko kiuaskiviä") ja kannetaan saunalle; jos kädet tyhjenevät välillä, sanko odottaa rannassa.
- **Kiuaskivien vaihto** (savusaunan korjauksen vaihe, `kiuas_game.gd`): pelataan savusaunan sisällä kumarassa kiukaan
  suun edessä. Kiuas on luonnonkivistä savilaastilla muurattu sisäänlämpiävä kiuas (`kiuas.gd`): pesä tuhkineen ja
  kekäleineen, otsakivi, valurautakiskot ja niiden päällä nokinen kiviröykkiö. Eturivin kuusi kiveä ovat rapautuneet
  vaaleiksi ja halkeilleiksi: ne nostetaan pois päältä alkaen, ne murenevat käteen ja murska pudotetaan sinkkisankoon
  lattialle. Sitten rannalta kannetut kivet ovat rivissä alalauteella: kivi käteen, tähtäys tyhjään paikkaan (haamukivi
  näyttää, mihin kivi istuu) ja kivi paikalleen. Isot kiskoille, pienet niiden päälle; kivi ei pysy paikassa, jonka alta
  puuttuu kivi, ja kiven voi viedä takaisin lauteelle. Valo tulee myrskylyhdystä ja oviaukosta. Santtu neuvoo ovelta.
  Kesken jäänyt vaihto näkyy saunassa (uudet kivet lauteella, murskasanko lattialla) ja jatkuu siitä, myös seuraavana
  päivänä ja ladatussa tallennuksessa. Kiuas näkyy saunassa aina: rapautuneet kivet ennen korjausta, uudet sen jälkeen.
- **Savusaunan räppänä** (savusaunan korjauksen vaihe, `rappana_game.gd`): takaseinän savuluukku on ruostunut kiinni.
  Pelaaja seisoo hakkuupölkyllä, naputtaa kääntösalvan auki vasaralla (kolme iskua), tähtää öljykannun nokan kumpaankin
  saranatappiin ja pumppaa (4 tippaa kumpaankin, ohi mennyt valuu lautaa pitkin) ja nykii luukkua samaan tahtiin, kun se
  heilahtaa kohti (vastatahti pysäyttää heilunnan). Lopuksi luukku nostetaan auki ja jätetään naulasta otetun kepin varaan.
  Korjatussa saunassa räppänä on auki.
- **Savusaunan ovi** (savusaunan korjauksen vaihe, `ovi_game.gd`): yläsarana on irronnut ja ovi roikkuu vinossa terassin
  kannessa. Koivukiila lyödään vasaralla oven alle (nappi pohjassa nostaa vasaran, päästö lyö: mitä pidempään, sitä
  kovempi isku), kunnes oven vatupassin kupla on keskellä; liian syvälle lyötyä kiilaa löysätään toisella napilla. Sitten
  kiristetään saranan kolme kansiruuvia räikällä: veto päästetään irti vihreällä, ja väkisin vedetty kierre pyörähtää.
  Lopuksi kokeillaan, meneekö ovi kiinni. Kesken jätetty räppänä tai ovi alkaa seuraavalla kerralla alusta.
- **Savusaunan tervaus** (savusaunan korjauksen vaihe, `terva_game.gd`): pelataan savusaunan itäseinällä, minäkuvassa omin
  käsin. Muut seinät Santtu on tervannut jo valmiiksi; tämä on harmaantunutta, halkeillutta hirttä. Rinteessä seinän
  edessä on teline (kaksi lankkua pölkyn ja pukkien päällä), jolla kävellään sivulle (vasen/oikea). Vasemmassa kädessä on
  tervasanko ja oikeassa leveä tervaharja, joka seuraa tähtäystä. Nappi pohjassa harja painuu hirteen: rauhallinen veto
  hirttä pitkin peittää kerralla, hutaisu jää ohueksi ja roiskuu, ja paikallaan seisova harja jättää paksun kerroksen, joka
  lähtee valumaan. Valuma vedetään harjalla auki. Harja kuivuu noin kolmen metrin vedossa (mittari näyttää kuorman), ja
  toinen nappi kastaa sen sankoon. Alimmille hirsille kyykistytään, kun katsoo alas. Seinä on valmis, kun siitä on tervattu
  93 % eikä mikään valu; viimeiset raot sulkeutuvat itsestään. Santtu neuvoo rinteestä, jos on paikalla. Kesken jäänyt
  seinä näkyy tervattuna juuri niiltä kohdin, jotka ehdittiin vetää, ja jatkuu siitä, myös ladatussa tallennuksessa.
- **Laiturin korjaus** (pihahomma, `laituri_game.gd`): kolme lahoa lautaa väännetään irti sorkkaraudalla ja uudet naulataan
  polvillaan laiturilla, pelaajan omin käsin. Tähtäin hakeutuu itse lähimpään naulaan (keltainen rengas) ja kamera kumartuu sen luo. Vasen käsi pitää
  naulaa peukalon ja etusormen välissä: ensin **kevyt napautus** kiinnittää sen. Sitten **nappi pohjassa** vasara nousee (kaari naulan ympärillä) ja irrottaessa
  lyö: kaksi täyttä iskua upottaa naulan, ja pelkkä naputtelu riittää myös, hitaammin. Kova isku, kun peukalo vielä pitää
  naulaa, osuu peukaloon (kaari on silloin punainen). Reilusti sivuun tähdätty kova isku voi taivuttaa naulan; se vedetään pois
  kummalla tahansa napilla. Tuuli ja käsien huojunta vaikuttavat vain vähän.
- **Kalastus soutuveneellä:** laiturilla E vie veneeseen. W/S soutaa ja A/D kääntää, kalaparvet näkyvät renkaina. E heittää
  virvelin (pidempi painallus heittää kauemmas), ja väsytyksessä E kelaa: pidä siiman kireys vihreällä. Isommat kalat ovat
  parvien luona ja kauempana rannasta. Humala heiluttaa kättä. Saalis viedään savustimeen.
- **Offset-savustin:** laiturin kalat ja jahdin riista savustetaan (E, enintään 4 kerralla) halkojen lämmöllä: sopiva lämpö
  (80–120 °C) savustaa, yli 135 °C saalis palaa karrelle. Malli (`savustin.gd`): lieriökammio kannella ja puukahvalla,
  mittari, jonka viisari näyttää oikean lämmön, piippu katoksen läpi, tulipesä, jonka luukku on auki ja hiillos hehkuu, kun
  pesässä palaa, ja kannella valurautapannu.
- **Metsästys:** metsän riistapolulla on metsästyslava (E), josta ammutaan haulikolla (FPS) aukealle tulevaa riistaa, kaksi
  piippua ja lataus. Oikea nappi pohjassa tarkentaa. Haulikko on rinnakkaispiippuinen: ladatessa se taittuu, hylsyt nousevat piipuista ja
  omat kädet työntävät uudet patruunat tilalle.
- **Pihapelit:** tikanheittotaulun viereen on naulattu mökkitikkataulu (kolme kierrosta, Santtu heittää vastaan; ennätykset
  talteen, päiväkirjassa "Tikkamestari"). Santtu heittää joka kierroksella pelaajan jälkeen omat tikkansa (siniset sulat) samaan
  tauluun. Santulla on parempi viinapää: sama kalja nostaa hänen humalaansa vain puolet pelaajan noususta (`SANTTU_SIETO`), joten
  hän pysyy tarkkana loppuun asti ja etumatka on otettava alkukierroksilla; selvänä aloittanut huolellinen heittäjä voittaa noin
  joka toisen kisan, humalassa aloittanut harvemmin. Kisa alkaa taulun luota (E enintään 1,6 m päässä, `Mokki.TAULU_R`); heitot heitetään
  silti heittoviivalta. Molempien tikkakisojen sääntö: kisan aikana juodaan kuusi kaljaa, jotka Santtu
  tarjoaa (tasaisesti heittojen väliin, ensimmäinen ennen ensimmäistä heittoa; humala nousee 6 x 0,12 kuten kaljasta): Santtu
  ojentaa pullon, pullot kilahtavat ja kumpikin juo omansa tyhjäksi taulun edessä (`kippis.gd`; toisesta kaljasta alkaen
  heittonappi kulauttaa kerralla). Jo valmiiksi kovassa humalassa (yli 0,88) aloittanut sammuu kisan jälkeen.
  Humala imeytyy pelin aikana: käsi ja kroppa huojuvat enemmän, keskittyminen (oikea nappi) auttaa humalassa vähemmän, ja
  yli 0,3:n humalassa tulee satunnaisia isoja horjahduksia, jotka heilauttavat kuvaa ja tähtäystä (`darts_game.gd`).
- **Tikan treeni** (#528, `darts_treeni.gd`): taulun luona E avaa valikon "Kisa Santtua vastaan" ja "Treenaa". Treenata voi
  myös, kun Santtu on Vaalassa; silloin kisan rivi näkyy himmeänä syyn kanssa. Treenissä ei ole kaljoja, Santun vuoroja,
  voittoa eikä häviötä, ja F lopettaa milloin vain. Vaihtoehdot:
  - *vapaa heitto* (molemmat taulut): heittoja rajatta, keskiarvo ja sarjan (3 tai 5 tikkaa) keskiarvo näkyvät
  - *numerot 1–20 järjestyksessä* (tikka): vuorossa oleva sektori on keltaisella, tupla ja tripla kelpaavat; ennätys on
    vähin määrä tikkoja
  - *tuplat* (tikka): 30 tikkaa, osuma keltaiseen tuplaan vaihtaa kohteen; ennätys on tuplien määrä
  - *kymppejä peräkkäin* (mökkitikka): huti katkaisee putken; ennätys on pisin putki

  Jokaisesta heitosta näkyvät pisteet ja etäisyys tähtäimestä heittohetkellä (sininen rengas ja viiva taulussa). Tehtävien
  ennätykset näkyvät valikossa ja tallentuvat (`[mokki] tikka_treeni`). Pihalla olijat huutelevat neuvoja (`huutelu.gd`)
  heittoja keskeyttämättä. Humala, jonka pelaaja tuo mukanaan, huojuttaa kättä kuten kisassa. Hahmo ei kehity: treeni ei muuta
  käden huojuntaa, kisan ennätyksiä, "Tikkamestaria" eikä nosta moraalia tai keskittymistä.
- **Pihapingis** Santtua vastaan (kenttä on etupihalla köydellä ja oransseilla kulmapaaluilla merkitty, `pingiskentta.gd`; mailat ovat kannolla köyden päässä mökin puolella) pelataan tällä kentällä ja on Street Fighter -tyylinen sivulta
  nähty ottelu; F pohjassa lopettaa sen kesken ilman tulosta (ei tiloja), ja peli jatkuu pihalla. Liikkeet lasketaan pallon radasta
  ([pihapingis.md](pihapingis.md)). Kainuun rönttöset leivotaan mökin keittiön työtasolla omin käsin (kolme kappaletta: kaulinta, täyte, rypytys, uuni ja
  voisula; tuvassa tai pihalla oleva huutelee ohjeita, ks. [minipelien-grafiikka.md](minipelien-grafiikka.md)).
- **Helikopterikisa** (`helikopteri_game.gd`): saunan jälkeen (savusauna tai sisäsauna samana päivänä) Santulta voi
  pyytää kisaa laiturilla kerran päivässä. Pelaaja ja Santtu seisovat alasti laiturin päässä kasvot Likaselle ja
  pyörittävät kumpikin omaa lantiotaan; löysät sukuelimet heiluvat fysiikalla, ja temppu mitataan peniksen kärjen
  liikkeestä. Viisi temppua jojotemppujen tapaan: **Heiluri** (eteen–taakse, 16 heilahdusta), **Tuulilasinpyyhin**
  (sivulta sivulle, 16), **Helikopteri** (ympyrä samaan suuntaan, 8 kierrosta; vrt. Around the World), **Kahdeksikko**
  (silmukka vuorotellen kumpaankin suuntaan, 4) ja **Torkku** (iso heilunta ja Santun SEIS-huudosta pysäytys: täydet
  pisteet, kun penis on paikallaan 1,4 s:ssa; vrt. Sleeper). Nopea ympyrä (lantio kaksi kierrosta sekunnissa kahden sekunnin ajan) antaa tyylipisteen **Propelli**. Kumpikin tekee tempun yhtä aikaa,
  Santun lantiota ohjaa tekoäly samalla fysiikalla (taito ja tahti vaihtelevat tempusta toiseen), pisteet 0–10 tempulta.
  Ohjaus liikenappeina tai hiirellä (lantio seuraa osoitinta), humala huojuttaa. Ruudulla heiluntamittarit (kärjen rata
  ylhäältä) kummallekin. Voitto: päiväkirjaan "helikopterikisa_voitto" ja moraali; häviäjä hakee kaljat. Samaa kisaa
  pyöritetään Keskimmäisen laiturilla Jonia ja Esaa vastaan (laavun porukka, alla).
- **Santtu puuhastelee:** kannolla kahvikupin kanssa istumisen välillä Santtu kävelee pihan puuhapaikoille ja palaa
  kannolle. Hänen PA-laitteensa tuvassa soittavat musiikkia, ja Korpi-Kalle keittää pontikkaa: hän myy sitä päivän aikana.
  Kalle istuu metsäleirissään pölkyllä kuksa kädessä: nokinen maitotonkka tulella, kupariputki vannesaaviin, tisle tippuu pulloon.
- **Santun PA-laitteet:** johdot kytketään tuvassa käsin: Walkman mikserin kanavaan 2, MAIN L ja R päätteeseen, pääte
  kaiuttimiin ja virrat jatkojohtoon. Mikseri päälle ensin, pääte viimeisenä, ja taso liu'uilla vihreälle. Paukahdus, mikin
  kierto ja särö vievät hermoja, ja kolmannesta Santtu ottaa kamat pois. Kesken jääneet johdot odottavat tuvassa.
- **Korpi-Kallen kantokeikka (#162):** kerran päivässä Kalle maksaa käteen (harmaa raha, 5 mk ja +2 mk joka keikalta, enintään
  15 mk), kun kannat serkun tienvarteen jättämät kaksi sokerisäkkiä ja tynnyrin Uutelanperäntien varresta pannulle yksi kerrallaan, säkit olalla ja tynnyri köysillä selässä
  (tutkassa Ta ja Pa; kuorman kanssa ei mennä mökkiin). Pysy Santun näkyvistä ja pese pannun savu järvessä tai löylyissä: jos Santtu näkee kuorman
  tai haistaa savun, hän sanoo "Kallen hommiin ei kannata sotkeutua." ja luottamus laskee. Joka keikka houkuttaa enemmän ja
  tekee Santusta tarkkaavaisemman. Tarkemmin: [tarinarunko.md](tarinarunko.md).
- **MM-kulta radiosta (#111):** tuvan lipastolla takan vieressä on Santun transistoriradio teleskooppiantenneineen. Illalla
  (18.30–23.30) E aloittaa Suomi–Ruotsi-MM-finaalin (Globen 7.5.1995, 4–1) radiolähetyksenä: Santtu istuu sohvalla ja
  pelaaja pitää A/D:llä antennin suunnassa, jossa kuuluvuus on paras (suunta vaeltaa ja hyppää välillä; ei kuitenkaan juuri
  ennen maalia). Huonolla kuuluvuudella selostus katkeilee ("ksshh") ja maali jää kuulematta: Santtu huutaa, ja tilanne
  selviää vasta myöhemmin. Maalit tulevat oikeissa kohdissa (Peltonen 8.07, 37.39 ja 39.56, Jutila 42.52, Bergqvist 43.58;
  erä on 50 s). Ensimmäisellä erätauolla E keittää kahvit. Lopussa Santtu ja pelaaja tuulettavat. Finaali kuunnellaan kerran
  (kello +2,5 h, moraali ja stressi paranevat; kaikki neljä Suomen maalia kuultuna maine +1).
- **Vili**, Kaisuan isännän poika ja Santun pikkuveli, on Neittävän villikko: takatukka, viritetty oranssi krossimopo, avoin putki
  ja ketunhäntä. Hän ajaa kylän teitä (`scripts/vili.gd`), keulii suorilla ja pysähtyy joskus pelaajan kohdalle juttelemaan
  (`rikos/vili.gd`). Hän kuskaa Korpi-Kallen sokeria ja tonkkia (vain puhetta ja tonkka mopossa, ei vaikuta tehtäviin). Noin 40 muulla hahmolla on oma juttu hänestä, kun pelaaja on tavannut Vilin (isännällä ja emännällä aina).
- **Vili pannulla** (`rikos/vilin_pannu.gd`, `roivainen_metsassa.gd`): klo 15–23 Vili keittää Korpi-Kallen pannulla ja hämmentää mäskitynnyriä melalla, ja mopo on
  parkissa vieressä. Pullon saa 15 markalla, ruoalla (savuriista, savukala, piirakat, pulla, suklaa), kahdella litralla marjoja, kahdella
  kaljalla tai palveluksella, enintään kaksi päivässä. Haku päällä (kuumuus vähintään 50, tai Roivainen löysi pannun tänään) Vili ei
  ole paikalla. Palvelus on Roivaisen harhautus kerran päivässä; joskus Roivainen löytää polun kaupan jälkeen muutenkin. Hän kävelee
  kohti pannua: E huutelee hänet perään, hän seuraa kävelyä nopeammin mutta juoksua hitaammin, ja 75 metrin päässä pannusta hänet
  voi karistaa. Onnistumisesta saa pullon. Kiinni jäädessä pontikat menevät (sama sakko kuin nimismiehellä), ja jos hän pääsee
  pannulle, Vili ja Kalle piileskelevät loppupäivän. Kallen kauppa, kantokeikka, tehtävät ja legendaariset hetket ovat ennallaan.
- **Kauppa-auto:** Neittävän kyläkauppa lopetti laman alla, joten kerran päivässä (klo 8–20) mökin pihatien päähän tulee vanha
  kauppa-auto (KAUPPA-AUTO-kyltti), josta ostetaan kauppatavaraa. Eila ostaa myös marjoja ja sieniä ja leipoo
  mustikkapiirakan (ks. Marjat ja sienet).
- **Kirjastoauto** (#111 idea 4, `kirjastoauto.gd`, `kirjastoauto_game.gd`, `main.gd _kirjastoauto_logic`): Vaalan
  kunnankirjaston kirjastoauto kiertää syrjäkylät ja pysähtyy mökin pihatien päähän keskiviikkoisin klo 9–19, kun
  kauppa-auto on jo käynyt (sama pysäkki Kaisuantiellä). Santtu kertoo autosta tiistaina ja keskiviikkona ennen auton tuloa
  (klo 5–19): kerran päivässä juttuna ja kerran pihan kuplana. Auto tööttää, kirjastonhoitaja Maire nousee oven viereen ja
  odottaa hetken; puhu (E) ja nouse autoon. Sisällä hyllypeli (oma 3D-lavastus, näkymä käytävältä hyllyyn): laske Santun
  lainat tiskille, etsi Santun varaus hyllystä Mairen vihjeillä (hylly, sitten selän väri, sitten tekijä tai selän
  teksti; väärä kirja vie 3 s ja tuo seuraavan vihjeen) ja lainaa lopuksi itsellesi kirja ennen kuin auto lähtee
  (70 s). Toinen asiakas Hilja selaa hyllyä ja peittää osan siitä: odota tai pyydä väistämään (Q, "anteeksi"). Santun
  varaus tuo moraalia ja mainetta, löytymättä jäänyt varaus vähän stressiä. Oma laina on repussa (lue kerran päivässä:
  puoli tuntia, stressi laskee) ja palautuu seuraavalla käynnillä. Asiointi vie 20 min, kerran päivässä.
  Lähde: käyttäjän tieto (2026-12): Vaalassa oli kirjasto, jonka kirjastoauto kävi syrjäkylillä. Keksittyä: auton malli,
  väri ja tekstit, kilpi, pysähdyspäivä ja kellonaika, reitti (Neittävä, Nuojua, Veneheitto, Pelso, Säräisniemi), Maire,
  Hilja, sisustus, satutunti-juliste, hyllyn valikoima ja järjestys (kirjat ovat oikeita, tieto- ja eräkirjat yleisnimiä)
  ja Santun varaukset.
- **Marjat ja sienet:** mökin metsässä on 15 puolukka-, mustikka-, kantarelli- ja herkkutattipaikkaa (Santtu merkitsee ne
  karttaan) ja Likasen rannan soilla neljä hillapaikkaa (`metsan_antimet.gd`, `main.gd _forage_logic`). Jalan E: sieni
  poimitaan odottamalla, marjat kyykkimällä A/D-tahdissa (räpellys pudottaa marjoja, kyykkiminen vie kuntoa). Marjat menevät
  ämpäriin (8 l) ja sienet sienikoriin (4 l), ja poimittu paikka kasvaa takaisin 1–5 päivässä (hilla 4–9, tallentuu).
  **Aika ja hyttyset:** kaksi litraa puolukoita tai mustikoita vie kellosta 20 min, litra hilloja 20 ja litra sieniä 10 min.
  Poimijan ympärillä inisee hyttysparvi, ja poiminta syö mieltä (suolla kaksinkertaisesti). Kauppa-auton Eila myy
  hyttysmyrkkyä (4,50 mk, viisi suihkausta): päivän ensimmäinen poiminta käyttää yhden, ja se riittää koko päivän.
  **Marjapoimuri** (Eilalta 24,90 mk): puolukat lähtevät E:llä kolme kertaa nopeammin (2 l 7 min), mutta ämpäriin tulee
  12 prosenttiyksikköä enemmän roskia, mikä laskee ostajan hintaa; Q poimii samat käsin.
  **Sienet pitää etsiä:** paikalla näkyy vain sammalmättäitä. Alle 7 metrin päässä vihje kertoo tuoksusta, ja sienet
  erottuvat, kun ollaan noin 3 metrin päässä ja kamera katsoo alas (tai seistään kolme sekuntia paikallaan).
  **Sappitatti:** herkkutattien paikalla kasvaa välillä (40 %) sappitatteja. Peli ei kerro lajia. Q tutkii tatit läheltä
  (5 min): herkkutatilla on jalassa vaalea verkko ja pillit ovat vaaleat, sappitatilla verkko on tumma ja pillit punertavat.
  E ottaa ne koriin, Q jättää metsään (jätettyjen tilalle kasvaa uusia 2–4 päivässä). Sappitatti ei ole myrkyllinen, mutta
  yksikin tekee koko pannullisesta karvaan (loput roskiin, mieli laskee). Toivo ei osta silloin tatteja koko päivänä
  (korin voi lajitella hänen pöydällään, 10 min), Eila heittää sappitatit ojaan ja maksaa lopuista puolet, ja torilla
  asiakas tunnistaa ne ja tatit lähtevät myynnistä.
  **Hilla:** Santtu ei kerro hillapaikkoja "ees kuolinvuoteella". Suo tulee omaan karttaan, kun sen on löytänyt itse. Paikat
  ovat Maanmittauslaitoksen maastotietokannan soilla; hillaa on vähän (1 l paikalta), ja siitä maksetaan parhaiten.
  **Käyttö:** marjat syödään ämpäristä (T) tai viedään viinisaaviin. Sieniä ei syödä raakoina:
  kesäkeittiössä ne paistetaan pannulla savustimen tulipesän päällä (E lisää halon, kunnes lämpö on 60 °C, sitten E
  paistaa koko korin, 15 min): litrasta tulee pannullinen kantarelleja voissa tai herkkutatteja (T, eväät häviävät yöllä).
  Paisto näkyy läheltä muutaman sekunnin: käsi on pannun varressa, sienet ruskistuvat voissa ja pannua ravistetaan.
  Syömättä olevat annokset jäävät pannulle näkyviin.
  Kun savustimessa on saalis, E hoitaa savustinta (halko, valmiiden otto) ja Q (soittokellon näppäin, vaihdettavissa
  asetuksista) paistaa sienet samalla tulella, kun lämpö on vähintään 60 °C.
  **Myynti:** kauppa-auton Eila ostaa pihatien päässä marjoja ja sieniä noin puolella Vaalan hinnasta (puolukka 0,60,
  mustikka 0,80, hilla 4,20, kantarelli 1,80, herkkutatti 1,50 mk/l) ja enintään 4 l päivässä, koska Neittävällä jokainen poimii itse.
  Rahat ovat rehellisiä ansioita. Kahdesta litrasta mustikoita Eila leipoo piirakan, joka on valmis seuraavalla käynnillä:
  mustikkapiirakka reppuun ja puolikas Santulle (luottamus +2, kerran päivässä). **Vaalan marjanostaja Toivo** seisoo
  K-Market Tervaportin pihan perällä valkoisen pakettiauton vieressä (pöytä, lattiavaaka, laatikkopinot ja kyltti OSTETAAN
  MARJOJA JA SIENIÄ klo 14–20) klo 14–20. Muulloin auto, pöytä ja Toivo ovat poissa ja ruudussa on vain tolpan kyltti;
  kesken kaupan Toivo ei lähde. Puhuessa kamera rajautuu ajokaistalta niin, että Toivo, pöytä ja vaaka näkyvät
  puhelaatikon yläpuolella (`main.gd _ostaja_kamera`). Ämpäri nostetaan vaa'alle ja osoitin heilahtaa kiloihin
  (`marjavaaka.gd`), ja puhelaatikko väistyy punnituksen ajaksi (`dialogue_box.gd vaisty`). Hän punnitsee kiloina (litra puolukoita 0,65 kg, mustikoita 0,62, hilloja 0,6, kantarelleja 0,35,
  herkkutatteja 0,4) ja maksaa päivän hinnan: perushinta puolukka 1,85, mustikka 2,60, hilla 14,00, kantarelli 10,00 ja herkkutatti
  7,50 mk/kg vaihtelee sadon mukaan ±15 % (sama koko päivän), litralta noin kaksi kertaa Eilan hinta, eikä päivärajaa ole.
  Marjoissa on roskia: jokainen poiminnan räpellys tuo lehtiä ja raakoja (3 % pohja, +3 % räpellykseltä, enintään 30 %,
  ämpärin osuus litroilla painotettuna, näkyy repussa), ja ostaja vähentää ne hinnasta. Pöydällä perkaus vie 10 min ja
  jättää 3 %. Sienistä ei vähennetä. **Oma marjapöytä Kajaanin Kauppatorilla** maksaa eniten, mutta vaatii matkan ja
  torimaksun (ks. Kajaani, Kauppatori). Keksittyä: hinnat ja tiheydet (arvioita pelin hintatasolla, V-282), Eilan päiväraja,
  Toivo, hänen autonsa ja repliikit, poiminta-ajat, sappitattien osuus ja se, että juuri näillä soilla kasvaa hillaa.
- **Viiniä ja viinakätköjä:** pihan saaviin tehdään kotiviiniä (marjat ämpäristä, hiiva, sokeri); valmis viini on mökkibileet
  (onnellinen loppu, jonka jälkeen viinin teko lukitaan lupauksella). Viinakätköjä on 13 (`mokki.gd VIINA`): kuusi mökin
  metsissä, viski Ranta-Rosvon patsaan takana, kolme Rosvon metsässä ja kolme Keskimmäisen tynnyrisaunan metsässä. Lähimmän suunta ja
  matka näkyvät Neittävällä aina ruudulla (ennen mopon avaimia vain kävelyalueen kätköt).
- **RC-helikopteri:** etupihan reunalla pingiskentän päätyrajan ja kompostin välissä on Santun bensamoottorisen radio-ohjattavan
  helikopterin alusta (jalan E, heti pelin alusta): vaakasuora vanerilava tolppien päällä rinteessä (`kopterialusta.gd`), kanisteri ja radio-ohjain. Kopteri on 90-luvun 30-luokan bensakopteri
  (`kopterimalli.gd`): punainen kuomu, takaa avoin runko moottoreineen, stabilointitanko ja keulan alle teipattu filmikamera. W/S/A/D liikkuu, hiiri tai Q/E kääntää, Space nousee, C laskee, Shift = täysi
  kaasu, V vaihtaa keulaan teipatun filmikameran etsimen ja seurantakameran. Vasen nappi ottaa ilmakuvan: kuvattavia on mökki,
  savusauna, palju, kesäkeittiö, laituri, metsästyslava, Santtu, Korpi-Kallen pannu ja lähijärvet. Bensa kestää 5 min, ja Santtu
  tankkaa alustalla. Radio-ohjain kantaa noin 600 m sivulle ja 120 m ylös. Kun bensa on lopussa tai pelaaja painaa H, Santtu ottaa
  ohjaimen ja lentää kopterin kotiin; F laskeutuu. Kova törmäys rikkoo kopterin päiväksi, ja järveen tipahtanut on mennyttä.
- **Walkman ja kasetit:** repussa on aina Walkman ja kasettikotelo, jossa ovat pelin kaikki biisit kasetteina (yksi biisi kasettia
  kohden, `headphones.gd kasetit`). Klikkaa Walkmania repussa: kotelo aukeaa sivulle, ja kasetti vaihtuu klikkaamalla (biisi soi heti).
  Kotelossa on useampi puoli: "Käännä kotelo" näyttää loput kasetit. Mukana on kolmetoista omaa biisiä pelin paikoista ja hahmoista,
  esim. "Tunturi kulkee", "Vaalasta Jaalankaan" ja "Korpi-Kalle" (`docs/kasettibiisit.md`; ei selainversiossa).
  H soittaa tai pysäyttää ja N vaihtaa seuraavan kasetin. Kuulokkeet päässä vaaran äänet kuuluvat heikommin.
  Traktorin, auton ja veneen ratissa puhelimen musiikki soi 10 dB kovempaa, ettei se huku moottorin alle (`phone.gd AJOSSA_DB`).
- **Mix tape:** oma kasetti, jonka pelaaja äänittää kotelossa. Kasetin oikeassa päässä on punainen äänitysnappi: klikkaus lisää biisin
  nauhan loppuun (napissa näkyy sitten biisin numero nauhalla), toinen klikkaus ottaa sen pois. Vasemmalla sivulla on nauhan
  kansilehti: A- ja B-puoli, 10 biisiä kummallakin. Kasettia klikkaamalla nauha soi alusta, biisiä klikkaamalla siitä kohdasta, ja
  rasti ottaa biisin pois. Biisit soivat peräkkäin ja lopusta takaisin alkuun, ja N hyppää nauhan seuraavaan biisiin. Tavallinen
  kasetti toistaa yhä omaa biisiään. Nauha ja sen kohta tallentuvat.

### Tervahauta (issue #109, idea 5)

Metsässä mökin oikealla puolella rannasta katsottuna, harjanteen tasanteella noin 70 m mökiltä (`mokki.gd TERVA_LOCAL`, haudan
keskikohta paikallisesti 72 / −13), on tervahaudan paikka pienellä aukiolla (`TERVA_AUKIO`): tumma multapohja, pilkottujen kantojen pino, turvepino, lapio, maahan kaivettu tervatynnyri, kouru ja kyltti TERVAHAUTA. E (4,4 m
sisällä) aloittaa FPS-minipelin `tervahauta_game.gd` (kodan minipelien pohja `kota_minigame.gd`, Santtu katsojana). Kerran
päivässä; lopetus ennen sytytystä ei kuluta päivää. Pelin aikana saa kävellä haudan ympäri liikenäppäimillä (2,2–5 m
keskeltä, `kota_minigame.gd walk_ring`): kanto- ja turvepino, tynnyri, Santtu sekä mökin esteruudukon puut ja rakennukset
(`mokki.gd walk_free`) estävät kulun. Haudan multapohja seuraa maaston muotoa (`ground_disc`), ettei rinne peitä sitä.

- **1. Kasaa:** kannot pinotaan kolmeen kerrokseen keskeltä ulospäin (4 + 7 + 11 = 22 kantoa, vain kuluvan kerroksen paikat
  näkyvät): tähtää keltaiseen merkkiin ja paina tai pidä vasenta nappia. Latvat kallistuvat keskelle (yksi suuntavektori
  määrää pituuden ja kallistuksen).
- **2. Peitä:** havuista ja tuohesta nousee peite, ja siihen asetetaan 18 turvelaattaa kolmeen kehään. Kasan huipulle jää savuaukko.
- **3. Sytytä:** soihtu kädessä pidä nappia pohjassa savuaukon kohdalla (1,6 s).
- **4. Vahdi:** vahti on tiivistetty noin minuuttiin (kolme vuorokautta, kello ja yö näkyvät). Lämpömittarin pitää pysyä vihreällä
  (0,38–0,68): silloin terva valuu täysillä kourua tynnyriin (40 l täysi), keltaisilla vajaasti. Savu kertoo lämmön (kylmä:
  ohut sininen, sopiva: valkoinen, kuuma: musta), tuulenpuuskat kuumentavat. **Vasen nappi** = turve (jäähdyttää 0,13);
  **oikea nappi** = ilmareikä (kuumentaa 0,13). Kuumana kasan pinnasta puskee liekki (tähtää siihen: jäähdytys tuplaantuu) ja
  kylmänä yksi tyvillä olevista ilmarei'istä tukkeutuu (hohtaa: tähtää siihen, kuumennus tuplaantuu). Yli 0,96 lämpö 2,2 s =
  **paloi** (tervaa puolet kertyneestä), alle 0,05 lämpö 3 s = **sammui** (kertynyt terva jää).
- **Palkinto:** Santtu ostaa tervan 1,5 mk/l. Valmis hauta ≥ 34 l: maine +3 ja päiväkirjan "Tervahauta" (sivutehtävä, kirjataan
  `tervahauta`, `tervahauta_valmis`, `tervahauta_mestari`). Poltto vie 2,5 h kellosta ja väsyttää. Poltetun päivän paikalla on
  painunut musta kasa, hiiltyneitä kantoja ja kantinen tynnyri (`PoltettuHauta`); seuraavana päivänä hauta on taas tyhjä.
  Ennätys (litroina) ja kerran päivässä -merkintä talletetaan (`mokki/tervahauta`).
- **Paikka kartalle:** Santulta voi kysyä "Missä se tervahauta on?" (ei ensimmäisenä iltana), ja luvussa 3 hän merkitsee
  paikan samalla, kun kysyy "Mitäs nyt tehtäis?". Merkki on punakynän rasti ja ympyrä paperikartalla ja "Te" minikartalla. Jos pelaaja
  löytää haudan itse, merkki tulee siitä. Merkki talletetaan (`mokki/tervahauta`, avain `merkitty`).
- **Esikuva ja keksitty:** tervan poltto kuopassa (Turkansaari, Kainuun maaseutukeskuksen tervahanke 1997, iso hauta 2000).
  Haudan paikka on keksitty: lähin oikea tervahauta Museoviraston rekisterissä on Hautala (kiinteä muinaisjäännös 1000031756)
  noin 810 m pohjoiseen, eikä lähempänä ole yhtään. vahtivuoro, mittarit ja Santun repliikit on keksitty; oikea poltto kestää päiväkausia.

### Kaisuan tila (Kaisuantie 38)

Maatilan hommat Farming Simulatorin tapaan mökin vieressä, noin 230 m länteen (`kaisua.gd`, `maatila_paikka.gd`, `kaisua_*.gd`).
Tila on samassa Vaalan maailmassa kuin mökki: kävelyalue on mökin ympyrän lisäksi tilan ympyrä (`Mokki.WALK_ZONES`), ja Vaalan
maasto on leivottu mökin omaksi myös tilan alueella.

- **Piha:** OSM-talon kohdalla keltamullattu päärakennus lasikuisteineen, konevaja työkoneineen, lato, punainen viljankuivuri
  vastaanottosuppiloineen, KAISUA-kyltti, polttoainesäiliö, isäntä ja emäntä. Pellot ovat oikeat OSM-pellot: Kotipelto ja Ojanvarsi
  (nurmi), Tienvarsipelto ja Isopelto (ohra). Vaalan puut on raivattu pihan ja peltojen kohdalta (`vaala.gd _clear_farm_trees`).
- **Koneet:** vanha traktori etukuormaimineen ja leikkuupuimuri (Sampo 30:n mukaan: avoin ohjaamotasanne, punainen kela, hihnat kyljessä).
  Traktoriin kytketään peruuttamalla (Q) niittokone, kahden roottorin karhotin (`karhotin.gd`: piikit laahaavat maata edessä ja
  sivuilla ja nousevat takana karheen yli, kuten oikeassa koneessa), pyöröpaalain, nelisiipinen kääntöaura, joustopiikkiäes, kylvökone tai telillä kulkeva kippikärry (`tyokoneet.gd`); nostimen koneet
  nousevat ja laskeutuvat E:llä, ja traktorin veto- ja nostovarret, työntövarsi ja nivelakseli seuraavat konetta. Aura, äes ja kylvökone
  painuvat työssä multaan, ja kärryn lava nousee teleskooppisylinterillä. Kytkentää ja suppiloa
  opastetaan nuolilla ja renkailla. Koneisiin noustaan F:llä (ks. [ohjaus.md](ohjaus.md)). Lautasniittokoneen palkki
  myötäilee maata työasennossa (`kaisua_ajoneuvo.gd _float_bar`: kallistus ja korkeus palkin päiden maanpinnasta).
- **Työketjut:** heinä (niitto, karhous, paalaus, paalit latoon), vilja (puinti, kuivuri) ja kevättyöt (kyntö, kivien keruu,
  äestys, kylvö). Isäntä maksaa valmiista työstä, emäntä tarjoaa talkooruoan, ja Raijan paalikauppa vie paaleja naapuriin.
  Apumieheksi pyydetään Santtu (Q traktorin vieressä, 15 mk). Diesel kuluu, ja noin joka kolmas päivä sataa (märkää ei paalata eikä puida).
- **EU-tukihakemus** (#111 idea 2, `eu_mittaus.gd`, `eu_lomake_game.gd`, `kaisua.gd talk_choose "eu"` ja `_eu_kirje`,
  `main.gd _eu_lomake`): kun isäntä on esitellyt työt, häneltä voi kysyä pöydällä olevasta lomakkeesta. Suomi on
  mennyt unioniin (1.1.1995), ja joka lohkon ala pitää ilmoittaa. Isäntä antaa nipun merkkipaaluja (viisi teroitettua
  puupaalua punaisin päin naruilla sidottuna, köydestä selässä, `merkkipaalut.gd`; nippu lähtee selästä, kun kaikki lohkot on
  mitattu), ja pelaaja kiertää jalan pellon reunaa: toiminto (E) lyö paalun enintään 6 m:n päähän reunasta,
  paalujen väliin vedetään merkkinauha, ja kun paaluja on vähintään kolme, E ensimmäisellä (keltapäisellä) paalulla
  sulkee lohkon. Ala lasketaan paalujen monikulmiosta: kulmasta oikaisu pienentää alaa ja pellon ulkopuolelle
  mittaaminen kasvattaa sitä. Soittokello (Q) poistaa viimeisimmän paalun tai avaa suljetun lohkon uudelleen. Ruudun
  oikeassa reunassa on lohkolista (mittaamatta, kesken, ala ja piiri) ja lähimmän pellon nimi, kasvi ja matka reunaan.
  Lohkot ovat tilan oikeat pellot: Kotipelto 0,71 ha (piiri 350 m), Tienvarsipelto 0,55 ha (342 m), Ojanvarsi 0,97 ha
  (614 m) ja Isopelto 2,14 ha (1 160 m). Mittauksen voi tehdä usean päivän aikana (paalut tallentuvat). Kun vähintään
  yksi lohko on mitattu, isännän kanssa täytetään lomake pirtin pöydän ääressä (3D-peli, `eu_paperit.gd`, `eu_poyta.gd`,
  `eu_vaki.gd`): pelaaja istuu isäntää vastapäätä ja kirjoittaa lyijykynällä omin käsin. Vieressä on ruutuvihko, jossa
  mittaukset ovat neliömetreinä piirroksineen. Joka lohkolle rastitaan kasvi (nurmi, ohra, kaura, kesanto) ja kirjoitetaan
  pinta-ala hehtaareina kahdella desimaalilla: hiiri tai A/D ja W/S valitsee ruudun, E tekee rastin, ja numeron saa
  numeronäppäimestä tai Q:lla vaihtaen ja E:llä. Virheen korjaus kääntää kynän ja kumittaa, ja paperiin jää tahra. Kynä laskee
  yhteensä-rivin, kun lomake annetaan (hyppy) isännälle, joka ottaa sen luettavakseen (lasit otsalla, emäntä huomauttaa) ja ihmettelee
  alaa, joka on kertaluokkaa pielessä. Sen jälkeen lomakkeen voi vielä ottaa takaisin (A); allekirjoitus (E) on lopullinen: isäntä
  kirjoittaa nimensä kuulakärkikynällä ja panee hakemuksen kuoreen (kello +30 min). Keskeytetty lomake jää pöydälle, ja sen
  merkit ovat tallessa seuraavalla kerralla. Mittaamatta jäänyt lohko ei ole lomakkeella. Seuraavana päivänä isäntä lukee maaseutusihteerin
  kirjeen: ilmoitettua alaa verrataan pellon oikeaan alaan. Enintään 3 % poikkeama ja oikea kasvi hyväksytään (15 mk
  lohkolta); liian pieni ala jättää tukea saamatta (8 mk, yli 10 % 4 mk), 3–10 % liian suuri leikkaa tukea (6 mk), yli
  10 % liian suuri hylkää lohkon (0 mk), väärä kasvi 5 mk ja puuttuva lohko 0 mk. Kaikki neljä oikein tuo 20 mk lisän
  (yhteensä 80 mk) ja luottamusta +3 kerran. Palkkio on rehellistä ansiota. Hakemus tehdään kerran pelissä. Keksittyä:
  lomakkeen ulkoasu ja numero, mittaustapa paaluilla ja nauhalla, sallitut poikkeamat, kirjeen sisältö ja palkkio.
  Vuonna 1995 viljelijät ilmoittivat lohkojen alat ja kasvit itse ja hakemus jätettiin kunnan maaseutuviranomaiselle,
  mutta menettelyn yksityiskohtia ei ole tarkistettu lähteestä.
- **Utajärvisten lennokit** (`kaisua_lennokit.gd`, `lennokki_game.gd`, `lennokkitykki_malli.gd`, `lennokki_malli.gd`,
  `rajahdys.gd`): lennokkien toimintamatka on tuhansia kilometrejä. Utajärviset lähettävät ne omalta
  lentokentältään ja ohjaavat lennonjohdosta käsin. Päivisin (klo 9–21, poudalla) kaksi kauko-ohjattavaa lennokkia lentää suoraa linjaa pihan yli
  130–150 m:n korkeudella suihkumoottori suhisten. Kun isäntä on esitellyt työt, häneltä voi kysyä "Mikä tuolla taivaalla suhisee?". Hän on kaivanut ladon
  alta isävainaan kaksiputkisen **tykin** ja rakentanut sille alustan romuista (kuorma-auton vanne, traktorin istuin, maitotonkka,
  lypsykoneen kompressori, mopon tanko ja polkupyörän vanne tähtäimenä). Tykki ilmestyy Kotipellon lounaislaitaan, ja torjunta
  alkaa siitä (E) tai isännän valinnasta kerran päivässä. Koneita tulee aina **kaksi** (100–130 m, linjat vaihtuvat päivittäin), ja
  **vähintään toinen pitää saada alas**. Ammuksia on 14 (150 m/s, lataus 0,75 s), ja niissä on lähisytytin: ammus räjähtää
  lähimmässä kohdassa lennokkia. Alle 6 m tuhoaa koneen, alle 12 m vaurioittaa (savuvana, toinen vaurio pudottaa). Ohi menneestä
  isäntä huutaa neuvon, ja nuolet reunassa näyttävät kuvan ulkopuolella lentävät. Osumasta siipi irtoaa, moottori palaa, kone
  kiertyy syöksyyn ja räjähtää Kotipeltoon (kraatteri, palava hylky, vierivä moottori); viimeistä konetta kamera seuraa maahan.
  Koneiden ohjaajia ei näytetä pelissä, vain trailerissa. Palkkio 14 mk koneelta ja 12 mk lisää molemmista (rehellinen),
  kello +20 min. Yksikin pudotus kuittaa päiväkirjan vapaaehtoisen rivin (luku 2, `m_lennokki`). Ensimmäisen torjunnan jälkeen yksi
  lennokki riippuu konevajan päädyssä, ja seuraavana päivänä isäntä kertoo utajärvisten laskusta.
  **Läpi päässeet tipahtavat Vaalaan** (`lennokit_vaalassa.gd`): kun pelaaja tulee samana päivänä (klo 21 asti) keskustaan, kone
  lentää K-Marketin yli, moottori sammuu, ja kone luisuu parkkipaikan ajokaistalle. Keula ponnahtaa auki ja siitä lennähtää 80
  lehtistä, jotka jäävät pihaan päivän loppuun; lehtisen voi lukea (E).
  Penkin mummot lukevat lehtisen, suuttuvat ("Niska takasin?! Ei ikinä!"), rypistävät sen ja heittävät pois (`mummot.gd lue_lappu`). Jos molemmat pääsivät läpi, isäntä moittii seuraavana päivänä.
  **Lehtinen** (`lehtinen.gd`): "Vaalalaiset! Vuonna 1954 veitte meiltä Niskan kylän ... Niska takasin!" Asia on oikea: Niskan kylä
  liitettiin Utajärvestä Säräisniemeen (nyk. Vaala) vuoden 1954 alusta Utajärven vastustuksesta huolimatta. Utajärvi menetti 2 754
  asukasta (33 %) ja voimaloiden verotuloja (Jussi Kärnä, *Kainuun kuopus, Oulun ottopoika*, Oulun yliopisto 2023, s. 9–10,
  https://oulurepo.oulu.fi/handle/10024/42204; Jylhämä ja Nuojua: kirjastovirma.fi "Oulujoen voimalaitosrakentaminen").
  **Tytti**, Santun ja Vilin serkku, on ehdolla Vaalan kunnanjohtajaksi ja liennyttämässä välejä utajärvisiin: isäntä kertoo hänestä, kun
  kysyy "Loppuuko se sota Utajärven kans ikinä?" (torjunnan esittelyn jälkeen). Traileri näyttää kättelyn Utajärven kentällä. Keksitty.
  **Lippu** (`utajarvi_lippu.gd`): punainen, keskellä keltainen sirppi ja vasara ristissä; lehtisen otsikossa ja trailerin lentokentällä.
  Lennokin kyljissä on punainen tähti.
  **Keksittyä:** kerho, lippu, sen lentokenttä ja lennonjohto (oikeasta kentästä ei löytynyt lähdettä 2026-12-25),
  toimintamatka, tykki, lehtinen vaatimuksineen ja tapahtumat; Vaalan ja Utajärven "satavuotinen sota", johon isäntä, mummot ja
  Siitarin utajärviset viittaavat (oikea riita on vuoden 1954 alueliitos). Lennokin muoto on käyttäjän kuvasta, tarkennettu
  Kh-101:n kuvista: Wikimedia Commons `H101_missile.jpg` (kolmisivukuva) ja CSIS Missile Threat -sivun valokuvat. Kuvia ei ole pelissä.
- **Keisarin kyyti Keisarintiellä** (#111 idea 1, `keisarin_kyyti_game.gd`, `vaala.gd _build_keisarintie`, `main.gd
  _start_keisarin_kyyti`): Neittäväntien ja Keisarintien risteyksessä (heti rajan B länsipuolella, noin 0,5 km mökiltä)
  vanhan kärrytien urat lähtevät länteen, ja niiden varressa on muistotaulu ("Kerrotaan, että keisari Aleksanteri I
  kulki tätä tietä vuonna 1819"). Taululla (E, selvin päin) pelaaja kuvittelee kyydin: vuosi 1819, ja hän on
  postimestarin apulainen, joka ohjaa keisarin kiesejä 420 m metsätietä Oulujärven rantaan. Oma lavastus (ei
  nykyajan taloja): suomenhevonen luokkivaljaissa, punapyöräiset kiesit, keisari vihreässä univormussa ja
  kaksikolkkahatussa. Tie kulkee sekametsän halki (`keisarin_maisema.gd`): urat ja keskinurmi, ojat, purot kapulasiltojen
  alla, varvikkoa, kiviä, virstanpylväät, niitty latoineen ja kumartavine kyläläisineen, ja perillä hiekkaranta, laituri ja
  tervavene tynnyreineen. Vasen/oikea ohjaa, eteen hoputtaa,
  taakse pidättää. Kuopat, kannot ja kivet (26 riviä, viisi kaistaa) väistetään: pyörän osuma kallistaa kiesejä ja vie
  keisarin mukavuutta, kannon tai kiven eteen hevonen pysähtyy, ojan reunalla ajaminen kaataa kyydin. Hevonen
  kiihdyttää itsestään, kolme kurakohtaa hidastaa ja kaksi kapulasiltaa ylitetään hiljaa (yli 3,7 m/s kapulat
  hakkaavat). Tasainen ravi (3,0–5,5 m/s) pitää mukavuuden; liian hiljaa tai kovaa keisari huomauttaa. Mittarit:
  kallistus, vauhti (askellaji ja vihreä alue), keisarin mukavuus ja matka rantaan. Arvosana mukavuudesta: kiitettävä
  ≥ 80 %, hyvä ≥ 55 %, välttävä ≥ 30 %. Perille päässyt kyyti (ei heikko) kirjaa legendaarisen hetken "Keisarin
  kyyti", ensimmäisellä kerralla mielihyvä +5 ja kiitettävästä kerran maine +1; kello +20 min (keskeytys +5 min).
  Kaatunut kyyti: ei palkintoa, taululta voi yrittää uudelleen. **Keksittyä:** koko kärrypeli, kiesit, reitti rantaan,
  hahmot, esteet ja muistotaulu; lähteistä on vain tien nimi ja ikä (1600-luvun yhteystie) ja keisarin matka seudulla
  1819.
- **Luku 2 Kaisua** (`quests.gd luku7`, #163): Paapelin toinen luku, joka näkyy päiväkirjassa, kun luku 1 Arki on tehty.
  Isäntä esittelee työt vasta Santun vinkin jälkeen (sitä ennen "tee ensin Santun pihahommat", eikä koneisiin pääse).
  Pakolliset: heinäketju ja Raijan paalikauppa. Niitoksi riittää neljäsosa yhdestä heinäpellosta, ja karhous, paalaus ja
  latoon vienti koskevat vain niitettyä (paalaukseksi riittää 70 % karhoista). Muiden peltojen työt (vilja, kevättyöt, toinen heinäpelto) ovat vapaaehtoisia, ja
  itse tehtynä niistä saa puolitoistakertaisen palkan ja mainetta +3. Myös talkooruoka ja lennokkien torjunta ovat
  vapaaehtoisia. Työ kuittautuu, kun pelaaja tekee sen itse (`tilat.first("maatila_kaisua_<työ>")`).
- **Talkooruoka ja emäntä:** ensimmäisellä talkooruoalla (pirtissä tai heinätalkoiden jälkeen) emäntä kysyy perheestä.
  Ruoka syödään pirtin pöydässä kohtauksena (`pirtti.gd`, `cutscene.gd talkooruoka`), ja emäntä puhuu pöydän takaa.
  Totuus (vaimo heitti ulos pelin takia): Santun luottamus +3 ja lippu `emanta_totuus` (emäntä puolustaa sankaria myöhemmin).
  Valhe (leski): emäntä antaa 10 mk harmaana ja lippu `emanta_valhe` (emäntä saa myöhemmin tietää). Myöhemmillä ruoilla emäntä
  sanoo elämänohjeen; isäntä antaa omansa kerran päivässä tervehdyksenä (kuusi ohjetta järjestyksessä).
- **Pimeä keikka:** heinätalkoiden jälkeen isäntä tarjoaa kerran Ojanvarren heinät ("oikeesti Heikkisen pelto") ilman kuittia.
  Otettuna Ojanvarren heinätyöt ja paalit latoon maksetaan tuplana ja kirjataan harmaaksi, kunnes paalit ovat latossa
  (liput `kaisua_pimea_ota`, `kaisua_pimea_tehty`); kieltäytyminen (`kaisua_pimea_ei`) ei maksa mitään. Apumies Santtu
  ei aja keikan peltoa.
- **Vanteet:** kun luku 2 on tehty, isäntä antaa konevajasta vanhat tynnyrinvanteet tynnyrisaunaan (lippu `kaisua_vanteet`,
  luku 3).
- **Luku 3 Tynnyrisauna, tarvikkeet** (`tynnyrisauna.gd`, #164): luvun 2 jälkeen Santtu kertoo Keskimmäisen laavun lahonneesta
  tynnyrisaunasta. Tarvikkeet: tervahaudan terva saunalle 20 litraan asti (Santulle myydään vain ylimenevä), mökin sahapukilla
  Q sahaa 12 lautaa (42–58 cm ja suora pää; vinot ja väärän mittaiset eivät kelpaa) ja isännän vanteet. Kun ne ovat koossa,
  isäntä vie ne traktorin peräkärryllä laavulle (välianimaatio). Laavun tynnyrisauna on rikki eikä lämpiä ennen korjausta.
  Sauna on tavallisen tynnyrisaunan mallinen (`mokki.gd _build_barrel`, sisus `cutscene.gd _barrel_room`): 3,2 m kuori
  perävaunulla, päädyssä lasi-ikkunallinen ovi suoraan pukuhuoneeseen (1,4 m, ei terassia), väliseinässä lasiovi ja
  takana löylyhuone (1,8 m), jossa pitkä ylälaude, alalaude ja kiuas takanurkassa ruostumattoman piipun alla; katolla
  musta kaista.
- **Luku 3 Tynnyrisauna, korjaus** (`tynnyri_korjaus_game.gd`, #165): Santun valinnasta laavulle, Santtu katsoo kannolta. Lahot
  palat irti sorkkaraudalla, uudet laudat ja naulat reikiin, vanteet kiristykseen (liika katkaisee pultin), kyljen tervaus ja
  lopuksi piippu, ovi, puut ja tuli. Santulta voi kysyä neuvoa (hyppynäppäin), mutta jokainen kysymys vie tähtiä (3 / 2 / 1).
- **Luku 3 Tynnyrisauna, ensilöylyt** (#166): korjauksen jälkeen Santun valinnasta laavulle. Santtu ja Korpi-Kalle tulevat
  metsätietä, saunan piippu savuaa, ja löylyissä Santtu puhuu suoraan ("Sää et tarvi vaimolta anteeks peliä vaan sitä, ettet
  nähny sitä ihmistä."). Legendaarinen hetki **Tynnyrisauna**. Mökillä Kalle kysyy, lähdetäänkö Ranta-Rosvon pullolle: jos
  lähtee, luottamus laskee, kätkön viski juodaan ja avaimet tulevat aikaisintaan seuraavana päivänä; jos ei, Santtu antaa
  avaimet pihalla (kun luottamus riittää).
- **Legendaariset hetket** koetaan kohtauksina (`cutscene.gd maatila_*`): Kaisuan heinätalkoot, Kaisuan sato ja Kaisuan kylvöt.
  Ketjun jälkeen isäntä kutsuu pelaajan, ja keskusteluikkunan valinta aloittaa kohtauksen.

### Sahaus ja halonhakkuu

- **Sahaus** on FPS-minipeli: tähtää tukkiin ja merkkaa katkaisukohta (pölkyn mitta näkyy, pukin välistä ei sahata), sitten
  sahaa hiiren eteen-taakse-liikkeellä. Kädet ja tuulenpuuskat kallistavat sahaa: pidä se suorassa hiiren sivuliikkeellä,
  muuten saha kiilaa. Liian kiivas riuhtominen saa sahan hyppäämään uralta. Luvun 3 aikana mökin pukilla sahataan myös
  lautoja tynnyrisaunaan (lauta lappeellaan pukilla, mitta 42–58 cm, vino pää ei kelpaa).
- **Halonhakkuu** on FPS-minipeli: nosta pölkky läjästä, käännä se oikein päin ja aseta keskelle halkaisupölliä. Pölkky
  pysyy pystyssä vain tasainen pää alaspäin: väärin päin tai reunalle asetettu pölkky pyörähtää pois. Sitten tähtää
  kirveellä hiirellä ja iske. Keskelle osunut isku halkaisee pölkyn neljäksi haloksi, vähän sivuun osunut jää kiinni ja
  reunaan osunut lennättää pölkyn pölliltä. Mökin halot kuluvat saunaan, pesään ja savustimeen.
- **Halkopino** kesäkeittiön vieressä (`halkopino.gd`): halkaistuja koivuhalkoja (kiiloja, puolikkaita ja pyöreitä) tuohi ja
  kuori näkyvissä, päädyt ristiin ladottuina, alla aluspuut ja päällä ruosteinen aaltopelti kivien alla. Pinon päässä on aloitettu osa, joka
  vähenee, kun otat sylillisen (5 halkoa), ja kasvaa, kun palautat halot tai hakkaat lisää; savustin ja pesä syövät samaa pinoa.
  Aamulla pinossa on vähintään 20 irtohalkoa (Santtu hakkaa), ja määrä tallentuu. Santun halonhakkuun pino kasvaa samoista haloista.

### Laavun porukka: Joni ja Esa

Sivujuoni Vaalan lukujen rinnalla (päiväkirjan luku "Laavun porukka", `quests.gd luku_porukka`; suunnitelma
[tarinarunko.md](tarinarunko.md)). Avautuu, kun tynnyrisauna on korjattu, näytös II on alkanut ja ensilöylyistä on nukuttu yö.
**Joni** on golfari (hcp 26, mursunviikset, tweed-lätsä, neuleliivi ja Sandels-laatikosta tehty rinkka), **Esa** vähäpuheinen
erämies (huopahattu, flanelli, puukko ja itse piirretty kartta rintataskussa). Vaatteet ja tarvikkeet:
[porukan-varusteet.md](porukan-varusteet.md).

**Neittävä** (`rikos/porukka*.gd`):

1. **Kohtaaminen:** Keskimmäisen laavulla palaa nuotio, ja saunan piippu savuaa. Pojat eivät usko, että sankari korjasi saunan.
   Löylykisa (`tynnyri_loyly_game.gd`): Korpi-Kalle heittää löylyä, ja porukkaan pääsee, kun kestää kauemmin kuin edes toinen.
   Tai helikopterikisa (`helikopteri_game.gd`, nuotiolta kerran päivässä): pelaaja, Joni ja Esa alasti rivissä Keskimmäisen
   laiturilla kasvot järvelle, samat viisi temppua kuin Santun kanssa, ja porukkaan pääsee, kun voittaa edes toisen.
   Leiri on laavulla klo 15–02, ja kisan voi ottaa uudestaan.
2. **Jonin haave:** päivisin klo 9.30–15 Joni lyö palloja Kotipellolle. Isännän niittokone löytää pallon, ja sankari kerää 12
   palloa (Esa on merkannut ne risuilla). Isäntä antaa kesannon, Santtu kolme kahvipurkkia, ja talkoissa syntyy **Neittävä Golf**.
3. **Golf** (`golf_game.gd`): lyönti kolmella painalluksella (heilahdus, voima, osuma). Aikainen osuma vetää vasempaan ja
   myöhäinen oikeaan. Pallo lentää, pomppii ja vierii maaston muotojen mukaan, ja tuuli vaikuttaa. Kaverit pelaavat samalla fysiikalla.
4. **Esan yövahti** (`yovahti_game.gd`, laavulla klo 20–01): ääni kertoo suunnan, lampun valossa kiiltävät silmät lajin. Sudelle ja
   ketulle huudetaan, karhulle puhutaan rauhassa, hirvelle ja jänikselle ollaan hiljaa, ja Korpi-Kalle kulkee omilla asioillaan.
   Tuli kuluu, ja halkoja on yhdeksän. Palkintona Esan petokartta: pedot näkyvät tutkassa, ja metsässä karhulle voi puhua.
5. **Neittävän Open** (klubitalolla klo 9–16, viikon välein uudestaan): Esa, Kalle ja Santtu pelaavat ensin, sankari
   viimeisessä ryhmässä Jonin ja isännän kanssa. Pokaali on Santun kahvipurkki. Illalla siitä heitetään löylyt. Legendaarinen
   hetki; vaaditaan salaiseen loppuun 7. Tämän jälkeen molemmat tulevat myös mökkibileisiin.

**Vaalan tuparit** (`rikos/porukka_tuparit.gd`; avautuu, kun omaan kämppään on muutettu ja löylykisa on käyty):

1. **Kutsu** kämpän puhelimella Kaisualle tai laavulla. Joni haetaan mopolla klo 15–21. Esa ei istu moottorin päälle: hän
   oikaisee suon yli ja on ovella ensin.
2. **Ilta kämpässä** (`tuparit_game.gd`): kova musiikki nostaa tunnelmaa nopeammin, mutta oven takana kuunnellaan. Kiertotiellä
   naapurin jokainen valitus vie takuusta 25 mk, matkustajakodissa emäntä ottaa lisähenkilöstä 20 mk, ja aseman kämpällä Roivaisen
   käynti nostaa kuumuutta 8:lla. Joni yrittää chipata sisällä: kiellä ajoissa tai anna mennä, jos käytävä on tyhjä.
3. **Siitari:** kolme kierrosta (45 mk) ja kolmen miehen karaoke "Suo on hiljaa". Esa ei laula, ennen kuin laulaa.
4. **Vaalan yögolf** (`yogolf_game.gd`): väylä Siitarin parkista Vaalantietä torille, noin 240 metriä, par 5. Asfaltilla pallo
   pomppii ja vierii kauas. Kolahdukset, ikkunat ja autojen pellit herättävät kylää (rikottu ikkuna 40 mk). Kun kylä herää, Roivaisen
   partioauto ajaa ohi: maila kävelykepiksi ja vatupassi keskelle, muuten 60 mk ja rangaistuslyönti. Lopuksi Roivainen puttaa itse.
5. **Aamu:** Joni nukkuu lattialla ja Esa pihalla ("Sisällä on liian kuuma."). **Lahjat** jäävät kämppään ja muuttavat mukana:
   hirvensarvet seinälle ja lattialamppu seiska-raudasta ja Sandels-laatikosta. Legendaarinen hetki **Tuparit**.
6. **Sen jälkeen** pojat soittavat kämpälle noin viiden päivän välein, ja uudet tuparit saa puhelimella viikon välein.

## Vaala

Mökiltä pääsee Vaalaan mökin pihan mopolla (huippunopeus 60 km/h, tarakalla hihnoin kaljakori, kun kyydissä ei ole ketään): pihasta pohjoiseen Kaisuantielle,
Uutelanperäntien sora ja Neittäväntie itään Neittävän kartan rajalle heti Keisarintien risteyksen jälkeen (noin 0,5 km pihasta).
Rajalla alkaa **mopomatka välianimaationa** (mopo ja kuski, kyytiläinen mukana, maantie metsän läpi ja
tienviitta "Vaala 9"), kello siirtyy 20 min, ja matka jatkuu Vaalan kartassa Vuolijoentiellä vähän ennen lavan risteystä
(Pahalahdentie lavalle), sitten radan ali, Oulujoen silta ja Vaalantie Siitarille. Takaisin samoin: Vuolijoentietä lavan
risteyksen ohi länteen, välianimaatio ja Neittäväntie rajan länsipuolelta, Uutelanperäntien risteyksen kohdalta. Rajan yli mennään vain mopolla
(jalan ja kaapatulla autolla ei). Kartta (M) ja tutka näyttävät sen kartan, jolla pelaaja on. Neittävä (Uutelanperäntie,
Neittäväntie, Nuojuankoskentie ja järviseutu) ja Vaalan keskusta ovat 1:1. Km-kyltit ja jäljellä oleva matka näyttävät todellisen matkan. Mopolla ajetaan myös teiden ulkopuolella
(`vaala.gd maasto_ok`): metsässä, pellolla, suolla ja pihoilla, hitaammin pinnan mukaan (metsä noin 20 km/h, pelto 33 km/h,
suo 15 km/h) ja töyssyissä; puunrunkoihin törmätään. Veteen, rakennuksiin, pieniin esteisiin ja lavan aidatulle pihalle ei
ajeta: niiden reunalla mopo liukuu kuin reunakiveä vasten. Auto pysyy teillä. Kajaanissa mopo kulkee kaduilla ja hitaammin nurmilla ja pihoilla. Mopon selästä nousee jalan F:llä ja takaisin samalla. Taksia mökille ei ole.

- **Liikenne ja rata:** teillä on liikennettä (henkilö- ja pakettiautoja: Saab, Lada, Volvo ja alkuperäisen Normipäivän Hyundai Pony), ja autot hiljentävät ajoissa tiellä
  seisovan tai hitaasti ajavan pelaajan taakse, mutta juuri auton eteen ei kannata hypätä. Radalla kulkee juna (punainen Dv12-dieselveturi ja sinisiä VR:n vaunuja, yksi niistä ravintolavaunu): radalla ei kannata seistä,
  koska liikkuva juna tappaa. Seisovan junan läpi ei kävellä eikä ajeta. Radan alikulut ovat betonisiltoja.
- **Poliisin moporatsia:** mopomatkalla poliisi pitää välillä ratsiaa tien varressa (iltaisin useammin). Ratsupoliisi
  Roivainen viittaa mopon sivuun, ja edessä on puhalluskoe ja mopon tarkastus. Vaalan poliisiasema on Oulujoen sillan
  Vaalan puoleisessa päässä, ja siellä päivystää Janttu.
- **Getaway-video Vaalassa** (#77, `rikos/getaway.gd`): K-marketin pihalla Reiska tekee kameratelineen peltilevystä (3 mk)
  ja lainaa isänsä pilottilasit. Kamera ostetaan Kajaanista (Kimmo). Kuvaus alkaa Vaalantieltä K-marketin kohdalta:
  n. 1,4 km tietä, 8 rengasta, puolivälissä partio. Valeasussa myös Roivaisen tutka ohittaa kuskin ("ei tunnistanut").
  Valmis otto: Vaalan kasetti ja legendaarinen hetki "Getaway Vaalassa" (`getaway_vaala`). Testi `--scene=getaway_vaala`.
- **Temppuvideot ja paikallinen VHS-kuuluisuus** (#103, `rikos/temput.gd`): kun pelaajalla on Kimmon videokamera, Reiska
  ehdottaa temppuja (ilman kameraa niitä ei tarjota). Temppuasuksi tarvitaan oma hupihattu päähän (Ailin kirppispöytä); tempun
  oma hattu antaa lisärepliikin. Kuvaaja seisoo paikallaan VHS-C-kamera
  (`videokamera.gd`) silmillä, oikea käsi hihnan alla ja vasen rungon alla, ja kääntyy pelaajan perässä (zoom kohteen etäisyyden
  mukaan), etsimessä STBY, lähtölaskenta, REC ja aikakoodi.
  - **Mummoslalom** (K-marketin piha, sankkokypärä): mopolla tötsiltä niin lujaa penkin editse, että mummot suuttuvat ja kaksi
    kettukarkkia lentää, osumatta ja rollaattorimummon kepin ulottuville menemättä (2 m), ja 22 m:n päähän 15 sekunnissa.
    Reitti valitaan vapaaksi (autot, puut, Reiska). Reiska kuvaa.
  - **Laiturihyppy** (Oulujärven lavan venelaituri, kaljakypärä): Reiska siirtyy laiturin T-päähän; puhe "REC!" ja pelaajan
    hahmo juoksee laiturin päähän. Väli viimeisellä 1,2 metrillä = hyppy (laskettu kaari, n. 3,6 m, roiske ja polskiminen),
    liian aikaisin = "Jänistit!", ei painallusta = mahalasku. Kuva näkyy Reiskan etsimestä.
  - **Kaljakorikeinu** (#110, Oulujärven lavan venelaituri, kalahattu): Reiska kuvaa laiturin T-päästä; puhe "REC!". Pelaaja
    seisoo kolmen kaljakorin pinon päällä, ja uusi kori lentää jalkojen alle 3,5 s:n välein seitsemään asti. Pino on
    käänteinen heiluri (tuuli ja oma huojunta työntävät, korkeampi pino kaatuu herkemmin): kallistusta vastaan painetaan
    vasen/oikea, mittari näyttää kallistuksen. Rajan yli pino kaatuu ja pelaaja loikkaa järveen (otto pieleen, uusi yritys heti).
  - **Ostoskärryralli** (#110, `rikos/temppu_karry.gd`, K-marketin piha, foliohattu): kärrypoika Kake tuo ostoskärryn
    lähtötötsille ja Reiska kävelee pihan päähän kuvaamaan. Jalan tötsillä REC: pelaaja istuu kärryn korissa polvet
    koukussa, Kake työntää vauhtiin (1,3 s) ja päästää irti. Kärry rullaa suoraa linjaa parkkiruutujen editse (haetaan
    vapaaksi: ei autoja, puita eikä tolppia, yli 5 m mummojen penkistä) ja pelaaja nojaa vasen/oikea viiden tötsäportin läpi, jotka ovat
    vuorotellen linjan eri puolilla; vispaava etupyörä vetää sivulle. Kuva tulee Reiskan etsimestä linjan päästä, ja
    ohjaus on kuvan suuntainen; mittari näyttää kärryn ja seuraavan portin. Tötsään osuminen, portin ohitus tai linjalta
    karkaaminen kaataa kärryn ja pelaaja lentää asfaltille (otto pieleen, uusi yritys heti).
  - **Patsaan hatutus** (#110, `rikos/temppu_patsas.gd`, Kajaani, Rambo-peruukki): Video-Kainuun Kimmo tarjoaa tempun, kun
    hän on kopioinut Vaalan kasetin (sankkorallia ei tarvita). Elias Lönnrotin patsaalle (Brahenkadun puistikko)
    laitetaan liikennetötsä päähän, ja Kimmo kuvaa patsaan edestä. Patsaan takana kävelee konstaapeli edestakaisin.
    Hyppynäppäin pohjassa hahmo etenee (hiipii jalustan viereen, loikkaa jalustalle, nostaa tötsän patsaan päähän), ja
    näppäin päästetään irti, kun konstaapeli pysähtyy ja kääntyy (0,6 s ennen katsetta; ruudun silmämerkki vihreä,
    keltainen, punainen). Liike katseen aikana = "Alas sieltä!" ja otto pieleen (uusi yritys heti); nauhaa on 50 s.
    Tötsän paikka lasketaan patsaan pään pinnasta, ja tötsä jää patsaan päähän oton jälkeen (ei tallenneta).
  - **Mopon keulinta** (#110, `rikos/temppu_keulinta.gd`, Vaalantien suora, Pappa-Tunturin sarvet): Zabukin mopopojat
    sopivat tempun, ja Tunturi-Jani menee kuvaamaan kiihdytyssuoran pientareelle (paikka haetaan niin, että koko linja
    näkyy). Mopolla lähtötötsille ja REC: oma mopo jää lähtöön, ja otossa pelaajan näköinen kuski ajaa pelin omalla
    mopomallilla tien keskiviivaa; mopo kiihdyttää itse (8 m/s), ja liikenne on pysäytetty oton ajaksi. Eteen-näppäin on
    kaasu: pohjassa keula nousee takapyörän akselin ympäri, päästettynä laskee, ja töyssyt heiluttavat. Keulan pitää pysyä
    vihreällä alueella (25–55°) yhteensä 6 s ennen maalitötsiä (80 m); kulmamittari, kertymä ja matka näkyvät ruudulla.
    Yli 70° mopo nousee pystyyn, kuski putoaa satulasta taakse selälleen ja mopo kaatuu kyljelleen; keula 3 s maassa tai
    matkan loppuminen kesken = pieleen (uusi yritys heti tötsiltä).
    Onnistuneesta otosta Temppukasetti (Kajaani) reppuun.
  - **Tynnyrissä alas mäkeä** (#110, Neittävä, kaljakypärä; `rikos/temppu_tynnyri.gd`): Nuojuankoskentien ja Pikku-Salmisen
    välinen rinne (harjalta maaliin n. 6,6 m pudotusta 23 m:n matkalla, MML:n korkeusmalli; kaista on hakattu
    puuttomaksi ja maali merkitty sahanpuruviivoin ja nauhaseipäin). Salmisen Sepi (keksitty hahmo) seisoo maalin alapuolella ja kuvaa pelaajan kameralla; puhe "REC!". Pelaaja makaa
    selällään ukin tervatynnyrissä (pää ja hattu suusta, sääret toisesta päästä) ja tynnyri vierii alas: vasen/oikea ohjaa
    kantojen ja kivien ohi, Väli jarruttaa kantapäillä (kengänpohjat kestävät 2,2 s). Rinne jatkuu maalissa, joten jarru
    pidetään pohjassa, kunnes tynnyri on paikallaan seipäiden välissä = purkissa; osuma esteeseen, linjalta metsään, pysähdys vasta rantapenkkaan tai vieriminen Pikku-Salmiseen = pieleen (uusi
    yritys heti). Toimii mopomatkalla Neittävän kartalla, kun Vaalan kartta on rakentunut taustalla.
  - **Rullalautailu linnan raunioilla** (#110, `rikos/temppu_rulla.gd`, Kajaani, sankkokypärä): Video-Kainuun Kimmo tarjoaa
    tempun, kun hän on kopioinut Vaalan kasetin. Paikka on Linnansillan itäinen jalkakäytävä linnan raunioiden kohdalla
    (REC-vihje linjan alussa sillan pohjoispuoliskolla), ja Kimmo kuvaa vastakkaiselta jalkakäytävältä sivusta. Hahmo seisoo
    90-luvun katulaudalla sivuttain polvet koukussa, ja lauta rullaa itse suoraa linjaa etelään (4,2 m/s) viiden esteen
    yli: kaljakori, autonrengas, sulkupuomi, liikennetötsä ja kaksi kaljakoria päällekkäin. Hyppynäppäin tekee ollien
    (laskettu lentorata, laki 0,85 m, lento 0,66 s); ruudun mittarissa este lähestyy lautaa, ja hyppy onnistuu, kun lauta
    on esteen vihreällä alueella (ikkuna 0,30 s ensimmäisellä ja 0,19 s viimeisellä esteellä, laskettu samalla
    osumafunktiolla kuin törmäys). Liian aikaisin, liian myöhään tai hyppäämättä lauta osuu esteeseen, kierähtää ympäri ja
    hahmo lentää esteen yli selälleen (otto pieleen, viesti kertoo syyn, uusi yritys heti). Kaikki viisi estettä =
    purkissa: Temppukasetti (Kajaani) reppuun.
  - **Ritarikiihdytys** (Zabukin mopopojat, 12-päkin ritarikypärä): kiihdytys Pakoputki-Peteä vastaan ilman panosta ja
    mainetta; voitto tai tasapeli riittää. Tunturi-Jani kuvaa maaliviivan pientareelta.
  - Onnistunut otto katsotaan heti VHS-toistona getawayn tavoin (`getaway.gd toista`): nimiruutu "NORMIPÄIVÄ ESITTÄÄ / TEMPUT"
    ja tempun nimi, sitten kuvaajan kuva; pelaaja (ja kisassa vastustaja) liikkuu nauhan mukaan ilman fysiikkaa. Ensimmäisestä
    Temppukasetti (Vaala) reppuun. Mielihyvä +5.
  - **Kasetti kiertää** (kuuluisuutta ei näytetä lukuna): 1) ensimmäinen temppu, Reiska vinkkaa Hannu-Matista; 2) Hannu-Matti
    (Vaalan videokerho, Zabukin ovella) kopioi nauhan; 3) Zabukin mopopojat ovat nähneet sen. Kustakin maine +1 kerran.
    4) (#110) Patsaan hatutuksen jälkeen Kimmo kertoo, että Kainuun Sanomien toimittaja kävi kojulla kysymässä patsaan
    hatuttajasta (maine +1 kerran, `temput.gd lehti`), ja torin mummot puhuvat lehtijutusta. Portaat 1–3 (`askel`) ja
    sankkorallin legenda ovat ennallaan; porras 4 ei vaadi sankkorallia. Toimittajan käynti on keksitty.
- **Siitari (Hotelli-Ravintola):** pääovi päädyssä harjakattoisen katoksen alla (tammiset lasipariovet, puoliverhot, lyhdyt,
  ruokalista ja kukkatynnyrit, `vaala_liikkeet.gd siitari`), tien puolella lautakantinen kesäterassi muovituoleineen ja punaisine
  aurinkovarjoineen (`terassi.gd`), hotellin ovelle asfalttipolku kuistin ohi, baari (auki 11–02, hotellin vastaanotto aina auki), karaoke ja tanssilattia sekä pajatso
  ja hedelmäpeli. Pajatso (`pajatso_game.gd`, RAY:n markan kone) pelataan pelimaailmassa koneen edessä: markka syötetään kaapin
  päältä, sormi jännittää kyljen tapin ja kolikko lentää rakoihin (peukalotuki, saatto, tönäisy tilt-riskillä). Voitto tulee
  rakojen kolikkoputkista maksuvivusta kouruun; tyhjä putki ei maksa. Vitonen vaihtuu markoiksi koneen omasta vaihtokoneesta
  (5 x 1 mk). Kolmannesta tiltistä
  lentää ulos. Lähellä olevat asiakkaat ja isäntä huutelevat neuvoja.
  Hedelmäpeli (`hedelmapeli_game.gd`, RAY:n Potti) pelataan samoin koneen edessä. Panos 1–5 mk avaa yhtä monta voittolinjaa, ja
  kolme samaa linjalla voittaa (7-7-7 on 150 mk; kirsikka maksaa jo vasemmalla rullalla). Tappion jälkeen yhden tai kaksi rullaa voi
  lukita (1, 2, 3), ei kahdesti peräkkäin, ja pyörivät rullat voi pysäyttää. Voiton voi tuplata: pieni 1–6 tai suuri 8–13,
  seiska vie aina, enintään 100 mk asti. Voitonmaksusta markat putoavat kouruun, josta ne kahmaistaan. Kone on aluksi varattu:
  Elsa ja hänen miehensä antavat vuoron kysymällä. Lauantaisin pajatsolla pelaa kaksi utajärvistä, jotka
  haastavat riitaa (Street Fighter -tappelu pihalla). Jukeboksissa (50 snt/biisi) on iskelmiä (78-levyt), Saapasjalkojen
  biisejä ja ysäreitä; väärä biisi suututtaa utajärviset tai hedelmäpelin miehen. Hotellissa voi yöpyä.
- **Siitarin pitsahaaste (`pitsa_game.gd`):** Siitarista saa kylän parasta pitsaa. Salin keskipöydässä (piste "pitsa")
  kokki tuo 45 cm perhepitsan (kinkku, salami, ananas, tuplajuusto; 8 siivua), ja se on syötävä puolessatoista
  minuutissa. Haukku (E) täyttää suuta, ja suu tyhjenee nielemällä; liian iso suullinen yskittää 2 s. Maha täyttyy
  syödessä, ja yli puolillaan oleva maha hidastaa nielemistä. Kokis (välilyönti, 4 kulausta) huuhtoo suuta. Voittaja syö
  ilmaiseksi, saa mainetta ja pääsee takaseinän sankaritaululle: pelaajan polaroid tulee neljän vanhan sankarin viereen
  (`tools/pitsa_polaroidit.gd`), ja paras aika ja nimi tallennetaan (alkuperäinen ennätys Rane 1.12); muuten pitsa maksaa 16 mk ja loput lähtevät foliossa. Kerran päivässä, vain baarin aukioloaikana. Syöty määrä
  vie nälkää, ja yli kuusi siivua väsyttää.
- **Karaoke (`karaoke_game.gd`, `laulu_game.gd`):** kaikissa karaokepaikoissa lauletaan samalla tavalla: Siitarissa (myös
  Helenan duetto ja tuparien ilta), Pitkän Tanelin takasalissa ja karaokeillassa naisen olohuoneessa. Baareissa kappale
  valitaan ensin (W/S ja E): paikan oma kappale (säestys ja lauluääni syntetisoidaan) tai "Seppo on kova mies" ja "Kajaanin
  kaduilla" (`oulujarvibiisit.gd`: oikea säestys ensimmäisen kertosäkeen loppuun).
  Sanat kulkevat sävelviivana, hiiri tai W/S nostaa ja laskee ääntä ja välilyönti tai hiiren nappi laulaa. Vireessä
  kuuluu biisin oma laulu, ohi laulettuna se vääntyy yhtä paljon väärään. Ilmaa riittää noin 7 sekunniksi, joten säkeiden
  välissä pitää hengittää. Säe arvioidaan ("Vireessä!", "Ihan jees", "Korvat soi..."), ja kolme hyvää peräkkäin saa salin
  raikumaan: valot, yleisö huutaa, Siitarissa Sinikka tanssii, ja säkeistä saa lisäpisteitä. Yksi tuoppi vakauttaa äänen,
  useampi saa sen vaeltamaan ja nikottelemaan. Olohuoneessa kaverit laulavat omat vuoronsa tekoälyllä.
- **Zabuki ja tori:** Siitarin ohi Vaalantie vie kaakkoon torille (Zabuki matkakeskuksen eteläpäädyssä torin laidalla: olut ja
  hampurilaiset, mopopojat, Pakoputki-Pete), ja Asematie vie asemalle. Kunnantalon vieressä punaisen matkustajakodin takasiivessä on Gasthaus (yöpyminen 10 mk, aamukahvi kuuluu
  hintaan; emäntä vihjaa seuraavista paikoista). Vaalantie 13:ssa Siitarin länsipuolella on Antiikki Kirppis (valkoinen peltitalo näyteikkunoineen) ja torin laidalla keltainen puinen hallitalo; matkustajakodin vieressä Vaalan Tekstiili ja sen vieressä Kalevan liiketalo (Tapiola, metsänhoitoyhdistys, parturit; katukuvien 2009 mukaan). Zabukin parkissa seisovat autot, ja kioskilla voi hengailla illalla.
- **Vaala–Jaalanka-ralli** (`ralli_game.gd`, `ralli_vastus.gd`, `ralli_maailma.gd`, `ralli_ihme.gd`, `ralli_piste.gd`): torin laidalla
  Asematien varressa voi haastaa Sivikki-Timon ja Hevari-Teron (20 mk, klo 9–21). Kilpaa ajetaan rinnakkain 14 km oikeaa tietä:
  Asematie, Vaalantie ja valtatie 22 Jaalankaan Ravintola Ihmeen pihaan (OSM, MML:n korkeusmalli ja maastotietokanta,
  laserkeilattu metsä, 120 oikeaa taloa). Ensimmäisenä perillä voittaa, eikä aikasakkoja ole: paali hidastaa, ja tielle nostettu
  auto seisoo 3 s. Vastassa on Timon punainen Honda Civic, joka ajaa hidasteiden porteista, ohittaa ja kolisee kylkeen. Omat autot ovat
  amis-viritettyjä kuten Kajaanin pillurallissa (`Vehicles.tuunaa`): Lada 1600 (takaveto, kevyt), Volvo 240 Turbo (tehokas,
  raskas) ja Saab 900 (etuveto, vakaa). Automankassa soivat Timon biisit basso korostettuna (Q vaihtaa), ja Civicistä kuuluu ulos
  jumputus. Suorilla on heinäpaalihidasteita (nopea, tiukka ja kapeikko). Ajetaan ohjaamosta (V vaihtaa kameran), ja Santtu lukee
  nuotit: nuoli ja luku 1 (jyrkin) … 6 (loivin). Ohjaamossa on kunkin auton oma kojelauta, jonka mittarit näyttävät nopeuden ja kierrokset. Hirvi voi ylittää tien. Voitosta 150 mk ja legendaarinen hetki "Jaalangan ihme";
  oma ennätys tallentuu. Humala heiluttaa rattia. Maalin jälkeen kuva Ihmeen pihasta; paluu torille, kello +75 min.
  - **Ravintola Ihme** (Kajaanintie 1184, perustettu 1989–1990): pohja OSM:stä ja maastotietokannasta, ulkonäkö ravintolan
    kesäkuvasta: tummansiniharmaa pystylauta, valkoiset listat, IHME-katos, sininen ovi ja iso lasikota piippuineen. Kuva on
    2020-luvulta, joten 90-luvun väri ja kota ovat arvioita.
  - **Vaalan hautausmaa ja siunauskappeli** (Kajaanintie, `ralli_kappeli.gd`): tumma hirsikappeli noin 90 m tiestä mäntyjen takana,
    parkkipaikka tien varressa. Jyrkkä ruskea peltikatto, valkoinen kuisti säleikköineen, lasiovi ja kolme ristin muotoista ikkunaa
    kuvasta (2011), mitat laserista, hautarivit ja hiekkapiha ilmakuvasta 2010. Pohjoispään matalan siiven julkisivu on arvio.
- **Kiihdytys:** Zabukin pihan mopopojat haastavat kiihdytykseen Vaalantien suoralla (Tunturi-Jani 5 mk tai Pakoputki-Pete
  20 mk); kolme punaista, vihreä ja ajo. Janilla on punainen sporttimopo ja Petellä keltainen krossimopo, samat kuin
  Zabukin pihassa. Pelaajan oma mopo on vanha punainen Pappa-mallinen (mallit `docs/muoto.md`).
- **K-Market Tervaportti:** Siitarin vieressä Vaalantien varressa. Kaupasta saa kuutosen, grillimakkaran ja tulitikut, ja
  vasemmalla seinällä on Alkon hylly (Koskenkorva). Pankkiautomaatti (Otto., 20 mk kerran päivässä, joskus oikuttelee)
  on kaupan seinällä (toinen Otto osuuspankin seinässä, sama päiväraja). Maksamatta ulos juoksemalla (juoksukaljat) kauppias lähtee perään ja nimismies tulee
  jalan. Kaupan edustan penkillä istuu kaksi mummoa, ja vieressä seisoo kolmas rollaattorinsa takana keppi kahvassa.
  Pihan perällä on iltapäivisin marjanostaja (ks. Marjat ja sienet).
- **Lotto:** K-Marketin kassan vieressä on Veikkaus-piste (sininen teline, VEIKKAUS-kyltti). E avaa 3D-pelin, jossa pelaaja ottaa omin
  käsin kupongin lokerosta ja kynän kuulaketjusta. Ruudukkoon A vedetään pystyviiva seitsemään numeroon 39:stä: kynä liikkuu hiirellä tai
  liikenäppäimillä, E vetää viivan ja Q arpoo loput. Merkkiä ei voi kumittaa: E merkityn numeron kohdalla rypistää kupongin, ja muut numerot
  siirtyvät uuteen. Jonon harmaapäät ja myyjä neuvovat. Valmis kuponki (2,50 mk) maksetaan kassalla. Arvonta on lauantaisin klo 20.45
  Siitarin telkkarista (20.30–22): pelaaja katsoo arvontaa, osumat näkyvät omalla rivillä, ja voitto maksetaan heti (4 oikein 6 mk,
  5 oikein 45 mk, 6 oikein 1 200 mk, 6+1 15 000 mk, 7 oikein 250 000 mk). Katsomatta jäänyt kuponki tarkistetaan Veikkaus-pisteellä.
  Arkena telkkarista tulee muuta.
  Jos ajat mopolla lujaa vierestä, mummot heittelevät kettukarkkeja (osuma horjauttaa), ja maahan jääneet karkit voi
  poimia jalan. Rollaattorimummon eteen ei kannata mennä: hän huitaisee kepillä, ja osuma päähän on kuolema.
- **Rautatieasema:** keltainen puuasema (punainen peltikatto, laituri ja katos). Kadun puoleisesta ovesta (E) pääsee
  odotussaliin: ruutulattia, rimapenkit, suljettu lippuluukku, kaakeliuuni, säilytyslokerot, kahviautomaatti (1 mk). Penkeillä notkuvat juopot ja
  narkkarit (Nisse ja Jonna) pyytävät viinahörppyä (kalja, Koskenkorva tai pontikka), ja hörpyn jälkeen kerrotaan
  rahakätkön paikka (merkki minikarttaan; radan varressa pölkkypinon alla on 100 mk). Junat eivät enää vie minnekään
  ("Ei vuoroja"), mutta laiturille pääsee ja siellä voi katsella ohikulkevia junia. Aseman vieressä on vanha
  makasiini (Rasvanappi, ks. alla).
- **Apteekki:** Sahanrannantien ja Vaalankurkuntien kulmassa (Vaalankurkuntie 1, Sahanranta; apteekki oli siellä 90- ja
  2000-luvulla ja muutti Vaalantie 19:ään n. 2019) (vihreä APTEEKKI-kyltti). Tiskiltä saa käsikauppalääkkeitä (Burana,
  Panadol ym.), ja takaovesta (teräsovi kurkistusluukulla) myydään reseptilääkkeitä ilman reseptiä (Oksikodoni 249 mk,
  Pervitiini 199 mk), kun luukulle koputtaa ja hoitaja on paikalla. Apteekin vieressä on klaffipöytä (ks. Huumekauppa).
- **Vaalan Karhun urheilutalo (Niskantie 2 / Kolehmaisentie 12):** keskustan luoteisreunalla Niskantien varrella (OSM:ssä
  "Seurantalo"; kunnan sivujen mukaan urheilutalo). Edessä parkki ja pyörateline. Iltaisin klo 19–23 on nuorisodisko: pihalla teinit seisoskelevat ryhmissä (tytöt ja pojat
  erikseen), ovi vie hämärään saliin, jossa pyörivä peilipallo ja värivalot valaisevat tanssilattiaa. Tytöt tanssivat
  keskellä ryhmänä ja pojat kiertävät rinkiä kävellen (välillä pysähtyen juttelemaan), seinillä on teinejä, takaseinällä
  DJ-pöytä kaiuttimineen, oikeassa takanurkassa kahvio (limsa 2,50 mk) ja ovella kaksi Karhun valvojaa. Päivällä ovi on kiinni.
  Ulkoasu käyttäjän kuvista ja laserkeilauksesta 2022: korkea beige peltisali loivalla harjakatolla, matalat osat
  punaisin räystäslistoin ja punapilarinen katos.
- **Salibandyilta urheilutalolla** (#111 idea 8, `salibandy_game.gd`, `main.gd _start_salibandy`): ennen diskoa klo
  17–19 on Vaalan Karhun salibandyvuoro (ilmoitus oven lasissa; ovella lukee silloin "Karhun salibandyvuoro: mukaan
  peliin"). Vuorolta puuttuu yksi, ja pelaaja pääsee keltaisiin kolmanneksi: kolme kolmea vastaan puulaaki Uittoa
  (punaiset) vastaan pienpelimaaleihin ilman maalivahteja, ottelu kestää kolme minuuttia. Oma 3D-lavastus: liikuntasali
  (parketti, puolapuut, koripallotelineet, yläikkunat, tulostaulu, katsojia penkillä), kaukalo 20 x 11 m valkoisin
  laidoin ja viistetyin kulmin, kamera sivulta ylhäältä seuraa palloa. Pelaaja liikkuu suuntanäppäimillä ja juoksee
  juoksunäppäimellä (kunto kuluu). Pallon kanssa toiminto (E) laukoo kohti maalia ja hyppy (välilyönti) syöttää
  kulkusuunnan puoleiselle kanssapelaajalle; ilman palloa E yrittää riistoa (enintään 1,25 m:n päästä, onnistuu noin
  joka toinen kerta) ja hyppy pyytää syöttöä. Pallo kimpoaa laidoista, kova laukaus voi kimmota pelaajasta, ja maalin
  jälkeen aloittaa päästänyt joukkue keskeltä. Tekoäly kuljettaa, väistää, syöttää paineen alla ja laukoo noin 6 m:n
  sisältä; puolustaessa lähin prässää ja pakki pysyy maalin edessä. Vuoro vie 45 min kellosta, kerran päivässä, ei
  humalassa (yli 0,3). Ei rahaa: stressi helpottaa (+0,1), vireys −0,15, voitosta moraali +0,12 ja maine +1,
  tasapelistä moraali +0,05; kesken lähteminen (F) nolottaa. Keksittyä: vuoro, sen ajat, joukkue Uitto, pelaajien nimet
  ja salin sisustus (sisäkuvaa ei ole); siitä, pelattiinko urheilutalolla 90-luvulla salibandya, ei ole lähdettä.
- **Keskustan tiet ja talot oikean kartan mukaan:** keskustan portin itäpuolella (alikulun ja joen jälkeen) kaikki OSM:n
  kadut ja talot ovat oikeilla paikoillaan Siitarin ympärillä noin 640 m:n säteellä (Niskantie, Koulutie, Käpytie, Ratatie,
  Järvikyläntie ym.), eikä pelaaja ole enää sidottu 150 m:n käytävään reitin ympärillä. Pelin omat paikat (Zabuki, torin
  Gasthaus, K-Market, kunnantalo, kirkko, apteekki) pysyvät suunnitelluilla paikoillaan; joen ylitys ja itäranta portille
  ovat edelleen tiivistettyjä, joten terveysasema on siirretty sillan taakse. Tiivistys on muuten vain mökiltä Vaalaan
  johtava tie.
- **Kunnantalo (Vaalantie 14, 90-luvun asu; `vaala_kunnantalo.gd`):** vanha kunnantalo (purettu 2025) OSM-pohjalla ja
  laserkeilauksen 2022 korkeuksin, julkisivu Vaalantielle: keltainen kaksikerroksinen etuosa ja siipi punaisine
  aumakattoineen, päätykolmio ja kahden kerroksen lasierkkeri, alakerran lasiseinä, valkoinen tasakatos ja punaiset
  lasiovet luiskineen, keltainen torni antenneineen, punainen ullakkolappeen ikkuna sekä takana valkoinen viisikerroksinen
  osa harjakattoineen ja tiilipiippuineen. Edessä asfalttipiha kääntöympyrineen, kyltti VAALA KUNNANTALO VAALANTIE 14,
  pallovalaisimet ja Laskumies; korkean osan edessä parkki. Esikuvat: Ylen kuva 2014 ja käyttäjän kuva. Testi
  `--scene=vaalan_kunnantalo`.
- **Kylänraitti (Vaalantie; `vaala_raitti.gd`):** matkustajakoti (Vaalantie 16, punainen puutalo kärrynpyörineen ja
  markiiseineen, käyttäjän talvikuvat ja Commons 2008), Osuuspankin talo (Vaalantie 19, käyttäjän katukuvat:
  tummanruskea pankkiosa ikkunanauhoineen, kolme sinistä markiisia, katolla OSUUSPANKKI ja antenni, kolme lipputankoa,
  sisäänkäyntisyvennyksessä lasiovet, digitaalinen kello ja keltainen Otto-automaatti, itäpäässä beige tiiliosa
  OP-merkillä, länsipäädyssä tiiliseinä khakivöin ja rinteeseen paljastuva kellari; automaatista voi nostaa kuten K-Marketin Otosta, sama 20 mk päivässä), punatiilinen liiketalo (i-kyltti), Vaalantie 3 (tiilitorninen toimistotalo pyöreine
  ikkunoineen) ja K-Rauta (Vaalantie 4, keltainen halli ja myymäläosa, K-RAUTA-pylväs). Testi `--scene=vaalan_kunnantalo`.
- **S-market, Kolehmaisentie 1 (`vaala_liikkeet.gd smarket`):** Commons-kuvan 2019 mukaan: valkoinen levyseinä, vino katto
  punaruskeiden liimapuupilarien varassa, siniset ristisiteet, lasinauha, puukatokset ovien yllä, S-MARKET katolla,
  kärrykatos ja penkit. Sisälle ei pääse. Muiden nimettömien liiketalojen näyteikkunoista näkyy myymälä hyllyineen
  (`shaders/nayteikkuna.gdshader`), ja perusovissa on peilit, lasi, vedin ja valaisin. Testi `vaala_julkisivut.tscn`.
- **Kiertotie (`vaala_kiertotie.gd`, katu `tools/vaala_kiertotie.py`):** 70-luvun omakotitalot Kiertotie 3:n katukuvan
  (käyttäjä) ja laserin mukaan: matala loiva peltiharjakatto, pystylaudoitus, leveä tummanpunainen räystäslauta ja
  puitteet, yksi yhtenäinen katto (laser: harja 3,7–3,8 m, räystäät 3,0–3,2 m, räystäs 0,9 m seinien yli); kadulta
  oikealta vasemmalle ohut lautainen suojaseinä, autokatos (sivuseinässä keltatiiliosa ja ovet), pieni ikkuna, kaksi
  isompaa, ulko-ovi pienessä syvennyksessä ja vielä yksi ikkuna (käyttäjän kuvaus); mustat peltipiiput. Katu puuttui
  reitin OSM-otteesta, joten sen talot karsittiin aiemmin pois. Testi `--scene=vaalan_talot` (`_kiertotie3`).
- **Julkiset talot (`vaala_talot.gd`, OSM-pohjat ja laserkeilaus 2022):** kirkko (Järvikyläntie 3; Dag Englund 1961,
  laajennus ja kellotorni Matti Leiber 1988): valkoiset matalat osat, kirkkosalin kattoikkunanauha, kaari-ikkunat,
  pergola ja erillinen kellotorni jyrkkine peltihuippuineen. Terveyskeskus (Kolehmaisentie 5): valkoinen tiili tummin
  saumoin, kapeiden ikkunoiden nauha, tumma räystäs, katolla ruskea lautaverhottu konehuone, piippu ja kattokuvut, VAALAN
  TERVEYSKESKUS ja vaakuna, kaksi katoksellista ovea ja asfalttipiha; rinteessä itäsiipi on porrastettu ja lännessä näkyy
  kellarikerros. Ala-aste Alatalo (Koulutie): keltatiilinen, punainen peltikatto,
  punatiilipaneelit, lasitettu porraskäytävä. Yläaste (purettu 2012) koulukeskuksen vieressä: keltainen tasakattoinen,
  porrashuone kelloineen. Vesitorni veturitallin päässä. Vuoden 2012 yhtenäiskoulu ei ole pelissä. Urheilutalo kuvien ja
  laserin mukaan (korkea beige peltisali, punaiset räystäät, punapilarinen katos). Asema Commonsin kuvien mukaan
  (keltainen pystylauta, haalistunut punainen aumakatto, kolme kolmiokattolyhtyä kummallakin lappeella, tiilipiiput,
  laiturikatos vain keskiosan kohdalla). Veturitalli: loiva peltikatto valkoisella otsapellillä, tiilipilasterit,
  isot ruutuikkunat. Testi `--scene=vaalan_talot`.
- **Talojen aikakausi (`vaala.gd` MYOHEMMAT_IDS ja PURETUT, V-99, V-105):** talot ovat sekoitus 90-lukua ja 2000-luvun alkua.
  Ikä on rakennusrekisteristä: noin vuodesta 2008 alkaen valmistuneet jäävät pois. Sittemmin purettuja on palautettu:
  Vaalantie 6:n matala liiketalo, Käpytien pieni omakotitalo, vuoden 1947 talo Uiton lahden lähellä, koulukeskuksen toinen
  talo (kaksikerroksinen siipi ja matala siipi), ammattikoulun pihan L-varasto ja vaja, rantavaja ja iso vanha talo torin
  eteläpuolella. Paikat, mitat ja katot ovat kartoista, ortokuvasta 2010 ja laserista 2011, julkisivut arvioita (ei kuvia).
  Matkakeskus on vuodelta 1994. Lähteet talo kerrallaan: `tools/kartta/LUEMINUT.md` "Rakennusrekisteri".
  Kuvat `--scene=vaalan_talot` (`_vaalantie6`, `_kapytie`, `_ylhaalta`-versiot) ja `vaala_aikakausi.tscn`.
- **Kunnantalo, kirkko ja koulu:** kunnantalo on Vaalantien ja Ratatien välissä Siitarin kaakkoispuolella, ja kirkko
  Järvikyläntien varrella (valkoinen seurakuntakeskus, kirkkosali ja kellotapuli). Vaalantie alittaa radan keskustan
  länsipuolella (alikulku).
- **Patsaat (ennen vuotta 2000; `vaala_patsaat.gd`, paikat Wikidatasta ja OSM:stä 1:1):** Laskumies (Tauno Seppänen
  1984) 90-luvun paikallaan kunnantalon edustalla Vaalantien varressa, mäntyjen keskellä matkustajakodin (Vaalantie 16)
  länsipuolella: pronssinen koskenlaskija koppalakissa istuu koskiveneen peräosassa (vene on katkaistu miehen jalkojen edestä) ja pitää
  kaksin käsin melaa, joka kulkee vasemman kyljen ohi laidan yli veteen. Vene on pyöreässä kuivakiviseinäisessä
  vesialtaassa, katse länteen kunnantalon ovea kohti (Wikipedian kuva 2022 ja
  hannuasikainen.fi; vuoden 2025 aukio uuden viraston edessä ei ole pelissä). Aseman länsipuolella vanhan
  veturitallin kääntöpöydän luona muistomerkkiveturi Tk3 nro 1112 (Lokomo 1944; paikalla ainakin vuonna 2000,
  vaunut.org): musta kattila, kipinänsieppaajapiippu, harmaat domet, punainen puskinpalkki, tenderi halkohäkkeineen,
  keula kivireunaista kääntöpöytämonttua kohti, jonka ruosteinen silta on jäänyt vinoon. Ranta-Rosvo on Neittävällä
  (ks. Paapelin mökki). Luettelon muut teokset ovat Säräisniemellä ja Manamansalossa (kartan ulkopuolella) tai
  2000-luvulta (Jättiläinen 2011, Kierrot ja Näkijä 2024); Isa Aspin muistokivi (1998) puuttuu (docs/avoimet-viat.md).
  Ahmalan pihapiiri Jylhämöntien varressa (`vaala_ahmala.gd`): talvisodan pommituksissa 1940 tuhoutuneen matkailuhotellin
  (1926–1940) muistomerkki, ruosteiset pommin jäänteet kivellä (Commons; pystytysvuosi ei tiedossa), hotellin kivijalka
  kellarin suuaukkoineen, 1800-luvun keltainen asuinrakennus (punainen tiilikatto), suuri punamultainen makasiini, 1940-luvun kivitalli, pihasauna ja kesäteatterin puinen katsomo nurmirinteessä (käyttäjän kuvat) (Vaalan kunnan
  Lumman lenkki -esite). Testi `--scene=vaalan_patsaat`.
- **Lama:** Siitarin lounaispuolella on työvoimatoimisto, jonka ovella jonottaa kuusi ihmistä ("Sahalta..."): aamulla 8–12
  kesäduuni (rantojen siivous 4 h, 28 mk). Näytöksessä 2 ensimmäisellä jonotuskerralla virkailija antaa Kajaanin paperitehtaan
  käyntikortin (sijaisuudet, luku 4, docs/tarinarunko.md).
- **Satama ja Sahanranta:** Sahanrannantie vie satamaan ja Uitontie Uiton saunalle (hirsisauna Oulujoen uiton jäljiltä, löylyt ja
  uinti välianimaationa). Satamassa laiturin juuressa E ajaa **muskeliveneen** vesille: W/S kaasu (huippu n. 60 km/h),
  A/D ohjaa, E nousee laiturille (aja ensin laiturin viereen ja hidasta). Vene pysyy vedessä ja pysähtyy kartan reunalle.
  Järvelle ajetaan kahden kivisen aallonmurtajan välistä; niiden harjaa pitkin pääsee kävellen tai mopolla kärkeen asti.
  Vene on 80- ja 90-luvun vaihteen lasikuituinen pikavene "Muskeli 700" (keksitty merkki) ja 300-hevosvoimainen V8-perämoottori:
  kaareva tuulilasi, mittaristo, jonka nopeus- ja kierroslukumittari elävät, kuppi-istuimet ja takapenkki. Kuski pitää
  vasemman käden ratilla ja oikean kaasuvivulla. Laiturissa vene on köysissä pollareihin.
  **Muikunverkot:** pääsillalla seisoo Aarne (oranssi paita) verkkokasan ja kalalaatikon vieressä soutuveneensä kohdalla. Aamupäivällä klo 8–12
  (kerran päivässä) E vie hänen soutuveneellään verkoille: kolme verkkoa punaisine lippupoijuineen sataman edustalla.
  Poijun luona E aloittaa noston: verkkoa vedetään vuorokäsin (A ja D vuorotellen, sama käsi kahdesti lipsauttaa), ja
  laidan yli tuleva muikku irrotetaan E:llä jäälaatikkoon; jos vetää ohi, muikku putoaa järveen. Seassa on joskus ahven tai
  kiiski. Pohjaan takertunut verkko löysätään S:llä, väkisin vetäminen repii verkon ja kalat karkaavat. Laiturissa Aarne
  punnitsee saaliin ja maksaa 3,40 mk/kg. F pohjassa järvellä jättää verkot kesken ilman palkkaa.
  Sahanrannan teiden varrella on pientaloja, aittoja ja rantamökkejä.
  **Lintubongaus** (#111 idea 7, `lintu_game.gd`): Sahanrannan luontopolun eteläpäästä rantaan, jossa luontopolun kyltti
  tolpassa ("Lintujen tarkkailupaikka", pelin keksimä: lintutornia ei Sahanrannassa ole). Klo 5–22 kerran päivässä E nostaa
  kiikarin esiin: järvelle tulee kuusi lintua yksi kerrallaan (kuikka ui ja sukeltaa, kalalokki liitää kaartaen, kalatiira
  lepattaa ja syöksyy veteen, telkkäpari lentää matalalla ja laskeutuu, ja kolmasosana päivistä viimeisenä kalasääski,
  joka lekuttaa, syöksyy ja nousee kala kynsissä). Ensin kuuluu huuto (syntetisoitu) ja tekstitys suunnan kera, ja reunan nuoli näyttää suunnan.
  Katse hiirellä tai suuntanäppäimillä, hyppy-näppäin tai hiiren oikea nappi pohjassa kiikari silmille (8x); kun lintu pysyy kiikarin keskellä
  1,2 s, kuva tarkentuu ja muistikirja aukeaa: laji valitaan kolmesta (vasen/oikea, E). Väärä merkintä pyyhitään ja
  oikean lajin tuntomerkit kerrotaan. Lopuksi muistikirjan sivu; varmat lajit menevät bongauslistaan (tallentuu), hyvä
  reissu laskee stressiä ja kalasääski on oma ensikertansa. Ei rahaa.
- **Vaalihuoneen vahtimestari: EU-kansanäänestys 1994** (#111 idea 5, `vaalihuone_game.gd`, `main.gd _start_vaalihuone`):
  kunnantalon pääovesta (pihalla kyltti VAALIHUONE · EU-KANSANÄÄNESTYS · SUNNUNTAINA KLO 9–20) sunnuntaisin klo 9–20,
  kerran päivässä, ei humalassa. Oma 3D-lavastus: sali vaalihuoneena (vaalilautakunnan pöytä, vaaliluettelo, lippupino,
  leimasin, kaksi verhollista äänestyskoppia, sinetöity vaaliuurna, Suomen lippu), pelaaja ja lautakunnan puheenjohtaja
  pöydän takana, 14 äänestäjää jonossa (iltapäivällä ruuhka). Äänestäjä näyttää todistuksen (kortti oikealla alhaalla)
  ja vasemmalla on vaaliluettelon aukeama: toiminto antaa lipun, taakse käännyttää. Lipun saa, kun nimi on luettelossa
  ilman ennakkomerkintää ja henkilöllisyys selviää (todistuksessa sama nimi, tai lautakunta tuntee: Reiska ja
  Helvi-mummo tulevat ilman papereita). Käännytettäviä: alle 18-vuotiaat (eivät ole luettelossa), Säräisniemen
  äänestysalueen asukas, ennakkoon jo äänestäneet, vaimon passilla tullut isäntä ja paperiton tuntematon. Hyväksytty
  käy kopissa (verho kiinni), palaa pöydälle ja lippu leimataan hypyllä, kun heiluva leimasin on lipun kohdalla (siisti
  tai suttuinen leima), ja pudottaa lipun uurnaan. Virheet: lippu äänioikeudettomalle = vaalivirhe, äänioikeutetun
  käännytys = valitus, 18 s odottanut lähtee. Pisteet: oikea päätös 10, siisti leima 3; kiitettävä vähintään 88 %
  ilman vaalivirheitä, hyvä 60 %. Palkkio 35/28/20 mk, kiitettävästä maine +2, hyvästä +1; kello +120 min.
  Vaalisalaisuus: peli ei näytä, miten kukaan äänestää. Lopputaulussa illan radiouutisten tulos: koko maa kyllä 56,9 %,
  Kainuun lääni ei 64,45 % (en.wikipedia: 1994 Finnish European Union membership referendum). Keksittyä tai
  epävarmaa: Vaalan äänestyspaikka (kunnantalo on arvaus) ja sali (sisäkuvaa ei ole), henkilöt ja nimet, sääntöjen
  yksinkertaistus, leimausmekaniikka, palkkio ja se, että ohikulkija pääsee vahtimestariksi; pelissä ei ole kalenteria,
  joten vaalisunnuntai toistuu joka sunnuntai. Testi `--scene=vaalihuone`.
- **Kevätjuhla ja Suvivirsi Vaalan kirkossa** (#111 idea 20, `suvivirsi_game.gd`, `main.gd _start_suvivirsi`): kirkon
  pääovelta (Järvikyläntie 3) lauantaisin klo 9–12, kerran päivässä; muulloin ovi on lukossa. Koulun kevätjuhlassa
  Santtu on kanttorin ja lapsikuoron apuri (oma 3D-lavastus: kirkkosali, alttari, urut ja kanttori, lapsikuoro
  korokkeella, opettaja todistuspinon kanssa, vanhempia penkeissä ja Santtu kuoron päässä). Kolme vaihetta: (1) hae
  nuottikaapista virsitaulun numeron nuotit (571, vieressä 517 ja 577), (2) puhalla äänipillistä kuorolle alkusävel
  (a), (3) Suvivirren kolme säkeistöä: urut soittavat alkusoiton, nuotit liukuvat viivastolla soittoviivalle ja
  laulajan merkki pidetään nuotin korkeudella (ylös/alas). Nuotti on sävelessä, kun merkki on sen tasolla vähintään
  puolet kestosta; oma ääni kuuluu, joten väärä sävel riitelee urkujen kanssa. Lopuksi arvosana (kiitettävä vähintään
  85 % ja enintään yksi huti alussa, hyvä 60 %), opettaja jakaa todistukset ja seurakuntasalissa on kirkkokahvit
  (nälkä laskee, moraalia ja mainetta arvosanan mukaan, kello +1 h, ei rahaa). Virren sanoja ei näytetä; sävelmä on
  vanha ruotsalainen (1697) ja urut ja laulu syntetisoidaan. Esikuva: Suvivirsi (virsi 571 vuoden 1986 virsikirjassa)
  lauletaan koulujen kevätjuhlissa, tavallisesti kolme ensimmäistä säkeistöä. Keksittyä: että Vaalan koulun kevätjuhla
  pidettiin kirkossa, juhlan toistuminen joka lauantai (pelin viikko, kuten juhannus), kanttori, opettaja ja kuoro.
  Kirkkosali (`kirkkosali.gd`) on Muhoksen seurakunnan sivun sisäkuvan mukainen: valkoiset tiiliseinät, vasemmalle
  nouseva paneelikatto ristikoineen, kattoikkunanauha, matala sivukäytävä pylväineen, tumma laatta, punainen matto,
  teräsrunkoiset mäntypenkit, liimapuuristi ja pallokynttelikkö. Salin koko, alttarikoroke, kaide, saarnatuoli,
  virsitaulu ja urkujen paikka ovat pelin omat.
- **Kajaaninjoen ranta:** pohjoisrannan kadut kulkevat veden yllä tasaisella penkereellä, rantapolku alittaa Linnansillan
  eteläpään maatuen ja ensimmäisen pilarin välistä, ja Ämmäkosken sulun saarekkeelle pääsee Kalkkisillantieltä puista
  kävelysiltaa pitkin (paikka ja malli arvioitu, `kajaani.gd _sulkusilta`).
- **Sulkuvahdin apulaisena Tervakanavalla** (#111 idea 12, `sulku_game.gd`, `main.gd _start_sulku`): Kajaanissa
  Kalkkisillantien TERVAKANAVA-kyltiltä klo 12–16, kerran päivässä (kyltin alla lappu TERVANSOUTUNÄYTÖS KLO 12–16).
  Kesän tervansoutunäytöksessä Santtu on sulkuvahdin apulainen ja suluttaa kaksi tervavenettä Ämmäkosken sulusta: ensin
  tervatynnyrilastin alavirtaan ja sitten paluukuorman (suola- ja jauhosäkit) ylävirtaan. Oma 3D-lavastus: lautavuorattu
  sulkukammio, graniittilohkoinen kanava, kaksi tervattua puuporttia kääntöpuomeineen ja luukkuvipuineen, valkoiset
  säleaidat, katsojia, Lussitupa ja Linnansilta taustalla. Santtu juoksee kantta pitkin porttien väliä; portin luona
  toiminto työntää tai vetää portin puomista ja hyppy veivaa portin luukun auki tai kiinni. Sulun säännöt: portti liikkuu
  vain, kun vesi on sen molemmin puolin samalla tasolla (muuten virhe), luukkua käytetään portti kiinni, yläluukku
  täyttää ja alaluukku tyhjentää kammion (noin 5 s), luukkua ei saa avata toisen portin ollessa auki eikä molempia
  luukkuja pitää auki (virhe: vesi valuisi sulun läpi), eikä portti sulkeudu veneen päälle. Vene ajaa itse sisään ja
  ulos, kun portti on auki. Vasemman yläkulman leikkauskuva näyttää pinnat, portit, luukut ja veneet; sulkuvahti kulkee
  kannella mukana ja neuvoo seuraavan vaiheen, jos pelaaja jää miettimään. Arvosana ajasta ja virheistä (kiitettävä
  enintään 2:10 ja yksi virhe, hyvä 2:55 ja kolme, aikaraja 5 min), vaivanpalkka 25, 18 tai 10 mk, moraalia ja mainetta.
  Esikuva: kanava rakennettiin 1840-luvulla (lähteissä 1846 tai 1847) tervaveneille Ämmä- ja Koivukosken ohi, Ämmäkosken
  sulku kunnostettiin ja avattiin uudelleen 1984, ja kesäisin sulku avataan tervansoutunäytöksissä; ulkoasu Commonsin
  kuvista (ks. `docs/tekijanoikeudet.md`). Keksittyä tai epävarmaa: näytösten järjestäminen 90-luvulla ja joka päivä,
  kellonaika, sulkuvahti ja palkka, se että ohikulkija pääsee apulaiseksi, paluukuorma, veneen miehistö, porttien
  yksilehtinen rakenne ja mitat (kuvista ei näe lehtien määrää), ja etelän puolen aidan puuttuminen (jätetty pois, ettei
  se peitä kammiota). Lavastus ei vastaa pelimaailman kanavaa, joka on rinteessä ja jonka sulkuportit ovat kiinteät.
- **Oulujärven lava:** Pahalahdentien päässä niemen kärjessä valokuvien (2009) mukaan: siniharmaa lautatalo
  (järven puolella punainen), vaalea peltikatto, jääkarhun kuva ja valkoiset kirjaimet pihan puolella. Mitat, monta siipeä ja paikka ovat ortokuvasta 2010 (n. 1 700 m²),
  ja pihalla on lautatarha-aita, grillikioski ja käymälä. Portilta on ovelle noin 100 m:n sorapolku koppien välistä. Sisällä harjan
  länsipuolella on tanssipuoli (esiintymislava, parketti, baari ja lankkupenkit), pohjoissiivessä narikka ja lipputiski ja järven puolella
  väliseinän takana disko (peilipallo, DJ-koppi, istuinkorokkeet ikkunoiden alla). Talon historia: rakennettu 1977, paloi 4.8.2010.
  Sisätilojen järjestys on osin arvio (`docs/avoimet-viat.md` V-104). Lippu (12 mk) ostetaan portilta, jossa portsari leimaa käden (töissä klo 18–02; päivällä portti on auki eikä pihalla olla pummilla). Lavalla soittaa Humppaveikot (laulaja, harmonikka,
  kitara, basso, rummut) ja yleisö tanssii. Iltaisin klo 20–24 pihalla käy järkkäri, jonka kanssa voi tapella lavan pihalla
  (kerran päivässä), ja parkkipaikalla seisoo muutama auto. **Juhannusaattona** (perjantai) niemen rannassa palaa kokko, lavalla on
  juhannustanssit ja TV-ryhmä kuvaa Kesäillan valssia (onnistunut humppa on onnellinen loppu). Ryhmässä on Betacam-kamera
  jalustalla ja sen kuvaaja, äänimies mikkipuomin, kuulokkeiden ja kenttämikserin kanssa sekä kuvausvalo (`tv_ryhma.gd`).
- **Pummi lavalle ja rakaleima:** rahaton pääsee pihalle pummilla kahlaamalla aidan järvenpuoleisen pään ohi (portsarin
  näkökenttä, riski joutua ulos), tai kopioimalla tuoreen leiman mopon selässä istuvan Markon kädestä (Räkäleima). Kämmen
  kostutetaan ja painetaan leiman päälle paikallaan, kun Marko katsoo muualle: liuku suttaa, liian märkä levittää ja muste
  kuivuu puolessa minuutissa. Markon huomion saa harhautettua kahdesti. Kämmeneen jää peilikuva, joka painetaan vielä toisen
  käden selkään. Vähintään 55 %:n kopio oikein päin kelpaa lipusta; haaleaa tai peilikuvaa portsari voi epäillä.
- **Nuoret lavan pihalla (hupihommat):** pullonkeräys aamulla 6–11 (pantti 0,15 mk/kpl), uutta purukumia portailla
  istuville lapsille illalla (1,50 mk), kasetin äänitys (tyhjä kasetti 1 mk, 20 min radiosta) ja sen soitto teinien soittimella,
  uimakilpailu Oulujokeen iltapäivällä (50 m lavan rannan ponkkarilaiturilta maalilautalle: ponnistus HEP-huudosta, liuku,
  vedot vuorotellen tasaisessa tahdissa ja hengitys välillä; voitto maine +4), kioskilla hengailu
  ja Pakoputki-Peten kiihdytys. Kasetti ja purukumi nostavat mainetta.
- **Rasvanappi (vain aikuisille):** ks. omasta kohdasta alla.
- **Kolmiomittaus (Sytkäri-mätsi, vain aikuisille):** Vaalan Tero ja Timo (Hevari-Tero ja Sivikki-Timo) auttavat mittaamaan
  Sytkäri-mätsin osoitteen: pelaaja mittaa etäisyyden eri paikoista, ympyrät piirretään paperikarttaan (M), ja ympyröiden
  leikkaus paljastaa talon. Lahjat (kerma, ruusut, mansikat) pitää tuoda, ja ovella koputetaan. Toisen illan jälkeen tulee
  iltakivat (tuppi, disko, löyly, lettu, karaoke, klonkku).
- **Rasvanappi Katjan olohuoneessa (kolmiomittauksen ilta, vain aikuisille):** säännöt kuten makasiinissa (alla), mutta margariinin
  tilalla on Timon kermavaahto.
  - **Kermamansikka** (`rasvanappi_kermamansikka.gd`): kukaan ei maista sormea, vaan häviäjä sipaisee kerman sormesta mansikkaan ja syö
    sen. Väärä arvaus: kerma on omassa sormessa. Oikea arvaus: arvaaja ojentaa sormensa kuvaan. Kermassa on ruskeita
    raitoja ja pisteitä, eikä peli kerro, mitä ne ovat. Marja puraistaan poikki, kermaa jää nenänpäähän, ja muut nauravat.
- **Klonkku (kolmiomittauksen iltakiva, vain aikuisille):** Katjan saunassa Tero ja Timo istuvat alasti ylälauteella
  klonkkuraon kohdalla (laudasta puuttuu yksi rima), ja heidän kulkusensa roikkuvat raosta lauteiden alle. Pelaaja makaa
  selällään lauteiden alla, jalat alalauteen alta ulkona, ja soittaa kulkusilla Ukko Nooaa kuin kellopeliä kahdella
  kapulalla: Teron oikea ja vasen kives ovat C ja D, Timon E ja F (nuolinäppäimet tai WASD, asetuksista). Katja johtaa ja
  lyö tahtia kauhalla alalauteeseen. Kolme kierrosta, joka kerta nopeammin (84, 104 ja 124 iskua minuutissa); väärä pallo
  saa pojan säpsähtämään. Voitto vaatii 70 % puhtaasti (loppu Klonkkukunkku). Kulkuset heilahtavat napautuksesta
  (sukuelinten fysiikka, `Character.gen_reunat` ja `gen_isku`), ja kilahdus on kellon ääni kiveksen sävelellä.

- **Rasvanappi:** aseman länsipuolella (noin 21 m) on rapistunut tavaramakasiini. Länsipäädyn takaovella palaa punainen
  lamppu häkissä: koputa (E), niin kurkistusluukku aukeaa ja portsari kysyy salasanan. Oikea on "Rasvanappi", ja
  väärästä luukku paukahtaa kiinni. Portsarin kasvot näkyvät luukusta (silmät, viikset ja suu; pää pidetään luukun
  kohdalla laskemalla), ja ilme seuraa vastausta: epäluuloinen, vihainen, säikähtänyt tai hyväksyvä.
  Sisällä pelaajat (pelaajat) esittäytyvät pyyhkeissään.
  Muista, kuka kiroilee, hyräilee, kikattaa, niiskuttaa tai huokailee, sillä pimeässä muut tunnistaa vain äänestä.
  Valojen sammuttua kontataan (WASD, Shift ripeästi mutta kolisten). Rasvanappi tökkää jotakuta takaapäin peppuun
  (E) ja huutaa nimen. Jos arvaus osuu, tökätty maistaa rasvan arvaajan sormesta ja on seuraava nappi. Jos ei, arvaaja
  maistaa omasta sormestaan. Maistaminen on 3D-kohtaus (`rasvanappi_maisto.gd`): oma sormi taskulampun valossa (epäröinti,
  MAISK, PLOP ja irvistys), arvaajan sormi pilkkopimeässä pelkkinä ääninä, ja lamppu syttyy vasta ilmeeseen. Muut nauravat
  pimeässä. Margariinissa on ruskeita raitoja ja pisteitä, kuten olohuoneen kermassa. E jatkaa.
  Kun nappi on joku muu, se jahtaa pimeässä. V (kamera) vaihtaa omaan näkymään konttaajan silmistä: W/S konttaa
  eteen ja taakse, A/D kääntyy. Hiiri lukitaan (ellei kävelyksi ole valittu hahmon suuntaan kulkemista):
  sivuliike kääntää, pystyliike kallistaa katsetta, A/D konttaa sivuttain ja klikkaus tökkää. Valinta muistetaan seuraavaan kierrokseen ja lopussa palataan yleiskuvaan.
  Testit `--scene=rasvanappi`, `tools/testit/rasvanappi_kuvat.tscn` ja `tools/testit/rasvanappi_maisto.tscn` (myös olohuoneen
  kermamansikka).

## Kajaani (junalla tai linja-autolla Vaalasta)

Kajaanin keskusta 1990-luvulla karttatarkkana (`scripts/kajaani.gd`, aineisto `assets/kajaani/`): kadut, polut, rata,
noin 2 300 rakennusta, Kajaaninjoki koskineen ja Kaupunginlampi ovat OpenStreetMapista ja maasto MML:n 2 m
korkeusmallista 1:1 (ei tiivistyksiä), alue noin 2,1 × 2,8 km aseman ympäriltä (x −1280…840 m, z −1556…1284 m). Alue
laajennettiin 2026-12 etelään Lehtikankaalle niin, että Titty Twister (Hoikankatu 35) ja Mantan Grillin pääpiste
(Sudenpolku 15) ovat kävelyalueella; laajennuksesta 37 vuoden 2001 jälkeen rakennettua taloa on pudotettu ilmakuvien
mukaan (`tools/kartta/LUEMINUT.md`). Kävelyalue on 70 m karttaruudukon
reunasta sisään; jokeen ei kävellä, sillat (myös Linnansilta raunioiden yli) kantavat.

- **Junalla:** Vaalan asemalla laiturille (odotussalin laituriovesta tai ulkoa) ja laiturin kohdalla E: lippu
  Kajaaniin 9,40 mk. Kello siirtyy seuraavaan lähtöön (Vaalasta 6.40, 9.50, 13.05, 16.25, 19.40, 22.15; Kajaanista
  7.30, 10.45, 14.00, 17.20, 20.35, 23.05), dieseljuna (Dv12 ja siniset vaunut) saapuu laiturille ja pelaaja nousee
  kyytiin, kun se seisoo. Välianimaatio (Kontiomäellä veturi vaihtaa päätä, tehtaan piiput siintävät
  kaukana, lopuksi juna jarruttaa oikean aseman laituriin) ja matka 65 min. Odotussalin taulu näyttää
  seuraavat lähdöt. Mopo kulkee junan tavaravaunussa: Kajaanissa se odottaa aseman edessä, Vaalassa aseman edessä,
  mihin se jätettiin. Paluu samoin Kajaanin laiturilta: perillä Vaalan laiturilla jalan.
  90-luvulla rata oli sähköistämätön (Oulu–Kontiomäki sähköistettiin 2006), joten junissa on dieselveturi.
- **Linja-autolla:** 90-luvulla Kajaanista lähti linja-autoja Vaalan kautta Ouluun (vt 22 Oulujärven pohjoisrantaa).
  Kajaanissa vuoro lähtee vanhan linja-autoaseman laiturilta 1 (Kajaanista 6.45, 9.15, 11.50, 14.20, 16.40, 19.30) ja
  Vaalassa matkakeskuksen pysäkiltä katoksen edestä (sininen PYSÄKKI-kyltti; Vaalasta 8.10, 10.35, 13.10, 15.45, 18.05,
  20.50; aikataulu on keksitty). Lippu 11,20 mk Matkahuollon tiskiltä tai kuljettajalta; pummilla ei pääse. Pysäkillä E:
  kello siirtyy lähtöön. Kajaanissa Oulun auto ajaa pihalle laituriin 1 ja odottaa ovet auki, ja pelaaja nousee
  etuovesta (jos ei ehdi, bussi lähtee ja lippu raukeaa); Vaalassa bussi tulee suoraan. Välianimaatio (pelaaja
  ikkunapaikalla, Oulujärvi tien vieressä, Kajaaniin päin paperitehtaan piiput pieninä taivaanrannassa, lopuksi bussi ajaa
  linja-autoasemalle tai Vaalan matkakeskukseen) ja matka 70 min. Perillä Kajaanissa pelaaja on laiturilla 1 bussin ovella
  (bussi lähtee hetken kuluttua) ja Vaalassa jalan pysäkillä; mopo on siellä, mihin se jäi. Lippu raukeaa yön yli.
- **Oma auto (#131, `rikos/oma_auto.gd`):** Kettukallion vaihtoautoliike (Kettukalliontie 11, asfalttipiha talon
  pohjoispuolella, ilmakuvat 1987 ja 2001; kyltti VAIHTOAUTOT, aukiolokyltti ja viirinauha). Pihassa viisi autoa
  hintalappupukein: Lada 2105 (1986, 650 mk), Hyundai Pony (1988, 900 mk), Saab 900 (1988, 1 300 mk), Volvo 240 (1987,
  1 700 mk) ja Volvo 245 farmari (1988, 2 200 mk). Myyjä (auki 9–18) kertoo autoista, antaa tinkiä kerran (−10 %) ja
  koeajaa: auto palaa pihaan, kun nousee pois (F). Osto käteisellä tai osamaksulla (vain tehtaan sijaisuuden saaneelle:
  käsiraha kolmannes, loput 10 mk aamulla; kolme maksamatonta erää ja auto haetaan takaisin). Uusi auto vanhan tilalle:
  vanha hyvitetään puoleen listahintaan. Käteiskauppa kuumuudella 50 tai yli: myyjä laskee setelit, kuumuus +5 ja
  pidätyksessä auto takavarikoidaan. Avainten välianimaatio (OMA AUTO) ja ensimmäinen ajo pihalta. Ajaessa
  liikenteeseen törmäys ei kaada; pois noustessa auto jää siihen ja kuljettaja nousee vasemmalle. Kuljettajan ovella E:
  Aja, Aja Vaalaan (bensa 5 mk, 55 min, välianimaatio: auto valtatiellä ja mopo peräkärryssä; auto jää Vaalan aseman
  pihaan, josta Aja Kajaaniin aseman eteen) ja Soita korjaamolle. Kulut: vakuutus ja vero 2 mk/aamu ja bensa 4 mk
  päivän ensimmäisellä ajolla. Lada hajoaa (laturi, 60 mk) kolmantena ja Saab (kytkin, 90 mk) viidentenä päivänä
  ostosta. Humalassa (0,3) ei ajeta. Päiväkirjan Riskit-sivulla Oma auto. Vaalassa ja Paapelissa autolla ei vielä
  ajeta (V-274).
- **Linja-autoaseman piha:** bussit ajavat pihalle, seisovat laitureissa ovet auki ja lähtevät (`linja_autoliikenne.gd`).
  Lönnrotinkatu on aseman kohdalla kaksiajoratainen, ja piha on yksisuuntainen kierto: hallin laitureille (1–4, ovet
  halliin päin) tullaan Lönnrotinkadun itäistä ajorataa, Sammonkatua ja hallin itäpään ohi ja lähdetään ajoliittymästä
  Lönnrotinkadun läntiselle ajoradalle; saarekkeen laitureille (5–8) tullaan ajoliittymästä ja lähdetään hallin itäpään
  ja Sammonkadun kautta. Laiturit 3, 5 ja 7 täyttyvät vakiovuoroilla Kainuun pitäjiin (Kuhmo, Sotkamo, Suomussalmi,
  Nurmes, Paltamo, Vuolijoki, Iisalmi, Puolanka, Ristijärvi) eri väreissä, laituri 1 on Oulun vuoron. Yöllä
  (23.30–5.30) uusia vuoroja ei tule. Bussi jarruttaa ja tööttää, jos pelaaja kävelee eteen. Bussi on 90-luvun 12 m
  pikavuoroauto: taittuvat etu- ja keskiovet, valkoiset vanteet, jäniksenkorvapeilit, kohdekyltti oranssein kirjaimin,
  ikkunoista näkyvät penkit ja kuljettaja (`linja_auto.gd`).
- **Odotushalli ja Matkahuolto:** hallin pariovista (E) odotushalliin (`linja_autoasema_interior.gd`, auki 6–23):
  terrazzolattia, ruskea rimapaneeli, oranssit 70-luvun tuolirivit ja odottajia (mummo, varusmies, opiskelija,
  matkalaukkumies), Matkahuollon tiski (auki 7–19: lippu Vaalaan, aikataulut, muut kohteet), lähtevien vuorojen
  taulu, kioski (kahvi 1,20 mk, kahvi ja munkki 2,20 mk, Iltalehti 1 mk), säilytyslokerot ja WC.
- **Asema** (G. Nyström 1904): muoto Commons-kuvista (2006–2026) ja korkeudet laserkeilauksesta 2020, väritys
  Rautatiemuseon kuvista 1978 ja 1983. Kaksikerroksinen jugend-puurakennus, harjakatto päätyineen ja koristekaitein,
  keskellä jyrkkä poikkipääty kadulle ja laiturille (huipulla shakkiruutuikkuna ja koristeristikko), laiturin puolella
  toinen pääty idempänä, kadun puolella monikulmainen erkkeri matalalla kellomaisella katolla, itäpäädyssä uloke, jonka
  yläkerta on konsolien varassa leveämpi kolmitahkoinen erkkeri aumakatolla, länsipäässä korkea yksikerroksinen siipi
  ja sen päässä matalampi lisäosa. Kaksivärinen verhous (tummanoliivinruskea laudoitus, keltaokrat suomupaanuvyöt),
  vaaleat syöksytorvet ja rännit, tiilipiiput, tuuletusikkunat, punaiset pariovet betoniportain ja putkikaitein. Kadun
  puolella kello keskipäädyn paanuvyössä ja KAJAANI siiven seinässä, laiturin puolella KAJAANI oven yllä (saapuessa
  katse aseman keskelle), ASEMARAVINTOLA siivessä ja kaksipuolinen laiturikello siiven nurkassa. Ei laiturikatosta:
  matala asfalttilaituri, puomivalaisimet, penkit, kukka-astiat ja pieni koju; kadun puolella kaksihaarainen
  valaisinpylväs siiven edessä ja polkupyöriä itäpäädyssä. Kaksi laituria OSM:n mukaan.
- **Kauppatori kesälauantaina:** 90-luvun torikuvia ei löytynyt (Finna ei ollut haettavissa), mutta tori kunnostettiin
  1976 ja seuraavan kerran vasta 2025, joten asu on kaupungin yleissuunnitelman 2011 kuvista ja torikuvauksista:
  keskellä asfaltti valkoisin pysäköintiviivoin ja asiakkaiden autoja, reunoilla nupukiveys, korkeat mastovalaisimet,
  vihreävalkoraitaiset harjakattoteltat kukkatelineineen, valkoiset vaateteltat, harmaat puiset pukkipöydät (marjat,
  perunat, muikut jäillä, herneet, vihannekset, leipä, käsityöt) käsin maalatuin kyltein ("SUKEVAN MANSIKKAA SUORAAN
  TILALTA" pikku Suomen lipuin), kauppiaiden pakettiautot pöytien takana, kahvikoju ja grillikioski (makkaraperunat,
  lihapiirakka, höyrynakit), penkit ja roska-astiat sekä kauppiaat, asiakkaat ja kulkijat. Rannan puolella lehtipuurivi
  ja kaksi isoa kuusta. Hinnat markoissa. Torikauppa on klo 8–14 (sama kuin oma toripaikka): muulloin torilla ovat vain
  kioskit, keittokoju, penkit, parkkiautot ja muutama kulkija. Myyjät lähtevät ja tulevat, kun pelaaja ei katso
  (`kajaani.gd set_torikauppa`), tai kerralla, kun torille tullaan muualta.
- **Patsaat ja muistomerkit (ennen vuotta 2000, Visit Kajaani ja Wikipedian luettelo, Commons-kuvat):** Pietari Brahe
  (Liipola 1954, torin rannassa 1976 alkaen: leveälierinen hattu, miekka, graniittikuutio, kukkapenkit; oikea käsi
  lanteella ja vasen miekan kahvalla), Eino Leino (Sailo 1980, pitkä takki, oikea käsi leualla ja vihko vasemmassa
  kädessä, musta graniitti), Elias Lönnrot (Oittinen 1942, istuu jakkaralla kirja polvella),
  Suuri aika eli Kekkosen muistomerkki (Kauhanen 1990, 8 m pronssikartio ja kierteinen nauha, tiilikiveys ja penkit),
  vapaussodan muistomerkki (1921, graniittipaasi ja ristikkäiset kiväärit), Hyvästijättö (Manninen 1955, sotilas ja
  polvistuva, punainen graniitti) sekä Pirttijärven (1997) ja Karjalaan jääneiden (1995) laatat, veteraanimuistomerkki
  (Vähämaa 1990, aaltoileva graniittilippu siniristein), jääkärimuistomerkki (Seppänen 1983, Commons-kuvan
  mukaan: harmaa jalusta, kaksi punagraniittipaatta ketjuineen, välissä alaspäin osoittava harmaa kolmiolaatta tekstein ja
  jääkäriristein, päällä kaksi pronssijääkäriä), Saattue (Hutri, seitsemän pronssikurkea), Konstruktio 92 (Kujasalo 1992, mustavalkoiset palkit),
  Hiljaiset päivät II (Kivijärvi 1985, 90-luvulla Kainuun museon sivupihalla), Unkarilaisten ääni (Krupiczer 1991, kaksi
  10 m tammipylvästä ja kello), Kekkosreliefit (1975 ja 1980) ja Evakkokivi (1991). Hahmot on veistetty valmiiksi
  verkoiksi valokuvien vaatteineen (`kajaani_patsaat.gd`, `tools/patsaat`). 2000-luvun teokset (Porapoika, Puunkaatoon, Sotilaspojat, Heikki Savolainen, Herman Renfors,
  Fieandt, Aurinkokello, Kainuun Ukko, Uuden ajan muistomerkki) puuttuvat tarkoituksella. Veistokset on tehty kuvien mukaan,
  mutta ne eivät ole tarkkoja kopioita.
- **Legendaariset paikat ja julkisivut (lähteet ja kuvat, ei tarinoita eikä E-kohteita):** kyltti vain, jos liike oli
  90-luvulla varmasti siinä talossa. Kyltit ja POI-kyltit valitsevat talon samalla tavalla (OSM-pisteen lähin talon
  kulma, ei keskipiste), joten Valjuksen kyltti on Kauppakatu 20:ssä eikä viereisessä osoitteettomassa talossa.
  - Hotelli Valjus, Kauppakatu 20 (kuva 1989): vaalea profiilipelti, ylin kerros ilman ikkunoita, sininen "hotelli
    VALJUS" räystäällä, pystykyltti APTEEKKI, Vaatehuone- ja APTEEKKI-otsalaudat, toisen kerroksen mustat markiisit ja
    yökerho ROSIS CLUB.
  - **Yöpyminen Kajaanissa: Hotelli Valjus** (`hotelli_valjus_interior.gd`, `main.gd` tila `in_valjus`, E ovella
    Kauppakadulla): aula (viininpunainen matto, vastaanottotiski, avainteline, nahkasohva) ja huone 214 (parisänky,
    yöpöydät, putkitelevisio, ikkuna) yhdessä näkymässä. Vastaanotolla huone yöksi 30 mk (avain), sängystä päivä vaihtuu ja
    aamu alkaa **Kajaanista** hotellin ovelta (aamiainen kuuluu hintaan; vastaanotto on aina auki). Jos päivä loppuu
    Kajaanissa (sammuminen kadulla, linja-autoasemalla tai Pitkässä Tanelissa), yöportieeri vie Valjukseen ja yö kirjataan
    laskuun (rahat eivät mene alle nollan; aamulla pelin pohjakassa 20 mk), kello 10. Vaalan tila (mopo asemalla, juna) jää
    ennalleen, joten paluu junalla tai bussilla Vaalaan toimii aamulla kuten ennenkin. Valittu hotelli: Valjus on
    keskustassa ja sen 1989 kuva ja kyltti ovat jo pelissä; Hotelli Kajanus (Koskikatu 3, 1986) ja Hotelli Kajaani
    (Onnelantie 1) jäivät pois. Hinta ja sisustus ovat arvioita (90-luvun hinnastoa tai sisäkuvia ei löytynyt;
    verkkohaku antoi vain nykyisen Original Sokos Hotel Valjuksen tiedot). Testi `--scene=valjus`.
  - **Pääkirjasto sisältä** (#58, `kirjasto_interior.gd`, `main.gd` tila `in_kirjasto`, E katoksen alla
    Seminaarinkadulla, auki 10–20): aula ja lainaustiski (kirjastonhoitaja, eräpäiväleimasin, palautuskärry), korttiluettelo
    ja yleisöpääte (kortistoon ei viety mitään vuoden 1991 jälkeen), kaksi kaksipuolista hyllyriviä (84 kaunokirjallisuus,
    1–9 tietokirjat), musiikin ja videoiden seinähylly, lastenosasto, lukupöytä, lehtiteline (kirjaston oma Kyltyyri
    1988–92) ja kotiseutuosasto takaseinällä. Kotiseutuhyllyssä on kansi esillä **Pikkukaupungin unelmia** (Kajaanin
    kaupungin historia 4, 1994): E hyllyllä ottaa sen, tiskillä se lainataan reppuun (hyllyyn jää aukko) ja repusta
    "lue" näyttää luvun kerrallaan (linna 1604–1716, Messenius linnan vankina 1616–1635, Brahe perusti kaupungin 1651,
    Lönnrot piirilääkärinä 1833–1853, Engelin raatihuone 1831, kirkko 1896). Kaikki kuusi lukua luettuina päiväkirjaan
    tulee "kirja_luettu". Palautus tiskille, minkä jälkeen kirjan voi lainata uudelleen; lainaamatonta kirjaa ei viedä
    ulos. Laina tallentuu (`tilat.firsts` "kirja_lainassa"). Talon historia: kajaani.fi:n kirjaston historiikki (Seppo
    Valjus Ky 1985, maakuntakirjasto 1988). Sisätila, aukioloajat ja kirjan kansi ovat arvioita (sisäkuvia ei löytynyt,
    ks. V-117). Testi `--scene=kirjasto`.
  - **Kino Kalevala** (#59, `kino_kalevala_interior.gd`, `kino_liimaus_game.gd`, `main.gd` tila `in_kino`): pääkirjaston
    monitoimisali, jossa Kajaanin elokuvakerho näytti elokuvia 1986–1998 (kerhon historiikki). Ovi KINO KALEVALA -kyltin
    alla (`kajaani.gd` FACADE_SIGNS "spot"), auki illalla 18–23. Sisällä lippupöytä ja kerholainen ("tää ei oo oikea
    elokuvateatteri, mutta parempi ku ei mitään"), tuolirivit, lava, valkokangas punaisin verhoin ja 16 mm projektori
    keskikäytävällä. Lippu 4 mk, sitten istutaan käytävän viereen: valot sammuvat, projektorin valokeila osuu kankaaseen
    ja kankaalla pyörii keksitty elokuva (päivän mukaan "Hiljainen ranta", "Talvisaaren mies" tai "Pohjoinen tuuli",
    ei oikeita elokuvia). Ensimmäisellä kerralla (myöhemmin joka kolmas kerta) filmi katkeaa: kangas valkoiseksi ja
    palava reikä, yleisö buuaa. Projektorikärryllä on **filmin liimaus** (3D, ensimmäisestä persoonasta omin käsin; puristin
    `filmipuristin.gd`): palanut osa vedetään terän yli niin, että filmin reiät osuvat tappeihin (A/D tai hiiri, E
    leikkaa; liian aikaisin jää palanutta, liian myöhään menee ehjiä ruutuja hukkaan, ohi tappien = filmi taipuu,
    humalassa kädet vapisevat), sama toiselle päälle, teippi sauman yli (E pohjassa vetää, A/D suoristaa, päästä
    vihreällä) ja kahva pohjaan, jolloin puristin leikkaa teipin ja rei'ittää sen. Filmi käännetään, toinen puoli teipataan
    samoin, ja sauma tarkistetaan kangasta vasten (1–5 tähteä). Kerholainen neuvoo vieressä, ja yleisö huutelee
    katsomosta. Onnistuminen: filmi jatkuu, yleisö taputtaa, mielihyvä + ja kerran maine +1 ("kino_liimaus"). Yli neljä
    hukkayritystä: ilta peruttu ja lippu hyvitetään. Esitys vie kellosta 100 min. Salin ulkoasu, lippuhinta ja esitysajat ovat arvioita (V-118). Testi
    `--scene=kino`.
  - **Kajaanin taidemuseo** (#57, `taidemuseo_interior.gd`, `taulu_game.gd`, `main.gd` tila `in_museo`): Linnankatu
    14, entinen poliisitalo (Eino Pitkänen 1936). Taidehalliksi se saneerattiin 1985, ja taidemuseona se avattiin
    huhtikuussa 1993: uudisrakennuksesta luovuttiin laman vuoksi, ja yksi putkahuone säilytettiin (kajaani.fi,
    docomomo.fi). Ovi KAJAANIN TAIDEMUSEO -kyltin alla, auki 11–18. Ensimmäinen käynti tekee pelaajasta
    "ensimmäisen vieraan" avajaisviikolla. Avajaiskahvit saa kerran, ja salissa on keksittyjä tauluja (maisema,
    abstrakti, talvi ja kaupunki), museopenkki ja vieraita. **Museonjohtaja** kertoo lamasta ja poliisitalosta ja
    pyytää apua taulujen ripustukseen. **Taulujen suoristus** pelataan 3D:nä pääseinällä: taulu heiluu naulassa ja
    kehyksellä on vesivaaka. A/D liu'uttaa narua, E lukitsee, kun kupla on merkkien välissä ja taulu on asettunut.
    Kolme taulua ja kolme yritystä kullekin. Onnistuminen: mielihyvä +, kerran maine +1 ("museo_taulut"), ja taulut
    jäävät suoriksi. **Putkahuone**: pelaaja voi istua putkan penkillä, ja ovi pysyy auki. Ulkoasu ja aukiolo ovat
    arvioita (V-120). Testi `--scene=taidemuseo`.
  - **Kino Sisu** (#60, `kino_sisu_interior.gd`, `kino_kelanvaihto_game.gd`, `main.gd` tila `in_sisu`): Kainuun
    Kansanpirtin sali, talkoilla 1952–1956 rakennettu tanssitalo, jossa toimi elokuvateatteri noin 1981–2003. Ovi KINO
    SISU -kyltin alla, auki illalla 18–23. Sisällä vanha tanssilattia, paneloidut seinät, lava ja esiripun edessä
    kangas, puiset riviistuimet, kahvio (kahvi ja pulla 1,50 mk), lippuluukku ja takana parvi, jonka keskellä on
    projektorikoppi kahdella 35 mm koneella. **Kinon isäntä** (keksitty hahmo) myy lipun laatuelokuvaan tai
    toimintaleffaan (5 mk, keksityt elokuvat). Valinta vaikuttaa vain isännän repliikkiin ("jotain oikeaa elokuvaa eikä
    sitä amerikkalaista paukuttelua"). Katsojana esitys kestää 110 min, ja isäntä vaihtaa kelat itse. Isännältä voi
    kysyä apua kopissa (koneenkäyttäjä on flunssassa), ja silloin portaat parvelle vievät koppiin. **Kelanvaihto**
    pelataan 3D:nä kopissa katseluaukosta kankaalle: projektorit A ja B ovat ruudun reunoilla. Kelan lopussa
    kankaan oikeaan yläkulmaan välähtää ympyrä, jolloin E käynnistää toisen koneen moottorin. Toisella ympyrällä E
    vaihtaa kuvan. Virheitä on neljä:
    - moottori liian aikaisin: kelan alku menee ohi;
    - moottori liian myöhään: alkunauhan laskuri näkyy kankaalla;
    - kuvan vaihto liian aikaisin;
    - kuvan vaihto myöhässä: kangas välähtää valkoisena.

    Jos vaihtoa ei tule, filmi loppuu, yleisö viheltää ja isäntä vaihtaa kelan itse (huti). Kolme vaihtoa;
    onnistuminen edellyttää, ettei tule huteja ja virheitä on korkeintaan yksi. Palkinto: mielihyvä +, kerran maine +1
    ("sisu_kelanvaihto") ja lipun hinta takaisin. Takarivin vanha pariskunta kertoo tansseista 50-luvulla
    (kerrotaan-muodossa: Olavi Virta ja Rautavaara), ja päiväkirjaan tulee sivutehtävä "Kansanpirtin lattia"
    (`quests.gd`). Salin ulkoasu, lippuhinta ja esitysajat ovat arvioita (V-119). Testi `--scene=kino_sisu`.
  - **Jäänhoitaja Hokin erätauolla** (#109 idea 1, `jaahalli_game.gd`, `main.gd _start_jaahalli`): Kajaanin jäähalli
    (1989, Kuntokatu 13, 2 372 paikkaa; Hokki 1968) on kartalla yhtenä korkeana peltihallina ilman ikkunarivejä,
    oven yllä kyltti KAJAANIN JÄÄHALLI. Illalla 18–22 (Hokin kotiottelu, arvio) ovelta E: jäänhoitaja Kauko (keksitty)
    päästää erätauolla koneen rattiin kerran päivässä. Peli on oma 3D-lavastus: kenttä 60 × 30 m (kulmat r 8,5 m),
    merkinnät (keskiviiva, siniviivat, aloitusympyrät, maalialueet), laidat mainoksineen (Kainuun Sanomat, Kajaani Oy,
    Mantan Grilli, Pitkä Taneli, Hokki), päätyjen ja katsomon puolen lasit, katsomo -Z-puolella istuvine katsojineen ja
    Hokin kannattajat banderollin takana, vaihtopenkit ja toimitsijat, kattoristikot valoineen ja tulostaulu
    (HOKKI 3 – 2 VIERAS ja erätauon kello). Kone ajetaan itäpäädyn portista kentälle (kaasu ja jarru, ohjaus).
    Takana oleva hoitolaite (2,3 m) tekee raavitusta valkoisesta jäästä tumman, kiiltävän uuden pinnan; oikeassa
    alakulmassa on kentän pienoiskartta. Laitaan ajo kolahtaa ja pysäyttää. Pelaajien unohtamat kiekot on merkitty
    renkaalla: hoitolaitteen alle jäänyt kiekko juuttuu ruuviin, pysäyttää koneen 1,5 s ja jättää raidan, ja hitaasti kiekon
    vieressä E heittää sen katsomoon (pikkupoika nappaa; mielihyvä +). Jäähallin sumu ajelehtii kentän yllä ja peittää
    jään. Kannattajat laulavat ja hyppivät. Erätauko (17 min) on tiivistetty 190 sekuntiin (hyvä ajo n. 150 s). Peli päättyy, kun kone
    palaa portista (tai aika loppuu: pelaajat odottavat, yleisö viheltää, palkka puolittuu). Palkka 0–25 mk hoidetun
    osuuden mukaan (50 % → 0, 96 % → 25), ≥ 88 % "hyvä jää" (päiväkirjan sivutehtävä "Jäänhoitaja",
    `jaahalli_valmis`), ≥ 96 % peilijää ja kerran maine +2. Iltaporukka Mantan Grillillä vihjaa Kaukon etsivän
    apukuskia. Ennätys ja päivä tallentuvat (`kajaani/jaahalli`). Hallin sisäkuvaa ei löytynyt (V-176). Testi
    `--scene=jaahalli`.
  - **Perhonsidonta ja Linnanvirta** (#109 idea 3, `perhonsidonta_game.gd`, `shore_fish_game.gd` gear `perho`,
    `kajaani.gd _build_perho`, `main.gd _start_perho`): Kajaaninjoen pohjoisrannalla Ämmäkosken padon ja voimalan
    alapuolella (Linnanvirta, vedenpinta 122,9 m, padon yläpuolella 130 m; rantapiste etsitty maastosta) on Kajaanin
    perhokalastajien retkipöytä: sidontapuristin, tarvikelaatikko, perhorasia, työkalut huovalla ja kuksa, vapa nojaa
    pöytään, leirituolissa Reijo (keksitty) termoksineen ja kyltti KAJAANIN PERHOKALASTAJAT / LINNANVIRTA. Päivisin 8–22
    pöydältä E: istutaan Reijon viereen ja sidotaan perho omin käsin saman pöydän puristimessa (3D, ensimmäinen persoona,
    joki ja Reijo taustalla). Laatikosta valitaan koukku (#14 kuiva, #10 nymfi, #6 streameri), lanka (musta, oliivi,
    punainen) ja sulka (kukon niskasulka = kuivaperho, riikinkukon kehrä = nymfi, marabou = streameri). Pohjalanka: E, kun
    lankapidin on varren yläpuolella, viisi kertaa. Sulka sidontakohtaan: E merkin kohdalla. Kierto sulkapihdeillä: pidä
    E, päästä kireyden ollessa vihreällä. Lopuksi pääsolmu, langan katkaisu ja lakkatippa päähän (E merkin kohdalla,
    silmään osunut lakka tukkii sen). Laatu (1–5 tähteä) laskee, jos koukku ei sovi sulalle, kierros jää löysäksi, sulka
    sivuun, kierto liian kireäksi tai löysäksi tai lakka menee ohi; virheet myös näkyvät perhossa. Reijo ja lähellä
    olevat neuvovat ja kommentoivat. Sitten rannalle: sidottu perho heitetään (5–16 m) ja se
    ajelehtii virran mukana alavirtaan (0,9 m/s, 9 s); vaalea rengas pinnalla näyttää perhon paikan. Kala nousee laadun
    mukaan (15–75 % heitoista), ja E heti tarttuu; väsytys kuten virvelillä. Kuivaperhoon nousee useammin harjus,
    nymfiin ja streameriin taimen, streameriin isommat. Saalis kassiin (`_after_fishing`), aikaa kuluu 45 min.
    Päiväkirjan sivutehtävä "Perhokalastaja" (`perho_taimen`: taimen omalla perholla), hyvä perho kirjataan
    (`perho_sidottu`), iso taimen (≥ 2 kg) kerran maine +1. Esikuva: Maria Renfors opiskeli Hardyn perhotehtaalla
    1874 ja opetti perhonsidontaa Kajaanissa; perhokalastajat pitävät Linnanvirralla kesäkahvilaa. Keksittyä: Reijo,
    pöytä, aukiolo ja painot (V-175). Testi `--scene=perho`.
  - **Radio Kajauksen aamun toivekonsertti** (#109 idea 4, `kajaus_game.gd`, `main.gd _start_kajaus`): Kauppakatu 21:n
    talossa (Radio Kajaus, paikallisradio 1989–2016) siniset kirjaimet RADIO KAJAUS räystään alla ja Kauppakadun puolella
    ovi, jonka yllä kyltti RADIO KAJAUS · STUDIO. Arkiaamuisin 7–11 ovelta E: juontaja puuttuu, pelaaja juontaa tunnin
    toivekonsertin. Studio on oma 3D-lavastus: pöydällä kaksi levysoitinta, mikseri VU-mittareineen, CD- ja
    kasettidekit, punainen puhelin ja mikki puomissa, takana levyhylly, seinällä kello ja ON AIR -valo; pelaaja istuu
    tuolissa (oma hahmo). Viisi toivetta: puhelin soi kappaleen aikana (E vastaa, luuri korvalle), kuuntelija sanoo
    toiveen ja terveiset, levykortistosta (A/D, E) valitaan oikea levy; kotimainen soitetaan, ja jos levyä ei ole
    (Rosvo-Roope, Ruusuja hopeamaljassa), valitaan EI LÖYDY ja soitetaan jotain samantapaista. Kun kappale on lopussa
    (keltainen ikkuna), E avaa mikin, terveiset luetaan ja seuraava kappale alkaa. Musiikki on pelin omia
    kappaleita (`Iskelmat`), ja se hiljenee juonnon alle. Hiljaisuus (kappale loppui eikä mikki ole auki), vastaamaton
    puhelu (toimittajan oma valinta), väärä levy ja ulkomainen tekno (pomo soittaa: "Kotimaista soitetaan!") vievät
    pisteitä. Palkka 20 mk × tulos, aikaa kuluu tunti; ≥ 80 % päiväkirjan sivutehtävä "Aamun toivekonsertti"
    (`kajaus_valmis`) ja kerran maine +1. Kerran päivässä; juoru Mantan Grillillä. Keksittyä: studio, soittajat,
    pomon sääntö ja lähetysaika (V-183). Testi `--scene=kajaus`.
  - **Kaupunginteatterin ensi-ilta** (#109 idea 2, `teatteri_game.gd`, `main.gd _start_teatteri`): Kauppakatu 14:n
    puuteatterin (1905, vanha kaupungintalo) vitriinin yllä juliste ENSI-ILTA: KAUPPANEUVOKSEN KOSINTA, ja
    katoksellisen oven edessä E-paikka. Illalla 18–22 pelaaja on ensi-illassa lavamiehenä, koska lavamies on sairaana.
    Näyttämö on oma 3D-lavastus parvelta nähtynä, ja kulissit ovat auki. Vasemmassa kulississa ovat rekvisiittapöytä
    (kahvipannu, kirje, lyhty, sateenvarjo) ja ukkospelti, oikeassa köysiteline (1 TUPA, 2 METSÄ, 3 KUU, 4 ESIRIPPU)
    ja inspisientin pulpetti. Ulkonäkö on tiedostossa `teatterilava.gd`: seuranäyttämöiden malliin maalattu hirsitupa kangaslohkoista
    (kehikot näkyvät takaa), uuni irtolavasteena, järvimaisema ja leikatut puut, köysivyyhdit ja -tapit, valomerkkitaulu, pukurekki ja katsomo. A/D juostaan, ja kulissista toiseen kuljetaan takakautta taustakankaan takaa. Näytelmässä
    on kolme näyttelijää (Hilma, Matti ja kauppaneuvos), ja inspisientti kuiskaa vihjeet puhekuplissa. Köysi- ja
    ukkosvihje tehdään avainrepliikissä ("myrsky nousee", "kuu nousee", "Tulen!"), ei aikaisemmin. Esine viedään
    oikeaan kulissiin ennen näyttelijän sisääntuloa. Väliajan vaihto tehdään pimeässä: tupa ylös ja metsä alas.
    Väärä köysi tai liian aikainen ukkonen naurattaa yleisöä. Väärällä esineellä näyttelijä improvisoi ("Toin... sateenvarjon.
    Valaiseekohan se?"). Myöhästyneen vihjeen hoitaa inspisientti, mutta piste menee. Palkka 25 mk × tulos, aikaa kuluu
    1,5 h. Hyvästä illasta (≥ 80 %) saa päiväkirjan sivutehtävän "Ensi-ilta" (`teatteri_valmis`) ja kerran maine +1.
    Lavamieheksi pääsee kerran päivässä, ja Mantan Grillillä kerrotaan asiasta juoruna. Keksittyä: näytelmä,
    näyttelijät, vaiheet, esitysaika ja näyttämön sisätila (V-184). Testi `--scene=teatteri`.
  - **Penkkarit Kauppakadulla** (#111 idea 11, `penkkarit_game.gd`, `kajaani.gd _build_penkkarit_spot`,
    `main.gd _start_penkkarit`): Kajaanin lyseon (Urho Kekkosen katu 1) koillisseinän edessä Väinämöisenkadun puolella
    on koulun nimikyltti "Kajaanin lyseon yläaste ja lukio" (nimi vuodesta 1995) ja sen alla abien ilmoitus "Abit -96:
    penkkarit to 15.2., rekka lähtee Kauppatorilta" (keksitty). Kyltiltä (E, selvin päin) pelaaja kuvittelee itsensä
    lyseon abiksi penkkarirekan lavalle helmikuun torstaina 1996. Peli on oma 3D-lavastus: talvinen Kauppakatu
    Lönnrotinkadulta Raatihuoneentorille (noin 344 m, suoristettu). Julkisivut, kyltit ja korttelien pituudet ovat pelin
    Kajaanin kartasta: City Bingo, Yhdyspankki, hotelli Valjus, Texman, Wuoren kirjakauppa, Pekka Pietarin tori,
    Suutari, Kauppakatu 26, Domino ja Kainuun Sanomat lounaispuolella, Anttila, Kauppakatu 9, Seurahuone, Kauppakatu
    15, Kuvakeskus Hynninen ja Radio Kajaus koillispuolella sekä Raatihuoneentorin pysäköintialue ja raatihuone
    tornineen. Ajorata on aurattu ja urilla, sen reunoilla hanget, jalkakäytävät hiekoitettu, valaisimet puomipylväissä
    ja helmikuun aurinko matalalla. Rekassa on punainen ohjaamo, lava puulaitoineen ja 1,2 m:n kaiteineen,
    lakanabanderollit "KAJAANIN LYSEON ABIT -96" ja "LUKULOMALLE!" sekä viirit. Se ajaa noin 11 km/h ja hidastaa
    Koivukosken- ja Kirkkokadun kulmissa. Lavalla on kuusi naamiaisasuista abia (kaljakypärä, Rambo, sulhanen
    morsiuspuvussa, foliohattuinen avaruusolio, Chaplin ja pipopää) ja pelaaja hiihtohaalarissa karkkisäkin (50
    kourallista) kanssa. Tähtäinrengas kadulla liikkuu liikkumisnäppäimillä, ja heitto (E) on alakautta. Rengas on
    vihreä, kun heitto tuo pisteitä (sama päätös kuin pisteissä), ja punainen ajoradalla sekä pään, koiran, kauppiaan rapun ja näyteikkunan
    kohdalla. Yleisössä on 20 lasta (haluavat kaksi), 6 mummoa, aikuisia, kolme kauppiasta, koira, poliisi
    Koivukoskenkadun kulmassa ja äidinkielen lehtori Kirkkokadun kulmassa. Pisteet:
    - lapsi +2 (kahdesti), lähelle lasta +1, mummo +3 kerran
    - lehtori +4 ensimmäisestä ja −2 toisesta (lahjontaa); kiitetty lehtori väistää vieressä odottavia lapsia ja mummoja
    - päähän −3 (lehtori ja poliisi −5), koiralle −3
    - ajoradalle −2 (poliisin lähellä −4 ja pilli), kauppiaan rappuun ja näyteikkunaan −1, hankeen 0

    Enintään 102 pistettä: kiitettävä vähintään 80 %, hyvä 55 % ja välttävä 30 %. Vähintään välttävä ajo on
    legendaarinen hetki **Penkkarit Kauppakadulla** (`penkkarit`); ensimmäisestä mielihyvä +5 ja kiitettävästä maine +1
    kerran. Kello kulkee pelin ajan, vähintään +20 min, eikä rahaa tule; kesken lopettaminen (F) +5 min. Lähteet:
    penkkarit ovat helmikuun torstaina (viikot 6–7), ja niitä seuraa wanhojen tanssit; Kajaanin lyseon yläaste ja lukio
    toimi 1990-luvulla Urho Kekkosen kadun talossa; poliisi kieltää heittämästä karkkeja ajoradalle. Keksittyä: koko peli
    ja säännöt, päivämäärä 15.2.1996, reitti, tyhjä katu, rekka ja kankaat, asut, yleisö, Kainuun Sanomien mittarin
    "−14°", hangen korkeus, kyltin teksti ja suoristettu katu (V-298). Testi `--scene=penkkarit`.
  - **Illalliset Karolineburgin kartanossa** (#111 idea 15, `karolineburg_game.gd`, `kajaani.gd
    _build_karolineburg_spot`, `main.gd _start_karolineburg`): kartanon (Karoliinantie 8) pohjoisseinän edessä on
    infotaulu "Karolineburg, Kainuun ainoa kartano, 1836. Kerrotaan, että isännän pöydässä istui myös tohtori
    Lönnrot". Taululta (E, selvin päin) pelaaja kuvittelee itsensä kartanon tarjoilijaksi 1830-luvun illallisille.
    Peli on oma 3D-lavastus: sali kynttilänvalossa (lankkulattia ja matto, kuusiruutuiset ikkunat, muotokuvat,
    lampetit, pyöreä kaakeliuuni), kolme katettua pöytää (isännän pöytä: isäntä, kartanon rouva ja pormestari;
    Lönnrotin pöytä: Lönnrot muistivihkoineen, rovasti ja apteekkari; rouvien pöytä), tarjoilupöytä keittiön oven
    vieressä ja runonlaulaja kanteleineen penkillä uunin kupeessa. Isäntä kutsuu ruokalajin pöytään (maljat, keitto,
    paisti, kahvi; 4 ruokalajia × 3 pöytää = 12 kutsua, enintään kaksi kerrallaan, kärsivällisyys 30 s). Tarjotin
    otetaan tarjoilupöydältä (E) ja viedään oikean pöydän eteen (E): nopea tarjoilu 3 p, hidas 2 p, väärä pöytä −1.
    Tarjottimen kanssa kävellään: juoksu (Shift) läikyttää (−1 p; läikkyneen saa vaihtaa tarjoilupöydällä). Kolmen
    ja kahdeksan kutsun jälkeen runonlaulaja laulaa 20 s: silloin ei juosta ollenkaan (kolina −1 ja isäntä
    hyssyttelee). Lopuksi runonlaulaja laulaa vielä kerran ja Lönnrot kirjoittaa. Laulun sanoja ei esitetä. Arvosana
    36 pisteestä: kiitettävä ≥ 30, hyvä ≥ 22, välttävä ≥ 12. Vähintään välttävä ilta on legendaarinen hetki
    **Illalliset Karolineburgissa** (`karolineburg`); ensimmäisestä mielihyvä +5 ja kiitettävästä maine +1 kerran.
    Kello +30 min, ei rahaa; kesken lopettaminen (F) +5 min. Lähteet: kartano valmistui 1836 ja on Kainuun ainoa
    kartano, ja sen juhliin osallistuivat kaupungin johtomiehet, mm. piirilääkäri Elias Lönnrot (yksi lähde:
    ancient-history-sites.com/?p=242804; Visit Kajaani). Keksittyä: infotaulu, illallisten kulku, ruokalajit,
    vieraat, sali ja sen sisustus sekä runonlaulaja. Isäntä on nimetön: issue nimesi isännäksi Norbladin, mutta
    lähteen mukaan Norblad asui kartanossa vasta 1886 alkaen, Lönnrotin kuoleman (1884) jälkeen. Testi
    `--scene=karolineburg`.
  - **Lehdenjako Kainuun Sanomien talolta** (#111 idea 10, `lehdenjako_game.gd`, `kajaani.gd _build_lehdenjako_spot`,
    `main.gd _start_lehdenjako`): Kainuun Sanomien talon (Kauppakatu 34) oven pielessä on kyltti "Kainuun Sanomat,
    jakelu: lehdenjakajia otetaan iltaisin klo 21 alkaen". Illalla klo 21 jälkeen (selvin päin) pelaaja saa yöksi
    jakovuoron. Peli on pelimaailmassa: aamuyön tyhjässä keskustassa (ei autoja eikä kulkijoita, ruudulla sinertävä
    hämärä, joka vaalenee aamua kohti) pelaaja kulkee omalla hahmollaan lehtilaukku lanteilla. Laukussa on kymmenen
    lehteä ja listalla kahdeksan tilaajaa talon ympärillä (Pohjolankatu 33 ja 35, Kauppakatu 21, 23, 25, 28 ja 30,
    Välikatu 19). Kello käy 4.10:stä 6.00:aan (270 s). Tilaajia on kahta lajia: luukku on postilaatikko talon oven
    pielessä, ja vieressä on naapurin laatikko, joka ei tilaa lehteä (nimi ja kirjain luetaan kilvestä tai
    näppäinohjeesta; väärään laatikkoon jaettu lehti menee hukkaan), ja rappu on talon ovi kynnysportaineen ja
    osoitekilpineen. Toiminto (E) jakaa lehden lähimpään laatikkoon tai rappuun; nuoli ruudun alareunassa näyttää
    suunnan ja matkan lähimmälle jakamattomalle tilaajalle. Haitat: rappujen edessä kivetys on kasteesta märkä, ja
    juosten (Shift) sen yli liukastuu (kaatuminen, päällimmäinen lehti kastuu). Kahdella pihalla nukkuu pystykorva
    ketjussa kopin edessä (Musti ja Reku): juoksuaskelet 6,5 m:n sisällä tai alle 1,2 m:n päästä kulkeminen herättävät
    sen, se hyökkää ketjun mitan (4,8 m) päähän ja puree lahkeesta, ja haukku herättää naapureita (kello hyppää
    eteenpäin). Kävellen laatikolle pääsee herättämättä, ja herännyt koira käpertyy takaisin nukkumaan, kun pysyy
    hetken poissa. Jako päättyy, kun kaikki kahdeksan on jaettu, laukku on tyhjä tai kello lyö kuusi. Palkka (rehellistä
    ansiota): 3 mk kuivasta ja 1,50 mk kastuneesta lehdestä, 6 mk lisä, jos kaikki on jaettu ennen kuutta, ja 2 mk pois
    väärästä laatikosta (enintään 30 mk). Jaon jälkeen pelaaja nukkuu jakelun taukohuoneen sohvalla ja päivä vaihtuu
    Kajaanissa (kello 8, vireys −0,25 lyhyistä unista); kaikki ajoissa ja oikein jaettuna maine +2, vähintään viisi
    +1, kesken jättäminen (F) −1 eikä palkkaa. Kainuun Sanomat on Kajaanin aamulehti (perustettu 1918). Keksittyä:
    jakelureitti, tilaajat ja nimet, postilaatikot (keskustan liike- ja kerrostaloissa lehti jaettiin oikeasti oven
    postiluukkuun tai rappukäytävään), koirat ja kopit liiketalojen edessä, yövuoron järjestely, taukohuone ja palkka;
    jakelusta ei löytynyt lähdettä. Ovet ovat pelin talojen omia ovia (kadun puoleisen seinän keskellä), eivät
    oikeiden rappujen paikkoja. Pelissä ei ole yövalaistusta: hämärä on ruudun sävy.
  - **Sotilassoittokunnan rumpalina** (#111 idea 14, `soittokunta_game.gd`, `kajaani.gd _build_soittokunta_spot`,
    `main.gd _start_soittokunta`): Kauppakadun ja Urho Kekkosen kadun kulmassa on kyltti "Kainuun Sotilassoittokunta,
    marssi torille la klo 12". Lauantaisin klo 11–14 pelaaja pääsee kerran päivässä (selvin päin) kuumeisen rumpalin
    tilalle. Peli on pelimaailmassa 3D:nä: tamburimajuri sauvoineen ja kaksitoista soittajaa neljässä rivissä
    (trumpetit, klarinetit, pasuunat ja baritonitorvi, takarivissä tuuba, pelaaja pikkurumpuineen ja bassorumpu)
    marssivat Kauppakatua torin ohi, kääntyvät oikealle Lönnrotinkadulle ja uudelleen oikealle torin laidan kevyen
    liikenteen väylälle ja pysähtyvät Pietari Brahen patsaan kohdalle (noin 220 m, 116 iskua minuutissa, askel 75 cm).
    Ruudun alareunassa on rumpurata: vasen ja oikea kapula (A ja D) lyödään, kun nuotti on osumaviivalla (tarkka alle
    0,055 s, hyvä alle 0,13 s; tyhjään lyöty on harhalyönti). Tahtimittari seuraa osumia: hyvällä tahdilla lähellä
    seisova yleisö taputtaa iskuun, huonolla rivit hajoavat ja torvet soivat epävireessä. Ennen kumpaakin kulmaa
    tamburimajuri nostaa sauvan, ja kulmassa lyödään merkkilyönti (E) kultaisen nuotin kohdalla. Patsaan lähellä E
    pysäyttää soittokunnan: osasto ottaa vielä yhden tai kaksi askelta, ja tavoite on maahan vedetty viiva kahden
    Suomen viirin välissä (metrin sisään täydet, 2,5 m puolet; ohi marssivan osaston pysäyttää tamburimajuri).
    Pysähdyttyään osasto kääntyy patsaaseen päin ja yleisö taputtaa. Pisteet: 70 % lyöntien tarkkuudesta, 15 %
    merkkilyönneistä ja 15 % pysäytyksestä (kiitettävä 85, hyvä 65, tyydyttävä 45). Rahaa ei saa: kapellimestari
    tarjoaa torikahvit ja munkin (nälkä), moraali nousee ja maine +3, +2 tai +1; kello etenee 40 min ja pelaaja jää
    torin laitaan. Marssi on tehty peliä varten (oma 16 tahdin sävel, syntetisoidut torvet, tuuba ja rummut).
    **Keksittyä:** Kainuun Sotilassoittokunta toimi Kajaanissa 1990–2013, mutta marssi tällä reitillä, lauantai ja
    kellonaika, ohikulkija rumpalina, tamburimajurin merkit ja pysäytys rumpalin merkistä ovat keksittyjä. Asu (harmaa
    puku, lippalakki, musta vyö ja messinkinapit) ja soitinkokoonpano ovat arvioita: kuvaa soittokunnasta ei löytynyt.
    Torin rannan puoleinen puurivi ja kaksi isoa kuusta (pelin omaa koristelua) siirrettiin väylän päältä sen viereen.
  - **Oma marjapöytä Kauppatorilla** (Marjat ja sienet, `torimyynti_game.gd`, `kajaani.gd _build_marjapoyta`, `main.gd
    _start_torimyynti`): torin rannan puoleisessa myyntirivissä vaateteltan ja pakettiautokojun välissä on klo 8–14 tyhjä
    harmaa pukkipöytä ja pahvikyltti TORIPAIKKA 17 · VAPAA · 15 MK; muulloin pöytä on viety pois ja vihje kertoo
    torikaupan ajan (`kajaani.gd set_marjapoyta`). Klo 8–14 kerran päivässä E pöydän edessä maksaa torimaksun
    (15 mk etukäteen) ja levittää ämpärin marjat ja sienikorin sienet pöydälle: marjat valkoisissa ämpäreissä, sienet
    pajukorissa, pahviset hintalaput (puolukka 2,00, mustikka 2,60, hilla 14,00, kantarelli 6,00 ja herkkutatti 5,00 mk/l, noin 1,6
    kertaa Vaalan ostajan litrahinta), litranmitta ja paperipussit. Peli on pelimaailmassa 3D:nä: pelaajan hahmo seisoo
    pöydän takana, ja ostajat (mummo, mökkiläinen, ravintolan kokki, turisti ja säilövä emäntä) tulevat käytävältä yksi
    kerrallaan. Ostaja haluaa litran tai muutaman yhtä lajia ja tarjoaa litrahinnan puhekuplassa; alhaalla tinkimispaneeli
    näyttää tarjouksen ja oman pyynnön (alkaa hintalapusta). W/S nostaa ja laskee pyyntöä 10 penniä (hillassa 50), E tarjoaa
    pyynnöllä, välilyönti hyväksyy ostajan tarjouksen ja Q jättää kaupan tekemättä. Ostajalla on piilotettu raja
    (0,9–1,5 kertaa hintalappu tyypin mukaan): pyyntö sen alla = kauppa (mitta kaatuu pussiin, pussi ostajalle,
    kolikot), muuten ostaja korottaa puoliväliin rajaansa ja kärsivällisyys (kuplan palkki) vähenee, ja loppuun kulunut
    kärsivällisyys vie ostajan pois. Roskaiset marjat (yli 8 %) ostaja huomaa, ja raja laskee 1,5 kertaa roskaosuuden.
    Myynti päättyy, kun tavara loppuu tai kahdeksan ostajaa on käynyt (F pohjassa pakkaa pöydän kesken): myymättömät
    palaavat ämpäriin ja koriin, tulot ovat rehellisiä ansioita, ja kello kulkee pelin aikana kuten muissa minipeleissä;
    pakatessa se täytetään pystytyksen ja punnituksen kestoon (20 min ja 8 min ostajaa kohti), jos peli oli sitä
    lyhyempi (sama tapa kuin Keisarin kyydissä ja salibandyssa).
    Keksittyä: toripaikka, maksu, hinnat (V-282), ostajat ja repliikit.
  - **Muikkukeittokoju Kauppatorilla** (#111 idea 13, `keitto_game.gd`, `kajaani.gd _build_tori`, `main.gd
    _start_keitto`): torin rannan puoleisella reunalla keskimmäisten penkkien välissä on sinivalkoraitainen katos ja
    MUIKKUKEITTOA-kyltti (tiskissä "Annos ja ruisleipä 12 mk"). Kojua pitää Aune, ja lounasaikaan klo 10–15 pelaaja
    pääsee kerran päivässä kauhan varteen (E tiskin edessä). Peli on pelimaailmassa 3D:nä kojulla: pelaajan hahmo seisoo
    tiskin takana kattilan vieressä, Aune takakulmassa ja asiakkaat jonottavat tiskin eteen (enintään kolme kerrallaan,
    kymmenen 100 sekunnin ruuhkassa). Jonon kärki kertoo toiveensa puhekuplassa, ja kärsivällisyys kuluu kuplan
    palkissa: mummo haluaa kuumaa (82–96 °C), lyseolainen ei liian kuumaa (58–76 °C), turisti sakeaa (paljon kalaa) ja
    työmies tavallisen annoksen. Kattilan mittarit ovat vasemmalla: lämpö alueineen ja kärjen toive kehyksenä, sakeus
    (kalaa annosta kohti: alle 0,45 on laihaa, yli 0,9 sakeaa), annokset, peratut kalat ja liekin taso. Liekkiä
    säädetään (A/D, neljä tasoa: lämpö hakeutuu tasoa vastaavaan lämpöön noin viidessä sekunnissa), muikku perataan
    kolmella painalluksella (Q: pää, perkeet, huuhtelu), peratut kaadetaan kattilaan (välilyönti), lientä lisätään kaksi
    annosta kerrallaan (S: laimentaa ja jäähdyttää) ja E annostelee jonon kärjelle. Liian kuuma polttaa suun, haalea tai
    laiha keitto ei mene kaupaksi, ja yli 98 asteessa keitto kiehuu yli (annoksia hukkaan). Palkka on 2 mk myydystä
    annoksesta ja 1 mk juomaraha nopeasta palvelusta (rehellistä ansiota), vuoron päätteeksi lautasellinen keittoa
    (nälkä), hyvästä vuorosta moraalia ja mainetta; vuoro vie tunnin. Muikkukeitto nimettiin Kajaanin pitäjäruoaksi
    1980-luvulla (Wikipedia: Kajaani). Keksittyä: koju ja sen paikka, Aune, hinnat, palkka, aukiolo, asiakkaiden
    toiveet ja lämpörajat sekä se, myytiinkö keittoa torilla 90-luvulla. Testi `--scene=keitto`.
  - **Bingoilta City Bingossa** (#111 idea 16, `bingo_game.gd`, `main.gd _start_bingo`): Kauppakadun ja Lönnrotinkadun
    kulman City Bingon keltaisen BINGO-kyltin alla on ovi ja E-paikka. Illalla 17–22 (arvio), kerran päivässä, kolmen
    kortin vihko maksaa 4 mk. Peli on 3D: pelaaja istuu bingosalissa (`bingohalli.gd`) omalla paikallaan, bingotussi
    kädessä ja lippu edessä. Edessä ovat kuuluttajan pönttö, jonka ikkunassa pallot pomppivat, numerotaulu seinällä ja
    palkintopöytä emäntineen. Numeroita on 75 (sarakkeet B 1–15, I 16–30, N 31–45,
    G 46–60, O 61–75), ja kuuluttaja huutaa uuden noin 2,5–2,8 sekunnin välein: viimeisin näkyy isona pallona ja kaikki
    huudetut numerotaulun lamppuina, joten ohi menneen numeron voi leimata myöhemmin. Tussia liikutetaan ruutu kerrallaan
    (A/D, W/S) tai vapaasti hiirellä, E leimaa, Q nostaa katseen tauluun ja välilyönti huutaa BINGO. Pöytänaapurit
    huutelevat neuvoja ja vihjaavat leimaamatta jääneestä numerosta. Kierroksia on kaksi:
    yksi rivi (vaaka, pysty tai lävistäjä) ja kaksi riviä samalla kortilla. Salin viisi muuta pelaajaa (Eila kahdella
    kortilla, Raili, Martta, Veikko ja Aune) pelaavat oikeilla korteilla samoista numeroista ja huutavat 1,2–2,6 s
    kuvionsa täyttymisen jälkeen, joten kierroksen voittaa noin joka kolmannella kerralla, jos leimaa kaiken ja huutaa heti
    (simuloitu 300 kierrosta). Voittorivi luetaan tussin kärjellä, ja emäntä tuo
    palkinnon pöytään. Humalassa tussi heiluu. Huutamattoman numeron leima jää korttiin
    (muste ei lähde) mutta ei kelpaa valvojalle, ja väärä huuto nolottaa (stressi). Palkinnot ovat tavaraa, ei rahaa:
    yhdestä rivistä kahvipaketti ja lenkkimakkara (makkara mukaan, kuten kaupasta) ja kahdesta rivistä K-kaupan
    ostokortti (25 mk). Voitosta moraalia ja maine +1, ilta vie 1 h 15 min. Esikuva: talon julkisivu 1989 kuvasta;
    Suomessa bingon voitot ovat tavarapalkintoja ja ostokortteja, ja pohjoisen bingohallit kukoistivat (Kaleva). Keksittyä:
    salin sisustus, aukiolo, hinnat, kierrosten kuviot ja pelaajat (V-284). Testi `--scene=bingo`.
  - **Asemalaiturin hyvästit** (#56, `rikos/hyvastit.gd`, osa kuten pilluralli): Kajaanista muutettiin 90-luvun
    puolivälistä lähtien paljon Ouluun ja Helsinkiin (lukuja ei esitetä). Sunnuntai-iltana klo 18.30 alkaen asema-
    laiturilla, 13 m junaan nousun kohdasta, Tiina odottaa Oulun junaa (lähtee 20.35) matkalaukun kanssa, ja Jussi
    saattaa (keksityt hahmot). Hiljainen tarina, ei vitsejä. "Onko kaikki mukana?": reppu jäi Asemanbaariin
    tuolin selkään, ja sen saa mukaan sieltä (E). Samalta tiskiltä saa kaksi kahvia (2,40 mk, vapaaehtoinen). Baariin
    pääsee laiturilta suoraan (ovi aseman seinässä). Kun reppu on tuotu, valitaan
    yksi kolmesta tavasta sanoa hyvästit (soittakaa joka sunnuntai, juna kulkee kumpaankin suuntaan, hiljaisuus). Kaikki
    päättyvät samoin: juna pysähtyy vaunun ovi parin kohdalla, ovi aukeaa, Tiina nousee astimet reppu selässä kaiteesta
    kiinni pitäen, ja Jussi nostaa matkalaukun kynnykselle, josta Tiina vetää sen eteiseen. Ovi sulkeutuu, juna lähtee, ja he
    vilkuttavat toisilleen, Tiina oven ikkunasta (`rikos/junaan_nousu.gd`, `vaunun_ovi.gd`, `vilkutus.gd`). Jos laiturilla
    seisoo jo juna, Tiina kävelee sen lähimmälle ovelle. Molemmat lupaavat soittaa.
    Legendaarinen hetki "Asemalaiturin hyvästit" (`endings.gd`), maine +2 kerran, ei rahaa. Päiväkirjaan tulee
    sivutehtävä samalla nimellä. Hetken jälkeen paria ei enää ole laiturilla. Ajankohta on sunnuntai-illan
    juna, jolla opiskelijat palaavat Ouluun; issuen toinen vaihtoehto oli elokuun loppu, mutta pelissä ei ole kuukausia.
    Testi `--scene=hyvastit`.
  - **Runoviikko** (#55, `rikos/runoviikko.gd`, minipeli `runo_game.gd`): Kajaanin Runoviikko alkoi 1976 nimellä Sana
    ja sävel. Nimi Runoviikko oli käytössä jo 1988 (Yle Elävä arkisto). Pelissä ei ole kuukausia, joten "juhannusviikon"
    runoilta on joka torstai ja perjantai (juhannusaatto) klo 17–21 Eino Leinon patsaan edessä Rantapuistossa
    (V-122). Paikalla ovat opettaja Hilkka (eläkkeellä, keksitty hahmo), viisi kuulijaa kaaressa, RUNOVIIKKO-banderolli
    ja mikrofoniteline. Hilkalta voi kysyä Runoviikosta (sanotaan-muodossa) tai kuunnella runon (mielihyvä +1 kerran
    päivässä). **Runonlausunta** pelataan 3D:nä patsaan edessä: pelaajan hahmo mikrofonin ääressä, Hilkka ja yleisö
    paikalla, ja kamera on rajattu laskemalla yleisön käytävästä. Säepari tulee runopaperille sana kerrallaan, ja
    viimeinen sana puuttuu. Neljästä sanasta valitaan se, joka sekä riimittyy että sopii merkitykseen (harhautuksina
    riimi ilman merkitystä ja merkitys ilman riimiä), ennen kuin henki loppuu (8 s). Valinta A/D tai hiirellä, E
    lausuu; humalassa valinta lipsahtaa. Kolme säeparia kuudesta (omia säkeitä Leinon hengessä). Vähintään kaksi
    oikein: yleisö taputtaa, mielihyvä +3 (kerran päivässä) ja maine +1 kerran. Päiväkirjaan tulee sivutehtävä
    "Runoviikko". Testi `--scene=runoviikko`.
  - **Lomamiehet** (#54, `rikos/lomamiehet.gd`): Kainuun prikaatin varusmiehet lähtevät viikonloppulomille
    perjantaina. Pelissä perjantaina klo 13.30–17.20 Kajaanin laiturilla odottaa seitsemän varusmiestä
    maastopuvun kesäasussa, vihreät baretit päässä ja kantolaukut maassa tai olalla (puvun ja baretin sävyt ovat
    arvioita, V-123). Alokas Kemppainen (keksitty hahmo) on hukannut barettinsa: se on yhdessä kolmesta paikasta
    (aseman oven vieressä tai laiturilla porukan takana). Baretin voi nostaa E:llä ja antaa takaisin: maine +1
    kerran. Lauantaina klo 11–20 kaksi lomalaista seisoo Mantan Grillin jonossa. Päiväkirjaan tulee sivutehtävä
    "Lomamiehet". Testi `--scene=lomamiehet`.
  - **Paperitehtaan nimenvaihto** (#53, `taneli_interior.gd set_upm`, `main.gd _taneli_yhtio`): Kajaani Oy liitettiin
    1989 Yhtyneisiin Paperitehtaisiin, ja YP ja Kymmene yhdistyivät UPM-Kymmeneksi 1.5.1996. Pelissä ei ole vuotta,
    joten nimi vaihtuu pelin toisella viikolla (päivästä 8 alkaen). Pitkässä Tanelissa paperitehtaan porukan pöydän
    yllä on yhtiön viiri: ensin KAJAANI OY (sininen), sitten UPM-KYMMENE (vihreä). Porukan puheet seuraavat nimeä
    (fuusiohuhut ja irtisanomispelot), ja ensimmäisellä käynnillä vaihdon jälkeen Tero kertoo siitä. Testi `--scene=upm`.
  - **Nurmikadun bändikämppä** (#52, `bandikamppa_interior.gd`, minipeli `rumpu_game.gd`): kaupungin sivistystoimen
    nuorisotila Nurmikadulla oli Kajaanin bändien päämaja noin kaksi vuosikymmentä (Yle 2012, Kainuun Sanomat 2006).
    Taloa ei löytynyt, joten kyltti NUORISOTILA on Nurmikatu 3:ssa (arvaus, V-125); auki klo 16–22. Sisällä
    harjoitushuone munakennolevyineen, rumpusetti, vahvistimet, sohva, julisteet ja varauslista. Keksitty bändi
    Routasielu treenaa: Jonna (kitara), Pete (basso ja laulu) ja rumpali Make sohvalla ranne kipsissä. Lauantaina olisi
    keikka, joten pelaaja soittaa rummuilla läpimenon: hi-hat, virveli ja bassorumpu tahdissa (112 bpm, 8 tahtia,
    kaksi fillausta), nuotit tulevat oikealta osumaviivalle. Peli on 3D:nä kämpässä: pelaajan hahmo rumpujakkaralla,
    bändi soittaa ympärillä. Vähintään 60 %: mielihyvä +3 ja maine +1 kerran; läpimeno kerran päivässä. Päiväkirjaan
    sivutehtävä "Bändikämppä". Testi `--scene=bandikamppa`.
  - **Kajaanin Haka kotiottelussa** (#51, `rikos/haka.gd`): ottelu pelataan Liikuntapuiston kentällä (kenttä, rata, viivat ja
    maalit: `kajaani.gd _build_liikuntapuisto`; ottelu, vaihtopenkki, yleisö ja koju ovat kentän kehyksessä). Lauantaisin klo 15–16.50 Haka pelaa
    kotiottelun Ilvestä vastaan: 22 pelaajaa, tuomari ja rajamies, yksinkertainen syöttö- ja laukaussimulaatio, ei tulosta.
    Katsomon edessä yleisö ja Hakan kannattaja (talker "hakafani", "melkein liigaan" ja karsinnat kerrotaan-muodossa),
    eteläpäädyssä makkarakoju (makkara 2,50 mk, kahvi 1 mk). Lähestyessä kuulutus. Kerran ottelussa pallo lentää pohjoispään
    yli: nosta se (E) ja vie rajamiehelle (E) -> maine +1 kerran. Sivutehtävä "Haka kotiottelussa". Testi `--scene=haka`.
  - **ATK-alkeet pääkirjastossa** (#50, `kirjasto_interior.gd` luokka, minipeli `atk_game.gd`): Vaalan työvoimatoimiston
    virkailija antaa kurssiesitteen (reppuun). Kajaanin pääkirjaston salin länsiseinällä ovi ATK-luokkaan: neljä
    näyttöpäätettä, valkotaulu ja fläppitaulu, kouluttaja Raija (talker "kouluttaja") ja kolme lama-ajan kurssilaista
    (ma–to 10–15). Vapaalla koneella 3D-minipeli omin käsin pöydän ääressä, seitsemän tehtävää: virtakytkin, kuvakkeen
    kaksoisnapsautus, ikkunan raahaus katkoviivalle, nimen kirjoitus, Tiedosto → Tallenna, levyke asemaan (A/D tai hiiri
    kääntää: etiketti ylöspäin, metalli edellä) ja DOS-kehotteen DIR. Käynnistyksen aikana Eino osoittaa omaa näyttöään
    hiirellä kuin kaukosäätimellä. Raija neuvoo ja kurssilaiset huutelevat. Läpäisy: Raijan todistus, jossa on kirjoitettu
    nimi, virheet, aika ja arvosana, reppuun, moraali ja mielihyvä, kerran maine +1.
    Testi `--scene=atk`.
  - **Tunnelivoimala** (#49, `rikos/tunneli.gd`): Koivukoski III:n kalliotunneli kulkee kaupungin alta ja purkautuu
    Ämmäkosken alapuolelle. Purkuaukko on veden alla (paikka arvaus, n. 100 m voimalasta luoteeseen), ja pinnassa kuohuu
    pehmeä vaahto. Lähimmällä rannalla keltainen kyltti "KOIVUKOSKI III · PURKUTUNNELI" (ensimmäinen käynti antaa
    viestin). Ämmäkosken voimalan maapuolen seinällä vahtimestari (talker "voimalavahti", klo 8–17) kertoo tunnelista,
    louhinnasta, kuohusta ja vanhasta voimalasta kerrotaan-muodossa; kaikki kuultu = sivutehtävä "Tunnelivoimala".
    Samalla korjattu kaukomaisematason korkeus (126 m -> ruudukon matalimman maan alle), joka peitti alajuoksun veden.
    Testi `--scene=tunneli`.
  - **Spraymaalarit linnan raunioilla** (#71, `rikos/spray.gd`): parittomina päivinä klo 15–20 Jani ja Tiina-Mari
    spraymaalaavat linnan etelämuuriin puolivalmista "KAJAANI ROC" -tägiä ja sydäntä "J+T" (decal, suhina ja purkin
    kalina). Linnasaaren nurmella penkillä istuu Hilma-mummo (talker "hilma", klo 10–19) pullapussin ja termarin kanssa
    ja antaa tehtävän: mene sanomaan niille. Teineille (talker "teinit") neljä tapaa: asiallinen "1600-luvun linna",
    "Poliisi tulee!" (pakenevat, spraypullo jää maahan ja sen voi nostaa reppuun), "Mummo käski" (Hilma on Janin mummo)
    tai "Saanko kokeilla?" (spraypullo reppuun, maine −1, Hilma ei anna pullaa). Hilmalta pulla ja kahvi (nälkä,
    mielihyvä +3, kerran maine +1) ja toinen pulla reppuun. Kaupunki pesee tägin: seuraavana päivänä haalistunut, sitten
    poissa. Sivutehtävä "Töhryt linnan muurissa". Testi `--scene=spray`.
    Kahvit ovat välianimaatio (#76): pelaaja istuu Hilman viereen, termarikahvit ja korvapuusti Pekka Heikkisen
    leipomosta, Hilma torkahtaa ja kamera kääntyy muuriin. Teineiltä jäi spraypullo nurmelle. Muurin kohdassa u −6,5
    "Maalaa salaa muuriin" avaa minipelin (`spray_game.gd`): liidulla luonnosteltu mulkku, suutin hiirellä tai
    liikenäppäimillä, suihku hiirellä tai toimintonäppäimellä, hyppy ravistaa purkkia (paine). Hilma liikahtaa välillä
    ja katsoo: jos silloin suihkuttaa, jää kiinni (maine −1 kerran, Hilma hereillä loppupäivän; yritä, kun penkki on
    tyhjä). Valmis teos jää muuriin pysyvästi (tallennetaan pisteinä), mielihyvä +6 ja legendaarinen hetki
    "Mulkku linnan muurissa" (`linnan_mulkku`).
  - **Getaway-video** (#77, `rikos/getaway.gd`): Kauppatorin torikojusta Video-Kainuun Kimmo myy käytetyn VHS-C-kameran
    (45 mk) ja peltitelineen (8 mk), torin kirppispöydästä Aili valeasun: pilottilasit ja tekoviikset (6 mk). Oman mopon
    vieressä "Asenna videokamera mopoon" (kamera näkyy ohjaustangossa). Mopolla torille ja E: valeasu päälle, kameran
    etsimessä selfie ja lähtölaskenta, sitten REC ja reitti torilta keskustan katuja pitkin oransseina renkaina (6 kohtaa,
    aikaraja). Puolivälissä poliisipartio: ilman valeasua "Hei! Sehän on se...!" (otto katkeaa, sakko 60 mk, maine −3,
    teline irrotetaan), valeasussa "Kuka toi oli?!". Pois selästä tai aika loppuu = otto pieleen, uusi yritys heti.
    Valmis otto: getaway-kasetti reppuun, mielihyvä +5, ensimmäisestä maine +2 ja legendaarinen hetki
    "Getaway Kajaanissa" (`getaway_kajaani`). Sivutehtävä "Getaway-video". Testi `--scene=getaway`.
    **Oma ajo videona:** oton aikana tankokameran paikka ja asento tallentuvat (20 näytettä sekunnissa), ja valmiin oton
    jälkeen ajo katsotaan heti välianimaationa kameran näkökulmasta: 90-luvun nimiruutu (ilmakuva reitistä hitaalla
    zoomauksella, "NORMIPÄIVÄ ESITTÄÄ", iso kallistettu liukuväriotsikko KAJAANI tai VAALA iskeytyy esiin välähdyksen
    kanssa, alaotsikko GETAWAY liukuu sivulta; sama tyyli kuin `tools/video/nimiruutu.py`), sitten 4:3-kuva VHS-ilmeellä (juovat, värien leviäminen, häiriökaista, PLAY ja nauhalaskuri).
    Taustalla soi joka kerta arvottu biisi kuulokkeiden biisikirjastosta (`VIDEO_BIISIT`: 90s Racer Techno, Acid Action,
    Robotertanz, Bitten by the Rave Spider), moottorin ääni jää sen alle. Yli 36 sekunnin ajo pikakelataan (enintään 3x). Poliisi reagoi nauhalla samassa kohdassa kuin otossa. Mopo on
    katselun ajan piilossa maalissa, ohjaus on pois ja E ohittaa; viesti ja legenda tulevat videon jälkeen (kasetti ja
    palkinnot on kirjattu jo ennen sitä). Sama Vaalassa.
  - **Temppukasetti Kajaanissa** (#103, `rikos/temput.gd`): kun nauha kiertää Vaalassa (askel 2), Kimmo kopioi sen kojulleen
    ("Se on mennyt Seinäjoellekin"), ja sen jälkeen kaksi torin mummoa Ailin pöydän vieressä tunnistaa pelaajan (kupla, kun
    ollaan alle 8 m:n päässä). Aili muistaa laiturihypyn, kun Zabukin pojat ovat nähneet nauhan. Silloin Kimmo tarjoaa
    **Torin sankkorallin**: getaway-reitti torilta Raatihuoneen ja Koskikaran kautta kirjastolle tarkastuspisteineen (seuraava rengas ja reitti sille näkyvät pienoiskartassa), aikaraja pituus/14,5 + 12 s + 3 s jokaisesta jyrkästä kulmasta, ei partiota;
    Kimmo kuvaa mopolla perästä. Valmis: Temppukasetti (Kajaani), maine +2 ja legendaarinen hetki "Paikallinen
    VHS-kuuluisuus" (`vhs_kuuluisuus`).
  - Seurahuone, Kauppakatu 11 (Pitkänen 1945): valkoinen 4-kerroksinen funkis (kuva 2021): toisessa kerroksessa pyöreäpäinen
    erkkeri ja yhtenäinen lasinauha, pohjoispäässä pyöreäkulmainen porrastorni lipputankoineen, kyltti erkkerin otsassa.
  - Luotikuja (`kajaani_kujat.gd`): kuja Kauppakadulta Välikadulle Kauppakatu 13:n läpi (kuva 2010-luvulta). Oranssi kulkuaukko,
    punaiset lasipaneelit, silta kujan yli, punainen kaarimarkiisi, tikkaat ja kummallakin reunalla terassi kaiteineen,
    rottinkituoleineen ja istujineen. Kyltit RAVINTOLA ja GRILLI ovat nimettömiä, koska kuvan ravintolat ovat 90-lukua uudempia.
  - City-käytävä (`kajaani_kujat.gd`): Kauppakatu 26:n pilarikäytävä, alempi piha, yhdeksän askelmaa, ylempi piha ja aukko
    Pohjolankadulle (kuvat 2010-luvulta). Club 96, VIDEOFILMA ja MAKUUNI, sininen aurinkovarjo ja terassi muurin päällä.
    Kummastakin kujasta pääsee kävellen läpi; sisätiloja ei ole.
  - Wuoren kirjakauppa, Kauppakatu 24 (kuva 1989): valkoinen klinkkerijulkisivu, 3 kerrosta, WUOREN KIRJAKAUPPA.
  - Kauppakatu 26, Wuoren naapuri (kuvat 1989): okrankeltainen 2-kerroksinen, punavalkoiset markiisit, SUUTARI-pysty-
    kyltti, SUUTARI-ESKO, KIOSKI · GRILLI ja MATTO-PEKKA (talon pohja on OSM:n nykyinen).
  - Anttila, Kauppakatu 5 (Heps 1978 -> Anttila, suljettiin 2016; kuvat 2008–2014): harmaa 2-kerroksinen
    metallikasettitalo, lasinauha, punainen ANTTILA torin puolella ja A-merkki katolla (merkki 90-luvun asussa).
  - Kauppakatu 21 (Aulanko 1939, hotelli-ravintola ja SOK Maakunnan liiketalo): valkoinen funkis.
  - Hotelli Kajanus, Koskikatu 3 (1986): beige tiili, 4 kerrosta.
  - Kino Sisu Kansanpirtissä, Linnankatu 2 (elokuvateatteri 1981–2003 nimillä Bio Linna ja Kino Sisu, fi.wikipedia
    Kainuun Kansanpirtti / Kainuun Sanomat 2019; kansanpirtti.fi ja seurantalot.fi antavat 1980–2003. Kajaanin elokuvakerhon historiikin mukaan teatteri oli syksyllä 1998 Kino Sisu, Nevskinon omistama ja Kajaanin ainoa toimiva elokuvateatteri, joten kyltti KINO SISU on oikein ainakin 90-luvun lopulle; Bio Linnan nimenvaihdon vuosi ei selvinnyt): okra rappaus, satulakatto. Kino Kalevala pääkirjastossa
    (1986–1998).
  - Liikuntapuisto, Lönnrotinkatu (Kajaanin Hakan kotikenttä): 90-luvun asu Kajaanin vuoden 1987 ilmakuvan mukaan
    (`_build_liikuntapuisto`). Alueella on yksi nurmikenttä viivoineen, maaleineen ja kulmalippuineen (100 x 64 m),
    sen ympärillä vaalea 400 m:n juoksurata (4 rataa) ja länsilaidalla vanha katsomo. Nykyinen tekonurmi ja kentän
    poikki kulkeva pyörätie ovat myöhempiä, joten ne on jätetty pois. Laserin puut kentältä on raivattu. Askelissa
    nurmi ja rata kuuluvat omina pintoinaan. Arvauksia ovat pinta (nurmi), radan materiaali (hiekka tai tiilimurska)
    ja ratojen määrä (issue #51).
  - Pekka Heikkisen leipomo, Välikatu 7 (yritys 1913, talo 1940-luvun lopulta; paloi toukokuussa 2018, purettiin 2021;
    Yle 2018, 2021 ja 2025): palautettu omalle paikalleen. Pohja ja korkeus MML:n laserkeilauksesta 2016 ennen paloa
    (12 x 17 m, räystäs noin 9 m, loiva harjakatto, takana matala siipi), ulkoasu Ylen kuvasta 2021: kaksikerroksinen
    vaalea rapattu tiilitalo, katutasossa näyteikkunat ja tumma markiisi, sen yllä PEKKA HEIKKINEN & KUMPP., katolla
    tiilipiippu. Tontin nykyinen parkki on poistettu.
  - Kauppakatu 30: vuonna 1971 rakennettu liiketalo Raatihuoneen vieressä (myöhemmin S-market, purettiin 2020
    Raatikeskuksen tieltä; Yle 2019–2020), pohja ja korkeus 2016 laserista (noin 3 000 m², 5 m, tasakatto), ulkoasu
    kuvista 2003–2019 (Yle 2010 ja 2019, Commons 2018, reijoheikkinen.fi 2003 ja 2009): matala vaalea laatikko, torin ja
    Linnankadun puolella yhtenäiset näyteikkunat, niiden yllä vaalea profiilipeltinen otsanauha, kattoreunalla
    lipputangot. 90-luvun liikkeiden kylttejä ei tiedetä (S MARKET -kyltti näkyy 2003 alkaen). Kellarissa Domino-baari
    (suomi24: "nykyisen Raatikeskuksen parkkihallin kohdalla", lopetti vuoden 2000 lopussa; portaat alas), DOMINO-kyltti
    Kauppakadun puolella (oven paikka ei selvinnyt, arvio).
    Raatikeskuksen pysäköintihallin parkki on poistettu.
  - Asemaravintola asemarakennuksessa.
  - Vanha linja-autoasema, Sammonkatu 14 (arkkitehti Kauko Tiihonen 1968, purettiin 2018): Sammonkadun, Lönnrotinkadun
    ja Sotkamontien välinen tontti (kaavaselostus Sammonkaari 2020: kortteli 17, LA-alue, I krs, 1000 k-m²). Ulkoasu
    ilmakuvasta 2018: pitkä yksikerroksinen halli Sammonkadun varressa, tasakatto, jonka poikittaiset harjanteet tekevät
    räystäästä aaltoilevan, hallipään katolla kattolyhdyt tummin kolmioikkunoin, hallipäässä katos pylväineen ja
    lasiseinä ruskein puittein, toimistopäässä valkoiset paneelit. Katolla LINJA-AUTOASEMA-kirjaimet ja Matkahuollon
    pyöreä merkki. Laiturit 1–4 katoksen reunassa ja 5–8 pihan saarekkeella, linja-autot ajossa (ks. yllä) ja
    taksit; asfalttipiha ja ajoliittymä Lönnrotinkadulle. Tontin 2020-luvun kerrostalo on poistettu ja
    pihan maasto tasoitettu leivonnassa (korkeusmallissa on uudisrakennuksen kaivanto). Kioskien ja kahvion nimiä ei
    ole, koska niitä ei saatu varmistettua.
  - Mantan Grillin toinen piste linja-autoasemalla: rakennuksen keskellä laitureille päin (muistitieto, pelin tekijä;
    verkkolähteistä ei löytynyt). Grillihuone hallin rungossa, myyntiluukku katoksen alle, ulkotiski, MANTAN GRILLI
    -kyltti luukun yllä, sisällä tiski, grilli ja huuva, myyjä ja kaksi asiakasta jonossa. Kyltin asu on arvio.
    Luukulla E (auki 9–03), sama lista kuin pääpisteessä (alla); syödään heti (nälkä hellittää).
  - Mantan Grillin pääpiste, Sudenpolku 15 (Lehtikangas): käyttäjän muistitiedon mukaan 90-luvulla nykyisellä
    paikallaan; kioski näkyy Kajaanin ilmakuvassa 2001 pysäköintipaikkoineen (ei vielä 1987). Suomi24 2016: asiakas
    "90-luvun alusta, kun Vesku ja Manta aloittivat", luukku ja pitkät jonot; Kaleva 23.4.2006: Suomen paras grilli
    Ilta-Sanomien lukijaäänestyksessä 2005, omistaja Vesa Schroderus vaimonsa kanssa 13 vuotta, maine levisi Kainuun
    prikaatin varusmiesten mukana. Pelissä (`kajaani.gd _build_manta`) esikuvien (Sluurpy-kokoelman Google- ja
    Tripadvisor-kuvat 2010-luvulta talvella ja kesällä, Kaleva 2006; eivät repossa) mukaan: valkoinen pystylaudoitettu
    puukioski OSM-pohjalle (6,3 × 14 m), loiva harjakatto laserin mukaan leveällä räystäällä, etupääty pysäköintipaikalle
    päin ja sen katos kulmatolpilla, räystään alla punainen MANTAN-kyltti kahden Coca-Cola-kyltin välissä (90-luvulle
    sopivat), pienruutuinen ikkunarivi, myyntiluukku tiskeineen ja ovi, harmaa sokkeli ja alaosa, punainen piippu
    kyltteineen harjalla, A-teline, roska-astia, penkki ("ulkosalla penkki", arvostelut 2024–25), kesäterassi
    puukaiteineen, kaksi pöytää ja aurinkovarjo sekä lähes täysi pysäköintipaikka ("piha täysi"). Terassin etukulmassa
    on haastepöytä (`kajaani.manta_poyta`, Mega Manta -haaste alla). Luukulla E (auki 9–03, sama kuin asemalla), lista Sluurpy 2025:n
    annosnimistä ja Suomi24 2009:stä ("Mantan tulinen kebab-kastike", isot annokset), hinnat pelin arvioita:
    Mega Manta 8,90 mk, Mantan erikoinen 5,90 mk, kebab ranskalaisilla tulisella kastikkeella 7,40 mk, kebab-salaatti
    makkaran paloilla 6,90 mk, makkaraperunat 5,60 mk, lihapiirakka kahdella nakilla 3,90 mk, lihapiirakka lenkillä
    4,40 mk, herkkuhampurilainen 5,20 mk, aurajuustoburgeri 5,60 mk, ananashampurilainen 5,40 mk ja ranskalaiset 2,80 mk.
    Isot annokset vievät enemmän nälkää. Myyjä kysyy "tulisella vai miedolla?" ja puhuu jonosta ja lomalaisista.
  - **Mega Manta -haaste** (`megamanta_game.gd`, pohja lihapiirakkahaaste): pääpisteen luukulta
    valinta "Mega Manta -haaste" (Mega Mantan hinta 8,90 mk), kerran päivässä aukioloaikana; ei linja-autoaseman
    pisteessä. Syödään FPS-näkymässä terassin etukulman pihapöydässä (`kajaani.manta_frame`; kolmas pöytä penkkeineen,
    penkeille lisättiin jalat). Kädessä Mega Manta: pitkä paahdettu sämpylä rasvapaperissa, kansi nojaa taakse,
    täytteinä pihvi, kebab, makkaraviipaleet, tomaatti, kurkku, kurkkusalaatti, jäävuorisalaattisilppu, raastettu juusto,
    oranssi ja tulinen punainen kastike ja valkoinen kastike yli laidan (tulkinta esikuvista, ei varmistettu, V-164);
    tarjottimella kolme lisää. Välilyönti haukkaa (pala katoaa, 8 haukkua = yksi Mega Manta), vasen ja oikea vuorotellen
    pureskelevat, W juo limua (laskee polttoa ja vatsaa), F pohjassa luovuttaa; aikaa minuutti. Vatsamittari ja
    **polttomittari**: tulinen kastike nostaa polttoa joka haukulla, poltto laantuu hitaasti; täysi poltto "Suu palaa!"
    ja täysi vatsa "Ei mahdu!" päättävät haasteen. Tulos Mega Mantoina (esim. 2,1). Kommentoijat 3D-hahmoina pöydän
    ympärillä: myyjä (tulee luukulta, luukku tyhjenee), ennätyksen haltija jääkäri Heikkinen (Kainuun prikaatista
    lomalla palvelusasussa ja baretissa, kädet puuskassa; M62-kuviota pelissä ei ole), paperitehtaan vuoromies ja
    opiskelija jonosta. Ennätystaulu on kyltti kioskin kyljessä pöydän kohdalla ("MEGA MANTA -HAASTE / ENNÄTYS /
    Jääkäri Heikkinen / 2 Mega Mantaa"). Ennätyksen ensimmäinen rikkominen on legendaarinen hetki **Mega Mantan
    kuningas** (`megamanta_legenda.gd`): koko terassi laskee, Heikkinen laskee rasvapaperit ja mittaa myyjän tuoman
    sämpylän rullamitalla (32 cm), myyjä vetää tussilla viivan Heikkisen nimen yli ja teippaa alle lapun "Paapelin mies",
    kuningas röyhtäisee tulisen pilven Heikkisen naamalle ja otsikko. Uusi ennätys ja maine +5; taulu, ennätys ja päivä
    tallentuvat (`[kajaani] megamanta`). Myöhemmin Heikkinen tai myyjä muistelee haasteen alussa. Sivutehtävä
    "Mega Manta -haaste" tulee tiedoksi luukulla tai iltaporukan juorusta ja kuittautuu ennätyksellä.
  - **Mantan iltaporukka** klo 18–23: kaksi mopoa, musta auto ja neljä nuorta katoksen sivulla (`kajaani.manta_porukka`).
    E juttelee: juoruja Kajaanin sivutehtävistä ja paikoista (Teron kädenvääntö ja pubivisa Pitkässä Tanelissa, Hakan
    kotiottelu Liikuntapuistossa, Kauppakadun ympyrä ja Raatihuoneentorin parkki, Titty Twisterin amatööri-ilta,
    perjantain lomalaiset ja baretti, Nurmikadun nuorisotila, linnan Messenius, Hoikankankaan ammunnat ja
    Mega Manta -haaste). Myyjällä on "Mitä kuuluu?" -juttuja haasteesta, kastikkeesta ja lomalaisista. Testi
    `--scene=mega_manta`.
  - Hupari (Kajaanin Huvipuisto, työväenyhdistyksen tanssipaikka, Setti Vuorelan bändi-illat 70-luvun lopulta):
    Onnelan alueella joen rannalla Onnelantien varressa; tanssilava, vanhoista junavaunuista kootut rakennukset ja
    hiekkaparkki. Tarkka paikka ei selvinnyt, ei kylttiä.
  - Pitkä Taneli (pubi 1968–2019, Osuuskauppa Maakunta; nimetty Daniel Cajanuksen mukaan): Kauppakatu 21, eli
    SOK Maakunnan liiketalon kortteli Raatihuoneentorin koillislaidalla (Raflaamo, Yelp; Wikivoyage antaa saman korttelin
    Linnankadun puolen, Linnankatu 21). Yle 2019: toiminut keskustassa vuodesta 1968 ja suljettiin 21.9.2019, eli
    paikalla myös 90-luvulla. Commons-kuva (Pub_Pitka_Taneli_in_Kajaani.JPG, 2010-luku): tumma pystyprofiilipelti-
    julkisivu, lasiseinä, karhunpääkyltti ja terassi kiveyksellä, valkoiset naapuritalot. Käyttäjän mukaan pubi oli
    Linnankadun puolella ja terassi oli jo 90-luvulla. Pelissä (`kajaani.gd _build_pitka_taneli`) korttelin
    kaksikerroksisen liiketalon 232773030 Linnankadun seinällä (viisikerroksinen 232773152 ei ulotu kadulle): lasiseinä, tumma profiilipelti, musta markiisi, nimikyltti, karhunkyltti, Sandels-kiekot ja
    puulattiaterassi kaiteineen, pöytineen ja tuoleineen. Leveys (enintään 12 m) ja paikka seinän keskellä ovat arvio (V-74). Etukaiteessa on aukko oven kohdalla ja aukossa puinen luiska kadulta.
  - **Pitkä Taneli sisältä** (pelin Kajaanin baari, `taneli_interior.gd`, tila `in_taneli`): oven E vie sisään
    (`main.gd _kajaani_baari`, ulos takaisin Linnankadulle); Vaalan taksitolpalta pääsee samaan paikkaan taksilla.
    Auki klo 11–2 (arvio: Ylen mukaan aamuisin vakiokahvittelijat lukivat lehtiä, anniskelu 90-luvulla klo 2 asti;
    tarkkoja aukioloaikoja ei löytynyt). Sisustus Ylen kuvista tammikuun 2015 remontista (yle.fi/a/3-7029829: pubi oli
    "vuosikymmenet liki alkuperäisessä kuosissaan", valaistus vuodelta 1968), koska 90-luvun sisäkuvia ei löytynyt:
    ruskeaksi petsattu sahapintainen pystylauta, järeät neliskanttiset puupylväät, kulunut harmaanruskea lankkulattia,
    pienet lyijypuitteiset vinoruutuikkunat seinillä, seinäpenkin tummat selkänojalistat, liitutaulu pylväässä ja isot
    ikkunat Linnankadulle. Lasikaapissa seisoo Pitkä Taneli itse: Daniel Cajanuksen (1704–1749) luonnollisen kokoinen
    näköisnukke (Yle 2015: siirrettiin silloin Valjukseen, joten 90-luvulla se oli Tanelissa); E kaapilla kertoo kuka.
    Takaseinällä kultainen antiikvakyltti "Pitkä Taneli · jo vuodesta 1968" (Yle 2019 ikkunateksti, yle.fi/a/3-10969646),
    karhunpää (karhuaihe ulkokyltistä, arvio) ja juliste "Elävää musiikkia & karaoke" (paikka oli Ylen mukaan
    livemusiikin ja karaoken tyyssija). Tiskiltä tuoppi, lonkero, kossu tai kaffet, ikkunapöydässä Kapteeni (Tanelin
    vakioasiakas avajaisista 1968 asti, entinen Kajaani Oy:n hinaajan kapteeni Oulujärveltä; Ylen jutun kanta-asiakas,
    joka söi avajaisissa nakkeja Simo Salmisen kanssa, on hänen esikuvansa), paperitehtaan porukka (Tero haastaa
    kädenvääntöön, häviäjä tarjoaa kierroksen; yhtiön viiri, ks. "Paperitehtaan nimenvaihto"), illan pubivisa (kolme
    kysymystä Kajaanista ja Kainuusta, kaikki oikein: visajuoma talon piikkiin) ja takasalissa karaoke "Joen valot".
    Sammuminen Tanelissa vie Valjukseen kuten kadulla. Puhe on kainuulaista. Arviot: pohjapiirros, tiskin paikka,
    takasali (oliko karaoke samassa salissa, ei selvinnyt), karhunpää, valaisinten muoto ja värit tarkemmin (V-163).
    Kapteenin Kulma (Kirkkokadun ja Kauppakadun kulma) poistettiin 2026-12-05: sitä ei ollut oikeasti, ja sen sisältö
    siirtyi tänne; kulmatalo on tavallinen talo. Tallennusten tunnisteet `raahe` (ensikerrat, tehtävä) ja Hanhikiven
    `kapteeni` säilyvät ennallaan.
  - **Baarit ja kauppa 1999** (`kajaani.gd KAJ_PAIKAT`, `main.gd KAJ_TISKIT`): baarin ovella E vie sisään
    (`kajaani_baari_interior.gd`, tila `in_kbaari`, taskut `KBAARI_POS`), ja tiskillä E avaa valikon. K-marketissa E
    avaa kassan valikon ovelta. Aukioloajat, hinnat, sisustus ja kylttien asu ovat arvioita (kuvia sisältä ei löytynyt).
    Sulkemisaikaan baarimikko antaa valomerkin ja saattaa ulos; sammuminen baarissa vie Valjukseen kuten kadulla.
    - Musiikki (`baarimusiikki.gd`): Dominossa ja Marilynissä disko (Seppo on kova mies, Kajaanin kaduilla ja pelin
      ysäribiisit), Titty Twisterissä Seppo on kova mies ja Kajaanin kaduilla vuorotellen (hiljenee kabinetin ajaksi) ja
      Kympin paikassa ja Asemanbaarissa iskelmä. Dominon jukeboksi ja Marilynin DJ vaihtavat biisin. Kaikki viisi baaria (myös Pitkä
      Taneli) ovat merkkeinä Kajaanin paperikartalla (M): viinilasi = baari, peilipallo = yökerho.
    - Domino, Kauppakatu 30:n kellari (kyltin alla ovi portaisiin): yökerho, jossa soi disko, kalja on halpaa (tuoppi
      1,70 mk) ja Kainuun prikaatin varusmiehet käyvät (käyttäjän muisti); lisäksi lonkero ja kossu. Pieni tanssilattia ja
      peilipallo, varusmiehiä pöydässä ja tanssimassa. Suomi24:n
      keskusteluissa Domino on "90-luvun lopulta", halpa ja rähjäinen, ja se lopetti vuoden 2000 lopussa, joten se oli
      auki vuonna 1999. Auki 12–02. Sisällä matala kellari: ruutumatto, lätäköitä ja lasinsiruja, tiiliseinä ja putket,
      välkkyvä loisteputki, jukeboksi (E: seuraava biisi), pajatso (E: sama peli kuin Siitarissa, vahtina baarimikko) ja vessa "EPÄKUNNOSSA".
    - Marilyn, Kauppakatu 21:n yläkerta (Suomi24 2009: "Vanha-Välskäri (nyk. Rosson yläpuolella), myöh Marilyn";
      Vanha Välskäri oli osoitteessa Kauppakatu 21 jo 1968, Ravintolamuseon menu). Yksi kirjoittaja muistaa käynnin
      90-luvun lopulta. Auki 18–03, drinkkejä. Kyltti on baarikerroksen nauhaikkunoissa, ja ovi on katutasossa. Sisällä
      tanssiravintola: valaistu tanssilattia ja peilipallo (E: tanssi, stressi alas, 15 min), DJ-koppi (E: toive),
      punaiset samettisohvat, narikka ja tyylitelty Marilyn-juliste.
    - Kympin paikka, kaupungin laidalla Hoikankadun eteläpäässä (Lehtikankaan suunta). Käyttäjän muistin mukaan paikka ei
      ollut keskustassa Marilynin vieressä (Suomi24:n "Maakunnan baari ... nykyisin Kympin paikka" tarkoittanee eri
      paikkaa). Talo on arvaus. Tuoppi maksoi 12 mk (käyttäjän muisti), pelin
      hintatasossa 2,00 mk: kassa, liitutaulu ja repliikit sanovat saman ("Kympillä saa viis tuoppia. Siitä se nimi."), ja baarissa soi iskelmä. Auki 10–02. Sisällä lankkulattia, puupaneeli, liitutaulun hinnat, telkkarissa ravit (E) ja pajatso.
    - Asemanbaari, Kajaanin rautatieasema (rakennus 1904, Gustaf Nyström, jugend): baari ja odotusnurkka samassa salissa. Sisään pääsee
      kadulta ja laiturilta (E), ja ulos lähdetään siitä ovesta, jolle kävellään. Kahvi 1,20 mk ja munkki virkistävät kuten
      linja-autoaseman kioskilla, lisäksi lihapiirakka ja tuoppi. Auki 6–01. Sisällä ruutulaatta, vihreä lautapaneeli, kaakeliuuni,
      korkeat ikkunat, rimapenkki aikataulujen alla (E: seuraavat junat Vaalaan ja Ouluun), karaokenurkka kuvaputkella ja junan
      odottajia laukkuineen. Sunnuntai-iltana Tiinan reppu roikkuu tuolin selässä (Asemalaiturin hyvästit, #56). Sisäkuvaa ei löytynyt:
      sisustus, väki, hinnat ja aukiolo ovat keksittyjä (V-902).
    - Titty Twister, Hoikankatu (yrityshakemisto: Hoikankatu 35, Lehtikangas, "eroottinen ravintola" ma–su 18–02;
      Suomi24 2007–2023: "strippi baari lehtikankaalla", lopetti 2010-luvulla). Pelissä oikeassa talossa: Hoikankatu 35
      (OSM way 825143728) Hoikankadun ja Lehtikankaantien kulmassa, matala tasakattoinen talo, joka näkyy ilmakuvissa
      1974, 1987 ja 2001; ovi ja kyltti Hoikankadun puolella. Avausvuosi ei selvinnyt
      (arvaus: auki 1999). Sisällä punaiset valot, peilit, portsari ja lava, jolla strippari (oma veistetty vartalo:
      isot lähekkäiset rinnat, kapea vyötärö, hoikat lanteet, pitkät sääret, täyteläiset huulet; kiiltävät mustat kolmiobikinit,
      sandaalit ja kultaiset korvarenkaat) tanssii tangon vieressä **käärmetanssia** (`kaarmetanssi.gd`, `pyyttoni.gd`): 2,35-metrinen albiinotiikeripyton Make (kermanvalkoinen,
      voinkeltaiset laikut, punaiset silmät) kiertyy hännällään vasempaan kyynärvarteen, makaa harteilla niskan takana
      ja nousee oikean käden edestä katsomaan yleisöä; kieli lipoo. Tanssija tanssii koko vartalolla biisin tahdissa
      (puolitahtiin, `tanssikeho.gd`, `tanssiliikkeet.gd`, [tanssi.md](tanssi.md)): lantion keinunta ja kahdeksikko,
      kehoaalto, käärmeen esittely askel yleisöä kohti, kääntö selin ja katse olan yli, lasku kyykkyyn ja nousu pakarat
      edellä ja hiusheitto; välillä hän tarttuu oikealla kädellä tankoon ja kävelee kierroksen sen ympäri. Käsivarret
      sivuilla käärme kyynärvarsilla tai vasen käsi pään yllä ja käärmeen pää kasvojen edessä. Esitys kestää 2 min:
      minuutin kohdalla käärmeen kierteet liukuvat olkavarsille, tanssija avaa yläosan solmun selän takana, pyörittää
      yläosaa käsi ylhäällä pään korkeudella ja heittää sen lavan reunalle yleisöä kohti (yleisö huutaa: "Wuuu!", "Heitä mulle!"). Alla on
      kultaiset paljettinännilaput, joiden helmistä roikkuvat tupsut; tupsuliikkeessä hartiat ja rinta shimmyävät ja
      lantio kiertää, ja tupsut pyörivät propelleina vuorotellen vastakkaisiin suuntiin ja samaan suuntaan ("Kato,
      propellit!"). Tupsut ovat esityksen loppuosan kohokohta: tupsuttelu vuorottelee tanssiliikkeiden kanssa (myös kädet
      ylhäällä ja eteen nojaten). Esityksen alkaessa yläosa on taas päällä (`tupsut.gd`, `bikini_rekvisiitta.gd`, docs/tupsut.md).
      **Maken kuristus** (`main.gd _kuristus_*`, `maken_kuristus.gd`, `kuristus_game.gd`): klo 22.00–00.30 Make alkaa kesken
      tanssin kuristaa tanssijaa, kerran päivässä. Ensimmäisellä käynnillä tapahtuma on varma 45–90 sekunnin kuluttua,
      sen jälkeen 30 %:n todennäköisyydellä 1–3 minuutin kuluttua; tiskillä, tankotanssissa ja muissa peleissä aika ei
      kulu. Noin 12 s ennen baarimikko sanoo "Make on ollu levoton. Kana jäi tältä kuulta syömättä.", ja käärmeen pää
      kääntyy tanssijaan. Sitten Make luikertelee kierteelle kaulan ympäri, valot sykkivät punaisina, yleisö huutaa ja
      portsari Rami on tupakalla. Pelaajalla on 20 s aikaa hypätä lavalle (E lavan edessä);
      aika ei kulu tiskikeskustelun eikä pajatson aikana.
      Pelastus: (1) *tartu* – Maken pää huojuu ja syöksyy; E tai hiiri, kun pää pysähtyy (vihreä rengas), muuten Make
      nuolaisee naamaan; (2) *kierrä* – A ja D vuorotellen avaavat kierrettä kolme segmenttiä, ja Maken puristuksen aikana
      odotetaan (veto puristuksessa kiristää, sama käsi kahdesti lipsuu, kolme lipsua: Make riuhtaisee päänsä irti).
      Tanssijan happi kuluu; jos se loppuu, pelaaja luovuttaa (F) tai ei tule lavalle, Rami ryntää tupakalta savuke
      suussa ja hoitaa asian ("Make. Taas."). Tanssija selviää aina.
      Palkinnot ensimmäisestä pelastuksesta: satanen talolta, juomarahat (8–20 mk hapen mukaan), maine +6, mielihyvä +5 ja Titty
      Twisterin **kanta-asiakaskortti** (repussa; juomat −30 % tiskillä pysyvästi) ja legendaarinen hetki "Maken
      kesyttäjä". Myöhemmistä juomarahat ja maine +2. Loppuillan tanssija tanssii ilman käärmettä, seuraavana päivänä
      Make on taas harteilla.
      Jos Make alkaa kuristaa kesken esityksen, riisuminen keskeytyy: päällä oleva yläosa jää päälle ja kädessä oleva
      heitetään lavalle; seuraavana päivänä esitys alkaa alusta yläosa päällä.
      **Kabinetti** (`kabinetti.gd`, `kabinetti_show.gd`): onnistuneen pelastuksen jälkeen tanssija sanoo "Kiitos… tuu
      kabinettiin, niin kiitän kunnolla.", ja salin perän punaisen samettiverhon edessä E aloittaa yksityisesityksen
      (samana iltana, kerran päivässä; `_kabinetti_day` tallentuu). Kabinetissa on punainen samettinen nojatuoli, tupsulamppu ja matto.
      Välikohtaus yhdeksässä vaiheessa (F ohittaa suoraan valintaan): (1) verho aukeaa ja Tiffany kävelee tuolin eteen
      ("Make kiittää. Ja minä myös."), (2) tanssi tanssikeholla (kädet liukuvat vartaloa pitkin hiuksiin, keinunta kädet hiuksissa, kahdeksikko kädet liukuen
      vartaloa pitkin, hiusheitto, kehoaalto kädet reisillä; [tanssi.md](tanssi.md)), (3) kierros tuolin ympäri käsi selkänojalla,
      (4) kumarrus kämmenet käsinojilla, (5) yläosan riisuminen kuten lavalla (laput jäävät), (6) yläosa pyörii kädessä ja
      lentää pelaajan päähän ("Sopii sulle."), (7) tupsujen pyöritys pelaajan edessä kädet lanteilla: ensin propellit
      vastakkaisiin suuntiin, sitten samaan suuntaan lantion kiertäessä ympyrää (kuten lavalla, `tupsut.gd`),
      (8) poskisuukko, kun lamppu himmenee ja musiikki hiljenee, (9) valinta:
      E **jää vielä hetkeksi** (lamppu sammuu, verho sulkeutuu VARATTU-kyltin kera, "...ja sitten verho vedettiin kiinni.",
      kello +60 min, mielihyvä +8, stressi helpottaa, Rami ovella: "Aika loppu, Romeo. Ja paita on nurinpäin." ja
      legendaarinen hetki "Titty Twisterin kabinetti") tai F tai 10 s odotus **kiitä ja lähde** ("Tule toistekin. Make
      muistaa sut.", kello +30 min). Toisella kerralla alku hyppää tuolin kierrokseen. Yläosan lähdettyä tanssija näkyy
      edestä nännilappuineen; sisältövahti varmistaa joka ruudulla, että alaosa on päällä ja laput näkyvät aina, kun
      yläosa on pois (muuten yläosa palaa). Taustalla `slow_stride.ogg`. Kävelyissä (sisääntulo ja kierros) tanssijalla
      on oma liiketyylinsä `viehkea`: lantio keinuu, jalat kulkevat lähes samaa viivaa ja hartiat tekevät vastaliikkeen
      (`liiketyyli.gd`, [liiketyyli.md](liiketyyli.md)). Sama tyyli on täydellä painolla myös Sinikalla, Helenalla,
      Mintulla ja Katjalla aina, kun he kävelevät tai seisovat (Siitari, asemalaituri, Uiton laituri, kolmiomittauksen
      ovet, sytkärin kuvat); istuessa, tanssissa ja mopon kyydissä se on poissa.
      Lavan edessä E: amatööri-illan **tankotanssi** (`tanko_game.gd`, arki-iltoina ma–pe kerran illassa, 20 min; viikonloppuna baarimikko
      kieltää: "Amatööri-ilta on arkena." ja sisääntulon viesti kertoo, onko tänään amatööri-ilta): pelaaja tarttuu tankoon
      (käsien IK) ja tekee kuusi liikettä (kävely, keinahdus, tuulimylly, kiipeäminen, palomiehen liuku, kumarrus).
      Liike onnistuu, kun hyppy-näppäintä painaa rytmipalkin vihreällä; humala heiluttaa merkkiä. Yleisö heittää
      markan seteleitä lavalle (juomarahat markkoina). Kolme ohilyöntiä: ote pettää ja putoat. Läpi mennyt show nostaa
      mainetta ja moraalia. Amatööri on kömpelö: kävellessä vapaa käsi pyörittää välillä lassoa pään yllä. Ensimmäinen
      ohilyönti kolmannesta liikkeestä alkaen muuttuu **vahinkotempuksi**: ote lipsahtaa, kädet huitovat, jalat kiertävät
      kärrynpyöränä yli ja reidet nappaavat tangon: ylösalainen risti ilman käsiä, joka pyörii hidastuen. Sitten
      kärrynpyörä alas ja kädet V:hen ("Vaalan poika kumartaa kuin olisi treenannut tätä vuosia."). Juomarahat +6,5 mk,
      ja liike lasketaan onnistuneeksi ([tanssi.md](tanssi.md)).
      **Esiintymisasu** (`amatoori_asu.gd`): lavalle lähtiessä baarimikko sanoo "Esiintymisasu tulee talon puolesta."
      ja ojentaa kassin. Esityksen hahmolla on avoin musta kiiltonahkaliivi paljaan rinnan päällä (painonapit, sivu- ja
      olkasaumat, tikkaus, kapeat olkakappaleet), mustat kiiltonahkaiset munakuppistringit (muotoiltu pussi, kapea kiila
      haaran alla, ohut vyönauha ja nauha pakaroiden välissä, kromirenkaat pussin kulmissa; pakarat paljaat),
      mustanahkainen koppalakki (Muir-malli: kiiltävä lakkalippa, kromiketju ja putkireunat) ja pilottilasit tummin
      linssein. Kädet ja jalat paljaat, ja jalat paljaat myös jalkapohjista: tangossa ote otetaan jalkapohjilla ja
      säärillä, ja pelin ainoa kenkämalli on nauhakenkä, joka ei sovi asuun. Sukuelimet on piilotettu (pussi on oma
      kupunsa). Asu on vain esityksen hahmolla: `Looks.player()`, pelaajan omat vaatteet ja tallennus eivät muutu, ja
      esityksen jälkeen kävelijä on omissa vaatteissaan. Liivi ja stringi tehdään hahmon omasta ihoverkosta (sama
      luupainotus, joka tasoitetaan asun reunojen ympäriltä), ja asun alla ja stringin nauhojen vieressä oleva iho
      painetaan hieman sisään, ettei se nouse nahan läpi. Asun rakennus vie noin 1 s esityksen alussa (välimuisti
      hahmotyypin mukaan). Tankoasennot on sovitettu asuun: kahden käden liikkeissä kädet ovat tangossa leuan
      korkeudella ja kyynärpäät sivuilla (olkavarsi ei kulje rinnan yli eikä peitä liivin olkakappaletta), ilmassa polvet
      ovat ulos tangon ympäri (sammakko-ote), ja ilmaliikkeiden ylävartalo on pystyssä (Idle), ettei pää painu käsiin.
      Avoimet: V-347, V-348 ja V-360.
    - K-market, Kauppakatu 10: ilmakuvissa 1987 ja 2001 paikalla on matala, laaja myymälä parkkeineen, ja nyt siinä on
      K-Citymarket. Ketjun nimi vuonna 1999 ei selvinnyt, joten K-market on arvaus. Kassalta saa kuutosen (sama hinta
      kuin Vaalassa), grillimakkaran, korvapuustin ja lihapiirakan. Auki 8–21.
    - Otto (pankkiautomaatti) K-marketin seinällä oven vieressä. Siinä on sama 20 mk:n päiväraja ja laman oikut kuin
      Vaalan automaateissa (`main.gd _atm_use`). Paikka on arvio.
  - Pois, koska paikka tai 90-luvun toiminta ei ole varma: Monttu/Harlekiini ja Black Horse ("Centrum", Kauppakatu 24–28?), Brahen tupa, Puubaari, Kruunun Grilli, Hesburger
    (avausvuosi), Sokos (90-luvun paikka), linja-autoaseman Gulf-huoltoasema (mainitaan kaavaselostuksessa, paikka
    tontilla ei selvinnyt), Meijerin baari
    (purettu noin 1989–90).
  - Lähteet: Commons (Kospo75 1989, Anttila 2008 ja 2014, Seurahuone 2021, Raatihuoneentori 2014), Yle (Vintage
    Kajaani, Anttila 2016, Hupari 2014 ja 2019, linja-autoaseman purku 2018), Kaleva, fi.wikipedia (Heps, Kainuun Kansanpirtti,
    hotelliluettelo), Kajaanin elokuvakerhon historiikki, RKY, Kajaanin kulttuuriympäristöselvitys 2017, suomi24,
    Kajaanin kaupungin kaavaselostus Sammonkaari 2020, Rakennettu hyvinvointi -sivusto (Suomalaiset linja-autoasemat:
    Tiihosen asemat), YouTube "Kajaanin linja-autoasema 2018" (ilmakuva), Foursquare ja Fonecta (osoite Sammonkatu 14).
- **Esittelyvideo:** `--scene=kajaani_esittely` Movie Makerilla (`--fixed-fps 30 --write-movie <kansio>/kajaani.avi`):
  pelkkä kamera-ajo ilman selitystekstejä: junamatka, asema, kaupunki ilmasta, joki, Kauppakatu, tori, patsaat, kirkko,
  legendaariset paikat, kävely ja kartta sekä Pitkä Taneli. Kuva jokaisen kamera-ajon puolivälistä (`kuva_NN.png`),
  ilmakuvissa ei usvaa, legendakamerat siirretään irti seinistä.
- **Getaway-video:** `GODOT_AIKARAJA=5400 tools/testit/aja.sh --video scene kajaani_getaway` ja
  `python3 tools/video/vhs.py <ajokansio>/kajaani_getaway.avi kajaani_getaway.mp4` (`tools/testit/kajaani_getaway.gd`):
  yksi yhtäjaksoinen kypäräkamera-ajo viritetyllä mopolla (`boost` 1,35, n. 80 km/h, mutkissa hidastus) kaikkien hienojen
  rakennusten ohi (39 kohdetta asemilta, kirkoilta ja kirjastolta linnaan ja Karolineburgiin, patsaat eivät). Järjestys
  katuverkon etäisyyksillä (lähin naapuri ja 2-opt, n. 9,8 km), reitin U-käännöspiikit poistetaan. Jälkikäsittely 90-luvun
  videokameran ilmeeseen: 4:3, 640 × 480, värivuoto, kohina, vinjetti, head switching -kaista, REC ja päivämäärä
  "14. 6.1996" ja kellonaika. `--ga=reitti` tulostaa reitin ilman videota, `--ga=testi` (GA_TESTI s) koeajo,
  `--ga=kuiva` nopea tarkistus ilman kuvaa (`--headless --kiintea`: jumit, talon sisällä, pyöriminen, hidastusten syyt).
  `--ga-alku=<m>` ja `--ga-loppu=<m>` ajavat vain osan reitistä (matka alusta; jumin rivi kertoo sen). Reitti väistää
  kadulle ulottuvat esteet, esim. Pitkän Tanelin terassin (`_clear_obstacles`).
  Lyhyt versio `--ga=lyhyt` (n. 1:40): asemalta keskustaan, pillurallikierrosta 0,6 ja Linnansillan yli pohjoiseen.
  Nimiruutu: `--ga=tausta` kuvaa ilmakuvat ilta-auringossa, `python3 tools/video/nimiruutu.py <tausta.png> nimi.mp4`
  (KAJAANI / NORMIPÄIVÄ ESITTÄÄ / GETAWAY '96, 4 s) ja `vhs.py ... --nimi nimi.mp4 --leikkaa 2.6` (kova leikkaus
  nimiruudusta suoraan kypäräkameraan; ajon alussa on pelikamera ja häivytys). Videoajo ohittaa mopon ajoaluesäännön
  (sijainen `vaala`), reitin esteet siirretään sivuun ja umpikujapistot kutistetaan (pisto jää vain yli 100 m
  kaukaiselle kohteelle, U-käännös 10 m ennen kärkeä).
- **Mopokierros (video):** `GODOT_AIKARAJA=3600 tools/testit/aja.sh --video scene kajaani_mopovideo`
  (`tools/testit/kajaani_mopovideo.gd`, n. 6 min): Paapelin mopo ajaa autopilotilla asemalta katuverkkoa ja pysähtyy
  panostettujen paikkojen kohdalle (linja-autoasema, molemmat kirkot, tori, teatteri, patsaat, Koivukoski, Seurahuone ja
  leipomo, Kauppakatu 17, Raatihuone, Pitkä Taneli, linna ja Ämmäkoski, kirjasto, Karolineburg). Pysähdyksessä
  kamera kiertää paikan, osalla väleistä ohiajokamera kadun varressa; alakulmassa vain paikan nimi. Pitkillä väleillä mopo
  siirretään leikkauksen aikana lähemmäs (ajoa enintään 130 m), autopilotti väistää esteitä säteillä, eikä osuma kaada
  kuskia. `--mv=tarkista`: katuvalot ajoradalla (vika) ja piippukattojen kuvat katon tasalta; `--mv=paikat`: paikkaluettelo.
- **Kohteet (E):** Pitkä Taneli (Linnankadun puolen ovi terassin aukossa; kävellen sisään ja ulos kadulle,
  sama pubi kuin taksireissulla, auki klo 11–2, ks. "Pitkä Taneli sisältä"), Kajaanin linnan rauniot (laserkeilauksen
  2011 ja 2016 ja Commons-kuvien 1985–2021 mukaan: kaksi pyöreää tykkitornia, itätorni 11 m ja 7 m, länsitorni 12 m
  ja 5,5 m, rikkonainen yläreuna, oviaukot vaalein kivipalkein, ampuma- ja ikkuna-aukot; 3–6 m paksut muurit, sisällä
  poikkimuurit kellarihuoneiksi ja holvikaaret, turve muurien päällä; harmaa ja punertava sekaladottu graniitti
  (`shaders/linna_kivi.gdshader`); saaren ympäri hakatun graniitin laiturimuuri ja sillan alla mukulakivipiha;
  mustat putkikaiteet ja valkoinen lipputanko kuten 1985 kuvassa; kyltti sillalla, portaat sillan länsireunalta
  saaren nurmelle ja etelämuurin ovista sisään), Kajaanin kirkko
  (Ahrenberg 1896, päätytornillinen kolmilaivainen puinen pitkäkirkko; fi.wikipedia, Commons-kuvat 1975, 1994 ja
  nykyinen, Visit Kajaanin kuvat 2022 ja trip.comin matkailijakuvat: valkoinen laudoitus, lohenpunertavan ruskeat
  pilarit ja listat, korkea keskilaiva jyrkin tumman ruskeanharmain katoin ja harjakaiteella, pulpettikattoiset
  sivulaivat, joiden jokaisessa ikkunavälissä kaksi ikkunariviä ja iso pääty ristillä, pilarien päissä koristepiikit ja
  vinot tukipilarit, tuuliluudissa koristehampaat ja päätyjen huipuilla ristit; tornipäädyssä kaarivyö, kolmiosainen
  suippokaari-ikkuna ja kolme ovea jyrkin portaalipäädyin, toisessa kulmassa kulmatorni tummalla suippokatolla;
  alttaripäädyssä kolmiosainen suippokaari-ikkuna, ruutukoristeet ja matala sakaristo aumakatoin, pienin päädyin ja
  portain; torni pääovilta katsoen vasemmassa kulmassa (toria kohti), hoikka ja noin 1,8 kertaa harjan korkuinen:
  runko ruusuikkunoin ja suippokaariryhmin, kellokerros säleaukoin ja kulmapiikein, neljä koristepäätyä räystäsylityksin,
  avoin kellolyhty levenevin katoin, lyhyt suippo ja rengasristi; ei kattoratsastajaa eikä tornikelloa nykykuvissa), Raatihuone (Engel 1831; Commons
  1890-luku ja 2009–2022, korkeudet laserista 2011, 2016 ja 2020: okrankeltainen vaakalaudoitettu puutalo, tumma
  saumapeltinen aumakatto räystäs 6 m ja harja 8,3 m; torin puolella ei ovea vaan viisi ikkunaa, keskiosassa neljä
  valkoista pilasteria, frontoni lunette-ikkunoineen, friisissä pystykonsolit ja pieni kello; päädyissä kolme ikkunaa ja
  friisi-ikkunat; harjalla kahdeksankulmainen keltainen kellotorni, numerot ja viisarit maalattu laudalle, välitahkoilla
  ikkunat, tumma kellokupoli, valkoinen avoin lyhty, suippo, pallo ja tähtiviiri; ovi kuvaamattomalla takasivulla on
  arvio) ja asema. Patsaat 90-luvun paikoillaan: Pietari Brahe (1954), Eino Leino (1980) ja Elias
  Lönnrot (1942). Kyltit: Seurahuone, Kaupungintalo, Kainuun museo, kaupunginkirjasto (ja Kino Kalevala),
  kaupunginteatteri, Hotelli Kajanus, Kino Sisu.
- **Ortodoksinen Kristuksen kirkastumisen kirkko** (Kirkkokatu 17, 1958; `_build_orthodox`, Commons-kuvat 2011, 2016
  ja 2021): punatiilinen sali, matala punainen konesaumattu peltikupoli ja kahdeksankulmainen lasilyhty kultaisine
  ortodoksisine risteineen; edessä matala harjakattoinen eteinen, jonka keskellä valkoinen rapattu kenttä isoine
  ikkunoineen, Kirkastumisen ikonimosaiikki, tumma lippakatos ja puuovet, päädyn räystään alla valkoinen porrastettu
  nauha; kyljissä kolmen kapean ikkunan ryhmät valkoisessa porrastetussa kehyksessä, takana alttariosa ja apsis;
  oikeassa takakulmassa sakaristosiipi ja kellotorni (säleiset kelloaukot, vihreä kuparikatto ja musta neulasuippo
  ristillä). Massat ja korkeudet MML:n laserkeilauksesta 2011 ja 2016: kupoli 11,2 m, lyhty 13,5 m ja suippo noin 24 m;
  kirkko on laserin paikalla 3 m luoteeseen OSM-pohjasta, ja torni ja sakaristo puuttuvat OSM:stä. Evakkokivi pihalla.
- **Kauppakatu ja keskustan liiketalot (1989 kuvat, Wikimedia Commons):** Kauppakatu on ajokatu myös Raatihuoneentorin
  kohdalla, ja Raatihuoneentori on asfalttinen pysäköintikenttä autoineen: kävelyalue (noppakivi, suihkulähde, lava)
  tehtiin 1998–2000 (Raatihuoneen torin yleissuunnitelma 1997, keskustan yleissuunnitelma 2011, ortokuva 1987), joten
  peli on 1990–97 asussa. Kauppakadun osuus Kirkkokadulta Koivukoskenkadulle muuttui kävelypainotteiseksi 2015. Liiketalojen kadunpuolella näyteikkunat ja markiisit (musta, punavalkoinen raita, vihreä, sininen).
  Liikkeiden kyltit vain varmistettuihin taloihin (ks. legendaariset paikat). 1989 kuvien talot Kauppakadun
  lounaispuolella kaakosta luoteeseen (talojen järjestys kuvista, jakopaikat ja korkeudet laserista 2011–2020):
  Lönnrotinkadun kulmassa 2-kerroksinen City Bingo (`Yhdyspankki_Kajaani_1989.jpg`: yläkerta ruskeaa lasia
  betoniruudukossa ja räystäslaatta; katutasossa pankin vierestä lukien parturin ovi parturitolppien välissä, näyteikkuna
  PAPILLA, bingon lasiovi keltaisessa kehyksessä kelta-sinisen nauhan alla, keltainen BINGO-pystykyltti oven oikealla
  puolella ja sininen CITY BINGO -ulokekyltti oven yllä; kuva rajautuu bingon oveen, siitä kulmaan arvio), sitten Suomen
  Yhdyspankki (katutaso ja 4 lasikerrosta, YHDYSPANKKI-pystykyltti ja otsakirjaimet, kultainen SYP valkoisella
  päätyseinällä Bingon katon yllä), hotelli Valjus Koivukoskenkadulle asti; Koivukoskenkadun toisella puolella Texmanin
  ruskea tiilitalo aumakatolla (TEXMAN-pystykyltti, sinivalkoiset markiisit), 2-kerroksinen Wuoren kirjakauppa,
  kapea kerma osa (PEKKA PIETARIN TORI, vihreä markiisi), keltainen 2-kerroksinen Suutari-talo (VAPO, Matto-Pekka,
  kioski-grilli, Suutari-Esko, SUUTARI) ja valkoinen 4-kerroksinen nauhaikkunatalo (INSTRUMENTARIUM). Säästömarketin
  paikka ei selvinnyt. Pois: STS-pankin kattokuutio (pankki liitettiin KOP:hen 90-luvun alussa), parturitolpat ja
  Wuoren "Hot' spot". Katuvalot ovat 70–80-luvun puomivalaisimia.  Linnansilta (Commons 1985, 2004,
  2010, 2013 ja 2021, korkeudet laserista): koko sillan levyiset vaalean punertavat graniittipilarit puoliympyräpäin
  ja betonipalkein (kaksi joessa saaren kummallakin puolella ja kaksi tukiseinää saarella), ohut kansi teräspalkein,
  jalkakäytävät molemmin puolin, betoninen reunapalkki, betonipylväät 3,5 m välein ja siniset teräspinnakaiteet
  (2004 ja 2010; jo 1985 kuvassa pinnakaide, joten aiempi "umpinainen betonikaide, 1991 kuva" hylättiin) ja korkeat
  valopylväät; linnasaaren kävelysilta (2000-luku) puuttuu.
  Paperitehdas on Tihisenniemellä vuoden 2000 ilmakuvan mukaan (Lentokuva Vallas 28.7.2000, Museovirasto
  KY157:498.7-9): yksi korkea vaalea betonipiippu ja tumma voimalaitos, valkoiset paperikonehallit, punaruskea varasto,
  siilot ja höyryä katoilta. Se näkyy Tehdaskadun portilta ja joen yli (`kajaani.gd _build_mill`, `shaders/kaukana.gdshader`).
- **90-luvun tila:** leivonta (`tools/kartta/kajaani.py`, `DROP_BUILDINGS`) jättää pois Raatikeskuksen ja sen
  parkkihallin (2021), vesiliikuntakeskus Kaukaveden (2013) ja Prisman ja ABC:n (Veturitie, 2000-luku; vuosi
  varmistettava), sekä kaikki rakennukset, joiden OSM:n `start_date` on 2000 tai myöhemmin. Matkakeskus (2019) ei ole
  OSM:ssä erillisenä talona. Nykyisten liikkeiden nimiä ei näytetä. Paperitehdas (UPM, suljettiin 2008) on kartan
  länsipuolella Renforsin Rannassa. 2000-luvun muistomerkit (Porapoika 2004,
  Aurinkokello 2001, Savolainen ja Renfors 2007) puuttuvat.
- **90-luvun pohjat ja purkuperusteet (2026):** syy on kirjattu kunkin talon kohdalle `DROP_BUILDINGS`iin.
  - Vuosi lähteestä: BioRex, Kauppakatu 38 (avattu 2004, fi.wikipedia; kulttuuriympäristöselvitys 2017 H8; ilmakuvassa
    2001 paikalla pysäköinti), Kaukametsän musiikkiopisto (1998, selvitys H5: peli on 1990–97), Kajaanin paloasema
    ja kaupungin varikko Vimpelinlaaksossa (rakennettu 2023–24, Yle 2023) ja uusi keskussairaala (2021).
  - Laserista: talot, joita MML:n laserkeilauksessa 2011 ei ole mutta 2020 on (Pohjolankatu 37:n 6-kerroksinen,
    ilmakuvissa 1987 ja 2001 parkki; Ilmarintie 2a ja 4, Suksikatu 1, Jauhokalliontien ja Kauppakatu 23–25:n
    pihan talot) tai joita 2020 aineistossa ei ole lainkaan (McDonald's ja muut Kasarminkadun, Ainonkadun,
    Savonkadun, Kivitien ja Sotkamontien uudet talot). Raatihuoneentorin länsilaidan 7-kerroksinen asuintalo on
    2020-luvulta: sen paikalla ollut matala liiketalo (laser 2011–2020 4,5 m) on palautettu (`-369`).
  - Puretut ja palautetut: Wuoren ja Kauppakatu 26:n välinen keltainen 2-kerroksinen Suutari-talo (`-26`, kapea
    kerma osa `-126`) seisoi 1989 kuvissa ja ilmakuvassa 1987 nykyisen piha-ajon kohdalla (2001 pysäköinnin ajoaukko,
    laser 2011–2020 tyhjä): pohja naapurien päätyseinistä ja 1987 katon syvyydestä (15,5 m), räystäs 7,5 m kuvasta.
    Aukon pikkurakennus, piha-ajo ja polku pois.
  - Jaetut OSM-pohjat (`SPLITS`, korkeudet laserista 2011): Valjuksen pohja hotelliksi, Yhdyspankiksi (`-201`, 14 m),
    City Bingoksi (`-202`, 8 m) ja Lönnrotinkadun siiveksi (`-203`, 12 m); Kauppakatu 24:stä Texmanin kulmatalo
    (`-241`, aumakatto 9–11 m) ja Wuori (7–8 m, 2 kerrosta); Kauppakatu 26:sta 13 m:n Kauppakadun siipi (valkoinen
    nauhaikkunatalo, OSM-tunniste) ja matala Kirkkokadun siipi (`-261`, 4–7 m).
  - Puut: Kauppakadun ja Linnankadun kävelykadun puut Raatihuoneentorin kohdalla istutettiin 1998–2000 (2009 kuva:
    nuoret puut) ja Kauppakadun Lönnrotinkadulta Kirkkokadulle kävelypainotteiseksi 2015 (1989 kuvissa ei katupuita):
    niiden koko katutila on ilman puita. Pudotettujen talojen kattoja ei enää tulkita laserista puiksi (Prisman,
    Kaukaveden ja Raatikeskuksen katoilla oli noin 230 näennäistä puuta).
  - Tarkistamatta: Kauppakatu 38:n paikalla 1974 ja 1987 ilmakuvissa ollut talo (purettu ennen 2001, purkuvuosi ja
    korkeus eivät selvinneet, ei palautettu), vanhan keskussairaalan päärakennus (2020 laserissa, OSM:stä poistettu;
    kartan etelälaidalla, ei palautettu) ja sen viereiset 1987 jälkeen rakennetut osat ja Linnankatu 17:n pihatalo.
  - Ilmakuvavertailu 2026: talon pohjan alla kasvillisuus Kajaanin WMS:n ilmakuvassa 2001 ja katto 2021 kuvassa
    (luokittelu ja silmämääräinen tarkistus 1987, 2001 ja 2021 kuvista): 62 taloa pudotettu (`DROP_BUILDINGS`), mm. uusi
    keskussairaala (Sotkamontie 13, 2022), Kauppakatu 31, Osmonkatu 4:n kerrostalot, Lönnrotinkatu 1c, Vuorikatu 5 ja
    Ahtelantien, Uitontien, Karoliinantien, Metsäpellontien, Linnantaustien ja Hunajakujan 2000-luvun pientalot.
    Paperikartasta (`kartta.png`) niiden kohdat on maalattu maaston värillä.
- **Talojen vaihtelu:** talon tunnisteesta (sama talo aina samanlainen) ikkunan koko ja jako rakennustavan mukaan
  (elementtitalojen leveät ikkunat, rapattujen kapeat ja korkeat), puitteiden väri (valkoinen, 70-luvun ruskea, tumma),
  ovien väri, parvekkeet kerrostalojen pihan puolella (betonilaatta ja värillinen kaidelevy), loivat aumakatot keskustan
  vanhemmille 3–4-kerroksisille ja kuusi katon väriä (parvekkeita ja aumakattoja ei lähteiden mukaan mallinnetuille
  taloille, `BUILDING_LOOKS`). Ikkunat, ovet ja markiisit piirretään 120 m ruuduittain, jotta ne
  näkyvät myös keskustan ulkopuolella (yksi koko kaupungin multimesh katosi yli 220–450 m keskeltä).
- **Tarkistamatta:** aseman väritys 1990-luvulla (1978 ja 1983 kaksivärinen, 2006 alkaen kerma ja harmaansininen;
  mallissa 1978, 80–90-luvun kuvaa ei löytynyt) ja aseman länsipään matalan lisäosan rakennusvuosi, Prisman
  rakennusvuosi, linja-autoaseman 90-luvun asu (malli on vuoden 2018 kuvasta), Kauppakatu 30:n liiketalon julkisivu
  (vain laserin pohja ja korkeus sekä sävy). Talojen värit ovat arvioita (paitsi lähteistä tutkitut talot).
- **Kajaanin lyseo (1925):** OSM:n koulukorttelin pohja (1058190719) jaetaan leivonnassa (`SPLITS`): vanha lyseo on
  koillissiipi -191 aumakatolla ja tummalla peltikatolla (ilmakuvat 1974 ja 1987, Commons-kuva 2025), muut siivet
  tasakattoisia laajennuksia.
- **Kauppakatu 17 (Kuvakeskus Hynnisen kulmatalo, funkis, `_build_hynninen`):** valkoinen 4-kerroksinen tasakattoinen
  talo, Kauppakadun ja Kirkkokadun risteyksen kulma pyöristetty: 2. kerroksessa kulman kiertävä kaareva lasierkkeri ja sen
  yllä kaksi päällekkäistä kaarevaa umpikaideparveketta ja räystään kaareva otsa (käyttäjän kuva, Kajaani_Kauppakatu.jpg 2017).
- **Julkisivujen yksityiskohdat (`_build_details`, BUILDING_LOOKS-avaimet):** `sokkeli_col` (sokkelin väri, rinteessä
  seinän vierustan ylimmän kohdan mukaan), `raystas` (ulkoneva räystäs kattotuolien päineen), `kaaret` (alimpien
  kerrosten kaari-ikkunat), `pystynauhat` (nauhat ikkunasarakkeiden välissä) ja `liikekerros` (tumma kaista
  näyteikkunoiden ala- ja yläpuolella). Käytössä Commons-kuvien mukaan: Kauppakatu 9, Kauppakatu 15, Wanha Kerho ja
  seminaari; keskuskoulun ja pääkirjaston puitteet punaruskeat. Keskustan katujen varret (Kauppatori–Raatihuoneentori)
  ovat päällystettä ajoradan reunasta seiniin (`_pave_downtown`; katukuvat 2009–2017).
- **Rinnetalot (`_windows`, #124):** lattiataso on ylärinteen puolella, ja alarinteen paljaalle seinälle tulee kellaririvejä
  sen mukaan, paljonko maa laskee seinän alla. BUILDING_LOOKS-avain `kellari` antaa kellaririveille oman kerroskorkeuden
  (Kansanpirtti: ylärinteen itäpäädyssä yksi korkea salikerros, alarinteen länsipäädyssä 3 kerrosta, kellarit 2,9 m) ja
  `kellari_ikkuna` tekee kellaririvistä matalat sokkeli-ikkunat (korkeus kertoimena, yläreuna lattiatasossa; keskuskoulu:
  4 kerrosta ja sokkelin kellari-ikkunat, kuva 2020).
- **Padot ja Tervakanava (`_build_dams`, `_build_canal`; OSM waterway=dam ja canal):** Koivukosken pato (alue
  116914790) ja Ämmäkosken pato (116908395, 827706269) tekevät korkeusmallin vinosta vedenpinnasta pystysuoran portaan
  (`_fix_dam_water`: rinteen solut ylä- tai alatasoon padon akselin puolen mukaan, yläallas tyyni). Ulkoasu Koivukosken
  kuvista 2014 ja 2016: betoninen patoseinä, kolme juoksutusaukkoa teräsluukkuineen ja kuohuineen, valkoiset
  tasakattoiset luukkukopit ruskein ovin ja musta putkikaide harjalla; Ämmäkosken padosta ei löytynyt kuvaa, joten se on
  samaa tyyppiä. Tervakanava (116908396) Kalkkisillantien vieressä: graniittilohkoseinäinen kaivanto (matkailijakuva
  1976), puiset sulkuportit kääntöpuomeineen joen puoleisessa päässä ja sulun portaassa keskellä (alaosa alajuoksun
  tasossa), TERVAKANAVA-kyltti tien puolella. Kaivanto ei mahdu 4 m maastoruudukkoon: maa jää reunan tasoon, kaivantoon osuvat ruudut korvataan 0,5 m paikkaverkolla ilman seinien välistä aluetta, ja seinien päällä on näkymätön kaide (V-244). Ämmäkosken voimala (Onni Tarjanne 1917, `_build_amma_voimala`):
  massat MML:n laserista 2020 (halli 141,7 m, siivet 137,5 ja 134,3 m, tulokanavan kansi 130,7 m kaakkoisreunalla),
  suunnat ilmakuvista 1987 ja 2021 ja ulkoasu Commons-kuvista (2014–2021): hiekanvärinen rappaus, alajuoksun
  (koillis)puolella graniittijalusta, kapeat korkeat ja pyöreät ikkunat, hallin kaakkoisseinässä säleikkö, kannella
  mustat nostoportaalit ja maalla etelässä kytkinkentän masto; Ämmäkosken padolla mustat nostoportaalit (kuvien
  2000-luvun logo jätetty pois, peli on 90-luvulla).
- **Suojatiet ja liikennevalot (`_build_crossings`, `_build_signals`):** keskustan risteyksiin (Kauppakatu ×
  Kirkkokatu, Koivukoskenkatu, Lönnrotinkatu, Linnankatu ja Pohjolankatu, Kirkkokatu × Pohjolankatu) valkoiset
  suojatieraidat jokaiselle haaralle ja siniset suojatiemerkit kummallekin reunalle (katukuvat 2009–2021). Anttilan
  kulmassa (Kauppakatu × Lönnrotinkatu, 2008 ja 2014) keltamustat opastinpylväät ja ulokepuomi; valot vaihtuvat 52 s
  jaksossa. Risteysten paikat lasketaan katujen leikkauksista.
- **Katukalusteet (`_build_street_props`, kyltit `FACADE_SIGNS`):** mustat roska-astiat joka toisessa keskustan
  valopylväässä, A-mainostelineet Kauppakadulla liikkeiden edessä (aiheet 90-luvun mukaan keksittyjä), pyöreät
  julistepylväät Kauppatorin ja Raatihuoneentorin laidalla (kaupungintalo 1961; malli Oulun pylvään mukaan,
  `julistepylvas.gd`), parturitolpat City Bingon talon
  ovella ja pyöreät ulokekyltit (MATTO PEKKA, PEPSI; Suutari 1989). Kainuun Sanomien katolla irtokirjaimet tumman
  teräskehikon edessä ilman taustalevyä (kyltin tyyli "kirjaimet") ja seinässä lämpömittaritaulu; kaupungintalolla
  punainen sisäänkäyntikatos, jonka otsassa KAUPUNGINTALO (2011, 2021). Kaupunginteatteri (vanha puinen kaupungintalo, OSM-piste
  Kauppakatu 14) on OSM:ssä osa kaupungintalon pohjaa 571430612: leivonnan `SPLITS` jakaa Kauppakadun ja Pohjolankadun
  kulman omaksi taloksi -611 ilmakuvan 1987 (Kajaanin WMS) harjakattoisen osan mukaan (sovellettu nykyiseen
  `kartta.json`:iin samalla funktiolla ilman täyttä leivontaa). Teatteri on käyttäjän kuvan mukaan yksikerroksinen korkea
  puutalo graniittijalalla: oliivinvihreät pilasterit ja listat, ikkunoissa vuorilaudat ja puolikaaret, räystään alla
  paneelifriisi, poikkipäädyt Kauppakadulle ja Lönnrotinkadulle (KajaaniTheatre01.jpg ja 02.jpg), kaksi ruudutettua
  lasiovea Kauppakadun päädyn kummallakin puolella (vasemman yllä peltikatos) ja viistetyn kulman
  (BUILDING_LOOKS "viisto") päällä kahdeksankulmainen uloketorni kartiokannakkeineen.
- **Puut laserkeilauksen mukaan:** noin 49 000 puuta oikeilla paikoillaan (MML:n laserkeilaus kesä 2020): latvusmallin
  latvat ovat valtapuut (paikka ja pituus), metsissä latvuston aukot täydennetään, laji Luken monilähde-VMI:stä
  (2023) ja pihojen ja katujen puille, joilla VMI-tietoa ei ole, koivuvaltainen jakauma. Puistot, esplanadit,
  katupuurivit ja pihapuut ovat siellä missä ne 2020 olivat; taloille, kaduille, parkeille, aukioille, radalle ja
  vesille ei tule puita, eikä Huparin ja patsaiden kohdalle. Tori ja sen puurivit ovat 90-luvun asussa käsin.
  Vuoden 2020 puusto: 90-luvun jälkeen istutetut puut ovat mukana ja kaadetut puuttuvat.
- **Kattojen värit:** jokaisen talon katon väri Maanmittauslaitoksen ortokuvasta (2023, puretuille 2015), katon
  kallistussiirtymä korjattuna; harmaiden kattojen sinertävä taivaanvalo poistetaan.
- **Talojen korkeudet ja katot:** Maanmittauslaitoksen laserkeilauksesta (kesä 2020) noin 1500 talolle räystään ja
  harjan korkeus, kerrosluku niistä, kattotyyppi (tasa-, harja- tai aumakatto) ja harjan suunta. Pienet vajat (liian
  vähän osumia) ja puiden tai isomman naapurin peittämät pikkutalot saavat kerrosluvun arviona kuten ennenkin; jos katon
  muoto ei erotu (puut reunoilla), laserista otetaan vain räystäs ja kattotyyppi on arvio.
  Monimuotoisen pohjan harjakattoinen talo on tasakattoinen puolivälin korkeudella. Kuva ennen laseria: kuvista
  tutkituilla taloilla (BUILDING_LOOKS) kerrosluku ja katto tulevat kuvasta ja laserista vain seinän korkeus, jos se
  sopii kuvan kerroksiin (alle 1,6 kerroksen ero, ylimäärä ikkunatonta otsaa); aumakatto vain, kun laserin
  molemmat päädyt ovat matalia (liittyvä matala siipi ei tee aumaa). Laser kuvaa vuoden 2020 tilaa: 90-luvun jälkeen
  korotettu tai muutettu talo näkyy nykyisen korkuisena.
- **Julkisivut Commons-kuvista (2026):** Wikimedia Commonsin kuvien mukaan (kerrosluku, katto, väri, puitteet ja kyltit
  kuvasta; räystään korkeus kuvasta, kun laser on puista tai katon keskeltä): Kainuun museo (kaksi korkeaa kerrosta,
  aumakatto, päätykolmiollinen kuisti ja KAINUUN MUSEO friisissä), taidemuseo (valkoinen funkis, laatta KAJAANIN
  TAIDEMUSEO), Sissilinna (vaaleankeltainen puu, aumakatot 90-luvun vaaleaa peltiä), seminaarin päärakennus (kolme
  korkeaa kerrosta korkealla sokkelilla, loiva auma), lyseo, Lähetyskoti (korkea sali kaari-ikkunoin, punainen katto,
  pylväskuisti ja KANSANLÄHETYS), Koskikara, Koivukosken voimala (tasakatto), Lussitupa, Karolineburgin kartano,
  Kainuun Sanomien talo (KAINUUN SANOMAT katolla torin puolella), Kauppakatu 9, 15, 21 ja 25, Wanha Kerho (taitekatto),
  Satamakatu 2 ja 2 C, Raatihuoneentorin matala liiketalo, Kalevankadun liiketalot ja Lönnrotinkatu 3, Hotelli Kajaani,
  keskuskoulu, Teppanan koulu ja Kaukametsä. Monikulmaisen pohjan aumakatto on lappeet räystäältä sisään ja tasainen
  yläosa. Puuttuu: Kaukametsän musiikkiopisto (1998) pudottamatta.
- **Tunnistettavat yksityiskohdat (2026):** BUILDING_LOOKS-avaimista (`kajaani.gd _build_details`, `_details_extra`)
  kuvien mukaan: sokkelin väri (Wanha Kerho harmaa graniitti, seminaari lohenpunainen), räystäs kattotuolien päineen,
  alimman kerroksen kaari-ikkunat, pystynauhat ikkunasarakkeiden välissä, tumma liikekerros, nurkkapilasterit
  (vanha lyseo, Sissilinna, Lähetyskoti), sisäänkäyntikatos pylväineen (seminaarin portiikki, Koskikara, Hotelli
  Kajaani), koulun lämpökeskuksen punatiilipiippu (keskuskoulu), tumma nauha-ikkunavyö ja mustat kulmaparvekkeet
  Raatihuoneentorin puolella (Radio Kajauksen talo), liput (Anttila) sekä Hotelli Kajaanin tummat pystypaneelit
  pyöreine ikkunoineen joka toisessa ikkunavälissä, Wanha Kerhon päätyseinän kaksi isoa kaari-ikkunaa okrankeltaisin
  kaarin (seinä muuten umpinainen, `umpiseina`, `isot_kaaret`), pääkirjaston punaiset ikkunapuitteet sekä Lähetyskodin
  kaari-ikkunat punaruskein kehyksin, ohuet valkoiset nurkkalaudat, risti harjalla, päätyikkuna ja piippu (`paaty`).
  Satamakatu 2 punatiilisenä korkealla graniittisokkelilla, jyrkällä aumakatolla ja harjan piippurivein (`harjapiiput`) ja
  Satamakatu 2 C:n korkea punatiilipiippu ja Satamakadulle näkyvä jyrkkä poikkipääty (ilmakuvat 2001 ja 2021).
- **Muodot laserista (2026):** pääkirjasto on osina vuosien 2016 ja 2020 laserin mukaan (`tools/kartta/kajaani.py`
  SPLITS): siivet 6 m, keskiosa 11 m tasakatolla, sen takana 4 m julkisivusta vetäytyvä korkea osa pulpettikatolla
  12 -> 15 m (korkein reuna sisäänkäynnin puolella) ja koillissiiven ja keskiosan välissä 9 m kaista, jonka päällä kalteva
  sininen lasikatto punaisin puittein nousee 13 m:iin (`_kirjasto_katot`). Sisäänkäynti (käyttäjän kuvat, ilmakuva 2021,
  `_build_kirjasto_ovi`): kaksi poimutettua metallilieriötä, niiden välissä holvikatos KAUPUNGINKIRJASTO-tekstein,
  punapuitteinen lasiporrashuone ja koillispäädyssä punakehyksinen lasilaajennus. Nauhaikkunat punaisin puittein.
  Keskuskoulu sai ilmakuvien mukaiset ruskeat aumakatot.
- **Kartat:** tutka ja paperikartta (M) näyttävät leivotun Kajaanin kartan (`assets/kajaani/kartta.png`, 1 px = 1 m;
  J = asema, T = Pitkä Taneli). Katuvalot ja kadunnimikyltit.
  Katuvalot palavat Kajaanissa ja Vaalantiellä illalla ja yöllä (noin klo 22–5, `katuvalot.gd`).
- **Ihmiset ja liikenne:** 70 kävelijää jalkakäytävillä ja poluilla (keskustassa tiheämmin, osa pareittain, joukossa
  lapsia, 90-luvun vaatteet), torin kauppiaat ja asiakkaat sekä 22 liikkuvaa autoa ja pakettiautoa katuverkossa
  (`traffic_car.gd setup_graph`: OSM-autokatujen pisteet solmuina, risteyksissä satunnainen suunta, oikea kaista,
  kuski ratissa, sillalla kannen korkeudella). Autot jarruttavat ja tööttäävät jalankulkijalle; kovaa osuessaan auto
  kaataa pelaajan (kipu, viesti), kaupungissa ei kuolla. Parkeissa seisovat autot. Yli 170 m päässä olevat hahmot
  piilotetaan ja pysäytetään (suorituskyky).
- **Mopo Kajaanissa** (`kajaani.gd`, osio "Pelaajan mopo"): Paapelin mopo (`mopo.gd`) odottaa junalla saavuttaessa
  aseman edessä kadun reunassa (taksitolpan vieressä, ei sen kohdalla). Vieressä F tai E nousee selkään, F hiljaa
  ajaessa (alle 11 km/h) pois; kaikki kohteet (laituri, baari, taksi, kirkko) käytetään jalan. Samat säännöt kuin
  Vaalassa: 60 km/h, mäet, kallistus, takaa seuraava kamera, moottorin ääni, piippari Q ja mittari (nopeus ja katu).
  Ajoalue on kadut, jalkakäytävät ja polut, pysäköintialueet, kauppatori ja sillat, ja nurmilla, pihoilla ja puistoissa mopo
  kulkee hitaammin (`kajaani.gd maasto_ok`; oma auto pysyy kaduilla). Talojen, patsaiden ja torikojujen seinät pysäyttävät, joki ja kartan reuna palauttavat viimeiseen
  ajopaikkaan. Autot jarruttavat ja tööttäävät mopon edessä; kovaa osuessaan auto kaataa mopon ja kuski lentää
  kadulle (kipu, viesti, ei kuolemaa). Kännissä mopo kaatuu reunaan tai seinään kuten Vaalassa. Mopo jää Kajaanissa
  siihen, mihin se jätettiin (baari, varuskunnan taksi), ja palaa junan mukana; seuraavalla junamatkalla se on taas
  aseman edessä. Varuskunnalle mennään taksilla ilman mopoa. Taksilla Kajaanin baariin (Vaalasta) mopoa ei tarvita:
  sieltä ei ole kadulle pääsyä. Oletuksia: mopo kulkee junassa ilmaiseksi; kaupungissa ei ole tutkaa eikä
  kuuloetäisyyden sääntöjä (Vaalan poliisi ja vaimo eivät ole Kajaanissa).
- **Pilluralli (#16, `rikos/pilluralli.gd`):** iltaisin klo 18–24 nuoret ajelevat tuunatuilla autoilla keskustan
  kierrosta Kauppakatu → Kirkkokatu → Pohjolankatu → Lönnrotinkatu → Kauppakatu (`kajaani.gd pilluralli_reitti`,
  liikenteen katuverkkoa kulmasta kulmaan, noin 0,7 km) ja kokoontuvat Raatihuoneentorin 90-luvun parkkiin Kauppakatu 30:n
  liiketalon eteen (`_plan_pilluralli`: liiketalon parkin puoleinen seinä, autorivi parkin sisään, parkkiautot pois
  13 m:n säteeltä; rivi 10 m parkin reunasta, perien taakse jää tilaa porukalle). Parkissa kolme autoa perät liiketaloon päin (musta Saab, viininpunainen Volvo, kermanvärinen Lada) ja
  viiden nuoren porukka perien takana, osalla pullo kädessä ja lippis päässä; Volvon takahyllyltä soi ysäribiisi
  (kuulokkeiden CC BY -biisit), josta kauas kuuluu vain basso (3D-äänen vaimennuksen alipäästö), ja kaiuttimien kartiot
  pumppaavat soivan biisin bassoa (spektrianalysaattori omalla väylällä). Kierrosta ajaa kaksi autoa, perjantaina ja
  lauantaina kolme, nuoret ratissa ja musiikki kovalla; ne jarruttavat ja tööttäävät kuten muu liikenne.
  - **Tuunaus** (`Vehicles.tuunaa`, Saab, Lada ja Volvo): ammattikoulun taidoilla ja pienellä budjetilla. Hattuhyllyllä
    kaksi isoa kaiutinta koteloissaan (näkyvät takalasista), itse tehty takaspoileri päätylevyineen tavaratilan
    kannessa, tuulilasin yläreunassa tumma nauha keksityin tekstein (KAINUU POWER, BASSO, JARNO & SANNA, TURBO, KAJAANI
    CITY), kylkiraita kiilalla, keltaiset lisävalot puskurin alla, pohjamaalilaikku etuovessa (osassa), pehmonopat ja
    kuusentuoksu taustapeilissä ja iso pakoputken pää. Muuhun ei raha riitä: kori, vanteet ja moottori ovat vakiot.
  - **Kymppikassi:** Jarno (keksitty, porukan johtaja ja Volvon kuski) pyytää hakemaan kymppikassin, koska alaikäiset
    eivät saa ostaa, ja antaa 20 mk. Kauppakatu 30:n kaupassa (ovi parkin puolella, auki 9–21, kassan valinta
    "Kymppikassi keskiolutta" 19,90 mk) kassi ostetaan, ja se näkyy kädessä ja repussa. Jarnolle vietynä palkka on kaksi
    pulloa olutta (kannossa, T juo), moraali +0,10. Kerran päivässä; kaupan sulkeuduttua pyyntöä ei tule.
  - **Kyyti:** kassin jälkeen samana iltana "Hyppää takapenkille": pelaaja istuu Volvon vasemmalla takapenkillä,
    Jarno ratissa, Sanna edessä ja Mikko vieressä. Auto ajaa kierroksen oikeilla kaduilla liikenteen seassa (36 km/h),
    kamera vaihtaa kuvakulmaa (takaa, kyljestä takaikkunan kohdalta, edestä ja perästä), radiosta soi ysäribiisi ja
    kuplassa juttua. E jättää kyydistä aiemmin. Lopuksi takaisin parkkiin Volvon kylkeen: kello +40 min, moraali +0,30,
    stressi +0,20, vireys −0,10. Päiväkirjan sivutehtävä "Pilluralli" (tiedoksi tavatessa, valmis ensimmäisestä
    kyydistä).
  - **Lähteet ja tulkinnat:** Kielitoimiston sanakirja (pilluralli: korttelirallia, jossa nuoret miehet yrittävät saada
    tyttöjä autoonsa), Valokuvakeskus Nykyaika (Jussi Puikkonen: Pilluralli; vanha auto, pehmonopat, kuusentuoksut,
    kaverit takapenkillä juomassa), suomi24-muistitieto Kajaanista ("Komiahom Teboil ym.": Kauppakatua edestakaisin,
    Kauppakatu oli kaksikaistainen, ohitustien valmistuttua huoltoasemien kokoontumiset hiipuivat; "Ajanviettoa Kajaanin
    malliin", 2002, kertomus: kierros Lönnrotinkadulta Kauppakadulle ja Pohjolankadun kautta takaisin, ilta päättyy
    jonoon S-marketin parkkiin ja autot lähtevät klo 23 jälkeen). Kauppakatu 30:n liiketalo oli myöhemmin S-market,
    joten kokoontuminen on sen parkissa (Raatihuoneentori). Kertomuksen kierros vaatii toisen kääntymisen Kauppakadulta
    Pohjolankadulle: pelissä Kirkkokatu Kauppakadun kulmasta (Linnankatu ei OSM:ssä yhdy autokatuna Kauppakatuun
    Raatihuoneentorin kohdalla). Parkki on Kauppakadulla 100 m kierroksen kulmasta lounaaseen; kyyti alkaa ja päättyy
    pimennyksellä parkin kohdalla. Kaupan 90-luvun nimeä ei tiedetä, joten kylttiä ei
    ole. Kymppikassin hinta on suhteutettu K-Marketin kutoseen. Nimet, repliikit ja tekstinauhat ovat keksittyjä. Muita
    muistitiedon kokoontumispaikkoja (Komiahon Teboil, Purolan Kipsa, Heinisuon autogrilli, Kauppakadun Shell ja Esso,
    Pohjolankadun Neste) ei ole, koska ne ovat kartan ulkopuolella tai paikkaa ei saatu varmistettua.
- **Sammuminen Kajaanissa:** herätys mökillä ("Santtu haki Vaalan asemalta"). Junalippu raukeaa aina päivän vaihtuessa
  (sammuminen tai yöpyminen missä tahansa: `main.gd _juna_reset`), ja asemien junat palaavat satunnaisiksi.
- **Hoikankankaan varuskunta (Kainuun prikaati, Prikaatintie 97; `retki_varuskunta.gd`, `assets/kajaani/varuskunta.json`):**
  Kajaanin aseman kadun puolella on taksitolppa (kyltti TAKSI ja "Hoikankangas · Kainuun prikaati"): E vie taksilla
  (8 mk meno-paluu, 10 min suuntaansa) pääportin pysäkille ja takaisin samalle tolpalle. Varuskunta on oma retkikartta
  samassa 1:1-kehyksessä kuin Kajaani (1,2–3 km kartan eteläreunan ulkopuolella; kartan laajentaminen sinne olisi
  kolminkertaistanut Kajaanin maaston ja latauksen). OSM-pohjilta: kasarmit puolikuun kehässä punatiilisinä ja
  betonilistoin (Kasarmi 1, Tykistökasarmi, Jääkärikomppania, Huoltokasarmi; kasarmi 5 valmistui 1998 ja puuttuu),
  keskusryhmä (Varuskuntaravintola Hoikanhovi, Sotilaskoti, Heikinhalli), terveysasema, paloasema, varusvarasto,
  autohallit ja katokset, Lippukenttä kolmella lipputangolla, Prikaatinkenttä juoksuratoineen, Prikaatintie ja
  sisätiet. Maasto MML:n korkeusmallista (harju, 35 m korkeuseroa). Talojen räystäs- ja harjakorkeudet ja kattomuodot (tasa-, harja- ja aumakatto suorakulmaisille pohjille) sekä puiden paikat, pituudet ja lajit (mänty, kuusi, koivu) MML:n laserkeilauksesta 2020. Portilla kyltti KAINUUN PRIKAATI
  tiilimuurissa, puna-valkoinen vartiopuomi, PÄÄPORTTI-kyltti, vartiosto ja vartiomies maastopuvussa baretti päässä ja
  rynnäkkökivääri olalla hihnasta: seisoo levossa, ottaa asennon ja kääntää katseen tulijaan, kun tämä on lähellä (`sulkeis.gd`). **Paloasema** on rinnetalo (`paloasema.gd`): käyntiovi ja kyltti yläpihalla, neljä paloauton ovea 10 m alempana alapihalla. **Aita:** varuskunta-alue on aidattu OSM:n aitalinjojen mukaan (2,1 m verkkoaita, piikkilangat,
  tolpat 3 m välein; kulkee vartioston kautta portin poikki ja Prikaatinkentän itälaitaa). Portin aukko on suljettu
  (puomi, pyörätien verkkoportti): sisään ja ulos pääsee vain vartiomiehen kautta (E aukon ulko- tai sisäpuolella).
  Sotilaskodissa munkkikahvit (2 mk), Hoikanhovi vain varusmiehille.
  **KASARMI 1:n takakenttä:** lähimmän kasarmin (Pioneeri- ja viestikasarmi, pelissä KASARMI 1) takana etelässä OSM:n
  metsäkortteli on raivattu ja tasattu kentäksi. Sillä ovat teltta, sulkeiskenttä (E: sulkeiset, alla) ja ampumarata:
  ampumapaikat 300, 150 ja 50 metrissä, maalialue taustavallin edessä (puiset tolpat ja palkit, ratanumerot 1–8 mustalla ja
  valkoisella, taulut kehyksissä; esikuva käyttäjän kuvasta), punainen lippu ja AMPUMARATA-kyltti; huoltotien ylityksessä
  puomit ja varoituskyltit (`retki_varuskunta.gd _build_rata`, `ampumarata.gd`). Radan suunta 28° itäkaakkoon on laskettu
  niin, ettei rakennuksia ole 44 m lähempänä. E 300 m:n paikalla käynnistää ammunnan (alla). KASARMI 1:n takaseinällä
  kolme porraskäytävää (A, B, C); B:stä tupaan 104 (`kasarmi_interior.gd`): kahdeksan punkkaa kerrossängyissä pedattuina,
  pinkat punkkien jalkopäissä ja avoimissa kaapeissa, pöytä ja jakkarat, tuvanvanhin juttelee, oma punkka antaa puolen
  tunnin torkut. Tuvan mitat ja kalusteet ovat arvio. Nimet ovat 90-luvun mukaan arvioituja (Pioneeri- ja viestipataljoona tuli 1998,
  joten sen kasarmi on "Kasarmi 1"); rakennusten korkeudet ovat arvioita (OSM: kasarmeilla 3 kerrosta). Testi
  `--scene=varuskunta`. Minipelistä poistuttaessa hahmo jää ampumapaikalle. **Majoitus: puolijoukkueteltta**
  (kahdeksankulmainen oliivinvihreä kartioteltta: matalat pystyseinät, katto keskitolpan huippuun, kaminan hormi huipun vieressä,
  nauhoin suljettu ovi, vahvikkeet ja harusnarut; sama kangas kuin sisällä, `sotilasteltta.gd ulkoa`) on takakentän länsilaidalla ampujien takana: E klo 21 jälkeen nukkuu yön, ja
  varuskunnassa sammuessa herätään teltan edestä (ei mökiltä). Pysäkin taksi vie aina Kajaanin asemalle.
  Testi `aja.sh --headless scene telttayo`.
- **Kipinävuoro (`kipina_game.gd`, teltan E klo 21 jälkeen):** puolijoukkueteltan kaminaa hoidetaan klo 2–4 (170 s). "Joku pitää
  aina kipinää": kaminaa ei saa päästää sammumaan eikä kuumenemaan liikaa (lämpömittari: hyvä 35–75°, yli 85° nukkujat valittavat,
  yli 100° pitkään = teltta palaa). Alussa kamina on kylmä ja sytytys on pulma: valitse sytyke (max 2; näkkileipä + kenkälankki on
  armeijan tornihuhujen varma yhdistelmä), raaputa tulitikku ja lisää kolme pilkettä, kun sytyke palaa. Sitten halko (E, hidas,
  isompi) tai pilke (Välilyönti), alaosan vetoventtiili (W/S) säätää vetoa, Q vaihtaa halon. Vahti istuu pölkyllä kaminan
  vieressä ja tekee työt käsillään (`kipina_vahti.gd`): raapaisee tikun askin kylkeen ja vie liekin sytykkeeseen, nostaa kannen
  hiilikoukulla, ottaa halon laatikosta ja laskee sen luukusta pesään, sulkee kannen ja kääntää venttiilin koukulla. Nopeat
  painallukset menevät jonoon (enintään kolme odottaa), eikä puuta voi lisätä nopeammin kuin käsi ehtii. Liekit näkyvät
  avoimesta luukusta; suljetusta kamiinasta tulen kertovat venttiilin hehkuvat raot ja valo, ja yli 72 asteessa kylki ja hormi alkavat hehkua punaisina. Koivu on hyvä, mänty sylkee kipinöitä kankaaseen.
  Kuuma hiillos (yli 30°) ottaa puun itse, kylmä vaatii uuden sytytyksen. Nukkujat mutisevat unissaan tornihuhuja (osa tosia, osa
  huonoja: märät havut ja venttiili kokonaan auki). Tulos Kiitettävä / Hyvä / Tyydyttävä / Välttävä (maine ja mieliala), lopetus = vuoro
  jää väliin (maine −2). Oma 3D-lavastus puolijoukkueteltan sisältä lähteiden mukaan (Takala 2014, Theseus; fi.wikipedia):
  kahdeksankulmainen teltta (Ø 5 m, 2,85 m, keskitolppa, seinätolpat, kankaan saumat, havut ja kynttilälyhty), Puolustusvoimien
  sylinterikamiina (lankarengasjalusta, kannessa saranoitu syöttöluukku ja hormin kaulus, kantokahvat, vetoventtiili, hormi katon
  läpi teräsrenkaasta), viisi nukkujaa makuupusseissa puoliympyrässä jalat kamiinaan päin, halkopino ja sytytyslaatikko. Testi
  `aja.sh scene kipina` (kuvat + simulaatio), `tscn tools/testit/kipina_peli.tscn` (vahdin kädet ja koko vuoro näppäimillä),
  `scene telttayo` (teltan E).
- **Cooperin testi (Hoikankankaan Prikaatinkenttä, `cooper_game.gd`, #111 idea 18):** kentän 400 m:n juoksuradan
  kotisuoran alussa on E-paikka (arkisin klo 8–16, kerran päivässä). Pelaaja juoksee 12 minuuttia (tiivistettynä 2 minuuttiin)
  radalla 1 kolmen varusmiehen kanssa (vauhtimallit n. 2 450, 2 750 ja 3 080 m), ja vääpeli huutaa kierrokset ja ajat
  lähtöviivalla. W/S kiristää ja hellittää vauhtia. Mittari näyttää vauhdin ja vihreänä tasaisen vauhdin, jolla happi
  riittää juuri loppuun; happipalkki tyhjenee, kun juostaan kuntoa kovempaa. Tyhjä happi tuo hapot: minuutti hölkkää, ja
  kunto laskee loppujuoksuksi, joten liian kova alku kostautuu. Kunto tulee staminasta (humala laskee). Arvosanat
  puolustusvoimien rajoilla: kiitettävä ≥ 3 000 m, hyvä ≥ 2 700 m, tyydyttävä ≥ 2 450 m, välttävä ≥ 2 200 m, heikko.
  Testi vie kellosta 45 min ja staminaa. Kiitettävä antaa mainetta +3 ja hyvä +1, ja ennätys tallentuu.
- **Valatilaisuus Lippukentällä (Hoikankankaan Lippukenttä, `vala_game.gd`, #111 idea 17):** Lippukentän kyltiltä
  (VALATILAISUUS PE JA LA KLO 12) perjantaisin ja lauantaisin klo 12–15, kerran päivässä, ei humalassa. Pelataan
  pelimaailmassa lipputankojen edessä: kaksi seitsemän miehen riviä maastopuvuissa (pelaaja eturivissä), komentaja
  puhujanpöntössä, valan esilukija mikrofonilla, lippuvartio Suomen lipun kanssa ja omaiset katsomossa rivistön takana
  (Reiska mukana). Neljä osaa: (1) ASENTO-komento ja kunnianosoitus (HUOMIO, KATSE OIKEAAN – PÄIN: komentaja tervehtii,
  joukko vastaa; KATSE ETEEN – PÄIN), (2) komentajan puhe (28 s): tuulenpuuskat huojuttavat, vasen/oikea
  korjaa ja mittari näyttää huojunnan ja tuulen suunnan; yli reunan = horjahdus; kahdesti vierustoveri kuiskii ja nauru
  pidätetään taakse-näppäimellä 1,5 sekunnissa, (3) vala paljain päin (LAKKI – PÄÄSTÄ, lopuksi LAKKI – PÄÄHÄN): esilukija lukee säkeen ja joukko toistaa, kahdeksan säettä;
  toiminto pidetään pohjassa vain joukon vuorolla (aikajana näyttää vuorot, esilukijan päälle huutaminen on virhe),
  (4) KÄÄNNÖS VASEMPAAN – PÄIN ja TAHDISSA – MARS (valmistava osa ja toimeenpano-osa kuten sulkeisissa: ennakointi ja
  väärä näppäin ovat virheitä) ja osasto marssii kenttälounaalle ja pysähtyy. Rivistö, komentaja, esilukija ja
  lippuvartio seisovat Sulkeisjärjestysoppaan asennoissa ([sulkeisjarjestys.md](sulkeisjarjestys.md)). Pisteet: asento 35 %, vala 40 %, komennot ja pokka
  25 %; kiitettävä vähintään 88, hyvä 72, tyydyttävä 55. Ei rahaa: moraalia ja mainetta arvosanan mukaan, kenttälounas
  (hernekeitto, nälkä laskee), kello +75 min. Valan sanoja ei näytetä ensimmäistä säettä lukuun ottamatta (90-luvun
  sanamuotoa ei tarkistettu), ja puhe ja valan toisto kuuluvat sanattomana sorinana (syntetisoitu). Esikuva:
  valatilaisuuteen kuuluvat valaparaati, kenttähartaus, kalustoesittely ja kenttälounas, ja omaiset ovat paikalla.
  Keksittyä tai epävarmaa: pidettiinkö vala 90-luvulla Lippukentällä, päivät ja kellonaika, se että kertausharjoituksen
  osasto seisoo valajoukon jatkona ja toistaa valan, komentajan puhe, henkilöt (eversti, kapteeni Tolonen),
  komentojen järjestys tilaisuudessa, tuuli- ja naurumekaniikka, katsomo ja lippuvartion paikka. Testi `--scene=vala`.
- **Sotilaskotisisaren apuna (Hoikankankaan Sotilaskoti, `sotku_game.gd`, #111 idea 19):** sotilaskodin pääovelta saa
  munkkikahvit (2 mk), ja saman seinän sivuovelta (E klo 10–20, kerran päivässä) pääsee sisarten avuksi linjastolle. Oma
  3D-lavastus: puupaneloitu linjasto teräskansineen ja tarjotinkiskoineen, lasivitriini (sokerimunkit, kinuskimunkit,
  munkkipossut ja voileivät), teräksinen kahvisäiliö hanoineen, kassa, takaseinällä SOTILASKOTI-kyltti, hinnasto, kello ja
  keittiön luukku munkkipelteineen. Pelaaja on tiskin takana, sotilaskotisisar vihreässä työasussa kassalla ja varusmiehet
  jonossa tiskin edessä. Etumaisen tilaus näkyy puhekuplassa ja tilauslapussa (rastit ja kärsivällisyyspalkki): vasen ja
  oikea valitsevat paikan linjastolla, E nostaa tuotteen tarjottimelle, ja kahvi kaadetaan hanasta pitämällä E pohjassa,
  kunnes kuppi on täynnä (vajaa kuppi jää hanan alle, yli kaadettu läikkyy ja tilalle tulee uusi). Väärä tuote palaa ja
  maksaa kärsivällisyyttä; valmiista tarjottimesta sisar ottaa maksun. Etumainen lähtee, kun kärsivällisyys loppuu, ja
  kauempana jonottava lähtee pitkän odotuksen jälkeen. Vuoron (150 s, pelin kellossa 1,5 h) keskellä komppania tulee
  metsästä ja jono kasvaa. Arvosana palveltujen ja lähteneiden mukaan; vuoro on vapaaehtoistyötä, joten palkkana on
  munkkikahvit (kylläisyys), hyvä vuoro antaa moraalia ja mainetta +1 (kiitettävä +3). Esikuva: Yle 11.6.2009
  (yle.fi/a/3-5266147, Luonetjärven sotilaskoti): sisarten työasun vihreä väri, kahvi ja munkit, voileivät, kinuskimunkki
  varusmiesten suosikkina, munkkipossu ja linjasto; Hoikankankaan sotilaskoti valmistui 1967 (Senaatti, Hoikankankaan
  rakennushistoriaselvitys) ja Kajaanin Sotilaskotiyhdistys perustettiin 1968. Sisustus, hinnat ja tilaukset ovat arvioita
  (sisäkuvia ei löytynyt), ks. V-280.
- **Kertausharjoitus: rynnäkkökivääriammunta (`rk_ammunta_game.gd`, main.gd `_start_ammunta`):** KASARMI 1:n takakentän
  ampumaradalla arkisin klo 8–16, kerran päivässä; humalassa ampumavalvoja käännyttää. Oma 3D-lavastus samasta radasta
  (`ampumarata.gd`). Alku: vääpeli Kyllönen varustaa (M91-puku, kypärä, kuulosuojaimet, Q päähän). Kolme tulitehtävää, kukin
  viisi laukausta: **300 m makuulta, 150 m makuulta ja 50 m pystystä**. Komennot PAIKOILLENNE (ampujat makuulle tai seisomaan),
  LATAA (E), TULTA ja LOPETA TULI. Tähtäys RK 62:n diopterin läpi: jyvä ja suojarengas kameran edessä, diopterin reikä
  ruudulla; hiiri tai liikenäppäimet tähtäävät (Shift hitaasti), hiiren oikea tai Välilyönti pidättää hengityksen (huojunta pienenee, yli 7 s alkaa vapista ja
  sen jälkeen hengästyttää), hiiren vasen tai E laukaisee (tähtäyksen liike juuri ennen laukausta nykäisee). Sivutuuli siirtää osumaa (liput
  radan varrella, tilanneruudussa nopeus ja suunta). Vääpeli katsoo osuman kaukoputkella ("kasi, kello kolmessa"). Sarjan
  jälkeen "Taululle!": osumat näkyvät taulussa yksi kerrallaan ja pisteet. Tehtävien välissä ruotu, lopuksi loppuruotu:
  vähintään Hyvä (100/150) = vääpeli kiinnittää mitalin rintaan, muuten huuti (vääpeli huutaa naama kiinni, sylki
  lentää). Arvosana: Kiitettävä ≥ 120, Hyvä ≥ 100, Tyydyttävä ≥ 75 pistettä. Rikkeet (laukaus ilman kuulosuojaimia, ennen
  TULTA-käskyä tai LOPETA TULI -käskyn jälkeen) keskeyttävät: hylätty, maine −2. Läpäisy: reserviläispalkka 15 mk
  (Kiitettävä 20 mk), maine +3 / +5, kello +6 h, lippu `ammunta_lapi` (paperitehtaan suositus työkkärin kortin kanssa).
  Taulun mitoitus (paperi 0,75 × 0,8 m, renkaat 3 cm, musta keskiö renkaat 7–10), tuulen siirtymät ja pistekuvio ovat
  pelin omia. Testi `--scene=ammunta`.
- **Kertausharjoitus: sulkeiset (`sulkeiset_game.gd`, main.gd `_start_sulkeiset`):** takakentän sulkeiskentällä arkisin
  klo 8–16, kerran päivässä. Pelataan pelimaailmassa: kahdeksan reserviläisen rivi (pelaaja kuudes vasemmalta) ja
  kersantti edessä. Ohjelmia on viisi, ja seuraava tulee vuoroon, kun edellinen on suoritettu: (1) perusliikkeet,
  (2) ojennus, lakkiotteet, rukousasento ja luutnantin tervehtiminen, (3) aseotteet rynnäkkökiväärillä, (4) kaarto ja
  tahtijuoksu parijonossa, (5) muodonmuutokset, poistuminen ja järjestyminen. Perusliikkeiden komennot Sulkeisjärjestysoppaan (SULKOPAS 2016) muodoissa: ASENTO, LEPO, KÄÄNNÖS OIKEAAN – PÄIN,
  KÄÄNNÖS VASEMPAAN – PÄIN, TÄYSKÄÄNNÖS VASEMPAAN – PÄIN, TAHDISSA – MARS, OSASTO – SEIS. Asennot ja liikkeet ovat oppaan
  mukaiset (`sulkeis.gd`, [sulkeisjarjestys.md](sulkeisjarjestys.md)): asennossa kantapäät yhdessä ja nyrkit reisien
  sivuilla, levossa vasen jalka jalkaterän mitan sivulla, käännös kantapäällä ja jalka viereen, marssi alkaa lyhyellä
  lähtöaskeleella vasemmalla ja käsien ääriasennoilla, ja SEIS annetaan oikean jalan osuessa maahan (vielä askel
  vasemmalla ja oikea viereen). Rivi on pituusjärjestyksessä ja kersantti seisoo asennossa. Liike vasta
  toimeenpano-osasta: E = asento ja seis, Välilyönti = lepo, ←/→ = käännökset, ↓ = täyskäännös, ↑ = tahdissa mars
  (muiden ohjelmien näppäimet ovat ruudun ohjerivillä ja [ohjaus.md](ohjaus.md):ssä). Koko osaston liikkeet (marssi,
  kaarto, muodot) alkavat pelaajan vastauksesta.
  Valmistavan osan aikana painettu on ennakointi, väärä liike tai yli 1,3 s on virhe, ja kahdesti kersantti jättää
  toimeenpano-osan sanomatta (ansa). Muut kääntyvät pienellä viiveellä, Pelkonen erehtyy joskus. Läpi ≥ 70 % oikein:
  palkka 5 mk ja maine +1 (Kiitettävä ≥ 95 %: +3), kello +1 h, lippu `sulkeiset_lapi`. Testi `--scene=sulkeiset`.
- Testit: `--scene=kajaani_juna` (koko matka Vaalasta Kajaaniin, baari ja takaisin, lippu ei jää yön yli),
  `--scene=kajaani_mopo` (mopo aseman edestä torille ja takaisin, ei talotörmäyksiä, ruutuaika), `--scene=varuskunta` ja
  `tools/testit/kajaani_kuvat.tscn` (kartan kuvat ja rakennusaika).

## Huumekauppa ja riskit (vain aikuisille)

- **Lääkkeet:** reseptilääkkeitä ostetaan Vaalan apteekin takaovelta. Oksikodoni (vahva opioidi) helpottaa kipua ja nostaa
  humalan täysille heti, Pervitiini piristää. Reppu (I) näyttää annokset, T-valikosta voi ottaa.
- **Klaffipöytä (jatkaminen):** salkuksi taitettu retkipöytä (lapussa "SAA OTTAA") nojaa Vaalassa matkakeskuksen
  päätyseinällä Zabukin luukun vieressä. Se poimitaan kerran ja pystytetään repusta siihen, missä pelaaja on: pihalle, tielle,
  mökkiin tai Kajaaniin. Paikka haetaan enintään 1,8 m päästä; ahtaassa tai jyrkässä paikassa ja mopon selässä pöytä ei
  aukea. Peli on 3D:nä omin käsin (`klaffipoyta.gd`, pöytä `retkipoyta.gd`, tavarat `klaffi_tavarat.gd`, ruudukko, huivi ja
  vihko `klaffi_esineet.gd`): Minecraft-tyylinen 3×3-askartelu maalarinteipistä tehdyssä ruudukossa (reseptit
  `reseptit.gd`). Tavara nostetaan pinosta ruutuun, ja kun muoto täsmää, taikahuivi vedetään ruudukon yli ja jatke on sen
  alla. Jatketun voi jatkaa uudestaan (teho 100 → 50 → 25 → 13 → 6 %). Sokeri ja turbohiiva ovat K-auton tarvikkeita. Mallit
  ovat kierrevihossa, jonka sivua käännetään pöydällä. Lähellä olevat huutelevat.
- **Myynti teineille:** lavan pihan teineiltä ja bileporukalta sekä torin mopopojilta voi myydä lääkkeitä. Paljastumisriski
  riippuu annoksen vahvuudesta ja jatkamisasteesta (`TEINI_KIINNI`).
- **Riskit-sivu:** päiväkirjan seitsemäs välilehti (näppäin 7): velat, vihjeet, mittarit ja rivit. Riskit ovat omia osiaan
  (`scripts/rikos/`, `osa.gd`-pohja): **Velka** (V1: torin mopopojat antavat annoksen myyntiin luotolla, ja perintä alkaa
  Vaalassa), **Valeostaja** (V2: torille tulee joskus poliisi valeostajan hahmossa, ja siitä seuraa PIDÄTETTY) ja **Yliannos**
  (S2: lääkkeen otot kerryttävät kuormaa; liika johtaa yliannokseen, ELVYTETTY, jolloin Santtu elvyttää).
  Yliannos on vakava eikä vitsi: pelin loppuruudussa lukee "HUUMEET ON VAARALLISIA. OIKEASTI."
- **Pidätys (`cutscene.gd` `_pidatys_intro`):** konstaapeli seisoo edessä ja pelaaja nostaa kädet paikassa, jossa kiinnijäänti
  tapahtui. Santtu soittaa ja tietää syyn (tori, varastettu auto, paketti, kämpän ratsia). Vaalassa yö menee Roivaisen
  putkassa ja aamu alkaa poliisiaseman pihasta; omasta kodista, jos kämppä tai talo on.
- **Kuumuus (`rikos/kuumuus.gd`, #169):** poliisin kiinnostus 0–100. Huumemyynti Vaalassa nostaa (+4), pidätys (+15),
  avainten varastus Santun naulasta (+10) ja Pertzan "löytynyt" akku (+5); jokainen hiljainen päivä ilman myyntiä tai
  pidätystä laskee (−3 aamulla). Riskit-sivulla on mittari ja tilanne sanoin. Yli 70 aseman yläkerran kämppä ratsataan
  (luku 6), ja 90 muuttoaamuna johtaa Pidätetty-loppuun (luku 8, tulossa).
- **Auton kaappaus ja tähtijahti (`rikos/autovarkaus.gd`, `tahdet_hud.gd`):** mopolla ajaessa tiellä pysähtyvän auton viereen
  jalan menevä pelaaja voi kaapata auton (E): kuski huutaa ja soittaa, ja tähtiä tulee 5. Mopo muuttuu autoksi, ja konstaapeli
  Roivainen jahtaa (`roivainen_auto.gd`). Tähdet putoavat pakomatkalla, kun jahtaaja ei näe pelaajaa, ja nousevat ajosta ja kovista
  törmäyksistä. Kiinni jäänti on PIDÄTETTY. Autosta noustaan F:llä, ja hylätty auto jää päivän loppuun. Jahtia ei tallenneta.
  Kaappaus toimii sekä Neittävän että Vaalan kartalla, ja Roivainen seuraa kartan rajan yli.
  Testi `--scene=autovarkaus_vaala`.
- **Pentin BangBus (`rikos/pentti.gd`, vain aikuisille):** perjantai- ja lauantai-iltaisin klo 19–23 Vaalassa Zabukin
  asiakasparkissa on Pentti tuunatun pakettiautonsa (PENTIN BANGBUS) vieressä. Juttelu on kaksimielistä, ja kyyti on välikohtaus
  ilman mitään näytettävää. Aamulla herää Gasthausin pihalta: moraali nousee, vireys ja raha kärsivät, ja jos joku näki kyytiin
  nousun, Santtu kuulee siitä ja maine laskee. Ensimmäinen kyyti on legendaarinen hetki (Pentin kyydissä) ja joka kolmas kiertue
  (Kajaani, Kuhmo, Suomussalmi) onnellinen loppu. Testi `--scene=bangbus_vaala`, kohtausten kuvat `--scene=kohtauskuvat`
  (`KOHTAUS=pentti_ride,pentti_tour`). Kyyti kuvataan pelimaailmassa Zabukin parkissa (`cutscene.gd pentti_ride`): ilta hämärtyy
  aikaviiveenä yöksi, auto keinuu humpan tahtiin, ikkunat huurtuvat ja hehkuvat sisältä punaisina (`shaders/huurre.gdshader`: pisarat,
  valuvat vanat) ja takalasiin painuu kämmen, joka liukuu alas sormien vanat perässä. Ohikulkijat auton lähellä piilotetaan. Kiertue
  (`matkakohtaus.gd pentti_kiertue`) ajaa kesäyön läpi: ohiajo illan kajossa, tuulilasin läpi kojelaudan valossa, sivukuva järven
  rannassa, kuljettajan ikkunasta ja lopuksi nouseva kuva tienviitan ohi aamuauringossa. Katon lisävalot palavat yön ajan. Pentin tavaramerkki on avonainen ruskea nahkaliivi
  kultanapein ja selkäkirjonnoin; asuun kuuluvat myös kultasolkinen kuviovyö, lännenbootsit, kultaketju, kello ja sormukset.
  Pelaaja saa kiertueesta samanlaisen liivin, vyön ja bootsit ([docs/nahkaliivi.md](nahkaliivi.md)).
- **Helena asemalaiturilla (`rikos/helena.gd`, vain aikuisille):** iltaisin klo 18–21 Vaalan asemalaiturilla seisoo Helena
  (punainen tuubitoppi ja shortsit) matkalaukkunsa vieressä: kaveri ei tullut hakemaan Kajaaniin, ja puhelin on tyhjä. Hän pyytää kyydin
  "johonki, missä on lämmintä ja kylmää juotavaa", kunhan kylmät tuodaan ensin. Kylmät ostetaan K-Market Tervaportista pyynnön
  jälkeen (kuutonen tai Koskenkorva; repun vanhat kaljat ovat lämpimiä), ja Helena nousee mopon takapenkille (sama istuma-asento kuin
  Santulla) ja ottaa kylmät mukaan. Uiton saunalla (Uitontien päässä) löylyvälikohtaus on Helenan kanssa Santun sijaan, ja lopuksi kiulupesu: ensin saippuoidaan toinen (myös alapesu, jota ei näytetä), sitten kumpikin heittää
  vettä toisen niskaan, alasti kuten saunassa muutenkin (`helena_kohtaukset.gd kiulupesu`, myös Paapelin vierailulla).
  Saunan jälkeen hän kuivattelee bikineissä Uiton laiturilla eikä enää odota asemalla (luku 5, alla). Kun hyvästit on sanottu ja
  pelaaja lähtee laiturilta, tai viimeistään klo 22, hän kävelee laiturilta rantaan ja pois. Jos kylmiä ei tuoda, klo 21 hän lähtee illan viimeisellä
  junalla. Kyyti päättyy, jos mopolla poistutaan Vaalan kartalta. Kun pelaaja nousee kyydin aikana selästä, Helena seisoo
  mopon vieressä ja palaa kyytiin, kun pelaaja nousee selkään. Päiväkirjan sivutehtävä "Helena asemalaiturilla". Testi
  `--scene=helena_vaala`.
- **Luku 5 Helena (#169, `rikos/helena.gd`, testi `aja.sh scene tarina_helena`):** ensimmäisen saunan jälkeen Helena jää
  viikoksi serkun luo Sahanrantaan eikä enää odota asemalla, vaan istuu iltaisin klo 18–23 Siitarissa salin keskipöydässä.
  Mittari Helena (0–100) kasvaa vaiheista: sauna +15, karaokeduetto (Helena lavalla vieressä) +10, tai +5 huonosta
  yrityksestä, valssi lavalla +15 (Siitarista "Lähetäänkö lavalle?": Helena nousee mopon taakse, kun lähdet, ja on
  lavalla tanssiparisi) ja Paapelin vierailu +10 ("Tuu käymään Paapelissa": mopon takana mökille, Santtu tulee
  tynnyrisaunalle tarkastamaan, löylyt Helenan kanssa ja Santun sana kuistilla: "Tuo on liian hyvä sulle. Älä sössi.",
  luottamus +5). Kun vaiheet on tehty ja mittari on vähintään 45, Helena kertoo lähtevänsä Kajaaniin, ja pelaaja lupaa
  tulla perästä ("Tuu sitte ku sulla on jotaki") ja he halaavat Siitarin tanssilattialla (`helena_kohtaukset.gd`): luku tehty, Helena odottaa Kajaanissa. Huumemyynti Vaalassa kantautuu
  Helenalle kylän kautta: ensimmäisestä varoitus (−20, hän sanoo sen seuraavalla kerralla), toisesta hän lähtee
  aamujunalla. Takaisin vain velattomana ja kahden viikon jälkeen ilman huumekauppaa: kirje Kajaanista (lupaus kirjeitse).
- **Luku 6 Oma kämppä (#169, `rikos/kamppa.gd`, sisätila `kamppa_interior.gd`, testit `aja.sh scene tarina_kamppa` ja
  `kamppa_sisa`):** kun luku 4 Vaala on tehty, Vaalasta voi hankkia oman kämpän (myös luvun 5 aikana), yhden kerrallaan:
  - **Kiertotie 3** (päädyn sivuasunto, talon oma etuovi): takuu 150 mk ja vuokra 60 mk/viikko. Avain on Santulla ("Mää
    haluun oman kämpän Vaalasta"), ja hän suosittelee, jos luottamus on vähintään 60. Muuten Kaisuan emäntä on jo
    soittanut Raunolle, jos talkooruoasta puhuttiin totta. Takuu palautuu muutettaessa pois ilman rästejä.
  - **Gasthaus Vaalan huone:** 40 mk/viikko käteisellä, ei takuuta eikä kysymyksiä. Huoneeseen emännän kautta ("Mene
    huoneeseen"); sänky ja pöytä valmiina.
  - **Aseman yläkerta** (päädyn palveluovi): ilmainen. Torin mopopojat tarjoavat sitä, jos velka on auki tai myytyjä annoksia
    on vähintään viisi, ja nurkassa on heidän laatikkonsa. Kun kuumuus on yli 70, Roivainen ratsaa kämpän ovella tai yöllä:
    PIDÄTETTY, kämppä menee, ja lippu `kamppa_ratsattu` jää luvun 8 lopulle.
  - **Muuttopäivä** ensimmäisellä kerralla kämpän ovella (`cutscene.gd muuttopaiva`, rekvisiitta `muutto_props.gd`):
    muuttolaatikot mopolla, Talbot Horizon Masan ajamana (jos Talbot on maalattu; pelaajan maalaama auto, mummon nojatuoli
    kattotelineellä hihnoissa) tai taksi nojatuoli katolla. Masa kantaa laatikon ("Talbot veti kuorman ku juna!"), Santtu ja
    Masa nojatuolin (taksilla Santtu yksin, "Mummon nojatuoli. Älä polta tupakkaa siinä."), sankari oven edessä "Oma kämppä."
    ja loppukuvassa kultainen otsikko OMA KÄMPPÄ ja alaotsikko (Kiertotie 3, Gasthaus Vaala, Aseman yläkerta). Noin 26–29 s,
    ohitus interactilla, Escillä tai Enterillä. Kello +2 h ja legendaarinen hetki **Oma kämppä**, sitten suoraan sisälle.
  - **Sisätila** (`kamppa_interior.gd`, kalusteet `kalusteet.gd`), kolme versiota: **Kiertotie** on 70-luvun päätyyksiö
    (ympyräkuvioinen tapetti, parketti, oranssi keittiönurkkaus liesineen, kaappeineen ja kaakeleineen, verhot, patteri),
    **Gasthaus** kukkatapetin ja maalatun lambrin huone (maalattu lautalattia, pesuallas ja peili, pitsiverho, naulakko ja
    taulu; sänky, pöytä ja tuoli aina) ja **Aseman yläkerta** ullakko (lautaseinät, päätykolmio ja vinot katot, paljas
    lamppu, pölyiset laudat, olutpurkit ja mopopoikien laatikot urheilukasseineen, kohta "laatikot"). Ilman sänkyä on patja
    tyynyineen ja peittoineen, puhelin on aina (pöydällä tai jakkaralla), ja muuttolaatikot ja julisteet ovat paikallaan.
    Ikkunan taivas seuraa kelloa ja illalla palavat seinävalaisimet. Kohdat: ovi ("Ulos"), sänky ("Nuku (päivä vaihtuu)"),
    puhelin, nojatuoli, jääkaappi ja laatikot. Soiva puhelin: luuri hyppii, kupla "*pirr pirr*" ja kahden kellon soitto
    toistuu, vihje "Vastaa puhelimeen". Vieraat istuvat nojatuolissa (jos se on), sängyn tai patjan reunalla tai seisovat
    ikkunassa; nojatuolin vieras siirtyy sängylle, jos tuoli viedään.
  - **Kalusteet:** sänky Santun vintiltä (Talbotilla heti, muuten kolme reissua mopon tarakalla, kello +1,5 h), jääkaappi
    30 mk ja pöytä tuoleineen 15 mk K-Market Tervaportin ilmoitustaululta (kassalla). Ilman sänkyä nukutaan patjalla.
    Nojatuoli helpottaa stressiä ja jääkaapin voileivät nälkää, kumpikin kerran päivässä.
  - **Kämppä on koti:** aamu alkaa kämpästä sängyn vierestä, ja mopo on pihassa. Sängyssä nukkuminen vaihtaa päivän
    (ei kellorajaa). Yön raja ja sammuminen Vaalassa, Vaalan sisätiloissa ja retkillä herättävät kämpästä, WASTED herättää
    kämpästä puheluun sängyn vieressä ja mopon alle jääminen kämpän ovelta. Mökillä ja sen pihalla sammunut herää yhä
    Santun luota.
  - **Vuokra** veloitetaan maanantaiaamuisin taskusta (ensimmäinen viikko heti vuokratessa, seuraava veloitus vasta
    maanantaina vähintään neljän päivän päästä). Jos rahat eivät riitä, tulee rästi; toinen peräkkäinen vie kämpän, ja
    aamu alkaa taas Paapelista. Riskit-sivulla on oma osio (vuokra, rästit, puuttuvat kalusteet).
  - **Puhelin:** Santtu soittaa perjantaisin ("halot ei hakkaa ittiään"), ja lauantain sauna Paapelissa antaa luottamusta +2
    kerran viikossa. Helenan voi kutsua kämppään Siitarista ("Tuu kattomaan mun kämppää"): hän nousee mopon taakse ja
    istuu kämpässä, Kiertotiellä +5 (kerran päivässä), aseman yläkerrassa −5.
  - **Kajaani aukeaa:** kun luku 5 on tehty (lupaus), Helena soittaa kämpän puhelimeen Kajaanista aikaisintaan lupausta
    seuraavana päivänä (juna lähtee vasta aamulla), ja vastaus "Mää tuun."
    avaa näytöksen III (lippu `kajaani_auki`): juna, linja-auto ja taksiretket Kajaaniin (linnan rauniot, Paltaniemi).
    Ennen sitä Kajaaniin ei pääse ("Kajaaniin on vielä aikaa..."); muut retket ja Vaalan sisäinen juna ovat auki jo
    näytöksessä II. Vanhat tallennukset, joissa Kajaanissa on jo käyty, pysyvät auki.
  - **Tuttu ääni:** aikaisintaan seuraavana päivänä kämpän puhelin soi kerran vielä: vaimo (ei nimeä) on nähnyt VHS-temput
    paikallistelevisiossa (tai saanut numeron Santulta, jos temppuja ei ole kuvattu) ja kysyy, onko sankari kunnossa.
    Vastaus "Ihan normipäivää." (lippu `vaimo_normipaiva`) on luvun 8 loppukohtausten 4–6 jälkikirjoitusta varten.
- **Luku 7 Kajaani (#170, `quests.gd luku_kajaani`, testit `aja.sh scene tarina_kajaani`, `kajaani_tehdas`,
  `kajaani_koju`, `kajaani_kuriiri` ja `kajaani_helena`):** näytöksessä III Kajaanista haetaan toimeentulo ja asunto.
  Luku on tehty, kun toimeentulo on (vuoro tehtaalla, oma pöytä torilla tai pomon kolmas keikka) ja asunto on (Helenan
  vuokrailmoitus, Valjuksen ilmoitustaulu tai pomon kämppä). Neljä tietä kulkevat rinnakkain:
  - **Paperitehdas** (rehellinen, `rikos/paperitehdas.gd`): kaksi suositusta kolmesta: Santtu (luottamus vähintään 70,
    myös kämpän puhelimessa), Kaisuan isäntä (luvun 2 jälkeen) tai työkkärin kortti ja kertausharjoitus. Pitkän Tanelin
    Tero (kädenväännön voittaja) puhuu työnjohtaja Pölläselle. Portti, puomi, vartijakoppi ja kyltti (KAJAANI OY PAPERITEHDAS,
    UPM-Kymmene samana päivänä kuin Tanelin viiri) ovat Tehdaskadun päässä (paikka arvio). Päivävuoro
    rullavarastolla arkisin, aloitus klo 7–11, kerran päivässä, ei humalassa: kello +8 h, 60 mk ja kuumuus −5. Kajaanin
    pääkirjaston hoitaja tunnistaa Vaalan pelintekijän kerran.
  - **Serkun koju** (harmaa, `rikos/koju.gd`, `getaway.gd`): Korpi-Kalle vinkkaa serkusta, ja Video-Kainuun Kimmo tunnistaa
    kantajan. Kojupäivä (aloitus 9–16, kerran päivässä): pelaaja kojun takana, kello +2 h, 30 mk (oman pöydän jälkeen 45 mk)
    ja kuumuus +2. Joka kolmas päivä asiakas tunnistaa radionsa: anna takaisin (−10 mk) tai "kuitti on serkulla" (kuumuus
    +5). Kolmen päivän jälkeen oma pöytä. Kimmo antaa vahvistimen pilluralli-pojille, ja Jarno ottaa sen illalla parkissa
    (40 mk, kuumuus +5). Kimmo ja kirppis-Aili ovat torilla klo 9–18.
  - **Kuriiri** (huume, `rikos/kuriiri.gd`): mopopojat kertovat pomon keikasta, ja pomo antaa paketin Vaalan apteekin
    takaoven luukulta (klo 7–20, kerran päivässä). Paketti Kajaanin linja-autoaseman säilytyslokeroon 14: 150 mk ja kuumuus
    +6. Toisella keikalla Roivaisen moporatsia Vaalantiellä apteekin ja aseman välissä kysyy paketista (kuumuus vähintään
    50 = pidätys, muuten +5, ohi ajaen +10). Kolmannella siviilipoliisi odottaa lokeroilla: paketti hänelle = pidätys
    Kajaanissa, kieltäytyminen tai "Sää oot kyttä." vie lokerolle, ja kuoressa on tarjous kämpästä. Viemättä jäänyt tai
    menetetty paketti kirjataan aamulla 300 mk velaksi. Pidätys Kajaanissa tai sen sisätiloissa vie siististi pois
    Kajaanista.
  - **Helena** (`rikos/helena.gd`): lupauksen jälkeen Helena istuu iltaisin 18–23 Pitkän Tanelin visapöydässä. Kolme iltaa:
    pubivisa yhdessä (+10, alle kaksi oikein +5), Runoviikon lausunta Helenan kuullen (hän seisoo yleisössä, +10 tai +5) ja
    ilta linnan raunioilla kutsuiltana klo 20 jälkeen (välianimaatio `cutscene.gd helena_linna`): "Kato. Kaks huonetta ja
    keittiö. Tämä vois olla meiän.", lippis pois ja ensisuudelma (+10, vuokrailmoitus reppuun). Rikottu kutsu −10 ("Mää ootin tunnin."). Huumemyynti tai
    kuriirikeikka seurustelun aikana −10 kerran päivässä. Ilman Helenaa asunnon voi kysyä Hotelli Valjuksen vastaanotosta,
    kun toimeentulo on.
- **Luku 8 Muutto ja loput (#170, `quests.gd luku_muutto`, `rikos/muutto_kajaani.gd`, testi `aja.sh scene
  tarina_muutto`):** kun luku 7 on tehty, asunnon talon kadun puolelle tulee kämpän ovi ja rapun kyltti: Helenan
  vuokrailmoituksella Pohjolankatu 12 (keskusta), muuten Sudenpolku 4 (Lehtikangas). Ovi kertoo muuttorahan (200 mk:
  takuu ja ensimmäinen vuokra) ja kysyy sitten kerran: "Muutetaanko? Tästä ei ole paluuta." Suostuttua raha lähtee, yö
  on Hotelli Valjuksessa, ja muuttopäivän aamuna mittarit valitsevat lopun (ensimmäinen täyttyvä): 1 Pidätetty
  (kuumuus vähintään 90, tai ratsattu kämppä ja kuumuus vähintään 50: Roivainen odottaa kuorman vieressä), 2 Perintä
  (velka auki: pomo ovella, kassi lentää ikkunasta), 3 Kuriiri (tie pimeä: hiljainen hieno kämppä ja loppukortti), 7
  Paapelin isäntä (salainen: luottamus 100, Helena vähintään 80, tynnyrisauna, pelattu Neittävän Open sekä savusaunan,
  tynnyrisaunan ja mökkibileiden legendat; Santtu tuo mökin avaimet, ja valinta on Kajaani = loppu 6 tai Paapeli, jolloin kohtaus on
  mökin pihalla), 6 Normipäivä (puhdas tie, Helena vähintään 60, luottamus vähintään 70: Helena, Santtu savukaloineen,
  Masa ja mummon nojatuoli, Talbot kadulla, jos se on maalattu), 4 Harmaa mies (harmaa tie, Helena vähintään 60) ja 5
  Yksin Kajaanissa (kaikki muu). Lopuissa 4–6 jälkikirjoitus vaimon puhelusta, jos se on käyty. Loppu on päiväkirjan
  LOPPU-merkintä. Loppujen 1–3 ja 7 jälkeen herätään Paapelin kuistilla (1–3: velka ja kuumuus nollassa) ja ovi kysyy
  taas; loppujen 4–6 jälkeen jatketaan kämpän ovelta, ja kämppä on koti: ovesta ("Kotiin") kerrostaloyksiöön, jossa on
  Vaalan kämpän kalusteet, televisio ja purkamattomat muuttolaatikot (`kamppa_interior.gd` versio "kerrostalo"). Keskustan
  kämpässä on myös makuuhuoneen ovi (kaks huonetta ja keittiö), ja lopun 6 jälkeen Helena on kotona ikkunan ääressä. Kylpyhuoneen
  ovesta pääsee suihkuun: yksin sama suihkupeli kuin mökillä (`suihku_game.gd`, lämmin vesi ei lopu, ja kotona oleva Helena huutaa ohjeet oven takaa), ja kun Helena on kotona, kerran päivässä **suihku kaksin** (`suihku_kaksin_game.gd`): vesi riittää
  kerralla yhdelle, joten vuoroa vaihdetaan, sivussa saippuoidaan (toinen pesee aina toista: tukka, hartiat ja yläselkä, sekä alapesu, jota ei näytetä; Helena tulee pyyhkeessä, vetää verhon eteen ja näyttää uuteen kohtaan ensin mallia sankarille; verhon alaosa on umpinaista maitomaista muovia, joka peittää kaiken hartioiden alapuolelta) ja suihkun alla huuhdellaan. Helena tykkää
  kuumemmasta vedestä kuin sankari, ja naapurin hana kylmentää veden. Sen jälkeen aamukahvit ikkunan luona. Kun Helena
  on kotona, sänky kysyy, mennäänkö **yhessä nukkumaan** (`helena_kohtaukset.gd ilta`): halaus ja suudelma sängyn vieressä, valo sammuu ja
  kuva häivytetään aamuun. Aamulla mieli on parempi.
  "Nukutaan vaan" on tavallinen yö. Sängyllä päivä vaihtuu ja aamu alkaa kämpästä, ja Kajaanissa sammuttua herätään sieltä. Jos omistaa myös omakotitalon, aamut
  alkavat talosta. Omakotitalo ei muuta loppua, mutta jatko Paapelista (loput 1–3 ja 7) vie sen: 1 pankille,
  2 mopopojille, 3 ja 7 myyntiin (aamun tekstissä). Lopuissa 4–6 talo jää ("Hakakatu 14 on yhä sun").
- **Omakotitalo (#130, `rikos/omakotitalo.gd`, testi `aja.sh scene omakotitalo`):** kun luku 7 on tehty, Hakakatu
  14:n (Lehtikangas) pihaan tulee MYYTÄVÄNÄ-kyltti, postilaatikko ja osoitekyltti, ja välittäjä näyttää taloa 12–18.
  Hinta 9 000 mk. Pankkilaina (Osuuspankki): käsiraha 1 800 mk ja loput 15 mk aamulla; pankki vaatii vakituisen työn
  (tehtaan sijaisuus), ei velkaa mopopojille eikä kuumuutta 30 tai yli. Viisi maksamatonta erää peräkkäin, ja pankki
  ottaa talon (käsiraha menee). Käteisellä 9 000 mk; kuumuudella 50 tai yli talo maksetaan huumerahalla (kuumuus +8), ja
  pidätys vie sen takavarikkoon. Avainten välianimaatio (OMA TALO) ja ensimmäinen ilta talossa (legendaarinen hetki
  "Oma talo"; Helena istuu nojatuolissa, jos hän ei ole lähtenyt ja suhde on vähintään 40). Sen jälkeen talo on koti:
  ovesta sisään, sänky vaihtaa päivän, aamu alkaa talosta ja Kajaanissa sammuttua herätään sieltä. Sisällä tupakeittiö,
  jääkaappi, puhelin, nojatuoli ja televisio sekä saunan ovi (`kamppa_interior.gd` versio "talo"). Sähkö ja lämmitys
  2 mk/aamu. Päiväkirjan Riskit-sivulla laina ja rästit sekä huumerahalla maksettu talo.

## Retket (taksilla Vaalan matkakeskukselta)

- **Taksi Kajaanin baariin:** Vaalan matkakeskuksen taksitolpalla (Zabukin parkin päässä) odottaa taksi (jalan E) Kajaanin Pitkään Taneliin (ks. "Pitkä Taneli sisältä" Kajaani-osiossa). Ulko-ovelta taksi vie kotiin, ja päivä vaihtuu.
- **Retkien hinta:** jokaiselle kohteelle otetaan halvempi hinta rekisterin luvusta (`retket.gd LISTA`) tai matkan pituudesta lasketusta; kesto kulkee hinnan mukana, ja taksivalikko ja matkaopas näyttävät saman luvun (esim. kalalampi 6 mk).
- **Retket (retkirunko):** taksikuski vie Kajaanin baarin lisäksi muihinkin kohteisiin (taksivalikko generoidaan rekisteristä
  `scripts/retket.gd`: nimi, lähtöpaikka, matkan kesto, meno-paluu-hinta ja kohtaus). Kohde on oma taskukohtaus (`retki_*.gd`), jossa
  kävellään kuten Kajaanin baarissa. Ovelta (taksille) E vie takaisin **lähtöpaikkaan** samaan paikkaan, josta lähdettiin: päivä ei vaihdu,
  paluumatka on jo maksettu ja kello siirtyy matkan keston verran sekä menossa että tullessa. Yöllä sammutaan kuten muuallakin
  (herätys mökillä). Uusi kohde = yksi rivi rekisteriin ja yksi tiedosto; Vaalan aseman matkavalikko (`lahto: "vaala_asema"`)
  generoidaan samasta rekisteristä, kun ensimmäinen Vaalan kohde tulee.
  Ulkokohteiden maasto tehdään yhteisellä `scripts/retki_maasto.gd`:llä (kumpuileva maa polkuineen ja laikkuineen, vesi rantoineen ja
  saarineen, metsä, aluskasvit, kivet ja taivaanranta) ja esineet `scripts/retki_esineet.gd`:llä (hirsi- ja rimaseinät, kioski, teltta,
  asuntovaunu, muurit, kalliot, ruovikko, taksi). Maasto jatkuu joka suunnassa näkymän reunaan; alueen raja on metsä, vesi tai kallio.
- **Matkaopas (B):** taksikuskilta saa kerran pehmeäkantisen taskuoppaan (taksivalikon valinta "Onko sulla mitään esitettä näistä
  retkipaikoista?"; tallentuu ensikertana `matkaopas`, näkyy repussa). Opas on aukeama (`scripts/matkaopas.gd`): kansilehti ja
  sisällys (käydyt rastitettu, klikkaus vie sivulle), sitten sivu jokaisesta rekisterin kohteesta. Nimi, lähtöpaikka, kesto ja
  meno-paluuhinta näkyvät heti, samat luvut kuin taksivalikossa. Kuvaus (rekisterin `opas`, puuttuessa `sub`) näkyy vasta, kun
  kohteessa on käyty (`retki_<id>`) tai siitä on kuultu (rekisterin `kuultu`-ehto: taksikuskin legendat Hanhikivi ja
  Manamansalo); muuten "???". Käydyllä sivulla on KÄYTY-kumileima. Kuvaukset eivät paljasta legendojen ratkaisuja.
  "→ taksitolppa kartalle" sulkee oppaan, avaa paperikartan ja asettaa kompassin kohteen: Vaalassa matkakeskuksen
  taksitolpalle, Neittävällä ensin Vaalan tielle (rajalle), ja kohde vaihtuu tolpaksi Vaalaan tultaessa. Muualta
  kohde tulee, kun pelaaja on taas Neittävällä tai Vaalassa. Selaus A/D, nuolet, rulla ja sivunkulmat; peli on tauolla, Esc tai B sulkee.
- **Teeriniemen kalalampi (retki):** taksilla 6 mk (meno-paluu, 15 min suuntaansa) Teeriniemen leirintäalueelle: tukkimökin tiskiltä
  ostetaan kalalupa (8 mk, kerran, tallentuu; hintaan kuuluu vuokraonki ja 8 matoa, jotka eivät kuluta omia matoja). Ilman lupaa lammella
  ei onkea. Istutetussa lammessa (kalat kiertävät näkyvissä) onkiminen on pelin onkimekaniikka (`shore_fish_game.gd`, tila `stocked`):
  istutettu kala syö nopeasti (tärppi 1-3 s), ei roskaa eikä parvirenkaita (toisin kuin soutuveneessä). Saalis on kirjolohi
  (vaaleanharmaa, punertava kylkiraita, mustat pilkut) tai harvinaisempi ja väkevämpi taimen (ruskea, punaiset pilkut vaaleissa
  renkaissa), ja se menee reppuun kuten muukin saalis. Testi `--scene=kalalampi`.
- **Legenda: Hanhikiven rajakivi (#250 P4, tarkistettava):** Pyhäjoen Hanhikivi, Koskipuisto ja Hourunkosken kosket ovat
  oikeita paikkoja; rajakiviteoria ("kivi oli ennen rajamerkki ja joku siirsi sen") on epävarma ja esitetään vain huhuna
  ("sanotaan", "kuulemma"), kukaan ei tiedä kuka. Ketju: taksikuski kertoo (valinta "Mikä se Hanhikivi oikein on?") ->
  vihje 1: Kajaanin Pitkän Tanelin vakioasiakas Kapteeni -> vihje 2: Koskipuiston opaskyltti Pyhäjoella (retki taksilla 20 mk, 35 min,
  `retki_hanhikivi.gd`: puisto, kosket, kivi ja laatta, kalastaja, penkki) -> kiveä tutkimalla, kun molemmat vihjeet on kuultu,
  loppu "Hanhikiven rajakivi" (maine +3, ei rahaa, kerran). Näkyy päiväkirjassa. Tila `hanhikivi_legenda.gd`. Testi `--scene=hanhikivi`.
- **Legenda: Manamansalon muistokirkko (#250 P7, tarkistettava):** Oulujärven suurin saari Vaalassa; sen sanotaan olleen metsästäjien hautausmaasaari ja
  Kainuun ensimmäisen kirkon sanotaan rakennetun sinne 1559. Nimen "kuolemansaari" tulkinta on epävarma, ja peli esittää sen vain taksikuskin ja oppaan
  tulkintana. Ketju: taksikuski kertoo (valinta "Mikä se Manamansalon kuolemansaari oikein on?") -> vihje 1: opas kirkon edessä (retki taksilla 30 mk, 60 min,
  `retki_manamansalo.gd`: muistokirkko, hautausmaa, laituri) -> vihje 2: hautausmaan infotaulu -> kirkon kivijalka mäellä: legendan loppu, kynttilä
  syttyy, maine +3 (ei rahaa). Näkyy päiväkirjassa. Tila `manamansalo_legenda.gd`. Testi `--scene=manamansalo`.
- **Retki: Paltaniemen kuvakirkko, maalausten yksityiskohdat (#250 P9, tarkistettava):** taksilla Kajaanin Paltaniemen kuvakirkkoon (valinta "Paltaniemen kuvakirkkoon", 28 mk, 55 min,
  `retki_paltaniemi.gd`). Sali (`kirkkosali.gd`) on kirkon sisäkuvien mukainen: valkoiset hirret, okranvärinen lista, roiskemaalattu seinän alaosa, kaari-ikkunat, siniharmaat penkit,
  alttari kaiteineen, köynnösobeliskit ja sinivihreä saarnastuoli. Maalaukset ovat kirkon omat (Emanuel Granberg, Museoviraston valokuvista, ks. `tekijanoikeudet.md`).
  Alttarin luona E lainaa suntion kiikarin ja esitteen ja aloittaa pelin `kuvakirkko_game.gd` samassa salissa ensimmäisestä persoonasta: holvin ja oven yläpuolen maalauksista
  etsitään kuusi yksityiskohtaa (kala, lohikäärme, riikinkukko, käärme, kukko, kenkä). Kävely W/S/A/D, katse hiirellä, hyppynäppäin tai hiiren oikea nappi pohjassa kiikari silmille, E merkitsee kuvan keskellä
  olevan, soittokellon näppäimellä suntio neuvoo (ensin maalaus, sitten kohta, lopuksi taskulamppu). Suntio tuntee myös 22 väärää kohdetta (norsu, strutsi, kameli...). Vihje tulee
  itsestäänkin, kun löytöä ei kuulu. Löydöt säilyvät käyntien välillä (F kesken) ja ympyröityvät esitteeseen; kaikki kuusi: maine +2 (kerran). Näkyy päiväkirjassa. Vanhan pelin
  (tähti, kissa, lintu...) keskeneräiset löydöt nollautuvat, valmis säilyy. Tila `kuvakirkko_legenda.gd`. Testi `--scene=kuvakirkko`.
- **Retki: Kuhmon karhukätkö (#250 P12, tarkistettava):** taksilla Kuhmoon (valinta "Kuhmon karhukätköön", 45 mk, 90 min, `retki_kuhmo.gd`). Puinen kätkö, penkki, infokyltti ja opas puhekuplineen
  (paikka ja aikataulut "sanotaan"). Ikkunasta alkaa `karhu_game.gd` samassa kätkössä ensimmäisestä persoonasta: pelaaja istuu penkillä oppaan vieressä, edessä järjestelmäkamera
  hernepussin päällä. Illan aikana (noin 2,5 min) syöteille tulee nuori karhu, vanha uros ja emo kahden pennun kanssa (`karhukatkon_karhut.gd`); korpit lähtevät syötiltä juuri ennen.
  Hyppynäppäin tai hiiren oikea nappi pohjassa silmä etsimeen: hiiri tähtää, sivunäppäimet zoomaavat (70–210 mm), eteen/taakse tarkentaa kiilamitan avulla. E laukaisee, seuraava E kelaa filmin (12 ruutua).
  Laukaisu ja kelaus kuuluvat niitylle, tuuli peittää äänen. Soittokellon näppäin naksauttaa kieltä: ensin karhu katsoo, sitten nousee pystyyn, liika ääni ajaa sen metsään. Valo hiipuu
  ja suljinaika pitenee, joten hämärässä liike epätarkentaa. Opas kuiskailee neuvoja. Lopuksi oikeasti otetut kuvat ovat paperilla laudalla; pisteet (0–100) tulevat rajauksesta, koosta,
  terävyydestä ja asennosta. Humala heiluttaa etsintä. Hyvä kuva (60+/100): mielihyvä +6 ja maine +1 kerran (`karhut_legenda.gd`), paras tulos tallentuu. Näkyy päiväkirjassa oppaan puheen jälkeen. Testi `--scene=karhut`.
- **Retki: Sotkamon Hiidenportti (#250 P13, tarkistettava):** taksilla Sotkamoon (valinta "Sotkamon Hiidenporttiin", 38 mk, 70 min, `retki_hiidenportti.gd`). Kalliorotko: puisen portin läpi näkyy rotkon sisus, tumma lampi pystyseinien välissä, louhikko, puro ja pitkospuut (esikuvina vanhat valokuvat Hiidenportista); infokyltti ja
  retkeilijä puhekuplineen (tiedot "sanotaan"). Portilta alkaa minipeli `rotko_game.gd` rotkon omalla kiipeilyseinällä (`hiidenportti_seina.gd`, 10,8 m, kaksi välihyllyä): retkeilijä varmistaa köydellä alhaalta ja
  huutelee neuvoja. Kädet siirtyvät vuorotellen otteesta toiseen: ote painetaan ja päästetään, kun rengas osuu siihen, jolloin se on luja. Heikko ote kuluttaa enemmän ja lipeää hetken päästä, kapea lista
  väsyttää, punertava kivi irtoaa. Kahvassa roikkuen voi ravistella toista kättä (voimat palautuvat osaksi), hyllyllä ne palautuvat kokonaan. Pudotessa köysi pitää, ja kiipeämistä jatketaan edelliseltä hyllyltä. Humala
  kaventaa renkaan osumaa ja nopeuttaa lipsumista. Huipulla aukeaa näkymä lammelle; ylös päästyä mielihyvä +6 ja maine +1 kerran (`hiidenportti_legenda.gd`).
  Näkyy päiväkirjassa kyltin lukemisen jälkeen. Testit `--scene=hiidenportti` ja `rotko_tasapaino.tscn`.
- **Retki: Pyhäkosken voimalaitoskylä (#250 P16, tarkistettava):** taksilla Oulujoen varteen (valinta "Pyhäkosken voimalaitoskylään", 24 mk, 45 min, `retki_pyhakoski.gd`). Voimalaitos,
  punainen kioski, tanssipaikan portaat, rivitalot ja vahtimestari puhekuplineen (kyltit fontti 60-72). Kolme tarinaa: vahtimestari (voimalaitos), kioski ja portaat; kaikki "sanotaan"-muodossa,
  hiljainen sävy, ei minipeliä. Kun kaikki kolme on kuultu: mielihyvä +4 ja maine +1 kerran (`pyhakoski_legenda.gd`). Näkyy päiväkirjassa ensimmäisen tarinan jälkeen. Testi `--scene=pyhakoski`.
- **Retki: Kajaanin linna ja Messenius (#250 P17-P18, tarkistettava):** taksilla Kajaaniin (valinta "Kajaanin linnan raunioille", 30 mk, 60 min, `retki_kajaani.gd`). Joen saaren harmaakiviset rauniot, tervavene laiturissa ja Messeniuksen muistotaulu
  (kyltit fontti 60-72), tervamies puhekuplineen. Kolme asiaa: rauniot, tervavene (kohtaus: vene lipuu joen poikki ja tervamies kertoo) ja Messeniuksen vankeus (1616–1635); kaikki "sanotaan"-muodossa, ei minipeliä.
  Kun kaikki kolme on koettu: mielihyvä +5 ja maine +1 kerran (`messenius_legenda.gd`). Näkyy päiväkirjassa ensimmäisen jälkeen. Testi `--scene=kajaani`.
- **Retki: Kalajoen Hiekkasärkät, rantajalkapallo (#250 P19, tarkistettava):** taksilla Kalajoelle (valinta "Kalajoen Hiekkasärkille", 42 mk, 80 min, `retki_kalajoki.gd`). Ranta, meri purjeveneineen, dyynit, nauhoin rajattu kenttä maaleineen ja kulmalippuineen, rantavarjot, pukukoppi, pelastusrengas, Hiekkasärkät-kyltti, katsojia ja turnauksen järjestäjä puhekuplineen (kyltit fontti 60-72).
  Kentällä E aloittaa minipelin `rantapallo_game.gd` samalla kentällä: yksi yhtä vastaan ja molemmilla maalivahti, vapaa liike joka suuntaan, ensin kolmeen maaliin. Potku ladataan pitämällä näppäintä (punaisella pallo nousee yli maalin), ylös ja alas tähtäävät kulmaan, hyppynäppäin nostaa pallon ilmaan ja ilmasta sen voi puskea tai potkaista lennosta. Juoksu kuluttaa kuntoa, hiekka tappaa vierivän pallon, tolpat ja rima ovat pelissä, ja yli rajan menneestä pallosta jatkaa toinen. Katsojat ja järjestäjä huutelevat neuvoja.
  Juhannusaattona (perjantai, `_juhannus()`) voitto on turnausvoitto: mielihyvä +6 ja maine +1 kerran (`kalajoki_legenda.gd`), ja kentälle ilmestyvät koivut, lippusiima ja lisää katsojia. Muina päivinä saa harjoitella ilman palkkiota. Turnauksen koko ja tiedot "sanotaan"-muodossa, tarkistettava. Testi `--scene=kalajoki`.
- **Retki: Raatteen Portti, Suomussalmi (#250 P20, tarkistettava):** taksilla itään (valinta "Raatteen Portille", 30 mk, 100 min, `retki_raate.gd`). Kunnioittava tarinaetappi talvisodan muistopaikalle: ei minipeliä eikä vitsejä. Kivipylväsportti Raatteentien päällä, muistokivi soihtuineen ja vanha vierailija puhekuplineen (kyltit fontti 60-72).
  Portin takana aukeaa Talvisodan monumentti (Erkki Pullinen, 2003): noin 17 000 kiven kenttä kolmella hehtaarilla ja sen keskellä Avara syli, jossa on 105 vaskikelloa, yksi jokaista sodan päivää kohti. Kivet ovat pelissä pienempi otos, ja Avaran sylin muoto on tyylitelty, ei mitattu.
  Kolme kohtaa (vierailija/tie, portti, muistokivi), kaikki "sanotaan"-muodossa; aukioloa tai museota ei esitetä varmana. Kun kaikki on käyty: mielihyvä +3 ja maine +1 kerran (`raate_legenda.gd`). Näkyy päiväkirjassa ensimmäisen kohdan jälkeen. Testi `--scene=raate`.
- **Valentin Vaala -elokuvapäivät (#250 P14, ohjelma ja päivät tarkistettava):** Vaalan Veturitalli (punatiilinen vaja OSM:n "Vanhan veturitallin" paikalla Siitarin pohjoispuolella radan lähellä, etuseinä lähimmälle tielle päin, kyltti "VAALAN VETURITALLI") on auki esityksiin kolmena viimeisenä päivänä 28 päivän jaksossa (päivät 26-28) klo 13-17; muulloin ovella kerrotaan syy. Ovella banderolli. E ovella: **mykkäelokuvan säestys 3D-pelinä** Veturitallin salissa (tiiliseinät, kiskot lattiassa, penkit ja kahdeksan katsojaa, koneenkäyttäjä ja 16 mm projektori). Pelaaja istuu takapöydän ääressä ja soittaa levyt veivattavalla matkagramofonilla. Filmi on keksitty, "Kylän kesä": neljä kohtausta 3D-kohtauksina kankaalla (kylän raitti, makkaravaras, lavatanssit, kesäyö), ja jokaiseen kuuluu oma levynsä (jenkka, polkka, valssi, haikea; `iskelmat.gd`). Ohjelmalappu pöydällä kertoo parit. **A/D** valitsee levyn laatikosta, **E** laskee sen lautaselle, **W/S** siirtää äänivartta ja **E** laskee neulan: uran alkuun osuminen on siisti aloitus, keskelle osuminen hyppää kappaleessa, levyn viereen osuminen raapii. Vieteri löystyy soiton aikana, ja musiikki hidastuu ja madaltuu, ellei pelaaja veivaa (**A/D** vuorotellen); täyteen veivattu vieteri ei kiristy enempää. Levy voi jäädä jumiin samaan uraan, ja **W** tönäisee varren irti. Yleisö huutelee, keinuu mukana tai mutisee sen mukaan, sopiiko levy kuvaan, ja lopussa taputtaa. Kello +40 min, stressi -0,1, mielihyvä +4–8 säestyksen osuvuuden mukaan ja yli 70 prosentin säestyksestä maine +1. Esc poistuu kesken (aika ei kulu). Filmin rakentaminen kestää ensimmäisellä kerralla 6–7 s alkutekstin takana. Näytöksessä 2 ensimmäinen esitys antaa sankarille idean uudesta pelistä (levyke "NORMIPÄIVÄ v0.1", luku 4). Hotelli Siitarin ulko-ovi on samassa päädyssä kuin baarin ulko-ovi (ulkona +ax, sisänäkymässä +X, z 3,4; hotellin sisätilat peilattu `siitari_interior.gd _hp`). Veturitallin sisätila on arvio (oikeasta ei löytynyt sisäkuvaa) ja filmi täysin keksitty. Tiedostot `vaala.gd _build_veturitalli`, `vaala_esitys.gd` (peli), `veturitalli_sali.gd` (sali, yleisö ja projektori), `mykkafilmi.gd` (filmi), `matkagramofoni.gd` (gramofoni ja levyt). Testit `--scene=valentinvaala` ja `tools/testit/vaala_kuvat.tscn`.

## Esineet ja asut

- **Reppu (I tai Tabin napautus):** sama nahkakantinen kierrevihko kuin Normipäiväkirja. Oikealla sivulla on 4 × 4 taskua (16):
  tavarat, kaljat, ostokset, sienet, kalat, saaliit, eväät (T, klikkaus syö tai juo), lääkkeet, huumeet ja klaffipöytä
  pikselikuvakkeina ja pinoina. Täyden repun viimeisessä taskussa näkyy "+N"-lappu. Vasemmalla sivulla ovat rahat, päivän
  tilanne, tehtävät käsin kirjoitettuina sekä polaroid pelaajan 3D-hahmosta. Pitkä vasen sivu (esim. Santun hommat
  lisähommineen) tiivistää rivivälin, ettei loppu katkea.
- **Vaatteet:** pelaaja on vaaleahiuksinen ja pukinpartainen (partatyylit: `docs/ilmeet.md`; kello, rannekoru ja tatuointi vasemmassa olkavarressa).
  Oletuksena tuulipuku ja Karhu-lippis (aurinkolaseja tai silmälaseja ei ole pelissä kenelläkään). Paapelin makuuhuoneen kaapista saa työhousut, flanellin ja
  Karjala-lippiksen. Ensimmäisestä kaupasta ostetusta kutosesta jää Karhu-kutosen pahvikoppa, ja pää pujotetaan sen sivun
  aukosta: koppa seisoo pystyssä päässä (kuvitus `assets/karhu_koppa.png`, tekijä `tools/karhu_koppa.gd`). Asu ja hattu
  vaihtuvat kaikkiin pelaajan malleihin paikallaan ja säilyvät tallennuksessa. **Hupihatut** (`scripts/hatut.gd`): Kajaanin torin
  kirppispöydästä Aili myy kahdeksan päähinettä (kolme kerrallaan tarjolla): kaljakypärä (sinivalkoiset vinoruudut, kaksi
  Karhu-tölkkiä telineissä ja letkut T-liittimen kautta suuhun, 25 mk), kalahattu (ahven vihreän lippiksen läpi, 15 mk),
  foliohattu (2 mk), Rambo-peruukki ja punainen otsanauha (12 mk), Puuilon keltainen ja Tokmannin punainen sankkokypärä
  (ämpäri ylösalaisin, silmärako ja hengitysreiät, 5 mk), 12-päkin ritarikypärä (Karhu-laatikko, T-visiiri ja pahviharja,
  8 mk) ja Pappa-Tunturin sarvet (mopon ohjaustanko, kahvat ja peili punaisen lippiksen päällä, 20 mk). Ostettu hattu menee
  heti päähän; hatut, Karhu-koppa ja asun oma lippis vaihdetaan Paapelin vaatekaapilla ("Päähine: ..."). Vaatteet piirretään varjostimessa pikseleinä
  (`shaders/character.gdshader`), asusteet ovat pieniä meshejä luissa (`looks.gd`).
- **Kengät:** jokaisella hahmolla on oma kenkätyyppi (`scripts/shoes.gd`); kumisaappaat odottavat mökin ovensuun matolla ja
  vaihdetaan T-valikosta.

## Pullonkorkit (#290)

- Jokaisesta juodusta kaljasta jää korkki (`korkit.gd`, `main.gd _korkki`). Merkit ovat parodioita: Kontio, Lapin Kuuma,
  Koffi, Lahen Erikoinen, Sinertävä, Olvo, Uljas, Karjula ja Sandeli (kalja) sekä Jaffis, Kolaa ja Pantteri-limu (limu). Tasot: tavallinen, kesäkorkki (n. 1/15) ja virhepainos
  (n. 1/150). Ensimmäinen korkki aloittaa kansion, ja uusi harvinainen kerrotaan. Päiväkirjan tehtävä "Korkkikansio"
  (kansiossa X / 33, tuplia). Tallennus `[korkit]`. Testi `scene korkit` (kuva kansiosta).
- **Kansikuvat** (`korkki_kuva.gd`, yhteinen kansiolle ja korkkiläpsyn 3D-korkeille): rihlattu helma (21 rihlaa),
  maalattu kansi, kaariteksti, verotusluokka roomalaisin numeroin ja kulunut maali. Esikuvina oikeat suomalaiset
  kruunukorkit (käyttäjän kuvat ja kronkorken-oesterreich.at:n Suomi-sivu): Kontio kuin Karhu (kultainen kansi, tumma
  kaiverrettu karhunpää, "Täyttä kontiota"), Lapin Kuuma kuin Lapin Kulta III (sininen, kultainen kaariteksturengas
  "LAPIN KUUMA / SINCE 1873", kompassitähti ja III), Koffi kuin Koff (punainen, kruunu, KOFFI sinireunaisin kirjaimin,
  1819 ja III), Lahen Erikoinen kuin Lahden Erikois (vihreä, punainen tähti, ERIKOINEN banderolliviivojen välissä, III)
  Sinertävä kuin Sininen A (valkoinen, sininen ritarinkypärä töyhtöineen, nimi käsialalla), Olvo kuin Olvi
  (kultainen, punainen soikio, "POSITIIVISESTI SAVOLAINEN"), Uljas kuin Urho (tynnyrin laudat ja kultareunainen
  nimikehys), Karjula kuin Karjala (punainen, musta keskiö, kruunattu kilpi ja ristikkäiset miekat) ja Sandeli kuin
  Sandels (kerma, "VAHVA JA PEHMEÄ", "OLUT · ÖL"). Kansion sivulla merkki on yhdellä rivillä: nimi ja kolme tasoa
  vierekkäin, sarakkeiden otsikot ja vihjeet ylhäällä. Korkkia napsauttamalla se aukeaa isona.
- **Korkkikansio:** päiväkirjan Korkit-välilehti (5): vasemmalla kaljat, oikealla limut, merkin rivillä tavallinen,
  kesäkorkki (aurinkorengas) ja virhepainos (logo ylösalaisin, väärä väri). Puuttuva: katkoviiva ja vihje. Täysi
  merkki palkitaan kerran (moraali, maine +2, tähti).
- **Limukorkit:** pullonkeräyksestä (Vaalan lavan pihalla) jää talteen 1–3 korkkia, kaljoja ja limuja. Pelissä ei juoda
  limua, joten limukorkit tulevat täältä.
- **Korkkiläpsy** (`korkki_game.gd`): pelataan pelimaailmassa 3D:nä Vaalan lavan pihalla teinien vieressä illalla
  18–23 kerran päivässä (kansio aloitettu, 3 tuplaa). Pino oikeita 3D-korkkeja (rihlattu kylki, kannessa kansion logo
  tekstuurina), vastassa teini Jere kyykyssä ja pelaajan oma hahmo pinon vieressä. Tähtäys A/D tai hiiri, voima
  ajoituksella; kääntyneet korkit lentävät pyörien lyöjän eteen, liian kova lyönti lennättää ne maahan. Ruudun päällä
  voimamittari, tilanne ja näppäinhatut asetusten näppäimistä.
- **Juhannuskorkit** arpoutuvat vain juhannuksena (`_juhannus()`); muulloin arpa antaa tavallisen.
- **Voittokorkki:** joka 25. kaljakorkin alla lukee "VOITIT PULLON", ja kassalla se vaihdetaan: kalja +1.
- **Piilotus:** Korkit-välilehden linkki piilottaa kansion ja tuo sen takaisin esiin.

## Pappa-Tunturi-turnajaiset (#105)

Joka kartallisella paikkakunnalla on turnajaiskenttä (`rikos/turnajaiset.gd`, ottelu `turnajaiset_game.gd`): 40 m rata,
keskellä punavalkoinen lauta-aita, viirinauhat, kyltti ja airut (12-päkin ritarikypärä päässä). Airut lainaa sankkokypärän,
peitsen (kaksi harjanvartta teipattuna, kärjessä vessanpömpeli) ja kilven (roskiksen kansi vasemmassa kyynärvarressa).
Ottelut ajetaan klo 12–22, ei maksa mitään; voiton jälkeen uusinta vasta seuraavana päivänä, tappion jälkeen heti.

- **Kentät ja vastustajat** (pienin paikka ensin, vaikeus nousee): Neittävän pelto (Sankko-Sakke, Puuilon sankko), Vaalan
  tori (Tokmannin Tane, Tokmannin sankko) ja Kajaanin liikuntapuiston kenttä (Sir Seppo Sankkopää). Vastustajan vauhti,
  tähtäystarkkuus, sankkoon tähtäämisen osuus ja väistöheilunta tulevat rekisteristä (`PAIKAT`). Uusi paikkakunta lisätään,
  kun sillä on kartta: yksi rivi rekisteriin ja kentän ankkuri. Kenttä etsii itse vapaan, tasaisen kaistan (Neittävällä
  OSM:n pellolta mökin kävelyalueelta, ei Kaisuan viljelypelloilta).
- **Ajo:** mopot ajavat vastakkain aidan eri puolilla (turnausmopon huippu 10 m/s, peilit irrotettu). Kaasu eteen-näppäimellä,
  tähtäys sivulle vasen/oikea ja hyppynäppäin vaihtaa kohteen sankon ja kilven välillä. Vauhti lisää peitsen huojuntaa (humala
  myös), mutta alle 6,5 m/s sankko vain kolahtaa, ja nopeaan ajajaan vastustajan on vaikeampi osua.
- **Pisteet:** sankko 3 (lähtee lentoon pömpeli pohjassa kiinni), kolahdus tai kilpi 1, ohi 0. Ajon voittaa enemmän pisteitä
  saanut; ottelun voittaa kaksi ajoa (enintään viisi ajoa, tasan = pisteet, niidenkin ollessa tasan kotikenttä voittaa).
- **Palkinto** ensimmäisestä voitosta paikkakunnalla: 5 / 10 / 25 mk, maine +1 / +2 / +3, mielihyvä +4; tappio moraali −0,05.
  Kun kaikki on voitettu: legendaarinen hetki "Turnajaiskuningas" (`turnajaiskuningas`). Tilanne näkyy päiväkirjan
  Riskit-sivulla ("Turnajaisten voittaja X / 3").

## Vaalan amikset ja Talbot Horizon (#104)

Vaalan ammattikoulun auto-osaston piha on Teollisuustiellä heti Vaalantien eteläpuolella (mopolla Vaalantietä itään,
kadunnimikyltti "Teollisuustie"; `vaala_amis.gd`). Pajan nosto-oven edessä sorakentällä seisoo ruosteinen Talbot Horizon
konepelti auki, ja sen ympärillä amikset **Masa**, **Pertza**, **Make** ja **Jipe** (`rikos/amikset.gd`).

0. **Akku** (luku 4, #169): ennen korjausta Masa kertoo, että uusi akku pitää ensin saada. Pertzan "löytynyt" akku maksaa
   22 mk eikä kysellä mistä (kyljessä raaputettu tarra "SAHAN TYÖMAA"; harmaa: kuumuus +5, lippu `akku_loytynyt`), uusi
   K-Marketista 45 mk (rehellinen, lippu `akku_ostettu`). Korjaus aukeaa vasta valinnan jälkeen.
1. **Korjaus** (puhu Masalle tai Pertzalle): 3D-peli pelaajan silmin pihalla seisovan romun konepellin alla
   (`horizon_korjaus_game.gd`), kolme vaihetta. Tähtää hiirellä, tartu E:llä tai vasemmalla napilla ja pidä pohjassa.
   **Akku:** kengät auki räikällä miinus ensin, vanha akku maahan, hapettuneet kengät puhtaaksi teräsharjalla, uusi akku
   laatikon päältä telineeseen ja kengät kiinni plus ensin; väärä järjestys kipinöi. **Tulpanjohdot:** neljä irrallista
   johtoa jakajan navoista tulppiin sytytysjärjestyksessä 1-3-4-2 (navat myötäpäivään merkitystä ykkösestä); Q tai oikea
   nappi näyttää jakajan kannen läheltä ja laskee kädessä olevan johdon, väärällä tulpalla kone yskii. **Laturin hihna:**
   väännä laturia kangella ulospäin vetämällä hiirtä, ja kiristyspultti menee kiinni, kun kireys on vihreällä; liian
   kireästä tulee moka, liian löysä vain luistaa. Kolmas moka aloittaa vaiheen alusta. Keskeytys (F pohjassa) säilyttää
   valmiit vaiheet, ja ne näkyvät autossa myös pelin ulkopuolella (uusi akku, johdot paikoillaan). Amikset seisovat auton
   ympärillä ja huutelevat neuvoja, ja Jipe näyttää hallilamppua. Lopuksi Make starttaa ja kone käy, maine +1, ja amikset
   hiovat korin ja vetävät pohjamaalin.
2. **Maalaus** (`horizon_maalaus_game.gd`): pelaaja maalaa auton pihalla vapaalla kädellä. Hiiri osoittaa auton pintaa
   ja maali tulee kursorin alle; näkymiä on viisi (vasen kylki, keula, katto ja konepelti, oikea kylki, perä; A/D tai
   nuolinapit), värejä yhdeksän (klikkaa purkkia tai rulla) ja suuttimia kolme (tussi, spray, maaliruisku; W/S).
   Välilyönti kumoaa viimeisen vedon, E on valmis (vähän maalia vaaditaan), F keskeyttää ja maalit jäävät autoon.
   Lasit, puskurit, valot ja pyörät eivät maalaudu. Amikset katsovat sivusta ja kommentoivat.
3. **Valmis auto**: maalaus jää auton väritykseksi sellaisenaan (kuva tallentuu pelitallennukseen). Masa hyppää rattiin,
   ja sama auto ajaa siitä lähtien liikenteessä Vaalan tiellä ja Kajaanin kaduilla. Maine +2, mielihyvä +6. Pihalla
   Pertzalta saa auton takaisin uutta maalausta varten ("Maalaa uusiksi").

## Normipäiväkirja: tehtävät, onnelliset loput ja legendaariset hetket (O)

- **Tarina** etenee luvuittain järjestyksessä: 1. Arki (Santun hommat ja savusaunan korjaus), 2. Kaisua (Kaisuan tilan työt),
  3. Tynnyrisauna (tarvikkeet, korjaus ja ensilöylyt, #164–#166) ja 4. Vaala (Siitari, Oulujärven lava, kiihdytys); seuraava luku näkyy,
  kun edellinen on tehty, ja sen ensimmäinen rivi vasta, kun Santtu on vihjannut siitä (Kaisua, Tynnyrisauna). Näytöksessä I
  Vaala näkyy luvun 3 jälkeen pelkkänä lukkorivinä ("Mopon avaimet on Santulla. Ne saa, kun Arki, Kaisua ja tynnyrisauna on tehty."). Tarina-sivun yläreunassa on tarinarivi: näytös, kesken oleva luku ja Santun luottamus sanoin (esim.
  "I Paapeli · 1. Arki · Santtu: epäluuloinen"). Vanhassa tallennuksessa, jossa on jo käyty Vaalassa, tekemättömät Paapelin luvut
  näkyvät "(ohitettu)". Tila ja näytökset: [tarinarunko.md](tarinarunko.md). Seuraavaan vaiheeseen vihjataan puheissa (Santtu, Siitarin baarimikko, aidan takana porukka).
- **Santun luottamus** (0–100, alkaa 0:sta, `scripts/luottamus.gd`): Santun päiväarvostelu 1★ −4, 2★ −2, 3★ +3, 4★ +5, 5★ +8;
  häätö lisäksi −4; savusaunan korjaus +5 kerran pelissä; tynnyrisaunan korjaus +5 ja ensilöylyt +8 kerran; Kaisuan ketjun valmistuminen +3 kerran per ketju; EU-hakemus kaikki lohkot oikein +3 kerran; totuus Kaisuan emännälle +3 kerran; onnistunut tervahauta
  +2 ja mestarilitrat (34 l+) +1 kerran päivässä; pontikan osto Korpi-Kallelta −2 kerran päivässä; Santtu huomaa Kallen
  kantokeikan (näkee kuorman tai haistaa savun) −2 kerran päivässä; huumekaupan yliannos −8 ja
  pidätys −10. Lukua ei näytetä: Santun tervehdys ja tarinarivi kertovat sävyn (alle 25 epäluuloinen, 25–49 lämpenevä, 50+ luottaa
  sinuun), ja kun luottamus ensimmäisen kerran nousee 50:een, Santtu sanoo kerran "Sää oot ollu ihan luotettava." Rehellinen
  ansio (vähintään 5 mk, ei Santun hommista, Kaisualta eikä tervasta) +2 kerran päivässä. Mopon avaimiin sitä ei tarvita. Juoru
  (−5) on taulussa ilman kutsujaa.
- **Sivutehtävät:** pontikka, ilmakuvat, Teron kädenveto Pitkässä Tanelissa, Santun viisi tähteä, viina- ja rahakätköt,
  eräjorma (kalaa ja riistaa savustimeen), tikkamestari, pihapingismestari, pummilla lavalle, rasvanappi, rakaleiman kopio,
  nyrkit puhuu (tappelut), kolmiomittaus Vaalassa ja korkit. Retkien legendat (Hanhikivi,
  Manamansalo, kuvakirkon maalaukset, Kuhmon karhukuva,
  Hiidenportti, Pyhäkosken tarinat, Kajaanin linna ja Raatteen Portti, Kalajoen rantafutis) tulevat tiedoksi perillä.
  Lisäksi Teeriniemen kalalampi, Pitkän Tanelin pubivisa, ponkkarin uimakisa, Valentin Vaalan elokuvapäivät, hanttihommat
  ja Kylän tekemisiä (lintu, rönttöset, hedelmäpeli, pajatso, muskelivene, juhannuskokko).
- **Päiväkirjan etusivu (Tilanne):** missä mennään, mitä seuraavaksi ja mitä Santtu, Helena ja Roivainen ajattelevat
  ([tarinan-ohjaus.md](tarinan-ohjaus.md)).
- **Päiväkirja (O)** ei paljasta mitään etukäteen: luku näkyy, kun siihen päästään, vaihe, kun siitä on kuultu, ja
  sivutehtävä, kun siitä on kerrottu. Uusista vihjeistä tulee ilmoitus "Päiväkirjaan tuli uutta". Tehtäväpaikkoja
  päiväkirja ei näytä kartalla: retket lähtevät Vaalan matkakeskuksen taksitolpalta (ks. matkaopas).
- **Onnelliset loput** (päivä päättyy loppukohtaukseen): viinibileet, mökkibileet, savusaunan löylyt, Kesäillan valssi,
  kolmiomittaus. Ilmoitus "ONNELLINEN LOPPU".
- **Legendaariset hetket** (saavutukset, peli jatkuu): savusaunan löylyt, Neittävän Open, Tuparit, lavatanssit, karaokekuningas, kiihdytyksen voittaja, turnajaiskuningas, Mega Mantan kuningas
  sekä retkien legendat. Ilmoitus "LEGENDAARINEN HETKI". Loput-välilehdellä onnelliset loput vasemmalla ja legendaariset
  hetket oikealla, löytämättömät ???. Testi `--scene=paivakirja`.

## Maiseman täyttö: talot (K1–K8)

Vaalan nimettömät OSM-rakennukset saavat oman mallin (`scripts/rakennukset.gd`), jonka tyypin, värit ja mitat
valitsee `scripts/taytto.gd` pohjasta. Täyttö on vain Vaalassa (`vaala.gd`).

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


- **Ammunta:** tähtäys diopterin läpi (FPS): hiiri tai liikenäppäimet tähtäävät, Shift hitaasti, hiiren oikea tai Välilyönti pidättää hengitystä, hiiren vasen tai E laukaisee.
