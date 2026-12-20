import SwiftUI
import Combine
import ScalingEngine

enum CloudService: String, CaseIterable, Codable, Identifiable {
    case xcloud, geforceNow, luna, custom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .xcloud: return "Xbox Cloud Gaming"
        case .geforceNow: return "GeForce NOW"
        case .luna: return "Amazon Luna"
        case .custom: return "Custom URL"
        }
    }
    var url: URL? {
        switch self {
        case .xcloud: return URL(string: "https://www.xbox.com/play")
        case .geforceNow: return URL(string: "https://play.geforcenow.com")
        case .luna: return URL(string: "https://luna.amazon.com")
        case .custom: return nil
        }
    }
    /// Logical size the page is laid out at in non-Full-Screen modes (streams are 16:9).
    var nativeSize: Size { Size(1920, 1080) }
}

struct SavedProfile: Codable { var settings: ScalingSettings; var autoScale: Bool }

final class AppModel: ObservableObject {
    static let shared = AppModel()
    let display = DisplayManager.shared
    let player = PlayerController.shared

    @Published var settings = ScalingSettings()
    @Published var autoScale = true
    @Published var service: CloudService = .xcloud
    @Published var customURL = "https://"
    @Published var sessionActive = false
    @Published var activePreset: Preset = .portable
    @Published var displayInfo: DisplayInfo?

    private var profiles: [String: SavedProfile]
    private var bag = Set<AnyCancellable>()
    private let defaultsKey = "profiles.v1"

    init() {
        if let d = UserDefaults.standard.data(forKey: defaultsKey),
           let p = try? JSONDecoder().decode([String: SavedProfile].self, from: d) { profiles = p } else { profiles = [:] }
        display.$info.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] in
            self?.displayInfo = $0; self?.loadProfile()
        }.store(in: &bag)
    }

    var containerSize: Size { displayInfo?.pointSize ?? Size(1920, 1080) }
    private var profileKey: String? { displayInfo.map { "\($0.key)|\(service.rawValue)" } }

    // MARK: Profiles (remembered per monitor + per service)
    func loadProfile() {
        if let k = profileKey, let p = profiles[k] { settings = p.settings; autoScale = p.autoScale }
        else { resetToRecommended() }
    }
    func persist() {
        guard let k = profileKey else { return }
        profiles[k] = SavedProfile(settings: settings, autoScale: autoScale)
        if let d = try? JSONEncoder().encode(profiles) { UserDefaults.standard.set(d, forKey: defaultsKey) }
    }
    func serviceChanged() { loadProfile() }

    // MARK: Editing
    func resetToRecommended() {
        settings = ScalingEngine.recommended(for: containerSize); autoScale = true; activePreset = .portable; persist()
    }
    func setMode(_ m: ScalingMode) { settings.mode = m; autoScale = (m == .auto); persist() }
    func setAutoScale(_ on: Bool) {
        autoScale = on
        if on { settings.mode = .auto } else if settings.mode == .auto { settings.mode = .maintainAspect }
        persist()
    }
    func apply(_ p: Preset) { settings = p.apply(to: settings); activePreset = p; autoScale = settings.mode == .auto; persist() }
    /// Slider binding: touching any manual control switches to Custom mode.
    func manual(_ kp: WritableKeyPath<ScalingSettings, Double>) -> Binding<Double> {
        Binding(get: { self.settings[keyPath: kp] }, set: {
            self.settings[keyPath: kp] = $0; self.settings.mode = .custom; self.autoScale = false
            self.activePreset = .custom; self.persist()
        })
    }
    func setAspect(_ a: AspectRatio?) { settings.customAspect = a; persist() }

    // MARK: Session
    func launch() {
        let url = service == .custom ? URL(string: customURL) : service.url
        guard let url, displayInfo != nil else { return }
        player.load(url); sessionActive = true
    }
    func stop() { player.stop(); sessionActive = false }
}
