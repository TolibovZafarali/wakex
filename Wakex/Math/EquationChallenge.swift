import Foundation

struct EquationChallenge: Codable, Equatable, Sendable {
    let seed: UInt64
    let displayLines: [String]
    let solution: Int
    let leftForm: LinearForm
    let rightForm: LinearForm
    let fractionDenominators: [Int]
    let estimatedStepCount: ClosedRange<Int>

    var displayText: String {
        displayLines.joined(separator: "\n")
    }

    var solvedExactly: Rational? {
        let coefficientDifference = leftForm.coefficient - rightForm.coefficient
        guard coefficientDifference.numerator != 0 else {
            return nil
        }

        return (rightForm.constant - leftForm.constant) / coefficientDifference
    }
}

protocol EquationGenerating: Sendable {
    func generate(seed: UInt64) throws -> EquationChallenge
}
