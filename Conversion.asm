;==============================================================================
;
; DataConversion x86
;
; http://github.com/mrfearless
;
; This software is provided 'as-is', without any express or implied warranty. 
; In no event will the author be held liable for any damages arising from the 
; use of this software.
;
;==============================================================================

.686
.MMX
.XMM
.model flat,stdcall
option casemap:none
include \masm32\macros\macros.asm

;DEBUG32 EQU 1

IFDEF DEBUG32
    PRESERVEXMMREGS equ 1
    includelib M:\Masm32\lib\Debug32.lib
    DBG32LIB equ 1
    DEBUGEXE textequ <'M:\Masm32\DbgWin.exe'>
    include M:\Masm32\include\debug32.inc
    includelib ucrt.lib
    includelib vcruntime.lib
ENDIF

include Conversion.inc

.code

start:

    Invoke GetModuleHandle, NULL
    mov hInstance, eax
    Invoke GetCommandLine
    mov CommandLine, eax
    Invoke InitCommonControls
    mov icc.dwSize, sizeof INITCOMMONCONTROLSEX
    mov icc.dwICC, ICC_COOL_CLASSES or ICC_STANDARD_CLASSES or ICC_WIN95_CLASSES
    Invoke InitCommonControlsEx, Offset icc
    
    Invoke WinMain, hInstance, NULL, CommandLine, SW_SHOWDEFAULT
    Invoke ExitProcess, eax

;------------------------------------------------------------------------------
; WinMain
;------------------------------------------------------------------------------
WinMain PROC hInst:HINSTANCE, hPrevInst:HINSTANCE, CmdLine:LPSTR, CmdShow:DWORD
    LOCAL wc:WNDCLASSEX
    LOCAL msg:MSG

    mov wc.cbSize, SIZEOF WNDCLASSEX
    mov wc.style, CS_HREDRAW or CS_VREDRAW
    mov wc.lpfnWndProc, Offset WndProc
    mov wc.cbClsExtra, NULL
    mov wc.cbWndExtra, DLGWINDOWEXTRA
    push hInst
    pop wc.hInstance
    mov wc.hbrBackground, COLOR_BTNFACE+1 ; COLOR_WINDOW+1
    mov wc.lpszMenuName, 0 ;IDM_MENU
    mov wc.lpszClassName, Offset ClassName
    ;Invoke LoadIcon, NULL, IDI_APPLICATION
    Invoke LoadIcon, hInstance, ICO_MAIN ; resource icon for main application icon
    mov hIcoMain, eax ; main application icon
    mov wc.hIcon, eax
    mov wc.hIconSm, eax
    Invoke LoadCursor, NULL, IDC_ARROW
    mov wc.hCursor,eax
    Invoke RegisterClassEx, Addr wc
    Invoke CreateDialogParam, hInstance, IDD_DIALOG, NULL, Addr WndProc, NULL
    mov hWnd, eax
    mov hMainWindow, eax
    Invoke ShowWindow, hWnd, SW_SHOWNORMAL
    Invoke UpdateWindow, hWnd
    .WHILE TRUE
        Invoke GetMessage, Addr msg, NULL, 0, 0
        .BREAK .if !eax
        Invoke IsDialogMessage, hWnd, Addr msg
        .IF eax == 0
            Invoke TranslateMessage, Addr msg
            Invoke DispatchMessage, Addr msg
        .ENDIF
    .ENDW
    mov eax, msg.wParam
    ret
WinMain ENDP

;------------------------------------------------------------------------------
; WndProc - Main Window Message Loop
;------------------------------------------------------------------------------
WndProc PROC hWin:HWND, uMsg:UINT, wParam:WPARAM, lParam:LPARAM
    LOCAL wNotifyCode:DWORD
    
    mov eax, uMsg
    .IF eax == WM_INITDIALOG
        Invoke GUIInit, hWin
        
    .ELSEIF eax == WM_COMMAND
		mov eax, wParam
		shr eax, 16
		mov wNotifyCode, eax
		mov	eax, wParam
		and	eax, 0FFFFh
		
        .IF eax == IDM_FILE_EXIT || eax == IDC_BtnExit
            Invoke SendMessage, hWin, WM_CLOSE, 0, 0
        
        .ELSEIF eax == IDC_BtnReset
            Invoke GUIReset, hWin
        
        .ELSEIF eax == IDC_BtnCopy
            Invoke CopyResultToClipboard, hWin
        
        .ELSEIF eax == IDC_BtnSwap
            Invoke GUISwapComboSelection, hWin
            
        .ELSEIF eax == IDC_EdtValue
            .IF wNotifyCode == EN_CHANGE
                .IF bProcessing == FALSE
                    Invoke ConvertValue, hWin
                .ENDIF
            .ENDIF
        
        .ELSEIF eax == IDC_CboFrom
            .IF wNotifyCode == CBN_SELCHANGE
                .IF bProcessing == FALSE
                    Invoke ConvertValue, hWin
                .ENDIF
            .ENDIF
            
        .ELSEIF eax == IDC_CboTo
            .IF wNotifyCode == CBN_SELCHANGE
                .IF bProcessing == FALSE
                    Invoke ConvertValue, hWin
                .ENDIF
            .ENDIF
            
        .ELSEIF eax == IDM_HELP_ABOUT
            Invoke ShellAbout, hWin, Addr AppName, Addr AboutMsg,NULL
            
        .ENDIF

    ;--------------------------------------------------------------------------
    ; Drag and drop support
    ;--------------------------------------------------------------------------
    .ELSEIF eax == WM_DROPFILES
        mov eax, wParam
        mov hDrop, eax
        Invoke DragQueryFile, hDrop, 0, Addr szDroppedFilename, SIZEOF szDroppedFilename
        .IF eax != 0
            Invoke ProcessDroppedFile, hWin, Addr szDroppedFilename
        .ENDIF
        Invoke DragFinish, hDrop
        mov hDrop, 0
        mov eax, 0
        ret

    .ELSEIF eax == WM_CLOSE
        Invoke DestroyWindow, hWin
        
    .ELSEIF eax == WM_DESTROY
        Invoke PostQuitMessage, NULL
        
    .ELSE
        Invoke DefWindowProc, hWin, uMsg, wParam, lParam
        ret
    .ENDIF
    xor eax, eax
    ret
