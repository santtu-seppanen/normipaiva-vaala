# Normipäivä: ohjeet Claudelle

## Dokumentaatio

README on lyhyt esittely. Pelin sisältö (kaikki paikat, tehtävät ja legendat) on tiedostossa `docs/pelin-sisalto.md`,
päivän tilat `docs/tilat.md`, ohjaus `docs/ohjaus.md`, kehitys ja testikohtaukset `docs/kehitys.md` ja lisenssit
`docs/tekijanoikeudet.md`. Uusi ominaisuus kuvataan `docs/`-tiedostoon; README:hen korkeintaan rivi.
Avoimet viat ja puutteet ovat tiedostossa `docs/avoimet-viat.md`.

## Avoimet löydökset

Mikään tiedossa oleva korjaamaton vika tai puute ei saa jäädä vain keskusteluun, agentin raporttiin tai commit-viestiin.

- **Kirjaa ennen kuin lopetat.** Jokainen avoin löydös (testi punaisella, "jäi huonoksi", epävarma syy, tarkistamatta jäänyt
  kohta, hyväksytty pieni puute) kirjataan `docs/avoimet-viat.md`:hen: tunnus (V-nn), alue, oire, syy tai arvaus (merkitse
  arvaus arvaukseksi), toisto (testi tai paikka) ja vakavuus (iso, keski, pieni). Tämä koskee myös aliagentin raporttia: se,
  joka ottaa raportin vastaan, kirjaa sen avoimet kohdat, jos agentti ei ole kirjannut.
- **Lue ennen aloitusta.** Aloittaessasi työn jollakin alueella lue siihen liittyvät rivit; jos korjaat jonkin, poista rivi
  samassa commitissa. Älä poista riviä, ellei vika ole todennettu korjatuksi (testi tai kuva).
- **Hyväksytty puute on silti kirjattava.** "Pieni, hyväksytty" tarkoittaa vain, ettei se estä mainiin vientiä.
- **Älä kirjaa duplikaatteja.** Päivitä olemassa oleva rivi, kun löydät lisätietoa.

## Alueiden aineisto: MML ja laserkeilaus

Kun alue tehdään tai sitä parannetaan, pohjana on oikea aineisto, ei arvio. Käytä laajasti Maanmittauslaitoksen
avointa dataa (CC BY 4.0, Kapsin peili `https://kartat.kapsi.fi/files/`) ja täydennä OSM:llä:

- **Laserkeilaus** (`laser/automaattinen/<vuosi>/<kampanja>/`, .laz, `laspy[lazrs]`): talojen räystäs- ja harjakorkeudet
  ja kattotyypit (`tools/kartta/kajaani.py laser_heights`) sekä puut paikoilleen latvusmallista ja lajit Luken VMI:stä
  (`tools/kartta/tarkka.py`, `kajaani_puut.py`). Vanhemmat kampanjat (esim. Kajaani 2011 ja 2016) näyttävät sittemmin
  puretut talot: purettu rakennus tehdään niiden mukaan.
- **Korkeusmalli 2 m** maastoon, **maastotietokanta** (rakennukset, tiet päällysteineen, pellot, suot, vedet),
  **ortokuvat** ja **3D-rakennukset** (`3D-rakennukset/`, vain osa paikkakunnista), kun niitä on alueelle.
- **Vanhat kartat** aikakauden tilaan: MML:n painetut peruskartat (CC BY 4.0) vanhatkartat.fi:n rajapinnasta
  (`https://vanhatkartat.fi/api/maps?area=<GeoJSON-polygoni>&scale=20k`) ja georeferoidut TIFFit Paitulin Funet-peilistä
  (EPSG:3067, esim. Vaalan lehti 342310 vuosilta 1980 ja 1996, ks. `tools/kartta/LUEMINUT.md`). Kartalla olevat talot,
  joita OSM:ssä ei ole, ovat purettuja; OSM:n talot, joita kartalla ei ole, ovat myöhempiä.
- Kirjaa aineisto, vuosi ja ruudut `tools/kartta/LUEMINUT.md`:hen ja lisenssi `docs/tekijanoikeudet.md`:hen.
- **Kuva ennen laseria:** kun talosta on kuva (aikakauden tila tai muuttumaton talo), kerrosluku ja kattomuoto tulevat
  kuvasta, samoin väri, materiaali, näyteikkunat, ikkunarivit ja kyltit. Laserista otetaan seinän korkeus, jos se sopii
  kuvan kerroksiin, ja kaikki muu taloista, joista ei ole kuvaa. Laserin luokittelu voi erehtyä (liittyvä siipi, puut).
