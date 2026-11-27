# 🦊 Lureline

**An AutoHotkey helper for the Roblox game _Throw Food For Animals_.**
It throws perfectly, walks back on its own, trains, clicks the x2 bubbles, equips your best animals, and keeps track of every catch.

![version](https://img.shields.io/badge/version-BETA%200.3.2-f5a524)
![AutoHotkey](https://img.shields.io/badge/AutoHotkey-v1.1-334455)
![platform](https://img.shields.io/badge/platform-Windows%2010%20%2F%2011-0f1a17)
![license](https://img.shields.io/badge/license-MIT-34d399)

> **BETA:** Lureline is new. Expect rough edges and please [report bugs](../../issues/new?template=bug_report.md).

---

## ✨ Features

| | |
|---|---|
| 🥕 **Auto Throw** | Reads the vertical throw meter and releases at the top (+20), compensating for click delay. It skips the flight and catch screens and detects when you land. |
| 🍀 **Lucky Throws** | Uses your Lucky Throws, checks that each one actually locked the meter, and counts your remaining uses down. If a Robux purchase prompt could appear, it stops instead of clicking. |
| 🗺 **Walk paths** | Records your walk from the landing spot to the throw zone (F8). There are 8 slots, one for each base position or errand. |
| 🏋 **Auto Train** | Gets you onto the pull-up bar and clicks the random **x2** bubbles. It restarts training if it stops. |
| 🐾 **Routines** | Equip Best, Buy Food, Sell, and three custom timed sequences. |
| 📈 **Stats + catch recognizer** | Reads the mutation, animal, size and income from every catch screen using the OCR built into Windows. Includes session and lifetime stats, a catch history (`Catches.csv`), and counts per pet, mutation and size. |
| 🌟 **Rare catches** | Sends a Discord message with a screenshot and can archive rare catches as PNGs. |
| 🧭 **Start here** | Checklist of what still has to be set up for your mode, with a short hint under every setting. |
| 👤 **Profiles** | One profile per account or base. Share codes, auto-save, and undo last save. |
| 🔁 **Multi-account** | Rotates between several Roblox windows, each with its own profile. |
| 📣 **Discord** | Summaries, alerts with ping, screenshots, and stall detection. |
| ⏸ **Quality of life** | Pause/resume, session time limit, close Roblox when finished, and auto-updates. |

---

## 📦 Installation

1. Install **[AutoHotkey v1.1](https://www.autohotkey.com/download/ahk-install.exe)**. Lureline is **not** written for AutoHotkey v2.
2. Download **`Lureline.ahk`** from the [latest release](../../releases/latest).
3. Put it in any folder and double-click it.

Lureline stores its data in `%AppData%\Lureline`:

```
Config.ini      shared settings (hotkeys, Discord, accounts, updates)
Stats.ini       lifetime stats, pet / mutation / size counts
Profiles\       one .ini per profile (positions, paths, routines)
Catches.csv     every recognised catch (opens in Excel)
Catches\        screenshots of rare catches (optional)
```

If AppData is not writable, a `Lureline Data` folder next to the script is used instead.

---

## 🚀 First-time setup (about 5 minutes)

The **Start here** page opens every time you start Lureline. Work through the red items:

1. **Dashboard:** choose the mode. *Throw* farms animals, *Train* uses the pull-up bar, and *Idle* only runs the timed routines.
2. **Positions:** click a **Set** button, hover over the spot in Roblox, and press **F6**. Colours work the same way with **Pick**.
   - *Auto Throw › Meter:* the top and bottom of the meter, **inside** the bar (stand on the throw zone so it shows).
   - *Auto Throw › Landing:* a pixel of the orange Animals paw, plus its colour.
   - *Equip Best › Positions:* Animals, EQUIP BEST, and the window's close button.
3. **Walk path:** after a throw, land in front of your base, press **F8**, walk to the throw zone, and press **F8** again.
4. Use the **Test** buttons (meter, HUD, x2 detection, recognizer, routines).
5. Press **F1** to start. Press it again to stop.

> Positions are stored as a percentage of the Roblox window, so moving the window is fine. If you **resize** it, capture them again.

---

## ⌨️ Hotkeys

| Key | Action |
|---|---|
| **F1** | Start / stop |
| **F4** | Pause / resume |
| **F6** | Capture the position or colour for the armed Set/Pick button |
| **F7** | Cursor info (position + colour) |
| **F8** | Record a walk path (start / stop) |
| **F2** / **F3** | Reload / exit |

You can change all hotkeys under *Dashboard › Hotkeys*.

---

## 🧩 Sequences

Routines, paths and recovery are written as short step lists:

```
click:AnimalsBtn, wait:900, click:EquipBestBtn, wait:700, click:CloseBtn
path:To Sell, wait:1200, click:SellAllBtn, path:Sell Return
hold:w:1200, key:e, click:50%:80%, reset, wait:7000
```

The full reference is in the app under *Help › Sequences*.

---

## 🔄 Updates and versioning

When Lureline starts, it checks GitHub and asks: *"Update Lureline to version X?"*. After an update it shows what's new.
Under *Settings › Interface › Updates* you can choose **Ask on start**, **Install automatically**, or **Off**. Your settings and stats are kept, and the old script is saved as `Lureline.ahk.bak`.

Version numbers follow `MAJOR.MINOR.PATCH`:

- **PATCH** (0.3.**2**): bug fixes
- **MINOR** (0.**4**.0): new features
- **MAJOR** (**1**.0.0): big reworks

Every version starting with `0.` is a **BETA**. See [CHANGELOG.md](CHANGELOG.md).

---

## ❓ FAQ

**The meter is never detected.**
Set the meter points again while the meter is visible, then use *Test meter*. If that doesn't help, raise *Marker tolerance*.

**It hangs after throwing.**
The HUD check is wrong. *Test HUD check* must say VISIBLE normally and HIDDEN while the meter is on screen.

**My walk path drifts.**
Your base changes every server, so record the path again or pick the slot for that base. The camera must face the same way as when you recorded.

**The catch recognizer reads nothing.**
It needs Windows 10 or 11 with an OCR language installed (English is enough). Use *Stats › Recognizer › Test recognizer now* on a catch screen.

**Can I run several accounts?**
Yes, under *Accounts*. You need several Roblox windows (multi-instance). Each account gets a profile and a window number. Keep *(accounts − 1) × minutes per turn* below 18, or Roblox may kick an account for being idle.

---

## ⚠️ Disclaimer

Lureline is a fan-made tool. It is **not affiliated with Roblox Corporation or the developers of _Throw Food For Animals_**.
It only sends normal keyboard and mouse input and reads pixels from the screen. It does not read or modify game memory.
Check the rules of Roblox and of the game yourself. You use Lureline at your own risk.

## 📄 License

[MIT](LICENSE)
