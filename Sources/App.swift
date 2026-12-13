import SwiftUI

// MARK: - Entry

@main
struct IntakeApp: App {
    @StateObject private var progress = Progress()

    var body: some Scene {
        WindowGroup {
            DeskRoot()
                .environmentObject(progress)
                .preferredColorScheme(.dark)
                .tint(Ink.accent)
        }
    }
}

// MARK: - Root

struct DeskRoot: View {
    private var route: String? {
        ProcessInfo.processInfo.arguments
            .first { $0.hasPrefix("--screen=") }?
            .replacingOccurrences(of: "--screen=", with: "")
    }

    var body: some View {
        ZStack {
            Ink.ground.ignoresSafeArea()
            if let route {
                PreviewRoute(name: route)
            } else {
                HomeView()
            }
        }
    }
}

struct PreviewRoute: View {
    let name: String

    var body: some View {
        switch name {
        case "play":
            PlayView(batch: IntakeGenerator.batch(index: 8, seed: 1), preview: true)
        case "verdict":
            PlayView(batch: IntakeGenerator.batch(index: 20, seed: 1), preview: true, previewVerdict: true)
        default:
            HomeView()
        }
    }
}

// MARK: - Home

struct ActiveSheet: Identifiable {
    let id = UUID()
    let batch: Batch
    let isDaily: Bool
    let dayKey: String?
}

struct HomeView: View {
    @EnvironmentObject private var progress: Progress
    @State private var active: ActiveSheet?

    private var today: Date { Date() }
    private var dayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.timeZone = TimeZone(identifier: "UTC")
        return f.string(from: today)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                masthead
                dailyCard
                sheetGrid
                footer
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 28)
        }
        .background(Ink.ground)
        .fullScreenCover(item: $active) { sheet in
            PlayView(batch: sheet.batch, isDaily: sheet.isDaily, dayKey: sheet.dayKey) {
                active = nil
            }
        }
    }

    private var masthead: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("INTAKE")
                .font(Face.mono(32, weight: .semibold))
                .tracking(3)
                .foregroundStyle(Ink.body)
            Text("COMPILE ERRORS · FILE DESK")
                .font(Face.label(10))
                .tracking(2)
                .foregroundStyle(Ink.dim)
            SheetRule().padding(.top, 4)
            HStack(spacing: 18) {
                stat("\(progress.completedSheets)/\(IntakeGenerator.sheetCount)", "SHEETS CLOSED")
                stat("\(progress.totalStars)", "STARS")
                stat("\(progress.highestUnlocked)", "OPEN SHEET")
            }
            .padding(.top, 6)
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(Face.mono(17, weight: .medium))
                .foregroundStyle(Ink.body)
            Text(label)
                .font(Face.label(9))
                .tracking(1.2)
                .foregroundStyle(Ink.dim)
        }
    }

    private var dailyCard: some View {
        let batch = IntakeGenerator.dailyBatch(date: today)
        let stars = progress.dailyStars(dateKey: dayKey)
        return Button {
            active = ActiveSheet(batch: batch, isDaily: true, dayKey: dayKey)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Caption(text: "DAILY SHEET")
                    Spacer()
                    Text(stars > 0 ? "\(stars)/3" : "NEW")
                        .font(Face.label(10))
                        .foregroundStyle(stars > 0 ? Ink.ok : Ink.accent)
                }
                Text(dayKey)
                    .font(Face.mono(20, weight: .semibold))
                    .foregroundStyle(Ink.body)
                Text("One desk, same cards for everyone today.")
                    .font(Face.label(11))
                    .foregroundStyle(Ink.dim)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Ink.panelLift)
            .overlay(Rectangle().stroke(Ink.accent.opacity(0.5), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var sheetGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Caption(text: "SHEETS")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10),
                                GridItem(.flexible(), spacing: 10)],
                      spacing: 10) {
                ForEach(1...IntakeGenerator.sheetCount, id: \.self) { index in
                    sheetTile(index)
                }
            }
        }
    }

    private func sheetTile(_ index: Int) -> some View {
        let stars = progress.stars(for: index)
        let open = progress.isUnlocked(index)
        return Button {
            guard open else { return }
            active = ActiveSheet(batch: IntakeGenerator.batch(index: index, seed: 1),
                                 isDaily: false, dayKey: nil)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(format: "%02d", index))
                    .font(Face.mono(16, weight: .semibold))
                    .foregroundStyle(open ? Ink.body : Ink.dim.opacity(0.5))
                HStack(spacing: 3) {
                    if open {
                        ForEach(0..<3, id: \.self) { i in
                            Rectangle()
                                .fill(i < stars ? Ink.accent : Ink.rule)
                                .frame(width: 10, height: 3)
                        }
                    } else {
                        Image(systemName: "lock")
                            .font(.system(size: 9))
                            .foregroundStyle(Ink.dim.opacity(0.6))
                    }
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Ink.panel)
            .overlay(Rectangle().stroke(open ? Ink.rule : Ink.rule.opacity(0.4), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!open)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            SheetRule()
            Text("Every sheet is short by design. Wrong bays cost a strike; three strikes closes the sheet.")
                .font(Face.label(10))
                .foregroundStyle(Ink.dim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 8)
    }
}
