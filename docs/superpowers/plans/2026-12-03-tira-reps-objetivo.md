# La tira «Últimas sesiones» con reps contra el objetivo — plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que cada barra de la tira sean las reps hechas con una raya en el objetivo, en una escala común recortada, un solo color, el peso escrito donde cambia y un texto en la cabecera con lo que falta.

**Architecture:** `Presentation/HistoryStrip` calcula todo (alturas 0…1 de lo hecho y de la raya, la etiqueta de peso, la separación y el estado de la cabecera); `App/Shared/ExerciseCard/HistoryStripView` solo lo pinta con Swift Charts. Sale `BarColor` y el delta «vs última».

**Tech Stack:** Swift 6, Swift Testing, SwiftUI y Swift Charts (iOS 26).

**Spec:** `docs/superpowers/specs/2026-12-03-tira-reps-objetivo-design.md`

## Global Constraints

- Textos exactos: «Objetivo cumplido», «Falta 1 rep», «Faltan N reps» (N > 1); el peso, `LogText.weight` («28 kg», «52,5 kg», «0 kg»).
- Escala: arriba, el mayor de lo hecho y de los objetivos; abajo, 2 reps por debajo de la sesión completa más baja; recorrido mínimo 8 reps; nunca por debajo de 0.
- Solo las sesiones con todas sus series apuntadas cuentan para el suelo.
- Un solo color de barra: `Theme.accent`. Cabecera: cumplido en `Theme.greenSoft`, falta en `Theme.below`.
- Alto del área de las barras: 44 pt.
- `Domain`, `Presentation` y `ViewModels` no importan frameworks de Apple.
- Tests de la PWA: los e2e conservan su nombre (`@Suite`/`@Test`) y anotan el cambio («cambio aprobado por el usuario, 2026-12-03»); los unitarios que desaparecen van a `docs/pwa-tests-no-aplican.tsv` con el motivo «La tira cambió de diseño (reps contra el objetivo, sin colores ni delta): decisión del usuario, 2026-12-03.» y `docs/paridad.md` se regenera.
- Tests del paquete: `Packages/GymCore/test.sh` (Docker, Swift 6.3.3). Cruce: `python3 scripts/pwa_tests.py <clon de la PWA> --check-table`.

## Review Focus

- Entreno recién empezado: las reps vienen precargadas de la mejor sesión reciente; la barra de hoy y la cabecera tienen que salir con esos valores, no vacías.
- Sesión de hoy a medias (alguna serie `nil`): no hunde el suelo de la escala; su barra se recorta a 0 si queda por debajo.
- Cambio de peso con una saltada en medio: la etiqueta y la separación comparan con la sesión real anterior, no con la saltada.
- Una sola sesión (sin historial): escala de 8 reps de recorrido, barra y raya visibles.
- Ejercicio sin lastre que pasa a lastrado (dominadas 0 → 5 kg): «0 kg» y «5 kg» escritos, sin nada especial más.

---

### Task 1: el modelo de la tira en `Presentation`

**Files:**
- Modify: `Packages/GymCore/Sources/Presentation/HistoryStrip.swift`
- Delete: `Packages/GymCore/Sources/Presentation/BarColor.swift`
- Modify: `Packages/GymCore/Sources/Domain/Metrics/Metrics.swift` (quitar `change(from:)`, `SessionChange`, `Metrics.sessionDeltaPercent`)
- Test: `Packages/GymCore/Tests/PresentationTests/HistoryStripTests.swift`, `Packages/GymCore/Tests/PresentationTests/BarColorTests.swift` (queda solo la suite `computeRepShortfall`: se mueve a `Packages/GymCore/Tests/DomainTests/MetricsTests.swift`, junto a sus otros casos, y el fichero se borra), `Packages/GymCore/Tests/DomainTests/MetricsTests.swift` (quitar `computeSessionDeltaPct`)

