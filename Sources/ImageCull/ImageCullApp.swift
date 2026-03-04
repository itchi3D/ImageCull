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

            CommandMenu("Navigate") {
                Button("Previous Group") {
                    appState.selectPreviousGroup()
                }
                .keyboardShortcut(.upArrow, modifiers: .command)

                Button("Next Group") {
                    appState.selectNextGroup()
                }
                .keyboardShortcut(.downArrow, modifiers: .command)

                Divider()

                Button("Previous Image") {
                    appState.focusPreviousImage()
                }
                .keyboardShortcut(.leftArrow, modifiers: [])

                Button("Next Image") {
                    appState.focusNextImage()
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
            }

            CommandMenu("Actions") {
                Button("Delete Focused Image") {
                    appState.deleteFocusedImage()
                }
                .keyboardShortcut(.delete, modifiers: [])
                .disabled(appState.focusedImage == nil)

                Button("Toggle Mark for Deletion") {
                    if let image = appState.focusedImage,
                       let groupId = appState.selectedGroup?.id {
                        appState.toggleMarkForDeletion(image, in: groupId)
                    }
                }
                .keyboardShortcut(.space, modifiers: [])
                .disabled(appState.focusedImage == nil)

                Divider()

                Button("Auto-Select Duplicates in Group") {
                    if let groupId = appState.selectedGroup?.id {
                        appState.autoMarkDuplicates(in: groupId)
                    }
                }
                .keyboardShortcut("a", modifiers: [.command, .shift])
                .disabled(appState.selectedGroup == nil)

                Button("Delete All Marked") {
                    appState.deleteAllMarked()
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(appState.duplicateGroups.allSatisfy { $0.markedForDeletion.isEmpty })
            }
        }
    }
}
