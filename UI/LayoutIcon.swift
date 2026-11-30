//
//  LayoutIcon.swift
//  WindowWeaver
//

import SwiftUI

/// A small drawing of a screen with the area a position fills highlighted.
struct LayoutIcon: View {
    let position: ScreenPosition
    var isHighlighted = false

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let corner = max(2, min(size.width, size.height) * 0.14)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(Color.primary.opacity(isHighlighted ? 0.55 : 0.35), lineWidth: 1)

                content(in: size, corner: corner)
            }
        }
        .aspectRatio(16 / 10, contentMode: .fit)
        .accessibilityLabel(Text(position.title))
    }

    @ViewBuilder
    private func content(in size: CGSize, corner: CGFloat) -> some View {
        switch position {
        case .generic(.nextDisplay):
            symbol("arrow.right", in: size)
        case .generic(.restore):
            symbol("arrow.uturn.backward", in: size)
        default:
            let area = Self.highlightRect(for: position, in: size)
            RoundedRectangle(cornerRadius: max(1, corner - 1.5), style: .continuous)
                .fill(Color.accentColor.opacity(isHighlighted ? 1 : 0.85))
                .frame(width: area.width, height: area.height)
                .offset(x: area.minX, y: area.minY)
        }
    }

    private func symbol(_ name: String, in size: CGSize) -> some View {
        Image(systemName: name)
            .font(.system(size: size.height * 0.45, weight: .semibold))
            .foregroundStyle(Color.accentColor)
            .frame(width: size.width, height: size.height)
    }

    /// The highlighted area in view coordinates (top-left origin), inset from the screen border.
    static func highlightRect(for position: ScreenPosition, in size: CGSize) -> CGRect {
        let inset: CGFloat = max(2, size.height * 0.1)
        let gap: CGFloat = 1
        let screen = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)

        // ScreenPosition works in Cocoa coordinates (y up); flip into the view's (y down).
        let cocoa = position.frame(in: CGRect(origin: .zero, size: screen.size))
        let flipped = CGRect(
            x: screen.minX + cocoa.minX,
            y: screen.minY + (screen.height - cocoa.maxY),
            width: cocoa.width,
            height: cocoa.height
        )
        return flipped.insetBy(dx: gap / 2, dy: gap / 2)
    }
}

#Preview {
    HStack {
        ForEach(ScreenPosition.allCases, id: \.self) { position in
            LayoutIcon(position: position)
                .frame(width: 40)
        }
    }
    .padding()
}
