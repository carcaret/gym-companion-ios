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
