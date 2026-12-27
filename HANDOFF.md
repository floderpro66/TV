# HANDOFF – TCL Smart TV Pro (G10) mit CleanYourTV

**Kurzfassung (DE):** Dieses Dokument beschreibt exakt, was auf einem TCL Smart TV Pro (Android 12 Google TV) mit dem Projekt CleanYourTV gemacht wurde: 16 Apps deaktiviert (+ Setup-Wizard), eigener Launcher (mit lokalen Code-Änderungen: fokussierbare Uhr, Wallpaper-Blättern im Uhr-Screen, Wetterzeile unter dem Datum für Wien), Theme `flo-glass` mit Landschafts-/Städtefotos, Fernbedienungs-Tasten umgelegt. Am Ende steht, wie man alles rückgängig macht. ADB ist noch offen (Wunsch des Nutzers), Live-TV-Sendersuche ist unten als Platzhalter markiert.

Placeholders: `<tv ip>` = IP of the TV (deliberately not recorded here).

## 1. Goal and device
- Goal: a clean, calm TV: debloated stock apps, a minimal custom launcher with rotating photo wallpapers, a clock screen, a weather line, remapped remote buttons.
- Device: TCL Smart TV Pro, device `G10`, Android 12 Google TV, build `STT2.230203.001`, 1.76 GB RAM, connected via **Ethernet** (no saved Wi-Fi).

## 2. Upstream base
upstream https://github.com/Gathin23/cleanyourtv at commit `0b7a4da4a9a55f29d5ab21090e84406cbc2d2fe6` (remote `origin`). `launcher-local-changes.patch` applies on that commit: `git apply launcher-local-changes.patch` (it also creates `WeatherLine.java`).

## 3. Step-by-step log (in order)
1. **Connect over ADB.** Python venv with `adb_shell`, driven by `tools/tv.py` (`<tv ip>`:5555, accept the "Allow USB debugging" prompt on the TV). On Windows Git Bash use `MSYS_NO_PATHCONV=1` for `tv.py --push`.
2. **Backup** into `backup/` (not published: contains device identifiers). `tools/restore.sh` reads these lists.
3. **Debloat.** Disabled for user 0 (`pm disable-user`), list in `debloat/debloat-flo.txt` (16 packages):
   com.tcl.tv.tclhome_passive, com.tcl.partnercustomizer, com.tcl.interactive, com.tcl.exhibit, com.tcl.esticker, com.tcl.ocean.instructions, com.tcl.repairguide, com.tcl.gamebar, com.tcl.UpdatePeripheral, android.autoinstalls.config.google.gtvpai, com.google.android.feedback, com.google.android.marvin.talkback, com.google.android.apps.tv.dreamx, com.tcl.messagebox, com.tcl.usercenter, tv.samba.ssm.ui.
   - Plus `com.google.android.tungsten.setupwraith` (`debloat/debloat-flo-setupwraith.txt`), only with `FORCE_SETUPWRAITH=1`, because the TV is on Ethernet with no saved Wi-Fi (the script otherwise refuses, risk of losing setup).
   - Plus the stock launcher `com.google.android.apps.tv.launcherx`, disabled by `launcher/build-and-install.sh`.
   - **Deliberately KEPT:** TCL Live/TV+, `com.tcl.ttvs` (firmware updates), Google Assistant, Chromecast, logkit.
4. **Custom launcher.** Built in Docker via `tools/docker-build.ps1` (Docker Desktop must be running), installed with
   `SKIP_BUILD=1 STOCK_LAUNCHER=com.google.android.apps.tv.launcherx launcher/build-and-install.sh`.
   Dock: Kick (`com.kick.mobile`), YouTube (`com.google.android.youtube.tv`), SmartTube (`org.smarttube.stable`), Twitch (`tv.twitch.android.app`).
5. **Remote buttons** Netflix 4062 / YouTube 4065 / Prime 4099 / TCL 4020 remapped through `app_keys` **without** key services (this keeps held-volume key repeat working).
6. **Theme `flo-glass`** (`theme/flo-glass/`): copy of `ambient-glass` + wallpapers from Wikimedia Commons + nature-calm photos. Settings: rotation 45 min, shuffle, `wallpaper_true_color`, dim 14, `back_opens_clock`, `home_idle_clock_minutes` 5, icon-only buttons, `weather_line` = `Wien|48.2082|16.3738`. Applied with `tools/theme.sh` (restarts Home). Very blurry/low-res photos and the first 4 poor ones were removed; remaining set includes some city photos (Vienna, Prague, Venice, Paris, NYC, Amsterdam).
7. **Local launcher code changes** (see `launcher-local-changes.patch`):
   - Header clock is focusable: from the first top pill press Left, OK opens `ClockActivity`; focus frame with padding, `clipChildren=false`.
   - `ClockActivity`: Left/Right pages the wallpaper (`ClockScene.step`) and stores it in prefs `wallpaper_rotation`.
   - New `WeatherLine.java`: launcher fetches Open-Meteo itself, spec `Name|lat|lon`, cached 30 min, only while Home is visible. Weather `TextView` under the date.
   - `INTERNET` permission added to the manifest. **Deliberate deviation** from upstream rule "no network in the launcher"; local fork only, **never send as upstream PR**.