**Interfaces:**
- Produces:
  - `public struct StripSession: Hashable, Sendable { public let done: Double; public let target: Double; public let isCurrent: Bool; public let weightLabel: String?; public let startsNewWeight: Bool; public let detail: BarDetail }` — `done` y `target` en 0…1 sobre la escala.
  - `StripBar.Kind`: `.empty`, `.skipped`, `.session(StripSession)`.
  - `public enum StripStatus: Hashable, Sendable { case met; case short(Int) }` con `public var text: String`.
  - `HistoryStripContent`: `bars: [StripBar]`, `status: StripStatus?` (sin `delta` ni `deltaText`).
  - `HistoryStrip.scale(_ logs: [ExerciseLog]) -> ClosedRange<Double>` (en reps).
  - `HistoryStrip.status(_ log: ExerciseLog) -> StripStatus?`.
  - `StripBar.accessibilityText`: el de ahora más « · objetivo N reps» en las sesiones.

- [ ] **Step 1: tests nuevos en `HistoryStripTests.swift`** (suite «Tira de historial» y una nueva «Escala y raya de la tira»):
  - `scale`: `[log 36 de 44 completo, log 42 de 44]` → `34...44`; una sola sesión 35 de 36 → `28...36`; una a medias (`[9, nil, nil]`, 3×9) no cuenta para el suelo: con `[36 de 36 completo, a medias]` → `28...36`; suelo nunca < 0 (`[3 de 3]`, 1×3) → `0...8`.
  - El press inclinado real (28 kg: 21/10 `[11,10,8,7]` obj 11, 29/10 `[11,11,10,10]` obj 11, 11/11 `[12,11,9,8]` obj 12, 18/11 `[12,12,9,8]` obj 12; 30 kg: 25/11 `[9,8,7,8]` obj 9; hoy 2/12 `[9,9,9,8]` obj 9, 4 series): escala `30...48`; hoy `done ≈ 5/18`, `target ≈ 6/18`; `weightLabel` «28 kg» en la primera sesión y «30 kg» en la de 25/11, `nil` en las demás; `startsNewWeight` solo en 25/11; la barra 29/10 más alta que la 21/10.
  - Saltada entre dos sesiones del mismo peso: la siguiente no lleva etiqueta ni separación.
  - `status`: `[9,9,9,8]` obj 9 → `.short(1)` y «Falta 1 rep»; `[11,11,9]` obj 11 → `.short(2)` y «Faltan 2 reps»; `[12,10]` obj 11 → `.short(1)`; `[11,11,11]` obj 11 → `.met` y «Objetivo cumplido»; `[11,nil,nil]` obj 11 → `nil`; `[9,nil,nil]` obj 11 → `.short(2)`; saltado → `nil`.
  - `HistoryStripContent.status` es el de la sesión de hoy (`current`).
  - `accessibilityText` de una sesión: «e1RM 80 kg · 60 kg · 10·10·8 · objetivo 30 reps».
- [ ] **Step 2: adaptar los tests que siguen** — `skippedColumn`, `columns`, `empty`, `tooltip`, `StripBarTests` (con `StripSession`); quitar `deltaIgnoresSkipped`, `SessionDeltaTests`, `StripLevelsTests`, `HistoryStripWeightedTests.firstWeighted` pasa a comprobar `weightLabel == "5 kg"` y `startsNewWeight` en la barra de hoy (anotado); en `BarColorTests.swift` quitar todas las suites menos `computeRepShortfall`; en `MetricsTests.swift` quitar `computeSessionDeltaPct`.
- [ ] **Step 3: ver que fallan** — `Packages/GymCore/test.sh --filter "HistoryStrip|StripBar|RepShortfall"`: no compila (`StripSession`, `scale`, `status`).
- [ ] **Step 4: implementar** en `HistoryStrip.swift`. La escala: `upper` = el mayor de lo hecho y de las rayas; `lower` = `min(suelo − 2, upper − 8)`, con el suelo de las sesiones completas (si no hay ninguna, `upper − 8`); si `lower < 0`, `lower = 0` y `upper = max(upper, 8)`. `make` monta `StripSession` con `scale` sobre los logs reales visibles (incluida la de hoy); el nivel es `(valor − lower) / (upper − lower)`, recortado a 0…1; lo hecho es `Double(totalReps)`, la raya `Double(series * targetReps)`. La etiqueta de peso: en la primera sesión real y en cada una con peso distinto de la sesión real anterior. Borrar `BarColor.swift`, `levels`, `delta`, `SessionDelta`, `unloadedCeiling` y, en `Metrics.swift`, `change(from:)`, `SessionChange` y `sessionDeltaPercent`.
- [ ] **Step 5: pasar los tests** — `Packages/GymCore/test.sh --filter "HistoryStrip|StripBar|RepShortfall|Metrics"`: PASS. Después `Packages/GymCore/test.sh` entero: los e2e de la Task 2 fallan o no compilan; es lo esperado.

