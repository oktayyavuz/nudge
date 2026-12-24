# Nudge

[Türkçe](README.tr.md)

A small, live pill for KDE Plasma 6 (Wayland) that sits at the very top of the screen, in front of the panel. When idle it shows
the information you choose; it grows when a song, a file job, a timer or a notification comes along. Click it for quick settings.

![Quick settings](ekran/1-panel.png)
![Now playing](ekran/2-sarki.png)
![Missed notifications](ekran/3-bildirimler.png)
![Finished file job](ekran/4-dosya-isi.png)
![Settings](ekran/5-ayarlar.png)

The interface is in Turkish.

## What it does

- **Idle:** CPU, memory and temperature; network speed; battery; the clock, or nothing. Choose it in the settings or by scrolling over the pill.
- **Quick settings (click):** volume, audio output and brightness; Wi-Fi, Bluetooth, do not disturb, night light, airplane mode; the current song; battery. Buttons for hardware you do not have are hidden.
- **Tools:** area or full-screen screenshot (the file lands on the shelf), colour picker (the code is copied), a single-page quick note, timer and stopwatch.
- **Music:** shows the cover and title when the song changes. Hover for seeking, shuffle, repeat and volume; with several players, click the name to switch to the next one.
- **File jobs:** copy, download and archive jobs from KDE apps such as Dolphin and Ark: percentage, time left, stop. When done: **Aç** (open) and **Klasörü göster** (show folder).
- **Notifications:** icon, title, text, action buttons. They do not close while you hover. Missed ones stay in a list, cleared one by one or all at once. The list is only in memory and is forgotten when Nudge closes.
- **Work cycle:** 25 / 5 or 50 / 10 minutes, 4 rounds. It moves on by itself.
- **File shelf:** drop a file on the pill, then drag it from there into another window. It does not touch the files, it only keeps their paths in memory.
- **Microphone, camera, screen:** when one of them is in use, it tells you which app is using it. It reads PipeWire's object list and captures no audio or video.
- When two things are going on, the second becomes a small bubble on the side; click it to bring it forward.
- It hides under full-screen apps and stays visible with "Show Desktop" (Meta+D). Everywhere outside the pill, clicks go to the window or panel underneath.

## Installation

With the prebuilt package, on an up-to-date Arch or CachyOS:

```sh
curl -L https://github.com/oktayyavuz/nudge/releases/latest/download/nudge-x86_64.tar.gz | tar xz
./nudge/kur.sh
```

Building from source also needs Rust (`cargo`). Both need Plasma 6 and neither needs administrator rights.

```sh
./kur.sh              # install
./kur.sh --otomatik   # install and start at login
```

Then open **Nudge** from the menu or run `~/.local/bin/nudge`.

The installer also adds an invisible Plasma add-on called **Nudge köprüsü** (Nudge bridge). Only plasmashell can stop a file job,
so the stop button depends on it; it becomes active after you log out and back in once.
If you do not want it, use `./kur.sh --koprusuz`: the button is hidden and everything else works.

To update, run the same command again; your settings and note are kept, and a running Nudge switches to the new version by itself.

## Usage and settings

Right-click (or the gear in the panel) opens the settings: position, idle display, what is shown, panel sections, timer sound, reduced motion.
Hold the pill and drag it sideways to move it. If you want it behind the top panel instead of in front: Ayarlar > Konum (Settings > Position).
Settings are in `~/.config/nudgerc`, the quick note in `~/.local/share/nudge/not.txt`.

```sh
nudge merkez         # quick settings
nudge gecmis         # missed notifications
nudge not            # quick note
nudge goruntu alan   # area screenshot ("nudge goruntu": full screen)
nudge renk           # pick a colour from the screen
nudge kronometre     # stopwatch
nudge sayac 12       # 12-minute timer
nudge sayac-iptal    # cancel the timer
nudge dongu 25 5     # work and break cycle
nudge menu           # timer setup
nudge ac             # expand the current item and use it with the keyboard
nudge ayarlar        # settings
nudge kapat          # quit
```

You can bind these to keys in System Settings > Shortcuts. Opened this way, Nudge takes the keyboard: move with the arrow keys or Tab,
choose with Enter, change values with `+` / `-`, close with Esc. When it closes, the keyboard returns to the previous window.

### Hiding Plasma's popups

Notifications and the volume indicator normally appear both in Plasma and in the pill. This option (off by default) silences the Plasma ones:

- **Notifications:** while Nudge is running, Plasma is put into "Do Not Disturb"; notifications appear in the pill and still go into the history. No settings file
  is changed. The request is tied to Nudge's connection, so it ends by itself when Nudge closes or crashes. Plasma may then show
  a summary of how many notifications it received.
- **Critical notifications** still appear in Plasma. If you turned critical notifications off in Plasma's "Do Not Disturb",
  notifications are left alone so that none get lost, and only the volume indicator is hidden.
- **Volume, brightness and similar indicators:** `[OSD] Enabled=false` is written to `~/.config/plasmarc`. The old value is kept in
  `~/.local/state/nudge/plasma-gostergesi` and restored when you turn the option off, when Nudge closes, at the next start after a crash,
  and by `kaldir.sh`. To restore it by hand: `nudge baloncuklari-geri-ver`. This indicator also shows briefly in the pill in full screen.
- If you turn "Do Not Disturb" off from the notification menu, Nudge follows and turns the option off. If you really want silence, turn it on once more.

## Uninstalling

```sh
./kaldir.sh             # add --ayarlar to delete the settings file too
```

Your quick note is not deleted; its location is printed at the end.

## Known limits

- The next calendar event is not shown: Plasma only provides it locally when KDE PIM is installed.
- If night light was never set up, the button opens the relevant System Settings page.
- Brightness appears only for screens Plasma can control.
- Screenshots need Spectacle and are saved to the `Resimler/Ekran Görüntüleri` folder.
- In "Show Desktop", KWin keeps only panel-type windows visible, so the pill presents itself as a panel; it reserves no screen space.
- With Plasma's popups hidden, scrolling over the volume icon (not the shortcut keys) may stay inside plasmashell; in that case the indicator appears neither in Plasma nor in the pill (untested).
- Programs that open the camera directly through `/dev/video*` instead of PipeWire are not seen.
- The shelf accepts local files only, not web addresses or text.
- Browser downloads appear only with Plasma's browser integration installed; programs that do not report progress to Plasma are not shown.
- The equaliser is decoration and does not listen to the sound.
- With fractional scaling (such as 1.25), smooth corners need Qt 6.11 or newer.
- It uses KDE's private QML modules, so a major Plasma update may require changes.

## Development

`arayuz/` QML interface, `yardimci/` Rust launcher and D-Bus listener, `kopru/` Plasma add-on.
Tests: `testler/calistir.sh`. Meta+D and full-screen behaviour, in a separate invisible KWin session: `testler/gorunurluk.sh <built nudge>`

License: GPL-3.0-or-later. Font: Onest, SIL OFL 1.1 (`arayuz/yazi/OFL-Onest.txt`); icons: Phosphor Icons, MIT (`arayuz/SIMGELER-LISANS.txt`).
