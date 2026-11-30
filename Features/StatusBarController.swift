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

        for group in PositionGroup.all {
            for position in group.positions {
                menu.addItem(menuItem(for: position))
            }
            menu.addItem(.separator())
        }

        let settingsItem = NSMenuItem(
            title: String(localized: "Settings…"),
            action: #selector(openSettings),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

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
        let item = NSMenuItem(
            title: configuration.title,
            action: #selector(resizeFromMenu(_:)),
            keyEquivalent: ""
        )
        item.image = NSImage(systemSymbolName: configuration.systemIconName, accessibilityDescription: nil)
        item.representedObject = position
        item.target = self
        return item
    }

    func menuWillOpen(_ menu: NSMenu) {
        launchAtLoginItem.state = LaunchAtLogin.isEnabled ? .on : .off

        // Shortcuts can change in Settings, so refresh what the menu shows.
        for item in menu.items {
            guard let position = item.representedObject as? ScreenPosition else { continue }
            let shortcut = ShortcutStore.shared.shortcut(for: position)
            item.keyEquivalent = shortcut?.keyEquivalent ?? ""
            item.keyEquivalentModifierMask = shortcut?.menuModifiers ?? []
        }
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

    @objc private func openSettings() {
        SettingsWindowController.shared.show()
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