- **Aikakausi sinnepäin:** pelin aika on 90-luku, mutta kartan ei tarvitse olla tarkasti vuoden 1996 tilanne. Kelpaa
  mikä tahansa tila suunnilleen väliltä 1990–2010; valitse se vuosi, josta löytyy parhaiten tietoa ja kuvia (esim.
  2008 kuva tai 2011 laser ennen 1987 ilmakuvaa). Selvästi myöhemmät talot (2010-luvulta alkaen) pudotetaan, ja
  kauan ennen 1990 puretut jätetään pois; tällä välillä puretun talon saa palauttaa, jos siitä on hyvä kuva tai lähde.
- **Esikuvat:** Wikimedia Commonsin rajapinta ja `upload.wikimedia.org` antavat tästä ympäristöstä 429, mutta luokkien
  HTML-sivut (`commons.wikimedia.org/wiki/Category:...`) toimivat ja alkuperäiset tiedostot saa your.org-peilistä
  `https://ftpmirror.your.org/pub/wikimedia/images/wikipedia/commons/<a>/<ab>/<Tiedosto>` (a, ab = tiedostonimen
  md5:n alku; peili on jäänyt jälkeen, uudemmat tiedostot 404). Myös luokkasivut antavat 429 muutaman haun jälkeen:
  pidä väliä. Esikatselukuvat (myös uudet) saa `thumb.wikimedia.org/wikipedia/commons/thumb/<a>/<ab>/<Tiedosto>/1280px-
  <Tiedosto>`. Muita lähteitä: Ylen kuvat (`images.cdn.yle.fi/image/upload/c_limit,w_1200/<39-... tai 13-3-...>.jpg`,
  tunnisteet artikkelin HTML:stä), matkailusivut (Visit Kajaani, trip.com), kuntien WMS-palvelujen vanhat ortokuvat
  (Kajaani: `kartta.kajaani.fi/TeklaOGCWeb/WMS.ashx`, vuodet 1939–2021, mm. 1987 ja 2001, EPSG:3067) ja
  rakennushistoria- ja kaavaselvitykset. Katunäkymiä: Mapillary (CC BY-SA, vaatii tunnuksen), KartaView (avoin
  rajapinta, Kajaanissa harva).

## Skriptien lataus

Ei `class_name`-luokkia: skriptit ladataan `preload`:lla (`const MeshBundle := preload("res://scripts/mesh_bundle.gd")`).
`class_name` vaatii editorin luokkalistan (`.godot/`, ei gitissä), joten suoraan ajettuna (`godot ./`) peli ei käänny.

## Minipelien grafiikka

**Ei enää 2D-minipelejä.** Jokainen uusi minipeli tehdään 3D:nä, mieluiten pelimaailmaan siihen paikkaan, jossa se tapahtuu.
Jos se ei sinne järkevästi sovi, sille tehdään oma 3D-paikka. 2D:nä piirretään vain käyttöliittymä ja esineiden pintojen
tekstit ja kuviot (paperi, kortti, leima) tekstuureina.

- **Esikuvat netistä ennen mallinnusta,** kun ulkonäöllä on väliä: Suomi ja 90-luku (esim. halvin Ido, ei yleispönttö).
- **Yksityiskohdat ensin, tehosteita kohtuudella:** tunnistettavat esineet ja oikeat materiaalit (ruuvin ura, teipin kuitu, puun
  syyt, metallin kiilto). Tehosteita saa olla, mutta ei liikaa, ja määrä riippuu tilanteesta (`docs/minipelien-grafiikka.md`).
- **Myös itse peli saa kehittyä:** mieti, onko mekaniikka hyvä ja sopiiko se tilanteeseen, älä vain vaihda grafiikkaa.
- **Lähellä olevat huutelevat ohjeita** (`huutelu.gd`): kuka tahansa kuulolla oleva, ei tietty henkilö. Hänen ei tarvitse näkyä,
  ääni voi kuulua oven tai seinän takaa.
- Toiminnalle on palaute: animaatio, irtoava pala tai roiske ja ääni.
- Tyyli on yhtenäinen pelin muiden minipelien kanssa: lämmin, hieman sarjakuvamainen, selkeät värit.
- Yksi peli kerrallaan, eikä oiota: ota kuvat testikohtauksesta ja katso ne ennen kuin työ on valmis.

### Uusi minipeli: ennen ensimmäistä riviä

Lue tämä osio ja valitse visuaalinen malli ennen koodia (#290 korkkiläpsy tehtiin ensin 2D:nä ilman näitä ja
tehtiin kahdesti uudelleen).

- **Näkyvät hahmot ovat oikeita 3D-hahmoja** (`Looks.make`, animaatiot kuten `Crouch_Idle`, `Interact`), ei
  2D-piirrettyjä. Myös vastustaja ja pelaajan oma hahmo tai kädet.
