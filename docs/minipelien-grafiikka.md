# Minipelien grafiikka

Miten minipeleistä tehdään hyvännäköisiä: ensin esineet, pinnat, valo ja paikka, vasta sitten tehosteet. CLAUDE.md:n osio
"Minipelien grafiikka" kertoo vaatimukset, tämä tiedosto periaatteet ja valmiit työkalut.

## Periaatteet

1. **Yksityiskohdat ensin.** Tunnistettava esine, oikea materiaali (tuohi, kaarna, vuosirenkaat, kallio), paikkaan sopiva
   valo ja tausta, jossa on tavaraa. Ne näkyvät koko pelin ajan, tehoste vain hetken.
2. **Tehosteita saa olla, mutta ei liikaa.** Muutama peliä kohti, ja voimakkuus tapahtuman merkityksen mukaan:

   | Tapahtuma | Sopiva palaute |
   |---|---|
   | Tavallinen osuma tai veto | esineestä irtoava pala (lastu, puru, roiske, pöly) ja ääni |
   | Onnistuminen, maali | hahmojen riemu, kyltti ja ääni |
   | Pelin voitto | kertaheitto konfettia (`Roiskeet.konfetti3d`) tai kipinöitä |
   | Virhe | asento, ääni ja selitys tekstinä |

3. **Ei päällekkäin eikä jatkuvasti.** Ei leijuvia hippuja, reunahehkua, vanoja tai isoja huudahdustekstejä pelin päällä.
   Tärähdys ja välähdys vain, kun niille on syy maailmassa (haulikon rekyyli, kameran salama), ja silloin vaimeana.
4. **Tehoste ei peitä luettavaa.** Tähtäin, mittari ja toiminnan kohde pysyvät näkyvissä.

Tausta: tutkimuksissa palautteen lisääminen parantaa kokemusta vain tiettyyn rajaan, ja sen jälkeen hyöty tasaantuu
([Waterloon yliopiston väitöskirja](https://uwspace.uwaterloo.ca/handle/10012/18980),
[katsaus pelituntumaan](https://arxiv.org/pdf/2011.09201)). Välkkymisen ja tärinän rajoista
[Xboxin saavutettavuusohje 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117).

## Työkalut

- **`scripts/minilavastus.gd`**: 3D-lavastus 2D-pelin taustaksi. `_lava = Lavastus.luo(self, {...})` ennen pelin omaa
  piirtopintaa (taivaan värit, usva, aurinko, varjot, kuvakulma), esineet `_lava.stage`:n lapsiksi ja kamera `_lava.cam`.
  `ruutu(p)` antaa maailman pisteen paikan ruudulla (1280 × 720) mittareita ja nimiä varten. Valmiit palat: `pinta`,
  `maapinta`, `vesi`, `metsa` (kuusi, mänty, koivu), `ruoho`, `pilvet` ja `kallio`.
- **`scripts/puupinta.gd`**: pölkyn, tukin ja halon pinta. `koivu(sade, siemen)` ja `manty(sade, siemen)`: kuori, vuosirenkaat
  päädyissä ja halkaisupinta. Kappaleen Y-akselin on oltava pölkyn akseli.
- **`scripts/roiskeet.gd`**: irtoavat palat (`palat3d`, `polly3d`), jälki pinnassa (`tahra`), usva (`usva3d`), pehmeä valotäplä
  2D-piirtoon (`tapla`, myös `MG.glow`) ja voiton konfetti (`konfetti3d`).
- **`scripts/baariseina.gd`**: Siitarin baarin seinä pajatson ja hedelmäpelin takana.
- **Varjostimet** (`shaders/`): `mini_vesi`, `mini_ruoho`, `kallio`, `tuohi`, `ampiaispesa`, `jalkapallo`.

## Mitä on tehty (2026-12-23)

- **2D-piirrosta 3D-lavastukseksi:** Hiidenportin kiipeily (`rotko_game.gd`), karhunkuvaus (`karhu_game.gd`), uintikilpailu
  (`uinti_game.gd`), rantajalkapallo (`rantapallo_game.gd`) ja räkäleima (`rakaleima_game.gd`). Pelien säännöt ja ohjaus
  ovat ennallaan. Rantajalkapallossa korjattiin samalla vika, jossa maali saatettiin laskea kahdesti.
- **Tarkemmat esineet ja pinnat:** halonhakkuu ja sahaus (tuohi, vuosirenkaat), rännit (lehdet, sammal), ampiaispesä ja
  myrkkypullo, kipinävuoron halot, lintubongauksen kiikarinäkymä, vessa ja huussi (koko ruudun huone tavaroineen), pajatso ja
  hedelmäpeli (baarin seinä) sekä Suvivirren kirkko (aamuaurinko ikkunanauhasta, lattialaudat, paneeli, koivunoksat).
- **Pieni irtoava pala osumasta:** halko, saha, rännit, ampiaiset, jahti, onki ja tikka.

## Testit

`tools/testit/minipelit_3d.tscn` ja `tools/testit/minipelit_pihatyot.tscn`, ks. [kehitys.md](kehitys.md).
