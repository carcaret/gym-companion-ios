import Domain
import Presentation

extension TodayModel {
    public enum Stage: Hashable, Sendable {
        /// Entrenar, en el día que toca.
        case selector
        /// Entrenar, en el día elegido.
        case day(RoutineID)
        case active
    }

    /// Lo que dice la cabecera del entreno en curso, sin el tiempo.
    public struct WorkoutHeader: Hashable, Sendable {
        public let title: String
        public let day: RoutineTint?
        public let exercises: Int
        public let hasRecord: Bool
    }

    /// Empezar con el entreno de hoy ya terminado: el `db.json` guarda uno por día, así que el
    /// nuevo lo sustituye. Se confirma antes.
    public struct ReplacePrompt: Hashable, Sendable {
        public let title: String
        public let message: String
    }

    /// Un día del selector de Entrenar.
    public struct DayOption: Hashable, Sendable, Identifiable {
        public let id: RoutineID
        /// "Día 1".
        public let name: String
        public let isSelected: Bool
    }

    /// El día que se ve en Entrenar: su cabecera y lo que toca.
    public struct Day: Hashable, Sendable {
        public let id: RoutineID
        /// "Día 1".
        public let name: String
        public let tint: RoutineTint?
        /// "Te toca hoy" o "Último, el 14/12"; `nil` si es otro y nunca se ha hecho.
        public let overline: String?
        /// "7 ejercicios · 25 series".
        public let contents: String
        /// "Próxima vez: B en vez de A", si hay un cambio recíproco pendiente esta semana y no
        /// ha empezado. La lista ya lo lleva hecho.
        public let pendingNote: String?
        public let exercises: [PlannedExercise]
    }

    /// Un ejercicio de lo que toca, con lo de la sesión de la que sale el plan.
    public struct PlannedExercise: Hashable, Sendable {
        public let exerciseID: ExerciseID
        public let name: String
        public let group: MuscleGroup?
        /// "60 kg"; `nil` sin peso.
        public let weight: String?
        /// "10·10·8".
        public let reps: String
        public let tag: TargetTag?
        /// La fila entera en una frase, para VoiceOver.
        public let spoken: String
    }

    /// Cómo va un ejercicio respecto al objetivo: "+3 reps", lo que falta, o "Sube".
    public struct TargetTag: Hashable, Sendable {
        public let text: String
        public let isBelowTarget: Bool
    }

    public enum PickerPurpose: Hashable, Sendable {
        case add
        case swap(index: Int)
    }

    /// El selector de ejercicios (añadir o cambiar).
    public struct Picker: Hashable, Sendable {
        public let purpose: PickerPurpose
        public let title: String
        /// Al cambiar, el ejercicio que se sustituye.
        public let subtitle: String?
        /// Ya ordenadas y filtradas por la búsqueda, sin secciones vacías.
        public let sections: [PickerSection]
        /// Todos los de las secciones, en orden.
        public var exercises: [Exercise] { sections.flatMap { $0.rows.map(\.exercise) } }
        /// "Solo hoy" o "Siempre". No al cambiar uno puntual, que no está en la rutina.
        public let offersScope: Bool
        /// "Dejar Press Banca para siempre", con uno ya cambiado por hoy y "Siempre" elegido.
        public let keptSwap: KeptSwap?
        /// "Crear «Press Arnold»": lo buscado, si no existe, se crea de un toque, sin alerta (con el
        /// teclado abierto, la alerta se perdía al cerrarse la búsqueda; 2026-10-27).
        public let searchCreateLabel: String?
        /// "Crear nuevo ejercicio", que abre su pantalla: solo sin nada buscado.
        public let offersNewExercise: Bool
    }

    /// Dejar para siempre el ejercicio que ya se cambió solo por hoy.
    public struct KeptSwap: Hashable, Sendable {
        public let exercise: ExerciseID
        public let label: String
    }

    /// Una sección del selector; sin título cuando es la única.
    public struct PickerSection: Hashable, Sendable {
        public let title: String?
        public let rows: [PickerRow]
    }

    public struct PickerRow: Hashable, Sendable, Identifiable {
        public let exercise: Exercise
        /// Segunda línea: grupo (si no lo dice la sección) y rutinas donde está.
        public let detail: String?

        public var id: ExerciseID { exercise.id }
    }

    /// Cambiar una tarjeta de sitio sin arrastrarla.
    public enum CardMove: CaseIterable, Hashable, Sendable {
        case up, down

        var step: Int { self == .up ? -1 : 1 }

        public var label: String {
            switch self {
            case .up: CardAccessibilityText.moveUp
            case .down: CardAccessibilityText.moveDown
            }
        }
    }

    public struct RemovalPrompt: Hashable, Sendable {
        public let exerciseID: ExerciseID
        public let title: String
        public let message: String
    }

    public struct ReciprocalOffer: Hashable, Sendable {
        public let routine: RoutineID
        public let swap: PendingSwap
        public let title: String
        public let message: String
        public let acceptLabel: String
    }
}
