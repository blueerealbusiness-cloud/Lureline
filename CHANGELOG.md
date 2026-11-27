# Changelog

Lureline uses `MAJOR.MINOR.PATCH`:

- **PATCH** (0.3.**2**) – bug fixes
- **MINOR** (0.**4**.0) – new features
- **MAJOR** (**1**.0.0) – big reworks / breaking changes

While the version starts with `0.` the project is in **BETA**.

## [BETA 0.3.2] – 2026-11-27 – fixes

- **Fixed:** the whole window was black and buttons / fields did not react. Control handles were stored in two different number formats, so colours, clicks and edits were never found.
- **Fixed:** the colour conversion could return black.
- Title bar uses the Lureline colours on Windows 11.
- Updater reads the version of the **published release** and refuses to install a file that is not newer, so there are no update loops.

## [BETA 0.3.1] – 2026-11-27 – first public release

### Auto Throw
- Perfect release on the vertical throw meter (aims for +20, with latency compensation).
- Lucky Throws: verified use, counts down your remaining uses, safety stop if a purchase prompt could appear.
- Taps through the flight and catch screens, detects the landing via a HUD pixel.
- Recovery (character reset) when the meter does not show up; stops after repeated failures.

### Walk paths
- Key recorder (F8) with 8 named slots – one per base position or errand (`To Bar`, `To Sell`, …).

### Auto Train
- Walks onto the pull-up pad, keeps training, restarts when the STOP button disappears.
- Clicks the random **x2** bubbles (round purple blob + white hand detector).

### Routines
- Equip Best, Buy Food, Sell and three custom timed sequences with a small step language.

### Stats & catch recognizer
- Reads mutation, animal, size and income from every catch screen (Windows OCR).
- Session + lifetime stats, catch history (`Catches.csv`), pet / mutation / size counts.
- Rare catches: Discord message with screenshot, optional PNG archive.

### Quality of life
- "Start here" checklist, hints under every setting, setup check before starting.
- Profiles with share codes, auto-save, undo last save.
- Multi-account rotation over several Roblox windows.
- Discord webhook: summaries, alerts with ping, stall detection.
- Pause / resume (F4), session time limit, close Roblox when finished.
- Updates from GitHub: asks on start, can install automatically, shows what's new after updating.
- Data stored in `%AppData%\Lureline`.
