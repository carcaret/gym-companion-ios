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

    var shown: ShownWorkoutActivity? {
        guard let activity = Activity<WorkoutActivityAttributes>.activities.first(where: Self.isVisible),
              let date = LocalDate(iso: activity.attributes.date) else { return nil }
        return ShownWorkoutActivity(date: date, times: activity.content.state.times)
    }

    func show(_ glance: WorkoutGlance?) async {
        var isShown = false
        for activity in Activity<WorkoutActivityAttributes>.activities {
            if let glance, !isShown, Self.isVisible(activity), activity.attributes.date == glance.date.iso {
                await activity.update(Self.content(glance))
                isShown = true
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        if let glance, !isShown { create(glance) }
    }

    private func create(_ glance: WorkoutGlance) {
        do {
            _ = try Activity.request(attributes: WorkoutActivityAttributes(date: glance.date.iso), content: Self.content(glance), pushType: nil)
            Self.logger.notice("Creada")
        } catch {
            // En segundo plano, o con las actividades en vivo desactivadas en Ajustes.
            Self.logger.notice("iOS no ha dejado crearla: \(String(describing: error), privacy: .public)")
        }
    }

    /// Al cumplirse `restEnds`, iOS vuelve a pintarla sin que la app haga nada, y la extensión lo ve en
    /// `isStale`: el descanso se va a los 2:30 aunque la app esté dormida.
    private static func content(_ glance: WorkoutGlance) -> ActivityContent<WorkoutActivityContent> {
        let content = WorkoutActivityContent(glance)
        return ActivityContent(state: content, staleDate: content.restEnds)
    }

    /// Las que quitó el usuario, o iOS a las 8 horas, siguen un rato en la lista.
    private nonisolated static func isVisible(_ activity: Activity<WorkoutActivityAttributes>) -> Bool {
        activity.activityState == .active || activity.activityState == .stale
    }
}