- **Mallin valinta, järjestyksessä:** (1) pelimaailmassa 3D:nä oikeassa paikassa, jossa toiminta tapahtuu (esim.
  `korkki_game.gd` Vaalan lavan pihalla, `rasvanappi_hall.gd`): paikka, valo ja paikalla olevat hahmot tulevat
  pelistä; (2) oma 3D-lavastus, jos peli ei maailmaan järkevästi sovi (`kolmio_kohtaus.gd`, `lava_game.gd`). Kolmatta
  vaihtoehtoa ei ole: myös pöydän pinta ja laite lähikuvassa ovat 3D:tä. Älä sekoita: 2D-kulissi ja 3D-hahmo päällekkäin
  antaa ristiriitaisen perspektiivin ja valon.
- **Ruudun päällä vain käyttöliittymä:** mittarit, tilanne, kerronta ja näppäinohje. Näppäinohje `hint_bar.gd`:llä
  (`_keys.set_text`) ja näppäimet asetuksista (`Settings.cap`, `Settings.pair`), ei kovakoodattuja kirjaimia eikä omaa
  ohjelaatikkoa. Kerronta (tulos, pisteet) laatikossa, puhekupla vain hahmon repliikille ja osoittaa puhujaan.
- **Kamera rajataan pelin mukaan, ja rajaus lasketaan,** ei arvata. Pointti on itse peli: toiminnan kohde (pino, kortit,
  lauta) on keskellä ja isona, ja hahmot saavat rajautua reunoilta (kädet ja polvet riittävät). Projisoi kohteen keskusta
  ja reuna (`Camera3D.unproject_position`) ja valitse paikka, jossa kohde osuu haluttuun kohtaan ja kokoon (esim.
  `korkki_game.gd _frame_cam`: pino y 0,6, korkki n. 90 px). Etualan hahmo ei saa peittää toimintaa.
- **Pienet esineet näkyviin:** toiminnan kohde (korkit, nappi, kortti) on ruudulla vähintään noin 40 px; tarvittaessa
  kamera lähemmäs toiminnan hetkellä tai esine hieman oikeaa isompi.
- **Kuvaa jokainen vaihe** (aloitus, toiminta, tulos, loppu), suurenna toiminnan kohde ja hahmot, ja ota kuvat uudelleen
  viimeisen muutoksen jälkeen. Näytä kuvat käyttäjälle ennen mainiin vientiä.

## Kyltit

Seinillä, ovissa, lavoilla ja rakennuksissa olevat tekstit ovat kylttejä: taustalevy ja reunus (`B.sign_plate`) tai
banderolli kankaana, ei irrallisia Label3D-tekstejä seinän pinnassa tai ilmassa. Irrallinen Label3D sopii vain
puhekupliin, nimiin ja pelin ohjeteksteihin (esim. "ULOS"-merkki lattiassa).

## 3D-esineet ja visuaalinen työ

- **Hae oikea esikuva ennen mallinnusta.** Kysy kuva tai kuvaus, jos et tiedä varmasti, miltä esine näyttää
  (esim. lihapiirakka: uppopaistettu, halkaistu kuin simpukka, puoliskot kiinni takareunasta). Vertaa malliin.
- **Esine, joka syödään, rikotaan tai leikataan, rakennetaan umpinaisista paloista**, joista jokaisella on oma
  päätypinta (kuten nakki lieriöistä). Älä leikkaa onttoa kuorta varjostimella: leikkauksesta näkyy ontto sisus,
  ja sen paikkaaminen on hankalaa.
- **Kuvaa kaikki tilat, älä vain yhtä.** Kun esine muuttuu (haukut, vauhti, rikkoutuminen), ota kuva jokaisesta
  vaiheesta ja kokoa ne yhdeksi vertailukuvaksi. Rajaa ja suurenna pieniä esineitä: virheet eivät näy kokonaisesta
  ruudusta.
- **Tunnista ennen kuin korjaat.** Jos kuvassa on jotain outoa, värjää epäillyt osat hetkeksi selvillä väreillä
  (magenta, syaani, vihreä) ja katso, mikä osa se on.
- **Kolmas korjaus samaan ongelmaan = vaihda lähestymistapaa.** Jos paikkaus tuo aina uuden virheen, yksinkertaista
  (esim. suora leikkaus kaarevan sijaan) tai rakenna toisin. Älä kasaa korjauksia korjausten päälle.
- **Sisällöt sovitetaan säiliöön laskemalla**, ei kiinteillä koordinaateilla (esim. täytteiden korkeus kannen
  alapinnan alle sen kulman mukaan), muuten ne pistävät läpi, kun säiliötä säädetään.
