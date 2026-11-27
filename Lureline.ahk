; =====================================================================================
;  Lureline  -  automation helper for the Roblox game "Throw Food For Animals"
;  AutoHotkey v1.1  |  pixel colour + text recognition, keyboard / mouse input only
;  https://github.com/blueerealbusiness-cloud/Lureline
;
;  Features: perfect auto throw, Lucky Throws, walk-path recorder, auto train with x2
;  bubble clicker, Equip Best / Buy Food / Sell routines, catch recognizer + stats,
;  profiles with share codes, multi-account rotation, Discord webhook.
;
;  Default hotkeys: F1 start/stop  F4 pause  F2 reload  F3 exit  F6 capture
;                   F7 cursor info  F8 record walk path
;  Data: %AppData%\Lureline  (Config.ini, Stats.ini, Profiles\, Catches.csv)
; =====================================================================================

#SingleInstance Force
#NoEnv
#Persistent
#MaxThreadsPerHotkey 2
SetWorkingDir, %A_ScriptDir%
SendMode, Input
SetKeyDelay, -1
SetMouseDelay, -1
SetBatchLines, -1
SetTitleMatchMode, 2
CoordMode, Mouse, Screen
CoordMode, Pixel, Screen
CoordMode, ToolTip, Screen

; ----------------------------------------------------------------------------- core state
global AppVersion := "0.3.2", AppStage := "BETA"
global RepoOwner := "blueerealbusiness-cloud", RepoName := "Lureline"
global DataDir := "", SettingsFile := "", StatsFile := "", CatchLog := "", ProfilesDir := ""
global StatCatches := 0, LastCatchText := "", CatchDone := false, CurThrowLucky := false, SessionEnd := 0
global IsPaused := false, BadEdits := {}, NumKeys := {}, StatViewTick := 0
global OcrStatics := 0, OcrEngine := 0, OcrDecoderStatics := 0, OcrMaxDim := 0, OcrState := ""
global HStatSession := 0, HStatCatches := 0, HStatPets := 0, HOcrOut := 0
global ProfileFile := ""
global Cfg := {}, Defs := [], Dirty := false, Loading := false
global Running := false, TestMode := false, RunGen := 0
global RobloxHwnd := 0, TargetHwnd := 0, ClientX := 0, ClientY := 0, ClientW := 0, ClientH := 0
global Points := {}, Routines := [], HeldKeys := {}
global QpcFreq := 0
global CapDC := 0, CapBM := 0, CapOld := 0, CapBits := 0, CapW := 0, CapH := 0
global StatThrows := 0, StatPerfect := 0, StatTimeout := 0, StatFails := 0, StatReps := 0
global StatLucky := 0, LuckyEmpty := false
global StatBonus := 0, StatRoutines := 0, StatStart := 0, LastBonusEst := "", BonusSum := 0
global CurStatus := "Idle", OverlayCount := 0, CursorInfoOn := false
global LastAfk := 0, LastHook := 0, LastTrainRefresh := 0, NeedWalk := false, ConsecFails := 0
global TrainMiss := 0, LastX2Click := 0, LastProgress := 0, StallAlerted := false
global Recording := false, RecSlot := 0, RecEvents := [], RecState := {}, RecArmed := 0
global RecKeys := ["w","a","s","d","Space","LShift","Left","Right","Up","Down","i","o","e"]
global ArmedName := "", ArmedType := ""
global Accounts := [], AccIdx := 0, CurAcc := "", TurnStart := 0

; ----------------------------------------------------------------------------- GUI state
global GuiHwnd := 0, DpiF := A_ScreenDPI / 96
global CtlH := {}, CtlName := {}, CtlKind := {}, CtlSwatch := {}, PointLabels := {}, Actions := {}
global Groups := {}, CurGroup := "", CurView := "", CurCat := ""
global SubPills := {}, SubPillName := {}, CatSubs := {}, NavH := {}
global Skin := {}, Brush := {}, Clr := {}, GY := 0
global HStatus := 0, HStats := 0, HPill := 0, HStart := 0, HRecInfo := 0, HPathChoice := 0, HFeatures := 0
global IntroItems := [], HIntroSum := 0, HLife := 0
global HProfDDL := 0, HSaveBtn := 0, HWinInfo := 0
global WINW := 820, WINH := 760, SIDEW := 198, HEADH := 60, STATUSH := 28
global LX := 222, LW := 205, IX := 435, RH := 32
global TabLines := {}

; ----------------------------------------------------------------------------- settings
; DefAdd(name, ini section, default, scope)   scope g = Settings file (shared), p = profile
DefAdd("StartKey","Hotkeys","F1","g"), DefAdd("ReloadKey","Hotkeys","F2","g"), DefAdd("ExitKey","Hotkeys","F3","g")
DefAdd("CaptureKey","Hotkeys","F6","g"), DefAdd("CursorKey","Hotkeys","F7","g"), DefAdd("RecordKey","Hotkeys","F8","g"), DefAdd("PauseKey","Hotkeys","F4","g")
DefAdd("ActiveProfile","Profiles","Default","g")
DefAdd("AlwaysOnTop","GUI","0","g"), DefAdd("HideOnRun","GUI","0","g"), DefAdd("AutoSave","GUI","1","g")
DefAdd("WindowIndex","GUI","Auto","g"), DefAdd("UpdateMode","GUI","Ask on start","g")
DefAdd("WebhookOn","Misc","0","g"), DefAdd("WebhookURL","Misc","","g"), DefAdd("WebhookMin","Misc","30","g")
DefAdd("WebhookShot","Misc","0","g"), DefAdd("WebhookOnAlert","Misc","1","g"), DefAdd("WebhookPing","Misc","","g")
DefAdd("StallMin","Misc","10","g"), DefAdd("StallRecover","Misc","1","g")
DefAdd("MaxRunMin","Session","0","g"), DefAdd("FinishAction","Session","Nothing","g")
DefAdd("SizeList","Recognizer","Big|Huge|Giant|Gigantic|Massive|Colossal|Titanic|Enormous|Large|Tiny|Small|Mini","g")
DefAdd("RareList","Recognizer","Ruby|Rainbow|Diamond|Gigantic|Colossal","g")
DefAdd("RareNotify","Recognizer","1","g"), DefAdd("RareShot","Recognizer","0","g")
DefAdd("MultiOn","Multi","0","g"), DefAdd("MultiMin","Multi","8","g")
Loop, 4
	DefAdd("Acc" A_Index "On","Multi","0","g"), DefAdd("Acc" A_Index "Profile","Multi","Default","g"), DefAdd("Acc" A_Index "Win","Multi",A_Index,"g")
; profile: general
DefAdd("Mode","General","Throw"), DefAdd("FocusRoblox","General","1"), DefAdd("ShowStatus","General","1")
DefAdd("ClickJiggle","General","1"), DefAdd("KeyHoldMs","General","40"), DefAdd("StartupSeq","General","")
DefAdd("AutoLowerGraphics","General","0"), DefAdd("MaximizeRoblox","General","0")
DefAdd("RoutinesOnStart","Routines","0"), DefAdd("PostRoutineSeq","Routines","")
DefAdd("AntiAfkOn","Misc","1"), DefAdd("AntiAfkMin","Misc","12"), DefAdd("PetRecog","Recognizer","1")
; profile: throw
DefAdd("StartAt","Throw","Base"), DefAdd("ActivePath","Throw","1"), DefAdd("PerfectMode","Throw","Perfect")
DefAdd("MeterClickSeq","Throw","click"), DefAdd("MaxThrows","Throw","0"), DefAdd("MeterTimeout","Throw","15000")
DefAdd("PerfectZonePct","Throw","8"), DefAdd("MarkerColor","Throw","0xFFFFFF"), DefAdd("MarkerTol","Throw","30")
DefAdd("LatencyMs","Throw","35"), DefAdd("MeterColOffset","Throw","4"), DefAdd("TimedDelay","Throw","800")
DefAdd("SkipClickMs","Throw","600"), DefAdd("HudColor","Throw","0xFF9F4D"), DefAdd("HudTol","Throw","40")
DefAdd("HudTimeout","Throw","30000"), DefAdd("LandSettleMs","Throw","1500")
DefAdd("RecoverOnFail","Throw","1"), DefAdd("RecoverySeq","Throw","reset, wait:7000"), DefAdd("MaxFails","Throw","3")
DefAdd("UseLucky","Throw","0"), DefAdd("LuckyCount","Throw","-1"), DefAdd("LuckyWaitMs","Throw","350")
; profile: train
DefAdd("TrainStartSeq","Train","path:To Bar"), DefAdd("TrainActionSeq","Train",""), DefAdd("TrainIntervalMs","Train","150")
DefAdd("TrainRefreshMin","Train","0"), DefAdd("TrainWatch","Train","0"), DefAdd("TrainCheckColor","Train","0xFF0199")
DefAdd("TrainCheckTol","Train","50")
DefAdd("X2On","Train","1"), DefAdd("X2Color","Train","0xC015FF"), DefAdd("X2Tol","Train","60")
DefAdd("X2Step","Train","6"), DefAdd("X2MinPct","Train","5"), DefAdd("X2WhiteMin","Train","225")
DefAdd("X2CheckMs","Train","300")
; profile: routines (1 Equip Best, 2 Buy Food, 3 Sell, 4-6 custom)
global RoutineDefaults := [ ["Equip Best", 1, 5, "click:AnimalsBtn, wait:900, click:EquipBestBtn, wait:700, click:CloseBtn, wait:400"]
	, ["Buy Food", 0, 10, "click:ShopBtn, wait:900, click:BuyFoodBtn, wait:500, click:CloseBtn, wait:400"]
	, ["Sell (stand)", 0, 20, "path:To Sell, wait:1200, click:SellAllBtn, wait:600, click:CloseBtn, wait:400, path:Sell Return"]
	, ["Custom A", 0, 10, ""], ["Custom B", 0, 10, ""], ["Custom C", 0, 10, ""] ]
Loop, 6
{
	_d := RoutineDefaults[A_Index]
	DefAdd("RName" A_Index, "Routine" A_Index, _d[1]), DefAdd("ROn" A_Index, "Routine" A_Index, _d[2])
	DefAdd("RMin" A_Index, "Routine" A_Index, _d[3]), DefAdd("RSeq" A_Index, "Routine" A_Index, _d[4])
}
global PathDefaultNames := ["Base 1", "Base 2", "Base 3", "Base 4", "Base 5", "To Bar", "To Sell", "Sell Return"]
Loop, 8
	DefAdd("PathName" A_Index, "Paths", PathDefaultNames[A_Index]), DefAdd("PathSeq" A_Index, "Paths", "")

; calibration points (per profile): name -> default "fx,fy" (from a 1910x1053 client, approximate)
global PointDefaults := {MeterTop: "", MeterBottom: "", LuckyBtn: "", HudCheck: "0.95393,0.50332"
	, AnimalsBtn: "0.95393,0.50332", EquipBestBtn: "", CloseBtn: "", ShopBtn: "0.04188,0.57930"
	, BuyFoodBtn: "", SellAllBtn: "", TrainCheck: "", X2TL: "", X2BR: ""
	, Custom1: "", Custom2: "", Custom3: "", Custom4: ""
	, CatchTL: "0.00000,0.55000", CatchBR: "1.00000,0.97000"}

; ----------------------------------------------------------------------------- startup
DllCall("QueryPerformanceFrequency", "Int64*", QpcFreq)
if (!QpcFreq)
	QpcFreq := 10000000
DllCall("winmm\timeBeginPeriod", "UInt", 1)
OnExit("CleanUp")

InitStorage()
InitProfiles()
LoadGlobal()
LoadProfileData(Cfg.ActiveProfile)
SyncRoutines()
SetupHotkeys()
BuildGui()
SetTimer, StatusTick, 250
IniRead, _lastVer, %SettingsFile%, Meta, LastVersion, __NONE__
if (_lastVer != AppVersion)
{
	IniWrite, %AppVersion%, %SettingsFile%, Meta, LastVersion
	if (_lastVer != "__NONE__")
		ShowWhatsNew(_lastVer)
}
if (Cfg.UpdateMode != "Off")
	SetTimer, CheckUpdateAuto, -2500

Menu, Tray, Tip, Lureline v%AppVersion%
Menu, Tray, Add, Show Lureline, ShowGui
Menu, Tray, Default, Show Lureline

return

ShowGui:
Gui, 1:Show
return

DefAdd(name, sec, def, scope := "p") {
	Defs.Push([name, sec, def, scope])
	if (RegExMatch(def, "^-?\d+$") && !InStr(name, "Key"))
		NumKeys[name] := 1
}

