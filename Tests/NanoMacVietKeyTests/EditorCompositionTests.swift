import AppKit
import Carbon
import XCTest
@testable import NanoMacVietKey

final class EditorCompositionTests: XCTestCase {
    func testMixedSentenceKeepsEarlierTextAndCommitsPunctuationOnce() throws {
        for reportsRanges in [true, false] {
            let client = RecordingClient(prefix: "Đoạn trước. ", reportsRanges: reportsRanges)
            let composition = EditorComposition()
            try type("vis duj Windows, Office!", into: composition, client: client)
            composition.finish(in: client)
            XCTAssertEqual(client.document, "Đoạn trước. ví dụ Windows, Office!")
            XCTAssertEqual(client.insertions, ["ví ", "dụ ", "Windows,", "Office!"])
            XCTAssertEqual(client.passthrough, [" "])
        }
    }

    func testReturnCommitsBeforeNativeEventAndIgnoresReentrantCommit() throws {
        let client = RecordingClient(prefix: "Ghi chú: ", reportsRanges: false)
        let composition = EditorComposition()
        client.onInsert = { [weak client] in
            if let client { composition.finish(in: client) }
        }
        try type("tieengs", into: composition, client: client)
        let enter = try event("\r", keyCode: UInt16(kVK_Return))

        XCTAssertFalse(composition.handle(enter, client: client, settings: TypingConfiguration()))
        XCTAssertEqual(client.document, "Ghi chú: tiếng")
        client.passRaw("\r")
        composition.finish(in: client)
        XCTAssertEqual(client.document, "Ghi chú: tiếng\r")
        XCTAssertEqual(client.insertions, ["tiếng"])
        XCTAssertEqual(client.passthrough, ["\r"])
    }

    func testClearingPrivateStateDoesNotDeleteVisibleMarkedText() throws {
        let client = RecordingClient(prefix: "Ghi chú: ", reportsRanges: true)
        let composition = EditorComposition()
        try type("vis", into: composition, client: client)
        XCTAssertEqual(client.marked, "ví")
        composition.abandon()
        composition.finish(in: client)
        XCTAssertEqual(client.marked, "ví")
        XCTAssertTrue(client.insertions.isEmpty)
        XCTAssertEqual(client.document, "Ghi chú: ")
    }

    func testRangeBlindClientPassesInputAfterAbandoningAVisibleMark() throws {
        let client = RecordingClient(prefix: "Ghi chú: ", reportsRanges: false)
        let composition = EditorComposition()
        try type("vis", into: composition, client: client)
        composition.abandon()
        XCTAssertFalse(composition.handle(try event("W"), client: client, settings: TypingConfiguration()))
        XCTAssertEqual(client.marked, "ví")
        client.resolveMarkAndPass("W")
        try type("in ", into: composition, client: client)
        XCTAssertEqual(client.document, "Ghi chú: víWin ")
        XCTAssertTrue(client.insertions.isEmpty)

        try type("duj ", into: composition, client: client)
        XCTAssertEqual(client.document, "Ghi chú: víWin dụ ")
        XCTAssertEqual(client.insertions, ["dụ "])
    }

    func testSwitchingToEnglishCommitsAndPassesTheNextKey() throws {
        let client = RecordingClient(prefix: "", reportsRanges: false)
        let composition = EditorComposition()
        try type("vis", into: composition, client: client)
        let english = TypingConfiguration(isVietnamese: false)
        let nextKey = try event("s")
        XCTAssertFalse(composition.handle(nextKey, client: client, settings: english))
        client.passRaw("s")
        XCTAssertEqual(client.document, "vís")
        XCTAssertEqual(client.insertions, ["ví"])
    }

    func testEscapeRestoresAWordAndLeavesUnrelatedEscapeAvailable() throws {
        let client = RecordingClient(prefix: "", reportsRanges: true)
        let composition = EditorComposition()
        let escape = try event("\u{1B}", keyCode: UInt16(kVK_Escape))
        XCTAssertFalse(composition.handle(escape, client: client, settings: TypingConfiguration()))
        try type("tieengs", into: composition, client: client)
        XCTAssertTrue(composition.handle(escape, client: client, settings: TypingConfiguration()))
        try type("s.", into: composition, client: client)
        XCTAssertEqual(client.document, "tieengss.")
        XCTAssertEqual(client.insertions, ["tieengss."])
    }

