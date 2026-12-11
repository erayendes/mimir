import XCTest
@testable import Mimir

final class WhatsNewTests: XCTestCase {
    func testParsesSectionsAndItems() {
        let parsed = WhatsNew.parse("\n#### Fixes\n\n- One\n- Two\n\n#### Empty\n")
        XCTAssertEqual(parsed, [WhatsNew.Section(title: "Fixes", items: ["One", "Two"])])
    }

    /// Entries written before the sections: each paragraph is an item.
    func testParagraphsWithoutASection() {
        XCTAssertEqual(WhatsNew.parse("**Bold.** Text.\n\nMore."),
                       [WhatsNew.Section(title: nil, items: ["**Bold.** Text.", "More."])])
    }

    func testDueOnlyForAStableVersionOverAnotherVersion() {
        XCTAssertTrue(WhatsNew.isDue(previous: "3.3 (100)", version: "3.3.1"))
        XCTAssertTrue(WhatsNew.isDue(previous: "3.3.1-beta.1 (200)", version: "3.3.1"))
        XCTAssertFalse(WhatsNew.isDue(previous: "3.3.1 (300)", version: "3.3.1"))
        XCTAssertFalse(WhatsNew.isDue(previous: "3.3 (100)", version: "3.3.1-beta.1"))
        XCTAssertFalse(WhatsNew.isDue(previous: nil, version: "3.3.1"))
    }
}
