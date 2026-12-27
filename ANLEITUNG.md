# Anleitung: TCL Smart TV Pro (G10) aufräumen und mit eigenem Launcher einrichten

Diese Anleitung steht komplett in diesem Repository. Sie funktioniert auf jedem Computer (Windows mit Git Bash, macOS, Linux)
und ohne den Laptop, auf dem alles zuerst gemacht wurde. Alle Befehle wurden so auf dem echten TV benutzt.

Gerät: TCL Smart TV Pro, Codename `G10`, Android 12 Google TV, Build `STT2.230203.001`, 1,76 GB RAM, per LAN-Kabel.
Grundlage: das Open-Source-Projekt CleanYourTV (https://github.com/Gathin23/cleanyourtv), plus eigene Änderungen
(`launcher-local-changes.patch`) und das Theme `flo-glass`.

Platzhalter in den Befehlen: `<tv-ip>` = die IP-Adresse des TVs (TV-Einstellungen > Netzwerk). Sie steht bewusst nicht im Repo.

---------------------------------------------------------------------------------------------------------------------

## 0. Das Wichtigste in 6 Zeilen
```bash
git clone https://github.com/floderpro66/TV && cd TV
bash bootstrap.sh                      # baut den Arbeitsordner ./cleanyourtv (Original + Patch + Theme + Listen)
cd cleanyourtv
export TV_HOST=<tv-ip>                 # IP des TVs
PY=tools/venv/bin/python; [ -x $PY ] || PY=tools/venv/Scripts/python     # Windows: Scripts
$PY -I tools/tv.py --probe             # zeigt Modell und Android-Version, wenn die Verbindung steht
```
Danach die Abschnitte 3 bis 6 (Debloat, Launcher, Theme). Wenn der TV schon fertig eingerichtet ist, brauchst du nur
Abschnitt 7 (Ändern) oder 9 (Zurücksetzen).

## 1. Was du brauchst
- Einen Computer im selben Netzwerk wie der TV (LAN oder WLAN, beliebig).
- `git`, `python` (Version 3, unter Windows kein Microsoft-Store-Platzhalter), `bash` (unter Windows: Git Bash).
- Docker Desktop (nur zum Bauen des Launchers, läuft im Hintergrund, siehe Abschnitt 4).
- Claude Code (optional, siehe Abschnitt 12).

## 2. TV vorbereiten (einmalig, am TV selbst)
1. Einstellungen > Geräteeinstellungen > Info > auf **Build** 7 Mal OK drücken (Entwickleroptionen werden freigeschaltet).
2. Zurück > Entwickleroptionen > **USB-Debugging** an und, falls vorhanden, **Netzwerk-/ADB-Debugging** an.
3. TV eingeschaltet lassen. Beim ersten Verbinden fragt der TV „USB-Debugging zulassen?“: mit OK bestätigen.
4. Merke dir die IP (Einstellungen > Netzwerk). Besser: im Router eine feste IP für den TV einstellen.

Hinweis: Hängt an den USB-Ports etwas (Stick, Lautsprecher) oder kommt das Netzwerk über einen USB-Ethernet-Adapter, kann das
bei aktivem USB-Debugging ausfallen. Dann alles in einer Sitzung machen und danach Debugging ausschalten.

## 3. Aufräumen (Debloat)
Alle Pakete werden nur **deaktiviert**, nie deinstalliert. Alles lässt sich zurückdrehen.

Vorher ein Backup (macht `bootstrap.sh` nicht, weil es Geräte-IDs enthalten kann; die Namen der Pakete vor dem Aufräumen stehen in
`original-state/packages-before.txt`):
```bash
mkdir -p backup/mein-backup
$PY -I tools/tv.py 'pm list packages -f'  > backup/mein-backup/packages.txt
$PY -I tools/tv.py 'pm list packages -d'  > backup/mein-backup/disabled.txt
$PY -I tools/tv.py 'getprop'              > backup/mein-backup/getprop.txt      # enthält Seriennummern: nie veröffentlichen
```
Aufräumen mit der Liste aus diesem Repo:
```bash
bash tools/disable.sh backup/debloat-flo.txt
```
Das deaktiviert 16 Pakete (TCL-Werbung/Push, Sprachausgabe TalkBack, Samba-TV-Tracking, TCL-Konto usw.). **Bewusst behalten:**
TCL Live/TV+, `com.tcl.ttvs` (liefert Firmware-Updates), Google Assistant, Chromecast, logkit.

Den Einrichtungsassistenten (`setupwraith`) braucht der neue Launcher abgeschaltet, sonst nimmt er Home für sich:
```bash
bash tools/disable.sh backup/debloat-flo-setupwraith.txt
```
Das Skript verweigert das, wenn es nicht prüfen kann, ob ein gespeichertes WLAN dem Assistenten gehört (sonst würde der TV das
WLAN verlieren). Hängt der TV **per LAN-Kabel** und hat kein WLAN gespeichert, ist es sicher: dann
`FORCE_SETUPWRAITH=1 bash tools/disable.sh backup/debloat-flo-setupwraith.txt`. Mit WLAN: erst in den TV-Einstellungen das WLAN
„Vergessen“ und neu verbinden.

Nie abschalten (steht auch in `PROMPT.md` des Projekts): Android-Kernpakete (`com.android.*` Systemdienste, Settings, SystemUI),
Play Store/Play Services, TV-App und Eingänge (`com.tcl.tv`, `com.tcl.tvinput`, `com.tcl.suspension`), Fernbedienung/Bluetooth/Tastatur.

## 4. Launcher bauen und installieren
Der Launcher (Paket `com.gathin.tvhome`) wird aus dem Quellcode gebaut. Fertige APKs gibt es absichtlich nicht.
```bash
# Docker Desktop starten, dann:
bash tools/docker-build.sh                  # Windows PowerShell: powershell -ExecutionPolicy Bypass -File tools\docker-build.ps1
# Ergebnis: launcher/app/build/outputs/apk/release/app-release.apk  (gebaut ~640 KB, Grenze des Projekts 655360 Byte)
SKIP_BUILD=1 STOCK_LAUNCHER=com.google.android.apps.tv.launcherx bash launcher/build-and-install.sh
```
Das Skript schiebt das APK auf den TV, installiert es, macht den neuen Launcher zu Home und deaktiviert **erst danach** den alten
Google-TV-Launcher (`launcherx`). Geht etwas schief, schaltet es `launcherx` selbst wieder ein.

Die Meldung „Home resolves to ...setupwraith/.RecoveryActivity“ heißt: Abschnitt 3 (setupwraith) fehlt noch.

Eigene Änderungen am Launcher in diesem Repo (siehe Patch):
- Uhr oben links ist anwählbar: auf Home nach oben, bei den drei Icons nach links, OK öffnet den Uhr-Bildschirm.
- Im Uhr-Bildschirm wechseln Links/Rechts das Foto.
- Wetterzeile unter dem Datum (`WeatherLine.java`): der Launcher holt das Wetter selbst von Open-Meteo (`api.open-meteo.com`),
  nur solange Home zu sehen ist, höchstens alle 30 Minuten. Dafür hat er die Berechtigung `INTERNET`. Das ist eine bewusste
  Abweichung vom Original-Projekt (dort ist der Launcher offline) und gehört **nie** als Pull Request ins Original.

## 5. Theme einspielen (Hintergründe, Dock, Uhr)
```bash
bash tools/theme.sh work/flo-glass        # kopiert config.json + wallpapers/ auf den TV und startet Home neu
bash tools/theme.sh --reset               # entfernt das Theme wieder (zurück auf die Werte in config.xml)
```
Das Theme `flo-glass` ist `ambient-glass` plus 35 Landschafts-/Städtefotos (Wikimedia, Lizenzen in `theme/flo-glass/CREDITS.md`).
Wichtige Einstellungen in `theme/flo-glass/config.json`:

| Schlüssel | Wirkung |
|---|---|
| `dock_apps` | die 4 Apps unten, von links nach rechts (Paketnamen) |
| `wallpaper_rotation_minutes` | Fotowechsel alle N Minuten (jetzt 45) |
| `wallpaper_order` | `shuffle` (Zufall) oder `sequential` |
| `wallpaper_true_color` | volle Farbtiefe, weniger Farbbänder |
| `wallpaper_dim` | Abdunkeln in Prozent (14) |
| `back_opens_clock` | Zurück auf Home öffnet den Uhr-Bildschirm (Sperrbildschirm) |
| `home_idle_clock_minutes` | nach N Minuten ohne Taste öffnet sich die Uhr von selbst (5) |
| `icon_only_buttons` | runde Icon-Buttons oben rechts |
| `weather_line` | `Name|Breite|Länge`, z. B. `Wien|48.2082|16.3738`; leer = keine Wetterzeile |

Nach jeder Änderung an `config.json` oder den Fotos: `bash tools/theme.sh work/flo-glass` erneut ausführen.

## 6. Bedienung auf der Fernbedienung
- **Sperrbildschirm / Uhr:** auf Home **zweimal Zurück**. Die erste Taste setzt den Fokus nach oben, die zweite öffnet die Uhr.
  Jede Taste außer Links/Rechts bringt dich zurück.
- **Uhr direkt anwählen:** auf Home nach oben, bei den drei Icons nach links bis zur Uhrzeit, **OK**. Dort mit **Links/Rechts** durch die Fotos.
- **Netflix, YouTube, Prime Video, TCL-Taste:** funktionieren von Home aus (`app_keys` in `config.xml`).
  Das Zahnrad der Fernbedienung ist ohne Hilfsdienst ohne Funktion; der Hilfsdienst würde das Halten der Lautstärketaste kaputtmachen.

## 7. Ändern: häufige Wünsche
- **Dock-Apps ändern:** `dock_apps` in `work/flo-glass/config.json` (Paketnamen mit `$PY -I tools/tv.py 'pm list packages -3'` ansehen), dann Theme neu pushen.
- **Wetterort ändern:** `weather_line` auf `Stadt|Breite|Länge` setzen (Koordinaten z. B. aus Wikipedia), Theme neu pushen.
- **Foto hinzufügen:** JPG im Format 16:9, 1920x1080, mindestens ~1700 px breit aus dem Original (kleinere sehen auf einem 4K-TV pixelig aus,
  neblige/unscharfe Fotos auch). In `work/flo-glass/wallpapers/` legen, in `captions.txt` eine Zeile `dateiname.jpg<TAB>Name` ergänzen, Quelle und
  Lizenz in `CREDITS.md` eintragen, Theme pushen.
- **Foto löschen:** Datei und die Zeile in `captions.txt` entfernen, Theme pushen. Das Theme ersetzt den Ordner auf dem TV vollständig.
- **Fotos von Wikimedia Commons:** nur CC0, Public Domain, CC BY oder CC BY-SA; Fotograf und Lizenz in `CREDITS.md`. Die Wikimedia-API
  antwortet bei zu vielen Anfragen mit HTTP 429: 4 Sekunden warten, mit wachsender Pause wiederholen.
- **Launcher-Code ändern:** Dateien in `launcher/app/src/main/java/com/gathin/tvhome/` bearbeiten, dann wieder Abschnitt 4.
- **Weitere Dienste abschalten:** `$PY -I tools/tv.py 'pm disable-user --user 0 <paket>'`, ein Paket pro Aufruf. Zum Anschauen vorher
  `dumpsys package <paket>`. Kandidaten aus der Messung (RAM): `com.google.android.youtube.tv.recommendations`, `com.tcl.miracast`,
  `com.realtek.dongledetect`, `com.google.android.play.games`, AirPlay (`com.realtek.airplay2.daemon`, `com.tcl.airplay2`).
  Bisher bewusst nicht abgeschaltet.

## 8. Prüfen, ob alles läuft
```bash
$PY -I tools/tv.py 'dumpsys activity activities | grep mFocusedApp'      # sollte com.gathin.tvhome/.MainActivity zeigen
$PY -I tools/tv.py 'pm list packages -d'                                  # die deaktivierten Pakete
mkdir -p shots; $PY -I tools/tv.py --screenshot shots/test.png            # Screenshot vom TV (Live-TV/HDMI liefern leere Bilder: normal)
$PY -I tools/tv.py --screenshot shots/hoch.png DPAD_UP DPAD_LEFT          # Tasten drücken, dann Screenshot
```
Nach einem Neustart prüfen, dass nichts wieder eingeschaltet wurde (manche TCL-Firmware schaltet einzelne Pakete selbst wieder ein)
und dass Home der eigene Launcher ist.

## 9. Alles rückgängig machen
```bash
bash tools/theme.sh --reset
bash tools/restore.sh backup/debloat-flo.txt
bash tools/restore.sh backup/debloat-flo-setupwraith.txt
bash tools/restore.sh backup/debloat-flo.txt com.google.android.apps.tv.launcherx     # stellt den Google-TV-Launcher wieder her (Paket als 2. Argument)
```
Notfall, wenn Home schwarz ist oder der Launcher fehlt:
```bash
$PY -I tools/tv.py 'pm enable --user 0 com.google.android.apps.tv.launcherx'
$PY -I tools/tv.py 'pm enable --user 0 com.google.android.tungsten.setupwraith'
```
und danach Home drücken oder den TV neu starten. Weiteres in `docs/TROUBLESHOOTING.md` des Original-Projekts.
Der Zustand vor dem Aufräumen: `original-state/` (es war nichts deaktiviert, Home war `launcherx`).

## 10. ADB zum Schluss schließen (Sicherheit)
Port 5555 ist unverschlüsselt. Wenn du fertig bist: am TV USB-Debugging und Netzwerk-/ADB-Debugging ausschalten, den TV neu starten und prüfen:
```bash
$PY -I tools/adb-closed.py <tv-ip>        # muss melden, dass Port 5555 geschlossen ist
```
Wenn du später wieder etwas ändern willst, musst du die Debugging-Schalter am TV erneut einschalten.

## 11. Fehlerbehebung
| Problem | Lösung |
|---|---|
| `tv.py` verbindet nicht | Debugging am TV an? IP stimmt? TV an? Beim ersten Mal „Zulassen“ am TV drücken. Unter macOS blockiert manchmal „Lokales Netzwerk“ das normale `adb`; `tv.py` nutzt Python und ist davon nicht betroffen. |
| `Python wurde nicht gefunden` unter Windows | Echtes Python 3 installieren; der Microsoft-Store-Platzhalter zählt nicht. |
| `tv.py --push` schreibt Pfad `C:/Program Files/Git/...` | In Git Bash `MSYS_NO_PATHCONV=1` vor den Befehl setzen. |
| Docker-Build bricht ab | Docker Desktop muss laufen. In Git Bash heißt das Argument `addons/weather` mit `/`. Zwei Builds gleichzeitig blockieren sich. |
| Nach `theme.sh` ist kurz Home zu sehen und eine andere App verschwindet | `theme.sh` startet Home neu. Vorher Arbeit in anderen TV-Bildschirmen beenden. |
| Home zeigt „setupwraith/RecoveryActivity“ | Abschnitt 3: setupwraith deaktivieren (Hinweis zu LAN/WLAN beachten). |
| Fotos wirken weich/pixelig | Bild zu klein (< 1700 px Breite) oder neblig; ersetzen. |
| Wetterzeile fehlt | `weather_line` leer oder TV offline; die Zeile bleibt dann ausgeblendet. |
| Fernbedienungstaste tut nichts | Von Home aus testen (nur dort aktiv); per ADB gesendete Tasten beweisen bei Hilfsdiensten nichts, echte Taste drücken. |

## 12. Mit Claude weiterarbeiten (neuer Chat, beliebiges Gerät)
1. Repo klonen und `bash bootstrap.sh` ausführen (Abschnitt 0).
2. Claude Code im Ordner `cleanyourtv/` starten. Es liest die `CLAUDE.md` des Repos, die auf `HANDOFF.md` und diese Anleitung verweist.
3. Prompt-Vorschlag:
   ```
   Lies ANLEITUNG.md und HANDOFF.md aus https://github.com/floderpro66/TV. Mein TV hat die IP <tv-ip>.
   Prüfe zuerst nur lesend den Zustand, dann: <was du ändern willst>.
   ```
4. Gib die IP selbst an und erlaube Claude das Verbinden. IP, Schlüssel, WLAN-Name und Seriennummern gehören nicht in ein öffentliches Repo.

## 13. Stand und offene Punkte
- Fertig: Aufräumen, Launcher, Theme mit 35 Fotos, Uhr-/Sperrbildschirm, Wetterzeile, Fernbedienungstasten.
- **ADB ist noch offen** (Wunsch des Nutzers); Abschnitt 10 beschreibt das Schließen.
- **Sendersuchlauf nicht gemacht** (Nutzer wollte es nicht). Befund: Tuner vorhanden, Kanalliste leer, Land nicht gesetzt, TCL Live (FAST) hat 0 Kanäle.
  Auf Astra 19,2°E sind ORF, ServusTV, ATV, PULS und die deutschen Privatsender verschlüsselt; ORF ON und ServusTV On (Apps sind installiert) liefern sie über das Internet.
- RAM-Messung: 1,76 GB gesamt, etwa 750 MB verfügbar, 316 MB im Swap. Größter Verbraucher ist der Google Assistant (geschützt, bewusst behalten).
