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

;------------------------------------------------------------------------------
; References
;------------------------------------------------------------------------------
; https://calculatorhub.app/data-storage-converter/
; https://www.inchcalculator.com/scientific-notation-calculator/
;------------------------------------------------------------------------------

include windows.inc
include user32.inc
include kernel32.inc
include gdi32.inc
include shell32.inc
include comctl32.inc
include comdlg32.inc
include masm32.inc

includelib user32.lib
includelib kernel32.lib
includelib gdi32.lib
includelib shell32.lib
includelib comctl32.lib
includelib comdlg32.lib
includelib masm32.lib

include fpu.inc
includelib fpu.lib



;------------------------------------------------------------------------------
; Conversion Prototypes
;------------------------------------------------------------------------------
WinMain                 PROTO :DWORD,:DWORD,:DWORD,:DWORD
WndProc                 PROTO :DWORD,:DWORD,:DWORD,:DWORD

GUIInit                 PROTO hWin:DWORD
GUIReset                PROTO hWin:DWORD
GUISwapComboSelection   PROTO hWin:DWORD
GUIAllowDragDrop        PROTO bAllow:DWORD
GUITipsLoad             PROTO hChild:DWORD, lParam:DWORD

EdtValueProc            PROTO hWin:HWND,uMsg:UINT,wParam:WPARAM,lParam:LPARAM

ProcessDroppedFile      PROTO hWin:DWORD, lpszFilename:DWORD
ProcessPastedValue      PROTO hWin:DWORD
CopyResultToClipboard   PROTO hWin:DWORD
qword2ascii             PROTO lpQW:DWORD, lpBuf:DWORD

ConvertValue            PROTO hWin:DWORD

LCFATConvertValue       PROTO lpszValueString:DWORD, dwFrom:DWORD, dwTo:DWORD, lpszResultString:DWORD

; ChangeWindowMessageFilter Prototype
ChangeWindowMessageFilter_Proto TYPEDEF PROTO STDCALL message:DWORD, dwFlag:DWORD
ChangeWindowMessageFilter_Ptr TYPEDEF PTR ChangeWindowMessageFilter_Proto

IFNDEF LARGE_INTEGER
LARGE_INTEGER UNION
    STRUCT
      LowPart  DWORD ?
      HighPart DWORD ?
    ENDS
  QuadPart QWORD ?
LARGE_INTEGER ENDS
ENDIF

.CONST
;------------------------------------------------------------------------------
; Conversion Constants
;------------------------------------------------------------------------------
; ChangeWindowMessageFilter dwFlag:
IFNDEF MSGFLT_ADD
MSGFLT_ADD EQU 1 ; Adds the message to the filter. This has the effect of allowing the message to be received.
ENDIF
IFNDEF MSGFLT_REMOVE
MSGFLT_REMOVE EQU 2 ; Removes the message from the filter. This has the effect of blocking the message.
ENDIF 

; For Drag and Drop support
IFNDEF WM_DROPFILES
WM_DROPFILES EQU 0233h
ENDIF
IFNDEF WM_COPYDATA
WM_COPYDATA EQU 004Ah
ENDIF
IFNDEF WM_COPYGLOBALDATA
WM_COPYGLOBALDATA EQU 0049h
ENDIF


MAX_EDIT_INPUT  EQU 20
MAX_EDIT_OUTPUT EQU 24
OUTPUT_DECIMAL_DIGITS EQU 6

; Conversion Value Constants:
CV_BIT          EQU 0
CV_BYTE         EQU 1
CV_KILOBYTE     EQU 2
CV_KIBIBYTE     EQU 3
CV_MEGABYTE     EQU 4
CV_MEBIBYTE     EQU 5
CV_GIGABYTE     EQU 6
CV_GIBIBYTE     EQU 7
CV_TERABYTE     EQU 8
CV_TEBIBYTE     EQU 9
CV_PETABYTE     EQU 10
CV_PEBIBYTE     EQU 11

ICO_MAIN      EQU 100

;Conversion.dlg
IDD_DIALOG						equ 1000
IDC_EdtValue					equ 1001
IDC_LblValue					equ 1002
IDC_CboFrom						equ 1003
IDC_CboTo						equ 1004
IDC_LblFrom						equ 1005
IDC_LblTo						equ 1006
IDC_EdtResult					equ 1007
IDC_LblResult					equ 1008
IDC_BtnExit						equ 1009
IDC_BtnCopy						equ 1010
IDC_BtnSwap                     equ 1011
IDC_BtnReset					equ 1013

