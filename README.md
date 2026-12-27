# TV setup (CleanYourTV, local fork notes)
**DE:** Übergabepaket zu einem TCL-Fernseher, aufgeräumt mit CleanYourTV: Launcher-Patch, Theme, Debloat-Listen. Gib `HANDOFF.md` an ein anderes Claude, es versteht dann alles und kann es rückgängig machen.
**EN:** Hand-over package for a TCL Google TV cleaned up with CleanYourTV. Give `HANDOFF.md` to another Claude.

- `HANDOFF.md` – full log, pitfalls, undo steps
- `launcher-local-changes.patch` – launcher changes on upstream commit 0b7a4da
- `theme/flo-glass/` – theme config, credits, wallpapers
- `debloat/` – disabled package lists
- `LICENSE-NOTES.md` – licences

## Auf jedem Gerät weitermachen / Continue on any device
`git clone https://github.com/floderpro66/TV && cd TV && bash bootstrap.sh` baut den kompletten Arbeitsordner neu auf (Upstream + Patch + Theme + Listen). Danach `HANDOFF.md` lesen. Claude Code liest `CLAUDE.md` in diesem Repo automatisch.

**Komplette Schritt-für-Schritt-Anleitung / full guide: [ANLEITUNG.md](ANLEITUNG.md)**
