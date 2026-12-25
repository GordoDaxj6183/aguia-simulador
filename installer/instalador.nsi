; Instalador do jogo Aguia - instala por usuario (nao pede administrador)
Unicode true
Target amd64-unicode
ManifestDPIAware true
!include "MUI2.nsh"
!include "x64.nsh"
!include "WinVer.nsh"
!include "FileFunc.nsh"
!define NOME "Águia"
!define ID "AguiaSimulador"
!define VERSAO "1.0.0"
!define CHAVE "Software\Microsoft\Windows\CurrentVersion\Uninstall\${ID}"
Name "${NOME}"
OutFile "..\dist\Aguia_Instalador.exe"
InstallDir "$LOCALAPPDATA\Programs\Aguia"
InstallDirRegKey HKCU "Software\${ID}" "Pasta"
RequestExecutionLevel user
SetCompressor /SOLID lzma
SetCompressorDictSize 64
BrandingText "Águia ${VERSAO}"
VIProductVersion "1.0.0.0"
VIAddVersionKey /LANG=1046 "ProductName" "Águia"
VIAddVersionKey /LANG=1046 "FileDescription" "Instalador do jogo Águia"
VIAddVersionKey /LANG=1046 "FileVersion" "${VERSAO}"
VIAddVersionKey /LANG=1046 "ProductVersion" "${VERSAO}"
VIAddVersionKey /LANG=1046 "LegalCopyright" ""
!define MUI_ICON "..\game\icon.ico"
!define MUI_UNICON "..\game\icon.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "lateral.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "lateral.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_BITMAP "topo.bmp"
!define MUI_HEADERIMAGE_RIGHT
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Instalar o jogo Águia"
!define MUI_WELCOMEPAGE_TEXT "Você vai voar por uma ilha inteira como uma águia-careca.$\r$\n$\r$\nA instalação leva menos de um minuto e não precisa de administrador.$\r$\n$\r$\nClique em Avançar para continuar."
!define MUI_FINISHPAGE_TITLE "Pronto para voar"
!define MUI_FINISHPAGE_TEXT "O jogo foi instalado e o atalho está na sua área de trabalho."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Aguia.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Abrir o jogo agora"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "O jogo precisa de Windows de 64 bits." /SD IDOK
    Abort
  ${EndIf}
  ${IfNot} ${AtLeastWin10}
    MessageBox MB_ICONEXCLAMATION|MB_YESNO "O jogo foi feito para Windows 10 ou 11. Continuar mesmo assim?" /SD IDYES IDYES +2
    Abort
  ${EndIf}
FunctionEnd

Section "Jogo (obrigatório)" S1
  SectionIn RO
  ; se o jogo estiver aberto, o arquivo fica travado: avisa em vez de falhar no meio
  retry:
  ClearErrors
  ${If} ${FileExists} "$INSTDIR\Aguia.exe"
    FileOpen $0 "$INSTDIR\Aguia.exe" a
    ${If} ${Errors}
      MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "O jogo está aberto. Feche-o e tente de novo." /SD IDCANCEL IDRETRY retry
      Abort
    ${EndIf}
    FileClose $0
  ${EndIf}
  SetOutPath "$INSTDIR"
  File "..\dist\win\Aguia.exe"
  File "..\dist\win\Aguia.pck"
  File "..\dist\win\LEIA-ME.txt"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateDirectory "$SMPROGRAMS\Águia"
  CreateShortCut "$SMPROGRAMS\Águia\Águia.lnk" "$INSTDIR\Aguia.exe" "" "$INSTDIR\Aguia.exe" 0
  CreateShortCut "$SMPROGRAMS\Águia\Águia (modo de compatibilidade).lnk" "$INSTDIR\Aguia.exe" "--rendering-method gl_compatibility" "$INSTDIR\Aguia.exe" 0
  CreateShortCut "$SMPROGRAMS\Águia\Desinstalar Águia.lnk" "$INSTDIR\Desinstalar.exe"
  WriteRegStr HKCU "Software\${ID}" "Pasta" "$INSTDIR"
  WriteRegStr HKCU "${CHAVE}" "DisplayName" "Águia"
  WriteRegStr HKCU "${CHAVE}" "DisplayVersion" "${VERSAO}"
  WriteRegStr HKCU "${CHAVE}" "DisplayIcon" "$INSTDIR\Aguia.exe"
  WriteRegStr HKCU "${CHAVE}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${CHAVE}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegStr HKCU "${CHAVE}" "QuietUninstallString" '"$INSTDIR\Desinstalar.exe" /S'
  WriteRegDWORD HKCU "${CHAVE}" "NoModify" 1
  WriteRegDWORD HKCU "${CHAVE}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKCU "${CHAVE}" "EstimatedSize" "$0"
SectionEnd

Section "Atalho na área de trabalho" S2
  CreateShortCut "$DESKTOP\Águia.lnk" "$INSTDIR\Aguia.exe" "" "$INSTDIR\Aguia.exe" 0
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${S1} "Os arquivos do jogo e os atalhos do menu Iniciar."
  !insertmacro MUI_DESCRIPTION_TEXT ${S2} "Cria o atalho Águia na área de trabalho."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Section "Uninstall"
  ; apaga so o que este instalador criou
  Delete "$INSTDIR\Aguia.exe"
  Delete "$INSTDIR\Aguia.pck"
  Delete "$INSTDIR\LEIA-ME.txt"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  Delete "$DESKTOP\Águia.lnk"
  Delete "$SMPROGRAMS\Águia\Águia.lnk"
  Delete "$SMPROGRAMS\Águia\Águia (modo de compatibilidade).lnk"
  Delete "$SMPROGRAMS\Águia\Desinstalar Águia.lnk"
  RMDir "$SMPROGRAMS\Águia"
  DeleteRegKey HKCU "${CHAVE}"
  DeleteRegKey HKCU "Software\${ID}"
  MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 "Apagar também o seu progresso salvo?" /SD IDNO IDNO fim
  Delete "$APPDATA\Aguia\save.json"
  Delete "$APPDATA\Aguia\config.json"
  fim:
SectionEnd
