# Ohjauksen suunnitelma

**Lopullinen suunnitelma 1.1.2027. Valintapyörä on tehty, muu odottaa.** Esikuvina ovat GTA V ja Red Dead Redemption 2 tietokoneella. Peliä pelataan Windowsilla,
Macilla ja Linuxilla, vasen käsi näppäimistöllä ja oikea hiirellä. Peliohjain tulee rinnalle. Mitään ei poisteta, ja omat näppäimet säilyvät.
Nykyinen ohjaus: [ohjaus.md](ohjaus.md).

## Napit

| Nappi | Normipäivä | GTA V | Red Dead 2 |
|---|---|---|---|
| WASD | liiku | sama | sama |
| Hiiri | katso tai tähtää | sama | sama |
| Hiiren vasen | pääteko, jatka tulosruudusta | ampuu | hyökkää |
| E | pääteko kuten hiiren vasen | toiminto, autossa piippari | toiminto, hevosen selkään |
| Hiiren oikea | tarkenna tai toinen teko, ajossa jarru | tähtää | tähtää, keskity ihmiseen |
| Q | toinen teko, ajossa piippari | suojaan, autossa radio | suojaan |
| Rulla | vaihda tai säädä | vaihtaa aseen | vaihtaa aseen |
| Tab | napautus reppu, pito valintapyörä | asepyörä | napautus ase koteloon, asepyörä |
| Välilyönti | hyppy, ajossa jarru, minipelissä lisätoiminto | hyppy, käsijarru | hyppy |
| Shift | juoksu | juoksu | juoksu |
| F | kyytiin ja pois, minipelissä pito lopettaa | kyytiin ja pois | lyönti |
| V | näkymä | sama | sama |
| C | katso taakse (uusi) | sama | sama |
| Esc | tauko | tauko | tauko on P |

Kirjaimet T, M, I, O, R, H, N, P, U, B ja G toimivat kuten nyt. Suurin osa niistä on oikean käden puolella, joten samat asiat saa myös pyörästä.

## Valintapyörä

Tehty 1.1.2027 (`scripts/valintapyora.gd`, käyttö: [ohjaus.md](ohjaus.md)).

Kun Tabia pitää pohjassa, ruudulle aukeaa pyörä ja peli hidastuu. Hiirellä osoitetaan, ja Tabin päästäminen tai hiiren vasen nappi valitsee. Vasen käsi pysyy paikallaan eikä oikea irtoa
hiirestä. Toimii jalan ja ajossa.

- **Kahdeksan kohtaa:** kartta, reppu, päiväkirja, vinkki, matkaopas, puhelin, Walkman ja syöminen.
- **Rulla** vaihtaa Walkmanin kasetin ja säätää puhelimen voimakkuutta.
- **Esikuviin verrattuna:** avaus, osoitus ja valinta ovat kuin GTA:ssa ja Red Dead 2:ssa. GTA VI:ssa on kaksi välilehteä ja Red Dead 2:ssa erillinen tavarapyörä;
  meillä on yksi pyörä, koska kahdeksan kohtaa riittää.
- **Tabin napautus** avaa repun kuten nyt. Kaiken muunkin saa edelleen omasta näppäimestään, joten pyörää ei ole pakko käyttää.

## Mitä korjataan

Yhteiset korjaukset, tärkein ensin:

1. **Hiiri on yhtä herkkä kaikilla ikkunan ko'oilla.** Nyt se on 1440p-ikkunassa puolet hitaampi kuin 720p:ssä (V-1010).
2. **Kävely kulkee kameran suuntaan myös ulkona.** Nyt W vie hahmon omaan suuntaan (V-1007). Vanha tapa jää asetukseksi.
3. **Mopo ja autot kääntyvät pehmeästi** (V-1009): täysi kääntö noin 0,4 sekunnissa, lyhyt painallus kääntää vähän. Hiljaa ajetaan W:tä napauttamalla kuten nyt.
4. **Minipelit loppuvat samoin** (V-1002): kesken pelin F:ää pidetään pohjassa puoli sekuntia ja ohjerivin mittari täyttyy. Ennen alkua ja tulosruudussa riittää
   painallus. Esc avaa tauon eikä lopeta maksettua peliä.
