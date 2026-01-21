import Foundation

/// What the slow-loop should do under thermal pressure.
///
/// Walking with ARKit + LiDAR + FoundationModels running together at full tilt
/// will heat an iPhone Pro to .serious in about four minutes outdoors in summer.
/// Once we get there, dropping the slow loop's frequency keeps the fast loop
/// usable and gives the device a chance to cool. We learned this the hard way
/// in March; see CHANGELOG entry 0.4.0.
public enum ThermalPolicy: Sendable, Hashable {
    case full
    case throttled(visionHz: Double)
    case beaconsOnly
    case off

    public static func decide(for state: ThermalState) -> ThermalPolicy {
        switch state {
        case .nominal, .fair: return .full
        case .serious: return .throttled(visionHz: 0.25)
        case .critical: return .beaconsOnly
        }
    }
}

/// Mirror of ProcessInfo.ThermalState, exposed here so VergeCore stays
/// importable without UIKit. AppDependencies bridges the real type into this one.
public enum ThermalState: String, Sendable, Hashable {
    case nominal
    case fair
    case serious
    case critical
}
