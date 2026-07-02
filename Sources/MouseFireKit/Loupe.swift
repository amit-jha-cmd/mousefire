import CoreGraphics

/// Pure layout math for the Smart-zoom **loupe** — the floating magnifier shown over the
/// grid at deep levels. Kept here so placement is unit-tested independently of capture/UI.
public enum Loupe {
    /// Place a loupe of at most `maxSize` (its longer side) in the screen corner farthest
    /// from `region`'s center, inset by `margin`. The loupe keeps the screen's aspect ratio
    /// so a region (always screen-aspect, since the grid divides both axes by 3) maps into
    /// it with a single uniform scale and no letterboxing.
    public static func frame(
        screen: CGScreenRect,
        region: CGScreenRect,
        maxSize: CGFloat,
        margin: CGFloat
    ) -> CGScreenRect {
        let aspect = screen.width / Swift.max(screen.height, 1)
        let width: CGFloat
        let height: CGFloat
        if aspect >= 1 {
            width = maxSize
            height = maxSize / aspect
        } else {
            height = maxSize
            width = maxSize * aspect
        }

        let left = screen.minX + margin
        let right = screen.maxX - margin - width
        let top = screen.minY + margin
        let bottom = screen.maxY - margin - height

        let candidates = [
            CGScreenRect(x: left, y: top, width: width, height: height),
            CGScreenRect(x: right, y: top, width: width, height: height),
            CGScreenRect(x: left, y: bottom, width: width, height: height),
            CGScreenRect(x: right, y: bottom, width: width, height: height),
        ]

        let center = region.center
        func distanceSquared(_ rect: CGScreenRect) -> CGFloat {
            let dx = rect.midX - center.x
            let dy = rect.midY - center.y
            return dx * dx + dy * dy
        }
        return candidates.max(by: { distanceSquared($0) < distanceSquared($1) }) ?? candidates[0]
    }

    /// Whether a loupe of `frame` would actually magnify `region` rather than shrink it.
    public static func magnifies(frame: CGScreenRect, region: CGScreenRect) -> Bool {
        frame.width >= region.width
    }

    /// The crop rectangle (in image **pixels**, integral) that maps `region` out of a
    /// full-`screen` capture of size `imagePixelWidth`×`imagePixelHeight`. Integral so the
    /// magnified crop stays pixel-aligned with the grid drawn over it.
    public static func cropRect(
        region: CGScreenRect,
        screen: CGScreenRect,
        imagePixelWidth: Int,
        imagePixelHeight: Int
    ) -> CGRect {
        guard screen.width > 0, screen.height > 0 else { return .zero }
        let scaleX = CGFloat(imagePixelWidth) / screen.width
        let scaleY = CGFloat(imagePixelHeight) / screen.height
        return CGRect(
            x: (region.minX - screen.minX) * scaleX,
            y: (region.minY - screen.minY) * scaleY,
            width: region.width * scaleX,
            height: region.height * scaleY
        ).integral
    }
}
