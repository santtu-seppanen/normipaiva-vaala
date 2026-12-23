# Liiketyyli (`scripts/liiketyyli.gd`)

Hahmon oma tapa kävellä ja seistä valmiin animaation päällä. Tyyli ei ole uusi animaatio vaan kerros: sama `Walk`,
`Walk_Formal` ja `Idle` pyörii alla, ja tyyli muuttaa lantion, selän ja jalkojen asentoa joka ruudulla. Siksi sama tyyli
käy jokaiselle hahmolle ja vartalolle: mitat otetaan hahmon omasta luurangosta (lonkkien väli, jalan pituus).

Hahmoille on annettu yksi tyyli, **`viehkea`**: keinuva kävely kapealla raiteella ja seisonta paino yhdellä jalalla. Se on
täydellä painolla pelin päänaisilla:

| Hahmo | Look | Vartalo |
|---|---|---|
| Titty Twisterin tanssija | `kajaani_baari_interior.gd STRIPPARI_LOOK` | `f_strippari` |
| Sinikka | `Looks.SINIKKA` (myös `sinikka_seura` ja `sinikka_bikini`) | `f_sinikka` |
| Helena | `cutscene.gd HELENA` (myös saunan asu `sauna_look` ja laukun bikinit) | `f_bust` |
| Minttu | `Looks.MINTTU` | `f_bust` |
| Katja | `Looks.KATJA` | `f_sinikka` |

Toinen tyyli on **`rento`** (miesten arkiseisonta): jalat hartioiden alla, paino hieman toisella jalalla, vaihto noin yhdeksän sekunnin
välein, kävely animaation oma. Se annetaan seisoville hahmoille
kohtauksessa funktiolla `Liiketyyli.rento(ch)` (laavun porukan kohtaukset ja golf), ei lookissa.

Kolmas tyyli on **`vanha`** ([vanhat.md](vanhat.md)): kumara yläselkä, polvet hieman koukussa, jalat lähekkäin, painonsiirto 14 sekunnin
välein ja vaimea käsien heilunta. Sen saavat kaikki hahmot, joiden lookissa on `"old": true` tai mummon permanentti. Sillä on
kolme omaa, vapaaehtoista avainta: `kumara` (yläselkä pyöristyy eteen, astetta), `polvet` (lantion lasku osuutena jalan pituudesta)
ja `vaimea` (osuus, jolla käsien heilunta eteen ja taakse pienenee kävellessä).

Välimalleja ei ole: jokaisella paino on 1,0 (käyttäjä 2026-12-22).

## Käyttö

```gdscript
# Lookissa: kaikki tästä lookista tehdyt hahmot saavat tyylin (Looks.make).
const LOOK := {"body": "f_slim", ..., "tyyli": "viehkea"}  # "tyyli_paino": 0.6 antaisi hillityn version

# Tai suoraan hahmolle; "" poistaa tyylin.
hahmo.set_tyyli("viehkea", 0.6)

# Vain kävely tai vain seisonta (oletus molemmat).
hahmo.set_tyyli_osat(true, false)
```

- **`tyyli_paino`** (0..1) skaalaa kaiken: 1,0 (oletus) on täysi tyyli, ja se on kaikilla pelin hahmoilla, joilla tyyli
  on. Pienempi paino (0,5–0,6 = hillitty versio) on tuettu, mutta ei käytössä.
- **`TYYLI_POIS=1`** (ympäristömuuttuja) ottaa tyylit pois kaikilta: vertailuajot ja -kuvat ilman tyyliä.
- Tyylittömälle hahmolle kerros ei maksa mitään (`tyyli` on tyhjä). Tyylillä asennon lasku kasvaa noin 0,15–0,18 ms
  hahmoa kohti ruudussa (mitattu: tanssija 104 → 273 µs, Sinikka 138 → 300 µs), joten tyyliä ei kannata antaa kymmenille
  taustahahmoille.

## Mitä `viehkea` tekee

Kaikki luvut ovat `TYYLIT`-taulukossa. Kulmat asteina, siirrot osuutena lonkkien puolivälistä, osuudet 0..1.

