# Ohjaus

Näppäimistö ja hiiri on pääohjaus, ja peliohjain käy kaikkeen. Perustelut ja esikuvat: [ohjaus-suunnitelma.md](ohjaus-suunnitelma.md).

## Valintapyörä (Tab)

Pidä Tab pohjassa: pyörä aukeaa, ja peli hidastuu (nopeus 0,15). Osoita hiirellä ja päästä Tab tai napsauta vasenta nappia.

| Kohta | Mitä tapahtuu | Oma näppäin |
|---|---|---|
| Kartta, Reppu, Päiväkirja, Matkaopas | aukeaa; opas vasta, kun sen on saanut | M, I, O, B |
| Vinkki | näyttää seuraavan askeleen | R |
| Puhelin | soita / taskuun; rulla säätää voimakkuutta | P, U |
| Walkman | soita / seis; rulla vaihtaa kasetin | H, N |
| Syö | avaa eväsvalikon | T |

- Tabin lyhyt napautus avaa ja sulkee repun.
- Ruudun alareunan näppäinrivillä on vain pyörä, syö, reppu, kartta ja vinkki. Kunkin neuvo häipyy, kun näppäintä on käyttänyt kolme kertaa. Päiväkirjan, Walkmanin ja puhelimen näppäimet toimivat kuten ennen ja näkyvät pyörässä.
- Hiiri takaisin keskelle tai Esc peruu. Rullalla säädetty laite jää soimaan, kun Tabin päästää.
- Himmeä kohta tarkoittaa, ettei tavaraa vielä ole.
- Pyörä toimii jalan, mopolla, Kaisuan koneissa ja sisätiloissa, kun hahmo on vapaana. Minipeleissä, keskusteluissa ja valikoissa se ei aukea, ja Tab avaa repun kuten ennen.
- Näppäimen voi vaihtaa (*Asetukset → Näppäimet → Valintapyörä*). Ennen pyörää vaihdetut näppäimet säilyvät: Tab siirtyy repulta pyörälle, mutta jos Tabille oli valittu
  muu toiminto, se pitää sen, ja pyörälle pitää valita oma näppäin.

## Liikkuminen ja hiiri

Kuten GTA V:ssä ja Red Dead Redemption 2:ssa (`scripts/cam_ctl.gd`).

- **Jalan:** W vie sinne, minne kamera katsoo, S kohti kameraa ja A ja D sivuille. Hahmo kääntyy itse. Paikallaan hiiri kiertää kameraa hahmon ympäri.
- **FPS-näkymä (V):** hiiri kääntää hahmoa, W kulkee katseen suuntaan ja A ja D astuvat sivulle.
- **Ajossa** (mopo, autot, traktori, puimuri, muskelivene ja ralliauto): A ja D ohjaavat, ja hiiri kiertää vain kameraa. Lyhyt näpäytys kääntää vähän, täysi kääntö
  tulee noin 0,4 sekunnissa.
- **C pohjassa** katsoo taakse, jalan ja ajossa.
- **X pohjassa** hiiri ohjaa ajoneuvoa: keula kääntyy sinne, minne kamera katsoo.
- Kamera palaa itsestään taakse, kun hiiri on levännyt hetken ja ollaan liikkeessä. Kohti kameraa käveltäessä se pysyy paikallaan.

| Asetukset → Ohjaus | Valinnat (ensimmäinen on oletus) | Esikuva |
|---|---|---|
| Herkkyys: 3. persoona | 0,3–3,0 | molemmissa erikseen 3. ja 1. persoonalle |
| Herkkyys: 1. persoona ja tähtäys | 0,3–3,0; myös minipelien tähtäys | sama |
| Käänteinen pystyakseli | pois / päällä | sama |
| Hiiri kääntää kameraa | päällä / pois (kamera pysyy takana, A ja D kääntävät hahmoa) | oma |
| Kävely | kameran suuntaan / hahmon suuntaan (A ja D kääntävät, entinen tapa) / hiiri kääntää hahmoa (entinen FPS-tyyli) | kameran suuntaan on molempien tapa |
| Juoksu | näppäin pohjassa / yksi painallus | RDR2: *Tap & Hold Speed Control* |
| Kamera palaa taakse kävellessä | päällä / pois | GTA V palauttaa aina; moni pelaaja on toivonut valintaa |
| Sisätiloissa hiiri kääntää hahmoa | pois / päällä | oma (sisällä kamera on kiinteä) |
| Hiiri ajossa | kiertää kameraa / ohjaa ajoneuvoa; X vaihtaa aina toiseen pohjassa pitäen | GTA V: *Camera* / *Vehicle* ja hiiren nappi pohjassa; RDR2:n hevonen: *Horse Relative* / *Camera Relative* |
| Kamera palaa taakse ajossa | päällä / pois | GTA V: 1. persoonan *Vehicle Auto-Center* |

