import Foundation
import Combine

@MainActor
final class GuideBotAppModel: ObservableObject {
    let overlayController: OverlayWindowController
    let screenCaptureManager: ScreenCaptureManager
    let aiClient: AIClient
    let guidanceSessionManager: GuidanceSessionManager

    init() {
        let overlayController = OverlayWindowController()
        let screenCaptureManager = ScreenCaptureManager()
        let aiClient = AIClient()

        self.overlayController = overlayController
        self.screenCaptureManager = screenCaptureManager
        self.aiClient = aiClient

        self.guidanceSessionManager = GuidanceSessionManager(
            overlayController: overlayController,
            screenCaptureManager: screenCaptureManager,
            aiClient: aiClient
        )
    }

    func stopEverything() {
        guidanceSessionManager.stop()
        overlayController.hide()
    }
}
