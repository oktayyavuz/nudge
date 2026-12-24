//! Dosya işlerinin (kopyalama, indirme) durumu.
//!
//! KDE uygulamaları ilerlemeyi plasmashell'e D-Bus çağrılarıyla bildirir. Burası o çağrıların
//! yalnız kopyasını işler; hizmetin sahibi hep plasmashell'dir. D-Bus'tan bağımsız olduğu için
//! tek başına sınanabilir.

use serde::Serialize;
use std::collections::{HashMap, VecDeque};
use std::time::{Duration, Instant};

/// Biten iş arayüzde "tamam" gösterilebilsin diye bu kadar listede kalır.
pub const BITEN_SURESI: Duration = Duration::from_secs(6);
/// Yanıtı gelmeyen iş isteği bu süreden sonra unutulur.
const ISTEK_OMRU: Duration = Duration::from_secs(10);
/// KIO'nun "kullanıcı vazgeçti" hata kodu.
const VAZGECILDI: u32 = 1;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum Durum {
    Suruyor,
    Askida,
    Bitti,
    Iptal,
    Hata,
}

#[derive(Clone, Debug, Serialize)]
pub struct Is {
    pub id: u32,
    pub uygulama: String,
    pub baslik: String,
    pub ad: String,
    pub hedef: String,
    pub yuzde: u32,
    pub islenen: u64,
    pub toplam: u64,
    pub hiz: u64,
    pub dosya: u64,
    pub toplam_dosya: u64,
    pub durum: Durum,
    pub hata: String,
    pub durdurulabilir: bool,
    #[serde(skip)]
    pub gonderen: String,
    #[serde(skip)]
    bitis: Option<Instant>,
    #[serde(skip)]
    kisa: bool,
}

/// D-Bus değerinin bizi ilgilendiren kadarı.
#[derive(Clone, Debug)]
pub enum Deger {
    Sayi(u64),
    Yazi(String),
    Mantik(bool),
}

impl Deger {
    fn sayi(&self) -> u64 {
        match self {
            Deger::Sayi(n) => *n,
            _ => 0,
        }
    }
    fn yazi(&self) -> String {
        match self {
            Deger::Yazi(s) => s.clone(),
            _ => String::new(),
        }
    }
}

struct Istek {
    seri: u32,
    gonderen: String,
    uygulama: String,
    durdurulabilir: bool,
    ozellikler: HashMap<String, Deger>,
    an: Instant,
}

#[derive(Default)]
pub struct Depo {
    isler: Vec<Is>,
    istekler: VecDeque<Istek>,
}

/// `/org/kde/notificationmanager/jobs/JobView_12` → 12
pub fn yoldan_kimlik(yol: &str) -> Option<u32> {
    yol.rsplit_once("JobView_")?.1.parse().ok()
}

/// Yol ya da adresten yalnız dosya adını bırakır.
pub fn dosya_adi(s: &str) -> String {
    let s = s.trim().trim_end_matches('/');
    if !s.contains('/') {
        return s.to_string();
    }
    let adres = s.contains("://");
    let son = s.rsplit('/').next().unwrap_or(s);
    if adres { yuzde_coz(son.split(['?', '#']).next().unwrap_or(son)) } else { son.to_string() }
}

fn yuzde_coz(s: &str) -> String {
    let b = s.as_bytes();
    let mut cikti = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        let onalti = (b[i] == b'%')
            .then(|| b.get(i + 1..i + 3))
            .flatten()
            .and_then(|h| std::str::from_utf8(h).ok())
            .and_then(|h| u8::from_str_radix(h, 16).ok());
        match onalti {
            Some(v) => {
                cikti.push(v);
                i += 3;
            }
            None => {
                cikti.push(b[i]);
                i += 1;
            }
        }
    }
    String::from_utf8_lossy(&cikti).into_owned()
}

impl Depo {
    /// Uygulama yeni bir iş görünümü istedi. Yol, plasmashell'in yanıtıyla gelecek.
    pub fn istek(&mut self, seri: u32, gonderen: &str, uygulama: &str, yetenek: i32, ozellikler: HashMap<String, Deger>) {
        self.istekler.retain(|i| i.an.elapsed() < ISTEK_OMRU);
        self.istekler.push_back(Istek {
            seri,
            gonderen: gonderen.into(),
            uygulama: uygulama.into(),
            durdurulabilir: yetenek & 1 != 0,
            ozellikler,
            an: Instant::now(),
        });
    }

