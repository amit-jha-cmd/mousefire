import CoreGraphics
import MouseFireKit
import SwiftUI

/// A grid cell label, already mapped into the panel's local (top-left) coordinate space.
struct RenderCell: Identifiable {
    let id: Int
    let label: String
    let rect: CGRect
}

/// A Smart-mode hint badge for one actionable element.
struct RenderHint: Identifiable {
    let id: Int
    let label: String
    /// How many leading characters the user has already typed (styled as "done").
    let matched: Int
    let point: CGPoint
}

/// The magnified loupe shown over the grid once cells get small. All geometry is in the
/// overlay's local (top-left) coordinate space.
struct LoupeRender {
    /// Screen content cropped to the current region (drawn magnified to fill `frame`).
    let image: CGImage
    let frame: CGRect
    /// The 3×3 grid drawn over the loupe at a large, readable size.
    let cells: [RenderCell]
    let isFinalLevel: Bool
}

/// The two things the overlay can show. A session is in exactly one mode at a time.
enum OverlayContent {
    case grid(cells: [RenderCell], isFinalLevel: Bool, loupe: LoupeRender?)
    case hints([RenderHint])
    case scroll
}

/// Everything the overlay view needs for one frame.
struct OverlayRenderModel {
    var theme: Theme
    var content: OverlayContent
}

/// Observable bridge between a controller and the SwiftUI overlay.
@MainActor
final class OverlayViewModel: ObservableObject {
    @Published var model: OverlayRenderModel

    init(model: OverlayRenderModel) {
        self.model = model
    }
}
