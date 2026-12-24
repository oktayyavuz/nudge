//! Hızlı kontrol panelinin sistem tarafı: işlemci/bellek/ağ ölçümü, Wi-Fi, Bluetooth, uçak kipi,
//! gece ışığı, parlaklık, ekran görüntüsü, renk seçici ve tek not.
//!
//! Hiçbiri kendi başına çalışmaz; arayüz sorunca bakılır. Olmayan donanım ya da hizmet `null` döner.

use serde_json::json;
use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::Instant;
use zbus::fdo::DBusProxy;
use zbus::{Connection, OwnedObjectPath, OwnedVariant, Variant};

type Sonuc<T> = Result<T, String>;
fn yazi(e: impl std::fmt::Display) -> String {
    e.to_string()
}

// --- Ölçüm ---------------------------------------------------------------------------------------

#[derive(Default)]
pub struct Olcer {
    islemci: (u64, u64),
    ag: (u64, u64),
    an: Option<Instant>,
    isi: Option<Option<PathBuf>>,
}

/// `/proc/stat` ilk satırı → (toplam, boşta)
pub fn islemci_oku(metin: &str) -> Option<(u64, u64)> {
    let n: Vec<u64> = metin.lines().next()?.strip_prefix("cpu ")?.split_whitespace().take(8).filter_map(|s| s.parse().ok()).collect();
    (n.len() >= 5).then(|| (n.iter().sum(), n[3] + n[4]))
}
/// `/proc/meminfo` → dolu yüzde
pub fn bellek_oku(metin: &str) -> Option<u32> {
    let al = |ad: &str| metin.lines().find_map(|s| s.strip_prefix(ad)?.split_whitespace().next()?.parse::<f64>().ok());
    let (toplam, bos) = (al("MemTotal:")?, al("MemAvailable:")?);
    (toplam > 0.0).then(|| ((1.0 - bos / toplam) * 100.0).round() as u32)
}
/// `/proc/net/dev` → gerçek ağ kartlarında (inen, çıkan) bayt
pub fn ag_oku(metin: &str, gercek: impl Fn(&str) -> bool) -> (u64, u64) {
    metin.lines().filter_map(|s| s.split_once(':')).filter(|(ad, _)| gercek(ad.trim())).fold((0, 0), |t, (_, s)| {
        let n: Vec<u64> = s.split_whitespace().map(|n| n.parse().unwrap_or(0)).collect();
        (t.0 + n.first().unwrap_or(&0), t.1 + n.get(8).unwrap_or(&0))
    })
}
fn isi_dosyasi() -> Option<PathBuf> {
    let oku = |p: PathBuf| std::fs::read_to_string(p).unwrap_or_default().trim().to_string();
    std::fs::read_dir("/sys/class/hwmon").ok()?.flatten().map(|d| d.path()).find_map(|d| {
        let ad = oku(d.join("name"));
        ["coretemp", "k10temp", "zenpower", "cpu_thermal"].contains(&ad.as_str()).then(|| d.join("temp1_input")).filter(|p| p.exists())
    })
}
impl Olcer {
    /// Önceki çağrıdan bu yana geçen sürenin ortalaması. İlk çağrıda hızlar 0'dır.
    pub fn oku(&mut self) -> String {
        let dosya = |p: &str| std::fs::read_to_string(p).unwrap_or_default();
        let simdi = Instant::now();
        let sure = self.an.replace(simdi).map(|a| (simdi - a).as_secs_f64()).filter(|s| *s > 0.05);
        let i = islemci_oku(&dosya("/proc/stat")).unwrap_or_default();
        let ag = ag_oku(&dosya("/proc/net/dev"), |ad| Path::new("/sys/class/net").join(ad).join("device").exists());
        let (di, da) = ((i.0.saturating_sub(self.islemci.0), i.1.saturating_sub(self.islemci.1)), self.ag);
        let islemci = if sure.is_some() && di.0 > 0 { 100 - (di.1.min(di.0) * 100 + di.0 / 2) / di.0 } else { 0 };
        let hiz = |s: u64, o: u64| sure.map_or(0, |t| (s.saturating_sub(o) as f64 / t) as u64);
        let isi = self.isi.get_or_insert_with(isi_dosyasi).as_ref();
        let isi = isi.and_then(|p| std::fs::read_to_string(p).ok()?.trim().parse::<i64>().ok()).map(|m| m / 1000);
        let j = json!({ "islemci": islemci, "bellek": bellek_oku(&dosya("/proc/meminfo")), "isi": isi, "inen": hiz(ag.0, da.0), "cikan": hiz(ag.1, da.1) });
        (self.islemci, self.ag) = (i, ag);
        j.to_string()
    }
}

