// swiftlint:disable file_length
//
//  WindowManager.swift
//  WindowWeaver
//
//  Created by Ömer Murat Aydın on 7.02.2025.
//

import ApplicationServices
import Cocoa
import os

extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "WindowWeaver"

    static let windows = Logger(subsystem: subsystem, category: "windows")
    static let shortcuts = Logger(subsystem: subsystem, category: "shortcuts")
    static let app = Logger(subsystem: subsystem, category: "app")
}

final class WindowManager {
    static let shared = WindowManager()

    /// The last regular app (other than WindowWeaver) that was frontmost.
    /// Used when an action is triggered from WindowWeaver's own window.
    private var lastActiveApp: NSRunningApplication?
    private var activationObserver: NSObjectProtocol?

    /// Where each window was before WindowWeaver moved it, for `.generic(.restore)`.
    private struct RestoreEntry {
        /// Frame before the first move, in Accessibility coordinates.
        let original: CGRect
        /// Frame WindowWeaver last applied. If the window no longer has it,
        /// the user moved it by hand and the next move records a new original.
        var applied: CGRect
    }

    private var restoreEntries: [AXUIElement: RestoreEntry] = [:]
    private static let maxRestoreEntries = 100

    private init() {
        let frontmost = NSWorkspace.shared.frontmostApplication
        if let frontmost, !Self.isOwnApp(frontmost) {
            lastActiveApp = frontmost
        }

        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.activationPolicy == .regular,
                  !Self.isOwnApp(app)
            else { return }
            self?.lastActiveApp = app
        }
    }

    deinit {
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
        }
    }

    // MARK: - Public API

    func resize(_ screenPosition: ScreenPosition) {
        guard AccessibilityPermission.isGranted else {
            AccessibilityPermission.showMissingPermissionAlert()
            return
        }

        guard let app = targetApp() else {
            Logger.windows.info("No target application to move.")
            NSSound.beep()
            return
        }

        let perform = { [weak self] in
            guard let self else { return }
            guard let window = self.focusedWindow(of: app) else {
                let name = app.localizedName ?? "unknown app"
                Logger.windows.info("No movable window found for \(name, privacy: .public).")
                NSSound.beep()
                return
            }
            self.perform(screenPosition, on: window)
        }

        if app.isActive {
            perform()
        } else {
            // Triggered from our own window: bring the target app back first.
            app.activate(options: [])
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: perform)
        }
    }

    // MARK: - Target selection

    private static func isOwnApp(_ app: NSRunningApplication) -> Bool {
        app.processIdentifier == ProcessInfo.processInfo.processIdentifier
    }

    private func targetApp() -> NSRunningApplication? {
        if let frontmost = NSWorkspace.shared.frontmostApplication, !Self.isOwnApp(frontmost) {
            return frontmost
        }
        if let lastActiveApp, !lastActiveApp.isTerminated {
            return lastActiveApp
        }
        return nil
    }

    /// The focused window of the frontmost app other than WindowWeaver.
    func frontmostWindow() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication, !Self.isOwnApp(app) else { return nil }
        return focusedWindow(of: app)
    }

    private func focusedWindow(of app: NSRunningApplication) -> AXUIElement? {
        let appElement = AXUIElementCreateApplication(app.processIdentifier)

        for attribute in [kAXFocusedWindowAttribute, kAXMainWindowAttribute] {
            if let window: AXUIElement = appElement.copyAttribute(attribute) {
                return window
            }
        }

        let windows: [AXUIElement]? = appElement.copyAttribute(kAXWindowsAttribute)
        return windows?.first
    }

    // MARK: - Moving

    private func perform(_ screenPosition: ScreenPosition, on window: AXUIElement) {
        switch screenPosition {
        case .generic(.restore):
            restore(window)
        case .generic(.nextDisplay):
            moveToNextDisplay(window)
        default:
            guard let screen = screen(for: window) else {
                Logger.windows.error("No screen available.")
                return
            }
            snap(window, to: screenPosition, on: screen)
        }
    }

    /// Moves `window` to `screenPosition` on `screen`.
    /// - Parameter originalFrame: the frame to restore later, in Accessibility coordinates.
    ///   Defaults to the window's current frame.
    func snap(
        _ window: AXUIElement,
        to screenPosition: ScreenPosition,
        on screen: NSScreen,
        originalFrame: CGRect? = nil
    ) {
        let target = screenPosition.frame(in: screen.visibleFrame).integral
        apply(Self.accessibilityFrame(fromCocoa: target), to: window, originalFrame: originalFrame)
    }

    private func moveToNextDisplay(_ window: AXUIElement) {
        let screens = NSScreen.screens
        guard screens.count > 1,
              let current = screen(for: window),
              let index = screens.firstIndex(of: current),
              let frame = window.frame
        else {
            NSSound.beep()
            return
        }

        let next = screens[(index + 1) % screens.count]
        let from = current.visibleFrame
        let to = next.visibleFrame
        let cocoa = Self.cocoaFrame(fromAccessibility: frame)

        // Keep the window's place and size relative to the visible area.
        let width = min(cocoa.width / from.width * to.width, to.width)
        let height = min(cocoa.height / from.height * to.height, to.height)
        let x = to.minX + (cocoa.minX - from.minX) / from.width * to.width
        let y = to.minY + (cocoa.minY - from.minY) / from.height * to.height
        let target = CGRect(
            x: min(max(x, to.minX), to.maxX - width),
            y: min(max(y, to.minY), to.maxY - height),
            width: width,
            height: height
        ).integral

        apply(Self.accessibilityFrame(fromCocoa: target), to: window, originalFrame: nil)
    }

    private func restore(_ window: AXUIElement) {
        guard let entry = restoreEntries.removeValue(forKey: window) else {
            NSSound.beep()
            return
        }
        window.setFrame(entry.original)
    }

    private func apply(_ axFrame: CGRect, to window: AXUIElement, originalFrame: CGRect?) {
        if let current = originalFrame ?? window.frame {
            rememberOriginal(current, of: window)
        }
        window.setFrame(axFrame)
        keepOnScreen(window, target: axFrame)
        // Store what the app actually accepted; some apps round or limit sizes.
        restoreEntries[window]?.applied = window.frame ?? axFrame
    }

    /// Apps with a minimum size (e.g. Chrome is at least 614 pt wide) can end up larger
    /// than the target and stick out past the screen edge. Slide them back inside.
    private func keepOnScreen(_ window: AXUIElement, target: CGRect) {
        guard let actual = window.frame else { return }
        let targetCocoa = Self.cocoaFrame(fromAccessibility: target)
        guard let screen = NSScreen.screens.first(where: { $0.visibleFrame.intersects(targetCocoa) }) else { return }
        let visible = Self.accessibilityFrame(fromCocoa: screen.visibleFrame)

        var origin = actual.origin
        if actual.maxX > visible.maxX {
            origin.x = max(visible.minX, visible.maxX - actual.width)
        }
        if actual.maxY > visible.maxY {
            origin.y = max(visible.minY, visible.maxY - actual.height)
        }
        if origin != actual.origin {
            window.setPosition(origin)
        }
    }

    private func rememberOriginal(_ current: CGRect, of window: AXUIElement) {
        if let entry = restoreEntries[window], Self.isClose(entry.applied, current) {
            return // Still where we put it: keep the first original.
        }
        if restoreEntries.count >= Self.maxRestoreEntries {
            restoreEntries.removeAll()
        }
        restoreEntries[window] = RestoreEntry(original: current, applied: current)
    }

    private static func isClose(_ lhs: CGRect, _ rhs: CGRect, tolerance: CGFloat = 2) -> Bool {
        abs(lhs.minX - rhs.minX) <= tolerance && abs(lhs.minY - rhs.minY) <= tolerance
            && abs(lhs.width - rhs.width) <= tolerance && abs(lhs.height - rhs.height) <= tolerance
    }

    /// The screen that contains most of the window, falling back to the main screen.
    private func screen(for window: AXUIElement) -> NSScreen? {
        let fallback = NSScreen.main ?? NSScreen.screens.first

        guard let frame = window.frame else { return fallback }
        let windowFrame = Self.cocoaFrame(fromAccessibility: frame)

        let best = NSScreen.screens.max { lhs, rhs in
            Self.area(lhs.frame.intersection(windowFrame)) < Self.area(rhs.frame.intersection(windowFrame))
        }
        if let best, Self.area(best.frame.intersection(windowFrame)) > 0 {
            return best
        }
        return fallback
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.isNull ? 0 : rect.width * rect.height
    }

    // MARK: - Coordinate conversion

    /// Accessibility uses a top-left origin anchored to the primary screen,
    /// Cocoa uses a bottom-left origin. Both share the same primary screen.
    private static var primaryScreenHeight: CGFloat {
        NSScreen.screens.first?.frame.height ?? 0
    }

    static func accessibilityFrame(fromCocoa rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: primaryScreenHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    static func cocoaFrame(fromAccessibility rect: CGRect) -> CGRect {
        CGRect(x: rect.minX, y: primaryScreenHeight - rect.maxY, width: rect.width, height: rect.height)
    }
}

