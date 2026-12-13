import SwiftUI

// MARK: - The desk
//
// One card at a time. Tap a card to lift it, tap a bay to file it. A wrong bay
// costs a strike and the card stays in your hand.

struct PlayView: View {
    @EnvironmentObject private var progress: Progress

    let batch: Batch
    var isDaily: Bool = false
    var dayKey: String? = nil
    var preview: Bool = false
    var previewVerdict: Bool = false
    var onExit: (() -> Void)? = nil

    @State private var tray: [Item]
    @State private var held: Item?
    @State private var placed: [String: Int] = [:]
    @State private var strikes = 0
    @State private var score = 0
    @State private var finished = false
    @State private var failed = false
    @State private var shaking: String?
    @State private var settled = false

    init(batch: Batch, isDaily: Bool = false, dayKey: String? = nil,
         preview: Bool = false, previewVerdict: Bool = false,
         onExit: (() -> Void)? = nil) {
        self.batch = batch
        self.isDaily = isDaily
        self.dayKey = dayKey
        self.preview = preview
        self.previewVerdict = previewVerdict
        self.onExit = onExit
        _tray = State(initialValue: previewVerdict ? [] : batch.items)
        _placed = State(initialValue: previewVerdict
                        ? Dictionary(uniqueKeysWithValues: batch.bays.map { ($0.id, $0.required) })
                        : [:])
        _score = State(initialValue: previewVerdict ? batch.total : 0)
        _finished = State(initialValue: previewVerdict)
    }

    private var filed: Int {
        placed.values.reduce(0, +)
    }

    private var starsEarned: Int {
        switch strikes {
        case 0: return 3
        case 1: return 2
        default: return 1
        }
    }

    var body: some View {
        ZStack {
            Ink.ground.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    bays
                    Spacer(minLength: 4)
                    trayArea
                    heldArea
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 22)
            }

