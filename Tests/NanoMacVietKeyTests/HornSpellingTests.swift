import VietnameseCore
import XCTest

final class HornSpellingTests: XCTestCase {
    func testOpenUoUsesTheSecondVowelForTheHornAndTone() {
        for style in ToneStyle.allCases {
            XCTAssertEqual(compose("thuowr", style: style), "thuở")
            XCTAssertEqual(compose("Thuorw", style: style), "Thuở")
            XCTAssertEqual(compose("THUOWR", style: style), "THUỞ")
            XCTAssertEqual(compose("thuo73", method: .vni, style: style), "thuở")
            XCTAssertEqual(compose("Thuo37", method: .vni, style: style), "Thuở")
        }

        XCTAssertEqual(compose("huow"), "huơ")
        XCTAssertEqual(compose("khuow"), "khuơ")
        XCTAssertEqual(compose("quowr"), "quở")
        XCTAssertEqual(compose("thuoww"), "thuow")
    }

    func testClosedUoAndUaKeepTheirVietnameseSpelling() {
        XCTAssertEqual(compose("thuowng"), "thương")
        XCTAssertEqual(compose("thuowngr"), "thưởng")
        XCTAssertEqual(compose("thuowrng"), "thưởng")
        XCTAssertEqual(compose("thuo7ng3", method: .vni), "thưởng")
        XCTAssertEqual(compose("thuwar"), "thửa")
        XCTAssertEqual(compose("thu7a3", method: .vni), "thửa")
    }

    func testRemovingAndRetypingTheCodaChangesTheHornPresentation() {
        var composer = VietnameseComposer()
        for key in "thuowngr" { composer.append(key) }
        composer.deleteBackward()
        composer.deleteBackward()
        XCTAssertEqual(composer.text, "thuở")
        composer.append("n")
        composer.append("g")
        XCTAssertEqual(composer.text, "thưởng")
    }

    private func compose(_ keys: String, method: InputMethod = .telex, style: ToneStyle = .modern) -> String {
        var composer = VietnameseComposer(method: method, toneStyle: style)
        for key in keys { composer.append(key) }
        return composer.text
    }
}
