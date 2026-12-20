import UIKit
import SwiftUI
import ScalingEngine

/// Owns the external window and reports what UIKit says about the screen.
final class DisplayManager: ObservableObject {
    static let shared = DisplayManager()
    @Published private(set) var info: DisplayInfo?
    private var window: UIWindow?
    private weak var scene: UIWindowScene?
    private var observer: NSObjectProtocol?

    func attach(_ scene: UIWindowScene) {
        self.scene = scene
        let w = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: ExternalRootView().environmentObject(AppModel.shared))
        host.view.backgroundColor = .black
        w.rootViewController = host
        w.isHidden = false
        window = w
        observer = NotificationCenter.default.addObserver(forName: UIScreen.modeDidChangeNotification,
                                                          object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        refresh()
    }

    func detach() {
        if let o = observer { NotificationCenter.default.removeObserver(o) }
        window?.isHidden = true; window = nil; scene = nil; info = nil
        PlayerController.shared.stop()
    }

    private func refresh() {
        guard let s = scene?.screen else { return }
        info = DisplayInfo(pixelSize: Size(Double(s.nativeBounds.width), Double(s.nativeBounds.height)),
                           pointSize: Size(Double(s.bounds.width), Double(s.bounds.height)),
                           refreshRate: s.maximumFramesPerSecond)
    }
}
