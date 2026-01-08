import SwiftUI

@main
struct VergeVisionApp: App {
    @State private var experience = WorldExperience()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(experience)
        }
        .windowStyle(.plain)
        .defaultSize(width: 360, height: 200)

        ImmersiveSpace(id: "verge.immersive") {
            ImmersiveView()
                .environment(experience)
        }
        .immersionStyle(selection: .constant(.mixed), in: .mixed)
    }
}