    func testReplacementMatchesRawTelexKeysOnlyOnSpace() throws {
        let composition = EditorComposition()
        let client = RecordingClient(prefix: "Thử: ", reportsRanges: true)
        let settings = TypingConfiguration(replacements: ["as": "ánh sáng"])
        try type("as, AS ", into: composition, client: client, settings: settings)
        try type("as", into: composition, client: client, settings: settings)
        let escape = try event("\u{1B}", keyCode: UInt16(kVK_Escape))
        XCTAssertTrue(composition.handle(escape, client: client, settings: settings))
        try type(" ", into: composition, client: client, settings: settings)
        XCTAssertEqual(client.document, "Thử: á, ánh sáng as ")
    }

    func testEmptyMarkAtCaretDoesNotPreventVietnameseComposition() throws {
        let client = RecordingClient(prefix: "Thử: ", reportsRanges: true, reportsEmptyMark: true)
        try type("tieengs Vieetj ", into: EditorComposition(), client: client)
        XCTAssertEqual(client.document, "Thử: tiếng Việt ")
    }

    func testWholeMarkedWordSelectionKeepsVietnameseComposition() throws {
        let client = RecordingClient(prefix: "Thử: ", reportsRanges: true, selectsWholeMark: true)
        try type("tieengs Vieetj ", into: EditorComposition(), client: client)
        XCTAssertEqual(client.document, "Thử: tiếng Việt ")
        XCTAssertEqual(client.insertions, ["tiếng ", "Việt "])
        XCTAssertTrue(client.passthrough.isEmpty)
    }

    private func type(_ keys: String, into composition: EditorComposition, client: RecordingClient,
                      settings: TypingConfiguration = TypingConfiguration()) throws {
        for key in keys {
            let value = String(key)
            let keyEvent = try event(value)
            if !composition.handle(keyEvent, client: client, settings: settings) {
                client.passRaw(value)
            }
        }
    }

    private func event(_ characters: String, keyCode: UInt16 = UInt16(kVK_ANSI_A)) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
            context: nil, characters: characters, charactersIgnoringModifiers: characters,
            isARepeat: false, keyCode: keyCode
        ))
    }
}

private final class RecordingClient: CompositionTextClient {
    private let reportsRanges: Bool
    private let reportsEmptyMark: Bool
    private let selectsWholeMark: Bool
    private let unknown = NSRange(location: NSNotFound, length: 0)
    private(set) var document: String
    private(set) var marked = ""
    private(set) var insertions: [String] = []
    private(set) var passthrough: [String] = []
    var onInsert: (() -> Void)?

    init(prefix: String, reportsRanges: Bool, reportsEmptyMark: Bool = false, selectsWholeMark: Bool = false) {
        document = prefix
        self.reportsRanges = reportsRanges
        self.reportsEmptyMark = reportsEmptyMark
        self.selectsWholeMark = selectsWholeMark
    }

    func markedRange() -> NSRange {
        guard reportsRanges else { return unknown }
        if marked.isEmpty {
            return reportsEmptyMark ? selectedRange() : unknown
        }
        return NSRange(location: document.utf16.count, length: marked.utf16.count)
    }

    func selectedRange() -> NSRange {
        guard reportsRanges else { return unknown }
        if selectsWholeMark && !marked.isEmpty { return markedRange() }
        return NSRange(location: document.utf16.count + marked.utf16.count, length: 0)
    }

    func setMarkedText(_ text: String, caret: Int) {
        XCTAssertEqual(caret, text.utf16.count)
        marked = text
    }

    func insertText(_ text: String) {
        marked = ""
        document += text
        insertions.append(text)
        onInsert?()
    }

    func passRaw(_ text: String) {
        XCTAssertEqual(marked, "")
        document += text
        passthrough.append(text)
    }

    func resolveMarkAndPass(_ text: String) {
        document += marked
        marked = ""
        passRaw(text)
    }
}
