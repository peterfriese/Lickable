import Foundation

// MARK: - Traveler

struct Traveler: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String
    let initials: String
    let isCurrentUser: Bool
    let colorName: String

    static let maya = Traveler(id: "maya", name: "Maya", initials: "M", isCurrentUser: true, colorName: "indigo")
    static let jonas = Traveler(id: "jonas", name: "Jonas", initials: "J", isCurrentUser: false, colorName: "teal")
    static let priya = Traveler(id: "priya", name: "Priya", initials: "P", isCurrentUser: false, colorName: "plum")
    static let sam = Traveler(id: "sam", name: "Sam", initials: "S", isCurrentUser: false, colorName: "amber")

    static let kyotoTravelers: [Traveler] = [.maya, .jonas, .priya, .sam]
}

// MARK: - Expense Category

enum ExpenseCategory: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case dining
    case transit
    case lodging
    case activities
    case groceries

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dining: "Dining"
        case .transit: "Transit"
        case .lodging: "Lodging"
        case .activities: "Activities"
        case .groceries: "Groceries"
        }
    }

    var systemImage: String {
        switch self {
        case .dining: "fork.knife"
        case .transit: "tram.fill"
        case .lodging: "bed.double.fill"
        case .activities: "ticket.fill"
        case .groceries: "basket.fill"
        }
    }
}

// MARK: - Split Mode & Splits

enum SplitMode: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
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

struct ExpenseSplit: Identifiable, Codable, Hashable, Sendable {
    var id: String { travelerID }
    let travelerID: String
    let amountCents: Int
}

// MARK: - Expense

struct Expense: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var title: String
    var amountCents: Int
    var category: ExpenseCategory
    var payerID: String
    var splitMode: SplitMode
    var splits: [ExpenseSplit]
    var date: Date
    var notes: String

    init(
        id: UUID = UUID(),
        title: String,
        amountCents: Int,
        category: ExpenseCategory,
        payerID: String,
        splitMode: SplitMode,
        splits: [ExpenseSplit],
        date: Date,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.amountCents = amountCents
        self.category = category
        self.payerID = payerID
        self.splitMode = splitMode
        self.splits = splits
        self.date = date
        self.notes = notes
    }

    var participantCount: Int {
        splits.filter { $0.amountCents > 0 }.count
    }

    var splitSummaryText: String {
        switch splitMode {
        case .equal:
            return "Split equally (\(participantCount))"
        case .custom:
            return "Custom split (\(participantCount))"
        }
    }

    func shareCents(for travelerID: String) -> Int {
        splits.first(where: { $0.travelerID == travelerID })?.amountCents ?? 0
    }
}

// MARK: - Settlement

struct Settlement: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let fromTravelerID: String
    let toTravelerID: String
    let amountCents: Int
    let date: Date
    let notes: String

    init(
        id: UUID = UUID(),
        fromTravelerID: String,
        toTravelerID: String,
        amountCents: Int,
        date: Date = .now,
        notes: String = ""
    ) {
        self.id = id
        self.fromTravelerID = fromTravelerID
        self.toTravelerID = toTravelerID
        self.amountCents = amountCents
        self.date = date
        self.notes = notes
    }
}

// MARK: - Persisted Trip Document

struct TripData: Codable, Sendable {
    var tripName: String
    var currencyCode: String
    var travelers: [Traveler]
    var expenses: [Expense]
    var settlements: [Settlement]
}

// MARK: - Computed Balances & Suggested Transfers

struct TravelerBalance: Identifiable, Hashable, Sendable {
    var id: String { traveler.id }
    let traveler: Traveler
    let paidCents: Int
    let fairShareCents: Int
    let settledSentCents: Int
    let settledReceivedCents: Int

    /// Positive means this traveler is owed money; negative means they owe money.
    var netBalanceCents: Int {
        paidCents - fairShareCents + settledSentCents - settledReceivedCents
    }
}

struct SuggestedTransfer: Identifiable, Hashable, Sendable {
    var id: String { "\(from.id)->\(to.id)" }
    let from: Traveler
    let to: Traveler
    let amountCents: Int
}