WndProc ENDP

;------------------------------------------------------------------------------
; GUIInit - Initialize GUI
;------------------------------------------------------------------------------
GUIInit PROC hWin:DWORD
    LOCAL hFont:DWORD
   
    ;--------------------------------------------------------------------------
    ; Get Handles
    ;--------------------------------------------------------------------------
    Invoke GetDlgItem, hWin, IDC_EdtValue
    mov hEdtValue, eax
    Invoke GetDlgItem, hWin, IDC_CboFrom
    mov hCboFrom, eax
    Invoke GetDlgItem, hWin, IDC_CboTo
    mov hCboTo, eax
    Invoke GetDlgItem, hWin, IDC_EdtResult
    mov hEdtResult, eax
    Invoke GetDlgItem, hWin, IDC_BtnCopy
    mov hBtnCopy, eax
    Invoke GetDlgItem, hWin, IDC_BtnReset
    mov hBtnReset, eax
    Invoke GetDlgItem, hWin, IDC_BtnSwap
    mov hBtnSwap, eax
    Invoke GetDlgItem, hWin, IDC_BtnExit
    mov hBtnExit, eax

    ;--------------------------------------------------------------------------
    ; Create Tooltip And Set Text For Each Control
    ;--------------------------------------------------------------------------
    Invoke CreateWindowEx, NULL, Addr szTooltipsClass, NULL, TTS_ALWAYSTIP, CW_USEDEFAULT, CW_USEDEFAULT, CW_USEDEFAULT, CW_USEDEFAULT, hWin, NULL, hInstance, NULL
    mov hToolTip, eax
    Invoke SendMessage, hToolTip, TTM_SETMAXTIPWIDTH, 0, 350
    Invoke SendMessage, hToolTip, TTM_SETDELAYTIME, TTDT_AUTOPOP, 48000 ;
    Invoke EnumChildWindows, hWin, Addr GUITipsLoad, hWin

    ;--------------------------------------------------------------------------
    ; Set Edit Box Text Limit & Subclass It
    ;--------------------------------------------------------------------------
    Invoke SendMessage, hEdtValue, EM_SETCUEBANNER, TRUE, Addr szCueEdtValue
    Invoke SendMessage, hEdtResult, EM_SETCUEBANNER, TRUE, Addr szCueEdtResult
    
    Invoke CreateFontIndirect, Addr CourierNewFont
    mov hFont, eax
    
    Invoke SendMessage, hEdtResult, WM_SETFONT, hFont, FALSE
    Invoke SendMessage, hEdtResult, EM_LIMITTEXT, MAX_EDIT_OUTPUT, 0
    
    Invoke SendMessage, hEdtValue, WM_SETFONT, hFont, FALSE    
    Invoke SendMessage, hEdtValue, EM_LIMITTEXT, MAX_EDIT_INPUT, 0
    Invoke SetWindowLong, hEdtValue, GWL_WNDPROC, Addr EdtValueProc
    mov OriginalEdtValueProc, eax
    
    ;--------------------------------------------------------------------------
    ; Add String To Combo Boxes & Set Initial Selection
    ;--------------------------------------------------------------------------
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szBits
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szBytes    
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szKilobytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szKibibytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szMegabytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szMebibytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szGigabytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szGibibytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szTerabytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szTebibytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szPetabytes
    Invoke SendMessage, hCboFrom, CB_ADDSTRING, 0, Addr szPebibytes
    Invoke SendMessage, hCboFrom, CB_SETCURSEL, 4, 0
    
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szBits
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szBytes    
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szKilobytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szKibibytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szMegabytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szMebibytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szGigabytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szGibibytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szTerabytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szTebibytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szPetabytes
    Invoke SendMessage, hCboTo, CB_ADDSTRING, 0, Addr szPebibytes
    Invoke SendMessage, hCboTo, CB_SETCURSEL, 2, 0

    ;--------------------------------------------------------------------------
    ; Allow Drag And Drop of Files
    ;--------------------------------------------------------------------------
    Invoke DragAcceptFiles, hWin, TRUE
    Invoke GUIAllowDragDrop, TRUE
    mov bProcessing, FALSE

    ret
GUIInit ENDP

;------------------------------------------------------------------------------
; GUIReset - Reset GUI
;------------------------------------------------------------------------------
GUIReset PROC hWin:DWORD
    Invoke SendMessage, hEdtValue, WM_SETTEXT, 0, Addr szNull
    Invoke SendMessage, hEdtResult, WM_SETTEXT, 0, Addr szNull
    ;Invoke SendMessage, hCboFrom, CB_SETCURSEL, 4, 0
    ;Invoke SendMessage, hCboTo, CB_SETCURSEL, 2, 0
    ret
GUIReset ENDP

;------------------------------------------------------------------------------
; GUISwapComboSelection - Swap The Selection In Combo From & Combo To
;------------------------------------------------------------------------------
GUISwapComboSelection PROC hWin:DWORD
    LOCAL nCboFrom:DWORD
    LOCAL nCboTo:DWORD
    LOCAL wParam:DWORD
    
    Invoke SendMessage, hCboFrom, CB_GETCURSEL, 0, 0
    mov nCboFrom, eax
    
    Invoke SendMessage, hCboTo, CB_GETCURSEL, 0, 0
    mov nCboTo, eax
    
    mov bProcessing, TRUE
    Invoke SendMessage, hCboFrom, CB_SETCURSEL, nCboTo, 0
    Invoke SendMessage, hCboTo, CB_SETCURSEL, nCboFrom, 0
    mov bProcessing, FALSE
    
    mov eax, EN_CHANGE
    shl eax, 16
    mov ax, IDC_EdtValue
    mov wParam, eax
    
    Invoke SendMessage, hWin, WM_COMMAND, wParam, hEdtValue
    
    ret