            if finished { verdict }
            if failed { failure }
        }
        .onAppear { settled = true }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Caption(text: isDaily ? "DAILY SHEET" : "SHEET \(String(format: "%02d", batch.index))")
                Spacer()
                Text("\(filed)/\(batch.total)")
                    .font(Face.mono(13, weight: .medium))
                    .foregroundStyle(Ink.dim)
            }

            Text(batch.title)
                .font(Face.mono(22, weight: .semibold))
                .foregroundStyle(Ink.body)
                .lineLimit(2)
                .minimumScaleFactor(0.7)

            Text(batch.rule)
                .font(Face.label(12))
                .foregroundStyle(Ink.dim)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 14) {
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Rectangle()
                            .fill(i < strikes ? Ink.alarm : Ink.rule)
                            .frame(width: 14, height: 4)
                    }
                }
                Text("STRIKES")
                    .font(Face.label(9))
                    .tracking(1.2)
                    .foregroundStyle(Ink.dim)
                Spacer()
                Text("SCORE \(score)")
                    .font(Face.label(10))
                    .foregroundStyle(Ink.dim)
            }

            SheetRule()
        }
    }

    // MARK: Bays

    private var bays: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)],
                  spacing: 10) {
            ForEach(batch.bays) { bay in
                bayCard(bay)
            }
        }
    }

    private func bayCard(_ bay: Bay) -> some View {
        let done = placed[bay.id, default: 0]
        let full = done >= bay.required
        let active = held != nil && !full
        return Button {
            place(bay)
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .top, spacing: 4) {
                    Text(bay.label)
                        .font(Face.mono(13, weight: .semibold))
                        .foregroundStyle(bay.id == "Q" ? Ink.alarm : Ink.body)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 2)
                    Text("\(done)/\(bay.required)")
                        .font(Face.label(10))
                        .foregroundStyle(full ? Ink.ok : Ink.dim)
                }

                Text(bay.detail)
                    .font(Face.label(9))
                    .tracking(1.1)
                    .foregroundStyle(Ink.dim)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Ink.rule)
                        Rectangle()
                            .fill(bay.id == "Q" ? Ink.alarm : Ink.signal)
                            .frame(width: geo.size.width * fraction(done, bay.required))
                    }
                }
                .frame(height: 3)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(full ? Ink.panel.opacity(0.5) : Ink.panel)
            .overlay(
                Rectangle().stroke(active ? Ink.accent.opacity(0.8) : (full ? Ink.rule.opacity(0.5) : Ink.rule),
                                   lineWidth: 1)
            )
            .offset(x: shaking == bay.id ? 5 : 0)
            .animation(.interpolatingSpring(stiffness: 220, damping: 9), value: shaking)
        }
        .buttonStyle(.plain)
        .disabled(full || held == nil || finished || failed)
    }

    private func fraction(_ done: Int, _ required: Int) -> CGFloat {
        guard required > 0 else { return 0 }
        return min(CGFloat(done) / CGFloat(required), 1)
    }

    // MARK: Tray

    private var trayArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Caption(text: "TRAY — \(tray.count) LEFT")
                Spacer()
                if tray.count > 4 {
                    Text("+\(tray.count - 4)")
                        .font(Face.label(10))
                        .foregroundStyle(Ink.accent)
                }
            }

            if tray.isEmpty {
                Text("Tray clear.")
                    .font(Face.label(11))
                    .foregroundStyle(Ink.dim)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 10)
            } else {
                HStack(spacing: 9) {
                    ForEach(Array(tray.prefix(4))) { item in
                        CardFace(item: item, lifted: false)
                            .onTapGesture { lift(item) }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private var heldArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            Caption(text: "IN HAND")
            HStack(spacing: 12) {
                if let item = held {
                    CardFace(item: item, lifted: true)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Fits: \(fits(item))")
                            .font(Face.mono(12, weight: .medium))
                            .foregroundStyle(Ink.accent)
                        Text("Tap a bay with the same key.")
                            .font(Face.label(10))
                            .foregroundStyle(Ink.dim)
                        QuietButton(title: "PUT IT BACK") { putBack() }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Nothing in hand.")
                            .font(Face.mono(13))
                            .foregroundStyle(Ink.dim)
                        Text("Tap a card in the tray to lift it.")
                            .font(Face.label(10))
                            .foregroundStyle(Ink.dim)
                    }
                    Spacer()
                }
            }
            .frame(height: 116, alignment: .top)
        }
    }

    private func fits(_ item: Item) -> String {
        let key = IntakeRules.key(for: item, in: batch)
        if key == "Q" { return "QUARANTINE" }
        if batch.axis == .pairing {
            return "\(item.era) · \(item.medium.rawValue)"
        }
        return batch.axis == .era ? "\(item.era)" : item.medium.rawValue
    }

    // MARK: Marks

    private func lift(_ item: Item) {
        guard held == nil, !finished, !failed else { return }
        withAnimation(.easeOut(duration: 0.18)) {
            tray.removeAll { $0.id == item.id }
            held = item
        }
        Tap.ok()
    }

    private func putBack() {
        guard let item = held else { return }
        withAnimation(.easeOut(duration: 0.18)) {
            tray.insert(item, at: 0)
            held = nil
        }
    }

    private func place(_ bay: Bay) {
        guard let item = held, !finished, !failed else { return }
        let key = IntakeRules.key(for: item, in: batch)
        if key == bay.id {
            withAnimation(.easeOut(duration: 0.22)) {
                placed[bay.id, default: 0] += 1
                score += item.urgent ? 2 : 1
                held = nil
            }
            Tap.settle()
            if tray.isEmpty && placed.values.reduce(0, +) == batch.total {
                complete()
            }
        } else {
            withAnimation { strikes += 1 }
            shaking = bay.id
            Tap.missed()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { shaking = nil }
            if strikes >= 3 { failureNow() }
        }
    }

    private func complete() {
        let earned = starsEarned
        if !preview {
            if isDaily, let key = dayKey {
                progress.recordDaily(dateKey: key, stars: earned)
            } else {
                progress.record(index: batch.index, stars: earned)
            }
        }
        withAnimation(.easeInOut(duration: 0.3)) { finished = true }
    }

    private func failureNow() {
        withAnimation(.easeInOut(duration: 0.3)) { failed = true }
    }

    // MARK: Verdicts

    private var verdict: some View {
        ZStack {
            Ink.ground.opacity(0.85).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Caption(text: "SHEET CLOSED")
                Text(batch.title)
                    .font(Face.mono(20, weight: .semibold))
                    .foregroundStyle(Ink.body)
                StarsRow(stars: starsEarned)
                Text("\(batch.total) cards filed. Score \(score). Strikes \(strikes).")
                    .font(Face.label(12))
                    .foregroundStyle(Ink.dim)
                SheetRule()
                InstrumentButton(title: isDaily ? "BACK TO DESK" : "NEXT SHEET") {
                    onExit?()
                }
                QuietButton(title: "DESK") { onExit?() }
            }
            .padding(24)
            .background(Ink.panel)
            .overlay(Rectangle().stroke(Ink.rule, lineWidth: 1))
            .padding(30)
        }
    }

    private var failure: some View {
        ZStack {
            Ink.ground.opacity(0.85).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Caption(text: "STRIKED OUT")
                Text("Three wrong bays. The tray goes back to the shelf.")
                    .font(Face.mono(16))
                    .foregroundStyle(Ink.body)
                    .fixedSize(horizontal: false, vertical: true)
                SheetRule()
                InstrumentButton(title: "TRY AGAIN") {
                    reset()
                }
                QuietButton(title: "DESK") { onExit?() }
            }
            .padding(24)
            .background(Ink.panel)
            .overlay(Rectangle().stroke(Ink.rule, lineWidth: 1))
            .padding(30)
        }
    }

    private func reset() {
        withAnimation(.easeInOut(duration: 0.25)) {
            tray = batch.items
            held = nil
            placed = [:]
            strikes = 0
            score = 0
            finished = false
            failed = false
        }
    }
}

