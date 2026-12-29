import SwiftUI

enum ExpenseCategory: String, CaseIterable, Identifiable, Hashable, Codable, Sendable {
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

    var tintColor: Color {
        switch self {
        case .dining: .orange
        case .transit: .blue
        case .lodging: .indigo
        case .activities: .teal
        case .groceries: .green
        }
    }
}
