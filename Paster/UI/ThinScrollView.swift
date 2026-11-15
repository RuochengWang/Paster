import SwiftUI
import AppKit

struct ThinScrollView<Content: View>: NSViewRepresentable {
    var resetID: AnyHashable? = nil
    @ViewBuilder let content: () -> Content

    final class Coordinator {
        var resetID: AnyHashable?

        init(resetID: AnyHashable?) {
            self.resetID = resetID
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(resetID: resetID)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.scrollerStyle = .overlay
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.verticalScroller?.controlSize = .small
        scrollView.verticalScrollElasticity = .automatic
        scrollView.horizontalScrollElasticity = .none
        scrollView.drawsBackground = false
        scrollView.automaticallyAdjustsContentInsets = false

        let hostingView = NSHostingView(rootView: content())
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = hostingView

        let clipView = scrollView.contentView
        NSLayoutConstraint.activate([
            hostingView.widthAnchor.constraint(equalTo: clipView.widthAnchor)
        ])

        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        let shouldReset = context.coordinator.resetID != resetID
        context.coordinator.resetID = resetID
        if let hostingView = nsView.documentView as? NSHostingView<Content> {
            hostingView.rootView = content()
        }
        if shouldReset {
            let coordinator = context.coordinator
            let requestedID = resetID
            DispatchQueue.main.async {
                guard coordinator.resetID == requestedID, let document = nsView.documentView else { return }
                nsView.layoutSubtreeIfNeeded()
                let top = document.isFlipped ? 0 : max(0, document.bounds.height - nsView.contentView.bounds.height)
                nsView.contentView.scroll(to: NSPoint(x: 0, y: top))
                nsView.reflectScrolledClipView(nsView.contentView)
            }
        }
    }
}
