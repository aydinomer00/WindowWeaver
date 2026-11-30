import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_: Notification) {
        StatusBarController.shared.install()
        KeyboardShortcuts.shared.start()
        DragSnapper.shared.startIfEnabled()

        // Shows the system prompt once if WindowWeaver isn't in the Accessibility list yet.
        AccessibilityPermission.requestIfNeeded()
    }

    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool {
        true
    }
}
