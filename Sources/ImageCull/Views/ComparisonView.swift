import SwiftUI
import AppKit

struct ComparisonView: View {
    @EnvironmentObject var appState: AppState
    let group: DuplicateGroup

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Label(group.matchType.description, systemImage: group.matchType.iconName)
                    .font(.headline)
                Spacer()
                Text("\(group.images.count) images · \(formattedWaste) reclaimable")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()

            Divider()

            // Image grid
            ScrollView {
                LazyVGrid(
                    columns: gridColumns,
                    spacing: 12
                ) {
                    ForEach(group.images) { image in
                        ImageTileView(
                            image: image,
                            isKeep: group.suggestedKeep?.id == image.id
                        )
                    }
                }
                .padding()
            }
        }
    }

    private var gridColumns: [GridItem] {
        let count = min(group.images.count, 4)
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: max(count, 1))
    }

    private var formattedWaste: String {
        ByteCountFormatter.string(fromByteCount: group.wastedSpace, countStyle: .file)
    }
}

struct ImageTileView: View {
    @EnvironmentObject var appState: AppState
    let image: ImageFile
    let isKeep: Bool

    @State private var nsImage: NSImage?

    var body: some View {
        VStack(spacing: 6) {
            // Thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(NSColor.controlBackgroundColor))

                if let nsImage {
                    Image(nsImage: nsImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    ProgressView()
                }

                if isKeep {
                    VStack {
                        HStack {
                            Spacer()
                            Image(systemName: "star.fill")
                                .foregroundStyle(.yellow)
                                .padding(6)
                                .background(.black.opacity(0.5))
                                .clipShape(Circle())
                                .padding(6)
                        }
                        Spacer()
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(isKeep ? Color.yellow : Color.clear, lineWidth: 2)
            )

            // File info
            VStack(spacing: 2) {
                Text(image.filename)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text(image.formattedFileSize)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            // Delete button
            Button(role: .destructive) {
                appState.deleteImage(image)
            } label: {
                Label("Move to Trash", systemImage: "trash")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .task {
            await loadThumbnail()
        }
    }

    private func loadThumbnail() async {
        let url = image.url
        nsImage = await Task.detached(priority: .userInitiated) {
            NSImage(contentsOf: url)
        }.value
    }
}
