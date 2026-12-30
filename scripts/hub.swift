// Presses buttons in the window of Device Hub: hub dump | hub press <text in the button's description, help or identifier> | hub click x y
import AppKit
import ApplicationServices

let arguments = CommandLine.arguments
guard let hub = NSWorkspace.shared.runningApplications.first(where: { $0.executableURL?.lastPathComponent == "DeviceHub" }) else { print("Device Hub is not running"); exit(2) }
hub.activate()
print("trusted \(AXIsProcessTrusted())")

func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var result: CFTypeRef?
    return AXUIElementCopyAttributeValue(element, name as CFString, &result) == .success ? result : nil
}
func frame(_ element: AXUIElement) -> CGRect {
    var point = CGPoint.zero, size = CGSize.zero
    if let p = value(element, kAXPositionAttribute) { AXValueGetValue(p as! AXValue, .cgPoint, &point) }
    if let s = value(element, kAXSizeAttribute) { AXValueGetValue(s as! AXValue, .cgSize, &size) }
    return CGRect(origin: point, size: size)
}
func words(_ element: AXUIElement) -> String {
    [kAXRoleAttribute, kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute, "AXIdentifier"].map { value(element, $0) as? String ?? "" }.joined(separator: " | ")
}
func walk(_ element: AXUIElement, _ depth: Int, _ visit: (AXUIElement, Int) -> Bool) -> Bool {
    if visit(element, depth) { return true }
    guard depth < 14 else { return false }
    for child in value(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] where walk(child, depth + 1, visit) { return true }
    return false
}
func click(_ point: CGPoint) {
    for type in [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] {
        CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
        usleep(120_000)
    }
}

let root = AXUIElementCreateApplication(hub.processIdentifier)
usleep(400_000)
switch arguments.dropFirst().first {
case "dump": _ = walk(root, 0) { element, depth in print(String(repeating: " ", count: depth) + words(element), frame(element)); return false }
case "press":
    let wanted = arguments[2].lowercased()
    let found = walk(root, 0) { element, _ in
        let text = words(element).lowercased()
        guard text.hasPrefix("axbutton") || text.hasPrefix("axradiobutton") || text.hasPrefix("axcheckbox") || text.hasPrefix("axmenuitem"), text.contains(wanted) else { return false }
        print("press", words(element), frame(element), AXUIElementPerformAction(element, kAXPressAction as CFString).rawValue)
        return true
    }
    exit(found ? 0 : 1)
case "click": click(CGPoint(x: Double(arguments[2])!, y: Double(arguments[3])!)); print("click", arguments[2], arguments[3])
default: exit(64)
}
