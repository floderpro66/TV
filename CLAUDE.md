# Instructions for Claude (read this first)

This repository is the complete hand-over of a TCL Smart TV Pro (G10, Android 12 Google TV) cleanup done with the
open-source project CleanYourTV (https://github.com/Gathin23/cleanyourtv). It works from ANY computer.

1. Read `ANLEITUNG.md` (step-by-step guide in German with every command) and `HANDOFF.md` fully: what was done, what was kept on purpose, pitfalls, how to undo, how to continue.
2. If the user wants to change or rebuild something, run `bash bootstrap.sh` (rebuilds the working folder from this
   repo: upstream at a pinned commit + `launcher-local-changes.patch` + theme + debloat lists). Then read the cloned
   project's `PROMPT.md` and `AGENTS.md` and obey their safety rules (disable, never uninstall; back up first;
   keep the Home guard; ask before touching apps the user uses).
3. The TV's IP address is deliberately not stored here. Ask the user for it (TV Settings > Network) and for
   permission before connecting. ADB must be switched on again on the TV if it was closed; the TV asks once to
   allow the new computer.
4. Start every session read-only: check the current state (`pm list packages -d`, focused app, launcher present)
   before changing anything. Never publish IPs, Wi-Fi names, e-mail addresses, serials or ADB keys to GitHub.
5. Local launcher deviations from upstream (INTERNET permission for the weather line) are deliberate and must never
   be sent as an upstream pull request.
