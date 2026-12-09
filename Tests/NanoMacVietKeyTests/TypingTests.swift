import XCTest
import VietnameseCore
import NanoCore

final class TypingTests: XCTestCase {
    private func compose(_ keys: String, method: InputMethod = .telex, toneStyle: ToneStyle = .modern) -> String {
        var composer = VietnameseComposer(method: method, toneStyle: toneStyle)
        var result = ""
        for key in keys {
            if key == " " {
                result += composer.text + " "
                composer.reset()
            } else {
                composer.append(key)
            }
        }
        return result + composer.text
    }

    func testTelexAndVNIExamples() {
        XCTAssertEqual(compose("tieengs Vieetj"), "tiếng Việt")
        XCTAssertEqual(compose("tie6ng1 Vie6t5", method: .vni), "tiếng Việt")
    }

    func testLateAndReplacementTone() {
        XCTAssertEqual(compose("hoas", toneStyle: .traditional), "hóa")
        XCTAssertEqual(compose("hoasf", toneStyle: .traditional), "hòa")
        XCTAssertEqual(compose("hoa1", method: .vni, toneStyle: .traditional), "hóa")
        XCTAssertEqual(compose("hoa12", method: .vni, toneStyle: .traditional), "hòa")
    }

    func testLettersAndUppercase() {
        XCTAssertEqual(compose("ddawng"), "đăng")
        XCTAssertEqual(compose("DDawng"), "Đăng")
        XCTAssertEqual(compose("d9a8ng", method: .vni), "đăng")
    }

    func testCommonVietnameseWords() {
        let words = [
            "dduowngf": "đường", "truowngf": "trường", "nguowif": "người",
            "quyeern": "quyển", "tieengs": "tiếng", "chuyeenj": "chuyện",
            "gieengs": "giếng", "khoer": "khoẻ",
        ]
        for (keys, expected) in words {
            XCTAssertEqual(compose(keys), expected, "Keys: \(keys)")
        }
    }

    func testHornBeforeGlidesAndCodas() {
        XCTAssertEqual(compose("cuuws ruouwj thuwong"), "cứu rượu thương")
        XCTAssertEqual(compose("cuu71 ruou75 thu7ong", method: .vni), "cứu rượu thương")
    }

    func testRepeatedTelexKeysReturnLiteral() {
        XCTAssertEqual(compose("aaa"), "aa")
        XCTAssertEqual(compose("ass"), "as")
    }

    func testAutomaticRestorationCanBeDisabledIndependentlyOfEscape() {
        var composer = VietnameseComposer(restoresForeignWords: false)
        for key in "office" { composer.append(key) }
        XCTAssertNotEqual(composer.text, "office")
        XCTAssertTrue(composer.restoreLiteral())
        XCTAssertEqual(composer.text, "office")
    }

    func testQuickTelexChangesInitialPairsAndPreservesRawKeys() {
        var composer = VietnameseComposer(quickTelex: true)
        for key in "CCaof" { composer.append(key) }
        XCTAssertEqual(composer.text, "CHào")
        XCTAssertEqual(composer.replacementKey, "ccaof")
        XCTAssertTrue(composer.restoreLiteral())
        XCTAssertEqual(composer.text, "CCaof")

        var vni = VietnameseComposer(method: .vni, quickTelex: true)
        for key in "cc" { vni.append(key) }
        XCTAssertEqual(vni.text, "cc")
    }

    func testTonePlacementStyles() {
        var modern = VietnameseComposer(toneStyle: .modern)
        var traditional = VietnameseComposer(toneStyle: .traditional)
        for key in "hoaf" {
            modern.append(key)
            traditional.append(key)
        }
        XCTAssertEqual(modern.text, "hoà")
        XCTAssertEqual(traditional.text, "hòa")
    }

    func testBackspaceAndReset() {
        var composer = VietnameseComposer()
        for key in "tieengs" { composer.append(key) }
        composer.deleteBackward()
        XCTAssertEqual(composer.text, "tiến")
        composer.reset()
        XCTAssertEqual(composer.text, "")
        for key in "abc" { composer.append(key) }
        XCTAssertEqual(composer.text, "abc")
    }

    func testControlShiftChangesExactlyOnceOnRelease() {
        for controlFirst in [true, false] {
            var gesture = CtrlShiftGesture()
            let first: CtrlShiftGesture.Modifiers = controlFirst ? .control : .shift
            let last: CtrlShiftGesture.Modifiers = controlFirst ? .shift : .control
            for _ in 0..<100 {
                XCTAssertFalse(gesture.modifiersChanged(first))
                XCTAssertFalse(gesture.modifiersChanged([.control, .shift]))
                XCTAssertFalse(gesture.modifiersChanged(last))
                XCTAssertTrue(gesture.modifiersChanged([]))
                XCTAssertFalse(gesture.modifiersChanged([]))
            }
        }
    }

    func testThirdModifierAndOtherInputCancelGesture() {
        for extra: CtrlShiftGesture.Modifiers in [.option, .command, .function] {
            var gesture = CtrlShiftGesture()
            XCTAssertFalse(gesture.modifiersChanged(.control))
            XCTAssertFalse(gesture.modifiersChanged([.control, .shift]))
            XCTAssertFalse(gesture.modifiersChanged([.control, .shift, extra]))
            XCTAssertFalse(gesture.modifiersChanged([]))
        }
        var gesture = CtrlShiftGesture()
        XCTAssertFalse(gesture.modifiersChanged([.control, .shift]))
        gesture.interrupt()
        XCTAssertFalse(gesture.modifiersChanged([]))
    }

    func testResetDiscardsPartialGesture() {
        var gesture = CtrlShiftGesture()
        XCTAssertFalse(gesture.modifiersChanged([.control, .shift]))
        gesture.reset()
        XCTAssertFalse(gesture.modifiersChanged([]))
    }
}
