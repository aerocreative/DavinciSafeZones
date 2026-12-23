// Checks ShotcutSafeZones against the real Shotcut on GitHub's Mac. It takes over the screen.
// Usage: test <Shotcut.app> <ShotcutSafeZones.app> <folder for screenshots>
import AppKit

let shotcutApp = CommandLine.arguments[1], ourApp = CommandLine.arguments[2], folder = CommandLine.arguments[3]
var started: [String: Process] = [:]

func fail(_ reason: String) -> Never {
    print("FAILED: \(reason)")
    for name in started.keys {
        var names: CFArray?, list: CFTypeRef?
        let one = AXUIElementCopyAttributeNames(root(name), &names).rawValue, two = AXUIElementCopyAttributeValue(root(name), kAXWindowsAttribute as CFString, &list).rawValue
        print("\(name): running \(started[name]!.isRunning), names \(one) \(names as? [String] ?? []), windows \(two)")
        for part in [kAXWindowsAttribute, kAXChildrenAttribute, kAXMainWindowAttribute, kAXFocusedWindowAttribute, "AXChildrenInNavigationOrder"] {
            let found = value(root(name), part)
            let list = found as? [AXUIElement] ?? (found == nil ? [] : [found as! AXUIElement])
            print("  \(part): " + list.map { text($0, kAXRoleAttribute) + " " + text($0, kAXTitleAttribute) }.joined(separator: ", "))
        }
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
func root(_ name: String) -> AXUIElement { AXUIElementCreateApplication(started[name]!.processIdentifier) }
func all(_ element: AXUIElement, _ depth: Int = 0) -> [AXUIElement] {
    [element] + (depth > 14 ? [] : (value(element, kAXChildrenAttribute) as? [AXUIElement] ?? []).flatMap { all($0, depth + 1) })
}
func windows(_ name: String) -> [AXUIElement] {
    let app = root(name), main = value(app, kAXMainWindowAttribute)
    return (value(app, kAXWindowsAttribute) as? [AXUIElement] ?? []) + (main == nil ? [] : [main as! AXUIElement])
}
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
func overlay() -> CGRect? {
    let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as! [[String: Any]]
    let ours = list.first { $0[kCGWindowOwnerPID as String] as? pid_t == started["ours"]!.processIdentifier
        && $0[kCGWindowName as String] as? String == "ShotcutSafeZones overlay" }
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
func front(_ name: String) { NSRunningApplication(processIdentifier: started[name]!.processIdentifier)!.activate(options: .activateIgnoringOtherApps) }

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

    run("shotcut", shotcutApp, [project])
    let window = wait("Shotcut to open \(size)") { windows("shotcut").first { text($0, kAXTitleAttribute).contains(size) } }
    print("title: \(text(window, kAXTitleAttribute))")
    let video = all(window).filter { text($0, kAXIdentifierAttribute).contains("VideoWidget") }
    video.forEach { print("player: \(text($0, kAXIdentifierAttribute)) \(text($0, kAXRoleAttribute))") }
    wait("the picture", magenta)
    pause(3)

    run("ours", ourApp)
    wait("the panel") { windows("ours").first }
    if overlay() != nil { fail("the overlay is on before anything is ticked") }
    let picture = magenta()!
    ["TikTok", "Instagram Reels", "YouTube Shorts"].forEach(press)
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
    var origin = CGPoint(x: 40, y: 60), new = CGSize(width: 1000, height: 700)
    AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &origin)!)
    AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &new)!)
    pause(3)
    let moved = magenta()!
    press("TikTok")
    wait("the overlay", shown)
    checkPosition("\(size), after a resize", moved)

    guard let zoom = all(window).first(where: { text($0, kAXHelpAttribute) == "Toggle zoom" || text($0, kAXDescriptionAttribute) == "Toggle zoom" }) else {
        all(window).filter { text($0, kAXIdentifierAttribute).contains("Player") }.forEach {
            print("  \(text($0, kAXRoleAttribute)) \(text($0, kAXTitleAttribute)) | \(text($0, kAXHelpAttribute)) | \(text($0, kAXDescriptionAttribute)) | \(text($0, kAXIdentifierAttribute))")
        }
        fail("there is no zoom button")
    }
    AXUIElementPerformAction(zoom, kAXPressAction as CFString)
    wait("the overlay to hide when zoomed", hidden)
    AXUIElementPerformAction(zoom, kAXPressAction as CFString)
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
    wait("the overlay to hide behind another program", hidden)
    started["other"]!.terminate()

    if try! Data(contentsOf: URL(fileURLWithPath: project)) != before { fail("the project file changed") }
    kill(started["shotcut"]!.processIdentifier, SIGKILL)
    wait("the panel to notice Shotcut closed") { says("Open Shotcut to see the overlay.") ? true : nil }
    started["ours"]!.terminate()
    pause(2)
    print("\(size): passed")
}
