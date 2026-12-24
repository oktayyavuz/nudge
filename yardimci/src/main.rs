//! Nudge'ın başlatıcısı ve D-Bus yardımcısı.
//!
//! 1. Arayüzü (`qml6 main.qml`) açar ve onunla birlikte kapanır.
//! 2. Uygulamaların plasmashell'e bildirdiği dosya işlerini, araya girmeden izleyip arayüze iletir.
//! 3. Mikrofon, kamera ve ekran paylaşımının kimde olduğunu PipeWire'ın listesinden okur.
//! 4. İstenirse Plasma'nın kendi baloncuklarını susturur ve çıkarken eski haline getirir.
//! 5. Hızlı kontrol panelinin düğmelerini, ölçümlerini ve araçlarını çalıştırır (merkez.rs).
//! 6. Ayarlar penceresini ayrı bir süreçte açar.
//! 7. `nudge sayac 5` gibi komutları açık olan arayüze ulaştırır.

mod gizle;
mod isler;
mod kullanim;
mod merkez;

use isler::{Deger, Depo};
use ordered_stream::OrderedStreamExt;
use std::collections::HashMap;
use std::io::BufReader;
use std::os::unix::process::CommandExt;
use std::path::PathBuf;
use std::process::{Child, Command, ExitCode, Stdio};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Condvar, Mutex};
use std::time::Duration;
use zbus::fdo::DBusProxy;
use zbus::message::{Message, Type};
use zbus::object_server::{InterfaceRef, SignalEmitter};
use zbus::{Connection, MessageStream, OwnedVariant, Variant, block_on, connection};

const AD: &str = "io.github.oktayyavuz.nudge";
const YOL: &str = "/io/github/oktayyavuz/nudge";

const YARDIM: &str = "Nudge: ekranın tepesindeki canlı hap

  nudge                 başlat
  nudge sayac <dakika>  geri sayım başlat (1-180)
  nudge sayac-iptal     geri sayımı durdur
  nudge dongu [25 5]    çalışma ve mola döngüsü başlat (dakika)
  nudge kronometre      kronometreyi başlat
  nudge ac              hapı büyüt ve klavyeyle kullan
  nudge merkez          hızlı kontrolleri aç
  nudge menu            sayaç kurma ekranını aç
  nudge gecmis          kaçan bildirimler
  nudge not             hızlı not
  nudge goruntu [alan]  ekran görüntüsü al, rafa koy
  nudge renk            ekrandan renk seç, panoya kopyala
  nudge ayarlar         ayarları aç
  nudge kapat           kapat
  nudge --surum";

/// İzleyici iş parçacığı ile haber veren iş parçacığı arasındaki ortak alan.
type Ortak = Arc<(Mutex<Hal>, Condvar)>;

#[derive(Default)]
struct Hal {
    depo: Depo,
    degisti: bool,
    /// "Rahatsız etme" isteyen başka uygulamalar (bağlantı adı → istek sayısı).
    susturanlar: HashMap<String, i32>,
}

/// Mikrofon/kamera izleyicisi; arayüz istemedikçe çalışmaz.
#[derive(Default)]
struct Izleyici {
    acik: AtomicBool,
    cocuk: Mutex<Option<Child>>,
}

struct Hizmet {
    ortak: Ortak,
    kopru: bool,
    /// Bizim "Rahatsız etme" isteğimiz: bildirim hizmetinin o anki sahibi ve çerez.
    susturma: Option<(String, u32)>,
    gosterge_gizli: Arc<AtomicBool>,
    izleyici: Arc<Izleyici>,
    olcer: merkez::Olcer,
    kontrol: merkez::Kontrol,
    ayar_penceresi: Option<Child>,
}

const BILDIRIM: &str = "org.freedesktop.Notifications";
const BILDIRIM_YOLU: &str = "/org/freedesktop/Notifications";

