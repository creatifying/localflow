import AppKit
import SwiftUI

struct DictationOverlay: View {
    let recording: Bool
    let text: String
    let level: () -> Double
    private let reducedMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    private let lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        TimelineView(.animation(minimumInterval: lowPower ? 1.0 / 12 : 1.0 / 24, paused: reducedMotion || !recording)) { context in
            OverlayFace(recording: recording, text: text,
                        phase: reducedMotion ? 0 : context.date.timeIntervalSinceReferenceDate,
                        level: reducedMotion ? 0.35 : (recording ? level() : 0), reducedMotion: reducedMotion)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(recording ? "Listening. Release your hold key to paste. Escape cancels." : "Transcribing on your Mac.")
    }
}

struct OverlayFace: View {
    let recording: Bool
    let text: String
    let phase: Double
    let level: Double
    let reducedMotion: Bool

    var body: some View {
        HStack(spacing: 10) {
            if recording {
                Canvas { context, size in
                    for index in 0..<7 {
                        let offset = Double(index)
                        let centerWeight = 1 - abs(offset - 3) / 6
                        let movement = reducedMotion ? 0.55 : 0.5 + 0.5 * sin(phase * 6.5 + offset * 0.82)
                        let height = 3 + (5 + 15 * level) * centerWeight * (0.4 + 0.6 * movement)
                        let rect = CGRect(x: 2 + CGFloat(index) * 4.5, y: (size.height - height) / 2, width: 2.5, height: height)
                        context.fill(Path(roundedRect: rect, cornerRadius: 1.25), with: .color(.red))
                    }
                }
                .frame(width: 34, height: 24)
            } else {
                Image(systemName: "waveform").foregroundStyle(.mint)
            }
            Text(text).font(.system(size: 13, weight: .medium)).foregroundStyle(.primary)
        }
        .frame(width: 300, height: 46)
        .background(.regularMaterial, in: Capsule())
    }
}
