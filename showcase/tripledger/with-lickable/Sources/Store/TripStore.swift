import Foundation
import Observation

struct DeletedExpenseRecord: Equatable, Sendable {
    let expense: Expense
    let originalIndex: Int
}

struct DeletedSettlementRecord: Equatable, Sendable {
    let settlement: Settlement
    let originalIndex: Int
}

private struct PersistedTripState: Codable {
    let expenses: [Expense]
    let settlements: [Settlement]
}

@MainActor
@Observable
final class TripStore {
    let tripTitle: String
    let travelers: [Traveler]

    private(set) var expenses: [Expense]
    private(set) var settlements: [Settlement]

    private(set) var lastDeletedExpense: DeletedExpenseRecord?
    private(set) var lastDeletedSettlement: DeletedSettlementRecord?

    var mutationCounter: Int = 0

    private let storageURL: URL?

    init(persistToDisk: Bool = true) {
        self.tripTitle = SampleTripData.tripTitle
        self.travelers = SampleTripData.travelers

        if persistToDisk, let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            let folder = appSupport.appendingPathComponent("TripLedger", isDirectory: true)
            self.storageURL = folder.appendingPathComponent("kyoto-autumn-2026.json")
        } else {
            self.storageURL = nil
        }

        if let storageURL,
           let data = try? Data(contentsOf: storageURL),
           let decoded = try? JSONDecoder().decode(PersistedTripState.self, from: data) {
            self.expenses = decoded.expenses
            self.settlements = decoded.settlements
        } else {
            self.expenses = SampleTripData.defaultExpenses()
            self.settlements = []
        }
    }

    var currentUser: Traveler {
        travelers.first(where: \.isCurrentUser) ?? SampleTripData.maya
    }

    var totalSpendCents: Int {
        expenses.reduce(0) { $0 + $1.amountCents }
    }

    var balances: [TravelerBalance] {
        SettlementCalculator.computeBalances(
            travelers: travelers,
            expenses: expenses,
            settlements: settlements
        )
    }

    var sortedBalancesForDisplay: [TravelerBalance] {
        let orderIndex = Dictionary(uniqueKeysWithValues: travelers.enumerated().map { ($1.id, $0) })
        return balances.sorted { lhs, rhs in
            if lhs.netBalanceCents != rhs.netBalanceCents {
                return lhs.netBalanceCents > rhs.netBalanceCents
            }
            return (orderIndex[lhs.id] ?? 0) < (orderIndex[rhs.id] ?? 0)
        }
    }

    var maxAbsoluteNetCents: Int {
        balances.map { abs($0.netBalanceCents) }.max() ?? 0
    }

    var currentUserBalance: TravelerBalance {
        balances.first(where: { $0.id == currentUser.id })
            ?? TravelerBalance(
                traveler: currentUser,
                paidCents: 0,
                fairShareCents: 0,
                settledOutCents: 0,
                settledInCents: 0
            )
    }

    var suggestedSettlements: [SuggestedSettlement] {
        SettlementCalculator.simplifySettlements(from: balances)
    }

    func traveler(for id: Traveler.ID) -> Traveler {
        travelers.first(where: { $0.id == id }) ?? currentUser
    }

    func expense(for id: Expense.ID) -> Expense? {
        expenses.first(where: { $0.id == id })
    }

    func filteredExpenses(
        searchText: String,
        category: ExpenseCategory?,
        payerID: Traveler.ID?
    ) -> [Expense] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return expenses
            .filter { expense in
                if let category, expense.category != category {
                    return false
                }
                if let payerID, expense.payerID != payerID {
                    return false
                }
                if !query.isEmpty {
                    let matchesTitle = expense.title.localizedCaseInsensitiveContains(query)
                    let matchesNotes = expense.notes.localizedCaseInsensitiveContains(query)
                    let matchesPayer = traveler(for: expense.payerID).name.localizedCaseInsensitiveContains(query)
                    let matchesCategory = expense.category.title.localizedCaseInsensitiveContains(query)
                    return matchesTitle || matchesNotes || matchesPayer || matchesCategory
                }
                return true
            }
            .sorted { lhs, rhs in
                if lhs.date != rhs.date {
                    return lhs.date > rhs.date
                }
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
    }

    func groupedExpensesByDay(_ items: [Expense]) -> [(day: Date, expenses: [Expense])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: items) { expense in
            calendar.startOfDay(for: expense.date)
        }
        return grouped
            .map { (day: $0.key, expenses: $0.value) }
            .sorted { $0.day > $1.day }
    }

    // MARK: - Mutations

    func addExpense(_ expense: Expense) {
        expenses.insert(expense, at: 0)
        lastDeletedExpense = nil
        mutationCounter += 1
        persist()
    }

    func deleteExpense(id: Expense.ID, undoManager: UndoManager? = nil) {
        guard let index = expenses.firstIndex(where: { $0.id == id }) else { return }
        let removed = expenses.remove(at: index)
        let record = DeletedExpenseRecord(expense: removed, originalIndex: index)
        lastDeletedExpense = record
        mutationCounter += 1
        persist()

        undoManager?.registerUndo(withTarget: self) { store in
            MainActor.assumeIsolated {
                store.restoreDeletedExpense(record)
            }
        }
        undoManager?.setActionName("Delete Expense")
    }

    func undoLastDeletedExpense() {
        guard let record = lastDeletedExpense else { return }
        restoreDeletedExpense(record)
    }

    private func restoreDeletedExpense(_ record: DeletedExpenseRecord) {
        guard !expenses.contains(where: { $0.id == record.expense.id }) else {
            lastDeletedExpense = nil
            return
        }
        let targetIndex = min(record.originalIndex, expenses.count)
        expenses.insert(record.expense, at: targetIndex)
        lastDeletedExpense = nil
        mutationCounter += 1
        persist()
    }

    func dismissDeletedExpenseUndo() {
        lastDeletedExpense = nil
    }

    func recordSettlement(_ settlement: Settlement) {
        settlements.insert(settlement, at: 0)
        lastDeletedSettlement = nil
        mutationCounter += 1
        persist()
    }

    func deleteSettlement(id: Settlement.ID, undoManager: UndoManager? = nil) {
        guard let index = settlements.firstIndex(where: { $0.id == id }) else { return }
        let removed = settlements.remove(at: index)
        let record = DeletedSettlementRecord(settlement: removed, originalIndex: index)
        lastDeletedSettlement = record
        mutationCounter += 1
        persist()

        undoManager?.registerUndo(withTarget: self) { store in
            MainActor.assumeIsolated {
                store.restoreDeletedSettlement(record)
            }
        }
        undoManager?.setActionName("Delete Settlement")
    }

    func undoLastDeletedSettlement() {
        guard let record = lastDeletedSettlement else { return }
        restoreDeletedSettlement(record)
    }

    private func restoreDeletedSettlement(_ record: DeletedSettlementRecord) {
        guard !settlements.contains(where: { $0.id == record.settlement.id }) else {
            lastDeletedSettlement = nil
            return
        }
        let targetIndex = min(record.originalIndex, settlements.count)
        settlements.insert(record.settlement, at: targetIndex)
        lastDeletedSettlement = nil
        mutationCounter += 1
        persist()
    }

    func dismissDeletedSettlementUndo() {
        lastDeletedSettlement = nil
    }

    private func persist() {
        guard let storageURL else { return }
        let state = PersistedTripState(expenses: expenses, settlements: settlements)
        do {
            let folder = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(state)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            // Local offline cache write failed silently; in-memory state remains authoritative.
        }
    }
}
