# Sulkeisjärjestys: asennot, liikkeet, aseotteet ja muodot

Hahmot liikkuvat Puolustusvoimien **Sulkeisjärjestysoppaan (2016)** luvun 2 mukaan. Moduuleja on kolme:

| Moduuli | Mitä tekee |
| --- | --- |
| `scripts/sulkeis.gd` | yksi sotilas: asento, lepo, käännökset, marssi, tahtijuoksu, ojennus, tervehdys, lakkiotteet, rukousasento, sivuaskel |
| `scripts/sulkeis_ase.gd` | rynnäkkökivääri: olalla, edessä ja selässä, hihna ja aseotteet (`s.ota_ase()`) |
| `scripts/sulkeis_osasto.gd` | osasto: rivi, paririvi, jono ja parijono, ojentautuminen, muodonmuutokset, kaarto, poistuminen ja järjestyminen |

Niitä käyttävät sulkeisharjoitus (`sulkeiset_game.gd`), valatilaisuus (`vala_game.gd`) ja varuskunnan portin vartiomies
(`retki_varuskunta.gd`).

```gdscript
const Sulkeis := preload("res://scripts/sulkeis.gd")
var s := Sulkeis.new(hahmo, {"aani": true, "askel": 0.66})  # yksi olio per hahmo
s.lepo(true)            # heti = ilman siirtymää (kohtauksen alku)
s.asento()
s.kaannos(-PI / 2)      # oikeaan; PI / 2 vasempaan, PI täyskäännös (aina vasemman kautta)
s.mars()                # TAHDISSA – MARS
s.seis()                # OSASTO – SEIS
s.katse(deg_to_rad(-50))  # katse oikeaan; 0 = eteen
s.nytkahda()            # ennakoitu liike: ylävartalo käy edessä ja palaa, jalat ja kädet pysyvät
s.juoksuun()            # JUOKSUUN – MARS (asennosta tai marssista); s.kayntiin() takaisin tahtimarssiin
s.askelkerroin = 0.5    # puolin askelin (kaarrossa)
s.mars_matka(3.3)       # marssii matkan ja pysähtyy; s.askelia(4) askelmäärän mukaan, s.mars_polku(pisteet) polkua pitkin
s.sivuaskel(1)          # askel oikealle (-1 vasemmalle); s.siirry(v) siirtää jalkaparin vektorin verran (ojentautuminen)
s.ojennus("nyrkki", -1.0, kohde)   # "nyrkki" naapurin olkapäälle, "kammen" edellisen lapaan, "paa" vain katse; s.katse_eteen()
s.tervehdi()            # käsi ohimolle; s.kasi_alas()
s.rukous()              # katse maahan; s.aamen()
s.lakki = lakki         # päähine, jota lakkiotteet liikuttavat
s.lakki_paasta()        # LAKKI – PÄÄSTÄ; s.lakki_paahan()
var ase = s.ota_ase("olalla")      # kivääri; ase.eteen(), ase.olalle(), ase.selkaan(), ase.eteen(true) + ase.jatka() vaiheittain
s.paivita(delta)        # joka ruutu
s.vapauta()             # ohjaus pois, animaatio saa raajat takaisin
```

Valinnat: `kadet` (`"lr"`, `"l"`, `"r"` tai `""`: mitä käsiä moduuli ohjaa, esim. lipunkantajan oikea käsi on tangossa),
`aani` (kantapäiden kopsahdus, pelaajan hahmolle), `paa` (pää pystyyn), `askel` (marssin askelpituus metreinä; osastossa
kaikilla sama, jotta rivi pysyy koossa). Luettavat tiedot: `tila` (`asento`, `lepo`, `kaannos`, `mars`, `seis`),
`liikkeessa()`, `matka`, `vasen_n`, `oikea_n`, `vaihe`.

## Mitä opas vaatii ja miten se on tehty

