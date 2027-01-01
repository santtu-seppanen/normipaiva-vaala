# Ohjauksen suunnitelma: näppäimistö, peliohjain ja kosketus

**Tila: ehdotus 1.1.2027, ei toteutettu.** Mitään peliä, toimintoa tai näppäinten vaihtoa ei poisteta. Nykyinen ohjaus on
kuvattu tiedostossa [ohjaus.md](ohjaus.md).

## Lyhyesti

Pelissä on 107 minipeliä ja temppua, ja jokainen on keksinyt ohjauksensa itse. Siksi sama nappi tarkoittaa eri peleissä eri asiaa,
eikä peliohjainta voi lisätä järkevästi peli kerrallaan. Ehdotus:

1. **Yhteinen kielioppi.** Pääteko, toinen teko, kolmas teko, tarkennus, lopetus ja tauko ovat kaikkialla samassa napissa.
2. **Seitsemän ohjaustilaa** (jalan, ajo, tähtäys, vuorottelu, rytmi, tappelu ja pallo, perus). Jokainen minipeli ilmoittaa yhdellä
   rivillä tilansa, ja ohjaimen napit vaihtuvat sen mukana. Yksi muutos korjaa kerralla kaikki saman tilan pelit.
3. **Peliohjain on täysi ohjaustapa**, ei hiiren korvike: koko pelin voi pelata sillä, myös kirjoitustehtävät.
4. **Ohjeet vaihtuvat laitteen mukaan.** Kun tartut ohjaimeen, ruudulla näkyvät ohjaimen napit, ja kun kosket näppäimistöön, näppäimet.
5. **Nappien vaihto laajenee.** Kaikki nykyinen säilyy, ja mukaan tulevat ohjaimen napit, lopetus, tauko ja tarkennus sekä oma
   asettelu joka ohjaustilalle.

## Mikä nyt hankaloittaa

Koodista käyty läpi kaikki minipelit, temput, ajoneuvot ja valikot (main `d79eb130`).

| Havainto | Missä | Seuraus pelaajalle |
|---|---|---|
| Pääteko on useimmiten E, mutta Megamantassa, golfin ohjeissa, korkkiläpsyssä ja osassa tempuista Välilyönti | pelien omat `_process`-funktiot | sormi hakee väärää nappia joka pelin alussa |
| Jatkaminen tulosruudusta on E, mutta golfissa Välilyönti ja lennokeissa ja tynnyrisaunan korjauksessa F, joka muualla lopettaa | tulosruudut | vahingossa lopetettu tai jumiin jäänyt ruutu |
| F lopettaa minipelin, mutta lavalla F vie diskopuolelle ja Q ulos; uinti ja pingis neuvovat vain Esc:n; maailmassa F nousee mopon selkään | `lava_game.gd`, `uinti_game.gd`, `pingis_game.gd` | sama nappi, kolme merkitystä |
| Esc on kirjoitettu koodiin 59 skriptissä, eikä sitä voi vaihtaa. Minipelissä se keskeyttää pelin heti kysymättä | `KEY_ESCAPE` | maksettu tai kerran päivässä pelattava peli loppuu yhdestä vahinkopainalluksesta |
| Kävely toimii ulkona eri tavalla kuin sisällä: ulkona A/D kääntää hahmoa, sisällä se kävelee ruudun sivulle | `on_foot.gd`, `player_walker.gd` | ovesta kulkiessa ohjaus vaihtuu |
| Noin 20 pelissä tähdätään vain hiirellä | `kota_minigame.gd` ja sen lapset, tikka, metsästys, rönttöset, rotko, maalaus | ei pelattavissa ohjaimella eikä pelkällä näppäimistöllä |
| Kiikari ja tarkennus ovat Välilyönnissä (karhu, lintu, kuvakirkko) tai hiiren oikeassa napissa (metsästys, tikka) | | sama ele, eri nappi |
| Osa näppäimistä ohittaa asetukset: laulun Välilyönti, karaoken lista, matkaoppaan A/D, hedelmäpelin 1–3, päiväkirjan 1–6 | | oma näppäin ei toimi joka paikassa |
| Ohjeissa on 25 kiinteää tekstiä kuten `[Hiiri]` ja `[Välilyönti]` 18 skriptissä | `set_text`-kutsut | ohje näyttää väärää nappia, jos sen on vaihtanut |
| H ja P ovat oletuksena kahdessa kohdassa (Walkman ja kopteri), vaikka asetusten ohje lupaa yhden kohdan näppäintä kohti | `settings.gd KEY_ROWS` | toisen vaihtaminen tyhjentää toisen |
| Kävellessä on 17 yksittäistä toimintonäppäintä liikkumisen lisäksi | `KEY_ROWS` | enemmän kuin ohjaimessa on nappeja |
| Peliohjainta ei tueta lainkaan | koko peli | |
| Monen pelin vaikeus on säädetty vain automaattipelaajalla (V-135, V-154, V-156, V-157, V-160, V-781 ja muita) | `docs/avoimet-viat.md` | ajoitus voi tuntua väärältä kädessä |

Hyvää on se, mitä ei tarvitse tehdä uudestaan: pelit lukevat enimmäkseen nimettyjä toimintoja (`interact`, `left`), joten ohjaimen napin voi
liittää samaan toimintoon. Ajoneuvot ja monet pelit lukevat suunnan `get_axis`-kutsulla, joten tatin ja liipaisimen portaaton ohjaus toimii
niissä suoraan. Ohjetekstit kulkevat yhden paikan (`hint_bar.gd`) kautta 134 skriptistä.

## Mitä muut ovat oppineet

