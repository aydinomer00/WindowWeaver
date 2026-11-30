
# Changelog

All notable changes to WindowWeaver will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Drag a window to a screen edge or corner to snap it, with a live preview (can be turned off in Settings)
- Next Display (⌃⌥⌘→): move a window to the next monitor, keeping its relative size and place
- Restore (⌃⌥⌫): put a window back where it was before WindowWeaver moved it
- Settings window (menu bar › Settings…, ⌘,): record your own shortcut for every action, turn shortcuts off, restore defaults
- Warning when another app already owns a shortcut
- Launch at login toggle and Accessibility permission status in Settings
- Turkish localization

### Changed
- New native macOS design: menu bar panel with drawn layout icons, toolbar-style Settings (General, Shortcuts, About), welcome window for first launch
- The custom dark main window was replaced by the menu bar panel and the welcome window
- Default shortcuts moved to ⌃⌥ so they no longer override ⌘⇧←/→/↓ text selection or the ⌃⌘Space emoji picker
- Windows now respect the menu bar and Dock (visible screen area)
- Correct placement on multiple displays (Accessibility/Cocoa coordinate conversion)
- App Sandbox enabled, temporary entitlement exceptions removed
- Launch at login is opt-in and uses SMAppService
- Minimum macOS version lowered to 13
- Logging via os.Logger instead of print

### Removed
- Unused AppleScript-based window code

## [1.0.0] - 2024-02-09

### Added
- Initial release
- Window snapping functionality
- Support for half, third, and two-thirds window sizing
- Keyboard shortcuts
- Menu bar integration
- Multiple display support
- Basic window management features
- macOS accessibility integration

### Known Issues
- App Sandbox limitations with certain window management features
