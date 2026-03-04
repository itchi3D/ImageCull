import Foundation

enum FileAction: Sendable {
    case moveToTrash(URL)
    case move(URL, to: URL)
    case copy(URL, to: URL)
}

actor FileOrganizer {
    func execute(_ action: FileAction) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    switch action {
                    case .moveToTrash(let url):
                        var resultURL: NSURL?
                        try FileManager.default.trashItem(at: url, resultingItemURL: &resultURL)
                    case .move(let source, let destination):
                        try FileManager.default.moveItem(at: source, to: destination)
                    case .copy(let source, let destination):
                        try FileManager.default.copyItem(at: source, to: destination)
                    }
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func executeAll(_ actions: [FileAction]) async -> [Error] {
        var errors: [Error] = []
        for action in actions {
            do { try await execute(action) }
            catch { errors.append(error) }
        }
        return errors
    }
}
