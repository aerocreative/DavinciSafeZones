import AppKit
func value(_ e: AXUIElement, _ n: String) -> (Int32, CFTypeRef?) { var r: CFTypeRef?; let c = AXUIElementCopyAttributeValue(e, n as CFString, &r).rawValue; return (c, r) }
func look(_ label: String, _ pid: pid_t) {
    let app = AXUIElementCreateApplication(pid)
    let (code, list) = value(app, kAXWindowsAttribute)
    let windows = list as? [AXUIElement] ?? []
    print("\(label) pid \(pid): code \(code), \(windows.count) windows: \(windows.map { value($0, kAXTitleAttribute).1 as? String ?? "?" })")
    let cg = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
    for w in cg where w[kCGWindowOwnerPID as String] as? pid_t == pid { print("   cg \(w[kCGWindowName as String] ?? "-") layer \(w[kCGWindowLayer as String]!) onscreen \(w[kCGWindowIsOnscreen as String] ?? 0) \((w[kCGWindowBounds as String] as! [String: Any]).values.map { "\($0)" })") }
    fflush(stdout)
}
func rest(_ s: Double) { RunLoop.main.run(until: Date(timeIntervalSinceNow: s)) }
func launch(_ path: String, _ args: [String]) -> Process { let p = Process(); p.executableURL = URL(fileURLWithPath: path); p.arguments = args; p.standardError = FileHandle.nullDevice; p.standardOutput = FileHandle.nullDevice; try! p.run(); return p }
func pid(_ id: String) -> pid_t { NSRunningApplication.runningApplications(withBundleIdentifier: id).first?.processIdentifier ?? 0 }
let shotcut = CommandLine.arguments[1]
print("front \(NSWorkspace.shared.frontmostApplication?.localizedName ?? "none")")
look("Finder", pid("com.apple.finder"))
_ = launch("/usr/bin/open", ["-a", "TextEdit"]); rest(6); look("TextEdit opened", pid("com.apple.TextEdit"))
_ = launch("/usr/bin/open", ["-a", shotcut]); rest(22); look("Shotcut by open, untouched", pid("com.Meltytech.Shotcut")); rest(3); look("again", pid("com.Meltytech.Shotcut"))
let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.Meltytech.Shotcut").first
print("activate \(app?.activate(options: []) ?? false)"); rest(3); look("activated", pid("com.Meltytech.Shotcut"))
let on = AXUIElementCreateApplication(pid("com.Meltytech.Shotcut"))
print("enhanced \(AXUIElementSetAttributeValue(on, "AXEnhancedUserInterface" as CFString, kCFBooleanTrue).rawValue)"); rest(3); look("enhanced", pid("com.Meltytech.Shotcut"))
var hit: AXUIElement?
print("hit \(AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), 960, 400, &hit).rawValue)")
while let h = hit {
    print("   \(value(h, kAXRoleAttribute).1 as? String ?? "-") | \(value(h, kAXTitleAttribute).1 as? String ?? "-") | \(value(h, kAXIdentifierAttribute).1 as? String ?? "-") | \(value(h, "AXFrame").1.map { "\($0)" } ?? "-")")
    let up = value(h, kAXParentAttribute).1; hit = up == nil ? nil : (up as! AXUIElement)
}
app?.forceTerminate(); rest(3)
let direct = launch(shotcut + "/Contents/MacOS/Shotcut", []); rest(22); look("Shotcut run directly, untouched", direct.processIdentifier); direct.terminate()
let ours = launch("/Applications/ShotcutSafeZones.app/Contents/MacOS/ShotcutSafeZones", []); rest(5); look("our panel", ours.processIdentifier); ours.terminate()
