# Ohjauksen suunnitelma: näppäimistö, peliohjain ja kosketus

**Tila: ehdotus 1.1.2027, ei toteutettu.** **Näppäimistö ja hiiri on pelin pääasiallinen ohjaustapa** (käyttäjän linjaus 1.1.2027);
peliohjain ja kosketus tulevat sen rinnalle. Mitään peliä, toimintoa tai näppäinten vaihtoa ei poisteta. Nykyinen ohjaus on
kuvattu tiedostossa [ohjaus.md](ohjaus.md).

## Lyhyesti

Pelissä on 107 minipeliä ja temppua, ja jokainen on keksinyt ohjauksensa itse. Siksi sama nappi tarkoittaa eri peleissä eri asiaa. Ehdotus:

1. **Näppäimistö ja hiiri ensin.** Jokainen peli suunnitellaan, säädetään ja testataan ensin niillä. Ohjain sovitetaan valmiiseen peliin, eikä
   mitään yksinkertaisteta tai hidasteta ohjaimen takia.
2. **Yhteinen kielioppi.** Hiiren vasen ja E ovat aina pääteko, hiiren oikea ja Q toinen teko, rulla vaihtaa tai säätää, F lopettaa ja Esc on tauko.
3. **Hiiri käyttöön kaikkialla.** Valinnat voi klikata, rulla toimii samoin joka pelissä, ja tappelussakin lyödään hiirellä. 59 peliä saa
   parannuksia näppäimistölle ja hiirelle, ja loput 48 noudattavat sääntöä jo nyt ja pysyvät ennallaan.
4. **Seitsemän ohjaustilaa** (jalan, ajo, tähtäys, vuorottelu, rytmi, tappelu ja pallo, perus). Minipeli ilmoittaa tilansa yhdellä rivillä. Tila antaa
   ohjaimen napit, kosketusnapit ja näppäinten ristiriitatarkistuksen.
5. **Peliohjain on täysi toinen ohjaustapa:** koko pelin voi pelata myös sillä, ja ruudun ohjeet vaihtuvat vasta, kun ohjainta oikeasti käytetään.
6. **Nappien vaihto laajenee.** Kaikki nykyinen säilyy, ja mukaan tulevat lopetus, tauko, tarkennus ja ohjaimen napit.

## Mikä nyt hankaloittaa

Koodista käyty läpi kaikki minipelit, temput, ajoneuvot ja valikot (main `d79eb130`).

| Havainto | Missä | Seuraus pelaajalle |
|---|---|---|
| Pääteko on useimmiten E, mutta Megamantassa, golfin ohjeissa, korkkiläpsyssä ja osassa tempuista Välilyönti | pelien omat `_process`-funktiot | sormi hakee väärää nappia joka pelin alussa |
| Jatkaminen tulosruudusta on E, mutta golfissa Välilyönti ja lennokeissa ja tynnyrisaunan korjauksessa F, joka muualla lopettaa | tulosruudut | vahingossa lopetettu tai jumiin jäänyt ruutu |
| F lopettaa minipelin, mutta lavalla F vie diskopuolelle ja Q ulos; uinti ja pingis neuvovat vain Esc:n; maailmassa F nousee mopon selkään | `lava_game.gd`, `uinti_game.gd`, `pingis_game.gd` | sama nappi, kolme merkitystä |
| Esc on kirjoitettu koodiin 59 skriptissä, eikä sitä voi vaihtaa. Minipelissä se keskeyttää pelin heti kysymättä | `KEY_ESCAPE` | maksettu tai kerran päivässä pelattava peli loppuu yhdestä vahinkopainalluksesta |
| Kävely toimii ulkona eri tavalla kuin sisällä: ulkona A/D kääntää hahmoa, sisällä se kävelee ruudun sivulle | `on_foot.gd`, `player_walker.gd` | ovesta kulkiessa ohjaus vaihtuu |
| Noin 20 pelissä tähdätään vain hiirellä | `kota_minigame.gd` ja sen lapset, tikka, metsästys, rönttöset, rotko, maalaus | pelkkä näppäimistö ei riitä, eikä niihin voi lisätä ohjainta |
| Hiiren oikea nappi on maailmassa ja useimmissa peleissä sama kuin Välilyönti (hyppy, jarru), kotapihan peleissä sama kuin Q ja tikassa ja metsästyksessä tarkennus | `settings.gd KEY_ROWS`, `kota_minigame.gd` | oikean napin merkitys pitää arvata joka pelissä |
| Tappelu ja pihapingis ovat J, K ja L -näppäimissä, eikä hiiri tee niissä mitään | `fight.gd`, `pingis_game.gd` | oikea käsi pitää siirtää hiireltä kesken pelin |
| Yli kymmenessä valinta- ja palvelupelissä kohdetta ei voi osoittaa hiirellä (Radio Kajaus, torimyynti, kirjastoauto, perhonsidonta, sotilaskoti ja muita); vasen nappi on vain E:n kopio | pelien omat `_process`-funktiot | selataan näppäimillä, vaikka hiiri on kädessä |
| Mopon ja autojen ohjaus kääntyy näppäimestä heti täydellä voimalla; rallissa, traktorissa ja jäänhoitokoneessa se pehmenee | `mopo.gd` | suoralla ajaminen on nykimistä |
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
| WarioWare: satoja minipelejä, ohjaus on suuntaristi ja yksi nappi, ja alussa näkyy yhden sanan käsky [1, 2] | Minipelien määrä ei haittaa, kun kielioppi on pieni ja sama | pääteko on aina sama, ja aloituskortissa on yksi käsky: "KAULI!" |
| Steam Input: toimintojoukot (valikko, ajo, kävely) vaihtuvat tilanteen mukaan [3] | Napit riittävät, kun vain yksi joukko on voimassa | seitsemän ohjaustilaa |
| Yakuza: Like a Dragon: hyväksy ja peru pysyvät, ja minipeleissä on omat ohjeet [4, 5] | Erikoisnapit saavat vaihtua, perusnapit eivät | pääteko ja lopetus eivät koskaan vaihdu |
| GTA V: golfissa tähtäys ja ajoitus ovat erikseen, ja tikassa käsi vakautuu vain hetkeksi [6, 7] | Tarkka peli toimii tatilla, kun tarkennus on oma nappinsa | tarkennus rauhoittaa kättä hiirellä ja ohjaimella |
| Farming Simulator: paljon toimintoja, apunäppäin ja ruudun ohjeikkuna [8] | Harvoin tarvittavat toiminnot apunapin taakse, ohje näkyviin | pikavalikko X-näppäimestä ja LB:stä |
| Forza: RT kaasu, LT jarru [9] | Ajossa kannattaa noudattaa vakiintunutta tapaa | sama kaikissa ajoneuvoissa |
| The Last of Us Part II: kaikki napit vaihdettavissa, naputus pidoksi ja pito vaihdoksi [10] | Helppokäyttö on asetus, ei erillinen vaikeustaso | samat kaksi valintaa |
| Halo ja GDC: kitka ja veto kohteen lähellä [11, 12] | Tatti on hiirtä epätarkempi, joten apu kuuluu asiaan | tähtäysapu 0–100 % |
| Red Dead Redemption 2: raskas ja viiveinen ohjaus [13] | Viive tuntuu heti kaikessa | painallus toimii samassa ruudussa |
| Stardew Valleyn kalastus: nopea naputus sattuu osan käsiin, ja pelaajat pyytävät ohitusta [14] | Naputukselle pitää olla vaihtoehto | vuorottelun voi vaihtaa pidoksi |
| Xboxin ja Game Accessibility Guidelinesin ohjeet [15, 16] | Kaikki vaihdettavissa, ohjeet seuraavat vaihtoa, ei pakkoa käyttää kahta tattia | tarkistuslista joka vaiheelle |
| Steam Deckin vaatimukset [17] | Oikeat napin kuvat, kirjoitus ohjaimella, teksti vähintään 9 pikseliä 1280x800-ruudulla | samat rajat |
| Androidin ohjainohjeet [18] | Ei virtuaalista hiirtä pääohjaukseksi, vetämisen tilalle tartu ja päästä | rönttöset, kortit ja rotko |