// --- Düğmeler ------------------------------------------------------------------------------------

const NM: &str = "org.freedesktop.NetworkManager";
const NM_YOL: &str = "/org/freedesktop/NetworkManager";
const BT: &str = "org.bluez";
const GECE: (&str, &str, &str) = ("org.kde.KWin", "/org/kde/KWin/NightLight", "org.kde.KWin.NightLight");
const ISIK: &str = "org.kde.ScreenBrightness";
const ISIK_YOL: &str = "/org/kde/ScreenBrightness";
const ISIK_EKRAN: &str = "org.kde.ScreenBrightness.Display";

#[derive(Default)]
pub struct Kontrol {
    sistem: Option<Connection>,
    /// Gece ışığını durdurma çerezimiz.
    gece: Option<u32>,
}

async fn acik_mi(h: &Connection, hizmet: &str) -> bool {
    let Ok(ad) = hizmet.try_into() else { return false };
    match DBusProxy::new(h).await {
        Ok(p) => p.name_has_owner(ad).await.unwrap_or(false),
        Err(_) => false,
    }
}
async fn al(h: &Connection, hizmet: &str, yol: &str, arayuz: &str, ad: &str) -> Option<OwnedVariant> {
    let y = h.call_method(Some(hizmet), yol, Some("org.freedesktop.DBus.Properties"), "Get", &(arayuz, ad)).await.ok()?;
    y.body().deserialize::<OwnedVariant>().ok()
}
async fn koy(h: &Connection, hizmet: &str, yol: &str, arayuz: &str, ad: &str, deger: Variant<'_>) -> Sonuc<()> {
    h.call_method(Some(hizmet), yol, Some("org.freedesktop.DBus.Properties"), "Set", &(arayuz, ad, deger)).await.map(|_| ()).map_err(yazi)
}
fn mantik(v: Option<OwnedVariant>) -> Option<bool> {
    v.and_then(|v| if let Variant::Bool(b) = &*v { Some(*b) } else { None })
}
fn metin(v: Option<OwnedVariant>) -> Option<String> {
    v.and_then(|v| match &*v {
        Variant::Str(s) => Some(s.to_string()),
        Variant::ObjectPath(p) => Some(p.to_string()),
        _ => None,
    })
}
fn sayi(v: Option<OwnedVariant>) -> Option<i64> {
    v.and_then(|v| match &*v {
        Variant::I32(n) => Some(*n as i64),
        Variant::U32(n) => Some(*n as i64),
        _ => None,
    })
}

type BtNesneler = HashMap<OwnedObjectPath, HashMap<String, HashMap<String, OwnedVariant>>>;

/// Uçak kipi açılırken kapattıklarımız; kapanınca yalnız bunlar geri açılır.
fn ucak_kaydi() -> PathBuf {
    crate::gizle::klasor("XDG_STATE_HOME", ".local/state").join("nudge/ucak-kipi")
}

impl Kontrol {
    async fn sistem(&mut self) -> Option<Connection> {
        if self.sistem.is_none() {
            self.sistem = Connection::system().await.ok();
        }
        self.sistem.clone()
    }

