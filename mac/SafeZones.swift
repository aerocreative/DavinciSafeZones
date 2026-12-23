// ShotcutSafeZones and PremiereSafeZones for macOS: show what social apps put on top of a vertical
// video. The pictures float over the editor's player in their own window. They are never in the
// project, so they can't end up in an export.
//
// Shotcut hides its player from macOS Accessibility, so you show the app once where the picture
// is. It remembers that spot for each size of the editor's window and moves along with the window.
import AppKit

let apps = [("tiktok", "TikTok"), ("reels", "Instagram Reels"), ("shorts", "YouTube Shorts")]

let tool = Bundle.main.infoDictionary!["CFBundleName"] as! String
let editor = tool.replacingOccurrences(of: "SafeZones", with: "")

// Premiere's name has the year in it.
func isEditor(_ name: String?) -> Bool { name != nil && name!.contains(editor) && !name!.hasSuffix("SafeZones") }

// Every program's visible windows from front to back, measured from the top left of the main screen.
func windowsOnScreen() -> [(box: CGRect, editor: Bool)] {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    return list.filter { $0[kCGWindowLayer as String] as? Int == 0 && $0[kCGWindowAlpha as String] as? Double != 0 }
        .map { (CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary)!, isEditor($0[kCGWindowOwnerName as String] as? String)) }
}

// Shotcut saves the player's zoom as soon as it changes. 0 is Zoom Fit. Premiere doesn't tell.
func zoomed() -> Bool {
    if editor != "Shotcut" { return false }
    let settings = "com.meltytech.Shotcut" as CFString
    CFPreferencesAppSynchronize(settings)
    guard let zoom = CFPreferencesCopyAppValue("player.zoom" as CFString, settings) else { return false }
    return Double("\(zoom)") != 0
}

// Windows are placed from the bottom left of the main screen, but listed from the top left.
func flip(_ box: CGRect) -> CGRect {
    CGRect(x: box.minX, y: NSScreen.screens[0].frame.height - box.maxY, width: box.width, height: box.height)
}

