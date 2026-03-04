import Foundation
import AppKit

struct ImageFile: Identifiable, Hashable, Sendable {
    let id: UUID
    let url: URL
    let fileSize: Int64
    let creationDate: Date?
    let modificationDate: Date?
    var exactHash: String?
    var perceptualHash: UInt64?

    var filename: String { url.lastPathComponent }
    var fileExtension: String { url.pathExtension.lowercased() }

    var formattedFileSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }

    init(url: URL) throws {
        self.id = UUID()
        self.url = url
        let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
        self.fileSize = (attrs[.size] as? Int64) ?? 0
        self.creationDate = attrs[.creationDate] as? Date
        self.modificationDate = attrs[.modificationDate] as? Date
    }

    static func == (lhs: ImageFile, rhs: ImageFile) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
