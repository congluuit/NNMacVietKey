import VietnameseCore
import XCTest

final class MixedLanguageTests: XCTestCase {
    func testTelexPreservesCompletedWordsAndOriginalEnglishCase() {
        XCTAssertEqual(compose("vis duj WinDowS, OFFICE!\nTooi test.", method: .telex),
                       "ví dụ WinDowS, OFFICE!\nTôi test.")
    }

    func testVNIRecognizesLiteralEnglishAndKeepsVietnameseMarks() {
        XCTAssertEqual(compose("vi1 du5 windows\nCore7, a1lice; tie6ng1 Vie6t5.", method: .vni),
                       "ví dụ windows\nCore7, a1lice; tiếng Việt.")
    }

    func testChatTermsAndUnlistedSpellingRestoreConsumedKeys() {
        XCTAssertEqual(compose("Message, tests, Search! Exemplify. Users.", method: .telex),
                       "Message, tests, Search! Exemplify. Users.")
    }

    func testAmbiguousShortTokensAndRepeatedVietnameseModifiers() {
        XCTAssertEqual(compose("as is if us ass aaa tets", method: .telex),
                       "á í ì ú as aa tét")
        XCTAssertEqual(compose("a1 i5 a11", method: .vni), "á ị a1")
    }

    func testBackspaceEditsTheVisibleToken() {
        var composer = VietnameseComposer()
        for key in "Office" { composer.append(key) }
        composer.deleteBackward()
        XCTAssertEqual(composer.text, "Offic")
        for key in "es" { composer.append(key) }
        XCTAssertEqual(composer.text, "Offices")

        composer.reset()
        for key in "tieengs" { composer.append(key) }
        composer.deleteBackward()
        XCTAssertEqual(composer.text, "tiến")
        composer.append("g")
        XCTAssertEqual(composer.text, "tiếng")
    }

    func testManualLiteralRecoveryIsLimitedToTheCurrentToken() {
        var composer = VietnameseComposer()
        for key in "as" { composer.append(key) }
        XCTAssertEqual(composer.text, "á")
        XCTAssertTrue(composer.restoreLiteral())
        composer.append("s")
        XCTAssertEqual(composer.text, "ass")
        XCTAssertFalse(composer.restoreLiteral())

        composer.reset()
        for key in "as" { composer.append(key) }
        XCTAssertEqual(composer.text, "á")

        var vni = VietnameseComposer(method: .vni)
        for key in "i5" { vni.append(key) }
        XCTAssertEqual(vni.text, "ị")
        XCTAssertTrue(vni.restoreLiteral())
        XCTAssertEqual(vni.text, "i5")
    }

    private func compose(_ input: String, method: InputMethod) -> String {
        var composer = VietnameseComposer(method: method)
        var committed = ""
        for key in input {
            if key.isASCII && (key.isLetter || (method == .vni && key.isNumber && !composer.text.isEmpty)) {
                composer.append(key)
            } else {
                committed += composer.text
                committed.append(key)
                composer.reset()
            }
        }
        return committed + composer.text
    }
}
