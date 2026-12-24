#!/usr/bin/env bash
# Hap "Masaüstünü göster"de (Meta+D), tam ekran pencerede ve sonrasında doğru davranıyor mu?
# Görünmez, yalıtılmış bir KWin oturumu açar; senin oturumuna, ayarlarına ve ekranına dokunmaz.
# Kullanım: testler/gorunurluk.sh <derlenmiş nudge>     (kwin_wayland, spectacle, magick gerekir)
set -euo pipefail
PROJE="$(dirname "$(dirname "$(realpath "$0")")")"
NUDGE="$(realpath "${1:?derlenmiş nudge dosyasının yolunu ver}")"
for k in kwin_wayland spectacle magick qdbus6 qml6 dbus-run-session; do command -v $k >/dev/null || { echo "eksik: $k" >&2; exit 2; }; done
G="$(mktemp -d)"; trap 'sleep 1; rm -rf "$G"' EXIT
mkdir -p "$G"/{ev,calisma,config,data/dbus-1/services,cache,state}; chmod 700 "$G/calisma"
for s in org.freedesktop.portal.Desktop org.freedesktop.impl.portal.desktop.kde; do
  printf '[D-BUS Service]\nName=%s\nExec=/bin/false\n' $s > "$G/data/dbus-1/services/$s.service"
done
printf '[General]\ntanitildi=true\nbosBilgi=saat\n' > "$G/config/nudgerc"
cat > "$G/tam.qml" <<'Q'
import QtQuick
Window { visible: true; visibility: Window.FullScreen; color: "#3cc4a4" }
Q
cat > "$G/deneme.sh" <<'B'
kwin_wayland --virtual --no-lockscreen --width 1280 --height 720 --socket wayland-deneme >"$G/kwin.log" 2>&1 &
for i in $(seq 100); do [ -S "$XDG_RUNTIME_DIR/wayland-deneme" ] && break; sleep .1; done
export WAYLAND_DISPLAY=wayland-deneme; dbus-update-activation-environment WAYLAND_DISPLAY QT_QPA_PLATFORM
sleep 1; "$NUDGE" >"$G/nudge.log" 2>&1 & sleep 3
HATA=0
masaustu() { qdbus6 org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component.invokeShortcut "Show Desktop" >/dev/null; sleep 1.5; }
durum() { qdbus6 org.kde.KWin /KWin org.freedesktop.DBus.Properties.Get org.kde.KWin showingDesktop; }
# Hapın saati koyu üstüne beyaz yazılır: üst ortada ikisi birden varsa görünüyor demektir
hap() {
  spectacle -b -n -f -o "$G/$2.png" >/dev/null 2>&1; for i in $(seq 40); do [ -s "$G/$2.png" ] && break; sleep .1; done
  local p; p=$(magick "$G/$2.png" -crop 60x22+610+8 +repage -colorspace Gray -format '%[fx:minima<0.2&&maxima>0.85?1:0]' info:)
  if [ "$p" = "$1" ]; then echo "tamam  $2"; else echo "HATA   $2 (beklenen $1, bulunan $p)"; HATA=1; fi
}
hap 1 "boşta görünür"
masaustu; [ "$(durum)" = true ] || { echo "HATA   masaüstü gösterilemedi"; HATA=1; }
hap 1 "masaüstü gösterilirken görünür"
masaustu; hap 1 "masaüstünden dönünce görünür"
qml6 "$G/tam.qml" >/dev/null 2>&1 & T=$!; sleep 2.5; hap 0 "tam ekranda gizlenir"
masaustu; hap 1 "tam ekran varken masaüstü gösterilince görünür"
masaustu; kill $T; sleep 1.5; hap 1 "tam ekran kapanınca geri gelir"
"$NUDGE" kapat || true; kill $(jobs -p) 2>/dev/null || true
exit $HATA
B
export G NUDGE NUDGE_ARAYUZ="$PROJE/arayuz" HOME="$G/ev" XDG_RUNTIME_DIR="$G/calisma" XDG_CONFIG_HOME="$G/config" XDG_DATA_HOME="$G/data" \
  XDG_CACHE_HOME="$G/cache" XDG_STATE_HOME="$G/state" XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 QT_QPA_PLATFORM=wayland \
  KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 KWIN_WAYLAND_NO_PERMISSION_CHECKS=1 QT_NO_XDG_DESKTOP_PORTAL=1
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
timeout 90 dbus-run-session -- bash "$G/deneme.sh"