| Esimerkki tai ohje | Oppi | Meillä |
|---|---|---|
| WarioWare: satoja minipelejä, ohjaus on suuntaristi ja yksi nappi, ja alussa näkyy yhden sanan käsky [1, 2] | Minipelien määrä ei haittaa, kun kielioppi on pieni ja sama | A on aina pääteko, ja aloituskortissa on yksi käsky: "KAULI!" |
| Steam Input: toimintojoukot (valikko, ajo, kävely) vaihtuvat tilanteen mukaan [3] | Napit riittävät, kun vain yksi joukko on voimassa | seitsemän ohjaustilaa |
| Yakuza: Like a Dragon: hyväksy ja peru pysyvät, ja minipeleissä on omat ohjeet [4, 5] | Erikoisnapit saavat vaihtua, perusnapit eivät | A ja B eivät koskaan vaihdu |
| GTA V: golfissa tähtäys ja ajoitus ovat erikseen, ja tikassa käsi vakautuu vain hetkeksi [6, 7] | Tarkka peli toimii tatilla, kun tarkennus on oma nappinsa | LT rauhoittaa kättä |
| Farming Simulator: paljon toimintoja, apunäppäin ja ruudun ohjeikkuna [8] | Harvoin tarvittavat toiminnot apunapin taakse, ohje näkyviin | LB avaa pikavalikon |
| Forza: RT kaasu, LT jarru [9] | Ajossa kannattaa noudattaa vakiintunutta tapaa | sama kaikissa ajoneuvoissa |
| The Last of Us Part II: kaikki napit vaihdettavissa, naputus pidoksi ja pito vaihdoksi [10] | Helppokäyttö on asetus, ei erillinen vaikeustaso | samat kaksi valintaa |
| Halo ja GDC: kitka ja veto kohteen lähellä [11, 12] | Tatti on hiirtä epätarkempi, joten apu kuuluu asiaan | tähtäysapu 0–100 % |
| Red Dead Redemption 2: raskas ja viiveinen ohjaus [13] | Viive tuntuu heti kaikessa | painallus toimii samassa ruudussa |
| Stardew Valleyn kalastus: nopea naputus sattuu osan käsiin, ja pelaajat pyytävät ohitusta [14] | Naputukselle pitää olla vaihtoehto | vuorottelun voi vaihtaa pidoksi |
| Xboxin ja Game Accessibility Guidelinesin ohjeet [15, 16] | Kaikki vaihdettavissa, ohjeet seuraavat vaihtoa, ei pakkoa käyttää kahta tattia | tarkistuslista joka vaiheelle |
| Steam Deckin vaatimukset [17] | Oikeat napin kuvat, kirjoitus ohjaimella, teksti vähintään 9 pikseliä 1280x800-ruudulla | samat rajat |
| Androidin ohjainohjeet [18] | Ei virtuaalista hiirtä pääohjaukseksi, vetämisen tilalle tartu ja päästä | rönttöset, kortit ja rotko |

## Yhteinen kielioppi

| Merkitys | Näppäimistö ja hiiri (oletus) | Ohjain: Xbox / PlayStation | Kosketus |
|---|---|---|---|
| **Pääteko**: puhu, poimi, iske, heitä, hyväksy, jatka | E tai hiiren vasen | A / ✕ | Toiminto |
| **Toinen teko**: käännä, kasta, hylkää, piippari | Q, ja hiiren oikea peleissä, joissa ei tarkenneta | X / □ | toinen nappi |
| **Kolmas teko**: pelin oma lisä | Välilyönti | Y / △ | kolmas nappi |
| **Tarkenna**: kiikari, zoomi, hengityksen pidätys | hiiren oikea pohjassa; Välilyönti niissä peleissä, joissa se on kiikari jo nyt | LT / L2 | Tähtää |
| **Lopeta tai takaisin** | F (Esc taukoon) | B / ○ | Lopeta |
| **Tauko** | Esc | Menu / Options | Valikko |
| **Ohje**: miten tätä pelataan | R | View / Create | ? |

- **B ei tee koskaan mitään muuta** kuin peruu, palaa tai lopettaa. Siksi sitä ei käytetä rytmikaistana eikä iskuna.
- Jokaisesta tulosruudusta jatketaan pääteolla.
- Nykyiset näppäimet jäävät toimimaan siellä, missä pelaaja on niihin tottunut: esimerkiksi golfissa Välilyönti lyö yhä, mutta myös E lyö.
- Mopon selkään nouseminen ja minipelin lopettaminen ovat eri toimintoja. Näppäimistöllä molemmat ovat oletuksena F, mutta ne voi erottaa.
- Maksullinen tai kerran päivässä pelattava peli ei lopu yhdestä painalluksesta: ensimmäinen kysyy "Paina uudestaan, niin peli loppuu".

## Ohjaustilat ja ohjaimen asettelu

Xboxin nimillä; PlayStationin ja Switchin ohjaimella näkyvät omat merkit samoissa paikoissa.

