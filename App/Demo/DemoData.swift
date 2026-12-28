import Domain

/// Datos de ejemplo para las capturas del CI (`-demo` al arrancar), inventados y con fechas recientes:
/// tres meses de entrenos, unos tres por semana, para que se vean el calendario, las gráficas y el
/// resumen del mes. Nunca se usan en el iPhone.
///
/// En Progreso, un ejercicio de cada clase: el Press Banca progresa; el Jalón está estancado a 68 kg
/// (el récord hace 7 semanas y 3 sesiones sin superarlo) y las Dominadas, con una sola sesión, aún no
/// tienen recorrido. La sesión de hace más de 3 meses es la de «Hace 3 meses» (#112). El récord del
/// Jalón queda fuera de las 6 semanas de las que sale el plan: el entreno de las capturas copia la
/// sesión del 21, así que su 1.ª serie sube y la última baja, y Progreso enseña qué cambió. El Press
/// Militar y el Peso Muerto ya no están en ninguna rutina.
enum DemoData {
    /// `extraExercises`: cuántos ejercicios más lleva el Día 1, sin historial.
    static func make(today: LocalDate, extraExercises: Int = 0) -> TrainingData {
        let extra = (0..<extraExercises).map { Exercise(id: ExerciseID("extra_\($0 + 1)"), name: "Ejercicio \($0 + 1)", group: .core) }
        return TrainingData(
            catalog: Catalog([
                Exercise(id: "press_banca", name: "Press Banca", group: .pecho, secondaryGroups: [.triceps, .hombros],
                         note: "Agarre en la segunda marca"),
                Exercise(id: "curl_biceps", name: "Curl Bíceps", group: .biceps),
                Exercise(id: "sentadilla", name: "Sentadilla", group: .cuadriceps, secondaryGroups: [.femoralGluteo]),
                Exercise(id: "jalon_al_pecho", name: "Jalón al pecho", group: .espalda, secondaryGroups: [.biceps]),
                Exercise(id: "dominadas", name: "Dominadas", group: .espalda),
                Exercise(id: "press_militar", name: "Press Militar", group: .hombros),
                Exercise(id: "peso_muerto", name: "Peso Muerto", group: .femoralGluteo),
            ] + extra),
            routines: [
                Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca", "curl_biceps", "jalon_al_pecho"] + extra.map(\.id)),
                Routine(id: "DIA2", name: "Full Body - Día 2", exerciseIDs: ["sentadilla", "dominadas"]),
                Routine(id: "DIA3", name: "Full Body - Día 3", exerciseIDs: ["press_banca", "sentadilla"]),
            ],
            history: (day1 + day2 + day3).map { workout in
                Session(date: today.adding(days: -workout.daysAgo), routineID: workout.routine, completed: true, logs: workout.logs)
            }.sortedChronologically()
        )
    }

    private struct Workout {
        let daysAgo: Int
        let routine: RoutineID
        let logs: [ExerciseLog]
    }

    private static func log(_ id: ExerciseID, _ series: Int, _ target: Int, _ actual: [Int?], _ weight: Double) -> ExerciseLog {
        ExerciseLog(exerciseID: id, series: series, targetReps: target, actualReps: actual, weight: weight)
    }

