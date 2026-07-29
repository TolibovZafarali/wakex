import Foundation

struct EquationGenerator: EquationGenerating {
    enum GenerationError: Error, Equatable {
        case exhaustedAttempts
    }

    private struct Term {
        let coefficient: Int
        let constant: Int

        var form: LinearForm {
            LinearForm(
                coefficient: Rational(coefficient),
                constant: Rational(constant)
            )
        }

        var display: String {
            let variable: String
            switch coefficient {
            case 1:
                variable = "x"
            case -1:
                variable = "-x"
            default:
                variable = "\(coefficient)x"
            }

            if constant == 0 {
                return variable
            }

            let operation = constant > 0 ? "+" : "−"
            return "\(variable) \(operation) \(abs(constant))"
        }
    }

    private struct Candidate {
        let answer: Int
        let leftFraction: Rational
        let leftNestedMultiplier: Int
        let leftFirst: Term
        let leftSubtractedMultiplier: Int
        let leftSecond: Term
        let leftExtraFraction: Rational
        let leftExtra: Term
        let leftConstant: Int
        let rightFraction: Rational
        let rightNestedMultiplier: Int
        let rightFirst: Term
        let rightSubtractedMultiplier: Int
        let rightSecond: Term
        let rightAdjustment: Rational

        var leftForm: LinearForm {
            let nested = leftFirst.form.scaled(by: Rational(leftNestedMultiplier))
                - leftSecond.form.scaled(by: Rational(leftSubtractedMultiplier))

            return nested.scaled(by: leftFraction)
                - leftExtra.form.scaled(by: leftExtraFraction)
                + LinearForm(coefficient: Rational(0), constant: Rational(leftConstant))
        }

        var rightBaseForm: LinearForm {
            let nested = rightFirst.form.scaled(by: Rational(rightNestedMultiplier))
                - rightSecond.form.scaled(by: Rational(rightSubtractedMultiplier))
            return nested.scaled(by: rightFraction)
        }

        var rightForm: LinearForm {
            rightBaseForm
                + LinearForm(coefficient: Rational(0), constant: rightAdjustment)
        }

        var displayLines: [String] {
            [
                "\(leftFraction)[\(leftNestedMultiplier)(\(leftFirst.display)) − \(leftSubtractedMultiplier)(\(leftSecond.display))]",
                "− \(leftExtraFraction)(\(leftExtra.display)) \(signedInteger(leftConstant))",
                "=",
                "\(rightFraction)[\(rightNestedMultiplier)(\(rightFirst.display)) − \(rightSubtractedMultiplier)(\(rightSecond.display))]",
                signedRational(rightAdjustment)
            ]
        }

        private func signedInteger(_ value: Int) -> String {
            value >= 0 ? "+ \(value)" : "− \(abs(value))"
        }

        private func signedRational(_ value: Rational) -> String {
            value.numerator >= 0
                ? "+ \(value)"
                : "− \(Rational(abs(value.numerator), value.denominator))"
        }
    }

    func generate(seed: UInt64) throws -> EquationChallenge {
        var generator = SeededRandomNumberGenerator(seed: seed)

        for _ in 0..<2_000 {
            let candidate = makeCandidate(using: &generator)
            guard isAcceptable(candidate) else {
                continue
            }

            let denominators = [
                candidate.leftFraction.denominator,
                candidate.leftExtraFraction.denominator,
                candidate.rightFraction.denominator,
                candidate.rightAdjustment.denominator
            ]

            return EquationChallenge(
                seed: seed,
                displayLines: candidate.displayLines,
                solution: candidate.answer,
                leftForm: candidate.leftForm,
                rightForm: candidate.rightForm,
                fractionDenominators: denominators,
                estimatedStepCount: 6...10
            )
        }

        throw GenerationError.exhaustedAttempts
    }