## Yhteinen kielioppi

| Merkitys | Näppäimistö ja hiiri | Ohjain: Xbox / PlayStation | Kosketus |
|---|---|---|---|
| **Pääteko**: puhu, poimi, iske, heitä, hyväksy, jatka | hiiren vasen tai E | A / ✕ | Toiminto |
| **Toinen teko**: käännä, kasta, hylkää, ravista | hiiren oikea tai Q (ja Välilyönti, jos peli käyttää sitä nyt) | X / □ | toinen nappi |
| **Tarkenna**: kiikari, zoomi, hengityksen pidätys | hiiren oikea pohjassa | LT / L2 | Tähtää |
| **Vaihda tai säädä**: maila, kortti, zoomi, liekki | rulla, tai W/S ja A/D | LB ja RB / L1 ja R1 | nuolet |
| **Kolmas teko**: pelin oma lisä | Välilyönti | Y / △ | kolmas nappi |
| **Lopeta tai takaisin** | F | B / ○ | Lopeta |
| **Tauko** | Esc | Menu / Options | Valikko |
| **Ohje**: miten tätä pelataan | R | View / Create | ? |

- Hiiren oikea nappi on tarkennus, jos pelissä on sellainen, ja muuten toinen teko.
- Jokaisesta tulosruudusta jatketaan pääteolla.
- Nykyiset näppäimet jäävät toimimaan: esimerkiksi golfissa Välilyönti lyö yhä, mutta myös vasen nappi ja E lyövät, ja tappelussa J, K ja L säilyvät.
- F ja ohjaimen B eivät tee minipelissä mitään muuta kuin lopettavat.
- Mopon selkään nouseminen ja minipelin lopettaminen ovat eri toimintoja. Molemmat ovat oletuksena F, mutta ne voi erottaa.
- Maksullinen tai kerran päivässä pelattava peli ei lopu yhdestä painalluksesta: ensimmäinen kysyy "Paina uudestaan, niin peli loppuu".

## Näppäimistö ja hiiri ohjaustiloittain

