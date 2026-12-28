import AppKit
import SwiftUI

@MainActor
final class SettingsWindowManager {
    static let shared = SettingsWindowManager(navigation: SettingsNavigation())

    private let navigation: SettingsNavigation
    private var window: NSWindow?
    private weak var hostedContent: NSView?
    private var defaultsObserver: NSObjectProtocol?

    init(navigation: SettingsNavigation) {
        self.navigation = navigation
    }

    func showSettings() {
        MenuBarManager.shared.closePopover()
        if window == nil {
            let window = TaskWindow(
                contentRect: NSRect(x: 0, y: 0, width: SettingsView.contentWidth, height: 410),
                styleMask: [.borderless, .closable], backing: .buffered, defer: false
            )
            window.isReleasedWhenClosed = false
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = true
            window.isMovableByWindowBackground = true
            window.title = navigation.selection.rawValue
            window.identifier = NSUserInterfaceItemIdentifier("easy-todo-settings")
            window.level = .floating
            let settings = SettingsView(navigation: navigation, onPaneChange: { [weak self] pane in
                self?.window?.title = pane.rawValue
                DispatchQueue.main.async { self?.fitContent() }
            }, onClose: { [weak window] in window?.close() })
            let content = NSHostingView(rootView: ThemedContent(content: settings))
            window.contentView = GlassSurface(content: content)
            hostedContent = content
            self.window = window
            fitContent()
            window.center()
            defaultsObserver = NotificationCenter.default.addObserver(
                forName: UserDefaults.didChangeNotification, object: nil, queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.updateAppearance()
                    self?.fitContent()
                }
            }
        }
        updateAppearance()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func fitContent() {
        guard let window, let view = hostedContent else { return }
        view.layoutSubtreeIfNeeded()
        let size = view.fittingSize
        guard size.width > 0, size.height > 0, abs(size.height - window.frame.height) > 0.5 else { return }
        let top = window.frame.maxY
        window.setContentSize(size)
        window.setFrameOrigin(NSPoint(x: window.frame.minX, y: top - window.frame.height))
    }

    private func updateAppearance() {
        guard let window else { return }
        let defaults = UserDefaults.standard
        let theme = defaults.string(forKey: EasyTODOSettings.theme)
        let appearance: NSAppearance.Name = theme == ThemeOption.dark.rawValue ? .darkAqua : .aqua
        if window.appearance?.name != appearance { window.appearance = NSAppearance(named: appearance) }
        let density = defaults.object(forKey: EasyTODOSettings.transparency) as? Double ?? 0.8
        (window.contentView as? GlassSurface)?.update(density: density)
    }

    deinit {
        if let defaultsObserver { NotificationCenter.default.removeObserver(defaultsObserver) }
    }
}
