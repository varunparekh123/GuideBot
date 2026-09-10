import SwiftUI

struct FloatingChatView: View {
    @State private var userGoal = ""
    @State private var statusText = "Describe what you want to learn on your Mac."
    @State private var isGuiding = false
    @State private var accessibilityEnabled = false

    let hasAPIKey: Bool
    let isAccessibilityTrusted: () -> Bool
    let onRequestAccessibility: () -> Void
    let onStartGuidance: (String, @escaping (String) -> Void) -> Void
    let onStopGuidance: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)

                VStack(alignment: .leading, spacing: 2) {
                    Text("GuideBot")
                        .font(.title2.bold())
                    Text("Your human-in-the-loop macOS tutor")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Label(isGuiding ? "Guiding" : "Ready", systemImage: isGuiding ? "circle.fill" : "circle")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(isGuiding ? .green : .secondary)
            }

            Text(statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)

            TextField(
                "Example: Show me how to organize these files",
                text: $userGoal,
                axis: .vertical
            )
            .textFieldStyle(.roundedBorder)
            .lineLimit(2...4)
            .disabled(isGuiding)

            HStack(spacing: 10) {
                Button {
                    startGuidance()
                } label: {
                    Label("Start guidance", systemImage: "location.fill")
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(isGuiding || !hasAPIKey)

                Button {
                    onStopGuidance()
                    isGuiding = false
                    statusText = "Guidance stopped."
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .buttonStyle(.bordered)
                .disabled(!isGuiding)
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                setupRow(
                    title: "OpenAI API key",
                    detail: hasAPIKey ? "Configured" : "Add OPENAI_API_KEY to the Xcode scheme",
                    isReady: hasAPIKey
                )

                HStack {
                    setupRow(
                        title: "Accessibility",
                        detail: accessibilityEnabled ? "Enabled — exact UI matching is active" : "Optional — vision fallback remains available",
                        isReady: accessibilityEnabled
                    )

                    if !accessibilityEnabled {
                        Button("Enable") {
                            onRequestAccessibility()
                            refreshPermissions()
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
        .padding(22)
        .frame(width: 560)
        .onAppear(perform: refreshPermissions)
    }

    private func setupRow(title: String, detail: String, isReady: Bool) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: isReady ? "checkmark.circle.fill" : "exclamationmark.circle")
                .foregroundStyle(isReady ? .green : .orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.weight(.semibold))
                Text(detail).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func startGuidance() {
        let goal = userGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else {
            statusText = "Describe a goal first."
            return
        }

        isGuiding = true
        onStartGuidance(goal) { newStatus in
            statusText = newStatus
            if newStatus.localizedCaseInsensitiveContains("complete") ||
                newStatus.localizedCaseInsensitiveContains("stopped") ||
                newStatus.localizedCaseInsensitiveContains("failed") {
                isGuiding = false
            }
        }
    }

    private func refreshPermissions() {
        accessibilityEnabled = isAccessibilityTrusted()
        if !accessibilityEnabled {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                accessibilityEnabled = isAccessibilityTrusted()
            }
        }
    }
}