| Nappi | Jalan | Ajo ja lento | Tähtäys ja työkalu | Vuorottelu | Rytmi ja komennot | Tappelu ja pallo | Perus |
|---|---|---|---|---|---|---|---|
| **Vasen tatti** | kävele kameran suuntaan | ohjaa | tähtää, tai kulkee jos pelissä kävellään | vasen ja oikea vuorotellen | suunnat tai sävel | liiku, ylös hyppy, alas torjunta | valitse, säädä |
| **Oikea tatti** | kamera | kamera | tähtää | – | – | – | vieritä, siirrä karttaa |
| **Ristikko** | ylös vinkki, alas syö ja juo, vasen reppu, oikea päiväkirja | kuten jalan | tarkka siirto | vasen ja oikea vuorotellen | neljä kaistaa tai komentoa | sama kuin vasen tatti | valitse |
| **A** | puhu, osta, poimi, avaa | toiminto, työkone alas ja ylös | sama kuin RT | tartu, haukkaa, henki | isku, puhallus, asento | lyönti, laukaus, potku palloon | hyväksy, tee, oikea hetki |
| **X** | kehotteen toinen vaihtoehto | piippari, työkone kiinni | toinen teko: käännä, kasta, pois | toinen teko | – | potku, smash, syöttö | toinen teko |
| **Y** | mopon selkään | pois kyydistä | kolmas teko | – | toinen komento | kassi-isku | kolmas teko |
| **B** | takaisin | takaisin tai lopeta | lopeta | lopeta | lopeta | lopeta | takaisin tai lopeta |
| **LT** | – | jarru ja peruutus | tarkenna: zoomi, kiikari, hengitys | löysää | – | – | pelin oma: katso, löysää |
| **RT** | juokse | kaasu | tee: iske, heitä, ammu, pidä kiinni | – | – | juokse | pelin oma: pidä ja päästä |
| **LB** | pikavalikko (pidä) | pikavalikko (pidä) | edellinen, käännä | vasen käsi | vasen kapula | – | edellinen välilehti, maila, numero |
| **RB** | hyppää | jarru tai käsijarru | seuraava, käännä | oikea käsi | oikea kapula | – | seuraava välilehti, maila, numero |
| **R3** | näkymä: silmistä tai takaa | näkymä | – | – | – | – | – |
| **View** | kartta | kartta tai ohje | ohje | ohje | ohje | ohje | ohje |
| **Menu** | tauko | tauko | tauko | tauko | tauko | tauko | tauko |

**Pikavalikko** (LB pohjassa, valinta tatilla, päästö valitsee): Walkman, seuraava biisi, kännykkä, kännykän ääni, matkaopas ja kellon
kiihdytys. Aika kulkee valikon ajan hitaasti. Näppäimistön pikanäppäimet säilyvät.

## Liikkuminen ja kamera

- **Kävely kulkee kameran suuntaan ulkona ja sisällä.** Vasen tatti ja WASD toimivat samoin joka paikassa, ja hahmo kääntyy kulkusuuntaan.
  Nykyinen tapa (A/D kääntää hahmoa) jää asetukseksi "Kävely: hahmon suuntaan".
- Tatti vähän kallellaan on hidasta kävelyä, pohjassa tavallista. Juoksu on RT, sama sormi kuin mopon kaasu.
- Ajossa liipaisin on portaaton kaasu ja tatti portaaton ohjaus, joten ohjaimella voi ajaa pehmeämmin kuin näppäimillä.
- Kuollut alue lasketaan tatin etäisyydestä, ei akseleittain, ja skaalataan niin, että liike alkaa nollasta [19]. Alkuarvo 0,15.

## Tähtäys tatilla

- Tatti antaa katseen nopeuden, ja sama arvo syötetään peliin samaa reittiä kuin hiiren liike. Kotapihan pelien yhteisessä pohjassa
  (`kota_minigame.gd`) yksi muutos hoitaa noin 20 peliä.
- Kevyt kallistus on hidas ja tarkka, täysi nopea. LT hidastaa vielä 60 %.
- **Tähtäysapu** hidastaa tähtäintä kohteen kohdalla ja vetää sitä hieman kohti. Oletus ohjaimella 40 %, hiirellä 0. Säädettävissä 0–100 %.
- Peleissä, joissa ei kävellä, kumpikin tatti tähtää. Silloin pelin voi pelata yhdellä kädellä.
- Kun tatti palaa keskelle, viimeinen suunta jää voimaan, joten heitto ei nytkähdä irrotettaessa.
- Nuolinäppäimet tähtäävät samoissa peleissä, joten ne saa pelattua myös ilman hiirtä.

## Pelit, jotka tarvitsevat oman ratkaisun

- **ATK-alkeet:** kirjoittaminen on pelin idea, joten se säilyy. Ohjaimella tatti vie pelaajan etusormen kirjaimelta toiselle koneen omalla
  näppäimistöllä ja A painaa. Sormi hakeutuu lähimpään näppäimeen, ja aikarajat väljenevät ohjaimella.
- **EU-tukilomake:** ristikko valitsee ruudun, LB ja RB vaihtavat numeroa, A kirjoittaa sen.
- **Rönttöset:** RT pitää kiinni ja tatti liikuttaa käsiä. Kaulinta, levitystä ja nipistystä ei tarvitse vetää hiirellä.
- **Horizonin maalaus:** vapaa maalaus säilyy. Tatti liikuttaa ruiskua, ja RT:n syvyys on maalin määrä kuten oikeassa ruiskussa.
- **Pajatso:** RT on sormi. Liipaisin jännittää ja päästö lyö, ja tärinä kertoo jännityksen.
- **Lavatanssit:** tanssi on LB/RB-vuorottelua, ja illan valinnat (tuoppi, toiveet, diskopuoli) ovat ristikossa ja X:ssä.

## Ohjeet ruudulla

- Ohjerivi (`hint_bar.gd`) näyttää viimeksi käytetyn laitteen napit. Kuvat tulevat Kenneyn Input Prompts -kokoelmasta (CC0), jossa ovat Xbox,
  PlayStation, Switch, Steam Deck, näppäimistö, hiiri ja kosketus [20].
- **Aloituskortti** ensimmäisellä kerralla: yhden sanan käsky, kaksi tai kolme nappia kuvina ja peli odottaa pääteon. Myöhemmin riittää ohjerivi.
  Kortin saa auki milloin tahansa Ohje-napilla.
- Lähellä olevat huutelevat ohjeita kuten nyt (`huutelu.gd`), ja nappi puheessa on aina oikean laitteen nappi.

