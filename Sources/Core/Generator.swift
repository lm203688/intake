import Foundation

// MARK: - Sheet generator
//
// Twenty-four sheets are shipped as rules plus a seed; the items themselves are
// generated so the desk can be extended without shipping new data files.

enum IntakeGenerator {
    static let sheetCount = 24

    static let titles: [String] = [
        "Baseline", "First Overflow", "Two Cabinets", "Water Damage", "The 1966 Box",
        "Repeat Offender", "Mould Watch", "Quarantine Bay", "Cellar Sweep", "Torn Edges",
        "Carrier Shift", "Half-Plate", "Tape Rot", "Nitrate Alert", "Sampler Drawer",
        "Cold Room", "Mixed Lot", "Double Key", "Year And Carrier", "Cross Filing",
        "Deep Stack", "The Long Bay", "Night Shift", "Final Intake"
    ]

    static func batch(index: Int, seed: UInt64) -> Batch {
        let clamped = min(max(index, 1), sheetCount)
        var noise = Noise(seed: seed &+ UInt64(clamped) &* 7919)

        let family: Family
        switch clamped {
        case 1...6: family = .era
        case 7...12: family = .eraQuarantine
        case 13...18: family = .mediumQuarantine
        default: family = .pairing
        }

        let count: Int
        switch family {
        case .era: count = 8 + (clamped % 3) * 2
        case .eraQuarantine: count = 12 + (clamped % 3) * 2
        case .mediumQuarantine: count = 14 + (clamped % 3) * 2
        case .pairing: count = 18 + (clamped % 3) * 2
        }

        let eras: [Int]
        let media: [Medium]
        switch family {
        case .pairing:
            eras = Array(IntakeRules.eraLabels.shuffled(using: &noise).prefix(3))
            media = Array(Medium.allCases.shuffled(using: &noise).prefix(3))
        case .mediumQuarantine:
            eras = IntakeRules.eraLabels
            media = Array(Medium.allCases.shuffled(using: &noise).prefix(3))
        case .era, .eraQuarantine:
            eras = IntakeRules.eraLabels
            media = Medium.allCases
        }

        var items: [Item] = []
        var guardCount = 0
        while items.count < count && guardCount < 400 {
            guardCount += 1
            let era = eras[noise.int(eras.count)]
            let medium = media[noise.int(media.count)]
            let condition: Condition
            switch family {
            case .era:
                condition = .intact
            default:
                condition = noise.int(10) < 3 ? (noise.int(2) == 0 ? .damp : .torn) : .intact
            }
            let urgent = clamped >= 10 && noise.int(10) < 2
            items.append(Item(era: era, medium: medium, condition: condition, urgent: urgent))
        }

        let quarantine = family != .era
        let axis: Axis
        switch family {
        case .era, .eraQuarantine: axis = .era
        case .mediumQuarantine: axis = .medium
        case .pairing: axis = .pairing
        }

        // Build bays from the items that actually arrived, so the manifest never
        // asks for something the tray cannot supply.
        var counts: [String: Int] = [:]
        var labels: [String: (String, String)] = [:]
        for item in items {
            var key: String
            var label: String
            var detail: String
            if quarantine && item.condition.isQuarantine {
                key = "Q"
                label = "QUARANTINE"
                detail = "DAMP / TORN"
            } else {
                switch axis {
                case .era:
                    key = "\(item.era)"
                    label = "\(item.era)"
                    detail = "DECADE"
                case .medium:
                    key = item.medium.rawValue
                    label = item.medium.rawValue
                    detail = "CARRIER"
                case .pairing:
                    key = "\(item.era)|\(item.medium.rawValue)"
                    label = "\(item.era) · \(item.medium.rawValue)"
                    detail = "PAIR"
                }
            }
            counts[key, default: 0] += 1
            labels[key] = (label, detail)
        }

        var bays: [Bay] = counts.keys.sorted { a, b in
            if a == "Q" { return false }
            if b == "Q" { return true }
            return a < b
        }.map { key in
            let meta = labels[key] ?? (key, "")
            return Bay(id: key, label: meta.0, detail: meta.1, required: counts[key] ?? 0)
        }

        let title = "SHEET \(String(format: "%02d", clamped)) — \(titles[clamped - 1])"
        let rule = ruleText(for: family)
        return Batch(index: clamped, title: title, rule: rule, axis: axis,
                     quarantine: quarantine, urgentBonus: clamped >= 10,
                     bays: bays, items: items)
    }

    enum Family {
        case era, eraQuarantine, mediumQuarantine, pairing
    }

    static func ruleText(for family: Family) -> String {
        switch family {
        case .era:
            return "One bay per decade. Read the year on the card."
        case .eraQuarantine:
            return "Decade bays, plus QUARANTINE for anything damp or torn. Pull the damaged first."
        case .mediumQuarantine:
            return "Key on the carrier — paper, film, tape, plate — and quarantine the damaged."
        case .pairing:
            return "Year and carrier together. A card only fits the bay that matches both."
        }
    }

    /// A stable seed for a calendar day, used by the daily sheet.
    static func dailySeed(for date: Date) -> UInt64 {
        let comps = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        let y = UInt64(comps.year ?? 2026)
        let m = UInt64(comps.month ?? 1)
        let d = UInt64(comps.day ?? 1)
        return 100_000 &+ y &* 372 &+ m &* 31 &+ d
    }

    static func dailyBatch(date: Date) -> Batch {
        let base = batch(index: sheetCount, seed: dailySeed(for: date))
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        return Batch(index: 0, title: "DAILY SHEET — \(formatter.string(from: date))",
                     rule: base.rule, axis: base.axis, quarantine: base.quarantine,
                     urgentBonus: true, bays: base.bays, items: base.items)
    }
}

// MARK: - Shuffling with our own noise

extension Array {
    func shuffled(using noise: inout Noise) -> [Element] {
        var copy = self
        guard copy.count > 1 else { return copy }
        for i in stride(from: copy.count - 1, to: 0, by: -1) {
            let j = noise.int(i + 1)
            copy.swapAt(i, j)
        }
        return copy
    }
}
