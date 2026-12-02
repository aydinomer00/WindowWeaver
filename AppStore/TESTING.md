# WindowWeaver: Release test task (for Codex)

You are testing WindowWeaver, a macOS menu bar window manager (Swift, SwiftUI + AppKit,
Accessibility API, Carbon hot keys). Work on a Mac with Xcode 16+ in this repository.
Do not change product behaviour unless a test below fails; when you fix something,
keep the change small and explain it.

## 0. Build

```sh
xcodebuild -project WindowWeaverr.xcodeproj -scheme WindowWeaverr -configuration Debug \
  -destination 'platform=macOS' -skipPackagePluginValidation -skipMacroValidation build
```

- Must finish with **BUILD SUCCEEDED**, zero errors, zero Swift and SwiftLint warnings in
  `Sources/`, `Utils/`, `Features/`, `UI/`, `AppDelegate.swift`, `WindowWeaverr/`.
- Signing: Automatic, team `HUA8TA8398`. Do **not** pass `CODE_SIGN_IDENTITY` on the
  command line (it breaks the SwiftLint plugin target).
- Also run a Release archive: `xcodebuild ... -configuration Release -archivePath build/WW.xcarchive archive`.

## 1. Unit tests (add them)

There is no test target yet. Add a macOS Unit Testing Bundle target `WindowWeaverTests`
and cover the pure logic:

- `ScreenPosition.frame(in:)` for every case in `ScreenPosition.allCases` on
  `CGRect(x: 0, y: 79, width: 1680, height: 946)` and on a second screen with a
  negative origin, e.g. `CGRect(x: -1920, y: 0, width: 1920, height: 1055)`.
  Halves/thirds/corners must tile the area exactly (no gaps, no overlap).
- `ScreenPosition.snapPosition(for:in:)`: left/right edge → halves, top edge → full
  screen, the four corner zones → corners, the middle of the screen → `nil`.
- `WindowManager.accessibilityFrame(fromCocoa:)` / `cocoaFrame(fromAccessibility:)`
  round-trip.
- `Shortcut(keyCode:character:modifiers:)`: display strings (e.g. `⌃⌥←`, `⌃⌥U`,
  `⌃⌥⌘→`), and that `Shortcut(event:)` rejects keys without ⌘/⌃/⌥.
- `ShortcutStore` with an in-memory `UserDefaults(suiteName:)`: defaults, set,
  duplicate removal (assigning a used shortcut clears the other action), clear,
  reset, persistence across a new store instance.

Run with `xcodebuild test ...`. All tests must pass.

## 2. Manual / scripted checks on the real app

Install the build to `~/Applications/WindowWeaver.app`, launch it, and make sure it has
Accessibility permission (System Settings › Privacy & Security › Accessibility).
Use `osascript` + System Events to send keys and read window frames
(`tell process "TextEdit" to get {position, size} of front window`).

For each app below — **TextEdit, Finder, Safari, Google Chrome, Visual Studio Code or
another Electron app, Terminal** — start from an 800×500 window in the middle of the
screen and check every shortcut:

| Action | Shortcut |
| --- | --- |
| Left / Right half | ⌃⌥← / ⌃⌥→ |
| Top / Bottom half | ⌃⌥↑ / ⌃⌥↓ |
| Corners | ⌃⌥U / I / J / K |
| Thirds | ⌃⌥D / F / G |
| Two-thirds | ⌃⌥E / ⌃⌥T |
| Center | ⌃⌥C |
| Full screen | ⌃⌥↩ |
| Next display | ⌃⌥⌘→ |
| Restore | ⌃⌥⌫ |

Expected: the window frame matches `ScreenPosition.frame(in: screen.visibleFrame)`
within 2 pt, except where the app has a minimum size (then the window must stay fully
on screen). Produce a table app × shortcut with ✓/✗ and the measured frames for ✗.

Also check:

1. **Restore**: snap a window twice (e.g. left half, then top-left), ⌃⌥⌫ must return it to
   the size/place before the first snap. Without a previous snap it should just beep.
2. **Menu bar panel**: left click opens the panel, each tile moves the previously active
   window, hover shows name + shortcut, gear opens Settings, power quits. Right click
   shows Settings / Quit.
3. **Drag to snap**: drag a window by its title bar to the left edge, right edge, top edge
   and each corner; a translucent preview appears and the window snaps on release.
   Turn it off in Settings › General and confirm nothing happens.
   Note if macOS's own "Drag windows to screen edges to tile" setting interferes.
4. **Settings › Shortcuts**: record a new shortcut, assign a shortcut already used by
   another action (the other must be cleared), remove with ⌫, cancel with Esc,
   "Restore Defaults". Changes must work immediately without relaunch and survive a
   relaunch. Recording must not trigger window moves.
5. **Settings › General**: Launch at Login toggles and survives logout/login; the
   Accessibility row shows "Granted" when permission is on.
6. **Welcome window**: delete the app's defaults (`defaults delete com.aydinomer00.WindowWeaver`),
   relaunch: welcome appears, live permission status updates within ~1 s.
7. **Multiple displays** (if available): every shortcut on the second display, Next
   Display both ways, a display with a different height and with the menu bar on it.
8. **Languages**: run with `-AppleLanguages '(tr)'` and `'(en)'`; no untranslated text in
   the panel, Settings, Welcome and alerts.
9. **Light and dark mode**, and accent colours other than blue.
10. **Stability**: 200 random shortcut presses across apps; no crash, CPU idle < 1 %
    when nothing happens, memory stable (Activity Monitor).

## 3. Report

Write `AppStore/TEST_REPORT.md` with: build results, unit test results, the
app × shortcut table, each numbered check with pass/fail and notes, and a short list of
bugs ordered by severity. Commit the tests and the report.