### Task 2: los e2e portados y el cruce con la PWA

**Files:**
- Modify: `Packages/GymCore/Tests/ViewModelsTests/HistoryModelTests.swift:690-812`
- Modify: `docs/pwa-tests-no-aplican.tsv`, `docs/paridad.md`

**Interfaces:**
- Consumes: `StripSession`, `HistoryStripContent.status` (Task 1).

- [ ] **Step 1: adaptar** con el mismo nombre y un comentario «cambio aprobado por el usuario, 2026-12-03»:
  - `tooltip` y `tallest` (con `StripSession`; `tallest`: más reps, `h1.done > h2.done`).
  - `BarColorsE2ETests.blueAndGreen`: la de 7 días (`[12,11,10]`, obj 10) `done >= target`; la de 14 (`[10,10,8]`) `done < target`.
  - `currentBlue`: la barra de hoy llega a su raya y `status == .met`.
  - `currentGreen`: tras `chooseRep(8, series: 2, at: 0)`, `status == .short(2)` y la barra no llega a la raya.
- [ ] **Step 2: pasar el paquete entero** — `Packages/GymCore/test.sh`: PASS.
- [ ] **Step 3: cruce** — `python3 scripts/pwa_tests.py <clon> `: lista los de `bar-colors.test.js`, `computeStripLevels`, `computeSessionDelta`, `computeSessionDeltaPct` y el delta con saltados como sin portar. Añadir cada uno al TSV con el motivo de Global Constraints; regenerar `docs/paridad.md` con `--markdown`; `--check-table`: OK, 0 sin portar.
- [ ] **Step 4: commit** de las Tasks 1 y 2 juntas («Tira: reps hechas contra el objetivo, en el paquete»).

### Task 3: la vista y las decisiones de interfaz

**Files:**
- Modify: `App/Shared/ExerciseCard/HistoryStripView.swift`
- Modify: `docs/decisiones-ui.md` (la entrada de «Barras con Swift Charts» y una nueva de la tira)

**Interfaces:**
- Consumes: `StripSession`, `StripStatus.text`, `HistoryStripContent.status`.

- [ ] **Step 1: pintar** — `plotHeight = 44`; `BarMark` de `yStart` 0 a `done` (mínimo 3 pt como ahora) en `Theme.accent`; la raya del objetivo, un `RectangleMark`/`RuleMark` de 2 pt en `Theme.text.opacity(0.7)` a la altura `target`, del ancho de la barra; la etiqueta de peso encima de su barra (11 pt, `Theme.textSecondary`, en el `chartOverlay` con `proxy.position(forX:)`, por encima del área de barras: el `VStack` reserva su alto); la separación, una línea vertical de 1 pt en `Theme.separator` entre la columna anterior y la de `startsNewWeight`; la cabecera con `status.text` en `Theme.greenSoft` (`.met`) o `Theme.below` (`.short`). Quitar `color(_:)`, `deltaText`. El bocadillo y el borde de hoy siguen igual.
- [ ] **Step 2: `docs/decisiones-ui.md`** — la tira: qué es cada cosa, por qué una escala común recortada, por qué un solo color (descartado: el tono por cumplir, la escala por peso, el e1RM de altura, los dos colores con intensidad), y que el estado de hoy sale de las reps precargadas al empezar.
- [ ] **Step 3: commit, PR y CI** — rama `tira-reps-objetivo`, PR al día con `master`. Con el CI en verde, `gh run download <id> -n capturas` y mirar `13-hoy-tarjeta` y `15-hoy-tira-bocadillo` con Read: la raya, las etiquetas de peso (la demo cambia de peso en cada sesión: seis etiquetas que no se monten), la cabecera. Si 1 rep no se distingue, decirlo al usuario (el tono por cumplir se reabre). Revisar el diff y fusionar.