    async fn wifi(&self, s: &Connection) -> Option<(bool, String)> {
        if !acik_mi(s, NM).await {
            return None;
        }
        let y = s.call_method(Some(NM), NM_YOL, Some(NM), "GetDevices", &()).await.ok()?;
        let aygitlar: Vec<OwnedObjectPath> = y.body().deserialize().ok()?;
        for a in aygitlar {
            if sayi(al(s, NM, a.as_str(), "org.freedesktop.NetworkManager.Device", "DeviceType").await) != Some(2) {
                continue;
            }
            let acik = mantik(al(s, NM, NM_YOL, NM, "WirelessEnabled").await)?;
            let bagli = metin(al(s, NM, a.as_str(), "org.freedesktop.NetworkManager.Device", "ActiveConnection").await).filter(|p| p != "/");
            let ad = match bagli {
                Some(p) => metin(al(s, NM, &p, "org.freedesktop.NetworkManager.Connection.Active", "Id").await),
                None => None,
            };
            return Some((acik, ad.unwrap_or_default()));
        }
        None
    }
    /// (adaptör yolu, açık mı, bağlı aygıt)
    async fn bluetooth(&self, s: &Connection) -> Option<(String, bool, String)> {
        if !acik_mi(s, BT).await {
            return None;
        }
        let y = s.call_method(Some(BT), "/", Some("org.freedesktop.DBus.ObjectManager"), "GetManagedObjects", &()).await.ok()?;
        let n: BtNesneler = y.body().deserialize().ok()?;
        let oz = |a: &str, k: &str| n.iter().filter_map(|(y, i)| Some((y.to_string(), i.get(a)?.get(k)?.clone()))).collect::<Vec<_>>();
        let mut adaptor = oz("org.bluez.Adapter1", "Powered");
        adaptor.sort_by(|a, b| a.0.cmp(&b.0));
        let (yol, acik) = adaptor.into_iter().next()?;
        let bagli = oz("org.bluez.Device1", "Connected").into_iter().find(|(_, v)| mantik(Some(v.clone())) == Some(true)).map(|(y, _)| y);
        let ad = bagli.and_then(|b| oz("org.bluez.Device1", "Alias").into_iter().find(|(y, _)| *y == b)).and_then(|(_, v)| metin(Some(v)));
        Some((yol, mantik(Some(acik))?, ad.unwrap_or_default()))
    }

    pub async fn oku(&mut self, oturum: &Connection) -> String {
        let s = self.sistem().await;
        let (wifi, bt) = match &s {
            Some(s) => (self.wifi(s).await, self.bluetooth(s).await),
            None => (None, None),
        };
        let ucak = (wifi.is_some() || bt.is_some())
            .then(|| ucak_kaydi().exists() && !wifi.as_ref().is_some_and(|w| w.0) && !bt.as_ref().is_some_and(|b| b.1));
        let gece = if acik_mi(oturum, GECE.0).await && mantik(al(oturum, GECE.0, GECE.1, GECE.2, "available").await) == Some(true) {
            let kurulu = mantik(al(oturum, GECE.0, GECE.1, GECE.2, "enabled").await).unwrap_or(false);
            let durdu = mantik(al(oturum, GECE.0, GECE.1, GECE.2, "inhibited").await).unwrap_or(false);
            if !durdu {
                self.gece = None;
            }
            Some(json!({ "kurulu": kurulu, "acik": kurulu && !durdu, "bizim": self.gece.is_some() }))
        } else {
            None
        };
        let mut isik = vec![];
        if acik_mi(oturum, ISIK).await
            && let Some(v) = al(oturum, ISIK, ISIK_YOL, ISIK, "DisplaysDBusNames").await
            && let Ok(adlar) = <Vec<String>>::try_from(v)
        {
            for ad in adlar {
                let yol = format!("{ISIK_YOL}/{ad}");
                let deger = sayi(al(oturum, ISIK, &yol, ISIK_EKRAN, "Brightness").await);
                let en_cok = sayi(al(oturum, ISIK, &yol, ISIK_EKRAN, "MaxBrightness").await);
                let etiket = metin(al(oturum, ISIK, &yol, ISIK_EKRAN, "Label").await).unwrap_or_default();
                if let (Some(d), Some(c)) = (deger, en_cok.filter(|c| *c > 0)) {
                    isik.push(json!({ "ad": ad, "etiket": etiket, "deger": d, "enCok": c }));
                }
            }
        }
        json!({
            "wifi": wifi.map(|(acik, ad)| json!({ "acik": acik, "ad": ad })),
            "bluetooth": bt.map(|(_, acik, ad)| json!({ "acik": acik, "ad": ad })),
            "ucak": ucak.map(|acik| json!({ "acik": acik })),
            "gece": gece,
            "isik": isik,
        })
        .to_string()
    }

    async fn bt_yaz(&self, s: &Connection, ac: bool) -> Sonuc<()> {
        let (yol, _, _) = self.bluetooth(s).await.ok_or("Bluetooth yok")?;
        let ilk = koy(s, BT, &yol, "org.bluez.Adapter1", "Powered", ac.into()).await;
        if ilk.is_ok() || !ac {
            return ilk;
        }
        // Yazılımla kapatılmışsa önce kilidi kaldır
        let _ = Command::new("rfkill").args(["unblock", "bluetooth"]).status();
        koy(s, BT, &yol, "org.bluez.Adapter1", "Powered", true.into()).await
    }