final class Controller: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let status = NSTextField(wrappingLabelWithString: "")
    let lineUp = NSButton(title: "Line up with the picture", target: nil, action: nil)
    var shown = Set(UserDefaults.standard.stringArray(forKey: "shown") ?? [])
    // Where the picture is inside the editor's window, for each window size.
    var spots = UserDefaults.standard.dictionary(forKey: "spots") as? [String: [CGFloat]] ?? [:]
    var pictures: [String: NSImageView] = [:]
    var panel, overlay, framer: NSWindow!
    var timer: Timer?
    var activity: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        overlay = floating(tool + " overlay", .borderless)
        overlay.backgroundColor = .clear
        overlay.ignoresMouseEvents = true

        framer = floating("Cover the picture with this window", [.borderless, .resizable])
        framer.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.6)
        framer.isMovableByWindowBackground = true
        framer.minSize = CGSize(width: 40, height: 40)
        let hint = NSTextField(wrappingLabelWithString: "Drag this over the picture and pull its edges until it covers it. Then click Done in the panel.")
        hint.alignment = .center
        hint.isSelectable = false // or dragging the text wouldn't move the window
        hint.frame = framer.contentView!.bounds.insetBy(dx: 10, dy: 10)
        hint.autoresizingMask = [.width, .height]
        framer.contentView!.addSubview(hint)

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
        lineUp.target = self
        lineUp.action = #selector(frame)
        rows.addArrangedSubview(lineUp)
        status.widthAnchor.constraint(equalToConstant: 232).isActive = true
        status.heightAnchor.constraint(greaterThanOrEqualToConstant: 50).isActive = true
        rows.addArrangedSubview(status)

        panel = floating(tool, [.titled, .closable, .miniaturizable])
        panel.setContentSize(rows.fittingSize)
        panel.contentView = rows
        panel.delegate = self
        panel.center()
        panel.setFrameAutosaveName("Panel")
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        update()
    }

    func floating(_ title: String, _ style: NSWindow.StyleMask) -> NSWindow {
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 270, height: 480), styleMask: style, backing: .buffered, defer: false)
        window.title = title
        window.level = .floating
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        if !style.contains(.titled) {
            window.isOpaque = false
            window.hasShadow = false
        }
        return window
    }

    func windowWillClose(_ notification: Notification) { NSApp.terminate(nil) }

    @objc func toggle(_ box: NSButton) {
        let id = box.identifier!.rawValue
        if box.state == .on { shown.insert(id) } else { shown.remove(id) }
        UserDefaults.standard.set(shown.sorted(), forKey: "shown")
        update()
    }

    // The editor's main window is its biggest one.
    func mainWindow() -> CGRect? { windowsOnScreen().filter(\.editor).map(\.box).max { $0.width * $0.height < $1.width * $1.height } }

    func key(_ window: CGRect) -> String { "\(Int(window.width))x\(Int(window.height))" }

    @objc func frame() {
        guard let window = mainWindow() else { return update() }
        if framer.isVisible {
            let box = flip(framer.frame)
            spots[key(window)] = [box.minX - window.minX, box.minY - window.minY, box.width, box.height]
            UserDefaults.standard.set(spots, forKey: "spots")
            framer.orderOut(nil)
        } else {
            let start = spot(in: window) ?? CGRect(x: window.midX - 100, y: window.minY + 80, width: 200, height: 356)
            framer.setFrame(flip(start), display: true)
            framer.orderFrontRegardless()
        }
        update()
    }

    func spot(in window: CGRect) -> CGRect? {
        guard let spot = spots[key(window)], spot.count == 4 else { return nil }
        return CGRect(x: window.minX + spot[0], y: window.minY + spot[1], width: spot[2], height: spot[3])
    }

    func update() {
        lineUp.title = framer.isVisible ? "Done" : "Line up with the picture"
        let follow = framer.isVisible || !shown.isEmpty
        if follow && timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [self] _ in place() }
            // Without this, macOS slows the app down when its panel is out of sight.
            activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Following the editor's window")
        } else if !follow, let activity {
            timer?.invalidate()
            timer = nil
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }
        place()
    }

    func place() {
        let (picture, text) = find()
        if status.stringValue != text { status.stringValue = text }
        for (id, view) in pictures { view.isHidden = !shown.contains(id) }
        guard let picture else { return overlay.orderOut(nil) }
        let box = flip(picture)
        let frame = CGRect(x: box.minX.rounded(), y: box.minY.rounded(), width: box.width.rounded(), height: box.height.rounded())
        if overlay.frame != frame { overlay.setFrame(frame, display: true) }
        if !overlay.isVisible { overlay.orderFrontRegardless() }
    }

    // Returns where the 9:16 picture is, or nil when the overlay should hide.
    func find() -> (CGRect?, String) {
        if framer.isVisible { return (nil, "Cover the whole picture but leave out the black bars.") }
        if shown.isEmpty { return (nil, "Tick an app to see what it covers.") }
        guard let window = mainWindow() else { return (nil, "Open \(editor) to see the overlay.") }
        guard let area = spot(in: window) else {
            return (nil, spots.isEmpty ? "Click the button to show where the picture is." : "\(editor)'s window has a new size. Line up with the picture again.")
        }
        if zoomed() { return (nil, "Set Shotcut's player to Zoom Fit to see the overlay.") }

        // In a wider project, use the 9:16 crop in the middle.
        let width = min(area.width, area.height * 9 / 16), height = width * 16 / 9
        let picture = CGRect(x: area.midX - width / 2, y: area.midY - height / 2, width: width, height: height)
        let text = "This won't show in your export. If it's off the picture, line it up again."

        // Hide when another window covers the picture, such as a dialog of the editor or another program.
        let covered = windowsOnScreen().prefix { !($0.editor && $0.box == window) }.contains { $0.box.intersects(picture) }
        return (covered ? nil : picture, text)
    }
}

let app = NSApplication.shared
let controller = Controller()
app.delegate = controller
let menu = NSMenu(), item = NSMenuItem()
item.submenu = NSMenu()
item.submenu!.addItem(withTitle: "Quit " + tool, action: #selector(NSApplication.terminate), keyEquivalent: "q")
menu.addItem(item)
app.mainMenu = menu
app.setActivationPolicy(.regular)
app.run()