GUISwapComboSelection ENDP

;------------------------------------------------------------------------------
; GUIAllowDragDrop
; https://forum.pellesc.de/index.php?topic=5852.0
; https://helgeklein.com/blog/how-to-enable-drag-and-drop-for-an-elevated-mfc-application-on-vistawindows-7/
;------------------------------------------------------------------------------
GUIAllowDragDrop PROC bAllow:DWORD
    LOCAL VersionInformation:OSVERSIONINFO
    LOCAL Version:DWORD
    LOCAL hUser32:DWORD
    
    ;--------------------------------------------------------------------------
    ; Determine what OS we are running on
    ;--------------------------------------------------------------------------
    mov VersionInformation.dwOSVersionInfoSize, SIZEOF OSVERSIONINFO
    Invoke GetVersionEx, Addr VersionInformation
    mov eax, VersionInformation.dwMajorVersion
    mov Version, eax
    
    .IF Version < 6 ; Below Vista 
        ret
    .ENDIF
    
    ;--------------------------------------------------------------------------
    ; Call ChangeWindowMessageFilter
    ;--------------------------------------------------------------------------
    Invoke LoadLibrary, Addr szUser32dll
    .IF eax != NULL
        mov hUser32, eax
        Invoke GetProcAddress, hUser32, Addr szCMF
        .IF eax != NULL
            mov ChangeWindowMessageFilter, eax
            .IF bAllow == TRUE
                Invoke ChangeWindowMessageFilter, WM_DROPFILES, MSGFLT_ADD
                Invoke ChangeWindowMessageFilter, WM_COPYDATA, MSGFLT_ADD
                Invoke ChangeWindowMessageFilter, WM_COPYGLOBALDATA, MSGFLT_ADD
            .ELSE
                Invoke ChangeWindowMessageFilter, WM_DROPFILES, MSGFLT_REMOVE
                Invoke ChangeWindowMessageFilter, WM_COPYDATA, MSGFLT_REMOVE
                Invoke ChangeWindowMessageFilter, WM_COPYGLOBALDATA, MSGFLT_REMOVE
            .ENDIF
        .ENDIF
        Invoke FreeLibrary, hUser32
    .ENDIF
    
    ret
GUIAllowDragDrop ENDP

;------------------------------------------------------------------------------
; GUITipsLoad - Load tooltips for each control
;
; Called from the EnumChildWindows call in BLZR_GUIInit 
;
; hChild is each control in the main dialog
; lParam is hWin of main dialog
;------------------------------------------------------------------------------
GUITipsLoad PROC USES EBX hChild:DWORD, lParam:DWORD
    LOCAL TooltipText[300]:BYTE
    LOCAL TooltipTextID:DWORD
    LOCAL tti:TTTOOLINFOA

    mov tti.cbSize, SIZEOF TTTOOLINFOA
    mov tti.uFlags, TTF_IDISHWND or TTF_SUBCLASS
    
    Invoke GetParent, hChild
    mov tti.hWnd, eax

    mov eax, hChild
    mov tti.uId, eax

    mov eax, hInstance
    mov tti.hInst, eax
    
    Invoke GetDlgCtrlID, hChild
    mov TooltipTextID, eax

    Invoke LoadString, hInstance, TooltipTextID, Addr TooltipText, 300
    .IF eax == 0
    .ELSE
        lea eax, TooltipText
        mov tti.lpszText, eax
        Invoke SendMessage, hToolTip, TTM_ADDTOOL, NULL, Addr tti
        Invoke SendMessage, hToolTip, TTM_ACTIVATE, TRUE, 0
    .ENDIF

    mov eax, TRUE
    ret
GUITipsLoad ENDP

;------------------------------------------------------------------------------
; ProcessDroppedFile - Called From WM_DROPFILES in WndProc
;------------------------------------------------------------------------------
ProcessDroppedFile PROC hWin:DWORD, lpszFilename:DWORD
    LOCAL hFile:DWORD
    LOCAL FileSize:LARGE_INTEGER
    LOCAL wParam:DWORD
    
    Invoke CreateFile, lpszFilename, GENERIC_READ, FILE_SHARE_READ or FILE_SHARE_WRITE, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL
    .IF eax == INVALID_HANDLE_VALUE
        mov eax, FALSE
        ret
    .ENDIF
    mov hFile, eax
    
    Invoke GetFileSizeEx, hFile, Addr FileSize
    Invoke CloseHandle, hFile
    
    ;--------------------------------------------------------------------------
    ; Disable Processing And Set Initial States For Editbox's & Combo Boxes 
    ;--------------------------------------------------------------------------
    mov bProcessing, TRUE
    Invoke SendMessage, hEdtValue, WM_SETTEXT, 0, Addr szNull
    Invoke SendMessage, hEdtResult, WM_SETTEXT, 0, Addr szNull
    Invoke SendMessage, hCboFrom, CB_SETCURSEL, 1, 0
    Invoke SendMessage, hCboTo, CB_SETCURSEL, 4, 0
    
    ;--------------------------------------------------------------------------
    ; Convert Filesize To Ascii And Place In Editbox
    ;--------------------------------------------------------------------------
    Invoke qword2ascii, Addr FileSize, Addr szResultBuffer
    Invoke SendMessage, hEdtValue, WM_SETTEXT, 0, Addr szResultBuffer
    
    ;--------------------------------------------------------------------------
    ; Renable Processing And Send An Update To Trigger A Conversion
    ;--------------------------------------------------------------------------
    mov bProcessing, FALSE
    
    mov eax, EN_CHANGE
    shl eax, 16
    mov ax, IDC_EdtValue
    mov wParam, eax
    
    Invoke SendMessage, hWin, WM_COMMAND, wParam, hEdtValue
    
    ret
