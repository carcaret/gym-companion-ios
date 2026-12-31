import Domain

/// Por dónde se ve el cuerpo.
public enum BodySide: Hashable, Sendable, CaseIterable {
    case front, back
}

/// El dibujo del cuerpo con sus grupos musculares, como datos: los trazados (propios, #130) y las
/// reglas de qué lado y qué recorte enseña cada grupo. Es media figura, la derecha: la otra media es
/// su reflejo en x, que pone la vista.
public enum BodyMap {
    /// Un trozo del lienzo.
    public struct Frame: Hashable, Sendable {
        public let x: Double
        public let y: Double
        public let width: Double
        public let height: Double

        public init(x: Double, y: Double, width: Double, height: Double) {
            self.x = x
            self.y = y
            self.width = width
            self.height = height
        }
    }

    public struct Muscle: Hashable, Sendable {
        public let group: MuscleGroup
        public let outline: Outline
    }

    /// El lienzo entero, con el eje del cuerpo en x = 0.
    public static let canvas = Frame(x: -46, y: 0, width: 92, height: 212)
    // Los recortes de la miniatura.
    public static let upperBody = Frame(x: -38, y: 24, width: 76, height: 76)
    /// Algo más abajo que el del tren superior: con él, el círculo les cortaba la punta de abajo.
    public static let arms = Frame(x: -38, y: 32, width: 76, height: 76)
    /// Más abajo que el del tren superior: con él, el core salía cortado por la pelvis.
    public static let core = Frame(x: -38, y: 48, width: 76, height: 76)
    public static let lowerBody = Frame(x: -38, y: 88, width: 76, height: 76)
    /// Más cerca y más abajo que la pierna: con el suyo, del gemelo solo se veía el borde.
    public static let calves = Frame(x: -30, y: 142, width: 60, height: 60)

    /// La cabeza, una elipse entera (sin reflejo).
    public static let head = Frame(x: -8.5, y: 2.5, width: 17, height: 23)

    public static let silhouette = Outline(drawing: """
        M0 25H5L6 33C11 37 20 37 26 41C32 45 34 53 34 61C36 71 39 82 41 95C43 101 44 107 42 112C40 115 37 113 36 109\
        C33 99 29 90 27 80C26 74 25 68 24 62C24 71 21 80 20 88C20 96 24 104 24 114C25 130 22 142 20 152\
        C22 164 20 180 16 196L18 204C18 208 8 208 8 204L8 194C6 180 6 166 7 154C5 140 3 126 0 117Z
        """)

    /// Los músculos que se ven por cada lado.
    public static func muscles(on side: BodySide) -> [Muscle] {
        switch side {
        case .front: front
        case .back: back
        }
    }

    /// El lado que enseña un grupo: de espaldas, lo de detrás; de frente, lo demás, también la pierna
    /// entera de los datos antiguos y sin grupo.
    public static func side(for group: MuscleGroup?) -> BodySide {
        switch group {
        case .espalda, .triceps, .femoralGluteo, .gemelos: .back
        default: .front
        }
    }

    /// El recorte de la miniatura de un grupo, donde su músculo se ve entero: los brazos, los gemelos y
    /// el core tienen el suyo; los demás, la pierna o el tren superior (también sin grupo).
    public static func crop(for group: MuscleGroup?) -> Frame {
        switch group {
        case .biceps, .triceps: arms
        case .gemelos: calves
        case .core: core
        case .cuadriceps, .femoralGluteo, .piernas: lowerBody
        default: upperBody
        }
    }

    /// Con qué opacidad se resalta un músculo, si alguno de los niveles lo pinta; `nil`, sin resaltar.
    /// La pierna entera (`piernas`) pinta cuádriceps y femoral.
    public static func level(of muscle: MuscleGroup, in levels: [MuscleGroup: Double]) -> Double? {
        let wholeLeg = muscle == .cuadriceps || muscle == .femoralGluteo ? levels[.piernas] : nil
        let level = max(levels[muscle] ?? 0, wholeLeg ?? 0)
        return level > 0 ? level : nil
    }

    /// Si un grupo está en el dibujo: sin grupo, o con uno que no se puede elegir, no.
    public static func draws(_ group: MuscleGroup?) -> Bool {
        guard let group else { return false }
        return BodySide.allCases.flatMap(muscles).contains { level(of: $0.group, in: [group: 1]) != nil }
    }

    /// La opacidad de un grupo según sus series por semana, en la escala de las barras (`scale`, lo que
    /// llena una). Por debajo de la franja de referencia queda claramente más apagado que dentro; sin
    /// trabajo, 0.
    public static func level(perWeek sets: Double, scale: Double, reference: ClosedRange<Int>) -> Double {
        guard sets > 0 else { return 0 }
        let filled = min(sets / scale, 1)
        return (sets < Double(reference.lowerBound) ? 0.25 : 0.6) + 0.4 * filled
    }

    /// Con cuánto color va cada grupo en el dibujo, en la misma escala que sus barras. `groups`, series de
    /// `weeks` semanas.
    public static func levels(of groups: [GroupSets], weeks: Double) -> [MuscleGroup: Double] {
        let scale = GroupSets.scale(of: groups, weeks: weeks)
        return groups.reduce(into: [:]) { levels, group in
            guard let muscle = group.group else { return }
            levels[muscle] = level(perWeek: group.totalPerWeek(weeks: weeks), scale: scale, reference: GroupSets.weeklyReferenceRange)
        }
    }

    private static let shoulders = Outline(drawing: "M21 42C28 41 33 47 32 57C28 57 25 54 23 51C22 48 21 45 21 42Z")
    /// El bíceps por delante y el tríceps por detrás.
    private static let upperArm = Outline(drawing: "M26 60C30 57 33 62 34 68C36 75 36 80 34 83C30 80 27 71 26 60Z")

    private static let front = [
        Muscle(group: .pecho, outline: Outline(drawing: "M1 44C8 41 16 41 20 45C22 52 18 60 11 61C6 62 2 60 1 57Z")),
        Muscle(group: .hombros, outline: shoulders),
        Muscle(group: .biceps, outline: upperArm),
        Muscle(group: .core, outline: Outline(drawing: "M1 64H9C10 75 10 88 8 100L1 109Z")),
        Muscle(group: .cuadriceps, outline: Outline(drawing: "M3 119C8 114 16 106 22 109C24 121 22 136 19 149C15 153 10 152 8 148C6 138 4 129 3 119Z")),
        Muscle(group: .gemelos, outline: Outline(drawing: "M15 159C20 160 20 173 17 187C14 184 13 170 15 159Z")),
    ]

    private static let back = [
        Muscle(group: .hombros, outline: shoulders),
        Muscle(group: .triceps, outline: upperArm),
        Muscle(group: .espalda, outline: Outline(drawing: "M1 33C5 38 11 40 19 43C18 48 21 51 23 57C23 69 19 81 10 92C5 90 2 82 1 72Z")),
        Muscle(group: .femoralGluteo, outline: Outline(drawing: "M1 98C8 93 17 95 22 104C24 116 23 134 19 149C15 153 10 152 8 149C5 138 3 126 1 114Z")),
        Muscle(group: .gemelos, outline: Outline(drawing: "M8 158C12 155 18 156 20 161C21 172 18 181 15 187C11 184 7 172 8 158Z")),
    ]
}
