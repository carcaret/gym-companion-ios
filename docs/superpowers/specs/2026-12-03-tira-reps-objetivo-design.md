# La tira «Últimas sesiones»: reps hechas contra el objetivo

Decidido con el usuario el 2026-12-03.

## Por qué

La tira de la tarjeta de un ejercicio (en el entreno y en el Historial) tiene que contestar dos preguntas
al vistazo, no hacer analítica:

1. **¿Voy mejorando?** Si subo reps a un peso, si subo de peso.
2. **¿Subo ya?** Si he llegado al objetivo o cuánto me falta.

Hoy cuesta leerla, al propio usuario también:

- La altura es el e1RM de la mejor serie: subir reps en la 3.ª o la 4.ª serie no la mueve, y subir de
  peso tampoco se ve (28 kg × 12 y 30 kg × 9 dan 39,2 y 39,0).
- La altura empieza en 0: con el e1RM entre 38,3 y 39,2 las barras miden el 98 % y el 100 %.
- El color mezcla dos tonos (azul y naranja) con una intensidad relativa a las demás barras de su color:
  un kilo de e1RM va del apagado al vivo, y el azul quiere decir «cumplido» y también «otro peso».

Es la doble progresión del usuario: sube el objetivo una rep cuando lo cumple y, al llegar a unas 12–14,
sube de peso y el objetivo vuelve a 9–10 (se ve en su `db.json`).

## Qué se hace

- **Altura = reps totales hechas** (la suma de las series apuntadas, `totalReps`).
- **Una raya por barra con el objetivo de esa sesión**: series × objetivo.
- **Una sola escala para las 6 barras** (no una por peso: con una por peso, una sesión floja de 30 kg
  parece tan buena como la mejor de 28 kg, y la caída al subir de peso, que es lo que pasa, no se ve).
  - Arriba, el mayor de lo hecho y de los objetivos.
  - Abajo, 2 reps por debajo de la sesión más baja, con un recorrido mínimo de 8 reps (1 rep se ve, pero
    no llena la barra), y nunca por debajo de 0.
  - Para el suelo solo cuentan las sesiones con todas sus series apuntadas: la de hoy a medias no lo
    hunde; su barra crece desde el mínimo mientras se apunta.
- **Un solo color**, el azul de la app, sin intensidades. Probado y descartado en la conversación: un tono
  más claro al cumplir. La raya basta; si en la captura no se distingue 35 de 36, se reabre.
- **El peso, escrito encima** de la primera barra con sesión y de cada barra donde cambia («28 kg»; sin
  lastre, «0 kg»), con una separación fina entre la barra anterior y la que cambia.
- **Las barras miden unos 44 pt** (antes 30).
- **La cabecera**, a la derecha de «Últimas sesiones», en lugar de «↑ +5 % vs última»:

  | Caso (la barra de hoy, o la sesión en el Historial) | Texto | Color |
  |---|---|---|
  | Todas las series apuntadas y ninguna por debajo | «Objetivo cumplido» | verde suave (`Theme.greenSoft`) |
  | Alguna serie por debajo | «Falta 1 rep», «Faltan 3 reps» | naranja de las series (`Theme.below`) |
  | A medias y ninguna por debajo | nada | — |
  | Nada apuntado o saltado | nada | — |

  Lo que falta es `repShortfall`: la suma de lo que falta en cada serie apuntada; pasarse en una no
  compensa otra; las vacías no cuentan.
- **Se queda igual**: el bocadillo al tocar (peso y reps, debajo el e1RM), la barra de hoy con su borde,
  las saltadas y los huecos, la ventana de 6 semanas y 6 sesiones, las fechas debajo.

## Lo que sale

- `BarColor` y su escala, los niveles por e1RM (`HistoryStrip.levels`) y el delta «vs última»
  (`HistoryStrip.delta`, `SessionDelta`, `ExerciseLog.change`, `SessionChange` y
  `Metrics.sessionDeltaPercent`, que solo usa la tira).

## Tests de la PWA (aprobado por el usuario, 2026-12-03)

- Los unitarios de los colores (`bar-colors.test.js`, salvo `computeRepShortfall`), de los niveles
  (`computeStripLevels`), del delta (`computeSessionDelta`, `computeSessionDeltaPct` y los de la tira que
  miran el delta) pasan a `docs/pwa-tests-no-aplican.tsv`: «La tira cambió de diseño (reps contra el
  objetivo, sin colores ni delta): decisión del usuario, 2026-12-03».
- Los e2e se conservan con su nombre y se anota el cambio en el test:
  - «barra más alta corresponde a la sesión con mayor e1RM» → con más reps.
  - `bar-colors.spec.js`: cumplida → la barra llega a su raya; por debajo → no llega; bajar una rep en
    vivo → la cabecera pasa a «Falta 1 rep».
  - «primera sesión lastrada → delta en kg…» → el peso nuevo sale escrito sobre la barra.

## Capas

- `Domain`: nada nuevo (`totalReps`, `repShortfall`, `series`, `targetReps` ya están).
- `Presentation/HistoryStrip`: la escala, la altura y la raya de cada barra (0…1), la etiqueta de peso y
  si hay separación, y el texto de la cabecera con su tono. Sin `RGB`.
- `App/Shared/ExerciseCard/HistoryStripView`: solo lo pinta (Swift Charts: la barra desde el suelo, la
  raya con `RuleMark` o en el `chartOverlay`, el peso y la separación).
- `docs/decisiones-ui.md`: la entrada de la tira, con el porqué y lo descartado.

## Lo que decide quien lo construye

- El grosor y el contraste de la raya (que 1 rep se vea), y cómo se pinta la separación.
- Lo que lee VoiceOver de cada barra: el detalle de hoy más «objetivo N reps».
