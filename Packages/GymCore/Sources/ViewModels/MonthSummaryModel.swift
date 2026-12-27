import Application
import Domain
import Observation
import Presentation

/// El resumen de un mes, en su pantalla (`AppRoute.month`) y en la tarjeta de Progreso: de momento, el
/// mes y sus entrenos (#139).
@MainActor
@Observable
public final class MonthSummaryModel {
    /// El mes elegido; `nil`, el que toca enseñar hoy (la tarjeta).
    private var chosen: YearMonth?
    private let app: AppModel
    private let clock: any Clock

    public init(month: YearMonth? = nil, app: AppModel, clock: any Clock) {
        chosen = month
        self.app = app
        self.clock = clock
    }

    public var month: YearMonth { chosen ?? app.current.summaryMonth(on: clock.today()) }

    public var title: String { MonthSummaryText.month(month) }
    /// "13 entrenos".
    public var workouts: String { MonthSummaryText.workouts(summary.workouts) }

    private var summary: MonthSummary { app.current.monthSummary(month, today: clock.today()) }
}
