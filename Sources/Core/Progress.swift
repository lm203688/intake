import Foundation

// MARK: - Desk state
//
// Stars are the only permanent record. A sheet unlocks the next one; the daily
// sheet keeps its own ledger keyed by date.

final class Progress: ObservableObject {
    @Published private(set) var stars: [Int: Int] = [:]
    @Published private(set) var daily: [String: Int] = [:]

    private let key = "intake.progress.v1"

    init() {
        load()
    }

    var totalStars: Int {
        stars.values.reduce(0, +)
    }

    var completedSheets: Int {
        stars.values.filter { $0 > 0 }.count
    }

    var highestUnlocked: Int {
        var open = 1
        while open < IntakeGenerator.sheetCount && stars[open, default: 0] > 0 {
            open += 1
        }
        return open
    }

    func stars(for index: Int) -> Int {
        stars[index, default: 0]
    }

    func isUnlocked(_ index: Int) -> Bool {
        index == 1 || stars[index - 1, default: 0] > 0
    }

    func record(index: Int, stars earned: Int) {
        guard index > 0 else { return }
        if earned > stars[index, default: 0] {
            stars[index] = earned
        }
        save()
    }

    func recordDaily(dateKey: String, stars earned: Int) {
        if earned > daily[dateKey, default: 0] {
            daily[dateKey] = earned
        }
        save()
    }

    func dailyStars(dateKey: String) -> Int {
        daily[dateKey, default: 0]
    }

    // MARK: Persistence

    private struct Snapshot: Codable {
        var stars: [String: Int]
        var daily: [String: Int]
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        stars = Dictionary(uniqueKeysWithValues: snap.stars.compactMap { k, v in
            Int(k).map { ($0, v) }
        })
        daily = snap.daily
    }

    private func save() {
        let snap = Snapshot(stars: Dictionary(uniqueKeysWithValues: stars.map { ("\($0.key)", $0.value) }),
                            daily: daily)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
