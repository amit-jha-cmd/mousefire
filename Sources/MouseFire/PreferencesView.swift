import AppKit
import MouseFireKit
import SwiftUI

/// The Settings window: remap the grid keys, the activation hotkeys (chord *or* a modifier
/// double-tap), and the scroll keys, and tune the colour theme. Bound directly to
/// `SettingsStore`, so changes persist (and re-register the hotkeys) immediately.
struct PreferencesView: View {
    @ObservedObject var store: SettingsStore
    @StateObject private var recorder = KeyRecorder()

    private static let hotkeyGrid = "hotkey-grid"
    private static let hotkeySmart = "hotkey-smart"
    private static let hotkeyScroll = "hotkey-scroll"

    var body: some View {
        Form {
            Section {
                Text("Click a cell, then press a key to bind it. If the key is already used, the two cells swap. Esc cancels.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                gridSection
            } header: {
                Text("Grid keys")
            }

            Section {
                depthRow
                Text("Each level narrows into a finer 3×3 grid before the click. More levels = more precise targeting but more key presses. Space or Return clicks the current cell sooner.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Grid depth")
            }

            Section {
                hotkeyRow("Open grid", id: Self.hotkeyGrid, hotkey: store.settings.hotkeys.grid)
                hotkeyRow("Smart mode", id: Self.hotkeySmart, hotkey: store.settings.hotkeys.smart)
                hotkeyRow("Scroll mode", id: Self.hotkeyScroll, hotkey: store.settings.hotkeys.scroll)
                Text("Click Record, then press a chord (with at least one modifier) — or double-tap a modifier like ⌥⌥. Esc cancels.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Hotkeys")
            }

            Section {
                scrollRow("Up", id: "scroll-up", keys: store.settings.scroll.up)
                scrollRow("Down", id: "scroll-down", keys: store.settings.scroll.down)
                scrollRow("Left", id: "scroll-left", keys: store.settings.scroll.left)
                scrollRow("Right", id: "scroll-right", keys: store.settings.scroll.right)
                Text("Recording sets one key per direction. Restore Defaults brings back the arrows + H J K L.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Scroll keys")
            }

            Section {
                dimRow
                colorRow("Cell border", \.cellBorder)
                colorRow("Final-level tint", \.finalLevelTint)
                colorRow("Label text", \.labelText)
                colorRow("Label background", \.labelBackground)
                colorRow("Hint text", \.hintText)
                colorRow("Hint background", \.hintBackground)
                colorRow("Loupe border", \.loupeBorder)
            } header: {
                Text("Colours")
            }

            Section {
                Button("Restore Defaults", role: .destructive) { store.resetToDefaults() }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 740)
        .onAppear { recorder.onCapture = handleCapture }
        .onDisappear { recorder.stop() }
    }

    // MARK: Grid keys

    private var gridSection: some View {
        VStack(spacing: 8) {
            ForEach(0 ..< 3, id: \.self) { row in
                HStack(spacing: 8) {
                    ForEach(0 ..< 3, id: \.self) { column in
                        cellButton(index: row * 3 + column)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private func cellButton(index: Int) -> some View {
        let keys = store.settings.gridKeys
        let label = index < keys.count ? keys[index].label : "?"
        let id = "grid-\(index)"
        let isRecording = recorder.recordingID == id
        return Button {
            recorder.toggle(id)
        } label: {
            Text(isRecording ? "…" : label)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .frame(width: 70, height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isRecording ? Color.accentColor.opacity(0.25) : Color.gray.opacity(0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isRecording ? Color.accentColor : Color.gray.opacity(0.4),
                                lineWidth: isRecording ? 2 : 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: Grid depth

    private var depthRow: some View {
        Stepper(
            value: Binding(
                get: { store.settings.gridDepth },
                set: { store.settings.gridDepth = $0 }
            ),
            in: Settings.gridDepthRange
        ) {
            HStack {
                Text("Grid levels")
                Spacer()
                Text("\(store.settings.gridDepth)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Hotkeys

    private func hotkeyRow(_ title: String, id: String, hotkey: Hotkey) -> some View {
        HStack {
            Text(title)
            Spacer()
            recorderButton(id: id, text: hotkey.display, width: 130)
        }
    }

    // MARK: Scroll keys

    private func scrollRow(_ title: String, id: String, keys: [KeyCode]) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(keys.map { KeyName.label(forKeyCode: $0) }.joined(separator: " "))
                .foregroundStyle(.secondary)
            recorderButton(id: id, text: "Set", width: 64)
        }
    }

    // MARK: Colours

    private var dimRow: some View {
        HStack {
            Text("Dim")
            Slider(
                value: Binding(get: { store.settings.theme.dim }, set: { store.settings.theme.dim = $0 }),
                in: 0 ... 0.8
            )
        }
    }

    private func colorRow(_ title: String, _ keyPath: WritableKeyPath<Theme, RGBAColor>) -> some View {
        ColorPicker(title, selection: Binding(
            get: { Color(store.settings.theme[keyPath: keyPath]) },
            set: { store.settings.theme[keyPath: keyPath] = $0.rgba }
        ))
    }

    // MARK: Shared recorder button

    private func recorderButton(id: String, text: String, width: CGFloat) -> some View {
        let isRecording = recorder.recordingID == id
        return Button {
            recorder.toggle(id)
        } label: {
            Text(isRecording ? "Recording…" : text)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .lineLimit(1)
                .frame(width: width, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isRecording ? Color.accentColor.opacity(0.25) : Color.gray.opacity(0.12))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(isRecording ? Color.accentColor : Color.gray.opacity(0.4),
                                lineWidth: isRecording ? 2 : 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: Capture dispatch

    private func handleCapture(_ id: String, _ capture: KeyCapture) {
        if id.hasPrefix("grid-"), let index = Int(id.dropFirst("grid-".count)) {
            if case let .key(keyCode, label) = capture {
                bindGrid(index: index, keyCode: keyCode, label: label)
            }
            return
        }
        if id.hasPrefix("scroll-") {
            if case let .key(keyCode, _) = capture {
                setScroll(id: id, keyCode: keyCode)
            }
            return
        }
        guard let keyPath = hotkeyKeyPath(for: id) else { return }
        switch capture {
        case let .chord(keyCode, modifiers, label):
            store.settings.hotkeys[keyPath: keyPath] = Hotkey(trigger: .chord(keyCode: keyCode, modifiers: modifiers), label: label)
        case let .doubleTap(modifier):
            store.settings.hotkeys[keyPath: keyPath] = .doubleTap(modifier)
        case .key:
            break // an activation hotkey needs a modifier chord or a double-tap
        }
    }

    private func hotkeyKeyPath(for id: String) -> WritableKeyPath<HotkeySet, Hotkey>? {
        switch id {
        case Self.hotkeyGrid: return \.grid
        case Self.hotkeySmart: return \.smart
        case Self.hotkeyScroll: return \.scroll
        default: return nil
        }
    }

    private func setScroll(id: String, keyCode: UInt16) {
        switch id {
        case "scroll-up": store.settings.scroll.up = [keyCode]
        case "scroll-down": store.settings.scroll.down = [keyCode]
        case "scroll-left": store.settings.scroll.left = [keyCode]
        case "scroll-right": store.settings.scroll.right = [keyCode]
        default: break
        }
    }

    private func bindGrid(index: Int, keyCode: UInt16, label: String) {
        var keys = store.settings.gridKeys
        guard keys.indices.contains(index) else { return }
        let previous = keys[index]
        if let duplicate = keys.firstIndex(where: { $0.keyCode == keyCode }), duplicate != index {
            keys[duplicate] = previous // swap so the set stays unique
        }
        keys[index] = KeyLabel(keyCode, label)
        store.settings.gridKeys = keys
    }
}

/// What a recorder captured.
enum KeyCapture {
    case key(keyCode: UInt16, label: String)
    case chord(keyCode: UInt16, modifiers: KeyModifiers, label: String)
    case doubleTap(Modifier)
}

/// Captures the next key/chord/modifier-double-tap for the Preferences recorders. A reference
/// type so the local event monitor's escaping closure stays well-behaved under Swift 6.
@MainActor
final class KeyRecorder: ObservableObject {
    @Published private(set) var recordingID: String?
    private var monitor: Any?
    private var detector = DoubleTapDetector()

    var onCapture: ((String, KeyCapture) -> Void)?

    func toggle(_ id: String) {
        if recordingID == id { stop() } else { start(id) }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recordingID = nil
    }

    private func start(_ id: String) {
        stop()
        recordingID = id
        detector = DoubleTapDetector()
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }

            if event.type == .flagsChanged {
                let pressed = Modifier.pressed(in: event.modifierFlags)
                if let modifier = self.detector.flagsChanged(pressed: pressed, at: event.timestamp) {
                    self.onCapture?(id, .doubleTap(modifier))
                    self.stop()
                }
                return event // don't swallow modifier changes
            }

            // keyDown
            self.detector.keyWasPressed()
            if event.keyCode == 53 { // Escape cancels recording
                self.stop()
                return nil
            }
            let modifiers = KeyModifiers(event.modifierFlags)
            let keyLabel = KeyName.label(for: event)
            if modifiers.isEmpty {
                self.onCapture?(id, .key(keyCode: UInt16(event.keyCode), label: keyLabel))
            } else {
                self.onCapture?(id, .chord(keyCode: UInt16(event.keyCode), modifiers: modifiers, label: modifiers.symbols + keyLabel))
            }
            self.stop()
            return nil // swallow so the captured key doesn't act elsewhere
        }
    }
}
