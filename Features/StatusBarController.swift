//
//  StatusBarController.swift
//  WindowWeaver
//
//  Created by Ömer Murat Aydın on 7.02.2025.
//

import Cocoa
import os
import ServiceManagement

final class StatusBarController: NSObject, NSMenuDelegate {
    static let shared = StatusBarController()

    private var statusItem: NSStatusItem?
    private let launchAtLoginItem = NSMenuItem()

    override private init() {
        super.init()
    }

    func install() {
        guard statusItem == nil else { return }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(
            systemSymbolName: "rectangle.split.3x1",
            accessibilityDescription: "WindowWeaver"
        )
        item.menu = makeMenu()
        statusItem = item
    }

    // MARK: - Menu

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self

        let groups: [[ScreenPosition]] = [
            [.half(.left), .half(.right), .vertical(.top), .vertical(.bottom)],
            [.corner(.topLeft), .corner(.topRight), .corner(.bottomLeft), .corner(.bottomRight)],
            [.third(.left), .third(.center), .third(.right), .twoThirds(.left), .twoThirds(.right)],
            [.generic(.center), .generic(.fullScreen)],
        ]

        for group in groups {
            for position in group {
                menu.addItem(menuItem(for: position))
            }
            menu.addItem(.separator())
        }

        launchAtLoginItem.title = String(localized: "Launch at Login")
        launchAtLoginItem.action = #selector(toggleLaunchAtLogin)
        launchAtLoginItem.target = self
        menu.addItem(launchAtLoginItem)

        let accessibilityItem = NSMenuItem(
            title: String(localized: "Accessibility Settings…"),
            action: #selector(openAccessibilitySettings),
            keyEquivalent: ""
        )
        accessibilityItem.target = self
        menu.addItem(accessibilityItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: String(localized: "Quit WindowWeaver"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quitItem)

        return menu
    }

    private func menuItem(for position: ScreenPosition) -> NSMenuItem {
        let configuration = ModernButtonConfig.config(for: position)
        let shortcut = Shortcut.default(for: position)

        let item = NSMenuItem(
            title: configuration.title,
            action: #selector(resizeFromMenu(_:)),
            keyEquivalent: shortcut.keyEquivalent
        )
        item.keyEquivalentModifierMask = Shortcut.menuModifiers
        item.image = NSImage(systemSymbolName: configuration.systemIconName, accessibilityDescription: nil)
        item.representedObject = position
        item.target = self
        return item
    }

    func menuWillOpen(_: NSMenu) {
        launchAtLoginItem.state = LaunchAtLogin.isEnabled ? .on : .off
    }

    // MARK: - Actions

    @objc private func resizeFromMenu(_ sender: NSMenuItem) {
        guard let position = sender.representedObject as? ScreenPosition else { return }
        WindowManager.shared.resize(position)
    }

    @objc private func toggleLaunchAtLogin() {
        LaunchAtLogin.isEnabled.toggle()
        launchAtLoginItem.state = LaunchAtLogin.isEnabled ? .on : .off
    }

    @objc private func openAccessibilitySettings() {
        AccessibilityPermission.openSettings()
    }
}

/// Launch at login is off by default and only changes when the user asks for it.
enum LaunchAtLogin {
    static var isEnabled: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do {
                if newValue {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                Logger.app.error("Launch at login update failed: \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
