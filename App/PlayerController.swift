import UIKit
import SwiftUI
import WebKit
import ScalingEngine

/// A WKWebView hosted in THIS app's external-display window. Browser-based cloud gaming runs here.
final class PlayerController {
    static let shared = PlayerController()
    let webView: WKWebView = {
        let c = WKWebViewConfiguration()
        c.allowsInlineMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        return WKWebView(frame: .zero, configuration: c)
    }()
    func load(_ url: URL) { webView.load(URLRequest(url: url)) }
    func stop() { webView.stopLoading(); webView.load(URLRequest(url: URL(string: "about:blank")!)) }
}

/// Applies an engine result to the web view with a GPU-composited Core Animation transform.
struct PlayerSurface: UIViewRepresentable {
    let webView: WKWebView
    let target: Rect
    let contentSize: Size

    func makeUIView(context: Context) -> UIView {
        let v = UIView(); v.clipsToBounds = true; v.backgroundColor = .black; v.addSubview(webView); return v
    }
    func updateUIView(_ v: UIView, context: Context) {
        if webView.superview !== v { v.addSubview(webView) }
        let c = contentSize, f = target
        UIView.animate(withDuration: 0.25, delay: 0, options: [.beginFromCurrentState, .curveEaseOut]) {
            webView.transform = .identity
            webView.bounds = CGRect(x: 0, y: 0, width: c.width, height: c.height)
            webView.center = CGPoint(x: f.midX, y: f.midY)
            webView.transform = CGAffineTransform(scaleX: f.width / c.width, y: f.height / c.height)
        }
    }
}
