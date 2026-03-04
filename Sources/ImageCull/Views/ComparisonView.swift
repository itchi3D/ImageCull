import SwiftUI
import AppKit
import ImageIO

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
                Text("\(group.images.count) images \u{00B7} \(formattedWaste) reclaimable")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()

            Divider()

            // Image grid
            ScrollView {
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 200, maximum: 350), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(Array(group.images.enumerated()), id: \.element.id) { index, image in
                        ImageTileView(
                            image: image,
                            isKeep: group.suggestedKeep?.id == image.id,
                            isFocused: appState.focusedImageIndex == index,
                            isMarked: group.markedForDeletion.contains(image.id),
                            onToggleMark: {
                                appState.toggleMarkForDeletion(image, in: group.id)
                            }
                        )
                        .onTapGesture {
                            appState.focusedImageIndex = index
                        }
                    }
                }
                .padding()
            }

            // Bulk action toolbar
            let markedCount = group.markedForDeletion.count
            if markedCount > 0 || !group.images.isEmpty {
                Divider()
                HStack {
                    Button("Auto-Select Duplicates") {
                        appState.autoMarkDuplicates(in: group.id)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Spacer()

                    if markedCount > 0 {
                        Text("\(markedCount) marked")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Button(role: .destructive) {
                            appState.deleteAllMarked()
                        } label: {
                            Label("Delete \(markedCount) Marked", systemImage: "trash.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                        .controlSize(.small)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
        }
    }

    private var formattedWaste: String {
        ByteCountFormatter.string(fromByteCount: group.wastedSpace, countStyle: .file)
    }
}

struct ImageTileView: View {
    @EnvironmentObject var appState: AppState
    let image: ImageFile
    let isKeep: Bool
    let isFocused: Bool
    let isMarked: Bool
    let onToggleMark: () -> Void

    @State private var nsImage: NSImage?
    @State private var loadFailed = false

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
                } else if loadFailed {
                    VStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        Text("Cannot load")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                } else {
                    ProgressView()
                }

                // Marked overlay
                if isMarked {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.red.opacity(0.3))
                }

                // Keep badge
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
                    .strokeBorder(borderColor, lineWidth: isFocused ? 3 : 2)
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

            // Action buttons
            HStack(spacing: 6) {
                Button(action: onToggleMark) {
                    Label(isMarked ? "Unmark" : "Mark",
                          systemImage: isMarked ? "xmark.circle" : "circle")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(role: .destructive) {
                    appState.deleteImage(image)
                } label: {
                    Label("Trash", systemImage: "trash")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .task {
            await loadThumbnail()
        }
    }

    private var borderColor: Color {
        if isFocused { return .accentColor }
        if isKeep { return .yellow }
        return .clear
    }

    private func loadThumbnail() async {
        let url = image.url
        let loaded: NSImage? = await Task.detached(priority: .userInitiated) {
            let options: [CFString: Any] = [
                kCGImageSourceThumbnailMaxPixelSize: 400,
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true
            ]
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
                return nil as NSImage?
            }
            return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        }.value

        if let loaded {
            nsImage = loaded
        } else {
            loadFailed = true
        }
    }
}
