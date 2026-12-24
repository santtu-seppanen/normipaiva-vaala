# Soutuvene ja virveli (`scripts/soutuvene.gd`, `scripts/vapa.gd`)

Puinen soutuvene on limisaumalaudoista: kuusi lautaa kylkeä kohden, köli ja keulavannas, kaaret, parraslistat, tuhdot, pohjalaudat,
peräpeili ja hankaimet airoineen. Puun syyt piirtää `shaders/lauta.gdshader`. Sama vene on kalastuksessa (`fish_game.gd`), muikunverkoilla
(`muikku_game.gd`), Vaalan satamassa (`vaala.gd`) ja mökin rannassa (`mokki.gd`).

- **Vesiraja:** vene kelluu, kun origo on `KELLUU` metriä pinnan yläpuolella. Pohjalaudat jäävät silloin pinnan yläpuolelle, eikä
  järven pinta näy veneen sisällä.
- **Airot:** `airot(airot, vaihe, vedossa)` liikuttaa airoja. Lapa on vedessä vain vedon ajan (noin 10 cm pinnan alla) ja palautuu ilmassa.
  `airot_sisalla` jättää airot veneen pohjalle.
- **Soutaja:** `istu(hahmo, nojaa)` asettaa lantion tuhdolle ja jalat pohjalaudoille, `tartu(hahmo, airot)` kädet kahvoille sylinteriotteella
  (`docs/ote.md`). Jalkojen paikka on haettu laskemalla niin, että polvet jäävät käsien alle: jos kyynärvarsi osuu polveen,
  `lapimenot.gd` siirtää käden irti airosta.
- **Virveli:** korkkikahva, avokela ja vapalenkit. Oikea käsi on kelan yläpuolella ja vasen tyvessä. Kalastaessa airojen lavat ovat takana,
  jotta kahvat eivät ole vavan tiellä.
- **Testi:** `tools/testit/aja.sh tscn tools/testit/vene_kuvat.tscn [--osa=vene|soutu|mitta]`: vene joka suunnasta, soutaja vedon vaiheissa
  ja luvut koko vedosta (läpimenot, ranteiden rako otteeseen, lavan syvyys). `--osa=mitta` toimii ilman ikkunaa.

Esikuvat: `docs/tekijanoikeudet.md`.
