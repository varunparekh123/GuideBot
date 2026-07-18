import Foundation
import AppKit

final class ImageGridRenderer {
    func addCoordinateGrid(to image: NSImage) -> NSImage {
        let imageSize = image.size

        let outputImage = NSImage(size: imageSize)

        outputImage.lockFocus()

        // Draw original screenshot first
        image.draw(
            in: NSRect(origin: .zero, size: imageSize),
            from: NSRect(origin: .zero, size: imageSize),
            operation: .copy,
            fraction: 1.0
        )

        drawGrid(size: imageSize)

        outputImage.unlockFocus()

        return outputImage
    }

    private func drawGrid(size: NSSize) {
        let majorSpacing: CGFloat = 100
        let minorSpacing: CGFloat = 50

        drawMinorGrid(size: size, spacing: minorSpacing)
        drawMajorGrid(size: size, spacing: majorSpacing)
        drawCoordinateLabels(size: size, spacing: majorSpacing)
    }

    private func drawMinorGrid(size: NSSize, spacing: CGFloat) {
        let path = NSBezierPath()
        path.lineWidth = 0.5

        NSColor.systemBlue.withAlphaComponent(0.18).setStroke()

        var x: CGFloat = 0
        while x <= size.width {
            path.move(to: NSPoint(x: x, y: 0))
            path.line(to: NSPoint(x: x, y: size.height))
            x += spacing
        }

        var y: CGFloat = 0
        while y <= size.height {
            path.move(to: NSPoint(x: 0, y: y))
            path.line(to: NSPoint(x: size.width, y: y))
            y += spacing
        }

        path.stroke()
    }

    private func drawMajorGrid(size: NSSize, spacing: CGFloat) {
        let path = NSBezierPath()
        path.lineWidth = 1.0

        NSColor.systemBlue.withAlphaComponent(0.35).setStroke()

        var x: CGFloat = 0
        while x <= size.width {
            path.move(to: NSPoint(x: x, y: 0))
            path.line(to: NSPoint(x: x, y: size.height))
            x += spacing
        }

        var y: CGFloat = 0
        while y <= size.height {
            path.move(to: NSPoint(x: 0, y: y))
            path.line(to: NSPoint(x: size.width, y: y))
            y += spacing
        }

        path.stroke()
    }

    private func drawCoordinateLabels(size: NSSize, spacing: CGFloat) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: NSColor.white,
            .backgroundColor: NSColor.black.withAlphaComponent(0.55)
        ]

        var x: CGFloat = 0
        while x <= size.width {
            let label = "x=\(Int(x))"
            label.draw(
                at: NSPoint(
                    x: min(x + 3, size.width - 55),
                    y: size.height - 18
                ),
                withAttributes: attributes
            )
            x += spacing
        }

        var y: CGFloat = 0
        while y <= size.height {
            let topLeftY = Int(size.height - y)

            let label = "y=\(topLeftY)"
            label.draw(
                at: NSPoint(
                    x: 4,
                    y: max(y + 3, 3)
                ),
                withAttributes: attributes
            )

            y += spacing
        }
    }
}
