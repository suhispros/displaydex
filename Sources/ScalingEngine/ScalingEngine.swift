import Foundation

public enum ScalingMode: String, Codable, CaseIterable, Sendable {
    case auto, fullScreen, maintainAspect, stretch, zoom, custom

    public var title: String {
        switch self {
        case .auto: return "Auto Scale"
        case .fullScreen: return "Full Screen"
        case .maintainAspect: return "Maintain Aspect"
        case .stretch: return "Stretch"
        case .zoom: return "Zoom"
        case .custom: return "Custom"
        }
    }
    public var detail: String {
        switch self {
        case .auto: return "Fills the screen when the crop is small, otherwise keeps proportions."
        case .fullScreen: return "Content is laid out at the display's own size. No bars, no crop, no distortion for responsive content."
        case .maintainAspect: return "Keeps original proportions. Bars may appear."
        case .stretch: return "Fills the display and distorts the picture."
        case .zoom: return "Enlarges until no bars remain and crops the overflow."
        case .custom: return "Manual scale, zoom and position."
        }
    }
}

public struct ScalingSettings: Codable, Equatable, Sendable {
    public var mode: ScalingMode = .auto
    public var scaleX: Double = 1          // custom mode, 0.5...2
    public var scaleY: Double = 1
    public var zoom: Double = 1            // custom mode, 0.5...3
    public var offsetX: Double = 0         // fraction of container width, -0.5...0.5
    public var offsetY: Double = 0
    public var customAspect: AspectRatio? = nil   // overrides the source's aspect ratio
    public var autoTolerance: Double = 1.12       // Auto: max aspect mismatch that is still cropped to fill
    public init() {}
}

public struct Layout: Equatable, Sendable {
    /// Where the content ends up, in container coordinates. May extend beyond the container.
    public var frame: Rect
    /// Size the content should be *laid out* at before the frame transform is applied.
    public var contentSize: Size
    /// Share of the content that falls outside the container (0...1).
    public var cropFraction: Double
    /// Share of the container left uncovered (0...1) i.e. black bars.
    public var barFraction: Double
}

public enum Preset: String, CaseIterable, Codable, Sendable {
    case portable, gaming, ultrawide, fullScreen, custom
    public var title: String {
        switch self {
        case .portable: return "Portable Monitor"
        case .gaming: return "Gaming"
        case .ultrawide: return "Ultrawide"
        case .fullScreen: return "Full Screen"
        case .custom: return "Custom"
        }
    }
    public var detail: String {
        switch self {
        case .portable: return "Auto scale tuned for 16:9 and 16:10 panels."
        case .gaming: return "Fills the panel, tolerating up to 20 % aspect mismatch (minor edge crop)."
        case .ultrawide: return "Lays content out at the full 21:9 / 32:9 width."
        case .fullScreen: return "Fills the whole display with no bars."
        case .custom: return "Keep your manual adjustments."
        }
    }
    public func apply(to current: ScalingSettings) -> ScalingSettings {
        var s = ScalingSettings()
        s.customAspect = current.customAspect
        switch self {
        case .portable: s.mode = .auto
        case .gaming: s.mode = .auto; s.autoTolerance = 1.20
        case .ultrawide, .fullScreen: s.mode = .fullScreen
        case .custom: return { var c = current; c.mode = .custom; return c }()
        }
        return s
    }
}

public enum ScalingEngine {
    /// Pure function: no UI, no platform dependencies.
    public static func layout(content source: Size, container: Size, settings: ScalingSettings) -> Layout {
        guard source.width > 0, source.height > 0, container.width > 0, container.height > 0 else {
            return Layout(frame: Rect(x: 0, y: 0, width: container.width, height: container.height),
                          contentSize: container, cropFraction: 0, barFraction: 0)
        }
        var content = source
        if let a = settings.customAspect { content = Size(source.height * a.value, source.height) }

        let fit = min(container.width / content.width, container.height / content.height)
        let cover = max(container.width / content.width, container.height / content.height)
        var layoutSize = content
        var w = content.width, h = content.height

        switch settings.mode {
        case .maintainAspect:
            w *= fit; h *= fit
        case .zoom:
            w *= cover; h *= cover
        case .stretch:
            w = container.width; h = container.height
        case .fullScreen:
            layoutSize = container; w = container.width; h = container.height
        case .auto:
            let mismatch = max(content.aspect, container.aspect) / min(content.aspect, container.aspect)
            let s = mismatch <= settings.autoTolerance ? cover : fit
            w *= s; h *= s
        case .custom:
            w *= fit * settings.scaleX * settings.zoom
            h *= fit * settings.scaleY * settings.zoom
        }

        let offX = settings.mode == .custom ? settings.offsetX * container.width : 0
        let offY = settings.mode == .custom ? settings.offsetY * container.height : 0
        let frame = Rect(x: (container.width - w) / 2 + offX, y: (container.height - h) / 2 + offY, width: w, height: h)
        let screen = Rect(x: 0, y: 0, width: container.width, height: container.height)
        let visible = frame.intersectionArea(with: screen)
        return Layout(frame: frame, contentSize: layoutSize,
                      cropFraction: frame.area > 0 ? max(0, 1 - visible / frame.area) : 0,
                      barFraction: max(0, 1 - visible / screen.area))
    }

    public static func recommended(for container: Size) -> ScalingSettings { ScalingSettings() }
}
