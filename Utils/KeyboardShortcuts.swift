//
//  KeyboardShortcuts.swift
//  WindowWeaver
//
//  Created by Ömer Murat Aydın on 8.02.2025.
//

import AppKit
import Carbon
import os

/// A global keyboard shortcut. All default shortcuts use ⌃⌥ so they don't clash with
/// system and text editing shortcuts such as ⌘⇧← (select to line start) or ⌃⌘Space (emoji).
struct Shortcut {
    let keyCode: Int
    /// Key equivalent used to show the shortcut in menus.
    let keyEquivalent: String
    /// Human readable key symbol.
    let keySymbol: String

    static let modifierSymbols = "⌃⌥"
    static let carbonModifiers = UInt32(controlKey | optionKey)
    static let menuModifiers: NSEvent.ModifierFlags = [.control, .option]

    var displayString: String {
        Self.modifierSymbols + keySymbol
    }

    private static func functionKey(_ value: Int) -> String {
        guard let scalar = UnicodeScalar(value) else { return "" }
        return String(Character(scalar))
    }

    private static func arrow(_ keyCode: Int, _ functionKey: Int, _ symbol: String) -> Shortcut {
        Shortcut(keyCode: keyCode, keyEquivalent: Self.functionKey(functionKey), keySymbol: symbol)
    }

    private static func letter(_ keyCode: Int, _ letter: String) -> Shortcut {
        Shortcut(keyCode: keyCode, keyEquivalent: letter.lowercased(), keySymbol: letter.uppercased())
    }

    // swiftlint:disable:next cyclomatic_complexity
    static func `default`(for position: ScreenPosition) -> Shortcut {
        switch position {
        case .half(.left): return arrow(kVK_LeftArrow, NSLeftArrowFunctionKey, "←")
        case .half(.right): return arrow(kVK_RightArrow, NSRightArrowFunctionKey, "→")
        case .vertical(.top): return arrow(kVK_UpArrow, NSUpArrowFunctionKey, "↑")
        case .vertical(.bottom): return arrow(kVK_DownArrow, NSDownArrowFunctionKey, "↓")
        case .corner(.topLeft): return letter(kVK_ANSI_U, "U")
        case .corner(.topRight): return letter(kVK_ANSI_I, "I")
        case .corner(.bottomLeft): return letter(kVK_ANSI_J, "J")
        case .corner(.bottomRight): return letter(kVK_ANSI_K, "K")
        case .third(.left): return letter(kVK_ANSI_D, "D")
        case .third(.center): return letter(kVK_ANSI_F, "F")
        case .third(.right): return letter(kVK_ANSI_G, "G")
        case .twoThirds(.left): return letter(kVK_ANSI_E, "E")
        case .twoThirds(.right): return letter(kVK_ANSI_T, "T")
        case .generic(.center): return letter(kVK_ANSI_C, "C")
        case .generic(.fullScreen): return Shortcut(keyCode: kVK_Return, keyEquivalent: "\r", keySymbol: "↩")
        }
    }
}

final class KeyboardShortcuts {
    static let shared = KeyboardShortcuts()

    /// "WWvr"
    private static let signature: OSType = 0x5757_7672

    private var actions: [UInt32: () -> Void] = [:]
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var eventHandler: EventHandlerRef?

    private init() {}

    /// Installs the Carbon event handler and registers the default shortcuts.
    func start() {
        guard eventHandler == nil else { return }
        installEventHandler()

        for (index, position) in ScreenPosition.allCases.enumerated() {
            let shortcut = Shortcut.default(for: position)
            register(id: UInt32(index + 1), shortcut: shortcut) {
                WindowManager.shared.resize(position)
            }
        }
    }

    private func register(id: UInt32, shortcut: Shortcut, action: @escaping () -> Void) {
        var hotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: Self.signature, id: id)

        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode),
            Shortcut.carbonModifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRef
        )

        guard status == noErr, let hotKeyRef else {
            Logger.shortcuts.error(
                "Failed to register \(shortcut.displayString, privacy: .public): \(status)"
            )
            return
        }

        actions[id] = action
        hotKeyRefs.append(hotKeyRef)
    }

    fileprivate func handle(id: UInt32) {
        guard let action = actions[id] else { return }
        DispatchQueue.main.async(execute: action)
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let status = InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, _ -> OSStatus in
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )

                guard status == noErr, hotKeyID.signature == KeyboardShortcuts.signature else {
                    return OSStatus(eventNotHandledErr)
                }
                KeyboardShortcuts.shared.handle(id: hotKeyID.id)
                return noErr
            },
            1,
            &eventType,
            nil,
            &eventHandler
        )

        if status != noErr {
            Logger.shortcuts.error("Failed to install hot key handler: \(status)")
        }
    }
}
