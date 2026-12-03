import Domain

/// Datos de ejemplo para las capturas del CI (`-demo` al arrancar): el `db-test.json` de la PWA con
/// fechas recientes, para que se vean tiras de historial y récords, y en Progreso un ejercicio de
/// cada clase: el Jalón, estancado a 68 kg (el récord hace 7 semanas y 3 sesiones sin superarlo),
/// y una sesión de hace más de 3 meses para «Hace 3 meses» (#112). El récord queda fuera de las 6
/// semanas de las que sale el plan: el entreno de las capturas copia la sesión del 21, así que su
/// 1.ª serie sube y la última baja, y Progreso enseña qué cambió. Nunca se usan en el iPhone.
enum DemoData {
    static func make(today: LocalDate) -> TrainingData {
        func log(_ id: ExerciseID, _ series: Int, _ target: Int, _ actual: [Int?], _ weight: Double) -> ExerciseLog {
            ExerciseLog(exerciseID: id, series: series, targetReps: target, actualReps: actual, weight: weight)
        }
        return TrainingData(
            catalog: Catalog([
                Exercise(id: "press_banca", name: "Press Banca", group: .pecho),
                Exercise(id: "curl_biceps", name: "Curl Bíceps", group: .biceps),
                Exercise(id: "sentadilla", name: "Sentadilla", group: .cuadriceps),
                Exercise(id: "jalon_al_pecho", name: "Jalón al pecho", group: .espalda),
                Exercise(id: "dominadas", name: "Dominadas", group: .espalda),
            ]),
            routines: [
                Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: ["press_banca", "curl_biceps", "jalon_al_pecho"]),
                Routine(id: "DIA2", name: "Full Body - Día 2", exerciseIDs: ["sentadilla", "dominadas"]),
                Routine(id: "DIA3", name: "Full Body - Día 3", exerciseIDs: ["press_banca", "sentadilla"]),
            ],
            history: [
                Session(date: today.adding(days: -95), routineID: "DIA1", completed: true, logs: [
                    log("press_banca", 4, 10, [10, 10, 9, 8], 26), log("curl_biceps", 3, 12, [12, 10, 9], 12), log("jalon_al_pecho", 4, 10, [10, 10, 9, 8], 60),
                ]),
                Session(date: today.adding(days: -49), routineID: "DIA1", completed: true, logs: [
                    log("press_banca", 4, 10, [10, 10, 10, 9], 26), log("curl_biceps", 3, 12, [12, 10, 10], 14), log("jalon_al_pecho", 4, 10, [11, 10, 10, 9], 68),
                ]),
                Session(date: today.adding(days: -35), routineID: "DIA1", completed: true, logs: [
                    log("press_banca", 4, 11, [11, 11, 10, 10], 28),
                ]),
                Session(date: today.adding(days: -28), routineID: "DIA1", completed: true, logs: [
                    log("press_banca", 4, 12, [12, 11, 9, 8], 28),
                ]),
                Session(date: today.adding(days: -21), routineID: "DIA1", completed: true, logs: [
                    log("press_banca", 4, 12, [12, 12, 9, 8], 28), log("curl_biceps", 3, 12, [12, 11, 10], 14), log("jalon_al_pecho", 4, 10, [12, 10, 9, 8], 68),
                ]),
                Session(date: today.adding(days: -14), routineID: "DIA1", completed: true, logs: [
                    log("press_banca", 4, 9, [9, 8, 7, 8], 30), log("curl_biceps", 3, 12, [12, 12, 10], 15), log("jalon_al_pecho", 4, 10, [11, 10, 9, 8], 68),
                ]),
                Session(date: today.adding(days: -10), routineID: "DIA2", completed: true, logs: [
                    log("sentadilla", 3, 8, [8, 8, 8], 100), log("dominadas", 4, 10, [10, 10, 9, 8], 0),
                ]),
                Session(date: today.adding(days: -7), routineID: "DIA1", completed: true, logs: [
                    log("press_banca", 4, 9, [9, 9, 8, 8], 30), log("curl_biceps", 3, 12, [12, 12, 12], 15), log("jalon_al_pecho", 4, 10, [12, 10, 9, 7], 68),
                ]),
            ]
        )
    }
}
