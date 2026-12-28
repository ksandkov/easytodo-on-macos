import AppKit
import SwiftData
import XCTest
@testable import EasyTODO

final class NativeWindowChromeTests: XCTestCase {
    private struct LegacyGeometry: Codable {
        var frame: CGRect
        var expandedFrame: CGRect?
        var chromeVersion: Int?
    }

    private func defaults() throws -> UserDefaults {
        let name = "EasyTODOTests.NativeChrome.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    @MainActor
    func testMainPanelHasNoTitlebarAndCanBeHiddenAndReopened() throws {
        _ = NSApplication.shared
        let manager = WindowManager(defaults: try defaults())
        let window = manager.makeMainWindow(modelContainer: try PersistenceController.modelContainer(inMemory: true))
        defer { window.close() }
        XCTAssertFalse(window.styleMask.contains(.titled))
        XCTAssertFalse(window.isOpaque)
        XCTAssertTrue(window.contentView is GlassSurface)
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            XCTAssertNil(window.standardWindowButton(button))
        }
        window.makeKeyAndOrderFront(nil)
        let frame = window.frame
        manager.closeMainWindow()
        XCTAssertFalse(window.isVisible)
        manager.showMainWindow()
        XCTAssertTrue(window.isVisible)
        XCTAssertEqual(window.frame, frame)
    }

    @MainActor
    func testLegacyExpandedGeometryPreservesContentAndTopEdgeOnlyOnce() throws {
        _ = NSApplication.shared
        let defaults = try defaults()
        let screen = try XCTUnwrap(NSScreen.main).visibleFrame
        let old = CGRect(x: screen.minX + 60, y: screen.minY + 100, width: 364, height: 315)
        defaults.set(try JSONEncoder().encode(LegacyGeometry(frame: old)), forKey: "mainWindowGeometry")
        let container = try PersistenceController.modelContainer(inMemory: true)
        let manager = WindowManager(defaults: defaults)
        let window = manager.makeMainWindow(modelContainer: container)
        defer { window.close() }
        XCTAssertEqual(window.frame.height, old.height)
        XCTAssertEqual(window.contentRect(forFrameRect: window.frame).height, old.height, accuracy: 1)
        XCTAssertEqual(window.frame.maxY, old.maxY, accuracy: 1)
        let migrated = window.frame
        manager.closeMainWindow()
        let reloaded = WindowManager(defaults: defaults).makeMainWindow(modelContainer: container)
        defer { reloaded.close() }
        XCTAssertEqual(reloaded.frame, migrated)
    }

    @MainActor
    func testLegacyCollapsedGeometryRestoresFullContentHeight() async throws {
        _ = NSApplication.shared
        let defaults = try defaults()
        let screen = try XCTUnwrap(NSScreen.main).visibleFrame
        let expanded = CGRect(x: screen.minX + 60, y: screen.minY + 100, width: 400, height: 430)
        let compact = CGRect(x: expanded.minX, y: expanded.maxY - 74, width: 400, height: 74)
        defaults.set(try JSONEncoder().encode(LegacyGeometry(frame: compact, expandedFrame: expanded)), forKey: "mainWindowGeometry")
        let container = try PersistenceController.modelContainer(inMemory: true)
        let manager = WindowManager(defaults: defaults)
        let window = manager.makeMainWindow(modelContainer: container)
        defer { window.close() }
        XCTAssertTrue(manager.isCollapsed)
        XCTAssertEqual(window.contentRect(forFrameRect: window.frame).height, 74, accuracy: 1)
        XCTAssertEqual(window.frame.height, 74)
        let top = window.frame.maxY
        manager.toggleCollapsed(headerHeight: 74)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertFalse(manager.isCollapsed)
        XCTAssertEqual(window.contentRect(forFrameRect: window.frame).height, 430, accuracy: 1)
        XCTAssertEqual(window.frame.maxY, top, accuracy: 1)
    }

    @MainActor
    func testMinimumExpandedHeightDoesNotIncludeAnyTitlebar() throws {
        _ = NSApplication.shared
        let manager = WindowManager(defaults: try defaults())
        let window = manager.makeMainWindow(modelContainer: try PersistenceController.modelContainer(inMemory: true))
        defer { window.close() }
        let minimum = NSRect(origin: .zero, size: window.minSize)
        XCTAssertEqual(window.contentRect(forFrameRect: minimum).height, 180, accuracy: 1)
        XCTAssertEqual(window.minSize.height, 180)
    }

