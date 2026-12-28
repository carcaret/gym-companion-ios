import Adapters
import Domain
import Presentation
import SwiftUI

/// La actividad en vivo (#142) en una pantalla de muestra, con las mismas piezas que pinta la extensión: solo
/// sale con `-demo -actividad`. La pantalla de bloqueo de verdad no se deja capturar en el CI.
struct LiveActivityGallery: View {
    @Environment(\.look) private var look

    private struct Sample: Identifiable {
        let id: String
        let content: WorkoutActivityContent
        var restIsOver = false
    }

    private let samples: [Sample]

    init() {
        let now = SystemClock().now()
        func content(
            _ day: Int, _ name: String?, weight: Double = 60, reps: [Int?] = [10, 10, 8], skipped: Bool = false,
            workout: Duration? = .seconds(1421), rest: Duration? = nil
        ) -> WorkoutActivityContent {
            let log = ExerciseLog(exerciseID: "demo", series: reps.count, targetReps: 10, actualReps: reps, weight: weight, skipped: skipped)
            return WorkoutActivityContent(WorkoutGlance(
                date: SystemClock().today(), routineName: "Día \(day)", routineID: RoutineID("DIA\(day)"), routineOrder: [],
                exercise: name.map { WorkoutGlance.Exercise(name: $0, log: log) },
                times: WorkoutGlance.Times(workoutStartedAt: workout.map { now - $0 }, restStartedAt: rest.map { now - $0 })
            ))
        }
        samples = [
            Sample(id: "Descansando", content: content(1, "Press Banca", rest: .seconds(30))),
            Sample(id: "Descanso cumplido, nombre largo", content: content(2, "Jalón al pecho en polea alta con agarre neutro", weight: 52.5, reps: [12, 11, 10, 9, 8, 8], rest: .seconds(95))),
            Sample(id: "Descanso pasado, la app dormida", content: content(3, "Sentadilla", weight: 80, rest: .seconds(150)), restIsOver: true),
            Sample(id: "Todos cerrados, más de una hora", content: content(1, nil, workout: .seconds(6125))),
            Sample(id: "Sin saber cuándo empezó", content: content(2, "Curl de bíceps", weight: 0, workout: nil)),
        ]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(samples) { sample in
                    Text(verbatim: sample.id).scaledFont(13).foregroundStyle(Color(look.secondaryText))
                    WorkoutActivityView(content: sample.content, restIsOver: sample.restIsOver)
                        .background(Color(look.background), in: .rect(cornerRadius: CGFloat(look.cardRadius)))
                }
                ForEach(samples) { sample in
                    compactIsland(sample)
                    expandedIsland(sample)
                }
            }
            .padding(12)
        }
        // Que se distinga el borde de cada una.
        .background(Color(look.surface2))
        .preferredColorScheme(.dark)
    }

    // El negro es el del hueco de la cámara, no del aspecto.
    private func compactIsland(_ sample: Sample) -> some View {
        HStack {
            ActivityDay(content: sample.content)
            Spacer(minLength: 0)
            CompactActivityTime(content: sample.content, restIsOver: sample.restIsOver)
        }
        .padding(.horizontal, 12)
        .frame(width: 240, height: 37)
        .background(.black, in: .capsule)
    }

    private func expandedIsland(_ sample: Sample) -> some View {
        VStack(spacing: 8) {
            HStack {
                ActivityDay(content: sample.content)
                Spacer(minLength: 0)
                ActivityTime(content: sample.content, restIsOver: sample.restIsOver).scaledNumber(22)
            }
            ExpandedActivityView(content: sample.content, restIsOver: sample.restIsOver)
        }
        .padding(16)
        .background(.black, in: .rect(cornerRadius: 40))
    }
}
