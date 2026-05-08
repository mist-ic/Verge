import Testing
@testable import Verge

@Suite("App-level smoke tests")
@MainActor
struct VergeAppLaunchTests {

    @Test("AppDependencies.live() constructs without throwing")
    func liveConstructs() {
        _ = AppDependencies.live()
    }
}
