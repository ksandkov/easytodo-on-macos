import AppKit
import XCTest
@testable import EasyTODO

final class GlassSurfaceTests: XCTestCase {
    @MainActor
    func testCurrentMacOSUsesRealGlassAndKeepsContentInsideIt() throws {
        _ = NSApplication.shared
        guard #available(macOS 26.0, *) else { throw XCTSkip("Native glass requires macOS 26") }
        let content = NSTextField(labelWithString: "Readable content")
        let surface = GlassSurface(content: content)
        surface.update(density: 0.8, reduceTransparency: false)
        let glass = try XCTUnwrap(surface.subviews.first { $0 is NSGlassEffectView } as? NSGlassEffectView)
        XCTAssertTrue(glass.contentView === content)
        XCTAssertEqual(glass.cornerRadius, 20)
        XCTAssertEqual(content.alphaValue, 1)
        XCTAssertEqual(glass.style, .regular)
        surface.update(density: 0.5, reduceTransparency: false)
        XCTAssertEqual(glass.style, .clear)
        XCTAssertEqual(content.alphaValue, 1)
    }

    @MainActor
    func testReduceTransparencyReplacesGlassWithoutLosingContent() throws {
        _ = NSApplication.shared
        let content = NSTextField(labelWithString: "Keep this content")
        let surface = GlassSurface(content: content)
        surface.update(density: 0.8, reduceTransparency: false)
        surface.update(density: 0.8, reduceTransparency: true)
        XCTAssertTrue(surface.isUsingOpaqueBackground)
        XCTAssertTrue(content.superview === surface)
        XCTAssertFalse(content.isHidden)
        XCTAssertEqual(surface.subviews.count, 1)
        surface.update(density: 0.8, reduceTransparency: false)
        XCTAssertFalse(surface.isUsingOpaqueBackground)
        XCTAssertTrue(content.isDescendant(of: surface))
    }

    @MainActor
    func testOpaqueFallbackUsesTheWindowAppearance() throws {
        _ = NSApplication.shared
        let window = TaskWindow(contentRect: NSRect(x: 100, y: 100, width: 320, height: 200),
                                styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.appearance = NSAppearance(named: .darkAqua)
        let surface = GlassSurface(content: NSView())
        window.contentView = surface
        surface.update(density: 1, reduceTransparency: true)
        let color = try XCTUnwrap(surface.layer?.backgroundColor)
        let rgb = try XCTUnwrap(NSColor(cgColor: color)?.usingColorSpace(.deviceRGB))
        XCTAssertLessThan(rgb.redComponent, 0.5)
    }
}
