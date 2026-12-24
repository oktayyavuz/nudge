# Nudge

[English](README.md)

KDE Plasma 6 (Wayland) için ekranın en üstünde, panelin önünde duran küçük, canlı bir hap. Boşken seçtiğin
bilgiyi gösterir; şarkı, dosya işi, sayaç ya da bildirim gelince büyür. Tıklayınca hızlı ayarlar açılır.

![Hızlı ayarlar](ekran/1-panel.png)
![Çalan şarkı](ekran/2-sarki.png)
![Kaçan bildirimler](ekran/3-bildirimler.png)
![Biten dosya işi](ekran/4-dosya-isi.png)
![Ayarlar](ekran/5-ayarlar.png)

## Neler yapar

- **Boştayken:** işlemci, bellek ve sıcaklık; ağ hızı; pil; saat ya da hiçbir şey. Ayardan ya da hapın üstünde tekerleği çevirerek seçilir.
- **Hızlı ayarlar (tıkla):** ses, ses çıkışı ve parlaklık; Wi-Fi, Bluetooth, rahatsız etme, gece ışığı, uçak kipi; çalan şarkı; pil. Bilgisayarda olmayan donanımın düğmesi görünmez.
- **Araçlar:** alan ya da tam ekran görüntüsü (dosya rafa düşer), renk seçici (kod panoya kopyalanır), tek sayfalık hızlı not, sayaç ve kronometre.
- **Şarkı:** değişince kapağı ve adı gösterir. Üzerine gelince sarma, karıştırma, tekrar, ses; birden çok oynatıcı varsa adına tıklayınca sıradakine geçer.
- **Dosya işleri:** Dolphin, Ark gibi KDE uygulamalarının kopyalama, indirme ve arşiv işleri: yüzde, kalan süre, durdur. Bitince **Aç** ve **Klasörü göster**.
- **Bildirim:** simge, başlık, metin, eylem düğmeleri. Üzerindeyken kapanmaz. Kaçırdıkların listede durur; tek tek ya da topluca temizlenir. Liste yalnız bellektedir, Nudge kapanınca unutulur.
- **Çalışma döngüsü:** 25 / 5 ya da 50 / 10 dakika, 4 tur. Sırası gelince kendisi geçer.
- **Dosya rafı:** dosyayı hapın üstüne bırak, sonra oradan başka pencereye sürükle. Dosyalara dokunmaz, yalnız yollarını bellekte tutar.
- **Mikrofon, kamera, ekran:** biri kullanıma girince hangi uygulama olduğunu söyler. PipeWire'ın nesne listesini okur, ses ya da görüntü almaz.
- İki iş birden varsa ikincisi yanda küçük baloncuk olur; tıklarsan öne geçer.
- Tam ekran uygulamada gizlenir, "Masaüstünü göster"de (Meta+D) görünür kalır. Hapın dışındaki her yer alttaki pencereye ya da panele tıklanır.

## Kurulum

Güncel Arch ya da CachyOS'ta derlenmiş paketle:

```sh
curl -L https://github.com/oktayyavuz/nudge/releases/latest/download/nudge-x86_64.tar.gz | tar xz
./nudge/kur.sh
```

Kaynaktan kurmak için Rust (`cargo`) da gerekir. İkisi de Plasma 6 ister, yönetici yetkisi istemez.

```sh
./kur.sh              # kur
./kur.sh --otomatik   # kur ve oturum açılınca başlat
```

Sonra menüden **Nudge**'ı ya da `~/.local/bin/nudge` komutunu aç.

Kurulum, Plasma'ya **Nudge köprüsü** adlı görünmez bir eklenti de koyar. Bir dosya işini yalnız plasmashell
durdurabildiği için "durdur" düğmesi buna bağlıdır; oturumu bir kez kapatıp açınca etkinleşir.
İstemezsen `./kur.sh --koprusuz` de; düğme görünmez, gerisi çalışır.

Güncellemek için aynı komutu yeniden çalıştır; ayarların ve notun kalır, açık olan Nudge kendiliğinden yeni sürüme geçer.

## Kullanım ve ayarlar

Sağ tık (ya da paneldeki dişli) ayarları açar: konum, boş hal, nelerin görüneceği, panelin bölümleri, sayaç sesi, hareketi azaltma.
Hapı basılı tutup yana sürükleyerek taşıyabilirsin. Üstteki panelin önünde değil altında dursun istersen: Ayarlar > Konum.
Ayarlar `~/.config/nudgerc`, hızlı not `~/.local/share/nudge/not.txt` dosyasındadır.

