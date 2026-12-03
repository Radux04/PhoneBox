import XCTest
@testable import PhoneBoxKit

final class ScreenFollowTests: XCTestCase {
    private func state(_ off: Bool) -> Data { Data("{\"screenOff\":\(off)}".utf8) }

    func testFollowsTheComputer() {
        var follow = ScreenFollow()
        follow.update(state(true))
        XCTAssertFalse(follow.dark) // opened while the computer sleeps
        follow.update(state(false))
        XCTAssertTrue(follow.holdsAwake)
        follow.update(state(true))
        XCTAssertTrue(follow.dark)
        XCTAssertFalse(follow.holdsAwake)
        follow.update(nil) // the Mac itself went to sleep
        XCTAssertTrue(follow.dark)
        follow.uncover()
        follow.update(state(true))
        XCTAssertFalse(follow.dark)
        follow.update(state(false))
        follow.update(Data("{}".utf8))
        XCTAssertFalse(follow.holdsAwake) // the setting is off
    }
}
