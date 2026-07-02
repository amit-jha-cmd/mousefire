import AppKit

// MouseFire runs as a menu-bar *agent*: no Dock icon, no main window, no ⌘-Tab entry.
// `.accessory` is the programmatic equivalent of LSUIElement; we set both (here and in
// Info.plist) so the behaviour holds however the binary is launched.
let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
