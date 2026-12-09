import Foundation
import XCTest
@testable import NanoMacVietKey

final class MarkedTextOwnershipTests: XCTestCase {
    private let unavailable = NSRange(location: NSNotFound, length: NSNotFound)

    func testClientWithoutRangesKeepsItsImplicitComposition() {
        var ownership = MarkedTextOwnership(selection: unavailable)
        for length in [1, 2, 4] {
            XCTAssertTrue(ownership.stillOwns(marked: unavailable, selected: unavailable, textLength: length))
        }
    }

    func testConfirmedRangeCannotBeReplacedAfterClientCommitsIt() {
        var ownership = MarkedTextOwnership(selection: NSRange(location: 10, length: 0))
        let marked = NSRange(location: 10, length: 3)
        let end = NSRange(location: 13, length: 0)
        XCTAssertTrue(ownership.stillOwns(marked: marked, selected: end, textLength: 3))
        XCTAssertFalse(ownership.stillOwns(marked: unavailable, selected: end, textLength: 3))
    }

    func testUserSelectionCannotBeReplacedByAnOlderComposition() {
        var ownership = MarkedTextOwnership(selection: NSRange(location: 10, length: 0))
        let changedSelection = NSRange(location: 17, length: 1)
        XCTAssertFalse(ownership.stillOwns(marked: unavailable, selected: changedSelection, textLength: 3))
        XCTAssertFalse(ownership.stillOwns(
            marked: NSRange(location: 10, length: 3), selected: changedSelection, textLength: 3
        ))
    }
}