    /// plasmashell isteği yanıtladı: iş artık bu kimlikle anılıyor.
    pub fn yanit(&mut self, seri: u32, alici: &str, yol: &str) {
        let Some(id) = yoldan_kimlik(yol) else { return };
        let Some(n) = self.istekler.iter().position(|i| i.seri == seri && i.gonderen == alici) else { return };
        let istek = self.istekler.remove(n).unwrap();
        let is = self.bul(id, alici);
        is.uygulama = istek.uygulama;
        is.durdurulabilir = istek.durdurulabilir;
        self.guncelle(id, alici, &istek.ozellikler);
    }

    fn bul(&mut self, id: u32, gonderen: &str) -> &mut Is {
        // plasmashell yeniden başlarsa kimlikler baştan sayılır; gönderen de tutmalı.
        if let Some(n) = self.isler.iter().position(|i| i.id == id && i.gonderen == gonderen && i.bitis.is_none()) {
            return &mut self.isler[n];
        }
        self.isler.retain(|i| i.id != id);
        self.isler.push(Is {
            id,
            uygulama: String::new(),
            baslik: String::new(),
            ad: String::new(),
            hedef: String::new(),
            yuzde: 0,
            islenen: 0,
            toplam: 0,
            hiz: 0,
            dosya: 0,
            toplam_dosya: 0,
            durum: Durum::Suruyor,
            hata: String::new(),
            durdurulabilir: false,
            gonderen: gonderen.into(),
            bitis: None,
            kisa: false,
        });
        self.isler.last_mut().unwrap()
    }

    pub fn guncelle(&mut self, id: u32, gonderen: &str, ozellikler: &HashMap<String, Deger>) {
        let is = self.bul(id, gonderen);
        for (k, v) in ozellikler {
            match k.as_str() {
                "title" => is.baslik = v.yazi(),
                "percent" => is.yuzde = v.sayi().min(100) as u32,
                "processedBytes" => is.islenen = v.sayi(),
                "totalBytes" => is.toplam = v.sayi(),
                "processedFiles" => is.dosya = v.sayi(),
                "totalFiles" => is.toplam_dosya = v.sayi(),
                "speed" => is.hiz = v.sayi(),
                "destUrl" => is.hedef = v.yazi(),
                "transient" => is.kisa = matches!(v, Deger::Mantik(true)),
                "suspended" => {
                    is.durum = if matches!(v, Deger::Mantik(true)) { Durum::Askida } else { Durum::Suruyor }
                }
                // İlk açıklama satırı kaynaktır: "Kaynak: /ev/video.mp4"
                "descriptionValue1" if !v.yazi().is_empty() => is.ad = dosya_adi(&v.yazi()),
                _ => {}
            }
        }
        if is.ad.is_empty() && !is.hedef.is_empty() {
            is.ad = dosya_adi(&is.hedef);
        }
    }

    pub fn bitir(&mut self, id: u32, gonderen: &str, hata: u32, ileti: &str) {
        let Some(is) = self.isler.iter_mut().find(|i| i.id == id && i.gonderen == gonderen) else { return };
        is.durum = match hata {
            0 => Durum::Bitti,
            VAZGECILDI => Durum::Iptal,
            _ => Durum::Hata,
        };
        if hata == 0 {
            is.yuzde = 100;
        }
        is.hata = ileti.into();
        is.bitis = Some(Instant::now());
    }

    /// Uygulama işi bitirmeden kapandı.
    pub fn gonderen_gitti(&mut self, gonderen: &str) {
        self.isler.retain(|i| i.gonderen != gonderen || i.bitis.is_some());
    }

    /// Süresi dolan bitmiş işleri atar; liste değiştiyse `true`.
    pub fn supur(&mut self) -> bool {
        let once = self.isler.len();
        self.isler.retain(|i| i.bitis.is_none_or(|b| b.elapsed() < BITEN_SURESI));
        once != self.isler.len()
    }

    pub fn gonderenler(&self) -> Vec<String> {
        let mut g: Vec<String> = self.isler.iter().filter(|i| i.bitis.is_none()).map(|i| i.gonderen.clone()).collect();
        g.sort();
        g.dedup();
        g
    }

    pub fn bos(&self) -> bool {
        self.isler.is_empty()
    }

