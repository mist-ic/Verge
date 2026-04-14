import SwiftUI
import VergeCore
import VisionKit

struct RootView: View {

    @Environment(AppDependencies.self) private var deps

    var body: some View {
        switch deps.availability {
        case .available:
            WalkingView()
        case .unavailable(let reason):
            UnavailabilityView(reason: reason)
        }
    }
}

struct UnavailabilityView: View {

    let reason: BackendUnavailableReason

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Verge needs Apple Intelligence")
                .font(.system(.largeTitle, design: .rounded).weight(.semibold))

            Text(message)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)

            if action != nil {
                Button(action: openSettings) {
                    Text(action!)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var message: String {
        switch reason {
        case .deviceNotEligible:
            return "Verge runs on iPhone 15 Pro and newer because it needs LiDAR and the on-device Apple Intelligence model together. This device doesn't have both."
        case .appleIntelligenceNotEnabled:
            return "Turn on Apple Intelligence in Settings to let Verge describe what's ahead."
        case .modelNotReady:
            return "The language model is still downloading. Verge will start as soon as it's ready."
        case .unsupportedLanguage:
            return "Verge doesn't speak your system language yet. You can change the spoken voice in Settings."
        case .unknown:
            return "Verge couldn't reach Apple Intelligence right now."
        }
    }

    private var action: String? {
        switch reason {
        case .appleIntelligenceNotEnabled: return "Open Settings"
        default: return nil
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

import UIKit