| Oppaan kohta | Vaatimus | Toteutus |
| --- | --- | --- |
| 2.1 Asento | Kantapäät yhdessä, jalkaterät noin 60° auki, polvet suorina | Jalat IK:lla: kumpikin jalkaterä 30° ulos, koko jalka kiertyy lonkasta (`_jalka_ik`). Nilkkojen paikka lasketaan saappaan pinnasta niin, että kantojen sisäreunojen väli on 6 mm (`_mittaa_jalat`, `_tarkenna_jalat`). Mallin korkeus valitaan niin, että polvet ovat suorina ja pohjat maassa (`_korkeus`). |
| 2.1 | Kädet suorina sivuilla nyrkissä, rystyset sivulle, peukalo etusormen kylkeä vasten, keskisormi reiden keskikohdalla | Nyrkki `nyrkki()`: sormet vierekkäin ja koukussa, peukalon kärki etusormen tyviluun kylkeen nivelrajojen sisällä. Ranne sovitetaan reiden ja lantion sivun pintaan (`_sovita_ranne`): nyrkin pinta 3 mm housun pinnasta, keskisormi sivun keskikohdalla. |
| 2.1 | Pää pystyssä, katse suoraan eteen, seistään liikkumatta | Pohjana liikkumaton `A_TPose`, raajat IK:lla; kaulan ohitus nostaa pään pystyyn (`_paa`). |
| 2.2 Lepo | Vasen jalka jalkaterän mitan sivulle, paino molemmilla jaloilla, kädet vapaasti sivuilla | Vasen nilkka saappaan pituuden verran sivulle, malli siirtyy puolet matkasta (lantio jalkojen puolivälissä). Kädet rentoina, sormet löysästi koukussa, kyynärpäät hieman koukussa (`_sovita_ranne` lepo). Siirtymä 0,14 s. |
| 2.3 Käännökset | Oikeaan: oikealla kantapäällä ja vasemmalla päkiällä 90°, sitten vasen jalka viereen polvea koukistamatta. Vasempaan peilikuvana, täyskäännös aina vasempaan | Kaksi vaihetta (`_kaanny`): hahmo kiertyy napajalan kantapään ympäri (kanta pysyy paikallaan, vapaan jalan päkiä maassa), sitten vapaa jalka tuodaan suorana viereen. Ajat `KAANNOS_T` ja `TAYS_T`. |
| 2.9 Tahtimarssi | Lähtöaskel vasemmalla, noin jalkaterän mittainen, polvi ja nilkka ojennettuina; vasen käsi temmataan suorana sivulle takaviistoon nyrkki vyötärön korkeudelle rystyset ylävasemmalle, oikea käsi vartalon eteen kyynärvarsi vaakasuorassa nyrkki navan kohdalle | `_lahtoaskel`: oikea jalka pysyy paikallaan, vasen astuu saappaan mitan eteen suorin jaloin, kädet ääriasentoihin. Sen jälkeen `Walk_Formal`-animaatio, jonka käsien tilalle tulevat oppaan heilahdukset (`_aseta_kadet_marssi`). Etukäsi sovitetaan vartalon pintaan (`_etukasi`): kyynärvarsi vaakasuorassa, nyrkki keskilinjalla 3 cm vatsan edessä. Takakäsi 50° pystystä ja 18° takaviistoon. |
| 2.9 | Tahti 114–120 askelta minuutissa, askel noin 80 cm | Tahti 117 (`TAHTI` 1,95 askelta/s). Askel on animaation mittainen (0,65 m 1,8 m:n hahmolla; osastossa `askel`): pidempi askel vaatisi uuden animaation. |
| 2.9 OSASTO – SEIS | Toimeenpano-osa oikean jalan osuessa maahan; vasen jalka ottaa vielä askeleen ja oikea tuodaan viereen | `seis()` jatkaa seuraavaan vasemman jalan askeleeseen, vasen pysyy paikallaan ja oikea tuodaan viereen (`_aloita_seis`, `_pysahdy`). Sulkeispelissä kersantti antaa toimeenpano-osan, kun pelaajan `oikea_n` kasvaa. |
| 2.1, 2.2 Ase | Ase olalla piippu ylöspäin oikean olkapään takana, vasen kylki selkää vasten, hihna oikeassa nyrkissä rinnan korkeudella | `sulkeis_ase.gd`, asento "olalla". Selän, rinnan ja olkapään pinta mitataan verkosta (`sovita`), joten ase ei painu vartaloon. |
| 2.4 Ojennus | Suuntamies seisoo paikallaan, muut kääntävät katseen häneen ja nostavat käden: rivissä nyrkki naapurin olkapäälle, jonossa kämmen edellisen lapaan. KATSE ETEEN – PÄIN laskee kädet | `ojennus(tapa, suunta, kohde)`; `sulkeis_osasto.gd osuus()` päättää, kuka tekee mitä missäkin muodossa, ja kohde lasketaan naapurin olkaluusta. Väli 0,88 m (`VALI`) on nyrkin mitta. `ojentaudu()` siirtää väärässä paikassa seisovat pienin askelin. |
| 2.5 Aseotteet | ETEEN – VIE ja OLALLE – VIE kahdessa vaiheessa (myös VAIHEITTAIN … YKS – KAKS), SELKÄÄN – VIE; vain kädet liikkuvat | `eteen()`, `olalle()`, `selkaan()`: avainasennot, joiden välillä kivääri, hihna ja kädet kulkevat yhdessä. Sormet sovitetaan aseeseen `Ote`-moduulilla. |
| 2.8 Lakkiotteet | Oikea käsi lippaan, lakki vyötärön eteen, vasen käsi reunaan (peukalo päälle, muut sormet alle), oikea käsi sivulle | `lakki_paasta()`, `lakki_paahan()`. Vasen käsi haetaan niin, että kaikki sormet mahtuvat kaarevan seinän sisäpuolelle ja peukalo jää päälle (`_lakin_vasen`). Lakin alle painettu tukka nousee, kun lakki irtoaa päästä (`tukka_vapaaksi`). |
| 2.8 Rukousasento | Pää kumarassa, katse maahan noin 3 m eteen | `rukous()`: kaulan ja pään kulma 29°. |
| 2.10 Tahtijuoksu | Lähtö vasemmalla polvi ylhäällä, kädet koukussa, tahti säilyy | `juoksuun()`: `Jog_Fwd`-animaatio, jonka tahti ja askel on sovitettu (2,75 askelta/s, 1,0 m) ja tukijalka lukittu maahan. |
| 2.11 Kaarto | Kaarteen puoleinen sivustamies kiertää pientä ympyrää puolin askelin, muut ojentautuvat häneen, uloin kulkee täysin askelin; sen jälkeen puolin askelin, kunnes ETEEN – PÄIN | `kaarto(suunta, kulma)` ja `eteenpain()`: jokainen kulkee oman säteensä kaarta samassa kulmassa, askelpituus säteen mukaan. |
| 2.12 Siirtyminen | Osasto siirtyy käsketyn askelmäärän | `siirry_askelia(n)`. |
| 2.13 Kunnianosoitus | HUOMIO, KATSE OIKEAAN – PÄIN, komentaja tervehtii, KATSE ETEEN – PÄIN | `katse()`, `tervehdi()`. Käden asentoa opas ei kuvaa: se on yleisen tavan mukainen. |
| 2.14–2.17 Muodot | Rivi ↔ paririvi ja jono ↔ parijono paikalla ja liikkeessä, suuntamies pysyy; TAAKSE – POISTU ja JÄRJESTY | `muutos()`, `muutos_liikkeessa()`, `poistu()`, `jarjesty()`. Käännöksessä rivi muuttuu jonoksi ja paririvi parijonoksi (`kaannetty`). |

