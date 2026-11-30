//
//  StatusBarController.swift
//  WindowWeaver
//
//  Created by Ömer Murat Aydın on 7.02.2025.
//

import Cocoa
import os
import ServiceManagement
import SwiftUI

/// Owns the menu bar icon. A left click opens the layout panel, a right click a short menu.
final class StatusBarController: NSObject {
    static let shared = StatusBarController()

    private var statusItem: NSStatusItem?
    private lazy var popover: NSPopover = makePopover()

    override private init() {
        super.init()
    }

    func install() {
        guard statusItem == nil else { return }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = NSImage(
                systemSymbolName: "rectangle.split.2x2",
                accessibilityDescription: "WindowWeaver"
            )
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item
    }

    // MARK: - Popover

    private func makePopover() -> NSPopover {
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        let panel = MenuBarPanel(
            onSelect: { [weak self] position in self?.select(position) },
            onOpenSettings: { [weak self] in self?.openSettings() },
            onQuit: { NSApp.terminate(nil) }
        )
        let controller = NSHostingController(rootView: panel)
        controller.sizingOptions = .preferredContentSize
        popover.contentViewController = controller
        return popover
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover(relativeTo: sender)
        }
    }

    private func togglePopover(relativeTo button: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func select(_ position: ScreenPosition) {
        popover.performClose(nil)
        WindowManager.shared.resize(position)
    }

    // MARK: - Context menu

    private func showContextMenu() {
        guard let statusItem else { return }
        let menu = NSMenu()

        let settingsItem = NSMenuItem(
            title: String(localized: "Settings…"),
            action: #selector(openSettings),
            keyEquivalent: ""
        )
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(
            title: String(localized: "Quit WindowWeaver"),
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: ""
        ))

        // Attach the menu only while it's open so a left click keeps opening the panel.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func openSettings() {
        popover.performClose(nil)
        SettingsWindowController.shared.show()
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