Ennen muutosta tallennetut valinnat säilyvät: jos "hiiri ohjaa kulkusuuntaa" oli päällä, kävelyksi tulee "hiiri kääntää hahmoa" ja ajossa hiiri ohjaa.
Herkkyys on sama kaikilla ikkunan ko'oilla ja vastaa entistä 1080p-ruudun tuntumaa.

## Asetukset

- **Jokaisen näppäimen saa vaihtaa** (*Asetukset → Näppäimet*), myös tauon (Esc), vihkon sivut (1–7) ja hedelmäpelin lukot (1–3) ja hiiren napit. Ohjeet näyttävät aina valitun
  napin. Jos tauolta poistaa kaikki näppäimet, Esc jää silti käyttöön. Ennen päivitystä vaihdetut näppäimet säilyvät.
- **X ja Z ovat rulla ylös ja alas** kaikkialla, missä rulla toimii. Kannettavan ohjauslevyllä kahden sormen vieritys on sama asia. X on ajossa edelleen hiirellä ohjaaminen.
- **Peli menee tauolle, kun ikkuna vaihtuu.** Sen saa pois: *Asetukset → Ohjaus → Tauko, kun ikkuna vaihtuu*.

## Peliohjain

Xbox-, PlayStation- ja Nintendo-ohjaimet toimivat suoraan (`scripts/syote.gd`). Ohjeet vaihtuvat ohjaimen nappien kuviin, kun ohjainta käyttää, ja takaisin, kun koskee näppäimistöön
tai hiireen. Jokaisen napin saa vaihtaa (*Asetukset → Peliohjain*); jos nappi on jo käytössä, napit vaihtavat paikkaa. Samalla sivulla ovat ohjaimen herkkyys ja napit päälle tai pois.

| Nappi (Xbox) | Jalan | Ajossa | Minipelissä |
|---|---|---|---|
| Vasen tatti | kävele, mitä enemmän sitä nopeammin | ohjaa portaattomasti | sama kuin liikenäppäimet, tähtäyspeleissä portaaton |
| Oikea tatti | kamera | kamera | hiiri: tähtää tai siirrä kursoria |
| A | toiminto | toiminto | pääteko |
| X | toinen vaihtoehto (Q) | tööttää | toinen teko (Välilyönti, hiiren oikea) |
| Y | mopon selkään | pois kyydistä | kolmas teko (Q) |
| B | takaisin | | pidä pohjassa: lopeta |
| RB | hyppy | käsijarru | lisätoiminto |
| LB | valintapyörä, napautus reppu | sama | |
| RT / LT | toiminto / – | kaasu / jarru | hiiren vasen / oikea: ammu ja tarkenna |
| L3 / R3 | juoksu / katso taakse | | |
| Ristiohjain | kartta, vinkki, kello, syö | sama | sama kuin liikenäppäimet tai rulla |
| Menu / View | tauko / kamera | sama | tauko |

- Valikoissa tatti ja ristiohjain selaavat, A valitsee, B peruu, LB ja RB vaihtavat välilehteä. Kartalla RT ja LT zoomaavat ja vihkossa LB ja RB kääntävät sivua.
- Juoksu lähtee L3:sta ja loppuu, kun tatti palaa keskelle.
- Tappelussa X lyö, A potkaisee, Y on kassi-isku ja RB hyppää. Hedelmäpelissä X, Y ja LB lukitsevat rullat. Dronessa A kuvaa, RB nousee, LB laskee ja Y palaa kotiin.
- Liipaisimet näkyvät ohjeissa vain peleissä, joissa tähdätään; muissa samat teot ovat A, X ja Y.
- ATK-kurssilla A kirjoittaa seuraavan kirjaimen, koska ohjaimella ei ole kirjaimia.

## Näppäimet