    pub fn json(&self) -> String {
        let gorunen: Vec<&Is> = self.isler.iter().filter(|i| !i.kisa).collect();
        serde_json::to_string(&gorunen).unwrap_or_else(|_| "[]".into())
    }
}

#[cfg(test)]
mod testler {
    use super::*;

    fn oz(c: &[(&str, Deger)]) -> HashMap<String, Deger> {
        c.iter().map(|(k, v)| (k.to_string(), v.clone())).collect()
    }

    #[test]
    fn dosya_adi_ayiklanir() {
        assert_eq!(dosya_adi("/ev/indirilen/tatil videosu.mp4"), "tatil videosu.mp4");
        assert_eq!(dosya_adi("https://ornek.org/a/g%C3%BCne%C5%9F.zip?x=1#y"), "güneş.zip");
        assert_eq!(dosya_adi("smb://sunucu/klasor/"), "klasor");
        assert_eq!(dosya_adi("yalniz-ad.iso"), "yalniz-ad.iso");
        assert_eq!(dosya_adi("/ev/%50 indirim.pdf"), "%50 indirim.pdf");
    }

    #[test]
    fn istek_yanitla_eslesir() {
        let mut d = Depo::default();
        d.istek(7, ":1.5", "org.kde.dolphin", 1, oz(&[("title", Deger::Yazi("Kopyalanıyor".into()))]));
        d.istek(7, ":1.9", "org.kde.ark", 0, oz(&[]));
        d.yanit(7, ":1.9", "/org/kde/notificationmanager/jobs/JobView_2");
        d.yanit(7, ":1.5", "/org/kde/notificationmanager/jobs/JobView_1");
        let j: serde_json::Value = serde_json::from_str(&d.json()).unwrap();
        assert_eq!(j[0]["uygulama"], "org.kde.ark");
        assert_eq!(j[0]["durdurulabilir"], false);
        assert_eq!(j[1]["id"], 1);
        assert_eq!(j[1]["baslik"], "Kopyalanıyor");
        assert_eq!(j[1]["durdurulabilir"], true);
    }

    #[test]
    fn ilerleme_ve_bitis() {
        let mut d = Depo::default();
        d.guncelle(3, ":1.5", &oz(&[("percent", Deger::Sayi(48)), ("descriptionValue1", Deger::Yazi("/a/b.mkv".into()))]));
        let j: serde_json::Value = serde_json::from_str(&d.json()).unwrap();
        assert_eq!((j[0]["ad"].as_str(), j[0]["yuzde"].as_u64()), (Some("b.mkv"), Some(48)));
        d.guncelle(3, ":1.5", &oz(&[("suspended", Deger::Mantik(true))]));
        assert!(d.json().contains("\"askida\""));
        d.bitir(3, ":1.5", 0, "");
        assert!(d.json().contains("\"bitti\"") && d.json().contains("100"));
        assert!(!d.supur(), "biten iş hemen silinmemeli");
        assert!(d.gonderenler().is_empty());
    }

    #[test]
    fn iptal_ve_hata_ayrilir() {
        let mut d = Depo::default();
        d.guncelle(1, ":1.5", &oz(&[]));
        d.guncelle(2, ":1.5", &oz(&[]));
        d.bitir(1, ":1.5", 1, "");
        d.bitir(2, ":1.5", 111, "Disk dolu");
        assert!(d.json().contains("\"iptal\"") && d.json().contains("Disk dolu"));
    }

    #[test]
    fn kapanan_uygulamanin_isi_silinir() {
        let mut d = Depo::default();
        d.guncelle(1, ":1.5", &oz(&[]));
        d.guncelle(2, ":1.6", &oz(&[]));
        d.gonderen_gitti(":1.5");
        assert_eq!(d.gonderenler(), [":1.6"]);
    }

    #[test]
    fn ayni_kimlik_yeni_gonderenle_yeni_istir() {
        let mut d = Depo::default();
        d.guncelle(1, ":1.5", &oz(&[("percent", Deger::Sayi(90))]));
        d.guncelle(1, ":1.8", &oz(&[("percent", Deger::Sayi(2))]));
        let j: serde_json::Value = serde_json::from_str(&d.json()).unwrap();
        assert_eq!(j.as_array().unwrap().len(), 1);
        assert_eq!(j[0]["yuzde"], 2);
    }
}
