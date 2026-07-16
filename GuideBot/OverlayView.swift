import SwiftUI

struct OverlayView: View {
    let target: HighlightTarget
    let instruction: String
    let explanation: String

    @State private var pulse = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                Color.clear

                // Main highlight
                RoundedRectangle(cornerRadius: 14)
                    .stroke(.blue, lineWidth: 4)
                    .frame(width: target.width, height: target.height)
                    .position(
                        x: target.x + target.width / 2,
                        y: target.y + target.height / 2
                    )
                    .shadow(color: .blue.opacity(0.85), radius: pulse ? 18 : 8)
                    .scaleEffect(pulse ? 1.025 : 1.0)
                    .animation(
                        .easeInOut(duration: 0.85).repeatForever(autoreverses: true),
                        value: pulse
                    )

                // Soft outer pulse ring
                RoundedRectangle(cornerRadius: 18)
                    .stroke(.blue.opacity(0.35), lineWidth: 8)
                    .frame(width: target.width + 14, height: target.height + 14)
                    .position(
                        x: target.x + target.width / 2,
                        y: target.y + target.height / 2
                    )
                    .scaleEffect(pulse ? 1.08 : 1.0)
                    .opacity(pulse ? 0.25 : 0.65)
                    .animation(
                        .easeInOut(duration: 0.85).repeatForever(autoreverses: true),
                        value: pulse
                    )

                // Explanation bubble
                VStack(alignment: .leading, spacing: 8) {
                    Text(instruction)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(explanation)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(4)
                }
                .padding(14)
                .frame(width: bubbleWidth(for: geometry.size), alignment: .leading)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .shadow(radius: 10)
                .position(
                    x: bubblePosition(in: geometry.size).x,
                    y: bubblePosition(in: geometry.size).y
                )
            }
            .ignoresSafeArea()
            .onAppear {
                pulse = true
            }
        }
    }

    private func bubbleWidth(for size: CGSize) -> CGFloat {
        min(360, max(260, size.width * 0.28))
    }

    private func bubblePosition(in size: CGSize) -> CGPoint {
        let bubbleWidth = bubbleWidth(for: size)
        let bubbleHeight: CGFloat = 120
        let margin: CGFloat = 24

        let targetMidX = target.x + target.width / 2
        let targetBottom = target.y + target.height
        let targetTop = target.y

        // Important: if target is near the top menu bar,
        // place bubble lower and to the right/left so it does not block menus.
        if targetTop < 90 {
            let preferredX: CGFloat

            if targetMidX < size.width / 2 {
                preferredX = min(size.width - bubbleWidth / 2 - margin, target.x + bubbleWidth / 2 + 180)
            } else {
                preferredX = max(bubbleWidth / 2 + margin, target.x - bubbleWidth / 2 - 80)
            }

            return CGPoint(
                x: preferredX,
                y: min(size.height - bubbleHeight / 2 - margin, targetBottom + bubbleHeight / 2 + 80)
            )
        }

        // If there is room above the target, put bubble above.
        if targetTop > bubbleHeight + margin {
            return CGPoint(
                x: clamp(
                    targetMidX,
                    min: bubbleWidth / 2 + margin,
                    max: size.width - bubbleWidth / 2 - margin
                ),
                y: targetTop - bubbleHeight / 2 - margin
            )
        }

        // Otherwise put bubble below.
        return CGPoint(
            x: clamp(
                targetMidX,
                min: bubbleWidth / 2 + margin,
                max: size.width - bubbleWidth / 2 - margin
            ),
            y: min(
                size.height - bubbleHeight / 2 - margin,
                targetBottom + bubbleHeight / 2 + margin
            )
        )
    }

    private func clamp(_ value: CGFloat, min: CGFloat, max: CGFloat) -> CGFloat {
        Swift.max(min, Swift.min(value, max))
    }
}