```sh
nudge merkez         # hızlı ayarlar
nudge gecmis         # kaçan bildirimler
nudge not            # hızlı not
nudge goruntu alan   # alan görüntüsü ("nudge goruntu": tam ekran)
nudge renk           # ekrandan renk al
nudge kronometre
nudge sayac 12       # 12 dakikalık sayaç
nudge sayac-iptal
nudge dongu 25 5     # çalışma ve mola döngüsü
nudge menu           # sayaç kurma ekranı
nudge ac             # haptakini büyüt, klavyeyle kullan
nudge ayarlar
nudge kapat
```

Bu komutları Sistem Ayarları > Kısayollar'dan bir tuşa bağlayabilirsin. Böyle açılınca klavye Nudge'a geçer: ok tuşları ya da Tab ile
dolaş, Enter ile seç, `+` / `-` ile değeri değiştir, Esc ile kapat. Kapanınca klavye önceki pencereye döner.

### Plasma'nın baloncuklarını gizle

Bildirimler ve ses göstergesi normalde hem Plasma'da hem hapta görünür. Bu seçenek (başta kapalı) Plasma'dakileri susturur:

- **Bildirimler:** Nudge açıkken Plasma "Rahatsız etme"ye alınır; bildirimler hapta görünür, geçmişe de düşer. Ayar dosyası değişmez,
  istek Nudge'ın bağlantısına bağlıdır; Nudge kapanınca ya da çökünce kendiliğinden kalkar. Plasma o zaman
  "şu kadar bildirim alındı" diye bir özet gösterebilir.
- **Acil bildirimler** Plasma'da da görünmeye devam eder. Plasma'da acil bildirimleri "Rahatsız etme"de kapattıysan
  kaybolmasınlar diye bildirimlere hiç dokunulmaz, yalnız ses göstergesi gizlenir.
- **Ses, parlaklık ve benzeri göstergeler:** `~/.config/plasmarc` içinde `[OSD] Enabled=false` yazılır. Eski değer
  `~/.local/state/nudge/plasma-gostergesi` dosyasında saklanır; seçenek kapanınca, Nudge kapanınca, çökmüşse sonraki açılışta
  ve `kaldir.sh`'de geri konur. Elle geri almak için: `nudge baloncuklari-geri-ver`. Bu gösterge tam ekranda da hapta kısaca görünür.
- Bildirim menüsünden "Rahatsız etme"yi kapatırsan Nudge buna uyar ve seçeneği kapatır. Gerçekten susmasını istiyorsan bir kez daha aç.

## Kaldırma

```sh
./kaldir.sh             # --ayarlar eklersen ayar dosyasını da siler
```

Hızlı notun silinmez; yeri sonda yazılır.

## Bilinen sınırlar

- Takvimdeki sıradaki etkinlik gösterilmez: Plasma bunu yalnız KDE PIM kuruluysa yerelden verir.
- Gece ışığı hiç kurulmamışsa düğme Sistem Ayarları'nın ilgili sayfasını açar.
- Parlaklık yalnız Plasma'nın ayarlayabildiği ekranlarda çıkar.
- Ekran görüntüsü için Spectacle gerekir; sonuç `Resimler/Ekran Görüntüleri` klasörüne kaydedilir.
- KWin "Masaüstünü göster"de yalnız panel türündeki pencereleri açık bıraktığı için hap kendini panel olarak tanıtır; ekranda yer ayırmaz.
- Plasma'nın baloncukları gizliyken ses simgesinin üstünde tekerleği çevirmek (kısayol tuşları değil) plasmashell'in kendi içinde kalabilir; o zaman gösterge ne Plasma'da ne hapta çıkar (denenmedi).
- Kamerayı PipeWire yerine doğrudan `/dev/video*` üzerinden açan programlar görünmez.
- Raf yalnız yerel dosyaları alır; ağ adresi ya da metin bırakılamaz.
- Tarayıcı indirmeleri ancak Plasma tarayıcı tümleştirmesi kuruluysa görünür; ilerlemesini Plasma'ya bildirmeyen program görünmez.
- Ekolayzer süstür, sesi dinlemez.
- Kesirli ekran ölçeğinde (1,25 gibi) köşelerin pürüzsüz çizilmesi için Qt 6.11 ya da yenisi gerekir.
- KDE'nin özel QML modüllerini kullanır; büyük bir Plasma güncellemesi uyarlama gerektirebilir.

## Geliştirme

`arayuz/` QML arayüzü, `yardimci/` Rust başlatıcı ve D-Bus dinleyicisi, `kopru/` Plasma eklentisi.
Testler: `testler/calistir.sh`. Meta+D ve tam ekran davranışı, görünmez ayrı bir KWin oturumunda: `testler/gorunurluk.sh <derlenmiş nudge>`

Lisans: GPL-3.0-or-later. Onest yazı tipi SIL OFL 1.1 (`arayuz/yazi/OFL-Onest.txt`), simgeler Phosphor Icons, MIT (`arayuz/SIMGELER-LISANS.txt`).