; =====================================================================================
;                                  SETTINGS / PROFILES
; =====================================================================================
InitProfiles() {
	if (!InStr(FileExist(ProfilesDir), "D"))
		FileCreateDir, %ProfilesDir%
	; v1 kept everything in Lureline_Settings.ini -> becomes the Default profile
	if (!FileExist(ProfilesDir "\Default.ini"))
	{
		if (FileExist(SettingsFile))
			FileCopy, %SettingsFile%, %ProfilesDir%\Default.ini
		else
			FileAppend, [General]`n, %ProfilesDir%\Default.ini
	}
}

LoadGlobal() {
	for i, d in Defs
	{
		if (d[4] != "g")
			continue
		IniRead, v, %SettingsFile%, % d[2], % d[1], __MISSING__
		Cfg[d[1]] := (v = "__MISSING__") ? d[3] : v
	}
	if (!FileExist(ProfilesDir "\" Cfg.ActiveProfile ".ini"))
		Cfg.ActiveProfile := "Default"
}

LoadProfileData(name) {
	Cfg.ActiveProfile := name
	ProfileFile := ProfilesDir "\" name ".ini"
	for i, d in Defs
	{
		if (d[4] != "p")
			continue
		IniRead, v, %ProfileFile%, % d[2], % d[1], __MISSING__
		Cfg[d[1]] := (v = "__MISSING__") ? d[3] : v
	}
	for pname, def in PointDefaults
	{
		IniRead, v, %ProfileFile%, Points, %pname%, __MISSING__
		Points[pname] := ParsePoint((v = "__MISSING__") ? def : v)
	}
}

SaveGlobal() {
	for i, d in Defs
	{
		if (d[4] != "g")
			continue
		v := Cfg[d[1]]
		IniWrite, %v%, %SettingsFile%, % d[2], % d[1]
	}
}

SaveSettings(backup := true) {
	if (backup && FileExist(ProfileFile))
		FileCopy, %ProfileFile%, %ProfileFile%.bak, 1
	SaveGlobal()
	for i, d in Defs
	{
		if (d[4] != "p")
			continue
		v := Cfg[d[1]]
		IniWrite, %v%, %ProfileFile%, % d[2], % d[1]
	}
	for pname, p in Points
	{
		v := IsObject(p) ? Format("{:.5f},{:.5f}", p[1], p[2]) : ""
		IniWrite, %v%, %ProfileFile%, Points, %pname%
	}
	SetDirty(false)
}

MarkChanged() {
	if (Loading)
		return
	if (Cfg.AutoSave)
		SetTimer, AutoSaveTick, -700
	else
		SetDirty(true)
}

AutoSaveTick:
SaveSettings()
return

SetDirty(d) {
	Dirty := d
	if (HSaveBtn)
		GuiControl, 1:, %HSaveBtn%, % d ? "Save •" : "Save"
}

ProfileList() {
	s := ""
	Loop, Files, %ProfilesDir%\*.ini
		s .= (s = "" ? "" : "`n") SubStr(A_LoopFileName, 1, -4)
	Sort, s
	return StrReplace(s, "`n", "|")
}

SwitchProfile(name, refreshGui := true) {
	if (name = "" || !FileExist(ProfilesDir "\" name ".ini"))
		return false
	Loading := true
	LoadProfileData(name)
	SaveGlobal()
	if (refreshGui && GuiHwnd)
		RefreshAllControls()
	Loading := false
	SyncRoutines()
	SetDirty(false)
	if (HPill)
		SetRunVisual(Running)
	return true
}

SyncRoutines() {
	Loop, 6
	{
		if (!IsObject(Routines[A_Index]))
			Routines[A_Index] := {Last: A_TickCount}
		Routines[A_Index].Name := Cfg["RName" A_Index]
		Routines[A_Index].On := Cfg["ROn" A_Index]
		Routines[A_Index].Min := Cfg["RMin" A_Index]
		Routines[A_Index].Seq := Cfg["RSeq" A_Index]
	}
}

SetupHotkeys() {
	for i, hk in [["StartKey","ToggleRun"],["ReloadKey","ReloadScript"],["ExitKey","ExitScript"],["CaptureKey","CaptureHotkey"],["CursorKey","ToggleCursorInfo"],["RecordKey","RecordHotkey"],["PauseKey","PauseHotkey"]]
	{
		k := Cfg[hk[1]]
		if (k = "")
			continue
		Hotkey, % "$" k, % hk[2], UseErrorLevel
		if (ErrorLevel)
			MsgBox, 48, Lureline, % "Invalid hotkey for " hk[1] ": " k
	}
}

ParsePoint(s) {
	s := Trim(s)
	if (s = "")
		return ""
	p := StrSplit(s, ",")
	if (p.Length() < 2 || p[1] = "" || p[2] = "")
		return ""
	return [p[1] + 0.0, p[2] + 0.0]
}

PtText(name) {
	p := Points[name]
	if (!IsObject(p))
		return "not set"
	return Format("{:.1f}%  ,  {:.1f}%", p[1] * 100, p[2] * 100)
}

; ---------------------------------------------------------------- profile actions
ProfNew() {
	InputBox, name, Lureline, New profile name (starts with default settings):, , 320, 140
	if (ErrorLevel)
		return
	name := CleanName(name)
	if (name = "")
		return
	f := ProfilesDir "\" name ".ini"
	if (FileExist(f))
	{
		MsgBox, 48, Lureline, A profile with that name already exists.
		return
	}
	SaveIfDirty()
	FileAppend, [General]`n, %f%
	RefreshProfileLists()
	SwitchProfile(name)
	SaveSettings(false)
	RefreshProfileLists()
}

ProfDup() {
	InputBox, name, Lureline, % "Duplicate """ Cfg.ActiveProfile """ as:", , 320, 140, , , , , % Cfg.ActiveProfile " copy"
	if (ErrorLevel)
		return
	name := CleanName(name)
	if (name = "" || FileExist(ProfilesDir "\" name ".ini"))
		return
	SaveSettings()
	FileCopy, %ProfileFile%, %ProfilesDir%\%name%.ini
	SwitchProfile(name)
	RefreshProfileLists()
}

ProfDel() {
	name := Cfg.ActiveProfile
	if (name = "Default")
	{
		MsgBox, 48, Lureline, The Default profile cannot be deleted.
		return
	}
	MsgBox, 0x34, Lureline, Delete profile "%name%"?
	IfMsgBox, No
		return
	FileDelete, %ProfilesDir%\%name%.ini
	FileDelete, %ProfilesDir%\%name%.ini.bak
	SwitchProfile("Default")
	RefreshProfileLists()
}

ProfRevert() {
	bak := ProfileFile ".bak"
	if (!FileExist(bak))
	{
		FlashTip("Nothing to revert yet")
		return
	}
	FileCopy, %bak%, %ProfileFile%, 1
	SwitchProfile(Cfg.ActiveProfile)
	FlashTip("Reverted to the previous save")
}

ProfCopyCode() {
	SaveSettings(false)
	FileRead, txt, %ProfileFile%
	Clipboard := "LL1:" B64Enc(txt)
	FlashTip("Share code copied - anyone can import it via ⋯ > Import share code")
}

ImportCode() {
	code := Trim(Clipboard)
	if (!RegExMatch(code, "^(?:LL1|DF2):([A-Za-z0-9+/=]+)$", m))
	{
		MsgBox, 48, Lureline, The clipboard does not contain a Lureline share code.`nCopy the code first, then choose Import again.
		return
	}
	txt := B64Dec(m1)
	if (!InStr(txt, "["))
	{
		MsgBox, 48, Lureline, That share code is damaged or incomplete.
		return
	}
	InputBox, name, Lureline, Save the imported profile as:, , 320, 140, , , , , Imported
	if (ErrorLevel)
		return
	name := CleanName(name)
	if (name = "")
		return
	f := ProfilesDir "\" name ".ini"
	FileDelete, %f%
	FileAppend, %txt%, %f%
	SaveIfDirty()
	SwitchProfile(name)
	RefreshProfileLists()
	FlashTip("Imported profile " name)
}

OnProfileSelect(CtrlHwnd := "", GuiEvent := "", EventInfo := "", ErrLvl := "") {
	GuiControlGet, name, 1:, %CtrlHwnd%
	if (Running)
	{
		GuiControl, 1:ChooseString, %CtrlHwnd%, % Cfg.ActiveProfile
		FlashTip("Stop the macro before switching profiles")
		return
	}
	if (name = Cfg.ActiveProfile)
		return
	SaveIfDirty()
	SwitchProfile(name)
}

SaveIfDirty() {
	if (!Dirty)
		return
	MsgBox, 0x24, Lureline, % "Save changes to profile """ Cfg.ActiveProfile """ first?"
	IfMsgBox, Yes
		SaveSettings()
}

CleanName(s) {
	return Trim(RegExReplace(s, "[\\/:*?""<>|]"))
}

B64Enc(str) {
	n := StrPut(str, "UTF-8") - 1
	VarSetCapacity(buf, n + 1, 0)
	StrPut(str, &buf, "UTF-8")
	DllCall("crypt32\CryptBinaryToStringW", "Ptr", &buf, "UInt", n, "UInt", 0x40000001, "Ptr", 0, "UInt*", sz)
	VarSetCapacity(out, sz * 2 + 2, 0)
	DllCall("crypt32\CryptBinaryToStringW", "Ptr", &buf, "UInt", n, "UInt", 0x40000001, "Ptr", &out, "UInt*", sz)
	return StrGet(&out, "UTF-16")
}

B64Dec(b64) {
	sz := 0
	DllCall("crypt32\CryptStringToBinaryW", "WStr", b64, "UInt", 0, "UInt", 0x1, "Ptr", 0, "UInt*", sz, "Ptr", 0, "Ptr", 0)
	if (!sz)
		return ""
	VarSetCapacity(buf, sz + 2, 0)
	DllCall("crypt32\CryptStringToBinaryW", "WStr", b64, "UInt", 0, "UInt", 0x1, "Ptr", &buf, "UInt*", sz, "Ptr", 0, "Ptr", 0)
	return StrGet(&buf, sz, "UTF-8")
}

; =====================================================================================
;                                   GUI  -  THEME HELPERS
; =====================================================================================
RgbToBgr(hex) {
	n := "0x" RegExReplace(Trim(hex), "i)^(0x|#)")
	n += 0
	return ((n & 0xFF) << 16) | (n & 0xFF00) | ((n >> 16) & 0xFF)
}

HexNo0x(c) {
	c := RegExReplace(Trim(c), "i)^(0x|#)")
	return (StrLen(c) = 6) ? c : "000000"
}

Paint(h, bgKey, fg) {
	Skin[h + 0] := {brush: Brush[bgKey], text: RgbToBgr(fg), bk: RgbToBgr(Clr[bgKey])}
}

Redraw(h) {
	DllCall("InvalidateRect", "Ptr", h, "Ptr", 0, "Int", 1)
}

ShapeRound(h, w, ht, r) {
	rgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", Round(w * DpiF) + 1, "Int", Round(ht * DpiF) + 1
		, "Int", Round(r * 2 * DpiF), "Int", Round(r * 2 * DpiF), "Ptr")
	DllCall("SetWindowRgn", "Ptr", h, "Ptr", rgn, "Int", true)
}

DarkCtl(h) {
	DllCall("uxtheme\SetWindowTheme", "Ptr", h, "WStr", "DarkMode_CFD", "Ptr", 0)
}

ShowCtl(h, show) {
	DllCall("ShowWindow", "Ptr", h, "Int", show ? 8 : 0)
}

OnPaintStatic(wParam, lParam, msg, hwnd) {
	if ((hwnd + 0) != (GuiHwnd + 0))
		return
	DllCall("SetBkMode", "Ptr", wParam, "Int", 1)
	k := lParam + 0
	if (Skin.HasKey(k))
	{
		e := Skin[k]
		DllCall("SetTextColor", "Ptr", wParam, "UInt", e.text)
		DllCall("SetBkColor", "Ptr", wParam, "UInt", e.bk)
		return e.brush
	}
	DllCall("SetTextColor", "Ptr", wParam, "UInt", RgbToBgr(Clr.label))
	DllCall("SetBkColor", "Ptr", wParam, "UInt", RgbToBgr(Clr.bg))
	return Brush.bg
}

OnPaintEdit(wParam, lParam, msg, hwnd) {
	if ((hwnd + 0) != (GuiHwnd + 0))
		return
	DllCall("SetTextColor", "Ptr", wParam, "UInt", BadEdits.HasKey(lParam + 0) ? RgbToBgr(Clr.red) : RgbToBgr(Clr.text))
	DllCall("SetBkColor", "Ptr", wParam, "UInt", RgbToBgr(Clr.input))
	return Brush.input
}

; =====================================================================================
;                                   GUI  -  BUILDERS
; =====================================================================================
UiBegin(cat, sub) {
	CurGroup := cat "|" sub
	if (!Groups.HasKey(CurGroup))
		Groups[CurGroup] := []
	GY := HEADH + 50
}

UiPush(h) {
	Groups[CurGroup].Push(h)
}

UiTitle(text, desc := "", descH := 34) {
	Gui, 1:Font, s12 Bold, Segoe UI
	Gui, 1:Add, Text, x%LX% y%GY% w560 h24 Hwndh, %text%
	Paint(h, "bg", Clr.text), UiPush(h)
	GY += 26
	Gui, 1:Font, s9 Norm, Segoe UI
	if (desc != "")
	{
		Gui, 1:Add, Text, x%LX% y%GY% w565 h%descH% Hwndh, %desc%
		Paint(h, "bg", Clr.muted), UiPush(h)
		GY += descH + 6
	}
	else
		GY += 8
}

UiLabel(text, x := "", w := "") {
	x := (x = "") ? LX : x, w := (w = "") ? LW : w
	Gui, 1:Font, s9 Norm, Segoe UI
	Gui, 1:Add, Text, x%x% y%GY% w%w% h24 +0x200 Hwndh, %text%
	Paint(h, "bg", Clr.label), UiPush(h)
	return h
}

UiRegister(h, name, kind) {
	CtlH[name] := h, CtlName[h + 0] := name, CtlKind[name] := kind
}

UiHint(hint, advance := true) {
	if (!advance)
		return
	if (hint = "")
	{
		GY += RH
		return
	}
	hy := GY + 26
	Gui, 1:Font, s8 Norm, Segoe UI
	Gui, 1:Add, Text, x%LX% y%hy% w565 h15 Hwndh, %hint%
	Gui, 1:Font, s9 Norm, Segoe UI
	Paint(h, "bg", Clr.hint), UiPush(h)
	GY += 46
}

UiEdit(name, label, w := 345, hint := "") {
	UiLabel(label)
	v := Cfg[name]
	Gui, 1:Add, Edit, x%IX% y%GY% w%w% h24 -Multi Hwndh gOnEdit, %v%
	DarkCtl(h), UiPush(h), UiRegister(h, name, "edit")
	UiHint(hint)
	return h
}

UiToggle(name, label, x := "", advance := true, hint := "") {
	if (label != "")
		UiLabel(label)
	x := (x = "") ? IX : x
	Gui, 1:Font, s8 Bold, Segoe UI
	Gui, 1:Add, Text, x%x% y%GY% w56 h24 Center +0x200 Hwndh gOnClick, OFF
	Gui, 1:Font, s9 Norm, Segoe UI
	ShapeRound(h, 56, 24, 12), UiPush(h), UiRegister(h, name, "toggle")
	Actions[h + 0] := {t: "toggle", name: name}
	SetToggle(h, Cfg[name])
	UiHint(hint, advance)
	return h
}

SetToggle(h, on) {
	if (on)
		Paint(h, "green", "FFFFFF")
	else
		Paint(h, "border", Clr.muted)
	GuiControl, 1:, %h%, % on ? "ON" : "OFF"
	Redraw(h)
}

UiChoice(name, label, list, w := 220, alt := false, x := "", advance := true, hint := "") {
	if (label != "")
		UiLabel(label)
	x := (x = "") ? IX : x
	opt := alt ? "AltSubmit" : ""
	Gui, 1:Add, DropDownList, x%x% y%GY% w%w% %opt% Hwndh gOnEdit, %list%
	DarkCtl(h), UiPush(h), UiRegister(h, name, alt ? "choiceAlt" : "choice")
	if (alt)
		GuiControl, 1:Choose, %h%, % Cfg[name]
	else
		GuiControl, 1:ChooseString, %h%, % Cfg[name]
	UiHint(hint, advance)
	return h
}

UiColor(name, label, hint := "") {
	UiLabel(label)
	v := Cfg[name]
	Gui, 1:Add, Edit, x%IX% y%GY% w100 h24 -Multi Hwndh gOnEdit, %v%
	DarkCtl(h), UiPush(h), UiRegister(h, name, "edit")
	sx := IX + 108
	c := HexNo0x(v)
	Gui, 1:Add, Progress, x%sx% y%GY% w34 h24 Hwnds Background%c%, 0
	UiPush(s), CtlSwatch[name] := s
	UiSmallBtn("Pick  (" Cfg.CaptureKey ")", {t: "arm", name: name, kind: "Color"}, IX + 150, 110)
	UiHint(hint)
}

UiPoint(name, label, hint := "") {
	UiLabel(label)
	Gui, 1:Add, Text, x%IX% y%GY% w140 h24 +0x200 Hwndh, % PtText(name)
	UiPush(h)
	if (!PointLabels.HasKey(name))
		PointLabels[name] := []
	PointLabels[name].Push(h)
	Paint(h, "bg", IsObject(Points[name]) ? Clr.text : Clr.amber)
	UiSmallBtn("Set  (" Cfg.CaptureKey ")", {t: "arm", name: name, kind: "Point"}, IX + 146, 96)
	UiSmallBtn("Clear", {t: "clear", name: name}, IX + 248, 60)
	UiHint(hint)
}

UiSmallBtn(text, act, x, w, y := "") {
	y := (y = "") ? GY : y
	Gui, 1:Font, s8 Bold, Segoe UI
	Gui, 1:Add, Text, x%x% y%y% w%w% h24 Center +0x200 Hwndh gOnClick, %text%
	Gui, 1:Font, s9 Norm, Segoe UI
	Paint(h, "card", Clr.accent), ShapeRound(h, w, 24, 7)
	if (CurGroup != "")
		UiPush(h)
	Actions[h + 0] := act
	return h
}

; full-size action button; row := true advances GY
UiButton(text, act, x := "", w := 180, row := true, style := "card") {
	if (x = "")
		x := LX
	Gui, 1:Font, s9 Bold, Segoe UI
	Gui, 1:Add, Text, x%x% y%GY% w%w% h30 Center +0x200 Hwndh gOnClick, %text%
	Gui, 1:Font, s9 Norm, Segoe UI
	if (style = "accent")
		Paint(h, "accent", "0B1220")
	else
		Paint(h, "card", Clr.accent)
	ShapeRound(h, w, 30, 8), UiPush(h)
	Actions[h + 0] := act
	if (row)
		GY += 38
	return h
}

UiInfo(text, ht := 60, color := "") {
	Gui, 1:Font, s9 Norm, Segoe UI
	Gui, 1:Add, Text, x%LX% y%GY% w565 h%ht% Hwndh, %text%
	Paint(h, "bg", (color = "") ? Clr.muted : color), UiPush(h)
	GY += ht + 4
	return h
}

UiHeader(text) {
	GY += 4
	Gui, 1:Font, s8 Bold, Segoe UI
	Gui, 1:Add, Text, x%LX% y%GY% w565 h16 Hwndh, %text%
	Gui, 1:Font, s9 Norm, Segoe UI
	Paint(h, "bg", Clr.accent), UiPush(h)
	GY += 22
}

UiBox(text, ht, mono := false) {
	if (mono)
		Gui, 1:Font, s9 Norm, Consolas
	Gui, 1:Add, Edit, x%LX% y%GY% w565 h%ht% ReadOnly Multi -E0x200 +VScroll Hwndh, %text%
	Gui, 1:Font, s9 Norm, Segoe UI
	Paint(h, "input", Clr.text), DarkCtl(h), UiPush(h)
	GY += ht + 8
	return h
}

; =====================================================================================
;                                     GUI  -  LAYOUT
; =====================================================================================
BuildGui() {
	Clr := {bg: "0F1A17", side: "0B1412", panel: "13231F", card: "1C302A", input: "09120F", border: "26433C"
		, text: "E8F1EC", label: "A9C7BB", muted: "6F8F84", hint: "5E8076", accent: "F5A524", ink: "1A1204"
		, green: "34D399", red: "F87171", amber: "FBBF24"}
	for k, v in Clr
		Brush[k] := DllCall("CreateSolidBrush", "UInt", RgbToBgr(v), "Ptr")
	OnMessage(0x138, "OnPaintStatic")
	OnMessage(0x133, "OnPaintEdit")
	OnMessage(0x134, "OnPaintEdit")

	Gui, 1:New, +HwndGuiHwnd -MaximizeBox +0x02000000, Lureline
	GuiHwnd := GuiHwnd
	Gui, 1:Color, % Clr.bg, % Clr.bg
	Gui, 1:Margin, 0, 0
	CurGroup := ""

	; ---- top strip: brand, profile, start
	Gui, 1:Add, Text, x0 y0 w%WINW% h%HEADH% Hwndh
	Paint(h, "panel", Clr.text)
	Gui, 1:Font, s16 Bold, Segoe UI
	Gui, 1:Add, Text, x18 y7 w240 h30 Hwndh, 🦊 Lureline
	Paint(h, "panel", Clr.accent)
	Gui, 1:Font, s8 Norm, Segoe UI
	Gui, 1:Add, Text, x21 y37 w290 h16 Hwndh, % "Throw Food For Animals helper  ·  " AppStage " " AppVersion
	Paint(h, "panel", Clr.muted)
	Gui, 1:Font, s9 Norm, Segoe UI
	Gui, 1:Add, Text, x318 y17 w52 h26 +0x200 Right Hwndh, Profile
	Paint(h, "panel", Clr.label)
	Gui, 1:Add, DropDownList, x378 y17 w150 Hwndh gOnProfileSelect, % ProfileList()
	HProfDDL := h, DarkCtl(h)
	GuiControl, 1:ChooseString, %h%, % Cfg.ActiveProfile
	Gui, 1:Font, s9 Bold, Segoe UI
	Gui, 1:Add, Text, x536 y16 w72 h28 Center +0x200 Hwndh gOnClick, Save
	HSaveBtn := h, Paint(h, "card", Clr.accent), ShapeRound(h, 72, 28, 6)
	Actions[h + 0] := {t: "func", fn: "SaveFromGui"}
	Gui, 1:Font, s11 Bold, Segoe UI
	Gui, 1:Add, Text, x612 y16 w36 h28 Center +0x200 Hwndh gOnClick, ⋯
	Paint(h, "card", Clr.text), ShapeRound(h, 36, 28, 6)
	Actions[h + 0] := {t: "func", fn: "ShowProfileMenu"}
	sx := WINW - 146
	Gui, 1:Font, s10 Bold, Segoe UI
	Gui, 1:Add, Text, x%sx% y12 w128 h36 Center +0x200 Hwndh gOnClick, % "▶  Start"
	HStart := h, ShapeRound(h, 128, 36, 18)
	Actions[h + 0] := {t: "label", l: "ToggleRun"}
	BuildProfileMenu()

	; ---- sidebar
	sh := WINH - HEADH - STATUSH
	Gui, 1:Add, Text, x0 y%HEADH% w%SIDEW% h%sh% Hwndh
	Paint(h, "side", Clr.text)
	Gui, 1:Add, Text, x%SIDEW% y%HEADH% w1 h%sh% Hwndh
	Paint(h, "border", Clr.text)
	navs := [ ["Intro", "🧭   Start here", ["Checklist", "How it works"]]
		, ["Home", "🏡   Dashboard", ["Overview", "Hotkeys"]]
		, ["Stats", "📈   Stats", ["Overview", "Catches", "Pets", "Recognizer"]]
		, ["Throw", "🥕   Auto Throw", ["General", "Meter", "Lucky", "Landing"]]
		, ["Train", "🏋   Auto Train", ["General", "x2 Bonus"]]
		, ["Equip", "🐾   Equip Best", ["Settings", "Positions"]]
		, ["Food", "🧺   Buy Food", ["Settings", "Positions"]]
		, ["Sell", "🪙   Auto Sell", ["Settings", "Positions"]]
		, ["Paths", "🗺   Walk Paths", ["Slots", "How to record"]]
		, ["Custom", "🔧   Custom", ["Routine A", "Routine B", "Routine C", "Positions"]]
		, ["Webhook", "📣   Discord", ["Settings", "Alerts"]]
		, ["Accounts", "🔁   Accounts", ["Rotation", "Windows"]]
		, ["Settings", "🛠   Settings", ["General", "Interface", "Session", "Tools"]]
		, ["Help", "📘   Help", ["Guide", "Sequences", "Changelog"]] ]
	ny := HEADH + 12
	for i, n in navs
	{
		cat := n[1]
		CatSubs[cat] := n[3]
		Gui, 1:Font, s10 Norm, Segoe UI
		Gui, 1:Add, Text, x10 y%ny% w178 h32 +0x200 Hwndh gOnClick, % "   " n[2]
		Paint(h, "side", Clr.label), ShapeRound(h, 178, 32, 16)
		NavH[cat] := h, Actions[h + 0] := {t: "nav", cat: cat}
		ny += 37
	}
	Gui, 1:Font, s8 Norm, Segoe UI
	fy := WINH - STATUSH - 44
	Gui, 1:Add, Text, x18 y%fy% w172 h34 Hwndh, % Cfg.StartKey " start/stop  ·  " Cfg.PauseKey " pause`n" Cfg.CaptureKey " capture  ·  " Cfg.RecordKey " record path"
	Paint(h, "side", Clr.muted)

	; ---- underlined sub-tabs
	ty := HEADH + 10
	for cat, subs in CatSubs
	{
		SubPills[cat] := [], TabLines[cat] := []
		px := LX
		for j, sub in subs
		{
			w := 18 + StrLen(sub) * 7
			Gui, 1:Font, s9 Bold, Segoe UI
			Gui, 1:Add, Text, x%px% y%ty% w%w% h24 Center +0x200 Hwndh gOnClick, %sub%
			Paint(h, "bg", Clr.muted), ShowCtl(h, 0)
			SubPills[cat].Push(h), SubPillName[h + 0] := sub
			Actions[h + 0] := {t: "sub", cat: cat, sub: sub}
			ly := ty + 25
			Gui, 1:Add, Text, x%px% y%ly% w%w% h3 Hwndh
			Paint(h, "accent", Clr.text), ShowCtl(h, 0)
			TabLines[cat].Push(h)
			px += w + 14
		}
	}
	ly := ty + 29, baseW := WINW - LX - 18
	Gui, 1:Add, Text, x%LX% y%ly% w%baseW% h1 Hwndh
	Paint(h, "border", Clr.text)
	Gui, 1:Font, s9 Norm, Segoe UI

	; ---- status bar
	by := WINH - STATUSH, sy2 := by + 5
	Gui, 1:Add, Text, x0 y%by% w%WINW% h%STATUSH% Hwndh
	Paint(h, "panel", Clr.text)
	Gui, 1:Add, Text, x14 y%sy2% w500 h18 Hwndh, Ready
	HStatus := h, Paint(h, "panel", Clr.label)
	px := WINW - 300
	Gui, 1:Add, Text, x%px% y%sy2% w286 h18 Right Hwndh, -
	HPill := h, Paint(h, "panel", Clr.muted)

	BuildContent()

	for key, lst in Groups
		for i, h in lst
			ShowCtl(h, 0)

	DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", GuiHwnd, "Int", 20, "Int*", 1, "Int", 4)
	DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", GuiHwnd, "Int", 19, "Int*", 1, "Int", 4)
	DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", GuiHwnd, "Int", 35, "UInt*", RgbToBgr(Clr.panel), "Int", 4)
	DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", GuiHwnd, "Int", 36, "UInt*", RgbToBgr(Clr.text), "Int", 4)
	if (Cfg.AlwaysOnTop)
		Gui, 1:+AlwaysOnTop
	Gui, 1:Show, w%WINW% h%WINH%, % "Lureline " AppStage " " AppVersion
	SetRunVisual(false)
	ShowView("Intro")
}

BuildProfileMenu() {
	Menu, ProfMenu, Add, New profile..., MenuProfNew
	Menu, ProfMenu, Add, Duplicate profile..., MenuProfDup
	Menu, ProfMenu, Add, Delete profile, MenuProfDel
	Menu, ProfMenu, Add
	Menu, ProfMenu, Add, Copy share code, MenuProfCopy
	Menu, ProfMenu, Add, Import share code from clipboard, MenuProfImport
	Menu, ProfMenu, Add
	Menu, ProfMenu, Add, Undo last save, MenuProfRevert
	Menu, ProfMenu, Add, Auto-save changes, MenuAutoSave
	Menu, ProfMenu, Add
	Menu, ProfMenu, Add, Open data folder, MenuDataFolder
	SetAutoSaveVisual()
}

ShowProfileMenu() {
	Menu, ProfMenu, Show
}

MenuProfNew:
ProfNew()
return
MenuProfDup:
ProfDup()
return
MenuProfDel:
ProfDel()
return
MenuProfCopy:
ProfCopyCode()
return
MenuProfImport:
ImportCode()
return
MenuProfRevert:
ProfRevert()
return
MenuAutoSave:
ToggleAutoSave()
return
MenuDataFolder:
OpenDataFolder()
return

BuildContent() {
	; ------------------------------------------------------------ INTRO
	UiBegin("Intro", "Checklist")
	UiTitle("Welcome to Lureline 👋", "Green = done, red = still needed for your current mode, grey = feature is off. Press Go to jump to the right place. This page opens every time you start Lureline.", 34)
	Gui, 1:Font, s9 Bold, Segoe UI
	Gui, 1:Add, Text, x%LX% y%GY% w565 h20 Hwndh, -
	HIntroSum := h, Paint(h, "bg", Clr.amber), UiPush(h)
	GY += 30
	items := [ ["Throw meter (top + bottom)", "Auto Throw > Meter. Stand on the throw zone so the meter shows, then set both points.", "ChkMeter", "Throw", "Meter", "Throw"]
		, ["HUD check pixel + colour", "Auto Throw > Landing. Lets the script know when you have landed after a throw.", "ChkHud", "Throw", "Landing", "Throw"]
		, ["Walk path to the throw zone", "Walk Paths. Record the walk from your landing spot to the throw zone (F8).", "ChkPath", "Paths", "Slots", "Throw"]
		, ["Lucky Throw button", "Only needed when Lucky Throws are switched on.", "ChkLucky", "Throw", "Lucky", "Throw"]
		, ["Path to the pull-up bar", "Every path used in the Auto Train start sequence must be recorded (default: To Bar).", "ChkTrain", "Paths", "Slots", "Train"]
		, ["STOP button pixel", "Only needed when 'Watch the STOP button' is switched on.", "ChkTrainWatch", "Train", "General", "Train"]
		, ["Equip Best buttons", "Only when Auto Equip Best is on: Animals, EQUIP BEST and Close buttons.", "ChkEquip", "Equip", "Positions", "All"]
		, ["Buy Food buttons", "Only when Auto Buy Food is on: Shop, Buy and Close buttons.", "ChkFood", "Food", "Positions", "All"]
		, ["Sell button + sell paths", "Only when Auto Sell is on: Sell-all button plus 'To Sell' and 'Sell Return' paths.", "ChkSell", "Sell", "Positions", "All"]
		, ["Text recognition (OCR) for catches", "Only when the catch recognizer is on (Stats > Recognizer). Needs Windows 10 or 11.", "ChkOcr", "Stats", "Recognizer", "Throw"]
		, ["Roblox is running", "Open Roblox (windowed or fullscreen) before you press Start.", "ChkRoblox", "Accounts", "Windows", "All"] ]
	for i, it in items
	{
		Gui, 1:Font, s12 Bold, Segoe UI
		Gui, 1:Add, Text, x%LX% y%GY% w28 h22 Center Hwndh, –
		Paint(h, "bg", Clr.muted), UiPush(h)
		IntroItems.Push({h: h, fn: it[3], modes: it[6], label: it[1]})
		tx := LX + 36
		Gui, 1:Font, s9 Bold, Segoe UI
		Gui, 1:Add, Text, x%tx% y%GY% w440 h18 Hwndh, % it[1]
		Paint(h, "bg", Clr.text), UiPush(h)
		hy := GY + 18
		Gui, 1:Font, s8 Norm, Segoe UI
		Gui, 1:Add, Text, x%tx% y%hy% w440 h15 Hwndh, % it[2]
		Paint(h, "bg", Clr.hint), UiPush(h)
		UiSmallBtn("Go  ›", {t: "func", fn: "IntroGo", arg: [it[4], it[5]]}, LX + 505, 60)
		GY += 42
	}

	UiBegin("Intro", "How it works")
	UiTitle("How Lureline works")
	UiBox("FIRST TIME SETUP (about 5 minutes)`r`n"
		. "1. Start Roblox and join Throw Food For Animals.`r`n"
		. "2. Home: choose the Mode - Throw (farm animals), Train (pull-up bar) or Idle (only timed routines).`r`n"
		. "3. Work through the red items on the Checklist. Every 'Set' button works the same way: click it, hover the spot in Roblox, press " Cfg.CaptureKey ".`r`n"
		. "4. Record your walk path: land after a throw, press " Cfg.RecordKey ", walk to the throw zone, press " Cfg.RecordKey " again.`r`n"
		. "5. Use the Test buttons (Test meter, Test HUD check, Test detection, Test now) to check everything.`r`n"
		. "6. Press " Cfg.StartKey " (or Start). Press it again to stop at any time.`r`n`r`n"
		. "THE THROW LOOP`r`n"
		. "walk to throw zone  ->  wait for the meter  ->  (Lucky Throw)  ->  release at the top (+20)  ->  tap through the flight / cut-scene  ->  land in front of your base  ->  due routines (Equip Best, Buy Food, Sell ...)  ->  walk again.`r`n`r`n"
		. "THE TRAIN LOOP`r`n"
		. "walk onto the pull-up bar pad  ->  keep training  ->  click every x2 bubble  ->  restart if training stops  ->  routines on their timers.`r`n`r`n"
		. "GOOD TO KNOW`r`n"
		. "- Positions are saved as % of the Roblox window: moving the window is fine, resizing is not.`r`n"
		. "- Every profile (selector at the top) has its own positions, paths and settings - one per account or per base.`r`n"
		. "- Your base changes every server: re-record the walk path (or pick the slot for that base).`r`n"
		. "- Don't move the mouse or press keys in Roblox while the macro runs.", 470)

	; ------------------------------------------------------------ HOME
	UiBegin("Home", "Overview")
	UiTitle("Overview", "Pick what the macro should do, set up the features you want in the sidebar, then press Start (" Cfg.StartKey ").")
	UiChoice("Mode", "Mode", "Throw|Train|Idle", 220, false, "", true, "Throw = farm animals with the throw loop.  Train = pull-up bar.  Idle = only timed routines.")
	UiHeader("LIVE STATS")
	HStats := UiBox(StatsLine(), 92)
	UiHeader("FEATURES IN THIS PROFILE")
	HFeatures := UiInfo(FeatureSummary(), 70, Clr.label)
	UiButton("🔄  Reload script", {t: "label", l: "ReloadScript"}, LX, 180, true)

	UiBegin("Home", "Hotkeys")
	UiTitle("Hotkeys", "Shared by all profiles. Change a key, then Save + Reload. AHK key names: F1, F10, Numpad1, ^p = Ctrl+P ...")
	UiEdit("StartKey", "Start / Stop", 100, "Starts the macro, or stops it immediately while it runs.")
	UiEdit("ReloadKey", "Reload script", 100, "Saves and restarts Lureline - use it if something hangs.")
	UiEdit("ExitKey", "Exit script", 100, "Closes Lureline completely.")
	UiEdit("CaptureKey", "Capture position / colour", 100, "After clicking a Set / Pick button: hover the spot in Roblox and press this key.")
	UiEdit("CursorKey", "Cursor info", 100, "Shows position (% of window) and colour under the mouse - handy for checking colours.")
	UiEdit("RecordKey", "Record walk path", 100, "Press once to start recording your movement, again to stop and save it.")
	UiEdit("PauseKey", "Pause / resume", 100, "Freezes the macro where it is (keys released) and continues on the next press.")
	UiButton("💾  Save + Reload", {t: "label", l: "ReloadScript"}, LX, 200, true, "accent")

	; ------------------------------------------------------------ STATS
	UiBegin("Stats", "Overview")
	UiTitle("Stats", "Everything the macro achieved. Lifetime numbers live in Stats.ini in the data folder and survive restarts and updates.")
	UiHeader("THIS SESSION")
	HStatSession := UiBox("-", 92)
	UiHeader("LIFETIME")
	HLife := UiBox("-", 112)
	UiButton("📂  Open data folder", {t: "func", fn: "OpenDataFolder"}, LX, 200, false)
	UiButton("🗑  Reset all stats", {t: "func", fn: "ResetLife"}, LX + 210, 200, true)
	UiInfo("Data folder: " DataDir, 34)

	UiBegin("Stats", "Catches")
	UiTitle("Recent catches", "Every animal the recognizer read from the catch screen, newest first. The full history is in Catches.csv (opens in Excel).")
	HStatCatches := UiBox("-", 400, true)
	UiButton("📄  Open Catches.csv", {t: "func", fn: "OpenCatchLog"}, LX, 200, true)

	UiBegin("Stats", "Pets")
	UiTitle("Pets, mutations and sizes", "How often each animal, mutation and size was caught (lifetime).")
	HStatPets := UiBox("-", 470, true)

	UiBegin("Stats", "Recognizer")
	UiTitle("Catch recognizer", "Reads the catch screen (mutation, name, size, income) with the text recognition built into Windows before the screen is tapped away.")
	UiToggle("PetRecog", "Recognize catches", "", true, "Reads every catch screen in Throw mode and adds it to the stats (this profile).")
	UiPoint("CatchTL", "Text area top-left", "Top-left of the area with mutation / name / size / income. Default: lower half.")
	UiPoint("CatchBR", "Text area bottom-right", "Bottom-right of that area. Keep the LUCKY THROW banner outside of it.")
	UiEdit("SizeList", "Size words", 345, "Words under the name that are a size, separated by |. Add new ones when you see them.")
	UiEdit("RareList", "Rare = contains any of", 345, "Mutation, size or name words that make a catch rare, separated by |.")
	UiToggle("RareNotify", "Discord message on rare catch", "", true, "Sends rare catches with a screenshot to the webhook (pings you if an ID is set).")
	UiToggle("RareShot", "Save screenshot of rare catches", "", true, "Saves a PNG into the Catches folder inside the data folder.")
	UiButton("🔤  Test recognizer now", {t: "func", fn: "TestRecognizer"}, LX, 220, true, "accent")
	HOcrOut := UiBox("Open a catch screen in Roblox, then press Test.", 92, true)

	; ------------------------------------------------------------ AUTO THROW
	UiBegin("Throw", "General")
	UiTitle("Auto Throw", "Walk to the throw zone, release at the top of the meter (+20), skip the flight, run routines at your base, repeat. Select Mode = Throw on Home.")
	UiChoice("StartAt", "Macro starts at", "Base|ThrowZone", 220, false, "", true, "Base = you stand at your landing spot (walks first).  ThrowZone = the meter is already showing.")
	HPathChoice := UiChoice("ActivePath", "Walk path (landing -> throw zone)", PathList(), 220, true, "", true, "Which recorded path brings you from your base to the throw zone. Record it under Walk Paths.")
	UiChoice("PerfectMode", "Release mode", "Perfect|Timed|Instant", 220, false, "", true, "Perfect reads the meter (best).  Timed waits a fixed delay.  Instant releases right away.")
	UiEdit("MeterClickSeq", "Release action (sequence)", 345, "What 'tap to throw' does. Default 'click' = click the middle of the Roblox window.")
	UiEdit("MaxThrows", "Stop after N throws (0 = never)", 100, "Stops the macro automatically after this many throws.")

	UiBegin("Throw", "Meter")
	UiTitle("Throw meter", "The meter is a vertical bar, green at the top (+20). Stand on the throw zone so it shows, then set both points INSIDE the bar, horizontally centred.")
	UiPoint("MeterTop", "Meter top (inside)", "Just below the top edge, in the middle of the bar.")
	UiPoint("MeterBottom", "Meter bottom (inside)", "Just above the bottom edge, in the middle of the bar.")
	UiColor("MarkerColor", "Marker colour (white pill)", "Colour of the moving white marker. Pick it when the marker is still, or keep FFFFFF.")
	UiEdit("MarkerTol", "Marker tolerance", 100, "How far a pixel may differ from the marker colour (0-255). Raise if the marker is not found.")
	UiEdit("PerfectZonePct", "Perfect zone (top % of bar)", 100, "Releases while the marker is in this top part of the bar. 8% = about +18.4 or more.")
	UiEdit("LatencyMs", "Latency compensation (ms)", 100, "Releases a bit early to make up for click / game delay. Too late -> raise, too early -> lower.")
	UiEdit("MeterColOffset", "Column spread (px)", 100, "Also scans this many pixels left/right of the centre line. 0 = only the centre.")
	UiEdit("MeterTimeout", "Wait for meter timeout (ms)", 100, "If no meter shows within this time after walking, the throw counts as failed.")
	UiEdit("TimedDelay", "Timed mode delay (ms)", 100, "Only for Release mode = Timed: wait this long after the meter appears.")
	UiButton("📏  Test meter (10 s live)", {t: "label", l: "TestMeter"}, LX, 220, true, "accent")

	UiBegin("Throw", "Lucky")
	UiTitle("Lucky Throws", "Uses the 100x LUCK button (top right, visible with the meter). It locks the marker at +20. Each use is verified before releasing.")
	UiToggle("UseLucky", "Use Lucky Throws", "", true, "Clicks the Lucky button on every throw while uses are left.")
	UiPoint("LuckyBtn", "Lucky button (100x LUCK)", "Set it while the meter is visible - the banner only shows then.")
	UiEdit("LuckyCount", "Uses left (-1 = until empty)", 100, "Type the number shown under the banner. It counts down and stops at 0 - safest option.")
	UiEdit("LuckyWaitMs", "Wait after Lucky click (ms)", 100, "Time the game needs to lock the marker after the click.")
	UiHeader("SAFETY")
	UiInfo("With -1 the script uses Lucky until a click stops locking the marker; then Lucky is switched off for the session. If the meter gets covered after that click (probably a Robux purchase prompt) the macro STOPS so nothing can be bought.", 52)

	UiBegin("Throw", "Landing")
	UiTitle("Landing & recovery", "After the release the script taps through the flight / ""tap to skip"" until the HUD is back, then walks again.")
	UiPoint("HudCheck", "HUD check pixel", "A pixel of the orange Animals paw (right side). It is hidden during meter / flight.")
	UiColor("HudColor", "HUD colour", "Pick it on the same spot while the HUD is visible.")
	UiEdit("HudTol", "HUD tolerance", 100, "How far the colour may differ. Raise if 'Test HUD check' says HIDDEN while it is visible.")
	UiEdit("SkipClickMs", "Skip-click interval (ms)", 100, "How often to tap during the flight / cut-scene to skip it.")
	UiEdit("HudTimeout", "Flight timeout (ms)", 100, "Gives up waiting for the landing after this time and continues anyway.")
	UiEdit("LandSettleMs", "Settle after landing (ms)", 100, "Short pause after landing before routines / walking start.")
	UiToggle("RecoverOnFail", "Recover when no meter appears", "", true, "Runs the recovery sequence (e.g. reset character) when the meter never showed up.")
	UiEdit("RecoverySeq", "Recovery sequence", 345, "Steps to get back to a known spot. Default: reset the character and wait.")
	UiEdit("MaxFails", "Stop after fails in a row", 100, "Stops (and alerts) when the meter is missing this many times in a row. 0 = never.")
	UiButton("🧭  Test HUD check", {t: "label", l: "TestHud"}, LX, 200, true, "accent")

	; ------------------------------------------------------------ AUTO TRAIN
	UiBegin("Train", "General")
	UiTitle("Auto Train", "Gets you onto the pull-up bar pad and keeps you training. Select Mode = Train on Home. Reps run by themselves while the STOP button shows.")
	UiEdit("TrainStartSeq", "Start sequence (get on the bar)", 345, "Runs on Start: walk onto the yellow pad. Default uses the recorded path 'To Bar'.")
	UiEdit("TrainActionSeq", "Action every interval (optional)", 345, "Leave empty - training is automatic. Fill only if the game needs input (e.g. click).")
	UiEdit("TrainIntervalMs", "Action interval (ms)", 100, "How often the optional action above runs.")
	UiEdit("TrainRefreshMin", "Re-run start every (min, 0 = off)", 100, "Walks onto the pad again from time to time, in case you got pushed off.")
	UiHeader("RESTART WHEN TRAINING STOPS")
	UiToggle("TrainWatch", "Watch the STOP button", "", true, "If the pink STOP button disappears, the start sequence runs again.")
	UiPoint("TrainCheck", "STOP button pixel", "A pixel of the pink STOP button (bottom middle) while training.")
	UiColor("TrainCheckColor", "STOP button colour", "Pick it on the same spot while training.")
	UiEdit("TrainCheckTol", "Tolerance", 100, "How far the colour may differ.")

	UiBegin("Train", "x2 Bonus")
	UiTitle("x2 bonus bubbles", "Purple hand bubbles with ""x2"" pop up at random places. The detector looks for a round purple blob with a white hand inside, so banners and pets are ignored.")
	UiToggle("X2On", "Click x2 bubbles", "", true, "Scans the screen while training and clicks every x2 bubble it finds.")
	UiColor("X2Color", "Bubble purple", "Main purple of the bubble. Default C015FF fits; pick it if bubbles are missed.")
	UiEdit("X2Tol", "Purple tolerance", 100, "Higher = accepts more shades of purple. Bubble gradient needs about 60.")
	UiEdit("X2WhiteMin", "White (hand) min brightness", 100, "How bright the hand / x2 inside must be. Higher = fewer wrong clicks.")
	UiEdit("X2MinPct", "Min bubble size (% of height)", 100, "Ignores purple blobs smaller than this. Lower it on small windows.")
	UiEdit("X2Step", "Scan step (px, higher = faster)", 100, "Checks every Nth pixel. 6 is a good balance between speed and accuracy.")
	UiEdit("X2CheckMs", "Scan every (ms)", 100, "Pause between two scans of the screen.")
	UiPoint("X2TL", "Search area top-left (optional)", "Limit the search to an area for speed. Not set = whole window except edges.")
	UiPoint("X2BR", "Search area bottom-right (optional)", "Second corner of the optional search area.")
	UiButton("🔍  Test detection (5 s)", {t: "label", l: "TestX2"}, LX, 220, true, "accent")

	; ------------------------------------------------------------ ROUTINE CATEGORIES
	BuildRoutinePage("Equip", "Settings", 1, "Auto Equip Best", "Opens My Animals, presses the orange EQUIP BEST button and closes the window. In Throw mode it runs right after landing at your base.")
	UiBegin("Equip", "Positions")
	UiTitle("Positions", "Open the My Animals window to set the buttons inside it.")
	UiPoint("AnimalsBtn", "Animals button (right side)", "The orange paw button on the right side of the screen.")
	UiPoint("EquipBestBtn", "EQUIP BEST button", "Big orange button at the bottom of the My Animals window.")
	UiPoint("CloseBtn", "Close (X) of the window", "Closes the window again. Shared with the shop / sell window.")

	BuildRoutinePage("Food", "Settings", 2, "Auto Buy Food", "Opens the Shop, buys your selected food and closes the shop.")
	UiBegin("Food", "Positions")
	UiTitle("Positions", "Open the shop to set the buy button of the food you want.")
	UiPoint("ShopBtn", "Shop button (left side)", "The red basket button on the left side.")
	UiPoint("BuyFoodBtn", "Buy button of your food", "Buy button of the food you want to keep buying.")
	UiPoint("CloseBtn", "Close (X) of the shop", "Closes the shop again.")

	BuildRoutinePage("Sell", "Settings", 3, "Auto Sell", "Walks to the SELL stand with the ""To Sell"" path, sells, and walks back with ""Sell Return"" so you end at the landing spot again.")
	UiBegin("Sell", "Positions")
	UiTitle("Positions", "Stand in the SELL stand circle so its window opens.")
	UiPoint("SellAllBtn", "Sell all button", "The button that sells your animals in the SELL stand window.")
	UiPoint("CloseBtn", "Close (X) of the window", "Closes the sell window again.")

	BuildRoutinePage("Custom", "Routine A", 4, "Custom routine A", "Your own timed sequence. Use the free points under Positions (click:Custom1 ...).")
	BuildRoutinePage("Custom", "Routine B", 5, "Custom routine B", "Your own timed sequence.")
	BuildRoutinePage("Custom", "Routine C", 6, "Custom routine C", "Your own timed sequence.")
	UiBegin("Custom", "Positions")
	UiTitle("Free positions", "Points you can use in any sequence as click:Custom1 ... click:Custom4.")
	UiPoint("Custom1", "Custom1", "Free point, e.g. a claim / gift button.")
	UiPoint("Custom2", "Custom2", "Free point.")
	UiPoint("Custom3", "Custom3", "Free point.")
	UiPoint("Custom4", "Custom4", "Free point.")

	; ------------------------------------------------------------ WALK PATHS
	UiBegin("Paths", "Slots")
	UiTitle("Walk paths", "Name  |  recorded steps  |  ● Rec arms the slot, then press " Cfg.RecordKey " in Roblox to start / stop  |  ▶ Test replays it.", 20)
	Loop, 8
	{
		i := A_Index
		Gui, 1:Add, Edit, x%LX% y%GY% w105 h24 -Multi Hwndh gOnEdit, % Cfg["PathName" i]
		DarkCtl(h), UiPush(h), UiRegister(h, "PathName" i, "edit")
		ex := LX + 112
		Gui, 1:Add, Edit, x%ex% y%GY% w325 h24 -Multi Hwndh gOnEdit, % Cfg["PathSeq" i]
		DarkCtl(h), UiPush(h), UiRegister(h, "PathSeq" i, "edit")
		UiSmallBtn("● Rec", {t: "func", fn: "ArmRecord", arg: i}, LX + 444, 58)
		UiSmallBtn("▶ Test", {t: "func", fn: "TestPath", arg: i}, LX + 507, 58)
		GY += 31
	}
	GY += 4
	HRecInfo := UiInfo("Record target: none armed -> " Cfg.RecordKey " records into the active walk path (Auto Throw > General).", 34, Clr.accent)
	UiInfo("Slots 1-5: one per base position (your base changes every server).  To Bar: Auto Train.  To Sell / Sell Return: Auto Sell. Names can be changed; use them in sequences as path:Name.", 52)

	UiBegin("Paths", "How to record")
	UiTitle("How to record a path")
	UiBox("Your base is in a different spot every server, so the walk from the landing spot to the throw zone changes. Record it once per server (or keep one slot per base position).`r`n`r`n1. Throw once by hand and land in front of your base - do NOT touch the camera.`r`n2. Press Rec on a slot (or nothing = active path slot).`r`n3. Press " Cfg.RecordKey " in Roblox, walk to the throw zone until the meter shows, press " Cfg.RecordKey " again.`r`n4. Auto Throw > General: pick that slot as walk path.`r`n`r`nRecorded keys: W A S D, Space, Shift, arrow keys (camera turn), I/O (zoom), E.`r`nThe camera angle must be the same as when recording. If it differs after landing, add a turn at the start, e.g. hold:Left:300.`r`n`r`nOther useful slots: ""To Bar"" (landing -> pull-up pad, used by Auto Train), ""To Sell"" and ""Sell Return"" (used by Auto Sell). Use any slot in a sequence with path:Name.`r`n`r`nPaths are saved per profile, so every account can have its own.", 330)

	; ------------------------------------------------------------ WEBHOOK
	UiBegin("Webhook", "Settings")
	UiTitle("Discord webhook", "Start / stop messages and a periodic summary to a Discord channel. Shared by all profiles.")
	UiToggle("WebhookOn", "Enabled", "", true, "Master switch for all Discord messages.")
	UiEdit("WebhookURL", "Webhook URL", 345, "Discord: channel settings > Integrations > Webhooks > New Webhook > Copy URL.")
	UiEdit("WebhookMin", "Summary every (min, 0 = off)", 100, "Sends the live stats every X minutes while running.")
	UiToggle("WebhookShot", "Attach a Roblox screenshot", "", true, "Adds a picture of the Roblox window to summaries and alerts.")
	UiButton("📨  Send test message", {t: "label", l: "TestWebhook"}, LX, 220, true, "accent")

	UiBegin("Webhook", "Alerts")
	UiTitle("Alerts", "Important events (stall, stop after errors, Lucky Throws empty) are sent as alerts and can ping you.")
	UiToggle("WebhookOnAlert", "Send alerts", "", true, "Sends a message when something goes wrong (needs the webhook enabled).")
	UiEdit("WebhookPing", "Ping Discord user ID (optional)", 200, "Discord: Settings > Advanced > Developer Mode, then right-click your name > Copy User ID.")
	UiHeader("STALL DETECTION")
	UiEdit("StallMin", "Stall after no progress for (min)", 100, "No throw / x2 click / training for this long = stalled. 0 = off.")
	UiToggle("StallRecover", "Run recovery on stall", "", true, "Runs the recovery sequence (Auto Throw > Landing) once a stall is detected.")

	; ------------------------------------------------------------ ACCOUNTS
	UiBegin("Accounts", "Rotation")
	UiTitle("Multi-account rotation", "Run several Roblox windows (multi-instance). Each account uses its own profile and gets the keyboard/mouse for a turn, then the next one.")
	UiToggle("MultiOn", "Enable rotation", "", true, "Off = only the window chosen on the Windows tab is used.")
	UiEdit("MultiMin", "Minutes per turn", 100, "How long each account is played before switching to the next.")
	UiHeader("ACCOUNTS   (on  ·  profile  ·  window number)")
	plist := ProfileList()
	Loop, 4
	{
		i := A_Index
		UiLabel("Account " i, LX, 80)
		UiToggle("Acc" i "On", "", LX + 84, false)
		UiChoice("Acc" i "Profile", "", plist, 170, false, LX + 150, false)
		UiChoice("Acc" i "Win", "", "1|2|3|4", 60, false, LX + 330, false)
		UiSmallBtn("Identify", {t: "func", fn: "IdentifyWindow", arg: i}, LX + 400, 80)
		GY += RH
	}
	UiInfo("Roblox kicks after 20 min without input: keep (accounts - 1) x minutes per turn below 18.`nIn Throw mode the turn switches after a full cycle (back at the base); training continues in the background.", 52)

	UiBegin("Accounts", "Windows")
	UiTitle("Roblox windows", "Windows are numbered by process ID (oldest first). Detect lists them; Identify (Rotation tab) flashes the number on the window.")
	UiButton("🔎  Detect windows", {t: "func", fn: "DetectWindows"}, LX, 200, true, "accent")
	HWinInfo := UiBox("Press Detect.", 140)
	UiChoice("WindowIndex", "Window for single-account mode", "Auto|1|2|3|4", 120, false, "", true, "Auto = the Roblox window you used last (or the first). Only matters with several windows.")

	; ------------------------------------------------------------ SETTINGS
	UiBegin("Settings", "General")
	UiTitle("General (this profile)")
	UiToggle("FocusRoblox", "Keep Roblox focused", "", true, "Brings Roblox back to the front if another window steals the focus.")
	UiToggle("ShowStatus", "Status overlay in game", "", true, "Small text box in the bottom-left of Roblox with status and stats.")
	UiToggle("ClickJiggle", "Mouse jiggle before clicks", "", true, "Moves the mouse 1 px before clicking - Roblox buttons often ignore clicks otherwise.")
	UiEdit("KeyHoldMs", "Key press length (ms)", 100, "How long a key is held for key:X. Raise to 60-80 if key presses get lost.")
	UiEdit("StartupSeq", "Run once on Start", 345, "Optional steps before the loop starts, e.g. close a popup.")
	UiToggle("RoutinesOnStart", "Run all routines once on Start", "", true, "Otherwise routines wait their full interval before the first run.")
	UiEdit("PostRoutineSeq", "Run after any routine", 345, "Optional steps after routines, e.g. close a menu that might still be open.")
	UiToggle("AntiAfkOn", "Anti-AFK jump (Idle mode)", "", true, "Jumps now and then in Idle mode so Roblox does not kick you after 20 min.")
	UiEdit("AntiAfkMin", "Anti-AFK every (min)", 100, "Keep it below 18.")
	UiToggle("AutoLowerGraphics", "Lower Roblox graphics on Start", "", true, "Presses Shift+F10 20x (graphics level 1) - smoother and faster detection.")
	UiToggle("MaximizeRoblox", "Maximize Roblox on Start", "", true, "Only use it if you also set the positions with a maximized window.")

	UiBegin("Settings", "Interface")
	UiTitle("Interface (all profiles)")
	UiToggle("AlwaysOnTop", "Lureline always on top", "", true, "Keeps this window above Roblox.")
	UiToggle("HideOnRun", "Minimize Lureline while running", "", true, "Gets the window out of the way on Start and brings it back on Stop.")
	UiChoice("UpdateMode", "Updates", "Ask on start|Install automatically|Off", 220, false, "", true, "Ask = question on start.  Automatically = installs new releases without asking.  Settings + stats are kept.")
	UiButton("⬇  Check for updates now", {t: "func", fn: "CheckUpdateManual"}, LX, 220, false, "accent")
	UiButton("🌐  Open GitHub page", {t: "func", fn: "OpenRepo"}, LX + 230, 200, true)
	UiInfo("Auto-save, Undo last save, share codes and profile management are in the ⋯ menu next to the profile selector. With auto-save off, changes are kept only after pressing Save (it shows • when something changed).", 52)

	UiBegin("Settings", "Session")
	UiTitle("Session (all profiles)", "Limit how long the macro runs and what happens afterwards.")
	UiEdit("MaxRunMin", "Stop after (minutes, 0 = never)", 100, "Stops the whole run after this time - also with multi-account rotation.")
	UiChoice("FinishAction", "When the time limit is reached", "Nothing|Close Roblox|Close Roblox + Lureline", 220, false, "", true, "Close Roblox ends all Roblox windows; + Lureline also closes this script.")
	UiInfo("Lifetime totals, the catch history and pet counts are on the Stats page.", 20)

	UiBegin("Settings", "Tools")
	UiTitle("Tools", "Helpers for calibrating and testing.")
	UiButton("📍  Show all positions (4 s)", {t: "label", l: "ShowOverlay"}, LX, 260, true, "accent")
	UiButton("🖱  Cursor info on / off  (" Cfg.CursorKey ")", {t: "label", l: "ToggleCursorInfo"}, LX, 260, true)
	UiButton("📂  Open data folder (config, stats)", {t: "func", fn: "OpenDataFolder"}, LX, 260, true)
	UiButton("📁  Open script folder", {t: "func", fn: "OpenFolder"}, LX, 260, true)
	UiHeader("TEST ANY SEQUENCE")
	Gui, 1:Add, Edit, x%LX% y%GY% w440 h24 -Multi Hwndh, click:AnimalsBtn, wait:900, click:CloseBtn
	DarkCtl(h), UiPush(h), CtlH["__TestSeq"] := h
	UiSmallBtn("▶ Run", {t: "func", fn: "TestSeqBox"}, LX + 450, 80)
	GY += 40
	UiInfo("Positions are stored as % of the Roblox window, so moving the window is fine. Re-capture after changing the window size or UI scale.", 40)

	; ------------------------------------------------------------ HELP
	UiBegin("Help", "Guide")
	UiTitle("Quick start")
	UiBox(HelpGuide(), 480)
	UiBegin("Help", "Sequences")
	UiTitle("Sequence language")
	UiBox(HelpSeq(), 480, true)
	UiBegin("Help", "Changelog")
	UiTitle("Changelog")
	UiBox(HelpChangelog(), 480)
}

BuildRoutinePage(cat, sub, i, title, desc) {
	UiBegin(cat, sub)
	UiTitle(title, desc)
	UiToggle("ROn" i, "Enabled", "", true, "Runs this routine automatically on its timer while the macro runs.")
	if (i >= 4)
		UiEdit("RName" i, "Name", 200, "Shown in the status and stats.")
	UiEdit("RMin" i, "Run every (minutes)", 100, "Time between two runs. In Throw mode it waits until you have landed at your base.")
	UiEdit("RSeq" i, "Sequence", 345, "The steps it performs (Help > Sequences). Positions are set on the Positions tab.")
	UiButton("▶  Test now", {t: "func", fn: "TestRoutine", arg: i}, LX, 160, true, "accent")
}

PathList() {
	s := ""
	Loop, 8
		s .= (A_Index > 1 ? "|" : "") A_Index ": " Cfg["PathName" A_Index]
	return s
}

RefreshPathChoice() {
	if (!HPathChoice)
		return
	GuiControl, 1:, %HPathChoice%, % "|" PathList()
	GuiControl, 1:Choose, %HPathChoice%, % Cfg.ActivePath
}

RefreshProfileLists() {
	pl := ProfileList()
	GuiControl, 1:, %HProfDDL%, |%pl%
	GuiControl, 1:ChooseString, %HProfDDL%, % Cfg.ActiveProfile
	Loop, 4
	{
		h := CtlH["Acc" A_Index "Profile"]
		GuiControl, 1:, %h%, |%pl%
		GuiControl, 1:ChooseString, %h%, % Cfg["Acc" A_Index "Profile"]
	}
}

RefreshAllControls() {
	for name, h in CtlH
	{
		if (SubStr(name, 1, 2) = "__")
			continue
		k := CtlKind[name], v := Cfg[name]
		if (k = "toggle")
			SetToggle(h, v)
		else if (k = "choiceAlt")
			GuiControl, 1:Choose, %h%, %v%
		else if (k = "choice")
			GuiControl, 1:ChooseString, %h%, %v%
		else
		{
			GuiControlGet, cur, 1:, %h%
			if (cur != v)
				GuiControl, 1:, %h%, %v%
		}
		if (CtlSwatch.HasKey(name))
		{
			s := CtlSwatch[name], c := HexNo0x(v)
			GuiControl, 1:+Background%c%, %s%
		}
	}
	for name in PointLabels
		RefreshPoint(name)
	RefreshPathChoice()
	GuiControl, 1:ChooseString, %HProfDDL%, % Cfg.ActiveProfile
	if (HFeatures)
		GuiControl, 1:, %HFeatures%, % FeatureSummary()
}

FeatureSummary() {
	s := "Mode: " Cfg.Mode
	s .= "     Lucky: " (Cfg.UseLucky ? "ON" : "off") "     x2 bubbles: " (Cfg.X2On ? "ON" : "off") "     Multi-account: " (Cfg.MultiOn ? "ON" : "off") "`n"
	Loop, 6
	{
		s .= Cfg["RName" A_Index] ": " (Cfg["ROn" A_Index] ? "ON (" Cfg["RMin" A_Index] " min)" : "off")
		s .= (Mod(A_Index, 3) = 0) ? "`n" : "     "
	}
	return s
}

; ---------------------------------------------------------------- navigation
ShowView(cat, sub := "") {
	if (sub = "")
		sub := CatSubs[cat][1]
	if (CurView != "")
	{
		for i, h in Groups[CurView]
			ShowCtl(h, 0)
	}
	if (CurCat != "" && CurCat != cat)
	{
		for i, h in SubPills[CurCat]
			ShowCtl(h, 0)
		for i, h in TabLines[CurCat]
			ShowCtl(h, 0)
	}
	CurCat := cat, CurView := cat "|" sub
	for i, h in SubPills[cat]
	{
		act := (SubPillName[h + 0] = sub)
		Paint(h, "bg", act ? Clr.accent : Clr.muted)
		ShowCtl(h, 1), Redraw(h)
		ShowCtl(TabLines[cat][i], act)
	}
	for k, h in NavH
	{
		if (k = cat)
			Paint(h, "accent", Clr.ink)
		else
			Paint(h, "side", Clr.label)
		Redraw(h)
	}
	if (cat = "Home" && HFeatures)
		GuiControl, 1:, %HFeatures%, % FeatureSummary()
	if (cat = "Intro")
		RefreshIntro()
	if (cat = "Stats")
		RefreshStatsViews()
	for i, h in Groups[CurView]
		ShowCtl(h, 1)
	DllCall("RedrawWindow", "Ptr", GuiHwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x0185)
}

; ---------------------------------------------------------------- events
OnClick(CtrlHwnd := "", GuiEvent := "", EventInfo := "", ErrLvl := "") {
	a := Actions[CtrlHwnd + 0]
	if (!IsObject(a))
		return
	if (a.t = "nav")
		ShowView(a.cat)
	else if (a.t = "sub")
		ShowView(a.cat, a.sub)
	else if (a.t = "toggle")
	{
		Cfg[a.name] := Cfg[a.name] ? 0 : 1
		SetToggle(CtrlHwnd, Cfg[a.name])
		if (a.name = "AlwaysOnTop")
		{
			if (Cfg.AlwaysOnTop)
				Gui, 1:+AlwaysOnTop
			else
				Gui, 1:-AlwaysOnTop
		}
		MarkChanged()
	}
	else if (a.t = "arm")
		ArmCapture(a.name, a.kind)
	else if (a.t = "clear")
	{
		Points[a.name] := ""
		RefreshPoint(a.name)
		MarkChanged()
	}
	else if (a.t = "label")
		SetTimer, % a.l, -1
	else if (a.t = "func")
		Func(a.fn).Call(a.arg)
}

OnEdit(CtrlHwnd := "", GuiEvent := "", EventInfo := "", ErrLvl := "") {
	name := CtlName[CtrlHwnd + 0]
	if (name = "")
		return
	GuiControlGet, v, 1:, %CtrlHwnd%
	if (NumKeys.HasKey(name))
	{
		bad := !IsNum(v)
		if (bad != BadEdits.HasKey(CtrlHwnd + 0))
		{
			if (bad)
				BadEdits[CtrlHwnd + 0] := 1
			else
				BadEdits.Delete(CtrlHwnd + 0)
			Redraw(CtrlHwnd)
		}
		if (bad)
			return
	}
	if (Cfg[name] = v)
		return
	Cfg[name] := v
	if (CtlSwatch.HasKey(name))
	{
		s := CtlSwatch[name], c := HexNo0x(v)
		GuiControl, 1:+Background%c%, %s%
	}
	if (SubStr(name, 1, 8) = "PathName")
		RefreshPathChoice()
	if (name = "Mode" && !Running)
		SetRunVisual(false)
	MarkChanged()
}

SaveFromGui() {
	SaveSettings()
	SyncRoutines()
	SetStatus("Settings saved to profile " Cfg.ActiveProfile)
	FlashTip("Saved")
}

ToggleAutoSave() {
	Cfg.AutoSave := Cfg.AutoSave ? 0 : 1
	SetAutoSaveVisual()
	SaveGlobal()
	if (Cfg.AutoSave && Dirty)
		SaveSettings()
}

SetAutoSaveVisual() {
	if (Cfg.AutoSave)
		Menu, ProfMenu, Check, Auto-save changes
	else
		Menu, ProfMenu, Uncheck, Auto-save changes
}

OpenFolder() {
	Run, %A_ScriptDir%
}

RefreshPoint(name) {
	if (!PointLabels.HasKey(name))
		return
	for i, h in PointLabels[name]
	{
		Paint(h, "bg", IsObject(Points[name]) ? Clr.text : Clr.amber)
		GuiControl, 1:, %h%, % PtText(name)
		Redraw(h)
	}
}

SetRunVisual(on) {
	if (on)
	{
		Paint(HStart, "red", "FFFFFF")
		GuiControl, 1:, %HStart%, % "■  Stop"
		Paint(HPill, "panel", Clr.green)
		GuiControl, 1:, %HPill%, % "●  Running  ·  " Cfg.Mode "  ·  " Cfg.ActiveProfile
	}
	else
	{
		Paint(HStart, "accent", Clr.ink)
		GuiControl, 1:, %HStart%, % "▶  Start"
		Paint(HPill, "panel", Clr.muted)
		GuiControl, 1:, %HPill%, % "●  Idle  ·  " Cfg.Mode "  ·  " Cfg.ActiveProfile
	}
	Redraw(HStart), Redraw(HPill)
}

GuiClose:
if (Dirty)
{
	MsgBox, 0x23, Lureline, % "Save changes to profile """ Cfg.ActiveProfile """ before closing?"
	IfMsgBox, Cancel
		return
	IfMsgBox, Yes
		SaveSettings()
}
ExitApp
return

ReloadScript:
SaveGlobal()
if (Dirty && Cfg.AutoSave)
	SaveSettings()
Reload
return

ExitScript:
ExitApp
return

; =====================================================================================
;                                  ROBLOX WINDOWS
; =====================================================================================
; all Roblox client windows, sorted by process id (oldest first)
RobloxWindows() {
	WinGet, ids, List, ahk_exe RobloxPlayerBeta.exe
	lst := ""
	Loop, %ids%
	{
		h := ids%A_Index%
		VarSetCapacity(rc, 16, 0)
		DllCall("GetClientRect", "Ptr", h, "Ptr", &rc)
		if (NumGet(rc, 8, "Int") < 200 || NumGet(rc, 12, "Int") < 150)
			continue
		WinGet, pid, PID, ahk_id %h%
		lst .= (lst = "" ? "" : "`n") pid "|" h
	}
	Sort, lst, N
	out := []
	Loop, Parse, lst, `n
		out.Push(StrSplit(A_LoopField, "|")[2] + 0)
	return out
}

ResolveTarget() {
	if (Running && TargetHwnd)
		return WinExist("ahk_id " TargetHwnd) ? TargetHwnd : 0
	wins := RobloxWindows()
	if (!wins.Length())
		return 0
	wi := Cfg.WindowIndex
	if wi is integer
		return (wi >= 1 && wi <= wins.Length()) ? wins[wi] : 0
	; Auto: the active Roblox window, else the last used, else the first
	act := WinActive("ahk_exe RobloxPlayerBeta.exe")
	for i, h in wins
		if (h = act)
			return h
	for i, h in wins
		if (h = RobloxHwnd)
			return h
	return wins[1]
}

DetectWindows() {
	wins := RobloxWindows()
	s := ""
	for i, h in wins
	{
		WinGet, pid, PID, ahk_id %h%
		VarSetCapacity(rc, 16, 0)
		DllCall("GetClientRect", "Ptr", h, "Ptr", &rc)
		s .= "Window " i "   -   PID " pid "   -   " NumGet(rc, 8, "Int") " x " NumGet(rc, 12, "Int") "`r`n"
	}
	if (s = "")
		s := "No Roblox window found."
	GuiControl, 1:, %HWinInfo%, %s%
}

IdentifyWindow(i) {
	wi := Cfg["Acc" i "Win"]
	wins := RobloxWindows()
	if (wi > wins.Length())
	{
		FlashTip("Window " wi " does not exist (" wins.Length() " found)")
		return
	}
	h := wins[wi]
	WinActivate, ahk_id %h%
	VarSetCapacity(pt, 8, 0)
	DllCall("ClientToScreen", "Ptr", h, "Ptr", &pt)
	ToolTip, % "   Window " wi "  ->  Account " i " (" Cfg["Acc" i "Profile"] ")   ", NumGet(pt, 0, "Int") + 40, NumGet(pt, 4, "Int") + 40, 6
	SetTimer, ClearTip6, -2500
}

ClearTip6:
ToolTip, , , , 6
return

; =====================================================================================
;                                     CALIBRATION
; =====================================================================================
ArmCapture(name, kind) {
	ArmedName := name, ArmedType := kind
	h := ResolveTarget()
	if (h)
		WinActivate, ahk_id %h%
	msg := "Hover " name " in Roblox and press " Cfg.CaptureKey (kind = "Color" ? "  (samples the colour)" : "")
	SetStatus(msg)
	ToolTip, %msg%, 20, 20, 4
	SetTimer, ClearTip4, -6000
}

CaptureHotkey:
DoCapture()
return

DoCapture() {
	if (ArmedName = "")
	{
		FlashTip("Click a Set / Pick button in Lureline first")
		return
	}
	MouseGetPos, mx, my, under
	WinGet, exe, ProcessName, ahk_id %under%
	name := ArmedName
	if (ArmedType = "Point")
	{
		if (exe != "RobloxPlayerBeta.exe")
		{
			FlashTip("Hover the spot inside a Roblox window")
			return
		}
		TargetHwnd := under
		WindowRect(under)
		fx := (mx - ClientX) / ClientW, fy := (my - ClientY) / ClientH
		if (fx < 0 || fx > 1 || fy < 0 || fy > 1)
		{
			FlashTip("Cursor is outside the game area")
			return
		}
		Points[name] := [fx, fy]
		RefreshPoint(name)
		FlashTip(name " saved at " PtText(name))
	}
	else
	{
		PixelGetColor, c, mx, my, RGB
		Cfg[name] := c
		if (CtlH.HasKey(name))
			GuiControl, 1:, % CtlH[name], %c%
		FlashTip(name " = " c)
	}
	MarkChanged()
	if (CurCat = "Intro")
		RefreshIntro()
	SetStatus(name " captured")
	ArmedName := "", ArmedType := ""
}

ToggleCursorInfo:
CursorInfoOn := !CursorInfoOn
if (CursorInfoOn)
	SetTimer, CursorInfo, 50
else
{
	SetTimer, CursorInfo, Off
	ToolTip, , , , 3
}
return

CursorInfo:
MouseGetPos, _mx, _my, _under
PixelGetColor, _c, _mx, _my, RGB
WinGet, _exe, ProcessName, ahk_id %_under%
if (_exe = "RobloxPlayerBeta.exe" && WindowRect(_under))
	_t := Format("x {:.1f}%   y {:.1f}%`n{}", (_mx - ClientX) * 100 / ClientW, (_my - ClientY) * 100 / ClientH, _c)
else
	_t := "not over Roblox`n" _c
ToolTip, %_t%, _mx + 20, _my + 20, 3
return

ShowOverlay:
Gosub, HideOverlay
if (!UpdateWindow())
{
	FlashTip("Roblox window not found")
	return
}
_n := 0
for _name, _p in Points
{
	if (!IsObject(_p))
		continue
	_n++
	_x := Round(ClientX + _p[1] * ClientW) - 3
	_y := Round(ClientY + _p[2] * ClientH) - 3
	Gui, Ov%_n%:New, +AlwaysOnTop -Caption +ToolWindow +E0x20
	Gui, Ov%_n%:Color, D01818
	Gui, Ov%_n%:Margin, 2, 0
	Gui, Ov%_n%:Font, s8 cWhite, Segoe UI
	Gui, Ov%_n%:Add, Text, , + %_name%
	Gui, Ov%_n%:Show, x%_x% y%_y% NoActivate AutoSize
}
OverlayCount := _n
SetTimer, HideOverlay, -4000
return

HideOverlay:
Loop, %OverlayCount%
	Gui, Ov%A_Index%:Destroy
OverlayCount := 0
return

FlashTip(msg) {
	MouseGetPos, mx, my
	ToolTip, %msg%, mx + 20, my + 20, 4
	SetTimer, ClearTip4, -1800
}

ClearTip4:
ToolTip, , , , 4
return

; =====================================================================================
;                                   PATH RECORDER
; =====================================================================================
ArmRecord(i) {
	RecArmed := i
	GuiControl, 1:, %HRecInfo%, % "Record target: slot " i " (" Cfg["PathName" i] "). Go to Roblox and press " Cfg.RecordKey " to start."
	h := ResolveTarget()
	if (h)
		WinActivate, ahk_id %h%
}

RecordHotkey:
ToggleRecording()
return

ToggleRecording() {
	if (Running)
	{
		FlashTip("Stop the macro before recording")
		return
	}
	if (!Recording)
	{
		RecSlot := RecArmed ? RecArmed : Cfg.ActivePath
		RecEvents := [], RecState := {}
		for i, k in RecKeys
			RecState[k] := GetKeyState(k, "P")
		Recording := true
		SetTimer, RecPoll, 10
		ToolTip, % "● REC path " RecSlot " (" Cfg["PathName" RecSlot] ") - walk now, " Cfg.RecordKey " to stop", 10, 10, 5
	}
	else
	{
		SetTimer, RecPoll, Off
		Recording := false
		ToolTip, , , , 5
		seq := BuildRecording(RecEvents)
		Cfg["PathSeq" RecSlot] := seq
		GuiControl, 1:, % CtlH["PathSeq" RecSlot], %seq%
		MarkChanged()
		GuiControl, 1:, %HRecInfo%, % "Saved slot " RecSlot " (" Cfg["PathName" RecSlot] ", " RecEvents.Length() " key events)."
		RecArmed := 0
		FlashTip("Path " RecSlot " recorded")
	}
}

RecPoll:
for _i, _k in RecKeys
{
	_s := GetKeyState(_k, "P")
	if (_s != RecState[_k])
	{
		RecState[_k] := _s
		RecEvents.Push([_s ? "down" : "up", _k, A_TickCount])
	}
}
return

BuildRecording(ev) {
	tokens := [], down := {}, prevT := ""
	for i, e in ev
	{
		if (e[1] = "up" && !down[e[2]])
			continue
		if (prevT != "" && e[3] - prevT > 0)
			tokens.Push("wait:" (e[3] - prevT))
		tokens.Push(e[1] ":" e[2])
		down[e[2]] := (e[1] = "down")
		prevT := e[3]
	}
	for k, v in down
		if (v)
			tokens.Push("up:" k)
	out := [], i := 1
	while (i <= tokens.Length())
	{
		t := tokens[i]
		if (SubStr(t, 1, 5) = "down:" && i + 2 <= tokens.Length()
			&& SubStr(tokens[i+1], 1, 5) = "wait:" && tokens[i+2] = "up:" SubStr(t, 6))
		{
			out.Push("hold:" SubStr(t, 6) ":" SubStr(tokens[i+1], 6))
			i += 3
			continue
		}
		out.Push(t), i++
	}
	s := ""
	for i, t in out
		s .= (i > 1 ? ", " : "") t
	return s
}

FindPath(name) {
	name := Trim(name)
	if name is integer
	{
		if (name >= 1 && name <= 8)
			return Cfg["PathSeq" (name + 0)]
	}
	Loop, 8
	{
		if (Cfg["PathName" A_Index] = name)
			return Cfg["PathSeq" A_Index]
	}
	return "__NONE__"
}

TestPath(i) {
	RunTest(Cfg["PathSeq" i])
}

TestRoutine(i) {
	RunTest(Cfg["RSeq" i])
}

TestSeqBox() {
	GuiControlGet, s, 1:, % CtlH["__TestSeq"]
	RunTest(s)
}

; =====================================================================================
;                                    START / STOP
; =====================================================================================
ToggleRun:
if (IsPaused)
{
	IsPaused := false
	ToolTip, , , , 7
	Pause, Off, 1
}
if (Running || TestMode)
{
	StopRun("Stopped by user")
	return
}
if (Recording)
	return
if (Cfg.MultiOn && Dirty)
	SaveSettings()
_miss := MissingList()
if (_miss != "")
{
	MsgBox, 0x34, Lureline - setup missing, % "These are not set up yet for " Cfg.Mode " mode:`n`n" _miss "`nStart anyway?"
	IfMsgBox, No
	{
		ShowView("Intro")
		return
	}
}
SyncRoutines()
SaveGlobal()
if (!RobloxWindows().Length())
{
	MsgBox, 48, Lureline, Roblox window not found. Start Roblox first.
	return
}
StatThrows := 0, StatPerfect := 0, StatTimeout := 0, StatFails := 0, StatReps := 0
StatBonus := 0, StatRoutines := 0, BonusSum := 0, LastBonusEst := "", ConsecFails := 0
StatLucky := 0, LuckyEmpty := false, TrainMiss := 0, StallAlerted := false
StatStart := A_TickCount, LastProgress := A_TickCount
StatCatches := 0, LastCatchText := "", SessionEnd := 0
TargetHwnd := 0
Running := true
RunGen++
SetRunVisual(true)
if (Cfg.HideOnRun)
	Gui, 1:Minimize
SetTimer, MainLoop, -1
return

MainLoop:
RunMain(RunGen)
return

StopRun(msg := "Stopped", alert := false) {
	wasRunning := Running
	if (wasRunning)
		SessionEnd := A_TickCount
	Running := false
	TestMode := false
	ReleaseAll()
	SetStatus(msg)
	SetRunVisual(false)
	ToolTip, , , , 1
	ToolTip, , , , 2
	GuiControl, 1:, %HStats%, % StatsLine()
	if (Cfg.HideOnRun)
		Gui, 1:Restore
	if (wasRunning)
	{
		LifeAdd()
		if (alert)
		{
			SoundBeep, 880, 150
			SoundBeep, 660, 250
		}
		if (alert)
			SendAlert("Lureline stopped: " msg)
		else
			SendWebhook("**Lureline stopped** (" msg ")`n" StatsLine())
	}
}

IsActive() {
	return Running || TestMode
}

RunTest(seq) {
	if (Running)
		return
	if (!UpdateWindow())
	{
		FlashTip("Roblox window not found")
		return
	}
	WinActivate, ahk_id %RobloxHwnd%
	WinWaitActive, ahk_id %RobloxHwnd%, , 2
	Sleep, 150
	TestMode := true
	SetStatus("Testing sequence")
	ok := RunSeq(seq)
	TestMode := false
	ReleaseAll()
	SetStatus(ok ? "Test finished" : "Test aborted / failed: " CurStatus)
}

; =====================================================================================
;                                      MAIN LOOP
; =====================================================================================
RunMain(gen) {
	Accounts := [], AccIdx := 0, CurAcc := ""
	if (Cfg.MultiOn)
	{
		wins := RobloxWindows()
		Loop, 4
		{
			if (!Cfg["Acc" A_Index "On"])
				continue
			wi := Cfg["Acc" A_Index "Win"]
			if (wi > wins.Length() || !FileExist(ProfilesDir "\" Cfg["Acc" A_Index "Profile"] ".ini"))
				continue
			Accounts.Push({slot: A_Index, profile: Cfg["Acc" A_Index "Profile"], hwnd: wins[wi], visited: false})
		}
		if (!Accounts.Length())
		{
			StopRun("Multi-account: no enabled account has a window and a valid profile", true)
			return
		}
		SwitchAccount(1)
	}
	else
	{
		TargetHwnd := ResolveTarget()
		if (!TargetHwnd)
		{
			StopRun("Roblox window not found")
			return
		}
		BeginSession()
	}
	SendWebhook("**Lureline started** - mode: " Cfg.Mode (Accounts.Length() ? " - " Accounts.Length() " accounts" : ""))

	while (Running && gen = RunGen)
	{
		if (!UpdateWindow())
		{
			if (Accounts.Length() > 1)
			{
				SetStatus("Account " CurAcc.slot " window closed - removed from rotation")
				SendAlert("Roblox window of account " CurAcc.slot " (" CurAcc.profile ") closed.")
				Accounts.RemoveAt(AccIdx)
				AccIdx := 0, CurAcc := ""
				SwitchAccount(1)
				continue
			}
			StopRun("Roblox window closed", true)
			break
		}
		if (Cfg.FocusRoblox && !WinActive("ahk_id " RobloxHwnd))
		{
			WinActivate, ahk_id %RobloxHwnd%
			Sleep, 150
		}
		if (Cfg.MaxRunMin > 0 && A_TickCount - StatStart >= Cfg.MaxRunMin * 60000)
		{
			StopRun("Time limit reached (" Cfg.MaxRunMin " min)")
			FinishAction()
			break
		}
		CheckWebhook()
		CheckStall()
		if (Cfg.Mode = "Throw")
			ThrowCycle(gen)
		else if (Cfg.Mode = "Train")
		{
			if (DoDueRoutines())
				RunSeq(Cfg.TrainStartSeq)
			TrainTick()
		}
		else
		{
			DoDueRoutines()
			IdleTick()
		}
		if (Running && Accounts.Length() > 1 && A_TickCount - TurnStart >= Cfg.MultiMin * 60000)
			SwitchAccount(Mod(AccIdx, Accounts.Length()) + 1)
	}
	ReleaseAll()
}

; first start of a window / account
BeginSession() {
	UpdateWindow()
	WinActivate, ahk_id %RobloxHwnd%
	WinWaitActive, ahk_id %RobloxHwnd%, , 2
	Sleep, 200
	if (Cfg.MaximizeRoblox)
	{
		WinMaximize, ahk_id %RobloxHwnd%
		Sleep, 500
		UpdateWindow()
	}
	if (Cfg.AutoLowerGraphics)
	{
		SetStatus("Lowering graphics")
		Send, {Shift down}
		Loop, 20
		{
			Send, {F10}
			Sleep, 40
		}
		Send, {Shift up}
	}
	now := A_TickCount
	for i, r in Routines
		r.Last := Cfg.RoutinesOnStart ? 0 : now
	LastAfk := now, LastHook := LastHook ? LastHook : now, LastTrainRefresh := now
	NeedWalk := (Cfg.StartAt = "Base"), LuckyEmpty := false
	SetStatus("Startup sequence")
	RunSeq(Cfg.StartupSeq)
	if (Cfg.Mode = "Throw" && Cfg.StartAt = "Base")
		DoDueRoutines()
	if (Cfg.Mode = "Train")
	{
		SetStatus("Getting on the pull-up bar")
		RunSeq(Cfg.TrainStartSeq)
	}
}

SwitchAccount(idx) {
	if (IsObject(CurAcc))
	{
		CurAcc.needWalk := NeedWalk, CurAcc.lucky := LuckyEmpty, CurAcc.trainRefresh := LastTrainRefresh
		CurAcc.lasts := []
		for i, r in Routines
			CurAcc.lasts[i] := r.Last
	}
	AccIdx := idx, CurAcc := Accounts[idx]
	SwitchProfile(CurAcc.profile)
	TargetHwnd := CurAcc.hwnd
	SetRunVisual(true)
	SetStatus("Account " CurAcc.slot " (" CurAcc.profile ")")
	if (!CurAcc.visited)
	{
		CurAcc.visited := true
		BeginSession()
	}
	else
	{
		UpdateWindow()
		WinActivate, ahk_id %RobloxHwnd%
		WinWaitActive, ahk_id %RobloxHwnd%, , 2
		Sleep, 250
		NeedWalk := CurAcc.needWalk, LuckyEmpty := CurAcc.lucky, LastTrainRefresh := CurAcc.trainRefresh
		for i, r in Routines
			r.Last := CurAcc.lasts[i]
	}
	TurnStart := A_TickCount, LastProgress := A_TickCount, StallAlerted := false
}

; ------------------------------------------------------------------ throw
ThrowCycle(gen) {
	if (NeedWalk)
	{
		path := FindPath(Cfg.ActivePath)
		if (Trim(path) = "" || path = "__NONE__")
			SetStatus("No walk path recorded for slot " Cfg.ActivePath " - waiting for meter")
		else
		{
			SetStatus("Walking to throw zone (path " Cfg.ActivePath ")")
			if (!RunSeq(path))
				return
		}
		NeedWalk := false
	}
	if (!(Running && gen = RunGen))
		return

	res := ReleaseThrow()
	if (res = "stop")
		return
	if (res = "nometer")
	{
		StatFails++, ConsecFails++
		if (Cfg.MaxFails > 0 && ConsecFails >= Cfg.MaxFails)
		{
			StopRun("Meter not found " ConsecFails "x in a row - check calibration / path", true)
			return
		}
		if (Cfg.RecoverOnFail)
		{
			SetStatus("Meter not found - recovery")
			RunSeq(Cfg.RecoverySeq)
			WaitHud(Cfg.HudTimeout)
			NeedWalk := true
		}
		return
	}
	ConsecFails := 0
	StatThrows++, LastProgress := A_TickCount, StallAlerted := false
	if (res = "perfect" || res = "lucky")
		StatPerfect++
	if (res = "lucky")
		StatLucky++
	else if (res = "timeout")
		StatTimeout++

	CurThrowLucky := (res = "lucky")
	SetStatus("Throw (" res ") - skipping cut-scene")
	if (!AfterThrow())
		return
	SetStatus("Landed")
	if (!SleepChk(Cfg.LandSettleMs))
		return
	DoDueRoutines()
	NeedWalk := true
	if (Cfg.MaxThrows > 0 && StatThrows >= Cfg.MaxThrows)
		StopRun("Reached " Cfg.MaxThrows " throws")
}

; returns perfect / lucky / timed / instant / timeout / nometer / stop
ReleaseThrow() {
	if (Cfg.PerfectMode = "Instant")
	{
		if (!WaitMeter(Cfg.MeterTimeout))
			return IsActive() ? "nometer" : "stop"
		lk := LuckyStep()
		if (lk != "")
			return lk
		RunSeq(Cfg.MeterClickSeq)
		return "instant"
	}
	if (Cfg.PerfectMode = "Timed" || !MeterCalibrated())
	{
		if (!MeterCalibrated())
		{
			SetStatus("Meter not calibrated - waiting for HUD to hide, timed release")
			if (!WaitHudHidden(Cfg.MeterTimeout))
				return IsActive() ? "nometer" : "stop"
		}
		else
		{
			if (!WaitMeter(Cfg.MeterTimeout))
				return IsActive() ? "nometer" : "stop"
			lk := LuckyStep()
			if (lk != "")
				return lk
		}
		if (!SleepChk(Cfg.TimedDelay))
			return "stop"
		RunSeq(Cfg.MeterClickSeq)
		return "timed"
	}

	SetStatus("Waiting for throw meter")
	if (!WaitMeter(Cfg.MeterTimeout))
		return IsActive() ? "nometer" : "stop"
	lk := LuckyStep()
	if (lk != "")
		return lk

	SetStatus("Reading meter")
	zone := Cfg.PerfectZonePct / 100.0
	lat := Cfg.LatencyMs + 0
	prevPos := "", prevT := 0, vel := 0.0
	deadline := A_TickCount + 15000
	lostSince := 0
	Loop
	{
		if (!IsActive())
			return "stop"
		if (A_TickCount > deadline)
		{
			RunSeq(Cfg.MeterClickSeq)
			return "timeout"
		}
		pos := ScanMeter()
		t := NowMs()
		if (pos = "")
		{
			if (!lostSince)
				lostSince := A_TickCount
			else if (A_TickCount - lostSince > 1500)
				return "nometer"
			DllCall("Sleep", "UInt", 1)
			continue
		}
		lostSince := 0
		if (prevPos != "" && t > prevT)
		{
			v := (pos - prevPos) / (t - prevT)
			if (Abs(v) < 0.02)
				vel := (vel = 0) ? v : (vel * 0.6 + v * 0.4)
		}
		prevPos := pos, prevT := t
		pred := pos + vel * lat
		if (pred <= zone && pos <= zone + 0.10)
		{
			RunSeq(Cfg.MeterClickSeq)
			LastBonusEst := Round(20 * (1 - (pred < 0 ? 0 : pred)), 1)
			BonusSum += LastBonusEst
			return "perfect"
		}
		DllCall("Sleep", "UInt", 1)
	}
}

LuckyStep() {
	lk := TryLucky()
	if (lk = "stop" || lk = "lucky")
		return lk
	if (lk = "prompt")
	{
		StopRun("Lucky Throw did not activate and the meter got covered (Robux purchase prompt?). Stopped for safety - close it manually.", true)
		return "stop"
	}
	if (lk = "fail")
	{
		SetStatus("Lucky Throws empty - continuing with normal perfect throws")
		SendAlert("Lucky Throws are used up (" StatLucky " used this session). Continuing with normal throws.")
	}
	return ""
}

TryLucky() {
	if (!Cfg.UseLucky || LuckyEmpty || Cfg.LuckyCount = 0 || !MeterCalibrated() || !IsObject(Points["LuckyBtn"]))
		return "skip"
	SetStatus("Using Lucky Throw" (Cfg.LuckyCount > 0 ? " (" Cfg.LuckyCount " left)" : ""))
	ClickTarget("LuckyBtn")
	if (!SleepChk(Cfg.LuckyWaitMs))
		return "stop"
	SetStatus("Checking that Lucky Throw locked the meter")
	zone := Cfg.PerfectZonePct / 100.0 + 0.03
	end := A_TickCount + 1800
	stuckSince := 0, lost := 0
	while (A_TickCount < end)
	{
		if (!IsActive())
			return "stop"
		pos := ScanMeter()
		if (pos = "")
		{
			lost++, stuckSince := 0
			if (lost >= 15)
				break
			Sleep, 20
			continue
		}
		lost := 0
		if (pos <= zone)
		{
			if (!stuckSince)
				stuckSince := A_TickCount
			else if (A_TickCount - stuckSince >= 500)
			{
				RunSeq(Cfg.MeterClickSeq)
				LastBonusEst := 20, BonusSum += 20
				if (Cfg.LuckyCount > 0)
				{
					Cfg.LuckyCount := Cfg.LuckyCount - 1
					GuiControl, 1:, % CtlH["LuckyCount"], % Cfg.LuckyCount
					IniWrite, % Cfg.LuckyCount, %ProfileFile%, Throw, LuckyCount
					if (Cfg.LuckyCount = 0)
						SendAlert("Last Lucky Throw used on profile " Cfg.ActiveProfile ".")
				}
				return "lucky"
			}
		}
		else
			stuckSince := 0
		DllCall("Sleep", "UInt", 5)
	}
	LuckyEmpty := true
	return (lost >= 15) ? "prompt" : "fail"
}

MeterCalibrated() {
	return IsObject(Points["MeterTop"]) && IsObject(Points["MeterBottom"])
}

WaitMeter(timeout) {
	end := A_TickCount + timeout
	while (A_TickCount < end)
	{
		if (!IsActive())
			return false
		if (MeterCalibrated())
		{
			if (ScanMeter() != "")
				return true
		}
		else if (!HudVisible())
			return true
		Sleep, 20
	}
	return false
}

; marker position as fraction from top (0 = top/+20, 1 = bottom/+0), "" if not visible
ScanMeter() {
	if (!GetPt("MeterTop", tx, ty) || !GetPt("MeterBottom", bx, by))
		return ""
	cx := Round((tx + bx) / 2)
	top := Min(ty, by), h := Abs(by - ty) + 1
	if (h < 10)
		return ""
	off := Cfg.MeterColOffset + 0
	w := off * 2 + 1
	Capture(cx - off, top, w, h)
	mc := Cfg.MarkerColor + 0
	mr := (mc >> 16) & 255, mg := (mc >> 8) & 255, mb := mc & 255
	tol := Cfg.MarkerTol + 0
	sum := 0, cnt := 0
	cols := (off > 0) ? [0, off, off * 2] : [0]
	for k, colx in cols
	{
		lo := "", hi := ""
		Loop, %h%
		{
			yy := A_Index - 1
			c := NumGet(CapBits + 0, (yy * w + colx) * 4, "UInt")
			if (Abs(((c >> 16) & 255) - mr) <= tol && Abs(((c >> 8) & 255) - mg) <= tol && Abs((c & 255) - mb) <= tol)
			{
				if (lo = "")
					lo := yy
				hi := yy
			}
		}
		if (lo != "" && hi - lo >= 2)
			sum += (lo + hi) / 2, cnt++
	}
	if (!cnt)
		return ""
	return (sum / cnt) / (h - 1)
}

AfterThrow() {
	SetStatus("Flight / cut-scene - clicking to skip")
	if (!SleepChk(700))
		return false
	hudCal := IsObject(Points["HudCheck"])
	CatchDone := false, ocrTries := 0
	end := A_TickCount + 4000
	while (hudCal && HudVisible() && A_TickCount < end)
	{
		if (!SleepChk(100))
			return false
	}
	end := A_TickCount + Cfg.HudTimeout
	stable := 0
	while (A_TickCount < end)
	{
		if (!IsActive())
			return false
		if (hudCal && HudVisible())
		{
			stable++
			if (stable >= 3)
				return true
			Sleep, 150
			continue
		}
		stable := 0
		if (Cfg.PetRecog && !CatchDone && OcrState != "broken")
		{
			; read the catch screen before tapping it away; wait a bit if it is still animating
			if (TryRecognizeCatch() = 2 && ocrTries < 4)
			{
				ocrTries++
				if (!SleepChk(250))
					return false
				continue
			}
		}
		ClickTarget("center")
		if (!SleepChk(Cfg.SkipClickMs))
			return false
	}
	SetStatus("HUD did not come back in time - continuing")
	return true
}

HudVisible() {
	if (!GetPt("HudCheck", x, y))
		return true
	PixelGetColor, c, x, y, RGB
	return ColorNear(c, Cfg.HudColor, Cfg.HudTol)
}

WaitHud(timeout) {
	end := A_TickCount + timeout
	while (A_TickCount < end)
	{
		if (!IsActive())
			return false
		if (HudVisible())
			return true
		Sleep, 200
	}
	return false
}

WaitHudHidden(timeout) {
	end := A_TickCount + timeout
	while (A_TickCount < end)
	{
		if (!IsActive())
			return false
		if (!HudVisible())
			return true
		Sleep, 30
	}
	return false
}

; ------------------------------------------------------------------ train
TrainTick() {
	static lastAction := 0, lastScan := 0, lastWatch := 0
	if (Cfg.TrainRefreshMin > 0 && A_TickCount - LastTrainRefresh >= Cfg.TrainRefreshMin * 60000)
	{
		LastTrainRefresh := A_TickCount
		SetStatus("Refreshing train position")
		RunSeq(Cfg.TrainStartSeq)
	}
	; restart when the STOP button vanished (fell off / training ended)
	if (Cfg.TrainWatch && IsObject(Points["TrainCheck"]) && A_TickCount - lastWatch >= 1000)
	{
		lastWatch := A_TickCount
		GetPt("TrainCheck", x, y)
		PixelGetColor, c, x, y, RGB
		if (ColorNear(c, Cfg.TrainCheckColor, Cfg.TrainCheckTol))
			TrainMiss := 0, LastProgress := A_TickCount, StallAlerted := false
		else if (++TrainMiss >= 3)
		{
			TrainMiss := 0
			SetStatus("Not training - running start sequence again")
			RunSeq(Cfg.TrainStartSeq)
			LastTrainRefresh := A_TickCount
		}
	}
	if (Trim(Cfg.TrainActionSeq) != "" && A_TickCount - lastAction >= Cfg.TrainIntervalMs)
	{
		lastAction := A_TickCount
		if (!RunSeq(Cfg.TrainActionSeq))
			return
		StatReps++, LastProgress := A_TickCount
	}
	if (Cfg.X2On && A_TickCount - lastScan >= Cfg.X2CheckMs && A_TickCount - LastX2Click >= 250)
	{
		lastScan := A_TickCount
		SetStatus("Training - scanning for x2 bubbles")
		if (FindX2(bx, by))
		{
			ClickAt(bx, by)
			LastX2Click := A_TickCount, LastProgress := A_TickCount, StallAlerted := false
			StatBonus++
			SetStatus("Clicked x2 bubble (" StatBonus ")")
		}
	}
	SleepChk(30)
}

; Finds a round purple blob with white (the hand / x2) inside. Returns its centre.
FindX2(ByRef bx, ByRef by, ByRef info := "") {
	if (GetPt("X2TL", x1, y1) && GetPt("X2BR", x2, y2))
		ax := Min(x1, x2), ay := Min(y1, y2), aw := Abs(x2 - x1) + 1, ah := Abs(y2 - y1) + 1
	else
		ax := ClientX, ay := ClientY + Round(ClientH * 0.06), aw := ClientW, ah := Round(ClientH * 0.80)
	S := Cfg.X2Step + 0
	if (S < 2)
		S := 2
	gw := aw // S, gh := ah // S
	if (gw < 4 || gh < 4)
		return false
	Capture(ax, ay, aw, ah)
	pc := Cfg.X2Color + 0, tol := Cfg.X2Tol + 0, wmin := Cfg.X2WhiteMin + 0
	pr := (pc >> 16) & 255, pg := (pc >> 8) & 255, pb := pc & 255
	mask := {}
	Loop, %gh%
	{
		gRow := A_Index - 1, rowOff := gRow * S * aw
		Loop, %gw%
		{
			c := NumGet(CapBits + 0, (rowOff + (A_Index - 1) * S) * 4, "UInt")
			if (Abs(((c >> 16) & 255) - pr) <= tol && Abs(((c >> 8) & 255) - pg) <= tol && Abs((c & 255) - pb) <= tol)
				mask[gRow * gw + A_Index - 1] := 1
		}
	}
	minD := ClientH * Cfg.X2MinPct / 100.0, maxD := ClientH * 0.45
	seen := {}, best := 0, bestCells := 0, found := 0
	for key in mask
	{
		if (seen[key])
			continue
		seen[key] := 1
		stack := [key], cells := 0
		x0 := 99999, x1 := -1, y0 := 99999, y1 := -1
		while (stack.Length())
		{
			k := stack.Pop(), cells++
			cx := Mod(k, gw), cy := k // gw
			x0 := Min(x0, cx), x1 := Max(x1, cx), y0 := Min(y0, cy), y1 := Max(y1, cy)
			for i, nk in [cx + 1 < gw ? k + 1 : -1, cx > 0 ? k - 1 : -1, k + gw, k - gw]
			{
				if (nk >= 0 && mask[nk] && !seen[nk])
					seen[nk] := 1, stack.Push(nk)
			}
		}
		bw := x1 - x0 + 1, bh := y1 - y0 + 1
		if (cells < 8)
			continue
		asp := bw / bh, fill := cells / (bw * bh)
		if (asp < 0.7 || asp > 1.4 || fill < 0.3 || bh * S < minD || bh * S > maxD)
			continue
		; white (hand / x2) inside the inner 70 % of the blob
		wc := 0
		iy := y0 + bh * 0.15
		while (iy <= y1 - bh * 0.15)
		{
			ixx := x0 + bw * 0.15
			while (ixx <= x1 - bw * 0.15)
			{
				c := NumGet(CapBits + 0, (Round(iy) * S * aw + Round(ixx) * S) * 4, "UInt")
				if (((c >> 16) & 255) >= wmin && ((c >> 8) & 255) >= wmin && (c & 255) >= wmin)
					wc++
				ixx += 1
			}
			iy += 1
		}
		if (wc < 3)
			continue
		found++
		if (cells > bestCells)
		{
			bestCells := cells
			bx := ax + Round((x0 + bw / 2) * S), by := ay + Round((y0 + bh / 2) * S)
			best := 1
		}
	}
	info := found " bubble(s)"
	return best
}

IdleTick() {
	if (Cfg.AntiAfkOn && A_TickCount - LastAfk >= Cfg.AntiAfkMin * 60000)
	{
		LastAfk := A_TickCount
		SetStatus("Anti-AFK jump")
		TapKey("Space")
	}
	LastProgress := A_TickCount
	SetStatus("Idle (routines only)")
	SleepChk(500)
}

CheckStall() {
	if (StallAlerted || Cfg.StallMin <= 0 || Cfg.Mode = "Idle")
		return
	if (Cfg.Mode = "Train" && !Cfg.TrainWatch && !Cfg.X2On && Trim(Cfg.TrainActionSeq) = "")
		return
	if (A_TickCount - LastProgress < Cfg.StallMin * 60000)
		return
	StallAlerted := true
	SendAlert("No progress for " Cfg.StallMin " min (" Cfg.Mode " mode, profile " Cfg.ActiveProfile "). Status: " CurStatus)
	if (Cfg.StallRecover)
	{
		SetStatus("Stall - running recovery")
		RunSeq(Cfg.RecoverySeq)
		WaitHud(Cfg.HudTimeout)
		NeedWalk := true
		if (Cfg.Mode = "Train")
			RunSeq(Cfg.TrainStartSeq)
		LastProgress := A_TickCount
		StallAlerted := false
	}
}

; ------------------------------------------------------------------ routines
DoDueRoutines() {
	ran := false
	for i, r in Routines
	{
		if (!r.On || r.Min <= 0 || Trim(r.Seq) = "")
			continue
		if (A_TickCount - r.Last >= r.Min * 60000)
		{
			if (!IsActive())
				return ran
			SetStatus("Routine: " r.Name)
			RunSeq(r.Seq)
			r.Last := A_TickCount
			StatRoutines++
			ran := true
		}
	}
	if (ran && IsActive())
		RunSeq(Cfg.PostRoutineSeq)
	return ran
}

NextRoutineText() {
	best := "", bestMs := ""
	for i, r in Routines
	{
		if (!r.On || r.Min <= 0 || Trim(r.Seq) = "")
			continue
		left := r.Min * 60000 - (A_TickCount - r.Last)
		if (left < 0)
			left := 0
		if (bestMs = "" || left < bestMs)
			bestMs := left, best := r.Name
	}
	if (best = "")
		return "none"
	return Running ? best " in " FmtTime(bestMs, true) : best
}

; =====================================================================================
;                                 SEQUENCE INTERPRETER
; =====================================================================================
RunSeq(seq, depth := 0) {
	seq := Trim(seq)
	if (seq = "")
		return true
	if (depth > 4)
		return false
	for i, tok in StrSplit(seq, ",")
	{
		if (!IsActive())
			return false
		tok := Trim(tok)
		if (tok = "")
			continue
		p := StrSplit(tok, ":")
		cmd := Trim(p[1])
		StringLower, cmd, cmd
		a1 := Trim(p[2]), a2 := Trim(p[3])
		if (cmd = "wait" || cmd = "sleep")
		{
			if (!SleepChk(a1 + 0))
				return false
		}
		else if (cmd = "key" || cmd = "press")
		{
			n := (a2 = "") ? 1 : a2 + 0
			Loop, %n%
			{
				TapKey(a1)
				if (n > 1 && !SleepChk(60))
					return false
			}
		}
		else if (cmd = "hold")
		{
			DownKey(a1)
			ok := SleepChk(a2 + 0)
			UpKey(a1)
			if (!ok)
				return false
		}
		else if (cmd = "down")
			DownKey(a1)
		else if (cmd = "up")
			UpKey(a1)
		else if (cmd = "click" || cmd = "rclick" || cmd = "dclick" || cmd = "move")
		{
			tgt := (a1 = "") ? "center" : a1
			if (!ResolveClick(tgt, a2, x, y))
			{
				SetStatus("Point '" tgt "' not set - sequence skipped")
				return false
			}
			if (cmd = "move")
				MouseMove, %x%, %y%, 0
			else if (cmd = "rclick")
				ClickAt(x, y, "R")
			else if (cmd = "dclick")
			{
				ClickAt(x, y)
				Sleep, 60
				ClickAt(x, y)
			}
			else
				ClickAt(x, y)
		}
		else if (cmd = "scroll")
		{
			n := (a2 = "") ? 1 : a2 + 0
			Loop, %n%
			{
				if (a1 = "down")
					Send, {WheelDown}
				else
					Send, {WheelUp}
				Sleep, 40
			}
		}
		else if (cmd = "path")
		{
			ps := FindPath(SubStr(tok, InStr(tok, ":") + 1))
			if (ps = "__NONE__")
			{
				SetStatus("Unknown path: " a1)
				return false
			}
			if (!RunSeq(ps, depth + 1))
				return false
		}
		else if (cmd = "reset")
		{
			TapKey("Esc")
			if (!SleepChk(400))
				return false
			TapKey("r")
			if (!SleepChk(400))
				return false
			TapKey("Enter")
			if (!SleepChk(300))
				return false
		}
		else if (cmd = "focus")
		{
			WinActivate, ahk_id %RobloxHwnd%
			Sleep, 150
		}
		else
			SetStatus("Unknown command: " tok)
	}
	return true
}

ResolveClick(a1, a2, ByRef x, ByRef y) {
	if (a1 = "here")
	{
		MouseGetPos, x, y
		return true
	}
	if (a1 = "center")
	{
		x := ClientX + ClientW // 2, y := ClientY + ClientH // 2
		return true
	}
	if (SubStr(a1, 0) = "%")
	{
		px := SubStr(a1, 1, -1) + 0.0
		py := (SubStr(a2, 0) = "%") ? SubStr(a2, 1, -1) + 0.0 : a2 + 0.0
		x := Round(ClientX + px * ClientW / 100), y := Round(ClientY + py * ClientH / 100)
		return true
	}
	return GetPt(a1, x, y)
}

ClickTarget(name) {
	if (ResolveClick(name, "", x, y))
		ClickAt(x, y)
}

; =====================================================================================
;                                     LOW LEVEL
; =====================================================================================
UpdateWindow() {
	hwnd := ResolveTarget()
	if (!hwnd)
		return false
	return WindowRect(hwnd)
}

WindowRect(hwnd) {
	RobloxHwnd := hwnd
	VarSetCapacity(rc, 16, 0)
	DllCall("GetClientRect", "Ptr", hwnd, "Ptr", &rc)
	ClientW := NumGet(rc, 8, "Int"), ClientH := NumGet(rc, 12, "Int")
	VarSetCapacity(pt, 8, 0)
	DllCall("ClientToScreen", "Ptr", hwnd, "Ptr", &pt)
	ClientX := NumGet(pt, 0, "Int"), ClientY := NumGet(pt, 4, "Int")
	return (ClientW > 50 && ClientH > 50)
}

GetPt(name, ByRef x, ByRef y) {
	p := Points[name]
	if (!IsObject(p))
		return false
	x := Round(ClientX + p[1] * ClientW), y := Round(ClientY + p[2] * ClientH)
	return true
}

ClickAt(x, y, btn := "L") {
	MouseMove, %x%, %y%, 0
	Sleep, 20
	if (Cfg.ClickJiggle)
	{
		MouseMove, 1, 1, 0, R
		Sleep, 15
		MouseMove, -1, -1, 0, R
		Sleep, 15
	}
	b := (btn = "R") ? "RButton" : "LButton"
	Send, {%b% down}
	Sleep, 35
	Send, {%b% up}
}

TapKey(k) {
	if (k = "")
		return
	Send, {%k% down}
	Sleep, % Cfg.KeyHoldMs + 0
	Send, {%k% up}
}

DownKey(k) {
	if (k = "")
		return
	Send, {%k% down}
	HeldKeys[k] := 1
}

UpKey(k) {
	if (k = "")
		return
	Send, {%k% up}
	HeldKeys.Delete(k)
}

ReleaseAll() {
	for k in HeldKeys.Clone()
		Send, {%k% up}
	HeldKeys := {}
	if (GetKeyState("LButton"))
		Send, {LButton up}
	if (GetKeyState("Shift"))
		Send, {Shift up}
}

SleepChk(ms) {
	end := A_TickCount + ms
	while (A_TickCount < end)
	{
		if (!IsActive())
			return false
		r := end - A_TickCount
		Sleep, % (r > 25) ? 25 : r
	}
	return IsActive()
}

NowMs() {
	DllCall("QueryPerformanceCounter", "Int64*", c)
	return c * 1000.0 / QpcFreq
}

ColorNear(c, t, tol) {
	c += 0, t += 0, tol += 0
	return Abs(((c >> 16) & 255) - ((t >> 16) & 255)) <= tol
		&& Abs(((c >> 8) & 255) - ((t >> 8) & 255)) <= tol
		&& Abs((c & 255) - (t & 255)) <= tol
}

CapEnsure(w, h) {
	if (CapDC && w = CapW && h = CapH)
		return
	if (CapDC)
	{
		DllCall("SelectObject", "Ptr", CapDC, "Ptr", CapOld)
		DllCall("DeleteObject", "Ptr", CapBM)
		DllCall("DeleteDC", "Ptr", CapDC)
	}
	VarSetCapacity(bi, 40, 0)
	NumPut(40, bi, 0, "UInt")
	NumPut(w, bi, 4, "Int")
	NumPut(-h, bi, 8, "Int")
	NumPut(1, bi, 12, "UShort")
	NumPut(32, bi, 14, "UShort")
	CapDC := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
	bits := 0
	CapBM := DllCall("CreateDIBSection", "Ptr", CapDC, "Ptr", &bi, "UInt", 0, "Ptr*", bits, "Ptr", 0, "UInt", 0, "Ptr")
	CapBits := bits
	CapOld := DllCall("SelectObject", "Ptr", CapDC, "Ptr", CapBM, "Ptr")
	CapW := w, CapH := h
}

Capture(x, y, w, h) {
	CapEnsure(w, h)
	sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
	DllCall("BitBlt", "Ptr", CapDC, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0x00CC0020)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
}

CleanUp() {
	ReleaseAll()
	DllCall("winmm\timeEndPeriod", "UInt", 1)
	if (CapDC)
	{
		DllCall("SelectObject", "Ptr", CapDC, "Ptr", CapOld)
		DllCall("DeleteObject", "Ptr", CapBM)
		DllCall("DeleteDC", "Ptr", CapDC)
	}
}

; =====================================================================================
;                                 STATUS / TESTS / WEBHOOK
; =====================================================================================
SetStatus(msg) {
	CurStatus := msg
	if (HStatus)
		GuiControl, 1:, %HStatus%, Status: %msg%
}

FmtTime(ms, short := false) {
	s := ms // 1000
	if (short)
		return Format("{}:{:02}", s // 60, Mod(s, 60))
	return Format("{:02}:{:02}:{:02}", s // 3600, Mod(s // 60, 60), Mod(s, 60))
}

StatsLine() {
	rt := StatStart ? FmtTime(A_TickCount - StatStart) : "00:00:00"
	pct := StatThrows ? Round(StatPerfect * 100 / StatThrows) : 0
	avg := StatPerfect ? Round(BonusSum / StatPerfect, 1) : "-"
	acc := IsObject(CurAcc) ? "     Account " CurAcc.slot " (" CurAcc.profile ")" : "     Profile " Cfg.ActiveProfile
	s := "Runtime " rt "     Mode " Cfg.Mode acc "`r`n"
	s .= "Throws " StatThrows "     Perfect " StatPerfect " (" pct "%)     Avg bonus +" avg "     Last +" (LastBonusEst = "" ? "-" : LastBonusEst) "`r`n"
	s .= "Lucky used " StatLucky (Cfg.UseLucky ? (LuckyEmpty || Cfg.LuckyCount = 0 ? " (empty)" : (Cfg.LuckyCount > 0 ? " (" Cfg.LuckyCount " left)" : " (auto)")) : " (off)")
	s .= "     x2 clicked " StatBonus "     Meter fails " StatFails "     Timeouts " StatTimeout "`r`n"
	s .= "Catches " StatCatches (LastCatchText != "" ? " (last: " LastCatchText ")" : "") "     Routines " StatRoutines "     Next: " NextRoutineText()
	return s
}

StatusTick:
if (!(Running || TestMode))
	return
Menu, Tray, Tip, % SubStr("Lureline - " CurStatus, 1, 120)
if (CurCat = "Stats" && Mod(++StatViewTick, 8) = 0)
	RefreshStatsViews()
GuiControl, 1:, %HStats%, % StatsLine()
if (Cfg.ShowStatus && RobloxHwnd && WindowRect(RobloxHwnd))
	ToolTip, % "Lureline  |  " CurStatus "`n" StrReplace(StatsLine(), "`r`n", "`n"), ClientX + 8, ClientY + ClientH - 150, 1
return

TestMeter:
if (!UpdateWindow() || !MeterCalibrated())
{
	FlashTip("Roblox not found or meter points not set")
	return
}
WinActivate, ahk_id %RobloxHwnd%
TestMode := true
_end := A_TickCount + 10000
while (TestMode && A_TickCount < _end)
{
	_p := ScanMeter()
	if (_p = "")
		_t := "Meter TEST: marker NOT found"
	else
		_t := Format("Meter TEST: marker at {:.1f}% from top  ->  est. bonus +{:.1f}{}", _p * 100, 20 * (1 - _p), (_p <= Cfg.PerfectZonePct / 100.0) ? "   [PERFECT ZONE]" : "")
	ToolTip, %_t%, ClientX + 8, ClientY + 60, 2
	Sleep, 30
}
TestMode := false
ToolTip, , , , 2
return

TestHud:
if (!UpdateWindow() || !GetPt("HudCheck", _x, _y))
{
	FlashTip("Roblox not found or HudCheck not set")
	return
}
PixelGetColor, _c, _x, _y, RGB
FlashTip("HudCheck colour " _c " vs " Cfg.HudColor "  ->  HUD " (HudVisible() ? "VISIBLE" : "HIDDEN"))
return

TestX2:
if (!UpdateWindow())
{
	FlashTip("Roblox window not found")
	return
}
WinActivate, ahk_id %RobloxHwnd%
TestMode := true
_end := A_TickCount + 5000
while (TestMode && A_TickCount < _end)
{
	_t0 := A_TickCount
	_ok := FindX2(_bx, _by, _info)
	_ms := A_TickCount - _t0
	if (_ok)
		ToolTip, % "⬤ x2 here (" _info ", scan " _ms " ms)", _bx - 10, _by - 10, 2
	else
		ToolTip, % "x2 TEST: none found (scan " _ms " ms)", ClientX + 8, ClientY + 60, 2
	Sleep, 150
}
TestMode := false
ToolTip, , , , 2
return

CheckWebhook() {
	if (!Cfg.WebhookOn || Cfg.WebhookMin <= 0)
		return
	if (A_TickCount - LastHook >= Cfg.WebhookMin * 60000)
	{
		LastHook := A_TickCount
		SendWebhook("**Lureline summary**`n" StatsLine(), false, Cfg.WebhookShot)
	}
}

SendAlert(msg) {
	if (!Cfg.WebhookOnAlert)
		return
	ping := Trim(Cfg.WebhookPing)
	SendWebhook((ping != "" ? "<@" ping "> " : "") "⚠ **Lureline alert:** " msg, false, Cfg.WebhookShot)
}

JsonEsc(msg) {
	msg := StrReplace(msg, "\", "\\")
	msg := StrReplace(msg, """", "\""")
	msg := StrReplace(msg, "`r", "")
	msg := StrReplace(msg, "`t", " ")
	return StrReplace(msg, "`n", "\n")
}

SendWebhook(msg, force := false, shot := false) {
	if ((!Cfg.WebhookOn && !force) || Trim(Cfg.WebhookURL) = "")
		return
	json := "{""content"":""" JsonEsc(msg) """}"
	png := A_Temp "\Lureline_shot.png"
	if (shot && SaveRobloxPng(png))
	{
		SendWebhookMultipart(json, png)
		FileDelete, %png%
		return
	}
	try
	{
		req := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		req.SetTimeouts(3000, 3000, 3000, 3000)
		req.Open("POST", Trim(Cfg.WebhookURL), false)
		req.SetRequestHeader("Content-Type", "application/json")
		req.Send(json)
	}
}

; screenshot of the Roblox client area -> PNG via GDI+
SaveRobloxPng(path) {
	if (!RobloxHwnd || !WindowRect(RobloxHwnd))
		return false
	w := ClientW, h := ClientH
	sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
	mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
	hbm := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
	old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
	DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", ClientX, "Int", ClientY, "UInt", 0x40CC0020)
	DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
	DllCall("DeleteDC", "Ptr", mdc)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
	if (!DllCall("GetModuleHandle", "Str", "gdiplus", "Ptr"))
		DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
	VarSetCapacity(si, A_PtrSize = 8 ? 24 : 16, 0)
	NumPut(1, si, 0, "UInt")
	token := 0, pBitmap := 0
	DllCall("gdiplus\GdiplusStartup", "Ptr*", token, "Ptr", &si, "Ptr", 0)
	DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hbm, "Ptr", 0, "Ptr*", pBitmap)
	VarSetCapacity(clsid, 16, 0)
	DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F87E1D2E}", "Ptr", &clsid)
	r := DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pBitmap, "WStr", path, "Ptr", &clsid, "Ptr", 0)
	DllCall("gdiplus\GdipDisposeImage", "Ptr", pBitmap)
	DllCall("gdiplus\GdiplusShutdown", "Ptr", token)
	DllCall("DeleteObject", "Ptr", hbm)
	return (r = 0)
}

SendWebhookMultipart(json, file) {
	bnd := "----Lureline" A_TickCount
	head := "--" bnd "`r`nContent-Disposition: form-data; name=""payload_json""`r`nContent-Type: application/json`r`n`r`n" json "`r`n"
	head .= "--" bnd "`r`nContent-Disposition: form-data; name=""files[0]""; filename=""lureline.png""`r`nContent-Type: image/png`r`n`r`n"
	tail := "`r`n--" bnd "--`r`n"
	FileGetSize, fsz, %file%
	FileRead, bin, *c %file%
	hn := StrPut(head, "UTF-8") - 1, tn := StrPut(tail, "UTF-8") - 1
	total := hn + fsz + tn
	VarSetCapacity(hb, hn + 1), StrPut(head, &hb, "UTF-8")
	VarSetCapacity(tb, tn + 1), StrPut(tail, &tb, "UTF-8")
	arr := ComObjArray(0x11, total)
	pData := NumGet(ComObjValue(arr) + 8 + A_PtrSize)
	DllCall("RtlMoveMemory", "Ptr", pData, "Ptr", &hb, "Ptr", hn)
	DllCall("RtlMoveMemory", "Ptr", pData + hn, "Ptr", &bin, "Ptr", fsz)
	DllCall("RtlMoveMemory", "Ptr", pData + hn + fsz, "Ptr", &tb, "Ptr", tn)
	try
	{
		req := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		req.SetTimeouts(5000, 5000, 8000, 8000)
		req.Open("POST", Trim(Cfg.WebhookURL), false)
		req.SetRequestHeader("Content-Type", "multipart/form-data; boundary=" bnd)
		req.Send(arr)
	}
}

TestWebhook:
UpdateWindow()
SendWebhook("Lureline webhook test OK (profile " Cfg.ActiveProfile ")", true, Cfg.WebhookShot)
FlashTip("Webhook test sent")
return

; =====================================================================================
;                           INTRO CHECKLIST / SESSION HELPERS
; =====================================================================================
; 1 = done, 0 = missing, -1 = not needed (feature off)
ChkMeter() {
	return MeterCalibrated() ? 1 : 0
}
ChkHud() {
	return IsObject(Points["HudCheck"]) ? 1 : 0
}
ChkPath() {
	p := FindPath(Cfg.ActivePath)
	return (Trim(p) != "" && p != "__NONE__") ? 1 : 0
}
ChkLucky() {
	if (!Cfg.UseLucky)
		return -1
	return IsObject(Points["LuckyBtn"]) ? 1 : 0
}
ChkTrain() {
	return SeqPathsOk(Cfg.TrainStartSeq) ? 1 : 0
}
ChkTrainWatch() {
	if (!Cfg.TrainWatch)
		return -1
	return IsObject(Points["TrainCheck"]) ? 1 : 0
}
ChkEquip() {
	if (!Cfg.ROn1)
		return -1
	return PointsOk(Cfg.RSeq1) ? 1 : 0
}
ChkFood() {
	if (!Cfg.ROn2)
		return -1
	return PointsOk(Cfg.RSeq2) ? 1 : 0
}
ChkSell() {
	if (!Cfg.ROn3)
		return -1
	return (PointsOk(Cfg.RSeq3) && SeqPathsOk(Cfg.RSeq3)) ? 1 : 0
}
ChkRoblox() {
	return RobloxWindows().Length() ? 1 : 0
}

; every path:X in a sequence is recorded
SeqPathsOk(seq) {
	for i, tok in StrSplit(seq, ",")
	{
		tok := Trim(tok)
		if (SubStr(tok, 1, 5) = "path:")
		{
			p := FindPath(SubStr(tok, 6))
			if (Trim(p) = "" || p = "__NONE__")
				return false
		}
	}
	return true
}

; every click:Point in a sequence is set
PointsOk(seq) {
	for i, tok in StrSplit(seq, ",")
	{
		t := StrSplit(Trim(tok), ":")
		cmd := t[1]
		if (cmd = "click" || cmd = "rclick" || cmd = "dclick" || cmd = "move")
		{
			n := Trim(t[2])
			if (n = "" || n = "here" || n = "center" || SubStr(n, 0) = "%")
				continue
			if (!IsObject(Points[n]))
				return false
		}
	}
	return true
}

IntroApplies(modes) {
	return (modes = "All" || modes = Cfg.Mode)
}

RefreshIntro() {
	missing := 0
	for i, it in IntroItems
	{
		r := Func(it.fn).Call()
		if (!IntroApplies(it.modes) && r != 1)
			r := -1
		if (r = 1)
			Paint(it.h, "bg", Clr.green), txt := "✔"
		else if (r = 0)
			Paint(it.h, "bg", Clr.red), txt := "✖", missing += (it.fn != "ChkRoblox")
		else
			Paint(it.h, "bg", Clr.muted), txt := "–"
		GuiControl, 1:, % it.h, %txt%
		Redraw(it.h)
	}
	if (missing)
		t := "Profile """ Cfg.ActiveProfile """  ·  Mode " Cfg.Mode "  ·  " missing " thing(s) still to set up (red)."
	else
		t := "Profile """ Cfg.ActiveProfile """  ·  Mode " Cfg.Mode "  ·  Ready - press " Cfg.StartKey " to start."
	Paint(HIntroSum, "bg", missing ? Clr.amber : Clr.green)
	GuiControl, 1:, %HIntroSum%, %t%
	Redraw(HIntroSum)
}

MissingList() {
	s := ""
	for i, it in IntroItems
	{
		if (it.fn = "ChkRoblox" || !IntroApplies(it.modes))
			continue
		if (Func(it.fn).Call() = 0)
			s .= "  -  " it.label "`n"
	}
	return s
}

IntroGo(a) {
	ShowView(a[1], a[2])
}

LifeAdd() {
	vals := [["Throws", StatThrows], ["Perfect", StatPerfect], ["Lucky", StatLucky], ["X2", StatBonus]
		, ["Routines", StatRoutines], ["Runs", 1], ["RuntimeMs", StatStart ? A_TickCount - StatStart : 0]]
	for i, k in vals
	{
		IniRead, v, %StatsFile%, Totals, % k[1], 0
		v += k[2]
		IniWrite, %v%, %StatsFile%, Totals, % k[1]
	}
	RefreshStatsViews()
}

RefreshLife() {
	if (!HLife)
		return
	st := {}
	for i, k in ["Throws", "Perfect", "Lucky", "X2", "Routines", "Runs", "RuntimeMs", "Catches", "Rare"]
	{
		IniRead, v, %StatsFile%, Totals, %k%, 0
		st[k] := v + 0
	}
	pct := st.Throws ? Round(st.Perfect * 100 / st.Throws) : 0
	hrs := st.RuntimeMs / 3600000.0
	cph := hrs >= 0.05 ? Round(st.Catches / hrs) : "-"
	t := "Sessions " st.Runs "     Total runtime " FmtTime(st.RuntimeMs) "`r`n"
	t .= "Throws " st.Throws "     Perfect " st.Perfect " (" pct "%)     Lucky Throws used " st.Lucky "`r`n"
	t .= "Catches " st.Catches "     Rare catches " st.Rare "     Catches per hour " cph "`r`n"
	t .= "x2 bubbles clicked " st.X2 "     Routines run " st.Routines "`r`n"
	t .= "Most caught: " TopKey("Pets") "     Most common mutation: " TopKey("Mutations")
	GuiControl, 1:, %HLife%, %t%
}

ResetLife() {
	MsgBox, 0x34, Lureline, Reset all lifetime stats (totals, pets, mutations, sizes)?`nThe catch history file Catches.csv is kept.
	IfMsgBox, No
		return
	FileDelete, %StatsFile%
	RefreshStatsViews()
}

FinishAction() {
	if (!InStr(Cfg.FinishAction, "Close Roblox"))
		return
	SetStatus("Closing Roblox")
	Loop, 8
	{
		Process, Close, RobloxPlayerBeta.exe
		if (!ErrorLevel)
			break
		Sleep, 300
	}
	if (InStr(Cfg.FinishAction, "Lureline"))
	{
		SaveGlobal()
		ExitApp
	}
}

; =====================================================================================
;                          STORAGE / PAUSE / STATS VIEWS
; =====================================================================================
InitStorage() {
	DataDir := A_AppData "\Lureline"
	if (!InStr(FileExist(DataDir), "D"))
		FileCreateDir, %DataDir%
	test := DataDir "\write.test"
	FileDelete, %test%
	FileAppend, ok, %test%
	if (ErrorLevel || !FileExist(test))
	{
		; AppData not writable -> keep everything next to the script
		DataDir := A_ScriptDir "\Lureline Data"
		if (!InStr(FileExist(DataDir), "D"))
			FileCreateDir, %DataDir%
	}
	FileDelete, %test%
	SettingsFile := DataDir "\Config.ini"
	StatsFile := DataDir "\Stats.ini"
	CatchLog := DataDir "\Catches.csv"
	ProfilesDir := DataDir "\Profiles"
	; move data of older versions that lived next to the script
	for i, old in [A_ScriptDir "\DeepFeed_Settings.ini", A_ScriptDir "\Lureline_Settings.ini"]
	{
		if (FileExist(SettingsFile) || !FileExist(old))
			continue
		FileCopy, %old%, %SettingsFile%
		for j, k in ["Throws", "Perfect", "Lucky", "X2", "Routines", "Runs", "RuntimeMs"]
		{
			IniRead, v, %old%, Stats, %k%, 0
			if (v != 0)
				IniWrite, %v%, %StatsFile%, Totals, %k%
		}
	}
	if (!InStr(FileExist(ProfilesDir), "D") && InStr(FileExist(A_ScriptDir "\Profiles"), "D"))
		FileCopyDir, %A_ScriptDir%\Profiles, %ProfilesDir%
}

OpenDataFolder() {
	Run, %DataDir%
}

OpenCatchLog() {
	if (FileExist(CatchLog))
		Run, %CatchLog%
	else
		FlashTip("No catches recorded yet")
}

IsNum(v) {
	if v is number
		return true
	return false
}

PauseHotkey:
if (!Running)
	return
if (!IsPaused)
{
	IsPaused := true
	ReleaseAll()
	SetStatus("Paused - press " Cfg.PauseKey " to continue")
	GuiControl, 1:, %HPill%, % "⏸  Paused"
	if (RobloxHwnd && WindowRect(RobloxHwnd))
		ToolTip, % "Lureline PAUSED  (" Cfg.PauseKey " = continue, " Cfg.StartKey " = stop)", ClientX + 8, ClientY + 8, 7
	Pause, On, 1
}
else
{
	IsPaused := false
	ToolTip, , , , 7
	SetRunVisual(true)
	SetStatus("Resumed")
	Pause, Off, 1
}
return

RefreshStatsViews() {
	RefreshLife()
	if (HStatSession)
		GuiControl, 1:, %HStatSession%, % SessionText()
	if (HStatCatches)
		GuiControl, 1:, %HStatCatches%, % RecentCatchesText(60)
	if (HStatPets)
		GuiControl, 1:, %HStatPets%, % PetsText()
}

SessionText() {
	if (!StatStart)
		return "No session yet - press " Cfg.StartKey " to start."
	ms := (Running ? A_TickCount : (SessionEnd ? SessionEnd : A_TickCount)) - StatStart
	hrs := ms / 3600000.0
	tph := hrs >= 0.02 ? Round(StatThrows / hrs) : "-"
	cph := hrs >= 0.02 ? Round(StatCatches / hrs) : "-"
	pct := StatThrows ? Round(StatPerfect * 100 / StatThrows) : 0
	t := "Runtime " FmtTime(ms) (Running ? "   (running)" : "   (finished)") "     Mode " Cfg.Mode "`r`n"
	t .= "Throws " StatThrows " (" tph " / h)     Perfect " StatPerfect " (" pct "%)     Lucky used " StatLucky "`r`n"
	t .= "Catches " StatCatches " (" cph " / h)     x2 bubbles " StatBonus "     Routines " StatRoutines "`r`n"
	t .= "Last catch: " (LastCatchText = "" ? "-" : LastCatchText)
	return t
}

RecentCatchesText(n) {
	if (!FileExist(CatchLog))
		return "No catches recorded yet. Turn on the recognizer (Stats > Recognizer) and throw!"
	FileRead, raw, %CatchLog%
	lines := StrSplit(Trim(raw, "`r`n"), "`n", "`r")
	out := Format("{:-17} {:-10} {:-26} {:-10} {}", "TIME", "MUTATION", "ANIMAL", "SIZE", "INCOME") "`r`n"
	cnt := 0
	i := lines.Length()
	while (i >= 1 && cnt < n)
	{
		f := StrSplit(lines[i], ";")
		i--
		if (f.Length() < 6 || f[1] = "Time" || InStr(f[1], "sep="))
			continue
		cnt++
		out .= Format("{:-17} {:-10} {:-26} {:-10} {}", SubStr(f[1], 1, 16), f[3], SubStr(f[4], 1, 25), f[5], f[6])
		out .= (f[7] = "yes" ? "  [lucky]" : "") (f[8] = "yes" ? "  [RARE]" : "") "`r`n"
	}
	return cnt ? out : "No catches recorded yet."
}

PetsText() {
	t := "ANIMALS`r`n" SectionSorted("Pets", 40) "`r`n"
	t .= "MUTATIONS`r`n" SectionSorted("Mutations", 20) "`r`n"
	t .= "SIZES`r`n" SectionSorted("Sizes", 20)
	return t
}

SectionSorted(sec, top := 40) {
	IniRead, raw, %StatsFile%, %sec%
	if (raw = "" || raw = "ERROR")
		return "  (none yet)`r`n"
	lst := ""
	Loop, Parse, raw, `n, `r
	{
		p := InStr(A_LoopField, "=")
		if (!p)
			continue
		lst .= SubStr(A_LoopField, p + 1) "`t" SubStr(A_LoopField, 1, p - 1) "`n"
	}
	Sort, lst, N R
	out := "", i := 0
	Loop, Parse, lst, `n
	{
		if (A_LoopField = "")
			continue
		if (++i > top)
			break
		f := StrSplit(A_LoopField, "`t")
		out .= Format("  {:6}x   {}", f[1], f[2]) "`r`n"
	}
	return out
}

TopKey(sec) {
	IniRead, raw, %StatsFile%, %sec%
	best := "-", bv := 0
	Loop, Parse, raw, `n, `r
	{
		p := InStr(A_LoopField, "=")
		if (!p)
			continue
		v := SubStr(A_LoopField, p + 1) + 0
		if (v > bv)
			bv := v, best := SubStr(A_LoopField, 1, p - 1) " (" v ")"
	}
	return best
}

IniInc(sec, key) {
	IniRead, v, %StatsFile%, %sec%, %key%, 0
	v += 1
	IniWrite, %v%, %StatsFile%, %sec%, %key%
}

; =====================================================================================
;                                  CATCH RECOGNIZER
; =====================================================================================
; returns 1 = catch recorded, 2 = catch screen seen but not readable yet, 0 = nothing
TryRecognizeCatch() {
	if (!GetCatchRect(x, y, w, h))
		return 0
	txt := OcrScreen(x, y, w, h)
	if (txt = "")
		return 0
	c := ParseCatch(txt)
	if (!IsObject(c))
		return (RegExMatch(txt, "i)tap\s*to\s*c|\$\s*\d") ? 2 : 0)
	c.lucky := CurThrowLucky
	CatchDone := true
	RecordCatch(c)
	return 1
}

GetCatchRect(ByRef x, ByRef y, ByRef w, ByRef h) {
	if (GetPt("CatchTL", x1, y1) && GetPt("CatchBR", x2, y2))
		x := Min(x1, x2), y := Min(y1, y2), w := Abs(x2 - x1) + 1, h := Abs(y2 - y1) + 1
	else
		x := ClientX, y := ClientY + Round(ClientH * 0.55), w := ClientW, h := Round(ClientH * 0.42)
	return (w > 20 && h > 20)
}

; Catch screen, top to bottom: [mutation]  NAME  [size]  $income/s (xN)  tap to continue
ParseCatch(txt) {
	lines := []
	Loop, Parse, txt, `n, `r
	{
		t := Trim(A_LoopField)
		if (t = "" || RegExMatch(t, "i)tap\s*to|lucky\s*throw|godly|luck\s*!"))
			continue
		lines.Push(t)
	}
	inc := 0
	for i, t in lines
	{
		if (RegExMatch(t, "\$\s*\d") || RegExMatch(t, "i)\d\s*[a-z]*\s*/\s*s\b"))
		{
			inc := i
			break
		}
	}
	if (inc < 2)
		return ""
	idx := inc - 1, size := ""
	if (IsSizeWord(lines[idx]) && idx > 1)
		size := lines[idx], idx--
	name := Trim(RegExReplace(lines[idx], "[^A-Za-z0-9 '\-]", ""))
	mut := ""
	if (idx > 1)
	{
		m := Trim(lines[idx - 1])
		if (RegExMatch(m, "^[A-Za-z]{3,14}$") && !IsSizeWord(m))
			mut := m
	}
	if (StrLen(name) < 3)
		return ""
	income := RegExReplace(lines[inc], "i)\(\s*x\s*\d+\s*\)", "")
	income := RegExReplace(income, "\s+", "")
	return {mut: Nice(mut), name: Nice(name), size: Nice(size), income: income}
}

IsSizeWord(t) {
	for i, w in StrSplit(Cfg.SizeList, "|")
	{
		if (Trim(w) != "" && Trim(t) = Trim(w))
			return true
	}
	return false
}

Nice(s) {
	StringUpper, s, s, T
	return s
}

IsRare(c) {
	for i, w in StrSplit(Cfg.RareList, "|")
	{
		w := Trim(w)
		if (w != "" && (c.mut = w || c.size = w || InStr(c.name, w)))
			return true
	}
	return false
}

RecordCatch(c) {
	StatCatches++, LastProgress := A_TickCount, StallAlerted := false
	key := RegExReplace(c.name, "[=\[\];]", "")
	IniInc("Pets", key)
	IniInc("Mutations", c.mut = "" ? "None" : c.mut)
	IniInc("Sizes", c.size = "" ? "Normal" : c.size)
	IniInc("Totals", "Catches")
	rare := IsRare(c)
	if (rare)
		IniInc("Totals", "Rare")
	FormatTime, ts, , yyyy-MM-dd HH:mm:ss
	if (!FileExist(CatchLog))
		FileAppend, sep=;`nTime;Profile;Mutation;Animal;Size;Income;Lucky;Rare`n, %CatchLog%, UTF-8-RAW
	row := ts ";" Cfg.ActiveProfile ";" c.mut ";" c.name ";" c.size ";" c.income ";" (c.lucky ? "yes" : "") ";" (rare ? "yes" : "")
	FileAppend, %row%`n, %CatchLog%, UTF-8-RAW
	LastCatchText := Trim(c.mut " " c.name) (c.size != "" ? " (" c.size ")" : "") "  " c.income
	SetStatus("Caught " LastCatchText)
	if (rare)
	{
		if (Cfg.RareShot)
		{
			dir := DataDir "\Catches"
			if (!InStr(FileExist(dir), "D"))
				FileCreateDir, %dir%
			FormatTime, fts, , yyyyMMdd_HHmmss
			SaveRobloxPng(dir "\" fts "_" RegExReplace(c.name, "[^\w ]") ".png")
		}
		if (Cfg.RareNotify)
		{
			ping := Trim(Cfg.WebhookPing)
			SendWebhook((ping != "" ? "<@" ping "> " : "") "🌟 **Rare catch:** " LastCatchText (c.lucky ? "  (Lucky Throw)" : ""), false, true)
		}
	}
}

TestRecognizer() {
	if (!UpdateWindow())
	{
		GuiControl, 1:, %HOcrOut%, Roblox window not found.
		return
	}
	if (!Ocr_Init())
	{
		GuiControl, 1:, %HOcrOut%, % "Windows text recognition is not available.`r`nNeeds Windows 10/11 with an OCR language (Settings > Time & language > Language: English is enough)."
		return
	}
	GetCatchRect(x, y, w, h)
	t0 := A_TickCount
	txt := OcrScreen(x, y, w, h)
	ms := A_TickCount - t0
	c := ParseCatch(txt)
	out := "Read in " ms " ms:`r`n" StrReplace(Trim(txt, "`n"), "`n", "  |  ") "`r`n`r`n"
	if (IsObject(c))
		out .= "Mutation: " (c.mut = "" ? "-" : c.mut) "   Animal: " c.name "   Size: " (c.size = "" ? "-" : c.size) "   Income: " c.income (IsRare(c) ? "   -> RARE" : "")
	else
		out .= "No catch screen recognised in the text area."
	GuiControl, 1:, %HOcrOut%, %out%
}

ChkOcr() {
	if (!Cfg.PetRecog)
		return -1
	return Ocr_Init() ? 1 : 0
}

; =====================================================================================
;              WINDOWS OCR  (Windows.Media.Ocr through WinRT, Windows 10+)
; =====================================================================================
Ocr_Init() {
	static tried := false
	if (tried)
		return (OcrEngine != 0)
	tried := true
	if (!Ocr_Factory("Windows.Media.Ocr.OcrEngine", "{5BFFA85A-3384-3540-9940-699120D428A8}", OcrStatics))
		return false
	if (!Ocr_Factory("Windows.Graphics.Imaging.BitmapDecoder", "{438CCB26-BCEF-4E95-BAD6-23A822E58D01}", OcrDecoderStatics))
		return false
	DllCall(NumGet(NumGet(OcrStatics + 0) + 6 * A_PtrSize), "Ptr", OcrStatics, "UInt*", OcrMaxDim)
	eng := 0
	DllCall(NumGet(NumGet(OcrStatics + 0) + 10 * A_PtrSize), "Ptr", OcrStatics, "Ptr*", eng)
	if (!eng)
	{
		lf := 0
		if (Ocr_Factory("Windows.Globalization.Language", "{9B0252AC-0C27-44F8-B792-9793FB66C63E}", lf))
		{
			hs := Ocr_HStr("en-US"), lang := 0
			DllCall(NumGet(NumGet(lf + 0) + 6 * A_PtrSize), "Ptr", lf, "Ptr", hs, "Ptr*", lang)
			DllCall("combase\WindowsDeleteString", "Ptr", hs)
			if (lang)
				DllCall(NumGet(NumGet(OcrStatics + 0) + 9 * A_PtrSize), "Ptr", OcrStatics, "Ptr", lang, "Ptr*", eng)
		}
	}
	OcrEngine := eng
	if (!eng)
		OcrState := "broken"
	return (eng != 0)
}

Ocr_Factory(cls, iid, ByRef out) {
	out := 0
	hs := Ocr_HStr(cls)
	VarSetCapacity(g, 16, 0)
	DllCall("ole32\CLSIDFromString", "WStr", iid, "Ptr", &g)
	r := DllCall("combase\RoGetActivationFactory", "Ptr", hs, "Ptr", &g, "Ptr*", out, "UInt")
	DllCall("combase\WindowsDeleteString", "Ptr", hs)
	return (r = 0 && out)
}

Ocr_HStr(s) {
	h := 0
	DllCall("combase\WindowsCreateString", "WStr", s, "UInt", StrLen(s), "Ptr*", h)
	return h
}

; waits for an IAsyncOperation and replaces it with its result
Ocr_Wait(ByRef obj) {
	if (!obj)
		return false
	info := ComObjQuery(obj, "{00000036-0000-0000-C000-000000000046}")
	if (!info)
		return false
	st := 0, t0 := A_TickCount
	Loop
	{
		DllCall(NumGet(NumGet(info + 0) + 7 * A_PtrSize), "Ptr", info, "UInt*", st)
		if (st != 0 || A_TickCount - t0 > 4000)
			break
		Sleep, 5
	}
	ObjRelease(info)
	res := 0
	if (st = 1)
		DllCall(NumGet(NumGet(obj + 0) + 8 * A_PtrSize), "Ptr", obj, "Ptr*", res)
	ObjRelease(obj)
	obj := res
	return (res != 0)
}

Ocr_Close(obj) {
	c := ComObjQuery(obj, "{30D5A829-7FA4-4026-83BB-D75BAE4EA99E}")
	if (c)
	{
		DllCall(NumGet(NumGet(c + 0) + 6 * A_PtrSize), "Ptr", c)
		ObjRelease(c)
	}
}

; screen area -> HBITMAP -> BMP stream -> IRandomAccessStream
Ocr_Stream(x, y, w, h) {
	sdc := DllCall("GetDC", "Ptr", 0, "Ptr")
	mdc := DllCall("CreateCompatibleDC", "Ptr", sdc, "Ptr")
	hbm := DllCall("CreateCompatibleBitmap", "Ptr", sdc, "Int", w, "Int", h, "Ptr")
	old := DllCall("SelectObject", "Ptr", mdc, "Ptr", hbm, "Ptr")
	DllCall("BitBlt", "Ptr", mdc, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", sdc, "Int", x, "Int", y, "UInt", 0x40CC0020)
	DllCall("SelectObject", "Ptr", mdc, "Ptr", old)
	DllCall("DeleteDC", "Ptr", mdc)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", sdc)
	ist := 0, pic := 0, ras := 0, size := 0
	DllCall("ole32\CreateStreamOnHGlobal", "Ptr", 0, "Int", 1, "Ptr*", ist, "UInt")
	VarSetCapacity(pd, 8 + A_PtrSize * 2, 0)
	NumPut(8 + A_PtrSize * 2, pd, 0, "UInt"), NumPut(1, pd, 4, "UInt"), NumPut(hbm, pd, 8, "Ptr")
	VarSetCapacity(g1, 16, 0), DllCall("ole32\CLSIDFromString", "WStr", "{7BF80980-BF32-101A-8BBB-00AA00300CAB}", "Ptr", &g1)
	DllCall("oleaut32\OleCreatePictureIndirect", "Ptr", &pd, "Ptr", &g1, "Int", 0, "Ptr*", pic, "UInt")
	if (pic && ist)
	{
		DllCall(NumGet(NumGet(pic + 0) + 15 * A_PtrSize), "Ptr", pic, "Ptr", ist, "Int", 1, "Int*", size, "UInt")
		VarSetCapacity(g2, 16, 0), DllCall("ole32\CLSIDFromString", "WStr", "{905A0FE1-BC53-11DF-8C49-001E4FC686DA}", "Ptr", &g2)
		DllCall("shcore\CreateRandomAccessStreamOverStream", "Ptr", ist, "UInt", 0, "Ptr", &g2, "Ptr*", ras, "UInt")
	}
	if (pic)
		ObjRelease(pic)
	if (ist)
		ObjRelease(ist)
	DllCall("DeleteObject", "Ptr", hbm)
	return ras
}

OcrScreen(x, y, w, h) {
	if (!Ocr_Init())
		return ""
	if (OcrMaxDim)
		w := Min(w, OcrMaxDim), h := Min(h, OcrMaxDim)
	stream := Ocr_Stream(x, y, w, h)
	if (!stream)
		return ""
	dec := 0, fws := 0, sb := 0, res := 0, text := ""
	DllCall(NumGet(NumGet(OcrDecoderStatics + 0) + 14 * A_PtrSize), "Ptr", OcrDecoderStatics, "Ptr", stream, "Ptr*", dec)
	if (Ocr_Wait(dec))
	{
		fws := ComObjQuery(dec, "{FE287C9A-420C-4963-87AD-691436E08383}")
		if (fws)
			DllCall(NumGet(NumGet(fws + 0) + 6 * A_PtrSize), "Ptr", fws, "Ptr*", sb)
		if (Ocr_Wait(sb))
		{
			DllCall(NumGet(NumGet(OcrEngine + 0) + 6 * A_PtrSize), "Ptr", OcrEngine, "Ptr", sb, "Ptr*", res)
			if (Ocr_Wait(res))
			{
				lines := 0, cnt := 0
				DllCall(NumGet(NumGet(res + 0) + 6 * A_PtrSize), "Ptr", res, "Ptr*", lines)
				if (lines)
				{
					DllCall(NumGet(NumGet(lines + 0) + 7 * A_PtrSize), "Ptr", lines, "UInt*", cnt)
					Loop, %cnt%
					{
						ln := 0, hs := 0, len := 0
						DllCall(NumGet(NumGet(lines + 0) + 6 * A_PtrSize), "Ptr", lines, "UInt", A_Index - 1, "Ptr*", ln)
						if (!ln)
							continue
						DllCall(NumGet(NumGet(ln + 0) + 7 * A_PtrSize), "Ptr", ln, "Ptr*", hs)
						buf := DllCall("combase\WindowsGetStringRawBuffer", "Ptr", hs, "UInt*", len, "Ptr")
						text .= StrGet(buf, len, "UTF-16") "`n"
						ObjRelease(ln)
					}
					ObjRelease(lines)
				}
			}
		}
	}
	if (sb)
	{
		Ocr_Close(sb)
		ObjRelease(sb)
	}
	if (res)
		ObjRelease(res)
	if (fws)
		ObjRelease(fws)
	if (dec)
		ObjRelease(dec)
	Ocr_Close(stream)
	ObjRelease(stream)
	return text
}

; =====================================================================================
;                                       UPDATES
; =====================================================================================
CheckUpdateAuto:
CheckForUpdate(false)
return

CheckUpdateManual() {
	CheckForUpdate(true)
}

OpenRepo() {
	Run, % "https://github.com/" RepoOwner "/" RepoName
}

CheckForUpdate(manual := false) {
	latest := ""
	try
	{
		req := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		req.SetTimeouts(3000, 3000, 4000, 4000)
		req.Open("GET", "https://api.github.com/repos/" RepoOwner "/" RepoName "/releases/latest", false)
		req.SetRequestHeader("User-Agent", "Lureline-Updater")
		req.SetRequestHeader("Accept", "application/vnd.github+json")
		req.Send()
		if (req.Status = 200 && RegExMatch(req.ResponseText, """tag_name""\s*:\s*""v?([0-9]+\.[0-9]+\.[0-9]+)""", m))
			latest := m1
	}
	if (latest = "")
	{
		if (manual)
			MsgBox, 48, Lureline, Could not reach GitHub to check for updates.
		return
	}
	if (!VersionNewer(latest, AppVersion))
	{
		if (manual)
			MsgBox, 64, Lureline, % "You have the newest version (" AppStage " " AppVersion ")."
		return
	}
	if (!manual && Cfg.UpdateMode = "Install automatically")
	{
		SetStatus("Installing update " latest "...")
		ToolTip, % "Lureline: installing update " latest " ...", 20, 20, 4
		InstallUpdate()
		return
	}
	MsgBox, 0x24, Lureline update, % "Update Lureline to version " latest "?`n`nYou have: " AppStage " " AppVersion "`n`nYour settings, profiles and stats are kept.`n(You can turn this question off: Settings > Interface > Updates.)"
	IfMsgBox, No
		return
	InstallUpdate()
}

ShowWhatsNew(oldVer) {
	ShowView("Help", "Changelog")
	t := HelpChangelog()
	news := ""
	if (RegExMatch(t, "s)(" AppStage " \Q" AppVersion "\E.*?)(?=\R\R\w+ \d+\.\d+\.\d+|$)", m))
		news := m1
	MsgBox, 64, Lureline updated, % "Lureline was updated from " oldVer " to " AppStage " " AppVersion ".`n`nWhat's new:`n`n" (news != "" ? news : "See Help > Changelog.")
}

VersionNewer(a, b) {
	pa := StrSplit(a, "."), pb := StrSplit(b, ".")
	Loop, 3
	{
		x := pa[A_Index] + 0, y := pb[A_Index] + 0
		if (x != y)
			return (x > y)
	}
	return false
}

InstallUpdate() {
	if (Running)
		StopRun("Updating")
	tmp := A_ScriptDir "\Lureline.update.tmp"
	FileDelete, %tmp%
	UrlDownloadToFile, % "https://github.com/" RepoOwner "/" RepoName "/releases/latest/download/Lureline.ahk", %tmp%
	ok := !ErrorLevel && FileExist(tmp)
	if (ok)
	{
		FileRead, chk, %tmp%
		ok := InStr(chk, "global AppVersion") && InStr(chk, "RunMain(")
		if (ok && RegExMatch(chk, "global AppVersion := ""([0-9.]+)""", dv) && !VersionNewer(dv1, AppVersion))
		{
			FileDelete, %tmp%
			MsgBox, 64, Lureline, % "The release file on GitHub is still version " dv1 ".`nThe update is probably being published right now - try again in a few minutes."
			return
		}
	}
	if (!ok)
	{
		FileDelete, %tmp%
		MsgBox, 0x34, Lureline, The update could not be downloaded.`n`nOpen the download page instead?
		IfMsgBox, Yes
			Run, % "https://github.com/" RepoOwner "/" RepoName "/releases/latest"
		return
	}
	FileCopy, %A_ScriptFullPath%, %A_ScriptFullPath%.bak, 1
	FileMove, %tmp%, %A_ScriptFullPath%, 1
	if (ErrorLevel)
	{
		MsgBox, 48, Lureline, Could not replace the script file (is the folder write-protected?).`nThe download is in:`n%tmp%
		return
	}
	SaveGlobal()
	if (Dirty && Cfg.AutoSave)
		SaveSettings()
	Reload
}