## Sovitus pintaan

Hahmot ovat eri kokoisia ja eri muotoisia (pituus, vatsa, lihakset, vaatteet), joten paikkoja ei ole kirjoitettu vakioina.
Ensimmäisellä kerralla `_valmistele` mittaa hahmon paistetusta verkosta (`pose.gd limb_points`, paidan ja housujen pinta
mukana): saappaan pohjan, kärjen ja kannan, nyrkin ja löysän käden pinnan, reiden ja lantion sivun sekä vatsan ääriviivan.
Sovitus kestää noin 0,17 s ja tallentuu välimuistiin vartalon muodon mukaan (`_valimuisti`), joten saman muotoiset hahmot
(rivin sotilaat) sovitetaan kerran. Ilman näyttöä (`--headless`) pintaa ei ole, ja käytössä ovat varavakiot.

Saappaan kanta on painotettu sääriluuhun ja kärki päkiän luuhun, joten kantapään paikka mitataan säären pisteistä nilkan
alapuolelta, ei jalkaterän luusta.

Marssissa `Walk_Formal` nostaa tukijalan pohjan keskitukivaiheessa pari senttiä maasta. Malli lasketaan vaiheittain saappaan
alimman kohdan verran (`_mars_korkeus`, 65 näytettä kierrokselta), jolloin pohja pysyy maassa. Korkeus otetaan puoli
ruutua edeltä, koska animaatio etenee vasta `paivita`-kutsun jälkeen (mitattu: pohjan alin kohta kierroksen aikana
-0,8…3,5 mm maasta, ilman ennakkoa -3,7…10 mm).