| Kävellessä ja mopolla | |
|---|---|
| W / A / S / D | liiku kameran suuntiin (mopolla: kaasu, ohjaus, jarru ja peruutus) |
| Välilyönti | hyppy (jalan) / jarru (ajossa myös hiiren oikea) |
| C pohjassa | katso taakse |
| X pohjassa (ajossa) | hiiri ohjaa ajoneuvoa |
| Shift | juokse (jalan) |
| E | toiminto (puhu, osta, ovet, poimi, aloita minipeli) |
| F | nouse mopon selästä / takaisin mopolle (mopo jää parkkiin); mökin pihalla ja Kajaanissa mopon luona F tai E nousee selkään |
| Q | piippari (mopolla); metsässä: tutki tatit läheltä / poimi puolukat käsin poimurin sijasta |
| Q (saunan ovella, kun pesä on auki; laiturilla Santun vieressä) | kehotteen toinen vaihtoehto: hävitä ampiaispesä / juttele Santulle (pesän ollessa listalla E ja Q toisin päin) |
| T | syö ja juo: valikko mukana olevista eväistä (korvapuusti, lihapiirakka, suklaa, marjat ämpäristä, paistetut sienet) ja kaljoista |
| E (kolmiomittauksen aikana) | Sytkäri: lue etäisyys tästä paikasta (vihje näkyy, kun muuta toimintoa ei ole) |
| R | vinkki: mitä tehdä seuraavaksi, että päätarina etenee |
| M | kartta: sen kartan alue, jolla olet (Neittävä tai Vaala; rajalla merkki "Vaalaan"/"Neittävälle"; rulla tai Q/E zoomaa, WASD tai vetäminen siirtää; klikkaus asettaa oman kohteen kompassiin, oikea painike tai klikkaus kohteen päälle poistaa, ja se poistuu kartalta lähdettäessä) |
| B | matkaopas (kun sen on saanut taksikuskilta): retkikohteet, hinnat, kestot ja leimat; A/D tai nuolet selaavat, Esc / B sulkee |
| Tab pohjassa | valintapyörä (yllä) |
| I tai Tabin napautus, O | reppu ja Normipäiväkirja ovat yksi vihko: I avaa sen reppusivulta, O päiväkirjan sivulta. Auki ollessa I / O vaihtaa sivua, saman sivun näppäin ja Esc sulkevat. Välilehti: klikkaus, 1–7 tai ←/→ (1 = Tilanne, etusivu; 5 = Korkit, korkkikansio; 7 = Riskit, huumekaupan riskit) |
| G | kellon kiihdytys päälle / pois (kello kulkee 8-kertaisella nopeudella; välikuvat ja minipelit sammuttavat) |
| V | FPS-näkymä / kolmas persoona |
| Hiiri | kamera (Esc vapauttaa hiiren valikkoon) |
| Nuolet, Enter | valintaruudut (keskustelu, evästys, lavan toiveet, karaoke, valikot): nuolet, W/S tai rulla selaa, Enter, E tai klikkaus valitsee, Q peruu; pitkässä keskustelussa vasen ja oikea vaihtavat palstaa. Rivejä ei numeroida (`valinta_tyyli.gd`) |
| Esc | valikko (myös päivän aloitus alusta, tallennus ja lataus) ulkona, sisätiloissa ja Kajaanissa, kun hahmo on vapaana, ja minipeleissä (peli jää tauolle) |

| Muskeliveneessä (Vaalan satama) | |
|---|---|
| W / S | kaasu / peruutus (huippu n. 60 km/h) |
| A / D | ohjaa |
| Hiiri, C pohjassa | kierrä kameraa, katso taakse |
| E | nouse laiturille (aja ensin laiturin viereen ja hidasta) |

## Ohjerivi ja hiiri

Ruudun ohjeissa hiiri on ensin ja näppäin toisena, koska oikea käsi on jo hiirellä ja E painetaan samalla sormella kuin W. Hiiri on kuva, jossa painettava nappi on
oranssi: vasen nappi tekee saman kuin E ja oikea saman kuin Välilyönti (kotapihan peleissä Q). Nuolet tarkoittavat hiiren liikettä tai rullan pyöritystä.

- Hiiri näkyy vain silloin, kun sen nappi todella tekee saman kuin näppäin. Jos pelissä ei voi klikata, ohjeessa on pelkkä E.
- Jos näppäimen tai hiiren napin vaihtaa asetuksista, ohjeet vaihtuvat mukana.
- Karhun kuvauksessa, kuvakirkossa ja lintubongauksessa hiiren oikea nappi pohjassa nostaa etsimen tai kiikarin kuten Välilyönti.
- Viesteissä ja valikoissa on sama järjestys: *Pidä hiiren vasen tai E pohjassa: kelaa*, *Klikkaus, E tai Enter valitsee*.

## Minipelit: hiiri, rulla ja näppäimet

Jokaista peliä voi pelata hiirellä, pelkällä näppäimistöllä ja ohjaimella. Vanhat näppäimet toimivat rinnalla.

