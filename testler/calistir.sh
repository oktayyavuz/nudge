#!/usr/bin/env bash
# Bütün testler. Ayar dosyana dokunmaz, ekranda pencere açmaz.
set -e
cd "$(dirname "$(realpath "$0")")/.."
node --test testler/mantik.test.mjs
G="$(mktemp -d)"; trap 'rm -rf "$G"' EXIT
(cd yardimci && CARGO_TARGET_DIR="$G/derleme" cargo test --quiet)
T="$(qtpaths6 --query QT_HOST_BINS 2>/dev/null || echo /usr/lib/qt6/bin)/qmltestrunner"   # PATH'teki Qt5'in olabilir
XDG_CONFIG_HOME="$G" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$T" -input testler/tst_nudge.qml