    pub async fn yaz(&mut self, oturum: &Connection, ad: &str, deger: i32) -> Sonuc<()> {
        let ac = deger != 0;
        if let Some(ekran) = ad.strip_prefix("isik:") {
            if !ekran.chars().all(|c| c.is_ascii_alphanumeric() || c == '_') {
                return Err("ekran adı geçersiz".into());
            }
            // 1: Plasma'nın göstergesi açılmasın, kaydırıcı zaten gösteriyor
            let yol = format!("{ISIK_YOL}/{ekran}");
            return oturum.call_method(Some(ISIK), yol.as_str(), Some(ISIK_EKRAN), "SetBrightness", &(deger, 1u32)).await.map(|_| ()).map_err(yazi);
        }
        if ad == "gece" {
            if ac {
                let Some(c) = self.gece.take() else { return Ok(()) };
                return oturum.call_method(Some(GECE.0), GECE.1, Some(GECE.2), "uninhibit", &(c,)).await.map(|_| ()).map_err(yazi);
            }
            let y = oturum.call_method(Some(GECE.0), GECE.1, Some(GECE.2), "inhibit", &()).await.map_err(yazi)?;
            self.gece = Some(y.body().deserialize().map_err(yazi)?);
            return Ok(());
        }
        let s = self.sistem().await.ok_or("sistem veri yoluna bağlanılamadı")?;
        match ad {
            "wifi" => koy(&s, NM, NM_YOL, NM, "WirelessEnabled", ac.into()).await,
            "bluetooth" => self.bt_yaz(&s, ac).await,
            "ucak" => {
                let kayit = ucak_kaydi();
                if ac {
                    let w = self.wifi(&s).await.is_some_and(|w| w.0);
                    let b = self.bluetooth(&s).await.is_some_and(|b| b.1);
                    if let Some(k) = kayit.parent() {
                        std::fs::create_dir_all(k).map_err(yazi)?;
                    }
                    std::fs::write(&kayit, format!("{}{}", if w { "wifi " } else { "" }, if b { "bluetooth" } else { "" })).map_err(yazi)?;
                    let bir = if w { koy(&s, NM, NM_YOL, NM, "WirelessEnabled", false.into()).await } else { Ok(()) };
                    let iki = if b { self.bt_yaz(&s, false).await } else { Ok(()) };
                    bir.and(iki)
                } else {
                    let k = std::fs::read_to_string(&kayit).unwrap_or_default();
                    let _ = std::fs::remove_file(&kayit);
                    let bir = if k.contains("wifi") { koy(&s, NM, NM_YOL, NM, "WirelessEnabled", true.into()).await } else { Ok(()) };
                    let iki = if k.contains("bluetooth") { self.bt_yaz(&s, true).await } else { Ok(()) };
                    bir.and(iki)
                }
            }
            _ => Err(format!("bilinmeyen düğme: {ad}")),
        }
    }
}

// --- Araçlar -------------------------------------------------------------------------------------

