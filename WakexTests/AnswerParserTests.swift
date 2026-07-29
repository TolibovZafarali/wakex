import XCTest
@testable import Wakex

final class AnswerParserTests: XCTestCase {
    func testAcceptsSignedWholeNumbers() {
        XCTAssertEqual(AnswerParser.parse("7"), 7)
        XCTAssertEqual(AnswerParser.parse("-20"), -20)
        XCTAssertEqual(AnswerParser.parse("+20"), 20)
        XCTAssertEqual(AnswerParser.parse("  007  "), 7)
    }

    func testRejectsMalformedAnswers() {
        XCTAssertNil(AnswerParser.parse(""))
        XCTAssertNil(AnswerParser.parse("-"))
        XCTAssertNil(AnswerParser.parse("3.5"))
        XCTAssertNil(AnswerParser.parse("1-2"))
        XCTAssertNil(AnswerParser.parse("x = 7"))
    }
}