; =====================================================================================
;                                       HELP TEXT
; =====================================================================================
HelpGuide() {
	t =
	(LTrim %
	1. Roblox windowed or fullscreen, any size. Do not resize after setting positions.

	2. Positions: every "Set" button arms a position. Hover the spot in Roblox
	   and press the capture key (F6). "Pick" does the same for colours.
	   Settings > Tools > Show all positions draws them on screen.

	3. AUTO THROW (Mode = Throw on Home)
	   - Auto Throw > Meter: stand on the throw zone so the meter shows,
	     set Meter top and Meter bottom INSIDE the bar. Test meter.
	   - Auto Throw > Landing: set HUD check on the orange Animals paw and
	     pick HUD colour on the same spot. Test HUD check must say VISIBLE
	     normally and HIDDEN while the meter / flight is shown.
	   - Walk Paths: record landing -> throw zone (F8), select it on
	     Auto Throw > General.
	   - Optional: Lucky Throws (Auto Throw > Lucky).

	4. AUTO TRAIN (Mode = Train on Home)
	   - Record "To Bar" (landing / spawn -> yellow pad of the pull-up bar).
	   - x2 Bonus: works without setup. Use Test detection while training.
	   - Optional: STOP button watch restarts training if it stops.

	5. EQUIP BEST / BUY FOOD / SELL: turn on, set their Positions, Test now.
	   In Throw mode they run right after landing at your base.

	6. Press F1 (or the Start button). Press F1 again to stop at any time.

	PROFILES (selector at the top, ⋯ menu next to it)
	   Every profile has its own settings, positions and walk paths.
	   The ⋯ menu: new / duplicate / delete, copy share code, import a
	   share code from the clipboard, undo last save, auto-save on/off.

	STATS + CATCH RECOGNIZER (Stats)
	   Lifetime totals, recent catches and pet / mutation / size counts.
	   The recognizer reads the catch screen before it is tapped away.

	PAUSE
	   F4 pauses where the macro is (keys released), F4 again continues.

	MULTI-ACCOUNT (Accounts)
	   Run several Roblox windows. Give every account its own profile and
	   window number; Lureline rotates between them every few minutes.

	TROUBLESHOOTING
	- Meter never detected: re-set the meter points while it is visible,
	  raise Marker tolerance.
	- Stuck after the throw: HUD check / colour wrong (Test HUD check).
	- Clicks ignored on menus: keep Mouse jiggle on, use longer waits.
	- Path drifts: re-record; camera must face the same way as when recording.
	- x2 bubbles missed: lower Min bubble size or Scan step, raise Purple
	  tolerance. Wrong clicks: raise White min brightness / Min size.
	)
	return t
}

