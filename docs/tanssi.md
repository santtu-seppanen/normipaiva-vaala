# Tanssit: tanssikeho, liikkeet ja esitykset

Titty Twisterin stripparin (Tiffany) lavaesitys ja kabinettitanssi sekä amatööri-illan tankoesitys. Tanssija tanssii
koko vartalolla musiikin tahdissa. Liikkeet ovat aksentoituja (painonsiirto iskun alussa), ja kädet ja pää tulevat
vartalon perässä. Esitykset ovat aikuisviihdettä ilman seksiä: nännit ovat aina peitossa (docs/tupsut.md).

## Tanssikeho (`scripts/tanssikeho.gd`)

Koko vartalon tanssiasento animaation (Idle) päälle. Liike antaa joka ruutu asennon sanakirjana (kanavat), ja keho
pehmentää kanavat kriittisesti vaimennetuilla jousilla ja asettaa ne hahmoon:

- lantion siirto (`character.gd lantio_siirto`) ja lantion, selkärangan, kaulan, pään ja solisluiden ohitukset;
- jalat lattiaan IK:lla (kantapää nousee päkiän ympäri, polvi saranan tasossa: `ik_sarana`);
- kädet IK:lla rintakehän kehyksessä, joten ne kulkevat vartalon mukana. Kämmen voi olla kiinni vartalossa
  (`kl_abs`/`kl_p`: kämmen lanteella, reidellä tai kyljellä, `kammen_pinnalle` sovittaa kämmenen läpimenomallin
  pintaan, ja kämmenen suunta on sama pinnan normaali käännettynä). Kiintopisteen jousi on lantion kehyksessä, joten
  kämmen seuraa lantion heilahdusta viiveettä eikä uppoa;
- käden kohde pysyy ulottuvilla: enintään `KADEN_ULOTTUMA` ja vähintään `KADEN_MIN` käsivarren pituudesta olkapäästä
  (pehmeästi; lähempänä kyynärpään suunta ei määräydy ja kyynärpää kääntyy ympäri). Lopuksi `kammen_ulos` siirtää
  käden todellisen kappaleen (edellisen ruudun asento) uuteen kohteeseen ja työntää sen ulos vartalosta ja jaloista
  samalla mitalla kuin läpimenokorjaus (`Lapimenot._pen`): kahden pinta-asennon välissä suora väli kulkee kuperan
  pinnan sisältä, ja riippuva käsi osuu heiluvaan reiteen. Läpimenokorjaus työntäisi kättä ruutu kerrallaan ja käsi
  nykisi;
- pää pitää oman asentonsa (eristys): kun rinta kiertyy, kaula kiertyy vastaan.

Kanavat ja yksiköt ovat tiedoston alussa. Hahmon avaruus: eteen -Z, oikea +X. Lisäksi `lisa` (jousien ohi lisättävät
kierrot, esim. tupsujen 3 Hz:n shimmy), `jalka_maa` (askel maailmassa, tankokävely), `pohja_kierto` (kasvojen suunta,
jonka päälle `kaanto` kiertää), `paino` (0 = animaatio, siirtymät) ja `vapauta()`.

## Liikkeet (`scripts/tanssiliikkeet.gd`)

Liike on funktio (keho, isku, args) → asento. Vartalo ja kädet ovat erikseen, ja ohjelma yhdistää ne:
`[vartalo, iskut, kädet, args]` silmukkana (`soita`). Liikkeestä toiseen sekoitetaan yhden iskun aikana, ja käden
kohteet kulkevat kaarena olkapään ympäri (`sekoita`, `KAARI`), joten käsi ei oikaise olkapään tai kasvojen läpi. Myös
liike ilman käsiä (`null`) sekoittuu kaarena: `LEPO` antaa käsille tanssikehon oletuksen (kädet riippuvat).

Kämmenen suunnat (`kl_kammen`, `kl_sormet`) ovat rintakehän kehyksessä (R, U, F), jossa F = eteen = hahmon -Z. Kämmen
vartalolla saa suuntansa pinnan normaalista (`_lanteella`, `_reidella` palauttavat sen), ja sormet ovat osin
kyynärvarren jatkeena, jottei ranne taivu yli rajan.

- Vartalo: `seisonta`, `keinunta` (paino jalalta toiselle, painoton kantapää nousee), `kahdeksikko` (lantion
  kahdeksikko), `ympyra`, `aalto` (kehoaalto rinnasta lantioon), `lasku` (lasku kyykkyyn ja nousu pakarat edellä),
  `kaanto` (päkiöillä, pää spottaa), `hiusheitto`, `esittely` (askel yleisöä kohti), `tankokavely`, `tupsuttelu`
  (rinnan shimmy, tupsut pyörivät).
- Kädet: käärme harteilla `kaarme_a`, `kaarme_b`, `kaarme_ylos`, `kaarme_esittely`; vapaat kädet `hiuksissa`,
  `vartalolla` (liukuvat pään sivulta lanteille), `reisilla`, `lanteilla`. Selin yleisöön args `selin` (katse olan yli).

Referenssit: striptease- ja käärmetanssin perusliikkeet (lantion keinunta ja kahdeksikko, kehoaalto, lasku ja nousu
pakarat edellä, hiusheitto, kääntö selin ja katse olan yli, käärmeen esittely yleisölle) sekä tankotanssin kävely
tangon ympäri ote tangosta. Käärmeen kanssa liikkeet ovat hitaita ja pehmeitä (python ei pidä nopeista kierroksista).

