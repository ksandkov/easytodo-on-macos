import SwiftUI

struct GlassControlStyle: ViewModifier {
    var enabled = true
    var circular = false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            if #available(macOS 26.0, *), !reduceTransparency {
                content.buttonStyle(.glass)
                    .buttonBorderShape(circular ? .circle : .capsule)
                    .controlSize(.small)
            } else {
                content.buttonStyle(.bordered)
                    .buttonBorderShape(circular ? .circle : .capsule)
                    .controlSize(.small)
            }
        } else {
            content.buttonStyle(.plain)
        }
    }
}
