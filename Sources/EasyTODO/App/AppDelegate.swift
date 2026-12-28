import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func makeMainMenu() -> NSMenu {
        let menu = NSMenu()
        let application = NSMenu(title: "EasyTODO")
        application.addItem(withTitle: "About EasyTODO", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        application.addItem(.separator())
        let settings = application.addItem(withTitle: "Settings…", action: #selector(showSettings(_:)), keyEquivalent: ",")
        settings.target = self
        application.addItem(.separator())
        application.addItem(withTitle: "Hide EasyTODO", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = application.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        application.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        application.addItem(.separator())
        application.addItem(withTitle: "Quit EasyTODO", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let edit = NSMenu(title: "Edit")
        for (title, selector, key) in [("Undo", "undo:", "z"), ("Redo", "redo:", "Z"),
                                       ("Cut", "cut:", "x"), ("Copy", "copy:", "c"),
                                       ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a")] {
            edit.addItem(withTitle: title, action: NSSelectorFromString(selector), keyEquivalent: key)
        }

        let task = NSMenu(title: "Task")
        let newTask = task.addItem(withTitle: "New Task", action: #selector(newTask(_:)), keyEquivalent: "n")
        newTask.target = self
        let undoDelete = task.addItem(withTitle: "Undo Delete", action: #selector(undoDelete(_:)), keyEquivalent: "z")
        undoDelete.target = self
        undoDelete.keyEquivalentModifierMask = .control

        let window = NSMenu(title: "Window")
        window.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        window.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        window.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        for submenu in [application, edit, task, window] {
            let item = NSMenuItem(title: submenu.title, action: nil, keyEquivalent: "")
            item.submenu = submenu
            menu.addItem(item)
        }
        return menu
    }

    @objc func showSettings(_ sender: Any?) {
        SettingsWindowManager.shared.showSettings()
    }

    @objc func newTask(_ sender: Any?) {
        WindowManager.shared.showMainWindow()
        NotificationCenter.default.post(name: .easyTODOFocusNewTask, object: nil)
    }

    @objc func undoDelete(_ sender: Any?) {
        NotificationCenter.default.post(name: .easyTODOUndoDeleteTask, object: nil)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        EasyTODOSettings.registerDefaults()
        MenuBarManager.shared.applicationDidFinishLaunching()
        AppLogo.applyApplicationIcon()
        GlobalShortcutManager.shared.registerQuickAddShortcut()
        WindowManager.shared.applyActivationPolicy()
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        GlobalShortcutManager.shared.unregisterQuickAddShortcut()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        WindowManager.shared.showMainWindow()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