; Main Menu 
IDM_MENU       EQU 10000
IDM_FILE_EXIT  EQU 10001
IDM_HELP_ABOUT EQU 10101



.DATA
;------------------------------------------------------------------------------
; Conversion Initialized Data
;------------------------------------------------------------------------------
ClassName           DB 'DLGCLASS',0
AppName             DB 'Data Conversion',0
AboutMsg            DB 'github.com/mrfearless 2026',0
szTooltipsClass     DB 'Tooltips_class32',0

szCueEdtValue       DB "E",0,"n",0,"t",0,"e",0,"r",0," ",0,"a",0," ",0,"v",0,"a",0,"l",0,"u",0,"e",0," ",0,"h",0,"e",0,"r",0,"e",0 
                    DB 0,0,0,0
szCueEdtResult      DB "R",0,"e",0,"s",0,"u",0,"l",0,"t",0," ",0,"i",0,"s",0," ",0
                    DB "s",0,"h",0,"o",0,"w",0,"n",0," ",0,"h",0,"e",0,"r",0,"e",0
                    DB 0,0,0,0

; For Drag & Drop
szUser32dll         DB 'User32.dll',0 
szCMF               DB 'ChangeWindowMessageFilter',0
ChangeWindowMessageFilter ChangeWindowMessageFilter_Ptr 0
szDroppedFilename   DB 512 DUP (0)

ALIGN 4

; From = Row, To = Column
;                  Bits                Bytes               Kilobytes KB       Kibibytes KiB    Megabytes MB       Mebibytes MiB              Gigabytes GB       Gibibytes GiB                 Terabytes TB       Tebibytes TiB                    Petabytes PB          Pebibytes PiB
;                  ------------------- ------------------- ------------------ ---------------- ------------------ -------------------------- ------------------ ----------------------------- ------------------ -------------------------------- --------------------- ----------------------------------  ; From
ConversionTable \                                                                                                                                                                              
            REAL10 1.0,                0.125,              0.000125,          0.0001220703125, 0.000000125,       0.00000011920928955078125, 0.000000000125,    0.00000000011641532182693481, 0.000000000000125, 0.00000000000011368683772161603, 0.000000000000000125, 0.00000000000000011102230246251565  ; Bits
            REAL10 8.0,                1.0,                0.001,             0.0009765625,    0.000001,          0.00000095367431640625,    0.000000001,       0.0000000009313225746154785,  0.000000000001,    0.0000000000009094947017729282,  0.000000000000001,    0.0000000000000008881784197001252   ; Bytes
            REAL10 8000.0,             1000.0,             1.0,               0.9765625,       0.001,             0.00095367431640625,       0.000001,          0.0000009313225746154785,     0.000000001,       0.0000000009094947017729282,     0.000000000001,       0.0000000000008881784197001252      ; Kilobytes KB
            REAL10 8192.0,             1024.0,             1.024,             1.0,             0.001024,          0.0009765625,              0.000001024,       0.00000095367431640625,       0.000000001024,    0.0000000009313225746154785,     0.000000000001024,    0.0000000000009094947017729282      ; Kibibytes KiB
            REAL10 8000000.0,          1000000.0,          1000.0,            976.5625,        1.0,               0.95367431640625,          0.001,             0.0009313225746154785,        0.000001,          0.0000009094947017729282,        0.000000001,          0.0000000008881784197001252         ; Megabytes MB
            REAL10 8388608.0,          1048576.0,          1048.576,          1024.0,          1.048576,          1.0,                       0.001048576,       0.0009765625,                 0.000001048576,    0.00000095367431640625,          0.000000001048576,    0.0000000009313225746154785         ; Mebibytes MiB
            REAL10 8000000000.0,       1000000000.0,       1000000.0,         976562.5,        1000.0,            953.67431640625,           1.0,               0.9313225746154785,           0.001,             0.0009094947017729282,           0.000001,             0.0000008881784197001252            ; Gigabytes GB
            REAL10 8589934592.0,       1073741824.0,       1073741.824,       1048576.0,       1073.741824,       1024.0,                    1.073741824,       1.0,                          0.001073741824,    0.0009765625,                    0.000001073741824,    0.00000095367431640625              ; Gibibytes GB
            REAL10 8000000000000.0,    1000000000000.0,    1000000000.0,      976562500.0,     1000000.0,         953674.31640625,           1000.0,            931.3225746154785,            1.0,               0.9094947017729282,              0.001,                0.0008881784197001252               ; Terabytes TB
            REAL10 8796093022208.0,    1099511627776.0,    1099511627.776,    1073741824.0,    1099511.627776,    1048576.0,                 1099.511627776,    1024.0,                       1.099511627776,    1.0,                             0.001099511627776,    0.0009765625                        ; Tebibytes TiB
            REAL10 8000000000000000.0, 1000000000000000.0, 1000000000000.0,   976562500000.0,  1000000000.0,      953674316.40625,           1000000.0,         931322.5746154785,            1000.0,            909.4947017729282,               1.0,                  0.8881784197001252                  ; Petabytes PB
            REAL10 9007199254740992.0, 1125899906842624.0, 1125899906842.624, 1099511627776.0, 1125899906.842624, 1073741824.0,              1125899.906842624, 1048576.0,                    1125.899906842624, 1024.0,                          1.125899906842624,    1.0                                 ; Pebibytes PiB

