import AppKit
import SwiftUI

/// The practice arena: an AppKit surface that draws the current target and reports where clicks
/// land. It hit-tests every click itself — it's the only thing that knows its real pixel bounds —
/// so both hits *and* misses are captured. A synthetic click from grid mode arrives here as an
/// ordinary `mouseDown`, exactly as it would in any other app under the cursor.
final class PracticeArenaNSView: NSView {
    /// Current target center in normalized `0...1` arena coordinates, or `nil` when idle.
    var targetUnit: CGPoint? { didSet { needsDisplay = true } }
    /// Target diameter in points.
    var targetDiameter: CGFloat = 52 { didSet { needsDisplay = true } }
    /// Called on every click while a target is showing: `true` if it landed on the target.
    var onClick: ((Bool) -> Void)?

    /// The last click, drawn as a lingering ring (green hit / red miss) until the next click.
    private var feedback: (point: CGPoint, hit: Bool)?

    override var isFlipped: Bool { true } // top-left origin, so `unit.y` maps straight down

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard let center = targetCenter() else {
            super.mouseDown(with: event)
            return
        }
        let point = convert(event.locationInWindow, from: nil)
        let hit = hypot(point.x - center.x, point.y - center.y) <= targetDiameter / 2
        feedback = (point, hit)
        needsDisplay = true
        onClick?(hit)
    }

    func clearFeedback() {
        feedback = nil
        needsDisplay = true
    }

    private func targetCenter() -> CGPoint? {
        guard let unit = targetUnit else { return nil }
        return CGPoint(x: unit.x * bounds.width, y: unit.y * bounds.height)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.textBackgroundColor.setFill()
        bounds.fill()

        if let feedback {
            let color: NSColor = feedback.hit ? .systemGreen : .systemRed
            let radius: CGFloat = feedback.hit ? targetDiameter / 2 + 7 : 15
            let ring = NSBezierPath(ovalIn: NSRect(
                x: feedback.point.x - radius, y: feedback.point.y - radius,
                width: radius * 2, height: radius * 2
            ))
            ring.lineWidth = 3
            color.setStroke()
            ring.stroke()
        }

        guard let center = targetCenter() else { return }
        let radius = targetDiameter / 2
        let rect = NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

        NSColor.controlAccentColor.setFill()
        NSBezierPath(ovalIn: rect).fill()

        NSColor.white.withAlphaComponent(0.9).setStroke()
        let border = NSBezierPath(ovalIn: rect)
        border.lineWidth = 2
        border.stroke()

        // A bullseye dot so there's an exact point to aim the grid at.
        let dot = max(2, radius * 0.12)
        NSColor.white.setFill()
        NSBezierPath(ovalIn: NSRect(x: center.x - dot, y: center.y - dot, width: dot * 2, height: dot * 2)).fill()
    }
}

/// SwiftUI bridge for the arena.
struct PracticeArena: NSViewRepresentable {
    var targetUnit: CGPoint?
    var targetDiameter: CGFloat
    var onClick: (Bool) -> Void

    func makeNSView(context: Context) -> PracticeArenaNSView {
        let view = PracticeArenaNSView()
        view.onClick = onClick
        return view
    }

    func updateNSView(_ view: PracticeArenaNSView, context: Context) {
        view.onClick = onClick
        view.targetDiameter = targetDiameter
        view.targetUnit = targetUnit
        if targetUnit == nil { view.clearFeedback() }
    }
}
