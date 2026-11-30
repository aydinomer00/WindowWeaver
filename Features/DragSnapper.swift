//
//  DragSnapper.swift
//  WindowWeaver
//

import AppKit

/// Snaps a window into place when the user drags it to a screen edge or corner,
/// and shows a preview of the target area while dragging.
final class DragSnapper {
    static let shared = DragSnapper()

    static let enabledDefaultsKey = "dragToSnapEnabled"

    static var isEnabled: Bool {
        get { UserDefaults.standard.object(forKey: enabledDefaultsKey) as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: enabledDefaultsKey)
            if newValue {
                shared.start()
            } else {
                shared.stop()
            }
        }
    }

    private var monitor: Any?
    private let preview = SnapPreviewWindow()

    // State of the current drag.
    private var window: AXUIElement?
    private var startFrame: CGRect?
    private var isWindowDrag = false
    private var target: (position: ScreenPosition, screen: NSScreen)?

    private init() {}

    func startIfEnabled() {
        if Self.isEnabled { start() }
    }

    private func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]
        ) { [weak self] event in
            self?.handle(event)
        }
    }

    private func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        reset()
    }

    private func handle(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            reset()
        case .leftMouseDragged:
            dragged()
        case .leftMouseUp:
            released()
        default:
            break
        }
    }

    private func dragged() {
        guard AccessibilityPermission.isGranted else { return }

        // The click may have just activated another app, so pick the window on the first drag event.
        if window == nil {
            window = WindowManager.shared.frontmostWindow()
            startFrame = window?.frame
            return
        }

        if !isWindowDrag {
            // It's a window move when the origin changes but the size doesn't (not a resize).
            guard let startFrame, let current = window?.frame,
                  current.origin != startFrame.origin, current.size == startFrame.size
            else { return }
            isWindowDrag = true
        }

        updateTarget(at: NSEvent.mouseLocation)
    }

    private func updateTarget(at point: CGPoint) {
        let screen = NSScreen.screens.first { $0.frame.insetBy(dx: -1, dy: -1).contains(point) }
        guard let screen, let position = ScreenPosition.snapPosition(for: point, in: screen.frame) else {
            target = nil
            preview.hide()
            return
        }

        if target?.position != position || target?.screen != screen {
            target = (position, screen)
            preview.show(frame: position.frame(in: screen.visibleFrame).integral)
        }
    }

    private func released() {
        defer { reset() }
        guard isWindowDrag, let window, let target else { return }
        WindowManager.shared.snap(window, to: target.position, on: target.screen, originalFrame: startFrame)
    }

    private func reset() {
        window = nil
        startFrame = nil
        isWindowDrag = false
        target = nil
        preview.hide()
    }
}

// MARK: - Preview

/// A translucent rounded rectangle that shows where the window will go.
private final class SnapPreviewWindow {
    private lazy var window: NSWindow = {
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.level = .floating
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]

        let effect = NSVisualEffectView()
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 12
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 2
        effect.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.8).cgColor
        window.contentView = effect
        return window
    }()

    func show(frame: CGRect) {
        let inset = frame.insetBy(dx: 6, dy: 6)
        if window.isVisible {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                window.animator().setFrame(inset, display: true)
            }
        } else {
            window.setFrame(inset, display: true)
            window.alphaValue = 0
            window.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                window.animator().alphaValue = 1
            }
        }
    }

    func hide() {
        guard window.isVisible else { return }
        window.orderOut(nil)
    }
}
