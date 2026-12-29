import Foundation
import Observation

@MainActor
@Observable
final class BrewStore {
    private(set) var brews: [Brew] = []
    private let storageURL: URL

    init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.storageURL = appSupport
                .appendingPathComponent("RoastLog", isDirectory: true)
                .appendingPathComponent("brews.json")
        }
        load()
    }

    var totalBrews: Int {
        brews.count
    }

    var favoriteCount: Int {
        brews.count(where: \.isFavorite)
    }

    var averageRating: Double {
        guard !brews.isEmpty else { return 0 }
        let sum = brews.reduce(0) { $0 + $1.rating }
        return Double(sum) / Double(brews.count)
    }

    var formattedAverageRating: String {
        guard !brews.isEmpty else { return "—" }
        return String(format: "%.1f", averageRating)
    }

    func brew(for id: UUID) -> Brew? {
        brews.first { $0.id == id }
    }

    func filteredBrews(searchText: String, methodFilter: BrewMethodFilter) -> [Brew] {
        brews.filter { brew in
            let matchesMethod = methodFilter.method.map { brew.method == $0 } ?? true
            return matchesMethod && brew.matches(query: searchText)
        }
    }

    func addBrew(_ brew: Brew) {
        brews.insert(brew, at: 0)
        persist()
    }

    func deleteBrew(id: UUID) {
        brews.removeAll { $0.id == id }
        persist()
    }

    func toggleFavorite(id: UUID) {
        guard let index = brews.firstIndex(where: { $0.id == id }) else { return }
        brews[index].isFavorite.toggle()
        persist()
    }

    func updateRating(id: UUID, rating: Int) {
        guard let index = brews.firstIndex(where: { $0.id == id }) else { return }
        brews[index].rating = min(max(rating, 1), 5)
        persist()
    }

    private func load() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: storageURL.path) else {
            brews = Brew.sampleBrews
            persist()
            return
        }

        do {
            let data = try Data(contentsOf: storageURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            brews = try decoder.decode([Brew].self, from: data)
        } catch {
            brews = Brew.sampleBrews
            persist()
        }
    }

    private func persist() {
        do {
            let directory = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(brews)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            // Local persistence failure is non-fatal for offline preview sessions.
        }
    }
}
