//
//  ShortcutStore.swift
//  WindowWeaver
//

import AppKit
import Carbon
import Combine
import os

/// A global keyboard shortcut: a key plus Carbon modifier flags.
struct Shortcut: Codable, Equatable {
    let keyCode: Int
    /// Carbon modifier flags (`cmdKey`, `optionKey`, `controlKey`, `shiftKey`).
    let modifiers: UInt32
    /// Key equivalent used to show the shortcut in menus.
    let keyEquivalent: String
    /// Human readable key symbol, e.g. "←" or "U".
    let keySymbol: String

    static let defaultModifiers = UInt32(controlKey | optionKey)

    var modifierSymbols: String {
        var symbols = ""
        if modifiers & UInt32(controlKey) != 0 { symbols += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { symbols += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { symbols += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { symbols += "⌘" }
        return symbols
    }

    var displayString: String {
        modifierSymbols + keySymbol
    }

    var menuModifiers: NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if modifiers & UInt32(controlKey) != 0 { flags.insert(.control) }
        if modifiers & UInt32(optionKey) != 0 { flags.insert(.option) }
        if modifiers & UInt32(shiftKey) != 0 { flags.insert(.shift) }
        if modifiers & UInt32(cmdKey) != 0 { flags.insert(.command) }
        return flags
    }
}

// MARK: - Building shortcuts

extension Shortcut {
    private struct SpecialKey {
        let symbol: String
        let keyEquivalent: String
    }

    private static func functionKey(_ value: Int) -> String {
        guard let scalar = UnicodeScalar(value) else { return "" }
        return String(Character(scalar))
    }

    private static let specialKeys: [Int: SpecialKey] = {
        var keys: [Int: SpecialKey] = [
            kVK_LeftArrow: SpecialKey(symbol: "←", keyEquivalent: functionKey(NSLeftArrowFunctionKey)),
            kVK_RightArrow: SpecialKey(symbol: "→", keyEquivalent: functionKey(NSRightArrowFunctionKey)),
            kVK_UpArrow: SpecialKey(symbol: "↑", keyEquivalent: functionKey(NSUpArrowFunctionKey)),
            kVK_DownArrow: SpecialKey(symbol: "↓", keyEquivalent: functionKey(NSDownArrowFunctionKey)),
            kVK_Return: SpecialKey(symbol: "↩", keyEquivalent: "\r"),
            kVK_ANSI_KeypadEnter: SpecialKey(symbol: "⌤", keyEquivalent: "\u{3}"),
            kVK_Space: SpecialKey(symbol: "Space", keyEquivalent: " "),
            kVK_Tab: SpecialKey(symbol: "⇥", keyEquivalent: "\t"),
            kVK_Delete: SpecialKey(symbol: "⌫", keyEquivalent: "\u{8}"),
            kVK_ForwardDelete: SpecialKey(symbol: "⌦", keyEquivalent: functionKey(NSDeleteFunctionKey)),
            kVK_Home: SpecialKey(symbol: "↖", keyEquivalent: functionKey(NSHomeFunctionKey)),
            kVK_End: SpecialKey(symbol: "↘", keyEquivalent: functionKey(NSEndFunctionKey)),
            kVK_PageUp: SpecialKey(symbol: "⇞", keyEquivalent: functionKey(NSPageUpFunctionKey)),
            kVK_PageDown: SpecialKey(symbol: "⇟", keyEquivalent: functionKey(NSPageDownFunctionKey))
        ]
        let functionKeyCodes = [
            kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6,
            kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12
        ]
        for (index, keyCode) in functionKeyCodes.enumerated() {
            keys[keyCode] = SpecialKey(symbol: "F\(index + 1)", keyEquivalent: functionKey(NSF1FunctionKey + index))
        }
        return keys
    }()

    /// Creates a shortcut from a key code and the character it produces.
    init(keyCode: Int, character: String, modifiers: UInt32 = Shortcut.defaultModifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        if let special = Self.specialKeys[keyCode] {
            keySymbol = special.symbol
            keyEquivalent = special.keyEquivalent
        } else {
            keySymbol = character.uppercased()
            keyEquivalent = character.lowercased()
        }
    }

    /// Creates a shortcut from a key press. Returns nil unless ⌘, ⌃ or ⌥ is held,
    /// because a global shortcut without them would swallow normal typing.
    init?(event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard !flags.isDisjoint(with: [.command, .control, .option]) else { return nil }

        var modifiers: UInt32 = 0
        if flags.contains(.command) { modifiers |= UInt32(cmdKey) }
        if flags.contains(.option) { modifiers |= UInt32(optionKey) }
        if flags.contains(.control) { modifiers |= UInt32(controlKey) }
        if flags.contains(.shift) { modifiers |= UInt32(shiftKey) }

        let keyCode = Int(event.keyCode)
        let character = event.charactersIgnoringModifiers ?? ""
        guard Self.specialKeys[keyCode] != nil || !character.trimmingCharacters(in: .whitespaces).isEmpty
        else { return nil }

        self.init(keyCode: keyCode, character: character, modifiers: modifiers)
    }

    // swiftlint:disable:next cyclomatic_complexity
    static func `default`(for position: ScreenPosition) -> Shortcut {
        switch position {
        case .half(.left): return Shortcut(keyCode: kVK_LeftArrow, character: "")
        case .half(.right): return Shortcut(keyCode: kVK_RightArrow, character: "")
        case .vertical(.top): return Shortcut(keyCode: kVK_UpArrow, character: "")
        case .vertical(.bottom): return Shortcut(keyCode: kVK_DownArrow, character: "")
        case .corner(.topLeft): return Shortcut(keyCode: kVK_ANSI_U, character: "u")
        case .corner(.topRight): return Shortcut(keyCode: kVK_ANSI_I, character: "i")
        case .corner(.bottomLeft): return Shortcut(keyCode: kVK_ANSI_J, character: "j")
        case .corner(.bottomRight): return Shortcut(keyCode: kVK_ANSI_K, character: "k")
        case .third(.left): return Shortcut(keyCode: kVK_ANSI_D, character: "d")
        case .third(.center): return Shortcut(keyCode: kVK_ANSI_F, character: "f")
        case .third(.right): return Shortcut(keyCode: kVK_ANSI_G, character: "g")
        case .twoThirds(.left): return Shortcut(keyCode: kVK_ANSI_E, character: "e")
        case .twoThirds(.right): return Shortcut(keyCode: kVK_ANSI_T, character: "t")
        case .generic(.center): return Shortcut(keyCode: kVK_ANSI_C, character: "c")
        case .generic(.fullScreen): return Shortcut(keyCode: kVK_Return, character: "")
        case .generic(.nextDisplay):
            return Shortcut(keyCode: kVK_RightArrow, character: "", modifiers: defaultModifiers | UInt32(cmdKey))
        case .generic(.restore): return Shortcut(keyCode: kVK_Delete, character: "")
        }
    }
}

// MARK: - Store

/// Keeps the user's shortcuts in UserDefaults. A position without an entry uses its
/// default shortcut; a position stored as `nil` has its shortcut turned off.
final class ShortcutStore: ObservableObject {
    static let shared = ShortcutStore()

    private static let defaultsKey = "shortcuts.v1"
    private let defaults: UserDefaults

    @Published private(set) var shortcuts: [ScreenPosition: Shortcut] = [:]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    func shortcut(for position: ScreenPosition) -> Shortcut? {
        shortcuts[position]
    }

    /// Sets or clears a shortcut. Another position that used the same keys loses them.
    func set(_ shortcut: Shortcut?, for position: ScreenPosition) {
        var updated = shortcuts
        if let shortcut {
            for (other, existing) in updated where other != position && existing == shortcut {
                updated[other] = nil
            }
        }
        updated[position] = shortcut
        shortcuts = updated
        save()
    }

    func resetToDefaults() {
        defaults.removeObject(forKey: Self.defaultsKey)
        load()
    }

    var isDefault: Bool {
        ScreenPosition.allCases.allSatisfy { shortcuts[$0] == Shortcut.default(for: $0) }
    }

    // MARK: Persistence

    private func load() {
        var stored: [String: Shortcut?] = [:]
        if let data = defaults.data(forKey: Self.defaultsKey) {
            do {
                stored = try JSONDecoder().decode([String: Shortcut?].self, from: data)
            } catch {
                let message = error.localizedDescription
                Logger.shortcuts.error("Could not read saved shortcuts: \(message, privacy: .public)")
            }
        }

        var result: [ScreenPosition: Shortcut] = [:]
        for position in ScreenPosition.allCases {
            if let entry = stored[position.storageKey] {
                result[position] = entry
            } else {
                result[position] = Shortcut.default(for: position)
            }
        }
        shortcuts = result
    }

    private func save() {
        var stored: [String: Shortcut?] = [:]
        for position in ScreenPosition.allCases {
            stored[position.storageKey] = .some(shortcuts[position])
        }
        do {
            defaults.set(try JSONEncoder().encode(stored), forKey: Self.defaultsKey)
        } catch {
            Logger.shortcuts.error("Could not save shortcuts: \(error.localizedDescription, privacy: .public)")
        }
    }
}