## Nappien vaihto

- Nykyinen näkymä ja pelaajien omat näppäimet säilyvät. Vanha asetustiedosto luetaan sellaisenaan.
- Uusi sarake **Ohjain** ja uudet rivit Tarkenna, Lopeta, Tauko ja Ohje. Hedelmäpelin lukitukset ja laulaminen siirtyvät myös asetuksiin.
- Ensin yhteiset napit, sitten halutessa oma poikkeus ohjaustilalle: esimerkiksi ajossa kaasu A:han.
- Ristiriita tarkistetaan saman ohjaustilan sisällä. Siksi H voi olla Walkman kävellessä ja "kotiin" kopterissa ilman, että toinen tyhjenee.
- Valmiit asettelut: Oletus, Vasenkätinen (tatit ja liipaisimet vaihdettu) ja Yksi käsi. Napin kuvat: automaattinen tai valittu laite.
- Tauko-napin voi vaihtaa, mutta se ei voi jäädä tyhjäksi, ettei peliin jää jumiin.

## Helppokäyttö

| Asetus | Vaihtoehdot |
|---|---|
| Vuorottelu ja naputus | naputa / pidä pohjassa, jolloin tahti pysyy tasaisena |
| Pohjassa pidettävät napit | pidä / paina päälle ja pois |
| Juoksu ja tarkennus | pidä / paina päälle ja pois |
| Tähtäysapu | 0–100 % |
| Tattien herkkyys, kuollut alue ja käänteinen pysty | omat kameralle ja tähtäykselle |
| Tärinä | 0–100 % |
| Ajoitusikkuna | tavallinen / väljempi, ei vaikuta palkintoon |

## Kosketus ja selain

- Kosketusnapit saavat merkityksensä samasta ohjaustilasta, joten minipelin napit ovat oikeat ilman erillistä listaa.
- Selaimessa ohjain löytyy vasta, kun siitä painetaan jotain [21]. Päävalikossa lukee siksi "Paina ohjaimen nappia".
- Osa ohjaimista voi näkyä selaimessa väärässä järjestyksessä [22]. Nappien vaihto korjaa sen, ja asia testataan selaimilla erikseen.

## Tekninen rakenne

- Uusi autoload `scripts/ohjaus.gd` (ei `class_name`): viimeksi käytetty laite, voimassa oleva ohjaustila, tattien käsittely, toistuvat
  valikkopainallukset, tärinä ja kysymykset `Ohjaus.lopeta()` ja `Ohjaus.jatka()`.
- Minipeli kertoo tilansa yhdellä rivillä alussaan: `Ohjaus.alku(self, "tahtays")`. Tila poistuu, kun peli poistuu puusta. Pelin omat poikkeukset
  annetaan samalla rivillä. Pelin käynnistys on `main.gd`:ssä 32 kohdassa, joten rivi kuuluu peliin eikä käynnistykseen.
- Tila vaihtaa vain ohjaimen tapahtumat `InputMap`-toiminnoissa. Näppäimet jäävät paikoilleen, joten nykyiset testit ja botit toimivat.
- Kun tila vaihtuu, pohjassa ollut nappi ei laukaise uutta toimintoa ennen kuin se on päästetty irti.
- `settings.gd`, `cam_ctl.gd`, `kota_minigame.gd`, `kasipeli.gd`, `valinta_tyyli.gd`, `menu.gd`, `hint_bar.gd` ja `touch_controls.gd` ovat keskeiset
  muutoskohdat. Esc:n suora luku vaihtuu 59 skriptissä kutsuun `Ohjaus.lopeta()`.
- Valmista lisäosaa (esimerkiksi G.U.I.D.E [23]) ei oteta: pelin omat asetukset, kosketus ja ohjerivi on jo rakennettu, ja kaksi järjestelmää päällekkäin
  olisi raskaampi kuin yksi oma tiedosto.

Kokeiltu Godot 4.7:ssä erillisessä koeprojektissa: ohjaimen nappi laukaisee toiminnon, RT antaa portaattoman arvon `get_axis`-kutsulle, napin voi vaihtaa
toiminnosta toiseen kesken ajon, ja pohjassa ollut toiminto vapautuu vaihdossa. Valikoiden valmiissa `ui_accept`- ja `ui_cancel`-toiminnoissa ei ole
ohjaimen nappia, joten ne lisätään.

## Vaiheet

Jokainen vaihe on oma kokonaisuutensa, jonka jälkeen peli on pelattavissa ja testattu.

| Vaihe | Sisältö | Mitä pelaaja huomaa |
|---|---|---|
| 1. Perusta ja näppäimistö | `ohjaus.gd`, lopeta ja tauko omiksi toiminnoiksi, yhtenäiset pääteko, jatko ja lopetus, kävely kameran suuntaan, asetusten muunnos, tarkistus kiinteistä näppäimistä | sama nappi tekee saman kaikkialla |
| 2. Ohjain maailmassa | kävely, kamera, ajoneuvot, valikot, keskustelut, kartta, vihko, pikavalikko, napin kuvat | tarina ja ajaminen ohjaimella |
| 3. Tähtäys ja työkalu | 36 peliä, tähtäysapu, nuolilla tähtääminen | kotapihan ja retkien pelit ohjaimella |
| 4. Ajo, liike ja rytmi | 33 peliä: ajo, jalan, vuorottelu, rytmi, tappelu ja pallo | kisat, temput, tanssit ja ottelut ohjaimella |
| 5. Valinta, ajoitus ja palvelu | 38 peliä, mukana ATK-alkeet ja lomake | koko peli ohjaimella |
| 6. Viimeistely | aloituskortit, helppokäyttö, tärinä, säätö pelaajien palautteesta | |