ProcessDroppedFile ENDP

;------------------------------------------------------------------------------
; EdtValueProc - Edit Value Subclass To Restrict Keys Allowed
;------------------------------------------------------------------------------
EdtValueProc PROC hWin:HWND, uMsg:UINT, wParam:WPARAM, lParam:LPARAM
    
    mov eax, uMsg
    .IF eax == WM_CHAR
        mov eax, wParam
        .IF (al >= "0" && al <= "9") || al== VK_BACK || al == VK_RETURN || al == VK_TAB || al == VK_DELETE || al == "." || al == ","
            Invoke CallWindowProc, OriginalEdtValueProc, hWin, uMsg, eax, lParam
            ret
        .ELSE
            Invoke GetKeyState, VK_CONTROL ; check for ctrl+x, ctrl+c, ctrl+v
            and eax, 08000h
            .IF eax == 08000h
                mov eax, wParam
                .IF al == 01h || al == 03h || al == 18h ||  al == 16h ; ctrl + x, ctrl + c, ctrl+v
                    Invoke CallWindowProc, OriginalEdtValueProc, hWin, uMsg, eax, lParam
                    ret
                .ENDIF
            .ENDIF            
        .ENDIF
    
    .ELSEIF eax == WM_PASTE
        ; Check
        IFDEF DEBUG32
        ;PrintText 'WM_PASTE'
        ENDIF
        ;----------------------------------------------------------------------
        ; Disable Processing, Call Original Proc To Allow Text Through
        ; Then Process That Pasted Text With ProcessPastedValue
        ;----------------------------------------------------------------------
        mov bProcessing, TRUE
        Invoke LockWindowUpdate, hEdtValue
        Invoke CallWindowProc, OriginalEdtValueProc, hWin, uMsg, wParam, lParam
        Invoke ProcessPastedValue, hWin
        Invoke LockWindowUpdate, NULL
        Invoke UpdateWindow, hEdtValue
        ret 
    
    .ELSEIF eax == WM_GETDLGCODE 
        mov eax, DLGC_WANTALLKEYS
        Invoke CallWindowProc, OriginalEdtValueProc, hWin, uMsg, eax, lParam
        ret 

    .ELSE
        Invoke CallWindowProc, OriginalEdtValueProc, hWin, uMsg, wParam, lParam
        ret
    .ENDIF
    
    xor eax, eax
    ret    

EdtValueProc ENDP

;------------------------------------------------------------------------------
; ProcessPastedValue - Called From WM_PASTE in EdtValueProc
;------------------------------------------------------------------------------
ProcessPastedValue PROC USES EBX EDI ESI hWin:DWORD
    LOCAL nLenValue:DWORD
    LOCAL nPos:DWORD
    LOCAL wParam:DWORD
    LOCAL bInstringBytes:DWORD
    LOCAL bInstringKB:DWORD
    LOCAL bInstringMB:DWORD
    LOCAL bInstringGB:DWORD
    LOCAL bInstringTB:DWORD
    LOCAL bInstringPB:DWORD
    LOCAL bInstringKiB:DWORD
    LOCAL bInstringMiB:DWORD
    LOCAL bInstringGiB:DWORD
    LOCAL bInstringTiB:DWORD
    LOCAL bInstringPiB:DWORD
    
    Invoke GetWindowTextLength, hEdtValue
    .IF eax == 0
        mov eax, FALSE
        ret
    .ENDIF
    
    Invoke GetWindowText, hEdtValue, Addr szConversionValueBuffer, SIZEOF szConversionValueBuffer
    .IF eax == 0
        mov eax, FALSE
        ret
    .ENDIF
    mov nLenValue, eax
    
    ;--------------------------------------------------------------------------
    ; Strip Pasted Text Of All Useless Characters
    ;--------------------------------------------------------------------------
    lea esi, szConversionValueBuffer
    lea edi, szStrippedValueBuffer
    mov nPos, 0
    mov eax, 0
    .WHILE eax < nLenValue
        movzx eax, byte ptr [esi]
        .IF al == 0
            inc edi
            .BREAK
        .ELSEIF (al >= '0' && al <= '9') || al == '.' || al == ',' 
            mov byte ptr [edi], al
            inc esi
            inc edi
        .ELSE
            inc esi
        .ENDIF

        inc nPos
        mov eax, nPos
    .ENDW
    mov byte ptr [edi], 0
    
    ;--------------------------------------------------------------------------
    ; Check If Pasted Text Contained Any Keywords
    ; We Use This To Set Any Initial Conversion From ComboBox 
    ;--------------------------------------------------------------------------
    mov bInstringBytes, FALSE
    mov bInstringKB, FALSE
    mov bInstringMB, FALSE
    mov bInstringGB, FALSE
    mov bInstringTB, FALSE
    mov bInstringPB, FALSE
    
    mov bInstringKiB, FALSE
    mov bInstringMiB, FALSE
    mov bInstringGiB, FALSE
    mov bInstringTiB, FALSE
    mov bInstringPiB, FALSE
    
    Invoke lstrcpy, Addr szUppercasePastedBuffer, Addr szConversionValueBuffer
    Invoke szUpper, Addr szUppercasePastedBuffer
    
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringBytes
    .IF eax != 0
        mov bInstringBytes, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringKB
    .IF eax != 0
        mov bInstringKB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringMB
    .IF eax != 0
        mov bInstringMB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringGB
    .IF eax != 0
        mov bInstringGB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringTB
    .IF eax != 0
        mov bInstringTB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringPB
    .IF eax != 0
        mov bInstringPB, TRUE
        jmp ProcessNext
    .ENDIF
    
    ;--------------------------------------------------------------------------
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringKiB
    .IF eax != 0
        mov bInstringKiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringMiB
    .IF eax != 0
        mov bInstringMiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringGiB
    .IF eax != 0
        mov bInstringGiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringTiB
    .IF eax != 0
        mov bInstringTiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringPiB
    .IF eax != 0
        mov bInstringPiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    ;--------------------------------------------------------------------------
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringKilobytes
    .IF eax != 0
        mov bInstringKB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringMegabytes
    .IF eax != 0
        mov bInstringMB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringGigabytes
    .IF eax != 0
        mov bInstringGB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringTerabytes
    .IF eax != 0
        mov bInstringTB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringPetabytes
    .IF eax != 0
        mov bInstringPB, TRUE
        jmp ProcessNext
    .ENDIF
    
    ;--------------------------------------------------------------------------
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringKibibytes
    .IF eax != 0
        mov bInstringKiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringMebibytes
    .IF eax != 0
        mov bInstringMiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringGibibytes
    .IF eax != 0
        mov bInstringGiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringTebibytes
    .IF eax != 0
        mov bInstringTiB, TRUE
        jmp ProcessNext
    .ENDIF
    
    Invoke InString, 1, Addr szUppercasePastedBuffer, Addr szInstringPebibytes
    .IF eax != 0
        mov bInstringPiB, TRUE
        jmp ProcessNext
    .ENDIF
    
