import Foundation

actor ImageScanner {
    static let supportedExtensions: Set<String> = [
        "jpg", "jpeg", "png", "gif", "bmp", "tiff", "tif",
        "heic", "heif", "webp", "raw", "cr2", "cr3", "nef",
        "arw", "dng", "orf", "rw2", "pef", "srw", "raf"
    ]

    func scan(
        directory: URL,
        progressHandler: @Sendable @escaping (Double) -> Void
    ) async throws -> [ImageFile] {
        var imageURLs: [URL] = []

        guard let enumerator = FileManager.default.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            throw ScanError.cannotAccessDirectory
        }

        for case let fileURL as URL in enumerator {
            let ext = fileURL.pathExtension.lowercased()
            if Self.supportedExtensions.contains(ext) {
                imageURLs.append(fileURL)
            }
        }

        var images: [ImageFile] = []
        for (index, url) in imageURLs.enumerated() {
            if let image = try? ImageFile(url: url) {
                images.append(image)
            }
            progressHandler(Double(index + 1) / Double(max(imageURLs.count, 1)))
        }

        return images
    }

    enum ScanError: LocalizedError {
        case cannotAccessDirectory

        var errorDescription: String? {
            "Cannot access the selected directory."
        }
    }
}
