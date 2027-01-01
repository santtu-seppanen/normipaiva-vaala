# Ohjauksen suunnitelma

**Ehdotus 1.1.2027, ei toteutettu.** Peliä pelataan tietokoneella (Windows, Mac ja Linux), ja pääohjaus on näppäimistö ja hiiri. Peliohjain
tulee sen rinnalle. Mitään ei poisteta, ja omat näppäimet säilyvät. Nykyinen ohjaus: [ohjaus.md](ohjaus.md).

## Säännöt

| Nappi | Merkitys kaikkialla |
|---|---|
| WASD tai nuolet | liiku |
| Hiiri | katso tai tähtää |
| Hiiren vasen tai E | pääteko, myös jatka tulosruudusta |
| Hiiren oikea tai Q | tarkenna, jos pelissä tähdätään, muuten toinen teko; ajossa hiiren oikea jarruttaa ja Q soittaa piipparia |
| Rulla | vaihda tai säädä (sama onnistuu aina myös näppäimillä) |
| Välilyönti | hyppy ja jarru, minipelissä pelin oma lisätoiminto |
| F | pois: mopon selästä, koneesta ja minipelistä |
| Esc | tauko |

Muut näppäimet (T, M, I, O, R, V, H, N, P, U, B ja G) pysyvät ennallaan.

## Mitä korjataan

Yhteiset korjaukset, tärkein ensin:

1. **Hiiren herkkyys ei saa riippua ikkunan koosta.** Mitattu: 1440p-ikkunassa hiiri on puolet hitaampi kuin 720p:ssä (V-1010).
2. **Kävely kulkee kameran suuntaan myös ulkona.** Nyt hiiri kääntää kameraa, mutta W vie hahmon omaan suuntaan. Vanha tapa jää asetukseksi.
3. **Mopo ja autot kääntyvät pehmeästi.** Nyt 0,1 sekunnin painallus kääntää mopoa 6,5–10 astetta. Täysi kääntö tulee noin 0,4 sekunnissa, kuten
   traktorissa jo nyt.
4. **Minipelit alkavat, jatkuvat ja loppuvat samoin.** Pääteko jatkaa, F lopettaa ja Esc avaa tauon. Nyt Esc lopettaa maksetunkin pelin heti.
5. **Hiiren oikea nappi ei enää hyppää kävellessä.** Hyppy on Välilyönti.
6. **Kaiken, minkä saa rullalla, saa myös näppäimillä,** ja rullaa vastaava ele toimii kannettavan ohjauslevyllä (V-1011).
7. **Kaikki näppäimet saa vaihtaa,** myös Esc, F minipelissä ja nyt kiinteät (laulu, hedelmäpelin lukitus, matkaopas).

Pelikohtaiset korjaukset (nykyiset näppäimet jäävät rinnalle):

| Korjaus | Pelit |
|---|---|
| Kohteen voi klikata | torimyynti, Radio Kajaus, kirjastoauto, perhonsidonta, sotilaskodin vuoro, hedelmäpeli |
| Rulla säätää tai selaa | golf (maila), lintubongaus (laji), Cooper, Leijonien radio, taulujen suoristus, kipinävuoro, keittokoju, tuparit, kirjastoauto, perhonsidonta |
| Myös näppäimillä voi tähdätä | tikanheitto, metsästys, ampiaispesä, halonhakkuu, laituri, savusaunan lauteet, ovi, räppänä ja kivet, tynnyrisaunan ja Horizonin korjaus, Horizonin maalaus, rönttöset, rotko |
| Myös hiirellä voi tähdätä | golf, kertausharjoituksen ammunta, penkkarit, Pappa-Tunturi-turnajaiset |
| Oikea nappi tarkentaa | karhun kuvaus, lintubongaus, kuvakirkko, ammunta (hengitys) |
| Oikea nappi on toinen teko | yövahti (halko), salainen maalaus ja rotko (ravista), räkäleima (kostuta), pajatso (peukalo), kipinävuoro (vaihda halko), keittokoju (perkaa), vaalihuone (käännytä), torimyynti (hylkää), lotto (loput), Mega Manta (juo) |
| Vasen nappi ja E toimivat Välilyönnin rinnalla | golf, korkkiläpsy, Mega Manta, uinti, laulu, kiihdytyskisa, laiturihyppy, patsaan hatutus, rullalautailu |
| Hiiren napit toimivat J, K ja L -näppäinten rinnalla | tappelu, pihapingis |
| F lopettaa kuten muualla | lavatanssit (diskopuolelle Q:sta), pihapingis, uinti |
| E jatkaa tulosruudusta (nyt F) | lennokintorjunta, tynnyrisaunan korjaus |