- **Jalan:** WASD = kävele kameran suuntaan; Hiiri = kamera; Hiiren vasen / E = puhu, osta, poimi, avaa; Hiiren oikea / Q = kehotteen toinen vaihtoehto; Välilyönti = hyppää; Shift = juokse; F = mopon selkään; X = pikavalikko (pidä), uusi; T, M, I, O, R = syö, kartta, reppu, päiväkirja, vinkki; H, N, P, U, B, G = Walkman, biisi, kännykkä, ääni, matkaopas, kello; V = näkymä: silmistä tai takaa; Esc = tauko
- **Ajo ja lento:** W / S = kaasu, jarru ja peruutus; A / D = ohjaa: lyhyt painallus vähän, pito enemmän; Hiiri = katso ympärille; Hiiren oikea / Välilyönti = jarru tai käsijarru; Hiiren vasen / E = toiminto, työkone alas ja ylös; Q = piippari, työkone kiinni; F = pois kyydistä; X = pikavalikko (pidä), uusi; V = näkymä; M / R = kartta, vinkki; Esc = tauko
- **Tähtäys ja työkalu:** Hiiri = tähtää; Hiiren vasen / E = tee: iske, heitä, ammu, pidä kiinni; Hiiren oikea / Q = tarkenna, tai toinen teko: käännä, kasta, ravista; Rulla = käännä, zoomaa, vaihda; Välilyönti = kolmas teko; WASD = kulje, tai tähtää ilman hiirtä; F = lopeta; R = ohje; Esc = tauko
- **Vuorottelu:** A / D = vasen ja oikea käsi vuorotellen; Hiiren vasen / E = tartu, haukkaa, hengitä; Hiiren oikea / Q = toinen teko; W / S = soutu, löysää; F = lopeta; R = ohje; Esc = tauko
- **Rytmi ja komennot:** WASD = suunnat, kaistat ja sävel (myös nuolet); Hiiren vasen / E = isku, puhallus, asento; Hiiren oikea / Välilyönti = toinen komento, rummuissa basso; F = lopeta; R = ohje; Esc = tauko
- **Tappelu ja pallo:** WASD = liiku, hyppää, torju; Hiiren vasen / J = lyönti, laukaus, potku palloon; Hiiren oikea / K = potku, smash, syöttö; Q / L = kassi-isku; Shift = juokse; E = lyönti ja laukaus kuten hiiren vasen; F = lopeta; R = ohje; Esc = tauko
- **Perus:** Hiiri = osoita ja korosta; Hiiren vasen / E = klikkaa, hyväksy, oikea hetki; Hiiren oikea / Q = toinen teko; Rulla = selaa, säädä; WASD = valitse ja säädä ilman hiirtä; Välilyönti = kolmas teko; F = takaisin tai lopeta; R = ohje; Esc = tauko

- **Maailman pikanäppäimet säilyvät** (T, M, I, O, R, V, H, N, P, U, B, G). Harvoin käytettyjen rinnalle tulee pikavalikko X-näppäimestä:
  pidä pohjassa, osoita hiirellä, päästä. Siitä löytyvät Walkman, kännykkä, matkaopas ja kello, kun kirjain ei ole muistissa.
- **Kävellessä hiiren oikea nappi** vaihtuu hypystä toiseksi teoksi. Hyppy on Välilyönti. Ajossa oikea nappi jarruttaa kuten nyt.
- **Mopon ja autojen ohjaus pehmenee:** lyhyt painallus korjaa vähän, pito kääntää enemmän. Täysi kääntökyky ei muutu.
- **Hiiren eleet säilyvät sellaisinaan:** sahaus, kaulinta, maalaus ja hankaus ovat hiirellä parhaimmillaan.
- **Klikattavissa peleissä kursori on näkyvissä** ja korostaa kohteen. Näppäimet toimivat rinnalla.
- Tähtäysapua tai hidastuksia ei lisätä hiirelle.

## Ohjaustilat ja ohjaimen asettelu

Toinen ohjaustapa, sovitettu edellisen päälle. Xboxin nimillä; PlayStationin ja Switchin ohjaimella näkyvät omat merkit samoissa paikoissa.

| Nappi | Jalan | Ajo ja lento | Tähtäys ja työkalu | Vuorottelu | Rytmi ja komennot | Tappelu ja pallo | Perus |
|---|---|---|---|---|---|---|---|
| **Vasen tatti** | kävele kameran suuntaan | ohjaa | tähtää, tai kulkee jos pelissä kävellään | vasen ja oikea vuorotellen | suunnat tai sävel | liiku, ylös hyppy, alas torjunta | valitse, säädä |
| **Oikea tatti** | kamera | kamera | tähtää | – | – | – | vieritä, siirrä karttaa |
| **Ristikko** | ylös vinkki, alas syö ja juo, vasen reppu, oikea päiväkirja | kuten jalan | tarkka siirto | vasen ja oikea vuorotellen | neljä kaistaa tai komentoa | sama kuin vasen tatti | valitse |
| **A** | puhu, osta, poimi, avaa | toiminto, työkone alas ja ylös | sama kuin RT | tartu, haukkaa, henki | isku, puhallus, asento | lyönti, laukaus, potku palloon | hyväksy, tee, oikea hetki |
| **X** | kehotteen toinen vaihtoehto | piippari, työkone kiinni | toinen teko: käännä, kasta, pois | toinen teko | toinen komento | potku, smash, syöttö | toinen teko |
| **Y** | mopon selkään | pois kyydistä | kolmas teko | – | – | kassi-isku | kolmas teko |
| **B** | takaisin | takaisin tai lopeta | lopeta | lopeta | lopeta | lopeta | takaisin tai lopeta |
| **LT** | – | jarru ja peruutus | tarkenna: zoomi, kiikari, hengitys | löysää | – | – | pelin oma: katso, löysää |
| **RT** | juokse | kaasu | tee: iske, heitä, ammu, pidä kiinni | – | – | juokse | pelin oma: pidä ja päästä |
| **LB** | pikavalikko (pidä) | pikavalikko (pidä) | edellinen, käännä | vasen käsi | vasen kapula | – | edellinen välilehti, maila, numero |
| **RB** | hyppää | jarru tai käsijarru | seuraava, käännä | oikea käsi | oikea kapula | – | seuraava välilehti, maila, numero |
| **R3** | näkymä: silmistä tai takaa | näkymä | – | – | – | – | – |
| **View** | kartta | kartta tai ohje | ohje | ohje | ohje | ohje | ohje |
| **Menu** | tauko | tauko | tauko | tauko | tauko | tauko | tauko |

