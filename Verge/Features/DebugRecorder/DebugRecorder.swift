import Foundation
import SwiftUI
import VergeCore

/// Records a walking session to disk so it can be replayed against a tuned
/// HonestyScorer without re-walking. The Tier B "Simulator with recorded data"
/// demo path relies on this.
///
/// We record:
///   - hazard events as JSONL
///   - guidance values as JSONL with rationale
///   - the raw narration the model produced before honesty rewrites
///
/// We do NOT record the raw camera frames in CI fixtures — too large, and the
/// recorder's job is to make HonestyScorer changes reproducible, not to recreate
/// model inputs. The Replay tool can run against a generated fake-frame stream.
@MainActor
public final class DebugRecorder {

    private var hazardURL: URL?
    private var guidanceURL: URL?
    private var hazardHandle: FileHandle?
    private var guidanceHandle: FileHandle?

    public init() {}

    public func start(label: String) throws {
        let formatter = ISO8601DateFormatter()
        let stamp = formatter.string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let dir = try fixturesDirectory().appending(path: "\(stamp)-\(label)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        hazardURL = dir.appending(path: "hazards.jsonl")
        guidanceURL = dir.appending(path: "guidance.jsonl")

        FileManager.default.createFile(atPath: hazardURL!.path(), contents: nil)
        FileManager.default.createFile(atPath: guidanceURL!.path(), contents: nil)

        hazardHandle = try FileHandle(forWritingTo: hazardURL!)
        guidanceHandle = try FileHandle(forWritingTo: guidanceURL!)
    }

    public func record(hazard: HazardEvent) {
        guard let handle = hazardHandle else { return }
        if let line = encodeLine(hazard) {
            try? handle.write(contentsOf: line)
        }
    }

    public func record(guidance: Guidance) {
        guard let handle = guidanceHandle else { return }
        if let line = encodeLine(guidance) {
            try? handle.write(contentsOf: line)
        }
    }

    public func stop() {
        try? hazardHandle?.close()
        try? guidanceHandle?.close()
        hazardHandle = nil
        guidanceHandle = nil
    }

    private func encodeLine<T: Encodable>(_ value: T) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = []
        guard var data = try? encoder.encode(value) else { return nil }
        data.append(0x0a)
        return data
    }

    private func fixturesDirectory() throws -> URL {
        let dir = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ).appending(path: "Recordings")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
}
