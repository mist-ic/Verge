/// All FoundationModels work lives on this actor. Vision calls are allowed to
/// be slow; running them on a separate global actor means the slow loop never
/// blocks the MainActor view code or the SensorActor hazard loop.
@globalActor
public actor VisionActor {
    public static let shared = VisionActor()
}
