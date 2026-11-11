; Image Studio NSIS hooks (tauri.conf.json bundle.windows.nsis.installerHooks).
;
; A previous install whose folder was deleted leaves its registry record behind. Tauri's template then stops at
; "제거할 수 없습니다" (the recorded uninstall.exe is missing) and offers the deleted folder as the install location.
; Such a record cannot be uninstalled by anyone, so the installer forgets it and installs to the default folder.
;
; The template includes this file before it defines PRODUCTNAME/UNINSTKEY, so the keys are spelled out here:
; productName "Image Studio", manufacturer "github" (from identifier io.github.jscop.imagestudio), currentUser install.
!define IMAGE_STUDIO_UNINSTKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Image Studio"
!define IMAGE_STUDIO_MANUPRODUCTKEY "Software\github\Image Studio"

Function ImageStudioForgetMissingInstall
  Push $0
  Push $1
  Push $2
  Push $3
  Push $4

  ReadRegStr $4 HKCU "${IMAGE_STUDIO_UNINSTKEY}" "UninstallString"
  StrCmp $4 "" done
  ; UninstallString is written quoted.
  StrCpy $0 $4 1
  ${If} $0 == '"'
    StrCpy $4 $4 "" 1
    StrCpy $4 $4 -1
  ${EndIf}
  IfFileExists "$4" done

  ReadRegStr $4 HKCU "${IMAGE_STUDIO_MANUPRODUCTKEY}" ""
  DeleteRegKey HKCU "${IMAGE_STUDIO_UNINSTKEY}"
  ; Only the recorded folder; "Installer Language" stays so the uninstaller does not ask for a language
  ; (a silent install never writes it again).
  DeleteRegValue HKCU "${IMAGE_STUDIO_MANUPRODUCTKEY}" ""
  ${If} $4 != ""
    ; Only shortcuts that open the missing install.
    !insertmacro IsShortcutTarget "$SMPROGRAMS\Image Studio.lnk" "$4\studio.exe"
    Pop $0
    ${IfThen} $0 = 1 ${|} Delete "$SMPROGRAMS\Image Studio.lnk" ${|}
    !insertmacro IsShortcutTarget "$DESKTOP\Image Studio.lnk" "$4\studio.exe"
    Pop $0
    ${IfThen} $0 = 1 ${|} Delete "$DESKTOP\Image Studio.lnk" ${|}
    ${If} $INSTDIR == $4
      StrCpy $INSTDIR "$LOCALAPPDATA\Image Studio"
      ; A silent install already ran SetOutPath into the missing folder; drop it only while it is empty.
      SetOutPath $TEMP
      RMDir "$4"
    ${EndIf}
  ${EndIf}

  done:
  Pop $4
  Pop $3
  Pop $2
  Pop $1
  Pop $0
FunctionEnd

; Interactive install: runs after .onInit, before the "이미 설치되어 있습니다" page reads the record.
!define MUI_CUSTOMFUNCTION_GUIINIT ImageStudioForgetMissingInstall

; Silent install (/S) has no GUI init; reset the folder before any file is written.
!macro NSIS_HOOK_PREINSTALL
  Call ImageStudioForgetMissingInstall
  SetOutPath $INSTDIR
!macroend
