import Foundation

struct ModernButtonConfig {
    let title: String
    let systemIconName: String
}

extension ModernButtonConfig {
    static func config(for screenPosition: ScreenPosition) -> ModernButtonConfig {
        switch screenPosition {
        case let .corner(position):
            return config(for: position)
        case let .half(position):
            return config(for: position)
        case let .third(position):
            return config(for: position)
        case let .twoThirds(position):
            return config(for: position)
        case let .vertical(position):
            return config(for: position)
        case let .generic(position):
            return config(for: position)
        }
    }
}

private extension ModernButtonConfig {
    static func config(for position: ScreenPosition.Corner) -> ModernButtonConfig {
        switch position {
        case .topLeft:
            return .init(title: String(localized: "Top Left"), systemIconName: "arrow.up.left.square.fill")
        case .topRight:
            return .init(title: String(localized: "Top Right"), systemIconName: "arrow.up.right.square.fill")
        case .bottomLeft:
            return .init(title: String(localized: "Bottom Left"), systemIconName: "arrow.down.left.square.fill")
        case .bottomRight:
            return .init(title: String(localized: "Bottom Right"), systemIconName: "arrow.down.right.square.fill")
        }
    }

    static func config(for position: ScreenPosition.Half) -> ModernButtonConfig {
        switch position {
        case .left:
            return .init(title: String(localized: "Left Half"), systemIconName: "rectangle.lefthalf.filled")
        case .right:
            return .init(title: String(localized: "Right Half"), systemIconName: "rectangle.righthalf.filled")
        }
    }

    static func config(for position: ScreenPosition.Third) -> ModernButtonConfig {
        switch position {
        case .left:
            return .init(title: String(localized: "Left 1/3"), systemIconName: "rectangle.lefthalf.filled")
        case .center:
            return .init(title: String(localized: "Center 1/3"), systemIconName: "rectangle.center.filled")
        case .right:
            return .init(title: String(localized: "Right 1/3"), systemIconName: "rectangle.righthalf.filled")
        }
    }

    static func config(for position: ScreenPosition.TwoThirds) -> ModernButtonConfig {
        switch position {
        case .left:
            return .init(title: String(localized: "Left 2/3"), systemIconName: "rectangle.lefthalf.inset.filled")
        case .right:
            return .init(title: String(localized: "Right 2/3"), systemIconName: "rectangle.righthalf.inset.filled")
        }
    }

    static func config(for position: ScreenPosition.Vertical) -> ModernButtonConfig {
        switch position {
        case .top:
            return .init(title: String(localized: "Top Half"), systemIconName: "rectangle.tophalf.filled")
        case .bottom:
            return .init(title: String(localized: "Bottom Half"), systemIconName: "rectangle.bottomhalf.filled")
        }
    }

    static func config(for position: ScreenPosition.Generic) -> ModernButtonConfig {
        switch position {
        case .center:
            return .init(title: String(localized: "Center"), systemIconName: "rectangle.center.filled")
        case .fullScreen:
            return .init(title: String(localized: "Full Screen"), systemIconName: "rectangle.fill")
        case .nextDisplay:
            return .init(title: String(localized: "Next Display"), systemIconName: "rectangle.2.swap")
        case .restore:
            return .init(title: String(localized: "Restore"), systemIconName: "arrow.uturn.backward.square")
        }
    }
}

/// A titled group of positions, shared by the menu bar menu, the main window and Settings.
struct PositionGroup: Identifiable {
    let title: String
    let positions: [ScreenPosition]

    var id: String { title }

    static var all: [PositionGroup] {
        [
            PositionGroup(
                title: String(localized: "Half Split"),
                positions: [.half(.left), .half(.right)]
            ),
            PositionGroup(
                title: String(localized: "Vertical Split"),
                positions: [.vertical(.top), .vertical(.bottom)]
            ),
            PositionGroup(
                title: String(localized: "Corners"),
                positions: [.corner(.topLeft), .corner(.topRight), .corner(.bottomLeft), .corner(.bottomRight)]
            ),
            PositionGroup(
                title: String(localized: "Third Split"),
                positions: [.third(.left), .third(.center), .third(.right)]
            ),
            PositionGroup(
                title: String(localized: "2/3 Split"),
                positions: [.twoThirds(.left), .twoThirds(.right)]
            ),
            PositionGroup(
                title: String(localized: "Other"),
                positions: [.generic(.center), .generic(.fullScreen), .generic(.nextDisplay), .generic(.restore)]
            )
        ]
    }
}
