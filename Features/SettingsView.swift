//
//  SettingsView.swift
//  WindowWeaver
//

import AppKit
import Carbon
import SwiftUI

// MARK: - Window

/// Hosts the Settings view in a regular window. Works the same from the menu bar
/// item and the main window, on every supported macOS version.
final class SettingsWindowController {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    private init() {}

    func show() {
        if window == nil {
            let hostingController = NSHostingController(rootView: SettingsView())
            let window = NSWindow(contentViewController: hostingController)
            window.title = String(localized: "WindowWeaver Settings")
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }

        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @ObservedObject private var store = ShortcutStore.shared
    @ObservedObject private var hotKeys = KeyboardShortcuts.shared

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

                Toggle(isOn: $dragToSnap) {
                    Text("Snap windows by dragging them to screen edges")
                    Text("Drag a window to a corner, the left or right edge, or the top edge for full screen.")
                }
                .onChange(of: dragToSnap) { newValue in
                    DragSnapper.isEnabled = newValue
                }

                LabeledContent("Accessibility Permission") {
                    if accessibilityGranted {
                        Label("Granted", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button("Open System Settings") {
                            AccessibilityPermission.openSettings()
                        }
                    }
                }
            } header: {
                Text("General")
            }

            ForEach(PositionGroup.all) { group in
                Section {
                    ForEach(group.positions, id: \.self) { position in
                        shortcutRow(for: position)
                    }
                } header: {
                    Text(group.title)
                }
            }

            Section {
                HStack {
                    Text("Shortcuts need at least one of ⌘, ⌃ or ⌥. Press Esc to cancel recording.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Restore Defaults") {
                        store.resetToDefaults()
                    }
                    .disabled(store.isDefault)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 680)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            accessibilityGranted = AccessibilityPermission.isGranted
            launchAtLogin = LaunchAtLogin.isEnabled
        }
    }

    private func shortcutRow(for position: ScreenPosition) -> some View {
        let configuration = ModernButtonConfig.config(for: position)
        return LabeledContent {
            HStack(spacing: 6) {
                if hotKeys.failedPositions.contains(position) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                        .help(Text("Another app is already using this shortcut."))
                }
                ShortcutRecorder(position: position)
            }
        } label: {
            Label(configuration.title, systemImage: configuration.systemIconName)
        }
    }
}

// MARK: - Recorder

/// A button that records the next key combination the user presses.
struct ShortcutRecorder: View {
    let position: ScreenPosition

    @ObservedObject private var store = ShortcutStore.shared
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 4) {
            Button(action: toggleRecording) {
                Text(title)
                    .monospacedDigit()
                    .frame(minWidth: 110)
            }
            .buttonStyle(.bordered)
            .tint(isRecording ? Color.accentColor : nil)

            if store.shortcut(for: position) != nil, !isRecording {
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
        .onDisappear(perform: stopRecording)
    }

    private var title: String {
        if isRecording {
            return String(localized: "Press keys…")
        }
        return store.shortcut(for: position)?.displayString ?? String(localized: "Record Shortcut")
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
    SettingsView()
}
