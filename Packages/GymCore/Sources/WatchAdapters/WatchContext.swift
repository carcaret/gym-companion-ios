/// Las claves de lo que viaja por WatchConnectivity: en el `applicationContext`, lo que enseña el
/// reloj (en el formato de `WatchSnapshotCoding`); en un `userInfo`, el día cuyo entreno tiene que
/// borrar el reloj de Salud ("2026-10-30"); y del reloj al iPhone, en un mensaje o un `userInfo`,
/// el día del entreno terminado en el reloj, o el día y la rutina del empezado en el reloj. En los dos
/// sentidos, solo en un mensaje, un cambio del descanso (en el formato de `RestChangeCoding`). Y del reloj
/// al iPhone, también solo en un mensaje, el ejercicio en el que se está y el día del entreno; y, en un
/// mensaje o un `userInfo`, las reps cambiadas allí (en el formato de `RepsChangeCoding`).
enum WatchContext {
    static let snapshotKey = "snapshot"
    static let deleteWorkoutsKey = "deleteWorkoutsOn"
    static let finishWorkoutKey = "finishWorkoutOn"
    static let startWorkoutKey = "startWorkoutOn"
    static let startRoutineKey = "startRoutine"
    static let restKey = "rest"
    static let exerciseKey = "exercise"
    static let exerciseDayKey = "exerciseOn"
    static let repsKey = "reps"
}
