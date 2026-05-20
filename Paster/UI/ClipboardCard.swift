import SwiftUI

struct ClipboardCard: View {
    let item: ClipboardItem
    let dataStore: DataStore

    @State private var isHovering = false
    @State private var thumbnail: NSImage?

    var body: some View {
        Button {
            copyToClipboard()
        } label: {
            HStack(alignment: .top, spacing: 8) {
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
                        if let app = item.sourceApp {
                            Text("· \(app)")
                                .font(.caption)
                                .foregroundColor(Color(.secondaryLabelColor))
                        }
                        Spacer()
                    }
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        dataStore.togglePin(item)
                    }
                } label: {
                    Image(systemName: item.isPinned ? "pin.fill" : "pin")
                        .font(.caption)
                        .foregroundColor(item.isPinned ? Color(.systemBlue) : Color(.tertiaryLabelColor))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(item.isPinned
                        ? Color(red: 0.91, green: 0.96, blue: 0.98)
                        : Color(.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color(.separatorColor).opacity(0.4), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Delete") {
                withAnimation(.easeInOut(duration: 0.2)) {
                    dataStore.deleteItem(item)
                }
            }
        }
    }

    private func copyToClipboard() {
        ClipboardMonitor.shouldIgnoreNextChange = true
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch item.contentType {
        case .text:
            pasteboard.setString(item.textContent ?? "", forType: .string)
        case .image:
            if let fileName = item.imageFileName,
               let image = dataStore.loadImage(fileName: fileName) {
                pasteboard.writeObjects([image])
            }
        }
    }
}
