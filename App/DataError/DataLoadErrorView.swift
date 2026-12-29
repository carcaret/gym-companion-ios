import Presentation
import SwiftUI
import ViewModels

/// Los datos del iPhone no se pueden leer: en lugar de las pestañas, lo dice y ofrece reintentar y,
/// con GitHub configurado, sustituirlos por los de GitHub, que se confirma antes (el fichero
/// estropeado se pierde).
struct DataLoadErrorView: View {
    @Environment(\.look) private var look
    let model: AppModel
    let sync: SyncModel
    @State private var isWorking = false
    @State private var isDownloadConfirmationPresented = false

    var body: some View {
        ContentUnavailableView {
            Label(DataErrorText.loadTitle, systemImage: "exclamationmark.triangle")
        } description: {
            Text(DataErrorText.loadMessage)
        } actions: {
            // Lo más probable es reintentar: destacado, como la acción principal de las píldoras.
            Button(DataErrorText.retry) { run { await model.start() } }
                .buttonStyle(.pill)
                .accessibilityIdentifier(AccessibilityID.dataRetry)
            if sync.offersDownload {
                Button(SettingsText.download, role: .destructive) { isDownloadConfirmationPresented = true }
                    .accessibilityIdentifier(AccessibilityID.dataDownload)
                    .downloadDialog(isPresented: $isDownloadConfirmationPresented) { run { await sync.download() } }
            }
            if isWorking { ProgressView() }
        }
        .disabled(isWorking)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(look.background))
    }

    private func run(_ work: @escaping () async -> Void) {
        isWorking = true
        Task {
            await work()
            isWorking = false
        }
    }
}
