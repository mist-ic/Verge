import SwiftUI
import VergeCore

struct WalkingView: View {

    @Environment(AppDependencies.self) private var deps
    @State private var model: WalkingViewModel?
    @State private var showDebug = false
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack {
                statusBar
                Spacer()
                primaryControl
                Spacer()
                if showDebug { debugOverlay }
            }
            .padding(24)
        }
        .onAppear {
            if model == nil { model = WalkingViewModel(deps: deps) }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

    private var statusBar: some View {
        HStack {
            statusPill
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(.white.opacity(0.08), in: .circle)
            }
            .accessibilityLabel("Settings")
        }
    }

    private var statusPill: some View {
        let state = model?.state ?? .idle
        let (label, color): (String, Color) = {
            switch state {
            case .idle: return ("Stopped", .gray)
            case .starting: return ("Starting", .orange)
            case .walking: return ("Walking", .green)
            case .paused: return ("Paused", .yellow)
            case .error: return ("Error", .red)
            }
        }()
        return HStack(spacing: 8) {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(label)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.white.opacity(0.08), in: .capsule)
    }

    private var primaryControl: some View {
        let isWalking = model?.state == .walking
        return Button {
            Task {
                if isWalking {
                    await model?.stop()
                } else {
                    await model?.start()
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(isWalking ? Color.red.opacity(0.95) : Color.accentColor)
                    .shadow(color: .black.opacity(0.45), radius: 18, x: 0, y: 12)
                Text(isWalking ? "Stop" : "Walk")
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 240, height: 240)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Double tap to \(isWalking ? "stop guidance" : "start guidance").")
    }

    private var debugOverlay: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Debug")
                .font(.system(.caption, design: .monospaced).weight(.bold))
                .foregroundStyle(.white.opacity(0.7))
            Text(model?.rationale ?? "")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.05), in: .rect(cornerRadius: 14))
    }
}
