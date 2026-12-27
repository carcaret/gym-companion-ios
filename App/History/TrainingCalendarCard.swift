import Domain
import Presentation
import SwiftUI
import ViewModels

/// El calendario del Historial, por mes o por año. Se pasa de uno a otro con las flechas o deslizando.
/// Es su propia vista para que pasar de mes no vuelva a montar la lista de sesiones.
struct TrainingCalendarCard: View {
    @Environment(\.look) private var look
    let model: HistoryModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                spanButton(.month, HistoryText.monthSpan)
                spanButton(.year, HistoryText.yearSpan)
            }
            navigation
            // Sin animar: la fila de una `List` no anima bien su cambio de alto (2026-10-27).
            switch model.calendarSpan {
            case .month: MonthCalendar(weeks: model.calendarWeeks, open: { model.open($0) })
            case .year: YearCalendar(weeks: model.calendarWeeks, months: model.yearMonths, show: { model.showMonth($0) })
            }
            CalendarLegend(items: model.legend)
        }
        .card(padding: 12)
        .contentShape(.rect)
        // La fila no tiene acciones de deslizar, así que no se pisa con borrar una sesión, y la entrada
        // de la pestaña no tiene a dónde volver.
        .gesture(SwipeGesture(direction: .left) { model.showNext() })
        .gesture(SwipeGesture(direction: .right) { model.showPrevious() })
    }

    private func spanButton(_ span: HistoryModel.CalendarSpan, _ title: String) -> some View {
        let isSelected = model.calendarSpan == span
        return Button(title) { model.calendarSpan = span }
            .buttonStyle(.dayPill(.small(isProminent: isSelected), nil))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityIdentifier(AccessibilityID.calendarSpan(span.rawValue))
    }

    private var navigation: some View {
        HStack(spacing: 0) {
            Text(model.calendarTitle)
                .scaledFont(17, .semibold)
                .foregroundStyle(Color(look.text))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)
                .accessibilityValue(model.calendarWorkouts)
                .accessibilityIdentifier(AccessibilityID.calendarTitle)
            arrow("chevron.left", label: isYear ? HistoryText.previousYear : HistoryText.previousMonth,
                  isEnabled: model.canShowPrevious) { model.showPrevious() }
                .accessibilityIdentifier(AccessibilityID.calendarPrevious)
            arrow("chevron.right", label: isYear ? HistoryText.nextYear : HistoryText.nextMonth,
                  isEnabled: model.canShowNext) { model.showNext() }
                .accessibilityIdentifier(AccessibilityID.calendarNext)
        }
    }

    private var isYear: Bool { model.calendarSpan == .year }

    private func arrow(_ symbol: String, label: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .scaledFont(17, .semibold)
                .foregroundStyle(Color(look.text).opacity(isEnabled ? 1 : CalendarMetrics.disabledOpacity))
                .frame(minWidth: TouchTarget.minimum, minHeight: TouchTarget.minimum)
                .contentShape(.rect)
        }
        .buttonStyle(DimmedButtonStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }
}

private enum CalendarMetrics {
    /// Lo que no se puede tocar: el mes que aún no ha llegado, la flecha del final.
    static let disabledOpacity = 0.35
}

/// Un mes: cada día entrenado, relleno del color de su rutina, se toca y abre su sesión. VoiceOver
/// solo recorre esos.
private struct MonthCalendar: View {
    @Environment(\.look) private var look
    let weeks: [[HistoryModel.DayCell?]]
    let open: (LocalDate) -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(HistoryText.weekdayInitials, id: \.self) { initial in
                    Text(initial)
                        .scaledFont(12)
                        .foregroundStyle(Color(look.secondaryText))
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, 4)
            .accessibilityHidden(true)
            ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                HStack(spacing: 0) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                        cell(day)
                            .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cell(_ day: HistoryModel.DayCell?) -> some View {
        if let day {
            if let label = day.trainedLabel {
                Button { open(day.date) } label: {
                    CalendarDayView(day: day)
                        .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum)
                        .contentShape(.rect)
                }
                .buttonStyle(DimmedButtonStyle())
                .accessibilityLabel(label)
                .accessibilityValue(day.isToday ? HistoryText.today : "")
                .accessibilityIdentifier(AccessibilityID.calendarDay(day.date.iso))
            } else {
                CalendarDayView(day: day).accessibilityHidden(true)
            }
        } else {
            Color.clear.frame(height: TouchTarget.minimum).accessibilityHidden(true)
        }
    }
}

