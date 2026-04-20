import AppKit

let application = NSApplication.shared
let delegate = AFKAlertAppDelegate()

application.setActivationPolicy(.accessory)
application.delegate = delegate
application.run()
