import CoreGraphics
import XCTest
@testable import MackeysCore

final class WindowFrameCalculatorTests: XCTestCase {
    private let visibleFrame = CGRect(x: 100, y: 50, width: 1200, height: 800)

    func testMaximizeUsesVisibleFrame() {
        XCTAssertEqual(WindowFrameCalculator.frame(for: .maximize, visibleFrame: visibleFrame), visibleFrame)
    }

    func testHalfScreenFrames() {
        XCTAssertEqual(WindowFrameCalculator.frame(for: .leftHalf, visibleFrame: visibleFrame), CGRect(x: 100, y: 50, width: 600, height: 800))
        XCTAssertEqual(WindowFrameCalculator.frame(for: .rightHalf, visibleFrame: visibleFrame), CGRect(x: 700, y: 50, width: 600, height: 800))
        XCTAssertEqual(WindowFrameCalculator.frame(for: .topHalf, visibleFrame: visibleFrame), CGRect(x: 100, y: 450, width: 1200, height: 400))
        XCTAssertEqual(WindowFrameCalculator.frame(for: .bottomHalf, visibleFrame: visibleFrame), CGRect(x: 100, y: 50, width: 1200, height: 400))
    }

    func testCenterUsesSeventyPercentOfVisibleFrame() {
        XCTAssertEqual(WindowFrameCalculator.frame(for: .center, visibleFrame: visibleFrame), CGRect(x: 280, y: 170, width: 840, height: 560))
    }
}

@MainActor
final class WindowActionPermissionTests: XCTestCase {
    func testMissingAccessibilityPermissionRequestsPermissionAndFailsClearly() {
        let permissionService = FakePermissionService(isAccessibilityGranted: false)
        let runner = WindowActionRunner(permissionService: permissionService)

        XCTAssertThrowsError(try runner.perform(.maximize)) { error in
            XCTAssertEqual(error as? WindowActionError, .accessibilityPermissionMissing)
        }
        XCTAssertTrue(permissionService.didRequestPermission)
    }
}

@MainActor
private final class FakePermissionService: PermissionChecking {
    var isAccessibilityGranted: Bool
    var didRequestPermission = false

    init(isAccessibilityGranted: Bool) {
        self.isAccessibilityGranted = isAccessibilityGranted
    }

    func requestAccessibilityPermission() {
        didRequestPermission = true
    }
}
