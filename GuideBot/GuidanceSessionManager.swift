import Foundation
import AppKit

final class GuidanceSessionManager {
    private let overlayController: OverlayWindowController
    private let screenCaptureManager: ScreenCaptureManager
    private let aiClient: AIClient
    private let accessibilityInspector: AccessibilityInspector

    private var currentGoal: String = ""
    private var currentTarget: HighlightTarget?
    private var eventMonitor: Any?
    private var onStatusUpdate: ((String) -> Void)?

    private var currentStepNumber = 0
    private let maxAISteps = 5
    private var isProcessingClick = false
    private let imageGridRenderer: ImageGridRenderer
    private var lastTargetKey: String?
    private var repeatedTargetCount = 0
    private let maximumRepeatedTargets = 2

    init(
        overlayController: OverlayWindowController,
        screenCaptureManager: ScreenCaptureManager,
        aiClient: AIClient,
        imageGridRenderer: ImageGridRenderer,
        accessibilityInspector: AccessibilityInspector
    ) {
        self.overlayController = overlayController
        self.screenCaptureManager = screenCaptureManager
        self.aiClient = aiClient
        self.imageGridRenderer = imageGridRenderer
        self.accessibilityInspector = accessibilityInspector
    }

    func startGuidance(
        goal: String,
        onStatusUpdate: @escaping (String) -> Void
    ) {
        stop()

        self.currentGoal = goal
        self.onStatusUpdate = onStatusUpdate
        self.currentStepNumber = 0
        self.isProcessingClick = false
        self.lastTargetKey = nil
        self.repeatedTargetCount = 0

        aiClient.resetMockSession()
        startMouseListener()

        updateStatus("Guidance started. Looking at your screen...")

        Task {
            await generateNextStepFromCurrentScreen()
        }
    }

    func stop() {
        stopMouseListener()
        overlayController.hide()

        currentGoal = ""
        currentTarget = nil
        currentStepNumber = 0
        isProcessingClick = false
        lastTargetKey = nil
        repeatedTargetCount = 0

        updateStatus("Guidance stopped.")
        onStatusUpdate = nil
    }

    private func generateNextStepFromCurrentScreen() async {
        do {
            let screenshot = try await captureCleanScreenForAI()

            let screenFrame = NSScreen.main?.frame ?? .zero
            let backingScale = NSScreen.main?.backingScaleFactor ?? 1.0

            print("=== Coordinate Debug ===")
            print("Screenshot size:", screenshot.size.width, "x", screenshot.size.height)
            print("Screen frame:", screenFrame.width, "x", screenFrame.height)
            print("Backing scale:", backingScale)
            print("========================")

            let response = try await aiClient.getNextStep(
                goal: currentGoal,
                screenshot: screenshot
            )

            await handleAIResponse(response)
        } catch {
            await MainActor.run {
                self.isProcessingClick = false
                self.updateStatus("Failed to generate next step: \(error.localizedDescription)")
            }
        }
    }

    private func handleCorrectClick() {
        guard !isProcessingClick else { return }

        isProcessingClick = true
        updateStatus("Correct click. Capturing next screen...")

        Task {
            await captureAfterClickAndAskForNextStep()
        }
    }

    private func captureAfterClickAndAskForNextStep() async {
        // Give the app underneath time to react to the user's click.
        try? await Task.sleep(nanoseconds: 250_000_000)

        currentStepNumber += 1

        if currentStepNumber >= maxAISteps {
            await MainActor.run {
                self.overlayController.hide()
                self.stopMouseListener()
                self.currentTarget = nil
                self.isProcessingClick = false
                self.updateStatus("Reached max guidance steps. Stopping to avoid extra API calls.")
            }
            return
        }

        await MainActor.run {
            self.updateStatus("Screen updated. Asking AI for next step...")
        }

        do {
            let screenshot = try await captureCleanScreenForAI()

            let screenFrame = NSScreen.main?.frame ?? .zero
            let backingScale = NSScreen.main?.backingScaleFactor ?? 1.0

            print("=== Coordinate Debug After Click ===")
            print("Screenshot size:", screenshot.size.width, "x", screenshot.size.height)
            print("Screen frame:", screenFrame.width, "x", screenFrame.height)
            print("Backing scale:", backingScale)
            print("===================================")

            let response = try await aiClient.getNextStep(
                goal: currentGoal,
                screenshot: screenshot
            )

            await handleAIResponse(response)
        } catch {
            await MainActor.run {
                self.isProcessingClick = false
                self.updateStatus("Correct click, but next step failed: \(error.localizedDescription)")
            }
        }
    }