## Testaus

- Automaattinen testi käynnistää jokaisen minipelin, pelaa sitä **simuloidulla ohjaimella**, avaa tauon ja lopettaa pelin. Sama ajetaan näppäimistöllä
  ja vaihdetuilla näppäimillä.
- Tarkistus estää uudet kiinteät näppäimet ja ohjetekstit pelikoodissa.
- Kuvat ohjeriveistä ja aloituskorteista kaikilla laitteilla, 1280x800-ruudulla luettavina.
- **Tässä ympäristössä ei ole oikeaa ohjainta.** Simulointi näyttää, että napit toimivat, mutta tuntuman, tähtäysavun ja tärinän säätö vaatii
  ihmisen kokeilemaan. Alkuarvot ovat arvioita siihen asti.

## Päätettävät

1. **Esc minipelissä.** Suositus: avaa tauon (Jatka, Ohje, Ohjaus, Lopeta peli), ja F tai B lopettaa. Vaihtoehto: Esc lopettaa heti kuten nyt.
2. **Kävely.** Suositus: kameran suuntaan ulkona ja sisällä, vanha tapa asetuksena. Vaihtoehto: näppäimistöllä ennallaan, uusi vain ohjaimelle.
3. **Ohjaimen A kävellessä.** Suositus: toiminto, ja hyppy RB:ssä, jolloin A tarkoittaa samaa kaikkialla. Vaihtoehto: A hyppää ja X on toiminto kuten
   monessa toimintapelissä.
4. **Tähtäysapu.** Suositus: ohjaimella oletuksena 40 %. Vaihtoehto: oletuksena pois.

## Jokainen minipeli

Yhteensä 107. Ohjaimella suunnat toimivat aina sekä vasemmalla tatilla että ristikolla, ellei toisin sanota. B lopettaa, Menu on tauko ja View ohje
kaikissa. Viimeinen sarake kertoo, mitä tulee lisää myös näppäimistölle; nykyiset näppäimet jäävät.

### Jalan (3)

| Peli | Nyt | Ohjaimella | Lisää näppäimistölle |
|---|---|---|---|
| Lehdenjako | WASD, E jaa, Shift juokse | vasen tatti, A jaa, RT juokse |  |
| Illalliset Karolineburgissa | WASD, E, Shift juoksu | vasen tatti, A, RT juoksu |  |
| Rasvanappi | WASD konttaa, hiiri katsoo, Shift ripeästi, E tökkää, V kamera | vasen tatti konttaa, oikea katsoo, RT ripeästi, A tökkää, R3 kamera |  |

### Ajo ja lento (12)

| Peli | Nyt | Ohjaimella | Lisää näppäimistölle |
|---|---|---|---|
| Vaala–Jaalanka-ralli | W/S, A/D, Välilyönti käsijarru, V kamera, E tielle, Q biisi | RT kaasu, LT jarru, vasen tatti, RB käsijarru, R3 kamera, A tielle, X biisi |  |
| Kiihdytyskisa mopoilla | W pohjassa, Välilyönti vaihtaa | RT kaasu, A vaihtaa (RB käy myös) |  |
| Pakoajo ja takaa-ajot | W/S, A/D, Välilyönti jarru | RT, LT, vasen tatti, RB |  |
| Jäänhoitokone | W/S, A/D, E kiekko katsomoon | RT, LT, vasen tatti, A kiekko |  |
| Keisarin kyyti | A/D ohjaa, W hoputa, S pidätä | vasen tatti, RT hoputa, LT pidätä |  |
| Pappa-Tunturi-turnajaiset | W kaasu, A/D tähtää, Välilyönti tähtää kilpeen | RT kaasu, oikea tatti tähtää, A kilpeen | E käy myös tähtäykseen |
| Temppu: mummoslalom | W/S, A/D | RT, LT, vasen tatti |  |
| Temppu: laiturihyppy | W, Välilyönti hyppää | RT, RB hyppää |  |
| Temppu: ritarikiihdytys | W, A/D | RT, vasen tatti |  |
| Temppu: torin sankkoralli | W/S, A/D | RT, LT, vasen tatti |  |
| Temppu: mopon keulinta | W nostaa keulan ja pitää sen vihreällä | RT: liipaisimen syvyys säätää keulaa |  |
| RC-helikopteri | WASD, Välilyönti ylös, C alas, Q/E tai hiiri kääntää, P kuva, H kotiin | vasen tatti lentää, oikea kääntää, RT ylös, LT alas, A kuva, Y kotiin |  |

### Tähtäys ja työkalu (36)