- **Hiiren vasen tekee saman kuin E ja oikea pelin toisen teon**, esim. yövahdissa puhu rauhassa ja lisää halko, vaalihuoneessa anna lippu ja käännytä, Mega Mantassa haukkaa ja juo.
- **Kohteet voi klikata:** torimyynnin tarjous, Radio Kajauksen kortit, kirjastoauton kirjat, perhonsidonnan tarvikkeet, sotilaskodin tuotteet ja hedelmäpelin napit.
- **Rulla selaa tai säätää:** golfin maila, lintukirjan laji, Cooperin vauhti, radion antenni, taulun naru, kaminan sytykkeet ja venttiili, keiton liekki ja tuparien volyymi.
- **Hiirellä voi tähdätä** myös golfissa, kertausharjoituksen ammunnassa, penkkareissa ja turnajaisissa.
- **Näppäimillä voi tähdätä** siellä, missä hiiri tähtää (tikka, metsästys, pihatyöt, rönttöset): WASD siirtää tähtäintä, Shift hidastaa. Jos WASD kävelee tai siirtää, pidä Shift
  pohjassa, niin samat näppäimet tähtäävät. Horizonin maalauksessa Shift ja WASD siirtävät suihkua ja Q maalaa.

## Minipelin lopetus

Kaikki minipelit loppuvat samoin:

- **Kesken pelin F pidetään pohjassa** puoli sekuntia. Ohjerivillä lukee *F pidä: lopeta*, ja sen alla oleva mittari täyttyy. Lyhyt painallus ei tee mitään, joten
  F voi osua vahingossa, eikä peli lopu. Kun F:n päästää kesken, mittari tyhjenee.
- **Ennen alkua ja tulosruudussa** riittää painallus.
- **Esc avaa tauon.** Peli ja musiikki seisovat. Tauolla on *Lopeta minipeli*, joka tekee saman kuin F:n pito.
- F on näppäinasetuksissa *Kyytiin / pois, minipelin lopetus*: jos sen vaihtaa, lopetus vaihtuu mukana. Myös hiiren keskinappi käy.
- Lavatansseissa Q vie diskopuolelle ja F ulos. Kalastuksessa F nostaa ensin vavan. ATK-kurssilla F on kirjoittaessa kirjain, joten silloin lopetetaan tauolta.
- Tappelussa, Siitarin tiskillä ja mopokisassa ei ole lopetusnäppäintä: niihin pääsee tauolle Escillä.

| Kaisuan lennokkitykillä | |
|---|---|
| Hiiri tai A / D ja W / S | tähtää |
| E, Välilyönti tai hiiren vasen | ammu (ammus räjähtää lennokin lähellä) |
| F | lopeta |

| Kaisuan tilan traktorissa ja puimurissa | |
|---|---|
| F | nouse koneeseen (vasemmalta kyljeltä) / pois (pysäytä ensin) |
| W / S | kaasu / jarru ja peruutus (traktori 25 km/h, töissä koneen työnopeus) |
| A / D | ohjaa |
| Q | kytke takana oleva työkone (peruuta kytkentäpisteeseen) / irrota (seis, kone nostettuna) |
| E | laske työkone töihin / nosta; paali piikkiin, latoon tai maahan; täytä kylvökone säkeistä; kippaa kärry suppiloon tai kivet kivikasaan; puimurilla leikkuupöytä alas / ylös tai purku kärryyn tai suppiloon |
| E (jalan pellolla) | nosta kivi / heitä kärryyn tai kivikasaan / laske maahan |
| E (jalan dieselsäiliöllä tai koneen vieressä) | täytä kanisteri / kaada kanisteri koneen tankkiin |
| Q (jalan traktorin vieressä) | pyydä Santtu apumieheksi ajamaan pellon työ (15 mk) / keskeytä |

| Sahauksessa | |
|---|---|
| Hiiri / E | merkkaa katkaisukohta ja aloita |
| Hiiri eteen-taakse / W-S | sahaa |
| Hiiri sivulle / A-D | pidä saha suorassa |
| Oikea nappi | nosta saha pois |
| F | lopeta sahaus |

| Tynnyrisaunan korjauksessa (laavu) | |
|---|---|
| Hiiri | tähtää |
| Vasen nappi / E | väännä laho pala, nosta lauta, lyö naula, nosta vanne, kiristä pultti, tervaa (pidä pohjassa), piippu / ovi / kiuas |
| Oikea nappi / Q | lukitse vanne |
| Välilyönti | kysy Santulta neuvoa (laskee tähtiä) |
| F | keskeytä (korjaus alkaa alusta) |

| Halonhakkuussa | |
|---|---|
| Hiiri | tähtää |
| Vasen nappi / E | nosta pölkky läjästä, aseta pölkylle, iske |
| Oikea nappi / Q / rulla | käännä pölkky |
| F | lopeta hakkuu |