**Pikavalikko** (LB pohjassa, valinta tatilla, päästö valitsee) on sama kuin näppäimistön X: Walkman, seuraava biisi, kännykkä, kännykän ääni,
matkaopas ja kellon kiihdytys. Aika kulkee valikon ajan hitaasti.

## Liikkuminen ja kamera

- **Kävely kulkee kameran suuntaan ulkona ja sisällä.** WASD liikuttaa, hiiri kääntää kameraa, ja hahmo kääntyy kulkusuuntaan. Ohjaimen vasen tatti
  toimii samoin. Nykyinen tapa (A/D kääntää hahmoa) jää asetukseksi "Kävely: hahmon suuntaan".
- Tatti vähän kallellaan on hidasta kävelyä, pohjassa tavallista. Juoksu on RT, sama sormi kuin mopon kaasu.
- Ajossa liipaisin on portaaton kaasu ja tatti portaaton ohjaus, joten ohjaimella voi ajaa pehmeämmin kuin näppäimillä.
- Kuollut alue lasketaan tatin etäisyydestä, ei akseleittain, ja skaalataan niin, että liike alkaa nollasta [19]. Alkuarvo 0,15.

## Tähtäys ohjaimella ja näppäimillä

Hiirellä tähtäys pysyy ennallaan. Muille laitteille:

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

- Ohjerivi (`hint_bar.gd`) näyttää oletuksena näppäimet ja hiiren. Ohjaimen kuvat tulevat vasta, kun ohjaimen nappia painetaan tai tattia
  käännetään selvästi, ja näppäimet palaavat heti näppäimestä tai hiirestä. Kytketty mutta käyttämätön ohjain ei vaihda mitään. Kuvat tulevat Kenneyn Input Prompts -kokoelmasta (CC0), jossa ovat Xbox,
  PlayStation, Switch, Steam Deck, näppäimistö, hiiri ja kosketus [20].
- **Aloituskortti** ensimmäisellä kerralla: yhden sanan käsky, kaksi tai kolme nappia kuvina ja peli odottaa pääteon. Myöhemmin riittää ohjerivi.
  Kortin saa auki milloin tahansa Ohje-napilla.
- Lähellä olevat huutelevat ohjeita kuten nyt (`huutelu.gd`), ja nappi puheessa on aina oikean laitteen nappi.

## Nappien vaihto

- Nykyinen näkymä ja pelaajien omat näppäimet säilyvät. Vanha asetustiedosto luetaan sellaisenaan.
- Uudet rivit Toinen teko, Tarkenna, Lopeta, Tauko, Ohje ja Pikavalikko, myös hiiren napeille ja rullalle. Ohjaimelle tulee oma välilehti. Hedelmäpelin lukitukset ja laulaminen siirtyvät myös asetuksiin.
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
- Tila vaihtaa `InputMap`-toiminnoissa ohjaimen tapahtumat ja hiiren oikean napin. Näppäimet jäävät paikoilleen, joten nykyiset testit ja botit
  toimivat.
- Kun tila vaihtuu, pohjassa ollut nappi ei laukaise uutta toimintoa ennen kuin se on päästetty irti.
- `settings.gd`, `cam_ctl.gd`, `kota_minigame.gd`, `kasipeli.gd`, `valinta_tyyli.gd`, `menu.gd`, `hint_bar.gd` ja `touch_controls.gd` ovat keskeiset
  muutoskohdat. Esc:n suora luku vaihtuu 59 skriptissä kutsuun `Ohjaus.lopeta()`.
- Valmista lisäosaa (esimerkiksi G.U.I.D.E [23]) ei oteta: pelin omat asetukset, kosketus ja ohjerivi on jo rakennettu, ja kaksi järjestelmää päällekkäin
  olisi raskaampi kuin yksi oma tiedosto.

Kokeiltu Godot 4.7:ssä erillisessä koeprojektissa: ohjaimen nappi laukaisee toiminnon, RT antaa portaattoman arvon `get_axis`-kutsulle, napin voi vaihtaa
toiminnosta toiseen kesken ajon, ja pohjassa ollut toiminto vapautuu vaihdossa. Valikoiden valmiissa `ui_accept`- ja `ui_cancel`-toiminnoissa ei ole
ohjaimen nappia, joten ne lisätään.

## Vaiheet

Jokainen vaihe on oma kokonaisuutensa, jonka jälkeen peli on pelattavissa ja testattu. Kaksi ensimmäistä tekevät pääohjauksen valmiiksi ennen
ohjainta.

| Vaihe | Sisältö | Mitä pelaaja huomaa |
|---|---|---|
| 1. Yhteiset säännöt | `ohjaus.gd`, lopeta, tauko ja toinen teko omiksi toiminnoiksi, sama pääteko, jatko ja lopetus kaikkialla, kävely kameran suuntaan, ajon pehmennys, asetusten muunnos | sama nappi tekee saman kaikkialla |
| 2. Näppäimistö ja hiiri joka pelissä | 59 pelin parannukset: klikattavat valinnat, rulla, oikea nappi, tappelu ja pingis hiirellä, tähtäys myös näppäimillä, pikavalikko, aloituskortit | pääohjaus on valmis ja koeteltavissa |
| 3. Ohjain maailmassa | kävely, kamera, ajoneuvot, valikot, keskustelut, kartta, vihko, napin kuvat | tarina ja ajaminen myös ohjaimella |
| 4. Ohjain: tähtäys ja työkalu | 36 peliä, tähtäysapu | kotapihan ja retkien pelit ohjaimella |
| 5. Ohjain: muut pelit | 71 peliä: ajo, rytmi, tappelu, valinta ja kirjoitustehtävät | koko peli ohjaimella |
| 6. Viimeistely | helppokäyttö, tärinä, säätö pelaajien palautteesta | |

