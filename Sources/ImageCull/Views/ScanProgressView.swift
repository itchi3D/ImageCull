import SwiftUI

struct ScanProgressView: View {
    @EnvironmentObject var appState: AppState
    let progress: Double
    let label: String

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            ProgressView(value: progress)
                .progressViewStyle(.linear)
                .frame(width: 320)

            Text(label)
                .font(.headline)
                .foregroundStyle(.secondary)

            Text("\(Int(progress * 100))%")
                .font(.caption)
                .foregroundStyle(.tertiary)

            Button("Cancel") {
                appState.cancelScan()
            }
            .buttonStyle(.bordered)
            .keyboardShortcut(.cancelAction)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
