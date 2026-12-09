import AppKit
import XCTest
@testable import NanoMacVietKey

final class DirectCompositionTests: XCTestCase {
    func testAddressBarReplacesOnlyOwnedWordAndSelectedSuggestion() throws {
        let client = DirectField("prefix ")
        let engine = DirectComposition()
        try type("ti", engine: engine, client: client)
        client.suggest("cket")
        try type("e", engine: engine, client: client)
        client.suggest("m")
        try type("engs ", engine: engine, client: client)
        XCTAssertEqual(client.value, "prefix tiếng ")
        XCTAssertTrue(client.replacements.allSatisfy { $0.location >= "prefix ".count })
    }

    func testFocusDiscontinuityLeavesExistingTextUntouched() throws {
        let client = DirectField("đã có ")
        let engine = DirectComposition()
        try type("tie", engine: engine, client: client)
        client.selection = NSRange(location: 0, length: 0)
        try type("s", engine: engine, client: client)
        XCTAssertEqual(client.value, "sđã có tie")
        XCTAssertTrue(client.replacements.isEmpty)
    }

    func testUnsupportedSelectionNeverOverwritesUserText() throws {
        let client = DirectField("")
        let engine = DirectComposition()
        try type("tie", engine: engine, client: client)
        client.suggest("foo")
        let event = try key("e")
        XCTAssertFalse(engine.handle(event, client: client, settings: .init(), allowsSuggestion: false))
        XCTAssertTrue(client.replacements.isEmpty)
    }

    func testEnglishRestoreAndCapitalizationThroughDirectEditing() throws {
        let client = DirectField("")
        let engine = DirectComposition()
        let settings = TypingConfiguration(capitalizesSentences: true)
        try type("text expect user push sort. chaof banj! ", engine: engine, client: client, settings: settings)
        XCTAssertEqual(client.value, "text expect user push sort. Chào bạn! ")
    }

    func testCompatibilityProfiles() {
        XCTAssertTrue(Compatibility.usesDirectEditing(bundleID: "com.google.Chrome", role: "AXComboBox",
                                                        subrole: nil, roleDescription: nil))
        XCTAssertTrue(Compatibility.usesDirectEditing(bundleID: "com.google.Chrome", role: "AXTextField",
                                                        subrole: nil, roleDescription: "Address and search bar",
                                                        identifier: "view_1012"))
        XCTAssertTrue(Compatibility.usesDirectEditing(bundleID: "company.thebrowser.Browser", role: "AXTextField",
                                                        subrole: nil, roleDescription: nil))
        XCTAssertTrue(Compatibility.usesNativeDirectEditing("com.apple.Spotlight"))
        XCTAssertTrue(Compatibility.usesNativeDirectEditing("com.jetbrains.intellij"))
        XCTAssertTrue(Compatibility.usesNativeDirectEditing("com.openai.codex"))
        XCTAssertTrue(Compatibility.requiresDirectEditing("com.openai.codex"))
        XCTAssertFalse(Compatibility.requiresDirectEditing("com.google.Chrome"))
        XCTAssertTrue(Compatibility.isTerminal("com.mitchellh.ghostty"))
        XCTAssertFalse(Compatibility.usesDirectEditing(bundleID: "com.google.Chrome", role: "AXTextArea",
                                                         subrole: nil, roleDescription: nil))
    }

    private func type(_ text: String, engine: DirectComposition, client: DirectField,
                      settings: TypingConfiguration = .init()) throws {
        for letter in text {
            let event = try key(String(letter))
            if !engine.handle(event, client: client, settings: settings, allowsSuggestion: true) {
                client.type(String(letter))
            }
        }
    }

    private func key(_ text: String) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
                                      windowNumber: 0, context: nil, characters: text,
                                      charactersIgnoringModifiers: text, isARepeat: false, keyCode: 0))
    }
}

private final class DirectField: DirectTextClient {
    var value: String
    var selection: NSRange
    private(set) var replacements: [NSRange] = []

    init(_ value: String) {
        self.value = value
        selection = NSRange(location: value.utf16.count, length: 0)
    }

    func selectedRange() -> NSRange? { selection }

    func text(in range: NSRange) -> String? {
        Range(range, in: value).map { String(value[$0]) }
    }

    func replace(_ range: NSRange, with text: String) -> Bool {
        guard let bounds = Range(range, in: value) else { return false }
        replacements.append(range)
        value.replaceSubrange(bounds, with: text)
        selection = NSRange(location: range.location + text.utf16.count, length: 0)
        return true
    }

    func type(_ text: String) {
        value.replaceSubrange(Range(selection, in: value)!, with: text)
        selection = NSRange(location: selection.location + text.utf16.count, length: 0)
    }

    func suggest(_ text: String) {
        value.insert(contentsOf: text, at: value.endIndex)
        selection.length = text.utf16.count
    }
}
