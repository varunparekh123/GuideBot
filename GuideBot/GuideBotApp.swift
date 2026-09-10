import SwiftUI

@main
struct GuideBotApp: App {
    @StateObject private var appModel = GuideBotAppModel()

    var body: some Scene {
        WindowGroup {
            FloatingChatView(
                hasAPIKey: appModel.aiClient.isConfigured,
                isAccessibilityTrusted: {
                    appModel.accessibilityInspector.isTrusted
                },
                onRequestAccessibility: {
                    appModel.accessibilityInspector.requestPermission()
                },
                onStartGuidance: { goal, updateStatus in
                    appModel.guidanceSessionManager.startGuidance(
                        goal: goal,
                        onStatusUpdate: updateStatus
                    )
                },
                onStopGuidance: {
                    appModel.guidanceSessionManager.stop()
                }
            )
            .background(
                WindowLifecycleObserver(
                    onClose: { appModel.stopEverything() },
                    onMiniaturize: { appModel.stopEverything() }
                )
            )
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}
