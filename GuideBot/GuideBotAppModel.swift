import Foundation
import Combine

@MainActor
final class GuideBotAppModel: ObservableObject {
    let overlayController: OverlayWindowController
    let screenCaptureManager: ScreenCaptureManager
    let aiClient: AIClient
    let guidanceSessionManager: GuidanceSessionManager
    let imageGridRenderer: ImageGridRenderer
    let accessibilityInspector: AccessibilityInspector

    init() {
        let overlayController = OverlayWindowController()
        let screenCaptureManager = ScreenCaptureManager()
        let aiClient = AIClient()
        let imageGridRenderer = ImageGridRenderer()
        let accessibilityInspector = AccessibilityInspector()

        self.overlayController = overlayController
        self.screenCaptureManager = screenCaptureManager
        self.aiClient = aiClient
        self.imageGridRenderer = imageGridRenderer
        self.accessibilityInspector = accessibilityInspector

        self.guidanceSessionManager = GuidanceSessionManager(
            overlayController: overlayController,
            screenCaptureManager: screenCaptureManager,
            aiClient: aiClient,
            imageGridRenderer: imageGridRenderer,
            accessibilityInspector: accessibilityInspector
        )
    }

    func stopEverything() {
        guidanceSessionManager.stop()
        overlayController.hide()
    }
}
