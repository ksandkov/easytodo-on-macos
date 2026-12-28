import AppKit
import SwiftUI

/// Route header gestures through AppKit rather than SwiftUI's background dragging heuristics.
struct WindowHeaderInteraction: NSViewRepresentable {
    var onDoubleClick: () -> Void
    var excludedControlsRect: CGRect = .zero

    func makeNSView(context: Context) -> WindowHeaderDragView {
        WindowHeaderDragView()
    }

    func updateNSView(_ view: WindowHeaderDragView, context: Context) {
        view.onDoubleClick = onDoubleClick
        view.excludedControlsRect = excludedControlsRect
    }
}

struct HeaderControlsBoundsKey: PreferenceKey {
    static var defaultValue: Anchor<CGRect>? { nil }

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = nextValue() ?? value
    }
}

final class WindowHeaderDragView: NSView {
    var onDoubleClick: () -> Void = {}
    var excludedControlsRect: CGRect = .zero

    override var isFlipped: Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        // Native glass button padding is platform-defined; use measured bounds.
        guard bounds.contains(local), !excludedControlsRect.contains(local) else { return nil }
        return self
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            onDoubleClick()
        } else {
            window?.performDrag(with: event)
        }
    }
}
