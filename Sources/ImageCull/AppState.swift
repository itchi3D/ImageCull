import SwiftUI
import AppKit

@MainActor
final class AppState: ObservableObject {
    @Published var scannedImages: [ImageFile] = []
    @Published var duplicateGroups: [DuplicateGroup] = []
    @Published var scanningState: ScanningState = .idle
    @Published var selectedFolder: URL?
    @Published var selectedGroup: DuplicateGroup?
    @Published var selectedImage: ImageFile?

    enum ScanningState: Equatable {
        case idle
        case scanning(progress: Double)
        case analyzing
        case complete
        case error(String)
    }

    func openFolderPicker() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.message = "Select a folder to scan for duplicate images"
        panel.prompt = "Scan"

        if panel.runModal() == .OK, let url = panel.url {
            selectedFolder = url
            Task {
                await startScan(at: url)
            }
        }
    }

    func startScan(at url: URL) async {
        scannedImages = []
        duplicateGroups = []
        selectedGroup = nil
        scanningState = .scanning(progress: 0)

        let scanner = ImageScanner()
        do {
            scannedImages = try await scanner.scan(directory: url) { [weak self] progress in
                Task { @MainActor [weak self] in
                    self?.scanningState = .scanning(progress: progress)
                }
            }
            scanningState = .analyzing
            let detector = DuplicateDetector()
            duplicateGroups = await detector.findDuplicates(in: scannedImages)
            scanningState = .complete
        } catch {
            scanningState = .error(error.localizedDescription)
        }
    }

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
                if selectedGroup?.images.isEmpty ?? false {
                    selectedGroup = duplicateGroups.first
                }
            } catch {
                print("Failed to move file to trash: \(error)")
            }
        }
    }

    var totalDuplicateCount: Int {
        duplicateGroups.reduce(0) { $0 + $1.images.count - 1 }
    }

    var totalWastedSpace: Int64 {
        duplicateGroups.reduce(0) { $0 + $1.wastedSpace }
    }
}
