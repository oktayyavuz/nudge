#!/usr/bin/env bash
# Nudge'ı kaldırır. Ayarları da silmek için: ./kaldir.sh --ayarlar
# Hızlı notun silinmez; yeri sonda yazılır.
set -euo pipefail
KIMLIK=io.github.oktayyavuz.nudge
VERI="${XDG_DATA_HOME:-$HOME/.local/share}"
AYAR="${XDG_CONFIG_HOME:-$HOME/.config}"
KOMUT="$HOME/.local/bin"

if [ -x "$KOMUT/nudge" ]; then
  "$KOMUT/nudge" kapat 2>/dev/null && sleep 0.6 || true
  # "Plasma'nın baloncuklarını gizle" açık kalmışsa ya da Nudge çökmüşse eski değeri geri koy
  "$KOMUT/nudge" baloncuklari-geri-ver || true
fi
rm -rf "$VERI/nudge/arayuz" "$VERI/plasma/plasmoids/$KIMLIK.kopru"
rmdir "$VERI/nudge" 2>/dev/null || true
rm -f "$KOMUT/nudge" "$VERI/applications/$KIMLIK.desktop" "$VERI/applications/$KIMLIK.qml.desktop" "$AYAR/autostart/$KIMLIK.desktop" \
      "$VERI/icons/hicolor/scalable/apps/nudge.svg"
if [ "${1:-}" = "--ayarlar" ]; then rm -f "$AYAR/nudgerc"; fi
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true
echo "Nudge kaldırıldı."
[ -s "$VERI/nudge/not.txt" ] && echo "Notun duruyor: $VERI/nudge/not.txt"
exit 0
