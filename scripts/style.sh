#!/bin/bash
# Checks the code style; with --fix, corrects what can be corrected automatically.
cd "$(dirname "$0")/.." || exit 1
if [ "$1" = --fix ]; then xcrun swift-format format -i -p -r Sources Tests; fi
xcrun swift-format lint --strict -p -r Sources Tests || { echo "✘ Style problems; scripts/style.sh --fix corrects most of them"; exit 1; }
for script in scripts/*.sh .githooks/*; do bash -n "$script" || exit 1; done
plutil -lint -s Resources/*.lproj/*.strings || exit 1
echo "✔ Code style"