| Avain | Arvo | Vaikutus |
|---|---|---|
| `kapeus` | 0,8 | Kävelyn raide kapenee: jalat lähes samalle viivalle. Heilahtava jalka kiertää tukijalan ohi animaation leveydeltä (`OHI_LEVEYS`), jotta sääret ja reidet eivät osu toisiinsa. |
| `keinu` | 0,15 | Lantio siirtyy tukijalan päälle. |
| `kallistus` | 9° | Heilahtavan puolen lonkka laskee (tukijalan lonkka ei nouse: kallistus on tukijalan lonkan ympäri). |
| `kierto` | 8° | Heilahtavan puolen lonkka kiertyy eteen askeleen mukana. |
| `pito` | 0,1 | Keinu viipyy hetken ääriasennossa (0 = puhdas sini). |
| `hartiat`, `hartia_kallistus` | 0,6 / 0,25 | Hartiat tekevät vastaliikkeen lantion kiertoon ja kallistukseen. |
| `s_keinu`, `s_kallistus`, `s_kierto` | 0,5 / 9° / 4° | Seisonta: paino yhdelle jalalle, vapaan puolen lonkka alas ja eteen. |
| `s_kapeus`, `s_porras` | 0,5 / 0,6 | Seisonta: jalat lähemmäs sivu- ja etu-takasuunnassa (animaation `Idle` on leveä haara-asento). |
| `s_polvi` | 12° | Vapaan jalan polvi kääntyy sisään. |
| `s_vaihto` | 6 s | Painojalka vaihtuu tällä välillä (hahmokohtainen vaihtelu, siirtymä 1,6 s). |
| `ryhti` | 4° | Lantion yläreuna eteen ja rinta ylös. |
| `paa` | 0,85 | Pää pitää animaation suunnan (vakaa katse), vaikka hartiat liikkuvat. |
| `kadet` | 0° | Olkavarsien lisäkulma ulos. Väli vartaloon säilytetään tämän lisäksi laskemalla. |
| `sormet` | 0,6 | Sormet aukeavat nyrkistä kohti lepoasentoa. |

Laskennan järjestys joka ruudulla (animaation jälkeen, ennen ohituksia ja IK:ta, `character.gd _update_pose`):

1. Animaation asento talteen (lantio, selkä, pää, olkavarret, jalat).
2. Lantio siirtyy, kallistuu ja kiertyy kävelyn vaiheen tai painojalan mukaan.
3. Selkä jakaa eron lantion ja rintakehän välillä kolmelle nikamalle (`SELKA`): alaselkä seuraa lantiota ja taive on
   rintarangassa, jolloin rintakehä ja pää palaavat keskilinjalle.
4. Olkavarret pitävät animaation suunnan ja väistävät ulos sen verran kuin lantio tai reisi työntyy käden puolelle.
5. Jalkaterät viedään kohteisiinsa kahden luun IK:lla (`Character.ik_ratkaise`): tukijalka pysyy maassa paikallaan,
   vaikka lantio liikkuu. Polven suunta tulee polven saranan akselista (`Nivelet.flex_axis`), ei luiden paikoista.
   Jos jalka ei yletä, lantio laskee tarvittavan verran.
6. Nivelrajat (`Nivelet`) tyylin muuttamille luille. `tyyli.rajattu` kertoo rajausten määrän: 0 = tyyli mahtuu rajoihin.

Suunnat (hahmon avaruus): eteen −Z, oikea +X. Kulmien etumerkit: kallistus + = oikea lonkka alas, kierto + = oikea
lonkka eteen, ryhti + = lantion yläreuna eteen ja rinta ylös.

## Milloin tyyli väistyy

Tyyli on voimassa vain, kun animaatio on kävelyä (`KAVELY`) tai seisontaa (`SEISONTA`) **eikä** kohtaus ohjaa itse runkoa
tai jalkoja (`Character.runko_ohjattu`: nollasta poikkeava ohitus lantiolle tai selälle, tai IK-ketju jalalle). Muulloin se häipyy pois
pehmeästi ja on kokonaan poissa `HAIVYTYS`-ajassa (0,5 s). Istuminen, tanssi (`tanssiliike.gd`), lavashow ja
esitysten koreografia ovat siis ennallaan.