    @MainActor
    private func handleAIResponse(_ response: GuideResponse) {
        if response.isComplete {
            overlayController.hide()
            stopMouseListener()
            currentTarget = nil
            isProcessingClick = false
            updateStatus("Goal complete: \(response.explanation)")
            return
        }

        let screenFrame = NSScreen.main?.frame ?? .zero
        let resolvedTarget = resolveTarget(for: response) ?? response.target
        let friendlyTarget = resolvedTarget.padded(
            by: 10,
            screenFrame: screenFrame
        )

        let targetKey = [response.targetLabel, response.targetRole]
            .compactMap { $0?.lowercased() }
            .joined(separator: "|")

        if !targetKey.isEmpty, targetKey == lastTargetKey {
            repeatedTargetCount += 1
        } else {
            repeatedTargetCount = 0
        }
        lastTargetKey = targetKey

        if repeatedTargetCount >= maximumRepeatedTargets {
            overlayController.hide()
            stopMouseListener()
            currentTarget = nil
            isProcessingClick = false
            updateStatus("The same target was suggested repeatedly, so guidance stopped to protect your API usage.")
            return
        }

        currentTarget = friendlyTarget

        print("AI target label:", response.targetLabel ?? "nil")
        print("AI target role:", response.targetRole ?? "nil")
        print("Resolved target box:", friendlyTarget)
        
        overlayController.show(
            target: friendlyTarget,
            instruction: response.instruction,
            explanation: response.explanation
        )

        isProcessingClick = false

        updateStatus("Step \(currentStepNumber + 1) of \(maxAISteps): click inside the highlighted box.")
    }

    private func resolveTarget(for response: GuideResponse) -> HighlightTarget? {
        guard let label = response.targetLabel,
              accessibilityInspector.isTrusted else {
            return nil
        }

        let elements = accessibilityInspector.visibleElements()
        guard let match = accessibilityInspector.bestMatch(
            label: label,
            role: response.targetRole,
            in: elements
        ) else {
            return nil
        }

        return HighlightTarget(
            x: match.frame.minX,
            y: match.frame.minY,
            width: match.frame.width,
            height: match.frame.height
        )
    }

    private func startMouseListener() {
        stopMouseListener()

        eventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown]
        ) { [weak self] event in
            self?.handleMouseClick(event)
        }
    }

    private func stopMouseListener() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
    }

    private func handleMouseClick(_ event: NSEvent) {
        guard !isProcessingClick else { return }
        guard let currentTarget else { return }
        guard let screen = NSScreen.main else { return }

        let mouseLocation = NSEvent.mouseLocation

        // NSEvent.mouseLocation uses bottom-left origin.
        // Our overlay coordinates use top-left origin.
        let convertedPoint = CGPoint(
            x: mouseLocation.x,
            y: screen.frame.height - mouseLocation.y
        )

        print("Mouse clicked at:", convertedPoint)

        if currentTarget.contains(point: convertedPoint, tolerance: 12) {
            handleCorrectClick()
        } else {
            updateStatus("Clicked outside the highlight. Try clicking inside the blue box.")
        }
    }

    private func captureCleanScreenForAI() async throws -> NSImage {
        await MainActor.run {
            self.overlayController.hide()
        }

        // Give the overlay a moment to disappear before screenshotting.
        try? await Task.sleep(nanoseconds: 150_000_000)

        return try await screenCaptureManager.captureMainDisplay()
    }
    
    private func updateStatus(_ message: String) {
        DispatchQueue.main.async {
            self.onStatusUpdate?(message)
        }
    }
}