## Testaus

- Automaattinen testi käynnistää jokaisen minipelin, pelaa sitä **näppäimistöllä ja hiirellä**, avaa tauon ja lopettaa pelin. Sama ajetaan
  vaihdetuilla näppäimillä ja sen jälkeen simuloidulla ohjaimella.
- Tarkistus estää uudet kiinteät näppäimet ja ohjetekstit pelikoodissa.
- Kuvat ohjeriveistä ja aloituskorteista kaikilla laitteilla, 1280x800-ruudulla luettavina.
- **Tässä ympäristössä ei ole oikeaa ohjainta.** Simulointi näyttää, että napit toimivat, mutta tuntuman, tähtäysavun ja tärinän säätö vaatii
  ihmisen kokeilemaan. Alkuarvot ovat arvioita siihen asti.

## Päätettävät

1. **Esc minipelissä.** Suositus: avaa tauon (Jatka, Ohje, Ohjaus, Lopeta peli), ja F lopettaa kuten nyt. Vaihtoehto: Esc lopettaa heti kuten nyt.
2. **Kävely.** Suositus: kameran suuntaan ulkona ja sisällä, vanha tapa asetuksena. Vaihtoehto: kävely ennallaan.
3. **Hiiren oikea nappi kävellessä.** Suositus: toinen teko kuten minipeleissä, ja hyppy on Välilyönti. Vaihtoehto: hyppää kuten nyt.

Ohjaimen valinnat (A on toiminto, hyppy RB, tähtäysapu oletuksena 40 %) tehdään suunnitelman mukaan ja tarkistetaan, kun sitä on kokeiltu kädessä.

## Jokainen minipeli

Yhteensä 107, joista 59 saa parannuksia näppäimistölle ja hiirelle. Tyhjä kohta tarkoittaa, että ohjaus on jo säännön mukainen ja pysyy ennallaan. Nykyiset
näppäimet jäävät aina rinnalle. F lopettaa, Esc on tauko ja R ohje kaikissa. Ohjaimella suunnat toimivat aina sekä vasemmalla tatilla että ristikolla, ellei toisin sanota. B lopettaa, Menu on tauko
ja View ohje.

### Jalan (3)

| Peli | Nyt | Näppäimistö ja hiiri: mitä paranee | Ohjaimella |
|---|---|---|---|
| Lehdenjako | WASD, E jaa, Shift juokse |  | vasen tatti, A jaa, RT juokse |
| Illalliset Karolineburgissa | WASD, E, Shift juoksu |  | vasen tatti, A, RT juoksu |
| Rasvanappi | WASD konttaa, hiiri katsoo, Shift ripeästi, E tökkää, V kamera |  | vasen tatti konttaa, oikea katsoo, RT ripeästi, A tökkää, R3 kamera |

### Ajo ja lento (12)

| Peli | Nyt | Näppäimistö ja hiiri: mitä paranee | Ohjaimella |
|---|---|---|---|
| Vaala–Jaalanka-ralli | W/S, A/D, Välilyönti käsijarru, V kamera, E tielle, Q biisi |  | RT kaasu, LT jarru, vasen tatti, RB käsijarru, R3 kamera, A tielle, X biisi |
| Kiihdytyskisa mopoilla | W pohjassa, Välilyönti vaihtaa | E vaihtaa myös | RT kaasu, A vaihtaa (RB käy myös) |
| Pakoajo ja takaa-ajot | W/S, A/D, Välilyönti jarru | lyhyt painallus ohjaa vähän, pito enemmän | RT, LT, vasen tatti, RB |
| Jäänhoitokone | W/S, A/D, E kiekko katsomoon |  | RT, LT, vasen tatti, A kiekko |
| Keisarin kyyti | A/D ohjaa, W hoputa, S pidätä |  | vasen tatti, RT hoputa, LT pidätä |
| Pappa-Tunturi-turnajaiset | W kaasu, A/D tähtää, Välilyönti tähtää kilpeen | hiiri tähtää, vasen nappi tai E kilpeen | RT kaasu, oikea tatti tähtää, A kilpeen |
| Temppu: mummoslalom | W/S, A/D | lyhyt painallus ohjaa vähän, pito enemmän | RT, LT, vasen tatti |
| Temppu: laiturihyppy | W, Välilyönti hyppää | E hyppää myös | RT, RB hyppää |
| Temppu: ritarikiihdytys | W, A/D | lyhyt painallus ohjaa vähän, pito enemmän | RT, vasen tatti |
| Temppu: torin sankkoralli | W/S, A/D | lyhyt painallus ohjaa vähän, pito enemmän | RT, LT, vasen tatti |
| Temppu: mopon keulinta | W nostaa keulan ja pitää sen vihreällä |  | RT: liipaisimen syvyys säätää keulaa |
| RC-helikopteri | WASD, Välilyönti ylös, C alas, Q/E tai hiiri kääntää, P kuva, H kotiin |  | vasen tatti lentää, oikea kääntää, RT ylös, LT alas, A kuva, Y kotiin |

### Tähtäys ja työkalu (36)

