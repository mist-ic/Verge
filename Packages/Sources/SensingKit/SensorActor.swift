/// All ARKit work lives on this actor. Never touch it from MainActor;
/// every `await` on a SensorActor-bound function is a hop off main.
@globalActor
public actor SensorActor {
    public static let shared = SensorActor()
}
