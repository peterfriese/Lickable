import Foundation

enum SplitMode: String, CaseIterable, Identifiable, Hashable, Codable, Sendable {
    case equal
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .equal: "Equal Split"
        case .custom: "Custom Amounts"
        }
    }
}

struct Expense: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var title: String
    var amountCents: Int
    var category: ExpenseCategory
    var payerID: Traveler.ID
    var splitMode: SplitMode
    var participantIDs: [Traveler.ID]
    var customSharesCents: [Traveler.ID: Int]
    var date: Date
    var notes: String

    init(
        id: UUID = UUID(),
        title: String,
        amountCents: Int,
        category: ExpenseCategory,
        payerID: Traveler.ID,
        splitMode: SplitMode = .equal,
        participantIDs: [Traveler.ID],
        customSharesCents: [Traveler.ID: Int] = [:],
        date: Date,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.amountCents = amountCents
        self.category = category
        self.payerID = payerID
        self.splitMode = splitMode
        self.participantIDs = participantIDs
        self.customSharesCents = customSharesCents
        self.date = date
        self.notes = notes
    }

    /// Exact itemized share per participant in euro cents, summing strictly to `amountCents`.
    func itemizedSharesCents(orderedBy roster: [Traveler]) -> [(traveler: Traveler, cents: Int)] {
        let activeRoster = roster.filter { participantIDs.contains($0.id) }
        guard !activeRoster.isEmpty else { return [] }

        switch splitMode {
        case .equal:
            let count = activeRoster.count
            let base = amountCents / count
            let remainder = amountCents % count
            // Start remainder distribution at the payer's roster position so cent rounding stays balanced across expenses.
            let startOffset = activeRoster.firstIndex(where: { $0.id == payerID }) ?? 0

            return activeRoster.enumerated().map { index, traveler in
                let relativeIndex = (index - startOffset + count) % count
                let extra = relativeIndex < remainder ? 1 : 0
                return (traveler, base + extra)
            }

        case .custom:
            return activeRoster.compactMap { traveler in
                let cents = customSharesCents[traveler.id] ?? 0
                return cents > 0 ? (traveler, cents) : nil
            }
        }
    }

    func shareSummary(travelerCount: Int) -> String {
        switch splitMode {
        case .equal:
            let count = max(participantIDs.count, 1)
            return count == travelerCount ? "Split equally (\(count))" : "Split \(count) ways"
        case .custom:
            let nonZeroCount = customSharesCents.values.filter { $0 > 0 }.count
            return "Custom split (\(max(nonZeroCount, 1)))"
        }
    }
}
