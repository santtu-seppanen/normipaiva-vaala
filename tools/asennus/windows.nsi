; Windows-asennusohjelma (#526). Käännös CI:ssä (release.yml): makensis -INPUTCHARSET UTF8 -DLAHDE=<kansio> -DULOS=<exe> -DVERSIO=<numero>
; tools/asennus/windows.nsi
; Asennus käyttäjän omaan kansioon ilman järjestelmänvalvojaa. Tallennukset ovat kansiossa %APPDATA%\Godot\app_userdata\Normipäivä:
; päivitys vanhan päälle ja poisto eivät koske niihin.
; Lähde ja ulos absoluuttisina polkuina: makensis siirtyy skriptin kansioon (kuvake.ico).
Unicode true
!include "MUI2.nsh"

!define NIMI "Normipäivä Vaalassa"
!define AVAIN "Software\Microsoft\Windows\CurrentVersion\Uninstall\NormipaivaVaala"

Name "${NIMI}"
OutFile "${ULOS}"
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\Normipaiva"
InstallDirRegKey HKCU "${AVAIN}" "InstallLocation"
SetCompressor /SOLID lzma
BrandingText "${NIMI}"

!define MUI_ICON "kuvake.ico"
!define MUI_UNICON "kuvake.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\Normipaiva.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Käynnistä Normipäivä"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Finnish"

Section
	SetOutPath "$INSTDIR"
	File "${LAHDE}\Normipaiva.exe"
	File "kuvake.ico"
	File "${LAHDE}\Normipaiva (yhteensopiva).bat"
	WriteUninstaller "$INSTDIR\Poista.exe"
	CreateDirectory "$SMPROGRAMS\${NIMI}"
	CreateShortcut "$SMPROGRAMS\${NIMI}\${NIMI}.lnk" "$INSTDIR\Normipaiva.exe" "" "$INSTDIR\kuvake.ico"
	; Varakäynnistin koneille, joilla Vulkan tai D3D12 kaatuu.
	CreateShortcut "$SMPROGRAMS\${NIMI}\${NIMI} (yhteensopiva).lnk" "$INSTDIR\Normipaiva.exe" "--rendering-method gl_compatibility" "$INSTDIR\kuvake.ico"
	CreateShortcut "$SMPROGRAMS\${NIMI}\Poista ${NIMI}.lnk" "$INSTDIR\Poista.exe"
	WriteRegStr HKCU "${AVAIN}" "DisplayName" "${NIMI}"
	WriteRegStr HKCU "${AVAIN}" "DisplayVersion" "${VERSIO}"
	WriteRegStr HKCU "${AVAIN}" "DisplayIcon" "$INSTDIR\kuvake.ico"
	WriteRegStr HKCU "${AVAIN}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKCU "${AVAIN}" "UninstallString" '"$INSTDIR\Poista.exe"'
	WriteRegStr HKCU "${AVAIN}" "QuietUninstallString" '"$INSTDIR\Poista.exe" /S'
	WriteRegDWORD HKCU "${AVAIN}" "NoModify" 1
	WriteRegDWORD HKCU "${AVAIN}" "NoRepair" 1
	SectionGetSize 0 $0
	WriteRegDWORD HKCU "${AVAIN}" "EstimatedSize" $0
SectionEnd

Section "Uninstall"
	; Vain omat tiedostot: kansiossa voi olla pelaajan omia.
	Delete "$INSTDIR\Normipaiva.exe"
	Delete "$INSTDIR\Normipaiva (yhteensopiva).bat"
	Delete "$INSTDIR\Poista.exe"
	Delete "$INSTDIR\kuvake.ico"
	RMDir "$INSTDIR"
	Delete "$SMPROGRAMS\${NIMI}\${NIMI}.lnk"
	Delete "$SMPROGRAMS\${NIMI}\${NIMI} (yhteensopiva).lnk"
	Delete "$SMPROGRAMS\${NIMI}\Poista ${NIMI}.lnk"
	RMDir "$SMPROGRAMS\${NIMI}"
	DeleteRegKey HKCU "${AVAIN}"
SectionEnd
