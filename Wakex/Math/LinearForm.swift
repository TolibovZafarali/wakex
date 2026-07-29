import Foundation

struct LinearForm: Codable, Equatable, Sendable {
    let coefficient: Rational
    let constant: Rational

    init(coefficient: Rational, constant: Rational) {
        self.coefficient = coefficient
        self.constant = constant
    }

    func evaluated(at x: Int) -> Rational {
        coefficient * Rational(x) + constant
    }

    func scaled(by value: Rational) -> LinearForm {
        LinearForm(
            coefficient: coefficient * value,
            constant: constant * value
        )
    }

    static func + (lhs: LinearForm, rhs: LinearForm) -> LinearForm {
        LinearForm(
            coefficient: lhs.coefficient + rhs.coefficient,
            constant: lhs.constant + rhs.constant
        )
    }

    static func - (lhs: LinearForm, rhs: LinearForm) -> LinearForm {
        LinearForm(
            coefficient: lhs.coefficient - rhs.coefficient,
            constant: lhs.constant - rhs.constant
        )
    }
}
