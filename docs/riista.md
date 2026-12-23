# Riistaeläimet (`scripts/riista.gd`)

Metsästyksen (`hunt_game.gd`) eläimet: metsäjänis kesäturkissa, riekkokukko, metsokukko, sepelkyyhky ja hirvisonni. Vartalo, kaula ja pää ovat
yksi kaareva pinta (`docs/muoto.md`), värit ovat pistevärejä, ja karvan ja höyhenet piirtää `shaders/elain.gdshader`. Eläimet ovat oikean
kokoisia; peli suurentaa ne kertoimella `HuntGame.SIZE`, jotta ne erottaa tähtäimestä.

- `Riista.luo(laji)` tekee eläimen. Se katsoo +Z:aan, ja origo on jalkojen alla (kyyhkyllä vartalon keskellä).
- `Riista.liiku(eläin, laji, tila, t, lento)` liikuttaa osia: jäniksen loikka pitää alimman käpälän maassa, hirvi kävelee nelitahtisesti ja
  ravaa paetessa, linnut taittavat siivet kyljille ja levittävät ne lentoon, metsolla on soidinpyrstö.
- Esan yövahti (`yovahti_game.gd`) käyttää samaa jänistä ja hirveä. Silmien kiilto tulee paikoista `Riista.JANIS_SILMA` ja `HIRVI_SILMA`.
- `Riista.PUOLI` on eläimen puolileveys: kaadettu eläin makaa kyljellään sen verran maanpinnan yläpuolella.
- **Testi:** `tools/testit/aja.sh tscn tools/testit/riista_kuvat.tscn` kuvaa jokaisen lajin ja tilan neljästä suunnasta ja tarkistaa, ettei
  mikään osa mene maahan. Lisäksi jokainen laji kuvataan kaukaa pelin MSAA:lla ilman hehkua ja sen kanssa: ero paljastaa NaN-pikselin, joka
  hehkuisi pelissä valkoisena pallona (nopea ajo `--vain=hehku`). Pelissä `--scene=mokkielukat` (rivi aukealla), `mokkielukat2` (hirvi läheltä) ja `mokkijahti`.

Esikuvat: `docs/tekijanoikeudet.md`. Vanha hirvimalli `assets/animals/Stag.glb` on jäänyt käyttämättä.
