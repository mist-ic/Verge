import AVFoundation
import SwiftUI
import VergeCore

struct SettingsView: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(AppDependencies.self) private var deps

    @AppStorage("verge.voiceIdentifier") private var voiceIdentifier: String = ""
    @AppStorage("verge.hedgeFloor") private var hedgeFloor: Double = 0.7
    @AppStorage("verge.abstentionFloor") private var abstentionFloor: Double = 0.5
    @AppStorage("verge.verbose") private var verbose: Bool = false
    @AppStorage("verge.showDebug") private var showDebug: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                voiceSection
                honestySection
                debugSection
                aboutSection
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var voiceSection: some View {
        Section("Voice") {
            Picker("Voice", selection: $voiceIdentifier) {
                Text("System default").tag("")
                ForEach(availableVoices, id: \.identifier) { voice in
                    Text("\(voice.name) — \(voice.language)").tag(voice.identifier)
                }
            }
            .pickerStyle(.navigationLink)
        }
    }

    private var honestySection: some View {
        Section("Honesty") {
            VStack(alignment: .leading) {
                Text("Hedge floor: \(hedgeFloor, format: .number.precision(.fractionLength(2)))")
                    .font(.subheadline)
                Slider(value: $hedgeFloor, in: 0.3...0.95, step: 0.05)
                Text("Below this self-reported confidence, Verge adds “I think.”")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading) {
                Text("Abstention floor: \(abstentionFloor, format: .number.precision(.fractionLength(2)))")
                    .font(.subheadline)
                Slider(value: $abstentionFloor, in: 0.2...0.8, step: 0.05)
                Text("Below this, Verge stays silent or says “I'm not sure.”")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Toggle("Narrate harmless scenes", isOn: $verbose)
        }
    }

    private var debugSection: some View {
        Section("Debug") {
            Toggle("Show rationale overlay", isOn: $showDebug)
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: appVersion)
            LabeledContent("Build", value: appBuild)
            NavigationLink("How Verge decides") { HonestyExplainerView() }
            NavigationLink("Why on-device") { OnDeviceExplainerView() }
        }
    }

    private var availableVoices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") || $0.language.hasPrefix("es") || $0.language.hasPrefix("pt") }
            .sorted { $0.name < $1.name }
    }

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0"
    }

    private var appBuild: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
    }
}

struct HonestyExplainerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("How Verge decides")
                    .font(.system(.title, design: .rounded).weight(.semibold))
                Text("Two pipelines run in parallel. A fast one measures distance and shape with the LiDAR sensor. A slow one asks the on-device model what the scene is. Before Verge speaks, the two have to agree. If they don't, Verge tells you it isn't sure.")
                    .font(.body)
                Text("That single rule is the difference between an app that hallucinates and an app you can trust.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
        }
        .navigationTitle("How Verge decides")
    }
}

struct OnDeviceExplainerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Why on-device")
                    .font(.system(.title, design: .rounded).weight(.semibold))
                Text("Verge never sends camera frames anywhere. The model, the depth analysis, and the speech all run on your iPhone. Three reasons:")
                    .font(.body)
                Text("Safety can't wait for a network round trip. Verge works in dead zones, underpasses, basements. And a camera pointed at the world all day shouldn't leave the device.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
        }
        .navigationTitle("Why on-device")
    }
}
