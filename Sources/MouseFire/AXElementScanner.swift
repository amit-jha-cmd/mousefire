import AppKit
import ApplicationServices
import MouseFireKit

/// One actionable element found by the scanner.
struct AXHintTarget {
    let element: AXUIElement
    /// Element bounds in global Quartz (top-left) coordinates.
    let frame: CGScreenRect
    let role: String
}

/// Enumerates actionable Accessibility elements of the frontmost app's focused window.
///
/// This is the perf-sensitive part. For a robust first cut it walks the tree breadth-first
/// with hard caps on depth, nodes visited, and targets collected, and sets a short AX
/// messaging timeout so a busy target app can never hang us. (Batched attribute reads and
/// background traversal are the documented next optimizations.)
///
/// AX attribute/action names are passed as plain string literals on purpose — the imported
/// `kAX…` globals are mutable C globals that Swift 6 rejects as not concurrency-safe.
final class AXElementScanner {
    private let maxTargets = 400
    private let maxVisited = 4000
    private let maxDepth = 35
    private let minSize: CGFloat = 6
    private let messagingTimeout: Float = 0.2
    /// Hard wall-clock budget so a slow/hung target app can never stall the scan.
    private let maxScanSeconds: CFTimeInterval = 0.5

    private let actionableRoles: Set<String> = [
        "AXButton", "AXLink", "AXMenuItem", "AXMenuButton", "AXPopUpButton",
        "AXCheckBox", "AXRadioButton", "AXTextField", "AXTextArea", "AXSearchField",
        "AXComboBox", "AXDisclosureTriangle", "AXSlider", "AXIncrementor",
        "AXSegmentedControl", "AXToolbarButton", "AXTabButton", "AXSwitch", "AXStepper",
    ]

    /// Find actionable elements intersecting `bounds` (the active screen, Quartz coords).
    func scan(within bounds: CGScreenRect) -> [AXHintTarget] {
        guard let app = NSWorkspace.shared.frontmostApplication else { return [] }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(axApp, messagingTimeout)

        let roots: [AXUIElement]
        if let focused = copyElement(axApp, "AXFocusedWindow") {
            roots = [focused]
        } else {
            roots = copyElements(axApp, "AXWindows")
        }
        guard !roots.isEmpty else { return [] }

        var results: [AXHintTarget] = []
        var queue: [(element: AXUIElement, depth: Int)] = roots.map { ($0, 0) }
        var head = 0
        var visited = 0
        let deadline = CFAbsoluteTimeGetCurrent() + maxScanSeconds

        while head < queue.count, results.count < maxTargets, visited < maxVisited,
              CFAbsoluteTimeGetCurrent() < deadline {
            let (element, depth) = queue[head]
            head += 1
            visited += 1

            let role = copyString(element, "AXRole") ?? ""
            if actionableRoles.contains(role),
               let frame = copyFrame(element),
               frame.width >= minSize, frame.height >= minSize,
               bounds.intersects(frame) {
                results.append(AXHintTarget(element: element, frame: frame, role: role))
            }

            if depth < maxDepth {
                for child in copyElements(element, "AXChildren") {
                    queue.append((child, depth + 1))
                }
            }
        }
        return results
    }

    // MARK: AX attribute helpers (type-guarded — no blind force casts)

    private func copyString(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }

    private func copyElement(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let result = value, CFGetTypeID(result) == AXUIElementGetTypeID() else { return nil }
        return (result as! AXUIElement) // safe: type id checked above
    }

    private func copyElements(_ element: AXUIElement, _ attribute: String) -> [AXUIElement] {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return [] }
        return (value as? [AXUIElement]) ?? []
    }

    private func copyFrame(_ element: AXUIElement) -> CGScreenRect? {
        guard let position = copyPoint(element, "AXPosition"),
              let size = copySize(element, "AXSize") else { return nil }
        return CGScreenRect(x: position.x, y: position.y, width: size.width, height: size.height)
    }

    private func copyPoint(_ element: AXUIElement, _ attribute: String) -> CGPoint? {
        guard let axValue = copyAXValueRef(element, attribute) else { return nil }
        var point = CGPoint.zero
        guard AXValueGetValue(axValue, .cgPoint, &point) else { return nil }
        return point
    }

    private func copySize(_ element: AXUIElement, _ attribute: String) -> CGSize? {
        guard let axValue = copyAXValueRef(element, attribute) else { return nil }
        var size = CGSize.zero
        guard AXValueGetValue(axValue, .cgSize, &size) else { return nil }
        return size
    }

    private func copyAXValueRef(_ element: AXUIElement, _ attribute: String) -> AXValue? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let result = value, CFGetTypeID(result) == AXValueGetTypeID() else { return nil }
        return (result as! AXValue) // safe: type id checked above
    }
}
