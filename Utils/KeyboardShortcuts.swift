//
//  KeyboardShortcuts.swift
//  WindowWeaver
//
//  Created by Ömer Murat Aydın on 8.02.2025.
//

import AppKit
import Carbon
import Combine
import os

/// Registers the shortcuts from `ShortcutStore` as system-wide hot keys.
final class KeyboardShortcuts: ObservableObject {
    static let shared = KeyboardShortcuts()

    /// "WWvr"
    private static let signature: OSType = 0x5757_7672

    /// Positions whose shortcut could not be registered, usually because another app owns it.
    @Published private(set) var failedPositions: Set<ScreenPosition> = []

    private let store = ShortcutStore.shared
    private var positionsByID: [UInt32: ScreenPosition] = [:]
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var eventHandler: EventHandlerRef?
    private var isPaused = false
    private var storeObserver: AnyCancellable?

    private init() {}

    /// Installs the Carbon event handler, registers the saved shortcuts and
    /// re-registers them whenever they change.
    func start() {
        guard eventHandler == nil else { return }
        installEventHandler()

        storeObserver = store.$shortcuts
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.reload() }
    }

    /// Temporarily turns all hot keys off, e.g. while the user records a new shortcut.
    func pause() {
        isPaused = true
        unregisterAll()
    }

    func resume() {
        isPaused = false
        reload()
    }

    private func reload() {
        unregisterAll()
        guard !isPaused else { return }

        var failed: Set<ScreenPosition> = []
        for (index, position) in ScreenPosition.allCases.enumerated() {
            guard let shortcut = store.shortcut(for: position) else { continue }
            if !register(id: UInt32(index + 1), shortcut: shortcut, position: position) {
                failed.insert(position)
            }
        }
        failedPositions = failed
    }

    private func unregisterAll() {
        hotKeyRefs.forEach { UnregisterEventHotKey($0) }
        hotKeyRefs.removeAll()
        positionsByID.removeAll()
    }

    private func register(id: UInt32, shortcut: Shortcut, position: ScreenPosition) -> Bool {
        var hotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: Self.signature, id: id)

        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode),
            shortcut.modifiers,
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRef
        )

        guard status == noErr, let hotKeyRef else {
            Logger.shortcuts.error("Failed to register \(shortcut.displayString, privacy: .public): \(status)")
            return false
        }

        positionsByID[id] = position
        hotKeyRefs.append(hotKeyRef)
        return true
    }

    fileprivate func handle(id: UInt32) {
        guard let position = positionsByID[id] else { return }
        DispatchQueue.main.async {
            WindowManager.shared.resize(position)
        }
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