| Tikanheitossa (tikka ja mökkitikka, kisa ja treeni) | |
|---|---|
| E taulun luona | valikko: kisa Santtua vastaan tai treeni (vapaa heitto tai tehtävä) |
| Hiiri | tähtää |
| Vasen nappi / E | heitä; kisassa kulauta kalja kerralla (toisesta kaljasta alkaen); valmiin treenitehtävän jälkeen uudestaan |
| Oikea nappi (pohjassa) | keskity: käsi rauhoittuu hetkeksi, liian pitkään pidettynä se alkaa täristä |
| F | lopeta (treenin milloin vain, ennätykset jäävät talteen) |

| Kädenväännössä | |
|---|---|
| E | tartu Teron kättä |
| A / D | vuorotellen tasaiseen, reippaaseen tahtiin |

| Maken pelastuksessa (Titty Twister) | |
|---|---|
| E / hiiren vasen | tartu Makea niskasta, kun pää pysähtyy (vihreä rengas) |
| A / D | kierrä auki vuorokäsin; odota puristuksen yli |
| F | anna Ramin hoitaa |

| Vaala–Jaalanka-rallissa | |
|---|---|
| W / S | kaasu / jarru (paikallaan peruutus) |
| A / D | ohjaus (autonvalinnassa edellinen / seuraava auto) |
| Välilyönti | käsijarru |
| V | kamera: ohjaamo, konepelti, takaa |
| Hiiri, C pohjassa | katso sivuille, katso taakse |
| E | lähtöön; ulkona tieltä takaisin tielle (auto seisoo 3 s) |
| Q | automankan seuraava biisi |
| F | keskeytä |

| Karaokessa (kaikki paikat) | |
|---|---|
| Hiiri tai W / S | ääni ylös ja alas |
| Välilyönti tai hiiren nappi (pohjassa) | laula; päästä irti ja hengitä |
| F | lopeta |

| Titty Twisterin kabinetissa | |
|---|---|
| F | ohita suoraan valintaan |
| E (valinnassa) | jää vielä hetkeksi |
| F (valinnassa) | kiitä ja lähde |

Tappelun alussa peli pysähtyy: alareunan paneelissa on liikkuminen (napit näppäimistön järjestyksessä, oletuksena W / A S D;
asetuksissa valitut napit näkyvät, nuolinäppäimet nuolina) ja perusiskut (ohjaus on eri kuin muualla pelissä; yhdistelmät näkyvät ottelun aikana alareunan palkissa), ja tappelu alkaa lyöntinapista (hiiren vasen tai J), jonka jälkeen ROUND 1 ja FIGHT! (`fight.gd` vaihe `ohjeet`).

| Tappelussa | |
|---|---|
| A / D | liiku |
| W | hyppy |
| S | torju |
| Hiiren vasen tai J | lyönti |
| Hiiren oikea tai K | potku |
| Q tai L | kassi-isku (tekee kovaa vahinkoa, rikkoo yhden kaljan) |
| eteen + Q | heitä kalja: tölkki lentää kaaressa, osuma kaataa (vie kaljan pysyvästi; hyppy väistää, S torjuu) |
| S + J | pystykoukku (nostaa ilmaan) |
| S + K | jalkapyyhkäisy |
| eteen + K | kiertopotku |
| K ilmassa | lentopotku |

| Kertausharjoituksen ammunnassa | |
|---|---|
| Hiiren vasen tai E | jatka, lataa, laukaise; ohita taulu ja ruotu |
| Q | kuulosuojaimet päähän / pois |
| Hiiri tai WASD | tähtää (Shift hitaasti) |
| Hiiren oikea tai Välilyönti (pidä) | pidätä hengitystä |
| F | lopeta |

| Sulkeisissa | |
|---|---|
| E | ASENTO ja OSASTO – SEIS |
| Välilyönti | LEPO |
| ← / → | KÄÄNNÖS VASEMPAAN / OIKEAAN – PÄIN |
| ↓ | TÄYSKÄÄNNÖS VASEMPAAN – PÄIN |
| ↑ | TAHDISSA – MARS |
| Ohjelma 2: → / ↑ | OJENNUS tai KATSE OIKEAAN / KATSE ETEEN – PÄIN |
| Ohjelma 2: ↓ / ← | LAKKI – PÄÄSTÄ ja PÄÄHÄN / RUKOILKAAMME ja AAMEN |
| Ohjelma 3: ↑ / → / ↓ / ← | ETEEN – VIE / OLALLE – VIE / SELKÄÄN – VIE / KAKS |
| Ohjelma 4: ← / → | KAARTO VASEMPAAN / OIKEAAN – MARS |
| Ohjelma 4: ↑ / ↓ | JUOKSUUN – MARS ja ETEEN – PÄIN / KÄYNTIIN – MARS |
| Ohjelma 5: ↑ / ↓ | muodot ja JÄRJESTY / POISTU |
| Välilyönti pohjassa | kiikari (johtaja) |
| Esc | ohita sarjan cutscene; pelissä tauko |
| F | lopeta kesken (ei palkintoa) |

