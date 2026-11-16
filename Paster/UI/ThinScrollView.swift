import SwiftUI
import AppKit

struct ThinScrollView<Content: View>: View {
    var resetID: AnyHashable? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView(.vertical) {
            content()
                .background(ThinScrollerConfiguration())
        }
        .scrollBounceBehavior(.basedOnSize)
        .id(resetID)
    }
}

private struct ThinScrollerConfiguration: NSViewRepresentable {
    final class ConfigurationView: NSView {
        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            configureScroller()
        }

        override func viewDidMoveToSuperview() {
            super.viewDidMoveToSuperview()
            configureScroller()
        }

        func configureScroller() {
            guard let scrollView = enclosingScrollView else { return }
            scrollView.scrollerStyle = .overlay
            scrollView.autohidesScrollers = true
            scrollView.verticalScroller?.controlSize = .small
        }
    }

    func makeNSView(context: Context) -> ConfigurationView {
        ConfigurationView()
    }

    func updateNSView(_ nsView: ConfigurationView, context: Context) {
        nsView.configureScroller()
    }
}