Kulmalla 0 asetettu ohitus ei ole ohjausta: kohtaus, joka asettaa rungon ohitukset joka ruudulla (esim.
`Tanssiliike.lantio` voimakkuudella 0 kävelyn aikana), ei estä tyyliä. Ohituksia ei pidä poistaa tyylin takia: ne
sovelletaan lisäysjärjestyksessä, ja poisto ja uusi lisäys vaihtaa järjestyksen (pää ennen lantiota), mikä muuttaa
kohtauksen myöhempiä asentoja (kabinetin suukon rako oli näin kiinteällä ruudunpäivityksellä 1,4 mm, ilman poistoa 9,5–27,5 mm). `TYYLI_LOKI=1` tulostaa
rivin aina, kun tyyli alkaa vaikuttaa hahmoon tai väistyy (`TYYLI <polku> viehkea: päälle|pois`): jos riviä ei tule,
tyyli ei ole päässyt päälle.

Häivytys etenee vain ajan mukana. Kun asento lasketaan ajan kulumatta (`refresh_pose`, testin silmukka `play` + `seek`),
tyylin paino jää siihen, missä se oli, ja tyyli pysyy päällä muissakin animaatioissa. Testi, joka mittaa animaatioita
pelin lookeilla ajan kulumatta, ottaa siksi tyylin pois (`hahmo.set_tyyli("")`, esim. `tools/testit/lapimenot.gd`).

Kohtaus, joka rakentaa koreografiansa seisonnan perusasennon päälle (mittaa jalkojen paikat, asettaa IK-kohteet), ottaa
seisonnan pois: kabinetin yksityisesitys (`kabinetti_show.gd`) käyttää tyyliä vain kävelyihin (sisääntulo verhosta ja
kierros tuolin ympäri, `set_tyyli_osat(true, false)`), ja tanssi, nojaus ja muut vaiheet ovat ennallaan.

Pelissä tyyli näkyy nyt näissä: kabinetin kaksi kävelyä ja tanssijan seisonta lavan sivussa amatööri-illan aikana
(`kajaani_baari_interior.gd`, `Idle`). Lavalla hän tanssii (`Dance` ja käärmetanssin koreografia), jolloin tyyli on poissa.

## Mitattu

Tanssija, `Walk_Formal` nopeudella 0,8:

| | Animaatio | `viehkea` |
|---|---|---|
| Raide (nilkkojen väli tukivaiheessa) | 19,5 cm | 3,9 cm |
| Lantion kallistus | ±2,4° | ±9,8° |
| Lantion kierto | ±2,0° | ±5,8° (askeleen mukana; animaatiossa hartioiden mukana) |
| Lantion sivusiirto | ±2,0 cm | ±3,3 cm |
| Hartiat lantion kiertoon nähden | samaan suuntaan (+0,98) | vastaan (−0,99) |
| Pään sivuliike | ±1,6 cm | ±2,4 cm |
| Tukijalan liukuma sivulle | 9,7 mm | 1,9 mm |
| Seisonta: lantion kallistus | ±0,0° | ±9,0° |
| Seisonta: nilkkojen väli | 57,7 cm | 26,0 cm |

Nivelrajauksia 0, kehon omia läpimenokorjauksia 0, jalkapohjan korkeus ennallaan.

Kaikki hahmot täydellä painolla (animaatio → `viehkea`; käsien väli = kyynärvarren ja käden pienin väli vartaloon ja reisiin
oikeasta verkosta):

| Hahmo | Raide `Walk_Formal` | Lantion sivusiirto, seisonta | Nilkkojen väli, seisonta | Käsien väli `Walk_Formal` / `Walk` / seisonta | Lantion lasku enint. (`Walk`) |
|---|---|---|---|---|---|
| Tanssija | 19,5 → 3,9 cm | ±5,0 cm | 57,7 → 26,0 cm | 72 → 60 / 64 → 57 / 68 → 68 mm | 7,7 mm |
| Sinikka | 22,1 → 4,4 cm | ±5,8 cm | 60,1 → 27,2 cm | 56 → 55 / 48 → 66 / 57 → 56 mm | 9,7 mm |
| Helena | 22,4 → 4,5 cm | ±5,9 cm | 59,3 → 26,9 cm | 44 → 43 / 36 → 43 / 44 → 43 mm | 10,2 mm |
| Minttu | 21,9 → 4,4 cm | ±5,7 cm | 57,9 → 26,3 cm | 42 → 42 / 28 → 35 / 37 → 38 mm | 10,0 mm |
| Katja | 22,8 → 4,6 cm | ±6,0 cm | 60,4 → 27,4 cm | 42 → 43 / 24 → 41 / 34 → 37 mm | 10,5 mm |

