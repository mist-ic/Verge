import Foundation
import HonestyKit
import Observation
import OutputKit
import SensingKit
import VergeCore
import VisionKit

@MainActor
@Observable
final class WalkingViewModel {

    enum State: Equatable {
        case idle
        case starting
        case walking
        case paused
        case error(String)
    }

    private(set) var state: State = .idle
    private(set) var lastGuidance: Guidance?
    private(set) var rationale: String = ""

    private let sensing: any SensingService
    private let vision: any VergeLanguageBackend
    private let dispatcher: OutputDispatcher
    private let scorer: HonestyScorer

    private var pumpTask: Task<Void, Never>?
    private var hazardBuffer: [HazardEvent] = []

    init(deps: AppDependencies) {
        self.sensing = deps.sensing
        self.vision = deps.vision
        self.dispatcher = deps.dispatcher
        self.scorer = deps.honesty
    }

    func start() async {
        guard state == .idle || state == .paused else { return }
        state = .starting
        do {
            try await sensing.start()
            state = .walking
            await pumpFrames()
        } catch {
            state = .error(error.localizedDescription)
            Log.lifecycle.error("WalkingViewModel start failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func stop() async {
        pumpTask?.cancel()
        await sensing.stop()
        state = .idle
        lastGuidance = nil
    }

    private func pumpFrames() async {
        let frames = await sensing.frames()
        let hazardStream = await sensing.hazards()

        pumpTask?.cancel()
        pumpTask = Task { [weak self] in
            await withTaskGroup(of: Void.self) { group in
                group.addTask { [weak self] in
                    for await event in hazardStream {
                        await self?.appendHazard(event)
                    }
                }
                group.addTask { [weak self] in
                    for await frame in frames {
                        await self?.consume(frame: frame)
                    }
                }
            }
        }
    }

    private func appendHazard(_ event: HazardEvent) {
        let cutoff = event.timestamp - 1.5
        hazardBuffer.removeAll(where: { $0.timestamp < cutoff })
        hazardBuffer.append(event)
    }

    private func consume(frame: SensorFrame) async {
        let hazardWindow = HazardWindow(events: hazardBuffer, now: frame.timestamp)
        let scene: SceneDescription?
        do {
            scene = try await vision.describe(snapshot: frame, hazards: hazardWindow)
        } catch SceneDescriber.DescribeError.throttled {
            scene = nil
        } catch {
            scene = nil
            Log.vision.error("describe failed: \(error.localizedDescription, privacy: .public)")
        }
        let guidance = scorer.decide(scene: scene, hazards: hazardWindow, at: frame.timestamp)
        lastGuidance = guidance
        rationale = guidance.rationale
        dispatcher.dispatch(guidance)
    }
}
