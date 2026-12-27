# Kokeilee Windows-asennusohjelman (#526): asennus, käynnistys, päivitys vanhan päälle ja poisto. Ajetaan CI:ssä.
# Käyttö: tools/asennus/kokeile_windows.ps1 <asennus.exe>. Kieltäytyy, jos peli on jo asennettu (poisto veisi sen).
param([Parameter(Mandatory)][string]$Asennus)
$ErrorActionPreference = 'Stop'
$avain = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\NormipaivaVaala'
$valikko = Join-Path ([Environment]::GetFolderPath('Programs')) ('Normip' + [char]0xE4 + 'iv' + [char]0xE4 + ' Vaalassa')
$kansio = Join-Path $env:LOCALAPPDATA 'Programs\Normipaiva'
if ((Test-Path $avain) -or (Test-Path $kansio)) { throw 'Peli on jo asennettu: kokeilua ei ajeta.' }
function Assert-Tosi($ehto, $teksti) { if (-not $ehto) { throw "VIKA: $teksti" }; Write-Output "OK $teksti" }

$exe = (Resolve-Path $Asennus).Path
foreach ($kerta in 'asennus', 'päivitys') {
	$p = Start-Process $exe '/S' -Wait -PassThru
	Assert-Tosi ($p.ExitCode -eq 0 -and (Test-Path "$kansio\Normipaiva.exe")) $kerta
	Assert-Tosi ((Get-ChildItem $valikko -Filter *.lnk).Count -eq 3) "$kerta`: Käynnistä-valikon kuvakkeet"
	$loki = Join-Path $env:TEMP 'normipaiva_loki.txt'
	$p = Start-Process "$kansio\Normipaiva.exe" "--headless --quit-after 60 --log-file `"$loki`"" -PassThru
	if (-not $p.WaitForExit(180000)) { $p.Kill(); throw 'VIKA: peli ei sulkeutunut' }
	$t = Get-Content $loki -Raw
	Assert-Tosi (($t -match 'Godot Engine') -and ($t -notmatch "SCRIPT ERROR|Parse Error|Couldn't load project data")) "$kerta`: peli käynnistyy"
}
# _?= pitää poisto-ohjelman paikallaan, jotta -Wait odottaa sen loppuun; siksi Poista.exe jää itse poistettavaksi.
Start-Process "$kansio\Poista.exe" "/S _?=$kansio" -Wait
Assert-Tosi (-not (Test-Path "$kansio\Normipaiva.exe") -and -not (Test-Path $avain) -and -not (Test-Path $valikko)) 'poisto'
Remove-Item $kansio -Recurse -Force