ProcessNext:
    
    ;--------------------------------------------------------------------------
    ; Set Combo Values If Any Keywords Found
    ;--------------------------------------------------------------------------
    .IF bInstringBytes == TRUE
        ;PrintText 'Bytes'
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 1, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 2, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringKB == TRUE
        ;PrintText 'KiloBytes'
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 2, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 1, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringMB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 4, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 2, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringGB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 6, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 4, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringTB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 8, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 6, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringPB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 10, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 8, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringKiB == TRUE
        ;PrintText 'KiloBytes'
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 3, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 1, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringMiB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 5, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 3, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringGiB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 7, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 5, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringTiB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 9, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 7, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    .IF bInstringPiB == TRUE
        Invoke SendMessage, hCboFrom, CB_SETCURSEL, 11, 0
        Invoke SendMessage, hCboTo, CB_SETCURSEL, 9, 0
        ;Invoke SendMessage, hCboType, CB_SETCURSEL, 1, 0
    .ENDIF
    
    
    ;--------------------------------------------------------------------------
    ; Send The Stripped Pasted Text To The Editbox & Set Caret To End
    ;--------------------------------------------------------------------------
    Invoke SendMessage, hEdtValue, WM_SETTEXT, 0, Addr szStrippedValueBuffer
    Invoke GetWindowTextLength, hEdtValue
    Invoke SendMessage, hEdtValue, EM_SETSEL, eax, eax
    
    ;--------------------------------------------------------------------------
    ; Renable Processing And Send An Update To Trigger A Conversion
    ;--------------------------------------------------------------------------
    mov bProcessing, FALSE
    
    mov eax, EN_CHANGE
    shl eax, 16
    mov ax, IDC_EdtValue
    mov wParam, eax
    
    Invoke SendMessage, hMainWindow, WM_COMMAND, wParam, hEdtValue

    ret
ProcessPastedValue ENDP

;------------------------------------------------------------------------------
; CopyResultToClipboard - Copy Text From hEdtResult to Clipboard
;------------------------------------------------------------------------------
CopyResultToClipboard PROC hWin:DWORD
    LOCAL dwStart:DWORD
    LOCAL dwEnd:DWORD
    
    ;--------------------------------------------------------------------------
    ; Disable Updates, Save Current Pos If Any, Select All, Copy, Then Restore
    ;--------------------------------------------------------------------------
    Invoke LockWindowUpdate, hEdtResult
    Invoke SendMessage, hEdtResult, EM_GETSEL, Addr dwStart, Addr dwEnd
    
    Invoke SendMessage, hEdtResult, EM_SETSEL, 0, -1
    
    Invoke SendMessage, hEdtResult, WM_COPY, 0, 0
    
    Invoke SendMessage, hEdtResult, EM_SETSEL, Addr dwStart, Addr dwEnd
    Invoke LockWindowUpdate, NULL
    
    ret
CopyResultToClipboard ENDP

