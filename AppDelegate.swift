import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        StatusBarController.shared.install()
        KeyboardShortcuts.shared.start()
        DragSnapper.shared.startIfEnabled()
        WelcomeWindowController.shared.showIfNeeded()
    }

    /// Opening the app again from Finder or Launchpad shows Settings, since it has no main window.
    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        SettingsWindowController.shared.show()
        return false
    }
}
