import Foundation

struct Rational: Codable, Equatable, Hashable, Sendable, CustomStringConvertible {
    let numerator: Int
    let denominator: Int

    init(_ numerator: Int, _ denominator: Int = 1) {
        precondition(denominator != 0, "A rational number cannot have a zero denominator.")

        if numerator == 0 {
            self.numerator = 0
            self.denominator = 1
            return
        }

        let sign = denominator < 0 ? -1 : 1
        let divisor = Self.greatestCommonDivisor(abs(numerator), abs(denominator))
        self.numerator = sign * numerator / divisor
        self.denominator = abs(denominator) / divisor
    }

    var isInteger: Bool {
        denominator == 1
    }

    var integerValue: Int? {
        isInteger ? numerator : nil
    }

    var magnitude: Rational {
        Rational(abs(numerator), denominator)
    }

    var description: String {
        denominator == 1 ? "\(numerator)" : "\(numerator)/\(denominator)"
    }

    static prefix func - (value: Rational) -> Rational {
        Rational(-value.numerator, value.denominator)
    }

    static func + (lhs: Rational, rhs: Rational) -> Rational {
        Rational(
            lhs.numerator * rhs.denominator + rhs.numerator * lhs.denominator,
            lhs.denominator * rhs.denominator
        )
    }

    static func - (lhs: Rational, rhs: Rational) -> Rational {
        lhs + (-rhs)
    }

    static func * (lhs: Rational, rhs: Rational) -> Rational {
        Rational(lhs.numerator * rhs.numerator, lhs.denominator * rhs.denominator)
    }

    static func / (lhs: Rational, rhs: Rational) -> Rational {
        precondition(rhs.numerator != 0, "Division by zero is undefined.")
        return Rational(lhs.numerator * rhs.denominator, lhs.denominator * rhs.numerator)
    }

    private static func greatestCommonDivisor(_ lhs: Int, _ rhs: Int) -> Int {
        var a = lhs
        var b = rhs

        while b != 0 {
            let remainder = a % b
            a = b
            b = remainder
        }

        return max(a, 1)
    }
}