#[zbus::interface(name = "io.github.oktayyavuz.nudge")]
impl Hizmet {
    /// Süren işler (JSON) ve durdurma köprüsünün varlığı.
    fn isler(&self) -> (String, bool) {
        (self.ortak.0.lock().unwrap().depo.json(), self.kopru)
    }
    async fn sayac(&self, dakika: i32, #[zbus(signal_emitter)] e: SignalEmitter<'_>) -> zbus::fdo::Result<()> {
        if !(0..=180).contains(&dakika) {
            return Err(zbus::fdo::Error::InvalidArgs("süre 1 ile 180 dakika arasında olmalı".into()));
        }
        Ok(Self::sayac_istendi(&e, dakika).await?)
    }
    /// Ayarlar penceresini açar. Zaten açıksa kapatıp yeniden açar, böylece öne gelir.
    fn ayarlar(&mut self) -> zbus::fdo::Result<()> {
        if let Some(mut c) = self.ayar_penceresi.take() {
            let _ = c.kill();
            let _ = c.wait();
        }
        let yol = arayuz_yolu().map(|p| p.with_file_name("ayarlar.qml")).ok_or(zbus::fdo::Error::Failed("arayüz dosyaları yok".into()))?;
        let mut c = Command::new("qml6");
        // qml6 pencereye kendi simgesini yüklüyor; bu arayüz kapalıyken Plasma simgeyi uygulama kimliğinden bulur
        c.arg(yol).env("QT_QPA_PLATFORM", "wayland").env("QT_WAYLAND_DISABLED_INTERFACES", "xdg_toplevel_icon_manager_v1");
        temiz_sinyaller(&mut c);
        self.ayar_penceresi = Some(c.spawn().map_err(|e| zbus::fdo::Error::Failed(e.to_string()))?);
        Ok(())
    }
    /// Ayarlar penceresinden: değişen ayarı açık olan hapa ulaştırır. deger: JSON
    async fn ayar_yaz(&self, ad: &str, deger: &str, #[zbus(signal_emitter)] e: SignalEmitter<'_>) -> zbus::fdo::Result<()> {
        Ok(Self::ayar_degisti(&e, ad, deger).await?)
    }
    /// İşlemci, bellek, sıcaklık, ağ hızı (JSON).
    fn olcum(&mut self) -> String {
        self.olcer.oku()
    }
    /// Wi-Fi, Bluetooth, uçak kipi, gece ışığı ve parlaklığın durumu (JSON); olmayan null.
    async fn kontrol(&mut self, #[zbus(connection)] hat: &Connection) -> String {
        self.kontrol.oku(hat).await
    }
    async fn kontrol_yaz(&mut self, ad: &str, deger: i32, #[zbus(connection)] hat: &Connection) -> zbus::fdo::Result<()> {
        self.kontrol.yaz(hat, ad, deger).await.map_err(|e| {
            eprintln!("nudge: {ad} değiştirilemedi: {e}");
            zbus::fdo::Error::Failed(e)
        })
    }
    /// Ekran görüntüsü alır; bitince `GoruntuAlindi` gelir.
    fn goruntu_al(&self, alan: bool, #[zbus(connection)] hat: &Connection) {
        let hat = hat.clone();
        std::thread::spawn(move || {
            let (yol, hata) = match merkez::ekran_al(alan) {
                Ok(y) => (y.unwrap_or_default(), String::new()),
                Err(e) => (String::new(), e),
            };
            if let Ok(e) = SignalEmitter::new(&hat, YOL) {
                let _ = block_on(Hizmet::goruntu_alindi(&e, &yol, &hata));
            }
        });
    }
    /// Ekrandan renk seçtirir; bitince `RenkSecildi` gelir (vazgeçilirse boş).
    fn renk_sec(&self, #[zbus(connection)] hat: &Connection) {
        let hat = hat.clone();
        std::thread::spawn(move || {
            let (renk, panoda) = block_on(merkez::renk_sec(&hat)).unwrap_or_default();
            if let Ok(e) = SignalEmitter::new(&hat, YOL) {
                let _ = block_on(Hizmet::renk_secildi(&e, &renk, panoda));
            }
        });
    }
    fn not_oku(&self) -> String {
        merkez::not_oku(&merkez::not_yolu())
    }
    fn not_yaz(&self, metin: &str) -> zbus::fdo::Result<()> {
        merkez::not_yaz(&merkez::not_yolu(), metin).map_err(|e| zbus::fdo::Error::Failed(e.to_string()))
    }
    /// Gece ışığı hiç kurulmamışsa KDE'nin kendi ayar sayfasını açar.
    fn gece_kur(&self) {
        let mut c = Command::new("systemsettings");
        c.arg("kcm_nightlight");
        temiz_sinyaller(&mut c);
        std::thread::spawn(move || c.status());
    }
    async fn klasorde_goster(&self, url: &str, #[zbus(connection)] hat: &Connection) -> zbus::fdo::Result<()> {
        merkez::klasorde_goster(hat, url).await.map_err(zbus::fdo::Error::Failed)
    }
    async fn dongu(&self, odak: i32, mola: i32, #[zbus(signal_emitter)] e: SignalEmitter<'_>) -> zbus::fdo::Result<()> {
        if !(1..=180).contains(&odak) || !(1..=60).contains(&mola) {
            return Err(zbus::fdo::Error::InvalidArgs("çalışma 1-180, mola 1-60 dakika olmalı".into()));
        }
        Ok(Self::dongu_istendi(&e, odak, mola).await?)
    }
    /// Klavyeyle kullanılmak üzere bir ekranı açar ya da bir aracı başlatır (bkz. YARDIM).
    async fn panel(&self, ad: &str, #[zbus(signal_emitter)] e: SignalEmitter<'_>) -> zbus::fdo::Result<()> {
        Ok(Self::panel_istendi(&e, ad).await?)
    }
    /// Plasma'nın bildirim ve gösterge baloncuklarını susturur ya da geri verir.
    /// Dönen: 0 bildirimler susturulmadı, 1 susturuldu, 2 kullanıcı Plasma'dan geri açmış.
    async fn baloncuklar(&mut self, bildirim: bool, gosterge: bool, #[zbus(connection)] hat: &Connection) -> i32 {
        self.gosterge_gizli.store(gosterge, Ordering::Relaxed);
        if gosterge { gizle::gizle() } else { gizle::geri_ver() }
        self.bildirim_sustur(bildirim, hat).await
    }
    /// Mikrofon, kamera ve ekran paylaşımı izlemesini açar ya da kapatır.
    fn kullanim(&self, ac: bool, #[zbus(connection)] hat: &Connection) {
        let i = self.izleyici.clone();
        if !ac {
            i.acik.store(false, Ordering::Relaxed);
            if let Some(c) = i.cocuk.lock().unwrap().as_mut() {
                let _ = c.kill();
            }
        } else if !i.acik.swap(true, Ordering::Relaxed) {
            let hat = hat.clone();
            std::thread::spawn(move || kullanim_izle(i, hat));
        }
    }
    /// Raftaki yollar hâlâ duruyor mu, klasör mü? Dosyaların içine bakılmaz.
    /// Giden: JSON yol listesi. Dönen: JSON [[var, klasör], ...].
    fn dosyalar(&self, yollar: &str) -> String {
        let y: Vec<String> = serde_json::from_str(yollar).unwrap_or_default();
        let l: Vec<_> = y.iter().map(|y| std::fs::metadata(y).map_or((false, false), |m| (true, m.is_dir()))).collect();
        serde_json::to_string(&l).unwrap_or_else(|_| "[]".into())
    }
    async fn is_durdur(&self, id: u32, #[zbus(signal_emitter)] e: SignalEmitter<'_>) -> zbus::fdo::Result<()> {
        Ok(Self::is_durdur_istendi(&e, id).await?)
    }
    /// Plasma'nın içindeki köprü eklentisi hazır olduğunu söyler.
    async fn kopru_hazir(&mut self, #[zbus(signal_emitter)] e: SignalEmitter<'_>) -> zbus::fdo::Result<()> {
        self.kopru = true;
        Ok(Self::kopru_degisti(&e, true).await?)
    }
    /// Süre dolunca kısa bir zil sesi.
    fn cal(&self) {
        std::thread::spawn(|| {
            let secenekler: [&[&str]; 3] = [
                &["canberra-gtk-play", "-i", "alarm-clock-elapsed"],
                &["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"],
                &["paplay", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"],
            ];
            secenekler.iter().any(|s| Command::new(s[0]).args(&s[1..]).status().is_ok_and(|d| d.success()));
        });
    }
    fn kapat(&self) {
        std::thread::spawn(|| {
            std::thread::sleep(Duration::from_millis(80));
            kapan(0);
        });
    }

    #[zbus(signal)]
    async fn isler_degisti(e: &SignalEmitter<'_>, isler: &str) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn sayac_istendi(e: &SignalEmitter<'_>, dakika: i32) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn ayar_degisti(e: &SignalEmitter<'_>, ad: &str, deger: &str) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn goruntu_alindi(e: &SignalEmitter<'_>, yol: &str, hata: &str) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn renk_secildi(e: &SignalEmitter<'_>, renk: &str, panoda: bool) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn dongu_istendi(e: &SignalEmitter<'_>, odak: i32, mola: i32) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn panel_istendi(e: &SignalEmitter<'_>, ad: &str) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn kullanim_degisti(e: &SignalEmitter<'_>, liste: &str) -> zbus::Result<()>;
    /// Plasma'nın göstergesi kapalıyken ona giden çağrı (JSON: [üye, değerler...]).
    #[zbus(signal)]
    async fn gosterge(e: &SignalEmitter<'_>, cagri: &str) -> zbus::Result<()>;
    /// Başka bir uygulama "Rahatsız etme" istedi ya da bıraktı.
    #[zbus(signal)]
    async fn sessiz_degisti(e: &SignalEmitter<'_>, sessiz: bool) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn is_durdur_istendi(e: &SignalEmitter<'_>, id: u32) -> zbus::Result<()>;
    #[zbus(signal)]
    async fn kopru_degisti(e: &SignalEmitter<'_>, var: bool) -> zbus::Result<()>;
}

impl Hizmet {
    async fn bildirim_sustur(&mut self, istenen: bool, hat: &Connection) -> i32 {
        let sahip = async {
            let v = DBusProxy::new(hat).await.ok()?;
            Some(v.get_name_owner(BILDIRIM.try_into().ok()?).await.ok()?.to_string())
        };
        let sahip = sahip.await;
        let bizim = self.susturma.take().filter(|(s, _)| Some(s) == sahip.as_ref());
        if !istenen {
            if let Some((_, cerez)) = bizim {
                let _ = hat.call_method(Some(BILDIRIM), BILDIRIM_YOLU, Some(BILDIRIM), "UnInhibit", &(cerez,)).await;
            }
            return 0;
        }
        let Some(sahip) = sahip else { return 0 };
        let sessiz = hat.call_method(Some(BILDIRIM), BILDIRIM_YOLU, Some("org.freedesktop.DBus.Properties"), "Get", &(BILDIRIM, "Inhibited")).await;
        let sessiz = sessiz.ok().and_then(|y| y.body().deserialize::<OwnedVariant>().ok()).is_some_and(|v| matches!(&*v, Variant::Bool(true)));
        if let Some(b) = bizim {
            if !sessiz {
                return 2;
            }
            self.susturma = Some(b);
            return 1;
        }
        // Zaten sessizse (kullanıcı ya da başka uygulama) istek ekleme; o bitince arayüz yeniden sorar.
        if sessiz {
            return 0;
        }
        self.ortak.0.lock().unwrap().susturanlar.clear();
        let govde = (AD, "Bildirimleri Nudge gösteriyor", HashMap::<&str, Variant>::new());
        match hat.call_method(Some(BILDIRIM), BILDIRIM_YOLU, Some(BILDIRIM), "Inhibit", &govde).await {
            Ok(y) => {
                self.susturma = y.body().deserialize::<u32>().ok().map(|c| (sahip, c));
                self.susturma.is_some() as i32
            }
            Err(e) => {
                eprintln!("nudge: Plasma bildirimleri susturulamadı: {e}");
                0
            }
        }
    }
}

/// Her çıkış yolu buradan geçer: Plasma'nın göstergesi eski haline döner.
fn kapan(kod: i32) -> ! {
    static BIR_KEZ: Mutex<()> = Mutex::new(());
    let _k = BIR_KEZ.lock();
    gizle::geri_ver();
    std::process::exit(kod)
}

fn kullanim_izle(i: Arc<Izleyici>, hat: Connection) {
    let duyur = |l: &[kullanim::Kullanan]| {
        let json = serde_json::to_string(l).unwrap_or_else(|_| "[]".into());
        if let Ok(e) = SignalEmitter::new(&hat, YOL) {
            let _ = block_on(Hizmet::kullanim_degisti(&e, &json));
        }
    };
    let mut bekleme = 5;
    while i.acik.load(Ordering::Relaxed) {
        let basladi = std::time::Instant::now();
        let mut c = Command::new("pw-dump");
        c.args(["--monitor", "--no-colors", "--indent", "0"]).stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null());
        birlikte_kapan(&mut c);
        let Ok(mut cocuk) = c.spawn() else {
            eprintln!("nudge: pw-dump yok, mikrofon ve kamera göstergesi çalışmayacak");
            i.acik.store(false, Ordering::Relaxed);
            return;
        };
        let cikti = BufReader::new(cocuk.stdout.take().unwrap());
        *i.cocuk.lock().unwrap() = Some(cocuk);
        let (mut durum, mut son) = (kullanim::Durum::default(), Vec::new());
        for parca in serde_json::Deserializer::from_reader(cikti).into_iter::<Vec<kullanim::Nesne>>() {
            let Ok(p) = parca else { break };
            durum.isle(p);
            let simdi = durum.kullananlar();
            if simdi != son {
                duyur(&simdi);
                son = simdi;
            }
        }
        if !son.is_empty() {
            duyur(&[]);
        }
        if let Some(mut c) = i.cocuk.lock().unwrap().take() {
            let _ = c.kill();
            let _ = c.wait();
        }
        // PipeWire yeniden başlıyor olabilir; hiç yoksa gittikçe seyrek dene.
        bekleme = if basladi.elapsed() > Duration::from_secs(10) { 5 } else { (bekleme * 2).min(300) };
        for _ in 0..bekleme * 2 {
            if i.acik.load(Ordering::Relaxed) {
                std::thread::sleep(Duration::from_millis(500));
            }
        }
    }
}

/// Yardımcı ölürse çocuk da kapansın; bizim için kapatılan sinyaller çocukta açık olsun.
fn birlikte_kapan(c: &mut Command) {
    unsafe {
        c.pre_exec(|| {
            libc::prctl(libc::PR_SET_PDEATHSIG, libc::SIGTERM);
            let mut s = std::mem::zeroed();
            libc::sigemptyset(&mut s);
            libc::sigprocmask(libc::SIG_SETMASK, &s, std::ptr::null_mut());
            Ok(())
        });
    }
}

/// Bizim için kapatılan sinyaller çocukta açık olsun (Nudge kapansa da çocuk sürer).
fn temiz_sinyaller(c: &mut Command) {
    unsafe {
        c.pre_exec(|| {
            let mut s = std::mem::zeroed();
            libc::sigemptyset(&mut s);
            libc::sigprocmask(libc::SIG_SETMASK, &s, std::ptr::null_mut());
            Ok(())
        });
    }
}

/// Oturum kapanırken ya da `kill` ile gelen sinyalde de düzgün kapan.
fn sinyalleri_bekle() {
    unsafe {
        let mut s = std::mem::zeroed();
        libc::sigemptyset(&mut s);
        for n in [libc::SIGTERM, libc::SIGINT, libc::SIGHUP] {
            libc::sigaddset(&mut s, n);
        }
        libc::pthread_sigmask(libc::SIG_BLOCK, &s, std::ptr::null_mut());
        std::thread::spawn(move || {
            let mut n = 0;
            libc::sigwait(&s, &mut n);
            kapan(0);
        });
    }
}

/// Göstergeye giden çağrının değerleri: sayı, yazı, mantık; iç içe olanlar atlanır.
fn gosterge_json(m: &Message) -> Option<String> {
    let b = m.header();
    let uye = b.member()?.as_str().to_string();
    if uye == "kbdLayoutChanged" && gizle::duzen_gostergesi_kapali() {
        return None;
    }
    let govde = m.body();
    let mut l = vec![serde_json::Value::from(uye)];
    if let Ok(y) = govde.deserialize::<zbus::Structure>() {
        l.extend(y.fields().iter().filter_map(|v| Some(match v {
            Variant::I32(n) => (*n).into(),
            Variant::Bool(b) => (*b).into(),
            Variant::Str(s) => s.as_str().into(),
            _ => return None,
        })));
    }
    serde_json::to_string(&l).ok()
}

fn cevir(v: &Variant<'_>) -> Option<Deger> {
    Some(match v {
        Variant::U8(n) => Deger::Sayi(*n as u64),
        Variant::U16(n) => Deger::Sayi(*n as u64),
        Variant::U32(n) => Deger::Sayi(*n as u64),
        Variant::U64(n) => Deger::Sayi(*n),
        Variant::I32(n) => Deger::Sayi((*n).max(0) as u64),
        Variant::I64(n) => Deger::Sayi((*n).max(0) as u64),
        Variant::Bool(b) => Deger::Mantik(*b),
        Variant::Str(s) => Deger::Yazi(s.to_string()),
        Variant::Variant(v) => return cevir(v),
        _ => return None,
    })
}

fn harita(h: HashMap<String, OwnedVariant>) -> HashMap<String, Deger> {
    h.into_iter().filter_map(|(k, v)| Some((k, cevir(&v)?))).collect()
}

/// İzlenen tek iletiyi depoya işler; bir şey değiştiyse `true`.
fn isle(depo: &mut Depo, m: &Message) -> Option<bool> {
    let b = m.header();
    let gonderen = b.sender().map(|s| s.to_string()).unwrap_or_default();
    let govde = m.body();
    if m.message_type() == Type::MethodReturn {
        let yol: zbus::ObjectPath = govde.deserialize().ok()?;
        depo.yanit(b.reply_serial()?.get(), b.destination()?.as_str(), yol.as_str());
        return Some(true);
    }
    let (arayuz, uye) = (b.interface()?.as_str(), b.member()?.as_str());
    let seri = m.primary_header().serial_num().get();
    if uye == "requestView" {
        if arayuz == "org.kde.JobViewServerV2" {
            let (u, y, h): (String, i32, HashMap<String, OwnedVariant>) = govde.deserialize().ok()?;
            depo.istek(seri, &gonderen, &u, y, harita(h));
        } else {
            let (u, _simge, y): (String, String, i32) = govde.deserialize().ok()?;
            depo.istek(seri, &gonderen, &u, y, HashMap::new());
        }
        return Some(false);
    }
    let id = isler::yoldan_kimlik(b.path()?.as_str())?;
    if arayuz == "org.kde.JobViewV3" {
        match uye {
            "update" => depo.guncelle(id, &gonderen, &harita(govde.deserialize().ok()?)),
            "terminate" => {
                let (kod, ileti, _h): (u32, String, HashMap<String, OwnedVariant>) = govde.deserialize().ok()?;
                depo.bitir(id, &gonderen, kod, &ileti);
            }
            _ => return Some(false),
        }
        return Some(true);
    }
    // Eski arayüz: her özellik ayrı çağrı.
    let tek = |k: &str, v: Deger| HashMap::from([(k.to_string(), v)]);
    let oz = match uye {
        "setPercent" => tek("percent", Deger::Sayi(govde.deserialize::<u32>().ok()? as u64)),
        "setSpeed" => tek("speed", Deger::Sayi(govde.deserialize().ok()?)),
        "setInfoMessage" => tek("title", Deger::Yazi(govde.deserialize().ok()?)),
        "setSuspended" => tek("suspended", Deger::Mantik(govde.deserialize().ok()?)),
        "setTotalAmount" | "setProcessedAmount" => {
            let (n, birim): (u64, String) = govde.deserialize().ok()?;
            let ad = match (uye, birim.as_str()) {
                ("setTotalAmount", "bytes") => "totalBytes",
                ("setTotalAmount", "files") => "totalFiles",
                (_, "bytes") => "processedBytes",
                (_, "files") => "processedFiles",
                _ => return Some(false),
            };
            tek(ad, Deger::Sayi(n))
        }
        "setDescriptionField" => {
            let (n, _ad, deger): (u32, String, String) = govde.deserialize().ok()?;
            if n != 0 {
                return Some(false);
            }
            tek("descriptionValue1", Deger::Yazi(deger))
        }
        "terminate" => {
            let ileti: String = govde.deserialize().ok()?;
            depo.bitir(id, &gonderen, if ileti.is_empty() { 0 } else { 2 }, &ileti);
            return Some(true);
        }
        _ => return Some(false),
    };
    depo.guncelle(id, &gonderen, &oz);
    Some(true)
}

/// "Rahatsız etme" isteyen başka uygulamaları sayar.
fn susturan_isle(l: &mut HashMap<String, i32>, m: &Message, kendi: &str) -> Option<()> {
    let b = m.header();
    if b.member()?.as_str() == "NameOwnerChanged" {
        let (ad, _, _): (String, String, String) = m.body().deserialize().ok()?;
        l.remove(&ad);
        return None;
    }
    let g = b.sender()?.to_string();
    if g == kendi {
        return None;
    }
    let n = l.entry(g.clone()).or_default();
    *n += if b.member()?.as_str() == "Inhibit" { 1 } else { -1 };
    if *n <= 0 {
        l.remove(&g);
    }
    None
}

/// Yalnız iş, gösterge ve "Rahatsız etme" çağrılarını süzen izleyici bağlantı. Boştayken hiç uyanmaz.
fn izle(ortak: Ortak, duyuran: Connection, gosterge_gizli: Arc<AtomicBool>) -> zbus::Result<()> {
    let hat = block_on(Connection::session())?;
    let kurallar = [
        "type='method_call',interface='org.kde.JobViewV3'",
        "type='method_call',interface='org.kde.JobViewV2'",
        "type='method_call',interface='org.kde.JobViewServerV2',member='requestView'",
        "type='method_call',interface='org.kde.JobViewServer',member='requestView'",
        "type='method_return',arg0path='/org/kde/notificationmanager/jobs/'",
        "type='method_call',interface='org.kde.osdService',path='/org/kde/osdService'",
        "type='method_call',interface='org.freedesktop.Notifications',member='Inhibit'",
        "type='method_call',interface='org.freedesktop.Notifications',member='UnInhibit'",
        "type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg2=''",
    ];
    let mut iletiler = MessageStream::from(&hat);
    block_on(hat.call_method(
        Some("org.freedesktop.DBus"),
        "/org/freedesktop/DBus",
        Some("org.freedesktop.DBus.Monitoring"),
        "BecomeMonitor",
        &(kurallar.as_slice(), 0u32),
    ))?;
    let sinyal = SignalEmitter::new(&duyuran, YOL)?;
    let kendi = duyuran.unique_name().map(|a| a.to_string()).unwrap_or_default();
    while let Some(m) = block_on(iletiler.next()) {
        let m = m?;
        let arayuz = m.header().interface().map(|a| a.to_string()).unwrap_or_default();
        if arayuz == "org.kde.osdService" {
            if gosterge_gizli.load(Ordering::Relaxed) && let Some(j) = gosterge_json(&m) {
                block_on(Hizmet::gosterge(&sinyal, &j))?;
            }
            continue;
        }
        if arayuz == BILDIRIM || arayuz == "org.freedesktop.DBus" {
            let mut h = ortak.0.lock().unwrap();
            let once = !h.susturanlar.is_empty();
            susturan_isle(&mut h.susturanlar, &m, &kendi);
            let simdi = !h.susturanlar.is_empty();
            drop(h);
            if once != simdi {
                block_on(Hizmet::sessiz_degisti(&sinyal, simdi))?;
            }
            continue;
        }
        let mut h = ortak.0.lock().unwrap();
        if isle(&mut h.depo, &m) == Some(true) {
            h.degisti = true;
            ortak.1.notify_one();
        }
    }
    Ok(())
}

/// Değişiklikleri saniyede en çok dört kez arayüze duyurur.
fn duyur(ortak: Ortak, hizmet: InterfaceRef<Hizmet>, hat: Connection) -> zbus::Result<()> {
    let veri_yolu = block_on(DBusProxy::new(&hat))?;
    let mut son_yoklama = std::time::Instant::now();
    loop {
        let json = {
            let mut h = ortak.0.lock().unwrap();
            loop {
                if h.depo.supur() {
                    h.degisti = true;
                }
                if h.degisti {
                    break;
                }
                // Hiç iş yoksa süresiz uyu; varsa biten/kapananı kaçırmamak için ara sıra bak.
                h = if h.depo.bos() {
                    ortak.1.wait(h).unwrap()
                } else {
                    ortak.1.wait_timeout(h, Duration::from_secs(1)).unwrap().0
                };
                if !h.depo.bos() && son_yoklama.elapsed() > Duration::from_secs(5) {
                    son_yoklama = std::time::Instant::now();
                    for g in h.depo.gonderenler() {
                        let var = g.as_str().try_into().map(|ad| block_on(veri_yolu.name_has_owner(ad)).unwrap_or(true));
                        if var == Ok(false) {
                            h.depo.gonderen_gitti(&g);
                            h.degisti = true;
                        }
                    }
                }
            }
            h.degisti = false;
            h.depo.json()
        };
        block_on(Hizmet::isler_degisti(hizmet.signal_emitter(), &json))?;
        std::thread::sleep(Duration::from_millis(250));
    }
}

/// main.qml: önce NUDGE_ARAYUZ, sonra kurulu yer, en son proje klasörü.
fn arayuz_yolu() -> Option<PathBuf> {
    let veri = std::env::var_os("XDG_DATA_HOME").map(PathBuf::from).filter(|p| p.is_absolute());
    let ev = std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".local/share"));
    let kendi = std::env::current_exe().ok();
    [
        std::env::var_os("NUDGE_ARAYUZ").map(PathBuf::from),
        veri.or(ev).map(|p| p.join("nudge/arayuz")),
        kendi.and_then(|p| Some(p.ancestors().nth(4)?.join("arayuz"))),
    ]
    .into_iter()
    .flatten()
    .map(|p| p.join("main.qml"))
    .find(|p| p.is_file())
}