    private func makeCandidate(
        using generator: inout SeededRandomNumberGenerator
    ) -> Candidate {
        let denominators = Array([2, 3, 4, 5, 6].shuffled(using: &generator).prefix(3))
        let answer = Int.random(in: -20...20, using: &generator)

        let leftFraction = Rational(
            Int.random(in: 2...5, using: &generator),
            denominators[0]
        )
        let leftExtraFraction = Rational(
            Int.random(in: 2...5, using: &generator),
            denominators[1]
        )
        let rightFraction = Rational(
            Int.random(in: 2...5, using: &generator),
            denominators[2]
        )

        let leftNestedMultiplier = Int.random(in: 2...5, using: &generator)
        let leftSubtractedMultiplier = Int.random(in: 2...5, using: &generator)
        let rightNestedMultiplier = Int.random(in: 2...5, using: &generator)
        let rightSubtractedMultiplier = Int.random(in: 2...5, using: &generator)

        let leftFirst = randomTerm(using: &generator)
        let leftSecond = randomTerm(using: &generator)
        let leftExtra = randomTerm(using: &generator)
        let rightFirst = randomTerm(using: &generator)
        let rightSecond = randomTerm(using: &generator)
        let leftConstant = nonzeroInteger(in: -9...9, using: &generator)

        let leftNested = leftFirst.form.scaled(by: Rational(leftNestedMultiplier))
            - leftSecond.form.scaled(by: Rational(leftSubtractedMultiplier))
        let leftForm = leftNested.scaled(by: leftFraction)
            - leftExtra.form.scaled(by: leftExtraFraction)
            + LinearForm(coefficient: Rational(0), constant: Rational(leftConstant))

        let rightNested = rightFirst.form.scaled(by: Rational(rightNestedMultiplier))
            - rightSecond.form.scaled(by: Rational(rightSubtractedMultiplier))
        let rightBase = rightNested.scaled(by: rightFraction)
        let adjustment = leftForm.evaluated(at: answer) - rightBase.evaluated(at: answer)

        return Candidate(
            answer: answer,
            leftFraction: leftFraction,
            leftNestedMultiplier: leftNestedMultiplier,
            leftFirst: leftFirst,
            leftSubtractedMultiplier: leftSubtractedMultiplier,
            leftSecond: leftSecond,
            leftExtraFraction: leftExtraFraction,
            leftExtra: leftExtra,
            leftConstant: leftConstant,
            rightFraction: rightFraction,
            rightNestedMultiplier: rightNestedMultiplier,
            rightFirst: rightFirst,
            rightSubtractedMultiplier: rightSubtractedMultiplier,
            rightSecond: rightSecond,
            rightAdjustment: adjustment
        )
    }

    private func isAcceptable(_ candidate: Candidate) -> Bool {
        let left = candidate.leftForm
        let right = candidate.rightForm
        let coefficientDifference = left.coefficient - right.coefficient
        let outerDenominators = [
            candidate.leftFraction.denominator,
            candidate.leftExtraFraction.denominator,
            candidate.rightFraction.denominator
        ]
        let termCoefficients = [
            candidate.leftFirst.coefficient,
            candidate.leftSecond.coefficient,
            candidate.leftExtra.coefficient,
            candidate.rightFirst.coefficient,
            candidate.rightSecond.coefficient
        ]

        guard left.coefficient.numerator != 0,
              right.coefficient.numerator != 0,
              coefficientDifference.numerator != 0,
              outerDenominators.allSatisfy({ $0 > 1 }),
              Set(outerDenominators).count == outerDenominators.count,
              termCoefficients.contains(where: { $0 > 0 }),
              termCoefficients.contains(where: { $0 < 0 }),
              candidate.rightAdjustment.numerator != 0,
              candidate.rightAdjustment.magnitude.numerator <= 180,
              candidate.rightAdjustment.denominator <= 30,
              left.coefficient.magnitude.numerator <= 150,
              right.coefficient.magnitude.numerator <= 150,
              left.constant.magnitude.numerator <= 220,
              right.constant.magnitude.numerator <= 220
        else {
            return false
        }

        let solved = (right.constant - left.constant) / coefficientDifference
        guard solved.integerValue == candidate.answer else {
            return false
        }

        let bracketCoefficients = [
            candidate.leftFirst.form.scaled(by: Rational(candidate.leftNestedMultiplier))
                .coefficient
                - candidate.leftSecond.form.scaled(
                    by: Rational(candidate.leftSubtractedMultiplier)
                ).coefficient,
            candidate.rightFirst.form.scaled(by: Rational(candidate.rightNestedMultiplier))
                .coefficient
                - candidate.rightSecond.form.scaled(
                    by: Rational(candidate.rightSubtractedMultiplier)
                ).coefficient
        ]

        return bracketCoefficients.allSatisfy { $0.numerator != 0 }
    }

    private func randomTerm(
        using generator: inout SeededRandomNumberGenerator
    ) -> Term {
        Term(
            coefficient: nonzeroInteger(in: -6...6, using: &generator),
            constant: nonzeroInteger(in: -9...9, using: &generator)
        )
    }

    private func nonzeroInteger(
        in range: ClosedRange<Int>,
        using generator: inout SeededRandomNumberGenerator
    ) -> Int {
        var value = 0
        while value == 0 {
            value = Int.random(in: range, using: &generator)
        }
        return value
    }
}