fn an_yazisi() -> String {
    unsafe {
        let t = libc::time(std::ptr::null_mut());
        let mut z: libc::tm = std::mem::zeroed();
        libc::localtime_r(&t, &mut z);
        format!("{}-{:02}-{:02} {:02}.{:02}.{:02}", z.tm_year + 1900, z.tm_mon + 1, z.tm_mday, z.tm_hour, z.tm_min, z.tm_sec)
    }
}
/// Spectacle ile ekran görüntüsü alır; vazgeçilirse `None`. Bitene kadar bekler.
pub fn ekran_al(alan: bool) -> Sonuc<Option<String>> {
    let ev = PathBuf::from(std::env::var_os("HOME").unwrap_or_default());
    let resimler = Command::new("xdg-user-dir").arg("PICTURES").output().ok().and_then(|c| String::from_utf8(c.stdout).ok());
    let resimler = resimler.map(|s| PathBuf::from(s.trim())).filter(|p| p.is_absolute() && *p != ev).unwrap_or_else(|| ev.join("Resimler"));
    let klasor = resimler.join("Ekran Görüntüleri");
    std::fs::create_dir_all(&klasor).map_err(yazi)?;
    let dosya = klasor.join(format!("Ekran görüntüsü {}.png", an_yazisi()));
    let tur = if alan { "-r" } else { "-f" };
    Command::new("spectacle").args(["-b", "-n", tur, "-o"]).arg(&dosya).status().map_err(|_| "Spectacle kurulu değil".to_string())?;
    // Dosya, komut döndükten hemen sonra yazılıyor olabilir
    for _ in 0..20 {
        if std::fs::metadata(&dosya).is_ok_and(|m| m.len() > 0) {
            return Ok(Some(dosya.to_string_lossy().into_owned()));
        }
        std::thread::sleep(std::time::Duration::from_millis(100));
    }
    Ok(None)
}
/// KWin'in renk seçicisi; seçileni panoya da koyar. Vazgeçilirse `None`. İkinci değer: panoya kondu mu.
pub async fn renk_sec(h: &Connection) -> Option<(String, bool)> {
    let y = h.call_method(Some("org.kde.KWin"), "/ColorPicker", Some("org.kde.kwin.ColorPicker"), "pick", &()).await.ok()?;
    let (n,): (u32,) = y.body().deserialize().ok()?;
    let renk = format!("#{:06x}", n & 0xff_ffff);
    let kondu = h.call_method(Some("org.kde.klipper"), "/klipper", Some("org.kde.klipper.klipper"), "setClipboardContents", &(renk.as_str(),)).await.is_ok();
    Some((renk, kondu))
}
pub async fn klasorde_goster(h: &Connection, url: &str) -> Sonuc<()> {
    let ad = "org.freedesktop.FileManager1";
    h.call_method(Some(ad), "/org/freedesktop/FileManager1", Some(ad), "ShowItems", &(vec![url], "")).await.map(|_| ()).map_err(yazi)
}

pub fn not_yolu() -> PathBuf {
    crate::gizle::klasor("XDG_DATA_HOME", ".local/share").join("nudge/not.txt")
}
pub fn not_oku(yol: &Path) -> String {
    std::fs::read_to_string(yol).unwrap_or_default()
}
/// Yarıda kesilirse eski not kaybolmasın diye önce yanına yazılır.
pub fn not_yaz(yol: &Path, metin: &str) -> std::io::Result<()> {
    if let Some(k) = yol.parent() {
        std::fs::create_dir_all(k)?;
    }
    let gecici = yol.with_extension("yeni");
    std::fs::write(&gecici, metin)?;
    std::fs::rename(gecici, yol)
}

#[cfg(test)]
mod testler {
    use super::*;
    use serde_json::Value as Json;

    #[test]
    fn islemci_satiri() {
        assert_eq!(islemci_oku("cpu  10 0 10 70 10 0 0 0 0 0\ncpu0 1 1 1 1"), Some((100, 80)));
        assert_eq!(islemci_oku("bozuk"), None);
    }
    #[test]
    fn bellek_yuzdesi() {
        assert_eq!(bellek_oku("MemTotal:  1000 kB\nMemFree: 1 kB\nMemAvailable:  250 kB\n"), Some(75));
        assert_eq!(bellek_oku(""), None);
    }
    #[test]
    fn ag_yalniz_gercek_kartlar() {
        let m = "Inter-| Receive\n face |bytes\n  lo: 99 0 0 0 0 0 0 0 99 0\n wlan0: 100 1 0 0 0 0 0 0 40 1\ndocker0: 5 0 0 0 0 0 0 0 5 0\nenp7s0:7 1 0 0 0 0 0 0 3 1\n";
        assert_eq!(ag_oku(m, |a| a == "wlan0" || a == "enp7s0"), (107, 43));
    }
    #[test]
    fn olcer_ilk_cagrida_hiz_vermez() {
        let j: Json = serde_json::from_str(&Olcer::default().oku()).unwrap();
        assert_eq!((j["islemci"].as_u64(), j["inen"].as_u64()), (Some(0), Some(0)));
    }
    #[test]
    fn not_yazilir_okunur() {
        let k = std::env::temp_dir().join(format!("nudge-not-{}", std::process::id()));
        let y = k.join("a/not.txt");
        assert_eq!(not_oku(&y), "");
        not_yaz(&y, "süt al\nekmek").unwrap();
        not_yaz(&y, "süt al").unwrap();
        assert_eq!(not_oku(&y), "süt al");
        assert_eq!(std::fs::read_dir(k.join("a")).unwrap().count(), 1);
        std::fs::remove_dir_all(k).unwrap();
    }
}
