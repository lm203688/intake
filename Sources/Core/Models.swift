import Foundation

// MARK: - Vocabulary
//
// Intake is a sorting desk. A sheet arrives, the manifest says what each bay
// wants, and the tray has to end empty. Nothing here knows about SwiftUI.

enum Medium: String, CaseIterable, Identifiable {
    case paper = "PAPER"
    case film = "FILM"
    case tape = "TAPE"
    case plate = "PLATE"

    var id: String { rawValue }

    var glyph: String {
        switch self {
        case .paper: return "doc.text"
        case .film: return "film"
        case .tape: return "recordingtape"
        case .plate: return "square.stack.3d.up"
        }
    }
}

enum Condition: String, CaseIterable {
    case intact = "INTACT"
    case damp = "DAMP"
    case torn = "TORN"

    var isQuarantine: Bool { self != .intact }
}

/// Which attribute the bays are keyed on for a given sheet.
enum Axis {
    case era
    case medium
    case pairing
}

struct Item: Identifiable, Equatable {
    let id: UUID
    let era: Int
    let medium: Medium
    let condition: Condition
    let urgent: Bool

    init(id: UUID = UUID(), era: Int, medium: Medium, condition: Condition, urgent: Bool = false) {
        self.id = id
        self.era = era
        self.medium = medium
        self.condition = condition
        self.urgent = urgent
    }
}

struct Bay: Identifiable, Equatable {
    let id: String       // sorting key, e.g. "1966" or "Q"
    let label: String
    let detail: String
    var required: Int
}

struct Batch: Identifiable {
    let index: Int
    let title: String
    let rule: String
    let axis: Axis
    let quarantine: Bool
    let urgentBonus: Bool
    let bays: [Bay]
    let items: [Item]

    var id: Int { index }
    var total: Int { items.count }
}

// MARK: - Sorting rules

enum IntakeRules {
    static let eraLabels = [1958, 1966, 1974, 1981, 1990]

    static func key(for item: Item, in batch: Batch) -> String {
        if batch.quarantine && item.condition.isQuarantine { return "Q" }
        switch batch.axis {
        case .era:
            return "\(item.era)"
        case .medium:
            return item.medium.rawValue
        case .pairing:
            return "\(item.era)|\(item.medium.rawValue)"
        }
    }
}

// MARK: - Deterministic noise
//
// Every sheet is generated from a stored seed, so a daily sheet is identical
// on every device that opens it on the same day.

struct Noise {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }

    mutating func int(_ bound: Int) -> Int {
        guard bound > 0 else { return 0 }
        return Int(next() % UInt64(bound))
    }

    mutating func pick<T>(_ values: [T]) -> T {
        values[int(values.count)]
    }
}
