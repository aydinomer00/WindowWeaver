# WindowWeaver: App Store listing

> **Status (2 Dec 2026):** not submittable yet. App Store requires App Sandbox, and with the
> sandbox on macOS blocks the Accessibility server (`deny mach-lookup com.apple.axserver
> (per-pid)`), so no window can be moved. Tested with the real Apple Development signature
> and with a `temporary-exception.mach-lookup.global-name` entitlement: both failed.
> The texts and media below also work for a website / notarized DMG release.

Character limits are App Store Connect's. Primary language: Turkish, plus English (U.S.).

## Basics

| Field | Value |
| --- | --- |
| Bundle ID | `com.aydinomer00.WindowWeaver` |
| SKU | `windowweaver-mac` |
| Primary category | Productivity |
| Secondary category | Utilities |
| Price | Free (or decide) |
| Age rating | 4+ (no objectionable content) |
| Version / build | 2.0 (2) — raise the build number for every upload |
| Copyright | © 2025 Ömer Murat Aydın |
| Support URL | https://github.com/aydinomer00/WindowWeaver/issues |
| Privacy Policy URL | https://aydinomer00.github.io/WindowWeaver/privacy (publish `docs/privacy.md` with GitHub Pages) |
| App Privacy (nutrition label) | Data Not Collected |
| Encryption | Uses no non-exempt encryption (`ITSAppUsesNonExemptEncryption = NO` is set) |

## Türkçe

**Ad (30):** WindowWeaver: Pencere Düzeni

**Alt başlık (30):** Pencereleri anında yerleştirin

**Tanıtım metni (170):** Pencereleri klavye kısayollarıyla, menü çubuğundan ya da ekran kenarına sürükleyerek saniyeler içinde düzenleyin. Yarım, çeyrek, üçte bir ve daha fazlası.

**Açıklama (4000):**

WindowWeaver, Mac'inizdeki pencereleri hızlı ve düzenli şekilde yerleştirmenizi sağlayan hafif bir menü çubuğu uygulamasıdır.

• Yarım, çeyrek, üçte bir ve üçte iki düzenler
• Ortala, tam ekran ve sonraki ekrana taşı
• Eski boyuta dön: tek kısayolla pencereyi önceki haline getirin
• Ekran kenarına sürükle-bırak ile yerleştirme ve canlı önizleme
• Menü çubuğunda görsel yerleşim paneli
• Tamamen özelleştirilebilir klavye kısayolları
• Birden fazla ekran desteği, menü çubuğu ve Dock'a saygılı yerleşim
• Açık ve koyu mod, Türkçe ve İngilizce

Varsayılan kısayollar ⌃⌥ ile başlar ve metin düzenleme kısayollarıyla çakışmaz:
⌃⌥← / → yarımlar, ⌃⌥↑ / ↓ üst ve alt, ⌃⌥U I J K köşeler, ⌃⌥D F G üçte birler, ⌃⌥E T üçte ikiler, ⌃⌥C ortala, ⌃⌥↩ tam ekran.

Gizlilik: WindowWeaver hiçbir veri toplamaz, internete bağlanmaz. Pencereleri taşıyabilmek için macOS'un Erişilebilirlik iznine ihtiyaç duyar.

**Anahtar kelimeler (100):** pencere,yönetici,düzen,bölme,ekran,kısayol,snap,yarım,çeyrek,monitör,verimlilik,masaüstü

**Bu sürümdeki yenilikler:** İlk sürüm.

## English (U.S.)

**Name (30):** WindowWeaver: Window Layouts

**Subtitle (30):** Snap windows into place fast

**Promotional text (170):** Arrange windows in seconds with keyboard shortcuts, the menu bar or by dragging to a screen edge. Halves, quarters, thirds and more.

**Description (4000):**

WindowWeaver is a lightweight menu bar app that puts your Mac's windows exactly where you want them.

• Halves, quarters, thirds and two-thirds
• Center, full screen and move to the next display
• Restore: put a window back the way it was with one shortcut
• Drag a window to a screen edge to snap it, with a live preview
• Visual layout panel in the menu bar
• Fully customizable keyboard shortcuts
• Multiple displays, respects the menu bar and Dock
• Light and dark mode, English and Turkish

Default shortcuts start with ⌃⌥ so they never clash with text editing:
⌃⌥← / → halves, ⌃⌥↑ / ↓ top and bottom, ⌃⌥U I J K corners, ⌃⌥D F G thirds, ⌃⌥E T two-thirds, ⌃⌥C center, ⌃⌥↩ full screen.

Privacy: WindowWeaver collects no data and never connects to the internet. It needs macOS Accessibility permission to move windows.

**Keywords (100):** window,manager,snap,tile,split,layout,resize,shortcut,halves,display,productivity

**What's New:** First release.

## App Review notes

> WindowWeaver is a menu bar window manager. It uses the macOS Accessibility API
> (AXUIElement) only to read and set the position and size of the focused window of
> other apps, which is the app's core function. On first launch a welcome window
> explains this and links to System Settings › Privacy & Security › Accessibility.
> The app collects no data and makes no network connections.
>
> How to test: grant Accessibility, open TextEdit, press ⌃⌥← (left half), ⌃⌥→ (right
> half), ⌃⌥↩ (full screen). Or click the menu bar icon and choose a layout. Settings are
> under right-click › Settings.

## Screenshots (1–10, 16:10)

Accepted sizes: 1280×800, 1440×900, 2560×1600 or 2880×1800. Use 2880×1800 (Retina),
a clean desktop with a neutral wallpaper, no personal data, the same windows in every
shot. Make each in light mode; add one or two in dark mode. Captions on top in TR and EN.

1. **Hero:** Menu bar panel open over a desktop with 3 tidy windows (Safari left half,
   Notes top right, Terminal bottom right). Caption: "Pencerelerinizi tek tıkla düzenleyin."
2. **Keyboard:** Before/after of a messy desktop snapped into thirds, with a large
   ⌃⌥D / F / G overlay. Caption: "Klavyeden ayrılmadan yerleştirin."
3. **Drag to snap:** a window being dragged to the left edge with the translucent preview
   visible. Caption: "Kenara sürükleyin, yerine otursun."
4. **Settings › Shortcuts:** recording a shortcut (pill highlighted). Caption:
   "Her kısayol sizin seçiminiz."
5. **Multiple displays:** two screens, Next Display. Caption: "Ekranlar arasında taşıyın."
6. **Welcome / privacy:** welcome window with the green "Permission granted" card.
   Caption: "Veri toplamaz, internete bağlanmaz."
7. (Optional) Dark mode version of the hero shot.

## App Preview video (optional, up to 3)

- 15–30 seconds, 1920×1080, H.264, .mov or .mp4, 30 fps; must be screen capture of the app.
- Storyboard (≈25 s): 0–4 s messy desktop → 4–10 s ⌃⌥← / ⌃⌥→ / ⌃⌥D F G with key overlay
  → 10–16 s drag to edge with preview → 16–21 s menu bar panel click → 21–25 s Settings
  shortcut recording, end on logo + "WindowWeaver".
- No audio needed; if music is used it must be licensed.
