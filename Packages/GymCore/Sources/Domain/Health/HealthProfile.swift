/// El sexo que dice el perfil de Salud.
public enum BiologicalSex: Hashable, CaseIterable, Sendable {
    case male
    case female
    case other
}

/// Los datos fijos del perfil de Salud: no son medidas (no tienen fecha ni app que los escribiera).
/// Lo que no está puesto, o no deja leerse, `nil`. La edad no se guarda: sale del nacimiento al
/// analizar.
public struct HealthProfile: Hashable, Sendable {
    public var sex: BiologicalSex?
    public var birthDate: LocalDate?

    public init(sex: BiologicalSex? = nil, birthDate: LocalDate? = nil) {
        self.sex = sex
        self.birthDate = birthDate
    }

    public var isEmpty: Bool { sex == nil && birthDate == nil }
}
