# Kajaanin työn jatko (VÄLIAIKAINEN)

**Tämä kansio ja haara `kajaani-jatko-valiaikainen` ovat väliaikaisia työtiedostoja.** Niitä ei viedä mainiin eikä
kopioida pelin tiedostoihin. Kun työ on tehty, poista haara (`git push origin --delete kajaani-jatko-valiaikainen`).
Varsinainen työ tehdään omaan haaraan mainin päälle.

## Sisältö

- `havainnot/havainnot_{historia,katu,talot,maamerkit}.md`: Wikimedia Commonsin 574 Kajaani-kuvan analyysi kohde
  kerrallaan (väri, materiaali, kerrokset, katto, kyltit, 90-luvun tila, varmuus) sekä osiot "Puuttuu pelistä" ja
  "Ristiriidat". Suurin osa on jo toteutettu (PR #6); ks. alla mitä jäi.
- `havainnot/lista_*.txt`: mitkä kuvat kuuluivat mihinkin ryhmään (polku, Commons-nimi, luokat).
- `havainnot/commons_index.json`: kaikki löydetyt Commons-tiedostot luokkineen.
- `tyokalut/`: Commons-haku (`commons_crawl.py`), lataus (`commons_dl.py`: your.org-peili tai 1280 px esikatselu),
  koostekuva (`montage.py`), laserkaton luokittelun vianetsintä (`laserdbg.py`, `lasercheck.py`).
  Kuvia ei ole tässä (263 MB): lataa uudelleen, `python3 -I tyokalut/commons_dl.py <kansio>` (tarvitsee index.json:n
  crawlerista). Havaintotiedostojen `<kuvakansio>/` viittaa ladattuihin 1280 px kuviin.

## Tila (main, PR #6)

Tehty: laserkorkeudet ja -katot, "kuva ennen laseria", laserpuut, kattovärit, puretut talot (leipomo, Kauppakatu 30,
Suutari), raatihuone, ortodoksinen kirkko, linna ja Linnansilta, asema, ~25 julkisivua, kirkon 1998 värit, Brahe,
Leino, Sparren kivi, Valjuksen kortteli jaettuna.

## Kesken (tarkista ensin)

Agentit pysäytettiin ennen viimeistä tarkistusta: kuvaa ja vertaa esikuviin raatihuone (sivu, tausta, torni),
ortodoksinen kirkko (torni, kylki), linnan sisäpiha ja kulku saarelle, asema, uudet julkisivut. Aja `--scene=kajaani`
(linnan retki) ja `--scene=kajaani_juna`. Epäselvää: Säästömarketin ja matkustajakodin paikat, Bio Rex / 580159369,
Kauppakadun puiden poisto, aseman ja raatihuoneen 90-luvun väri.

## Tekemättä (järjestyksessä)

1. Padot (Ämmäkoski, Koivukoski) luukkukoppeineen, tervakanava ja sulku, Ämmäkosken voimala.
2. Suojatiet, liikennemerkit ja -valot (Anttilan kulma).
3. Kainuun Sanomien kattokirjaimet (Kauppakatu 34).
4. Teatteritalo (tarkista ensin, mikä OSM-talo; 571430612) ja kaupungintalon kyltti.
5. Katukalusteet: kioskit, A-telineet, mainospylväät, parturitolpat, pyöreät ulokekyltit.
6. Leinon ja Brahen asennot (käsi leualla / lanteella; `pose.gd`).

## Työtapa

- Lue CLAUDE.md (kuva ennen laseria, 90-luku), `docs/pelin-sisalto.md` Kajaani ja `tools/kartta/LUEMINUT.md`.
- Enintään 2–3 agenttia, kullakin oma tiedostoalue. Renderöinnit jonossa:
  `GODOT=<kääre, joka ajaa xvfb-run -a -s "-screen 0 1280x720x24" godot "$@"> tools/testit/godot_jono.sh --path .
  --resolution 1280x720 res://tools/testit/kajaani_kuvat.tscn -- <kansio> --vain=<kuvat>` (jono ottaa vain Godotin
  argumentit). Kustakin kohteesta korkeintaan 2 kuvakierrosta; uudet ideat listaksi.
- Leivonnan aineistot (laser 2020/2016/2011, korkeusmalli, OSM) haetaan uudelleen LUEMINUT.md:n ohjeilla.