HelpSeq() {
	t =
	(LTrim %
	Sequences are comma separated steps:

	  wait:500            sleep 500 ms
	  key:e               tap a key          key:e:3   tap 3 times
	  hold:w:1200         hold a key for 1200 ms
	  down:w  /  up:w     press / release (combine for diagonals)
	  click               click the centre of the Roblox window
	  click:here          click where the mouse is
	  click:EquipBestBtn  click a saved position
	  click:50%:80%       click at percent of the window
	  rclick:<target>     right click
	  dclick:<target>     double click
	  move:<target>       only move the mouse
	  scroll:up:3         mouse wheel (up / down, count)
	  path:Base 1         run a walk path by name (or path:1)
	  reset               reset character (Esc, R, Enter)
	  focus               activate the Roblox window

	Key names: w a s d Space LShift Left Right e 1 2 ... Esc Enter Tab

	Saved positions:
	  MeterTop MeterBottom LuckyBtn HudCheck AnimalsBtn EquipBestBtn
	  CloseBtn ShopBtn BuyFoodBtn SellAllBtn TrainCheck X2TL X2BR CatchTL CatchBR
	  Custom1 Custom2 Custom3 Custom4

	Examples
	  Equip Best:  click:AnimalsBtn, wait:900, click:EquipBestBtn, wait:700, click:CloseBtn
	  Train start: path:To Bar, wait:800
	  Recovery:    reset, wait:7000
	)
	return t
}

