import SwiftUI

struct ContentView: View {
    @Environment(\.openImmersiveSpace) private var openImmersive
    @Environment(\.dismissImmersiveSpace) private var dismissImmersive
    @Environment(WorldExperience.self) private var experience

    @State private var isImmersive = false

    var body: some View {
        VStack(spacing: 18) {
            Text("Verge")
                .font(.system(.title, design: .rounded).weight(.semibold))
            Text("Vision Pro prototype")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button(isImmersive ? "Stop" : "Start") {
                Task {
                    if isImmersive {
                        await dismissImmersive()
                        await experience.stop()
                        isImmersive = false
                    } else {
                        await experience.start()
                        let result = await openImmersive(id: "verge.immersive")
                        if case .opened = result { isImmersive = true }
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.top, 4)
        }
        .padding(28)
    }
}
