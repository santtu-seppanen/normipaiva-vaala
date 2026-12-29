# Sisätilat: pinnat, kalusteet ja taso

Sisätilojen tavoitetaso on Vaalan kämpät (`scripts/kamppa_interior.gd`): pinnoilla on materiaali (kuvio, syy, sauma, kuluma), huonekaluilla
oikea muoto, seinissä ikkunat, ovet ja listat, eikä mikään ole pelkkä yksivärinen laatikko.

## Kirjastot

| Tiedosto | Sisältö |
|---|---|
| `scripts/kalusteet.gd` (`K`) | Materiaalit (puu, kangas, tapetti ja seinä, lattia, emali, kromi, lasi, hehku) ja kodin kalusteet |
| `scripts/sisustus.gd` (`S`) | Julkisten tilojen kuori (huone, seinä aukkoineen, listat), ikkunat, ovet, verhot, myymälän, aseman ja viraston kalusteet |
| `scripts/myymala.gd` (`Myymala`) | Kaupan kalusteet: hyllygondolit, kylmähylly, pakasteallas, hedelmähylly ja vaaka, kassatiski, telineet, kärryt, korit, tupakkakaappi, lehtihylly, pullonpalautus, Veikkaus-piste |
| `scripts/tavarat.gd` (`Tavarat`) | Hyllytavarat: tuotteet (purkit, paketit, pussit, pullot, rullat) MultiMeshinä ja etiketit varjostimella (`shaders/tuote.gdshader`), satoja pakkauksia muutamalla piirtokutsulla |
| `scripts/ravintola.gd` (`Ravintola`) | Baarien ja ravintoloiden kalusteet: tiski, jakkarat, hanat, pullo- ja kylmähylly, pöydät ja pöytätavarat, tuolit, seinäpenkki, lava, kaiuttimet, mikrofoni, valokisko, peilipallo, liitutaulu, tikkataulu, taulut, neonkyltti |
| `scripts/soittimet.gd` (`Soittimet`) | Sähkökitara, basso ja vahvistin |
| `scripts/elokuvasali.gd` (`Elokuvasali`) | Elokuvateatterin kalusteet: puuistuin- ja putkituolirivit, verhot ja kappa, julisteet, filmikelat ja -purkit, projektorin valokeila ja alakatto |
| `scripts/kipsi.gd` (`Kipsi`) | Kipsi hahmon ranteeseen ihon pinnan mukaan |
| `scripts/liikuntasali.gd` (`Sali`) | Liikuntasalin osat nuorisodiskolle ja salibandylle: pinnat (valoisassa salissa suodatetut varjostimet `shaders/sali_lattia` ja `sali_seina`), kenttäviivat, puolapuut, korit, tulostaulu, patjat, voimistelupenkki, ikkunan rimat, seinävalaisin suojakorissa, salibandymaali (verkko `shaders/sali_verkko`), välinevaraston pariovi, hyppyarkku, pallokärry, ensiapukaappi, säleikkö, torvikaiutin, lattiamoppi sekä `S.Era`:an piirrettävät maila, juomapullo, pallosanko ja kartiot |
| `scripts/kartanosali.gd` (`Kartano`) | 1830-luvun kartanon sali (Karolineburg): kuori listoineen (empireseinä `shaders/empireseina`: liimamaali, meanderiboordi, köynnösfriisi, peilipaneeli), ikkunat smyygeissä verhoineen ja kappoineen (maisema pelin kellon mukaan, `shaders/kartanomaisema`), pariovi, pyöreä kaakeliuuni (`shaders/pyorokaakeli`), muotokuvat ja maisemamaalaus (`shaders/muotokuva`), varjokuvat, peili, lampetit, kynttelikkö, kaappikello, pöytä liinoineen, empiretuoli, penkki, senkki, kattaukset ja matto (`shaders/matto`) |
| `scripts/vaantobaari.gd` (`Vaantobaari`) | Kädenväännön baarin osat Pitkän Tanelin mukaan: umpinainen kuori ilman törmäyksiä (lankkulattia, ruskea pystylauta, himmeä paneelikatto palkkeineen, listat, varjokuori auringon tielle), seinäpenkki nahkapehmusteella, pylväs, katuikkuna huurrelasilla, laskosverholla ja ikkunalaudalla (sävy kellosta), lyhty, vihreä riippuvalaisin, puujakkara, pokaalihylly, mainospeili, kyltin taustalauta ja kassakone |
| `scripts/radiostudio.gd` (`R`) | Paikallisradion studion osat: reikälevymateriaali (`levy_mat`, katto ja seinäpaneeli, reiät suodatettu `fwidth`:llä), upotettu kattovalaisin, tumma nauhaikkuna kaihtimineen ja ikkunalautoineen, rima- ja kiilavaahtopaneelit, torinäkymä ikkunan taakse (`tori`: Raatihuoneentorin talot, puut, kojut, autot, pilvet ja taivas valaisemattomana kulissina), levysoitin (pyörivä levy ja kääntyvä äänivarsi), mikseri (liu'ut ja VU-neulat), laitepino (CD-soitin ja kaksi kasettidekkiä), studiopuhelin luureineen ja kierrejohtoineen, mikrofoni nivelvarressa, kuulokkeet, lähetyslista, levykortisto, kasettirivi, sinkkupino, levyhylly LP-selkineen, levynkansi, lattiateline, kelanauhuri kärryllä, tarkkailukaiutin ja toimistotuoli. Pelin liikuttamat osat palautetaan metatietoina (`levy`, `varsi`, `liuut`, `neulat`, `cd_valo`, `kuuloke`, `valo`) ja merkitään `liikkuu`. |
| `scripts/saunahuone.gd` (`Saunahuone`) | Saunojen huoneosat (`shaders/sauna_pinta.gdshader`: kuusipaneeli, pieni laatta märkine kohtineen, höylätty lauta): seinä aukkoineen, kaatolattia, lattiakaivo, kiuaskivet kekona, sähkökiuas suojakaiteineen, puukiuas savupiippuineen (`puukiuas`: luukku kierrejousikahvoineen, tuhkalaatikko, kivitilan tangot), kiulu, mittarit, tiimalasi, valaisin, venttiili, selkäharja, ikkuna ja lasiovi. Käyttäjät: naisen sauna (`loyly_game.gd`) ja Paapelin mökin sauna ja pesuhuone (`mokki_interior.gd`) |
| `scripts/olohuone.gd` (`Olohuone`) | Naisen olohuone 90-luvun alun asussa Rasvanapin esteiden (`OBST`) sisään rakennettuna, ilman törmäyksiä ja hehkuvia pintoja (huone pimennetään): kuori (lakattu lautalattia, kukkaraitatapetti, boordi, listat, matala etuseinä), raollaan oleva peiliovi eteiseen, ikkuna yömaisemalla, kukkaverhot ja kappa, patteri, itämainen matto hapsuineen, mäntyinen TV-taso (kuvaputkitelevisio, kaiuttimet, vahvistin ja videot, vaatepinot), pähkinäpiano ja jakkara, kirjahylly, valkoinen kaakelitakka puukoreineen, ruokailuryhmä, tweed-sohva, arkku, messinkinen jalkalamppu, jukkapalmu, rahi, ryijy, taulut, seinälautaset ja kello |
| `scripts/naisen_koti.gd` (`Koti`) | Saman kodin keittiö sekä kuisti ja eteinen kolmiomittauksen kohtauksiin, ilman törmäyksiä. `Koti.keittio(juuri, liina)`: tupakeittiö (mäntyiset kehysovikaapit, rosterinen tiskipöytä syvennettynä altaana, 80-luvun liesi ja liesikupu, jääkaappikomero, kaakeli sinisellä koristerivillä, ikkuna ruutuverhoineen), pitkä pöytä vahakankaineen ja aamukahvin kattaus, pinnatuolit, astiakaappi, puusohva, räsymatto. `Koti.kuisti(juuri, poyta, sarana, kyltti)`: punamullattu peiterimajulkisivu, harkkosokkeli, valaistut ikkunat verhoineen, portaat kaiteineen, lippa ja kukka-amppeli, piha polkuineen ja kukkapenkkeineen, eteinen naulakkoineen ja ikkunallinen ulko-ovi saranasolmussa (palautetaan kohtaukselle). Pöytien pinnat ja oven sarana annetaan kutsussa, koska kohtaus laskee lahjat ja kupit niihin |
| `scripts/sotilaskoti.gd` (`Sotilaskoti`) | Sotilaskodin salin osat: kuori (vinyylilaatta ja henkilökunnan puolen klinkkeri, mäntypaneelinen takaseinä, punatiili- ja slammatut tiiliseinät, lautakatto palkkeineen; suodatettu varjostin `shaders/sotku_huone`: tiili, ponttilauta, laatta), loisteputkikattovalaisin, takaseinän keittiön luukku ja keittiö sen takana, kuppihylly, tavarahylly (`S.avohylly` ja `Tavarat`), linjaston runko (kehys ja peilit, sokkelisyvennys, teräskansi, tarjotinkisko kannakkeineen, henkilökunnan puolen hyllyt), takatiski, ruokapöytä kattauksineen, postikorttiteline ja astianpalautuskärry |
| `scripts/vaalisali.gd` (`Sali`) | Kunnantalon sali vaalihuoneena: umpinainen kuori ilman törmäyksiä (mosaiikkiparketti `shaders/sali_lattia`, maalattu lasikuitutapetti ja lakattu mäntypaneeli suodatetulla varjostimella `shaders/vaalisali_seina`, reikälevyalakatto ja loisteputkivalaisimet `radiostudio.gd`:n osista, sileä otsalevy katon etureunassa pelin kameraa varten), kolme oikeaa ikkuna-aukkoa (kiinteä ruutu ja tuuletusikkuna, ikkunalauta, kukka, verhot tangossa), matala levypatteri, avoin laakaovi karmeineen ja käytävän pätkä naulakoineen, ruskapiha ikkunoiden takana (`maisema`: nurmi, hiekkakäytävä, tie, sänkipelto, koivut, kuuset, pensaat, aita, pihavalot, puistonpenkki, lipputanko, metsänreuna, pilvet ja taivas valaisemattomana kulissina), Suomen lippu lattiajalassa ja pöytälippu (`lippuverkko`), keksitty kunnanvaakuna, raanu, lautakunnan pöytä etulevyineen ja vihreä verka helmoineen, avoin vaaliluettelo, sinkitty peltiuurna (kansi, rako, niitit, kahvat, salpa, riippulukko, sinetti), äänestyskoppi (mäntyrunko, levyseinät, kirjoitushylly, kynä narussa, ohjelappu, otsalauta, verhotanko) ja sen laskosverho pelin liikuttamaan solmuun, jonotolppa ja punainen köysi sekä `S.Era`:an piirrettävä termospullo. Pelin vakiot ja kyltit ovat pelin skriptissä. |
| `scripts/kirkkosali.gd` (`Kirkko`) | Kahden kirkkosalin osat. Yhteiset: kirkkopuu-pinta (`puu`, `maalattu`, `hirsipinta`: lauta, syyt, oksat, kulunut maali, halkeamat, roiskemaalattu seinän alaosa), `kudos`, `Kooste` (osat materiaaleittain yhteen verkkoon huoneen mitoissa), `kynttila`, `avoin_kirja`. Vaala: `vaala_kuori` (tiiliseinät, paneelikatto, ristikot, kattoikkunanauha, sivukäytävä, auringon rajaus), `teraspenkki`, `alttaripoyta`, `liimapuuristi`, `alttarikaide`, `lukupulpetti`, `pallokynttelikko`, `virsitaulun_kehys`, `urkujulkisivu`, `soittopoyta`, `urkupenkki`, `nuottikaappi`, `seinaryijy`, `koivunoksa`. Paltaniemi: `kuvakirkon_kuori`, `maalausseina`, `kaari_ikkuna`, `kuvakirkon_penkki`, `kuvakirkon_alttari`, `obeliski`, `kuoriaita`, `saarnastuoli`, `rokokookehys`, `seinasoikio`, `rautalampetti`, `lankkuovi`; veistokset `akantus`, `kierukka`, `simpukka`, `uurna` |
| `shaders/kirkkopuu.gdshader`, `kirkkolaatta.gdshader`, `kirkkomatto.gdshader` | Suodatetut pinnat isoon saliin: lankku ja maalattu hirsi, vahattu laatta laskettuine salin heijastuksineen, neulehuopa ja kalanruotomatto |
| `tools/kuvakirkko_kuvat.py` (+ `.c`) | Tekee kuvakirkon maalaukset (`assets/paltaniemi/maalaukset/`) Museoviraston valokuvista: suoristus, valkoisen laudan normalisointi, taustan rajaus. Käyttö ja kuvien tunnisteet tiedoston alussa |
| `tools/kuvakirkko_maalaukset.py` | Piirsi vanhan piilokuvapelin maalaukset (`assets/paltaniemi/*.jpg`, `soikio_*.png`) ja friisin; peli ei enää käytä tauluja |
| `scripts/teatterilava.gd` (`Lava`) | Näyttämön osat: laskostettu verho ja esirippu (`verho`, `esirippu`), hirsitupa- ja metsäkulissit kehikkoineen (`tupa`, `metsa`, `kuu`), tuvan irtolavasteet (uuni, pirtinpöytä, keinutuoli, rukki), köysirivi vyyhteineen, inspisientin pöytä, rekvisiittapöytä ja -esineet, ukkospelti, pukurekki, valonheitin ja katsomo. Varjostimet `shaders/nayttamo_lattia`, `nayttamo_verho`, `tupakulissi`, `metsafondi`, `kuukulissi`, `koysi` ja `ukkospelti` |
| `scripts/jaahalli_osat.gd` (`Osat`), `jaahalli_katsomo.gd` (`Katsomo`), `jaahalli_kone.gd` (`Kone`) | Jäähallin kuori pelti- ja harkkoseinineen, pilarit, ristikkokatto, ilmastointiputket ja lamput, konetalli, jään materiaali (`shaders/jaahalli_jaa`: merkinnät, luistimen jäljet, hoidettu jää ja valaisinten heijastus), suodatetut pinnat (`shaders/jaahalli_pinta`), sumulautat (`shaders/jaahalli_sumu`), laidat vedettynä profiilina, pleksit, laitaovet, maali, tulostaulun kehys, 12 keksittyä mainosta (`mainosrivi` jakaa ne vapaisiin väleihin), taittoistuin, betonikatsomo kaiteineen, vaihto- ja toimitsija-aitiot, yläparvi, kahvio ja jäänhoitokone |
| `scripts/kirjastoauto_osat.gd` (`Osat`) | Kirjastoauton sisätila kirjahyllypeliin: laminaattiseinät ja huopa-alaosa alumiinilistoineen, reikäpaneelikatto, kattoluukku, valaisinkotelot, urakumimatto, puinen hylly viistoin päädyin ja alakaappeineen, lainaustiski esitelokeroineen ja avoimine jalkatiloineen, korttilaatikko, leimasin ja leimasintyyny, yläkaappi, villatakki, kupera peili, vinyylipenkki, lehtihyllyt, takaikkuna, taitto-ovi porraskuoppineen, kaidetangot, teräksinen kirjahylly ja ohjaamo. Pinnat ja maisemakulissi `shaders/kirjastoauto_pinta` |
| `scripts/sotilasteltta.gd` (`Teltta`) | Kahdeksankulmaisen puolijoukkueteltan sisus (Ø 5 m, räystäs 1,05 m, huippu 2,85 m, samat mitat ja sävy kuin `retki_varuskunta.gd _build_teltta`): kangas laskoksineen, saumoineen, vahvikkeineen ja liepeineen (`shaders/telttakangas.gdshader`), nauhoin suljettu oviaukko, keskisalko ja seinätolpat, maapohja (`shaders/telttamaa.gdshader`) ja havut, kuivausnarut vaatteineen, rynkyt, reput, kypärät, maiharit, pakit ja kenttäpullot; `kamina`, `kaminapinta`, `hormi`, `luukun_kansi`, `venttiili`, `hiillos` (väri ja hehku pelin ohjauksessa), `makuupaikka` (alusta ja makuupussi mitatun vartalon mukaan), `lyhty`, `halko`, `halkopino`, `ammuslaatikko`, `sytyke` |
| `scripts/tiskipoyta.gd` (`Tiskipoyta`) | Mökin tiskipöytä lähikuvaan: rosterinen allas pyöristetyin kulmin, ylivuoto, tulppa ja helmiketju, uritettu valutustaso, puutaso ja alakaapit, yksiotehana, vesi ja vaahto (`shaders/tiskivesi.gdshader`), laatoitus ja paneeli (`shaders/tiskiseina.gdshader`), ikkuna järvimaisemalla (`shaders/tiskimaisema.gdshader`), kappa, pelargonia, yläkaappi, kuivauskaappi ritilöineen, tiskiainepullo (keksitty SÄIHKY), sieni, pyyhe, patalappu ja harjapurkki; `astia` (ontto lautanen, muki, kattila, lasi), `tahra`, `harja` ja `heijastus` (huoneen heijastus metalleihin) |
| `scripts/mokkikoti.gd` (`Koti`) | Mökin osat: lasiovi, kappaverho, sisäikkuna, keittiön kehysovet ja vetimet, syvennetty tiskipöytä, liesikupu, leipälaatikko, mikro, mukihylly, pyyhkeet, kalenteri, kattaus, vuodesohva, viltti, kaakeliuuni, kuvaputken palava ruutu, luonnonkivitakka tulipesineen ja animoitu tuli, halkoverkko ja -kori, kerrossänky, kasettiradio, pöytävalaisin, kengät ja hatut. `Koti.yhdista` yhdistää emali- ja kromiosat sekä `K.puu`-laatikot lohkoittain (`S.yhdista` jättää puupinnat erillisiksi) |

Sopimus: kalusteen juuri on lattian tasolla ja keskellä, paikallinen +Z on etupuoli. Seinäesineen takapinta on z = 0.
`S.aseta(huone, kaluste, paikka, etu)` kääntää etupuolen suuntaan `etu`.

- **Lattiat** `K.lattia(laji, v1, v2, koko)`: 0 linoleum, 1 parketti, 2 maalatut laudat, 3 raakalaudat, 4 laatta (kaksi sävyä), 5 terrazzo,
  6 lakattu lankku, 7 kokolattiamatto.
- **Seinät** `K.tapetti(pohja, kuvio, kuvio2, laji, koko, likaa, paneeli_y, paneeli)`: 0 ympyrä- ja 1 kukkatapetti, 2 laudat, 3 maali, 4 kuviolaatat,
  5 tiili, 6 puupaneeli, 7 kaakeli. Alaosan paneeli `paneeli_y` asti, `paneeli_laji` 0 maalattu tai 1 lakattu puu.
- **Kuori** `S.huone(solmu, puolikkaat, korkeus, lattia, seinä, aukot)`: aukot sivuittain `[alku, loppu, alareuna, yläreuna]`. Lattiasta alkavaan
  aukkoon ei tule törmäystä eikä jalkalistaa, joten kulkuaukko on siinä, missä ovi on.
- **Valaisimet seinillä.** Katto puuttuu yläkameran takia, joten kattovalaisin roikkuisi tyhjän päällä.
- **Paljon pieniä esineitä** (pakkaukset, laput, esitteet) kootaan `S.Era`:lla yhteen verkkoon.
- **`S.yhdista(huone)`** rakentamisen lopuksi, ennen hahmoja: saman materiaalin perusmuodot yhdeksi verkoksi. Osa, joka liikkuu tai piilotetaan,
  merkitään `set_meta("liikkuu", true)`.
- **Paikka pelissä.** Huoneet ovat omina taskuinaan 800 m:n ruudukossa lähellä origoa (`main.gd` `*_INT_POS`, x -2000…2000, z 1200…4400). Uusi paikka on vähintään
  900 m kartoista: aja `tools/testit/karttojen_paikat.tscn` ([kehitys.md](kehitys.md), "Karttojen paikat"). Kaukana
  sijainti pyöristyy: 20 km:n päässä 2 mm:iin, jolloin kylttien tekstit, kellotaulut ja ovien lasit katosivat alustansa sisään. Alle 4 km:n päässä
  pyöristys on 0,2 mm. Eri solmuissa olevien kerrosten väliin jätetään silti vähintään 2 mm.
- **Huoneet eivät näy toisistaan:** `S.vain_lahelta(huone)` piirtää huoneen vain alle 300 m:n päästä. `S.yhdista` kutsuu sitä itse.
- **Ikkunoiden taivas ja kellot** seuraavat pelin kelloa: `S.paivita_taivas(ikkunat, S.kello_min(self))` huoneeseen tultaessa.
- **Iso tila tarvitsee suodatetun pinnan.** `K.lattia`- ja `K.tapetti`-varjostimien kuvioita ei suodateta, joten yli 15 metrin päästä ne
  väreilevät ja puupaneelin syyt piirtyvät renkaiksi (moiré). Malli: `shaders/sali_seina.gdshader` ja `sali_lattia.gdshader` (sauman peitto
  `fwidth`:n mukaan kuten `shaders/bricks.gdshader`).
- **Seinän aukot eivät saa olla päällekkäin seinän suunnassa** edes eri korkeuksilla (ovi ikkunan alla): `S.seina` laskee palat aukko
  kerrallaan vasemmalta oikealle (luettu koodista, ei kokeiltu).
- **Läpimenotarkistus ja yhdistetty verkko.** Hahmoa koskettava kapea kappale (käteen otettava tappi, pöydän jalka säärten välissä) jätetään
  perusmuodoksi `S.yhdista`:n ulkopuolelle (oma solmu huoneen juuren vieressä): `Asento.solids` mittaa yhdistetyn verkon syvyyden pystysuunnassa
  ja perusmuodon lähimmästä pinnasta, joten yhdistetty kappale antaa vääriä osumia (V-775). `B.merge_static`-verkkoa ei tarkisteta lainkaan.
- **Hahmo mitataan ennen kalusteita.** Istuma-animaatiossa lantio on noin 0,3 m juuren takana (malli `kartanosali.gd tuoli`, `ISTUJA_Z`), ja
  seisovan hahmon `Idle` on käyntiasento, jossa jalkaterät ovat 0,7 m erillään: tiskin taakse tarvitaan sokkelisyvennys ja vapaa seinä
  kantapään kohdalle. Pinnat saa `Pose.limb_points`:lla kalusteen koordinaateissa.
- **Kaukana origosta oleva huone.** Yli 8 km:n päässä origosta liukuluvun tarkkuus on 1–4 mm (Radio Kajauksen studio oli ennen 39 km:n päässä):
  pystypinnoilla päällekkäisten osien väli on vähintään 5 mm, muuten ne värisevät. `minihuoneet_kuvat` kuvaa huoneen origossa eikä
  paljasta tätä, joten kerrokset katsotaan pelin omista kuvista (`aja.sh scene kajaus`).
- **Pelin liikuttamat osat ja kyltit.** Osat, joihin peli viittaa (pyörivä levy, liu'ut, viisarit), ja `B.sign_plate`-kyltit merkitään
  `set_meta("liikkuu", true)` ennen `S.yhdista`-kutsua, muuten yhdistäminen vapauttaa ne. Vanhoihin kyltteihin ei kosketa: uudet seinätavarat
  sijoitetaan kyltin `width`- ja `height`-metatiedoista laskien (malli `kajaus_game.gd _build_room`).
- **Esteet ja kalusteet.** Kun pelin törmäykset tulevat suorakaiteista (`OBST`), kalusteet rakennetaan niiden sisään ja kuvatesti mittaa sen:
  `minihuoneet_kuvat --vain=olohuone --lapi` tulostaa rivin `ESTEET olohuone: 0 ylitystä` (yli 3 cm:n ylitys on `TESTI VIKA`).
- **Umpinainen halli kartan vieressä.** Pelin aurinko paistaa katon läpi läikkinä, kun varjon kaskadit loppuvat: sammuta se pelin ajaksi
  (`jaahalli_game.gd _auringot`, palautus `_exit_tree`ssä) ja anna kameralle oma ympäristö (`_env`), jota myös kuvatesti käyttää.
  Compatibility-piirto ottaa kappaletta kohti enintään kahdeksan valoa, joten isossa hallissa valoja on samassa kerroksessa enintään niin monta.
- **`Muoto.levy`:** reunan pyöristys ei saa olla suurempi kuin kulman säde, muuten päädyn kehä leikkaa itsensä ja pääty jää auki.
- **Lavastus omassa maailmassaan (SubViewport).** `minihuoneet_kuvat --vain=keittio --lapi` ajaa kolmiomittauksen kaikki seitsemän tilannetta
  (keittiö, kuisti, ovi kiinni, lahjat pöydällä ja kolme väärää ovea) pelin kamerasta tekstien kanssa ja ilman sekä lisäkameroista, jotka
  asetetaan lavastuksen (`_stage`) lapsiksi.
- **Kamera seinän takana.** Kun pelin kamera on huoneen ulkopuolella (vaalihuoneen etuseinä z 2,8, kamera z 4,3), se seinä on yksipuolinen
  nelikulmio (`QuadMesh`, pinta huoneeseen) ja siihen kiinnitetään vain yksipuolisia pintoja: laatikkotaulut näkyisivät kamerassa takaapäin.
- **Varjot ilman aurinkoa.** Kattovalo on `DirectionalLight3D` suoraan alas, eikä katto heitä varjoa: kalusteiden alle tulee pehmeä varjo, mutta
  listat ja kyltit eivät piirrä seiniin viiruja. OpenGL lisää varjostavan valon sRGB-arvoina, joten voimakkuus valitaan piirtotavan mukaan.
- **Tiskin takana seisovat.** `Idle`-asennon jalkaterät ovat 0,7 m erillään, joten sotilaskodin linjastossa on henkilökunnan puolella
  sokkelisyvennys.
- **Yhdistetty verkko läpimenotarkistuksessa.** `Asento.solids` antaa samalle kalusteelle saman tuloksen perusmuotoina ja `S.yhdista`:lla
  yhdistettynä: verkko jaetaan yhtenäisiin osiin, ja piste on sisällä, kun siitä mennään pinnasta ulos vähintään viidessä kuudesta
  suunnasta. Syvyys on lyhin matka ulos. Ontto kappale (teltta, huoneen kuori) ei ole läpimeno. Kalusteita ei tarvitse enää
  pitää erillään tarkistuksen takia. Yksikkötesti: `aja.sh --headless tscn tools/testit/asento_verkko.tscn`.
- **`S.ovi`:n vuorilauta.** Karmin ja vuorilaudan välinen sentin porras piirtyy parin metrin päästä katkoviivana oven yläreunaan; olohuoneen
  omassa ovessa vuorilauta ulottuu aukon reunaan asti (`olohuone.gd`).
- **Aurinko ja pelialue.** Kun minipelin huoneeseen avataan oikeita ikkuna-aukkoja, aurinko piirtää lattiaan valolaikkuja. Jos ne osuvat
  pelialueelle (valkoinen pallo, kortit), ikkunan ulkopuolelle tulee varjolevy (`SHADOW_CASTING_SETTING_SHADOWS_ONLY`, esim.
  `salibandy_game.gd _build_hall`); maisema lasin takana on valaisematon ja näkyy yhä.

## Tehdyt ja tekemättömät

| Tila | Taso |
|---|---|
| Kämpät (Kiertotie, Gasthaus, asema, Kajaani), mökki | valmis (mallitaso) |
| Apteekki, rautatieaseman odotussali, K-Market | valmis |
| Siitarin sali, hotellin aula ja huone 12 | valmis |
| Kasarmin tupa 104 ja käytävä, urheilutalon nuorisodisko ja salibandysali (`salibandy_game.gd`, sama sali) | valmis |
| Pitkä-Taneli, Domino, Marilyn, Kympin paikka, Titty Twister, Asemanbaari | valmis |
| Kädenväännön baari, nurkka Pitkästä Tanelista (`bar_game.gd`, osat `vaantobaari.gd`) | valmis |
| Radio Kajauksen studio (aamun toivekonsertti, `kajaus_game.gd`, osat `radiostudio.gd`) | valmis |
| Naisen olohuone Vaalassa (Rasvanappi, lettukisa, räsytuppi, karaoke-ilta; `rasvanappi_hall.gd` `_build_living`, osat `olohuone.gd`; iltakisojen televisio, mikki, jakkarat ja valot `ilta_room.gd`) | valmis |
| Naisen keittiö, kuisti ja eteinen (kolmiomittaus: ovi, väärä ovi ja aamu; `kolmio_kohtaus.gd` `_build_kitchen`, `_build_porch`, osat `naisen_koti.gd`) | valmis |
| Hoikankankaan sotilaskodin sali ja linjasto (`sotku_game.gd`, osat `sotilaskoti.gd`) | valmis |
| Vaalihuone, kunnantalon sali (vaalihuoneen vahtimestari, `vaalihuone_game.gd`; huoneen osat `vaalisali.gd`) | valmis |
| Vaalan kirkon sali, kevätjuhla ja Suvivirsi (`suvivirsi_game.gd` `_build_stage`, `_pew`; huoneen osat `kirkkosali.gd`) | valmis |
| Paltaniemen kuvakirkko, retkikohde (`retki_paltaniemi.gd` `_build`, `_pew`, `sisalta`; huoneen osat `kirkkosali.gd`, holvi ja maalaukset `kuvakirkon_holvi.gd`) | valmis |
| Kaupunginteatterin näyttämö, katsomo ja sivunäyttämöt (`teatteri_game.gd`, osat `teatterilava.gd`) | valmis |
| Jäähalli (jäänhoitaja, `jaahalli_game.gd`; hallin osat `jaahalli_osat.gd`, katsomo ja aitiot `jaahalli_katsomo.gd`, kone `jaahalli_kone.gd`) | valmis |
| Kirjastoauton sisätila (`kirjastoauto_game.gd`; auton osat `kirjastoauto_osat.gd`) | valmis |
| Puolijoukkueteltta, kipinävuoro (`kipina_game.gd` `_build_tent`, `_build_stove`, `_build_logs`, `_build_crate`, `_build_sleepers`; osat `sotilasteltta.gd`, istuva vahti `kipina_vahti.gd`) | valmis |
| Mökin tiskiallas, tiskipelin lähikuva (`tiski_game.gd` `_build_scene`, `_make_dish`, `_build_brush`; osat `tiskipoyta.gd`) | valmis |
| Paapelin mökki: tupa, keittiö, ruokailu, eteinen ja makuuhuone (`mokki_interior.gd`; osat `mokkikoti.gd`, PA-laitteet `keikkakamat.gd`) | valmis |
| Paapelin mökin pesuhuone ja sisäsauna (`mokki_interior.gd` `_build_bath_sauna`, `_build_sauna`, `_saunan_ylaosat`, `_suihku`, `_penkki`; osat `saunahuone.gd`): paneeli, kivilaatoitus, laattalattia ja kaivo, rimalauteet, puukiuas, termostaattihana ja käsisuihku, laattasokkeli, pesupenkki. Testi `tscn tools/testit/mokki_sisa_kuvat.tscn --vain=sauna` | valmis |
| Naisen sauna, kerrostalon sähkösauna (löylykisa, `loyly_game.gd` `_build_huone`, `_build_ovi`, `_build_kiuas`; osat `saunahuone.gd`). Testi `tscn tools/testit/saunahuone_kuvat.tscn` (kuvat ilman hahmoja, läpimenot alussa, heitossa, paossa ja ovella) | valmis |
| Kirjasto, ATK-luokka, taidemuseo ja putkahuone | valmis |
| Karolineburgin sali (illalliset 1830-luvulla, `karolineburg_game.gd` ja `kartanosali.gd`) | valmis |
| Hotelli Valjus (aula ja huone 214), linja-autoasema | valmis |
| Kino Sisu, Kino Kalevala, bändikämppä | valmis |
| Minipelien, retkien ja kohtausten huoneet | tekemättä, lista alla |

### Tekemättömät huoneet

Nämä huoneet on rakennettu suoraan minipelin tai kohtauksen skriptiin laatikoista (`B.boxm`) ilman kalustekirjastoja. Kartoitettu 2026-12-24
koodista ja vanhoista testikuvista. Tärkeimmät ensin: huoneet, jotka täyttävät ruudun koko pelin ajan ja ovat pelkistetyimpiä.

| Huone | Koodi | Testi (`aja.sh scene …`) | Mitä puuttuu |
|---|---|---|---|
| (ei tällä hetkellä yhtään) | | | |

Titty Twisterin kabinetti (`kabinetti*.gd`) ei ole listalla: tanssijan kädet ja esitys ovat eri työn alla.

Oma varjostin: laskettu väri muunnetaan ehdolla `OUTPUT_IS_SRGB` ([kehitys.md](kehitys.md), "Värit varjostimessa"), muuten pinta on selaimessa
lähes musta. Kuvaa huone myös OpenGL:llä.

Jokaisessa huoneessa: pelin vakiot, esteet, istumapaikat, toimintopisteet ja kamera pysyvät ennallaan, sillä testit ja vaikeus nojaavat niihin.
Lähteeksi oikea esikuva 90-luvulta (tai kohtauksen omalta ajalta), ja kuvat ennen ja jälkeen samasta kulmasta. Kun huone on valmis, poista
sen rivi tästä ja lisää huone ylempään taulukkoon.

## Kuvat

`tools/testit/sisatilat_kuvat.tscn` kuvaa jokaisen sisätilan samoista kulmista: yleiskuva ylhäältä, pelikameran kuva ja kolme kuvaa silmän
korkeudelta. `--vain=apteekki,asema` rajaa paikat ja `--lahi` lisää lähikuvat: kamerat ovat testin taulukossa `LAHIKUVAT` (huoneen
omissa mitoissa), ja ilman taulukkoa kuvataan jokainen toimintopiste. Rivi `KULKU` kertoo, moneenko toimintopisteeseen kävelijä
pääsee sisääntulopaikasta; tukossa oleva piste on vika. Rivi `SISATILA` antaa rakennuksen keston ja meshien määrän, ja `--erittely`
kertoo, missä huoneen osissa meshit ovat.

Minipelien ja kohtausten huoneet kuvaa `tools/testit/minihuoneet_kuvat.tscn` ilman muuta maailmaa: pelin oma kamera (`<huone>_peli.png`) ja
taulukon `HUONEET` lisäkamerat (`<huone>_<n>.png`, ilman pelin mittareita). `--vain=salibandy,karolineburg` rajaa huoneet ja `--lapi` ajaa
jokaiselle huoneen hahmolle läpimenotarkistuksen aloitusasennossa (`Asento.solids`; rivi `LAPIMENOT`, läpimeno on vika). Kun huonetta
muutetaan, kuvat otetaan samoilla kameroilla ennen (main) ja jälkeen. Kuvat piirretään OpenGL:llä, jos Vulkan-ajuria ei löydy;
Forward+ toimii ohjelmistopiirrolla, kun ajon eteen lisätään `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json VK_DRIVER_FILES=/opt/lavapipe/lvp_icd.json`.
