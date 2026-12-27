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
# Tallennus ja asetukset, joiden pitää säilyä päivityksessä (#527).
$data = Join-Path $env:APPDATA ('Godot\app_userdata\Normip' + [char]0xE4 + 'iv' + [char]0xE4)
New-Item -ItemType Directory -Force $data | Out-Null
$tallennus = "[peli]`npaiva=7`nrahat=123`n"
$asetukset = "[settings]`nfov=91.0`nquality=1`nquality_levels=4`n"
foreach ($kerta in 'asennus', 'päivitys') {
	if ($kerta -eq 'päivitys') {
		[IO.File]::WriteAllText("$data\normipaiva.cfg", $tallennus)
		[IO.File]::WriteAllText("$data\settings.cfg", $asetukset)
	}
	$p = Start-Process $exe '/S' -Wait -PassThru
	Assert-Tosi ($p.ExitCode -eq 0 -and (Test-Path "$kansio\Normipaiva.exe")) $kerta
	Assert-Tosi ((Get-ChildItem $valikko -Filter *.lnk).Count -eq 3) "$kerta`: Käynnistä-valikon kuvakkeet"
	$loki = Join-Path $env:TEMP 'normipaiva_loki.txt'
	$p = Start-Process "$kansio\Normipaiva.exe" "--headless --quit-after 60 --log-file `"$loki`" -- --ei-taustarakennusta" -PassThru
	if (-not $p.WaitForExit(180000)) { $p.Kill(); throw 'VIKA: peli ei sulkeutunut' }
	$t = Get-Content $loki -Raw
	Assert-Tosi (($t -match 'Godot Engine') -and ($t -notmatch "SCRIPT ERROR|Parse Error|Couldn't load project data")) "$kerta`: peli käynnistyy"
	Assert-Tosi ($t -match 'VERSIO ') "$kerta`: peli tietää versionsa"
	$v = (Get-Item "$kansio\Normipaiva.exe").VersionInfo.FileVersion
	$n = (Get-ItemProperty $avain).DisplayVersion
	Assert-Tosi ($n -and "$v".StartsWith($n)) "$kerta`: tiedoston versio $v, asennettu versio $n"
}
Assert-Tosi ([IO.File]::ReadAllText("$data\normipaiva.cfg") -eq $tallennus) 'päivitys: tallennus säilyy'
Assert-Tosi ([IO.File]::ReadAllText("$data\settings.cfg") -match 'fov=91') 'päivitys: asetukset säilyvät'
# _?= pitää poisto-ohjelman paikallaan, jotta -Wait odottaa sen loppuun; siksi Poista.exe jää itse poistettavaksi.
Start-Process "$kansio\Poista.exe" "/S _?=$kansio" -Wait
Assert-Tosi (-not (Test-Path "$kansio\Normipaiva.exe") -and -not (Test-Path $avain) -and -not (Test-Path $valikko)) 'poisto'
Remove-Item $kansio -Recurse -Force
