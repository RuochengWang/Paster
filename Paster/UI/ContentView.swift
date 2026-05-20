import SwiftUI

struct ContentView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var searchText = ""

    var openSettings: (() -> Void)?

    private var displayedItems: [ClipboardItem] {
        dataStore.searchItems(query: searchText)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchBar(text: $searchText)
                Button {
                    openSettings?()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.callout)
                        .foregroundColor(Color(.secondaryLabelColor))
                }
                .buttonStyle(.plain)
                .help("Settings")
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Divider()

            if displayedItems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.system(size: 32))
                        .foregroundColor(Color(.secondaryLabelColor))
                    Text(searchText.isEmpty
                        ? "No clipboard history"
                        : "No matching results")
                        .font(.body)
                        .foregroundColor(Color(.secondaryLabelColor))
                    if !searchText.isEmpty {
                        Button("Clear search") {
                            searchText = ""
                        }
                        .font(.caption)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ThinScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(displayedItems) { item in
                            ClipboardCard(item: item, dataStore: dataStore)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                }
            }

            Divider()

            HStack {
                Text("\(dataStore.items.count) items")
                    .font(.caption)
                    .foregroundColor(Color(.secondaryLabelColor))
                Spacer()
                Text("\(dataStore.retentionDays.rawValue)-day retention")
                    .font(.caption)
                    .foregroundColor(Color(.secondaryLabelColor))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .frame(width: 360)
        .frame(minHeight: 160, maxHeight: 340)
    }
}