    private static let day1 = [
        Workout(daysAgo: 95, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 10, 8], 50), log("curl_biceps", 3, 12, [12, 10, 9], 12), log("jalon_al_pecho", 4, 10, [10, 10, 9, 8], 60),
        ]),
        Workout(daysAgo: 84, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 10, 9], 50), log("curl_biceps", 3, 12, [12, 11, 9], 12), log("jalon_al_pecho", 4, 10, [10, 10, 10, 9], 60),
        ]),
        Workout(daysAgo: 77, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 10, 10], 50), log("curl_biceps", 3, 12, [12, 12, 10], 12), log("jalon_al_pecho", 4, 10, [10, 9, 9, 8], 64),
        ]),
        Workout(daysAgo: 70, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [9, 9, 8], 52.5), log("curl_biceps", 3, 12, [12, 12, 12], 12), log("jalon_al_pecho", 4, 10, [10, 10, 9, 9], 64),
        ]),
        Workout(daysAgo: 63, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 9, 8], 52.5), log("curl_biceps", 3, 12, [11, 10, 9], 14), log("jalon_al_pecho", 4, 10, [10, 10, 10, 10], 64),
        ]),
        Workout(daysAgo: 49, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 10, 9], 52.5), log("curl_biceps", 3, 12, [12, 10, 10], 14), log("jalon_al_pecho", 4, 10, [11, 10, 10, 9], 68),
        ]),
        Workout(daysAgo: 21, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 10, 9], 55), log("curl_biceps", 3, 12, [12, 11, 10], 14), log("jalon_al_pecho", 4, 10, [12, 10, 9, 8], 68),
        ]),
        Workout(daysAgo: 14, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 10, 10], 57.5), log("curl_biceps", 3, 12, [12, 12, 10], 15), log("jalon_al_pecho", 4, 10, [11, 10, 9, 8], 68),
        ]),
        Workout(daysAgo: 7, routine: "DIA1", logs: [
            log("press_banca", 3, 10, [10, 10, 8], 60), log("curl_biceps", 3, 12, [12, 12, 12], 15), log("jalon_al_pecho", 4, 10, [12, 10, 9, 7], 68),
        ]),
    ]

    /// Uno por semana: la Sentadilla sube y, hasta el último, con Peso Muerto en vez de Dominadas.
    private static let day2 = [
        withDeadlift(daysAgo: 87, squat: 70, [8, 8, 7], deadlift: 80),
        withDeadlift(daysAgo: 80, squat: 70, [8, 8, 8], deadlift: 80),
        withDeadlift(daysAgo: 73, squat: 75, [8, 7, 7], deadlift: 80),
        withDeadlift(daysAgo: 66, squat: 75, [8, 8, 8], deadlift: 85),
        withDeadlift(daysAgo: 59, squat: 80, [8, 7, 6], deadlift: 85),
        withDeadlift(daysAgo: 52, squat: 80, [8, 8, 7], deadlift: 85),
        withDeadlift(daysAgo: 45, squat: 85, [8, 7, 7], deadlift: 90),
        withDeadlift(daysAgo: 38, squat: 85, [8, 8, 8], deadlift: 90),
        withDeadlift(daysAgo: 31, squat: 90, [8, 7, 6], deadlift: 90),
        withDeadlift(daysAgo: 24, squat: 90, [8, 8, 7], deadlift: 95),
        withDeadlift(daysAgo: 17, squat: 95, [8, 8, 7], deadlift: 95),
        Workout(daysAgo: 10, routine: "DIA2", logs: [
            log("sentadilla", 3, 8, [8, 8, 8], 100), log("dominadas", 4, 10, [10, 10, 9, 8], 0),
        ]),
    ]

    private static func withDeadlift(daysAgo: Int, squat: Double, _ reps: [Int?], deadlift: Double) -> Workout {
        Workout(daysAgo: daysAgo, routine: "DIA2", logs: [
            log("sentadilla", 3, 8, reps, squat), log("peso_muerto", 3, 8, [8, 8, 8], deadlift),
        ])
    }

    /// Uno por semana, más ligero que los otros dos; las primeras semanas, con Press Militar.
    private static let day3 = [
        light(daysAgo: 82, bench: 40, squat: 60, overhead: 25),
        light(daysAgo: 75, bench: 40, squat: 60, overhead: 25),
        light(daysAgo: 68, bench: 42.5, squat: 60, overhead: 27.5),
        light(daysAgo: 61, bench: 42.5, squat: 65, overhead: 27.5),
        light(daysAgo: 54, bench: 45, squat: 65),
        light(daysAgo: 47, bench: 45, squat: 65),
        light(daysAgo: 40, bench: 45, squat: 70),
        light(daysAgo: 33, bench: 47.5, squat: 70),
        light(daysAgo: 26, bench: 47.5, squat: 70),
        light(daysAgo: 19, bench: 50, squat: 75),
        light(daysAgo: 12, bench: 50, squat: 75),
    ]

    private static func light(daysAgo: Int, bench: Double, squat: Double, overhead: Double? = nil) -> Workout {
        Workout(daysAgo: daysAgo, routine: "DIA3", logs: [
            log("press_banca", 3, 10, [10, 10, 10], bench), log("sentadilla", 3, 8, [8, 8, 8], squat),
        ] + (overhead.map { [log("press_militar", 3, 10, [10, 9, 8], $0)] } ?? []))
    }
}