    @MainActor
    func testTitledPreviewGeometryLosesChromeExactlyOnce() async throws {
        _ = NSApplication.shared
        let defaults = try defaults()
        let screen = try XCTUnwrap(NSScreen.main).visibleFrame
        // Captured version-1 preview: 315 points of content plus its 28-point titlebar.
        let old = NSRect(x: screen.minX + 60, y: screen.minY + 100, width: 400, height: 343)
        defaults.set(try JSONEncoder().encode(LegacyGeometry(frame: old, chromeVersion: 1)), forKey: "mainWindowGeometry")
        let container = try PersistenceController.modelContainer(inMemory: true)
        let manager = WindowManager(defaults: defaults)
        let window = manager.makeMainWindow(modelContainer: container)
        defer { window.close() }
        XCTAssertEqual(window.frame.height, 315, accuracy: 1)
        XCTAssertEqual(window.frame.maxY, old.maxY, accuracy: 1)
        manager.toggleCollapsed(headerHeight: 74)
        try await Task.sleep(nanoseconds: 100_000_000)
        manager.closeMainWindow()
        let restoredManager = WindowManager(defaults: defaults)
        let restored = restoredManager.makeMainWindow(modelContainer: container)
        defer { restored.close() }
        XCTAssertTrue(restoredManager.isCollapsed)
        XCTAssertEqual(restored.frame.height, window.frame.height, accuracy: 1)
        restoredManager.toggleCollapsed(headerHeight: 74)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(restored.frame.height, 315, accuracy: 1)
    }

    @MainActor
    func testTitledCollapsedPreviewRestoresItsOriginalExpandedContent() async throws {
        _ = NSApplication.shared
        let defaults = try defaults()
        let screen = try XCTUnwrap(NSScreen.main).visibleFrame
        let expanded = NSRect(x: screen.minX + 60, y: screen.minY + 100, width: 400, height: 343)
        let compact = NSRect(x: expanded.minX, y: expanded.maxY - 102, width: 400, height: 102)
        defaults.set(try JSONEncoder().encode(LegacyGeometry(frame: compact, expandedFrame: expanded, chromeVersion: 1)), forKey: "mainWindowGeometry")
        let manager = WindowManager(defaults: defaults)
        let window = manager.makeMainWindow(modelContainer: try PersistenceController.modelContainer(inMemory: true))
        defer { window.close() }
        XCTAssertTrue(manager.isCollapsed)
        XCTAssertEqual(window.frame.height, 74, accuracy: 1)
        XCTAssertEqual(window.frame.maxY, compact.maxY, accuracy: 1)
        manager.toggleCollapsed(headerHeight: 74)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(window.frame.height, 315, accuracy: 1)
        XCTAssertEqual(window.frame.maxY, expanded.maxY, accuracy: 1)
    }

    @MainActor
    func testGlassDensityDoesNotMakeTextOrWindowTranslucent() throws {
        _ = NSApplication.shared
        let defaults = try defaults()
        defaults.set(0.5, forKey: EasyTODOSettings.transparency)
        let manager = WindowManager(defaults: defaults)
        let window = manager.makeMainWindow(modelContainer: try PersistenceController.modelContainer(inMemory: true))
        defer { window.close() }
        XCTAssertEqual(window.alphaValue, 1)
    }

    @MainActor
    func testSettingsChromeFollowsThemeChanges() async throws {
        _ = NSApplication.shared
        let defaults = UserDefaults.standard
        let previous = defaults.object(forKey: EasyTODOSettings.theme)
        defer {
            if let previous { defaults.set(previous, forKey: EasyTODOSettings.theme) }
            else { defaults.removeObject(forKey: EasyTODOSettings.theme) }
        }
        defaults.set(ThemeOption.dark.rawValue, forKey: EasyTODOSettings.theme)
        SettingsWindowManager.shared.showSettings()
        let window = try XCTUnwrap(NSApp.windows.first { $0.identifier?.rawValue == "easy-todo-settings" })
        defer { window.close() }
        XCTAssertNil(window.standardWindowButton(.closeButton))
        XCTAssertTrue(window.contentView is GlassSurface)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), .darkAqua)
        defaults.set(ThemeOption.light.rawValue, forKey: EasyTODOSettings.theme)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), .aqua)
    }

    @MainActor
    func testNativeChromeFollowsTheChosenAppearance() async throws {
        _ = NSApplication.shared
        let defaults = try defaults()
        defaults.set(ThemeOption.dark.rawValue, forKey: EasyTODOSettings.theme)
        let manager = WindowManager(defaults: defaults)
        let window = manager.makeMainWindow(modelContainer: try PersistenceController.modelContainer(inMemory: true))
        defer { window.close() }
        window.makeKeyAndOrderFront(nil)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), .darkAqua)
        defaults.set(ThemeOption.light.rawValue, forKey: EasyTODOSettings.theme)
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), .aqua)
    }
}
