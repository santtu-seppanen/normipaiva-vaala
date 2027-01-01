#!/usr/bin/env bash
# Latest-julkaisu ilman Macia (V-954): GitHubilla on ajoittain pulaa Mac-koneista, ja mac-vaihe peruuntuu alkamatta. Silloin
# Windows ja Linux julkaistaan, ja Macille jää edellinen paketti. Jos Mac-vaihe ehti alkaa ja epäonnistui, vika voi olla pelissä:
# ei julkaista. Käyttö (release.yml julkaise): GH_REPO=… GITHUB_RUN_ID=… NUMERO=… tools/asennus/ilman_macia.sh <ulos>
# Kansiosta poistetaan kokeilematon Mac-zip, ja versio.json kertoo Macille sen version, jonka se voi ladata (scripts/paivitys.gd).
set -euo pipefail
ulos="$1"
vaihe=$(gh api "repos/$GH_REPO/actions/runs/$GITHUB_RUN_ID/jobs?per_page=100" --jq '.jobs[] | select(.name == "mac") | "\(.conclusion) \(.steps | length)"')
case "$vaihe" in
  "cancelled 0" | "failure 0") ;;
  *) echo "::error::Mac-vaihe alkoi mutta ei mennyt läpi ($vaihe): ei julkaista."; exit 1 ;;
esac
if [ -n "${NUMERO:-}" ]; then
  echo "::error::Mac-konetta ei saatu. Numeroitu versio julkaistaan vain kaikille alustoille: aja epäonnistuneet vaiheet uudelleen."
  exit 1
fi
vanha=$(curl -fsSL --retry 3 "https://github.com/$GH_REPO/releases/download/latest/versio.json")
uusi=$(jq --argjson vanha "$vanha" '
  ($vanha | .alustat.macos // {numero, aika, paivays, commit, muutokset, paketit: {macos: .paketit.macos}}) as $mac
  | del(.paketit.macos) | .alustat.macos = $mac' "$ulos/versio.json")
printf '%s\n' "$uusi" > "$ulos/versio.json"
rm "$ulos/Normipaiva-Mac.zip"
echo "::warning::Mac-konetta ei saatu: julkaistaan Windows ja Linux, Macille jää versio $(jq -r '.alustat.macos | .paivays + " (" + .commit + ")"' "$ulos/versio.json")."
