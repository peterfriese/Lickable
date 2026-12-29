import Foundation

struct Settlement: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let fromTravelerID: Traveler.ID
    let toTravelerID: Traveler.ID
    let amountCents: Int
    let date: Date
    let note: String

    init(
        id: UUID = UUID(),
        fromTravelerID: Traveler.ID,
        toTravelerID: Traveler.ID,
        amountCents: Int,
        date: Date = .now,
        note: String = ""
    ) {
        self.id = id
        self.fromTravelerID = fromTravelerID
        self.toTravelerID = toTravelerID
        self.amountCents = amountCents
        self.date = date
        self.note = note
    }
}

struct SuggestedSettlement: Identifiable, Hashable, Sendable {
    let from: Traveler
    let to: Traveler
    let amountCents: Int

    var id: String {
        "\(from.id)->\(to.id)-\(amountCents)"
    }
}

struct TravelerBalance: Identifiable, Hashable, Sendable {
    let traveler: Traveler
    let paidCents: Int
    let fairShareCents: Int
    let settledOutCents: Int
    let settledInCents: Int

    var id: Traveler.ID { traveler.id }

    /// Positive means the traveler is owed money; negative means the traveler owes money.
    var netBalanceCents: Int {
        paidCents - fairShareCents + settledOutCents - settledInCents
    }
}
