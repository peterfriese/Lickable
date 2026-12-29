import Foundation

enum SettlementCalculator {
    static func computeBalances(
        travelers: [Traveler],
        expenses: [Expense],
        settlements: [Settlement]
    ) -> [TravelerBalance] {
        var paidByID: [Traveler.ID: Int] = [:]
        var shareByID: [Traveler.ID: Int] = [:]
        var settledOutByID: [Traveler.ID: Int] = [:]
        var settledInByID: [Traveler.ID: Int] = [:]

        for traveler in travelers {
            paidByID[traveler.id] = 0
            shareByID[traveler.id] = 0
            settledOutByID[traveler.id] = 0
            settledInByID[traveler.id] = 0
        }

        for expense in expenses {
            paidByID[expense.payerID, default: 0] += expense.amountCents
            for entry in expense.itemizedSharesCents(orderedBy: travelers) {
                shareByID[entry.traveler.id, default: 0] += entry.cents
            }
        }

        for settlement in settlements {
            settledOutByID[settlement.fromTravelerID, default: 0] += settlement.amountCents
            settledInByID[settlement.toTravelerID, default: 0] += settlement.amountCents
        }

        return travelers.map { traveler in
            TravelerBalance(
                traveler: traveler,
                paidCents: paidByID[traveler.id, default: 0],
                fairShareCents: shareByID[traveler.id, default: 0],
                settledOutCents: settledOutByID[traveler.id, default: 0],
                settledInCents: settledInByID[traveler.id, default: 0]
            )
        }
    }

    /// Computes a minimum-transfer simplified settlement plan using greedy largest-creditor / largest-debtor matching.
    static func simplifySettlements(from balances: [TravelerBalance]) -> [SuggestedSettlement] {
        var creditors: [(traveler: Traveler, remaining: Int)] = balances
            .filter { $0.netBalanceCents > 0 }
            .map { ($0.traveler, $0.netBalanceCents) }
            .sorted { lhs, rhs in
                if lhs.remaining != rhs.remaining { return lhs.remaining > rhs.remaining }
                return lhs.traveler.name < rhs.traveler.name
            }

        var debtors: [(traveler: Traveler, remaining: Int)] = balances
            .filter { $0.netBalanceCents < 0 }
            .map { ($0.traveler, -$0.netBalanceCents) }
            .sorted { lhs, rhs in
                if lhs.remaining != rhs.remaining { return lhs.remaining > rhs.remaining }
                return lhs.traveler.name < rhs.traveler.name
            }

        var result: [SuggestedSettlement] = []
        var creditorIndex = 0
        var debtorIndex = 0

        while creditorIndex < creditors.count && debtorIndex < debtors.count {
            let transfer = min(creditors[creditorIndex].remaining, debtors[debtorIndex].remaining)
            if transfer > 0 {
                result.append(
                    SuggestedSettlement(
                        from: debtors[debtorIndex].traveler,
                        to: creditors[creditorIndex].traveler,
                        amountCents: transfer
                    )
                )
            }

            creditors[creditorIndex].remaining -= transfer
            debtors[debtorIndex].remaining -= transfer

            if creditors[creditorIndex].remaining == 0 {
                creditorIndex += 1
            }
            if debtors[debtorIndex].remaining == 0 {
                debtorIndex += 1
            }
        }

        return result
    }
}
