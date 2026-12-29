import Foundation
import SwiftUI

struct Traveler: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let name: String
    let isCurrentUser: Bool

    var initials: String {
        String(name.prefix(1)).localizedUppercase
    }

    var displayNameWithYou: String {
        isCurrentUser ? "\(name) (You)" : name
    }
}
