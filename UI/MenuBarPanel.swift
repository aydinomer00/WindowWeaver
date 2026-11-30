//
//  MenuBarPanel.swift
//  WindowWeaver
//

import SwiftUI

/// The panel shown from the menu bar icon: a grid of layouts plus quick actions.
struct MenuBarPanel: View {
    /// Called with the chosen position after the panel closes.
    let onSelect: (ScreenPosition) -> Void
    let onOpenSettings: () -> Void
    let onQuit: () -> Void

    @ObservedObject private var store = ShortcutStore.shared
    @State private var hovered: ScreenPosition?
    @State private var accessibilityGranted = AccessibilityPermission.isGranted

    private static let tileSize = CGSize(width: 48, height: 34)
    private static let columns = 5

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 8)

            if !accessibilityGranted {
                permissionBanner
                    .padding(.horizontal, 10)
                    .padding(.bottom, 8)
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(PositionGroup.all) { group in
                    section(group)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)

            Divider()

            footer
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
        }
        .frame(width: 14 * 2 + CGFloat(Self.columns) * Self.tileSize.width + CGFloat(Self.columns - 1) * 6)
        .onReceive(NotificationCenter.default.publisher(for: NSPopover.willShowNotification)) { _ in
            accessibilityGranted = AccessibilityPermission.isGranted
        }
    }

    // MARK: - Parts

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "rectangle.split.2x2")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.accentColor)
            Text("WindowWeaver")
                .font(.system(size: 13, weight: .semibold))
            Spacer()
        }
    }

    private var permissionBanner: some View {
        Button {
            AccessibilityPermission.openSettings()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield")
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Accessibility permission needed")
                        .font(.system(size: 12, weight: .medium))
                    Text("Click to open System Settings")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.orange.opacity(0.12))
            )
        }
        .buttonStyle(.plain)
    }

    private func section(_ group: PositionGroup) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(group.title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                ForEach(group.positions, id: \.self) { position in
                    tile(position)
                }
            }
        }
    }

    private func tile(_ position: ScreenPosition) -> some View {
        let isHovered = hovered == position
        return Button {
            onSelect(position)
        } label: {
            LayoutIcon(position: position, isHighlighted: isHovered)
                .padding(.horizontal, 7)
                .padding(.vertical, 6)
                .frame(width: Self.tileSize.width, height: Self.tileSize.height)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isHovered ? Color.primary.opacity(0.1) : Color.clear)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { inside in
            if inside {
                hovered = position
            } else if hovered == position {
                hovered = nil
            }
        }
        .help(position.title)
    }

    /// Shows the hovered layout's name and shortcut, with Settings and Quit on the right.
    private var footer: some View {
        HStack(spacing: 8) {
            if let hovered {
                Text(hovered.title)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                if let shortcut = store.shortcut(for: hovered) {
                    Text(shortcut.displayString)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.08))
                        )
                }
            } else {
                Text("Choose a layout")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            footerButton("gearshape", help: String(localized: "Settings…"), action: onOpenSettings)
            footerButton("power", help: String(localized: "Quit WindowWeaver"), action: onQuit)
        }
        .frame(height: 22)
    }

    private func footerButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

#Preview {
    MenuBarPanel(onSelect: { _ in }, onOpenSettings: {}, onQuit: {})
}
