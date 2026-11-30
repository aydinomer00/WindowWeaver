//
//  SettingsView.swift
//  WindowWeaver
//

import AppKit
import Carbon
import SwiftUI

// MARK: - Window

/// A standard macOS settings window with toolbar tabs: General, Shortcuts and About.
final class SettingsWindowController {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    private init() {}

    func show() {
        if window == nil {
            window = makeWindow()
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        tabs.canPropagateSelectedChildViewControllerTitle = true
        tabs.addTabViewItem(Self.tab(
            GeneralSettingsView(),
            label: String(localized: "General"),
            symbol: "gearshape"
        ))
        tabs.addTabViewItem(Self.tab(
            ShortcutSettingsView(),
            label: String(localized: "Shortcuts"),
            symbol: "keyboard"
        ))
        tabs.addTabViewItem(Self.tab(
            AboutSettingsView(),
            label: String(localized: "About"),
            symbol: "info.circle"
        ))

        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    private static func tab(_ view: some View, label: String, symbol: String) -> NSTabViewItem {
        let controller = NSHostingController(rootView: view)
        controller.sizingOptions = .preferredContentSize
        controller.title = label
        let item = NSTabViewItem(viewController: controller)
        item.label = label
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
        return item
    }
}

// MARK: - General

struct GeneralSettingsView: View {
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var dragToSnap = DragSnapper.isEnabled
    @State private var accessibilityGranted = AccessibilityPermission.isGranted

    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        guard newValue != LaunchAtLogin.isEnabled else { return }
                        LaunchAtLogin.isEnabled = newValue
                        launchAtLogin = LaunchAtLogin.isEnabled
                    }
            }

            Section {
                Toggle(isOn: $dragToSnap) {
                    Text("Snap windows by dragging them to screen edges")
                    Text("Drag a window to a corner, the left or right edge, or the top edge for full screen.")
                }
                .onChange(of: dragToSnap) { newValue in
                    DragSnapper.isEnabled = newValue
                }
            }

            Section {
                LabeledContent {
                    if accessibilityGranted {
                        Label("Granted", systemImage: "checkmark.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(.green)
                    } else {
                        Button("Open System Settings") {
                            AccessibilityPermission.openSettings()
                        }
                    }
                } label: {
                    Text("Accessibility Permission")
                    Text("Needed to move and resize other apps' windows.")
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            accessibilityGranted = AccessibilityPermission.isGranted
            launchAtLogin = LaunchAtLogin.isEnabled
        }
    }
}

// MARK: - Shortcuts

struct ShortcutSettingsView: View {
    @ObservedObject private var store = ShortcutStore.shared
    @ObservedObject private var hotKeys = KeyboardShortcuts.shared

    var body: some View {
        VStack(spacing: 0) {
            Form {
                ForEach(PositionGroup.all) { group in
                    Section {
                        ForEach(group.positions, id: \.self) { position in
                            row(for: position)
                        }
                    } header: {
                        Text(group.title)
                    }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Text("Shortcuts need ⌘, ⌃ or ⌥. Esc cancels, ⌫ removes.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Restore Defaults") {
                    store.resetToDefaults()
                }
                .disabled(store.isDefault)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .frame(width: 520, height: 560)
    }

    private func row(for position: ScreenPosition) -> some View {
        HStack(spacing: 10) {
            LayoutIcon(position: position)
                .frame(width: 26)
            Text(position.title)
            Spacer()
            if hotKeys.failedPositions.contains(position) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.yellow)
                    .help(Text("Another app is already using this shortcut."))
            }
            ShortcutRecorder(position: position)
        }
    }
}

// MARK: - About

struct AboutSettingsView: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
            Text("WindowWeaver")
                .font(.title2.weight(.semibold))
            Text("Version \(version)")
                .foregroundStyle(.secondary)
            Text("Arrange windows with the keyboard, the menu bar or by dragging.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            if let url = URL(string: "https://github.com/aydinomer00/WindowWeaver") {
                Link("GitHub", destination: url)
                    .padding(.top, 4)
            }
            Text(verbatim: "© 2025 Ömer Murat Aydın")
                .font(.footnote)
                .foregroundStyle(.tertiary)
                .padding(.top, 8)
        }
        .padding(32)
        .frame(width: 520)
    }
}

// MARK: - Recorder

/// A pill that records the next key combination the user presses.
struct ShortcutRecorder: View {
    let position: ScreenPosition

    @ObservedObject private var store = ShortcutStore.shared
    @State private var isRecording = false
    @State private var isHovered = false
    @State private var monitor: Any?

    var body: some View {
        let shortcut = store.shortcut(for: position)
        let isPlaceholder = shortcut == nil || isRecording

        HStack(spacing: 4) {
            Text(title(for: shortcut))
                .font(.system(size: 12, weight: isPlaceholder ? .regular : .medium, design: .rounded))
                .foregroundStyle(isPlaceholder ? .secondary : .primary)
                .lineLimit(1)
                .frame(maxWidth: .infinity)

            if shortcut != nil, !isRecording, isHovered {
                Button {
                    store.set(nil, for: position)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help(Text("Remove Shortcut"))
            }
        }
        .padding(.horizontal, 8)
        .frame(width: 120, height: 24)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.primary.opacity(isRecording ? 0.02 : 0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(
                    isRecording ? Color.accentColor : Color.primary.opacity(0.12),
                    lineWidth: isRecording ? 2 : 1
                )
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: toggleRecording)
        .onHover { isHovered = $0 }
        .onDisappear(perform: stopRecording)
        .animation(.easeOut(duration: 0.12), value: isRecording)
    }

    private func title(for shortcut: Shortcut?) -> String {
        if isRecording {
            return String(localized: "Press keys…")
        }
        return shortcut?.displayString ?? String(localized: "Record Shortcut")
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        guard !isRecording else { return }
        isRecording = true
        KeyboardShortcuts.shared.pause()

        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handle(event)
            return nil
        }
    }

    private func handle(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let hasModifiers = !flags.isDisjoint(with: [.command, .control, .option, .shift])

        if Int(event.keyCode) == kVK_Escape, !hasModifiers {
            stopRecording()
            return
        }
        if Int(event.keyCode) == kVK_Delete || Int(event.keyCode) == kVK_ForwardDelete, !hasModifiers {
            store.set(nil, for: position)
            stopRecording()
            return
        }
        guard let shortcut = Shortcut(event: event) else {
            NSSound.beep()
            return
        }
        store.set(shortcut, for: position)
        stopRecording()
    }

    private func stopRecording() {
        guard isRecording else { return }
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        isRecording = false
        KeyboardShortcuts.shared.resume()
    }
}

#Preview {
    ShortcutSettingsView()
}
