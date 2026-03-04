import Foundation
import CryptoKit

actor DuplicateDetector {
    func findDuplicates(in images: [ImageFile]) async -> [DuplicateGroup] {
        var groups: [DuplicateGroup] = []

        // Step 1: Quick filter — group by file size
        let sizeGroups = Dictionary(grouping: images) { $0.fileSize }
        let candidates = sizeGroups.values.filter { $0.count > 1 }.flatMap { $0 }

        // Step 2: Parallel SHA-256 hashing with TaskGroup
        let hashed: [(ImageFile, String)] = await withTaskGroup(
            of: (ImageFile, String)?.self
        ) { group in
            for image in candidates {
                group.addTask {
                    guard let hash = Self.computeSHA256(for: image.url) else { return nil }
                    return (image, hash)
                }
            }
            var results: [(ImageFile, String)] = []
            for await result in group {
                if let result { results.append(result) }
            }
            return results
        }

        // Step 3: Build exact-duplicate groups
        var hashGroups: [String: [ImageFile]] = [:]
        for (image, hash) in hashed {
            hashGroups[hash, default: []].append(image)
        }
        for (_, groupImages) in hashGroups where groupImages.count > 1 {
            groups.append(DuplicateGroup(images: groupImages, matchType: .exact))
        }

        // Step 4: Perceptual hashing for near-duplicate detection
        let exactImageIDs = Set(groups.flatMap { $0.images.map(\.id) })
        let remaining = images.filter { !exactImageIDs.contains($0.id) }

        let perceptualHashes: [(ImageFile, UInt64)] = await withTaskGroup(
            of: (ImageFile, UInt64)?.self
        ) { taskGroup in
            for image in remaining {
                taskGroup.addTask {
                    guard let hash = PerceptualHasher.dHash(for: image.url) else { return nil }
                    return (image, hash)
                }
            }
            var results: [(ImageFile, UInt64)] = []
            for await result in taskGroup {
                if let result { results.append(result) }
            }
            return results
        }

        let similarGroups = Self.clusterByHammingDistance(perceptualHashes, threshold: 10)
        groups.append(contentsOf: similarGroups)

        return groups.sorted { $0.wastedSpace > $1.wastedSpace }
    }

    // MARK: - Exact Hash

    private static func computeSHA256(for url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let digest = SHA256.hash(data: data)
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Perceptual Clustering

    private static func clusterByHammingDistance(
        _ hashes: [(ImageFile, UInt64)],
        threshold: Int
    ) -> [DuplicateGroup] {
        var visited = Set<UUID>()
        var groups: [DuplicateGroup] = []

        for i in 0..<hashes.count {
            guard !visited.contains(hashes[i].0.id) else { continue }
            var cluster: [ImageFile] = [hashes[i].0]
            var maxDistance = 0

            for j in (i + 1)..<hashes.count {
                guard !visited.contains(hashes[j].0.id) else { continue }
                let dist = PerceptualHasher.hammingDistance(hashes[i].1, hashes[j].1)
                if dist <= threshold {
                    cluster.append(hashes[j].0)
                    maxDistance = max(maxDistance, dist)
                    visited.insert(hashes[j].0.id)
                }
            }

            if cluster.count > 1 {
                visited.insert(hashes[i].0.id)
                let confidence = 1.0 - (Double(maxDistance) / 64.0)
                groups.append(DuplicateGroup(images: cluster, matchType: .similar(confidence: confidence)))
            }
        }

        return groups
    }
}