/// El número de un día en su círculo. Hoy, con un anillo, esté entrenado o no.
private struct CalendarDayView: View {
    @Environment(\.look) private var look
    let day: HistoryModel.DayCell

    var body: some View {
        let tones = look.trainedDay(day.tint)
        Text(day.number)
            .scaledNumber(16, day.isTrained ? .bold : .medium)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(Color(day.isTrained ? tones.text : look.secondaryText))
            .frame(width: 40, height: 40)
            .background {
                if day.isTrained {
                    // Con hueco para el anillo: encima del relleno no se vería.
                    Circle().fill(Color(tones.background)).padding(day.isToday ? 4 : 0)
                }
            }
            .overlay {
                if day.isToday { Circle().strokeBorder(Color(look.text), lineWidth: 2) }
            }
    }
}

/// El año: la rejilla de semanas, para mirar (sus celdas son más pequeñas que un dedo), y sus meses,
/// que se tocan para pasar a ellos y es lo que lee VoiceOver.
private struct YearCalendar: View {
    @Environment(\.look) private var look
    let weeks: [[HistoryModel.DayCell?]]
    let months: [HistoryModel.MonthCell]
    let show: (YearMonth) -> Void

    private static let columns = Array(repeating: GridItem(.flexible(minimum: TouchTarget.minimum), spacing: 0), count: 6)

    var body: some View {
        VStack(spacing: 8) {
            grid
            LazyVGrid(columns: Self.columns, spacing: 0) {
                ForEach(months) { month in button(month) }
            }
        }
    }

    /// Una columna por semana y una fila por día, de lunes a domingo. Un solo dibujo: son 365 celdas.
    private var grid: some View {
        Canvas { context, size in
            let side = size.width / CGFloat(max(weeks.count, 1))
            for (column, week) in weeks.enumerated() {
                for (row, day) in week.enumerated() {
                    guard let day else { continue }
                    let cell = CGRect(x: CGFloat(column) * side, y: CGFloat(row) * side, width: side, height: side)
                    context.fill(Path(ellipseIn: cell.insetBy(dx: side * 0.1, dy: side * 0.1)), with: .color(color(of: day)))
                }
            }
        }
        .aspectRatio(CGFloat(max(weeks.count, 1)) / 7, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func color(of day: HistoryModel.DayCell) -> Color {
        day.isTrained ? Color(look.trainedDay(day.tint).background) : Color(look.untrainedDay)
    }

    private func button(_ month: HistoryModel.MonthCell) -> some View {
        Button { show(month.month) } label: {
            VStack(spacing: 0) {
                Text(month.title).scaledFont(13).foregroundStyle(Color(look.secondaryText))
                Text(month.count).scaledNumber(15, .semibold).foregroundStyle(Color(look.text))
            }
            .lineLimit(1)
            .opacity(month.isAvailable ? 1 : CalendarMetrics.disabledOpacity)
            .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum)
            .contentShape(.rect)
        }
        .buttonStyle(DimmedButtonStyle())
        .disabled(!month.isAvailable)
        .accessibilityLabel(month.label)
        .accessibilityIdentifier(AccessibilityID.calendarMonth(month.month.month))
    }
}

/// El color de cada rutina. En una línea y, con la letra grande, en varias. Los días ya dicen su rutina
/// a VoiceOver.
private struct CalendarLegend: View {
    @Environment(\.look) private var look
    let items: [HistoryModel.LegendItem]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) { labels }
            VStack(alignment: .leading, spacing: 4) { labels }
        }
        .padding(.horizontal, 4)
        .accessibilityHidden(true)
    }

    private var labels: some View {
        ForEach(items) { item in
            HStack(spacing: 5) {
                Circle().fill(Color(look.trainedDay(item.tint).background)).frame(width: 10, height: 10)
                Text(item.name).scaledFont(13).foregroundStyle(Color(look.secondaryText)).lineLimit(1)
            }
        }
    }
}
