import SwiftUI
import UIKit
import ScalingEngine

@main
struct DisplayDeXApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        WindowGroup {
            RootTabs().environmentObject(AppModel.shared).preferredColorScheme(.dark)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if session.role == .windowExternalDisplayNonInteractive {
            let c = UISceneConfiguration(name: "External", sessionRole: session.role)
            c.delegateClass = ExternalSceneDelegate.self
            return c
        }
        return UISceneConfiguration(name: "Default", sessionRole: session.role)
    }
}

/// iOS hands the app this scene ONLY while the app is in the foreground with a display attached.
final class ExternalSceneDelegate: UIResponder, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let ws = scene as? UIWindowScene else { return }
        DisplayManager.shared.attach(ws)
    }
    func sceneDidDisconnect(_ scene: UIScene) { DisplayManager.shared.detach() }
}