Jokaisella nivelrajauksia 0, kehon omia läpimenokorjauksia 0 (myös ilman korjausta mallissa ei päällekkäisyyttä) ja
jalkapohjan alin kohta sama kuin animaatiossa. Lantion kallistus (±9,8° kävely, ±9,0° seisonta) ja kierto (±5,8°) ovat
kaikilla samat: ne ovat tyylin kulmia, ja vain siirrot skaalautuvat vartalon mittoihin.

## Tyyli toiselle hahmolle

1. Lisää lookiin `"tyyli": "viehkea"` (ja `"tyyli_paino"` vain, jos halutaan hillitty versio).
2. Lisää hahmo testikohtaukseen (`tools/testit/liiketyyli.gd _run`: `_pari(nimi, look, paino)`) ja aja se
   `NIVEL_LOKI=1`:llä. Katso rivit: nivelrajauksia 0, käsien väli vartaloon ei pienene, jalkapohja ei painu lattiaan.
3. Katso kuvat edestä, takaa, sivulta ja ylhäältä (kävelyn kahdeksan vaihetta ja seisonnan kolme tilaa).
4. Jos hahmo esiintyy kohtauksessa, joka ohjaa runkoa vasta seisonnan jälkeen, harkitse `set_tyyli_osat`.

Aiemmin kehon läpimenokorjaus (`Lapimenot`) hälytti muilla vartaloilla väärin ja siirsi kättä turhaan (Sinikka:
kyynärvarsi "alaselässä" 12–19 mm, vaikka oikean verkon väli oli 82 mm). Syy oli mallin kylkipää, ei tyyli: vartalon
kappaleen pää oli pallo, joka ulottui Sinikan kyljestä 130 mm (iho 25 mm), ja lantion keinu vei sen käden kohdalle.
Kylkipäät ovat nyt litteitä ([lapimenot.md](lapimenot.md)), ja hälytys on poissa kaikilta testin vartaloilta.

Miehen vartalolla (`Looks.player`, testissä vain mittauksena) käsien väli vartaloon pienenee kävelyssä 31 → 23 mm
(`Walk_Formal`): mittaa ja katso kuvat ennen kuin tyyli annetaan miehelle.

Uusi tyyli on uusi rivi `TYYLIT`-taulukkoon samoilla avaimilla (esim. jäykkä, laahustava tai keikaroiva kävely).
Uusi kävelyanimaatio lisätään `KAVELY`-taulukkoon: `v0` = kohta, jossa vasen jalka osuu maahan, ja `ohi` = kohta
tukivaiheen alusta, jossa heilahtava jalka ohittaa tukijalan (testikohtaus tulostaa mittaukset).

## Testi

`tools/testit/aja.sh tscn tools/testit/liiketyyli.tscn`: sama hahmo vierekkäin ilman tyyliä ja tyylillä (tanssija, Sinikka,
Helena, Minttu ja Katja täydellä painolla, mies vain mittauksena). Mittaa raiteen, lantion, hartiat, pään, tukijalan liukuman,
jalkapohjan korkeuden, ylettämisen, nivelrajaukset, käsien välin vartaloon oikeasta verkosta ja siirtymät (seisonta →
kävely → seisonta → kohtaus ohjaa → vapautus) ja ottaa kuvat `<hahmo>_kavely_<vaihe>_<suunta>` ja
`<hahmo>_seisonta_<tila>_<suunta>` jokaisesta naisesta (`LT_KUVAT=<hahmo>`: vain yhden kuvat). `--video` tekee
vertailuvideon (`liiketyyli.avi`; `LT_VIDEO=sinikka,helena` rajaa hahmot). `LT_LAPI=1` tulostaa lisäksi kehon omat läpimenot ilman korjausta, `Lapimenot`-mallin
pahimman kohdan oikeaa verkkoa vasten (`lapi-malli`: mallin säde ja ihon ulottuma samaan suuntaan) ja vartalon mallin
sovituksen ihoon (`lapi-sovitus`).
