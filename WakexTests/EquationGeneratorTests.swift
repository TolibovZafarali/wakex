import XCTest
@testable import Wakex

final class EquationGeneratorTests: XCTestCase {
    func testTenThousandSeedsProduceVerifiedChallenges() throws {
        let generator = EquationGenerator()

        for seed in 0..<10_000 {
            let challenge = try generator.generate(seed: UInt64(seed))

            XCTAssertTrue((-20...20).contains(challenge.solution), "Seed \(seed)")
            XCTAssertEqual(
                challenge.leftForm.evaluated(at: challenge.solution),
                challenge.rightForm.evaluated(at: challenge.solution),
                "Seed \(seed)"
            )
            XCTAssertEqual(
                challenge.solvedExactly,
                Rational(challenge.solution),
                "Seed \(seed)"
            )
            XCTAssertNotEqual(
                challenge.leftForm.coefficient,
                challenge.rightForm.coefficient,
                "Seed \(seed)"
            )
            XCTAssertGreaterThanOrEqual(
                Set(challenge.fractionDenominators.prefix(3)).count,
                3,
                "Seed \(seed)"
            )
            XCTAssertTrue(
                challenge.fractionDenominators.prefix(3).allSatisfy { $0 > 1 },
                "Seed \(seed)"
            )
            XCTAssertEqual(challenge.estimatedStepCount, 6...10)
            XCTAssertEqual(challenge.displayLines.count, 5)
            XCTAssertEqual(challenge.displayLines[2], "=")
        }
    }

    func testSameSeedProducesSameEquation() throws {
        let generator = EquationGenerator()
        let first = try generator.generate(seed: 9_876_543)
        let second = try generator.generate(seed: 9_876_543)

        XCTAssertEqual(first, second)
    }
}
