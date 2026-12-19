; Pinyin tone marks for AutoHotkey v2
; Type each syllable followed by its tone number (1-4):
;   Han4zi4 -> Hànzì,  Zhong1guo2 -> Zhōngguó,  Xi1'an1 -> Xī'ān
; ü: type v or u:  (lv4 / lu:4 -> lǜ);  lv0 / lv5 -> lü (no tone)
; Only fires at the start of a word, so win10, user1, ipv4 are left alone.
; Starts OFF. Ctrl+Alt+P or the tray menu toggles it; tray menu also has "Run at startup".

#Requires AutoHotkey v2.0
#SingleInstance Force

marks := Map(
    "a", ["ā", "á", "ǎ", "à"],
    "e", ["ē", "é", "ě", "è"],
    "i", ["ī", "í", "ǐ", "ì"],
    "o", ["ō", "ó", "ǒ", "ò"],
    "u", ["ū", "ú", "ǔ", "ù"],
    "v", ["ǖ", "ǘ", "ǚ", "ǜ"]
)
finals := [
    "iang", "iong", "uang",
    "ang", "eng", "ian", "iao", "ing", "ong", "uai", "uan", "van",
    "ai", "an", "ao", "ei", "en", "er", "ia", "ie", "in", "iu", "ou",
    "ua", "ue", "ui", "un", "uo", "ve", "vn",
    "a", "e", "i", "o", "u", "v"
]
initials := ["", "b", "p", "m", "f", "d", "t", "n", "l", "g", "k", "h",
             "j", "q", "x", "zh", "ch", "sh", "r", "z", "c", "s", "y", "w"]

TonePos(final) {
    if p := InStr(final, "a")
        return p
    if p := InStr(final, "e")
        return p
    if p := InStr(final, "ou")
        return p
    pos := 0
    Loop Parse final
        if InStr("iouv", A_LoopField)
            pos := A_Index
    return pos
}

; --- QoL: skip password managers / terminals / spreadsheets ---
GroupAdd "NoPinyin", "ahk_exe KeePassXC.exe"
GroupAdd "NoPinyin", "ahk_exe 1Password.exe"
GroupAdd "NoPinyin", "ahk_exe WindowsTerminal.exe"
GroupAdd "NoPinyin", "ahk_exe EXCEL.EXE"
HotIf (*) => !WinActive("ahk_group NoPinyin")

; Rough pinyin phonotactics: which finals may follow which initial.
Valid(ini, f) {
    static y := " a e ao ou an in ang ing ong i u ue uan un "
    static w := " a o ai ei an en ang eng u "
    if ini = ""                     ; any bare final, so i1 -> ī, v3 -> ǚ also work
        return true
    if ini = "y"
        return InStr(y, " " f " ")
    if ini = "w"
        return InStr(w, " " f " ")
    if f = "er"
        return false
    if SubStr(f, 1, 1) = "v"
        return ini = "n" || ini = "l"
    if InStr("jqx", ini)
        return SubStr(f, 1, 1) = "i" || f = "u" || f = "ue" || f = "uan" || f = "un"
    if f = "ue"
        return false
    if f = "o"
        return InStr(" b p m f l ", " " ini " ")
    if SubStr(f, 1, 1) = "i" && f != "i"
        return InStr(" b p m d t n l ", " " ini " ")
    return true
}

; Whole syllables (initial + final) WITHOUT "?": a hotstring only fires at the
; start of a word (or right after a previous replacement, because the recognizer
; buffer is emptied after every * auto-replace). This stops user1, win10, ipv4...
; Registered longest-first, because the first-defined match wins.
pairs := []
for ini in initials
    for final in finals
        if Valid(ini, final) {
            pos := TonePos(final)
            vowel := SubStr(final, pos, 1)
            Loop 4 {
                toned := StrReplace(ini SubStr(final, 1, pos - 1) marks[vowel][A_Index] SubStr(final, pos + 1), "v", "ü")
                pairs.Push([ini final A_Index, toned])
                if InStr(final, "v")                                   ; u: alternative for ü
                    pairs.Push([ini StrReplace(final, "v", "u:") A_Index, toned])
            }
            if InStr(final, "v")                                       ; neutral: lv0 lu:0 lve5
                for d in ["0", "5"] {
                    pairs.Push([ini final d, StrReplace(ini final, "v", "ü")])
                    pairs.Push([ini StrReplace(final, "v", "u:") d, StrReplace(ini final, "v", "ü")])
                }
        }
Loop 8 {
    len := 9 - A_Index
    for p in pairs
        if StrLen(p[1]) = len
            Hotstring(":*:" p[1], p[2])
}
HotIf

; --- QoL: tray tooltip + menu toggle; AHK swaps to the suspended "S" icon itself ---
UpdateState() {
    A_IconTip := "Pinyin tones: " (A_IsSuspended ? "OFF" : "ON")
    A_TrayMenu.ToggleCheck("Pinyin tones on")
}
A_TrayMenu.Insert("1&", "Pinyin tones on", (*) => Toggle())
A_TrayMenu.Insert("2&", "Run at startup", ToggleStartup)
startupLnk := A_Startup "\pinyin-tones.lnk"
if FileExist(startupLnk)
    A_TrayMenu.Check("Run at startup")
A_TrayMenu.Insert("3&")
Suspend true                          ; start OFF; Ctrl+Alt+P turns it on
A_IconTip := "Pinyin tones: OFF"

ToggleStartup(name, *) {
    global startupLnk
    if FileExist(startupLnk)
        FileDelete startupLnk
    else
        FileCreateShortcut A_ScriptFullPath, startupLnk, A_ScriptDir
    A_TrayMenu.ToggleCheck(name)
}

Toggle() {
    Suspend -1
    UpdateState()
    ToolTip "Pinyin tones: " (A_IsSuspended ? "OFF" : "ON")
    SetTimer () => ToolTip(), -1200
}

#SuspendExempt
^!p::Toggle()
#SuspendExempt false
