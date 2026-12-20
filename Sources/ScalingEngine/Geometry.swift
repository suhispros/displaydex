import Foundation

public struct Size: Codable, Equatable, Hashable, Sendable {
    public var width: Double
    public var height: Double
    public init(_ width: Double, _ height: Double) { self.width = width; self.height = height }
    public var aspect: Double { height > 0 ? width / height : 1 }
}

public struct Rect: Codable, Equatable, Sendable {
    public var x: Double, y: Double, width: Double, height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }
    public var midX: Double { x + width / 2 }
    public var midY: Double { y + height / 2 }
    public var area: Double { width * height }
    public func intersectionArea(with o: Rect) -> Double {
        let w = max(0, min(x + width, o.x + o.width) - max(x, o.x))
        let h = max(0, min(y + height, o.y + o.height) - max(y, o.y))
        return w * h
    }
}

public struct AspectRatio: Codable, Equatable, Hashable, Sendable {
    public var w: Double
    public var h: Double
    public var label: String
    public init(_ w: Double, _ h: Double, label: String) { self.w = w; self.h = h; self.label = label }
    public var value: Double { w / h }

    public static let r16x9  = AspectRatio(16, 9,  label: "16:9")
    public static let r16x10 = AspectRatio(16, 10, label: "16:10")
    public static let r21x9  = AspectRatio(21, 9,  label: "21:9")
    public static let r32x9  = AspectRatio(32, 9,  label: "32:9")
    public static let r4x3   = AspectRatio(4, 3,   label: "4:3")
    public static let r3x2   = AspectRatio(3, 2,   label: "3:2")
    public static let r1x1   = AspectRatio(1, 1,   label: "1:1")
    public static let all: [AspectRatio] = [.r16x9, .r16x10, .r21x9, .r32x9, .r4x3, .r3x2, .r1x1]

    /// Nearest well-known ratio within 3 %, otherwise nil ("other").
    public static func classify(_ size: Size, tolerance: Double = 0.03) -> AspectRatio? {
        let a = size.aspect
        guard let best = all.min(by: { abs($0.value - a) < abs($1.value - a) }) else { return nil }
        return abs(best.value - a) / best.value <= tolerance ? best : nil
    }

    public static func label(for size: Size) -> String {
        classify(size)?.label ?? String(format: "%.2f:1", size.aspect)
    }
}

/// Plain description of a connected display. The app target fills this from UIScreen.
public struct DisplayInfo: Codable, Equatable, Hashable, Sendable {
    public var pixelSize: Size
    public var pointSize: Size
    public var refreshRate: Int
    public init(pixelSize: Size, pointSize: Size, refreshRate: Int) {
        self.pixelSize = pixelSize; self.pointSize = pointSize; self.refreshRate = refreshRate
    }
    /// Stable key used to remember per-monitor settings.
    public var key: String { "\(Int(pixelSize.width))x\(Int(pixelSize.height))@\(refreshRate)" }
    public var aspectLabel: String { AspectRatio.label(for: pixelSize) }
    public var resolutionLabel: String { "\(Int(pixelSize.width)) × \(Int(pixelSize.height))" }
}