HelpChangelog() {
	t =
	(LTrim %
	Versions: MAJOR.MINOR.PATCH  -  fixes raise the last number,
	new features the middle one, big reworks the first one.

	BETA 0.3.2  -  fixes
	- Fixed: the whole window was black and buttons / fields did not react
	  (control handles were stored in two different number formats).
	- Fixed: colour conversion could return black.
	- Title bar follows the Lureline colours on Windows 11.
	- Updater reads the version of the published release and refuses to
	  install a file that is not newer (no update loops).

	BETA 0.3.1  -  first public release
	- Auto Throw: perfect release on the vertical meter (+20), Lucky Throws
	  with verification and purchase-prompt safety stop, skip of the flight
	  and catch screens, recovery when the meter does not show up.
	- Walk-path recorder with 8 slots (one per base position / errand).
	- Auto Train: walks onto the pull-up pad, clicks x2 bubbles (round purple
	  blob + white hand detector), restarts when training stops.
	- Routines: Equip Best, Buy Food, Sell and 3 custom timed sequences.
	- Catch recognizer (Windows OCR): mutation, animal, size and income of
	  every catch; rare catches on Discord + screenshots.
	- Stats page: session + lifetime totals, catch history (Catches.csv),
	  pet / mutation / size counts.
	- "Start here" checklist, hints under every setting, start-up check.
	- Profiles with share codes, auto-save, undo last save.
	- Multi-account rotation across several Roblox windows.
	- Discord webhook: summaries, alerts with ping, screenshots, stall
	  detection.
	- Pause / resume, session time limit, close Roblox when finished.
	- Data in %AppData%\Lureline (Config.ini, Stats.ini, Profiles, Catches.csv).
	- Updates from GitHub: asks on start (or installs automatically, or off),
	  shows what's new after updating; the old script is kept as .bak.
	)
	return t
}
