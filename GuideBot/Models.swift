//
//  Models.swift
//  GuideBot
//
//  Created by Varun Parekh on 7/2/26.
//

import Foundation
import CoreGraphics

struct GuideResponse: Codable {
    let isComplete: Bool
    let targetLabel: String?
    let targetRole: String?
    let instruction: String
    let explanation: String
    let target: HighlightTarget
}

struct HighlightTarget: Codable {
    let x: CGFloat
    let y: CGFloat
    let width: CGFloat
    let height: CGFloat

    func contains(point: CGPoint, tolerance: CGFloat = 0) -> Bool {
        point.x >= x - tolerance &&
        point.x <= x + width + tolerance &&
        point.y >= y - tolerance &&
        point.y <= y + height + tolerance
    }

    func padded(by padding: CGFloat, screenFrame: CGRect) -> HighlightTarget {
        let newX = max(0, x - padding)
        let newY = max(0, y - padding)

        let newWidth = min(
            screenFrame.width - newX,
            width + padding * 2
        )

        let newHeight = min(
            screenFrame.height - newY,
            height + padding * 2
        )

        return HighlightTarget(
            x: newX,
            y: newY,
            width: newWidth,
            height: newHeight
        )
    }
}

struct GuidanceStep {
    let instruction: String
    let explanation: String
    let target: HighlightTarget
}
