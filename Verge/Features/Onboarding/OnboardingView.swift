import SwiftUI
import VergeCore
import OutputKit

struct OnboardingView: View {

    @Environment(AppDependencies.self) private var deps
    @Environment(\.dismiss) private var dismiss

    @State private var page: Int = 0

    var body: some View {
        TabView(selection: $page) {
            slide(title: "Verge listens, then speaks.",
                  body: "Verge looks at the path ahead through the camera and LiDAR. Put your AirPods in.",
                  systemImage: "ear.fill",
                  index: 0)
            slide(title: "Honest, not chatty.",
                  body: "Verge talks about what changes the next few steps. When it isn't sure, it says so.",
                  systemImage: "checkmark.shield",
                  index: 1)
            HapticVocabularySlide()
                .tag(2)
            slide(title: "Always with a cane or dog.",
                  body: "Verge is a companion, never a replacement. Keep using what already keeps you safe.",
                  systemImage: "figure.walk",
                  index: 3)
            VStack(spacing: 24) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(Color.accentColor)
                Text("Ready when you are.")
                    .font(.system(.title, design: .rounded).weight(.semibold))
                Button("Start") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
            .padding(28)
            .tag(4)
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .preferredColorScheme(.dark)
    }

    private func slide(title: String, body: String, systemImage: String, index: Int) -> some View {
        VStack(spacing: 24) {
            Image(systemName: systemImage)
                .font(.system(size: 56))
                .foregroundStyle(Color.accentColor)
            Text(title)
                .font(.system(.title, design: .rounded).weight(.semibold))
                .multilineTextAlignment(.center)
            Text(body)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tag(index)
    }
}

private struct HapticVocabularySlide: View {

    @Environment(AppDependencies.self) private var deps

    private let cues: [(HapticCue, String, String)] = [
        (.sharpTap, "A sharp tap", "Something close. Stop or slow down."),
        (.softHeadsUp, "A soft tap", "Heads up. Something is coming."),
        (.softDoubleTap, "Two soft taps", "Verge isn't sure. Take care."),
        (.continuousProximity, "A long buzz", "Something is close and staying close."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Learn the taps")
                .font(.system(.title, design: .rounded).weight(.semibold))
                .padding(.bottom, 6)

            ForEach(cues, id: \.0) { cue, label, meaning in
                Button {
                    deps.haptics.play(cue)
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "hand.tap.fill")
                            .font(.title2)
                            .frame(width: 36, height: 36)
                            .background(.white.opacity(0.08), in: .circle)
                            .foregroundStyle(.white)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(label)
                                .font(.headline)
                            Text(meaning)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .padding(28)
    }
}
