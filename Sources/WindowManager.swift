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
            self.move(window, to: screenPosition)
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

    private func move(_ window: AXUIElement, to screenPosition: ScreenPosition) {
        guard let screen = screen(for: window) else {
            Logger.windows.error("No screen available.")
            return
        }
        let target = screenPosition.frame(in: screen.visibleFrame).integral
        let axFrame = Self.accessibilityFrame(fromCocoa: target)

        // Size → position → size: the first resize keeps the window from being clamped
        // by its old screen, the final one corrects apps that limit size by position.
        window.setSize(axFrame.size)
        window.setPosition(axFrame.origin)
        window.setSize(axFrame.size)
    }

    /// The screen that contains most of the window, falling back to the main screen.
    private func screen(for window: AXUIElement) -> NSScreen? {
        let fallback = NSScreen.main ?? NSScreen.screens.first

        guard let position = window.position, let size = window.size else { return fallback }
        let windowFrame = Self.cocoaFrame(fromAccessibility: CGRect(origin: position, size: size))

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

private extension AXUIElement {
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
