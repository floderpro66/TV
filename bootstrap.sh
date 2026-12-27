#!/usr/bin/env bash
# Rebuild the whole working setup on ANY computer (Windows Git Bash, macOS, Linux) from this repository.
# Usage:  bash bootstrap.sh [target-folder]      (default: ./cleanyourtv)
# It clones the upstream project at the exact commit used, applies the local launcher changes, installs the theme and
# the debloat lists, and sets up the ADB client. It does NOT touch the TV. Then follow HANDOFF.md.
set -euo pipefail
UPSTREAM=https://github.com/Gathin23/cleanyourtv
COMMIT=0b7a4da4a9a55f29d5ab21090e84406cbc2d2fe6
HERE="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:-$PWD/cleanyourtv}"

command -v git >/dev/null || { echo "git is missing" >&2; exit 1; }
PYBIN=""
for cand in python3 python py; do
  if command -v "$cand" >/dev/null 2>&1 && "$cand" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1; then PYBIN="$cand"; break; fi
done
[ -n "$PYBIN" ] || { echo "a working python 3 is missing (on Windows the Microsoft Store alias does not count)" >&2; exit 1; }

if [ ! -d "$TARGET/.git" ]; then git clone "$UPSTREAM" "$TARGET"; fi
cd "$TARGET"
git fetch -q origin "$COMMIT" 2>/dev/null || true
git checkout -q "$COMMIT"
if git apply --check "$HERE/launcher-local-changes.patch" 2>/dev/null; then
  git apply "$HERE/launcher-local-changes.patch"; echo "launcher patch applied"
else
  echo "patch already applied or does not apply cleanly (check git status)"
fi
mkdir -p work backup
rm -rf work/flo-glass && cp -r "$HERE/theme/flo-glass" work/flo-glass
cp "$HERE"/debloat/*.txt backup/
cp -r "$HERE/original-state" backup/original-state
if [ ! -d tools/venv ]; then
  "$PYBIN" -m venv tools/venv
  if [ -x tools/venv/bin/pip ]; then tools/venv/bin/pip install -q -r tools/requirements.txt
  else tools/venv/Scripts/pip install -q -r tools/requirements.txt; fi
fi
cat <<MSG

Ready in: $TARGET
Next (see HANDOFF.md, section 'Continue on another device'):
  1. On the TV enable USB debugging + network debugging, find its IP (TV Settings > Network). The TV asks once to allow this computer.
  2. export TV_HOST=<tv ip>; tools/venv/bin/python -I tools/tv.py --probe     (Windows: tools/venv/Scripts/python)
  3. Rebuild the launcher with Docker Desktop running:  tools/docker-build.sh   (Windows PowerShell: tools\docker-build.ps1)
  4. SKIP_BUILD=1 STOCK_LAUNCHER=com.google.android.apps.tv.launcherx bash launcher/build-and-install.sh
  5. bash tools/theme.sh work/flo-glass
MSG
