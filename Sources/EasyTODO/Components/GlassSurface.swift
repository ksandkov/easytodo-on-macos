import AppKit

/// One native glass surface for the panel, with fully opaque content and an accessible fallback.
@MainActor
final class GlassSurface: NSView {
    static let cornerRadius: CGFloat = 20
    private let hostedContent: NSView
    private var materialView: NSView?
    private var accessibilityObserver: NSObjectProtocol?
    private var density = 0.8
    private(set) var isUsingOpaqueBackground = false

    init(content: NSView) {
        hostedContent = content
        super.init(frame: content.frame)
        wantsLayer = true
        layer?.cornerRadius = Self.cornerRadius
        layer?.masksToBounds = true
        installMaterial(reduceTransparency: NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency)
        accessibilityObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.update(density: self?.density ?? 0.8) }
        }
    }

    required init?(coder: NSCoder) { nil }

    func update(density: Double, reduceTransparency: Bool? = nil) {
        self.density = density.isFinite ? min(max(density, 0.5), 1) : 0.8
        let opaque = reduceTransparency ?? NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
        if opaque != isUsingOpaqueBackground { installMaterial(reduceTransparency: opaque) }
        if opaque {
            updateOpaqueColor()
        } else if #available(macOS 26.0, *), let glass = materialView as? NSGlassEffectView {
            glass.style = self.density <= 0.5 ? .clear : .regular
            glass.tintColor = self.density <= 0.5 ? nil : NSColor.textBackgroundColor.withAlphaComponent((self.density - 0.5) * 0.24)
        }
    }

    private func installMaterial(reduceTransparency: Bool) {
        if #available(macOS 26.0, *), let glass = materialView as? NSGlassEffectView {
            glass.contentView = nil
        }
        hostedContent.removeFromSuperview()
        materialView?.removeFromSuperview()
        materialView = nil
        isUsingOpaqueBackground = reduceTransparency
        layer?.backgroundColor = reduceTransparency ? NSColor.textBackgroundColor.cgColor : NSColor.clear.cgColor
        hostedContent.autoresizingMask = [.width, .height]
        if reduceTransparency {
            addSubview(hostedContent)
        } else if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView(frame: bounds)
            glass.cornerRadius = Self.cornerRadius
            glass.autoresizingMask = [.width, .height]
            glass.contentView = hostedContent
            materialView = glass
            addSubview(glass)
        } else {
            let effect = NSVisualEffectView(frame: bounds)
            effect.material = .hudWindow
            effect.blendingMode = .behindWindow
            effect.state = .active
            effect.autoresizingMask = [.width, .height]
            effect.addSubview(hostedContent)
            materialView = effect
            addSubview(effect)
        }
        needsLayout = true
    }

    private func updateOpaqueColor() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = NSColor.textBackgroundColor.cgColor
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        if isUsingOpaqueBackground { updateOpaqueColor() }
    }

    override func layout() {
        super.layout()
        materialView?.frame = bounds
        hostedContent.frame = bounds
    }

    deinit {
        if let accessibilityObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(accessibilityObserver)
        }
    }
}
