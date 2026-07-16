import SwiftUI

struct FloatingChatView: View {
    @State private var userGoal: String = ""
    @State private var statusText: String = "Ask me what you want to do."

    let onAnalyze: (String) -> Void
    let onCaptureScreen: () async -> String
    let onStartGuidance: (String, @escaping (String) -> Void) -> Void
    let onStopGuidance: () -> Void
    let onHideOverlay: () -> Void
    let onTestTopLeft: () -> Void
    let onTestTopRight: () -> Void
    let onTestCenter: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("GuideBot")
                    .font(.title2)
                    .fontWeight(.semibold)

                Spacer()

                Text("v0.6A")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(4)

            TextField(
                "Example: Teach me how to make an EDM beat in GarageBand",
                text: $userGoal
            )
            .textFieldStyle(.roundedBorder)

            HStack {
                Button("Analyze Screen") {
                    let cleanedGoal = userGoal.trimmingCharacters(in: .whitespacesAndNewlines)

                    guard !cleanedGoal.isEmpty else {
                        statusText = "Type a goal first."
                        return
                    }

                    statusText = "Creating a test highlight..."
                    onAnalyze(cleanedGoal)
                }
                .keyboardShortcut(.return)

                Button("Capture Screen") {
                    statusText = "Capturing screen..."

                    Task {
                        let result = await onCaptureScreen()
                        statusText = result
                    }
                }

                Button("Hide Overlay") {
                    statusText = "Overlay hidden."
                    onHideOverlay()
                }
            }

            Divider()

            Text("Guidance mode")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Button("Start Guidance") {
                    let cleanedGoal = userGoal.trimmingCharacters(in: .whitespacesAndNewlines)

                    guard !cleanedGoal.isEmpty else {
                        statusText = "Type a goal first."
                        return
                    }

                    onStartGuidance(cleanedGoal) { newStatus in
                        statusText = newStatus
                    }
                }

                Button("Stop Guidance") {
                    statusText = "Guidance stopped."
                    onStopGuidance()
                }
            }

            Divider()

            Text("Overlay position tests")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Button("Top Left") {
                    statusText = "Testing top-left highlight."
                    onTestTopLeft()
                }

                Button("Top Right") {
                    statusText = "Testing top-right highlight."
                    onTestTopRight()
                }

                Button("Center") {
                    statusText = "Testing center highlight."
                    onTestCenter()
                }
            }
        }
        .padding(18)
        .frame(width: 620)
    }
}
