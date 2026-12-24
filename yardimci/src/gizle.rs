//! Plasma'nın kendi baloncuklarını geçici olarak susturma.
//!
//! Ses/parlaklık göstergesi `plasmarc` içindeki `[OSD] Enabled` ayarıyla kapanır. Değiştirmeden önce
//! eski değer durum klasörüne yazılır; `geri_ver` onu yerine koyar. Nudge çökse bile bir sonraki açılış
//! (ya da `nudge baloncuklari-geri-ver`) aynı dosyadan eski haline döndürür.
//! Bildirimler ayar değiştirmez: "Rahatsız etme" isteği D-Bus bağlantısına bağlıdır, Nudge ölünce kendiliğinden kalkar.

use std::path::{Path, PathBuf};
use std::process::Command;

pub fn klasor(degisken: &str, ev_alti: &str) -> PathBuf {
    std::env::var_os(degisken)
        .map(PathBuf::from)
        .filter(|p| p.is_absolute())
        .unwrap_or_else(|| PathBuf::from(std::env::var_os("HOME").unwrap_or_default()).join(ev_alti))
}
fn plasmarc() -> PathBuf {
    klasor("XDG_CONFIG_HOME", ".config").join("plasmarc")
}
fn kayit() -> PathBuf {
    klasor("XDG_STATE_HOME", ".local/state").join("nudge/plasma-gostergesi")
}

/// KDE ayar metninde `[grup] anahtar` değeri.
pub fn deger(metin: &str, grup: &str, anahtar: &str) -> Option<String> {
    let mut icinde = false;
    let mut bulunan = None;
    for s in metin.lines().map(str::trim) {
        if s.starts_with('[') {
            icinde = s.strip_prefix('[').and_then(|s| s.strip_suffix(']')) == Some(grup);
        } else if icinde && let Some((k, v)) = s.split_once('=') && k.trim() == anahtar {
            bulunan = Some(v.trim().to_string());
        }
    }
    bulunan
}

/// Saklanan eski değer: dosya yoktu, anahtar yoktu ya da şu değerdeydi.
#[derive(Debug, PartialEq, Clone)]
pub enum Eski {
    DosyaYok,
    AnahtarYok,
    Deger(String),
}
impl Eski {
    fn yaz(&self) -> String {
        match self {
            Eski::DosyaYok => "dosya-yok".into(),
            Eski::AnahtarYok => "anahtar-yok".into(),
            Eski::Deger(d) => format!("deger={d}"),
        }
    }
    fn oku(s: &str) -> Eski {
        match s.trim() {
            "dosya-yok" => Eski::DosyaYok,
            s => s.strip_prefix("deger=").map_or(Eski::AnahtarYok, |d| Eski::Deger(d.into())),
        }
    }
}

/// Göstergeyi kapatmak için saklanacak değer. Kullanıcı zaten kapatmışsa `None`: dokunma.
pub fn saklanacak(metin: Option<&str>) -> Option<Eski> {
    let Some(m) = metin else { return Some(Eski::DosyaYok) };
    match deger(m, "OSD", "Enabled") {
        None => Some(Eski::AnahtarYok),
        Some(d) if d.eq_ignore_ascii_case("false") || d == "0" => None,
        Some(d) => Some(Eski::Deger(d)),
    }
}

fn ayar_yaz(deger: Option<&str>) -> bool {
    let mut c = Command::new("kwriteconfig6");
    c.args(["--notify", "--file", "plasmarc", "--group", "OSD", "--key", "Enabled"]);
    match deger {
        Some(d) => c.arg(d),
        None => c.arg("--delete").arg(""),
    };
    c.status().is_ok_and(|d| d.success())
}

/// plasmashell'in ses/parlaklık göstergesini kapatır. Kapalıysa bir şey yapmaz.
pub fn gizle() {
    if kayit().exists() {
        return;
    }
    let metin = std::fs::read_to_string(plasmarc()).ok();
    let Some(eski) = saklanacak(metin.as_deref()) else { return };
    // Önce kayıt, sonra değişiklik: arada kesilirse geri dönüş yine mümkün olsun.
    let yazildi = kayit().parent().is_some_and(|k| std::fs::create_dir_all(k).is_ok()) && std::fs::write(kayit(), eski.yaz()).is_ok();
    if !yazildi {
        eprintln!("nudge: eski değer saklanamadı, Plasma göstergesine dokunulmadı");
        return;
    }
    if !ayar_yaz(Some("false")) {
        let _ = std::fs::remove_file(kayit());
        eprintln!("nudge: kwriteconfig6 çalışmadı, Plasma göstergesine dokunulmadı");
    }
}

/// Eski değeri yerine koyar. Kayıt yoksa ya da kullanıcı ayarı bu arada kendisi değiştirdiyse dokunmaz.
pub fn geri_ver() {
    let Ok(k) = std::fs::read_to_string(kayit()) else { return };
    let eski = Eski::oku(&k);
    let bizimki = std::fs::read_to_string(plasmarc()).is_ok_and(|m| deger(&m, "OSD", "Enabled").as_deref() == Some("false"));
    if bizimki {
        let tamam = match &eski {
            Eski::Deger(d) => ayar_yaz(Some(d)),
            _ => ayar_yaz(None),
        };
        if !tamam {
            eprintln!("nudge: Plasma göstergesi geri açılamadı; Nudge'ın sonraki açılışında yeniden denenecek");
            return;
        }
        if eski == Eski::DosyaYok && bos(&plasmarc()) {
            let _ = std::fs::remove_file(plasmarc());
        }
    }
    let _ = std::fs::remove_file(kayit());
    let _ = kayit().parent().map(std::fs::remove_dir);
}
fn bos(p: &Path) -> bool {
    std::fs::read_to_string(p).is_ok_and(|m| m.trim().is_empty())
}

/// Kullanıcı klavye düzeni göstergesini kapatmış mı?
pub fn duzen_gostergesi_kapali() -> bool {
    std::fs::read_to_string(plasmarc()).is_ok_and(|m| deger(&m, "OSD", "kbdLayoutChangedEnabled").as_deref() == Some("false"))
}

#[cfg(test)]
mod testler {
    use super::*;

    #[test]
    fn deger_dogru_gruptan_okunur() {
        let m = "[Theme]\nEnabled=true\nname=breeze\n\n[OSD]\nkbdLayoutChangedEnabled=false\nEnabled = true\n[OSD][alt]\nEnabled=false\n";
        assert_eq!(deger(m, "OSD", "Enabled").as_deref(), Some("true"));
        assert_eq!(deger(m, "Theme", "name").as_deref(), Some("breeze"));
        assert_eq!(deger(m, "OSD", "yok"), None);
    }
    #[test]
    fn eski_deger_kayipsiz_saklanir() {
        assert_eq!(saklanacak(None), Some(Eski::DosyaYok));
        assert_eq!(saklanacak(Some("[Theme]\nname=a\n")), Some(Eski::AnahtarYok));
        assert_eq!(saklanacak(Some("[OSD]\nEnabled=true\n")), Some(Eski::Deger("true".into())));
        for e in [Eski::DosyaYok, Eski::AnahtarYok, Eski::Deger("true".into())] {
            assert_eq!(Eski::oku(&e.yaz()), e);
        }
    }
    #[test]
    fn kullanicinin_kapattigina_dokunulmaz() {
        assert_eq!(saklanacak(Some("[OSD]\nEnabled=false\n")), None);
    }
}
