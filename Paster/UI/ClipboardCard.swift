import SwiftUI

struct ClipboardCard: View {
    let item: ClipboardItem
    let dataStore: DataStore
    var showsSourceApp = true
    var onCopy: (ClipboardItem) -> Void = { _ in }

    @State private var isHovering = false
    @State private var thumbnail: NSImage?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                onCopy(item)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    switch item.contentType {
                    case .text:
                        Text(item.textContent ?? "")
                            .font(.body)
                            .lineLimit(3)
                            .foregroundColor(Color(.labelColor))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    case .image:
                        if let thumbnail = thumbnail {
                            Image(nsImage: thumbnail)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(maxHeight: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        } else {
                            HStack {
                                Image(systemName: "photo")
                                    .font(.title2)
                                Text("Image")
                                    .font(.body)
                            }
                            .foregroundColor(Color(.secondaryLabelColor))
                            .frame(height: 60)
                            .task {
                                thumbnail = dataStore.loadImage(fileName: item.imageFileName ?? "")
                            }
                        }
                    }

                    HStack {
                        TimelineView(.periodic(from: Date(), by: 30)) { _ in
                            Text(item.formattedTime)
                                .font(.caption)
                                .foregroundColor(Color(.secondaryLabelColor))
                        }
                        if showsSourceApp, let app = item.sourceApp {
                            Text("· \(app)")
                                .font(.caption)
                                .foregroundColor(Color(.secondaryLabelColor))
                        }
                        Spacer()
                    }
                }
                .padding(.trailing, 24)
                .padding(.horizontal, 8)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                dataStore.togglePin(item)
            } label: {
                Image(systemName: item.isPinned ? "pin.fill" : "pin")
                    .font(.caption)
                    .foregroundStyle(item.isPinned ? Color.primary : Color.secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            .padding(.trailing, 4)
            .help(item.isPinned ? "Unpin item" : "Pin item")
            .accessibilityLabel(item.isPinned ? "Unpin item" : "Pin item")
        }
        .background(isHovering ? AppTheme.hoverSurface : Color.clear, in: RoundedRectangle(cornerRadius: 6))
        .onHover { isHovering = $0 }
        .contextMenu {
            Button("Copy") { onCopy(item) }
            Divider()
            Button("Delete") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    dataStore.deleteItem(item)
                }
            }
        }
    }

}
