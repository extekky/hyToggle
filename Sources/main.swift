import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // без иконки в Dock

let delegate = AppDelegate()
app.delegate = delegate
app.run()
