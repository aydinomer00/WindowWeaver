//
//  WelcomeView.swift
//  WindowWeaver
//

import AppKit
import Combine
import SwiftUI

/// Shown on first launch and whenever Accessibility permission is missing at launch.
final class WelcomeWindowController {
    static let shared = WelcomeWindowController()

    private static let completedKey = "hasCompletedWelcome"
    private var window: NSWindow?

    private init() {}

    func showIfNeeded() {
        let completed = UserDefaults.standard.bool(forKey: Self.completedKey)
        if !completed || !AccessibilityPermission.isGranted {
            show()
        }
    }

    func show() {
        if window == nil {
            let view = WelcomeView(
                onOpenSettings: { [weak self] in
                    self?.finish()
                    SettingsWindowController.shared.show()
                },
                onDone: { [weak self] in self?.finish() }
            )
            let controller = NSHostingController(rootView: view)
            controller.sizingOptions = .preferredContentSize

            let window = NSWindow(contentViewController: controller)
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func finish() {
        UserDefaults.standard.set(true, forKey: Self.completedKey)
        window?.close()
    }
}

struct WelcomeView: View {
    let onOpenSettings: () -> Void
    let onDone: () -> Void

    @ObservedObject private var store = ShortcutStore.shared
    @State private var accessibilityGranted = AccessibilityPermission.isGranted
    private let permissionTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private let examples: [ScreenPosition] = [.half(.left), .half(.right), .corner(.topLeft), .generic(.fullScreen)]

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 80, height: 80)
                Text("Welcome to WindowWeaver")
                    .font(.title.weight(.semibold))
                Text("Arrange windows with the keyboard, the menu bar or by dragging.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 36)
            .padding(.bottom, 24)

            VStack(spacing: 12) {
                permissionStep
                menuBarStep
                shortcutsStep
            }
            .padding(.horizontal, 28)

            HStack {
                Button("Customize Shortcuts…", action: onOpenSettings)
                Spacer()
                Button("Get Started", action: onDone)
                    .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
            .padding(28)
        }
        .frame(width: 520)
        .onReceive(permissionTimer) { _ in
            accessibilityGranted = AccessibilityPermission.isGranted
        }
    }

    // MARK: - Steps

    private var permissionStep: some View {
        StepCard(
            symbol: accessibilityGranted ? "checkmark.shield.fill" : "lock.shield",
            tint: accessibilityGranted ? .green : .orange,
            title: String(localized: "Allow Accessibility access"),
            detail: accessibilityGranted
                ? String(localized: "Permission granted. You're all set.")
                : String(localized: "WindowWeaver needs it to move other apps' windows.")
        ) {
            if !accessibilityGranted {
                Button("Open System Settings") {
                    AccessibilityPermission.requestIfNeeded()
                    AccessibilityPermission.openSettings()
                }
            }
        }
    }

    private var menuBarStep: some View {
        StepCard(
            symbol: "menubar.rectangle",
            tint: .accentColor,
            title: String(localized: "Find it in the menu bar"),
            detail: String(localized: "Click the icon to pick a layout. Right-click for Settings and Quit.")
        ) {
            EmptyView()
        }
    }

    private var shortcutsStep: some View {
        StepCard(
            symbol: "keyboard",
            tint: .accentColor,
            title: String(localized: "Use keyboard shortcuts"),
            detail: String(localized: "Or drag a window to a screen edge to snap it.")
        ) {
            VStack(alignment: .trailing, spacing: 4) {
                ForEach(examples, id: \.self) { position in
                    HStack(spacing: 6) {
                        LayoutIcon(position: position)
                            .frame(width: 20)
                        Text(store.shortcut(for: position)?.displayString ?? "–")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .leading)
                    }
                }
            }
        }
    }
}

/// A rounded card with an icon, a title, a description and an optional accessory.
private struct StepCard<Accessory: View>: View {
    let symbol: String
    let tint: Color
    let title: String
    let detail: String
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            accessory()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}

#Preview {
    WelcomeView(onOpenSettings: {}, onDone: {})
}
