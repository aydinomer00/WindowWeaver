import CoreGraphics

enum ScreenPosition: Hashable {
    enum Corner: Hashable {
        case topLeft, topRight, bottomLeft, bottomRight
    }

    enum Half: Hashable {
        case left, right
    }

    enum Third: Hashable {
        case left, center, right
    }

    enum TwoThirds: Hashable {
        case left, right
    }

    enum Vertical: Hashable {
        case top, bottom
    }

    enum Generic: Hashable {
        case center
        case fullScreen
        /// Moves the window to the next display, keeping its relative size and place.
        case nextDisplay
        /// Puts the window back where it was before WindowWeaver moved it.
        case restore
    }

    case corner(_ position: Corner)
    case half(_ position: Half)
    case third(_ position: Third)
    case twoThirds(_ position: TwoThirds)
    case vertical(_ position: Vertical)
    case generic(_ position: Generic)

    /// Every supported position, in the order used by menus and shortcut registration.
    static let allCases: [ScreenPosition] = [
        .half(.left), .half(.right),
        .vertical(.top), .vertical(.bottom),
        .corner(.topLeft), .corner(.topRight), .corner(.bottomLeft), .corner(.bottomRight),
        .third(.left), .third(.center), .third(.right),
        .twoThirds(.left), .twoThirds(.right),
        .generic(.center), .generic(.fullScreen),
        .generic(.nextDisplay), .generic(.restore)
    ]

    /// Stable identifier used when saving settings.
    var storageKey: String {
        switch self {
        case let .corner(position): return "corner.\(position)"
        case let .half(position): return "half.\(position)"
        case let .third(position): return "third.\(position)"
        case let .twoThirds(position): return "twoThirds.\(position)"
        case let .vertical(position): return "vertical.\(position)"
        case let .generic(position): return "generic.\(position)"
        }
    }
}

extension ScreenPosition {
    /// Fraction of the screen used by `.generic(.center)`.
    static let centerScale: CGFloat = 0.6

    /// Calculates the target window frame inside `area`.
    ///
    /// Both `area` and the result use Cocoa coordinates (origin at the bottom-left,
    /// y grows upwards), so "top" means a larger y value.
    func frame(in area: CGRect) -> CGRect { // swiftlint:disable:this cyclomatic_complexity
        let width = area.width
        let height = area.height

        switch self {
        case let .corner(corner):
            let size = CGSize(width: width / 2, height: height / 2)
            let x = (corner == .topLeft || corner == .bottomLeft) ? area.minX : area.midX
            let y = (corner == .bottomLeft || corner == .bottomRight) ? area.minY : area.midY
            return CGRect(origin: CGPoint(x: x, y: y), size: size)

        case let .half(half):
            let x = half == .left ? area.minX : area.midX
            return CGRect(x: x, y: area.minY, width: width / 2, height: height)

        case let .third(third):
            let thirdWidth = width / 3
            let index: CGFloat
            switch third {
            case .left: index = 0
            case .center: index = 1
            case .right: index = 2
            }
            return CGRect(x: area.minX + thirdWidth * index, y: area.minY, width: thirdWidth, height: height)

        case let .twoThirds(twoThirds):
            let twoThirdsWidth = width * 2 / 3
            let x = twoThirds == .left ? area.minX : area.maxX - twoThirdsWidth
            return CGRect(x: x, y: area.minY, width: twoThirdsWidth, height: height)

        case let .vertical(vertical):
            let y = vertical == .top ? area.midY : area.minY
            return CGRect(x: area.minX, y: y, width: width, height: height / 2)

        case let .generic(generic):
            switch generic {
            case .fullScreen, .nextDisplay, .restore:
                // Next display and restore don't map to a fixed area; WindowManager handles them.
                return area
            case .center:
                let size = CGSize(width: width * Self.centerScale, height: height * Self.centerScale)
                return CGRect(
                    x: area.minX + (width - size.width) / 2,
                    y: area.minY + (height - size.height) / 2,
                    width: size.width,
                    height: size.height
                )
            }
        }
    }
}

// MARK: - Drag to snap

extension ScreenPosition {
    /// Distance from a screen edge, in points, that counts as touching it.
    static let snapEdgeMargin: CGFloat = 5
    /// Length of the corner zones along each edge.
    static let snapCornerLength: CGFloat = 80

    /// The position a window dragged to `point` should snap to, or nil when the
    /// cursor isn't touching an edge of `screenFrame`. Both use Cocoa coordinates.
    static func snapPosition(for point: CGPoint, in screenFrame: CGRect) -> ScreenPosition? {
        let margin = snapEdgeMargin
        let corner = snapCornerLength

        let atLeft = point.x <= screenFrame.minX + margin
        let atRight = point.x >= screenFrame.maxX - margin - 1
        let atTop = point.y >= screenFrame.maxY - margin - 1
        let atBottom = point.y <= screenFrame.minY + margin

        let nearLeft = point.x <= screenFrame.minX + corner
        let nearRight = point.x >= screenFrame.maxX - corner
        let nearTop = point.y >= screenFrame.maxY - corner
        let nearBottom = point.y <= screenFrame.minY + corner

        if (atLeft && nearTop) || (atTop && nearLeft) { return .corner(.topLeft) }
        if (atRight && nearTop) || (atTop && nearRight) { return .corner(.topRight) }
        if (atLeft && nearBottom) || (atBottom && nearLeft) { return .corner(.bottomLeft) }
        if (atRight && nearBottom) || (atBottom && nearRight) { return .corner(.bottomRight) }
        if atLeft { return .half(.left) }
        if atRight { return .half(.right) }
        if atTop { return .generic(.fullScreen) }
        return nil
    }
}