| Peli | Nyt | Ohjaimella | Lisää näppäimistölle |
|---|---|---|---|
| Tikanheitto ja treeni | hiiri, E heittää, oikea nappi keskittää | tatti tähtää, RT heittää, LT keskittää | nuolet tähtäävät |
| Metsästys | hiiri, E ampuu, oikea nappi zoomaa | tatti tähtää, RT ampuu, LT zoomaa | nuolet tähtäävät |
| Kertausharjoituksen ammunta | nuolet, Shift hitaasti, Välilyönti hengitys, E laukaus, Q suojaimet | tatti tähtää, LT hengitys ja hidas tähtäys, RT laukaus, X suojaimet | hiiri tähtää |
| Lennokintorjunta | hiiri tai WASD, E tai Välilyönti ampuu, F jatkaa | tatti tähtää, RT ampuu | E jatkaa (nyt F) |
| Esan yövahti | hiiri valaisee, Välilyönti huuda, E puhu, Q halko | tatti valaisee, Y huuda, A puhu, X halko |  |
| Penkkarit | WASD tähtää, E heittää | tatti tähtää, RT heittää | hiiri tähtää |
| Karhun kuvaus | WASD, Välilyönti etsin, rulla zoomi, Q kieli, E kuva | tatti tähtää, LT etsin, LB/RB zoomi, X kieli, RT kuva | oikea nappi pohjassa on etsin |
| Lintubongaus | WASD katse, Välilyönti kiikari, E merkitse | tatti katse, LT kiikari, A merkitse | oikea nappi pohjassa on kiikari |
| Kuvakirkko | hiiri katsoo, A/D kävele, Välilyönti kiikari, Q suntio, E löytö | oikea tatti katsoo, vasen kävelee, LT kiikari, X suntio, A löytö | W/S kallistaa katsetta |
| Ampiaispesä | hiiri, E pohjassa suihkuttaa | tatti tähtää, RT suihkuttaa | nuolet tähtäävät |
| Halonhakkuu | hiiri, E nosta ja iske, Q tai rulla kääntää | tatti tähtää, RT iske, LB/RB kääntää pölkkyä | nuolet tähtäävät |
| Sahaus | hiiri tai W/S sahaa, A/D pitää suorassa | tatti edestakaisin sahaa, sivulle oikaisee, RT aloittaa |  |
| Laiturin korjaus | hiiri, E | tatti tähtää, RT työkalu | nuolet tähtäävät |
| Savusauna: lauteet | hiiri, E | tatti tähtää, RT työkalu | nuolet tähtäävät |
| Savusauna: ovi | hiiri, E pohjassa | tatti tähtää, RT pohjassa | nuolet tähtäävät |
| Savusauna: räppänä | hiiri, E pohjassa | tatti tähtää, RT pohjassa | nuolet tähtäävät |
| Savusauna: tervaus | hiiri, A/D kulje, E tervaa, Q kasta | oikea tatti harja, vasen kulkee, RT tervaa, X kasta | W/S nostaa harjaa |
| Savusauna: kivien keruu | hiiri, E sankoon, Q heitä pois | tatti tähtää, RT sankoon, X pois | nuolet tähtäävät |
| Savusauna: kiuaskivet | hiiri, E nosta ja lado, Q takaisin | tatti tähtää, RT nosta ja lado, X takaisin | nuolet tähtäävät |
| Tervahauta | hiiri, E turve, Q ilmareikä | tatti tähtää, RT turve, X ilmareikä | nuolet tähtäävät |
| Rännien putsaus | hiiri, A/D tasapaino, E kourii | oikea tatti katsoo, vasen tasapaino, RT kourii | W/S kallistaa katsetta |
| PA-laitteet | hiiri, E kytke, Q johto pois, A/D siirry, rulla | oikea tatti tähtää, vasen siirtyy, RT kytke, X johto pois, LB/RB säätö | W/S kallistaa katsetta |
| Tynnyrisaunan korjaus | hiiri, E, Q lukitse vanne, Välilyönti neuvo, F jatkaa | tatti tähtää, RT, X lukitse, Y neuvo | nuolet tähtäävät, E jatkaa (nyt F) |
| Horizonin korjaus | hiiri, E pohjassa, hiiri vasemmalle vääntää, Q laske | tatti tähtää, RT pitää kiinni, tatti vääntää, X laske | nuolet tähtäävät ja vääntävät |
| Horizonin maalaus | hiiri maalaa, A/D näkymä, W/S suutin, rulla väri, Välilyönti kumoa, E valmis | vasen tatti ruisku, RT maalaa (syvyys = paksuus), LT tarkka, LB/RB näkymä, ristikko väri ja suutin, Y kumoa, A valmis | nuolet liikuttavat ruiskua |
| Salainen maalaus | hiiri tai WASD, E suihkuttaa, Välilyönti ravistaa | tatti liikuttaa, RT suihkuttaa, Y ravistaa |  |
| Rönttöset | kaikki vedetään hiirellä | tatti liikuttaa käsiä, RT pitää kiinni: kauli, levitä, nipistä, voitele | nuolet ja E toimivat |
| Räkäleima | hiiri tai WASD, E painaa, Välilyönti kostuttaa, Q harhauttaa | tatti vie kämmentä, RT painaa, Y kostuttaa, X harhauttaa |  |
| Korkkiläpsy | hiiri tai A/D, Välilyönti tai E läpsäyttää | tatti tähtää, A läpsäyttää |  |
| Tiskaus | E tai hiiri hankaa, A/D kaappiin | tatti hankaa, LB/RB valitsee kaapin |  |
| Suihku | W/S kohta, E saippuoi, A/D suihkun alle, Välilyönti lämpö | vasen tatti, A saippuoi, Y lämpö |  |
| Vessa ja huussi | hiiri tai WASD, Välilyönti tai E | tatti, A |  |
| Hiidenportin rotko | hiiri tähtää otteen, pohjassa ja irti, Välilyönti ravistaa | tatti valitsee otteen, RT puristaa, Y ravistaa | nuolet valitsevat otteen, E puristaa |
| Kalastus veneellä | W/S airot, A/D käännös, E heitto ja kelaus | vasen tatti soutaa, RT heittää ja kelaa, tärinä kertoo tärpin |  |
| Kalastus rannalta | E heitto, tartu ja kelaa | RT heittää ja kelaa, tärinä kertoo tärpin |  |
| Karaoke ja laulu | hiiri tai W/S sävel, Välilyönti laulaa | vasen tatti sävel, A laulaa, ristikko valitsee kappaleen | E laulaa myös |

### Vuorottelu (6)

