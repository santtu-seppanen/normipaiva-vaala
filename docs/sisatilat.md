# Sisätilat: pinnat, kalusteet ja taso

Sisätilojen tavoitetaso on Vaalan kämpät (`scripts/kamppa_interior.gd`): pinnoilla on materiaali (kuvio, syy, sauma, kuluma), huonekaluilla
oikea muoto, seinissä ikkunat, ovet ja listat, eikä mikään ole pelkkä yksivärinen laatikko.

## Kirjastot

| Tiedosto | Sisältö |
|---|---|
| `scripts/kalusteet.gd` (`K`) | Materiaalit (puu, kangas, tapetti ja seinä, lattia, emali, kromi, lasi, hehku) ja kodin kalusteet |
| `scripts/sisustus.gd` (`S`) | Julkisten tilojen kuori (huone, seinä aukkoineen, listat), ikkunat, ovet, verhot, myymälän, aseman ja viraston kalusteet |
| `scripts/myymala.gd` (`Myymala`) | Kaupan kalusteet: hyllygondolit, kylmähylly, pakasteallas, hedelmähylly ja vaaka, kassatiski, telineet, kärryt, korit, tupakkakaappi, lehtihylly, pullonpalautus, Veikkaus-piste |
| `scripts/tavarat.gd` (`Tavarat`) | Hyllytavarat: tuotteet (purkit, paketit, pussit, pullot, rullat) MultiMeshinä ja etiketit varjostimella (`shaders/tuote.gdshader`), satoja pakkauksia muutamalla piirtokutsulla |
| `scripts/ravintola.gd` (`Ravintola`) | Baarien ja ravintoloiden kalusteet: tiski, jakkarat, hanat, pullo- ja kylmähylly, pöydät ja pöytätavarat, tuolit, seinäpenkki, lava, kaiuttimet, mikrofoni, valokisko, peilipallo, liitutaulu, tikkataulu, taulut, neonkyltti |
| `scripts/soittimet.gd` (`Soittimet`) | Sähkökitara, basso ja vahvistin |

Sopimus: kalusteen juuri on lattian tasolla ja keskellä, paikallinen +Z on etupuoli. Seinäesineen takapinta on z = 0.
`S.aseta(huone, kaluste, paikka, etu)` kääntää etupuolen suuntaan `etu`.

- **Lattiat** `K.lattia(laji, v1, v2, koko)`: 0 linoleum, 1 parketti, 2 maalatut laudat, 3 raakalaudat, 4 laatta (kaksi sävyä), 5 terrazzo,
  6 lakattu lankku, 7 kokolattiamatto.
- **Seinät** `K.tapetti(pohja, kuvio, kuvio2, laji, koko, likaa, paneeli_y, paneeli)`: 0 ympyrä- ja 1 kukkatapetti, 2 laudat, 3 maali, 4 kuviolaatat,
  5 tiili, 6 puupaneeli, 7 kaakeli. Alaosan paneeli `paneeli_y` asti, `paneeli_laji` 0 maalattu tai 1 lakattu puu.
- **Kuori** `S.huone(solmu, puolikkaat, korkeus, lattia, seinä, aukot)`: aukot sivuittain `[alku, loppu, alareuna, yläreuna]`. Lattiasta alkavaan
  aukkoon ei tule törmäystä eikä jalkalistaa, joten kulkuaukko on siinä, missä ovi on.
- **Valaisimet seinillä.** Katto puuttuu yläkameran takia, joten kattovalaisin roikkuisi tyhjän päällä.
- **Paljon pieniä esineitä** (pakkaukset, laput, esitteet) kootaan `S.Era`:lla yhteen verkkoon.
- **`S.yhdista(huone)`** rakentamisen lopuksi, ennen hahmoja: saman materiaalin perusmuodot yhdeksi verkoksi. Osa, joka liikkuu tai piilotetaan,
  merkitään `set_meta("liikkuu", true)`.
- **Ikkunoiden taivas ja kellot** seuraavat pelin kelloa: `S.paivita_taivas(ikkunat, S.kello_min(self))` huoneeseen tultaessa.

## Tehdyt ja tekemättömät

| Tila | Taso |
|---|---|
| Kämpät (Kiertotie, Gasthaus, asema, Kajaani), mökki | valmis (mallitaso) |
| Apteekki, rautatieaseman odotussali, K-Market | valmis |
| Siitarin sali, hotellin aula ja huone 12 | valmis |
| Kasarmin tupa 104 ja käytävä, urheilutalon nuorisodisko | valmis |
| Pitkä-Taneli, Domino, Marilyn, Kympin paikka, Titty Twister | valmis |
| Kirjasto, taidemuseo, hotelli Valjus, linja-autoasema, elokuvateatterit, bändikämppä | tekemättä |

## Kuvat

`tools/testit/sisatilat_kuvat.tscn` kuvaa jokaisen sisätilan samoista kulmista: yleiskuva ylhäältä, pelikameran kuva ja kolme kuvaa silmän
korkeudelta. `--vain=apteekki,asema` rajaa paikat ja `--lahi` lisää lähikuvat: kamerat ovat testin taulukossa `LAHIKUVAT` (huoneen
omissa mitoissa), ja ilman taulukkoa kuvataan jokainen toimintopiste. Rivi `KULKU` kertoo, moneenko toimintopisteeseen kävelijä
pääsee sisääntulopaikasta; tukossa oleva piste on vika. Rivi `SISATILA` antaa rakennuksen keston ja meshien määrän, ja `--erittely`
kertoo, missä huoneen osissa meshit ovat.
