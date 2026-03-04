import Foundation

enum FileAction {
    case moveToTrash(URL)
    case move(URL, to: URL)
    case copy(URL, to: URL)
}

actor FileOrganizer {
    func execute(_ action: FileAction) throws {
        switch action {
        case .moveToTrash(let url):
            var resultURL: NSURL?
            try FileManager.default.trashItem(at: url, resultingItemURL: &resultURL)

        case .move(let source, let destination):
            try FileManager.default.moveItem(at: source, to: destination)

        case .copy(let source, let destination):
            try FileManager.default.copyItem(at: source, to: destination)
        }
    }

    func executeAll(_ actions: [FileAction]) -> [Error] {
        actions.compactMap { action in
            do { try execute(action); return nil }
            catch { return error }
        }
    }
}
