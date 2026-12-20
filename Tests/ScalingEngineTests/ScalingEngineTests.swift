import XCTest
@testable import ScalingEngine

final class ScalingEngineTests: XCTestCase {
    func testClassify() {
        XCTAssertEqual(AspectRatio.classify(Size(1920, 1080)), .r16x9)
        XCTAssertEqual(AspectRatio.classify(Size(2560, 1600)), .r16x10)
        XCTAssertEqual(AspectRatio.classify(Size(3440, 1440)), .r21x9)
        XCTAssertNil(AspectRatio.classify(Size(1000, 1700)))
    }
    func testMaintainHasBarsZoomHasCrop() {
        var s = ScalingSettings(); s.mode = .maintainAspect
        let fit = ScalingEngine.layout(content: Size(1920, 1080), container: Size(2560, 1600), settings: s)
        XCTAssertGreaterThan(fit.barFraction, 0); XCTAssertEqual(fit.cropFraction, 0, accuracy: 1e-9)
        s.mode = .zoom
        let zoom = ScalingEngine.layout(content: Size(1920, 1080), container: Size(2560, 1600), settings: s)
        XCTAssertEqual(zoom.barFraction, 0, accuracy: 1e-9); XCTAssertGreaterThan(zoom.cropFraction, 0)
    }
    func testAutoFillsSmallMismatchAndFitsLarge() {
        let s = ScalingSettings()
        XCTAssertEqual(ScalingEngine.layout(content: Size(1920, 1080), container: Size(1920, 1200), settings: s).barFraction, 0, accuracy: 1e-9)
        XCTAssertGreaterThan(ScalingEngine.layout(content: Size(1920, 1080), container: Size(3440, 1440), settings: s).barFraction, 0)
    }
    func testFullScreenRelayoutsAtDisplaySize() {
        var s = ScalingSettings(); s.mode = .fullScreen
        let l = ScalingEngine.layout(content: Size(1920, 1080), container: Size(3440, 1440), settings: s)
        XCTAssertEqual(l.contentSize, Size(3440, 1440)); XCTAssertEqual(l.barFraction, 0, accuracy: 1e-9)
    }
}