| Peli | Nyt | Näppäimistö ja hiiri: mitä paranee | Ohjaimella |
|---|---|---|---|
| Tikanheitto ja treeni | hiiri, E heittää, oikea nappi keskittää | WASD ja nuolet tähtäävät myös | tatti tähtää, RT heittää, LT keskittää |
| Metsästys | hiiri, E ampuu, oikea nappi zoomaa | WASD ja nuolet tähtäävät myös | tatti tähtää, RT ampuu, LT zoomaa |
| Kertausharjoituksen ammunta | nuolet, Shift hitaasti, Välilyönti hengitys, E laukaus, Q suojaimet | hiiri tähtää, vasen laukaisee, oikea pidättää hengitystä | tatti tähtää, LT hengitys ja hidas tähtäys, RT laukaus, X suojaimet |
| Lennokintorjunta | hiiri tai WASD, E tai Välilyönti ampuu, F jatkaa | E jatkaa (nyt F) | tatti tähtää, RT ampuu |
| Esan yövahti | hiiri valaisee, Välilyönti huuda, E puhu, Q halko | oikea nappi lisää halon | tatti valaisee, Y huuda, A puhu, X halko |
| Penkkarit | WASD tähtää, E heittää | hiiri tähtää, vasen heittää | tatti tähtää, RT heittää |
| Karhun kuvaus | WASD, Välilyönti etsin, rulla zoomi, Q kieli, E kuva | hiiren vasen ottaa kuvan, oikea pohjassa on etsin | tatti tähtää, LT etsin, LB/RB zoomi, X kieli, RT kuva |
| Lintubongaus | WASD katse, Välilyönti kiikari, E merkitse | oikea nappi pohjassa on kiikari, rulla valitsee lajin | tatti katse, LT kiikari, A merkitse |
| Kuvakirkko | hiiri katsoo, A/D kävele, Välilyönti kiikari, Q suntio, E löytö | oikea nappi pohjassa on kiikari | oikea tatti katsoo, vasen kävelee, LT kiikari, X suntio, A löytö |
| Ampiaispesä | hiiri, E pohjassa suihkuttaa | WASD ja nuolet tähtäävät myös | tatti tähtää, RT suihkuttaa |
| Halonhakkuu | hiiri, E nosta ja iske, Q tai rulla kääntää | WASD ja nuolet tähtäävät myös | tatti tähtää, RT iske, LB/RB kääntää pölkkyä |
| Sahaus | hiiri tai W/S sahaa, A/D pitää suorassa |  | tatti edestakaisin sahaa, sivulle oikaisee, RT aloittaa |
| Laiturin korjaus | hiiri, E | WASD ja nuolet tähtäävät myös | tatti tähtää, RT työkalu |
| Savusauna: lauteet | hiiri, E | WASD ja nuolet tähtäävät myös | tatti tähtää, RT työkalu |
| Savusauna: ovi | hiiri, E pohjassa | WASD ja nuolet tähtäävät myös | tatti tähtää, RT pohjassa |
| Savusauna: räppänä | hiiri, E pohjassa | WASD ja nuolet tähtäävät myös | tatti tähtää, RT pohjassa |
| Savusauna: tervaus | hiiri, A/D kulje, E tervaa, Q kasta | W ja S nostavat ja laskevat harjaa | oikea tatti harja, vasen kulkee, RT tervaa, X kasta |
| Savusauna: kivien keruu | hiiri, E sankoon, Q heitä pois | WASD ja nuolet tähtäävät myös | tatti tähtää, RT sankoon, X pois |
| Savusauna: kiuaskivet | hiiri, E nosta ja lado, Q takaisin | WASD ja nuolet tähtäävät myös | tatti tähtää, RT nosta ja lado, X takaisin |
| Tervahauta | hiiri, E turve, Q ilmareikä | WASD ja nuolet tähtäävät myös | tatti tähtää, RT turve, X ilmareikä |
| Rännien putsaus | hiiri, A/D tasapaino, E kourii |  | oikea tatti katsoo, vasen tasapaino, RT kourii |
| PA-laitteet | hiiri, E kytke, Q johto pois, A/D siirry, rulla |  | oikea tatti tähtää, vasen siirtyy, RT kytke, X johto pois, LB/RB säätö |
| Tynnyrisaunan korjaus | hiiri, E, Q lukitse vanne, Välilyönti neuvo, F jatkaa | WASD tähtää myös, E jatkaa (nyt F) | tatti tähtää, RT, X lukitse, Y neuvo |
| Horizonin korjaus | hiiri, E pohjassa, hiiri vasemmalle vääntää, Q laske | A ja D vääntävät myös | tatti tähtää, RT pitää kiinni, tatti vääntää, X laske |
| Horizonin maalaus | hiiri maalaa, A/D näkymä, W/S suutin, rulla väri, Välilyönti kumoa, E valmis | nuolet liikuttavat ruiskua | vasen tatti ruisku, RT maalaa (syvyys = paksuus), LT tarkka, LB/RB näkymä, ristikko väri ja suutin, Y kumoa, A valmis |
| Salainen maalaus | hiiri tai WASD, E suihkuttaa, Välilyönti ravistaa | oikea nappi ravistaa | tatti liikuttaa, RT suihkuttaa, X ravistaa |
| Rönttöset | kaikki vedetään hiirellä | nuolet ja E toimivat myös | tatti liikuttaa käsiä, RT pitää kiinni: kauli, levitä, nipistä, voitele |
| Räkäleima | hiiri tai WASD, E painaa, Välilyönti kostuttaa, Q harhauttaa | oikea nappi kostuttaa | tatti vie kämmentä, RT painaa, Y kostuttaa, X harhauttaa |
| Korkkiläpsy | hiiri tai A/D, Välilyönti tai E läpsäyttää | E ohjetekstiin Välilyönnin rinnalle | tatti tähtää, A läpsäyttää |
| Tiskaus | E tai hiiri hankaa, A/D kaappiin |  | tatti hankaa, LB/RB valitsee kaapin |
| Suihku | W/S kohta, E saippuoi, A/D suihkun alle, Välilyönti lämpö |  | vasen tatti, A saippuoi, X lämpö |
| Vessa ja huussi | hiiri tai WASD, Välilyönti tai E |  | tatti, A |
| Hiidenportin rotko | hiiri tähtää otteen, pohjassa ja irti, Välilyönti ravistaa | oikea nappi ravistaa, nuolet ja E toimivat myös | tatti valitsee otteen, RT puristaa, X ravistaa |
| Kalastus veneellä | W/S airot, A/D käännös, E heitto ja kelaus |  | vasen tatti soutaa, RT heittää ja kelaa, tärinä kertoo tärpin |
| Kalastus rannalta | E heitto, tartu ja kelaa |  | RT heittää ja kelaa, tärinä kertoo tärpin |
| Karaoke ja laulu | hiiri tai W/S sävel, Välilyönti laulaa | E laulaa myös, laulunappi asetuksiin | vasen tatti sävel, A laulaa, ristikko valitsee kappaleen |