;------------------------------------------------------------------------------
; ConvertValue - Does The Main Conversion Stuff
;------------------------------------------------------------------------------
ConvertValue PROC USES EBX EDI ESI hWin:DWORD
    LOCAL nCboFrom:DWORD
    LOCAL nCboTo:DWORD
    LOCAL nLenValue:DWORD
    LOCAL nPos:DWORD
    LOCAL r10Value:REAL10
    LOCAL r10Result:REAL10
    LOCAL r10Conv:REAL10
    LOCAL pr10ConvFactor:DWORD
    LOCAL dwColOffset:DWORD
    LOCAL dwRowOffset:DWORD
    LOCAL dwTotalOffset:DWORD
    LOCAL dwOutputDecimals:DWORD
    
    Invoke GetWindowTextLength, hEdtValue
    .IF eax == 0
        Invoke SendMessage, hEdtResult, WM_SETTEXT, 0, Addr szNull
        mov eax, FALSE
        ret
    .ENDIF
    
    Invoke GetWindowText, hEdtValue, Addr szConversionValueBuffer, SIZEOF szConversionValueBuffer
    .IF eax == 0
        Invoke SendMessage, hEdtResult, WM_SETTEXT, 0, Addr szNull
        mov eax, FALSE
        ret
    .ENDIF
    mov nLenValue, eax
    
    ;--------------------------------------------------------------------------
    ; Get Combo Values
    ;--------------------------------------------------------------------------
    Invoke SendMessage, hCboFrom, CB_GETCURSEL, 0, 0
    mov nCboFrom, eax
    
    Invoke SendMessage, hCboTo, CB_GETCURSEL, 0, 0
    mov nCboTo, eax

    ;--------------------------------------------------------------------------
    ; Strip Text Value Of Useless Characters
    ;--------------------------------------------------------------------------
    lea esi, szConversionValueBuffer
    lea edi, szStrippedValueBuffer
    mov nPos, 0
    mov eax, 0
    .WHILE eax < nLenValue
        movzx eax, byte ptr [esi]
        .IF al == 0
            inc edi
            .BREAK
        .ELSEIF al != ',' 
            mov byte ptr [edi], al
            inc esi
            inc edi
        .ELSE
            inc esi
        .ENDIF

        inc nPos
        mov eax, nPos
    .ENDW
    mov byte ptr [edi], 0
    
    ;--------------------------------------------------------------------------
    ; Convert Stripped Text Value To A Float (REAL10) Value
    ;--------------------------------------------------------------------------
    finit
    fwait
    Invoke FpuAtoFL, Addr szStrippedValueBuffer, Addr r10Value, DEST_MEM
    
    ;--------------------------------------------------------------------------
    ; Calculate Col/Row Of Conversion Table Offset & Get Conversion Factor
    ;--------------------------------------------------------------------------
    mov eax, nCboFrom
    mov ebx, ConversionRecordSize
    mul ebx
    mov dwColOffset, eax
    
    mov eax, nCboTo
    mov ebx, SIZEOF REAL10 
    mul ebx
    mov dwRowOffset, eax
    
    mov eax, dwColOffset
    add eax, dwRowOffset
    mov dwTotalOffset, eax

    lea eax, ConversionTable
    add eax, dwTotalOffset
    mov pr10ConvFactor, eax
    
    Invoke RtlMoveMemory, Addr r10Conv, pr10ConvFactor, SIZEOF REAL10

;    ;---------------------------------------------------------------------------------
;    ; Check if conv is 0, if it is then no need to do anything
;    ;---------------------------------------------------------------------------------
;    finit           ; init fpu
;    fld r10Conv
;    fcom FP4(0.0)   ; compare ST(0) with the value of the real4_var variable: 180.0
;    fstsw ax        ; copy the Status Word containing the result to AX
;    fwait           ; insure the previous instruction is completed
;    sahf            ; transfer the condition codes to the CPU's flag register
;    fstp st(0)
;    ;ffree st(0)
;    jz conv_is_0
;    jmp conv_is_not_0
;    
;conv_is_0:
;
;    fld REAL10 ptr r10Value
;    fstp r10Result
;    
;    jmp conv_end
;
;conv_is_not_0:    
;    
;    fld REAL10 ptr r10Value
;    fld REAL10 ptr r10Conv
;    fmul
;    fstp r10Result
;    
;conv_end:
;   

    ;--------------------------------------------------------------------------
    ; Do The Actual Conversion Of The Data Value Using The FPU
    ;--------------------------------------------------------------------------

    fld REAL10 ptr r10Value
    fld REAL10 ptr r10Conv
    fmul
    fstp r10Result

    ;--------------------------------------------------------------------------
    ; Adjust Decimal Output Based In Difference Between From And To
    ;--------------------------------------------------------------------------
    mov eax, nCboFrom
    .IF eax == nCboTo
        mov eax, OUTPUT_DECIMAL_DIGITS
        
    .ELSEIF eax > nCboTo
        ;inc eax
        shr eax, 1 ; /2
        mov ebx, nCboTo
        shr ebx, 1 ; /2
        sub eax, ebx
        mov ebx, OUTPUT_DECIMAL_DIGITS
        mul ebx
        
    .ELSE ; < nCboTo
        mov eax, nCboTo
        inc eax
        inc eax
        shr eax, 1 ; /2
        mov ebx, nCboFrom
        shr ebx, 1 ; /2
        sub eax, ebx
        mov ebx, OUTPUT_DECIMAL_DIGITS
        mul ebx
        
    .ENDIF
    
    .IF sdword ptr eax <= 0
        mov eax, OUTPUT_DECIMAL_DIGITS
    .ENDIF
    mov dwOutputDecimals, eax
    
;    mov eax, nCboTo
;    .IF eax < nCboFrom
;        mov eax, nCboFrom
;        dec eax
;        sub eax, nCboTo
;    .ELSE
;        mov eax, nCboTo
;        inc eax
;        sub eax, nCboFrom
;    .ENDIF
;    mov ebx, OUTPUT_DECIMAL_DIGITS
;    mul ebx
;    .IF sdword ptr eax <= 0
;        mov eax, OUTPUT_DECIMAL_DIGITS
;    .ENDIF
;    mov dwOutputDecimals, eax
    
    ;PrintDec dwOutputDecimals
    
    ;--------------------------------------------------------------------------
    ; Convert Result Back To Ascii & Update Result Editbox
    ;--------------------------------------------------------------------------
    Invoke FpuFLtoA, Addr r10Result, dwOutputDecimals, Addr szResultBuffer, SRC1_REAL or SRC2_DIMM or STR_REG ; SRC2_DMEM OUTPUT_DECIMAL_DIGITS
    Invoke szTrim, Addr szResultBuffer
    Invoke SendMessage, hEdtResult, WM_SETTEXT, 0, Addr szResultBuffer
    
    mov eax, TRUE
    ret
ConvertValue ENDP


;------------------------------------------------------------------------------
; Note: the following function is not used in this program, but is included for 
; LCF-AT on the tuts4you.com forum.
;------------------------------------------------------------------------------

