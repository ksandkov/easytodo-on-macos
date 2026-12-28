import SwiftUI

@MainActor
final class SettingsNavigation: ObservableObject {
    enum Pane: String, CaseIterable {
        case general = "General"
        case categories = "Categories"

        var symbol: String { self == .general ? "gearshape" : "tag" }
    }

    @Published var selection: Pane = .general
}

struct SettingsGlassSelector: View {
    @ObservedObject var navigation: SettingsNavigation
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Group {
            if #available(macOS 26.0, *), !reduceTransparency {
                glassSelector
            } else {
                Picker("Settings section", selection: $navigation.selection) {
                    ForEach(SettingsNavigation.Pane.allCases, id: \.self) { pane in
                        Text(pane.rawValue).tag(pane)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
        }
        .fixedSize()
    }

    @available(macOS 26.0, *)
    private var glassSelector: some View {
        HStack(spacing: 0) {
            ForEach(SettingsNavigation.Pane.allCases, id: \.self) { pane in
                let selected = navigation.selection == pane
                Button {
                    navigation.selection = pane
                } label: {
                    Label(pane.rawValue, systemImage: pane.symbol)
                        .font(.system(size: 12, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Color.accentColor : Color.primary)
                        .padding(.horizontal, 10)
                        .frame(height: 25)
                        .background(selected ? Color.accentColor.opacity(0.13) : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(3)
        .glassEffect(.regular.interactive(), in: .capsule)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Settings section")
    }
}

@MainActor
struct SettingsView: View {
    static let contentWidth: CGFloat = 448
    @ObservedObject var navigation = SettingsNavigation()
    var onPaneChange: (SettingsNavigation.Pane) -> Void = { _ in }
    var onClose: () -> Void = {}

    @AppStorage(EasyTODOSettings.launchAtLogin) private var launchAtLogin = false
    @AppStorage(EasyTODOSettings.alwaysOnTop) private var alwaysOnTop = true
    @AppStorage(EasyTODOSettings.showMenuBar) private var showMenuBar = true
    @AppStorage(EasyTODOSettings.hiddenDockIcon) private var hiddenDockIcon = false
    @AppStorage(EasyTODOSettings.transparency) private var transparency = 0.80
    @AppStorage(EasyTODOSettings.theme) private var theme = ThemeOption.light.rawValue

    @State private var loginItemMessage: String?

    nonisolated static func hideMenuBarBinding(for visibility: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { !visibility.wrappedValue }, set: { visibility.wrappedValue = !$0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Settings")
                    .font(.system(size: 24, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay { WindowHeaderInteraction(onDoubleClick: {}).accessibilityHidden(true) }
                    .accessibilityAddTraits(.isHeader)
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.red)
                        .frame(width: 24, height: 28)
                        .contentShape(Rectangle())
                }
                .modifier(GlassControlStyle(circular: true))
                .keyboardShortcut("w", modifiers: .command)
                .accessibilityLabel("Close settings")
                .help("Close settings")
            }
            Divider()
            SettingsGlassSelector(navigation: navigation)
            switch navigation.selection {
            case .general: generalSettings
            case .categories: CategorySettingsView().labelsHidden()
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 18)
        .frame(width: Self.contentWidth, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: navigation.selection) { _, pane in onPaneChange(pane) }
        .onChange(of: launchAtLogin) { _, newValue in
            loginItemMessage = LoginItemManager.setEnabled(newValue)
        }
        .onChange(of: alwaysOnTop) { _, _ in WindowManager.shared.applyWindowSettings() }
        .onChange(of: transparency) { _, _ in WindowManager.shared.applyWindowSettings() }
        .onChange(of: showMenuBar) { _, _ in WindowManager.shared.applyActivationPolicy() }
        .onChange(of: hiddenDockIcon) { _, _ in WindowManager.shared.applyActivationPolicy() }
    }

    private var generalSettings: some View {
        VStack(alignment: .leading, spacing: 16) {
            settingGroup("Appearance") {
                HStack {
                    Text("Theme")
                    Spacer()
                    HStack(spacing: 8) {
                        ForEach(ThemeOption.allCases) { option in
                            themeButton(option)
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Theme")
                }
                HStack {
                    Text("Background").accessibilityHidden(true)
                    Spacer()
                    Picker("Background", selection: $transparency) {
                        Text("Dense").tag(1.0)
                        Text("Balanced").tag(0.80)
                        Text("Clear").tag(0.50)
                    }
                    .labelsHidden()
                    .frame(width: 100)
                }
            }

            settingGroup("Behavior") {
                toggle("Launch at Login", isOn: $launchAtLogin)
                toggle("Always on Top", isOn: $alwaysOnTop)
                toggle("Hide Menu Bar Icon", isOn: Self.hideMenuBarBinding(for: $showMenuBar))
                toggle("Hide Dock Icon", isOn: $hiddenDockIcon)
                HStack {
                    Text("Quick Add")
                    Spacer()
                    Text(GlobalShortcutManager.quickAddShortcutDescription)
                        .monospaced()
                }
                .foregroundStyle(.secondary)
            }

            if hiddenDockIcon && !showMenuBar {
                Text("Both icons are hidden. Open Settings from the window gear, or reopen EasyTODO to restore the window.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let loginItemMessage {
                Text(loginItemMessage).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func settingGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 9, content: content)
        }
    }

    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title).frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .controlSize(.small)
    }

    private func themeButton(_ option: ThemeOption) -> some View {
        let selected = theme == option.rawValue
        return Button {
            theme = option.rawValue
        } label: {
            VStack(spacing: 3) {
                ThemePreview(isDark: option == .dark)
                    .overlay {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.18), lineWidth: selected ? 2 : 1)
                    }
                    .accessibilityHidden(true)
                Text(option.title)
                    .font(.caption.weight(selected ? .semibold : .regular))
                    .foregroundStyle(selected ? .primary : .secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A miniature task panel that previews the app theme without changing it.
private struct ThemePreview: View {
    let isDark: Bool

    var body: some View {
        ZStack {
            LinearGradient(colors: [.blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(alignment: .leading, spacing: 4) {
                Capsule().fill(ink).frame(width: 15, height: 3)
                ForEach(0..<2) { index in
                    HStack(spacing: 3) {
                        Circle().strokeBorder(ink, lineWidth: 0.75).frame(width: 4, height: 4)
                        Capsule().fill(ink.opacity(0.6)).frame(width: index == 0 ? 17 : 12, height: 2)
                    }
                }
            }
            .padding(5)
            .frame(width: 36, alignment: .leading)
            .background(isDark ? Color(white: 0.16) : .white, in: RoundedRectangle(cornerRadius: 4))
        }
        .frame(width: 62, height: 39)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var ink: Color { isDark ? .white.opacity(0.86) : .black.opacity(0.72) }
}
