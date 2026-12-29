import Foundation

enum CurrencyFormatter {
    private static let eurStyle = FloatingPointFormatStyle<Double>.Currency(code: "EUR")
        .locale(Locale(identifier: "en_IE"))
        .precision(.fractionLength(2))

    /// Formats integer euro cents as `€1,853.00`, `-€39.25`, or `+€451.25`.
    static func formatEUR(cents: Int, showPlusSign: Bool = false) -> String {
        let absoluteValue = Double(abs(cents)) / 100.0
        let formatted = absoluteValue.formatted(eurStyle)
        if cents < 0 {
            return "-\(formatted)"
        } else if cents > 0 && showPlusSign {
            return "+\(formatted)"
        }
        return formatted
    }

    /// Formats cents for text field editing without currency symbol (e.g. `142.50`).
    static func editableAmountString(cents: Int) -> String {
        guard cents > 0 else { return "" }
        let euros = cents / 100
        let remainder = cents % 100
        return String(format: "%d.%02d", euros, remainder)
    }

    /// Parses user-entered euro string supporting both `.` and `,` decimal separators.
    /// Returns integer cents, or `nil` if invalid or negative.
    static func parseCents(from input: String) -> Int? {
        let trimmed = input
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: " ", with: "")

        guard !trimmed.isEmpty else { return nil }

        // Handle European comma decimal vs dot decimal gracefully
        let normalized: String
        if trimmed.contains(",") && trimmed.contains(".") {
            // Whichever appears last is the decimal separator
            if let lastComma = trimmed.lastIndex(of: ","),
               let lastDot = trimmed.lastIndex(of: ".") {
                if lastComma > lastDot {
                    normalized = trimmed
                        .replacingOccurrences(of: ".", with: "")
                        .replacingOccurrences(of: ",", with: ".")
                } else {
                    normalized = trimmed.replacingOccurrences(of: ",", with: "")
                }
            } else {
                normalized = trimmed
            }
        } else if trimmed.contains(",") {
            normalized = trimmed.replacingOccurrences(of: ",", with: ".")
        } else {
            normalized = trimmed
        }

        guard let decimal = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
              decimal >= 0 else {
            return nil
        }

        var scaled = decimal * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, &scaled, 0, .plain)

        let number = NSDecimalNumber(decimal: rounded)
        guard number.compare(NSDecimalNumber(value: Int.max / 2)) == .orderedAscending else {
            return nil
        }
        return number.intValue
    }
}
