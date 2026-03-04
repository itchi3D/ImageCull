import SwiftUI

struct ImageCullApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 900, minHeight: 600)
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Open Folder...") {
                    appState.openFolderPicker()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
        }
    }
}