| Pihapingiksessä | |
|---|---|
| A / D | liiku |
| W | hyppy |
| Hiiren vasen tai J | lyönti (ja syöttö) |
| Hiiren oikea tai K | smash: kova ja matala, onnistuu vain korkeasta pallosta |
| eteen / taakse + lyönti | pitkä / lyhyt pallo |
| F | lopeta |

| Metsästyksessä | |
|---|---|
| Hiiri | tähtää |
| Vasen nappi / E | ammu (kaksi piippua, sitten lataus) |
| Oikea nappi pohjassa | tarkka tähtäys (zoom, rauhallisempi käsi) |
| F | lopeta jahti |

## Tallennus

Peli tallentuu automaattisesti (päävalikon **Jatka peliä**). Lisäksi on viisi omaa tallennuspaikkaa: taukovalikon
**Tallenna peli** tallentaa automaattitallennukseen tai paikkaan 1–5 (varattu paikka kysyy vahvistuksen), ja **Lataa peli**
(tauko- ja päävalikossa) jatkaa valitusta paikasta. Paikassa näkyy pelipäivä, kellonaika ja tallennushetki. Ladattu peli
jatkuu automaattitallennuksena; oma paikka muuttuu vain, kun siihen tallennetaan uudelleen. Tiedostot:
`user://normipaiva.cfg` (automaattinen) ja `user://tallennus_1.cfg` … `_5.cfg`. Testi: `tools/testit/aja.sh scene tallennuspaikat`.

**Jatko on kuin tauolta** (V-258, `main.gd` "Tallennuksen jatko"). Tallennukseen menee pelaajan paikka (osio `paikka`):
maailma (mökin piha, Vaalan mopomatka, Kajaani, retki tai Pitkä Taneli), sisätila, kohta ja suunta, kamera, jalan vai mopon
selässä, mopon paikka ja mopomatkan kartta, suunta ja Vaalan tila. Lisäksi päivän tilanne (osio `tilanne`, vain samana päivänä):
kädessä kannettava (myös Kallen kuorma, pino päivittyy), nuotio, savustin, saunan ja paljun tuli ja lämpö, paljun vesi, pumppu
ja letku, tiskit, takka ja radio tasoineen, saalis, makkara, humalan huippu ja yön kahvit, puremahaava ja väsymys, kyydissä
oleva (Santtu tai Helena), juna- ja bussilippu, laiturin ja rännin korjaus, nurmikko, juoksukaljojen kauppias perässä
(paikka ja etumatka), Walkmanin kasetti ja kohta, perinnän ajastin, päivän rajat (esim. työkkäri, pajatso, kirjan sivu),
rikososien päivän tila (Helenan vierailu, kämpän nojatuoli ja jääkaappi, Hakan kuulutus, autovarkauden kaappaukset) sekä
Vaalan matkan ratsia (paikka tiellä ja vaihe) ja tutka (Roivainen tien reunassa tai asemalla). Kaljakassi näkyy myös
sisätilan kävelijällä kuten tallennettaessa.
Rahat, kello, mittarit, päivän hommat, mökin yöputki ja tarinat tallentuivat jo ennestään; nyt myös legendat, korkit ja
loppujen kokoelma. Paikka kirjataan tallennushetkeltä, kun pelaajalla on ohjaus; muuten (esim. välianimaation lopussa,
keskustelussa) peli tallentaa uudelleen ensimmäisellä vapaalla hetkellä, joten paikka, kello ja rahat ovat samalta hetkeltä.
Kesken jäänyt minipeli ei palaa jatkettaessa, joten sen alkaessa käytetyt päivän rajat (esim. ammunta, megamanta) ja maksu
(bingo, megamanta) kirjoitetaan tallennukseen viimeisen vapaan hetken arvoina (`main.gd _minipeli_kesken`, `MINIPELI_RAJAT`).
Jatkettaessa paikka ja tilanne rakennetaan uudelleen: päivän kaljat, kertakirjaukset ja tilanteen muuttujat ensin, sitten
paikka ja sisätila, sitten näkyvät osat. Vaala tai Kajaani rakennetaan pääsäikeessä vaihe kerrallaan latausruudun tai
päävalikon takana ("Ladataan…" piirtyy vaiheiden välissä), Vaalassa myös turnajaiskentän paikka (`rikos/turnajaiset.gd
esirakenna`), jonka haku muuten jumittaisi ruudun noin 12 s heti latauksen jälkeen. Mitattu (ennakkovalikko, M1 Pro,
2026-12-13): Vaalan jatko latautuu noin 45 s, pisin jumi 3,6 s (ennen 14 s); Kajaanin noin 27 s, pisin jumi 5,1 s (ennen
7,6–7,9 s); V-670. Kello ja muu peli seisovat sen ajan. Alkuteksti näkyy vain uudessa pelissä, ja päivän hommat ja yöputki
säilyvät aina.

