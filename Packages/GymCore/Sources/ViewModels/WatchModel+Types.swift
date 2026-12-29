import Domain
import Presentation

extension WatchModel {
    public enum Screen: Hashable, Sendable {
        /// Sin entreno que enseñar: el porqué.
        case message(String)
        /// Sin entreno en curso: las rutinas para empezarlo aquí.
        case routines([RoutineRow])
        /// Hay entreno en el iPhone y el reloj aún no lo mide.
        case ready(Ready)
        /// Midiendo: las tres páginas (`Tab`).
        case workout
        case summary(Summary)
    }

    /// Las páginas mientras se mide, de izquierda a derecha.
    public enum Tab: Hashable, Sendable {
        case controls, workout, music
    }

    /// Una rutina de la lista, con su color (el de la tarjeta del iPhone).
    public struct RoutineRow: Hashable, Sendable, Identifiable {
        public let id: RoutineID
        public let name: String
        public let tint: RoutineTint?
        /// "Te toca · 7 ejercicios" o "Hace 5 días"; `nil`, de un iPhone con la app de antes.
        public let detail: String?
        /// La que toca: se ve primera y grande.
        public let isDue: Bool

        public init(id: RoutineID, name: String, tint: RoutineTint?, detail: String? = nil, isDue: Bool = false) {
            self.id = id
            self.name = name
            self.tint = tint
            self.detail = detail
            self.isDue = isDue
        }
    }

    /// Sustituir el entreno de hoy, ya terminado, por el que se empieza.
    public struct ReplacePrompt: Hashable, Sendable {
        public let title: String
        public let message: String

        public init(title: String, message: String) {
            self.title = title
            self.message = message
        }
    }

    public struct Ready: Hashable, Sendable {
        public let routine: String
        /// "7 ejercicios".
        public let detail: String
        /// Por qué no se ha podido empezar la última vez.
        public let error: String?
        /// Pidiendo permiso o arrancando la sesión: el botón no se puede volver a pulsar.
        public let isStarting: Bool
        /// El color de la rutina; sin él, el del texto.
        public let tint: RoutineTint?

        public init(routine: String, detail: String, error: String?, isStarting: Bool, tint: RoutineTint? = nil) {
            self.routine = routine
            self.detail = detail
            self.error = error
            self.isStarting = isStarting
            self.tint = tint
        }
    }

    public struct Exercise: Hashable, Sendable, Identifiable {
        public let id: Int
        /// Cuál es en el iPhone; `nil` con un iPhone con la app de antes.
        let exerciseID: ExerciseID?
        public let name: String
        /// "2/6".
        public let position: String
        /// El peso de hoy: "62,5 kg" o "Peso corporal".
        public let weight: String
        /// Junto al peso: "11·11·10·8", las reps de hoy (`WatchText.planReps`).
        public let planReps: String
        /// Las mismas, una por casilla.
        public let seriesReps: [String]
        /// "62,5 kg · 11·11·10·8": en una línea, descansando y en la lista.
        public let summary: String
        /// "10·10·9": las de la última, si es otra sesión y del peso de hoy.
        public let lastReps: String?
        /// Saltado hoy: se pinta atenuado.
        public let isSkipped: Bool
        /// "Saltado", encima del peso: no basta con que se vea más apagado.
        public let status: String?
        /// "Primera vez", si nunca se ha hecho.
        public let firstTime: String?
        // Lo que lee VoiceOver donde se ven la posición, las casillas y «Última».
        public let spokenPosition: String
        public let spokenReps: String
        public let spokenLastReps: String?
        /// Las series cuyas reps se pueden cambiar aquí, como las dice VoiceOver: todas, o ninguna si está
        /// saltado o el iPhone tiene la app de antes.
        public let editableSeries: [String]
    }

    /// El dial que cambia las reps de una serie.
    public struct RepsDial: Hashable, Sendable {
        public let exercise: String
        /// "Serie 2 de 4 · antes 10".
        public let series: String
        public let reps: Int
        public let hasPrevious: Bool
        public let hasNext: Bool
    }

    public enum RestPhase: Hashable, Sendable {
        case idle, resting, overdue
    }

    /// El tiempo del entreno y el descanso, en este momento.
    public struct Time: Hashable, Sendable {
        public let elapsed: String
        public let rest: String
        public let restLabel: String
        /// Lo que dice VoiceOver que hace tocarlo.
        public let restHint: String
        public let restPhase: RestPhase
        /// Cuánto se lleva del descanso hasta cumplirlo, de 0 a 1.
        public let restProgress: Double
    }

    public struct Metrics: Hashable, Sendable {
        public let heartRate: String
        public let activeEnergy: String
        public let totalEnergy: String

        public init(heartRate: String, activeEnergy: String, totalEnergy: String) {
            self.heartRate = heartRate
            self.activeEnergy = activeEnergy
            self.totalEnergy = totalEnergy
        }

        init(_ metrics: WorkoutMetrics) {
            self.init(heartRate: WatchText.heartRate(metrics.heartRate), activeEnergy: WatchText.energy(metrics.activeEnergy),
                      totalEnergy: WatchText.energy(metrics.totalEnergy))
        }
    }

    /// El entreno que se termina, como se dice en el resumen.
    struct FinishedWorkout: Hashable {
        let routineName: String
        let tint: RoutineTint?
        let records: Int
    }

    public struct Summary: Hashable, Sendable {
        /// "Día 1"; `nil` si se midió sin llegar a recibir el entreno del iPhone.
        public let routine: String?
        /// El color de la rutina; sin él, el del texto.
        public let tint: RoutineTint?
        public let duration: String
        /// "412 kcal · 118 ppm".
        public let measured: String
        /// "3 récords"; sin ninguno, nada.
        public let records: String?

        public init(routine: String?, tint: RoutineTint?, duration: String, measured: String, records: String?) {
            self.routine = routine
            self.tint = tint
            self.duration = duration
            self.measured = measured
            self.records = records
        }

        init(_ summary: WorkoutSummary, of workout: FinishedWorkout?) {
            self.init(routine: workout.map { RoutineText.shortName($0.routineName) }, tint: workout?.tint,
                      duration: WatchText.duration(summary.duration), measured: WatchText.measured(summary),
                      records: workout.flatMap { HistoryText.records($0.records) })
        }
    }
}
