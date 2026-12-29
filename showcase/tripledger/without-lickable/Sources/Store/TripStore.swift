import Foundation
import Observation
import SwiftUI

struct DeletedExpenseRecord: Equatable, Sendable {
    let expense: Expense
    let originalIndex: Int
}

struct ExpenseDateSection: Identifiable, Sendable {
    let id: Date
    let dayDate: Date
    let expenses: [Expense]

    var subtotalCents: Int {
        expenses.reduce(0) { $0 + $1.amountCents }
    }
}

@Observable
@MainActor
final class TripStore {
    private(set) var tripName: String
    private(set) var currencyCode: String
    private(set) var travelers: [Traveler]
    private(set) var expenses: [Expense]
    private(set) var settlements: [Settlement]

    /// Holds the most recently deleted expense so the user can tap Undo to restore it.
    private(set) var recentlyDeletedExpense: DeletedExpenseRecord?
    private var undoDismissTask: Task<Void, Never>?

    private let persistenceURL: URL

    init(persistenceURL: URL? = nil) {
        let resolvedURL = persistenceURL ?? Self.defaultPersistenceURL()
        self.persistenceURL = resolvedURL

        if let loaded = Self.loadFromDisk(at: resolvedURL) {
            self.tripName = loaded.tripName
            self.currencyCode = loaded.currencyCode
            self.travelers = loaded.travelers
            self.expenses = loaded.expenses
            self.settlements = loaded.settlements
        } else {
            let seeded = Self.makeSampleTripData()
            self.tripName = seeded.tripName
            self.currencyCode = seeded.currencyCode
            self.travelers = seeded.travelers
            self.expenses = seeded.expenses
            self.settlements = seeded.settlements
            saveToDisk()
        }
    }

    // MARK: - Computed Properties

    var currentUser: Traveler {
        travelers.first(where: \.isCurrentUser) ?? .maya
    }

    var totalTripSpendCents: Int {
        expenses.reduce(0) { $0 + $1.amountCents }
    }

    var balances: [TravelerBalance] {
        SettlementEngine.computeBalances(
            travelers: travelers,
            expenses: expenses,
            settlements: settlements
        )
    }

    var currentUserBalance: TravelerBalance {
        balances.first(where: { $0.traveler.id == currentUser.id })
            ?? TravelerBalance(
                traveler: currentUser,
                paidCents: 0,
                fairShareCents: 0,
                settledSentCents: 0,
                settledReceivedCents: 0
            )
    }

    var suggestedTransfers: [SuggestedTransfer] {
        SettlementEngine.simplifiedTransfers(from: balances)
    }

    var isAllSettled: Bool {
        suggestedTransfers.isEmpty && !expenses.isEmpty
    }

    func traveler(for id: String) -> Traveler {
        travelers.first(where: { $0.id == id })
            ?? Traveler(id: id, name: id.capitalized, initials: String(id.prefix(1)).uppercased(), isCurrentUser: false, colorName: "indigo")
    }

    func expense(for id: UUID) -> Expense? {
        expenses.first(where: { $0.id == id })
    }

    // MARK: - Filtering & Grouping

    func filteredSections(
        searchText: String,
        selectedCategory: ExpenseCategory?,
        selectedPayerID: String?
    ) -> [ExpenseDateSection] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        let matching = expenses.filter { expense in
            if let selectedCategory, expense.category != selectedCategory {
                return false
            }
            if let selectedPayerID, expense.payerID != selectedPayerID {
                return false
            }
            if !query.isEmpty {
                let titleMatch = expense.title.localizedStandardContains(query)
                let notesMatch = expense.notes.localizedStandardContains(query)
                if !titleMatch && !notesMatch {
                    return false
                }
            }
            return true
        }

        let calendar = Calendar.current
        let grouped = Dictionary(grouping: matching) { expense in
            calendar.startOfDay(for: expense.date)
        }

