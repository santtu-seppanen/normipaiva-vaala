# Laavun porukan vaatteet ja tarvikkeet (Joni ja Esa)

Jonin ja Esan asut kertovat, keitä he ovat: Joni on golfari, jolla on enemmän intoa kuin rahaa, ja Esa erämies, jonka kaikki
tavarat ovat käytössä kuluneita. Asut puetaan jokaisessa kohtauksessa samasta ulkonäöstä (`Looks.JONI`, `Looks.ESA`).

## Joni

| Osa | Miten tehty |
|---|---|
| Tuuheat mursunviikset | `mpfb_parta.gd` tyyli `tuuhea mursu`: peittää ylähuulen ja päät roikkuvat suupielten ohi |
| Tweed-lätsä ja golfkynä korvan takana | `lakit.gd latsa`, `porukan_asu.gd _kyna` |
| Valkoinen pikee, vihreät raidat kauluksessa ja hihansuissa | `mpfb_cloth.gdshader` paita 8 |
| Ruudullinen neuleliivi (argyle) | `porukan_asu.gd _liivi`, `porukka_asu.gdshader`: toinen kerros paidan verkosta |
| Prässihousut ja nahkavyö | `perusvaate.gd` "suorat", `_vyo` |
| Ruskeavalkoiset satulakengät | `_satulakengat` |
| Golfhansikas vasemmassa kädessä | `_hansikas`: rungon oma käsi ja kynnet, 1,2 mm ihon päällä, joten se istuu jokaisessa otteessa |
| Sandels-rinkka | alla |

**Sandels-rinkka** (`porukan_varusteet.gd rinkka`, hihnat `porukan_hihnat.gd`): 24 tölkin pahvipakkaus, jonka läpät on revitty auki.
Tölkit näkyvät sisällä, ja laatikko on kolhuilla ja jesarilla koossa. Kylkien tavarat ovat Jonin elämää:

**Sandels-salkku** (`scripts/sandels_salkku.gd`): sama 24-pakkaus umpinaisena, 0,41 x 0,17 x 0,27 m, origo pohjan keskellä. Pahvi
pullistuu tölkkien kohdalta, kulmat ovat kolhiintuneet (kolme eri lajia), taitteet kuluneet ja päädyissä on kantokahvan reikä,
josta näkyy pimeä sisus. Painatukset ovat kuvassa `assets/porukka/sandels_salkku.png` (`tools/porukka_painatus.py`).

- **Klubitalo** (`pino`): kolme päällekkäin. Alin on tummunut kosteudesta, ylin on revitty auki ja vajaa.
- **Tuparit** (`jalusta`): kasettiradio seisoo kahden salkun päällä.
- **Sandels-lamppu** (`lampun_jalka`): salkku seisoo päädyllään, eversti eteenpäin. Seiska-raudan ote menee kantokahvan reiästä
  sisään ja on teipattu jesarilla.
- **Neittävän Open** (`koroke`): puhujakoroke on ladottu limittäin seitsemästä salkusta kahden aluspuun päälle, kannessa on kolme
  lankkua. Korokkeen korkeus on `KOROKE_H` (0,39 m).

- **termospullo** hihnalla (kahvi kentälle), **kaksi tölkkiä** jesarilla (varalla) ja **pullonavaaja** narussa
- **golfpallot** vihreässä verkkopussissa ja **golfpyyhe** karabiinihaassa
- **mailat** tyhjässä tölkinpaikassa: wedge ja ykköspuu, jonka lapaa suojaa Jonin äidin neuloma tupsupipo
- olkaimet ovat jesaria; toisen pehmusteena on **puseron hiha** ("Se oli mun pusero.")

Rinkka on rintakehän luussa, ja hihnat ovat omat luustoon sidotut verkot: kulku mitataan säteillä paidan pintaan ja vedetään
kireälle. Lyöntipaikalla rinkka on maassa (`golf_paikat.gd lyomapaikka`), saunassa ja makuupussissa varusteita ei ole.

## Esa

| Osa | Miten tehty |
|---|---|
| Kulunut huopahattu | `lakit.gd erahattu`: nipistetty laki, punottu nahkanauha, metson sulka ja kalastusperho |
| Tummanvihreä ruutuflanelli | paita 9: kyynärpaikat, luunapit, kaulus auki ja harmaa aluspaita alla |
| Itse piirretty kartta rintataskussa | `_kartta`: kolme taitettua lehteä. **Tasku on auki** (`tasku_auki`): läppä on kääntynyt ylös, ja kartta nousee suusta |
| Erähousut | `mpfb_asu.gdshader` tyo 3: vahvistetut polvet ja reisitasku |
| Leveä nahkavyö ja puukko tupessa | `_puukko`, `puukko_nivel.gd`: tuppi riippuu lenkistään pystyssä, ja istuessa se kääntyy taakse |
| Lapikkaat ja villasukat | `perusvaate.gd VARRET.lapikas`: kippurakärki, sukan käänne varren suun yli |

## Leirin tavarat

`scripts/leirin_tavarat.gd` asettaa samat tavarat laavun leiriin (`laavu_porukka.gd`) ja sen välikohtauksiin
(`porukka_kohtaus.gd`): Esan **nokipannu** laakakivellä tulen reunassa, **eräreppu** penkin päässä (karttarulla pilkottaa läpän alta)
sekä **hakkuupölkky**, johon kirves on lyöty, ja halkoja. Esa juo kahvin visakuksasta ja Joni Sandelsia tölkistä. Yövahdissa
(`yovahti_game.gd`) pelaajan kädessä on sama pannu, ja klubitalon karttapöydällä (`golf_kohtaus.gd`) on Esan puukko.

Painokuvat (laatikko ja tölkki) tekee `tools/porukka_painatus.py` kansioon `assets/porukka/`.

## Sudenkuoppia

- **Ota kaikki pinnat:** kynnet ovat rungon omana pintanaan. Hansikkaasta ne tulivat läpi, kunnes kaikki käden pinnat otettiin mukaan.
- **Hatun vuori ulommas kuin hiukset:** `lakit_kuvat` mittaa sisimmän pinnan. Vuori on reunan mitassa (`_sovita` antaa varan), ei sen alla.
- **Kankaan kuvio kiiloittain:** lätsän tweed lasketaan kunkin kiilan omassa suunnassa napista reunaan. Lakin yli vinosti kiedottu
  kuvio venyi sormenjälkimäisiksi renkaiksi.
- **Säde kolmioiden saumaan menee ohi:** pintaa seuraava paperi mitataan viidellä vierekkäisellä säteellä, ja uloin osuma voittaa.
- **Taskussa, jossa on tavaraa, läppä on auki.** Kiinni napitetun läpän päällä kartta näytti liimatulta.

## Testi

`tools/testit/aja.sh tscn tools/testit/porukan_kuvat.tscn` kuvaa tarvikkeet yksitellen (`--vain=rinkka,tolkki,leiripannu,...`).
`--hahmot [--vain=joni,esa] [--rajaus=koko,kasvot,yla,tasku,vyo,jalat,kasi] [--anim=Walk --hetki=0.3]` kuvaa hahmot läheltä, ja
`--ajat` mittaa asun rakennusajan (toisesta kerrasta alkaen 70–100 ms).