fn komut<T: serde::Serialize + zbus::Type>(uye: &str, govde: T) -> Result<(), String> {
    let hat = block_on(Connection::session()).map_err(|e| format!("D-Bus'a bağlanılamadı: {e}"))?;
    block_on(hat.call_method(Some(AD), YOL, Some(AD), uye, &govde)).map(|_| ()).map_err(|e| {
        if e.to_string().contains("ServiceUnknown") { "Nudge açık değil. Önce `nudge` ile başlat.".into() } else { e.to_string() }
    })
}

fn baslat() -> Result<u8, String> {
    let qml = arayuz_yolu().ok_or("Arayüz dosyaları bulunamadı. kur.sh ile yeniden kur.")?;
    let ortak: Ortak = Default::default();
    let gosterge_gizli = Arc::new(AtomicBool::new(false));
    let hizmet =
        Hizmet {
            ortak: ortak.clone(),
            kopru: false,
            susturma: None,
            gosterge_gizli: gosterge_gizli.clone(),
            izleyici: Default::default(),
            olcer: Default::default(),
            kontrol: Default::default(),
            ayar_penceresi: None,
        };
    sinyalleri_bekle();
    let kurulan = block_on(
        connection::Builder::session()
            .serve_at(YOL, hizmet)
            .name(AD)
            .allow_name_replacements(false)
            .replace_existing_names(false)
            .build(),
    );
    let hat = match kurulan {
        Ok(h) => h,
        Err(zbus::Error::NameTaken) => {
            println!("Nudge zaten açık.");
            return Ok(0);
        }
        Err(e) => return Err(format!("D-Bus'a bağlanılamadı: {e}")),
    };
    let ref_ = block_on(hat.object_server().interface::<_, Hizmet>(YOL)).map_err(|e| e.to_string())?;
    // Önceki açılış yarıda kesildiyse Plasma'nın göstergesini önce eski haline getir.
    gizle::geri_ver();
    let (izlenen, izleme_hatti) = (ortak.clone(), hat.clone());
    std::thread::spawn(move || {
        if let Err(e) = izle(izlenen, izleme_hatti, gosterge_gizli) {
            eprintln!("nudge: dosya işleri izlenemiyor: {e}");
        }
    });
    let duyuru_hatti = hat.clone();
    std::thread::spawn(move || duyur(ortak, ref_, duyuru_hatti));

    let mut c = Command::new("qml6");
    c.arg(&qml).env("QT_QPA_PLATFORM", "wayland");
    // Bu kadar küçük bir yüzeyi işlemciyle çizmek daha ucuz: belleği dörtte bire indiriyor ve
    // dizüstünde ekran kartını uyandırmıyor. İsteyen QT_QUICK_BACKEND ile değiştirebilir.
    if std::env::var_os("QT_QUICK_BACKEND").is_none() {
        c.env("QT_QUICK_BACKEND", "software");
    }
    birlikte_kapan(&mut c);
    let bitis = c.status().map_err(|e| format!("qml6 çalıştırılamadı: {e}"))?;
    kapan(bitis.code().unwrap_or(1))
}

fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let sonuc = match args.first().map(String::as_str) {
        None => baslat(),
        Some("sayac") => match args.get(1).and_then(|s| s.parse::<i32>().ok()).filter(|n| (1..=180).contains(n)) {
            Some(n) => komut("Sayac", (n,)).map(|_| 0),
            None => Err("Süreyi dakika olarak ver, ör. `nudge sayac 12` (1-180).".into()),
        },
        Some("sayac-iptal") => komut("Sayac", (0,)).map(|_| 0),
        Some("dongu") => {
            let n = |i: usize, v: i32| args.get(i).map_or(Some(v), |s| s.parse().ok());
            match (n(1, 25), n(2, 5)) {
                (Some(o), Some(m)) if (1..=180).contains(&o) && (1..=60).contains(&m) => komut("Dongu", (o, m)).map(|_| 0),
                _ => Err("Çalışma ve mola süresini dakika olarak ver, ör. `nudge dongu 25 5`.".into()),
            }
        }
        Some(p @ ("ac" | "merkez" | "menu" | "gecmis" | "not" | "kronometre" | "renk")) => komut("Panel", (p,)).map(|_| 0),
        Some("goruntu") => komut("Panel", (if args.get(1).is_some_and(|a| a == "alan") { "goruntu-alan" } else { "goruntu-tam" },)).map(|_| 0),
        Some("ayarlar") => komut("Ayarlar", ()).map(|_| 0),
        Some("kapat") => komut("Kapat", ()).map(|_| 0),
        // kaldir.sh kullanır; Nudge çökmüşse Plasma'nın göstergesini elle de geri verir.
        Some("baloncuklari-geri-ver") => {
            gizle::geri_ver();
            Ok(0)
        }
        Some("--surum" | "--version") => {
            println!("nudge {}", env!("CARGO_PKG_VERSION"));
            Ok(0)
        }
        Some("--yardim" | "--help" | "-h") => {
            println!("{YARDIM}");
            Ok(0)
        }
        Some(x) => Err(format!("Bilinmeyen komut: {x}\n\n{YARDIM}")),
    };
    match sonuc {
        Ok(k) => ExitCode::from(k),
        Err(e) => {
            eprintln!("nudge: {e}");
            ExitCode::FAILURE
        }
    }
}
