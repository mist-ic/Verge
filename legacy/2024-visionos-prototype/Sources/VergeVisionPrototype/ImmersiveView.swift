import RealityKit
import SwiftUI
import VergeVision

struct ImmersiveView: View {
    @Environment(WorldExperience.self) private var experience

    var body: some View {
        RealityView { content in
            content.add(experience.rootEntity)
        } update: { content in
            experience.refreshDebugOverlay()
        }
        .task {
            await experience.runProviders()
        }
    }
}
