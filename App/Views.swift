import SwiftUI
import ScalingEngine

struct RootTabs: View {
    var body: some View {
        TabView {
            DashboardView().tabItem { Label("Dashboard", systemImage: "rectangle.on.rectangle") }
            DisplaySettingsView().tabItem { Label("Display", systemImage: "slider.horizontal.3") }
            PresetsView().tabItem { Label("Presets", systemImage: "square.grid.2x2") }
        }
    }
}

private struct Card<C: View>: View {
    @ViewBuilder var content: C
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct Row: View {
    let k: String, v: String
    var body: some View { HStack { Text(k).foregroundStyle(.secondary); Spacer(); Text(v).fontWeight(.medium) } }
}

struct DashboardView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    HStack {
                        Circle().fill(m.displayInfo == nil ? Color.orange : Color.green).frame(width: 10, height: 10)
                        Text(m.displayInfo == nil ? "No external display" : "External display connected").font(.headline)
                    }
                    Row(k: "Resolution", v: m.displayInfo?.resolutionLabel ?? "—")
                    Row(k: "Aspect ratio", v: m.displayInfo?.aspectLabel ?? "—")
                    Row(k: "Refresh rate", v: m.displayInfo.map { "\($0.refreshRate) Hz" } ?? "—")
                    Row(k: "Scaling mode", v: m.settings.mode.title)
                    Toggle("Automatic scaling", isOn: Binding(get: { m.autoScale }, set: { m.setAutoScale($0) }))
                }
                Card {
                    Text("Cloud gaming").font(.headline)
                    Picker("Service", selection: $m.service) {
                        ForEach(CloudService.allCases) { Text($0.title).tag($0) }
                    }.onChange(of: m.service) { _ in m.serviceChanged() }
                    if m.service == .custom { TextField("https://", text: $m.customURL).textInputAutocapitalization(.never).keyboardType(.URL) }
                    Button(m.sessionActive ? "Stop session" : "Launch on external display") {
                        m.sessionActive ? m.stop() : m.launch()
                    }
                    .buttonStyle(.borderedProminent).disabled(m.displayInfo == nil)
                    Text("Scaling is saved separately for each monitor and service.").font(.footnote).foregroundStyle(.secondary)
                }
                Card {
                    Text("What this app can and can't do").font(.headline)
                    Text("It scales content rendered inside this app's own window on the external display, such as the cloud gaming page it opens. It cannot scale or reposition the system-wide iPhone mirror, other apps, or Safari. When this app isn't in the foreground, iOS mirrors the screen and this app has no control over it.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }.padding()
        }
    }
}

struct DisplaySettingsView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                LivePreview(container: m.containerSize, content: m.service.nativeSize, settings: m.settings)
                let l = ScalingEngine.layout(content: m.service.nativeSize, container: m.containerSize, settings: m.settings)
                Text(String(format: "Bars %.0f %%  ·  Cropped %.0f %%", l.barFraction * 100, l.cropFraction * 100))
                    .font(.footnote).foregroundStyle(.secondary)
                Card {
                    Text("Scaling mode").font(.headline)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))], spacing: 8) {
                        ForEach(ScalingMode.allCases, id: \.self) { mode in
                            Button { m.setMode(mode) } label: {
                                Text(mode.title).font(.footnote.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(m.settings.mode == mode ? Color.accentColor : Color.white.opacity(0.1),
                                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }.buttonStyle(.plain)
                        }
                    }
                    Text(m.settings.mode.detail).font(.footnote).foregroundStyle(.secondary)
                }
                Card {
                    Text("Manual adjustments").font(.headline)
                    slider("Horizontal scale", m.manual(\.scaleX), 0.5...2)
                    slider("Vertical scale", m.manual(\.scaleY), 0.5...2)
                    slider("Zoom", m.manual(\.zoom), 0.5...3)
                    slider("Horizontal position", m.manual(\.offsetX), -0.5...0.5)
                    slider("Vertical position", m.manual(\.offsetY), -0.5...0.5)
                    Picker("Content aspect", selection: Binding(get: { m.settings.customAspect }, set: { m.setAspect($0) })) {
                        Text("Source").tag(AspectRatio?.none)
                        ForEach(AspectRatio.all, id: \.self) { Text($0.label).tag(Optional($0)) }
                    }
                    Button("Reset to recommended", role: .destructive) { m.resetToRecommended() }
                }
            }.padding()
        }
    }
    private func slider(_ t: String, _ b: Binding<Double>, _ r: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            HStack { Text(t); Spacer(); Text(String(format: "%.2f", b.wrappedValue)).foregroundStyle(.secondary) }.font(.subheadline)
            Slider(value: b, in: r)
        }
    }
}

struct PresetsView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(Preset.allCases, id: \.self) { p in
                    Button { m.apply(p) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(p.title).font(.headline); Text(p.detail).font(.footnote).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if m.activePreset == p { Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint) }
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }.buttonStyle(.plain)
                }
            }.padding()
        }
    }
}

/// Live monitor preview driven by the same engine as the real display.
struct LivePreview: View {
    let container: Size, content: Size, settings: ScalingSettings
    var body: some View {
        GeometryReader { g in
            let area = Size(g.size.width, g.size.width / container.aspect)
            let f = ScalingEngine.layout(content: content, container: area, settings: settings).frame
            ZStack(alignment: .topLeading) {
                Color.black
                ZStack {
                    LinearGradient(colors: [.blue, .purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Rectangle().strokeBorder(.white, lineWidth: 3)
                    Circle().strokeBorder(.white.opacity(0.8), lineWidth: 2).padding(f.height * 0.1)
                    Text("TEST").font(.headline.bold()).foregroundStyle(.white)
                }
                .frame(width: f.width, height: f.height).offset(x: f.x, y: f.y)
            }
            .frame(width: area.width, height: area.height)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(.white.opacity(0.35), lineWidth: 3))
            .animation(.easeOut(duration: 0.2), value: settings)
        }
        .aspectRatio(container.aspect, contentMode: .fit)
    }
}
