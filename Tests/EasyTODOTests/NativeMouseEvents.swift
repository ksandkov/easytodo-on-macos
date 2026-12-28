import AppKit
import XCTest

/// AppKit hit testing takes a point in the view's superview, not in the (flipped) hosting view.
@MainActor
func clickNativeView(in window: NSWindow, at point: NSPoint, clickCount: Int = 1) throws {
    let content = try XCTUnwrap(window.contentView)
    let parentPoint = content.superview?.convert(point, from: nil) ?? point
    let target = try XCTUnwrap(content.hitTest(parentPoint))
    var ancestor: NSView? = target
    while let current = ancestor {
        if let button = current as? NSButton {
            button.performClick(nil)
            return
        }
        ancestor = current.superview
    }
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        let event = try XCTUnwrap(NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
            context: nil, eventNumber: 1, clickCount: clickCount, pressure: type == .leftMouseDown ? 1 : 0
        ))
        if clickCount == 2 {
            if type == .leftMouseDown { target.mouseDown(with: event) } else { target.mouseUp(with: event) }
        } else {
            window.sendEvent(event)
        }
    }
}
