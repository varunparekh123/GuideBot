//
//  OverlayWindowController.swift
//  GuideBot
//
//  Created by Varun Parekh on 7/2/26.
//

import SwiftUI
import AppKit

final class OverlayWindowController {
    private var window: NSWindow?

    func show(
        target: HighlightTarget,
        instruction: String,
        explanation: String
    ) {
        // Remove old overlay before creating a new one.
        hide()

        let screenFrame = NSScreen.main?.frame ?? .zero

        let overlayView = OverlayView(
            target: target,
            instruction: instruction,
            explanation: explanation
        )

        let hostingView = NSHostingView(rootView: overlayView)

        let overlayWindow = NSWindow(
            contentRect: screenFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        overlayWindow.contentView = hostingView
        overlayWindow.backgroundColor = .clear
        overlayWindow.isOpaque = false
        overlayWindow.hasShadow = false

        // Important: do not let AppKit auto-release this window when closed.
        overlayWindow.isReleasedWhenClosed = false

        // Puts overlay above normal app windows.
        overlayWindow.level = .floating

        // Lets user click the real app underneath.
        overlayWindow.ignoresMouseEvents = true

        // Allows overlay to appear across spaces/fullscreen apps.
        overlayWindow.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary
        ]

        // Shows the overlay without making it the active/key window.
        overlayWindow.orderFrontRegardless()

        self.window = overlayWindow
    }

    func hide() {
        window?.orderOut(nil)
        window = nil
    }
}
