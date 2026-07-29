import XCTest
@testable import Wakex

final class RationalTests: XCTestCase {
    func testNormalizesSignsAndCommonFactors() {
        XCTAssertEqual(Rational(6, -8), Rational(-3, 4))
        XCTAssertEqual(Rational(-6, -8), Rational(3, 4))
        XCTAssertEqual(Rational(0, 9), Rational(0, 1))
    }

    func testArithmeticStaysExact() {
        XCTAssertEqual(Rational(3, 4) + Rational(2, 3), Rational(17, 12))
        XCTAssertEqual(Rational(3, 4) - Rational(2, 3), Rational(1, 12))
        XCTAssertEqual(Rational(3, 4) * Rational(2, 3), Rational(1, 2))
        XCTAssertEqual(Rational(3, 4) / Rational(2, 3), Rational(9, 8))
    }
}
