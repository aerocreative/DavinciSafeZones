// ShotcutSafeZones for macOS: shows what social apps put on top of a vertical video in Shotcut.
// The pictures float over Shotcut's player in their own window. They are never in the
// project, so they can't end up in an export.
import AppKit

let apps = [("tiktok", "TikTok"), ("reels", "Instagram Reels"), ("shorts", "YouTube Shorts")]

// Finds the picture in Shotcut's player with the macOS Accessibility API. Runs away from
// the main thread, because Shotcut can take a while to answer when it is busy.
final class Player {
    private var shotcut: AXUIElement?
    private var window: AXUIElement?
    private var video: AXUIElement?
    private var process: pid_t = 0

    // Returns where the 9:16 picture is, measured from the top left of the main screen,
    // or nil when the overlay should hide.
    func find(process: pid_t, inFront: Bool) -> (CGRect?, String) {
        if process != self.process || window == nil || title() == nil {
            self.process = process
            let app = AXUIElementCreateApplication(process)
            AXUIElementSetMessagingTimeout(app, 1)
            shotcut = app
            video = nil
            // Shotcut's window can be missing from the list of windows, so this asks for the main one too.
            let main = value(app, kAXMainWindowAttribute)
            let windows = (value(app, kAXWindowsAttribute) as? [AXUIElement] ?? []) + (main == nil ? [] : [main as! AXUIElement])
            window = windows.first { (value($0, kAXTitleAttribute) as? String)?.hasSuffix(" - Shotcut") == true }
        }
        guard let shotcut, let window, let title = title() else { return (nil, "Can't find Shotcut's player.") }
        if zoomed() { return (nil, "Set Shotcut's player to Zoom Fit to see the overlay.") }

        if video == nil { video = findVideo(in: window) }
        guard let video, let area = frame(video), area.width >= 1, area.height >= 1 else {
            self.video = nil
            return (nil, "Can't find Shotcut's player.")
        }

        // The title reads "name - 1080x1920 30.00fps 2ch - Shotcut".
        var size = CGSize(width: 9, height: 16)
        var text = "Shotcut's video mode is Automatic, so this assumes your video is 9:16."
        if let match = title.range(of: #" - \d+x\d+ [^-]* - Shotcut$"#, options: .regularExpression) {
            let numbers = title[match].split { !$0.isNumber }
            size = CGSize(width: Double(numbers[0])!, height: Double(numbers[1])!)
            text = "This won't show in your export."
        }

        // The picture fills the player. In a wider project, use the 9:16 crop in the middle.
        let scale = min(area.width / size.width, area.height / size.height)
        let width = min(size.width * scale, size.height * scale * 9 / 16), height = width * 16 / 9
        let picture = CGRect(x: area.midX - width / 2, y: area.midY - height / 2, width: width, height: height)

        // Hide behind other programs, and don't cover a Shotcut dialog that sits on the player.
        if !inFront || value(window, kAXMinimizedAttribute) as? Bool == true { return (nil, text) }
        if let focused = value(shotcut, kAXFocusedWindowAttribute), !CFEqual(focused, window),
           let dialog = frame(focused as! AXUIElement), dialog.intersects(picture) { return (nil, text) }
        return (picture, text)
    }

    private func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var result: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, name as CFString, &result) == .success ? result : nil
    }

    private func title() -> String? {
        guard let window, let title = value(window, kAXTitleAttribute) as? String else { return nil }
        return title.hasSuffix(" - Shotcut") ? title : nil
    }

    private func frame(_ element: AXUIElement) -> CGRect? {
        guard let position = value(element, kAXPositionAttribute), let size = value(element, kAXSizeAttribute) else { return nil }
        var frame = CGRect.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &frame.origin),
              AXValueGetValue(size as! AXValue, .cgSize, &frame.size) else { return nil }
        return frame
    }

    // The player is close to the top of the tree, so this looks at one level at a time.
    private func findVideo(in window: AXUIElement) -> AXUIElement? {
        var level = [window]
        for _ in 0..<12 where !level.isEmpty {
            for element in level where (value(element, kAXIdentifierAttribute) as? String)?.hasSuffix("VideoWidget") == true {
                return element
            }
            level = level.flatMap { value($0, kAXChildrenAttribute) as? [AXUIElement] ?? [] }
        }
        return nil
    }

    // Shotcut saves the player's zoom as soon as it changes. 0 is Zoom Fit.
    private func zoomed() -> Bool {
        let settings = "com.meltytech.Shotcut" as CFString
        CFPreferencesAppSynchronize(settings)
        guard let zoom = CFPreferencesCopyAppValue("player.zoom" as CFString, settings) else { return false }
        return Double("\(zoom)") != 0
    }
}