### Vuorottelu (6)

| Peli | Nyt | Näppäimistö ja hiiri: mitä paranee | Ohjaimella |
|---|---|---|---|
| Kädenvääntö | E tartu, A/D vuorotellen |  | A tartu, LB/RB vuorotellen |
| Maken pelastus | E tartu, A/D vuorotellen |  | A tartu, LB/RB vuorotellen |
| Mega Manta | Välilyönti haukkaa, A/D pureskele, W limua | vasen nappi tai E haukkaa, oikea tai Q juo | A haukkaa, LB/RB pureskele, X limua |
| Uintikilpailu | Välilyönti lähtö ja henki, A/D vedot | vasen nappi tai E hengittää myös | A lähtö ja henki, LB/RB vedot |
| Muikunverkot | WASD soutu, A/D vetää, S löysää, E nosta |  | vasen tatti soutaa, LB/RB vetää, LT löysää, A nosta |
| Lavatanssit | A/D tahdissa, E hae, Q ulos, F diskopuolelle, T tuoppi, W/S toiveet | F lopettaa kuten muualla, Q diskopuolelle, toiveet valitaan listasta | LB/RB tahdissa, A hae, ristikko toiveet ja tuoppi, X diskopuolelle, B ulos |

### Rytmi ja komennot (8)

| Peli | Nyt | Näppäimistö ja hiiri: mitä paranee | Ohjaimella |
|---|---|---|---|
| Sivikki-disko | A, S, W, D (neljä kaistaa) |  | ristikko tai vasen tatti |
| Klonkku | neljä suuntaa |  | ristikko tai vasen tatti |
| Treenirumpali | A virveli, D hi-hat, Välilyönti basso |  | LB virveli, RB hi-hat, A basso |
| Sotilassoittokunta | A/D kapulat, E merkki ja pysäytys |  | LB/RB kapulat, A merkki ja pysäytys |
| Sulkeiset | nuolet komentoina, E asento, Välilyönti lepo |  | ristikko komentoina, A asento, X lepo |
| Valatilaisuus | A/D huojunta, E pidätä ja toista, nuolet komentoina |  | vasen tatti huojunta, A pidätä ja toista, ristikko komentoina |
| Suvivirsi | W/S sävel, E puhalla |  | vasen tatti tai ristikko sävel, A puhalla |
| Tankotanssi | Välilyönti tai E oikealla hetkellä |  | A oikealla hetkellä |

### Tappelu ja pallo (4)

| Peli | Nyt | Näppäimistö ja hiiri: mitä paranee | Ohjaimella |
|---|---|---|---|
| Tappelu | A/D, W hyppy, S torju, J, K, L, yhdistelmät | hiiren vasen lyö, oikea potkaisee, Q on kassi; J, K ja L jäävät | vasen tatti tai ristikko, ylös hyppy, alas torju, A lyönti, X potku, Y kassi |
| Pihapingis | A/D, W hyppy, J lyönti, K smash | hiiren vasen lyö, oikea on smash, F lopettaa; J ja K jäävät | vasen tatti, A lyönti, X smash |
| Salibandy | WASD, E laukaus, Välilyönti syöttö, Shift juoksu |  | vasen tatti, A laukaus, X syöttö, RT juoksu |
| Rantajalkapallo | WASD, E potku, Välilyönti nosto, Shift juoksu |  | vasen tatti, A potku (pidä = kova), X nosto, RT juoksu |

### Perus: valinta, ajoitus ja palvelu (38)

