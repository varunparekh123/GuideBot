import SwiftUI
import AppKit

@main
struct GuideBotApp: App {
    @StateObject private var appModel = GuideBotAppModel()

    var body: some Scene {
        WindowGroup {
            FloatingChatView(
                onAnalyze: { goal in
                    print("User goal:", goal)

                    let fakeTarget = HighlightTarget(
                        x: 850,
                        y: 140,
                        width: 180,
                        height: 60
                    )

                    appModel.overlayController.show(
                        target: fakeTarget,
                        instruction: "Click here next",
                        explanation: "This is a fake test highlight. Once this works, we will connect it to screen capture and AI."
                    )
                },
                onCaptureScreen: {
                    do {
                        let screenshotURL = try await appModel.screenCaptureManager.captureAndSaveMainDisplay()
                        print("Screenshot saved to:", screenshotURL.path)
                        return "Screenshot saved successfully."
                    } catch {
                        print("Screenshot error:", error.localizedDescription)
                        return "Screenshot failed: \(error.localizedDescription)"
                    }
                },
                onStartGuidance: { goal, updateStatus in
                    appModel.guidanceSessionManager.startGuidance(
                        goal: goal,
                        onStatusUpdate: updateStatus
                    )
                },
                onStopGuidance: {
                    appModel.guidanceSessionManager.stop()
                },
                onHideOverlay: {
                    appModel.overlayController.hide()
                },
                onTestTopLeft: {
                    let target = HighlightTarget(
                        x: 10,
                        y: 35,
                        width: 180,
                        height: 70
                    )

                    appModel.overlayController.show(
                        target: target,
                        instruction: "Top-left test",
                        explanation: "This verifies that the overlay can highlight something near the actual top-left of your screen."
                    )
                },
                onTestTopRight: {
                    let screenWidth = NSScreen.main?.frame.width ?? 1440
                    let boxWidth: CGFloat = 200

                    let target = HighlightTarget(
                        x: screenWidth - boxWidth - 10,
                        y: 35,
                        width: boxWidth,
                        height: 70
                    )

                    appModel.overlayController.show(
                        target: target,
                        instruction: "Top-right test",
                        explanation: "This verifies that the overlay can highlight something near the actual top-right of your screen."
                    )
                },
                onTestCenter: {
                    let screenFrame = NSScreen.main?.frame ?? .zero

                    let target = HighlightTarget(
                        x: screenFrame.width / 2 - 100,
                        y: screenFrame.height / 2 - 40,
                        width: 200,
                        height: 80
                    )

                    appModel.overlayController.show(
                        target: target,
                        instruction: "Center test",
                        explanation: "This verifies that the overlay can highlight something in the center of your screen."
                    )
                }
            )
            .background(
                WindowLifecycleObserver(
                    onClose: {
                        appModel.stopEverything()
                    },
                    onMiniaturize: {
                        appModel.stopEverything()
                    }
                )
            )
        }
        .windowStyle(.hiddenTitleBar)
    }
}