## Lavaesitys (`scripts/kaarmetanssi.gd`)

`ohjelma()`: alku, keinunta, **tankokävely** (oikea käsi tangossa `Ote.tartu`-otteella, kierros tangon ympäri, askeleet
lasketaan maailmassa: tukijalka pysyy, heilahtava jalka nousee, varpaat alas), kahdeksikko, aalto, käärmeen esittely,
kääntö selin ja kahdeksikko selin, kääntö eteen, lasku, keinunta, hiusheitto (64 + 18 iskua). Tahti tulee soivasta
biisistä (`baarimusiikki.gd tahti`) puolitettuna, kun biisi on nopea (yli 100 iskua/min); kello lukittuu biisin
iskuihin. Ilman musiikkia 76 iskua/min.

Minuutin kohdalla riisuminen (docs/pelin-sisalto.md), jonka jälkeen `ohjelma_tupsut()` esityksen loppuun: tupsuttelu
(propellit vastakkaisiin suuntiin ja samaan suuntaan kädet lanteilla, propellit kädet ylhäällä, samaan suuntaan kädet
lanteilla eteen nojaten) vuorottelee tanssiliikkeiden kanssa, joissa tupsut heiluvat vapaina. Pyöritettäessä
käärme ei ole rinnan edessä (tupsut törmäävät sen runkoon).

## Kabinetti (`scripts/kabinetti_show.gd`)

Tanssivaihe (`ohjelma_kabinetti()`, 16 iskua 80 iskua/min = vaiheen 12 s) tanssikeholla ilman käärmettä: seisonta
kädet liukuen vyötäröltä rinnan ja kasvojen sivuja pitkin hiuksiin, keinunta kädet hiuksissa (ranteet ohimoiden
yllä, kyynärpäät ulkona), kahdeksikko kädet liukuen hiuksista kasvojen sivuja pitkin rinnan sivuille ja lanteille
(kasvojen ja kaulan kohdalla kyynärpäät edessä ja alhaalla, kyynärvarret pystyssä; ulos osoittavat kyynärpäät
antoivat vaakasuorat käsivarret, T-asennon), hiusheitto kädet lanteilla, kehoaalto istujaa kohti kädet reisillä
(kämmen reiden etu- ja ulkosivun välissä, jotta eteen nojaava rintakehä ei osu kyynärvarteen) ja seisonta kädet
lanteilla. Keho häivytetään animaatiosta sisään ja ulos (`KAB_HAIVYTYS`: paino ja
IK-ketjujen paino) ennen kierrosta tuolin ympäri, ja kasvot pysyvät istujaan (`pohja_kierto`). Muut vaiheet (tuolin
kierros, nojaus, riisuminen, heitto, tupsut, poskisuukko) ovat ennallaan.

## Amatööri-illan tankoesitys (`scripts/tanko_game.gd`)

Kömpelömpi kuin ammattilaisen. Kävellessä tangon ympäri vapaa vasen käsi pyörittää välillä lassoa pään yllä (nyrkki
pään vasemmalla puolella, kyynärpää ulkona; nosto kaarena sivun kautta, `_lasso_paino`). Ilmaliikkeissä jalat menevät
saksiotteeseen 0,5 s:ssa, kun animaatio vaihtuu (`_jalat_w`).

**Vahinkotemppu** (kerran esityksessä: ensimmäinen ohilyönti kolmannesta liikkeestä alkaen ei kasvata
ohilyöntejä): potku jatkuu liian pitkälle ja ote lipsahtaa (esim. "Tuulimylly... ote lipsahti!"). Kädet huitovat, jalat kiertävät kärrynpyöränä
yli, reidet nappaavat tangon ja syntyy **ylösalainen risti**: jalat suorina tankoa pitkin tanko nilkkojen välissä,
selkä kaartuu, kädet sivuille, ja hahmo pyörii tangon ympäri hidastuen ("Ilman käsiä! Yleisö villiintyy, eikä kukaan
usko, että se oli vahinko."). Sitten kärrynpyörä alas seisomaan ja kädet V:hen yleisölle. Juomarahat +6,5 mk, ja liike
lasketaan onnistuneeksi.

## Testit

- `tools/testit/tanssi_studio.tscn`: lavaesitys ilman baaria (ohjeet tiedoston alussa): nykiminen, nivelrajat,
  läpimenot, jalkapohjien liukuma ja tankokävelyn tukijalan liike; kuvat tasavälein tai video. `--ohjelma=kabinetti`
  tanssii kabinetin ohjelman (ilman käärmettä, tahti 76/min). `STUDIO_LAPIMITTA=1` mittaa läpimenot ilman korjausta
  (`STUDIO_JALJITA`-rivit), jolloin näkee, mikä osa osuu mihin ja kuinka syvälle.
- `tools/testit/tanko_temppu.tscn`: amatööriesitys alusta loppuun, kolmas liike tahallaan ohi: tempun vaiheet kuvina
  (risti myös edestä, sivulta, takaa, ylhäältä ja haarasta), lasso kuvina, kiinteät läpimenot, ranteiden kiihtyvyys,
  nivelrajat ja lopputila. `--video` tekee koko esityksestä videon.
- `scene kaarme_kuristus` osa 9 (`KUR_OSAT=9`): kabinetti; tanssivaiheesta koko vaiheen ranteiden kiihtyvyys ja
  läpimenot iskun välein (`_tanssi_seuranta`).
- `tools/testit/tupsut_testi.gd` ja `scene kaarmetanssi`: tupsut ja riisuminen.
