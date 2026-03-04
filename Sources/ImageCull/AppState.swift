import SwiftUI
import AppKit

@MainActor
final class AppState: ObservableObject {
    @Published var scannedImages: [ImageFile] = []
    @Published var duplicateGroups: [DuplicateGroup] = []
    @Published var scanningState: ScanningState = .idle
    @Published var selectedFolder: URL?
    @Published var selectedGroup: DuplicateGroup?
    @Published var focusedImageIndex: Int = 0

    private var scanTask: Task<Void, Never>?

    enum ScanningState: Equatable {
        case idle
        case scanning(progress: Double)
        case analyzing
        case complete
        case error(String)
    }

    // MARK: - Focused Image

    var focusedImage: ImageFile? {
        guard let group = selectedGroup,
              focusedImageIndex >= 0,
              focusedImageIndex < group.images.count else { return nil }
        return group.images[focusedImageIndex]
    }

    // MARK: - Navigation

    func selectNextGroup() {
        guard let current = selectedGroup,
              let idx = duplicateGroups.firstIndex(where: { $0.id == current.id }),
              idx + 1 < duplicateGroups.count else { return }
        selectedGroup = duplicateGroups[idx + 1]
        focusedImageIndex = 0
    }

    func selectPreviousGroup() {
        guard let current = selectedGroup,
              let idx = duplicateGroups.firstIndex(where: { $0.id == current.id }),
              idx > 0 else { return }
        selectedGroup = duplicateGroups[idx - 1]
        focusedImageIndex = 0
    }

    func focusNextImage() {
        guard let group = selectedGroup,
              focusedImageIndex + 1 < group.images.count else { return }
        focusedImageIndex += 1
    }

    func focusPreviousImage() {
        guard focusedImageIndex > 0 else { return }
        focusedImageIndex -= 1
    }

    func deleteFocusedImage() {
        guard let image = focusedImage else { return }
        deleteImage(image)
        if let group = selectedGroup {
            focusedImageIndex = min(focusedImageIndex, max(group.images.count - 2, 0))
        }
    }

    // MARK: - Scan

    func openFolderPicker() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Select a folder to scan for duplicate images"
        panel.prompt = "Scan"

        if panel.runModal() == .OK, let url = panel.url {
            selectedFolder = url
            scanTask?.cancel()
            scanTask = Task {
                await startScan(at: url)
            }
        }
    }

    func startScan(at url: URL) async {
        scannedImages = []
        duplicateGroups = []
        selectedGroup = nil
        focusedImageIndex = 0
        scanningState = .scanning(progress: 0)

        let scanner = ImageScanner()
        do {
            try Task.checkCancellation()
            scannedImages = try await scanner.scan(directory: url) { [weak self] progress in
                Task { @MainActor [weak self] in
                    self?.scanningState = .scanning(progress: progress)
                }
            }
            try Task.checkCancellation()
            scanningState = .analyzing
            let detector = DuplicateDetector()
            duplicateGroups = await detector.findDuplicates(in: scannedImages)
            try Task.checkCancellation()
            scanningState = .complete
        } catch is CancellationError {
            scanningState = .idle
        } catch {
            scanningState = .error(error.localizedDescription)
        }
    }

    func cancelScan() {
        scanTask?.cancel()
        scanTask = nil
        scanningState = .idle
    }

    // MARK: - Delete

    func deleteImage(_ image: ImageFile) {
        Task {
            let organizer = FileOrganizer()
            do {
                try await organizer.execute(.moveToTrash(image.url))
                scannedImages.removeAll { $0.id == image.id }
                for i in duplicateGroups.indices {
                    duplicateGroups[i].images.removeAll { $0.id == image.id }
                }
                duplicateGroups.removeAll { $0.images.count < 2 }

                if let currentId = selectedGroup?.id {
                    selectedGroup = duplicateGroups.first { $0.id == currentId }
                        ?? duplicateGroups.first
                }
            } catch {
                scanningState = .error("Failed to move file to trash: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Bulk Mark Operations

    func toggleMarkForDeletion(_ image: ImageFile, in groupId: UUID) {
        guard let idx = duplicateGroups.firstIndex(where: { $0.id == groupId }) else { return }
        if duplicateGroups[idx].markedForDeletion.contains(image.id) {
            duplicateGroups[idx].markedForDeletion.remove(image.id)
        } else {
            duplicateGroups[idx].markedForDeletion.insert(image.id)
        }
        if selectedGroup?.id == groupId {
            selectedGroup = duplicateGroups[idx]
        }
    }

    func autoMarkDuplicates(in groupId: UUID) {
        guard let idx = duplicateGroups.firstIndex(where: { $0.id == groupId }) else { return }
        let group = duplicateGroups[idx]
        guard let keepId = group.suggestedKeep?.id else { return }
        duplicateGroups[idx].markedForDeletion = Set(group.images.map(\.id).filter { $0 != keepId })
        if selectedGroup?.id == groupId {
            selectedGroup = duplicateGroups[idx]
        }
    }

    func autoMarkAllGroups() {
        for i in duplicateGroups.indices {
            guard let keepId = duplicateGroups[i].suggestedKeep?.id else { continue }
            duplicateGroups[i].markedForDeletion = Set(
                duplicateGroups[i].images.map(\.id).filter { $0 != keepId }
            )
        }
        if let currentId = selectedGroup?.id {
            selectedGroup = duplicateGroups.first { $0.id == currentId }
        }
    }

    func deleteAllMarked() {
        Task {
            let organizer = FileOrganizer()
            var deletedIds = Set<UUID>()

            for group in duplicateGroups {
                for imageId in group.markedForDeletion {
                    if let image = group.images.first(where: { $0.id == imageId }) {
                        do {
                            try await organizer.execute(.moveToTrash(image.url))
                            deletedIds.insert(imageId)
                        } catch {
                            // Continue with remaining files
                        }
                    }
                }
            }

            scannedImages.removeAll { deletedIds.contains($0.id) }
            for i in duplicateGroups.indices {
                duplicateGroups[i].images.removeAll { deletedIds.contains($0.id) }
                duplicateGroups[i].markedForDeletion = []
            }
            duplicateGroups.removeAll { $0.images.count < 2 }

            if let currentId = selectedGroup?.id {
                selectedGroup = duplicateGroups.first { $0.id == currentId }
                    ?? duplicateGroups.first
            }
        }
    }

    // MARK: - Computed

    var totalDuplicateCount: Int {
        duplicateGroups.reduce(0) { $0 + $1.images.count - 1 }
    }

    var totalWastedSpace: Int64 {
        duplicateGroups.reduce(0) { $0 + $1.wastedSpace }
    }
}