5. **Hiiren oikea nappi ei enää hyppää.** Hyppy on Välilyönti (V-1008).
6. **Valintapyörä** (tehty) **ja C katso taakse.**
7. **Ohjeissa näkyy hiiren nappi ensin** ja E toisena, koska E ja W painetaan samalla sormella.
8. **Juoksun lukitus asetuksiin:** yksi Shiftin painallus pitää juoksun päällä. Oletuksena Shiftiä pidetään pohjassa kuten nyt.
9. **Kaiken, minkä saa rullalla, saa myös näppäimillä,** ja vieritys toimii kannettavan ohjauslevyllä (V-1011).
10. **Peli menee tauolle, kun ikkuna vaihtuu** (V-1012). Tämän saa asetuksista pois.
11. **Kaikki näppäimet saa vaihtaa,** myös Esc ja nyt kiinteät (V-1003). Pelaajan jo vaihtamiin näppäimiin ei kosketa.

Pelikohtaiset korjaukset (nykyiset näppäimet jäävät rinnalle):

| Korjaus | Pelit |
|---|---|
| Hiiren vasen lyö, oikea potkaisee, Q on kassi-isku; J, K ja L jäävät rinnalle | tappelu; pihapingiksessä lyönti ja smash |
| Kohteen voi klikata | torimyynti, Radio Kajaus, kirjastoauto, perhonsidonta, sotilaskodin vuoro, hedelmäpeli |
| Rulla säätää tai selaa | golf (maila), lintubongaus (laji), Cooper, Leijonien radio, taulujen suoristus, kipinävuoro, keittokoju, tuparit, kirjastoauto, perhonsidonta |
| Myös näppäimillä voi tähdätä | tikanheitto, metsästys, ampiaispesä, halonhakkuu, laituri, savusaunan lauteet, ovi, räppänä ja kivet, tynnyrisaunan ja Horizonin korjaus, Horizonin maalaus, rönttöset, rotko |
| Myös hiirellä voi tähdätä | golf, kertausharjoituksen ammunta, penkkarit, Pappa-Tunturi-turnajaiset |
| Oikea nappi tarkentaa | karhun kuvaus, lintubongaus, kuvakirkko, ammunta (hengitys) |
| Oikea nappi on toinen teko | yövahti (halko), salainen maalaus ja rotko (ravista), räkäleima (kostuta), pajatso (peukalo), kipinävuoro (vaihda halko), keittokoju (perkaa), vaalihuone (käännytä), torimyynti (hylkää), lotto (loput), Mega Manta (juo) |
| Vasen nappi ja E toimivat Välilyönnin rinnalla | golf, korkkiläpsy, Mega Manta, uinti, laulu, kiihdytyskisa, laiturihyppy, patsaan hatutus, rullalautailu |
| F lopettaa kuten muualla | lavatanssit (diskopuolelle Q:sta), pihapingis, uinti |
| E jatkaa tulosruudusta (nyt F) | lennokintorjunta, tynnyrisaunan korjaus |

## Mitä esikuvista ei kopioida

- **Lentäminen numeronäppäimistöllä** sai GTA V:ssä eniten moitteita. RC-helikopteri lentää hiirellä, WASD:llä, Välilyönnillä ja C:llä kuten nyt.
- **Puhelin nuolinäppäimessä** irrottaa käden liikkumisesta. Meillä puhelin on pyörässä.
- **Lopetus liikenapissa:** yksi GTA V:n pelaaja hävisi kädenväännön melkein heti, koska lopetus oli D:ssä. Siksi F pidetään pohjassa.
- **Joka asialle oma näppäin** sai Red Dead 2:ssa moitteita. Uusi asia menee meillä pyörään tai pääteon taakse, ei uuteen kirjaimeen.

Ennallaan pysyvät hiirellä tehtävät työt (sahaus, kaulinta, maalaus, hankaus), golfin kolmen painalluksen lyönti, laulu ja rytmipelien kaistat.

## Järjestys