- **Älä sano "toimii", ennen kuin olet katsonut suurennettua kuvaa.** Kerro rehellisesti, mikä on vielä huonosti.
- Tekniset sudenkuopat: SurfaceTool-pistevärit tarvitsevat `vertex_color_is_srgb = true`, ja peilatussa
  geometriassa kolmioiden kiertosuunta kääntyy (valitse se normaalin mukaan).

## Hahmojen asennot ja kalusteet

Toistuvia virheitä: jalat solmussa, sormet ja ranteet väännetty, raajat kulkevat kappaleiden läpi, hahmo istuu 180°
väärään suuntaan ja kalusteen osat (penkin tolpat ja rimat) osoittavat eri suuntiin.

- **Vasen ja oikea ovat peilikuvia.** Kämmenen tai jalkaterän asento lasketaan yhteisellä apufunktiolla
  (`pose.gd palm_down`/`palm_on`, parametri `left`: vasen kierretään sormiakselin ympäri 180°), ei omalla kannalla.
  Sormet osoittavat kyynärvarren jatkeena, eivät kyynärpäätä kohti.
- **Raaja, joka nojaa johonkin (vatsa, reisi, penkki), sovitetaan pintaan laskemalla** paistetusta verkosta
  (`pose.gd limb_points`, `top_y`): nivelet olkavarren ja kyynärvarren mitan päähän ja hihan paksuuden verran
  pinnan yläpuolelle (esim. `janttu.gd _place_props`). IK:n pole on vain vihje, ei takuu siitä, ettei raaja mene läpi.
  Tarkista rako numeroina pitkin raajaa (luun korkeus vs. pinta), ennen kuin otat kuvia.
- **Kallistukset ja suunnat johdetaan yhdestä vektorista.** Kalusteen kaikki kallistuvat osat lasketaan samasta
  kallistuksesta (`janttu.gd _build_bench`: tolpat ja rimat), ei erikseen arvatuilla etumerkeillä. Hahmon suunta
  otetaan istuimen tai sängyn etusuunnasta; kirjaa koodiin, mikä akseli on etu (esim. "-Z = penkin etupuoli").
- **Asetelmasta kuvat edestä, päädystä ja ylhäältä.** Päätykuva paljastaa kallistusten etumerkit ja ylhäältä näkyvät
  jalkojen risteys ja istumissuunta. Läpimeno, väännetty ranne tai väärä suunta on aina FAIL.
- **Kiinteät esineet eivät mene toistensa sisään**: vartalo ei pöytään, jalkaterä ei portaaseen, lattiaan tai maahan,
  sääri ei tukkiin, käsi ei vartaloon eikä hahmo toiseen hahmoon. Ennen kuin asetelma on valmis, aja automaattinen
  läpimenotarkistus (`tools/testit/asento.gd Asento.solids`, osana `--scene=asennot`); yksikin läpimeno on vika.
  Poikkeus: tarkoituksellinen sisäkkäisyys on sallittu (pää painuu pehmeään kassiin tai tyynyyn): merkitse pehmeä osa
  `set_meta("pehmea", true)` ja kirjaa koodiin, miksi.
- **Sylinterin muotoinen esine käteen** (tölkki, pullo, muki, kuppi) otetaan `Ote.hold`:lla (`scripts/ote.gd`,
  `docs/ote.md`): sormet sovitetaan esineen pintaan ja `pysty` pitää sen pystyssä ranteen, kyynärvarren ja kyynärpään
  liikeradoissa. Ei `attach("hand_r", ...)` -kiinnitystä, jossa sormet jäävät animaation asentoon.
- **Nivelet ihmisen liikelaajuuksissa** (`scripts/nivelet.gd`, `docs/nivelet.md`): IK, otteet ja ohitukset rajataan
  automaattisesti, mutta asento suunnitellaan niin, ettei rajausta tarvita (aja `NIVEL_LOKI=1`, NIVELRAJA-rivit = vika
  asennon koodissa). Vain muusiksi menneellä hahmolla (alle jääminen, putoaminen) `vapaat_nivelet = true`.
- **Kun ajettava kone muuttuu, tarkista kuskin istunta.** Lantio istuimen pinnassa, kengänpohjat lattiassa, kädet ratissa ja ohjaimissa,
  ei läpimenoja: mittaa ja kuvaa pelin omalla kuskilla (`tools/testit/kuskit_kuvat.tscn`; uusi kone lisätään sen luetteloon).
- **Mittaa pinnasta, ei luista.** Jalkapohjan, käden ja vartalon etäisyys pintaan mitataan paistetun verkon pisteistä
  (`pose.gd limb_points`): nilkkaluu voi olla pinnan yllä, vaikka jalkaterän etuosa on pinnan sisällä.
