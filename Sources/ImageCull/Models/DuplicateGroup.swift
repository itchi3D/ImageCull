import Foundation

struct DuplicateGroup: Identifiable, Hashable {
    static func == (lhs: DuplicateGroup, rhs: DuplicateGroup) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    let id: UUID
    let matchType: MatchType
    var images: [ImageFile]
    var markedForDeletion: Set<UUID>

    enum MatchType: Equatable {
        case exact
        case similar(confidence: Double)

        var description: String {
            switch self {
            case .exact: return "Exact Duplicate"
            case .similar(let c): return String(format: "%.0f%% Similar", c * 100)
            }
        }

        var iconName: String {
            switch self {
            case .exact: return "equal.circle.fill"
            case .similar: return "circle.grid.2x2.fill"
            }
        }
    }

    init(images: [ImageFile], matchType: MatchType) {
        self.id = UUID()
        self.images = images
        self.matchType = matchType
        self.markedForDeletion = []
    }

    /// The image most likely to keep (largest file, or newest if same size)
    var suggestedKeep: ImageFile? {
        images.max {
            if $0.fileSize != $1.fileSize { return $0.fileSize < $1.fileSize }
            return ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast)
        }
    }

    var totalSize: Int64 { images.reduce(0) { $0 + $1.fileSize } }

    var wastedSpace: Int64 {
        guard let largest = images.max(by: { $0.fileSize < $1.fileSize }) else { return 0 }
        return totalSize - largest.fileSize
    }
}
