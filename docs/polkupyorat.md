# Polkupyörät (`scripts/polkupyora.gd`)

Pysäköidyt polkupyörät ovat kaarevia verkkoja (`docs/muoto.md`) samoilla osilla kuin mopot: pinnapyörät, taivutetut putket,
lokasuojat ja ketjusuoja. Pyörillä ei ajeta; ne ovat pihojen ja pyörätelineiden kalusteita.

| Malli | Tuntomerkit |
|---|---|
| `miesten` | 28 tuumaa, suora yläputki |
| `naisten` | 28 tuumaa, matala kaareva runko |
| `jopo` | 24 tuumaa, paksu keskiputki, korkea tanko |

`Polkupyora.rakenna(parent, malli, väri, {"tuki": true, "kori": true})`: `tuki` laskee seisontatuen ja kallistaa pyörän sen varaan,
`kori` lisää rautalankakorin tangon eteen. Kaikissa on tavarateline, dynamovalo, soittokello ja heijastimet.

- **Missä:** Kajaanin pyörätelineet (`kajaani.gd`), Vaalan urheilutalon piha (`vaala.gd`) ja alkukohtauksen piha
  (`alkukohtaus.gd`, toinen pyörä nojaa seinään).
- **Testi:** `tools/testit/aja.sh tscn tools/testit/pyora_kuvat.tscn` kuvaa mallit joka suunnasta ja tarkistaa mitat.

Esikuvat: `docs/tekijanoikeudet.md`.