## Mitä ei muuteta

- Hiirellä tehtävät työt (sahaus, kaulinta, maalaus, hankaus) pysyvät hiiren eleinä.
- Golfin kolmen painalluksen lyönti pysyy. Vedettävä hiirilyönti on muissa golfpeleissä saanut moitetta epätarkkuudesta.
- Tappelun J, K ja L pysyvät ohjeissa päänäppäiminä.
- Laulussa hiiri on sävel ja nappi laulaa, kuten nyt.

## Mihin tämä perustuu

| Lähde | Mitä siitä otettiin |
|---|---|
| [GTA V:n PC-näppäimet](https://www.magicgameworld.com/gta-5-pc-keyboard-controls/) | E toiminto, F ajoneuvoon ja pois, Välilyönti hyppy ja käsijarru, oikea nappi tähtää |
| [My Summer Car](https://defkey.com/my-summer-car-shortcuts), [Stardew Valley](https://stardewvalleywiki.com/controls) | vasen nappi on pääteko, oikea toinen teko, rulla kääntää; oikea nappi ei hyppää |
| [GTA Onlinen golf](https://www.gtaboss.gg/gta-5-online/guides/everything-you-need-to-know-about-gta-v-online-golf), [PGA Tour 2K23](https://www.magicgameworld.com/controls-for-pga-tour-2k23/), [The Golf Clubin arvio](https://www.pcgamer.com/the-golf-club-review-early-access) | hiiri tähtää, rulla vaihtaa mailan, vasen nappi lyö painalluksilla; vedettävä lyönti oli epätarkka |
| [Soma](https://www.pcgamer.com/the-weighty-doors-and-switches-of-soma), [Trombone Champ](https://store.steampowered.com/app/1059990/Trombone_Champ) | työn tekeminen hiiren liikkeellä toimii; sävel hiirellä ja puhallus napilla |
| [Tankkiohjaus](https://en.wikipedia.org/wiki/Tank_controls_(video_games)) | hahmon suuntaan kävely sopii vaihtuviin kiinteisiin kameroihin, vapaan kameran peleissä se on väistynyt |
| [Rigs of Rods](https://www.github.com/RigsOfRods/rigs-of-rods/issues/3117), [BeamNG](https://www.beamng.com/threads/accumulative-steering-input-for-kb-and-gamepad.54369/) | näppäinohjaus kertyy ajan mukaan; 1–2 s täyteen kääntöön on liian hidas, noin 0,5 s sopiva |
| [Yakuza 0:n PC-arvio](https://bit-tech.net/features/gaming/pc/yakuza-0-pc-impressions/1/) | rytmipelin näppäimet väärässä paikassa väsyttävät käden; meillä WASD ja nuolet käyvät molemmat |
| [Esc-näppäin](https://en.wikipedia.org/wiki/Esc_key) | pelaaja odottaa Esc:stä taukoa tai valikkoa |
| [Microsoftin saavutettavuusohje 107](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/107) | hiirelle näppäinvaihtoehto, kaikki näppäimet vaihdettaviksi, naputukselle ja pidolle vaihtoehto |
| [Godotin ohje hiirestä](https://docs.godotengine.org/en/stable/classes/class_inputeventmousemotion.html) ja oma mittaus | kaapatun hiiren liike luetaan `screen_relative`-arvosta, ei `relative`-arvosta |

Omaa päätelmää ilman kunnon lähdettä: F lopettaa minipelin (säilytetään, koska se on jo tapana) ja hiiren napit tappelussa J, K ja L -näppäinten
rinnalla. Tuntumaa ei voi testata koneellisesti, joten se pitää kokeilla kädessä.

## Järjestys

1. **Yhteiset korjaukset 1–7.** Sen jälkeen kokeiltava versio, jolla kävely, hiiri ja mopo testataan kädessä.
2. **Pelikohtaiset korjaukset** taulukon mukaan. Jokainen peli ajetaan näppäimistöllä, hiirellä ja vaihdetuilla näppäimillä.
3. **Peliohjain** samoilla säännöillä: tatti liikkuu, toinen tatti katsoo, A pääteko, X toinen teko, LT tarkenna, LB ja RB vaihtavat, B pois ja
   Menu tauko; ajossa RT kaasu ja LT jarru. Kävellessä LB avaa pikavalikon, josta löytyvät Walkman, puhelin, matkaopas ja kello.
   Ohjeet näyttävät näppäimet, kunnes ohjaimen nappia painetaan.
