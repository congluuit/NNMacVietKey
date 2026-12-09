import Foundation
import XCTest
@testable import NanoMacVietKey

final class FinderCutStateTests: XCTestCase {
    func testFinderFileReferenceResolvesToTheSamePathAsClipboard() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("Tệp thử.txt")
        try Data().write(to: file)

        let reference = try XCTUnwrap((file as NSURL).perform(NSSelectorFromString("fileReferenceURL"))?
            .takeUnretainedValue() as? NSURL)
        XCTAssertTrue(reference.isFileReferenceURL())
        let resolved = try XCTUnwrap(FinderFileView.pathURL(for: reference))
        XCTAssertEqual(resolved.resolvingSymlinksInPath(), file.resolvingSymlinksInPath())
        XCTAssertEqual(FinderFileView.pathURL(for: resolved as NSURL), resolved)
    }

    private let a = URL(fileURLWithPath: "/tmp/nano-test-a")
    private let b = URL(fileURLWithPath: "/tmp/nano-test-b")

    func testFileSelectionRequiresDistinctLocalFileURLs() {
        XCTAssertNil(FinderCutState.FileURLs([]))
        XCTAssertNil(FinderCutState.FileURLs([a, a]))
        XCTAssertNil(FinderCutState.FileURLs([URL(string: "https://example.com/file")!]))
        XCTAssertNil(FinderCutState.FileURLs([URL(string: "file://remote/tmp/foo")!]))
        XCTAssertNil(FinderCutState.FileURLs([URL(string: "file:///tmp/%2Ffoo")!]))
        XCTAssertEqual(FinderCutState.FileURLs([a, b]), FinderCutState.FileURLs([b, a]))
    }

    func testClipboardMustChangeAndMatchSelectionBeforeReady() {
        var state = FinderCutState()
        let selection = FinderCutState.FileURLs([a, b])!
        let id = state.begin(selection)
        state.recordClipboardBaseline(42, for: id)
        XCTAssertFalse(state.confirm(selection, generation: 42, for: id))
        XCTAssertFalse(state.confirm(FinderCutState.FileURLs([a]), generation: 43, for: id))
        XCTAssertEqual(state.phase, .waiting)
        XCTAssertTrue(state.confirm(FinderCutState.FileURLs([b, a]), generation: 43, for: id))
        XCTAssertEqual(state.phase, .ready)
    }

    func testConsumeRequiresSameClipboardAndOnlySucceedsOnce() {
        var state = FinderCutState()
        let selection = FinderCutState.FileURLs([a])!
        let id = state.begin(selection)
        state.recordClipboardBaseline(7, for: id)
        XCTAssertTrue(state.confirm(selection, generation: 8, for: id))
        XCTAssertTrue(state.consume(selection, generation: 8, for: id))
        XCTAssertEqual(state.phase, .idle)
        XCTAssertFalse(state.consume(selection, generation: 8, for: id))
    }

    func testChangedClipboardInvalidatesReadyState() {
        for changedFiles in [false, true] {
            var state = FinderCutState()
            let selection = FinderCutState.FileURLs([a])!
            let id = state.begin(selection)
            state.recordClipboardBaseline(7, for: id)
            XCTAssertTrue(state.confirm(selection, generation: 8, for: id))
            let files = changedFiles ? FinderCutState.FileURLs([b]) : selection
            let generation = changedFiles ? 8 : 9
            XCTAssertFalse(state.consume(files, generation: generation, for: id))
            XCTAssertEqual(state.phase, .idle)
        }
    }

    func testOldAsyncResultCannotOverwriteNewRequest() {
        var state = FinderCutState()
        let first = FinderCutState.FileURLs([a])!
        let second = FinderCutState.FileURLs([b])!
        let oldID = state.begin(first)
        state.recordClipboardBaseline(1, for: oldID)
        let newID = state.begin(second)
        state.recordClipboardBaseline(2, for: newID)
        XCTAssertFalse(state.confirm(first, generation: 3, for: oldID))
        XCTAssertFalse(state.consume(first, generation: 3, for: oldID))
        XCTAssertEqual(state.phase, .waiting)
        XCTAssertTrue(state.confirm(second, generation: 3, for: newID))
    }

    func testResetCancelsPendingRequestAndRejectsLateConfirmation() {
        var state = FinderCutState()
        let selection = FinderCutState.FileURLs([a])!
        let id = state.begin(selection)
        state.recordClipboardBaseline(1, for: id)
        state.reset()
        XCTAssertEqual(state.phase, .idle)
        XCTAssertFalse(state.confirm(selection, generation: 2, for: id))
        XCTAssertFalse(state.consume(selection, generation: 2, for: id))
    }
}
