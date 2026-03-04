import SwiftUI

struct ResultsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationSplitView {
            // Sidebar: duplicate group list
            VStack(spacing: 0) {
                // Stats header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(appState.duplicateGroups.count) duplicate groups")
                            .font(.headline)
                        Text("\(appState.totalDuplicateCount) files · \(formattedWastedSpace) reclaimable")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Scan Again") {
                        appState.openFolderPicker()
                    }
                    .buttonStyle(.bordered)
                    .font(.caption)
                }
                .padding()

                Divider()

                if appState.duplicateGroups.isEmpty {
                    VStack(spacing: 12) {
                        Spacer()
                        Image(systemName: "checkmark.seal.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.green)
                        Text("No duplicates found!")
                            .font(.headline)
                        Spacer()
                    }
                } else {
                    List(appState.duplicateGroups, selection: $appState.selectedGroup) { group in
                        DuplicateGroupRow(group: group)
                            .tag(group)
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 240, ideal: 280)

        } detail: {
            if let group = appState.selectedGroup {
                ComparisonView(group: group)
            } else {
                Text("Select a duplicate group")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var formattedWastedSpace: String {
        ByteCountFormatter.string(fromByteCount: appState.totalWastedSpace, countStyle: .file)
    }
}

struct DuplicateGroupRow: View {
    let group: DuplicateGroup

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: group.matchType.iconName)
                .foregroundStyle(group.matchType == .exact ? .red : .orange)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(group.matchType.description)
                    .font(.subheadline.weight(.medium))
                Text("\(group.images.count) files · \(formattedWaste) wasted")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 2)
    }

    private var formattedWaste: String {
        ByteCountFormatter.string(fromByteCount: group.wastedSpace, countStyle: .file)
    }
}