| Peli | Nyt | Näppäimistö ja hiiri: mitä paranee | Ohjaimella |
|---|---|---|---|
| Golf ja Neittävän Open | A/D tähtää, W/S maila, Välilyönti kolme kertaa | hiiri tähtää, rulla vaihtaa mailan, vasen nappi tai E lyö | vasen tatti tähtää, LB/RB maila, A kolme kertaa |
| Yögolf | kuten golf, A/D tasapaino | kuten golf | kuten golf, vasen tatti tasapaino |
| Cooperin testi | W/S kiristä ja hellitä | rulla säätää vauhtia | vasen tatti ylös ja alas |
| Löylykisa | E tai Välilyönti hengitä |  | A hengitä |
| Laavun löylykisa | E tai Välilyönti hengitä |  | A hengitä |
| Lettukisa | E tai Välilyönti haukkaa |  | A haukkaa |
| Pitsahaaste | E haukkaa, Välilyönti kokista |  | A haukkaa, X kokista |
| Helikopterikisa | suunnat tai hiiri, Välilyönti tai E jatkaa |  | vasen tatti, A jatkaa |
| Kelanvaihto (Kino Sisu) | E oikealla merkillä |  | A oikealla merkillä |
| Filmin liimaus (Kino Kalevala) | A/D liu'uta, E pohjassa |  | vasen tatti liu'uttaa, A pohjassa |
| Perhonsidonta | W/S rivi, A/D vaihtoehto, E sitomaan ja ajoitus | tarvikkeen voi klikata, rulla selaa | ristikko valitsee, A sitoo |
| Pajatso | E pohjassa jännittää sormea, Välilyönti peukalo, S saatto, W maksuvipu, K tönäise | oikea nappi on peukalotuki | RT = sormi: pidä ja päästä, Y peukalo, LT saatto, X maksuvipu, R3 tönäise |
| Hedelmäpeli | E pelaa, A/D panos, W voitonmaksu, 1–3 lukitus | koneen omat napit voi klikata, lukitusnäppäimet asetuksiin | A pelaa, ristikko panos, X voitonmaksu, LB, Y ja RB lukitsevat kelat 1–3 |
| Bingoilta | suunnat tussi, E leimaa, Q taulu, Välilyönti BINGO |  | vasen tatti tussi, A leimaa, LT taulu, Y BINGO |
| ATK-alkeet | kirjoitetaan näppäimistöllä, hiiri koneen hiirenä |  | yhden sormen järjestelmä: tatti vie etusormen kirjaimelle, A painaa; hiiritehtävässä tatti on hiiri |
| EU-tukilomake | nuolet ruutu, Välilyönti rasti, 0–9 kirjoittaa |  | ristikko ruutu, X rasti, LB/RB vaihtaa numeroa, A kirjoittaa |
| Leijonien radio | A/D antenni, E kahvit | rulla kääntää antennia | vasen tatti antenni (tärinä kertoo kuuluvuuden), A kahvit |
| Taulujen suoristus | A/D naru, E lukitse | rulla liu'uttaa narua | vasen tatti naru, A lukitse |
| Kipinävuoro | E halko, Välilyönti pilke, W/S venttiili, Q vaihda halko, A/D sytyke | rulla säätää venttiiliä, oikea nappi vaihtaa halon | A halko, Y pilke, ristikko venttiili ja sytyke, X vaihda halko |
| Muikkukeittokoju | A/D liekki, Q perkaa, Välilyönti kalat, S liemi, E annostele | rulla säätää liekkiä, oikea nappi perkaa | vasen tatti liekki, X perkaa, Y kalat, LT liemi, A annostele |
| Sotilaskodin vuoro | A/D valitse, E pohjassa kaataa kahvia | kupin ja pullan voi klikata | ristikko valitse, A tai RT kaataa, tärinä kertoo täyttymisestä |
| Teatterin lavamies | A/D juokse ja köydet, E tarttuu |  | vasen tatti juokse ja köydet, A tarttuu |
| Vaalihuone | E lippu, S käännytä, Välilyönti leimaa | oikea nappi tai Q käännyttää | A lippu, X käännytä, Y leimaa |
| Torimyynti | W/S pyyntö, E myy, Välilyönti hyväksy, Q ei kauppaa | pyynnön voi klikata, oikea nappi hylkää | ristikko pyyntö, A myy, Y hyväksy, X ei kauppaa |
| Radio Kajaus | A/D kortit, E levy | kortin ja levyn voi klikata | ristikko kortit, A levy |
| Sulkuvahti | A/D juokse, E portti, Välilyönti luukku |  | vasen tatti juokse, A portti, X luukku |
| Kirjastoauto | nuolet kirja, E ota, Q anteeksi, Välilyönti en lainaa | kirjan voi klikata, rulla selaa | ristikko kirja, A ota, X anteeksi, Y en lainaa |
| Runonlausunta | nuolet tai hiiri sana, E lausu |  | ristikko sana, A lausu |
| Räsytuppi | A/D kortti, E pelaa, Välilyönti näytä |  | ristikko kortti, A pelaa, X näytä |
| Tuparit | W/S volyymi, Välilyönti hys, E kiellä Jonia | rulla säätää volyymia | ristikko volyymi, X hys, A kiellä Jonia |
| Lotto | nuolet numero, E rasti, Välilyönti loput | oikea nappi arpoo loput | ristikko numero, A rasti, X loput |
| Sytkäri ja kolmiomittaus | E tai Välilyönti |  | A |
| Kabinetti | E jää, F lähde |  | A jää, B lähde |
| Temppu: kaljakorikeinu | A/D tasapaino |  | vasen tatti tasapaino |
| Temppu: ostoskärryralli | A/D nojaa |  | vasen tatti nojaa |
| Temppu: tynnyrissä mäkeä | A/D ohjaa, Välilyönti jarruttaa |  | vasen tatti ohjaa, LT jarruttaa |
| Temppu: patsaan hatutus | Välilyönti pohjassa etenee | vasen nappi tai E käy myös | A pohjassa etenee |
| Temppu: rullalautailu | Välilyönti ollie | vasen nappi tai E käy myös | A ollie |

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
