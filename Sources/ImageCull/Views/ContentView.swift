import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        Group {
            switch appState.scanningState {
            case .idle:
                WelcomeView()
            case .scanning(let progress):
                ScanProgressView(progress: progress, label: "Scanning images…")
            case .analyzing:
                ScanProgressView(progress: 1.0, label: "Analyzing duplicates…")
            case .complete:
                ResultsView()
            case .error(let message):
                ErrorView(message: message)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: appState.scanningState)
    }
}
