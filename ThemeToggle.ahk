;@region Setup
;@region Description
/************************************************************************
 * @description A fast Windows Theme toggle with scheduling option.
 * @author Melo (melo@meloprofessional.com)
 * @date 2026/08/19
 * @releasedate 2026/06/02
 * @version 1.2.3.100
 ***********************************************************************/

AppName := "Theme Toggle"
;@Ahk2Exe-Let U_AppName = %A_PriorLine%
AppVersion := "1.2.3.100"
;@Ahk2Exe-Let U_Version = %A_PriorLine%
AppDescription := "A fast Windows Theme toggle with scheduling option."
;@Ahk2Exe-AddResource .\resources\sun.ico, 209
;@Ahk2Exe-AddResource .\resources\moon.ico, 210
;@endregion

;@region TODO
/*
single autostart
shell:startup when compiled is working?
menu autostart?
frosted windows?
*/
;@endregion

;_bkpMode := "AppVersionAndMinutes"

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
A_MenuMaskKey := "vkFF"
Persistent()
SetWorkingDir(A_ScriptDir)
A_AllowMainWindow := 0
A_IconHidden := true
A_MenuMaskKey := "vkFF"
; --- Optimization Settings ---
;ProcessSetPriority("High")
ListLines(False)
KeyHistory(0)
;A_MaxHotkeysPerInterval := 5000
;A_HotkeyInterval := 1000
;@endregion

;@region Includes
#Include *i <_CompilerDirectives>
#Include *i <_Backup>
#Include *i <_SaveSettings>
#Include *i <_Config&Vars>
#Include *i <_HelperFuncs>
#Include *i <_MessageManager>
;#Include *i <_TrayIconHandler>
#Include *i <_Theme>
;#Include *i <_FrostedTheme>
#Include *i <_TitleBar>
#Include *i <_GuiTracker>
;#Include *i <_ModernSlider>
;#Include *i <_Color_Picker_Dialog>
;#Include *i <_HotkeysRecorder>
;#Include *i <_ODColors>
;#Include *i <_OSDCustom>
#Include *i <_AutoUpdater>
#Include *i <_SplashScreen>
;#Include *i <_SplashOSD>
#Include *i <_About>
;#Include *i <_Help>
#Include *i <_Menu>

#Include <Vars_Custom>
#Include <Menu_Custom>
#Include <TaskScheduler>
#Include <TaskScheduleGui>
;@endregion

;@region Instances
OnExit(ExitCleanup)
global hSemaphore := DllCall("CreateSemaphore", "Ptr", 0, "Int", 1, "Int", 1, "Str", "Global\ThemeToggle_Semaphore", "Ptr")
global InstanceExists := (DllCall("GetLastError") == 183)

; Handle incoming arguments immediately
if (A_Args.Length > 0) {

	for arg in A_Args {
		if RegExMatch(arg, "i)^--signal-update-success=(.+)$", &match) {
			return
		}
	}

    arg := StrLower(A_Args[1])

    if (arg == "/check") {
        ; This handles logon calculations
        targetMode := GetCurrentTargetMode() ; Returns 1 for Light, 0 for Dark
        SetTheme(targetMode)
        UpdateTheme()
    } else if (arg == "/light") {
        SetTheme(1)
        UpdateTheme()
    } else if (arg == "/dark") {
        SetTheme(0)
        UpdateTheme()
    }
    
    DllCall("CloseHandle", "Ptr", hSemaphore)
    ExitApp()
}

; Double-check logic to ensure background persistence stays clean 
if (InstanceExists) {
    DllCall("CloseHandle", "Ptr", hSemaphore)
    ExitApp()
}
;@endregion

;@region Startup
if !A_Args.Length {
	if IsSet(SplashScreen) {
	    SplashScreen()
	} else if isSet(SplashScreenOSD) {
		SplashScreenOSD()
	}
}

IsSet(StartMenu) ? StartMenu() : 0
IsSet(Menu_Custom) ? Menu_Custom() : 0
IsSet(StartAutoUpdater) ? StartAutoUpdater() : 0
;@endregion
;@endregion


;@region Main
;throw Error('Message', A_ThisFunc, )
;A_TrayMenu.ClickCount := 2
UpdateIcon()

OnMessage(0x1A, MessageThemeChanged) ; system event
OnMessage(0x404, Toggletheme) ; tray icon user event

MessageThemeChanged(wParam, lParam, msg, hwnd) {
    settingName := (lParam != 0) ? StrGet(lParam) : ""
    if (settingName == "ImmersiveColorSet" || settingName == "ThemeChanged") {
        SetTimer(UpdateIcon, -10)
    }
}

Toggletheme(wParam, lParam, msg, hwnd) {
    if (lParam = 0x201) {
        try {
            currentTheme := GetTheme()
            newTheme := !currentTheme
            SetTheme(newTheme)
            UpdateIcon(newTheme)
            UpdateTheme()
        }
    }
}

SetTheme(mode){
    RegWrite(mode, "REG_DWORD", "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme")
    RegWrite(mode, "REG_DWORD", "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "SystemUsesLightTheme")
}

GetTheme(){
    return RegRead("HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize", "AppsUseLightTheme")
}

/* 
UpdateTheme(){
    DllCall("SendMessageTimeout",
        "Ptr", 0xFFFF,
        "UInt", 0x001A,
        "Ptr", 0,
        "Str", "ImmersiveColorSet",
        "UInt", 0x0002,
        "UInt", 5000,          
        "Ptr*", 0
    )
}
 */

UpdateTheme() {

    static messages := [
        { Msg: 0x031A, LParam: 0 }                     ; WM_THEMECHANGED
      , { Msg: 0x001A, LParam: "ImmersiveColorSet" }  ; WM_SETTINGCHANGE
    ]

    for item in messages {
        DllCall("SendMessageTimeout"
            , "Ptr", 0xFFFF
            , "UInt", item.Msg
            , "Ptr", 0
            , Type(item.LParam) = "String" ? "Str" : "Ptr", item.LParam
            , "UInt", 2
            , "UInt", 5000
            , "Ptr*", 0)
    }
}

UpdateIcon(newTheme := "") {
    if (newTheme == "") {
        newTheme := GetTheme()
    } else {
;        ToolTip("NOT getting")
    }
    mode := (newTheme == 1) ? "sun" : "moon"
    if (A_IsCompiled && mode == "sun"){
        TraySetIcon(A_ScriptFullPath, -209, true)
    } else if (A_IsCompiled && mode == "moon"){
        TraySetIcon(A_ScriptFullPath, -210, true)
    } else {
    TraySetIcon(A_ScriptDir . "\assets\images\" . mode . ".ico",, true)
    }
}


;ShowScheduleGUI()

ExitCleanup(*) {
    if (hSemaphore) {
        DllCall("CloseHandle", "Ptr", hSemaphore)
        global hSemaphore := 0
    }
}
;@endregion
;ShowScheduleGUI()
;^p::Reload()

if IsSet(FirstRun) && FirstRun && !A_Args.Length
    ShowScheduleGUI()