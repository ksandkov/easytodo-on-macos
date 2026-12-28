import AppKit
import SwiftData
import SwiftUI

@main
@MainActor
struct EasyTODOApp {
    static func main() {
        // AppKit owns the application lifecycle and both windows. A placeholder
        // SwiftUI Settings scene can open an empty window on newer macOS releases.
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.mainMenu = delegate.makeMainMenu()
        EasyTODOSettings.registerDefaults()
        do {
            let modelContainer = try PersistenceController.modelContainer()
            MenuBarManager.shared.configure(modelContainer: modelContainer)
            QuickAddPanelManager.shared.configure(modelContainer: modelContainer)
            WindowManager.shared.configure(modelContainer: modelContainer)
        } catch {
            fatalError("Unable to create SwiftData container: \(error)")
        }
        withExtendedLifetime(delegate) {
            application.run()
        }
    }
}

struct ThemedContent<Content: View>: View {
    var content: Content
    @AppStorage(EasyTODOSettings.theme) private var theme = ThemeOption.light.rawValue

    var body: some View {
        content.preferredColorScheme(
            ThemeOption(rawValue: theme) == .dark ? .dark : .light
        )
    }
}
