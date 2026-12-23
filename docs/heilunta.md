# Pitkän tukan heilunta

MPFB-hahmojen pitkä tukka, poninhäntä ja letti heiluvat liikkeessä (`scripts/heilunta.gd`, `Character.heilunta`). Hiusmallin
pituudet on sidottu selkärankaan ja vain tyvi päähän, joten ilman heiluntaa tukka seurasi selkää kuin liimattuna.

Heiluu: irtotukka (`long01`: hevari, glamour, pommi, permis, suora, laine, olkapaa, polkka), poninhäntä (`ponytail01`) ja
letti, myös hatun alta näkyvä osa, sekä miesten pitkä tukka ilman kampausta. Ei heilu: nuttura, mummon permanentti, lyhyet
mallit (`bob02`, `short0x`) ja vanha hahmomalli (sillä on oma jousensa, `Character._update_hair_sway`).

## Heiluri

Tukassa on kaksi solmua: heiluvan osan puoliväli ja latva (92 %). Heiluva osa alkaa irtotukassa korvien tasolta
(`TYVI` 12 cm päälaesta) ja hännässä solmusta. Solmun paikka lasketaan samoista luista ja painoista, joihin tukka on sillä
korkeudella sidottu (`kampaus.gd _heilu`, verkon meta `heilu`), ja kumpaakin ajaa

- solmun oman paikan kiihtyvyys (askel, hyppy, pysähdys, kääntyminen),
- painovoima, kun selkä kallistuu lepoasennosta (selkä taakse: tukka irtoaa selästä ja roikkuu), ja
- ilmanvastus (`VASTUS`): juostessa tukka jää taakse. Ilma myös vaimentaa nopeaa heilahdusta (`VAIMENNUS`).

Latvan jousi seuraa puoliväliä, joten liike kulkee tukkaa pitkin alas. Irtotukalla on lisäksi kiertojousi: pyörähdyksessä
tukka jää jälkeen ja leviää.

| Arvo | Merkitys |
| --- | --- |
| `IRTO`, `HANTA` | taajuus puolivälissä ja latvassa (Hz, 40 cm:n pituudella), vaimennussuhde ja suurin siirto osuutena pituudesta (pehmeä raja) |
| pituus | pitkä tukka heiluu hitaammin (√(0,4 / pituus)) ja laajemmin; irtotukka, jonka heiluva osa on alle 42 cm (`LYHYT`), heiluu pituuteensa nähden vähemmän |
| `jaykka` (`Kampaus.TYYLIT`) | taajuuskerroin: kiharat ja lakattu tukka heiluvat nopeammin ja vähemmän |
| `voima` | 0..1: pyyttoni hartioilla 0,35 ja kuristuksessa 0 (`pyyttoni.gd`), muuten 1 |

## Rajat

- Tukka ei mene selän läpi: solmut pysähtyvät selkään (`ETUUN`), ja varjostin poistaa irtotukan siirrosta vartaloon päin
  osoittavan osan ja ohjaa tukkaa hieman ulospäin, jotta se kulkee hartioiden yli.
- Istuessa (kontaktilaatikot) tukka ei siirry selkänojan sisään.
- Makuulla ja pää alaspäin tukka on alustaa vasten: heilunta häivytetään, kun selkä on yli n. 40–70 astetta kallellaan.
- Hius ei veny eikä painu kasaan: solmut liikkuvat vain poikki hiuksen, ja varjostin nostaa latvaa sivusiirron verran
  (kaaren mukaan). Askeleen pudotessa löystyvä tukka irtoaa hieman selästä (`HYPPY`).
- Laskenta on päällä vain lähellä kameraa (LOD-väli 1) ja nollautuu teleportissa, kuten hyllyntä. Yksi tukka vie n. 16 µs
  ruudussa (Mac, 60 ruutua/s; testin rivi `kesto`).

## Varjostin ja verkko

`mpfb_hair.gdshader heilahdus` siirtää pistettä lepopaikan (CUSTOM0) mukaan, ja CUSTOM1.r kertoo, heiluuko piste
(poninhännässä ja letissä vain häntä). CUSTOM1 on tavuina, koska hattujen verkkokopio (`Looks._tuck_hair`) säilyttää vain
CUSTOM0:n muodon. Sama kaava on GDScriptinä (`heilunta.gd siirto`), jotta testi voi mitata tukan paikan: jos muutat toista,
muuta molemmat.

## Testi

`aja.sh tscn tools/testit/tukan_heilunta.tscn`: jokainen heiluva tyyli ja miehen tukka seisten, kävellen, hölkäten, juosten,
pyörähtäessä, pysähtyessä ja selkä taakse taivutettuna. Tarkistaa latvan liikkeen, asettumisen, venymän, läpimenon ihoon
(levossa ulkona olevat hiukset), ruutunopeuden vaikutuksen ja hatun alle jäävät painot. Kuvissa vasemmalla liimattu ja
oikealla heiluva tukka samassa hetkessä. `TH_TYYLIT=hevari,ponnari` rajaa tyylit; `--video` tekee vertailuvideon.