// MARK: - Accessibility permission

enum AccessibilityPermission {
    static var isGranted: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the system prompt that adds WindowWeaver to the Accessibility list.
    static func requestIfNeeded() {
        guard !isGranted else { return }
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func showMissingPermissionAlert() {
        let alert = NSAlert()
        alert.messageText = String(localized: "Accessibility Permission Required")
        alert.informativeText = String(
            localized: """
            WindowWeaver needs Accessibility permission to move and resize windows. \
            Enable WindowWeaver in System Settings > Privacy & Security > Accessibility.
            """
        )
        alert.addButton(withTitle: String(localized: "Open Settings"))
        alert.addButton(withTitle: String(localized: "Cancel"))

        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            openSettings()
        }
    }

    static func openSettings() {
        let link = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: link) {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - AXUIElement helpers

private let enhancedUserInterfaceAttribute = "AXEnhancedUserInterface"

extension AXUIElement {
    func copyAttribute<T>(_ attribute: String) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success else { return nil }
        return value as? T
    }

    func axValue(_ attribute: String) -> AXValue? {
        var raw: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &raw) == .success,
              let raw, CFGetTypeID(raw) == AXValueGetTypeID()
        else { return nil }

        // swiftlint:disable:next force_cast
        return (raw as! AXValue)
    }