8. **Failed approach:** a separate Weather add-on app with a ContentProvider. Blocked by TCL `TclAppBoot` APP_AUTO_START, and the user did not want any extra always-running app. It was uninstalled and reverted.
9. **Performance findings:** 1.76 GB RAM, ~750 MB available, 316 MB swapped. Biggest consumer: Google Assistant (`katniss:interactor`, ~32% CPU at idle). Launcher: 30 MB PSS, 0% CPU. Candidates the user **declined** to disable: youtube.tv.recommendations, miracast, realtek dongledetect, play.games, airplay.
10. **Live TV findings:** tuner input `com.tcl.tvinput` HW2, channel DB empty, country unset, FAST app `com.tcl.channelplus` has 0 channels. Scan activities: `com.tcl.tv/.scan.launch.ScanMainActivity` and `com.tcl.player.TVActivity`. ORF/ServusTV are encrypted on Astra 19.2E, so use the ORF ON / ServusTV On apps instead.

## Live TV scan result
NOT DONE - the user decided to skip channel scanning. State found (read-only): tuner input com.tcl.tvinput/.TunerInputService/HW2, channel database empty, country not set, FAST app com.tcl.channelplus enabled with 0 channels. Scan activities exist (com.tcl.tv/.scan.launch.ScanMainActivity, com.tcl.player.TVActivity) but were not used in a finished run. A satellite scan was started by a helper agent and aborted on request; nothing was changed in settings. The user believes a satellite connection (Astra 19.2E) exists in the building (housing cooperative, Vienna). ORF, ServusTV, ATV, PULS and German private channels are encrypted there; ORF ON / ServusTV On apps cover them over the internet.

## 4. Lessons / pitfalls
- Windows Git Bash: `MSYS_NO_PATHCONV=1` needed for `tv.py --push` (path mangling).
- `tools/docker-build.ps1` needs Docker Desktop running.
- `theme.sh` restarts Home, which interrupts other UI work on the TV.
- On Home the first Back only moves focus to the top bar; the second Back opens the clock screen.
- Screenshots of Live TV are empty (protected surface).
- Wikimedia API rate limit (HTTP 429): use sleeps/backoff.
- Photos below ~1700 px width look pixelated/JPEG-crunchy on a 4K TV; soft/foggy photos score < 300 Laplacian variance, use that as a filter.

## 5. How to undo everything
- `tools/restore.sh` with the backup lists (re-enables the disabled packages).
- `adb shell pm enable --user 0 com.google.android.apps.tv.launcherx` (stock Home back; do this BEFORE removing the custom launcher, otherwise no Home exists – mind the order).
- `tools/theme.sh --reset` removes the theme; then uninstall the custom launcher package.
- Re-enable `com.google.android.tungsten.setupwraith` as well.
- Remote button remap: remove the `app_keys` entries (see `tools/`).

## 6. Closing ADB (NOT done yet)
The user wants ADB left open for now. When done, follow the end section of upstream `PROMPT.md`: switch Wireless/Network ADB and USB debugging off, revoke authorisations, reboot, then verify with `tools/adb-closed.py <tv ip>` that port 5555 refuses connections.

## 7. Open items
- Close ADB (above).
- Fill in "Live TV scan result".
- Re-sync wallpapers before publishing (another agent may still add files numbered 40+).


## Continue on another device (works on any computer)
1. Install git, Python 3 and (to rebuild the launcher) Docker Desktop.
2. `git clone https://github.com/floderpro66/TV && cd TV && bash bootstrap.sh` (Windows: run it in Git Bash). It recreates the working folder `cleanyourtv/` next to it: upstream at the pinned commit, `launcher-local-changes.patch` applied, theme in `work/flo-glass`, debloat lists and the original package list in `backup/`.
3. On the TV: enable USB debugging and network debugging, read the IP in TV Settings > Network, accept the "Allow USB debugging" prompt for the new computer.
4. `export TV_HOST=<tv ip>` and follow the commands printed by `bootstrap.sh`. Open Claude Code in the `cleanyourtv/` folder, paste this repo's `HANDOFF.md`, state what to change.
5. `original-state/` holds the package list before the cleanup (names only) so a full undo is possible without the old laptop. The ADB authorisation key is NOT in this repo; a new computer simply gets its own authorisation.
