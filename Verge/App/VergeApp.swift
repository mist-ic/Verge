import SwiftUI
import VergeCore

@main
struct VergeApp: App {

    @State private var dependencies: AppDependencies

    init() {
        let deps = AppDependencies.live()
        _dependencies = State(initialValue: deps)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(dependencies)
                .preferredColorScheme(.dark)
                .task {
                    do {
                        try await dependencies.prepare()
                    } catch {
                        Log.lifecycle.error("App prepare failed: \(error.localizedDescription, privacy: .public)")
                    }
                }
        }
    }
}
