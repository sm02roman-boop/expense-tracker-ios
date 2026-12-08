import Foundation

public enum MathEvaluator {
    private static let strippedSymbols = [" ", "৳", "$", "€", "£", "₹", "¥", ","]

    public static func evaluate(_ expression: String) -> Double? {
        var clean = expression
        for sym in strippedSymbols {
            clean = clean.replacingOccurrences(of: sym, with: "")
        }
        guard !clean.isEmpty else { return nil }

        let chars = Array(clean.unicodeScalars)
        var parser = Parser(chars: chars)
        return parser.parse()
    }

    private struct Parser {
        let chars: [UnicodeScalar]
        var pos: Int = -1
        var ch: UnicodeScalar?

        mutating func nextChar() {
            pos += 1
            ch = pos < chars.count ? chars[pos] : nil
        }

        mutating func eat(_ target: UnicodeScalar) -> Bool {
            while ch == " " { nextChar() }
            if ch == target {
                nextChar()
                return true
            }
            return false
        }

        mutating func parse() -> Double? {
            nextChar()
            guard let value = parseExpression(), pos >= chars.count else {
                return nil
            }
            guard value.isFinite else { return nil }
            return value
        }

        mutating func parseExpression() -> Double? {
            guard var x = parseTerm() else { return nil }
            while true {
                if eat("+") {
                    guard let rhs = parseTerm() else { return nil }
                    x += rhs
                } else if eat("-") {
                    guard let rhs = parseTerm() else { return nil }
                    x -= rhs
                } else {
                    return x
                }
            }
        }

        mutating func parseTerm() -> Double? {
            guard var x = parseFactor() else { return nil }
            while true {
                if eat("*") {
                    guard let rhs = parseFactor() else { return nil }
                    x *= rhs
                } else if eat("/") {
                    guard let divisor = parseFactor(), divisor != 0.0 else {
                        return nil
                    }
                    x /= divisor
                } else {
                    return x
                }
            }
        }

        mutating func parseFactor() -> Double? {
            if eat("+") {
                return parseFactor()
            }
            if eat("-") {
                guard let v = parseFactor() else { return nil }
                return -v
            }

            if eat("(") {
                guard let inner = parseExpression(), eat(")") else {
                    return nil
                }
                return inner
            }

            let startPos = pos
            while let c = ch, (c >= "0" && c <= "9") || c == "." {
                nextChar()
            }
            guard pos > startPos else { return nil }
            let token = String(String.UnicodeScalarView(chars[startPos..<pos]))
            return Double(token)
        }
    }
}
