import AppKit
import ApplicationServices
import CoreGraphics
import MouseFireKit

/// Grid mode: recursive 3×3 selection driven by `SelectionState`, rendered through a shared
/// `OverlaySession`. A click resets to the top-level grid (sticky multi-click); only Escape
/// dismisses. Once cells get small, a magnifier **loupe** appears (Screen Recording
/// permitting). Key bindings and colours come from the live `SettingsStore`.
@MainActor
final class GridController {
    /// Invoked when a session can't start because Accessibility isn't granted.
    var onNeedsAccessibility: (() -> Void)?

    private let store: SettingsStore
    private let session = OverlaySession()
    private var state: SelectionState?
    private var origin = CGScreenPoint(x: 0, y: 0)
    private var screenBounds = CGScreenRect(x: 0, y: 0, width: 0, height: 0)

    // Loupe / capture state.
    private var capturedImage: CGImage?
    private var captureGeneration = 0
    private var captureInFlight = false
    private var activeDisplayID: CGDirectDisplayID?
    private var capturePixelSize = CGSize.zero
    private var didPromptScreenRecording = false
    private let loupeMaxSize: CGFloat = 360
    private let loupeMargin: CGFloat = 16

    init(store: SettingsStore) {
        self.store = store
        session.keyHandler = { [weak self] keyCode, modifiers in self?.handleKey(keyCode, modifiers) ?? false }
        session.onAutoDismiss = { [weak self] in
            self?.state = nil
            self?.resetCapture()
        }
    }

    private var theme: Theme { store.settings.theme }

    var isShowing: Bool { session.isShowing }

    func hide() {
        session.stop()
        state = nil
        resetCapture()
    }

    func show() {
        guard !session.isShowing else { return }
        guard AXIsProcessTrusted() else { onNeedsAccessibility?(); return }
        guard let active = session.start(
            theme: theme,
            content: .grid(cells: [], isFinalLevel: false, loupe: nil)
        ) else {
            onNeedsAccessibility?()
            return
        }

        origin = CGScreenPoint(x: active.cgBounds.minX, y: active.cgBounds.minY)
        screenBounds = active.cgBounds
        activeDisplayID = ScreenLocator.displayID(of: active.nsScreen)
        let scale = active.nsScreen.backingScaleFactor
        capturePixelSize = CGSize(width: active.cgBounds.width * scale, height: active.cgBounds.height * scale)
        resetCapture()

        let selection = SelectionState(screen: active.cgBounds, config: store.settings.selectionConfig)
        state = selection
        session.update(theme: theme, content: gridContent(selection))
    }

    private func handleKey(_ keyCode: UInt16, _ modifiers: KeyModifiers) -> Bool {
        guard var selection = state else { return true }
        let outcome = selection.handle(keyCode: keyCode, modifiers: modifiers)
        state = selection

        switch outcome {
        case .updated:
            maybeStartCapture(for: selection)
            session.update(theme: theme, content: gridContent(selection))

        case .click(let point, let action):
            // Sticky multi-click: reset to the top-level grid and click through the panel.
            // The underlying UI may change, so drop the snapshot and re-capture next round.
            let bounds = selection.screen
            let fresh = selection.restarted()
            state = fresh
            resetCapture()
            session.update(theme: theme, content: gridContent(fresh))
            DispatchQueue.main.async { ClickSynthesizer.perform(action, at: point, within: bounds) }

        case .cancelled:
            state = nil
            DispatchQueue.main.async { [weak self] in self?.hide() }

        case .ignored:
            break
        }

        session.bumpActivity()
        return true
    }

    // MARK: Capture lifecycle

    private func resetCapture() {
        capturedImage = nil
        captureInFlight = false
        captureGeneration &+= 1 // invalidate any in-flight capture
    }

    /// Capture once, lazily, on the first narrowing — so a quick top-level click never
    /// triggers a screen capture, and the snapshot is ready by the time cells shrink.
    private func maybeStartCapture(for selection: SelectionState) {
        guard selection.depth >= 1, capturedImage == nil, !captureInFlight,
              let displayID = activeDisplayID else { return }
        guard CGPreflightScreenCaptureAccess() else {
            requestScreenRecordingOnce()
            return
        }

        captureInFlight = true
        // `resetCapture()` already bumped the generation; reuse it (only one capture is ever
        // in flight per session, guarded by capturedImage == nil && !captureInFlight).
        let generation = captureGeneration
        let width = Int(capturePixelSize.width.rounded())
        let height = Int(capturePixelSize.height.rounded())

        Task { @MainActor [weak self] in
            let captured = await ScreenCapturer.capture(displayID: displayID, pixelWidth: width, pixelHeight: height)
            guard let self, self.captureGeneration == generation, self.session.isShowing else { return }
            self.captureInFlight = false
            guard let captured else { return }
            self.capturedImage = captured.cgImage
            if let current = self.state {
                self.session.update(theme: self.theme, content: self.gridContent(current))
            }
        }
    }

    private func requestScreenRecordingOnce() {
        guard !didPromptScreenRecording else { return }
        didPromptScreenRecording = true
        _ = CGRequestScreenCaptureAccess()
    }

    // MARK: Rendering

    private func gridContent(_ selection: SelectionState) -> OverlayContent {
        let spec = selection.config.grid
        let localRegion = selection.region.local(to: origin)
        let cells = renderCells(of: localRegion, spec: spec)
        let loupe = makeLoupe(selection, spec: spec)
        return .grid(cells: cells, isFinalLevel: selection.isFinalLevel, loupe: loupe)
    }

    private func makeLoupe(_ selection: SelectionState, spec: GridSpec) -> LoupeRender? {
        guard let image = capturedImage, selection.depth >= 1 else { return nil }
        // Place the loupe by the *first* narrowed cell, not the current region, so it stays
        // pinned in one corner for the whole drill-down instead of hopping between corners
        // as the selection deepens. The crop below still follows the current region.
        let anchor = selection.firstNarrowedRegion ?? selection.region
        let frameGlobal = Loupe.frame(
            screen: selection.screen,
            region: anchor,
            maxSize: loupeMaxSize,
            margin: loupeMargin
        )
        guard Loupe.magnifies(frame: frameGlobal, region: selection.region),
              let cropped = crop(image, to: selection.region) else { return nil }

        let frameLocal = frameGlobal.local(to: origin)
        let loupeCells = renderCells(of: frameLocal, spec: spec)
        return LoupeRender(
            image: cropped,
            frame: frameLocal.cgRect,
            cells: loupeCells,
            isFinalLevel: selection.isFinalLevel
        )
    }

    private func renderCells(of region: CGScreenRect, spec: GridSpec) -> [RenderCell] {
        Geometry.subdivide(region, by: spec).enumerated().map { index, cell in
            RenderCell(id: index, label: cell.label, rect: cell.rect.cgRect)
        }
    }

    private func crop(_ image: CGImage, to region: CGScreenRect) -> CGImage? {
        let rect = Loupe.cropRect(
            region: region,
            screen: screenBounds,
            imagePixelWidth: image.width,
            imagePixelHeight: image.height
        )
        guard rect.width >= 1, rect.height >= 1 else { return nil }
        return image.cropping(to: rect)
    }
}
