import ActivityKit
import Presentation

/// La actividad en vivo de un entreno, compartida por la app, que la crea y la pone al día, y la extensión
/// (`Widgets/`), que la pinta.
struct WorkoutActivityAttributes: ActivityAttributes {
    typealias ContentState = WorkoutActivityContent

    /// El día del entreno (`LocalDate.iso`): con otro, la actividad es otra.
    let date: String
}
