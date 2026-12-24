//! Mikrofonu, kamerayı ya da ekranı kullanan uygulamalar.
//!
//! `pw-dump --monitor` yalnız PipeWire'ın nesne listesini (ad, durum, bağlantı) yazar; ses ya da görüntü almaz.

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value};
use std::collections::{BTreeSet, HashMap};

#[derive(Deserialize)]
pub struct Nesne {
    id: u32,
    #[serde(rename = "type", default)]
    tur: String,
    #[serde(default)]
    info: Option<Bilgi>,
}
#[derive(Deserialize, Default)]
struct Bilgi {
    #[serde(default)]
    state: Option<String>,
    #[serde(default)]
    props: Option<Map<String, Value>>,
    #[serde(rename = "output-node-id", default)]
    kaynak: Option<u32>,
    #[serde(rename = "input-node-id", default)]
    hedef: Option<u32>,
}

#[derive(Default, Clone)]
struct Dugum {
    calisiyor: bool,
    sinif: String,
    oz: HashMap<String, String>,
}

#[derive(Serialize, PartialEq, Eq, PartialOrd, Ord, Clone, Debug)]
pub struct Kullanan {
    pub tur: &'static str, // mikrofon, kamera, ekran
    pub ad: String,
}

#[derive(Default)]
pub struct Durum {
    dugumler: HashMap<u32, Dugum>,
    istemciler: HashMap<u32, HashMap<String, String>>,
    baglar: HashMap<u32, (u32, u32)>,
}

const TUTULAN: [&str; 11] = [
    "application.name", "application.process.binary", "application.id", "pipewire.access.portal.app_id", "client.id", "node.name",
    "media.name", "media.role", "device.api", "stream.monitor", "stream.capture.sink",
];

fn ozler(p: &Map<String, Value>) -> HashMap<String, String> {
    TUTULAN
        .iter()
        .filter_map(|k| {
            let v = p.get(*k)?;
            Some((k.to_string(), v.as_str().map_or_else(|| v.to_string(), String::from)))
        })
        .collect()
}

impl Durum {
    pub fn isle(&mut self, nesneler: Vec<Nesne>) {
        for n in nesneler {
            let Some(b) = n.info else {
                self.dugumler.remove(&n.id);
                self.istemciler.remove(&n.id);
                self.baglar.remove(&n.id);
                continue;
            };
            match n.tur.rsplit(':').next().unwrap_or("") {
                "Node" => {
                    let d = self.dugumler.entry(n.id).or_default();
                    if let Some(s) = b.state {
                        d.calisiyor = s == "running";
                    }
                    if let Some(p) = &b.props {
                        d.sinif = p.get("media.class").and_then(Value::as_str).unwrap_or("").into();
                        d.oz = ozler(p);
                    }
                }
                "Client" => {
                    if let Some(p) = &b.props {
                        self.istemciler.insert(n.id, ozler(p));
                    }
                }
                "Link" => {
                    if let (Some(a), Some(z)) = (b.kaynak, b.hedef) {
                        self.baglar.insert(n.id, (a, z));
                    }
                }
                _ => {}
            }
        }
    }

    fn uygulama(&self, d: &Dugum) -> (String, String) {
        let istemci = d.oz.get("client.id").and_then(|i| self.istemciler.get(&i.parse().ok()?));
        let al = |k: &str| d.oz.get(k).or_else(|| istemci?.get(k)).cloned().unwrap_or_default();
        let ikili = al("application.process.binary");
        let ad = al("application.name");
        let portal = al("pipewire.access.portal.app_id");
        (uygulama_adi(&ad, &ikili, &portal, &al("node.name")), if ikili.is_empty() { ad } else { ikili })
    }

    pub fn kullananlar(&self) -> Vec<Kullanan> {
        let mut l = BTreeSet::new();
        for (kaynak, hedef) in self.baglar.values() {
            let (Some(k), Some(h)) = (self.dugumler.get(kaynak), self.dugumler.get(hedef)) else { continue };
            let evet = |d: &Dugum, a: &str| d.oz.get(a).is_some_and(|v| v == "true" || v == "1");
            if !h.calisiyor || !h.sinif.starts_with("Stream/Input/") || evet(h, "stream.monitor") {
                continue;
            }
            let tur = if h.sinif.ends_with("/Audio") {
                // Hoparlörden çıkan sesi alan (ör. ses göstergesi) mikrofon kullanmıyordur.
                if !k.sinif.starts_with("Audio/Source") && k.sinif != "Audio/Duplex" || evet(h, "stream.capture.sink") {
                    continue;
                }
                "mikrofon"
            } else if k.oz.get("media.role").is_some_and(|r| r == "Camera") || k.oz.get("device.api").is_some_and(|a| a == "v4l2" || a == "libcamera") {
                "kamera"
            } else if k.oz.values().any(|v| v.starts_with("kwin")) {
                "ekran"
            } else {
                continue;
            };
            let (ad, ikili) = self.uygulama(h);
            // Görev çubuğu önizlemeleri de ekran akışıdır, paylaşım değildir.
            if tur == "ekran" && ["plasmashell", "kwin_wayland", "krunner"].contains(&ikili.as_str()) {
                continue;
            }
            l.insert(Kullanan { tur, ad });
        }
        l.into_iter().collect()
    }
}

