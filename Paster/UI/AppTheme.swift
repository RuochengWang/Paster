import SwiftUI

enum AppTheme {
    static let accent = Color("AccentColor")
    static let accentForeground = Color("AccentForeground")
    static let accentSoft = Color("AccentSoft")
    static let hoverSurface = Color("HoverSurface")
}

struct PasterGlassGroup<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: 4) {
                content
            }
        } else {
            content
        }
    }
}

private struct PasterGlassModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *), !reduceTransparency {
            content.glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius))
        } else {
            content
                .background(Color(.controlBackgroundColor), in: RoundedRectangle(cornerRadius: cornerRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(Color(.separatorColor), lineWidth: 0.5)
                }
        }
    }
}

private struct PasterButtonStyleModifier: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var prominent: Bool

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *), !reduceTransparency {
            if prominent {
                content.buttonStyle(.glassProminent)
            } else {
                content
                    .buttonStyle(.glass)
                    .tint(nil)
            }
        } else if prominent {
            content.buttonStyle(.borderedProminent)
        } else {
            content.buttonStyle(.bordered)
        }
    }
}

extension View {
    func pasterGlass(cornerRadius: CGFloat = 8) -> some View {
        modifier(PasterGlassModifier(cornerRadius: cornerRadius))
    }

    func pasterButtonStyle(prominent: Bool = false) -> some View {
        modifier(PasterButtonStyleModifier(prominent: prominent))
    }
}
