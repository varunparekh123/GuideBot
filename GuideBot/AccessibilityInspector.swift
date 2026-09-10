import AppKit
import ApplicationServices
import Foundation

struct AccessibilityElementSnapshot: Sendable {
    let label: String
    let role: String
    let frame: CGRect
    let isEnabled: Bool
    let isSelected: Bool?
}

final class AccessibilityInspector {
    var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    @discardableResult
    func requestPermission() -> Bool {
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary

        return AXIsProcessTrustedWithOptions(options)
    }

    func visibleElements(maximumCount: Int = 500) -> [AccessibilityElementSnapshot] {
        guard isTrusted,
              let application = NSWorkspace.shared.frontmostApplication else {
            return []
        }

        let appElement = AXUIElementCreateApplication(application.processIdentifier)
        var focusedWindowValue: CFTypeRef?

        guard AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedWindowAttribute as CFString,
            &focusedWindowValue
        ) == .success,
              let focusedWindowValue,
              CFGetTypeID(focusedWindowValue) == AXUIElementGetTypeID() else {
            return []
        }

        let focusedWindow = unsafeBitCast(focusedWindowValue, to: AXUIElement.self)
        var snapshots: [AccessibilityElementSnapshot] = []
        var visited = Set<CFHashCode>()

        walk(
            element: focusedWindow,
            depth: 0,
            maximumDepth: 12,
            maximumCount: maximumCount,
            visited: &visited,
            snapshots: &snapshots
        )

        return snapshots
    }

    func bestMatch(
        label targetLabel: String,
        role targetRole: String?,
        in elements: [AccessibilityElementSnapshot]
    ) -> AccessibilityElementSnapshot? {
        let normalizedTarget = normalize(targetLabel)
        guard !normalizedTarget.isEmpty else { return nil }

        let normalizedRole = normalize(targetRole ?? "")

        return elements
            .filter { $0.isEnabled && !$0.frame.isEmpty && !$0.frame.isNull }
            .map { element -> (AccessibilityElementSnapshot, Int) in
                let label = normalize(element.label)
                let role = normalize(element.role)
                var score = 0

                if label == normalizedTarget {
                    score += 100
                } else if label.contains(normalizedTarget) || normalizedTarget.contains(label) {
                    score += 60
                } else {
                    let targetWords = Set(normalizedTarget.split(separator: " "))
                    let labelWords = Set(label.split(separator: " "))
                    score += targetWords.intersection(labelWords).count * 12
                }

                if !normalizedRole.isEmpty {
                    let roleWords = Set(normalizedRole.split(separator: " "))
                    score += roleWords.filter { role.contains($0) }.count * 8
                }

                if element.isSelected == true {
                    score += 2
                }

                return (element, score)
            }
            .filter { $0.1 >= 45 }
            .max { lhs, rhs in lhs.1 < rhs.1 }?
            .0
    }

    private func walk(
        element: AXUIElement,
        depth: Int,
        maximumDepth: Int,
        maximumCount: Int,
        visited: inout Set<CFHashCode>,
        snapshots: inout [AccessibilityElementSnapshot]
    ) {
        guard depth <= maximumDepth, snapshots.count < maximumCount else { return }

        let identifier = CFHash(element)
        guard visited.insert(identifier).inserted else { return }

        if let snapshot = snapshot(for: element) {
            snapshots.append(snapshot)
        }

        for child in elementArrayAttribute(kAXChildrenAttribute, of: element) {
            walk(
                element: child,
                depth: depth + 1,
                maximumDepth: maximumDepth,
                maximumCount: maximumCount,
                visited: &visited,
                snapshots: &snapshots
            )
        }
    }

    private func snapshot(for element: AXUIElement) -> AccessibilityElementSnapshot? {
        let label = firstNonEmpty(
            stringAttribute(kAXTitleAttribute, of: element),
            stringAttribute(kAXDescriptionAttribute, of: element),
            stringAttribute(kAXValueAttribute, of: element),
            stringAttribute(kAXIdentifierAttribute, of: element)
        )

        guard let label,
              let role = stringAttribute(kAXRoleAttribute, of: element),
              let frame = frame(of: element) else {
            return nil
        }

        return AccessibilityElementSnapshot(
            label: label,
            role: role.replacingOccurrences(of: "AX", with: ""),
            frame: frame,
            isEnabled: boolAttribute(kAXEnabledAttribute, of: element) ?? true,
            isSelected: boolAttribute(kAXSelectedAttribute, of: element)
        )
    }

    private func frame(of element: AXUIElement) -> CGRect? {
        guard let positionValue = rawAttribute(kAXPositionAttribute, of: element),
              let sizeValue = rawAttribute(kAXSizeAttribute, of: element),
              CFGetTypeID(positionValue) == AXValueGetTypeID(),
              CFGetTypeID(sizeValue) == AXValueGetTypeID() else {
            return nil
        }

        var position = CGPoint.zero
        var size = CGSize.zero
        let positionAXValue = unsafeBitCast(positionValue, to: AXValue.self)
        let sizeAXValue = unsafeBitCast(sizeValue, to: AXValue.self)

        guard AXValueGetValue(positionAXValue, .cgPoint, &position),
              AXValueGetValue(sizeAXValue, .cgSize, &size),
              size.width > 0,
              size.height > 0 else {
            return nil
        }

        return CGRect(origin: position, size: size)
    }

    private func elementArrayAttribute(_ attribute: String, of element: AXUIElement) -> [AXUIElement] {
        guard let value = rawAttribute(attribute, of: element) as? [AXUIElement] else {
            return []
        }

        return value
    }

    private func stringAttribute(_ attribute: String, of element: AXUIElement) -> String? {
        guard let value = rawAttribute(attribute, of: element) else { return nil }
        if let string = value as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        return nil
    }

    private func boolAttribute(_ attribute: String, of element: AXUIElement) -> Bool? {
        rawAttribute(attribute, of: element) as? Bool
    }

    private func rawAttribute(_ attribute: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else {
            return nil
        }
        return value
    }

    private func firstNonEmpty(_ values: String?...) -> String? {
        values.compactMap { $0 }.first
    }

    private func normalize(_ value: String) -> String {
        value
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
