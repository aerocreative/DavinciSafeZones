// Checks ShotcutSafeZones against the real Shotcut on GitHub's Mac. It takes over the screen.
// Usage: test <Shotcut.app> <ShotcutSafeZones.app> <folder for screenshots>
import AppKit

let shotcutApp = CommandLine.arguments[1], ourApp = CommandLine.arguments[2], folder = CommandLine.arguments[3]
var started: [String: Process] = [:]

func fail(_ reason: String) -> Never {
    print("FAILED: \(reason)")
    for name in started.keys {
        print("\(name):")
        for window in windows(name) {
            print("  window \(text(window, kAXTitleAttribute)) \(text(window, kAXSubroleAttribute))")
            for element in all(window).prefix(120) {
                print("    \(text(element, kAXRoleAttribute)) | \(text(element, kAXTitleAttribute)) | \(text(element, kAXHelpAttribute)) | \(text(element, kAXDescriptionAttribute)) | \(text(element, kAXIdentifierAttribute))")
            }
        }
    }
    shoot("failed")
    started.values.forEach { $0.terminate() }
    exit(1)
}
func pause(_ seconds: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds)) }
@discardableResult func wait<T>(_ what: String, _ check: () -> T?) -> T {
    for _ in 0..<80 { if let found = check() { return found }; pause(0.5) }
    fail("gave up waiting for \(what)")
}
func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var result: CFTypeRef?
    return AXUIElementCopyAttributeValue(element, name as CFString, &result) == .success ? result : nil
}
// Shotcut runs twice: a hidden process watches over the one with the window.
func process(_ name: String) -> pid_t {
    if name != "shotcut" { return started[name]!.processIdentifier }
    return NSRunningApplication.runningApplications(withBundleIdentifier: "com.Meltytech.Shotcut")
        .first { $0.activationPolicy == .regular }?.processIdentifier ?? started[name]!.processIdentifier
}
func root(_ name: String) -> AXUIElement { AXUIElementCreateApplication(process(name)) }
func all(_ element: AXUIElement, _ depth: Int = 0) -> [AXUIElement] {
    [element] + (depth > 14 ? [] : (value(element, kAXChildrenAttribute) as? [AXUIElement] ?? []).flatMap { all($0, depth + 1) })
}
func windows(_ name: String) -> [AXUIElement] { value(root(name), kAXWindowsAttribute) as? [AXUIElement] ?? [] }
func text(_ element: AXUIElement, _ name: String) -> String { value(element, name) as? String ?? "" }
func run(_ name: String, _ app: String, _ arguments: [String] = []) {
    let process = Process()
    let binary = Bundle(path: app)!.executableURL!
    process.executableURL = binary
    process.arguments = arguments
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    try! process.run()
    started[name] = process
}
func press(_ title: String) {
    let box = wait("the \(title) box") { windows("ours").flatMap { all($0) }.first { text($0, kAXTitleAttribute) == title } }
    AXUIElementPerformAction(box, kAXPressAction as CFString)
}
func says(_ words: String) -> Bool { windows("ours").flatMap { all($0) }.contains { text($0, kAXValueAttribute).contains(words) } }
func overlay() -> CGRect? { ours("ShotcutSafeZones overlay") }
func ours(_ title: String) -> CGRect? {
    let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as! [[String: Any]]
    let ours = list.first { $0[kCGWindowOwnerPID as String] as? pid_t == started["ours"]!.processIdentifier
        && $0[kCGWindowName as String] as? String == title }
    return ours.map { CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary)! }
}
func shown() -> Bool? { overlay() == nil ? nil : true }
func hidden() -> Bool? { overlay() == nil ? true : nil }
@discardableResult func shoot(_ name: String) -> NSBitmapImageRep {
    let file = "\(folder)/\(name).png", capture = Process()
    capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    capture.arguments = ["-x", "-m", file]
    try! capture.run()
    capture.waitUntilExit()
    return NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: file)))!
}
// Where the test project's magenta picture is on the screen, in points.
func magenta() -> CGRect? {
    let shot = shoot("look"), bytes = shot.bitmapData!, step = shot.bitsPerPixel / 8, first = shot.bitmapFormat.contains(.alphaFirst) ? 1 : 0
    var left = Int.max, top = Int.max, right = 0, bottom = 0
    for y in 0..<shot.pixelsHigh {
        for x in 0..<shot.pixelsWide {
            let c = bytes + y * shot.bytesPerRow + x * step + first
            if c[0] < 210 || c[1] > 100 || c[2] < 210 { continue }
            left = min(left, x); top = min(top, y); right = max(right, x + 1); bottom = max(bottom, y + 1)
        }
    }
    let scale = CGFloat(shot.pixelsWide) / NSScreen.screens[0].frame.width
    return right == 0 ? nil : CGRect(x: CGFloat(left) / scale, y: CGFloat(top) / scale, width: CGFloat(right - left) / scale, height: CGFloat(bottom - top) / scale)
}
// The overlay has to sit on the picture. A wide project gets the 9:16 crop in the middle.
func checkPosition(_ when: String, _ picture: CGRect) {
    pause(1)
    let width = min(picture.width, picture.height * 9 / 16)
    let wanted = CGRect(x: picture.midX - width / 2, y: picture.minY, width: width, height: picture.height)
    guard let box = overlay() else { fail("\(when), there is no overlay") }
    print("\(when): picture \(picture), overlay \(box)")
    let off = [box.minX - wanted.minX, box.maxX - wanted.maxX, box.minY - wanted.minY, box.maxY - wanted.maxY].map(abs).max()!
    if off > 2 { fail("\(when), the overlay is \(off) points off") }
}
func drag(from: CGPoint, to: CGPoint) {
    func mouse(_ type: CGEventType, _ point: CGPoint) {
        CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)!.post(tap: .cghidEventTap)
        pause(0.05)
    }
    mouse(.mouseMoved, from)
    pause(0.3)
    mouse(.leftMouseDown, from)
    for i in 1...10 {
        let part = CGFloat(i) / 10
        mouse(.leftMouseDragged, CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part))
    }
    pause(0.2)
    mouse(.leftMouseUp, to)
    pause(0.5)
}
// Lines the overlay up with the mouse, the way a person does.
func lineUp(_ picture: CGRect) {
    press("Line up with the picture")
    let start = wait("the line-up window") { ours("Cover the picture with this window") }
    drag(from: CGPoint(x: start.midX, y: start.midY), to: CGPoint(x: start.midX + picture.minX - start.minX, y: start.midY + picture.minY - start.minY))
    let moved = ours("Cover the picture with this window")!, corner = CGPoint(x: moved.maxX - 2, y: moved.maxY - 2)
    drag(from: corner, to: CGPoint(x: corner.x + picture.maxX - moved.maxX, y: corner.y + picture.maxY - moved.maxY))
    print("picture \(picture), line-up window \(start), then \(moved), then \(ours("Cover the picture with this window")!)")
    shoot("lineup")
    press("Done")
}
// Opens the player's zoom menu and picks from it. The first item is Zoom Fit.
func pickZoom(_ button: AXUIElement, _ item: Int) {
    var corner = CGPoint(), size = CGSize()
    AXValueGetValue(value(button, kAXPositionAttribute) as! AXValue, .cgPoint, &corner)
    AXValueGetValue(value(button, kAXSizeAttribute) as! AXValue, .cgSize, &size)
    front("shotcut")
    pause(1)
    let arrow = CGPoint(x: corner.x + size.width - 5, y: corner.y + size.height / 2)
    drag(from: arrow, to: arrow)
    pause(1)
    shoot("zoom")
    for key in Array(repeating: CGKeyCode(125), count: item) + [36] { // down, then return
        for down in [true, false] { CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down)!.post(tap: .cghidEventTap); pause(0.1) }
    }
}
func front(_ name: String) { NSRunningApplication(processIdentifier: process(name))!.activate(options: .activateIgnoringOtherApps) }