Ennakoitu liike (`nytkahda()`) on rintarangan ohitus (11° eteen ja takaisin 0,45 sekunnissa), ei animaatio: IK:lla
paikallaan pidetyt raajat ja koko vartalon animaatio yhdessä veivät säären kierron nivelrajalle.

`ch.lapimenot` (karkea kapselimalli, `lapimenot.gd`) on moduulin ohjaamalla hahmolla pois päältä: se työntäisi pintaan
sovitetut kädet irti reidestä. `vapauta()` palauttaa sen.

## Osasto

Rivi on pituusjärjestyksessä, pisin rivin oikealla sivustalla. Marssiin koko osasto lähtee samalla ruudulla ja samalla
askelpituudella (`askel`), joten askeleet ovat tahdissa ja välit säilyvät; pysähdys samoin. Jokainen pysähdys siirtää
hahmoa noin 7 cm vasemmalle (vasen jalka pysyy siinä, mihin se astui), mikä kumoutuu edestakaisella marssilla.

Muut kuin marssi kulkevat `sulkeis_osasto.gd`:n kautta. Se pitää kirjaa muodosta, suuntamiehen paikasta ja rintamasuunnasta
(`kehys`), antaa jokaiselle sotilaalle paikan (`paikka(i)`) ja työlistan (käännös, polku, käännös) ja ohjaa marssissa
askelpituutta ja suuntaa niin, että jokainen pysyy omalla radallaan. Täyskäännöksen jälkeen suuntamies on takana (`nurin`).

**Kamera** (`sulkeiset_game.gd` ja `vala_game.gd`, `_update_cam`): rajaus lasketaan joka ruudulla niin, että koko rivi ja
kersantti mahtuvat kuvaan, ja kamera liukuu siihen. Aiemmin etäisyys valittiin 0,4 m:n portaista ja kamera hyppi portaan
verran aina, kun rivi liikkui; nyt muutos ruudusta seuraavaan on enintään noin 2 cm (`tools/testit/sulkeiset.gd`, O5).

**Väärä käännös:** kun Pelkonen tai pelaaja kääntyy ensin väärään suuntaan, hän jää noin 13 cm sivuun, koska käännökset
tehdään eri kantapäillä. Korjauksen jälkeen hän siirtyy lyhyin askelin omalle paikalleen (`_paikalle`).

## Lipunkantaja

Valan lipunkantaja seisoo asennossa, ja moduuli ohjaa vain vasenta kättä (`kadet: "l"`). Oikea käsi pitää lipputankoa
voimaotteella (`ote.gd`: `Ote.solve`, `Ote.fit` ja `Ote.kasi`, `vala_game.gd _build_props`): kämmen tangon ulkosivua
vasten, sormet tangon etupuolen ympäri ja peukalo takaa. Otteen korkeus lasketaan käsivarren mitasta (`TANKO_ULOTTUMA`),
kyynärpää on kyljessä ja kyynärvarsi vaakasuorassa, jolloin ranne ei taivu sivulle eikä nivelrajoja tarvita. Opas ei
kuvaa lipun kantamista, joten asento on pelin oma.