**Kesken oleva toiminta alkaa alusta.** Keskustelu, välianimaatio (taksi-, juna- ja bussimatka, mopomatkan rajan kohtaus),
minipeli, valikko ja päivän loppu eivät palaa: paikaksi jää viimeisin vapaa hetki ennen niitä (pelaajalla oli ohjaus), ja
kello on tallennushetken. Kesken jäänyt maksettu matka (ikkuna suljettu kyydissä) ei vie rahoja: käytetty juna- tai
bussilippu palaa ja taksin tai Kajaanin-bussin maksu hyvitetään (`_matka_kesken`; Pitkän Tanelin taksin maksu vain, kun sen
kyyti on käynnissä). Mökin pihalla pysähtynyt tai tulossa oleva kauppa-auto tai kirjastoauto saa tulla jatkossa uudelleen
samana päivänä (kirjastoauto vain, ellei siinä ehditty asioida). Minipelin maksu ja päivän raja jäävät
sen sijaan käytetyiksi, koska peli tallentaa ne tarkoituksella minipelin alkaessa, ja keskustelun ostokset ja palkkiot
pysyvät. Sisätila (kaupat, Siitari ja hotelli, apteekki, urheilutalo, Vaalan asema, mökin tupa, kämppä, Kajaanin sisätilat,
Pitkä Taneli) avataan uudelleen kuten ovelta, ja kävelijä siirretään tallennettuun kohtaan; sisätilan henkilöt, jonot ja
puheet alkavat alusta. Kaupan kori ja maksu säilyvät (maksetut tavarat tulevat mukaan ulos tultaessa). Mopomatka jatkuu
tallennetusta kohdasta pysähtyneenä (vauhti nolla, liikenne arvotaan uudelleen; ratsia ja tutka pysyvät, kesken jäänyt
puhalluskoe tai tutkan pysäytys alkaa alusta ja jo maksettu sakko ei toistu). Retkellä kohde avautuu
ilman uutta matka-aikaa ja paluu vie lähtöpaikkaan. Kajaanissa Vaalan puoli odottaa kuten junalla lähdettäessä (mopo jää
paikalleen, paluujuna tai -bussi jatkaa siitä). Kaisuan traktorin tai puimurin ratista jatketaan jalan koneen vierestä,
ja kone on siinä, mihin se jäi. Lomamiesten baretin paikka arvotaan uudelleen.

**Vanha tallennus** ilman paikkaa jatkuu kotoa: Paapelin pihasta ("Jatkat Paapelista.") tai luvusta 6 kämpästä, kun se on
koti ("Jatkat kämpästä"). Samoin, jos tallennettua paikkaa ei voi palauttaa (tarkistus ennen muutoksia).

**Aloita päivä alusta** (taukovalikko) lataa päivän aamun tallennuksen. Uuden päivän ensimmäisellä vapaalla hetkellä
(herätys valmis) koko tallennus otetaan talteen pakattuna (osio `aamu`, kulkee myös tallennuspaikkoihin), ja valinta jatkaa
siitä kuten tallennuspaikan lataus: kello, paikka, kaljat ja tilanne ovat aamun. Ilman aamun tallennusta (vanha tallennus)
valinta jatkaa kotoa. **Päävalikkoon** tallentaa ensin, joten päävalikon "Jatka peliä" jatkaa siitä. Testi:
`GODOT_AIKARAJA=2400 tools/testit/aja.sh scene tallennus_jatko`.

## Päivitykset (Windows, Mac ja Linux)

Oma versio näkyy päävalikon vasemmassa alakulmassa. Ensimmäisellä käynnistyksellä peli kysyy kerran, tarkistetaanko päivitykset
automaattisesti; ennen vastausta se ei ota yhteyttä verkkoon (Esc = Ei). Jos vastaat Kyllä, peli hakee päävalikossa enintään kerran
vuorokaudessa GitHubista tiedon uusimmasta versiosta. Se ei lähetä tietoja sinusta tai koneestasi, eikä virheestä tule ilmoitusta.

Uudesta versiosta tulee päävalikon viereen taulu: *Lataa* avaa selaimessa oman käyttöjärjestelmäsi paketin, *Myöhemmin* muistuttaa aikaisintaan
seuraavana päivänä, ja *Ohita tämä versio* odottaa seuraavaa. Nuolinäppäimet kulkevat valikosta tauluun. Peli ei asenna mitään itse: asenna uusi
versio vanhan päälle, niin tallennukset ja asetukset säilyvät.

