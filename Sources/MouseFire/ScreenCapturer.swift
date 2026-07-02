import CoreGraphics
import Foundation
import ScreenCaptureKit

/// A captured frame. CGImage is immutable and safe to read from any thread, so we mark the
/// wrapper `@unchecked Sendable` to carry it across the capture's async boundary.
struct CapturedImage: @unchecked Sendable {
    let cgImage: CGImage
}

/// One-shot screen capture via ScreenCaptureKit (the non-deprecated path on macOS 14+),
/// used only to feed the grid loupe. Our own overlay is excluded so the loupe shows the
/// real content, not the dim scrim. Returns `nil` (no loupe) if Screen Recording isn't
/// granted or capture fails — the grid keeps working regardless.
enum ScreenCapturer {
    static func capture(displayID: CGDirectDisplayID, pixelWidth: Int, pixelHeight: Int) async -> CapturedImage? {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first(where: { $0.displayID == displayID }) else { return nil }

            let ownPID = ProcessInfo.processInfo.processIdentifier
            let filter: SCContentFilter
            if let ownApp = content.applications.first(where: { $0.processID == ownPID }) {
                filter = SCContentFilter(display: display, excludingApplications: [ownApp], exceptingWindows: [])
            } else {
                filter = SCContentFilter(display: display, excludingWindows: [])
            }

            let config = SCStreamConfiguration()
            config.width = max(pixelWidth, 1)
            config.height = max(pixelHeight, 1)
            config.showsCursor = false

            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            return CapturedImage(cgImage: image)
        } catch {
            return nil
        }
    }
}