final class Controller: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let status = NSTextField(wrappingLabelWithString: "")
    let player = Player()
    let worker = DispatchQueue(label: "player")
    var shown = Set(UserDefaults.standard.stringArray(forKey: "shown") ?? [])
    var pictures: [String: NSImageView] = [:]
    var panel, overlay: NSWindow!
    var following = false
    var activity: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        overlay = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 270, height: 480), styleMask: .borderless, backing: .buffered, defer: false)
        overlay.title = "ShotcutSafeZones overlay"
        overlay.isOpaque = false
        overlay.backgroundColor = .clear
        overlay.hasShadow = false
        overlay.ignoresMouseEvents = true
        overlay.isExcludedFromWindowsMenu = true

        let rows = NSStackView()
        rows.orientation = .vertical
        rows.alignment = .leading
        rows.spacing = 8
        rows.edgeInsets = NSEdgeInsets(top: 14, left: 14, bottom: 14, right: 14)
        for (id, name) in apps {
            let picture = NSImageView(frame: overlay.contentView!.bounds)
            picture.image = NSImage(contentsOf: Bundle.main.url(forResource: id, withExtension: "png")!)
            picture.imageScaling = .scaleAxesIndependently
            picture.autoresizingMask = [.width, .height]
            overlay.contentView!.addSubview(picture)
            pictures[id] = picture

            let box = NSButton(checkboxWithTitle: name, target: self, action: #selector(toggle))
            box.identifier = NSUserInterfaceItemIdentifier(id)
            box.state = shown.contains(id) ? .on : .off
            rows.addArrangedSubview(box)
        }
        status.widthAnchor.constraint(equalToConstant: 242).isActive = true
        status.heightAnchor.constraint(greaterThanOrEqualToConstant: 80).isActive = true
        rows.addArrangedSubview(status)

        panel = NSWindow(contentRect: CGRect(origin: .zero, size: rows.fittingSize), styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        panel.title = "ShotcutSafeZones"
        panel.contentView = rows
        panel.delegate = self
        panel.center()
        panel.setFrameAutosaveName("Panel")
        for window in [overlay!, panel!] {
            window.level = .floating
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        }
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        if !shown.isEmpty { askForPermission() }
        follow()
    }

    func windowWillClose(_ notification: Notification) { NSApp.terminate(nil) }

    @objc func toggle(_ box: NSButton) {
        let id = box.identifier!.rawValue
        if box.state == .on { shown.insert(id) } else { shown.remove(id) }
        UserDefaults.standard.set(shown.sorted(), forKey: "shown")
        if box.state == .on { askForPermission() }
        if !following { follow() }
    }

    // macOS shows its own prompt the first time, and adds the app to the list in System Settings.
    func askForPermission() {
        AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
    }

    func follow() {
        following = !shown.isEmpty // leaves Shotcut alone while everything is off
        guard following else {
            if let activity { ProcessInfo.processInfo.endActivity(activity) }
            activity = nil
            return place(nil, "Tick an app to see what it covers.")
        }
        // Without this, macOS slows the app down when its panel is out of sight.
        activity = activity ?? ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Following Shotcut's player")

        guard AXIsProcessTrusted() else {
            place(nil, "macOS has to let this app see where Shotcut's player is. Open System Settings > Privacy & Security > Accessibility and turn on ShotcutSafeZones.")
            return again()
        }
        guard let shotcut = NSRunningApplication.runningApplications(withBundleIdentifier: "com.Meltytech.Shotcut").first else {
            place(nil, "Open Shotcut to see the overlay.")
            return again()
        }
        let process = shotcut.processIdentifier
        let inFront = shotcut.isActive || NSApp.isActive && !shotcut.isHidden
        worker.async { [self] in
            let (picture, text) = player.find(process: process, inFront: inFront)
            DispatchQueue.main.async { [self] in
                if !shown.isEmpty { place(picture, text) }
                again()
            }
        }
    }

    func again() { DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [self] in follow() } }

    func place(_ picture: CGRect?, _ text: String) {
        if status.stringValue != text { status.stringValue = text }
        for (id, view) in pictures { view.isHidden = !shown.contains(id) }
        guard let picture else { return overlay.orderOut(nil) }
        // Windows are placed from the bottom left of the main screen.
        let frame = CGRect(x: picture.minX.rounded(), y: (NSScreen.screens[0].frame.height - picture.maxY).rounded(),
                           width: picture.width.rounded(), height: picture.height.rounded())
        if overlay.frame != frame { overlay.setFrame(frame, display: true) }
        if !overlay.isVisible { overlay.orderFrontRegardless() }
    }
}

let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
let menu = NSMenu(), item = NSMenuItem()
item.submenu = NSMenu()
item.submenu!.addItem(withTitle: "Quit ShotcutSafeZones", action: #selector(NSApplication.terminate), keyEquivalent: "q")
menu.addItem(item)
app.mainMenu = menu
app.setActivationPolicy(.regular)
app.run()
