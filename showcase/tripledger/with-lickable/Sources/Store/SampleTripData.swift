import Foundation

enum SampleTripData {
    static let tripTitle = "Kyoto Autumn 2026"

    static let maya = Traveler(id: "maya", name: "Maya", isCurrentUser: true)
    static let jonas = Traveler(id: "jonas", name: "Jonas", isCurrentUser: false)
    static let priya = Traveler(id: "priya", name: "Priya", isCurrentUser: false)
    static let sam = Traveler(id: "sam", name: "Sam", isCurrentUser: false)

    static let travelers: [Traveler] = [maya, jonas, priya, sam]
    static let allTravelerIDs: [Traveler.ID] = travelers.map(\.id)

    static func kyotoDate(month: Int, day: Int, hour: Int = 12) -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = 0
        return Calendar(identifier: .gregorian).date(from: components) ?? .now
    }

    static func defaultExpenses() -> [Expense] {
        [
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111101") ?? UUID(),
                title: "Ryokan Higashiyama (3 Nights)",
                amountCents: 84000,
                category: .lodging,
                payerID: maya.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 12, hour: 15),
                notes: "Three nights in tatami suites with morning breakfast included."
            ),
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111102") ?? UUID(),
                title: "Shinkansen Tokyo → Kyoto",
                amountCents: 36000,
                category: .transit,
                payerID: jonas.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 12, hour: 11),
                notes: "Nozomi reserved seats from Tokyo Station to Kyoto Station."
            ),
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111103") ?? UUID(),
                title: "Pontocho Kaiseki Dinner",
                amountCents: 24800,
                category: .dining,
                payerID: priya.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 12, hour: 20),
                notes: "Seasonal autumn tasting menu along Pontocho Alley."
            ),
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111104") ?? UUID(),
                title: "Arashiyama Bamboo & River Boat",
                amountCents: 9600,
                category: .activities,
                payerID: sam.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 13, hour: 10),
                notes: "Tenryu-ji garden entry and Katsura River wooden boat rental."
            ),
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111105") ?? UUID(),
                title: "Nishiki Market Tasting & Matcha",
                amountCents: 7450,
                category: .dining,
                payerID: maya.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 13, hour: 14),
                notes: "Yuba skewers, tamagoyaki, roasted chestnuts, and Uji ceremonial matcha."
            ),
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111106") ?? UUID(),
                title: "Fushimi Inari & Kiyomizu Passes",
                amountCents: 6400,
                category: .activities,
                payerID: jonas.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 14, hour: 9),
                notes: "Temple admission tickets and evening autumn illumination pass."
            ),
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111107") ?? UUID(),
                title: "7-Eleven Snacks & ICOCA Top-Ups",
                amountCents: 5200,
                category: .groceries,
                payerID: sam.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 14, hour: 18),
                notes: "Onigiri, bottled green tea, and shared local bus ICOCA credit."
            ),
            Expense(
                id: UUID(uuidString: "11111111-1111-4111-8111-111111111108") ?? UUID(),
                title: "Gion Ramen & Highballs",
                amountCents: 11850,
                category: .dining,
                payerID: priya.id,
                splitMode: .equal,
                participantIDs: allTravelerIDs,
                date: kyotoDate(month: 11, day: 15, hour: 21),
                notes: "Late-night yuzu shio ramen, gyoza, and Japanese whisky highballs."
            )
        ]
    }
}