// MARK: - Pure Calculation Engine

enum SettlementEngine {
    /// Deterministically splits `totalCents` evenly among `participantIDs`, distributing any
    /// remainder pennies starting at `payerID` (when included) so no single traveler
    /// systematically absorbs rounding pennies.
    static func equalSplits(
        totalCents: Int,
        participantIDs: [String],
        payerID: String
    ) -> [ExpenseSplit] {
        guard !participantIDs.isEmpty, totalCents > 0 else { return [] }
        let count = participantIDs.count
        let baseShare = totalCents / count
        let remainder = totalCents % count

        let startIndex = participantIDs.firstIndex(of: payerID) ?? 0
        var extraIndices = Set<Int>()
        for offset in 0..<remainder {
            extraIndices.insert((startIndex + offset) % count)
        }

        return participantIDs.enumerated().map { index, travelerID in
            let share = baseShare + (extraIndices.contains(index) ? 1 : 0)
            return ExpenseSplit(travelerID: travelerID, amountCents: share)
        }
    }

    static func computeBalances(
        travelers: [Traveler],
        expenses: [Expense],
        settlements: [Settlement]
    ) -> [TravelerBalance] {
        var paidByID: [String: Int] = [:]
        var shareByID: [String: Int] = [:]
        var sentByID: [String: Int] = [:]
        var receivedByID: [String: Int] = [:]

        for traveler in travelers {
            paidByID[traveler.id] = 0
            shareByID[traveler.id] = 0
            sentByID[traveler.id] = 0
            receivedByID[traveler.id] = 0
        }

        for expense in expenses {
            paidByID[expense.payerID, default: 0] += expense.amountCents
            for split in expense.splits {
                shareByID[split.travelerID, default: 0] += split.amountCents
            }
        }

        for settlement in settlements {
            sentByID[settlement.fromTravelerID, default: 0] += settlement.amountCents
            receivedByID[settlement.toTravelerID, default: 0] += settlement.amountCents
        }

        return travelers.map { traveler in
            TravelerBalance(
                traveler: traveler,
                paidCents: paidByID[traveler.id, default: 0],
                fairShareCents: shareByID[traveler.id, default: 0],
                settledSentCents: sentByID[traveler.id, default: 0],
                settledReceivedCents: receivedByID[traveler.id, default: 0]
            )
        }
    }

    /// Computes a minimum-count list of transfers to settle all non-zero net balances.
    static func simplifiedTransfers(from balances: [TravelerBalance]) -> [SuggestedTransfer] {
        var debtors: [(traveler: Traveler, remaining: Int)] = balances
            .filter { $0.netBalanceCents < 0 }
            .map { ($0.traveler, -$0.netBalanceCents) }
            .sorted { lhs, rhs in
                if lhs.remaining != rhs.remaining { return lhs.remaining > rhs.remaining }
                return lhs.traveler.name < rhs.traveler.name
            }

        var creditors: [(traveler: Traveler, remaining: Int)] = balances
            .filter { $0.netBalanceCents > 0 }
            .map { ($0.traveler, $0.netBalanceCents) }
            .sorted { lhs, rhs in
                if lhs.remaining != rhs.remaining { return lhs.remaining > rhs.remaining }
                return lhs.traveler.name < rhs.traveler.name
            }

        var transfers: [SuggestedTransfer] = []
        var debtorIndex = 0
        var creditorIndex = 0

        while debtorIndex < debtors.count && creditorIndex < creditors.count {
            let amount = min(debtors[debtorIndex].remaining, creditors[creditorIndex].remaining)
            if amount > 0 {
                transfers.append(
                    SuggestedTransfer(
                        from: debtors[debtorIndex].traveler,
                        to: creditors[creditorIndex].traveler,
                        amountCents: amount
                    )
                )
            }

            debtors[debtorIndex].remaining -= amount
            creditors[creditorIndex].remaining -= amount

            if debtors[debtorIndex].remaining == 0 {
                debtorIndex += 1
            }
            if creditors[creditorIndex].remaining == 0 {
                creditorIndex += 1
            }
        }

        return transfers
    }
}
