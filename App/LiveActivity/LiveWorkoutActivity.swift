import ActivityKit
import Application
import Domain
import os
import Presentation

/// La actividad en vivo del entreno (ActivityKit). Solo la actualiza la app: la cuenta gratuita de Apple no
/// da notificaciones push. Vive aquí y no en `AppleAdapters` porque sus atributos los comparte la extensión.
@MainActor
final class LiveWorkoutActivity: WorkoutActivity {
    private static let logger = Logger(subsystem: "com.carcaret.gymcompanion", category: "actividad")
    /// La última que enseñó la app, para saber si la quitó el usuario; `nil` cuando la quita la app.
    private var last: Activity<WorkoutActivityAttributes>?

    var shown: ShownWorkoutActivity? {
        guard let activity = Activity<WorkoutActivityAttributes>.activities.first(where: Self.isVisible),
              let date = LocalDate(iso: activity.attributes.date) else { return nil }
        return ShownWorkoutActivity(date: date, times: activity.content.state.times)
    }

    func show(_ glance: WorkoutGlance?) async {
        var isShown = false
        for activity in Activity<WorkoutActivityAttributes>.activities {
            if let glance, !isShown, Self.isVisible(activity), activity.attributes.date == glance.date.iso {
                await Self.update(activity.id, glance)
                last = activity
                isShown = true
            } else {
                await Self.end(activity.id)
            }
        }
        guard let glance else {
            last = nil
            return
        }
        if !isShown, !wasDismissed(date: glance.date.iso) { create(glance) }
    }

    // `Activity` no es `Sendable` y sus `update` y `end` van fuera del actor principal: la de `show` no se
    // les puede pasar (no compila en Swift 6), así que aquí se busca otra vez por su identificador.

    private nonisolated static func update(_ id: String, _ glance: WorkoutGlance) async {
        for activity in Activity<WorkoutActivityAttributes>.activities where activity.id == id {
            await activity.update(content(glance))
        }
    }

    private nonisolated static func end(_ id: String) async {
        for activity in Activity<WorkoutActivityAttributes>.activities where activity.id == id {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// Si el usuario la ha quitado deslizando: no se le vuelve a poner durante ese entreno. La que quita iOS a
    /// las 8 horas queda en `ended`, y esa sí se crea otra vez.
    private func wasDismissed(date: String) -> Bool {
        last?.attributes.date == date && last?.activityState == .dismissed
    }

    private func create(_ glance: WorkoutGlance) {
        do {
            last = try Activity.request(attributes: WorkoutActivityAttributes(date: glance.date.iso), content: Self.content(glance), pushType: nil)
            Self.logger.notice("Creada")
        } catch {
            // En segundo plano, o con las actividades en vivo desactivadas en Ajustes.
            Self.logger.notice("iOS no ha dejado crearla: \(String(describing: error), privacy: .public)")
        }
    }

    /// Al cumplirse `restEnds`, iOS vuelve a pintarla sin que la app haga nada, y la extensión lo ve en
    /// `isStale`: el descanso se va a los 2:30 aunque la app esté dormida.
    private nonisolated static func content(_ glance: WorkoutGlance) -> ActivityContent<WorkoutActivityContent> {
        let content = WorkoutActivityContent(glance)
        return ActivityContent(state: content, staleDate: content.restEnds)
    }

    /// Las que quitó el usuario, o iOS a las 8 horas, siguen un rato en la lista.
    private nonisolated static func isVisible(_ activity: Activity<WorkoutActivityAttributes>) -> Bool {
        activity.activityState == .active || activity.activityState == .stale
    }
}
