import SwiftUI

struct ContentView: View {
    @EnvironmentObject var dataStore: DataStore
    @State private var searchText: String
    @State private var selectedCategory: ClipboardCategory
    @State private var selectedApplicationID: String?

    var openSettings: (() -> Void)?
    var onCopy: ((ClipboardItem) -> Void)?

    init(initialCategory: ClipboardCategory = .all, initialSearchText: String = "", initialApplicationID: String? = nil, openSettings: (() -> Void)? = nil, onCopy: ((ClipboardItem) -> Void)? = nil) {
        _searchText = State(initialValue: initialSearchText)
        _selectedCategory = State(initialValue: initialCategory)
        _selectedApplicationID = State(initialValue: initialApplicationID)
        self.openSettings = openSettings
        self.onCopy = onCopy
    }

    private struct FilterID: Hashable {
        let category: ClipboardCategory
        let query: String
        let applicationID: String?
    }

    var body: some View {
        let browser = ClipboardBrowser(items: dataStore.items)
        let visibleItems = browser.filteredItems(category: selectedCategory, query: searchText, applicationID: selectedApplicationID)
        let applications = selectedCategory == .applications ? browser.applicationGroups(for: visibleItems) : []
        let matchingApplications = selectedCategory != .applications && selectedApplicationID == nil
            ? browser.matchingApplications(query: searchText) : []
        let filterID = FilterID(category: selectedCategory, query: searchText, applicationID: selectedApplicationID)

        VStack(spacing: 0) {
            HStack(spacing: 8) {
                SearchBar(text: $searchText)
                Button {
                    openSettings?()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 28)
                }
                .buttonStyle(.plain)
                .help("Settings")
                .accessibilityLabel("Settings")
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 4)

            categoryBar

            if selectedApplicationID != nil {
                HStack {
                    Button {
                        selectedApplicationID = nil
                    } label: {
                        Label("All apps", systemImage: "chevron.left")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("history.allApplications")
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 6)
            }

            Divider()

            if visibleItems.isEmpty && matchingApplications.isEmpty {
                emptyState
            } else {
                ThinScrollView(resetID: filterID) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if !matchingApplications.isEmpty {
                            applicationMatches(matchingApplications)
                            Divider()
                                .padding(.horizontal, 8)
                        }

                        if selectedCategory == .applications {
                            ForEach(applications) { application in
                                Section {
                                    ForEach(application.items) { item in
                                        ClipboardCard(item: item, dataStore: dataStore, showsSourceApp: false, onCopy: { onCopy?($0) })
                                    }

                                    if application.id != applications.last?.id {
                                        Divider()
                                            .padding(.horizontal, 8)
                                            .padding(.top, 4)
                                    }
                                } header: {
                                    HStack {
                                        Text(application.name)
                                            .lineLimit(1)
                                        Spacer()
                                        Text("\(application.items.count)")
                                            .foregroundStyle(.secondary)
                                    }
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.top, 10)
                                    .padding(.bottom, 2)
                                    .accessibilityAddTraits(.isHeader)
                                    .accessibilityIdentifier("history.applicationHeader.\(application.id)")
                                }
                            }
                        } else {
                            recordList(visibleItems)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                }
            }

            Divider()

            HStack {
                Text(selectedCategory == .all && searchText.isEmpty
                    ? "\(dataStore.items.count) items"
                    : "\(visibleItems.count) of \(dataStore.items.count) items")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("history.recordCount")
                Spacer()
                Text("\(dataStore.retentionDays.rawValue)-day retention")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .frame(width: 360)
        .frame(minHeight: 160, maxHeight: 340)
        .tint(.primary)
    }

    private var categoryBar: some View {
        HStack(spacing: 0) {
            ForEach(ClipboardCategory.allCases) { category in
                Button {
                    selectedCategory = category
                    selectedApplicationID = nil
                } label: {
                    Text(category.label)
                        .font(.callout.weight(selectedCategory == category ? .semibold : .regular))
                        .foregroundStyle(selectedCategory == category ? Color.primary : Color.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .overlay(alignment: .bottom) {
                            if selectedCategory == category {
                                Rectangle()
                                    .frame(height: 1)
                                    .padding(.horizontal, 8)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selectedCategory == category ? .isSelected : [])
                .accessibilityIdentifier("history.category.\(category.rawValue)")
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: selectedCategory == .urls ? "link" : "tray")
                .font(.system(size: 28))
            Text(emptyMessage)
                .font(.body)
            if !searchText.isEmpty {
                Button("Clear search") {
                    searchText = ""
                }
                .font(.caption)
            }
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyMessage: String {
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "No matching results"
        }
        if selectedApplicationID != nil {
            return "No records from this app"
        }
        return selectedCategory == .urls ? "No URLs yet" : "No clipboard history"
    }

    private func recordList(_ items: [ClipboardItem]) -> some View {
        ForEach(items) { item in
            VStack(spacing: 0) {
                ClipboardCard(item: item, dataStore: dataStore, onCopy: { onCopy?($0) })
                if item.id != items.last?.id {
                    Divider()
                        .padding(.horizontal, 8)
                }
            }
        }
    }

    private func applicationMatches(_ applications: [ClipboardApplication]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Applications")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.top, 6)
                .padding(.bottom, 2)

            ForEach(applications) { application in
                Button {
                    selectedCategory = .applications
                    selectedApplicationID = application.id
                    searchText = ""
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "app")
                            .foregroundStyle(.secondary)
                        Text(application.name)
                            .lineLimit(1)
                        Spacer()
                        Text("\(application.items.count)")
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .font(.callout)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Show records from \(application.name)")
                .accessibilityIdentifier("history.application.\(application.id)")
                .help("Show records from \(application.name)")
            }
        }
        .padding(.bottom, 4)
    }
}
