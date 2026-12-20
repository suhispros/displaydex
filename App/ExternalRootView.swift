import SwiftUI
import ScalingEngine

/// What appears on the monitor. The external scene is non-interactive: control it from the phone.
struct ExternalRootView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        GeometryReader { geo in
            let container = Size(geo.size.width, geo.size.height)
            ZStack {
                LinearGradient(colors: [Color(red: 0.05, green: 0.06, blue: 0.12), Color(red: 0.11, green: 0.08, blue: 0.2)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                desktop
                if model.sessionActive {
                    PlayerSurface(webView: model.player.webView,
                                  layout: ScalingEngine.layout(content: model.service.nativeSize, container: container, settings: model.settings))
                }
            }
        }
        .ignoresSafeArea().preferredColorScheme(.dark)
    }

    private var desktop: some View {
        VStack(spacing: 18) {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                Text(ctx.date, style: .time).font(.system(size: 88, weight: .thin, design: .rounded))
            }
            if let i = model.displayInfo {
                HStack(spacing: 10) {
                    chip(i.resolutionLabel); chip("\(i.refreshRate) Hz"); chip(i.aspectLabel); chip(model.settings.mode.title)
                }
            }
            Text("Launch a cloud gaming session from your iPhone").foregroundStyle(.secondary)
        }.foregroundStyle(.white)
    }
    private func chip(_ t: String) -> some View {
        Text(t).font(.callout.weight(.medium)).padding(.horizontal, 14).padding(.vertical, 7)
            .background(.white.opacity(0.1), in: Capsule())
    }
}
