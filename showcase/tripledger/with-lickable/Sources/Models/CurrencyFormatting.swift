import Foundation

enum CurrencyFormatting {
    static let currencyCode = "EUR"

    static func formatEUR(cents: Int) -> String {
        let amount = Decimal(cents) / 100
        return amount.formatted(.currency(code: currencyCode))
    }

    static func formatSignedEUR(cents: Int) -> String {
        if cents > 0 {
            return "+\(formatEUR(cents: cents))"
        } else if cents < 0 {
            return "−\(formatEUR(cents: abs(cents)))"
        } else {
            return formatEUR(cents: 0)
        }
    }

    static func formatEditableAmount(cents: Int) -> String {
        guard cents > 0 else { return "" }
        let whole = cents / 100
        let fraction = cents % 100
        return String(format: "%d.%02d", whole, fraction)
    }

    /// Parses user-entered decimal text (supporting `.` and `,` decimal separators) into integer euro cents.
    static func parseCents(from raw: String) -> Int? {
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")

        guard !cleaned.isEmpty else { return nil }
        guard let decimal = Decimal(string: cleaned), decimal >= 0 else { return nil }

        var scaled = decimal * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, &scaled, 0, .plain)

        let number = NSDecimalNumber(decimal: rounded)
        guard number.doubleValue <= Double(Int.max / 4) else { return nil }
        return number.intValue
    }

    static func formatShortDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    static func formatFullDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().year())
    }
}
