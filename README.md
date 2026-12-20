# DisplayDeX: external display scaling for iPhone (iOS 16+)

## Windows workflow
- **ScalingEngine** (`Sources/`, `Tests/`) is pure Swift with no UIKit. Edit in VS Code and run `swift test` with the Swift for Windows toolchain.
- **App/** (SwiftUI + WKWebView) needs Apple's SDK to compile. Push to GitHub: the included Actions workflow builds it on a macOS runner (XcodeGen generates the Xcode project from `project.yml`).
- To run on a real iPhone you need an Apple Developer account; add signing secrets to CI (or use Codemagic/EAS-style cloud Macs) and distribute via TestFlight.

## Architecture
| Module | Role |
|---|---|
| ScalingEngine | Modes, aspect detection, presets, `layout()` math. UI-free. |
| DisplayManager | Receives the external UIWindowScene, reads resolution/Hz from UIScreen, hosts the window. |
| AppModel | State + per-monitor/per-service profiles (UserDefaults). |
| PlayerController/PlayerSurface | WKWebView whose frame is driven by engine output via a Core Animation transform. |
| Views / ExternalRootView | Phone UI (Dashboard, Display, Presets) and the DeX-style desktop on the monitor. |

## Honest limits
- **Two different things:** (1) scaling content rendered *inside this app's external-display window* (supported, what this app does); (2) scaling the *whole iPhone external output* / mirroring (controlled by iOS; no public API; not possible).
- The app cannot control other apps, Safari, or the Xbox/GeForce NOW native apps. Only pages it loads in its own web view.
- iOS only gives an app an external scene while it is foreground with a display attached. Otherwise the system mirrors.
- The external scene is non-interactive (no touch): control it from the phone. Controllers work via the browser Gamepad API if the service supports it in WKWebView.
- Xbox Cloud Gaming / GeForce NOW may restrict embedded web views or require Safari; this is unverified. Test early.
- Metal: scaling uses Core Animation's GPU compositor. Metal/AVSampleBufferDisplayLayer only becomes relevant for a native video pipeline. It isn't needed here.
- Refresh rate comes from `UIScreen.maximumFramesPerSecond`, which may not match the monitor's actual mode.
- Full Screen mode relayouts the page at display size; stream video itself keeps its own aspect, so bars inside a 16:9 stream on 21:9 remain unless you use Zoom/Stretch.
- **Not compiled or tested on hardware.** Expect small build fixes on first CI run.
