#!/usr/bin/env bash
# Nudge'ı yalnız bu kullanıcıya kurar. Yönetici yetkisi istemez.
#   ./kur.sh              kur
#   ./kur.sh --otomatik   kur ve oturum açılınca başlat
#   ./kur.sh --koprusuz   Plasma köprüsünü kurma ("durdur" düğmesi görünmez)
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"

KIMLIK=io.github.oktayyavuz.nudge
VERI="${XDG_DATA_HOME:-$HOME/.local/share}"
AYAR="${XDG_CONFIG_HOME:-$HOME/.config}"
KOMUT="$HOME/.local/bin"
OTOMATIK=0 KOPRU=1
for a in "$@"; do
  case "$a" in
    --otomatik) OTOMATIK=1 ;;
    --koprusuz) KOPRU=0 ;;
    -h|--yardim|--help) sed -n '2,5p' "$0" | cut -c3-; exit 0 ;;
    *) echo "Bilinmeyen seçenek: $a" >&2; exit 2 ;;
  esac
done

eksik=()
command -v qml6 >/dev/null || eksik+=("qml6 (qt6-declarative)")
QML="$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null || echo /usr/lib/qt6/qml)"
for m in org/kde/layershell org/kde/notificationmanager org/kde/taskmanager org/kde/plasma/private/mpris org/kde/plasma/workspace/dbus org/kde/plasma/private/volume org/kde/kirigami; do
  [ -d "$QML/$m" ] || eksik+=("$m")
done
if [ ${#eksik[@]} -gt 0 ]; then
  echo "Kurulamadı, şunlar eksik:" >&2
  printf '  - %s\n' "${eksik[@]}" >&2
  echo "Nudge, KDE Plasma 6 için yazıldı (plasma-workspace, plasma-pa, layer-shell-qt, kirigami)." >&2
  exit 1
fi

command -v spectacle >/dev/null || echo "Not: spectacle yok; ekran görüntüsü düğmeleri çalışmayacak."
command -v pw-dump >/dev/null || echo "Not: pw-dump (pipewire) yok; mikrofon ve kamera göstergesi çalışmayacak."
if [ -x hazir/nudge ]; then
  IKILI=hazir/nudge   # yayın paketiyle derlenmiş gelir
else
if ! command -v cargo >/dev/null; then
  echo "Kurulamadı: derlemek için Rust (cargo) gerekli." >&2
  exit 1
fi
# Derleme geçici klasörde yapılır, proje klasöründe artık kalmaz.
ONBELLEK="${XDG_CACHE_HOME:-$HOME/.cache}"; mkdir -p "$ONBELLEK"
DERLEME="$(mktemp -d "$ONBELLEK/nudge-derleme.XXXXXX")"
trap 'rm -rf "$DERLEME"' EXIT
echo "Yardımcı derleniyor, bir iki dakika sürebilir..."
(cd yardimci && CARGO_TARGET_DIR="$DERLEME" cargo build --release --locked --quiet)
IKILI="$DERLEME/release/nudge"
fi

# Açık bir Nudge varsa yeni dosyalarla yeniden başlasın diye kapat
ACIKTI=0
if [ -x "$KOMUT/nudge" ] && "$KOMUT/nudge" kapat 2>/dev/null; then ACIKTI=1; sleep 0.5; fi

# Yalnız program dosyaları yenilenir; $VERI/nudge/not.txt kullanıcının notudur
rm -rf "$VERI/nudge/arayuz"
mkdir -p "$VERI/nudge" "$KOMUT" "$VERI/applications" "$VERI/icons/hicolor/scalable/apps"
cp -r arayuz "$VERI/nudge/arayuz"
install -m755 "$IKILI" "$KOMUT/nudge"
install -m644 simge/nudge.svg "$VERI/icons/hicolor/scalable/apps/nudge.svg"

cat > "$VERI/applications/$KIMLIK.desktop" <<D
[Desktop Entry]
Type=Application
Name=Nudge
GenericName=Canlı hap
Comment=Hızlı ayarlar, şarkı, indirme, bildirim ve sayaç ekranın tepesindeki küçük hapta
Exec="$KOMUT/nudge"
Icon=nudge
Terminal=false
Categories=Utility;Qt;KDE;
Keywords=ada;hap;sayaç;müzik;bildirim;
StartupNotify=false
OnlyShowIn=KDE;
Actions=not;goruntu;ayarlar;kapat;

[Desktop Action not]
Name=Hızlı not
Exec="$KOMUT/nudge" not

[Desktop Action goruntu]
Name=Alan görüntüsü al
Exec="$KOMUT/nudge" goruntu alan

[Desktop Action ayarlar]
Name=Ayarlar
Exec="$KOMUT/nudge" ayarlar

[Desktop Action kapat]
Name=Kapat
Exec="$KOMUT/nudge" kapat
D

# Ayarlar penceresinin görev çubuğundaki adı ve simgesi (menüde görünmez)
cat > "$VERI/applications/$KIMLIK.qml.desktop" <<D
[Desktop Entry]
Type=Application
Name=Nudge Ayarları
Exec="$KOMUT/nudge" ayarlar
Icon=nudge
NoDisplay=true
D

KOPRU_YOLU="$VERI/plasma/plasmoids/$KIMLIK.kopru"
rm -rf "$KOPRU_YOLU"
if [ $KOPRU = 1 ]; then
  mkdir -p "$(dirname "$KOPRU_YOLU")"
  cp -r kopru "$KOPRU_YOLU"
fi

if [ $OTOMATIK = 1 ]; then
  mkdir -p "$AYAR/autostart"
  sed '/^Actions=/,$d' "$VERI/applications/$KIMLIK.desktop" > "$AYAR/autostart/$KIMLIK.desktop"
fi
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true
# Açık olan Plasma eski simge önbelleğini bellekte tutar; haber verilmezse Nudge'ın simgesi boş sayfa görünür
command -v dbus-send >/dev/null && dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0 2>/dev/null || true

echo "Nudge kuruldu. Uygulama menüsünden ya da şu komutla aç: $KOMUT/nudge"
[ $OTOMATIK = 1 ] && echo "Oturum açılınca kendiliğinden başlayacak."
[ $KOPRU = 1 ] && echo "Dosya işlerindeki durdur düğmesi, oturumu bir kez kapatıp açınca görünür."
if [ $ACIKTI = 1 ]; then
  setsid -f "$KOMUT/nudge" >/dev/null 2>&1 </dev/null
  echo "Açık olan Nudge yeni sürümüyle yeniden açıldı."
fi
exit 0
