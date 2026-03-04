import Foundation
import CryptoKit

actor DuplicateDetector {
    func findDuplicates(in images: [ImageFile]) async -> [DuplicateGroup] {
        var groups: [DuplicateGroup] = []

        // Step 1: Quick filter — group by file size
        let sizeGroups = Dictionary(grouping: images) { $0.fileSize }
        let candidates = sizeGroups.values.filter { $0.count > 1 }.flatMap { $0 }

        // Step 2: Compute SHA-256 for candidates and group by hash
        var hashGroups: [String: [ImageFile]] = [:]
        for image in candidates {
            if let hash = computeSHA256(for: image.url) {
                hashGroups[hash, default: []].append(image)
            }
        }

        // Step 3: Build exact-duplicate groups
        for (_, groupImages) in hashGroups where groupImages.count > 1 {
            groups.append(DuplicateGroup(images: groupImages, matchType: .exact))
        }

        // TODO: Step 4 — perceptual hashing for near-duplicate (similar) detection

        return groups.sorted { $0.wastedSpace > $1.wastedSpace }
    }

    // MARK: - Helpers

    private func computeSHA256(for url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let digest = SHA256.hash(data: data)
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }
}