ConversionRecordSize    DD (SIZEOF REAL10 * 12)


OriginalEdtValueProc    DD 0

; Strings For Combo Boxes
szBits              DB " Bits",0
szBytes             DB " Bytes",0
szKilobytes         DB " KB Kilobytes",0
szMegabytes         DB " MB Megabytes",0
szGigabytes         DB " GB Gigabytes",0
szTerabytes         DB " TB Terabytes",0
szPetabytes         DB " PB Petabytes",0

szKibibytes         DB " KiB Kibibytes",0
szMebibytes         DB " MiB Mebibytes",0
szGibibytes         DB " GiB Gibibytes",0
szTebibytes         DB " TiB Tebibytes",0
szPebibytes         DB " PiB Pebibytes",0
    
szNull              DB 0,0

; Strings To Check For When Pasting Text
szInstringKB        DB " KB",0
szInstringMB        DB " MB",0
szInstringGB        DB " GB",0
szInstringTB        DB " TB",0
szInstringPB        DB " PB",0

szInstringKiB       DB " KIB",0
szInstringMiB       DB " MIB",0
szInstringGiB       DB " GIB",0
szInstringTiB       DB " TIB",0
szInstringPiB       DB " PIB",0

szInstringBytes     DB " BYTES",0
szInstringKilobytes DB " KILOBYTES",0
szInstringMegabytes DB " MEGABYTES",0
szInstringGigabytes DB " GIGABYTES",0
szInstringTerabytes DB " TERABYTES",0
szInstringPetabytes DB " PETABYTES",0

szInstringKibibytes DB " KIBIBYTES",0
szInstringMebibytes DB " MEBIBYTES",0
szInstringGibibytes DB " GIBIBYTES",0
szInstringTebibytes DB " TEBIBYTES",0
szInstringPebibytes DB " PEBIBYTES",0

; Buffers
szConversionValueBuffer DB 64 DUP (0)
szStrippedValueBuffer   DB 64 DUP (0)
szResultBuffer          DB 64 DUP (0)
szUppercasePastedBuffer DB 64 DUP (0)

CourierNewFont          LOGFONT <-16, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, 0, OUT_TT_PRECIS, 0, PROOF_QUALITY, FIXED_PITCH or FF_MODERN, "Courier New">

bProcessing             DD FALSE ; This is used to prevent changes to edit and combos until we are finishing processing: dropped file or pasted text for example 

.DATA?
;------------------------------------------------------------------------------
; Conversion Uninitialized Data
;------------------------------------------------------------------------------
icc                     INITCOMMONCONTROLSEX <>
hInstance               DD ?
CommandLine             DD ?
hWnd                    DD ?
hMainWindow             DD ?
hIcoMain                DD ?
hDrop                   DD ?

hEdtValue				DD ?
hCboFrom				DD ?
hCboTo					DD ?
hEdtResult				DD ?

hBtnCopy				DD ?
hBtnReset				DD ?
hBtnSwap                DD ?
hBtnExit				DD ?

hToolTip                DD ?



