import ActivityKit
import Presentation
import SwiftUI
import WidgetKit

/// La extensión de la app: solo la actividad en vivo del entreno, en la pantalla de bloqueo y en la Dynamic
/// Island (#142). Aquí se coloca; las piezas son de `App/Shared/LiveActivity`, y lo que dicen llega hecho
/// de la app (`WorkoutActivityContent`).
@main
struct GymWidgets: WidgetBundle {
    var body: some Widget {
        WorkoutLiveActivity()
    }
}

struct WorkoutLiveActivity: Widget {
    private let look = Look.inUse

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            WorkoutActivityView(content: context.state, restIsOver: context.isStale)
                .activityBackgroundTint(Color(look.background))
                .activitySystemActionForegroundColor(Color(look.text))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    ActivityDay(content: context.state).padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ActivityTime(content: context.state, restIsOver: context.isStale)
                        .scaledNumber(22)
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ExpandedActivityView(content: context.state, restIsOver: context.isStale)
                }
            } compactLeading: {
                ActivityDay(content: context.state)
            } compactTrailing: {
                CompactActivityTime(content: context.state, restIsOver: context.isStale)
            } minimal: {
                ActivitySymbol(content: context.state)
            }
            .keylineTint(Color(look.color(context.state.day)))
        }
    }
}
