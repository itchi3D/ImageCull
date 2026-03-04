import SwiftUI

struct ResultsView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                // Stats header
                VStack(spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(appState.duplicateGroups.count) duplicate groups")
                                .font(.headline)
                            Text("\(appState.totalDuplicateCount) files \u{00B7} \(formattedWastedSpace) reclaimable")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Scan Again") {
                            appState.openFolderPicker()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    // Bulk action buttons
                    if !appState.duplicateGroups.isEmpty {
                        HStack(spacing: 6) {
                            Button("Auto-Select All") {
                                appState.autoMarkAllGroups()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)

                            let totalMarked = appState.duplicateGroups.reduce(0) { $0 + $1.markedForDeletion.count }
                            if totalMarked > 0 {
                                Button(role: .destructive) {
                                    appState.deleteAllMarked()
                                } label: {
                                    Label("Delete \(totalMarked)", systemImage: "trash.fill")
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.red)
                                .controlSize(.small)
                            }

                            Spacer()
                        }
                    }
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
            .navigationSplitViewColumnWidth(min: 260, ideal: 300)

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
                Text("\(group.images.count) files \u{00B7} \(formattedWaste) wasted")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !group.markedForDeletion.isEmpty {
                Text("\(group.markedForDeletion.count)")
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.red, in: Capsule())
            }
        }
        .padding(.vertical, 2)
    }

    private var formattedWaste: String {
        ByteCountFormatter.string(fromByteCount: group.wastedSpace, countStyle: .file)
    }
}