| Peli | Nyt | Ohjaimella | Lisää näppäimistölle |
|---|---|---|---|
| Kädenvääntö | E tartu, A/D vuorotellen | A tartu, LB/RB vuorotellen |  |
| Maken pelastus | E tartu, A/D vuorotellen | A tartu, LB/RB vuorotellen |  |
| Mega Manta | Välilyönti haukkaa, A/D pureskele, W limua | A haukkaa, LB/RB pureskele, X limua | E haukkaa ja Q juo myös |
| Uintikilpailu | Välilyönti lähtö ja henki, A/D vedot | A lähtö ja henki, LB/RB vedot |  |
| Muikunverkot | WASD soutu, A/D vetää, S löysää, E nosta | vasen tatti soutaa, LB/RB vetää, LT löysää, A nosta |  |
| Lavatanssit | A/D tahdissa, E hae, Q ulos, F diskopuolelle, T tuoppi, W/S toiveet | LB/RB tahdissa, A hae, ristikko toiveet ja tuoppi, X diskopuolelle, B ulos | F lopettaa kuten muualla |

### Rytmi ja komennot (8)

| Peli | Nyt | Ohjaimella | Lisää näppäimistölle |
|---|---|---|---|
| Sivikki-disko | A, S, W, D (neljä kaistaa) | ristikko tai vasen tatti | nuolet |
| Klonkku | neljä suuntaa | ristikko tai vasen tatti |  |
| Treenirumpali | A virveli, D hi-hat, Välilyönti basso | LB virveli, RB hi-hat, A basso |  |
| Sotilassoittokunta | A/D kapulat, E merkki ja pysäytys | LB/RB kapulat, A merkki ja pysäytys |  |
| Sulkeiset | nuolet komentoina, E asento, Välilyönti lepo | ristikko komentoina, A asento, Y lepo |  |
| Valatilaisuus | A/D huojunta, E pidätä ja toista, nuolet komentoina | vasen tatti huojunta, A pidätä ja toista, ristikko komentoina |  |
| Suvivirsi | W/S sävel, E puhalla | vasen tatti tai ristikko sävel, A puhalla |  |
| Tankotanssi | Välilyönti tai E oikealla hetkellä | A oikealla hetkellä |  |

### Tappelu ja pallo (4)

| Peli | Nyt | Ohjaimella | Lisää näppäimistölle |
|---|---|---|---|
| Tappelu | A/D, W hyppy, S torju, J, K, L, yhdistelmät | vasen tatti tai ristikko, ylös hyppy, alas torju, A lyönti, X potku, Y kassi |  |
| Pihapingis | A/D, W hyppy, J lyönti, K smash | vasen tatti, A lyönti, X smash | F lopettaa myös |
| Salibandy | WASD, E laukaus, Välilyönti syöttö, Shift juoksu | vasen tatti, A laukaus, X syöttö, RT juoksu |  |
| Rantajalkapallo | WASD, E potku, Välilyönti nosto, Shift juoksu | vasen tatti, A potku (pidä = kova), X nosto, RT juoksu |  |

### Perus: valinta, ajoitus ja palvelu (38)

| Peli | Nyt | Ohjaimella | Lisää näppäimistölle |
|---|---|---|---|
| Golf ja Neittävän Open | A/D tähtää, W/S maila, Välilyönti kolme kertaa | vasen tatti tähtää, LB/RB maila, A kolme kertaa | E on pääteko ohjetekstissäkin |
| Yögolf | kuten golf, A/D tasapaino | kuten golf, vasen tatti tasapaino |  |
| Cooperin testi | W/S kiristä ja hellitä | vasen tatti ylös ja alas |  |
| Löylykisa | E tai Välilyönti hengitä | A hengitä |  |
| Laavun löylykisa | E tai Välilyönti hengitä | A hengitä |  |
| Lettukisa | E tai Välilyönti haukkaa | A haukkaa |  |
| Pitsahaaste | E haukkaa, Välilyönti kokista | A haukkaa, Y kokista |  |
| Helikopterikisa | suunnat tai hiiri, Välilyönti tai E jatkaa | vasen tatti, A jatkaa |  |
| Kelanvaihto (Kino Sisu) | E oikealla merkillä | A oikealla merkillä |  |
| Filmin liimaus (Kino Kalevala) | A/D liu'uta, E pohjassa | vasen tatti liu'uttaa, A pohjassa |  |
| Perhonsidonta | W/S rivi, A/D vaihtoehto, E sitomaan ja ajoitus | ristikko valitsee, A sitoo |  |
| Pajatso | E pohjassa jännittää sormea, Välilyönti peukalo, S saatto, W maksuvipu, K tönäise | RT = sormi: pidä ja päästä, Y peukalo, LT saatto, X maksuvipu, R3 tönäise |  |
| Hedelmäpeli | E pelaa, A/D panos, W voitonmaksu, 1–3 lukitus | A pelaa, ristikko panos, X voitonmaksu, LB, Y ja RB lukitsevat kelat 1–3 | lukitusnäppäimet asetuksiin |
| Bingoilta | suunnat tussi, E leimaa, Q taulu, Välilyönti BINGO | vasen tatti tussi, A leimaa, LT taulu, Y BINGO |  |
| ATK-alkeet | kirjoitetaan näppäimistöllä, hiiri koneen hiirenä | yhden sormen järjestelmä: tatti vie etusormen kirjaimelle, A painaa; hiiritehtävässä tatti on hiiri |  |
| EU-tukilomake | nuolet ruutu, Välilyönti rasti, 0–9 kirjoittaa | ristikko ruutu, X rasti, LB/RB vaihtaa numeroa, A kirjoittaa |  |
| Leijonien radio | A/D antenni, E kahvit | vasen tatti antenni (tärinä kertoo kuuluvuuden), A kahvit |  |
| Taulujen suoristus | A/D naru, E lukitse | vasen tatti naru, A lukitse |  |
| Kipinävuoro | E halko, Välilyönti pilke, W/S venttiili, Q vaihda halko, A/D sytyke | A halko, Y pilke, ristikko venttiili ja sytyke, X vaihda halko |  |
| Muikkukeittokoju | A/D liekki, Q perkaa, Välilyönti kalat, S liemi, E annostele | vasen tatti liekki, X perkaa, Y kalat, LT liemi, A annostele |  |
| Sotilaskodin vuoro | A/D valitse, E pohjassa kaataa kahvia | ristikko valitse, A tai RT kaataa, tärinä kertoo täyttymisestä |  |
| Teatterin lavamies | A/D juokse ja köydet, E tarttuu | vasen tatti juokse ja köydet, A tarttuu |  |
| Vaalihuone | E lippu, S käännytä, Välilyönti leimaa | A lippu, X käännytä, Y leimaa | Q käännyttää myös |
| Torimyynti | W/S pyyntö, E myy, Välilyönti hyväksy, Q ei kauppaa | ristikko pyyntö, A myy, Y hyväksy, X ei kauppaa |  |
| Radio Kajaus | A/D kortit, E levy | ristikko kortit, A levy |  |
| Sulkuvahti | A/D juokse, E portti, Välilyönti luukku | vasen tatti juokse, A portti, Y luukku |  |
| Kirjastoauto | nuolet kirja, E ota, Q anteeksi, Välilyönti en lainaa | ristikko kirja, A ota, X anteeksi, Y en lainaa |  |
| Runonlausunta | nuolet tai hiiri sana, E lausu | ristikko sana, A lausu |  |
| Räsytuppi | A/D kortti, E pelaa, Välilyönti näytä | ristikko kortti, A pelaa, Y näytä |  |
| Tuparit | W/S volyymi, Välilyönti hys, E kiellä Jonia | ristikko volyymi, Y hys, A kiellä Jonia |  |
| Lotto | nuolet numero, E rasti, Välilyönti loput | ristikko numero, A rasti, Y loput |  |
| Sytkäri ja kolmiomittaus | E tai Välilyönti | A |  |
| Kabinetti | E jää, F lähde | A jää, B lähde |  |
| Temppu: kaljakorikeinu | A/D tasapaino | vasen tatti tasapaino |  |
| Temppu: ostoskärryralli | A/D nojaa | vasen tatti nojaa |  |
| Temppu: tynnyrissä mäkeä | A/D ohjaa, Välilyönti jarruttaa | vasen tatti ohjaa, LT jarruttaa |  |
| Temppu: patsaan hatutus | Välilyönti pohjassa etenee | A pohjassa etenee | E käy myös |
| Temppu: rullalautailu | Välilyönti ollie | A ollie | E käy myös |