        return grouped.keys
            .sorted(by: >)
            .map { day in
                let sortedExpenses = (grouped[day] ?? []).sorted { lhs, rhs in
                    if lhs.date != rhs.date { return lhs.date > rhs.date }
                    return lhs.title < rhs.title
                }
                return ExpenseDateSection(id: day, dayDate: day, expenses: sortedExpenses)
            }
    }

    // MARK: - Mutations

    func addExpense(
        title: String,
        amountCents: Int,
        category: ExpenseCategory,
        payerID: String,
        splitMode: SplitMode,
        splits: [ExpenseSplit],
        date: Date,
        notes: String
    ) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, amountCents > 0, !splits.isEmpty else { return }

        let expense = Expense(
            title: trimmedTitle,
            amountCents: amountCents,
            category: category,
            payerID: payerID,
            splitMode: splitMode,
            splits: splits,
            date: date,
            notes: trimmedNotes
        )

        withAnimation(.snappy) {
            expenses.insert(expense, at: 0)
        }
        saveToDisk()
    }

    func deleteExpense(id: UUID) {
        guard let index = expenses.firstIndex(where: { $0.id == id }) else { return }
        let removed = expenses[index]

        withAnimation(.snappy) {
            expenses.remove(at: index)
            recentlyDeletedExpense = DeletedExpenseRecord(expense: removed, originalIndex: index)
        }
        saveToDisk()
        scheduleUndoAutoDismiss()
    }

    func undoLastDelete() {
        undoDismissTask?.cancel()
        undoDismissTask = nil

        guard let record = recentlyDeletedExpense else { return }
        withAnimation(.snappy) {
            let safeIndex = min(record.originalIndex, expenses.count)
            expenses.insert(record.expense, at: safeIndex)
            recentlyDeletedExpense = nil
        }
        saveToDisk()
    }

    func dismissUndoBanner() {
        undoDismissTask?.cancel()
        undoDismissTask = nil
        withAnimation(.snappy) {
            recentlyDeletedExpense = nil
        }
    }

    func recordSettlement(
        fromTravelerID: String,
        toTravelerID: String,
        amountCents: Int,
        date: Date = .now,
        notes: String = ""
    ) {
        guard fromTravelerID != toTravelerID, amountCents > 0 else { return }
        let settlement = Settlement(
            fromTravelerID: fromTravelerID,
            toTravelerID: toTravelerID,
            amountCents: amountCents,
            date: date,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        withAnimation(.snappy) {
            settlements.insert(settlement, at: 0)
        }
        saveToDisk()
    }

    func deleteSettlement(id: UUID) {
        guard let index = settlements.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.snappy) {
            settlements.remove(at: index)
        }
        saveToDisk()
    }

    func resetToSampleData() {
        undoDismissTask?.cancel()
        undoDismissTask = nil
        let seeded = Self.makeSampleTripData()
        withAnimation(.snappy) {
            tripName = seeded.tripName
            currencyCode = seeded.currencyCode
            travelers = seeded.travelers
            expenses = seeded.expenses
            settlements = seeded.settlements
            recentlyDeletedExpense = nil
        }
        saveToDisk()
    }

    // MARK: - Undo Auto-Dismiss

    private func scheduleUndoAutoDismiss() {
        undoDismissTask?.cancel()
        undoDismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            self?.dismissUndoBanner()
        }
    }

    // MARK: - Offline Persistence

    private static func defaultPersistenceURL() -> URL {
        let baseDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = baseDirectory.appendingPathComponent("TripLedger", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("kyoto-autumn-2026.json")
    }

    private static func loadFromDisk(at url: URL) -> TripData? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(TripData.self, from: data)
    }

    private func saveToDisk() {
        let document = TripData(
            tripName: tripName,
            currencyCode: currencyCode,
            travelers: travelers,
            expenses: expenses,
            settlements: settlements
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(document) {
            try? data.write(to: persistenceURL, options: [.atomic])
        }
    }

    // MARK: - Sample Data (Kyoto Autumn 2026)

    static func makeSampleTripData() -> TripData {
        let travelers = Traveler.kyotoTravelers
        let allIDs = travelers.map(\.id)

        func kyotoDate(day: Int, hour: Int, minute: Int) -> Date {
            var components = DateComponents()
            components.year = 2026
            components.month = 11
            components.day = day
            components.hour = hour
            components.minute = minute
            return Calendar.current.date(from: components) ?? .now
        }

        func makeEqual(
            title: String,
            category: ExpenseCategory,
            payer: Traveler,
            amountCents: Int,
            day: Int,
            hour: Int,
            minute: Int,
            notes: String
        ) -> Expense {
            Expense(
                title: title,
                amountCents: amountCents,
                category: category,
                payerID: payer.id,
                splitMode: .equal,
                splits: SettlementEngine.equalSplits(
                    totalCents: amountCents,
                    participantIDs: allIDs,
                    payerID: payer.id
                ),
                date: kyotoDate(day: day, hour: hour, minute: minute),
                notes: notes
            )
        }

        let expenses: [Expense] = [
            makeEqual(
                title: "Gion Ramen & Highballs",
                category: .dining,
                payer: .priya,
                amountCents: 11850,
                day: 15, hour: 21, minute: 15,
                notes: "Late-night yuzu shio ramen bowls and Suntory highballs off Hanamikoji."
            ),
            makeEqual(
                title: "7-Eleven Snacks & ICOCA Top-Ups",
                category: .groceries,
                payer: .sam,
                amountCents: 5200,
                day: 14, hour: 17, minute: 40,
                notes: "Onigiri, egg sandos, bottled hojicha, and ICOCA metro card reloads."
            ),
            makeEqual(
                title: "Fushimi Inari & Kiyomizu Passes",
                category: .activities,
                payer: .jonas,
                amountCents: 6400,
                day: 14, hour: 10, minute: 20,
                notes: "Temple entrance tickets and evening autumn illumination admission."
            ),
            makeEqual(
                title: "Nishiki Market Tasting & Matcha",
                category: .dining,
                payer: .maya,
                amountCents: 7450,
                day: 13, hour: 14, minute: 30,
                notes: "Tamagoyaki, grilled mochi skewers, yuba, and ceremonial Uji matcha flight."
            ),
            makeEqual(
                title: "Arashiyama Bamboo & River Boat",
                category: .activities,
                payer: .sam,
                amountCents: 9600,
                day: 13, hour: 9, minute: 45,
                notes: "Hozugawa rowboat rental through the autumn maple gorge."
            ),
            makeEqual(
                title: "Pontocho Kaiseki Dinner",
                category: .dining,
                payer: .priya,
                amountCents: 24800,
                day: 12, hour: 20, minute: 0,
                notes: "Seasonal eight-course autumn kaiseki overlooking the Kamogawa river."
            ),
            makeEqual(
                title: "Shinkansen Tokyo → Kyoto",
                category: .transit,
                payer: .jonas,
                amountCents: 36000,
                day: 12, hour: 13, minute: 10,
                notes: "Nozomi reserved seats with Mount Fuji window view (4 passengers)."
            ),
            makeEqual(
                title: "Ryokan Higashiyama (3 Nights)",
                category: .lodging,
                payer: .maya,
                amountCents: 84000,
                day: 12, hour: 15, minute: 30,
                notes: "Traditional tatami suite with private cedar onsen and Japanese breakfast."
            )
        ]

        return TripData(
            tripName: "Kyoto Autumn 2026",
            currencyCode: "EUR",
            travelers: travelers,
            expenses: expenses,
            settlements: []
        )
    }
}