/// Kullanıcının tanıyacağı ad. Discord gibi programlar kendini "WEBRTC VoiceEngine" diye tanıtıyor.
fn uygulama_adi(ad: &str, ikili: &str, portal: &str, dugum: &str) -> String {
    let genel = |a: &str| {
        let k = a.to_lowercase();
        a.is_empty() || ["webrtc", "chromium", "electron", "alsa plug-in", "pipewire", "libcanberra", "gstreamer"].iter().any(|g| k.starts_with(g))
    };
    let temiz = |s: &str| {
        let s = s.rsplit('/').next().unwrap_or(s).trim_end_matches(".exe").trim_end_matches("-bin");
        let mut h = s.chars();
        h.next().map_or(String::new(), |c| c.to_uppercase().collect::<String>() + h.as_str())
    };
    if !genel(ad) {
        temiz(ad)
    } else if !portal.is_empty() {
        temiz(portal.rsplit('.').next().unwrap_or(portal))
    } else if !ikili.is_empty() {
        temiz(ikili)
    } else if !ad.is_empty() {
        ad.into()
    } else if !dugum.is_empty() {
        temiz(dugum)
    } else {
        "Bir uygulama".into()
    }
}

#[cfg(test)]
mod testler {
    use super::*;

    fn kur(j: &str) -> Durum {
        let mut d = Durum::default();
        d.isle(serde_json::from_str(j).unwrap());
        d
    }
    fn dugum(id: u32, durum: &str, ozler: &str) -> String {
        format!(r#"{{"id":{id},"type":"PipeWire:Interface:Node","info":{{"state":"{durum}","props":{{{ozler}}}}}}}"#)
    }
    fn bag(id: u32, a: u32, z: u32) -> String {
        format!(r#"{{"id":{id},"type":"PipeWire:Interface:Link","info":{{"output-node-id":{a},"input-node-id":{z}}}}}"#)
    }
    const MIK: &str = r#""media.class":"Audio/Source","node.name":"alsa_input""#;

    #[test]
    fn mikrofon_acilir_kapanir() {
        let istemci = r#"{"id":7,"type":"PipeWire:Interface:Client","info":{"props":{"application.process.binary":"Discord","application.name":"WEBRTC VoiceEngine"}}}"#;
        let mut d = kur(&format!("[{},{},{istemci},{}]", dugum(1, "running", MIK),
            dugum(2, "running", r#""media.class":"Stream/Input/Audio","client.id":7,"application.name":"WEBRTC VoiceEngine""#), bag(3, 1, 2)));
        assert_eq!(d.kullananlar(), [Kullanan { tur: "mikrofon", ad: "Discord".into() }]);
        d.isle(serde_json::from_str(r#"[{"id":2,"type":"PipeWire:Interface:Node","info":{"state":"idle"}}]"#).unwrap());
        assert!(d.kullananlar().is_empty(), "duran akış kullanmıyor sayılır");
        d.isle(serde_json::from_str(r#"[{"id":2,"type":"PipeWire:Interface:Node","info":{"state":"running"}}]"#).unwrap());
        assert_eq!(d.kullananlar().len(), 1);
        d.isle(serde_json::from_str(r#"[{"id":2,"info":null}]"#).unwrap());
        assert!(d.kullananlar().is_empty());
    }
    #[test]
    fn hoparlor_dinleyen_ve_ses_gostergesi_sayilmaz() {
        let akis = r#""media.class":"Stream/Input/Audio","application.name":"Cava""#;
        let d = kur(&format!("[{},{},{}]", dugum(1, "running", r#""media.class":"Audio/Sink""#), dugum(2, "running", akis), bag(3, 1, 2)));
        assert!(d.kullananlar().is_empty());
        let d = kur(&format!("[{},{},{}]", dugum(1, "running", MIK),
            dugum(2, "running", r#""media.class":"Stream/Input/Audio","application.name":"Pavucontrol","stream.monitor":true"#), bag(3, 1, 2)));
        assert!(d.kullananlar().is_empty());
    }
    #[test]
    fn kamera_ve_ekran_ayrilir_onizleme_sayilmaz() {
        let alan = |id, ad: &str| dugum(id, "running", &format!(r#""media.class":"Stream/Input/Video","application.name":"{ad}""#));
        let d = kur(&format!("[{},{},{},{},{},{},{},{}]",
            dugum(1, "running", r#""media.class":"Video/Source","media.role":"Camera","device.api":"v4l2""#),
            dugum(2, "running", r#""media.class":"Stream/Output/Video","node.name":"kwin_wayland""#),
            alan(3, "Firefox"), alan(4, "obs"), alan(5, "plasmashell"), bag(6, 1, 3), bag(7, 2, 4), bag(8, 2, 5)));
        assert_eq!(d.kullananlar(), [Kullanan { tur: "ekran", ad: "Obs".into() }, Kullanan { tur: "kamera", ad: "Firefox".into() }]);
    }
    #[test]
    fn taninir_ad() {
        assert_eq!(uygulama_adi("Firefox", "firefox-bin", "", ""), "Firefox");
        assert_eq!(uygulama_adi("Chromium input", "brave", "", ""), "Brave");
        assert_eq!(uygulama_adi("", "", "org.gnome.Snapshot", ""), "Snapshot");
        assert_eq!(uygulama_adi("", "", "", ""), "Bir uygulama");
    }
}
