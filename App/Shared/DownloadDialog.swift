import Presentation
import SwiftUI

extension View {
    /// La pregunta antes de sustituir los datos del iPhone por los de GitHub (Ajustes y los datos que no se
    /// pueden leer). Va colgada del botón: en iOS 26 sale como globo que apunta a su vista.
    func downloadDialog(isPresented: Binding<Bool>, download: @escaping @MainActor () -> Void) -> some View {
        confirmationDialog(SyncText.downloadTitle, isPresented: isPresented, titleVisibility: .visible) {
            Button(SyncText.downloadConfirm, role: .destructive, action: download)
            Button(FormText.cancel, role: .cancel) {}
        } message: {
            Text(SyncText.downloadWarning)
        }
    }
}
