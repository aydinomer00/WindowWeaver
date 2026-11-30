import Foundation

extension ScreenPosition {
    /// Localized name shown in the menu bar panel, Settings and tooltips.
    var title: String { // swiftlint:disable:this cyclomatic_complexity
        switch self {
        case .half(.left): return String(localized: "Left Half")
        case .half(.right): return String(localized: "Right Half")
        case .vertical(.top): return String(localized: "Top Half")
        case .vertical(.bottom): return String(localized: "Bottom Half")
        case .corner(.topLeft): return String(localized: "Top Left")
        case .corner(.topRight): return String(localized: "Top Right")
        case .corner(.bottomLeft): return String(localized: "Bottom Left")
        case .corner(.bottomRight): return String(localized: "Bottom Right")
        case .third(.left): return String(localized: "Left 1/3")
        case .third(.center): return String(localized: "Center 1/3")
        case .third(.right): return String(localized: "Right 1/3")
        case .twoThirds(.left): return String(localized: "Left 2/3")
        case .twoThirds(.right): return String(localized: "Right 2/3")
        case .generic(.center): return String(localized: "Center")
        case .generic(.fullScreen): return String(localized: "Full Screen")
        case .generic(.nextDisplay): return String(localized: "Next Display")
        case .generic(.restore): return String(localized: "Restore")
        }
    }
}

/// A titled group of positions, shared by the menu bar panel and Settings.
struct PositionGroup: Identifiable {
    let title: String
    let positions: [ScreenPosition]

    var id: String { title }

    static var all: [PositionGroup] {
        [
            PositionGroup(
                title: String(localized: "Halves"),
                positions: [.half(.left), .half(.right), .vertical(.top), .vertical(.bottom)]
            ),
            PositionGroup(
                title: String(localized: "Corners"),
                positions: [.corner(.topLeft), .corner(.topRight), .corner(.bottomLeft), .corner(.bottomRight)]
            ),
            PositionGroup(
                title: String(localized: "Thirds"),
                positions: [.third(.left), .third(.center), .third(.right), .twoThirds(.left), .twoThirds(.right)]
            ),
            PositionGroup(
                title: String(localized: "Other"),
                positions: [.generic(.center), .generic(.fullScreen), .generic(.nextDisplay), .generic(.restore)]
            )
        ]
    }
}
