import Presentation
import Testing

@Suite("Textos de la sincronización")
struct SyncTextTests {
    // Antes «Error 401 — verifica repo, PAT y rama»: sin código ni jerga, con los nombres de los
    // campos de los ajustes y qué hacer (repaso de la HIG, 2026-10-28).
    @Test("los errores de conexión dicen qué pasa y qué revisar, sin código ni jerga")
    func connectionError() {
        // Qué código de GitHub da cada uno lo prueba el adaptador (GitHubTrainingDataSourceTests).
        #expect(SyncText.tokenRejected == Notice("GitHub no acepta el token de acceso. Revisa el token, el repositorio y la rama.", .error))
        #expect(SyncText.remoteNotFound == Notice("GitHub no encuentra el repositorio, la rama o la ruta. Revísalos.", .error))
        #expect(SyncText.remoteFailed == Notice("GitHub ha respondido con un error. Prueba otra vez más tarde.", .error))
        for text in [SyncText.tokenRejected, SyncText.remoteNotFound, SyncText.remoteFailed].map(\.text) {
            #expect(!text.contains(where: \.isNumber) && !text.contains("PAT") && !text.contains("repo,"), "\(text)")
        }
    }

    // Antes «Subir local → GitHub», «Bajar GitHub → local» y «db.json» en el mensaje, como el
    // `confirm()` de la PWA (2026-10-27).
    @Test("el conflicto y la descarga dicen qué datos se quedan, sin flechas ni nombres de fichero")
    func choices() {
        #expect(SyncText.keepLocalLabel == "Usar los de este iPhone")
        #expect(SyncText.keepRemoteLabel == "Usar los de GitHub")
        #expect(!SyncText.conflictMessage.contains("db.json"))
        #expect(SyncText.downloadConfirm == "Sustituir")
        #expect(!SyncText.downloadWarning.contains("¿Continuar?"))
    }

    // Revisión del 2026-12-05: «Al día» solo tras bajar o subir de verdad; si no se pudo comparar
    // con GitHub, lo dice.
    @Test("configurada pero sin haber podido comparar con GitHub, no dice que está sincronizada")
    func unverified() {
        #expect(SyncText.unverifiedStatus == "Sin comprobar con GitHub")
        #expect(SyncText.unverifiedStatus != SyncText.synced.text)
    }

    // Revisión del 2026-12-05: «Usar los de este iPhone» que vuelve a chocar con la versión recién
    // leída no es otra versión: GitHub no deja escribir ahí (una rama protegida).
    @Test("si GitHub no deja guardar en la rama, lo dice, qué revisar y que no se pierde nada")
    func writeRejected() {
        #expect(SyncText.writeRejected == Notice(
            "GitHub no deja guardar en esa rama. Revisa que no esté protegida o elige otra. Los datos de este iPhone no se pierden.", .error))
        #expect(!SyncText.writeRejected.text.contains(where: \.isNumber) && !SyncText.writeRejected.text.contains("db.json"))
    }

    @Test("los fallos se avisan como error y los éxitos como éxito")
    func kinds() {
        #expect(SyncText.uploadFailed.kind == .error)
        #expect(SyncText.downloadFailed.kind == .error)
        #expect(SyncText.offline.kind == .error)
        #expect(SyncText.configureFailed.kind == .error)
        #expect(SyncText.uploaded.kind == .success)
        #expect(SyncText.remoteApplied.kind == .success)
        #expect(SyncText.notConfigured.kind == .warning)
    }

    @Test("en el menú de la nube, lo que abre otra pantalla lleva «…»")
    func ellipsis() {
        #expect(SyncText.configureLabel.hasSuffix("…"))
        #expect(SyncText.resolveConflictLabel.hasSuffix("…"))
        #expect(SyncText.settingsLabel.hasSuffix("…"))
        #expect(!SyncText.syncNowLabel.hasSuffix("…"))
    }
}