## Lähteet

Luettu 1.1.2027.

1. [WarioWaren suunnittelu (GamesRadar)](https://www.gamesradar.com/warioware-inc-minigame-mania-rnailed-generations)
2. [Iwata Asks: WarioWare Smooth Moves](https://iwataasks.nintendo.com/interviews/wii/warioware_smooth_moves/0/2)
3. [Steam Input: toimintojoukot](https://partner.steamgames.com/doc/features/steam_controller/concepts)
4. [Yakuza: Like a Dragon, ohjaus](https://samurai-gamers.com/yakuza-like-a-dragon/game-controls-19/)
5. [Yakuza: Like a Dragon, karaoke](https://samurai-gamers.com/yakuza-like-a-dragon/karaoke-mini-game-guide/)
6. [GTA V, golf](https://www.gamepressure.com/gtav/golf/z6567d)
7. [GTA V, tikka](https://gtabase.com/grand-theft-auto-v/side-missions/darts)
8. [Farming Simulator 19, ohjaus](https://www.gamepressure.com/farming-simulator-19/controls/zeba47)
9. [Forza Motorsport, ohjaus](https://strategywiki.org/wiki/Forza_Motorsport/Controls)
10. [The Last of Us Part II, helppokäyttö](https://www.playstation.com/en-gb/games/the-last-of-us-part-ii/accessibility/)
11. [GDC: tähtäysavun tekniikat](https://gdcvault.com/play/1017942/Techniques-for-Building-Aim-Assist)
12. [Halo, tähtäysapu](https://www.halopedia.org/Aim_assist)
13. [Red Dead Redemption 2, ohjauksen viive](https://www.pushsquare.com/news/2018/11/red_dead_redemption_2s_sluggish_controls_analysed)
14. [Stardew Valley, keskustelu kalastuksesta](https://forums.stardewvalley.net/threads/accessibility.49192/latest)
15. [Xbox Accessibility Guideline 107](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107)
16. [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/full-list/)
17. [Steam Deckin yhteensopivuus](https://partner.steamgames.com/doc/steamdeck/compat)
18. [Android: ohjaintuen suositukset](https://developer.android.com/games/sdk/game-controller/recommended-practices)
19. [Tatin kuollut alue (Game Developer)](https://www.gamedeveloper.com/disciplines/doing-thumbstick-dead-zones-right)
20. [Kenney Input Prompts (CC0)](https://kenney.nl/assets/input-prompts)
21. [MDN: Gamepad API](https://developer.mozilla.org/en-US/docs/Web/API/Gamepad_API/Using_the_Gamepad_API)
22. [Godot-foorumi: napit selaimessa](https://forum.godotengine.org/t/input-map-joypad-event-button-changes-in-web-build/139566)
23. [G.U.I.D.E, Godotin ohjauslisäosa](https://godotneers.github.io/G.U.I.D.E/)
24. [Godot 4.7: ohjaimet](https://docs.godotengine.org/en/4.7/tutorials/inputs/controllers_gamepads_joysticks.html)
