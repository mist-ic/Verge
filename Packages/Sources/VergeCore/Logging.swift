import Foundation
import os

/// One logger per subsystem so Console.app and Instruments can filter cleanly.
/// Subsystem matches the bundle id so log streams from on-device builds line up
/// with the app the user installed.
public enum Log {
    public static let sensing = Logger(subsystem: "dev.mistic.Verge", category: "sensing")
    public static let vision = Logger(subsystem: "dev.mistic.Verge", category: "vision")
    public static let honesty = Logger(subsystem: "dev.mistic.Verge", category: "honesty")
    public static let output = Logger(subsystem: "dev.mistic.Verge", category: "output")
    public static let lifecycle = Logger(subsystem: "dev.mistic.Verge", category: "lifecycle")
}