*Asetukset → Päivitykset*: automaattinen tarkistus päälle tai pois, kanava ja *Tarkista päivitykset nyt*, joka kertoo aina tuloksen. Kanavat:
*Stable* (oletus) on numeroitu versio, *Latest* jokainen muutos heti testaajille (voi olla rikki).

## Selaimen kokeiluversio ja tallennuksen siirto

Selaimessa on tarinan näytös I (Paapeli). Kun pelaaja lähtee mopolla kävelyalueen reunan yli, retkelle, junaan tai bussiin, lähtöikkuna
ehdottaa asennuspaketteja: **Lataa tallennus** antaa pelin tiedostona (`normipaiva-tallennus.cfg`), ja **Jää Paapeliin** jatkaa peliä pihalla.
Ladatussa pelissä päävalikon **Tuo tallennus** jatkaa siitä. Väärä tai viallinen tiedosto hylätään, ja nykyisen pelin korvaaminen
kysytään ensin. Selaimen vanha tallennus Vaalasta tai Kajaanista ei jatku selaimessa, mutta sen saa samasta valikosta tiedostona.

## Puhelin ja tabletti (selainversio)

Kosketusnäytöllä peliin tulevat ruudulle omat ohjaimet (`scripts/touch_controls.gd`, autoload `Touch`).
Napit syöttävät samat näppäinpainallukset kuin näppäimistö, joten kaikki toiminnot toimivat niillä.

| Kosketus | |
|---|---|
| Vasen puoli | tatti ilmestyy sormen kohdalle: kävele kameran suuntiin tai aja ja ohjaa, reunaan asti = spurtti/juoksu |
| Oikea puoli, veto | kamera (metsästyksessä ja RC-helikopterilla tähtäys) |
| Toiminto / Mopo / Hyppy-Jarru / Syö | E / F / välilyönti / T |
| Oikea reuna | Valikko (Esc), Kartta, Reppu, Kello, Kamera (V), Vinkki (R), Vihko (O, päiväkirja). Vihko auki vain Sulje; välilehtiä napautetaan |
| Minipeleissä | omat napit: tappelu Lyö/Potkaise/Erikois, pingis Lyönti/Smash, RC-helikopteri Kuva/Alas/Kotiin, metsästys Tähtää |
| Valikot, kartta, sahaus ym. | napautus toimii hiiren klikkauksena |

Työpöydällä ohjaimia voi kokeilla käynnistämällä pelin `godot --path . -- --touch`.

**Valikot:** kaikissa valikoissa (esinevalikko, keskusteluvalinnat, päävalikko ja taukovalikko, kappale- ja toivelistat) W/S ja rulla selaavat ja E valitsee. Kun hiiren osoitin on näkyvissä (sisätilat), rivin valitsee myös klikkaamalla sitä: osoitin korostaa rivin, ja klikkaus rivien ohi ei tee mitään. Kun osoitin on piilossa (ulkona), vasen nappi on sama kuin E eli valitsee korostetun rivin.

**Ikäraja:** peli on K-18. Aikuisille tarkoitettua sisältöä ei voi piilottaa asetuksista.

## Huijauskoodit

Ulkona kirjoitetut kirjainjonot (ei valikkoa): `vaala` vie Vaalan Gasthausin oven eteen (jalan, mopo pihassa) seuraavaan aamuun ja avaa mopon (tarinan näytös 2, #160; matkalla näkyy tavallinen mopomatkan välianimaatio, testi `scene vaalakoodi`), `rahaa` antaa 20 mk (toimii muuallakin kuin ulkona), `kajaani` vie junamatkan välianimaation kautta Kajaaniin Hotelli Valjuksen ovelle seuraavaan aamuun ilmaiseksi ja nostaa tarinan näytökseen III: Kajaani auki (juna, linja-auto, taksiretket), mopon avaimet saatu, luvut 5 ja 6 ohitettu ja Helenan lupaus annettu (mittari vähintään 45; huumeiden takia lähtenyt Helena ei palaa), mopo odottaa Kajaanin aseman edessä ja junalla pääsee Vaalaan (testi `scene kajaanikoodi`, Vaalasta `-- --vaalasta`).

Selaimen kokeiluversiossa `vaala` ja `kajaani` eivät tee mitään, koska siinä on vain Paapeli.

Kertausharjoitus ilman pelimaailmaa (kehitykseen): `godot --path . -- --sota`. Pelimaailmaa ei rakenneta eikä peliä tallenneta.
Lopetus (F) ja harjoituksen loppu aloittavat harjoituksen alusta, eikä päivärajaa ole. Toteutus `main.gd _sota_start`, testi `--headless scene sotapolku -- --sota`.