1. **Liikkuminen ja hiiri:** korjaukset 1–5 ja 7. Sen jälkeen kokeiltava versio, jolla kävely, hiiri, mopo ja minipelin lopetus testataan kädessä.
2. **Asetukset:** korjaukset 6 ja 8–11. Valintapyörä tehtiin ensin, ennen vaihetta 1.
3. **Pelikohtaiset korjaukset** taulukon mukaan. Jokainen peli ajetaan näppäimistöllä, hiirellä ja vaihdetuilla näppäimillä.
4. **Peliohjain** samoilla säännöillä: A pääteko, X toinen teko, LT tarkenna, LB valintapyörä, Y kyytiin ja pois, B takaisin (minipelissä pito lopettaa) ja
   Menu tauko; ajossa RT kaasu, LT jarru ja RB käsijarru. Ohjeet näyttävät näppäimet, kunnes ohjaimen nappia painetaan.

Vikalistan rivi poistetaan vasta, kun korjaus on todennettu. Tuntuma (kääntönopeus, F:n pidon pituus, pyörän herkkyys) säädetään kädessä kokeilun mukaan.

## Mihin tämä perustuu

| Lähde | Mitä siitä otettiin |
|---|---|
| GTA V:n napit: [Magic Game World](https://www.magicgameworld.com/gta-5-pc-keyboard-controls/), [GTABoom](https://www.gtaboom.com/gta-5-pc-keyboard-controls-guide/), [GTA Wiki](https://www.gta.wiki/w/Controls_for_GTA_V), [Keymap](https://keymap.io/controls/gta-v/) | E, F, Tab, C, V, Välilyönti ja hiiren napit; puhelimen moite |
| Red Dead Redemption 2:n napit: [Steamah](https://steamah.com/red-dead-redemption-2-default-keyboard-commands/), [Mejoress](https://www.mejoress.com/red-dead-redemption-2-pc-keyboard-controls/) | samat napit, Tabin napautus ja pyörä |
| GTA V:n palaute: [Techgage](https://techgage.com/article/grand-theft-auto-v-review/), [One Large Prawn](https://www.onelargeprawn.co.za/2015/04/24/we-review-grand-theft-auto-v-pc/), [Steam, lentäminen](https://steamcommunity.com/app/271590/discussions/0/611704730329547037/), [Steam, lopetusnappi](https://steamcommunity.com/app/271590/discussions/0/611704730313917383/) | hiirellä tähtääminen kehuttua; ajo ja lento näppäimillä moitittua |
| Red Dead 2:n palaute: [Steam](https://steamcommunity.com/app/2668510/discussions/0/4637111882089496705) | tähtäys kehuttua; liikaa yhden asian näppäimiä |
| [GTA Wiki, Weapon Wheel](https://www.gta.wiki/w/Weapon_Wheel) | pyörä aukeaa pitämällä, valinta päästämällä, aika hidastuu, kahdeksan kohtaa |
| GTA VI (konsolit, ei PC-versiota): [GTA Playbook](https://gtaplaybook.com/gta6/guides/switching-weapons/), [ViceBoard](https://viceboard.com/guides/gta-6-weapon-wheel-inventory/), [games.gg](https://games.gg/grand-theft-auto-vi/guides/gta-6-weapon-wheel-and-inventory-system-guide/) | valinta myös napilla ja säätö pyörää sulkematta; oppaat ovat valinnasta eri mieltä. Aseet ja tavarat ovat eri välilehdillä, meillä kaikki mahtuu yhteen pyörään |
| [David Mauro, PC-pelien ergonomia](https://dmauro.com/post/37994968829/the-ergonomics-of-pc-video-games) | E yleistoimintoon, sitten Q, R, F, C, Z ja X; Tab lisävalikoille |
| [Rigs of Rods](https://www.github.com/RigsOfRods/rigs-of-rods/issues/3117) | näppäimellä täysi kääntö noin 0,5 sekunnissa |
| [GTA Onlinen golf](https://www.gtaboss.gg/gta-5-online/guides/everything-you-need-to-know-about-gta-v-online-golf) | hiiri tähtää, rulla vaihtaa mailan, vasen nappi lyö |
| [Godotin ohje hiirestä](https://docs.godotengine.org/en/stable/classes/class_inputeventmousemotion.html) ja oma mittaus | kaapatun hiiren liike luetaan `screen_relative`-arvosta |

Omia päätöksiä ilman lähdettä: F:n pito minipelissä, juoksun lukitus, pyörän kohdat, hidastuksen määrä ja tappelun hiiren napit. En löytänyt,
miten GTA V:n ja Red Dead 2:n minipelit virallisesti lopetetaan PC:llä, enkä ensimmäisen Red Dead Redemptionin nappilistaa.
