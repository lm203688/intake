import SwiftUI

// MARK: - Desk theme
//
// Same bench as Field Notes and Drift: black ground, one warm accent, thin
// rules. Intake leans on a cooler signal colour because the subject here is a
// ledger rather than an instrument.

enum Ink {
    static let ground = Color(red: 0.043, green: 0.043, blue: 0.047)
    static let panel = Color(red: 0.086, green: 0.086, blue: 0.094)
    static let panelLift = Color(red: 0.125, green: 0.125, blue: 0.135)
    static let rule = Color.white.opacity(0.12)
    static let dim = Color.white.opacity(0.45)
    static let body = Color.white.opacity(0.82)
    static let accent = Color(red: 0.910, green: 0.722, blue: 0.294)
    static let signal = Color(red: 0.478, green: 0.796, blue: 0.812)
    static let alarm = Color(red: 0.878, green: 0.412, blue: 0.365)
    static let ok = Color(red: 0.482, green: 0.847, blue: 0.561)
}

enum Face {
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func label(_ size: CGFloat = 11) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

// MARK: - Small parts

struct SheetRule: View {
    var body: some View {
        Rectangle()
            .fill(Ink.rule)
            .frame(height: 1)
    }
}

struct Caption: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(Face.label())
            .tracking(1.6)
            .foregroundStyle(Ink.dim)
    }
}

struct InstrumentButton: View {
    let title: String
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Face.mono(15, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(enabled ? Ink.accent.opacity(0.15) : Ink.panel)
                .overlay(
                    Rectangle().stroke(enabled ? Ink.accent.opacity(0.7) : Ink.rule, lineWidth: 1)
                )
                .foregroundStyle(enabled ? Ink.accent : Ink.dim)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct QuietButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Face.label(12))
                .foregroundStyle(Ink.dim)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Haptics

enum Tap {
    static func ok() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }

    static func missed() {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }

    static func settle() {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }
}
