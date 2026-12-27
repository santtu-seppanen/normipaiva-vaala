#!/usr/bin/env python3
"""Pelin versio pakettiin ja julkaisuun (#527, docs/kehitys.md Versiot ja julkaisu). Ajetaan CI:ssä ennen vientiä.

Kirjoittaa project.godotiin version (application/config/version, josta Godot ottaa myös Windowsin ja Macin tiedostotiedot) ja
osion [normipaiva] (kanava, aika, päiväys, commit: scripts/paivitys.gd), sekä julkaisun versio.jsonin, jonka peli hakee.

Kanavat: ilman --numeroa Latest (jokainen mainin push, numero = päiväys), --numero 1.1 = Stable.
Versioiden järjestys on commitin aika, joten kanavia voi verrata keskenään, eikä saman commitin uusi ajo ole uusi versio.

Käyttö: tools/asennus/versio.py --aika "$(git show -s --format=%ct)" --commit "$(git rev-parse HEAD)"
          [--numero 1.1] [--muutokset TEKSTI] [--edellinen v1.0] [--projekti project.godot] [--json versio.json]
"""
import argparse
import datetime
import json
import re
import sys
import zoneinfo

JULKAISUT = "https://github.com/santtu-seppanen/normipaiva-vaala/releases/download/"
# Samat asennusohjelmat kuin scripts/kokeilu.gd PAKETIT.
PAKETIT = {"windows": "Normipaiva-Windows-asennus.exe", "macos": "Normipaiva-Mac.dmg", "linuxbsd": "Normipaiva-Linux.AppImage"}
MUUTOKSET_MAX = 300


def osat(numero):
    return [int(o) for o in numero.lstrip("v").split(".")]


def lyhyt(teksti):
    """Yksi kappale: rivinvaihdot ja ohjausmerkit pois, pituus rajattu."""
    t = " ".join(re.sub(r"[\x00-\x1f\x7f]", " ", teksti).split())
    return t if len(t) <= MUUTOKSET_MAX else t[: MUUTOKSET_MAX - 1].rstrip() + "…"


def tiedot(aika, commit, numero="", muutokset="", edellinen=""):
    if not re.fullmatch(r"[0-9a-f]{7,40}", commit):
        raise ValueError(f"commit ei kelpaa: {commit!r}")
    pvm = datetime.datetime.fromtimestamp(aika, zoneinfo.ZoneInfo("Europe/Helsinki")).date()
    kanava = "stable" if numero else "latest"
    if numero:
        # Windowsin tiedostotieto: enintään neljä osaa, jokainen alle 65536.
        if not re.fullmatch(r"\d{1,4}(\.\d{1,4}){1,2}", numero):
            raise ValueError(f"versionumeron muoto on 1.1 tai 1.1.2, ei {numero!r}")
        if edellinen and osat(numero) <= osat(edellinen):
            raise ValueError(f"versio {numero} ei ole uudempi kuin julkaistu {edellinen}")
    tagi = f"v{numero}" if numero else "latest"
    return {
        "kanava": kanava,
        "numero": numero or f"{pvm.year}.{pvm.month}.{pvm.day}",
        "aika": aika,
        "paivays": pvm.isoformat(),
        "commit": commit[:7],
        "muutokset": lyhyt(muutokset),
        "paketit": {k: JULKAISUT + tagi + "/" + t for k, t in PAKETIT.items()},
    }


def projektiin(teksti, v):
    """project.godot, jossa on versio. Vanha versio korvataan."""
    teksti = re.sub(r'^config/version=.*\n', "", teksti, flags=re.M)
    teksti = re.sub(r"\n*^\[normipaiva\]\n(?:(?!\[).*\n?)*", "\n", teksti, flags=re.M)
    uusi, n = re.subn(r'^(config/name=.*\n)', lambda m: m[1] + f'config/version="{v["numero"]}"\n', teksti, count=1, flags=re.M)
    if n != 1:
        raise ValueError("project.godot: config/name puuttuu")
    return uusi.rstrip("\n") + (
        f'\n\n[normipaiva]\n\nversio/kanava="{v["kanava"]}"\nversio/aika={v["aika"]}\n'
        f'versio/paivays="{v["paivays"]}"\nversio/commit="{v["commit"]}"\n')


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--aika", type=int, required=True)
    p.add_argument("--commit", required=True)
    p.add_argument("--numero", default="")
    p.add_argument("--muutokset", default="")
    p.add_argument("--edellinen", default="", help="uusin julkaistu Stable-tagi: numeron pitää kasvaa")
    p.add_argument("--projekti", default="project.godot")
    p.add_argument("--json", default="")
    a = p.parse_args()
    try:
        v = tiedot(a.aika, a.commit, a.numero.strip(), a.muutokset, a.edellinen)
        with open(a.projekti, encoding="utf-8") as f:
            teksti = projektiin(f.read(), v)
    except ValueError as e:
        sys.exit(f"versio.py: {e}")
    with open(a.projekti, "w", encoding="utf-8", newline="\n") as f:
        f.write(teksti)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(v, f, ensure_ascii=False, indent=1)
            f.write("\n")
    print(f"Versio {v['numero']} ({v['kanava']}, {v['paivays']}, {v['commit']})")


if __name__ == "__main__":
    main()