;------------------------------------------------------------------------------
; LCFATConvertValue - Function to convert a string value, as specified by the
; lpszValueString parameter, from one data format (via the dwFrom parameter) to
; another data format (via the dwTo parameter), and return the converted result 
; in the buffer provided by the lpszResultString parameter
;
; Parameters:
;
; * lpszValueString - a pointer to a zero terminated string containing a value
;   to convert.

; * dwFrom - a constant value used to define the format from which to convert
;   the string value as specified by the lpszValueString parameter. See below
;   for details of the constants used.

; * dwTo - a constant value used to define the format which the lpszValueString
;   parameter is converted to. See below for details of the constants used.

; * lpszResultString - a pointer to a buffer to store the resulting conversion.
;   The buffer should be at least 20 bytes long.
;
; Returns:
;
; TRUE in eax if successful, or FALSE otherwise.
;
; Notes: 
;
; The string value pointed to by the lpszValueString parameter, can contain
; characters such as comma ',' as these will be stripped out and ignored. 
; Many useless characters are actually removed automatically as well, with
; just support for 0-9, dot '.' and comma ','

; This stripped value is converted to a float (REAL10). The ConversionTable
; is used to lookup the appropriate value to multiply with (eliminating the
; need to use any division, which is slow on the FPU). After this is done,
; the resulting value on the FPU is converted back to an ascii string and 
; placed in the buffer pointed to by the lpszResultString parameter.
;
; Both the dwFrom parameter and the dwTo parameters accept a single conversion 
; value constant:  
;
; - CV_BIT          EQU 0
; - CV_BYTE         EQU 1
; - CV_KILOBYTE     EQU 2
; - CV_KIBIBYTE     EQU 3
; - CV_MEGABYTE     EQU 4
; - CV_MEBIBYTE     EQU 5
; - CV_GIGABYTE     EQU 6
; - CV_GIBIBYTE     EQU 7
; - CV_TERABYTE     EQU 8
; - CV_TEBIBYTE     EQU 9
; - CV_PETABYTE     EQU 10
; - CV_PEBIBYTE     EQU 11
;
; Conversion value constants can not be combined.
;
; Example: 
;
; .data
; szResult DB 24 DUP (0)
; szValue DB "64.2",0
;
; .code
; Invoke LCFATConvertValue, Addr szValue, CV_MEGABYTE, CV_KILOBYTE, Addr szResult
;
;------------------------------------------------------------------------------
LCFATConvertValue PROC USES EBX EDI ESI lpszValueString:DWORD, dwFrom:DWORD, dwTo:DWORD, lpszResultString:DWORD
    LOCAL nFrom:DWORD
    LOCAL nTo:DWORD
    LOCAL nLenValue:DWORD
    LOCAL nPos:DWORD
    LOCAL r10Value:REAL10
    LOCAL r10Result:REAL10
    LOCAL r10Conv:REAL10
    LOCAL pr10ConvFactor:DWORD
    LOCAL dwColOffset:DWORD
    LOCAL dwRowOffset:DWORD
    LOCAL dwTotalOffset:DWORD
    LOCAL dwOutputDecimals:DWORD
    
    .IF lpszValueString == 0 || lpszResultString == 0
        mov eax, FALSE
        ret
    .ENDIF
    
    Invoke lstrlen, lpszValueString
    .IF eax == 0
        mov eax, FALSE
        ret
    .ENDIF
    mov nLenValue, eax
    
    mov eax, dwFrom
    mov nFrom, eax
    mov eax, dwTo
    mov nTo, eax
    
    ;--------------------------------------------------------------------------
    ; Strip Text Value Of Useless Characters
    ;--------------------------------------------------------------------------
    lea esi, szConversionValueBuffer
    lea edi, szStrippedValueBuffer
    mov nPos, 0
    mov eax, 0
    .WHILE eax < nLenValue
        movzx eax, byte ptr [esi]
        .IF al == 0
            inc edi
            .BREAK
        .ELSEIF al != ',' 
            mov byte ptr [edi], al
            inc esi
            inc edi
        .ELSE
            inc esi
        .ENDIF

        inc nPos
        mov eax, nPos
    .ENDW
    mov byte ptr [edi], 0
    
    ;--------------------------------------------------------------------------
    ; Convert Stripped Text Value To A Float (REAL10) Value
    ;--------------------------------------------------------------------------
    finit
    fwait
    Invoke FpuAtoFL, Addr szStrippedValueBuffer, Addr r10Value, DEST_MEM
    
    ;--------------------------------------------------------------------------
    ; Calculate Col/Row Of Conversion Table Offset & Get Conversion Factor
    ;--------------------------------------------------------------------------
    mov eax, nFrom
    mov ebx, ConversionRecordSize
    mul ebx
    mov dwColOffset, eax
    
    mov eax, nTo
    mov ebx, SIZEOF REAL10 
    mul ebx
    mov dwRowOffset, eax
    
    mov eax, dwColOffset
    add eax, dwRowOffset
    mov dwTotalOffset, eax

    lea eax, ConversionTable
    add eax, dwTotalOffset
    mov pr10ConvFactor, eax
    
    Invoke RtlMoveMemory, Addr r10Conv, pr10ConvFactor, SIZEOF REAL10

    ;--------------------------------------------------------------------------
    ; Do The Actual Conversion Of The Data Value Using The FPU
    ;--------------------------------------------------------------------------

    fld REAL10 ptr r10Value
    fld REAL10 ptr r10Conv
    fmul
    fstp r10Result

    ;--------------------------------------------------------------------------
    ; Adjust Decimal Output Based In Difference Between From And To
    ;--------------------------------------------------------------------------
    mov eax, nFrom
    .IF eax == nTo
        mov eax, OUTPUT_DECIMAL_DIGITS
        
    .ELSEIF eax > nTo
        ;inc eax
        shr eax, 1 ; /2
        mov ebx, nTo
        shr ebx, 1 ; /2
        sub eax, ebx
        mov ebx, OUTPUT_DECIMAL_DIGITS
        mul ebx
        
    .ELSE ; < nTo
        mov eax, nTo
        inc eax
        inc eax
        shr eax, 1 ; /2
        mov ebx, nFrom
        shr ebx, 1 ; /2
        sub eax, ebx
        mov ebx, OUTPUT_DECIMAL_DIGITS
        mul ebx
        
    .ENDIF
    
    .IF sdword ptr eax <= 0
        mov eax, OUTPUT_DECIMAL_DIGITS
    .ENDIF
    mov dwOutputDecimals, eax
    
    ;--------------------------------------------------------------------------
    ; Convert Result Back To Ascii
    ;--------------------------------------------------------------------------
    Invoke FpuFLtoA, Addr r10Result, dwOutputDecimals, Addr szResultBuffer, SRC1_REAL or SRC2_DIMM or STR_REG
    Invoke szTrim, Addr szResultBuffer
    Invoke lstrcpy, lpszResultString, Addr szResultBuffer

    mov eax, TRUE

    ret