setvbuf(stdout, nil, _IOLBF, 0)
print("allowed to use accessibility: \(AXIsProcessTrusted())")
for size in ["1080x1920", "1920x1080"] {
    let sides = size.split(separator: "x")
    let project = "\(folder)/\(size).mlt"
    try! """
    <?xml version="1.0" encoding="utf-8"?>
    <mlt LC_NUMERIC="C" version="7.33.0" producer="color">
      <profile description="test" width="\(sides[0])" height="\(sides[1])" progressive="1" sample_aspect_num="1" sample_aspect_den="1" display_aspect_num="\(sides[0])" display_aspect_den="\(sides[1])" frame_rate_num="30" frame_rate_den="1" colorspace="709"/>
      <producer id="color" in="0" out="299"><property name="length">300</property><property name="resource">#ffff00ff</property><property name="mlt_service">color</property></producer>
    </mlt>
    """.write(toFile: project, atomically: true, encoding: .utf8)
    let before = try! Data(contentsOf: URL(fileURLWithPath: project))
    UserDefaults(suiteName: "com.aerocreative.ShotcutSafeZones")!.removeObject(forKey: "shown")
    UserDefaults(suiteName: "com.aerocreative.ShotcutSafeZones")!.removeObject(forKey: "spots")

    run("shotcut", shotcutApp, [project])
    let window = wait("Shotcut to open \(size)") { windows("shotcut").first { text($0, kAXTitleAttribute).contains(size) } }
    print("title: \(text(window, kAXTitleAttribute))")
    wait("the picture", magenta)
    pause(3)
    let picture = magenta()!

    run("ours", ourApp)
    let panel = wait("the panel") { windows("ours").first }
    var corner = CGPoint(x: 1500, y: 760) // off the player
    AXUIElementSetAttributeValue(panel, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &corner)!)
    if overlay() != nil { fail("the overlay is on before anything is ticked") }
    ["TikTok", "Instagram Reels", "YouTube Shorts"].forEach(press)
    wait("the panel to ask for a line-up") { says("Click the button to show where the picture is.") ? true : nil }
    lineUp(picture)
    wait("the overlay", shown)
    checkPosition("\(size), first shown", picture)
    if !says("This won't show in your export.") { fail("the panel says something else") }
    press("Instagram Reels"); press("YouTube Shorts")
    pause(1)
    shoot(size)
    press("TikTok")
    wait("the overlay to turn off", hidden)
    front("shotcut")

    // Move and resize Shotcut. The magenta is only measured while the overlay is off.
    var origin = CGPoint(x: 40, y: 60), old = CGSize(), new = CGSize(width: 1000, height: 700)
    AXValueGetValue(value(window, kAXSizeAttribute) as! AXValue, .cgSize, &old)
    AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &origin)!)
    pause(3)
    let moved = magenta()!
    press("TikTok")
    wait("the overlay", shown)
    checkPosition("\(size), after a move", moved)
    let spot = overlay()
    press("TikTok")
    AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &new)!)
    pause(3)
    let resized = magenta()!
    press("TikTok")
    wait("the panel to ask for a new line-up") { says("Shotcut's window has a new size.") ? true : nil }
    if overlay() != nil { fail("the overlay is in the wrong place after a resize") }
    lineUp(resized)
    wait("the overlay", shown)
    checkPosition("\(size), after a resize", resized)
    AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &old)!)
    pause(3)
    // Shotcut can lay out its panels a little differently this time, so only the memory is checked.
    if overlay() != spot { fail("the overlay forgot its old spot: \(spot as Any), now \(overlay() as Any)") }

    guard let zoom = all(window).first(where: { text($0, kAXHelpAttribute) == "Toggle zoom" || text($0, kAXDescriptionAttribute) == "Toggle zoom" }) else {
        all(window).filter { text($0, kAXIdentifierAttribute).contains("Player") }.forEach {
            print("  \(text($0, kAXRoleAttribute)) \(text($0, kAXTitleAttribute)) | \(text($0, kAXHelpAttribute)) | \(text($0, kAXDescriptionAttribute)) | \(text($0, kAXIdentifierAttribute))")
        }
        fail("there is no zoom button")
    }
    pickZoom(zoom, 3)
    wait("the overlay to hide when zoomed", hidden)
    pickZoom(zoom, 1)
    wait("the overlay to come back at Zoom Fit", shown)

    NSRunningApplication(processIdentifier: started["ours"]!.processIdentifier)!.terminate()
    started["ours"]!.waitUntilExit()
    if started["ours"]!.terminationStatus != 0 { fail("the app did not close cleanly") }
    run("ours", ourApp)
    wait("the overlay to remember TikTok", shown)

    AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanTrue)
    wait("the overlay to hide with Shotcut", hidden)
    AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
    wait("the overlay to come back with Shotcut", shown)
    run("other", "/System/Applications/TextEdit.app")
    pause(2)
    front("other")
    pause(2)
    let other = wait("TextEdit") { windows("other").first }
    var over = spot!.origin, beside = CGPoint(x: spot!.maxX + 20, y: spot!.minY)
    AXUIElementSetAttributeValue(other, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &over)!)
    wait("the overlay to hide behind another program", hidden)
    AXUIElementSetAttributeValue(other, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &beside)!)
    wait("the overlay to come back next to another program", shown)
    started["other"]!.terminate()

    if try! Data(contentsOf: URL(fileURLWithPath: project)) != before { fail("the project file changed") }
    NSRunningApplication(processIdentifier: process("shotcut"))!.terminate()
    wait("the panel to notice Shotcut closed") { says("Open Shotcut to see the overlay.") ? true : nil }
    started["ours"]!.terminate()
    pause(2)
    print("\(size): passed")
}
