import AppKit
import XCTest
@testable import EasyTODO

final class WindowHeaderInteractionTests: XCTestCase {
    @MainActor
    private final class DragWindow: NSWindow {
        var dragEvents: [NSEvent] = []

        override func performDrag(with event: NSEvent) {
            dragEvents.append(event)
        }
    }

    @MainActor
    func testSingleClickBeginsNativeWindowDragAndDoubleClickOnlyToggles() throws {
        _ = NSApplication.shared
        let window = DragWindow(contentRect: NSRect(x: 100, y: 100, width: 340, height: 74),
                                styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let view = WindowHeaderDragView(frame: NSRect(x: 0, y: 0, width: 340, height: 74))
        window.contentView = view
        var toggles = 0
        view.onDoubleClick = { toggles += 1 }
        for count in 1...2 {
            let event = try XCTUnwrap(NSEvent.mouseEvent(
                with: .leftMouseDown, location: NSPoint(x: 40, y: 40), modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, eventNumber: count, clickCount: count, pressure: 1
            ))
            view.mouseDown(with: event)
            XCTAssertEqual(window.dragEvents.count, 1)
            XCTAssertEqual(toggles, count - 1)
        }
        XCTAssertTrue(view.acceptsFirstMouse(for: nil))
    }

    @MainActor
    func testNativeMenusKeepSettingsNewTaskUndoDeleteAndEditingShortcuts() throws {
        _ = NSApplication.shared
        let delegate = AppDelegate()
        let menu = delegate.makeMainMenu()
        func command(_ title: String, in submenu: String) throws -> NSMenuItem {
            let group = try XCTUnwrap(menu.items.first { $0.title == submenu }?.submenu)
            return try XCTUnwrap(group.items.first { $0.title == title })
        }
        let settings = try command("Settings…", in: "EasyTODO")
        XCTAssertEqual(settings.keyEquivalent, ",")
        XCTAssertTrue(settings.target === delegate)
        XCTAssertEqual(settings.action, NSSelectorFromString("showSettings:"))
        let newTask = try command("New Task", in: "Task")
        XCTAssertEqual(newTask.keyEquivalent, "n")
        XCTAssertTrue(newTask.target === delegate)
        let undoDelete = try command("Undo Delete", in: "Task")
        XCTAssertEqual(undoDelete.keyEquivalentModifierMask, .control)
        XCTAssertTrue(undoDelete.target === delegate)
        for (title, key) in [("Copy", "c"), ("Paste", "v"), ("Undo", "z")] {
            let item = try command(title, in: "Edit")
            XCTAssertEqual(item.keyEquivalent, key)
            XCTAssertNil(item.target)
        }
        XCTAssertEqual(try command("Quit EasyTODO", in: "EasyTODO").keyEquivalent, "q")
    }
}