LCFATConvertValue ENDP

;------------------------------------------------------------------------------
;
;                             qword2a
;
; Procedure for converting a 64-bit signed integer from memory to ASCII
; without any leading "0"
;
; Limitation: The st(6) and st(7) registers on the FPU will be trashed
;
; Return: EAX !=0 and null-terminated ASCII string in memory
;         EAX  =0 if FPU unusable and null string in memory
;
; Usage:  invoke qword2a,lpQW,lpBuf
;
;   where:  
;   lpQW  = pointer to the location of the qword in memory
;   lpBuf = pointer to a memory buffer for the null-terminated ASCII
;           string (a 21-byte buffer is sufficient for the largest of numbers
;           i.e. one sign, 19 digits maximum, and the terminating 0)
;
;                       by Raymond Filiatreault
;                            February 2007
;                            MASM  syntax
;
;------------------------------------------------------------------------------
; QWORD TO ASCII
;------------------------------------------------------------------------------
qword2ascii proc USES esi edi lpQW:DWORD, lpBuf:DWORD

LOCAL oldcw       :WORD
LOCAL newcw       :WORD
LOCAL bcdstring   :TBYTE

      mov   edx,lpQW    ;EDX = address of qword
      mov   edi,lpBuf

;check first if qword = 0
      mov   eax,[edx]   ;get LOWDWORD
      or    eax,[edx+4] ;or it with HIGHDWORD
      jnz   @F
      mov   byte ptr[edi],"0"
      inc   edi
      jmp   eXit

   @@:
      fstcw oldcw       ;get control word
      fclex             ;clear exception flags
      ffree st(7)
      ffree st(6)       ;2 FPU registers required
      mov   ax,oldcw
      or    ah,0Fh      ;set precision to REAL10
                        ;and rounding control to truncating
      mov   newcw,ax
      fldcw newcw

      mov   eax,[edx+4] ;get the HIGHDWORD
      mov   ecx,[edx]   ;get the LOWDWORD
      test  eax,eax
      jns   @F
      neg   eax
      neg   ecx

;0DE0B6B3A7640000h = 10^18
   @@:
      cmp   eax,0DE0B6B3h
      pushf
      .if   ZERO?
            popf
            cmp   ecx,0A7640000h
      .else
            popf
      .endif

      .if   !CARRY?                       ;qword has 19 digits
            mov   eax,1000000000  ;10^9
            push  eax
            fild  dword ptr[esp]  ;load it on the FPU
            fmul  st,st       ;compute 10^18
            fild  qword ptr[edx] ;load the qword on the FPU
            fabs              ;make sure it is positive
            fdiv  st,st(1)    ;get the 19th digit if any
            frndint           ;keep only the integer
            fist  dword ptr[esp] ;store it on the stack
            fmul              ;that digit*10^18
            fild  qword ptr[edx] ;reload the qword on the FPU
            fabs
            fsubr             ;keeps only the lower 18 digits
      .else                               ;qword has less than 19 digits
            fild  qword ptr[edx] ;load the qword on the FPU
            xor   eax,eax
            fabs              ;make sure it is positive
            push  eax         ;19th digit = 0
      .endif
      fbstp bcdstring   ;transfer the 18 digits as a packed BCD
      fldcw oldcw       ;restore previous control word

      fstsw ax          ;get the FPU exception flags
      test  al,1        ;check for an invalid operation
      jz    @F
      pop   eax         ;clean the stack
      xor   eax,eax     ;return code for error
      jmp   eXit1

   @@:
      lea   esi,bcdstring
      mov   ecx,8
      mov   edx,[edx+4] ;get the HIGHDWORD of the qword
      test  edx,edx     ;to check the sign
      jns   @F
      mov   byte ptr[edi],"-"
      inc   edi
   @@:
      pop   eax         ;retrieve the 19th digit
      test  eax,eax
      jz    smaller_than_19
      add   al,30h      ;convert to ascii
      stosb             ;store first digit

;unpack the packed BCD and convert to ascii
bcd_to_a:
      xor   eax,eax
      mov   al,[esi+ecx]
      rol   eax,4
      ror   al,4
      add   ax,3030h
      xchg  al,ah
      stosw
      sub   ecx,1
      jnc   bcd_to_a
      jmp   eXit

smaller_than_19:
      mov   al,[esi+ecx]
      test  al,al
      jnz   @F          ;found first non-zero digits
      dec   ecx
      jmp   smaller_than_19
   @@:
      cmp   al,9
      ja    bcd_to_a    ;first non-zero byte has two digits
      add   al,30h      ;convert to ascii
      stosb             ;store first digit
      sub   ecx,1
      jnc   bcd_to_a    ;continue unpacking if more digits

eXit:
      or    al,1        ;no error code
eXit1:
      mov   byte ptr[edi],0  ;null string terminator
      ret

qword2ascii endp








end start