    var position: CGPoint? {
        guard let value = axValue(kAXPositionAttribute) else { return nil }
        var point = CGPoint.zero
        return AXValueGetValue(value, .cgPoint, &point) ? point : nil
    }

    var size: CGSize? {
        guard let value = axValue(kAXSizeAttribute) else { return nil }
        var size = CGSize.zero
        return AXValueGetValue(value, .cgSize, &size) ? size : nil
    }

    /// Frame in Accessibility coordinates.
    var frame: CGRect? {
        guard let position, let size else { return nil }
        return CGRect(origin: position, size: size)
    }

    /// Size → position → size: the first resize keeps the window from being clamped
    /// by its old screen, the final one corrects apps that limit size by position.
    func setFrame(_ frame: CGRect) {
        // Apps such as Chrome and Electron apps turn on AXEnhancedUserInterface, which
        // animates every change and leaves the window in the wrong place. Turn it off
        // while moving and restore it afterwards.
        let app = applicationElement
        let enhanced = app?.boolAttribute(enhancedUserInterfaceAttribute) == true
        if enhanced {
            app?.setBoolAttribute(enhancedUserInterfaceAttribute, false)
        }
        defer {
            if enhanced {
                app?.setBoolAttribute(enhancedUserInterfaceAttribute, true)
            }
        }

        setSize(frame.size)
        setPosition(frame.origin)
        setSize(frame.size)
    }

    private var applicationElement: AXUIElement? {
        var pid: pid_t = 0
        guard AXUIElementGetPid(self, &pid) == .success else { return nil }
        return AXUIElementCreateApplication(pid)
    }

    private func boolAttribute(_ attribute: String) -> Bool? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success else { return nil }
        return (value as? NSNumber)?.boolValue
    }

    private func setBoolAttribute(_ attribute: String, _ newValue: Bool) {
        let value: CFBoolean = newValue ? kCFBooleanTrue : kCFBooleanFalse
        AXUIElementSetAttributeValue(self, attribute as CFString, value)
    }

    func setPosition(_ point: CGPoint) {
        var point = point
        guard let value = AXValueCreate(.cgPoint, &point) else { return }
        let result = AXUIElementSetAttributeValue(self, kAXPositionAttribute as CFString, value)
        if result != .success {
            Logger.windows.error("Setting window position failed: \(result.rawValue)")
        }
    }

    func setSize(_ size: CGSize) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        let result = AXUIElementSetAttributeValue(self, kAXSizeAttribute as CFString, value)
        if result != .success {
            Logger.windows.error("Setting window size failed: \(result.rawValue)")
        }
    }
}
