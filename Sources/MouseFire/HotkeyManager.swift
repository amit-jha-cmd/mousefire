import AppKit
import Carbon.HIToolbox
import MouseFireKit

/// Registers global activation hotkeys via Carbon's `RegisterEventHotKey`, driven by the
/// user's configured `Hotkey`s. Carbon hotkeys need no special permission to register and
/// fire on the main thread. A single Carbon event handler dispatches all chords by id.
@MainActor
final class HotkeyManager {
    private var actions: [UInt32: () -> Void] = [:]
    private var hotKeyRefs: [EventHotKeyRef] = []
    private var handlerRef: EventHandlerRef?
    private var nextID: UInt32 = 1

    func register(keyCode: KeyCode, modifiers: KeyModifiers, action: @escaping () -> Void) {
        installHandlerIfNeeded()

        let id = nextID
        nextID += 1
        actions[id] = action

        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: 0x4D46_4B59, id: id) // 'MFKY'
        RegisterEventHotKey(
            UInt32(keyCode),
            carbonModifiers(modifiers),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        if let ref { hotKeyRefs.append(ref) }
    }

    /// Unregister every hotkey (the shared event handler stays installed; it simply has no
    /// actions to dispatch until something is registered again).
    func unregisterAll() {
        for ref in hotKeyRefs { UnregisterEventHotKey(ref) }
        hotKeyRefs.removeAll()
        actions.removeAll()
    }

    private func carbonModifiers(_ modifiers: KeyModifiers) -> UInt32 {
        var mask: UInt32 = 0
        if modifiers.control { mask |= UInt32(controlKey) }
        if modifiers.option { mask |= UInt32(optionKey) }
        if modifiers.command { mask |= UInt32(cmdKey) }
        if modifiers.shift { mask |= UInt32(shiftKey) }
        return mask
    }

    private func installHandlerIfNeeded() {
        guard handlerRef == nil else { return }

        var spec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: OSType(kEventHotKeyPressed)
        )
        let context = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let userData, let event else { return noErr }
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr else { return noErr }
                let id = hotKeyID.id
                let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
                MainActor.assumeIsolated { manager.actions[id]?() }
                return noErr
            },
            1,
            &spec,
            context,
            &handlerRef
        )
    }
}