## Aseen sovitus

Asennot lasketaan kerran vartalon muotoa kohden: kivääri viedään selän tai rinnan pintaan (väli 4 mm) ja hihna kulkee
kiinnikkeistä olkapään yli nyrkkiin. Marssissa ja levossa kivääri, hihna ja sitä pitävä käsi seuraavat rintakehän luuta.

## Testit

- `tools/testit/aja.sh --kiintea tscn tools/testit/sulkeisasennot.tscn [--vain=hoikka]`: kolme vartaloa (hoikka sotilas,
  pelaajan vartalo ja portin vartiomies), jokainen asento ja liike mitataan verkon pinnasta: kantojen väli, jalkaterien kulmat, polvet, pohjat maassa,
  nyrkin rako reiteen, rystysten suunta, peukalo, pään asento, lepoaskeleen mitta, käännöksen kantapää ja päkiä,
  lähtöaskel, tahti, tukijalan luisto, käsien ääriasennot ja pysähdys, sekä käden ja vartalon läpimenot pinnasta.
  Kuvat edestä, sivulta, takaa ja ylhäältä sekä lähikuvat jaloista ja nyrkistä. `SULKEIS_LOKI=1` tulostaa sovituksen
  mitat, `NIVEL_LOKI=1` nivelrajojen ylitykset (ei saa tulla yhtään). `--kiintea` (1/60 s ruudussa) pitää liikkeen
  mittaukset oikealla ruudulla myös kuormitetulla koneella.
- `tools/testit/aja.sh --kiintea tscn tools/testit/sulkeisliikkeet.tscn [--vain=hoikka] [--osat=tlspmja]`: eleet, lyhennetyt
  askeleet, tahtijuoksu ja aseotteet samoilla kolmella vartalolla: tervehdyksen käsi, rukousasennon katse, lakin ote,
  sivuaskel, marssin matka ja polku, juoksun tahti ja luisto, polvien suunta joka ruudulla ja kiväärin läpimenot.
- `tools/testit/aja.sh --kiintea tscn tools/testit/sulkeisosasto.tscn [--osa=opkjl]`: kahdeksan sotilaan osasto: ojennus, muodot
  paikalla, kaarto, juoksu ja muodot liikkeessä, poistuminen ja järjestyminen. Mitataan paikat (alle 60 mm), pienin väli ja
  tukijalan luisto.
- `tools/testit/aja.sh scene sulkeiset [--ohjelma=0..4]` ja `scene vala`: pelit läpi, rivi pysyy koossa ja palaa paikalleen. Valan kuvat
  `_lahi_tanko` ja `_lahi_tanko_sivu` näyttävät lipunkantajan otteen läheltä.
- `tools/testit/aja.sh --video scene sulkeiset --naiset`: video (noin minuutti), jossa Sinikka, Katja, Helena, Minttu, Titty Twisterin
  tanssija ja amatööri-illan esiintyjä tekevät sulkeisia omissa vaatteissaan (`tools/testit/naiset_sulkeiset.gd`). Alku- ja loppuruutu
  ovat lokissa riveillä VIDEO ALKU ja VIDEO LOPPU; kuvat vaiheista ajokansioon `kuva_ns_*.png`.
- `tools/testit/aja.sh scene varuskunta`: portin vartiomies on levossa ja ottaa asennon, kun tulija on 4,5 m:n sisällä
  (kuvat `_vartiomies*`).

## Puutteet

Ks. `docs/avoimet-viat.md` (sulkeisjärjestys). Suurin ero oppaaseen: marssin askel on 0,65 m eikä noin 0,8 m.

Lähde: Sulkeisjärjestysopas 2016 (SULKOPAS, © Pääesikunta 2015, ISBN 978-951-25-2727-4 PDF), luku 2 "Sulkeisjärjestys
jalan", `puolustusvoimat.fi/documents/1948673/2258487/PEVIESTOS_sulkeisjärjestysopas2016.pdf`. Oppaasta on käytetty vain
asentojen ja liikkeiden kuvauksia (mitat ja järjestys); tekstiä tai kuvia ei ole kopioitu peliin.
