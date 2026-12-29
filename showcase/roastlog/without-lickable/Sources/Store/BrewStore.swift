import Foundation
import Observation

enum AppTab: Hashable {
    case journal
    case timer
}

@Observable
@MainActor
final class BrewStore {
    var brews: [Brew] = []
    var selectedTab: AppTab = .journal

    private let storageURL: URL

    init(fileManager: FileManager = .default) {
        let directory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        self.storageURL = directory.appendingPathComponent("roastlog_brews.json")
        loadBrews()
    }

    var totalBrewCount: Int {
        brews.count
    }

    var averageRating: Double {
        guard !brews.isEmpty else { return 0 }
        let total = brews.reduce(0) { $0 + $1.rating }
        return Double(total) / Double(brews.count)
    }

    var favoriteCount: Int {
        brews.filter(\.isFavorite).count
    }

    func brew(for id: UUID) -> Brew? {
        brews.first { $0.id == id }
    }

    func addBrew(_ brew: Brew) {
        brews.insert(brew, at: 0)
        saveBrews()
    }

    func deleteBrew(_ brew: Brew) {
        brews.removeAll { $0.id == brew.id }
        saveBrews()
    }

    func deleteBrew(id: UUID) {
        brews.removeAll { $0.id == id }
        saveBrews()
    }

    func toggleFavorite(id: UUID) {
        guard let index = brews.firstIndex(where: { $0.id == id }) else { return }
        brews[index].isFavorite.toggle()
        saveBrews()
    }

    func updateRating(id: UUID, rating: Int) {
        guard let index = brews.firstIndex(where: { $0.id == id }) else { return }
        brews[index].rating = min(max(rating, 1), 5)
        saveBrews()
    }

    private func loadBrews() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            brews = Brew.sampleBrews
            saveBrews()
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode([Brew].self, from: data)
            brews = decoded
        } catch {
            brews = Brew.sampleBrews
            saveBrews()
        }
    }

    private func saveBrews() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(brews)
            try data.write(to: storageURL, options: [.atomic])
        } catch {
            // Silently ignore disk persistence failure in offline mode
        }
    }
}