// MARK: - Card

struct CardFace: View {
    let item: Item
    var lifted: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Text("\(item.era)")
                    .font(Face.mono(18, weight: .semibold))
                    .foregroundStyle(Ink.body)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: item.medium.glyph)
                    .font(.system(size: 11))
                    .foregroundStyle(Ink.dim)
            }

            Text(item.medium.rawValue)
                .font(Face.label(8))
                .tracking(0.8)
                .foregroundStyle(Ink.dim)
                .lineLimit(1)

            Spacer(minLength: 0)

            if item.condition.isQuarantine {
                Text(item.condition.rawValue)
                    .font(Face.label(8))
                    .tracking(0.8)
                    .foregroundStyle(Ink.alarm)
            } else if item.urgent {
                Text("PRIORITY")
                    .font(Face.label(8))
                    .tracking(0.8)
                    .foregroundStyle(Ink.accent)
            } else {
                Text("INTACT")
                    .font(Face.label(8))
                    .tracking(0.8)
                    .foregroundStyle(Ink.dim.opacity(0.7))
            }
        }
        .padding(9)
        .frame(width: 84, height: 104, alignment: .topLeading)
        .background(lifted ? Ink.panelLift : Ink.panel)
        .overlay(
            Rectangle().stroke(lifted ? Ink.accent : Ink.rule, lineWidth: 1)
        )
        .scaleEffect(lifted ? 1.02 : 1)
    }
}

struct StarsRow: View {
    let stars: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { i in
                Rectangle()
                    .fill(i < stars ? Ink.accent : Ink.rule)
                    .frame(width: 26, height: 6)
            }
            Text("\(stars)/3")
                .font(Face.label(11))
                .foregroundStyle(Ink.dim)
        }
    }
}
